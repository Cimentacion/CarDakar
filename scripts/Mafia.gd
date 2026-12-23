extends RefCounted
## El coche de los mafiosos: una berlina de los 40 con cuatro tipos de traje asomados a las ventanillas, metralleta en mano.
## Disparan solos a quien tengan al lado (la puntería la lleva Carrera.gd; aquí, el modelo y cómo se mueven).

const M := preload("res://scripts/Malla.gd")
const Fig := preload("res://scripts/Figuras.gd")
const NEGRO := Color(0.06, 0.06, 0.07)
const GOMA := Color(0.09, 0.09, 0.1)
const CROMO := Color(0.9, 0.91, 0.93)
const CRISTAL := Color(0.08, 0.1, 0.12)
const SITIOS := [Vector3(0.66, 1.0, 0.18), Vector3(-0.66, 1.0, 0.18), Vector3(0.66, 1.0, -0.92), Vector3(-0.66, 1.0, -0.92)]      # izquierda y derecha, delante y detrás
const GIRO_ARMA := 0.515                 # hacia dónde apunta el arma respecto al pecho
const TORSO := 0.34                      # lo que se inclinan hacia fuera
const PUNTA := 0.62                      # de la mano de atrás a la boca del cañón


static func _casco(s: RefCounted, sec: Array, col: Color, k: Rect2, lados := 20, e := 2.6, dx := 0.0) -> void:
	if s.simple:
		lados = 10
	var pp := PackedVector3Array()
	var tt := PackedVector2Array()
	for j in sec.size():
		for i in lados + 1:
			var a := TAU * i / lados - PI * 0.5
			var cx := cos(a)
			var sy := sin(a)
			var px := signf(cx) * pow(absf(cx), 2.0 / e)
			var py := signf(sy) * pow(absf(sy), 2.0 / e)
			pp.push_back(Vector3(dx + px * float(sec[j][2]), float(sec[j][1]) + py * float(sec[j][3]), float(sec[j][0])))
			tt.push_back(M.uv(k, absf(fposmod(float(i) / lados * 2.0, 2.0) - 1.0), float(j) / (sec.size() - 1)))
	var am := TAU * float((lados + 1) / 2) / lados - PI * 0.5
	s.piel(pp, tt, lados + 1, sec.size(), col, Vector3(cos(am), sin(am), 0))


## Punto de la superficie de la cabina a la altura y y largo z
const CAB := [[-2.28, 0.95, 0.36, 0.10], [-1.95, 1.08, 0.60, 0.27], [-1.45, 1.17, 0.71, 0.41], [-0.8, 1.21, 0.755, 0.47], [0.0, 1.22, 0.76, 0.48], [0.45, 1.19, 0.73, 0.44], [0.72, 1.1, 0.69, 0.29], [0.95, 0.99, 0.62, 0.12]]
static func _cab(z: float) -> Array:
	for j in CAB.size() - 1:
		if z >= float(CAB[j][0]) and z <= float(CAB[j + 1][0]):
			var u := (z - float(CAB[j][0])) / (float(CAB[j + 1][0]) - float(CAB[j][0]))
			return [lerpf(CAB[j][1], CAB[j + 1][1], u), lerpf(CAB[j][2], CAB[j + 1][2], u), lerpf(CAB[j][3], CAB[j + 1][3], u)]
	return [1.0, 0.6, 0.1]


static func _px(z: float, y: float, e := 2.9) -> float:
	var q := _cab(z)
	var v := clampf(absf(y - float(q[0])) / float(q[2]), 0.0, 0.999)
	return float(q[1]) * pow(1.0 - pow(v, e), 1.0 / e)


## Ventanilla pegada a la chapa, con su marco cromado
static func _ventana(s: RefCounted, l: float, z0: float, z1: float, y0: float, y1: float, corte := 0.0, corte2 := 0.0) -> void:
	var n := 6
	var arr: Array = []
	for i in n + 1:
		var u := float(i) / n
		var z := lerpf(z0, z1, u)
		var ya := y1 - corte * pow(maxf(0.0, 1.0 - u * 2.5), 1.6) - corte2 * pow(maxf(0.0, (u - 0.6) * 2.5), 1.6)
		arr.append([Vector3(l * (_px(z, y0) + 0.008), y0, z), Vector3(l * (_px(z, (y0 + ya) * 0.5) + 0.008), (y0 + ya) * 0.5, z), Vector3(l * (_px(z, ya) + 0.008), ya, z)])
	for i in n:
		for k in 2:
			s.cuad(arr[i][k], arr[i + 1][k], arr[i + 1][k + 1], arr[i][k + 1], CRISTAL, M.PLASTICO, Vector3(l, 0.2, 0))
		for k in [0, 2]:
			M.t(s, arr[i][k], arr[i + 1][k], 0.013, 0.013, CROMO, 5, M.CROMO_C)
	for i in [0, n]:
		for k in 2:
			M.t(s, arr[i][k], arr[i][k + 1], 0.013, 0.013, CROMO, 5, M.CROMO_C)


static func cuerpo(s: RefCounted, info: Dictionary) -> void:
	var r := 0.37
	# carrocería: capó largo, panza y cola que cae
	_casco(s, [[-2.72, 0.70, 0.20, 0.10], [-2.62, 0.72, 0.52, 0.24], [-2.3, 0.74, 0.70, 0.33], [-1.7, 0.74, 0.80, 0.37], [-0.8, 0.75, 0.83, 0.38], [0.1, 0.75, 0.83, 0.385], [0.9, 0.77, 0.77, 0.375],
		[1.6, 0.78, 0.62, 0.36], [2.15, 0.78, 0.45, 0.35], [2.42, 0.76, 0.33, 0.32], [2.52, 0.74, 0.17, 0.24]], M.PINTA, M.PANEL, 24, 2.7)
	_casco(s, CAB, M.PINTA, M.TECHO, 24, 2.9)
	# cresta cromada del capó con su adorno, y bisagra del centro
	var cre := [Vector3(0, 1.11, 0.98), Vector3(0, 1.155, 1.3), Vector3(0, 1.145, 1.7), Vector3(0, 1.13, 2.1), Vector3(0, 1.06, 2.4)]
	for i in 4:
		M.t(s, cre[i], cre[i + 1], 0.016, 0.016, CROMO, 6, M.CROMO_C)
	M.bola(s, Vector3(0, 1.17, 2.22), Vector3(0.03, 0.035, 0.09), CROMO, 8, M.CROMO_C)
	for l in [-1.0, 1.0]:
		M.co(s, Vector3(l * 0.045, 1.2, 2.13), Vector3(l * 0.05, 0.03, -0.07), Vector3(0, 0.035, -0.02), Vector3(0.006, 0, 0), CROMO, M.CROMO_C)
	# calandra en cascada
	for k in 13:
		var x := (k - 6) * 0.052
		var u := absf(k - 6.0) / 6.0
		var zf := 2.545 - 0.13 * u * u
		M.t(s, Vector3(x, 0.50 + 0.03 * u, zf + 0.005), Vector3(x * 0.92, 0.99 - 0.11 * u * u, zf - 0.035), 0.0135, 0.0125, CROMO, 6, M.CROMO_C)
	M.co(s, Vector3(0, 0.74, 2.475), Vector3(0.32, 0, 0), Vector3(0, 0.25, -0.02), Vector3(0, 0, 0.035), NEGRO, M.PLASTICO)
	for l in [-1.0, 1.0]:
		# aletas: delanteras largas que mueren en la puerta, traseras redondas
		_casco(s, [[2.46, 0.66, 0.05, 0.05], [2.38, 0.70, 0.15, 0.15], [2.1, 0.78, 0.215, 0.215], [1.62, 0.82, 0.225, 0.225], [1.15, 0.77, 0.205, 0.215], [0.6, 0.63, 0.165, 0.20], [0.1, 0.50, 0.12, 0.14], [-0.35, 0.43, 0.05, 0.05]], M.PINTA, M.ALETA, 16, 2.3, l * 0.82)
		_casco(s, [[-0.75, 0.46, 0.05, 0.05], [-0.98, 0.62, 0.15, 0.19], [-1.35, 0.76, 0.195, 0.215], [-1.7, 0.78, 0.2, 0.215], [-2.1, 0.72, 0.18, 0.215], [-2.45, 0.60, 0.13, 0.17], [-2.62, 0.52, 0.04, 0.06]], M.PINTA, M.ALETA, 16, 2.3, l * 0.84)
		# estribo con sus gomas y moldura
		M.redonda(s, Vector3(l * 0.86, 0.385, -0.2), Vector3(0.26, 0.06, 1.75), 0.028, M.PINTA)
		for k in 4:
			M.b(s, Vector3(l * (0.79 + k * 0.045), 0.418, -0.2), Vector3(0.018, 0.012, 1.6), GOMA)
		M.t(s, Vector3(l * 0.79, 0.93, 1.05), Vector3(l * 0.845, 0.90, -1.2), 0.012, 0.012, CROMO, 6, M.CROMO_C)
		# faros de bala sobre la aleta, y antiniebla
		_casco(s, [[1.72, 0.92, 0.02, 0.02], [1.85, 0.94, 0.09, 0.09], [2.05, 0.95, 0.128, 0.128], [2.24, 0.95, 0.137, 0.137]], M.PINTA, M.PANEL, 16, 2.0, l * 0.70)
		M.t(s, Vector3(l * 0.70, 0.95, 2.23), Vector3(l * 0.70, 0.95, 2.265), 0.15, 0.142, CROMO, 18, M.CROMO_C, M.CROMO_C)
		M.t(s, Vector3(l * 0.70, 0.95, 2.262), Vector3(l * 0.70, 0.95, 2.285), 0.128, 0.105, M.C_FARO, 18, M.FARO_R, M.FARO_R)
		M.t(s, Vector3(l * 0.38, 0.45, 2.55), Vector3(l * 0.38, 0.45, 2.62), 0.07, 0.078, CROMO, 12, M.CROMO_C, M.CROMO_C)
		M.t(s, Vector3(l * 0.38, 0.45, 2.62), Vector3(l * 0.38, 0.45, 2.632), 0.066, 0.058, Color(1.0, 0.8, 0.3, 0.75), 12, M.LISA, M.LISA)
		# pilotos de lágrima, tiradores, bisagras y rendijas del capó
		M.bola(s, Vector3(l * 0.83, 0.78, -2.36), Vector3(0.05, 0.065, 0.10), M.C_ROJO, 10, M.PILOTO_R)
		M.bola(s, Vector3(l * 0.83, 0.78, -2.31), Vector3(0.058, 0.073, 0.09), CROMO, 10, M.CROMO_C)
		for z in [-0.28, -0.46]:
			M.t(s, Vector3(l * 0.845, 0.86, z - 0.07), Vector3(l * 0.845, 0.86, z + 0.07), 0.014, 0.014, CROMO, 6, M.CROMO_C)
		for k in 5:
			M.b(s, Vector3(l * (0.735 - k * 0.035), 0.88 + k * 0.004, 1.15 + k * 0.16), Vector3(0.02, 0.014, 0.13), CROMO, 0, 0, 0, false, M.CROMO_C)
		# líneas de las dos puertas
		for z in [0.62, -0.37, -1.32]:
			var ant := Vector3(l * (_px(z, 1.52) + 0.004), 1.52, z)
			for y in [1.3, 1.12]:
				var p := Vector3(l * (_px(z, y) + 0.004), y, z)
				M.t(s, ant, p, 0.006, 0.006, NEGRO, 4)
				ant = p
			M.t(s, ant, Vector3(l * 0.835, 0.92, z), 0.006, 0.006, NEGRO, 4)
			M.t(s, Vector3(l * 0.835, 0.92, z), Vector3(l * 0.835, 0.58, z), 0.006, 0.006, NEGRO, 4)
		_ventana(s, l, -0.30, 0.56, 1.14, 1.50, 0.0, 0.16)
		_ventana(s, l, -1.26, -0.42, 1.14, 1.50, 0.05)
		_ventana(s, l, -1.72, -1.36, 1.17, 1.40, 0.12)
		# parachoques: dos barras y sus topes
		for z in [2.66, -2.82]:
			var zi := 2.42 if z > 0.0 else -2.6
			M.t(s, Vector3(0, 0.46, z), Vector3(l * 0.62, 0.46, z - signf(z) * 0.04), 0.055, 0.055, CROMO, 10, M.CROMO_C)
			M.t(s, Vector3(l * 0.62, 0.46, z - signf(z) * 0.04), Vector3(l * 0.98, 0.46, z - signf(z) * 0.34), 0.055, 0.04, CROMO, 10, M.CROMO_C, M.CROMO_C)
			M.t(s, Vector3(l * 0.32, 0.34, z + signf(z) * 0.03), Vector3(l * 0.32, 0.64, z + signf(z) * 0.03), 0.045, 0.035, CROMO, 10, M.CROMO_C, M.CROMO_C)
			M.t(s, Vector3(l * 0.32, 0.46, z), Vector3(l * 0.32, 0.5, zi), 0.03, 0.03, GOMA, 6)
		M.t(s, Vector3(l * 0.42, 0.36, -2.3), Vector3(l * 0.42, 0.36, -2.86), 0.045, 0.05, CROMO, 10, M.CROMO_C, M.PLASTICO)
		# parabrisas partido
		var w := 0.33
		s.cuad(Vector3(l * 0.03, 1.13, 0.80), Vector3(l * (w + 0.24), 1.13, 0.67), Vector3(l * (w + 0.14), 1.47, 0.46), Vector3(l * 0.03, 1.50, 0.53), CRISTAL, M.VIDRIO, Vector3(0, 0.5, 1))
		var ma := [Vector3(l * 0.03, 1.13, 0.81), Vector3(l * (w + 0.24), 1.13, 0.68), Vector3(l * (w + 0.14), 1.47, 0.47), Vector3(l * 0.03, 1.50, 0.54)]
		for i in 4:
			M.t(s, ma[i], ma[(i + 1) % 4], 0.016, 0.016, CROMO, 6, M.CROMO_C)
		M.t(s, Vector3(l * 0.16, 1.14, 0.83), Vector3(l * 0.3, 1.36, 0.63), 0.008, 0.006, NEGRO, 4)
		# luneta partida
		s.cuad(Vector3(l * 0.04, 1.17, -2.03), Vector3(l * 0.30, 1.17, -1.98), Vector3(l * 0.25, 1.38, -1.79), Vector3(l * 0.04, 1.40, -1.84), CRISTAL, M.VIDRIO, Vector3(0, 0.6, -1))
	# visera sobre el parabrisas, antena, matrículas y maletero
	M.co(s, Vector3(0, 1.545, 0.52), Vector3(0.52, 0, 0), Vector3(0, -0.035, 0.12), Vector3(0, 0.012, 0.004), M.PINTA, M.PANEL)
	M.t(s, Vector3(0.62, 1.05, 1.0), Vector3(0.72, 2.0, 0.55), 0.007, 0.004, CROMO, 4, M.CROMO_C)
	s.cuad(Vector3(0.26, 0.60, -2.76), Vector3(-0.26, 0.60, -2.76), Vector3(-0.26, 0.73, -2.75), Vector3(0.26, 0.73, -2.75), Color.WHITE, M.matricula(1), Vector3(0, 0, -1))
	M.t(s, Vector3(-0.1, 0.93, -2.52), Vector3(0.1, 0.93, -2.52), 0.018, 0.018, CROMO, 6, M.CROMO_C)
	M.b(s, Vector3(0, 0.36, -0.1), Vector3(1.4, 0.16, 4.4), GOMA)
	info["radio"] = r
	info["rueda_fija"] = "banda_blanca"
	info["techo"] = 1.68
	info["alto_real"] = 1.95
	info["capo"] = 1.12
	info["ruedas"] = [Vector3(0.86, r, 1.62), Vector3(-0.86, r, 1.62), Vector3(0.88, r, -1.7), Vector3(-0.88, r, -1.7)]
	info["escapes"] = [Vector3(0.42, 0.37, -2.92), Vector3(-0.42, 0.37, -2.92)]
	info["ancho_rueda"] = 0.21
	info["largo"] = 5.6
	info["ancho"] = 2.05
	info["bidones"] = Vector3(0, 1.2, -2.35)


## Rueda de radio 1: goma con la banda blanca, tapacubos de cromo y el centro del color del coche
static func rueda(s: RefCounted) -> void:
	var e := Vector3(1, 0, 0)
	var n := 22
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		var p := Vector3(0, cos(a), sin(a))
		var q := Vector3(0, cos(b), sin(b))
		s.cuad(p - e * 0.42, q - e * 0.42, q + e * 0.42, p + e * 0.42, GOMA * (1.0 if i % 2 == 0 else 1.35), M.BANDA_MIXTA, p + q)
		for l in [-1.0, 1.0]:
			for f in [[1.0, 0.42, 0.9, 0.5, GOMA, M.PLASTICO], [0.9, 0.5, 0.66, 0.5, Color(0.97, 0.96, 0.92), M.LISA], [0.66, 0.5, 0.6, 0.47, GOMA, M.PLASTICO], [0.6, 0.47, 0.52, 0.38, CROMO, M.CROMO_C], [0.52, 0.38, 0.0, 0.42, M.PINTA, M.PANEL]]:
				var p0 = p * float(f[0]) + e * l * float(f[1])
				var q0 = q * float(f[0]) + e * l * float(f[1])
				var p1 = p * float(f[2]) + e * l * float(f[3])
				var q1 = q * float(f[2]) + e * l * float(f[3])
				if float(f[2]) > 0.0:
					s.cuad(p0, q0, q1, p1, f[4], f[5], e * l)
				else:
					s.trian(p0, q0, p1, f[4], f[5], e * l)
	for l in [-1.0, 1.0]:
		M.bola(s, e * l * 0.42, Vector3(0.1, 0.26, 0.26), CROMO, 14, M.CROMO_C)


## La metralleta: origen en la mano de atrás, el cañón hacia +z
static func arma(s: RefCounted) -> void:
	var ma := Color(0.62, 0.36, 0.2)
	M.b(s, Vector3(0, 0.055, 0.08), Vector3(0.042, 0.062, 0.34), NEGRO, 0, 0, 0, false, M.METAL)
	M.t(s, Vector3(0, 0.062, 0.24), Vector3(0, 0.062, 0.56), 0.018, 0.016, NEGRO, 8, M.METAL)
	for k in 9:
		M.t(s, Vector3(0, 0.062, 0.27 + k * 0.022), Vector3(0, 0.062, 0.279 + k * 0.022), 0.027, 0.027, Color(0.2, 0.2, 0.22), 8, M.METAL)
	M.t(s, Vector3(0, 0.062, 0.54), Vector3(0, 0.062, 0.62), 0.024, 0.026, Color(0.2, 0.2, 0.22), 8, M.METAL, M.PLASTICO)
	# el tambor, las empuñaduras y la culata
	M.t(s, Vector3(0, -0.02, 0.115), Vector3(0, -0.02, 0.185), 0.105, 0.105, Color(0.17, 0.17, 0.19), 18, M.METAL, M.METAL)
	M.t(s, Vector3(0, -0.02, 0.11), Vector3(0, -0.02, 0.19), 0.03, 0.03, CROMO, 8, M.CROMO_C, M.CROMO_C)
	M.co(s, Vector3(0, 0.0, 0.31), Vector3(0.018, 0, 0), Vector3(0, 0.055, 0.012), Vector3(0, -0.006, 0.024), ma, M.MADERA)
	M.co(s, Vector3(0, -0.02, -0.01), Vector3(0.018, 0, 0), Vector3(0, 0.06, 0.018), Vector3(0, -0.006, 0.022), ma, M.MADERA)
	M.co(s, Vector3(0, 0.015, -0.2), Vector3(0.02, 0, 0), Vector3(0, 0.045, 0), Vector3(0, 0.03, 0.13), ma, M.MADERA)
	M.b(s, Vector3(0, 0.1, 0.02), Vector3(0.012, 0.02, 0.03), NEGRO)


static func fogonazo(s: RefCounted) -> void:
	for k in 3:
		var a := k * PI / 3.0
		var x := Vector3(cos(a), sin(a), 0)
		for f in [1.0, -1.0]:
			var n = Vector3(-sin(a), cos(a), 0) * f
			s.cuad(x * 0.02, Vector3(0, 0, 0.1) + x * 0.085, Vector3(0, 0, 0.42), Vector3(0, 0, 0.1) - x * 0.085, Color(1.0, 0.8, 0.25, 0.75), M.LISA, n)
			s.cuad(x * 0.01, Vector3(0, 0, 0.07) + x * 0.04, Vector3(0, 0, 0.24), Vector3(0, 0, 0.07) - x * 0.04, Color(1.0, 0.98, 0.85, 0.75), M.LISA, n)


static func partes(pon: Callable, r: Array) -> void:
	for k in 4:
		var t := tio(k, 0.0, 0.0)
		r.append({"id": "tio_%d" % k, "m": Fig.malla("maf_busto"), "mat": Fig.material(), "t": t})
		pon.call("arma_%d" % k, t * _mano(), arma)
		pon.call("fuego_%d" % k, t * _mano() * Transform3D(Basis(), Vector3(0, 0.062, PUNTA)), fogonazo)


## Postura del tipo k: asomado, apuntando `aim` radianes hacia delante (+) o hacia atrás (−)
static func tio(k: int, aim: float, dentro: float, sac := 0.0) -> Transform3D:
	var l := 1.0 if k % 2 == 0 else -1.0
	var b := Basis(Vector3.UP, l * PI * 0.5) * Basis(Vector3.RIGHT, TORSO * (1.0 - dentro)) * Basis(Vector3.UP, -GIRO_ARMA - l * aim)
	return Transform3D(b, (SITIOS[k] as Vector3) - Vector3(l * (0.42 * dentro + sac), 0.12 * dentro, 0))


static func _mano() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, GIRO_ARMA), Vector3(-0.075, 0.30, 0.27))


## d = Andante. c.mafia = [a quién apunta la izquierda, la derecha]; c.mafia_t = lo que hace del último tiro de cada uno
static func mueve(d: RefCounted, c: CocheSim, dt: float) -> void:
	var sube := Vector3(0, float(d.info.get("sube", 0.0)), 0)
	var t: float = d._t
	for k in 4:
		var l := 1.0 if k % 2 == 0 else -1.0
		var aim := 0.12 * sin(t * 0.9 + k * 1.7)
		var tiro := 9.0
		if c != null:
			var o = c.mafia[k % 2]
			if o != null:
				var q: Vector3 = c.base.inverse() * ((o as CocheSim).pos - c.pos) - (SITIOS[k] as Vector3)
				aim = clampf(atan2(q.z, absf(q.x)), -0.75, 0.75)
			tiro = c.mafia_t[k]
		else:
			tiro = fmod(t + k * 0.05, 0.11) if fmod(t + (k / 2) * 1.3 + (k % 2) * 2.1, 4.2) < 1.0 else 9.0
		if not d.reposo.has("aim_%d" % k):
			d.reposo["aim_%d" % k] = 0.0
		var a: float = lerpf(d.reposo["aim_%d" % k], aim, minf(1.0, dt * 10.0))
		d.reposo["aim_%d" % k] = a
		var sac := 0.045 * exp(-tiro * 30.0)
		var x := Transform3D(Basis(), sube + Vector3(0, 0.012 * sin(t * 2.3 + k), 0)) * tio(k, a, 0.0, sac)
		(d.p["tio_%d" % k] as Node3D).transform = x
		(d.p["arma_%d" % k] as Node3D).transform = x * _mano()
		var f: Node3D = d.p["fuego_%d" % k]
		f.visible = tiro < 0.045
		if f.visible:
			f.transform = x * _mano() * Transform3D(Basis(Vector3(0, 0, 1), randf() * TAU).scaled(Vector3.ONE * randf_range(0.9, 1.6)), Vector3(0, 0.062, PUNTA))
