extends RefCounted
## La formación tortuga: veinte legionarios bajo sus escudos, que caminan de verdad, y el portaestandarte encima.
## Los escudos van en la malla fija; piernas y cuerpos, en MultiMesh.

const M := preload("res://scripts/Malla.gd")
const Fig := preload("res://scripts/Figuras.gd")
const Piezas := preload("res://scripts/Piezas.gd")
const ORO := Color(0.92, 0.7, 0.22)
const MADERA := Color(0.55, 0.36, 0.2)
const COLS := 4
const FILAS := 5
const DX := 0.62
const DZ := 0.74
const Z0 := 1.52               # primera fila
const TECHO := 2.02
const CADERA := 0.86
const ALFEREZ := Vector3(0, 2.13, -0.35)          # el que va de pie encima
const VELOCES := 4.6


# ------------------------------------------------------------------ modelo

## Punto del escudo: u de −1 a 1 (ancho), v de −1 a 1 (alto), off = lo que sobresale
static func _pt(u: float, v: float, off: float) -> Vector3:
	var a := u * 0.62
	return Vector3(sin(a) * (0.70 + off), v * 0.57, cos(a) * (0.70 + off) - 0.70)


## Escudo curvo con su umbo, borde de bronce, alas y rayos. T lo coloca (mira a +z)
static func escudo(s: RefCounted, t: Transform3D, fino := true) -> void:
	var e := M.new()
	var col := M.PINTA
	for k in 6:
		var u0 := -1.0 + k / 3.0
		var u1 := u0 + 1.0 / 3.0
		var um := (u0 + u1) * 0.31
		var fu := Vector3(sin(um), 0, cos(um))
		e.cuad(_pt(u0, -1, 0), _pt(u1, -1, 0), _pt(u1, 1, 0), _pt(u0, 1, 0), col, M.LONA, fu)
		e.cuad(_pt(u0, -1, -0.03), _pt(u1, -1, -0.03), _pt(u1, 1, -0.03), _pt(u0, 1, -0.03), MADERA, M.MADERA, -fu)
		for v in [-1.0, 1.0]:
			M.t(e, _pt(u0, v, -0.012), _pt(u1, v, -0.012), 0.022, 0.022, ORO, 5, M.METAL)
	for u in [-1.0, 1.0]:
		M.t(e, _pt(u, -1, -0.012), _pt(u, 1, -0.012), 0.022, 0.022, ORO, 5, M.METAL)
	if fino:
		var o := 0.008
		for l in [-1.0, 1.0]:
			# ala de tres plumas
			for k in 3:
				var v0 := 0.16 + k * 0.13
				e.cuad(_pt(l * 0.2, v0 - 0.02, o), _pt(l * (0.52 + 0.14 * k), v0 + 0.16 + 0.06 * k, o), _pt(l * (0.58 + 0.14 * k), v0 + 0.30 + 0.05 * k, o), _pt(l * 0.2, v0 + 0.08, o), ORO, M.PLASTICO, Vector3(l * 0.3, 0, 1))
				e.cuad(_pt(l * 0.2, -v0 + 0.02, o), _pt(l * (0.52 + 0.14 * k), -v0 - 0.16 - 0.06 * k, o), _pt(l * (0.58 + 0.14 * k), -v0 - 0.30 - 0.05 * k, o), _pt(l * 0.2, -v0 - 0.08, o), ORO, M.PLASTICO, Vector3(l * 0.3, 0, 1))
			# rayo en zigzag
			e.cuad(_pt(l * 0.26, 0.05, o), _pt(l * 0.60, 0.10, o), _pt(l * 0.56, 0.02, o), _pt(l * 0.26, -0.03, o), ORO, M.PLASTICO, Vector3(l * 0.3, 0, 1))
			e.trian(_pt(l * 0.50, 0.04, o), _pt(l * 0.92, 0.0, o), _pt(l * 0.54, -0.10, o), ORO, M.PLASTICO, Vector3(l * 0.4, 0, 1))
			e.cuad(_pt(-0.045 + l * 0.0, l * 0.28, o), _pt(0.045, l * 0.28, o), _pt(0.03, l * 0.86, o), _pt(-0.03, l * 0.86, o), ORO, M.PLASTICO, Vector3(0, 0, 1))
	M.b(e, Vector3(0, 0, 0.012), Vector3(0.27, 0.25, 0.02), ORO, 0, 0, 0, false, M.METAL)
	M.bola(e, Vector3(0, 0, 0.02), Vector3(0.095, 0.095, 0.085), Color(0.78, 0.8, 0.84), 9, M.METAL)
	s.suma(e, t)


static func _sitio(i: int) -> Vector3:
	return Vector3((i % COLS - (COLS - 1) * 0.5) * DX, 0, Z0 - (i / COLS) * DZ)


static func cuerpo(s: RefCounted, info: Dictionary) -> void:
	var fino: bool = not s.simple
	# frente: cuatro escudos de cara, montados uno sobre otro
	for k in COLS:
		var x := (k - 1.5) * 0.66
		escudo(s, Transform3D(Basis(Vector3.UP, -x * 0.10) * Basis(Vector3.RIGHT, -0.05), Vector3(x, 1.0, Z0 + 0.74 - 0.05 * (k % 2) - absf(x) * 0.08)), fino)
	# costados
	for l in [-1.0, 1.0]:
		for f in FILAS:
			var z := Z0 - f * DZ - 0.05
			escudo(s, Transform3D(Basis(Vector3.UP, l * (PI * 0.5 - 0.12)) * Basis(Vector3.RIGHT, -0.04 - 0.02 * (f % 2)), Vector3(l * (1.33 + 0.045 * (f % 2)), 1.0 + 0.015 * (f % 3), z)), fino)
	# tejado: cada fila pisa a la de detrás, como tejas, y las de los lados caen un poco
	for f in FILAS:
		for k in COLS:
			var x := (k - 1.5) * 0.655
			var z := Z0 - f * DZ + 0.12
			var y := TECHO - 0.06 * absf(k - 1.5) + 0.02 * ((k + f) % 2)
			escudo(s, Transform3D(Basis(Vector3(0, 0, 1), -(k - 1.5) * 0.10) * Basis(Vector3.RIGHT, -PI * 0.5 + 0.13), Vector3(x, y, z)), fino)
	# lanzas que asoman por delante entre los escudos
	for k in 3:
		var x := (k - 1) * 0.66
		M.t(s, Vector3(x, 1.68, 1.2), Vector3(x, 1.66, 2.85), 0.018, 0.018, MADERA, 5, M.MADERA)
		M.t(s, Vector3(x, 1.66, 2.85), Vector3(x, 1.657, 3.1), 0.032, 0.002, Color(0.8, 0.82, 0.86), 6, M.METAL)
	info["radio"] = 0.5
	info["techo"] = 2.1
	info["alto_real"] = 4.9
	info["capo"] = 2.0
	info["bidones"] = Vector3(0, 2.2, 0.75)
	info["cam_alta"] = 0.7
	info["ruedas"] = [Vector3(1.0, 0.5, 1.4), Vector3(-1.0, 0.5, 1.4), Vector3(1.0, 0.5, -1.4), Vector3(-1.0, 0.5, -1.4)]
	info["ruedas_visibles"] = false
	info["orugas_propias"] = true
	info["escapes"] = [Vector3(0.7, 0.25, -1.9), Vector3(-0.7, 0.25, -1.9)]
	info["ancho_rueda"] = 0.3
	info["largo"] = 4.6
	info["ancho"] = 2.9


static func partes(pon: Callable, r: Array) -> void:
	r.append({"id": "alferez", "m": Fig.malla("leg_torso"), "mat": Fig.material(), "t": Transform3D(Basis(), ALFEREZ)})
	pon.call("estandarte", Transform3D(Basis(), ALFEREZ), _estandarte)
	pon.call("tela", Transform3D(Basis(), ALFEREZ + Vector3(0.1, 2.46, 0.36)), _tela)
	pon.call("capa", Transform3D(Basis(), ALFEREZ + Vector3(0, 1.46, -0.15)), _capa)
	pon.call("cresta", Transform3D(Basis(), ALFEREZ), _cresta)


## Asta con el águila y la corona
static func _estandarte(s: RefCounted) -> void:
	var x := 0.1
	var z := 0.36
	M.t(s, Vector3(x, 0.05, z), Vector3(x, 2.62, z), 0.02, 0.018, MADERA, 7, M.MADERA)
	M.t(s, Vector3(x - 0.42, 2.46, z), Vector3(x + 0.42, 2.46, z), 0.016, 0.016, ORO, 7, M.CROMO_C)
	for l in [-1.0, 1.0]:
		M.bola(s, Vector3(x + l * 0.43, 2.46, z), Vector3(0.03, 0.03, 0.03), ORO, 7, M.CROMO_C)
	for q in [1.55, 1.42]:
		M.t(s, Vector3(x, q, z - 0.02), Vector3(x, q, z + 0.03), 0.075, 0.075, ORO, 14, M.CROMO_C, M.CROMO_C)
	M.b(s, Vector3(x, 2.64, z), Vector3(0.16, 0.05, 0.1), ORO, 0, 0, 0, false, M.CROMO_C)
	# águila con las alas abiertas
	M.bola(s, Vector3(x, 2.76, z), Vector3(0.055, 0.10, 0.055), ORO, 9, M.CROMO_C)
	M.bola(s, Vector3(x, 2.88, z + 0.02), Vector3(0.035, 0.038, 0.042), ORO, 8, M.CROMO_C)
	M.t(s, Vector3(x, 2.875, z + 0.05), Vector3(x, 2.86, z + 0.095), 0.014, 0.003, ORO, 5, M.CROMO_C)
	for l in [-1.0, 1.0]:
		for k in 4:
			var a := Vector3(x + l * (0.04 + 0.055 * k), 2.80 + 0.03 * k, z - 0.01)
			var b := a + Vector3(l * 0.07, 0.05 - 0.012 * k, 0)
			s.cuad(a, b, b + Vector3(l * 0.02, -0.16 - 0.015 * k, -0.01), a + Vector3(l * 0.005, -0.14, -0.01), ORO, M.CROMO_C, Vector3(0, 0, 1))
			s.cuad(a, b, b + Vector3(l * 0.02, -0.16 - 0.015 * k, -0.01), a + Vector3(l * 0.005, -0.14, -0.01), ORO, M.CROMO_C, Vector3(0, 0, -1))


## Pendón con su SPQR; el origen es el palo de arriba
static func _tela(s: RefCounted) -> void:
	for f in [1.0, -1.0]:
		var z = 0.012 * f
		s.cuad(Vector3(-0.38, 0, z), Vector3(0.38, 0, z), Vector3(0.38, -0.66, z), Vector3(-0.38, -0.66, z), M.PINTA, M.LONA, Vector3(0, 0, f))
		for q in [[-0.03, 0.05], [-0.59, 0.05]]:
			s.cuad(Vector3(-0.38, q[0], z * 1.4), Vector3(0.38, q[0], z * 1.4), Vector3(0.38, float(q[0]) - float(q[1]), z * 1.4), Vector3(-0.38, float(q[0]) - float(q[1]), z * 1.4), ORO, M.LISA, Vector3(0, 0, f))
		Piezas.letrero(s, "SPQR", Vector3(0, -0.33, z * 1.6), Vector3(f, 0, 0), 0.27, Vector3(0, 0, f), ORO)
		for k in 7:
			var x := -0.33 + k * 0.11
			s.trian(Vector3(x - 0.045, -0.66, z), Vector3(x + 0.045, -0.66, z), Vector3(x, -0.76, z), ORO, M.LISA, Vector3(0, 0, f))


static func _capa(s: RefCounted) -> void:
	for k in 5:
		var u0 := -1.0 + k * 0.4
		var u1 := u0 + 0.4
		for j in 3:
			var v0 := j / 3.0
			var v1 := (j + 1) / 3.0
			var q := func(u: float, v: float) -> Vector3:
				return Vector3(u * (0.2 + 0.16 * v), -v * 0.98, -0.03 - 0.07 * v + 0.03 * sin(u * 7.0) * v)
			for f in [1.0, -1.0]:
				s.cuad(q.call(u0, v0), q.call(u1, v0), q.call(u1, v1), q.call(u0, v1), Color(0.7, 0.07, 0.07), M.LONA, Vector3(0, 0.1, f))


## Cresta de centurión, de oreja a oreja
static func _cresta(s: RefCounted) -> void:
	for k in 13:
		var a := PI * (0.06 + 0.88 * k / 12.0)
		var b := PI * (0.06 + 0.88 * (k + 1) / 12.0)
		var c := Vector3(0, 1.76, -0.005)
		var d := Vector3(cos((a + b) * 0.5), sin((a + b) * 0.5), 0)
		M.co(s, c + d * 0.19, d * 0.065, Vector3(-d.y, d.x, 0) * 0.022, Vector3(0, 0, 0.03), Color(0.8, 0.08, 0.07) * (0.85 + 0.25 * (k % 2)), M.LISA)


# ------------------------------------------------------------------ vida

var p := {}
var cuerpo_n: Node3D
var torsos: MultiMesh
var muslos: MultiMesh
var piernas: MultiMesh
var _vistos: Array = []        # los que se ven enteros: primera y última fila
var _t := 0.0
var _fase := 0.0
var _az := 0.0
var _vf := 0.0
var _lado := 0.0


func empezar(nodo: Node3D, piezas: Dictionary) -> void:
	p = piezas
	cuerpo_n = nodo.get_child(0)
	var caja := AABB(Vector3(-1.7, -0.5, -2.2), Vector3(3.4, 5.6, 5.4))
	for i in COLS * FILAS:
		if i / COLS in [0, FILAS - 1]:
			_vistos.append(i)
	torsos = Fig.tropa(nodo, Fig.malla("leg_torso"), _vistos.size(), caja)
	muslos = Fig.tropa(nodo, Fig.malla("leg_muslo"), (COLS * FILAS + 1) * 2, caja)
	piernas = Fig.tropa(nodo, Fig.malla("leg_pierna"), (COLS * FILAS + 1) * 2, caja)
	for k in torsos.instance_count:
		var j := 0.88 + 0.06 * ((k * 5) % 4)
		torsos.set_instance_color(k, Color(j, j, j))


static func zancada(v: float) -> float:
	return clampf(v / lerpf(1.35, 3.6, smoothstep(2.0, 18.0, v)), 0.0, VELOCES)


func paso(v: float, _gas: float, c: CocheSim, dt: float) -> void:
	_t += dt
	var va := absf(v)
	_vf = lerpf(_vf, v, minf(1.0, dt * 3.0))
	_az = lerpf(_az, clampf((v - _vf) * 0.04, -0.14, 0.14), minf(1.0, dt * 6.0))
	_lado = lerpf(_lado, clampf((c.lat_acel if c != null else 0.0) * 0.015, -0.14, 0.14), minf(1.0, dt * 5.0))
	_fase = fposmod(_fase + zancada(va) * dt * (1.0 if v >= 0.0 else -1.0), 1.0)
	var mueve := smoothstep(0.05, 1.0, va)
	var A := lerpf(0.42, 0.82, smoothstep(3.0, 14.0, va)) * mueve
	var bote := 0.05 * mueve * absf(sin(_fase * TAU))
	var techo := Transform3D(Basis(Vector3(0, 0, 1), -_lado * 0.6) * Basis(Vector3.RIGHT, _az * 0.5), Vector3(0, bote, 0))
	if cuerpo_n != null:
		cuerpo_n.transform = techo
	for i in COLS * FILAS:
		var o := _sitio(i)
		# todos a la vez, con un pelín de desfase para que no parezcan una máquina
		var f := (_fase + 0.035 * sin(i * 2.7)) * TAU
		_piernas(i, Transform3D(Basis(), o), f, A)
	for k in _vistos.size():
		var o := _sitio(_vistos[k])
		var f := (_fase + 0.035 * sin(int(_vistos[k]) * 2.7)) * TAU
		var g := Basis(Vector3.UP, 0.10 * mueve * sin(f)) * Basis(Vector3.RIGHT, 0.10 * smoothstep(3.0, 15.0, va))
		torsos.set_instance_transform(k, Transform3D(g, o + Vector3(0, bote * 0.8 + 0.012 * sin(_t * 2.0 + k), 0)))
	# el de arriba aguanta el equilibrio con las piernas abiertas
	var eq := 0.05 * sin(_t * 1.7) + _lado * 1.3
	var a := techo * Transform3D(Basis(Vector3(0, 0, 1), -eq) * Basis(Vector3.RIGHT, _az + 0.03 * sin(_t * 2.3)), ALFEREZ)
	for n in ["alferez", "estandarte", "cresta"]:
		(p[n] as Node3D).transform = a
	for l in 2:
		var s := 1.0 if l == 0 else -1.0
		var ca := a * Transform3D(Basis(Vector3(0, 0, 1), s * 0.34) * Basis(Vector3.RIGHT, -0.22), Vector3(s * 0.10, CADERA, 0))
		muslos.set_instance_transform(COLS * FILAS * 2 + l, ca)
		piernas.set_instance_transform(COLS * FILAS * 2 + l, ca * Transform3D(Basis(Vector3.RIGHT, 0.42), Vector3(0, -0.41, 0)))
	var aire := smoothstep(2.0, 22.0, va)
	(p["tela"] as Node3D).transform = a * Transform3D(Basis(Vector3.RIGHT, 0.75 * aire + (0.05 + 0.07 * aire) * sin(_t * (3.0 + 11.0 * aire))) * Basis(Vector3(0, 0, 1), 0.04 * sin(_t * 5.3)), Vector3(0.1, 2.46, 0.38))
	(p["capa"] as Node3D).transform = a * Transform3D(Basis(Vector3.RIGHT, 0.12 + 1.05 * aire + (0.03 + 0.09 * aire) * sin(_t * (2.6 + 10.0 * aire) + 1.0)), Vector3(0, 1.46, -0.15))


func _piernas(i: int, t: Transform3D, f: float, A: float) -> void:
	var y := INF
	var g := []
	for l in 2:
		var th := f + PI * l
		var a1 := -A * sin(th) - 0.1 * A
		var ro := A * 1.35 * pow(maxf(0.0, cos(th)), 1.2)
		g.append([a1, ro])
		y = minf(y, CADERA - 0.41 * cos(a1) - 0.45 * cos(a1 + ro))
	for l in 2:
		var s := 1.0 if l == 0 else -1.0
		var ca := t * Transform3D(Basis(Vector3.RIGHT, g[l][0]), Vector3(s * 0.10, CADERA - y, 0))
		muslos.set_instance_transform(i * 2 + l, ca)
		piernas.set_instance_transform(i * 2 + l, ca * Transform3D(Basis(Vector3.RIGHT, g[l][1]), Vector3(0, -0.41, 0)))
