extends Control
## Lo que se ve encima en el circuito de neón: vuelta y tiempos, puesto, velocidad en grande, barra de gasolina y el plano de la pista
## con los coches. Se pinta en la misma capa que el cuadro del coche (15 veces por segundo).

const Billete := preload("res://scripts/Billete.gd")
const Neon := preload("res://scripts/Neon.gd")
var coche: CocheSim
var carrera
var con_tactil := false
var e := 1.0
var _f: Font = ThemeDB.fallback_font
var _pts := PackedVector2Array()
var _caja := Rect2()

const CIAN := Color(0.35, 0.93, 1.0)
const ROSA := Color(1.0, 0.32, 0.78)
const ORO := Color(1.0, 0.8, 0.25)


func _txt(t: String, p: Vector2, tam: float, col: Color, al := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
	var fs := int(maxf(8.0, tam * e))
	draw_string_outline(_f, p, t, al, w, fs, int(maxf(3.0, tam * e * 0.2)), Color(0.03, 0.0, 0.1, 0.9))
	draw_string(_f, p, t, al, w, fs, col)


## Placa inclinada
func _placa(r: Rect2, col: Color, inc := 10.0) -> void:
	var i := inc * e
	var q := PackedVector2Array([r.position + Vector2(i, 0), Vector2(r.end.x + i, r.position.y), Vector2(r.end.x - i * 0.0, r.end.y), Vector2(r.position.x, r.end.y)])
	draw_colored_polygon(q, Color(0.04, 0.02, 0.12, 0.62))
	q.push_back(q[0])
	draw_polyline(q, col, maxf(1.5, 2.0 * e), true)


func _draw() -> void:
	if coche == null or carrera == null:
		return
	var s := size
	e = clampf(minf(s.y / 720.0, s.x / 1280.0), 0.42, 1.6)
	var m := 22.0 * e
	# vuelta y tiempos
	var r := Rect2(m, m, 250 * e, 96 * e)
	_placa(r, CIAN)
	_txt("VUELTA", r.position + Vector2(20, 26) * e, 17, CIAN)
	_txt("%d" % (maxi(0, coche.ll_vuelta) + 1), r.position + Vector2(20, 80) * e, 56, Color.WHITE)
	var tv: float = maxf(0.0, carrera.tiempo - coche.ll_t0)
	_txt("%d:%05.2f" % [int(tv) / 60, fmod(tv, 60.0)], r.position + Vector2(84, 56) * e, 30, Color.WHITE)
	if coche.ll_mejor > 0.0:
		_txt("MEJOR %d:%05.2f" % [int(coche.ll_mejor) / 60, fmod(coche.ll_mejor, 60.0)], r.position + Vector2(84, 82) * e, 17, ORO)
	else:
		_txt("CIRCUITO DE NEÓN", r.position + Vector2(84, 82) * e, 14, ROSA)
	Billete.pinta(self, _f, Vector2(m + 276 * e, m), e, coche)
	# puesto y reloj
	var w := 236.0 * e
	r = Rect2(s.x - m - w - 10 * e, m, w, 96 * e)
	_placa(r, ROSA)
	var pu := "%d" % coche.puesto
	_txt(pu, r.position + Vector2(20, 76) * e, 62, ORO if coche.puesto <= 3 else Color.WHITE)
	_txt("/%d" % carrera.n_coches, r.position + Vector2(24 * e + _f.get_string_size(pu, HORIZONTAL_ALIGNMENT_LEFT, -1, int(62 * e)).x, 76 * e), 20, ROSA)
	var q: float = carrera.restante()
	_txt("%d:%02d" % [int(q) / 60, int(q) % 60], Vector2(r.position.x, r.position.y + 76 * e), 34, Color(1.0, 0.35, 0.3) if q < 10.0 else Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, w - 12 * e)
	_txt("PUESTO", r.position + Vector2(20, 24) * e, 14, ROSA)
	_txt("QUEDAN", Vector2(r.position.x, r.position.y + 24 * e), 14, ROSA, HORIZONTAL_ALIGNMENT_RIGHT, w - 8 * e)
	# velocidad
	var cx := s.x * 0.5
	var kmh := int(absf(coche.vf) * 3.6)
	var y := s.y - 22.0 * e
	r = Rect2(cx - 190 * e, y - 82 * e, 380 * e, 76 * e)
	_placa(r, CIAN if coche.ll_pad <= 0.0 else ORO, 14.0)
	_txt("%d" % kmh, Vector2(r.position.x, y - 24 * e), 62, Color.WHITE if coche.ll_pad <= 0.0 else ORO, HORIZONTAL_ALIGNMENT_RIGHT, 220 * e)
	_txt("km/h", Vector2(r.position.x + 230 * e, y - 24 * e), 24, CIAN)
	var k := clampf(absf(coche.vf) / (float(coche.st["top_caja"]) * 1.35), 0.0, 1.0)
	for i in 26:
		var x0 := r.position.x + (18 + i * 13.4) * e
		var on := float(i) / 26.0 < k
		draw_rect(Rect2(x0, y - 17 * e, 9.5 * e, 7 * e), (CIAN.lerp(ROSA, i / 25.0) if on else Color(1, 1, 1, 0.13)))
	# gasolina
	var g := clampf(coche.combustible / maxf(0.1, float(coche.st["deposito"])), 0.0, 1.0)
	var bg := Rect2(r.position.x + 292 * e, y - 62 * e, 78 * e, 14 * e)
	var cg := Color(1.0, 0.3, 0.3) if g < 0.2 else (Color(0.35, 1.0, 0.6) if coche.ll_recarga <= 0.0 else Color.WHITE)
	draw_rect(bg, Color(1, 1, 1, 0.14))
	draw_rect(Rect2(bg.position, Vector2(bg.size.x * g, bg.size.y)), cg)
	_txt("GASOLINA", bg.position + Vector2(0, 32) * e, 13, cg)
	_plano(Rect2(m, 140 * e, 190 * e, 150 * e) if not con_tactil else Rect2(s.x * 0.5 - 95 * e, 18 * e, 190 * e, 120 * e))


## La pista desde arriba y dónde va cada uno
func _plano(r: Rect2) -> void:
	if _pts.is_empty():
		var a := Vector2.INF
		var b := -Vector2.INF
		var i := 0
		while i < Neon.P.size():
			var p := Vector2(-Neon.P[i].x, -Neon.P[i].z)
			_pts.push_back(p)
			a = a.min(p)
			b = b.max(p)
			i += 40
		_caja = Rect2(a, b - a)
	var k := minf(r.size.x / _caja.size.x, r.size.y / _caja.size.y)
	var o := r.get_center() - _caja.get_center() * k
	var q := PackedVector2Array()
	for p in _pts:
		q.push_back(p * k + o)
	q.push_back(q[0])
	draw_polyline(q, Color(0.03, 0.0, 0.1, 0.7), 9.0 * e, true)
	draw_polyline(q, Color(0.75, 0.8, 1.0, 0.85), 3.4 * e, true)
	for c: CocheSim in carrera.coches:
		if not c.es_jugador:
			draw_rect(Rect2(Vector2(-c.pos.x, -c.pos.z) * k + o - Vector2(1.6, 1.6) * e, Vector2(3.2, 3.2) * e), Color(1.0, 0.4, 0.7, 0.9))
	for c: CocheSim in carrera.jugadores_coches:
		var p := Vector2(-c.pos.x, -c.pos.z) * k + o
		draw_circle(p, 7.0 * e, Color(0.03, 0.0, 0.1))
		draw_circle(p, 5.0 * e, c.color)
