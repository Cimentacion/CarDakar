extends Node
## Flujo del juego: menú → garaje → carrera de 60 s → resultados → garaje...
## Modo local: pantalla partida 1-4 jugadores (SubViewports que comparten el mundo).
## Modo online: un jugador por aparato; el anfitrión mueve la IA y el reloj.

enum Estado {MENU, LOBBY, CARGANDO, GARAJE, CARRERA, RESULTADOS, HISTORIA}

const VERSION := 3
## Se mira primero CarDakar; si no existe o no tiene releases, la release "polvo" de cartografo
const URLS_RELEASE := ["https://github.com/Cimentacion/CarDakar/releases/download/latest/version.json",
	"https://api.github.com/repos/Cimentacion/CarDakar/releases/latest",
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
var tit: Label
var sub: Label
var b_nueva: Button
var b_jugar_aqui: Button
var b_salir: Button
var _tam_ui := Vector2.ZERO
var _res_t := 0.0
var _prep_lista := true      # el taller de la siguiente carrera ya está generado (online se genera de fondo)
var _quiere_taller := false  # ha pulsado IR AL TALLER y espera a que se genere
var _preparando := false
var _lan_auto := {}          # partida encontrada en la wifi: {"codigo", "t"} cuenta atrás para entrar sola
var _lan_rechazadas: Array = []
var escaparate: Variant       # Taller3D.gd con el coche del jugador 1
var _escap_t := 0.0
var _toque_n := 0   # TODO-TESTEO
var _calentar := 0            # cuadros que faltan para apagar el mundo de la carrera en el taller
var _garaje_toque := -1
var _ultimo_tam := Vector2.ZERO

# online
var panel_online: Panel
var campo_codigo: LineEdit
var l_online: Label
var lobby: Panel
var l_lobby: Label
var b_empezar: Button
var _ver_mem := OS.get_environment("PYC_MEM") != ""
var _ver_mem_t := 0.0
const Amigos := preload("res://scripts/Amigos.gd")
const Audio_ := preload("res://scripts/Audio.gd")
const Novedades := preload("res://scripts/Novedades.gd")
var amigos: Amigos
var historia: Node          # Historia.gd: el viaje a pie y en coche
var espera: Array = []         # anfitrión: los que han entrado con la carrera en marcha; corren en la siguiente
var _espera_info := {}         # cliente: lo que cuenta el anfitrión mientras espero
var _espera_t := 0.0
var _noms_sala: Array = []
var _prep_gen := 0
var _contado := ""             # lo último que se les contó a los amigos
var _publica := false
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
var menu_ui: MenuUI
var _n_coches_red := 100
var _mi_codigo := ""
var _ultimo_online := ""
var b_inv_wa: Button
var b_inv_copiar: Button
var _url_descarga := ""

# TODO-TESTEO: PYC_PRUEBA="jugadores:clima[:puntos]" arranca una carrera local con bots;
# PYC_ONLINE="host" o "cliente:CODIGO" prueba el online con un bot; PYC_CAPTURA=carpeta guarda capturas
var _prueba := ""
var _prueba_online := ""
var _captura := ""
var _captura_t := 0.0
var _captura_n := 0


const Torre := preload("res://scripts/Torre.gd")


func _ready() -> void:
	randomize()
	get_tree().quit_on_go_back = false
	# rendimiento: si un fotograma va lento, la física no se pone a recuperar pasos sin fin (eso hunde aún más los fps)
	Engine.max_physics_steps_per_frame = 3
	if OS.has_feature("mobile"):
		# sombras del sol más ligeras en el móvil: mapa más pequeño y borde duro (sin filtrado suave)
		RenderingServer.directional_shadow_atlas_set_size(2048, false)
		RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD)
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
	amigos = Amigos.new()
	add_child(amigos)
	amigos.yo = _que_hago
	amigos.quieto = func(): return estado == Estado.CARRERA or estado == Estado.HISTORIA
	_crear_ui()
	Red.estado.connect(func(t): l_online.text = t; _texto_lobby())
	Datos.cargar_ajustes()
	if Datos.graficos_bajos:
		RenderingServer.directional_shadow_atlas_set_size(1024, false)
	Red.conectado.connect(_on_red_conectado)
	Red.desconectado.connect(_on_red_desconectado)
	Red.mensaje.connect(_on_red_mensaje)
	Red.sala_lan.connect(_on_sala_lan)
	Red.escuchar_lan(true)
	Red.snapshot.connect(func(b):
		if historia != null:
			historia.red_estado(b)
			return
		if modo == "cliente" and carrera and not _preparando and (estado == Estado.CARRERA or (estado == Estado.RESULTADOS and not _prep_lista)):
			carrera.aplicar_snapshot(b))
	Red.coche_remoto.connect(func(id, b):
		if historia != null:
			historia.red_coche(id, b)
			return
		if modo == "host" and carrera and estado == Estado.CARRERA:
			carrera.aplicar_coche(orden.find(id), b))
	if OS.get_environment("PYC_ECO") != "":   # TODO-TESTEO: mejoras de negocio a ese nivel
		for r in Datos.ranuras:
			for e in Datos.ECONOMIA:
				Datos.eco(r)[e["id"]] = int(OS.get_environment("PYC_ECO"))
	var pa := OS.get_environment("PYC_ARMA")   # TODO-TESTEO
	if pa != "":
		for r in Datos.ranuras:
			r["armas"] = [pa]
			r["coche"]["arma"] = pa
	var pc := OS.get_environment("PYC_COCHE")   # TODO-TESTEO: "carroceria:motor:caja:ruedas" y con | uno por jugador
	if pc != "":
		var lista_pc := pc.split("|")
		for ir in Datos.ranuras.size():
			var r2: Dictionary = Datos.ranuras[ir]
			var q := lista_pc[ir % lista_pc.size()].split(":")
			r2["coche"]["carroceria"] = q[0]
			Datos.montar_motor(r2, q[1])
			r2["coche"]["niv"]["caja"] = int(q[2])
			r2["coche"]["ruedas"] = q[3]
			r2["coche"]["slots"] = ["turbo_g", "iny_avion", "turbo_g", "iny_avion", "culata", "intercooler", "levas", "bomba", "inyector"].slice(0, r2["coche"]["slots"].size())
			r2["coche"]["niv"]["carenado"] = 5
			r2["coche"]["niv"]["deposito"] = 8
			if q.size() > 4:
				r2["armas"] = [q[4]]
				r2["coche"]["arma"] = q[4]
			for kn in OS.get_environment("PYC_NIV").split(",", false):          # piezas puestas también en las pruebas online
				r2["coche"]["niv"][kn] = 1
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
				r["dinero"] = int(partes[2]) * 500
		if OS.get_environment("PYC_COLOR") != "":   # TODO-TESTEO: "c1,c2"
			for rc in Datos.ranuras:
				rc["coche"]["c1"] = OS.get_environment("PYC_COLOR").split(",")[0]
				rc["coche"]["c2"] = OS.get_environment("PYC_COLOR").split(",")[1]
		var pl := OS.get_environment("PYC_LOCURAS")   # TODO-TESTEO: "monster,cohete" al jugador; "ia" se las pone a los rivales
		if pl != "":
			var rl := RandomNumberGenerator.new()
			rl.seed = 7
			var todas := ModeloCoche.LOCURAS_VISIBLES
			for rv in Datos.rivales:
				if pl.contains("ia"):
					for _k in rl.randi_range(1, 3):
						rv["coche"]["niv"][todas[rl.randi() % todas.size()]] = 1
					rv["coche"]["niv"]["antivuelco"] = rl.randi_range(0, 4)
					rv["coche"]["niv"]["aleron"] = rl.randi_range(0, 4)
			for r3 in Datos.ranuras:
				for k2 in r3["coche"]["niv"].keys():
					if Datos.nivel_def(k2).get("sec", "") in ["ARMAS", "LOCURAS", "AERO"] or ModeloCoche.LOCURAS_VISIBLES.has(k2) or k2.begins_with("paracaidas"):
						r3["coche"]["niv"][k2] = 0
				if OS.get_environment("PYC_MOTOR") != "":
					r3["coche"]["motor"] = OS.get_environment("PYC_MOTOR")
					r3["coche"]["niv"]["caja"] = 6
					r3["coche"]["niv"]["deposito"] = 3
				if OS.get_environment("PYC_SLOTS") != "":
					var ps0 := OS.get_environment("PYC_SLOTS").split(",")
					for k3 in (r3["coche"]["slots"] as Array).size():
						r3["coche"]["slots"][k3] = ps0[k3] if k3 < ps0.size() else ""
				if OS.get_environment("PYC_CARRO") != "":
					r3["coche"]["carroceria"] = OS.get_environment("PYC_CARRO")
				var plj := pl.split("|")      # "|" entre jugadores
				for k in plj[Datos.ranuras.find(r3) % plj.size()].split(","):
					if k != "ia" and k != "-":
						r3["coche"]["niv"][k] = 1
		_preparar_local(int(partes[1]) if partes.size() > 1 else -1)
	else:
		_ir_menu()
		if Datos.cierre != "":
			l_online.text = "La última vez el juego se cerró solo:\n%s%s\n%s · %d MB" % [Datos.cierre,
				"\nTe he bajado los gráficos un punto" if Datos.cierre_bajado else "", Datos.nombre_gpu(), Datos.ram_mb()]
		if OS.get_environment("PYC_HIST") != "":   # TODO-TESTEO: "nueva", "sigue" o "amigo" (anfitrión)
			_historia(OS.get_environment("PYC_HIST"))
		elif _prueba_online == "host":
			_online_crear()
		elif _prueba_online.begins_with("cliente:"):
			_online_unirse(_prueba_online.substr(8))
		_comprobar_actualizacion()


# ------------------------------------------------------------------ UI fija

func _crear_ui() -> void:
	# detrás del menú, de la sala y de la pantalla de carga: tu coche en el taller (antes corría una carrera de demostración)
	escaparate = preload("res://scripts/Taller3D.gd").new()
	escaparate.con_cartel = false
	escaparate.nivel = GarajeUI.nivel_taller(Datos.ranuras[0])
	ui.add_child(escaparate)
	menu = Control.new()
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(menu)
	tit = _label_ui(menu, 80, Color(1, 0.78, 0.35), 12)
	tit.text = "POLVO Y CHATARRA"
	tit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub = _label_ui(menu, 24, Color(1, 0.95, 0.85))
	sub.text = "Rally cutre del desierto · 100 coches · 60 segundos · v%d" % VERSION
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l_unidos = _label_ui(menu, 26, Color.WHITE, 8)
	l_menu_info = _label_ui(menu, 16, Color(0.95, 0.9, 0.8))
	l_menu_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l_menu_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b_nueva = Button.new()
	b_nueva.text = "  Nueva partida (borra el progreso)  "
	b_nueva.add_theme_font_size_override("font_size", 16)
	b_nueva.pressed.connect(func():
		Datos.nueva_partida()
		_texto_menu())
	menu.add_child(b_nueva)
	b_jugar_aqui = Button.new()
	b_jugar_aqui.text = "JUGAR EN ESTE MÓVIL"
	b_jugar_aqui.add_theme_font_size_override("font_size", 26)
	b_jugar_aqui.pressed.connect(func():
		if not unidos.has("tactil") and unidos.size() < 4:
			unidos.append("tactil")
		_empezar_partida())
	b_jugar_aqui.visible = DisplayServer.is_touchscreen_available()
	menu.add_child(b_jugar_aqui)
	b_actualizar = Button.new()
	b_actualizar.visible = false
	b_actualizar.add_theme_font_size_override("font_size", 20)
	b_actualizar.add_theme_color_override("font_color", Color(0.5, 1, 0.5))
	b_actualizar.pressed.connect(_actualizar)
	menu.add_child(b_actualizar)

	# menú nuevo dibujado a mano; los controles antiguos quedan escondidos (siguen dando servicio por dentro)
	menu_ui = MenuUI.new()
	menu_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_ui.version = VERSION
	menu_ui.tactil = DisplayServer.is_touchscreen_available()
	menu_ui.online_ok = Red.disponible()
	menu.add_child(menu_ui)
	menu_ui.jugar.connect(func():
		if unidos.is_empty() or menu_ui.tactil:
			var dev := "tactil" if menu_ui.tactil else "teclado1"
			if not unidos.has(dev) and unidos.size() < 4:
				unidos.append(dev)
		_empezar_partida())
	menu_ui.amigos = amigos
	menu_ui.crear_sala.connect(func(publica: bool): _online_crear(publica))
	menu_ui.unirse.connect(func(c): _online_unirse(c))
	menu_ui.historia.connect(_historia)
	menu_ui.publicar.connect(func(si: bool):
		_publica = si
		amigos.publicar(si and modo == "host")
		_contar_sala())
	menu_ui.empezar_sala.connect(_host_empezar)
	menu_ui.salir_sala.connect(func():
		Red.cerrar()
		_ir_menu())
	menu_ui.compartir.connect(_compartir)
	menu_ui.hacer_amigo.connect(_amigo_en_sala)
	amigos.aviso.connect(func(t: String): menu_ui.avisar(t))
	amigos.invitado.connect(func(n: String, c: String):
		if Red.activo and Red.codigo == c:
			return
		menu_ui.invita = {"nom": n, "sala": c, "t": 90.0}
		Audio_.ui("compra", 0.7))
	amigos.empezar()
	menu_ui.cambiar_graficos.connect(func():
		# ALTOS → BAJOS → COMPATIBLE (para móviles que lo ven todo gris) → ALTOS
		if Datos.compatible:
			Datos.compatible = false
			Datos.graficos_bajos = false
		elif Datos.graficos_bajos:
			Datos.compatible = true
		else:
			Datos.graficos_bajos = true
		Datos.guardar_ajustes())
	menu_ui.nueva_partida.connect(func():
		Datos.nueva_partida()
		_texto_menu())
	menu_ui.actualizar.connect(_actualizar)
	_pon_novedades()

	# panel online del menú
	panel_online = Panel.new()
	panel_online.add_theme_stylebox_override("panel", _caja(Color(0.08, 0.06, 0.05, 0.8)))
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
	for viejo in [tit, sub, l_unidos, l_menu_info, b_nueva, b_jugar_aqui, b_actualizar, panel_online]:
		viejo.modulate.a = 0.0
		viejo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		viejo.process_mode = Node.PROCESS_MODE_DISABLED
	panel_online.position = Vector2(-5000, -5000)

	# sala de espera
	lobby = Panel.new()
	lobby.add_theme_stylebox_override("panel", _caja(Color(0.012, 0.014, 0.02, 0.4)))
	lobby.set_anchors_preset(Control.PRESET_FULL_RECT)
	lobby.visible = false
	ui.add_child(lobby)
	l_lobby = _label_ui(lobby, 25, Color.WHITE, 6)
	l_lobby.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b_empezar = Button.new()
	b_empezar.text = "¡EMPEZAR!"
	b_empezar.add_theme_font_size_override("font_size", 30)
	b_empezar.pressed.connect(_host_empezar)
	lobby.add_child(b_empezar)
	b_inv_wa = Button.new()
	b_inv_wa.text = "INVITAR POR WHATSAPP"
	b_inv_wa.add_theme_font_size_override("font_size", 22)
	b_inv_wa.add_theme_stylebox_override("normal", _caja(Color(0.16, 0.55, 0.28)))
	b_inv_wa.add_theme_stylebox_override("hover", _caja(Color(0.2, 0.65, 0.34)))
	b_inv_wa.add_theme_stylebox_override("pressed", _caja(Color(0.1, 0.4, 0.2)))
	b_inv_wa.pressed.connect(func(): _compartir("sala", true))
	lobby.add_child(b_inv_wa)
	b_inv_copiar = Button.new()
	b_inv_copiar.text = "COPIAR INVITACIÓN"
	b_inv_copiar.add_theme_font_size_override("font_size", 20)
	b_inv_copiar.pressed.connect(func(): _compartir("sala", false))
	lobby.add_child(b_inv_copiar)
	b_salir = Button.new()
	b_salir.text = "Salir"
	b_salir.add_theme_font_size_override("font_size", 22)
	b_salir.pressed.connect(func():
		Red.cerrar()
		_ir_menu())
	lobby.add_child(b_salir)

	resultados = (load("res://scripts/ResultadosUI.gd") as GDScript).new()
	resultados.visible = false
	ui.add_child(resultados)
	resultados.ir_taller.connect(_pulsar_taller)
	var viejo := Control.new()      # etiquetas de la pantalla antigua (ya no se ven)
	viejo.visible = false
	ui.add_child(viejo)
	l_res = _label_ui(viejo, 20, Color.WHITE, 4)
	l_res_jug = _label_ui(viejo, 26, Color(1, 0.85, 0.4), 6)
	l_mercado = _label_ui(viejo, 16, Color(0.75, 0.9, 1.0), 4)

	cargando = _label_ui(ui, 40, Color(1, 0.85, 0.5), 8)
	cargando.text = "Generando desierto…"
	cargando.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cargando.visible = false


## Coloca toda la interfaz fija según el tamaño real de la pantalla (vale para 16:9, 20:9, etc.)
func _maquetar() -> void:
	var t := get_viewport().get_visible_rect().size
	if t == _tam_ui:
		return
	_tam_ui = t
	var W := t.x
	var H := t.y
	for c in [menu, lobby, resultados]:
		_poner(c, Vector2.ZERO, t)
	_poner(b_nueva, Vector2(16, 14), Vector2(330, 40))
	_poner(b_actualizar, Vector2(W - 476, 14), Vector2(460, 46))
	_poner(tit, Vector2(0, 58), Vector2(W, 96))
	_poner(sub, Vector2(0, 152), Vector2(W, 36))
	var col_izq := minf(W * 0.5, 620.0)
	_poner(l_unidos, Vector2(40, 210), Vector2(col_izq, 190))
	_poner(b_jugar_aqui, Vector2(40, 410), Vector2(minf(col_izq, 440.0), 64))
	_poner(panel_online, Vector2(W - 476, 205), Vector2(450, 250))
	_poner(l_menu_info, Vector2(20, H - 96), Vector2(W - 40, 90))
	_poner(l_lobby, Vector2(0, 26), Vector2(W * 0.62, 430))
	_poner(b_empezar, Vector2(W * 0.31 - 160, H - 160), Vector2(320, 64))
	_poner(b_salir, Vector2(20, H - 70), Vector2(160, 50))
	_poner(b_inv_wa, Vector2(W * 0.31 - 330, H - 250), Vector2(320, 60))
	_poner(b_inv_copiar, Vector2(W * 0.31 + 10, H - 250), Vector2(320, 60))
	_poner(l_res, Vector2(40, 24), Vector2(W * 0.6, H * 0.6))
	_poner(l_res_jug, Vector2(W - 540, 40), Vector2(520, H * 0.7))
	_poner(l_mercado, Vector2(40, H - 230), Vector2(W * 0.6, 220))
	_poner(cargando, Vector2(0, H * 0.84), Vector2(W, 60))


func _poner(c: Control, pos: Vector2, tam: Vector2) -> void:
	c.set_anchors_preset(Control.PRESET_TOP_LEFT)
	c.position = pos
	c.size = tam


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
	if menu_ui:
		menu_ui.unidos = unidos.map(func(d): return Entrada.NOMBRES.get(d, str(d)))
		menu_ui.carrera_num = Datos.carrera_num + 1
	var info := "Progreso guardado: carrera %d   ·   Unirse/empezar: Espacio (WASD) · Enter (flechas) · A del mando · en el móvil, el botón JUGAR EN ESTE MÓVIL\n" % (Datos.carrera_num + 1)
	info += "Quien ya está unido vuelve a pulsar ACEPTAR para empezar\n"
	info += "Motor on/off: F · Ctrl · Y (mando)   ·   Repostar con garrafa (mantén): R · Shift · LB (mando)"
	l_menu_info.text = info


# ------------------------------------------------------------------ actualizaciones

func _comprobar_actualizacion(n := 0) -> void:
	if _prueba_online != "" or _prueba != "":
		return
	if n >= URLS_RELEASE.size():
		if menu_ui and menu_ui.update_estado == "buscando":
			menu_ui.update_estado = "limite" if _cod_update == 403 or _cod_update == 429 else "error"
		return
	if n == 0 and menu_ui and menu_ui.update_estado != "nueva":
		menu_ui.update_estado = "buscando"
	var h := HTTPRequest.new()
	h.timeout = 15.0
	add_child(h)
	h.request_completed.connect(func(res: int, cod: int, _cab, cuerpo: PackedByteArray):
		h.queue_free()
		if res != HTTPRequest.RESULT_SUCCESS or cod != 200:
			if res == HTTPRequest.RESULT_SUCCESS:
				_cod_update = cod
			_comprobar_actualizacion(n + 1)
			return
		var d = JSON.parse_string(cuerpo.get_string_from_utf8())
		if not d is Dictionary:
			_comprobar_actualizacion(n + 1)
			return
		var re := RegEx.new()
		re.compile("v(\\d+)")
		var m := re.search(str(d.get("name", "")) + " " + str(d.get("body", "")))
		if m == null or int(m.get_string(1)) <= VERSION:
			if menu_ui:
				menu_ui.update_estado = "aldia"
			return
		var android := OS.has_feature("android")
		# si lo nuevo vale para el APK que tengo, se baja solo lo que ha cambiado, sin reinstalar nada
		var fm := RegEx.new()
		fm.compile("firma:\\s*([0-9a-f]+)")
		var mf := fm.search(str(d.get("body", "")))
		var firma_rel := mf.get_string(1) if mf else ""
		if (android or _url_prueba != "") and firma_rel != "" and firma_rel == str(Engine.get_meta("firma_apk", "")):
			if d.get("novedades") is Dictionary:
				if menu_ui:
					menu_ui.update_estado = "aldia"
				novedades.busca(d["novedades"], firma_rel)
			else:
				_comprobar_actualizacion(n + 1)
			return
		_url_descarga = ""
		for a in d.get("assets", []):
			var nom := str(a.get("name", "")).to_lower()
			if (android and nom.ends_with(".apk")) or (not android and nom.ends_with(".zip") and nom.contains("windows")):
				_url_descarga = str(a.get("browser_download_url", ""))
		if _url_descarga == "":
			_url_descarga = str(d.get("html_url", ""))
		b_actualizar.text = "¡Versión v%s disponible! Descargar" % m.get_string(1)
		if menu_ui:
			menu_ui.update_estado = "nueva"
			menu_ui.update_txt = "ACTUALIZAR A v%s" % m.get_string(1))
	h.request(URLS_RELEASE[n] if _url_prueba == "" else _url_prueba, ["Accept: application/vnd.github+json", "User-Agent: PolvoYChatarra"])


var novedades: Novedades
var _cod_update := 0
var _url_prueba := OS.get_environment("PYC_NOVEDADES")          # TODO-TESTEO: de dónde sale la ficha de la versión en las pruebas


func _pon_novedades() -> void:
	novedades = Novedades.new()
	add_child(novedades)
	menu_ui.nov = novedades
	novedades.caducada.connect(func(_v: int): _comprobar_actualizacion())
	menu_ui.descarga_op.connect(_op_descarga)
	var r := Timer.new()          # sin señal al abrir el juego: se vuelve a mirar de vez en cuando
	r.wait_time = 40.0
	r.autostart = true
	r.timeout.connect(func():
		if menu_ui.update_estado in ["error", "limite"] and not novedades.activa():
			_comprobar_actualizacion())
	add_child(r)


func _op_descarga(que: String) -> void:
	match que:
		"pausa": novedades.pausa(true)
		"sigue": novedades.pausa(false)
		"adelante": novedades.adelante()
		"reinicia":
			Datos.fase("")
			novedades.reinicia()
		"wifi0", "wifi1":
			novedades.solo_wifi = que == "wifi1"
			novedades.guarda()
		"fuera0", "fuera1":
			novedades.fuera = que == "fuera1"
			novedades.guarda()


## Descarga la versión nueva con el navegador del móvil: al terminar, se toca la notificación de descarga
## y Android la instala encima (la partida se conserva). Es lo único que funciona en todos los Android.
func _actualizar() -> void:
	if _url_descarga == "":
		_comprobar_actualizacion()
		return
	OS.shell_open(_url_descarga)
	if menu_ui:
		menu_ui.update_txt = "DESCARGANDO EN EL NAVEGADOR"
		menu_ui.online_txt = "Cuando termine la descarga, toca la notificación (o abre Descargas) e instala encima. Si Android lo pide, permite instalar desde el navegador."


# ------------------------------------------------------------------ estados comunes

func _ir_menu() -> void:
	Datos.fase("")
	if historia != null:
		if historia.ca != null:
			historia.ca.cancelada = true
		historia.termina()
		audio.carrera = null
		historia.queue_free()
		historia = null
		get_viewport().scaling_3d_scale = 1.0
		if _ahorra():
			_soltar_memoria()
	_prep_gen += 1
	if _montando != null:
		_montando.cancelada = true
	_preparando = false
	espera = []
	_espera_info = {}
	_publica = false
	amigos.publicar(false)
	menu_ui.ir("inicio")
	estado = Estado.MENU
	modo = "local"
	unidos.clear()
	Datos.jugadores.clear()
	resultados.visible = false
	cargando.visible = false
	lobby.visible = false
	menu.visible = true
	if menu_ui and menu_ui.update_estado != "nueva":
		_comprobar_actualizacion()
	_mirar_invitacion()
	tactil.modo = "oculto"
	_texto_menu()
	_limpiar_vistas()
	if carrera:
		carrera.queue_free()
		carrera = null
	audio.carrera = null
	_escap_t = 0.0


## MODO HISTORIA. que = "nueva", "sigue" o "amigo" (la partida guardada, con sala abierta); mundo = lo que manda el anfitrión
func _historia(que: String, mundo := {}) -> void:
	if historia != null:
		return
	if que == "amigo":
		if not Red.disponible():
			return
		Red.crear_sala()
		_mi_codigo = Red.codigo
	modo = {"amigo": "host", "cliente": "cliente"}.get(que, "local")
	if modo == "local":
		Red.cerrar()
	estado = Estado.CARGANDO
	Datos.fase("MODO HISTORIA")
	_prep_gen += 1
	menu.visible = false
	lobby.visible = false
	tactil.modo = "oculto"
	cargando.text = "Preparando el viaje…"
	cargando.visible = true
	_limpiar_vistas()
	audio.carrera = null
	if carrera != null:
		carrera.queue_free()
		carrera = null
	if _ahorra():
		_soltar_memoria()
	await get_tree().process_frame
	historia = preload("res://scripts/Historia.gd").new()
	add_child(historia)
	var h := historia
	h.noms[Red.mi_id if modo == "cliente" else 1] = amigos.nombre
	h.sale.connect(func(t: String):
		Red.cerrar()
		_ir_menu()
		if t != "":
			menu_ui.avisar(t)
		if OS.get_environment("PYC_HIST_LUEGO") != "":   # TODO-TESTEO: al salir, foto del menú y una carrera normal de ese mapa
			menu_ui.ir("historia")
			for _i in 30:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png("%s/menu_h.png" % _captura)
			menu_ui.ir("inicio")
			for _i in 30:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png("%s/menu_i.png" % _captura)
			Datos.jugadores = [{"ranura": 0, "dispositivo": "bot"}]
			_preparar_local(int(OS.get_environment("PYC_HIST_LUEGO")))
			while estado != Estado.GARAJE:
				await get_tree().process_frame
			vistas[0]["garaje"].listo = true)
	h.comparte.connect(func(): _compartir("sala", true))
	h.paseo = que == "ciudad"
	await h.empieza({"local": "solo", "host": "host", "cliente": "cliente"}[modo], que in ["nueva", "ciudad"] or not h.hay_partida(), mundo)
	if historia != h or not is_instance_valid(h):
		return
	audio.carrera = h.ca
	cargando.visible = false
	estado = Estado.HISTORIA
	get_viewport().scaling_3d_scale = 0.7 if Datos.graficos_bajos else 1.0


## ¿Hay que mirar por la memoria? (móviles y gráficos bajos)
func _ahorra() -> bool:
	return Datos.graficos_bajos or OS.has_feature("mobile") or OS.get_environment("PYC_MOVIL") != ""


## Suelta lo que se guardó para las carreras anteriores: mallas de rivales que ya no salen, vehículos esculpidos y mapas.
## (Lo que siga en pantalla no se pierde: cada cosa conserva lo suyo.)
func _soltar_memoria() -> void:
	Datos.olvida_adelantos()
	ModeloCoche._mallas_ia.clear()
	ModeloCoche._bases.clear()
	const Real_ := preload("res://scripts/Real.gd")
	for d: Dictionary in [Real_._res, Real_._mats, Real_._ruedas]:
		d.clear()
	Real_.Fig._mallas.clear()
	for q: String in ["Costa", "Abismo", "Tinta", "Neon", "Monolitos", "Ciudad", "Gruta", "Torre"]:
		var sc: GDScript = load("res://scripts/%s.gd" % q)
		if sc.get("_pedidas") is Dictionary:          # lo que se pidió de fondo y nadie recogió también ocupa
			for arch: String in sc.get("_pedidas"):
				ResourceLoader.load_threaded_get(arch)
			(sc.get("_pedidas") as Dictionary).clear()
		(sc.get("_mats") as Dictionary).clear()
		if sc.get("_tex") is Dictionary:
			(sc.get("_tex") as Dictionary).clear()
	# los mapas enteros: cada uno se vuelve a leer cuando toca
	Terreno.Costa._res = null
	Terreno.Costa._cargado = -1
	Terreno.Costa._sol_puesto = Vector3.ZERO          # estos valores solo se mandan al cambiar: que vuelvan a mandarse
	Terreno.Costa.Abismo._bruma = Vector4(-1, 0, 0, 0)
	Terreno.Neon._res = null
	Terreno.Neon.L = 0.0
	(load("res://scripts/Monolitos.gd") as GDScript).set("_res", null)



var _cargando_k := 0.0
var _montando: Carrera          # la carrera que se está preparando (hasta que no está entera no es «carrera»)


## Prepara la carrera a pasos cortos, sin congelar la pantalla. Devuelve false si mientras tanto se ha dejado de querer.
func _nueva_carrera(semilla: int, tipo: int, jugadores: Array, demo: bool, rivales: Array = []) -> bool:
	_prep_gen += 1
	var gen := _prep_gen
	if _montando != null:          # quedaba otra a medias: que pare y se quite antes de empezar esta
		_montando.cancelada = true
		while _montando != null:
			await get_tree().process_frame
		if gen != _prep_gen:
			return false
	var t_suelta := Time.get_ticks_usec()
	if carrera:
		audio.carrera = null
		if _ahorra():
			carrera.free()          # ya mismo: si no, la vieja y la nueva están a la vez en memoria mientras carga
		else:
			carrera.queue_free()
		carrera = null
	_limpiar_vistas()
	if _ahorra():
		_soltar_memoria()
	Datos.fase("CARGANDO %s · %d jugadores" % [Clima.NOMBRES[clampi(tipo, 0, Clima.NOMBRES.size() - 1)], jugadores.size()])
	if OS.get_environment("PYC_PASOS") != "":          # TODO-TESTEO
		print("PRUEBA soltar %.0f ms" % ((Time.get_ticks_usec() - t_suelta) / 1000.0))
	await Datos.respira("soltar memoria")
	var nueva := Carrera.new()
	_montando = nueva
	nueva.n_coches = 24 if demo else (Datos.n_coches() if modo == "local" else _n_coches_red)
	nueva.process_mode = Node.PROCESS_MODE_DISABLED          # a medio hacer no corre nada
	var leidos: Array = await _lee_antes(tipo, jugadores, rivales if not rivales.is_empty() else Datos.rivales, semilla)
	if gen == _prep_gen:
		add_child(nueva)
		await nueva.preparar(semilla, tipo, jugadores, demo, "local" if demo else modo, rivales, mi_indice if modo != "local" else 0)
	leidos.clear()
	Datos.olvida_adelantos(1100)          # lo que se leyó y nadie ha usado (las de 600 las pide la ciudad más adelante)
	_montando = null
	if gen != _prep_gen:
		nueva.free()
		return false
	nueva.process_mode = Node.PROCESS_MODE_INHERIT
	carrera = nueva
	carrera.terminada.connect(_on_terminada)
	if modo == "cliente" and not demo:
		carrera.pide_disparo.connect(func(d): Red.enviar({"t": "disparo", "d": d}, 1))
	if modo == "host" and not demo:
		carrera.arma_evento.connect(func(d): Red.enviar(d))
		carrera.arma_golpe.connect(func(id, ef, ex):
			if id < orden.size():
				Red.enviar({"t": "golpe", "e": ef, "x": ex}, orden[id]))
	if modo == "host":
		carrera.clima.rayo.connect(func(p): Red.enviar({"t": "rayo", "p": p}))
	audio.carrera = carrera
	return true


## Lo que pesa (mapas y vehículos esculpidos) se lee del disco en segundo plano antes de montar nada
func _lee_antes(tipo: int, jugadores: Array, rivales: Array, semilla := 0) -> Array:
	var l: Array = ({Clima.Tipo.COSTA: ["costa_datos", "costa_suelo", "costa_obra", "costa_piezas", "costa_sitios", "costa_sombras"],
		Clima.Tipo.RUTA: ["abismo_datos", "abismo_fuera", "abismo_dentro", "abismo_piezas", "costa_piezas", "abismo_sitios", "abismo_sombras"],
		Clima.Tipo.CIUDAD: ["tinta_datos", "tinta_ciudad", "tinta_sitios"], Clima.Tipo.NEON: ["neon"], Clima.Tipo.TUMBA: ["r_tumba", "r_coloso", "r_torre", "r_adornos"], Clima.Tipo.MOMIA: ["momia", "r_mo_mercado", "r_mo_ruinas", "r_mo_tumba", "r_mo_ciudad", "r_mo_desierto"], Clima.Tipo.MAREA: ["marea", "r_ma_kit", "r_ma_cosas", "r_ma_grandes"], Clima.Tipo.RECTA: ["recta"], Clima.Tipo.MEDIANOCHE: ["medianoche"], Clima.Tipo.DAKAR: ["dk_obra", "dk_" + str(Terreno.Dakar.ETAPAS[posmod(semilla, Terreno.Dakar.ETAPAS.size())][0])]}.get(tipo, ["monolitos"]) as Array).map(func(q): return "res://modelos/%s.res" % q)
	# las texturas del mapa (en modo compatible se usan muchas menos)
	var tx: Array = {Clima.Tipo.COSTA: ["i_nubes.png"], Clima.Tipo.TUMBA: ["tu_suelo.png", "tu_roca.png", "tu_muro.png", "tu_techo.png", "tu_coloso.png", "tu_torre.png", "tu_adornos.png", "tu_arena.png"], Clima.Tipo.MOMIA: ["mo_arena.png", "mo_luz.png", "mo_casa.png", "mo_fa0.png", "mo_fa1.png", "mo_fa2.png", "mo_fa3.png", "mo_azulejo.png", "mo_cupula.png", "mo_losa.png", "mo_agua.png", "mo_sello.png", "mo_soplo.png", "mo_piedra.png", "mo_pared0.png", "mo_pared1.png", "mo_pared2.png", "mo_ciudad.png", "mo_desierto.png", "mo_bloques.png", "mo_risco.png", "mo_estrellas.png", "mo_mercado.png", "mo_ruinas.png", "mo_tumba.png", "tu_muro.png", "tu_suelo.png"], Clima.Tipo.MEDIANOCHE: ["me_asfalto.png", "me_hormigon.png", "me_tabla.png", "me_teja.png", "me_tierra.png", "me_carpinteria.png", "me_carteles.png"], Clima.Tipo.RECTA: ["va_arboles.png", "va_copas.png", "va_matas.png", "va_cosas.png", "va_sierra.png", "va_volcan.png", "va_nubes.png", "va_hierba.png", "va_asfalto.png", "va_roca.png", "va_chapa.png", "va_madera.png", "va_yeso.png", "va_kawara.png", "va_paja.png", "va_sillares.png", "va_agua.png", "va_tierra.png", "va_hormigon.png", "va_sombras.png"], Clima.Tipo.MAREA: ["ma_sillar.png", "ma_mampo.png", "ma_ladri.png", "ma_yeso.png", "ma_teja.png", "ma_pizarra.png", "ma_madera.png", "ma_hueco.png", "ma_rotulo.png", "ma_losa.png", "ma_adoquin.png", "ma_hierba.png", "ma_roca.png", "ma_espuma.png", "ma_luz.png", "ma_masc.png", "ma_kit.png", "ma_cosas.png", "ma_grandes.png"], Clima.Tipo.CIUDAD: ["tz_losa.png", "tz_fachadas.png", "tz_muro.png", "tz_rejas.png", "tz_teja.png", "tz_lejos.png"],
		Clima.Tipo.NEON: ["neon_letreros.png", "neon_firme.png", "neon_cielo.jpg", "neon_casco.png", "neon_fachada.png", "neon_calles.png"]}.get(tipo, []).duplicate()
	if not Datos.compatible:
		tx.append_array({Clima.Tipo.COSTA: ["i_ruido.png", "arena.png", "pared.png", "asfalto.png", "i_letreros.png", "i_pancarta.png", "i_carteles.png", "i_sombras.png"],
			Clima.Tipo.RUTA: ["i_ruido.png", "arena.png", "pared.png", "asfalto.png", "i_sombras.png", "a_piel.png"],
			Clima.Tipo.CIUDAD: ["tz_cosas.png", "tz_firme.png", "tz_adoquin.png", "tz_brujas.png", "tz_gente.png", "tz_cielo.png"], Clima.Tipo.NEON: []}.get(tipo, []))
	if not tipo in [Clima.Tipo.COSTA, Clima.Tipo.RUTA, Clima.Tipo.CIUDAD, Clima.Tipo.NEON, Clima.Tipo.TUMBA, Clima.Tipo.MOMIA, Clima.Tipo.MAREA, Clima.Tipo.RECTA, Clima.Tipo.MEDIANOCHE, Clima.Tipo.DAKAR] and not Datos.compatible:
		for q: String in ["arena", "tierra", "roca", "pared", "estratos", "asfalto"]:
			l.append("res://texturas/%s.png" % q)          # estas van siempre enteras
	tx = tx.map(func(q): return "res://texturas/" + q)
	const Real_ := preload("res://scripts/Real.gd")
	if jugadores.any(func(j): return int((j["cfg"].get("niv", {}) as Dictionary).get("remolque_tijera", 0)) > 0):
		l.append("res://modelos/r_tijera.res")
		tx.append_array(["res://texturas/r_tijera_c.png", "res://texturas/r_tijera_n.png"])
	for par: Array in [["vagon_india", "vagon_india"], ["remolque_barbacoa", "barbacoa"], ["kebab", "kebab"]]:
		if jugadores.any(func(j): return int((j["cfg"].get("niv", {}) as Dictionary).get(par[0], 0)) > 0):
			l.append("res://modelos/r_%s.res" % par[1])
			tx.append_array(["res://texturas/r_%s_c.png" % par[1], "res://texturas/r_%s_n.png" % par[1]])
	for q: Dictionary in jugadores.map(func(j): return j["cfg"]) + rivales.map(func(v): return v["coche"]):
		var c := str(q.get("carroceria", ""))
		if Real_.FICHA.has(c):
			var suyas := ["res://modelos/fig_r_%s.res" % c]
			if l.size() < 40 and jugadores.any(func(j): return str(j["cfg"].get("carroceria", "")) == c):
				suyas.append("res://modelos/r_%s.res" % c)
				for t: String in ["res://texturas/r_%s_c.png" % c, "res://texturas/r_%s_n.png" % c]:
					if not tx.has(t) and ResourceLoader.exists(t):
						tx.append(t)
			for s: String in suyas:
				if not l.has(s):
					l.append(s)
	var r: Array = []
	if Datos.graficos_bajos:          # versión pequeña: la lee y la encoge otro núcleo, de una en una (que no se junten en memoria)
		for t: String in tx:
			Datos.adelanta(t)
			while not Datos.adelantada(t):
				await get_tree().process_frame
	else:
		l.append_array(tx)
	for s: String in l:
		if not ResourceLoader.exists(s) or ResourceLoader.load_threaded_request(s) != OK:
			continue
		while ResourceLoader.load_threaded_get_status(s) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await get_tree().process_frame
		r.append(ResourceLoader.load_threaded_get(s))
	return r


## La semilla de la carrera. En DAKAR PURO lleva dentro qué etapa toca: así la saben todos los móviles sin decir nada más
func _semilla_para(tipo: int) -> int:
	var q := int(OS.get_environment("PYC_SEMILLA")) if OS.get_environment("PYC_SEMILLA") != "" else randi()   # TODO-TESTEO
	if tipo == Clima.Tipo.DAKAR:
		var n: int = Terreno.Dakar.ETAPAS.size()
		q = q / n * n + Datos.dakar_etapa
	return q


func _elegir_clima(n: int) -> int:
	if OS.get_environment("PYC_CLIMA") != "":   # TODO-TESTEO
		return int(OS.get_environment("PYC_CLIMA"))
	if Datos.dakar_puro:          # en DAKAR PURO, una etapa detrás de otra
		return Clima.Tipo.DAKAR
	# de cada doce carreras, una es una etapa de DAKAR PURO; una es en la isla, otra en el circuito de neón, otra en la ruta al abismo, otra en Tintalba, otra en la tumba otra en el valle de la momia y otra en la isla de la gran ola otra en la recta de Aokawa y otra en la autopista de medianoche (y desde el taller se puede cambiar)
	if n % 12 == 11:
		return Clima.Tipo.DAKAR
	if n % 12 == 10:
		return Clima.Tipo.MEDIANOCHE
	if n % 12 == 9:
		return Clima.Tipo.RECTA
	if n % 12 == 8:
		return Clima.Tipo.MAREA
	if n % 12 == 7:
		return Clima.Tipo.MOMIA
	if n % 12 == 6:
		return Clima.Tipo.TUMBA
	if n % 12 == 1:
		return Clima.Tipo.RUTA
	if n % 12 == 4:
		return Clima.Tipo.CIUDAD
	if n % 12 == 3:
		return Clima.Tipo.COSTA
	if n % 12 == 5:
		return Clima.Tipo.NEON
	return _clima_desierto(n)


## Botón del taller: desierto (0), la isla (1), el circuito de neón (2), la ruta al abismo (3), Tintalba (4), la tumba (5), la momia (6), la gran ola (7), la recta (8) la autopista (9) o DAKAR PURO (10) para la carrera que viene
func _cambiar_pista(cual: int) -> void:
	if estado != Estado.GARAJE or _preparando or carrera == null:
		return
	if modo == "cliente":
		_avisar_garajes("La pista la elige quien ha creado la partida")
		return
	var tipo: int = [_clima_desierto(1), Clima.Tipo.COSTA, Clima.Tipo.NEON, Clima.Tipo.RUTA, Clima.Tipo.CIUDAD, Clima.Tipo.TUMBA, Clima.Tipo.MOMIA, Clima.Tipo.MAREA, Clima.Tipo.RECTA, Clima.Tipo.MEDIANOCHE, Clima.Tipo.DAKAR][cual]
	Datos.dakar_puro = cual == 10
	Datos.guardar()
	if modo == "host":
		_host_empezar(tipo)
	else:
		_preparar_local(tipo)


func _clima_desierto(n: int) -> int:
	if n == 0:
		return Clima.Tipo.DESPEJADO
	var r := randf()
	if r < 0.36:
		return Clima.Tipo.DESPEJADO
	if r < 0.6:
		return Clima.Tipo.VENDAVAL
	if r < 0.8:
		return Clima.Tipo.ARENA
	if r < 0.9:
		return Clima.Tipo.TORMENTA
	return Clima.Tipo.NOCHE


func _iniciar_carrera() -> void:
	estado = Estado.CARRERA
	Datos.fase("CARRERA %s · %d jugadores" % [carrera.clima.nombre(), carrera.jugadores_coches.size()])
	_esperando = false
	cargando.visible = false
	for v in vistas:
		v["sv"].disable_3d = false
		if v["garaje"]:
			v["garaje"].visible = false
		v["hud"].mostrar_carrera(true)
	carrera.empezar()
	if OS.get_environment("PYC_PUBLICO") != "" and carrera.publico and not carrera.publico.personas.is_empty():   # TODO-TESTEO: coche delante del público
		var per: Dictionary = carrera.publico.personas[int(OS.get_environment("PYC_PUBLICO")) % carrera.publico.personas.size()]
		var ac := carrera.terreno.a_carrera(per["pos"].x, per["pos"].z)
		for c: CocheSim in carrera.jugadores_coches:
			c.pos = carrera.terreno.punto(ac.x - 16.0, ac.y * 0.55)
			var hacia: Vector3 = per["pos"] - c.pos
			c.yaw = atan2(hacia.x, hacia.z) if OS.get_environment("PYC_ATROPELLO") != "" else carrera.terreno.ruta.rumbo(ac.x - 16.0) + signf(ac.y) * 0.5
			c._orientar()
	if OS.get_environment("PYC_DANO") != "":   # TODO-TESTEO: coche ya dañado para ver el panel
		for c: CocheSim in carrera.jugadores_coches:
			c.ruedas_dano = [0.2, 1.0, 0.5, 0.8]
			c.fuga = 0.3
			c.fuga_t = 30.0
			c.temp = 0.97
			c.garrafas = [20.0, 10.0, 5.0]
	var hay_tactil := unidos.has("tactil") or modo != "local"
	tactil.modo = "carrera" if hay_tactil and DisplayServer.is_touchscreen_available() else "oculto"
	if OS.get_environment("PYC_TACTIL") != "":   # TODO-TESTEO: ver los botones táctiles en el PC
		tactil.modo = "carrera"
	for v in vistas:
		v["hud"].con_tactil = tactil.modo == "carrera"
	for c: CocheSim in carrera.jugadores_coches:
		if not c.remoto:
			tactil.preparar(c)
			break


func _entrar_garaje() -> void:
	estado = Estado.GARAJE
	Datos.fase("TALLER")
	_listo_previo = false
	_calentar = 12        # unos cuadros con la carrera detrás (compila sus shaders) y luego se apaga
	for v in vistas:
		if v["garaje"]:
			v["garaje"].visible = true
			v["garaje"].listo = false
		v["hud"].mostrar_carrera(false)
	if OS.get_environment("PYC_DONAR") != "":   # TODO-TESTEO: "J:cantidad" dona al entrar al taller; "ver[:J]" abre la pantalla
		var pd := OS.get_environment("PYC_DONAR").split(":")
		get_tree().create_timer(2.0).timeout.connect(func():
			if vistas.is_empty() or vistas[0]["garaje"] == null or estado != Estado.GARAJE:
				return
			var gd: GarajeUI = vistas[0]["garaje"]
			if pd[0] == "ver":
				gd.abrir_donar()
				if pd.size() > 1:
					gd.donar_a = int(pd[1])
				return
			var antes := int(Datos.ranuras[gd.ranura_idx]["dinero"])
			_donar(gd, int(pd[0]), int(pd[1]))
			printerr("DONACION antes=%d despues=%d" % [antes, int(Datos.ranuras[gd.ranura_idx]["dinero"])]))
	if OS.get_environment("PYC_OFERTA") != "":   # TODO-TESTEO: "tipo:ref,tipo:ref" fuerza ofertas en la chatarrería
		var fo := OS.get_environment("PYC_OFERTA").split(",")
		for k in fo.size():
			var qo := fo[k].split(":")
			var fd: Dictionary = Datos.carroceria(qo[1]) if qo[0] == "carroceria" else (Datos.ruedas(qo[1]) if qo[0] == "ruedas" else Datos.nivel_def(qo[1]))
			Datos.chatarra[k] = {"tipo": qo[0], "ref": qo[1], "nombre": fd["nombre"], "precio": int(fd.get("precio", fd.get("base", 0))), "id": "p%d" % k, "vendido": ""}
	var ps := OS.get_environment("PYC_SECCION")   # TODO-TESTEO
	if ps != "":
		for v in vistas:
			if v["garaje"]:
				var q := ps.split(";")[0].split(":")
				v["garaje"].seccion = q[0]
				if q.size() > 1:
					v["garaje"].slot_abierto = int(q[1])
				if q.size() > 2:
					v["garaje"].sel = int(q[2])
	if _aviso_donacion != "":
		_avisar_garajes(_aviso_donacion)
		_aviso_donacion = ""
	# en el garaje se toca directamente en las pestañas y piezas
	tactil.modo = "oculto"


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
		lista.append({"cfg": r["coche"], "nombre": "J%d" % (i + 1), "dispositivo": j["dispositivo"], "remoto": false,
			"persistir": true})
	return lista


func _preparar_local(tipo_forzado: int) -> void:
	modo = "local"
	estado = Estado.CARGANDO
	menu.visible = false
	resultados.visible = false
	cargando.text = {Clima.Tipo.NEON: "Encendiendo el neón…", Clima.Tipo.COSTA: "Rumbo a la isla…", Clima.Tipo.RUTA: "Bajando al abismo…", Clima.Tipo.CIUDAD: "Mojando el pincel…", Clima.Tipo.TUMBA: "Abriendo la tumba…", Clima.Tipo.MOMIA: "Despertando a la momia…", Clima.Tipo.MAREA: "Se retira la mar…", Clima.Tipo.RECTA: "Cerrando la cochera…", Clima.Tipo.MEDIANOCHE: "Apagando las luces…", Clima.Tipo.DAKAR: "Etapa %d: %s…" % [Datos.dakar_etapa + 1, str(Terreno.Dakar.ETAPAS[Datos.dakar_etapa][1]).left(1) + str(Terreno.Dakar.ETAPAS[Datos.dakar_etapa][1]).substr(1).to_lower()]}.get(tipo_forzado, "Generando desierto…")
	cargando.visible = true
	tactil.modo = "oculto"
	await get_tree().process_frame
	await get_tree().process_frame
	var tipo := tipo_forzado if tipo_forzado >= 0 else _elegir_clima(Datos.carrera_num)
	if not await _nueva_carrera(_semilla_para(tipo), tipo, _jugadores_locales(), false):
		return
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
		printerr("FIN modo=%s lider=%s %.0fm J1=%dº" % [modo, carrera.clasificacion[0].nombre, carrera.clasificacion[0].progreso, carrera.jugadores_coches[0].puesto])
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
	Datos.generar_chatarra()
	Datos.carrera_num += 1
	var cobros := {}
	var es_etapa: bool = carrera.terreno.tumba != null and carrera.terreno.tumba.es_dakar
	if modo == "local":
		for i in carrera.jugadores_coches.size():
			var r: Dictionary = Datos.ranuras[Datos.jugadores[i]["ranura"]]
			cobros[i] = _cobrar(r, i, puestos[i])
	else:
		cobros[mi_indice] = _cobrar(Datos.ranuras[0], mi_indice, puestos[mi_indice])
		Red.enviar({"t": "fin", "puestos": puestos, "texto": txt, "mercado": Datos.mercado, "num": num_carrera})
	if es_etapa and carrera.terreno.tumba.etapa == Datos.dakar_etapa:          # corrida: la próxima vez, la siguiente
		Datos.dakar_etapa = (Datos.dakar_etapa + 1) % Terreno.Dakar.ETAPAS.size()
	Datos.guardar()
	_mostrar_resultados(txt, puestos, Datos.mercado, cobros)


func _cobrar(r: Dictionary, i: int, puesto: int) -> Dictionary:
	var c: CocheSim = carrera.jugadores_coches[i]
	var cb := Datos.cobro(r, puesto, carrera.n_coches, c.progreso * (0.35 if carrera.terreno.neon else (0.6 if carrera.terreno.costa or carrera.terreno.tumba != null and not carrera.terreno.tumba.es_momia else 1.0)), float(c.st.get("premio_k", 1.0)), int(c.billetes))
	if carrera.terreno.tumba != null and carrera.terreno.tumba.es_dakar:
		cb["controles"] = carrera.terreno.tumba.prima(c)
		cb["total"] = int(cb["total"]) + int((cb["controles"] as Array)[1])
	r["dinero"] = int(r["dinero"]) + int(cb["total"])
	return cb


func _tabla_resultados(n: int) -> String:
	var txt := "RESULTADOS · Carrera %d · %s\n\n" % [n, carrera.clima.nombre()]
	for i in mini(12, carrera.clasificacion.size()):
		var c: CocheSim = carrera.clasificacion[i]
		txt += "%3dº  %-28s %5d m   %3d km/h máx%s\n" % [i + 1, c.nombre, int(c.progreso), int(round(c.st["top_kmh"])),
			"   ◀ " + c.nombre if c.es_jugador else ""]
	return txt


func _mostrar_resultados(txt: String, puestos: Array, mercado: Array, cobros: Dictionary = {}) -> void:
	estado = Estado.RESULTADOS
	_res_t = 0.0
	l_res.text = txt
	mercado_vista = mercado
	var ui_r = resultados
	ui_r.titulo = "CARRERA %d · TERMINADA" % num_carrera
	ui_r.subtitulo = "%s  ·  %d coches" % [carrera.clima.nombre(), carrera.n_coches]
	var filas: Array = []
	var vistos := {}
	for i in mini(10, carrera.clasificacion.size()):
		var c: CocheSim = carrera.clasificacion[i]
		var ij := carrera.jugadores_coches.find(c)
		vistos[ij] = true
		filas.append({"pos": i + 1, "nombre": c.nombre, "metros": c.progreso, "llega": c.llegada, "kmh": c.st["top_kmh"], "jugador": ij,
			"color": Datos.COLORES[ij % Datos.COLORES.size()] if ij >= 0 else Color.WHITE})
	for ij in carrera.jugadores_coches.size():
		if not vistos.has(ij):
			var c2: CocheSim = carrera.jugadores_coches[ij]
			filas.append({"pos": int(puestos[ij]), "nombre": c2.nombre, "metros": c2.progreso, "llega": c2.llegada, "kmh": c2.st["top_kmh"], "jugador": ij,
				"color": Datos.COLORES[ij % Datos.COLORES.size()]})
	var tarjetas: Array = []
	for ij in cobros.keys():
		var cb: Dictionary = cobros[ij]
		var ranura: int = Datos.jugadores[ij]["ranura"] if modo == "local" else 0
		var c3: CocheSim = carrera.jugadores_coches[ij]
		tarjetas.append({"nombre": ("JUGADOR %d" % (ij + 1)) if modo == "local" else "TÚ", "puesto": int(puestos[ij]), "de": carrera.n_coches,
			"desglose": [["Premio por puesto", cb["base"]], ["Patrocinadores", cb["patrocinio"]], ["Prima de salida", cb["prima"]],
				["Por kilómetros", cb["kilometraje"]], ["Apuestas (top 10)", cb["apuestas"]]] + ([["Viajeros y ventas", cb["billetes"]]] if int(cb.get("billetes", 0)) > 0 else []) + ([cb["controles"]] if cb.has("controles") else []),
			"total": cb["total"], "saldo": int(Datos.ranuras[ranura]["dinero"]), "volcadas": c3.vueltas_dadas,
			"color": Datos.COLORES[ij % Datos.COLORES.size()]})
	ui_r.filas = filas
	ui_r.tarjetas = tarjetas
	ui_r.mercado = mercado
	# en local el taller se prepara al pulsar; online la siguiente carrera se genera de fondo y cada uno entra cuando quiere
	_prep_lista = modo == "local"
	_quiere_taller = false
	ui_r.listo = _prep_lista
	ui_r.mostrar()
	tactil.modo = "oculto"
	if modo == "host":
		get_tree().create_timer(1.5).timeout.connect(func():
			if estado == Estado.RESULTADOS and modo == "host" and not _preparando and not _prep_lista:
				_host_empezar())


## IR AL TALLER: cada jugador va cuando quiere (online, en cuanto su taller esté generado)
func _pulsar_taller() -> void:
	if estado != Estado.RESULTADOS:
		return
	if modo == "local":
		_preparar_local(-1)
	elif _prep_lista:
		resultados.visible = false
		_entrar_garaje()
	else:
		_quiere_taller = true
		resultados.esperando = true


# ------------------------------------------------------------------ modo online

func _online_crear(publica := false) -> void:
	if not Red.disponible():
		return
	modo = "host"
	mi_indice = 0
	orden = [1]
	espera = []
	info_red = {1: {"listo": false}}
	_sala_n = 0
	_sala_viejos = []
	Red.crear_sala()
	_mi_codigo = Red.codigo
	_publica = publica
	amigos.publicar(publica)
	_abrir_lobby()


func _online_unirse(cod: String) -> void:
	if not Red.disponible() or cod.strip_edges().length() < 4:
		menu_ui.avisar("Escribe el código de 4 letras")
		return
	# ya estás entrando en esa misma sala: no se vuelve a pedir (si no, el anfitrión te ve dos veces)
	if Red.activo and not Red.es_host and Red.codigo == cod.strip_edges().to_upper() and modo == "cliente":
		_abrir_lobby()
		return
	modo = "cliente"
	orden = []
	_noms_sala = []
	_espera_info = {}
	Red.unirse(cod)
	_abrir_lobby()


func _abrir_lobby() -> void:
	estado = Estado.LOBBY
	Datos.fase("SALA (%s)" % ("anfitrión" if modo == "host" else "uniéndose"))
	menu.visible = true
	menu_ui.ir("sala")
	tactil.modo = "oculto"
	_texto_lobby()


func _texto_lobby() -> void:
	if _prueba_online != "" and modo == "host":   # TODO-TESTEO
		printerr("LOBBY orden=", orden)
	if menu_ui == null or estado != Estado.LOBBY:
		return
	var jug: Array = []
	for i in orden.size():
		var id := int(orden[i])
		jug.append({"nom": _nombre_de(i), "tu": id == Red.mi_id, "anf": id == 1, "vieja": i in _sala_viejos, "id": id})
	menu_ui.sala = {"codigo": Red.codigo, "host": modo == "host", "publica": _publica and modo == "host", "jug": jug, "max": Red.MAX_JUGADORES, "coches": _sala_n,
		"puede": (orden.size() >= 2 or _prueba_online != "") and not (orden.size() > 4 and not _sala_viejos.is_empty()), "txt": l_online.text, "espera": _espera_info}


## Nombre del jugador i de la sala
func _nombre_de(i: int) -> String:
	if i < orden.size() and int(orden[i]) == Red.mi_id:
		return amigos.nombre
	var n := ""
	if modo == "host" and i < orden.size():
		n = str(info_red.get(orden[i], {}).get("nom", ""))
	elif i < _noms_sala.size():
		n = str(_noms_sala[i])
	n = Amigos.limpio(n)
	return n if n != "" else "J%d" % (i + 1)


func _nombres() -> Array:
	var l: Array = []
	for i in orden.size():
		l.append(_nombre_de(i))
	return l


## Lo que estoy haciendo, para los amigos y para quien busca partidas
func _que_hago() -> Dictionary:
	var est: String = {Estado.HISTORIA: "EN LA HISTORIA", Estado.MENU: "EN EL MENÚ", Estado.LOBBY: "EN LA SALA", Estado.CARGANDO: "EN EL TALLER", Estado.GARAJE: "EN EL TALLER", Estado.CARRERA: "EN CARRERA", Estado.RESULTADOS: "RESULTADOS"}.get(estado, "")
	var d := {"est": est, "v": VERSION, "sala": "", "coches": _sala_n if _sala_n > 0 else Datos.n_coches()}
	if not Red.activo or modo == "local":
		return d
	if historia != null:
		return d.merged({"sala": Red.codigo, "nom": amigos.nombre, "n": 1 + historia.gente.size(), "max": Red.MAX_JUGADORES}, true)
	d["sala"] = Red.codigo
	d["nom"] = _nombre_de(0) if not orden.is_empty() else ""
	d["n"] = maxi(_vivos(), int(_espera_info.get("n", 1)))
	d["max"] = Red.MAX_JUGADORES
	if carrera != null and is_instance_valid(carrera) and carrera.clima != null and estado != Estado.LOBBY:
		d["mapa"] = str(Clima.NOMBRES[carrera.clima.tipo])
		if estado == Estado.CARRERA:
			d["queda"] = int(carrera.restante())
	return d


## Gente que hay de verdad en la sala, contando a los que esperan
func _vivos() -> int:
	var n := espera.size() if modo == "host" else 0
	for id in orden:
		if not info_red.get(id, {}).get("fuera", false):
			n += 1
	return n


## Anfitrión, con la partida en marcha: los nuevos entran en la carrera siguiente. Si estamos en el taller, se prepara otra ya con ellos.
func _atender_espera(dt: float) -> void:
	if modo != "host" or espera.is_empty() or estado == Estado.LOBBY or historia != null:
		return
	_espera_t -= dt
	if _espera_t > 0.0:
		return
	_espera_t = 2.5
	if estado in [Estado.GARAJE, Estado.RESULTADOS] and not _preparando and carrera != null and (estado == Estado.GARAJE or _prep_lista):
		for id in espera:
			if info_red.has(id) and info_red[id].has("cfg"):
				_host_empezar(carrera.clima.tipo)
				return
	var d := _que_hago()
	d.erase("sala")
	d["t"] = "espera"
	d["noms"] = _nombres()
	for id in espera:
		Red.enviar(d, id)


## Pedir amistad a alguien de la sala (va por la propia sala, sin enseñar códigos a los demás)
func _amigo_en_sala(id: int, nom: String) -> void:
	var d: Dictionary = {"t": "amistad", "para": id, "d": amigos.pedir_en_sala(nom)}
	if modo == "host":
		Red.enviar(d, id)
	else:
		Red.enviar(d, 1)
	menu_ui.avisar("Petición enviada a %s" % nom)


var _sala_n := 0               # coches que habrá: manda el móvil más justo de la sala
var _sala_viejos: Array = []   # puestos de los que llevan otra versión del juego


## Coches con los que puede el aparato más flojo de los que están en la sala
func _coches_sala() -> int:
	var n: int = Datos.n_coches()
	for id in orden:
		if id != Red.mi_id and not info_red.get(id, {}).get("fuera", false):
			n = mini(n, int(info_red.get(id, {}).get("n", 100)))
	return clampi(n, 12, 100)


## Anfitrión: cómo queda la sala, para que lo vean todos
func _contar_sala() -> void:
	if modo != "host" or estado != Estado.LOBBY:
		return
	_sala_n = _coches_sala()
	_sala_viejos = []
	for i in orden.size():
		var inf: Dictionary = info_red.get(orden[i], {})
		if orden[i] != Red.mi_id and inf.has("v") and int(inf["v"]) != VERSION:
			_sala_viejos.append(i)
	Red.enviar({"t": "lobby", "orden": orden, "n": _sala_n, "viejos": _sala_viejos, "noms": _nombres()})
	_texto_lobby()


func _mis_datos() -> Dictionary:
	return {"cfg": Datos.ranuras[0]["coche"], "n": Datos.n_coches(), "v": VERSION, "nom": amigos.nombre}


func _on_red_conectado(id: int) -> void:
	if historia != null and modo == "host":
		Red.enviar({"t": "es_historia"}, id)
		return
	if modo == "host":
		if _vivos() >= Red.MAX_JUGADORES:
			Red.enviar({"t": "ocupada"}, id)
			return
		if estado != Estado.LOBBY:          # con la partida en marcha: espera a la siguiente
			espera.append(id)
			info_red[id] = {"listo": false}
			_espera_t = 1.0
			return
		orden.append(id)
		info_red[id] = {"listo": false}
		_contar_sala()
	elif modo == "cliente" and id == 1:
		Red.enviar(_mis_datos().merged({"t": "hola"}), 1)
		l_online.text = "¡Conectado! Esperando a que el anfitrión empiece"
		_texto_lobby()


func _on_red_desconectado(id: int) -> void:
	if historia != null and modo == "host":
		historia.red_fuera(id)
		return
	if modo == "host":
		if espera.has(id):
			espera.erase(id)
			info_red.erase(id)
		elif estado == Estado.LOBBY:
			orden.erase(id)
			info_red.erase(id)
			_contar_sala()
		else:
			info_red[id] = {"listo": true, "fuera": true}   # su coche se queda parado
			_comprobar_listos()
	elif modo == "cliente" and id == 1:
		Red.cerrar()
		_ir_menu()
		menu_ui.avisar("Se cortó la conexión con el anfitrión")


func _on_red_mensaje(de: int, d: Dictionary) -> void:
	var t: String = d.get("t", "")
	if t == "es_historia":          # la sala es de un viaje: se pide sitio
		if modo == "cliente" and historia == null:
			l_online.text = "Entrando en el viaje…"
			_texto_lobby()
			Red.enviar({"t": "hi", "q": "quiero", "disp": Red.disp, "nom": amigos.nombre}, 1)
		return
	if t == "historia":
		if modo == "cliente" and historia == null:
			_historia("cliente", d)
		return
	if historia != null:
		if t == "hi":
			historia.red_mensaje(de, d)
		return
	match t:
		"hola":
			if modo == "host" and info_red.has(de):
				info_red[de]["cfg"] = Datos.normalizar(d["cfg"])
				info_red[de]["n"] = int(d.get("n", 100))
				info_red[de]["v"] = int(d.get("v", 0))
				info_red[de]["nom"] = Amigos.limpio(str(d.get("nom", "")))
				_contar_sala()
		"lobby":
			if modo != "cliente" or estado != Estado.LOBBY:
				return
			_espera_info = {}
			_noms_sala = d.get("noms", [])
			orden = d["orden"]
			mi_indice = orden.find(Red.mi_id)
			_sala_n = int(d.get("n", 0))
			_sala_viejos = d.get("viejos", [])
			_texto_lobby()
		"espera":
			if modo == "cliente" and estado == Estado.LOBBY:
				_espera_info = d
				_texto_lobby()
		"amistad":
			if modo == "host" and int(d.get("para", 0)) != Red.mi_id:
				if int(d["para"]) in orden:
					Red.enviar(d, int(d["para"]))
			elif d.get("d") is Dictionary:
				amigos.solicitud(d["d"])
		"ocupada":
			Red.cerrar()
			_ir_menu()
			menu_ui.avisar("Esa sala está llena")
		"preparar":
			if modo == "cliente":
				_on_preparar(d)
		"listo":
			if modo == "host" and info_red.has(de):
				info_red[de]["listo"] = bool(d["v"])
				info_red[de]["n"] = int(d.get("n", info_red[de].get("n", 100)))
				info_red[de]["cfg"] = Datos.normalizar(d["cfg"])
				var i := orden.find(de)
				if carrera and i >= 0:
					carrera.actualizar_jugador(i, info_red[de]["cfg"])
				_comprobar_listos()
		"empezar":
			if modo == "cliente":
				_on_empezar(d)
		"disparo":
			if modo == "host" and carrera:
				var dd: Dictionary = d["d"]
				carrera.en_llano(carrera.armas.crear.bind(dd))
		"arma_fx":
			if modo == "cliente" and carrera:
				if d["op"] == "crear":
					carrera.en_llano(carrera.armas.crear.bind(d["d"]))
				elif d["op"] == "quita":
					carrera.armas.quita_visual(int(d["oid"]))
				else:
					carrera.en_llano(carrera.armas.boom_visual.bind(int(d["oid"]), d["p"], bool(d["g"])))
		"golpe":
			if carrera:
				var yo_c: CocheSim = carrera.jugadores_coches[mi_indice]
				carrera.en_llano(yo_c.recibir.bind(d["e"], d["x"]))
		"pide_chatarra":
			if modo == "host":
				var o := _oferta(str(d["id"]))
				var i_j := orden.find(de)
				if not o.is_empty() and o["vendido"] == "" and i_j >= 0:
					o["vendido"] = "J%d" % (i_j + 1)
					Red.enviar({"t": "chatarra_ok", "id": o["id"]}, de)
					Red.enviar({"t": "chatarra", "lista": Datos.chatarra})
					Datos.guardar()
				else:
					Red.enviar({"t": "chatarra_no"}, de)
		"chatarra":
			if modo == "cliente":
				Datos.chatarra = d["lista"]
		"chatarra_ok":
			_cobrar_chatarra(Datos.ranuras[0], str(d["id"]), "")
		"donar":
			if modo == "host":
				_repartir_donacion(de, d)
		"donacion":
			if modo == "cliente" and de == 1:
				_recibir_dinero(int(d["de"]), int(d["n"]))
				Red.enviar({"t": "dona_fin", "id": d["id"], "ok": true, "para": d["para"]}, 1)
		"dona_fin":
			if modo == "host" and int(d["para"]) != Red.mi_id:
				Red.enviar(d, int(d["para"]))
			else:
				_cerrar_donacion(str(d["id"]), bool(d["ok"]))
		"chatarra_no":
			_avisar_garajes("¡Se te han adelantado! Ya está vendido")
		"rayo":
			if modo == "cliente" and carrera:
				carrera.clima.rayo_en(d["p"], [carrera.jugadores_coches[mi_indice]])
		"fin":
			if modo == "cliente" and carrera:
				carrera.terminar_remoto()
				var puestos: Array = d["puestos"]
				for i in puestos.size():
					carrera.jugadores_coches[i].puesto = puestos[i]
				var cb := _cobrar(Datos.ranuras[0], mi_indice, puestos[mi_indice])
				Datos.guardar()
				_mostrar_resultados(d["texto"], puestos, d["mercado"], {mi_indice: cb})


## Anfitrión: prepara la siguiente carrera y la manda a todos
func _host_empezar(tipo_forzado := -1) -> void:
	if modo != "host":
		return
	info_red[1] = {"listo": false, "cfg": Datos.ranuras[0]["coche"]}
	# los que se fueron dejan el sitio y entran los que estaban esperando
	if estado != Estado.LOBBY:
		for id in orden.duplicate():
			if info_red.get(id, {}).get("fuera", false):
				orden.erase(id)
				info_red.erase(id)
		orden = orden.duplicate()
		for id in espera.duplicate():
			if orden.size() < Red.MAX_JUGADORES and info_red.get(id, {}).has("cfg"):
				orden.append(id)
				espera.erase(id)
	var coches: Array = []
	for id in orden:
		var inf: Dictionary = info_red.get(id, {})
		coches.append({"cfg": inf.get("cfg", Datos.coche_nuevo()), "nom": _nombre_de(coches.size())})
	var tipo_n: int = tipo_forzado if tipo_forzado >= 0 else _elegir_clima(Datos.carrera_num)
	var d := {"t": "preparar", "semilla": _semilla_para(tipo_n), "tipo": tipo_n, "orden": orden,
		"coches": coches, "rivales": Datos.rivales, "num": Datos.carrera_num + 1, "mercado": Datos.mercado,
		"chatarra": Datos.chatarra, "n": _coches_sala()}
	Red.enviar(d)
	_on_preparar(d)


func _on_preparar(d: Dictionary) -> void:
	printerr("RED preparar recibido modo=%s jugadores=%d rivales=%d" % [modo, (d["orden"] as Array).size(), (d.get("rivales", []) as Array).size()])
	var de_fondo := estado == Estado.RESULTADOS and resultados.visible
	_preparando = true
	_prep_gen += 1
	var gen := _prep_gen
	if _montando != null:
		_montando.cancelada = true
	_espera_info = {}
	lobby.visible = false
	menu.visible = false
	if not de_fondo:
		estado = Estado.CARGANDO
		resultados.visible = false
		cargando.text = "Generando desierto…"
		cargando.visible = true
	tactil.modo = "oculto"
	_noms_sala = (d["coches"] as Array).map(func(co): return co.get("nom", ""))
	orden = d["orden"]
	_n_coches_red = int(d.get("n", 100))
	mi_indice = orden.find(Red.mi_id)
	num_carrera = int(d["num"])
	mercado_vista = d["mercado"]
	await get_tree().process_frame
	await get_tree().process_frame
	if gen != _prep_gen or not Red.activo:          # ha llegado otra más nueva (o nos hemos ido): esta ya no vale
		return
	var jugadores: Array = []
	for i in orden.size():
		var propio: bool = i == mi_indice
		var co: Dictionary = d["coches"][i]
		jugadores.append({
			"cfg": Datos.ranuras[0]["coche"] if propio else Datos.normalizar(co["cfg"]),
			"nombre": Amigos.limpio(str(co.get("nom", ""))) if Amigos.limpio(str(co.get("nom", ""))) != "" else "J%d" % (i + 1),
			"dispositivo": ("bot" if _prueba_online != "" else "todos") if propio else "",
			"remoto": not propio, "persistir": propio})
	if modo == "cliente":
		Datos.chatarra = d.get("chatarra", [])
	for id in orden:
		if info_red.has(id):
			info_red[id]["listo"] = info_red[id].get("fuera", false)
	if not await _nueva_carrera(int(d["semilla"]), int(d["tipo"]), jugadores, false, d["rivales"] if modo == "cliente" else []):
		return          # la preparación más nueva es la que sigue
	_crear_vistas([mi_indice], 1)
	cargando.visible = false
	_preparando = false
	_prep_lista = true
	if de_fondo and not _quiere_taller and estado == Estado.RESULTADOS:
		resultados.listo = true      # se queda viendo los resultados hasta que pulse IR AL TALLER
		return
	resultados.visible = false
	_entrar_garaje()


# ------------------------------------------------------------------ chatarrería (compartida)

func _oferta(oid: String) -> Dictionary:
	for o in Datos.chatarra:
		if o["id"] == oid:
			return o
	return {}


func _pedir_chatarra(g: GarajeUI, oid: String) -> void:
	var o := _oferta(oid)
	if o.is_empty() or o["vendido"] != "":
		g._avisar("Ya está vendido")
		return
	if modo == "cliente":
		Red.enviar({"t": "pide_chatarra", "id": oid}, 1)
		g._avisar("Comprando…")
		return
	_cobrar_chatarra(Datos.ranuras[g.ranura_idx], oid, "J%d" % (g.jugador + 1))
	if modo == "host":
		Red.enviar({"t": "chatarra", "lista": Datos.chatarra})


func _cobrar_chatarra(ranura: Dictionary, oid: String, quien: String) -> void:
	var o := _oferta(oid)
	if o.is_empty():
		return
	var p_tuyo := Datos.precio_chatarra(ranura, int(o["precio"]))
	if int(ranura["dinero"]) < p_tuyo:
		_avisar_garajes("No te llega la pasta")
		return
	ranura["dinero"] = int(ranura["dinero"]) - p_tuyo
	if quien != "":
		o["vendido"] = quien
	elif o["vendido"] == "":
		o["vendido"] = "tú"
	var txt := Datos.entregar_chatarra(ranura, o)
	Datos.guardar()
	for v in vistas:
		if v["garaje"] and Datos.ranuras[v["garaje"].ranura_idx] == ranura:
			v["garaje"]._hecho("¡Comprado! " + txt)


# ------------------------------------------------------------------ donar dinero a otro jugador

const ESPERA_DONACION := 10.0   # s sin confirmación (se fue, o tiene una versión vieja): se devuelve el dinero
var _donaciones := {}           # id → {"n": euros, "a": índice, "t": segundos que quedan}
var _aviso_donacion := ""       # donación recibida fuera del taller: se avisa al entrar


func _donar(g: GarajeUI, a: int, cant: int) -> void:
	var r: Dictionary = Datos.ranuras[g.ranura_idx]
	if cant <= 0 or a == g.jugador or int(r["dinero"]) < cant:
		g._avisar("No te llega la pasta")
		return
	if modo == "local":
		if a < 0 or a >= Datos.jugadores.size():
			return
		r["dinero"] = int(r["dinero"]) - cant
		var otro: int = Datos.jugadores[a]["ranura"]
		Datos.ranuras[otro]["dinero"] = int(Datos.ranuras[otro]["dinero"]) + cant
		Datos.guardar()
		g._avisar("Has dado %d € a J%d" % [cant, a + 1])
		for v in vistas:
			if v["garaje"] and v["garaje"].jugador == a:
				v["garaje"]._avisar("¡J%d te ha dado %d €!" % [g.jugador + 1, cant])
		return
	r["dinero"] = int(r["dinero"]) - cant
	Datos.guardar()
	var id := "%d_%d" % [Red.mi_id, Time.get_ticks_usec()]
	_donaciones[id] = {"n": cant, "a": a, "t": ESPERA_DONACION}
	g._avisar("Mandando %d € a J%d…" % [cant, a + 1])
	var d := {"t": "donar", "id": id, "a": a, "n": cant}
	if modo == "host":
		_repartir_donacion(Red.mi_id, d)
	else:
		Red.enviar(d, 1)


## Anfitrión: hace de cartero (los móviles solo están conectados con él)
func _repartir_donacion(de: int, d: Dictionary) -> void:
	var a := int(d.get("a", -1))
	var i_de := orden.find(de)
	var cant := int(d.get("n", 0))
	if a < 0 or a >= orden.size() or i_de < 0 or a == i_de or cant <= 0 or info_red.get(orden[a], {}).get("fuera", false):
		_responder_donacion(de, str(d.get("id", "")), false)
	elif int(orden[a]) == Red.mi_id:
		_recibir_dinero(i_de, cant)
		_responder_donacion(de, str(d["id"]), true)
	else:
		Red.enviar({"t": "donacion", "id": d["id"], "de": i_de, "para": de, "n": cant}, int(orden[a]))


func _responder_donacion(a: int, id: String, bien: bool) -> void:
	if a == Red.mi_id:
		_cerrar_donacion(id, bien)
	else:
		Red.enviar({"t": "dona_fin", "id": id, "ok": bien, "para": a}, a)


func _recibir_dinero(de_i: int, cant: int) -> void:
	Datos.ranuras[0]["dinero"] = int(Datos.ranuras[0]["dinero"]) + cant
	Datos.guardar()
	var txt := "¡%s te ha dado %d €!" % [_nombre_de(de_i), cant]
	if _prueba_online != "":   # TODO-TESTEO
		printerr("DONACION recibida: ", txt)
	if estado == Estado.GARAJE:
		_avisar_garajes(txt)
	else:
		_aviso_donacion = txt
		if resultados.visible:
			for tj in resultados.tarjetas:
				tj["saldo"] = int(Datos.ranuras[0]["dinero"])


## Mi donación ha llegado (bien) o no (se devuelve)
func _cerrar_donacion(id: String, bien: bool) -> void:
	if not _donaciones.has(id):
		return
	var dn: Dictionary = _donaciones[id]
	_donaciones.erase(id)
	var txt := "%s ha recibido tus %d €" % [_nombre_de(int(dn["a"])), int(dn["n"])]
	if not bien:
		Datos.ranuras[0]["dinero"] = int(Datos.ranuras[0]["dinero"]) + int(dn["n"])
		Datos.guardar()
		txt = "No le ha llegado a %s: te devuelvo %d €" % [_nombre_de(int(dn["a"])), int(dn["n"])]
	if _prueba_online != "":   # TODO-TESTEO
		printerr("DONACION cerrada: ", txt)
	if estado == Estado.GARAJE:
		_avisar_garajes(txt)
	elif not bien:
		_aviso_donacion = txt


func _donaciones_pendientes(dt: float) -> void:
	for id in _donaciones.keys():
		_donaciones[id]["t"] = float(_donaciones[id]["t"]) - dt
		if float(_donaciones[id]["t"]) <= 0.0:
			_cerrar_donacion(id, false)


func _avisar_garajes(t: String) -> void:
	for v in vistas:
		if v["garaje"]:
			v["garaje"]._avisar(t)


func _enviar_listo(v: bool) -> void:
	var dat := _mis_datos()
	if modo == "host":
		info_red[1] = {"listo": v, "cfg": dat["cfg"]}
		_comprobar_listos()
	else:
		dat.erase("v")          # en este mensaje «v» es si está listo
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
		coches.append({"cfg": inf.get("cfg", Datos.coche_nuevo())})
	var d := {"t": "empezar", "coches": coches}
	Red.enviar(d)
	_on_empezar(d)


func _on_empezar(d: Dictionary) -> void:
	if carrera == null:
		return
	for i in orden.size():
		if i != mi_indice:
			carrera.actualizar_jugador(i, Datos.normalizar(d["coches"][i]["cfg"]))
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
		sv.scaling_3d_scale = ((0.7 if movil else 1.0) if n <= 2 else (0.6 if movil else 0.8)) * (0.8 if Datos.graficos_bajos else 1.0)
		# antialiasing: en las GPU de móvil el MSAA x2 es casi gratis y quita los dientes de sierra
		sv.msaa_3d = Viewport.MSAA_2X if (movil or n > 2) else Viewport.MSAA_4X
		if Datos.compatible:
			# lo más básico: sin MSAA ni reescalado (en algunas gráficas el búfer intermedio sale gris)
			sv.msaa_3d = Viewport.MSAA_DISABLED
			sv.scaling_3d_scale = 1.0
			sv.use_hdr_2d = false
		cont.add_child(sv)
		var cam := Camera3D.new()
		cam.fov = 70.0
		cam.far = 1900.0
		if Datos.compatible:
			cam.near = 0.15        # más precisión de profundidad en móviles con búfer de 16 bits
			cam.far = 1200.0
		cam.near = 0.15
		if carrera != null and carrera.terreno.tumba != null and carrera.terreno.tumba.es_momia:          # la ciudad, el templo y las pirámides se ven de lejos
			cam.near = 0.25
			cam.far = 2700.0 if not carrera.terreno.tumba.es_dakar else 4600.0 if not Datos.graficos_bajos else 3200.0
		if carrera != null and carrera.terreno.costa:          # la isla se ve entera
			cam.near = 0.25
			cam.far = 5200.0 if not Datos.graficos_bajos else 3600.0
			if Terreno.Costa.cual == 1:          # cada jugador con su luz: uno puede ir por la playa y otro bajo tierra
				cam.environment = Terreno.Costa.Abismo.entorno()
		cam.cull_mask = 0x3FF | (1 << (10 + i)) | Carrera.CAPAS_HUMANOS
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
				carrera.actualizar_jugador(j, Datos.ranuras[garaje.ranura_idx]["coche"]))
			garaje.pide_chatarra.connect(func(oid): _pedir_chatarra(garaje, oid))
			garaje.dona.connect(func(a, cant): _donar(garaje, a, cant))
			garaje.puede_mapa = modo != "cliente"
			garaje.pide_pista.connect(func(n2): _cambiar_pista.call_deferred(n2))
			for k in carrera.jugadores_coches.size():
				if k != idx:
					garaje.destinos.append(k)
			if modo != "local":
				garaje.noms = _nombres()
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
		if carrera.ambiente != null and coche != null:
			carrera.ambiente.rayas_en(cam, 1 << (10 + i))
		if coche != null:
			carrera.capas_vista[coche] = 1 << (10 + i)
		vistas.append({"cont": cont, "sv": sv, "cam": cam, "hud": hud, "garaje": garaje, "coche": coche,
			"parts": parts, "cam_pos": Vector3.ZERO, "nueva": true})
	var seguidos: Array = []
	for v in vistas:
		seguidos.append(v["coche"])
	carrera.configurar_marcadores(seguidos)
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

var _perf_t := 0.0


## Tu coche dando vueltas detrás del menú, la sala y la carga. En el resto de pantallas no gasta nada
func _mover_escaparate(dt: float) -> void:
	escaparate.visible = estado in [Estado.MENU, Estado.LOBBY, Estado.CARGANDO]
	if not escaparate.visible:
		return
	_escap_t -= dt
	if _escap_t <= 0.0:
		_escap_t = 1.0
		escaparate.poner(Datos.ranuras[0]["coche"])
	match estado:
		Estado.MENU:
			escaparate.hueco_rel = Rect2(0.37, 0.16, 0.34, 0.64)
		Estado.LOBBY:
			escaparate.hueco_rel = Rect2(0.62, 0.16, 0.36, 0.66)
		_:
			escaparate.hueco_rel = Rect2(0.25, 0.14, 0.5, 0.6)


func _process(dt: float) -> void:
	_lan_menu(dt)
	_atender_espera(dt)
	if cargando.visible:
		_cargando_k = lerpf(_cargando_k, _montando.progreso if _montando != null and _montando.is_inside_tree() else historia.ca.progreso if historia != null and historia.ca != null else (1.0 if carrera != null else 0.02), 1.0 - exp(-6.0 * dt))
		cargando.text = cargando.text.get_slice("   ", 0) + "   %d %%" % int(_cargando_k * 100.0)
	else:
		_cargando_k = 0.0
	var hago := "%d %s %d %d" % [estado, Red.codigo if Red.activo else "", orden.size() + espera.size(), carrera.clima.tipo if carrera != null and carrera.clima != null else -1]
	if hago != _contado:
		_contado = hago
		amigos.contar()
	_donaciones_pendientes(dt)
	if OS.get_environment("PYC_PERF") != "" and estado == Estado.CARRERA:   # TODO-TESTEO
		_perf_t += dt
		if _perf_t > 2.0:
			_perf_t = 0.0
			printerr("RENDER fps=%d draws=%d prims=%d objs=%d" % [Engine.get_frames_per_second(),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)])
	_maquetar()
	if _ver_mem:   # TODO-TESTEO: PYC_MEM=1 apunta la memoria cada segundo
		_ver_mem_t -= dt
		if _ver_mem_t <= 0.0:
			_ver_mem_t = 1.0
			printerr("MEM estado=%s fijo=%d texturas=%d mallas=%d MB fps=%d" % [Estado.keys()[estado], OS.get_static_memory_usage() / 1048576, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576, Engine.get_frames_per_second()])
			if estado == Estado.CARRERA and OS.get_environment("PYC_MEM") == "2":
				OS.set_environment("PYC_MEM", "1")
				var us: Array = []
				for q in DirAccess.get_files_at("res://texturas"):
					if q.ends_with(".import") and ResourceLoader.has_cached("res://texturas/" + q.trim_suffix(".import")):
						var tt: Texture2D = load("res://texturas/" + q.trim_suffix(".import"))
						us.append([tt.get_width() * tt.get_height() * 5.33 / 1048576.0, tt.get_size(), q])
				us.sort_custom(func(x, y): return x[0] > y[0])
				printerr("TEX sombras ", ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/size"), " ", us)
	if menu_ui and estado == Estado.MENU and l_online.text != _ultimo_online:
		_ultimo_online = l_online.text
		menu_ui.online_txt = l_online.text
	_colocar_vistas()
	_mover_escaparate(dt)
	if estado == Estado.HISTORIA:
		return
	match estado:
		Estado.MENU:
			_menu_entrada()
		Estado.LOBBY:
			if modo == "host" and _prueba_online != "" and orden.size() >= int(OS.get_environment("PYC_JUGADORES") if OS.get_environment("PYC_JUGADORES") != "" else "2"):   # TODO-TESTEO
				_host_empezar()
		Estado.GARAJE:
			if _calentar > 0:
				_calentar -= 1
				if _calentar == 0:
					for v in vistas:
						v["sv"].disable_3d = true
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
					g.listo = OS.get_environment("PYC_DONAR") == ""
				if g.listo != _listo_previo:
					_listo_previo = g.listo
					_enviar_listo(g.listo)
		Estado.CARRERA:
			_red_t -= dt
			if _red_t <= 0.0:
				if modo == "host":
					_red_t = 1.0 / (15.0 if orden.size() <= 4 else 12.0)          # con 5 o 6, el anfitrión sube bastante más
					Red.enviar_snapshot(carrera.empaquetar())
				elif modo == "cliente":
					_red_t = 1.0 / 20.0
					Red.enviar_coche(carrera.empaquetar_propio())
		Estado.RESULTADOS:
			_res_t += dt
			var sigue := (_prueba != "" or _prueba_online != "") and _res_t > 3.0
			if _res_t > 1.0 and not _quiere_taller:
				if modo == "local":
					for j in Datos.jugadores:
						if Entrada.pulsado(j["dispositivo"], "aceptar"):
							sigue = true
				elif Entrada.pulsado("todos", "aceptar"):
					sigue = true
			if _res_t > 25.0 and modo == "local":
				sigue = true
			if sigue and not _quiere_taller:
				_pulsar_taller()
	_camaras(dt)
	if extra and carrera and estado == Estado.CARRERA:
		var t := "CLASIFICACIÓN\n"
		for i in mini(10, carrera.clasificacion.size()):
			var c: CocheSim = carrera.clasificacion[i]
			t += "%2dº %s\n" % [i + 1, c.nombre]
		l_extra.text = t
	_capturar(dt)


func _menu_entrada() -> void:
	if menu_ui.pagina != "inicio" or menu_ui.escribiendo():
		return
	for dev in Entrada.DISPOSITIVOS:
		if Entrada.pulsado(dev, "aceptar"):
			if unidos.has(dev):
				_empezar_partida()
				return
			elif unidos.size() < 4:
				unidos.append(dev)
				_texto_menu()
		if Entrada.pulsado(dev, "atras") and unidos.has(dev):
			unidos.erase(dev)
			_texto_menu()


func _input(ev: InputEvent) -> void:
	_lan_cancelar(ev)
	# toques y clics en el garaje: se mandan a la vista donde caen
	# (al soltar sin arrastrar es un toque; arrastrando se desplaza la lista)
	if estado == Estado.GARAJE and ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed:
			_garaje_toque = -1
			for i in vistas.size():
				var v: Dictionary = vistas[i]
				var cont: SubViewportContainer = v["cont"]
				var r := Rect2(cont.position, cont.size)
				if v["garaje"] and r.has_point(ev.position) and r.size.x > 1.0:
					_garaje_toque = i
					var g: GarajeUI = v["garaje"]
					g.tocar((ev.position - cont.position) / r.size * g.size)
		elif _garaje_toque >= 0 and _garaje_toque < vistas.size():
			var v2: Dictionary = vistas[_garaje_toque]
			var c2: SubViewportContainer = v2["cont"]
			var g2: GarajeUI = v2["garaje"]
			g2.soltar((ev.position - c2.position) / c2.size * g2.size)
			_garaje_toque = -1
	if estado == Estado.GARAJE and ev is InputEventMouseMotion and _garaje_toque >= 0 and _garaje_toque < vistas.size():
		var v3: Dictionary = vistas[_garaje_toque]
		var c3: SubViewportContainer = v3["cont"]
		var g3: GarajeUI = v3["garaje"]
		g3.mover((ev.position - c3.position) / c3.size * g3.size)
	if estado == Estado.CARRERA and ev is InputEventMouseMotion and ev.device != InputEvent.DEVICE_ID_EMULATION and ev.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT) != 0:
		_raton_giro.append([ev.position, ev.relative])
	if estado == Estado.CARRERA and ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		for v in vistas:
			var cont2: SubViewportContainer = v["cont"]
			var r2 := Rect2(cont2.position, cont2.size)
			if v["coche"] and not v["coche"].remoto and r2.has_point(ev.position) and r2.size.x > 1.0:
				var h: Hud = v["hud"]
				if h.rect_ruedas.has_point((ev.position - cont2.position) / r2.size * h.size):
					v["coche"].pide_ruedas = true


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and (ev.keycode == KEY_ESCAPE or ev.keycode == KEY_BACK):
		if estado == Estado.MENU:
			get_tree().quit()
		elif estado == Estado.HISTORIA:
			pass          # lo atiende el propio viaje (abre su menú)
		elif estado != Estado.CARGANDO:
			if modo != "local":
				Red.cerrar()
			_ir_menu()


## Dentro de la torre la cámara va por el mismo recorrido que el coche, unos metros por detrás: ni se mete en los muros ni se cae de piso.
## Devuelve su sitio y hacia dónde mira (y = arriba, z = delante)
func _camara_torre(v: Dictionary, c: CocheSim, atras: float, alto: float, dt: float) -> Transform3D:
	var tt: Dictionary = carrera.terreno.torre
	var zt := c.avance - float(tt["M"])
	# el metro del recorrido puede dar un saltito al cambiar de tramo: la cámara lo reparte
	var sube := c.via >= 0 and Torre.via_nombre(c.via) == "montacargas"
	if v.has("rz") and float(v.get("rk", 0.0)) > 0.0 and not sube and not bool(v.get("rsube", false)):
		var salto := zt - (float(v["rz"]) + float(v["rv"]) * dt)
		v["rv"] = lerpf(float(v["rv"]), (zt - float(v["rzt"])) / maxf(dt, 0.001) if absf(zt - float(v["rzt"])) < 6.0 else float(v["rv"]), 0.3)
		v["rzt"] = zt
		zt = zt - salto * exp(-7.0 * dt) if absf(salto) < 30.0 else zt
	else:
		v["rv"] = c.vf
		v["rzt"] = zt
	v["rz"] = zt
	v["rsube"] = sube
	var aqui := Torre.marco_cam(tt, zt)
	if sube:
		aqui = CocheSim.Vias.marco(tt, c.via, 0.0)
		alto += 3.0
	var lat := c.lateral
	var t := aqui.basis.z
	var giro := 0.0 if c.via >= 0 and not sube else wrapf(c.yaw - atan2(t.x, t.z), -PI, PI)
	var b := atras * cos(giro)
	var l := lat - atras * sin(giro) * 0.85
	if v.get("rb") == null or float(v.get("rk", 0.0)) == 0.0:
		v["rb"] = b
		v["rl"] = l
		v["rn"] = aqui.basis.y
		v["rh"] = alto
	var k := 1.0 - exp(-5.0 * dt)
	v["rb"] = lerpf(float(v["rb"]), b, k)
	v["rl"] = lerpf(float(v["rl"]), l, k)
	if c.via >= 0 and Torre.via_nombre(c.via) == "cañón":
		alto = minf(alto, 5.4)          # que quepa en el tubo
	v["rh"] = lerpf(float(v["rh"]), alto, k)
	b = v["rb"]
	var m := aqui
	if sube:
		m.origin = c.pos - m.basis.x * lat - t * b - Vector3(0, c.via_p.y, 0)
	else:
		m = Torre.marco_cam(tt, zt - b)
	var w := maxf(2.0, Torre.ancho(zt - b) - 1.6)
	if sube:
		w = 10.0
	var pos := m.origin + m.basis.x * clampf(float(v["rl"]), -w, w) + m.basis.y * float(v["rh"])
	# entre el suelo del coche y el de la cámara, para que en los codos no dé tirones
	var n := (aqui.basis.y + m.basis.y).normalized()
	v["rn"] = (v["rn"] as Vector3).lerp(n, 1.0 - exp(-8.0 * dt)).normalized()
	n = v["rn"]
	var z := (t - n * t.dot(n)).normalized()
	return Transform3D(Basis(n.cross(z), n, z), pos)


## El golfista: detrás de él mientras apunta; en cuanto le pega, la cámara se queda y sigue la bola con el zoom
func _camara_golf(v: Dictionary, c: CocheSim, cam: Camera3D, dt: float) -> bool:
	var g = c.golf
	if g.fase == "carro":
		v["gk"] = 0.0
		return false
	var f := Vector3(sin(c.yaw), 0, cos(c.yaw))
	var l := Vector3(f.z, 0, -f.x)
	var sitio := c.pos - f * 8.8 - l * 2.3 + Vector3(0, 4.0, 0)
	sitio.y = maxf(sitio.y, carrera.terreno.altura(sitio.x, sitio.z, sitio.y) + 1.6)
	var mira := c.pos + f * 14.0 + l * 0.4 + Vector3(0, 0.7, 0)
	var ang := 66.0
	if g.fase == "vuelo":
		var u := smoothstep(0.0, 0.5, float(g.t))
		mira = mira.lerp(g.bola, u)
		ang = lerpf(66.0, clampf(70.0 - (g.bola as Vector3).distance_to(sitio) * 0.11, 26.0, 66.0), u)
	if v["nueva"] or float(v.get("gk", 0.0)) == 0.0:
		if v["nueva"]:
			v["cam_pos"] = sitio
			v["nueva"] = false
		v["gd"] = -cam.global_basis.z if v.has("gk") else (mira - sitio).normalized()
		v["gk"] = 0.001
	v["gk"] = minf(1.0, float(v["gk"]) + dt * 2.0)
	v["cam_pos"] = (v["cam_pos"] as Vector3).lerp(sitio, 1.0 - exp(-lerpf(3.0, 9.0, float(v["gk"])) * dt))
	v["rap"] = lerpf(float(v.get("rap", 0.0)), 0.0, 1.0 - exp(-4.0 * dt))
	if carrera.terreno.costa and Terreno.Costa.cual >= 1:
		v["cam_pos"] = Terreno.Costa.corrige_camara(v["cam_pos"], Terreno.Costa.fila(carrera.terreno.ruta, c.avance))
	cam.global_position = v["cam_pos"]
	var d := (mira - cam.global_position).normalized()
	v["gd"] = (v["gd"] as Vector3).lerp(d, 1.0 - exp(-lerpf(4.0, 11.0, float(v["gk"])) * dt)).normalized()
	if absf((v["gd"] as Vector3).y) < 0.995:
		cam.global_basis = Basis.looking_at(v["gd"], Vector3.UP)
	cam.fov = lerpf(cam.fov, ang, 1.0 - exp(-6.0 * dt))
	carrera.terreno.y_ref = c.pos.y
	var w := carrera.clima.viento
	for part in v["parts"]:
		part.visible = carrera.clima.interior < 0.5
		part.global_position = cam.global_position + Vector3(w.x, 0, w.y).normalized() * -10.0 + Vector3(0, 2, 0)
	return true


## Circuito de neón: la cámara va por la pista detrás del coche, tumbada con ella; a tope se agacha y se abre mucho
func _camara_neon(v: Dictionary, c: CocheSim, cam: Camera3D, dt: float) -> void:
	cam.cull_mask = 0x3FF | (1 << (10 + vistas.find(v))) | Carrera.CAPAS_HUMANOS
	cam.far = 4200.0 if not Datos.graficos_bajos else 2600.0
	var q: Vector3 = c.ll[0]
	var yaw: float = c.ll[3]
	var vz: float = maxf(0.0, (c.ll[1] as Vector3).z)
	if v["nueva"]:
		v["nueva"] = false
		v["nx"] = q.x
		v["ny"] = q.y
		v["nyaw"] = 0.0
	var rap: float = lerpf(float(v.get("rap", 0.0)), smoothstep(35.0, 175.0, vz), 1.0 - exp(-2.5 * dt))
	v["rap"] = rap
	v["emp"] = lerpf(float(v.get("emp", 0.0)), 1.0 if c.ll_pad > 0.0 or c.nitro_t > 0.0 else 0.0, 1.0 - exp(-5.0 * dt))
	var dx := q.x - float(v["nx"])
	if absf(dx) > 60.0:          # ha dado la vuelta al tubo
		v["nx"] = float(v["nx"]) + (q.x - float(v["nx"]) - wrapf(dx, -72.2, 72.2))
	v["nx"] = lerpf(float(v["nx"]), q.x, 1.0 - exp(-7.0 * dt))
	v["ny"] = lerpf(float(v["ny"]), q.y, 1.0 - exp(-9.0 * dt))
	v["nyaw"] = lerpf(float(v["nyaw"]), yaw, 1.0 - exp(-4.0 * dt))
	var extra := c.sitio_camara()
	var atras := 8.4 + extra - 1.5 * rap + 1.1 * float(v["emp"])
	var alto := 3.4 + extra * 0.34 - 0.8 * rap + c.elev * 0.7 + c.cam_alta
	var N := Carrera.Neon
	var x: float = float(v["nx"])
	var a := N.marco(q.z - atras, x + sin(float(v["nyaw"])) * atras * 0.25)
	var b := N.marco(q.z + 9.0, lerpf(x, q.x, 0.5))
	var aqui := N.marco(q.z, x)
	var pos := a.origin + a.basis.y * (alto + float(v["ny"]))
	var mira := b.origin + b.basis.y * (1.3 + float(v["ny"]) * 0.9 + c.elev * 0.6 + maxf(0.0, c.mira_alto() - 1.6) * 0.8)
	var arr := aqui.basis.y
	if not _test_cam.is_empty():   # TODO-TESTEO
		var an := deg_to_rad(float(_test_cam[0]))
		var m := N.marco(q.z, q.x)
		pos = m.origin + m.basis * Vector3(-sin(an) * float(_test_cam[1]), float(_test_cam[2]) + q.y, -cos(an) * float(_test_cam[1]))
		mira = m.origin + m.basis.y * (q.y + 1.0)
		arr = m.basis.y
	cam.fov = 74.0 + 24.0 * rap + 9.0 * float(v["emp"])
	carrera.camaras[c.jugador] = pos
	if carrera.ambiente != null:
		carrera.ambiente.velocidad(vistas.find(v), vz * 0.62, float(v["emp"]), dt)
	var temblor := Vector3.ZERO
	if c.golpe > 0.0:
		temblor = Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * c.golpe * 0.5
	elif rap > 0.6:
		temblor = Vector3(randf() - 0.5, randf() - 0.5, 0.0) * (rap - 0.6) * 0.06
	cam.global_position = pos + temblor
	v["cam_pos"] = pos
	if pos.distance_to(mira) > 0.5:
		cam.look_at(mira, arr)
		cam.rotate_object_local(Vector3(0, 0, 1), clampf(-c.giro * 0.035 * rap, -0.05, 0.05))


## Lo que se ha arrastrado con el dedo (o con el ratón) desde el fotograma anterior: gira la cámara de la vista donde empezó
func _mira_dedos() -> void:
	if estado == Estado.CARRERA and OS.get_environment("PYC_DEDO") != "":   # TODO-TESTEO: "seg:x:y:x2:y2;…" pone un dedo de verdad en la pantalla, lo arrastra medio segundo y lo suelta
		var tam := Vector2(DisplayServer.window_get_size())
		var td: Array = OS.get_environment("PYC_DEDO").split(";")
		for i in td.size():
			var z: PackedStringArray = td[i].split(":")
			var f0 := clampf((carrera.tiempo - float(z[0])) / 0.5, 0.0, 1.0)
			var antes: float = _dedos_prueba.get(i, -1.0)
			if carrera.tiempo < float(z[0]) or antes >= 1.0:
				continue
			var p0 := Vector2(float(z[1]), float(z[2])) * tam
			var p1 := Vector2(float(z[3]), float(z[4])) * tam
			if antes < 0.0:
				var e := InputEventScreenTouch.new()
				e.index = 5 + i
				e.position = p0
				e.pressed = true
				Input.parse_input_event(e)
				antes = 0.0
			var d := InputEventScreenDrag.new()
			d.index = 5 + i
			d.position = p0.lerp(p1, f0)
			d.relative = (p1 - p0) * (f0 - antes)
			Input.parse_input_event(d)
			if f0 >= 1.0:
				var e := InputEventScreenTouch.new()
				e.index = 5 + i
				e.position = p1
				Input.parse_input_event(e)
			_dedos_prueba[i] = f0
	for v in vistas:
		v["dedo"] = false
	if estado != Estado.CARRERA:
		tactil.giros.clear()
		_raton_giro.clear()
		return
	for v in vistas:
		var r := Rect2((v["cont"] as Control).position, (v["cont"] as Control).size)
		if r.size.x < 2.0:
			continue
		for q: Array in tactil.giros + _raton_giro:
			if r.has_point(q[0]):
				var o: Vector2 = v.get("orb", Vector2.ZERO)
				v["orb"] = Vector2(wrapf(o.x - q[1].x / minf(r.size.x, r.size.y * 2.2) * 5.2, -PI, PI), clampf(o.y + q[1].y / r.size.y * 2.4, -0.30, 1.05))
				v["dedo"] = true
		for p: Vector2 in tactil.arrastra.values():
			if r.has_point(p):
				v["dedo"] = true
	tactil.giros.clear()
	_raton_giro.clear()


var _raton_giro: Array = []
var _dedos_prueba := {}   # TODO-TESTEO


## Gira la cámara alrededor del coche lo que haya pedido el dedo. Al soltar, si sigues en marcha, vuelve sola detrás
func _orbita(v: Dictionary, c: CocheSim, cam: Camera3D, dt: float) -> void:
	var o: Vector2 = v.get("orb", Vector2.ZERO)
	if o == Vector2.ZERO:
		return
	if bool(v.get("dedo", false)):
		v["orb_t"] = 1.1 if absf(c.vf) > 4.0 else 3.5
	else:
		v["orb_t"] = float(v.get("orb_t", 0.0)) - dt
		if float(v["orb_t"]) <= 0.0:
			o *= exp(-3.0 * dt)
			if o.length() < 0.004:
				o = Vector2.ZERO
			v["orb"] = o
	var arr := Vector3.UP
	var eje := c.pos
	if carrera.terreno.neon:
		var m: Transform3D = Carrera.Neon.marco((c.ll[0] as Vector3).z, (c.ll[0] as Vector3).x)
		arr = m.basis.y
		eje = m.origin + arr * (c.ll[0] as Vector3).y
	eje += arr * maxf(1.2, c.mira_alto() * 0.75)
	var g := Basis(arr, o.x)
	var rel := g * (cam.global_position - eje)
	var lado := arr.cross(rel).normalized()
	g = Basis(lado, -o.y) * g
	rel = Basis(lado, -o.y) * rel
	var pos := eje + rel
	if not carrera.terreno.neon:
		if carrera.terreno.tumba != null:
			pos = carrera.terreno.tumba.corrige_camara(pos, c.pos)
		elif carrera.terreno.costa and Terreno.Costa.cual >= 1:
			pos = Terreno.Costa.corrige_camara(pos, Terreno.Costa.fila(carrera.terreno.ruta, c.avance))
		else:
			var tr := carrera.terreno.tramos.tramo_en(c.avance)
			if not tr.is_empty() and int(tr["tipo"]) in Tramos.ENTEROS:
				pos = Tramos.modulo(int(tr["tipo"])).corrige_camara(tr, pos)
		pos.y = maxf(pos.y, carrera.terreno.altura(pos.x, pos.z, pos.y) + 0.7)
	var movida := pos.distance_to(eje + rel) > 0.05
	cam.global_transform = Transform3D(g * cam.global_basis, pos)
	if movida and pos.distance_to(eje) > 0.6:
		cam.look_at(eje, arr)


## El trío: mientras revienta el que conducías la cámara se queda mirándolo; y si va en primera persona, la pone _camaras_dentro cuando ya está
## todo colocado en este fotograma (si no, la cabina temblaría)
func _camara_trio(v: Dictionary, c: CocheSim, cam: Camera3D, dt: float) -> bool:
	var tr = c.trio
	if tr.corte_t > 0.0:
		var p: Vector3 = tr.corte_p + Vector3(0, 1.2, 0)
		if not bool(v.get("corte", false)):
			v["corte"] = true
			v["corte_c"] = cam.global_position
			var d := cam.global_position - p
			if d.length() < 6.0:          # iba dentro: sale por detrás y por arriba
				var f := c.base.z if d.length() < 0.5 else (cam.global_basis.z)
				v["corte_c"] = p + f * 9.5 + (Vector3.UP if absf(f.y) < 0.8 else c.base.y) * 3.6
		var q: Vector3 = v["corte_c"]
		q += (q - p).normalized() * dt * 1.6
		if not carrera.terreno.neon:
			q.y = maxf(q.y, carrera.terreno.altura(q.x, q.z, q.y) + 1.2)
		v["corte_c"] = q
		cam.global_position = q + Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * smoothstep(0.7, 1.25, float(tr.corte_t)) * 0.5
		if q.distance_to(p) > 0.5:
			cam.look_at(p, Vector3.UP if absf((p - q).normalized().y) < 0.95 else cam.global_basis.y)
		cam.fov = lerpf(cam.fov, 62.0, 1.0 - exp(-6.0 * dt))
		v["cam_pos"] = q
		carrera.camaras[c.jugador] = q
		return true
	if bool(v.get("corte", false)):
		v["corte"] = false
		v["nueva"] = true
		v["orb"] = Vector2.ZERO
		v.erase("fb")
	if carrera.terreno.tumba != null and c.llegada >= 0.0:          # la salida por el techo se ve desde fuera
		tr.dentro = false
	if not tr.dentro:
		if v.has("fb"):
			v.erase("fb")
			v["nueva"] = true
		return false
	cam.cull_mask = 0x3FF | (1 << (10 + vistas.find(v))) | Carrera.CAPAS_HUMANOS
	carrera.camaras[c.jugador] = cam.global_position
	carrera.terreno.y_ref = c.pos.y
	carrera.tras_visual = _camaras_dentro
	return true


## Los ojos del que conduce, con el dedo para mirar alrededor
func _camaras_dentro(dt: float) -> void:
	for v in vistas:
		var c: CocheSim = v["coche"]
		if c == null or c.trio == null or not c.trio.dentro or c.trio.corte_t > 0.0:
			continue
		var cam: Camera3D = v["cam"]
		var ojo: Transform3D = carrera.ojo_trio(c)
		if ojo == Transform3D():
			continue
		var vk := c.vel.length()
		var rap: float = lerpf(float(v.get("rap", 0.0)), smoothstep(14.0, 72.0, vk), 1.0 - exp(-2.5 * dt))
		v["rap"] = rap
		v["emp"] = lerpf(float(v.get("emp", 0.0)), 1.0 if c.nitro_t > 0.0 or c.ll_pad > 0.0 else 0.0, 1.0 - exp(-5.0 * dt))
		# la cabeza va un pelo por detrás de la cabina: se nota la curva y no marea en los baches
		var b := ojo.basis
		v["fb"] = b if not v.has("fb") else (v["fb"] as Basis).orthonormalized().slerp(b, 1.0 - exp(-20.0 * dt))
		var o: Vector2 = v.get("orb", Vector2.ZERO)
		if o != Vector2.ZERO:
			if bool(v.get("dedo", false)):
				v["orb_t"] = 1.1
			else:
				v["orb_t"] = float(v.get("orb_t", 0.0)) - dt
				if float(v["orb_t"]) <= 0.0:
					o *= exp(-4.0 * dt)
					if o.length() < 0.004:
						o = Vector2.ZERO
					v["orb"] = o
		var mira: Basis = (v["fb"] as Basis) * Basis(Vector3.UP, o.x - c.giro * 0.10) * Basis(Vector3.RIGHT, deg_to_rad(9.0) + clampf(o.y, -0.5, 0.8))
		var t := Vector3.ZERO
		if c.golpe > 0.0:
			t = Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * c.golpe * 0.10
		elif rap > 0.6 and c.en_suelo:
			t = Vector3(randf() - 0.5, randf() - 0.5, 0.0) * (rap - 0.6) * 0.012
		cam.global_transform = Transform3D(mira * Basis(Vector3.UP, PI), ojo.origin + t)
		cam.fov = 64.0 + 9.0 * rap + 6.0 * float(v["emp"])
		v["cam_pos"] = ojo.origin
		carrera.camaras[c.jugador] = ojo.origin
		if carrera.ambiente != null and not carrera.terreno.neon:
			carrera.ambiente.velocidad(vistas.find(v), vk, float(v["emp"]), dt)
		var w := carrera.clima.viento
		for part in v["parts"]:
			part.visible = carrera.clima.interior < 0.5
			part.global_position = ojo.origin + Vector3(w.x, 0, w.y).normalized() * -10.0 + Vector3(0, 2, 0)


func _camaras(dt: float) -> void:
	if carrera == null:
		return
	carrera.tras_visual = Callable()
	var focos: Array = []
	for v in vistas:
		focos.append(v["cam"].global_position)
	carrera.actualizar_terreno(focos)
	if OS.get_environment("PYC_VISTA") != "" and estado == Estado.CARRERA:   # TODO-TESTEO: cámara fija "tipo:da:l:y:da_mira:l_mira:y_mira"
		var pv := OS.get_environment("PYC_VISTA").split(":")
		for tr: Dictionary in carrera.terreno.tramos.lista:
			if int(tr["tipo"]) == int(pv[0]):
				var base: float = float(tr.get("A0", tr["a0"]))
				var q0: Vector2 = carrera.terreno.ruta.punto(base + float(pv[1]), float(pv[2]))
				var q1: Vector2 = carrera.terreno.ruta.punto(base + float(pv[4]), float(pv[5]))
				var p0 := Vector3(q0.x, float(pv[3]), q0.y)
				var p1 := Vector3(q1.x, float(pv[6]), q1.y)
				var cam0: Camera3D = vistas[0]["cam"]
				cam0.global_transform = Transform3D(Basis.looking_at(p1 - p0), p0)
				cam0.far = maxf(cam0.far, 2500.0)
				return
	_mira_dedos()
	for v in vistas:
		var cam: Camera3D = v["cam"]
		var c: CocheSim = v["coche"]
		if c == null:
			continue
		if c.trio != null and _camara_trio(v, c, cam, dt):
			continue
		if carrera.terreno.neon:
			_camara_neon(v, c, cam, dt)
			_orbita(v, c, cam, dt)
			continue
		if carrera.terreno.tumba != null and carrera.terreno.tumba.camara_fin(c, cam):
			v["nueva"] = true
			continue
		var p := c.pos
		# en el taller la cámara de la carrera ya espera en la salida: así se carga ese terreno
		cam.cull_mask = 0x3FF | (1 << (10 + vistas.find(v))) | Carrera.CAPAS_HUMANOS
		var f := Vector3(sin(c.yaw), 0, cos(c.yaw))
		# deprisa la cámara se agacha y se abre; con un coche largo o con remolque se echa atrás para que quepa
		var vk := Vector2(c.vel.x, c.vel.z).length()
		var rap: float = lerpf(float(v.get("rap", 0.0)), smoothstep(14.0, 72.0, vk), 1.0 - exp(-2.5 * dt))
		v["rap"] = rap
		var empuje := 1.0 if c.nitro_t > 0.0 else 0.0
		v["emp"] = lerpf(float(v.get("emp", 0.0)), empuje, 1.0 - exp(-5.0 * dt))
		var frena := (1.0 if c.para_t > 0.2 else c.frenando * 0.45) * smoothstep(8.0, 30.0, vk)
		v["fre"] = lerpf(float(v.get("fre", 0.0)), frena, 1.0 - exp(-7.0 * dt))
		var extra := c.sitio_camara()
		var deseada := p - f * (8.5 + extra - 1.1 * rap - 1.3 * float(v["fre"])) + Vector3(0, 3.6 + extra * 0.32 - 0.75 * rap + c.elev * 0.7 + c.cam_alta, 0)
		cam.fov = 70.0 + 15.0 * rap + 7.0 * float(v["emp"]) - 5.0 * float(v["fre"])
		if carrera.ambiente != null:
			carrera.ambiente.velocidad(vistas.find(v), vk, float(v["emp"]), dt)
		if not _test_cam.is_empty():   # TODO-TESTEO: PYC_CAMARA="ángulo:distancia:altura"
			deseada = p - f.rotated(Vector3.UP, deg_to_rad(float(_test_cam[0]))) * float(_test_cam[1]) + Vector3(0, float(_test_cam[2]), 0)
			v["cam_pos"] = deseada
		if carrera.terreno.costa and Terreno.Costa.cual == 1:
			Terreno.Costa.Abismo.tinte(cam.environment, Terreno.Costa.fila(carrera.terreno.ruta, c.avance - 6.0) * 5.0, dt, v)
		carrera.camaras[c.jugador] = cam.global_position
		if c.golf != null and c.golf.fase != "libre" and _test_cam.is_empty():
			if _camara_golf(v, c, cam, dt):
				continue
		if v["nueva"]:
			v["cam_pos"] = deseada
			v["nueva"] = false
		var cp2: Vector3 = v["cam_pos"]
		# va con el coche: antes, a 270 km/h, se quedaba 20 m atrás y el coche se veía enano
		cp2 += Vector3(c.vel.x, 0, c.vel.z) * dt * lerpf(0.5, 0.94, smoothstep(6.0, 40.0, vk))
		if c.giro_via != 0.0:          # en la espiral de la torre la cámara gira con la pista
			cp2 = p + (cp2 - p).rotated(Vector3.UP, c.giro_via * dt)
		if c.cae:          # cayendo del puente roto: baja con él, un poco por encima
			cp2.y += c.vel.y * dt * 0.97
			var alt := smoothstep(20.0, 260.0, p.y)          # desde arriba se mira hacia abajo: se ve venir el suelo
			deseada = p - f * (lerpf(9.0, 7.6, alt) + extra) + Vector3(0, lerpf(5.5, 12.0, alt) + extra * lerpf(0.3, 1.0, alt), 0)
		cp2 = cp2.lerp(deseada, 1.0 - exp(-4.0 * dt))
		carrera.terreno.y_ref = p.y
		var riel := Transform3D()
		var por_riel := _test_cam.is_empty() and not carrera.terreno.torre.is_empty() and not c.cae and c.rebobina_t <= 0.0 and c.torre_fase < 2
		if por_riel and c.torre_fase == 0:          # ya encarado a la puerta
			var qp := Torre.planta(carrera.terreno.torre, p.x, p.z)
			por_riel = qp.y > Torre.Z_CARA - 75.0 and qp.y < Torre.Z_CARA + 20.0 and absf(qp.x) < Torre.ancho(qp.y) + 2.0 and p.y < Torre.YB + 14.0
		if por_riel:
			riel = _camara_torre(v, c, 8.5 + extra - 1.1 * rap - 1.3 * float(v["fre"]), 3.6 + extra * 0.32 - 0.75 * rap + c.elev * 0.7 + c.cam_alta, dt)
			v["rk"] = minf(1.0, float(v.get("rk", 0.0)) + dt / 0.6)
			cp2 = cp2.lerp(riel.origin, smoothstep(0.0, 1.0, float(v["rk"])))
		else:
			v["rk"] = 0.0
		var tr_c := carrera.terreno.tramos.tramo_en(c.avance)
		if not por_riel and not tr_c.is_empty() and int(tr_c["tipo"]) in Tramos.ENTEROS and _test_cam.is_empty():
			var G = Tramos.modulo(int(tr_c["tipo"]))
			cp2 = G.corrige_camara(tr_c, cp2)
			# y que no salga por el techo
			cp2.y = minf(cp2.y, carrera.terreno.altura(cp2.x, cp2.z, cp2.y) + float(G.techo(c.avance - float(tr_c["M"]))) - 0.8)
		if carrera.terreno.tumba != null:
			cp2 = carrera.terreno.tumba.corrige_camara(cp2, c.pos)
		if carrera.terreno.costa and Terreno.Costa.cual >= 1:
			cp2 = Terreno.Costa.corrige_camara(cp2, Terreno.Costa.fila(carrera.terreno.ruta, c.avance))
		if not por_riel:
			cp2.y = maxf(cp2.y, carrera.terreno.altura(cp2.x, cp2.z, cp2.y) + 1.4)
		v["cam_pos"] = cp2
		var temblor := Vector3.ZERO
		if c.golpe > 0.0:
			temblor = Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * c.golpe * 0.6
		elif rap > 0.6 and c.en_suelo:
			temblor = Vector3(randf() - 0.5, randf() - 0.5, 0.0) * (rap - 0.6) * 0.07      # a tope vibra todo un poco
		cam.global_position = cp2 + temblor
		var mira := p + f * (3.0 if _test_cam.is_empty() else 0.0) + Vector3(0, c.mira_alto() if _test_cam.is_empty() or c.alto_total > 4.5 else 0.8, 0)
		if por_riel:          # en la torre mira por el recorrido, tumbada con la pista
			var rk2 := smoothstep(0.0, 1.0, float(v["rk"]))
			mira = mira.lerp(p + riel.basis.y * (c.mira_alto() if c.via < 0 else maxf(1.2, c.mira_alto() * 0.7)) + riel.basis.z * 3.5, rk2)
			var arr := Vector3.UP.lerp(riel.basis.y, rk2).normalized()
			if cam.global_position.distance_to(mira) > 0.5:
				cam.look_at(mira, arr)
		elif cam.global_position.distance_to(mira) > 0.5:
			cam.look_at(mira)
			# se tumba un pelo con la curva
			v["tumba"] = lerpf(float(v.get("tumba", 0.0)), clampf(c.lat_acel * 0.0035, -0.05, 0.05) if c.en_suelo else 0.0, 1.0 - exp(-3.0 * dt))
			if _test_cam.is_empty():
				cam.rotate_object_local(Vector3(0, 0, 1), float(v["tumba"]))
		_orbita(v, c, cam, dt)
		# partículas de clima alrededor de la cámara, empujadas por el viento
		var w := carrera.clima.viento
		var w3 := Vector3(w.x, 0, w.y)
		for part in v["parts"]:
			part.visible = carrera.clima.interior < 0.5          # bajo techo ni llueve ni vuela arena
			part.global_position = cam.global_position + w3.normalized() * -10.0 + Vector3(0, 2, 0)
			var pm: ParticleProcessMaterial = part.process_material
			if carrera.clima.tipo != Clima.Tipo.TORMENTA and w3.length() > 0.1:
				pm.direction = w3.normalized()
				pm.initial_velocity_min = w3.length() * 0.9
				pm.initial_velocity_max = w3.length() * 1.4
	if _log_cam:
		_apunta_camaras()


var _test_cam := OS.get_environment("PYC_CAMARA").split(":", false)
var _log_cam := OS.get_environment("PYC_CAMLOG") != ""   # TODO-TESTEO: coche y cámara en coordenadas de la torre, cada fotograma


func _apunta_camaras() -> void:   # TODO-TESTEO
	var tt: Dictionary = carrera.terreno.torre
	if tt.is_empty() or estado != Estado.CARRERA:
		return
	for i in vistas.size():
		var c: CocheSim = vistas[i]["coche"]
		var g: Vector3 = (vistas[i]["cam"] as Camera3D).global_position
		var q := Torre.planta(tt, c.pos.x, c.pos.z)
		var k := Torre.planta(tt, g.x, g.z)
		print("CAM %d %.2f %.0f %d %.2f %.2f %.2f %.2f %.2f %.2f %.1f" % [i, carrera.tiempo, c.avance - float(tt["M"]), c.via, q.x, c.pos.y, q.y, k.x, g.y, k.y, c.mira_alto()])
# TODO-TESTEO: PYC_FOTOS="3.5,7.1" fotos en esos segundos de carrera, dibujando solo los fotogramas de alrededor (con --fixed-fps)
var _fotos := Array(OS.get_environment("PYC_FOTOS").split(",", false)).map(func(x): return float(x))
var _foto_n := 0


func _capturar_rapido() -> void:   # TODO-TESTEO
	if carrera == null or (estado != Estado.CARRERA and estado != Estado.RESULTADOS):
		RenderingServer.render_loop_enabled = false
		return
	if OS.get_environment("PYC_SINHUD") != "":
		for vh in vistas:
			vh["hud"].visible = false
	if _foto_n >= _fotos.size():
		get_tree().quit()
		return
	var falta := float(_fotos[_foto_n]) - carrera.tiempo
	RenderingServer.render_loop_enabled = falta < maxf(0.11, float(OS.get_environment("PYC_PREVIO")))      # segundos de dibujo antes de la foto (humo y fuego)
	if falta <= 0.0:
		get_viewport().get_texture().get_image().save_png("%s/cap_%02d.png" % [_captura, _foto_n])
		var c: CocheSim = carrera.jugadores_coches[mi_indice if modo != "local" else 0]
		print("CAP %d t=%.1f puesto=%d prog=%.1f kmh=%.1f dibujos=%d tri=%d rotas=%s" % [_foto_n, carrera.tiempo, c.puesto, c.progreso, c.kmh(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), c.rotas])
		_foto_n += 1


# TODO-TESTEO: capturas automáticas de la vista
func _capturar(dt: float) -> void:
	if _captura == "":
		return
	if not _fotos.is_empty():
		_capturar_rapido()
		return
	if OS.get_environment("PYC_MENU") != "":   # TODO-TESTEO: capturas del menú y la sala
		_captura_t += dt
		if OS.get_environment("PYC_MENU") == "historia" and _captura_t < 2.0:
			menu_ui.ir("historia")
		if _captura_t > 3.0 and _captura_n == 0:
			_captura_n = 1
			get_viewport().get_texture().get_image().save_png("%s/menu.png" % _captura)
			_online_crear()
		elif _captura_t > 6.0 and _captura_n == 1:
			get_viewport().get_texture().get_image().save_png("%s/sala.png" % _captura)
			get_tree().quit()
		return
	if estado == Estado.GARAJE:
		_captura_t += dt
		if OS.get_environment("PYC_TOQUES") != "" and _toque_n < OS.get_environment("PYC_TOQUES").split(";").size():   # TODO-TESTEO: "seg:x:y[:x2:y2];…" toca o arrastra el dedo
			var tq := OS.get_environment("PYC_TOQUES").split(";")[_toque_n].split(":")
			if _captura_t > float(tq[0]):
				_toque_n += 1
				var gt: GarajeUI = vistas[0]["garaje"]
				var pa := Vector2(float(tq[1]), float(tq[2])) * gt.size
				gt.tocar(pa)
				var pb := Vector2(float(tq[3]), float(tq[4])) * gt.size if tq.size() > 4 else pa
				if tq.size() > 4:
					for k in 6:
						gt.mover(pa.lerp(pb, (k + 1) / 6.0))
				gt.soltar(pb)
				printerr("TOQUE %s -> %s sel=%d giro=%.2f dinero=%d scroll=%d" % [tq, gt.seccion, gt.sel, gt.taller.giro, int(Datos.ranuras[0]["dinero"]), gt._scroll])
		if _captura_t > (float(OS.get_environment("PYC_GARAJE")) if float(OS.get_environment("PYC_GARAJE")) > 1.0 else 4.0) and OS.get_environment("PYC_GARAJE") != "":
			# PYC_SECCION="A:slot:sel;B;C" saca una captura de cada una: garaje.png, garaje1.png…
			get_viewport().get_texture().get_image().save_png("%s/garaje%s.png" % [_captura, str(_captura_n) if _captura_n > 0 else ""])
			_captura_n += 1
			var lista := OS.get_environment("PYC_SECCION").split(";")
			if _captura_n >= lista.size():
				get_tree().quit()
				return
			_captura_t = 1.6
			for v in vistas:
				if v["garaje"]:
					var q := lista[_captura_n].split(":")
					v["garaje"]._cambiar_seccion(q[0])
					v["garaje"].slot_abierto = int(q[1]) if q.size() > 1 else -1
					v["garaje"].sel = int(q[2]) if q.size() > 2 else 0
		return
	if estado != Estado.CARRERA and estado != Estado.RESULTADOS and estado != Estado.GARAJE:
		return
	_captura_t += dt
	if _captura_t >= 1.0:
		_captura_t = 0.0
		_captura_n += 1
		if OS.get_environment("PYC_SINHUD") != "":   # TODO-TESTEO: capturas limpias para maquetar el HUD
			for v in vistas:
				v["hud"].visible = false
			tactil.visible = false
		var momentos := [3, 8, 15, 25, 40, 55]
		if OS.get_environment("PYC_MOMENTOS") != "":   # TODO-TESTEO: segundos de las capturas, separados por comas
			momentos = Array(OS.get_environment("PYC_MOMENTOS").split(",")).map(func(s): return int(s))
		if _captura_n in momentos:
			var img := get_viewport().get_texture().get_image()
			img.save_png("%s/cap_%s_%02d.png" % [_captura, modo, _captura_n])
			var c: CocheSim = carrera.jugadores_coches[mi_indice if modo != "local" else 0]
			print("CAP %s %d t=%.1f puesto=%d prog=%.1f kmh=%.1f volc=%d" % [modo, _captura_n, carrera.tiempo, c.puesto, c.progreso, c.kmh(), c.vueltas_dadas])
		if _captura_n > 70:
			get_tree().quit()


# ------------------------------------------------------------------ invitar amigos

const URL_JUEGO := "https://github.com/Cimentacion/CarDakar/releases/latest"


## Copia la invitación (con el código de sala) y, si se pide, abre WhatsApp para mandarla
## que = "sala" (el código de esta sala) o "amigo" (mi código de amigo)
func _compartir(que: String, whatsapp: bool) -> void:
	var txt := ""
	if que == "amigo":
		txt = "¡Agrégame en Polvo y Chatarra!\nCódigo de amigo: %s\nCopia este mensaje y abre el juego: te sale el botón para añadirme.\nDescarga el juego: %s" % [Amigos.bonito(amigos.cod), URL_JUEGO]
	elif Red.codigo == "":
		return
	else:
		txt = "¡Échate una carrera conmigo en Polvo y Chatarra!\nCódigo de sala: %s\nCopia este mensaje y abre el juego: te sale el botón para entrar.\nDescarga el juego: %s" % [Red.codigo, URL_JUEGO]
	DisplayServer.clipboard_set(txt)
	if whatsapp:
		OS.shell_open("https://wa.me/?text=" + txt.uri_encode())
	else:
		menu_ui.avisar("Copiado: pégalo en cualquier chat")


## Si en el portapapeles hay una invitación de un amigo, el menú ofrece unirse con un toque
## Alguien ha creado sala en la misma wifi: en el menú se entra sola en 3 s (tocar cualquier cosa lo cancela)
func _on_sala_lan(cod: String) -> void:
	if estado != Estado.MENU or modo != "local" or _lan_rechazadas.has(cod) or menu_ui.pagina != "inicio" or not menu_ui.invita.is_empty():
		return
	_lan_auto = {"codigo": cod, "t": 3.0}


func _lan_menu(dt: float) -> void:
	if menu_ui == null:
		return
	if estado != Estado.MENU:
		_lan_auto = {}
		return
	if not _lan_auto.is_empty():
		var cod: String = _lan_auto["codigo"]
		if not Red.salas_lan.has(cod):
			_lan_auto = {}
		else:
			_lan_auto["t"] = float(_lan_auto["t"]) - dt
			menu_ui.invitacion = cod
			menu_ui.inv_texto = "Entras en %d s · toca otra cosa para quedarte" % ceili(float(_lan_auto["t"]))
			if float(_lan_auto["t"]) <= 0.0:
				_lan_auto = {}
				_lan_rechazadas.append(cod)
				menu_ui.inv_texto = ""
				_online_unirse(cod)
			return
	# sin cuenta atrás: si sigue habiendo una sala en la wifi, el botón queda para entrar con un toque
	var cerca: Array = Red.salas_lan.keys().filter(func(c): return not menu_ui.wifi_vista.has(c))
	if not cerca.is_empty() and (menu_ui.invitacion == "" or menu_ui.inv_texto != ""):
		menu_ui.invitacion = str(cerca[0])
		menu_ui.inv_texto = "Toca para entrar"
	elif cerca.is_empty() and menu_ui.inv_texto != "":
		menu_ui.invitacion = ""
		menu_ui.inv_texto = ""


func _lan_cancelar(ev: InputEvent) -> void:
	# tocar cualquier cosa en el menú cancela la entrada automática en la partida de la wifi
	if _lan_auto.is_empty():
		return
	if (ev is InputEventScreenTouch and ev.pressed) or (ev is InputEventMouseButton and ev.pressed) or (ev is InputEventKey and ev.pressed) or (ev is InputEventJoypadButton and ev.pressed):
		var cod: String = _lan_auto["codigo"]
		_lan_rechazadas.append(cod)
		_lan_auto = {}
		if menu_ui:
			menu_ui.inv_texto = "Toca para entrar"


func _mirar_invitacion() -> void:
	if menu_ui == null or not DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		return
	var cb := DisplayServer.clipboard_get()
	menu_ui.invitacion = ""
	menu_ui.amigo_copiado = ""
	if not cb.contains("Polvo y Chatarra"):
		return
	var re := RegEx.new()
	re.compile("amigo:\\s*([A-Z]{4}-?[A-Z]{4})")
	var ma := re.search(cb)
	if ma != null:
		var ca := Amigos.codigo(ma.get_string(1))
		if ca != amigos.cod and amigos._busca_amigo(ca).is_empty():
			menu_ui.amigo_copiado = ca
	re.compile("sala:\\s*([A-Z]{4})")
	var m := re.search(cb)
	if m != null and m.get_string(1) != _mi_codigo:
		menu_ui.invitacion = m.get_string(1)


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST] and historia != null:
		historia.guarda()
	if what == NOTIFICATION_APPLICATION_PAUSED:
		Datos.fase_pausa(true)
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		Datos.fase_pausa(false)
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		Datos.fase("")
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:          # botón atrás de Android: vuelve de página antes que salir
		if menu_ui != null and estado in [Estado.MENU, Estado.LOBBY] and menu_ui.atras():
			return
		if estado == Estado.HISTORIA:
			historia.atras()
			return
		Datos.fase("")
		get_tree().quit()
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and estado == Estado.MENU:
		_mirar_invitacion()
		if menu_ui and menu_ui.update_estado != "nueva":
			_comprobar_actualizacion()
