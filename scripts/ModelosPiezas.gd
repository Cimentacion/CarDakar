extends RefCounted
## Modelos sueltos solo para los iconos (no van en el juego): piezas de motor, transmisión, chasis, gasolina…
## X a la derecha, Y arriba, Z hacia la cámara. Tamaño libre: Iconos.gd encuadra cada uno.

const M := preload("res://scripts/Malla.gd")
const E3 := preload("res://scripts/Motor3D.gd")
const P := preload("res://scripts/Piezas.gd")
const Locas := preload("res://scripts/Locas.gd")
const GRIS := Color(0.5, 0.52, 0.56)
const OSC := Color(0.16, 0.17, 0.19)
const ALU := Color(0.82, 0.84, 0.87)
const ROJO := Color(0.88, 0.15, 0.1)
const AZUL := Color(0.16, 0.44, 0.9)
const AMAR := Color(1.0, 0.78, 0.12)
const NARA := Color(1.0, 0.5, 0.1)
const COBRE := Color(0.88, 0.52, 0.26)
const VERDE := Color(0.24, 0.66, 0.34)
const BLAN := Color(0.96, 0.96, 0.93)
const ROSA := Color(0.95, 0.4, 0.65)
const LUZ := Color(1, 1, 1, 0.75)


static func V(x: float, y: float, z := 0.0) -> Vector3:
	return Vector3(x, y, z)


static func engranaje(s: RefCounted, c: Vector3, r: float, n: int, gr: float, col: Color, agujero := true) -> void:
	M.t(s, c + V(0, 0, -gr * 0.5), c + V(0, 0, gr * 0.5), r * 0.84, r * 0.84, col, 24, M.METAL)
	for k in n:
		var a := k * TAU / n
		var d := V(cos(a), sin(a))
		M.co(s, c + d * r * 0.9, d * r * 0.12, V(-sin(a), cos(a)) * r * 1.35 / n, V(0, 0, gr * 0.5), col, M.METAL)
	if agujero:
		for k in 5:
			var a := k * TAU / 5.0 + 0.3
			M.t(s, c + V(cos(a), sin(a)) * r * 0.5 + V(0, 0, gr * 0.5), c + V(cos(a), sin(a)) * r * 0.5 + V(0, 0, gr * 0.52 + 0.004), r * 0.16, r * 0.16, OSC, 12)
		M.t(s, c + V(0, 0, gr * 0.5), c + V(0, 0, gr * 0.5 + r * 0.12), r * 0.24, r * 0.22, ALU, 14)
		M.t(s, c + V(0, 0, gr * 0.5 + r * 0.12), c + V(0, 0, gr * 0.5 + r * 0.13), r * 0.12, r * 0.12, OSC, 10)


static func muelle(s: RefCounted, c: Vector3, r: float, h: float, n: float, gr: float, col: Color) -> void:
	var seg := int(n * 14)
	for k in seg:
		var a := k * TAU * n / seg
		var b := (k + 1.15) * TAU * n / seg
		M.t(s, c + V(cos(a) * r, h * k / seg, sin(a) * r), c + V(cos(b) * r, h * (k + 1.15) / seg, sin(b) * r), gr, gr, col, 8, M.LISA)


static func amortiguador(s: RefCounted, cm: Color, cb: Color, deposito := false) -> void:
	M.t(s, V(0, -0.5), V(0, 0.05), 0.13, 0.13, cb, 16)
	M.t(s, V(0, 0.0), V(0, 0.55), 0.05, 0.05, M.C_CROMO, 12)
	muelle(s, V(0, -0.32), 0.24, 0.78, 5.0, 0.045, cm)
	for y in [-0.36, 0.48]:
		M.t(s, V(0, y), V(0, y + 0.06), 0.29, 0.29, OSC, 18)
	for y in [-0.6, 0.62]:
		M.t(s, V(0, y, -0.09), V(0, y, 0.09), 0.1, 0.1, ALU, 14)
		M.t(s, V(0, y, 0.09), V(0, y, 0.1), 0.05, 0.05, OSC, 10)
	if deposito:
		M.t(s, V(0.42, -0.4), V(0.42, 0.2), 0.11, 0.11, AMAR, 14)
		M.t(s, V(0.42, 0.2), V(0.12, 0.42), 0.03, 0.03, OSC, 8)


static func bote(s: RefCounted, c: Vector3, r: float, h: float, col: Color, tapon: Color, etiqueta := Color(0, 0, 0, 0)) -> void:
	M.t(s, c, c + V(0, h * 0.72), r, r, col, 20, M.LISA)
	M.t(s, c + V(0, h * 0.72), c + V(0, h * 0.86), r, r * 0.4, col, 20, M.LISA)
	M.t(s, c + V(0, h * 0.86), c + V(0, h), r * 0.42, r * 0.42, tapon, 14)
	if etiqueta.a > 0.0:
		M.t(s, c + V(0, h * 0.2), c + V(0, h * 0.56), r * 1.02, r * 1.02, etiqueta, 20, M.LISA)


static func bombona(s: RefCounted, c: Vector3, r: float, h: float, col: Color) -> void:
	M.t(s, c + V(0, r * 0.7), c + V(0, h - r * 0.8), r, r, col, 20, M.LISA)
	M.bola(s, c + V(0, r * 0.7), V(r, r * 0.7, r), col, 16)
	M.bola(s, c + V(0, h - r * 0.8), V(r, r * 0.8, r), col, 16)
	M.t(s, c + V(0, h - r * 0.1), c + V(0, h + r * 0.35), r * 0.24, r * 0.24, M.C_CROMO, 10)
	M.t(s, c + V(-r * 0.5, h + r * 0.35), c + V(r * 0.5, h + r * 0.35), r * 0.12, r * 0.12, AMAR, 8)
	M.t(s, c + V(0, h * 0.42), c + V(0, h * 0.56), r * 1.015, r * 1.015, BLAN, 20, M.LISA)


static func lata(s: RefCounted, col: Color, tapon := AMAR, dibujo := 0) -> void:
	M.redonda(s, V(0, 0), V(0.72, 0.92, 0.3), 0.09, col)
	M.t(s, V(0.2, 0.44), V(0.26, 0.62), 0.09, 0.09, tapon, 12)
	M.b(s, V(-0.1, 0.55), V(0.34, 0.06, 0.08), OSC)
	for x in [-0.25, 0.05]:
		M.b(s, V(x, 0.5), V(0.05, 0.1, 0.07), OSC)
	if dibujo == 0:
		for k in [-1.0, 1.0]:
			M.co(s, V(0, -0.05, 0.155), V(0.24, 0.3 * k), V(-0.03 * k, 0.024), V(0, 0, 0.012), col.darkened(0.35), M.LISA)
	elif dibujo == 1:
		M.b(s, V(0, -0.05, 0.155), V(0.5, 0.42, 0.02), BLAN)
		M.co(s, V(0, -0.05, 0.17), V(0.18, 0), V(0, 0.035), V(0, 0, 0.012), AZUL, M.LISA)
		M.co(s, V(0.02, -0.05, 0.17), V(0.03, 0), V(0, 0.15), V(0, 0, 0.012), AZUL, M.LISA)
	elif dibujo == 2:
		M.b(s, V(0, -0.05, 0.155), V(0.5, 0.42, 0.02), BLAN)
		M.t(s, V(0, -0.14, 0.17), V(0, 0.1, 0.17), 0.1, 0.01, VERDE, 10)
		M.bola(s, V(0, -0.13, 0.17), V(0.1, 0.1, 0.03), VERDE, 10)
	elif dibujo == 3:
		M.b(s, V(0, -0.05, 0.155), V(0.5, 0.42, 0.02), AMAR)
		M.co(s, V(0, -0.05, 0.17), V(0.14, 0.06), V(-0.02, 0.05), V(0, 0, 0.012), Color(0.8, 0.5, 0.2), M.LISA)


static func faro(s: RefCounted, c: Vector3, r: float, aro: Color, luz: Color) -> void:
	M.t(s, c + V(0, 0, -r * 0.7), c + V(0, 0, 0), r * 0.55, r, OSC, 20)
	M.t(s, c, c + V(0, 0, r * 0.16), r * 1.05, r * 1.05, aro, 22)
	M.t(s, c + V(0, 0, r * 0.16), c + V(0, 0, r * 0.2), r * 0.9, r * 0.86, Color(luz.r, luz.g, luz.b, 0.75), 22, M.LISA, M.FARO_R)


static func tuerca(s: RefCounted, c: Vector3, r: float, h: float, col: Color) -> void:
	M.t(s, c, c + V(0, 0, h), r, r, col, 6)


static func llave(s: RefCounted, col: Color) -> void:
	M.co(s, V(0, 0), V(0.32, 0.32), V(-0.05, 0.05), V(0, 0, 0.035), col)
	for q in [V(-0.38, -0.38), V(0.38, 0.38)]:
		M.t(s, q + V(0, 0, -0.045), q + V(0, 0, 0.045), 0.17, 0.17, col, 18)
	M.t(s, V(-0.38, -0.38, 0.045), V(-0.38, -0.38, 0.052), 0.09, 0.09, OSC, 6)
	M.co(s, V(0.46, 0.46), V(0.1, 0.1), V(-0.06, 0.06), V(0, 0, 0.06), OSC)


static func disco(s: RefCounted, r: float, col: Color, agujeros := 18) -> void:
	M.t(s, V(0, 0, -0.05), V(0, 0, 0.05), r, r, col, 30, M.METAL)
	for k in agujeros:
		var a := k * TAU / agujeros
		var q := V(cos(a), sin(a)) * r * (0.78 if k % 2 == 0 else 0.62)
		M.t(s, q + V(0, 0, 0.05), q + V(0, 0, 0.054), r * 0.045, r * 0.045, OSC, 8)
	M.t(s, V(0, 0, 0.05), V(0, 0, 0.16), r * 0.42, r * 0.38, OSC, 20)
	M.t(s, V(0, 0, 0.16), V(0, 0, 0.17), r * 0.18, r * 0.18, ALU, 14)


static func volante(s: RefCounted, r: float, aro: Color, centro: Color, marca := false) -> void:
	for k in 26:
		var a := k * TAU / 26.0
		var b := (k + 1.1) * TAU / 26.0
		var col := aro
		if marca and k in [6, 5]:
			col = AMAR
		M.t(s, V(cos(a), sin(a)) * r, V(cos(b), sin(b)) * r, r * 0.1, r * 0.1, col, 10, M.LISA)
	for a in [0.0, PI, -PI * 0.5]:
		M.co(s, V(cos(a), sin(a)) * r * 0.55, V(cos(a), sin(a)) * r * 0.42, V(-sin(a), cos(a)) * r * 0.09, V(0, 0, r * 0.03), ALU)
	M.t(s, V(0, 0, -0.04), V(0, 0, r * 0.14), r * 0.27, r * 0.24, centro, 20)


## Icono de sección o de aviso: siluetas gruesas
static func simbolo(s: RefCounted, id: String) -> void:
	match id:
		"dinero":
			for k in 4:
				M.t(s, V(-0.2, -0.42 + k * 0.13), V(-0.2, -0.3 + k * 0.13), 0.34, 0.34, AMAR, 24, M.METAL)
			for k in 2:
				M.t(s, V(0.36, -0.42 + k * 0.13, 0.2), V(0.36, -0.3 + k * 0.13, 0.2), 0.3, 0.3, AMAR, 24, M.METAL)
			M.t(s, V(0.12, 0.38, 0.14), V(0.12, 0.38, 0.24), 0.32, 0.32, AMAR, 26, M.METAL)
			for k in 9:
				var a := 0.7 + k * (TAU - 1.4) / 9.0
				var b := 0.7 + (k + 1) * (TAU - 1.4) / 9.0
				M.t(s, V(0.14 + cos(a) * 0.15, 0.38 + sin(a) * 0.17, 0.25), V(0.14 + cos(b) * 0.15, 0.38 + sin(b) * 0.17, 0.25), 0.028, 0.028, Color(0.5, 0.3, 0.02), 6)
			for y in [0.34, 0.42]:
				M.b(s, V(0.04, y, 0.25), V(0.22, 0.04, 0.04), Color(0.5, 0.3, 0.02))
		"donar":
			M.redonda(s, V(0, -0.1), V(1.0, 0.56, 0.12), 0.05, VERDE)
			M.redonda(s, V(0.06, 0.0, -0.12), V(1.0, 0.56, 0.1), 0.05, VERDE.lightened(0.2))
			M.t(s, V(0, -0.1, 0.06), V(0, -0.1, 0.08), 0.17, 0.17, BLAN, 20)
			M.co(s, V(0.15, 0.5), V(0.3, 0), V(0, 0.07), V(0, 0, 0.05), AMAR)
			M.t(s, V(0.44, 0.5), V(0.68, 0.5), 0.2, 0.0, AMAR, 4)
		"listo":
			for q in [[V(-0.36, 0.0), V(-0.1, -0.3)], [V(-0.1, -0.3), V(0.42, 0.36)]]:
				M.t(s, q[0], q[1], 0.11, 0.11, VERDE, 10, M.LISA)
				M.bola(s, q[1], V(0.11, 0.11, 0.11), VERDE, 10)
			M.bola(s, V(-0.36, 0.0), V(0.11, 0.11, 0.11), VERDE, 10)
		"volver":
			M.t(s, V(-0.15, 0), V(0.5, 0), 0.12, 0.12, BLAN, 12, M.LISA)
			M.t(s, V(-0.52, 0), V(-0.12, 0), 0.0, 0.32, BLAN, 4, M.LISA)
		"quitar":
			for k in [-1.0, 1.0]:
				M.co(s, V(0, 0), V(0.4, 0.4 * k), V(-0.09 * k, 0.09), V(0, 0, 0.08), ROJO)
		"slot":
			for q in [[V(-0.45, 0.45), V(0.45, 0.45)], [V(0.45, 0.45), V(0.45, -0.45)], [V(0.45, -0.45), V(-0.45, -0.45)], [V(-0.45, -0.45), V(-0.45, 0.45)]]:
				M.t(s, q[0], q[1], 0.045, 0.045, GRIS, 8, M.LISA)
			M.b(s, V(0, 0), V(0.46, 0.12, 0.1), AMAR)
			M.b(s, V(0, 0), V(0.12, 0.46, 0.1), AMAR)
		"reparar":
			llave(s, ALU)
		"tecnico":
			llave(s, ALU)
			M.co(s, V(0, 0, 0.12), V(-0.36, 0.36), V(0.05, 0.05), V(0, 0, 0.05), Color(0.75, 0.5, 0.28))
			M.co(s, V(-0.38, 0.38, 0.12), V(0.17, 0.17), V(-0.09, 0.09), V(0, 0, 0.09), ROJO)
		"truco":
			var q := [V(0.1, 0.62), V(-0.34, -0.06), V(-0.02, -0.06), V(-0.14, -0.62), V(0.34, 0.12), V(0.02, 0.12), V(0.22, 0.62)]
			for f in [1.0, -1.0]:
				for t3 in [[0, 1, 5], [0, 5, 6], [1, 2, 5], [2, 3, 4], [2, 4, 5]]:
					s.trian(q[t3[0]] + V(0, 0, 0.09 * f), q[t3[1]] + V(0, 0, 0.09 * f), q[t3[2]] + V(0, 0, 0.09 * f), AMAR, M.LISA, V(0, 0, f))
			for k in 7:
				var a: Vector3 = q[k]
				var b: Vector3 = q[(k + 1) % 7]
				s.cuad(a + V(0, 0, 0.09), b + V(0, 0, 0.09), b - V(0, 0, 0.09), a - V(0, 0, 0.09), NARA, M.LISA, V(-(b - a).y, (b - a).x))
		"pintura", "pintura2":
			var c := ROJO if id == "pintura" else AZUL
			M.t(s, V(0, -0.45), V(0, 0.25), 0.4, 0.42, ALU, 24, M.METAL)
			M.t(s, V(0, 0.25), V(0, 0.29), 0.45, 0.45, ALU, 24)
			M.t(s, V(0, 0.285), V(0, 0.295), 0.39, 0.39, c, 24, M.LISA)
			for k in 5:
				var a := -0.2 + k * 0.45
				M.t(s, V(sin(a) * 0.435, 0.27, cos(a) * 0.435), V(sin(a) * 0.43, 0.27 - [0.3, 0.5, 0.36, 0.22, 0.4][k], cos(a) * 0.43), 0.065, 0.05, c, 8, M.LISA)
				M.bola(s, V(sin(a) * 0.43, 0.27 - [0.3, 0.5, 0.36, 0.22, 0.4][k], cos(a) * 0.43), V(0.06, 0.07, 0.05), c, 8)
			M.co(s, V(0.24, 0.55), V(0.16, 0.3), V(-0.045, 0.024), V(0, 0, 0.03), Color(0.8, 0.55, 0.3))
			M.co(s, V(0.06, 0.24), V(0.05, 0.09), V(-0.12, 0.06), V(0, 0, 0.05), c)
		"patron":
			for ix in 4:
				for iy in 4:
					M.b(s, V(-0.36 + ix * 0.24, -0.36 + iy * 0.24), V(0.23, 0.23, 0.06), ROJO if (ix + iy) % 2 == 0 else BLAN)
		"garrafa":
			lata(s, ROJO)
		"mezcla":
			M.t(s, V(-0.24, -0.4), V(-0.24, 0.3), 0.2, 0.2, Color(0.4, 0.75, 1.0), 18, M.LISA)
			M.t(s, V(0.24, -0.4), V(0.24, 0.06), 0.2, 0.2, NARA, 18, M.LISA)
			for x in [-0.24, 0.24]:
				M.t(s, V(x, -0.46), V(x, -0.4), 0.24, 0.24, ALU, 18)
				M.t(s, V(x, 0.46), V(x, 0.52), 0.24, 0.24, ALU, 18)
				for k in 3:
					var a := k * TAU / 3.0 + 0.5
					M.t(s, V(x + cos(a) * 0.21, -0.4, sin(a) * 0.21), V(x + cos(a) * 0.21, 0.48, sin(a) * 0.21), 0.018, 0.018, ALU, 5)
		"patrocinio":
			M.b(s, V(0, 0.18), V(1.2, 0.56, 0.06), ROJO)
			M.b(s, V(0, 0.18, 0.035), V(1.08, 0.44, 0.02), BLAN)
			M.b(s, V(0, 0.18, 0.05), V(0.9, 0.24, 0.02), AMAR, 0, 0, 0, false, M.pegatina(1))
			for x in [-0.4, 0.4]:
				M.t(s, V(x, -0.6), V(x, 0.0), 0.04, 0.04, GRIS, 8)
		"prima":
			M.t(s, V(-0.4, -0.6), V(-0.4, 0.6), 0.035, 0.035, ALU, 8)
			for ix in 5:
				for iy in 4:
					M.b(s, V(-0.28 + ix * 0.2, 0.5 - iy * 0.17), V(0.2, 0.17, 0.03), OSC if (ix + iy) % 2 == 0 else BLAN)
		"kilometraje":
			M.co(s, V(-0.3, -0.05), V(0.14, 0.5), V(-0.05, 0.014), V(0, 0, 0.03), BLAN)
			M.co(s, V(0.3, -0.05), V(-0.14, 0.5), V(0.05, 0.014), V(0, 0, 0.03), BLAN)
			for y in [-0.45, -0.1, 0.22]:
				M.b(s, V(0, y), V(0.07, 0.2, 0.03), AMAR)
			M.bola(s, V(0.3, 0.42, 0.14), V(0.18, 0.18, 0.1), ROJO, 14)
			M.t(s, V(0.3, 0.02, 0.14), V(0.3, 0.36, 0.14), 0.0, 0.16, ROJO, 14, M.LISA)
			M.bola(s, V(0.3, 0.43, 0.22), V(0.07, 0.07, 0.04), BLAN, 10)
		"apuestas":
			M.b(s, V(-0.22, -0.1, 0.1), V(0.56, 0.56, 0.56), BLAN)
			M.b(s, V(0.36, 0.12, -0.2), V(0.5, 0.5, 0.5), ROJO)
			for q in [V(-0.36, 0.04), V(-0.22, -0.1), V(-0.08, -0.24)]:
				M.t(s, q + V(0, 0, 0.38), q + V(0, 0, 0.39), 0.055, 0.055, OSC, 10)
			for q in [V(-0.3, 0.02), V(-0.12, 0.18)]:
				M.t(s, V(q.x, 0.18, q.y + 0.02), V(q.x, 0.19, q.y + 0.02), 0.055, 0.055, OSC, 10)
			for q in [V(0.36, 0.12)]:
				M.t(s, q + V(0, 0, 0.05), q + V(0, 0, 0.06), 0.06, 0.06, BLAN, 10)
		"contactos":
			M.redonda(s, V(0, 0), V(0.56, 1.0, 0.1), 0.08, OSC)
			M.b(s, V(0, 0.04, 0.052), V(0.48, 0.74, 0.01), Color(0.3, 0.7, 1.0))
			M.bola(s, V(0, 0.16, 0.06), V(0.11, 0.12, 0.02), BLAN, 12)
			M.bola(s, V(0, -0.14, 0.06), V(0.19, 0.16, 0.02), BLAN, 12)
			M.t(s, V(0, -0.41, 0.05), V(0, -0.41, 0.06), 0.045, 0.045, ALU, 12)
		"surtido":
			M.b(s, V(0, -0.2), V(0.9, 0.5, 0.6), Color(0.9, 0.7, 0.45), 0, 0, 0, false, M.CARTON)
			engranaje(s, V(-0.2, 0.2, 0.05), 0.26, 10, 0.1, ALU)
			muelle(s, V(0.22, 0.02, 0.05), 0.12, 0.5, 4.0, 0.03, ROJO)
			M.t(s, V(0.02, 0.05, -0.12), V(0.06, 0.5, -0.16), 0.06, 0.06, AMAR, 10)
		"repuesto":
			M.rueda(s, V(0, 0), V(0, 0, 1), 0.5, 0.26, 0, M.BANDA_MIXTA, 26)
			M.b(s, V(0.42, 0.42, 0.24), V(0.34, 0.1, 0.08), VERDE)
			M.b(s, V(0.42, 0.42, 0.24), V(0.1, 0.34, 0.08), VERDE)
		"chatarra":
			M.rueda(s, V(-0.36, -0.2, 0.1), V(0.2, 0.3, 1), 0.34, 0.2, 5, M.BANDA_LISA, 20)
			engranaje(s, V(0.3, -0.16, 0.2), 0.36, 12, 0.12, Color(0.85, 0.5, 0.28))
			M.b(s, V(0.04, 0.16, -0.16), V(0.6, 0.46, 0.4), VERDE, 0, 0, 0, false, M.OXIDO)
			muelle(s, V(-0.3, 0.12, -0.05), 0.11, 0.46, 4.0, 0.03, AMAR)
			M.t(s, V(0.36, 0.2, -0.1), V(0.5, 0.62, -0.1), 0.07, 0.07, ALU, 10)
		_:
			return


static func pieza(s: RefCounted, id: String) -> bool:
	match id:
		# ---------------------------------------------------- motor
		"filtro", "filtro_esponja":
			var c := ROJO if id == "filtro" else VERDE
			M.t(s, V(-0.1, 0), V(0.42, 0), 0.4, 0.28, c, 26, M.ACANALADO)
			M.t(s, V(-0.16, 0), V(-0.1, 0), 0.44, 0.44, OSC if id == "filtro" else AMAR, 26)
			M.t(s, V(0.42, 0), V(0.48, 0), 0.3, 0.26, M.C_CROMO, 22)
			M.t(s, V(-0.42, 0), V(-0.16, 0), 0.22, 0.22, ALU, 18)
		"admision":
			for k in 4:
				var x := -0.42 + k * 0.28
				M.t(s, V(x, -0.36, 0.1), V(x, 0.0, 0.02), 0.095, 0.095, ALU, 12)
				M.t(s, V(x, 0.0, 0.02), V(x, 0.26, -0.12), 0.095, 0.1, ALU, 12)
			M.t(s, V(-0.6, 0.3, -0.12), V(0.6, 0.3, -0.12), 0.19, 0.19, AZUL, 18)
			M.t(s, V(0.6, 0.3, -0.12), V(0.76, 0.3, -0.12), 0.15, 0.17, ALU, 16, Rect2(), M.PANAL)
			M.b(s, V(0, -0.38, 0.1), V(1.16, 0.07, 0.26), GRIS)
		"inyector", "iny_avion":
			var n := 1 if id == "inyector" else 3
			for k in n:
				var o := V((k - (n - 1) * 0.5) * 0.34, 0)
				M.t(s, o + V(0, -0.1), o + V(0, 0.34), 0.13, 0.13, AZUL if id == "inyector" else ROJO, 16)
				M.t(s, o + V(0, 0.34), o + V(0, 0.52), 0.08, 0.08, ALU, 12)
				M.t(s, o + V(0, 0.48), o + V(0, 0.54), 0.11, 0.11, OSC, 12)
				M.b(s, o + V(0.14, 0.18), V(0.18, 0.14, 0.14), OSC)
				M.t(s, o + V(0, -0.34), o + V(0, -0.1), 0.075, 0.1, ALU, 12)
				M.t(s, o + V(0, -0.42), o + V(0, -0.34), 0.03, 0.07, OSC, 10)
				for q in [-0.16, 0.0, 0.16]:
					M.t(s, o + V(q * 0.2, -0.46), o + V(q, -0.72), 0.008, 0.045, Color(1.0, 0.75, 0.2), 6, M.LISA)
			if n > 1:
				M.t(s, V(-0.55, 0.56), V(0.55, 0.56), 0.07, 0.07, AMAR, 12)
		"metanol":
			lata(s, Color(0.55, 0.3, 0.85), AMAR, 2)
			M.t(s, V(0.52, -0.4, 0.1), V(0.52, 0.2, 0.1), 0.09, 0.09, ALU, 14)
			M.t(s, V(0.52, 0.2, 0.1), V(0.24, 0.62), 0.025, 0.025, AZUL, 8)
		"carburador", "carb_doble":
			for x in [-0.22, 0.22]:
				M.t(s, V(x, 0.08), V(x, 0.34), 0.17, 0.17, ALU, 18)
				M.t(s, V(x, 0.34), V(x, 0.46), 0.17, 0.23, ALU, 18, Rect2(), M.LISA)
				M.t(s, V(x, 0.45), V(x, 0.465), 0.17, 0.17, OSC, 16)
			M.b(s, V(0, 0.0), V(0.84, 0.24, 0.4), GRIS)
			M.b(s, V(0, -0.22), V(0.66, 0.26, 0.46), COBRE if id == "carburador" else AMAR)
			M.t(s, V(-0.5, 0.02, 0.1), V(0.5, 0.02, 0.1), 0.03, 0.03, M.C_CROMO, 8)
			M.t(s, V(0.48, -0.1, 0.1), V(0.48, 0.16, 0.1), 0.05, 0.05, OSC, 10)
		"bomba", "bomba_trasvase":
			M.t(s, V(-0.4, 0), V(0.3, 0), 0.26, 0.26, ROJO if id == "bomba" else AMAR, 22)
			for x in [-0.44, 0.3]:
				M.t(s, V(x, 0), V(x + 0.07, 0), 0.29, 0.29, ALU, 22)
			M.t(s, V(-0.66, 0), V(-0.44, 0), 0.09, 0.09, ALU, 12)
			M.t(s, V(0.37, 0), V(0.6, 0), 0.09, 0.09, ALU, 12)
			M.t(s, V(0.14, 0.24), V(0.14, 0.42), 0.05, 0.05, OSC, 10)
			if id == "bomba_trasvase":
				M.t(s, V(0.6, 0), V(0.72, -0.5), 0.07, 0.07, OSC, 10)
				M.t(s, V(-0.66, 0), V(-0.8, -0.5), 0.07, 0.07, OSC, 10)
		"turbo":
			E3.caracol(s, V(0, 0), 0.5, ALU)
		"turbo_g":
			E3.caracol(s, V(0, 0), 0.5, Color(0.55, 0.75, 1.0))
		"turbo_moto":
			E3.caracol(s, V(0, 0), 0.5, Color(0.6, 0.95, 0.65))
		"microturbo":
			E3.caracol(s, V(0, 0), 0.34, AMAR)
			M.t(s, V(0.5, -0.5), V(0.5, -0.45), 0.24, 0.24, AMAR, 20)
			M.t(s, V(-0.5, -0.5), V(0.5, -0.5), 0.02, 0.02, OSC, 6)
		"turbo_camion":
			E3.caracol(s, V(0, 0), 0.5, ROJO)
		"biturbo":
			E3.caracol(s, V(-0.34, 0.16, -0.1), 0.36, ALU)
			E3.caracol(s, V(0.42, -0.12, 0.2), 0.36, NARA)
		"compresor":
			M.b(s, V(0, 0), V(0.96, 0.42, 0.5), ALU, 0, 0, 0, false, M.LAMAS)
			M.b(s, V(-0.06, 0.34), V(0.6, 0.28, 0.42), ROJO)
			M.b(s, V(-0.06, 0.34, 0.215), V(0.5, 0.18, 0.02), OSC, 0, 0, 0, false, M.PANAL)
			M.t(s, V(0.48, -0.02), V(0.62, -0.02), 0.2, 0.2, OSC, 20)
			M.t(s, V(0.62, -0.02), V(0.64, -0.02), 0.13, 0.13, ALU, 16)
			M.b(s, V(0, -0.27), V(1.06, 0.1, 0.56), GRIS)
		"intercooler":
			M.b(s, V(0, 0), V(0.96, 0.6, 0.16), ALU, 0, 0, 0, false, M.RADIADOR)
			for x in [-0.56, 0.56]:
				M.b(s, V(x, 0), V(0.18, 0.62, 0.2), AZUL)
				M.t(s, V(x, 0.3 * signf(x)), V(x * 1.1, 0.56 * signf(x)), 0.1, 0.1, ALU, 14)
		"bujias", "encendido":
			var o := V(0, 0) if id == "bujias" else V(-0.3, 0)
			M.t(s, o + V(0, 0.02), o + V(0, 0.5), 0.12, 0.09, BLAN, 14, M.LISA)
			for y in [0.12, 0.22, 0.32]:
				M.t(s, o + V(0, y), o + V(0, y + 0.04), 0.135, 0.135, BLAN, 14, M.LISA)
			M.t(s, o + V(0, 0.5), o + V(0, 0.62), 0.05, 0.05, ALU, 10)
			M.t(s, o + V(0, -0.14), o + V(0, 0.02), 0.2, 0.2, ALU, 6)
			M.t(s, o + V(0, -0.46), o + V(0, -0.14), 0.12, 0.13, GRIS, 14, M.ACANALADO)
			M.t(s, o + V(0, -0.56), o + V(0, -0.46), 0.03, 0.03, COBRE, 8)
			M.b(s, o + V(0.05, -0.6), V(0.16, 0.035, 0.06), ALU)
			M.b(s, o + V(0.12, -0.53), V(0.035, 0.16, 0.06), ALU)
			M.bola(s, o + V(0, -0.58), V(0.09, 0.05, 0.09), Color(0.4, 0.8, 1.0, 0.75), 8)
			if id == "encendido":
				M.redonda(s, V(0.32, 0.0), V(0.5, 0.7, 0.3), 0.06, ROJO)
				M.b(s, V(0.32, 0.05, 0.16), V(0.34, 0.24, 0.02), BLAN)
				M.t(s, V(0.32, 0.35), V(0.28, 0.6), 0.03, 0.03, OSC, 8)
				M.t(s, V(0.28, 0.6), V(-0.3, 0.64), 0.03, 0.03, OSC, 8)
		"levas":
			for q in [0.17, -0.17]:
				M.t(s, V(-0.66, q), V(0.66, q), 0.055, 0.055, ALU, 12)
				for k in 5:
					var a = k * 1.3 + q * 9.0
					var x := -0.5 + k * 0.25
					M.t(s, V(x - 0.045, q), V(x + 0.045, q), 0.12, 0.12, COBRE, 14)
					M.t(s, V(x - 0.045, q + cos(a) * 0.09, sin(a) * 0.09), V(x + 0.045, q + cos(a) * 0.09, sin(a) * 0.09), 0.07, 0.07, COBRE, 10)
			for q in [0.17, -0.17]:
				M.t(s, V(0.62, q), V(0.7, q), 0.16, 0.16, GRIS, 14)
		"culata", "culata_alu":
			M.b(s, V(0, 0), V(1.2, 0.3, 0.56), ALU if id == "culata_alu" else GRIS)
			M.b(s, V(0, 0.2), V(1.1, 0.12, 0.3), AZUL if id == "culata_alu" else ROJO)
			for k in 4:
				var x := -0.42 + k * 0.28
				M.t(s, V(x, 0.0, 0.28), V(x, 0.0, 0.32), 0.095, 0.095, ALU, 14)
				M.t(s, V(x, 0.0, 0.32), V(x, 0.0, 0.325), 0.07, 0.07, OSC, 14)
				M.t(s, V(x, 0.26), V(x, 0.36), 0.035, 0.035, BLAN, 8)
		"radiador", "radiador_camion":
			var c := OSC if id == "radiador" else ROJO
			M.b(s, V(0, 0), V(0.94, 0.76, 0.14), Color.WHITE, 0, 0, 0, false, M.RADIADOR)
			for y in [-0.44, 0.44]:
				M.b(s, V(0, y), V(1.02, 0.16, 0.2), c)
			M.t(s, V(0.3, 0.5), V(0.3, 0.62), 0.08, 0.08, AMAR, 12)
			M.t(s, V(-0.4, 0.44, 0.1), V(-0.4, 0.44, 0.26), 0.07, 0.07, ALU, 10)
			if id == "radiador_camion":
				for k in 5:
					var a := k * TAU / 5.0
					M.co(s, V(cos(a), sin(a)) * 0.18 + V(0, 0, 0.12), V(cos(a), sin(a)) * 0.15, V(-sin(a), cos(a), 0.4) * 0.07, V(0, 0, 0.012), AMAR)
				M.t(s, V(0, 0, 0.08), V(0, 0, 0.16), 0.08, 0.08, OSC, 12)
		"escape", "silenciador":
			M.t(s, V(-0.3, 0.05), V(0.36, 0.05), 0.2, 0.2, M.C_CROMO if id == "escape" else ROSA, 20)
			for x in [-0.34, 0.33]:
				M.t(s, V(x, 0.05), V(x + 0.05, 0.05), 0.215, 0.215, OSC, 20)
			M.t(s, V(-0.76, 0.2), V(-0.34, 0.05), 0.075, 0.08, COBRE, 12)
			for y in [0.12, -0.06]:
				M.t(s, V(0.36, y), V(0.7, y), 0.085, 0.09, M.C_CROMO, 14)
				M.t(s, V(0.7, y), V(0.705, y), 0.07, 0.07, OSC, 14)
			if id == "silenciador":
				for k in 4:
					M.bola(s, V(-0.22 + k * 0.15, 0.05, 0.2), V(0.045, 0.045, 0.02), BLAN, 8)
		"colector":
			for k in 4:
				var z := -0.36 + k * 0.24
				M.t(s, V(-0.6, 0.3, z), V(-0.24, 0.24, z), 0.075, 0.075, COBRE, 12)
				M.t(s, V(-0.24, 0.24, z), V(0.22, -0.1, z * 0.3), 0.075, 0.075, COBRE, 12)
			M.t(s, V(0.2, -0.09), V(0.66, -0.24), 0.17, 0.11, COBRE, 16)
			M.b(s, V(-0.62, 0.3), V(0.06, 0.24, 1.0), ALU)
		"ciguenal":
			for k in 5:
				var x := -0.56 + k * 0.28
				M.t(s, V(x - 0.05, 0), V(x + 0.05, 0), 0.09, 0.09, ALU, 14)
				if k < 4:
					var y := 0.18 if k % 2 == 0 else -0.18
					for q in [0.08, 0.2]:
						M.co(s, V(x + q, y * 0.35), V(0.03, 0), V(0, 0.27), V(0, 0, 0.14), GRIS, M.METAL)
					M.t(s, V(x + 0.08, y), V(x + 0.2, y), 0.08, 0.08, ALU, 12)
			M.t(s, V(0.62, 0), V(0.78, 0), 0.06, 0.06, ALU, 12)
			M.t(s, V(-0.72, 0), V(-0.62, 0), 0.2, 0.2, AMAR, 18)
		"cohete":
			M.t(s, V(-0.5, 0), V(0.0, 0), 0.4, 0.14, Color(0.65, 0.45, 0.32), 24, M.METAL, M.FUEGO)
			M.t(s, V(0.0, 0), V(0.22, 0), 0.14, 0.24, ALU, 20)
			M.t(s, V(0.22, 0), V(0.5, 0), 0.24, 0.24, BLAN, 20)
			M.t(s, V(0.3, 0), V(0.36, 0), 0.255, 0.255, ROJO, 20)
			M.bola(s, V(0.5, 0), V(0.14, 0.24, 0.24), ALU, 14)
		"nitro":
			bombona(s, V(0, -0.6), 0.27, 1.05, AZUL)
		"nitro_doble":
			bombona(s, V(-0.28, -0.6), 0.24, 1.05, AZUL)
			bombona(s, V(0.28, -0.6), 0.24, 1.05, AZUL)
		"nitro_botella":
			bombona(s, V(0, -0.6), 0.27, 1.05, Color(0.1, 0.7, 0.9))
		"nitro_carreras":
			bombona(s, V(-0.3, -0.6, -0.1), 0.23, 1.0, Color(0.55, 0.2, 0.85))
			bombona(s, V(0.3, -0.6, -0.1), 0.23, 1.0, Color(0.55, 0.2, 0.85))
			bombona(s, V(0, -0.64, 0.22), 0.23, 1.0, Color(0.75, 0.25, 0.95))
		# ---------------------------------------------------- transmisión
		"caja", "secuencial", "reductora":
			var c := {"caja": ALU, "secuencial": Color(0.35, 0.37, 0.42), "reductora": VERDE}[id] as Color
			M.t(s, V(-0.5, 0), V(-0.24, 0), 0.4, 0.26, c, 20)
			M.b(s, V(0.06, 0), V(0.62, 0.46, 0.42), c)
			for k in 4:
				M.b(s, V(-0.12 + k * 0.13, 0), V(0.03, 0.5, 0.46), c.darkened(0.2))
			M.t(s, V(0.36, 0), V(0.62, 0), 0.15, 0.1, c, 16)
			M.t(s, V(0.62, 0), V(0.72, 0), 0.06, 0.06, M.C_CROMO, 10)
			M.t(s, V(0.1, 0.22), V(0.16, 0.6), 0.03, 0.025, M.C_CROMO, 8)
			M.bola(s, V(0.17, 0.64), V(0.09, 0.09, 0.09), OSC if id == "caja" else ROJO, 14)
		"embrague", "embrague_ceramico":
			M.t(s, V(0, 0, -0.05), V(0, 0, 0.02), 0.52, 0.52, ALU, 28, M.METAL)
			for k in 8 if id == "embrague" else 6:
				var a := k * TAU / (8.0 if id == "embrague" else 6.0)
				M.co(s, V(cos(a), sin(a)) * 0.4 + V(0, 0, 0.04), V(cos(a), sin(a)) * 0.09, V(-sin(a), cos(a)) * (0.13 if id == "embrague" else 0.1), V(0, 0, 0.03), COBRE if id == "embrague" else AMAR, M.LISA)
			for k in 6:
				var a := k * TAU / 6.0 + 0.3
				M.t(s, V(cos(a) * 0.2 - sin(a) * 0.06, sin(a) * 0.2 + cos(a) * 0.06, 0.06), V(cos(a) * 0.2 + sin(a) * 0.06, sin(a) * 0.2 - cos(a) * 0.06, 0.06), 0.045, 0.045, ROJO, 8)
			M.t(s, V(0, 0, 0.0), V(0, 0, 0.12), 0.11, 0.1, OSC, 14)
		"diferencial", "dif_soldado":
			M.bola(s, V(0, 0), V(0.36, 0.38, 0.36), GRIS if id == "diferencial" else COBRE, 18)
			M.t(s, V(-0.85, 0), V(0.85, 0), 0.1, 0.1, GRIS, 14)
			for x in [-0.88, 0.82]:
				M.t(s, V(x, 0), V(x + 0.06, 0), 0.2, 0.2, ALU, 18)
			M.t(s, V(0, 0, 0.28), V(0, 0, 0.36), 0.28, 0.28, ALU, 20)
			for k in 8:
				var a := k * TAU / 8.0
				tuerca(s, V(cos(a) * 0.22, sin(a) * 0.22, 0.36), 0.035, 0.03, OSC)
			if id == "dif_soldado":
				for k in 5:
					M.bola(s, V(-0.14 + k * 0.07, 0.02 * (k % 2), 0.38), V(0.05, 0.05, 0.03), Color(1.0, 0.7, 0.2, 0.75), 8)
		"grupo_corto":
			engranaje(s, V(-0.2, 0.06), 0.46, 16, 0.14, NARA)
			engranaje(s, V(0.44, -0.2), 0.26, 9, 0.16, ALU)
		"grupo_largo":
			engranaje(s, V(-0.34, -0.12), 0.3, 10, 0.16, ALU)
			engranaje(s, V(0.24, 0.1), 0.46, 16, 0.14, AZUL)
		"volante_ligero":
			M.t(s, V(0, 0, -0.05), V(0, 0, 0.05), 0.5, 0.5, ALU, 30, M.METAL)
			for k in 30:
				var a := k * TAU / 30.0
				M.co(s, V(cos(a), sin(a)) * 0.52, V(cos(a), sin(a)) * 0.03, V(-sin(a), cos(a)) * 0.03, V(0, 0, 0.05), GRIS, M.METAL)
			for k in 6:
				var a := k * TAU / 6.0
				M.t(s, V(cos(a), sin(a)) * 0.32 + V(0, 0, 0.05), V(cos(a), sin(a)) * 0.32 + V(0, 0, 0.055), 0.095, 0.095, OSC, 14)
			M.t(s, V(0, 0, 0.05), V(0, 0, 0.09), 0.13, 0.13, AZUL, 16)
		"cadena_bici":
			engranaje(s, V(-0.4, 0), 0.34, 14, 0.06, ALU)
			engranaje(s, V(0.5, 0), 0.18, 8, 0.06, ALU)
			for q in [[V(-0.38, 0.36), V(0.5, 0.2)], [V(-0.38, -0.36), V(0.5, -0.2)]]:
				for k in 9:
					var a: Vector3 = (q[0] as Vector3).lerp(q[1], k / 9.0)
					var b: Vector3 = (q[0] as Vector3).lerp(q[1], (k + 0.72) / 9.0)
					M.t(s, a, b, 0.045, 0.045, AMAR if k % 2 == 0 else OSC, 6)
		"cardan":
			M.t(s, V(-0.5, 0), V(0.5, 0), 0.12, 0.12, ALU, 18)
			for lado in [-1.0, 1.0]:
				for z in [-0.1, 0.1]:
					M.b(s, V(lado * 0.58, 0, z), V(0.2, 0.2, 0.06), GRIS)
				M.t(s, V(lado * 0.64, -0.17), V(lado * 0.64, 0.17), 0.055, 0.055, AMAR, 10)
				M.t(s, V(lado * 0.64, 0, -0.17), V(lado * 0.64, 0, 0.17), 0.055, 0.055, AMAR, 10)
				M.t(s, V(lado * 0.7, 0), V(lado * 0.84, 0), 0.13, 0.13, GRIS, 16)
			M.t(s, V(-0.06, 0), V(0.06, 0), 0.135, 0.135, ROJO, 18)
		# ---------------------------------------------------- chasis
		"suspension":
			amortiguador(s, ROJO, ALU)
		"amort_aceite":
			amortiguador(s, AMAR, AZUL, true)
		"muelles_salto":
			muelle(s, V(0, -0.5), 0.34, 1.05, 4.5, 0.06, VERDE)
			for y in [-0.56, 0.54]:
				M.t(s, V(0, y), V(0, y + 0.06), 0.42, 0.42, OSC, 22)
		"cama_elastica":
			for k in 26:
				var a := k * TAU / 26.0
				var b := (k + 1) * TAU / 26.0
				M.t(s, V(cos(a) * 0.62, 0.1, sin(a) * 0.62), V(cos(b) * 0.62, 0.1, sin(b) * 0.62), 0.05, 0.05, AZUL, 8, M.LISA)
			M.t(s, V(0, 0.09), V(0, 0.11), 0.54, 0.54, OSC, 26)
			for k in 4:
				var a := k * TAU / 4.0 + 0.5
				muelle(s, V(cos(a) * 0.55, -0.42, sin(a) * 0.55), 0.09, 0.5, 4.0, 0.025, ALU)
		"lowrider":
			amortiguador(s, Color(0.75, 0.3, 0.95), M.C_CROMO, true)
		"direccion", "dir_asistida":
			volante(s, 0.5, OSC, AZUL if id == "direccion" else VERDE)
			if id == "dir_asistida":
				M.t(s, V(0, 0, -0.5), V(0, 0, 0), 0.07, 0.07, ALU, 12)
		"volante_carreras":
			volante(s, 0.5, Color(0.75, 0.1, 0.08), OSC, true)
		"antivuelco", "chasis_tubular":
			var c := BLAN if id == "antivuelco" else NARA
			var q := [V(-0.5, -0.4), V(-0.36, 0.36), V(0.36, 0.36), V(0.5, -0.4)]
			for z in [-0.4, 0.4]:
				for k in 3:
					M.t(s, q[k] + V(0, 0, z), q[k + 1] + V(0, 0, z), 0.05, 0.05, c, 10, M.LISA)
			for k in 4:
				M.t(s, q[k] + V(0, 0, -0.4), q[k] + V(0, 0, 0.4), 0.05, 0.05, c, 10, M.LISA)
			M.t(s, q[1] + V(0, 0, 0.4), q[2] + V(0, 0, -0.4), 0.04, 0.04, c, 8, M.LISA)
			M.t(s, q[2] + V(0, 0, 0.4), q[1] + V(0, 0, -0.4), 0.04, 0.04, c, 8, M.LISA)
			if id == "chasis_tubular":
				for z in [-0.4, 0.4]:
					M.t(s, q[0] + V(0, 0, z), q[2] + V(0, 0, z), 0.035, 0.035, c, 8, M.LISA)
					M.t(s, q[0] + V(0, 0, z), q[3] + V(0, 0, z), 0.05, 0.05, c, 8, M.LISA)
		"bajos":
			M.b(s, V(0, -0.1), V(1.1, 0.06, 0.8), ALU, 0, 0, 0, false, M.DIAMANTE)
			M.co(s, V(0, 0.02, 0.5), V(0.55, 0, 0), V(0, 0.025, -0.01), V(0, 0.13, 0.13), ALU, M.DIAMANTE)
			for x in [-0.42, 0.42]:
				for z in [-0.3, 0.25]:
					M.t(s, V(x, -0.07, z), V(x, -0.03, z), 0.05, 0.05, OSC, 6)
		"bajos_trineo":
			for x in [-0.36, 0.36]:
				M.t(s, V(x, -0.2, -0.6), V(x, -0.2, 0.4), 0.05, 0.05, ROJO, 10, M.LISA)
				M.t(s, V(x, -0.2, 0.4), V(x, 0.0, 0.62), 0.05, 0.05, ROJO, 10, M.LISA)
				for z in [-0.4, 0.2]:
					M.t(s, V(x, -0.2, z), V(x, 0.05, z), 0.035, 0.035, OSC, 8)
			for k in 4:
				M.b(s, V(-0.3 + k * 0.2, 0.08, -0.1), V(0.17, 0.05, 1.0), Color(1, 0.85, 0.6), 0, 0, 0, false, M.MADERA)
		"lastre":
			for q in [V(-0.3, -0.22, 0.05), V(0.32, -0.22, 0.0), V(0.0, 0.08, 0.02)]:
				M.redonda(s, q, V(0.6, 0.3, 0.46), 0.14, Color(0.95, 0.8, 0.55), [M.LONA, M.LONA, M.LONA, M.LONA])
		"barra_torreta":
			M.t(s, V(-0.6, 0.1), V(0.6, 0.1), 0.06, 0.06, ROJO, 14)
			for x in [-0.62, 0.62]:
				M.t(s, V(x, -0.12), V(x, 0.0), 0.24, 0.2, OSC, 18)
				M.t(s, V(x, 0.0), V(x, 0.14), 0.12, 0.1, ALU, 12)
			for x in [-0.2, 0.2]:
				M.t(s, V(x - 0.05, 0.1), V(x + 0.05, 0.1), 0.085, 0.085, AMAR, 12)
		"airbag_techo":
			M.redonda(s, V(0, 0.12), V(1.0, 0.6, 0.7), 0.26, BLAN)
			for x in [-0.25, 0.25]:
				M.b(s, V(x, 0.12, 0.35), V(0.02, 0.44, 0.02), Color(0.75, 0.75, 0.75))
			M.b(s, V(0, -0.26), V(1.05, 0.14, 0.5), OSC)
			M.b(s, V(0, -0.26, 0.255), V(0.4, 0.08, 0.02), ROJO)
		"contrapeso":
			for k in 3:
				M.b(s, V(0, -0.34 + k * 0.28), V(0.96, 0.26, 0.6), AMAR if k % 2 == 0 else OSC)
			M.t(s, V(-0.16, 0.36), V(-0.16, 0.56), 0.04, 0.04, ALU, 8)
			M.t(s, V(0.16, 0.36), V(0.16, 0.56), 0.04, 0.04, ALU, 8)
			M.t(s, V(-0.18, 0.56), V(0.18, 0.56), 0.04, 0.04, ALU, 8)
		"frenos_disco":
			disco(s, 0.5, ALU)
			M.redonda(s, V(0.4, 0.22, 0.02), V(0.3, 0.5, 0.3), 0.08, ROJO)
		"estela_luz":
			# una cinta de luz en curva que sale de su emisor
			var na := 14
			for i in na:
				var pa := []
				for q in 2:
					var f := float(i + q) / na
					var an := lerpf(-0.25, 2.1, f)
					pa.append(Vector3(cos(an) * 0.62 - 0.1, -0.1, sin(an) * 0.62 - 0.3))
				for w in [[0.0, 0.05, Color(0.95, 1.0, 1.0, 0.75)], [0.05, 0.4, Color(0.05, 0.62, 1.0, 0.75)], [0.4, 0.45, Color(0.95, 1.0, 1.0, 0.75)]]:
					s.cuad(pa[0] + Vector3(0, w[0], 0), pa[1] + Vector3(0, w[0], 0), pa[1] + Vector3(0, w[1], 0), pa[0] + Vector3(0, w[1], 0), w[2], M.LISA, pa[0] + Vector3(0.1, 0, 0.3))
			M.t(s, V(0.5, 0.12, -0.56), V(0.5, 0.12, -0.36), 0.27, 0.24, OSC, 18)
		"paracaidas_techo":
			for q in 3:
				var cp: Vector3 = [V(-0.42, 0.1, 0.1), V(0.42, 0.1, 0.1), V(0, 0.36, -0.3)][q]
				for k in 8:
					var a := k * TAU / 8.0
					var b := (k + 1) * TAU / 8.0
					var col := Color(1.0, 0.55, 0.1) if k % 2 == 0 else BLAN
					var pr := [[0.42, 0.0], [0.38, 0.14], [0.24, 0.25], [0.04, 0.29]]
					for j in 3:
						s.cuad(cp + V(cos(a) * pr[j][0], pr[j][1], sin(a) * pr[j][0]), cp + V(cos(b) * pr[j][0], pr[j][1], sin(b) * pr[j][0]),
							cp + V(cos(b) * pr[j + 1][0], pr[j + 1][1], sin(b) * pr[j + 1][0]), cp + V(cos(a) * pr[j + 1][0], pr[j + 1][1], sin(a) * pr[j + 1][0]), col, M.LISA, V(cos(a + 0.4), 0.8, sin(a + 0.4)))
					M.t(s, cp + V(cos(a) * 0.41, 0, sin(a) * 0.41), V(0, -0.62), 0.011, 0.011, BLAN, 4, M.LISA)
			M.b(s, V(0, -0.64), V(0.3, 0.16, 0.2), OSC)
		"paracaidas":
			for k in 8:
				var a := k * TAU / 8.0
				var b := (k + 1) * TAU / 8.0
				var col := ROJO if k % 2 == 0 else BLAN
				var pr := [[0.62, 0.0], [0.56, 0.2], [0.36, 0.36], [0.06, 0.42]]
				for j in 3:
					s.cuad(V(cos(a) * pr[j][0], pr[j][1] + 0.15, sin(a) * pr[j][0]), V(cos(b) * pr[j][0], pr[j][1] + 0.15, sin(b) * pr[j][0]),
						V(cos(b) * pr[j + 1][0], pr[j + 1][1] + 0.15, sin(b) * pr[j + 1][0]), V(cos(a) * pr[j + 1][0], pr[j + 1][1] + 0.15, sin(a) * pr[j + 1][0]), col, M.LISA, V(cos(a + 0.4), 0.8, sin(a + 0.4)))
				M.t(s, V(cos(a) * 0.61, 0.15, sin(a) * 0.61), V(0, -0.6), 0.012, 0.012, BLAN, 4, M.LISA)
			M.b(s, V(0, -0.62), V(0.2, 0.16, 0.16), OSC)
		"asiento_eyectable", "asiento", "traseros":
			var c := ROJO if id == "asiento_eyectable" else (AZUL if id == "asiento" else VERDE)
			for x in ([-0.34, 0.34] if id == "traseros" else [0.0]):
				M.redonda(s, V(x, -0.2, 0.08), V(0.56, 0.2, 0.56), 0.08, c)
				M.co(s, V(x, 0.2, -0.22), V(0.26, 0, 0), V(0, 0.36, -0.08), V(0, 0.02, 0.08), c, M.CUERO)
				M.redonda(s, V(x, 0.62, -0.32), V(0.3, 0.2, 0.14), 0.06, c)
			if id == "asiento_eyectable":
				for x in [-0.18, 0.18]:
					M.t(s, V(x, -0.36), V(x, -0.28), 0.1, 0.08, OSC, 12)
					M.t(s, V(x, -0.66), V(x, -0.36), 0.01, 0.1, Color(1.0, 0.6, 0.1, 0.75), 10, M.FUEGO)
		"ancla_arena":
			M.t(s, V(0, -0.4), V(0, 0.45), 0.05, 0.05, ALU, 10)
			M.co(s, V(0, -0.36, 0.05), V(0.36, 0, 0), V(0, 0.16, 0.1), V(0, 0.01, -0.02), AMAR, M.METAL)
			M.t(s, V(-0.2, 0.45), V(0.2, 0.45), 0.05, 0.05, AMAR, 10)
		# ---------------------------------------------------- ruedas (accesorios)
		"gato", "gato_boxes":
			var c := ROJO if id == "gato" else AMAR
			M.b(s, V(0, -0.34), V(1.0, 0.14, 0.42), c)
			M.co(s, V(0.04, -0.06), V(0.4, 0.2), V(-0.03, 0.06), V(0, 0, 0.12), c)
			M.t(s, V(0.42, 0.14), V(0.42, 0.22), 0.15, 0.15, OSC, 16)
			M.t(s, V(-0.42, -0.26), V(-0.66, 0.46), 0.04, 0.04, ALU, 10)
			M.t(s, V(-0.64, 0.4), V(-0.7, 0.6), 0.055, 0.055, OSC, 10)
			for x in [-0.36, 0.36]:
				M.t(s, V(x, -0.42, -0.24), V(x, -0.42, 0.24), 0.1, 0.1, OSC, 14)
			if id == "gato_boxes":
				M.t(s, V(-0.1, -0.2, 0.24), V(0.3, -0.2, 0.24), 0.09, 0.09, AZUL, 12)
		"llantas", "beadlock":
			var cc := 1 if id == "llantas" else 2
			M.t(s, V(0, 0, -0.12), V(0, 0, 0.12), 0.5, 0.5, ALU, 28, M.METAL, M.cara_rueda(cc))
			M.t(s, V(0, 0, 0.1), V(0, 0, 0.15), 0.52, 0.5, ALU if id == "llantas" else ROJO, 28, Rect2(), M.LISA)
			M.t(s, V(0, 0, 0.14), V(0, 0, 0.155), 0.43, 0.43, OSC, 28)
			for k in 5 if id == "llantas" else 8:
				var a := k * TAU / (5.0 if id == "llantas" else 8.0)
				M.co(s, V(cos(a), sin(a)) * 0.25 + V(0, 0, 0.16), V(cos(a), sin(a)) * 0.2, V(-sin(a), cos(a)) * (0.06 if id == "llantas" else 0.035), V(0, 0, 0.02), ALU, M.METAL)
			M.t(s, V(0, 0, 0.14), V(0, 0, 0.22), 0.11, 0.09, AMAR if id == "llantas" else OSC, 16)
			if id == "beadlock":
				for k in 14:
					var a := k * TAU / 14.0
					tuerca(s, V(cos(a) * 0.475, sin(a) * 0.475, 0.15), 0.03, 0.03, ALU)
		"inflado":
			M.t(s, V(-0.4, -0.1), V(0.3, -0.1), 0.22, 0.22, NARA, 20)
			for x in [-0.4, 0.3]:
				M.bola(s, V(x, -0.1), V(0.1, 0.22, 0.22), NARA, 14)
			M.b(s, V(-0.06, 0.22), V(0.34, 0.24, 0.26), OSC)
			M.t(s, V(0.26, 0.2, 0.05), V(0.26, 0.2, 0.12), 0.13, 0.13, BLAN, 18)
			M.co(s, V(0.28, 0.23, 0.13), V(0.04, 0.05), V(-0.01, 0.008), V(0, 0, 0.005), ROJO)
			M.t(s, V(0.4, -0.1), V(0.62, 0.3), 0.03, 0.03, AZUL, 8)
			for x in [-0.28, 0.2]:
				M.b(s, V(x, -0.36), V(0.08, 0.1, 0.3), OSC)
		"antipinchazos":
			bote(s, V(0, -0.6), 0.26, 1.15, VERDE, OSC, BLAN)
			M.t(s, V(0, 0.5), V(0.36, 0.44), 0.03, 0.03, BLAN, 8)
		"autorreparables", "autorreparacion":
			M.rueda(s, V(0, 0), V(0, 0, 1), 0.52, 0.26, 1, M.BANDA_TACOS, 28)
			var c := VERDE if id == "autorreparables" else Color(0.4, 0.8, 1.0)
			M.b(s, V(0.3, 0.28, 0.2), V(0.36, 0.12, 0.08), c)
			M.b(s, V(0.3, 0.28, 0.2), V(0.12, 0.36, 0.08), c)
		# ---------------------------------------------------- aero
		"splitter":
			M.b(s, V(0, 0), V(1.3, 0.05, 0.42), OSC, 0.12, 0, 0.1, false, M.CARBONO)
			for x in [-0.4, 0.4]:
				M.t(s, V(x, 0.03, 0.1), V(x, 0.34, -0.12), 0.022, 0.022, ALU, 6)
			for x in [-0.64, 0.64]:
				M.b(s, V(x, 0.08), V(0.03, 0.2, 0.42), ROJO)
		"difusor":
			M.b(s, V(0, 0.1), V(1.3, 0.05, 0.7), Color.WHITE, 0, 0, 0, false, M.CARBONO)
			for k in 6:
				M.co(s, V(-0.55 + k * 0.22, -0.06, 0.1), V(0.015, 0, 0), V(0, 0.14, 0), V(0, 0.03, 0.34), OSC if k % 2 == 0 else ROJO, M.LISA)
			M.b(s, V(0, 0.2, 0.3), V(1.36, 0.16, 0.1), OSC)
			M.b(s, V(0, 0.2, 0.36), V(0.24, 0.08, 0.02), Color(1.0, 0.15, 0.1, 0.75), 0, 0, 0, false, M.LISA)
		"toma_techo":
			M.redonda(s, V(0, 0, -0.1), V(0.6, 0.42, 0.9), 0.12, ROJO, [], 0.0, 0.3)
			M.b(s, V(0, 0.0, 0.36), V(0.46, 0.28, 0.02), OSC, 0, 0, 0, false, M.PANAL)
			M.b(s, V(0, -0.24, -0.1), V(0.8, 0.06, 1.0), OSC)
		"faldones":
			for z in [-0.26, 0.26]:
				M.b(s, V(0, 0, z), V(1.3, 0.2, 0.05), Color.WHITE, 0, 0, 0, false, M.CARBONO)
				M.b(s, V(0, -0.12, z + 0.05), V(1.3, 0.05, 0.14), ROJO)
		"cola_larga":
			M.redonda(s, V(0, 0), V(0.7, 0.42, 1.3), 0.16, AZUL, [], 0.0, 0.5)
			M.co(s, V(0, 0.36, -0.42), V(0.025, 0, 0), V(0, 0.26, -0.1), V(0, 0, 0.24), BLAN)
		"deflector":
			M.co(s, V(0, 0), V(0.6, 0, 0), V(0, 0.24, -0.12), V(0, 0.01, 0.02), Color(0.5, 0.75, 0.95), M.LISA)
			for x in [-0.45, 0.45]:
				M.b(s, V(x, -0.28, 0.1), V(0.06, 0.1, 0.12), OSC)
			for k in 3:
				M.t(s, V(-0.3 + k * 0.2, -0.1, 0.5), V(-0.2 + k * 0.2, 0.36, 0.3), 0.02, 0.02, AMAR, 6)
		"drs":
			M.co(s, V(0, 0.16, 0), V(0.62, 0, 0), V(0, 0.02, 0), V(0, 0.0, 0.18), Color.WHITE, M.CARBONO)
			M.co(s, V(0, 0.36, -0.16), V(0.62, 0, 0), V(0, 0.1, -0.03), V(0, 0.01, 0.018), ROJO)
			for x in [-0.63, 0.63]:
				M.b(s, V(x, 0.2, -0.04), V(0.04, 0.5, 0.5), OSC)
			for x in [-0.22, 0.22]:
				M.b(s, V(x, -0.14), V(0.05, 0.6, 0.1), ALU)
			M.t(s, V(0, 0.2, -0.06), V(0, 0.36, -0.1), 0.04, 0.04, AMAR, 10)
		"morro_rebufo":
			M.redonda(s, V(0, 0, -0.1), V(0.84, 0.36, 0.7), 0.14, AMAR, [], 0.22, 0.0)
			M.t(s, V(0, -0.02, 0.2), V(0, -0.02, 0.62), 0.16, 0.02, AMAR, 16, M.LISA)
			for x in [-0.26, 0.26]:
				M.b(s, V(x, -0.02, 0.24), V(0.2, 0.12, 0.03), OSC, 0, 0, 0, false, M.PANAL)
		"cometa":
			for q in [[V(0, 0.55), V(0.36, 0.15), ROJO], [V(0.36, 0.15), V(0, -0.5), AZUL], [V(0, -0.5), V(-0.36, 0.15), AMAR], [V(-0.36, 0.15), V(0, 0.55), VERDE]]:
				s.trian(V(0, 0.15, 0.06), q[0], q[1], q[2], M.LISA, V(0, 0, 1))
				s.trian(V(0, 0.15, 0.06), q[0], q[1], q[2], M.LISA, V(0, 0, -1))
			for k in 4:
				M.t(s, V(sin(k * 1.6) * 0.09, -0.5 - k * 0.1), V(sin((k + 1) * 1.6) * 0.09, -0.6 - k * 0.1), 0.014, 0.014, BLAN, 5)
				M.bola(s, V(sin((k + 1) * 1.6) * 0.09, -0.6 - k * 0.1), V(0.06, 0.03, 0.03), ROJO if k % 2 == 0 else AMAR, 6)
		"paneles_nave":
			for ix in 3:
				for iy in 2:
					M.b(s, V(-0.42 + ix * 0.42, -0.2 + iy * 0.42), V(0.39, 0.39, 0.08), OSC if (ix + iy) % 2 == 0 else BLAN, 0, 0, 0, false, M.PANAL if (ix + iy) % 2 == 0 else M.METAL)
			M.t(s, V(0.0, 0.0, 0.05), V(0, 0, 0.1), 0.12, 0.1, Color(0.3, 0.8, 1.0, 0.75), 14, M.LISA)
		# ---------------------------------------------------- gasolina
		"deposito", "dep_blindado", "dep_auxiliar":
			var c := {"deposito": ROJO, "dep_blindado": Color(0.4, 0.46, 0.3), "dep_auxiliar": AZUL}[id] as Color
			M.redonda(s, V(0, 0), V(1.1, 0.56, 0.6), 0.14, c)
			for x in [-0.3, 0.3]:
				M.b(s, V(x, 0), V(0.07, 0.6, 0.64), OSC)
			M.t(s, V(0.36, 0.28) + V(-0.36, 0), V(0.0, 0.4), 0.1, 0.1, ALU, 14)
			if id == "dep_blindado":
				for x in [-0.46, -0.14, 0.14, 0.46]:
					for y in [-0.2, 0.2]:
						tuerca(s, V(x, y, 0.3), 0.045, 0.03, ALU)
			if id == "dep_auxiliar":
				M.b(s, V(0, -0.02, 0.31), V(0.3, 0.08, 0.03), BLAN)
				M.b(s, V(0, -0.02, 0.31), V(0.08, 0.3, 0.03), BLAN)
		"embudo":
			M.t(s, V(0, 0.0), V(0, 0.46), 0.1, 0.5, NARA, 26, M.LISA)
			M.t(s, V(0, 0.45), V(0, 0.5), 0.54, 0.54, NARA, 26, M.LISA, M.LISA)
			M.t(s, V(0, 0.5), V(0, 0.505), 0.46, 0.46, OSC, 26)
			M.t(s, V(0, -0.5), V(0, 0.0), 0.06, 0.1, NARA, 16, M.LISA)
			M.t(s, V(0, -0.74), V(0, -0.52), 0.05, 0.0, AMAR, 10, M.LISA)
			M.bola(s, V(0, -0.74), V(0.05, 0.05, 0.05), AMAR, 10)
		"panel_solar":
			M.co(s, V(0, 0.05), V(0.62, 0, 0), V(0, 0.02, 0.01), V(0, -0.2, 0.36), ALU)
			for ix in 4:
				for iy in 3:
					M.co(s, V(-0.45 + ix * 0.3, 0.05 + 0.03 - (iy - 1) * 0.13, 0.01 + (iy - 1) * 0.235), V(0.135, 0, 0), V(0, 0.006, 0.003), V(0, -0.055, 0.1), Color(0.12, 0.25, 0.75), M.VIDRIO)
			M.t(s, V(0, -0.4, -0.1), V(0, 0.05, -0.05), 0.04, 0.04, GRIS, 8)
			M.b(s, V(0, -0.42, -0.1), V(0.5, 0.05, 0.3), OSC)
		"aditivo":
			bote(s, V(0, -0.6), 0.25, 1.1, AZUL, ROJO, AMAR)
		"gasolina_avion":
			lata(s, Color(0.6, 0.75, 0.9), ROJO, 1)
		"aceite_freir":
			lata(s, AMAR, ROJO, 3)
		"corte_inyeccion":
			M.redonda(s, V(0, 0), V(0.9, 0.56, 0.2), 0.05, OSC)
			for k in 7:
				M.b(s, V(-0.36 + k * 0.12, -0.33), V(0.05, 0.16, 0.06), AMAR)
			M.t(s, V(-0.2, 0.04, 0.1), V(-0.2, 0.04, 0.14), 0.12, 0.12, ROJO, 16)
			M.b(s, V(0.2, 0.04, 0.11), V(0.3, 0.2, 0.02), Color(0.3, 1.0, 0.5, 0.75), 0, 0, 0, false, M.LISA)
		"dinamo":
			M.t(s, V(-0.3, 0), V(0.24, 0), 0.26, 0.26, VERDE, 20)
			for x in [-0.34, 0.22]:
				M.t(s, V(x, 0), V(x + 0.06, 0), 0.28, 0.28, ALU, 20)
			M.t(s, V(0.28, 0), V(0.4, 0), 0.05, 0.05, ALU, 10)
			engranaje(s, V(0.5, 0), 0.01, 3, 0.01, ALU, false)
			M.t(s, V(0.38, 0), V(0.48, 0), 0.18, 0.18, OSC, 16)
			M.co(s, V(-0.04, 0.44), V(0.05, 0.12), V(-0.06, 0.01), V(0, 0, 0.03), AMAR)
			M.co(s, V(-0.08, 0.3), V(0.05, 0.1), V(-0.06, 0.01), V(0, 0, 0.03), AMAR)
		# ---------------------------------------------------- carrocería
		"pegatinas":
			M.b(s, V(-0.2, 0.22), V(0.9, 0.34, 0.03), Color.WHITE, 0, 0, 0, false, M.pegatina(0))
			M.b(s, V(0.16, -0.14, 0.08), V(0.9, 0.34, 0.03), Color.WHITE, 0, 0, 0, false, M.pegatina(2))
			M.b(s, V(-0.34, -0.3, 0.14), V(0.42, 0.42, 0.03), Color.WHITE, 0, 0, 0, false, M.dorsal(1))
		"chapa_aluminio":
			for k in 3:
				M.co(s, V(-0.05 + k * 0.08, 0.06 - k * 0.1, k * 0.12), V(0.5, 0, 0), V(0, 0.36, -0.1), V(0, 0.005, 0.015), ALU, M.METAL)
		"retrovisores":
			for lado in [-1.0, 1.0]:
				M.redonda(s, V(lado * 0.36, 0.1), V(0.46, 0.32, 0.2), 0.09, ROJO)
				M.b(s, V(lado * 0.36, 0.1, 0.105), V(0.38, 0.24, 0.01), Color(0.7, 0.88, 1.0), 0, 0, 0, false, M.CROMO_C)
				M.t(s, V(lado * 0.36, -0.04), V(lado * 0.2, -0.36), 0.035, 0.035, OSC, 8)
		"lona":
			M.b(s, V(0, 0.18), V(1.1, 0.06, 0.8), Color(0.95, 0.85, 0.65), 0.1, 0.1, 0.1, false, M.LONA)
			for x in [-0.5, 0.5]:
				for z in [-0.34, 0.34]:
					M.t(s, V(x, -0.4, z), V(x * 0.9, 0.16, z * 0.9), 0.03, 0.03, OSC, 8)
		"guardabarros":
			for k in 9:
				var a := 0.1 + k * (PI - 0.2) / 9.0
				var b := 0.1 + (k + 1) * (PI - 0.2) / 9.0
				s.cuad(V(cos(a) * 0.58, sin(a) * 0.58 - 0.1, 0.24), V(cos(b) * 0.58, sin(b) * 0.58 - 0.1, 0.24), V(cos(b) * 0.58, sin(b) * 0.58 - 0.1, -0.2), V(cos(a) * 0.58, sin(a) * 0.58 - 0.1, -0.2), AMAR, M.LISA, V(cos(a), sin(a)))
				s.cuad(V(cos(a) * 0.58, sin(a) * 0.58 - 0.1, 0.24), V(cos(b) * 0.58, sin(b) * 0.58 - 0.1, 0.24), V(cos(b) * 0.48, sin(b) * 0.48 - 0.1, 0.24), V(cos(a) * 0.48, sin(a) * 0.48 - 0.1, 0.24), AMAR, M.LISA, V(0, 0, 1))
			M.rueda(s, V(0, -0.1, 0.0), V(0, 0, 1), 0.42, 0.24, 0, M.BANDA_MIXTA, 26)
		"pintura_reflectante":
			bote(s, V(0, -0.6), 0.25, 1.05, Color(0.75, 1.0, 0.2), ALU, OSC)
			for k in 3:
				M.t(s, V(0.3, 0.4), V(0.62, 0.62 - k * 0.2), 0.01, 0.05, Color(0.75, 1.0, 0.2, 0.75), 6, M.LISA)
		"calavera":
			M.bola(s, V(0, 0.12), V(0.42, 0.4, 0.4), BLAN, 18)
			M.b(s, V(0, -0.26, 0.1), V(0.42, 0.26, 0.36), BLAN)
			for x in [-0.16, 0.16]:
				M.bola(s, V(x, 0.08, 0.34), V(0.12, 0.13, 0.08), OSC, 12)
				M.bola(s, V(x, 0.08, 0.41), V(0.035, 0.035, 0.02), Color(1.0, 0.2, 0.1, 0.75), 8)
			M.t(s, V(0, -0.12, 0.38), V(0, -0.02, 0.4), 0.05, 0.01, OSC, 4)
			for k in 4:
				M.b(s, V(-0.13 + k * 0.087, -0.3, 0.285), V(0.012, 0.17, 0.01), OSC)
		"faros_serie":
			faro(s, V(-0.34, 0), 0.3, M.C_CROMO, Color(1, 0.98, 0.9))
			faro(s, V(0.34, 0), 0.3, M.C_CROMO, Color(1, 0.98, 0.9))
		"luces_largas":
			faro(s, V(0, 0), 0.46, OSC, Color(0.9, 0.96, 1.0))
			for k in 3:
				M.b(s, V(0.66, 0.2 - k * 0.2, 0.05), V(0.24, 0.06, 0.04), Color(0.5, 0.8, 1.0, 0.75))
		"antinieblas":
			faro(s, V(-0.34, 0), 0.3, OSC, Color(1.0, 0.8, 0.15))
			faro(s, V(0.34, 0), 0.3, OSC, Color(1.0, 0.8, 0.15))
		"barra_led":
			M.b(s, V(0, 0), V(1.4, 0.26, 0.2), OSC)
			for k in 8:
				M.b(s, V(-0.6 + k * 0.171, 0, 0.105), V(0.15, 0.18, 0.02), Color(1, 1, 1, 0.75), 0, 0, 0, false, M.LED)
			for x in [-0.6, 0.6]:
				M.b(s, V(x, -0.2), V(0.08, 0.16, 0.1), ALU)
		"faro_buscador":
			faro(s, V(0, 0.12), 0.38, AMAR, Color(1, 0.98, 0.9))
			M.t(s, V(0, -0.56, -0.1), V(0, -0.2, -0.1), 0.05, 0.05, ALU, 10)
			M.t(s, V(0, -0.62, -0.1), V(0, -0.54, -0.1), 0.26, 0.2, OSC, 18)
		"luces_feria":
			var cc := [ROJO, AMAR, VERDE, AZUL, ROSA, NARA]
			for k in 6:
				var a := k / 5.0
				var q := V(-0.6 + a * 1.2, 0.22 - sin(a * PI) * 0.34)
				var c: Color = cc[k]
				M.t(s, q, q + V(0, 0.12), 0.05, 0.05, OSC, 8)
				M.bola(s, q + V(0, -0.1), V(0.11, 0.14, 0.11), Color(c.r, c.g, c.b, 0.75), 12)
				if k < 5:
					var b := (k + 1) / 5.0
					M.t(s, q + V(0, 0.12), V(-0.6 + b * 1.2, 0.34 - sin(b * PI) * 0.34), 0.02, 0.02, OSC, 5)
		"iman":
			for k in 12:
				var a := k * PI / 12.0
				var b := (k + 1.05) * PI / 12.0
				M.co(s, (V(cos(a), sin(a)) + V(cos(b), sin(b))) * 0.2 + V(0, 0.02), (V(cos(b), sin(b)) - V(cos(a), sin(a))) * 0.29, V(cos((a + b) * 0.5), sin((a + b) * 0.5)) * 0.12, V(0, 0, 0.13), ROJO)
			for x in [-0.4, 0.4]:
				M.b(s, V(x, -0.14), V(0.24, 0.34, 0.26), ROJO)
				M.b(s, V(x, -0.4), V(0.24, 0.2, 0.26), ALU)
			M.t(s, V(-0.1, -0.52), V(0.16, -0.46), 0.05, 0.05, GRIS, 6)
		"caja_negra":
			M.redonda(s, V(0, 0), V(1.0, 0.5, 0.56), 0.08, NARA)
			for x in [-0.3, 0.3]:
				M.b(s, V(x, 0), V(0.08, 0.53, 0.59), BLAN)
			M.b(s, V(0, 0.32), V(0.36, 0.06, 0.08), OSC)
			for x in [-0.16, 0.16]:
				M.b(s, V(x, 0.27), V(0.05, 0.1, 0.08), OSC)
		# ---------------------------------------------------- locuras que no se ven en el coche
		"bocina_barco":
			M.t(s, V(-0.2, 0), V(0.3, 0), 0.08, 0.16, AMAR, 20, M.METAL)
			M.t(s, V(0.3, 0), V(0.56, 0), 0.16, 0.42, AMAR, 24, M.METAL, M.LISA)
			M.t(s, V(0.55, 0), V(0.565, 0), 0.36, 0.36, OSC, 24)
			M.t(s, V(-0.46, 0), V(-0.2, 0), 0.18, 0.18, ROJO, 18)
			M.b(s, V(-0.16, -0.28), V(0.5, 0.1, 0.3), OSC)
			M.b(s, V(-0.16, -0.16), V(0.1, 0.2, 0.12), GRIS)
		"cohete_botella":
			for k in 3:
				var o := V(-0.36 + k * 0.36, 0.05 * (k % 2))
				M.t(s, o + V(0, -0.1), o + V(0, 0.36), 0.11, 0.11, [ROJO, AZUL, VERDE][k], 14, M.LISA)
				M.t(s, o + V(0, 0.36), o + V(0, 0.6), 0.14, 0.0, AMAR, 14, M.LISA)
				M.t(s, o + V(0.08, -0.72), o + V(0.08, 0.1), 0.018, 0.018, Color(0.9, 0.7, 0.45), 5)
				M.t(s, o + V(0, -0.24), o + V(0, -0.1), 0.01, 0.06, Color(1.0, 0.7, 0.2, 0.75), 8, M.LISA)
		# ---------------------------------------------------- desguace
		"insonorizacion":
			for k in 3:
				M.redonda(s, V(0, -0.24 + k * 0.22), V(1.0, 0.19, 0.7), 0.08, [Color(0.95, 0.75, 0.35), Color(0.95, 0.85, 0.6), Color(0.95, 0.75, 0.35)][k])
		"salpicadero":
			M.redonda(s, V(0, 0), V(1.4, 0.42, 0.36), 0.1, OSC)
			for x in [-0.42, -0.12]:
				M.t(s, V(x, 0.02, 0.18), V(x, 0.02, 0.2), 0.13, 0.13, BLAN, 20)
				M.co(s, V(x + 0.02, 0.05, 0.21), V(0.04, 0.05), V(-0.01, 0.008), V(0, 0, 0.005), ROJO)
			M.b(s, V(0.36, 0.02, 0.19), V(0.42, 0.2, 0.02), Color(0.3, 0.8, 1.0, 0.75), 0, 0, 0, false, M.LISA)
		"cristales":
			M.co(s, V(0, 0), V(0.66, 0, 0), V(0, 0.34, -0.2), V(0, 0.01, 0.015), Color(1, 1, 1), M.PARABRISAS)
			for q in [[V(-0.64, -0.34, 0.2), V(0.64, -0.34, 0.2)], [V(-0.64, 0.34, -0.2), V(0.64, 0.34, -0.2)], [V(-0.64, -0.34, 0.2), V(-0.64, 0.34, -0.2)], [V(0.64, -0.34, 0.2), V(0.64, 0.34, -0.2)]]:
				M.t(s, q[0], q[1], 0.035, 0.035, OSC, 8)
		"puertas":
			M.b(s, V(0, -0.2), V(0.9, 0.6, 0.1), ROJO, 0, 0, 0, false, M.PUERTA)
			for q in [[V(-0.42, 0.1), V(-0.2, 0.52)], [V(-0.2, 0.52), V(0.4, 0.52)], [V(0.4, 0.52), V(0.42, 0.1)]]:
				M.t(s, q[0], q[1], 0.04, 0.04, ROJO, 8, M.LISA)
			M.b(s, V(0.04, 0.3), V(0.6, 0.38, 0.02), Color.WHITE, 0, 0, 0, false, M.VENTANA)
			M.b(s, V(0.28, 0.0, 0.07), V(0.18, 0.05, 0.04), M.C_CROMO)
		"capo":
			M.co(s, V(0, 0), V(0.62, 0, 0), V(0, 0.03, 0.01), V(0, -0.14, 0.4), ROJO, M.CAPO_NERVIOS)
		"paragolpes":
			M.redonda(s, V(0, 0), V(1.4, 0.28, 0.26), 0.09, M.C_CROMO)
			for x in [-0.44, 0.44]:
				M.b(s, V(x, 0, 0.14), V(0.1, 0.34, 0.06), OSC)
		"techo":
			M.b(s, V(0, 0), V(1.1, 0.07, 0.86), ROJO, 0.08, 0.08, 0.08, false, M.TECHO)
			for x in [-0.4, 0.4]:
				M.t(s, V(x, 0.07, -0.36), V(x, 0.07, 0.36), 0.03, 0.03, M.C_CROMO, 8)
		"chasis":
			for x in [-0.3, 0.3]:
				M.b(s, V(x, 0), V(0.12, 0.12, 1.5), GRIS)
			for z in [-0.6, -0.15, 0.3, 0.68]:
				M.b(s, V(0, 0, z), V(0.6, 0.1, 0.1), GRIS)
			for z in [-0.45, 0.5]:
				M.t(s, V(-0.6, -0.02, z), V(0.6, -0.02, z), 0.05, 0.05, OSC, 10)
				for x in [-0.6, 0.6]:
					M.t(s, V(x - 0.04, -0.02, z), V(x + 0.04, -0.02, z), 0.17, 0.17, ALU, 18)
		# ---------------------------------------------------- las que en el coche van partidas en dos: aquí, una y grande
		"alas", "alas_avion", "alas_propulsor":
			var c := {"alas": BLAN, "alas_avion": ALU, "alas_propulsor": Color(0.6, 0.75, 0.95)}[id] as Color
			M.co(s, V(-0.1, 0, 0), V(0.62, 0.1, 0.1), V(-0.004, 0.035, 0), V(0.02, 0, -0.24), c, M.METAL)
			M.co(s, V(0.55, 0.115, 0.105), V(0.05, 0.02, 0.0), V(-0.004, 0.04, 0), V(0.02, 0, -0.245), ROJO)
			M.co(s, V(0.62, 0.24, 0.08), V(0.012, 0.0, 0), V(0.03, 0.16, 0), V(0.0, 0, -0.18), ROJO)
			M.co(s, V(-0.04, 0.0, -0.2), V(0.4, 0.065, 0.065), V(-0.004, 0.02, 0), V(0.01, -0.03, -0.09), ROJO if id == "alas" else OSC)
			if id != "alas":
				M.t(s, V(-0.05, -0.17, 0.3), V(-0.05, -0.17, -0.2), 0.15, 0.13, BLAN if id == "alas_avion" else AMAR, 18, M.METAL, M.PANAL)
			if id == "alas_propulsor":
				M.t(s, V(0.32, -0.1, 0.34), V(0.32, -0.1, -0.16), 0.15, 0.13, AMAR, 18, M.METAL, M.PANAL)
				for q in [V(-0.05, -0.17), V(0.32, -0.1)]:
					M.t(s, q + V(0, 0, -0.62), q + V(0, 0, -0.2), 0.02, 0.12, Color(1.0, 0.6, 0.15, 0.75), 14, M.FUEGO)
		"blindado":
			for k in 2:
				M.co(s, V(-0.1 + k * 0.2, 0.08 - k * 0.12, k * 0.16), V(0.5, 0, 0), V(0, 0.38, -0.08), V(0, 0.01, 0.035), Color(0.5, 0.57, 0.36), M.METAL)
			for x in [-0.32, 0.52]:
				for y in [-0.3, 0.22]:
					tuerca(s, V(x, y, 0.23 - y * 0.2), 0.05, 0.04, ALU)
		"carenado":
			M.redonda(s, V(0, 0, 0), V(1.3, 0.3, 0.6), 0.13, AZUL, [], 0.2, 0.0)
			M.b(s, V(0, -0.17, 0.1), V(1.4, 0.04, 0.8), OSC, 0.08, 0, 0.05, false, M.CARBONO)
			for k in 3:
				M.t(s, V(-0.4 + k * 0.4, 0.2, 0.5), V(-0.4 + k * 0.4, 0.34, -0.3), 0.02, 0.02, BLAN, 6, M.LISA)
		"chimenea":
			for x in [-0.22, 0.22]:
				M.t(s, V(x, -0.7), V(x, 0.42), 0.12, 0.12, M.C_CROMO, 16)
				M.t(s, V(x, 0.42), V(x, 0.58), 0.13, 0.2, M.C_CROMO, 16)
				for k in 4:
					M.t(s, V(x, -0.4 + k * 0.18), V(x, -0.33 + k * 0.18), 0.16, 0.16, OSC, 14)
				M.bola(s, V(x + 0.02, 0.72), V(0.2, 0.15, 0.17), Color(0.35, 0.35, 0.38), 12)
		"colchon_casa":
			M.redonda(s, V(0, 0.0), V(1.1, 0.26, 0.8), 0.1, Color.WHITE, [M.RAYAS, M.RAYAS, M.RAYAS, M.RAYAS])
			M.redonda(s, V(-0.3, 0.2), V(0.4, 0.14, 0.62), 0.06, BLAN)
			M.redonda(s, V(0.16, 0.15), V(0.76, 0.06, 0.84), 0.03, ROJO)
		"cuernos":
			for lado in [-1.0, 1.0]:
				var pp := [V(0.12, 0), V(0.34, -0.02), V(0.54, 0.1), V(0.62, 0.34), V(0.58, 0.58)]
				for k in 4:
					M.t(s, V(pp[k].x * lado, pp[k].y), V(pp[k + 1].x * lado, pp[k + 1].y), 0.12 - k * 0.028, 0.092 - k * 0.028, Color(0.98, 0.92, 0.76) if k < 3 else OSC, 12, M.LISA)
			M.bola(s, V(0, 0), V(0.2, 0.17, 0.17), Color(0.5, 0.28, 0.16), 14)
		"monster":
			amortiguador(s, VERDE, OSC)
			M.rueda(s, V(0.62, -0.1, 0.0), V(0.3, 0, 1), 0.52, 0.42, 4, M.BANDA_TACOS, 26)
		"pack_electrico":
			for x in [-0.32, 0.32]:
				M.b(s, V(x, -0.1), V(0.56, 0.6, 0.5), Color(0.2, 0.22, 0.27))
				M.b(s, V(x, 0.0, 0.255), V(0.46, 0.18, 0.02), VERDE)
				M.t(s, V(x - 0.14, 0.2), V(x - 0.14, 0.32), 0.07, 0.07, ROJO, 12)
				M.t(s, V(x + 0.14, 0.2), V(x + 0.14, 0.32), 0.07, 0.07, ALU, 12)
			M.t(s, V(-0.18, 0.32), V(0.0, 0.5), 0.035, 0.035, NARA, 8)
			M.t(s, V(0.0, 0.5), V(0.18, 0.32), 0.035, 0.035, NARA, 8)
			M.co(s, V(0.05, -0.18, 0.28), V(0.05, 0.12), V(-0.06, 0.01), V(0, 0, 0.02), AMAR)
			M.co(s, V(0.0, -0.32, 0.28), V(0.05, 0.12), V(-0.06, 0.01), V(0, 0, 0.02), AMAR)
		"nitro_lejia":
			bote(s, V(0, -0.6), 0.3, 1.1, AMAR, AZUL, BLAN)
			M.t(s, V(0.26, 0.14), V(0.4, -0.1), 0.05, 0.05, AMAR, 10, M.LISA)
			M.t(s, V(0.4, -0.1), V(0.27, -0.3), 0.05, 0.05, AMAR, 10, M.LISA)
			M.t(s, V(0, 0.5), V(-0.5, 0.6), 0.025, 0.025, AZUL, 8)
			M.t(s, V(-0.5, 0.6), V(-0.56, -0.5), 0.025, 0.025, AZUL, 8)
		"pinchos":
			M.t(s, V(-0.5, 0), V(-0.36, 0), 0.4, 0.4, OSC, 22)
			M.t(s, V(-0.36, 0), V(-0.2, 0), 0.24, 0.2, AMAR, 16)
			M.t(s, V(-0.2, 0), V(0.66, 0), 0.12, 0.0, M.C_CROMO, 12)
			for k in 5:
				var a := k * TAU / 5.0 + 0.3
				M.t(s, V(-0.36, cos(a) * 0.3, sin(a) * 0.3), V(0.24, cos(a) * 0.42, sin(a) * 0.42), 0.07, 0.0, M.C_CROMO, 8)
		"tabla_planchar":
			M.redonda(s, V(0.0, 0.2), V(1.3, 0.07, 0.4), 0.03, Color(0.35, 0.7, 0.95))
			for q in [[V(-0.4, 0.16), V(0.36, -0.56)], [V(0.36, 0.16), V(-0.4, -0.56)]]:
				M.t(s, q[0], q[1], 0.03, 0.03, ALU, 8)
			for x in [-0.4, 0.36]:
				M.t(s, V(x, -0.56, -0.2), V(x, -0.56, 0.2), 0.03, 0.03, ALU, 8)
			P.plancha(s, V(0.2, 0.3))
		"pack_vapor":
			M.t(s, V(-0.5, 0), V(0.36, 0), 0.32, 0.32, COBRE, 22, M.METAL)
			for x in [-0.4, -0.05, 0.3]:
				M.t(s, V(x, 0), V(x + 0.05, 0), 0.335, 0.335, AMAR, 22)
			M.t(s, V(0.36, 0), V(0.46, 0), 0.32, 0.26, OSC, 22)
			M.t(s, V(0.2, 0.28), V(0.2, 0.62), 0.09, 0.13, OSC, 14)
			M.t(s, V(-0.22, 0.28), V(-0.22, 0.44), 0.11, 0.05, AMAR, 14)
			M.t(s, V(-0.1, 0.02, 0.32), V(-0.1, 0.02, 0.36), 0.12, 0.12, BLAN, 16)
			for q in [V(0.24, 0.74), V(0.36, 0.86), V(0.14, 0.9)]:
				M.bola(s, q, V(0.13, 0.12, 0.12), Color(0.95, 0.96, 1.0), 10)
			M.b(s, V(-0.06, -0.36), V(0.9, 0.08, 0.5), OSC)
		# ---------------------------------------------------- armas
		"alfombra_pinchos":
			M.t(s, V(-0.5, -0.05, -0.2), V(0.5, -0.05, -0.2), 0.2, 0.2, OSC, 18)
			M.b(s, V(0, -0.22, 0.2), V(1.0, 0.05, 0.8), OSC)
			for ix in 5:
				for iz in 4:
					M.t(s, V(-0.4 + ix * 0.2, -0.2, 0.0 + iz * 0.17), V(-0.4 + ix * 0.2, 0.0, 0.0 + iz * 0.17), 0.045, 0.0, ALU, 6)
		"cortina_humo":
			M.t(s, V(0, -0.6), V(0, 0.0), 0.2, 0.2, VERDE, 18)
			M.t(s, V(0, -0.4), V(0, -0.26), 0.205, 0.205, AMAR, 18)
			for q in [V(-0.24, 0.24), V(0.2, 0.2), V(0.0, 0.42), V(0.36, 0.5), V(-0.34, 0.54), V(0.02, 0.66)]:
				M.bola(s, q, V(0.26, 0.24, 0.24), Color(0.85, 0.86, 0.88), 12)
		"minas":
			M.t(s, V(0, -0.16), V(0, 0.06), 0.56, 0.5, Color(0.4, 0.46, 0.26), 26)
			M.t(s, V(0, 0.06), V(0, 0.18), 0.3, 0.26, Color(0.5, 0.56, 0.3), 22)
			M.t(s, V(0, 0.18), V(0, 0.26), 0.1, 0.1, Color(1.0, 0.15, 0.1, 0.75), 12)
			for k in 6:
				var a := k * TAU / 6.0
				M.t(s, V(cos(a) * 0.42, 0.04, sin(a) * 0.42), V(cos(a) * 0.42, 0.12, sin(a) * 0.42), 0.04, 0.04, ALU, 8)
		"bombas":
			M.bola(s, V(0, -0.06), V(0.46, 0.46, 0.46), Color(0.2, 0.21, 0.25), 20)
			M.t(s, V(0.16, 0.3), V(0.24, 0.48), 0.14, 0.14, GRIS, 14)
			M.t(s, V(0.24, 0.46), V(0.36, 0.64), 0.03, 0.03, BLAN, 6)
			M.bola(s, V(0.4, 0.7), V(0.1, 0.1, 0.1), Color(1.0, 0.7, 0.15, 0.75), 8)
		"aceite":
			M.t(s, V(-0.1, -0.44), V(-0.1, 0.3), 0.32, 0.32, OSC, 22)
			for y in [-0.42, -0.08, 0.28]:
				M.t(s, V(-0.1, y - 0.02), V(-0.1, y + 0.02), 0.34, 0.34, AMAR, 22)
			M.bola(s, V(0.42, -0.46, 0.2), V(0.4, 0.03, 0.3), Color(0.1, 0.1, 0.12), 16)
			M.t(s, V(0.2, -0.1, 0.18), V(0.36, -0.42, 0.22), 0.05, 0.07, Color(0.1, 0.1, 0.12), 8)
		"clavos", "perfora", "escopeta", "arpon", "cohetes":
			var c := Vector3(0, -0.2, 0)
			M.t(s, c, c + V(0, 0.14), 0.34, 0.28, OSC, 20)
			M.b(s, c + V(-0.1, 0.3), V(0.5, 0.3, 0.42), Color(0.46, 0.52, 0.3))
			M.co(s, c + V(0.18, 0.4), V(0.015, 0, 0), V(-0.05, 0.24, 0), V(0, 0, 0.34), Color(0.56, 0.62, 0.36), M.DIAMANTE)
			var bocas: Array = {"clavos": [0.0], "perfora": [-0.1, 0.1], "escopeta": [-0.06, 0.06], "arpon": [0.0], "cohetes": [-0.17, 0.17]}[id]
			for z in bocas:
				var rc := 0.13 if id == "cohetes" else (0.075 if id == "escopeta" else 0.055)
				var lb := 0.62 if id == "cohetes" else 0.86
				M.t(s, c + V(0.1, 0.38, z), c + V(lb, 0.38, z), rc, rc, OSC if id != "escopeta" else GRIS, 14)
				M.t(s, c + V(lb, 0.38, z), c + V(lb + 0.005, 0.38, z), rc * 0.7, rc * 0.7, Color(0.02, 0.02, 0.02), 12)
				if id == "arpon":
					M.t(s, c + V(0.8, 0.38, z), c + V(1.1, 0.38, z), 0.025, 0.025, M.C_CROMO, 8)
					M.t(s, c + V(1.06, 0.38, z), c + V(1.3, 0.38, z), 0.11, 0.0, M.C_CROMO, 8)
				if id == "cohetes":
					M.t(s, c + V(0.6, 0.38, z), c + V(0.84, 0.38, z), 0.09, 0.0, ROJO, 12)
				if id == "clavos":
					M.t(s, c + V(0.86, 0.38, z), c + V(1.08, 0.38, z), 0.03, 0.0, M.C_CROMO, 8)
			if id == "perfora":
				M.t(s, c + V(-0.1, 0.45, 0.24), c + V(-0.1, 0.45, 0.4), 0.14, 0.14, AMAR, 14)
			if id == "clavos":
				M.b(s, c + V(-0.1, 0.56), V(0.3, 0.2, 0.26), ROJO)
		"vacas", "gallinas", "tartas", "guante", "yunque", "encoge", "agujero", "disco", "rayo":
			Locas.en_coche(s, id, Vector3.ZERO)
		"pizza_luna", "batido_luna", "loncha_luna":
			load("res://scripts/Comida.gd").pegado(s, id)
		"piel":
			load("res://scripts/Comida.gd").piel(s)
		"rebobinar":
			# un despertador con una flecha enorme que da la vuelta hacia atrás
			M.t(s, V(0, 0, -0.12), V(0, 0, 0.1), 0.42, 0.42, ROJO, 28)
			M.t(s, V(0, 0, 0.1), V(0, 0, 0.12), 0.36, 0.36, BLAN, 28, M.LISA, M.LISA)
			for k in 12:
				var a := k * TAU / 12.0
				M.t(s, V(cos(a) * 0.29, sin(a) * 0.29, 0.12), V(cos(a) * 0.33, sin(a) * 0.33, 0.13), 0.018, 0.018, OSC, 5)
			M.t(s, V(0, 0, 0.13), V(-0.2, 0.12, 0.13), 0.028, 0.018, OSC, 6)
			M.t(s, V(0, 0, 0.13), V(0.02, 0.26, 0.13), 0.022, 0.014, OSC, 6)
			M.bola(s, V(0, 0, 0.13), V(0.04, 0.04, 0.03), AMAR, 8)
			for x in [-0.24, 0.24]:
				M.bola(s, V(x, 0.42, 0), V(0.14, 0.1, 0.12), AMAR, 12)
				M.t(s, V(x * 0.8, -0.34, 0), V(x * 1.3, -0.52, 0), 0.03, 0.04, ALU, 8)
			for k in 20:
				var a := -0.5 - k * 0.2
				var a2 := -0.5 - (k + 1.1) * 0.2
				M.t(s, V(cos(-a) * 0.68, sin(-a) * 0.68), V(cos(-a2) * 0.68, sin(-a2) * 0.68), 0.075, 0.075, Color(0.25, 0.75, 1.0, 0.75), 8, M.LISA)
			var fa := 0.5 + 20.0 * 0.2
			var pf := V(cos(fa) * 0.68, sin(fa) * 0.68)
			M.t(s, pf, pf + V(-sin(fa), cos(fa)) * 0.34, 0.2, 0.0, Color(0.25, 0.75, 1.0, 0.75), 14)
		"latigo":
			# vara con la tralla haciendo una ese y el chasquido
			M.t(s, V(-0.62, -0.62), V(0.12, 0.3), 0.055, 0.03, Color(0.5, 0.28, 0.12), 10, M.MADERA)
			M.t(s, V(-0.66, -0.67), V(-0.46, -0.42), 0.085, 0.075, Color(0.16, 0.1, 0.07), 12, M.CUERO)
			for q in [0.0, 0.5, 1.0]:
				var g := V(-0.66, -0.67).lerp(V(-0.46, -0.42), q)
				M.t(s, g, g + V(0.02, 0.025), 0.092, 0.092, Color(0.87, 0.66, 0.24), 12)
			var pl: Array = []
			for k in 25:
				var u := k / 24.0
				pl.append(V(0.12 + 0.62 * u - 0.30 * sin(u * PI), 0.3 + 0.36 * sin(u * PI * 1.35) - 0.62 * u * u))
			for k in 24:
				M.t(s, pl[k], pl[k + 1], lerpf(0.032, 0.012, k / 24.0), lerpf(0.032, 0.012, (k + 1) / 24.0), Color(0.3, 0.16, 0.08), 7)
			for k in 9:
				var a := k * TAU / 9.0
				var r0 := 0.09 if k % 2 == 0 else 0.07
				M.t(s, pl[24] + V(cos(a), sin(a)) * 0.05, pl[24] + V(cos(a), sin(a)) * (0.27 if k % 2 == 0 else 0.17), r0 * 0.45, 0.0, Color(1.0, 0.85, 0.2, 0.75), 6, M.LISA)
		"bombardas":
			# una bombarda redonda sobre sus maderos y tres bolas de piedra
			var bro := Color(0.80, 0.54, 0.24)
			var d := Vector3(0.80, 0.30, 0.52).normalized()
			var o := V(-0.42, -0.02, -0.2)
			M.t(s, o - d * 0.1, o + d * 0.62, 0.30, 0.25, bro * 0.8, 18, M.METAL)
			M.bola(s, o - d * 0.12, Vector3(0.29, 0.29, 0.29), bro * 0.8, 12, M.METAL)
			for k in 3:
				M.t(s, o + d * (0.12 + k * 0.17), o + d * (0.18 + k * 0.17), 0.32, 0.32, bro, 18, M.METAL)
			M.t(s, o + d * 0.62, o + d * 0.72, 0.27, 0.38, bro, 20, M.METAL)
			M.t(s, o + d * 0.72, o + d * 0.90, 0.38, 0.38, bro, 20, M.METAL)
			M.t(s, o + d * 0.90, o + d * 0.905, 0.27, 0.27, Color(0.05, 0.05, 0.05), 18, M.CARTON, M.CARTON)
			for z in [-0.42, 0.10]:
				M.b(s, V(-0.2, -0.42, z), Vector3(1.0, 0.18, 0.18), Color(1, 0.97, 0.92), 0, 0, 0, false, M.MADERA)
			for q in [[0.30, -0.36, 0.52], [0.66, -0.36, 0.40], [0.48, -0.10, 0.46]]:
				M.bola(s, V(q[0], q[1], q[2]), Vector3(0.17, 0.17, 0.17), Color(0.62, 0.60, 0.57), 12, M.PLASTICO)
		"levadura":
			# un bollo hinchado con su flecha hacia arriba
			M.bola(s, V(-0.12, -0.28, 0), Vector3(0.62, 0.4, 0.5), Color(0.93, 0.64, 0.3), 18, M.ESMALTE)
			for k in 3:
				M.co(s, V(-0.42 + k * 0.28, 0.06 - 0.05 * absf(k - 1.0), 0.12), Vector3(0.05, 0.02, 0.0), Vector3(0, 0.02, 0.02), Vector3(0.08, 0, 0.2), Color(1.0, 0.9, 0.7), M.LISA)
			M.b(s, V(0.52, 0.18, 0.2), Vector3(0.2, 0.6, 0.12), Color(0.25, 0.85, 0.35), 0, 0, 0.02)
			for f in [1.0, -1.0]:
				s.trian(V(0.24, 0.46, 0.2 + 0.07 * f), V(0.8, 0.46, 0.2 + 0.07 * f), V(0.52, 0.86, 0.2 + 0.07 * f), Color(0.3, 0.95, 0.4), M.LISA, Vector3(0, 0, f))
		"sabana":
			var sb := M.new()
			load("res://scripts/Poderes.gd").sabana(sb)
			s.suma(sb, Transform3D(Basis(Vector3.UP, 0.5).scaled(Vector3(0.75, 1.25, 0.75)), V(0, -0.7)))
		"cambiazo":
			for l in [1.0, -1.0]:
				var col := Color(0.25, 0.65, 1.0) if l > 0.0 else Color(1.0, 0.45, 0.2)
				var ant := V(cos(0.35) * 0.6 * l, sin(0.35) * 0.6 * l)
				for k in 12:
					var a := 0.35 + (k + 1) * 2.0 / 12.0
					var p := V(cos(a) * 0.6 * l, sin(a) * 0.6 * l)
					M.t(s, ant, p, 0.12, 0.12, col, 10, M.ESMALTE)
					ant = p
				var dd := V(-sin(2.35) * l, cos(2.35) * l)
				M.t(s, ant, ant + dd * 0.42, 0.28, 0.0, col, 12, M.ESMALTE)
		"martillo":
			var mz := M.new()
			load("res://scripts/Poderes.gd").mazo(mz)
			s.suma(mz, Transform3D(Basis(Vector3(0, 0, 1), -0.6).scaled(Vector3(0.24, 0.24, 0.24)), V(-0.5, -0.75)))
		"meteorito":
			var mt := M.new()
			load("res://scripts/Poderes.gd").meteoro(mt)
			s.suma(mt, Transform3D(Basis().scaled(Vector3(0.24, 0.24, 0.24)), V(-0.35, -0.4)))
			for q in [[0.34, 0.36, 1.05, Color(1.0, 0.4, 0.05, 0.75)], [0.24, 0.28, 0.85, Color(1.0, 0.75, 0.15, 0.75)], [0.14, 0.2, 0.62, Color(1.0, 0.97, 0.7, 0.75)]]:
				M.t(s, V(-0.3, -0.35, 0.02 * float(q[0])), V(-0.3, -0.35) + V(1, 1).normalized() * float(q[2]) * 1.35, q[1], 0.0, q[3], 12, M.LISA)
		"frio":
			M.redonda(s, V(0, 0), Vector3(1.05, 1.05, 1.05), 0.14, Color(0.6, 0.86, 1.0))
			for k in 6:
				var a := k * PI / 3.0
				M.t(s, V(0, 0, 0.56), V(cos(a) * 0.4, sin(a) * 0.4, 0.56), 0.035, 0.03, Color(1, 1, 1), 6, M.LISA)
				for l in [-1.0, 1.0]:
					M.t(s, V(cos(a) * 0.24, sin(a) * 0.24, 0.56), V(cos(a) * 0.24 + cos(a + l * 0.8) * 0.13, sin(a) * 0.24 + sin(a + l * 0.8) * 0.13, 0.56), 0.025, 0.02, Color(1, 1, 1), 6, M.LISA)
		"andanada":
			# cañón de barco en su cureña, con el fogonazo
			var bro2 := Color(0.80, 0.54, 0.24)
			var d2 := Vector3(0.80, 0.22, 0.52).normalized()
			var o2 := V(-0.5, 0.1, -0.3)
			for q in [[0.0, 0.45, 0.22, 0.2], [0.45, 0.95, 0.185, 0.14], [0.95, 1.05, 0.15, 0.21], [1.05, 1.1, 0.21, 0.19]]:
				M.t(s, o2 + d2 * float(q[0]), o2 + d2 * float(q[1]), q[2], q[3], bro2, 18, M.CROMO_C)
			M.bola(s, o2 - d2 * 0.1, Vector3(0.12, 0.12, 0.12), bro2, 10, M.CROMO_C)
			for q in [0.42, 0.72]:
				M.t(s, o2 + d2 * float(q), o2 + d2 * (float(q) + 0.06), 0.23, 0.23, bro2.lightened(0.15), 18, M.CROMO_C)
			M.bola(s, o2 + d2 * 1.28, Vector3(0.24, 0.24, 0.24), Color(1.0, 0.72, 0.2, 0.75), 9, M.LISA)
			M.bola(s, o2 + d2 * 1.45 + V(0.04, 0.1), Vector3(0.16, 0.16, 0.16), Color(1.0, 0.93, 0.6, 0.75), 9, M.LISA)
			for z in [-0.42, 0.0]:
				M.b(s, V(-0.25, -0.22, z - 0.1), Vector3(0.95, 0.28, 0.13), Color(0.85, 0.6, 0.42), 0, 0, 0, false, M.MADERA)
			for q in [[-0.55, -0.5], [0.1, -0.5], [-0.55, 0.05], [0.1, 0.05]]:
				M.t(s, V(q[0], -0.42, q[1] - 0.06), V(q[0], -0.42, q[1] + 0.06), 0.15, 0.15, Color(0.5, 0.32, 0.2), 12, M.MADERA, M.MADERA)
		"pilum":
			for q in [[-0.16, 0.1, 0.0], [0.0, 0.0, 0.1], [0.16, -0.1, 0.2]]:
				var o := V(q[0], q[1], q[2])
				var d := V(0.72, 0.69).normalized()
				M.t(s, o - d * 0.78, o + d * 0.18, 0.04, 0.04, Color(0.62, 0.4, 0.2), 9, M.MADERA)
				M.b(s, o + d * 0.2, Vector3(0.13, 0.13, 0.13), Color(0.4, 0.24, 0.12))
				M.t(s, o + d * 0.2, o + d * 0.62, 0.025, 0.02, ALU, 8, M.METAL)
				M.t(s, o + d * 0.6, o + d * 0.86, 0.065, 0.0, Color(0.86, 0.88, 0.92), 8, M.METAL)
		"enganche_seis":
			# seis remolquitos en fila, cada uno de un color, y el gancho delante
			var cols := [Color(0.88, 0.16, 0.12), Color(1.0, 0.72, 0.12), Color(0.2, 0.62, 0.3), Color(0.2, 0.48, 0.9), Color(0.94, 0.94, 0.96), Color(0.62, 0.28, 0.8)]
			for k in 6:
				var u := k / 5.0
				var o := V(0.62 - k * 0.27, -0.34 + 0.72 * u * u, -0.1 + 0.1 * u)
				M.redonda(s, o + V(0, 0.1, 0), Vector3(0.21, 0.24, 0.36), 0.04, cols[k])
				M.b(s, o + V(0, -0.04, 0), Vector3(0.23, 0.05, 0.3), OSC)
				for x in [-0.06, 0.06]:
					M.t(s, o + V(x, -0.09, 0.12), o + V(x, -0.09, 0.2), 0.055, 0.055, OSC, 12, M.PLASTICO, M.METAL)
				if k < 5:
					var o2 := V(0.62 - (k + 1) * 0.27, -0.34 + 0.72 * (k + 1) * (k + 1) / 25.0, -0.1 + 0.1 * (k + 1) / 5.0)
					M.t(s, o + V(-0.09, -0.03, 0), o2 + V(0.09, -0.03, 0), 0.025, 0.025, ALU, 7, M.METAL)
			M.t(s, V(0.72, -0.37, -0.1), V(0.9, -0.37, -0.1), 0.035, 0.03, ALU, 8, M.METAL)
			M.bola(s, V(0.93, -0.36, -0.1), V(0.07, 0.07, 0.07), Color(0.9, 0.91, 0.94), 12, M.METAL)
		"enganche_doble":
			# plancha amarilla con franjas, plato y dos bolas en fila
			M.b(s, V(-0.5, 0, 0), Vector3(0.16, 0.62, 1.1), AMAR)
			for k in 4:
				M.co(s, V(-0.415, 0, -0.42 + k * 0.28), Vector3(0.004, 0, 0), Vector3(0, 0.3, 0.09), Vector3(0, 0, 0.05), OSC)
			M.b(s, V(0.02, -0.12, 0), Vector3(1.0, 0.16, 0.3), Color(0.34, 0.36, 0.4))
			for x in [-0.12, 0.42]:
				M.t(s, V(x, -0.04, 0), V(x, 0.02, 0), 0.19, 0.19, ALU, 18, M.METAL)
				M.t(s, V(x, 0.0, 0), V(x, 0.18, 0), 0.055, 0.05, M.C_CROMO, 12)
				M.bola(s, V(x, 0.27, 0), V(0.13, 0.13, 0.13), Color(0.9, 0.91, 0.94), 16, M.METAL)
			for z in [-0.4, 0.4]:
				M.t(s, V(-0.42, -0.1, z), V(0.0, -0.3, z * 0.7), 0.035, 0.035, ALU, 7, M.METAL)
				M.t(s, V(0.0, -0.3, z * 0.7), V(0.46, -0.16, z * 0.3), 0.035, 0.035, ALU, 7, M.METAL)
				M.b(s, V(-0.41, 0.22, z), Vector3(0.03, 0.12, 0.2), M.C_ROJO)
		"cuerda":
			# la llave de dar cuerda
			for l in [-1.0, 1.0]:
				for k in 18:
					var a := k * TAU / 18.0
					var b := (k + 1) * TAU / 18.0
					M.t(s, V(l * 0.29 + cos(a) * 0.22, 0.24 + sin(a) * 0.19, 0), V(l * 0.29 + cos(b) * 0.22, 0.24 + sin(b) * 0.19, 0), 0.075, 0.075, Color(1.0, 0.78, 0.12), 9, M.PLASTICO)
			M.t(s, V(0, 0.36, 0), V(0, -0.52, 0), 0.10, 0.10, Color(1.0, 0.78, 0.12), 14, M.PLASTICO, M.PLASTICO)
			M.t(s, V(0, -0.30, 0), V(0, -0.40, 0), 0.17, 0.17, Color(0.9, 0.62, 0.1), 14, M.PLASTICO, M.PLASTICO)
		"cerdos":
			var F = load("res://scripts/Figuras.gd")
			for q in [["cerdo_cuerpo", Vector3(0, -0.45, -0.1)], ["cerdo_cabeza", Vector3(0, 0.17, 0.32)]]:
				F.mete(s, q[0], Transform3D(Basis(Vector3.UP, 0.7), Basis(Vector3.UP, 0.7) * (q[1] as Vector3)), M.ESMALTE)
			for l in [-1.0, 1.0]:
				M.bola(s, Basis(Vector3.UP, 0.7) * Vector3(l * 0.086, 0.228, 0.515), V(0.024, 0.024, 0.024), Color(0.03, 0.02, 0.02), 8, M.ESMALTE)
		"noria":
			var N = load("res://scripts/Feria.gd")
			var w := M.new()
			N._rueda(w)
			for k in N.CESTAS:
				var ce := M.new()
				N._cesta(ce)
				var a: float = TAU * k / N.CESTAS
				for i in ce.c.size():
					if ce.c[i] == Color.WHITE:
						ce.c[i] = N.COLS[k % 5]
				w.suma(ce, Transform3D(Basis(), Vector3(0, sin(a), cos(a)) * float(N.RN)))
			s.suma(w, Transform3D(Basis(Vector3.UP, 1.0).scaled(Vector3.ONE * 0.19), Vector3(0, 0.05, 0)))
		"trago":
			# la jarra de cerveza
			M.t(s, V(0, -0.5), V(0, -0.42), 0.36, 0.38, Color(0.75, 0.85, 0.9), 20, M.LISA)
			M.t(s, V(0, -0.42), V(0, 0.34), 0.34, 0.34, Color(1.0, 0.7, 0.12), 20, M.LISA)
			for k in 10:
				var a := k * TAU / 10.0
				M.t(s, V(cos(a) * 0.345, -0.44, sin(a) * 0.345), V(cos(a) * 0.345, 0.36, sin(a) * 0.345), 0.05, 0.05, Color(1.0, 0.86, 0.5), 6, M.LISA)
			for k in 9:
				var a := k * TAU / 9.0
				M.bola(s, V(cos(a) * 0.25, 0.42, sin(a) * 0.25), V(0.16, 0.13, 0.16), BLAN, 10, M.LISA)
			M.bola(s, V(0, 0.5), V(0.26, 0.16, 0.26), BLAN, 12, M.LISA)
			M.bola(s, V(-0.1, 0.28, 0.35), V(0.08, 0.15, 0.06), BLAN, 8, M.LISA)
			for k in 9:
				var a := -PI * 0.5 + k * PI / 9.0
				var a2 := -PI * 0.5 + (k + 1.1) * PI / 9.0
				M.t(s, V(0.36 + cos(a) * 0.24, -0.04 + sin(a) * 0.28), V(0.36 + cos(a2) * 0.24, -0.04 + sin(a2) * 0.28), 0.06, 0.06, Color(0.75, 0.85, 0.9), 8, M.LISA)
		"canon_75", "canon_torre", "canon_155":
			var gordo: float = {"canon_75": 0.055, "canon_torre": 0.075, "canon_155": 0.11}[id]
			var vc: Color = {"canon_75": Color(0.5, 0.46, 0.32), "canon_torre": Color(0.36, 0.42, 0.24), "canon_155": Color(0.34, 0.38, 0.28)}[id]
			var dc := V(1.0, 0.3).normalized()
			M.redonda(s, V(-0.3, -0.12), V(0.5, 0.42, 0.62), 0.08, vc)
			M.t(s, V(-0.1, -0.05), V(-0.1, -0.05) + dc * 0.95, gordo * 1.25, gordo, vc, 14)
			M.t(s, V(-0.1, -0.05) + dc * 0.9, V(-0.1, -0.05) + dc * 1.12, gordo * 1.7, gordo * 1.7, vc.darkened(0.25), 14)
			M.t(s, V(-0.1, -0.05) + dc * 1.12, V(-0.1, -0.05) + dc * 1.125, gordo, gordo, Color(0.02, 0.02, 0.02), 12)
			# el proyectil al lado
			M.t(s, V(-0.05, -0.62, 0.35), V(0.4, -0.62, 0.35), gordo * 1.3, gordo * 1.3, Color(0.85, 0.65, 0.25), 14, M.METAL)
			M.t(s, V(0.4, -0.62, 0.35), V(0.75, -0.62, 0.35), gordo * 1.25, 0.0, Color(0.5, 0.52, 0.5), 14, M.METAL)
		"te":
			M.bola(s, V(0, -0.1), V(0.44, 0.36, 0.44), BLAN, 20, M.LISA)
			M.t(s, V(0, -0.46), V(0, -0.38), 0.3, 0.26, AZUL, 20)
			M.t(s, V(0, 0.2), V(0, 0.27), 0.24, 0.2, AZUL, 18)
			M.bola(s, V(0, 0.34), V(0.08, 0.08, 0.08), AMAR, 10)
			M.t(s, V(0.34, -0.14), V(0.62, 0.02), 0.1, 0.07, BLAN, 12, M.LISA)
			M.t(s, V(0.62, 0.02), V(0.76, 0.24), 0.07, 0.055, BLAN, 12, M.LISA)
			for k in 8:
				var a := PI * 0.5 + k * PI / 8.0
				var a2 := PI * 0.5 + (k + 1.1) * PI / 8.0
				M.t(s, V(-0.38 + cos(a) * 0.26, -0.06 + sin(a) * 0.24), V(-0.38 + cos(a2) * 0.26, -0.06 + sin(a2) * 0.24), 0.05, 0.05, AZUL, 8)
			for q in [V(0.86, 0.36), V(0.98, 0.5), V(1.06, 0.68)]:
				M.bola(s, q, V(0.1, 0.1, 0.1), Color(0.88, 0.92, 0.95), 10)
		"coles":
			for q in [V(-0.36, -0.2, 0.1), V(0.36, -0.2, 0.1), V(0, 0.32, 0)]:
				Locas.col(s, q, 0.36)
		_:
			return false
	return true
