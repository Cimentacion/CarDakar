extends RefCounted
## MODO HISTORIA: qué cambia en un coche al ponerle algo, dicho en números que se entienden.

const Hd := preload("res://scripts/HiDatos.gd")
const Ag := preload("res://scripts/HiAgua.gd")

## Lo que se enseña: [clave, nombre largo, nombre corto, unidad, por cuánto se multiplica, +1 si más es mejor, lo mínimo que merece la pena contar]
const QUE := [
	["hp", "Potencia", "Potencia", " CV", 1.0, 1, 0.5],
	["top_kmh", "Velocidad punta", "Punta", " km/h", 1.0, 1, 0.5],
	["_lkm", "Gasto", "Gasto", " L/km", 1.0, -1, 0.02],
	["deposito", "Depósito", "Depósito", " L", 1.0, 1, 0.5],
	["_auton", "Con el depósito lleno llegas a", "Autonomía", " km", 1.0, 1, 0.25],
	["grip_arena", "Agarre en arena", "Agarre en arena", "", 100.0, 1, 0.8],
	["grip_duro", "Agarre en pista", "Agarre en pista", "", 100.0, 1, 0.8],
	["arena", "Se atasca", "Atascos", " %", 100.0, -1, 0.8],
	["susp", "Suspensión", "Suspensión", "", 10.0, 1, 0.5],
	["bajos", "Aguante al caer", "Aguanta caídas", "", 10.0, 1, 0.5],
	["umbral_vuelco", "Aguante antes de volcar", "Estabilidad", "", 10.0, 1, 0.5],
	["vuelco_k", "Tarda en ponerse de pie", "Tiempo volcado", " %", 100.0, -1, 1.0],
	["giro_resp", "Rapidez al girar", "Giro", "", 10.0, 1, 0.5],
	["baile", "Se va solo", "Bandazos", " %", 100.0, -1, 0.8],
	["freno", "Frenos", "Frenos", " %", 100.0, 1, 1.0],
	["embrague", "Fuerza al arrancar", "Arranque", "", 10.0, 1, 0.5],
	["salida", "Empujón de los primeros 4 s", "Salida", " %", 100.0, 1, 1.0],
	["frio", "Refrigeración", "Refrigera", " %", 100.0, 1, 1.0],
	["_calor", "Se calienta", "Calor", " %", 100.0, -1, 1.0],
	["_vado", "Agua que puede cruzar", "Vadeo", " cm", 100.0, 1, 1.0],
	["blindaje", "Daño que recibe", "Daño", " %", 100.0, -1, 1.0],
	["fuga_k", "Riesgo de agujero en el depósito", "Fugas", " %", 100.0, -1, 1.0],
	["desgaste_k", "Desgaste de las ruedas", "Desgaste", " %", 100.0, -1, 1.0],
	["_luz", "Luz de noche", "Luz", " m", 1.0, 1, 1.0],
	["luz_ancha", "Luz a los lados", "Luz lateral", " %", 100.0, 1, 1.0],
	["repostar_k", "Rapidez al echar bidones", "Repostar", " %", 100.0, 1, 1.0],
	["salto", "Bote en las rampas", "Salto", " %", 100.0, 1, 1.0],
	["planeo", "Planea en el aire", "Planeo", " %", 100.0, 1, 1.0],
	["choque", "Fuerza al embestir", "Embestida", " %", 100.0, 1, 1.0],
	["carga", "Pegado al suelo a mucha velocidad", "Pegado al suelo", " %", 100.0, 1, 1.0],
	["trepa", "Trepa cuestas", "Trepa", " %", 100.0, 1, 1.0],
	["cabrestante", "Se desatasca solo", "Cabrestante", "", 1.0, 1, 0.5],
	["premio_k", "Dinero por kilómetro", "Dinero", " %", 100.0, 1, 1.0],
	["cda", "Freno del aire", "Freno del aire", " %", 100.0, -1, 1.0],
	["viento_k", "Lo zarandea el viento", "Empuje del viento", " %", 100.0, -1, 1.6],
	["masa_kg", "Peso", "Peso", " kg", 1.0, -1, 0.5]]

## Lo que antes se quiere saber
const PESA := {"Potencia": 2.6, "Velocidad punta": 3.0, "Gasto": 1.6, "Depósito": 2.0, "Se va solo": 0.5, "Desgaste de las ruedas": 0.6, "Agarre en arena": 1.4, "Lo zarandea el viento": 0.35, "Agua que puede cruzar": 0.6}

static var _guarda := {}


## Litros por kilómetro que gasta de verdad en este modo, yendo a ritmo de viaje
static func lkm(st: Dictionary) -> float:
	return objetivo(nominal(st))


static func nominal(st: Dictionary) -> float:
	var kg := float(st["masa_kg"]) + Datos.peso_combustible(float(st["deposito"]) * 0.5, float(st.get("kg_litro", 0.75)))
	var kms := maxf(8.0, float(st["top_kmh"])) * 0.62 / 3600.0
	return (0.012 + float(st["consumo"]) * 0.8) * sqrt(kg / 1000.0) * 0.115 / kms


## Los pesados gastan más, pero no cien veces más: si no, no habría manera de moverlos con lo que se encuentra
static func objetivo(n: float) -> float:
	return 1.75 * pow(maxf(0.05, n), 0.45)


## Por cuánto se multiplica el consumo del simulador para que salga eso
static func gasto_k(st: Dictionary) -> float:
	var n := nominal(st)
	return 0.115 * objetivo(n) / n


static func numeros(cfg: Dictionary) -> Dictionary:
	var st: Dictionary = Datos.stats(cfg).duplicate()
	st["_lkm"] = lkm(st)
	st["_auton"] = float(st["deposito"]) / float(st["_lkm"])
	st["_luz"] = float(st.get("luz", 0.5)) * 30.0
	st["_calor"] = (1.0 + maxf(0.0, float(st["mezcla"]) - 1.3) * 0.8) * float(st.get("calor_k", 1.0))
	st["_vado"] = Ag.vadeo(cfg, st)
	return st


## [[nombre, antes, después, +1 mejor / −1 peor, corto, diferencia]…] — lo que más cambia, primero
static func filas(cfg_a: Dictionary, cfg_b: Dictionary) -> Array:
	var a := numeros(cfg_a)
	var b := numeros(cfg_b)
	var o: Array = []
	for q: Array in QUE:
		var va := float(a.get(q[0], 0.0)) * float(q[4])
		var vb := float(b.get(q[0], 0.0)) * float(q[4])
		var d := vb - va
		if absf(d) < float(q[6]):
			continue
		var mejor := int(q[5]) * int(signf(d))
		var rel := absf(d) / maxf(absf(va), 8.0 if float(q[4]) >= 10.0 else 1.0)
		var dec: int = 1 if q[0] in ["_lkm", "_auton"] or q[0] == "deposito" and absf(d) < 9.5 and absf(d - roundf(d)) > 0.05 else 0
		if dec == 1 and _n(va, 1) == _n(vb, 1):
			dec = 2
		o.append([q[1], _n(va, dec) + str(q[3]), _n(vb, dec) + str(q[3]), mejor, q[2], ("+" if d > 0.0 else "−") + _n(absf(d), dec) + str(q[3]), rel])
	# el peso solo se cuenta si es de verdad o si no hay otra cosa
	var kg := o.filter(func(x): return x[0] == "Peso")
	if not kg.is_empty() and (float(kg[0][6]) < 0.03 and o.size() > 1):
		o.erase(kg[0])
	# lo que gana, delante; lo que cuesta, detrás
	o.sort_custom(func(x, y): return (x[3] > 0 and y[3] <= 0) if (x[3] > 0) != (y[3] > 0) else float(x[6]) * float(PESA.get(x[0], 1.0)) * (1.35 if x[3] > 0 else 1.0) > float(y[6]) * float(PESA.get(y[0], 1.0)) * (1.35 if y[3] > 0 else 1.0))
	return o


static func _n(v: float, dec: int) -> String:
	return ("%.*f" % [dec, v]).replace(".", ",") if dec > 0 else str(roundi(v))


## En una línea: "Potencia +12 CV · Punta +3 km/h · Gasto −0,1 L/km"
static func linea(l: Array, n := 3) -> String:
	var o: Array = []
	var v := l.slice(0, n)
	if l.size() > n and v.all(func(f): return f[3] > 0):          # que no se calle lo que cuesta
		var ma := l.filter(func(f): return f[3] < 0)
		if not ma.is_empty() and float(ma[0][6]) > 0.02:
			v[n - 1] = ma[0]
	for q: Array in v:
		o.append("%s %s" % [q[4], q[5]])
	return " · ".join(o)


## Lo que pasaría al poner la cosa c en ese coche: {bien, no, filas, txt, consejo, mejor}
static func de(vh: Dictionary, c: String) -> Dictionary:
	var cl := "%s|%d|%d" % [c, hash(vh["cfg"]), hash(vh["falta"])]
	if _guarda.has(cl):
		return _guarda[cl]
	if _guarda.size() > 300:
		_guarda.clear()
	var o := {"bien": true, "no": "", "filas": [], "txt": "", "consejo": "", "corto": "", "mejor": 0}
	var q := Hd.parte(c)
	if q[0] != "c" and not vh.is_empty():
		var w := vh.duplicate(true)
		var r := Hd.monta(w, c)
		o["bien"] = r[0]
		o["no"] = r[1]
		if not r[0] and q[0] == "p" and not "motor" in vh["falta"]:          # no hay hueco: qué haría si se quitara la peor
			w = vh.duplicate(true)
			o["no"] = "No quedan huecos en el motor: quita otra pieza antes"
		if r[0]:
			if q[0] == "r" and "ruedas" in vh["falta"] or q[0] == "m" and "motor" in vh["falta"]:
				o["txt"] = "Justo lo que le falta a este coche"
				o["mejor"] = 1
				o["filas"] = filas(vh["cfg"], w["cfg"])
			else:
				o["filas"] = filas(vh["cfg"], w["cfg"])
				o["txt"] = linea(o["filas"])
				o["mejor"] = _suma(o["filas"])
			o["consejo"] = consejo(vh["cfg"], w["cfg"], q)
			o["corto"] = consejo(vh["cfg"], w["cfg"], q, true)
			if o["txt"] == "":
				o["txt"] = "No se nota en este coche"
	_guarda[cl] = o
	return o


## Lo que aporta algo que ya está puesto: lo mismo, pero quitándolo
static func aporta(vh: Dictionary, que: String) -> Array:
	var cl := "-%s|%d" % [que, hash(vh["cfg"])]
	if not _guarda.has(cl):
		var w := vh.duplicate(true)
		var l: Array = []
		if Hd.quita(w, que) != "":
			l = filas(w["cfg"], vh["cfg"])
		_guarda[cl] = [linea(l), _suma(l)]
	return _guarda[cl]


static func _suma(l: Array) -> int:
	var s := 0.0
	for f: Array in l:
		s += float(f[6]) * int(f[3]) * float(PESA.get(f[0], 1.0))
	if s < 0.0 and l.any(func(f): return f[3] > 0):          # da por un lado y quita por otro
		return 0
	return int(signf(s)) if absf(s) > 0.004 else 0


## La mezcla: si el motor va corto de gasolina, más aire no sirve; si le sobra, pide aire
static func consejo(a: Dictionary, b: Dictionary, q: PackedStringArray, corto := false) -> String:
	if q[0] != "p":
		return ""
	var pa := Datos.potencia(a)
	var pb := Datos.potencia(b)
	var aire := float(pb["aire"]) / float(pa["aire"])
	var gas := float(pb["gas"]) / float(pa["gas"])
	var sube := float(pb["hp"]) - float(pa["hp"])
	if aire > gas + 0.005 and float(pb["mezcla"]) > 1.2 and sube < 1.0 + 0.09 * float(pa["hp"]):
		return "Con un inyector o una bomba rinde mucho más" if corto else "Mete aire y al motor le falta gasolina: con un inyector, una bomba o un carburador daría mucho más"
	if gas > aire + 0.005 and float(pb["mezcla"]) < 0.9 and sube < 1.0 + 0.09 * float(pa["hp"]):
		return "Con un turbo o una admisión rinde mucho más" if corto else "Mete gasolina y al motor le falta aire: con un turbo, una admisión o un filtro daría mucho más"
	if maxf(1.3, float(pb["mezcla"])) > maxf(1.3, float(pa["mezcla"])) + 0.1:
		return "Calienta el motor: mejor con un radiador" if corto else "El motor se calentará más: compénsalo con un radiador o con un inyector"
	return ""
