extends RefCounted
## Carrocerías por secciones [z, y, medio ancho, medio alto] (superelipses) y trozos de chapa que siguen su forma:
## lunas, franjas, paneles, óxido… Todo pegado a la superficie, así nada se cuela por debajo.

const M := preload("res://scripts/Malla.gd")


static func sup(sec: Array, z: float, a: float, e: float, sale := 0.0) -> Vector3:
	var j := 0
	while j < sec.size() - 2 and z > float(sec[j + 1][0]):
		j += 1
	var u := clampf((z - float(sec[j][0])) / (float(sec[j + 1][0]) - float(sec[j][0])), 0.0, 1.0)
	# entre secciones se suaviza con sus vecinas (Catmull-Rom)
	var s0: Array = sec[maxi(0, j - 1)]
	var s1: Array = sec[j]
	var s2: Array = sec[j + 1]
	var s3: Array = sec[mini(sec.size() - 1, j + 2)]
	var v: Array = []
	for k in [1, 2, 3]:
		var x := cubic_interpolate(float(s1[k]), float(s2[k]), float(s0[k]), float(s3[k]), u)
		v.append(clampf(x, minf(float(s1[k]), float(s2[k])) - 0.02, maxf(float(s1[k]), float(s2[k])) + 0.02))
	var c := cos(a)
	var q := sin(a)
	return Vector3(signf(c) * pow(absf(c), 2.0 / e) * (maxf(0.0, v[1]) + sale), v[0] + signf(q) * pow(absf(q), 2.0 / e) * (maxf(0.0, v[2]) + sale), z)


## Malla cerrada de punta a punta (nz filas repartidas con más detalle en los extremos). dx = corrida a un lado
static func casco(s: RefCounted, sec: Array, e: float, nz: int, lados: int, col: Color, k: Rect2, dx := 0.0, suelo := -INF) -> void:
	if s.simple:
		nz = mini(nz, 8)
		lados = 10
	var pp := PackedVector3Array()
	var tt := PackedVector2Array()
	for j in nz + 1:
		var u := float(j) / nz
		var z := lerpf(float(sec[0][0]), float(sec[-1][0]), lerpf(u, 0.5 - 0.5 * cos(PI * u), 0.6))
		for i in lados + 1:
			var p := sup(sec, z, TAU * i / lados - PI * 0.5, e)
			pp.push_back(Vector3(p.x + dx, maxf(p.y, suelo), p.z))
			tt.push_back(M.uv(k, absf(fposmod(float(i) / lados * 2.0, 2.0) - 1.0), u))
	var am := TAU * float((lados + 1) / 2) / lados - PI * 0.5
	s.piel(pp, tt, lados + 1, nz + 1, col, Vector3(cos(am), sin(am), 0))


## Trozo pegado: de z0 a z1 y del ángulo a0 al a1 (0 = izquierda, PI/2 = arriba, PI = derecha)
static func trozo(s: RefCounted, sec: Array, e: float, z0: float, z1: float, a0: float, a1: float, col: Color, k: Rect2, sale := 0.012, nz := 6, na := 6, dx := 0.0, tuerce := 0.0) -> void:
	if s.simple:
		nz = 2
		na = 3
	var pp := PackedVector3Array()
	var tt := PackedVector2Array()
	for j in nz + 1:
		for i in na + 1:
			var u := float(i) / na
			var w := float(j) / nz
			var p := sup(sec, lerpf(z0, z1, w) + tuerce * (u - 0.5), lerpf(a0, a1, u), e, sale)
			pp.push_back(p + Vector3(dx, 0, 0))
			tt.push_back(M.uv(k, u, w))
	var am := (a0 + a1) * 0.5
	s.piel(pp, tt, na + 1, nz + 1, col, Vector3(cos(am), sin(am), 0) + Vector3(0, 0, 0.001))


## Junta o cordón a lo largo de z0→z1 / a0→a1
static func junta(s: RefCounted, sec: Array, e: float, z0: float, z1: float, a0: float, a1: float, r: float, col: Color, n := 8, k := Rect2(), sale := 0.004, dx := 0.0) -> void:
	if s.simple:
		return
	var ant := sup(sec, z0, a0, e, sale) + Vector3(dx, 0, 0)
	for i in n:
		var u := (i + 1) / float(n)
		var p := sup(sec, lerpf(z0, z1, u), lerpf(a0, a1, u), e, sale) + Vector3(dx, 0, 0)
		M.t(s, ant, p, r, r, col, 4, k)
		ant = p
