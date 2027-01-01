extends Node3D
## MODO HISTORIA: el gancho con cable entre coches, la manguera para pasar gasolina de uno a otro y la vuelta a la carretera.

const Cable := preload("res://scripts/HiCable.gd")
const Ca := preload("res://scripts/HiCarrera.gd")
const Panel_ := preload("res://scripts/HiPanel.gd")
const Audio := preload("res://scripts/Audio.gd")
const Hd := preload("res://scripts/HiDatos.gd")
const LARGO_MANO := 11.0          # hasta dónde llega el cable mientras se lleva en la mano
const CERCA := 8.0

var h          # Historia.gd
var en_mano := -1          # de qué coche es el cable que llevo cogido (−1 = no llevo)
var punta := -1.0
var manga := {}          # la mía: {a, b, l, t}
var _cables := {}          # "a:b" → HiCable
var _sueltos := {}          # quién lo lleva en la mano → HiCable
var _mangas := {}          # "a:b" → [HiCable, a, b]
var _atasco_t := 0.0
var _aviso_t := 0.0
var _lejos_t := 0.0


func lista() -> Array:
	if not h.E.has("cables"):
		h.E["cables"] = []
	return h.E["cables"]


func con_cable(id: int) -> Dictionary:
	for q: Dictionary in lista():
		if int(q["a"]) == id or int(q["b"]) == id:
			return q
	return {}


func paso(dt: float) -> void:
	_peligros(dt)
	_pon_cables(dt)
	_pon_sueltos(dt)
	_pon_mangas(dt)
	_carretera(dt)


# ------------------------------------------------------------------ el cable

func _pon_cables(dt: float) -> void:
	var ca = h.ca
	ca.cables.clear()
	if not ca.parte.is_valid():
		ca.parte = _se_parte
	var hay := {}
	for q: Dictionary in lista():
		var a: CocheSim = ca.vivos.get(int(q["a"]))
		var b: CocheSim = ca.vivos.get(int(q["b"]))
		if a == null or b == null:
			continue
		ca.cables.append([a.id, b.id, float(q["sa"]), float(q["sb"]), float(q["l"])])
		var k := "%d:%d" % [a.id, b.id]
		hay[k] = true
		if not _cables.has(k):
			_cables[k] = Cable.new("cable")
			add_child(_cables[k])
			(_cables[k] as Node3D).set_meta("de", [a.id, b.id])
		_cables[k].largo = float(q["l"])
		var pa: Vector3 = Ca.argolla(a, q["sa"])
		var pb: Vector3 = Ca.argolla(b, q["sb"])
		var o := (pa + pb) * 0.5
		_cables[k].pon(pa, pb, h.mu.altura(o.x, o.z), float(ca.tenso.get(a.id, 0.0)) if not a.remoto or not b.remoto else 0.4, dt)
		# el que conduce el coche que tira es quien mueve al otro, si va vacío
		if h.conduce:
			for w: Array in [[a, b], [b, a]]:
				if w[0].id == h.coche and not h.mia(w[1].id) and (h._vh(w[1].id).get("asientos", []) as Array).is_empty() and not h._pend.has("d%d" % w[1].id):
					h._pend["d%d" % w[1].id] = 1.0
					h._pide({"q": "dueno", "id": w[1].id})
	for k: String in _cables.keys():
		if not hay.has(k):
			_cables[k].queue_free()
			_cables.erase(k)


func _se_parte(i: int) -> void:
	if i >= h.ca.cables.size():
		return
	var q: Array = h.ca.cables[i]
	if h._pend.has("c%d" % int(q[0])):
		return
	h._pend["c%d" % int(q[0])] = 1.0
	h._pide({"q": "suelta_g", "id": int(q[0]), "b": int(q[1]), "roto": true})


## Los cables que alguien lleva en la mano camino del otro coche
func _pon_sueltos(dt: float) -> void:
	var l := {}
	if en_mano >= 0:
		if not h.a_pie() or h.Y["mano"] != "":
			en_mano = -1
		else:
			var b: Basis = h.cam.global_basis
			var co: CocheSim = h.ca.vivos.get(en_mano)
			if co != null and Ca.argolla(co, -punta).distance_to(h.p) < Ca.argolla(co, punta).distance_to(h.p) - 0.5:          # sale de la punta que quede más a mano
				punta = -punta
			l[h.yo] = [en_mano, punta, h.cam.global_position + b.x * 0.325 - b.y * 0.375 - b.z * 0.66]
	for id: int in h.gente:
		var g: Dictionary = h.gente[id]
		if int(g.get("g", -1)) >= 0 and g.has("nodo") and int(g.get("coche", -1)) < 0:
			var n: Node3D = g["nodo"]
			l[id] = [int(g["g"]), float(g.get("gs", -1.0)), n.global_transform * Vector3(-0.28, 0.86, 0.30)]
	for id: int in _sueltos.keys():
		if not l.has(id):
			_sueltos[id].queue_free()
			_sueltos.erase(id)
	for id: int in l:
		var c: CocheSim = h.ca.vivos.get(l[id][0])
		if c == null:
			if id == h.yo:
				en_mano = -1
			continue
		if not _sueltos.has(id):
			_sueltos[id] = Cable.new("cable")
			add_child(_sueltos[id])
		var pa: Vector3 = Ca.argolla(c, l[id][1])
		var pb: Vector3 = l[id][2]
		var d := pa.distance_to(pb)
		_sueltos[id].largo = minf(LARGO_MANO, d + 0.8)
		_sueltos[id].pon(pa, pb, h.mu.altura((pa.x + pb.x) * 0.5, (pa.z + pb.z) * 0.5), 0.0, dt)
		if id == h.yo and d > LARGO_MANO:
			en_mano = -1
			h.pn.avisa("El cable no da para más", Panel_.ROJO, "remolcador")
			Audio.ui("golpe2", 0.4)


## Lo que pone en el botón CABLE al lado de un coche
func texto(id: int) -> String:
	if en_mano == id:
		return "GUARDAR"
	if en_mano >= 0:
		return "ENGANCHAR"
	return "CABLE" if con_cable(id).is_empty() else "SOLTAR"


func boton(id: int) -> void:
	if en_mano == id:
		en_mano = -1
		Audio.ui("clic")
		return
	if en_mano >= 0:
		if enlaza(en_mano, id):
			en_mano = -1
		return
	var q := con_cable(id)
	if not q.is_empty():
		h._pide({"q": "suelta_g", "id": int(q["a"]), "b": int(q["b"])})
		return
	if h.Y["mano"] != "":
		h.pn.avisa("Suelta primero lo que llevas en brazos", Panel_.ROJO)
		return
	var c: CocheSim = h.ca.vivos.get(id)
	if c == null:
		return
	en_mano = id
	punta = 1.0 if Ca.argolla(c, 1.0).distance_to(h.p) < Ca.argolla(c, -1.0).distance_to(h.p) else -1.0
	Audio.ui("gancho", 0.6)
	h.pn.avisa("Lleva el gancho hasta el otro coche", Panel_.AMBAR, "remolcador", 4.0)


func enlaza(ia: int, ib: int, sa := 0.0) -> bool:
	var a: CocheSim = h.ca.vivos.get(ia)
	var b: CocheSim = h.ca.vivos.get(ib)
	if a == null or b == null or ia == ib:
		return false
	for c: CocheSim in [a, b]:
		if "ruedas" in h._vh(c.id).get("falta", []):
			h.pn.avisa("Sin ruedas no hay quien lo remolque", Panel_.ROJO, "s:repuesto")
			return false
		if not con_cable(c.id).is_empty():
			h.pn.avisa("Ese coche ya lleva un cable puesto", Panel_.ROJO)
			return false
	var me := [INF, -1.0, 1.0]
	for x: float in ([sa] if sa != 0.0 else [-1.0, 1.0]):
		for y: float in [1.0, -1.0]:
			var d := Ca.argolla(a, x).distance_to(Ca.argolla(b, y))
			if d < me[0]:
				me = [d, x, y]
	if me[0] > LARGO_MANO:
		return false
	h._pide({"q": "gancho", "id": ia, "b": ib, "sa": me[1], "sb": me[2], "l": clampf(float(me[0]) + 0.6, 4.0, 8.0)})
	return true


## ¿Llevo un coche a rastras? (la cámara se sube para ver por encima de él)
func arrastro() -> bool:
	var q := con_cable(h.coche)
	return not q.is_empty() and float(q["sa"] if int(q["a"]) == h.coche else q["sb"]) < 0.0


## Desde el asiento: engancharse al que esté al lado o soltarse
func texto_coche() -> String:
	var c: CocheSim = h.ca.vivos.get(h.coche)
	if c == null or not h.conduce:
		return ""
	if not con_cable(c.id).is_empty():
		return "SOLTAR"
	return "CABLE" if absf(c.vf) < 3.0 and _otro(c.id, CERCA, true) >= 0 else ""


func desde_coche() -> void:
	var t := texto_coche()
	if t == "SOLTAR":
		var q := con_cable(h.coche)
		h._pide({"q": "suelta_g", "id": int(q["a"]), "b": int(q["b"])})
	elif t == "CABLE":
		enlaza(h.coche, _otro(h.coche, CERCA, true))


## El coche más cercano a otro, contando desde las puntas
func _otro(id: int, r: float, con_ruedas := false) -> int:
	var c: CocheSim = h.ca.vivos.get(id)
	if c == null:
		return -1
	var o := -1
	for q: CocheSim in h.ca.coches:
		if q.id == id or con_ruedas and ("ruedas" in h._vh(q.id).get("falta", []) or not con_cable(q.id).is_empty()):
			continue
		var d := INF
		for x: float in [1.0, -1.0]:
			for y: float in [1.0, -1.0]:
				d = minf(d, Ca.argolla(c, x).distance_to(Ca.argolla(q, y)))
		if d < r:
			r = d
			o = q.id
	return o


# ------------------------------------------------------------------ gasolina de un coche a otro

func puede_pasar(id: int) -> bool:
	var c: CocheSim = h.ca.vivos.get(id)
	return c != null and c.combustible > 0.3 and manga.is_empty() and _otro(id, CERCA) >= 0


func pasa(id: int) -> void:
	var o := _otro(id, CERCA)
	if o < 0:
		return
	h.pn.cierra()
	manga = {"a": id, "b": o, "l": 0.0, "t": 0.0, "p": h.p}
	h._pide({"q": "manga", "id": id, "b": o, "si": true})
	h.pn.avisa("Pasando gasolina a: " + str(Datos.carroceria(str(h._vh(o)["cfg"]["carroceria"]))["nombre"]), Panel_.AMBAR, "s:garrafa", 4.0)


func corta() -> void:
	if manga.is_empty():
		return
	h._pide({"q": "manga", "id": manga["a"], "b": manga["b"], "si": false})
	h.pn.avisa("Has pasado %s L" % h.num(float(manga["l"])), Panel_.VERDE, "s:garrafa")
	manga = {}


func _pon_mangas(dt: float) -> void:
	if not manga.is_empty():
		var a: CocheSim = h.ca.vivos.get(manga["a"])
		var b: CocheSim = h.ca.vivos.get(manga["b"])
		if a == null or b == null or not h.a_pie() or (manga["p"] as Vector3).distance_to(h.p) > 9.0 or absf(a.vf) > 0.6 or absf(b.vf) > 0.6:
			corta()
		else:
			manga["t"] = float(manga["t"]) + dt
			if float(manga["t"]) >= 0.4:
				var q := minf(2.6 * float(manga["t"]), minf(a.combustible - 0.2, float(b.st["deposito"]) - b.combustible))
				manga["t"] = 0.0
				if q <= 0.01:
					corta()
				else:
					manga["l"] = float(manga["l"]) + q
					h._pide({"q": "suma", "id": a.id, "k": "comb", "n": -q})
					h._pide({"q": "suma", "id": b.id, "k": "comb", "n": q})
					if int(float(manga["l"]) * 2.0) % 5 == 0:
						Audio.ui("chorro", 0.45)
	for k: String in _mangas.keys():
		var q: Array = _mangas[k]
		var a: CocheSim = h.ca.vivos.get(q[1])
		var b: CocheSim = h.ca.vivos.get(q[2])
		if a == null or b == null:
			(q[0] as Node).queue_free()
			_mangas.erase(k)
			continue
		var bo := _bocas(a, b)
		var la: Vector3 = bo[0]
		var lb: Vector3 = bo[1]
		q[0].largo = la.distance_to(lb) + 1.6
		q[0].pon(la, lb, h.mu.altura((la.x + lb.x) * 0.5, (la.z + lb.z) * 0.5), 0.5, dt)


## Las bocas de los dos depósitos: en los costados que queden más cerca uno de otro, hacia atrás
static func _bocas(a: CocheSim, b: CocheSim) -> Array:
	var o: Array = []
	var me := INF
	for x: float in [1.0, -1.0]:
		for y: float in [1.0, -1.0]:
			var l: Array = []
			for q: Array in [[a, x], [b, y]]:
				var c: CocheSim = q[0]
				l.append(c.pos + c.base * Vector3(q[1] * (c.radio_c + 0.02), clampf(c.alto_total * 0.50, 0.7, 1.3), -c.semi * 0.65))
			var d := (l[0] as Vector3).distance_to(l[1])
			if d < me - 0.05:
				me = d
				o = l
	return o


## Sacar gasolina al bidón que se lleva en brazos
func al_bidon(id: int) -> void:
	var c: CocheSim = h.ca.vivos.get(id)
	var m: String = h.Y["mano"]
	if c == null or not m.begins_with("c:garrafa"):
		return
	var q := minf(20.0 - Hd.valor(m), c.combustible - 0.1)
	if q < 0.1:
		h.pn.avisa("El bidón está lleno" if Hd.valor(m) > 19.0 else "A este no le queda nada que sacar", Panel_.ROJO, "s:garrafa")
		return
	h._empieza_a("bidon", 1.0 + q * 0.10, func():
		var x := minf(q, c.combustible)
		h._pide({"q": "suma", "id": id, "k": "comb", "n": -x})
		h.Y["mano"] = "c:garrafa:%.1f" % (Hd.valor(m) + x)
		h.pn.avisa("Sacados %s L" % h.num(x), Panel_.VERDE, "s:garrafa")
		h.pn.refresca(), "chorro")


# ------------------------------------------------------------------ sitios que queman

var _quema_t := 0.0

func _peligros(dt: float) -> void:
	_quema_t -= dt
	var si: Dictionary = h.mu.sitio(h.p, 8.0)
	if si.is_empty():
		return
	for q: Array in si["mo"]["serv"]:
		if str(q[0]) != "arde":
			continue
		var w: Vector3 = h.mu.de_sitio(si, Vector3(q[1], q[2], q[3]))
		var m := Vector2(w.x - h.p.x, w.z - h.p.z).length()
		var r := float(q[4])
		if m > r + 4.0:
			continue
		if h.a_pie():
			if m < r and h.p.y < w.y + 7.0:
				h.ban.duele(dt * lerpf(0.14, 1.1, clampf((r - m) / (r - 1.5), 0.0, 1.0)), "fuego")
				if _quema_t <= 0.0:
					_quema_t = 5.0
					h.pn.avisa("¡Quema! No te acerques más", Panel_.ROJO, "", 2.0)
		else:
			var c: CocheSim = h.ca.vivos.get(h.coche)
			if c != null and h.conduce:
				c.temp = minf(1.25, c.temp + dt * 0.10 * clampf((r + 4.0 - m) / 5.0, 0.0, 1.0))


# ------------------------------------------------------------------ volver a la carretera

## [ángulo visto desde la cámara, metros] si se está lejos del camino; si no, []
func rumbo() -> Array:
	var ce: Array = h.mu.cerca(h.p, 900001)
	if absf(float(ce[3])) < 95.0:
		return []
	var o: Vector3 = h.mu.camino(ce[0], ce[1], float(ce[2]) * 5.0)[0]
	var d: Vector3 = o - h.p
	var f: Vector3 = -h.cam.global_basis.z
	return [wrapf(atan2(d.x, d.z) - atan2(f.x, f.z), -PI, PI), Vector2(d.x, d.z).length()]


func _carretera(dt: float) -> void:
	_lejos_t -= dt
	_aviso_t = maxf(0.0, _aviso_t - dt)
	var c: CocheSim = h.ca.vivos.get(h.coche)
	if c != null and h.conduce and c.gas > 0.6 and absf(c.vf) < 0.9 and c.motor_on and c.combustible > 0.05:
		_atasco_t += dt
	else:
		_atasco_t = maxf(0.0, _atasco_t - dt * 2.0)
	if _atasco_t > 8.0 and _aviso_t <= 0.0:
		_aviso_t = 45.0
		_atasco_t = 0.0
		h.pn.avisa("¿No sale? Menú (≡) › VOLVER A LA CARRETERA. Es gratis", Panel_.AMBAR, "remolcador", 6.0)
	if _lejos_t > 0.0 or not h.mu.hay_suelo(h.p):
		return
	_lejos_t = 0.5
	var ce: Array = h.mu.cerca(h.p, 900001)
	var m := absf(float(ce[3]))
	if m > 1150.0 and (h.a_pie() or h.conduce):
		vuelve()
		h.pn.avisa("Por ahí no hay nada en cien kilómetros", Panel_.CREMA, "", 5.0)
	elif m > 420.0 and _aviso_t <= 0.0:
		_aviso_t = 60.0
		h.pn.avisa("Te alejas de la carretera: sigue la flecha o usa Menú (≡) › VOLVER A LA CARRETERA", Panel_.AMBAR, "remolcador", 6.0)


## A la carretera, con el coche si lo llevo o si lo tengo al lado
func vuelve(antes := 0.0) -> void:
	var id: int = h.coche
	if id >= 0 and not h.conduce:
		h.pn.avisa("Eso lo tiene que pedir el que conduce", Panel_.ROJO)
		return
	if id < 0:
		var u := int(h.Y.get("ult", -1))
		var cu: CocheSim = h.ca.vivos.get(u)
		if cu != null and cu.pos.distance_to(h.p) < (60.0 if antes <= 0.0 else 170.0) and (h._vh(u).get("asientos", []) as Array).is_empty() and not h.ca.quietos.has(u):
			id = u
	var ce: Array = h.mu.cerca(h.p, 900001)
	var q: Array = []
	for i in 10:          # el primer hueco libre del camino
		q = h.mu.camino(ce[0], ce[1], maxf(8.0, float(ce[2]) * 5.0 - antes) + i * 9.0, 2.6 if i % 2 == 0 else -2.6)
		var libre := true
		for c: CocheSim in h.ca.coches:
			libre = libre and (c.id == id or c.pos.distance_to(q[0]) > c.semi + 6.0)
		if libre:
			break
	h._negro = 1.4
	if id >= 0:
		var cb := con_cable(id)
		if not cb.is_empty():
			h._pide({"q": "suelta_g", "id": int(cb["a"]), "b": int(cb["b"])})
	var c: CocheSim = h.ca.vivos.get(id)
	if h.conduce and c != null:
		c.pos = q[0]
		c.vel = Vector3.ZERO
		c.vf = 0.0
		c.yaw = q[1]
		c.en_suelo = true
		c.volcado_t = 0.0
		c.atasco = 0.0
		c.via = -1
		c._suelo_pos = Vector3(1e9, 0, 0)
		c._orientar()
		h._cam_p = Vector3.INF
		h._cam_yaw = q[1]
		h.p = c.pos
	else:
		if id >= 0:
			var a: Vector3 = h._abs(q[0])
			h._pide({"q": "trae", "id": id, "p": [a.x, a.y, a.z], "yaw": q[1]})
		h.p = (q[0] as Vector3) + Vector3(cos(q[1]), 0, -sin(q[1])) * 3.0
		for _i in 6:          # si ya hay alguien ahí, un poco más atrás
			for id2: int in h.gente:
				if h.gente[id2].has("p") and (h._loc(h.gente[id2]["p"]) as Vector3).distance_to(h.p) < 1.2:
					h.p -= Vector3(sin(q[1]), 0, cos(q[1])) * 1.3
		h.p.y = h.mu.piso(h.p + Vector3(0, 1.0, 0))
		h.v = Vector3.ZERO
		h.yaw = q[1]


# ------------------------------------------------------------------ lo que cuentan los demás

func ha_pasado(d: Dictionary) -> void:
	var id := int(d["id"])
	var b := int(d["b"])
	var c: CocheSim = h.ca.vivos.get(id)
	match d["q"]:
		"gancho":
			lista().append({"a": id, "b": b, "sa": d["sa"], "sb": d["sb"], "l": d["l"]})
			if c != null:
				Audio.en("gancho", c.pos, 0.9)
			h.pn.avisa("Enganchados. El que tire, despacio al arrancar", Panel_.VERDE, "remolcador", 4.0) if int(d["de"]) == h.yo else null
		"suelta_g":
			for i in range(lista().size() - 1, -1, -1):
				if int(lista()[i]["a"]) == id and int(lista()[i]["b"]) == b:
					lista().remove_at(i)
			if c != null:
				Audio.en("gancho", c.pos, 0.7, 0.8)
				if d.has("roto") and c.pos.distance_to(h.p) < 90.0:
					h.pn.avisa("Se ha partido el cable", Panel_.ROJO, "remolcador")
		"manga":
			var k := "%d:%d" % [id, b]
			if _mangas.has(k):
				(_mangas[k][0] as Node).queue_free()
				_mangas.erase(k)
			if d["si"]:
				var m := Cable.new("manga")
				add_child(m)
				_mangas[k] = [m, id, b]
				if c != null:
					Audio.en("chorro", c.pos, 0.7)
