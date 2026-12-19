extends Node
## Progreso, motores, mejoras, combustible y los 96 rivales fijos. Se guarda en user://partida.json

## Motores que se compran y se montan (uno a la vez). Multiplicadores sobre el coche base.
const MOTORES := [
	{"id": "bici", "nombre": "Bicilíndrico gripado", "precio": 0, "potencia": 1.0, "punta": 1.0,
		"consumo": 1.0, "peso": 0.0, "humo": 1.3, "arena": 1.0, "tono": 1.0,
		"desc": "Lo que traía el coche. Tose, humea y empuja poco."},
	{"id": "tractor", "nombre": "Diésel de tractor", "precio": 90, "potencia": 1.45, "punta": 0.9,
		"consumo": 0.8, "peso": 0.12, "humo": 1.8, "arena": 0.8, "tono": 0.7,
		"desc": "Mucho par abajo: sube dunas y sale de la arena blanda. Lento de punta y pesado."},
	{"id": "berlina", "nombre": "Gasolina 1.6 de berlina", "precio": 180, "potencia": 1.4, "punta": 1.15,
		"consumo": 1.2, "peso": 0.02, "humo": 0.9, "arena": 1.0, "tono": 1.25,
		"desc": "Equilibrado: corre más y acelera mejor, a cambio de beber algo más."},
	{"id": "rotativo", "nombre": "Rotativo japonés", "precio": 450, "potencia": 1.65, "punta": 1.35,
		"consumo": 1.7, "peso": -0.03, "humo": 0.5, "arena": 1.1, "tono": 1.8,
		"desc": "Gira a lo loco y corre muchísimo. Se bebe la gasolina y sufre en la arena."},
	{"id": "v8", "nombre": "V8 americano", "precio": 900, "potencia": 2.2, "punta": 1.4,
		"consumo": 2.2, "peso": 0.15, "humo": 1.2, "arena": 0.95, "tono": 0.85,
		"desc": "Una barbaridad de empuje. Pesa y gasta como un camión: lleva garrafas."},
	{"id": "dakar", "nombre": "Turbodiésel de Dakar", "precio": 1500, "potencia": 2.1, "punta": 1.32,
		"consumo": 1.1, "peso": 0.1, "humo": 1.0, "arena": 0.7, "tono": 0.95,
		"desc": "El de los de verdad: fuerte, sobrio y hecho para la arena."},
]

## Mejoras por niveles, agrupadas por categoría (pestaña del garaje)
const CATEGORIAS := ["MOTORES", "MOTOR", "TRANSMISIÓN", "CHASIS", "RUEDAS", "GASOLINA"]
const MEJORAS := [
	{"id": "motor", "cat": "MOTOR", "nombre": "Preparación", "max": 5, "base": 45,
		"desc": "Afinar el motor que lleves montado: más potencia y algo más de punta."},
	{"id": "turbo", "cat": "MOTOR", "nombre": "Turbo y admisión", "max": 4, "base": 60,
		"desc": "Le entra más oxígeno al motor: acelera muchísimo mejor (y bebe más)."},
	{"id": "escape", "cat": "MOTOR", "nombre": "Escape rabioso", "max": 3, "base": 25,
		"desc": "Más humo. Muchísimo más humo. Y un pelín más de empuje."},
	{"id": "caja", "cat": "TRANSMISIÓN", "nombre": "Caja de cambios", "max": 5, "base": 40,
		"desc": "Una marcha más. Sube la velocidad máxima."},
	{"id": "diferencial", "cat": "TRANSMISIÓN", "nombre": "Bloqueo de diferencial", "max": 3, "base": 40,
		"desc": "Te atascas menos y sales antes de la arena blanda."},
	{"id": "suspension", "cat": "CHASIS", "nombre": "Suspensión", "max": 4, "base": 50,
		"desc": "Aguanta los saltos y pierde menos en las dunas."},
	{"id": "direccion", "cat": "CHASIS", "nombre": "Dirección", "max": 3, "base": 35,
		"desc": "Gira más rápido y deja de bailar sola."},
	{"id": "antivuelco", "cat": "CHASIS", "nombre": "Antivuelco", "max": 3, "base": 55,
		"desc": "Jaula y barras: cuesta mucho más volcar y el viento te levanta menos."},
	{"id": "bajos", "cat": "CHASIS", "nombre": "Protección de bajos", "max": 3, "base": 35,
		"desc": "Los castañazos al aterrizar te frenan mucho menos."},
	{"id": "lastre", "cat": "CHASIS", "nombre": "Lastre", "max": 3, "base": 30,
		"desc": "Sacos de arena: el viento te mueve menos, pero aceleras un poco peor."},
	{"id": "ruedas", "cat": "RUEDAS", "nombre": "Ruedas", "max": 4, "base": 45,
		"desc": "Más ligeras y con más taco: agarran más y se hunden menos en la arena blanda."},
	{"id": "aleron", "cat": "RUEDAS", "nombre": "Alerón de desierto", "max": 2, "base": 70,
		"desc": "Más agarre y estabilidad a alta velocidad. Resta un poquito de punta."},
	{"id": "deposito", "cat": "GASOLINA", "nombre": "Depósito", "max": 4, "base": 35,
		"desc": "Más litros dentro del coche. Ojo: la gasolina pesa."},
	{"id": "inyeccion", "cat": "GASOLINA", "nombre": "Inyección eficiente", "max": 3, "base": 50,
		"desc": "El motor gasta un 12 % menos por nivel."},
]
## Velocidad máxima (km/h) según el nivel de la caja de cambios
const VEL_CAJA := [15.0, 18.0, 26.0, 38.0, 55.0, 80.0]
## Litros del depósito según su nivel
const CAPACIDAD := [6.0, 9.0, 13.0, 18.0, 25.0]
## Garrafas que se compran en el garaje (se gastan; lo que sobra se queda para la siguiente)
const GARRAFAS := [{"litros": 5.0, "precio": 15}, {"litros": 10.0, "precio": 25}, {"litros": 20.0, "precio": 45}]
const MAX_GARRAFAS := 4
const COLORES := [Color(0.82, 0.24, 0.14), Color(0.18, 0.42, 0.82), Color(0.93, 0.72, 0.12), Color(0.28, 0.66, 0.28)]
const RUTA := "user://partida.json"
const DINERO_INICIAL := 60
const N_RIVALES := 96
const NOMBRES := ["Paco", "Manolo", "Jose Mari", "Vasile", "Ionut", "Toñi", "Rafa", "Chema", "Loli",
	"Fermín", "Puri", "Andrei", "Mari Carmen", "Tomás", "Nacho", "Encarna", "Florin", "Rocío", "Javi", "Lola",
	"Benito", "Remedios", "Cosmin", "Paqui", "Eusebio", "Mihai", "Conchi", "Julián"]
const APODOS := ["el Gripado", "Turbo", "la Biela", "Chatarra", "el Humos", "Pistón", "Gasofa", "Bujía",
	"Calima", "el Duna", "Cárter", "la Junta", "Embrague", "el Gato", "Llanta", "Correa", "Carburador",
	"el Gasoil", "Silenblock", "la Culata"]

var ranuras: Array = []      # 4 huecos: {"dinero", "mejoras", "garrafas": [litros], "motores": [ids comprados]}
var rivales: Array = []      # 96 pilotos fijos de la IA
var jugadores: Array = []    # activos: {"ranura": int, "dispositivo": String}
var carrera_num := 0
var mercado: Array = []      # compras de los rivales tras la última carrera (texto)


func _ready() -> void:
	cargar()


## mejoras = niveles de cada mejora + "motor_tipo" (id del motor montado)
func mejoras_vacias() -> Dictionary:
	var d := {"motor_tipo": "bici"}
	for m in MEJORAS:
		d[m["id"]] = 0
	return d


func nueva_partida() -> void:
	carrera_num = 0
	mercado.clear()
	ranuras.clear()
	for i in 4:
		ranuras.append(_ranura_nueva())
	_crear_rivales()
	guardar()


func _ranura_nueva() -> Dictionary:
	return {"dinero": DINERO_INICIAL, "mejoras": mejoras_vacias(), "garrafas": [5.0], "motores": ["bici"]}


func _crear_rivales() -> void:
	rivales.clear()
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var usados := {}
	for i in N_RIVALES:
		var nombre := ""
		for _k in 30:
			nombre = "%s «%s»" % [NOMBRES[rng.randi() % NOMBRES.size()], APODOS[rng.randi() % APODOS.size()]]
			if not usados.has(nombre):
				break
		usados[nombre] = true
		rivales.append({
			"nombre": nombre,
			"color": Color.from_hsv(rng.randf(), rng.randf_range(0.35, 0.85), rng.randf_range(0.45, 0.95)).to_html(false),
			"dinero": DINERO_INICIAL,
			"mejoras": mejoras_vacias(),
			"garrafas": [5.0],
			"gustos": _gustos_nuevos(rng),
			"ahorro": rng.randf_range(0.0, 0.5),
			"nervio": rng.randf_range(0.02, 0.2),
		})


## Cada piloto tiene sus manías: así con el tiempo se diferencian
func _gustos_nuevos(rng: RandomNumberGenerator) -> Dictionary:
	var g := {}
	for m in MEJORAS:
		g[m["id"]] = rng.randf_range(0.2, 1.0)
	g["caja"] += 0.8
	g["motor"] += 0.4
	g["motores"] = rng.randf_range(0.3, 1.6)     # ganas de cambiar de motor
	g[MEJORAS[rng.randi() % MEJORAS.size()]["id"]] += 2.0
	return g


func cargar() -> void:
	if FileAccess.file_exists(RUTA):
		var f := FileAccess.open(RUTA, FileAccess.READ)
		var d = JSON.parse_string(f.get_as_text())
		if d is Dictionary and int(d.get("version", 0)) >= 2 and d["ranuras"] is Array and d["ranuras"].size() == 4 \
				and d.get("rivales") is Array and d["rivales"].size() == N_RIVALES:
			var rng := RandomNumberGenerator.new()
			rng.randomize()
			carrera_num = int(d.get("carrera_num", 0))
			ranuras.clear()
			for r in d["ranuras"]:
				var motores: Array = r.get("motores", ["bici"])
				ranuras.append({"dinero": int(r.get("dinero", DINERO_INICIAL)), "mejoras": normalizar(r.get("mejoras", {})),
					"garrafas": _floats(r.get("garrafas", [])), "motores": motores.map(func(x): return str(x))})
			rivales.clear()
			for r in d["rivales"]:
				var g := _gustos_nuevos(rng)
				var gd = r.get("gustos", {})
				for k in g.keys():
					if gd.has(k):
						g[k] = float(gd[k])
				rivales.append({"nombre": str(r["nombre"]), "color": str(r["color"]), "dinero": int(r["dinero"]),
					"mejoras": normalizar(r.get("mejoras", {})), "garrafas": _floats(r.get("garrafas", [])),
					"gustos": g, "ahorro": float(r.get("ahorro", 0.2)), "nervio": float(r.get("nervio", 0.1))})
			mercado = d.get("mercado", [])
			return
	nueva_partida()


func normalizar(mej) -> Dictionary:
	var base := mejoras_vacias()
	for k in base.keys():
		if k == "motor_tipo":
			var t := str(mej.get(k, "bici"))
			base[k] = t if motor(t)["id"] == t else "bici"
		else:
			base[k] = int(mej.get(k, 0))
	return base


func _floats(a) -> Array:
	var r: Array = []
	for x in a:
		r.append(float(x))
	return r


func guardar() -> void:
	var f := FileAccess.open(RUTA, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"version": 3, "carrera_num": carrera_num, "ranuras": ranuras,
			"rivales": rivales, "mercado": mercado}))


func motor(id: String) -> Dictionary:
	for m in MOTORES:
		if m["id"] == id:
			return m
	return MOTORES[0]


func indice_motor(id: String) -> int:
	for i in MOTORES.size():
		if MOTORES[i]["id"] == id:
			return i
	return 0


func def_mejora(id: String) -> Dictionary:
	for m in MEJORAS:
		if m["id"] == id:
			return m
	return {}


func mejoras_de(cat: String) -> Array:
	return MEJORAS.filter(func(m): return m["cat"] == cat)


func coste(id: String, nivel_actual: int) -> int:
	var m := def_mejora(id)
	return int(round(float(m["base"]) * pow(nivel_actual + 1, 1.6) / 5.0) * 5.0)


func premio(puesto: int) -> int:
	var t := 1.0 - float(puesto - 1) / 99.0
	return int(round((450.0 * pow(t, 1.8) + 15.0) / 5.0) * 5.0)


## Convierte motor y niveles de mejora en números de física
func stats(mej: Dictionary) -> Dictionary:
	var mt := motor(str(mej.get("motor_tipo", "bici")))
	var mo := float(mej.get("motor", 0))
	var ca := int(mej.get("caja", 0))
	var de := int(mej.get("deposito", 0))
	var tu := float(mej.get("turbo", 0))
	var su := float(mej.get("suspension", 0))
	var ru := float(mej.get("ruedas", 0))
	var av := float(mej.get("antivuelco", 0))
	var la := float(mej.get("lastre", 0))
	var es := float(mej.get("escape", 0))
	var dif := float(mej.get("diferencial", 0))
	var di := float(mej.get("direccion", 0))
	var ba := float(mej.get("bajos", 0))
	var al := float(mej.get("aleron", 0))
	var iny := float(mej.get("inyeccion", 0))
	var top_kmh: float = VEL_CAJA[ca] * (1.0 + 0.1 * mo) * float(mt["punta"]) * (1.0 + 0.02 * es) * (1.0 - 0.03 * al)
	return {
		"top": top_kmh / 3.6,
		"top_kmh": top_kmh,
		"marchas": ca + 1,
		"acel": 1.7 * float(mt["potencia"]) * (1.0 + 0.25 * mo) * (1.0 + 0.5 * tu) * (1.0 + 0.03 * es)
			/ (1.0 + 0.10 * la) / (1.0 + float(mt["peso"])),
		"agarre": 1.3 + 1.0 * ru + 0.35 * su + 0.6 * al,
		"arena": maxf(0.2, (1.0 - 0.18 * ru) * float(mt["arena"])),
		"susp": su,
		"giro_resp": 2.2 + 0.5 * su + 0.9 * di,
		"baile": 0.45 * maxf(0.0, 1.0 - su / 6.0 - di / 3.0),
		"umbral_vuelco": 4.6 + 2.4 * av + 0.6 * su + 0.8 * al,
		"masa": 1.0 + 0.4 * la + 0.12 * av + float(mt["peso"]),
		"humo": (maxf(0.15, 1.2 - 0.15 * mo - 0.1 * tu) + 0.7 * es) * float(mt["humo"]),
		"deposito": CAPACIDAD[de],
		"consumo": (0.11 + 0.03 * mo + 0.05 * tu + 0.01 * es) * float(mt["consumo"]) * (1.0 - 0.12 * iny),
		"dif": dif, "bajos": ba, "tono": float(mt["tono"]),
		"motor": mo, "turbo": tu, "ruedas": ru, "antivuelco": av, "lastre": la, "escape": es,
	}


## Valores de 0 a 1 para las barras del garaje
func barras(mej: Dictionary) -> Array:
	var s := stats(mej)
	var autonomia: float = float(s["deposito"]) / maxf(0.01, float(s["consumo"]))
	return [
		["Velocidad", clampf(float(s["top_kmh"]) / 170.0, 0.0, 1.0)],
		["Aceleración", clampf(float(s["acel"]) / 14.0, 0.0, 1.0)],
		["Agarre", clampf(float(s["agarre"]) / 8.5, 0.0, 1.0)],
		["Estabilidad", clampf(float(s["umbral_vuelco"]) / 17.0, 0.0, 1.0)],
		["Arena", clampf((1.2 - float(s["arena"])) / 1.0 + float(s["dif"]) * 0.08, 0.0, 1.0)],
		["Autonomía", clampf(autonomia / 120.0, 0.0, 1.0)],
	]


## Reparte "puntos" de mejora al azar (solo para pruebas)  TODO-TESTEO
func mejoras_ia(puntos: int, rng: RandomNumberGenerator) -> Dictionary:
	var d := mejoras_vacias()
	for _i in puntos:
		var m: Dictionary = MEJORAS[rng.randi() % MEJORAS.size()]
		if d[m["id"]] < int(m["max"]):
			d[m["id"]] += 1
	return d


# ------------------------------------------------------------------ rivales

## Tras cada carrera: cobran según su puesto y van al garaje.
func liquidar_rivales(puestos: Dictionary) -> void:
	mercado.clear()
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var lista: Array = []
	for i in rivales.size():
		var r: Dictionary = rivales[i]
		var p := int(puestos.get(i, 100))
		r["dinero"] = int(r["dinero"]) + premio(p)
		for c in _comprar_rival(r, rng):
			lista.append({"puesto": p, "n": lista.size(), "txt": "%dº %s compra %s" % [p, r["nombre"], c]})
	lista.sort_custom(func(a, b): return a["puesto"] < b["puesto"] or (a["puesto"] == b["puesto"] and a["n"] < b["n"]))
	for e in lista:
		mercado.append(e["txt"])


func _comprar_rival(r: Dictionary, rng: RandomNumberGenerator) -> Array:
	var hechas: Array = []
	var mej: Dictionary = r["mejoras"]
	var garr: Array = r["garrafas"]
	var gustos: Dictionary = r["gustos"]
	for _vuelta in 6:
		var st := stats(mej)
		# gasolina extra si gasta más de lo que cabe
		var necesita: float = float(st["consumo"]) * 55.0 - float(st["deposito"])
		var tiene := 0.0
		for l in garr:
			tiene += float(l)
		if necesita > tiene and garr.size() < MAX_GARRAFAS:
			var falta := necesita - tiene
			var g: Dictionary = GARRAFAS[0] if falta <= 5.0 else (GARRAFAS[1] if falta <= 10.0 else GARRAFAS[2])
			if int(r["dinero"]) >= int(g["precio"]):
				r["dinero"] = int(r["dinero"]) - int(g["precio"])
				garr.append(float(g["litros"]))
				hechas.append("una garrafa de %d L" % int(g["litros"]))
				continue
		# ¿motor nuevo? (el siguiente de la lista)
		var im := indice_motor(str(mej["motor_tipo"]))
		if im + 1 < MOTORES.size() and rng.randf() < 0.35 * float(gustos.get("motores", 1.0)):
			var nuevo: Dictionary = MOTORES[im + 1]
			if float(r["dinero"]) >= float(nuevo["precio"]) * (1.0 + float(r["ahorro"])):
				r["dinero"] = int(r["dinero"]) - int(nuevo["precio"])
				mej["motor_tipo"] = nuevo["id"]
				hechas.append("un motor %s" % nuevo["nombre"])
				continue
		# mejora según sus manías
		var total := 0.0
		for m in MEJORAS:
			if mej[m["id"]] < int(m["max"]):
				total += float(gustos.get(m["id"], 0.5))
		if total <= 0.0:
			break
		var x := rng.randf() * total
		var elegido := ""
		for m in MEJORAS:
			if mej[m["id"]] >= int(m["max"]):
				continue
			x -= float(gustos.get(m["id"], 0.5))
			if x <= 0.0:
				elegido = m["id"]
				break
		if elegido == "":
			break
		var c := coste(elegido, mej[elegido])
		if int(r["dinero"]) - c < int(float(c) * float(r["ahorro"])):
			break
		r["dinero"] = int(r["dinero"]) - c
		mej[elegido] += 1
		hechas.append("%s %s" % [def_mejora(elegido)["nombre"], ["0", "I", "II", "III", "IV", "V"][clampi(mej[elegido], 0, 5)]])
	return hechas
