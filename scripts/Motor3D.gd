extends RefCounted
## Motores en 3D (con las formas de Malla.gd): se ven en su caballete en el taller y salen en los iconos.
## Miden más o menos 1 m de largo y se apoyan en y = 0.

const M := preload("res://scripts/Malla.gd")
const Fig := preload("res://scripts/Figuras.gd")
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


## Prisma de n caras por secciones [y, radio] (la cafetera tiene ocho)
static func facetas(s: RefCounted, c: Vector3, sec: Array, n: int, col: Color, k: Rect2) -> void:
	for j in sec.size() - 1:
		for i in n:
			var a := TAU * (i + 0.5) / n
			var b := TAU * (i + 1.5) / n
			var da := Vector3(cos(a), 0, sin(a))
			var db := Vector3(cos(b), 0, sin(b))
			var y0 := Vector3(0, float(sec[j][0]), 0)
			var y1 := Vector3(0, float(sec[j + 1][0]), 0)
			var fuera := (da + db).normalized() + Vector3(0, (float(sec[j][1]) - float(sec[j + 1][1])) / maxf(0.02, absf(float(sec[j + 1][0]) - float(sec[j][0]))), 0)
			s.cuad(c + y0 + da * float(sec[j][1]), c + y0 + db * float(sec[j][1]), c + y1 + db * float(sec[j + 1][1]), c + y1 + da * float(sec[j + 1][1]), col, k, fuera)


## Aro grueso: centro, eje, radio y grosor
static func aro(s: RefCounted, c: Vector3, eje: Vector3, r: float, g: float, col: Color, n := 18, k := Rect2(), lados := 8) -> void:
	var x := (Vector3.UP if absf(eje.y) < 0.9 else Vector3.RIGHT).cross(eje).normalized()
	var y := eje.cross(x)
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1.04) / n
		M.t(s, c + (x * cos(a) + y * sin(a)) * r, c + (x * cos(b) + y * sin(b)) * r, g, g, col, lados, k, k)


## Cafetera italiana gigante con el núcleo verde a la vista
static func cafetera(s: RefCounted) -> void:
	var verde := Color(0.35, 1.0, 0.3, 0.75)
	var c := Vector3(0, 0.06, 0)
	# cuna de hierro con aletas de refrigeración
	M.b(s, Vector3(0, 0.05, 0), Vector3(0.86, 0.1, 0.6), OSC)
	for z in [-0.29, 0.29]:
		for k in 7:
			M.b(s, Vector3(-0.36 + k * 0.12, 0.2, z), Vector3(0.03, 0.26, 0.1), ALU)
	facetas(s, c, [[0.03, 0.3], [0.1, 0.33], [0.34, 0.24], [0.4, 0.22]], 8, ALU, M.METAL)
	# ventana del reactor: barras verdes tras un aro
	M.t(s, Vector3(0, 0.45, 0), Vector3(0, 0.53, 0), 0.19, 0.19, verde, 16, M.LISA)
	for i in 8:
		var a := TAU * i / 8.0
		M.t(s, Vector3(cos(a) * 0.205, 0.44, sin(a) * 0.205), Vector3(cos(a) * 0.205, 0.54, sin(a) * 0.205), 0.018, 0.018, OSC, 6)
	aro(s, Vector3(0, 0.455, 0), Vector3.UP, 0.21, 0.022, AMAR, 16)
	aro(s, Vector3(0, 0.535, 0), Vector3.UP, 0.21, 0.022, AMAR, 16)
	facetas(s, c, [[0.48, 0.2], [0.55, 0.21], [0.86, 0.29], [0.88, 0.29]], 8, ALU, M.METAL)
	facetas(s, c, [[0.88, 0.3], [0.9, 0.3], [0.97, 0.12], [0.975, 0.0]], 8, Color(0.86, 0.88, 0.9), M.METAL)
	M.t(s, c + Vector3(0, 0.97, 0), c + Vector3(0, 1.03, 0), 0.03, 0.045, OSC, 10)
	M.bola(s, c + Vector3(0, 1.05, 0), Vector3(0.055, 0.04, 0.055), OSC, 10)
	# pico, asa y válvula de seguridad
	s.cuad(c + Vector3(0.24, 0.62, -0.05), c + Vector3(0.24, 0.62, 0.05), c + Vector3(0.44, 0.88, 0.0), c + Vector3(0.26, 0.88, -0.12), ALU, M.METAL, Vector3(0.6, -0.3, -0.7))
	s.cuad(c + Vector3(0.24, 0.62, -0.05), c + Vector3(0.24, 0.62, 0.05), c + Vector3(0.26, 0.88, 0.12), c + Vector3(0.44, 0.88, 0.0), ALU, M.METAL, Vector3(0.6, -0.3, 0.7))
	M.b(s, c + Vector3(-0.4, 0.82, 0), Vector3(0.24, 0.06, 0.09), OSC)
	M.co(s, c + Vector3(-0.5, 0.64, 0), Vector3(0.035, 0.0, 0), Vector3(-0.03, 0.2, 0), Vector3(0, 0, 0.045), OSC)
	M.t(s, c + Vector3(0.18, 0.22, 0.22), c + Vector3(0.24, 0.24, 0.29), 0.035, 0.03, Color(0.87, 0.66, 0.24), 8, M.CROMO_C)
	# trébol de radiactividad en su placa
	var p := c + Vector3(0, 0.7, 0.262)
	var f := Vector3(0, -0.22, 0.97)
	var vy := Vector3(0, 0.97, 0.22)
	M.t(s, p - f * 0.02, p + f * 0.012, 0.115, 0.115, AMAR, 18, M.LISA, M.LISA)
	for k in 3:
		var a := PI * 0.5 + k * TAU / 3.0
		for j in 3:
			var a0 := a - 0.5 + j * 0.333
			var a1 := a0 + 0.334
			var q0 := Vector3.RIGHT * cos(a0) + vy * sin(a0)
			var q1 := Vector3.RIGHT * cos(a1) + vy * sin(a1)
			s.cuad(p + f * 0.016 + q0 * 0.03, p + f * 0.016 + q1 * 0.03, p + f * 0.016 + q1 * 0.095, p + f * 0.016 + q0 * 0.095, OSC, M.LISA, f)
	M.t(s, p, p + f * 0.02, 0.02, 0.02, OSC, 8, M.LISA, M.LISA)
	for l in [-1.0, 1.0]:
		M.t(s, Vector3(l * 0.24, 0.24, -0.18), Vector3(l * 0.46, 0.3, -0.24), 0.04, 0.04, COBRE, 8)
		M.t(s, Vector3(l * 0.46, 0.3, -0.24), Vector3(l * 0.5, 0.78, -0.24), 0.04, 0.05, COBRE, 8)


## Volcán en erupción dentro de una jaula remachada
static func volcan(s: RefCounted) -> void:
	var roca := Color(0.23, 0.17, 0.15)
	var lava := Color(1.0, 0.45, 0.06, 0.75)
	var n := 16
	var r := func(i: int, j: int) -> float:
		return [0.44, 0.36, 0.27, 0.19, 0.145][j] * (1.0 + 0.13 * sin(i * 2.4 + j * 1.7) + 0.09 * sin(i * 5.1 + j * 3.3))
	var ys := [0.1, 0.27, 0.46, 0.64, 0.76]
	for j in 4:
		for i in n:
			var p: Array = []
			for q in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var ii: int = int(q[0]) % n
				var a := TAU * ii / n
				p.append(Vector3(cos(a) * r.call(ii, q[1]), ys[q[1]] + 0.02 * sin(ii * 3.0), sin(a) * r.call(ii, q[1])))
			# cuatro coladas de lava ladera abajo
			var cae: bool = i % 4 == 1 and j >= (i / 4) % 3
			s.cuad(p[0], p[1], p[2], p[3], lava if cae else roca * (0.85 + 0.35 * ((i * 7 + j * 5) % 5) / 5.0), M.LISA if cae else M.OXIDO, Vector3(cos(TAU * (i + 0.5) / n), 0.5, sin(TAU * (i + 0.5) / n)))
	M.t(s, Vector3(0, 0.6, 0), Vector3(0, 0.745, 0), 0.13, 0.135, Color(1.0, 0.8, 0.2, 0.75), 14, M.LISA, M.FUEGO)
	for k in 7:
		var a := k * 2.4
		var h := 0.86 + 0.05 * (k % 4)
		M.bola(s, Vector3(cos(a) * 0.05 * (k % 3), h, sin(a) * 0.05 * (k % 3)), Vector3(1, 1.3, 1) * (0.055 - 0.005 * k), lava if k % 2 == 0 else Color(1.0, 0.75, 0.2, 0.75), 7, M.LISA)
	# jaula: base, montantes y aros
	M.b(s, Vector3(0, 0.05, 0), Vector3(1.06, 0.1, 0.9), OSC)
	for x in [-0.48, 0.48]:
		for z in [-0.4, 0.4]:
			M.t(s, Vector3(x, 0.1, z), Vector3(x, 0.8, z), 0.032, 0.032, GRIS, 8, M.METAL)
			M.bola(s, Vector3(x, 0.8, z), Vector3(0.05, 0.05, 0.05), AMAR, 8)
	for y in [0.42, 0.78]:
		for z in [-0.4, 0.4]:
			M.b(s, Vector3(0, y, z), Vector3(0.96, 0.05, 0.03), GRIS, 0, 0, 0, false, M.METAL)
		for x in [-0.48, 0.48]:
			M.b(s, Vector3(x, y, 0), Vector3(0.03, 0.05, 0.8), GRIS, 0, 0, 0, false, M.METAL)
	for l in [-1.0, 1.0]:
		M.t(s, Vector3(l * 0.36, 0.2, 0.2), Vector3(l * 0.66, 0.24, 0.24), 0.07, 0.07, COBRE, 10)
		aro(s, Vector3(l * 0.62, 0.236, 0.236), Vector3(1, 0.1, 0.1).normalized(), 0.08, 0.016, ALU, 10)


## Corazón que late, con venas de fuego, costillas de hierro y cadenas
static func corazon(s: RefCounted) -> void:
	var c := Vector3(0, 0.5, 0)
	Fig.mete(s, "corazon", Transform3D(Basis(), c), M.CARTON)
	# abrazaderas en las tres arterias
	for q in [[Vector3(-0.42, 0.385, 0), Vector3(0.95, 0.3, 0)], [Vector3(0.38, 0.433, 0.052), Vector3(1, -0.05, 0)], [Vector3(0.046, 0.546, -0.27), Vector3(0, -0.2, 1)]]:
		aro(s, c + q[0], (q[1] as Vector3).normalized(), 0.077, 0.015, ALU, 12)
	# espinas de dragón y costillas de hierro que lo sujetan
	for k in 5:
		M.t(s, c + Vector3(-0.2 + k * 0.1, 0.27 - 0.02 * absf(k - 2), -0.1), c + Vector3(-0.22 + k * 0.11, 0.4 - 0.02 * absf(k - 2), -0.16), 0.03, 0.003, Color(0.85, 0.8, 0.65), 6)
	M.b(s, Vector3(0, 0.05, 0), Vector3(0.94, 0.1, 0.5), OSC)
	for x in [-0.36, 0.36]:
		for l in [-1.0, 1.0]:
			M.t(s, Vector3(x, 0.1, l * 0.2), Vector3(x * 1.12, 0.45, l * 0.33), 0.028, 0.026, GRIS, 8, M.METAL)
			M.t(s, Vector3(x * 1.12, 0.45, l * 0.33), Vector3(x * 0.9, 0.78, l * 0.2), 0.026, 0.02, GRIS, 8, M.METAL)
	for l in [-1.0, 1.0]:
		for k in 5:
			var u := (k + 0.5) / 5.0
			M.b(s, Vector3(lerpf(-0.36, 0.36, u), 0.44 - 0.05 * sin(u * PI), l * 0.3), Vector3(0.1, 0.03 if k % 2 == 0 else 0.055, 0.055 if k % 2 == 0 else 0.03), ALU)


## Tokamak de garaje: anillo de imanes de cobre alrededor de un sol en miniatura
static func sol(s: RefCounted) -> void:
	var c := Vector3(0, 0.56, 0)
	M.bola(s, c, Vector3(0.19, 0.19, 0.19), Color(1.0, 0.86, 0.35, 0.75), 18, M.LISA)
	for k in 6:
		var a := k * TAU / 6.0 + 0.3
		var d := Vector3(cos(a), sin(a) * 0.8, 0.5 * sin(a * 2.0)).normalized()
		M.t(s, c + d * 0.17, c + d * 0.27, 0.05, 0.004, Color(1.0, 0.5, 0.1, 0.75), 6, M.LISA)
	aro(s, c, Vector3(0, 0, 1), 0.38, 0.1, Color(0.75, 0.77, 0.82), 20, M.METAL, 10)
	# el plasma asoma por una rendija del anillo
	aro(s, c, Vector3(0, 0, 1), 0.292, 0.02, Color(0.55, 0.85, 1.0, 0.75), 20, M.LISA, 6)
	for k in 12:
		var a := TAU * (k + 0.5) / 12.0
		var p := c + Vector3(cos(a), sin(a), 0) * 0.38
		var t := Vector3(-sin(a), cos(a), 0)
		M.t(s, p - t * 0.035, p + t * 0.035, 0.128, 0.128, COBRE, 12, M.ACANALADO, M.METAL)
	for k in 4:
		var a := PI * 0.25 + k * PI * 0.5
		var p := c + Vector3(cos(a), sin(a), 0) * 0.52
		M.b(s, p, Vector3(0.12, 0.12, 0.3), OSC)
		M.b(s, p + Vector3(0, 0, 0.16), Vector3(0.05, 0.05, 0.02), Color(0.3, 0.9, 1.0, 0.75))
	M.b(s, Vector3(0, 0.05, 0), Vector3(1.0, 0.1, 0.5), OSC)
	M.b(s, Vector3(0, 0.105, 0.2), Vector3(0.9, 0.02, 0.08), AMAR)
	for x in [-0.34, 0.34]:
		M.co(s, Vector3(x, 0.22, 0), Vector3(0.05, 0, 0), Vector3(-x * 0.2, 0.14, 0), Vector3(0, 0, 0.12), GRIS, M.METAL)
		for z in [-0.06, 0.06]:
			M.t(s, Vector3(x * 1.3, 0.12, z * 2.0), Vector3(x * 1.42, 0.5, z), 0.025, 0.025, Color(1.0, 0.45, 0.05), 6)
			M.t(s, Vector3(x * 1.42, 0.5, z), Vector3(x * 1.2, 0.74, z), 0.025, 0.025, Color(1.0, 0.45, 0.05), 6)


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
		"cafetera_nuclear":
			cafetera(s)
		"volcan_bolsillo":
			volcan(s)
		"corazon_dragon":
			corazon(s)
		"sol_enlatado":
			sol(s)
		_:
			en_linea(s, 4, ROJO)
