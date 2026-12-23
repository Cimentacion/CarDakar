extends Control
## Interfaz del golfista: barra de fuerza, palo, metros y qué hay que hacer.

const PALOS := preload("res://scripts/Golf.gd").PALOS

var coche: CocheSim
var con_tactil := false
var _t := 0.0


func _process(dt: float) -> void:
	_t += dt
	visible = coche != null and coche.golf != null and coche.golf.fase != "libre" and coche.volcado_t <= 0.0
	if visible:
		queue_redraw()


func _txt(p: Vector2, s: String, tam: int, col: Color, alin := HORIZONTAL_ALIGNMENT_CENTER, ancho := 600.0) -> void:
	var f := ThemeDB.fallback_font
	var x := p.x - (ancho * 0.5 if alin == HORIZONTAL_ALIGNMENT_CENTER else 0.0)
	draw_string_outline(f, Vector2(x, p.y), s, alin, ancho, tam, maxi(3, tam / 5), Color(0.03, 0.05, 0.03, 0.9))
	draw_string(f, Vector2(x, p.y), s, alin, ancho, tam, col)


func _draw() -> void:
	var g = coche.golf
	var e := clampf(size.y / 640.0, 0.55, 1.7)
	var w := minf(380.0 * e, size.x * 0.4)
	var h := 26.0 * e
	var c := Vector2(size.x * 0.5, 132.0 * e)
	if g.fase != "apunta":
		return
	var r := Rect2(c - Vector2(w * 0.5, 0), Vector2(w, h))
	# placa
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.09, 0.05, 0.72)
	sb.set_corner_radius_all(int(12 * e))
	draw_style_box(sb, r.grow_individual(14 * e, 44 * e, 14 * e, 30 * e))
	# barra: de verde a rojo, con la zona buena al final
	var n := 40
	for i in n:
		var u := float(i) / n
		var lleno: bool = u < float(g.pot)
		var col := Color(0.25, 0.85, 0.3).lerp(Color(1.0, 0.85, 0.1), clampf(u * 1.8, 0.0, 1.0)).lerp(Color(1.0, 0.25, 0.1), clampf(u * 2.4 - 1.35, 0.0, 1.0))
		if not lleno:
			col = Color(col.r * 0.25, col.g * 0.25, col.b * 0.25, 0.8)
		draw_rect(Rect2(r.position + Vector2(w * u, 0), Vector2(w / n - 1.5 * e, h)), col)
	var zona := Rect2(r.position + Vector2(w * 0.95, -4 * e), Vector2(w * 0.05, h + 8 * e))
	draw_rect(zona, Color(1.0, 0.9, 0.35, 0.35 + 0.3 * absf(sin(_t * 6.0))))
	draw_rect(zona, Color(1.0, 0.92, 0.4), false, 2.0 * e)
	for u in [0.25, 0.5, 0.75]:
		draw_line(r.position + Vector2(w * u, 0), r.position + Vector2(w * u, h), Color(1, 1, 1, 0.5), 1.5 * e)
	# la bola, por donde va la fuerza
	var x := r.position.x + w * float(g.pot)
	draw_circle(Vector2(x, r.position.y + h * 0.5), h * 0.62, Color(0.05, 0.08, 0.05))
	draw_circle(Vector2(x, r.position.y + h * 0.5), h * 0.52, Color(1, 1, 1))
	for q in [Vector2(-0.18, -0.12), Vector2(0.14, -0.2), Vector2(0.05, 0.12), Vector2(-0.12, 0.2), Vector2(0.24, 0.08)]:
		draw_circle(Vector2(x, r.position.y + h * 0.5) + q * h, h * 0.055, Color(0.78, 0.8, 0.82))
	var col_t := Color(1, 1, 1)
	_txt(r.position + Vector2(4 * e, -10 * e), str(g.palo()), int(24 * e), Color(0.75, 1.0, 0.75), HORIZONTAL_ALIGNMENT_LEFT)
	_txt(Vector2(r.end.x - 300 * e, r.position.y - 10 * e), "%d m" % int(g.largo), int(30 * e), col_t, HORIZONTAL_ALIGNMENT_RIGHT, 300 * e)
	var que := "MANTÉN GAS PARA CARGAR"
	if g.cargando:
		que = "¡SUELTA!" if float(g.pot) > 0.9 else "SUELTA GAS PARA PEGARLE"
	if not coche.motor_on:
		que = "SIN MOTOR NO LLEGA LEJOS"
	_txt(Vector2(c.x, r.end.y + 21 * e), que, int(17 * e), Color(1.0, 0.92, 0.55) if not (g.cargando and float(g.pot) > 0.9) else Color(1, 0.4, 0.25))
