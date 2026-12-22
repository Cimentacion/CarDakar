extends RefCounted
## Piezas que se arrancan con los golpes. Solo dura la carrera: se trabaja con una copia de la configuración del
## coche, así que en el taller está todo otra vez. Aquí está qué se puede romper, cuánto aguanta y cómo queda el
## coche sin ello; quién lo decide es CocheSim.danar() y quién lo pinta es Carrera.

const M := preload("res://scripts/Malla.gd")
const Fichas := preload("res://scripts/Fichas.gd")
const Piezas := preload("res://scripts/Piezas.gd")
const K := preload("res://scripts/Carroceria.gd")

# orden fijo: cada una es un bit en el online (16 en adelante); las tres últimas son los tres primeros trastos que lleve
const CHAPA := ["paragolpes", "capo", "puertas", "cristales", "aleron"]
const AGUANTE := {"paragolpes": 1.0, "capo": 1.4, "puertas": 1.3, "cristales": 0.9, "aleron": 1.2}
const TEXTO := {"paragolpes": "¡ADIÓS PARAGOLPES!", "capo": "¡SE VA EL CAPÓ!", "puertas": "¡TE QUEDAS SIN PUERTAS!",
	"cristales": "¡CRISTALES ROTOS!", "aleron": "¡ADIÓS ALERÓN!"}
const DELANTE := ["pala", "pala_excavadora", "remolcador", "rodillo", "defensa", "cabrestante", "gancho", "ventilador", "cuernos", "faros_rally", "pinchos"]
# estas van soldadas (o el coche no anda sin ellas)
const FIJAS := ["monster", "blindado", "pack_carbon", "pack_vapor", "pack_electrico", "remolque_gasolina", "remolque_10000", "canon_propulsor", "nitro_lejia", "placa_dinamo"]


static func trastos(cfg: Dictionary) -> Array:
	var r: Array = []
	var niv: Dictionary = cfg.get("niv", {})
	for id in Piezas.VISIBLES:
		if int(niv.get(id, 0)) > 0 and not FIJAS.has(id):
			r.append(id)
			if r.size() == 3:
				break
	return r


## Trozos de chapa que este coche puede perder (los que se notan en su modelo)
static func chapa(cfg: Dictionary) -> Array:
	var tipo := str(cfg.get("carroceria", "utilitario"))
	var r: Array = []
	if Fichas.CON_FICHA.has(tipo):
		r = ["paragolpes", "cristales"]
		var F := Fichas.ficha(tipo)
		if F.has("cab"):
			r.append("capo")
		for q in F["secc"]:
			if q[1] == M.PUERTA:
				r.append("puertas")
				break
	elif tipo == "berlina31":
		r = ["paragolpes", "cristales", "capo"]
	elif tipo in ["camion", "cisterna", "camion_minero"]:
		r = ["paragolpes", "cristales"] if tipo != "camion_minero" else []
	var q2: Array = cfg.get("quitado", [])
	r = r.filter(func(x): return not q2.has(x))
	if int((cfg.get("niv", {}) as Dictionary).get("aleron", 0)) > 0:
		r.append("aleron")
	return r


## Por dónde le tienen que dar: "del", "tra", "lat", "alto"
static func zonas(id: String) -> Array:
	match id:
		"paragolpes": return ["del", "tra"]
		"capo": return ["del", "alto"]
		"puertas": return ["lat"]
		"cristales": return ["lat", "alto", "del"]
		"aleron": return ["tra", "alto"]
	return ["del"] if DELANTE.has(id) else ["alto", "lat", "tra"]


static func aguante(id: String) -> float:
	return float(AGUANTE.get(id, 3.0 if DELANTE.has(id) else 1.9))


static func quitar(cfg: Dictionary, id: String) -> void:
	if CHAPA.has(id) and id != "aleron":
		if not (cfg["quitado"] as Array).has(id):
			cfg["quitado"].append(id)
	else:
		cfg["niv"][id] = 0


static func texto(id: String) -> String:
	if TEXTO.has(id):
		return TEXTO[id]
	return "¡PIERDES: %s!" % str(Datos.nivel_def(id).get("nombre", id)).to_upper()


## Se llama en otro hilo: la malla del coche sin la pieza y la de la pieza suelta. t: {cfg, antes, id}
static func montar(t: Dictionary) -> void:
	var s := M.new()
	var info: Dictionary = ModeloCoche._cuerpo(s, t["cfg"], true)
	t["matrices"] = s.matrices()
	t["info"] = info
	var sueltas: Array = []
	for m: RefCounted in _sueltas(t["antes"], str(t["id"]), info):
		if not m.vacia():
			var c: Vector3 = m.centrar()
			sueltas.append([m.matrices(), c])
	t["sueltas"] = sueltas
	t["listo"] = true


static func _sueltas(cfg: Dictionary, id: String, info: Dictionary) -> Array:
	var tipo := str(cfg.get("carroceria", "utilitario"))
	var sube := float(info.get("sube", 0.0))
	var L := float(info.get("largo", 3.8))
	var W := float(info.get("ancho", 1.7))
	var r: Array = []
	if id == "aleron" or not CHAPA.has(id):
		var s := M.new()
		if id == "aleron":
			ModeloCoche._extras(s, {"niv": {"aleron": int(cfg["niv"].get("aleron", 1))}, "carroceria": tipo, "slots": []}, info.duplicate(true))
		else:
			Piezas._pieza(s, id, cfg, info.duplicate(true))
		return [s]
	if id == "cristales":
		return []          # estallan en trocitos (partículas)
	if not Fichas.CON_FICHA.has(tipo):
		var g := M.new()
		if id == "paragolpes":
			M.b(g, Vector3(0, sube + 0.6, L * 0.5), Vector3(W * 0.98, 0.22, 0.16), M.C_CROMO if tipo == "berlina31" else Color(0.16, 0.16, 0.17))
		else:
			M.b(g, Vector3(0, sube + 1.05, L * 0.28), Vector3(W * 0.55, 0.05, L * 0.26), Color.WHITE, 0.05, 0.05, 0.06, true)
		return [g]
	var F := Fichas.ficha(tipo)
	var alza := Transform3D(Basis(), Vector3(0, sube, 0))
	match id:
		"paragolpes":
			for lado in [1.0, -1.0]:
				var a := M.new()
				K.parachoques(a, F, lado, float(F["yb"]) + 0.14, 0.17, 0.09, Color(0.075, 0.078, 0.085), M.PLASTICO, true)
				var b := M.new()
				b.suma(a, alza)
				r.append(b)
		"capo":
			var F2 := F.duplicate(false)
			F2.erase("cab")
			F2["tramos"] = [[float(F["L"]) * 0.5, float(F["cab"]["zb"]) - 0.02, F.get("cel_capo", M.CAPO), 0.0]]
			var a := M.new()
			K._tapas_arriba(a, F2, K._estaciones(F, true), [], true)
			var b := M.new()
			b.suma(a, alza)
			r.append(b)
		"puertas":
			for lado in [1.0, -1.0]:
				var a := M.new()
				K._costados(a, F, K._estaciones(F, true), true, "puertas", lado)
				var b := M.new()
				b.suma(a, alza)
				r.append(b)
	return r
