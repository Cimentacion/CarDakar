extends RefCounted
## Motores en 3D (con las formas de Malla.gd): se ven en su caballete en el taller y salen en los iconos.
## Miden más o menos 1 m de largo y se apoyan en y = 0.

const M := preload("res://scripts/Malla.gd")
const GRIS := Color(0.5, 0.52, 0.56)
const OSC := Color(0.16, 0.17, 0.19)
const ALU := Color(0.8, 0.82, 0.85)
const ROJO := Color(0.86, 0.15, 0.1)
const AZUL := Color(0.15, 0.42, 0.85)
const AMAR := Color(0.98, 0.76, 0.12)
const COBRE := Color(0.85, 0.5, 0.25)
const VERDE := Color(0.22, 0.6, 0.32)


static func polea(s: RefCounted, x: float, y: float, r: float) -> void:
	M.t(s, Vector3(x, y, 0), Vector3(x + 0.05, y, 0), r, r, OSC, 16)
	M.t(s, Vector3(x + 0.05, y, 0), Vector3(x + 0.065, y, 0), r * 0.7, r * 0.7, ALU, 14)


static func en_linea(s: RefCounted, n: int, tapa: Color, turbo := false) -> void:
	var l := 0.16 + n * 0.17
	var h := l * 0.5
	M.b(s, Vector3(0, 0.1, 0), Vector3(l * 0.9, 0.2, 0.26), OSC)
	M.b(s, Vector3(0, 0.36, 0), Vector3(l, 0.34, 0.36), GRIS)
	M.b(s, Vector3(0, 0.6, 0), Vector3(l, 0.14, 0.38), ALU)
	M.b(s, Vector3(0, 0.72, 0), Vector3(l * 0.94, 0.13, 0.26), tapa)
	for k in n:
		var x := -h + 0.165 + k * 0.17
		M.t(s, Vector3(x, 0.78, 0), Vector3(x, 0.83, 0), 0.035, 0.03, OSC, 8)
		M.t(s, Vector3(x, 0.6, 0.18), Vector3(x + 0.01, 0.52, 0.32), 0.05, 0.05, COBRE, 8)
		M.t(s, Vector3(x + 0.01, 0.52, 0.32), Vector3(0.0, 0.26, 0.34), 0.048, 0.055, COBRE, 8)
		M.t(s, Vector3(x, 0.62, -0.18), Vector3(x, 0.72, -0.34), 0.05, 0.06, ALU, 8)
	M.t(s, Vector3(0, 0.28, 0.34), Vector3(-h, 0.1, 0.36), 0.065, 0.065, COBRE, 10)
	polea(s, h, 0.2, 0.13)
	polea(s, h, 0.52, 0.08)
	M.b(s, Vector3(h + 0.03, 0.36, 0.09), Vector3(0.03, 0.36, 0.02), OSC)
	M.b(s, Vector3(h + 0.03, 0.36, -0.09), Vector3(0.03, 0.36, 0.02), OSC)
	M.t(s, Vector3(-h - 0.12, 0.3, 0), Vector3(-h, 0.3, 0), 0.16, 0.22, GRIS, 14)
	if turbo:
		caracol(s, Vector3(h * 0.35, 0.3, 0.5), 0.17, ALU)


static func en_v(s: RefCounted, n: int, tapa: Color, trompetas := true, compresor := false) -> void:
	var m := int(ceil(n / 2.0))
	var l := 0.2 + m * 0.17
	var h := l * 0.5
	M.b(s, Vector3(0, 0.1, 0), Vector3(l * 0.9, 0.2, 0.3), OSC)
	M.b(s, Vector3(0, 0.3, 0), Vector3(l, 0.26, 0.42), GRIS)
	for lado in [-1.0, 1.0]:
		var ax := Vector3(0, 0.77, 0.64 * lado).normalized()
		var per := Vector3(0, -0.64 * lado, 0.77).normalized()
		var c := Vector3(0, 0.36, 0.1 * lado)
		M.co(s, c + ax * 0.16, Vector3(h, 0, 0), ax * 0.13, per * 0.15, GRIS)
		M.co(s, c + ax * 0.33, Vector3(h, 0, 0), ax * 0.05, per * 0.16, ALU)
		M.co(s, c + ax * 0.42, Vector3(h * 0.94, 0, 0), ax * 0.05, per * 0.11, tapa)
		for k in m:
			var x := -h + 0.18 + k * 0.17
			M.t(s, c + ax * 0.3 + per * 0.14 * lado + Vector3(x, 0, 0), Vector3(x, 0.3, 0.5 * lado), 0.042, 0.045, COBRE, 8)
		M.t(s, Vector3(h * 0.9, 0.28, 0.5 * lado), Vector3(-h, 0.2, 0.5 * lado), 0.06, 0.06, COBRE, 10)
	M.b(s, Vector3(0, 0.66, 0), Vector3(l * 0.86, 0.16, 0.24), ALU)
	if compresor:
		M.b(s, Vector3(0, 0.84, 0), Vector3(l * 0.8, 0.24, 0.3), ALU, 0, 0, 0, false, M.LAMAS)
		M.b(s, Vector3(-0.05, 1.04, 0), Vector3(l * 0.5, 0.16, 0.26), ROJO)
	elif trompetas:
		for k in m:
			var x := -h + 0.18 + k * 0.17
			M.t(s, Vector3(x, 0.72, 0), Vector3(x, 0.86, 0), 0.05, 0.05, ALU, 10)
			M.t(s, Vector3(x, 0.86, 0), Vector3(x, 0.93, 0), 0.05, 0.08, ALU, 10, Rect2(), M.PANAL)
	polea(s, h, 0.2, 0.15)
	polea(s, h, 0.52, 0.09)
	M.t(s, Vector3(-h - 0.12, 0.3, 0), Vector3(-h, 0.3, 0), 0.17, 0.24, GRIS, 14)


## Caracol de turbo mirando a +Z
static func caracol(s: RefCounted, c: Vector3, r: float, col: Color) -> void:
	for k in 18:
		var a := k * TAU / 20.0
		var b := (k + 1) * TAU / 20.0
		var ra := r * (0.24 + 0.016 * k)
		M.t(s, c + Vector3(cos(a), sin(a), 0) * r * 0.74, c + Vector3(cos(b), sin(b), 0) * r * 0.74, ra, ra + r * 0.016, col, 10, M.METAL)
	M.t(s, c + Vector3(r * 0.7, -r * 0.2, 0), c + Vector3(r * 0.75, -r * 1.35, 0), r * 0.52, r * 0.44, col, 12, M.METAL)
	M.t(s, c + Vector3(r * 0.75, -r * 1.3, 0), c + Vector3(r * 0.76, -r * 1.46, 0), r * 0.56, r * 0.56, OSC, 12)
	M.t(s, c + Vector3(0, 0, -r * 0.1), c + Vector3(0, 0, r * 0.42), r * 0.62, r * 0.62, col, 18, M.METAL)
	M.t(s, c + Vector3(0, 0, r * 0.42), c + Vector3(0, 0, r * 0.62), r * 0.6, r * 0.68, ALU, 18, Rect2(), M.LISA)
	M.t(s, c + Vector3(0, 0, r * 0.6), c + Vector3(0, 0, r * 0.63), r * 0.58, r * 0.58, OSC, 18)
	for k in 8:
		var a := k * TAU / 8.0
		M.co(s, c + Vector3(cos(a), sin(a), 0) * r * 0.3 + Vector3(0, 0, r * 0.66), Vector3(cos(a), sin(a), 0) * r * 0.25, Vector3(-sin(a), cos(a), 0.5).normalized() * r * 0.09, Vector3(0, 0, r * 0.02), ALU, M.METAL)
	M.bola(s, c + Vector3(0, 0, r * 0.68), Vector3(1, 1, 1) * r * 0.14, AMAR, 8)
	M.t(s, c + Vector3(0, 0, -r * 0.75), c + Vector3(0, 0, -r * 0.1), r * 0.5, r * 0.5, Color(0.5, 0.36, 0.28), 14, M.OXIDO)


static func mono(s: RefCounted, tapa: Color, cesped := false) -> void:
	M.b(s, Vector3(0, 0.2, 0), Vector3(0.5, 0.36, 0.4), GRIS)
	M.t(s, Vector3(-0.32, 0.22, 0), Vector3(0.32, 0.22, 0), 0.2, 0.2, GRIS, 16)
	for k in 7:
		M.b(s, Vector3(0, 0.43 + k * 0.062, 0), Vector3(0.42, 0.03, 0.4), ALU)
	M.t(s, Vector3(0, 0.38, 0), Vector3(0, 0.86, 0), 0.13, 0.13, GRIS, 12)
	M.b(s, Vector3(0, 0.9, 0), Vector3(0.36, 0.1, 0.34), tapa)
	M.t(s, Vector3(0, 0.94, 0), Vector3(0, 1.04, 0), 0.03, 0.03, Color(0.95, 0.95, 0.92), 8)
	M.t(s, Vector3(0.05, 0.7, 0.18), Vector3(0.15, 0.5, 0.4), 0.06, 0.06, COBRE, 10)
	M.t(s, Vector3(0.15, 0.5, 0.4), Vector3(-0.35, 0.3, 0.42), 0.06, 0.08, COBRE, 10)
	if cesped:
		M.t(s, Vector3(0, 0.98, 0), Vector3(0, 1.12, 0), 0.34, 0.3, tapa, 20)
		for k in 8:
			var a := k * TAU / 8.0
			M.co(s, Vector3(cos(a) * 0.2, 1.125, sin(a) * 0.2), Vector3(cos(a), 0, sin(a)) * 0.08, Vector3(0, 0.006, 0), Vector3(-sin(a), 0, cos(a)) * 0.02, OSC)
		M.b(s, Vector3(0.4, 1.02, 0.12), Vector3(0.05, 0.05, 0.16), OSC)
	else:
		M.t(s, Vector3(-0.32, 0.22, 0), Vector3(-0.36, 0.22, 0), 0.15, 0.15, ALU, 14)


static func turbina(s: RefCounted, col: Color) -> void:
	var e := Vector3(1, 0, 0)
	var c := Vector3(0, 0.42, 0)
	M.t(s, c - e * 0.55, c + e * 0.1, 0.27, 0.3, ALU, 20, M.ACANALADO)
	M.t(s, c + e * 0.1, c + e * 0.5, 0.36, 0.38, col, 22, M.METAL)
	M.t(s, c + e * 0.5, c + e * 0.56, 0.39, 0.34, ALU, 22, Rect2(), M.LISA)
	M.t(s, c + e * 0.52, c + e * 0.565, 0.32, 0.32, OSC, 22)
	for k in 14:
		var a := k * TAU / 14.0
		M.co(s, c + e * 0.575 + Vector3(0, cos(a), sin(a)) * 0.2, Vector3(0.012, 0, 0), Vector3(0, cos(a), sin(a)) * 0.12, Vector3(0.4, -sin(a), cos(a)).normalized() * 0.035, ALU, M.METAL)
	M.t(s, c + e * 0.55, c + e * 0.72, 0.1, 0.01, AMAR, 12)
	M.t(s, c - e * 0.85, c - e * 0.55, 0.17, 0.26, Color(0.4, 0.34, 0.32), 18, M.METAL, M.FUEGO)
	for k in 5:
		var a := k * TAU / 5.0 + 0.3
		M.t(s, c - e * 0.45 + Vector3(0, cos(a), sin(a)) * 0.3, c + e * 0.1 + Vector3(0, cos(a), sin(a)) * 0.34, 0.025, 0.025, COBRE, 6)


static func dibuja(s: RefCounted, id: String) -> void:
	match id:
		"mono50":
			mono(s, ROJO)
		"micro74":
			mono(s, AMAR)
			caracol(s, Vector3(0.1, 0.55, 0.42), 0.16, ALU)
		"cortacesped":
			mono(s, VERDE, true)
		"bici125":
			en_linea(s, 2, AZUL)
		"tres600":
			en_linea(s, 3, VERDE)
		"cuatro16":
			en_linea(s, 4, ROJO)
		"diesel25":
			en_linea(s, 4, OSC, true)
		"seis30":
			en_linea(s, 6, AZUL)
		"bloque7":
			en_linea(s, 5, AMAR)
			for k in 7:
				M.t(s, Vector3(-0.42 + k * 0.14, 0.4, 0.19), Vector3(-0.42 + k * 0.14, 0.4, 0.23), 0.045, 0.045, AMAR, 6)
		"v8":
			en_v(s, 8, ROJO, false, true)
		"v10":
			en_v(s, 10, AMAR)
		"v12lancha":
			en_v(s, 12, AZUL)
		"tanque":
			en_v(s, 12, Color(0.4, 0.46, 0.26), false)
			M.b(s, Vector3(0, 0.78, 0), Vector3(0.9, 0.1, 0.3), Color(0.4, 0.46, 0.26), 0, 0, 0, false, M.LAMAS)
		"w16":
			en_v(s, 16, Color(0.12, 0.13, 0.16), false)
			for x in [-0.4, 0.4]:
				for z in [-1.0, 1.0]:
					caracol(s, Vector3(x, 0.82, z * 0.25), 0.15, ALU)
		"v24":
			en_v(s, 24, Color(0.92, 0.7, 0.2))
		"rotativo":
			for k in 3:
				var x := -0.28 + k * 0.28
				M.redonda(s, Vector3(x, 0.42, 0), Vector3(0.22, 0.66, 0.56), 0.24, ALU if k != 1 else GRIS, [M.METAL, M.METAL, M.METAL, M.METAL])
			M.t(s, Vector3(0.4, 0.42, 0), Vector3(0.46, 0.42, 0), 0.24, 0.24, OSC, 18)
			for k in 3:
				var a := k * TAU / 3.0 + 0.4
				var b := (k + 1) * TAU / 3.0 + 0.4
				M.t(s, Vector3(0.47, 0.42 + sin(a) * 0.2, cos(a) * 0.2), Vector3(0.47, 0.42 + sin(b) * 0.2, cos(b) * 0.2), 0.04, 0.04, AMAR, 6)
			M.b(s, Vector3(-0.1, 0.84, 0), Vector3(0.6, 0.14, 0.3), ROJO)
			M.t(s, Vector3(-0.1, 0.42, 0.28), Vector3(-0.3, 0.2, 0.46), 0.07, 0.08, COBRE, 10)
		"radial":
			for k in 9:
				var a := k * TAU / 9.0 + PI * 0.5
				var d := Vector3(cos(a), sin(a), 0)
				var c := Vector3(0, 0.62, 0)
				M.t(s, c + d * 0.2, c + d * 0.52, 0.075, 0.075, GRIS, 10)
				for j in 4:
					M.t(s, c + d * (0.27 + j * 0.06), c + d * (0.295 + j * 0.06), 0.11, 0.11, ALU, 10)
				M.t(s, c + d * 0.52, c + d * 0.6, 0.1, 0.07, OSC, 10)
				M.t(s, c + d * 0.2 + Vector3(0, 0, 0.12), c + d * 0.55 + Vector3(0, 0, 0.09), 0.014, 0.014, M.C_CROMO, 5)
			M.t(s, Vector3(0, 0.62, -0.18), Vector3(0, 0.62, 0.16), 0.24, 0.22, GRIS, 18)
			M.t(s, Vector3(0, 0.62, 0.16), Vector3(0, 0.62, 0.3), 0.15, 0.06, AMAR, 14)
		"turbina_salar":
			turbina(s, Color(0.25, 0.5, 0.85))
		"cohete_hibrido":
			var c := Vector3(0, 0.4, 0)
			M.t(s, c + Vector3(-0.2, 0, 0), c + Vector3(0.5, 0, 0), 0.27, 0.27, Color(0.93, 0.93, 0.9), 20, M.METAL)
			M.bola(s, c + Vector3(0.5, 0, 0), Vector3(0.24, 0.27, 0.27), ROJO, 14)
			for x in [-0.12, 0.42]:
				M.t(s, c + Vector3(x, 0, 0), c + Vector3(x + 0.05, 0, 0), 0.285, 0.285, ROJO, 20)
			M.t(s, c + Vector3(-0.34, 0, 0), c + Vector3(-0.2, 0, 0), 0.1, 0.2, OSC, 16)
			M.t(s, c + Vector3(-0.72, 0, 0), c + Vector3(-0.34, 0, 0), 0.3, 0.1, Color(0.6, 0.42, 0.3), 20, M.METAL, M.FUEGO)
			for a in [0.6, 2.2, 3.9]:
				M.t(s, c + Vector3(-0.2, cos(a) * 0.29, sin(a) * 0.29), c + Vector3(-0.42, cos(a) * 0.13, sin(a) * 0.13), 0.025, 0.025, COBRE, 6)
		"motor_tren_bala":
			var c := Vector3(0, 0.42, 0)
			M.t(s, c + Vector3(-0.42, 0, 0), c + Vector3(0.42, 0, 0), 0.33, 0.33, Color(0.18, 0.42, 0.72), 22, M.ACANALADO)
			for x in [-0.45, 0.4]:
				M.t(s, c + Vector3(x, 0, 0), c + Vector3(x + 0.06, 0, 0), 0.36, 0.36, ALU, 22)
			M.t(s, c + Vector3(0.46, 0, 0), c + Vector3(0.68, 0, 0), 0.08, 0.08, M.C_CROMO, 14)
			M.b(s, Vector3(0, 0.8, 0), Vector3(0.42, 0.16, 0.3), ALU)
			for z in [-0.08, 0.0, 0.08]:
				M.t(s, Vector3(-0.2, 0.84, z), Vector3(-0.62, 0.72, z * 2.0), 0.03, 0.03, Color(1.0, 0.45, 0.05), 8)
			M.b(s, Vector3(0, 0.06, 0), Vector3(0.7, 0.12, 0.5), OSC)
		_:
			en_linea(s, 4, ROJO)
