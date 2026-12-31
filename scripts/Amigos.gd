extends Node
## Amigos y buscador de partidas, sin servidor propio: se llama por el mismo servidor público de salas (PeerJS) que Red.gd
## y lo que se cuentan va directo de un móvil al otro (el servidor solo deja pasar llamadas de WebRTC, no mensajes).
## - Cada jugador tiene un código de amigo fijo de 8 letras y está «de guardia» con él mientras tiene el juego abierto.
##   Para saber si un amigo está conectado se le pregunta; si no hay nadie con ese código, el servidor avisa.
## - Las salas públicas ocupan uno de los HUECOS conocidos; buscar partidas es preguntar en todos.
## - Al hacerse amigos se reparten una clave: sin ella nadie puede hacerse pasar por un amigo ni saber si estás.

signal cambio                                   # algo que enseñar ha cambiado
signal aviso(texto: String)
signal invitado(nombre: String, sala: String)

const RUTA := "user://amigos.json"
const PRE := "polvoychatarra-v2-"
const HUECOS := 14
const MAX_AMIGOS := 40
const LETRAS := "ABCDEFGHJKLMNPQRSTUVWXYZ"


## Una conexión con el servidor de salas con un nombre concreto; si se corta, se vuelve a poner sola.
## Para hablar con otro se le llama (oferta de WebRTC) y se queda abierto un canal directo con él.
class Linea:
	const TOPE_TUBOS := 24
	var url := ""
	var id := ""
	var token := ""
	var ws := WebSocketPeer.new()
	var abierta := false
	var ocupado := false                        # ese nombre ya lo tiene otro
	var llega: Callable                         # (de, datos)
	var nadie: Callable                         # (a quién): no está conectado
	var al_abrir: Callable
	var descanso := 60.0                        # segundos sin volver a llamar a quien no estaba
	var a_la_vez := 3                           # llamadas sin contestar a un tiempo
	var _reintento := 0.0
	var _espera := 2.0
	var _latido := 0.0
	var _lleva := 0.0                           # segundos en el estado actual (conectando o abierta)
	var _viva := false
	var _tubos := {}                            # con quién → {rtc, dc, cid, mio, abierto, cola, t}
	var _llamar := {}                           # a quién → cosas que decirle
	var _ausente := {}                          # quien no estaba → segundos que faltan para volver a llamarle

	func abrir(u: String, i: String, t: String) -> void:
		_cuelga_todo()
		if _viva and ws.get_ready_state() != WebSocketPeer.STATE_CLOSED:
			ws.close()
			ws = WebSocketPeer.new()
		url = u
		id = i
		token = t
		abierta = false
		_viva = true
		_reintento = 0.0
		_espera = 2.0

	func cerrar() -> void:
		_viva = false
		abierta = false
		_cuelga_todo()
		ws.close()

	func _conecta() -> void:
		ws = WebSocketPeer.new()
		ocupado = false
		_lleva = 0.0
		ws.connect_to_url("%s?key=peerjs&id=%s&token=%s&version=1.5.4" % [url, id, token])
		_reintento = _espera
		_espera = minf(45.0, _espera * 1.7)

	func mira(dt: float) -> void:
		if not _viva:
			if ws.get_ready_state() != WebSocketPeer.STATE_CLOSED:
				ws.poll()
			return
		_mira_tubos(dt)
		ws.poll()
		_lleva += dt
		var st := ws.get_ready_state()
		if st == WebSocketPeer.STATE_CLOSED:
			abierta = false
			_reintento -= dt
			if _reintento <= 0.0:
				_conecta()
			return
		if st != WebSocketPeer.STATE_OPEN:
			if _lleva > 20.0:          # se ha quedado a medias: otra vez
				ws = WebSocketPeer.new()
			return
		while _viva and ws.get_available_packet_count() > 0:
			var d = JSON.parse_string(ws.get_packet().get_string_from_utf8())
			if d is Dictionary:
				_lee(d)
		if abierta and _lleva > 20.0:          # aguanta: si algún día se corta, se vuelve enseguida
			_espera = 2.0
		_latido -= dt
		if _latido <= 0.0 and _viva:
			_latido = 5.0
			ws.send_text("{\"type\":\"HEARTBEAT\"}")

	func _lee(d: Dictionary) -> void:
		var de := str(d.get("src", ""))
		var pl = d.get("payload", {})
		match str(d.get("type", "")):
			"OPEN":
				abierta = true
				_lleva = 0.0
				if al_abrir.is_valid():
					al_abrir.call()
			"ID-TAKEN":
				ocupado = true
				ws.close()
			"EXPIRE":
				if _tubos.has(de) and _tubos[de]["mio"] and not _tubos[de]["abierto"]:
					_no_esta(de)
			"OFFER":
				if pl is Dictionary and pl.get("sdp") is Dictionary and de != "":
					_me_llaman(de, str(pl.get("connectionId", "")), str(pl["sdp"].get("sdp", "")))
			"ANSWER":
				if pl is Dictionary and pl.get("sdp") is Dictionary and _es(de, pl) and _tubos[de]["mio"]:
					_tubos[de]["rtc"].set_remote_description("answer", str(pl["sdp"].get("sdp", "")))
			"CANDIDATE":
				if pl is Dictionary and pl.get("candidate") is Dictionary and _es(de, pl):
					var c: Dictionary = pl["candidate"]
					_tubos[de]["rtc"].add_ice_candidate(str(c.get("sdpMid", "0")), int(c.get("sdpMLineIndex", 0)), str(c.get("candidate", "")))

	func _es(de: String, pl: Dictionary) -> bool:
		return _tubos.has(de) and _tubos[de]["cid"] == str(pl.get("connectionId", ""))

	## Decirle algo a alguien: por el canal si ya está puesto; si no, se le llama. «ya»: aunque hace poco no estuviera
	func manda(a: String, obj: Dictionary, ya := false) -> void:
		if _tubos.has(a):
			var tb: Dictionary = _tubos[a]
			if tb["abierto"]:
				(tb["dc"] as WebRTCDataChannel).put_packet(JSON.stringify(obj).to_utf8_buffer())
			else:
				_apila(tb["cola"], obj)
			return
		if ya:
			_ausente.erase(a)
		if not _viva or _ausente.has(a):
			return
		if not _llamar.has(a):
			_llamar[a] = []
		_apila(_llamar[a], obj)

	func _apila(cola: Array, obj: Dictionary) -> void:
		for i in cola.size():
			if cola[i].get("k") == obj.get("k"):
				cola[i] = obj
				return
		cola.append(obj)

	func _mira_tubos(dt: float) -> void:
		for a: String in _ausente.keys():
			_ausente[a] -= dt
			if _ausente[a] <= 0.0:
				_ausente.erase(a)
		var sonando := 0
		for a: String in _tubos.keys():
			var tb: Dictionary = _tubos[a]
			tb["t"] += dt
			var rtc: WebRTCPeerConnection = tb["rtc"]
			var dc: WebRTCDataChannel = tb["dc"]
			rtc.poll()
			if not _tubos.has(a) or _tubos[a] != tb:
				continue
			var st := dc.get_ready_state()
			if st == WebRTCDataChannel.STATE_OPEN:
				if not tb["abierto"]:
					tb["abierto"] = true
					_ausente.erase(a)
					for o: Dictionary in tb["cola"]:
						dc.put_packet(JSON.stringify(o).to_utf8_buffer())
					tb["cola"] = []
				while dc.get_available_packet_count() > 0:
					var d = JSON.parse_string(dc.get_packet().get_string_from_utf8())
					if d is Dictionary and llega.is_valid():
						llega.call(a, d)
					if not _tubos.has(a) or _tubos[a] != tb:
						break
			elif tb["abierto"] or rtc.get_connection_state() in [WebRTCPeerConnection.STATE_FAILED, WebRTCPeerConnection.STATE_CLOSED] or tb["t"] > 25.0:
				if tb["abierto"]:          # estaba y se ha ido
					_cuelga(a)
					if nadie.is_valid():
						nadie.call(a)
				else:
					_no_esta(a)
			else:
				sonando += int(tb["mio"])
		for a: String in _llamar.keys():
			if not abierta or sonando >= a_la_vez or _tubos.size() >= TOPE_TUBOS:
				break
			var cola: Array = _llamar[a]
			_llamar.erase(a)
			var rtc := _tubo(a, Red.nuevo_cid(), true, cola)
			if rtc != null:
				rtc.create_offer()
			sonando += 1
			break          # una por fotograma: crear la conexión cuesta un poco

	func _tubo(a: String, cid: String, mio: bool, cola: Array) -> WebRTCPeerConnection:
		var rtc := WebRTCPeerConnection.new()
		if rtc.initialize(Red.ICE) != OK:
			return null
		var dc := rtc.create_data_channel("pyc", {"negotiated": true, "id": 1})
		if dc == null:
			return null
		_tubos[a] = {"rtc": rtc, "dc": dc, "cid": cid, "mio": mio, "abierto": false, "cola": cola, "t": 0.0}
		rtc.session_description_created.connect(func(t: String, sdp: String):
			if not _tubos.has(a) or _tubos[a]["cid"] != cid:
				return
			_tubos[a]["rtc"].set_local_description(t, sdp)
			_al_servidor({"type": t.to_upper(), "dst": a, "payload": Red.oferta(sdp, cid, {"k": "amigos"}) if t == "offer" else Red.respuesta(sdp, cid)}))
		rtc.ice_candidate_created.connect(func(m: String, i: int, n: String):
			if _tubos.has(a) and _tubos[a]["cid"] == cid:
				_al_servidor({"type": "CANDIDATE", "dst": a, "payload": Red.candidato(m, i, n, cid)}))
		return rtc

	func _me_llaman(de: String, cid: String, sdp: String) -> void:
		var cola: Array = _llamar.get(de, [])
		_llamar.erase(de)
		if _tubos.has(de):
			var tb: Dictionary = _tubos[de]
			if tb["mio"] and not tb["abierto"] and id < de:          # nos llamamos los dos a la vez: vale la del que va antes
				return
			cola = tb["cola"]
			_cuelga(de)
		elif _tubos.size() >= TOPE_TUBOS:
			return
		_ausente.erase(de)
		var rtc := _tubo(de, cid, false, cola)
		if rtc != null:
			rtc.set_remote_description("offer", sdp)

	func _no_esta(a: String) -> void:
		_cuelga(a)
		_ausente[a] = descanso
		if nadie.is_valid():
			nadie.call(a)

	func _cuelga(a: String) -> void:
		var tb: Dictionary = _tubos[a]
		_tubos.erase(a)
		(tb["dc"] as WebRTCDataChannel).close()
		(tb["rtc"] as WebRTCPeerConnection).close()

	func _cuelga_todo() -> void:
		for a: String in _tubos.keys():
			_cuelga(a)
		_llamar.clear()
		_ausente.clear()

	func _al_servidor(d: Dictionary) -> void:
		if abierta and ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
			ws.send_text(JSON.stringify(d))


var nombre := ""
var cod := ""                                   # mi código de amigo
var amigos: Array = []                          # [{cod, nom, clave, ok}]  ok = me ha aceptado
var pedidas: Array = []                         # gente que quiere ser amiga: [{cod, nom, clave}]
var salas := {}                                 # salas públicas vistas: código → info + "t"
var buscando := false
var yo: Callable                                # → Dictionary con lo que estoy haciendo (lo pone Main)
var quieto: Callable                            # → true mientras se corre: entonces no se llama a quien no está (él llamará al abrir el juego)
var activo := false
var primera_vez := false

var _token := ""
var _estado := {}                               # código de amigo → {info, t}
var _guardia := Linea.new()
var _busca := Linea.new()
var _hueco := Linea.new()
var _publica := false
var _probados := 0
var _t := 0.0
var _tb := 0.0
var _busca_t := 0.0
var _rechazados: Array = []
var _tarjetas := {}                             # peticiones hechas dentro de una sala: clave → nombre
var _invitaciones := {}                         # de quién → cuándo (para no repetir)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_carga()
	_guardia.llega = _me_llega
	_guardia.nadie = func(a: String):
		var c := a.trim_prefix(PRE + "u-")
		if _estado.erase(c):
			cambio.emit()
	_guardia.al_abrir = func(): _t = 0.0
	_busca.descanso = 10.0          # los huecos de las salas públicas se miran más a menudo
	_busca.a_la_vez = 5
	_busca.llega = func(_de: String, d: Dictionary):
		if str(d.get("k", "")) == "sala":
			_apunta_sala(d)
	_busca.al_abrir = func(): _tb = 0.0
	_hueco.llega = _me_preguntan
	_hueco.al_abrir = func(): _probados = 0


func empezar() -> void:
	if not Red.disponible():
		return
	activo = true
	_guardia.abrir(Red.servidor, PRE + "u-" + cod, _token)


static func limpio(t: String, largo := 12) -> String:
	var s := ""
	for c in t.strip_edges():
		if c == " " or c in "._-" or (c.to_upper() != c.to_lower()) or c.is_valid_int():
			s += c
	return s.left(largo).strip_edges()


static func bonito(c: String) -> String:
	return c.left(4) + "-" + c.substr(4)


static func codigo(t: String) -> String:
	var s := ""
	for c in t.to_upper():
		if c in LETRAS:
			s += c
	return s


func _azar(n: int) -> String:
	var s := ""
	var b := Crypto.new().generate_random_bytes(n)
	for i in n:
		s += LETRAS[b[i] % LETRAS.length()]
	return s


func _carga() -> void:
	var d = JSON.parse_string(FileAccess.get_file_as_string(RUTA)) if FileAccess.file_exists(RUTA) else null
	if d is Dictionary and str(d.get("cod", "")).length() == 8:
		nombre = limpio(str(d.get("nombre", "")))
		cod = str(d["cod"])
		_token = str(d.get("token", _azar(16)))
		amigos = d.get("amigos", [])
		pedidas = d.get("pedidas", [])
		_rechazados = d.get("no", [])
	else:
		primera_vez = true
		cod = _azar(8)
		_token = _azar(16)
		nombre = "Piloto %d" % randi_range(100, 999)
		guardar()


func guardar() -> void:
	var f := FileAccess.open(RUTA, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"cod": cod, "token": _token, "nombre": nombre, "amigos": amigos, "pedidas": pedidas, "no": _rechazados.slice(-60)}))


func poner_nombre(t: String) -> void:
	var n := limpio(t)
	if n == "" or n == nombre:
		return
	nombre = n
	guardar()
	cambio.emit()


func _busca_amigo(c: String) -> Dictionary:
	for a: Dictionary in amigos:
		if a["cod"] == c:
			return a
	return {}


# ------------------------------------------------------------------ amigos

## Devuelve "" si se ha pedido bien o el motivo por el que no
func pedir(texto: String) -> String:
	var c := codigo(texto)
	if c.length() != 8:
		return "El código de amigo son 8 letras"
	if c == cod:
		return "Ese es tu propio código"
	for p: Dictionary in pedidas:          # ya me lo había pedido él: con esto basta
		if p["cod"] == c:
			aceptar(c)
			return ""
	if not _busca_amigo(c).is_empty():
		return "Ya lo tienes en la lista"
	if amigos.size() >= MAX_AMIGOS:
		return "Lista llena (%d amigos)" % MAX_AMIGOS
	_rechazados.erase(c)
	amigos.append({"cod": c, "nom": bonito(c), "clave": _azar(12), "ok": false})
	guardar()
	_t = 0.0
	cambio.emit()
	return ""


## Petición para mandar a alguien con quien ya estoy en una sala (va por la conexión de la sala)
func tarjeta() -> Dictionary:
	return {"k": "sol", "cod": cod, "nom": nombre, "clave": _azar(12)}


func pedir_en_sala(nom: String) -> Dictionary:
	var t := tarjeta()
	_tarjetas[t["clave"]] = nom
	return t


func solicitud(d: Dictionary) -> void:
	var c := codigo(str(d.get("cod", "")))
	var clave := str(d.get("clave", ""))
	if c.length() != 8 or c == cod or clave.length() < 8 or clave.length() > 32 or _rechazados.has(c):
		return
	var nom := limpio(str(d.get("nom", "")))
	var a := _busca_amigo(c)
	if not a.is_empty():
		if bool(a["ok"]) and clave != str(a["clave"]):
			return
		if not bool(a["ok"]):          # nos hemos pedido los dos a la vez: vale la clave del código que va antes
			a["ok"] = true
			a["nom"] = nom if nom != "" else a["nom"]
			if c < cod:
				a["clave"] = clave
			guardar()
			aviso.emit("%s y tú ya sois amigos" % a["nom"])
			cambio.emit()
		_acepto(c, str(a["clave"]))
		return
	for p: Dictionary in pedidas:
		if p["cod"] == c:
			p["clave"] = clave
			p["nom"] = nom
			return
	if pedidas.size() >= 20:
		return
	pedidas.append({"cod": c, "nom": nom if nom != "" else bonito(c), "clave": clave})
	guardar()
	aviso.emit("%s quiere ser tu amigo" % pedidas[-1]["nom"])
	cambio.emit()


func _acepto(c: String, clave: String) -> void:
	_guardia.manda(PRE + "u-" + c, {"k": "sol_ok", "cod": cod, "nom": nombre, "clave": clave}, true)


func aceptar(c: String) -> void:
	for p: Dictionary in pedidas:
		if p["cod"] == c:
			pedidas.erase(p)
			amigos.append({"cod": c, "nom": p["nom"], "clave": p["clave"], "ok": true})
			_acepto(c, p["clave"])
			guardar()
			_t = 0.0
			cambio.emit()
			return


func rechazar(c: String) -> void:
	for p: Dictionary in pedidas:
		if p["cod"] == c:
			pedidas.erase(p)
			_rechazados.append(c)
			guardar()
			cambio.emit()
			return


func quitar(c: String) -> void:
	var a := _busca_amigo(c)
	if not a.is_empty():
		amigos.erase(a)
		_estado.erase(c)
		guardar()
		cambio.emit()


## Lista para enseñar: primero los que están jugando con sitio, luego los conectados y al final el resto
func lista() -> Array:
	var l: Array = []
	for a: Dictionary in amigos:
		var es: Dictionary = _estado.get(a["cod"], {})
		l.append({"cod": a["cod"], "nom": a["nom"], "ok": a["ok"], "on": not es.is_empty(), "info": es.get("info", {})})
	l.sort_custom(func(x, y):
		var px := (4 if x["on"] else 0) + (2 if str(x["info"].get("sala", "")) != "" and int(x["info"]["n"]) < int(x["info"]["max"]) else 0) + (1 if x["ok"] else 0)
		var py := (4 if y["on"] else 0) + (2 if str(y["info"].get("sala", "")) != "" and int(y["info"]["n"]) < int(y["info"]["max"]) else 0) + (1 if y["ok"] else 0)
		return px > py if px != py else str(x["nom"]).naturalnocasecmp_to(str(y["nom"])) < 0)
	return l


func conectados() -> int:
	return _estado.size()


func invitar(c: String, sala: String) -> void:
	var a := _busca_amigo(c)
	if not a.is_empty():
		_guardia.manda(PRE + "u-" + c, {"k": "inv", "cod": cod, "nom": nombre, "clave": a["clave"], "sala": sala}, true)


func _me_llega(de: String, d: Dictionary) -> void:
	var k := str(d.get("k", ""))
	if de != PRE + "u-" + str(d.get("cod", "")):          # dice ser quien no es
		return
	if k == "sol":
		solicitud(d)
		return
	var a := _busca_amigo(str(d.get("cod", "")))
	var cl := str(d.get("clave", ""))
	if a.is_empty() and k == "sol_ok" and _tarjetas.has(cl) and amigos.size() < MAX_AMIGOS:
		a = {"cod": codigo(str(d["cod"])), "nom": str(_tarjetas[cl]), "clave": cl, "ok": false}
		_tarjetas.erase(cl)
		amigos.append(a)
	if a.is_empty() or str(d.get("clave", "")) != str(a["clave"]):
		return
	var nom := limpio(str(d.get("nom", "")))
	if nom != "" and nom != a["nom"]:
		a["nom"] = nom
		guardar()
	if not bool(a["ok"]):
		a["ok"] = true
		guardar()
		aviso.emit("%s ha aceptado: ya sois amigos" % a["nom"])
	match k:
		"estas":
			_guardia.manda(PRE + "u-" + str(a["cod"]), _ficha("estoy", a))
			_apunta_amigo(a, d)
		"estoy":
			_apunta_amigo(a, d)
		"sol_ok":
			_guardia.manda(PRE + "u-" + str(a["cod"]), _ficha("estas", a))
		"inv":
			var s := codigo(str(d.get("sala", "")))
			var ya := int(_invitaciones.get(a["cod"], -20000))
			if s.length() == 4 and Time.get_ticks_msec() - ya > 5000:
				_invitaciones[a["cod"]] = Time.get_ticks_msec()
				invitado.emit(str(a["nom"]), s)
	cambio.emit()


func _ficha(k: String, a: Dictionary) -> Dictionary:
	var d := {"k": k, "cod": cod, "nom": nombre, "clave": a["clave"]}
	d["i"] = yo.call() if yo.is_valid() else {}
	return d


func _apunta_amigo(a: Dictionary, d: Dictionary) -> void:
	var i = d.get("i", {})
	_estado[a["cod"]] = {"info": _sano(i if i is Dictionary else {}), "t": 0.0}


## Lo que cuentan de su sala, repasado: viene de fuera
func _sano(i: Dictionary) -> Dictionary:
	var s := codigo(str(i.get("sala", "")))
	return {"sala": s if s.length() == 4 else "", "nom": limpio(str(i.get("nom", ""))), "n": clampi(int(i.get("n", 0)), 0, 99), "max": clampi(int(i.get("max", 4)), 1, 99),
		"est": limpio(str(i.get("est", "")), 14), "mapa": limpio(str(i.get("mapa", "")), 20), "queda": clampi(int(i.get("queda", 0)), 0, 999),
		"v": int(i.get("v", 0)), "coches": clampi(int(i.get("coches", 100)), 1, 100)}


# ------------------------------------------------------------------ salas públicas

## Deja mi sala a la vista de todos (o la quita)
func publicar(si: bool) -> void:
	if si == _publica:
		return
	_publica = si
	if si:
		_probados = 0
		_prueba_hueco()
	else:
		_hueco.cerrar()


func es_publica() -> bool:
	return _publica


func _prueba_hueco() -> void:
	_hueco.abrir(Red.servidor, PRE + "pub-%d" % _probados, _azar(12))


func _me_preguntan(de: String, d: Dictionary) -> void:
	if str(d.get("k", "")) == "hay" and yo.is_valid():
		var i: Dictionary = yo.call()
		if str(i.get("sala", "")) != "":
			_hueco.manda(de, i.merged({"k": "sala"}))


func _apunta_sala(d: Dictionary) -> void:
	var i := _sano(d)
	if i["sala"] == "" or i["sala"] == Red.codigo and Red.activo:
		return
	i["t"] = 0.0
	salas[i["sala"]] = i
	cambio.emit()


func buscar(si: bool) -> void:
	if si == buscando or not activo:
		return
	buscando = si
	_busca_t = 0.0
	if si:
		_busca.abrir(Red.servidor, PRE + "b-" + _azar(12), _azar(12))
	else:
		_busca.cerrar()
		salas.clear()


## Segundos que lleva buscando con la línea abierta (para «buscando…» y la partida rápida)
func lleva_buscando() -> float:
	return _busca_t


func sin_red() -> bool:
	return activo and not _guardia.abierta


## La mejor sala para entrar ya: la que espera en la sala antes que la que corre, y con más gente
func mejor_sala(version: int) -> String:
	var mejor := ""
	var nota := -1
	for s: String in salas:
		var i: Dictionary = salas[s]
		if int(i["v"]) != version or int(i["n"]) >= int(i["max"]):
			continue
		var q := int(i["n"]) + (0 if str(i["est"]) == "EN CARRERA" else 10)
		if q > nota:
			nota = q
			mejor = s
	return mejor


# ------------------------------------------------------------------ reloj

func _process(dt: float) -> void:
	if not activo:
		return
	_guardia.mira(dt)
	_busca.mira(dt)
	_hueco.mira(dt)
	if _publica and _hueco.ocupado:          # ese hueco es de otra sala: al siguiente
		_hueco.ocupado = false
		_probados += 1
		if _probados < HUECOS:
			_prueba_hueco()
		else:
			_publica = false
			_hueco.cerrar()
			aviso.emit("Ahora mismo no caben más salas públicas: usa el código")
			cambio.emit()
	for c: String in _estado.keys():
		_estado[c]["t"] = float(_estado[c]["t"]) + dt
		if float(_estado[c]["t"]) > 50.0 or not _guardia.abierta:
			_estado.erase(c)
			cambio.emit()
	_t -= dt
	if _t <= 0.0 and _guardia.abierta:
		_t = 18.0
		var corre: bool = quieto.is_valid() and quieto.call()
		for a: Dictionary in amigos:
			if corre and not _guardia._tubos.has(PRE + "u-" + str(a["cod"])):
				continue
			_guardia.manda(PRE + "u-" + str(a["cod"]), _ficha("estas", a) if bool(a["ok"]) else {"k": "sol", "cod": cod, "nom": nombre, "clave": a["clave"]})
	if not buscando:
		return
	for s: String in salas.keys():
		salas[s]["t"] = float(salas[s]["t"]) + dt
		if float(salas[s]["t"]) > 15.0:
			salas.erase(s)
			cambio.emit()
	if _busca.abierta:
		_busca_t += dt
		_tb -= dt
		if _tb <= 0.0:
			_tb = 5.0
			for i in HUECOS:
				_busca.manda(PRE + "pub-%d" % i, {"k": "hay"})


## En cuanto cambia lo que hago (entro en una sala, empieza la carrera…) se enteran los amigos conectados
func contar() -> void:
	for a: Dictionary in amigos:
		if _estado.has(a["cod"]):
			_guardia.manda(PRE + "u-" + str(a["cod"]), _ficha("estoy", a))
