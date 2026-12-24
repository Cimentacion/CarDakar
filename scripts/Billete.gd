extends RefCounted
## El billete de cartón con lo que llevan ganado los vagones: viajeros, euros y, al recibir un golpe, lo que se pierde

const PAPEL := Color(0.96, 0.86, 0.62)
const TINTA := Color(0.24, 0.12, 0.08)
const VERDE := Color(0.08, 0.42, 0.2)
const ROJO := Color(0.86, 0.12, 0.08)


static func pinta(ci: Control, f: Font, o: Vector2, e: float, c: CocheSim) -> void:
	var vende := int(c.st.get("vende", 0)) > 0
	if int(c.pasaje[1]) <= 0 and not vende:
		return
	var w := 178.0 * e
	var h := 54.0 * e
	var golpe := clampf((c.multa_t - 0.9) / 0.7, 0.0, 1.0)
	o += Vector2(sin(c.multa_t * 70.0) * 5.0 * golpe * e, 0)
	var caja := PackedVector2Array()
	# cantos con el mordisco redondo de los billetes
	var r := 8.0 * e
	for q in [[Vector2(0, 0), 0.0], [Vector2(w, 0), PI * 0.5], [Vector2(w, h), PI], [Vector2(0, h), PI * 1.5]]:
		for i in 5:
			var a := float(q[1]) + PI * 0.5 * (1.0 - i / 4.0)
			caja.push_back(o + (q[0] as Vector2) + Vector2(cos(a), sin(a)) * r)
	var som := PackedVector2Array()
	for p in caja:
		som.push_back(p + Vector2(2, 4) * e)
	ci.draw_colored_polygon(som, Color(0, 0, 0, 0.35))
	ci.draw_colored_polygon(caja, PAPEL.lerp(Color(1.0, 0.6, 0.5), golpe))
	ci.draw_rect(Rect2(o + Vector2(12, 5) * e, Vector2(w - 24 * e, h - 10 * e)), Color(TINTA.r, TINTA.g, TINTA.b, 0.5), false, maxf(1.0, 1.4 * e))
	# muñequito y cuántos van
	var p0 := o + Vector2(27, 18) * e
	ci.draw_circle(p0, 5.5 * e, TINTA)
	ci.draw_colored_polygon(PackedVector2Array([p0 + Vector2(-9, 21) * e, p0 + Vector2(-8, 10) * e, p0 + Vector2(-4, 6.5) * e, p0 + Vector2(4, 6.5) * e, p0 + Vector2(8, 10) * e, p0 + Vector2(9, 21) * e]), TINTA)
	ci.draw_string(f, o + Vector2(41, 33) * e, str(int(c.pasaje[0]) + c.ventas), HORIZONTAL_ALIGNMENT_LEFT, -1, int(maxf(9.0, 18.0 * e)), TINTA)
	ci.draw_string(f, o + Vector2(0, 35) * e, "%d €" % int(c.billetes), HORIZONTAL_ALIGNMENT_RIGHT, w - 20 * e, int(maxf(10.0, 24.0 * e)), VERDE.lerp(ROJO, golpe))
	if c.venta_t > 0.0 and c.venta_v > 0:
		var uv := 1.0 - c.venta_t / 1.6
		var qv := o + Vector2(w + 10 * e, (36 - 16 * uv) * e)
		var av := clampf(c.venta_t * 2.5, 0.0, 1.0)
		var fv := int(maxf(11.0, 27.0 * e))
		ci.draw_string_outline(f, qv, "+%d €" % c.venta_v, HORIZONTAL_ALIGNMENT_LEFT, -1, fv, int(maxf(3.0, 6.0 * e)), Color(0, 0, 0, 0.75 * av))
		ci.draw_string(f, qv, "+%d €" % c.venta_v, HORIZONTAL_ALIGNMENT_LEFT, -1, fv, Color(0.45, 1.0, 0.45, av))
	elif c.multa_t > 0.0 and c.multa_v > 0:
		var u := 1.0 - c.multa_t / 1.6
		var q := o + Vector2(w + 10 * e, (36 - 16 * u) * e)
		var a := clampf(c.multa_t * 2.5, 0.0, 1.0)
		var t := "−%d €" % c.multa_v
		var fs := int(maxf(11.0, 27.0 * e))
		ci.draw_string_outline(f, q, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, int(maxf(3.0, 6.0 * e)), Color(0, 0, 0, 0.75 * a))
		ci.draw_string(f, q, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 0.36, 0.28, a))
