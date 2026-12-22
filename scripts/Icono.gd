class_name Icono
extends Control
## Icono de una pieza. Casi todas salen de texturas/iconos.png (fotos de los modelos 3D, ver pruebas/Iconos.gd);
## si no está ahí, se dibuja a mano con formas: tostada, bragas, camiseta…

const Atlas := preload("res://scripts/IconosAtlas.gd")
static var _tex: Texture2D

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
	pintar(self, tipo, color, Rect2(Vector2.ZERO, size))


## Dibuja el icono en cualquier CanvasItem (lo usa el garaje para pintarlo todo en una pasada)
static func pintar(ci: CanvasItem, tipo: String, color: Color, r: Rect2) -> void:
	var s := minf(r.size.x, r.size.y)
	if s < 4.0:
		return
	var o := r.position + (r.size - Vector2(s, s)) * 0.5
	var casilla: int = Atlas.MAPA.get(tipo, -1)
	if casilla >= 0:
		if _tex == null:
			_tex = load("res://texturas/iconos.png")
		# la foto ya lleva sus colores; del color pedido solo se usa lo apagado o transparente que venga
		var luz := clampf(maxf(color.r, maxf(color.g, color.b)) * 1.05, 0.35, 1.0)
		ci.draw_texture_rect_region(_tex, Rect2(o, Vector2(s, s)), Rect2((casilla % Atlas.COLS) * Atlas.LADO + 0.5, (casilla / Atlas.COLS) * Atlas.LADO + 0.5, Atlas.LADO - 1.0, Atlas.LADO - 1.0), Color(luz, luz, luz, color.a))
		return
	var c := color
	var os := c.darkened(0.55)
	var lw := maxf(1.5, s * 0.045)
	var P := func(x: float, y: float) -> Vector2: return o + Vector2(x, y) * s
	match tipo:
		"motor", "bloque":
			ci.draw_rect(Rect2(P.call(0.15, 0.4), Vector2(0.7, 0.45) * s), os)
			ci.draw_rect(Rect2(P.call(0.18, 0.43), Vector2(0.64, 0.39) * s), c)
			for i in 4:
				ci.draw_rect(Rect2(P.call(0.2 + i * 0.16, 0.18), Vector2(0.11, 0.24) * s), c.lightened(0.15))
				ci.draw_circle(P.call(0.255 + i * 0.16, 0.18), s * 0.055, os)
			ci.draw_rect(Rect2(P.call(0.05, 0.55), Vector2(0.1, 0.12) * s), os)
		"turbo", "compresor":
			ci.draw_circle(P.call(0.45, 0.55), s * 0.3, os)
			ci.draw_circle(P.call(0.45, 0.55), s * 0.26, c)
			for k in 6:
				var a := TAU * k / 6.0
				ci.draw_line(P.call(0.45, 0.55), P.call(0.45 + cos(a) * 0.22, 0.55 + sin(a) * 0.22), os, lw)
			ci.draw_circle(P.call(0.45, 0.55), s * 0.06, os)
			ci.draw_rect(Rect2(P.call(0.62, 0.2), Vector2(0.28, 0.16) * s), c.darkened(0.2))
			if tipo == "compresor":
				ci.draw_rect(Rect2(P.call(0.1, 0.12), Vector2(0.2, 0.2) * s), c.darkened(0.3))
		"inyector":
			ci.draw_rect(Rect2(P.call(0.4, 0.08), Vector2(0.2, 0.55) * s), c)
			ci.draw_rect(Rect2(P.call(0.35, 0.3), Vector2(0.3, 0.08) * s), os)
			ci.draw_colored_polygon(PackedVector2Array([P.call(0.4, 0.63), P.call(0.6, 0.63), P.call(0.52, 0.8), P.call(0.48, 0.8)]), os)
			for k in 3:
				ci.draw_line(P.call(0.5, 0.82), P.call(0.35 + k * 0.15, 0.95), Color(0.9, 0.75, 0.3), lw)
		"carburador", "bomba":
			ci.draw_rect(Rect2(P.call(0.2, 0.35), Vector2(0.6, 0.45) * s), c)
			ci.draw_circle(P.call(0.37, 0.3), s * 0.12, os)
			ci.draw_circle(P.call(0.63, 0.3), s * 0.12, os)
			ci.draw_line(P.call(0.1, 0.6), P.call(0.2, 0.6), os, lw * 2)
		"filtro", "admision":
			ci.draw_colored_polygon(PackedVector2Array([P.call(0.15, 0.25), P.call(0.65, 0.35), P.call(0.65, 0.65), P.call(0.15, 0.75)]), c)
			for k in 5:
				ci.draw_line(P.call(0.22 + k * 0.09, 0.3), P.call(0.22 + k * 0.09, 0.7), os, lw)
			ci.draw_rect(Rect2(P.call(0.65, 0.42), Vector2(0.25, 0.16) * s), os)
		"intercooler", "radiador":
			ci.draw_rect(Rect2(P.call(0.12, 0.25), Vector2(0.76, 0.5) * s), os)
			for k in 9:
				ci.draw_line(P.call(0.16 + k * 0.08, 0.28), P.call(0.16 + k * 0.08, 0.72), c, lw)
		"bujia":
			ci.draw_rect(Rect2(P.call(0.42, 0.1), Vector2(0.16, 0.3) * s), Color(0.95, 0.95, 0.92))
			ci.draw_rect(Rect2(P.call(0.36, 0.4), Vector2(0.28, 0.14) * s), os)
			ci.draw_rect(Rect2(P.call(0.44, 0.54), Vector2(0.12, 0.25) * s), c)
			ci.draw_line(P.call(0.5, 0.79), P.call(0.6, 0.88), c, lw)
		"levas":
			ci.draw_line(P.call(0.08, 0.5), P.call(0.92, 0.5), os, lw * 2)
			for k in 4:
				ci.draw_circle(P.call(0.2 + k * 0.2, 0.5), s * 0.1, c)
				ci.draw_circle(P.call(0.2 + k * 0.2, 0.4 + (k % 2) * 0.2), s * 0.06, c)
		"culata":
			ci.draw_rect(Rect2(P.call(0.1, 0.35), Vector2(0.8, 0.3) * s), c)
			for k in 4:
				ci.draw_circle(P.call(0.2 + k * 0.2, 0.5), s * 0.07, os)
		"escape":
			ci.draw_rect(Rect2(P.call(0.1, 0.45), Vector2(0.6, 0.14) * s), c)
			ci.draw_circle(P.call(0.75, 0.52), s * 0.1, os)
			for k in 3:
				ci.draw_circle(P.call(0.82 + k * 0.05, 0.3 - k * 0.08), s * (0.06 + k * 0.03), Color(0.4, 0.4, 0.4, 0.8))
		"nitro":
			ci.draw_rect(Rect2(P.call(0.33, 0.22), Vector2(0.34, 0.66) * s), c)
			ci.draw_rect(Rect2(P.call(0.43, 0.1), Vector2(0.14, 0.12) * s), os)
			ci.draw_string(ThemeDB.fallback_font, P.call(0.36, 0.62), "N2O", HORIZONTAL_ALIGNMENT_LEFT, -1, int(s * 0.15), os)
		"cohete":
			ci.draw_colored_polygon(PackedVector2Array([P.call(0.3, 0.2), P.call(0.7, 0.2), P.call(0.85, 0.6), P.call(0.15, 0.6)]), c)
			ci.draw_colored_polygon(PackedVector2Array([P.call(0.3, 0.6), P.call(0.7, 0.6), P.call(0.5, 0.95)]), Color(1, 0.55, 0.1))
		"caja":
			_engranaje(ci, P.call(0.38, 0.45), s * 0.24, c, os)
			_engranaje(ci, P.call(0.68, 0.62), s * 0.16, c.lightened(0.15), os)
		"embrague":
			ci.draw_circle(P.call(0.5, 0.5), s * 0.36, os)
			ci.draw_circle(P.call(0.5, 0.5), s * 0.3, c)
			ci.draw_circle(P.call(0.5, 0.5), s * 0.1, os)
		"diferencial":
			_engranaje(ci, P.call(0.5, 0.5), s * 0.22, c, os)
			ci.draw_line(P.call(0.05, 0.5), P.call(0.95, 0.5), os, lw * 2)
		"muelle":
			var pts := PackedVector2Array()
			for k in 13:
				pts.append(P.call(0.3 if k % 2 == 0 else 0.7, 0.1 + k * 0.065))
			ci.draw_polyline(pts, c, lw * 1.6)
		"volante":
			ci.draw_arc(P.call(0.5, 0.5), s * 0.36, 0, TAU, 28, c, lw * 2)
			ci.draw_line(P.call(0.14, 0.5), P.call(0.86, 0.5), c, lw * 1.5)
			ci.draw_line(P.call(0.5, 0.5), P.call(0.5, 0.86), c, lw * 1.5)
		"jaula":
			ci.draw_polyline(PackedVector2Array([P.call(0.1, 0.85), P.call(0.25, 0.2), P.call(0.75, 0.2), P.call(0.9, 0.85)]), c, lw * 2)
			ci.draw_line(P.call(0.25, 0.2), P.call(0.9, 0.85), c, lw)
		"bajos":
			ci.draw_colored_polygon(PackedVector2Array([P.call(0.05, 0.55), P.call(0.95, 0.55), P.call(0.85, 0.75), P.call(0.15, 0.75)]), c)
			for k in 4:
				ci.draw_circle(P.call(0.25 + k * 0.17, 0.65), s * 0.03, os)
		"lastre":
			for k in 3:
				ci.draw_rect(Rect2(P.call(0.1 + k * 0.28, 0.45 - (k % 2) * 0.1), Vector2(0.25, 0.35) * s), c.darkened(k * 0.1))
		"llanta", "rueda":
			ci.draw_circle(P.call(0.5, 0.5), s * 0.42, Color(0.1, 0.1, 0.1))
			ci.draw_circle(P.call(0.5, 0.5), s * 0.26, c)
			for k in 5:
				var a2 := TAU * k / 5.0
				ci.draw_line(P.call(0.5, 0.5), P.call(0.5 + cos(a2) * 0.24, 0.5 + sin(a2) * 0.24), os, lw)
			if tipo == "rueda":
				for k in 12:
					var a3 := TAU * k / 12.0
					ci.draw_line(P.call(0.5 + cos(a3) * 0.36, 0.5 + sin(a3) * 0.36), P.call(0.5 + cos(a3) * 0.44, 0.5 + sin(a3) * 0.44), Color(0.25, 0.25, 0.25), lw * 1.5)
		"aleron":
			ci.draw_rect(Rect2(P.call(0.1, 0.25), Vector2(0.8, 0.12) * s), c)
			ci.draw_rect(Rect2(P.call(0.25, 0.37), Vector2(0.06, 0.35) * s), os)
			ci.draw_rect(Rect2(P.call(0.69, 0.37), Vector2(0.06, 0.35) * s), os)
		"carenado", "difusor":
			ci.draw_colored_polygon(PackedVector2Array([P.call(0.05, 0.7), P.call(0.3, 0.4), P.call(0.8, 0.35), P.call(0.95, 0.7)]), c)
			for k in 3:
				ci.draw_line(P.call(0.0, 0.25 + k * 0.1), P.call(0.25, 0.25 + k * 0.1), Color(1, 1, 1, 0.5), lw)
		"deposito", "garrafa":
			ci.draw_rect(Rect2(P.call(0.22, 0.25), Vector2(0.56, 0.65) * s), c)
			ci.draw_rect(Rect2(P.call(0.55, 0.12), Vector2(0.15, 0.15) * s), os)
			ci.draw_line(P.call(0.3, 0.35), P.call(0.7, 0.8), os, lw)
			ci.draw_line(P.call(0.7, 0.35), P.call(0.3, 0.8), os, lw)
		"carroceria", "pintura":
			ci.draw_colored_polygon(PackedVector2Array([P.call(0.05, 0.65), P.call(0.95, 0.65), P.call(0.92, 0.48), P.call(0.7, 0.45),
				P.call(0.6, 0.28), P.call(0.3, 0.28), P.call(0.2, 0.45), P.call(0.06, 0.5)]), c)
			ci.draw_colored_polygon(PackedVector2Array([P.call(0.33, 0.32), P.call(0.57, 0.32), P.call(0.64, 0.45), P.call(0.27, 0.45)]), os)
			ci.draw_circle(P.call(0.25, 0.68), s * 0.1, Color(0.1, 0.1, 0.1))
			ci.draw_circle(P.call(0.75, 0.68), s * 0.1, Color(0.1, 0.1, 0.1))
			if tipo == "pintura":
				ci.draw_line(P.call(0.75, 0.05), P.call(0.95, 0.3), Color(0.6, 0.4, 0.2), lw * 2)
				ci.draw_circle(P.call(0.73, 0.04), s * 0.06, Color(1, 0.3, 0.6))
		"torreta":
			ci.draw_rect(Rect2(P.call(0.2, 0.5), Vector2(0.45, 0.3) * s), c)
			ci.draw_rect(Rect2(P.call(0.55, 0.55), Vector2(0.4, 0.08) * s), os)
			ci.draw_rect(Rect2(P.call(0.3, 0.8), Vector2(0.25, 0.1) * s), os)
		"mina":
			ci.draw_colored_polygon(PackedVector2Array([P.call(0.1, 0.7), P.call(0.9, 0.7), P.call(0.8, 0.55), P.call(0.2, 0.55)]), c)
			ci.draw_circle(P.call(0.5, 0.5), s * 0.06, Color(1, 0.1, 0.05))
		"bomba_arma":
			ci.draw_circle(P.call(0.45, 0.58), s * 0.3, Color(0.12, 0.12, 0.12))
			ci.draw_line(P.call(0.6, 0.32), P.call(0.75, 0.15), Color(0.7, 0.6, 0.4), lw * 1.5)
			ci.draw_circle(P.call(0.77, 0.13), s * 0.05, Color(1, 0.6, 0.1))
		"tecnico", "reparar":
			ci.draw_line(P.call(0.2, 0.8), P.call(0.65, 0.35), c, lw * 3)
			ci.draw_arc(P.call(0.72, 0.28), s * 0.14, -2.4, 2.0, 12, c, lw * 3)
		"quitar":
			ci.draw_rect(Rect2(P.call(0.2, 0.25), Vector2(0.6, 0.55) * s), c)
			ci.draw_line(P.call(0.1, 0.15), P.call(0.9, 0.9), Color(1, 0.2, 0.15), lw * 2.5)
		"truco":
			ci.draw_colored_polygon(PackedVector2Array([P.call(0.55, 0.05), P.call(0.2, 0.55), P.call(0.45, 0.55), P.call(0.35, 0.95),
				P.call(0.8, 0.4), P.call(0.55, 0.4)]), Color(1, 0.85, 0.2))
		"slot":
			ci.draw_rect(Rect2(P.call(0.15, 0.15), Vector2(0.7, 0.7) * s), c, false, lw)
			ci.draw_line(P.call(0.5, 0.35), P.call(0.5, 0.65), c, lw)
			ci.draw_line(P.call(0.35, 0.5), P.call(0.65, 0.5), c, lw)
		"listo":
			ci.draw_polyline(PackedVector2Array([P.call(0.15, 0.5), P.call(0.42, 0.78), P.call(0.88, 0.2)]), c, lw * 3)
		"dinero":
			ci.draw_circle(P.call(0.5, 0.5), s * 0.38, Color(0.95, 0.75, 0.15))
			ci.draw_circle(P.call(0.5, 0.5), s * 0.3, Color(1.0, 0.86, 0.3))
			ci.draw_line(P.call(0.5, 0.25), P.call(0.5, 0.75), Color(0.55, 0.38, 0.05), lw * 1.5)
			ci.draw_arc(P.call(0.5, 0.42), s * 0.12, PI * 0.3, PI * 1.6, 10, Color(0.55, 0.38, 0.05), lw * 1.5)
			ci.draw_arc(P.call(0.5, 0.58), s * 0.12, PI * 1.3, PI * 2.6, 10, Color(0.55, 0.38, 0.05), lw * 1.5)
		"volver":
			ci.draw_polyline(PackedVector2Array([P.call(0.6, 0.15), P.call(0.25, 0.5), P.call(0.6, 0.85)]), c, lw * 3)
		"tostada":
			# rebanada quemada con mantequilla
			for q in [[0.0, Color(0.42, 0.22, 0.08)], [0.05, Color(0.93, 0.72, 0.38)]]:
				var m: float = q[0]
				ci.draw_circle(P.call(0.3, 0.3), s * (0.2 - m), q[1])
				ci.draw_circle(P.call(0.7, 0.3), s * (0.2 - m), q[1])
				ci.draw_rect(Rect2(P.call(0.3, 0.1 + m), Vector2(0.4, 0.5) * s), q[1])
				ci.draw_rect(Rect2(P.call(0.18 + m, 0.35), Vector2(0.64 - 2.0 * m, 0.55 - m) * s), q[1])
			for q in [[0.3, 0.3], [0.6, 0.25], [0.45, 0.72], [0.7, 0.6], [0.28, 0.6]]:
				ci.draw_circle(P.call(q[0], q[1]), s * 0.045, Color(0.62, 0.36, 0.14, 0.8))
			ci.draw_colored_polygon(PackedVector2Array([P.call(0.4, 0.4), P.call(0.62, 0.38), P.call(0.64, 0.56), P.call(0.42, 0.58)]), Color(1.0, 0.93, 0.5))
		"tostadora":
			for x in [0.3, 0.52]:
				ci.draw_rect(Rect2(P.call(x, 0.1), Vector2(0.19, 0.3) * s), Color(0.7, 0.42, 0.16))
				ci.draw_rect(Rect2(P.call(x + 0.03, 0.13), Vector2(0.13, 0.3) * s), Color(0.95, 0.76, 0.42))
			ci.draw_circle(P.call(0.24, 0.5), s * 0.12, c)
			ci.draw_circle(P.call(0.76, 0.5), s * 0.12, c)
			ci.draw_rect(Rect2(P.call(0.24, 0.38), Vector2(0.52, 0.2) * s), c)
			ci.draw_rect(Rect2(P.call(0.12, 0.5), Vector2(0.76, 0.28) * s), c)
			ci.draw_rect(Rect2(P.call(0.12, 0.76), Vector2(0.76, 0.08) * s), os)
			ci.draw_rect(Rect2(P.call(0.88, 0.5), Vector2(0.07, 0.1) * s), os)
			ci.draw_circle(P.call(0.7, 0.66), s * 0.045, Color(0.9, 0.2, 0.1))
		"olla":
			ci.draw_rect(Rect2(P.call(0.18, 0.42), Vector2(0.64, 0.42) * s), c)
			ci.draw_rect(Rect2(P.call(0.14, 0.36), Vector2(0.72, 0.08) * s), os)
			ci.draw_colored_polygon(PackedVector2Array([P.call(0.18, 0.37), P.call(0.26, 0.28), P.call(0.4, 0.23), P.call(0.6, 0.23), P.call(0.74, 0.28), P.call(0.82, 0.37)]), c.darkened(0.12))
			ci.draw_rect(Rect2(P.call(0.42, 0.14), Vector2(0.16, 0.1) * s), os)
			# el pitorro soltando vapor
			ci.draw_rect(Rect2(P.call(0.66, 0.16), Vector2(0.06, 0.12) * s), Color(0.9, 0.2, 0.1))
			ci.draw_line(P.call(0.72, 0.12), P.call(0.84, 0.03), Color(1, 1, 1, 0.8), lw)
			ci.draw_line(P.call(0.74, 0.16), P.call(0.9, 0.12), Color(1, 1, 1, 0.8), lw)
			ci.draw_rect(Rect2(P.call(0.03, 0.46), Vector2(0.14, 0.08) * s), os)
			ci.draw_rect(Rect2(P.call(0.83, 0.46), Vector2(0.14, 0.08) * s), os)
			ci.draw_circle(P.call(0.5, 0.63), s * 0.13, Color(0.97, 0.97, 0.95))
			ci.draw_line(P.call(0.5, 0.63), P.call(0.59, 0.56), Color(0.9, 0.15, 0.1), lw * 1.4)
		"microondas":
			ci.draw_rect(Rect2(P.call(0.06, 0.24), Vector2(0.88, 0.54) * s), c)
			ci.draw_rect(Rect2(P.call(0.12, 0.31), Vector2(0.54, 0.4) * s), Color(0.1, 0.14, 0.18))
			for k in 3:
				ci.draw_arc(P.call(0.39, 0.51), s * (0.05 + k * 0.06), -0.8, 0.8, 8, Color(0.4, 1.0, 0.65), lw)
			ci.draw_rect(Rect2(P.call(0.72, 0.31), Vector2(0.17, 0.09) * s), Color(0.15, 0.9, 0.35))
			for j in 3:
				for i in 2:
					ci.draw_rect(Rect2(P.call(0.73 + i * 0.09, 0.46 + j * 0.09), Vector2(0.06, 0.06) * s), os)
		"roomba":
			ci.draw_circle(P.call(0.5, 0.54), s * 0.36, os)
			ci.draw_circle(P.call(0.5, 0.52), s * 0.32, c.darkened(0.15))
			ci.draw_circle(P.call(0.5, 0.42), s * 0.07, Color(0.15, 0.85, 1.0))
			for x in [0.36, 0.64]:
				ci.draw_circle(P.call(x, 0.6), s * 0.08, Color.WHITE)
				ci.draw_circle(P.call(x, 0.62), s * 0.035, Color(0.9, 0.1, 0.05))
			ci.draw_line(P.call(0.25, 0.5), P.call(0.43, 0.56), os, lw * 1.6)
			ci.draw_line(P.call(0.75, 0.5), P.call(0.57, 0.56), os, lw * 1.6)
			ci.draw_line(P.call(0.36, 0.86), P.call(0.28, 0.99), c, lw * 1.6)
			ci.draw_line(P.call(0.64, 0.86), P.call(0.72, 0.99), c, lw * 1.6)
		"vater":
			ci.draw_rect(Rect2(P.call(0.14, 0.12), Vector2(0.24, 0.42) * s), c)
			ci.draw_rect(Rect2(P.call(0.11, 0.08), Vector2(0.3, 0.07) * s), os)
			ci.draw_colored_polygon(PackedVector2Array([P.call(0.3, 0.52), P.call(0.88, 0.52), P.call(0.8, 0.7), P.call(0.6, 0.78), P.call(0.6, 0.92), P.call(0.3, 0.92)]), c)
			ci.draw_rect(Rect2(P.call(0.3, 0.47), Vector2(0.6, 0.07) * s), Color(0.8, 0.62, 0.36))
			ci.draw_circle(P.call(0.62, 0.32), s * 0.05, Color(0.3, 0.7, 1.0))
			ci.draw_circle(P.call(0.76, 0.24), s * 0.04, Color(0.3, 0.7, 1.0))
			ci.draw_circle(P.call(0.74, 0.38), s * 0.035, Color(0.3, 0.7, 1.0))
		"tendedero":
			ci.draw_line(P.call(0.04, 0.2), P.call(0.96, 0.2), c, lw)
			ci.draw_line(P.call(0.08, 0.12), P.call(0.08, 0.95), os, lw * 1.6)
			ci.draw_line(P.call(0.92, 0.12), P.call(0.92, 0.95), os, lw * 1.6)
			pintar(ci, "bragas", c, Rect2(P.call(0.12, 0.1), Vector2(0.38, 0.5) * s))
			pintar(ci, "calzoncillos", c, Rect2(P.call(0.5, 0.12), Vector2(0.4, 0.56) * s))
		"bragas":
			var ro := Color(1.0, 0.5, 0.68)
			ci.draw_colored_polygon(PackedVector2Array([P.call(0.04, 0.22), P.call(0.96, 0.22), P.call(0.93, 0.42), P.call(0.74, 0.52), P.call(0.62, 0.8), P.call(0.38, 0.8), P.call(0.26, 0.52), P.call(0.07, 0.42)]), ro)
			ci.draw_rect(Rect2(P.call(0.04, 0.18), Vector2(0.92, 0.07) * s), Color(1, 1, 1))
			for q in [[0.25, 0.36], [0.5, 0.36], [0.75, 0.36], [0.38, 0.5], [0.62, 0.5], [0.5, 0.65]]:
				ci.draw_circle(P.call(q[0], q[1]), s * 0.03, Color(1, 1, 1, 0.85))
			ci.draw_line(P.call(0.93, 0.42), P.call(0.74, 0.52), Color(1, 1, 1), lw * 0.7)
			ci.draw_line(P.call(0.74, 0.52), P.call(0.62, 0.8), Color(1, 1, 1), lw * 0.7)
			ci.draw_line(P.call(0.07, 0.42), P.call(0.26, 0.52), Color(1, 1, 1), lw * 0.7)
			ci.draw_line(P.call(0.26, 0.52), P.call(0.38, 0.8), Color(1, 1, 1), lw * 0.7)
			ci.draw_circle(P.call(0.5, 0.235), s * 0.035, Color(0.9, 0.15, 0.35))
		"calzoncillos":
			ci.draw_colored_polygon(PackedVector2Array([P.call(0.1, 0.18), P.call(0.9, 0.18), P.call(0.97, 0.85), P.call(0.56, 0.85), P.call(0.5, 0.58), P.call(0.44, 0.85), P.call(0.03, 0.85)]), Color(0.95, 0.95, 0.92))
			ci.draw_rect(Rect2(P.call(0.1, 0.14), Vector2(0.8, 0.09) * s), Color(0.2, 0.36, 0.78))
			for q in [[0.25, 0.36], [0.7, 0.34], [0.2, 0.62], [0.34, 0.74], [0.68, 0.72], [0.83, 0.58], [0.38, 0.5], [0.6, 0.5]]:
				# corazones
				ci.draw_circle(P.call(q[0] - 0.018, q[1]), s * 0.026, Color(0.9, 0.12, 0.12))
				ci.draw_circle(P.call(q[0] + 0.018, q[1]), s * 0.026, Color(0.9, 0.12, 0.12))
				ci.draw_colored_polygon(PackedVector2Array([P.call(q[0] - 0.042, q[1] + 0.008), P.call(q[0] + 0.042, q[1] + 0.008), P.call(q[0], q[1] + 0.06)]), Color(0.9, 0.12, 0.12))
			ci.draw_line(P.call(0.5, 0.23), P.call(0.5, 0.58), Color(0.7, 0.7, 0.68), lw * 0.7)
		"camiseta":
			var az := Color(0.3, 0.55, 0.92)
			ci.draw_colored_polygon(PackedVector2Array([P.call(0.3, 0.08), P.call(0.42, 0.14), P.call(0.58, 0.14), P.call(0.7, 0.08), P.call(0.98, 0.26), P.call(0.87, 0.45), P.call(0.76, 0.38),
				P.call(0.76, 0.94), P.call(0.24, 0.94), P.call(0.24, 0.38), P.call(0.13, 0.45), P.call(0.02, 0.26)]), az)
			ci.draw_rect(Rect2(P.call(0.36, 0.42), Vector2(0.28, 0.3) * s), Color(0.97, 0.97, 0.95))
			ci.draw_line(P.call(0.43, 0.5), P.call(0.57, 0.5), Color(0.8, 0.1, 0.08), lw * 1.4)
			ci.draw_line(P.call(0.57, 0.5), P.call(0.47, 0.66), Color(0.8, 0.1, 0.08), lw * 1.4)
		"piano":
			ci.draw_rect(Rect2(P.call(0.1, 0.1), Vector2(0.8, 0.5) * s), Color(0.1, 0.1, 0.11))
			ci.draw_rect(Rect2(P.call(0.06, 0.07), Vector2(0.88, 0.06) * s), os)
			ci.draw_rect(Rect2(P.call(0.08, 0.56), Vector2(0.84, 0.17) * s), Color(0.97, 0.96, 0.92))
			for k in 8:
				ci.draw_line(P.call(0.08 + k * 0.12, 0.56), P.call(0.08 + k * 0.12, 0.73), Color(0.3, 0.3, 0.3), maxf(1.0, lw * 0.4))
				if k % 4 != 2:
					ci.draw_rect(Rect2(P.call(0.165 + k * 0.105, 0.56), Vector2(0.05, 0.1) * s), Color(0.08, 0.08, 0.08))
			ci.draw_rect(Rect2(P.call(0.12, 0.73), Vector2(0.08, 0.2) * s), os)
			ci.draw_rect(Rect2(P.call(0.8, 0.73), Vector2(0.08, 0.2) * s), os)
			ci.draw_rect(Rect2(P.call(0.36, 0.24), Vector2(0.28, 0.22) * s), c)
		"extintor":
			var rj := Color(0.88, 0.14, 0.09)
			ci.draw_rect(Rect2(P.call(0.34, 0.34), Vector2(0.32, 0.56) * s), rj)
			ci.draw_circle(P.call(0.5, 0.36), s * 0.16, rj)
			ci.draw_rect(Rect2(P.call(0.45, 0.12), Vector2(0.1, 0.12) * s), os)
			ci.draw_line(P.call(0.36, 0.1), P.call(0.68, 0.1), c, lw * 1.8)
			ci.draw_polyline(PackedVector2Array([P.call(0.5, 0.17), P.call(0.76, 0.24), P.call(0.8, 0.55)]), os, lw * 1.6)
			ci.draw_colored_polygon(PackedVector2Array([P.call(0.76, 0.55), P.call(0.84, 0.55), P.call(0.9, 0.72), P.call(0.7, 0.72)]), os)
			ci.draw_rect(Rect2(P.call(0.38, 0.52), Vector2(0.24, 0.18) * s), Color(0.97, 0.97, 0.95))
		"batidora":
			ci.draw_colored_polygon(PackedVector2Array([P.call(0.26, 0.14), P.call(0.74, 0.14), P.call(0.66, 0.62), P.call(0.34, 0.62)]), Color(0.8, 0.9, 0.96))
			ci.draw_colored_polygon(PackedVector2Array([P.call(0.285, 0.3), P.call(0.715, 0.3), P.call(0.66, 0.62), P.call(0.34, 0.62)]), Color(1.0, 0.5, 0.62))
			ci.draw_rect(Rect2(P.call(0.24, 0.08), Vector2(0.52, 0.07) * s), os)
			ci.draw_colored_polygon(PackedVector2Array([P.call(0.34, 0.64), P.call(0.66, 0.64), P.call(0.76, 0.92), P.call(0.24, 0.92)]), c)
			for k in 3:
				ci.draw_circle(P.call(0.38 + k * 0.12, 0.8), s * 0.035, Color(0.9, 0.2, 0.1) if k == 0 else os)
			ci.draw_arc(P.call(0.74, 0.36), s * 0.13, -1.4, 1.4, 10, c, lw * 1.4)
		"colchon":
			ci.draw_rect(Rect2(P.call(0.08, 0.26), Vector2(0.84, 0.5) * s), Color(0.96, 0.96, 0.94))
			for k in 6:
				ci.draw_rect(Rect2(P.call(0.11 + k * 0.14, 0.26), Vector2(0.055, 0.5) * s), Color(0.4, 0.56, 0.82))
			for x in [0.25, 0.5, 0.75]:
				for y in [0.4, 0.62]:
					ci.draw_circle(P.call(x, y), s * 0.03, os)
			ci.draw_rect(Rect2(P.call(0.08, 0.26), Vector2(0.84, 0.5) * s), os, false, lw)
			for k in 3:
				ci.draw_arc(P.call(0.24 + k * 0.26, 0.86), s * 0.06, PI, TAU, 8, c, lw)
		"plancha":
			ci.draw_colored_polygon(PackedVector2Array([P.call(0.04, 0.74), P.call(0.8, 0.6), P.call(0.97, 0.66), P.call(0.86, 0.76), P.call(0.06, 0.86)]), Color(0.95, 0.86, 0.72))
			for q in [[0.2, 0.78], [0.42, 0.74], [0.64, 0.7]]:
				ci.draw_circle(P.call(q[0], q[1]), s * 0.035, Color(0.85, 0.3, 0.35))
			ci.draw_colored_polygon(PackedVector2Array([P.call(0.22, 0.56), P.call(0.3, 0.32), P.call(0.6, 0.32), P.call(0.82, 0.56)]), Color(0.2, 0.7, 0.75))
			ci.draw_rect(Rect2(P.call(0.2, 0.55), Vector2(0.64, 0.06) * s), c)
			ci.draw_polyline(PackedVector2Array([P.call(0.34, 0.32), P.call(0.32, 0.18), P.call(0.6, 0.18), P.call(0.64, 0.34)]), os, lw * 2.0)
		"despertador":
			ci.draw_circle(P.call(0.28, 0.2), s * 0.12, c)
			ci.draw_circle(P.call(0.72, 0.2), s * 0.12, c)
			ci.draw_line(P.call(0.3, 0.8), P.call(0.2, 0.95), os, lw * 1.8)
			ci.draw_line(P.call(0.7, 0.8), P.call(0.8, 0.95), os, lw * 1.8)
			ci.draw_circle(P.call(0.5, 0.55), s * 0.33, Color(0.86, 0.15, 0.1))
			ci.draw_circle(P.call(0.5, 0.55), s * 0.26, Color(0.97, 0.97, 0.94))
			ci.draw_line(P.call(0.5, 0.55), P.call(0.5, 0.36), Color(0.1, 0.1, 0.1), lw * 1.3)
			ci.draw_line(P.call(0.5, 0.55), P.call(0.64, 0.6), Color(0.1, 0.1, 0.1), lw * 1.3)
		"aspiradora":
			ci.draw_circle(P.call(0.32, 0.62), s * 0.2, Color(0.2, 0.45, 0.88))
			ci.draw_rect(Rect2(P.call(0.32, 0.42), Vector2(0.2, 0.4) * s), Color(0.2, 0.45, 0.88))
			ci.draw_circle(P.call(0.24, 0.84), s * 0.08, os)
			ci.draw_circle(P.call(0.48, 0.84), s * 0.08, os)
			ci.draw_polyline(PackedVector2Array([P.call(0.4, 0.44), P.call(0.46, 0.18), P.call(0.66, 0.14), P.call(0.78, 0.34), P.call(0.8, 0.76)]), c, lw * 2.0)
			ci.draw_rect(Rect2(P.call(0.66, 0.76), Vector2(0.3, 0.1) * s), os)
		_:
			ci.draw_circle(P.call(0.5, 0.5), s * 0.3, c)


static func _engranaje(ci: CanvasItem, cen: Vector2, r: float, c: Color, os: Color) -> void:
	var pts := PackedVector2Array()
	for k in 24:
		var a := TAU * k / 24.0
		var rr := r * (1.0 if (k / 2) % 2 == 0 else 0.78)
		pts.append(cen + Vector2(cos(a), sin(a)) * rr)
	ci.draw_colored_polygon(pts, c)
	ci.draw_circle(cen, r * 0.3, os)
