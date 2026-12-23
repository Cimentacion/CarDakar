extends RefCounted
## El papamóvil: todoterreno blanco con la cabina de cristal y un papa inventado (barba blanca) que saluda a todo el mundo.
## A quien mira de cerca lo deja clavado (lo decide Gentes.gd); aquí, el modelo y cómo se mueve.

const M := preload("res://scripts/Malla.gd")
const Fig := preload("res://scripts/Figuras.gd")
const BLANCO := Color(0.93, 0.93, 0.915)
const MARFIL := Color(0.97, 0.93, 0.82)
const ORO := Color(0.98, 0.78, 0.3)
const NEGRO := Color(0.06, 0.06, 0.07)
const LUNA := Color(0.07, 0.09, 0.11)
const CROMO := Color(0.9, 0.91, 0.93)
const GRANATE := Color(0.62, 0.07, 0.12)
const PISO := 1.30
const PAPA := Vector3(0, PISO + 0.66, -1.02)          # la cintura
const HOMBRO := Vector3(0.20, 0.40, -0.01)
const TECHO := 3.13
const Z0 := -0.12
const Z1 := -2.36
const HW := 0.86
const SEC := [[-2.672, 0.86, 0.02, 0.01], [-2.66, 0.86, 0.74, 0.20], [-2.60, 0.87, 0.86, 0.33], [-2.3, 0.88, 0.93, 0.39], [-1.0, 0.89, 0.95, 0.40], [0.3, 0.89, 0.95, 0.40], [1.0, 0.88, 0.94, 0.38], [1.5, 0.86, 0.92, 0.345],
	[2.1, 0.835, 0.89, 0.315], [2.42, 0.81, 0.83, 0.275], [2.58, 0.79, 0.72, 0.22], [2.63, 0.78, 0.5, 0.12], [2.64, 0.78, 0.02, 0.01]]


static func _px(z: float, y: float, e := 4.4) -> float:
	for j in SEC.size() - 1:
		if z >= float(SEC[j][0]) and z <= float(SEC[j + 1][0]):
			var u := (z - float(SEC[j][0])) / (float(SEC[j + 1][0]) - float(SEC[j][0]))
			var yc := lerpf(SEC[j][1], SEC[j + 1][1], u)
			var v := clampf(absf(y - yc) / lerpf(SEC[j][3], SEC[j + 1][3], u), 0.0, 0.999)
			return lerpf(SEC[j][2], SEC[j + 1][2], u) * pow(1.0 - pow(v, e), 1.0 / e)
	return 0.9


static func _sup(sec: Array, z: float, a: float, e: float, sale := 0.0) -> Vector3:
	# las secciones pueden ir de más a menos z
	var j := 0
	var baja := float(sec[0][0]) > float(sec[-1][0])
	while j < sec.size() - 2 and (z < float(sec[j + 1][0]) if baja else z > float(sec[j + 1][0])):
		j += 1
	var u := clampf((z - float(sec[j][0])) / (float(sec[j + 1][0]) - float(sec[j][0])), 0.0, 1.0)
	var c := cos(a)
	var q := sin(a)
	return Vector3(signf(c) * pow(absf(c), 2.0 / e) * (lerpf(sec[j][2], sec[j + 1][2], u) + sale), lerpf(sec[j][1], sec[j + 1][1], u) + signf(q) * pow(absf(q), 2.0 / e) * (lerpf(sec[j][3], sec[j + 1][3], u) + sale), z)


static func _luna(s: RefCounted, sec: Array, e: float, z0: float, z1: float, a0: float, a1: float, sale: float, nz: int, na: int) -> void:
	var pp := PackedVector3Array()
	var tt := PackedVector2Array()
	for j in nz + 1:
		for i in na + 1:
			pp.push_back(_sup(sec, lerpf(z0, z1, float(j) / nz), lerpf(a0, a1, float(i) / na), e, sale))
			tt.push_back(M.uv(M.VIDRIO, float(i) / na, float(j) / nz))
	s.piel(pp, tt, na + 1, nz + 1, LUNA, _sup(sec, (z0 + z1) * 0.5, (a0 + a1) * 0.5, e) - Vector3(0, 1.2, (z0 + z1) * 0.5 - (0.3 if absf(a1 - a0) > 1.5 else 0.0)))


static func cuerpo(s: RefCounted, info: Dictionary) -> void:
	var r := 0.42
	var B: GDScript = load("res://scripts/Bichos.gd")
	B.casco(s, SEC, BLANCO, M.ESMALTE, 28, 4.4)
	# bajos, pasos de rueda y aletines
	M.b(s, Vector3(0, 0.5, -0.05), Vector3(1.5, 0.2, 4.7), NEGRO)
	for l in [-1.0, 1.0]:
		for z in [1.6, -1.6]:
			M.t(s, Vector3(l * 0.6, r + 0.03, z), Vector3(l * (_px(z, 0.8) + 0.004), r + 0.03, z), 0.53, 0.53, NEGRO, 18, M.PLASTICO, M.PLASTICO)
			for k in 9:
				var a := PI * k / 9.0
				var b := PI * (k + 1) / 9.0
				var c := (a + b) * 0.5
				M.co(s, Vector3(l * (_px(z, 0.85) + 0.02), r + 0.03 + sin(c) * 0.545, z + cos(c) * 0.545), Vector3(0.05, 0, 0), Vector3(0, -sin(c), -cos(c)) * 0.03, Vector3(0, cos(c), -sin(c)) * 0.1, BLANCO, M.ESMALTE)
		# estribo, tiradores, junquillo dorado y la franja del color del coche
		M.t(s, Vector3(l * 0.98, 0.44, 0.98), Vector3(l * 0.98, 0.44, -0.98), 0.05, 0.05, CROMO, 10, M.CROMO_C)
		for z in [0.85, -0.85]:
			M.t(s, Vector3(l * 0.98, 0.44, z), Vector3(l * 0.7, 0.52, z), 0.03, 0.03, CROMO, 6, M.CROMO_C)
		for q in [[-2.42, -1.0], [-1.0, 0.3], [0.3, 1.4], [1.4, 2.3]]:
			for f in [[1.03, 0.012, ORO, M.CROMO_C], [0.985, 0.022, M.PINTA, M.PANEL]]:
				var a := Vector3(l * (_px(q[0], f[0]) + 0.004), f[0], q[0])
				var b := Vector3(l * (_px(q[1], f[0]) + 0.004), f[0], q[1])
				M.co(s, (a + b) * 0.5, Vector3(0.008, 0, 0), Vector3(0, f[1], 0), (b - a) * 0.5, f[2], f[3])
		for z in [0.98, 0.02, -0.62]:
			var ant := Vector3(l * (_px(z, 1.2) + 0.003), 1.2, z)
			for y in [1.0, 0.75, 0.55]:
				var p := Vector3(l * (_px(z, y) + 0.003), y, z)
				M.t(s, ant, p, 0.005, 0.005, Color(0.5, 0.5, 0.5), 4)
				ant = p
		M.b(s, Vector3(l * (_px(0.2, 0.92) + 0.015), 0.92, 0.18), Vector3(0.03, 0.035, 0.18), CROMO, 0, 0, 0, false, M.CROMO_C)
		# escudo de la puerta: dos llaves cruzadas inventadas, en oro
		var cx = l * (_px(0.5, 0.78) + 0.006)
		M.t(s, Vector3(cx - l * 0.006, 0.76, 0.5), Vector3(cx + l * 0.006, 0.76, 0.5), 0.135, 0.13, ORO, 20, M.CROMO_C, M.CROMO_C)
		M.t(s, Vector3(cx + l * 0.006, 0.76, 0.5), Vector3(cx + l * 0.011, 0.76, 0.5), 0.112, 0.112, GRANATE, 20, M.ESMALTE, M.ESMALTE)
		for f in [-1.0, 1.0]:
			M.co(s, Vector3(cx + l * 0.013, 0.76, 0.5), Vector3(0.003, 0, 0), Vector3(0, 0.075, 0.05 * f), Vector3(0, -0.006 * f, 0.009), ORO, M.CROMO_C)
			M.t(s, Vector3(cx + l * 0.012, 0.825, 0.5 + 0.045 * f), Vector3(cx + l * 0.017, 0.825, 0.5 + 0.045 * f), 0.026, 0.026, ORO, 8, M.CROMO_C, M.CROMO_C)
		# faros redondos con aro, intermitentes, pilotos
		M.t(s, Vector3(l * 0.62, 0.86, 2.42), Vector3(l * 0.62, 0.86, 2.60), 0.155, 0.15, CROMO, 18, M.CROMO_C, M.CROMO_C)
		M.t(s, Vector3(l * 0.62, 0.86, 2.595), Vector3(l * 0.62, 0.86, 2.625), 0.128, 0.11, M.C_FARO, 18, M.FARO_R, M.FARO_R)
		M.b(s, Vector3(l * 0.62, 0.62, 2.56), Vector3(0.2, 0.06, 0.06), Color(1.0, 0.62, 0.15), 0, 0, 0, false, M.INTERMITENTE)
		M.b(s, Vector3(l * 0.74, 0.88, -2.63), Vector3(0.13, 0.36, 0.05), M.C_ROJO, 0, 0, 0, false, M.PILOTO_V)
	# morro: calandra vertical, parachoques cromados y matrícula
	M.b(s, Vector3(0, 0.84, 2.58), Vector3(0.82, 0.30, 0.10), CROMO, 0, 0, 0, false, M.CROMO_C)
	M.b(s, Vector3(0, 0.84, 2.615), Vector3(0.76, 0.24, 0.05), NEGRO)
	for k in 11:
		M.b(s, Vector3(-0.35 + k * 0.07, 0.84, 2.645), Vector3(0.022, 0.24, 0.02), CROMO, 0, 0, 0, false, M.CROMO_C)
	for z in [2.655, -2.715]:
		var sg := signf(z)
		M.redonda(s, Vector3(0, 0.52, z), Vector3(1.86, 0.17, 0.16), 0.06, CROMO, [M.CROMO_C, M.CROMO_C, M.CROMO_C, M.CROMO_C])
		for x in [-0.6, 0.6]:
			M.b(s, Vector3(x, 0.52, z - sg * 0.12), Vector3(0.12, 0.1, 0.2), NEGRO)
		s.cuad(Vector3(-0.26 * sg, 0.46, z + sg * 0.086), Vector3(0.26 * sg, 0.46, z + sg * 0.086), Vector3(0.26 * sg, 0.59, z + sg * 0.086), Vector3(-0.26 * sg, 0.59, z + sg * 0.086), Color.WHITE, M.matricula(3), Vector3(0, 0, sg))
	M.t(s, Vector3(0.55, 0.36, -2.4), Vector3(0.55, 0.36, -2.86), 0.04, 0.045, CROMO, 10, M.CROMO_C, M.PLASTICO)
	# cabina del chófer
	var cab := [[1.12, 1.2, 0.70, 0.03], [0.98, 1.30, 0.735, 0.13], [0.62, 1.47, 0.735, 0.32], [0.38, 1.52, 0.735, 0.37], [0.0, 1.53, 0.735, 0.38], [-0.14, 1.53, 0.73, 0.38]]
	B.casco(s, cab, BLANCO, M.ESMALTE, 24, 4.2)
	# parabrisas y lunas de los lados, pegados a la chapa
	_luna(s, cab, 4.2, 0.50, 1.07, PI * 0.12, PI * 0.88, 0.008, 6, 10)
	for q in [[0.50, 1.07, PI * 0.12, PI * 0.12], [0.50, 1.07, PI * 0.88, PI * 0.88], [0.50, 0.50, PI * 0.12, PI * 0.88], [1.07, 1.07, PI * 0.12, PI * 0.88]]:
		var ant := _sup(cab, q[0], q[2], 4.2, 0.012)
		for k in 8:
			var u := (k + 1) / 8.0
			var pq := _sup(cab, lerpf(q[0], q[1], u), lerpf(q[2], q[3], u), 4.2, 0.012)
			M.t(s, ant, pq, 0.014, 0.014, NEGRO, 5)
			ant = pq
	for x in [0.62, 0.42]:
		M.t(s, _sup(cab, 1.05, PI * x, 4.2, 0.02), _sup(cab, 0.72, PI * (float(x) - 0.16), 4.2, 0.02), 0.009, 0.006, NEGRO, 4)
	for l in [-1.0, 1.0]:
		_luna(s, cab, 4.2, -0.06, 0.52, 0.0 if l > 0.0 else PI, 0.88 if l > 0.0 else PI - 0.88, 0.008, 4, 4)
		M.redonda(s, Vector3(l * 0.98, 1.38, 0.82), Vector3(0.2, 0.17, 0.1), 0.03, BLANCO)
		M.t(s, Vector3(l * 0.76, 1.28, 0.8), Vector3(l * 0.93, 1.34, 0.82), 0.018, 0.018, NEGRO, 5)
		# banderines blanco y oro en las aletas
		M.t(s, Vector3(l * 0.78, 1.08, 2.02), Vector3(l * 0.78, 1.66, 2.02), 0.012, 0.01, CROMO, 6, M.CROMO_C)
		M.bola(s, Vector3(l * 0.78, 1.68, 2.02), Vector3(0.022, 0.022, 0.022), ORO, 8, M.CROMO_C)
	# plataforma, zócalo y suelo de alfombra
	M.redonda(s, Vector3(0, 1.36, (Z0 + Z1) * 0.5), Vector3(HW * 2.0 + 0.06, 0.62, Z0 - Z1 + 0.06), 0.14, BLANCO, [M.ESMALTE, M.ESMALTE, M.ESMALTE, M.ESMALTE])
	M.b(s, Vector3(0, 1.675, (Z0 + Z1) * 0.5), Vector3(HW * 2.0 - 0.1, 0.02, Z0 - Z1 - 0.1), GRANATE, 0, 0, 0, false, M.CORTINA)
	for l in [-1.0, 1.0]:
		M.b(s, Vector3(l * (HW + 0.033), 1.62, (Z0 + Z1) * 0.5), Vector3(0.012, 0.03, Z0 - Z1 - 0.2), ORO, 0, 0, 0, false, M.CROMO_C)
		M.b(s, Vector3(l * (HW + 0.033), 1.36, (Z0 + Z1) * 0.5), Vector3(0.012, 0.02, Z0 - Z1 - 0.2), ORO, 0, 0, 0, false, M.CROMO_C)
	# armazón de la urna: montantes, travesaños dorados y techo con luz
	for x in [-HW, HW]:
		for z in [Z0, (Z0 + Z1) * 0.5, Z1]:
			M.b(s, Vector3(x, (1.66 + TECHO) * 0.5, z), Vector3(0.05, TECHO - 1.66, 0.05), BLANCO, 0, 0, 0, false, M.ESMALTE)
			M.t(s, Vector3(x * 1.01, 1.7, z), Vector3(x * 1.01, 1.76, z), 0.045, 0.045, ORO, 8, M.CROMO_C)
		M.b(s, Vector3(x, 1.68, (Z0 + Z1) * 0.5), Vector3(0.06, 0.05, Z0 - Z1), BLANCO, 0, 0, 0, false, M.ESMALTE)
	for z in [Z0, Z1]:
		M.b(s, Vector3(0, 1.68, z), Vector3(HW * 2.0, 0.05, 0.06), BLANCO, 0, 0, 0, false, M.ESMALTE)
	M.redonda(s, Vector3(0, TECHO + 0.07, (Z0 + Z1) * 0.5), Vector3(HW * 2.0 + 0.2, 0.15, Z0 - Z1 + 0.24), 0.12, BLANCO, [M.ESMALTE, M.ESMALTE, M.ESMALTE, M.ESMALTE])
	M.b(s, Vector3(0, TECHO + 0.012, (Z0 + Z1) * 0.5), Vector3(HW * 2.0 + 0.215, 0.028, Z0 - Z1 + 0.255), ORO, 0, 0, 0, false, M.CROMO_C)
	for x in [-0.42, 0.42]:
		M.b(s, Vector3(x, TECHO - 0.012, (Z0 + Z1) * 0.5), Vector3(0.12, 0.02, Z0 - Z1 - 0.4), Color(1.0, 0.97, 0.86, 0.75))
	for x in [-0.55, 0.55]:
		M.redonda(s, Vector3(x, TECHO + 0.19, (Z0 + Z1) * 0.5 - 0.25), Vector3(0.42, 0.1, 0.9), 0.04, Color(0.9, 0.9, 0.9), [M.RADIADOR, M.ESMALTE, M.ESMALTE, M.ESMALTE])
	# barandilla dorada y la butaca
	for x in [-0.56, 0.56]:
		M.t(s, Vector3(x, 1.67, -0.5), Vector3(x, 2.05, -0.5), 0.022, 0.022, ORO, 8, M.CROMO_C)
		M.bola(s, Vector3(x, 2.06, -0.5), Vector3(0.035, 0.035, 0.035), ORO, 8, M.CROMO_C)
	M.t(s, Vector3(-0.56, 2.03, -0.5), Vector3(0.56, 2.03, -0.5), 0.022, 0.022, ORO, 8, M.CROMO_C)
	M.b(s, Vector3(0, 1.86, -1.75), Vector3(0.62, 0.14, 0.5), GRANATE, 0, 0, 0, false, M.CORTINA)
	M.b(s, Vector3(0, 1.74, -1.75), Vector3(0.68, 0.14, 0.56), MARFIL, 0, 0, 0, false, M.ESMALTE)
	M.b(s, Vector3(0, 2.28, -2.03), Vector3(0.56, 0.72, 0.07), GRANATE, 0, 0, 0, false, M.CORTINA)
	for x in [-0.33, 0.33]:
		M.b(s, Vector3(x, 2.2, -2.04), Vector3(0.07, 1.02, 0.09), MARFIL, 0, 0, 0, false, M.ESMALTE)
		M.bola(s, Vector3(x, 2.74, -2.04), Vector3(0.05, 0.06, 0.05), ORO, 8, M.CROMO_C)
		M.b(s, Vector3(x, 2.0, -1.75), Vector3(0.08, 0.07, 0.5), MARFIL, 0, 0, 0, false, M.ESMALTE)
	M.b(s, Vector3(0, 2.68, -2.04), Vector3(0.6, 0.09, 0.09), MARFIL, 0, 0, 0, false, M.ESMALTE)
	# escalerilla y asideros de atrás
	for k in 3:
		M.b(s, Vector3(0, 0.78 + k * 0.24, -2.72 + k * 0.03), Vector3(0.5, 0.03, 0.16), CROMO, 0, 0, 0, false, M.DIAMANTE)
	for x in [-0.27, 0.27]:
		M.t(s, Vector3(x, 0.72, -2.75), Vector3(x, 1.5, -2.5), 0.022, 0.022, CROMO, 6, M.CROMO_C)
		M.t(s, Vector3(x * 2.4, 1.15, -2.58), Vector3(x * 2.4, 2.2, -2.42), 0.018, 0.018, ORO, 6, M.CROMO_C)
	info["radio"] = r
	info["techo"] = 1.9
	info["alto_real"] = 3.3
	info["capo"] = 1.2
	info["ruedas"] = [Vector3(0.84, r, 1.6), Vector3(-0.84, r, 1.6), Vector3(0.84, r, -1.6), Vector3(-0.84, r, -1.6)]
	info["escapes"] = [Vector3(0.55, 0.36, -2.9)]
	info["ancho_rueda"] = 0.27
	info["largo"] = 5.45
	info["ancho"] = 2.0
	info["bidones"] = Vector3(0, 1.2, -2.7)


## Los cristales: una sola malla fina con reflejos en diagonal
static func cristales(s: RefCounted) -> void:
	var y0 := 1.70
	var y1 := TECHO
	var c := Color(0.75, 0.9, 1.0)
	for l in [-1.0, 1.0]:
		for q in [[Z0 - 0.03, (Z0 + Z1) * 0.5 + 0.03], [(Z0 + Z1) * 0.5 - 0.03, Z1 + 0.03]]:
			var x = l * HW
			s.cuad(Vector3(x, y0, q[0]), Vector3(x, y0, q[1]), Vector3(x, y1, q[1]), Vector3(x, y1, q[0]), Color(c.r, c.g, c.b, 0.13), M.LISA, Vector3(l, 0, 0))
			for k in [[0.15, 0.14], [0.36, 0.05]]:
				var a := lerpf(q[0], q[1], k[0])
				var b := lerpf(q[0], q[1], float(k[0]) + float(k[1]))
				var d := (float(q[1]) - float(q[0])) * 0.42
				s.cuad(Vector3(x + l * 0.004, y0, a), Vector3(x + l * 0.004, y0, b), Vector3(x + l * 0.004, y1, b + d), Vector3(x + l * 0.004, y1, a + d), Color(1, 1, 1, 0.2), M.LISA, Vector3(l, 0, 0))
	for z in [Z0, Z1]:
		var f := 1.0 if z == Z0 else -1.0
		s.cuad(Vector3(-HW, y0, z), Vector3(HW, y0, z), Vector3(HW, y1, z), Vector3(-HW, y1, z), Color(c.r, c.g, c.b, 0.13), M.LISA, Vector3(0, 0, f))
		s.cuad(Vector3(-0.7, y0, z + f * 0.004), Vector3(-0.4, y0, z + f * 0.004), Vector3(0.1, y1, z + f * 0.004), Vector3(-0.2, y1, z + f * 0.004), Color(1, 1, 1, 0.18), M.LISA, Vector3(0, 0, f))


static var _mat_c: StandardMaterial3D
static func material_cristal() -> StandardMaterial3D:
	if _mat_c == null:
		_mat_c = StandardMaterial3D.new()
		_mat_c.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat_c.vertex_color_use_as_albedo = true
		_mat_c.roughness = 0.08
		_mat_c.metallic_specular = 0.8
		_mat_c.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _mat_c


static func _bandera(s: RefCounted) -> void:
	var n := 8
	for i in n:
		var a := i / float(n)
		var b := (i + 1) / float(n)
		var xa := 0.035 * sin(a * 7.0) * a
		var xb := 0.035 * sin(b * 7.0) * b
		var col := ORO if i < n / 2 else Color(0.98, 0.98, 0.96)
		for f in [1.0, -1.0]:
			s.cuad(Vector3(xa, 0, -a * 0.42), Vector3(xb, 0, -b * 0.42), Vector3(xb, 0.26, -b * 0.42), Vector3(xa, 0.26, -a * 0.42), col, M.LISA, Vector3(f, 0, 0))


static func partes(pon: Callable, r: Array) -> void:
	var mf := Fig.material()
	r.append({"id": "papa", "m": Fig.malla("papa_busto"), "mat": mf, "t": Transform3D(Basis(), PAPA)})
	for l in ["i", "d"]:
		var q := brazos(1.0 if l == "i" else -1.0, 0.0, Transform3D(Basis(), PAPA), 0.0)
		r.append({"id": "brazo_" + l, "m": Fig.malla("papa_brazo"), "mat": mf, "t": q[0]})
		r.append({"id": "ante_" + l, "m": Fig.malla("papa_ante"), "mat": mf, "t": q[1]})
	pon.call("cruz", Transform3D(Basis(), PAPA), _cruz)
	pon.call("bandera_i", Transform3D(Basis(), Vector3(0.78, 1.36, 2.02)), _bandera)
	pon.call("bandera_d", Transform3D(Basis(), Vector3(-0.78, 1.36, 2.02)), _bandera)
	var s := M.new()
	cristales(s)
	r.append({"id": "cristales", "m": s.malla(), "mat": material_cristal(), "t": Transform3D()})


## La cruz de oro que lleva al pecho, con su cadena
static func _cruz(s: RefCounted) -> void:
	M.b(s, Vector3(0, 0.17, 0.198), Vector3(0.022, 0.105, 0.014), ORO, 0, 0, 0, false, M.CROMO_C)
	M.b(s, Vector3(0, 0.187, 0.198), Vector3(0.07, 0.022, 0.014), ORO, 0, 0, 0, false, M.CROMO_C)
	for l in [-1.0, 1.0]:
		M.t(s, Vector3(0, 0.225, 0.196), Vector3(l * 0.10, 0.40, 0.135), 0.006, 0.006, ORO, 4, M.CROMO_C)


## [brazo, antebrazo] · modo 0 = apoyado en la barandilla · 1 = en alto saludando · 2 = bendiciendo hacia delante
static func brazos(l: float, modo: float, t: Transform3D, onda: float) -> Array:
	var h := Vector3(HOMBRO.x * l, HOMBRO.y, HOMBRO.z)
	# hacia dónde van brazo y antebrazo en cada postura
	var b0 := Vector3(l * 0.35, -0.86, 0.36)
	var a0 := Vector3(-l * 0.22, 0.12, 0.96)
	var b1 := Vector3(l * 0.86, 0.10, 0.34)
	var a1 := Vector3(l * (0.16 + 0.42 * onda), 0.97, 0.12)
	var b2 := Vector3(l * 0.30, -0.06, 0.95)
	var a2 := Vector3(-l * (0.05 + 0.12 * onda), 0.42 + 0.2 * onda, 0.90)
	var vb := b0.lerp(b1, clampf(modo, 0.0, 1.0)).lerp(b2, clampf(modo - 1.0, 0.0, 1.0)).normalized()
	var va := a0.lerp(a1, clampf(modo, 0.0, 1.0)).lerp(a2, clampf(modo - 1.0, 0.0, 1.0)).normalized()
	var bb := Basis(Quaternion(Vector3.DOWN, vb))
	# la palma mira hacia fuera: hacia donde mira él
	var y := -va
	var z := (Vector3(0, 0, 1) - y * y.z)
	if z.length() < 0.3:
		z = Vector3(0, -1, 0) - y * -y.y
	z = z.normalized()
	var ba := Basis(y.cross(z), y, z)
	var codo := h + vb * 0.29
	return [t * Transform3D(bb, h), t * Transform3D(ba, codo)]


## d = Andante. c.mira_o = a quién mira · c.mira_t = cuánto lleva mirándolo
static func mueve(d: RefCounted, c: CocheSim, dt: float) -> void:
	var t: float = d._t
	var sube := Vector3(0, float(d.info.get("sube", 0.0)), 0)
	var gira := 0.75 * sin(t * 0.55) + 0.25 * sin(t * 1.3)
	var modo := 1.0
	if c != null and c.mira_o != null:
		var q: Vector3 = c.base.inverse() * ((c.mira_o as CocheSim).pos - c.pos)
		gira = atan2(q.x, q.z)
		modo = 2.0
	d._giro = lerp_angle(d._giro, gira, minf(1.0, dt * 6.0))
	d._k = lerpf(d._k, modo, minf(1.0, dt * 7.0))
	var lat := c.lat_acel if c != null else 0.0
	d._incl = lerpf(d._incl, clampf(-lat * 0.02, -0.16, 0.16), minf(1.0, dt * 4.0))
	var x := Transform3D(Basis(Vector3(0, 0, 1), d._incl) * Basis(Vector3.UP, d._giro) * Basis(Vector3.RIGHT, 0.05 + 0.03 * sin(t * 1.7)), sube + PAPA + Vector3(0, 0.012 * absf(sin(t * 5.0)), 0))
	(d.p["papa"] as Node3D).transform = x
	(d.p["cruz"] as Node3D).transform = x
	for l in ["i", "d"]:
		var sg := 1.0 if l == "i" else -1.0
		# saluda con la derecha; de vez en cuando, con las dos
		var m: float = d._k if l == "d" else smoothstep(0.55, 0.8, sin(t * 0.6 + 1.0)) * minf(d._k, 1.0)
		var b := brazos(sg, m, x, sin(t * 6.5 + (0.0 if l == "d" else 1.2)))
		(d.p["brazo_" + l] as Node3D).transform = b[0]
		(d.p["ante_" + l] as Node3D).transform = b[1]
		var v := clampf(absf(c.vf) / 25.0, 0.15, 1.0) if c != null else 0.2
		d._pon("bandera_" + l, Basis(Vector3.UP, 0.3 * sin(t * (4.0 + 9.0 * v) + sg) * (0.4 + v)))


## Aureola y chorro de luz para el que se queda clavado (radio y alto 1)
static func aureola(s: RefCounted) -> void:
	var n := 24
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		var p := Vector3(cos(a), 0, sin(a))
		var q := Vector3(cos(b), 0, sin(b))
		for f in 4:
			var u := TAU * f / 4.0
			var w := TAU * (f + 1) / 4.0
			s.cuad(p * (1.0 + 0.09 * cos(u)) + Vector3(0, 0.09 * sin(u), 0), q * (1.0 + 0.09 * cos(u)) + Vector3(0, 0.09 * sin(u), 0), q * (1.0 + 0.09 * cos(w)) + Vector3(0, 0.09 * sin(w), 0), p * (1.0 + 0.09 * cos(w)) + Vector3(0, 0.09 * sin(w), 0), Color(1.0, 0.82, 0.3, 0.9), M.LISA, p * cos(u + 0.7) + Vector3.UP * sin(u + 0.7))
