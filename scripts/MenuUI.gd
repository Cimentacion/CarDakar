class_name MenuUI
extends Control
## Menú principal dibujado a mano, con el mismo estilo técnico que el garaje:
## logo, JUGAR, pantalla partida, online (crear / unirse / invitar), gráficos, versión y nueva partida.

signal jugar
signal crear_sala
signal unirse(codigo: String)
signal invitar
signal cambiar_graficos
signal nueva_partida
signal actualizar

const AMBAR := Color(1.0, 0.72, 0.25)
const CREMA := Color(1.0, 0.94, 0.84)
const FONDO := Color(0.055, 0.063, 0.08, 0.94)
const GRIS := Color(0.74, 0.79, 0.86)
const TINTA := Color(0.07, 0.055, 0.02)
const AZULADO := Color(0.22, 0.3, 0.42)
const VERDE := Color(0.28, 0.78, 0.38)

const Son := preload("res://scripts/Audio.gd")
var version := 0
var unidos: Array = []          # nombres de dispositivo ya unidos a la pantalla partida
var carrera_num := 1
var online_ok := true
var online_txt := ""
var invitacion := ""            # código de sala encontrado en el portapapeles (o en la wifi)
var inv_texto := ""             # subtítulo del botón de la invitación (vacío = la del portapapeles)
var update_txt := ""            # "" = nada; si no, texto del botón de actualizar
var update_estado := "buscando" # buscando · bajando · aldia · nueva · error
var descarga := 0.0
var tactil := false

var e := 1.0
var _t := 0.0
var _rects := {}
var _pulsado := ""
var _confirmar_nueva := 0.0
var fuente: Font
var fuente_b: Font
var campo: LineEdit


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	fuente = ThemeDB.fallback_font
	var sb := SystemFont.new()
	sb.font_names = PackedStringArray(["Roboto Condensed", "Roboto", "Droid Sans", "DejaVu Sans", "Liberation Sans", "sans-serif"])
	sb.font_weight = 800
	fuente_b = sb
	campo = LineEdit.new()
	campo.placeholder_text = "CÓDIGO"
	campo.max_length = 4
	campo.alignment = HORIZONTAL_ALIGNMENT_CENTER
	campo.add_theme_font_override("font", fuente)
	campo.add_theme_color_override("font_color", AMBAR)
	campo.add_theme_color_override("font_placeholder_color", Color(1, 1, 1, 0.3))
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0, 0, 0, 0.55)
	st.border_color = Color(1, 0.72, 0.25, 0.5)
	st.set_border_width_all(2)
	st.set_corner_radius_all(6)
	campo.add_theme_stylebox_override("normal", st)
	var st2 := st.duplicate()
	st2.border_color = AMBAR
	campo.add_theme_stylebox_override("focus", st2)
	campo.text_changed.connect(func(tx: String):
		var c := campo.caret_column
		campo.text = tx.to_upper()
		campo.caret_column = c)
	campo.text_submitted.connect(func(_t2): unirse.emit(campo.text))
	add_child(campo)


func _process(dt: float) -> void:
	_t += dt
	_confirmar_nueva = maxf(0.0, _confirmar_nueva - dt)
	queue_redraw()


# ------------------------------------------------------------------ dibujo

func _draw() -> void:
	var S := size
	e = clampf(S.y / 720.0, 0.55, 2.0)
	_rects.clear()
	var izq := minf(S.x * 0.47, 640.0 * e)
	# velo oscuro a la izquierda (detrás está tu coche en el taller)
	var ve := Color(0.012, 0.014, 0.02, 0.86)
	var ve2 := Color(0.012, 0.014, 0.02, 0.0)
	var xm := izq * 0.85
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(xm, 0), Vector2(xm, S.y), Vector2(0, S.y)]), PackedColorArray([ve, ve, ve, ve]))
	draw_polygon(PackedVector2Array([Vector2(xm, 0), Vector2(izq * 1.45, 0), Vector2(izq * 1.45, S.y), Vector2(xm, S.y)]), PackedColorArray([ve, ve2, ve2, ve]))
	draw_rect(Rect2(0, S.y - 72.0 * e, S.x, 72.0 * e), Color(0.03, 0.034, 0.045, 0.9))
	_franjas(Rect2(0, 0, S.x, 7.0 * e))

	var m := 28.0 * e
	# logo
	var y := 30.0 * e
	_txt("RALLY CUTRE DEL DESIERTO · 60 SEGUNDOS", Vector2(m, y + 14.0 * e), 16, GRIS, -1, fuente)
	y += 22.0 * e
	var tam_logo := 64.0
	_txt("POLVO", Vector2(m + 3.0 * e, y + tam_logo * e + 3.0 * e), tam_logo, Color(0, 0, 0, 0.6), -1, fuente_b)
	_txt("POLVO", Vector2(m, y + tam_logo * e), tam_logo, AMBAR, -1, fuente_b)
	var w_polvo := fuente_b.get_string_size("POLVO ", HORIZONTAL_ALIGNMENT_LEFT, -1, int(tam_logo * e)).x
	_txt("Y CHATARRA", Vector2(m + w_polvo + 3.0 * e, y + tam_logo * e + 3.0 * e), tam_logo, Color(0, 0, 0, 0.6), -1, fuente_b)
	_txt("Y CHATARRA", Vector2(m + w_polvo, y + tam_logo * e), tam_logo, CREMA, -1, fuente_b)
	y += tam_logo * e + 18.0 * e
	draw_rect(Rect2(m, y, 120.0 * e, 4.0 * e), AMBAR)
	draw_rect(Rect2(m + 126.0 * e, y, 40.0 * e, 4.0 * e), Color(0.85, 0.25, 0.12))
	y += 26.0 * e

	# JUGAR
	var r_jugar := Rect2(m, y, izq - m * 1.5, 92.0 * e)
	_boton("jugar", r_jugar, AMBAR, TINTA, "JUGAR", "Carrera de %d coches y luego al taller" % Datos.n_coches() if not tactil else "En este móvil, carrera de 60 segundos", 36, "s:prima")
	y += r_jugar.size.y + 18.0 * e

	# pantalla partida
	var r_pp := Rect2(m, y, izq - m * 1.5, 112.0 * e)
	_panel(r_pp)
	_txt("Pantalla partida, hasta 4 mandos", r_pp.position + Vector2(14, 25) * e, 17, CREMA, -1, fuente)
	var cw := (r_pp.size.x - 28.0 * e - 3 * 8.0 * e) / 4.0
	for i in 4:
		var rc := Rect2(r_pp.position + Vector2(14.0 * e + i * (cw + 8.0 * e), 38.0 * e), Vector2(cw, 60.0 * e))
		var col: Color = Datos.COLORES[i]
		var dentro := i < unidos.size()
		_caja(rc, Color(col.r, col.g, col.b, 0.34 if dentro else 0.1), Color(col.r, col.g, col.b, 1.0 if dentro else 0.5), 6.0)
		_txt("J%d" % (i + 1), rc.position + Vector2(10, 25) * e, 20, Color.WHITE if dentro else GRIS, -1, fuente_b)
		var nom: String = (str(unidos[i]) if dentro else "pulsa Aceptar")
		_txt(nom, rc.position + Vector2(10, 48) * e, 15, CREMA if dentro else GRIS, rc.size.x - 16.0 * e, fuente)

	# columna derecha: online
	var cx := S.x - m - minf(S.x * 0.34, 440.0 * e)
	var alto_on := (282.0 if online_txt == "" and online_ok else 318.0 + 21.0 * online_txt.count("\n")) + (74.0 if invitacion != "" else 0.0)
	var r_on := Rect2(cx, 92.0 * e, S.x - m - cx, alto_on * e)
	_panel(r_on)
	_txt("ONLINE", r_on.position + Vector2(16, 33) * e, 24, CREMA, -1, fuente_b)
	_txt("un jugador por móvil", r_on.position + Vector2(16 + 104, 32) * e, 16, GRIS, r_on.size.x - 130.0 * e, fuente)
	var bx := r_on.position.x + 16.0 * e
	var bw := r_on.size.x - 32.0 * e
	var yy := r_on.position.y + 48.0 * e
	if invitacion != "":
		var r_inv := Rect2(bx, yy, bw, 64.0 * e)
		_boton("aceptar_inv", r_inv, VERDE, TINTA, "UNIRSE A %s" % invitacion, inv_texto if inv_texto != "" else "Te han invitado: el código estaba copiado", 22, "s:listo")
		yy += 74.0 * e
	_boton("crear", Rect2(bx, yy, bw, 56.0 * e), AZULADO, Color.WHITE, "CREAR SALA", "", 22, "s:repuesto")
	yy += 66.0 * e
	var cw2 := bw * 0.38
	campo.position = Vector2(bx, yy)
	campo.size = Vector2(cw2, 56.0 * e)
	campo.add_theme_font_size_override("font_size", int(26 * e))
	_boton("unirse", Rect2(bx + cw2 + 10.0 * e, yy, bw - cw2 - 10.0 * e, 56.0 * e), AZULADO, Color.WHITE, "UNIRSE", "", 22)
	yy += 66.0 * e
	_boton("invitar", Rect2(bx, yy, bw, 56.0 * e), VERDE, TINTA, "INVITAR A UN AMIGO", "Crea sala y se la mandas por WhatsApp", 20, "s:contactos")
	yy += 64.0 * e
	var otxt := online_txt if online_ok else "Online no disponible en esta plataforma"
	if otxt != "":
		for lin in otxt.split("\n"):
			_txt(lin, Vector2(bx, yy + 16.0 * e), 16, Color(0.8, 0.88, 1.0), bw, fuente)
			yy += 21.0 * e

	# versión y actualización (arriba a la derecha)
	var r_v := Rect2(cx, 22.0 * e, S.x - m - cx, 56.0 * e)
	if update_estado == "bajando":
		_panel(r_v)
		var pr := clampf(descarga, 0.0, 1.0)
		draw_rect(Rect2(r_v.position + Vector2(10, 40) * e, Vector2((r_v.size.x - 20.0 * e) * pr, 6.0 * e)), VERDE)
		_txt(update_txt + ("  %d %%" % int(pr * 100.0) if pr > 0.0 else ""), r_v.position + Vector2(14, 28) * e, 15, CREMA, r_v.size.x - 28.0 * e, fuente_b)
	elif update_estado == "nueva":
		var pul := 0.5 + 0.5 * sin(_t * 4.0)
		_boton("actualizar", r_v, VERDE.lerp(Color(0.5, 1, 0.5), pul * 0.4), TINTA, update_txt, ("Se aplica al volver a abrir el juego" if update_txt.contains("LISTA") else "Toca para descargar. Tu partida se guarda"), 20)
	else:
		_panel(r_v)
		var vt: String = {"buscando": "Buscando actualizaciones…", "aldia": "Tienes la última versión", "error": "Sin conexión para buscar versiones", "limite": "GitHub no deja consultar ahora: prueba en un rato"}.get(update_estado, "")
		_txt("v%d" % version, r_v.position + Vector2(14, 37) * e, 24, AMBAR, -1, fuente_b)
		_txt(str(vt), r_v.position + Vector2(78, 35) * e, 16, GRIS, r_v.size.x - 90.0 * e, fuente)

	# barra de abajo: gráficos, progreso, nueva partida
	var yb := S.y - 56.0 * e
	var gr := "GRÁFICOS ALTOS · 100 coches"
	var c_g := AZULADO
	if Datos.compatible:
		gr = "GRÁFICOS COMPATIBLES"
		c_g = Color(0.2, 0.45, 0.6)
	elif Datos.graficos_bajos:
		gr = "GRÁFICOS BAJOS · 20 coches"
		c_g = Color(0.55, 0.42, 0.15)
	var r_g := Rect2(m, yb, 330.0 * e, 42.0 * e)
	_boton("graficos", r_g, c_g, Color.WHITE, gr, "", 17)
	_boton("luz", Rect2(m, yb - 66.0 * e, 330.0 * e, 42.0 * e), Color(0.42, 0.2, 0.5), Color.WHITE, "LUZ DE LOS COCHES · " + ModeloCoche.LUCES[ModeloCoche.estilo], "", 17)
	_boton("musica", Rect2(m, yb - 118.0 * e, 160.0 * e, 42.0 * e), Color(0.1, 0.36, 0.5) if Datos.vol_musica > 0 else Color(0.2, 0.2, 0.22), Color.WHITE, "MÚSICA · " + Son.NOMBRE_VOL[Datos.vol_musica], "", 16)
	_boton("sonido", Rect2(m + 170.0 * e, yb - 118.0 * e, 160.0 * e, 42.0 * e), Color(0.1, 0.36, 0.5) if Datos.vol_sonido > 0 else Color(0.2, 0.2, 0.22), Color.WHITE, "SONIDO · " + Son.NOMBRE_VOL[Datos.vol_sonido], "", 16)
	_txt("Carrera %d · progreso guardado" % carrera_num, Vector2(r_g.end.x + 18.0 * e, yb + 17.0 * e), 16, CREMA, -1, fuente)
	_txt("Gráfica: " + Datos.nombre_gpu() + ("  · si lo ves todo gris, pon COMPATIBLE" if not Datos.compatible else ""),
		Vector2(r_g.end.x + 18.0 * e, yb + 37.0 * e), 14, GRIS, S.x - m - 290.0 * e - r_g.end.x - 18.0 * e, fuente)
	var r_n := Rect2(S.x - m - 270.0 * e, yb, 270.0 * e, 42.0 * e)
	if _confirmar_nueva > 0.0:
		_boton("nueva", r_n, Color(0.85, 0.2, 0.14), Color.WHITE, "¿BORRAR TODO? TOCA OTRA VEZ", "", 16)
	else:
		_boton("nueva", r_n, Color(0.17, 0.19, 0.23), GRIS, "NUEVA PARTIDA", "", 17)
	if not tactil:
		_txt("Con mando o teclado: pulsa Aceptar para unirte (Espacio, Enter o A) y otra vez para empezar",
			Vector2(m + 350.0 * e, yb - 40.0 * e), 15, GRIS, S.x - 2.0 * m, fuente)


func _boton(id: String, r: Rect2, c1: Color, letra: Color, texto: String, sub: String, tam: float, icono := "") -> void:
	_rects[id] = r
	var pulsado := _pulsado == id
	var rr := r.grow(-2.0 * e) if pulsado else r
	_caja(rr, c1.darkened(0.15) if pulsado else c1, Color(1, 1, 1, 0.28), 8.0)
	var tx := rr.position.x + 16.0 * e
	if icono != "":
		var ic := minf(rr.size.y - 10.0 * e, 70.0 * e)
		Icono.pintar(self, icono, Color.WHITE, Rect2(tx - 6.0 * e, rr.get_center().y - ic * 0.5, ic, ic))
		tx += ic + 4.0 * e
	var ancho := rr.end.x - tx - 34.0 * e
	if sub != "":
		_txt(texto, Vector2(tx, rr.get_center().y + tam * e * 0.1), tam, letra, ancho, fuente_b)
		_txt(sub, Vector2(tx, rr.get_center().y + tam * e * 0.1 + 20.0 * e), 15.5, Color(letra.r, letra.g, letra.b, 0.86), ancho, fuente)
	else:
		_txt(texto, Vector2(tx, rr.get_center().y + tam * e * 0.36), tam, letra, ancho, fuente_b)
	var cf := Vector2(rr.end.x - 20.0 * e, rr.get_center().y)
	draw_polyline(PackedVector2Array([cf + Vector2(-5, -8) * e, cf + Vector2(4, 0) * e, cf + Vector2(-5, 8) * e]), Color(letra.r, letra.g, letra.b, 0.8), 3.0 * e, true)


func _panel(r: Rect2) -> void:
	_caja(r, FONDO, Color(1, 1, 1, 0.12), 8.0)


var _sb := StyleBoxFlat.new()


func _caja(r: Rect2, bg: Color, borde: Color, radio := 8.0) -> void:
	_sb.bg_color = bg
	_sb.border_color = borde
	_sb.set_border_width_all(int(maxf(1.0, 1.5 * e)))
	_sb.set_corner_radius_all(int(radio * e))
	_sb.shadow_size = 0
	draw_style_box(_sb, r)


func _franjas(r: Rect2) -> void:
	draw_rect(r, Color(0.08, 0.07, 0.05))
	var paso := 22.0 * e
	var x := -paso + fmod(_t * 20.0 * e, paso)
	while x < r.end.x:
		draw_colored_polygon(PackedVector2Array([Vector2(x, r.end.y), Vector2(x + paso * 0.5, r.position.y), Vector2(x + paso, r.position.y), Vector2(x + paso * 0.5, r.end.y)]), Color(0.95, 0.7, 0.15, 0.85))
		x += paso


func _txt(t: String, pos: Vector2, tam: float, col: Color, ancho := -1.0, f: Font = null) -> void:
	var fo := f if f else fuente
	var ts := int(tam * e)
	if ancho > 0.0:
		while ts > 8 and fo.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, ts).x > ancho:
			ts -= 1
	draw_string(fo, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, ts, col)


# ------------------------------------------------------------------ toques

func _gui_input(ev: InputEvent) -> void:
	var pos := Vector2(-1, -1)
	var abajo := false
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		pos = ev.position
		abajo = ev.pressed
	elif ev is InputEventScreenTouch:
		pos = ev.position
		abajo = ev.pressed
	else:
		return
	var id := ""
	for k in _rects.keys():
		if (_rects[k] as Rect2).has_point(pos):
			id = k
	if abajo:
		_pulsado = id
		if id != "":
			accept_event()
		return
	if id == "" or id != _pulsado:
		_pulsado = ""
		return
	_pulsado = ""
	accept_event()
	Son.ui("clic", 0.6)
	match id:
		"musica", "sonido":
			if id == "musica":
				Datos.vol_musica = (Datos.vol_musica + 1) % 4
			else:
				Datos.vol_sonido = (Datos.vol_sonido + 1) % 4
			Datos.guardar_ajustes()
			Son.yo.volumen()
			Son.ui("compra", 0.6)
		"jugar": jugar.emit()
		"crear": crear_sala.emit()
		"unirse": unirse.emit(campo.text)
		"aceptar_inv": unirse.emit(invitacion)
		"invitar": invitar.emit()
		"graficos": cambiar_graficos.emit()
		"luz":
			ModeloCoche.poner_estilo(ModeloCoche.estilo + 1)
			Datos.guardar_ajustes()
		"actualizar": actualizar.emit()
		"nueva":
			if _confirmar_nueva > 0.0:
				_confirmar_nueva = 0.0
				nueva_partida.emit()
			else:
				_confirmar_nueva = 3.0
