extends Node
## Novedades: pone el juego al día bajando solo los ficheros que han cambiado, a trocitos.
## Aguanta cortes (cada trozo sigue por el byte donde iba), se puede pausar, baja mientras se juega y, al salir del
## juego en Android, le deja lo que falte al gestor de descargas del teléfono.
##
## En la descarga fija «novedades» hay un catálogo por versión (mN.gz: ruta → md5, tamaño y en qué trozo está) y los
## trozos (pN_k.bin). Se compara el catálogo con lo que ya hay (parche instalado + APK) y se piden solo los trozos que
## hacen falta. Lo bajado se añade al final de user://parche.pck y se cambia su índice: lo que el juego abierto tiene a
## medio leer sigue en su sitio, así que no hay que copiar el juego entero ni cerrar nada hasta que apetezca.

signal cambia

const DIR := "user://bajada"
const PARCHE := "user://parche.pck"
const PARCHE_INFO := "user://parche.cfg"
const COMPACTO := "user://parche_nuevo.pck"
const AJUSTES := "user://descargas.cfg"
const LIBRE_DATOS := 25_000_000          # con datos móviles, hasta aquí se baja sin preguntar
const TUBOS := 2
const TROZO := 65536

## mirando · pregunta · bajando · pausa · sinred · wifi (espera a la wifi) · montando · lista · error · (vacío: nada que hacer)
var estado := ""
var version := 0
var total := 0
var hechos := 0
var velocidad := 0.0
var nota := ""
var pausada := false
var solo_wifi := false
var fuera := true              # seguir con el gestor de descargas del teléfono al salir del juego
var marca := "PolvoYChatarra"

var _url := ""                 # dónde están los trozos
var _firma := ""
var _bytes_cat := 0
var _hilo: Thread
var _para := false
var _permiso := false          # el jugador ha dicho que adelante con los datos móviles
var _mx := Mutex.new()
var _cat := {}
var _pide: Array = []          # trozos que faltan: [nombre, bytes, md5]
var _pide_i := 0
var _caduco := false
var _de_fuera: Array = []      # descargas del teléfono en marcha
var _ext := ""
var _quita := false
var _t_red := 0
var _bajados := 0              # bytes de esta sesión, para la velocidad
var _bajados_ant := 0
var _t_vel := 0.0
var _dormida := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var cf := ConfigFile.new()
	if cf.load(AJUSTES) == OK:
		pausada = bool(cf.get_value("d", "pausada", false))
		solo_wifi = bool(cf.get_value("d", "solo_wifi", false))
		fuera = bool(cf.get_value("d", "fuera", true))
		_de_fuera = cf.get_value("d", "ids", [])


func guarda() -> void:
	var cf := ConfigFile.new()
	cf.set_value("d", "pausada", pausada)
	cf.set_value("d", "solo_wifi", solo_wifi)
	cf.set_value("d", "fuera", fuera)
	cf.set_value("d", "ids", _de_fuera)
	cf.save(AJUSTES)


## info: lo que dice la ficha de la versión ({"v", "url", "catalogo", "bytes"}); firma: la del APK que vale
func busca(info: Dictionary, firma: String) -> void:
	if estado == "lista" and version >= int(info["v"]):
		return
	if _hilo != null and _hilo.is_alive() and version == int(info["v"]):
		return
	_acaba_hilo()
	version = int(info["v"])
	_url = str(info["url"])
	_bytes_cat = int(info.get("bytes", 0))
	_firma = firma
	_permiso = false
	total = 0
	hechos = 0
	_arranca()


func activa() -> bool:
	return estado != ""


func pausa(si: bool) -> void:
	pausada = si
	if not si:
		_permiso = true
	guarda()
	if si and estado in ["bajando", "sinred", "wifi"]:
		_pon("pausa")
	elif not si and (_hilo == null or not _hilo.is_alive()) and estado != "lista":
		_arranca()


func adelante() -> void:          # sí, con datos móviles también
	_permiso = true
	pausa(false)


func _arranca() -> void:
	if version <= 0 or _dormida:
		return
	_acaba_hilo()
	_recoge_fuera()
	_para = false
	_caduco = false
	_pon("pausa" if pausada and total > 0 else "mirando")
	_hilo = Thread.new()
	_hilo.start(_trabaja, Thread.PRIORITY_LOW)


func _acaba_hilo() -> void:
	if _hilo != null:
		_para = true
		_hilo.wait_to_finish()
		_hilo = null


func _exit_tree() -> void:
	_acaba_hilo()
	_cambia_compacto()


func _pon(e: String, n := "") -> void:
	_mx.lock()
	var igual := estado == e and nota == n
	estado = e
	nota = n
	_mx.unlock()
	if not igual:
		(func(): cambia.emit()).call_deferred()


func _process(dt: float) -> void:
	if _quita:
		_quita_fuera()
	_t_vel += dt
	if _t_vel >= 1.0:
		velocidad = lerpf(velocidad, (_bajados - _bajados_ant) / _t_vel, 0.5) if _bajados > _bajados_ant else velocidad * 0.4
		_bajados_ant = _bajados
		_t_vel = 0.0
	if _caduco and _hilo != null and not _hilo.is_alive():          # han publicado otra mientras tanto: que lo mire quien manda
		_caduco = false
		_acaba_hilo()
		var v := version
		version = 0
		_pon("")
		caducada.emit(v)


signal caducada(v: int)


func _notification(que: int) -> void:
	if que == NOTIFICATION_APPLICATION_PAUSED:
		_dormida = true
		if estado in ["bajando", "sinred"]:
			_acaba_hilo()
			_manda_fuera()
	elif que == NOTIFICATION_APPLICATION_RESUMED:
		if _dormida:
			_dormida = false
			if version > 0 and estado != "lista":
				_arranca()


static func hay_wifi() -> bool:
	if not OS.has_feature("mobile"):
		return OS.get_environment("PYC_DATOS") == ""
	for i: Dictionary in IP.get_local_interfaces():
		if str(i["name"]).begins_with("wlan") or str(i["name"]).begins_with("eth"):
			for d: String in i["addresses"]:
				if d.contains(".") and not d.begins_with("127.") and not d.begins_with("169.254."):
					return true
	return false


# ------------------------------------------------------------------ el trabajo, en su hilo

func _trabaja() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var tubos: Array = []
	for i in TUBOS:
		tubos.append(Tubo.new(self))
	if not _trae_catalogo(tubos[0]):
		return
	var falta := _que_falta()
	if _para:
		return
	_copia_fuera()
	_adopta()
	_limpia_restos()
	_mx.lock()
	_pide = []
	_pide_i = 0
	var suma := 0
	var ya := 0
	for n: String in falta["trozos"]:
		var p: Array = _cat["trozos"][n]
		suma += int(p[0])
		var ruta := DIR + "/" + n
		if FileAccess.file_exists(ruta) and _tam(ruta) == int(p[0]):
			ya += int(p[0])
		else:
			ya += mini(_tam(ruta + ".a"), int(p[0]))
			_pide.append([n, int(p[0]), str(p[1])])
	total = suma
	hechos = ya
	_mx.unlock()
	var wifi := hay_wifi()
	var libre := DirAccess.open("user://").get_space_left()
	if libre > 0 and libre < (suma - ya) + int(falta["crudo"]) + 30_000_000:
		_pon("error", "Falta sitio en el teléfono: hacen falta %d MB libres" % int(((suma - ya) + int(falta["crudo"]) + 30_000_000) / 1.0e6))
		return
	if not pausada and not _pide.is_empty() and not wifi and not _permiso and suma - ya > LIBRE_DATOS and not solo_wifi:
		_pon("pregunta")
	_t_red = Time.get_ticks_msec()
	var t_wifi := 0
	while not _para:
		if _pide_i >= _pide.size() and tubos.all(func(t: Tubo): return t.trozo.is_empty()):
			break
		if _caduco:
			return
		if Time.get_ticks_msec() - t_wifi > 4000:
			t_wifi = Time.get_ticks_msec()
			wifi = hay_wifi()
		if pausada or (not wifi and (solo_wifi or estado == "pregunta" and not _permiso)):
			for t: Tubo in tubos:
				t.suelta()
			_pon("pausa" if pausada else ("wifi" if solo_wifi else "pregunta"))
			OS.delay_msec(120)
			_t_red = Time.get_ticks_msec()
			continue
		var b := 0
		for t: Tubo in tubos:
			b += t.paso()
		if b > 0:
			_t_red = Time.get_ticks_msec()
			_bajados += b
			hechos += b
			_pon("bajando")
		else:
			if Time.get_ticks_msec() - _t_red > 7000:
				_pon("sinred")
			OS.delay_msec(6)
	for t: Tubo in tubos:
		t.suelta()
	if _para or _caduco:
		return
	_pon("montando")
	if _monta(falta):
		_pon("lista")
	elif not _para:
		_pon("error", nota if nota != "" else "No se ha podido montar la versión nueva")


static func _tam(ruta: String) -> int:
	return FileAccess.get_size(ruta) if FileAccess.file_exists(ruta) else 0


func _siguiente() -> Array:
	if _pide_i >= _pide.size():
		return []
	_pide_i += 1
	return _pide[_pide_i - 1]


func _trae_catalogo(t: Tubo) -> bool:
	var ruta := DIR + "/m%d.gz" % version
	for intento in 1000000:
		if FileAccess.file_exists(ruta):
			var b := FileAccess.get_file_as_bytes(ruta).decompress_dynamic(20_000_000, FileAccess.COMPRESSION_GZIP)
			var d = JSON.parse_string(b.get_string_from_utf8())
			if d is Dictionary and int(d.get("v", 0)) == version:
				_cat = d
				return true
			DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta))
		t.toma(["m%d.gz" % version, _bytes_cat, ""])
		_t_red = Time.get_ticks_msec()
		while not t.trozo.is_empty():
			if _para or _caduco:
				t.suelta()
				return false
			if t.paso() > 0:
				_t_red = Time.get_ticks_msec()
			elif Time.get_ticks_msec() - _t_red > 7000:
				_pon("sinred")
			OS.delay_msec(6)
	return false


## Compara el catálogo con lo que hay. Devuelve {"rutas": las que hay que traer, "trozos": {nombre: true}, "crudo": bytes}
func _que_falta() -> Dictionary:
	var hay := lee_dir(PARCHE) if _parche_vale() else {}
	var ficheros: Dictionary = hay.get("f", {})
	var base := _base_apk(ficheros)
	var rutas: Array = []
	var trozos := {}
	var crudo := 0
	var cf: Dictionary = _cat["f"]
	for r: String in cf:
		var q: Array = cf[r]
		if ficheros.has(r):
			if ficheros[r][2] == q[0]:
				continue
		elif base.get(r, "") == q[0]:
			continue
		rutas.append(r)
		trozos[str(q[2])] = true
		crudo += int(q[1])
	return {"rutas": rutas, "trozos": trozos, "crudo": crudo, "hay": hay}


func _parche_vale() -> bool:
	return int(Engine.get_meta("parche", 0)) > 0 and FileAccess.file_exists(PARCHE)


## md5 de lo que trae el APK. Los nuevos llevan la lista dentro; con los de antes se calcula una vez y se guarda
func _base_apk(tapados: Dictionary) -> Dictionary:
	if FileAccess.file_exists("res://base_apk.bin"):
		var b := FileAccess.get_file_as_bytes("res://base_apk.bin").decompress_dynamic(20_000_000, FileAccess.COMPRESSION_GZIP)
		var d = JSON.parse_string(b.get_string_from_utf8())
		if d is Dictionary and int(d.get("v", 0)) == int(Engine.get_meta("version_apk", 0)):
			return d["f"]
	var ruta := "user://base_apk_%d.json" % int(Engine.get_meta("version_apk", 0))
	var g := {}
	if FileAccess.file_exists(ruta):
		var d = JSON.parse_string(FileAccess.get_file_as_string(ruta))
		if d is Dictionary:
			g = d
	var nuevos := 0
	for r: String in _cat["f"]:
		if _para:
			break
		if g.has(r) or tapados.has(r):
			continue
		g[r] = FileAccess.get_md5("res://" + r) if FileAccess.file_exists("res://" + r) else ""
		nuevos += 1
	if nuevos > 0:
		var f := FileAccess.open(ruta, FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify(g))
	return g


## Fuera catálogos y trozos que ya no pinta nada tener
func _limpia_restos() -> void:
	for n in DirAccess.get_files_at(DIR):
		var base := n.trim_suffix(".a")
		if n != "m%d.gz" % version and not (_cat["trozos"] as Dictionary).has(base):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + "/" + n))


# ------------------------------------------------------------------ paquetes .pck

const MAGIA := 0x43504447


## Índice de un .pck: {"f": {ruta: [dónde, tamaño, md5]}, "tam": bytes del fichero, "vivo": bytes que se usan, "base"}
static func lee_dir(ruta: String) -> Dictionary:
	var f := FileAccess.open(ruta, FileAccess.READ)
	if f == null or f.get_32() != MAGIA:
		return {}
	var fmt := f.get_32()
	f.seek(20)
	var flags := f.get_32()
	var base := f.get_64()
	var dir := f.get_64()
	if fmt < 3 or flags & 5:
		return {}
	f.seek(dir)
	var n := f.get_32()
	var d := {}
	var vivo := 0
	for i in n:
		var k := f.get_32()
		var nom := f.get_buffer(k).get_string_from_utf8()
		var o := f.get_64()
		var s := f.get_64()
		var m := f.get_buffer(16).hex_encode()
		f.get_32()
		d[nom.trim_prefix("res://")] = [o + base, s, m]
		vivo += s
	if f.get_error() != OK:
		return {}
	return {"f": d, "tam": f.get_length(), "vivo": vivo, "base": base}


static func _cabecera(f: FileAccess) -> void:
	for v in [MAGIA, 4, 4, 0, 0, 2]:
		f.store_32(v)
	f.store_64(112)
	f.store_64(0)
	for i in 18:
		f.store_32(0)


static func _alinea(f: FileAccess) -> void:
	while f.get_position() % 16 != 0:
		f.store_8(0)


## Escribe el índice al final y, solo cuando ya está todo en el disco, apunta la cabecera a él
static func _cierra(f: FileAccess, d: Dictionary, base: int) -> bool:
	_alinea(f)
	var donde := f.get_position()
	f.store_32(d.size())
	for r: String in d:
		var q: Array = d[r]
		var b := r.to_utf8_buffer()
		var k := (4 - b.size() % 4) % 4
		f.store_32(b.size() + k)
		f.store_buffer(b)
		for i in k:
			f.store_8(0)
		f.store_64(int(q[0]) - base)
		f.store_64(int(q[1]))
		f.store_buffer(str(q[2]).hex_decode())
		f.store_32(0)
	f.flush()
	if f.get_error() != OK:
		return false
	f.seek(32)
	f.store_64(donde)
	f.flush()
	return f.get_error() == OK


func _monta(falta: Dictionary) -> bool:
	var hay: Dictionary = falta["hay"]
	var nuevo := hay.is_empty()
	var ruta := "user://parche_bajando.pck" if nuevo else PARCHE
	var f := FileAccess.open(ruta, FileAccess.WRITE if nuevo else FileAccess.READ_WRITE)
	if f == null:
		return false
	var base := 112
	if nuevo:
		_cabecera(f)
	else:
		base = int(hay["base"])
		f.seek_end()
	var cf: Dictionary = _cat["f"]
	var rutas: Array = falta["rutas"]
	rutas.sort_custom(func(a, b): return cf[a][2] < cf[b][2] if cf[a][2] != cf[b][2] else int(cf[a][3]) < int(cf[b][3]))
	var d := {}
	var viejos: Dictionary = hay.get("f", {})
	for r: String in cf:
		if viejos.has(r) and viejos[r][2] == cf[r][0]:
			d[r] = viejos[r]
	var puesto := {}          # mismo contenido, una sola vez
	var abierto := ""
	var t: FileAccess
	for r: String in rutas:
		if _para:
			return false
		var q: Array = cf[r]
		if puesto.has(q[0]):
			d[r] = puesto[q[0]]
			continue
		if abierto != q[2]:
			abierto = q[2]
			t = FileAccess.open(DIR + "/" + abierto, FileAccess.READ)
			if t == null:
				return false
		t.seek(int(q[3]))
		var b := t.get_buffer(int(q[4]))
		if int(q[4]) != int(q[1]):
			b = b.decompress(int(q[1]), FileAccess.COMPRESSION_ZSTD)
		var h := HashingContext.new()
		h.start(HashingContext.HASH_MD5)
		if not b.is_empty():
			h.update(b)
		if b.size() != int(q[1]) or h.finish().hex_encode() != q[0]:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + "/" + abierto))          # trozo estropeado: a por él otra vez
			_pon("error", "Un trozo ha llegado mal: toca para bajarlo otra vez")
			return false
		_alinea(f)
		d[r] = [f.get_position(), b.size(), q[0]]
		puesto[q[0]] = d[r]
		f.store_buffer(b)
	if not _cierra(f, d, base):
		_pon("error", "No queda sitio en el teléfono")
		return false
	var largo := f.get_length()
	f.close()
	var fin := ProjectSettings.globalize_path(PARCHE)
	if nuevo:
		DirAccess.remove_absolute(fin)
		if DirAccess.rename_absolute(ProjectSettings.globalize_path(ruta), fin) != OK:
			return false
	var c := ConfigFile.new()
	c.set_value("parche", "version", version)
	c.set_value("parche", "firma", _firma)
	c.save(PARCHE_INFO)
	t = null
	for n in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + "/" + n))
	_compacta(d, largo)
	return true


## Si en el parche hay ya mucho trasto viejo, se prepara una copia limpia; se cambia al cerrar
func _compacta(d: Dictionary, largo: int) -> void:
	var vivo := 0
	for r: String in d:
		vivo += int(d[r][1])
	if largo - vivo < 90_000_000 or largo < vivo * 1.4 or DirAccess.open("user://").get_space_left() < vivo + 60_000_000:
		return
	var de := FileAccess.open(PARCHE, FileAccess.READ)
	var a := FileAccess.open(COMPACTO, FileAccess.WRITE)
	if de == null or a == null:
		return
	_cabecera(a)
	var n := {}
	for r: String in d:
		_alinea(a)
		var o := a.get_position()
		de.seek(int(d[r][0]))
		var queda := int(d[r][1])
		while queda > 0:
			var b := de.get_buffer(mini(queda, 4_000_000))
			if b.is_empty():
				return
			a.store_buffer(b)
			queda -= b.size()
		n[r] = [o, d[r][1], d[r][2]]
	if not _cierra(a, n, 112):
		a.close()
		DirAccess.remove_absolute(ProjectSettings.globalize_path(COMPACTO))
		return
	a.close()
	var c := ConfigFile.new()
	c.set_value("parche", "version", version)
	c.save(COMPACTO + ".cfg")


func _cambia_compacto() -> void:
	if not FileAccess.file_exists(COMPACTO):
		return
	var a := ConfigFile.new()
	var b := ConfigFile.new()
	var de := ProjectSettings.globalize_path(COMPACTO)
	if a.load(COMPACTO + ".cfg") == OK and b.load(PARCHE_INFO) == OK and int(a.get_value("parche", "version", 0)) == int(b.get_value("parche", "version", -1)) and not lee_dir(COMPACTO).is_empty():
		DirAccess.rename_absolute(de, ProjectSettings.globalize_path(PARCHE))
	else:
		DirAccess.remove_absolute(de)
	DirAccess.remove_absolute(de + ".cfg")


## Cerrar y volver a abrir solo, ya con lo nuevo
func reinicia() -> void:
	_acaba_hilo()
	_cambia_compacto()
	if OS.has_feature("android"):
		OS.create_instance(PackedStringArray())
		await get_tree().create_timer(2.5).timeout          # si el teléfono no deja, al menos se cierra
	elif OS.get_environment("PYC_NOVEDADES") == "":
		OS.create_instance(OS.get_cmdline_args())
	get_tree().quit()


# ------------------------------------------------------------------ con el juego cerrado (Android)

func _telefono() -> Dictionary:
	if not OS.has_feature("android") or not Engine.has_singleton("AndroidRuntime"):
		return {}
	var ctx = Engine.get_singleton("AndroidRuntime").getApplicationContext()
	if ctx == null:
		return {}
	var dm = ctx.getSystemService("download")
	var dir = ctx.getExternalFilesDir("bajada")
	if dm == null or dir == null:
		return {}
	return {"ctx": ctx, "dm": dm, "dir": str(dir.getAbsolutePath())}


## Lo que falte se lo queda el gestor de descargas del teléfono: sigue con el juego cerrado y aguanta él solo los cortes
func _manda_fuera() -> void:
	if not fuera or _pide.is_empty():
		return
	var t := _telefono()
	if t.is_empty():
		return
	var pide = JavaClassWrapper.wrap("android.app.DownloadManager$Request")
	var uri = JavaClassWrapper.wrap("android.net.Uri")
	if pide == null or uri == null:
		return
	var t0 := Time.get_ticks_msec()
	for p: Array in _pide:
		if Time.get_ticks_msec() - t0 > 1500:          # Android no espera mucho a quien se va
			break
		if FileAccess.file_exists(DIR + "/" + p[0]):
			continue
		var ya := str(t["dir"]) + "/" + str(p[0])
		if FileAccess.file_exists(ya):
			DirAccess.remove_absolute(ya)
		var rq = pide.call("DownloadManager$Request", uri.parse(_url + str(p[0])))
		if rq == null:
			break
		rq.setTitle("Polvo y Chatarra v%d" % version)
		rq.setDescription("Bajando las novedades")
		rq.setNotificationVisibility(0)
		rq.setAllowedOverMetered(not solo_wifi)
		rq.setDestinationInExternalFilesDir(t["ctx"], "bajada", str(p[0]))
		var id = t["dm"].enqueue(rq)
		if id != null and int(id) > 0:
			_de_fuera.append(int(id))
	guarda()


## De vuelta en el juego: se cogen los trozos que hayan llegado enteros y luego se le quita la faena al teléfono
func _recoge_fuera() -> void:
	if _de_fuera.is_empty() or _quita:
		return
	var t := _telefono()
	if not t.is_empty():
		_ext = str(t["dir"])


func _copia_fuera() -> void:          # en el hilo: pueden ser muchos megas
	if _ext == "":
		return
	for n in DirAccess.get_files_at(_ext):
		if _para:
			return
		var p: Array = (_cat["trozos"] as Dictionary).get(n, [])
		if not p.is_empty() and not FileAccess.file_exists(DIR + "/" + n) and _tam(_ext + "/" + n) == int(p[0]):
			DirAccess.copy_absolute(_ext + "/" + n, ProjectSettings.globalize_path(DIR + "/" + n + ".f"))
	_ext = ""
	_quita = true


func _quita_fuera() -> void:
	_quita = false
	var ids := PackedInt64Array(_de_fuera)
	_de_fuera = []
	guarda()
	var t := _telefono()
	if not t.is_empty() and not ids.is_empty():
		t["dm"].remove(ids)


## Los trozos que trajo el teléfono (.f) valen si son lo que dice el catálogo
func _adopta() -> void:
	for n in DirAccess.get_files_at(DIR):
		if not n.ends_with(".f"):
			continue
		var de := ProjectSettings.globalize_path(DIR + "/" + n)
		var b := n.trim_suffix(".f")
		var p: Array = (_cat["trozos"] as Dictionary).get(b, [])
		if not p.is_empty() and _tam(DIR + "/" + n) == int(p[0]) and FileAccess.get_md5(DIR + "/" + n) == str(p[1]):
			DirAccess.rename_absolute(de, ProjectSettings.globalize_path(DIR + "/" + b))
		else:
			DirAccess.remove_absolute(de)


# ------------------------------------------------------------------ una conexión

class Tubo:
	var de: Node
	var c := HTTPClient.new()
	var trozo: Array = []
	var f: FileAccess
	var fase := 0              # 0 parada · 1 conectando · 2 esperando respuesta · 3 recibiendo
	var llevo := 0
	var _host := ""
	var _ruta := ""
	var _saltos := 0
	var _t := 0
	var _hasta := 0
	var _fallos := 0
	var _malos := 0
	var _sin_volcar := 0

	func _init(d: Node) -> void:
		de = d
		c.read_chunk_size = 65536

	func toma(p: Array) -> void:
		trozo = p
		_fallos = 0
		_malos = 0
		_hasta = 0
		fase = 0

	func suelta() -> void:          # se guarda por dónde iba
		if f != null:
			f.flush()
			f = null
		c.close()
		_host = ""
		fase = 0

	func _nombre() -> String:
		return "user://bajada/" + str(trozo[0])

	func paso() -> int:
		if trozo.is_empty():
			toma(de._siguiente())
			if trozo.is_empty():
				return 0
		match fase:
			0:
				if Time.get_ticks_msec() >= _hasta:
					_saltos = 0
					_abre(de._url + str(trozo[0]))
			1:
				c.poll()
				var s := c.get_status()
				if s == HTTPClient.STATUS_CONNECTED:
					_pide_ya()
				elif not s in [HTTPClient.STATUS_CONNECTING, HTTPClient.STATUS_RESOLVING] or Time.get_ticks_msec() - _t > 15000:
					_falla()
			2:
				c.poll()
				if c.has_response():
					return _responde()
				elif c.get_status() != HTTPClient.STATUS_REQUESTING or Time.get_ticks_msec() - _t > 20000:
					_falla()
			3:
				return _recibe()
		return 0

	func _abre(url: String) -> void:
		var tls := url.begins_with("https://")
		var r := url.trim_prefix("https://").trim_prefix("http://")
		var k := r.find("/")
		var host := r.substr(0, k)
		_ruta = r.substr(k)
		_t = Time.get_ticks_msec()
		if host == _host and c.get_status() == HTTPClient.STATUS_CONNECTED:
			_pide_ya()
			return
		c.close()
		_host = host
		var puerto := 443 if tls else 80
		if host.contains(":"):
			puerto = int(host.get_slice(":", 1))
			host = host.get_slice(":", 0)
		if c.connect_to_host(host, puerto, TLSOptions.client() if tls else null) != OK:
			_falla()
			return
		fase = 1

	func _pide_ya() -> void:
		llevo = FileAccess.get_size(_nombre() + ".a") if FileAccess.file_exists(_nombre() + ".a") else 0
		var l := PackedStringArray(["User-Agent: " + str(de.marca), "Accept: */*"])
		if llevo > 0:
			if int(trozo[1]) > 0 and llevo >= int(trozo[1]):
				_acaba()
				return
			l.append("Range: bytes=%d-" % llevo)
		_t = Time.get_ticks_msec()
		if c.request(HTTPClient.METHOD_GET, _ruta, l) != OK:
			_falla()
			return
		fase = 2

	func _responde() -> int:
		var cod := c.get_response_code()
		if cod in [301, 302, 303, 307, 308]:
			var a := ""
			for l in c.get_response_headers():
				if l.to_lower().begins_with("location:"):
					a = l.substr(9).strip_edges()
			_saltos += 1
			if a == "" or _saltos > 6:
				_falla()
			else:
				c.close()
				_host = ""
				_abre(a if a.begins_with("http") else de._url.get_slice("/", 0) + "//" + de._url.get_slice("/", 2) + a)
			return 0
		if cod == 404 or cod == 410:          # ya no está: habrá una versión más nueva
			_fallos += 1
			if _fallos >= 3:
				de._caduco = true
			_falla(false)
			return 0
		if cod == 416:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(_nombre() + ".a"))
			_falla()
			return 0
		if cod != 200 and cod != 206:
			_falla()
			return 0
		if cod == 200 and llevo > 0:          # no sabe seguir por donde iba
			de.hechos -= llevo
			llevo = 0
		f = FileAccess.open(_nombre() + ".a", FileAccess.READ_WRITE if llevo > 0 else FileAccess.WRITE)
		if f == null:
			_falla()
			return 0
		f.seek(llevo)
		_t = Time.get_ticks_msec()
		_sin_volcar = 0
		fase = 3
		return _recibe()

	func _recibe() -> int:
		var suma := 0
		for i in 24:
			c.poll()
			var b := c.read_response_body_chunk() if c.get_status() == HTTPClient.STATUS_BODY else PackedByteArray()
			if b.is_empty():
				break
			if not f.store_buffer(b):
				_falla()
				return suma
			suma += b.size()
		llevo += suma
		_sin_volcar += suma
		if suma > 0:
			_t = Time.get_ticks_msec()
			_fallos = 0
			if _sin_volcar > 400000:
				_sin_volcar = 0
				f.flush()
		var fin := int(trozo[1])
		if fin > 0 and llevo >= fin or c.get_status() != HTTPClient.STATUS_BODY and suma == 0:
			f.flush()
			f = null
			if fin > 0 and llevo < fin or c.get_status() in [HTTPClient.STATUS_CONNECTION_ERROR, HTTPClient.STATUS_TLS_HANDSHAKE_ERROR]:
				_falla()          # se ha cortado: a seguir por donde iba
			else:
				_acaba()
		elif Time.get_ticks_msec() - _t > 12000:          # ni un byte en un rato: esa conexión está muerta
			_falla()
		return suma

	func _acaba() -> void:
		var a := _nombre() + ".a"
		var bien := int(trozo[1]) <= 0 or FileAccess.get_size(a) == int(trozo[1])
		if bien and str(trozo[2]) != "":
			bien = FileAccess.get_md5(a) == str(trozo[2])
		if not bien:
			de.hechos -= FileAccess.get_size(a)
			DirAccess.remove_absolute(ProjectSettings.globalize_path(a))
			_malos += 1
			_falla()
			return
		DirAccess.rename_absolute(ProjectSettings.globalize_path(a), ProjectSettings.globalize_path(_nombre()))
		if c.get_status() != HTTPClient.STATUS_CONNECTED:
			c.close()
			_host = ""
		trozo = []
		fase = 0

	func _falla(sube := true) -> void:
		if f != null:
			f.flush()
			f = null
		c.close()
		_host = ""
		if sube:
			_fallos += 1
		fase = 0
		_hasta = Time.get_ticks_msec() + mini(8000, 500 << mini(_fallos, 4))
