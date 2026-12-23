extends RefCounted
## Dos de feria y de campo: el camión de los cerdos (jaula de dos pisos, con los gorrinos asomando el morro) y la furgoneta que lleva
## encima una noria de verdad, girando y encendida.

const M := preload("res://scripts/Malla.gd")
const C := preload("res://scripts/Chapa.gd")
const Fig := preload("res://scripts/Figuras.gd")
const HIE := Color(0.22, 0.22, 0.24)
const NEGRO := Color(0.07, 0.07, 0.08)
const ACERO := Color(0.72, 0.73, 0.75)
const CROMO := Color(0.88, 0.89, 0.91)
const LUNA := Color(0.07, 0.10, 0.13)
const CREMA := Color(0.97, 0.93, 0.83)
const PAJA := Color(0.93, 0.76, 0.38)
const ROSA := Color(0.96, 0.62, 0.62)

# ------------------------------------------------------------------ el camión de los cerdos

const CAB := [[1.50, 1.80, 0.03, 0.02], [1.515, 1.80, 0.96, 0.84], [1.62, 1.80, 1.04, 0.93], [2.10, 1.80, 1.05, 0.94], [2.34, 1.75, 1.03, 0.87], [2.62, 1.60, 0.99, 0.66], [2.86, 1.45, 0.92, 0.46], [2.95, 1.42, 0.84, 0.38], [2.97, 1.42, 0.03, 0.02]]
const CAPO := [[2.55, 1.20, 0.70, 0.62], [2.9, 1.20, 0.69, 0.60], [3.4, 1.17, 0.63, 0.54], [3.72, 1.12, 0.55, 0.45], [3.86, 1.09, 0.44, 0.34], [3.90, 1.08, 0.03, 0.02]]
const ALA := [[2.08, 0.66, 0.03, 0.02], [2.12, 0.68, 0.24, 0.20], [2.42, 0.93, 0.27, 0.27], [2.80, 1.10, 0.28, 0.29], [3.15, 1.13, 0.28, 0.30], [3.50, 1.03, 0.27, 0.32], [3.78, 0.86, 0.22, 0.26], [3.86, 0.80, 0.03, 0.02]]
const J0 := 1.32          # la jaula, de aquí…
const J1 := -3.52         # …a aquí
const JX := 1.10
const PISOS := [1.00, 2.12]
const TRAMOS := 5
## [piso, tramo, lado]: a un lado y a otro, al tresbolillo
const CERDOS := [[0, 0, 1.0], [0, 1, -1.0], [0, 2, 1.0], [0, 3, -1.0], [0, 4, 1.0], [1, 0, -1.0], [1, 1, 1.0], [1, 2, -1.0], [1, 3, 1.0], [1, 4, -1.0]]


static func _nuca(k: int) -> Vector3:
	var q: Array = CERDOS[k]
	return Vector3(float(q[2]) * (JX - 0.17), float(PISOS[q[0]]) + 0.62, lerpf(J0, J1, (float(q[1]) + 0.5) / TRAMOS))


static func cerdos(s: RefCounted, info: Dictionary) -> void:
	var e := 3.4
	# bastidor, guardabarros de atrás y bajos
	for x in [-0.42, 0.42]:
		M.b(s, Vector3(x, 0.74, -0.2), Vector3(0.14, 0.22, 7.0), HIE)
	M.b(s, Vector3(0, 0.62, 2.6), Vector3(1.5, 0.3, 2.1), NEGRO)
	C.casco(s, CAPO, 2.7, 10, 20, M.PINTA, M.PANEL)
	C.casco(s, CAB, 4.2, 18, 28, M.PINTA, M.PANEL)
	for l in [-1.0, 1.0]:
		C.casco(s, ALA, 2.6, 16, 18, M.PINTA, M.ESMALTE, l * 0.80)
		M.t(s, Vector3(l * 0.62, 0.55, 3.0), Vector3(l * 1.095, 0.55, 3.0), 0.60, 0.60, NEGRO, 20, M.PLASTICO, M.PLASTICO)
		# estribo con chapa de rombos y depósito
		M.b(s, Vector3(l * 0.98, 0.56, 1.86), Vector3(0.34, 0.07, 0.66), ACERO, 0, 0, 0, false, M.DIAMANTE)
		M.t(s, Vector3(l * 0.86, 0.66, 1.2), Vector3(l * 0.86, 0.66, 0.15), 0.25, 0.25, CROMO, 14, M.METAL, M.METAL)
		for z in [1.0, 0.35]:
			M.t(s, Vector3(l * 0.86, 0.66, z), Vector3(l * 0.86, 0.66, z - 0.05), 0.262, 0.262, NEGRO, 14)
		var q := func(a: float) -> float: return a if l > 0.0 else PI - a
		# ventanilla con su marco, puerta marcada y tirador; franja crema
		C.trozo(s, CAB, 4.2, 1.70, 2.36, q.call(0.12), q.call(0.70), LUNA, M.VIDRIO, 0.012, 5, 5)
		C.junta(s, CAB, 4.2, 1.70, 2.36, q.call(0.10), q.call(0.10), 0.016, CROMO, 6, M.CROMO_C, 0.012)
		C.junta(s, CAB, 4.2, 1.70, 1.70, q.call(0.10), q.call(0.72), 0.014, CROMO, 6, M.CROMO_C, 0.012)
		C.trozo(s, CAB, 4.2, 1.56, 2.80, q.call(-0.20), q.call(-0.02), CREMA, M.ESMALTE, 0.010, 10, 3)
		for z in [1.66, 2.42]:
			C.junta(s, CAB, 4.2, z, z, q.call(0.05), q.call(-0.75), 0.008, NEGRO, 6, M.PLASTICO, 0.010)
		M.b(s, C.sup(CAB, 1.80, q.call(-0.28), 4.2, 0.02), Vector3(0.03, 0.035, 0.16), CROMO, 0, 0, 0, false, M.CROMO_C)
		# retrovisor de vaquero
		var pr := C.sup(CAB, 2.36, q.call(0.30), 4.2)
		M.t(s, pr, pr + Vector3(l * 0.24, 0.16, 0.10), 0.016, 0.016, CROMO, 6, M.CROMO_C)
		M.redonda(s, pr + Vector3(l * 0.27, 0.05, 0.10), Vector3(0.17, 0.36, 0.06), 0.03, CROMO, [M.CROMO_C, M.CROMO_C, M.CROMO_C, M.CROMO_C])
		# faros saltones con sus pestañas
		M.t(s, Vector3(l * 0.80, 1.10, 3.46), Vector3(l * 0.80, 1.10, 3.80), 0.10, 0.175, CROMO, 16, M.CROMO_C, M.CROMO_C)
		M.t(s, Vector3(l * 0.80, 1.10, 3.795), Vector3(l * 0.80, 1.10, 3.83), 0.155, 0.13, M.C_FARO, 16, M.FARO_R, M.FARO_R)
		for k in 4:
			var a := PI * (0.24 + 0.17 * k)
			M.t(s, Vector3(l * 0.80 + cos(a) * 0.17, 1.10 + sin(a) * 0.17, 3.80), Vector3(l * 0.80 + cos(a) * 0.26, 1.10 + sin(a) * 0.27, 3.88), 0.016, 0.004, NEGRO, 5)
		M.b(s, Vector3(l * 0.80, 0.83, 3.80), Vector3(0.16, 0.06, 0.06), Color(1.0, 0.55, 0.1, 0.75))
		# las orejas del techo: hojas anchas, dobladas hacia delante
		for w in [[ROSA, 0.0, 1.0], [Color(0.86, 0.38, 0.42), 0.035, 0.70]]:
			var pp := PackedVector3Array()
			var tt := PackedVector2Array()
			for j in 8:
				var u := j / 7.0
				var an: float = 0.30 * sqrt(maxf(0.0, sin(PI * clampf(0.22 + 0.78 * u, 0.0, 1.0)))) * float(w[2])
				var ce := Vector3(l * (0.62 + 0.30 * u), 2.66 + 0.62 * u - 0.30 * u * u * u, 1.96 + 0.10 * u + 0.42 * u * u * u)
				for i in 5:
					var f := i * 0.5 - 1.0
					pp.push_back(ce + Vector3(f * an * 0.92, -l * f * an * 0.34, (0.09 * f * f - 0.02) * (1.0 - u * 0.5)) + Vector3(0, 0, w[1]))
					tt.push_back(M.uv(M.ESMALTE, i * 0.25, u))
			s.piel(pp, tt, 5, 8, w[0], Vector3(0, 0, 1))
			if float(w[1]) == 0.0:
				var qq := PackedVector3Array()
				for p in pp:
					qq.push_back(p - Vector3(0, 0, 0.03))
				s.piel(qq, tt, 5, 8, w[0], Vector3(0, 0, -1))
	# parabrisas partido, con su viserita
	C.trozo(s, CAB, 4.2, 2.26, 2.80, PI * 0.20, PI * 0.49, LUNA, M.VIDRIO, 0.014, 6, 7)
	C.trozo(s, CAB, 4.2, 2.26, 2.80, PI * 0.51, PI * 0.80, LUNA, M.VIDRIO, 0.014, 6, 7)
	for a in [0.19, 0.50, 0.81]:
		C.junta(s, CAB, 4.2, 2.24, 2.82, PI * a, PI * a, 0.016, CROMO, 6, M.CROMO_C, 0.016)
	C.junta(s, CAB, 4.2, 2.82, 2.82, PI * 0.19, PI * 0.81, 0.016, CROMO, 10, M.CROMO_C, 0.016)
	for x in [-0.34, 0.30]:
		M.t(s, Vector3(x, 1.96, 2.86), Vector3(x + 0.30, 2.20, 2.70), 0.009, 0.007, NEGRO, 4)
	C.trozo(s, CAB, 4.2, 2.20, 2.42, PI * 0.18, PI * 0.82, CREMA, M.ESMALTE, 0.07, 3, 12)
	for k in 5:
		M.bola(s, C.sup(CAB, 2.12, PI * (0.28 + 0.11 * k), 4.2, 0.05), Vector3(0.05, 0.05, 0.075), Color(1.0, 0.72, 0.2, 0.75), 8)
	# nervio y rejillas del capó
	M.t(s, Vector3(0, 1.80, 2.86), Vector3(0, 1.57, 3.74), 0.02, 0.016, CROMO, 6, M.CROMO_C)
	for l in [-1.0, 1.0]:
		for k in 5:
			C.trozo(s, CAPO, 2.7, 3.02 + k * 0.10, 3.06 + k * 0.10, (0.18 if l > 0.0 else PI - 0.18), (0.52 if l > 0.0 else PI - 0.52), NEGRO, M.PLASTICO, 0.008, 1, 3)
	# el morro del cerdo hace de calandra
	M.t(s, Vector3(0, 1.10, 3.72), Vector3(0, 1.10, 4.02), 0.36, 0.40, ROSA, 24, M.ESMALTE, M.ESMALTE)
	M.t(s, Vector3(0, 1.10, 4.02), Vector3(0, 1.10, 4.07), 0.40, 0.345, ROSA, 24, M.ESMALTE, M.ESMALTE)
	for l in [-1.0, 1.0]:
		_ovalo(s, Vector3(l * 0.135, 1.11, 4.076), 0.075, 0.125, Color(0.36, 0.10, 0.12))
	M.redonda(s, Vector3(0, 0.62, 3.94), Vector3(2.06, 0.20, 0.16), 0.06, CROMO, [M.CROMO_C, M.CROMO_C, M.CROMO_C, M.CROMO_C])
	s.cuad(Vector3(-0.26, 0.56, 4.026), Vector3(0.26, 0.56, 4.026), Vector3(0.26, 0.69, 4.026), Vector3(-0.26, 0.69, 4.026), Color.WHITE, M.matricula(1), Vector3(0, 0, 1))
	# escapes de chimenea con pantalla agujereada
	for l in [-1.0, 1.0]:
		M.t(s, Vector3(l * 0.92, 0.9, 1.42), Vector3(l * 0.92, 3.42, 1.42), 0.065, 0.065, CROMO, 12, M.CROMO_C, M.PLASTICO)
		M.t(s, Vector3(l * 0.92, 1.5, 1.42), Vector3(l * 0.92, 2.7, 1.42), 0.095, 0.095, ACERO, 12, M.PANAL)
	_jaula(s)
	# atrás: guardabarros, faldillas con cerdito, luces
	for l in [-1.0, 1.0]:
		M.b(s, Vector3(l * 0.88, 0.62, -3.34), Vector3(0.46, 0.44, 0.02), NEGRO, 0, 0, 0, false, M.PLASTICO)
		_ovalo_z(s, Vector3(l * 0.88, 0.60, -3.355), 0.12, 0.10, ROSA)
		_ovalo_z(s, Vector3(l * 0.88, 0.59, -3.362), 0.055, 0.045, Color(0.86, 0.38, 0.42))
		M.b(s, Vector3(l * 0.78, 0.86, -3.56), Vector3(0.34, 0.13, 0.06), M.C_ROJO, 0, 0, 0, false, M.PILOTO_H)
	M.b(s, Vector3(0, 0.80, -3.54), Vector3(2.0, 0.10, 0.10), HIE)
	info["radio"] = 0.5
	info["techo"] = 3.45
	info["capo"] = 1.75
	info["alto_real"] = 3.6
	info["bidones"] = Vector3(0, 3.6, -0.6)
	info["ruedas"] = [Vector3(0.93, 0.5, 3.0), Vector3(-0.93, 0.5, 3.0), Vector3(0.88, 0.5, -1.55), Vector3(-0.88, 0.5, -1.55), Vector3(0.88, 0.5, -2.68), Vector3(-0.88, 0.5, -2.68)]
	info["escapes"] = [Vector3(0.92, 3.46, 1.42), Vector3(-0.92, 3.46, 1.42)]
	info["ancho_rueda"] = 0.34
	info["largo"] = 7.7
	info["ancho"] = 2.2
	info["cam_alta"] = 0.5


static func _ovalo(s: RefCounted, c: Vector3, rx: float, ry: float, col: Color, f := 1.0) -> void:
	for i in 10:
		var a := TAU * i / 10.0
		var b := TAU * (i + 1) / 10.0
		s.trian(c, c + Vector3(cos(a) * rx, sin(a) * ry, 0), c + Vector3(cos(b) * rx, sin(b) * ry, 0), col, M.PLASTICO, Vector3(0, 0, f))


static func _ovalo_z(s: RefCounted, c: Vector3, rx: float, ry: float, col: Color) -> void:
	_ovalo(s, c, rx, ry, col, -1.0)


static func _jaula(s: RefCounted) -> void:
	var zm := (J0 + J1) * 0.5
	var lz := J0 - J1
	for p in 2:
		var y: float = PISOS[p]
		M.b(s, Vector3(0, y - 0.06, zm), Vector3(JX * 2.0, 0.12, lz), HIE, 0, 0, 0, false, M.METAL)
		M.b(s, Vector3(0, y + 0.03, zm), Vector3(JX * 1.9, 0.07, lz * 0.985), PAJA, 0, 0, 0, false, M.LONA)
		# pajas que asoman
		if not s.simple:
			for k in 26:
				var l := 1.0 if k % 2 == 0 else -1.0
				var z := J0 - 0.1 - fposmod(k * 0.377, lz - 0.2)
				M.t(s, Vector3(l * (JX - 0.10), y + 0.06, z), Vector3(l * (JX + 0.05 + 0.05 * (k % 3)), y - 0.02 - 0.05 * (k % 4), z + 0.10 * ((k % 5) - 2) * 0.5), 0.008, 0.005, PAJA, 3, M.LISA)
		for l in [-1.0, 1.0]:
			# rodapié de tablas pintadas, dos barras y la banda de arriba
			M.b(s, Vector3(l * JX, y + 0.17, zm), Vector3(0.05, 0.27, lz), M.PINTA, 0, 0, 0, false, M.ACANALADO)
			M.t(s, Vector3(l * JX, y + 0.36, J0), Vector3(l * JX, y + 0.36, J1), 0.025, 0.025, ACERO, 6, M.METAL)
			M.t(s, Vector3(l * JX, y + 0.92, J0), Vector3(l * JX, y + 0.92, J1), 0.025, 0.025, ACERO, 6, M.METAL)
			M.b(s, Vector3(l * JX, y + 1.01, zm), Vector3(0.05, 0.12, lz), CREMA, 0, 0, 0, false, M.ESMALTE)
			# barrotes: donde se asoma un cerdo se queda el hueco
			for t in TRAMOS:
				var hay := false
				for q: Array in CERDOS:
					if q[0] == p and q[1] == t and float(q[2]) == l:
						hay = true
				for k in 4:
					if hay and k in [1, 2]:
						continue
					var z := lerpf(J0, J1, (t + (k + 0.5) / 4.0) / TRAMOS)
					M.t(s, Vector3(l * JX, y + 0.36, z), Vector3(l * JX, y + 0.92, z), 0.018, 0.018, ACERO, 5, M.METAL)
	# pilares, techo de chapa ondulada con aireadores y frente
	for l in [-1.0, 1.0]:
		for t in TRAMOS + 1:
			M.b(s, Vector3(l * (JX + 0.012), 2.10, lerpf(J0, J1, float(t) / TRAMOS)), Vector3(0.09, 2.34, 0.09), HIE, 0, 0, 0, false, M.METAL)
	var pp := PackedVector3Array()
	var tt := PackedVector2Array()
	for j in 2:
		for i in 13:
			var u := i / 12.0
			pp.push_back(Vector3(lerpf(JX + 0.06, -JX - 0.06, u), 3.24 + 0.17 * sin(PI * u), (J0 + 0.06) if j == 0 else (J1 - 0.06)))
			tt.push_back(M.uv(M.ACANALADO, j * 1.0, u))
	s.piel(pp, tt, 13, 2, ACERO, Vector3.UP)
	for z in [J0 + 0.06, J1 - 0.06]:
		for i in 12:
			var u0 := i / 12.0
			var u1 := (i + 1) / 12.0
			s.cuad(Vector3(lerpf(JX, -JX, u0), 3.20, z), Vector3(lerpf(JX, -JX, u1), 3.20, z), Vector3(lerpf(JX, -JX, u1), 3.24 + 0.17 * sin(PI * u1), z), Vector3(lerpf(JX, -JX, u0), 3.24 + 0.17 * sin(PI * u0), z), CREMA, M.ESMALTE, Vector3(0, 0, signf(z - zm)))
	for z in [0.55, -1.1, -2.75]:
		M.t(s, Vector3(0, 3.38, z), Vector3(0, 3.52, z), 0.13, 0.13, ACERO, 12, M.METAL)
		M.t(s, Vector3(0, 3.52, z), Vector3(0, 3.62, z), 0.22, 0.05, ACERO, 12, M.METAL)
	M.b(s, Vector3(0, 2.10, J0 + 0.02), Vector3(JX * 2.0, 2.2, 0.05), M.PINTA, 0, 0, 0, false, M.ACANALADO)
	# portón de atrás: la rampa, con sus travesaños, y rejas arriba
	M.b(s, Vector3(0, 1.52, J1 - 0.03), Vector3(JX * 1.92, 1.06, 0.06), M.PINTA, 0, 0, 0, false, M.ACANALADO)
	for k in 5:
		M.b(s, Vector3(0, 1.12 + k * 0.20, J1 - 0.075), Vector3(1.9, 0.035, 0.035), HIE)
	for l in [-1.0, 1.0]:
		M.t(s, Vector3(l * 0.98, 1.98, J1 - 0.07), Vector3(l * 0.98, 2.12, J1 - 0.07), 0.05, 0.05, CROMO, 8, M.CROMO_C)
	for k in 9:
		M.t(s, Vector3(-0.96 + k * 0.24, 2.14, J1 - 0.02), Vector3(-0.96 + k * 0.24, 3.18, J1 - 0.02), 0.02, 0.02, ACERO, 5, M.METAL)
	M.t(s, Vector3(-1.05, 2.62, J1 - 0.02), Vector3(1.05, 2.62, J1 - 0.02), 0.025, 0.025, ACERO, 6, M.METAL)
	# los cuerpos (las cabezas se mueven: van aparte)
	for k in CERDOS.size():
		var q: Array = CERDOS[k]
		if s.simple and k % 2 == 1:
			continue
		var n := _nuca(k)
		Fig.mete(s, "cerdo_lejos", Transform3D(Basis(Vector3.UP, float(q[2]) * PI * 0.5) * Basis.from_scale(Vector3(0.96, 0.94, 0.96)), Vector3(n.x - float(q[2]) * 0.44, float(PISOS[q[0]]) + 0.05, n.z)), M.ESMALTE)
		if s.simple:
			Fig.mete(s, "cerdo_morro", Transform3D(Basis(Vector3.UP, float(q[2]) * PI * 0.5), n), M.ESMALTE)


# ------------------------------------------------------------------ la furgoneta de la noria

const FUR := [[0.66, 1.42, 0.03, 0.02], [0.68, 1.42, 0.90, 0.92], [0.80, 1.42, 0.98, 1.0], [1.6, 1.42, 1.0, 1.01], [2.15, 1.40, 0.99, 0.98], [2.48, 1.27, 0.96, 0.84], [2.78, 1.08, 0.91, 0.62], [2.96, 0.98, 0.83, 0.47], [3.04, 0.95, 0.66, 0.36], [3.06, 0.94, 0.03, 0.02]]
const EJE := Vector3(0, 4.62, -1.05)
const RN := 2.72
const CESTAS := 10
const RADIOS := 10
const COLS := [Color(1.0, 0.24, 0.20), Color(1.0, 0.80, 0.16), Color(0.22, 0.85, 0.40), Color(0.20, 0.62, 1.0), Color(0.95, 0.32, 0.85)]


static func noria(s: RefCounted, info: Dictionary) -> void:
	var e := 3.6
	C.casco(s, FUR, e, 22, 28, M.PINTA, M.ESMALTE)
	M.b(s, Vector3(0, 0.52, -0.1), Vector3(1.55, 0.26, 5.9), NEGRO)
	for l in [-1.0, 1.0]:
		var q := func(a: float) -> float: return a if l > 0.0 else PI - a
		# parte de arriba en crema, junquillo cromado y ventanilla
		C.trozo(s, FUR, e, 0.70, 2.40, q.call(0.02), q.call(1.02), CREMA, M.ESMALTE, 0.006, 14, 8)
		C.junta(s, FUR, e, 0.72, 2.90, q.call(0.0), q.call(0.0), 0.018, CROMO, 14, M.CROMO_C, 0.010)
		C.trozo(s, FUR, e, 1.10, 1.98, q.call(0.12), q.call(0.66), LUNA, M.VIDRIO, 0.014, 6, 5)
		for z in [1.08, 2.02]:
			C.junta(s, FUR, e, z, z, q.call(0.70), q.call(-0.85), 0.007, NEGRO, 8, M.PLASTICO, 0.012)
		M.b(s, C.sup(FUR, 1.22, q.call(-0.12), e, 0.02), Vector3(0.03, 0.035, 0.15), CROMO, 0, 0, 0, false, M.CROMO_C)
		M.t(s, Vector3(l * 0.62, 0.45, 2.18), Vector3(l * 1.012, 0.45, 2.18), 0.53, 0.53, NEGRO, 20, M.PLASTICO, M.PLASTICO)
		# faros redondos, intermitentes y retrovisor
		M.t(s, Vector3(l * 0.58, 1.04, 2.78), Vector3(l * 0.58, 1.04, 3.05), 0.15, 0.145, CROMO, 16, M.CROMO_C, M.CROMO_C)
		M.t(s, Vector3(l * 0.58, 1.04, 3.045), Vector3(l * 0.58, 1.04, 3.08), 0.125, 0.10, M.C_FARO, 16, M.FARO_R, M.FARO_R)
		M.t(s, Vector3(l * 0.58, 0.80, 2.88), Vector3(l * 0.58, 0.80, 3.05), 0.06, 0.055, Color(1.0, 0.55, 0.1, 0.75), 10)
		M.t(s, Vector3(l * 0.92, 1.62, 2.30), Vector3(l * 1.14, 1.70, 2.36), 0.014, 0.014, CROMO, 5, M.CROMO_C)
		M.t(s, Vector3(l * 1.15, 1.72, 2.33), Vector3(l * 1.15, 1.72, 2.36), 0.11, 0.11, CROMO, 12, M.CROMO_C, M.CROMO_C)
	C.trozo(s, FUR, e, 2.20, 2.72, PI * 0.20, PI * 0.80, LUNA, M.VIDRIO, 0.014, 7, 14)
	for a in [0.19, 0.81]:
		C.junta(s, FUR, e, 2.18, 2.74, PI * a, PI * a, 0.016, CROMO, 6, M.CROMO_C, 0.016)
	for z in [2.18, 2.74]:
		C.junta(s, FUR, e, z, z, PI * 0.19, PI * 0.81, 0.016, CROMO, 12, M.CROMO_C, 0.016)
	for x in [-0.30, 0.24]:
		M.t(s, Vector3(x, 1.68, 2.80), Vector3(x + 0.26, 1.96, 2.60), 0.009, 0.007, NEGRO, 4)
	# bigote cromado y parachoques
	for l in [-1.0, 1.0]:
		M.t(s, Vector3(0, 0.86, 3.08), Vector3(l * 0.40, 1.24, 2.86), 0.022, 0.014, CROMO, 6, M.CROMO_C)
	M.t(s, Vector3(0, 0.98, 3.05), Vector3(0, 0.98, 3.09), 0.13, 0.12, Color(0.85, 0.12, 0.1), 16, M.ESMALTE, M.ESMALTE)
	M.redonda(s, Vector3(0, 0.50, 3.06), Vector3(1.86, 0.15, 0.16), 0.06, CROMO, [M.CROMO_C, M.CROMO_C, M.CROMO_C, M.CROMO_C])
	s.cuad(Vector3(-0.24, 0.45, 3.145), Vector3(0.24, 0.45, 3.145), Vector3(0.24, 0.56, 3.145), Vector3(-0.24, 0.56, 3.145), Color.WHITE, M.matricula(3), Vector3(0, 0, 1))
	# plataforma con faldón de rombos de colores
	M.b(s, Vector3(0, 0.94, -1.22), Vector3(2.04, 0.12, 3.80), HIE, 0, 0, 0, false, M.DIAMANTE)
	for l in [-1.0, 1.0]:
		M.b(s, Vector3(l * 1.0, 0.70, -1.22), Vector3(0.05, 0.40, 3.80), M.PINTA, 0, 0, 0, false, M.ESMALTE)
		M.t(s, Vector3(l * 0.62, 0.45, -1.72), Vector3(l * 1.032, 0.45, -1.72), 0.53, 0.53, NEGRO, 20, M.PLASTICO, M.PLASTICO)
		for k in 11:
			var z := 0.48 - k * 0.34
			if absf(z + 1.72) < 0.62:
				continue
			var c := Vector3(l * 1.028, 0.70, z)
			s.cuad(c + Vector3(0, -0.17, 0), c + Vector3(0, 0, 0.14), c + Vector3(0, 0.17, 0), c + Vector3(0, 0, -0.14), COLS[k % 5], M.ESMALTE, Vector3(l, 0, 0))
		# barandilla
		M.t(s, Vector3(l * 0.98, 1.42, 0.52), Vector3(l * 0.98, 1.42, -3.06), 0.022, 0.022, CROMO, 6, M.CROMO_C)
		for k in 7:
			M.t(s, Vector3(l * 0.98, 1.0, 0.52 - k * 0.597), Vector3(l * 0.98, 1.42, 0.52 - k * 0.597), 0.018, 0.018, CROMO, 5, M.CROMO_C)
		# caballetes que sujetan el eje
		for z in [0.45, -2.55]:
			M.t(s, Vector3(l * 0.90, 1.0, z), Vector3(l * 0.80, EJE.y, EJE.z), 0.075, 0.055, CREMA, 8, M.ESMALTE)
			for u in [0.25, 0.5, 0.75]:
				M.t(s, Vector3(l * 0.90, 1.0, z).lerp(Vector3(l * 0.80, EJE.y, EJE.z), u - 0.04), Vector3(l * 0.90, 1.0, z).lerp(Vector3(l * 0.80, EJE.y, EJE.z), u + 0.04), 0.082, 0.075, M.PINTA, 8, M.ESMALTE)
		M.t(s, Vector3(l * 0.86, 2.1, -0.02), Vector3(l * 0.86, 2.1, -2.08), 0.04, 0.04, CREMA, 6, M.ESMALTE)
		M.t(s, Vector3(l * 0.70, EJE.y, EJE.z), Vector3(l * 0.90, EJE.y, EJE.z), 0.16, 0.16, HIE, 14, M.METAL, M.METAL)
		M.b(s, Vector3(l * 0.80, 0.76, -3.12), Vector3(0.16, 0.22, 0.05), M.C_ROJO, 0, 0, 0, false, M.PILOTO_V)
	# grupo electrógeno, motor de la noria con su correa y taquilla
	M.redonda(s, Vector3(-0.52, 1.26, 0.22), Vector3(0.74, 0.52, 0.50), 0.05, Color(0.16, 0.42, 0.72))
	M.b(s, Vector3(-0.52, 1.28, -0.035), Vector3(0.5, 0.3, 0.02), NEGRO, 0, 0, 0, false, M.LAMAS)
	M.redonda(s, Vector3(0.50, 1.44, 0.22), Vector3(0.72, 0.88, 0.52), 0.05, CREMA)
	M.b(s, Vector3(0.50, 1.55, -0.045), Vector3(0.46, 0.38, 0.02), NEGRO, 0, 0, 0, false, M.VIDRIO)
	for k in 6:
		M.b(s, Vector3(0.20 + k * 0.12, 1.86, -0.12), Vector3(0.12, 0.03, 0.28), Color(0.92, 0.16, 0.14) if k % 2 == 0 else CREMA, 0, 0, 0, false, M.LONA)
	M.b(s, Vector3(0, 0.70, -3.13), Vector3(1.96, 0.40, 0.05), M.PINTA, 0, 0, 0, false, M.ESMALTE)
	M.b(s, Vector3(0, 0.46, -3.18), Vector3(1.9, 0.12, 0.10), CROMO, 0, 0, 0, false, M.CROMO_C)
	# rótulo sobre la cabina (las letras las pone empezar)
	M.redonda(s, Vector3(0, 2.72, 1.48), Vector3(1.96, 0.56, 0.16), 0.06, Color(0.78, 0.08, 0.12))
	for l in [-1.0, 1.0]:
		M.t(s, Vector3(l * 0.7, 2.36, 1.48), Vector3(l * 0.7, 2.50, 1.48), 0.03, 0.03, HIE, 6)
	if s.simple:
		_rueda(s, EJE)
	info["radio"] = 0.45
	info["techo"] = 3.05
	info["capo"] = 1.5
	info["alto_real"] = 7.4
	info["bidones"] = Vector3(0, 1.15, -2.7)
	info["ruedas"] = [Vector3(0.88, 0.45, 2.18), Vector3(-0.88, 0.45, 2.18), Vector3(0.88, 0.45, -1.72), Vector3(-0.88, 0.45, -1.72)]
	info["escapes"] = [Vector3(-0.72, 0.36, -3.26)]
	info["ancho_rueda"] = 0.27
	info["largo"] = 6.4
	info["ancho"] = 2.06
	info["cam_alta"] = 0.8


## La rueda: dos aros con sus radios de neón, el cubo y las barras de las que cuelgan las cestas. c = dónde está el eje
static func _rueda(s: RefCounted, c := Vector3.ZERO, gira := 0.0) -> void:
	var n := 20 if s.simple else 30
	for l in [-1.0, 1.0]:
		for w in [[RN, 0.05, CREMA], [RN - 0.34, 0.030, M.PINTA]]:
			for i in n:
				var a := TAU * i / n + gira
				var b := TAU * (i + 1) / n + gira
				M.t(s, c + Vector3(l * 0.56, sin(a) * float(w[0]), cos(a) * float(w[0])), c + Vector3(l * 0.56, sin(b) * float(w[0]), cos(b) * float(w[0])), w[1], w[1], w[2], 6, M.ESMALTE)
		for i in RADIOS:
			var a := TAU * i / RADIOS + gira
			var d := Vector3(0, sin(a), cos(a))
			M.t(s, c + Vector3(l * 0.60, 0, 0) + d * 0.2, c + Vector3(l * 0.56, 0, 0) + d * RN, 0.034, 0.026, COLS[i % 5], 6, M.ESMALTE)
			if not s.simple:
				# zigzag entre los dos aros
				var a2 := a + TAU / RADIOS * 0.5
				var d2 := Vector3(0, sin(a2), cos(a2))
				var a3 := a + TAU / RADIOS
				M.t(s, c + Vector3(l * 0.56, 0, 0) + d * (RN - 0.34), c + Vector3(l * 0.56, 0, 0) + d2 * RN, 0.018, 0.018, CREMA, 4, M.ESMALTE)
				M.t(s, c + Vector3(l * 0.56, 0, 0) + d2 * RN, c + Vector3(l * 0.56, 0, 0) + Vector3(0, sin(a3), cos(a3)) * (RN - 0.34), 0.018, 0.018, CREMA, 4, M.ESMALTE)
		M.t(s, c + Vector3(l * 0.50, 0, 0), c + Vector3(l * 0.70, 0, 0), 0.34, 0.26, M.PINTA, 18, M.ESMALTE, M.ESMALTE)
		M.t(s, c + Vector3(l * 0.70, 0, 0), c + Vector3(l * 0.73, 0, 0), 0.15, 0.13, Color(1.0, 0.86, 0.35, 0.75), 14)
	M.t(s, c + Vector3(-0.7, 0, 0), c + Vector3(0.7, 0, 0), 0.10, 0.10, HIE, 10, M.METAL)
	for i in CESTAS:
		var a := TAU * i / CESTAS + gira
		var p := c + Vector3(0, sin(a), cos(a)) * RN
		M.t(s, p - Vector3(0.58, 0, 0), p + Vector3(0.58, 0, 0), 0.026, 0.026, ACERO, 6, M.METAL)


## Una cesta con su sombrilla y dos pasajeros; el cero es la barra de la que cuelga
static func _cesta(s: RefCounted) -> void:
	var y := -0.62
	M.t(s, Vector3(0, y - 0.22, 0), Vector3(0, y + 0.10, 0), 0.22, 0.36, Color.WHITE, 12, M.ESMALTE, M.PLASTICO)
	M.t(s, Vector3(0, y + 0.10, 0), Vector3(0, y + 0.14, 0), 0.385, 0.385, CREMA, 12, M.ESMALTE)
	M.t(s, Vector3(0, y - 0.26, 0), Vector3(0, y - 0.22, 0), 0.12, 0.22, CREMA, 12, M.ESMALTE, M.ESMALTE)
	for l in [-1.0, 1.0]:
		M.t(s, Vector3(l * 0.33, y + 0.12, 0), Vector3(l * 0.30, -0.10, 0), 0.014, 0.014, ACERO, 4, M.METAL)
		M.t(s, Vector3(l * 0.30, -0.10, 0), Vector3(l * 0.10, 0, 0), 0.014, 0.014, ACERO, 4, M.METAL)
		# pasajeros: jersey y cabeza
		M.t(s, Vector3(l * 0.14, y + 0.02, 0.02), Vector3(l * 0.14, y + 0.27, 0), 0.10, 0.085, [Color(0.25, 0.45, 0.8), Color(0.85, 0.75, 0.2)][int(l > 0.0)], 7, M.LONA, M.LONA)
		M.bola(s, Vector3(l * 0.14, y + 0.36, 0.01), Vector3(0.072, 0.085, 0.078), Color(0.93, 0.72, 0.58), 7, M.CUERO)
		M.bola(s, Vector3(l * 0.14, y + 0.385, -0.014), Vector3(0.08, 0.075, 0.08), [Color(0.25, 0.14, 0.08), Color(0.9, 0.7, 0.3)][int(l > 0.0)], 7, M.CUERO)
	# sombrilla a gajos
	for k in 10:
		var a := TAU * k / 10.0
		var b := TAU * (k + 1) / 10.0
		for f in [1.0, -1.0]:
			s.trian(Vector3(0, -0.03, 0), Vector3(cos(a) * 0.42, -0.19, sin(a) * 0.42), Vector3(cos(b) * 0.42, -0.19, sin(b) * 0.42), Color.WHITE if k % 2 == 0 else CREMA, M.LONA, Vector3(0, f, 0))


# ------------------------------------------------------------------ bombillas

static var _mat_bomb: ShaderMaterial

## Bombillas: cuadraditos que miran a la cámara, con su halo. Se encienden en cadena
static func bombillas(puntos: Array, r := 0.10) -> MeshInstance3D:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var u := PackedVector2Array()
	var ix := PackedInt32Array()
	for q: Array in puntos:
		var i0 := v.size()
		for w in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			v.push_back(q[0])
			n.push_back(Vector3(float(q[2]), float(q[3]) if q.size() > 3 else r, 0))
			c.push_back(q[1])
			u.push_back(w)
		ix.append_array(PackedInt32Array([i0, i0 + 1, i0 + 2, i0, i0 + 2, i0 + 3]))
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV] = u
	# la fase y el tamaño van en UV2 (las normales se comprimen)
	var u2 := PackedVector2Array()
	for q in n:
		u2.push_back(Vector2(q.x, q.y))
	a[Mesh.ARRAY_TEX_UV2] = u2
	a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	if _mat_bomb == null:
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
varying float luz;
void vertex() {
	vec4 p = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	float e = length(MODEL_MATRIX[0].xyz);
	p.xyz *= 1.0 - 0.06 / max(0.5, length(p.xyz));          // un pelín hacia la cámara: que no se la coma el tubo
	p.xy += UV * UV2.y * e;
	POSITION = PROJECTION_MATRIX * p;
	luz = 0.30 + 0.70 * smoothstep(0.42, 0.60, fract(UV2.x - TIME * 0.9)) ;
}
void fragment() {
	float d = length(UV);
	float nuc = 1.0 - smoothstep(0.26, 0.38, d);
	float halo = pow(max(0.0, 1.0 - d), 2.2) * 0.55 * luz;
	ALBEDO = mix(pow(COLOR.rgb, vec3(2.2)) * 1.5, vec3(1.0, 0.97, 0.86), nuc * luz * 0.75);
	ALPHA = clamp(nuc * (0.55 + 0.45 * luz) + halo, 0.0, 1.0);
}
"""
		_mat_bomb = ShaderMaterial.new()
		_mat_bomb.shader = sh
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = _mat_bomb
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-4, -4, -4), Vector3(8, 8, 8))
	return mi


static func _luces_rueda() -> Array:
	var r := []
	for l in [-1.0, 1.0]:
		for i in 40:
			var a := TAU * i / 40.0
			r.append([Vector3(l * 0.63, sin(a) * RN, cos(a) * RN), COLS[i % 5], i / 5.0 * (1.0 if l > 0.0 else -1.0), 0.13])
		for i in RADIOS:
			var a := TAU * i / RADIOS
			for k in 4:
				r.append([Vector3(l * 0.64, sin(a), cos(a) * 1.0) * Vector3(1, 0.7 + k * 0.45, 0.7 + k * 0.45), COLS[i % 5], k * 0.25 + i * 0.1, 0.10])
	return r


static func partes(tipo: String, pon: Callable) -> void:
	if tipo == "noria":
		pon.call("rueda", Transform3D(Basis(), EJE), _rueda)


static func empezar(d: RefCounted, tipo: String) -> void:
	if tipo == "cerdos":
		var caja := AABB(Vector3(-1.8, 0.5, -4), Vector3(3.6, 3.2, 6))
		d.mm = Fig.tropa(d.nodo, Fig.malla("cerdo_cabeza"), CERDOS.size(), caja)
		(d.nodo.get_child(d.nodo.get_child_count() - 1) as MultiMeshInstance3D).material_override = Fig.fino("cerdo")
		for k in CERDOS.size():
			var j := 0.90 + 0.05 * ((k * 7) % 3)
			d.mm.set_instance_color(k, Color(j, j * (0.94 + 0.03 * (k % 3)), j * (0.92 + 0.04 * (k % 3))))
		for l in [1.0, -1.0]:
			_rotulo(d.cuerpo, "EL RABITO FELIZ", Vector3(l * (JX + 0.062), PISOS[1] + 0.165, (J0 + J1) * 0.5), l * PI * 0.5, 0.0052, Color(1.0, 0.95, 0.82), Color(0.30, 0.04, 0.06))
		return
	# cestas, bombillas y letrero
	var s := M.new()
	_cesta(s)
	d.mm = MultiMesh.new()
	d.mm.transform_format = MultiMesh.TRANSFORM_3D
	d.mm.use_colors = true
	d.mm.mesh = s.malla()
	d.mm.instance_count = CESTAS
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = d.mm
	mi.material_override = (d.p["rueda"] as MeshInstance3D).material_override
	mi.custom_aabb = AABB(Vector3(-1.5, 0, -5), Vector3(3, 9, 8))
	d.nodo.add_child(mi)
	d.extra = mi
	for k in CESTAS:
		var c: Color = COLS[k % 5]
		d.mm.set_instance_color(k, c.lerp(Color.WHITE, 0.12))
	(d.p["rueda"] as Node3D).add_child(bombillas(_luces_rueda()))
	var ro := []
	for k in 14:
		var u := k / 13.0
		for z in [1.58, 1.38]:
			ro.append([Vector3(lerpf(-0.92, 0.92, u), 2.96, z), Color(1.0, 0.85, 0.4), u * 2.0, 0.08])
			ro.append([Vector3(lerpf(-0.92, 0.92, u), 2.47, z), Color(1.0, 0.85, 0.4), -u * 2.0, 0.08])
	for l in [-1.0, 1.0]:
		for k in 12:
			ro.append([Vector3(l * 1.05, 0.935, 0.55 - k * 0.335), COLS[k % 5], k * 0.2, 0.09])
		for z in [0.45, -2.55]:
			for k in 6:
				ro.append([Vector3(l * 0.97, 1.0, z).lerp(Vector3(l * 0.87, EJE.y, EJE.z), 0.12 + k * 0.15), Color(1.0, 0.85, 0.4), k * 0.2, 0.09])
	d.cuerpo.add_child(bombillas(ro))
	for f in [1.0, -1.0]:
		_rotulo(d.cuerpo, "LA NORIA", Vector3(0, 2.72, 1.48 + f * 0.084), 0.0 if f > 0.0 else PI, 0.0058, Color(1.0, 0.92, 0.70))


static func _rotulo(n: Node3D, txt: String, p: Vector3, giro: float, tam: float, col: Color, borde := Color(0, 0, 0, 0)) -> Label3D:
	var e := Label3D.new()
	e.text = txt
	e.font_size = 64
	e.pixel_size = tam
	e.modulate = col
	e.outline_size = 4
	e.outline_modulate = col if borde.a == 0.0 else borde
	e.shaded = true
	e.position = p
	e.rotation.y = giro
	n.add_child(e)
	return e


static func mueve(d: RefCounted, tipo: String, v: float, c: CocheSim, dt: float) -> void:
	var t: float = d._t
	var y := float(d.info.get("sube", 0.0))
	if tipo == "cerdos":
		var pas := clampf(absf(v) / 20.0, 0.0, 1.0)
		var susto := clampf((c.golpe if c != null else 0.0) * 2.0, 0.0, 1.0)
		for k in CERDOS.size():
			var l: float = CERDOS[k][2]
			var o := _nuca(k)
			# asoman el morro, miran a los lados, olisquean y de vez en cuando se meten para dentro
			var fuera := 0.13 + 0.10 * sin(t * 0.7 + k * 2.3) + 0.06 * sin(t * 1.9 + k)
			fuera = lerpf(fuera, -0.10, susto)
			var gira := 0.42 * sin(t * 0.55 + k * 1.7) + l * 0.35 * pas          # con la carrera, la cara al viento
			var alza := -0.08 + 0.14 * sin(t * 1.3 + k * 2.9) + 0.05 * sin(t * 11.0 + k) * maxf(0.0, sin(t * 0.8 + k * 4.0))
			o += Vector3(l * fuera, 0.015 * sin(t * 6.0 + k * 1.3) * (1.0 + 2.0 * pas) + y, 0)
			d.mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, l * PI * 0.5 - gira) * Basis(Vector3.RIGHT, alza) * Basis(Vector3(0, 0, 1), 0.10 * sin(t * 0.9 + k)), o))
		return
	d._giro = fposmod(d._giro + dt * (0.35 + clampf(v, -20.0, 45.0) * 0.035), TAU)
	var va := lerpf(d._k, clampf((v - d._vf) * 0.05, -0.55, 0.55), minf(1.0, dt * 2.5))
	d._k = va
	d._vf = lerpf(d._vf, v, minf(1.0, dt * 2.0))
	var puesta: bool = c == null or c.noria_t <= 0.0
	var ru: Node3D = d.p["rueda"]
	ru.visible = puesta
	(d.extra as Node3D).visible = puesta
	if not puesta:
		return
	# recién recogida: vuelve a crecer
	var k0 := 1.0 if c == null else clampf(0.05 + (c.t_vivo - c.noria_fin) * 2.5, 0.05, 1.0)
	var o2 := EJE + Vector3(0, y, 0)
	ru.transform = Transform3D(Basis(Vector3.RIGHT, d._giro).scaled(Vector3.ONE * k0), o2)
	for k in CESTAS:
		var a := TAU * k / CESTAS
		var p := o2 + Basis(Vector3.RIGHT, d._giro) * Vector3(0, sin(a), cos(a)) * RN * k0
		d.mm.set_instance_transform(k, Transform3D(Basis(Vector3.RIGHT, va + 0.10 * sin(t * 2.0 + k * 1.9)).scaled(Vector3.ONE * k0), p))
