extends Node
## Progreso, mejoras, combustible y los 96 rivales fijos. Se guarda en user://partida.json

const MEJORAS := [
	{"id": "motor", "nombre": "Motor", "max": 5, "base": 45,
		"desc": "Más potencia y algo más de punta. Echa menos humo negro, pero gasta más."},
	{"id": "caja", "nombre": "Caja de cambios", "max": 5, "base": 40,
		"desc": "Una marcha más. Sube la velocidad máxima."},
	{"id": "deposito", "nombre": "Depósito", "max": 4, "base": 35,
		"desc": "Más litros dentro del coche. Ojo: la gasolina pesa."},
	{"id": "turbo", "nombre": "Turbo y admisión", "max": 4, "base": 60,
		"desc": "Le entra más oxígeno al motor: acelera muchísimo mejor (y bebe más)."},
	{"id": "suspension", "nombre": "Suspensión", "max": 4, "base": 50,
		"desc": "Aguanta los saltos, pierde menos en las dunas y la dirección deja de bailar."},
	{"id": "ruedas", "nombre": "Ruedas", "max": 4, "base": 45,
		"desc": "Más ligeras y con más taco: agarran más y se hunden menos en la arena blanda."},
	{"id": "antivuelco", "nombre": "Antivuelco", "max": 3, "base": 55,
		"desc": "Jaula y barras: cuesta mucho más volcar y el viento te levanta menos."},
	{"id": "lastre", "nombre": "Lastre", "max": 3, "base": 30,
		"desc": "Sacos de arena: el viento te mueve menos, pero aceleras un poco peor."},
	{"id": "escape", "nombre": "Escape rabioso", "max": 3, "base": 25,
		"desc": "Más humo. Muchísimo más humo. Y un pelín más de empuje."},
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

var ranuras: Array = []      # 4 huecos guardados: {"dinero", "mejoras", "garrafas": [litros...]}
var rivales: Array = []      # 96 pilotos fijos de la IA
var jugadores: Array = []    # activos: {"ranura": int, "dispositivo": String}
var carrera_num := 0
var mercado: Array = []      # compras de los rivales tras la última carrera (texto)


func _ready() -> void:
	cargar()


func mejoras_vacias() -> Dictionary:
	var d := {}
	for m in MEJORAS:
		d[m["id"]] = 0
	return d


func nueva_partida() -> void:
	carrera_num = 0
	mercado.clear()
	ranuras.clear()
	for i in 4:
		ranuras.append({"dinero": DINERO_INICIAL, "mejoras": mejoras_vacias(), "garrafas": [5.0]})
	_crear_rivales()
	guardar()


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
		# cada piloto tiene sus manías: así con el tiempo se diferencian
		var gustos := {}
		for m in MEJORAS:
			gustos[m["id"]] = rng.randf_range(0.2, 1.0)
		gustos["caja"] += 0.8
		gustos["motor"] += 0.6
		var favorito: String = MEJORAS[rng.randi() % MEJORAS.size()]["id"]
		gustos[favorito] += 2.0
		rivales.append({
			"nombre": nombre,
			"color": Color.from_hsv(rng.randf(), rng.randf_range(0.35, 0.85), rng.randf_range(0.45, 0.95)).to_html(false),
			"dinero": DINERO_INICIAL,
			"mejoras": mejoras_vacias(),
			"garrafas": [5.0],
			"gustos": gustos,
			"ahorro": rng.randf_range(0.0, 0.5),
			"nervio": rng.randf_range(0.02, 0.2),
		})


func cargar() -> void:
	if FileAccess.file_exists(RUTA):
		var f := FileAccess.open(RUTA, FileAccess.READ)
		var d = JSON.parse_string(f.get_as_text())
		if d is Dictionary and d.get("version", 0) == 2 and d["ranuras"] is Array and d["ranuras"].size() == 4 \
				and d.get("rivales") is Array and d["rivales"].size() == N_RIVALES:
			carrera_num = int(d.get("carrera_num", 0))
			ranuras.clear()
			for r in d["ranuras"]:
				ranuras.append({"dinero": int(r.get("dinero", DINERO_INICIAL)), "mejoras": _normalizar(r.get("mejoras", {})),
					"garrafas": _floats(r.get("garrafas", []))})
			rivales.clear()
			for r in d["rivales"]:
				var g := {}
				var gd = r.get("gustos", {})
				for m in MEJORAS:
					g[m["id"]] = float(gd.get(m["id"], 0.5))
				rivales.append({"nombre": str(r["nombre"]), "color": str(r["color"]), "dinero": int(r["dinero"]),
					"mejoras": _normalizar(r.get("mejoras", {})), "garrafas": _floats(r.get("garrafas", [])),
					"gustos": g, "ahorro": float(r.get("ahorro", 0.2)), "nervio": float(r.get("nervio", 0.1))})
			mercado = d.get("mercado", [])
			return
	nueva_partida()


func _normalizar(mej) -> Dictionary:
	var base := mejoras_vacias()
	for k in base.keys():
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
		f.store_string(JSON.stringify({"version": 2, "carrera_num": carrera_num, "ranuras": ranuras,
			"rivales": rivales, "mercado": mercado}))


func def_mejora(id: String) -> Dictionary:
	for m in MEJORAS:
		if m["id"] == id:
			return m
	return {}


func coste(id: String, nivel_actual: int) -> int:
	var m := def_mejora(id)
	return int(round(float(m["base"]) * pow(nivel_actual + 1, 1.6) / 5.0) * 5.0)


func premio(puesto: int) -> int:
	var t := 1.0 - float(puesto - 1) / 99.0
	return int(round((450.0 * pow(t, 1.8) + 15.0) / 5.0) * 5.0)


## Convierte niveles de mejora en números de física
func stats(mej: Dictionary) -> Dictionary:
	var mo := float(mej.get("motor", 0))
	var ca := int(mej.get("caja", 0))
	var de := int(mej.get("deposito", 0))
	var tu := float(mej.get("turbo", 0))
	var su := float(mej.get("suspension", 0))
	var ru := float(mej.get("ruedas", 0))
	var av := float(mej.get("antivuelco", 0))
	var la := float(mej.get("lastre", 0))
	var es := float(mej.get("escape", 0))
	var top_kmh: float = VEL_CAJA[ca] * (1.0 + 0.12 * mo) * (1.0 + 0.02 * es)
	return {
		"top": top_kmh / 3.6,
		"top_kmh": top_kmh,
		"marchas": ca + 1,
		"acel": 1.7 * (1.0 + 0.32 * mo) * (1.0 + 0.5 * tu) * (1.0 + 0.03 * es) / (1.0 + 0.10 * la),
		"agarre": 1.3 + 1.0 * ru + 0.35 * su,
		"arena": maxf(0.25, 1.0 - 0.18 * ru),
		"susp": su,
		"giro_resp": 2.2 + 0.9 * su,
		"baile": 0.45 * (1.0 - su / 4.0),
		"umbral_vuelco": 4.6 + 2.4 * av + 0.6 * su,
		"masa": 1.0 + 0.4 * la + 0.12 * av,
		"humo": maxf(0.15, 1.2 - 0.18 * mo - 0.1 * tu) + 0.7 * es,
		"deposito": CAPACIDAD[de],
		"consumo": 0.11 + 0.035 * mo + 0.05 * tu + 0.01 * es,   # litros por segundo a fondo
		"motor": mo, "turbo": tu, "ruedas": ru, "antivuelco": av, "lastre": la, "escape": es,
	}


## Reparte "puntos" de mejora al azar (solo para pruebas)  TODO-TESTEO
func mejoras_ia(puntos: int, rng: RandomNumberGenerator) -> Dictionary:
	var d := mejoras_vacias()
	var ids: Array = d.keys()
	for _i in puntos:
		var k: String = ids[rng.randi() % ids.size()]
		if d[k] < int(def_mejora(k)["max"]):
			d[k] += 1
	return d


# ------------------------------------------------------------------ rivales

## Tras cada carrera: cobran según su puesto y van al garaje. Devuelve el texto de lo que compran.
func liquidar_rivales(puestos: Dictionary) -> void:
	mercado.clear()
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var lista: Array = []
	for i in rivales.size():
		var r: Dictionary = rivales[i]
		r["dinero"] = int(r["dinero"]) + premio(int(puestos.get(i, 100)))
		var compras := _comprar_rival(r, rng)
		for c in compras:
			lista.append({"puesto": int(puestos.get(i, 100)), "n": lista.size(), "txt": "%dº %s compra %s" % [int(puestos.get(i, 100)), r["nombre"], c]})
	lista.sort_custom(func(a, b): return a["puesto"] < b["puesto"] or (a["puesto"] == b["puesto"] and a["n"] < b["n"]))
	for e in lista:
		mercado.append(e["txt"])


func _comprar_rival(r: Dictionary, rng: RandomNumberGenerator) -> Array:
	var hechas: Array = []
	var mej: Dictionary = r["mejoras"]
	var garr: Array = r["garrafas"]
	for _vuelta in 6:
		# ¿le hace falta gasolina extra? (si gasta más de lo que cabe en el depósito)
		var st := stats(mej)
		var necesita: float = st["consumo"] * 55.0 - float(st["deposito"])
		var tiene := 0.0
		for l in garr:
			tiene += float(l)
		if necesita > tiene and garr.size() < MAX_GARRAFAS:
			var g: Dictionary = GARRAFAS[0] if necesita - tiene <= 5.0 else (GARRAFAS[1] if necesita - tiene <= 10.0 else GARRAFAS[2])
			if int(r["dinero"]) >= int(g["precio"]):
				r["dinero"] = int(r["dinero"]) - int(g["precio"])
				garr.append(float(g["litros"]))
				hechas.append("una garrafa de %d L" % int(g["litros"]))
				continue
		# elige mejora según sus manías
		var total := 0.0
		for k in mej.keys():
			if mej[k] < int(def_mejora(k)["max"]):
				total += float(r["gustos"][k])
		if total <= 0.0:
			break
		var x := rng.randf() * total
		var elegido := ""
		for k in mej.keys():
			if mej[k] >= int(def_mejora(k)["max"]):
				continue
			x -= float(r["gustos"][k])
			if x <= 0.0:
				elegido = k
				break
		if elegido == "":
			break
		var c := coste(elegido, mej[elegido])
		# los ahorradores guardan un colchón
		if int(r["dinero"]) - c < int(float(c) * float(r["ahorro"])):
			break
		r["dinero"] = int(r["dinero"]) - c
		mej[elegido] += 1
		hechas.append("%s %s" % [def_mejora(elegido)["nombre"], _romano(mej[elegido])])
	return hechas


func _romano(n: int) -> String:
	return ["0", "I", "II", "III", "IV", "V"][clampi(n, 0, 5)]
