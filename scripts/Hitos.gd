extends RefCounted
## Cosas grandes repartidas por el desierto para que no esté vacío: campamentos con camellos, avión estrellado,
## costillar gigante, ruinas, molino de agua, contenedores, radiofaro, arco de roca. Una malla y una llamada cada una.

const M := preload("res://scripts/Malla.gd")
const ARENISCA := Color(0.78, 0.6, 0.42)
const HUESO := Color(0.88, 0.83, 0.72)
const OXI := Color(0.62, 0.42, 0.3)
const NEGRO := Color(0.1, 0.09, 0.09)
# radio que ocupa y sitio donde mirar el suelo
const TIPOS := ["campamento", "avion", "costillas", "ruinas", "molino", "contenedores", "radiofaro", "arco"]
const RADIOS := {"campamento": 7.5, "avion": 9.0, "costillas": 6.5, "ruinas": 7.5, "molino": 2.6, "contenedores": 6.5, "radiofaro": 2.2, "arco": 9.5}

static var _mallas := {}


static func malla(id: String) -> ArrayMesh:
	if not _mallas.has(id):
		var s := M.new()
		var r := RandomNumberGenerator.new()
		r.seed = hash(id)
		match id:
			"campamento": _campamento(s, r)
			"avion": _avion(s)
			"costillas": _costillas(s, r)
			"ruinas": _ruinas(s, r)
			"molino": _molino(s)
			"contenedores": _contenedores(s)
			"radiofaro": _radiofaro(s)
			"arco": _arco(s, r)
		_mallas[id] = s.malla()
	return _mallas[id]


static func _jaima(s: RefCounted, c: Vector3, giro: float, a: Color, b: Color) -> void:
	var t := Transform3D(Basis(Vector3.UP, giro), c)
	var L := 4.4
	var W := 3.2
	# tela a dos aguas con la cumbrera hundida entre los palos, a franjas
	var n := 8
	for i in n:
		var z0 := -L * 0.5 + L * i / n
		var z1 := -L * 0.5 + L * (i + 1) / n
		var y0 := 2.3 - 0.35 * sin(PI * fposmod(float(i) / n * 2.0, 1.0))
		var y1 := 2.3 - 0.35 * sin(PI * fposmod(float(i + 1) / n * 2.0, 1.0))
		if i + 1 == n / 2 or i + 1 == n:
			y1 = 2.3
		var col := a if i % 2 == 0 else b
		for l in [-1.0, 1.0]:
			s.cuad(t * Vector3(0, y0, z0), t * Vector3(0, y1, z1), t * Vector3(l * W * 0.5, 1.15, z1), t * Vector3(l * W * 0.5, 1.15, z0), col, M.LONA, t.basis * Vector3(l * 0.7, 1, 0))
			if l > 0.0:
				s.cuad(t * Vector3(l * W * 0.5, 1.15, z0), t * Vector3(l * W * 0.5, 1.15, z1), t * Vector3(l * W * 0.58, 0.0, z1), t * Vector3(l * W * 0.58, 0.0, z0), col, M.LONA, t.basis * Vector3(l, 0.1, 0))
	for z in [-L * 0.5, 0.0, L * 0.5]:
		M.t(s, t * Vector3(0, 0, z), t * Vector3(0, 2.42, z), 0.05, 0.04, Color(0.5, 0.36, 0.22), 6, M.MADERA)
		M.t(s, t * Vector3(-W * 0.5, 0, z), t * Vector3(-W * 0.5, 1.2, z), 0.035, 0.03, Color(0.5, 0.36, 0.22), 6, M.MADERA)
	M.co(s, t * Vector3(-0.2, 0.03, 0), t.basis * Vector3(1.3, 0, 0), Vector3(0, 0.02, 0), t.basis * Vector3(0, 0, 1.9), Color(0.72, 0.2, 0.16), M.FLORES)


static func camello(s: RefCounted, c: Vector3, giro: float, sentado := false) -> void:
	var t := Transform3D(Basis(Vector3.UP, giro), c + Vector3(0, -0.95 if sentado else 0.0, 0))
	var p := Color(0.76, 0.57, 0.36)
	var o := Color(0.6, 0.43, 0.26)
	M.bola(s, t * Vector3(0, 1.62, 0), Vector3(0.44, 0.46, 0.92) if absf(sin(giro)) < 0.5 else Vector3(0.92, 0.46, 0.44), p, 10, M.CUERO)
	M.bola(s, t * Vector3(0, 2.08, -0.1), Vector3(0.24, 0.36, 0.32), p, 8, M.CUERO)
	M.t(s, t * Vector3(0, 1.62, 0.75), t * Vector3(0, 1.75, 1.3), 0.2, 0.15, p, 8, M.CUERO)
	M.t(s, t * Vector3(0, 1.72, 1.26), t * Vector3(0, 2.5, 1.55), 0.15, 0.11, p, 8, M.CUERO)
	M.t(s, t * Vector3(0, 2.5, 1.5), t * Vector3(0, 2.42, 2.0), 0.14, 0.09, p, 8, M.CUERO)
	for l in [-1.0, 1.0]:
		M.t(s, t * Vector3(l * 0.09, 2.6, 1.5), t * Vector3(l * 0.13, 2.74, 1.46), 0.04, 0.02, o, 5)
		for z in [0.55, -0.6]:
			if not sentado:
				M.t(s, t * Vector3(l * 0.24, 1.5, z), t * Vector3(l * 0.23, 0.8, z + 0.05), 0.15, 0.08, p, 7, M.CUERO)
				M.t(s, t * Vector3(l * 0.23, 0.8, z + 0.05), t * Vector3(l * 0.23, 0.0, z), 0.075, 0.075, o, 7, M.CUERO)
	M.t(s, t * Vector3(0, 1.7, -0.9), t * Vector3(0, 1.1, -1.05), 0.035, 0.02, o, 5)
	# la manta
	M.co(s, t * Vector3(0, 2.02, 0.3), t.basis * Vector3(0.44, 0, 0), Vector3(0, 0.05, 0), t.basis * Vector3(0, 0, 0.26), Color(0.7, 0.15, 0.12), M.FLORES)


static func _campamento(s: RefCounted, r: RandomNumberGenerator) -> void:
	_jaima(s, Vector3(-3.4, 0, 0.6), 0.35, Color(0.82, 0.74, 0.6), Color(0.45, 0.2, 0.14))
	_jaima(s, Vector3(3.6, 0, 2.2), -0.7, Color(0.24, 0.2, 0.19), Color(0.62, 0.52, 0.4))
	# hoguera: piedras en corro, leña y llama encendida
	var f := Vector3(0.6, 0, -1.6)
	for k in 8:
		var a := k * TAU / 8.0
		M.bola(s, f + Vector3(cos(a) * 0.55, 0.08, sin(a) * 0.55), Vector3(0.17, 0.13, 0.15), Color(0.42, 0.38, 0.35), 6, M.LISA)
	for k in 4:
		var a := k * TAU / 4.0 + 0.3
		M.t(s, f + Vector3(cos(a) * 0.4, 0.05, sin(a) * 0.4), f + Vector3(cos(a) * 0.05, 0.42, sin(a) * 0.05), 0.05, 0.04, Color(0.3, 0.2, 0.13), 6, M.MADERA)
	M.t(s, f + Vector3(0, 0.08, 0), f + Vector3(0.05, 0.75, 0), 0.22, 0.01, Color(1.0, 0.55, 0.12, 0.75), 7, M.LISA)
	M.t(s, f + Vector3(0, 0.08, 0), f + Vector3(-0.03, 0.5, 0.03), 0.14, 0.01, Color(1.0, 0.85, 0.35, 0.75), 7, M.LISA)
	camello(s, Vector3(-0.8, 0, -5.0), 1.4)
	camello(s, Vector3(3.2, 0, -4.4), -2.6)
	camello(s, Vector3(5.6, 0, -2.4), 0.4, true)
	for k in 5:
		var q := Vector3(r.randf_range(-6, 6), 0, r.randf_range(-3, 5))
		M.t(s, q, q + Vector3(0, 0.55, 0), 0.2, 0.15, Color(0.66, 0.36, 0.22), 9, M.LISA)
	for k in 3:
		M.b(s, Vector3(-5.6 + k * 0.7, 0.28, -2.0 + (k % 2) * 0.5), Vector3(0.6, 0.55, 0.6), Color(0.62, 0.46, 0.3), 0, 0, 0, false, M.MADERA)


static func _avion(s: RefCounted) -> void:
	var t := Transform3D(Basis(Vector3(1, 0, 0), 0.13) * Basis(Vector3(0, 0, 1), 0.16), Vector3(0, 0.75, 0))
	var blanco := Color(0.86, 0.86, 0.84)
	var sec := [[-1.5, 1.25], [1.0, 1.35], [4.5, 1.35], [6.6, 1.1], [7.8, 0.55]]
	for i in sec.size() - 1:
		M.t(s, t * Vector3(0, 0, sec[i][0]), t * Vector3(0, 0, sec[i + 1][0]), sec[i][1], sec[i + 1][1], blanco, 16, M.PANEL)
	M.t(s, t * Vector3(0, 0, -1.52), t * Vector3(0, 0, -1.48), 1.18, 1.18, NEGRO, 16, M.LISA, M.LISA)
	for l in [-1.0, 1.0]:
		for k in 7:
			var a := t * Vector3(l * 1.33, 0.32, -0.8 + k * 0.8)
			M.co(s, a, t.basis * Vector3(0.05, 0.02, 0), t.basis * Vector3(0, 0.17, 0), t.basis * Vector3(0, 0, 0.13), NEGRO, M.VIDRIO)
		M.co(s, t * Vector3(l * 1.36, 0.02, 2.4), t.basis * Vector3(0.02, 0, 0), t.basis * Vector3(0, 0.09, 0), t.basis * Vector3(0, 0, 4.0), Color(0.75, 0.13, 0.1), M.LISA)
	# un ala clavada y la otra tirada
	s.cuad(t * Vector3(1.1, -0.4, 3.4), t * Vector3(1.1, -0.4, 0.9), t * Vector3(7.4, 1.3, -0.4), t * Vector3(7.4, 1.3, 0.9), blanco, M.PANEL, Vector3(0, 1, 0))
	s.cuad(t * Vector3(1.1, -0.6, 3.4), t * Vector3(1.1, -0.6, 0.9), t * Vector3(7.4, 1.22, -0.4), t * Vector3(7.4, 1.22, 0.9), Color(0.6, 0.6, 0.6), M.PANEL, Vector3(0, -1, 0))
	M.t(s, t * Vector3(3.6, 0.0, 0.8), t * Vector3(3.6, 0.0, 3.0), 0.55, 0.42, Color(0.5, 0.5, 0.52), 14, M.METAL)
	M.co(s, Vector3(-5.2, 0.25, 1.4), Vector3(2.8, 0.1, 0.5), Vector3(0, 0.09, 0.02), Vector3(-0.3, 0, 1.0), blanco, M.PANEL)
	# la cola, partida unos metros más atrás
	var q := Transform3D(Basis(Vector3(0, 1, 0), 0.5) * Basis(Vector3(0, 0, 1), -0.35), Vector3(0.8, 0.7, -5.6))
	M.t(s, q * Vector3(0, 0, 1.6), q * Vector3(0, 0.3, -1.8), 1.1, 0.45, blanco, 14, M.PANEL)
	M.co(s, q * Vector3(0, 1.75, -1.2), q.basis * Vector3(0.09, 0, 0), q.basis * Vector3(0, 1.35, -0.45), q.basis * Vector3(0, 0, 0.75), Color(0.75, 0.13, 0.1), M.PANEL)
	M.co(s, q * Vector3(0, 0.5, -1.5), q.basis * Vector3(2.0, 0, -0.2), q.basis * Vector3(0, 0.07, 0), q.basis * Vector3(0, 0, 0.55), blanco, M.PANEL)
	M.b(s, Vector3(3.4, 0.2, -3.6), Vector3(0.8, 0.5, 0.6), OXI, 0, 0, 0, false, M.OXIDO)
	M.b(s, Vector3(-3.0, 0.15, -2.6), Vector3(1.2, 0.3, 0.9), blanco, 0.2, 0.1, 0.1, false, M.PANEL)


static func _costillas(s: RefCounted, r: RandomNumberGenerator) -> void:
	for i in 9:
		var z := -4.8 + i * 1.15
		var k := sin(PI * (i + 1.4) / 11.0)
		M.bola(s, Vector3(0, 0.12, z), Vector3(0.42, 0.34, 0.46), HUESO, 8, M.LISA)
		for l in [-1.0, 1.0]:
			if i == 3 and l > 0.0:
				continue
			var p := Vector3(l * 0.2, 0.1, z)
			var rad := 0.24 * (0.6 + 0.4 * k)
			var n := 7 if i != 6 or l < 0.0 else 4      # alguna rota
			for j in n:
				var a := lerpf(-0.15, 2.45, float(j + 1) / 7.0)
				var q := Vector3(l * (0.3 + sin(a) * 2.5 * k), 0.1 + (1.0 - cos(a)) * 2.3 * k, z + 0.35 * sin(a * 0.8))
				var rb := rad * (1.0 - 0.11 * (j + 1))
				M.t(s, p, q, rad * (1.0 - 0.11 * j), rb, HUESO, 7, M.LISA)
				p = q
	# el cráneo, medio enterrado
	M.bola(s, Vector3(0.5, 0.75, 6.3), Vector3(1.15, 1.0, 1.5), HUESO, 12, M.LISA)
	M.b(s, Vector3(0.6, 0.4, 7.9), Vector3(1.2, 0.8, 1.6), HUESO, 0.3, 0.0, 0.2)
	for l in [-1.0, 1.0]:
		M.bola(s, Vector3(0.5 + l * 0.78, 0.98, 6.95), Vector3(0.34, 0.36, 0.34), NEGRO, 8, M.LISA)
		var p := Vector3(0.5 + l * 0.8, 1.35, 5.8)
		for j in 5:
			var q := p + Vector3(l * (0.55 - j * 0.12), 0.28 + j * 0.12, -0.3 + j * 0.12)
			M.t(s, p, q, 0.24 - j * 0.045, 0.2 - j * 0.045, Color(0.55, 0.46, 0.36), 8, M.LISA)
			p = q


static func _ruinas(s: RefCounted, r: RandomNumberGenerator) -> void:
	# puerta con arco, muro caído y columnas rotas
	for l in [-1.0, 1.0]:
		for j in 6:
			M.b(s, Vector3(l * 2.0 + r.randf_range(-0.04, 0.04), 0.35 + j * 0.68, 0), Vector3(1.05, 0.66, 1.15), M._tono(ARENISCA, r.randf_range(0.86, 1.08)), 0, 0, 0, false, M.LISA)
	for j in 9:
		var a := PI * (j + 0.5) / 9.0
		var c := Vector3(cos(a) * 2.0, 4.1 + sin(a) * 1.65, 0)
		var x := Vector3(-sin(a), cos(a), 0)
		M.co(s, c, x * 0.36, Vector3(cos(a), sin(a), 0) * 0.42, Vector3(0, 0, 0.55), M._tono(ARENISCA, 0.88 + 0.2 * (j % 2)), M.LISA)
	for k in 7:
		var alto := maxf(0.4, 3.2 - absf(k - 1.0) * 0.55 + r.randf_range(-0.5, 0.4))
		M.b(s, Vector3(3.1 + k * 0.85, alto * 0.5, 0.05), Vector3(0.84, alto, 0.7), M._tono(ARENISCA, r.randf_range(0.8, 1.0)), 0, 0, 0, false, M.LISA)
	for q in [[-4.6, 1.6, 3.6], [-4.8, -1.4, 1.5], [-2.0, -4.2, 2.6], [1.6, -4.4, 0.9]]:
		var c := Vector3(q[0], 0, q[1])
		M.b(s, c + Vector3(0, 0.15, 0), Vector3(1.1, 0.3, 1.1), M._tono(ARENISCA, 0.85), 0, 0, 0, false, M.LISA)
		M.t(s, c + Vector3(0, 0.3, 0), c + Vector3(0, q[2], 0), 0.4, 0.35, ARENISCA, 12, M.LISA)
		if q[2] > 3.0:
			M.b(s, c + Vector3(0, float(q[2]) + 0.15, 0), Vector3(1.05, 0.32, 1.05), M._tono(ARENISCA, 1.05), 0, 0, 0, false, M.LISA)
	M.t(s, Vector3(-3.4, 0.3, -2.6), Vector3(-1.0, 0.34, -1.7), 0.37, 0.35, M._tono(ARENISCA, 0.95), 12, M.LISA)
	M.t(s, Vector3(3.2, 0.3, -3.6), Vector3(4.8, 0.32, -2.6), 0.36, 0.36, M._tono(ARENISCA, 0.9), 12, M.LISA)
	for k in 9:
		M.b(s, Vector3(r.randf_range(-5, 7), 0.12, r.randf_range(-4, 3)), Vector3(r.randf_range(0.3, 0.8), r.randf_range(0.25, 0.5), r.randf_range(0.3, 0.7)), M._tono(ARENISCA, r.randf_range(0.75, 1.05)), 0.04, 0.02, 0.05)


static func _molino(s: RefCounted) -> void:
	# torre de celosía; las aspas van aparte porque giran
	var h := 7.6
	for a in 4:
		var x := 1.25 * (1 if a % 2 == 0 else -1)
		var z := 1.25 * (1 if a < 2 else -1)
		M.t(s, Vector3(x, 0, z), Vector3(x * 0.16, h, z * 0.16), 0.07, 0.05, OXI, 6, M.OXIDO)
	for k in 6:
		var y0 := h * k / 6.0
		var y1 := h * (k + 1) / 6.0
		var w0 := 1.25 * lerpf(1.0, 0.16, k / 6.0)
		var w1 := 1.25 * lerpf(1.0, 0.16, (k + 1) / 6.0)
		for q in [[1, 1, -1, 1], [-1, 1, -1, -1], [-1, -1, 1, -1], [1, -1, 1, 1]]:
			M.t(s, Vector3(q[0] * w0, y0, q[1] * w0), Vector3(q[2] * w1, y1, q[3] * w1), 0.03, 0.03, OXI, 5, M.OXIDO)
	M.b(s, Vector3(0, h + 0.05, 0), Vector3(0.5, 0.3, 0.9), OXI, 0, 0, 0, false, M.OXIDO)
	s.cuad(Vector3(0, h + 0.65, -1.2), Vector3(0, h + 0.5, -2.5), Vector3(0, h - 0.45, -2.5), Vector3(0, h - 0.2, -1.2), Color(0.75, 0.2, 0.14), M.ACANALADO, Vector3(1, 0, 0))
	M.t(s, Vector3(0, h + 0.1, -0.4), Vector3(0, h + 0.05, -1.3), 0.04, 0.04, OXI, 6)
	# abrevadero de chapa con agua
	M.t(s, Vector3(2.7, 0, 0.4), Vector3(2.7, 0.75, 0.4), 1.25, 1.25, Color(0.6, 0.62, 0.62), 18, M.ACANALADO, M.METAL)
	M.t(s, Vector3(2.7, 0.75, 0.4), Vector3(2.7, 0.77, 0.4), 1.15, 1.15, Color(0.2, 0.42, 0.48), 18, M.LISA, M.LISA)
	M.t(s, Vector3(0, 0.9, 0), Vector3(2.0, 0.95, 0.35), 0.05, 0.05, OXI, 6)


static func aspas() -> ArrayMesh:
	if not _mallas.has("aspas"):
		var s := M.new()
		for k in 14:
			var a := k * TAU / 14.0
			var d := Vector3(cos(a), sin(a), 0)
			var p := Vector3(-sin(a), cos(a), 0)
			M.co(s, d * 1.05, d * 0.55, (p + Vector3(0, 0, 0.6)).normalized() * 0.17, Vector3(0, 0, 0.012), Color(0.7, 0.71, 0.7) if k % 5 != 0 else OXI, M.ACANALADO if k % 5 != 0 else M.OXIDO)
		M.t(s, Vector3(0, 0, -0.12), Vector3(0, 0, 0.12), 0.16, 0.16, OXI, 10, M.OXIDO)
		_mallas["aspas"] = s.malla()
	return _mallas["aspas"]


static func _contenedores(s: RefCounted) -> void:
	for q in [[Vector3(0, 1.3, 0), 0.0, 0.0, Color(0.16, 0.36, 0.55)], [Vector3(3.2, 1.3, 1.6), 0.4, 0.0, Color(0.66, 0.24, 0.14)], [Vector3(0.6, 3.9, 0.3), 0.12, 0.0, Color(0.72, 0.6, 0.2)], [Vector3(-4.6, 1.05, 0.8), -0.5, 0.35, Color(0.24, 0.42, 0.3)]]:
		var t := Transform3D(Basis(Vector3.UP, q[1]) * Basis(Vector3(0, 0, 1), q[2]), q[0])
		M.co(s, t.origin, t.basis * Vector3(1.22, 0, 0), t.basis * Vector3(0, 1.3, 0), t.basis * Vector3(0, 0, 3.03), q[3], M.ACANALADO)
		for z in [-3.05, 3.05]:
			M.co(s, t * Vector3(0, 0, z), t.basis * Vector3(1.22, 0, 0), t.basis * Vector3(0, 1.3, 0), t.basis * Vector3(0, 0, 0.03), M._tono(q[3], 0.8), M.OXIDO)
			for x in [-0.4, 0.4]:
				M.t(s, t * Vector3(x, -1.15, z * 1.02), t * Vector3(x, 1.15, z * 1.02), 0.03, 0.03, Color(0.6, 0.6, 0.6), 5)
	for k in 6:
		var c := Vector3(-1.9 + (k % 3) * 0.75, 0.0, -4.3 - (k / 3) * 0.8)
		M.t(s, c, c + Vector3(0, 0.88, 0), 0.3, 0.3, [Color(0.7, 0.16, 0.1), Color(0.2, 0.32, 0.5), OXI][k % 3], 12, M.OXIDO)
	for k in 4:
		M.rueda(s, Vector3(2.4, 0.16 + k * 0.3, -3.6), Vector3.UP, 0.52, 0.3, 0)


static func _radiofaro(s: RefCounted) -> void:
	var h := 19.0
	for k in 10:
		var y0 := h * k / 10.0
		var y1 := h * (k + 1) / 10.0
		var col := Color(0.78, 0.14, 0.1) if k % 2 == 0 else Color(0.9, 0.9, 0.88)
		for a in 3:
			var an := a * TAU / 3.0
			var am := (a + 1) * TAU / 3.0
			M.t(s, Vector3(cos(an) * 0.32, y0, sin(an) * 0.32), Vector3(cos(an) * 0.32, y1, sin(an) * 0.32), 0.04, 0.04, col, 5, M.LISA)
			M.t(s, Vector3(cos(an) * 0.32, y0, sin(an) * 0.32), Vector3(cos(am) * 0.32, y1, sin(am) * 0.32), 0.022, 0.022, col, 4, M.LISA)
	M.bola(s, Vector3(0, h + 0.15, 0), Vector3(0.2, 0.24, 0.2), Color(1.0, 0.2, 0.1, 0.75), 8, M.LISA)
	for a in 3:
		var an := a * TAU / 3.0 + 0.5
		M.t(s, Vector3(0, h * 0.8, 0), Vector3(cos(an) * 8.0, 0, sin(an) * 8.0), 0.016, 0.016, Color(0.3, 0.3, 0.3), 3)
	M.b(s, Vector3(1.9, 1.0, 0.8), Vector3(1.8, 2.0, 1.6), Color(0.82, 0.8, 0.74), 0, 0, 0, false, M.PANEL)
	M.b(s, Vector3(1.9, 2.05, 0.8), Vector3(2.1, 0.12, 1.9), Color(0.45, 0.45, 0.46), 0, 0, 0, false, M.ACANALADO)
	M.b(s, Vector3(1.0, 0.9, 0.8), Vector3(0.04, 1.6, 0.8), Color(0.3, 0.36, 0.3))
	M.t(s, Vector3(0, 9.0, 0.35), Vector3(0, 9.0, 0.6), 0.7, 0.85, Color(0.9, 0.9, 0.9), 16, M.LISA)


static func _arco(s: RefCounted, r: RandomNumberGenerator) -> void:
	# arco natural de arenisca: tubo gordo con bultos, a capas
	var n := 13
	var m := 11
	var pp := PackedVector3Array()
	var tt := PackedVector2Array()
	var nz := FastNoiseLite.new()
	nz.seed = 4
	nz.frequency = 0.35
	for j in n:
		var a := lerpf(-0.12, PI + 0.12, float(j) / (n - 1))
		var c := Vector3(cos(a) * 7.0, sin(a) * 6.6 - 0.4, 0)
		var d := Vector3(cos(a), sin(a), 0)
		var g := lerpf(2.7, 1.35, pow(sin(clampf(a, 0.0, PI)), 0.7))
		for i in m + 1:
			var b := TAU * i / m
			var q := c + (d * cos(b) * g + Vector3(0, 0, sin(b) * g * 1.25))
			q += (q - c).normalized() * nz.get_noise_3dv(Vector3(q.x, q.y * 2.2, q.z if i < m else q.z) * 1.0) * 1.1
			if i == m:
				q = pp[pp.size() - m]
			pp.push_back(q)
			tt.push_back(M.uv(M.CARTON, 0.5, 0.5))
	var am := TAU * float((m + 1) / 2) / m
	s.piel(pp, tt, m + 1, n, ARENISCA, Vector3(0, cos(am), sin(am)))
	# color a capas según la altura
	for i in s.v.size():
		var k := 0.8 + 0.22 * (0.5 + 0.5 * sin(s.v[i].y * 2.6 + sin(s.v[i].x) * 0.7)) + 0.06 * sin(s.v[i].y * 7.0)
		s.c[i] = Color(ARENISCA.r * k, ARENISCA.g * k * 0.96, ARENISCA.b * k * 0.9)
	for k in 8:
		var l := 1.0 if k % 2 == 0 else -1.0
		M.bola(s, Vector3(l * r.randf_range(5.0, 9.5), 0.2, r.randf_range(-3.5, 3.5)), Vector3(r.randf_range(0.5, 1.4), r.randf_range(0.4, 0.9), r.randf_range(0.5, 1.2)), M._tono(ARENISCA, r.randf_range(0.6, 0.85)), 7, M.CARTON)
