extends RefCounted
## Segunda tanda de vehículos raros (diseños propios): hamburguesa con corona y diablillos, barco pirata…
## cuerpo() hace la parte fija, partes() lo que se mueve y mueve() lo anima (lo llama Andante.gd).

const M := preload("res://scripts/Malla.gd")
const NEGRO := Color(0.06, 0.06, 0.07)
const ORO := Color(1.0, 0.76, 0.24)
const MA := M.MADERA
const TIPOS := ["hamburguesa", "barco_pirata", "golfista", "mafiosos", "papamovil", "cuatrolatas", "moto_oruga", "torre_andante", "escarabajo", "aerotaxi", "rodadiscos", "bolido", "camion_cerdos", "furgo_noria", "paso_palio", "ring_sumo", "chiquitin", "motocarro", "bici_abuelo", "monorrueda", "oruga_1938", "dresina", "tranvia_obras", "vedette", "reparto", "grua", "topo", "tienda", "triciclo_luna", "avestruz", "amazona", "choque", "carrito", "burbuja", "furgochapa", "grajo", "fumiga", "bebidas", "jaula", "torito", "lancha", "ferry", "patera", "giganta", "trio", "platano", "garbanzo", "batidos", "pizzero", "teteria", "heladero", "mototaxi", "castanas", "pedales", "burros", "hinchable", "scooter", "caseta", "chapero", "templo", "cacharro", "elefante", "elefante_acero", "carroza", "altavoces", "cuna", "cuadriga", "acorazado", "bote"]
const Mafia := preload("res://scripts/Mafia.gd")
const Marcha := preload("res://scripts/Marcha.gd")
const Futuro := preload("res://scripts/Futuro.gd")
const Papa := preload("res://scripts/Papa.gd")
const Feria := preload("res://scripts/Feria.gd")
const Paso := preload("res://scripts/Paso.gd")
const Sumo := preload("res://scripts/Sumo.gd")
const Juguete := preload("res://scripts/Juguete.gd")
const Viejo := preload("res://scripts/Viejo.gd")
const Golfista := preload("res://scripts/Golfista.gd")
const Real := preload("res://scripts/Real.gd")


## Cuerpo de revolución vertical [y, radio] con radio que varía por el ángulo (rug = función del ángulo y la altura → factor)
static func _torno(s: RefCounted, c: Vector3, perfil: Array, col: Color, k: Rect2, lados := 24, az := 1.0, rug := Callable(), col2 = null) -> void:
	if s.simple:
		lados = 10
	var pp := PackedVector3Array()
	var tt := PackedVector2Array()
	var nf := perfil.size()
	for j in nf:
		for i in lados + 1:
			var a := TAU * i / lados
			var r: float = float(perfil[j][1]) * (rug.call(a, float(perfil[j][0])) if rug.is_valid() else 1.0)
			pp.push_back(c + Vector3(cos(a) * r, float(perfil[j][0]), sin(a) * r * az))
			tt.push_back(M.uv(k, absf(fposmod(float(i) / lados * 6.0, 2.0) - 1.0), float(j) / (nf - 1)))
	# hacia fuera en la fila del medio (piel mira ahí)
	var am := TAU * float((lados + 1) / 2) / lados
	var jm := nf / 2
	var ja := maxi(0, jm - 1)
	var dr := float(perfil[jm][1]) - float(perfil[ja][1])
	var dy := float(perfil[jm][0]) - float(perfil[ja][0])
	var i0: int = s.piel(pp, tt, lados + 1, nf, col, Vector3(cos(am) * dy, -dr, sin(am) * dy) + Vector3(cos(am), 0, sin(am)) * 0.2)
	if col2 != null:
		for j in nf:
			for i in lados + 1:
				s.c[i0 + j * (lados + 1) + i] = col.lerp(col2, float(j) / (nf - 1))


static func _cono(s: RefCounted, a: Vector3, b: Vector3, r: float, col: Color, lados := 6) -> void:
	M.t(s, a, b, r, 0.004, col, lados, M.LISA)


# ------------------------------------------------------------------ hamburguesa

const H_AZ := 1.12                 # algo más larga que ancha
const H_CORONA := 2.62             # altura de la base de la corona
const H_R := 1.16                  # por donde bailan los diablillos


static func _hamburguesa(s: RefCounted, info: Dictionary) -> void:
	var fino: bool = not s.simple
	var pan := Color(0.93, 0.62, 0.27)
	var tostado := Color(0.74, 0.37, 0.12)
	# bastidor y ejes
	M.b(s, Vector3(0, 0.42, 0), Vector3(1.5, 0.16, 3.3), Color(0.2, 0.2, 0.22))
	for z in [1.42, -1.42]:
		M.t(s, Vector3(-1.4, 0.48, z), Vector3(1.4, 0.48, z), 0.07, 0.07, Color(0.36, 0.36, 0.38), 8, M.METAL)
	# pan de abajo
	_torno(s, Vector3.ZERO, [[0.5, 0.2], [0.5, 1.22], [0.55, 1.42], [0.68, 1.53], [0.86, 1.53], [0.93, 1.46], [0.95, 0.3]], tostado, M.LISA, 28, H_AZ, Callable(), pan)
	# lechuga: dos hojas rizadas que asoman
	for h in 2:
		var pp := PackedVector3Array()
		var tt := PackedVector2Array()
		var n := 72 if fino else 18
		for j in 3:
			for i in n + 1:
				var a := TAU * i / n
				var riza := sin(a * 17.0 + h * 1.7) * 0.055 + sin(a * 29.0 + h) * 0.03
				var r: float = [1.3, 1.58, 1.76][j] + (riza * 1.1 if j > 0 else 0.0) + 0.05 * sin(a * 5.0 + h * 2.0)
				var y: float = 0.985 + h * 0.055 - [0.0, 0.035, 0.115][j] + riza * [0.0, 0.8, 1.7][j]
				pp.push_back(Vector3(cos(a) * r, y, sin(a) * r * H_AZ))
				tt.push_back(M.uv(M.LISA, fposmod(i * 0.25, 1.0), j * 0.5))
		var verde := Color(0.42, 0.75, 0.16) if h == 0 else Color(0.62, 0.9, 0.3)
		s.piel(pp, tt, n + 1, 3, verde, Vector3.UP)
		for i in pp.size():
			pp[i].y -= 0.025
		s.piel(pp, tt, n + 1, 3, verde.darkened(0.25), Vector3.DOWN)
	# dos carnes con su queso
	for k in 2:
		var y := 1.04 + k * 0.56
		var bulto := func(a: float, yy: float) -> float: return 1.0 + 0.018 * sin(a * 13.0 + yy * 40.0) + 0.014 * sin(a * 31.0 + k * 2.0 + yy * 90.0)
		_torno(s, Vector3.ZERO, [[y, 0.4], [y, 1.44], [y + 0.06, 1.56], [y + 0.17, 1.59], [y + 0.25, 1.53], [y + 0.28, 1.42], [y + 0.28, 0.4]], Color(0.33, 0.17, 0.09), M.CUERO, 40, H_AZ, bulto, Color(0.5, 0.27, 0.14))
		# lonchas: las esquinas caen por fuera
		var nq := 11 if fino else 6
		var pq := PackedVector3Array()
		var tq := PackedVector2Array()
		var g := 0.18 + k * 0.72
		for j in nq:
			for i in nq:
				var q := Vector2(float(i) / (nq - 1) - 0.5, float(j) / (nq - 1) - 0.5) * 3.0
				q = q.rotated(g)
				var r := Vector2(q.x, q.y).length()
				var cae := maxf(0.0, r - 1.5)
				var rr := minf(r, 1.5 + (r - 1.5) * 0.38) if r > 1.5 else r
				q = q * (rr / maxf(0.01, r))
				pq.push_back(Vector3(q.x, y + 0.31 - cae * 0.72, q.y * H_AZ))
				tq.push_back(M.uv(M.LISA, 0.5, 0.5))
		s.piel(pq, tq, nq, nq, Color(1.0, 0.76, 0.12), Vector3.UP)
		for i in pq.size():
			pq[i] -= Vector3(pq[i].x * 0.012, 0.035, pq[i].z * 0.012)
		s.piel(pq, tq, nq, nq, Color(0.86, 0.6, 0.08), Vector3.DOWN)
		# tomate encima del primer queso; cebolla encima del segundo
		var yt := y + 0.335
		if k == 0:
			_torno(s, Vector3.ZERO, [[yt, 0.5], [yt, 1.46], [yt + 0.03, 1.52], [yt + 0.13, 1.52], [yt + 0.16, 1.46], [yt + 0.16, 0.5]], Color(0.86, 0.13, 0.08), M.ESMALTE, 26, H_AZ)
		else:
			for c in [[0.55, 0.62], [-0.62, 0.5], [0.05, -0.72]]:
				for rr in [0.86, 0.62]:
					_aro(s, Vector3(c[0], yt + 0.02, c[1] * H_AZ), rr, 0.045, Color(0.93, 0.86, 0.95) if rr > 0.7 else Color(0.8, 0.55, 0.82), 20 if fino else 8)
	# salsa: una capa bajo el pan, que chorrea
	_torno(s, Vector3.ZERO, [[1.86, 0.5], [1.86, 1.4], [1.88, 1.5], [1.93, 1.53], [1.97, 1.48]], Color(0.98, 0.93, 0.78), M.ESMALTE, 26, H_AZ, func(a: float, _y: float) -> float: return 1.0 + 0.02 * sin(a * 9.0) + 0.015 * sin(a * 14.0))
	if fino:
		for k in 9:
			var a := k * 0.7 + 0.35 * sin(k * 3.0)
			var c := Vector3(cos(a) * 1.545, 1.9, sin(a) * 1.545 * H_AZ)
			var largo := 0.12 + 0.13 * absf(sin(k * 2.3))
			M.t(s, c + Vector3(0, 0.03, 0), c - Vector3(0, largo, 0), 0.05, 0.045, Color(0.98, 0.93, 0.78), 7, M.ESMALTE)
			M.bola(s, c - Vector3(0, largo, 0), Vector3(0.062, 0.075, 0.062), Color(0.98, 0.93, 0.78), 7, M.ESMALTE)
	# pan de arriba, brillante y tostado por la coronilla
	var cu := []
	for k in 13:
		var a := PI * 0.5 * k / 12.0
		cu.append([1.97 + sin(a) * 0.86, 1.62 * pow(cos(a), 0.72) if k < 12 else 0.02])
	_torno(s, Vector3.ZERO, [[1.9, 0.4], [1.9, 1.46], [1.93, 1.57], [1.97, 1.62]], Color(0.98, 0.84, 0.55), M.LISA, 30, H_AZ)
	_torno(s, Vector3.ZERO, cu, pan, M.ESMALTE, 30, H_AZ, Callable(), tostado)
	# sésamo
	var rn := RandomNumberGenerator.new()
	rn.seed = 5
	for k in 110 if fino else 0:
		var a := rn.randf() * TAU
		var q := rn.randf_range(0.18, 0.95)
		var an := PI * 0.5 * q
		var r := 1.62 * pow(cos(an), 0.72)
		if r < 0.92:
			continue
		var p := Vector3(cos(a) * r, 1.97 + sin(an) * 0.86, sin(a) * r * H_AZ)
		var n := Vector3(cos(a) * cos(an), sin(an) * 1.5, sin(a) * cos(an)).normalized()
		var x := n.cross(Vector3(rn.randf_range(-1, 1), rn.randf_range(-1, 1), rn.randf_range(-1, 1))).normalized()
		M.co(s, p + n * 0.012, x * 0.052, n * 0.018, x.cross(n) * 0.03, Color(1.0, 0.93, 0.74), M.LISA)
	# faros, pilotos y matrícula, colgados del bastidor
	for l in [-1.0, 1.0]:
		M.t(s, Vector3(l * 0.72, 0.72, 1.62), Vector3(l * 0.72, 0.72, 1.83), 0.17, 0.2, M.C_CROMO, 16, M.CROMO_C, M.CROMO_C)
		M.t(s, Vector3(l * 0.72, 0.72, 1.83), Vector3(l * 0.72, 0.72, 1.85), 0.165, 0.15, M.C_FARO, 16, M.FARO_R, M.FARO_R)
		M.t(s, Vector3(l * 0.78, 0.72, -1.66), Vector3(l * 0.78, 0.72, -1.79), 0.12, 0.11, M.C_ROJO, 12, M.PILOTO_R, M.PILOTO_R)
		# aletas pintadas sobre las ruedas
		for z in [1.42, -1.42]:
			M.t(s, Vector3(l * 0.7, 0.55, z * 0.8), Vector3(l * 1.4, 1.06, z), 0.05, 0.05, Color(0.2, 0.2, 0.22), 7, M.METAL)
			for k in 7:
				var a := PI * (0.04 + 0.92 * k / 7.0)
				var b := PI * (0.04 + 0.92 * (k + 1) / 7.0)
				var pa := Vector3(l * 1.44, 0.48 + sin(a) * 0.6, z + cos(a) * 0.6)
				var pb := Vector3(l * 1.44, 0.48 + sin(b) * 0.6, z + cos(b) * 0.6)
				M.co(s, (pa + pb) * 0.5, Vector3(0.2, 0, 0), (pb - pa) * 0.53, (pa + pb - Vector3(0, 0.96, z * 2.0)).normalized() * 0.02, M.PINTA, M.PANEL)
	M.b(s, Vector3(0, 0.62, 1.74), Vector3(1.0, 0.13, 0.1), M.C_CROMO, 0.02, 0.02, 0.03, false, M.CROMO_C)
	M.b(s, Vector3(0, 0.62, -1.74), Vector3(1.0, 0.13, 0.1), M.C_CROMO, 0.02, 0.02, 0.03, false, M.CROMO_C)
	s.cuad(Vector3(0.28, 0.5, -1.795), Vector3(-0.28, 0.5, -1.795), Vector3(-0.28, 0.65, -1.795), Vector3(0.28, 0.65, -1.795), Color.WHITE, M.matricula(5), Vector3(0, 0, -1))
	for l in [-1.0, 1.0]:
		M.t(s, Vector3(l * 0.42, 0.42, -1.5), Vector3(l * 0.42, 0.46, -1.95), 0.075, 0.085, M.C_CROMO, 12, M.CROMO_C, M.PLASTICO)
	info["radio"] = 0.48
	info["techo"] = 3.4
	info["alto_real"] = 3.9
	info["capo"] = 2.0
	info["bidones"] = Vector3(0, 1.1, -2.0)
	info["ruedas"] = [Vector3(1.43, 0.48, 1.42), Vector3(-1.43, 0.48, 1.42), Vector3(1.43, 0.48, -1.42), Vector3(-1.43, 0.48, -1.42)]
	info["escapes"] = [Vector3(0.42, 0.47, -2.0), Vector3(-0.42, 0.47, -2.0)]
	info["ancho_rueda"] = 0.36
	info["largo"] = 3.9
	info["ancho"] = 3.2


## Aro tumbado (toro) de radio R y grosor g
static func _aro(s: RefCounted, c: Vector3, R: float, g: float, col: Color, n := 20, k := M.LISA, az := 1.0) -> void:
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		M.t(s, c + Vector3(cos(a) * R, 0, sin(a) * R * az), c + Vector3(cos(b) * R, 0, sin(b) * R * az), g, g, col, 6, k)


## Corona de oro con su terciopelo y sus gemas (origen en el centro de la base)
static func _corona(s: RefCounted) -> void:
	var n := 8
	# terciopelo
	_torno(s, Vector3.ZERO, [[0.1, 0.76], [0.34, 0.78], [0.52, 0.66], [0.62, 0.4], [0.64, 0.02]], Color(0.55, 0.03, 0.08), M.LISA, 24, 1.0, Callable(), Color(0.8, 0.08, 0.14))
	# armiño
	_torno(s, Vector3.ZERO, [[-0.12, 0.8], [-0.1, 0.9], [0.0, 0.95], [0.1, 0.9], [0.12, 0.8]], Color(0.97, 0.96, 0.93), M.LISA, 24)
	for k in 18 if not s.simple else 0:
		var a := k * TAU / 18.0
		var y := 0.03 if k % 2 == 0 else -0.04
		M.co(s, Vector3(cos(a) * 0.945, y, sin(a) * 0.945), Vector3(-sin(a), 0, cos(a)) * 0.022, Vector3(0, 0.045, 0), Vector3(cos(a), 0, sin(a)) * 0.012, NEGRO, M.LISA)
	# banda y puntas
	_torno(s, Vector3.ZERO, [[0.1, 0.83], [0.11, 0.875], [0.16, 0.885], [0.17, 0.86], [0.33, 0.86], [0.34, 0.885], [0.39, 0.875], [0.4, 0.83]], ORO, M.CROMO_C, 32)
	for k in n:
		var a := (k + 0.5) * TAU / n
		var m := 8 if not s.simple else 4
		var ant: Array = []
		for j in m + 1:
			var u := float(j) / m * 2.0 - 1.0
			var b := a + u * TAU / n * 0.5
			var alto := 0.38 + 0.44 * pow(1.0 - absf(u), 1.35)
			var r0 := 0.86
			var r1 := 0.86 + (alto - 0.38) * 0.3
			ant.append([Vector3(cos(b) * r0, 0.36, sin(b) * r0), Vector3(cos(b) * r1, alto, sin(b) * r1), Vector3(cos(b), 0, sin(b))])
		for j in m:
			var p: Array = ant[j]
			var q: Array = ant[j + 1]
			var f: Vector3 = (p[2] + q[2]) * 0.5
			s.cuad(p[0], q[0], q[1], p[1], ORO, M.CROMO_C, f)
			s.cuad(p[0] - p[2] * 0.03, q[0] - q[2] * 0.03, q[1] - q[2] * 0.03, p[1] - p[2] * 0.03, ORO.darkened(0.25), M.CROMO_C, -f)
			s.cuad(p[1], q[1], q[1] - q[2] * 0.03, p[1] - p[2] * 0.03, ORO.lightened(0.2), M.CROMO_C, Vector3.UP)
		var pt := Vector3(cos(a) * 0.992, 0.86, sin(a) * 0.992)
		M.bola(s, pt, Vector3(0.075, 0.075, 0.075), Color(0.98, 0.96, 0.9), 10, M.ESMALTE)
		# gemas: una en cada punta y otra en la banda, con su engaste
		var gem: Color = [Color(1.0, 0.06, 0.12, 0.75), Color(0.05, 0.9, 0.35, 0.75), Color(0.1, 0.35, 1.0, 0.75), Color(0.75, 0.2, 1.0, 0.75)][k % 4]
		var gem2: Color = [Color(0.1, 0.35, 1.0, 0.75), Color(1.0, 0.06, 0.12, 0.75), Color(0.05, 0.9, 0.35, 0.75)][k % 3]
		_gema(s, Vector3(cos(a), 0.0, sin(a)), 0.905, 0.52, 0.1, gem)
		var b2 := k * TAU / n
		_gema(s, Vector3(cos(b2), 0.0, sin(b2)), 0.865, 0.25, 0.085, gem2)
	# dos arcos con la bola del mundo encima
	for k in 2:
		var d := Vector3(cos(k * PI * 0.5), 0, sin(k * PI * 0.5))
		var ant := d * 0.86 + Vector3(0, 0.38, 0)
		for j in 14:
			var a := PI * (j + 1) / 14.0
			var p := d * 0.86 * cos(a) + Vector3(0, 0.38 + sin(a) * 0.5 - 0.1 * exp(-pow(cos(a) * 5.0, 2.0)), 0)
			M.t(s, ant, p, 0.035, 0.035, ORO, 6, M.CROMO_C)
			if j % 2 == 0 and not s.simple:
				M.bola(s, p + Vector3(0, 0.03, 0), Vector3(0.036, 0.036, 0.036), Color(0.98, 0.96, 0.9), 6, M.ESMALTE)
			ant = p
	M.bola(s, Vector3(0, 0.88, 0), Vector3(0.12, 0.12, 0.12), ORO, 12, M.CROMO_C)
	_gema(s, Vector3(0, 0, 1), 0.115, 0.88, 0.05, Color(1.0, 0.06, 0.12, 0.75))
	M.b(s, Vector3(0, 1.08, 0), Vector3(0.045, 0.2, 0.045), ORO, 0, 0, 0, false, M.CROMO_C)
	M.b(s, Vector3(0, 1.09, 0), Vector3(0.15, 0.045, 0.045), ORO, 0, 0, 0, false, M.CROMO_C)


## Gema tallada mirando hacia d, con aro de oro
static func _gema(s: RefCounted, d: Vector3, r: float, y: float, t: float, col: Color) -> void:
	var c := d * r + Vector3(0, y, 0)
	var x := Vector3.UP.cross(d).normalized()
	var n := 8 if not s.simple else 5
	var dentro := col.lightened(0.45)
	dentro.a = col.a
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		var pa := x * cos(a) + Vector3.UP * sin(a)
		var pb := x * cos(b) + Vector3.UP * sin(b)
		var cc := col
		cc = Color(col.r * (0.6 + 0.4 * float(i % 2)), col.g * (0.6 + 0.4 * float(i % 2)), col.b * (0.6 + 0.4 * float(i % 2)), col.a)
		s.cuad(c + pa * t, c + pb * t, c + pb * t * 0.55 + d * t * 0.5, c + pa * t * 0.55 + d * t * 0.5, cc, M.LISA, d + (pa + pb) * 0.5)
		s.trian(c + d * t * 0.5, c + pa * t * 0.55 + d * t * 0.5, c + pb * t * 0.55 + d * t * 0.5, dentro, M.LISA, d)
		M.t(s, c + pa * t * 1.08, c + pb * t * 1.08, t * 0.17, t * 0.17, ORO, 5, M.CROMO_C)


const D_ROJO := Color(0.88, 0.07, 0.05)


## Diablillo gordo (origen entre los pies): barriga, cabeza con cuernos, perilla y rabo. Brazos y piernas van aparte
static func _diablo(s: RefCounted) -> void:
	var cl := Color(0.98, 0.42, 0.28)
	M.bola(s, Vector3(0, 0.36, 0), Vector3(0.29, 0.27, 0.26), D_ROJO, 14, M.LISA)
	M.bola(s, Vector3(0, 0.33, 0.09), Vector3(0.22, 0.2, 0.195), cl, 12, M.LISA)
	M.bola(s, Vector3(0, 0.3, 0.283), Vector3(0.018, 0.022, 0.01), Color(0.4, 0.03, 0.03), 5, M.LISA)
	for l in [-1.0, 1.0]:
		M.bola(s, Vector3(l * 0.12, 0.47, 0.17), Vector3(0.085, 0.07, 0.07), D_ROJO.lightened(0.1), 8, M.LISA)
		M.bola(s, Vector3(l * 0.115, 0.25, -0.17), Vector3(0.13, 0.12, 0.12), D_ROJO, 8, M.LISA)
	# cabeza, papada, orejas y mofletes
	M.bola(s, Vector3(0, 0.6, 0.04), Vector3(0.17, 0.08, 0.15), D_ROJO, 10, M.LISA)
	M.bola(s, Vector3(0, 0.75, 0.02), Vector3(0.2, 0.185, 0.185), D_ROJO, 14, M.LISA)
	for l in [-1.0, 1.0]:
		M.bola(s, Vector3(l * 0.11, 0.69, 0.13), Vector3(0.075, 0.065, 0.06), D_ROJO.lightened(0.16), 8, M.LISA)
		_cono(s, Vector3(l * 0.17, 0.77, 0.0), Vector3(l * 0.33, 0.86, -0.03), 0.055, D_ROJO)
		# cuernos en dos tramos
		M.t(s, Vector3(l * 0.1, 0.89, 0.03), Vector3(l * 0.17, 1.0, 0.03), 0.05, 0.035, Color(0.96, 0.9, 0.72), 7, M.LISA)
		_cono(s, Vector3(l * 0.168, 0.995, 0.03), Vector3(l * 0.15, 1.13, 0.05), 0.036, Color(0.96, 0.9, 0.72))
		# ojos amarillos con mala idea
		M.bola(s, Vector3(l * 0.075, 0.79, 0.165), Vector3(0.05, 0.052, 0.035), Color(1.0, 0.95, 0.45), 8, M.LISA)
		M.bola(s, Vector3(l * 0.066, 0.785, 0.196), Vector3(0.018, 0.028, 0.012), NEGRO, 6, M.LISA)
		M.co(s, Vector3(l * 0.08, 0.845, 0.185), Vector3(0.055, -l * 0.022, 0), Vector3(l * 0.004, 0.012, 0), Vector3(0, 0, 0.018), NEGRO, M.LISA)
	M.bola(s, Vector3(0, 0.735, 0.21), Vector3(0.035, 0.03, 0.04), D_ROJO.lightened(0.1), 7, M.LISA)
	# sonrisa con colmillos y perilla
	for k in 6:
		var u := (k - 2.5) / 2.5
		M.b(s, Vector3(u * 0.085, 0.655 + u * u * 0.03, 0.178 - absf(u) * 0.03), Vector3(0.032, 0.035, 0.02), Color(0.25, 0.01, 0.02))
		M.b(s, Vector3(u * 0.082, 0.664 + u * u * 0.03, 0.186 - absf(u) * 0.03), Vector3(0.022, 0.02 if k != 1 and k != 4 else 0.036, 0.014), Color(1, 1, 0.94))
	_cono(s, Vector3(0, 0.6, 0.16), Vector3(0, 0.49, 0.22), 0.035, NEGRO)
	# rabo con su punta de flecha
	var an := Vector3(0, 0.22, -0.24)
	for q in [Vector3(0.04, 0.2, -0.36), Vector3(0.1, 0.27, -0.45), Vector3(0.12, 0.4, -0.47), Vector3(0.06, 0.52, -0.46)]:
		M.t(s, an, q, 0.022, 0.02, D_ROJO, 6, M.LISA)
		an = q
	s.trian(an + Vector3(0.0, 0.15, 0), an + Vector3(-0.075, -0.01, 0), an + Vector3(0.075, -0.01, 0), D_ROJO.darkened(0.2), M.LISA, Vector3(0, 0, -1))
	s.trian(an + Vector3(0.0, 0.15, 0), an + Vector3(-0.075, -0.01, 0), an + Vector3(0.075, -0.01, 0), D_ROJO.darkened(0.2), M.LISA, Vector3(0, 0, 1))


## Brazo que cuelga del hombro hacia arriba (baila con las manos en alto); con = 1 lleva tridente
static func _brazo_d(s: RefCounted, l: float, con: bool) -> void:
	M.t(s, Vector3.ZERO, Vector3(l * 0.12, 0.13, 0.02), 0.062, 0.05, D_ROJO, 8, M.LISA)
	M.bola(s, Vector3.ZERO, Vector3(0.068, 0.068, 0.068), D_ROJO, 8, M.LISA)
	M.bola(s, Vector3(l * 0.12, 0.13, 0.02), Vector3(0.05, 0.05, 0.05), D_ROJO, 7, M.LISA)
	M.t(s, Vector3(l * 0.12, 0.13, 0.02), Vector3(l * 0.1, 0.29, 0.06), 0.05, 0.04, D_ROJO, 8, M.LISA)
	var m := Vector3(l * 0.1, 0.32, 0.065)
	M.bola(s, m, Vector3(0.056, 0.056, 0.056), D_ROJO.lightened(0.1), 8, M.LISA)
	if con:
		var a := m + Vector3(0, -0.42, 0)
		var b := m + Vector3(0, 0.3, 0)
		M.t(s, a, b, 0.017, 0.017, Color(0.35, 0.22, 0.12), 6, M.LISA)
		M.t(s, b + Vector3(-0.09, 0, 0), b + Vector3(0.09, 0, 0), 0.017, 0.017, ORO, 6, M.CROMO_C)
		for x in [-0.09, 0.0, 0.09]:
			M.t(s, b + Vector3(x, 0, 0), b + Vector3(x, 0.13, 0), 0.016, 0.013, ORO, 6, M.CROMO_C)
			_cono(s, b + Vector3(x, 0.12, 0), b + Vector3(x, 0.2, 0), 0.03, ORO, 5)
	else:
		for k in 3:
			M.t(s, m, m + Vector3((k - 1) * 0.045 + l * 0.01, 0.075, 0.01), 0.018, 0.012, D_ROJO.lightened(0.1), 5, M.LISA)


static func _piernas_d(s: RefCounted) -> void:
	for l in [-1.0, 1.0]:
		M.t(s, Vector3(l * 0.13, 0.2, 0), Vector3(l * 0.15, 0.06, 0.01), 0.085, 0.06, D_ROJO, 8, M.LISA)
		M.t(s, Vector3(l * 0.15, 0.075, 0.02), Vector3(l * 0.15, 0.0, 0.03), 0.06, 0.082, Color(0.12, 0.07, 0.06), 8, M.LISA, M.LISA)


# ------------------------------------------------------------------ barco pirata

const P_L := 4.6                    # media eslora
const P_QUILLA := 0.12
const P_CUB := 1.72                 # cubierta principal
const P_ALC := 2.75                 # alcázar (popa)
const P_PORTAS := [1.75, 0.65, -0.45, -1.55]
const MAD := Color(0.86, 0.72, 0.58)


## Medio ancho del casco a la altura relativa u (0 quilla, 1 borda)
static func _man(z: float, u: float) -> float:
	var w := 1.62
	if z > 0.6:
		w *= 1.0 - pow((z - 0.6) / (P_L - 0.6), 2.3) * 0.97
	elif z < -1.5:
		w *= 1.0 - 0.24 * pow((-1.5 - z) / (P_L - 1.5), 1.6)
	var panza := 0.34 + 0.66 * pow(clampf(u, 0.0, 1.0), 0.48)
	if u > 0.62:
		panza -= (u - 0.62) * 0.26
	return w * panza


static func _bor(z: float) -> float:
	var b := 2.12 + 0.05 * z * z * 0.3
	b = lerpf(b, 3.28, smoothstep(-1.75, -2.05, z))
	if z > 2.6:
		b += (z - 2.6) * 0.24
	return b


## Lo que se adelanta la roda (arriba más que abajo) y se inclina el espejo de popa
static func _zz(z: float, u: float) -> float:
	return z + (0.85 * u if z > 0.0 else -0.42 * u) * pow(absf(z) / P_L, 4.0)


static func _pcas(z: float, u: float, l: float) -> Vector3:
	return Vector3(_man(z, u) * l, lerpf(P_QUILLA, _bor(z), u), _zz(z, u))


static func _tono(i: int, j: int) -> float:
	return 0.78 + 0.34 * fposmod(sin(i * 12.9898 + j * 78.233) * 43758.5, 1.0)


static func _pirata(s: RefCounted, info: Dictionary) -> void:
	var fino: bool = not s.simple
	var n := 22 if fino else 9
	var tracas := 11 if fino else 4
	for l in [-1.0, 1.0]:
		for j in tracas:
			var u0 := float(j) / tracas
			var u1 := float(j + 1) / tracas
			for i in n:
				var z0 := lerpf(-P_L, P_L, float(i) / n)
				var z1 := lerpf(-P_L, P_L, float(i + 1) / n)
				var a := _pcas(z0, u0, l)
				var b := _pcas(z1, u0, l)
				var c := _pcas(z1, u1, l)
				var d := _pcas(z0, u1, l)
				var f := (b - a).cross(d - a).normalized()
				if f.x * l < 0.0:
					f = -f
				# una franja del color del jugador a la altura de los cañones; lo demás, tablas con su veta
				var franja := (j == 6 or j == 7) if fino else j == 2
				var col: Color = M.PINTA if franja else Color(MAD.r, MAD.g, MAD.b) * _tono(i / 2, j) * (0.62 if j < 3 else 1.0)
				if not franja:
					col.a = 1.0
				s.cuad(a, b, c, d, col, M.PANEL if franja else Rect2(6.04 + 0.4 * (i % 4), 4.05 + 0.4 * ((i / 2 + j * 3) % 5), 0.46, 0.31), f)
				if fino:
					var e := (d - a).normalized() * 0.018
					s.cuad(d - e + f * 0.004, c - e + f * 0.004, c + e * 0.3 + f * 0.004, d + e * 0.3 + f * 0.004, Color(0.1, 0.06, 0.04), M.PLASTICO, f)
		# cintones de madera oscura y borda dorada
		for q in [[0.5, 0.06, Color(0.34, 0.2, 0.12)], [0.75, 0.055, Color(0.34, 0.2, 0.12)], [1.0, 0.075, ORO]]:
			var ant := Vector3.INF
			for i in n + 1:
				var z := lerpf(-P_L, P_L, float(i) / n)
				var p := _pcas(z, q[0], l)
				if ant != Vector3.INF:
					M.t(s, ant, p, q[1], q[1], q[2], 6, M.CROMO_C if q[0] == 1.0 else MA)
				ant = p
		# portas abiertas de los cuatro cañones
		for z: float in P_PORTAS:
			var u := (1.5 - P_QUILLA) / (_bor(z) - P_QUILLA)
			var c := _pcas(z, u, l)
			var x = l * (absf(c.x) + 0.012)
			s.cuad(Vector3(x, 1.24, z - 0.27), Vector3(x, 1.24, z + 0.27), Vector3(x, 1.78, z + 0.27), Vector3(x, 1.78, z - 0.27), Color(0.03, 0.02, 0.02), M.PLASTICO, Vector3(l, 0, 0))
			for e in [[Vector3(x, 1.21, z), Vector3(0.05, 0.06, 0.66)], [Vector3(x, 1.81, z), Vector3(0.05, 0.06, 0.66)], [Vector3(x, 1.51, z - 0.3), Vector3(0.05, 0.6, 0.06)], [Vector3(x, 1.51, z + 0.3), Vector3(0.05, 0.6, 0.06)]]:
				M.b(s, e[0], e[1], ORO, 0, 0, 0, false, M.CROMO_C)
			M.co(s, Vector3(x + l * 0.24, 2.03, z), Vector3(l * 0.25, 0.2, 0), Vector3(-l * 0.02, 0.025, 0), Vector3(0, 0, 0.27), Color(0.6, 0.08, 0.06), M.LISA)
	# quilla, roda y codaste
	for q in [[Vector3(0, 0.1, -P_L + 0.1), Vector3(0, 0.1, P_L - 0.9)], [Vector3(0, 0.1, P_L - 0.9), Vector3(0, 0.7, P_L - 0.05)], [Vector3(0, 0.7, P_L - 0.05), Vector3(0, _bor(P_L) + 0.12, P_L + 0.88)]]:
		M.t(s, q[0], q[1], 0.11, 0.11, Color(0.34, 0.2, 0.12), 7, MA)
	# espejo de popa con su galería de ventanas encendidas
	var filas := 8 if fino else 4
	for j in filas:
		var u0 := float(j) / filas
		var u1 := float(j + 1) / filas
		var a := _pcas(-P_L, u0, 1.0)
		var b := _pcas(-P_L, u1, 1.0)
		var cp := Color(MAD.r, MAD.g, MAD.b) * _tono(j, 40) * (0.7 if j < 3 else 1.0)
		cp.a = 1.0
		s.cuad(a, Vector3(-a.x, a.y, a.z), Vector3(-b.x, b.y, b.z), b, cp, MA, Vector3(0, -0.1, -1))
	var zp := -P_L - 0.36
	for k in 4:
		var x := (k - 1.5) * 0.46
		M.b(s, Vector3(x, 2.35, zp - 0.05), Vector3(0.36, 0.52, 0.08), ORO, 0, 0, 0, false, M.CROMO_C)
		s.cuad(Vector3(x + 0.13, 2.14, zp - 0.1), Vector3(x - 0.13, 2.14, zp - 0.1), Vector3(x - 0.13, 2.56, zp - 0.1), Vector3(x + 0.13, 2.56, zp - 0.1), Color(1.0, 0.72, 0.28, 0.75), M.LISA, Vector3(0, 0, -1))
		M.b(s, Vector3(x, 2.35, zp - 0.105), Vector3(0.03, 0.42, 0.02), ORO)
		M.b(s, Vector3(x, 2.38, zp - 0.105), Vector3(0.26, 0.03, 0.02), ORO)
	for y in [2.0, 2.74]:
		M.b(s, Vector3(0, y, zp - 0.06), Vector3(2.15, 0.09, 0.16), ORO, 0, 0, 0, false, M.CROMO_C)
	# calavera dorada en la popa y farol
	_calavera(s, Vector3(0, 3.02, zp - 0.02), Vector3(-1, 0, 0), Vector3.UP, 0.34, ORO, NEGRO, M.CROMO_C)
	M.t(s, Vector3(0, 3.25, -P_L - 0.3), Vector3(0, 3.95, -P_L - 0.55), 0.035, 0.035, NEGRO, 6)
	M.t(s, Vector3(0, 3.95, -P_L - 0.55), Vector3(0, 4.3, -P_L - 0.55), 0.17, 0.2, Color(1.0, 0.7, 0.25, 0.75), 8, M.LISA)
	_cono(s, Vector3(0, 4.3, -P_L - 0.55), Vector3(0, 4.55, -P_L - 0.55), 0.24, ORO, 8)
	M.t(s, Vector3(0, 3.92, -P_L - 0.55), Vector3(0, 3.96, -P_L - 0.55), 0.21, 0.21, ORO, 8, M.CROMO_C, M.CROMO_C)
	# timón de pala
	M.b(s, Vector3(0, 0.95, -P_L - 0.32), Vector3(0.12, 1.7, 0.55), Color(0.5, 0.33, 0.2), 0, 0, 0, false, MA)
	# cubiertas de tablones
	for q in [[P_CUB, -2.0, 4.25, 0.9], [P_ALC, -P_L - 0.2, -1.95, 0.9]]:
		var tab := 9 if fino else 3
		var m := 10 if fino else 4
		for i in m:
			var za := lerpf(q[1], q[2], float(i) / m)
			var zb := lerpf(q[1], q[2], float(i + 1) / m)
			var ua := (float(q[0]) - P_QUILLA) / (_bor(clampf(za, -P_L, P_L)) - P_QUILLA)
			var ub := (float(q[0]) - P_QUILLA) / (_bor(clampf(zb, -P_L, P_L)) - P_QUILLA)
			var wa := _man(clampf(za, -P_L, P_L), ua)
			var wb := _man(clampf(zb, -P_L, P_L), ub)
			for k in tab:
				var x0 := float(k) / tab * 2.0 - 1.0
				var x1 := float(k + 1) / tab * 2.0 - 1.0
				var cc := Color(0.95, 0.8, 0.6) * _tono(k, i / 3 + 7)
				cc.a = 1.0
				s.cuad(Vector3(x0 * wa, q[0], za), Vector3(x1 * wa, q[0], za), Vector3(x1 * wb, q[0], zb), Vector3(x0 * wb, q[0], zb), cc, Rect2(6.04, 4.05 + 0.4 * (k % 5), 1.92, 0.31), Vector3.UP)
	# por dentro de la borda
	for l in [-1.0, 1.0]:
		for i in n:
			var z0 := lerpf(-P_L, P_L, float(i) / n)
			var z1 := lerpf(-P_L, P_L, float(i + 1) / n)
			var y0 := P_ALC if (z0 + z1) * 0.5 < -1.95 else P_CUB
			var a := _pcas(z0, 1.0, l)
			var b := _pcas(z1, 1.0, l)
			s.cuad(Vector3(a.x - l * 0.04, y0, a.z), Vector3(b.x - l * 0.04, y0, b.z), b - Vector3(l * 0.04, 0, 0), a - Vector3(l * 0.04, 0, 0), Color(0.62, 0.42, 0.27), MA, Vector3(-l, 0, 0))
	# frente del alcázar: puertas, ventanas y escalera
	var wa2 := _man(-1.95, 0.7)
	s.cuad(Vector3(-wa2, P_CUB, -1.95), Vector3(wa2, P_CUB, -1.95), Vector3(wa2, P_ALC, -1.95), Vector3(-wa2, P_ALC, -1.95), Color(0.72, 0.5, 0.33), MA, Vector3(0, 0, 1))
	M.b(s, Vector3(0, P_CUB + 0.42, -1.93), Vector3(0.62, 0.84, 0.05), Color(0.36, 0.2, 0.12), 0, 0, 0, false, MA)
	for l in [-1.0, 1.0]:
		M.b(s, Vector3(l * 0.62, P_CUB + 0.55, -1.93), Vector3(0.3, 0.36, 0.05), ORO, 0, 0, 0, false, M.CROMO_C)
		M.b(s, Vector3(l * 0.62, P_CUB + 0.55, -1.91), Vector3(0.22, 0.28, 0.05), Color(1.0, 0.72, 0.28, 0.75))
		for k in 5:
			M.b(s, Vector3(l * 1.12, P_CUB + 0.1 + k * 0.21, -1.35 - k * 0.13), Vector3(0.42, 0.05, 0.16), Color(0.8, 0.6, 0.4), 0, 0, 0, false, MA)
	M.b(s, Vector3(0, P_ALC + 0.03, -1.95), Vector3(wa2 * 2.0, 0.1, 0.12), ORO, 0, 0, 0, false, M.CROMO_C)
	for k in 9 if fino else 0:
		var x := (k - 4) * wa2 / 4.4
		if absf(x) < 1.2:
			M.t(s, Vector3(x, P_ALC, -1.97), Vector3(x, P_ALC + 0.4, -1.97), 0.035, 0.03, Color(0.5, 0.3, 0.18), 6, MA)
	M.b(s, Vector3(0, P_ALC + 0.42, -1.97), Vector3(2.3, 0.07, 0.1), Color(0.5, 0.3, 0.18), 0, 0, 0, false, MA)
	# escotilla con reja, barriles, cofre del tesoro y balas
	M.b(s, Vector3(0, P_CUB + 0.08, 1.35), Vector3(0.9, 0.16, 0.9), Color(0.5, 0.33, 0.2), 0, 0, 0, false, MA)
	s.cuad(Vector3(-0.38, P_CUB + 0.165, 0.97), Vector3(0.38, P_CUB + 0.165, 0.97), Vector3(0.38, P_CUB + 0.165, 1.73), Vector3(-0.38, P_CUB + 0.165, 1.73), Color(0.5, 0.4, 0.3), M.PANAL, Vector3.UP)
	for q in [[0.95, -1.3], [1.0, -0.8], [-0.95, 2.2]]:
		_barril(s, Vector3(q[0], P_CUB, q[1]), 0.24, 0.58)
	_cofre(s, Vector3(-0.85, P_CUB, -1.35))
	for k in 6:
		M.bola(s, Vector3(-0.95 + (k % 3) * 0.16, P_CUB + 0.08 + (0.13 if k > 3 else 0.0), 0.2 + (k / 3) * 0.1), Vector3(0.085, 0.085, 0.085), Color(0.13, 0.13, 0.15), 8, M.METAL)
	# mástiles, vergas, cofas y jarcias
	for q in MASTILES:
		var z: float = q[0]
		var yb: float = q[1]
		var yt: float = q[2]
		M.t(s, Vector3(0, yb, z), Vector3(0, yt, z - 0.12), 0.13, 0.055, Color(0.72, 0.5, 0.32), 9, MA)
		for v in q[3]:
			M.t(s, Vector3(-float(v[1]), v[0], z + 0.16), Vector3(float(v[1]), v[0], z + 0.16), 0.05, 0.05, Color(0.5, 0.32, 0.2), 7, MA)
		var yc: float = q[4]
		M.t(s, Vector3(0, yc, z), Vector3(0, yc + 0.07, z), 0.34, 0.44, Color(0.62, 0.42, 0.27), 12, MA, MA)
		for k in 8 if fino else 0:
			var a := k * TAU / 8.0
			M.t(s, Vector3(cos(a) * 0.42, yc + 0.06, z + sin(a) * 0.42), Vector3(cos(a) * 0.45, yc + 0.36, z + sin(a) * 0.45), 0.018, 0.018, Color(0.5, 0.32, 0.2), 4, MA)
		if fino:
			_aro(s, Vector3(0, yc + 0.36, z), 0.45, 0.022, Color(0.5, 0.32, 0.2), 12, MA)
			# obenques con sus flechastes
			for l in [-1.0, 1.0]:
				var arr := Vector3(l * 0.08, yc + 0.02, z)
				var pies: Array = []
				for k in 4:
					var zp2 := z - 0.62 + k * 0.4
					var pie := _pcas(clampf(zp2, -P_L, P_L), 1.0, l)
					pies.append(pie)
					M.t(s, pie, arr, 0.013, 0.01, Color(0.16, 0.12, 0.09), 4, M.PLASTICO)
				for k in 8:
					var u := (k + 1) / 10.0
					M.t(s, (pies[0] as Vector3).lerp(arr, u), (pies[3] as Vector3).lerp(arr, u), 0.009, 0.009, Color(0.16, 0.12, 0.09), 3, M.PLASTICO)
	# bauprés, estay y mascarón: una cabeza de dragón dorada
	M.t(s, Vector3(0, 2.2, 3.9), Vector3(0, 3.55, 6.9), 0.11, 0.05, Color(0.72, 0.5, 0.32), 8, MA)
	M.t(s, Vector3(0, 3.5, 6.8), Vector3(0, 6.3, 2.75), 0.013, 0.013, Color(0.16, 0.12, 0.09), 4, M.PLASTICO)
	M.t(s, Vector3(0, 6.35, 2.75), Vector3(0, 7.7, 0.1), 0.013, 0.013, Color(0.16, 0.12, 0.09), 4, M.PLASTICO)
	M.t(s, Vector3(0, 7.6, 0.05), Vector3(0, 5.5, -2.85), 0.013, 0.013, Color(0.16, 0.12, 0.09), 4, M.PLASTICO)
	_dragon(s, Vector3(0, 2.0, 5.35))
	# ancla a babor y a estribor
	for l in [-1.0, 1.0]:
		var c := Vector3(l * 1.02, 2.0, 3.55)
		M.t(s, c, c - Vector3(0, 0.85, 0), 0.045, 0.045, NEGRO, 6, M.METAL)
		M.t(s, c - Vector3(0, 0.12, 0.24), c - Vector3(0, 0.12, -0.24), 0.04, 0.04, Color(0.4, 0.26, 0.16), 6, MA)
		for q in [-1.0, 1.0]:
			M.t(s, c - Vector3(0, 0.85, 0), c - Vector3(0, 0.62, q * 0.36), 0.05, 0.03, NEGRO, 6, M.METAL)
	_capitan(s, Vector3(0, P_ALC, -3.35))
	info["radio"] = 0.6
	info["techo"] = 3.6
	info["alto_real"] = 7.9
	info["capo"] = 2.4
	info["ruedas"] = [Vector3(1.2, 0.6, 3.2), Vector3(-1.2, 0.6, 3.2), Vector3(1.2, 0.6, -3.2), Vector3(-1.2, 0.6, -3.2)]
	info["escapes"] = []
	info["ancho_rueda"] = 0.3
	info["largo"] = 9.6
	info["ancho"] = 3.4
	info["ruedas_visibles"] = false
	info["orugas_propias"] = true


# [z, pie, punta, [[altura de la verga, medio largo]…], altura de la cofa]
const MASTILES := [[0.1, 1.7, 7.9, [[6.95, 1.35], [4.95, 1.85]], 5.15], [2.75, 1.7, 6.6, [[5.9, 1.1], [4.3, 1.5]], 4.45], [-2.85, 2.7, 5.9, [[5.35, 1.05]], 4.0]]


static func _barril(s: RefCounted, c: Vector3, r: float, h: float) -> void:
	var col := Color(0.66, 0.42, 0.25)
	M.t(s, c, c + Vector3(0, h * 0.5, 0), r * 0.82, r, col, 12, MA)
	M.t(s, c + Vector3(0, h * 0.5, 0), c + Vector3(0, h, 0), r, r * 0.82, col, 12, MA, MA)
	for u in [0.16, 0.84]:
		M.t(s, c + Vector3(0, h * u - 0.025, 0), c + Vector3(0, h * u + 0.025, 0), r * 0.93, r * 0.93, Color(0.25, 0.25, 0.27), 12, M.METAL)


static func _cofre(s: RefCounted, c: Vector3) -> void:
	M.b(s, c + Vector3(0, 0.16, 0), Vector3(0.62, 0.32, 0.42), Color(0.55, 0.32, 0.18), 0, 0, 0, false, MA)
	M.co(s, c + Vector3(0, 0.5, -0.23), Vector3(0.31, 0, 0), Vector3(0, 0.18, -0.06), Vector3(0, 0.02, 0.03), Color(0.55, 0.32, 0.18), MA)
	for x in [-0.27, 0.0, 0.27]:
		M.b(s, c + Vector3(x, 0.17, 0), Vector3(0.05, 0.34, 0.44), ORO, 0, 0, 0, false, M.CROMO_C)
	for k in 26 if not s.simple else 6:
		var a := k * 2.4
		var r := 0.22 * sqrt(k / 26.0)
		M.bola(s, c + Vector3(cos(a) * r * 1.2, 0.36 + 0.07 * (1.0 - r / 0.22), sin(a) * r * 0.8), Vector3(0.045, 0.02, 0.045), ORO, 6, M.CROMO_C)
	M.bola(s, c + Vector3(0.12, 0.45, 0.05), Vector3(0.05, 0.05, 0.05), Color(1.0, 0.1, 0.15, 0.75), 6, M.LISA)
	M.bola(s, c + Vector3(-0.1, 0.44, 0.08), Vector3(0.045, 0.045, 0.045), Color(0.1, 0.9, 0.4, 0.75), 6, M.LISA)


## Calavera con dos huesos, plana con algo de relieve. x, y = sus ejes; alto = tamaño
static func _calavera(s: RefCounted, c: Vector3, x: Vector3, y: Vector3, t: float, col: Color, hueco: Color, k := M.LISA) -> void:
	var n := x.cross(y).normalized()
	var disco := func(p: Vector2, r: Vector2, h: float, cc: Color) -> void:
		var o := c + x * p.x * t + y * p.y * t + n * h * t
		for i in 14:
			var a := TAU * i / 14.0
			var b := TAU * (i + 1) / 14.0
			s.trian(o, o + x * cos(a) * r.x * t + y * sin(a) * r.y * t, o + x * cos(b) * r.x * t + y * sin(b) * r.y * t, cc, k, n)
	# huesos cruzados
	for l in [-1.0, 1.0]:
		var d = (x * l + y * 0.62).normalized()
		var a = c - d * t * 0.95 - y * t * 0.35 + n * 0.02 * t
		var b = c + d * t * 0.95 - y * t * 0.35 + n * 0.02 * t
		var g = d.cross(n) * t * 0.08
		for m in 8:
			var p0 = a.lerp(b, m / 8.0)
			var p1 = a.lerp(b, (m + 1) / 8.0)
			s.cuad(p0 - g, p0 + g, p1 + g, p1 - g, col, k, n)
		for q: Vector3 in [a, b]:
			for m in [-1.0, 1.0]:
				var o = q + g * float(m) * 1.25
				var rel = o - c
				disco.call(Vector2(rel.dot(x) / t, rel.dot(y) / t), Vector2(0.115, 0.115), 0.022, col)
	disco.call(Vector2(0, 0.12), Vector2(0.5, 0.46), 0.05, col)
	var q0 := c + n * 0.055 * t
	s.cuad(q0 + (x * -0.27 + y * -0.2) * t, q0 + (x * 0.27 + y * -0.2) * t, q0 + (x * 0.22 + y * -0.52) * t, q0 + (x * -0.22 + y * -0.52) * t, col, k, n)
	for l in [-1.0, 1.0]:
		disco.call(Vector2(l * 0.2, 0.05), Vector2(0.135, 0.15), 0.065, hueco)
	var q1 := c + n * 0.065 * t
	s.trian(q1 + (y * -0.08) * t, q1 + (x * -0.07 + y * -0.22) * t, q1 + (x * 0.07 + y * -0.22) * t, hueco, k, n)
	for u in [-0.11, 0.0, 0.11]:
		s.cuad(q1 + (x * (u - 0.012) + y * -0.34) * t, q1 + (x * (u + 0.012) + y * -0.34) * t, q1 + (x * (u + 0.012) + y * -0.52) * t, q1 + (x * (u - 0.012) + y * -0.52) * t, hueco, k, n)


## Mascarón: cabeza de dragón tallada y dorada
static func _dragon(s: RefCounted, c: Vector3) -> void:
	var cuello := [c + Vector3(0, -0.6, -0.55), c + Vector3(0, -0.1, -0.1), c + Vector3(0, 0.4, 0.02), c + Vector3(0, 0.68, 0.2)]
	for i in 3:
		M.t(s, cuello[i], cuello[i + 1], 0.26 - i * 0.04, 0.22 - i * 0.04, ORO, 9, M.CROMO_C)
		M.bola(s, cuello[i + 1], Vector3(0.21 - i * 0.03, 0.21 - i * 0.03, 0.21 - i * 0.03), ORO, 9, M.CROMO_C)
	var h := c + Vector3(0, 0.78, 0.32)
	M.bola(s, h, Vector3(0.19, 0.17, 0.25), ORO, 10, M.CROMO_C)
	M.b(s, h + Vector3(0, 0.0, 0.32), Vector3(0.2, 0.12, 0.36), ORO, 0.05, 0.0, 0.03, false, M.CROMO_C)
	M.co(s, h + Vector3(0, -0.17, 0.24), Vector3(0.085, 0, 0), Vector3(0, 0.035, 0.01), Vector3(0, -0.06, 0.2), ORO.darkened(0.2), M.CROMO_C)
	M.b(s, h + Vector3(0, -0.08, 0.26), Vector3(0.14, 0.05, 0.3), Color(0.6, 0.05, 0.05))
	for l in [-1.0, 1.0]:
		_cono(s, h + Vector3(l * 0.1, 0.1, -0.12), h + Vector3(l * 0.2, 0.42, -0.42), 0.055, ORO, 6)
		M.bola(s, h + Vector3(l * 0.13, 0.08, 0.12), Vector3(0.045, 0.05, 0.05), Color(1.0, 0.1, 0.1, 0.75), 7, M.LISA)
		for k in 3:
			_cono(s, h + Vector3(l * 0.085, -0.05, 0.22 + k * 0.1), h + Vector3(l * 0.085, -0.13, 0.23 + k * 0.1), 0.02, Color(1, 1, 0.92), 4)
	for k in 4:
		_cono(s, (cuello[0] as Vector3).lerp(cuello[3], (k + 1) / 4.5) + Vector3(0, 0.05, -0.12), (cuello[0] as Vector3).lerp(cuello[3], (k + 1) / 4.5) + Vector3(0, 0.2, -0.36), 0.07, ORO.darkened(0.15), 4)


## El capitán al timón: casaca roja, tricornio, barba y garfio
static func _capitan(s: RefCounted, c: Vector3) -> void:
	var rojo := Color(0.58, 0.07, 0.07)
	var piel := Color(0.9, 0.66, 0.5)
	for l in [-1.0, 1.0]:
		M.t(s, c + Vector3(l * 0.12, 0, 0), c + Vector3(l * 0.12, 0.42, 0), 0.1, 0.09, NEGRO, 8, M.CUERO)
		M.b(s, c + Vector3(l * 0.12, 0.05, 0.07), Vector3(0.15, 0.1, 0.3), NEGRO, 0.04, 0, 0.02, false, M.CUERO)
		M.t(s, c + Vector3(l * 0.12, 0.42, 0), c + Vector3(l * 0.1, 0.8, 0), 0.105, 0.12, Color(0.86, 0.82, 0.72), 8, M.LISA)
	_torno(s, c, [[0.42, 0.33], [0.7, 0.26], [0.95, 0.23], [1.3, 0.27], [1.42, 0.17], [1.46, 0.08]], rojo, M.LISA, 12)
	M.b(s, c + Vector3(0, 1.12, 0.2), Vector3(0.2, 0.55, 0.14), Color(0.93, 0.9, 0.82), 0, 0, 0.03)
	_torno(s, c, [[0.88, 0.25], [0.88, 0.27], [0.98, 0.265], [0.98, 0.24]], Color(0.2, 0.12, 0.07), M.CUERO, 12)
	M.b(s, c + Vector3(0, 0.93, 0.27), Vector3(0.12, 0.1, 0.03), ORO, 0, 0, 0, false, M.CROMO_C)
	# brazos: uno al timón y el otro con el garfio
	for q in [[1.0, Vector3(0.36, 1.12, 0.22), Vector3(0.24, 1.08, 0.52)], [-1.0, Vector3(-0.42, 1.1, 0.12), Vector3(-0.42, 1.32, 0.4)]]:
		var h := c + Vector3(float(q[0]) * 0.27, 1.34, 0)
		M.bola(s, h, Vector3(0.11, 0.1, 0.1), rojo, 8, M.LISA)
		M.t(s, h, c + (q[1] as Vector3), 0.09, 0.08, rojo, 8, M.LISA)
		M.bola(s, c + (q[1] as Vector3), Vector3(0.082, 0.082, 0.082), rojo, 8, M.LISA)
		M.t(s, c + (q[1] as Vector3), c + (q[2] as Vector3), 0.08, 0.075, rojo, 8, M.LISA)
		var m := c + (q[2] as Vector3)
		var dm := ((q[2] as Vector3) - (q[1] as Vector3)).normalized()
		M.t(s, m, m + dm * 0.07, 0.092, 0.092, ORO, 8, M.CROMO_C, M.CROMO_C)
		if float(q[0]) > 0.0:
			M.bola(s, m + dm * 0.11, Vector3(0.065, 0.065, 0.065), piel, 8, M.LISA)
		else:
			M.t(s, m + dm * 0.06, m + dm * 0.16, 0.05, 0.02, M.C_CROMO, 7, M.CROMO_C)
			var an := m + dm * 0.16
			for k in 6:
				var a := PI * 1.25 * (k + 1) / 6.0
				var p := m + dm * (0.16 + sin(a) * 0.1) + Vector3(0, 0, 0) + Vector3(0.08 * (1.0 - cos(a)), 0, 0)
				M.t(s, an, p, 0.017, 0.015, M.C_CROMO, 5, M.CROMO_C)
				an = p
	# cabeza
	M.bola(s, c + Vector3(0, 1.62, 0.02), Vector3(0.14, 0.17, 0.15), piel, 12, M.LISA)
	M.bola(s, c + Vector3(0, 1.62, 0.18), Vector3(0.03, 0.035, 0.05), piel.darkened(0.08), 7, M.LISA)
	_torno(s, c + Vector3(0, 0, 0.05), [[1.28, 0.02], [1.34, 0.1], [1.45, 0.15], [1.55, 0.155], [1.58, 0.12]], Color(0.09, 0.07, 0.06), M.LISA, 10)
	M.bola(s, c + Vector3(0, 1.62, -0.07), Vector3(0.155, 0.18, 0.12), Color(0.09, 0.07, 0.06), 9, M.LISA)
	for l in [-1.0, 1.0]:
		M.t(s, c + Vector3(0, 1.565, 0.185), c + Vector3(l * 0.11, 1.54, 0.155), 0.025, 0.012, Color(0.09, 0.07, 0.06), 5, M.LISA)
	M.bola(s, c + Vector3(0.055, 1.67, 0.145), Vector3(0.022, 0.018, 0.016), Color.WHITE, 6, M.LISA)
	M.bola(s, c + Vector3(0.055, 1.67, 0.158), Vector3(0.01, 0.011, 0.008), NEGRO, 5, M.LISA)
	M.bola(s, c + Vector3(-0.055, 1.67, 0.145), Vector3(0.042, 0.038, 0.02), NEGRO, 7, M.LISA)
	M.t(s, c + Vector3(-0.14, 1.72, 0.04), c + Vector3(-0.02, 1.7, 0.165), 0.009, 0.009, NEGRO, 4, M.LISA)
	M.t(s, c + Vector3(-0.02, 1.7, 0.165), c + Vector3(0.14, 1.74, 0.03), 0.009, 0.009, NEGRO, 4, M.LISA)
	# tricornio con ribete dorado, calavera y pluma
	M.bola(s, c + Vector3(0, 1.78, 0), Vector3(0.165, 0.13, 0.165), NEGRO, 12, M.CUERO)
	var pts: Array = []
	for i in 24:
		var a := TAU * i / 24.0
		var tri := 0.5 + 0.5 * cos(a * 3.0 - PI * 1.5)
		pts.append([Vector3(cos(a) * 0.15, 1.755, sin(a) * 0.15), Vector3(cos(a) * lerpf(0.21, 0.36, tri), lerpf(1.95, 1.8, tri), sin(a) * lerpf(0.21, 0.36, tri))])
	for i in 24:
		var p: Array = pts[i]
		var q: Array = pts[(i + 1) % 24]
		var f := (p[1] as Vector3) * Vector3(1, 0, 1)
		s.cuad(c + p[0], c + q[0], c + q[1], c + p[1], NEGRO, M.CUERO, f - Vector3(0, 0.3, 0))
		s.cuad(c + p[0], c + q[0], c + q[1], c + p[1], NEGRO, M.CUERO, -f + Vector3(0, 0.3, 0))
		M.t(s, c + p[1], c + q[1], 0.014, 0.014, ORO, 4, M.CROMO_C)
	_calavera(s, c + Vector3(0, 1.86, 0.225), Vector3(1, 0, 0), Vector3(0, 1, 0.12).normalized(), 0.075, Color(0.95, 0.94, 0.88), NEGRO)
	for k in 5:
		M.bola(s, c + Vector3(-0.16 - 0.03 * k, 1.9 + 0.07 * k - 0.012 * k * k, -0.1 - 0.06 * k), Vector3(0.045, 0.05, 0.075), Color(0.95, 0.95, 0.92), 6, M.LISA)
	# loro en el hombro
	var h := c + Vector3(-0.3, 1.5, -0.02)
	M.bola(s, h, Vector3(0.065, 0.1, 0.075), Color(0.1, 0.65, 0.2), 8, M.LISA)
	M.bola(s, h + Vector3(0, 0.12, 0.03), Vector3(0.055, 0.055, 0.06), Color(0.85, 0.12, 0.08), 8, M.LISA)
	_cono(s, h + Vector3(0, 0.12, 0.08), h + Vector3(0, 0.08, 0.13), 0.025, Color(1.0, 0.8, 0.2), 5)
	M.co(s, h + Vector3(0, -0.13, -0.08), Vector3(0.03, 0, 0), Vector3(0, 0.1, 0.045), Vector3(0, 0.005, 0.01), Color(0.1, 0.3, 0.8), M.LISA)
	# rueda del timón en su pedestal
	var r := c + Vector3(0, 0.98, 0.72)
	M.b(s, r - Vector3(0, 0.5, -0.02), Vector3(0.2, 0.96, 0.18), Color(0.5, 0.3, 0.18), 0, 0, 0, false, MA)


## Rueda del timón (origen en su eje, mira a −z)
static func _timon(s: RefCounted) -> void:
	var col := Color(0.6, 0.37, 0.2)
	for i in 18:
		var a := TAU * i / 18.0
		var b := TAU * (i + 1) / 18.0
		M.t(s, Vector3(cos(a), sin(a), 0) * 0.34, Vector3(cos(b), sin(b), 0) * 0.34, 0.035, 0.035, col, 6, MA)
	for k in 8:
		var d := Vector3(cos(k * TAU / 8.0), sin(k * TAU / 8.0), 0)
		M.t(s, d * 0.05, d * 0.47, 0.022, 0.026, col, 6, MA)
	M.t(s, Vector3(0, 0, -0.06), Vector3(0, 0, 0.06), 0.09, 0.09, ORO, 10, M.CROMO_C, M.CROMO_C)


## Cuatro cañones de una banda, con su cureña (lado = +1 izquierda)
static func _canones(s: RefCounted, l: float) -> void:
	var bro := Color(0.72, 0.5, 0.24)
	for z: float in P_PORTAS:
		var u := (1.5 - P_QUILLA) / (_bor(z) - P_QUILLA)
		var x0 := absf(_pcas(z, u, 1.0).x)
		var a := Vector3(l * (x0 - 0.75), 1.5, z)
		var x := Vector3(l, 0.03, 0)
		for q in [[0.0, 0.5, 0.2, 0.18], [0.5, 1.45, 0.175, 0.13], [1.45, 1.6, 0.13, 0.19], [1.6, 1.7, 0.19, 0.17]]:
			M.t(s, a + x * float(q[0]), a + x * float(q[1]), q[2], q[3], bro, 14, M.CROMO_C)
		for q in [0.5, 1.05]:
			M.t(s, a + x * float(q), a + x * (float(q) + 0.07), 0.205, 0.205, bro.lightened(0.12), 14, M.CROMO_C)
		M.t(s, a + x * 1.68, a + x * 1.705, 0.125, 0.125, Color(0.02, 0.02, 0.02), 12, M.PLASTICO, M.PLASTICO)


## Velas hinchadas: la mayor, negra con la calavera; las otras, crudas con una banda del color del coche
static func _velas(s: RefCounted) -> void:
	var cruda := Color(0.97, 0.93, 0.84)
	for q in [[0.1, 4.9, 2.75, 1.75, 1.6, 0.62, true], [0.1, 6.9, 5.35, 1.25, 1.65, 0.42, false], [2.75, 4.25, 2.7, 1.42, 1.3, 0.5, false], [2.75, 5.85, 4.65, 1.0, 1.35, 0.36, false], [-2.85, 5.3, 3.95, 0.98, 1.2, 0.36, false]]:
		var z: float = float(q[0]) + 0.2
		var cols := 9 if not s.simple else 4
		var hin := func(u: float, v: float) -> Vector3:
			var w := lerpf(q[3], q[4], v)
			var pz: float = float(q[5]) * sin(PI * (0.08 + 0.84 * v)) * (0.35 + 0.65 * sin(PI * (u * 0.5 + 0.5)))
			return Vector3(u * w, lerpf(q[1], q[2], v) + 0.12 * v * u * u - 0.1 * v * (1.0 - u * u), z + pz)
		var franja: bool = not q[6]
		var alturas := [0.0, 0.14, 0.28, 0.42, 0.42, 0.57, 0.57, 0.71, 0.86, 1.0] if franja else [0.0, 0.14, 0.28, 0.42, 0.57, 0.71, 0.86, 1.0]
		for f in [1.0, -1.0]:
			var pp := PackedVector3Array()
			var tt := PackedVector2Array()
			for v: float in alturas:
				for i in cols + 1:
					pp.push_back(hin.call(float(i) / cols * 2.0 - 1.0, v) + Vector3(0, 0, 0.0 if f > 0.0 else -0.03))
					tt.push_back(M.uv(M.LISA, 0.5, 0.5))
			var i0: int = s.piel(pp, tt, cols + 1, alturas.size(), Color(0.085, 0.08, 0.09) if q[6] else cruda, Vector3(0, 0, f))
			if franja:
				for j in [4, 5]:
					for i in cols + 1:
						s.c[i0 + j * (cols + 1) + i] = M.PINTA
		# la calavera, pegada a la vela por los dos lados
		if q[6]:
			for f in [1.0, -1.0]:
				var cs := M.new()
				_calavera(cs, Vector3(0, 0.05, 0), Vector3(1, 0, 0), Vector3.UP, 0.95, Color(0.94, 0.93, 0.87), Color(0.085, 0.08, 0.09))
				for i in cs.v.size():
					var p: Vector3 = cs.v[i]
					var v := clampf(0.47 - p.y / 2.15, 0.02, 0.98)
					var h: Vector3 = hin.call(clampf(p.x / lerpf(q[3], q[4], v), -1.0, 1.0), v)
					cs.v[i] = Vector3(p.x * f, h.y, h.z + ((0.05 if f > 0.0 else 0.13) + p.z * 0.5) * f)
					cs.n[i] = Vector3(0, 0, f)
				s.suma(cs, Transform3D())


## Bandera negra del palo mayor, ondeando hacia atrás (origen en el palo)
static func _bandera(s: RefCounted) -> void:
	for i in 6:
		var z0 := -i * 0.24
		var z1 := -(i + 1) * 0.24
		var x0 := 0.09 * sin(i * 1.1) * i * 0.4
		var x1 := 0.09 * sin((i + 1) * 1.1) * (i + 1) * 0.4
		for f in [1.0, -1.0]:
			s.cuad(Vector3(x0, 0, z0), Vector3(x1, 0.02, z1), Vector3(x1, 0.8, z1), Vector3(x0, 0.82, z0), Color(0.07, 0.07, 0.08), M.LISA, Vector3(f, 0, 0))
	for f in [1.0, -1.0]:
		_calavera(s, Vector3(0.1 * f + 0.02, 0.44, -0.62), Vector3(0, 0, -f), Vector3.UP, 0.3, Color(0.94, 0.93, 0.87), Color(0.07, 0.07, 0.08))


# ------------------------------------------------------------------ montaje

static func cuerpo(s: RefCounted, tipo: String, info: Dictionary, vivo := false) -> void:
	if Real.FICHA.has(tipo):
		Real.cuerpo(s, tipo, info, vivo)
		return
	match tipo:
		"hamburguesa":
			_hamburguesa(s, info)
		"barco_pirata":
			_pirata(s, info)
		"golfista":
			Golfista.cuerpo(s, info)
		"mafiosos":
			Mafia.cuerpo(s, info)
		"papamovil":
			Papa.cuerpo(s, info)
		"cuatrolatas":
			Viejo.cuerpo(s, info)
		"moto_oruga":
			Marcha.moto(s, info)
		"torre_andante":
			Marcha.torre(s, info)
		"escarabajo":
			Marcha.escarabajo(s, info)
		"aerotaxi":
			Futuro.taxi(s, info)
		"rodadiscos":
			Futuro.rodadiscos(s, info)
		"bolido":
			Futuro.bolido(s, info)
		"camion_cerdos":
			Feria.cerdos(s, info)
		"furgo_noria":
			Feria.noria(s, info)
		"paso_palio":
			Paso.cuerpo(s, info)
		"ring_sumo":
			Sumo.cuerpo(s, info)
		"chiquitin":
			Juguete.cuerpo(s, info)


static func partes(tipo: String, pon: Callable, r: Array) -> void:
	if Real.FICHA.has(tipo):
		Real.partes(tipo, r)
		return
	match tipo:
		"hamburguesa":
			pon.call("corona", Transform3D(Basis(), Vector3(0, H_CORONA, 0)), _corona)
			for k in 4:
				var t := _sitio_diablo(k, 0.0)
				pon.call("diablo_%d" % k, t, _diablo)
				pon.call("piernas_%d" % k, t, _piernas_d)
				for l in [1.0, -1.0]:
					pon.call("brazo_%d_%s" % [k, "i" if l > 0.0 else "d"], t * Transform3D(Basis(), Vector3(l * 0.25, 0.49, 0)), _brazo_d.bind(l, l > 0.0 and k % 2 == 0))
		"barco_pirata":
			pon.call("canones_i", Transform3D(), _canones.bind(1.0))
			pon.call("canones_d", Transform3D(), _canones.bind(-1.0))
			pon.call("velas", Transform3D(), _velas)
			pon.call("bandera", Transform3D(Basis(), Vector3(0, 7.1, 0.0)), _bandera)
			pon.call("timon", Transform3D(Basis(), Vector3(0, P_ALC + 1.0, -2.75)), _timon)
		"golfista":
			Golfista.partes(pon, r)
		"mafiosos":
			Mafia.partes(pon, r)
		"papamovil":
			Papa.partes(pon, r)
		"cuatrolatas":
			Viejo.partes(pon, r)
		"moto_oruga", "torre_andante", "escarabajo":
			Marcha.partes(tipo, pon, r)
		"furgo_noria":
			Feria.partes("noria", pon)
		"paso_palio":
			Paso.partes(pon, r)
		"chiquitin":
			Juguete.partes(pon)


static func _sitio_diablo(k: int, t: float) -> Transform3D:
	var a := k * TAU / 4.0 + t
	return Transform3D(Basis(Vector3.UP, a), Vector3(sin(a) * H_R, 2.5, cos(a) * H_R * H_AZ))


# ------------------------------------------------------------------ vida

## d = Andante: lleva p (piezas), reposo, _t, _k, _giro y pone postura con _pon
static func mueve(d: RefCounted, tipo: String, v: float, gas: float, c: CocheSim, dt: float) -> void:
	if Real.FICHA.has(tipo):
		Real.mueve(d, tipo, v, gas, c, dt)
		return
	var va := absf(v)
	var t: float = d._t
	match tipo:
		"hamburguesa":
			# la corona se mece y los cuatro bailan en corro: salto, brazos arriba y media vuelta en el aire
			d._pon("corona", Basis(Vector3.UP, t * 0.35) * Basis(Vector3(0, 0, 1), 0.035 * sin(t * 3.1)))
			d._giro += dt * (0.7 + va * 0.02)
			var rit := t * 1.75
			for k in 4:
				var fase := rit + k * 0.25
				var u := fposmod(fase, 1.0)
				var n := int(floor(fase)) + k
				var aire := clampf(u / 0.62, 0.0, 1.0)
				var salto := 4.0 * aire * (1.0 - aire) * (0.55 if n % 4 == 3 else 0.34)
				var aplasta := 1.0 - 0.16 * sin(PI * clampf((u - 0.62) / 0.38, 0.0, 1.0))
				var vuelta := TAU * smoothstep(0.0, 1.0, aire) if n % 4 == 3 else 0.35 * sin(fase * TAU * 0.5)
				var s0 := Transform3D(Basis(), Vector3(0, float(d.info.get("sube", 0.0)), 0)) * _sitio_diablo(k, d._giro)
				var s1 := s0 * Transform3D(Basis(Vector3.UP, vuelta) * Basis(Vector3(0, 0, 1), 0.16 * sin(fase * PI)), Vector3(0, salto, 0))
				var cu := s1 * Transform3D(Basis.from_scale(Vector3(2.0 - aplasta, aplasta, 2.0 - aplasta)), Vector3.ZERO)
				(d.p["diablo_%d" % k] as Node3D).transform = cu
				(d.p["piernas_%d" % k] as Node3D).transform = s1 * Transform3D(Basis.from_scale(Vector3(1.0 + 0.25 * salto, 1.0, 1.0)), Vector3.ZERO)
				for l in ["i", "d"]:
					var sg := 1.0 if l == "i" else -1.0
					var an := 0.35 + 0.5 * sin(t * 11.0 + k * 1.3 + sg) - 0.5 * salto
					(d.p["brazo_%d_%s" % [k, l]] as Node3D).transform = cu * Transform3D(Basis(Vector3(0, 0, 1), -sg * an) * Basis(Vector3.RIGHT, 0.3 * sin(t * 8.0 + k)), Vector3(sg * 0.25, 0.49, 0))
		"barco_pirata":
			# las bandas retroceden al disparar, las velas respiran y el timón sigue al volante
			if c != null:
				if c.municion < int(d._giro):
					d._k = 1.0
				d._giro = float(c.municion)
			elif fmod(t, 5.0) < dt:
				d._k = 1.0
			d._k = maxf(0.0, d._k - dt * 1.2)
			for l in [1.0, -1.0]:
				d._pon("canones_" + ("i" if l > 0.0 else "d"), Basis(), Vector3(-l * 0.5 * d._k * d._k, 0, 0))
			var lleno := 0.55 + 0.45 * clampf(va / 22.0, 0.0, 1.0) + 0.05 * sin(t * 2.3)
			for q in ["velas"]:
				# hincha solo hacia delante, desde el palo mayor
				(d.p[q] as Node3D).transform = Transform3D(Basis(), Vector3(0, 0, 0.12 * (lleno - 1.0)))
			var vv := clampf(va / 25.0, 0.2, 1.0)
			d._pon("bandera", Basis(Vector3.UP, 0.22 * sin(t * (3.0 + 5.0 * vv)) + 0.1 * sin(t * 12.0) * vv))
			d._incl = lerpf(d._incl, (c.giro if c != null else sin(t * 0.8)) * 2.4, minf(1.0, dt * 4.0))
			d._pon("timon", Basis(Vector3(0, 0, 1), d._incl))
		"golfista":
			Golfista.mueve(d, v, c, dt)
		"mafiosos":
			Mafia.mueve(d, c, dt)
		"papamovil":
			Papa.mueve(d, c, dt)
		"cuatrolatas":
			Viejo.mueve(d, c, dt)
		"moto_oruga", "torre_andante", "escarabajo":
			Marcha.mueve(d, tipo, c, dt)
		"aerotaxi", "bolido":
			Futuro.mueve(d, tipo, v, gas, c, dt)
		"camion_cerdos":
			Feria.mueve(d, "cerdos", v, c, dt)
		"furgo_noria":
			Feria.mueve(d, "noria", v, c, dt)
		"paso_palio":
			Paso.mueve(d, v, c, dt)
		"ring_sumo":
			Sumo.mueve(d, v, c, dt)
		"chiquitin":
			Juguete.mueve(d, v, c, dt)


## Lo que se monta una vez al sacar el coche: gente en MultiMesh, bombillas, velas, letreros
static func empezar(d: RefCounted, tipo: String) -> void:
	if Real.FICHA.has(tipo):
		Real.empezar(d, tipo)
		return
	match tipo:
		"camion_cerdos":
			Feria.empezar(d, "cerdos")
		"furgo_noria":
			Feria.empezar(d, "noria")
		"paso_palio":
			Paso.empezar(d)
		"ring_sumo":
			Sumo.empezar(d)
