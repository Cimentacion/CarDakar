extends Node3D
## MODO HISTORIA. Un viaje de 65 km por trece desiertos, a pie en primera persona y en coche en tercera, solo o con amigos.
## El anfitrión manda en lo que es de todos (qué se ha cogido, cuánta gasolina queda, los coches); cada uno lleva su dinero y su mochila.

const Ca := preload("res://scripts/HiCarrera.gd")
const Panel_ := preload("res://scripts/HiPanel.gd")
const Tipo := preload("res://scripts/HiTipo.gd")
const Mo := preload("res://scripts/HiModelos.gd")
const Hd := preload("res://scripts/HiDatos.gd")
const Cosas := preload("res://scripts/HiCosas.gd")
const Audio := preload("res://scripts/Audio.gd")
const Extra := preload("res://scripts/HiExtra.gd")
const Bandidos := preload("res://scripts/HiBandidos.gd")
const Ef := preload("res://scripts/HiEfecto.gd")
const Mu := preload("res://scripts/HiMuda.gd")
const Armas := preload("res://scripts/HiArmas.gd")
const Ag := preload("res://scripts/HiAgua.gd")
const Rio := preload("res://scripts/HiRio.gd")
const Ciudad := preload("res://scripts/HiCiudad.gd")
const RUTA := "user://historia.dat"
const VERSION := 1
const LZ := 4096.0
const OJO := 1.62
const NOM := Hd.NOM
const COLORES := [Color(1.0, 0.72, 0.25), Color(0.45, 0.80, 1.0), Color(0.6, 0.95, 0.5), Color(1.0, 0.55, 0.75), Color(0.8, 0.65, 1.0), Color(0.95, 0.95, 0.6)]
const CON_COCHE := ["casa", "ruina", "silo", "estacion", "motel", "fuerte", "mina", "bunker", "contenedores", "gasolinera", "taller", "ermita", "caravana", "torre_agua", "desguace", "petroleo", "descarrilado", "feria", "radar", "cohete", "barco", "pueblo", "palacio", "convoy"]

signal sale(txt: String)
signal comparte

var rol := "solo"          # solo, host, cliente
var yo := 1
var ca          # HiCarrera
var mu          # HiMundo
var pn          # HiPanel
var ban          # HiBandidos
var ex          # HiExtra: cable, manguera y vuelta a la carretera
var arm          # HiArmas: lo que llevo en la mano para defenderme
var rio          # HiRio: el agua y el calor
var ci          # HiCiudad: lo que se aparta en Valdesol
var paseo := false          # un paseo por la ciudad desde el menú: empieza en sus puertas y no se guarda
var capa: CanvasLayer
var cam: Camera3D
var plan: Array = []
var listo := false
var E := {}          # lo de todos
var Y := {}          # lo mío
var gente := {}          # id de red → {nom, n (color), nodo, p, yaw, cab, modo, vel, coche, mano…}
var noms := {}
# yo
var p := Vector3.ZERO          # los pies, desde el sector base
var v := Vector3.ZERO
var yaw := 0.0
var cab := 0.0
var suelo := true
var coche := -1          # en qué coche voy
var conduce := false
var empuja_t := 0.0
var luz_on := false
var _bob := 0.0
var _baja_ojo := 0.0
var _cam_giro := Vector2.ZERO          # lo que se ha girado la cámara del coche a mano
var _cam_t := 9.0
var _cam_yaw := 0.0
var _cam_p := Vector3.ZERO
var _cam_d := 0.0
var _cam_alza := 0.0
var _obj := {}
var _hace_t := 0.0
var _hace_que := ""
var _hace_f := Callable()
var _hace_d := 1.0
var _echa := 0.0          # litros que faltan por contar al tanque
var _echa_t := 0.0
var _vistas := {}          # botín a la vista: clave → {n, c, p}
var _mira_t := 0.0
var _red_t := 0.0
var _guarda_t := 15.0
var _yo_t := 4.0
var _seguro := Vector3(1e9, 0, 0)          # último sitio bueno (absoluto)
var _seguro_t := 0.0
var _sector := -1
var _manos: Node3D
var _mano_i: MeshInstance3D
var _mano_d: MeshInstance3D
var _mano_n: Node3D
var _mano_c := "?"
var _m_mano: ShaderMaterial
var _foco: SpotLight3D
var _foco_c: SpotLight3D
var _notas := {}
var _claves_notas: Array = []
var _negro := 1.0
var _arma_nueva := false
var _paso_t := 0.0
var _haz: MeshInstance3D
var _pend := {}          # lo que he pedido al anfitrión y aún no ha contestado
var _prueba := {}
var _cola: Array = []
var _vacios := {}          # huecos donde no hay nada


# ------------------------------------------------------------------ empezar

static func hay_partida() -> bool:
	return FileAccess.file_exists(RUTA)


static func resumen_partida() -> String:
	var d := _lee()
	if d.is_empty():
		return ""
	var y: Dictionary = d.get("gente", {}).get("yo", {})
	return "Kilómetro %d · %d €" % [int(float(y.get("max", 0.0)) / 1000.0), int(y.get("dinero", 0))]


static func _lee() -> Dictionary:
	var f := FileAccess.open(RUTA, FileAccess.READ)
	if f == null:
		return {}
	var d = f.get_var()
	return d if d is Dictionary and int(d.get("v", 0)) == VERSION else {}


func empieza(rol_: String, nueva: bool, mundo := {}) -> void:
	rol = rol_
	yo = Red.mi_id if rol != "solo" else 1
	process_mode = Node.PROCESS_MODE_ALWAYS
	ca = Ca.new()
	add_child(ca)
	ca.process_mode = Node.PROCESS_MODE_DISABLED
	await ca.prepara()
	mu = ca.mu
	plan = mu.plan()
	_mide_lejos()
	mu.quien = func(): return cam.global_position if cam != null else p
	cam = Camera3D.new()
	cam.near = 0.06
	cam.far = 4600.0
	cam.fov = 70.0
	add_child(cam)
	_reparte_notas()
	if rol == "cliente":
		E = mundo["E"]
		Y = mundo["Y"]
	else:
		E = {} if nueva else _lee()
		if E.is_empty():
			E = _mundo_nuevo()
		for c: Dictionary in (E["coches"] as Dictionary).values():
			c["dueno"] = 1
			c["asientos"] = []
			c["cfg"]["hi"] = true
		Y = E["gente"]["yo"]
		_pon_regalos(E, float(Y.get("max", 0.0)))
		Ciudad.estrena(E, LZ)
	if not Y.has("armas"):          # una partida de antes: el revólver del abuelo, con tres balas
		Y["armas"] = {"revolver": 3}
		_arma_nueva = true
		Y["muni"] = {"balas": 0, "cartuchos": 0}
		Y["arma"] = ""
	mu.corre_origen.connect(func(k): p.z -= k * LZ; _cam_p.z -= k * LZ; _limpia_vistas())
	var a: Array = Y["p"]
	mu.muda(clampi(floori(float(a[2]) / LZ), 0, 12))
	p = _loc(Vector3(a[0], a[1], a[2]))
	yaw = float(Y.get("yaw", 0.0))
	cam.global_position = p + Vector3(0, OJO, 0)
	while true:
		if ca.cancelada:
			return
		mu.atiende([p], true)
		mu.monta_mas(14000)
		ca.progreso = 0.5 + 0.45 * clampf(float(mu.sec.size()) / 3.0, 0.0, 1.0)
		var k := clampi(floori(p.z / LZ) + mu.base, 0, 12)
		if mu.sec.has(k) and mu.pide.is_empty() and mu._paso_cola.is_empty():
			break
		await get_tree().process_frame
	if a[1] < -900.0:          # partida nueva: dentro de casa, junto a la mesa
		_en_casa()
	_manos_nuevas()
	capa = CanvasLayer.new()
	capa.layer = 20
	add_child(capa)
	pn = Panel_.new()
	pn.h = self
	capa.add_child(pn)
	ex = Extra.new()
	ex.h = self
	add_child(ex)
	ban = Bandidos.new()
	ban.h = self
	add_child(ban)
	arm = Armas.new()
	arm.h = self
	cam.add_child(arm)
	rio = Rio.new()
	rio.h = self
	add_child(rio)
	ci = Ciudad.new()
	ci.h = self
	add_child(ci)
	ca.process_mode = Node.PROCESS_MODE_INHERIT
	ca.progreso = 1.0
	cam.make_current()
	_coches_cerca(true)
	listo = true
	if mundo.has("noms"):
		_pon_gente(mundo["noms"])
	for q: Array in _cola:
		red_mensaje(q[0], q[1])
	_cola.clear()
	if rol == "cliente":
		Red.enviar({"t": "hi", "q": "aqui"}, 1)
		pn.avisa("Estás en el viaje de " + str(noms.get(1, "tu amigo")), Panel_.VERDE)
	if _arma_nueva:
		pn.avisa("Llevas un revólver con tres balas: " + ("botón ARMA" if pn.tactil else "tecla 1"), Panel_.AMBAR, "a:revolver", 9.0)
	if E.get("faro", false):
		_enciende_haz()
	for q in OS.get_environment("PYC_GUION").split(";", false):   # TODO-TESTEO
		_gui.append(q.strip_edges().split(":"))
		_prueba["si"] = true


## A cada parada le apunta cuánto se aparta del camino y hacia qué lado queda
func _mide_lejos() -> void:
	for q: Dictionary in plan:
		for s: Array in q["sitios"]:
			if s.size() > 5:
				continue
			var l: PackedVector2Array = q["lineas"][int(s[3])]
			var o := Vector2(s[1], s[2])
			var me := INF
			var la := 0.0
			for i in l.size() - 1:
				var a := Geometry2D.get_closest_point_to_segment(o, l[i], l[i + 1])
				if a.distance_to(o) < me:
					me = a.distance_to(o)
					la = (l[i + 1] - l[i]).cross(o - a)
			s.append(me)
			s.append(1 if la < 0.0 else -1)          # +1 = a la izquierda según se va al norte


func _mundo_nuevo() -> Dictionary:
	randomize()
	var s := randi() & 0xFFFFFF
	var o := {"v": VERSION, "semilla": s, "tomado": {}, "tanque": {}, "coches": {}, "suelo": {}, "sig": 1, "faro": false, "t": 0.0, "vendido": {}, "ciudad": 1, "gente": {"yo": _yo_nuevo()}}
	# el coche del principio y, por el camino, dos abandonados en cada desierto
	var c := Hd.coche_inicial(0)
	c["sitio"] = [0, _casa_i(), true]
	o["coches"][1] = c
	var n := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	for k in 13:
		var l: Array = []
		var si: Array = plan[k]["sitios"]
		for i in si.size():
			if si[i][0] in CON_COCHE and not (k == 0 and si[i][0] == "casa"):
				l.append(i)
		for q in 2:
			if l.is_empty() or n >= Hd.COCHES.size() + 1:
				break
			var i: int = l[rng.randi() % l.size()]
			l.erase(i)
			c = Hd.abandonado(s, n, k)
			c["sitio"] = [k, i, false]
			n += 1
			o["coches"][n + 1] = c
	o["sig"] = n + 10
	_pon_regalos(o, 0.0)
	if paseo:
		var z := Ciudad.K * LZ + 742.0
		o["coches"][1].merge({"p": [-15.0, 0.3, z], "yaw": 0.0, "comb": 16.0, "aceite": 1.0, "agua": 1.0}, true)
		o["coches"][1]["cfg"]["ruedas"] = "all_terrain"
		var y: Dictionary = o["gente"]["yo"]
		y.merge({"p": [-12.2, 0.1, z - 4.0], "yaw": -0.25, "dinero": 400, "armas": {"revolver": 6, "escopeta": 2}, "muni": {"balas": 9, "cartuchos": 5}, "max": float(plan[0]["largo"]) + float(plan[1]["largo"]) + float(plan[2]["largo"]) + float(plan[3]["largo"]) + 760.0}, true)
	return o


## La berlina negra, la cosechadora y el camión: en el desguace que hay nada más salir. En una partida ya empezada, en la próxima parada
func _pon_regalos(e: Dictionary, av: float) -> void:
	if e.has("regalos"):
		return
	e["regalos"] = true
	var k := 0
	var s := -1
	if av < 700.0:
		for i in plan[0]["sitios"].size():
			if plan[0]["sitios"][i][0] == "desguace":
				s = i
	else:
		var q := av
		while k < 12 and q > float(plan[k]["largo"]):
			q -= float(plan[k]["largo"])
			k += 1
		var me := INF
		var k0 := k
		for kk in [k0, mini(k0 + 1, 12)]:
			for i in plan[kk]["sitios"].size():
				var x: Array = plan[kk]["sitios"][i]
				var d := float(x[4]) + (float(plan[k0]["largo"]) if kk > k0 else 0.0) - q
				if int(x[3]) == 0 and d > 120.0 and d < me and x[0] != "faro":
					me = d
					k = kk
					s = i
			if s >= 0:
				break
	for n in 3:
		var c := Hd.regalo(n)
		c["sitio"] = [k, s, false] + ([[-9.5, 17.5, 1.25], [0.6, 18.0, 1.5], [10.4, 18.4, 1.7]][n] if av < 700.0 else [])
		c["dueno"] = 1
		c["asientos"] = []
		e["coches"][901 + n] = c


func _yo_nuevo() -> Dictionary:
	return {"dinero": 60, "mochila": [], "mano": "", "max": 0.0, "p": [0.0, -999.0, 60.0], "yaw": 0.0, "coche": -1, "notas": [], "km": 0.0, "litros": 0.0, "piezas": 0, "gastado": 0, "armas": {}, "muni": {"balas": 0, "cartuchos": 0}, "arma": ""}


func _casa_i() -> int:
	var si: Array = plan[0]["sitios"]
	for i in si.size():
		if si[i][0] == "casa":
			return i
	return 0


func _en_casa() -> void:
	var si: Dictionary = mu.sec[0]["sitios"][_casa_i()]
	var n: PackedFloat32Array = _notas_de(si)
	var q := Vector3(0, 0.3, 1.5) if n.is_empty() else Vector3(n[0], 0.3, n[2])
	# de pie, a un paso de la mesa, mirando la carta
	for r: float in [1.1, 1.5, 0.8]:
		for a in 12:
			var o := q + Vector3(sin(a * TAU / 12.0), 0, cos(a * TAU / 12.0)) * r
			var w: Vector3 = mu.de_sitio(si, o)
			var y: float = mu.piso(w, 0.5)
			var z: Vector3 = mu.aparta(w, 0.34, y + 0.4, y + 1.7)
			if Vector2(z.x - w.x, z.z - w.z).length() < 0.02 and y > float(si["p"].y) - 0.1 and y - float(si["p"].y) < 0.6:
				p = Vector3(w.x, y, w.z)
				var d: Vector3 = mu.de_sitio(si, q) - p
				yaw = atan2(d.x, d.z)
				if not n.is_empty():
					cab = atan2(float(si["p"].y) + n[1] - p.y - OJO, Vector2(d.x, d.z).length())
					var re := _abs(mu.de_sitio(si, Vector3(n[0], n[1] + 0.004, n[2]) + Vector3(-d.z, 0, d.x).normalized().rotated(Vector3.UP, -float(si["giro"])) * 0.34))
					E["suelo"]["s_abuelo"] = ["a:revolver:3", re.x, re.y, re.z]          # al lado de la carta, lo que te deja para el camino
				return
	p = mu.de_sitio(si, Vector3(0, 0, float(si["R"]) * 0.6))
	p.y = mu.piso(p + Vector3(0, 1, 0))


static func _notas_de(si: Dictionary) -> PackedFloat32Array:
	var o := PackedFloat32Array()
	for q in si["mo"]["notas"]:
		for w in q:
			o.append(float(w))
	return o


## Qué dice cada papel: van en orden de viaje
func _reparte_notas() -> void:
	var i := 0
	for k in plan.size():
		var l: Array = plan[k]["sitios"].duplicate()
		var orden := range(l.size())
		orden.sort_custom(func(a, b): return float(l[a][4]) < float(l[b][4]))
		for s: int in orden:
			var mo = Mo.obra().get_meta("c_" + str(l[s][0]))
			for j in (mo["notas"] as Array).size():
				var cl := "%d:%d:%d" % [k, s, j]
				if l[s][0] == "faro":
					_notas[cl] = Hd.NOTAS.size() - 1
				else:
					_notas[cl] = mini(i, Hd.NOTAS.size() - 2) if i < Hd.NOTAS.size() - 1 else 1 + i % (Hd.NOTAS.size() - 2)
					i += 1


func termina() -> void:
	guarda()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Cosas.suelta()
	Mo.suelta()
	Tipo.suelta()
	Armas.suelta()


func guarda() -> void:
	if not listo or rol == "cliente" or paseo:
		return
	_apunta_yo()
	for id: int in ca.vivos:
		_apunta_coche(id)
	var d := E.duplicate(true)
	for c: Dictionary in (d["coches"] as Dictionary).values():
		c.erase("dueno")
		c.erase("asientos")
	var f := FileAccess.open(RUTA + ".tmp", FileAccess.WRITE)
	if f == null:
		return
	f.store_var(d)
	f.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(RUTA + ".tmp"), ProjectSettings.globalize_path(RUTA))


func _apunta_yo() -> void:
	var a := _abs(p)
	Y["p"] = [a.x, a.y, a.z]
	Y["yaw"] = yaw
	Y["coche"] = coche


# ------------------------------------------------------------------ sitios y números

func _abs(q: Vector3) -> Vector3:
	return q + Vector3(0, 0, mu.base * LZ)


func _loc(q: Vector3) -> Vector3:
	return q - Vector3(0, 0, mu.base * LZ)


func a_pie() -> bool:
	return coche < 0


func num(x: float) -> String:
	return Hd.num(x)


func _k_de(q: Vector3) -> int:
	return clampi(floori(q.z / LZ) + mu.base, 0, 12)


func _vh(id: int) -> Dictionary:
	return E["coches"].get(id, {})


func mia(id: int) -> bool:
	return int(_vh(id).get("dueno", 1)) == yo


func _justo(s: Array) -> Array:
	var si: Dictionary = mu.sec[int(s[0])]["sitios"][int(s[1])]
	var o: Vector3 = mu.de_sitio(si, Vector3(s[3], 0.0, s[4]))
	o.y = mu.altura(o.x, o.z)
	return [o, float(si["giro"]) + float(s[5])]


## Un hueco despejado y llano al lado de un sitio, siempre el mismo
func _hueco(k: int, i: int, n: int, radio: float, semi: float, cochera: bool) -> Array:
	var si: Dictionary = mu.sec[k]["sitios"][i]
	if cochera:
		for q: Array in si["mo"]["serv"]:
			if str(q[0]) == "coche":
				var o: Vector3 = mu.de_sitio(si, Vector3(q[1], 0.0, q[3]))
				o.y = mu.altura(o.x, o.z)
				return [o, float(si["giro"]) + float(q[4])]
	var me := [Vector3.ZERO, 0.0]
	var nota := INF
	for a in 40:
		var an := a * 2.39996 + n * 1.7
		var r := float(si["R"]) * (0.62 + 0.42 * fmod(a * 0.37, 1.0)) + 1.0
		var o: Vector3 = mu.de_sitio(si, Vector3(sin(an) * r, 0, cos(an) * r))
		o.y = mu.altura(o.x, o.z)
		var g := an + 1.3 + float(si["giro"])
		var mal := absf(o.y - float(si["p"].y)) * 1.5
		for s: float in [-1.0, 0.0, 1.0]:
			var w := o + Vector3(sin(g), 0, cos(g)) * semi * s
			var z: Vector3 = mu.aparta(w, radio + 0.3, o.y + 0.25, o.y + 2.0)
			mal += Vector2(z.x - w.x, z.z - w.z).length() * 6.0 + absf(mu.altura(w.x, w.z) - o.y)
			mal += maxf(0.0, -mu._estorba(w + Vector3(0, 0.5, 0), radio).x) * 4.0
		var ce: Array = mu.cerca(o)
		mal += maxf(0.0, 9.0 - absf(float(ce[3]))) * 0.6
		if mal < nota:
			nota = mal
			me = [o, g]
		if mal < 0.35:
			break
	return me


# ------------------------------------------------------------------ cada fotograma

func _process(dt: float) -> void:
	if not listo:
		return
	dt = minf(dt, 0.1)
	E["t"] = float(E["t"]) + dt
	_negro = move_toward(_negro, 0.0, dt * 1.2)
	pn.negro = _negro
	var quiere := Input.MOUSE_MODE_CAPTURED if pn.panel.is_empty() and not pn.tactil and DisplayServer.window_is_focused() else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != quiere and _prueba.is_empty():
		Input.mouse_mode = quiere
	# el origen se muda con el que juega aquí
	var z := p.z / LZ
	if z < -0.02 or z > 1.02:
		mu.muda(clampi(floori(z) + mu.base, 0, 12))
	mu.atiende([p])
	_guion(dt)
	_consejos(dt)
	_botones()
	if a_pie():
		if mu.hay_suelo(p):
			_anda(dt)
		_ojo(dt)
	else:
		_al_volante(dt)
	_camara(dt)
	arm.paso(dt)
	rio.paso(dt)
	ci.paso(dt)
	_haciendo(dt)
	_otros(dt)
	_mira_t -= dt
	if _mira_t <= 0.0:
		_mira_t = 0.35
		_coches_cerca()
		_botin_cerca()
		_progreso()
		_oye()
	_luces()
	ex.paso(dt)
	ban.paso(dt)
	if mu.hay_suelo(p):
		_vuelve_a_sitio(dt)
	_red(dt)
	_guarda_t -= dt
	if _guarda_t <= 0.0:
		_guarda_t = 20.0
		guarda()


## Lo justo para saber qué hacer, una vez cada cosa
func _consejos(dt: float) -> void:
	if not _prueba.is_empty() or not pn.panel.is_empty():
		return
	_cons_t -= dt
	if _cons_t > 0.0:
		return
	_cons_t = 0.5
	if not Y.has("tips"):
		Y["tips"] = []
	var c: CocheSim = ca.vivos.get(coche)
	for q: Array in [["mover", a_pie(), "Izquierda: andar · derecha: mirar · a tope: correr" if pn.tactil else "WASD andar · ratón mirar · MAYÚS correr · E usar"],
			["busca", a_pie() and (Y["notas"] as Array).size() > 0, "Registra la casa: hay cosas para el coche"],
			["pon", a_pie() and (not (Y["mochila"] as Array).is_empty() or Y["mano"] != ""), "Al lado del coche, PIEZAS: poner, guardar en el maletero o usar" if pn.tactil else "Al lado del coche, Q: poner, guardar en el maletero o usar"],
			["conduce", not a_pie() and conduce, "Arriba tienes la próxima parada. La gasolina no sobra"],
			["empuja", a_pie() and int(Y.get("ult", -1)) >= 0 and _coche_al_lado() >= 0, "Los coches se empujan" + (" con el botón EMPUJA" if pn.tactil else " manteniendo F")],
			["cable", a_pie() and ca.coches.size() > 1 and _coche_al_lado() >= 0 and ex._otro(_coche_al_lado(), 8.0) >= 0, "Con CABLE enganchas un coche a otro y lo remolcas. En PIEZAS › COCHE le pasas gasolina"],
			["arma", a_pie() and not (Y["armas"] as Dictionary).is_empty(), "ARMA: sacar y guardar. Las balas son contadas: no las gastes en bandidos que puedas atropellar" if pn.tactil else "Rueda o 1-4: sacar y guardar el arma · clic disparar · clic derecho apuntar · R recargar"],
			["calor", c != null and conduce and rio.ca > 0.5, "Aquí el motor se calienta casi el doble: suelta el pie, vigila el agua y no te pares en cuesta"],
			["rio", rio.cerca_agua, "Cuanto más aire meta el motor, más hondo puedes vadear. A un lado del camino cubre menos"],
			["muro", ci.falta_puerta(), "El camino pasa por la ciudad. Una de las cinco bocas del muro se despeja a mano; otra, tirando del camión con el cable"],
			["aparta", ci._dentro and not ci.cerca.is_empty(), "Lo que corta la calle se aparta a mano o, si es ligero, de un golpe con el coche. Lo que pesa, con el cable. Todo hace ruido"],
			["tapias", ci._dentro and a_pie(), "Fíjate en los tejados y las fachadas: dicen qué es cada sitio. Muchos están tapiados, pero siempre hay por dónde colarse"],
			["bajo", c != null and conduce and c.combustible < 2.5, "Quedan menos de 3 litros: levanta el pie y gastas menos"]]:
		if q[1] and not q[0] in Y["tips"]:
			Y["tips"].append(q[0])
			pn.avisa(q[2], Panel_.CREMA, "", 6.5)
			_cons_t = 7.0
			return


var _cons_t := 3.0


func _botones() -> void:
	if not pn.panel.is_empty():
		for q in ["usa", "coche", "mochila", "luz", "suelta", "claxon", "salta", "menu", "empuja", "cable", "fuego", "recarga", "arma", "arma_a", "apunta", "arma1", "arma2", "arma3", "arma4"]:
			pn.toma(q)
		return
	if pn.toma("menu"):
		_menu()
	if pn.toma("luz"):
		luz_on = not luz_on
		Audio.ui("clic")
	if a_pie():
		pn.toma("claxon")
		if pn.toma("mochila"):
			_abre_mochila()
		if pn.toma("coche"):
			var id := _coche_al_lado()
			if id >= 0:
				_abre_coche(id)
		if pn.toma("cable"):
			var id := _coche_al_lado(2.2)
			if id >= 0:
				ex.boton(id)
			elif ex.en_mano >= 0:
				ex.boton(ex.en_mano)
		if pn.toma("suelta"):
			_suelta_mano()
		if pn.toma("arma"):
			arm.pasa(1)
		if pn.toma("arma_a"):
			arm.pasa(-1)
		for i in 4:
			if pn.toma("arma%d" % (i + 1)):
				arm.elige(Armas.ORDEN[i])
		pn.toma("apunta")
	else:
		for q in ["coche", "mochila", "suelta", "salta", "empuja", "fuego", "recarga", "arma", "arma_a", "apunta", "arma1", "arma2", "arma3", "arma4"]:
			pn.toma(q)
		if pn.toma("cable"):
			ex.desde_coche()
		if pn.toma("usa"):
			_baja_coche()
		if pn.toma("claxon") and conduce:
			Audio.en("claxon", ca.vivos[coche].pos, 1.0)
			ban.oido(ca.vivos[coche].pos, 110.0)
			_manda_a_todos({"q": "claxon", "id": coche})


# ------------------------------------------------------------------ a pie

func _anda(dt: float) -> void:
	pn.mira *= 1.0 - 0.45 * float(arm.zoom)          # apuntando se gira más despacio
	yaw = wrapf(yaw - pn.mira.x, -PI, PI)
	cab = clampf(cab - pn.mira.y, -1.45, 1.45)
	pn.mira = Vector2.ZERO
	var m: Vector2 = pn.mueve
	if not _hace_f.is_null() and _hace_que != "gasolina":
		m = Vector2.ZERO
	if _prueba.has("ruta") and not (_prueba["ruta"] as Array).is_empty():
		var w: Vector3 = _prueba["ruta"][0]
		var d := Vector2(w.x - p.x, w.z - p.z)
		yaw = atan2(d.x, d.y)
		m = Vector2(0, 1)
		if w.y > 0.0:          # a saltos
			m.y = clampf(d.length() * 0.5, 0.12, 0.42)
			if suelo:
				pn._nuevos["salta"] = true
		_prueba["rt"] = float(_prueba["rt"]) + dt
		if d.length() < 0.22 or float(_prueba["rt"]) > 6.0:
			var si: Dictionary = mu.sitio(p, 9.0)
			print("HI RUTA quedan %d%s  y=%.2f %s dano=%.2f" % [(_prueba["ruta"] as Array).size() - 1, " ATASCADO" if d.length() >= 0.22 else "", p.y - float(si["p"].y) if not si.is_empty() else p.y, mu.a_sitio(si, p) if not si.is_empty() else p, ban.dano])
			_prueba["ruta"].pop_front()
			_prueba["rt"] = 0.0
	var g: bool = Y["mano"] != ""
	var vmax := 6.0 if pn.corre and not g else 3.5 if not g else (3.0 if not pn.corre else 4.0)
	vmax *= (1.0 - 0.45 * float(arm.zoom)) * (1.0 - 0.55 * clampf(rio.moja / 1.1, 0.0, 1.0))
	# empujar un coche
	empuja_t = maxf(0.0, empuja_t - dt)
	var ide := _coche_al_lado(1.0) if pn.tiene("empuja") and suelo else -1
	if ide >= 0 and pn.panel.is_empty():
		var c: CocheSim = ca.vivos[ide]
		var vh := _vh(ide)
		if "ruedas" in vh["falta"]:
			pn.avisa("Sin ruedas no hay quien lo mueva", Panel_.ROJO, "s:repuesto")
		else:
			empuja_t = 0.25
			var f := Vector3(sin(yaw), 0, cos(yaw))
			var s := 1.0 if f.dot(c.adelante()) >= 0.0 else -1.0
			var gi := clampf(wrapf(yaw - (c.yaw if s > 0.0 else c.yaw + PI), -PI, PI), -0.7, 0.7)
			var vel := Ca.empujon(c)
			if mia(ide):
				ca.empujes[ide] = [s, vel * (1.0 + 0.7 * int(vh.get("ayudan", 0) > 0)), 0.2, gi * 0.8]
			elif (vh.get("asientos", []) as Array).is_empty() and not _pend.has("d%d" % ide):
				_pend["d%d" % ide] = 1.0
				_pide({"q": "dueno", "id": ide})
			elif _echa_t <= 0.0:
				_echa_t = 0.15
				_pide({"q": "fuerza", "id": ide, "s": s, "g": gi})
			# se va pegado al coche
			var fr := f * maxf(0.6, absf(c.vf) + 0.35)
			v.x = fr.x
			v.z = fr.z
			m = Vector2.ZERO
	_echa_t -= dt
	if empuja_t <= 0.0:
		var d := Vector3(sin(yaw), 0, cos(yaw)) * m.y + Vector3(-cos(yaw), 0, sin(yaw)) * m.x
		var q := d * vmax
		var ac := 14.0 if suelo else 3.0
		v.x = move_toward(v.x, q.x, ac * dt * maxf(1.0, absf(q.x - v.x) * 0.5))
		v.z = move_toward(v.z, q.z, ac * dt * maxf(1.0, absf(q.z - v.z) * 0.5))
	if pn.toma("salta") and suelo and pn.panel.is_empty():
		v.y = 4.3
		suelo = false
	# moverse: paredes, piedras, coches y cuestas
	var antes := p
	var paso := Vector3(v.x, 0, v.z) * dt
	var h0: float = mu.altura(p.x, p.z)
	var l := Vector2(paso.x, paso.z).length()
	if l > 0.0001:
		var h1: float = mu.altura(p.x + paso.x / l * 0.5, p.z + paso.z / l * 0.5)
		if h1 - h0 > 0.62 and p.y - h0 < 0.4:          # más de 50 grados: no se sube
			var gx: float = mu.altura(p.x + 0.4, p.z) - mu.altura(p.x - 0.4, p.z)
			var gz: float = mu.altura(p.x, p.z + 0.4) - mu.altura(p.x, p.z - 0.4)
			var gn := Vector3(gx, 0, gz).normalized()
			var su := paso.dot(gn)
			if su > 0.0:
				paso -= gn * su
	p += paso
	var o: Vector3 = mu.aparta(p, 0.32, p.y + 0.44, p.y + 1.62)
	p.x = o.x
	p.z = o.z
	var es: Vector3 = mu._estorba(p + Vector3(0, 0.4, 0), 0.3)
	if es.x < 0.0:
		p.x -= es.y * es.x
		p.z -= es.z * es.x
	for c: CocheSim in ca.coches:
		var q := _al_coche(c, p)
		if q[0] < 0.36 and p.y < c.pos.y + c.alto_total * 0.85 and p.y > c.pos.y - 1.7:
			p += (q[1] as Vector3) * (0.36 - float(q[0]))
			var vr := c.vel.dot(q[1])
			if vr > 1.5:          # si te lleva un coche por delante, sales rodando (no pasa nada: es un desierto, no una guerra)
				v += (q[1] as Vector3) * vr * 0.8 + Vector3(0, minf(3.0, vr * 0.25), 0)
				suelo = false
	var s: float = mu.piso(p, 0.44)
	if suelo and p.y - s < 0.5 and v.y <= 0.0:
		_baja_ojo += p.y - s if absf(p.y - s) < 0.5 else 0.0
		p.y = s
		v.y = 0.0
	else:
		v.y -= 13.0 * dt
		p.y += v.y * dt
		suelo = false
		if p.y <= s:
			p.y = s
			if v.y < -6.0:
				_baja_ojo += 0.14
				Audio.en("golpe1", p, 0.4)
			if v.y < -9.6:          # más de tres metros y medio: duele; de veinte no se levanta nadie
				_baja_ojo += 0.25
				Audio.ui("golpe3", 0.7)
				ban.duele((-v.y - 9.6) / 11.5, "caida")
			v.y = 0.0
			suelo = true
	_baja_ojo = lerpf(_baja_ojo, 0.0, 1.0 - exp(-12.0 * dt))
	# cuestas de más de 50 grados: se resbala
	var real := Vector2(p.x - antes.x, p.z - antes.z).length() / maxf(dt, 0.001)
	if suelo:
		_bob += real * dt
		_paso_t += real * dt
		if _paso_t > (1.7 if real < 4.5 else 2.3):
			_paso_t = 0.0
			var duro := p.y > float(mu.altura(p.x, p.z)) + 0.04
			Audio.en("vadea" if rio.moja > 0.06 else "piso%d" % (1 + randi() % 2) if duro else "paso%d" % (1 + randi() % 3), p, 0.34 if real < 4.5 else 0.5, 1.0)


## Distancia de un punto al costado de un coche y hacia dónde queda
static func _al_coche(c: CocheSim, q: Vector3) -> Array:
	var f := Vector3(sin(c.yaw), 0, cos(c.yaw))
	var l := Vector3(f.z, 0, -f.x)
	var d := Vector3(q.x - c.pos.x, 0, q.z - c.pos.z)
	var a := d.dot(f)
	var b := d.dot(l)
	var la: Vector2 = c.get_meta("largo", Vector2(-c.semi - c.radio_c, c.semi + c.radio_c))
	a -= (la.x + la.y) * 0.5          # desde el centro de lo que ocupa
	var L := (la.y - la.x) * 0.5 + 0.05
	var W := c.radio_c
	if absf(a) < L and absf(b) < W:          # dentro: por el lado que esté más cerca
		return [absf(b) - W, l * signf(b), a] if W - absf(b) < L - absf(a) else [absf(a) - L, f * signf(a), a]
	var w := f * (a - clampf(a, -L, L)) + l * (b - clampf(b, -W, W))
	var m := w.length()
	return [m, w / maxf(m, 0.001), a]


func _coche_al_lado(max_d := 1.35) -> int:
	var me := max_d
	var o := -1
	for c: CocheSim in ca.coches:
		if absf(c.pos.y - p.y) > 2.2:
			continue
		var q := _al_coche(c, p)
		if q[0] < me:
			me = q[0]
			o = c.id
	return o


# ------------------------------------------------------------------ qué estoy mirando

func objetivo() -> Dictionary:
	return _obj


func mano_txt() -> String:
	return "" if Y["mano"] == "" else "En brazos: " + Hd.nombre(Y["mano"])


func _ojo(dt: float) -> void:
	if not _hace_f.is_null():
		return
	var o := p + Vector3(0, OJO - _baja_ojo, 0)
	var f := Vector3(sin(yaw) * cos(cab), sin(cab), cos(yaw) * cos(cab))
	var me := {}
	var no := INF
	var l: Array = []
	for cl: String in _vistas:
		var q: Dictionary = _vistas[cl]
		l.append([q["p"], 2.5, {"tipo": "botin", "cl": cl, "c": q["c"]}])
	var si: Dictionary = mu.sitio(p, 5.0)
	if not si.is_empty():
		var i := (mu.sec[int(si["k"])]["sitios"] as Array).find(si)
		for q: Array in si["mo"]["serv"]:
			if str(q[0]) in ["gasolina", "tienda", "taller", "agua", "faro", "manivela"]:
				l.append([mu.de_sitio(si, Vector3(q[1], q[2], q[3])), 2.9, {"tipo": str(q[0]), "si": si, "i": i}])
		var n := _notas_de(si)
		var pn_ := n.size() / maxi(1, (si["mo"]["notas"] as Array).size()) as int
		for j in (si["mo"]["notas"] as Array).size():
			l.append([mu.de_sitio(si, Vector3(n[j * pn_], n[j * pn_ + 1], n[j * pn_ + 2])), 2.2, {"tipo": "nota", "cl": "%d:%d:%d" % [int(si["k"]), i, j]}])
	for q: Array in l:
		var d: Vector3 = q[0] - o
		var m := d.length()
		if m > float(q[1]):
			continue
		var a := acos(clampf(d.dot(f) / maxf(m, 0.01), -1.0, 1.0))
		if a > (0.55 if q[2].has("cl") else 0.85) / maxf(0.55, m) + 0.12:
			continue
		var w := a * 2.2 + m * 0.18
		if w < no:
			no = w
			me = q[2]
	_obj = _texto_de(me)
	if _obj.is_empty():
		var id := _coche_al_lado()
		if id >= 0 and (ci.cerca.is_empty() or ex.en_mano < 0 and ci.cerca["como"] == "cable"):
			_obj = _texto_de({"tipo": "coche", "id": id})
		elif not ci.cerca.is_empty():
			_obj = ci.texto()
		elif rio.moja > 0.05 and cab < -0.35:          # mirando al agua del río
			_obj = _texto_de({"tipo": "agua", "si": {}})
	if not _obj.is_empty() and pn.toma("usa"):
		(_obj["f"] as Callable).call()
	elif pn.toma("usa"):
		pass


func _texto_de(q: Dictionary) -> Dictionary:
	if q.is_empty():
		return {}
	match q["tipo"]:
		"botin":
			var c: String = q["c"]
			var o := {"t": Hd.nombre(c), "s": Hd.desc(c), "acc": [["E", "COGER"]], "f": _coge.bind(q["cl"], c)}
			var mi := _mi_coche()
			if mi >= 0 and not c.begins_with("c:"):
				var ef := Ef.de(_vh(mi), c)
				o["e"] = "En tu coche: " + (str(ef["txt"]) if ef["bien"] else str(ef["no"]))
				o["ec"] = _col_efecto(ef)
			return o
		"nota":
			return {"t": "Un papel escrito", "s": "", "acc": [["E", "LEER"]], "f": _lee_nota.bind(q["cl"])}
		"tienda":
			return {"t": "Tienda", "s": "No hay nadie. Se deja el dinero en el bote", "acc": [["E", "COMPRAR"]], "f": _abre_tienda.bind(q["si"], q["i"])}
		"taller":
			var id := _coche_cerca_de(mu.de_sitio(q["si"], Vector3.ZERO), 24.0)
			return {"t": "Banco de taller", "s": "Mejora y repara lo que lleva puesto el coche" if id >= 0 else "Acerca un coche para trabajar en él", "acc": [["E", "TALLER"]], "f": _abre_taller.bind(q["si"])}
		"agua":
			return {"t": "Agua", "s": "Gratis", "acc": [["E", "COGER"]], "f": _coge_agua.bind(q["si"])}
		"manivela":
			return ci.manivela()
		"faro":
			if E.get("faro", false):
				return {"t": "El faro está encendido", "s": "", "acc": [], "f": func(): pass}
			return {"t": "La palanca del faro", "s": "", "acc": [["E", "ENCENDER"]], "f": _empieza_a.bind("faro", 3.0, func(): _pide({"q": "faro"}))}
		"gasolina":
			var cl := "%d:%d" % [int(q["si"]["k"]), int(q["i"])]
			var l := _tanque(cl, int(q["si"]["k"]), int(q["i"]), str(q["si"]["tipo"]))
			var pr := Hd.litro(int(q["si"]["k"]))
			if l < 0.05:
				return {"t": "Surtidor vacío", "s": "No queda ni una gota", "acc": [], "f": func(): pass}
			var s := "Quedan %s L en el tanque · %s €/L" % [num(l), ("%.2f" % pr).replace(".", ",")]
			if str(Y["mano"]).begins_with("c:garrafa"):
				return {"t": "Llenar el bidón", "s": s, "acc": [["E", "ECHAR"]], "f": _echa_gas.bind(cl, q["si"], -1)}
			var id := _coche_cerca_de(p, 9.0)
			if id < 0:
				return {"t": "Surtidor", "s": s + " · acerca el coche o trae un bidón", "acc": [], "f": func(): pass}
			return {"t": "Echar gasolina al coche", "s": s, "acc": [["E", "ECHAR"]], "f": _echa_gas.bind(cl, q["si"], id)}
		"coche":
			var id: int = q["id"]
			var vh := _vh(id)
			var n := str(Datos.carroceria(str(vh["cfg"]["carroceria"]))["nombre"])
			var fa := Hd.texto_falta(vh)
			var ma: String = Y["mano"]
			var acc: Array = []
			var f := Callable()
			var s := fa
			var oc: Array = vh.get("asientos", [])
			if not ex.manga.is_empty():
				return {"t": n, "s": "Pasando gasolina: %s L" % num(float(ex.manga["l"])), "acc": [["E", "PARAR"]], "f": ex.corta}
			if ex.en_mano >= 0 and ex.en_mano != id:
				return {"t": n, "s": "Engancharle el cable", "acc": [["E", "ENGANCHAR"]], "f": ex.boton.bind(id)}
			if ma.begins_with("c:garrafa") and Hd.valor(ma) < 0.05:
				acc.append(["E", "SACAR"])
				f = ex.al_bidon.bind(id)
				s = "Sacarle gasolina con el bidón"
			elif ma != "":
				acc.append(["E", "PONER" if not ma.begins_with("c:garrafa") else "ECHAR"])
				f = _pon_mano.bind(id)
				s = "Poner: " + Hd.nombre(ma) if not ma.begins_with("c:garrafa") else "Echarle el bidón al depósito"
			elif fa == "":
				acc.append(["E", "SUBIR"])
				f = _sube.bind(id)
				if not oc.is_empty():
					s = "Conduce " + str(noms.get(int(oc[0]), "tu compañero"))
				else:
					var c: CocheSim = ca.vivos.get(id)
					s = "%s L de gasolina" % num(c.combustible if c != null else float(vh["comb"]))
			else:
				f = _abre_coche.bind(id)
				acc.append(["E", "MIRAR" if _vecino(id) < 0 else "MUDARME"])
			if float(vh.get("ahogado", 0.0)) > 0.0 and ma == "":
				s = "Motor ahogado: a empujar hasta lo seco" if Ag.cubre(mu, _loc(Vector3(vh["p"][0], vh["p"][1], vh["p"][2])) if not ca.vivos.has(id) else ca.vivos[id].pos) > 0.14 else "Escurriendo el agua del motor…"
			acc.append(["Q", "PIEZAS"])
			if not "ruedas" in vh["falta"]:
				acc.append(["F", "EMPUJAR"])
				acc.append(["R", ex.texto(id)])
			var ve := _vecino(id) if ma == "" and oc.is_empty() else -1
			var o := {"t": n, "s": s, "acc": acc, "f": f}
			if ve >= 0 and id != int(Y.get("ult", -1)):
				o["e"] = "En PIEZAS › MUDANZA le pasas todo lo del otro coche"
				o["ec"] = Panel_.AMBAR
			return o
	return {}


## Mi coche: el último que he llevado o, si no, el que más cerca esté
func _mi_coche() -> int:
	var u := int(Y.get("ult", -1))
	if E["coches"].has(u):
		return u
	return _coche_cerca_de(p, 200.0)


static func _col_efecto(ef: Dictionary) -> Color:
	if not ef["bien"]:
		return Panel_.GRIS
	return Panel_.VERDE.lightened(0.15) if int(ef["mejor"]) > 0 else (Color(1.0, 0.55, 0.42) if int(ef["mejor"]) < 0 else Panel_.CREMA)


## Los otros coches que hay al lado, sin nadie dentro (para la mudanza): el mío, el primero
func _vecinos(id: int) -> Array:
	var c: CocheSim = ca.vivos.get(id)
	if c == null:
		return []
	var mio := int(Y.get("ult", -1))
	if mio < 0 and rol != "cliente":
		mio = 1
	var l: Array = []
	for x: CocheSim in ca.coches:
		var d := x.pos.distance_to(c.pos)
		if x.id != id and d < 34.0 and (_vh(x.id).get("asientos", []) as Array).is_empty():
			l.append([d - (1000.0 if x.id == mio else 0.0), x.id])
	l.sort_custom(func(a, b): return a[0] < b[0])
	return l.map(func(q): return q[1])


func _vecino(id: int) -> int:
	var l := _vecinos(id)
	return -1 if l.is_empty() else (l[0] if not _muda_de in l else _muda_de)


var _muda_de := -1          # de qué coche se está sacando, si se ha elegido otro a mano

func _nom_coche(id: int) -> String:
	return str(Datos.carroceria(str(_vh(id)["cfg"]["carroceria"]))["nombre"])


func _coche_cerca_de(q: Vector3, r: float) -> int:
	var me := r
	var o := -1
	for c: CocheSim in ca.coches:
		var d := c.pos.distance_to(q)
		if d < me:
			me = d
			o = c.id
	return o


## Una faena que lleva unos segundos (se corta si te mueves o abres otra cosa)
func _empieza_a(que: String, seg: float, f: Callable, son := "herramienta") -> void:
	_hace_que = que
	_hace_t = 0.0
	_hace_d = seg
	_hace_f = f
	if son != "":
		Audio.ui(son, 0.5)


func _haciendo(dt: float) -> void:
	pn._hecho = -1.0
	if _hace_f.is_null():
		return
	if _hace_que == "gasolina":
		if not pn.tiene("usa") or not a_pie() or not _hace_f.call(dt):
			_hace_f = Callable()
			_cuenta_gas(true)
			guarda()
		return
	_hace_t += dt
	pn._hecho = clampf(_hace_t / _hace_d, 0.0, 1.0)
	if _hace_t >= _hace_d:
		var f := _hace_f
		_hace_f = Callable()
		f.call()


# ------------------------------------------------------------------ coger, soltar y poner

func _da(c: String) -> bool:
	var q := Hd.parte(c)
	if q[0] == "a":          # las armas van colgadas: no ocupan
		var n := int(Hd.valor(c))
		if Y["armas"].has(q[1]):
			Y["muni"][Hd.ARMAS[q[1]][4]] = int(Y["muni"][Hd.ARMAS[q[1]][4]]) + n
			pn.avisa("Ya tienes uno igual: te quedas lo que llevaba dentro (%d)" % n if n > 0 else "Ya tienes uno igual", Panel_.CREMA, "a:" + q[1])
		else:
			Y["armas"][q[1]] = n
			Y["arma"] = q[1]
			Y["arma_u"] = q[1]
			pn.titulo(Hd.nombre(c), "%d %s dentro. No hay muchas más" % [n, Hd.ARMAS[q[1]][4] if n != 1 else str(Hd.ARMAS[q[1]][4]).left(-1)] if n > 0 else "Sin munición. Habrá que buscarla")
		Audio.ui("abre_arma", 0.9)
		_yo_t = minf(_yo_t, 0.5)
		return true
	if q[0] == "c" and q[1] in ["balas", "cartuchos"]:
		Y["muni"][q[1]] = int(Y["muni"][q[1]]) + int(Hd.valor(c))
		Audio.ui("mete_bala", 0.9)
		pn.avisa("+" + Hd.nombre(c), Panel_.AMBAR, "a:" + q[1])
		_yo_t = minf(_yo_t, 0.5)
		return true
	if c.begins_with("c:dinero"):
		_paga(-int(Hd.valor(c)))
		Audio.ui("cobro")
		pn.avisa("+%d €" % int(Hd.valor(c)), Panel_.AMBAR, "s:dinero")
		return true
	if Hd.grande(c):
		if Y["mano"] != "":
			return false
		Y["mano"] = c
	else:
		if (Y["mochila"] as Array).size() >= Hd.cap_mochila():
			return false
		Y["mochila"].append(c)
	_yo_t = minf(_yo_t, 0.5)
	return true


func _cabe(c: String) -> bool:
	if c.begins_with("c:dinero") or c.begins_with("a:") or c.begins_with("c:balas") or c.begins_with("c:cartuchos"):
		return true
	return Y["mano"] == "" if Hd.grande(c) else (Y["mochila"] as Array).size() < Hd.cap_mochila()


func _coge(cl: String, c: String) -> void:
	if not _cabe(c):
		Audio.ui("error")
		pn.avisa("Ya llevas algo en brazos" if Hd.grande(c) else "La mochila está llena", Panel_.ROJO)
		return
	if _pend.has(cl):
		return
	_pend[cl] = 2.0
	_pide({"q": "coge", "cl": cl, "c": c})


func _suelta_mano() -> void:
	var c: String = Y["mano"]
	if c == "":
		return
	var f := Vector3(sin(yaw), 0, cos(yaw))
	var q := p + f * 0.9
	var w: Vector3 = mu.aparta(q, 0.25, p.y + 0.3, p.y + 1.0)
	q = Vector3(w.x, 0, w.z)
	q.y = mu.piso(Vector3(q.x, p.y + 0.3, q.z), 0.5)
	Y["mano"] = ""
	_tira(c, q)


func _tira(c: String, q: Vector3) -> void:
	var a := _abs(q)
	_pide({"q": "suelta", "c": c, "p": [a.x, a.y, a.z]})
	Audio.ui("golpe2", 0.35)


## Lo que sobra al montar algo: a los brazos si caben, si no al suelo
func _sobra(l: Array) -> void:
	for c: String in l:
		if _cabe(c):
			_da(c)
		else:
			var a := randf() * TAU
			var q := p + Vector3(sin(a), 0, cos(a)) * 0.9
			q.y = mu.piso(q + Vector3(0, 0.3, 0), 0.5)
			_tira(c, q)


func _pon_mano(id: int) -> void:
	var c: String = Y["mano"]
	if c == "":
		return
	_usa_en(id, c, func(): Y["mano"] = "")


## Usa una cosa en un coche: la monta o la gasta. `gasta` la quita de donde estuviera
func _usa_en(id: int, c: String, gasta: Callable) -> void:
	var vh := _vh(id)
	if vh.is_empty():
		return
	if not (vh.get("asientos", []) as Array).is_empty():
		pn.avisa("Con alguien dentro no", Panel_.ROJO)
		return
	var q := Hd.parte(c)
	if q[0] == "c":
		_consume(id, vh, c, gasta)
		return
	var ensayo := vh.duplicate(true)
	var r := Hd.monta(ensayo, c)
	if not r[0]:
		Audio.ui("error")
		pn.avisa(r[1], Panel_.ROJO)
		return
	_empieza_a("monta", {"m": 4.0, "r": 3.2, "p": 1.6, "n": 2.2}[q[0]], func():
		var v2 := _vh(id)
		var antes: Dictionary = v2["cfg"].duplicate(true)
		var ef := Ef.de(v2, c)
		var r2 := Hd.monta(v2, c)
		if not r2[0]:
			return
		gasta.call()
		_cambia_coche(id)
		_sobra(r2[2])
		Y["piezas"] = int(Y["piezas"]) + 1
		Audio.ui("compra")
		pn.ficha("Puesto: " + Hd.nombre(c), Hd.icono(c), Ef.filas(antes, v2["cfg"]), str(ef["consejo"]) if str(ef["consejo"]) != "" else Hd.desc(c))
		pn.refresca())


func _consume(id: int, vh: Dictionary, c: String, gasta: Callable) -> void:
	var cs: CocheSim = ca.vivos.get(id)
	if cs == null:
		return
	match Hd.parte(c)[1]:
		"aceite":
			if float(vh["aceite"]) > 0.97:
				pn.avisa("Tiene el aceite a tope")
				return
			_empieza_a("aceite", 1.4, func():
				gasta.call()
				_pide({"q": "suma", "id": id, "k": "aceite", "n": 0.5})
				pn.refresca(), "chorro")
		"agua":
			if float(vh["agua"]) > 0.97:
				pn.avisa("El radiador está lleno")
				return
			_empieza_a("agua", 1.4, func():
				gasta.call()
				_pide({"q": "suma", "id": id, "k": "agua", "n": 0.6})
				pn.refresca(), "chorro")
		"garrafa":
			var l := Hd.valor(c)
			var cap := float(cs.st["deposito"])
			var cabe := minf(l, cap - cs.combustible)
			if l < 0.05:
				pn.avisa("Está vacío: llénalo en un surtidor", Panel_.ROJO, "s:garrafa")
				return
			if cabe < 0.1:
				pn.avisa("El depósito está lleno", Panel_.CREMA, "s:garrafa")
				return
			_empieza_a("bidon", 1.0 + cabe * 0.12, func():
				gasta.call()
				_pide({"q": "suma", "id": id, "k": "comb", "n": cabe})
				_sobra(["c:garrafa:%.1f" % maxf(0.0, l - cabe)])
				pn.refresca(), "chorro")
		"rueda":
			var peor := -1
			for k in 4:
				if cs.estado_rueda(k) >= 1.0 or cs.ruedas_fuera[k]:
					peor = k
			if "ruedas" in vh["falta"]:
				pn.avisa("Necesita las cuatro", Panel_.ROJO, "s:repuesto")
				return
			if peor < 0:
				pn.avisa("Las ruedas están bien: guárdala en el maletero", Panel_.CREMA, "s:repuesto")
				return
			_empieza_a("rueda", 3.0, func():
				gasta.call()
				_pide({"q": "rueda", "id": id, "k": peor})
				pn.refresca())
		"kit":
			_empieza_a("kit", 4.0, func():
				gasta.call()
				_pide({"q": "arregla", "id": id})
				pn.avisa("Como nuevo (más o menos)", Panel_.VERDE, "s:tecnico")
				pn.refresca())
		_:
			pn.avisa("Eso es para venderlo en una tienda")


## Este aparato ha cambiado lo que lleva un coche: que se enteren todos
func _cambia_coche(id: int) -> void:
	var vh := _vh(id)
	ca.rehace(id, vh)
	_pide({"q": "coche", "id": id, "d": {"cfg": vh["cfg"], "falta": vh["falta"], "dano": vh.get("dano", [0.0, 0.0, 0.0, 0.0]), "fuera": vh.get("fuera", [false, false, false, false])}})


func _coge_agua(_si: Dictionary) -> void:
	var id := _coche_cerca_de(p, 9.0)
	if id >= 0 and float(_vh(id)["agua"]) < 0.95:
		_empieza_a("agua", 2.0, func():
			_pide({"q": "suma", "id": id, "k": "agua", "n": 1.0})
			pn.avisa("Radiador lleno", Panel_.AZUL), "chorro")
	elif _cabe("c:agua"):
		_empieza_a("agua", 1.2, func(): _da("c:agua"); pn.avisa("Garrafa de agua, a la mochila", Panel_.AZUL), "chorro")
	else:
		pn.avisa("La mochila está llena", Panel_.ROJO)


# ------------------------------------------------------------------ gasolina

func _tanque(cl: String, k: int, i: int, tipo: String) -> float:
	if not E["tanque"].has(cl):
		return Hd.litros(int(E["semilla"]), k, i, tipo, int(E.get("njug", 1)))
	return float(E["tanque"][cl])


var _gas_l := 0.0
var _gas_cl := ""

func _echa_gas(cl: String, si: Dictionary, id: int) -> void:
	_gas_l = 0.0
	_gas_cl = cl
	var i := (mu.sec[int(si["k"])]["sitios"] as Array).find(si)
	var pr := Hd.litro(int(si["k"]))
	if float(Y["dinero"]) < pr * 0.1:
		pn.avisa("No te queda dinero: vende algo", Panel_.ROJO, "s:dinero")
		return
	_hace_que = "gasolina"
	_hace_f = func(dt: float) -> bool:
		var q := 3.2 * dt
		q = minf(q, _tanque(cl, int(si["k"]), i, str(si["tipo"])) - _gas_l)
		q = minf(q, float(Y["dinero"]) / pr)
		if id >= 0:
			var c: CocheSim = ca.vivos.get(id)
			if c == null or c.pos.distance_to(p) > 11.0:
				return false
			q = minf(q, float(c.st["deposito"]) - c.combustible)
			if q <= 0.0005:
				return false
			c.combustible += q
			_gas_coche = id
			pn._hecho = c.combustible / float(c.st["deposito"])
		else:
			var l := Hd.valor(str(Y["mano"]))
			q = minf(q, 20.0 - l)
			if q <= 0.0005:
				return false
			Y["mano"] = "c:garrafa:%.3f" % (l + q)
			pn._hecho = (l + q) / 20.0
		_gas_l += q
		_chorro_t -= dt
		if _chorro_t <= 0.0:
			_chorro_t = 1.2
			Audio.ui("chorro", 0.6)
		Y["dinero"] = float(Y["dinero"]) - q * pr
		_obj["t"] = "%s L   ·   %s €" % [num(_gas_l), num(_gas_l * pr)]
		_obj["s"] = "Quedan %s L en el tanque" % num(maxf(0.0, _tanque(cl, int(si["k"]), i, str(si["tipo"])) - _gas_l))
		return true
	Audio.ui("chorro", 0.6)
	_chorro_t = 1.2


var _chorro_t := 0.0
var _gas_coche := -1

func _cuenta_gas(_fin: bool) -> void:
	if _gas_l > 0.0:
		_pide({"q": "tanque", "cl": _gas_cl, "l": _gas_l})
		if _gas_coche >= 0:
			_pide({"q": "suma", "id": _gas_coche, "k": "comb", "n": _gas_l, "surt": 1})
	_gas_l = 0.0
	_gas_coche = -1
	Y["dinero"] = roundf(float(Y["dinero"]) * 100.0) / 100.0


func _paga(n: int) -> void:
	Y["dinero"] = float(Y["dinero"]) - n
	if n > 0:
		Y["gastado"] = int(Y["gastado"]) + n


# ------------------------------------------------------------------ paneles

func _filas_mias(id: int) -> Array:
	var o: Array = []
	var con := id >= 0
	var llevo: Array = []
	if Y["mano"] != "":
		llevo.append([Y["mano"], "mano", -1])
	for i in (Y["mochila"] as Array).size():
		llevo.append([Y["mochila"][i], "mochila", i])
	for q: Array in llevo:
		var c: String = q[0]
		var b: Array = []
		var ef := Ef.de(_vh(id), c) if con and not c.begins_with("c:") else {}
		if con:
			b.append(["USAR" if c.begins_with("c:") else "PONER", _usa_mio.bind(id, c, q[1]), not c.begins_with("c:chatarra"), Panel_.VERDE])
			b.append(["GUARDAR", _guarda_mio.bind(id, c, q[1]), (_vh(id).get("malet", []) as Array).size() < Hd.cap_maletero(_vh(id)), Panel_.AZUL])
		b.append(["TIRAR", _tira_mio.bind(c, q[1]), true, Color(0.35, 0.37, 0.42)])
		o.append(_con_efecto({"ico": Hd.icono(c), "t": Hd.nombre(c), "s": ("En brazos · " if q[1] == "mano" else "") + Hd.desc(c), "b": b}, ef))
	return o


## Las armas y la munición: se pueden sacar, o dejar en el suelo para el compañero
func _filas_armas() -> Array:
	var o: Array = []
	for id: String in Armas.ORDEN:
		if not Y["armas"].has(id):
			continue
		var n := int(Y["armas"][id])
		o.append({"ico": "a:" + id, "t": "%s   %d / %d" % [Hd.ARMAS[id][0], n, int(Hd.ARMAS[id][3])], "s": Hd.ARMAS[id][1], "b": [["GUARDAR" if Y["arma"] == id else "SACAR", func(): arm.elige(id); pn.refresca(), true, Panel_.VERDE],
			["TIRAR", func(): Y["armas"].erase(id); Y["arma"] = "" if Y["arma"] == id else Y["arma"]; _sobra_al_suelo("a:%s:%d" % [id, n]); pn.refresca(), true, Color(0.35, 0.37, 0.42)]]})
	for id: String in ["balas", "cartuchos"]:
		var n := int(Y["muni"][id])
		if n > 0:
			o.append({"ico": "a:" + id, "t": "%d %s" % [n, id if n != 1 else id.left(-1)], "s": Hd.CONSUMO[id][1], "b": [["DEJAR 1", func(): Y["muni"][id] = int(Y["muni"][id]) - 1; _sobra_al_suelo("c:%s:1" % id); pn.refresca(), true, Color(0.35, 0.37, 0.42)]]})
	o.append({"ico": "a:llave", "t": "Llave de cruz", "s": "No gasta balas. Cuatro golpes, y de cerca", "b": [["GUARDAR" if Y["arma"] == "llave" else "SACAR", func(): arm.elige("llave"); pn.refresca(), true, Panel_.VERDE]]})
	return o


static func _con_efecto(f: Dictionary, ef: Dictionary) -> Dictionary:
	if not ef.is_empty():
		f["e"] = str(ef["txt"]) if ef["bien"] else str(ef["no"])
		f["ec"] = _col_efecto(ef)
		if str(ef["corto"]) != "" and ef["bien"]:
			f["s"] = ef["corto"]
	return f


func _quita_mio(c: String, de: String) -> bool:
	if de == "mano":
		if Y["mano"] != c:
			return false
		Y["mano"] = ""
		return true
	var i := (Y["mochila"] as Array).find(c)
	if i < 0:
		return false
	Y["mochila"].remove_at(i)
	return true


func _usa_mio(id: int, c: String, de: String) -> void:
	_usa_en(id, c, func(): _quita_mio(c, de))


func _guarda_mio(id: int, c: String, de: String) -> void:
	if _quita_mio(c, de):
		_pide({"q": "mete", "id": id, "c": c})
		Audio.ui("golpe2", 0.4)
		pn.refresca()


func _tira_mio(c: String, de: String) -> void:
	if _quita_mio(c, de):
		_sobra_al_suelo(c)
		pn.refresca()


func _sobra_al_suelo(c: String) -> void:
	var a := yaw + randf_range(-0.7, 0.7)
	var q := p + Vector3(sin(a), 0, cos(a)) * 1.0
	q.y = mu.piso(q + Vector3(0, 0.3, 0), 0.5)
	_tira(c, q)


func _abre_mochila() -> void:
	pn.abre({"tit": "MOCHILA", "sub": func(): return "%d de %d cosas pequeñas · lo grande va en brazos" % [(Y["mochila"] as Array).size(), Hd.cap_mochila()], "pest": ["LLEVO", "ARMAS", "VIAJE"], "filas": func(i: int) -> Array:
		if i == 0:
			var o := _filas_mias(_coche_al_lado(3.0))
			return o if not o.is_empty() else [{"txt": "No llevas nada. Busca en los edificios: estanterías, mesas, armarios y rincones."}]
		return _filas_armas() if i == 1 else _filas_viaje()})


func _filas_viaje() -> Array:
	var o: Array = []
	for q: Array in _proximas(6):
		var bn: int = ban.vivos_en(int(q[2]), int(q[4]))
		o.append({"ico": {"gasolinera": "s:garrafa", "surtidor": "s:garrafa", "descarrilado": "s:garrafa", "petroleo": "s:garrafa", "taller": "s:tecnico", "pozo": "gasolina_avion", "torre_agua": "gasolina_avion"}.get(q[0], "s:chatarra"), "t": NOM[q[0]] + (" · %d %s" % [bn, "que no descansan" if q[0] in Bandidos.ZOMBIS else "bandidos"] if bn > 0 else ""), "s": "A %s km · %s%s%s" % [num(float(q[1]) / 1000.0), mu.NOMBRES[int(q[2])], q[3], (" · pista a la %s, %s km hasta allí. Lo mejor del desierto, si te llega la gasolina" if q[0] in Hd.LEJOS else " · fuera del camino, a la %s (%s km)") % ["izquierda" if int(q[6]) > 0 else "derecha", num(float(q[5]) / 1000.0)] if float(q[5]) > 70.0 else ""]})
	o.append({"cab": "HASTA AHORA"})
	o.append({"ico": "s:kilometraje", "t": "%s km de camino" % num(float(Y["max"]) / 1000.0), "s": "De %s en total" % num(float(mu.acum[13]) / 1000.0)})
	o.append({"ico": "s:chatarra", "t": "%d piezas montadas" % int(Y["piezas"]), "s": "%d € gastados" % int(Y["gastado"])})
	if not (Y["notas"] as Array).is_empty():
		o.append({"cab": "PAPELES QUE HAS LEÍDO"})
		for n: int in Y["notas"]:
			o.append({"ico": "s:patrocinio", "t": Hd.NOTAS[n][0], "s": "", "b": [["LEER", _ensena_nota.bind(n), true]]})
	return o


func _lee_nota(cl: String) -> void:
	var n: int = _notas.get(cl, 1)
	if not n in Y["notas"]:
		Y["notas"].append(n)
	_ensena_nota(n)


func _ensena_nota(n: int) -> void:
	pn.abre({"tit": str(Hd.NOTAS[n][0]).to_upper(), "sub": "", "pest": [""], "filas": func(_i: int) -> Array: return [{"txt": Hd.NOTAS[n][1]}]})


func _abre_coche(id: int) -> void:
	_muda_de = -1
	var n := _nom_coche(id).to_upper()
	var ve := _vecino(id)
	# al lado de otro coche y sin ser el mío: lo que se quiere casi siempre es mudarse
	var pri := 3 if ve >= 0 and id != int(Y.get("ult", -1)) and Y["mano"] == "" else 0
	pn.abre({"tit": n, "sub": func(): return _ficha(id), "pest": ["LO QUE LLEVO", "MALETERO", "COCHE", "MUDANZA"], "filas": func(i: int) -> Array:
		if ca.vivos.get(id) == null:
			return [{"txt": "El coche ya no está aquí."}]
		match i:
			0:
				var o := _filas_mias(id)
				return o if not o.is_empty() else [{"txt": "No llevas nada encima. Lo que encuentres por ahí se puede montar aquí mismo, sin taller."}]
			1:
				return _filas_maletero(id)
			3:
				return _filas_muda(id)
		return _filas_coche(id)}, pri)


func _ficha(id: int) -> String:
	var vh := _vh(id)
	var st := Datos.stats(vh["cfg"])
	var fa := Hd.texto_falta(vh)
	return (fa + " · " if fa != "" else "") + "%d CV · tope %d km/h · depósito %s L · gasta %s L/km" % [int(st["hp"]), int(st["top_kmh"]), num(float(st["deposito"])), num(Ef.lkm(st))]


func _filas_maletero(id: int) -> Array:
	var vh := _vh(id)
	var l: Array = vh.get("malet", [])
	var o: Array = [{"cab": "%d de %d huecos" % [l.size(), Hd.cap_maletero(vh)]}]
	for i in l.size():
		var c: String = l[i]
		o.append(_con_efecto({"ico": Hd.icono(c), "t": Hd.nombre(c), "s": Hd.desc(c), "b": [["USAR" if c.begins_with("c:") else "PONER", _usa_malet.bind(id, c), not c.begins_with("c:chatarra"), Panel_.VERDE], ["COGER", _saca_malet.bind(id, c), _cabe(c), Panel_.AZUL]]}, Ef.de(vh, c) if not c.begins_with("c:") else {}))
	return o


func _usa_malet(id: int, c: String) -> void:
	_usa_en(id, c, func(): _pide({"q": "saca", "id": id, "c": c, "nada": true}))


func _saca_malet(id: int, c: String) -> void:
	if _cabe(c):
		_pide({"q": "saca", "id": id, "c": c})


func _filas_coche(id: int) -> Array:
	var vh := _vh(id)
	var cfg: Dictionary = vh["cfg"]
	var cs: CocheSim = ca.vivos.get(id)
	var o: Array = []
	var st := Datos.stats(cfg)
	o.append({"ico": "s:garrafa", "t": "%s de %s L" % [num(cs.combustible), num(float(st["deposito"]))], "s": "Aceite al %d %% · agua al %d %%" % [int(float(vh["aceite"]) * 100.0), int(float(vh["agua"]) * 100.0)],
		"b": [["AL BIDÓN", func(): pn.cierra(); ex.al_bidon(id), str(Y["mano"]).begins_with("c:garrafa") and cs.combustible > 0.2, Panel_.AMBAR], ["AL OTRO COCHE", ex.pasa.bind(id), ex.puede_pasar(id), Panel_.VERDE]]})
	o.append({"txt": "AL BIDÓN: con un bidón en brazos. AL OTRO COCHE: con otro coche a menos de 8 metros sale una manguera."})
	if not "motor" in vh["falta"]:
		o.append({"ico": "m:" + str(cfg["motor"]), "t": str(Datos.motor(str(cfg["motor"]))["nombre"]) + Hd.romanos(Hd.mk(cfg, "motor")), "s": "Averiado: tira a medias. Necesita herramientas o taller" if cfg["roto"] or cs.roto_en_carrera else Hd.desc("m:" + str(cfg["motor"])), "b": [["QUITAR", _quita_pieza.bind(id, "m:"), Y["mano"] == "", Panel_.ROJO]]})
	if not "ruedas" in vh["falta"] and not bool(st["sin_ruedas"]):
		o.append({"ico": "r:" + str(cfg["ruedas"]), "t": str(Datos.ruedas(str(cfg["ruedas"]))["nombre"]), "s": "Gastadas al %d %%%s" % [int(cs.desgaste * 100.0), " · alguna está rota" if cs.planas() > 0 or cs.ruedas_fuera.has(true) else ""], "b": [["QUITAR", _quita_pieza.bind(id, "r:"), Y["mano"] == "", Panel_.ROJO]]})
	o.append({"cab": "PIEZAS DEL MOTOR"})
	for s in cfg["slots"]:
		if s == "":
			o.append({"ico": "s:slot", "t": "Hueco libre", "s": ""})
		else:
			o.append({"ico": s, "t": str(Datos.pieza(s)["nombre"]) + Hd.romanos(Hd.mk(cfg, s)), "s": str(Datos.pieza(s)["desc"]), "e": _aporta(vh, "p:" + str(s))[0], "ec": _aporta(vh, "p:" + str(s))[1], "b": [["QUITAR", _quita_pieza.bind(id, "p:" + str(s)), _cabe("p:" + str(s)), Panel_.ROJO]]})
	o.append({"cab": "LO DEMÁS"})
	for k: String in cfg["niv"]:
		var n := int(cfg["niv"][k])
		if n > 0:
			var d := Datos.nivel_def(k)
			o.append({"ico": k, "t": str(d["nombre"]) + (" · nivel %d de %d" % [n, int(d["max"])] if int(d["max"]) > 1 else ""), "s": str(d["desc"]), "e": _aporta(vh, "n:" + k)[0], "ec": _aporta(vh, "n:" + k)[1], "b": [["QUITAR", _quita_pieza.bind(id, "n:" + k), _cabe("n:" + k), Panel_.ROJO]] if int(d["max"]) == 1 else []})
	return o


static func _aporta(vh: Dictionary, que: String) -> Array:
	var s := Ef.aporta(vh, que)
	return ["Da: " + str(s[0]) if s[0] != "" else "", Panel_.VERDE.lightened(0.15) if s[1] >= 0 else Color(1.0, 0.55, 0.42)]


# ---- mudanza

func _filas_muda(id: int) -> Array:
	var o := _vecino(id)
	if o < 0:
		return [{"txt": "Acerca el otro coche (a menos de 25 metros) y desde aquí le pasas a este todo lo que lleve: motor, ruedas, piezas, gasolina y maletero."}]
	_apunta_coche(id)
	_apunta_coche(o)
	var l := Mu.lista(_vh(o), _vh(id))
	var r: Array = []
	if l.is_empty():
		r.append({"ico": "s:repuesto", "t": "Nada que pasar", "s": "%s no tiene nada mejor que este coche" % _nom_coche(o)})
	else:
		r.append({"ico": "s:repuesto", "t": "Pasarlo todo a este coche", "s": "Saca de: %s. Se queda con lo mejor de los dos" % _nom_coche(o), "b": [["PASAR TODO", _muda.bind(id, o, ""), true, Panel_.VERDE]]})
	for x: int in _vecinos(id):
		if x != o:
			r.append({"ico": "s:chatarra", "t": _nom_coche(x), "s": "También está al lado", "b": [["SACAR DE ESTE", func(): _muda_de = x; pn.refresca(), true, Panel_.AZUL]]})
	if not l.is_empty():
		r.append({"cab": "O DE UNO EN UNO"})
	for q: Array in l:
		r.append({"ico": q[1], "t": q[2], "s": q[3], "b": [["PASAR", _muda.bind(id, o, q[0]), true, Panel_.AZUL]]})
	return r


func _muda(id: int, o: int, que: String) -> void:
	_empieza_a("muda", 4.5 if que == "" else 1.8, func():
		if ca.vivos.get(id) == null or ca.vivos.get(o) == null or _pend.has("muda"):
			return
		_apunta_coche(id)
		_apunta_coche(o)
		var va := _vh(o).duplicate(true)
		var vb := _vh(id).duplicate(true)
		var viejo: Dictionary = va["cfg"].duplicate(true)
		var antes: Dictionary = vb["cfg"].duplicate(true)
		var falta: bool = not (vb["falta"] as Array).is_empty()
		var n := 1
		if que == "":
			n = Mu.todo(va, vb)
		else:
			Mu.haz(va, vb, que)
		_pide({"q": "muda", "id": id, "o": o, "vb": _lleva(vb), "va": _lleva(va)})
		Audio.ui("compra")
		_muda_de = o          # se queda en el que se estaba vaciando
		if que == "":
			Y["ult"] = id
			Y["piezas"] = int(Y["piezas"]) + n
			pn.ficha("Mudanza hecha: %d cosas" % n, "s:repuesto", Ef.filas(viejo, vb["cfg"]), "Comparado con tu coche de antes" if Hd.texto_falta(vb) == "" else Hd.texto_falta(vb))
		else:
			pn.ficha("Pasado", "s:repuesto", Ef.filas(antes, vb["cfg"]) if not falta else [], ""))


## Lo que viaja por la red cuando cambian dos coches a la vez
static func _lleva(vh: Dictionary) -> Dictionary:
	return {"cfg": vh["cfg"], "falta": vh["falta"], "dano": vh.get("dano", [0.0, 0.0, 0.0, 0.0]), "fuera": vh.get("fuera", [false, false, false, false]), "malet": vh.get("malet", []), "comb": vh["comb"], "aceite": vh["aceite"], "agua": vh["agua"]}


func _quita_pieza(id: int, que: String) -> void:
	if not (_vh(id).get("asientos", []) as Array).is_empty():
		return
	if que == "r:":
		var cs: CocheSim = ca.vivos.get(id)
		_vh(id)["cfg"]["desgaste"] = cs.desgaste
	_empieza_a("quita", 1.5, func():
		var c := Hd.quita(_vh(id), que)
		if c != "":
			_cambia_coche(id)
			_sobra([c])
			pn.refresca())


# ---- tienda

func _abre_tienda(si: Dictionary, i: int) -> void:
	var k := int(si["k"])
	pn.abre({"tit": "TIENDA", "sub": "No hay nadie. «Coge lo que pagues»", "pest": ["COMPRAR", "VENDER"], "filas": func(q: int) -> Array:
		var o: Array = []
		if q == 0:
			var l := Hd.tienda(int(E["semilla"]), k, i)
			for j in l.size():
				var c: String = l[j]
				var pr := Hd.precio(c)
				var cl := "%d:%d:%d" % [k, i, j]
				if E["vendido"].has(cl):
					continue
				var mi := _mi_coche()
				o.append(_con_efecto({"ico": Hd.icono(c), "t": Hd.nombre(c), "s": Hd.desc(c) if _cabe(c) else "No te cabe: %s" % ("suelta lo que llevas en brazos" if Hd.grande(c) else "la mochila está llena"), "b": [["%d €" % pr, _compra.bind(cl, c, pr), float(Y["dinero"]) >= pr and _cabe(c)]]}, Ef.de(_vh(mi), c) if mi >= 0 and not c.begins_with("c:") else {}))
			if o.is_empty():
				o.append({"txt": "No queda nada en los estantes."})
			return o
		var id := _coche_cerca_de(mu.de_sitio(si, Vector3.ZERO), 26.0)
		var vende: Array = []
		if Y["mano"] != "":
			vende.append([Y["mano"], "mano"])
		for c: String in Y["mochila"]:
			vende.append([c, "mochila"])
		if id >= 0:
			for c: String in _vh(id).get("malet", []):
				vende.append([c, "malet"])
		for w: Array in vende:
			var c: String = w[0]
			o.append({"ico": Hd.icono(c), "t": Hd.nombre(c), "s": {"mano": "En brazos", "mochila": "En la mochila", "malet": "En el maletero"}[w[1]], "b": [["+%d €" % Hd.venta(c), _vende.bind(c, w[1], id), true, Panel_.VERDE]]})
		if o.is_empty():
			o.append({"txt": "No llevas nada que vender. También vale lo del maletero, si el coche está cerca."})
		return o})


func _compra(cl: String, c: String, pr: int) -> void:
	if float(Y["dinero"]) < pr or not _cabe(c):
		return
	_paga(pr)
	_da(c)
	_pide({"q": "vendido", "cl": cl})
	Audio.ui("compra")
	pn.refresca()


func _vende(c: String, de: String, id: int) -> void:
	if de == "malet":
		_pide({"q": "saca", "id": id, "c": c, "nada": true})
	elif not _quita_mio(c, de):
		return
	_paga(-Hd.venta(c))
	Audio.ui("cobro")
	pn.refresca()


# ---- taller

func _abre_taller(si: Dictionary) -> void:
	var id := _coche_cerca_de(mu.de_sitio(si, Vector3.ZERO), 24.0)
	if id < 0:
		Audio.ui("error")
		pn.avisa("Acerca un coche al taller", Panel_.ROJO, "s:tecnico")
		return
	pn.abre({"tit": "TALLER", "sub": func(): return _ficha(id), "pest": ["MEJORAR", "REPARAR", "LO QUE LLEVO", "PINTURA"], "filas": func(q: int) -> Array:
		if ca.vivos.get(id) == null:
			return [{"txt": "El coche ya no está aquí."}]
		match q:
			0:
				return _filas_mejora(id)
			1:
				return _filas_repara(id)
			2:
				var o := _filas_mias(id)
				return o if not o.is_empty() else [{"txt": "No llevas nada encima."}]
		return _filas_pintura(id)})


func _filas_mejora(id: int) -> Array:
	var cfg: Dictionary = _vh(id)["cfg"]
	var l: Array = []
	if not "motor" in _vh(id)["falta"]:
		l.append("m:" + str(cfg["motor"]))
	var vistas := {}
	for s in cfg["slots"]:
		if s != "" and not vistas.has(s):
			vistas[s] = true
			l.append("p:" + str(s))
	for k: String in cfg["niv"]:
		if int(cfg["niv"][k]) > 0 and int(Datos.nivel_def(k)["max"]) > 1:
			l.append("n:" + k)
	var o: Array = [{"cab": "Solo se mejora lo que ya lleva puesto"}]
	for c: String in l:
		var pr := Hd.mejora(cfg, c)
		var q := Hd.parte(c)
		var n := str(Hd.def(c)["nombre"])
		if q[0] == "n":
			n += " · nivel %d de %d" % [int(cfg["niv"][q[1]]), int(Hd.def(c)["max"])]
		else:
			n += Hd.romanos(Hd.mk(cfg, "motor" if q[0] == "m" else str(q[1])))
		if pr <= 0:
			o.append({"ico": Hd.icono(c), "t": n, "s": "Al máximo", "c": Panel_.VERDE})
			continue
		var ce := cfg.duplicate(true)
		Hd.sube(ce, c)
		var fi := Ef.filas(cfg, ce)
		o.append({"ico": Hd.icono(c), "t": n, "s": str(Hd.def(c).get("desc", "")), "e": Ef.linea(fi) if not fi.is_empty() else "Aquí no cambia nada: gástalo en otra cosa", "ec": Panel_.VERDE.lightened(0.15) if not fi.is_empty() else Color(1.0, 0.55, 0.42), "b": [["%d €" % pr, _mejora.bind(id, c, pr), float(Y["dinero"]) >= pr and not fi.is_empty()]]})
	return o


func _mejora(id: int, c: String, pr: int) -> void:
	if float(Y["dinero"]) < pr:
		return
	_empieza_a("mejora", 1.2, func():
		_paga(pr)
		var antes: Dictionary = _vh(id)["cfg"].duplicate(true)
		Hd.sube(_vh(id)["cfg"], c)
		_cambia_coche(id)
		Audio.ui("compra")
		pn.ficha("Mejorado: " + str(Hd.def(c)["nombre"]), Hd.icono(c), Ef.filas(antes, _vh(id)["cfg"]), "")
		pn.refresca())


func _filas_repara(id: int) -> Array:
	var vh := _vh(id)
	var cs: CocheSim = ca.vivos.get(id)
	var o: Array = []
	var k: int = _k_de(p)
	var roto: bool = vh["cfg"]["roto"] or cs.roto_en_carrera
	var pr := 40 + int(float(Datos.motor(str(vh["cfg"]["motor"]))["precio"]) * 0.12) if roto else 0
	o.append({"ico": "m:" + str(vh["cfg"]["motor"]), "t": "Motor", "s": "Averiado" if roto else "Está bien", "b": [["%d €" % pr, _repara.bind(id, "motor", pr), roto and float(Y["dinero"]) >= pr]]})
	var mal := cs.planas() + cs.ruedas_fuera.count(true)
	var pr2 := 30 * mal + int(cs.desgaste * 60.0)
	o.append({"ico": "s:repuesto", "t": "Ruedas", "s": "%d rotas · gastadas al %d %%" % [mal, int(cs.desgaste * 100.0)], "b": [["%d €" % pr2, _repara.bind(id, "ruedas", pr2), pr2 > 4 and not "ruedas" in vh["falta"] and float(Y["dinero"]) >= pr2]]})
	var a := ceili((1.0 - float(vh["aceite"])) * (22 + 2 * k))
	o.append({"ico": "aceite_freir", "t": "Cambio de aceite", "s": "Al %d %%" % int(float(vh["aceite"]) * 100.0), "b": [["%d €" % a, _repara.bind(id, "aceite", a), a > 1 and float(Y["dinero"]) >= a]]})
	o.append({"ico": "gasolina_avion", "t": "Agua del radiador", "s": "Al %d %%" % int(float(vh["agua"]) * 100.0), "b": [["GRATIS", _repara.bind(id, "agua", 0), float(vh["agua"]) < 0.97]]})
	return o


func _repara(id: int, que: String, pr: int) -> void:
	_empieza_a("repara", 1.6, func():
		_paga(pr)
		match que:
			"motor":
				_pide({"q": "arregla", "id": id, "solo": "motor"})
			"ruedas":
				_pide({"q": "arregla", "id": id, "solo": "ruedas"})
			_:
				_pide({"q": "suma", "id": id, "k": que, "n": 1.0})
		Audio.ui("compra")
		pn.refresca())


func _filas_pintura(id: int) -> Array:
	var o: Array = []
	for i in Hd.COLORES.size():
		var q: Array = Hd.COLORES[i]
		o.append({"ico": "s:pintura", "t": ["Rojo rally", "Mostaza", "Azul viejo", "Verde campo", "Teja", "Gris plomo", "Naranja y crema", "Verde militar"][i], "s": "", "c": Color.html(q[0]).lightened(0.25), "b": [["25 €", _pinta.bind(id, q), float(Y["dinero"]) >= 25]]})
	return o


func _pinta(id: int, q: Array) -> void:
	_paga(25)
	_vh(id)["cfg"]["c1"] = q[0]
	_vh(id)["cfg"]["c2"] = q[1]
	_cambia_coche(id)
	Audio.ui("compra")
	pn.refresca()


# ---- menú

func _menu() -> void:
	pn.abre({"tit": "HISTORIA", "sub": "Se guarda solo" if rol != "cliente" else "La partida es de " + str(noms.get(1, "tu amigo")), "pest": ["VIAJE", "AMIGOS", "OPCIONES"], "filas": func(i: int) -> Array:
		match i:
			0:
				return [{"ico": "remolcador", "t": "Volver a la carretera", "s": "Gratis: te deja en el punto más cercano del camino, con tu coche si lo llevas", "b": [["VOLVER", func(): pn.cierra(); ex.vuelve(), true, Panel_.VERDE]]},
				{"ico": "s:garrafa", "t": "Me he quedado tirado: pedir ayuda por radio", "s": "Te llevan con tu coche a la última parada, con 4 litros. Cuesta la cuarta parte de tu dinero", "b": [["PEDIR", _ayuda, true, Panel_.ROJO]]}]+ _filas_viaje()
			1:
				return _filas_amigos()
		return [{"ico": "faros_serie", "t": "Gráficos: " + ("bajos" if Datos.graficos_bajos else "altos"), "s": "Cambia del todo al volver a entrar", "b": [["CAMBIAR", func(): Datos.graficos_bajos = not Datos.graficos_bajos; Datos.guardar_ajustes(); _escala(); pn.refresca(), true]]},
			{"ico": "altavoces", "t": "Música: " + str(Audio.NOMBRE_VOL[Datos.vol_musica]), "s": "", "b": [["CAMBIAR", func(): Datos.vol_musica = (Datos.vol_musica + 1) % 4; _volumen(); pn.refresca(), true]]},
			{"ico": "altavoces", "t": "Sonido: " + str(Audio.NOMBRE_VOL[Datos.vol_sonido]), "s": "", "b": [["CAMBIAR", func(): Datos.vol_sonido = (Datos.vol_sonido + 1) % 4; _volumen(); pn.refresca(), true]]},
			{"ico": "s:volver", "t": "Guardar y salir", "s": "", "b": [["SALIR", func(): sale.emit(""), true, Panel_.ROJO]]}]})


func _volumen() -> void:
	Datos.guardar_ajustes()
	if Audio.yo != null:
		Audio.yo.volumen()


func _escala() -> void:
	get_viewport().scaling_3d_scale = 0.7 if Datos.graficos_bajos else 1.0


func _filas_amigos() -> Array:
	var o: Array = []
	if rol == "solo":
		o.append({"txt": "Para jugar con un amigo, sal y elige MODO HISTORIA › JUGAR CON UN AMIGO. La partida es la misma: se sigue por donde vas."})
		return o
	o.append({"cab": "CÓDIGO DE LA SALA: " + Red.codigo})
	if rol == "host":
		o.append({"ico": "s:contactos", "t": "Invitar por WhatsApp", "s": "Le llega el código y el enlace del juego", "b": [["MANDAR", func(): comparte.emit(), true, Panel_.VERDE]]})
	for id: int in noms:
		if id == yo:
			continue
		var g: Dictionary = gente.get(id, {})
		var d := _abs(p).distance_to(g.get("p", _abs(p)))
		o.append({"ico": "s:contactos", "t": noms[id], "s": "A %s km" % num(d / 1000.0) if g.has("p") else "Entrando…", "b": [["DAR 50 €", _da_dinero.bind(id, 50), float(Y["dinero"]) >= 50.0], ["DAR 500 €", _da_dinero.bind(id, 500), float(Y["dinero"]) >= 500.0]]})
	if gente.is_empty():
		o.append({"txt": "Aún no hay nadie más. Pásale el código a tu amigo: aparecerá a tu lado."})
	return o


func _da_dinero(id: int, n: int) -> void:
	if float(Y["dinero"]) < n:
		return
	Y["dinero"] = float(Y["dinero"]) - n
	_pide({"q": "dinero", "a": id, "n": n})
	Audio.ui("cobro")
	pn.refresca()


func _ayuda() -> void:
	pn.cierra()
	_paga(int(float(Y["dinero"]) * 0.25))
	var id := coche if coche >= 0 else int(Y.get("ult", -1))
	if coche >= 0:
		_baja_coche(true)
	var cb: Dictionary = ex.con_cable(id)
	if not cb.is_empty():
		_pide({"q": "suelta_g", "id": int(cb["a"]), "b": int(cb["b"])})
	# la última parada por detrás de donde voy
	var k := _k_de(p)
	var s: Dictionary = {}
	var me := INF
	for q in [k, k - 1]:
		if mu.sec.has(q):
			for si: Dictionary in mu.sec[q]["sitios"]:
				if str(si["tipo"]) in Hd.LEJOS:          # al pueblo no va la grúa
					continue
				var z = (q - mu.base) * LZ + float(si["p"].z)
				var d := absf(p.z - z) + (600.0 if z > p.z + 40.0 else 0.0)
				if d < me:
					me = d
					s = si
	if s.is_empty():
		return
	_negro = 1.4
	var i := (mu.sec[int(s["k"])]["sitios"] as Array).find(s)
	var h := _hueco(int(s["k"]), i, 77 + yo % 7, 1.2, 1.4, false)
	p = h[0] + Vector3(cos(h[1]), 0, -sin(h[1])) * 2.4
	p.y = mu.piso(p + Vector3(0, 1.0, 0))
	v = Vector3.ZERO
	yaw = float(h[1]) - PI * 0.5
	if id >= 0 and not _vh(id).is_empty() and (_vh(id).get("asientos", []) as Array).is_empty():
		var a := _abs(h[0])
		_pide({"q": "trae", "id": id, "p": [a.x, a.y, a.z], "yaw": h[1]})
		_pide({"q": "suma", "id": id, "k": "comb", "n": maxf(0.0, 4.0 - float(_vh(id).get("comb", 0.0)))})


# ------------------------------------------------------------------ en el coche

func _sube(id: int) -> void:
	if Y["mano"] != "":
		return
	_pide({"q": "sube", "id": id})


func _baja_coche(ya := false) -> void:
	if coche < 0:
		return
	var c: CocheSim = ca.vivos.get(coche)
	if c != null and absf(c.vf) > 4.0 and not ya and conduce:
		pn.avisa("Frena un poco")
		return
	_pide({"q": "baja", "id": coche})


func _entra(id: int, cond: bool) -> void:
	coche = id
	conduce = cond
	Y["ult"] = id
	_obj = {}
	_hace_f = Callable()
	var c: CocheSim = ca.vivos.get(id)
	if c == null:
		return
	_cam_yaw = c.yaw
	_cam_giro = Vector2.ZERO
	_cam_p = Vector3.INF
	Audio.en("puerta", c.pos, 0.8)
	_manos.visible = false


func _sale() -> void:
	var c: CocheSim = ca.vivos.get(coche)
	coche = -1
	conduce = false
	_manos.visible = true
	if c == null:
		return
	c.gas = 0.0
	c.freno = 0.0
	c.giro = 0.0
	if mia(c.id):
		c.motor_on = false
	ca.con_gente.erase(c.id)
	# por la puerta de su lado, si está libre
	var f := c.adelante()
	var iz := c.izquierda()
	for q: Vector3 in [iz, -iz, -f, f]:
		var d := c.radio_c + 0.5 if absf(q.dot(iz)) > 0.5 else c.semi + c.radio_c + 0.5
		var w := c.pos + q * d + f * (0.3 if absf(q.dot(iz)) > 0.5 else 0.0)
		w.y = mu.piso(Vector3(w.x, c.pos.y + 0.7, w.z), 0.5)
		var z: Vector3 = mu.aparta(w, 0.34, w.y + 0.44, w.y + 1.6)
		if Vector2(z.x - w.x, z.z - w.z).length() < 0.1 and absf(w.y - c.pos.y) < 1.4:
			p = w
			break
		p = w
	v = Vector3.ZERO
	suelo = true
	yaw = c.yaw
	cab = -0.05
	Audio.en("puerta", c.pos, 0.8, 0.94)
	_apunta_coche(c.id)
	if mia(c.id):
		_cuenta_coche(c.id)


var _km_ant := 0.0
var _seco := 0.0
var _lkm := [-1, 0.0, 0.0, 0.0, 0.0]          # lo que gasta de verdad: [coche, media L/km, km de la cuenta, litros de la cuenta, litros que había]

## Kilómetros que quedan con lo que hay en el depósito, según lo que se está gastando
func autonomia() -> float:
	var c: CocheSim = ca.vivos.get(coche)
	if c == null:
		return -1.0
	if int(_lkm[0]) != coche:
		_lkm = [coche, Ef.lkm(c.st), 0.0, 0.0, c.combustible]
	return c.combustible / maxf(0.1, float(_lkm[1]))


func _cuenta_gasto(c: CocheSim, dt: float) -> void:
	autonomia()
	var g := float(_lkm[4]) - c.combustible
	_lkm[4] = c.combustible
	if g < 0.0 or g > 0.5:          # le han echado (o sacado)
		return
	_lkm[3] = float(_lkm[3]) + g
	_lkm[2] = float(_lkm[2]) + absf(c.vf) * dt / 1000.0
	if float(_lkm[2]) > 0.12:
		_lkm[1] = lerpf(float(_lkm[1]), clampf(float(_lkm[3]) / float(_lkm[2]), 0.4, 30.0), 0.22)
		_lkm[2] = 0.0
		_lkm[3] = 0.0


func _al_volante(dt: float) -> void:
	var c: CocheSim = ca.vivos.get(coche)
	if c == null:
		coche = -1
		conduce = false
		_manos.visible = true
		return
	p = c.pos
	if not conduce:
		return
	var vh := _vh(coche)
	ca.con_gente[coche] = true
	var abierto: bool = not pn.panel.is_empty()
	c.gas = 0.0 if abierto else pn.gas
	c.freno = 1.0 if abierto else pn.freno
	c.giro = 0.0 if abierto else pn.giro
	if _prueba.has("auto"):
		_piloto(c)
	if _prueba.has("gas"):
		c.gas = maxf(0.0, _prueba["gas"])
		c.freno = maxf(0.0, -float(_prueba["gas"]))
	if _prueba.has("caza"):
		var me := INF
		for gr: Dictionary in ban._grupos.values():
			for b: Dictionary in gr["l"]:
				var d: Vector3 = b["p"] - c.pos
				if not b["muerto"] and d.length() < me:
					me = d.length()
					var gi := wrapf(atan2(d.x, d.z) - c.yaw, -PI, PI)
					c.giro = clampf(-gi * 2.2, -1.0, 1.0)
					c.gas = 1.0
					if absf(gi) > 0.8 and me < 16.0:          # coge carrerilla
						c.giro = 0.0
	c.luces_on = luz_on or _noche() > 0.2
	if "motor" in vh["falta"] or "ruedas" in vh["falta"]:
		c.gas = 0.0
	rio.al_volante(c, vh, dt)
	if not c.motor_on and (c.gas > 0.05 or c.freno > 0.05 and absf(c.vf) < 0.5) and c.combustible > 0.05 and not "motor" in vh["falta"] and float(vh.get("ahogado", 0.0)) <= 0.0:
		c.motor_on = true
		c.suena("herramienta", 0.35, 0.7)
	# aceite y agua: sin ellos el motor se calienta y acaba rompiéndose
	_cuenta_gasto(c, dt)
	if c.motor_on:
		var km := absf(c.vf) * dt / 1000.0
		vh["aceite"] = maxf(0.0, float(vh["aceite"]) - km * Hd.AGUANTE * (4.0 if c.temp > 1.0 else 1.0))
		vh["agua"] = maxf(0.0, float(vh["agua"]) - km * 0.011 - maxf(0.0, c.temp - 0.82) * 0.012 * dt)
		var fa := clampf(1.0 - float(vh["aceite"]) / 0.18, 0.0, 1.0)
		var fw := clampf(1.0 - float(vh["agua"]) / 0.18, 0.0, 1.0)
		vh["agua"] = maxf(0.0, float(vh["agua"]) - km * 0.022 * rio.ca - float(rio.ca) * 0.00045 * dt)          # donde aprieta el calor, el radiador se bebe el agua
		c.calor_ext = (1.0 + 0.55 * fa) * (1.0 + 0.85 * fw) * (1.0 + 0.95 * float(rio.ca))
		_seco = _seco + dt * c.gas if float(vh["aceite"]) <= 0.001 else 0.0
		if _seco > 75.0:
			_seco = 0.0
			c.romper_motor()
		Y["km"] = float(Y["km"]) + km
	if c.roto_en_carrera and not vh["cfg"]["roto"]:
		vh["cfg"]["roto"] = true
		Audio.en("explosion3", c.pos, 0.7)


func _noche() -> float:
	return clampf(1.0 - mu.dia * 1.35, 0.0, 1.0)


func cuadro() -> Dictionary:
	var c: CocheSim = ca.vivos.get(coche)
	if c == null:
		return {}
	var vh := _vh(coche)
	return {"kmh": c.kmh(), "tope": float(c.st["top_kmh"]), "goma": 0.0 if c.sin_gomas else float(c.st["vel_rueda"]) * 3.6 * 1.10, "atasco": c.atascado(), "marcha": "R" if c.vf < -0.5 else ("N" if not c.motor_on else str(c.marcha)), "motor": c.motor_on, "comb": c.combustible, "cap": c.st["deposito"], "aceite": vh["aceite"], "agua": vh["agua"], "temp": c.temp,
		"ahogado": float(vh.get("ahogado", 0.0)), "traga": rio.traga, "hondo": rio.hondo, "aguanta": rio.aguanta, "grados": rio.grados, "ca": rio.ca, "ruedas": c.planas(), "roto": c.roto_en_carrera or vh["cfg"]["roto"], "conduce": conduce, "cable": ex.texto_coche()}


# ------------------------------------------------------------------ cámara, manos y luces

func _camara(dt: float) -> void:
	if a_pie():
		var b := sin(_bob * 3.4) * 0.022
		var q := p + Vector3(0, OJO - _baja_ojo + absf(b), 0) + Vector3(cos(yaw), 0, -sin(yaw)) * sin(_bob * 1.7) * 0.012
		if empuja_t > 0.0:
			q.y -= 0.22
		cam.global_transform = Transform3D(Basis(Vector3.UP, yaw + PI) * Basis(Vector3.RIGHT, cab), q)
		cam.fov = lerpf(72.0, float(Armas.DE[arm.cual].get("zoom", 72.0)) if arm.cual != "" else 72.0, smoothstep(0.0, 1.0, float(arm.zoom)))
		cam.v_offset = 0.0
		_manos_pon(dt)
		return
	var c: CocheSim = ca.vivos[coche]
	# detrás del coche; con el dedo o el ratón se gira, y al rato de andar vuelve sola
	if (pn.mira as Vector2).length() > 0.0005:
		_cam_giro.x = wrapf(_cam_giro.x - pn.mira.x, -PI, PI)
		_cam_giro.y = clampf(_cam_giro.y - pn.mira.y, -0.75, 0.40)
		_cam_t = 0.0
	pn.mira = Vector2.ZERO
	_cam_t += dt
	if _cam_t > 1.6 and absf(c.vf) > 2.5:
		_cam_giro = _cam_giro.lerp(Vector2.ZERO, 1.0 - exp(-2.4 * dt))
	var rumbo := c.yaw
	var vh := Vector2(c.vel.x, c.vel.z)
	if vh.length() > 5.0 and c.vf > 0.0:
		rumbo = lerp_angle(c.yaw, atan2(c.vel.x, c.vel.z), 0.35)
	_cam_yaw = lerp_angle(_cam_yaw, rumbo, 1.0 - exp(-5.0 * dt))
	var y := _cam_yaw + _cam_giro.x
	var at := 5.4 + c.sitio_camara() + minf(2.2, absf(c.vf) * 0.03)
	var al := 1.55 + minf(4.0, (c.alto_total - 1.4) * 0.65)
	var ca_ := -0.16 + _cam_giro.y
	_cam_alza = move_toward(_cam_alza, float(ex.arrastro()), dt * 0.8)
	at += 1.8 * _cam_alza
	al += 1.5 * _cam_alza
	ca_ -= 0.10 * _cam_alza
	var d := Vector3(sin(y) * cos(ca_), sin(ca_), cos(y) * cos(ca_))
	var o := c.pos + Vector3(0, al, 0)
	if _cam_p == Vector3.INF:
		_cam_p = o
		_cam_d = at
	_cam_p = Vector3(o.x, lerpf(_cam_p.y, o.y, 1.0 - exp(-14.0 * dt)), o.z)
	# que no se meta en una pared ni bajo el suelo
	var li := at
	for i in 8:
		var w := _cam_p - d * at * (i + 1) / 8.0
		if w.y < float(mu.piso(w + Vector3(0, 0.5, 0), 0.0)) + 0.45 and i > 1 or Vector2(mu.aparta(w, 0.25, w.y - 0.2, w.y + 0.2).x - w.x, mu.aparta(w, 0.25, w.y - 0.2, w.y + 0.2).z - w.z).length() > 0.01:
			li = maxf(1.6, at * i / 8.0)
			break
	_cam_d = lerpf(_cam_d, li, 1.0 - exp(-(16.0 if li < _cam_d else 3.0) * dt))
	var q := _cam_p - d * _cam_d
	q.y = maxf(q.y, float(mu.altura(q.x, q.z)) + 0.55)
	if c.golpe > 0.15:
		q += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.10 * c.golpe
	cam.global_transform = Transform3D(Basis.looking_at((c.pos + Vector3(0, al * 0.82, 0) + d * 3.0 - q).normalized(), Vector3.UP), q)
	cam.fov = 66.0 + minf(16.0, absf(c.vf) * 0.22)
	cam.v_offset = -0.13 * _cam_d if pn.tactil else 0.0          # en el móvil el cuadro va en el centro: que no tape el coche


func _manos_nuevas() -> void:
	_m_mano = mu._m_suelto.duplicate()
	_m_mano.set_shader_parameter("dentro", 0.45)
	mu._todos.append(_m_mano)
	mu._luz_k = -1.0
	_manos = Node3D.new()
	_manos.scale = Vector3.ONE * 0.4          # más pequeño y más cerca se ve igual, y no se mete en las paredes
	cam.add_child(_manos)
	_mano_i = Mo.nodo(Mo.suelta_de("g_ante"), _m_mano, mu._m_suelto_v)
	_mano_d = Mo.nodo(Mo.suelta_de("g_ante", true), _m_mano, mu._m_suelto_v)
	for m: MeshInstance3D in [_mano_i, _mano_d]:
		_manos.add_child(m)
		m.visible = false
	_foco = SpotLight3D.new()
	_foco.spot_range = 26.0
	_foco.spot_angle = 30.0
	_foco.light_energy = 3.0
	_foco.light_color = Color(1.0, 0.93, 0.78)
	_foco.shadow_enabled = false
	_foco.visible = false
	add_child(_foco)


## Los brazos: con algo encima, empujando o con la linterna. x a la derecha, y arriba, −z delante
func _manos_pon(dt: float) -> void:
	var c: String = Y["mano"]
	if c.get_slice(":", 1) + c.left(2) != _mano_c:
		_mano_c = c.get_slice(":", 1) + c.left(2)
		if _mano_n != null:
			_mano_n.queue_free()
			_mano_n = null
		if c != "":
			_mano_n = Cosas.nodo(c)
			_manos.add_child(_mano_n)
	var b := Vector3(sin(_bob * 1.7) * 0.012, absf(cos(_bob * 1.7)) * 0.012, 0)
	_manos.position = _manos.position.lerp(b * 0.4, 1.0 - exp(-12.0 * dt))
	var ve := c != "" or empuja_t > 0.0 or _hace_que in ["monta", "quita", "kit", "rueda", "repara", "mejora"] and not _hace_f.is_null()
	_mano_i.visible = ve
	_mano_d.visible = ve or ex != null and ex.en_mano >= 0
	if not ve and _mano_d.visible:          # el gancho, en la derecha
		var pu := Vector3(0.295, -0.315, -0.66)
		var co := Vector3(0.42, -0.545, -0.27)
		var y := (co - pu).normalized()
		var z := (Vector3(-1, 0.3, 0.0) - y * y.dot(Vector3(-1, 0.3, 0.0))).normalized()
		_mano_d.transform = Transform3D(Basis(y.cross(z), y, z), co)
	if _mano_n != null:
		var a := 0.62 if c.begins_with("r:") else 0.50
		_mano_n.position = Vector3(0, -0.60 - (0.32 if c.begins_with("r:") else 0.0), -a - 0.34)
		_mano_n.scale = Vector3.ONE * minf(1.0, 0.56 / Cosas.tam(c))
		_mano_n.rotation = Vector3(0.12, 0.5, 0)
		_mano_n.visible = empuja_t <= 0.0
	if not ve:
		return
	var an := 0.20
	if c != "":
		an = clampf(Cosas.tam(c) * 0.40, 0.13, 0.26) if not c.begins_with("r:") else 0.31
	var ag := sin(Time.get_ticks_msec() * 0.012) * 0.03 if not _hace_f.is_null() else 0.0
	for s: float in [-1.0, 1.0]:
		var m := _mano_i if s < 0.0 else _mano_d
		var pu := Vector3(s * an, -0.42 + (ag * s), -0.72) if c != "" and empuja_t <= 0.0 else Vector3(s * 0.24, -0.20 + ag * s, -0.62)
		var co := Vector3(s * (an + 0.14), -0.56, -0.34)
		var y := (co - pu).normalized()          # la malla cuelga hacia −y desde el codo
		var z := Vector3(-s, 0.2, 0.0) if c != "" and empuja_t <= 0.0 else Vector3(0, -1, 0.1)
		z = (z - y * y.dot(z)).normalized()
		m.transform = Transform3D(Basis(y.cross(z), y, z), co)


func _luces() -> void:
	mu.linterna = []
	var de_noche := _noche()
	if a_pie():
		var f := -cam.global_basis.z
		var o := cam.global_position + cam.global_basis.x * 0.2 - Vector3(0, 0.2, 0)
		if luz_on:
			mu.linterna.append([o, f, 1.5])
		_foco.visible = luz_on
		_foco.global_transform = Transform3D(cam.global_basis, o)
		_foco.light_energy = 2.2
		_foco.spot_range = 24.0
	else:
		var c: CocheSim = ca.vivos.get(coche)
		_foco.visible = c != null and (luz_on or de_noche > 0.2)
		if c != null:
			_foco.global_transform = Transform3D(c.base * Basis(Vector3.UP, PI), c.pos + c.base.y * 1.0 + c.base.z * (c.semi + c.radio_c + 0.2))
			_foco.spot_range = 40.0
			_foco.light_energy = 4.0
	for id: int in gente:
		var g: Dictionary = gente[id]
		if g.get("luz", false) and int(g.get("coche", -1)) < 0 and g.has("nodo"):
			var o: Vector3 = (g["nodo"] as Node3D).global_position + Vector3(0, 1.3, 0)
			var a := float(g["yaw"])
			mu.linterna.append([o, Vector3(sin(a) * cos(float(g["cab"])), sin(float(g["cab"])), cos(a) * cos(float(g["cab"]))), 1.3])


# ------------------------------------------------------------------ lo que hay cerca

func _coches_cerca(todos := false) -> void:
	var k0 := _k_de(p)
	# los que se han quedado lejos
	for id: int in ca.vivos.keys():
		var c: CocheSim = ca.vivos[id]
		if c.pos.distance_to(p) > 430.0 and id != coche or not mu.hay_suelo(c.pos):
			_apunta_coche(id)
			ca.quita(id)
	for id: int in E["coches"]:
		if ca.vivos.has(id):
			continue
		var vh: Dictionary = E["coches"][id]
		if not vh.has("p"):
			var s: Array = vh["sitio"]
			if absi(int(s[0]) - k0) > 1 or not mu.sec.has(int(s[0])):
				continue
			var h := _hueco(int(s[0]), int(s[1]), id, 1.1, 1.5, bool(s[2])) if s.size() < 6 else _justo(s)
			var a := _abs(h[0])
			vh["p"] = [a.x, a.y, a.z]
			vh["yaw"] = h[1]
		var q := _loc(Vector3(vh["p"][0], vh["p"][1], vh["p"][2]))
		if q.distance_to(p) < 340.0 and mu.hay_suelo(q):
			var c: CocheSim = ca.aparece(id, vh, q)
			c.pos.y = maxf(c.pos.y, mu.altura(q.x, q.z)) if vh.get("dueno", 1) == yo else c.pos.y
			c.remoto = not mia(id)
			if not todos:
				break          # uno por vez: montar un coche cuesta



func _apunta_coche(id: int) -> void:
	var c: CocheSim = ca.vivos.get(id)
	var vh := _vh(id)
	if c == null or vh.is_empty():
		return
	var a := _abs(c.pos)
	vh["p"] = [a.x, a.y, a.z]
	vh["yaw"] = c.yaw
	vh["comb"] = c.combustible
	if not "ruedas" in vh["falta"]:
		vh["dano"] = c.ruedas_dano.duplicate()
		vh["fuera"] = c.ruedas_fuera.duplicate()
		vh["cfg"]["desgaste"] = c.desgaste


## El que lleva un coche cuenta de vez en cuando cómo está
func _cuenta_coche(id: int) -> void:
	_apunta_coche(id)
	if rol == "solo":
		return
	var vh := _vh(id)
	_pide({"q": "coche", "id": id, "s": true, "d": {"p": vh["p"], "yaw": vh["yaw"], "comb": vh["comb"], "aceite": vh["aceite"], "agua": vh["agua"], "dano": vh.get("dano", [0.0, 0.0, 0.0, 0.0]), "fuera": vh.get("fuera", [false, false, false, false]), "roto": vh["cfg"]["roto"], "desg": vh["cfg"]["desgaste"], "ahogado": float(vh.get("ahogado", 0.0))}})


## Que a las armas les dé la misma luz que a lo demás
func _luz_armas() -> void:
	for m: ShaderMaterial in Armas._mats.values():
		if not m in mu._todos:
			mu._todos.append(m)
			mu._luz_k = -1.0


func _limpia_vistas() -> void:
	for q: Dictionary in _vistas.values():
		(q["n"] as Node3D).queue_free()
	_vistas.clear()


## Pone en su sitio las cosas que se pueden coger por aquí cerca
func _botin_cerca() -> void:
	var quiere := {}
	var nj := clampi(int(E.get("njug", 1)), 1, 4)          # siendo más, hay más cosas: ningún hueco vacío y algunas de propina
	var k0 := _k_de(p)
	for k in [k0 - 1, k0, k0 + 1]:
		if not mu.sec.has(k):
			continue
		var dz: float = (k - mu.base) * LZ
		var l: Array = mu.sec[k]["sitios"]
		for s in l.size():
			var si: Dictionary = l[s]
			if Vector2(si["p"].x - p.x, si["p"].z + dz - p.z).length() > float(si["R"]) + 42.0:
				continue
			var b: PackedFloat32Array = si["mo"]["botin"]
			var ciu: bool = si["tipo"] == "ciudad"
			var aq: Vector3 = mu.a_sitio(si, p)
			for i in b.size() / 5:
				if ciu and (absf(b[i * 5] - aq.x) > 44.0 or absf(b[i * 5 + 2] - aq.z) > 44.0):
					continue
				for x in nj:
					var cl := "%d:%d:%d" % [k, s, i] + ("" if x == 0 else ":x%d" % x)
					if E["tomado"].has(cl) or _vacios.has(cl + "/%d" % nj):
						continue
					quiere[cl] = [si, i, x]
	for cl: String in E["suelo"]:
		var q: Array = E["suelo"][cl]
		var w := _loc(Vector3(q[1], q[2], q[3]))
		if w.distance_to(p) < 60.0:
			quiere[cl] = w
	for cl: String in _vistas.keys():
		if not quiere.has(cl):
			(_vistas[cl]["n"] as Node3D).queue_free()
			_vistas.erase(cl)
	var n := 0
	for cl: String in quiere:
		if _vistas.has(cl):
			continue
		var c := ""
		var w: Vector3
		var g := 0.0
		if quiere[cl] is Vector3:
			c = E["suelo"][cl][0]
			w = quiere[cl]
			g = float(hash(cl) % 628) * 0.01
		else:
			var si: Dictionary = quiere[cl][0]
			var i: int = quiere[cl][1]
			var b: PackedFloat32Array = si["mo"]["botin"]
			var x: int = quiere[cl][2]
			c = Hd.botin(int(E["semilla"]), int(si["k"]), int(cl.get_slice(":", 1)), i, str(si["tipo"]), int(b[i * 5 + 4]), nj, x)
			if c == "":
				_vacios[cl + "/%d" % nj] = 1
				continue
			w = mu.de_sitio(si, Vector3(b[i * 5], b[i * 5 + 1], b[i * 5 + 2]))
			g = float(si["giro"]) + b[i * 5 + 3] + 0.5
			if x > 0:          # las de propina, en el suelo delante del mueble
				var a := g - 0.5 + [0.0, 0.7, -0.7][(x - 1) % 3] as float
				w += Vector3(sin(a), 0, cos(a)) * (0.62 + 0.12 * x)
				var z: Vector3 = mu.aparta(Vector3(w.x, float(si["p"].y) + 0.1, w.z), 0.26, float(si["p"].y) + 0.2, float(si["p"].y) + 1.0)
				w = Vector3(z.x, mu.piso(Vector3(z.x, w.y + 0.1, z.z), 0.2), z.z)
				g += x * 1.7
		var no: Node3D = Cosas.nodo(c)
		add_child(no)
		no.global_transform = Transform3D(Basis(Vector3.UP, g), w)
		if c.begins_with("a:") or c.begins_with("c:balas") or c.begins_with("c:cartu"):
			_luz_armas()
		_vistas[cl] = {"n": no, "c": c, "p": w + Vector3(0, Cosas.tam(c) * 0.4, 0)}
		n += 1
		if n >= 5:
			_mira_t = 0.03
			break


# ------------------------------------------------------------------ el viaje

func _progreso() -> void:
	var o: Array = mu.cerca(p, 900000)
	var av: float = mu.avance_de(o)
	var k: int = o[0]
	if absf(float(o[3])) < 700.0 and av > float(Y["max"]):
		var a := int(float(Y["max"]) / 1000.0)
		if float(Y["max"]) <= 0.0:
			a = int(av / 1000.0)
		Y["max"] = av
		var n := int(av / 1000.0)
		if n > a:
			var g := 0
			for q in range(a, n):
				g += Hd.por_km(k)
			_paga(-g)
			pn.avisa("Kilómetro %d   +%d €" % [n, g], Panel_.AMBAR, "s:kilometraje")
			Audio.ui("cobro", 0.5)
	Y["av"] = av
	if k != _sector:
		_sector = k
		if E["t"] < 6.0 and k == 0:
			pn.titulo("Camino del faro", "65 kilómetros de desierto")
		else:
			pn.titulo(mu.NOMBRES[k], "Desierto %d de 13" % (k + 1))
		ca.pista = {"noche": "medianoche", "rayos": "abismo", "laberinto": "piedra", "volcan": "abismo", "muralla": "dakar", "erg": "dakar"}.get(str(plan[k]["clave"]), "camino")


## Las próximas paradas por el camino que llevo: [tipo, metros, sector, nota]
func _proximas(n: int) -> Array:
	var o: Array = []
	var ce: Array = mu.cerca(p, 900000)
	var k: int = ce[0]
	var c: int = ce[1]
	var aqui := float(ce[2]) * 5.0
	var suma := 0.0
	for q in range(k, mini(13, k + 3)):
		var l: Array = plan[q]["sitios"].filter(func(s): return (int(s[3]) == c or q != k) and (q != k or float(s[4]) > aqui + 25.0))
		l.sort_custom(func(a, b): return float(a[4]) < float(b[4]))
		for s: Array in l:
			o.append([s[0], suma + float(s[4]) - (aqui if q == k else 0.0), q, "" if q == k or (plan[q]["lineas"] as Array).size() < 2 else " · camino %s" % ["A", "B"][int(s[3])], (plan[q]["sitios"] as Array).find(s), float(s[5]), int(s[6])])
		var la: Array = plan[q]["largos"]
		suma += float(la[c if q == k else 0]) - (aqui if q == k else 0.0)
	o.sort_custom(func(a, b): return a[1] < b[1])
	return o.slice(0, n)


## Metros hasta la próxima parada que tiene (o podría tener) gasolina
func _a_gasolina(px: Array) -> float:
	for q: Array in px:
		if q[0] in ["gasolinera", "surtidor", "descarrilado", "cisterna", "ciudad"] and _tanque("%d:%d" % [int(q[2]), int(q[4])], int(q[2]), int(q[4]), str(q[0])) > 0.5:
			return float(q[1])
	return 1e9


func resumen() -> Dictionary:
	var tot: float = mu.acum[13]
	var ma: Array = mu.acum.map(func(x): return float(x) / tot)
	var otros: Array = []
	var nombres: Array = []
	for id: int in gente:
		var g: Dictionary = gente[id]
		if not g.has("p"):
			continue
		var co: Color = COLORES[int(g.get("n", 1)) % COLORES.size()]
		otros.append([clampf(float(g.get("av", 0.0)) / tot, 0.0, 1.0), co])
		var w := _loc(g["p"]) + Vector3(0, 2.15 if int(g.get("coche", -1)) < 0 else 3.0, 0)
		var d := w.distance_to(cam.global_position)
		if (int(g.get("coche", -1)) < 0 or int(g["coche"]) != coche) and not cam.is_position_behind(w) and d < 3000.0:
			nombres.append([cam.unproject_position(w), str(noms.get(id, "")) + ("" if d < 60.0 else "  %d m" % (int(d / 10.0) * 10)), co])
	var pr := ""
	var px := _proximas(9)
	if not px.is_empty():
		pr = "%s%s a %s" % [NOM[px[0][0]], "" if ban.vivos_en(int(px[0][2]), int(px[0][4])) == 0 or px[0][0] in Bandidos.ZOMBIS else " con bandidos", "%s km" % num(float(px[0][1]) / 1000.0) if float(px[0][1]) >= 950.0 else "%d m" % (int(float(px[0][1]) / 10.0) * 10)]
		if float(px[0][5]) > 70.0:
			pr += (" · pista de %s km a la " % num(float(px[0][5]) / 1000.0) if px[0][0] in Hd.LEJOS else " · fuera, a la ") + ("izquierda" if int(px[0][6]) > 0 else "derecha")
	var sa: float = ci.salida()
	if sa > 0.0:          # dentro de la ciudad, lo que importa es salir
		pr = "Valdesol · la puerta del norte, a %s" % ("%s km" % num(sa / 1000.0) if sa >= 950.0 else "%d m" % (int(sa / 10.0) * 10))
	var au := autonomia() if not a_pie() else -1.0
	return {"auton": au, "corto": au >= 0.0 and (px.is_empty() or au * 1000.0 < _a_gasolina(px) + 150.0), "dinero": floorf(float(Y["dinero"])), "frac": clampf(float(Y.get("av", 0.0)) / tot, 0.0, 1.0), "marcas": ma, "otros": otros, "nombres": nombres, "prox": pr, "sala": Red.codigo if rol == "host" and gente.is_empty() else "", "carre": ex.rumbo(), "band": ban.quedan, "z": ban.son_z, "dano": ban.dano, "arma": arm.cuadro()}


func _oye() -> void:
	ca.oye.clear()
	var l: Array = []
	for c: CocheSim in ca.coches:
		if c.motor_on:
			var d := c.pos.distance_to(cam.global_position)
			if c.id == coche:
				l.append([c, 0.9, true])
			elif d < 160.0:
				l.append([c, 0.8 * pow(1.0 - d / 160.0, 2.0), false])
	l.sort_custom(func(a, b): return a[1] > b[1])
	ca.oye = l.slice(0, 3)
	ca._focos_cam = [cam.global_position]


## Si uno se cae al mar, al vacío o a la lava, vuelve al último sitio bueno
func _vuelve_a_sitio(dt: float) -> void:
	var k := _k_de(p)
	if not mu.sec.has(k):
		return
	var cl := str(mu.sec[k]["clave"])
	var su: float = mu.altura(p.x, p.z)
	var fondo: float = {"nubes": -62.0, "bajada": mu.MAR_Y - 0.9}.get(cl, -430.0)
	var c: CocheSim = ca.vivos.get(coche)
	var bien := p.y - su < 1.0 if a_pie() else c != null and c.en_suelo and c.volcado_t <= 0.0
	if p.y < fondo or p.y < su - 25.0:
		if not _prueba.is_empty():
			print("HI CAE p=%s su=%.1f fondo=%.1f k=%d a=%s" % [p, su, fondo, k, _seguro])
		if a_pie() or conduce:
			_negro = 1.3
			var q := _loc(_seguro)
			if _seguro.x > 1e8:
				q = mu.camino(k, 0, 200.0)[0]
			q.y = mu.altura(q.x, q.z)
			if a_pie():
				p = q
				v = Vector3.ZERO
			elif c != null:
				c.pos = q
				c.vel = Vector3.ZERO
				c.vf = 0.0
				c.en_suelo = true
				c.yaw = mu.camino(k, int(mu.cerca(q)[1]), float(mu.cerca(q)[2]) * 5.0)[1]
				c._orientar()
				_cam_p = Vector3.INF
		return
	_seguro_t -= dt
	if _seguro_t <= 0.0 and bien:
		var q: Array = mu.cerca(p)
		if absf(float(q[3])) < 24.0 and p.y > fondo + 6.0:
			_seguro_t = 2.0
			_seguro = _abs(p)


# ------------------------------------------------------------------ los demás

func _otros(dt: float) -> void:
	for id: int in gente:
		var g: Dictionary = gente[id]
		if not g.has("p"):
			continue
		if not g.has("nodo"):
			var t := Tipo.new()
			add_child(t)
			t.montar(mu._m_suelto, mu._m_suelto_v, int(g.get("n", 1)))
			for m: ShaderMaterial in t.get_meta("mats"):
				mu._todos.append(m)
			mu._luz_k = -1.0
			g["nodo"] = t
			t.global_position = _loc(g["p"])
		var n: Node3D = g["nodo"]
		var en := int(g.get("coche", -1))
		n.visible = en < 0 and n.global_position.distance_to(cam.global_position) < 500.0
		if en >= 0:
			var c: CocheSim = ca.vivos.get(en)
			if c != null:
				g["p"] = _abs(c.pos)
			continue
		g["p"] = (g["p"] as Vector3) + (g.get("v", Vector3.ZERO) as Vector3) * dt
		var q := _loc(g["p"])
		if n.global_position.distance_to(q) > 12.0:
			n.global_position = q
		n.global_position = n.global_position.lerp(q, 1.0 - exp(-12.0 * dt))
		n.rotation.y = lerp_angle(n.rotation.y, float(g["yaw"]), 1.0 - exp(-12.0 * dt))
		var ve: Vector3 = g.get("v", Vector3.ZERO)
		n.vel = ve.dot(Vector3(sin(float(g["yaw"])), 0, cos(float(g["yaw"]))))
		if absf(n.vel) < 0.3 and ve.length() > 0.5:
			n.vel = ve.length()
		n.mira = float(g["cab"])
		n.modo = ["anda", "empuja", "carga", "aire"][int(g.get("modo", 0))]
		var w: Array = g.get("w", ["", 0])
		if str(w[0]) != str(g.get("w_v", "")):
			g["w_v"] = w[0]
			n.coge(Armas.entera(w[0]) if str(w[0]) != "" else null, str(w[0]))
			_luz_armas()
		if str(w[0]) != "" and n.modo == "anda":
			match int(w[1]):
				1:
					n.modo = "apunta" if w[0] != "llave" else "anda"
				2:
					n.modo = "recarga"
					n.carga += dt
				3:
					n.modo = "ataca"
					n.golpe = minf(1.0, float(n.golpe) + dt / 0.55)
		if n.modo != "ataca":
			n.golpe = 0.0
		if n.visible:
			n.postura(dt)
		var ma: String = g.get("mano", "")
		if ma != str(g.get("mano_v", "")):
			g["mano_v"] = ma
			if g.has("mano_n"):
				(g["mano_n"] as Node).queue_free()
				g.erase("mano_n")
			if ma != "":
				var h: Node3D = Cosas.nodo(ma)
				n.add_child(h)
				h.position = Vector3(0, 0.88, 0.42)
				g["mano_n"] = h


# ------------------------------------------------------------------ red: pedir, decidir y contar

## Pide algo que afecta a todos. En casa (solo o anfitrión) se decide ya; si no, lo decide el anfitrión
func _pide(d: Dictionary) -> void:
	if rol == "cliente":
		Red.enviar(d.merged({"t": "hi"}), 1)
	else:
		_decide(yo, d)


## El anfitrión mira si se puede y lo cuenta
func _decide(de: int, d: Dictionary) -> void:
	d = d.duplicate()
	d["de"] = de
	match d["q"]:
		"coge":
			if d["cl"].begins_with("s"):
				if not E["suelo"].has(d["cl"]):
					return
				d["c"] = E["suelo"][d["cl"]][0]
			elif E["tomado"].has(d["cl"]):
				return
		"suelta":
			E["sig"] = int(E["sig"]) + 1
			d["cl"] = "s%d" % int(E["sig"])
		"saca":
			if not d["c"] in _vh(d["id"]).get("malet", []):
				return
		"muda":
			for q: int in [int(d["id"]), int(d["o"])]:
				if _vh(q).is_empty() or not (_vh(q).get("asientos", []) as Array).is_empty():
					return
		"sube":
			var a: Array = _vh(d["id"]).get("asientos", [])
			if de in a or a.size() >= 4:
				return
		"tanque":
			var q: PackedStringArray = str(d["cl"]).split(":")
			d["l"] = maxf(0.0, _tanque(d["cl"], int(q[0]), int(q[1]), str(plan[int(q[0])]["sitios"][int(q[1])][0])) - float(d["l"]))
	_pasa(d)
	if rol == "host":
		Red.enviar(d.merged({"t": "hi", "ok": true}))


func _manda_a_todos(d: Dictionary) -> void:
	if rol == "host":
		_decide(yo, d)
	elif rol == "cliente":
		_pide(d)


## Ha pasado esto: todos los aparatos lo apuntan igual
func _pasa(d: Dictionary) -> void:
	var de: int = d["de"]
	var mio := de == yo
	var id := int(d.get("id", -1))
	var vh: Dictionary = _vh(id) if d.has("id") else {}
	var c: CocheSim = ca.vivos.get(id) if d.has("id") else null
	if d.has("id") and vh.is_empty():
		return
	match d["q"]:
		"coge":
			if d["cl"].begins_with("s"):
				E["suelo"].erase(d["cl"])
			else:
				E["tomado"][d["cl"]] = 1
			if _vistas.has(d["cl"]):
				(_vistas[d["cl"]]["n"] as Node3D).queue_free()
				_vistas.erase(d["cl"])
			if mio:
				_pend.erase(d["cl"])
				if not _da(d["c"]):
					_sobra_al_suelo(d["c"])
				Audio.ui("coge", 0.8)
		"suelta":
			E["suelo"][d["cl"]] = [d["c"], d["p"][0], d["p"][1], d["p"][2]]
			_mira_t = 0.0
		"tanque":
			E["tanque"][d["cl"]] = d["l"]
		"vendido":
			E["vendido"][d["cl"]] = 1
		"mete":
			if not vh.has("malet"):
				vh["malet"] = []
			vh["malet"].append(d["c"])
		"saca":
			(vh["malet"] as Array).erase(d["c"])
			if mio and not d.has("nada"):
				if not _da(d["c"]):
					_sobra_al_suelo(d["c"])
		"coche":
			if mio:          # ya lo tengo hecho
				return
			var q: Dictionary = d["d"]
			for k: String in q:
				match k:
					"roto":
						vh["cfg"]["roto"] = q[k]
					"desg":
						vh["cfg"]["desgaste"] = q[k]
					_:
						vh[k] = q[k]
			if q.has("cfg") and c != null:
				_apunta_coche(id)
				vh["dano"] = q["dano"]
				vh["fuera"] = q["fuera"]
				vh["cfg"]["desgaste"] = q["cfg"]["desgaste"]
				ca.rehace(id, vh)
		"suma":
			var n := float(d["n"])
			if d["k"] == "comb":
				if c != null:
					if not (mio and int(d.get("surt", 0)) == 1):          # lo del surtidor ya lo ha ido echando él a la vista
						c.combustible = clampf(c.combustible + n, 0.0, float(c.st["deposito"]))
					vh["comb"] = c.combustible
				else:
					vh["comb"] = maxf(0.0, float(vh["comb"]) + n)
				if mio and n > 0.0:
					Y["litros"] = float(Y["litros"]) + n
			else:
				vh[d["k"]] = clampf(float(vh[d["k"]]) + n, 0.0, 1.0)
		"rueda":
			if c != null:
				c.ruedas_dano[int(d["k"])] = 0.0
				c.ruedas_fuera[int(d["k"])] = false
				_apunta_coche(id)
				ca.rehace(id, vh)
		"arregla":
			var so := str(d.get("solo", ""))
			if so != "ruedas":
				vh["cfg"]["roto"] = false
			if c != null:
				if so != "ruedas":
					c.roto_en_carrera = false
				if so != "motor" and not "ruedas" in vh["falta"]:
					c.ruedas_dano = [0.0, 0.0, 0.0, 0.0]
					c.ruedas_fuera = [false, false, false, false]
				if so == "ruedas":
					c.desgaste = 0.0
				_apunta_coche(id)
				ca.rehace(id, vh)
		"dueno":
			vh["dueno"] = de
			if c != null:
				c.remoto = de != yo
				c.net_ok = false
			_pend.erase("d%d" % id)
		"fuerza":
			if mia(id) and c != null:
				ca.empujes[id] = [d["s"], Ca.empujon(c), 0.3, float(d["g"]) * 0.6]
				vh["ayudan"] = 1
		"sube":
			if not vh.has("asientos"):
				vh["asientos"] = []
			var pri: bool = (vh["asientos"] as Array).is_empty()
			vh["asientos"].append(de)
			if pri:
				vh["dueno"] = de
				if c != null:
					c.remoto = de != yo
					c.net_ok = false
			if mio:
				_entra(id, pri)
			elif gente.has(de):
				gente[de]["coche"] = id
		"baja":
			(vh.get("asientos", []) as Array).erase(de)
			ca.con_gente.erase(id)
			if mio:
				_sale()
			elif gente.has(de):
				gente[de]["coche"] = -1
			# si se baja el que conduce, coge el volante el de al lado
			var a: Array = vh.get("asientos", [])
			if not a.is_empty() and int(vh["dueno"]) != int(a[0]):
				vh["dueno"] = a[0]
				if c != null:
					c.remoto = int(a[0]) != yo
					c.net_ok = false
				if int(a[0]) == yo:
					conduce = true
		"muda":
			var ot := int(d["o"])
			for q: Array in [[id, d["vb"]], [ot, d["va"]]]:
				_apunta_coche(q[0])
				var w := _vh(q[0])
				for k: String in q[1]:
					w[k] = q[1][k] if not (q[1][k] is Dictionary or q[1][k] is Array) else q[1][k].duplicate(true)
				ca.rehace(q[0], w)
		"trae":
			vh["p"] = d["p"]
			vh["yaw"] = d["yaw"]
			vh["dueno"] = de
			if c != null:
				_apunta_coche(id)
				vh["p"] = d["p"]
				vh["yaw"] = d["yaw"]
				ca.quita(id)
			_mira_t = 0.0
		"nuevo":
			var q: Dictionary = d["v"]
			q["dueno"] = de
			q["asientos"] = []
			E["coches"][int(d["n"])] = q
		"claxon":
			if not mio and c != null:
				ban.oido(c.pos, 110.0)
				Audio.en("claxon", c.pos, 1.0)
		"somos":
			E["njug"] = d["n"]
			_mira_t = 0.0
		"dinero":
			if int(d["a"]) == yo:
				_paga(-int(d["n"]))
				pn.avisa("%s te da %d €" % [noms.get(de, "Tu amigo"), int(d["n"])], Panel_.VERDE, "s:donar")
				Audio.ui("cobro")
		"gancho", "suelta_g", "manga":
			ex.ha_pasado(d)
		"atropella", "zurra", "abolla", "tiro", "bala":
			ban.ha_pasado(d)
		"pum":
			arm.ha_pasado(d)
		"aparta", "cabo":
			ci.ha_pasado(d)
		"faro":
			E["faro"] = true
			_enciende_haz()
			_final()
	if pn != null and not pn.panel.is_empty():
		pn.refresca()


func _red(dt: float) -> void:
	for k in _pend.keys():
		_pend[k] = float(_pend[k]) - dt
		if float(_pend[k]) <= 0.0:
			_pend.erase(k)
	if rol == "solo":
		return
	_red_t -= dt
	if _red_t <= 0.0:
		_red_t = 1.0 / 14.0
		var a := _abs(p)
		var m := 1 if empuja_t > 0.0 else 2 if Y["mano"] != "" else 0 if suelo else 3
		var o := {"i": yo, "p": a, "v": v if a_pie() else Vector3.ZERO, "y": yaw, "c": cab, "m": m, "a": coche, "h": Y["mano"], "l": luz_on, "av": Y.get("av", 0.0), "g": ex.en_mano, "gs": ex.punta, "w": arm.red(), "B": ban.red(), "V": _coches_net()}
		if rol == "host":
			var l: Array = [o]
			for id: int in gente:
				if gente[id].has("ult"):
					l.append(gente[id]["ult"])
			Red.enviar_snapshot(var_to_bytes(l))
		else:
			Red.enviar_coche(var_to_bytes(o))
	_yo_t -= dt
	if _yo_t <= 0.0:
		_yo_t = 5.0
		if rol == "cliente":
			_apunta_yo()
			Red.enviar({"t": "hi", "q": "yo", "Y": Y}, 1)
		if coche >= 0 and conduce:
			_cuenta_coche(coche)


var _net_n := 0

func _coches_net() -> Dictionary:
	_net_n += 1
	var o := {}
	for id: int in ca.vivos:
		var c: CocheSim = ca.vivos[id]
		if c.remoto or not mia(id) or not ca.despierto.has(id) and (_net_n + id) % 28 != 0:
			continue
		var a := PackedFloat32Array()
		c.empaquetar(a)
		a[2] += mu.base * LZ
		o[id] = a
	return o


func _aplica(o: Dictionary) -> void:
	var id: int = o["i"]
	if id == yo or not gente.has(id):
		return
	var g: Dictionary = gente[id]
	g["p"] = o["p"]
	g["v"] = o["v"]
	g["yaw"] = o["y"]
	g["cab"] = o["c"]
	g["modo"] = o["m"]
	g["coche"] = o["a"]
	g["mano"] = o["h"]
	g["luz"] = o["l"]
	g["av"] = o["av"]
	ban.aplica(o.get("B", {}))
	g["g"] = o.get("g", -1)
	g["gs"] = o.get("gs", -1.0)
	g["w"] = o.get("w", ["", 0])
	for q: int in o["V"]:
		var vh := _vh(q)
		if vh.is_empty() or int(vh.get("dueno", 1)) != id:
			continue
		var a: PackedFloat32Array = o["V"][q]
		vh["p"] = [a[0], a[1], a[2]]
		vh["comb"] = a[14]
		var c: CocheSim = ca.vivos.get(q)
		if c != null and c.remoto:
			a[2] -= mu.base * LZ
			c.desempaquetar(a, 0)


func red_estado(b: PackedByteArray) -> void:
	if not listo:
		return
	for o in bytes_to_var(b):
		_aplica(o)


func red_coche(de: int, b: PackedByteArray) -> void:
	if not listo:
		return
	var o = bytes_to_var(b)
	if o is Dictionary and int(o.get("i", 0)) == de and gente.has(de):
		gente[de]["ult"] = o
		_aplica(o)


func red_mensaje(de: int, d: Dictionary) -> void:
	if not listo:          # aún se está montando el mundo: lo que pase, para luego
		_cola.append([de, d])
		return
	if rol == "cliente":
		match d["q"]:
			"gente":
				_pon_gente(d["noms"])
			_:
				if d.has("ok"):
					_pasa(d)
		return
	match d["q"]:
		"quiero":          # alguien quiere entrar: se le da el mundo, su mochila si ya vino otra vez, y un sitio a mi lado
			_recibe(de, d)
		"aqui":
			_cuenta_gente()
		"yo":
			if gente.has(de):
				E["gente"][gente[de]["disp"]] = d["Y"]
		_:
			_decide(de, d)


## Cuántos vamos: cuantos más, más cosas hay en los edificios (no baja aunque alguien se vaya)
func _somos() -> void:
	var n := gente.size() + 1
	if n > int(E.get("njug", 1)):
		_decide(yo, {"q": "somos", "n": n})


func _recibe(de: int, d: Dictionary) -> void:
	var disp := str(d.get("disp", "x"))
	noms[de] = str(d.get("nom", "Amigo"))
	noms[1] = str(d.get("mi", noms.get(1, "Anfitrión")))
	var usados: Array = gente.values().map(func(g): return int(g.get("n", 0)))
	var n := 1
	while n in usados:
		n += 1
	gente[de] = {"disp": disp, "n": n}
	var y: Dictionary = E["gente"].get(disp, {})
	if y.is_empty():
		y = _yo_nuevo()
		y["max"] = Y["max"]          # cobra por los kilómetros que haga desde aquí
		y["armas"] = {"revolver": 2}
		# y su coche, para que no vaya siempre de paquete
		E["sig"] = int(E["sig"]) + 1
		var h := _al_lado(9.0, 1.2)
		var c := Hd.coche_inicial(n)
		var a := _abs(h[0])
		c["p"] = [a.x, a.y, a.z]
		c["yaw"] = h[1]
		c["comb"] = 5.0
		c["aceite"] = 0.7
		c["agua"] = 0.8
		var k := _k_de(p)
		c["cfg"]["niv"]["caja"] = clampi(5 + k / 4, 5, 8)
		c["cfg"]["niv"]["deposito"] = 1 + k / 4
		if k >= 4:
			c["cfg"]["motor"] = "cuatro16" if k < 8 else "seis30"
			var sl: Array = []
			for _q in int(Datos.motor(c["cfg"]["motor"])["slots"]):
				sl.append("")
			c["cfg"]["slots"] = sl
		_decide(yo, {"q": "nuevo", "n": int(E["sig"]), "v": c})
		y["ult"] = int(E["sig"])
		E["gente"][disp] = y
	# siempre aparece cerca del que manda, en suelo firme
	var s := _al_lado(3.2, 0.4)
	var b := _abs(s[0])
	y["p"] = [b.x, b.y, b.z]
	y["yaw"] = yaw
	y["coche"] = -1
	for id: int in ca.vivos:
		_apunta_coche(id)
	_somos()
	var m := E.duplicate(true)
	m.erase("gente")
	Red.enviar({"t": "historia", "E": m, "Y": y, "noms": _noms_n()}, de)
	pn.avisa(noms[de] + " se une al viaje", Panel_.VERDE, "s:contactos")
	guarda()


## Un hueco seguro a unos metros de donde estoy
func _al_lado(r: float, radio: float) -> Array:
	var me := [p, yaw]
	var no := INF
	for a in 24:
		var an := yaw + PI + a * 2.39996
		var q := p + Vector3(sin(an), 0, cos(an)) * r * (1.0 + 0.04 * a)
		q.y = mu.altura(q.x, q.z)
		var z: Vector3 = mu.aparta(q, radio + 0.3, q.y + 0.3, q.y + 1.8)
		var mal := Vector2(z.x - q.x, z.z - q.z).length() * 5.0 + absf(q.y - p.y) * 1.2 + maxf(0.0, -mu._estorba(q + Vector3(0, 0.4, 0), radio + 0.3).x) * 4.0
		mal += absf(mu.altura(q.x + 1.0, q.z) - q.y) + absf(mu.altura(q.x, q.z + 1.0) - q.y)
		for c: CocheSim in ca.coches:
			mal += maxf(0.0, radio + 0.5 - float(_al_coche(c, q)[0])) * 4.0
		if mal < no:
			no = mal
			me = [q, yaw]
	return me


func _noms_n() -> Dictionary:
	var o := {1: [str(noms.get(1, "Anfitrión")), 0]}
	for id: int in gente:
		o[id] = [str(noms.get(id, "Amigo")), int(gente[id].get("n", 1))]
	return o


func _cuenta_gente() -> void:
	Red.enviar({"t": "hi", "q": "gente", "noms": _noms_n()})


func _pon_gente(l: Dictionary) -> void:
	for id: int in l:
		noms[id] = l[id][0]
		if id != yo and not gente.has(id):
			gente[id] = {"n": l[id][1]}
	for id: int in gente.keys():
		if not l.has(id):
			_quita_gente(id)


func _quita_gente(id: int) -> void:
	if gente.has(id):
		if gente[id].has("nodo"):
			var t: Node = gente[id]["nodo"]
			for m in t.get_meta("mats"):
				mu._todos.erase(m)
			t.queue_free()
		gente.erase(id)
	noms.erase(id)


func red_fuera(id: int) -> void:
	if rol != "host" or not gente.has(id):
		return
	pn.avisa(str(noms.get(id, "Tu amigo")) + " se ha ido", Panel_.GRIS, "s:contactos")
	for q: int in E["coches"]:
		var vh: Dictionary = E["coches"][q]
		if id in vh.get("asientos", []):
			_decide(id, {"q": "baja", "id": q})
		if int(vh.get("dueno", 1)) == id:
			_decide(yo, {"q": "dueno", "id": q})
	_quita_gente(id)
	_cuenta_gente()
	guarda()


# ------------------------------------------------------------------ el final

func _enciende_haz() -> void:
	if _haz != null or not mu.sec.has(12):
		return
	for si: Dictionary in mu.sec[12]["sitios"]:
		if str(si["tipo"]) != "faro":
			continue
		for q: Array in si["mo"]["serv"]:
			if str(q[0]) == "faro":
				_haz = MeshInstance3D.new()
				var m := CylinderMesh.new()
				m.top_radius = 26.0
				m.bottom_radius = 0.7
				m.height = 900.0
				m.radial_segments = 20
				m.cap_top = false
				m.cap_bottom = false
				_haz.mesh = m
				var ma := ShaderMaterial.new()
				var sh := Shader.new()
				sh.code = "shader_type spatial;\nrender_mode unshaded, blend_add, cull_disabled, depth_draw_never;\nuniform float fuerza = 0.10;\nvoid fragment() {\n	float k = 1.0 - UV.y * 2.0;\n	ALBEDO = vec3(1.0, 0.88, 0.62) * fuerza * pow(max(1.0 - k, 0.0), 2.2) * pow(abs(dot(NORMAL, VIEW)), 2.6);\n}"
				ma.shader = sh
				_haz.material_override = ma
				_haz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var g := Node3D.new()
				mu.sec[12]["nodo"].add_child(g)
				g.position = (si["p"] as Vector3) + (si["b"] as Basis) * Vector3(q[1], float(q[2]) + 0.4, q[3])
				g.add_child(_haz)
				_haz.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, 450.0))
				var tw := g.create_tween().set_loops()
				tw.tween_property(g, "rotation:y", TAU, 14.0).from(0.0)
				return


func _final() -> void:
	Audio.ui("gana", 0.9)
	var mi := int(float(E["t"]) / 60.0)
	var tx := "El haz da la primera vuelta y se pierde en el mar. Lejos, muy lejos, alguien contesta con una luz.\n\nHabéis llegado.\n\n" if not gente.is_empty() else "El haz da la primera vuelta y se pierde en el mar. Lejos, muy lejos, alguien contesta con una luz.\n\nHas llegado.\n\n"
	tx += "%d h %d min de viaje\n%s km conducidos\n%s litros de gasolina\n%d piezas montadas\n%d € gastados por el camino\n%d de %d papeles leídos" % [mi / 60, mi % 60, num(float(Y["km"])), num(float(Y["litros"])), int(Y["piezas"]), int(Y["gastado"]), (Y["notas"] as Array).size(), Hd.NOTAS.size()]
	tx += "\n\nPuedes seguir: el desierto sigue ahí y quedan coches por arreglar."
	get_tree().create_timer(4.0).timeout.connect(func(): pn.abre({"tit": "EL FARO ESTÁ ENCENDIDO", "sub": "", "pest": [""], "filas": func(_i: int) -> Array: return [{"txt": tx}]}))
	guarda()


## Botón atrás del móvil: cierra lo abierto o abre el menú
func atras() -> void:
	if not listo:
		return
	if not pn.panel.is_empty():
		pn.cierra()
	else:
		_menu()


# ------------------------------------------------------------------ pruebas

var _gui: Array = []
var _gui_t := 0.0

## TODO-TESTEO: PYC_GUION="seg:orden:args;…"  foto:nombre · ir:sector:sitio:x:z:giro (en el sitio) · pos:sector:x:z:rumbo · usa · mochila · coche · pest:n · cierra · da:cosa · dinero:n · sube · auto · baja · mira:dx:dy · anda:x:y:seg · empuja:seg · di
func _guion(dt: float) -> void:
	if _gui.is_empty() or _prueba.has("espera"):
		return
	_gui_t += dt
	while not _gui.is_empty() and _gui_t >= float(_gui[0][0]):
		var q: PackedStringArray = _gui.pop_front()
		match q[1]:
			"foto":
				get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("PYC_CAPTURA"), q[2] if q.size() > 2 else "f%03d" % int(_gui_t * 10)])
			"irc", "ir", "aban":          # aban:k:lado:delante:giro — al campamento de bandidos de ese sector
				cab = -0.06
				if q[1] == "aban":
					for s in plan[int(q[2])]["sitios"].size():
						if ban.hay(int(q[2]), s) > 0:
							q = PackedStringArray(["", "ir", q[2], str(s), q[3], q[4], q[5]])
							print("HI ABAN ", plan[int(q[2])]["sitios"][s][0], " ", ban.hay(int(q[2]), s))
							break
				if q[1] == "irc":          # al sitio del coche n
					var s: Array = _vh(int(q[2]))["sitio"]
					q = PackedStringArray(["", "ir", str(s[0]), str(s[1]), "0", "3", "0"])
				var k := int(q[2])
				mu.muda(k)
				p = Vector3(0, 0, 2048)
				_seguro = _abs(p)
				_prueba["espera"] = true
				while not mu.sec.has(k) or not mu._paso_cola.is_empty() or not mu.pide.is_empty():
					mu.atiende([p], true)
					await get_tree().process_frame
				var i := -1
				for j in (mu.sec[k]["sitios"] as Array).size():
					if str(mu.sec[k]["sitios"][j]["tipo"]) == q[3] or q[3].is_valid_int() and int(q[3]) == j:
						i = j
						break
				var si: Dictionary = mu.sec[k]["sitios"][i]
				p = mu.de_sitio(si, Vector3(float(q[4]), 0.3, float(q[5])))
				p.y = mu.piso(p + Vector3(0, 0.3, 0), 0.5)
				yaw = float(si["giro"]) + deg_to_rad(float(q[6]))
				v = Vector3.ZERO
				_limpia_vistas()
				_prueba.erase("espera")
			"pos":
				_prueba["espera"] = true
				mu.muda(int(q[2]))
				p = Vector3(float(q[3]), 0, float(q[4]))
				while not mu.sec.has(int(q[2])) or not mu._paso_cola.is_empty():
					mu.atiende([p], true)
					await get_tree().process_frame
				p.y = mu.altura(p.x, p.z)
				yaw = deg_to_rad(float(q[5]))
				_prueba.erase("espera")
			"usa", "mochila", "coche", "suelta", "luz", "menu", "claxon", "salta", "fuego", "recarga", "arma":
				pn._nuevos[q[1]] = true
			"da_arma":          # da_arma:revolver:dentro:balas:cartuchos
				Y["armas"][q[2]] = int(q[3])
				Y["muni"] = {"balas": int(q[4]), "cartuchos": int(q[5])}
				Y["arma"] = q[2]
			"apunta":
				pn._apunta = q[2] == "1"
			"mirar":          # mirar:grados:cabeceo
				yaw = deg_to_rad(float(q[2]))
				cab = float(q[3])
			"crono":
				var t0 := Time.get_ticks_usec()
				for _i in 40:
					ban.paso(0.016)
				var t1 := Time.get_ticks_usec()
				for _i in 40:
					arm.paso(0.016)
				var t2 := Time.get_ticks_usec()
				for _i in 40:
					rio.paso(0.016)
				var t3 := Time.get_ticks_usec()
				for _i in 10:
					mu.rayo(cam.global_position, -cam.global_basis.z, 90.0)
				var t4 := Time.get_ticks_usec()
				for _i in 10:
					ban.blanco(cam.global_position, -cam.global_basis.z, 90.0, 0.05)
				print("HI CRONO ms por fotograma: bandidos %.2f armas %.2f rio %.2f · rayo %.2f blanco %.2f" % [(t1 - t0) / 40000.0, (t2 - t1) / 40000.0, (t3 - t2) / 40000.0, (t4 - t3) / 10000.0, (Time.get_ticks_usec() - t4) / 10000.0])
			"ami":          # mirar al compañero
				for id: int in gente:
					if gente[id].has("p"):
						var d := _loc(gente[id]["p"]) - p
						yaw = atan2(d.x, d.z)
						cab = -0.08
			"zf":          # zf:cuántos:a qué distancia → los pone delante
				var n := 0
				for g: Dictionary in ban._grupos.values():
					for b: Dictionary in g["l"]:
						if not b["muerto"] and n < int(q[2]):
							var a := yaw + (n - (int(q[2]) - 1) * 0.5) * 0.28
							b["p"] = p + Vector3(sin(a), 0, cos(a)) * (float(q[3]) + 0.7 * (n % 2))
							b["p"].y = mu.piso(b["p"] + Vector3(0, 0.4, 0), 0.6)
							b["yaw"] = a + PI
							b["va"] = b["p"]
							b["casa"] = b["p"]
							n += 1
			"zz":
				for gid: String in ban._grupos:
					var l: Array = ban._grupos[gid]["l"]
					print("HI ZZ ", gid, " vivos ", l.filter(func(b): return not b["muerto"]).size(), "/", l.size(), " despiertos ", l.filter(func(b): return b["est"] != "quieto" and not b["muerto"]).size(), " dano=%.2f" % ban.dano, " armas ", Y["armas"], Y["muni"], " ", arm.cual, "/", arm._est)
			"mantiene":
				_prueba["usa"] = float(q[2])
			"pest":
				pn._ve_a(int(q[2]))
			"pulsa":          # el botón n del panel abierto
				var l: Array = pn._elegibles()
				if int(q[2]) < l.size():
					(l[int(q[2])][1] as Callable).call()
			"rueda":
				pn._roll += float(q[2])
			"cierra":
				pn.cierra()
			"da":
				print("DA ", _da(":".join(q.slice(2))))
			"dinero":
				Y["dinero"] = float(q[2])
			"sube":
				var id := _coche_cerca_de(p, 60.0)
				_sube(id)
			"junto":          # al lado del coche más cercano, mirándolo. lado: i, d, a (atrás)
				var id := _coche_cerca_de(p, 340.0) if q.size() < 4 else int(q[3])
				var c: CocheSim = ca.vivos.get(id)
				if c != null:
					var o: Vector3 = {"i": c.izquierda() * (c.radio_c + 0.6), "d": -c.izquierda() * (c.radio_c + 0.6), "a": c.adelante() * ((c.get_meta("largo") as Vector2).x - 0.45)}[q[2]]
					p = c.pos + o
					p.y = mu.altura(p.x, p.z)
					yaw = atan2(-o.x, -o.z)
					cab = -0.25
			"auto":
				_prueba["auto"] = true
			"noauto":
				_prueba.erase("auto")
			"mira":
				pn.mira += Vector2(float(q[2]), float(q[3]))
			"anda":
				_prueba["anda"] = [Vector2(float(q[2]), float(q[3])), float(q[4])]
			"empuja":
				_prueba["empuja"] = float(q[2])
			"ex":          # ex:metodo:números…
				var ar: Array = []
				for x in q.slice(3):
					ar.append(float(x) if "." in x else int(x))
				print("HI EX ", q[2], " ", ex.callv(q[2], ar))
			"trae":          # trae:id:metros por el camino desde aquí:lado — planta un coche en la carretera, listo para andar
				var ce: Array = mu.cerca(p, 900002)
				var w: Array = mu.camino(ce[0], ce[1], float(ce[2]) * 5.0 + float(q[3]), float(q[4]) if q.size() > 4 else 0.0)
				var a := _abs(w[0])
				var vh := _vh(int(q[2]))
				vh["falta"] = []
				vh["comb"] = 12.0
				_pide({"q": "trae", "id": int(q[2]), "p": [a.x, a.y, a.z], "yaw": w[1]})
			"alcamino":
				var w: Array = mu.camino(int(q[2]), 0, float(q[3]), float(q[5]) if q.size() > 5 else 4.0)
				p = w[0]
				yaw = float(w[1]) + (float(q[4]) if q.size() > 4 else 0.0)
				v = Vector3.ZERO
			"donde":
				var ce: Array = mu.cerca(p, 900002)
				print("HI DONDE lado=%.0f a=%.0f y-suelo=%.2f rumbo=%s comb=%s" % [float(ce[3]), float(ce[2]) * 5.0, p.y - float(mu.altura(p.x, p.z)), ex.rumbo(), E["coches"].keys().filter(func(i): return ca.vivos.has(i)).map(func(i): return [i, snappedf(ca.vivos[i].combustible, 0.1), snappedf(ca.vivos[i].vf, 0.1)])])
			"comb":
				_pide({"q": "suma", "id": int(q[2]), "k": "comb", "n": float(q[3])})
			"cables":
				for e: Array in ca.cables:
					var a: CocheSim = ca.vivos[e[0]]
					var b: CocheSim = ca.vivos[e[1]]
					print("HI CABLE %d-%d dist=%.1f largo=%.1f va=%.1f vb=%.1f giro=%.2f tenso=%s comb=%.1f/%.1f duen=%s" % [e[0], e[1], Ca.argolla(a, e[2]).distance_to(Ca.argolla(b, e[3])), e[4], a.vf, b.vf, wrapf(a.yaw - b.yaw, -PI, PI), ca.tenso, a.combustible, b.combustible, [_vh(e[0]).get("dueno"), _vh(e[1]).get("dueno")]])
			"ban":
				for gid: String in ban._grupos:
					var g: Dictionary = ban._grupos[gid]
					print("HI BAN nj=%d " % int(E.get("njug", 1)), "%s manda=%d vivos=%d a=%.0f m dano=%.2f %s" % [gid, ban._manda(g["o"]), g["l"].filter(func(b): return not b["muerto"]).size(), (g["o"] as Vector3).distance_to(p), ban.dano, g["l"].map(func(b): return "%s%s:%.0f" % [b["est"], "+" if b["muerto"] else "", (b["p"] as Vector3).distance_to(p)])])
			"campas":
				for a in plan.size():
					for s in plan[a]["sitios"].size():
						if ban.hay(a, s) > 0:
							print("HI CAMPA %d:%d %s %d" % [a, s, plan[a]["sitios"][s][0], ban.hay(a, s)])
			"vh":          # vh:id — lo que sabe este móvil de ese coche
				var c: Dictionary = _vh(int(q[2]))
				var f: Dictionary = c["cfg"]
				print("HI VH %s %s motor=%s rueda=%s piezas=%s niv=%s comb=%.1f aceite=%.2f malet=%s falta=%s" % [rol, q[2], f.get("motor"), f.get("ruedas"), f.get("piezas"), (f["niv"] as Dictionary).keys().filter(func(z): return int(f["niv"][z]) > 0).map(func(z): return "%s%d" % [z, int(f["niv"][z])]), float(c["comb"]), float(c["aceite"]), c.get("malet", []), c["falta"]])
			"tri":          # lo que más pesa de lo que hay delante
				var l := []
				var pl := cam.get_frustum()
				for mi: Node in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
					var g := mi as GeometryInstance3D
					if not g.is_visible_in_tree():
						continue
					var me: Mesh = mi.mesh if mi is MeshInstance3D else (mi.multimesh.mesh if mi is MultiMeshInstance3D and mi.multimesh != null else null)
					if me == null:
						continue
					var bb := g.global_transform * g.get_aabb()
					if pl.any(func(z: Plane): return z.distance_to(bb.get_support(-z.normal)) > 0.0):
						continue
					var di := bb.get_center().distance_to(cam.global_position)
					if g.visibility_range_end > 0.0 and di > g.visibility_range_end:
						continue
					var n := 0
					for s in me.get_surface_count():
						var ar: Array = me.surface_get_arrays(s)
						n += ((ar[Mesh.ARRAY_INDEX] as PackedInt32Array).size() if ar[Mesh.ARRAY_INDEX] != null else (ar[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
					var ve: int = 1 if mi is MeshInstance3D else (mi.multimesh.visible_instance_count if mi.multimesh.visible_instance_count >= 0 else mi.multimesh.instance_count)
					l.append([n * ve, "%s/%s/%s %d x%d s%d %s %.0fm" % [g.get_parent().get_parent().name if g.get_parent().get_parent() else "", g.get_parent().name, g.name, n, ve, me.get_surface_count(), "sombra" if g.cast_shadow else "", di]])
				l.sort_custom(func(a, b): return a[0] > b[0])
				var tot := 0
				for z in l:
					tot += int(z[0])
				print("HI TRI total %d en %d" % [tot, l.size()])
				for z in l.slice(0, 22):
					print("HI TRI ", z)
			"cochea":          # cochea:id:metros delante — planta un coche mirando hacia donde miro
				var w := p + Vector3(sin(yaw), 0, cos(yaw)) * float(q[3])
				w.y = mu.altura(w.x, w.z)
				var a := _abs(w)
				_vh(int(q[2]))["falta"] = []
				_vh(int(q[2]))["comb"] = 12.0
				_pide({"q": "trae", "id": int(q[2]), "p": [a.x, a.y, a.z], "yaw": yaw})
			"mata":          # todos los de por aquí menos n
				var n := 0
				for gid: String in ban._grupos:
					for b: Dictionary in ban._grupos[gid]["l"]:
						if not b["muerto"]:
							n += 1
							if n > int(q[2]):
								b["muerto"] = true
								var a := _abs(b["p"])
								_pide({"q": "atropella", "g": gid, "i": b["i"], "v": [sin(yaw) * 11.0, 0, cos(yaw) * 11.0], "p": [a.x, a.y, a.z]})
			"caza":
				_prueba["caza"] = true
			"nocaza":
				_prueba.erase("caza")
			"gas":
				_prueba["gas"] = float(q[2])
			"sinruedas":
				var id := _coche_cerca_de(p, 60.0)
				_vh(id)["falta"] = ["ruedas"]
				_cambia_coche(id)
				print("HI SIN ", id, " ", _vh(id)["cfg"]["carroceria"])
			"arregla":
				var id := _coche_cerca_de(p, 60.0)
				_vh(id)["falta"].clear()
				_vh(id)["cfg"]["ruedas"] = "all_terrain"
				_cambia_coche(id)
				_pide({"q": "arregla", "id": id})
				_pide({"q": "suma", "id": id, "k": "comb", "n": 99.0})
				_pide({"q": "suma", "id": id, "k": "aceite", "n": 1.0})
				_pide({"q": "suma", "id": id, "k": "agua", "n": 1.0})
			"prueba_conduce":          # sale desde el principio del camino c del sector k con el coche tal cual y lo recorre entero
				_prueba["espera"] = true
				_recorre(q)
			"cam":          # en el camino c del sector k, a tantos metros, a un lado
				_prueba["espera"] = true
				mu.muda(int(q[2]))
				p = Vector3(0, 400, 2048)
				while not mu.sec.has(int(q[2])) or not mu._paso_cola.is_empty() or not mu.pide.is_empty():
					mu.atiende([p], true)
					await get_tree().process_frame
				var w: Array = mu.camino(int(q[2]), int(q[3]), float(q[4]), float(q[5]))
				p = w[0]
				yaw = float(w[1]) + deg_to_rad(float(q[6]))
				cab = -0.12
				_seguro = _abs(p)
				_prueba.erase("espera")
			"escala":          # sube la escalera del faro dando vueltas a esta distancia del centro
				_prueba["escala"] = [float(q[2]), float(q[3])]
			"trasto":          # trasto:n  → delante del trasto n de la ciudad, mirándolo (trasto:n:lista los dice todos)
				if q[2] == "todos":
					for w: Dictionary in ci.l:
						_pide({"q": "aparta", "n": w["i"], "f": 1.0})
				elif q[2] == "l":
					for w: Dictionary in (ci.l if q.size() < 4 else [ci.l[int(q[3])]]):
						print("HI TRASTO ", w["i"], " ", w["t"], " ", w["como"], " ", (w["p"] as Vector3).round(), " f=", w["f"])
				elif int(q[2]) < ci.l.size():
					var w: Dictionary = ci.l[int(q[2])]
					var b: Vector3 = (w["b"] as Vector3) - (w["a"] as Vector3)
					b = Vector3(b.x, 0, b.z).normalized() * (1.0 if w["como"] != "cable" else -1.0)
					var r := 0.4
					while ci._lejos(w, (w["a"] as Vector3) - b * r) < 0.7:
						r += 0.1
					r += float(q[3]) if q.size() > 3 else 0.0
					p = mu.de_sitio(ci.si, (w["a"] as Vector3) - b * r)
					p.y = mu.piso(p + Vector3(0, 0.8, 0), 0.6)
					yaw = atan2(b.x, b.z)
					cab = -0.25
			"botin":          # se planta delante de la cosa n que se vea por aquí y la mira
				var l: Array = _vistas.keys()
				l.sort()
				if int(q[2]) < l.size():
					var w: Vector3 = _vistas[l[int(q[2])]]["p"]
					for a in 16:
						var o := w + Vector3(sin(a * 0.4), 0, cos(a * 0.4)) * 1.3
						o.y = mu.piso(Vector3(o.x, w.y, o.z), 0.1)
						var z: Vector3 = mu.aparta(o, 0.34, o.y + 0.44, o.y + 1.6)
						if Vector2(z.x - o.x, z.z - o.z).length() < 0.05 and w.y - o.y < 2.0:
							p = o
							break
					yaw = atan2(w.x - p.x, w.z - p.z)
					cab = atan2(w.y - p.y - OJO, Vector2(w.x - p.x, w.z - p.z).length())
				print("HI BOTIN ", l.map(func(x): return x + "=" + str(_vistas[x]["c"])))
			"da_faro":
				_pide({"q": "faro"})
			"sinban":
				_prueba["sinban"] = true
			"ruta":          # ruta:k:sitio:x,z|x,z… — va andando de punto a punto (en coordenadas del sitio)
				var si: Dictionary = mu.sec[int(q[2])]["sitios"][int(q[3])]
				var l: Array = []
				for w in q[4].split("|"):          # x,z,s = llega a saltos
					var u: Vector3 = mu.de_sitio(si, Vector3(float(w.get_slice(",", 0)), 0, float(w.get_slice(",", 1))))
					u.y = float(w.get_slice_count(",") > 2)
					l.append(u)
				p = Vector3(l[0].x, mu.altura(l[0].x, l[0].z), l[0].z)
				p.y = mu.piso(p + Vector3(0, 0.3, 0), 0.5)
				_prueba["ruta"] = l.slice(1)
				_prueba["rt"] = 0.0
			"gasto":          # gasto:k:metros:carrocería:motor — planta ese coche en el camino, lleno, y me sube
				var w: Array = mu.camino(int(q[2]), 0, float(q[3]), 0.0)
				p = w[0]
				var a := _abs(w[0])
				var vh := _vh(1)
				vh["falta"] = []
				if q.size() > 5:
					var c := Datos.coche_nuevo(q[4])
					c["motor"] = q[5]
					c["hi"] = true
					c["niv"]["caja"] = 7
					c["garrafas"] = []
					vh["cfg"] = c
				vh["comb"] = 8.0
				vh["aceite"] = 1.0
				vh["agua"] = 1.0
				_pide({"q": "trae", "id": 1, "p": [a.x, a.y, a.z], "yaw": w[1]})
			"cuenta":
				var c: CocheSim = ca.vivos.get(1)
				print("HI GASTO t=%.0f km=%.3f comb=%.2f media=%.2f kmh=%.0f teor=%.2f autonomia=%.1f" % [_gui_t, float(Y["km"]), c.combustible, float(_lkm[1]), c.kmh(), Ef.lkm(c.st), autonomia()])
			"di":
				var c: CocheSim = ca.vivos.get(coche)
				print("HI %s t=%.1f k=%d p=%s y-suelo=%.2f coche=%d v=%.1f comb=%.2f aceite=%.2f temp=%.2f dinero=%.1f mano=%s mochila=%s vivos=%s gente=%s max=%.0f draws=%d prims=%d fps=%d obj=%s" % [rol, _gui_t, _k_de(p), p, p.y - float(mu.altura(p.x, p.z)), coche, c.vf if c else 0.0, c.combustible if c else 0.0, _vh(coche).get("aceite", 0.0) if c else 0.0, c.temp if c else 0.0, float(Y["dinero"]), Y["mano"], Y["mochila"], ca.vivos.keys(), gente.keys(), float(Y["max"]), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), Engine.get_frames_per_second(), _obj.get("t", "-")])
			"fin":
				Datos.fase("")
				get_tree().quit()
	if _prueba.has("escala"):
		var si: Dictionary = mu.sitio(p, 3.0)
		if not si.is_empty():
			var l: Vector3 = mu.a_sitio(si, p)
			var r := Vector2(l.x, l.z).length()
			var s := float(_prueba["escala"][1])
			var d := Vector3(l.z, 0, -l.x).normalized() * s - Vector3(l.x, 0, l.z).normalized() * clampf((r - float(_prueba["escala"][0])) * 2.0, -1.0, 1.0)
			d = (si["b"] as Basis) * d
			yaw = atan2(d.x, d.z)
			pn.mueve = Vector2(0, 0.8)
	if _prueba.has("anda"):
		pn.mueve = _prueba["anda"][0]
		_prueba["anda"][1] -= dt
		if _prueba["anda"][1] <= 0.0:
			_prueba.erase("anda")
	for q in ["usa", "empuja"]:
		if _prueba.has(q):
			pn._pulsados[q] = true
			_prueba[q] -= dt
			if _prueba[q] <= 0.0:
				_prueba.erase(q)

## TODO-TESTEO: "prueba_conduce:motor:caja" recorre los 13 sectores por cada camino con el todoterreno y cuenta tiempos, gasto y percances
func _recorre(q: PackedStringArray) -> void:
	var id := 1
	E["coches"][id]["cfg"]["motor"] = q[2]
	var sl: Array = []
	for _i in int(Datos.motor(q[2])["slots"]):
		sl.append("")
	E["coches"][id]["cfg"]["slots"] = sl
	E["coches"][id]["cfg"]["niv"]["caja"] = int(q[3])
	E["coches"][id]["cfg"]["niv"]["deposito"] = 8
	E["coches"][id]["aceite"] = 1.0
	_prueba["auto"] = true
	var de := int(q[4]) if q.size() > 4 else 0
	var a := int(q[5]) if q.size() > 5 else 13
	for k in range(de, a):
		for ca_ in (plan[k]["lineas"] as Array).size():
			if coche >= 0:
				_pide({"q": "baja", "id": coche})
			mu.muda(k)
			_seguro = Vector3(1e9, 0, 0)
			while not mu.sec.has(k) or not mu.pide.is_empty() or k < 12 and not mu.sec.has(k + 1):
				p = Vector3(0, 0, 2048)
				mu.atiende([p], true)
				await get_tree().process_frame
			var w: Array = mu.camino(k, ca_, 30.0)
			p = w[0] + Vector3(3, 0, 0)
			ca.quita(id)
			_vh(id)["p"] = [w[0].x, w[0].y, w[0].z + k * LZ]
			_vh(id)["yaw"] = w[1]
			_vh(id)["comb"] = 85.0
			_vh(id)["agua"] = 1.0
			_vh(id)["dano"] = [0.0, 0.0, 0.0, 0.0]
			_vh(id)["fuera"] = [false, false, false, false]
			_vh(id)["cfg"]["roto"] = false
			_vh(id)["cfg"]["desgaste"] = 0.0
			_coches_cerca(true)
			_sube(id)
			var c: CocheSim = ca.vivos[id]
			mu._cam_ant[id] = [k, ca_, 6, 0.0]
			var lar := float(plan[k]["largos"][ca_])
			var t0: float = ca.tiempo
			var g0 := c.combustible
			var mejor := 0.0
			var parado := 0.0
			var caidas := 0
			var ultimo := c.pos
			var vmax := 0.0
			var tmx := 0.0
			var atasc := ""
			while ca.tiempo - t0 < 900.0:
				await get_tree().physics_frame
				c = ca.vivos.get(id)
				if c == null:
					break
				mu._cam_ant[id] = [mu.cerca(c.pos, id)[0], ca_, mu.cerca(c.pos, id)[2], 0.0] if int(mu.cerca(c.pos, id)[0]) == k else mu._cam_ant.get(id, [k, ca_, 0, 0.0])
				var o: Array = mu.cerca(c.pos, id)
				if int(o[0]) != k:
					mejor = lar
					break
				if c.pos.distance_to(ultimo) > 60.0:
					caidas += 1
				ultimo = c.pos
				vmax = maxf(vmax, c.vf)
				tmx = maxf(tmx, c.temp)
				if float(o[2]) * 5.0 > mejor + 2.0:
					mejor = float(o[2]) * 5.0
					parado = 0.0
				else:
					parado += 1.0 / 60.0
				if mejor > lar - 40.0:
					break
				if parado > 14.0:
					parado = 0.0
					atasc += " %d(l=%.0f v=%.1f yy=%.2f at=%.1f)" % [int(mejor), float(o[3]), c.vf, c.base.z.y, c.atasco]
					var w2: Array = mu.camino(k, ca_, mejor + 45.0)
					c.pos = w2[0]
					c.yaw = w2[1]
					c.vel = Vector3.ZERO
					ultimo = c.pos
			var ti: float = ca.tiempo - t0
			print("PRU k=%d c=%d %s largo=%d t=%.0f media=%.0f km/h max=%.0f gasto=%.1f L (%.1f L/km) temp=%.2f ruedas=%d roto=%s caidas=%d ATASCOS:%s" % [k, ca_, mu.NOMBRES[k], lar, ti, lar / maxf(1.0, ti) * 3.6, vmax * 3.6, g0 - c.combustible, (g0 - c.combustible) / lar * 1000.0, tmx, c.planas(), c.roto_en_carrera, caidas, atasc])
	get_tree().quit()


func _piloto(c: CocheSim) -> void:   # TODO-TESTEO: conduce solo por el camino
	var o: Array = mu.cerca(c.pos, c.id)
	var a := float(o[2]) * 5.0 + 14.0 + absf(c.vf) * 0.9
	var w: Array = mu.camino(o[0], o[1], a)
	var d: Vector3 = w[0] - c.pos
	var g := wrapf(atan2(d.x, d.z) - c.yaw, -PI, PI)
	c.giro = clampf(-g * 2.2, -1.0, 1.0)
	c.gas = 1.0 if absf(g) < 0.6 or c.vf < 7.0 else 0.2
	c.freno = 0.6 if absf(g) > 0.7 and c.vf > 12.0 else 0.0
	if c.atascado():
		var b := int(Time.get_ticks_msec() if DisplayServer.get_name() != "headless" else ca.tiempo * 1000.0) % 900 < 450
		c.gas = 1.0 if b else 0.0
		c.freno = 0.0 if b else 1.0
