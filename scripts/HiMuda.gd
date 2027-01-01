extends RefCounted
## MODO HISTORIA: la mudanza. Pasa de un coche a otro todo lo que merezca la pena: el otro se queda con lo mejor de los dos.
## Trabaja con dos fichas de coche (diccionarios de E["coches"]); a = de donde sale, b = el que se queda con lo bueno.

const Hd := preload("res://scripts/HiDatos.gd")
const Ef := preload("res://scripts/HiEfecto.gd")


static func _nota_motor(v: Dictionary) -> float:
	if "motor" in v["falta"]:
		return 0.0
	var m := Datos.motor(str(v["cfg"]["motor"]))
	return float(m["hp"]) * (1.0 + 0.15 * Hd.mk(v["cfg"], "motor")) * (0.55 if v["cfg"]["roto"] else 1.0) + 9.0 * int(m["slots"])


static func _nota_ruedas(v: Dictionary) -> float:
	if "ruedas" in v["falta"] or _sin_ruedas(v):
		return 0.0
	var r := Datos.ruedas(str(v["cfg"]["ruedas"]))
	var mal := 0.0
	for q in v.get("dano", []):
		mal += 0.18 * float(q)
	for q in v.get("fuera", []):
		mal += 0.25 * float(q)
	return maxf(0.05, (float(r["arena"]) * 1.2 + float(r["duro"]) + float(r["vel"]) / 260.0) * (1.0 - 0.45 * float(v["cfg"]["desgaste"])) * (1.0 - mal))


static func _sin_ruedas(v: Dictionary) -> bool:
	return bool(Datos.stats(v["cfg"])["sin_ruedas"])


static func _piezas(v: Dictionary) -> Array:
	return [] if "motor" in v["falta"] else (v["cfg"]["slots"] as Array).filter(func(s): return s != "")


static func _hp(v: Dictionary) -> float:
	var q := Datos.potencia(v["cfg"])
	return float(q["hp"]) * (1.0 - 0.35 * float(q["riesgo"])) - 4.0 * float(q["consumo_k"])


## Lo que se puede pasar: [[clave, icono, título, detalle]…]
static func lista(a: Dictionary, b: Dictionary) -> Array:
	var o: Array = []
	if _nota_motor(a) > _nota_motor(b) + 0.5:
		var m := Datos.motor(str(a["cfg"]["motor"]))
		o.append(["motor", "m:" + str(a["cfg"]["motor"]), str(m["nombre"]) + Hd.romanos(Hd.mk(a["cfg"], "motor")), "El motor que le falta" if "motor" in b["falta"] else "%d CV en vez de %d" % [int(m["hp"]), int(Datos.motor(str(b["cfg"]["motor"]))["hp"])]])
	if not _sin_ruedas(b) and _nota_ruedas(a) > _nota_ruedas(b) + 0.03:
		o.append(["ruedas", "r:" + str(a["cfg"]["ruedas"]), str(Datos.ruedas(str(a["cfg"]["ruedas"]))["nombre"]), "Las ruedas que le faltan" if "ruedas" in b["falta"] else "Mejores que las que lleva"])
	var w := b.duplicate(true)
	if not o.is_empty() and o[0][0] == "motor":
		w = _copia_motor(a, b)
	var pz := _pone_piezas(a.duplicate(true), w)
	for s: String in pz:
		o.append(["p:" + s, s, str(Datos.pieza(s)["nombre"]) + Hd.romanos(Hd.mk(a["cfg"], s)), "Pieza del motor"])
	for k: String in _niveles(a, b):
		var d := Datos.nivel_def(k)
		o.append(["n:" + k, k, str(d["nombre"]), "Nivel %d en vez de %d" % [int(a["cfg"]["niv"][k]), int(b["cfg"]["niv"].get(k, 0))] if int(d["max"]) > 1 else "No la lleva"])
	var ma: Array = a.get("malet", [])
	if not ma.is_empty():
		o.append(["malet", "s:chatarra", "Lo del maletero", "%d cosas" % ma.size()])
	var st := Datos.stats(b["cfg"])
	if float(a["comb"]) > 0.05 and float(b["comb"]) < float(st["deposito"]) - 0.05:
		o.append(["comb", "s:garrafa", "Gasolina", "%s L" % Hd.num(float(a["comb"]))])
	if float(a["aceite"]) > 0.02 and float(b["aceite"]) < 0.98:
		o.append(["aceite", "aceite_freir", "Aceite", "Al %d %%" % int(float(a["aceite"]) * 100.0)])
	if float(a["agua"]) > 0.02 and float(b["agua"]) < 0.98:
		o.append(["agua", "gasolina_avion", "Agua", "Al %d %%" % int(float(a["agua"]) * 100.0)])
	return o


static func _copia_motor(a: Dictionary, b: Dictionary) -> Dictionary:
	var x := a.duplicate(true)
	var y := b.duplicate(true)
	_motor(x, y)
	return y


## Las mejoras que en a están más altas y en b se pueden poner
static func _niveles(a: Dictionary, b: Dictionary) -> Array:
	var o: Array = []
	for k: String in a["cfg"]["niv"]:
		var n := int(a["cfg"]["niv"][k])
		if n <= int(b["cfg"]["niv"].get(k, 0)):
			continue
		var estorba := 0
		for x: String in Datos.excluidos(k, b["cfg"]):
			if int(b["cfg"]["niv"].get(x, 0)) > 0:
				estorba += Hd.precio("n:" + x)
		if estorba < Hd.precio("n:" + k) or estorba == 0:
			o.append(k)
	return o


static func _cambia_mk(a: Dictionary, b: Dictionary, id: String) -> void:
	var x := Hd.mk(a["cfg"], id)
	var y := Hd.mk(b["cfg"], id)
	for q: Array in [[a, y], [b, x]]:
		if not q[0]["cfg"].has("mk"):
			q[0]["cfg"]["mk"] = {}
		if int(q[1]) > 0:
			q[0]["cfg"]["mk"][id] = q[1]
		else:
			(q[0]["cfg"]["mk"] as Dictionary).erase(id)


## Los motores se cambian el sitio, cada uno con sus piezas
static func _motor(a: Dictionary, b: Dictionary) -> void:
	var fb: bool = "motor" in b["falta"]
	if fb:          # las piezas sueltas que hubiera donde no había motor, al maletero
		if not b.has("malet"):
			b["malet"] = []
		for s: String in b["cfg"]["slots"]:
			if s != "" and (b["malet"] as Array).size() < Hd.cap_maletero(b):
				b["malet"].append("p:" + s)
	for k in ["motor", "slots", "roto"]:
		var x = a["cfg"][k]
		a["cfg"][k] = b["cfg"][k]
		b["cfg"][k] = x
	_cambia_mk(a, b, "motor")
	b["falta"].erase("motor")
	if fb:
		if not "motor" in a["falta"]:
			a["falta"].append("motor")
		var sl: Array = []
		sl.resize((a["cfg"]["slots"] as Array).size())
		sl.fill("")
		a["cfg"]["slots"] = sl
	# las marcas de taller van con cada pieza
	for s: String in _piezas(b):
		if Hd.mk(a["cfg"], s) > Hd.mk(b["cfg"], s):
			_cambia_mk(a, b, s)


## Mete en b las piezas de a que mejoran. Devuelve cuáles
static func _pone_piezas(a: Dictionary, b: Dictionary) -> Array:
	var o: Array = []
	if "motor" in b["falta"] or a["cfg"]["slots"] == null:
		return o
	for vuelta in 12:
		var me := 0.4
		var ia := -1
		var ib := -1
		var h0 := _hp(b)
		var sb: Array = b["cfg"]["slots"]
		var sa: Array = a["cfg"]["slots"]
		if "motor" in a["falta"]:
			break
		for i in sa.size():
			if sa[i] == "":
				continue
			for j in sb.size():
				var an: String = sb[j]
				if an == sa[i] or an == "" and sb.find("") != j:
					continue
				sb[j] = sa[i]
				var d := _hp(b) - h0
				if an == "":          # un hueco libre se llena aunque no dé caballos (un radiador también sirve)
					d = maxf(d, 0.5 if float(Datos.pieza(sa[i]).get("fiab", 0.0)) > 0.0 and d > -1.5 else d)
				sb[j] = an
				if d > me:
					me = d
					ia = i
					ib = j
		if ia < 0:
			break
		o.append(sa[ia])
		_cambia_mk(a, b, sa[ia])
		var t = sb[ib]
		sb[ib] = sa[ia]
		sa[ia] = t
	return o


## Hace uno de los pasos de la lista
static func haz(a: Dictionary, b: Dictionary, que: String) -> void:
	match que.get_slice(":", 0):
		"motor":
			_motor(a, b)
		"ruedas":
			var fb: bool = "ruedas" in b["falta"]
			for k in ["ruedas", "desgaste"]:
				var x = a["cfg"][k]
				a["cfg"][k] = b["cfg"][k]
				b["cfg"][k] = x
			for k in ["dano", "fuera"]:
				var x: Array = a.get(k, [0.0, 0.0, 0.0, 0.0] if k == "dano" else [false, false, false, false])
				a[k] = b.get(k, [0.0, 0.0, 0.0, 0.0] if k == "dano" else [false, false, false, false])
				b[k] = x
			b["falta"].erase("ruedas")
			if fb:
				a["falta"].append("ruedas")
				a["dano"] = [0.0, 0.0, 0.0, 0.0]
				a["fuera"] = [false, false, false, false]
		"p":
			var s := que.get_slice(":", 1)
			var sa: Array = a["cfg"]["slots"]
			var sb: Array = b["cfg"]["slots"]
			var i := sa.find(s)
			if i < 0 or "motor" in b["falta"]:
				return
			var j := sb.find("")
			if j < 0:          # la que menos haga
				var me := INF
				for q in sb.size():
					var x: String = sb[q]
					sb[q] = s
					var v := -_hp(b)
					sb[q] = x
					if v < me:
						me = v
						j = q
			_cambia_mk(a, b, s)
			sa[i] = sb[j]
			sb[j] = s
		"n":
			var k := que.get_slice(":", 1)
			for x: String in Datos.excluidos(k, b["cfg"]):
				var n := int(b["cfg"]["niv"].get(x, 0))
				if n > 0:
					b["cfg"]["niv"][x] = 0
					a["cfg"]["niv"][x] = maxi(n, int(a["cfg"]["niv"].get(x, 0)))
			var na := int(a["cfg"]["niv"].get(k, 0))
			a["cfg"]["niv"][k] = int(b["cfg"]["niv"].get(k, 0))
			b["cfg"]["niv"][k] = na
		"malet":
			if not b.has("malet"):
				b["malet"] = []
			var ma: Array = a.get("malet", [])
			while not ma.is_empty() and (b["malet"] as Array).size() < Hd.cap_maletero(b):
				b["malet"].append(ma.pop_front())
		"comb":
			var t := float(a["comb"]) + float(b["comb"])
			b["comb"] = minf(t, float(Datos.stats(b["cfg"])["deposito"]))
			a["comb"] = minf(t - float(b["comb"]), float(Datos.stats(a["cfg"])["deposito"]))
		"aceite", "agua":
			var t := float(a[que]) + float(b[que])
			b[que] = minf(1.0, t)
			a[que] = maxf(0.0, t - 1.0)


## Todo de una vez. Devuelve cuántas cosas ha pasado
static func todo(a: Dictionary, b: Dictionary) -> int:
	var n := 0
	var hechas := {}
	for vuelta in 40:
		var l := lista(a, b).filter(func(q): return not hechas.has(q[0]))
		if l.is_empty():
			break
		# primero la mecánica y al final los líquidos, que dependen del depósito
		if str(l[0][0]).begins_with("p:"):
			n += _pone_piezas(a, b).size()
			for q: Array in l:
				if str(q[0]).begins_with("p:"):
					hechas[q[0]] = true
			continue
		hechas[l[0][0]] = true
		haz(a, b, l[0][0])
		n += 1
	return n
