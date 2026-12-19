class_name Icono
extends Control
## Dibujo vectorial de una pieza (sin imágenes): turbo, inyector, rueda, motor, alerón, mina...

var tipo := "motor":
	set(v):
		tipo = v
		queue_redraw()
var color := Color(0.9, 0.9, 0.9):
	set(v):
		color = v
		queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var s := minf(size.x, size.y)
	if s < 4.0:
		return
	var o := (size - Vector2(s, s)) * 0.5
	var c := color
	var os := c.darkened(0.55)
	var lw := maxf(1.5, s * 0.045)
	var P := func(x: float, y: float) -> Vector2: return o + Vector2(x, y) * s
	match tipo:
		"motor", "bloque":
			draw_rect(Rect2(P.call(0.15, 0.4), Vector2(0.7, 0.45) * s), os)
			draw_rect(Rect2(P.call(0.18, 0.43), Vector2(0.64, 0.39) * s), c)
			for i in 4:
				draw_rect(Rect2(P.call(0.2 + i * 0.16, 0.18), Vector2(0.11, 0.24) * s), c.lightened(0.15))
				draw_circle(P.call(0.255 + i * 0.16, 0.18), s * 0.055, os)
			draw_rect(Rect2(P.call(0.05, 0.55), Vector2(0.1, 0.12) * s), os)
		"turbo", "compresor":
			draw_circle(P.call(0.45, 0.55), s * 0.3, os)
			draw_circle(P.call(0.45, 0.55), s * 0.26, c)
			for k in 6:
				var a := TAU * k / 6.0
				draw_line(P.call(0.45, 0.55), P.call(0.45 + cos(a) * 0.22, 0.55 + sin(a) * 0.22), os, lw)
			draw_circle(P.call(0.45, 0.55), s * 0.06, os)
			draw_rect(Rect2(P.call(0.62, 0.2), Vector2(0.28, 0.16) * s), c.darkened(0.2))
			if tipo == "compresor":
				draw_rect(Rect2(P.call(0.1, 0.12), Vector2(0.2, 0.2) * s), c.darkened(0.3))
		"inyector":
			draw_rect(Rect2(P.call(0.4, 0.08), Vector2(0.2, 0.55) * s), c)
			draw_rect(Rect2(P.call(0.35, 0.3), Vector2(0.3, 0.08) * s), os)
			draw_colored_polygon(PackedVector2Array([P.call(0.4, 0.63), P.call(0.6, 0.63), P.call(0.52, 0.8), P.call(0.48, 0.8)]), os)
			for k in 3:
				draw_line(P.call(0.5, 0.82), P.call(0.35 + k * 0.15, 0.95), Color(0.9, 0.75, 0.3), lw)
		"carburador", "bomba":
			draw_rect(Rect2(P.call(0.2, 0.35), Vector2(0.6, 0.45) * s), c)
			draw_circle(P.call(0.37, 0.3), s * 0.12, os)
			draw_circle(P.call(0.63, 0.3), s * 0.12, os)
			draw_line(P.call(0.1, 0.6), P.call(0.2, 0.6), os, lw * 2)
		"filtro", "admision":
			draw_colored_polygon(PackedVector2Array([P.call(0.15, 0.25), P.call(0.65, 0.35), P.call(0.65, 0.65), P.call(0.15, 0.75)]), c)
			for k in 5:
				draw_line(P.call(0.22 + k * 0.09, 0.3), P.call(0.22 + k * 0.09, 0.7), os, lw)
			draw_rect(Rect2(P.call(0.65, 0.42), Vector2(0.25, 0.16) * s), os)
		"intercooler", "radiador":
			draw_rect(Rect2(P.call(0.12, 0.25), Vector2(0.76, 0.5) * s), os)
			for k in 9:
				draw_line(P.call(0.16 + k * 0.08, 0.28), P.call(0.16 + k * 0.08, 0.72), c, lw)
		"bujia":
			draw_rect(Rect2(P.call(0.42, 0.1), Vector2(0.16, 0.3) * s), Color(0.95, 0.95, 0.92))
			draw_rect(Rect2(P.call(0.36, 0.4), Vector2(0.28, 0.14) * s), os)
			draw_rect(Rect2(P.call(0.44, 0.54), Vector2(0.12, 0.25) * s), c)
			draw_line(P.call(0.5, 0.79), P.call(0.6, 0.88), c, lw)
		"levas":
			draw_line(P.call(0.08, 0.5), P.call(0.92, 0.5), os, lw * 2)
			for k in 4:
				draw_circle(P.call(0.2 + k * 0.2, 0.5), s * 0.1, c)
				draw_circle(P.call(0.2 + k * 0.2, 0.4 + (k % 2) * 0.2), s * 0.06, c)
		"culata":
			draw_rect(Rect2(P.call(0.1, 0.35), Vector2(0.8, 0.3) * s), c)
			for k in 4:
				draw_circle(P.call(0.2 + k * 0.2, 0.5), s * 0.07, os)
		"escape":
			draw_rect(Rect2(P.call(0.1, 0.45), Vector2(0.6, 0.14) * s), c)
			draw_circle(P.call(0.75, 0.52), s * 0.1, os)
			for k in 3:
				draw_circle(P.call(0.82 + k * 0.05, 0.3 - k * 0.08), s * (0.06 + k * 0.03), Color(0.4, 0.4, 0.4, 0.8))
		"nitro":
			draw_rect(Rect2(P.call(0.33, 0.22), Vector2(0.34, 0.66) * s), c)
			draw_rect(Rect2(P.call(0.43, 0.1), Vector2(0.14, 0.12) * s), os)
			draw_string(ThemeDB.fallback_font, P.call(0.36, 0.62), "N2O", HORIZONTAL_ALIGNMENT_LEFT, -1, int(s * 0.15), os)
		"cohete":
			draw_colored_polygon(PackedVector2Array([P.call(0.3, 0.2), P.call(0.7, 0.2), P.call(0.85, 0.6), P.call(0.15, 0.6)]), c)
			draw_colored_polygon(PackedVector2Array([P.call(0.3, 0.6), P.call(0.7, 0.6), P.call(0.5, 0.95)]), Color(1, 0.55, 0.1))
		"caja":
			_engranaje(P.call(0.38, 0.45), s * 0.24, c, os)
			_engranaje(P.call(0.68, 0.62), s * 0.16, c.lightened(0.15), os)
		"embrague":
			draw_circle(P.call(0.5, 0.5), s * 0.36, os)
			draw_circle(P.call(0.5, 0.5), s * 0.3, c)
			draw_circle(P.call(0.5, 0.5), s * 0.1, os)
		"diferencial":
			_engranaje(P.call(0.5, 0.5), s * 0.22, c, os)
			draw_line(P.call(0.05, 0.5), P.call(0.95, 0.5), os, lw * 2)
		"muelle":
			var pts := PackedVector2Array()
			for k in 13:
				pts.append(P.call(0.3 if k % 2 == 0 else 0.7, 0.1 + k * 0.065))
			draw_polyline(pts, c, lw * 1.6)
		"volante":
			draw_arc(P.call(0.5, 0.5), s * 0.36, 0, TAU, 28, c, lw * 2)
			draw_line(P.call(0.14, 0.5), P.call(0.86, 0.5), c, lw * 1.5)
			draw_line(P.call(0.5, 0.5), P.call(0.5, 0.86), c, lw * 1.5)
		"jaula":
			draw_polyline(PackedVector2Array([P.call(0.1, 0.85), P.call(0.25, 0.2), P.call(0.75, 0.2), P.call(0.9, 0.85)]), c, lw * 2)
			draw_line(P.call(0.25, 0.2), P.call(0.9, 0.85), c, lw)
		"bajos":
			draw_colored_polygon(PackedVector2Array([P.call(0.05, 0.55), P.call(0.95, 0.55), P.call(0.85, 0.75), P.call(0.15, 0.75)]), c)
			for k in 4:
				draw_circle(P.call(0.25 + k * 0.17, 0.65), s * 0.03, os)
		"lastre":
			for k in 3:
				draw_rect(Rect2(P.call(0.1 + k * 0.28, 0.45 - (k % 2) * 0.1), Vector2(0.25, 0.35) * s), c.darkened(k * 0.1))
		"llanta", "rueda":
			draw_circle(P.call(0.5, 0.5), s * 0.42, Color(0.1, 0.1, 0.1))
			draw_circle(P.call(0.5, 0.5), s * 0.26, c)
			for k in 5:
				var a2 := TAU * k / 5.0
				draw_line(P.call(0.5, 0.5), P.call(0.5 + cos(a2) * 0.24, 0.5 + sin(a2) * 0.24), os, lw)
			if tipo == "rueda":
				for k in 12:
					var a3 := TAU * k / 12.0
					draw_line(P.call(0.5 + cos(a3) * 0.36, 0.5 + sin(a3) * 0.36), P.call(0.5 + cos(a3) * 0.44, 0.5 + sin(a3) * 0.44), Color(0.25, 0.25, 0.25), lw * 1.5)
		"aleron":
			draw_rect(Rect2(P.call(0.1, 0.25), Vector2(0.8, 0.12) * s), c)
			draw_rect(Rect2(P.call(0.25, 0.37), Vector2(0.06, 0.35) * s), os)
			draw_rect(Rect2(P.call(0.69, 0.37), Vector2(0.06, 0.35) * s), os)
		"carenado", "difusor":
			draw_colored_polygon(PackedVector2Array([P.call(0.05, 0.7), P.call(0.3, 0.4), P.call(0.8, 0.35), P.call(0.95, 0.7)]), c)
			for k in 3:
				draw_line(P.call(0.0, 0.25 + k * 0.1), P.call(0.25, 0.25 + k * 0.1), Color(1, 1, 1, 0.5), lw)
		"deposito", "garrafa":
			draw_rect(Rect2(P.call(0.22, 0.25), Vector2(0.56, 0.65) * s), c)
			draw_rect(Rect2(P.call(0.55, 0.12), Vector2(0.15, 0.15) * s), os)
			draw_line(P.call(0.3, 0.35), P.call(0.7, 0.8), os, lw)
			draw_line(P.call(0.7, 0.35), P.call(0.3, 0.8), os, lw)
		"carroceria", "pintura":
			draw_colored_polygon(PackedVector2Array([P.call(0.05, 0.65), P.call(0.95, 0.65), P.call(0.92, 0.48), P.call(0.7, 0.45),
				P.call(0.6, 0.28), P.call(0.3, 0.28), P.call(0.2, 0.45), P.call(0.06, 0.5)]), c)
			draw_colored_polygon(PackedVector2Array([P.call(0.33, 0.32), P.call(0.57, 0.32), P.call(0.64, 0.45), P.call(0.27, 0.45)]), os)
			draw_circle(P.call(0.25, 0.68), s * 0.1, Color(0.1, 0.1, 0.1))
			draw_circle(P.call(0.75, 0.68), s * 0.1, Color(0.1, 0.1, 0.1))
			if tipo == "pintura":
				draw_line(P.call(0.75, 0.05), P.call(0.95, 0.3), Color(0.6, 0.4, 0.2), lw * 2)
				draw_circle(P.call(0.73, 0.04), s * 0.06, Color(1, 0.3, 0.6))
		"torreta":
			draw_rect(Rect2(P.call(0.2, 0.5), Vector2(0.45, 0.3) * s), c)
			draw_rect(Rect2(P.call(0.55, 0.55), Vector2(0.4, 0.08) * s), os)
			draw_rect(Rect2(P.call(0.3, 0.8), Vector2(0.25, 0.1) * s), os)
		"mina":
			draw_colored_polygon(PackedVector2Array([P.call(0.1, 0.7), P.call(0.9, 0.7), P.call(0.8, 0.55), P.call(0.2, 0.55)]), c)
			draw_circle(P.call(0.5, 0.5), s * 0.06, Color(1, 0.1, 0.05))
		"bomba_arma":
			draw_circle(P.call(0.45, 0.58), s * 0.3, Color(0.12, 0.12, 0.12))
			draw_line(P.call(0.6, 0.32), P.call(0.75, 0.15), Color(0.7, 0.6, 0.4), lw * 1.5)
			draw_circle(P.call(0.77, 0.13), s * 0.05, Color(1, 0.6, 0.1))
		"tecnico", "reparar":
			draw_line(P.call(0.2, 0.8), P.call(0.65, 0.35), c, lw * 3)
			draw_arc(P.call(0.72, 0.28), s * 0.14, -2.4, 2.0, 12, c, lw * 3)
		"quitar":
			draw_rect(Rect2(P.call(0.2, 0.25), Vector2(0.6, 0.55) * s), c)
			draw_line(P.call(0.1, 0.15), P.call(0.9, 0.9), Color(1, 0.2, 0.15), lw * 2.5)
		"truco":
			draw_colored_polygon(PackedVector2Array([P.call(0.55, 0.05), P.call(0.2, 0.55), P.call(0.45, 0.55), P.call(0.35, 0.95),
				P.call(0.8, 0.4), P.call(0.55, 0.4)]), Color(1, 0.85, 0.2))
		"slot":
			draw_rect(Rect2(P.call(0.15, 0.15), Vector2(0.7, 0.7) * s), c, false, lw)
			draw_line(P.call(0.5, 0.35), P.call(0.5, 0.65), c, lw)
			draw_line(P.call(0.35, 0.5), P.call(0.65, 0.5), c, lw)
		"listo":
			draw_polyline(PackedVector2Array([P.call(0.15, 0.5), P.call(0.42, 0.78), P.call(0.88, 0.2)]), c, lw * 3)
		"volver":
			draw_polyline(PackedVector2Array([P.call(0.6, 0.15), P.call(0.25, 0.5), P.call(0.6, 0.85)]), c, lw * 3)
		_:
			draw_circle(P.call(0.5, 0.5), s * 0.3, c)


func _engranaje(cen: Vector2, r: float, c: Color, os: Color) -> void:
	var pts := PackedVector2Array()
	for k in 24:
		var a := TAU * k / 24.0
		var rr := r * (1.0 if (k / 2) % 2 == 0 else 0.78)
		pts.append(cen + Vector2(cos(a), sin(a)) * rr)
	draw_colored_polygon(pts, c)
	draw_circle(cen, r * 0.3, os)
