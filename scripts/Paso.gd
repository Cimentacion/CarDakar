extends RefCounted
## El paso de palio: una procesión de Semana Santa entera. Lo llevan los costaleros (se les ven las alpargatas bajo los faldones),
## con la Virgen bajo el palio, la candelería encendida, las bambalinas que se mecen y cuatro nazarenos con sus cirios.
## La imagen es inventada: no es ninguna de verdad.

const M := preload("res://scripts/Malla.gd")
const Fig := preload("res://scripts/Figuras.gd")
const ORO := Color(0.98, 0.78, 0.32)
const PLATA := Color(0.88, 0.90, 0.93)
const NEGRO := Color(0.06, 0.06, 0.07)
const CERA := Color(0.98, 0.95, 0.86)
const BX := 1.10
const BZ := 2.45
const MESA := 1.36
const TECHO := 4.06
const VIRGEN := Vector3(0, 1.80, -0.80)
const FILAS := 5
const COLS := 4
const NAZ := [Vector3(0.80, 0, 3.10), Vector3(-0.80, 0, 3.10), Vector3(0.80, 0, -3.05), Vector3(-0.80, 0, -3.05)]


static func _velas() -> Array:
	var r := []
	for f in 7:
		var z := 2.18 - f * 0.29
		var n := 8 if f % 2 == 0 else 7
		for k in n:
			var x := (k - (n - 1) * 0.5) * 0.235
			r.append([Vector3(x, MESA + 0.04, z), 0.30 + f * 0.135 + 0.06 * absf(x)])
	return r


static func cuerpo(s: RefCounted, info: Dictionary) -> void:
	var fino: bool = not s.simple
	# faldones con sus pliegues, galón y fleco
	for q in [[Vector3(-BX, 0, BZ), Vector3(BX, 0, BZ), Vector3(0, 0, 1)], [Vector3(BX, 0, -BZ), Vector3(-BX, 0, -BZ), Vector3(0, 0, -1)], [Vector3(BX, 0, BZ), Vector3(BX, 0, -BZ), Vector3(1, 0, 0)], [Vector3(-BX, 0, -BZ), Vector3(-BX, 0, BZ), Vector3(-1, 0, 0)]]:
		var a: Vector3 = q[0]
		var b: Vector3 = q[1]
		var n: Vector3 = q[2]
		var np := int((b - a).length() / 0.11) if fino else 6
		var pp := PackedVector3Array()
		var tt := PackedVector2Array()
		for j in 3:
			for i in np + 1:
				var u := float(i) / np
				var y: float = [0.20, 0.60, 1.04][j]
				pp.push_back(a.lerp(b, u) + n * ((0.030 * sin(i * PI) + (0.028 if i % 2 == 0 else -0.012)) * (1.0 - j * 0.42)) + Vector3(0, y, 0))
				tt.push_back(M.uv(M.LONA, fposmod(u * 4.0, 1.0) * 0.98, j * 0.5))
		s.piel(pp, tt, np + 1, 3, M.PINTA, n)
		_banda(s, a, b, n, 0.97, 0.06, 0.035, ORO)
		_banda(s, a, b, n, 0.285, 0.035, 0.045, ORO)
		if fino:
			_fleco(s, a + Vector3(0, 0.27, 0) + n * 0.035, b + Vector3(0, 0.27, 0) + n * 0.035, n, 0.11, 0.055)
			# cartela bordada en el centro de cada paño
			var m := (a + b) * 0.5 + n * 0.055 + Vector3(0, 0.63, 0)
			_roleo(s, m, (b - a).normalized(), n, 0.30, ORO)
			if absf(n.x) > 0.5:
				_roleo(s, m + Vector3(0, 0, 1.5), (b - a).normalized(), n, 0.22, ORO)
				_roleo(s, m - Vector3(0, 0, 1.5), (b - a).normalized(), n, 0.22, ORO)
		# respiraderos de plata: banda calada de arquitos, con su cornisa
		_banda(s, a, b, n, 1.07, 0.05, 0.075, PLATA, M.CROMO_C)
		_banda(s, a, b, n, 1.20, 0.22, 0.025, Color(0.30, 0.31, 0.34), M.METAL)
		_banda(s, a, b, n, 1.335, 0.06, 0.095, PLATA, M.CROMO_C)
		if fino:
			var na := int((b - a).length() / 0.34)
			for i in na:
				var c := a.lerp(b, (i + 0.5) / na) + n * 0.05 + Vector3(0, 1.17, 0)
				var ej := (b - a).normalized()
				var ant := c - ej * 0.125 - Vector3(0, 0.07, 0)
				for k in 5:
					var g := PI * (1.0 - k / 4.0)
					var p := c + ej * cos(g) * 0.125 + Vector3(0, 0.02 + sin(g) * 0.085, 0)
					M.t(s, ant, p, 0.013, 0.013, PLATA, 3, M.METAL)
					ant = p
				M.t(s, ant, c + ej * 0.125 - Vector3(0, 0.07, 0), 0.013, 0.013, PLATA, 3, M.METAL)
				M.bola(s, c + Vector3(0, 0.01, 0), Vector3(0.028, 0.036, 0.028), ORO, 5, M.METAL)
				M.t(s, c + ej * 0.17 - Vector3(0, 0.09, 0), c + ej * 0.17 + Vector3(0, 0.12, 0), 0.014, 0.014, PLATA, 4, M.METAL)
	M.b(s, Vector3(0, MESA - 0.02, 0), Vector3(BX * 2.0, 0.06, BZ * 2.0), Color(0.30, 0.05, 0.08), 0, 0, 0, false, M.LONA)
	M.b(s, Vector3(0, 1.0, 0), Vector3(BX * 1.9, 0.04, BZ * 1.9), NEGRO)
	for l in [-1.0, 1.0]:
		for f in [-1.0, 1.0]:
			# maniguetas y faroles de esquina
			M.t(s, Vector3(l * 0.72, 1.12, f * BZ), Vector3(l * 0.72, 1.12, f * (BZ + 0.30)), 0.05, 0.05, PLATA, 10, M.CROMO_C, M.CROMO_C)
			M.bola(s, Vector3(l * 0.72, 1.12, f * (BZ + 0.31)), Vector3(0.065, 0.065, 0.05), ORO, 8, M.CROMO_C)
	# llamador
	M.co(s, Vector3(0, 1.16, BZ + 0.10), Vector3(0.10, 0, 0), Vector3(0, 0.12, 0), Vector3(0, 0, 0.03), ORO, M.CROMO_C)
	M.t(s, Vector3(0, 1.22, BZ + 0.14), Vector3(0, 1.08, BZ + 0.22), 0.022, 0.034, ORO, 7, M.CROMO_C)
	# varales: basamento, nudetes y perilla
	for l in [-1.0, 1.0]:
		for i in 6:
			var z := lerpf(BZ - 0.12, -BZ + 0.12, i / 5.0)
			var x: float = l * (BX - 0.07)
			M.t(s, Vector3(x, MESA, z), Vector3(x, MESA + 0.24, z), 0.075, 0.045, PLATA, 8, M.METAL)
			M.t(s, Vector3(x, MESA + 0.24, z), Vector3(x, TECHO, z), 0.030, 0.028, PLATA, 7, M.METAL)
			for y in [1.98, 2.62, 3.26]:
				M.bola(s, Vector3(x, y, z), Vector3(0.050, 0.045, 0.050), ORO if y == 2.62 else PLATA, 7, M.METAL)
		# jarras con flores entre varal y varal
		for i in 5:
			_jarra(s, Vector3(l * (BX - 0.16), MESA + 0.02, lerpf(BZ - 0.12, -BZ + 0.12, (i + 0.5) / 5.0)), 0.9 if i < 4 else 1.1, i)
		_jarra(s, Vector3(l * 0.42, MESA + 0.02, 2.30), 0.8, 7)
		_candelabro(s, l)
	# candelería
	for q: Array in _velas():
		var p: Vector3 = q[0]
		var h: float = q[1]
		M.t(s, p, p + Vector3(0, h * 0.42, 0), 0.030, 0.014, PLATA, 6, M.METAL)
		M.t(s, p + Vector3(0, h * 0.42, 0), p + Vector3(0, h * 0.46, 0), 0.034, 0.034, PLATA, 6, M.METAL)
		M.t(s, p + Vector3(0, h * 0.46, 0), p + Vector3(0, h * 0.46 + 0.30, 0), 0.0175, 0.0175, CERA, 5, M.PLASTICO)
	# peana de plata
	var y0 := MESA
	for w in [[0.62, 0.10], [0.50, 0.12], [0.42, 0.14], [0.50, 0.08]]:
		M.t(s, Vector3(0, y0, VIRGEN.z), Vector3(0, y0 + float(w[1]), VIRGEN.z), w[0], float(w[0]) * 0.96, PLATA, 8, M.CROMO_C, M.CROMO_C)
		y0 += float(w[1])
	# techo de palio: terciopelo por arriba, bordado por debajo, y la crestería
	M.b(s, Vector3(0, TECHO + 0.03, 0), Vector3(BX * 2.0 + 0.06, 0.06, BZ * 2.0 + 0.06), M.PINTA, 0, 0, 0, false, M.LONA)
	s.cuad(Vector3(-BX, TECHO - 0.004, -BZ), Vector3(BX, TECHO - 0.004, -BZ), Vector3(BX, TECHO - 0.004, BZ), Vector3(-BX, TECHO - 0.004, BZ), Color(0.92, 0.80, 0.50), M.LONA, Vector3.DOWN)
	if fino:
		_roleo_plano(s, Vector3(0, TECHO + 0.064, 1.1), 0.62)
		_roleo_plano(s, Vector3(0, TECHO + 0.064, -1.1), 0.62)
	for l in [-1.0, 1.0]:
		for z in [BZ, -BZ]:
			M.bola(s, Vector3(l * BX, TECHO + 0.14, z), Vector3(0.05, 0.09, 0.05), ORO, 7, M.CROMO_C)
		M.b(s, Vector3(l * (BX + 0.03), TECHO + 0.07, 0), Vector3(0.03, 0.05, BZ * 2.0 + 0.08), ORO, 0, 0, 0, false, M.CROMO_C)
		M.b(s, Vector3(0, TECHO + 0.07, l * (BZ + 0.03)), Vector3(BX * 2.0 + 0.08, 0.05, 0.03), ORO, 0, 0, 0, false, M.CROMO_C)
	# cirios de los nazarenos (de pie, a la altura de la mano)
	for q: Vector3 in NAZ:
		var c := q + Vector3(-0.105, 0, 0.255)
		M.t(s, c + Vector3(0, 0.62, 0), c + Vector3(0, 1.92, 0.02), 0.026, 0.024, CERA, 7, M.PLASTICO)
	if s.simple:
		Fig.mete(s, "virgen_manto", Transform3D(Basis(), VIRGEN), M.CARTON)
		for q in [[Vector3(0, 0, BZ), 0.0, BX], [Vector3(0, 0, -BZ), PI, BX], [Vector3(BX, 0, 0), PI * 0.5, BZ], [Vector3(-BX, 0, 0), -PI * 0.5, BZ]]:
			var t := M.new()
			_bambalina(t, q[2])
			s.suma(t, Transform3D(Basis(Vector3.UP, q[1]), q[0] + Vector3(0, TECHO, 0)))
	info["radio"] = 0.4
	info["techo"] = TECHO + 0.1
	info["alto_real"] = 4.3
	info["capo"] = MESA + 0.2
	info["bidones"] = Vector3(0, TECHO + 0.2, 0)
	info["ruedas"] = [Vector3(0.9, 0.4, 1.9), Vector3(-0.9, 0.4, 1.9), Vector3(0.9, 0.4, -1.9), Vector3(-0.9, 0.4, -1.9)]
	info["ruedas_visibles"] = false
	info["orugas_propias"] = true
	info["escapes"] = [Vector3(0.55, 1.5, 2.55), Vector3(-0.55, 1.5, 2.55)]
	info["ancho_rueda"] = 0.3
	info["largo"] = 6.8
	info["ancho"] = 2.3
	info["cam_alta"] = 0.7


## Tira pegada a un paño: de a hasta b, a la altura y, de alto h, saliendo `sale`
static func _banda(s: RefCounted, a: Vector3, b: Vector3, n: Vector3, y: float, h: float, sale: float, col: Color, k := M.LISA) -> void:
	var m := (a + b) * 0.5 + Vector3(0, y, 0) + n * sale * 0.5
	M.co(s, m, (b - a) * 0.5 + (b - a).normalized() * sale, Vector3(0, h * 0.5, 0), n * sale * 0.5, col, k)


## Dos volutas enfrentadas con su palmeta: bordado de oro en relieve
static func _roleo(s: RefCounted, c: Vector3, ej: Vector3, n: Vector3, r: float, col: Color) -> void:
	for l in [-1.0, 1.0]:
		var ant = c + ej * l * 0.02 - Vector3(0, r * 0.85, 0)
		for k in 10:
			var u := k / 9.0
			var g = -PI * 0.5 + l * TAU * 1.25 * u
			var rr := r * 0.52 * (1.0 - 0.80 * u)
			var p = c + ej * l * r * 0.62 + (ej * cos(g) + Vector3(0, sin(g), 0)) * rr + Vector3(0, -r * 0.12, 0)
			M.t(s, ant, p, r * 0.056 * (1.2 - u * 0.5), r * 0.056 * (1.2 - u * 0.5), col, 3, M.METAL)
			ant = p
		M.t(s, c + ej * l * r * 0.14 + Vector3(0, -r * 0.2, 0), c + ej * l * r * 0.52 + Vector3(0, r * 0.78, 0), r * 0.085, 0.004, col, 3, M.METAL)
	M.t(s, c + Vector3(0, -r * 0.35, 0), c + Vector3(0, r * 0.95, 0), r * 0.11, 0.004, col, 4, M.METAL)
	M.bola(s, c + Vector3(0, -r * 0.42, 0), Vector3(r * 0.13, r * 0.13, r * 0.13), col, 5, M.CROMO_C)


## Fleco de oro: flequillos sueltos, cada uno un triangulito que cuelga
static func _fleco(s: RefCounted, a: Vector3, b: Vector3, n: Vector3, largo: float, paso: float) -> void:
	var c := maxi(1, int((b - a).length() / paso))
	for i in c:
		var p := a.lerp(b, float(i) / c)
		var q := a.lerp(b, float(i + 1) / c)
		s.trian(p, q, (p + q) * 0.5 - Vector3(0, largo, 0), ORO, M.LISA, n)


static func _roleo_plano(s: RefCounted, c: Vector3, r: float) -> void:
	for q in 4:
		var g := q * PI * 0.5
		var ej := Vector3(cos(g), 0, sin(g))
		var la := Vector3(-ej.z, 0, ej.x)
		for l in [-1.0, 1.0]:
			var ant := c + ej * r * 0.1
			for k in 11:
				var u := k / 10.0
				var a = l * TAU * 1.1 * u
				var p := c + ej * r * 0.62 + (ej * -cos(a) + la * sin(a)) * r * 0.40 * (1.0 - 0.75 * u)
				M.t(s, ant, p, 0.022, 0.018, ORO, 3, M.METAL)
				ant = p


static func _jarra(s: RefCounted, p: Vector3, e: float, semilla: int) -> void:
	M.t(s, p, p + Vector3(0, 0.05, 0) * e, 0.075 * e, 0.035 * e, PLATA, 8, M.CROMO_C)
	M.t(s, p + Vector3(0, 0.05, 0) * e, p + Vector3(0, 0.20, 0) * e, 0.035 * e, 0.085 * e, PLATA, 8, M.CROMO_C)
	M.t(s, p + Vector3(0, 0.20, 0) * e, p + Vector3(0, 0.27, 0) * e, 0.085 * e, 0.05 * e, PLATA, 8, M.CROMO_C)
	if s.simple:
		M.bola(s, p + Vector3(0, 0.42, 0) * e, Vector3(0.17, 0.19, 0.17) * e, Color(0.98, 0.97, 0.95), 6, M.FLORES)
		return
	M.bola(s, p + Vector3(0, 0.40, 0) * e, Vector3(0.12, 0.14, 0.12) * e, Color(0.16, 0.36, 0.14), 7, M.LONA)
	# claveles blancos en piña
	for k in 11:
		var y := 1.0 - 1.7 * k / 10.0
		var a := k * 2.399 + semilla
		var r := sqrt(maxf(0.0, 1.0 - y * y))
		var q := Vector3(cos(a) * r, y, sin(a) * r)
		M.bola(s, p + (Vector3(0, 0.42, 0) + q * 0.145) * e, Vector3(0.068, 0.058, 0.068) * e, Color(1.0, 0.985, 0.97) * (0.92 + 0.08 * ((k * 5 + semilla) % 3) * 0.5), 5, M.LONA)


## Candelabros de cola: dos ramas que se abren detrás de la Virgen
static func _luces_cola(l: float) -> Array:
	return [Vector3(l * 0.92, 2.30, -2.22), Vector3(l * 0.70, 2.62, -2.30), Vector3(l * 0.98, 2.92, -2.08), Vector3(l * 0.78, 3.22, -2.18)]


static func _candelabro(s: RefCounted, l: float) -> void:
	var b := Vector3(l * 0.86, MESA, -2.12)
	M.t(s, b, b + Vector3(0, 0.12, 0), 0.10, 0.05, PLATA, 8, M.METAL)
	M.t(s, b, Vector3(l * 0.84, 3.0, -2.14), 0.030, 0.018, PLATA, 6, M.METAL)
	for p: Vector3 in _luces_cola(l):
		var o := Vector3(l * 0.85, p.y - 0.42, -2.14)
		var m := (o + p) * 0.5 - Vector3(0, 0.12, 0)
		M.t(s, o, m, 0.014, 0.014, PLATA, 4, M.METAL)
		M.t(s, m, p - Vector3(0, 0.14, 0), 0.014, 0.012, PLATA, 4, M.METAL)
		M.t(s, p - Vector3(0, 0.14, 0), p - Vector3(0, 0.12, 0), 0.05, 0.05, PLATA, 7, M.METAL)
		M.t(s, p - Vector3(0, 0.12, 0), p, 0.018, 0.018, CERA, 5, M.PLASTICO)


## Bambalina: paño que cuelga del borde del palio (mira a +z, el cero arriba en el centro), con ondas, bordado y fleco
static func _bambalina(s: RefCounted, medio: float) -> void:
	var ondas := int(round(medio * 2.0 / 0.72))
	var n := ondas * 8
	for f in [1.0, -1.0]:
		var pp := PackedVector3Array()
		var tt := PackedVector2Array()
		for j in 2:
			for i in n + 1:
				var u := float(i) / n
				var on := absf(sin(u * ondas * PI))
				pp.push_back(Vector3((u * 2.0 - 1.0) * medio, -0.02 if j == 0 else -0.36 - 0.16 * on, 0.014 * f))
				tt.push_back(M.uv(M.LONA, fposmod(u * ondas * 0.5, 1.0) * 0.98, j))
		s.piel(pp, tt, n + 1, 2, M.PINTA, Vector3(0, 0, f))
	for i in n:
		var u0 := float(i) / n
		var u1 := float(i + 1) / n
		var a := Vector3((u0 * 2.0 - 1.0) * medio, -0.36 - 0.16 * absf(sin(u0 * ondas * PI)), 0)
		var b := Vector3((u1 * 2.0 - 1.0) * medio, -0.36 - 0.16 * absf(sin(u1 * ondas * PI)), 0)
		M.t(s, a, b, 0.022, 0.022, ORO, 4, M.METAL)
		if not s.simple:
			_fleco(s, a + Vector3(0, 0, 0.016), b + Vector3(0, 0, 0.016), Vector3(0, 0, 1), 0.09, 0.05)
			_fleco(s, b - Vector3(0, 0, 0.016), a - Vector3(0, 0, 0.016), Vector3(0, 0, -1), 0.09, 0.05)
	M.co(s, Vector3(0, -0.03, 0), Vector3(medio, 0, 0), Vector3(0, 0.03, 0), Vector3(0, 0, 0.022), ORO, M.METAL)
	if not s.simple:
		for k in ondas:
			_roleo(s, Vector3(((k + 0.5) / ondas * 2.0 - 1.0) * medio, -0.26, 0.02), Vector3(1, 0, 0), Vector3(0, 0, 1), 0.17, ORO)


## Corona con su ráfaga, sobre la cabeza
static func _corona(s: RefCounted) -> void:
	for k in 14:
		var a := TAU * k / 14.0
		var b := TAU * (k + 1) / 14.0
		M.t(s, Vector3(cos(a) * 0.105, 0, sin(a) * 0.105), Vector3(cos(b) * 0.105, 0, sin(b) * 0.105), 0.016, 0.016, ORO, 5, M.METAL)
		if k % 2 == 0:
			M.bola(s, Vector3(cos(a) * 0.112, 0.0, sin(a) * 0.112), Vector3(0.013, 0.013, 0.013), [Color(0.85, 0.08, 0.12), Color(0.1, 0.55, 0.35)][k / 2 % 2], 5, M.CROMO_C)
	for k in 6:
		var a := TAU * k / 6.0
		var ant := Vector3(cos(a) * 0.105, 0, sin(a) * 0.105)
		for j in 5:
			var u := (j + 1) / 5.0
			var p := Vector3(cos(a), 0, sin(a)) * (0.105 + 0.055 * sin(PI * u) - 0.095 * u * u) + Vector3(0, 0.20 * u, 0)
			M.t(s, ant, p, 0.011, 0.009, ORO, 4, M.METAL)
			ant = p
	M.bola(s, Vector3(0, 0.215, 0), Vector3(0.024, 0.024, 0.024), ORO, 7, M.CROMO_C)
	M.co(s, Vector3(0, 0.27, 0), Vector3(0.008, 0, 0), Vector3(0, 0.040, 0), Vector3(0, 0, 0.008), ORO, M.CROMO_C)
	M.co(s, Vector3(0, 0.28, 0), Vector3(0.026, 0, 0), Vector3(0, 0.008, 0), Vector3(0, 0, 0.008), ORO, M.CROMO_C)
	# ráfaga: rayos rectos y ondulados, con estrellas
	for k in 19:
		var a := PI * (-0.12 + 1.24 * k / 18.0)
		var d := Vector3(cos(a), sin(a), 0)
		var c := Vector3(0, -0.06, -0.035)
		var l := 0.36 if k % 2 == 0 else 0.30
		M.co(s, c + d * (0.17 + l) * 0.5, d * (l - 0.17) * 0.5 + d * 0.02, Vector3(-d.y, d.x, 0) * (0.010 if k % 2 == 0 else 0.014), Vector3(0, 0, 0.005), ORO, M.METAL)
		if k % 2 == 0:
			M.bola(s, c + d * (l + 0.03), Vector3(0.020, 0.020, 0.010), ORO, 5, M.METAL)


static func partes(pon: Callable, r: Array) -> void:
	r.append({"id": "virgen", "m": Fig.malla("virgen"), "mat": Fig.fino("virgen"), "t": Transform3D(Basis(), VIRGEN)})
	r.append({"id": "manto", "m": Fig.malla("virgen_manto"), "mat": Fig.fino("manto"), "t": Transform3D(Basis(), VIRGEN)})
	pon.call("corona", Transform3D(Basis(Vector3.RIGHT, 0.16), VIRGEN + Vector3(0, 1.735, 0.03)), _corona)
	pon.call("b_f", Transform3D(Basis(), Vector3(0, TECHO, BZ + 0.03)), _bambalina.bind(BX))
	pon.call("b_t", Transform3D(Basis(Vector3.UP, PI), Vector3(0, TECHO, -BZ - 0.03)), _bambalina.bind(BX))
	pon.call("b_i", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(BX + 0.03, TECHO, 0)), _bambalina.bind(BZ))
	pon.call("b_d", Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-BX - 0.03, TECHO, 0)), _bambalina.bind(BZ))


static var _mat_llama: ShaderMaterial

## Llamitas de vela: gota que mira a la cámara y tiembla
static func llamitas(puntos: Array, r := 0.05) -> MeshInstance3D:
	var v := PackedVector3Array()
	var u := PackedVector2Array()
	var u2 := PackedVector2Array()
	var ix := PackedInt32Array()
	for k in puntos.size():
		var i0 := v.size()
		for w in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			v.push_back(puntos[k])
			u.push_back(w)
			u2.push_back(Vector2(k * 0.618, r))
		ix.append_array(PackedInt32Array([i0, i0 + 1, i0 + 2, i0, i0 + 2, i0 + 3]))
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = u
	a[Mesh.ARRAY_TEX_UV2] = u2
	a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	if _mat_llama == null:
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
varying float f;
void vertex() {
	vec4 p = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	float e = length(MODEL_MATRIX[0].xyz);
	f = 0.86 + 0.14 * sin(TIME * 17.0 + UV2.x * 40.0) * sin(TIME * 11.0 + UV2.x * 23.0);
	float ali = UV.y * 0.5 + 0.5;
	p.xy += vec2(UV.x * 1.5 + 0.28 * ali * ali * sin(TIME * 7.0 + UV2.x * 30.0), (UV.y + 0.35) * 2.2 * f) * UV2.y * e;
	POSITION = PROJECTION_MATRIX * p;
}
void fragment() {
	vec2 q = vec2(UV.x * 1.5, UV.y * 1.7 + 0.25);
	// gota: ancha abajo, en punta arriba
	float an = 0.42 * sqrt(max(0.0, 1.0 - q.y * q.y * 0.42)) * (1.0 - smoothstep(-0.4, 1.35, q.y) * 0.95);
	float go = 1.0 - smoothstep(an * 0.75, an + 0.06, abs(q.x));
	go *= smoothstep(-1.05, -0.8, q.y);
	float halo = pow(max(0.0, 1.0 - length(UV * vec2(1.0, 0.95))), 2.0) * 0.42;
	ALBEDO = mix(vec3(1.0, 0.36, 0.05), mix(vec3(1.0, 0.62, 0.12), vec3(1.0, 0.95, 0.72), smoothstep(0.9, -0.5, q.y)), go) * 1.25;
	ALPHA = clamp(go + halo * f, 0.0, 1.0);
}
"""
		_mat_llama = ShaderMaterial.new()
		_mat_llama.shader = sh
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = _mat_llama
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-2, 0, -4), Vector3(4, 5, 8))
	return mi


static func empezar(d: RefCounted) -> void:
	var caja := AABB(Vector3(-1.6, -0.5, -3.8), Vector3(3.2, 3.4, 7.6))
	d.tropas = [Fig.tropa(d.nodo, Fig.malla("costalero"), FILAS * COLS * 2, caja), Fig.tropa(d.nodo, Fig.malla("nazareno"), NAZ.size(), caja), Fig.tropa(d.nodo, Fig.malla("capirote"), NAZ.size(), caja)]
	(d.nodo.get_child(d.nodo.get_child_count() - 1) as MultiMeshInstance3D).material_override = Fig.fino("capirote")
	var c1: Color = ((d.cuerpo as MeshInstance3D).material_override as ShaderMaterial).get_shader_parameter("c1")
	for k in NAZ.size():
		(d.tropas[2] as MultiMesh).set_instance_color(k, c1.lightened(0.06))
	var ps := []
	for q: Array in _velas():
		ps.append((q[0] as Vector3) + Vector3(0, float(q[1]) * 0.46 + 0.335, 0))
	for l in [-1.0, 1.0]:
		for p: Vector3 in _luces_cola(l):
			ps.append(p + Vector3(0, 0.035, 0))
	d.cuerpo.add_child(llamitas(ps))
	var ci := []
	for q: Vector3 in NAZ:
		ci.append(q + Vector3(-0.105, 1.96, 0.275))
	d.cuerpo.add_child(llamitas(ci, 0.065))


## Andar de costalero: pasos cortos y muchos; el paso se mece a un lado y a otro
static func mueve(d: RefCounted, v: float, c: CocheSim, dt: float) -> void:
	var t: float = d._t
	var va := absf(v)
	var mv := smoothstep(0.1, 1.5, va)
	d._fase = fposmod(d._fase + minf(va / 1.3, 3.6) * dt * (1.0 if v >= 0.0 else -1.0), 1.0)
	var f: float = d._fase * TAU
	d._incl = lerpf(d._incl, clampf((c.lat_acel if c != null else 0.0) * 0.010, -0.09, 0.09), minf(1.0, dt * 4.0))
	d._k = lerpf(d._k, clampf((v - d._vf) * 0.035, -0.35, 0.35), minf(1.0, dt * 3.0))
	d._vf = lerpf(d._vf, v, minf(1.0, dt * 2.5))
	var mece := sin(f * 0.5) if false else sin(f)
	var b := Transform3D(Basis(Vector3(0, 0, 1), 0.016 * mece * mv + d._incl * -1.0) * Basis(Vector3.RIGHT, 0.004 * sin(f * 2.0) * mv), Vector3(0.020 * mece * mv, 0.018 * absf(sin(f)) * mv, 0))
	d.cuerpo.transform = b
	for k in ["virgen", "manto", "corona"]:
		(d.p[k] as Node3D).transform = b * (d.reposo[k] as Transform3D)
	# bambalinas: las de los lados se mecen con el andar; la de delante y la de atrás, con los tirones
	var m := (0.17 * sin(f - 0.8) + 0.05 * sin(t * 1.4)) * lerpf(0.35, 1.0, mv)
	for q in [["b_i", m - d._incl * 2.0], ["b_d", -m + d._incl * 2.0], ["b_f", d._k + 0.04 * sin(t * 1.7)], ["b_t", -d._k + 0.04 * sin(t * 1.7 + 1.0)]]:
		(d.p[q[0]] as Node3D).transform = b * (d.reposo[q[0]] as Transform3D) * Transform3D(Basis(Vector3.RIGHT, q[1]), Vector3.ZERO)
	var pie: MultiMesh = d.tropas[0]
	var A := 0.12 + 0.16 * smoothstep(2.0, 14.0, va)
	for i in FILAS * COLS:
		var o := Vector3((i % COLS - (COLS - 1) * 0.5) * 0.58, 0.44, lerpf(2.12, -2.12, float(i / COLS) / (FILAS - 1)))
		for l in 2:
			var g := f + PI * l + 0.10 * sin(i * 2.7)
			var al := maxf(0.0, cos(g)) * 0.10 * mv
			pie.set_instance_transform(i * 2 + l, Transform3D(Basis(Vector3.RIGHT, (0.30 * maxf(0.0, cos(g)) - 0.10 * sin(g)) * mv), o + Vector3((0.10 if l == 0 else -0.10), al, A * -sin(g) * -1.0 * mv)))
	for k in NAZ.size():
		var g := f * 0.5 + k * 1.9
		var o := (NAZ[k] as Vector3) + Vector3(0.015 * sin(g), 0.016 * absf(sin(f + k)) * mv, 0)
		var w := Transform3D(Basis(Vector3.UP, 0.05 * sin(g)) * Basis(Vector3(0, 0, 1), 0.022 * sin(f + k * 1.3) * mv) * Basis(Vector3.RIGHT, 0.05 * smoothstep(3.0, 20.0, va)), o)
		(d.tropas[1] as MultiMesh).set_instance_transform(k, w)
		(d.tropas[2] as MultiMesh).set_instance_transform(k, w)
