extends RefCounted
## Las armas absurdas: cómo se ven en el coche, lo que lanzan y sus efectos de dibujo. Los impactos los decide Armas.gd.

const M := preload("res://scripts/Malla.gd")
const Hitos := preload("res://scripts/Hitos.gd")
const Andante := preload("res://scripts/Andante.gd")

const Fig := preload("res://scripts/Figuras.gd")
const Feria := preload("res://scripts/Feria.gd")
const Real := preload("res://scripts/Real.gd")
const TIPOS := ["piel", "batido", "pizza", "farolillo", "cubito", "loncha", "campanazo", "bocinazo", "pulso", "vendaval", "castana", "garrafa", "chapa", "flecha", "jabalina", "bocata", "musicazo", "caja", "fardo", "cochecito", "clueca", "sandia", "harina", "verdin", "botella", "cerdo", "noria", "vaca", "gallina", "tarta", "guante", "yunque", "encoge", "agujero", "disco", "rayo", "te", "col", "escobazo", "pilum", "bolaza", "bala", "misil", "meteoro"]
const Bombarda := preload("res://scripts/Bombarda.gd")
const ARMAS := ["vacas", "gallinas", "tartas", "guante", "yunque", "encoge", "agujero", "disco", "rayo"]
const NEGRO := Color(0.07, 0.07, 0.08)
const ROJO := Color(0.88, 0.13, 0.1)
const LATON := Color(0.87, 0.66, 0.24)

static var _mallas := {}
static var _mat_brillo: StandardMaterial3D
static var _mat_negro: StandardMaterial3D


# ------------------------------------------------------------------ modelos

static func gallina(s: RefCounted, c: Vector3, e := 1.0) -> void:
	var bl := Color(0.98, 0.97, 0.93)
	M.bola(s, c + Vector3(0, 0.34, 0) * e, Vector3(0.2, 0.2, 0.28) * e, bl, 9, M.LISA)
	M.t(s, c + Vector3(0, 0.42, 0.14) * e, c + Vector3(0, 0.66, 0.24) * e, 0.12 * e, 0.09 * e, bl, 8, M.LISA)
	M.bola(s, c + Vector3(0, 0.7, 0.25) * e, Vector3(0.105, 0.11, 0.11) * e, bl, 8, M.LISA)
	M.t(s, c + Vector3(0, 0.69, 0.33) * e, c + Vector3(0, 0.66, 0.48) * e, 0.045 * e, 0.006 * e, Color(1.0, 0.65, 0.1), 5, M.LISA)
	M.co(s, c + Vector3(0, 0.83, 0.24) * e, Vector3(0.018, 0, 0) * e, Vector3(0, 0.06, 0) * e, Vector3(0, 0, 0.09) * e, ROJO, M.LISA)
	M.bola(s, c + Vector3(0, 0.6, 0.35) * e, Vector3(0.03, 0.05, 0.03) * e, ROJO, 5, M.LISA)
	for k in 3:
		M.co(s, c + Vector3((k - 1) * 0.06, 0.52 + 0.04 * (1 - absi(k - 1)), -0.3) * e, Vector3(0.03, 0, 0) * e, Vector3(0, 0.16, -0.05) * e, Vector3(0, 0.02, 0.05) * e, bl * 0.93, M.LISA)
	for l in [-1.0, 1.0]:
		M.bola(s, c + Vector3(l * 0.075, 0.73, 0.31) * e, Vector3(0.025, 0.03, 0.025) * e, NEGRO, 5, M.LISA)
		M.co(s, c + Vector3(l * 0.2, 0.36, -0.03) * e, Vector3(0.025, 0, 0) * e, Vector3(0, 0.1, 0.02) * e, Vector3(0, -0.03, 0.17) * e, bl * 0.95, M.LISA)
		M.t(s, c + Vector3(l * 0.08, 0.18, 0) * e, c + Vector3(l * 0.08, 0.0, 0.02) * e, 0.018 * e, 0.018 * e, Color(1.0, 0.65, 0.1), 4, M.LISA)
		M.co(s, c + Vector3(l * 0.08, 0.01, 0.06) * e, Vector3(0.05, 0, 0) * e, Vector3(0, 0.01, 0) * e, Vector3(0, 0, 0.07) * e, Color(1.0, 0.65, 0.1), M.LISA)


static func tarta(s: RefCounted, c: Vector3, e := 1.0) -> void:
	M.t(s, c, c + Vector3(0, 0.12, 0) * e, 0.36 * e, 0.44 * e, Color(0.85, 0.55, 0.25), 16, M.LISA, M.LISA)
	M.t(s, c + Vector3(0, 0.1, 0) * e, c + Vector3(0, 0.2, 0) * e, 0.41 * e, 0.36 * e, Color(1.0, 0.98, 0.92), 16, M.LISA, M.LISA)
	for k in 8:
		var a := k * TAU / 8.0
		M.bola(s, c + Vector3(cos(a) * 0.31, 0.22, sin(a) * 0.31) * e, Vector3(0.1, 0.1, 0.1) * e, Color(1.0, 0.98, 0.92), 6, M.LISA)
	M.bola(s, c + Vector3(0, 0.24, 0) * e, Vector3(0.17, 0.12, 0.17) * e, Color(1.0, 0.98, 0.92), 8, M.LISA)
	M.bola(s, c + Vector3(0, 0.4, 0) * e, Vector3(0.095, 0.095, 0.095) * e, Color(0.9, 0.08, 0.12), 8, M.VIDRIO)
	M.t(s, c + Vector3(0, 0.46, 0) * e, c + Vector3(0.08, 0.62, 0) * e, 0.01 * e, 0.01 * e, Color(0.25, 0.5, 0.15), 4, M.LISA)


static func yunque(s: RefCounted, c: Vector3, e := 1.0) -> void:
	var h := Color(0.2, 0.21, 0.24)
	M.b(s, c + Vector3(0, 0.11, 0) * e, Vector3(0.95, 0.22, 0.62) * e, h, 0.06 * e, 0.06 * e, 0.12 * e)
	M.b(s, c + Vector3(0, 0.36, 0) * e, Vector3(0.42, 0.34, 0.36) * e, h)
	M.b(s, c + Vector3(0.06, 0.66, 0) * e, Vector3(1.0, 0.3, 0.46) * e, h)
	M.b(s, c + Vector3(0.06, 0.82, 0) * e, Vector3(0.98, 0.03, 0.44) * e, M.C_CROMO)
	M.t(s, c + Vector3(-0.42, 0.68, 0) * e, c + Vector3(-1.02, 0.76, 0) * e, 0.17 * e, 0.02 * e, h, 12, M.METAL)
	for l in [-1.0, 1.0]:
		s.cuad(c + Vector3(-0.24, 0.55, 0.236 * l) * e, c + Vector3(0.4, 0.55, 0.236 * l) * e, c + Vector3(0.4, 0.76, 0.236 * l) * e, c + Vector3(-0.24, 0.76, 0.236 * l) * e, Color(0.95, 0.95, 0.92), M.LISA, Vector3(0, 0, l))
		for k in 3:
			M.b(s, c + Vector3(-0.1 + k * 0.18, 0.655, 0.24 * l) * e, Vector3(0.1, 0.12, 0.012) * e, NEGRO)


static func guante(s: RefCounted, c: Vector3, e := 1.0) -> void:
	# puño que mira a +z
	M.t(s, c + Vector3(0, 0, -0.42) * e, c + Vector3(0, 0, -0.14) * e, 0.26 * e, 0.3 * e, Color(0.96, 0.95, 0.92), 14, M.LISA, M.LISA)
	M.bola(s, c + Vector3(0, 0.02, 0.16) * e, Vector3(0.42, 0.38, 0.42) * e, ROJO, 14, M.LISA)
	M.bola(s, c + Vector3(0.02, 0.1, 0.36) * e, Vector3(0.38, 0.27, 0.27) * e, ROJO, 12, M.LISA)
	M.bola(s, c + Vector3(-0.34, 0.12, 0.2) * e, Vector3(0.16, 0.17, 0.27) * e, ROJO * 0.92, 10, M.LISA)


static func muelle(s: RefCounted, z0: float, z1: float, r: float, vueltas := 7) -> void:
	var n := vueltas * 8
	var antes := Vector3(r, 0, z0)
	for i in n:
		var a := (i + 1) * TAU / 8.0
		var p := Vector3(cos(a) * r, sin(a) * r, lerpf(z0, z1, float(i + 1) / n))
		M.t(s, antes, p, 0.035, 0.035, Color(0.8, 0.81, 0.84), 5, M.METAL)
		antes = p


static func col(s: RefCounted, c: Vector3, r := 0.42) -> void:
	M.bola(s, c, Vector3(r, r * 0.95, r), Color(0.6, 0.82, 0.4), 12, M.LISA)
	for k in 6:
		var a := k * TAU / 6.0
		var d := Vector3(cos(a), 0.12, sin(a))
		M.bola(s, c + d * r * 0.42 - Vector3(0, r * 0.2, 0), Vector3(r * 0.72, r * 0.78, r * 0.72), Color(0.3, 0.6, 0.22) if k % 2 == 0 else Color(0.42, 0.7, 0.28), 8, M.LISA)
	M.bola(s, c + Vector3(0, r * 0.3, 0), Vector3(r * 0.75, r * 0.75, r * 0.75), Color(0.72, 0.9, 0.5), 10, M.LISA)


static func bola_disco(s: RefCounted, c: Vector3, r: float) -> void:
	# de espejitos: anillos de cuadritos planos
	for j in 8:
		var a0 := PI * j / 8.0
		var a1 := PI * (j + 1) / 8.0
		var n := maxi(5, int(14.0 * sin((a0 + a1) * 0.5)))
		for i in n:
			var g0 := TAU * i / n
			var g1 := TAU * (i + 1) / n
			var p := func(a: float, g: float) -> Vector3: return c + Vector3(sin(a) * cos(g), cos(a), sin(a) * sin(g)) * r
			var m: Vector3 = p.call((a0 + a1) * 0.5, (g0 + g1) * 0.5) - c
			s.cuad(p.call(a1, g0), p.call(a1, g1), p.call(a0, g1), p.call(a0, g0), Color(0.75, 0.8, 0.9) if (i + j) % 3 != 0 else Color(1, 1, 1), M.CROMO_C if (i + j) % 2 == 0 else M.METAL, m)


static func tesla(s: RefCounted, c: Vector3, e := 1.0) -> void:
	M.t(s, c, c + Vector3(0, 0.12, 0) * e, 0.34 * e, 0.3 * e, NEGRO, 16)
	M.t(s, c + Vector3(0, 0.12, 0) * e, c + Vector3(0, 0.78, 0) * e, 0.13 * e, 0.12 * e, Color(0.85, 0.42, 0.2), 12, M.RADIADOR)
	for q in [[0.86, 0.36, 0.09], [0.86, 0.36, -0.09]]:
		M.t(s, c + Vector3(0, q[0], 0) * e, c + Vector3(0, float(q[0]) + float(q[2]), 0) * e, 0.38 * e, 0.2 * e, M.C_CROMO, 18, M.CROMO_C, M.CROMO_C)
	M.bola(s, c + Vector3(0, 1.06, 0) * e, Vector3(0.11, 0.11, 0.11) * e, Color(0.55, 0.85, 1.0, 0.75), 8, M.LISA)
	for k in 3:
		var a := k * TAU / 3.0 + 0.4
		var p := c + Vector3(0, 0.95, 0) * e
		for i in 4:
			var q := p + Vector3(cos(a + sin(i * 2.3)) * 0.14, 0.05 * sin(i * 3.1 + k), sin(a + sin(i * 2.3)) * 0.14) * e
			M.t(s, p, q, 0.014 * e, 0.012 * e, Color(0.65, 0.9, 1.0, 0.75), 4, M.LISA)
			p = q


## El arma montada: c = donde se apoya (techo, o morro para el guante)
static func en_coche(s: RefCounted, id: String, c: Vector3) -> void:
	match id:
		"vacas":
			# un cañón de circo con la vaca asomando
			M.t(s, c, c + Vector3(0, 0.14, 0), 0.34, 0.3, NEGRO, 16)
			for l in [-1.0, 1.0]:
				M.rueda(s, c + Vector3(l * 0.44, 0.34, -0.1), Vector3(l, 0, 0), 0.3, 0.09, 5, M.BANDA_LISA, 14)
			var d := Vector3(0, 0.42, 0.9).normalized()
			var o := c + Vector3(0, 0.44, -0.35)
			M.t(s, o, o + d * 1.15, 0.33, 0.38, ROJO, 18, M.LISA, M.PLASTICO)
			for k in 3:
				M.t(s, o + d * (0.12 + k * 0.46), o + d * (0.22 + k * 0.46), 0.375, 0.385, Color(1.0, 0.8, 0.2), 18, M.LISA)
			var h := o + d * 1.28
			M.bola(s, h, Vector3(0.25, 0.25, 0.28), Color(0.95, 0.93, 0.9), 10, M.CUERO)
			M.t(s, h + Vector3(0, -0.02, 0.14), h + Vector3(0, -0.1, 0.42), 0.17, 0.14, Color(0.95, 0.68, 0.62), 10, M.CUERO)
			for l in [-1.0, 1.0]:
				M.bola(s, h + Vector3(l * 0.16, 0.13, 0.14), Vector3(0.06, 0.07, 0.05), Color(1, 1, 1), 7, M.LISA)
				M.bola(s, h + Vector3(l * 0.17, 0.13, 0.185), Vector3(0.028, 0.035, 0.02), NEGRO, 6, M.LISA)
				M.t(s, h + Vector3(l * 0.13, 0.2, 0), h + Vector3(l * 0.24, 0.4, 0.02), 0.045, 0.012, Color(0.85, 0.8, 0.7), 5)
				M.co(s, h + Vector3(l * 0.32, 0.12, -0.02), Vector3(0.12, -0.03 * l, 0), Vector3(0, 0.05, 0), Vector3(0, 0, 0.03), Color(0.15, 0.13, 0.12), M.CUERO)
		"gallinas":
			# jaula de alambre con tres gallinas de mala uva
			M.b(s, c + Vector3(0, 0.06, 0), Vector3(1.05, 0.12, 0.9), Color(0.8, 0.6, 0.38), 0, 0, 0, false, M.MADERA)
			for q in [Vector3(-0.28, 0.12, 0.05), Vector3(0.28, 0.12, 0.1), Vector3(0.0, 0.12, -0.2)]:
				gallina(s, c + q, 0.72)
			for x in [-0.5, 0.5]:
				for z in [-0.42, 0.42]:
					M.t(s, c + Vector3(x, 0.1, z), c + Vector3(x, 0.86, z), 0.025, 0.025, Color(0.8, 0.6, 0.38), 5, M.MADERA)
			for k in 6:
				M.t(s, c + Vector3(-0.5 + k * 0.2, 0.1, 0.42), c + Vector3(-0.5 + k * 0.2, 0.86, 0.42), 0.01, 0.01, M.C_CROMO, 4)
				M.t(s, c + Vector3(-0.5 + k * 0.2, 0.1, -0.42), c + Vector3(-0.5 + k * 0.2, 0.86, -0.42), 0.01, 0.01, M.C_CROMO, 4)
			M.b(s, c + Vector3(0, 0.9, 0), Vector3(1.12, 0.07, 0.96), ROJO, 0, 0, 0, false, M.ACANALADO)
		"tartas":
			# catapulta de cuchara con una tarta cargada y tres de repuesto
			for l in [-1.0, 1.0]:
				M.b(s, c + Vector3(l * 0.3, 0.08, 0), Vector3(0.09, 0.12, 1.1), Color(0.8, 0.6, 0.38), 0, 0, 0, false, M.MADERA)
				M.t(s, c + Vector3(l * 0.3, 0.1, 0.35), c + Vector3(l * 0.3, 0.6, 0.0), 0.04, 0.04, Color(0.8, 0.6, 0.38), 6, M.MADERA)
			M.t(s, c + Vector3(-0.34, 0.56, 0.02), c + Vector3(0.34, 0.56, 0.02), 0.04, 0.04, M.C_CROMO, 8)
			M.t(s, c + Vector3(0, 0.2, 0.3), c + Vector3(0, 0.5, -0.62), 0.045, 0.04, Color(0.8, 0.6, 0.38), 6, M.MADERA)
			tarta(s, c + Vector3(0, 0.52, -0.66), 0.8)
			for k in 2:
				tarta(s, c + Vector3(-0.36 + k * 0.72, 0.14, 0.5), 0.5)
		"guante":
			M.b(s, c + Vector3(0, 0, 0.05), Vector3(0.62, 0.5, 0.12), NEGRO, 0, 0, 0, false, M.DIAMANTE)
			var i0: int = s.v.size()
			muelle(s, c.z + 0.1, c.z + 0.42, 0.2, 4)
			for i in range(i0, s.v.size()):
				s.v[i] += Vector3(c.x, c.y, 0)
			guante(s, c + Vector3(0, 0, 0.82), 0.95)
		"yunque":
			# el yunque cuelga de una grúa de juguete
			M.b(s, c + Vector3(0, 0.05, 0), Vector3(0.8, 0.1, 0.8), Color(1.0, 0.75, 0.1), 0, 0, 0, false, M.METAL)
			M.t(s, c + Vector3(0, 0.1, -0.3), c + Vector3(0, 1.5, -0.3), 0.07, 0.06, Color(1.0, 0.75, 0.1), 8, M.METAL)
			M.t(s, c + Vector3(0, 1.45, -0.34), c + Vector3(0, 1.62, 0.6), 0.05, 0.04, Color(1.0, 0.75, 0.1), 8, M.METAL)
			M.t(s, c + Vector3(0, 0.9, -0.3), c + Vector3(0, 1.52, 0.1), 0.03, 0.03, Color(1.0, 0.75, 0.1), 6, M.METAL)
			M.t(s, c + Vector3(0, 1.6, 0.55), c + Vector3(0, 0.95, 0.55), 0.015, 0.015, NEGRO, 5)
			yunque(s, c + Vector3(0, 0.35, 0.55), 0.68)
		"encoge":
			# pistola de rayos de tebeo
			M.t(s, c, c + Vector3(0, 0.18, 0), 0.26, 0.2, NEGRO, 14)
			var o := c + Vector3(0, 0.42, 0)
			M.bola(s, o + Vector3(0, 0, -0.3), Vector3(0.26, 0.26, 0.32), Color(0.2, 0.75, 0.7), 14, M.LISA)
			M.t(s, o + Vector3(0, 0, -0.1), o + Vector3(0, 0, 0.75), 0.12, 0.06, Color(0.9, 0.9, 0.94), 12, M.METAL)
			for k in 4:
				M.t(s, o + Vector3(0, 0, 0.12 + k * 0.16), o + Vector3(0, 0, 0.16 + k * 0.16), 0.25 - k * 0.035, 0.25 - k * 0.035, Color(1.0, 0.45, 0.75) if k % 2 == 0 else Color(1.0, 0.85, 0.3), 16, M.LISA, M.LISA)
			M.bola(s, o + Vector3(0, 0, 0.8), Vector3(0.09, 0.09, 0.09), Color(1.0, 0.45, 0.9, 0.75), 8, M.LISA)
			for l in [-1.0, 1.0]:
				M.co(s, o + Vector3(l * 0.2, 0.1, -0.42), Vector3(0.12, 0.08 * l, 0), Vector3(0, 0.02, 0), Vector3(0, 0, 0.12), Color(1.0, 0.45, 0.75), M.LISA)
		"agujero":
			# un tarro de conservas con un agujero negro dentro
			M.t(s, c, c + Vector3(0, 0.1, 0), 0.36, 0.36, Color(0.4, 0.2, 0.55), 16)
			M.bola(s, c + Vector3(0, 0.48, 0), Vector3(0.2, 0.2, 0.2), Color(0.0, 0.0, 0.0), 12, M.LISA)
			for k in 2:
				var a := 0.35 - k * 0.9
				for i in 14:
					var g := i * TAU / 14.0
					var g2 := (i + 1) * TAU / 14.0
					var p := Vector3(cos(g) * 0.31, sin(g) * 0.31 * sin(a), sin(g) * 0.31 * cos(a))
					var q := Vector3(cos(g2) * 0.31, sin(g2) * 0.31 * sin(a), sin(g2) * 0.31 * cos(a))
					M.t(s, c + Vector3(0, 0.48, 0) + p, c + Vector3(0, 0.48, 0) + q, 0.022, 0.022, Color(0.75, 0.4, 1.0, 0.75) if k == 0 else Color(1.0, 0.65, 0.25, 0.75), 4, M.LISA)
			for k in 4:
				var g := k * TAU / 4.0 + 0.4
				M.t(s, c + Vector3(cos(g) * 0.34, 0.1, sin(g) * 0.34), c + Vector3(cos(g) * 0.34, 0.86, sin(g) * 0.34), 0.02, 0.02, M.C_CROMO, 5)
			M.t(s, c + Vector3(0, 0.86, 0), c + Vector3(0, 1.0, 0), 0.37, 0.35, Color(0.95, 0.72, 0.2), 18, M.CROMO_C, M.LISA)
		"disco":
			M.t(s, c, c + Vector3(0, 0.08, 0), 0.34, 0.3, NEGRO, 16)
			M.t(s, c + Vector3(0, 0.08, -0.3), c + Vector3(0, 1.2, -0.3), 0.035, 0.035, M.C_CROMO, 8)
			M.t(s, c + Vector3(0, 1.2, -0.32), c + Vector3(0, 1.2, 0.1), 0.03, 0.03, M.C_CROMO, 8)
			M.t(s, c + Vector3(0, 1.2, 0.08), c + Vector3(0, 0.98, 0.08), 0.012, 0.012, NEGRO, 4)
			bola_disco(s, c + Vector3(0, 0.62, 0.08), 0.38)
			for q in [[-0.4, Color(1.0, 0.25, 0.5, 0.75)], [0.4, Color(0.25, 0.7, 1.0, 0.75)]]:
				M.t(s, c + Vector3(q[0], 0.1, 0.3), c + Vector3(float(q[0]) * 0.8, 0.26, 0.24), 0.09, 0.11, NEGRO, 10)
				M.t(s, c + Vector3(float(q[0]) * 0.8, 0.26, 0.24), c + Vector3(float(q[0]) * 0.79, 0.27, 0.235), 0.1, 0.1, q[1], 10, M.LISA, M.LISA)
		"rayo":
			tesla(s, c, 1.0)


# ------------------------------------------------------------------ lo que sale disparado

static func _brillo() -> StandardMaterial3D:
	if _mat_brillo == null:
		_mat_brillo = StandardMaterial3D.new()
		_mat_brillo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat_brillo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat_brillo.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_mat_brillo.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mat_brillo.vertex_color_use_as_albedo = true
	return _mat_brillo


static func _nodo(clave: String, hacer: Callable) -> MeshInstance3D:
	if not _mallas.has(clave):
		var s := M.new()
		hacer.call(s)
		_mallas[clave] = s.malla()
	var mi := MeshInstance3D.new()
	mi.mesh = _mallas[clave]
	mi.material_override = ModeloCoche.material_rueda()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return mi


## Anillo plano que brilla (r0 → r1), en el plano xz
static func _anillo(r0: float, r1: float, c0: Color, c1: Color) -> ArrayMesh:
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var ix := PackedInt32Array()
	for i in 33:
		var a := TAU * i / 32.0
		var k := 0.75 + 0.25 * sin(a * 3.0)
		v.push_back(Vector3(cos(a) * r0, 0, sin(a) * r0))
		v.push_back(Vector3(cos(a) * r1, 0, sin(a) * r1))
		c.push_back(c0 * Color(k, k, k, 1))
		c.push_back(c1)
		if i < 32:
			ix.append_array(PackedInt32Array([i * 2, i * 2 + 1, i * 2 + 2, i * 2 + 1, i * 2 + 3, i * 2 + 2]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


static func _suelto(m: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = _brillo()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func _figura(de: String, parte: String, sitio: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Real.malla(de, parte)
	mi.material_override = Real.material(de)
	mi.position = sitio
	return mi


static func visual(tipo: String) -> Node3D:
	var n := Node3D.new()
	match tipo:
		"vaca":
			n.add_child(_nodo("vaca", func(s): Hitos._vaca(s, Vector3(0, -0.95, 0), 0.0, Color(0.13, 0.12, 0.12), false)))
			(n.get_child(0) as Node3D).scale = Vector3.ONE * 1.35
		"cerdo":
			for q in [["cuerpo", Vector3.ZERO], ["cabeza", Vector3(0, 0.62, 0.42)]]:
				var mc := MeshInstance3D.new()
				mc.mesh = Real.malla("cerdo", q[0])
				mc.material_override = Real.material("cerdo")
				mc.position = q[1]
				n.add_child(mc)
			n.scale = Vector3.ONE * 1.35
		"clueca":
			for q in [["cuerpo", Vector3.ZERO], ["cabeza", Vector3(0, 0.476, 0.162)]]:
				n.add_child(_figura("gallina", q[0], q[1]))
			n.scale = Vector3.ONE * 1.8
		"campanazo", "bocinazo", "pulso", "vendaval":
			n.add_child(load("res://scripts/Calle.gd").aros(tipo))
		"piel", "batido", "pizza", "loncha", "cubito":
			var Co: GDScript = load("res://scripts/Comida.gd")
			n.add_child(_nodo("comida_" + tipo, func(s): Co.call(tipo, s)))
			(n.get_child(0) as Node3D).scale = Vector3.ONE * float({"piel": 1.25, "batido": 1.7, "pizza": 1.35, "loncha": 1.8, "cubito": 1.3}[tipo])
		"farolillo":
			n.add_child(_figura("teteria", "farol", Vector3(0, 0.35, 0)))
			(n.get_child(0) as Node3D).scale = Vector3.ONE * 1.9
		"castana":
			n.add_child(_nodo("castana", func(s):
				M.t(s, Vector3(0, -0.13, 0), Vector3(0, 0.02, 0), 0.10, 0.19, Color(0.62, 0.42, 0.26), 9, M.CUERO, M.CUERO)
				M.t(s, Vector3(0, 0.02, 0), Vector3(0, 0.16, 0), 0.19, 0.05, Color(0.42, 0.14, 0.06), 9, M.CROMO_C, M.CROMO_C)
				M.t(s, Vector3(0, 0.16, 0), Vector3(0, 0.24, 0), 0.03, 0.01, Color(0.70, 0.50, 0.30), 5, M.CUERO, M.CUERO)))
		"garrafa":
			n.add_child(_figura("burros", "suelta", Vector3.ZERO))
			(n.get_child(0) as Node3D).scale = Vector3.ONE * 1.3
		"chapa":
			n.add_child(_figura("chapero", "suelta", Vector3.ZERO))
			(n.get_child(0) as Node3D).scale = Vector3.ONE * 1.4
		"caja":
			n.add_child(_figura("torito", "suelta", Vector3.ZERO))
			(n.get_child(0) as Node3D).scale = Vector3.ONE * 1.25          # en la figura: el giro lo lleva el nodo
		"fardo":
			n.add_child(_figura("lancha", "fardo", Vector3.ZERO))
			(n.get_child(0) as Node3D).scale = Vector3.ONE * 1.5          # en la figura: el giro lo lleva el nodo
		"bocata":
			n.add_child(_figura("bote", "bocata", Vector3.ZERO))
			(n.get_child(0) as Node3D).scale = Vector3.ONE * 1.3
		"musicazo":
			pass          # la onda la pinta Poderes
		"flecha":
			n.add_child(_nodo("flecha", func(s):
				M.t(s, Vector3(0, 0, -0.6), Vector3(0, 0, 0.6), 0.02, 0.02, Color(0.78, 0.62, 0.4), 6, M.MADERA)
				M.t(s, Vector3(0, 0, 0.58), Vector3(0, 0, 0.78), 0.05, 0.002, Color(0.75, 0.77, 0.8), 6, M.METAL)
				M.b(s, Vector3(0, 0, -0.5), Vector3(0.12, 0.012, 0.22), Color(0.85, 0.15, 0.12))
				M.b(s, Vector3(0, 0, -0.5), Vector3(0.012, 0.12, 0.22), Color(0.95, 0.93, 0.88))))
		"jabalina":
			n.add_child(_figura("cuadriga", "jabalina", Vector3(0.377, -0.49, 0.248)))
		"cochecito":
			n.add_child(_figura("ferry", "coche", Vector3.ZERO))
			(n.get_child(0) as Node3D).scale = Vector3.ONE * 2.3          # en la figura: el giro lo lleva el nodo
		"sandia", "botella":
			n.add_child(_figura("sueltos", tipo, Vector3.ZERO))
			if tipo == "botella":
				var es := Efectos.humareda(26, 0.7, 0.28, 1.5, Color(1, 1, 1, 0.9), Color(1.0, 0.96, 0.9, 0.0))
				es.position = Vector3(0, 0, -0.4)
				es.emitting = true
				n.add_child(es)
				n.scale = Vector3.ONE * 1.35
		"harina":
			n.add_child(_figura("sueltos", "saco", Vector3(0, -0.4, 0)))
			var ha := Efectos.humareda(34 if not Datos.graficos_bajos else 16, 2.8, 2.6, 8.5, Color(1.0, 0.985, 0.95, 0.92), Color(1.0, 0.98, 0.94, 0.0))
			ha.position = Vector3(0, 1.2, 0)
			ha.emitting = false
			n.add_child(ha)
		"verdin":
			var ve := Efectos.humareda(12 if not Datos.graficos_bajos else 6, 1.9, 1.3, 5.6, Color(0.55, 0.86, 0.30, 0.62), Color(0.62, 0.90, 0.42, 0.0))
			ve.emitting = true
			n.add_child(ve)
		"noria":
			var rn := _nodo("noria", func(s): Feria._rueda(s))
			n.add_child(rn)
			n.add_child(Feria.bombillas(Feria._luces_rueda()))
			for k in Feria.CESTAS:
				var ce := _nodo("cesta", func(s): Feria._cesta(s))
				var ac := TAU * k / Feria.CESTAS
				ce.position = Vector3(0, sin(ac), cos(ac)) * Feria.RN
				ce.rotation.x = -ac - PI * 0.5
				n.add_child(ce)
		"gallina":
			n.add_child(_nodo("gallina", func(s): gallina(s, Vector3.ZERO, 1.6)))
		"tarta":
			n.add_child(_nodo("tarta", func(s): tarta(s, Vector3(0, -0.15, 0), 1.35)))
		"yunque":
			n.add_child(_nodo("yunque", func(s): yunque(s, Vector3.ZERO, 2.4)))
			var so := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 1.0
			cm.bottom_radius = 1.0
			cm.height = 0.02
			cm.radial_segments = 24
			so.mesh = cm
			var ms := StandardMaterial3D.new()
			ms.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			ms.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			ms.albedo_color = Color(0.0, 0.0, 0.05, 0.55)
			so.material_override = ms
			so.top_level = true
			n.add_child(so)
		"guante":
			n.add_child(_nodo("guante", func(s): guante(s, Vector3.ZERO, 1.5)))
			n.add_child(_nodo("muelle", func(s): muelle(s, 0.0, 1.0, 0.26, 9)))
		"pilum":
			n.add_child(_nodo("pilum", func(s):
				M.t(s, Vector3(0, 0, -0.95), Vector3(0, 0, 0.35), 0.026, 0.026, Color(0.55, 0.36, 0.2), 6, M.MADERA)
				M.b(s, Vector3(0, 0, 0.35), Vector3(0.08, 0.08, 0.1), Color(0.55, 0.36, 0.2), 0, 0, 0, false, M.MADERA)
				M.t(s, Vector3(0, 0, 0.38), Vector3(0, 0, 0.95), 0.016, 0.012, Color(0.75, 0.77, 0.8), 6, M.METAL)
				M.t(s, Vector3(0, 0, 0.93), Vector3(0, 0, 1.08), 0.035, 0.002, Color(0.85, 0.87, 0.9), 6, M.METAL)))
		"misil":
			n.add_child(_nodo("misil", func(s): load("res://scripts/Remolques2.gd").misil(s)))
			(n.get_child(0) as Node3D).scale = Vector3.ONE * 1.35
			var ll := Andante.llama(0.2, 1.9)
			ll.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, -0.95)) * Transform3D(Basis.from_scale(ll.scale), Vector3.ZERO)
			n.add_child(ll)
		"meteoro":
			n.add_child(_nodo("meteoro", func(s): load("res://scripts/Poderes.gd").meteoro(s)))
			var lm := OmniLight3D.new()
			lm.light_color = Color(1.0, 0.5, 0.2)
			lm.omni_range = 40.0
			lm.light_energy = 5.0
			lm.shadow_enabled = false
			n.add_child(lm)
		"bala":
			n.add_child(_nodo("bala", func(s): M.bola(s, Vector3.ZERO, Vector3(0.3, 0.3, 0.3), Color(0.12, 0.12, 0.14), 12, M.METAL)))
		"bolaza":
			n.add_child(_nodo("bolaza", func(s): Bombarda.bola(s, 0.72)))
		"col":
			n.add_child(_nodo("col", func(s): col(s, Vector3.ZERO, 0.5)))
		"te":
			# un chorro seguido, no pelotas sueltas
			var ch := _nodo("te", func(s):
				M.bola(s, Vector3.ZERO, Vector3(0.12, 0.12, 1.7), Color(0.86, 0.5, 0.12, 0.75), 8, M.LISA)
				M.bola(s, Vector3(0.1, 0.05, -1.0), Vector3(0.07, 0.07, 0.5), Color(0.95, 0.66, 0.25, 0.75), 6, M.LISA))
			ch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.add_child(ch)
			var v := Efectos.vapor(8)
			v.lifetime = 0.8
			v.emitting = true
			n.add_child(v)
		"agujero":
			n.add_child(_nodo("tarro", func(s): en_coche(s, "agujero", Vector3(0, -0.5, 0))))
			var ab := Node3D.new()
			ab.visible = false
			n.add_child(ab)
			var bn := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 1.0
			sm.height = 2.0
			sm.radial_segments = 24
			sm.rings = 12
			bn.mesh = sm
			if _mat_negro == null:
				_mat_negro = StandardMaterial3D.new()
				_mat_negro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				_mat_negro.albedo_color = Color.BLACK
				_mat_negro.disable_fog = true
			bn.material_override = _mat_negro
			ab.add_child(bn)
			for q in [[1.12, 2.0, Color(1.0, 0.75, 0.4, 0.95), Color(0.8, 0.25, 0.6, 0.0), 0.32], [1.8, 4.6, Color(0.55, 0.25, 0.95, 0.6), Color(0.15, 0.1, 0.5, 0.0), 0.3], [1.03, 1.3, Color(1.0, 0.95, 0.85, 1.0), Color(1.0, 0.6, 0.2, 0.0), 1.45]]:
				var an := _suelto(_anillo(q[0], q[1], q[2], q[3]))
				an.rotation = Vector3(q[4], 0, 0.1)
				ab.add_child(an)
		"disco":
			n.add_child(_nodo("disco", func(s): bola_disco(s, Vector3.ZERO, 0.9)))
			var haces := Node3D.new()
			n.add_child(haces)
			# haces de colores: conos que bajan
			var v := PackedVector3Array()
			var c := PackedColorArray()
			for k in 9:
				var a := k * TAU / 9.0
				var col_h: Color = [Color(1.0, 0.2, 0.45), Color(0.2, 0.75, 1.0), Color(1.0, 0.85, 0.2), Color(0.35, 1.0, 0.45), Color(0.75, 0.35, 1.0)][k % 5]
				var d := Vector3(cos(a), -0.75 - 0.35 * (k % 2), sin(a)).normalized()
				var x := d.cross(Vector3.UP).normalized()
				for e in [x, d.cross(x)]:
					v.append_array(PackedVector3Array([d * 0.8, d * 15.0 + e * 1.5, d * 15.0 - e * 1.5]))
					c.append_array(PackedColorArray([Color(col_h, 0.24), Color(col_h, 0.0), Color(col_h, 0.0)]))
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = v
			arr[Mesh.ARRAY_COLOR] = c
			var mh := ArrayMesh.new()
			mh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			haces.add_child(_suelto(mh))
			var luz := OmniLight3D.new()
			luz.omni_range = 18.0
			luz.light_energy = 0.9
			luz.shadow_enabled = false
			n.add_child(luz)
		"encoge", "rayo":
			var im := MeshInstance3D.new()
			im.mesh = ImmediateMesh.new()
			im.material_override = _brillo()
			im.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			im.top_level = true
			n.add_child(im)
			var luz := OmniLight3D.new()
			luz.omni_range = 9.0
			luz.light_energy = 1.0
			luz.light_color = Color(0.6, 0.85, 1.0) if tipo == "rayo" else Color(1.0, 0.4, 0.85)
			n.add_child(luz)
	return n


## Rayo en zigzag entre p0 y p1, mirando a la cámara
static func chispazo(im: ImmediateMesh, p0: Vector3, p1: Vector3, cam: Vector3, col_r: Color, ancho: float, lio: float) -> void:
	var n := 12
	var d := p1 - p0
	var a := p0
	for i in n:
		var b := p0 + d * (i + 1) / n
		if i < n - 1:
			b += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * lio
		for q in [[ancho, Color(col_r, 0.5)], [ancho * 0.35, Color(1, 1, 1, 0.95)]]:
			var x := (b - a).cross((a + b) * 0.5 - cam).normalized() * float(q[0])
			for v in [a - x, a + x, b + x, a - x, b + x, b - x]:
				im.surface_set_color(q[1])
				im.surface_add_vertex(v)
		a = b


## Lo que salta al romperse: plumas, nata, hojas
static func reventar(padre: Node, tipo: String, p: Vector3) -> void:
	var g := Efectos.reventon()
	var pm: ParticleProcessMaterial = g.process_material.duplicate()
	var c: Color = {"piel": Color(0.98, 0.80, 0.14, 1), "batido": Color(1.0, 0.60, 0.78, 1), "pizza": Color(0.98, 0.70, 0.25, 1), "cubito": Color(0.75, 0.92, 1.0, 1), "loncha": Color(1.0, 0.97, 0.9, 1), "castana": Color(0.45, 0.18, 0.08, 1), "garrafa": Color(0.14, 0.52, 0.28, 1), "chapa": Color(0.62, 0.58, 0.55, 1), "bocata": Color(0.88, 0.64, 0.34, 1), "caja": Color(0.78, 0.60, 0.38, 1), "fardo": Color(0.70, 0.56, 0.36, 1), "gallina": Color(1, 1, 1, 1), "clueca": Color(1, 0.96, 0.9, 1), "sandia": Color(0.92, 0.16, 0.16, 1), "refresco": Color(0.95, 0.45, 0.14, 1), "espuma": Color(1, 1, 1, 1), "tarta": Color(1.0, 0.97, 0.88, 1), "col": Color(0.45, 0.8, 0.3, 1), "te": Color(0.95, 0.95, 1.0, 0.7), "vaca": Color(0.8, 0.7, 0.55, 1)}.get(tipo, Color(1, 1, 1, 1))
	pm.color_ramp = Efectos._rampa(c, Color(c, 0.0))
	pm.gravity = Vector3(0, -2.0 if tipo in ["gallina", "clueca"] else -9.0, 0)
	g.process_material = pm
	padre.add_child(g)
	g.global_position = p
	g.emitting = true
	padre.get_tree().create_timer(1.6).timeout.connect(g.queue_free)
