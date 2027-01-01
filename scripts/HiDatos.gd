extends RefCounted
## MODO HISTORIA: qué hay en cada rincón, cuánto vale y cómo se monta.
## Una cosa es un texto: "tipo:id" o "tipo:id:valor".  p = pieza de motor · n = pieza del coche · r = juego de ruedas · m = motor · c = consumible

const COCHES := ["cajon", "ranchera", "utilitario", "furgo", "funebre", "pickup", "salchicha", "furgoneta_helados", "berlina31", "camion", "autobus", "prototipo",
	"cazatormentas", "cosechadora", "ocho_ruedas", "cisterna", "tanque_ligero", "moto_engranaje", "record_plata", "camion_cerdos", "tanque_medio", "cazacarros", "camion_minero", "tanque_pesado"]          # sin nadie dentro: están abandonados
const NOM := {"gasolinera": "Gasolinera", "surtidor": "Surtidor", "taller": "Taller", "casa": "La casa del abuelo", "torre_agua": "Depósito de agua", "ruina": "Ruinas", "silo": "Silos", "caravana": "Caravana", "vuelco": "Camión volcado",
	"estacion": "Estación", "pozo": "Pozo", "bunker": "Búnker", "contenedores": "Contenedores", "mina": "Mina", "motel": "Motel", "fuerte": "Fuerte", "avion": "Avión estrellado", "ermita": "Ermita", "faro": "El faro",
	"barco": "Carguero varado", "petroleo": "Pozo en llamas", "feria": "Parque abandonado", "coloso": "El coloso", "cohete": "El cohete", "ballena": "Esqueleto gigante", "radar": "Radiotelescopio", "descarrilado": "Tren descarrilado", "desguace": "Desguace",
	"pueblo": "Las Ánimas", "polvorin": "Polvorín militar", "palacio": "Hotel Oriente", "convoy": "Convoy perdido", "ciudad": "Valdesol, la ciudad"}
## Los que quedan muy apartados: lo mejor del desierto, y nadie te asegura la gasolina de la vuelta
const LEJOS := ["pueblo", "polvorin", "palacio", "convoy"]
const PRIMERO := "todoterreno"
const COLORES := [["c83a24", "e8e2d0"], ["d8b04a", "5a3a22"], ["3f6f8f", "e8e2d0"], ["6f8a4a", "e0d6b8"], ["a8482a", "2a2a2c"], ["8a8f94", "3a3d42"], ["b8683a", "f0e4c8"], ["4a5a3a", "8a7a58"]]
const NO := ["enganche_doble", "enganche_seis", "remolcador", "premio", "morro_rebufo", "drs", "confeti", "pegatinas", "cometa", "autorreparacion", "gato", "gato_boxes", "escoba", "corte_inyeccion", "kebab", "aceite_freir", "gasolina_avion"]
const MALOS := ["electrico", "carbon", "vapor", "solar", "regen", "dinamo", "vuelo_libre", "nitro_cargas", "eyectable", "distrae", "aspira", "despierta", "gancho", "para", "estela", "surf", "rebota", "vuelo", "flota_globo"]
const MOTORES := ["tres600", "cuatro16", "diesel25", "seis30", "bloque7", "rotativo", "radial", "v8", "v10", "v12lancha", "tanque", "boxer12", "petrolero", "v24", "w16"]
const RUEDAS := ["mixtas", "taco", "balonas", "rally", "all_terrain", "tractor", "estrechas", "avion", "cadenas", "dakar", "radios_clasicas", "clavos_nieve", "macizas", "slicks", "oruga", "oruga_ligera", "oruga_gigante", "engranajes", "palas", "lunar", "panal", "record"]
const GRANDES := ["suspension", "deposito", "aleron", "antivuelco", "lastre", "caja", "chasis_tubular", "barra_torreta", "reductora", "frenos_disco", "dep_auxiliar", "carenado"]
const CONSUMO := {
	"aceite": ["Lata de aceite", "Sube el aceite del motor", 18, "aceite_freir"], "agua": ["Garrafa de agua", "Para el radiador", 6, "gasolina_avion"], "garrafa": ["Bidón de gasolina", "", 8, "s:garrafa"],
	"rueda": ["Rueda de repuesto", "Cambia una rueda rota", 45, "s:repuesto"], "kit": ["Caja de herramientas", "Arregla el motor y los golpes. Se gasta", 90, "s:tecnico"],
	"chatarra": ["Chatarra", "Para venderla", 0, "s:chatarra"], "dinero": ["Dinero", "", 0, "s:dinero"],
	"balas": ["Balas", "Para el revólver y el rifle", 24, "a:balas"], "cartuchos": ["Cartuchos", "Para la escopeta", 38, "a:cartuchos"]}
## Las armas: nombre, qué dice, precio, lo que le cabe y qué munición gasta
const ARMAS := {"revolver": ["Revólver", "Seis tiros. Con dos en el cuerpo o uno en la cabeza cae cualquiera", 320, 6, "balas"],
	"escopeta": ["Escopeta de dos cañones", "De cerca no falla. De lejos, ni la intentes", 480, 2, "cartuchos"],
	"rifle": ["Rifle de palanca", "El que más lejos llega. Uno basta casi siempre", 760, 7, "balas"]}
const MK_MAX := 3
const AGUANTE := 0.018          # aceite que se va por kilómetro

const NOTAS := [
	["En la mesa de la cocina", "Si lees esto es que por fin has venido.\n\nMe he ido al norte con el camión de los bidones. El faro lleva once años apagado y a mí me quedan pocos para verlo encendido.\n\nTe dejo el todoterreno. Tose, pero anda. No corras: aquí lo que mata no es la velocidad, es quedarse sin gasolina.\n\n— El abuelo"],
	["Una hoja en la caravana", "Las gasolineras ya no las rellena nadie. Lo que queda en el tanque es lo que queda. Apunta los litros antes de pagar y no llenes por llenar: deja algo al que venga detrás."],
	["Cuaderno mojado", "Aceite y agua. Aceite y agua. Aceite y agua.\n\nMe lo repetía mi padre y me reía. Hoy he fundido el segundo motor. Ya no me río."],
	["Pegado con cinta", "Si el camino se parte en dos, los dos llegan. Uno suele tener más gasolina y el otro mejores piezas. Lo que no hay es vuelta atrás barata."],
	["Carta sin mandar", "Hoy ha pasado un viejo con un camión lleno de bidones. Le he preguntado que adónde iba con tanta prisa y me ha dicho: «Prisa ninguna. Es que no me quedan excusas»."],
	["Libreta de guardia", "Día 40. Los coches de fuera no son chatarra. A casi todos les falta una cosa sola. Ruedas a uno, motor al otro. Con paciencia y dos brazos se va uno de aquí en el que quiera."],
	["Detrás de un calendario", "En la muralla de polvo no se ve ni el capó. Luces, segunda y las estacas siempre a la izquierda. El que se pone nervioso se sale."],
	["Nota de taller", "A quien venga: las herramientas son de todos. Pon el dinero en el bote y mejora lo que lleves puesto. Lo que no lleves no te lo puedo mejorar, que no soy mago."],
	["Una servilleta", "Le he dejado al viejo de los bidones mi última lata de aceite. A cambio me ha contado cómo era la costa con el faro encendido. Creo que he salido ganando."],
	["Grabado en la pared", "Aquí esperé once días a que alguien pasara. Pasaron dos. Venían empujando. Nos fuimos los tres."],
	["Hoja de bitácora", "Desde lo alto de la bajada ya se huele el mar. He tenido que parar el motor para oírlo."],
	["En la puerta del faro", "He llegado, pero las piernas no me dan para la escalera. Son muchas y yo soy uno.\n\nHe dejado el depósito lleno arriba. Solo hay que subir y darle a la palanca.\n\nHazlo tú, que para eso has venido.\n\n— El abuelo"]]


static func parte(c: String) -> PackedStringArray:
	return c.split(":")


static func def(c: String) -> Dictionary:
	var q := parte(c)
	if q.size() < 2:
		return {}
	match q[0]:
		"p":
			return Datos.pieza(q[1])
		"n":
			return Datos.nivel_def(q[1])
		"r":
			return Datos.ruedas(q[1])
		"m":
			return Datos.motor(q[1])
	return {}


static func valor(c: String) -> float:
	var q := parte(c)
	return float(q[2]) if q.size() > 2 else 0.0


static func nombre(c: String) -> String:
	var q := parte(c)
	if q[0] == "c":
		match q[1]:
			"garrafa":
				return "Bidón vacío" if valor(c) < 0.05 else "Bidón con %s L" % num(valor(c))
			"chatarra":
				return "Chatarra (%d €)" % int(valor(c))
			"dinero":
				return "%d €" % int(valor(c))
			"balas", "cartuchos":
				var n := int(valor(c))
				return "%d %s" % [n, str(q[1]) if n != 1 else str(q[1]).left(-1)]
		return CONSUMO[q[1]][0]
	if q[0] == "a":
		return ARMAS[q[1]][0]
	var n := str(def(c).get("nombre", c))
	if q[0] == "r":
		n = "4 ruedas: " + n
	elif q[0] == "m":
		n = "Motor: " + n
	return n


static func num(v: float) -> String:
	return ("%.1f" % v).replace(".", ",") if v < 9.95 else str(roundi(v))


static func desc(c: String) -> String:
	var q := parte(c)
	if q[0] == "c":
		return CONSUMO[q[1]][1] if q[1] != "garrafa" else "Échalo en el depósito o llénalo en un surtidor (20 L)"
	if q[0] == "a":
		var n := int(valor(c))
		return str(ARMAS[q[1]][1]) + (" · %d dentro" % n if n > 0 else " · está vacío" if q[1] != "escopeta" else " · está vacía")
	var d := def(c)
	if q[0] == "m":
		return "%d CV · %d huecos para piezas · %d kg" % [int(d["hp"]), int(d["slots"]), int(d["peso"])]
	if q[0] == "r":
		return "Pista %d · arena %d · hasta %d km/h%s" % [int(float(d["duro"]) * 100), int(float(d["arena"]) * 100), int(d["vel"]), " · gastadas al %d %%" % int(valor(c) * 100.0) if valor(c) > 0.03 else ""]
	return str(d.get("desc", ""))


static func icono(c: String) -> String:
	var q := parte(c)
	if q[0] == "a":
		return "a:" + q[1]
	return {"p": "", "n": "", "r": "r:", "m": "m:"}[q[0]] + q[1] if q[0] != "c" else str(CONSUMO[q[1]][3])


## Las grandes se llevan en brazos; las pequeñas, en la mochila
static func grande(c: String) -> bool:
	var q := parte(c)
	match q[0]:
		"r", "m":
			return true
		"c":
			return q[1] in ["garrafa", "rueda"]
		"n":
			var d := def(c)
			return q[1] in GRANDES or str(d.get("sec", "")) == "LOCURAS" or absf(float(d.get("peso", 0))) >= 25.0
	return false


static func precio(c: String) -> int:
	var q := parte(c)
	match q[0]:
		"c":
			if q[1] in ["chatarra", "dinero"]:
				return int(valor(c))
			if q[1] in ["balas", "cartuchos"]:
				return int(CONSUMO[q[1]][2]) * int(valor(c))
			return int(CONSUMO[q[1]][2]) + (int(valor(c) * 9.0) if q[1] == "garrafa" else 0)
		"a":
			return int(ARMAS[q[1]][2])
		"n":
			return maxi(10, int(def(c).get("base", 30)) * (3 if int(def(c).get("max", 1)) > 1 else 1))
		"r":
			return maxi(5, int(float(def(c)["precio"]) * (1.0 - 0.8 * valor(c))))
	return maxi(5, int(def(c).get("precio", 20)))


static func venta(c: String) -> int:
	return precio(c) if c.begins_with("c:chatarra") else maxi(1, int(precio(c) * 0.35))


# ------------------------------------------------------------------ qué sale en cada sitio

static var _bolsas := {}

## Todas las piezas que pueden salir, con su precio
static func _bolsa(g: bool) -> Array:
	if _bolsas.has(g):
		return _bolsas[g]
	var o: Array = []
	for d: Dictionary in Datos.PIEZAS:
		if not g and not d["id"] in ["silenciador"]:
			o.append(["p:" + str(d["id"]), float(d["precio"]), 1.0])
	for d: Dictionary in Datos.NIVELES:
		var id := str(d["id"])
		if d.has("cacharro") or Datos.REMOLQUES.has(id) or Datos.DE_CAJA.has(id) or id in NO or str(d["sec"]) == "ARMAS":
			continue
		var malo := false
		for k in d.get("fx", {}):
			malo = malo or k in MALOS
		if malo or grande("n:" + id) != g:
			continue
		o.append(["n:" + id, float(precio("n:" + id)), {"caja": 5.0, "deposito": 4.0, "suspension": 3.0, "embrague": 2.0, "diferencial": 2.5, "direccion": 2.0, "antivuelco": 1.6, "bajos": 1.5, "llantas": 1.4}.get(id, 0.55)])
	_bolsas[g] = o
	return o


static func tope(k: int) -> float:
	return 170.0 * pow(1.60, k)


static func _elige(rng: RandomNumberGenerator, l: Array, k: int) -> String:
	var t := tope(k)
	var suma := 0.0
	var w := PackedFloat32Array()
	for q: Array in l:
		var v := 0.0
		if float(q[1]) <= t:
			v = float(q[2]) / (1.0 + 0.55 * absf(log(maxf(1.0, float(q[1])) / (t * 0.45))))
		w.append(v)
		suma += v
	var r := rng.randf() * suma
	for i in l.size():
		r -= w[i]
		if r <= 0.0:
			return l[i][0]
	return l[0][0]


## Lo que hay en el hueco i de un sitio ("" = nada). Sale siempre lo mismo con la misma semilla
## n = cuántos juegan (con dos o más no hay huecos vacíos) · x = de propina (solo jugando varios: 1, 2…)
## q = cómo es el hueco: 0 cosa pequeña, 1 grande, 2 premio (lo mejor del sitio, donde cuesta llegar), 3 bidón con gasolina
static func botin(semilla: int, k: int, s: int, i: int, tipo: String, q: int, n := 1, x := 0) -> String:
	var g := q == 1
	var rng := RandomNumberGenerator.new()
	var apartado := tipo in LEJOS
	if q >= 2:
		rng.seed = hash([semilla, k, s, i, "p", x])
		if q == 4:          # un arma colgada
			if x > 0:
				return ""
			var ar := rng.randf()
			var id := "revolver" if ar < 0.34 else "escopeta" if ar < 0.72 else "rifle"
			return "a:%s:%d" % [id, rng.randi_range(1, 2 if id == "escopeta" else 3)]
		if q == 5:          # munición: con suerte, para un apuro
			if rng.randf() < (0.25 if x == 0 else 0.7):
				return ""
			return "c:balas:%d" % rng.randi_range(1, 3) if rng.randf() < 0.62 else "c:cartuchos:%d" % rng.randi_range(1, 2)
		if x > 0 and rng.randf() < 0.45:
			return ""
		if q == 3:
			return "c:garrafa:%d" % roundi(rng.randf_range(2.8, 5.6) * (1.0 if k < 6 else 0.75))
		return _elige(rng, _bolsa(rng.randf() < 0.45), mini(13, k + (4 if not apartado else 6))) if rng.randf() < (0.72 if not apartado else 0.85) else "c:dinero:%d" % int((90.0 + 45.0 * k) * rng.randf_range(0.8, 1.3))
	if tipo == "ciudad" and hash([semilla, i, x, "v"]) % 100 < (52 if not g else 40):          # la ciudad es grande: más de la mitad ya está rebuscado
		return ""
	rng.seed = hash([semilla, k, s, i, "b"]) if x == 0 else hash([semilla, k, s, i, "b", x])
	if rng.randf() < ((0.16 if not g else 0.10) if n < 2 else 0.0) + (0.52 if x > 0 else 0.0):
		return ""
	var pe := mini(12, k + {"bunker": 2, "fuerte": 1, "avion": 2, "mina": 1, "taller": 1, "contenedores": 1, "desguace": 1, "barco": 1, "cohete": 2, "radar": 2, "coloso": 1, "petroleo": 1, "pueblo": 2, "polvorin": 4, "palacio": 4, "convoy": 3, "ciudad": 3}.get(tipo, 0))
	var a := rng.randf()
	if tipo == "casa" and k == 0:          # el principio: lo justo para salir
		return ["c:aceite", "c:dinero:40", "c:agua", "p:filtro", "c:kit", "n:embrague"][i % 6] if not g else ["c:garrafa:4", "n:caja", "c:rueda", "r:mixtas"][i % 4]
	if g:
		var bid := {"gasolinera": 0.30, "surtidor": 0.34, "silo": 0.26, "vuelco": 0.26, "caravana": 0.24, "descarrilado": 0.30, "petroleo": 0.34, "pueblo": 0.14, "polvorin": 0.10, "palacio": 0.08, "convoy": 0.22, "ciudad": 0.12}.get(tipo, 0.17) as float
		if a < bid:          # casi todos los bidones están a medias o secos (pero sirven para llevar)
			return "c:garrafa:%d" % [0, 0, 1, 2, 2, 3, 4, 6][rng.randi() % 8]
		if a < bid + 0.10:
			return "c:rueda"
		if a < bid + 0.24:
			var l: Array = []
			for id: String in RUEDAS:
				l.append(["r:" + id, float(Datos.ruedas(id)["precio"]), 1.0])
			var r := _elige(rng, l, pe)
			return r + (":%.2f" % rng.randf_range(0.05, 0.5) if rng.randf() < 0.5 else "")
		if a < bid + 0.36:
			var l: Array = []
			for id: String in MOTORES:
				l.append(["m:" + id, float(Datos.motor(id)["precio"]) * 0.6, 1.0])
			return _elige(rng, l, pe)
		if a < bid + 0.46:
			return "c:chatarra:%d" % (int(rng.randf_range(20.0, 60.0) * (1.0 + pe * 0.35)))
		return _elige(rng, _bolsa(true), pe)
	if a > 0.970 and k > 0:          # en un cajón, con suerte, una o dos
		return "c:balas:%d" % (1 + rng.randi() % 2) if rng.randf() < 0.65 else "c:cartuchos:1"
	if a < 0.10:
		return "c:aceite"
	if a < 0.17:
		return "c:agua"
	if a < 0.21:
		return "c:kit"
	if a < 0.31:
		return "c:dinero:%d" % (int(rng.randf_range(8.0, 32.0) * (1.0 + pe * 0.5)))
	if a < 0.40:
		return "c:chatarra:%d" % (int(rng.randf_range(8.0, 26.0) * (1.0 + pe * 0.35)))
	return _elige(rng, _bolsa(false), pe)


## Litros que le quedan al tanque de una gasolinera la primera vez que se llega. n = cuántos juegan
## No sobra: con lo de los tanques solo se llega a medias, y el resto hay que buscarlo en bidones y en los sitios peligrosos
static func litros(semilla: int, k: int, s: int, tipo: String, n := 1) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([semilla, k, s, "t"])
	var a := rng.randf()
	var b := rng.randf()
	var l := 0.0
	match tipo:
		"surtidor":
			l = lerpf(5.0, 10.0, b) if a > 0.22 or k == 0 else 0.0
		"cisterna", "descarrilado":
			l = lerpf(6.0, 11.0, b)
		_:
			l = lerpf(9.0, 16.0, b)
	if k == 0:
		l = maxf(l, 7.0)
	return roundf(l * (1.0 if k < 6 else 0.82) * (1.0 + 0.65 * (clampi(n, 1, 4) - 1)))


static func litro(k: int) -> float:
	return 3.20 + 0.35 * k


static func por_km(k: int) -> int:
	return 60 + 14 * k


## Lo que vende la tienda de un sitio
static func tienda(semilla: int, k: int, s: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([semilla, k, s, "v"])
	var o: Array = ["c:aceite", "c:aceite", "c:agua", "c:agua", "c:garrafa:0", "c:garrafa:5", "c:rueda", "c:kit"]
	for _i in 3:
		o.append(_elige(rng, _bolsa(false), k + 1))
	for _i in 2:
		o.append(_elige(rng, _bolsa(true), k + 1))
	if rng.randf() < 0.55:          # lo que tuviera el tendero debajo del mostrador
		o.append("c:balas:2" if rng.randf() < 0.6 else "c:cartuchos:2")
	if k > 0 and rng.randf() < 0.22:
		o.append(["a:revolver:0", "a:escopeta:0", "a:rifle:0"][rng.randi() % 3])
	return o


# ------------------------------------------------------------------ coches

## El coche con el que se empieza
static func coche_inicial(n := 0) -> Dictionary:
	var c := Datos.coche_nuevo(PRIMERO)
	c["c1"] = COLORES[n % COLORES.size()][0]
	c["c2"] = COLORES[n % COLORES.size()][1]
	c["motor"] = "tres600"
	c["slots"] = ["", "", "", ""]
	c["niv"]["caja"] = 5
	c["niv"]["deposito"] = 1
	c["garrafas"] = []
	c["hi"] = true
	return {"cfg": c, "comb": 6.0, "aceite": 0.55, "agua": 0.6, "falta": [], "mal": []}


## Un coche abandonado: qué es, qué lleva y qué le falta
static func abandonado(semilla: int, n: int, k: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([semilla, n, "coche"])
	var id: String = COCHES[clampi(n + rng.randi_range(-1, 1), 0, COCHES.size() - 1)] if n > 0 else COCHES[0]
	var c := Datos.coche_nuevo(id)
	var co: Array = COLORES[rng.randi() % COLORES.size()]
	c["c1"] = co[0]
	c["c2"] = co[1]
	c["garrafas"] = []
	c["hi"] = true
	var i := clampi(int(k * 0.95 + rng.randf_range(0.0, 1.8)), 0, MOTORES.size() - 1)
	var kg := float(Datos.carroceria(id)["peso"])
	while i < MOTORES.size() - 1 and float(Datos.motor(MOTORES[i])["hp"]) < kg * 0.022:          # que al menos se mueva
		i += 1
	c["motor"] = MOTORES[i]
	var sl: Array = []
	for q in int(Datos.motor(MOTORES[i])["slots"]):
		sl.append(_elige(rng, _bolsa(false).filter(func(x): return str(x[0]).begins_with("p:")), k).substr(2) if rng.randf() < 0.22 else "")
	c["slots"] = sl
	c["niv"]["caja"] = clampi(5 + int(k * 0.42 + rng.randf()), 4, 11)
	c["niv"]["deposito"] = clampi(1 + int(k * 0.4 + rng.randf_range(0.0, 2.0)), 1, 8)
	for q: String in ["suspension", "diferencial", "embrague", "direccion", "antivuelco"]:
		c["niv"][q] = clampi(int(rng.randf_range(-0.6, 0.6 + k * 0.32)), 0, 5)
	var st := Datos.stats(c)
	var falta: Array = []
	var a := rng.randf()
	if not bool(st["sin_ruedas"]) and a < 0.62:
		falta.append("ruedas")
	if a > 0.48:
		falta.append("motor")
	if not bool(st["sin_ruedas"]):
		c["ruedas"] = "mixtas" if k < 4 else ["mixtas", "taco", "all_terrain", "rally"][rng.randi() % 4]
		c["desgaste"] = rng.randf_range(0.2, 0.6)
	c["roto"] = falta.is_empty() and rng.randf() < 0.6
	return {"cfg": c, "comb": rng.randf_range(0.0, 2.2), "aceite": rng.randf_range(0.0, 0.35), "agua": rng.randf_range(0.0, 0.3), "falta": falta, "mal": []}


## Los que se dejan cerca del principio: enteros, listos para llevárselos, pero casi secos
const REGALOS := [["berlina31", "cuatro16", "radios_clasicas", "0d0d10", "0d0d10"], ["cosechadora", "seis30", "", "3f7d34", "d8b030"], ["camion", "diesel25", "taco", "b0702a", "e8e2d0"]]

static func regalo(n: int) -> Dictionary:
	var q: Array = REGALOS[n]
	var c := Datos.coche_nuevo(q[0])
	c["c1"] = q[3]
	c["c2"] = q[4]
	c["garrafas"] = []
	c["hi"] = true
	c["motor"] = q[1]
	var sl: Array = []
	sl.resize(int(Datos.motor(q[1])["slots"]))
	sl.fill("")
	c["slots"] = sl
	c["niv"]["caja"] = 6
	c["niv"]["deposito"] = 2
	if q[2] != "":
		c["ruedas"] = q[2]
		c["desgaste"] = 0.15
	return {"cfg": c, "comb": [1.6, 0.8, 1.0][n], "aceite": 0.5, "agua": 0.5, "falta": [], "mal": []}


static func cap_mochila() -> int:
	return 6


static func cap_maletero(v: Dictionary) -> int:
	var c := Datos.carroceria(str(v["cfg"]["carroceria"]))
	return clampi(6 + int(float(c["peso"]) / 400.0), 6, 24)


## Texto de lo que le falta
static func texto_falta(v: Dictionary) -> String:
	var t: Array = []
	for q: String in v["falta"]:
		t.append({"ruedas": "ruedas", "motor": "motor"}[q])
	return "" if t.is_empty() else "Le falta: " + " y ".join(t)


## Monta la cosa en el coche. Devuelve [bien, por qué no, [lo que sobra y hay que devolver]]
static func monta(v: Dictionary, c: String) -> Array:
	var q := parte(c)
	var cfg: Dictionary = v["cfg"]
	var id := q[1]
	match q[0]:
		"r":
			if bool(Datos.stats(cfg)["sin_ruedas"]) and str(Datos.ruedas(str(cfg["ruedas"])).get("visual", "")) == "":
				return [false, "No lleva ruedas", []]
			var sobra: Array = []
			if not "ruedas" in v["falta"]:
				sobra.append("r:%s:%.2f" % [cfg["ruedas"], float(cfg["desgaste"])])
			cfg["ruedas"] = id
			cfg["desgaste"] = valor(c)
			v["falta"].erase("ruedas")
			v["dano"] = [0.0, 0.0, 0.0, 0.0]
			v["fuera"] = [false, false, false, false]
			return [true, "", sobra]
		"m":
			var sobra: Array = []
			if not "motor" in v["falta"]:
				sobra.append("m:" + str(cfg["motor"]))
			var n := int(Datos.motor(id)["slots"])
			var vi: Array = cfg["slots"]
			var nu: Array = []
			for i in n:
				nu.append(vi[i] if i < vi.size() else "")
			for i in range(n, vi.size()):
				if vi[i] != "":
					sobra.append("p:" + str(vi[i]))
			cfg["motor"] = id
			cfg["slots"] = nu
			cfg["roto"] = false
			if cfg.has("mk"):
				(cfg["mk"] as Dictionary).erase("motor")
			v["falta"].erase("motor")
			return [true, "", sobra]
		"p":
			if "motor" in v["falta"]:
				return [false, "Primero ponle un motor", []]
			var i := (cfg["slots"] as Array).find("")
			if i < 0:
				return [false, "El motor no tiene más huecos", []]
			cfg["slots"][i] = id
			return [true, "", []]
		"n":
			var niv := int(cfg["niv"].get(id, 0))
			if niv >= int(def(c)["max"]):
				return [false, "Ya lo lleva" if int(def(c)["max"]) == 1 else "Ya está al máximo", []]
			var sobra: Array = []
			for x: String in Datos.excluidos(id, cfg):
				if int(cfg["niv"].get(x, 0)) > 0:
					sobra.append("n:" + x)
					cfg["niv"][x] = 0
			cfg["niv"][id] = niv + 1
			return [true, "", sobra]
	return [false, "Eso no se monta", []]


## Quita una pieza ya montada. Devuelve la cosa o ""
static func quita(v: Dictionary, que: String) -> String:
	var q := parte(que)
	var cfg: Dictionary = v["cfg"]
	match q[0]:
		"p":
			var i := (cfg["slots"] as Array).find(q[1])
			if i >= 0:
				cfg["slots"][i] = ""
				return "p:" + q[1]
		"n":
			if int(cfg["niv"].get(q[1], 0)) > 0:
				cfg["niv"][q[1]] = int(cfg["niv"][q[1]]) - 1
				return "n:" + q[1]
		"r":
			if not "ruedas" in v["falta"] and not bool(Datos.stats(cfg)["sin_ruedas"]):
				v["falta"].append("ruedas")
				return "r:%s:%.2f" % [cfg["ruedas"], float(cfg["desgaste"])]
		"m":
			if not "motor" in v["falta"]:
				v["falta"].append("motor")
				return "m:" + str(cfg["motor"])
	return ""


static func mk(cfg: Dictionary, id: String) -> int:
	return int((cfg.get("mk", {}) as Dictionary).get(id, 0))


## Lo que cuesta mejorar algo que ya llevas puesto (0 = no se puede más)
static func mejora(cfg: Dictionary, que: String) -> int:
	var q := parte(que)
	match q[0]:
		"n":
			var n := int(cfg["niv"].get(q[1], 0))
			var d := Datos.nivel_def(q[1])
			return 0 if n <= 0 or n >= int(d["max"]) else Datos.coste_nivel(q[1], n)
		"p":
			var m := mk(cfg, q[1])
			return 0 if m >= MK_MAX else int(round((30.0 + float(Datos.pieza(q[1])["precio"]) * (0.45 + 0.3 * m)) / 5.0) * 5.0)
		"m":
			var m := mk(cfg, "motor")
			return 0 if m >= MK_MAX else int(round((60.0 + float(Datos.motor(str(cfg["motor"]))["precio"]) * (0.30 + 0.2 * m)) / 5.0) * 5.0)
	return 0


static func sube(cfg: Dictionary, que: String) -> void:
	var q := parte(que)
	if q[0] == "n":
		cfg["niv"][q[1]] = int(cfg["niv"][q[1]]) + 1
		return
	if not cfg.has("mk"):
		cfg["mk"] = {}
	var id := "motor" if q[0] == "m" else str(q[1])
	cfg["mk"][id] = mk(cfg, id) + 1


static func romanos(n: int) -> String:
	return ["", " II", " III", " IV"][clampi(n, 0, 3)]
