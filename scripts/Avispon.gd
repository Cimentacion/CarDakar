extends RefCounted
## Moto Avispón 3000: diseño propio. Cabeza de avispa con dos ojos facetados, dos turbinas, abdomen a rayas y aguijón.

const M := preload("res://scripts/Malla.gd")
const NEGRO := Color(0.07, 0.07, 0.08)
const ACERO := Color(0.62, 0.63, 0.66)
const AMBAR := Color(1.0, 0.72, 0.2, 0.75)


## Cuerpo de revolución aplastado: secciones [z, y, medio ancho, medio alto]
static func huso(s: RefCounted, sec: Array, col: Color, k: Rect2, lados := 14) -> void:
	if s.simple:
		lados = 7
	var pp := PackedVector3Array()
	var tt := PackedVector2Array()
	for j in sec.size():
		for i in lados + 1:
			var a := TAU * i / lados - PI * 0.5
			pp.push_back(Vector3(cos(a) * float(sec[j][2]), float(sec[j][1]) + sin(a) * float(sec[j][3]), float(sec[j][0])))
			tt.push_back(M.uv(k, absf(fposmod(float(i) / lados * 2.0, 2.0) - 1.0), float(j) / (sec.size() - 1)))
	var am := TAU * float((lados + 1) / 2) / lados - PI * 0.5
	s.piel(pp, tt, lados + 1, sec.size(), col, Vector3(cos(am), sin(am), 0))


static func monta(s: RefCounted, info: Dictionary) -> void:
	var r := 0.46
	var zd := 1.28
	var zt := -1.12
	# bastidor: dos tubos de la dirección al eje trasero y otros dos por abajo
	for l in [-1.0, 1.0]:
		M.t(s, Vector3(l * 0.1, 0.9, 0.86), Vector3(l * 0.2, 0.62, -0.42), 0.04, 0.04, ACERO, 8, M.METAL)
		M.t(s, Vector3(l * 0.1, 0.84, 0.88), Vector3(l * 0.17, 0.3, 0.42), 0.034, 0.034, ACERO, 8, M.METAL)
		M.t(s, Vector3(l * 0.17, 0.3, 0.42), Vector3(l * 0.19, 0.3, -0.4), 0.034, 0.034, ACERO, 8, M.METAL)
		# brazo trasero, macizo, y su tirante
		M.b(s, Vector3(l * 0.255, 0.44, -0.76), Vector3(0.07, 0.14, 0.86), NEGRO)
		M.t(s, Vector3(l * 0.255, 0.52, -1.0), Vector3(l * 0.2, 0.78, -0.42), 0.026, 0.026, M.C_CROMO, 6, M.CROMO_C)
		M.t(s, Vector3(l * 0.23, r, zt), Vector3(l * 0.31, r, zt), 0.085, 0.085, M.C_CROMO, 10, M.CROMO_C)
		# horquilla de paralelogramo: dos hojas por lado
		M.t(s, Vector3(l * 0.15, 1.0, 0.92), Vector3(l * 0.21, r, zd), 0.036, 0.03, NEGRO, 8)
		M.t(s, Vector3(l * 0.12, 0.86, 1.0), Vector3(l * 0.21, r + 0.12, zd + 0.04), 0.024, 0.024, M.C_CROMO, 6, M.CROMO_C)
		M.t(s, Vector3(l * 0.18, r, zd), Vector3(l * 0.26, r, zd), 0.07, 0.07, M.C_CROMO, 10, M.CROMO_C)
	# tórax: depósito abombado, pintado, con la quilla oscura debajo
	huso(s, [[0.66, 0.9, 0.05, 0.05], [0.56, 0.92, 0.17, 0.13], [0.32, 0.93, 0.25, 0.19], [0.04, 0.88, 0.24, 0.17], [-0.2, 0.82, 0.17, 0.11], [-0.3, 0.8, 0.08, 0.05]], M.PINTA, M.PANEL)
	M.b(s, Vector3(0, 0.52, 0.02), Vector3(0.3, 0.42, 0.62), Color.WHITE, 0.04, 0.04, 0.02, false, M.MOTOR)
	M.b(s, Vector3(0, 0.27, 0.0), Vector3(0.34, 0.08, 0.86), NEGRO, 0.12, 0.06, 0.03)
	# cabeza: morro afilado con dos ojos redondos y visor
	huso(s, [[1.52, 0.74, 0.02, 0.02], [1.42, 0.78, 0.11, 0.08], [1.22, 0.86, 0.19, 0.14], [0.98, 0.95, 0.21, 0.16], [0.8, 0.98, 0.15, 0.12], [0.74, 0.98, 0.05, 0.05]], M.PINTA, M.PANEL)
	for l in [-1.0, 1.0]:
		M.bola(s, Vector3(l * 0.165, 0.91, 1.2), Vector3(0.09, 0.115, 0.155), AMBAR, 10, M.LISA)
		M.t(s, Vector3(l * 0.15, 0.84, 1.13), Vector3(l * 0.17, 0.8, 1.32), 0.02, 0.012, NEGRO, 5)
		# antenas hacia atrás
		M.t(s, Vector3(l * 0.07, 1.06, 1.08), Vector3(l * 0.2, 1.42, 0.86), 0.013, 0.01, NEGRO, 5)
		M.t(s, Vector3(l * 0.2, 1.42, 0.86), Vector3(l * 0.26, 1.5, 0.6), 0.01, 0.006, NEGRO, 5)
		M.bola(s, Vector3(l * 0.26, 1.5, 0.6), Vector3(0.028, 0.028, 0.028), AMBAR, 6, M.LISA)
	M.b(s, Vector3(0, 1.13, 0.98), Vector3(0.26, 0.16, 0.26), M.C_CRISTAL, 0.2, 0.0, 0.05)
	# turbinas: boca cromada, hélice y tobera encendida
	for l in [-1.0, 1.0]:
		var x: float = l * 0.35
		huso_x(s, x, 0.5, [[0.52, 0.13], [0.46, 0.155], [0.2, 0.16], [-0.2, 0.15], [-0.5, 0.115]], M.PINTA)
		M.t(s, Vector3(x, 0.5, 0.49), Vector3(x, 0.5, 0.55), 0.165, 0.15, M.C_CROMO, 14, M.CROMO_C, M.CROMO_C)
		M.t(s, Vector3(x, 0.5, 0.545), Vector3(x, 0.5, 0.556), 0.125, 0.125, NEGRO, 14)
		for k in 6:
			var a := k * TAU / 6.0
			M.co(s, Vector3(x + cos(a) * 0.06, 0.5 + sin(a) * 0.06, 0.562), Vector3(cos(a), sin(a), 0) * 0.055, Vector3(-sin(a), cos(a), 0.4).normalized() * 0.018, Vector3(0, 0, 0.006), ACERO, M.METAL)
		M.bola(s, Vector3(x, 0.5, 0.56), Vector3(0.028, 0.028, 0.05), M.C_CROMO, 8, M.CROMO_C)
		M.t(s, Vector3(x, 0.5, -0.5), Vector3(x, 0.5, -0.68), 0.12, 0.09, Color(0.3, 0.27, 0.25), 12, M.METAL)
		M.t(s, Vector3(x, 0.5, -0.675), Vector3(x, 0.5, -0.69), 0.075, 0.075, Color(1.0, 0.5, 0.12, 0.75), 12, M.LISA)
		M.t(s, Vector3(l * 0.16, 0.56, 0.1), Vector3(x, 0.5, 0.1), 0.05, 0.05, NEGRO, 8)
		M.t(s, Vector3(l * 0.16, 0.56, -0.22), Vector3(x, 0.5, -0.22), 0.05, 0.05, NEGRO, 8)
		# alas de avispa: dos por lado, finas y hacia atrás
		var c0 := Vector3(l * 0.2, 0.9, -0.12)
		ala(s, c0, Vector3(l * 0.62, 1.22, -0.92), Vector3(l * 0.5, 1.02, -1.02))
		ala(s, c0 + Vector3(0, -0.05, -0.05), Vector3(l * 0.55, 0.98, -0.8), Vector3(l * 0.42, 0.82, -0.86))
	# asiento
	M.redonda(s, Vector3(0, 0.88, -0.36), Vector3(0.3, 0.09, 0.44), 0.08, M.C_INTERIOR)
	# abdomen a rayas: anillos pintados y negros que van encogiendo, y el aguijón
	var ani := [[-0.52, 0.9, 0.17], [-0.68, 0.94, 0.205], [-0.84, 0.98, 0.21], [-1.0, 1.02, 0.195], [-1.16, 1.05, 0.165], [-1.31, 1.07, 0.12], [-1.43, 1.07, 0.06]]
	for i in ani.size() - 1:
		var a: Array = ani[i]
		var b: Array = ani[i + 1]
		var m := (float(a[2]) + float(b[2])) * 0.5 + 0.018
		huso(s, [[a[0], a[1], a[2], float(a[2]) * 0.8], [(float(a[0]) + float(b[0])) * 0.5, (float(a[1]) + float(b[1])) * 0.5, m, m * 0.8], [b[0], b[1], b[2], float(b[2]) * 0.8]],
			M.PINTA if i % 2 == 0 else NEGRO, M.PANEL if i % 2 == 0 else M.PLASTICO, 12)
	M.t(s, Vector3(0, 1.07, -1.42), Vector3(0, 1.0, -1.78), 0.045, 0.004, M.C_CROMO, 8, M.CROMO_C)
	M.b(s, Vector3(0, 0.88, -1.24), Vector3(0.2, 0.05, 0.05), M.C_ROJO)
	# guardabarros cortos
	M.b(s, Vector3(0, r * 2.0 + 0.05, zd - 0.02), Vector3(0.24, 0.035, 0.44), M.PINTA, 0.1, 0.06, 0.02, true)
	# manillar y piloto echado encima
	M.t(s, Vector3(-0.36, 1.08, 0.68), Vector3(0.36, 1.08, 0.68), 0.02, 0.02, NEGRO, 6)
	piloto_echado(s)
	info["techo"] = 1.62
	info["capo"] = 1.08
	info["radio"] = r
	info["ruedas"] = [Vector3(0, r, zd), Vector3(0, r, zt)]
	info["escapes"] = [Vector3(0.35, 0.5, -0.72), Vector3(-0.35, 0.5, -0.72)]
	info["ancho_rueda"] = 0.32
	info["largo"] = 3.2
	info["ancho"] = 1.0


static func huso_x(s: RefCounted, x: float, y: float, sec: Array, col: Color) -> void:
	for i in sec.size() - 1:
		M.t(s, Vector3(x, y, sec[i][0]), Vector3(x, y, sec[i + 1][0]), sec[i][1], sec[i + 1][1], col, 14, M.PANEL)


static func ala(s: RefCounted, a: Vector3, b: Vector3, c: Vector3) -> void:
	var m := (a + b) * 0.5 + Vector3(0, 0.05, 0.06)
	var n := (a + c) * 0.5 - Vector3(0, 0.02, 0.0)
	var arriba := (b - a).cross(c - a).normalized()
	if arriba.y < 0.0:
		arriba = -arriba
	s.cuad(a, m, b, c, Color(0.75, 0.86, 0.95), M.VIDRIO, arriba)
	s.cuad(a, c, n, a, Color(0.75, 0.86, 0.95), M.VIDRIO, arriba)
	M.t(s, a, m, 0.014, 0.011, NEGRO, 5)
	M.t(s, m, b, 0.011, 0.006, NEGRO, 5)


static func piloto_echado(s: RefCounted) -> void:
	var mono := Color(0.13, 0.14, 0.17)
	var cad := Vector3(0, 1.0, -0.34)
	var hom := Vector3(0, 1.3, 0.16)
	M.t(s, cad, hom, 0.16, 0.2, mono, 10, M.CUERO)
	M.bola(s, hom, Vector3(0.23, 0.13, 0.14), mono, 10, M.CUERO)
	M.bola(s, cad, Vector3(0.18, 0.13, 0.16), mono, 8, M.CUERO)
	M.bola(s, Vector3(0, 1.47, 0.34), Vector3(0.135, 0.15, 0.17), M.PINTA, 12, M.LISA)
	M.b(s, Vector3(0, 1.46, 0.47), Vector3(0.2, 0.09, 0.08), Color(0.04, 0.05, 0.08))
	for l in [-1.0, 1.0]:
		M.t(s, Vector3(l * 0.2, 1.3, 0.18), Vector3(l * 0.34, 1.12, 0.36), 0.06, 0.05, mono, 8, M.CUERO)
		M.t(s, Vector3(l * 0.34, 1.12, 0.36), Vector3(l * 0.3, 1.09, 0.66), 0.05, 0.042, mono, 8, M.CUERO)
		M.bola(s, Vector3(l * 0.3, 1.09, 0.68), Vector3(0.05, 0.045, 0.06), NEGRO, 6, M.CUERO)
		M.t(s, Vector3(l * 0.12, 0.98, -0.34), Vector3(l * 0.3, 0.84, 0.08), 0.09, 0.07, mono, 8, M.CUERO)
		M.t(s, Vector3(l * 0.3, 0.84, 0.08), Vector3(l * 0.27, 0.42, -0.24), 0.07, 0.05, mono, 8, M.CUERO)
		M.b(s, Vector3(l * 0.27, 0.36, -0.17), Vector3(0.1, 0.1, 0.26), NEGRO)
