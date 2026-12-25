extends RefCounted
## Vehículos con vida propia (diseños propios): robot que camina, robot volador Cernícalo, trasatlántico, tren de la bruja,
## tanque tortuga, tanque tetera, furgoneta cazatormentas y coche de récord.
## cuerpo() hace la parte fija y partes() las piezas sueltas (piernas, alas, vagones…), que mueve Andante.gd.

const M := preload("res://scripts/Malla.gd")
const NEGRO := Color(0.07, 0.07, 0.08)
const GRIS := Color(0.33, 0.34, 0.37)
const ACERO := Color(0.6, 0.61, 0.64)
const AZUL_LUZ := Color(0.35, 0.8, 1.0, 0.75)
const AMBAR := Color(1.0, 0.66, 0.15, 0.75)
const TIPOS := ["transformer", "cernicalo", "trasatlantico", "tren_bruja", "tanque_tortuga", "tanque_tetera", "cazatormentas", "record_plata",
	"cronomovil", "salchicha", "cazacarros", "obus", "torreon", "jacuzzi", "carro_caballos", "testudo", "bombarda", "hamburguesa", "barco_pirata", "golfista", "mafiosos", "papamovil", "cuatrolatas", "moto_oruga", "torre_andante", "escarabajo", "aerotaxi", "rodadiscos", "bolido", "camion_cerdos", "furgo_noria", "paso_palio", "ring_sumo", "chiquitin", "motocarro", "bici_abuelo", "monorrueda", "oruga_1938", "dresina", "tranvia_obras", "vedette", "reparto", "grua", "topo", "tienda", "triciclo_luna", "avestruz", "amazona", "choque", "carrito", "burbuja", "furgochapa", "grajo", "fumiga", "bebidas", "jaula", "torito", "lancha", "ferry", "patera", "giganta", "trio", "platano", "garbanzo", "batidos", "pizzero", "teteria", "heladero", "mototaxi", "castanas", "pedales", "burros", "hinchable", "scooter", "caseta", "chapero", "templo", "cacharro", "elefante", "elefante_acero", "carroza", "altavoces", "cuna", "cuadriga", "acorazado", "bote"]
const CON_PARTES := ["transformer", "cernicalo", "trasatlantico", "tren_bruja", "tanque_tortuga", "tanque_tetera", "cazatormentas",
	"cronomovil", "salchicha", "cazacarros", "obus", "torreon", "jacuzzi", "carro_caballos", "testudo", "bombarda", "hamburguesa", "barco_pirata", "golfista", "mafiosos", "papamovil", "cuatrolatas", "moto_oruga", "torre_andante", "escarabajo", "aerotaxi", "rodadiscos", "bolido", "camion_cerdos", "furgo_noria", "paso_palio", "ring_sumo", "chiquitin", "motocarro", "bici_abuelo", "monorrueda", "oruga_1938", "dresina", "tranvia_obras", "vedette", "reparto", "grua", "topo", "tienda", "triciclo_luna", "avestruz", "amazona", "choque", "carrito", "burbuja", "furgochapa", "grajo", "fumiga", "bebidas", "jaula", "torito", "lancha", "ferry", "patera", "giganta", "trio", "platano", "garbanzo", "batidos", "pizzero", "teteria", "heladero", "mototaxi", "castanas", "pedales", "burros", "hinchable", "scooter", "caseta", "chapero", "templo", "cacharro", "elefante", "elefante_acero", "carroza", "altavoces", "cuna", "cuadriga", "acorazado", "bote"]
const Dos := preload("res://scripts/Bichos2.gd")
const Carruaje := preload("res://scripts/Carruaje.gd")
const Legion := preload("res://scripts/Legion.gd")
const Bombarda := preload("res://scripts/Bombarda.gd")

# --- robot que camina
const CADERA := Vector3(0.95, 5.3, 0.0)
const MUSLO := 2.45
const PIERNA := 2.42
const TOBILLO := 0.46
const HOMBRO := Vector3(2.12, 7.95, 0.0)
const CODO := 1.75
# --- cernícalo
const C_CENTRO := Vector3(0, 5.1, 0)
const ALA := Vector3(0.75, 6.5, -0.62)
const C_HOMBRO := Vector3(1.42, 6.35, 0.05)
const TOBERAS := [Vector3(1.25, 0.55, -0.75), Vector3(2.55, 1.05, -0.85), Vector3(3.85, 1.2, -0.92)]     # en el ala
# --- tren
# --- cronomóvil: centro de la esfera y lo que se echa hacia delante
const RELOJ := Vector3(0, 1.72, -1.3)
const RELOJ_INC := 0.2
# --- jacuzzi: donde se sienta
const SENOR := Vector3(0, 0.74, -0.42)
const VAGONES := 3
const VAGON_L := 2.7
const VAGON_HUECO := 0.45


## Cuerpo de secciones [z, y, medio ancho, medio alto]; e = 2 redondo, 4 casi cuadrado
static func casco(s: RefCounted, sec: Array, col: Color, k: Rect2, lados := 16, e := 2.0) -> void:
	if s.simple:
		lados = 8
	var pp := PackedVector3Array()
	var tt := PackedVector2Array()
	for j in sec.size():
		for i in lados + 1:
			var a := TAU * i / lados - PI * 0.5
			var cx := cos(a)
			var sy := sin(a)
			var px := signf(cx) * pow(absf(cx), 2.0 / e)
			var py := signf(sy) * pow(absf(sy), 2.0 / e)
			pp.push_back(Vector3(px * float(sec[j][2]), float(sec[j][1]) + py * float(sec[j][3]), float(sec[j][0])))
			tt.push_back(M.uv(k, absf(fposmod(float(i) / lados * 2.0, 2.0) - 1.0), float(j) / (sec.size() - 1)))
	var am := TAU * float((lados + 1) / 2) / lados - PI * 0.5
	s.piel(pp, tt, lados + 1, sec.size(), col, Vector3(cos(am), sin(am), 0))


## Cuerpo de revolución vertical: [y, radio]
static func torno(s: RefCounted, c: Vector3, perfil: Array, col: Color, k: Rect2, lados := 20, ax := 1.0, az := 1.0) -> void:
	if s.simple:
		lados = 9
	var pp := PackedVector3Array()
	var tt := PackedVector2Array()
	for j in perfil.size():
		for i in lados + 1:
			var a := TAU * i / lados
			pp.push_back(c + Vector3(cos(a) * float(perfil[j][1]) * ax, float(perfil[j][0]), sin(a) * float(perfil[j][1]) * az))
			tt.push_back(M.uv(k, absf(fposmod(float(i) / lados * 4.0, 2.0) - 1.0), 1.0 - float(j) / (perfil.size() - 1)))
	var am := TAU * float((lados + 1) / 2) / lados
	s.piel(pp, tt, lados + 1, perfil.size(), col, Vector3(cos(am), 0, sin(am)))


## Tubo por varios puntos
static func manguera(s: RefCounted, p: Array, r: float, col: Color, lados := 8, k := Rect2()) -> void:
	for i in p.size() - 1:
		M.t(s, p[i], p[i + 1], r, r, col, lados, k)
		if i > 0 and not s.simple:
			M.bola(s, p[i], Vector3(r, r, r), col, lados, k)


## Disco plano que mira hacia fu
static func disco(s: RefCounted, c: Vector3, r: float, fu: Vector3, col: Color, k: Rect2, lados := 8) -> void:
	fu = fu.normalized()
	var x := (Vector3.UP if absf(fu.y) < 0.9 else Vector3.RIGHT).cross(fu).normalized()
	var y := fu.cross(x)
	for i in lados:
		var a := TAU * i / lados
		var b := TAU * (i + 1) / lados
		s.trian(c, c + (x * cos(a) + y * sin(a)) * r, c + (x * cos(b) + y * sin(b)) * r, col, k, fu)


## Lo fijo del vehículo. vivo = las piezas que se mueven van aparte. Devuelve el radio de rueda
static func cuerpo(s: RefCounted, tipo: String, info: Dictionary, vivo: bool) -> float:
	match tipo:
		"transformer":
			_robot(s, info)
		"cernicalo":
			_cernicalo(s, info)
		"trasatlantico":
			_barco(s, info)
		"tren_bruja":
			_bruja(s, info)
		"tanque_tortuga":
			_tortuga(s, info)
		"tanque_tetera":
			_tetera(s, info)
		"cazatormentas":
			_tormentas(s, info)
		"record_plata":
			_record(s, info)
		"cronomovil":
			_crono(s, info)
		"salchicha":
			_salchicha(s, info)
		"cazacarros":
			_cazacarros(s, info)
		"obus":
			_obus(s, info)
		"torreon":
			_torreon(s, info)
		"jacuzzi":
			_jacuzzi(s, info)
		"bombarda":
			Bombarda.cuerpo(s, info)
		"carro_caballos":
			Carruaje.cuerpo(s, info)
		"testudo":
			Legion.cuerpo(s, info)
		_:
			Dos.cuerpo(s, tipo, info, vivo)
	if not vivo:
		for p: Dictionary in partes(tipo, s.simple):
			if p.has("s"):
				s.suma(p["s"], p["t"])
	return float(info["radio"])


## Piezas sueltas en su postura de reposo: [{"id", "s" = malla, "t" = sitio}]
static func partes(tipo: String, simple := false) -> Array:
	var r: Array = []
	var pon := func(id: String, t: Transform3D, hacer: Callable) -> void:
		var s := M.new()
		s.simple = simple
		hacer.call(s)
		r.append({"id": id, "s": s, "t": t})
	match tipo:
		"transformer":
			for l in [1.0, -1.0]:
				var n := "i" if l > 0.0 else "d"
				var cad := Vector3(CADERA.x * l, CADERA.y, 0)
				pon.call("muslo_" + n, Transform3D(Basis(), cad), _muslo.bind(l))
				pon.call("pierna_" + n, Transform3D(Basis(), cad - Vector3(0, MUSLO, 0)), _pierna.bind(l))
				pon.call("pie_" + n, Transform3D(Basis(), Vector3(cad.x, TOBILLO, 0)), _pie.bind(l))
				var hom := Vector3(HOMBRO.x * l, HOMBRO.y, 0)
				pon.call("brazo_" + n, Transform3D(Basis(), hom), _brazo.bind(l))
				pon.call("antebrazo_" + n, Transform3D(Basis(Vector3.RIGHT, -0.35), hom - Vector3(0, CODO, 0)), _antebrazo.bind(l))
			pon.call("cabeza", Transform3D(Basis(), Vector3(0, 8.72, 0.05)), _cabeza)
		"cernicalo":
			for l in [1.0, -1.0]:
				var n := "i" if l > 0.0 else "d"
				pon.call("ala_" + n, Transform3D(Basis(Vector3(0, 0, 1), 0.12 * l), Vector3(ALA.x * l, ALA.y, ALA.z)), _ala.bind(l))
				pon.call("garra_" + n, Transform3D(Basis(Vector3(1, 0, 0), 0.12), Vector3(0.62 * l, 4.2, 0)), _pata.bind(l))
				pon.call("mano_" + n, Transform3D(Basis(Vector3(0, 0, 1), 0.2 * l) * Basis(Vector3.RIGHT, -0.25), Vector3(C_HOMBRO.x * l, C_HOMBRO.y, C_HOMBRO.z)), _mano.bind(l))
		"trasatlantico":
			for l in [1.0, -1.0]:
				pon.call("helice_" + ("i" if l > 0.0 else "d"), Transform3D(Basis(), Vector3(0.75 * l, 0.62, -7.75)), _helice)
		"tren_bruja":
			pon.call("escoba", Transform3D(Basis(Vector3.UP, 0.25), Vector3(-0.72, 2.0, 0.35)), _escoba)
			var z := -2.05
			for k in VAGONES:
				pon.call("vagon_%d" % k, Transform3D(Basis(), Vector3(0, 0, z - VAGON_HUECO - VAGON_L * 0.5)), _vagon.bind(k))
				z -= VAGON_HUECO + VAGON_L
		"tanque_tortuga":
			pon.call("morro", Transform3D(Basis(), Vector3(0, 1.5, 1.75)), _cabeza_tortuga)
		"tanque_tetera":
			pon.call("tapa", Transform3D(Basis(), Vector3(0, 3.62, -0.1)), _tapa)
		"cazatormentas":
			pon.call("radar", Transform3D(Basis(), Vector3(0, 2.86, -1.35)), _radar)
			pon.call("molinillo", Transform3D(Basis(), Vector3(0.72, 3.62, 0.35)), _molinillo)
		"cazacarros":
			pon.call("canon", Transform3D(Basis(Vector3.RIGHT, -0.02), Vector3(0.12, 1.42, 1.05)), _canon_caza)
		"jacuzzi":
			pon.call("agua", Transform3D(Basis(), Vector3(0, 1.16, 0)), _agua)
			for k in ["tronco", "cabeza", "brazo", "ante"]:
				r.append({"id": k, "m": load("res://modelos/senor_%s.res" % k), "mat": material_piel(), "t": Transform3D(Basis(), SENOR)})
			pon.call("cara", Transform3D(Basis(), SENOR), _cara)
			pon.call("jarra", Transform3D(Basis(), SENOR + Vector3(-0.5, 0.86, 0.5)), _jarra)
		"carro_caballos":
			Carruaje.partes(pon, r)
		"testudo":
			Legion.partes(pon, r)
		"bombarda":
			Bombarda.partes(pon)
		"torreon":
			pon.call("torre", Transform3D(Basis(), Vector3(0, TORRE_Y, 0.1)), _torre)
			pon.call("canon", Transform3D(Basis(), Vector3(0, TORRE_Y + 0.82, 1.35)), _canon_torre)
		"obus":
			pon.call("canon", Transform3D(Basis(Vector3.RIGHT, -0.3), Vector3(0, 2.3, -0.35)), _canon_obus)
		"cronomovil":
			var inc := Basis(Vector3.RIGHT, RELOJ_INC)
			pon.call("aguja_h", Transform3D(inc * Basis(Vector3(0, 0, 1), -1.05), RELOJ + inc * Vector3(0, 0, -0.27)), _aguja.bind(0.42, 0.06))
			pon.call("aguja_m", Transform3D(inc * Basis(Vector3(0, 0, 1), 1.05), RELOJ + inc * Vector3(0, 0, -0.295)), _aguja.bind(0.66, 0.04))
			pon.call("martillo", Transform3D(inc, RELOJ + inc * Vector3(0, 0.98, 0)), _martillo)
		"salchicha":
			for l in [1.0, -1.0]:
				pon.call("oreja_" + ("i" if l > 0.0 else "d"), Transform3D(Basis(Vector3(0, 0, 1), 0.14 * l), Vector3(0.6 * l, 2.36, 2.3)), _oreja.bind(l))
			pon.call("rabo", Transform3D(Basis(), Vector3(0, 1.62, -3.32)), _rabo)
			pon.call("lengua", Transform3D(Basis(), Vector3(0.12, 1.22, 3.72)), _lengua)
		_:
			Dos.partes(tipo, pon, r)
	return r


# ------------------------------------------------------------------ robot que camina

static func _robot(s: RefCounted, info: Dictionary) -> void:
	var os := Color(0.17, 0.18, 0.2)
	# pelvis: caja con faldón delantero y las dos rótulas
	M.redonda(s, Vector3(0, 5.42, 0), Vector3(1.55, 0.8, 1.25), 0.2, os)
	M.b(s, Vector3(0, 5.3, 0.62), Vector3(0.72, 1.05, 0.22), M.PINTA, 0.0, 0.0, 0.12, true)
	M.b(s, Vector3(0, 5.55, 0.75), Vector3(0.5, 0.16, 0.05), M.LUZ, 0, 0, 0, false, M.matricula(1))
	for l in [-1.0, 1.0]:
		M.bola(s, Vector3(l * CADERA.x, CADERA.y, 0), Vector3(0.44, 0.44, 0.44), ACERO, 12, M.METAL)
		M.t(s, Vector3(l * 0.6, 5.3, 0), Vector3(l * 1.15, 5.3, 0), 0.24, 0.24, NEGRO, 10)
	# cintura: fuelle de goma y cuatro émbolos
	for k in 4:
		M.t(s, Vector3(0, 5.76 + k * 0.17, 0), Vector3(0, 5.88 + k * 0.17, 0), 0.66 - (k % 2) * 0.05, 0.62, NEGRO, 16)
	for l in [-1.0, 1.0]:
		for z in [0.36, -0.36]:
			M.t(s, Vector3(l * 0.56, 5.7, z), Vector3(l * 0.86, 6.62, z * 1.3), 0.075, 0.075, M.C_CROMO, 8)
			M.t(s, Vector3(l * 0.7, 6.13, z * 1.14), Vector3(l * 0.88, 6.68, z * 1.32), 0.13, 0.13, GRIS, 8)
	# pecho: el morro de un camión, con su parabrisas, calandra y faros
	casco(s, [[-0.95, 7.3, 1.15, 0.8], [-0.8, 7.35, 1.5, 1.05], [-0.1, 7.4, 1.72, 1.2], [0.6, 7.35, 1.6, 1.12], [0.95, 7.2, 1.38, 0.92], [1.02, 7.18, 1.2, 0.78]], M.PINTA, M.PANEL, 20, 3.4)
	M.b(s, Vector3(0, 7.18, 0.99), Vector3(2.45, 1.6, 0.1), os)
	s.cuad(Vector3(-1.0, 6.55, 1.06), Vector3(1.0, 6.55, 1.06), Vector3(1.0, 7.12, 1.06), Vector3(-1.0, 7.12, 1.06), Color.WHITE, M.LAMAS, Vector3(0, 0, 1))
	M.co(s, Vector3(0, 7.72, 1.02), Vector3(1.12, 0, 0), Vector3(0, 0.36, -0.1), Vector3(0, 0.0, 0.07), Color.WHITE, M.PARABRISAS)
	for l in [-1.0, 1.0]:
		M.t(s, Vector3(l * 1.24, 6.95, 0.9), Vector3(l * 1.24, 6.95, 1.14), 0.24, 0.26, M.C_CROMO, 16, M.CROMO_C, M.FARO_R)
		M.b(s, Vector3(l * 1.24, 6.55, 1.02), Vector3(0.36, 0.16, 0.12), AMBAR, 0, 0, 0, false, M.INTERMITENTE)
		s.cuad(Vector3(l * 1.735, 6.85, 0.55 * l), Vector3(l * 1.735, 6.85, -0.55 * l), Vector3(l * 1.7, 7.75, -0.55 * l), Vector3(l * 1.7, 7.75, 0.55 * l), Color.WHITE, M.dorsal(3), Vector3(l, 0, 0))
	M.b(s, Vector3(0, 6.35, 1.02), Vector3(2.5, 0.2, 0.26), M.C_CROMO, 0, 0, 0, false, M.CROMO_C)
	# espalda: motor V8 a la vista, radiador y dos chimeneas de camión
	M.b(s, Vector3(0, 7.45, -1.15), Vector3(1.5, 0.85, 0.7), Color.WHITE, 0, 0, 0, false, M.MOTOR)
	M.b(s, Vector3(0, 8.0, -1.05), Vector3(1.3, 0.3, 0.6), ACERO, 0.05, 0.05, 0.05)
	M.b(s, Vector3(0, 6.75, -1.02), Vector3(1.6, 0.55, 0.3), Color.WHITE, 0, 0, 0, false, M.RADIADOR)
	for l in [-1.0, 1.0]:
		for k in 3:
			M.t(s, Vector3(l * 0.72, 7.3 + k * 0.2, -1.2), Vector3(l * 1.12, 7.0 + k * 0.2, -1.3), 0.075, 0.075, Color(0.5, 0.42, 0.34), 6, M.METAL)
		M.t(s, Vector3(l * 1.15, 6.9, -1.32), Vector3(l * 1.15, 9.5, -1.42), 0.17, 0.17, M.C_CROMO, 12, M.CROMO_C, M.PLASTICO)
		M.t(s, Vector3(l * 1.15, 7.6, -1.34), Vector3(l * 1.15, 8.6, -1.39), 0.23, 0.23, ACERO, 12, M.DIAMANTE)
	# hombros: rótula y medio guardabarros con su rueda dentro
	for l in [-1.0, 1.0]:
		M.t(s, Vector3(l * 1.5, HOMBRO.y, 0), Vector3(l * 2.1, HOMBRO.y, 0), 0.3, 0.3, NEGRO, 12)
	# cuello
	for k in 3:
		M.t(s, Vector3(0, 8.42 + k * 0.13, 0.02), Vector3(0, 8.53 + k * 0.13, 0.02), 0.36, 0.33, NEGRO, 12)
	info["radio"] = 0.6
	info["techo"] = 9.9
	info["capo"] = 2.5
	info["ruedas"] = [Vector3(0.95, 0.6, 0.7), Vector3(-0.95, 0.6, 0.7), Vector3(0.95, 0.6, -0.5), Vector3(-0.95, 0.6, -0.5)]
	info["escapes"] = [Vector3(1.15, 9.55, -1.42), Vector3(-1.15, 9.55, -1.42)]
	info["ancho_rueda"] = 0.3
	info["largo"] = 2.6
	info["ancho"] = 4.0
	info["ruedas_visibles"] = false
	info["camina"] = true


static func _cabeza(s: RefCounted) -> void:
	casco(s, [[-0.5, 0.42, 0.3, 0.3], [-0.42, 0.44, 0.42, 0.42], [0.05, 0.47, 0.5, 0.5], [0.4, 0.44, 0.44, 0.42], [0.52, 0.42, 0.34, 0.32]], M.PINTA, M.PANEL, 16, 3.0)
	# los ojos son dos faros redondos con su visera; de boca, un parachoques; de orejas, los retrovisores
	for l in [-1.0, 1.0]:
		M.t(s, Vector3(l * 0.22, 0.52, 0.36), Vector3(l * 0.22, 0.52, 0.6), 0.2, 0.22, M.C_CROMO, 16, M.CROMO_C, M.FARO_R)
		M.co(s, Vector3(l * 0.23, 0.74, 0.55), Vector3(0.22, -0.05 * l, 0), Vector3(0, 0.03, 0), Vector3(0, -0.02, 0.14), M.PINTA, M.PANEL)
		M.t(s, Vector3(l * 0.44, 0.6, -0.05), Vector3(l * 0.78, 0.72, 0.06), 0.03, 0.03, NEGRO, 6)
		M.redonda(s, Vector3(l * 0.86, 0.6, 0.08), Vector3(0.24, 0.5, 0.12), 0.05, NEGRO)
		s.cuad(Vector3(l * 0.86 - 0.1, 0.4, 0.015), Vector3(l * 0.86 + 0.1, 0.4, 0.015), Vector3(l * 0.86 + 0.1, 0.8, 0.015), Vector3(l * 0.86 - 0.1, 0.8, 0.015), Color.WHITE, M.CROMO_C, Vector3(0, 0, -1))
	M.b(s, Vector3(0, 0.16, 0.5), Vector3(0.74, 0.13, 0.16), M.C_CROMO, 0, 0, 0, false, M.CROMO_C)
	for k in 5:
		M.b(s, Vector3(-0.26 + k * 0.13, 0.16, 0.585), Vector3(0.05, 0.09, 0.02), NEGRO)
	M.t(s, Vector3(-0.3, 0.9, -0.1), Vector3(-0.36, 2.0, -0.35), 0.018, 0.008, NEGRO, 5)
	# el alerón de un coche, de cresta
	for l in [-1.0, 1.0]:
		M.b(s, Vector3(l * 0.24, 1.03, -0.22), Vector3(0.05, 0.22, 0.2), NEGRO)
	M.b(s, Vector3(0, 1.16, -0.26), Vector3(0.86, 0.06, 0.32), M.PINTA, 0.02, 0.02, 0.02, true)


static func _brazo(s: RefCounted, l: float) -> void:
	# origen = hombro; baja CODO
	M.bola(s, Vector3.ZERO, Vector3(0.42, 0.42, 0.42), ACERO, 12, M.METAL)
	M.rueda(s, Vector3(l * 0.5, 0.05, 0), Vector3(l, 0, 0), 0.62, 0.36, 1, M.BANDA_TACOS, 16)
	# guardabarros por encima de la rueda
	var cam := PackedVector3Array()
	for k in 9:
		var a := PI * k / 8.0
		cam.push_back(Vector3(l * 0.5, 0.05 + sin(a) * 0.76, cos(a) * 0.76))
	for k in 8:
		var a := cam[k]
		var b := cam[k + 1]
		var w := Vector3(0.3, 0, 0)
		var fu := ((a + b) * 0.5 - Vector3(l * 0.5, 0.05, 0)).normalized()
		s.cuad(a - w, a + w, b + w, b - w, M.PINTA, M.PANEL, fu)
		s.cuad(a - w - fu * 0.05, a + w - fu * 0.05, b + w - fu * 0.05, b - w - fu * 0.05, NEGRO, M.PLASTICO, -fu)
		s.cuad(a + w * l - fu * 0.05, b + w * l - fu * 0.05, b + w * l, a + w * l, M.PINTA, M.PANEL, Vector3(l, 0, 0))
	M.t(s, Vector3(0, -0.25, 0), Vector3(0, -CODO + 0.1, 0), 0.27, 0.23, GRIS, 12)
	M.t(s, Vector3(0, -0.45, -0.28), Vector3(0, -CODO + 0.25, -0.24), 0.07, 0.07, M.C_CROMO, 8)
	M.t(s, Vector3(0, -0.4, -0.29), Vector3(0, -1.0, -0.27), 0.12, 0.12, NEGRO, 8)
	M.b(s, Vector3(l * 0.24, -1.0, 0.02), Vector3(0.1, 0.8, 0.5), M.PINTA, 0.03, 0.03, 0.0, true)


static func _antebrazo(s: RefCounted, l: float) -> void:
	# origen = codo
	M.t(s, Vector3(-0.3, 0, 0), Vector3(0.3, 0, 0), 0.27, 0.27, M.C_CROMO, 14, M.CROMO_C)
	casco_v(s, [[-0.1, 0.3, 0.3], [-0.45, 0.42, 0.42], [-1.1, 0.46, 0.46], [-1.5, 0.36, 0.38], [-1.56, 0.26, 0.28]], M.PINTA, M.PANEL, 12, 3.2)
	if l > 0.0:
		# una puerta de coche de escudo
		s.cuad(Vector3(0.56, -1.75, 0.85), Vector3(0.56, -1.75, -0.85), Vector3(0.56, 0.1, -0.7), Vector3(0.56, 0.1, 0.85), M.PINTA, M.PUERTA, Vector3(1, 0, 0))
		s.cuad(Vector3(0.5, -1.75, 0.85), Vector3(0.5, -1.75, -0.85), Vector3(0.5, 0.1, -0.7), Vector3(0.5, 0.1, 0.85), Color(0.16, 0.13, 0.11), M.CUERO, Vector3(-1, 0, 0))
		s.cuad(Vector3(0.565, -0.75, 0.72), Vector3(0.565, -0.75, -0.6), Vector3(0.565, -0.05, -0.5), Vector3(0.565, -0.05, 0.55), Color.WHITE, M.VIDRIO, Vector3(1, 0, 0))
	else:
		# faros de rally en el otro
		for k in 2:
			M.t(s, Vector3(-0.3, -0.55 - k * 0.5, 0.4), Vector3(-0.3, -0.55 - k * 0.5, 0.58), 0.19, 0.21, GRIS, 12, M.METAL, M.FARO_R)
		M.b(s, Vector3(-0.5, -0.8, 0), Vector3(0.08, 1.1, 0.5), M.C_CROMO, 0, 0, 0, false, M.LAMAS)
	# muñeca y puño con sus dedos
	M.t(s, Vector3(0, -1.55, 0), Vector3(0, -1.75, 0), 0.2, 0.2, NEGRO, 10)
	M.b(s, Vector3(0, -1.98, 0.02), Vector3(0.46, 0.42, 0.52), GRIS, 0.04, 0.04, 0.04)
	for k in 4:
		var z := -0.19 + k * 0.135
		M.b(s, Vector3(-l * 0.1, -2.26, z), Vector3(0.34, 0.2, 0.12), Color(0.2, 0.21, 0.23))
		M.b(s, Vector3(-l * 0.28, -2.12, z), Vector3(0.12, 0.26, 0.12), Color(0.2, 0.21, 0.23))
	M.b(s, Vector3(-l * 0.12, -1.98, 0.36), Vector3(0.14, 0.32, 0.16), Color(0.2, 0.21, 0.23))


## Cuerpo de secciones a lo largo de y: [y, medio ancho x, medio fondo z]
static func casco_v(s: RefCounted, sec: Array, col: Color, k: Rect2, lados := 14, e := 2.0, c := Vector3.ZERO) -> void:
	if s.simple:
		lados = 8
	var pp := PackedVector3Array()
	var tt := PackedVector2Array()
	for j in sec.size():
		for i in lados + 1:
			var a := TAU * i / lados
			var cx := cos(a)
			var sz := sin(a)
			var dz: float = float(sec[j][3]) if (sec[j] as Array).size() > 3 else 0.0
			pp.push_back(c + Vector3(signf(cx) * pow(absf(cx), 2.0 / e) * float(sec[j][1]), float(sec[j][0]), dz + signf(sz) * pow(absf(sz), 2.0 / e) * float(sec[j][2])))
			tt.push_back(M.uv(k, absf(fposmod(float(i) / lados * 4.0, 2.0) - 1.0), float(j) / (sec.size() - 1)))
	var am := TAU * float((lados + 1) / 2) / lados
	s.piel(pp, tt, lados + 1, sec.size(), col, Vector3(cos(am), 0, sin(am)))


static func _muslo(s: RefCounted, l: float) -> void:
	# origen = cadera; baja MUSLO
	casco_v(s, [[0.15, 0.3, 0.3], [-0.2, 0.44, 0.44], [-1.2, 0.42, 0.42], [-1.9, 0.33, 0.34], [-2.15, 0.26, 0.28]], Color(0.36, 0.37, 0.4), M.METAL, 12, 3.2)
	M.b(s, Vector3(l * 0.06, -1.0, 0.42), Vector3(0.66, 1.55, 0.16), M.PINTA, 0.03, 0.0, 0.06, true)
	M.b(s, Vector3(l * 0.46, -0.85, 0), Vector3(0.14, 1.25, 0.72), M.PINTA, 0.06, 0.06, 0.0, true)
	M.b(s, Vector3(0, -1.55, 0.51), Vector3(0.4, 0.1, 0.03), AMBAR, 0, 0, 0, false, M.INTERMITENTE)
	# émbolo de atrás
	M.t(s, Vector3(0, -0.4, -0.48), Vector3(0, -MUSLO + 0.1, -0.36), 0.075, 0.075, M.C_CROMO, 8)
	M.t(s, Vector3(0, -0.35, -0.49), Vector3(0, -1.45, -0.44), 0.14, 0.14, NEGRO, 10)


static func _pierna(s: RefCounted, l: float) -> void:
	# origen = rodilla
	M.t(s, Vector3(-0.46, 0, 0), Vector3(0.46, 0, 0), 0.34, 0.34, M.C_CROMO, 16, M.CROMO_C, M.METAL)
	M.b(s, Vector3(0, 0.05, 0.36), Vector3(0.62, 0.62, 0.22), M.PINTA, 0.06, 0.0, 0.1, true)
	casco_v(s, [[-0.2, 0.3, 0.32], [-0.55, 0.46, 0.5], [-1.4, 0.56, 0.6], [-2.0, 0.6, 0.66], [-2.2, 0.5, 0.56]], M.PINTA, M.PANEL, 14, 3.2)
	# calandra de adorno, rueda por fuera y depósito por dentro
	M.b(s, Vector3(0, -1.2, 0.58), Vector3(0.6, 0.95, 0.08), Color.WHITE, 0, 0, 0, false, M.LAMAS)
	M.rueda(s, Vector3(l * 0.7, -1.25, -0.05), Vector3(l, 0, 0), 0.58, 0.34, 1, M.BANDA_TACOS, 16)
	M.t(s, Vector3(-l * 0.56, -0.8, -0.1), Vector3(-l * 0.56, -1.7, -0.1), 0.17, 0.17, M.C_CROMO, 10, M.CROMO_C)
	M.t(s, Vector3(0, -0.5, -0.56), Vector3(0, -PIERNA + 0.1, -0.5), 0.07, 0.07, M.C_CROMO, 8)
	M.t(s, Vector3(0, -0.45, -0.56), Vector3(0, -1.3, -0.56), 0.13, 0.13, NEGRO, 10)
	for z in [0.62]:
		M.t(s, Vector3(l * 0.33, -1.92, z), Vector3(l * 0.33, -1.92, z + 0.1), 0.12, 0.12, M.C_FARO, 10)


static func _pie(s: RefCounted, l: float) -> void:
	# origen = tobillo; la suela a −TOBILLO
	M.bola(s, Vector3.ZERO, Vector3(0.34, 0.3, 0.34), ACERO, 12, M.METAL)
	M.redonda(s, Vector3(0, -0.2, -0.32), Vector3(1.0, 0.4, 0.9), 0.14, GRIS)
	# puntera: un parachoques de camión
	M.b(s, Vector3(0, -0.2, 0.62), Vector3(1.24, 0.42, 1.15), M.PINTA, 0.5, 0.0, 0.1, true)
	M.b(s, Vector3(0, -0.3, 1.2), Vector3(1.32, 0.22, 0.18), M.C_CROMO, 0, 0, 0, false, M.CROMO_C)
	M.b(s, Vector3(0, -0.42, 0.25), Vector3(1.3, 0.09, 2.0), NEGRO, 0, 0, 0, false, M.BANDA_TACOS)
	M.t(s, Vector3(l * 0.3, -0.05, -0.2), Vector3(l * 0.3, 0.3, -0.45), 0.06, 0.06, M.C_CROMO, 8)
	M.t(s, Vector3(-l * 0.3, -0.05, -0.2), Vector3(-l * 0.3, 0.3, -0.45), 0.06, 0.06, M.C_CROMO, 8)


# ------------------------------------------------------------------ robot volador Cernícalo

static func _cernicalo(s: RefCounted, info: Dictionary) -> void:
	var hueso := Color(0.86, 0.84, 0.78)
	# quilla del pecho: apuntada como la de un pájaro, con la turbina en medio
	casco_v(s, [[7.0, 0.35, 0.3, -0.05], [6.85, 0.85, 0.5, 0.0], [6.45, 1.12, 0.66, 0.05], [5.9, 1.0, 0.72, 0.1], [5.3, 0.66, 0.56, 0.06], [4.95, 0.46, 0.4, 0.0], [4.75, 0.36, 0.3, 0.0]], M.PINTA, M.PANEL, 18, 2.5)
	M.co(s, Vector3(0, 6.1, 0.72), Vector3(0.1, 0, 0), Vector3(0, 0.75, 0.04), Vector3(0, -0.04, 0.24), hueso, M.PANEL)
	for l in [-1.0, 1.0]:
		# plumas del pecho: tres placas que se montan unas en otras
		for k in 3:
			M.co(s, Vector3(l * (0.46 - k * 0.06), 6.5 - k * 0.42, 0.66 + k * 0.02), Vector3(0.3, -0.07 * l, -0.12 * l), Vector3(0.06 * l, 0.25, -0.02), Vector3(0.03 * l, 0.0, 0.05), hueso if k % 2 == 0 else M.PINTA, M.PANEL)
		M.t(s, Vector3(l * 0.95, C_HOMBRO.y, 0.05), Vector3(l * 1.4, C_HOMBRO.y, 0.05), 0.26, 0.24, NEGRO, 12)
	# turbina del pecho
	M.t(s, Vector3(0, 5.42, 0.42), Vector3(0, 5.42, 0.72), 0.36, 0.33, M.C_CROMO, 18, M.CROMO_C, M.PANAL)
	disco(s, Vector3(0, 5.42, 0.73), 0.22, Vector3(0, 0, 1), AMBAR, M.FUEGO, 12)
	# mochila con las tomas de aire
	M.redonda(s, Vector3(0, 6.2, -0.72), Vector3(1.4, 1.5, 0.66), 0.2, GRIS)
	for l in [-1.0, 1.0]:
		M.b(s, Vector3(l * 0.42, 6.98, -0.7), Vector3(0.5, 0.14, 0.5), Color.WHITE, 0, 0, 0, false, M.PANAL)
		M.t(s, Vector3(l * 0.36, 5.5, -0.85), Vector3(l * 0.36, 5.15, -0.98), 0.24, 0.3, ACERO, 14, M.METAL, M.PLASTICO)
	# cadera y cola en abanico
	casco_v(s, [[4.85, 0.4, 0.36], [4.6, 0.62, 0.48], [4.25, 0.7, 0.5], [3.95, 0.42, 0.36]], Color(0.3, 0.31, 0.34), M.METAL, 14, 2.6)
	M.b(s, Vector3(0, 4.35, 0.46), Vector3(0.5, 0.8, 0.14), M.PINTA, 0.02, 0.0, 0.1, true)
	for k in 5:
		var a := (k - 2) * 0.26
		var d := Vector3(sin(a), -0.62, -0.95).normalized()
		var x := Vector3(cos(a), 0, 0.1).normalized()
		var p := Vector3(sin(a) * 0.3, 4.5, -0.5)
		pluma(s, p, d, x, 1.9 - absf(k - 2) * 0.16, 0.22, M.PINTA if k % 2 == 0 else hueso)
	# cuello y cabeza de halcón: antifaz, pico y dos ojos
	M.t(s, Vector3(0, 6.9, 0.0), Vector3(0, 7.3, 0.08), 0.3, 0.26, NEGRO, 12)
	casco(s, [[-0.55, 7.62, 0.14, 0.14], [-0.42, 7.66, 0.34, 0.32], [0.0, 7.7, 0.45, 0.42], [0.34, 7.64, 0.38, 0.34], [0.52, 7.56, 0.24, 0.22]], M.PINTA, M.PANEL, 16, 2.3)
	casco(s, [[0.44, 7.6, 0.21, 0.19], [0.66, 7.56, 0.17, 0.15], [0.86, 7.44, 0.1, 0.12], [0.98, 7.27, 0.03, 0.07]], Color(0.98, 0.72, 0.12), M.LISA, 10)
	for l in [-1.0, 1.0]:
		M.bola(s, Vector3(l * 0.31, 7.74, 0.3), Vector3(0.09, 0.11, 0.15), AMBAR, 10, M.LISA)
		M.co(s, Vector3(l * 0.3, 7.9, 0.26), Vector3(0.13, -0.03 * l, 0), Vector3(0, 0.035, 0.02), Vector3(-0.05 * l, -0.03, 0.22), NEGRO)
		M.co(s, Vector3(l * 0.34, 7.52, 0.24), Vector3(0.05, 0, 0), Vector3(0, 0.13, 0), Vector3(0, -0.03, 0.12), NEGRO)
		# penacho
		for k in 2:
			pluma(s, Vector3(l * 0.22, 7.95 - k * 0.1, -0.3), Vector3(l * (0.35 + k * 0.3), 0.5 - k * 0.3, -0.9).normalized(), Vector3(l * 0.4, 0.9, 0.2).normalized(), 0.75, 0.09, hueso)
	info["radio"] = 0.6
	info["techo"] = 8.2
	info["capo"] = 2.5
	info["ruedas"] = [Vector3(0.8, 0.6, 0.8), Vector3(-0.8, 0.6, 0.8), Vector3(0.8, 0.6, -0.8), Vector3(-0.8, 0.6, -0.8)]
	info["escapes"] = []
	info["ancho_rueda"] = 0.3
	info["largo"] = 3.4
	info["ancho"] = 3.6
	info["ruedas_visibles"] = false
	info["camina"] = true


## Pluma de chapa: rombo alargado con nervio
static func pluma(s: RefCounted, p: Vector3, d: Vector3, x: Vector3, largo: float, ancho: float, col: Color) -> void:
	var y := d.cross(x).normalized()
	x = y.cross(d).normalized()
	var a := p + d * largo * 0.18
	var b := p + d * largo * 0.78
	var f := p + d * largo
	for l in [1.0, -1.0]:
		var g: Vector3 = y * 0.028 * l
		s.cuad(p + g * 2.0, a + x * ancho * 0.8, b + x * ancho, b + g * 1.6, col, M.PANEL, y * l)
		s.cuad(p + g * 2.0, a - x * ancho * 0.8, b - x * ancho, b + g * 1.6, col, M.PANEL, y * l)
		s.trian(b + g * 1.6, b + x * ancho, f, col, M.PANEL, y * l)
		s.trian(b + g * 1.6, b - x * ancho, f, col, M.PANEL, y * l)


static func _ala(s: RefCounted, l: float) -> void:
	# origen = raíz del ala; se abre hacia x·l y las plumas cuelgan (en vuelo, con el robot tumbado, quedan hacia atrás)
	var hueso := Color(0.86, 0.84, 0.78)
	M.bola(s, Vector3.ZERO, Vector3(0.34, 0.34, 0.34), ACERO, 12, M.METAL)
	var p0 := Vector3(0, 0, 0)
	var p1 := Vector3(l * 2.15, 1.35, -0.3)
	var p2 := Vector3(l * 5.2, 1.75, -0.5)
	M.t(s, p0, p1, 0.26, 0.22, GRIS, 10)
	M.t(s, p1, p2, 0.21, 0.08, GRIS, 10)
	M.bola(s, p1, Vector3(0.3, 0.3, 0.3), ACERO, 10, M.METAL)
	# carena pintada del borde de ataque
	for q in [[p0, p1, 0.42, 0.4], [p1, p2, 0.4, 0.14]]:
		var a: Vector3 = q[0]
		var b: Vector3 = q[1]
		var d := (b - a).normalized()
		var arr := Vector3(0, 0, 1).cross(d).normalized()
		if arr.y < 0.0:
			arr = -arr
		var za := Vector3(0, 0, 0.27)
		for e in [1.0, -1.0]:
			s.cuad(a + arr * float(q[2]), b + arr * float(q[3]), b + za * 0.6 * e, a + za * e, M.PINTA, M.PANEL, arr * 0.5 + Vector3(0, 0, e))
			s.cuad(a - arr * float(q[2]) * 0.7, b - arr * float(q[3]) * 0.7, b + za * 0.6 * e, a + za * e, M.PINTA if e > 0.0 else GRIS, M.PANEL, -arr * 0.5 + Vector3(0, 0, e))
	# plumas largas: once hojas en abanico
	for k in 11:
		var u := k / 10.0
		var p := p0.lerp(p1, u / 0.4) if u < 0.4 else p1.lerp(p2, (u - 0.4) / 0.6)
		var a := lerpf(-0.06, 1.22, pow(u, 1.5))
		var d := Vector3(l * sin(a), -cos(a), -0.1).normalized()
		pluma(s, p + Vector3(0, -0.1, -0.1 - 0.05 * (k % 2)), d, Vector3(l * cos(a), sin(a), 0), 2.35 + 0.95 * sin(u * PI * 0.62), 0.27, M.PINTA if k % 3 != 1 else hueso)
	# cobertoras: plumas cortas por delante y por detrás
	for f in [0.14, -0.26]:
		for k in 8:
			var u := k / 7.0
			var p := p0.lerp(p1, u / 0.42) if u < 0.42 else p1.lerp(p2, (u - 0.42) / 0.58)
			var a := lerpf(0.0, 1.0, u)
			pluma(s, p + Vector3(0, 0.02, f), Vector3(l * sin(a), -cos(a), 0).normalized(), Vector3(l * cos(a), sin(a), 0), 1.25 + 0.25 * u, 0.26, hueso if k % 2 == 0 else M.PINTA)
	# tres cohetes por ala, con la boca hacia los pies
	for q: Vector3 in TOBERAS:
		var c := Vector3(q.x * l, q.y, q.z)
		M.t(s, c + Vector3(0, 0.55, 0), c + Vector3(0, -0.45, 0), 0.29, 0.29, ACERO, 14, M.METAL)
		M.t(s, c + Vector3(0, 0.12, 0), c + Vector3(0, -0.02, 0), 0.3, 0.3, Color(0.95, 0.72, 0.15), 14, M.LISA)
		torno(s, c, [[0.55, 0.29], [0.85, 0.2], [1.1, 0.02]], Color(0.9, 0.25, 0.12), M.LISA, 14)
		M.t(s, c + Vector3(0, -0.45, 0), c + Vector3(0, -0.8, 0), 0.16, 0.31, NEGRO, 14, M.PLASTICO, M.PLASTICO)
		disco(s, c + Vector3(0, -0.79, 0), 0.24, Vector3(0, -1, 0), AMBAR, M.FUEGO, 10)
		for e in [-1.0, 1.0]:
			M.b(s, c + Vector3(e * 0.34, -0.25, 0), Vector3(0.18, 0.4, 0.04), Color(0.9, 0.25, 0.12), 0, 0, 0.05)
		M.b(s, c + Vector3(0, 0.2, 0.3), Vector3(0.12, 0.5, 0.3), NEGRO)


static func _mano(s: RefCounted, l: float) -> void:
	# origen = hombro: hombrera de plumas, brazo y garra
	var hueso := Color(0.86, 0.84, 0.78)
	M.bola(s, Vector3.ZERO, Vector3(0.32, 0.32, 0.32), ACERO, 12, M.METAL)
	for k in 3:
		var d := Vector3(l * (0.75 - k * 0.12), -0.62, 0.0).normalized()
		pluma(s, Vector3(l * (0.02 + k * 0.05), 0.42 - k * 0.12, 0.0), d, Vector3(0, 0, 1), 1.15 - k * 0.16, 0.48 - k * 0.05, M.PINTA if k % 2 == 0 else hueso)
	M.t(s, Vector3(0, -0.2, 0), Vector3(l * 0.1, -1.25, 0.02), 0.2, 0.17, GRIS, 10)
	M.bola(s, Vector3(l * 0.1, -1.3, 0.02), Vector3(0.23, 0.23, 0.23), ACERO, 10, M.METAL)
	casco_v(s, [[0.0, 0.2, 0.2], [-0.35, 0.31, 0.33], [-0.95, 0.27, 0.3], [-1.2, 0.17, 0.18]], M.PINTA, M.PANEL, 12, 2.6, Vector3(l * 0.12, -1.35, 0.08))
	for k in 3:
		var x := l * 0.12 + (k - 1) * 0.16
		M.t(s, Vector3(x, -2.5, 0.12), Vector3(x + (k - 1) * 0.05, -2.8, 0.2), 0.07, 0.06, NEGRO, 6)
		M.t(s, Vector3(x + (k - 1) * 0.05, -2.8, 0.2), Vector3(x + (k - 1) * 0.04, -3.05, 0.1), 0.065, 0.008, Color(0.98, 0.72, 0.12), 6)


static func _pata(s: RefCounted, l: float) -> void:
	# pata de rapaz: muslo gordo de plumas, espinilla fina y garras
	var hueso := Color(0.86, 0.84, 0.78)
	M.bola(s, Vector3.ZERO, Vector3(0.36, 0.36, 0.36), ACERO, 12, M.METAL)
	casco_v(s, [[0.05, 0.3, 0.32], [-0.35, 0.44, 0.5, 0.05], [-1.0, 0.4, 0.44, 0.14], [-1.5, 0.22, 0.25, 0.22]], M.PINTA, M.PANEL, 14, 2.5)
	for k in 3:
		pluma(s, Vector3(l * 0.34, -0.25 - k * 0.32, 0.05 - k * 0.02), Vector3(l * 0.12, -1, -0.1).normalized(), Vector3(0, 0, 1), 0.85, 0.3, hueso if k % 2 == 0 else M.PINTA)
	var rod := Vector3(0, -1.6, 0.26)
	M.bola(s, rod, Vector3(0.22, 0.22, 0.24), ACERO, 10, M.METAL)
	var tob := Vector3(0, -2.9, -0.28)
	M.t(s, rod, tob, 0.15, 0.12, GRIS, 10)
	M.t(s, rod + Vector3(0, -0.2, 0.12), tob + Vector3(0, 0.3, 0.14), 0.06, 0.06, M.C_CROMO, 6)
	M.b(s, (rod + tob) * 0.5 + Vector3(0, 0.05, 0.1), Vector3(0.26, 0.85, 0.14), M.PINTA, 0.02, 0.0, 0.04, true)
	M.bola(s, tob, Vector3(0.2, 0.18, 0.2), ACERO, 10, M.METAL)
	for q in [[0.34, 0.75], [0.0, 0.9], [-0.34, 0.75], [0.0, -0.5]]:
		var d := Vector3(q[0], -0.5, q[1])
		M.t(s, tob, tob + d * 0.9, 0.1, 0.08, NEGRO, 7)
		M.t(s, tob + d * 0.9, tob + d * 1.25 + Vector3(0, -0.22, 0), 0.085, 0.01, Color(0.98, 0.72, 0.12), 7)


# ------------------------------------------------------------------ trasatlántico

## Medio ancho del casco a la altura u (0 = quilla, 1 = cubierta) y a lo largo de z
static func _manga(z: float, u: float) -> float:
	var h := 8.4
	var w := 2.1
	var k := z / h
	if k > 0.35:
		# proa: afilada abajo, abierta arriba
		var q := (k - 0.35) / 0.65
		w *= 1.0 - pow(q, lerpf(1.25, 2.4, u))
	elif k < -0.6:
		var q := (-k - 0.6) / 0.4
		w *= 1.0 - pow(q, 2.2) * lerpf(1.0, 0.42, u)
	return maxf(0.015, w * lerpf(0.42, 1.0, pow(u, 0.42)))


static func _borda(z: float) -> float:
	# la cubierta sube en proa y en popa
	return 2.72 + 0.75 * pow(maxf(0.0, z / 8.4), 2.6) + 0.35 * pow(maxf(0.0, -z / 8.4), 3.0)


static func _barco(s: RefCounted, info: Dictionary) -> void:
	var blanco := Color(0.94, 0.94, 0.91)
	var rojo := Color(0.55, 0.12, 0.08)
	var n := 22 if not s.simple else 10
	for l in [-1.0, 1.0]:
		for tramo in [[-0.55, 0.62, rojo, M.OXIDO, 3], [0.62, 0.72, blanco, M.LISA, 2], [0.72, 9.0, M.PINTA, M.PANEL, 5]]:
			var pp := PackedVector3Array()
			var tt := PackedVector2Array()
			var filas: int = tramo[4]
			for j in filas:
				for i in n + 1:
					var z := lerpf(-8.4, 8.4, float(i) / n)
					var yb := _borda(z)
					var y := lerpf(float(tramo[0]), minf(yb, float(tramo[1])), float(j) / (filas - 1))
					var u := clampf((y + 0.55) / (yb + 0.55), 0.0, 1.0)
					# la roda va inclinada: arriba llega más lejos
					var zz := z + (0.55 * u if z > 0.0 else -0.35 * u) * pow(absf(z) / 8.4, 4.0)
					pp.push_back(Vector3(_manga(z, u) * l, y, zz))
					tt.push_back(M.uv(tramo[3], fposmod(float(i) * 0.25, 1.0), 1.0 - float(j) / (filas - 1)))
			s.piel(pp, tt, n + 1, filas, tramo[2], Vector3(l, 0.1, 0))
		# ojos de buey: dos filas con su aro
		if not s.simple:
			for f in 2:
				for k in 17:
					var z := -6.6 + k * 0.78
					var y := 1.35 + f * 0.62
					var yb := _borda(z)
					var u := (y + 0.55) / (yb + 0.55)
					var x = _manga(z, u) * l
					var fu := Vector3(l, 0, -(absf(_manga(z + 0.2, u)) - absf(_manga(z - 0.2, u))) / 0.4).normalized()
					disco(s, Vector3(x, y, z) + fu * 0.012, 0.13, fu, M.C_CROMO, M.CROMO_C, 8)
					disco(s, Vector3(x, y, z) + fu * 0.022, 0.095, fu, Color(1.0, 0.86, 0.5, 0.75) if (k * 7 + f * 3) % 4 != 0 else Color(0.12, 0.16, 0.22), M.LISA, 8)
		# ancla
		M.t(s, Vector3(l * 0.95, 2.25, 6.55), Vector3(l * 1.02, 1.55, 6.6), 0.05, 0.05, NEGRO, 6)
		M.t(s, Vector3(l * 1.02, 1.62, 6.3), Vector3(l * 1.02, 1.62, 6.9), 0.05, 0.05, NEGRO, 6)
		# barandilla de proa y de popa
		if not s.simple:
			var antes := Vector3.ZERO
			for k in 15:
				var z := 8.75 - k * 0.42 if k < 9 else -8.4 + (k - 9) * 0.45
				if k == 9:
					antes = Vector3.ZERO
				var zq := clampf(z, -8.35, 8.3)
				var p := Vector3(_manga(zq, 1.0) * 0.95 * l, _borda(zq), z)
				M.t(s, p, p + Vector3(0, 0.42, 0), 0.018, 0.018, blanco, 4, M.LISA)
				if antes != Vector3.ZERO:
					M.t(s, antes + Vector3(0, 0.42, 0), p + Vector3(0, 0.42, 0), 0.02, 0.02, blanco, 4, M.LISA)
					M.t(s, antes + Vector3(0, 0.22, 0), p + Vector3(0, 0.22, 0), 0.012, 0.012, blanco, 4, M.LISA)
				antes = p
	# espejo de popa: cierra el casco por detrás, con sus ventanas y el farol
	var filas_p := 9
	for j in filas_p:
		var yb := _borda(-8.4)
		var y0 := lerpf(-0.55, yb, float(j) / filas_p)
		var y1 := lerpf(-0.55, yb, float(j + 1) / filas_p)
		var u0 := (y0 + 0.55) / (yb + 0.55)
		var u1 := (y1 + 0.55) / (yb + 0.55)
		var z0 := -8.4 - 0.35 * u0
		var z1 := -8.4 - 0.35 * u1
		var col_p: Color = rojo if y1 < 0.75 else M.PINTA
		s.cuad(Vector3(_manga(-8.4, u0), y0, z0), Vector3(-_manga(-8.4, u0), y0, z0), Vector3(-_manga(-8.4, u1), y1, z1), Vector3(_manga(-8.4, u1), y1, z1), col_p, M.PANEL, Vector3(0, -0.1, -1))
	for k in 5:
		M.t(s, Vector3((k - 2) * 0.42, 2.45, -8.7), Vector3((k - 2) * 0.42, 2.45, -8.76), 0.13, 0.13, M.C_CROMO, 10, M.CROMO_C, M.CROMO_C)
		disco(s, Vector3((k - 2) * 0.42, 2.45, -8.765), 0.095, Vector3(0, 0, -1), Color(1.0, 0.86, 0.5, 0.75), M.LISA, 8)
	M.t(s, Vector3(0, _borda(-8.4), -8.55), Vector3(0, _borda(-8.4) + 1.5, -8.85), 0.04, 0.03, blanco, 6, M.LISA)
	for l in [-1.0, 1.0]:
		s.cuad(Vector3(0, _borda(-8.4) + 0.85, -8.74), Vector3(0, _borda(-8.4) + 0.95, -9.7), Vector3(0, _borda(-8.4) + 1.5, -9.75), Vector3(0, _borda(-8.4) + 1.42, -8.84), M.PINTA, M.LISA, Vector3(l, 0, 0))
	# cubierta de madera
	for i in n:
		var za := lerpf(-8.4, 8.4, float(i) / n)
		var zb := lerpf(-8.4, 8.4, float(i + 1) / n)
		var qa := za + (0.55 if za > 0.0 else -0.35) * pow(absf(za) / 8.4, 4.0)
		var qb := zb + (0.55 if zb > 0.0 else -0.35) * pow(absf(zb) / 8.4, 4.0)
		s.cuad(Vector3(-_manga(za, 1.0), _borda(za) - 0.05, qa), Vector3(_manga(za, 1.0), _borda(za) - 0.05, qa), Vector3(_manga(zb, 1.0), _borda(zb) - 0.05, qb), Vector3(-_manga(zb, 1.0), _borda(zb) - 0.05, qb),
			Color(0.95, 0.82, 0.62), M.MADERA, Vector3.UP)
	# fondo
	M.b(s, Vector3(0, -0.52, 0), Vector3(1.7, 0.08, 14.0), rojo)
	# castillos: tres pisos con sus ventanas, y el puente de mando delante
	var pisos := [[3.12, 0.85, 3.3, 10.6, -0.7], [3.9, 0.72, 2.7, 9.4, -0.6], [4.55, 0.6, 2.1, 8.0, -0.5]]
	for p in pisos:
		M.redonda(s, Vector3(0, p[0], p[4]), Vector3(p[2], p[1], p[3]), 0.25, blanco)
		M.b(s, Vector3(0, float(p[0]) + float(p[1]) * 0.5 + 0.03, p[4]), Vector3(float(p[2]) + 0.3, 0.06, float(p[3]) + 0.4), Color(0.88, 0.76, 0.58), 0, 0, 0, false, M.MADERA)
		if not s.simple:
			var nv := int(float(p[3]) / 0.62)
			for k in nv:
				var z: float = float(p[4]) + (k - (nv - 1) * 0.5) * 0.6
				for l in [-1.0, 1.0]:
					var x: float = l * (float(p[2]) * 0.5 + 0.006)
					var luz: bool = (k * 5 + int(float(p[0]) * 3.0)) % 3 != 0
					s.cuad(Vector3(x, float(p[0]) - 0.13, z + 0.17 * l), Vector3(x, float(p[0]) - 0.13, z - 0.17 * l), Vector3(x, float(p[0]) + 0.16, z - 0.17 * l), Vector3(x, float(p[0]) + 0.16, z + 0.17 * l),
						Color(1.0, 0.84, 0.48, 0.75) if luz else Color(0.12, 0.16, 0.22), M.LISA, Vector3(l, 0, 0))
	M.redonda(s, Vector3(0, 4.75, 3.55), Vector3(3.5, 0.75, 1.1), 0.3, blanco)
	M.b(s, Vector3(0, 4.85, 4.09), Vector3(3.0, 0.3, 0.06), M.C_CRISTAL)
	M.b(s, Vector3(0, 5.16, 3.55), Vector3(3.8, 0.07, 1.35), Color(0.88, 0.76, 0.58), 0, 0, 0, false, M.MADERA)
	# cuatro chimeneas inclinadas: ocre, con la boca negra y una franja del color del barco
	var bocas: Array = []
	for k in 4:
		var z := 2.35 - k * 1.95
		var a := Vector3(0, 4.75, z)
		var d := Vector3(0, 1.0, -0.13)
		casco_v(s, [[0.0, 0.5, 0.66, 0.0], [1.35, 0.48, 0.63, -0.175], [1.36, 0.48, 0.63, -0.177]], Color(0.93, 0.6, 0.2), M.LISA, 16, 2.0, a)
		casco_v(s, [[1.36, 0.495, 0.645, -0.177], [1.7, 0.49, 0.64, -0.221]], M.PINTA, M.LISA, 16, 2.0, a)
		casco_v(s, [[1.7, 0.485, 0.635, -0.221], [2.35, 0.48, 0.625, -0.305], [2.36, 0.38, 0.52, -0.306], [1.9, 0.36, 0.5, -0.25]], NEGRO, M.PLASTICO, 16, 2.0, a)
		for l in [-1.0, 1.0]:
			M.t(s, a + d * 2.1 + Vector3(l * 0.44, 0, 0), a + Vector3(l * 1.3, -0.1, 0.55), 0.012, 0.012, NEGRO, 4)
			M.t(s, a + d * 2.1 + Vector3(l * 0.44, 0, 0), a + Vector3(l * 1.3, -0.1, -0.55), 0.012, 0.012, NEGRO, 4)
		M.t(s, a + Vector3(0, 0.3, 0.68), a + d * 2.2 + Vector3(0, 0, 0.66), 0.05, 0.05, ACERO, 6)
		bocas.append(a + d * 2.45)
	# botes salvavidas colgados de sus pescantes
	if not s.simple:
		for l in [-1.0, 1.0]:
			for k in 6:
				var c := Vector3(l * 1.78, 4.45, 2.4 - k * 1.42)
				var i0: int = s.v.size()
				casco(s, [[c.z - 0.55, c.y + 0.06, 0.04, 0.06], [c.z - 0.35, c.y, 0.2, 0.17], [c.z + 0.35, c.y, 0.2, 0.17], [c.z + 0.55, c.y + 0.06, 0.04, 0.06]], Color(0.97, 0.96, 0.92), M.LISA, 10)
				for i in range(i0, s.v.size()):
					s.v[i].x += c.x
				M.b(s, c + Vector3(0, 0.1, 0), Vector3(0.36, 0.08, 0.86), Color(0.95, 0.45, 0.12), 0.1, 0.1, 0.08, false, M.LONA)
				for z in [-0.34, 0.34]:
					M.t(s, c + Vector3(-l * 0.32, -0.4, z), c + Vector3(-l * 0.18, 0.4, z), 0.025, 0.025, blanco, 4, M.LISA)
					M.t(s, c + Vector3(-l * 0.18, 0.4, z), c + Vector3(l * 0.02, 0.42, z), 0.025, 0.025, blanco, 4, M.LISA)
	# mástiles, jarcias y banderines
	for q in [[6.0, 8.6, _borda(6.0)], [-6.6, 7.4, _borda(-6.6)]]:
		M.t(s, Vector3(0, q[2], q[0]), Vector3(0, q[1], float(q[0]) - 0.35), 0.08, 0.04, Color(0.75, 0.55, 0.35), 8, M.MADERA)
		for l in [-1.0, 1.0]:
			M.t(s, Vector3(0, float(q[1]) - 0.5, float(q[0]) - 0.32), Vector3(l * 1.2, q[2], float(q[0]) - 0.7), 0.012, 0.012, NEGRO, 4)
	M.t(s, Vector3(0, 6.2, 5.88), Vector3(0, 6.75, 5.86), 0.24, 0.27, blanco, 10, M.LISA)        # cofa del vigía
	if not s.simple:
		var p0 := Vector3(0, 8.55, 5.66)
		var p1 := Vector3(0, 7.35, -6.94)
		M.t(s, p0, p1.lerp(p0, 0.5) - Vector3(0, 0.25, 0), 0.01, 0.01, NEGRO, 4)
		M.t(s, p1.lerp(p0, 0.5) - Vector3(0, 0.25, 0), p1, 0.01, 0.01, NEGRO, 4)
		for k in 15:
			var u := (k + 0.5) / 15.0
			var p := p0.lerp(p1, u) - Vector3(0, 0.25 * (1.0 - absf(u * 2.0 - 1.0)), 0)
			var cb: Color = [Color(0.9, 0.2, 0.15), Color(1.0, 0.8, 0.15), Color(0.15, 0.4, 0.85), Color(0.95, 0.95, 0.92), Color(0.15, 0.6, 0.3)][k % 5]
			for l in [-1.0, 1.0]:
				s.trian(p + Vector3(0, 0, 0.26), p - Vector3(0, 0, 0.26), p - Vector3(0, 0.42, 0), cb, M.LISA, Vector3(l, 0, 0))
		# mangueras de ventilación y cabrestantes de proa
		for l in [-1.0, 1.0]:
			for z in [4.9, -5.9]:
				manguera(s, [Vector3(l * 0.7, _borda(z), z), Vector3(l * 0.7, _borda(z) + 0.55, z), Vector3(l * 0.7, _borda(z) + 0.72, z + 0.2)], 0.1, blanco, 8, M.LISA)
				M.t(s, Vector3(l * 0.7, _borda(z) + 0.72, z + 0.18), Vector3(l * 0.7, _borda(z) + 0.74, z + 0.34), 0.12, 0.2, blanco, 10, M.LISA, M.PLASTICO)
			M.t(s, Vector3(l * 0.45, _borda(7.2), 7.2), Vector3(l * 0.45, _borda(7.2) + 0.26, 7.2), 0.13, 0.13, NEGRO, 8)
	# timón
	M.b(s, Vector3(0, 0.4, -8.25), Vector3(0.1, 1.5, 0.6), rojo)
	info["radio"] = 0.6
	info["techo"] = 5.2
	info["alto_real"] = 8.6
	info["capo"] = 2.5
	info["ruedas"] = [Vector3(1.4, 0.6, 6.4), Vector3(-1.4, 0.6, 6.4), Vector3(1.4, 0.6, -6.4), Vector3(-1.4, 0.6, -6.4)]
	info["escapes"] = bocas
	info["ancho_rueda"] = 0.3
	info["largo"] = 17.4
	info["ancho"] = 4.2
	info["ruedas_visibles"] = false
	info["orugas_propias"] = true


static func _helice(s: RefCounted) -> void:
	M.t(s, Vector3(0, 0, 0.35), Vector3(0, 0, -0.14), 0.13, 0.09, Color(0.85, 0.62, 0.2), 10, M.CROMO_C)
	for k in 3:
		var a := k * TAU / 3.0
		var d := Vector3(cos(a), sin(a), 0)
		M.co(s, d * 0.42, d * 0.32, (Vector3(-sin(a), cos(a), 0) + Vector3(0, 0, 0.5)).normalized() * 0.19, Vector3(0, 0, 0.02), Color(0.9, 0.66, 0.22), M.CROMO_C)


# ------------------------------------------------------------------ tren de la bruja

static func _bruja(s: RefCounted, info: Dictionary) -> void:
	var piel_v := Color(0.5, 0.68, 0.3)
	var morado := Color(0.4, 0.17, 0.62)
	var naranja := Color(0.98, 0.52, 0.1)
	var pelo := Color(0.78, 0.78, 0.84)
	# base: la olla humeante no, una nube de tormenta de feria sobre un bastidor con luces
	M.redonda(s, Vector3(0, 0.62, -0.2), Vector3(1.9, 0.4, 3.7), 0.3, Color(0.85, 0.12, 0.4))
	for q in [[0.55, 0.85, 1.35, 0.55], [-0.55, 0.85, 1.35, 0.55], [0.0, 0.95, 1.6, 0.52], [0.82, 0.9, 0.7, 0.5], [-0.82, 0.9, 0.7, 0.5], [0.88, 0.95, 0.0, 0.52], [-0.88, 0.95, 0.0, 0.52],
			[0.86, 0.9, -0.7, 0.5], [-0.86, 0.9, -0.7, 0.5], [0.82, 0.88, -1.35, 0.5], [-0.82, 0.88, -1.35, 0.5], [0.3, 0.98, -1.55, 0.5], [-0.3, 0.98, -1.55, 0.5]]:
		M.bola(s, Vector3(q[0], q[1], q[2]), Vector3(q[3], float(q[3]) * 0.85, float(q[3]) * 1.05), Color(0.42, 0.74, 0.96), 9, M.LISA)
		# remolino pintado encima
		M.bola(s, Vector3(float(q[0]) * 1.08, float(q[1]) + 0.05, float(q[2]) + 0.03), Vector3(float(q[3]) * 0.72, float(q[3]) * 0.86, float(q[3]) * 0.76), Color(0.93, 0.97, 1.0), 9, M.LISA)
	# bombillas de feria
	for l in [-1.0, 1.0]:
		for k in 9:
			M.bola(s, Vector3(l * 0.97, 0.5, 1.4 - k * 0.4), Vector3(0.055, 0.055, 0.055), [Color(1.0, 0.85, 0.3, 0.75), Color(1.0, 0.35, 0.3, 0.75), Color(0.4, 0.9, 1.0, 0.75)][k % 3], 4, M.LISA)
	# cuerpo echado hacia delante, con capa remendada
	casco_v(s, [[0.95, 0.78, 0.72, -0.5], [1.4, 0.72, 0.64, -0.38], [1.9, 0.62, 0.5, -0.12], [2.25, 0.42, 0.36, 0.05], [2.4, 0.22, 0.2, 0.12]], naranja, M.LISA, 14, 2.2)
	casco_v(s, [[0.9, 0.9, 0.72, -0.8], [1.5, 0.84, 0.6, -0.66], [2.1, 0.62, 0.42, -0.3], [2.42, 0.3, 0.24, -0.02]], morado, M.LISA, 14, 2.2)
	M.b(s, Vector3(0.36, 1.5, -1.22), Vector3(0.3, 0.3, 0.04), Color(0.95, 0.8, 0.2))
	M.b(s, Vector3(-0.3, 1.2, -1.42), Vector3(0.26, 0.26, 0.04), Color(0.2, 0.7, 0.4))
	# el brazo que se apoya en la nube
	M.t(s, Vector3(0.5, 2.0, 0.05), Vector3(0.78, 1.5, 0.55), 0.18, 0.15, naranja, 10, M.LISA)
	M.t(s, Vector3(0.78, 1.5, 0.55), Vector3(0.58, 1.42, 1.1), 0.16, 0.2, naranja, 10, M.LISA)
	M.bola(s, Vector3(0.55, 1.42, 1.22), Vector3(0.14, 0.1, 0.17), piel_v, 8, M.LISA)
	for k in 4:
		M.t(s, Vector3(0.46 + k * 0.065, 1.42, 1.32), Vector3(0.44 + k * 0.075, 1.32, 1.5), 0.034, 0.012, piel_v, 5, M.LISA)
	# cabeza: cara verde, barbilla, narizota con verruga, dos ojos y un diente
	M.bola(s, Vector3(0, 2.72, 0.42), Vector3(0.44, 0.47, 0.46), piel_v, 16, M.LISA)
	M.t(s, Vector3(0, 2.5, 0.66), Vector3(0, 2.27, 1.02), 0.21, 0.07, piel_v, 10, M.LISA)
	M.bola(s, Vector3(0, 2.26, 1.03), Vector3(0.075, 0.075, 0.075), piel_v, 8, M.LISA)
	M.t(s, Vector3(0, 2.84, 0.76), Vector3(0, 2.72, 1.18), 0.15, 0.085, piel_v * 1.08, 10, M.LISA)
	M.t(s, Vector3(0, 2.72, 1.18), Vector3(0, 2.56, 1.36), 0.085, 0.035, piel_v * 1.08, 10, M.LISA)
	M.bola(s, Vector3(0.09, 2.83, 1.03), Vector3(0.045, 0.045, 0.045), Color(0.55, 0.3, 0.15), 6, M.LISA)
	M.co(s, Vector3(0, 2.46, 0.87), Vector3(0.2, 0, 0), Vector3(0, 0.06, 0.03), Vector3(0, -0.03, 0.05), Color(0.25, 0.04, 0.05), M.LISA)
	M.b(s, Vector3(0.07, 2.5, 0.93), Vector3(0.06, 0.08, 0.04), Color(0.98, 0.95, 0.8))
	M.b(s, Vector3(-0.09, 2.43, 0.94), Vector3(0.05, 0.07, 0.04), Color(0.98, 0.95, 0.8))
	for l in [-1.0, 1.0]:
		M.bola(s, Vector3(l * 0.19, 2.88, 0.76), Vector3(0.13, 0.14, 0.12), Color(1.0, 0.98, 0.9), 10, M.LISA)
		M.bola(s, Vector3(l * 0.17, 2.87, 0.86), Vector3(0.055, 0.06, 0.045), Color(0.05, 0.05, 0.05), 8, M.LISA)
		M.co(s, Vector3(l * 0.2, 3.04, 0.8), Vector3(0.14, -0.05 * l, 0), Vector3(0, 0.03, 0), Vector3(0, 0, 0.05), pelo, M.LISA)
		M.bola(s, Vector3(l * 0.3, 2.62, 0.7), Vector3(0.12, 0.1, 0.1), Color(0.75, 0.55, 0.3), 8, M.LISA)
		# mechones
		for k in 4:
			var a := 0.35 + k * 0.42
			var p := Vector3(l * 0.42 * sin(a + 0.4), 2.98, 0.42 - 0.44 * cos(PI - a) * -1.0)
			manguera(s, [Vector3(l * 0.36, 3.0, 0.5 - k * 0.22), Vector3(l * (0.52 + 0.03 * k), 2.6, 0.45 - k * 0.24), Vector3(l * (0.46 + 0.08 * k), 2.15 - 0.08 * k, 0.32 - k * 0.27)], 0.075, pelo, 6, M.LISA)
	# sombrero: ala ancha, cinta con hebilla, y la punta doblada con una estrella colgando
	torno(s, Vector3(0, 3.06, 0.36), [[-0.06, 0.02], [-0.05, 0.86], [0.0, 0.92], [0.05, 0.86], [0.08, 0.46]], morado, M.LISA, 20, 1.0, 1.08)
	torno(s, Vector3(0, 3.1, 0.34), [[0.0, 0.47], [0.2, 0.43]], naranja, M.LISA, 18)
	torno(s, Vector3(0, 3.3, 0.33), [[0.0, 0.43], [0.4, 0.31], [0.62, 0.24]], morado, M.LISA, 16)
	manguera(s, [Vector3(0, 3.85, 0.33), Vector3(0.05, 4.2, 0.18), Vector3(0.16, 4.38, -0.12), Vector3(0.24, 4.3, -0.42)], 0.19, morado, 10, M.LISA)
	M.t(s, Vector3(0.24, 4.3, -0.42), Vector3(0.28, 4.05, -0.66), 0.19, 0.03, morado, 10, M.LISA)
	M.bola(s, Vector3(0.28, 3.98, -0.68), Vector3(0.08, 0.08, 0.08), Color(1.0, 0.85, 0.3, 0.75), 8, M.LISA)
	M.b(s, Vector3(0, 3.2, 0.79), Vector3(0.2, 0.17, 0.05), Color(0.98, 0.8, 0.25))
	for q in [[0.2, 3.45, 0.62], [-0.16, 3.62, 0.56], [-0.3, 3.4, 0.5]]:
		M.co(s, Vector3(q[0], q[1], q[2]), Vector3(0.05, 0.05, 0), Vector3(-0.05, 0.05, 0), Vector3(0, 0, 0.02), Color(1.0, 0.85, 0.3), M.LISA)
	# el gato negro, subido atrás
	var g := Vector3(-0.3, 1.62, -1.45)
	M.bola(s, g, Vector3(0.17, 0.2, 0.26), NEGRO, 9, M.LISA)
	M.bola(s, g + Vector3(0, 0.27, 0.2), Vector3(0.15, 0.14, 0.14), NEGRO, 9, M.LISA)
	for l in [-1.0, 1.0]:
		M.t(s, g + Vector3(l * 0.08, 0.36, 0.2), g + Vector3(l * 0.11, 0.5, 0.2), 0.05, 0.005, NEGRO, 5)
		M.bola(s, g + Vector3(l * 0.06, 0.29, 0.32), Vector3(0.035, 0.04, 0.02), Color(0.7, 1.0, 0.2, 0.75), 6, M.LISA)
	manguera(s, [g + Vector3(0, 0, -0.24), g + Vector3(0.05, 0.25, -0.42), g + Vector3(0.0, 0.55, -0.36)], 0.035, NEGRO, 6)
	info["radio"] = 0.32
	info["techo"] = 3.4
	info["capo"] = 1.3
	info["ruedas"] = [Vector3(0.72, 0.32, 1.1), Vector3(-0.72, 0.32, 1.1), Vector3(0.72, 0.32, -1.3), Vector3(-0.72, 0.32, -1.3)]
	info["escapes"] = [Vector3(0.5, 0.6, -1.95)]
	info["ancho_rueda"] = 0.24
	info["largo"] = 4.1
	info["ancho"] = 1.95


## La escoba con su brazo: origen en el hombro derecho
static func _escoba(s: RefCounted) -> void:
	var piel_v := Color(0.5, 0.68, 0.3)
	M.t(s, Vector3(0.2, 0.0, -0.25), Vector3(-0.12, -0.1, 0.35), 0.19, 0.2, Color(0.98, 0.52, 0.1), 10, M.LISA)
	M.bola(s, Vector3(-0.16, -0.08, 0.5), Vector3(0.14, 0.13, 0.15), piel_v, 8, M.LISA)
	# palo y ramas
	M.t(s, Vector3(0.05, -0.2, 0.1), Vector3(-0.72, 0.4, 1.9), 0.04, 0.045, Color(0.72, 0.48, 0.26), 8, M.MADERA)
	var d := Vector3(-0.77, 0.6, 1.8).normalized()
	var p := Vector3(-0.72, 0.4, 1.9)
	M.t(s, p, p + d * 0.2, 0.09, 0.14, Color(0.85, 0.2, 0.15), 10, M.LISA)
	M.t(s, p + d * 0.2, p + d * 0.95, 0.15, 0.36, Color(0.93, 0.74, 0.32), 12, M.MADERA, M.MADERA)
	for k in 9:
		var a := k * TAU / 9.0
		var x := d.cross(Vector3.UP).normalized() * cos(a) + d.cross(Vector3.UP).normalized().cross(d) * sin(a)
		M.t(s, p + d * 0.7 + x * 0.24, p + d * 1.25 + x * (0.34 + 0.05 * (k % 3)), 0.05, 0.008, Color(0.85, 0.64, 0.26), 4, M.MADERA)


## Vagón: origen en el suelo, en su centro
static func _vagon(s: RefCounted, i: int) -> void:
	var c1: Color = [Color(0.55, 0.25, 0.78), Color(0.97, 0.5, 0.12), Color(0.2, 0.72, 0.36)][i % 3]
	var c2: Color = [Color(1.0, 0.35, 0.6), Color(0.98, 0.82, 0.2), Color(0.3, 0.7, 0.98)][i % 3]
	var L := VAGON_L
	M.b(s, Vector3(0, 0.42, 0), Vector3(1.3, 0.16, L * 0.96), NEGRO)
	M.t(s, Vector3(0, 0.46, L * 0.45), Vector3(0, 0.46, L * 0.5 + VAGON_HUECO), 0.06, 0.06, GRIS, 8)
	for l in [-1.0, 1.0]:
		for z in [-0.8, 0.8]:
			M.rueda(s, Vector3(l * 0.66, 0.28, z), Vector3(l, 0, 0), 0.28, 0.18, 7, M.BANDA_LISA, 9)
		# costado abombado con festones: dos paños por lado
		var pp := PackedVector3Array()
		var tt := PackedVector2Array()
		for q in [[0.42, 0.62], [0.6, 0.86], [0.9, 0.95], [1.18, 0.9], [1.3, 0.8]]:
			for k in 9:
				var u := k / 8.0
				var z := (u - 0.5) * L * 0.98
				var ola := 0.07 * absf(sin(u * PI * 4.0)) if float(q[0]) > 1.0 else 0.0
				pp.push_back(Vector3(l * (float(q[1]) - 0.1 * pow(absf(u - 0.5) * 2.0, 4.0)), float(q[0]) + ola, z))
				tt.push_back(M.uv(M.LISA, u, 1.0 - float(q[0]) / 1.4))
		s.piel(pp, tt, 9, 5, c1, Vector3(l, 0, 0))
		s.cuad(Vector3(l * 0.72, 1.3, -L * 0.46), Vector3(l * 0.72, 1.3, L * 0.46), Vector3(l * 0.6, 0.6, L * 0.46), Vector3(l * 0.6, 0.6, -L * 0.46), Color(0.2, 0.12, 0.25), M.LISA, Vector3(-l, 0, 0))
		# medallón, estrellas y bombillas
		for z in [-0.62, 0.62]:
			M.co(s, Vector3(l * 0.955, 0.9, z), Vector3(0.02, 0, 0), Vector3(0, 0.2, 0.2) * 0.9, Vector3(0, -0.2, 0.2) * 0.9, c2, M.LISA)
			M.bola(s, Vector3(l * 0.975, 0.9, z), Vector3(0.04, 0.1, 0.1), Color(1, 1, 0.92), 5, M.LISA)
		for k in 8:
			M.bola(s, Vector3(l * 0.86, 1.34 + 0.05 * absf(sin(k * 1.4)), (k - 3.5) * 0.34), Vector3(0.05, 0.05, 0.05), [Color(1.0, 0.85, 0.3, 0.75), Color(1.0, 0.4, 0.6, 0.75), Color(0.45, 0.9, 1.0, 0.75)][k % 3], 4, M.LISA)
	# frente y trasera
	for f in [-1.0, 1.0]:
		M.b(s, Vector3(0, 0.88, f * L * 0.47), Vector3(1.62, 0.9, 0.12), c2, 0, 0, 0.08, false, M.LISA)
		M.t(s, Vector3(0, 1.0, f * L * 0.5), Vector3(0, 1.0, f * L * 0.53), 0.24, 0.24, Color(1, 1, 0.92), 14, M.LISA, M.LISA)
	# dos bancos con la chavalería, brazos en alto
	for b in 2:
		var z := 0.5 - b * 1.15
		M.b(s, Vector3(0, 0.78, z - 0.3), Vector3(1.3, 0.16, 0.45), Color(0.85, 0.15, 0.2), 0, 0, 0, false, M.CUERO)
		M.b(s, Vector3(0, 1.08, z - 0.52), Vector3(1.3, 0.5, 0.1), Color(0.85, 0.15, 0.2), 0, 0, 0, false, M.CUERO)
		M.t(s, Vector3(-0.68, 1.22, z + 0.12), Vector3(0.68, 1.22, z + 0.12), 0.03, 0.03, M.C_CROMO, 6)
		for l in [-1.0, 1.0]:
			var q := Vector3(l * 0.34, 0.86, z - 0.22)
			var ropa: Color = [Color(0.95, 0.3, 0.25), Color(0.25, 0.55, 0.95), Color(0.98, 0.8, 0.2), Color(0.3, 0.75, 0.45), Color(0.95, 0.5, 0.75), Color(0.95, 0.95, 0.95)][(i * 4 + b * 2 + int(l > 0.0)) % 6]
			var tez: Color = [Color(0.93, 0.72, 0.56), Color(0.62, 0.42, 0.3), Color(0.98, 0.8, 0.66)][(i + b + int(l > 0.0)) % 3]
			var pel: Color = [Color(0.25, 0.14, 0.08), Color(0.08, 0.07, 0.07), Color(0.85, 0.6, 0.25), Color(0.6, 0.25, 0.1)][(i * 3 + b + int(l > 0.0) * 2) % 4]
			M.t(s, q, q + Vector3(0, 0.42, 0), 0.17, 0.13, ropa, 8, M.LISA)
			M.bola(s, q + Vector3(0, 0.6, 0.02), Vector3(0.15, 0.17, 0.16), tez, 7, M.LISA)
			M.bola(s, q + Vector3(0, 0.66, -0.03), Vector3(0.165, 0.15, 0.165), pel, 7, M.LISA)
			M.bola(s, q + Vector3(0, 0.54, 0.155), Vector3(0.06, 0.045, 0.03), Color(0.35, 0.06, 0.06), 4, M.LISA)
			for e in [-1.0, 1.0]:
				M.bola(s, q + Vector3(e * 0.055, 0.63, 0.155), Vector3(0.022, 0.028, 0.02), Color(0.05, 0.05, 0.05), 4, M.LISA)
				M.t(s, q + Vector3(e * 0.14, 0.36, 0), q + Vector3(e * 0.3, 0.74, 0.06), 0.05, 0.04, ropa, 5, M.LISA)
				M.bola(s, q + Vector3(e * 0.31, 0.78, 0.06), Vector3(0.05, 0.055, 0.05), tez, 4, M.LISA)


# ------------------------------------------------------------------ tanque tortuga

static func _tortuga(s: RefCounted, info: Dictionary) -> void:
	var piel_v := Color(0.46, 0.55, 0.3)
	var hueso := Color(0.86, 0.8, 0.62)
	# cuatro patas: orugas cortas, cada una por su lado
	for l in [-1.0, 1.0]:
		for z in [1.2, -1.25]:
			var x: float = l * 1.32
			var pf := M.perfil_oruga(-0.72, 0.72, 0.36, 5)
			var pq: Array = []
			for q in pf:
				pq.append([float(q[0]) + z, q[1]])
			M.oruga(s, x, 0.52, pq, 0.06)
			for k in 3:
				var zr: float = z + (k - 1) * 0.42
				M.t(s, Vector3(x + l * 0.24, 0.36, zr), Vector3(x + l * 0.32, 0.36, zr), 0.24, 0.23, Color.WHITE, 12, M.METAL, M.cara_rueda(7))
			M.bola(s, Vector3(l * 1.12, 0.86, z), Vector3(0.44, 0.3, 0.5), piel_v, 10, M.CUERO)
	# panza y falda del caparazón
	torno(s, Vector3(0, 0.62, 0), [[0.0, 0.5], [0.0, 1.35], [0.22, 1.62], [0.4, 1.72]], hueso, M.LISA, 24, 0.95, 1.22)
	torno(s, Vector3(0, 0.98, 0), [[0.0, 1.74], [0.1, 1.86], [0.24, 1.8], [0.34, 1.66]], Color(0.25, 0.28, 0.2), M.PLASTICO, 24, 0.95, 1.22)
	# bóveda: media esfera pintada, y encima las placas (una en el centro, seis alrededor y doce abajo)
	torno(s, Vector3(0, 1.28, 0), [[0.0, 1.68], [0.42, 1.6], [0.85, 1.3], [1.15, 0.86], [1.3, 0.42], [1.34, 0.02]], Color(0.2, 0.22, 0.17), M.PLASTICO, 24, 0.95, 1.22)
	var sitio := func(a: float, e: float) -> Vector3:      # punto de la bóveda
		return Vector3(cos(a) * cos(e) * 1.72 * 0.95, 1.28 + sin(e) * 1.4, sin(a) * cos(e) * 1.72 * 1.22)
	for an in [[1, 1.5708, 0.0, 0.5], [6, 0.98, 0.0, 0.5], [11, 0.42, 0.28, 0.5]]:
		for k in int(an[0]):
			var a := TAU * k / int(an[0]) + float(an[2])
			var c: Vector3 = sitio.call(a, an[1])
			var nn := Vector3(c.x / 0.9, (c.y - 1.28) * 1.35, c.z / 1.49).normalized()
			var x := (Vector3.UP if absf(nn.y) < 0.95 else Vector3(0, 0, 1)).cross(nn).normalized()
			var y := nn.cross(x)
			var R: float = an[3]
			# placa hexagonal en tres escalones
			for q in [[1.0, 0.82, 0.0, 0.07, M.PINTA], [0.82, 0.5, 0.07, 0.11, M.PINTA], [0.5, 0.0, 0.112, 0.112, hueso]]:
				for i in 6:
					var b0 := TAU * i / 6.0
					var b1 := TAU * (i + 1) / 6.0
					var p0 := x * cos(b0) + y * sin(b0)
					var p1 := x * cos(b1) + y * sin(b1)
					s.cuad(c + p0 * R * float(q[0]) + nn * float(q[2]), c + p1 * R * float(q[0]) + nn * float(q[2]), c + p1 * R * float(q[1]) + nn * float(q[3]), c + p0 * R * float(q[1]) + nn * float(q[3]), q[4], M.PANEL if q[4] != hueso else M.LISA, nn + (p0 + p1) * 0.3)
	# escotilla con el conductor asomado, antena con banderín y rabo
	M.t(s, Vector3(0, 2.7, 0), Vector3(0, 2.82, 0), 0.34, 0.32, GRIS, 14)
	M.bola(s, Vector3(0, 3.0, 0), Vector3(0.19, 0.21, 0.2), Color(0.93, 0.72, 0.56), 10, M.LISA)
	M.bola(s, Vector3(0, 3.07, -0.01), Vector3(0.22, 0.19, 0.23), Color(0.3, 0.34, 0.2), 10, M.LISA)
	M.b(s, Vector3(0, 3.02, 0.18), Vector3(0.3, 0.1, 0.06), M.C_CRISTAL)
	M.t(s, Vector3(-0.75, 2.35, -0.9), Vector3(-0.85, 4.0, -1.15), 0.02, 0.01, NEGRO, 5)
	for l in [-1.0, 1.0]:
		s.trian(Vector3(-0.84, 3.95, -1.14), Vector3(-0.82, 3.55, -1.08), Vector3(-0.86, 3.75, -1.7), Color(0.95, 0.25, 0.15), M.LISA, Vector3(l, 0, 0))
	M.t(s, Vector3(0, 0.95, -1.95), Vector3(0, 0.8, -2.55), 0.2, 0.03, piel_v, 8, M.CUERO)
	for l in [-1.0, 1.0]:
		M.t(s, Vector3(l * 0.55, 0.95, -1.9), Vector3(l * 0.55, 1.05, -2.25), 0.09, 0.09, M.C_CROMO, 10, M.CROMO_C, M.PLASTICO)
		M.b(s, Vector3(l * 0.95, 0.95, -1.82), Vector3(0.2, 0.12, 0.05), M.C_ROJO)
	info["radio"] = 0.4
	info["techo"] = 2.95
	info["capo"] = 1.5
	info["ruedas"] = [Vector3(1.32, 0.4, 1.2), Vector3(-1.32, 0.4, 1.2), Vector3(1.32, 0.4, -1.25), Vector3(-1.32, 0.4, -1.25)]
	info["escapes"] = [Vector3(0.55, 1.05, -2.3), Vector3(-0.55, 1.05, -2.3)]
	info["ancho_rueda"] = 0.5
	info["largo"] = 4.9
	info["ancho"] = 3.2
	info["ruedas_visibles"] = false
	info["orugas_propias"] = true


## Cabeza con el cañón en la boca: origen en el cuello
static func _cabeza_tortuga(s: RefCounted) -> void:
	var piel_v := Color(0.46, 0.55, 0.3)
	for k in 3:
		M.t(s, Vector3(0, -0.12 + k * 0.05, -0.1 + k * 0.2), Vector3(0, -0.08 + k * 0.05, 0.12 + k * 0.2), 0.36 - k * 0.02, 0.33, piel_v * (0.9 + 0.05 * k), 12, M.CUERO)
	casco(s, [[0.4, 0.05, 0.26, 0.26], [0.6, 0.12, 0.44, 0.38], [0.95, 0.12, 0.46, 0.38], [1.25, 0.06, 0.36, 0.3], [1.42, 0.02, 0.26, 0.22]], piel_v, M.CUERO, 14, 2.3)
	# casco de chapa con remaches
	casco(s, [[0.5, 0.22, 0.4, 0.33], [0.62, 0.26, 0.47, 0.37], [0.98, 0.26, 0.48, 0.36], [1.06, 0.26, 0.44, 0.32]], M.PINTA, M.PANEL, 14, 2.4)
	for l in [-1.0, 1.0]:
		M.bola(s, Vector3(l * 0.33, 0.24, 1.16), Vector3(0.13, 0.15, 0.13), Color(1.0, 0.98, 0.9), 10, M.LISA)
		M.bola(s, Vector3(l * 0.36, 0.23, 1.26), Vector3(0.06, 0.07, 0.05), NEGRO, 8, M.LISA)
		M.co(s, Vector3(l * 0.33, 0.38, 1.17), Vector3(0.15, -0.04 * l, 0), Vector3(0, 0.035, 0), Vector3(0, 0, 0.12), piel_v * 0.8, M.CUERO)
	# cañón
	M.t(s, Vector3(0, -0.02, 1.3), Vector3(0, -0.02, 1.95), 0.17, 0.15, GRIS, 14)
	M.t(s, Vector3(0, -0.02, 1.95), Vector3(0, -0.02, 2.2), 0.22, 0.24, GRIS, 14, M.METAL, M.METAL)
	disco(s, Vector3(0, -0.02, 2.205), 0.15, Vector3(0, 0, 1), Color(0.01, 0.01, 0.01), M.LISA, 12)
	M.t(s, Vector3(0, -0.02, 1.5), Vector3(0, -0.02, 1.58), 0.2, 0.2, Color(0.85, 0.65, 0.2), 14, M.CROMO_C)


# ------------------------------------------------------------------ tanque tetera

static func _tetera(s: RefCounted, info: Dictionary) -> void:
	var laton := Color(0.85, 0.64, 0.2)
	# orugas y bastidor con el hornillo
	for l in [-1.0, 1.0]:
		M.oruga(s, l * 1.02, 0.46, M.perfil_oruga(-1.75, 1.75, 0.42, 6), 0.06)
		for k in 5:
			var z := -1.3 + k * 0.65
			M.t(s, Vector3(l * 1.23, 0.4, z), Vector3(l * 1.3, 0.4, z), 0.3, 0.29, Color.WHITE, 12, M.METAL, M.cara_rueda(9))
		M.b(s, Vector3(l * 1.02, 0.92, 0), Vector3(0.62, 0.07, 3.6), M.PINTA, 0.1, 0.1, 0.0, true)
		M.t(s, Vector3(l * 0.95, 1.05, 1.55), Vector3(l * 0.95, 1.05, 1.72), 0.15, 0.17, M.C_CROMO, 12, M.CROMO_C, M.FARO_R)
		M.b(s, Vector3(l * 0.95, 1.05, -1.75), Vector3(0.24, 0.12, 0.05), M.C_ROJO)
	M.redonda(s, Vector3(0, 0.75, 0), Vector3(1.7, 0.42, 3.0), 0.2, GRIS)
	# hornillo: corona de llamas azules
	M.t(s, Vector3(0, 0.95, -0.1), Vector3(0, 1.1, -0.1), 0.95, 0.9, NEGRO, 20)
	for k in 14:
		var a := k * TAU / 14.0
		var p := Vector3(cos(a) * 0.86, 1.08, -0.1 + sin(a) * 0.86)
		M.t(s, p, p + Vector3(cos(a) * 0.05, 0.24, sin(a) * 0.05), 0.075, 0.01, Color(0.35, 0.65, 1.0, 0.75), 5, M.LISA)
	# la tetera: barriga de porcelana pintada, con una franja de flores y filetes de latón
	var c := Vector3(0, 0, -0.1)
	torno(s, c, [[1.22, 0.62], [1.26, 0.86], [1.5, 1.14], [1.85, 1.3]], M.PINTA, M.ESMALTE, 26)
	torno(s, c, [[1.85, 1.305], [2.15, 1.36], [2.5, 1.33]], Color.WHITE, M.FLORES, 26)
	torno(s, c, [[2.5, 1.325], [2.85, 1.2], [3.2, 0.95], [3.45, 0.74], [3.5, 0.72]], M.PINTA, M.ESMALTE, 26)
	for q in [[1.86, 1.32], [2.49, 1.345], [3.5, 0.74]]:
		torno(s, c, [[float(q[0]) - 0.035, float(q[1]) - 0.02], [q[0], float(q[1]) + 0.025], [float(q[0]) + 0.035, float(q[1]) - 0.02]], laton, M.CROMO_C, 26)
	# el pitorro es el cañón
	manguera_c(s, [[Vector3(0, 1.75, 1.0), 0.42], [Vector3(0, 1.95, 1.45), 0.33], [Vector3(0, 2.35, 1.8), 0.26], [Vector3(0, 2.85, 2.1), 0.22], [Vector3(0, 3.1, 2.35), 0.24]], M.PINTA, M.ESMALTE)
	M.t(s, Vector3(0, 3.06, 2.32), Vector3(0, 3.24, 2.52), 0.27, 0.29, laton, 16, M.CROMO_C, M.CROMO_C)
	disco(s, Vector3(0, 3.245, 2.525), 0.2, Vector3(0, 0.67, 0.74), Color(0.02, 0.02, 0.02), M.LISA, 12)
	# asa, etiqueta de la bolsita de té y mirilla
	manguera(s, [Vector3(0, 3.1, -1.05), Vector3(0, 3.35, -1.5), Vector3(0, 3.1, -1.95), Vector3(0, 2.5, -2.08), Vector3(0, 1.95, -1.8), Vector3(0, 1.75, -1.3)], 0.12, M.PINTA, 10, M.ESMALTE)
	for q in [Vector3(0, 3.35, -1.5), Vector3(0, 1.95, -1.8)]:
		M.bola(s, q, Vector3(0.17, 0.17, 0.17), laton, 10, M.CROMO_C)
	manguera(s, [Vector3(0.6, 3.52, 0.3), Vector3(1.0, 3.3, 0.5), Vector3(1.38, 2.75, 0.62)], 0.018, Color(0.95, 0.95, 0.9), 4, M.LISA)
	M.co(s, Vector3(1.42, 2.48, 0.64), Vector3(0.012, 0.03, 0), Vector3(-0.07, 0.26, 0), Vector3(0, 0, 0.21), Color(0.96, 0.9, 0.55), M.LISA)
	M.co(s, Vector3(1.436, 2.48, 0.64), Vector3(0.006, 0, 0), Vector3(-0.045, 0.17, 0), Vector3(0, 0, 0.13), Color(0.3, 0.62, 0.25), M.LISA)
	M.b(s, Vector3(0, 2.72, 1.12), Vector3(0.7, 0.24, 0.3), laton, 0, 0, 0.04, false, M.CROMO_C)
	M.b(s, Vector3(0, 2.72, 1.275), Vector3(0.52, 0.11, 0.03), M.C_CRISTAL)
	M.t(s, Vector3(-0.85, 2.95, -0.7), Vector3(-0.95, 4.6, -0.95), 0.02, 0.01, NEGRO, 5)
	info["radio"] = 0.42
	info["techo"] = 4.15
	info["capo"] = 1.5
	info["ruedas"] = [Vector3(1.02, 0.42, 1.3), Vector3(-1.02, 0.42, 1.3), Vector3(1.02, 0.42, -1.3), Vector3(-1.02, 0.42, -1.3)]
	info["escapes"] = [Vector3(0, 3.35, 2.62)]
	info["ancho_rueda"] = 0.46
	info["largo"] = 4.4
	info["ancho"] = 2.6
	info["ruedas_visibles"] = false
	info["orugas_propias"] = true


## Tubo curvo de grosor variable: [punto, radio]
static func manguera_c(s: RefCounted, p: Array, col: Color, k: Rect2, lados := 14) -> void:
	if s.simple:
		lados = 7
	var pp := PackedVector3Array()
	var tt := PackedVector2Array()
	for j in p.size():
		var d := ((p[mini(p.size() - 1, j + 1)][0] as Vector3) - (p[maxi(0, j - 1)][0] as Vector3)).normalized()
		var x := Vector3.RIGHT
		var y := d.cross(x).normalized()
		for i in lados + 1:
			var a := TAU * i / lados
			pp.push_back((p[j][0] as Vector3) + (x * cos(a) + y * sin(a)) * float(p[j][1]))
			tt.push_back(M.uv(k, absf(fposmod(float(i) / lados * 2.0, 2.0) - 1.0), float(j) / (p.size() - 1)))
	var jm := p.size() / 2
	var im := (lados + 1) / 2
	s.piel(pp, tt, lados + 1, p.size(), col, pp[jm * (lados + 1) + im] - (p[jm][0] as Vector3))


static func _tapa(s: RefCounted) -> void:
	var laton := Color(0.85, 0.64, 0.2)
	torno(s, Vector3.ZERO, [[-0.08, 0.68], [0.0, 0.76], [0.06, 0.72], [0.22, 0.46], [0.3, 0.16]], M.PINTA, M.ESMALTE, 24)
	M.t(s, Vector3(0, 0.28, 0), Vector3(0, 0.38, 0), 0.09, 0.07, laton, 10, M.CROMO_C)
	M.bola(s, Vector3(0, 0.48, 0), Vector3(0.15, 0.14, 0.15), laton, 12, M.CROMO_C)


# ------------------------------------------------------------------ furgoneta cazatormentas

static func _tormentas(s: RefCounted, info: Dictionary) -> void:
	var amar := Color(1.0, 0.76, 0.1)
	var r := 0.44
	# caja: morro corto y techo alto
	casco(s, [[2.42, 1.0, 0.72, 0.3], [2.36, 1.02, 0.9, 0.4], [2.0, 1.06, 0.98, 0.5], [1.7, 1.14, 1.0, 0.6]], M.PINTA, M.PANEL, 20, 4.0)
	M.redonda(s, Vector3(0, 1.62, -0.42), Vector3(2.02, 1.9, 4.3), 0.24, M.PINTA, [], 0.0, 0.0, 3)
	M.co(s, Vector3(0, 2.02, 1.74), Vector3(0.86, 0, 0), Vector3(0, 0.4, -0.13), Vector3(0, 0.02, 0.05), Color.WHITE, M.PARABRISAS)
	for l in [-1.0, 1.0]:
		var x: float = l * 1.016
		# franja de peligro, puerta, ventanas y corredera
		s.cuad(Vector3(x, 1.0, 1.55 * l), Vector3(x, 1.0, -2.5 * l) if l > 0.0 else Vector3(x, 1.0, 1.55), Vector3(x, 1.24, -2.5) if l > 0.0 else Vector3(x, 1.24, 1.55), Vector3(x, 1.24, 1.55) if l > 0.0 else Vector3(x, 1.24, -2.5), amar, M.LISA, Vector3(l, 0, 0))
		for k in 10:
			var z := 1.4 - k * 0.42
			s.cuad(Vector3(x * 1.002, 1.0, z), Vector3(x * 1.002, 1.0, z - 0.2), Vector3(x * 1.002, 1.24, z - 0.36), Vector3(x * 1.002, 1.24, z - 0.16), NEGRO, M.LISA, Vector3(l, 0, 0))
		s.cuad(Vector3(x, 1.62, 1.3 * l + (0.0 if l > 0.0 else 1.9)), Vector3(x, 1.62, 0.6), Vector3(x, 2.25, 0.6), Vector3(x, 2.25, 1.3 * l + (0.0 if l > 0.0 else 1.9)), Color.WHITE, M.VIDRIO, Vector3(l, 0, 0))
		for z in [-0.35, -1.45]:
			s.cuad(Vector3(x, 1.68, z + 0.42 * l), Vector3(x, 1.68, z - 0.42 * l), Vector3(x, 2.2, z - 0.42 * l), Vector3(x, 2.2, z + 0.42 * l), Color.WHITE, M.VIDRIO, Vector3(l, 0, 0))
		# jaula contra el granizo
		for k in 7:
			M.t(s, Vector3(l * 1.1, 1.55, 1.3 - k * 0.55), Vector3(l * 1.1, 2.45, 1.25 - k * 0.55), 0.022, 0.022, NEGRO, 5)
		for y in [1.55, 2.0, 2.45]:
			M.t(s, Vector3(l * 1.1, y, 1.32), Vector3(l * 1.1, y, -2.05), 0.026, 0.026, NEGRO, 5)
		# faros, retrovisor, estribo y aleta
		M.t(s, Vector3(l * 0.66, 1.05, 2.3), Vector3(l * 0.66, 1.05, 2.46), 0.18, 0.2, M.C_CROMO, 14, M.CROMO_C, M.FARO_R)
		M.b(s, Vector3(l * 0.66, 0.78, 2.4), Vector3(0.24, 0.1, 0.08), AMBAR, 0, 0, 0, false, M.INTERMITENTE)
		M.b(s, Vector3(l * 0.9, 1.25, -2.58), Vector3(0.16, 0.5, 0.05), Color.WHITE, 0, 0, 0, false, M.PILOTO_V)
		M.b(s, Vector3(l * 1.24, 1.9, 1.5), Vector3(0.2, 0.34, 0.08), NEGRO)
		M.b(s, Vector3(l * 1.08, 0.52, -0.1), Vector3(0.26, 0.07, 1.7), Color.WHITE, 0, 0, 0, false, M.DIAMANTE)
		for z in [1.45, -1.6]:
			for k in 7:
				var a := PI * (0.02 + 0.96 * k / 7.0)
				var b := PI * (0.02 + 0.96 * (k + 1) / 7.0)
				var pa := Vector3(l * 1.06, r + sin(a) * 0.56, z + cos(a) * 0.56)
				var pb := Vector3(l * 1.06, r + sin(b) * 0.56, z + cos(b) * 0.56)
				M.co(s, (pa + pb) * 0.5, Vector3(0.12, 0, 0), (pb - pa) * 0.52, (pa + pb).cross(Vector3.RIGHT).normalized() * 0.02, NEGRO, M.PLASTICO)
	s.cuad(Vector3(-0.5, 0.86, 2.435), Vector3(0.5, 0.86, 2.435), Vector3(0.5, 1.24, 2.435), Vector3(-0.5, 1.24, 2.435), Color.WHITE, M.PANAL, Vector3(0, 0, 1))
	M.b(s, Vector3(0, 0.6, 2.5), Vector3(2.0, 0.2, 0.16), GRIS)
	M.b(s, Vector3(0, 0.6, -2.62), Vector3(2.0, 0.2, 0.16), GRIS)
	M.t(s, Vector3(-0.75, 0.75, 2.6), Vector3(-0.75, 1.35, 2.6), 0.04, 0.04, NEGRO, 6)
	M.t(s, Vector3(0.75, 0.75, 2.6), Vector3(0.75, 1.35, 2.6), 0.04, 0.04, NEGRO, 6)
	M.t(s, Vector3(-0.75, 1.35, 2.6), Vector3(0.75, 1.35, 2.6), 0.04, 0.04, NEGRO, 6)
	s.cuad(Vector3(0.85, 0.85, -2.585), Vector3(-0.85, 0.85, -2.585), Vector3(-0.85, 2.4, -2.585), Vector3(0.85, 2.4, -2.585), M.PINTA, M.CORREDERA, Vector3(0, 0, -1))
	M.b(s, Vector3(0, 0.52, 0), Vector3(1.6, 0.2, 4.6), NEGRO)
	# techo: baca, bobina de Tesla, cajas de instrumentos, globo sonda y luces
	var y := 2.6
	for x in [-0.86, 0.86]:
		M.t(s, Vector3(x, y + 0.1, 1.2), Vector3(x, y + 0.1, -2.4), 0.03, 0.03, NEGRO, 6)
	for k in 6:
		M.t(s, Vector3(-0.86, y + 0.1, 1.1 - k * 0.68), Vector3(0.86, y + 0.1, 1.1 - k * 0.68), 0.025, 0.025, NEGRO, 5)
	M.b(s, Vector3(-0.35, y + 0.28, -0.35), Vector3(0.72, 0.34, 0.6), Color(0.9, 0.9, 0.92), 0, 0, 0, false, M.ACANALADO)
	M.t(s, Vector3(0, y, -1.35), Vector3(0, y + 0.28, -1.35), 0.14, 0.12, GRIS, 10)
	# bobina
	var bo := Vector3(-0.45, y + 0.12, 0.6)
	M.t(s, bo, bo + Vector3(0, 0.12, 0), 0.26, 0.24, NEGRO, 14)
	M.t(s, bo + Vector3(0, 0.12, 0), bo + Vector3(0, 0.85, 0), 0.11, 0.1, Color(0.85, 0.42, 0.2), 12, M.RADIADOR)
	torno(s, bo + Vector3(0, 0.95, 0), [[-0.1, 0.12], [-0.08, 0.26], [0.0, 0.33], [0.08, 0.26], [0.1, 0.12]], M.C_CROMO, M.CROMO_C, 16)
	M.bola(s, bo + Vector3(0, 1.12, 0), Vector3(0.09, 0.09, 0.09), AZUL_LUZ, 8, M.LISA)
	# pararrayos y anemómetro
	M.t(s, Vector3(0.8, y, -2.3), Vector3(0.8, y + 2.1, -2.3), 0.025, 0.012, M.C_CROMO, 6)
	M.t(s, Vector3(0.72, y, 0.35), Vector3(0.72, y + 1.0, 0.35), 0.022, 0.022, NEGRO, 6)
	# globo sonda atado
	manguera(s, [Vector3(-0.8, y + 0.1, -2.1), Vector3(-0.9, y + 0.9, -2.3), Vector3(-0.85, y + 1.7, -2.6)], 0.01, Color(0.9, 0.9, 0.9), 4, M.LISA)
	M.bola(s, Vector3(-0.85, y + 2.2, -2.65), Vector3(0.42, 0.52, 0.42), Color(0.95, 0.95, 0.98), 12, M.LISA)
	M.b(s, Vector3(-0.87, y + 1.45, -2.52), Vector3(0.18, 0.18, 0.18), Color(0.95, 0.5, 0.1), 0, 0, 0, false, M.CARTON)
	for l in [-1.0, 1.0]:
		M.t(s, Vector3(l * 0.7, y + 0.02, 1.42), Vector3(l * 0.7, y + 0.2, 1.42), 0.1, 0.09, AMBAR, 10, M.LISA, M.LISA)
	M.b(s, Vector3(0, y + 0.08, 1.45), Vector3(0.9, 0.12, 0.1), M.C_FARO, 0, 0, 0, false, M.LED)
	info["radio"] = r
	info["techo"] = 2.75
	info["capo"] = 1.6
	info["ruedas"] = [Vector3(0.88, r, 1.45), Vector3(-0.88, r, 1.45), Vector3(0.88, r, -1.6), Vector3(-0.88, r, -1.6)]
	info["escapes"] = [Vector3(0.6, 0.45, -2.72)]
	info["ancho_rueda"] = 0.3
	info["largo"] = 5.2
	info["ancho"] = 2.1


static func _radar(s: RefCounted) -> void:
	M.t(s, Vector3(0, 0, 0), Vector3(0, 0.25, 0), 0.09, 0.09, GRIS, 10)
	# plato: casquete que mira hacia +z
	var pp := PackedVector3Array()
	var tt := PackedVector2Array()
	for j in 4:
		var q := j / 3.0
		for i in 17:
			var a := TAU * i / 16.0
			pp.push_back(Vector3(cos(a) * 0.62 * q, 0.55 + sin(a) * 0.62 * q, 0.02 + 0.22 * q * q))
			tt.push_back(M.uv(M.LISA, 0.5 + 0.45 * cos(a) * q, 0.5 + 0.45 * sin(a) * q))
	s.piel(pp, tt, 17, 4, Color(0.95, 0.95, 0.97), Vector3(0, 0, 1))
	for i in pp.size():
		pp[i].z -= 0.03
	s.piel(pp, tt, 17, 4, Color(0.6, 0.62, 0.66), Vector3(0, 0, -1))
	for k in 3:
		var a := k * TAU / 3.0 + 0.5
		M.t(s, Vector3(cos(a) * 0.5, 0.55 + sin(a) * 0.5, 0.2), Vector3(0, 0.55, 0.6), 0.012, 0.012, NEGRO, 4)
	M.t(s, Vector3(0, 0.55, 0.55), Vector3(0, 0.55, 0.68), 0.05, 0.04, Color(0.9, 0.25, 0.12), 8, M.LISA)
	M.b(s, Vector3(0, 0.42, -0.14), Vector3(0.26, 0.3, 0.2), GRIS)


static func _molinillo(s: RefCounted) -> void:
	for k in 3:
		var a := k * TAU / 3.0
		var d := Vector3(cos(a), 0, sin(a))
		M.t(s, Vector3.ZERO, d * 0.24, 0.012, 0.012, NEGRO, 4)
		M.t(s, d * 0.26 + Vector3(-sin(a), 0, cos(a)) * 0.05, d * 0.26 - Vector3(-sin(a), 0, cos(a)) * 0.05, 0.085, 0.03, Color(0.95, 0.3, 0.15), 8, M.LISA)


# ------------------------------------------------------------------ coche de récord

static func _record(s: RefCounted, info: Dictionary) -> void:
	var r := 0.46
	# fuselaje de aluminio con el lomo pintado
	casco(s, [[4.3, 0.52, 0.03, 0.03], [4.15, 0.52, 0.2, 0.12], [3.7, 0.55, 0.4, 0.23], [2.8, 0.6, 0.54, 0.33], [1.6, 0.66, 0.6, 0.41], [0.2, 0.7, 0.6, 0.45], [-1.2, 0.7, 0.55, 0.43], [-2.6, 0.66, 0.42, 0.34], [-3.7, 0.62, 0.24, 0.22], [-4.35, 0.6, 0.05, 0.06]], Color(0.94, 0.95, 0.97), M.METAL, 24, 2.5)
	casco(s, [[4.0, 0.62, 0.18, 0.12], [3.4, 0.68, 0.34, 0.21], [2.4, 0.76, 0.42, 0.29], [1.2, 0.84, 0.44, 0.35], [0.2, 0.86, 0.44, 0.37], [-1.2, 0.86, 0.4, 0.35], [-2.6, 0.78, 0.28, 0.27], [-3.6, 0.7, 0.14, 0.17]], M.PINTA, M.PANEL, 20, 2.3)
	# carenas de las ruedas: cuatro gotas unidas al cuerpo
	for l in [-1.0, 1.0]:
		for z in [2.05, -1.95]:
			var i0: int = s.v.size()
			casco(s, [[z + 1.35, 0.52, 0.02, 0.04], [z + 1.0, 0.6, 0.13, 0.24], [z + 0.5, 0.7, 0.21, 0.37], [z, 0.74, 0.23, 0.42], [z - 0.6, 0.7, 0.2, 0.36], [z - 1.3, 0.6, 0.1, 0.2], [z - 1.75, 0.55, 0.02, 0.04]], Color(0.94, 0.95, 0.97), M.METAL, 16, 2.4)
			for i in range(i0, s.v.size()):
				s.v[i].x += l * 0.94
			M.b(s, Vector3(l * 0.74, 0.62, z), Vector3(0.4, 0.2, 0.9), Color(0.94, 0.95, 0.97), 0.2, 0.2, 0.0, false, M.METAL)
			M.b(s, Vector3(l * 1.165, 0.78, z), Vector3(0.02, 0.12, 0.9), M.PINTA, 0.1, 0.1, 0.0, true)
		# doce salidas de escape por lado
		for k in 7:
			M.t(s, Vector3(l * 0.5, 0.86, 1.45 - k * 0.22), Vector3(l * 0.66, 0.95, 1.36 - k * 0.22), 0.05, 0.058, Color(0.55, 0.42, 0.32), 8, M.METAL, M.PLASTICO)
		# rejillas del radiador y dorsal
		M.co(s, Vector3(l * 0.33, 0.62, 3.72), Vector3(0.1, 0, -0.05 * l), Vector3(0, 0.08, -0.03), Vector3(0, 0, 0.02), Color.WHITE, M.PANAL)
		s.cuad(Vector3(l * 0.44, 0.92, -1.45 + 0.35 * l), Vector3(l * 0.44, 0.92, -1.45 - 0.35 * l), Vector3(l * 0.34, 1.17, -1.45 - 0.3 * l), Vector3(l * 0.34, 1.17, -1.45 + 0.3 * l), Color.WHITE, M.dorsal(0), Vector3(l, 0.4, 0))
	# puesto de conducción: burbuja, reposacabezas que acaba en la deriva
	M.piloto(s, Vector3(0, 0.62, -0.25), Color(0.85, 0.82, 0.74), Color(0.42, 0.26, 0.15))
	casco(s, [[0.45, 1.16, 0.12, 0.06], [0.25, 1.24, 0.24, 0.17], [0.02, 1.27, 0.27, 0.21]], Color(0.75, 0.88, 0.95), M.VIDRIO, 14)
	casco(s, [[-0.52, 1.18, 0.2, 0.26], [-0.75, 1.24, 0.24, 0.3], [-1.6, 1.12, 0.17, 0.26], [-2.8, 0.95, 0.09, 0.2], [-3.4, 0.82, 0.04, 0.1]], M.PINTA, M.PANEL, 14)
	for l in [-1.0, 1.0]:
		s.cuad(Vector3(l * 0.045, 0.85, -1.9), Vector3(l * 0.03, 0.72, -4.15), Vector3(l * 0.012, 1.95, -4.35), Vector3(l * 0.015, 1.85, -3.45), M.PINTA, M.PANEL, Vector3(l, 0, 0))
		s.cuad(Vector3(l * 0.047, 1.25, -3.02), Vector3(l * 0.036, 1.22, -4.24), Vector3(l * 0.026, 1.5, -4.28), Vector3(l * 0.03, 1.52, -3.26), Color(0.96, 0.96, 0.94), M.LISA, Vector3(l, 0, 0))
	s.cuad(Vector3(-0.012, 1.85, -3.45), Vector3(0.012, 1.85, -3.45), Vector3(0.012, 1.95, -4.35), Vector3(-0.012, 1.95, -4.35), M.PINTA, M.PANEL, Vector3.UP)
	s.cuad(Vector3(0.045, 0.85, -1.9), Vector3(-0.045, 0.85, -1.9), Vector3(-0.015, 1.85, -3.45), Vector3(0.015, 1.85, -3.45), M.PINTA, M.PANEL, Vector3(0, 0.6, 1))
	# toma de aire del compresor
	M.t(s, Vector3(0, 1.12, 1.35), Vector3(0, 1.18, 2.0), 0.13, 0.17, M.C_CROMO, 14, M.CROMO_C, M.PLASTICO)
	M.t(s, Vector3(0, 0.6, -4.2), Vector3(0, 0.6, -4.38), 0.12, 0.12, M.C_ROJO, 12)
	info["radio"] = r
	info["techo"] = 1.5
	info["capo"] = 1.15
	info["ruedas"] = [Vector3(0.94, r, 2.05), Vector3(-0.94, r, 2.05), Vector3(0.94, r, -1.95), Vector3(-0.94, r, -1.95)]
	info["escapes"] = [Vector3(0.7, 0.98, 0.7), Vector3(-0.7, 0.98, 0.7)]
	info["ancho_rueda"] = 0.24
	info["largo"] = 8.6
	info["ancho"] = 2.3


# ------------------------------------------------------------------ Cronomóvil

static func _crono(s: RefCounted, info: Dictionary) -> void:
	var laton := Color(0.87, 0.66, 0.24)
	var r := 0.42
	# cuerpo de gota con morro redondo y aletas sueltas, años treinta
	casco(s, [[2.3, 0.66, 0.05, 0.06], [2.2, 0.68, 0.26, 0.22], [1.9, 0.74, 0.42, 0.34], [1.2, 0.82, 0.54, 0.42], [0.3, 0.86, 0.68, 0.46], [-0.7, 0.84, 0.72, 0.45], [-1.5, 0.76, 0.62, 0.38], [-2.1, 0.66, 0.38, 0.26], [-2.4, 0.6, 0.08, 0.08]], M.PINTA, M.ESMALTE, 22, 2.5)
	# calandra: un reloj de arena en marcha
	M.t(s, Vector3(0, 1.0, 2.16), Vector3(0, 1.06, 2.18), 0.2, 0.2, laton, 14, M.CROMO_C)
	M.t(s, Vector3(0, 0.42, 2.18), Vector3(0, 0.48, 2.18), 0.2, 0.2, laton, 14, M.CROMO_C)
	M.t(s, Vector3(0, 0.74, 2.2), Vector3(0, 1.0, 2.18), 0.035, 0.165, Color(0.75, 0.88, 0.95), 14, M.VIDRIO)
	M.t(s, Vector3(0, 0.74, 2.2), Vector3(0, 0.48, 2.18), 0.035, 0.165, Color(0.75, 0.88, 0.95), 14, M.VIDRIO)
	M.t(s, Vector3(0, 0.485, 2.185), Vector3(0, 0.6, 2.19), 0.172, 0.06, Color(1.0, 0.78, 0.3, 0.75), 14, M.LISA)
	for l in [-1.0, 1.0]:
		M.t(s, Vector3(l * 0.19, 0.45, 2.2), Vector3(l * 0.19, 1.03, 2.2), 0.02, 0.02, laton, 6, M.CROMO_C)
		# faros de latón sobre pie
		M.t(s, Vector3(l * 0.5, 0.8, 1.72), Vector3(l * 0.55, 1.02, 1.74), 0.03, 0.03, laton, 6, M.CROMO_C)
		casco(s, [[1.52, 1.06, 0.04, 0.04], [1.62, 1.06, 0.15, 0.15], [1.86, 1.06, 0.19, 0.19]], laton, M.CROMO_C, 14)
		for i in range(s.v.size() - 45 if not s.simple else s.v.size(), s.v.size()):
			s.v[i].x += l * 0.55
		M.t(s, Vector3(l * 0.55, 1.06, 1.85), Vector3(l * 0.55, 1.06, 1.88), 0.19, 0.18, M.C_CROMO, 14, M.CROMO_C, M.FARO_R)
		# aletas: arco de chapa sobre cada rueda, y estribo de madera
		for z in [1.38, -1.35]:
			var pp := PackedVector3Array()
			var tt := PackedVector2Array()
			for q in [[-0.17, -0.05], [-0.1, 0.03], [0.1, 0.03], [0.19, -0.06]]:
				for k in 11:
					var a := lerpf(-0.18, PI + 0.3, k / 10.0)
					var rr := r + 0.12 + float(q[1])
					pp.push_back(Vector3(l * (0.82 + float(q[0])), r + sin(a) * rr, z + cos(a) * rr * 1.12))
					tt.push_back(M.uv(M.ESMALTE, k / 10.0, 0.5))
			s.piel(pp, tt, 11, 4, M.PINTA, Vector3(0, 1, 0))
			for i in pp.size():
				pp[i] = Vector3(pp[i].x, r + (pp[i].y - r) * 0.955, z + (pp[i].z - z) * 0.955)
			s.piel(pp, tt, 11, 4, NEGRO, Vector3(0, -1, 0))
		M.b(s, Vector3(l * 0.82, 0.42, 0.02), Vector3(0.3, 0.06, 1.9), Color(0.75, 0.52, 0.32), 0, 0, 0, false, M.MADERA)
		# tubos de cobre: del motor al reloj, con sus válvulas de luz
		manguera(s, [Vector3(l * 0.44, 0.98, 1.35), Vector3(l * 0.64, 1.02, 1.1), Vector3(l * 0.72, 1.04, -0.4), Vector3(l * 0.6, 1.3, -0.95)], 0.05, Color(0.85, 0.45, 0.25), 8, M.CROMO_C)
		for k in 3:
			M.t(s, Vector3(l * 0.6, 1.12, 0.95 - k * 0.2), Vector3(l * 0.6, 1.3, 0.95 - k * 0.2), 0.05, 0.045, AZUL_LUZ, 8, M.LISA)
			M.t(s, Vector3(l * 0.6, 1.07, 0.95 - k * 0.2), Vector3(l * 0.6, 1.13, 0.95 - k * 0.2), 0.065, 0.065, laton, 8, M.CROMO_C)
	# puesto abierto: asiento de cuero, piloto con gafas y parabrisas partido
	M.b(s, Vector3(0, 1.12, -0.52), Vector3(0.9, 0.5, 0.18), Color(0.45, 0.2, 0.12), 0, 0, 0, false, M.CUERO)
	M.piloto(s, Vector3(0, 0.86, -0.22), Color(0.42, 0.28, 0.18), Color(0.35, 0.2, 0.12))
	for l in [-1.0, 1.0]:
		M.co(s, Vector3(l * 0.24, 1.42, 0.45), Vector3(0.22, 0, 0.05 * -l), Vector3(0, 0.17, -0.06), Vector3(0, 0, 0.012), Color.WHITE, M.VIDRIO)
		M.bola(s, Vector3(l * 0.065, 1.59, -0.08), Vector3(0.055, 0.055, 0.05), laton, 8, M.CROMO_C)
	# --- el despertador gigante de atrás, mirando a la cámara
	var b := Basis(Vector3.RIGHT, RELOJ_INC)
	var o := RELOJ
	var pt := func(v: Vector3) -> Vector3: return o + b * v
	M.t(s, pt.call(Vector3(0, 0, 0.22)), pt.call(Vector3(0, 0, -0.2)), 0.9, 0.94, M.PINTA, 28, M.ESMALTE, M.ESMALTE)
	M.t(s, pt.call(Vector3(0, 0, -0.16)), pt.call(Vector3(0, 0, -0.27)), 0.97, 0.97, laton, 28, M.CROMO_C, M.CROMO_C)
	disco(s, pt.call(Vector3(0, 0, -0.2745)), 0.86, b * Vector3(0, 0, -1), Color(1.0, 0.93, 0.72, 0.75), M.LISA, 28)
	for k in 12:
		var a := k * TAU / 12.0
		var gordo := k % 3 == 0
		var d := Vector3(sin(a), cos(a), 0)
		M.co(s, pt.call(d * 0.74 + Vector3(0, 0, -0.278)), b * d * (0.085 if gordo else 0.05), b * Vector3(cos(a), -sin(a), 0) * (0.032 if gordo else 0.016), b * Vector3(0, 0, 0.004), NEGRO, M.LISA)
	# campanas, asa y patas
	for l in [-1.0, 1.0]:
		var c: Vector3 = pt.call(Vector3(l * 0.52, 0.98, 0.0))
		var up := b * Vector3(l * 0.42, 0.9, 0).normalized()
		M.t(s, c - up * 0.2, c, 0.05, 0.05, laton, 8, M.CROMO_C)
		M.t(s, c, c + up * 0.1, 0.36, 0.33, laton, 18, M.CROMO_C, M.CROMO_C)
		M.t(s, c + up * 0.1, c + up * 0.24, 0.33, 0.16, laton, 18, M.CROMO_C, M.CROMO_C)
		M.t(s, c + up * 0.24, c + up * 0.32, 0.05, 0.05, NEGRO, 8)
		M.t(s, pt.call(Vector3(l * 0.5, -0.72, 0)), Vector3(l * 0.55, 0.78, -1.42), 0.08, 0.06, laton, 8, M.CROMO_C)
	manguera(s, [pt.call(Vector3(-0.24, 1.2, 0)), pt.call(Vector3(-0.16, 1.5, 0)), pt.call(Vector3(0.16, 1.5, 0)), pt.call(Vector3(0.24, 1.2, 0))], 0.04, laton, 8, M.CROMO_C)
	# por delante del reloj: la maquinaria, con sus engranajes
	for q in [[0.0, 0.1, 0.36, 12], [0.42, -0.24, 0.24, 9], [-0.4, -0.2, 0.28, 10]]:
		var c: Vector3 = pt.call(Vector3(q[0], q[1], 0.24))
		M.t(s, c, c + b * Vector3(0, 0, 0.06), q[2], q[2], laton, 18, M.CROMO_C, M.METAL)
		for k in int(q[3]):
			var a := k * TAU / int(q[3])
			var d := Vector3(cos(a), sin(a), 0)
			M.co(s, c + b * (d * (float(q[2]) + 0.03) + Vector3(0, 0, 0.03)), b * d * 0.045, b * Vector3(-sin(a), cos(a), 0) * 0.035, b * Vector3(0, 0, 0.03), laton, M.CROMO_C)
	for l in [-1.0, 1.0]:
		M.t(s, Vector3(l * 0.5, 0.78, -2.02), Vector3(l * 0.52, 0.78, -2.1), 0.1, 0.09, M.C_ROJO, 10)
		M.t(s, Vector3(l * 0.3, 0.52, -1.9), Vector3(l * 0.32, 0.5, -2.5), 0.06, 0.09, laton, 10, M.CROMO_C, M.PLASTICO)
	info["radio"] = r
	info["techo"] = 1.75
	info["capo"] = 1.2
	info["ruedas"] = [Vector3(0.82, r, 1.38), Vector3(-0.82, r, 1.38), Vector3(0.82, r, -1.35), Vector3(-0.82, r, -1.35)]
	info["escapes"] = [Vector3(0.32, 0.5, -2.56), Vector3(-0.32, 0.5, -2.56)]
	info["ancho_rueda"] = 0.24
	info["largo"] = 4.8
	info["ancho"] = 1.95
	info["alto_real"] = 3.1


static func _aguja(s: RefCounted, largo: float, ancho: float) -> void:
	M.co(s, Vector3(0, largo * 0.4, 0), Vector3(ancho * 0.6, 0, 0), Vector3(0, largo * 0.5, 0), Vector3(0, 0, 0.008), NEGRO, M.LISA)
	M.co(s, Vector3(0, largo * 0.9, 0), Vector3(ancho * 0.9, ancho * 0.9, 0), Vector3(-ancho * 0.9, ancho * 0.9, 0), Vector3(0, 0, 0.008), Color(0.75, 0.1, 0.08), M.LISA)
	M.t(s, Vector3(0, 0, 0.01), Vector3(0, 0, -0.03), 0.075, 0.07, Color(0.87, 0.66, 0.24), 12, M.CROMO_C, M.CROMO_C)


static func _martillo(s: RefCounted) -> void:
	M.t(s, Vector3(0, -0.12, 0), Vector3(0, 0.26, 0), 0.025, 0.025, NEGRO, 6)
	M.t(s, Vector3(-0.1, 0.28, 0), Vector3(0.1, 0.28, 0), 0.07, 0.07, Color(0.87, 0.66, 0.24), 10, M.CROMO_C, M.CROMO_C)


# ------------------------------------------------------------------ el Salchicha

static func _salchicha(s: RefCounted, info: Dictionary) -> void:
	# limusina con forma de perro salchicha: pelo corto pintable, patas de goma y collar
	var claro := Color(0.93, 0.72, 0.46)
	var r := 0.42
	casco(s, [[2.75, 1.2, 0.3, 0.3], [2.6, 1.2, 0.66, 0.55], [2.2, 1.16, 0.86, 0.66], [1.4, 1.12, 0.94, 0.68], [0.2, 1.08, 0.95, 0.64], [-1.2, 1.08, 0.95, 0.64], [-2.3, 1.12, 0.96, 0.68], [-3.0, 1.14, 0.8, 0.6], [-3.35, 1.16, 0.45, 0.36], [-3.42, 1.16, 0.06, 0.06]], M.PINTA, M.LISA, 24, 2.6)
	# barriga clara
	casco(s, [[2.3, 0.86, 0.6, 0.38], [1.2, 0.82, 0.78, 0.4], [-1.2, 0.8, 0.8, 0.4], [-2.9, 0.86, 0.62, 0.36]], claro, M.LISA, 18, 2.6)
	# cuello, collar con chapa y cabeza
	M.t(s, Vector3(0, 1.5, 2.05), Vector3(0, 2.02, 2.42), 0.62, 0.52, M.PINTA, 18, M.LISA)
	M.t(s, Vector3(0, 1.62, 2.14), Vector3(0, 1.75, 2.23), 0.66, 0.65, Color(0.85, 0.12, 0.1), 20, M.CUERO)
	for k in 9:
		var a := k * TAU / 9.0
		var c := Vector3(0, 1.685, 2.185) + Vector3(cos(a) * 0.66, sin(a) * 0.38, -sin(a) * 0.54)
		M.bola(s, c, Vector3(0.05, 0.05, 0.05), M.C_CROMO, 6, M.CROMO_C)
	M.t(s, Vector3(0, 1.28, 2.68), Vector3(0, 1.28, 2.76), 0.17, 0.17, Color(0.95, 0.74, 0.25), 14, M.CROMO_C, M.dorsal(5))
	casco(s, [[1.82, 2.2, 0.12, 0.14], [1.95, 2.24, 0.46, 0.42], [2.35, 2.24, 0.62, 0.54], [2.8, 2.12, 0.54, 0.46], [3.1, 1.96, 0.38, 0.33], [3.6, 1.8, 0.31, 0.26], [3.95, 1.74, 0.25, 0.2], [4.05, 1.74, 0.1, 0.1]], M.PINTA, M.LISA, 20, 2.2)
	# hocico claro, trufa brillante, boca y mandíbula
	casco(s, [[2.9, 1.8, 0.3, 0.22], [3.4, 1.68, 0.325, 0.23], [3.88, 1.64, 0.26, 0.17], [4.02, 1.66, 0.12, 0.1]], claro, M.LISA, 16, 2.2)
	M.bola(s, Vector3(0, 1.86, 4.02), Vector3(0.16, 0.125, 0.12), Color(0.03, 0.03, 0.035), 12, M.VIDRIO)
	casco(s, [[2.75, 1.5, 0.24, 0.1], [3.4, 1.42, 0.24, 0.08], [3.75, 1.42, 0.17, 0.06], [3.84, 1.43, 0.05, 0.03]], claro * 0.92, M.LISA, 14)
	M.b(s, Vector3(0, 1.51, 3.35), Vector3(0.4, 0.05, 0.8), Color(0.3, 0.05, 0.06), 0, 0, 0, false, M.LISA)
	for l in [-1.0, 1.0]:
		# ojazos con ceja y mofletes con bigotes
		M.bola(s, Vector3(l * 0.32, 2.36, 2.8), Vector3(0.15, 0.17, 0.12), Color(1.0, 0.99, 0.94), 12, M.LISA)
		M.bola(s, Vector3(l * 0.32, 2.34, 2.9), Vector3(0.085, 0.1, 0.05), Color(0.16, 0.08, 0.04), 10, M.VIDRIO)
		M.bola(s, Vector3(l * 0.29, 2.38, 2.945), Vector3(0.025, 0.025, 0.012), M.LUZ, 6, M.LISA)
		M.co(s, Vector3(l * 0.33, 2.57, 2.72), Vector3(0.13, 0.04 * -l, 0), Vector3(0, 0.035, 0), Vector3(0, 0, 0.06), claro, M.LISA)
		for k in 3:
			M.t(s, Vector3(l * 0.24, 1.68 + k * 0.05, 3.75), Vector3(l * 0.62, 1.62 + k * 0.12, 3.68), 0.008, 0.004, NEGRO, 4)
		# ventanas de limusina, tiradores y número
		for k in 5:
			var z := 1.05 - k * 0.82
			s.cuad(Vector3(l * 0.93, 1.22, z + 0.33 * l), Vector3(l * 0.93, 1.22, z - 0.33 * l), Vector3(l * 0.79, 1.58, z - 0.33 * l), Vector3(l * 0.79, 1.58, z + 0.33 * l), Color.WHITE, M.VENTANA if k in [0, 3] else M.VIDRIO, Vector3(l, 0.35, 0))
			M.co(s, Vector3(l * 0.955, 1.08, z + 0.2), Vector3(0.014, 0, 0), Vector3(0, 0.02, 0), Vector3(0, 0, 0.08), M.C_CROMO, M.CROMO_C)
		# patas: guardabarros con dedos
		for z in [2.0, -2.35]:
			M.bola(s, Vector3(l * 0.86, 0.82, z), Vector3(0.3, 0.42, 0.56), M.PINTA, 12, M.LISA)
			for k in 3:
				M.bola(s, Vector3(l * (0.76 + k * 0.12), 0.5, z + 0.56), Vector3(0.075, 0.085, 0.12), claro, 7, M.LISA)
		M.t(s, Vector3(l * 0.55, 1.05, -3.3), Vector3(l * 0.55, 1.05, -3.38), 0.1, 0.09, M.C_ROJO, 10)
		M.t(s, Vector3(l * 0.42, 1.0, 2.62), Vector3(l * 0.42, 1.0, 2.74), 0.15, 0.17, M.C_CROMO, 12, M.CROMO_C, M.FARO_R)
	# parabrisas en el cogote: el conductor va detrás de la cabeza, con techo solar
	M.co(s, Vector3(0, 1.82, 1.42), Vector3(0.62, 0, 0), Vector3(0, 0.2, -0.2), Vector3(0, 0.02, 0.02), Color.WHITE, M.PARABRISAS)
	M.redonda(s, Vector3(0, 1.8, 0.55), Vector3(1.3, 0.42, 1.5), 0.2, M.PINTA)
	# hueso en la baca
	for l in [-1.0, 1.0]:
		M.t(s, Vector3(l * 0.5, 1.68, -0.5), Vector3(l * 0.5, 1.68, -2.0), 0.03, 0.03, M.C_CROMO, 6)
		for e in [-1.0, 1.0]:
			M.bola(s, Vector3(l * 0.52, 1.92, -1.25 + e * 0.13), Vector3(0.17, 0.16, 0.17), Color(0.97, 0.94, 0.85), 9, M.LISA)
	M.t(s, Vector3(-0.5, 1.92, -1.25), Vector3(0.5, 1.92, -1.25), 0.12, 0.12, Color(0.97, 0.94, 0.85), 10, M.LISA)
	s.cuad(Vector3(0.26, 0.68, -3.3), Vector3(-0.26, 0.68, -3.3), Vector3(-0.26, 0.82, -3.36), Vector3(0.26, 0.82, -3.36), Color.WHITE, M.matricula(2), Vector3(0, 0, -1))
	info["radio"] = r
	info["techo"] = 2.05
	info["capo"] = 1.8
	info["ruedas"] = [Vector3(0.84, r, 2.0), Vector3(-0.84, r, 2.0), Vector3(0.84, r, -2.35), Vector3(-0.84, r, -2.35)]
	info["escapes"] = [Vector3(0.3, 0.95, -3.45)]
	info["ancho_rueda"] = 0.28
	info["largo"] = 7.4
	info["ancho"] = 2.05
	info["alto_real"] = 2.8


static func _oreja(s: RefCounted, l: float) -> void:
	# origen = donde nace; cuelga hacia abajo
	var pp := PackedVector3Array()
	var tt := PackedVector2Array()
	for q in [[0.05, 0.12, 0.0], [-0.12, 0.24, 0.07], [-0.5, 0.33, 0.1], [-0.85, 0.36, 0.07], [-1.08, 0.24, 0.02], [-1.16, 0.06, 0.0]]:
		for k in 7:
			var u := k / 3.0 - 1.0
			pp.push_back(Vector3(l * (float(q[2]) * (1.0 - u * u) + 0.03), q[0], u * float(q[1])))
			tt.push_back(M.uv(M.LISA, k / 6.0, 0.5))
	s.piel(pp, tt, 7, 6, Color(1, 1, 1, 0) if false else Color(0.36, 0.19, 0.1), Vector3(l, 0, 0))
	for i in pp.size():
		pp[i].x -= l * 0.05
	s.piel(pp, tt, 7, 6, Color(0.85, 0.55, 0.45), Vector3(-l, 0, 0))


static func _rabo(s: RefCounted) -> void:
	manguera_c(s, [[Vector3(0, -0.05, 0.1), 0.17], [Vector3(0, 0.2, -0.25), 0.14], [Vector3(0, 0.6, -0.5), 0.11], [Vector3(0, 1.0, -0.62), 0.08], [Vector3(0, 1.35, -0.6), 0.025]], M.PINTA, M.LISA, 10)


static func _lengua(s: RefCounted) -> void:
	var pp := PackedVector3Array()
	var tt := PackedVector2Array()
	for q in [[0.28, -0.25, 0.1], [0.27, 0.0, 0.11], [0.2, 0.09, 0.12], [-0.05, 0.12, 0.13], [-0.26, 0.11, 0.1], [-0.33, 0.1, 0.02]]:
		for k in 5:
			var u := k / 2.0 - 1.0
			pp.push_back(Vector3(u * float(q[2]), q[0], float(q[1]) + 0.02 * u * u))
			tt.push_back(M.uv(M.LISA, k / 4.0, 0.5))
	s.piel(pp, tt, 5, 6, Color(0.95, 0.42, 0.45), Vector3(0, 0.3, 1))
	for i in pp.size():
		pp[i] += Vector3(0, -0.02, -0.03)
	s.piel(pp, tt, 5, 6, Color(0.8, 0.3, 0.34), Vector3(0, -0.3, -1))


# ------------------------------------------------------------------ tanques serios

const TORRE_Y := 1.72       # aro de la torre del Torreón
const OLIVA := Color(0.36, 0.37, 0.24)
const HIERRO_T := Color(0.2, 0.2, 0.19)


## Hilera de remaches o tornillos entre a y b, que miran hacia fu
static func remaches(s: RefCounted, a: Vector3, b: Vector3, n: int, fu: Vector3, r := 0.022) -> void:
	if s.simple:
		return
	fu = fu.normalized()
	for k in n:
		var p := a.lerp(b, float(k) / maxf(1.0, n - 1))
		M.t(s, p, p + fu * 0.018, r, r * 0.75, Color(0.42, 0.43, 0.32), 5, M.METAL)


## Plancha de blindaje de 4 esquinas con grosor (a b abajo, d e arriba, vistas desde fuera)
static func plancha(s: RefCounted, a: Vector3, b: Vector3, d: Vector3, e: Vector3, col: Color, k: Rect2, fuera: Vector3, g := 0.05) -> void:
	var n := (b - a).cross(e - a).normalized()
	if n.dot(fuera) < 0.0:
		n = -n
	var w := -n * g
	s.cuad(a, b, d, e, col, k, n)
	for q in [[a, b, b + w, a + w], [b, d, d + w, b + w], [d, e, e + w, d + w], [e, a, a + w, e + w]]:
		var m: Vector3 = (q[0] + q[1]) * 0.5 - (a + b + d + e) * 0.25
		s.cuad(q[0], q[1], q[2], q[3], Color(col.r * 0.7, col.g * 0.7, col.b * 0.7, col.a), k, m)


## Tren de rodaje: cadena con sus eslabones, rueda motriz dentada, tensora, rodillos y ruedas dobles
static func rodaje(s: RefCounted, x: float, l: float, largo: float, r: float, ancho: float, n: int) -> void:
	var h := largo * 0.5
	M.oruga(s, x, ancho, [[-h * 0.7, 0.0], [h * 0.68, 0.0], [h * 0.9, r * 0.7], [h, r * 1.35], [h * 0.9, r * 1.98], [h * 0.4, r * 1.86], [-h * 0.4, r * 1.86], [-h * 0.9, r * 1.98], [-h, r * 1.35], [-h * 0.9, r * 0.7]], 0.07)
	var xf := x + l * ancho * 0.42
	for k in n:
		var z := lerpf(-h * 0.66, h * 0.64, float(k) / (n - 1))
		M.t(s, Vector3(xf, r * 0.84, z), Vector3(xf + l * 0.1, r * 0.84, z), r * 0.76, r * 0.74, Color(0.62, 0.64, 0.48), 16, M.METAL, M.cara_rueda(9))
		M.t(s, Vector3(xf + l * 0.1, r * 0.84, z), Vector3(xf + l * 0.15, r * 0.84, z), r * 0.2, r * 0.16, HIERRO_T, 8, M.METAL)
	for q in [[h * 0.88, 0.6], [-h * 0.88, 0.62]]:
		M.t(s, Vector3(xf, r * 1.34, q[0]), Vector3(xf + l * 0.09, r * 1.34, q[0]), r * float(q[1]), r * float(q[1]), Color(0.4, 0.41, 0.3), 14, M.METAL)
		if not s.simple:
			for k in 10:
				var a := k * TAU / 10.0
				M.co(s, Vector3(xf + l * 0.05, r * 1.34 + sin(a) * r * float(q[1]), float(q[0]) + cos(a) * r * float(q[1])), Vector3(0.03, 0, 0), Vector3(0, sin(a), cos(a)) * 0.05, Vector3(0, cos(a), -sin(a)) * 0.035, HIERRO_T, M.METAL)
	for z in [-h * 0.3, h * 0.28]:
		M.t(s, Vector3(xf - l * 0.05, r * 1.66, z), Vector3(xf + l * 0.05, r * 1.66, z), r * 0.17, r * 0.17, HIERRO_T, 8, M.METAL)


## Farol encendido con su rejilla, mirando a +z
static func farol(s: RefCounted, c: Vector3, r: float) -> void:
	M.t(s, c + Vector3(0, 0, -r * 1.5), c, r * 0.85, r, HIERRO_T, 14, M.METAL)
	M.t(s, c, c + Vector3(0, 0, r * 0.12), r * 1.1, r * 1.1, Color(0.32, 0.26, 0.2), 14, M.METAL)
	M.bola(s, c + Vector3(0, 0, r * 0.1), Vector3(r * 0.92, r * 0.92, r * 0.4), Color(1.0, 0.72, 0.25, 0.75), 12, M.LISA)
	if s.simple:
		return
	for k in [-0.45, 0.0, 0.45]:
		M.t(s, c + Vector3(k * r, -r * 0.95, r * 0.35), c + Vector3(k * r, r * 0.95, r * 0.35), r * 0.07, r * 0.07, HIERRO_T, 4, M.METAL)
		M.t(s, c + Vector3(-r * 0.95, k * r, r * 0.42), c + Vector3(r * 0.95, k * r, r * 0.42), r * 0.07, r * 0.07, HIERRO_T, 4, M.METAL)


## Franjas de peligro sobre un rectángulo (a b abajo, d e arriba)
static func franjas(s: RefCounted, a: Vector3, b: Vector3, d: Vector3, e: Vector3, fu: Vector3, n: int) -> void:
	s.cuad(a, b, d, e, Color(0.09, 0.09, 0.09), M.PANEL, fu)
	var w := fu.normalized() * 0.006
	for k in n:
		var u0 := (k + 0.0) / n
		var u1 := (k + 0.5) / n
		var v0 := minf(1.0, u0 + 0.5 / n)
		var v1 := minf(1.0, u1 + 0.5 / n)
		s.cuad(a.lerp(b, u0) + w, a.lerp(b, u1) + w, e.lerp(d, v1) + w, e.lerp(d, v0) + w, Color(0.86, 0.62, 0.1), M.PANEL, fu)


## Grillete de remolque colgado de su orejeta
static func grillete(s: RefCounted, c: Vector3, r := 0.11) -> void:
	M.b(s, c + Vector3(0, 0.03, -0.03), Vector3(0.09, 0.14, 0.12), HIERRO_T)
	var antes := c + Vector3(-r * 0.6, 0.0, 0.05)
	for k in 9:
		var a := PI + PI * k / 8.0
		var p := c + Vector3(cos(a) * r * 0.75, -r * 0.9 + sin(a) * r, 0.05)
		M.t(s, antes, p, 0.022, 0.022, Color(0.45, 0.42, 0.38), 6, M.METAL)
		antes = p
	M.t(s, antes, c + Vector3(r * 0.6, 0.0, 0.05), 0.022, 0.022, Color(0.45, 0.42, 0.38), 6, M.METAL)
	M.t(s, c + Vector3(-r * 0.9, 0.02, 0.05), c + Vector3(r * 0.9, 0.02, 0.05), 0.028, 0.028, HIERRO_T, 6, M.METAL)


## Sirena roja enjaulada
static func sirena(s: RefCounted, c: Vector3) -> void:
	M.t(s, c, c + Vector3(0, 0.07, 0), 0.11, 0.1, HIERRO_T, 10, M.METAL)
	M.t(s, c + Vector3(0, 0.07, 0), c + Vector3(0, 0.22, 0), 0.075, 0.065, Color(1.0, 0.12, 0.08, 0.75), 10, M.LISA)
	M.bola(s, c + Vector3(0, 0.22, 0), Vector3(0.065, 0.06, 0.065), Color(1.0, 0.12, 0.08, 0.75), 8, M.LISA)
	for k in 4:
		var a := k * TAU / 4.0
		var d := Vector3(cos(a), 0, sin(a)) * 0.095
		M.t(s, c + d + Vector3(0, 0.05, 0), c + d * 0.75 + Vector3(0, 0.29, 0), 0.01, 0.01, HIERRO_T, 4, M.METAL)


## Bidón rojo tumbado con sus correas (a lo largo de z)
static func bidon(s: RefCounted, c: Vector3, r: float, l: float) -> void:
	M.t(s, c + Vector3(0, 0, -l * 0.5), c + Vector3(0, 0, l * 0.5), r, r, Color(0.5, 0.13, 0.08), 16, M.METAL, M.OXIDO)
	for z in [-0.48, -0.16, 0.16, 0.48]:
		M.t(s, c + Vector3(0, 0, z * l - 0.02), c + Vector3(0, 0, z * l + 0.02), r * 1.05, r * 1.05, HIERRO_T, 16, M.METAL)
	M.b(s, c + Vector3(0, r * 1.02, 0), Vector3(0.09, 0.05, 0.16), HIERRO_T)


static func _cazacarros(s: RefCounted, info: Dictionary) -> void:
	var r := 0.44
	var y := 0.55            # suelo del casco
	for l in [-1.0, 1.0]:
		rodaje(s, l * 1.22, l, 5.3, r, 0.5, 6)
	M.b(s, Vector3(0, y + 0.16, 0), Vector3(1.96, 0.5, 5.0), HIERRO_T)
	# casamata en cuña: glacis larguísimo, costados muy tumbados y techo bajo
	var za := 2.75
	var zb := 0.35
	var zc := -1.75
	var zd := -2.6
	var y1 := y + 0.42
	var y2 := y + 1.28
	var w := 1.5
	var t := 0.98
	plancha(s, Vector3(-w, y1, za - 0.25), Vector3(w, y1, za - 0.25), Vector3(t, y2, zb), Vector3(-t, y2, zb), M.PINTA, M.PANEL, Vector3(0, 0.8, 1))
	plancha(s, Vector3(-w * 0.93, y - 0.02, za - 0.75), Vector3(w * 0.93, y - 0.02, za - 0.75), Vector3(w, y1, za - 0.25), Vector3(-w, y1, za - 0.25), M.PINTA, M.PANEL, Vector3(0, -0.4, 1))
	plancha(s, Vector3(-t, y2, zb), Vector3(t, y2, zb), Vector3(t * 0.98, y2 + 0.02, zc), Vector3(-t * 0.98, y2 + 0.02, zc), M.PINTA, M.PANEL, Vector3.UP)
	plancha(s, Vector3(-w, y1 + 0.02, zd), Vector3(w, y1 + 0.02, zd), Vector3(t * 0.98, y2 + 0.02, zc), Vector3(-t * 0.98, y2 + 0.02, zc), M.PINTA, M.PANEL, Vector3(0, 0.8, -1))
	plancha(s, Vector3(-w, y - 0.02, zd + 0.15), Vector3(w, y - 0.02, zd + 0.15), Vector3(w, y1 + 0.02, zd), Vector3(-w, y1 + 0.02, zd), M.PINTA, M.PANEL, Vector3(0, 0, -1))
	for l in [-1.0, 1.0]:
		plancha(s, Vector3(l * w, y1, za - 0.25), Vector3(l * w, y1 + 0.02, zd), Vector3(l * t * 0.98, y2 + 0.02, zc), Vector3(l * t, y2, zb), M.PINTA, M.PANEL, Vector3(l, 0.6, 0))
		# guardabarros corrido y faldones de chapa, con uno abollado que falta
		M.b(s, Vector3(l * 1.24, y1 - 0.03, 0.0), Vector3(0.62, 0.035, 5.35), M.PINTA, 0, 0, 0, true)
		for k in 5:
			if k == 3 and l > 0.0:
				continue
			var z := 2.05 - k * 1.02
			M.co(s, Vector3(l * 1.565, y1 - 0.26, z), Vector3(0.016, 0, 0), Vector3(0.0, 0.24, 0), Vector3(0.012 * (k % 2), 0, 0.49), M.PINTA, M.PANEL)
			remaches(s, Vector3(l * 1.582, y1 - 0.07, z - 0.42), Vector3(l * 1.582, y1 - 0.07, z + 0.42), 4, Vector3(l, 0, 0))
		remaches(s, Vector3(l * (w - 0.04), y1 + 0.07, 2.2), Vector3(l * (w - 0.04), y1 + 0.07, -2.3), 14, Vector3(l, 0.8, 0))
		remaches(s, Vector3(l * (t - 0.06), y2 + 0.015, zb - 0.1), Vector3(l * (t - 0.06), y2 + 0.03, zc + 0.1), 8, Vector3.UP)
		# bidones, caja de herramientas, pala y cable de remolque
		var lado := Vector3(l * 1.3, y1, 0)
		if l > 0.0:
			for k in 3:
				M.b(s, Vector3(1.34, y1 + 0.2, -0.75 - k * 0.24), Vector3(0.36, 0.42, 0.19), Color(0.3, 0.33, 0.2), 0.0, 0.0, 0.0, false, M.PANEL)
				M.t(s, Vector3(1.28, y1 + 0.43, -0.75 - k * 0.24), Vector3(1.42, y1 + 0.43, -0.75 - k * 0.24), 0.022, 0.022, HIERRO_T, 5, M.METAL)
			M.b(s, Vector3(1.33, y1 + 0.13, 0.55), Vector3(0.38, 0.24, 1.0), OLIVA * 0.9, 0, 0, 0.02, false, M.PANEL)
		else:
			M.t(s, lado + Vector3(-0.02, 0.07, 1.3), lado + Vector3(-0.02, 0.07, -0.1), 0.022, 0.022, Color(0.55, 0.4, 0.25), 6, M.MADERA)
			M.co(s, lado + Vector3(-0.02, 0.07, -0.26), Vector3(0.1, 0, 0), Vector3(0, 0.012, 0), Vector3(0, 0, 0.16), HIERRO_T, M.METAL)
			M.t(s, lado + Vector3(-0.0, 0.17, -0.7), lado + Vector3(0.0, 0.17, -1.75), 0.14, 0.14, Color(0.44, 0.42, 0.32), 10, M.LONA, M.LONA)
			for z in [-0.95, -1.5]:
				M.t(s, lado + Vector3(0, 0.17, z), lado + Vector3(0, 0.17, z - 0.04), 0.148, 0.148, Color(0.25, 0.18, 0.12), 10, M.CUERO)
		# faro con rejilla, gancho de arrastre y piloto
		farol(s, Vector3(l * 1.2, y1 + 0.18, 2.52), 0.15)
		grillete(s, Vector3(l * 0.82, y + 0.12, 2.28), 0.14)
		M.b(s, Vector3(l * 1.28, y1 + 0.07, -2.68), Vector3(0.14, 0.09, 0.04), M.C_ROJO)
		# escapes con pantalla de calor
		M.t(s, Vector3(l * 0.9, y1 + 0.18, -2.35), Vector3(l * 0.9, y1 + 0.24, -2.85), 0.1, 0.1, Color(0.42, 0.26, 0.18), 12, M.OXIDO, M.PLASTICO)
	# eslabones de repuesto en el glacis y rejilla del motor detrás
	var dg := Vector3(0, y2 - y1, zb - (za - 0.25)).normalized()
	var ng := Vector3(0, -dg.z, dg.y)
	for k in 6:
		M.co(s, Vector3(-0.98 + k * 0.2, y1 + 0.17, 0) + Vector3(0, 0, za - 0.25) + dg * 0.12 + ng * 0.05 - Vector3(0, 0.12, 0), Vector3(0.09, 0, 0), dg * 0.15, ng * 0.04, HIERRO_T, M.BANDA_TACOS)
	var dt := Vector3(0, y2 - y1, zc - zd).normalized()
	var nt := Vector3(0, dt.z, -dt.y)
	for l in [-0.48, 0.48]:
		M.co(s, Vector3(l, (y1 + y2) * 0.5 + 0.02, (zd + zc) * 0.5) + nt * 0.02, Vector3(0.36, 0, 0), dt * 0.3, nt * 0.02, Color.WHITE, M.RADIADOR)
	# franja de peligro en la plancha de abajo, bidón, sirena y farol de búsqueda
	var n_f := Vector3(0, -0.5, 0.44).normalized()
	franjas(s, Vector3(-1.3, y + 0.03, za - 0.7) + n_f * 0.02, Vector3(1.3, y + 0.03, za - 0.7) + n_f * 0.02, Vector3(1.36, y1 - 0.06, za - 0.32) + n_f * 0.02, Vector3(-1.36, y1 - 0.06, za - 0.32) + n_f * 0.02, n_f, 9)
	bidon(s, Vector3(0.5, y2 + 0.24, -1.05), 0.21, 0.85)
	sirena(s, Vector3(0.78, y2 + 0.01, -0.3))
	M.t(s, Vector3(0.62, y2, 0.2), Vector3(0.62, y2 + 0.2, 0.2), 0.03, 0.03, HIERRO_T, 6, M.METAL)
	farol(s, Vector3(0.62, y2 + 0.32, 0.32), 0.14)
	# mantelete, visor del conductor, periscopios y lanzahumos
	M.redonda(s, Vector3(0.12, 1.4, 1.0), Vector3(0.86, 0.6, 0.6), 0.2, M.PINTA)
	remaches(s, Vector3(-0.24, 1.66, 1.31), Vector3(0.48, 1.66, 1.31), 5, Vector3(0, 0.3, 1), 0.03)
	M.b(s, Vector3(-0.72, 1.44, 1.02), Vector3(0.36, 0.16, 0.3), M.PINTA, 0.1, 0, 0.03, true)
	M.b(s, Vector3(-0.72, 1.44, 1.15), Vector3(0.24, 0.05, 0.06), M.C_CRISTAL)
	for q in [Vector3(-0.55, y2 + 0.07, -0.1), Vector3(0.6, y2 + 0.07, 0.0)]:
		M.b(s, q, Vector3(0.2, 0.12, 0.13), OLIVA * 0.85)
		M.b(s, q + Vector3(0, 0.02, 0.07), Vector3(0.15, 0.05, 0.01), M.C_CRISTAL)
	for k in 3:
		M.t(s, Vector3(-0.86, y2 - 0.12, 0.3 - k * 0.17), Vector3(-1.06, y2 + 0.08, 0.36 - k * 0.17), 0.055, 0.055, HIERRO_T, 8, M.METAL, M.PLASTICO)
	# cúpula del jefe con su ametralladora, y la escotilla abierta
	M.t(s, Vector3(-0.42, y2, -0.75), Vector3(-0.42, y2 + 0.2, -0.75), 0.4, 0.36, OLIVA, 18, M.METAL)
	for k in 6:
		var a := k * TAU / 6.0
		M.b(s, Vector3(-0.42 + sin(a) * 0.38, y2 + 0.11, -0.75 + cos(a) * 0.38), Vector3(0.12, 0.07, 0.04), M.C_CRISTAL)
	M.t(s, Vector3(-0.42, y2 + 0.2, -0.75), Vector3(-0.42, y2 + 0.205, -0.75), 0.27, 0.27, NEGRO, 16)
	M.co(s, Vector3(-0.42, y2 + 0.42, -1.06), Vector3(0.27, 0, 0), Vector3(0, 0.26, -0.06), Vector3(0, 0.006, 0.025), OLIVA, M.METAL)
	M.t(s, Vector3(-0.12, y2 + 0.2, -0.5), Vector3(-0.12, y2 + 0.42, -0.5), 0.025, 0.025, HIERRO_T, 6, M.METAL)
	M.b(s, Vector3(-0.12, y2 + 0.48, -0.42), Vector3(0.09, 0.13, 0.46), HIERRO_T, 0, 0, 0, false, M.METAL)
	M.t(s, Vector3(-0.12, y2 + 0.49, -0.2), Vector3(-0.12, y2 + 0.49, 0.42), 0.022, 0.018, HIERRO_T, 8, M.METAL)
	M.b(s, Vector3(0.0, y2 + 0.44, -0.4), Vector3(0.12, 0.16, 0.2), Color(0.3, 0.33, 0.2), 0, 0, 0, false, M.PANEL)
	# red de camuflaje enrollada, lona y antenas
	M.t(s, Vector3(-0.8, y2 + 0.13, -1.5), Vector3(0.8, y2 + 0.13, -1.5), 0.15, 0.15, Color(0.42, 0.4, 0.27), 10, M.LONA, M.LONA)
	for k in 14:
		M.bola(s, Vector3(-0.75 + k * 0.115, y2 + 0.16 + 0.03 * sin(k * 2.7), -1.5 + 0.06 * cos(k * 1.9)), Vector3(0.1, 0.13, 0.15), [Color(0.33, 0.36, 0.2), Color(0.46, 0.4, 0.26), Color(0.26, 0.28, 0.17)][k % 3], 6, M.CUERO)
	M.t(s, Vector3(0.82, y2, -1.25), Vector3(0.95, y2 + 2.1, -1.6), 0.018, 0.006, NEGRO, 5)
	M.t(s, Vector3(-0.85, y2, -1.25), Vector3(-0.92, y2 + 1.4, -1.45), 0.014, 0.006, NEGRO, 5)
	for l in [-1.0, 1.0]:
		var c := Vector3(l * 1.265, y + 0.93, -1.55)
		var nl := Vector3(l * (y2 - y1), w - t, 0).normalized()
		var ul := Vector3(-l * (w - t), y2 - y1, 0).normalized()
		s.cuad(c + nl * 0.012 - ul * 0.2 + Vector3(0, 0, 0.24 * l), c + nl * 0.012 - ul * 0.2 - Vector3(0, 0, 0.24 * l), c + nl * 0.012 + ul * 0.2 - Vector3(0, 0, 0.24 * l), c + nl * 0.012 + ul * 0.2 + Vector3(0, 0, 0.24 * l), Color(0.95, 0.95, 0.9), M.dorsal(2), nl)
	info["radio"] = r
	info["techo"] = y2 + 0.25
	info["capo"] = 1.4
	info["ruedas"] = [Vector3(1.22, r, 1.75), Vector3(-1.22, r, 1.75), Vector3(1.22, r, -1.75), Vector3(-1.22, r, -1.75)]
	info["escapes"] = [Vector3(0.9, y1 + 0.26, -2.95), Vector3(-0.9, y1 + 0.26, -2.95)]
	info["ancho_rueda"] = 0.5
	info["largo"] = 5.6
	info["ancho"] = 3.15
	info["ruedas_visibles"] = false
	info["orugas_propias"] = true


static func _canon_caza(s: RefCounted) -> void:
	M.t(s, Vector3(0, 0, 0.1), Vector3(0, 0, 0.55), 0.24, 0.19, M.PINTA, 18, M.PANEL)
	M.t(s, Vector3(0, 0, 0.55), Vector3(0, 0, 1.9), 0.13, 0.115, M.PINTA, 16, M.PANEL)
	M.t(s, Vector3(0, 0, 1.9), Vector3(0, 0, 2.3), 0.15, 0.15, OLIVA, 16, M.METAL)
	M.t(s, Vector3(0, 0, 2.3), Vector3(0, 0, 3.7), 0.1, 0.09, M.PINTA, 16, M.PANEL)
	# freno de boca de doble cámara
	for q in [[3.7, 3.86, 0.15], [3.92, 4.08, 0.15]]:
		M.t(s, Vector3(0, 0, q[0]), Vector3(0, 0, q[1]), q[2], q[2], HIERRO_T, 14, M.METAL, M.METAL)
	M.t(s, Vector3(0, 0, 3.84), Vector3(0, 0, 3.94), 0.09, 0.09, HIERRO_T, 12, M.METAL)
	disco(s, Vector3(0, 0, 4.085), 0.075, Vector3(0, 0, 1), Color(0.01, 0.01, 0.01), M.LISA, 12)
	for k in 5:
		M.t(s, Vector3(0, 0, 0.72 + k * 0.26), Vector3(0, 0, 0.75 + k * 0.26), 0.136, 0.136, HIERRO_T, 14, M.METAL)


static func _obus(s: RefCounted, info: Dictionary) -> void:
	var r := 0.5
	var y := 0.7
	for l in [-1.0, 1.0]:
		rodaje(s, l * 1.35, l, 6.6, r, 0.56, 7)
		M.b(s, Vector3(l * 1.36, r * 2.06, 0.1), Vector3(0.7, 0.045, 6.5), M.PINTA, 0, 0, 0, true)
		remaches(s, Vector3(l * 1.7, r * 2.09, 3.0), Vector3(l * 1.7, r * 2.09, -2.9), 16, Vector3.UP)
	M.b(s, Vector3(0, y, 0), Vector3(2.1, 0.62, 6.2), HIERRO_T)
	# casco: compartimento del motor delante, plataforma de tiro detrás
	M.b(s, Vector3(0, y + 0.55, 1.75), Vector3(2.7, 0.62, 2.7), M.PINTA, 1.0, 0.0, 0.1, true)
	for l in [-0.62, 0.62]:
		M.b(s, Vector3(l, y + 0.88, 1.5), Vector3(0.95, 0.05, 1.1), Color.WHITE, 0, 0, 0, false, M.RADIADOR)
	remaches(s, Vector3(-1.2, y + 0.3, 3.09), Vector3(1.2, y + 0.3, 3.09), 9, Vector3(0, 0, 1), 0.03)
	M.b(s, Vector3(0, y + 0.42, -1.35), Vector3(2.8, 0.1, 3.7), Color(0.5, 0.52, 0.4), 0, 0, 0, false, M.DIAMANTE)
	# cabina del conductor a la izquierda, blindada, con sus mirillas
	M.b(s, Vector3(0.95, y + 1.15, 1.0), Vector3(0.95, 0.72, 1.3), M.PINTA, 0.42, 0.05, 0.1, true)
	M.b(s, Vector3(0.95, y + 1.2, 1.47), Vector3(0.62, 0.17, 0.2), OLIVA, 0.08)
	M.b(s, Vector3(0.95, y + 1.2, 1.575), Vector3(0.46, 0.055, 0.02), M.C_CRISTAL)
	M.t(s, Vector3(0.95, y + 1.5, 0.85), Vector3(0.95, y + 1.56, 0.85), 0.28, 0.26, OLIVA, 16, M.METAL)
	remaches(s, Vector3(0.62, y + 1.52, 1.0), Vector3(1.28, y + 1.52, 1.0), 4, Vector3.UP)
	# escudo del cañón: planchas en ángulo a los lados del tubo
	for l in [-1.0, 1.0]:
		plancha(s, Vector3(l * 0.42, y + 0.5, 0.35), Vector3(l * 1.5, y + 0.5, 0.02), Vector3(l * 1.36, y + 2.35, -0.25), Vector3(l * 0.42, y + 2.55, 0.02), M.PINTA, M.PANEL, Vector3(0, 0.1, 1), 0.07)
		s.cuad(Vector3(l * 0.42, y + 0.5, 0.27), Vector3(l * 1.5, y + 0.5, -0.06), Vector3(l * 1.36, y + 2.35, -0.33), Vector3(l * 0.42, y + 2.55, -0.06), OLIVA * 0.8, M.PANEL, Vector3(0, 0, -1))
		plancha(s, Vector3(l * 1.5, y + 0.5, 0.02), Vector3(l * 1.52, y + 0.5, -1.5), Vector3(l * 1.4, y + 1.75, -1.35), Vector3(l * 1.36, y + 2.35, -0.25), M.PINTA, M.PANEL, Vector3(l, 0.1, 0), 0.06)
		s.cuad(Vector3(l * 1.43, y + 0.5, 0.0), Vector3(l * 1.45, y + 0.5, -1.5), Vector3(l * 1.33, y + 1.75, -1.35), Vector3(l * 1.29, y + 2.35, -0.27), OLIVA * 0.8, M.PANEL, Vector3(-l, 0, 0))
		remaches(s, Vector3(l * 0.5, y + 0.62, 0.35), Vector3(l * 1.42, y + 0.62, 0.05), 6, Vector3(0, 0, 1), 0.028)
		remaches(s, Vector3(l * 0.5, y + 2.42, 0.03), Vector3(l * 1.3, y + 2.26, -0.2), 5, Vector3(0, 0, 1), 0.028)
		remaches(s, Vector3(l * 1.525, y + 0.62, -0.1), Vector3(l * 1.535, y + 0.62, -1.4), 7, Vector3(l, 0, 0), 0.028)
		M.b(s, Vector3(l * 0.86, y + 1.75, 0.17), Vector3(0.3, 0.09, 0.05), M.C_CRISTAL)
		# cureña: dos gualderas que sujetan el tubo, con el volante de puntería
		M.co(s, Vector3(l * 0.44, y + 1.15, -0.45), Vector3(0.05, 0, 0), Vector3(0, 0.68, 0.0), Vector3(0, -0.12, 0.5), OLIVA, M.METAL)
		M.t(s, Vector3(l * 0.38, 2.3, -0.35), Vector3(l * 0.56, 2.3, -0.35), 0.17, 0.17, HIERRO_T, 14, M.METAL)
		M.t(s, Vector3(l * 0.62, y + 1.05, -0.75), Vector3(l * 0.66, y + 1.05, -0.75), 0.24, 0.24, HIERRO_T, 16, M.cara_rueda(5), M.cara_rueda(5))
		# proyectiles en su estante
		for k in 5:
			var c := Vector3(l * 1.12, y + 0.48, -1.75 - k * 0.27)
			M.t(s, c, c + Vector3(0, 0.55, 0), 0.115, 0.115, Color(0.72, 0.58, 0.25) if k % 2 == 0 else Color(0.4, 0.42, 0.28), 12, M.METAL)
			M.t(s, c + Vector3(0, 0.55, 0), c + Vector3(0, 0.86, 0), 0.115, 0.02, Color(0.45, 0.46, 0.3), 12, M.METAL)
			M.t(s, c + Vector3(0, 0.6, 0), c + Vector3(0, 0.64, 0), 0.112, 0.108, Color(0.85, 0.7, 0.15), 12, M.LISA)
		M.b(s, Vector3(l * 1.12, y + 0.72, -2.29), Vector3(0.3, 0.05, 1.5), HIERRO_T)
		M.b(s, Vector3(l * 1.42, y + 0.8, -2.4), Vector3(0.05, 0.7, 1.6), M.PINTA, 0, 0, 0, true)
		# arados que se clavan al disparar
		M.t(s, Vector3(l * 0.85, y + 0.1, -3.1), Vector3(l * 0.95, y - 0.12, -3.85), 0.09, 0.09, OLIVA, 8, M.METAL)
		M.co(s, Vector3(l * 0.95, y - 0.12, -3.95), Vector3(0.42, 0, 0), Vector3(0, 0.34, -0.12), Vector3(0, 0.015, 0.04), OLIVA * 0.85, M.METAL)
		M.t(s, Vector3(l * 0.7, y + 0.6, -3.0), Vector3(l * 0.9, y + 0.1, -3.8), 0.04, 0.04, M.C_CROMO, 8)
		# faros, ganchos y escape
		farol(s, Vector3(l * 1.35, r * 2.32, 3.2), 0.17)
		grillete(s, Vector3(l * 0.78, y - 0.02, 3.12), 0.15)
		M.b(s, Vector3(l * 1.4, y + 0.5, -3.22), Vector3(0.16, 0.1, 0.04), M.C_ROJO)
	franjas(s, Vector3(-1.32, y + 0.33, 3.115), Vector3(1.32, y + 0.33, 3.115), Vector3(1.32, y + 0.12, 3.115), Vector3(-1.32, y + 0.12, 3.115), Vector3(0, 0, 1), 10)
	bidon(s, Vector3(-1.36, r * 2.1 + 0.26, 0.95), 0.23, 1.0)
	sirena(s, Vector3(-1.36, y + 2.32, -0.2))
	M.t(s, Vector3(1.32, y + 2.3, -0.22), Vector3(1.32, y + 2.5, -0.22), 0.03, 0.03, HIERRO_T, 6, M.METAL)
	farol(s, Vector3(1.32, y + 2.62, -0.1), 0.16)
	M.t(s, Vector3(-1.2, y + 0.85, 1.9), Vector3(-1.2, y + 0.9, 0.7), 0.17, 0.17, Color(0.42, 0.26, 0.18), 14, M.OXIDO)
	M.t(s, Vector3(-1.2, y + 0.9, 0.72), Vector3(-1.28, y + 1.35, 0.5), 0.09, 0.1, Color(0.42, 0.26, 0.18), 10, M.OXIDO, M.PLASTICO)
	# dos artilleros con casco, y el equipo colgado
	for q in [[-0.75, -1.35, 0.4], [0.72, -1.9, -0.5]]:
		var c := Vector3(q[0], y + 0.47, q[1])
		M.t(s, c, c + Vector3(0, 0.75, 0), 0.17, 0.2, Color(0.3, 0.32, 0.2), 10, M.CUERO)
		M.bola(s, c + Vector3(0, 1.0, 0), Vector3(0.22, 0.28, 0.17), Color(0.36, 0.38, 0.24), 10, M.CUERO)
		M.bola(s, c + Vector3(0, 1.38, 0), Vector3(0.12, 0.15, 0.13), Color(0.8, 0.6, 0.46), 10, M.LISA)
		M.bola(s, c + Vector3(0, 1.44, -0.01), Vector3(0.165, 0.13, 0.175), Color(0.28, 0.3, 0.19), 10, M.METAL)
		for l in [-1.0, 1.0]:
			M.t(s, c + Vector3(l * 0.2, 1.1, 0), c + Vector3(l * 0.24, 0.8, float(q[2]) * 0.6 + 0.1), 0.065, 0.055, Color(0.36, 0.38, 0.24), 7, M.CUERO)
	M.t(s, Vector3(-1.3, y + 1.0, 2.3), Vector3(-1.45, y + 3.3, 1.9), 0.018, 0.006, NEGRO, 5)
	info["radio"] = r
	info["techo"] = 3.1
	info["capo"] = 1.5
	info["ruedas"] = [Vector3(1.35, r, 2.2), Vector3(-1.35, r, 2.2), Vector3(1.35, r, -2.2), Vector3(-1.35, r, -2.2)]
	info["escapes"] = [Vector3(-1.3, y + 1.4, 0.45)]
	info["ancho_rueda"] = 0.56
	info["largo"] = 7.2
	info["ancho"] = 3.4
	info["ruedas_visibles"] = false
	info["orugas_propias"] = true


static func _canon_obus(s: RefCounted) -> void:
	# recámara con contrapeso, cuna con los hermanos de freno y un tubo enorme
	M.redonda(s, Vector3(0, 0, -0.95), Vector3(0.62, 0.6, 0.85), 0.1, HIERRO_T)
	M.t(s, Vector3(0, 0, -1.37), Vector3(0, 0, -1.44), 0.2, 0.2, M.C_CROMO, 16, M.METAL, M.METAL)
	M.t(s, Vector3(0.33, 0.05, -1.05), Vector3(0.62, 0.05, -1.1), 0.035, 0.035, HIERRO_T, 6, M.METAL)
	M.b(s, Vector3(0, -0.24, 0.3), Vector3(0.5, 0.2, 2.4), OLIVA, 0, 0, 0, false, M.METAL)
	for x in [-0.14, 0.14]:
		M.t(s, Vector3(x, 0.31, -0.6), Vector3(x, 0.31, 1.2), 0.11, 0.11, OLIVA, 12, M.METAL, M.METAL)
		M.t(s, Vector3(x, 0.31, 1.2), Vector3(x, 0.31, 1.34), 0.06, 0.06, M.C_CROMO, 8)
	M.t(s, Vector3(0, 0, -0.55), Vector3(0, 0, 1.3), 0.25, 0.23, M.PINTA, 20, M.PANEL)
	M.t(s, Vector3(0, 0, 1.3), Vector3(0, 0, 1.42), 0.29, 0.29, HIERRO_T, 20, M.METAL)
	M.t(s, Vector3(0, 0, 1.42), Vector3(0, 0, 4.3), 0.2, 0.16, M.PINTA, 20, M.PANEL)
	for z in [2.2, 3.1]:
		M.t(s, Vector3(0, 0, z), Vector3(0, 0, z + 0.07), 0.205, 0.2, HIERRO_T, 18, M.METAL)
	# freno de boca con ventanas
	M.t(s, Vector3(0, 0, 4.3), Vector3(0, 0, 4.42), 0.18, 0.27, HIERRO_T, 16, M.METAL)
	M.t(s, Vector3(0, 0, 4.42), Vector3(0, 0, 4.95), 0.27, 0.25, HIERRO_T, 16, M.METAL, M.METAL)
	for l in [-1.0, 1.0]:
		for z in [4.56, 4.78]:
			M.b(s, Vector3(l * 0.235, 0, z), Vector3(0.09, 0.26, 0.13), Color(0.02, 0.02, 0.02))
	disco(s, Vector3(0, 0, 4.955), 0.14, Vector3(0, 0, 1), Color(0.01, 0.01, 0.01), M.LISA, 14)


static func _torreon(s: RefCounted, info: Dictionary) -> void:
	# casco largo y bajo de tanque pesado: glacis en escalón, guardabarros a todo lo largo y seis ruedas por lado
	var r := 0.5
	var y := 0.62
	for l in [-1.0, 1.0]:
		rodaje(s, l * 1.4, l, 7.0, r, 0.62, 6)
		M.b(s, Vector3(l * 1.42, r * 2.1, 0.0), Vector3(0.78, 0.045, 7.0), M.PINTA, 0, 0, 0, true)
		remaches(s, Vector3(l * 1.8, r * 2.13, 3.3), Vector3(l * 1.8, r * 2.13, -3.3), 20, Vector3.UP)
		for z in [2.4, 0.8, -0.8, -2.4]:
			M.co(s, Vector3(l * 1.12, r * 2.1 + 0.16, z), Vector3(0.12, -0.14 * l, 0) if l < 0.0 else Vector3(0.12, -0.14, 0), Vector3(0.012 * l, 0.012, 0), Vector3(0, 0, 0.02), HIERRO_T, M.METAL)
		# cajas de herramientas y cable de acero en los guardabarros
		M.b(s, Vector3(l * 1.46, r * 2.1 + 0.18, 1.5), Vector3(0.5, 0.3, 1.1), M.PINTA, 0.02, 0.02, 0.04, true)
		remaches(s, Vector3(l * 1.72, r * 2.1 + 0.28, 1.05), Vector3(l * 1.72, r * 2.1 + 0.28, 1.95), 4, Vector3(l, 0, 0))
		farol(s, Vector3(l * 1.38, r * 2.1 + 0.24, 3.42), 0.17)
		grillete(s, Vector3(l * 0.85, y + 0.12, 3.52), 0.16)
		M.b(s, Vector3(l * 1.5, r * 2.1 + 0.12, -3.48), Vector3(0.16, 0.1, 0.04), M.C_ROJO)
		M.t(s, Vector3(l * 0.62, 1.55, -2.75), Vector3(l * 0.62, 1.75, -3.5), 0.12, 0.13, Color(0.42, 0.26, 0.18), 12, M.OXIDO, M.PLASTICO)
	M.b(s, Vector3(0, y + 0.1, 0), Vector3(2.18, 0.6, 6.7), HIERRO_T)
	# planchas del morro
	plancha(s, Vector3(-1.09, y + 0.2, 3.5), Vector3(1.09, y + 0.2, 3.5), Vector3(1.09, 1.18, 3.05), Vector3(-1.09, 1.18, 3.05), M.PINTA, M.PANEL, Vector3(0, 0.3, 1), 0.08)
	plancha(s, Vector3(-1.09, 1.18, 3.05), Vector3(1.09, 1.18, 3.05), Vector3(1.09, 1.26, 2.25), Vector3(-1.09, 1.26, 2.25), M.PINTA, M.PANEL, Vector3.UP, 0.08)
	plancha(s, Vector3(-1.09, 1.26, 2.25), Vector3(1.09, 1.26, 2.25), Vector3(1.09, 1.68, 2.05), Vector3(-1.09, 1.68, 2.05), M.PINTA, M.PANEL, Vector3(0, 0.2, 1), 0.08)
	plancha(s, Vector3(-1.05, y - 0.15, 3.1), Vector3(1.05, y - 0.15, 3.1), Vector3(1.09, y + 0.2, 3.5), Vector3(-1.09, y + 0.2, 3.5), M.PINTA, M.PANEL, Vector3(0, -0.5, 1), 0.08)
	franjas(s, Vector3(-0.95, y + 0.24, 3.488), Vector3(0.95, y + 0.24, 3.488), Vector3(0.95, y + 0.42, 3.345), Vector3(-0.95, y + 0.42, 3.345), Vector3(0, 0.5, 1), 8)
	remaches(s, Vector3(-1.0, 1.14, 3.1), Vector3(1.0, 1.14, 3.1), 9, Vector3(0, 0.4, 1), 0.035)
	remaches(s, Vector3(-1.0, 1.33, 2.24), Vector3(1.0, 1.33, 2.24), 9, Vector3(0, 0.2, 1), 0.035)
	# mirilla del conductor y ametralladora de casco
	M.b(s, Vector3(-0.45, 1.48, 2.2), Vector3(0.52, 0.2, 0.14), OLIVA, 0.03, 0, 0.03)
	M.b(s, Vector3(-0.45, 1.48, 2.275), Vector3(0.36, 0.05, 0.02), M.C_CRISTAL)
	M.bola(s, Vector3(0.55, 1.46, 2.14), Vector3(0.19, 0.19, 0.16), OLIVA, 12, M.METAL)
	M.t(s, Vector3(0.55, 1.46, 2.25), Vector3(0.55, 1.46, 2.75), 0.035, 0.028, HIERRO_T, 8, M.METAL)
	# cubierta y compartimento del motor
	M.b(s, Vector3(0, 1.42, -0.55), Vector3(2.18, 0.52, 5.2), M.PINTA, 0.0, 0.0, 0.0, true)
	plancha(s, Vector3(-1.09, 0.7, -3.5), Vector3(1.09, 0.7, -3.5), Vector3(1.09, 1.66, -3.14), Vector3(-1.09, 1.66, -3.14), M.PINTA, M.PANEL, Vector3(0, 0.3, -1), 0.08)
	for l in [-0.55, 0.55]:
		M.b(s, Vector3(l, 1.7, -2.5), Vector3(0.85, 0.05, 1.0), Color.WHITE, 0, 0, 0, false, M.RADIADOR)
	remaches(s, Vector3(-1.0, 1.55, -3.2), Vector3(1.0, 1.55, -3.2), 9, Vector3(0, 0.3, -1), 0.035)
	for l in [-1.0, 1.0]:
		remaches(s, Vector3(l * 1.095, 1.6, 1.9), Vector3(l * 1.095, 1.6, -3.0), 13, Vector3(l, 0, 0), 0.03)
	M.t(s, Vector3(0, 1.66, 0.1), Vector3(0, TORRE_Y + 0.02, 0.1), 1.08, 1.05, HIERRO_T, 26, M.METAL)
	bidon(s, Vector3(-1.46, r * 2.1 + 0.27, -1.7), 0.24, 1.1)
	bidon(s, Vector3(1.46, r * 2.1 + 0.27, -1.7), 0.24, 1.1)
	M.t(s, Vector3(-0.95, 1.8, -3.0), Vector3(-1.05, 3.6, -3.3), 0.018, 0.006, NEGRO, 5)
	info["radio"] = r
	info["techo"] = TORRE_Y + 1.75
	info["capo"] = 1.6
	info["ruedas"] = [Vector3(1.4, r, 2.3), Vector3(-1.4, r, 2.3), Vector3(1.4, r, -2.3), Vector3(-1.4, r, -2.3)]
	info["escapes"] = [Vector3(0.62, 1.8, -3.6), Vector3(-0.62, 1.8, -3.6)]
	info["ancho_rueda"] = 0.62
	info["largo"] = 7.3
	info["ancho"] = 3.6
	info["ruedas_visibles"] = false
	info["orugas_propias"] = true


## Torre cuadrada: origen en el aro
static func _torre(s: RefCounted) -> void:
	var h := 1.5
	var a := 1.16
	var t := 1.02
	var f := 1.42
	var b := -1.72
	# cuatro planchas casi verticales y el techo
	plancha(s, Vector3(-a, 0.06, f), Vector3(a, 0.06, f), Vector3(t, h, f - 0.16), Vector3(-t, h, f - 0.16), M.PINTA, M.PANEL, Vector3(0, 0.1, 1), 0.09)
	plancha(s, Vector3(-a, 0.06, b), Vector3(a, 0.06, b), Vector3(t, h, b + 0.16), Vector3(-t, h, b + 0.16), M.PINTA, M.PANEL, Vector3(0, 0.1, -1), 0.09)
	plancha(s, Vector3(-t, h, f - 0.16), Vector3(t, h, f - 0.16), Vector3(t, h, b + 0.16), Vector3(-t, h, b + 0.16), M.PINTA, M.PANEL, Vector3.UP, 0.09)
	s.cuad(Vector3(-a, 0.06, f), Vector3(a, 0.06, f), Vector3(a, 0.06, b), Vector3(-a, 0.06, b), HIERRO_T, M.PLASTICO, Vector3.DOWN)
	for l in [-1.0, 1.0]:
		plancha(s, Vector3(l * a, 0.06, f), Vector3(l * a, 0.06, b), Vector3(l * t, h, b + 0.16), Vector3(l * t, h, f - 0.16), M.PINTA, M.PANEL, Vector3(l, 0.1, 0), 0.09)
		# cordones de soldadura en las esquinas, tornillos arriba y abajo, asideros y ganchos de izar
		for z in [[f, f - 0.16], [b, b + 0.16]]:
			M.t(s, Vector3(l * a, 0.06, z[0]), Vector3(l * t, h, z[1]), 0.045, 0.045, OLIVA, 6, M.METAL)
		remaches(s, Vector3(l * (a - 0.005), 0.16, f - 0.15), Vector3(l * (a - 0.005), 0.16, b + 0.15), 11, Vector3(l, 0.1, 0), 0.035)
		remaches(s, Vector3(l * (t + 0.012), h - 0.12, f - 0.3), Vector3(l * (t + 0.012), h - 0.12, b + 0.3), 9, Vector3(l, 0.1, 0), 0.035)
		M.t(s, Vector3(l * (a + 0.01), 0.72, 0.6), Vector3(l * (a + 0.01), 0.72, -0.3), 0.022, 0.022, HIERRO_T, 6, M.METAL)
		for z in [0.6, -0.3]:
			M.t(s, Vector3(l * (a - 0.1), 0.72, z), Vector3(l * (a + 0.01), 0.72, z), 0.022, 0.022, HIERRO_T, 5, M.METAL)
		for z in [f - 0.35, b + 0.35]:
			M.t(s, Vector3(l * t * 0.98, h - 0.05, z), Vector3(l * (t + 0.12), h + 0.08, z), 0.04, 0.03, HIERRO_T, 6, M.METAL)
		M.b(s, Vector3(l * (a - 0.03), 0.95, 0.95), Vector3(0.06, 0.09, 0.26), M.C_CRISTAL)
		s.cuad(Vector3(l * (a - 0.032), 0.42, -0.75 + 0.36 * l), Vector3(l * (a - 0.032), 0.42, -0.75 - 0.36 * l), Vector3(l * (a - 0.088), 1.12, -0.75 - 0.36 * l), Vector3(l * (a - 0.088), 1.12, -0.75 + 0.36 * l), Color(0.95, 0.95, 0.9), M.dorsal(6), Vector3(l, 0.1, 0))
	# cuña del mantelete
	M.redonda(s, Vector3(0, 0.82, f - 0.05), Vector3(1.05, 0.95, 0.5), 0.2, M.PINTA)
	remaches(s, Vector3(-0.42, 1.2, f + 0.2), Vector3(0.42, 1.2, f + 0.2), 5, Vector3(0, 0, 1), 0.035)
	remaches(s, Vector3(-0.42, 0.44, f + 0.2), Vector3(0.42, 0.44, f + 0.2), 5, Vector3(0, 0, 1), 0.035)
	# techo: cúpula, escotilla redonda, periscopios, ventilador, sirena y farol
	M.t(s, Vector3(0.45, h, -0.5), Vector3(0.45, h + 0.2, -0.5), 0.4, 0.37, OLIVA, 18, M.METAL)
	M.t(s, Vector3(0.45, h + 0.2, -0.5), Vector3(0.45, h + 0.25, -0.5), 0.33, 0.3, M.PINTA, 18, M.PANEL)
	for k in 6:
		var g := k * TAU / 6.0
		M.b(s, Vector3(0.45 + sin(g) * 0.38, h + 0.11, -0.5 + cos(g) * 0.38), Vector3(0.12, 0.07, 0.04), M.C_CRISTAL)
	M.t(s, Vector3(-0.5, h, -0.45), Vector3(-0.5, h + 0.06, -0.45), 0.34, 0.32, M.PINTA, 18, M.PANEL)
	M.t(s, Vector3(-0.68, h + 0.1, -0.45), Vector3(-0.32, h + 0.1, -0.45), 0.02, 0.02, HIERRO_T, 5, M.METAL)
	M.t(s, Vector3(-0.1, h, 0.55), Vector3(-0.1, h + 0.13, 0.55), 0.17, 0.12, OLIVA, 12, M.METAL)
	for x in [-0.6, 0.55]:
		M.b(s, Vector3(x, h + 0.08, 0.75), Vector3(0.18, 0.16, 0.15), OLIVA)
		M.b(s, Vector3(x, h + 0.1, 0.83), Vector3(0.14, 0.06, 0.01), M.C_CRISTAL)
	sirena(s, Vector3(-0.75, h, -1.2))
	M.t(s, Vector3(0.8, h, 0.35), Vector3(0.8, h + 0.2, 0.35), 0.03, 0.03, HIERRO_T, 6, M.METAL)
	farol(s, Vector3(0.8, h + 0.34, 0.47), 0.16)
	M.t(s, Vector3(0.8, h, -1.35), Vector3(0.9, h + 1.7, -1.7), 0.018, 0.006, NEGRO, 5)
	# lonas enrolladas en la trasera y escalerilla
	M.t(s, Vector3(-0.8, 0.55, b - 0.12), Vector3(0.8, 0.55, b - 0.12), 0.17, 0.17, Color(0.42, 0.4, 0.27), 10, M.LONA, M.LONA)
	for x in [-0.5, 0.5]:
		M.t(s, Vector3(x - 0.02, 0.55, b - 0.12), Vector3(x + 0.02, 0.55, b - 0.12), 0.18, 0.18, Color(0.25, 0.18, 0.12), 10, M.CUERO)
	M.t(s, Vector3(0, 1.0, b + 0.05), Vector3(0, 1.0, b - 0.1), 0.24, 0.22, OLIVA, 14, M.METAL)


static func _canon_torre(s: RefCounted) -> void:
	M.t(s, Vector3(0, 0, 0.0), Vector3(0, 0, 0.55), 0.33, 0.29, M.PINTA, 20, M.PANEL)
	M.t(s, Vector3(0, 0, 0.55), Vector3(0, 0, 2.75), 0.205, 0.175, M.PINTA, 20, M.PANEL)
	M.t(s, Vector3(0, 0, 0.55), Vector3(0, 0, 0.66), 0.25, 0.25, HIERRO_T, 18, M.METAL)
	M.t(s, Vector3(0, 0, 2.75), Vector3(0, 0, 3.0), 0.215, 0.215, HIERRO_T, 18, M.METAL, M.METAL)
	disco(s, Vector3(0, 0, 3.005), 0.13, Vector3(0, 0, 1), Color(0.01, 0.01, 0.01), M.LISA, 14)


# ------------------------------------------------------------------ el Jacuzzi

static func _jacuzzi(s: RefCounted, info: Dictionary) -> void:
	var bl := Color(0.97, 0.98, 0.99)
	var r := 0.4
	var y := 0.5
	# bañera cuadrada: faldón, y el borde ancho y redondeado con el hueco dentro
	M.redonda(s, Vector3(0, y + 0.3, 0), Vector3(2.3, 0.62, 2.9), 0.16, bl)
	var W := 1.22
	var L := 1.52
	var g := 0.3
	for l in [-1.0, 1.0]:
		M.redonda(s, Vector3(l * (W - g * 0.5), y + 0.68, 0), Vector3(g, 0.2, L * 2.0), 0.09, bl)
		M.redonda(s, Vector3(0, y + 0.68, l * (L - g * 0.5)), Vector3(W * 2.0, 0.2, g), 0.09, bl)
		# paredes de dentro, celestes
		s.cuad(Vector3(l * (W - g), y + 0.76, -L + g), Vector3(l * (W - g), y + 0.76, L - g), Vector3(l * (W - g - 0.08), y + 0.1, L - g), Vector3(l * (W - g - 0.08), y + 0.1, -L + g), Color(0.72, 0.9, 0.97), M.ESMALTE, Vector3(-l, 0, 0))
		s.cuad(Vector3(-W + g, y + 0.76, l * (L - g)), Vector3(W - g, y + 0.76, l * (L - g)), Vector3(W - g, y + 0.1, l * (L - g - 0.08)), Vector3(-W + g, y + 0.1, l * (L - g - 0.08)), Color(0.72, 0.9, 0.97), M.ESMALTE, Vector3(0, 0, -l))
		# tarima de listones por los costados, chorros cromados y estribo
		for k in 9:
			M.b(s, Vector3(l * 1.165, y + 0.28, -1.2 + k * 0.3), Vector3(0.03, 0.46, 0.27), Color(0.8, 0.55, 0.34), 0, 0, 0, false, M.MADERA)
		for k in 3:
			M.t(s, Vector3(l * (W - g + 0.01), y + 0.5, -0.8 + k * 0.8), Vector3(l * (W - g - 0.05), y + 0.5, -0.8 + k * 0.8), 0.06, 0.05, M.C_CROMO, 10, M.CROMO_C, M.PLASTICO)
		M.b(s, Vector3(l * 0.8, y + 0.32, 1.47), Vector3(0.34, 0.17, 0.05), M.C_FARO)
		M.b(s, Vector3(l * 0.85, y + 0.32, -1.47), Vector3(0.3, 0.13, 0.05), M.C_ROJO)
		# guardabarros pintados
		for z in [1.0, -1.02]:
			for k in 7:
				var a := PI * k / 7.0
				var b := PI * (k + 1) / 7.0
				var pa := Vector3(l * 1.3, r + sin(a) * 0.52, z + cos(a) * 0.52)
				var pb := Vector3(l * 1.3, r + sin(b) * 0.52, z + cos(b) * 0.52)
				M.co(s, (pa + pb) * 0.5, Vector3(0.17, 0, 0), (pb - pa) * 0.53, (pa + pb - Vector3(0, r * 2.0, z * 2.0)).normalized() * 0.02, M.PINTA, M.PANEL)
	M.b(s, Vector3(0, y - 0.06, 0), Vector3(1.9, 0.14, 2.7), Color(0.16, 0.17, 0.19))
	s.cuad(Vector3(-0.9, y + 0.12, 1.2), Vector3(0.9, y + 0.12, 1.2), Vector3(0.9, y + 0.12, -1.2), Vector3(-0.9, y + 0.12, -1.2), Color(0.72, 0.9, 0.97), M.ESMALTE, Vector3.UP)
	s.cuad(Vector3(-0.28, y + 0.2, 1.462), Vector3(0.28, y + 0.2, 1.462), Vector3(0.28, y + 0.35, 1.462), Vector3(-0.28, y + 0.35, 1.462), Color.WHITE, M.matricula(3), Vector3(0, 0, 1))
	# grifo doble, mando de burbujas, toalla y un patito
	M.t(s, Vector3(0, y + 0.76, 1.36), Vector3(0, y + 1.06, 1.36), 0.05, 0.045, M.C_CROMO, 10, M.CROMO_C)
	manguera(s, [Vector3(0, y + 1.04, 1.36), Vector3(0, y + 1.14, 1.28), Vector3(0, y + 1.1, 1.12), Vector3(0, y + 1.0, 1.08)], 0.045, M.C_CROMO, 8, M.CROMO_C)
	for l in [-1.0, 1.0]:
		M.t(s, Vector3(l * 0.2, y + 0.76, 1.36), Vector3(l * 0.2, y + 0.86, 1.36), 0.03, 0.03, M.C_CROMO, 8, M.CROMO_C)
		M.bola(s, Vector3(l * 0.2, y + 0.9, 1.36), Vector3(0.07, 0.05, 0.07), Color(0.9, 0.15, 0.1) if l > 0.0 else Color(0.15, 0.4, 0.9), 8, M.LISA)
	M.redonda(s, Vector3(0.85, y + 0.83, 1.32), Vector3(0.3, 0.1, 0.22), 0.05, Color(0.98, 0.5, 0.55))
	M.redonda(s, Vector3(0.85, y + 0.92, 1.32), Vector3(0.28, 0.09, 0.2), 0.04, Color(0.4, 0.75, 0.95))
	# mueblecito de atrás: motor, barril de cerveza de reserva y sombrilla
	M.b(s, Vector3(0, y + 0.32, -1.75), Vector3(1.5, 0.5, 0.55), Color.WHITE, 0, 0, 0, false, M.MOTOR)
	M.t(s, Vector3(0.45, y + 0.58, -1.75), Vector3(0.45, y + 1.12, -1.75), 0.24, 0.24, Color(0.72, 0.46, 0.26), 16, M.MADERA, M.MADERA)
	for q in [0.66, 1.04]:
		M.t(s, Vector3(0.45, y + float(q) - 0.02, -1.75), Vector3(0.45, y + float(q) + 0.02, -1.75), 0.25, 0.25, M.C_CROMO, 16, M.METAL)
	M.t(s, Vector3(0.45, y + 0.72, -1.99), Vector3(0.45, y + 0.72, -2.1), 0.03, 0.03, Color(0.87, 0.66, 0.24), 8, M.CROMO_C)
	# una caja de botellines al otro lado del barril
	M.b(s, Vector3(-0.4, y + 0.7, -1.75), Vector3(0.62, 0.24, 0.42), M.PINTA, 0, 0, 0, true)
	for ix in 4:
		for iz in 2:
			var bt := Vector3(-0.62 + ix * 0.15, y + 0.78, -1.85 + iz * 0.2)
			M.t(s, bt, bt + Vector3(0, 0.12, 0), 0.05, 0.05, Color(0.35, 0.2, 0.08), 7, M.VIDRIO)
			M.t(s, bt + Vector3(0, 0.12, 0), bt + Vector3(0, 0.26, 0), 0.03, 0.022, Color(0.35, 0.2, 0.08), 6, M.VIDRIO)
			M.t(s, bt + Vector3(0, 0.26, 0), bt + Vector3(0, 0.28, 0), 0.028, 0.028, Color(1.0, 0.8, 0.2), 6, M.METAL)
	for l in [-1.0, 1.0]:
		M.t(s, Vector3(l * 0.55, y + 0.3, -2.02), Vector3(l * 0.55, y + 0.36, -2.35), 0.07, 0.08, M.C_CROMO, 10, M.CROMO_C, M.PLASTICO)
	info["radio"] = r
	info["techo"] = 1.3
	info["alto_real"] = 2.5
	info["capo"] = 1.2
	info["ruedas"] = [Vector3(1.28, r, 1.0), Vector3(-1.28, r, 1.0), Vector3(1.28, r, -1.02), Vector3(-1.28, r, -1.02)]
	info["escapes"] = [Vector3(0.55, y + 0.38, -2.42), Vector3(-0.55, y + 0.38, -2.42)]
	info["ancho_rueda"] = 0.32
	info["largo"] = 4.0
	info["ancho"] = 2.7


## Lámina de agua con espuma: origen en su centro
static func _agua(s: RefCounted) -> void:
	var nx := 9
	var nz := 11
	var pp := PackedVector3Array()
	var tt := PackedVector2Array()
	for j in nz:
		for i in nx:
			var x := (float(i) / (nx - 1) - 0.5) * 1.82
			var z := (float(j) / (nz - 1) - 0.5) * 2.42
			pp.push_back(Vector3(x, 0.025 * sin(x * 7.0 + z * 3.0) + 0.02 * sin(z * 9.0), z))
			tt.push_back(M.uv(M.PLASTICO, float(i) / (nx - 1), float(j) / (nz - 1)))
	s.piel(pp, tt, nx, nz, Color(0.3, 0.8, 0.94), Vector3.UP)
	var rn := RandomNumberGenerator.new()
	rn.seed = 4
	for k in 34:
		var p := Vector3(rn.randf_range(-0.86, 0.86), 0.02, rn.randf_range(-1.12, 1.12))
		if absf(p.x) < 0.62 and absf(p.z + 0.42) < 0.5:
			p.z += 0.95
		var q := rn.randf_range(0.05, 0.13)
		M.bola(s, p, Vector3(q, q * 0.7, q), Color(1, 1, 1), 6, M.LISA)
	# el patito
	var d := Vector3(0.55, 0.08, 0.8)
	var am := Color(1.0, 0.84, 0.12)
	M.bola(s, d, Vector3(0.12, 0.09, 0.16), am, 8, M.LISA)
	M.bola(s, d + Vector3(0, 0.14, 0.08), Vector3(0.08, 0.08, 0.08), am, 8, M.LISA)
	M.t(s, d + Vector3(0, 0.13, 0.14), d + Vector3(0, 0.12, 0.23), 0.04, 0.02, Color(1.0, 0.5, 0.1), 6, M.LISA)
	for l in [-1.0, 1.0]:
		M.bola(s, d + Vector3(l * 0.04, 0.17, 0.14), Vector3(0.014, 0.018, 0.014), NEGRO, 5, M.LISA)


## Lo que lleva encima de la cara: ojos medio cerrados, dientes, cejas y los cuatro pelos de la calva
static func _cara(s: RefCounted) -> void:
	for l in [-1.0, 1.0]:
		var o := Vector3(l * 0.09, 1.686, 0.216)
		M.bola(s, o, Vector3(0.037, 0.034, 0.036), Color(0.93, 0.88, 0.84), 10, M.LISA)
		M.bola(s, o + Vector3(-l * 0.004, -0.004, 0.027), Vector3(0.0155, 0.0165, 0.011), Color(0.24, 0.36, 0.4), 8, M.LISA)
		M.bola(s, o + Vector3(-l * 0.004, -0.004, 0.0345), Vector3(0.0075, 0.0085, 0.006), Color(0.02, 0.02, 0.02), 6, M.LISA)
		# cejas peludas
		for k in 7:
			var x := o.x + (k - 3) * 0.017
			var y := 1.742 - 0.004 * absf(k - 3.0)
			M.t(s, Vector3(x, y, 0.255 - absf(x) * 0.12), Vector3(x + l * 0.02, y + 0.014 + 0.004 * (k % 3), 0.262 - absf(x) * 0.12), 0.007, 0.003, Color(0.2, 0.13, 0.09), 4, M.LISA)
	# dientes: amarillentos, y le falta uno
	for k in 8:
		if k == 5:
			continue
		var x := (k - 3.5) * 0.0215
		var y := 1.524 + 1.6 * x * x
		M.b(s, Vector3(x, y - 0.014, 0.272 - 2.4 * x * x), Vector3(0.019, 0.026 + 0.004 * (k % 2), 0.012), Color(0.93, 0.87, 0.66))
	M.bola(s, Vector3(0, 1.474, 0.24), Vector3(0.05, 0.016, 0.05), Color(0.72, 0.25, 0.27), 8, M.LISA)


## La jarra: origen en el centro de su base; el asa queda en −x
static func _jarra(s: RefCounted) -> void:
	var vid := Color(0.86, 0.92, 0.96)
	M.t(s, Vector3.ZERO, Vector3(0, 0.05, 0), 0.155, 0.15, vid, 16, M.LISA)
	M.t(s, Vector3(0, 0.05, 0), Vector3(0, 0.33, 0), 0.135, 0.14, Color(0.98, 0.62, 0.08, 0.75), 16, M.LISA)
	for k in 10:
		var a := k * TAU / 10.0
		M.t(s, Vector3(cos(a) * 0.142, 0.03, sin(a) * 0.142), Vector3(cos(a) * 0.147, 0.37, sin(a) * 0.147), 0.017, 0.017, vid, 5, M.LISA)
	M.t(s, Vector3(0, 0.36, 0), Vector3(0, 0.39, 0), 0.158, 0.158, vid, 16, M.LISA)
	for q in [[0.0, 0.4, 0.0, 0.145], [0.08, 0.43, 0.05, 0.075], [-0.08, 0.43, 0.03, 0.085], [0.0, 0.44, -0.07, 0.08], [0.1, 0.35, 0.11, 0.05], [0.02, 0.46, 0.05, 0.07], [0.12, 0.27, 0.09, 0.03]]:
		M.bola(s, Vector3(q[0], q[1], q[2]), Vector3(q[3], float(q[3]) * 0.75, q[3]), Color(1.0, 0.98, 0.92), 8, M.LISA)
	manguera(s, [Vector3(-0.14, 0.31, 0), Vector3(-0.23, 0.3, 0), Vector3(-0.25, 0.2, 0), Vector3(-0.23, 0.1, 0), Vector3(-0.14, 0.08, 0)], 0.026, vid, 7, M.LISA)


static var _mat_piel: ShaderMaterial

## Piel de verdad: manchas, poros, barba y vello según el alfa del vértice, mojada y con la sombra rojiza
static func material_piel() -> ShaderMaterial:
	if _mat_piel == null:
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode cull_disabled;
varying vec3 lp;
float hash(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float ruido(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}
void vertex() { lp = VERTEX; }
void fragment() {
	vec3 b = pow(COLOR.rgb, vec3(2.2));
	float m1 = ruido(lp * 6.0);
	float m2 = ruido(lp * 23.0 + 4.0);
	float poro = ruido(lp * 120.0);
	b *= mix(vec3(1.04, 1.02, 1.0), vec3(1.0, 0.86, 0.82), m1 * 0.45);
	b *= 0.96 + 0.06 * m2;
	float h = COLOR.a * 2.0;
	vec3 pelo = vec3(0.028, 0.017, 0.011);
	if (h > 1.02) {
		// corona de pelo grasiento
		float hebra = ruido(vec3(lp.x * 60.0, lp.y * 14.0, lp.z * 90.0));
		b = mix(b, mix(pelo, pelo * 3.2, hebra), smoothstep(0.25, 0.5, (h - 1.0) * 0.9 + (m2 - 0.5) * 0.7));
	} else if (h > 0.02) {
		// barba de días: una sombra azulada y ya
		b = mix(b, b * vec3(0.5, 0.52, 0.58), h * 0.62 * (0.85 + 0.3 * poro));
	}
	ALBEDO = b;
	ROUGHNESS = 0.42 + 0.2 * poro;
	SPECULAR = 0.45;
	NORMAL = normalize(NORMAL + (vec3(ruido(lp * 60.0), ruido(lp * 60.0 + 9.0), ruido(lp * 60.0 + 19.0)) - 0.5) * 0.05);
}
void light() {
	float ndl = dot(NORMAL, LIGHT);
	vec3 w = clamp((vec3(ndl) + vec3(0.32, 0.17, 0.13)) / (vec3(1.0) + vec3(0.32, 0.17, 0.13)), 0.0, 1.0);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * w / PI;
	float s = pow(max(0.0, dot(NORMAL, normalize(LIGHT + VIEW))), 55.0);
	SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * s * 0.14 * step(0.0, ndl);
}
"""
		_mat_piel = ShaderMaterial.new()
		_mat_piel.shader = Datos.cache_shader(sh)
	return _mat_piel
