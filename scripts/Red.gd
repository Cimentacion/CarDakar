extends Node
## Online por internet sin servidor propio:
## - Señalización con el servidor público de PeerJS (WebSocket) usando un código de sala.
## - Conexión directa entre móviles con WebRTC (extensión webrtc-native).
## El anfitrión (id 1) manda; cada cliente conduce su propio coche.

signal estado(texto: String)
signal conectado(id: int)
signal desconectado(id: int)
signal mensaje(de: int, datos: Dictionary)
signal snapshot(datos: PackedByteArray)
signal coche_remoto(de: int, datos: PackedByteArray)
signal sala_lan(codigo: String)      # alguien ha creado sala en la misma wifi

const SERVIDOR := "wss://0.peerjs.com:443/peerjs"
const PREFIJO := "polvoychatarra-v2-"
const LETRAS := "ABCDEFGHJKLMNPQRSTUVWXYZ"
const ICE := {"iceServers": [
	{"urls": ["stun:stun.l.google.com:19302", "stun:stun1.l.google.com:19302", "stun:stun.cloudflare.com:3478"]},
]}

var servidor := SERVIDOR    # TODO-TESTEO: se puede cambiar con PYC_SENAL
var ws := WebSocketPeer.new()
var activo := false
var es_host := false
var codigo := ""
var mi_pj := ""
var mi_id := 1
var mp: WebRTCMultiplayerPeer
var conexiones := {}    # id -> {"rtc": WebRTCPeerConnection, "pj": String}
var _latido := 0.0
var _ws_abierto := false
var _token := ""              # el mismo para toda la sala: así el servidor deja volver a entrar si se corta
var _sala_puesta := false     # el servidor ya nos dio el código: no se cambia aunque se corte
var _vuelve_t := 0.0
var _join_t := 0.0
# partidas en la misma wifi: el anfitrión avisa por difusión UDP y los demás escuchan
const PUERTO_LAN := 47731
var _lan_rx := PacketPeerUDP.new()
var _lan_tx := PacketPeerUDP.new()
var _lan_escucha := false
var _lan_t := 0.0
var salas_lan := {}            # código → segundos desde el último aviso
var disp := ""                 # identificador fijo de este móvil: si vuelve a entrar, el anfitrión quita su entrada vieja
const MAX_JUGADORES := 6       # en una sala, contando al anfitrión
const ESPERA_CONEXION := 25000 # ms: un intento de entrada que no conecta en este tiempo se borra (si no, ocupa hueco para siempre)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var f := FileAccess.open("user://red_disp.txt", FileAccess.READ)
	if f:
		disp = f.get_as_text().strip_edges()
	if disp.length() < 8:
		disp = "%x%x" % [randi(), Time.get_ticks_usec()]
		var g := FileAccess.open("user://red_disp.txt", FileAccess.WRITE)
		if g:
			g.store_string(disp)
	var s := OS.get_environment("PYC_SENAL")
	if s != "":
		servidor = s
	multiplayer.peer_connected.connect(func(id): conectado.emit(id))
	multiplayer.peer_disconnected.connect(func(id):
		conexiones.erase(id)
		desconectado.emit(id))


func disponible() -> bool:
	return ClassDB.class_exists("WebRTCPeerConnectionExtension") or ClassDB.class_exists("WebRTCLibPeerConnection")


func crear_sala() -> void:
	cerrar()
	es_host = true
	mi_id = 1
	codigo = ""
	for i in 4:
		codigo += LETRAS[randi() % LETRAS.length()]
	if OS.get_environment("PYC_CODIGO") != "":   # TODO-TESTEO
		codigo = OS.get_environment("PYC_CODIGO")
	mi_pj = PREFIJO + codigo
	_token = str(randi())
	_sala_puesta = false
	mp = WebRTCMultiplayerPeer.new()
	mp.create_server()
	multiplayer.multiplayer_peer = mp
	activo = true
	_abrir_ws()
	estado.emit("Abriendo sala %s…" % codigo)


func unirse(cod: String) -> void:
	cerrar()
	es_host = false
	codigo = cod.strip_edges().to_upper()
	mi_id = randi_range(2, 1 << 30)
	mi_pj = PREFIJO + "c" + str(mi_id)
	_token = str(randi())
	mp = WebRTCMultiplayerPeer.new()
	mp.create_client(mi_id)
	multiplayer.multiplayer_peer = mp
	activo = true
	_abrir_ws()
	estado.emit("Buscando la sala %s…" % codigo)


func cerrar() -> void:
	if _ws_abierto or ws.get_ready_state() != WebSocketPeer.STATE_CLOSED:
		ws.close()
	_ws_abierto = false
	for id in conexiones.keys():
		conexiones[id]["rtc"].close()
	conexiones.clear()
	if mp:
		mp.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	activo = false
	es_host = false


func ids_conectados() -> Array:
	return Array(multiplayer.get_peers())


func _abrir_ws() -> void:
	ws = WebSocketPeer.new()
	var url := "%s?key=peerjs&id=%s&token=%s&version=1.5.4" % [servidor, mi_pj, _token]
	var err := ws.connect_to_url(url)
	if err != OK:
		estado.emit("No se pudo conectar al servidor de salas (%d)" % err)


## Escuchar (o dejar de escuchar) los avisos de salas de la misma wifi
func escuchar_lan(si: bool) -> void:
	if si and not _lan_escucha:
		_lan_rx.close()
		_lan_escucha = _lan_rx.bind(PUERTO_LAN) == OK
	elif not si and _lan_escucha:
		_lan_rx.close()
		_lan_escucha = false
		salas_lan.clear()


func _lan(dt: float) -> void:
	# anfitrión: avisa cada segundo de su sala a toda la red local
	if activo and es_host and codigo != "":
		_lan_t -= dt
		if _lan_t <= 0.0:
			_lan_t = 1.0
			_lan_tx.set_broadcast_enabled(true)
			if _lan_tx.set_dest_address("255.255.255.255", PUERTO_LAN) == OK:
				_lan_tx.put_packet(("PYC2|" + codigo).to_utf8_buffer())
	if not _lan_escucha:
		return
	while _lan_rx.get_available_packet_count() > 0:
		var txt := _lan_rx.get_packet().get_string_from_utf8()
		if txt.begins_with("PYC2|"):
			var cod := txt.substr(5, 4)
			if cod.length() == 4 and cod != codigo:
				var nueva := not salas_lan.has(cod)
				salas_lan[cod] = 0.0
				if nueva:
					sala_lan.emit(cod)
	for cod in salas_lan.keys():
		salas_lan[cod] = float(salas_lan[cod]) + dt
		if float(salas_lan[cod]) > 4.0:
			salas_lan.erase(cod)


var _limpia_t := 0.0
func _process(dt: float) -> void:
	_lan(dt)
	if not activo:
		return
	if es_host:
		_limpia_t -= dt
		if _limpia_t <= 0.0:
			_limpia_t = 2.0
			_limpiar_pendientes()
	ws.poll()
	var st := ws.get_ready_state()
	if st == WebSocketPeer.STATE_OPEN:
		_ws_abierto = true
		while ws.get_available_packet_count() > 0:
			var txt := ws.get_packet().get_string_from_utf8()
			var d = JSON.parse_string(txt)
			if d is Dictionary:
				_senal(d)
		_latido -= dt
		if _latido <= 0.0:
			_latido = 5.0
			_enviar_ws({"type": "HEARTBEAT"})
		if not es_host and _join_t > 0.0:
			_join_t -= dt
			if _join_t <= 0.0 and not conexiones.has(1):
				estado.emit("La sala %s no contesta o está llena" % codigo)
	elif st == WebSocketPeer.STATE_CLOSED and _ws_abierto:
		_ws_abierto = false
		_vuelve_t = 3.0
		if ids_conectados().is_empty() and not es_host:
			estado.emit("Se cortó la conexión con el servidor de salas")


	# el anfitrión sigue atendiendo en el servidor de salas toda la partida: se puede entrar con la carrera empezada
	if es_host and _sala_puesta and st == WebSocketPeer.STATE_CLOSED:
		_vuelve_t -= dt
		if _vuelve_t <= 0.0:
			_vuelve_t = 8.0
			_abrir_ws()


func _enviar_ws(d: Dictionary) -> void:
	if ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		ws.send_text(JSON.stringify(d))


## El servidor de PeerJS solo admite lo que manda su propia librería: ofertas, respuestas y candidatos de WebRTC de verdad.
## Cualquier otra cosa corta la conexión (código 1008). Quien entra hace la oferta y dice quién es en «metadata».
static func oferta(sdp: String, cid: String, meta: Dictionary) -> Dictionary:
	return {"sdp": {"type": "offer", "sdp": sdp}, "type": "data", "connectionId": cid, "label": cid, "reliable": true, "serialization": "json", "metadata": meta}


static func respuesta(sdp: String, cid: String) -> Dictionary:
	return {"sdp": {"type": "answer", "sdp": sdp}, "type": "data", "connectionId": cid}


static func candidato(m: String, i: int, n: String, cid: String) -> Dictionary:
	return {"candidate": {"candidate": n, "sdpMid": m, "sdpMLineIndex": i}, "type": "data", "connectionId": cid}


static func nuevo_cid() -> String:
	return "dc_" + Crypto.new().generate_random_bytes(8).hex_encode()


func _senal(d: Dictionary) -> void:
	var tipo: String = d.get("type", "")
	if OS.get_environment("PYC_ONLINE") != "":   # TODO-TESTEO
		print("[red %s] <- %s %s" % ["host" if es_host else "cli", tipo, str(d.get("payload", {})).left(80)])
	var src: String = str(d.get("src", ""))
	var pl = d.get("payload", {})
	match tipo:
		"OPEN":
			if es_host:
				if not _sala_puesta:
					estado.emit("Sala abierta: %s" % codigo)
				_sala_puesta = true
			else:
				_nueva_conexion(1, PREFIJO + codigo, nuevo_cid()).create_offer()
				_join_t = 12.0
				estado.emit("Llamando a la sala %s…" % codigo)
		"ID-TAKEN":
			if es_host and _sala_puesta:
				ws.close()          # aún no nos ha soltado: se reintenta en unos segundos
			elif es_host:
				crear_sala()
			else:
				unirse(codigo)
		"ERROR":
			estado.emit("Error del servidor de salas: %s" % str(pl.get("msg", "")) if pl is Dictionary else "Error del servidor de salas")
		"EXPIRE":
			if not es_host:
				estado.emit("No existe la sala %s" % codigo)
		"OFFER":
			if es_host and pl is Dictionary and pl.get("sdp") is Dictionary and pl.get("metadata") is Dictionary:
				_quiere_entrar(src, pl)
		"ANSWER":
			if not es_host and pl is Dictionary and pl.get("sdp") is Dictionary and conexiones.has(1) and conexiones[1]["cid"] == str(pl.get("connectionId", "")):
				conexiones[1]["rtc"].set_remote_description("answer", str(pl["sdp"].get("sdp", "")))
		"CANDIDATE":
			if not pl is Dictionary or not pl.get("candidate") is Dictionary:
				return
			for id in conexiones:
				if conexiones[id]["cid"] == str(pl.get("connectionId", "")) and conexiones[id]["pj"] == src:
					var c: Dictionary = pl["candidate"]
					conexiones[id]["rtc"].add_ice_candidate(str(c.get("sdpMid", "0")), int(c.get("sdpMLineIndex", 0)), str(c.get("candidate", "")))
					return


## Anfitrión: alguien llama a la sala
func _quiere_entrar(src: String, pl: Dictionary) -> void:
	var md: Dictionary = pl["metadata"]
	var id := int(md.get("id", 0))
	if id < 2 or conexiones.has(id):
		return
	# el mismo móvil otra vez (reintento, entrada por la wifi, volvió a abrir el juego): fuera su entrada vieja
	var dsp := str(md.get("disp", ""))
	if dsp != "":
		for viejo in conexiones.keys():
			if str(conexiones[viejo].get("disp", "")) == dsp:
				_quitar(viejo)
	_limpiar_pendientes()
	if conexiones.size() >= MAX_JUGADORES - 1:
		return          # llena: a él le sale «no contesta o está llena»
	var rtc := _nueva_conexion(id, src, str(pl.get("connectionId", "")))
	conexiones[id]["disp"] = dsp
	rtc.set_remote_description("offer", str(pl["sdp"].get("sdp", "")))


func _nueva_conexion(id: int, pj: String, cid: String) -> WebRTCPeerConnection:
	var rtc := WebRTCPeerConnection.new()
	rtc.initialize(ICE)
	rtc.session_description_created.connect(func(t: String, sdp: String):
		rtc.set_local_description(t, sdp)
		_enviar_ws({"type": t.to_upper(), "dst": pj, "payload": oferta(sdp, cid, {"id": mi_id, "disp": disp}) if t == "offer" else respuesta(sdp, cid)}))
	rtc.ice_candidate_created.connect(func(m: String, i: int, n: String):
		_enviar_ws({"type": "CANDIDATE", "dst": pj, "payload": candidato(m, i, n, cid)}))
	mp.add_peer(rtc, id)
	conexiones[id] = {"rtc": rtc, "pj": pj, "cid": cid, "t": Time.get_ticks_msec()}
	return rtc


## Quita una conexión (y avisa al juego para que lo saque de la sala)
func _quitar(id: int) -> void:
	if not conexiones.has(id):
		return
	(conexiones[id]["rtc"] as WebRTCPeerConnection).close()
	conexiones.erase(id)
	if mp and mp.has_peer(id):
		mp.remove_peer(id)
	desconectado.emit(id)


## Anfitrión: borra los intentos de entrada que no han llegado a conectar
func _limpiar_pendientes() -> void:
	var ahora := Time.get_ticks_msec()
	for id in conexiones.keys():
		var rtc: WebRTCPeerConnection = conexiones[id]["rtc"]
		if rtc.get_connection_state() != WebRTCPeerConnection.STATE_CONNECTED and ahora - int(conexiones[id].get("t", ahora)) > ESPERA_CONEXION:
			_quitar(id)


# ------------------------------------------------------------------ mensajes de juego

const TROZO := 48000            # bytes por paquete: muy por debajo del límite de WebRTC (~256 KB)
var _sig_envio := 0
var _trozos := {}               # "remitente:id" → {"n": total, "tam": tamaño sin comprimir, "partes": {i: bytes}}


## Manda un mensaje de juego. Va comprimido y, si es grande (la lista de 100 rivales), troceado.
func enviar(d: Dictionary, a := 0) -> void:
	if not activo:
		return
	if a == mi_id:
		mensaje.emit(mi_id, d)
		return
	var crudo := var_to_bytes(d)
	var z := crudo.compress(FileAccess.COMPRESSION_DEFLATE)
	if z.size() <= TROZO:
		if a == 0:
			_msgz.rpc(z, crudo.size())
		else:
			_msgz.rpc_id(a, z, crudo.size())
		return
	_sig_envio += 1
	var n := ceili(float(z.size()) / TROZO)
	for i in n:
		var parte := z.slice(i * TROZO, mini((i + 1) * TROZO, z.size()))
		if a == 0:
			_trozo.rpc(_sig_envio, i, n, crudo.size(), parte)
		else:
			_trozo.rpc_id(a, _sig_envio, i, n, crudo.size(), parte)


func _abrir(z: PackedByteArray, tam: int, de: int) -> void:
	var crudo := z.decompress(tam, FileAccess.COMPRESSION_DEFLATE)
	var d = bytes_to_var(crudo)
	if typeof(d) == TYPE_DICTIONARY:
		mensaje.emit(de, d)
	else:
		push_warning("Mensaje de red roto de %d" % de)


@rpc("any_peer", "call_remote", "reliable")
func _msgz(z: PackedByteArray, tam: int) -> void:
	_abrir(z, tam, multiplayer.get_remote_sender_id())


@rpc("any_peer", "call_remote", "reliable")
func _trozo(id: int, i: int, n: int, tam: int, parte: PackedByteArray) -> void:
	var de := multiplayer.get_remote_sender_id()
	var k := "%d:%d" % [de, id]
	if not _trozos.has(k):
		_trozos[k] = {"n": n, "tam": tam, "partes": {}}
	var e: Dictionary = _trozos[k]
	e["partes"][i] = parte
	if (e["partes"] as Dictionary).size() < n:
		return
	var z := PackedByteArray()
	for j in n:
		z.append_array(e["partes"][j])
	_trozos.erase(k)
	_abrir(z, tam, de)


func enviar_snapshot(b: PackedByteArray) -> void:
	if activo and es_host:
		_snap.rpc(b)


func enviar_coche(b: PackedByteArray) -> void:
	if activo and not es_host:
		_coche.rpc_id(1, b)


@rpc("authority", "call_remote", "unreliable_ordered")
func _snap(b: PackedByteArray) -> void:
	snapshot.emit(b)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _coche(b: PackedByteArray) -> void:
	coche_remoto.emit(multiplayer.get_remote_sender_id(), b)
