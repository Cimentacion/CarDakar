extends RefCounted
## La Tartana de los Mapaches: un utilitario pequeño hecho polvo, abollado y a parches, con la baca hasta arriba de trastos, una bici de
## segunda mano atada detrás y una banda de mapaches con antifaz que le roban gasolina o una rueda al que se arrima.

const M := preload("res://scripts/Malla.gd")
const Fig := preload("res://scripts/Figuras.gd")
const NEGRO := Color(0.07, 0.07, 0.08)
const CROMO := Color(0.8, 0.79, 0.76)
const CRISTAL := Color(0.09, 0.11, 0.13)
const CINTA := Color(0.66, 0.67, 0.7)
const OXI := Color(0.72, 0.92, 0.62)
const CARTON := Color(0.98, 0.84, 0.62)
const SEC := [[-1.71, 0.66, 0.02, 0.01], [-1.70, 0.66, 0.44, 0.12], [-1.66, 0.68, 0.62, 0.25], [-1.5, 0.69, 0.70, 0.32], [-0.9, 0.69, 0.735, 0.34], [0.0, 0.69, 0.74, 0.34], [0.6, 0.68, 0.735, 0.33], [1.0, 0.665, 0.72, 0.30],
	[1.45, 0.65, 0.68, 0.275], [1.62, 0.635, 0.60, 0.235], [1.69, 0.62, 0.42, 0.14], [1.70, 0.62, 0.02, 0.01]]
const CAB := [[-1.60, 0.98, 0.52, 0.08], [-1.48, 1.08, 0.61, 0.25], [-1.2, 1.17, 0.645, 0.36], [-0.5, 1.20, 0.655, 0.395], [0.2, 1.19, 0.65, 0.385], [0.45, 1.14, 0.635, 0.33], [0.72, 1.03, 0.61, 0.17], [0.9, 0.96, 0.58, 0.05]]
# abolladuras: [sitio, radio, cuánto entra, hacia dónde]
const BOLLOS := [[Vector3(0.74, 0.72, -0.35), 0.42, 0.10, Vector3(-1, 0, 0.1)], [Vector3(-0.72, 0.66, 0.95), 0.40, 0.13, Vector3(1, 0.1, -0.2)], [Vector3(-0.74, 0.62, -1.1), 0.36, 0.09, Vector3(1, 0, 0.1)],
	[Vector3(0.35, 0.9, 1.25), 0.40, 0.085, Vector3(0, -1, 0)], [Vector3(-0.3, 0.66, 1.68), 0.36, 0.11, Vector3(0, 0, -1)], [Vector3(0.45, 0.62, -1.68), 0.36, 0.10, Vector3(0, 0, 1)], [Vector3(0.68, 0.70, 1.2), 0.28, 0.06, Vector3(-1, 0.1, 0)],
	[Vector3(-0.62, 1.3, -0.9), 0.32, 0.07, Vector3(1, -0.4, 0)]]
const BACA := 1.66
# mapaches: izquierda delante, derecha atrás y el vigía de arriba
const SITIOS := [Vector3(0.60, 1.02, 0.10), Vector3(-0.60, 1.02, -0.72), Vector3(0.18, 2.72, -0.60)]
const LARGO_BRAZO := 0.42


static func _bollo(p: Vector3) -> Vector3:
	for b: Array in BOLLOS:
		var d := p.distance_to(b[0]) / float(b[1])
		if d < 1.0:
			var k := (1.0 - d * d)
			p += (b[3] as Vector3) * float(b[2]) * 1.5 * k * k
	return p


static func _sup(sec: Array, z: float, a: float, e: float, sale := 0.0) -> Vector3:
	var j := 0
	while j < sec.size() - 2 and z > float(sec[j + 1][0]):
		j += 1
	var u := clampf((z - float(sec[j][0])) / (float(sec[j + 1][0]) - float(sec[j][0])), 0.0, 1.0)
	var c := cos(a)
	var q := sin(a)
	return _bollo(Vector3(signf(c) * pow(absf(c), 2.0 / e) * (lerpf(sec[j][2], sec[j + 1][2], u) + sale), lerpf(sec[j][1], sec[j + 1][1], u) + signf(q) * pow(absf(q), 2.0 / e) * (lerpf(sec[j][3], sec[j + 1][3], u) + sale), z))


## Trozo de chapa que sigue la carrocería (con sus bollos): de z0 a z1 y del ángulo a0 al a1
static func _chapa(s: RefCounted, sec: Array, e: float, z0: float, z1: float, a0: float, a1: float, col: Color, k: Rect2, sale := 0.006, nz := 4, na := 5, tuerce := 0.0) -> void:
	var pp := PackedVector3Array()
	var tt := PackedVector2Array()
	for j in nz + 1:
		for i in na + 1:
			var u := float(i) / na
			var w := float(j) / nz
			pp.push_back(_sup(sec, lerpf(z0, z1, w) + tuerce * (u - 0.5), lerpf(a0, a1, u), e, sale))
			tt.push_back(M.uv(k, u, w))
	s.piel(pp, tt, na + 1, nz + 1, col, _sup(sec, (z0 + z1) * 0.5, (a0 + a1) * 0.5, e) - Vector3(0, 0.75, (z0 + z1) * 0.5))


static func _casco(s: RefCounted, sec: Array, e: float, nz: int, lados: int, col: Color, k: Rect2) -> void:
	var pp := PackedVector3Array()
	var tt := PackedVector2Array()
	for j in nz + 1:
		var u := float(j) / nz
		# más filas en las puntas, donde se cierra
		var z := lerpf(float(sec[0][0]), float(sec[-1][0]), 0.5 - 0.5 * cos(PI * u) if nz > 12 else u)
		for i in lados + 1:
			pp.push_back(_sup(sec, z, TAU * i / lados - PI * 0.5, e))
			tt.push_back(M.uv(k, absf(fposmod(float(i) / lados * 2.0, 2.0) - 1.0), u))
	var am := TAU * float((lados + 1) / 2) / lados - PI * 0.5
	s.piel(pp, tt, lados + 1, nz + 1, col, Vector3(cos(am), sin(am), 0))


## Tira de cinta americana pegada a la chapa
static func _cinta(s: RefCounted, sec: Array, e: float, z: float, a: float, lz: float, la: float, giro := 0.0) -> void:
	_chapa(s, sec, e, z - lz * 0.5, z + lz * 0.5, a - la * 0.5, a + la * 0.5, CINTA, M.LISA, 0.03, 5, 4, giro)


static func cuerpo(s: RefCounted, info: Dictionary) -> void:
	var r := 0.29
	_casco(s, SEC, 3.4, 22, 24, M.PINTA, M.PANEL)
	_casco(s, CAB, 3.2, 14, 20, M.PINTA, M.TECHO)
	var iz := func(a: float) -> float: return PI - a          # el mismo sitio, pero en el otro lado
	# puerta azul de otro coche, aleta roja, capó en imprimación
	_chapa(s, SEC, 3.4, -0.32, 0.62, -0.55, 0.50, Color(0.22, 0.42, 0.68), M.ESMALTE, 0.017, 9, 8)
	_chapa(s, SEC, 3.4, 0.68, 1.58, iz.call(-0.2), iz.call(0.75), Color(0.66, 0.16, 0.11), M.ESMALTE, 0.017, 9, 8)
	_chapa(s, SEC, 3.4, 0.82, 1.6, 1.0, 2.14, Color(0.5, 0.5, 0.49), M.PLASTICO, 0.017, 9, 10)
	_chapa(s, SEC, 3.4, -1.6, -0.95, iz.call(-0.5), iz.call(0.45), Color(0.80, 0.70, 0.34), M.ESMALTE, 0.017, 8, 8)
	# óxido
	for q in [[SEC, -0.95, -0.42, -0.75, -0.15, 0.10], [SEC, 0.95, 1.5, -0.6, 0.05, 0.12], [SEC, -0.35, 0.5, iz.call(-0.8), iz.call(-0.35), -0.1], [SEC, 0.9, 1.2, 1.5, 1.95, 0.1], [SEC, -1.55, -1.15, 0.2, 0.7, -0.12], [CAB, -1.25, -0.8, 1.2, 1.75, 0.12], [CAB, -0.2, 0.1, 1.9, 2.3, 0.1],
		[SEC, -0.7, 0.75, -0.95, -0.55, 0.08], [SEC, -0.7, 0.75, iz.call(-0.95), iz.call(-0.6), -0.08], [SEC, 1.18, 1.52, iz.call(0.5), iz.call(1.2), 0.1], [CAB, -1.1, -0.3, 1.75, 2.35, 0.2], [SEC, 0.15, 0.5, 0.25, 0.62, 0.1], [SEC, -1.0, -0.62, iz.call(0.1), iz.call(0.6), 0.14]]:
		_chapa(s, q[0], 3.4 if q[0] == SEC else 3.2, q[1], q[2], q[3], q[4], OXI, M.OXIDO, 0.024, 5, 6, q[5])
	# remiendos: chapa clavada con remaches, tirita gigante y cinta americana
	_chapa(s, SEC, 3.4, -0.08, 0.26, -0.28, 0.20, Color(0.72, 0.73, 0.74), M.METAL, 0.032, 3, 4)
	for z in [-0.05, 0.09, 0.23]:
		for a in [-0.24, 0.16]:
			M.bola(s, _sup(SEC, z, a, 3.4, 0.034), Vector3(0.012, 0.012, 0.012), Color(0.4, 0.4, 0.42), 5, M.METAL)
	for q in [[SEC, -0.72, 0.25, 0.42, 0.16, 0.1], [SEC, -0.72, 0.25, 0.10, 0.62, 0.0], [SEC, 1.2, iz.call(0.35), 0.44, 0.15, 0.16], [SEC, 1.2, iz.call(0.35), 0.10, 0.6, -0.1], [SEC, 1.15, 1.45, 0.5, 0.12, 0.1], [CAB, -0.55, 1.45, 0.12, 0.7, 0.2]]:
		_cinta(s, q[0], 3.4 if q[0] == SEC else 3.2, q[1], q[2], q[3], q[4], q[5])
	M.b(s, Vector3(0, 0.36, 0), Vector3(1.2, 0.14, 3.0), NEGRO)
	for l in [-1.0, 1.0]:
		for z in [1.08, -1.08]:
			var x: float = absf(_sup(SEC, z, 0.0 if l > 0.0 else PI, 3.4).x)
			M.t(s, Vector3(l * 0.45, r + 0.03, z), Vector3(l * (x + 0.006), r + 0.03, z), 0.355, 0.355, NEGRO, 16, M.PLASTICO, M.PLASTICO)
		# rendijas de las puertas, tiradores, retrovisores (uno, un espejo de baño)
		for z in [0.64, -0.34]:
			var ant := _sup(SEC, z, 0.75 if l > 0.0 else PI - 0.75, 3.4, 0.010)
			for a in [0.35, -0.1, -0.5]:
				var p := _sup(SEC, z, a if l > 0.0 else PI - a, 3.4, 0.010)
				M.t(s, ant, p, 0.007, 0.007, NEGRO, 4)
				ant = p
		M.b(s, _sup(SEC, -0.22, 0.42 if l > 0.0 else PI - 0.42, 3.4, 0.022), Vector3(0.03, 0.028, 0.12), CROMO, 0, 0, 0, false, M.CROMO_C)
	M.t(s, Vector3(0.62, 1.0, 0.62), Vector3(0.80, 1.08, 0.6), 0.012, 0.012, NEGRO, 5)
	M.b(s, Vector3(0.84, 1.1, 0.59), Vector3(0.13, 0.1, 0.05), NEGRO)
	M.t(s, Vector3(-0.62, 1.0, 0.62), Vector3(-0.78, 1.1, 0.6), 0.02, 0.02, CINTA, 5)
	M.t(s, Vector3(-0.84, 1.13, 0.6), Vector3(-0.84, 1.13, 0.575), 0.12, 0.12, Color(0.95, 0.5, 0.65), 14, M.PLASTICO, M.PLASTICO)
	M.t(s, Vector3(-0.84, 1.13, 0.576), Vector3(-0.84, 1.13, 0.570), 0.1, 0.1, Color(0.75, 0.86, 0.92), 14, M.CROMO_C, M.CROMO_C)
	# lunas: parabrisas rajado, ventanilla de plástico con cinta, y las de atrás
	_chapa(s, CAB, 3.2, 0.36, 0.84, PI * 0.16, PI * 0.84, CRISTAL, M.VIDRIO, 0.014, 6, 12)
	var gol := _sup(CAB, 0.58, PI * 0.36, 3.2, 0.02)
	for k in 9:
		var a := TAU * k / 9.0 + 0.2
		var fin := _sup(CAB, clampf(0.58 + cos(a) * 0.17, 0.38, 0.82), PI * 0.36 + sin(a) * 0.42, 3.2, 0.02)
		M.t(s, gol, fin, 0.005, 0.003, Color(0.88, 0.93, 0.95), 3, M.LISA)
		var a2 := TAU * (k + 1) / 9.0 + 0.2
		M.t(s, gol.lerp(fin, 0.5), gol.lerp(_sup(CAB, clampf(0.58 + cos(a2) * 0.17, 0.38, 0.82), PI * 0.36 + sin(a2) * 0.42, 3.2, 0.02), 0.5), 0.004, 0.004, Color(0.88, 0.93, 0.95), 3, M.LISA)
	for l in [1.0, -1.0]:
		var q := func(a: float) -> float: return a if l > 0.0 else PI - a
		_chapa(s, CAB, 3.2, -0.30, 0.36, q.call(-0.12), q.call(0.72), CRISTAL, M.VIDRIO, 0.014, 4, 6)
		_chapa(s, CAB, 3.2, -1.18, -0.42, q.call(-0.12), q.call(0.72), Color(0.72, 0.80, 0.82) if l > 0.0 else CRISTAL, M.PLASTICO if l > 0.0 else M.VIDRIO, 0.014, 4, 6)
		if l > 0.0:
			# la bolsa de basura de la ventanilla, pegada por las cuatro esquinas
			for w in [[-1.18, 0.3, 0.1, 0.95], [-0.42, 0.3, 0.1, 0.95], [-0.8, 0.72, 0.86, 0.1], [-0.8, -0.12, 0.86, 0.1]]:
				_cinta(s, CAB, 3.2, w[0], w[1], w[2], w[3], 0.03)
	_chapa(s, CAB, 3.2, -1.545, -1.36, PI * 0.2, PI * 0.8, CRISTAL, M.VIDRIO, 0.016, 4, 10)
	# faros: uno con aro torcido y otro colgando del cable
	M.t(s, Vector3(0.44, 0.70, 1.50), Vector3(0.45, 0.70, 1.70), 0.115, 0.112, CROMO, 14, M.CROMO_C, M.CROMO_C)
	M.t(s, Vector3(0.45, 0.70, 1.695), Vector3(0.45, 0.70, 1.72), 0.095, 0.08, M.C_FARO, 14, M.FARO_R, M.FARO_R)
	M.t(s, Vector3(-0.44, 0.70, 1.5), Vector3(-0.44, 0.70, 1.66), 0.11, 0.11, NEGRO, 14, M.PLASTICO, M.PLASTICO)
	M.t(s, Vector3(-0.44, 0.68, 1.66), Vector3(-0.47, 0.52, 1.80), 0.012, 0.012, Color(0.85, 0.12, 0.1), 5)
	M.t(s, Vector3(-0.42, 0.70, 1.66), Vector3(-0.45, 0.53, 1.79), 0.012, 0.012, Color(0.15, 0.4, 0.8), 5)
	M.t(s, Vector3(-0.46, 0.50, 1.77), Vector3(-0.50, 0.42, 1.87), 0.09, 0.105, CROMO, 14, M.CROMO_C, M.CROMO_C)
	M.t(s, Vector3(-0.50, 0.42, 1.868), Vector3(-0.505, 0.412, 1.882), 0.09, 0.075, M.C_FARO, 14, M.FARO_R, M.FARO_R)
	# rejilla con dientes de menos y parachoques atado con cuerda
	M.b(s, Vector3(0, 0.66, 1.655), Vector3(0.56, 0.16, 0.08), NEGRO)
	for k in 9:
		if k not in [2, 3, 6]:
			M.co(s, Vector3(-0.24 + k * 0.06, 0.66, 1.70), Vector3(0.012, 0, 0), Vector3(0.012 if k == 5 else 0.0, 0.075, 0), Vector3(0, 0, 0.012), CROMO, M.CROMO_C)
	M.co(s, Vector3(0.02, 0.415, 1.74), Vector3(0.70, 0.075, 0), Vector3(-0.005, 0.045, 0), Vector3(0, 0, 0.035), CROMO, M.CROMO_C)
	M.t(s, Vector3(-0.55, 0.33, 1.78), Vector3(-0.5, 0.6, 1.66), 0.014, 0.014, Color(0.85, 0.72, 0.45), 5, M.LONA)
	M.t(s, Vector3(-0.5, 0.33, 1.78), Vector3(-0.56, 0.6, 1.66), 0.014, 0.014, Color(0.85, 0.72, 0.45), 5, M.LONA)
	s.cuad(Vector3(-0.19, 0.27, 1.76), Vector3(0.18, 0.33, 1.76), Vector3(0.165, 0.43, 1.765), Vector3(-0.205, 0.37, 1.765), Color.WHITE, M.matricula(5), Vector3(0, 0, 1))
	M.co(s, Vector3(0, 0.43, -1.76), Vector3(0.68, -0.03, 0), Vector3(0, 0.045, 0), Vector3(0, 0, 0.03), CROMO, M.CROMO_C)
	for l in [-1.0, 1.0]:
		M.b(s, Vector3(l * 0.52, 0.72, -1.665), Vector3(0.12, 0.2, 0.05), M.C_ROJO if l > 0.0 else Color(0.95, 0.45, 0.1), 0, 0, 0, false, M.PILOTO_V)
	# escape colgando de un alambre
	M.t(s, Vector3(0.36, 0.30, -1.2), Vector3(0.40, 0.20, -1.86), 0.038, 0.045, Color(0.45, 0.3, 0.22), 8, M.OXIDO, M.PLASTICO)
	M.t(s, Vector3(0.39, 0.23, -1.62), Vector3(0.36, 0.45, -1.62), 0.007, 0.007, CROMO, 4)
	_trastos(s)
	_bici(s, Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.RIGHT, 0.06), Vector3(0.02, 0.96, -1.98)))
	# los hierros de la bici y el pulpo que la sujeta
	for x in [-0.32, 0.32]:
		M.t(s, Vector3(x, 0.62, -1.66), Vector3(x, 0.78, -1.98), 0.02, 0.02, NEGRO, 6)
		M.t(s, Vector3(x, 0.78, -1.98), Vector3(x * 0.9, 1.35, -1.60), 0.014, 0.014, Color(0.9, 0.2, 0.15), 5, M.LONA)
	info["radio"] = r
	info["techo"] = 1.6
	info["alto_real"] = 2.75
	info["capo"] = 0.95
	info["ruedas"] = [Vector3(0.68, r, 1.08), Vector3(-0.68, r, 1.08), Vector3(0.68, r, -1.08), Vector3(-0.68, r, -1.08)]
	info["escapes"] = [Vector3(0.40, 0.20, -1.9), Vector3(0.1, 0.98, 1.3)]
	info["ancho_rueda"] = 0.17
	info["largo"] = 3.7
	info["ancho"] = 1.58
	info["bidones"] = Vector3(0, 1.0, -1.7)


## Caja de cartón con sus solapas y la cinta
static func _caja(s: RefCounted, c: Vector3, t: Vector3, g: float, abierta := false) -> void:
	var b := Basis(Vector3.UP, g)
	M.co(s, c, b.x * t.x * 0.5, b.y * t.y * 0.5, b.z * t.z * 0.5, CARTON, M.CARTON)
	M.co(s, c, b.x * (t.x * 0.5 + 0.004), b.y * (t.y * 0.5 + 0.004), b.z * 0.03, Color(0.86, 0.72, 0.45), M.LISA)
	if abierta:
		for l in [-1.0, 1.0]:
			M.co(s, c + b.y * (t.y * 0.5 + 0.05) + b.x * l * (t.x * 0.5 + 0.045), b.x * 0.055 + b.y * 0.045 * l * -1.0, (b.y * 0.006), b.z * t.z * 0.48, CARTON * 0.92, M.CARTON)


static func _trastos(s: RefCounted) -> void:
	# baca
	for l in [-1.0, 1.0]:
		M.t(s, Vector3(l * 0.60, BACA, 0.34), Vector3(l * 0.60, BACA, -1.30), 0.018, 0.018, Color(0.5, 0.36, 0.28), 6, M.OXIDO)
		for z in [0.25, -0.5, -1.2]:
			M.t(s, Vector3(l * 0.60, BACA, z), Vector3(l * 0.57, 1.44, z), 0.014, 0.014, NEGRO, 5)
	for k in 6:
		M.t(s, Vector3(-0.6, BACA, 0.3 - k * 0.31), Vector3(0.6, BACA, 0.3 - k * 0.31), 0.013, 0.013, Color(0.5, 0.36, 0.28), 5, M.OXIDO)
	var y := BACA + 0.02
	# colchón de rayas doblado, cajas, maleta, tele vieja, silla de plástico y alfombra enrollada
	M.redonda(s, Vector3(0, y + 0.08, -0.48), Vector3(1.18, 0.16, 1.62), 0.07, Color(0.80, 0.80, 0.74), [M.LONA, M.LONA, M.LONA, M.LONA])
	y += 0.16
	_caja(s, Vector3(0.28, y + 0.19, -0.02), Vector3(0.52, 0.38, 0.46), 0.08)
	_caja(s, Vector3(-0.30, y + 0.16, -0.06), Vector3(0.48, 0.32, 0.5), -0.12, true)
	_caja(s, Vector3(0.22, y + 0.24, -0.62), Vector3(0.60, 0.48, 0.52), 0.05)
	_caja(s, Vector3(0.18, y + 0.62, -0.60), Vector3(0.40, 0.28, 0.38), -0.3)
	M.redonda(s, Vector3(-0.34, y + 0.15, -0.66), Vector3(0.42, 0.3, 0.6), 0.05, Color(0.56, 0.2, 0.14), [M.CUERO, M.CUERO, M.CUERO, M.CUERO])
	for z in [-0.82, -0.5]:
		M.b(s, Vector3(-0.34, y + 0.15, z), Vector3(0.43, 0.31, 0.035), Color(0.9, 0.7, 0.3), 0, 0, 0, false, M.METAL)
	# tele de tubo con sus cuernos
	M.redonda(s, Vector3(-0.30, y + 0.50, -0.72), Vector3(0.46, 0.36, 0.36), 0.04, Color(0.45, 0.28, 0.17), [M.MADERA, M.MADERA, M.MADERA, M.MADERA])
	M.redonda(s, Vector3(-0.34, y + 0.51, -0.545), Vector3(0.3, 0.26, 0.05), 0.02, Color(0.28, 0.34, 0.32), [M.VIDRIO, M.VIDRIO, M.VIDRIO, M.VIDRIO])
	for q in [-0.15, 0.16]:
		M.t(s, Vector3(-0.30, y + 0.68, -0.76), Vector3(-0.30 + q, y + 1.02, -0.80), 0.007, 0.005, CROMO, 4, M.CROMO_C)
	# silla de plástico patas arriba, atrás
	var sc := Vector3(0.02, y + 0.10, -1.08)
	M.redonda(s, sc + Vector3(0, 0.06, 0), Vector3(0.46, 0.05, 0.44), 0.02, Color(0.95, 0.95, 0.93))
	for q in [Vector3(-0.19, 0, -0.18), Vector3(0.19, 0, -0.18), Vector3(-0.19, 0, 0.18), Vector3(0.19, 0, 0.18)]:
		M.t(s, sc + q + Vector3(0, 0.08, 0), sc + q * 1.15 + Vector3(0, 0.48, 0), 0.024, 0.018, Color(0.95, 0.95, 0.93), 6)
	M.t(s, Vector3(0.62, y + 0.02, 0.2), Vector3(0.62, y + 0.04, -1.25), 0.085, 0.085, Color(0.7, 0.18, 0.16), 12, M.CORTINA, M.CORTINA)
	# un oso de peluche asomado a la caja abierta, y un cazo colgando
	M.bola(s, Vector3(-0.30, y + 0.42, -0.02), Vector3(0.1, 0.1, 0.09), Color(0.72, 0.5, 0.3), 10, M.CUERO)
	for l in [-1.0, 1.0]:
		M.bola(s, Vector3(-0.30 + l * 0.075, y + 0.505, -0.02), Vector3(0.036, 0.036, 0.022), Color(0.72, 0.5, 0.3), 7, M.CUERO)
		M.bola(s, Vector3(-0.30 + l * 0.034, y + 0.44, 0.066), Vector3(0.012, 0.012, 0.01), NEGRO, 5)
	M.bola(s, Vector3(-0.30, y + 0.40, 0.072), Vector3(0.04, 0.03, 0.03), Color(0.92, 0.78, 0.58), 7, M.CUERO)
	M.t(s, Vector3(-0.66, 1.52, -0.98), Vector3(-0.66, 1.40, -0.98), 0.075, 0.09, Color(0.75, 0.76, 0.78), 12, M.METAL, M.METAL)
	M.t(s, Vector3(-0.66, 1.5, -0.98), Vector3(-0.63, BACA, -0.98), 0.01, 0.01, NEGRO, 4)
	# patas del vigía, colgando de la caja de arriba
	var pel := Color(0.52, 0.49, 0.46)
	for l in [-1.0, 1.0]:
		M.t(s, Vector3(0.18 + l * 0.07, y + 0.80, -0.54), Vector3(0.18 + l * 0.10, y + 0.80, -0.36), 0.062, 0.05, pel, 8, M.CUERO, M.CUERO)
		M.t(s, Vector3(0.18 + l * 0.10, y + 0.81, -0.37), Vector3(0.18 + l * 0.10, y + 0.66, -0.35), 0.048, 0.038, pel, 8, M.CUERO, M.CUERO)
		M.bola(s, Vector3(0.18 + l * 0.10, y + 0.64, -0.32), Vector3(0.042, 0.032, 0.075), NEGRO, 8, M.CUERO)
	# cuerdas por encima de todo
	for z in [-0.1, -0.62]:
		var ant := Vector3(0.61, BACA, z)
		for p: Vector3 in [Vector3(0.56, y + 0.38, z), Vector3(0.40, y + (0.42 if z > -0.3 else 0.78), z), Vector3(-0.08, y + (0.36 if z > -0.3 else 0.76), z), Vector3(-0.5, y + (0.35 if z > -0.3 else 0.70), z), Vector3(-0.58, y + 0.2, z), Vector3(-0.61, BACA, z)]:
			M.t(s, ant, p, 0.011, 0.011, Color(0.86, 0.74, 0.46), 4, M.LONA)
			ant = p


## Bici de segunda mano (mira a +z, el cero entre los dos ejes)
static func _bici(s: RefCounted, t: Transform3D) -> void:
	var tub := func(a: Vector3, b: Vector3, r: float, col: Color, k := Rect2()) -> void:
		M.t(s, t * a, t * b, r, r, col, 6, k)
	var ROJ := Color(0.82, 0.16, 0.12)
	for z in [-0.52, 0.52]:
		var c := Vector3(0, 0, z)
		var n := 16
		for i in n:
			var a := TAU * i / n
			var b := TAU * (i + 1) / n
			tub.call(c + Vector3(0, cos(a), sin(a)) * 0.33, c + Vector3(0, cos(b), sin(b)) * 0.33, 0.018, NEGRO)
			if i % 2 == 0:
				tub.call(c, c + Vector3(0, cos(a), sin(a)) * 0.32, 0.004, CROMO)
		tub.call(c - Vector3(0.05, 0, 0), c + Vector3(0.05, 0, 0), 0.03, CROMO, M.CROMO_C)
	var pe := Vector3(0, -0.04, -0.06)
	var si := Vector3(0, 0.46, -0.20)
	var ma := Vector3(0, 0.50, 0.36)
	for q in [[pe, si], [pe, ma - Vector3(0, 0.08, -0.02)], [si - Vector3(0, 0.04, 0), ma], [pe, Vector3(0, 0, -0.52)], [si, Vector3(0, 0, -0.52)], [ma, Vector3(0, 0, 0.52)]]:
		tub.call(q[0], q[1], 0.019, ROJ, M.ESMALTE)
	tub.call(si, si + Vector3(0, 0.1, -0.03), 0.014, CROMO, M.CROMO_C)
	M.co(s, t * (si + Vector3(0, 0.12, -0.03)), t.basis * Vector3(0.06, 0, 0), t.basis * Vector3(0, 0.022, 0), t.basis * Vector3(0, 0, 0.12), Color(0.35, 0.2, 0.13), M.CUERO)
	tub.call(ma, ma + Vector3(0, 0.12, -0.03), 0.014, CROMO, M.CROMO_C)
	tub.call(ma + Vector3(-0.24, 0.13, -0.08), ma + Vector3(0.24, 0.13, -0.08), 0.013, CROMO, M.CROMO_C)
	for l in [-1.0, 1.0]:
		tub.call(ma + Vector3(l * 0.24, 0.13, -0.08), ma + Vector3(l * 0.26, 0.13, -0.18), 0.018, NEGRO)
		tub.call(pe, pe + Vector3(l * 0.07, -0.12 * l, 0.06 * l), 0.011, CROMO)
		M.co(s, t * (pe + Vector3(l * 0.12, -0.12 * l, 0.06 * l)), t.basis * Vector3(0.045, 0, 0), t.basis * Vector3(0, 0.01, 0), t.basis * Vector3(0, 0, 0.035), NEGRO, M.PLASTICO)
	M.t(s, t * (pe + Vector3(0.04, 0, 0)), t * (pe + Vector3(0.05, 0, 0)), 0.085, 0.085, CROMO, 12, M.CROMO_C, M.CROMO_C)
	# cesta de mimbre delante
	M.co(s, t * (ma + Vector3(0, 0.02, 0.2)), t.basis * Vector3(0.15, 0, 0), t.basis * Vector3(0, 0.1, 0), t.basis * Vector3(0, 0, 0.11), Color(0.85, 0.66, 0.4), M.BARQUILLO)


# ------------------------------------------------------------------ los mapaches

static func _garrafa(s: RefCounted) -> void:
	M.redonda(s, Vector3(0, -0.22, 0), Vector3(0.3, 0.36, 0.16), 0.04, Color(0.86, 0.12, 0.08), [M.ESMALTE, M.ESMALTE, M.ESMALTE, M.ESMALTE])
	M.t(s, Vector3(-0.09, -0.02, 0), Vector3(0.09, -0.02, 0), 0.018, 0.018, Color(0.7, 0.08, 0.06), 6)
	for x in [-0.09, 0.09]:
		M.t(s, Vector3(x, -0.02, 0), Vector3(x, -0.06, 0), 0.018, 0.018, Color(0.7, 0.08, 0.06), 6)
	M.t(s, Vector3(0.13, -0.06, 0), Vector3(0.2, 0.03, 0), 0.026, 0.022, NEGRO, 8)


static func _rueda(s: RefCounted) -> void:
	M.rueda(s, Vector3(0, -0.32, 0), Vector3(1, 0, 0), 0.36, 0.24, 2, M.BANDA_TACOS, 14)


static func _prismaticos(s: RefCounted) -> void:
	for x in [-0.045, 0.045]:
		M.t(s, Vector3(x, 0, -0.05), Vector3(x, 0, 0.09), 0.036, 0.046, NEGRO, 10, M.PLASTICO)
		M.t(s, Vector3(x, 0, 0.09), Vector3(x, 0, 0.094), 0.04, 0.04, Color(0.3, 0.6, 0.85), 10, M.CROMO_C, M.CROMO_C)
	M.b(s, Vector3(0, 0, 0.01), Vector3(0.05, 0.03, 0.06), Color(0.25, 0.25, 0.27))


static func partes(pon: Callable, r: Array) -> void:
	var mf := Fig.material()
	for k in 3:
		var t := cuerpo_de(k, 0.0, 0.0, 0.0)
		r.append({"id": "map_%d" % k, "m": Fig.malla("map_busto"), "mat": mf, "t": t})
		for l in ["i", "d"]:
			r.append({"id": "garra_%d_%s" % [k, l], "m": Fig.malla("map_brazo"), "mat": mf, "t": _brazo(t, 1.0 if l == "i" else -1.0, Vector3(0.1, -0.9, 0.3), 1.0)})
	r.append({"id": "cola", "m": Fig.malla("map_cola"), "mat": mf, "t": Transform3D(Basis(), SITIOS[2] + Vector3(0, -0.05, -0.14))})
	pon.call("prisma", Transform3D(Basis(), SITIOS[2] + Vector3(0, 0.44, 0.3)), _prismaticos)
	for k in 2:
		pon.call("lata_%d" % k, Transform3D(Basis.from_scale(Vector3.ONE * 0.01), SITIOS[k]), _garrafa)
		pon.call("goma_%d" % k, Transform3D(Basis.from_scale(Vector3.ONE * 0.01), SITIOS[k]), _rueda)


## Los de las ventanillas miran hacia fuera, echados sobre la puerta; el de arriba va sentado en las cajas
static func cuerpo_de(k: int, gira: float, sale: float, bote: float) -> Transform3D:
	if k == 2:
		return Transform3D(Basis(Vector3.UP, gira) * Basis(Vector3.RIGHT, 0.05), (SITIOS[2] as Vector3) + Vector3(0, bote, 0))
	var l := 1.0 if k == 0 else -1.0
	var b := Basis(Vector3.UP, l * PI * 0.5 + gira) * Basis(Vector3.RIGHT, 0.32 + 0.35 * sale)
	return Transform3D(b, (SITIOS[k] as Vector3) + Vector3(l * (0.03 + 0.16 * sale), bote + 0.02, 0))


## Brazo desde el hombro hacia `dir` (en ejes del mapache), estirado `est` veces
static func _brazo(t: Transform3D, l: float, dir: Vector3, est: float) -> Transform3D:
	var y := -dir.normalized()
	var z := Vector3(0, 0, 1) - y * y.z
	if z.length() < 0.25:
		z = Vector3(0, 1, 0) - y * y.y
	z = z.normalized()
	var g := 1.0 + 0.6 * clampf(est - 1.0, 0.0, 1.0)          # estirado engorda un poco, para que se vea
	return t * Transform3D(Basis(y.cross(z) * g, y * est, z * g), Vector3(l * 0.135, 0.235, 0.0))


const DURA := 0.95            # lo que tarda un robo
## d = Andante. c.robo_t = lo que hace del último robo · c.robo_l = qué mapache (0 izquierda, 1 derecha) · c.robo_que = 0 gasolina, 1 rueda · c.robo_o = a quién
static func mueve(d: RefCounted, c: CocheSim, dt: float) -> void:
	var t: float = d._t
	var sube := Vector3(0, float(d.info.get("sube", 0.0)), 0)
	var v := clampf(absf(c.vf) / 25.0, 0.0, 1.0) if c != null else 0.0
	for k in 3:
		var u := -1.0
		var meta := Vector3.ZERO
		if c != null and k < 2 and c.robo_t < DURA and c.robo_l == k and c.robo_o != null:
			u = c.robo_t / DURA
			meta = c.base.inverse() * ((c.robo_o as CocheSim).pos + Vector3(0, 0.7, 0) - c.pos) - sube
		elif c == null and k < 2 and fmod(t + k * 2.0, 4.0) < DURA:          # en el taller, de muestra
			u = fmod(t + k * 2.0, 4.0) / DURA
			meta = Vector3((2.0 if k == 0 else -2.0), 0.9, 0.3)
		var est := sin(PI * clampf(u, 0.0, 1.0)) if u >= 0.0 else 0.0
		var bote := 0.02 * sin(t * 5.0 + k * 2.0) + 0.035 * absf(sin(t * 9.0 + k)) * v
		var mira := 0.45 * sin(t * 0.8 + k * 2.1)
		if k == 2 and c != null and c.robo_t < 2.0 and c.robo_o != null:
			mira = 0.0
			bote += 0.10 * absf(sin(t * 12.0))          # salta de alegría
		if u >= 0.0:
			mira = 0.0
		var x := Transform3D(Basis(), sube) * cuerpo_de(k, mira, est, bote)
		(d.p["map_%d" % k] as Node3D).transform = x
		for l in ["i", "d"]:
			var sg := 1.0 if l == "i" else -1.0
			var dir := Vector3(sg * 0.35, -0.75, 0.5) if k < 2 else Vector3(-sg * 0.15, 0.62, 0.80)
			var largo := 1.0
			var coge = k < 2 and l == "d" and u >= 0.0
			if coge:
				# el brazo se estira como un chicle hasta el otro coche
				var h := x * Vector3(sg * 0.135, 0.235, 0.0)
				var q := x.basis.inverse() * (meta - h)
				dir = dir.lerp(q.normalized(), smoothstep(0.0, 0.25, est))
				largo = lerpf(1.0, clampf(q.length() / LARGO_BRAZO, 1.0, 12.0), est)
			elif k == 2 and mira == 0.0 and c != null and c.robo_t < 2.0 and c.robo_o != null:
				dir = Vector3(sg * 0.4, 0.9, 0.1 + 0.4 * sin(t * 14.0))
			var b := _brazo(x, sg, dir, largo)
			(d.p["garra_%d_%s" % [k, l]] as Node3D).transform = b
			if k < 2 and l == "d":
				var que := (c.robo_que if c != null else k)
				for w in ["lata", "goma"]:
					var n: Node3D = d.p["%s_%d" % [w, k]]
					n.visible = u > 0.48 and (que == 0) == (w == "lata")
					if n.visible:
						n.transform = Transform3D(Basis(Vector3.UP, t * 4.0).scaled(Vector3.ONE * 1.5), b * Vector3(0, -LARGO_BRAZO * 0.95, 0))
	var pr: Node3D = d.p["prisma"]
	var x2: Transform3D = (d.p["map_2"] as Node3D).transform
	pr.transform = x2 * Transform3D(Basis(), Vector3(0, 0.43, 0.27))
	(d.p["cola"] as Node3D).transform = x2 * Transform3D(Basis(Vector3.UP, 0.5 * sin(t * 2.6)) * Basis(Vector3.RIGHT, -0.25 + 0.2 * sin(t * 1.9)), Vector3(0, -0.05, -0.11))
