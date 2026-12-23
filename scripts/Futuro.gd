extends RefCounted
## Tres coches de un futuro oxidado (diseños propios): el aerotaxi de una plaza, el rodadiscos de ruedas tapadas y el bólido
## rojo que flota. Los que flotan llevan toberas debajo y las llamas las enciende Andante.

const M := preload("res://scripts/Malla.gd")
const C := preload("res://scripts/Chapa.gd")
const Fig := preload("res://scripts/Figuras.gd")
const HIE := Color(0.25, 0.25, 0.27)
const NEGRO := Color(0.07, 0.07, 0.08)
const ACERO := Color(0.64, 0.64, 0.66)
const COBRE := Color(0.95, 0.63, 0.22)
const AMA := Color(1.0, 0.72, 0.12)
const LUNA := Color(0.07, 0.10, 0.13)
const OXI := Color(0.72, 0.92, 0.62)          # tinte para la casilla de óxido
const AZUL := Color(0.4, 0.88, 1.0, 0.75)
# toberas: [sitio, radio, largo de la llama]
const TOBERAS := {
	"aerotaxi": [[Vector3(0.66, 0.86, 0.74), 0.17, 0.75], [Vector3(-0.66, 0.86, 0.74), 0.17, 0.75], [Vector3(0.62, 0.86, -0.92), 0.19, 0.8], [Vector3(-0.62, 0.86, -0.92), 0.19, 0.8]],
	"bolido": [[Vector3(0.80, 0.42, 1.35), 0.15, 0.42], [Vector3(-0.80, 0.42, 1.35), 0.15, 0.42], [Vector3(0.80, 0.42, -1.45), 0.17, 0.45], [Vector3(-0.80, 0.42, -1.45), 0.17, 0.45]]}
# las de empuje, que miran hacia atrás
const EMPUJE := {
	"aerotaxi": [[Vector3(0.40, 1.42, -1.62), 0.16, 0.9], [Vector3(-0.40, 1.42, -1.62), 0.16, 0.9]],
	"bolido": [[Vector3(0.62, 0.86, -2.62), 0.24, 1.3], [Vector3(-0.62, 0.86, -2.62), 0.24, 1.3]]}


static func _tobera(s: RefCounted, c: Vector3, d: Vector3, r: float) -> void:
	M.t(s, c - d * r * 1.3, c - d * r * 0.4, r * 0.85, r * 1.12, HIE, 14, M.METAL)
	M.t(s, c - d * r * 0.4, c, r * 1.12, r * 1.02, ACERO, 14, M.METAL, M.PLASTICO)
	M.t(s, c - d * 0.01, c + d * 0.012, r * 0.80, r * 0.80, AZUL, 14, M.LISA, M.LISA)
	if not s.simple:
		var x := d.cross(Vector3.RIGHT if absf(d.x) < 0.8 else Vector3.UP).normalized()
		var y := d.cross(x)
		for k in 6:
			var a := TAU * k / 6.0
			var p := (x * cos(a) + y * sin(a)) * r
			M.t(s, c - d * r * 0.9 + p * 1.02, c - d * r * 0.1 + p * 1.08, r * 0.09, r * 0.09, COBRE, 5, M.CROMO_C)


# ------------------------------------------------------------------ aerotaxi

const T_SEC := [[-1.62, 1.44, 0.05, 0.04], [-1.56, 1.44, 0.56, 0.22], [-1.2, 1.40, 0.80, 0.34], [-0.4, 1.34, 0.92, 0.38], [0.5, 1.30, 0.92, 0.36], [1.05, 1.24, 0.82, 0.30], [1.42, 1.18, 0.60, 0.20], [1.54, 1.16, 0.36, 0.11], [1.57, 1.15, 0.03, 0.02]]


static func taxi(s: RefCounted, info: Dictionary) -> void:
	var e := 3.0
	C.casco(s, T_SEC, e, 18, 26, AMA, M.ESMALTE)
	# banda de cuadros a los lados y faldón gris más gastado por debajo
	for l in [0.0, 1.0]:
		var q := func(a: float) -> float: return a if l == 0.0 else PI - a
		C.trozo(s, T_SEC, e, -1.40, 1.25, q.call(-0.95), q.call(-0.28), Color(0.40, 0.37, 0.35), M.PLASTICO, 0.012, 14, 5)
		var n := 18
		for k in n:
			var z0 := lerpf(-1.25, 1.1, float(k) / n)
			var z1 := lerpf(-1.25, 1.1, float(k + 1) / n)
			for f in 2:
				C.trozo(s, T_SEC, e, z0, z1, q.call(-0.16 + f * 0.12), q.call(-0.04 + f * 0.12), NEGRO if (k + f) % 2 == 0 else Color(0.97, 0.96, 0.92), M.ESMALTE, 0.013, 1, 1)
		C.junta(s, T_SEC, e, -1.3, 1.2, q.call(0.12), q.call(0.12), 0.012, NEGRO, 12, M.PLASTICO, 0.012)
		C.junta(s, T_SEC, e, -1.3, 1.2, q.call(-0.20), q.call(-0.20), 0.012, NEGRO, 12, M.PLASTICO, 0.012)
		# remiendos y roña
		C.trozo(s, T_SEC, e, 0.72, 1.05, q.call(0.42), q.call(0.75), OXI, M.OXIDO, 0.012, 3, 3, 0.0, 0.1)
		C.trozo(s, T_SEC, e, -1.12, -0.86, q.call(0.22), q.call(0.60), ACERO, M.METAL, 0.014, 3, 3)
		for k in 4:
			M.bola(s, C.sup(T_SEC, -1.09 + (k % 2) * 0.2, q.call(0.26 + 0.3 * (k / 2)), e, 0.02), Vector3(0.016, 0.016, 0.016), HIE, 5, M.METAL)
	# morro: faros en rombo, rejilla y parachoques de goma
	for l in [-1.0, 1.0]:
		M.b(s, Vector3(l * 0.60, 1.26, 1.33), Vector3(0.27, 0.17, 0.2), NEGRO, 0, 0, 0, false, M.PLASTICO)
		M.b(s, Vector3(l * 0.60, 1.26, 1.425), Vector3(0.21, 0.11, 0.03), M.C_FARO, 0, 0, 0, false, M.FARO_C)
		M.b(s, Vector3(l * 0.60, 1.13, 1.38), Vector3(0.21, 0.035, 0.06), Color(1.0, 0.55, 0.12, 0.75))
		M.b(s, Vector3(l * 0.52, 1.48, -1.56), Vector3(0.24, 0.07, 0.06), M.C_ROJO, 0, 0, 0, false, M.PILOTO_H)
	M.redonda(s, Vector3(0, 1.02, 1.42), Vector3(1.36, 0.12, 0.26), 0.05, NEGRO)
	for k in 7:
		M.b(s, Vector3(-0.24 + k * 0.08, 1.22, 1.515), Vector3(0.03, 0.12, 0.04), NEGRO)
	s.cuad(Vector3(-0.2, 0.965, 1.556), Vector3(0.2, 0.965, 1.556), Vector3(0.2, 1.075, 1.556), Vector3(-0.2, 1.075, 1.556), Color.WHITE, M.matricula(2), Vector3(0, 0, 1))
	# cabina alta: cuatro montantes curvos, techo y lunas abiertas a los lados
	var y0 := 1.60
	var y1 := 2.92
	var mon := {}
	for l in [-1.0, 1.0]:
		var de := [Vector3(l * 0.70, y0, 0.86), Vector3(l * 0.68, 2.25, 0.62), Vector3(l * 0.62, 2.72, 0.36), Vector3(l * 0.54, y1, 0.10)]
		var at := [Vector3(l * 0.72, y0 + 0.02, -0.72), Vector3(l * 0.70, 2.30, -0.74), Vector3(l * 0.64, 2.74, -0.66), Vector3(l * 0.54, y1, -0.50)]
		mon[l] = [de, at]
		for q in [de, at]:
			for i in 3:
				M.t(s, q[i], q[i + 1], 0.065, 0.06, AMA, 10, M.ESMALTE)
				M.bola(s, q[i + 1], Vector3(0.062, 0.062, 0.062), AMA, 8, M.ESMALTE)
		M.t(s, de[3], at[3], 0.06, 0.06, AMA, 10, M.ESMALTE)
		M.t(s, Vector3(l * 0.70, y0 + 0.01, 0.86), Vector3(l * 0.72, y0 + 0.02, -0.72), 0.05, 0.05, NEGRO, 8, M.PLASTICO)
		# agarradera y aletas de atrás, con su luz
		M.t(s, Vector3(l * 0.76, 2.0, -0.60), Vector3(l * 0.76, 2.35, -0.60), 0.02, 0.02, ACERO, 6, M.CROMO_C)
		M.co(s, Vector3(l * 0.74, 1.86, -1.36), Vector3(0.022, 0, 0), Vector3(l * 0.06, 0.34, -0.16), Vector3(0, 0.02, 0.17), M.PINTA, M.PANEL)
		M.co(s, Vector3(l * 0.79, 2.17, -1.53), Vector3(0.03, 0, 0), Vector3(l * 0.008, 0.045, -0.02), Vector3(0, 0, 0.12), M.C_ROJO, M.PILOTO_H)
	M.redonda(s, Vector3(0, y1 + 0.04, -0.20), Vector3(1.22, 0.12, 0.80), 0.10, AMA)
	# parabrisas partido en tres tramos, solo hasta media altura los costados
	for i in 3:
		s.cuad(mon[-1.0][0][i], mon[1.0][0][i], mon[1.0][0][i + 1], mon[-1.0][0][i + 1], Color(0.22, 0.34, 0.40), M.VIDRIO, Vector3(0, 0.4, 1))
	M.t(s, Vector3(0.1, y0 + 0.02, 0.89), Vector3(-0.35, 2.05, 0.74), 0.012, 0.008, NEGRO, 5)
	# rótulo del techo (las letras las pone Andante)
	M.redonda(s, Vector3(0, y1 + 0.22, -0.16), Vector3(0.86, 0.25, 0.26), 0.05, Color(1.0, 0.86, 0.42, 0.75), [M.LISA, M.LISA, M.LISA, M.LISA])
	M.b(s, Vector3(0, y1 + 0.10, -0.16), Vector3(0.92, 0.05, 0.32), NEGRO)
	for l in [-1.0, 1.0]:
		M.b(s, Vector3(l * 0.455, y1 + 0.22, -0.16), Vector3(0.04, 0.27, 0.29), NEGRO)
	# interior: butaca de cuero, volante, taxímetro y el taxista con su gorra
	M.b(s, Vector3(0, 1.62, 0.0), Vector3(1.36, 0.05, 1.5), HIE, 0, 0, 0, false, M.DIAMANTE)
	M.redonda(s, Vector3(0, 1.80, -0.28), Vector3(0.62, 0.22, 0.60), 0.07, Color(0.36, 0.24, 0.17), [M.CUERO, M.CUERO, M.CUERO, M.CUERO])
	M.redonda(s, Vector3(0, 2.18, -0.56), Vector3(0.60, 0.74, 0.17), 0.07, Color(0.36, 0.24, 0.17), [M.CUERO, M.CUERO, M.CUERO, M.CUERO])
	M.redonda(s, Vector3(0, 2.62, -0.57), Vector3(0.30, 0.18, 0.13), 0.05, Color(0.36, 0.24, 0.17), [M.CUERO, M.CUERO, M.CUERO, M.CUERO])
	Fig.mete(s, "pas_2", Transform3D(Basis(), Vector3(0, 1.90, -0.36)), M.CARTON)
	M.t(s, Vector3(0, 2.62, -0.365), Vector3(0, 2.675, -0.365), 0.115, 0.105, Color(0.16, 0.2, 0.3), 12, M.LONA, M.LONA)
	M.b(s, Vector3(0, 2.615, -0.23), Vector3(0.17, 0.015, 0.11), NEGRO)
	M.redonda(s, Vector3(0, 1.80, 0.60), Vector3(1.16, 0.26, 0.30), 0.06, NEGRO)
	M.b(s, Vector3(0.34, 1.96, 0.52), Vector3(0.24, 0.15, 0.12), HIE)
	M.b(s, Vector3(0.34, 1.965, 0.456), Vector3(0.18, 0.075, 0.012), Color(1.0, 0.25, 0.15, 0.75))
	for k in 12:
		var a := TAU * k / 12.0
		var b := TAU * (k + 1) / 12.0
		var o := Vector3(0, 2.0, 0.30)
		var y := Vector3(0, 0.86, 0.5)
		M.t(s, o + Vector3(cos(a) * 0.17, 0, 0) + y * sin(a) * 0.17, o + Vector3(cos(b) * 0.17, 0, 0) + y * sin(b) * 0.17, 0.017, 0.017, NEGRO, 5)
	M.t(s, Vector3(0, 1.88, 0.50), Vector3(0, 2.0, 0.30), 0.022, 0.022, ACERO, 6, M.METAL)
	# maquinaria colgando: bloque, bombonas, tubos y cables, y las toberas
	M.b(s, Vector3(0, 0.98, -0.1), Vector3(0.98, 0.30, 1.9), HIE, 0, 0, 0, false, M.MOTOR)
	for l in [-1.0, 1.0]:
		M.t(s, Vector3(l * 0.36, 0.78, -0.62), Vector3(l * 0.36, 0.78, 0.42), 0.13, 0.13, COBRE if l > 0.0 else Color(0.32, 0.42, 0.36), 14, M.METAL, M.METAL)
		for z in [-0.4, 0.2]:
			M.t(s, Vector3(l * 0.36, 0.78, float(z) - 0.03), Vector3(l * 0.36, 0.78, float(z) + 0.03), 0.142, 0.142, NEGRO, 14, M.METAL)
		var ant := Vector3(l * 0.2, 0.92, 0.9)
		for p: Vector3 in [Vector3(l * 0.44, 0.72, 0.66), Vector3(l * 0.62, 0.68, 0.10), Vector3(l * 0.58, 0.74, -0.40), Vector3(l * 0.34, 0.90, -0.94)]:
			M.t(s, ant, p, 0.035, 0.035, NEGRO if l > 0.0 else Color(0.7, 0.14, 0.1), 7, M.PLASTICO)
			ant = p
		for q in [[0.74, 0.66], [-0.92, 0.62]]:
			M.t(s, Vector3(l * 0.42, 1.02, q[0]), Vector3(l * float(q[1]), 1.02, q[0]), 0.09, 0.09, ACERO, 10, M.METAL)
	M.t(s, Vector3(0.0, 0.84, -0.2), Vector3(0.0, 0.52, -0.2), 0.05, 0.02, ACERO, 8, M.METAL)
	M.b(s, Vector3(-0.1, 0.62, 0.55), Vector3(0.26, 0.2, 0.3), HIE, 0, 0, 0, false, M.RADIADOR)
	for q: Array in TOBERAS["aerotaxi"]:
		_tobera(s, q[0], Vector3.DOWN, q[1])
	for q: Array in EMPUJE["aerotaxi"]:
		_tobera(s, q[0], Vector3(0, 0, -1), q[1])
	_ficha(info, 0.5, 3.3, 3.45, 1.5, 0.8, 0.95, 3.3, 1.9)


static func _ficha(info: Dictionary, r: float, techo: float, alto: float, capo: float, x: float, z: float, largo: float, ancho: float) -> void:
	info["radio"] = r
	info["techo"] = techo
	info["alto_real"] = alto
	info["capo"] = capo
	info["ruedas"] = [Vector3(x, r, z), Vector3(-x, r, z), Vector3(x, r, -z), Vector3(-x, r, -z)]
	info["escapes"] = [Vector3(0.4, capo, -largo * 0.5 - 0.1), Vector3(-0.4, capo, -largo * 0.5 - 0.1)]
	info["ancho_rueda"] = 0.3
	info["largo"] = largo
	info["ancho"] = ancho
	info["bidones"] = Vector3(0, capo, -largo * 0.42)
	info["ruedas_visibles"] = false
	info["orugas_propias"] = true


# ------------------------------------------------------------------ rodadiscos

const R_SEC := [[-2.36, 0.72, 0.05, 0.04], [-2.30, 0.72, 0.62, 0.22], [-1.9, 0.76, 0.80, 0.38], [-1.2, 0.78, 0.84, 0.46], [-0.3, 0.74, 0.84, 0.47], [0.5, 0.66, 0.84, 0.40], [1.3, 0.56, 0.82, 0.29], [1.95, 0.48, 0.74, 0.20], [2.30, 0.43, 0.58, 0.13], [2.40, 0.42, 0.03, 0.02]]
const R_CAB := [[-1.75, 1.02, 0.05, 0.03], [-1.6, 1.05, 0.30, 0.12], [-1.0, 1.10, 0.52, 0.26], [-0.3, 1.10, 0.62, 0.32], [0.3, 1.02, 0.62, 0.30], [0.85, 0.86, 0.56, 0.18], [1.2, 0.74, 0.46, 0.06], [1.25, 0.73, 0.03, 0.02]]
const R_ZD := 1.46
const R_ZT := -1.42


static func rodadiscos(s: RefCounted, info: Dictionary) -> void:
	var e := 3.2
	var OCRE := Color(0.90, 0.42, 0.12)
	C.casco(s, R_SEC, e, 20, 28, M.PINTA, M.PANEL)
	C.casco(s, R_CAB, 2.4, 14, 22, M.PINTA, M.TECHO)
	# lunas en V, como una visera, con nervios
	C.trozo(s, R_CAB, 2.4, 0.16, 1.02, PI * 0.12, PI * 0.88, LUNA, M.VIDRIO, 0.010, 8, 14)
	for a in [0.36, 0.64]:
		C.junta(s, R_CAB, 2.4, 0.18, 1.0, PI * float(a), PI * float(a), 0.02, M.PINTA, 8, M.PANEL, 0.012)
	for l in [0.0, 1.0]:
		var q := func(a: float) -> float: return a if l == 0.0 else PI - a
		var sg := 1.0 if l == 0.0 else -1.0
		C.trozo(s, R_CAB, 2.4, -0.62, 0.10, q.call(0.10), q.call(0.80), LUNA, M.VIDRIO, 0.010, 6, 5)
		# puerta enorme de otro color, con su junta y remaches
		C.trozo(s, R_SEC, e, -0.62, 0.66, q.call(-0.55), q.call(0.98), OCRE, M.ESMALTE, 0.012, 10, 8)
		for z in [-0.62, 0.66]:
			C.junta(s, R_SEC, e, z, z, q.call(-0.55), q.call(0.98), 0.010, NEGRO, 8, M.PLASTICO, 0.012)
		C.junta(s, R_SEC, e, -0.62, 0.66, q.call(0.24), q.call(0.24), 0.008, NEGRO, 8, M.PLASTICO, 0.014)
		M.b(s, C.sup(R_SEC, -0.46, q.call(0.40), e, 0.025), Vector3(0.03, 0.035, 0.18), HIE)
		# óxido a manchas y planchas atornilladas
		for m in [[-0.50, -0.08, -0.50, -0.10, 0.12], [0.28, 0.62, -0.02, 0.42, -0.12], [0.82, 1.22, 0.62, 0.95, 0.1], [-2.18, -1.86, 0.25, 0.8, 0.1], [1.72, 2.12, 0.2, 0.7, 0.12], [-0.2, 0.2, 0.55, 0.85, 0.15]]:
			C.trozo(s, R_SEC, e, m[0], m[1], q.call(m[2]), q.call(m[3]), OXI, M.OXIDO, 0.018, 4, 4, 0.0, m[4])
		C.trozo(s, R_SEC, e, -0.98, -0.70, q.call(-0.1), q.call(0.5), ACERO, M.METAL, 0.016, 3, 4)
		for k in 6:
			M.bola(s, C.sup(R_SEC, -0.95 + (k % 2) * 0.22, q.call(-0.05 + 0.25 * (k / 2)), e, 0.022), Vector3(0.018, 0.018, 0.018), HIE, 5, M.METAL)
		# aletas de los pasos de rueda: aro que envuelve cada disco
		for w in [[R_ZD, 0.50, 0.50], [R_ZT, 0.68, 0.68]]:
			var r: float = w[1]
			var zz: float = w[0]
			for k in 16:
				var a := lerpf(-0.18, PI + 0.18, k / 16.0)
				var b := lerpf(-0.18, PI + 0.18, (k + 1) / 16.0)
				var c := (a + b) * 0.5
				M.co(s, Vector3(sg * 0.90, r + sin(c) * (r + 0.055), zz + cos(c) * (r + 0.055)), Vector3(0.15, 0, 0), Vector3(0, sin(c), cos(c)) * 0.022, Vector3(0, cos(c), -sin(c)) * (b - a) * (r + 0.09) * 0.52, M.PINTA if k % 5 != 2 else OXI, M.PANEL if k % 5 != 2 else M.OXIDO)
		# branquias tras la rueda de delante y tubo de escape lateral
		for k in 4:
			M.co(s, C.sup(R_SEC, 0.98 - k * 0.09, q.call(0.12), e, 0.015), Vector3(0.012, 0, 0), Vector3(0, 0.085, 0.03), Vector3(0, 0, 0.022), NEGRO, M.PLASTICO)
		M.t(s, Vector3(sg * 0.80, 0.24, 0.72), Vector3(sg * 0.86, 0.23, -0.62), 0.062, 0.062, COBRE, 10, M.CROMO_C, M.PLASTICO)
		for z in [0.4, 0.0, -0.4]:
			M.t(s, Vector3(sg * 0.835, 0.236, float(z) - 0.025), Vector3(sg * 0.835, 0.236, float(z) + 0.025), 0.074, 0.074, HIE, 10, M.METAL)
		# luces: rendija delante y detrás
		M.co(s, Vector3(sg * 0.44, 0.50, 2.27), Vector3(0.20, 0, -0.03 * sg * sg), Vector3(0, 0.026, 0), Vector3(0, 0, 0.03), Color(1.0, 0.93, 0.7, 0.75), M.LISA)
		M.co(s, Vector3(sg * 0.40, 0.80, -2.32), Vector3(0.22, 0, 0), Vector3(0, 0.028, 0), Vector3(0, 0, 0.03), Color(1.0, 0.18, 0.12, 0.75), M.LISA)
	# lomo: toma de aire, lamas y dos toberas entre las ruedas de atrás
	M.redonda(s, Vector3(0, 1.36, -0.62), Vector3(0.42, 0.16, 0.62), 0.05, OCRE)
	M.b(s, Vector3(0, 1.36, -0.30), Vector3(0.34, 0.10, 0.03), NEGRO, 0, 0, 0, false, M.RADIADOR)
	for k in 6:
		M.co(s, Vector3(0, 1.235 - k * 0.026, -1.04 - k * 0.15), Vector3(0.40 - k * 0.02, 0, 0), Vector3(0, 0.022, 0.03), Vector3(0, -0.012, 0.055), NEGRO, M.PLASTICO)
	for l in [-1.0, 1.0]:
		M.t(s, Vector3(l * 0.24, 0.62, -2.1), Vector3(l * 0.24, 0.62, -2.48), 0.13, 0.15, HIE, 14, M.METAL, M.PLASTICO)
		M.t(s, Vector3(l * 0.24, 0.62, -2.475), Vector3(l * 0.24, 0.62, -2.485), 0.11, 0.11, Color(1.0, 0.5, 0.15, 0.75), 14, M.FUEGO, M.FUEGO)
	# morro: labio, gancho y matrícula
	M.co(s, Vector3(0, 0.27, 2.12), Vector3(0.70, 0, 0), Vector3(0, 0.022, 0), Vector3(0, -0.01, 0.22), NEGRO, M.PLASTICO)
	M.b(s, Vector3(0, 0.3, -0.1), Vector3(1.4, 0.14, 4.0), NEGRO)
	s.cuad(Vector3(0.2, 0.40, -2.40), Vector3(-0.2, 0.40, -2.40), Vector3(-0.2, 0.51, -2.40), Vector3(0.2, 0.51, -2.40), Color.WHITE, M.matricula(4), Vector3(0, 0, -1))
	M.b(s, Vector3(0, 0.455, -2.36), Vector3(0.46, 0.16, 0.06), HIE)
	M.t(s, Vector3(-0.34, 1.22, -0.9), Vector3(-0.44, 1.95, -1.25), 0.010, 0.004, NEGRO, 4)
	info["radio"] = 0.50
	info["rueda_fija"] = "disco_tapado"
	info["r_ruedas"] = [1.0, 1.0, 1.36, 1.36]
	info["techo"] = 1.42
	info["alto_real"] = 1.5
	info["capo"] = 0.78
	info["ruedas"] = [Vector3(0.88, 0.50, R_ZD), Vector3(-0.88, 0.50, R_ZD), Vector3(0.88, 0.68, R_ZT), Vector3(-0.88, 0.68, R_ZT)]
	info["escapes"] = [Vector3(0.24, 0.62, -2.5), Vector3(-0.24, 0.62, -2.5)]
	info["ancho_rueda"] = 0.30
	info["largo"] = 4.9
	info["ancho"] = 2.1
	info["bidones"] = Vector3(0, 0.9, -2.1)


## Rueda de radio 1 tapada con un disco: aro de goma, plato por gajos y buje
static func disco(s: RefCounted) -> void:
	var e := Vector3(1, 0, 0)
	M.t(s, -e * 0.46, e * 0.46, 1.0, 1.0, Color(0.14, 0.14, 0.15), 30, M.PLASTICO, M.PLASTICO)
	for i in 30:
		var a := TAU * i / 30.0
		M.co(s, Vector3(0, cos(a), sin(a)) * 0.995, e * 0.44, Vector3(0, -sin(a), cos(a)) * 0.045, Vector3(0, cos(a), sin(a)) * 0.018, Color(0.19, 0.19, 0.2), M.PLASTICO)
	for l in [-1.0, 1.0]:
		M.t(s, e * l * 0.46, e * l * 0.54, 0.90, 0.84, ACERO, 28, M.METAL, M.METAL)
		for k in 6:
			var a0 := TAU * k / 6.0 + 0.03
			var a1 := TAU * (k + 1) / 6.0 - 0.03
			var col := Color(0.50, 0.49, 0.36) if k % 3 != 1 else Color(0.90, 0.42, 0.12)
			for j in 4:
				var a := lerpf(a0, a1, j / 4.0)
				var b := lerpf(a0, a1, (j + 1) / 4.0)
				var p := Vector3(0, cos(a), sin(a))
				var q := Vector3(0, cos(b), sin(b))
				s.cuad(p * 0.82 + e * l * 0.555, q * 0.82 + e * l * 0.555, q * 0.30 + e * l * 0.66, p * 0.30 + e * l * 0.66, col, M.PANEL if k % 3 != 1 else M.ESMALTE, e * l)
			var m := (a0 + a1) * 0.5
			M.t(s, Vector3(l * 0.57, cos(m) * 0.70, sin(m) * 0.70), Vector3(l * 0.61, cos(m) * 0.70, sin(m) * 0.70), 0.035, 0.028, HIE, 6, M.METAL)
		M.t(s, e * l * 0.60, e * l * 0.74, 0.27, 0.20, HIE, 16, M.METAL, M.METAL)
		M.t(s, e * l * 0.74, e * l * 0.78, 0.10, 0.08, COBRE, 10, M.CROMO_C, M.CROMO_C)


# ------------------------------------------------------------------ bólido flotante

const B_SEC := [[-2.40, 0.92, 0.05, 0.04], [-2.34, 0.92, 0.62, 0.20], [-1.8, 0.94, 0.86, 0.30], [-0.8, 0.94, 0.80, 0.33], [0.2, 0.90, 0.66, 0.31], [1.0, 0.84, 0.56, 0.26], [1.7, 0.78, 0.50, 0.22], [2.10, 0.74, 0.44, 0.19], [2.14, 0.74, 0.03, 0.02]]
const B_CAB := [[-1.5, 1.14, 0.05, 0.03], [-1.35, 1.18, 0.24, 0.10], [-0.7, 1.24, 0.42, 0.20], [-0.1, 1.24, 0.48, 0.23], [0.45, 1.12, 0.44, 0.18], [0.9, 1.00, 0.32, 0.08], [0.98, 0.98, 0.03, 0.02]]
const B_POD := [[-2.55, 0.86, 0.05, 0.05], [-2.50, 0.86, 0.30, 0.27], [-1.8, 0.86, 0.38, 0.35], [-0.8, 0.84, 0.36, 0.32], [0.3, 0.80, 0.33, 0.27], [1.3, 0.74, 0.35, 0.27], [2.0, 0.70, 0.33, 0.24], [2.38, 0.67, 0.26, 0.18], [2.44, 0.66, 0.03, 0.02]]
const B_X := 0.78


static func bolido(s: RefCounted, info: Dictionary) -> void:
	var e := 2.7
	C.casco(s, B_SEC, e, 20, 24, M.PINTA, M.PANEL)
	for l in [-1.0, 1.0]:
		C.casco(s, B_POD, 2.4, 22, 20, M.PINTA, M.PANEL, l * B_X)
		# ala fina que une cada góndola con el cuerpo
		M.co(s, Vector3(l * 0.62, 0.80, 0.35), Vector3(0.22, 0.0, 0), Vector3(0, 0.05, 0), Vector3(0, -0.01, 1.3), M.PINTA, M.PANEL)
		# faro redondo hundido en cada góndola, con aro, e intermitente
		M.t(s, Vector3(l * B_X, 0.665, 2.26), Vector3(l * B_X, 0.665, 2.47), 0.175, 0.165, NEGRO, 20, M.PLASTICO, M.PLASTICO)
		M.t(s, Vector3(l * (B_X - 0.075), 0.67, 2.45), Vector3(l * (B_X - 0.075), 0.67, 2.485), 0.075, 0.07, M.C_FARO, 14, M.FARO_R, M.FARO_R)
		M.t(s, Vector3(l * (B_X + 0.085), 0.67, 2.45), Vector3(l * (B_X + 0.085), 0.67, 2.48), 0.052, 0.048, Color(1.0, 0.5, 0.12, 0.75), 12, M.LISA, M.LISA)
		# lamas del capó de las góndolas y tapa de llenado
		for k in 6:
			C.trozo(s, B_POD, 2.4, 0.42 + k * 0.11, 0.49 + k * 0.11, PI * 0.36, PI * 0.64, NEGRO, M.PLASTICO, 0.012, 1, 4, l * B_X)
		for k in 5:
			C.trozo(s, B_POD, 2.4, -1.62 + k * 0.12, -1.55 + k * 0.12, PI * 0.34, PI * 0.66, NEGRO, M.PLASTICO, 0.012, 1, 4, l * B_X)
		M.t(s, C.sup(B_POD, -0.55, PI * 0.5, 2.4, 0.0) + Vector3(l * B_X, 0, 0), C.sup(B_POD, -0.55, PI * 0.5, 2.4, 0.02) + Vector3(l * B_X, 0, 0), 0.085, 0.08, ACERO, 14, M.CROMO_C, M.CROMO_C)
		# costado: franja del segundo color, junta y rozones
		var q := func(a: float) -> float: return a if l > 0.0 else PI - a
		C.trozo(s, B_POD, 2.4, -2.1, 1.9, q.call(-0.10), q.call(0.10), Color(0.95, 0.92, 0.84), M.ESMALTE, 0.010, 16, 2, l * B_X)
		C.junta(s, B_POD, 2.4, -2.3, 2.1, q.call(-0.42), q.call(-0.42), 0.012, NEGRO, 14, M.PLASTICO, 0.004, l * B_X)
		C.junta(s, B_POD, 2.4, -0.2, -0.2, q.call(-0.42), q.call(1.4), 0.008, NEGRO, 8, M.PLASTICO, 0.004, l * B_X)
		C.junta(s, B_POD, 2.4, 1.15, 1.15, q.call(-0.42), q.call(1.4), 0.008, NEGRO, 8, M.PLASTICO, 0.004, l * B_X)
		C.trozo(s, B_POD, 2.4, 1.50, 1.82, q.call(0.45), q.call(0.95), ACERO, M.METAL, 0.008, 3, 3, l * B_X, 0.14)
		C.trozo(s, B_POD, 2.4, -1.15, -0.86, q.call(0.35), q.call(0.8), OXI, M.OXIDO, 0.009, 3, 3, l * B_X, -0.12)
		# retrovisor en brazo, aletín de cola y piloto
		M.t(s, Vector3(l * 0.44, 1.14, 0.45), Vector3(l * 0.66, 1.26, 0.52), 0.014, 0.014, NEGRO, 5)
		M.redonda(s, Vector3(l * 0.72, 1.28, 0.52), Vector3(0.17, 0.09, 0.08), 0.03, M.PINTA)
		M.co(s, Vector3(l * B_X, 1.30, -2.10), Vector3(0.022, 0, 0), Vector3(l * 0.03, 0.16, -0.14), Vector3(0, 0.02, 0.26), M.PINTA, M.PANEL)
		M.co(s, Vector3(l * (B_X + 0.03), 1.44, -2.33), Vector3(0.028, 0, 0), Vector3(l * 0.006, 0.035, -0.03), Vector3(0, 0, 0.10), Color(1.0, 0.15, 0.1, 0.75), M.LISA)
	# boca central: marco, rejilla y separador
	M.redonda(s, Vector3(0, 0.70, 2.12), Vector3(0.94, 0.42, 0.22), 0.09, M.PINTA)
	M.redonda(s, Vector3(0, 0.70, 2.20), Vector3(0.80, 0.30, 0.10), 0.07, NEGRO)
	for k in 4:
		M.b(s, Vector3(0, 0.605 + k * 0.064, 2.262), Vector3(0.74, 0.018, 0.02), ACERO, 0, 0, 0, false, M.METAL)
	M.b(s, Vector3(0, 0.70, 2.27), Vector3(0.05, 0.27, 0.03), ACERO, 0, 0, 0, false, M.METAL)
	# burbuja con su marco y nervio central
	C.casco(s, B_CAB, 2.2, 14, 20, M.PINTA, M.TECHO)
	C.trozo(s, B_CAB, 2.2, -0.02, 0.86, PI * 0.10, PI * 0.90, LUNA, M.VIDRIO, 0.012, 8, 14)
	for l in [0.0, 1.0]:
		var q := func(a: float) -> float: return a if l == 0.0 else PI - a
		C.trozo(s, B_CAB, 2.2, -0.72, -0.10, q.call(0.22), q.call(1.02), LUNA, M.VIDRIO, 0.012, 6, 5)
	C.junta(s, B_CAB, 2.2, 0.0, 0.86, PI * 0.5, PI * 0.5, 0.016, M.PINTA, 8, M.PANEL, 0.014)
	# lomo: lamas grandes y tapa del motor
	for k in 7:
		C.trozo(s, B_SEC, e, -2.10 + k * 0.10, -2.04 + k * 0.10, PI * 0.36, PI * 0.64, NEGRO, M.PLASTICO, 0.012, 1, 6)
	M.b(s, Vector3(0, 0.90, -2.40), Vector3(0.62, 0.16, 0.05), NEGRO, 0, 0, 0, false, M.RADIADOR)
	M.b(s, Vector3(0, 1.03, -2.36), Vector3(0.70, 0.035, 0.06), Color(1.0, 0.16, 0.1, 0.75))
	s.cuad(Vector3(0.2, 0.72, -2.425), Vector3(-0.2, 0.72, -2.425), Vector3(-0.2, 0.82, -2.425), Vector3(0.2, 0.82, -2.425), Color.WHITE, M.matricula(0), Vector3(0, 0, -1))
	M.b(s, Vector3(0, 0.76, -2.36), Vector3(0.48, 0.16, 0.08), HIE)
	# panza: placas y luz azul
	M.b(s, Vector3(0, 0.58, -0.2), Vector3(1.05, 0.10, 3.7), HIE, 0, 0, 0, false, M.METAL)
	for z in [-1.2, 0.0, 1.0]:
		M.b(s, Vector3(0, 0.525, z), Vector3(0.6, 0.02, 0.42), AZUL)
	for q: Array in TOBERAS["bolido"]:
		_tobera(s, q[0], Vector3.DOWN, q[1])
	for q: Array in EMPUJE["bolido"]:
		_tobera(s, Vector3(signf(q[0].x) * B_X, 0.86, -2.62), Vector3(0, 0, -1), q[1])
	_ficha(info, 0.4, 1.5, 1.6, 0.98, 0.78, 1.5, 5.1, 2.35)


# ------------------------------------------------------------------ vida

## Llamas y letrero (d = Andante, recién creado)
static func empezar(d: RefCounted, tipo: String) -> void:
	for q: Array in TOBERAS.get(tipo, []):
		var f: MeshInstance3D = d.get_script().llama(q[1], q[2])
		f.position = q[0]
		d.cuerpo.add_child(f)
		d.llamas.append(f)
	for q: Array in EMPUJE.get(tipo, []):
		var f: MeshInstance3D = d.get_script().llama(q[1], q[2])
		f.position = q[0] if tipo != "bolido" else Vector3(signf(q[0].x) * B_X, 0.86, -2.62)
		f.rotation.x = PI * 0.5
		d.cuerpo.add_child(f)
		d.llamas.append(f)
	if tipo == "aerotaxi":
		for f in [1.0, -1.0]:
			var e := Label3D.new()
			e.text = "TAXI"
			e.font_size = 64
			e.pixel_size = 0.0034
			e.modulate = Color(0.08, 0.06, 0.03)
			e.outline_size = 6
			e.outline_modulate = Color(0.08, 0.06, 0.03)
			e.position = Vector3(0, 3.135, -0.16 + f * 0.134)
			e.rotation.y = 0.0 if f > 0.0 else PI
			d.cuerpo.add_child(e)


## Los que flotan suben y bajan un poco, se tumban en las curvas y encienden las toberas según el gas
static func mueve(d: RefCounted, tipo: String, v: float, gas: float, c: CocheSim, dt: float) -> void:
	if not TOBERAS.has(tipo):
		return
	var t: float = d._t
	var lat := c.lat_acel if c != null else 3.0 * sin(t * 0.6)
	var cae := c != null and c.volcado_t > 0.0
	d._incl = lerpf(d._incl, 0.0 if cae else clampf(lat * 0.022, -0.26, 0.26), minf(1.0, dt * 4.0))
	d._vf = lerpf(d._vf, v, minf(1.0, dt * 2.5))
	d._k = lerpf(d._k, 0.0 if cae else clampf((v - d._vf) * -0.035, -0.10, 0.13), minf(1.0, dt * 4.0))
	var alto := 0.0 if cae else 0.10 + 0.06 * sin(t * 2.1) + 0.02 * sin(t * 5.3)
	d.cuerpo.transform = Transform3D(Basis(Vector3(0, 0, 1), d._incl) * Basis(Vector3.RIGHT, d._k + 0.012 * sin(t * 1.7)), Vector3(0, alto, 0))
	var n: int = (TOBERAS[tipo] as Array).size()
	for i in d.llamas.size():
		var f: MeshInstance3D = d.llamas[i]
		var k := (0.55 + 0.25 * sin(t * 9.0 + i)) if i < n else clampf(0.12 + gas * 0.75 + absf(v) * 0.004 + (0.4 if c != null and c.nitro_t > 0.0 else 0.0), 0.0, 1.5)
		d.get_script().arde(f, 0.0 if cae else k)
