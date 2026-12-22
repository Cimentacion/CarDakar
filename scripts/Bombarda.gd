extends RefCounted
## La Bombarda: tanque medieval de madera. Casco ovalado de tablones, doce cañones redondos asomando en todas direcciones,
## tejado cónico con flejes de hierro, torreta almenada y seis ruedas macizas. Dispara bolas de piedra a la redonda.

const M := preload("res://scripts/Malla.gd")
const HIE := Color(0.23, 0.23, 0.25)
const BRO := Color(0.80, 0.54, 0.24)
const MA := M.MADERA
const MAD := Color(1.0, 0.97, 0.92)
const MAD2 := Color(0.70, 0.65, 0.62)
const N := 20                   # lados del casco
const RX := 2.55                # medio ancho y medio largo a la altura de los cañones
const RZ := 4.0
const Y_CAN := 2.15
const CANONES := 12


## Mismo color más claro u oscuro (sin tocar el alfa, que en los coches significa «luz»)
static func _q(c: Color, k: float) -> Color:
	return Color(c.r * k, c.g * k, c.b * k)


static func _p(a: float, k: float, y: float) -> Vector3:
	return Vector3(sin(a) * RX * k, y, cos(a) * RZ * k)


## Hacia dónde mira cada cañón (radianes, 0 = delante)
static func angulo(i: int) -> float:
	return TAU * (i + 0.5) / CANONES


static func _fuera(a: float) -> Vector3:
	return Vector3(sin(a) / RX, 0, cos(a) / RZ).normalized()


## Un cerco de tablones entre dos alturas; cada lado, tres tablas de distinto tono
static func _tablas(s: RefCounted, y0: float, k0: float, y1: float, k1: float, col: Color, tablas := 3) -> void:
	for i in N * tablas:
		var a := TAU * i / (N * tablas)
		var b := TAU * (i + 1) / (N * tablas)
		var t := 0.80 + 0.36 * fposmod(sin(i * 12.9898 + y0 * 7.1) * 43758.5, 1.0)
		var f := _fuera((a + b) * 0.5) + Vector3(0, (k0 - k1) * 1.4, 0)
		# una tabla de las del atlas, con la veta de arriba abajo
		s.cuad(_p(a, k0, y0), _p(a, k1, y1), _p(b, k1, y1), _p(b, k0, y0), _q(col, minf(1.0, t)), Rect2(6.04, 4.05 + 0.4 * (i * 7 % 5), 1.92, 0.31), f)
		# junta oscura entre tablas
		var d := (_p(b, k0, y0) - _p(a, k0, y0)) * 0.05
		s.cuad(_p(b, k0 + 0.003, y0) - d, _p(b, k0 + 0.003, y0) + d * 0.2, _p(b, k1 + 0.003, y1) + d * 0.2, _p(b, k1 + 0.003, y1) - d, _q(MAD2, 0.12), M.PLASTICO, f)


static func _fleje(s: RefCounted, y: float, k: float, alto: float, clavos := true, col := HIE) -> void:
	for i in N:
		var a := TAU * i / N
		var b := TAU * (i + 1) / N
		var f := _fuera((a + b) * 0.5)
		var e := 0.018
		s.cuad(_p(a, k + e, y - alto), _p(b, k + e, y - alto), _p(b, k + e, y + alto), _p(a, k + e, y + alto), col, M.PLASTICO, f)
		s.cuad(_p(a, k + e, y + alto), _p(b, k + e, y + alto), _p(b, k, y + alto), _p(a, k, y + alto), col, M.PLASTICO, Vector3.UP)
		s.cuad(_p(a, k, y - alto), _p(b, k, y - alto), _p(b, k + e, y - alto), _p(a, k + e, y - alto), _q(col, 0.6), M.PLASTICO, Vector3.DOWN)
		if clavos:
			M.bola(s, _p(a, k + e + 0.004, y), Vector3(0.055, 0.055, 0.055), Color(0.42, 0.42, 0.45), 6, M.METAL)


static func cuerpo(s: RefCounted, info: Dictionary) -> void:
	# falda, cubierta de cañones y tejado
	_tablas(s, 0.98, 1.04, 1.50, 1.03, MAD2)
	_tablas(s, 1.50, 1.03, 2.86, 0.985, MAD)
	_fleje(s, 1.04, 1.045, 0.075)
	_fleje(s, 1.52, 1.035, 0.09)
	_fleje(s, 2.80, 0.995, 0.09)
	# alero
	for i in N:
		var a := TAU * i / N
		var b := TAU * (i + 1) / N
		s.cuad(_p(a, 0.98, 2.80), _p(b, 0.98, 2.80), _p(b, 1.13, 2.72), _p(a, 1.13, 2.72), _q(MAD2, 0.55), MA, Vector3.DOWN)
	_tablas(s, 2.72, 1.13, 3.80, 0.70, _q(MAD, 0.92))
	_tablas(s, 3.80, 0.70, 4.72, 0.34, _q(MAD, 1.04), 2)
	_fleje(s, 3.80, 0.70, 0.06)
	_fleje(s, 2.76, 1.125, 0.05, false)
	# costillas de hierro que bajan por el tejado
	for i in 10:
		var a := TAU * i / 10.0
		for t: Array in [[_p(a, 1.13, 2.75), _p(a, 0.71, 3.82)], [_p(a, 0.71, 3.82), _p(a, 0.35, 4.73)]]:
			M.t(s, t[0], t[1], 0.055, 0.05, HIE, 6, M.METAL)
	# suelo y ejes
	for i in N:
		s.trian(Vector3(0, 1.0, 0), _p(TAU * i / N, 1.03, 1.0), _p(TAU * (i + 1) / N, 1.03, 1.0), _q(MAD2, 0.4), MA, Vector3.DOWN)
	for z: float in [2.0, 0.0, -2.0]:
		M.t(s, Vector3(-1.9, 0.95, z), Vector3(1.9, 0.95, z), 0.13, 0.13, MAD2, 8, MA)
	# portas redondas de los cañones, con su aro de hierro y clavos; entre una y otra, un escudo del color del coche
	for i in CANONES:
		var a := angulo(i)
		var c := _p(a, 1.005, Y_CAN)
		var f := _fuera(a)
		M.t(s, c - f * 0.06, c + f * 0.10, 0.50, 0.47, HIE, 18, M.METAL, M.METAL)
		M.t(s, c + f * 0.09, c + f * 0.115, 0.37, 0.37, Color(0.03, 0.03, 0.035), 16, M.PLASTICO, M.PLASTICO)
		var lado := Vector3.UP.cross(f)
		for k in 8:
			var t := TAU * k / 8.0
			M.bola(s, c + f * 0.11 + lado * cos(t) * 0.425 + Vector3.UP * sin(t) * 0.425, Vector3(0.045, 0.045, 0.045), Color(0.5, 0.5, 0.53), 6, M.METAL)
	for i in CANONES:
		var a := TAU * i / CANONES
		if i == 6:
			continue          # detrás va la puerta
		var c := _p(a, 1.01, Y_CAN + 0.02)
		var f := _fuera(a)
		M.t(s, c, c + f * 0.07, 0.40, 0.36, M.PINTA, 18, M.PANEL, M.PANEL)
		M.t(s, c + f * 0.02, c + f * 0.045, 0.435, 0.435, BRO, 18, M.METAL)
		M.bola(s, c + f * 0.09, Vector3(0.13, 0.13, 0.13), BRO, 10, M.METAL)
	# puerta trasera con herrajes y escalerilla
	var pz := -RZ * 1.03
	M.b(s, Vector3(0, 1.72, pz), Vector3(0.95, 1.5, 0.12), _q(MAD2, 0.9), 0, 0, 0, false, MA)
	for y: float in [1.2, 2.2]:
		M.b(s, Vector3(0, y, pz - 0.075), Vector3(0.95, 0.1, 0.04), HIE, 0, 0, 0, false, M.METAL)
	M.t(s, Vector3(0.3, 1.7, pz - 0.07), Vector3(0.3, 1.7, pz - 0.12), 0.09, 0.09, BRO, 10, M.METAL)
	for k in 3:
		M.b(s, Vector3(0, 0.62 - k * 0.2, pz - 0.05 - k * 0.12), Vector3(0.7, 0.05, 0.2), MAD, 0, 0, 0, false, MA)
	# ariete: viga con cabeza de carnero de bronce
	var rz := RZ * 1.03
	M.t(s, Vector3(0, 1.12, rz - 0.4), Vector3(0, 1.08, rz + 1.05), 0.23, 0.20, MAD2, 12, MA)
	for k in 3:
		M.t(s, Vector3(0, 1.115 - k * 0.012, rz + 0.12 + k * 0.32), Vector3(0, 1.11 - k * 0.012, rz + 0.2 + k * 0.32), 0.245, 0.245, HIE, 12, M.METAL)
	M.bola(s, Vector3(0, 1.16, rz + 1.20), Vector3(0.36, 0.37, 0.40), BRO, 14, M.METAL)
	M.t(s, Vector3(0, 1.10, rz + 1.40), Vector3(0, 0.98, rz + 1.70), 0.29, 0.20, BRO, 12, M.METAL)
	M.bola(s, Vector3(0, 0.98, rz + 1.70), Vector3(0.20, 0.17, 0.10), _q(BRO, 0.92), 10, M.METAL)
	for l: float in [-1.0, 1.0]:
		var an := Vector3(l * 0.2, 1.42, rz + 1.10)
		for k in 7:
			var t0 := k * 0.62
			var t1 := (k + 1) * 0.62
			var q := func(t: float) -> Vector3: return Vector3(l * (0.30 + 0.085 * t), 1.14 + 0.40 * cos(t) * (1.0 - t * 0.12), rz + 1.05 - 0.40 * sin(t) * (1.0 - t * 0.12))
			M.t(s, q.call(t0) if k > 0 else an, q.call(t1), 0.155 - k * 0.017, 0.138 - k * 0.017, _q(BRO, 0.80), 9, M.METAL)
		M.bola(s, Vector3(l * 0.23, 1.26, rz + 1.45), Vector3(0.06, 0.05, 0.05), Color(1.0, 0.25, 0.08, 0.75), 8, M.LISA)
	# torreta almenada
	M.t(s, Vector3(0, 4.62, 0), Vector3(0, 5.18, 0), 0.98, 1.06, MAD, 14, MA)
	M.t(s, Vector3(0, 5.10, 0), Vector3(0, 5.22, 0), 1.22, 1.22, MAD2, 14, MA, MA)
	M.t(s, Vector3(0, 4.80, 0), Vector3(0, 4.92, 0), 1.035, 1.05, HIE, 14, M.METAL)
	for i in 9:
		var a := TAU * i / 9.0
		var c := Vector3(sin(a) * 1.12, 5.22, cos(a) * 1.12)
		var u := Vector3(cos(a), 0, -sin(a))
		M.co(s, c + Vector3(0, 0.20, 0), u * 0.37, Vector3(0, 0.20, 0), Vector3(sin(a), 0, cos(a)) * 0.06, _q(MAD, (0.9 + 0.2 * (i % 2))), MA)
		if i % 2 == 0:
			M.co(s, c + Vector3(0, 0.54, 0), u * 0.21, Vector3(0, 0.16, 0), Vector3(sin(a), 0, cos(a)) * 0.06, MAD, MA)
	# el vigía: cota de malla, yelmo con penacho y catalejo
	M.t(s, Vector3(0, 5.2, 0.05), Vector3(0, 5.85, 0.05), 0.27, 0.23, Color(0.62, 0.64, 0.68), 10, M.METAL)
	M.t(s, Vector3(0, 5.25, 0.05), Vector3(0, 5.8, 0.05), 0.285, 0.24, M.PINTA, 10, M.PANEL)
	for l: float in [-1.0, 1.0]:
		M.t(s, Vector3(l * 0.27, 5.78, 0.05), Vector3(l * 0.30, 5.58, 0.35), 0.085, 0.07, Color(0.62, 0.64, 0.68), 8, M.METAL)
		M.t(s, Vector3(l * 0.30, 5.58, 0.35), Vector3(l * 0.06, 6.02, 0.48), 0.07, 0.06, Color(0.62, 0.64, 0.68), 8, M.METAL)
	M.bola(s, Vector3(0, 6.05, 0.05), Vector3(0.20, 0.23, 0.21), Color(0.93, 0.68, 0.52), 12, M.CARTON)
	M.t(s, Vector3(0, 6.05, 0.03), Vector3(0, 6.33, 0.03), 0.225, 0.06, Color(0.72, 0.74, 0.78), 12, M.METAL)
	M.t(s, Vector3(0, 6.05, 0.03), Vector3(0, 6.10, 0.03), 0.245, 0.24, BRO, 12, M.METAL)
	for k in 5:
		M.bola(s, Vector3(0, 6.42 - absf(k - 1.4) * 0.05, 0.12 - k * 0.09), Vector3(0.05, 0.11, 0.08), Color(0.86, 0.12, 0.10), 6, M.CARTON)
	M.t(s, Vector3(0, 6.05, 0.30), Vector3(0, 6.07, 0.66), 0.045, 0.07, BRO, 10, M.METAL)
	# asta y montón de bolas de piedra
	M.t(s, Vector3(-0.75, 5.0, -0.62), Vector3(-0.75, 7.75, -0.62), 0.045, 0.03, MAD2, 8, MA)
	M.bola(s, Vector3(-0.75, 7.8, -0.62), Vector3(0.08, 0.08, 0.08), BRO, 8, M.METAL)
	for q: Array in [[0.55, 5.42, -0.45], [0.22, 5.42, -0.66], [0.48, 5.70, -0.60]]:
		M.bola(s, Vector3(q[0], q[1], q[2]), Vector3(0.2, 0.2, 0.2), Color(0.60, 0.58, 0.55), 10, M.CARTON)
	# faroles a los lados del ariete y argollas de atrás
	for l: float in [-1.0, 1.0]:
		var c := _p(l * 0.27, 1.05, 2.62)
		M.t(s, c + Vector3(0, 0.22, 0.1), c + Vector3(0, 0.22, 0.34), 0.025, 0.025, HIE, 6, M.METAL)
		M.t(s, c + Vector3(0, -0.12, 0.34), c + Vector3(0, 0.14, 0.34), 0.09, 0.11, Color(1.0, 0.82, 0.42, 0.75), 8, M.LISA)
		M.t(s, c + Vector3(0, 0.14, 0.34), c + Vector3(0, 0.26, 0.34), 0.14, 0.02, HIE, 8, M.METAL)
		M.t(s, c + Vector3(0, -0.17, 0.34), c + Vector3(0, -0.12, 0.34), 0.11, 0.11, HIE, 8, M.METAL)
		M.b(s, Vector3(l * 0.95, 1.05, -RZ * 0.985), Vector3(0.2, 0.12, 0.06), M.C_ROJO)
	info["radio"] = 0.95
	info["rueda_fija"] = "tablones"
	info["techo"] = 5.2
	info["alto_real"] = 6.6
	info["capo"] = 2.9
	info["cam_alta"] = 1.6
	info["ruedas"] = [Vector3(1.66, 0.95, 2.0), Vector3(-1.66, 0.95, 2.0), Vector3(1.66, 0.95, -2.0), Vector3(-1.66, 0.95, -2.0), Vector3(2.12, 0.95, 0.0), Vector3(-2.12, 0.95, 0.0)]
	info["escapes"] = [Vector3(0.9, 3.4, -2.6), Vector3(-0.9, 3.4, -2.6)]
	info["ancho_rueda"] = 0.42
	info["largo"] = RZ * 2.0 + 0.9
	info["ancho"] = RX * 2.0 + 0.3


## Los doce tubos (juntos: al disparar se meten todos a la vez) y la bandera
static func partes(pon: Callable) -> void:
	pon.call("tubos", Transform3D(Basis(), Vector3(0, Y_CAN, 0)), tubos)
	pon.call("bandera", Transform3D(Basis(), Vector3(-0.75, 7.0, -0.62)), bandera)


static func tubos(s: RefCounted) -> void:
	for i in CANONES:
		var a := angulo(i)
		var c := _p(a, 0.90, 0.0)
		var f := _fuera(a)
		var d := (f + Vector3(0, 0.05, 0)).normalized()
		# bombarda corta y gorda: tubo con anillos y boca redonda de labio grueso
		M.t(s, c, c + d * 0.72, 0.30, 0.255, _q(BRO, 0.80), 16, M.METAL)
		for k in 3:
			var q := c + d * (0.36 + k * 0.17)
			M.t(s, q, q + d * 0.055, 0.31, 0.31, BRO, 16, M.METAL)
		var b := c + d * 0.72
		M.t(s, b, b + d * 0.10, 0.27, 0.36, BRO, 18, M.METAL)
		M.t(s, b + d * 0.10, b + d * 0.24, 0.36, 0.36, _q(BRO, 1.05), 18, M.METAL)
		M.t(s, b + d * 0.24, b + d * 0.28, 0.36, 0.30, _q(BRO, 1.1), 18, M.METAL)
		M.t(s, b + d * 0.275, b + d * 0.285, 0.235, 0.235, Color(0.02, 0.02, 0.02), 16, M.PLASTICO, M.PLASTICO)


static func bandera(s: RefCounted) -> void:
	# pendón de dos puntas, con ondas; el color, el del coche
	var n := 7
	for l: float in [1.0, -1.0]:
		for i in n:
			var x0 := i / float(n)
			var x1 := (i + 1) / float(n)
			var p := func(x: float, y: float) -> Vector3: return Vector3(0.10 * sin(x * 7.0) * x, y * (1.0 - 0.15 * x), -x * 1.7)
			var corte := 0.30 if i == n - 1 else 0.0
			s.cuad(p.call(x0, 0.42), p.call(x0, 0.0), p.call(x1 - corte * 0.5, 0.0 + corte * 0.35), p.call(x1, 0.42), M.PINTA, M.PANEL, Vector3(l, 0, 0))
			s.cuad(p.call(x0, 0.0), p.call(x0, -0.42), p.call(x1, -0.42), p.call(x1 - corte * 0.5, 0.0 - corte * 0.35), Color(0.94, 0.90, 0.80), M.CARTON, Vector3(l, 0, 0))


## Rueda maciza de tablones: radio 1, eje x
static func rueda(s: RefCounted) -> void:
	var e := Vector3(1, 0, 0)
	for i in 20:
		var a := TAU * i / 20.0
		var b := TAU * (i + 1) / 20.0
		var p := Vector3(0, cos(a), sin(a))
		var q := Vector3(0, cos(b), sin(b))
		s.cuad(p - e * 0.5, q - e * 0.5, q + e * 0.5, p + e * 0.5, HIE, M.METAL, p + q)
		for l: float in [-1.0, 1.0]:
			s.cuad(p * 0.86 + e * l * 0.5, q * 0.86 + e * l * 0.5, q + e * l * 0.5, p + e * l * 0.5, _q(HIE, 1.15), M.METAL, e * l)
	for l: float in [-1.0, 1.0]:
		# cinco tablones y dos travesaños
		for k in 5:
			var y0 := -0.86 + k * 0.344
			var y1 := y0 + 0.332
			var w0 := sqrt(maxf(0.0, 0.7396 - y0 * y0))
			var w1 := sqrt(maxf(0.0, 0.7396 - y1 * y1))
			var ym := clampf(0.0, y0, y1)
			var wm := sqrt(maxf(0.0, 0.7396 - ym * ym))
			var c = _q(MAD, [0.86, 1.08, 0.95, 1.14, 0.9][k])
			var x := e * l * 0.46
			s.cuad(x + Vector3(0, y0, -w0), x + Vector3(0, y0, w0), x + Vector3(0, ym, wm), x + Vector3(0, ym, -wm), c, Rect2(6.04, 4.05 + 0.4 * k, 1.92, 0.31), e * l)
			s.cuad(x + Vector3(0, ym, -wm), x + Vector3(0, ym, wm), x + Vector3(0, y1, w1), x + Vector3(0, y1, -w1), c, Rect2(6.04, 4.05 + 0.4 * k, 1.92, 0.31), e * l)
		for z: float in [-0.42, 0.42]:
			M.co(s, e * l * 0.52 + Vector3(0, 0, z), e * 0.05, Vector3(0, 0.70, 0), Vector3(0, 0, 0.10), MAD2, MA)
			for y: float in [-0.5, 0.0, 0.5]:
				M.bola(s, e * l * 0.58 + Vector3(0, y, z), Vector3(0.05, 0.06, 0.06), Color(0.5, 0.5, 0.53), 6, M.METAL)
		M.t(s, e * l * 0.46, e * l * 0.74, 0.24, 0.17, HIE, 12, M.METAL, M.METAL)
		M.bola(s, e * l * 0.76, Vector3(0.10, 0.10, 0.10), BRO, 8, M.METAL)


## Bola de piedra
static func bola(s: RefCounted, r: float) -> void:
	M.bola(s, Vector3.ZERO, Vector3(r, r, r), Color(0.66, 0.65, 0.63), 12, M.PLASTICO)
	for k in 7:
		var d := Vector3(sin(k * 2.4), cos(k * 1.7), sin(k * 1.1 + 1.0)).normalized()
		M.bola(s, d * r * 0.86, Vector3(r, r, r) * 0.22, Color(0.50, 0.49, 0.47), 6, M.PLASTICO)
