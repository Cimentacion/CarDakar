extends RefCounted
## El ring de sumo: un camión plano con su dohyo de barro, su tejado con flecos y dos luchadores gordísimos que no paran de pelear.
## Cuando se separan dan el pisotón: la onda aparta a los coches de alrededor (lo reparte Gentes.gd).

const M := preload("res://scripts/Malla.gd")
const C := preload("res://scripts/Chapa.gd")
const Fig := preload("res://scripts/Figuras.gd")
const NEGRO := Color(0.07, 0.07, 0.08)
const HIE := Color(0.22, 0.22, 0.24)
const CROMO := Color(0.88, 0.89, 0.91)
const LUNA := Color(0.07, 0.10, 0.13)
const BARRO := Color(0.86, 0.68, 0.46)
const PAJA := Color(0.93, 0.78, 0.45)
const ORO := Color(0.98, 0.78, 0.32)
const MADERA := Color(0.62, 0.42, 0.25)
const MORADO := Color(0.36, 0.12, 0.46)
const CAB := [[1.86, 1.36, 0.03, 0.02], [1.88, 1.36, 1.10, 0.86], [1.98, 1.36, 1.19, 0.93], [2.45, 1.36, 1.20, 0.94], [2.72, 1.30, 1.18, 0.86], [2.94, 1.15, 1.13, 0.66], [3.08, 1.04, 1.04, 0.52], [3.13, 1.02, 0.90, 0.44], [3.15, 1.02, 0.03, 0.02]]
const CENTRO := Vector3(0, 1.60, -0.72)
const LADO := 1.56            # medio lado de la plataforma
const RING := 1.34
const TEJADO := 4.35
const CICLO := 9.0
const PISOTON := 7.6          # en qué momento del ciclo cae el pie


static func cuerpo(s: RefCounted, info: Dictionary) -> void:
	var e := 4.4
	M.b(s, Vector3(0, 0.66, -0.1), Vector3(1.5, 0.26, 5.7), HIE)
	C.casco(s, CAB, e, 18, 28, M.PINTA, M.PANEL)
	for l in [-1.0, 1.0]:
		var q := func(a: float) -> float: return a if l > 0.0 else PI - a
		C.trozo(s, CAB, e, 2.04, 2.76, q.call(0.14), q.call(0.68), LUNA, M.VIDRIO, 0.012, 5, 5)
		C.trozo(s, CAB, e, 1.92, 3.04, q.call(-0.16), q.call(0.02), Color(0.97, 0.95, 0.90), M.ESMALTE, 0.010, 8, 3)
		for z in [2.00, 2.80]:
			C.junta(s, CAB, e, z, z, q.call(0.70), q.call(-0.80), 0.007, NEGRO, 7, M.PLASTICO, 0.012)
		M.b(s, C.sup(CAB, 2.12, q.call(-0.26), e, 0.02), Vector3(0.03, 0.035, 0.15), CROMO, 0, 0, 0, false, M.CROMO_C)
		M.t(s, Vector3(l * 0.76, 0.46, 2.36), Vector3(l * 1.215, 0.46, 2.36), 0.54, 0.54, NEGRO, 20, M.PLASTICO, M.PLASTICO)
		M.t(s, Vector3(l * 0.80, 0.98, 2.98), Vector3(l * 0.80, 0.98, 3.17), 0.145, 0.14, CROMO, 16, M.CROMO_C, M.CROMO_C)
		M.t(s, Vector3(l * 0.80, 0.98, 3.165), Vector3(l * 0.80, 0.98, 3.195), 0.12, 0.10, M.C_FARO, 16, M.FARO_R, M.FARO_R)
		M.b(s, Vector3(l * 0.80, 0.76, 3.13), Vector3(0.22, 0.06, 0.05), Color(1.0, 0.55, 0.1, 0.75))
		M.t(s, Vector3(l * 1.12, 1.62, 2.72), Vector3(l * 1.36, 1.68, 2.80), 0.014, 0.014, CROMO, 5, M.CROMO_C)
		M.redonda(s, Vector3(l * 1.38, 1.58, 2.80), Vector3(0.14, 0.30, 0.05), 0.03, NEGRO)
	C.trozo(s, CAB, e, 2.62, 2.98, PI * 0.18, PI * 0.82, LUNA, M.VIDRIO, 0.014, 6, 14)
	for z in [2.60, 3.0]:
		C.junta(s, CAB, e, z, z, PI * 0.17, PI * 0.83, 0.015, CROMO, 12, M.CROMO_C, 0.016)
	# calandra con el abanico de guerra, y parachoques
	M.b(s, Vector3(0, 0.96, 3.13), Vector3(1.10, 0.22, 0.05), NEGRO, 0, 0, 0, false, M.LAMAS)
	M.t(s, Vector3(0, 0.98, 3.15), Vector3(0, 0.98, 3.19), 0.17, 0.17, ORO, 18, M.ESMALTE, M.ESMALTE)
	M.t(s, Vector3(0, 0.98, 3.19), Vector3(0, 0.98, 3.195), 0.10, 0.10, Color(0.82, 0.10, 0.10), 16, M.ESMALTE, M.ESMALTE)
	M.redonda(s, Vector3(0, 0.55, 3.14), Vector3(2.36, 0.18, 0.16), 0.06, CROMO, [M.CROMO_C, M.CROMO_C, M.CROMO_C, M.CROMO_C])
	s.cuad(Vector3(-0.24, 0.49, 3.225), Vector3(0.24, 0.49, 3.225), Vector3(0.24, 0.61, 3.225), Vector3(-0.24, 0.61, 3.225), Color.WHITE, M.matricula(0), Vector3(0, 0, 1))
	# tambor taiko sobre la cabina, tumbado en su cuna
	M.t(s, Vector3(-0.52, 2.72, 2.30), Vector3(0, 2.72, 2.30), 0.30, 0.37, Color(0.62, 0.20, 0.12), 18, M.MADERA)
	M.t(s, Vector3(0, 2.72, 2.30), Vector3(0.52, 2.72, 2.30), 0.37, 0.30, Color(0.62, 0.20, 0.12), 18, M.MADERA)
	for l in [-1.0, 1.0]:
		M.t(s, Vector3(l * 0.52, 2.72, 2.30), Vector3(l * 0.55, 2.72, 2.30), 0.32, 0.31, Color(0.95, 0.90, 0.80), 18, M.CUERO, M.CUERO)
		for k in 14:
			var a := TAU * k / 14.0
			M.bola(s, Vector3(l * 0.50, 2.72 + sin(a) * 0.315, 2.30 + cos(a) * 0.315), Vector3(0.022, 0.022, 0.022), NEGRO, 5, M.METAL)
		M.b(s, Vector3(l * 0.30, 2.38, 2.30), Vector3(0.09, 0.22, 0.62), MADERA, 0, 0, 0, false, M.MADERA)
	# plataforma con faldones de color y el talud de barro
	M.b(s, Vector3(CENTRO.x, 0.92, CENTRO.z), Vector3(LADO * 2.0 + 0.16, 0.16, LADO * 2.0 + 0.90), HIE, 0, 0, 0, false, M.DIAMANTE)
	for l in [-1.0, 1.0]:
		M.b(s, Vector3(l * (LADO + 0.09), 0.86, CENTRO.z), Vector3(0.05, 0.30, LADO * 2.0 + 0.92), M.PINTA, 0, 0, 0, false, M.ESMALTE)
	M.b(s, Vector3(0, 0.86, CENTRO.z - LADO - 0.45), Vector3(LADO * 2.0 + 0.2, 0.30, 0.05), M.PINTA, 0, 0, 0, false, M.ESMALTE)
	var y0 := 1.0
	var a0 := LADO + 0.03
	var a1 := LADO - 0.13
	for k in 4:
		var g := PI * 0.5 * k
		var r := Basis(Vector3.UP, g)
		var o := Vector3(0, 0, CENTRO.z)
		s.cuad(o + r * Vector3(-a0, y0, a0), o + r * Vector3(a0, y0, a0), o + r * Vector3(a1, CENTRO.y, a1), o + r * Vector3(-a1, CENTRO.y, a1), BARRO, M.LONA, r * Vector3(0, 0.4, 1))
		# escalón de balas de paja en el centro de cada lado
		M.t(s, o + r * Vector3(-0.30, 1.24, a0 - 0.05), o + r * Vector3(0.30, 1.24, a0 - 0.05), 0.055, 0.055, PAJA, 7, M.LONA, M.LONA)
	s.cuad(Vector3(-a1, CENTRO.y, CENTRO.z - a1), Vector3(a1, CENTRO.y, CENTRO.z - a1), Vector3(a1, CENTRO.y, CENTRO.z + a1), Vector3(-a1, CENTRO.y, CENTRO.z + a1), BARRO * 1.06, M.LONA, Vector3.UP)
	# círculo de balas de paja (cuatro, un poco hacia fuera) y las dos rayas
	for k in 20:
		var a := TAU * (k + 0.06) / 20.0
		var b := TAU * (k + 0.94) / 20.0
		var rr := RING + (0.07 if k % 5 == 0 else 0.0)
		M.t(s, CENTRO + Vector3(cos(a) * rr, 0.02, sin(a) * rr), CENTRO + Vector3(cos(b) * rr, 0.02, sin(b) * rr), 0.052, 0.052, PAJA, 7, M.LONA, M.LONA)
	for l in [-1.0, 1.0]:
		M.b(s, CENTRO + Vector3(0, 0.004, l * 0.34), Vector3(0.46, 0.012, 0.05), Color(0.97, 0.97, 0.95), 0, 0, 0, false, M.LISA)
	# cuatro postes con su tela: verde, rojo, blanco y negro
	var tel := [Color(0.12, 0.45, 0.25), Color(0.78, 0.10, 0.12), Color(0.95, 0.95, 0.93), Color(0.12, 0.12, 0.13)]
	for k in 4:
		var x: float = [1.0, -1.0, -1.0, 1.0][k] * (LADO - 0.02)
		var z: float = CENTRO.z + [1.0, 1.0, -1.0, -1.0][k] * (LADO - 0.02)
		M.t(s, Vector3(x, 1.0, z), Vector3(x, TEJADO, z), 0.055, 0.050, MADERA, 9, M.MADERA)
		M.t(s, Vector3(x, 1.7, z), Vector3(x, 3.6, z), 0.066, 0.062, tel[k], 9, M.LONA)
	_tejado(s, tel)
	# banderolas altas a los lados de la trasera
	for l in [-1.0, 1.0]:
		var p := Vector3(l * (LADO + 0.02), 1.0, CENTRO.z - LADO - 0.36)
		M.t(s, p, p + Vector3(0, 4.1, 0), 0.022, 0.018, MADERA, 6, M.MADERA)
		M.t(s, p + Vector3(0, 4.05, 0), p + Vector3(-l * 0.52, 4.05, 0), 0.014, 0.014, MADERA, 5, M.MADERA)
		for q in 5:
			var ya := 4.0 - q * 0.52
			for f in [1.0, -1.0]:
				s.cuad(p + Vector3(-l * 0.04, ya, f * 0.006), p + Vector3(-l * 0.52, ya, f * 0.006), p + Vector3(-l * 0.52, ya - 0.52, f * 0.006), p + Vector3(-l * 0.04, ya - 0.52, f * 0.006), M.PINTA if q % 2 == 0 else Color(0.97, 0.95, 0.90), M.LONA, Vector3(0, 0, f))
		M.b(s, Vector3(l * 1.25, 0.86, CENTRO.z - LADO - 0.49), Vector3(0.34, 0.13, 0.05), M.C_ROJO, 0, 0, 0, false, M.PILOTO_H)
	if s.simple:
		for l in [-1.0, 1.0]:
			M.bola(s, CENTRO + Vector3(0, 0.95, l * 0.5), Vector3(0.46, 0.44, 0.44), Color(0.93, 0.75, 0.62), 8, M.CUERO)
			M.bola(s, CENTRO + Vector3(0, 1.55, l * 0.36), Vector3(0.14, 0.18, 0.14), Color(0.15, 0.12, 0.12), 6, M.CUERO)
	info["radio"] = 0.46
	info["techo"] = TEJADO + 0.9
	info["capo"] = 2.4
	info["alto_real"] = 5.6
	info["bidones"] = Vector3(0, 1.1, CENTRO.z - LADO - 0.30)
	info["ruedas"] = [Vector3(1.04, 0.46, 2.36), Vector3(-1.04, 0.46, 2.36), Vector3(1.04, 0.46, -0.95), Vector3(-1.04, 0.46, -0.95), Vector3(1.04, 0.46, -2.05), Vector3(-1.04, 0.46, -2.05)]
	info["escapes"] = [Vector3(-1.1, 0.42, -2.85)]
	info["ancho_rueda"] = 0.32
	info["largo"] = 6.4
	info["ancho"] = 3.3
	info["cam_alta"] = 0.9


## Tejado a dos aguas con la cortina morada y una borla en cada esquina
static func _tejado(s: RefCounted, tel: Array) -> void:
	var a := LADO + 0.42
	var y := TEJADO
	var cz := CENTRO.z
	# faldones curvos: la pendiente se levanta hacia el alero
	var perf := [[0.0, 1.02], [0.35, 0.66], [0.70, 0.36], [1.0, 0.18], [1.12, 0.16]]
	for l in [-1.0, 1.0]:
		var pp := PackedVector3Array()
		var tt := PackedVector2Array()
		for j in perf.size():
			for i in 2:
				pp.push_back(Vector3(l * float(perf[j][0]) * a, y + float(perf[j][1]), cz + (a if i == 0 else -a)))
				tt.push_back(M.uv(M.ACANALADO, i, j * 0.25))
		s.piel(pp, tt, 2, perf.size(), M.PINTA, Vector3(l * 0.5, 1, 0))
		var qq := PackedVector3Array()
		for p in pp:
			qq.push_back(p - Vector3(0, 0.07, 0))
		s.piel(qq, tt, 2, perf.size(), MADERA, Vector3(-l * 0.5, -1, 0))
		M.t(s, Vector3(l * 1.12 * a, y + 0.13, cz + a), Vector3(l * 1.12 * a, y + 0.13, cz - a), 0.05, 0.05, ORO, 6, M.METAL)
		for f in [-1.0, 1.0]:
			for j in perf.size() - 1:
				M.t(s, Vector3(l * float(perf[j][0]) * a, y + float(perf[j][1]) - 0.02, cz + f * a), Vector3(l * float(perf[j + 1][0]) * a, y + float(perf[j + 1][1]) - 0.02, cz + f * a), 0.055, 0.055, ORO, 6, M.METAL)
			# hastial de madera
			s.trian(Vector3(0, y + 0.95, cz + f * (a - 0.10)), Vector3(-a * 0.95, y + 0.10, cz + f * (a - 0.10)), Vector3(a * 0.95, y + 0.10, cz + f * (a - 0.10)), Color(0.93, 0.88, 0.78), M.MADERA, Vector3(0, 0, f))
			# puntas cruzadas del caballete
			M.co(s, Vector3(0, y + 1.16, cz + f * (a - 0.02)), Vector3(l * 0.20, 0.27, 0), Vector3(-l * 0.032, 0.024, 0), Vector3(0, 0, 0.03), ORO, M.METAL)
	M.t(s, Vector3(0, y + 1.04, cz + a + 0.08), Vector3(0, y + 1.04, cz - a - 0.08), 0.075, 0.075, MADERA, 8, M.MADERA, M.MADERA)
	for k in 5:
		M.t(s, Vector3(-0.17, y + 1.14, cz + a * (0.8 - 0.4 * k)), Vector3(0.17, y + 1.14, cz + a * (0.8 - 0.4 * k)), 0.055, 0.055, ORO, 8, M.METAL, M.METAL)
	# viga y cortina morada recogida en ondas, con sus rosetones blancos
	var b := LADO + 0.05
	for k in 4:
		var r := Basis(Vector3.UP, PI * 0.5 * k)
		var o := Vector3(0, 0, cz)
		M.co(s, o + r * Vector3(0, y + 0.03, b), r * Vector3(b + 0.05, 0, 0), Vector3(0, 0.07, 0), r * Vector3(0, 0, 0.05), MADERA, M.MADERA)
		var n := 24
		for f in [1.0, -1.0]:
			var pp := PackedVector3Array()
			var tt := PackedVector2Array()
			for j in 2:
				for i in n + 1:
					var u := float(i) / n
					var cae := 0.20 + 0.18 * absf(cos(u * PI * 3.0))
					pp.push_back(o + r * Vector3((u * 2.0 - 1.0) * b, y - 0.03 - (0.0 if j == 0 else cae), b + 0.03 + f * 0.008 + 0.015 * sin(u * 60.0)))
					tt.push_back(M.uv(M.LONA, fposmod(u * 3.0, 1.0) * 0.98, j))
			s.piel(pp, tt, n + 1, 2, MORADO, r * Vector3(0, 0, f))
		for x in [-0.66, 0.0, 0.66]:
			for w in [[0.085, Color(0.96, 0.95, 0.92), 0.046], [0.052, MORADO, 0.050], [0.026, Color(0.96, 0.95, 0.92), 0.054]]:
				M.t(s, o + r * Vector3(x * b * 1.0, y - 0.14, b + 0.03), o + r * Vector3(x * b, y - 0.14, b + float(w[2]) + 0.012), w[0], w[0], w[1], 12, M.LISA, M.LISA)
		# borla de la esquina
		var c := o + r * Vector3(b + 0.02, y - 0.06, b + 0.02)
		M.t(s, c, c - Vector3(0, 0.14, 0), 0.022, 0.022, ORO, 6, M.METAL)
		M.t(s, c - Vector3(0, 0.12, 0), c - Vector3(0, 0.24, 0), 0.055, 0.075, tel[k], 10, M.LONA)
		M.t(s, c - Vector3(0, 0.24, 0), c - Vector3(0, 0.74, 0), 0.065, 0.10, tel[k], 10, M.CORTINA, M.CORTINA)


# ------------------------------------------------------------------ la pelea

const PIEZAS := {"torso": 2, "faja": 2, "cabeza": 2, "pelo": 2, "brazo": 4, "ante": 4, "muslo": 4, "pierna": 4}
const H := 0.93


static func empezar(d: RefCounted) -> void:
	var caja := AABB(Vector3(-2.4, 1.0, CENTRO.z - 2.4), Vector3(4.8, 3.4, 4.8))
	d.tropas = {}
	for k: String in PIEZAS:
		d.tropas[k] = Fig.tropa(d.nodo, Fig.malla("sumo_" + k), PIEZAS[k], caja)
		if k == "cabeza":
			(d.nodo.get_child(d.nodo.get_child_count() - 1) as MultiMeshInstance3D).material_override = Fig.fino("sumo")
	var c1: Color = ((d.cuerpo as MeshInstance3D).material_override as ShaderMaterial).get_shader_parameter("c1")
	(d.tropas["faja"] as MultiMesh).set_instance_color(0, c1.lerp(Color.WHITE, 0.05))
	(d.tropas["faja"] as MultiMesh).set_instance_color(1, Color(0.13, 0.15, 0.24))
	for k in ["torso", "cabeza", "brazo", "ante", "muslo", "pierna"]:
		var m: MultiMesh = d.tropas[k]
		for i in m.instance_count:
			if i % 2 == 1:
				m.set_instance_color(i, Color(0.93, 0.89, 0.86))


## Un luchador: base = dónde está y hacia dónde mira (suelo). g = {alto, incl, manos: [i, d], pies: [i, d], tiembla, cab}
static func _pon(d: RefCounted, k: int, base: Transform3D, g: Dictionary) -> void:
	var T: Dictionary = d.tropas
	var ti: float = g.get("tiembla", 0.0)
	var cad := base * Transform3D(Basis(Vector3.RIGHT, float(g["incl"])) * Basis(Vector3(0, 0, 1), float(g.get("lado", 0.0))), Vector3(float(g.get("dx", 0.0)), float(g["alto"]), 0))
	# la carne va con retraso: se ensancha al caer y se estira al subir
	var carne := cad * Transform3D(Basis.from_scale(Vector3(1.0 + ti, 1.0 - ti * 0.9, 1.0 + ti * 1.2)), Vector3.ZERO)
	(T["torso"] as MultiMesh).set_instance_transform(k, carne)
	(T["faja"] as MultiMesh).set_instance_transform(k, cad * Transform3D(Basis.from_scale(Vector3(1.0 + ti * 0.5, 1.0, 1.0 + ti * 0.5)), Vector3.ZERO))
	var ca := cad * Transform3D(Basis(Vector3.RIGHT, -float(g["incl"]) * 0.62 + float(g.get("cab", 0.0))) * Basis(Vector3.UP, float(g.get("mira", 0.0))), Vector3(0, 0.645, 0.02))
	(T["cabeza"] as MultiMesh).set_instance_transform(k, ca)
	(T["pelo"] as MultiMesh).set_instance_transform(k, ca)
	for l in 2:
		var sg := 1.0 if l == 0 else -1.0
		var hom := cad * Vector3(sg * 0.40, 0.50, -0.02)
		var br: Array = Fig.brazo(hom, base * (g["manos"][l] as Vector3), 0.29, 0.30, base.basis * Vector3(sg * 0.9, -0.35, -0.25))
		(T["brazo"] as MultiMesh).set_instance_transform(l * 2 + k, br[0])
		(T["ante"] as MultiMesh).set_instance_transform(l * 2 + k, br[1])
		var ing := cad * Vector3(sg * 0.20, -0.06, 0.0)
		var pi: Array = Fig.brazo(ing, base * (g["pies"][l] as Vector3), 0.40, 0.41, base.basis * Vector3(sg * 0.75, 0.1, 0.70))
		(T["muslo"] as MultiMesh).set_instance_transform(l * 2 + k, pi[0])
		# la espinilla cae recta y el pie, plano
		var ro: Vector3 = (pi[1] as Transform3D).origin
		(T["pierna"] as MultiMesh).set_instance_transform(l * 2 + k, Transform3D((pi[1] as Transform3D).basis.slerp(base.basis * Basis(Vector3.UP, sg * 0.45), 0.35).orthonormalized(), ro))


static func _mez(a: Dictionary, b: Dictionary, u: float) -> Dictionary:
	u = clampf(u, 0.0, 1.0)
	u = u * u * (3.0 - 2.0 * u)
	var r := {}
	for k in ["alto", "incl", "lado", "dx", "tiembla", "cab", "mira", "sep"]:
		r[k] = lerpf(float(a.get(k, 0.0)), float(b.get(k, 0.0)), u)
	for k in ["manos", "pies"]:
		r[k] = [(a[k][0] as Vector3).lerp(b[k][0], u), (a[k][1] as Vector3).lerp(b[k][1], u)]
	return r


static func mueve(d: RefCounted, v: float, c: CocheSim, dt: float) -> void:
	var t: float = d._t
	var T := fposmod(c.sumo_t if c != null else t, CICLO)
	var lat := clampf((c.lat_acel if c != null else 0.0) * 0.012, -0.12, 0.12)
	d._incl = lerpf(d._incl, lat, minf(1.0, dt * 5.0))
	var y := float(d.info.get("sube", 0.0))
	d._giro += dt * (0.55 if T > 2.0 and T < 6.0 else 0.0)
	# posturas
	var agacha := {"alto": 0.60, "incl": 0.95, "sep": 0.74, "cab": -0.30, "manos": [Vector3(0.22, 0.10, 0.62), Vector3(-0.22, 0.10, 0.62)], "pies": [Vector3(0.40, 0.045, -0.12), Vector3(-0.40, 0.045, -0.20)]}
	var fu := sin(t * 2.3) * 0.5 + 0.5
	var p1 := maxf(0.0, sin(t * 6.4))
	var p2 := maxf(0.0, -sin(t * 6.4))
	var agarra := {"alto": 0.74 + 0.03 * sin(t * 5.0), "incl": 0.62 + 0.10 * fu, "sep": 0.60, "cab": 0.12, "mira": 0.55, "tiembla": 0.035 * sin(t * 13.0),
		"manos": [Vector3(0.40, 0.92 + 0.06 * sin(t * 3.1), 0.74), Vector3(-0.34, 1.12 + 0.08 * sin(t * 2.7), 0.70)], "pies": [Vector3(0.38, 0.045 + 0.10 * p1, 0.05 + 0.10 * p1), Vector3(-0.40, 0.045 + 0.10 * p2, -0.42 + 0.12 * p2)]}
	var suelto := {"alto": 0.86, "incl": 0.16, "sep": 0.80, "manos": [Vector3(0.62, 0.95, 0.30), Vector3(-0.62, 0.95, 0.30)], "pies": [Vector3(0.36, 0.045, 0.0), Vector3(-0.36, 0.045, 0.0)]}
	var alza := {"alto": 0.90, "incl": 0.30, "lado": 0.42, "dx": -0.26, "sep": 0.84, "cab": -0.1, "manos": [Vector3(0.52, 0.98, 0.34), Vector3(-0.60, 0.72, 0.34)], "pies": [Vector3(0.98, 0.72, 0.05), Vector3(-0.30, 0.045, 0.0)]}
	var cae := {"alto": 0.62, "incl": 0.42, "sep": 0.84, "cab": -0.15, "tiembla": 0.10, "manos": [Vector3(0.50, 0.62, 0.36), Vector3(-0.50, 0.62, 0.36)], "pies": [Vector3(0.52, 0.045, 0.02), Vector3(-0.44, 0.045, 0.0)]}
	var g: Dictionary
	if T < 1.45:
		g = _mez(cae if T < 0.0 else suelto, agacha, T / 0.7)
		g["alto"] = float(g["alto"]) + 0.012 * sin(t * 9.0)
	elif T < 1.72:
		g = _mez(agacha, agarra, (T - 1.45) / 0.25)
		g["sep"] = lerpf(0.74, 0.46, smoothstep(1.45, 1.66, T))
	elif T < 6.0:
		g = agarra
		g["sep"] = lerpf(0.46, 0.58, smoothstep(1.72, 2.1, T))
		g["tiembla"] = float(g["tiembla"]) + 0.16 * exp(-(T - 1.72) * 4.0) * cos((T - 1.72) * 26.0)
	elif T < 6.55:
		g = _mez(agarra, suelto, (T - 6.0) / 0.5)
	elif T < 7.32:
		g = _mez(suelto, alza, (T - 6.55) / 0.62)
	elif T < PISOTON:
		g = _mez(alza, cae, pow((T - 7.32) / (PISOTON - 7.32), 1.6))
	elif T < 8.35:
		g = cae
		var w := T - PISOTON
		g["tiembla"] = 0.17 * exp(-w * 4.5) * cos(w * 24.0)
		g["alto"] = 0.62 - 0.05 * exp(-w * 6.0)
	else:
		g = _mez(cae, suelto, (T - 8.35) / 0.6)
	var pelea := smoothstep(1.7, 2.6, T) * (1.0 - smoothstep(5.5, 6.3, T))
	var cen := CENTRO + Vector3(0.34 * sin(t * 1.1) * pelea, y, 0.30 * sin(t * 0.83 + 1.0) * pelea)
	# siempre de lado a la cámara al empezar; durante la pelea giran agarrados
	var gi: float = PI * 0.5 + d._giro + 0.35 * sin(t * 0.9) * pelea
	for k in 2:
		var b := Basis(Vector3.UP, gi + PI * k)
		var h := g.duplicate(true)
		if k == 1 and pelea > 0.0:
			h["alto"] = float(h["alto"]) - 0.05 * pelea * sin(t * 2.3)
			h["incl"] = float(h["incl"]) - 0.12 * pelea * (fu - 0.5)
		h["lado"] = float(h.get("lado", 0.0)) + d._incl
		_pon(d, k, Transform3D(b, cen + b * Vector3(0.10 * pelea, 0, -float(g["sep"]))), h)
