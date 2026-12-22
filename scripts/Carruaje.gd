extends RefCounted
## Coche de caballos: landó negro de ruedas amarillas, cochero con su látigo y dos caballos que trotan y galopan.
## cuerpo() y partes() son el modelo; lo demás, la animación (solo dibujo).

const M := preload("res://scripts/Malla.gd")
const Fig := preload("res://scripts/Figuras.gd")
const NEGRO := Color(0.05, 0.05, 0.06)
const LATON := Color(0.87, 0.66, 0.24)
const AMAR := Color(0.98, 0.76, 0.1)
const GRANA := Color(0.78, 0.14, 0.24)          # cuero grana (sobre la casilla mate)
const CAB := [Vector3(0.56, 0.0, 1.78), Vector3(-0.56, 0.0, 1.78)]          # cada caballo: centro del cuerpo
const CUELLO := Vector3(0, 1.42, 0.62)
const PENCA := Vector3(0, 1.45, -0.93)
const PATAS := [Vector3(0.17, 1.06, 0.60), Vector3(-0.17, 1.06, 0.60), Vector3(0.17, 1.08, -0.66), Vector3(-0.17, 1.08, -0.66)]
const ASIENTO := Vector3(0, 1.62, -0.50)
const LAZOS := 11          # nudos de la tralla


# ------------------------------------------------------------------ modelo

static func cuerpo(s: RefCounted, info: Dictionary) -> void:
	# costados con la curva de barca: bajo donde se sube, alto delante y detrás
	var zz := [-3.02, -2.75, -2.3, -1.9, -1.62, -1.1, -0.85, -0.55]
	var ar := [1.74, 1.68, 1.52, 1.34, 1.1, 1.08, 1.3, 1.38]
	var ab := [1.32, 1.06, 0.92, 0.84, 0.6, 0.6, 0.78, 1.02]
	for l in [-1.0, 1.0]:
		for k in zz.size() - 1:
			var p := [Vector3(l * 0.54, ab[k], zz[k]), Vector3(l * 0.54, ab[k + 1], zz[k + 1]), Vector3(l * 0.68, ar[k + 1], zz[k + 1]), Vector3(l * 0.68, ar[k], zz[k])]
			s.cuad(p[0], p[1], p[2], p[3], M.PINTA, M.LISA, Vector3(l, 0.1, 0))
			var d := Vector3(-l * 0.05, 0, 0)
			s.cuad(p[0] + d, p[1] + d, p[2] + d, p[3] + d, GRANA, M.CARTON, Vector3(-l, 0, 0))
			M.t(s, p[3], p[2], 0.026, 0.026, NEGRO, 6)
			M.t(s, (p[3] as Vector3).lerp(p[0], 0.16) + Vector3(l * 0.012, 0, 0), (p[2] as Vector3).lerp(p[1], 0.16) + Vector3(l * 0.012, 0, 0), 0.007, 0.007, AMAR, 4, M.LISA)
			M.t(s, p[0], p[1], 0.03, 0.03, NEGRO, 6)
		# portezuela con su escudo y manija, estribo y aletas de cuero
		M.t(s, Vector3(l * 0.56, 0.64, -1.6), Vector3(l * 0.68, 1.08, -1.6), 0.009, 0.009, AMAR, 4, M.LISA)
		M.t(s, Vector3(l * 0.56, 0.64, -1.12), Vector3(l * 0.68, 1.08, -1.12), 0.009, 0.009, AMAR, 4, M.LISA)
		M.t(s, Vector3(l * 0.62, 0.86, -1.36), Vector3(l * 0.645, 0.86, -1.36), 0.075, 0.07, LATON, 12, M.METAL, M.METAL)
		M.t(s, Vector3(l * 0.67, 0.98, -1.2), Vector3(l * 0.7, 0.98, -1.28), 0.013, 0.013, LATON, 6, M.METAL)
		M.b(s, Vector3(l * 0.72, 0.36, -1.36), Vector3(0.26, 0.03, 0.42), NEGRO, 0, 0, 0, false, M.DIAMANTE)
		for dz in [-0.16, 0.16]:
			M.t(s, Vector3(l * 0.56, 0.62, -1.36 + dz), Vector3(l * 0.72, 0.36, -1.36 + dz), 0.014, 0.014, NEGRO, 5)
		for q in [[-2.2, 0.72, 0.64, 8], [-0.35, 0.54, 0.46, 7]]:
			var n: int = q[3]
			for k in n:
				var a := PI * (0.08 + 0.84 * k / n)
				var b := PI * (0.08 + 0.84 * (k + 1) / n)
				var c0 := Vector3(l * 0.8, q[2], q[0])
				var pa := c0 + Vector3(0, sin(a), cos(a)) * float(q[1])
				var pb := c0 + Vector3(0, sin(b), cos(b)) * float(q[1])
				M.co(s, (pa + pb) * 0.5, Vector3(0.12, 0, 0), (pb - pa) * 0.53, ((pa + pb) * 0.5 - c0).normalized() * 0.012, NEGRO, M.CUERO)
		# ballestas en elipse
		for z in [-2.2, -0.35]:
			for f in [1.0, -1.0]:
				for k in 6:
					var u0 := -1.0 + k / 3.0
					var u1 := u0 + 1.0 / 3.0
					M.co(s, Vector3(l * 0.44, 0.68 + f * 0.09 * (1.0 - (u0 * u0 + u1 * u1) * 0.5), z + (u0 + u1) * 0.17), Vector3(0.03, 0, 0), Vector3(0, f * 0.045 * (u0 * u0 - u1 * u1), 0.17 / 3.0 * 1.05), Vector3(0, 0.012, 0), Color(0.2, 0.2, 0.22), M.METAL)
		# farol de latón a cada lado del pescante
		var fl := Vector3(l * 0.76, 1.42, -0.72)
		M.t(s, fl - Vector3(0, 0.2, 0), fl - Vector3(0, 0.1, 0), 0.035, 0.05, LATON, 8, M.METAL)
		M.b(s, fl, Vector3(0.15, 0.2, 0.15), Color(1.0, 0.78, 0.36, 0.75), 0, 0, 0, false, M.LISA)
		for x in [-0.075, 0.075]:
			for z in [-0.075, 0.075]:
				M.t(s, fl + Vector3(x, -0.1, z), fl + Vector3(x, 0.1, z), 0.012, 0.012, LATON, 5, M.METAL)
		M.t(s, fl + Vector3(0, 0.1, 0), fl + Vector3(0, 0.2, 0), 0.11, 0.03, LATON, 8, M.METAL)
		M.b(s, Vector3(l * 0.46, 1.2, -3.06), Vector3(0.14, 0.09, 0.04), M.C_ROJO)
	# trasera, piso y asientos capitoné
	s.cuad(Vector3(-0.54, 1.32, -3.02), Vector3(0.54, 1.32, -3.02), Vector3(0.68, 1.74, -3.02), Vector3(-0.68, 1.74, -3.02), M.PINTA, M.LISA, Vector3(0, 0, -1))
	for k in zz.size() - 1:
		s.cuad(Vector3(-0.54, ab[k], zz[k]), Vector3(0.54, ab[k], zz[k]), Vector3(0.54, ab[k + 1], zz[k + 1]), Vector3(-0.54, ab[k + 1], zz[k + 1]), NEGRO, M.PLASTICO, Vector3.DOWN)
	s.cuad(Vector3(-0.53, 0.64, -1.9), Vector3(0.53, 0.64, -1.9), Vector3(0.53, 0.64, -0.9), Vector3(-0.53, 0.64, -0.9), Color(0.3, 0.05, 0.06), M.CUERO, Vector3.UP)
	M.redonda(s, Vector3(0, 1.06, -2.3), Vector3(1.14, 0.2, 0.66), 0.08, GRANA, [M.CARTON, M.CARTON, M.CARTON, M.CARTON])
	M.b(s, Vector3(0, 0.84, -2.2), Vector3(1.04, 0.28, 0.5), GRANA * 0.8, 0, 0, 0, false, M.CARTON)
	M.co(s, Vector3(0, 1.45, -2.72), Vector3(0.6, 0, 0), Vector3(0, 0.32, -0.1), Vector3(0, 0.02, 0.07), GRANA, M.CARTON)
	M.redonda(s, Vector3(0, 0.98, -1.0), Vector3(1.0, 0.14, 0.34), 0.06, GRANA, [M.CARTON, M.CARTON, M.CARTON, M.CARTON])
	for j in 3:
		for i in 6:
			M.bola(s, Vector3(-0.47 + i * 0.188, 1.26 + j * 0.17, -2.6 - j * 0.053), Vector3(0.018, 0.018, 0.018), LATON, 5, M.METAL)
	# capota de cuero plegada, en acordeón
	for k in 6:
		var c := Vector3(0, 1.76 + k * 0.085, -3.02 - k * 0.012)
		M.co(s, c, Vector3(0.7 - 0.006 * k, 0, 0), Vector3(0, 0.12 + 0.01 * k, -0.31), Vector3(0, 0.034, 0.012), Color(0.075, 0.075, 0.085) * (1.0 + 0.5 * (k % 2)), M.CUERO)
		for l in [-1.0, 1.0]:
			M.t(s, Vector3(l * 0.71, 1.5, -2.62), c + Vector3(l * 0.71, -0.1, 0.27), 0.014, 0.014, Color(0.2, 0.2, 0.22), 5, M.METAL)
	# pescante
	M.b(s, Vector3(0, 1.32, -0.55), Vector3(1.02, 0.34, 0.5), M.PINTA, 0.0, 0.06, 0.03, true)
	M.redonda(s, Vector3(0, 1.55, -0.55), Vector3(1.04, 0.14, 0.5), 0.06, GRANA, [M.CARTON, M.CARTON, M.CARTON, M.CARTON])
	M.co(s, Vector3(0, 1.74, -0.8), Vector3(0.5, 0, 0), Vector3(0, 0.13, -0.03), Vector3(0, 0.01, 0.035), GRANA, M.CARTON)
	M.co(s, Vector3(0, 1.08, 0.04), Vector3(0.5, 0, 0), Vector3(0, 0.03, 0.36), Vector3(0, 0.025, 0.0), NEGRO, M.DIAMANTE)
	M.co(s, Vector3(0, 1.26, 0.43), Vector3(0.52, 0, 0), Vector3(0, 0.2, 0.06), Vector3(0, -0.005, 0.015), NEGRO, M.CUERO)
	for l in [-1.0, 1.0]:
		M.t(s, Vector3(l * 0.42, 0.72, -0.3), Vector3(l * 0.44, 1.06, 0.1), 0.022, 0.022, NEGRO, 6)
		M.t(s, Vector3(l * 0.5, 1.6, -0.76), Vector3(l * 0.52, 1.76, -0.5), 0.015, 0.015, LATON, 6, M.METAL)
		M.t(s, Vector3(l * 0.52, 1.76, -0.5), Vector3(l * 0.5, 1.6, -0.36), 0.015, 0.015, LATON, 6, M.METAL)
	# ejes, plato de giro, lanza amarilla y balancines
	M.t(s, Vector3(-0.78, 0.64, -2.2), Vector3(0.78, 0.64, -2.2), 0.035, 0.035, AMAR, 8, M.LISA)
	M.t(s, Vector3(-0.74, 0.46, -0.35), Vector3(0.74, 0.46, -0.35), 0.035, 0.035, AMAR, 8, M.LISA)
	M.t(s, Vector3(0, 0.5, -0.35), Vector3(0, 0.62, -0.35), 0.3, 0.3, Color(0.2, 0.2, 0.22), 14, M.METAL)
	M.t(s, Vector3(0, 0.6, -0.4), Vector3(0, 0.52, -2.2), 0.045, 0.045, AMAR, 8, M.LISA)
	M.t(s, Vector3(0, 0.62, -0.4), Vector3(0, 0.86, 1.4), 0.045, 0.04, AMAR, 8, M.LISA)
	M.t(s, Vector3(0, 0.86, 1.4), Vector3(0, 1.0, 2.62), 0.04, 0.028, AMAR, 8, M.LISA)
	M.t(s, Vector3(0, 1.0, 2.62), Vector3(0, 1.03, 2.74), 0.036, 0.03, LATON, 8, M.METAL)
	M.t(s, Vector3(-0.95, 0.76, 0.52), Vector3(0.95, 0.76, 0.52), 0.028, 0.028, AMAR, 8, M.LISA)
	for c in CAB:
		M.t(s, Vector3(c.x - 0.33, 0.8, 0.6), Vector3(c.x + 0.33, 0.8, 0.6), 0.022, 0.022, AMAR, 6, M.LISA)
	s.cuad(Vector3(-0.2, 1.14, -3.03), Vector3(0.2, 1.14, -3.03), Vector3(0.2, 1.25, -3.03), Vector3(-0.2, 1.25, -3.03), Color.WHITE, M.matricula(2), Vector3(0, 0, -1))
	info["radio"] = 0.64
	info["r_ruedas"] = [0.46 / 0.64, 0.46 / 0.64, 1.0, 1.0]
	info["rueda_fija"] = "calesa"
	info["techo"] = 2.3
	info["alto_real"] = 2.7
	info["capo"] = 1.4
	info["bidones"] = Vector3(0, 1.3, -2.42)          # los sacos, en el asiento de atrás
	info["cam_alta"] = 1.5
	info["ruedas"] = [Vector3(0.78, 0.64, -0.35), Vector3(-0.78, 0.64, -0.35), Vector3(0.8, 0.64, -2.2), Vector3(-0.8, 0.64, -2.2)]
	info["escapes"] = [Vector3(0.56, 1.28, 0.72), Vector3(-0.56, 1.28, 0.72)]
	info["ancho_rueda"] = 0.13
	info["largo"] = 6.4
	info["ancho"] = 1.9


static func partes(pon: Callable, r: Array) -> void:
	for k in 2:
		var t := Transform3D(Basis(), CAB[k])
		pon.call("arreos_%d" % k, t, _arreos)
		pon.call("cabezada_%d" % k, t * Transform3D(Basis(), CUELLO), _cabezada)
	pon.call("sombrero", Transform3D(Basis(), ASIENTO), _sombrero)
	for q in ["busto", "piernas"]:
		r.append({"id": q, "m": Fig.malla("coch_" + q), "mat": Fig.material(), "t": Transform3D(Basis(), ASIENTO)})
	for q in ["brazo_d", "brazo_i"]:
		r.append({"id": q, "m": Fig.malla("coch_brazo"), "mat": Fig.material(), "t": Transform3D(Basis(), ASIENTO)})
	for q in ["ante_d", "ante_i"]:
		r.append({"id": q, "m": Fig.malla("coch_ante"), "mat": Fig.material(), "t": Transform3D(Basis(), ASIENTO)})


static func _aro(s: RefCounted, c: Vector3, x: Vector3, y: Vector3, g: float, col: Color, n := 14, k := Rect2(), a0 := 0.0, a1 := TAU) -> void:
	for i in n:
		var a := lerpf(a0, a1, float(i) / n)
		var b := lerpf(a0, a1, (i + 1.06) / n)
		M.t(s, c + x * cos(a) + y * sin(a), c + x * cos(b) + y * sin(b), g, g, col, 6, k, k)


static func _arreos(s: RefCounted) -> void:
	# collera acolchada con sus horcates de latón y cascabeles
	var ec := Vector3(0, 0.62, 0.78).normalized()
	var yc := Vector3(0, 0.78, -0.62).normalized()
	_aro(s, Vector3(0, 1.36, 0.80), Vector3(0.27, 0, 0), yc * 0.36, 0.055, NEGRO, 16, M.CUERO)
	_aro(s, Vector3(0, 1.36, 0.80) + ec * 0.045, Vector3(0.285, 0, 0), yc * 0.375, 0.017, LATON, 16, M.METAL)
	for l in [-1.0, 1.0]:
		var pt := Vector3(0, 1.36, 0.80) + yc * 0.38 + Vector3(l * 0.05, 0, 0)
		M.t(s, pt, pt + yc * 0.12 + Vector3(l * 0.03, 0, 0), 0.014, 0.012, LATON, 6, M.METAL)
		M.bola(s, pt + yc * 0.13 + Vector3(l * 0.033, 0, 0), Vector3(0.024, 0.024, 0.024), LATON, 7, M.METAL)
		# tirantes de la collera al balancín, petral y retranca
		M.t(s, Vector3(l * 0.30, 1.16, 0.70), Vector3(l * 0.352, 1.1, 0.0), 0.018, 0.018, NEGRO, 5, M.CUERO)
		M.t(s, Vector3(l * 0.352, 1.1, 0.0), Vector3(l * 0.33, 0.8, -1.18), 0.018, 0.018, NEGRO, 5, M.CUERO)
		M.t(s, Vector3(l * 0.352, 1.14, 0.02), Vector3(l * 0.345, 1.12, -0.72), 0.016, 0.016, NEGRO, 5, M.CUERO)
		M.t(s, Vector3(l * 0.345, 1.12, -0.72), Vector3(l * 0.2, 1.1, -1.0), 0.016, 0.016, NEGRO, 5, M.CUERO)
		M.t(s, Vector3(l * 0.2, 1.1, -1.0), Vector3(0, 1.1, -1.05), 0.016, 0.016, NEGRO, 5, M.CUERO)
		M.t(s, Vector3(l * 0.342, 1.13, -0.6), Vector3(l * 0.12, 1.62, -0.6), 0.013, 0.013, NEGRO, 5, M.CUERO)
		M.bola(s, Vector3(l * 0.352, 1.13, 0.02), Vector3(0.03, 0.03, 0.03), LATON, 7, M.METAL)
		# borlas de madroños
		for k in 3:
			M.bola(s, Vector3(l * (0.31 + 0.01 * k), 1.02 - 0.075 * k, 0.72), Vector3(0.036, 0.034, 0.036), Color(0.85, 0.1, 0.12) if k != 1 else Color(1.0, 0.78, 0.1), 7, M.LISA)
	_aro(s, Vector3(0, 1.23, 0.1), Vector3(0.345, 0, 0), Vector3(0, 0.375, 0), 0.02, NEGRO, 18, M.CUERO)
	M.redonda(s, Vector3(0, 1.605, 0.1), Vector3(0.3, 0.07, 0.17), 0.03, NEGRO, [M.CUERO, M.CUERO, M.CUERO, M.CUERO])
	_aro(s, Vector3(0, 1.66, 0.1), Vector3(0.035, 0, 0), Vector3(0, 0.035, 0), 0.009, LATON, 8, M.METAL)
	M.t(s, Vector3(0, 1.62, 0.04), Vector3(0, 1.62, -0.6), 0.015, 0.015, NEGRO, 5, M.CUERO)
	M.t(s, Vector3(0, 1.62, -0.6), Vector3(0, 1.52, -0.95), 0.015, 0.015, NEGRO, 5, M.CUERO)
	for k in 7:
		var a := PI * (0.18 + 0.64 * k / 6.0)
		M.bola(s, Vector3(0, 1.36, 0.80) + ec * 0.075 + Vector3(cos(a) * 0.30, 0, 0) + yc * sin(a) * 0.39, Vector3(0.028, 0.028, 0.028), LATON, 7, M.METAL)


static func _cabezada(s: RefCounted) -> void:
	# correas de la cara, anteojeras, bocado y penacho
	_aro(s, Vector3(0, 0.50, 0.735), Vector3(0.088, 0, 0), Vector3(0, 0.076, 0.05), 0.012, NEGRO, 12, M.CUERO)
	_aro(s, Vector3(0, 0.735, 0.47), Vector3(0.112, 0, 0), Vector3(0, 0.05, 0.13), 0.013, NEGRO, 12, M.CUERO)
	for l in [-1.0, 1.0]:
		M.t(s, Vector3(l * 0.085, 0.42, 0.80), Vector3(l * 0.092, 0.54, 0.68), 0.011, 0.011, NEGRO, 5, M.CUERO)
		M.t(s, Vector3(l * 0.092, 0.54, 0.68), Vector3(l * 0.108, 0.74, 0.44), 0.011, 0.011, NEGRO, 5, M.CUERO)
		M.co(s, Vector3(l * 0.135, 0.672, 0.56), Vector3(l * 0.012, 0, 0.004), Vector3(0, 0.055, -0.03), Vector3(l * 0.02, 0.032, 0.055), NEGRO, M.CUERO)
		M.bola(s, Vector3(l * 0.15, 0.672, 0.56), Vector3(0.014, 0.02, 0.02), LATON, 7, M.METAL)
		_aro(s, Vector3(l * 0.09, 0.40, 0.82), Vector3(0, 0.032, 0), Vector3(0, 0, 0.032), 0.008, LATON, 9, M.METAL)
		M.bola(s, Vector3(l * 0.1, 0.80, 0.44), Vector3(0.04, 0.04, 0.04), Color(0.85, 0.1, 0.12), 8, M.LISA)
	for k in 4:
		M.bola(s, Vector3(0, 0.80 - k * 0.055, 0.56 + k * 0.05), Vector3(0.026, 0.024, 0.026), Color(0.85, 0.1, 0.12) if k % 2 == 0 else Color(1.0, 0.78, 0.1), 7, M.LISA)
	M.t(s, Vector3(0, 0.80, 0.46), Vector3(0, 0.90, 0.45), 0.012, 0.012, LATON, 6, M.METAL)
	M.bola(s, Vector3(0, 0.95, 0.45), Vector3(0.05, 0.075, 0.05), Color(0.85, 0.1, 0.12), 9, M.LISA)


## Sombrero cordobés, calado hacia delante, y los rasgos de la cara: ojos, cejas, bigote y patillas
static func _sombrero(s: RefCounted) -> void:
	var n0: int = s.v.size()
	M.t(s, Vector3(0, 0, 0), Vector3(0, 0.014, 0), 0.215, 0.218, NEGRO, 24, M.LISA, M.LISA)
	M.t(s, Vector3(0, 0.014, 0), Vector3(0, 0.105, 0), 0.112, 0.104, NEGRO, 20, M.LISA, M.LISA)
	M.t(s, Vector3(0, 0.016, 0), Vector3(0, 0.04, 0), 0.114, 0.112, Color(0.16, 0.16, 0.18), 20, M.LISA)
	var t := Transform3D(Basis(Vector3.RIGHT, 0.13), Vector3(0, 0.878, 0.018))
	for k in range(n0, s.v.size()):
		s.v[k] = t * s.v[k]
		s.n[k] = t.basis * s.n[k]
	var pelo := Color(0.1, 0.075, 0.065)
	for l in [-1.0, 1.0]:
		M.bola(s, Vector3(l * 0.041, 0.818, 0.121), Vector3(0.019, 0.0125, 0.012), Color(0.96, 0.95, 0.92), 9, M.LISA)
		M.bola(s, Vector3(l * 0.041, 0.817, 0.131), Vector3(0.0085, 0.0095, 0.005), Color(0.09, 0.05, 0.035), 7, M.LISA)
		M.t(s, Vector3(l * 0.02, 0.84, 0.137), Vector3(l * 0.066, 0.843, 0.118), 0.0075, 0.005, pelo, 6, M.OXIDO)
		M.t(s, Vector3(l * 0.003, 0.757, 0.147), Vector3(l * 0.034, 0.747, 0.139), 0.012, 0.0115, pelo, 6, M.OXIDO)
		M.t(s, Vector3(l * 0.034, 0.747, 0.139), Vector3(l * 0.063, 0.752, 0.116), 0.0115, 0.004, pelo, 6, M.OXIDO)
	M.t(s, Vector3(-0.022, 0.729, 0.137), Vector3(0.022, 0.729, 0.137), 0.006, 0.006, Color(0.62, 0.24, 0.2), 6, M.OXIDO)


## Rueda amarilla de catorce radios (radio 1)
static func rueda(s: RefCounted) -> void:
	var e := Vector3(1, 0, 0)
	for f in [[0.24, 1.0, 0.955, Color(0.16, 0.16, 0.17), M.METAL], [0.3, 0.955, 0.86, AMAR, M.LISA]]:
		for i in 22:
			var a := TAU * i / 22.0
			var b := TAU * (i + 1) / 22.0
			var p := Vector3(0, cos(a), sin(a))
			var q := Vector3(0, cos(b), sin(b))
			var w := e * float(f[0])
			s.cuad(p * f[1] - w, q * f[1] - w, q * f[1] + w, p * f[1] + w, f[3], f[4], p)
			s.cuad(p * f[2] - w, q * f[2] - w, q * f[2] + w, p * f[2] + w, f[3], f[4], -p)
			for l in [-1.0, 1.0]:
				s.cuad(p * f[2] + w * l, q * f[2] + w * l, q * f[1] + w * l, p * f[1] + w * l, f[3], f[4], e * l)
	for i in 14:
		var a := TAU * i / 14.0
		var d := Vector3(0, cos(a), sin(a))
		M.t(s, d * 0.1, d * 0.5, 0.036, 0.042, AMAR, 6, M.LISA)
		M.t(s, d * 0.5, d * 0.88, 0.042, 0.026, AMAR, 6, M.LISA)
	M.t(s, e * -0.75, e * 0.75, 0.13, 0.13, AMAR, 12, M.LISA, M.LISA)
	for l in [-1.0, 1.0]:
		M.t(s, e * l * 0.75, e * l * 1.15, 0.1, 0.075, NEGRO, 12, M.METAL, M.METAL)
		M.t(s, e * l * 0.6, e * l * 0.72, 0.15, 0.15, LATON, 12, M.METAL, M.METAL)


# ------------------------------------------------------------------ vida

var p := {}
var base := {}                 # MultiMesh de cada parte del caballo
var cuerdas: MultiMesh
var _t := 0.0
var _fase := 0.0
var _u := 0.6                  # brazo del látigo: 0 → 1 en cada latigazo
var _tumba := 0.0              # 1 = los caballos, tumbados
var _vf := 0.0
var _lado := 0.0
var _az := 0.0
var _lz := PackedVector3Array()
var _lz0 := PackedVector3Array()


func empezar(nodo: Node3D, piezas: Dictionary) -> void:
	p = piezas
	var caja := AABB(Vector3(-1.4, -0.4, -1.5), Vector3(2.8, 3.4, 5.6))
	for q in [["cuerpo", 2], ["cabeza", 2], ["crin", 2], ["cola", 2], ["brazo", 4], ["cana", 4], ["muslo", 4], ["canat", 4]]:
		var mm := Fig.tropa(nodo, Fig.malla("cab_" + str(q[0])), q[1], caja)
		for k in mm.instance_count:
			# uno castaño y el otro más oscuro
			mm.set_instance_color(k, Color(1, 1, 1) if k < mm.instance_count / 2 else Color(0.62, 0.6, 0.66))
		base[q[0]] = mm
	cuerdas = Fig.tropa(nodo, Fig.palo(), 1 + LAZOS - 1 + 4, caja.grow(2.5))
	for k in cuerdas.instance_count:
		cuerdas.set_instance_color(k, Color(0.3, 0.17, 0.09) if k == 0 else Color(0.09, 0.07, 0.06))
	for k in LAZOS:
		_lz.push_back(ASIENTO + Vector3(-0.3, 1.6, -0.6 - 0.15 * k))
	_lz0 = _lz.duplicate()


## Zancadas por segundo a esta velocidad
static func zancada(v: float) -> float:
	return clampf(v / lerpf(1.9, 6.2, smoothstep(3.0, 16.0, v)), 0.0, 3.6)


func paso(v: float, gas: float, c: CocheSim, dt: float) -> void:
	_t += dt
	var va := absf(v)
	_vf = lerpf(_vf, v, minf(1.0, dt * 3.0))
	_az = lerpf(_az, clampf((v - _vf) * 0.05, -0.2, 0.2), minf(1.0, dt * 6.0))
	_lado = lerpf(_lado, clampf((c.lat_acel if c != null else 2.0 * sin(_t * 0.7)) * 0.02, -0.18, 0.18), minf(1.0, dt * 5.0))
	_tumba = move_toward(_tumba, 1.0 if c != null and c.combustible <= 0.0 and va < 6.0 else 0.0, dt * 1.6)
	_fase = fposmod(_fase + zancada(va) * dt * (1.0 if v >= 0.0 else -1.0), 1.0)
	var post: Array = []
	for k in 2:
		post.append(_caballo(k, va, (c.giro if c != null else 0.0)))
	_cochero(va, gas, c, post, dt)


func _caballo(k: int, va: float, giro: float) -> Transform3D:
	var g := smoothstep(5.0, 14.0, va)          # 0 al trote · 1 al galope
	var mueve := smoothstep(0.1, 1.6, va) * (1.0 - _tumba)
	var A := lerpf(0.36, 0.78, g) * mueve
	var B := lerpf(0.75, 1.55, g) * mueve
	var f := _fase + 0.07 * k
	var des := [lerpf(0.0, 0.38, g), 0.5, lerpf(0.5, 0.0, g), lerpf(0.0, 0.12, g)]
	var arr: Array = []
	var aba: Array = []
	var bajo := INF
	for i in 4:
		var th := (f + float(des[i])) * TAU
		var de := i < 2
		var a1 := -A * sin(th) - (0.04 if de else -0.05) * mueve
		var ro := B * pow(maxf(0.0, cos(th)), 1.25) * (1.0 if de else 0.85)
		# tumbado: las patas dobladas debajo
		a1 = lerpf(a1, -1.25 if de else -1.0, _tumba)
		ro = lerpf(ro, 2.45 if de else 2.1, _tumba)
		arr.append(a1)
		aba.append(ro)
		var y: float = PATAS[i].y - 0.51 * cos(a1) - (0.55 if de else 0.58) * cos(a1 + ro)
		bajo = minf(bajo, y)
	# los cascos que apoyan tocan el suelo; al galope hay un momento en el aire
	var alza := lerpf(-bajo + 0.09 * g * mueve * maxf(0.0, sin(f * TAU + 2.6)), -0.62, _tumba)
	var cab := 0.075 * g * mueve * sin(f * TAU + 0.9)
	var t := Transform3D(Basis(Vector3.UP, giro * -0.1) * Basis(Vector3(0, 0, 1), -_lado * 0.5 + (0.12 if k == 0 else -0.12) * _tumba), CAB[k] + Vector3(0, alza, 0))
	t = t * Transform3D(Basis(), Vector3(0, 1.2, 0)) * Transform3D(Basis(Vector3.RIGHT, cab), Vector3(0, -1.2, 0))
	(base["cuerpo"] as MultiMesh).set_instance_transform(k, t)
	(p["arreos_%d" % k] as Node3D).transform = t
	# el cuello se estira al galope y va dando cabezadas; parado, resopla y mira alrededor
	var cu := lerpf(-0.05 + 0.05 * sin(_t * 1.3 + k * 2.0), 0.3, g * mueve) + 0.11 * mueve * sin(f * TAU * (1.0 if g > 0.5 else 2.0) + 0.3) + 0.75 * _tumba
	var tc := t * Transform3D(Basis(Vector3.UP, -giro * 0.3 + 0.16 * sin(_t * 0.5 + k * 1.9) * (1.0 - mueve)) * Basis(Vector3.RIGHT, cu), CUELLO)
	(base["cabeza"] as MultiMesh).set_instance_transform(k, tc)
	(base["crin"] as MultiMesh).set_instance_transform(k, tc)
	(p["cabezada_%d" % k] as Node3D).transform = tc
	(base["cola"] as MultiMesh).set_instance_transform(k, t * Transform3D(Basis(Vector3(0, 0, 1), 0.22 * sin(_t * 2.1 + k)) * Basis(Vector3.RIGHT, 0.15 + 0.85 * smoothstep(2.0, 18.0, va) + 0.12 * sin(_t * 9.0 + k) * g), PENCA))
	for i in 4:
		var th := t * Transform3D(Basis(Vector3.RIGHT, arr[i]), PATAS[i])
		var de := i < 2
		var ab := th * Transform3D(Basis(Vector3.RIGHT, aba[i]), Vector3(0, -0.51, 0.012) if de else Vector3(0, -0.50, -0.085))
		var j := k * 2 + i % 2
		(base["brazo" if de else "muslo"] as MultiMesh).set_instance_transform(j, th)
		(base["cana" if de else "canat"] as MultiMesh).set_instance_transform(j, ab)
	return tc


func _cochero(va: float, gas: float, c: CocheSim, cab: Array, dt: float) -> void:
	# da latigazos mientras aceleras; con el botón, uno detrás de otro
	var furia := c != null and c.cach_t > 0.0
	var ritmo := 2.6 if furia else (1.05 if gas > 0.45 and _tumba < 0.5 else 0.0)
	if ritmo > 0.0 or _u < 0.97:
		_u += dt * maxf(ritmo, 1.0)
	if _u >= 1.0:
		_u = 0.0 if ritmo > 0.0 else 1.0
	# 0 → 0,5 echa el brazo atrás · 0,5 → 0,66 golpe · hasta 1 vuelve
	var atras := smoothstep(0.0, 0.42, _u) * (1.0 - smoothstep(0.5, 0.66, _u))
	var golpe := smoothstep(0.5, 0.66, _u) * (1.0 - smoothstep(0.8, 1.0, _u))
	var salto := 0.03 * absf(sin(_fase * TAU)) * smoothstep(1.0, 10.0, va)
	var t := Transform3D(Basis(Vector3(0, 0, 1), -_lado) * Basis(Vector3.RIGHT, -_az + 0.1 * smoothstep(4.0, 20.0, va) - 0.14 * atras + 0.22 * golpe), ASIENTO + Vector3(0, salto, 0))
	(p["busto"] as Node3D).transform = t
	(p["sombrero"] as Node3D).transform = t
	(p["piernas"] as Node3D).transform = Transform3D(Basis(), ASIENTO + Vector3(0, salto * 0.6, 0))
	# brazo derecho: el del látigo
	var man := Vector3(-0.32, 0.70, 0.28).lerp(Vector3(-0.36, 0.98, -0.14), atras).lerp(Vector3(-0.2, 0.55, 0.46), golpe)
	var b := Fig.brazo(Vector3(-0.225, 0.565, -0.01), man, 0.29, 0.29, Vector3(-0.9, -0.5, -0.4))
	(p["brazo_d"] as Node3D).transform = t * (b[0] as Transform3D)
	(p["ante_d"] as Node3D).transform = t * (b[1] as Transform3D)
	# el izquierdo lleva las riendas
	var rie := Vector3(0.1, 0.33 + 0.02 * sin(_fase * TAU * 2.0) * smoothstep(1.0, 6.0, va), 0.38)
	b = Fig.brazo(Vector3(0.225, 0.565, -0.01), rie, 0.29, 0.29, Vector3(0.8, -0.6, -0.4))
	(p["brazo_i"] as Node3D).transform = t * (b[0] as Transform3D)
	(p["ante_i"] as Node3D).transform = t * (b[1] as Transform3D)
	# vara y tralla: una cadena de nudos con su inercia, que restalla sola
	var dir := Vector3(-0.12, 0.8, 0.6).lerp(Vector3(-0.1, 0.62, -0.78), atras).lerp(Vector3(0.12, 0.06, 1.0), golpe).normalized()
	var m0 := t * man
	var pun := m0 + t.basis * dir * 1.25
	cuerdas.set_instance_transform(0, Fig.tramo(m0 - t.basis * dir * 0.12, pun, 0.013))
	var paso_t := dt / 2.0
	for _s in 2:
		for i in range(1, LAZOS):
			var q := _lz[i]
			var vel := (q - _lz0[i]) * 0.965
			_lz0[i] = q
			_lz[i] = q + vel + Vector3(0, -9.0, -va * 0.35) * paso_t * paso_t
		_lz[0] = pun
		for _r in 5:
			for i in range(1, LAZOS):
				var d := _lz[i] - _lz[i - 1]
				var l := d.length()
				if l > 0.0001:
					var corr := d * ((l - 0.2) / l)
					if i == 1:
						_lz[i] -= corr
					else:
						_lz[i] -= corr * 0.5
						_lz[i - 1] += corr * 0.5
			_lz[0] = pun
	for i in LAZOS - 1:
		cuerdas.set_instance_transform(1 + i, Fig.tramo(_lz[i], _lz[i + 1], lerpf(0.011, 0.004, float(i) / LAZOS)))
	for k in 2:
		var ini := t * rie
		var med: Vector3 = Vector3(CAB[k].x * 0.75, 1.70, 1.5)
		var fin: Vector3 = (cab[k] as Transform3D) * Vector3(0.09 * (1.0 if k == 0 else -1.0), 0.40, 0.82)
		cuerdas.set_instance_transform(LAZOS + k * 2, Fig.tramo(ini, med, 0.008))
		cuerdas.set_instance_transform(LAZOS + k * 2 + 1, Fig.tramo(med, fin, 0.008))
