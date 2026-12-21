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
const FONDO := Color(0.06, 0.05, 0.04, 0.86)
const VERDE := Color(0.28, 0.78, 0.38)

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
	var sf := SystemFont.new()
	sf.font_names = PackedStringArray(["JetBrains Mono", "Roboto Mono", "Droid Sans Mono", "DejaVu Sans Mono", "Liberation Mono", "monospace"])
	fuente = sf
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
	# velo oscuro a la izquierda (detrás se ve la carrera de demostración)
	var ve := Color(0.04, 0.03, 0.02, 0.84)
	var ve2 := Color(0.04, 0.03, 0.02, 0.0)
	var xm := izq * 0.85
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(xm, 0), Vector2(xm, S.y), Vector2(0, S.y)]), PackedColorArray([ve, ve, ve, ve]))
	draw_polygon(PackedVector2Array([Vector2(xm, 0), Vector2(izq * 1.45, 0), Vector2(izq * 1.45, S.y), Vector2(xm, S.y)]), PackedColorArray([ve, ve2, ve2, ve]))
	draw_rect(Rect2(0, S.y - 70.0 * e, S.x, 70.0 * e), Color(0.03, 0.025, 0.02, 0.75))
	_franjas(Rect2(0, 0, S.x, 7.0 * e))

	var m := 28.0 * e
	# logo
	var y := 30.0 * e
	_txt("RALLY CUTRE DEL DESIERTO · 60 SEGUNDOS", Vector2(m, y + 14.0 * e), 13, Color(1, 1, 1, 0.55), -1, fuente)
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
	_boton("jugar", r_jugar, Color(0.95, 0.5, 0.12), Color(0.75, 0.22, 0.06), "JUGAR", "carrera de 100 coches · garaje después" if not tactil else "en este móvil · carrera de 60 s", 34)
	y += r_jugar.size.y + 18.0 * e

	# pantalla partida
	var r_pp := Rect2(m, y, izq - m * 1.5, 112.0 * e)
	_panel(r_pp)
	_txt("PANTALLA PARTIDA · HASTA 4 MANDOS", r_pp.position + Vector2(14, 24) * e, 13, AMBAR, -1, fuente)
	var cw := (r_pp.size.x - 28.0 * e - 3 * 8.0 * e) / 4.0
	for i in 4:
		var rc := Rect2(r_pp.position + Vector2(14.0 * e + i * (cw + 8.0 * e), 38.0 * e), Vector2(cw, 60.0 * e))
		var col: Color = Datos.COLORES[i]
		var dentro := i < unidos.size()
		_caja(rc, Color(col.r, col.g, col.b, 0.28 if dentro else 0.07), Color(col.r, col.g, col.b, 0.9 if dentro else 0.3), 6.0)
		_txt("J%d" % (i + 1), rc.position + Vector2(10, 24) * e, 18, col.lightened(0.3) if dentro else Color(1, 1, 1, 0.35), -1, fuente_b)
		var nom: String = (str(unidos[i]) if dentro else "pulsa ACEPTAR")
		_txt(nom, rc.position + Vector2(10, 46) * e, 11, CREMA if dentro else Color(1, 1, 1, 0.35), rc.size.x - 14.0 * e, fuente)

	# columna derecha: online
	var cx := S.x - m - minf(S.x * 0.34, 440.0 * e)
	var alto_on := (282.0 if online_txt == "" and online_ok else 318.0) + (74.0 if invitacion != "" else 0.0)
	var r_on := Rect2(cx, 92.0 * e, S.x - m - cx, alto_on * e)
	_panel(r_on)
	_txt("ONLINE", r_on.position + Vector2(16, 30) * e, 22, CREMA, -1, fuente_b)
	_txt("un jugador por móvil", r_on.position + Vector2(16 + 92, 30) * e, 12, Color(1, 1, 1, 0.5), -1, fuente)
	var bx := r_on.position.x + 16.0 * e
	var bw := r_on.size.x - 32.0 * e
	var yy := r_on.position.y + 48.0 * e
	if invitacion != "":
		var r_inv := Rect2(bx, yy, bw, 64.0 * e)
		_boton("aceptar_inv", r_inv, Color(0.2, 0.7, 0.35), Color(0.1, 0.45, 0.2), "UNIRSE A %s" % invitacion, inv_texto if inv_texto != "" else "te han invitado: el código estaba copiado", 22)
		yy += 74.0 * e
	_boton("crear", Rect2(bx, yy, bw, 56.0 * e), Color(0.35, 0.42, 0.55), Color(0.2, 0.25, 0.35), "CREAR SALA", "", 22)
	yy += 66.0 * e
	var cw2 := bw * 0.38
	campo.position = Vector2(bx, yy)
	campo.size = Vector2(cw2, 56.0 * e)
	campo.add_theme_font_size_override("font_size", int(26 * e))
	_boton("unirse", Rect2(bx + cw2 + 10.0 * e, yy, bw - cw2 - 10.0 * e, 56.0 * e), Color(0.35, 0.42, 0.55), Color(0.2, 0.25, 0.35), "UNIRSE", "", 22)
	yy += 66.0 * e
	_boton("invitar", Rect2(bx, yy, bw, 56.0 * e), VERDE, Color(0.12, 0.5, 0.22), "INVITAR A UN AMIGO", "crea sala y se lo mandas por WhatsApp", 20)
	yy += 64.0 * e
	var otxt := online_txt if online_ok else "Online no disponible en esta plataforma"
	if otxt != "":
		_txt(otxt, Vector2(bx, yy + 14.0 * e), 12, Color(0.8, 0.88, 1.0), bw, fuente)

	# versión y actualización (arriba a la derecha)
	var r_v := Rect2(cx, 22.0 * e, S.x - m - cx, 56.0 * e)
	if update_estado == "bajando":
		_panel(r_v)
		var pr := clampf(descarga, 0.0, 1.0)
		draw_rect(Rect2(r_v.position + Vector2(10, 40) * e, Vector2((r_v.size.x - 20.0 * e) * pr, 6.0 * e)), VERDE)
		_txt(update_txt + ("  %d %%" % int(pr * 100.0) if pr > 0.0 else ""), r_v.position + Vector2(14, 28) * e, 15, CREMA, r_v.size.x - 28.0 * e, fuente_b)
	elif update_estado == "nueva":
		var pul := 0.5 + 0.5 * sin(_t * 4.0)
		_boton("actualizar", r_v, VERDE.lerp(Color(0.5, 1, 0.5), pul * 0.3), Color(0.1, 0.45, 0.2), update_txt, ("se aplica al volver a abrir el juego" if update_txt.contains("LISTA") else "toca para descargar · la partida se guarda"), 18)
	else:
		_panel(r_v)
		var vt: String = {"buscando": "buscando actualizaciones…", "aldia": "estás en la última versión", "error": "sin conexión para buscar versiones", "limite": "GitHub no deja consultar ahora: prueba en un rato"}.get(update_estado, "")
		_txt("v%d" % version, r_v.position + Vector2(14, 37) * e, 24, AMBAR, -1, fuente_b)
		_txt(str(vt), r_v.position + Vector2(78, 34) * e, 12, Color(1, 1, 1, 0.55), r_v.size.x - 90.0 * e, fuente)

	# barra de abajo: gráficos, progreso, nueva partida
	var yb := S.y - 56.0 * e
	var gr := "GRÁFICOS: ALTOS · 100 coches"
	var c_g := Color(0.3, 0.3, 0.32)
	if Datos.compatible:
		gr = "GRÁFICOS: COMPATIBLE"
		c_g = Color(0.2, 0.45, 0.6)
	elif Datos.graficos_bajos:
		gr = "GRÁFICOS: BAJOS · 20 coches"
		c_g = Color(0.55, 0.42, 0.15)
	var r_g := Rect2(m, yb, 330.0 * e, 42.0 * e)
	_boton("graficos", r_g, c_g, Color(0.16, 0.16, 0.18), gr, "", 15)
	_txt("Carrera %d · progreso guardado" % carrera_num, Vector2(r_g.end.x + 18.0 * e, yb + 20.0 * e), 13, Color(1, 1, 1, 0.55), -1, fuente)
	_txt("Gráfica: " + Datos.nombre_gpu() + ("  · si lo ves todo gris, pon COMPATIBLE" if not Datos.compatible else ""),
		Vector2(r_g.end.x + 18.0 * e, yb + 38.0 * e), 11, Color(1, 1, 1, 0.4), -1, fuente)
	var r_n := Rect2(S.x - m - 270.0 * e, yb, 270.0 * e, 42.0 * e)
	if _confirmar_nueva > 0.0:
		_boton("nueva", r_n, Color(0.8, 0.18, 0.12), Color(0.5, 0.08, 0.05), "¿BORRAR TODO? TOCA OTRA VEZ", "", 13)
	else:
		_boton("nueva", r_n, Color(0.25, 0.22, 0.2), Color(0.14, 0.12, 0.11), "NUEVA PARTIDA", "", 14)
	if not tactil:
		_txt("Mando/teclado: ACEPTAR para unirte (Espacio · Enter · A) · otra vez para empezar · Motor F/Y · Garrafa R/LB",
			Vector2(m, yb - 14.0 * e), 11, Color(1, 1, 1, 0.45), S.x - 2.0 * m, fuente)


func _boton(id: String, r: Rect2, c1: Color, c2: Color, texto: String, sub: String, tam: float) -> void:
	_rects[id] = r
	var pulsado := _pulsado == id
	var rr := r.grow(-2.0 * e) if pulsado else r
	_sombra(rr)
	# degradado con esquina cortada
	var corte := 14.0 * e
	var pts := PackedVector2Array([rr.position, Vector2(rr.end.x - corte, rr.position.y), Vector2(rr.end.x, rr.position.y + corte), rr.end, Vector2(rr.position.x, rr.end.y)])
	var cols := PackedColorArray([c1.lightened(0.1), c1, c1.lerp(c2, 0.3), c2, c2.lerp(c1, 0.25)])
	draw_polygon(pts, cols)
	draw_rect(Rect2(rr.position, Vector2(rr.size.x - corte, 2.0 * e)), Color(1, 1, 1, 0.35))
	draw_rect(Rect2(rr.position, Vector2(5.0 * e, rr.size.y)), Color(1, 1, 1, 0.18))
	var tx := rr.position.x + 18.0 * e
	if sub != "":
		_txt(texto, Vector2(tx, rr.position.y + rr.size.y * 0.5 + tam * e * 0.12), tam, Color.WHITE, rr.size.x - 30.0 * e, fuente_b)
		_txt(sub, Vector2(tx, rr.position.y + rr.size.y * 0.5 + tam * e * 0.12 + 18.0 * e), 11, Color(1, 1, 1, 0.75), rr.size.x - 30.0 * e, fuente)
	else:
		_txt(texto, Vector2(tx, rr.position.y + rr.size.y * 0.5 + tam * e * 0.36), tam, Color.WHITE, rr.size.x - 30.0 * e, fuente_b)
	draw_string(fuente_b, Vector2(rr.end.x - 30.0 * e, rr.position.y + rr.size.y * 0.5 + 9.0 * e), "›", HORIZONTAL_ALIGNMENT_LEFT, -1, int(28 * e), Color(1, 1, 1, 0.7))


func _panel(r: Rect2) -> void:
	_sombra(r)
	_caja(r, FONDO, Color(1, 1, 1, 0.08), 8.0)
	var l := 12.0 * e
	var g := maxf(1.5, 2.0 * e)
	var col := Color(1, 1, 1, 0.25)
	for c in [[r.position, Vector2(1, 1)], [Vector2(r.end.x, r.position.y), Vector2(-1, 1)], [r.end, Vector2(-1, -1)], [Vector2(r.position.x, r.end.y), Vector2(1, -1)]]:
		var p: Vector2 = c[0]
		var d: Vector2 = c[1]
		draw_line(p, p + Vector2(d.x * l, 0), col, g)
		draw_line(p, p + Vector2(0, d.y * l), col, g)


var _sb := StyleBoxFlat.new()


func _caja(r: Rect2, bg: Color, borde: Color, radio := 8.0) -> void:
	_sb.bg_color = bg
	_sb.border_color = borde
	_sb.set_border_width_all(int(maxf(1.0, 1.5 * e)))
	_sb.set_corner_radius_all(int(radio * e))
	_sb.shadow_size = 0
	draw_style_box(_sb, r)


func _sombra(r: Rect2) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0, 0, 0, 0)
	s.set_corner_radius_all(int(8 * e))
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = int(10.0 * e)
	s.shadow_offset = Vector2(0, 3.0 * e)
	draw_style_box(s, r)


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
	draw_string_outline(fo, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, ts, int(maxf(2.0, 3.0 * e)), Color(0, 0, 0, 0.55 * col.a))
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
	match id:
		"jugar": jugar.emit()
		"crear": crear_sala.emit()
		"unirse": unirse.emit(campo.text)
		"aceptar_inv": unirse.emit(invitacion)
		"invitar": invitar.emit()
		"graficos": cambiar_graficos.emit()
		"actualizar": actualizar.emit()
		"nueva":
			if _confirmar_nueva > 0.0:
				_confirmar_nueva = 0.0
				nueva_partida.emit()
			else:
				_confirmar_nueva = 3.0
