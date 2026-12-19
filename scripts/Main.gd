extends Node
## Flujo del juego: menú → garaje → carrera de 60 s → resultados → garaje...
## Modo local: pantalla partida 1-4 jugadores (SubViewports que comparten el mundo).
## Modo online: un jugador por aparato; el anfitrión mueve la IA y el reloj.

enum Estado {MENU, LOBBY, CARGANDO, GARAJE, CARRERA, RESULTADOS}

const VERSION := 2
## Se mira primero CarDakar; si no existe o no tiene releases, la release "polvo" de cartografo
const URLS_RELEASE := ["https://api.github.com/repos/Cimentacion/CarDakar/releases/latest",
	"https://api.github.com/repos/Cimentacion/cartografo/releases/tags/polvo"]

var estado := Estado.MENU
var modo := "local"            # local, host, cliente
var carrera: Carrera
var vistas: Array = []
var capa_vistas: CanvasLayer
var raiz_vistas: Control
var ui: CanvasLayer
var tactil
var audio
var menu: Control
var l_unidos: Label
var l_menu_info: Label
var resultados: Control
var l_res: Label
var l_res_jug: Label
var l_mercado: Label
var cargando: Label
var extra: Panel
var l_extra: Label
var unidos: Array = []
var _demo_t := 0.0
var _res_t := 0.0
var _seguir_demo: CocheSim
var _ultimo_tam := Vector2.ZERO

# online
var panel_online: Panel
var campo_codigo: LineEdit
var l_online: Label
var lobby: Panel
var l_lobby: Label
var b_empezar: Button
var orden: Array = []          # ids de red por orden de jugador (anfitrión = 1)
var info_red := {}             # id -> {"mejoras", "garrafas", "listo"}
var mi_indice := 0
var num_carrera := 1
var mercado_vista: Array = []
var _red_t := 0.0
var _listo_previo := false
var _esperando := false

# actualizaciones
var b_actualizar: Button
var _url_descarga := ""

# TODO-TESTEO: PYC_PRUEBA="jugadores:clima[:puntos]" arranca una carrera local con bots;
# PYC_ONLINE="host" o "cliente:CODIGO" prueba el online con un bot; PYC_CAPTURA=carpeta guarda capturas
var _prueba := ""
var _prueba_online := ""
var _captura := ""
var _captura_t := 0.0
var _captura_n := 0


func _ready() -> void:
	randomize()
	capa_vistas = CanvasLayer.new()
	capa_vistas.layer = -1
	add_child(capa_vistas)
	raiz_vistas = Control.new()
	raiz_vistas.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz_vistas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa_vistas.add_child(raiz_vistas)
	ui = CanvasLayer.new()
	ui.layer = 10
	add_child(ui)
	tactil = preload("res://scripts/Tactil.gd").new()
	add_child(tactil)
	audio = preload("res://scripts/Audio.gd").new()
	add_child(audio)
	_crear_ui()
	Red.estado.connect(func(t): l_online.text = t; _texto_lobby())
	Red.conectado.connect(_on_red_conectado)
	Red.desconectado.connect(_on_red_desconectado)
	Red.mensaje.connect(_on_red_mensaje)
	Red.snapshot.connect(func(b):
		if modo == "cliente" and carrera and (estado == Estado.CARRERA or estado == Estado.RESULTADOS):
			carrera.aplicar_snapshot(b))
	Red.coche_remoto.connect(func(id, b):
		if modo == "host" and carrera and estado == Estado.CARRERA:
			carrera.aplicar_coche(orden.find(id), b))
	_prueba = OS.get_environment("PYC_PRUEBA")
	_prueba_online = OS.get_environment("PYC_ONLINE")
	_captura = OS.get_environment("PYC_CAPTURA")
	if _prueba != "":
		var partes := _prueba.split(":")
		Datos.jugadores.clear()
		for i in int(partes[0]):
			Datos.jugadores.append({"ranura": i, "dispositivo": "bot"})
		if partes.size() > 2:
			for r in Datos.ranuras:
				r["mejoras"] = Datos.mejoras_ia(int(partes[2]), RandomNumberGenerator.new())
		_preparar_local(int(partes[1]) if partes.size() > 1 else -1)
	else:
		_ir_menu()
		if _prueba_online == "host":
			_online_crear()
		elif _prueba_online.begins_with("cliente:"):
			_online_unirse(_prueba_online.substr(8))
		_comprobar_actualizacion()


# ------------------------------------------------------------------ UI fija

func _crear_ui() -> void:
	menu = Control.new()
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(menu)
	var tit := _label_ui(menu, 84, Color(1, 0.78, 0.35), 12)
	tit.text = "POLVO Y CHATARRA"
	tit.set_anchors_preset(Control.PRESET_CENTER_TOP)
	tit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tit.position = Vector2(-500, 30)
	tit.size = Vector2(1000, 100)
	var sub := _label_ui(menu, 24, Color(1, 0.95, 0.85))
	sub.text = "Rally cutre del desierto · 100 coches · 60 segundos · v%d" % VERSION
	sub.set_anchors_preset(Control.PRESET_CENTER_TOP)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.position = Vector2(-500, 128)
	sub.size = Vector2(1000, 40)
	l_unidos = _label_ui(menu, 28, Color.WHITE, 8)
	l_unidos.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	l_unidos.position = Vector2(60, -110)
	l_unidos.size = Vector2(620, 200)
	l_menu_info = _label_ui(menu, 17, Color(0.95, 0.9, 0.8))
	l_menu_info.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	l_menu_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l_menu_info.position = Vector2(-620, -118)
	l_menu_info.size = Vector2(1240, 110)
	var nueva := Button.new()
	nueva.text = "  Nueva partida (borra el progreso)  "
	nueva.add_theme_font_size_override("font_size", 16)
	nueva.set_anchors_preset(Control.PRESET_TOP_LEFT)
	nueva.position = Vector2(16, 16)
	nueva.size = Vector2(330, 40)
	nueva.pressed.connect(func():
		Datos.nueva_partida()
		_texto_menu())
	menu.add_child(nueva)
	b_actualizar = Button.new()
	b_actualizar.visible = false
	b_actualizar.add_theme_font_size_override("font_size", 20)
	b_actualizar.add_theme_color_override("font_color", Color(0.5, 1, 0.5))
	b_actualizar.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	b_actualizar.position = Vector2(-470, 16)
	b_actualizar.size = Vector2(450, 46)
	b_actualizar.pressed.connect(func(): OS.shell_open(_url_descarga))
	menu.add_child(b_actualizar)

	# panel online del menú
	panel_online = Panel.new()
	panel_online.add_theme_stylebox_override("panel", _caja(Color(0.08, 0.06, 0.05, 0.8)))
	panel_online.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	panel_online.position = Vector2(-500, -130)
	panel_online.size = Vector2(450, 250)
	menu.add_child(panel_online)
	var t_on := _label_ui(panel_online, 26, Color(1, 0.8, 0.4))
	t_on.text = "ONLINE (un jugador por móvil)"
	t_on.position = Vector2(18, 10)
	var b_crear := Button.new()
	b_crear.text = "CREAR SALA"
	b_crear.add_theme_font_size_override("font_size", 24)
	b_crear.position = Vector2(18, 54)
	b_crear.size = Vector2(414, 52)
	b_crear.pressed.connect(_online_crear)
	panel_online.add_child(b_crear)
	campo_codigo = LineEdit.new()
	campo_codigo.placeholder_text = "CÓDIGO"
	campo_codigo.max_length = 4
	campo_codigo.add_theme_font_size_override("font_size", 26)
	campo_codigo.position = Vector2(18, 118)
	campo_codigo.size = Vector2(160, 52)
	campo_codigo.text_submitted.connect(func(_t): _online_unirse(campo_codigo.text))
	panel_online.add_child(campo_codigo)
	var b_unir := Button.new()
	b_unir.text = "UNIRSE"
	b_unir.add_theme_font_size_override("font_size", 24)
	b_unir.position = Vector2(190, 118)
	b_unir.size = Vector2(242, 52)
	b_unir.pressed.connect(func(): _online_unirse(campo_codigo.text))
	panel_online.add_child(b_unir)
	l_online = _label_ui(panel_online, 17, Color(0.85, 0.9, 1.0))
	l_online.position = Vector2(18, 182)
	l_online.size = Vector2(414, 60)
	l_online.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if not Red.disponible():
		l_online.text = "Online no disponible en esta plataforma"

	# sala de espera
	lobby = Panel.new()
	lobby.add_theme_stylebox_override("panel", _caja(Color(0.07, 0.05, 0.04, 0.9)))
	lobby.set_anchors_preset(Control.PRESET_FULL_RECT)
	lobby.visible = false
	ui.add_child(lobby)
	l_lobby = _label_ui(lobby, 30, Color.WHITE, 6)
	l_lobby.set_anchors_preset(Control.PRESET_CENTER)
	l_lobby.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l_lobby.position = Vector2(-560, -260)
	l_lobby.size = Vector2(1120, 400)
	b_empezar = Button.new()
	b_empezar.text = "¡EMPEZAR!"
	b_empezar.add_theme_font_size_override("font_size", 30)
	b_empezar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	b_empezar.position = Vector2(-160, -170)
	b_empezar.size = Vector2(320, 64)
	b_empezar.pressed.connect(_host_empezar)
	lobby.add_child(b_empezar)
	var b_salir := Button.new()
	b_salir.text = "Salir"
	b_salir.add_theme_font_size_override("font_size", 22)
	b_salir.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	b_salir.position = Vector2(20, -70)
	b_salir.size = Vector2(160, 50)
	b_salir.pressed.connect(func():
		Red.cerrar()
		_ir_menu())
	lobby.add_child(b_salir)

	resultados = Panel.new()
	resultados.add_theme_stylebox_override("panel", _caja(Color(0.07, 0.05, 0.04, 0.88)))
	resultados.set_anchors_preset(Control.PRESET_FULL_RECT)
	resultados.mouse_filter = Control.MOUSE_FILTER_IGNORE
	resultados.visible = false
	ui.add_child(resultados)
	l_res = _label_ui(resultados, 21, Color.WHITE, 4)
	l_res.position = Vector2(50, 30)
	l_res_jug = _label_ui(resultados, 28, Color(1, 0.85, 0.4), 6)
	l_res_jug.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	l_res_jug.position = Vector2(-560, 50)
	l_res_jug.size = Vector2(530, 500)
	l_mercado = _label_ui(resultados, 17, Color(0.75, 0.9, 1.0), 4)
	l_mercado.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	l_mercado.position = Vector2(50, -230)
	l_mercado.size = Vector2(900, 220)

	cargando = _label_ui(ui, 40, Color(1, 0.85, 0.5), 8)
	cargando.text = "Generando desierto…"
	cargando.set_anchors_preset(Control.PRESET_CENTER)
	cargando.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cargando.position = Vector2(-500, -30)
	cargando.size = Vector2(1000, 60)
	cargando.visible = false


func _label_ui(padre: Node, tam: int, col: Color, borde := 4) -> Label:
	var l := Label.new()
	l.label_settings = Hud.ajustes(tam, col, borde)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	padre.add_child(l)
	return l


func _caja(c: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(8)
	return sb


func _texto_menu() -> void:
	var t := "PANTALLA PARTIDA\n"
	for i in 4:
		if i < unidos.size():
			t += "J%d · %s   ✔\n" % [i + 1, Entrada.NOMBRES[unidos[i]]]
		else:
			t += "J%d · pulsa ACEPTAR para unirte\n" % (i + 1)
	l_unidos.text = t
	var info := "Progreso guardado: carrera %d   ·   Unirse/empezar: Espacio (WASD) · Enter (flechas) · A del mando · tocar la pantalla\n" % (Datos.carrera_num + 1)
	info += "Quien ya está unido vuelve a pulsar ACEPTAR para empezar\n"
	info += "Motor on/off: F · Ctrl · Y (mando)   ·   Repostar con garrafa (mantén): R · Shift · LB (mando)"
	l_menu_info.text = info


# ------------------------------------------------------------------ actualizaciones

func _comprobar_actualizacion(n := 0) -> void:
	if _prueba_online != "" or n >= URLS_RELEASE.size():
		return
	var h := HTTPRequest.new()
	add_child(h)
	h.request_completed.connect(func(res: int, cod: int, _cab, cuerpo: PackedByteArray):
		h.queue_free()
		if res != HTTPRequest.RESULT_SUCCESS or cod != 200:
			_comprobar_actualizacion(n + 1)
			return
		var d = JSON.parse_string(cuerpo.get_string_from_utf8())
		if not d is Dictionary:
			return
		var re := RegEx.new()
		re.compile("v(\\d+)")
		var m := re.search(str(d.get("name", "")) + " " + str(d.get("body", "")))
		if m == null or int(m.get_string(1)) <= VERSION:
			return
		var android := OS.has_feature("android")
		for a in d.get("assets", []):
			var nom := str(a.get("name", "")).to_lower()
			if (android and nom.ends_with(".apk")) or (not android and nom.ends_with(".zip") and nom.contains("windows")):
				_url_descarga = str(a.get("browser_download_url", ""))
		if _url_descarga == "":
			_url_descarga = str(d.get("html_url", ""))
		b_actualizar.text = "¡Versión v%s disponible! Descargar" % m.get_string(1)
		b_actualizar.visible = true)
	h.request(URLS_RELEASE[n], ["Accept: application/vnd.github+json"])


# ------------------------------------------------------------------ estados comunes

func _ir_menu() -> void:
	estado = Estado.MENU
	modo = "local"
	unidos.clear()
	Datos.jugadores.clear()
	resultados.visible = false
	cargando.visible = false
	lobby.visible = false
	menu.visible = true
	tactil.modo = "unirse"
	_texto_menu()
	_nueva_carrera(randi(), Clima.Tipo.DESPEJADO, [], true)
	_seguir_demo = carrera.ia[randi() % carrera.ia.size()]
	_crear_vistas([], 1)


func _nueva_carrera(semilla: int, tipo: int, jugadores: Array, demo: bool, rivales: Array = []) -> void:
	if carrera:
		carrera.queue_free()
		carrera = null
	_limpiar_vistas()
	carrera = Carrera.new()
	add_child(carrera)
	var rol := "local" if demo else modo
	carrera.preparar(semilla, tipo, jugadores, demo, rol, rivales, mi_indice if modo != "local" else 0)
	carrera.terminada.connect(_on_terminada)
	if modo == "host":
		carrera.clima.rayo.connect(func(p): Red.enviar({"t": "rayo", "p": p}))
	audio.carrera = carrera


func _elegir_clima(n: int) -> int:
	if n == 0:
		return Clima.Tipo.DESPEJADO
	var r := randf()
	if r < 0.4:
		return Clima.Tipo.DESPEJADO
	if r < 0.65:
		return Clima.Tipo.VENDAVAL
	if r < 0.85:
		return Clima.Tipo.ARENA
	return Clima.Tipo.TORMENTA


func _iniciar_carrera() -> void:
	estado = Estado.CARRERA
	_esperando = false
	cargando.visible = false
	for v in vistas:
		if v["garaje"]:
			v["garaje"].visible = false
		v["hud"].mostrar_carrera(true)
	carrera.empezar()
	var hay_tactil := unidos.has("tactil") or modo != "local"
	tactil.modo = "carrera" if hay_tactil and DisplayServer.is_touchscreen_available() else "oculto"


func _entrar_garaje() -> void:
	estado = Estado.GARAJE
	_listo_previo = false
	for v in vistas:
		if v["garaje"]:
			v["garaje"].visible = true
			v["garaje"].listo = false
		v["hud"].mostrar_carrera(false)
	var hay_tactil := unidos.has("tactil") or (modo != "local" and DisplayServer.is_touchscreen_available())
	tactil.modo = "menu" if hay_tactil else "oculto"


# ------------------------------------------------------------------ modo local

func _empezar_partida() -> void:
	Datos.jugadores.clear()
	for i in unidos.size():
		Datos.jugadores.append({"ranura": i, "dispositivo": unidos[i]})
	_preparar_local(-1)


func _jugadores_locales() -> Array:
	var lista: Array = []
	for i in Datos.jugadores.size():
		var j: Dictionary = Datos.jugadores[i]
		var r: Dictionary = Datos.ranuras[j["ranura"]]
		lista.append({"mejoras": r["mejoras"], "garrafas": r["garrafas"], "color": Datos.COLORES[j["ranura"]],
			"nombre": "J%d" % (i + 1), "dispositivo": j["dispositivo"], "remoto": false, "fuente": r})
	return lista


func _preparar_local(tipo_forzado: int) -> void:
	modo = "local"
	estado = Estado.CARGANDO
	menu.visible = false
	resultados.visible = false
	cargando.text = "Generando desierto…"
	cargando.visible = true
	tactil.modo = "oculto"
	await get_tree().process_frame
	await get_tree().process_frame
	var tipo := tipo_forzado if tipo_forzado >= 0 else _elegir_clima(Datos.carrera_num)
	_nueva_carrera(randi(), tipo, _jugadores_locales(), false)
	var idx: Array = []
	for i in Datos.jugadores.size():
		idx.append(i)
	num_carrera = Datos.carrera_num + 1
	mercado_vista = Datos.mercado
	_crear_vistas(idx, idx.size())
	cargando.visible = false
	if _prueba != "" and OS.get_environment("PYC_GARAJE") == "":   # TODO-TESTEO
		_iniciar_carrera()
		return
	_entrar_garaje()


func _on_terminada() -> void:
	await get_tree().create_timer(2.0).timeout
	if estado != Estado.CARRERA or carrera == null:
		return
	if _prueba != "" or _prueba_online != "":   # TODO-TESTEO
		print("FIN modo=%s lider=%s %.0fm J1=%dº" % [modo, carrera.clasificacion[0].nombre, carrera.clasificacion[0].progreso, carrera.jugadores_coches[0].puesto])
	var txt := _tabla_resultados(num_carrera)
	var puestos: Array = []
	for c: CocheSim in carrera.jugadores_coches:
		puestos.append(c.puesto)
	# los rivales cobran y se van de compras (el anfitrión o el juego local)
	var p_riv := {}
	for c: CocheSim in carrera.coches:
		if c.rival >= 0:
			p_riv[c.rival] = c.puesto
	Datos.liquidar_rivales(p_riv)
	Datos.carrera_num += 1
	if modo == "local":
		for i in carrera.jugadores_coches.size():
			var r: Dictionary = Datos.ranuras[Datos.jugadores[i]["ranura"]]
			r["dinero"] = int(r["dinero"]) + Datos.premio(puestos[i])
	else:
		Datos.ranuras[0]["dinero"] = int(Datos.ranuras[0]["dinero"]) + Datos.premio(puestos[mi_indice])
		Red.enviar({"t": "fin", "puestos": puestos, "texto": txt, "mercado": Datos.mercado, "num": num_carrera})
	Datos.guardar()
	_mostrar_resultados(txt, puestos, Datos.mercado)


func _tabla_resultados(n: int) -> String:
	var txt := "RESULTADOS · Carrera %d · %s\n\n" % [n, carrera.clima.nombre()]
	for i in mini(12, carrera.clasificacion.size()):
		var c: CocheSim = carrera.clasificacion[i]
		txt += "%3dº  %-28s %5d m   %3d km/h máx%s\n" % [i + 1, c.nombre, int(c.progreso), int(round(c.st["top_kmh"])),
			"   ◀ " + c.nombre if c.es_jugador else ""]
	return txt


func _mostrar_resultados(txt: String, puestos: Array, mercado: Array) -> void:
	estado = Estado.RESULTADOS
	_res_t = 0.0
	l_res.text = txt
	var tj := ""
	for i in puestos.size():
		var p: int = puestos[i]
		var mio := modo == "local" or i == mi_indice
		var c: CocheSim = carrera.jugadores_coches[i]
		tj += "J%d  ·  %dº  ·  %d m%s\n" % [i + 1, p, int(c.progreso), "   (tú)" if mio and modo != "local" else ""]
		if mio:
			var ranura: int = Datos.jugadores[i]["ranura"] if modo == "local" else 0
			tj += "   +%d €   (total %d €)\n" % [Datos.premio(p), int(Datos.ranuras[ranura]["dinero"])]
		if c.vueltas_dadas > 0:
			tj += "   volcó %d %s\n" % [c.vueltas_dadas, "vez" if c.vueltas_dadas == 1 else "veces"]
	if modo == "cliente":
		tj += "\nEsperando a que el anfitrión siga…"
	else:
		tj += "\nPulsa ACEPTAR para ir al garaje"
	l_res_jug.text = tj
	mercado_vista = mercado
	var tm := "MERCADO DE RIVALES (lo que se han comprado)\n"
	if mercado.is_empty():
		tm += "Nadie ha comprado nada: están todos tiesos."
	for i in mini(8, mercado.size()):
		tm += str(mercado[i]) + "\n"
	if mercado.size() > 8:
		tm += "…y %d compras más" % (mercado.size() - 8)
	l_mercado.text = tm
	resultados.visible = true
	tactil.modo = "unirse" if (unidos.has("tactil") or modo != "local") else "oculto"


# ------------------------------------------------------------------ modo online

func _online_crear() -> void:
	if not Red.disponible():
		return
	modo = "host"
	mi_indice = 0
	orden = [1]
	info_red = {1: {"listo": false}}
	Red.crear_sala()
	_abrir_lobby()


func _online_unirse(cod: String) -> void:
	if not Red.disponible() or cod.strip_edges().length() < 4:
		l_online.text = "Escribe el código de 4 letras"
		return
	modo = "cliente"
	orden = []
	Red.unirse(cod)
	_abrir_lobby()


func _abrir_lobby() -> void:
	estado = Estado.LOBBY
	menu.visible = false
	lobby.visible = true
	tactil.modo = "oculto"
	_texto_lobby()


func _texto_lobby() -> void:
	if not lobby or not lobby.visible:
		return
	var t := ""
	if modo == "host":
		t += "SALA  %s\n" % Red.codigo
		t += "Pasa este código a los demás para que se unan\n\n"
	else:
		t += "SALA  %s\n\n" % Red.codigo
	for i in 4:
		if i < orden.size():
			t += "J%d  %s\n" % [i + 1, "(tú)" if orden[i] == Red.mi_id else ("anfitrión" if orden[i] == 1 else "conectado")]
		else:
			t += "J%d  · libre ·\n" % (i + 1)
	t += "\n" + l_online.text
	l_lobby.text = t
	b_empezar.visible = modo == "host"
	b_empezar.disabled = orden.size() < 2 and _prueba_online == ""


func _mis_datos() -> Dictionary:
	return {"mejoras": Datos.ranuras[0]["mejoras"], "garrafas": Datos.ranuras[0]["garrafas"]}


func _on_red_conectado(id: int) -> void:
	if modo == "host":
		if estado != Estado.LOBBY or orden.size() >= 4:
			Red.enviar({"t": "ocupada"}, id)
			return
		orden.append(id)
		info_red[id] = {"listo": false}
		Red.enviar({"t": "lobby", "orden": orden})
		_texto_lobby()
	elif modo == "cliente" and id == 1:
		Red.enviar(_mis_datos().merged({"t": "hola"}), 1)
		l_online.text = "¡Conectado! Esperando a que el anfitrión empiece"
		_texto_lobby()


func _on_red_desconectado(id: int) -> void:
	if modo == "host":
		if estado == Estado.LOBBY:
			orden.erase(id)
			info_red.erase(id)
			Red.enviar({"t": "lobby", "orden": orden})
			_texto_lobby()
		else:
			info_red[id] = {"listo": true, "fuera": true}   # su coche se queda parado
			_comprobar_listos()
	elif modo == "cliente" and id == 1:
		Red.cerrar()
		_ir_menu()
		l_online.text = "Se cortó la conexión con el anfitrión"


func _on_red_mensaje(de: int, d: Dictionary) -> void:
	var t: String = d.get("t", "")
	match t:
		"hola":
			if modo == "host" and info_red.has(de):
				info_red[de]["mejoras"] = d["mejoras"]
				info_red[de]["garrafas"] = d["garrafas"]
		"lobby":
			orden = d["orden"]
			mi_indice = orden.find(Red.mi_id)
			_texto_lobby()
		"ocupada":
			Red.cerrar()
			_ir_menu()
			l_online.text = "Esa sala ya está jugando o está llena"
		"preparar":
			if modo == "cliente":
				_on_preparar(d)
		"listo":
			if modo == "host" and info_red.has(de):
				info_red[de]["listo"] = bool(d["v"])
				info_red[de]["mejoras"] = d["mejoras"]
				info_red[de]["garrafas"] = d["garrafas"]
				var i := orden.find(de)
				if carrera and i >= 0:
					carrera.actualizar_jugador(i, d["mejoras"], d["garrafas"])
				_comprobar_listos()
		"empezar":
			if modo == "cliente":
				_on_empezar(d)
		"rayo":
			if modo == "cliente" and carrera:
				carrera.clima.rayo_en(d["p"], [carrera.jugadores_coches[mi_indice]])
		"fin":
			if modo == "cliente" and carrera:
				carrera.terminar_remoto()
				var puestos: Array = d["puestos"]
				for i in puestos.size():
					carrera.jugadores_coches[i].puesto = puestos[i]
				Datos.ranuras[0]["dinero"] = int(Datos.ranuras[0]["dinero"]) + Datos.premio(puestos[mi_indice])
				Datos.guardar()
				_mostrar_resultados(d["texto"], puestos, d["mercado"])


## Anfitrión: prepara la siguiente carrera y la manda a todos
func _host_empezar() -> void:
	if modo != "host":
		return
	info_red[1] = {"listo": false, "mejoras": Datos.ranuras[0]["mejoras"], "garrafas": Datos.ranuras[0]["garrafas"]}
	var coches: Array = []
	for id in orden:
		var inf: Dictionary = info_red.get(id, {})
		coches.append({"mejoras": inf.get("mejoras", Datos.mejoras_vacias()), "garrafas": inf.get("garrafas", [])})
	var d := {"t": "preparar", "semilla": randi(), "tipo": _elegir_clima(Datos.carrera_num), "orden": orden,
		"coches": coches, "rivales": Datos.rivales, "num": Datos.carrera_num + 1, "mercado": Datos.mercado}
	Red.enviar(d)
	_on_preparar(d)


func _on_preparar(d: Dictionary) -> void:
	estado = Estado.CARGANDO
	lobby.visible = false
	menu.visible = false
	resultados.visible = false
	cargando.text = "Generando desierto…"
	cargando.visible = true
	tactil.modo = "oculto"
	orden = d["orden"]
	mi_indice = orden.find(Red.mi_id)
	num_carrera = int(d["num"])
	mercado_vista = d["mercado"]
	await get_tree().process_frame
	await get_tree().process_frame
	var jugadores: Array = []
	for i in orden.size():
		var propio: bool = i == mi_indice
		var co: Dictionary = d["coches"][i]
		jugadores.append({
			"mejoras": Datos.ranuras[0]["mejoras"] if propio else co["mejoras"],
			"garrafas": Datos.ranuras[0]["garrafas"] if propio else co["garrafas"],
			"color": Datos.COLORES[i], "nombre": "J%d" % (i + 1),
			"dispositivo": ("bot" if _prueba_online != "" else "todos") if propio else "",
			"remoto": not propio, "fuente": Datos.ranuras[0] if propio else {}})
	for id in orden:
		if info_red.has(id):
			info_red[id]["listo"] = info_red[id].get("fuera", false)
	_nueva_carrera(int(d["semilla"]), int(d["tipo"]), jugadores, false, d["rivales"] if modo == "cliente" else [])
	_crear_vistas([mi_indice], 1)
	cargando.visible = false
	_entrar_garaje()


func _enviar_listo(v: bool) -> void:
	var dat := _mis_datos()
	if modo == "host":
		info_red[1] = {"listo": v, "mejoras": dat["mejoras"], "garrafas": dat["garrafas"]}
		_comprobar_listos()
	else:
		Red.enviar(dat.merged({"t": "listo", "v": v}), 1)


func _comprobar_listos() -> void:
	if modo != "host" or estado != Estado.GARAJE:
		return
	for id in orden:
		if not info_red.get(id, {}).get("listo", false):
			return
	var coches: Array = []
	for id in orden:
		var inf: Dictionary = info_red[id]
		coches.append({"mejoras": inf.get("mejoras", Datos.mejoras_vacias()), "garrafas": inf.get("garrafas", [])})
	var d := {"t": "empezar", "coches": coches}
	Red.enviar(d)
	_on_empezar(d)


func _on_empezar(d: Dictionary) -> void:
	if carrera == null:
		return
	for i in orden.size():
		if i != mi_indice:
			carrera.actualizar_jugador(i, d["coches"][i]["mejoras"], d["coches"][i]["garrafas"])
	_iniciar_carrera()


# ------------------------------------------------------------------ vistas

func _limpiar_vistas() -> void:
	for v in vistas:
		v["cont"].queue_free()
		for p in v["parts"]:
			if is_instance_valid(p):
				p.queue_free()
	vistas.clear()
	if extra:
		extra.queue_free()
		extra = null


## indices = jugadores a los que sigue cada vista; si está vacío, n vistas de demostración
func _crear_vistas(indices: Array, n: int) -> void:
	_limpiar_vistas()
	var mundo := get_viewport().world_3d
	var movil := OS.has_feature("mobile")
	for i in n:
		var cont := SubViewportContainer.new()
		cont.stretch = true
		cont.mouse_filter = Control.MOUSE_FILTER_IGNORE
		raiz_vistas.add_child(cont)
		var sv := SubViewport.new()
		sv.world_3d = mundo
		sv.audio_listener_enable_3d = false
		sv.scaling_3d_scale = (0.7 if movil else 1.0) if n <= 2 else (0.6 if movil else 0.8)
		cont.add_child(sv)
		var cam := Camera3D.new()
		cam.fov = 70.0
		cam.far = 900.0
		cam.near = 0.15
		cam.cull_mask = 0x3FF | (1 << (10 + i))
		sv.add_child(cam)
		cam.current = true
		var hud := Hud.new()
		hud.carrera = carrera
		hud.camara = cam
		var coche: CocheSim = null
		var garaje: GarajeUI = null
		if i < indices.size():
			var idx: int = indices[i]
			coche = carrera.jugadores_coches[idx]
			garaje = GarajeUI.new()
			garaje.jugador = idx
			garaje.ranura_idx = Datos.jugadores[idx]["ranura"] if modo == "local" else 0
			garaje.color = Datos.COLORES[garaje.ranura_idx if modo == "local" else idx]
			garaje.dispositivo = Datos.jugadores[idx]["dispositivo"] if modo == "local" else "todos"
			garaje.carrera = carrera
			garaje.numero = num_carrera
			garaje.mercado = mercado_vista
			garaje.visible = false
			garaje.comprado.connect(func(j):
				var r: Dictionary = Datos.ranuras[garaje.ranura_idx]
				carrera.actualizar_jugador(j, r["mejoras"], r["garrafas"]))
		hud.coche = coche
		sv.add_child(hud)
		if garaje:
			sv.add_child(garaje)
		else:
			hud.mostrar_carrera(false)
		var parts: Array = []
		for p in carrera.clima.particulas_camara():
			p.layers = 1 << (10 + i)
			carrera.add_child(p)
			parts.append(p)
		vistas.append({"cont": cont, "sv": sv, "cam": cam, "hud": hud, "garaje": garaje, "coche": coche,
			"parts": parts, "cam_pos": Vector3.ZERO, "orbita": float(i) * 1.3, "nueva": true})
	if n == 3:
		extra = Panel.new()
		extra.add_theme_stylebox_override("panel", _caja(Color(0.1, 0.07, 0.05)))
		raiz_vistas.add_child(extra)
		l_extra = _label_ui(extra, 18, Color(1, 0.92, 0.8))
		l_extra.position = Vector2(20, 14)
	_ultimo_tam = Vector2.ZERO
	_colocar_vistas()


func _colocar_vistas() -> void:
	var t := raiz_vistas.size
	if t == _ultimo_tam:
		return
	_ultimo_tam = t
	var n := vistas.size()
	var rects: Array = []
	match n:
		0:
			return
		1:
			rects = [Rect2(Vector2.ZERO, t)]
		2:
			rects = [Rect2(0, 0, t.x, t.y * 0.5 - 1), Rect2(0, t.y * 0.5 + 1, t.x, t.y * 0.5 - 1)]
		_:
			var w := t.x * 0.5 - 1
			var h := t.y * 0.5 - 1
			rects = [Rect2(0, 0, w, h), Rect2(t.x * 0.5 + 1, 0, w, h), Rect2(0, t.y * 0.5 + 1, w, h),
				Rect2(t.x * 0.5 + 1, t.y * 0.5 + 1, w, h)]
	for i in n:
		var r: Rect2 = rects[i]
		vistas[i]["cont"].position = r.position
		vistas[i]["cont"].size = r.size
	if extra and rects.size() > 3:
		extra.position = rects[3].position
		extra.size = rects[3].size


# ------------------------------------------------------------------ bucle

func _process(dt: float) -> void:
	_colocar_vistas()
	match estado:
		Estado.MENU:
			_menu_entrada()
			_demo_t -= dt
			if _demo_t <= 0.0 and carrera and not carrera.clasificacion.is_empty():
				_demo_t = 9.0
				_seguir_demo = carrera.clasificacion[randi() % mini(30, carrera.clasificacion.size())]
				if vistas.size() > 0:
					vistas[0]["nueva"] = true
		Estado.LOBBY:
			if modo == "host" and _prueba_online != "" and orden.size() >= 2:   # TODO-TESTEO
				_host_empezar()
		Estado.GARAJE:
			if modo == "local":
				var todos := not vistas.is_empty()
				for v in vistas:
					if v["garaje"] and not v["garaje"].listo:
						todos = false
				if todos:
					_iniciar_carrera()
			elif not vistas.is_empty() and vistas[0]["garaje"]:
				var g: GarajeUI = vistas[0]["garaje"]
				if _prueba_online != "":   # TODO-TESTEO
					g.listo = true
				if g.listo != _listo_previo:
					_listo_previo = g.listo
					_enviar_listo(g.listo)
		Estado.CARRERA:
			_red_t -= dt
			if _red_t <= 0.0:
				if modo == "host":
					_red_t = 1.0 / 15.0
					Red.enviar_snapshot(carrera.empaquetar())
				elif modo == "cliente":
					_red_t = 1.0 / 20.0
					Red.enviar_coche(carrera.empaquetar_propio())
		Estado.RESULTADOS:
			_res_t += dt
			if modo != "cliente":
				var sigue := (_prueba != "" or _prueba_online != "") and _res_t > 3.0
				if _res_t > 1.0:
					if modo == "local":
						for j in Datos.jugadores:
							if Entrada.pulsado(j["dispositivo"], "aceptar"):
								sigue = true
					elif Entrada.pulsado("todos", "aceptar"):
						sigue = true
				if _res_t > 25.0 and modo == "local":
					sigue = true
				if sigue:
					if modo == "host":
						_host_empezar()
					else:
						_preparar_local(-1)
	_camaras(dt)
	if extra and carrera and estado == Estado.CARRERA:
		var t := "CLASIFICACIÓN\n"
		for i in mini(10, carrera.clasificacion.size()):
			var c: CocheSim = carrera.clasificacion[i]
			t += "%2dº %s\n" % [i + 1, c.nombre]
		l_extra.text = t
	_capturar(dt)


func _menu_entrada() -> void:
	if campo_codigo.has_focus():
		return
	for dev in Entrada.DISPOSITIVOS:
		if Entrada.pulsado(dev, "aceptar"):
			if unidos.has(dev):
				_empezar_partida()
				return
			elif unidos.size() < 4:
				unidos.append(dev)
				if dev == "tactil":
					tactil.modo = "menu"
				_texto_menu()
		if Entrada.pulsado(dev, "atras") and unidos.has(dev):
			unidos.erase(dev)
			_texto_menu()


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and (ev.keycode == KEY_ESCAPE or ev.keycode == KEY_BACK):
		if estado == Estado.MENU:
			get_tree().quit()
		elif estado != Estado.CARGANDO:
			if modo != "local":
				Red.cerrar()
			_ir_menu()


func _camaras(dt: float) -> void:
	if carrera == null:
		return
	for v in vistas:
		var cam: Camera3D = v["cam"]
		var c: CocheSim = v["coche"]
		if c == null:
			c = _seguir_demo
		if c == null:
			continue
		var p := c.pos
		if estado == Estado.GARAJE:
			v["orbita"] += dt * 0.35
			var o: float = v["orbita"]
			var cp := p + Vector3(sin(o) * 5.8, 3.4, cos(o) * 5.8)
			cam.global_position = cp
			cam.look_at(p + Vector3(0, 1.0, 0))
			cam.h_offset = -2.2
		else:
			cam.h_offset = 0.0
			var f := Vector3(sin(c.yaw), 0, cos(c.yaw))
			var deseada := p - f * 8.5 + Vector3(0, 3.6, 0)
			if v["nueva"]:
				v["cam_pos"] = deseada
				v["nueva"] = false
			var cp2: Vector3 = v["cam_pos"]
			cp2 = cp2.lerp(deseada, 1.0 - exp(-4.0 * dt))
			var suelo := carrera.terreno.altura(cp2.x, cp2.z) + 1.4
			cp2.y = maxf(cp2.y, suelo)
			v["cam_pos"] = cp2
			var temblor := Vector3.ZERO
			if c.golpe > 0.0:
				temblor = Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * c.golpe * 0.6
			cam.global_position = cp2 + temblor
			var mira := p + f * 3.0 + Vector3(0, 1.3, 0)
			if cam.global_position.distance_to(mira) > 0.5:
				cam.look_at(mira)
		# partículas de clima alrededor de la cámara, empujadas por el viento
		var w := carrera.clima.viento
		var w3 := Vector3(w.x, 0, w.y)
		for part in v["parts"]:
			part.global_position = cam.global_position + w3.normalized() * -10.0 + Vector3(0, 2, 0)
			var pm: ParticleProcessMaterial = part.process_material
			if carrera.clima.tipo != Clima.Tipo.TORMENTA and w3.length() > 0.1:
				pm.direction = w3.normalized()
				pm.initial_velocity_min = w3.length() * 0.9
				pm.initial_velocity_max = w3.length() * 1.4


# TODO-TESTEO: capturas automáticas de la vista
func _capturar(dt: float) -> void:
	if _captura == "":
		return
	if estado == Estado.GARAJE:
		_captura_t += dt
		if _captura_t > 4.0 and OS.get_environment("PYC_GARAJE") != "":
			get_viewport().get_texture().get_image().save_png("%s/garaje.png" % _captura)
			get_tree().quit()
		return
	if estado != Estado.CARRERA:
		return
	_captura_t += dt
	if _captura_t >= 1.0:
		_captura_t = 0.0
		_captura_n += 1
		if _captura_n in [3, 8, 15, 25, 40, 55]:
			var img := get_viewport().get_texture().get_image()
			img.save_png("%s/cap_%s_%02d.png" % [_captura, modo, _captura_n])
			var c: CocheSim = carrera.jugadores_coches[mi_indice if modo != "local" else 0]
			print("CAP %s %d t=%.1f puesto=%d prog=%.1f kmh=%.1f volc=%d" % [modo, _captura_n, carrera.tiempo, c.puesto, c.progreso, c.kmh(), c.vueltas_dadas])
		if _captura_n > 70:
			get_tree().quit()
