extends Control
## Pantalla de fin de carrera: clasificación a la izquierda, lo que has cobrado (con el desglose del negocio) a la derecha,
## el mercado de los rivales abajo y un botón grande para ir al taller (cada jugador va cuando quiere).

signal ir_taller

var titulo := ""
var subtitulo := ""
var filas: Array = []        # [{pos, nombre, metros, kmh, jugador: -1 o índice, color}]
var tarjetas: Array = []     # [{nombre, puesto, de, desglose: [[texto, €]], total, saldo, volcadas, color}]
var mercado: Array = []
var listo := true            # el taller de la siguiente carrera ya está preparado
var esperando := false       # ha pulsado y espera a que se prepare
var _t := 0.0
var _r_boton := Rect2()
var fuente: Font


func _ready() -> void:
	fuente = ThemeDB.fallback_font
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)


func mostrar() -> void:
	_t = 0.0
	esperando = false
	visible = true
	queue_redraw()


func _process(dt: float) -> void:
	if visible:
		_t += dt
		queue_redraw()


func _gui_input(ev: InputEvent) -> void:
	var pulsa: bool = (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) or (ev is InputEventScreenTouch and ev.pressed)
	if pulsa and _t > 0.8 and _r_boton.has_point(ev.position):
		preload("res://scripts/Audio.gd").ui("clic", 0.6)
		ir_taller.emit()
		accept_event()


func pulsar() -> void:
	if _t > 0.8:
		ir_taller.emit()


func _txt(pos: Vector2, s: String, tam: int, col: Color, ancho := -1.0, alin := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(fuente, pos + Vector2(2, 2), s, alin, ancho, tam, Color(0, 0, 0, 0.55 * col.a))
	draw_string(fuente, pos, s, alin, ancho, tam, col)


func _caja(r: Rect2, c: Color, borde := Color(1, 1, 1, 0.08)) -> void:
	draw_rect(r, c)
	draw_rect(r, borde, false, 2.0)


func _draw() -> void:
	var W := size.x
	var H := size.y
	var e := clampf(minf(W / 1280.0, H / 720.0), 0.6, 2.0)
	# fondo: oscuro con franjas en diagonal y viñeta
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.04, 0.035, 0.93))
	var k := 0.0
	while k < W + H:
		draw_line(Vector2(k, 0), Vector2(k - H, H), Color(1, 0.75, 0.3, 0.025), 18.0 * e)
		k += 70.0 * e
	# cabecera
	var aparece := clampf(_t * 3.0, 0.0, 1.0)
	var hc := 92.0 * e
	draw_rect(Rect2(0, 0, W, hc), Color(0.75, 0.32, 0.08, 0.9 * aparece))
	draw_rect(Rect2(0, hc - 6.0 * e, W, 6.0 * e), Color(1, 0.78, 0.3, aparece))
	_txt(Vector2(28 * e, 52 * e), titulo, int(40 * e), Color(1, 1, 1, aparece))
	_txt(Vector2(30 * e, 80 * e), subtitulo, int(18 * e), Color(1, 0.9, 0.75, 0.9 * aparece))

	# clasificación
	var x0 := 24.0 * e
	var y0 := hc + 18.0 * e
	var ancho_t := minf(W * 0.52, 700.0 * e)
	var alto_f := 34.0 * e
	_caja(Rect2(x0, y0, ancho_t, alto_f * (filas.size() + 1) + 10.0 * e), Color(0, 0, 0, 0.35))
	_txt(Vector2(x0 + 14 * e, y0 + 24 * e), "CLASIFICACIÓN", int(17 * e), Color(1, 0.8, 0.4))
	_txt(Vector2(x0 + ancho_t - 230 * e, y0 + 24 * e), "METROS", int(14 * e), Color(1, 1, 1, 0.5))
	_txt(Vector2(x0 + ancho_t - 110 * e, y0 + 24 * e), "KM/H MÁX", int(14 * e), Color(1, 1, 1, 0.5))
	for i in filas.size():
		var f: Dictionary = filas[i]
		var sale := clampf((_t - 0.15 - i * 0.05) * 5.0, 0.0, 1.0)
		if sale <= 0.0:
			continue
		var fy := y0 + alto_f * (i + 1) + 6.0 * e
		var desp := (1.0 - sale) * -60.0 * e
		var rf := Rect2(x0 + 6 * e + desp, fy, ancho_t - 12 * e, alto_f - 4 * e)
		var es_j := int(f.get("jugador", -1)) >= 0
		var c_fila := Color(f.get("color", Color(1, 0.8, 0.3))) if es_j else Color(1, 1, 1)
		draw_rect(rf, Color(c_fila.r, c_fila.g, c_fila.b, 0.28 * sale) if es_j else Color(1, 1, 1, (0.06 if i % 2 == 0 else 0.03) * sale))
		var p := int(f["pos"])
		var c_med: Color = [Color(1.0, 0.8, 0.2), Color(0.8, 0.82, 0.86), Color(0.85, 0.5, 0.25)][p - 1] if p <= 3 else Color(0.3, 0.3, 0.32)
		var rm := Rect2(rf.position.x + 4 * e, rf.position.y + 3 * e, 46 * e, rf.size.y - 6 * e)
		draw_rect(rm, Color(c_med.r, c_med.g, c_med.b, sale))
		_txt(Vector2(rm.position.x, rm.position.y + rm.size.y * 0.78), "%dº" % p, int(17 * e), Color(0.1, 0.08, 0.05, sale) if p <= 3 else Color(1, 1, 1, sale), rm.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		_txt(Vector2(rf.position.x + 62 * e, rf.position.y + rf.size.y * 0.72), str(f["nombre"]), int(18 * e), Color(c_fila.r, c_fila.g, c_fila.b, sale), ancho_t - 320 * e)
		_txt(Vector2(rf.end.x - 230 * e, rf.position.y + rf.size.y * 0.72), ("%d" % int(f["metros"])) if float(f.get("llega", -1.0)) < 0.0 else "%d:%04.1f" % [int(float(f["llega"]) / 60.0), fmod(float(f["llega"]), 60.0)], int(17 * e), Color(1, 1, 1, 0.85 * sale))
		_txt(Vector2(rf.end.x - 104 * e, rf.position.y + rf.size.y * 0.72), "%d" % int(f["kmh"]), int(17 * e), Color(1, 1, 1, 0.85 * sale))

	# tarjetas de los jugadores: puesto en grande y el dinero cobrado, que va subiendo
	var xc := x0 + ancho_t + 20.0 * e
	var ac := W - xc - 24.0 * e
	var yc := y0
	var alto_c := minf(330.0 * e, (H - y0 - 130.0 * e) / maxf(1.0, tarjetas.size()) - 12.0 * e)
	for i in tarjetas.size():
		var tj: Dictionary = tarjetas[i]
		var col: Color = tj.get("color", Color(1, 0.8, 0.3))
		var rc := Rect2(xc, yc, ac, alto_c)
		_caja(rc, Color(0.1, 0.08, 0.06, 0.92), Color(col.r, col.g, col.b, 0.8))
		draw_rect(Rect2(rc.position, Vector2(8 * e, rc.size.y)), col)
		var compacta := alto_c < 240.0 * e
		_txt(rc.position + Vector2(22 * e, 30 * e), str(tj["nombre"]), int(18 * e), col.lightened(0.3))
		var pt := int(tj["puesto"])
		_txt(rc.position + Vector2(20 * e, (78 if compacta else 96) * e), "%dº" % pt, int((52 if compacta else 72) * e), Color(1, 0.85, 0.35) if pt <= 3 else Color.WHITE)
		_txt(rc.position + Vector2(22 * e, (100 if compacta else 124) * e), "de %d coches" % int(tj["de"]), int(15 * e), Color(1, 1, 1, 0.6))
		if int(tj.get("volcadas", 0)) > 0:
			_txt(rc.position + Vector2(22 * e, (120 if compacta else 146) * e), "volcó %d %s" % [tj["volcadas"], "vez" if int(tj["volcadas"]) == 1 else "veces"], int(14 * e), Color(1, 0.55, 0.4))
		# desglose a la derecha de la tarjeta
		var xd := rc.position.x + rc.size.x * 0.42
		var ad := rc.size.x * 0.55
		var yd := rc.position.y + 30 * e
		var paso := (20.0 if compacta else 26.0) * e
		for linea in tj["desglose"]:
			if int(linea[1]) == 0:
				continue
			_txt(Vector2(xd, yd), str(linea[0]), int(15 * e), Color(1, 1, 1, 0.75), ad * 0.62)
			_txt(Vector2(xd, yd), "+%s €" % _miles(int(linea[1])), int(15 * e), Color(0.7, 1.0, 0.6), ad, HORIZONTAL_ALIGNMENT_RIGHT)
			yd += paso
		draw_line(Vector2(xd, yd - paso * 0.45), Vector2(xd + ad, yd - paso * 0.45), Color(1, 1, 1, 0.25), 2.0)
		var cuenta := int(float(tj["total"]) * clampf((_t - 0.4) / 1.2, 0.0, 1.0))
		_txt(Vector2(xd, yd + 14 * e), "COBRAS", int(16 * e), Color(1, 0.85, 0.4))
		_txt(Vector2(xd, yd + 18 * e), "+%s €" % _miles(cuenta), int((26 if compacta else 34) * e), Color(0.55, 1.0, 0.45), ad, HORIZONTAL_ALIGNMENT_RIGHT)
		_txt(Vector2(xd, yd + (40 if compacta else 50) * e), "Tienes %s €" % _miles(int(tj["saldo"])), int(15 * e), Color(1, 1, 1, 0.7), ad, HORIZONTAL_ALIGNMENT_RIGHT)
		yc += alto_c + 12.0 * e

	# mercado de rivales
	var ym := H - 108.0 * e
	var tm := "MERCADO · "
	if mercado.is_empty():
		tm += "los rivales no se han comprado nada"
	else:
		var partes: Array = []
		for i in mini(4, mercado.size()):
			partes.append(str(mercado[i]))
		tm += "  ·  ".join(partes)
		if mercado.size() > 4:
			tm += "  ·  y %d compras más" % (mercado.size() - 4)
	_txt(Vector2(x0, ym), tm, int(14 * e), Color(0.7, 0.88, 1.0, 0.85), W - x0 * 2.0 - 380 * e)

	# botón del taller
	var bw := 340.0 * e
	var bh := 74.0 * e
	_r_boton = Rect2(W - bw - 24 * e, H - bh - 20 * e, bw, bh)
	var pulso := 0.5 + 0.5 * sin(_t * 5.0)
	var c_b := Color(0.2, 0.62, 0.3) if listo else Color(0.35, 0.33, 0.3)
	if esperando and not listo:
		c_b = Color(0.55, 0.45, 0.2)
	draw_rect(_r_boton.grow(4 * e * pulso), Color(c_b.r, c_b.g, c_b.b, 0.25))
	_caja(_r_boton, c_b, Color(1, 1, 1, 0.35))
	var tb := "IR AL TALLER  ▶" if listo else ("PREPARANDO EL TALLER…" if esperando else "IR AL TALLER  ▶")
	_txt(Vector2(_r_boton.position.x, _r_boton.position.y + bh * 0.64), tb, int(24 * e), Color.WHITE, bw, HORIZONTAL_ALIGNMENT_CENTER)
	if not listo:
		_txt(Vector2(_r_boton.position.x, _r_boton.end.y + 16 * e), "se está generando la siguiente carrera", int(13 * e), Color(1, 1, 1, 0.55), bw, HORIZONTAL_ALIGNMENT_CENTER)


func _miles(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out
