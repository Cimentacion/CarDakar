extends RefCounted
## Tres máquinas de guerra de chatarra (diseños propios): la moto sobre una sola oruga con su piloto, la torre remachada que
## anda con seis patas y el escarabajo rinoceronte con ruedas en las patas, que tiene el cuerno por cañón.

const M := preload("res://scripts/Malla.gd")
const C := preload("res://scripts/Chapa.gd")
const Fig := preload("res://scripts/Figuras.gd")
const HIE := Color(0.27, 0.27, 0.29)
const NEGRO := Color(0.08, 0.08, 0.09)
const ACERO := Color(0.62, 0.62, 0.64)
const COBRE := Color(0.95, 0.63, 0.22)
const CUERO := Color(0.42, 0.24, 0.14)
const AMAR := Color(1.0, 0.74, 0.12)


static func _B() -> GDScript:
	return load("res://scripts/Bichos.gd")


# ------------------------------------------------------------------ moto oruga

const SILLIN := Vector3(0, 1.36, -0.12)
const RP := 0.60                    # rueda motriz (delante) y tensora (detrás)
const ZP := 0.86
const RT := 0.46
const ZT := -0.94


static func moto(s: RefCounted, info: Dictionary) -> void:
	# cadena: sube por la rueda grande de delante y baja por la de atrás
	var per: Array = []
	for i in 9:
		var a := lerpf(-PI * 0.5, PI * 0.56, i / 8.0)
		per.append([ZP + cos(a) * (RP + 0.05), RP + 0.06 + sin(a) * (RP + 0.05)])
	for i in 8:
		var a := lerpf(PI * 0.56, PI * 1.5, i / 7.0)
		per.append([ZT + cos(a) * (RT + 0.05), RT + 0.06 + sin(a) * (RT + 0.05)])
	M.oruga(s, 0.0, 0.46, per, 0.10)
	for l in [-1.0, 1.0]:
		var x: float = l * 0.235
		# rueda motriz con aros y tornillos, tensora y tres rodillos con sus brazos
		for q in [[ZP, RP, 10], [ZT, RT, 8]]:
			var c := Vector3(x, float(q[1]) + 0.06, q[0])
			var r: float = q[1]
			M.t(s, c - Vector3(l * 0.05, 0, 0), c + Vector3(l * 0.05, 0, 0), r * 0.93, r * 0.88, HIE, 22, M.METAL)
			M.t(s, c + Vector3(l * 0.05, 0, 0), c + Vector3(l * 0.10, 0, 0), r * 0.66, r * 0.60, M.PINTA, 20, M.PANEL, M.PANEL)
			M.t(s, c + Vector3(l * 0.10, 0, 0), c + Vector3(l * 0.17, 0, 0), r * 0.30, r * 0.22, ACERO, 14, M.METAL, M.METAL)
			for k in int(q[2]):
				var a := TAU * k / int(q[2])
				var d := Vector3(0, cos(a), sin(a))
				M.t(s, c + d * r * 0.77 + Vector3(l * 0.045, 0, 0), c + d * r * 0.77 + Vector3(l * 0.075, 0, 0), 0.03, 0.024, ACERO, 6, M.METAL)
				M.t(s, c + d * r * 0.46 + Vector3(l * 0.09, 0, 0), c + d * r * 0.46 + Vector3(l * 0.115, 0, 0), 0.045, 0.045, NEGRO, 8, M.PLASTICO, M.PLASTICO)
		for k in 3:
			var z := 0.42 - k * 0.42
			var c := Vector3(x, 0.24, z)
			M.t(s, c - Vector3(l * 0.04, 0, 0), c + Vector3(l * 0.05, 0, 0), 0.17, 0.165, HIE, 14, M.METAL, M.METAL)
			M.t(s, c + Vector3(l * 0.05, 0, 0), c + Vector3(l * 0.08, 0, 0), 0.08, 0.06, COBRE, 8, M.CROMO_C, M.CROMO_C)
			M.t(s, c + Vector3(l * 0.06, 0, 0), Vector3(l * 0.27, 0.56, z - 0.16), 0.028, 0.034, ACERO, 6, M.METAL)
			M.amortiguador(s, Vector3(l * 0.29, 0.52, z - 0.14), Vector3(l * 0.27, 0.86, z - 0.05), 0.045, true)
		# bastidor de viga remachada
		M.co(s, Vector3(l * 0.30, 0.80, -0.06), Vector3(0.028, 0, 0), Vector3(0, 0.085, 0.006), Vector3(0, 0.10, 0.92), HIE, M.METAL)
		_B().remaches(s, Vector3(l * 0.33, 0.72, -0.86), Vector3(l * 0.33, 0.90, 0.78), 9, Vector3(l, 0, 0), 0.018)
		# horquillas a los ejes
		M.co(s, Vector3(l * 0.33, 0.98, 0.80), Vector3(0.03, 0, 0), Vector3(0, 0.36, -0.10), Vector3(0, 0.02, 0.07), M.PINTA, M.PANEL)
		# tubos de escape en abanico, a los dos lados
		for k in 3:
			var p := [Vector3(l * 0.30, 0.98 + k * 0.03, 0.30 - k * 0.14), Vector3(l * 0.42, 0.94, 0.12 - k * 0.12), Vector3(l * 0.40, 0.98 + k * 0.10, -0.62), Vector3(l * 0.36, 1.06 + k * 0.15, -1.38 - k * 0.04)]
			for j in 3:
				M.t(s, p[j], p[j + 1], 0.045, 0.045 if j < 2 else 0.055, COBRE if j == 0 else ACERO, 9, M.CROMO_C, M.PLASTICO)
		# cofres de munición y alforja de cuero
		M.redonda(s, Vector3(l * 0.36, 0.80, -0.86), Vector3(0.20, 0.32, 0.50), 0.05, CUERO, [M.CUERO, M.CUERO, M.CUERO, M.CUERO])
		for z in [-0.98, -0.74]:
			M.b(s, Vector3(l * 0.365, 0.80, z), Vector3(0.21, 0.33, 0.035), Color(0.2, 0.12, 0.08), 0, 0, 0, false, M.CUERO)
			M.b(s, Vector3(l * 0.475, 0.83, z), Vector3(0.012, 0.045, 0.05), COBRE, 0, 0, 0, false, M.CROMO_C)
		# estribera, donde pisa la bota
		M.b(s, Vector3(l * 0.33, 0.735, 0.14), Vector3(0.20, 0.03, 0.26), HIE, 0, 0, 0, false, M.DIAMANTE)
		# ametralladoras a los lados del faro, con su cinta
		var am := Vector3(l * 0.30, 1.46, 0.98)
		M.b(s, am, Vector3(0.12, 0.13, 0.42), NEGRO, 0, 0, 0, false, M.METAL)
		M.t(s, am + Vector3(0, 0.01, 0.2), am + Vector3(0, 0.01, 0.62), 0.042, 0.042, HIE, 10, M.METAL)
		for k in 5:
			M.t(s, am + Vector3(0, 0.01, 0.24 + k * 0.07), am + Vector3(0, 0.01, 0.27 + k * 0.07), 0.052, 0.052, NEGRO, 10, M.METAL)
		M.t(s, am + Vector3(0, 0.01, 0.62), am + Vector3(0, 0.01, 0.78), 0.022, 0.026, ACERO, 8, M.METAL, M.PLASTICO)
		M.redonda(s, am + Vector3(l * 0.12, -0.10, -0.02), Vector3(0.14, 0.24, 0.3), 0.03, Color(0.32, 0.36, 0.2))
		for k in 4:
			M.t(s, am + Vector3(l * (0.02 + k * 0.03), 0.06 - k * 0.012, 0.0), am + Vector3(l * (0.02 + k * 0.03), 0.06 - k * 0.012, 0.09), 0.013, 0.008, Color(1.0, 0.75, 0.3), 6, M.CROMO_C)
	# motor: bloque a la vista con culatas y aletas
	M.b(s, Vector3(0, 0.98, 0.02), Vector3(0.50, 0.32, 0.62), Color(0.55, 0.55, 0.57), 0, 0, 0, false, M.MOTOR)
	for l in [-1.0, 1.0]:
		for k in 5:
			M.co(s, Vector3(l * (0.17 + k * 0.03), 1.06 + k * 0.012, 0.08), Vector3(0.008, 0, 0), Vector3(0, 0.115, 0), Vector3(0, 0, 0.15), ACERO, M.METAL)
	# depósito: caldera con cinchos y tapón, y el morro con el faro
	var dep := [[-0.22, 1.36, 0.10, 0.06], [-0.10, 1.37, 0.20, 0.14], [0.20, 1.38, 0.27, 0.20], [0.55, 1.38, 0.29, 0.22], [0.86, 1.36, 0.25, 0.20], [1.04, 1.33, 0.16, 0.13], [1.06, 1.33, 0.02, 0.02]]
	C.casco(s, dep, 2.3, 14, 20, M.PINTA, M.PANEL)
	for z in [0.08, 0.66]:
		C.junta(s, dep, 2.3, z, z, 0.0, TAU, 0.016, COBRE, 20, M.CROMO_C, 0.006)
	C.trozo(s, dep, 2.3, 0.12, 0.62, PI * 0.42, PI * 0.58, Color(0.95, 0.9, 0.78), M.ESMALTE, 0.008, 5, 3)
	M.t(s, Vector3(0, 1.57, 0.44), Vector3(0, 1.64, 0.43), 0.07, 0.06, COBRE, 12, M.CROMO_C, M.CROMO_C)
	M.t(s, Vector3(0.12, 1.55, 0.72), Vector3(0.12, 1.61, 0.68), 0.055, 0.05, NEGRO, 12, M.PLASTICO, M.LISA)
	_B().farol(s, Vector3(0, 1.36, 1.26), 0.17)
	M.t(s, Vector3(0, 1.36, 1.0), Vector3(0, 1.36, 1.1), 0.11, 0.14, HIE, 12, M.METAL)
	# sillín de cuero, con muelles, y respaldo
	M.redonda(s, SILLIN + Vector3(0, -0.07, -0.05), Vector3(0.34, 0.12, 0.46), 0.05, CUERO, [M.CUERO, M.CUERO, M.CUERO, M.CUERO])
	M.co(s, SILLIN + Vector3(0, 0.10, -0.30), Vector3(0.15, 0, 0), Vector3(0, 0.13, -0.04), Vector3(0, 0.01, 0.03), CUERO, M.CUERO)
	for x in [-0.1, 0.1]:
		M.t(s, Vector3(x, 1.12, -0.28), Vector3(x, 1.26, -0.28), 0.035, 0.035, ACERO, 8, M.METAL)
	# manillar
	for l in [-1.0, 1.0]:
		M.t(s, Vector3(0, 1.50, 0.62), Vector3(l * 0.16, 1.585, 0.54), 0.02, 0.02, ACERO, 6, M.CROMO_C)
		M.t(s, Vector3(l * 0.16, 1.585, 0.54), Vector3(l * 0.24, 1.545, 0.47), 0.02, 0.02, ACERO, 6, M.CROMO_C)
		M.t(s, Vector3(l * 0.22, 1.545, 0.47), Vector3(l * 0.36, 1.525, 0.445), 0.027, 0.027, NEGRO, 8, M.CUERO)
	# portabultos: bidón, manta enrollada y banderín
	M.b(s, Vector3(0, 1.13, -0.92), Vector3(0.52, 0.03, 0.72), HIE, 0, 0, 0, false, M.DIAMANTE)
	M.redonda(s, Vector3(0.12, 1.34, -0.98), Vector3(0.20, 0.40, 0.34), 0.04, Color(0.55, 0.14, 0.08))
	M.t(s, Vector3(0.12, 1.54, -1.06), Vector3(0.12, 1.60, -1.10), 0.03, 0.03, NEGRO, 8)
	M.t(s, Vector3(-0.36, 1.24, -1.20), Vector3(0.36, 1.24, -1.20), 0.095, 0.095, Color(0.62, 0.56, 0.38), 12, M.LONA, M.LONA)
	for x in [-0.2, 0.2]:
		M.t(s, Vector3(x - 0.012, 1.24, -1.20), Vector3(x + 0.012, 1.24, -1.20), 0.102, 0.102, CUERO, 12, M.CUERO)
	M.b(s, Vector3(-0.16, 1.24, -0.86), Vector3(0.24, 0.2, 0.36), Color(0.32, 0.36, 0.2), 0, 0, 0, false, M.METAL)
	M.t(s, Vector3(-0.24, 1.14, -1.24), Vector3(-0.30, 2.5, -1.42), 0.012, 0.005, NEGRO, 5)
	M.b(s, Vector3(0, 0.98, -1.44), Vector3(0.2, 0.08, 0.04), M.C_ROJO, 0, 0, 0, false, M.PILOTO_H)
	info["radio"] = 0.5
	info["techo"] = 1.6
	info["alto_real"] = 2.3
	info["capo"] = 1.5
	info["ruedas"] = [Vector3(0.18, 0.5, 0.8), Vector3(-0.18, 0.5, 0.8), Vector3(0.18, 0.5, -0.9), Vector3(-0.18, 0.5, -0.9)]
	info["escapes"] = [Vector3(0.36, 1.35, -1.45), Vector3(-0.36, 1.35, -1.45)]
	info["ancho_rueda"] = 0.46
	info["largo"] = 3.1
	info["ancho"] = 1.15
	info["bidones"] = Vector3(0, 1.3, -1.3)
	info["ruedas_visibles"] = false
	info["orugas_propias"] = true


static func _banderin(s: RefCounted) -> void:
	var n := 6
	for i in n:
		var a := i / float(n)
		var b := (i + 1) / float(n)
		var xa := 0.04 * sin(a * 7.0) * a
		var xb := 0.04 * sin(b * 7.0) * b
		for f in [1.0, -1.0]:
			s.cuad(Vector3(xa, 0.02 * a, -a * 0.44), Vector3(xb, 0.02 * b, -b * 0.44), Vector3(xb, 0.24 - 0.09 * b, -b * 0.44), Vector3(xa, 0.24 - 0.09 * a, -a * 0.44), Color(0.9, 0.16, 0.12), M.LONA, Vector3(f, 0, 0))


# ------------------------------------------------------------------ torre andante

const T_CAD := 2.35                 # altura de las caderas
const T_R := 1.22
const T_GIRO := 4.92                # donde gira la cúpula
const T_BOLA := Vector3(1.24, 3.55, 0.12)


static func torre_patas() -> Dictionary:
	var l: Array = []
	for k in 6:
		var a := deg_to_rad([32.0, 90.0, 148.0, 212.0, 270.0, 328.0][k])
		var d := Vector3(sin(a), 0, cos(a))
		l.append({"cad": d * 1.02 + Vector3(0, T_CAD, 0), "pie": d * 2.45 * Vector3(0.95, 0, 1.15), "f": 0.5 * float(k % 2)})
	return {"patas": l, "L1": 1.42, "L2": 2.20, "tipo": "torre", "paso": 2.0, "alza": 0.6, "cad_max": 3.6}


static func torre(s: RefCounted, info: Dictionary) -> void:
	var T: GDScript = load("res://scripts/Bichos2.gd")
	var o := Vector3.ZERO
	# corona de las patas, faldón y tubo de planchas
	T._torno(s, o, [[1.95, 0.3], [1.98, 0.92], [2.16, 1.12], [2.52, 1.16], [2.60, 1.34], [2.72, 1.36], [2.78, T_R]], HIE, M.METAL, 24)
	T._torno(s, o, [[2.76, T_R], [3.2, T_R], [3.9, T_R], [4.5, T_R], [4.62, T_R - 0.02]], M.PINTA, M.PANEL, 28)
	T._torno(s, o, [[4.60, T_R], [4.62, T_R + 0.07], [4.74, T_R + 0.07], [4.78, T_R - 0.04], [4.92, T_R - 0.10], [4.93, 0.2]], HIE, M.METAL, 28)
	# cinchos y costuras con sus remaches
	for y in [2.86, 3.72, 4.50]:
		T._torno(s, o, [[y - 0.05, T_R + 0.004], [y - 0.05, T_R + 0.028], [y + 0.05, T_R + 0.028], [y + 0.05, T_R + 0.004]], M.PINTA, M.PANEL, 28)
		for k in 28:
			var a := TAU * k / 28.0
			var d := Vector3(cos(a), 0, sin(a))
			M.t(s, d * (T_R + 0.02) + Vector3(0, y, 0), d * (T_R + 0.045) + Vector3(0, y, 0), 0.026, 0.02, ACERO, 5, M.METAL)
	for k in 6:
		var a := TAU * (k + 0.5) / 6.0
		var d := Vector3(cos(a), 0, sin(a))
		var x := Vector3(-sin(a), 0, cos(a))
		for q in [[3.29, 0.38], [4.11, 0.34]]:
			M.co(s, d * (T_R + 0.012) + Vector3(0, q[0], 0), x * 0.05, Vector3(0, q[1], 0), d * 0.012, HIE, M.METAL)
	# franja de peligro abajo y dos tiras del color crema
	for k in 24:
		if k % 2 == 0:
			var a := TAU * k / 24.0
			var b := TAU * (k + 1) / 24.0
			var c := TAU * (k + 1.0) / 24.0
			var p := func(an: float, y: float) -> Vector3: return Vector3(cos(an) * (T_R + 0.012), y, sin(an) * (T_R + 0.012))
			s.cuad(p.call(a, 2.94), p.call(b, 2.94), p.call(c + 0.13, 3.10), p.call(a + 0.13, 3.10), AMAR, M.ESMALTE, Vector3(cos(a), 0, sin(a)))
	# puerta de delante con su ojo de buey, escalerilla y foco
	M.redonda(s, Vector3(0, 3.42, T_R + 0.01), Vector3(0.72, 1.02, 0.12), 0.05, HIE)
	M.redonda(s, Vector3(0, 3.42, T_R + 0.05), Vector3(0.60, 0.90, 0.10), 0.05, M.PINTA)
	M.t(s, Vector3(0, 3.64, T_R + 0.09), Vector3(0, 3.64, T_R + 0.15), 0.19, 0.18, COBRE, 18, M.CROMO_C, M.CROMO_C)
	M.t(s, Vector3(0, 3.64, T_R + 0.15), Vector3(0, 3.64, T_R + 0.165), 0.145, 0.14, Color(1.0, 0.78, 0.35, 0.75), 18, M.LISA, M.LISA)
	for k in 8:
		var a := TAU * k / 8.0
		M.t(s, Vector3(cos(a) * 0.17, 3.64 + sin(a) * 0.17, T_R + 0.14), Vector3(cos(a) * 0.17, 3.64 + sin(a) * 0.17, T_R + 0.165), 0.014, 0.012, HIE, 5, M.METAL)
	M.t(s, Vector3(0.2, 3.24, T_R + 0.1), Vector3(0.2, 3.24, T_R + 0.17), 0.075, 0.075, COBRE, 12, M.CROMO_C, M.CROMO_C)
	for k in 5:
		M.t(s, Vector3(-0.17, 1.9 + k * 0.2, T_R + 0.18 - k * 0.012), Vector3(0.17, 1.9 + k * 0.2, T_R + 0.18 - k * 0.012), 0.016, 0.016, ACERO, 5, M.METAL)
	for x in [-0.17, 0.17]:
		M.t(s, Vector3(x, 1.85, T_R + 0.18), Vector3(x, 2.86, T_R + 0.10), 0.018, 0.018, ACERO, 5, M.METAL)
	for l in [-1.0, 1.0]:
		_B().farol(s, Vector3(l * 0.72, 4.22, T_R - 0.10), 0.15)
		# barbetas de las torretas de bola
		M.t(s, Vector3(l * (T_R - 0.12), T_BOLA.y, T_BOLA.z), Vector3(l * (T_R + 0.10), T_BOLA.y, T_BOLA.z), 0.56, 0.50, HIE, 20, M.METAL, M.PLASTICO)
		for k in 12:
			var a := TAU * k / 12.0
			M.t(s, Vector3(l * (T_R + 0.07), T_BOLA.y + cos(a) * 0.47, T_BOLA.z + sin(a) * 0.47), Vector3(l * (T_R + 0.13), T_BOLA.y + cos(a) * 0.47, T_BOLA.z + sin(a) * 0.47), 0.026, 0.02, ACERO, 5, M.METAL)
		# chimeneas de latón atrás, con sus codos
		var x: float = l * 0.50
		M.t(s, Vector3(x, 2.9, -T_R + 0.02), Vector3(x, 2.9, -T_R - 0.24), 0.11, 0.11, COBRE, 12, M.CROMO_C)
		M.bola(s, Vector3(x, 2.9, -T_R - 0.24), Vector3(0.125, 0.125, 0.125), COBRE, 10, M.CROMO_C)
		M.t(s, Vector3(x, 2.9, -T_R - 0.24), Vector3(x, 5.1, -T_R - 0.30), 0.11, 0.10, COBRE, 12, M.CROMO_C)
		for y in [3.4, 4.3]:
			M.t(s, Vector3(x, float(y) - 0.04, -T_R - 0.27), Vector3(x, float(y) + 0.04, -T_R - 0.27), 0.135, 0.135, HIE, 12, M.METAL)
			M.b(s, Vector3(x, y, -T_R - 0.10), Vector3(0.05, 0.05, 0.3), HIE)
		M.t(s, Vector3(x, 5.1, -T_R - 0.30), Vector3(x + l * 0.05, 5.42, -T_R - 0.40), 0.11, 0.17, HIE, 12, M.METAL, M.PLASTICO)
		# cajas de herramientas y cuerda en los costados de atrás
		M.redonda(s, Vector3(l * 0.98, 3.30, -0.88), Vector3(0.42, 0.42, 0.34), 0.05, Color(0.45, 0.30, 0.18), [M.MADERA, M.MADERA, M.MADERA, M.MADERA])
		M.b(s, Vector3(l * 0.98, 3.30, -0.88), Vector3(0.44, 0.06, 0.36), HIE, 0, 0, 0, false, M.METAL)
	# rejilla del motor y piloto atrás
	M.b(s, Vector3(0, 3.55, -T_R - 0.02), Vector3(0.62, 0.8, 0.10), Color.WHITE, 0, 0, 0, false, M.RADIADOR)
	M.b(s, Vector3(0, 4.12, -T_R - 0.04), Vector3(0.36, 0.09, 0.08), M.C_ROJO, 0, 0, 0, false, M.PILOTO_H)
	for k in 6:
		# anclajes de las caderas
		var p: Vector3 = (torre_patas()["patas"][k] as Dictionary)["cad"]
		var d := Vector3(p.x, 0, p.z).normalized()
		var x := Vector3(-d.z, 0, d.x)
		for f in [-1.0, 1.0]:
			M.co(s, p + d * 0.02 + x * f * 0.2, x * 0.035, Vector3(0, 0.22, 0), d * 0.20, HIE, M.METAL)
	info["radio"] = 0.6
	info["techo"] = 5.8
	info["alto_real"] = 6.2
	info["capo"] = 2.4
	info["ruedas"] = [Vector3(1.5, 0.6, 1.5), Vector3(-1.5, 0.6, 1.5), Vector3(1.5, 0.6, -1.5), Vector3(-1.5, 0.6, -1.5)]
	info["escapes"] = [Vector3(0.55, 5.5, -T_R - 0.42), Vector3(-0.55, 5.5, -T_R - 0.42)]
	info["ancho_rueda"] = 0.5
	info["largo"] = 5.2
	info["ancho"] = 4.4
	info["bidones"] = Vector3(0, 2.9, -1.6)
	info["ruedas_visibles"] = false
	info["orugas_propias"] = true
	info["patas"] = torre_patas()


## Cúpula con visera, mirillas, cañón corto y vigía (cero en el eje, y = T_GIRO)
static func _cupula(s: RefCounted) -> void:
	var T: GDScript = load("res://scripts/Bichos2.gd")
	var o := Vector3.ZERO
	T._torno(s, o, [[0.0, 1.0], [0.02, 1.42], [0.09, 1.44], [0.15, 1.30], [0.36, 1.16], [0.58, 0.90], [0.74, 0.55], [0.80, 0.18], [0.80, 0.02]], M.PINTA, M.TECHO, 28)
	for k in 24:
		var a := TAU * k / 24.0
		var d := Vector3(cos(a), 0, sin(a))
		M.t(s, d * 1.375 + Vector3(0, 0.10, 0), d * 1.36 + Vector3(0, 0.145, 0), 0.03, 0.022, ACERO, 5, M.METAL)
	for k in 7:
		var a := deg_to_rad(-75.0 + k * 25.0 + 90.0) if k != 3 else 99.0
		if a > 50.0:
			continue
		var d := Vector3(cos(a), 0, sin(a))
		var x := Vector3(-sin(a), 0, cos(a))
		M.co(s, d * 1.21 + Vector3(0, 0.30, 0), x * 0.13, Vector3(0, 0.05, 0) - d * 0.03, d * 0.05, HIE, M.METAL)
		M.co(s, d * 1.25 + Vector3(0, 0.29, 0), x * 0.095, Vector3(0, 0.022, 0), d * 0.02, Color(0.45, 0.9, 1.0, 0.75), M.LISA)
	# escotilla con el vigía asomado y su barandilla
	M.t(s, Vector3(0, 0.72, -0.28), Vector3(0, 0.92, -0.28), 0.36, 0.35, HIE, 18, M.METAL, M.PLASTICO)
	M.co(s, Vector3(0, 1.10, -0.68), Vector3(0.32, 0, 0), Vector3(0, 0.30, -0.06), Vector3(0, 0.006, 0.03), M.PINTA, M.PANEL)
	Fig.mete(s, "pas_2", Transform3D(Basis(), Vector3(0, 0.70, -0.28)), M.CARTON)
	M.t(s, Vector3(0.7, 0.5, -0.5), Vector3(0.85, 2.3, -0.75), 0.016, 0.005, NEGRO, 5)
	M.bola(s, Vector3(-0.55, 0.72, -0.35), Vector3(0.12, 0.12, 0.12), Color(1.0, 0.55, 0.1, 0.75), 10, M.LISA)


static func _canon_t(s: RefCounted) -> void:
	# mantelete redondo y cañón corto de boca ancha
	M.bola(s, Vector3(0, 0, 0), Vector3(0.36, 0.30, 0.30), HIE, 16, M.METAL)
	M.t(s, Vector3(0, 0, 0.1), Vector3(0, 0, 0.62), 0.22, 0.20, M.PINTA, 16, M.PANEL)
	M.t(s, Vector3(0, 0, 0.62), Vector3(0, 0, 1.35), 0.155, 0.145, HIE, 16, M.METAL)
	M.t(s, Vector3(0, 0, 1.30), Vector3(0, 0, 1.62), 0.20, 0.22, ACERO, 16, M.METAL, M.PLASTICO)
	M.t(s, Vector3(0, 0, 1.60), Vector3(0, 0, 1.625), 0.145, 0.145, Color(0.02, 0.02, 0.02), 14, M.PLASTICO, M.PLASTICO)
	for z in [0.66, 0.95]:
		M.t(s, Vector3(0, 0, z), Vector3(0, 0, float(z) + 0.06), 0.175, 0.175, COBRE, 16, M.CROMO_C)


## Torreta de bola: cinco tubos en rueda que giran, apuntando a +z
static func _bola_t(s: RefCounted) -> void:
	M.bola(s, Vector3.ZERO, Vector3(0.40, 0.40, 0.40), M.PINTA, 18, M.PANEL)
	M.t(s, Vector3(0, 0, 0.28), Vector3(0, 0, 0.46), 0.22, 0.18, HIE, 16, M.METAL)
	for k in 8:
		var a := TAU * k / 8.0
		M.t(s, Vector3(cos(a) * 0.25, sin(a) * 0.25, 0.27), Vector3(cos(a) * 0.255, sin(a) * 0.255, 0.31), 0.022, 0.018, ACERO, 5, M.METAL)


static func _tubos_t(s: RefCounted) -> void:
	for k in 5:
		var a := TAU * k / 5.0
		var p := Vector3(cos(a), sin(a), 0) * 0.085
		M.t(s, p + Vector3(0, 0, 0.40), p + Vector3(0, 0, 1.10), 0.034, 0.030, ACERO, 8, M.METAL, M.PLASTICO)
	for z in [0.56, 0.84, 1.04]:
		M.t(s, Vector3(0, 0, z), Vector3(0, 0, float(z) + 0.05), 0.135, 0.135, HIE, 14, M.METAL, M.METAL)


## Patas de la torre: muslo con su pistón y espinilla acorazada que acaba en un pie redondo
static func pata_torre(s: RefCounted, cual: int) -> void:
	if cual == 0:
		M.t(s, Vector3(-0.2, 0, 0), Vector3(0.2, 0, 0), 0.19, 0.19, HIE, 14, M.METAL, M.METAL)
		M.redonda(s, Vector3(0, -0.72, 0.02), Vector3(0.30, 1.18, 0.34), 0.08, M.PINTA)
		M.b(s, Vector3(0, -0.72, 0.2), Vector3(0.2, 0.9, 0.04), HIE, 0, 0, 0, false, M.METAL)
		for y in [-0.36, -1.08]:
			M.t(s, Vector3(-0.17, y, 0.02), Vector3(0.17, y, 0.02), 0.035, 0.035, ACERO, 6, M.METAL, M.METAL)
		M.t(s, Vector3(0, -0.12, -0.24), Vector3(0, -0.74, -0.27), 0.065, 0.065, AMAR, 10, M.ESMALTE)
		M.t(s, Vector3(0, -0.70, -0.27), Vector3(0, -1.34, -0.20), 0.038, 0.038, ACERO, 8, M.CROMO_C)
	else:
		M.t(s, Vector3(-0.22, 0, 0), Vector3(0.22, 0, 0), 0.17, 0.17, HIE, 14, M.METAL, M.METAL)
		M.t(s, Vector3(-0.24, 0, 0), Vector3(0.24, 0, 0), 0.075, 0.075, COBRE, 10, M.CROMO_C, M.CROMO_C)
		M.t(s, Vector3(0, -0.05, 0), Vector3(0, -0.45, 0.02), 0.13, 0.15, HIE, 12, M.METAL)
		# espinilla: tres anillos de plancha, cada uno más ancho
		for q in [[-0.30, -0.86, 0.17, 0.24], [-0.80, -1.36, 0.225, 0.285], [-1.30, -1.84, 0.27, 0.33]]:
			M.t(s, Vector3(0, q[0], 0.02), Vector3(0, q[1], 0.02), q[2], q[3], M.PINTA, 14, M.PANEL, M.PLASTICO)
			M.t(s, Vector3(0, float(q[1]) + 0.05, 0.02), Vector3(0, q[1], 0.02), float(q[3]) + 0.012, float(q[3]) + 0.018, HIE, 14, M.METAL)
			for k in 6:
				var a := TAU * k / 6.0 + 0.3
				var d := Vector3(cos(a), 0, sin(a))
				M.t(s, d * (float(q[3]) - 0.02) + Vector3(0, float(q[1]) + 0.12, 0.02), d * (float(q[3]) + 0.02) + Vector3(0, float(q[1]) + 0.12, 0.02), 0.024, 0.018, ACERO, 5, M.METAL)
		M.t(s, Vector3(0, -1.80, 0.02), Vector3(0, -2.02, 0.02), 0.20, 0.22, HIE, 12, M.METAL)
		M.t(s, Vector3(0, -2.02, 0.02), Vector3(0, -2.12, 0.02), 0.34, 0.40, ACERO, 16, M.METAL)
		M.t(s, Vector3(0, -2.12, 0.02), Vector3(0, -2.20, 0.02), 0.40, 0.37, NEGRO, 16, M.PLASTICO, M.PLASTICO)


# ------------------------------------------------------------------ escarabajo rinoceronte

const E_Y := 2.12                   # altura del centro del cuerpo
const E_R := 0.56                   # ruedas
const E_X := 1.92
const E_ZD := 1.62
const E_ZT := -1.72
const E_LOMO := [[-2.02, 2.06, 0.05, 0.03], [-1.92, 2.10, 0.62, 0.36], [-1.5, 2.20, 1.10, 0.70], [-0.8, 2.32, 1.36, 0.94], [0.0, 2.34, 1.36, 0.96], [0.5, 2.28, 1.24, 0.84], [0.85, 2.18, 1.02, 0.66], [0.98, 2.14, 0.86, 0.52], [1.0, 2.14, 0.05, 0.05]]
const E_CAB := [[0.80, 2.02, 0.80, 0.46], [1.15, 1.98, 0.84, 0.48], [1.5, 1.90, 0.70, 0.40], [1.78, 1.80, 0.44, 0.26], [1.90, 1.76, 0.20, 0.13], [1.93, 1.75, 0.02, 0.02]]


static func escarabajo(s: RefCounted, info: Dictionary) -> void:
	# panza y bastidor
	C.casco(s, [[-1.8, 1.72, 0.05, 0.05], [-1.7, 1.74, 0.7, 0.2], [-0.8, 1.66, 0.98, 0.30], [0.6, 1.66, 0.96, 0.30], [1.4, 1.70, 0.66, 0.24], [1.6, 1.72, 0.05, 0.05]], 3.0, 10, 16, HIE, M.METAL)
	# élitros: dos medias conchas con su junta en medio y nervios
	C.casco(s, E_LOMO, 2.25, 20, 28, M.PINTA, M.TECHO)
	C.junta(s, E_LOMO, 2.25, -1.95, 0.9, PI * 0.5, PI * 0.5, 0.035, NEGRO, 16, M.PLASTICO, -0.012)
	for l in [0.0, 1.0]:
		var q := func(a: float) -> float: return a if l == 0.0 else PI - a
		for a in [0.30, 0.38]:
			C.junta(s, E_LOMO, 2.25, -1.7, 0.72, q.call(PI * float(a)), q.call(PI * float(a)), 0.02, NEGRO, 14, M.PLASTICO, -0.004)
		# plancha de la aleta del lomo, con remaches, y la franja de peligro
		C.trozo(s, E_LOMO, 2.25, -1.35, 0.35, q.call(PI * 0.03), q.call(PI * 0.13), HIE, M.METAL, 0.022, 10, 3)
		for k in 9:
			var p := C.sup(E_LOMO, -1.28 + k * 0.195, q.call(PI * 0.115), 2.25, 0.03)
			M.bola(s, p, Vector3(0.026, 0.026, 0.026), ACERO, 5, M.METAL)
		for k in 6:
			C.trozo(s, E_LOMO, 2.25, -1.25 + k * 0.27, -1.12 + k * 0.27, q.call(PI * 0.04), q.call(PI * 0.095), AMAR, M.ESMALTE, 0.032, 2, 2, 0.0, 0.10)
		# tomas de aire detrás y escotillas
		C.trozo(s, E_LOMO, 2.25, -1.62, -1.28, q.call(PI * 0.20), q.call(PI * 0.34), Color.WHITE, M.RADIADOR, 0.02, 3, 4)
		C.trozo(s, E_LOMO, 2.25, -0.55, -0.02, q.call(PI * 0.41), q.call(PI * 0.475), HIE, M.DIAMANTE, 0.018, 3, 3)
	# collar entre el lomo y la cabeza
	C.casco(s, [[0.72, 2.10, 0.05, 0.05], [0.76, 2.10, 1.0, 0.62], [0.96, 2.06, 0.98, 0.60], [1.02, 2.05, 0.82, 0.48], [1.03, 2.05, 0.05, 0.05]], 2.3, 6, 24, HIE, M.METAL)
	C.casco(s, E_CAB, 2.4, 12, 22, M.PINTA, M.PANEL)
	# ojos: dos domos con facetas y su aro
	for l in [-1.0, 1.0]:
		var c := Vector3(l * 0.62, 2.12, 1.32)
		var d := Vector3(l * 0.72, 0.42, 0.56).normalized()
		M.t(s, c - d * 0.10, c + d * 0.07, 0.29, 0.27, HIE, 18, M.METAL)
		M.bola(s, c + d * 0.05, Vector3(0.24, 0.24, 0.24), Color(1.0, 0.62, 0.12, 0.75), 14, M.PANAL)
		for k in 6:
			var a := TAU * k / 6.0
			var x := d.cross(Vector3.UP).normalized()
			var y := x.cross(d)
			M.t(s, c + d * 0.08 + (x * cos(a) + y * sin(a)) * 0.255, c + d * 0.27 + (x * cos(a) + y * sin(a)) * 0.10, 0.018, 0.014, HIE, 5, M.METAL)
		# mandíbulas de pinza con dientes
		var ant := Vector3(l * 0.34, 1.62, 1.62)
		for q in [[Vector3(l * 0.54, 1.52, 1.98), 0.11, 0.095], [Vector3(l * 0.48, 1.46, 2.32), 0.095, 0.07], [Vector3(l * 0.20, 1.44, 2.52), 0.07, 0.02]]:
			M.t(s, ant, q[0], q[1], q[2], ACERO, 10, M.METAL)
			M.bola(s, q[0], Vector3.ONE * float(q[2]), ACERO, 8, M.METAL)
			ant = q[0]
		M.t(s, Vector3(l * 0.48, 1.46, 2.20), Vector3(l * 0.30, 1.45, 2.26), 0.04, 0.008, ACERO, 6, M.METAL)
		# antenas con maza
		var an := [Vector3(l * 0.36, 2.22, 1.52), Vector3(l * 0.72, 2.72, 1.88), Vector3(l * 1.16, 2.92, 2.30)]
		M.t(s, an[0], an[1], 0.03, 0.022, NEGRO, 6)
		M.t(s, an[1], an[2], 0.022, 0.016, NEGRO, 6)
		M.bola(s, an[1], Vector3(0.036, 0.036, 0.036), COBRE, 6, M.CROMO_C)
		for k in 3:
			M.t(s, an[2] + Vector3(l * 0.02, 0.02, 0.03) * k, an[2] + Vector3(l * (0.18 - k * 0.03), 0.02 + k * 0.05, 0.16), 0.022, 0.034, COBRE, 6, M.CROMO_C)
		# escapes de atrás y pilotos
		M.t(s, Vector3(l * 0.42, 2.06, -1.72), Vector3(l * 0.46, 2.10, -2.22), 0.10, 0.13, COBRE, 12, M.CROMO_C, M.PLASTICO)
		M.b(s, C.sup(E_LOMO, -1.86, 0.35 if l > 0.0 else PI - 0.35, 2.25, 0.03), Vector3(0.16, 0.09, 0.07), M.C_ROJO, 0, 0, 0, false, M.PILOTO_H)
		# patas acorazadas: brazo, pistones y guardabarros que tapa la rueda
		for q in [[E_ZD, 0.62, 1.0], [E_ZT, -0.92, -1.0]]:
			var zr: float = q[0]
			var f: float = q[2]
			var a := Vector3(l * 0.86, 1.72, q[1])
			var b := Vector3(l * 1.62, 1.82, lerpf(q[1], zr, 0.72))
			var e := Vector3(l * E_X, E_R + 0.62, zr)
			M.bola(s, a, Vector3(0.26, 0.26, 0.26), HIE, 12, M.METAL)
			M.t(s, a, b, 0.17, 0.15, HIE, 12, M.METAL)
			M.bola(s, b, Vector3(0.21, 0.21, 0.21), COBRE, 12, M.CROMO_C)
			M.t(s, b, e, 0.15, 0.13, HIE, 10, M.METAL)
			var p0 := a + Vector3(0, -0.20, f * 0.12)
			var p1 := e + Vector3(-l * 0.10, 0.12, -f * 0.10)
			M.t(s, p0, p0.lerp(p1, 0.55), 0.075, 0.075, AMAR, 10, M.ESMALTE)
			M.t(s, p0.lerp(p1, 0.5), p1, 0.042, 0.042, ACERO, 8, M.CROMO_C)
			# caparazón de la pata: de la rodilla casi hasta el suelo
			var cap := [[-0.70, 0.0, 0.05, 0.05], [-0.64, 0.0, 0.17, 0.28], [-0.30, 0.0, 0.25, 0.52], [0.10, 0.0, 0.27, 0.60], [0.48, 0.0, 0.23, 0.50], [0.74, 0.0, 0.13, 0.26], [0.78, 0.0, 0.02, 0.02]]
			var n0: int = s.v.size()
			C.casco(s, cap, 2.5, 12, 16, M.PINTA, M.ALETA)
			# el eje z de la pieza pasa a ir de abajo arriba, algo echado hacia fuera
			var bb := Basis(Vector3(1, 0, 0), Vector3(0, 0, f), Vector3(l * 0.10, 1, 0).normalized())
			var tt := Transform3D(bb, Vector3(l * (E_X + 0.02), 1.22, zr + f * 0.10))
			for k in range(n0, s.v.size()):
				s.v[k] = tt * s.v[k]
				s.n[k] = (bb * s.n[k]).normalized()
			if bb.determinant() < 0.0:
				_vuelta(s, n0)
			M.co(s, Vector3(l * (E_X + 0.315), 1.36, zr + f * 0.1), Vector3(0.014, 0, 0), Vector3(-l * 0.02, 0.17, 0), Vector3(0, 0, 0.13), HIE, M.DIAMANTE)
			for k in 4:
				M.t(s, Vector3(l * (E_X + 0.28), 0.86 + k * 0.26, zr + f * 0.34), Vector3(l * (E_X + 0.33), 0.86 + k * 0.26, zr + f * 0.34), 0.022, 0.018, ACERO, 5, M.METAL)
	# el cuerno: base, y el cañón va suelto porque retrocede
	M.t(s, Vector3(0, 2.02, 1.36), Vector3(0, 2.20, 1.66), 0.34, 0.27, HIE, 16, M.METAL)
	# escotilla con tapa abierta y el conductor asomado detrás
	var ho := C.sup(E_LOMO, 0.30, PI * 0.5, 2.25, 0.0)
	M.t(s, ho + Vector3(0, -0.1, 0), ho + Vector3(0, 0.12, 0), 0.38, 0.36, HIE, 18, M.METAL, M.PLASTICO)
	M.co(s, ho + Vector3(0, 0.36, -0.40), Vector3(0.33, 0, 0), Vector3(0, 0.30, -0.08), Vector3(0, 0.008, 0.03), M.PINTA, M.PANEL)
	Fig.mete(s, "pas_2", Transform3D(Basis(), ho + Vector3(0, -0.08, 0.0)), M.CARTON)
	M.t(s, ho + Vector3(-0.62, -0.05, -0.7), ho + Vector3(-0.72, 1.7, -0.95), 0.014, 0.005, NEGRO, 5)
	info["radio"] = E_R
	info["rueda_fija"] = "aro_gordo"
	info["techo"] = 3.3
	info["alto_real"] = 4.0
	info["capo"] = 2.1
	info["ruedas"] = [Vector3(E_X, E_R, E_ZD), Vector3(-E_X, E_R, E_ZD), Vector3(E_X, E_R, E_ZT), Vector3(-E_X, E_R, E_ZT)]
	info["escapes"] = [Vector3(0.46, 2.1, -2.3), Vector3(-0.46, 2.1, -2.3)]
	info["ancho_rueda"] = 0.34
	info["largo"] = 5.0
	info["ancho"] = 4.3
	info["bidones"] = Vector3(0, 2.0, -2.1)


## Da la vuelta a los triángulos desde el vértice n0 (después de reflejar una pieza)
static func _vuelta(s: RefCounted, n0: int) -> void:
	for i in range(0, s.ix.size(), 3):
		if s.ix[i] >= n0:
			var q: int = s.ix[i + 1]
			s.ix[i + 1] = s.ix[i + 2]
			s.ix[i + 2] = q


## Cañón con forma de cuerno: sube, se curva y se abre en la boca (cero en la base)
static func _cuerno(s: RefCounted) -> void:
	var p := [Vector3(0, 0, 0), Vector3(0, 0.20, 0.36), Vector3(0, 0.36, 0.78), Vector3(0, 0.44, 1.22), Vector3(0, 0.46, 1.66), Vector3(0, 0.45, 1.95)]
	var r := [0.25, 0.225, 0.195, 0.165, 0.145, 0.14]
	for i in 5:
		M.t(s, p[i], p[i + 1], r[i], r[i + 1], M.PINTA if i < 3 else HIE, 16, M.PANEL if i < 3 else M.METAL)
		if i > 0:
			var d: Vector3 = (p[i + 1] - p[i]).normalized() * 0.035
			M.t(s, p[i] - d, p[i] + d, float(r[i]) + 0.03, float(r[i]) + 0.03, COBRE, 16, M.CROMO_C)
	M.t(s, p[5], p[5] + Vector3(0, -0.005, 0.26), 0.18, 0.21, ACERO, 16, M.METAL, M.PLASTICO)
	M.t(s, p[5] + Vector3(0, -0.005, 0.25), p[5] + Vector3(0, -0.005, 0.268), 0.135, 0.135, Color(0.02, 0.02, 0.02), 14, M.PLASTICO, M.PLASTICO)
	# segundo cuerno, pequeño, de adorno
	M.t(s, Vector3(0, 0.36, 0.72), Vector3(0, 0.80, 0.80), 0.09, 0.05, ACERO, 10, M.METAL)
	M.t(s, Vector3(0, 0.80, 0.80), Vector3(0, 1.02, 1.0), 0.05, 0.006, ACERO, 10, M.METAL)


## Rueda de radio 1: goma maciza con tacos y tapa abombada
static func rueda_gorda(s: RefCounted) -> void:
	var e := Vector3(1, 0, 0)
	M.t(s, -e * 0.5, e * 0.5, 0.94, 0.94, Color(0.13, 0.13, 0.14), 22, M.PLASTICO, M.PLASTICO)
	for i in 18:
		var a := TAU * i / 18.0
		var d := Vector3(0, cos(a), sin(a))
		var x := Vector3(0, -sin(a), cos(a))
		for l in [-1.0, 1.0]:
			M.co(s, d * 0.955 + e * l * 0.25 + x * 0.04 * l, e * 0.23 + x * 0.04 * l, x * 0.075, d * 0.05, Color(0.17, 0.17, 0.18), M.PLASTICO)
	for l in [-1.0, 1.0]:
		M.t(s, e * l * 0.5, e * l * 0.58, 0.66, 0.60, Color(0.52, 0.54, 0.46), 20, M.METAL, M.METAL)
		M.t(s, e * l * 0.58, e * l * 0.68, 0.30, 0.22, ACERO, 14, M.METAL, M.METAL)
		for k in 8:
			var a := TAU * k / 8.0
			M.t(s, Vector3(l * 0.56, cos(a) * 0.45, sin(a) * 0.45), Vector3(l * 0.63, cos(a) * 0.45, sin(a) * 0.45), 0.06, 0.05, COBRE, 6, M.CROMO_C)


# ------------------------------------------------------------------ partes sueltas y movimiento

static func partes(tipo: String, pon: Callable, r: Array) -> void:
	match tipo:
		"moto_oruga":
			r.append({"id": "chica", "m": Fig.malla("mot_chica"), "mat": Fig.material(), "t": Transform3D(Basis(), SILLIN)})
			pon.call("banderin", Transform3D(Basis(), Vector3(-0.29, 2.22, -1.39)), _banderin)
		"torre_andante":
			pon.call("torre", Transform3D(Basis(), Vector3(0, T_GIRO, 0)), _cupula)
			pon.call("canon", Transform3D(Basis(), Vector3(0, T_GIRO + 0.34, 1.02)), _canon_t)
			for l in [1.0, -1.0]:
				var n := "i" if l > 0.0 else "d"
				var t := Transform3D(Basis(Vector3.UP, l * PI * 0.5), Vector3(l * (T_BOLA.x + 0.06), T_BOLA.y, T_BOLA.z))
				pon.call("bola_" + n, t, _bola_t)
				pon.call("tubos_" + n, t, _tubos_t)
		"escarabajo":
			pon.call("canon", Transform3D(Basis(), Vector3(0, 2.20, 1.62)), _cuerno)


static func mueve(d: RefCounted, tipo: String, c: CocheSim, dt: float) -> void:
	var t: float = d._t
	var sube := float(d.info.get("sube", 0.0))
	match tipo:
		"moto_oruga":
			# se echa a la curva y agacha la cabeza cuando corre
			var lat := c.lat_acel if c != null else 4.0 * sin(t * 0.7)
			var v := clampf(absf(c.vf) / 40.0, 0.0, 1.0) if c != null else 0.0
			d._incl = lerpf(d._incl, clampf(-lat * 0.035, -0.28, 0.28), minf(1.0, dt * 5.0))
			var bote := 0.012 * sin(t * 23.0) * v
			(d.p["chica"] as Node3D).transform = Transform3D(Basis(Vector3(0, 0, 1), d._incl) * Basis(Vector3.RIGHT, 0.02 + 0.05 * v + 0.015 * sin(t * 1.8)), SILLIN + Vector3(0, sube + bote, 0))
			d._pon("banderin", Basis(Vector3.UP, 0.35 * sin(t * (4.0 + 12.0 * v)) * (0.4 + 0.6 * v)))
		"torre_andante", "escarabajo":
			if c != null:
				if c.municion < int(d._giro):
					d._k = 1.0
				d._giro = float(c.municion)
			elif fmod(t, 5.0) < dt:
				d._k = 1.0
			d._k = maxf(0.0, d._k - dt * 1.4)
			if tipo == "escarabajo":
				d._pon("canon", Basis(Vector3.RIGHT, -0.10 * d._k * d._k), Vector3(0, -0.10, -0.42) * d._k * d._k)
				return
			# la cúpula apunta sola y las torretas de los lados siguen a quien tengan al lado
			var quiere: float = c.torre_yaw if c != null else 0.9 * sin(t * 0.5)
			if c != null and d._k <= 0.0:
				c.torre_yaw = lerpf(c.torre_yaw, 0.0, minf(1.0, dt * 0.6))
			d._incl = lerp_angle(d._incl, quiere, minf(1.0, dt * (14.0 if d._k > 0.6 else 5.0)))
			var b := Basis(Vector3.UP, d._incl)
			var eje := Vector3(0, T_GIRO + sube, 0)
			(d.p["torre"] as Node3D).transform = Transform3D(b, eje)
			(d.p["canon"] as Node3D).transform = Transform3D(b, eje + b * Vector3(0, 0.34, 1.02 - 0.45 * d._k * d._k))
			for k in 2:
				var l := 1.0 if k == 0 else -1.0
				var n := "i" if k == 0 else "d"
				var aim := 0.35 * sin(t * 0.8 + k * 2.0)
				var baja := 0.12
				var tiro := 9.0
				if c != null:
					var o = c.mafia[k]
					if o != null:
						var q: Vector3 = c.base.inverse() * ((o as CocheSim).pos - c.pos)
						aim = clampf(atan2(q.z, absf(q.x)), -0.9, 0.9)
						baja = clampf(atan2(T_BOLA.y - 0.8 - q.y, Vector2(q.x, q.z).length()), -0.2, 0.7)
					tiro = c.mafia_t[k]
				if not d.reposo.has("aim_%d" % k):
					d.reposo["aim_%d" % k] = Vector2.ZERO
					d.reposo["gira_%d" % k] = 0.0
				var a: Vector2 = (d.reposo["aim_%d" % k] as Vector2).lerp(Vector2(aim, baja), minf(1.0, dt * 8.0))
				d.reposo["aim_%d" % k] = a
				d.reposo["gira_%d" % k] = float(d.reposo["gira_%d" % k]) + dt * (26.0 if tiro < 0.5 else 1.5)
				var x := Transform3D(Basis(Vector3.UP, l * (PI * 0.5 - a.x)) * Basis(Vector3.RIGHT, a.y), Vector3(l * (T_BOLA.x + 0.06), T_BOLA.y + sube, T_BOLA.z))
				(d.p["bola_" + n] as Node3D).transform = x
				(d.p["tubos_" + n] as Node3D).transform = x * Transform3D(Basis(Vector3(0, 0, 1), d.reposo["gira_%d" % k]), Vector3(0, 0, -0.06 * exp(-tiro * 25.0)))


## Desde dónde salen las balas de las ametralladoras automáticas (ver Carrera._mafiosos)
static func bocas(tipo: String) -> Array:
	if tipo == "moto_oruga":
		return [Vector3(0.30, 1.47, 1.8), Vector3(-0.30, 1.47, 1.8), Vector3(0.30, 1.47, 1.8), Vector3(-0.30, 1.47, 1.8)]
	return [Vector3(2.3, T_BOLA.y - 0.1, 0.15), Vector3(-2.3, T_BOLA.y - 0.1, 0.15), Vector3(2.3, T_BOLA.y - 0.1, 0.0), Vector3(-2.3, T_BOLA.y - 0.1, 0.0)]
