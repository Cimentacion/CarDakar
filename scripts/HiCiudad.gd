extends Node3D
## MODO HISTORIA: VALDESOL, la ciudad amurallada. Lo que corta las calles y se aparta: a mano, de un golpe con el coche,
## tirando con el cable o, la puerta del norte, a manivela. Lo apartado se guarda en E["apart"] (número → 0..1) y lo ven todos.

const Mo := preload("res://scripts/HiModelos.gd")
const Ca := preload("res://scripts/HiCarrera.gd")
const Cable := preload("res://scripts/HiCable.gd")
const Panel_ := preload("res://scripts/HiPanel.gd")
const Audio := preload("res://scripts/Audio.gd")
const K := 4          # en qué desierto está
## nombre, segundos a mano, hasta dónde se oye, verbo
const DE := {
	"valla": ["Una valla", 1.1, 20.0, "APARTAR"], "contenedor": ["Un contenedor", 2.0, 26.0, "EMPUJAR"], "bidones": ["Unos bidones", 1.6, 28.0, "APARTAR"], "barrera": ["Un bloque de hormigón", 4.2, 24.0, "ARRASTRAR"],
	"palets": ["Un montón de palés", 2.8, 22.0, "DESMONTAR"], "muebles": ["Una barricada de muebles", 3.4, 26.0, "DESMONTAR"], "carros": ["Carros de la compra", 1.6, 30.0, "APARTAR"], "farola": ["Una farola caída", 3.6, 26.0, "ARRASTRAR"],
	"coche": ["Un coche sin ruedas que giren", 5.0, 30.0, "EMPUJAR"], "camion": ["Un camión encajado en la puerta", 0.0, 46.0, ""], "furgon": ["Un furgón cruzado", 0.0, 40.0, ""], "ambulancia": ["Una ambulancia cruzada", 0.0, 40.0, ""], "porton": ["La puerta del norte", 9.0, 260.0, ""]}
const LARGO := 7.5

var h          # Historia.gd
var si := {}          # el sitio, mientras está cargado
var idx := -1
var l: Array = []          # {t, a, b, ya, yb, como, n (nodo), f (lo que se ve, 0..1), v (a qué ritmo se acerca), cajas}
var cerca := {}          # lo que tengo delante
var haciendo := -1          # el que estoy apartando a mano
var _cables := {}
var _t := 0.0
var _manda_t := 0.0
var _son_t := 0.0
var _dentro := false
var _sirena := -1.0


func hecho() -> Dictionary:
	if not h.E.has("apart"):
		h.E["apart"] = {}
	return h.E["apart"]


func _fin(i: int) -> float:
	return float(hecho().get(i, hecho().get(str(i), 0.0)))


func paso(dt: float) -> void:
	_t -= dt
	if _t <= 0.0:
		_t = 0.5
		_monta()
	if si.is_empty():
		cerca = {}
		return
	var z: float = h.p.z - (K - h.mu.base) * h.LZ
	var en: bool = z > 868.0 and z < 2784.0
	if en and not _dentro:
		_dentro = true
		h.pn.titulo("Valdesol", "84.216 habitantes. No hagas ruido")
	elif z < 800.0:
		_dentro = false
	_anda(dt)
	_tira(dt)
	_embiste()
	_mira()
	if _sirena > 0.0:          # mientras suena la alarma, todo lo que quede en el norte viene
		_sirena -= dt
		if fmod(_sirena, 2.0) < dt:
			h.ban.oido(h.mu.de_sitio(si, Vector3(0, 0, 900.0)), 240.0)


## Lo que falta hasta la puerta del norte, por el camino (−1 si no se está dentro)
func salida() -> float:
	if si.is_empty() or not _dentro:
		return -1.0
	var z: float = h.p.z - (K - h.mu.base) * h.LZ
	return (2788.0 - z) * 1.17 if z > 868.0 and z < 2784.0 else -1.0


## ¿Estoy ante el muro del sur, todavía por fuera?
func falta_puerta() -> bool:
	if si.is_empty():
		return false
	var z: float = h.p.z - (K - h.mu.base) * h.LZ
	return z > 760.0 and z < 862.0


func _monta() -> void:
	if not h.mu.sec.has(K):
		si = {}
		l.clear()
		return
	if not si.is_empty() and is_same(si, h.mu.sec[K]["sitios"][idx]):
		return
	var ss: Array = h.mu.sec[K]["sitios"]
	idx = -1
	for i in ss.size():
		if ss[i]["tipo"] == "ciudad":
			idx = i
	if idx < 0:
		return
	si = ss[idx]
	si["din"] = {}
	si["din_c"] = {}
	l.clear()
	var ob: Array = si["mo"]["obst"]
	for i in ob.size():
		var q: Array = ob[i]
		var t := str(q[0])
		var n: Node3D
		var cj: Array = []
		if t == "coche":
			n = h.mu.pecio_suelto(Vector3(q[1], q[2], q[3]), 0.0)
			n.visibility_range_end = 300.0
			cj = [[0.0, 0.72, 0.0, 0.86, 0.72, 2.05, 0.0]]
		else:
			var mo: Dictionary = Mo.obra().get_meta("c_ob_" + t)
			n = Mo.nodo(Mo.malla(mo, _luz(mo, Vector3(q[1], q[2], q[3]))), h.mu._m_casa, h.mu._m_vid)
			n.visibility_range_end = 900.0 if t == "porton" else 320.0
			var c: PackedFloat32Array = mo["cajas"]
			for k in range(0, c.size(), 7):
				cj.append([c[k], c[k + 1], c[k + 2], c[k + 3], c[k + 4], c[k + 5], c[k + 6]])
		h.mu.sec[K]["nodo"].add_child(n)
		l.append({"i": i, "t": t, "a": Vector3(q[1], q[2], q[3]), "b": Vector3(q[5], q[6], q[7]), "ya": float(q[4]), "yb": float(q[8]), "como": str(q[9]), "n": n, "f": _fin(i), "v": 1.6, "cajas": cj})
		_pon(l[-1])


## Con qué sol se pinta: el que llegue ahí de verdad (uno por trasto)
func _luz(mo: Dictionary, p: Vector3) -> PackedByteArray:
	var o: Vector3 = h.mu.de_sitio(si, p + Vector3(0, 1.0, 0))
	var s: Vector3 = (h.mu.luces[K]["sol"] as Vector3).normalized()
	var so := PackedByteArray()
	so.resize((mo["v"] as PackedVector3Array).size() * 4)
	so.fill(225 if h.mu.rayo(o, s, 60.0) > 59.0 else 50)
	return so


static func _gira(v: Vector3, a: float) -> Vector3:
	return Vector3(v.x * cos(a) + v.z * sin(a), v.y, -v.x * sin(a) + v.z * cos(a))


func _postura(q: Dictionary) -> Array:
	var f: float = q["f"]
	f = f * f * (3.0 - 2.0 * f) if q["como"] != "cable" else f
	var p: Vector3 = (q["a"] as Vector3).lerp(q["b"], f)
	if q["t"] != "porton":
		p.y = h.mu.altura(p.x + si["p"].x, p.z + si["p"].z + (K - h.mu.base) * h.LZ) + 0.03
	return [p, lerp_angle(q["ya"], q["yb"], f)]


## Coloca el trasto y sus choques donde toque
func _pon(q: Dictionary) -> void:
	var z := _postura(q)
	var p: Vector3 = z[0]
	var a: float = z[1]
	var n: Node3D = q["n"]
	n.position = p + si["p"]
	n.rotation.y = a
	q["p"] = p
	q["y"] = a
	var c := PackedFloat32Array()
	var r := 0.0
	for b: Array in q["cajas"]:
		var w := p + _gira(Vector3(b[0], b[1], b[2]), a)
		c.append_array([w.x, w.y, w.z, b[3], b[4], b[5], a + float(b[6])])
		r = maxf(r, Vector2(b[0], b[2]).length() + Vector2(b[3], b[5]).length())
	q["r"] = r
	si["din"][q["i"]] = c
	var ce: Dictionary = si["din_c"]
	for k: Vector2i in q.get("ce", []):
		(ce[k] as Array).erase(q["i"])
	var l2: Array = []
	for x in range(floori((p.x - r - 1.0) / 12.0), floori((p.x + r + 1.0) / 12.0) + 1):
		for y in range(floori((p.z - r - 1.0) / 12.0), floori((p.z + r + 1.0) / 12.0) + 1):
			var k := Vector2i(x, y)
			if not ce.has(k):
				ce[k] = []
			ce[k].append(q["i"])
			l2.append(k)
	q["ce"] = l2


func _anda(dt: float) -> void:
	for q: Dictionary in l:
		var fin := _fin(q["i"])
		if q["i"] == haciendo and not h._hace_f.is_null():
			fin = clampf(h._hace_t / h._hace_d, 0.0, 1.0)
			q["f"] = fin
			_pon(q)
			continue
		if absf(float(q["f"]) - fin) < 0.0005:
			continue
		q["f"] = move_toward(q["f"], fin, dt * float(q["v"]))
		_pon(q)
	if haciendo >= 0 and h._hace_f.is_null():
		haciendo = -1


## A qué distancia queda un punto (del sitio) de las cajas de un trasto
func _lejos(q: Dictionary, a: Vector3) -> float:
	var me := INF
	var c: PackedFloat32Array = si["din"][q["i"]]
	for k in range(0, c.size(), 7):
		var d := _gira(Vector3(a.x - c[k], 0, a.z - c[k + 2]), -c[k + 6])
		me = minf(me, Vector2(maxf(0.0, absf(d.x) - c[k + 3]), maxf(0.0, absf(d.z) - c[k + 5])).length())
	return me


func _mira() -> void:
	cerca = {}
	if not h.a_pie() or haciendo >= 0:
		return
	var a: Vector3 = h.mu.a_sitio(si, h.p)
	var f := Vector3(sin(h.yaw), 0, cos(h.yaw))
	var me := 1.5
	for q: Dictionary in l:
		if _fin(q["i"]) >= 1.0 or absf((q["p"] as Vector3).x - a.x) > 16.0 or absf((q["p"] as Vector3).z - a.z) > 16.0 or absf((q["p"] as Vector3).y - a.y) > 2.0:
			continue
		var d := _lejos(q, a)
		if d < me and (_lejos(q, a + f * 0.8) < d - 0.25 or d < 0.2):
			me = d
			cerca = q


## Lo que se puede hacer con lo que hay delante (para el letrero del centro)
func texto() -> Dictionary:
	if cerca.is_empty():
		return {}
	var q := cerca
	var de: Array = DE[q["t"]]
	match q["como"]:
		"cable":
			if tiros().has(q["i"]):
				return {"t": de[0], "s": "Tiene el cable puesto. Súbete y tira de él", "acc": [["E", "SOLTAR"]], "f": func(): h._pide({"q": "cabo", "n": q["i"], "c": -1})}
			if h.ex.en_mano >= 0:
				return {"t": de[0], "s": "Engancharle el cable", "acc": [["E", "ENGANCHAR"]], "f": _engancha.bind(q)}
			return {"t": de[0], "s": "A mano no se mueve. Con el cable del coche, tirando hacia atrás, sí", "acc": [], "f": func(): pass}
		"manivela":
			return {"t": de[0], "s": "Cerrada a cal y canto. La manivela está en la caseta, a la izquierda", "acc": [], "f": func(): pass}
	return {"t": de[0], "s": "Hace ruido" if float(de[2]) > 25.0 else "Con cuidado, que no suene", "acc": [["E", de[3]]], "f": _a_mano.bind(q)}


func manivela() -> Dictionary:
	for q: Dictionary in l:
		if q["t"] == "porton":
			if _fin(q["i"]) >= 1.0:
				return {"t": "La manivela", "s": "La puerta está abierta", "acc": [], "f": func(): pass}
			return {"t": "La manivela de la puerta", "s": "Al abrirse salta la alarma. Ten el coche cerca y el motor en marcha", "acc": [["E", "GIRAR"]], "f": _a_mano.bind(q)}
	return {}


func _a_mano(q: Dictionary) -> void:
	if h.Y["mano"] != "":
		h.pn.avisa("Suelta primero lo que llevas en brazos", Panel_.ROJO)
		return
	var de: Array = DE[q["t"]]
	haciendo = int(q["i"])
	var t := float(de[1]) * (0.6 if h._al_lado(4.0, 4.0).size() > 0 and q["t"] == "coche" else 1.0)
	h._pide({"q": "aparta", "n": q["i"], "f": 0.0, "p": "manivela" if q["t"] == "porton" else "mano"})
	h._empieza_a("apartar", t, func(): h._pide({"q": "aparta", "n": q["i"], "f": 1.0}), "")


# ------------------------------------------------------------------ con el cable

func tiros() -> Dictionary:
	if not h.E.has("tiros"):
		h.E["tiros"] = {}
	return h.E["tiros"]


func _engancha(q: Dictionary) -> void:
	h._pide({"q": "cabo", "n": q["i"], "c": h.ex.en_mano, "s": h.ex.punta})
	h.ex.en_mano = -1


## La argolla del trasto: la punta que mira al coche
func _argolla(q: Dictionary, desde: Vector3) -> Vector3:
	var c: Array = q["cajas"][0]
	var me := INF
	var o := Vector3.ZERO
	for s: float in [1.0, -1.0]:
		var w: Vector3 = h.mu.de_sitio(si, (q["p"] as Vector3) + _gira(Vector3(0, 0.55, (float(c[5]) + 0.05) * s), q["y"]))
		if w.distance_to(desde) < me:
			me = w.distance_to(desde)
			o = w
	return o


func _tira(dt: float) -> void:
	_manda_t -= dt
	_son_t -= dt
	var hay := {}
	for n in tiros().keys():
		var q: Dictionary = l[int(n)] if int(n) < l.size() else {}
		var c: CocheSim = h.ca.vivos.get(int(tiros()[n][0]))
		if q.is_empty() or c == null or _fin(int(n)) >= 1.0:
			if not q.is_empty() and _fin(int(n)) >= 1.0 and h.rol != "cliente":
				h._pide({"q": "cabo", "n": int(n), "c": -1})
			continue
		var pa: Vector3 = Ca.argolla(c, float(tiros()[n][1]))
		var pb := _argolla(q, pa)
		var d := pb - pa
		var m := Vector2(d.x, d.z).length()
		var es := m - LARGO
		hay[n] = true
		if not _cables.has(n):
			_cables[n] = Cable.new("cable")
			add_child(_cables[n])
		_cables[n].largo = LARGO
		_cables[n].pon(pa, pb, h.mu.altura((pa.x + pb.x) * 0.5, (pa.z + pb.z) * 0.5), clampf(es + 0.3, 0.0, 1.0), dt)
		if c.remoto or es < -0.1:
			continue
		var u := Vector3(d.x, 0, d.z) / maxf(m, 0.1)
		if es > 5.0:
			h._pide({"q": "cabo", "n": int(n), "c": -1, "roto": true})
			continue
		var f := float(q["f"])
		if (c.gas > 0.1 or c.freno > 0.1 and c.vf < 0.3) and es > -0.1:          # el coche tira: el trasto viene detrás, a paso de burra
			var va: Vector3 = (q["b"] as Vector3) - (q["a"] as Vector3)
			var la := maxf(1.0, Vector2(va.x, va.z).length())
			if (-u).dot(Vector3(va.x, 0, va.z) / la) > 0.25:
				f = minf(1.0, f + dt * clampf(0.8 + es * 2.4, 0.0, 2.6) / la)
				if _son_t <= 0.0:
					_son_t = 1.5
					Audio.en("arrastra", pb, 0.8, randf_range(0.75, 0.9), 70.0)
					h.ban.oido(pb, 40.0)
				if randf() < dt * 14.0:
					h.arm.nube(pb - Vector3(0, 0.5, 0), Color(0.62, 0.52, 0.40, 0.4), -u * 1.5, 0.7, 1)
			elif _son_t <= 0.0:
				_son_t = 2.5
				h.pn.avisa("Así no sale: tira hacia el otro lado", Panel_.ROJO, "remolcador")
		if f != float(q["f"]):
			q["f"] = f
			_pon(q)
			hecho()[int(n)] = f
			if _manda_t <= 0.0 or f >= 1.0:
				_manda_t = 0.3
				h._pide({"q": "aparta", "n": int(n), "f": f})
		if es > 0.0:          # y a él lo frena
			var dv := maxf(0.0, -(c.vel.dot(u))) * 0.4 + minf(3.0, es * 3.0) * 0.3
			h.ca._tiron(c, u * dv, u, float(tiros()[n][1]), dt)
			h.ca.tenso[c.id] = clampf(es + 0.4, 0.1, 1.0)
	for n in _cables.keys():
		if not hay.has(n):
			_cables[n].queue_free()
			_cables.erase(n)


# ------------------------------------------------------------------ por las bravas

func _embiste() -> void:
	for c: CocheSim in h.ca.coches:
		if c.remoto or absf(c.vf) < 3.2:
			continue
		var s := signf(c.vf)
		var a: Vector3 = h.mu.a_sitio(si, c.pos + c.adelante() * s * (c.semi + 0.35 + absf(c.vf) * 0.10))
		for n: int in (si["din_c"].get(Vector2i(floori(a.x / 12.0), floori(a.z / 12.0)), []) as Array).duplicate():
			var q: Dictionary = l[n]
			if _fin(n) >= 1.0 or h._pend.has("ap%d" % n) or q["como"] in ["cable", "manivela"] or (q["como"] == "mano" and (not q["t"] in ["valla", "contenedor"] or absf(c.vf) < 6.0)):
				continue
			if _lejos(q, a) > 0.9 + c.radio_c * 0.5 or absf((q["p"] as Vector3).y - a.y) > 2.0:
				continue
			h._pend["ap%d" % n] = 1.5
			h._pide({"q": "aparta", "n": n, "f": 1.0, "p": "golpe"})
			c.vel *= 0.62 if q["como"] == "golpe" else 0.45
			c.vf = c.vel.dot(c.adelante())
			if q["como"] != "golpe":
				h._pide({"q": "abolla", "id": c.id, "f": 0.05, "p": h.ban._lis(h._abs(c.pos + c.adelante() * s * c.semi + Vector3(0, 0.6, 0)))})


## Ha pasado en la partida (lo ven todos)
func ha_pasado(d: Dictionary) -> void:
	var n := int(d["n"])
	if d["q"] == "cabo":
		if int(d["c"]) < 0:
			tiros().erase(n)
			if d.get("roto", false):
				h.pn.avisa("El cable ha saltado", Panel_.ROJO, "remolcador")
				Audio.ui("gancho", 0.5)
		else:
			tiros()[n] = [int(d["c"]), float(d["s"])]
			Audio.ui("gancho", 0.7)
			if int(d["de"]) == int(h.yo):
				h.pn.avisa("Ahora súbete y tira despacio, alejándote", Panel_.AMBAR, "remolcador", 5.0)
		return
	hecho()[n] = maxf(_fin(n), float(d["f"]))
	if si.is_empty() or n >= l.size():
		return
	var q: Dictionary = l[n]
	var o: Vector3 = h.mu.de_sitio(si, q["p"]) + Vector3(0, 0.6, 0)
	var r := float(DE[q["t"]][2])
	match str(d.get("p", "")):
		"mano":
			Audio.en("arrastra", o, 0.55, randf_range(0.95, 1.2), 45.0)
			h.ban.oido(o, r)
		"manivela":
			Audio.en("porton", o, 1.0, 1.0, 160.0)
			Audio.en("alarma", o + Vector3(0, 6, 0), 1.0, 1.0, 400.0)
			_sirena = 24.0
			h.pn.titulo("¡La alarma!", "Vienen todos. En cuanto quepa el coche, sal")
		"golpe":
			q["v"] = 2.6
			Audio.en("golpe%d" % (1 + randi() % 3), o, 1.0, randf_range(0.9, 1.1), 70.0)
			h.ban.oido(o, r + 14.0)
			for i in 5:
				h.arm.nube(o + Vector3(randf_range(-1, 1), randf_range(-0.4, 0.3), randf_range(-1, 1)), Color(0.66, 0.56, 0.44, 0.5), Vector3(0, 0.5, 0), 0.9, 1)
		_:
			if float(d["f"]) >= 1.0 and q["como"] == "mano":
				Audio.en("golpe2", o, 0.35, 0.8, 40.0)


## Una partida de antes de que existiera la ciudad: lo que se había cogido en ese desierto ya no vale, y lo que quedó allí se recoloca
static func estrena(e: Dictionary, lz: float) -> void:
	if e.has("ciudad"):
		return
	e["ciudad"] = 1
	for c: String in ["tomado", "tanque", "vendido", "ban"]:
		for k in (e.get(c, {}) as Dictionary).keys():
			if str(k).begins_with("4:"):
				e[c].erase(k)
	var n := 0
	for vh: Dictionary in (e["coches"] as Dictionary).values():
		if vh.has("sitio") and int(vh["sitio"][0]) == K:
			vh["sitio"][1] = [0, 2, 3][n % 3]
			n += 1
		if vh.has("p") and float(vh["p"][2]) > K * lz + 200.0 and float(vh["p"][2]) < (K + 1) * lz - 200.0:
			vh["p"] = [6.0 + 3.6 * (n % 4), 1.0, K * lz + 70.0 + 7.0 * (n / 4)]
			n += 1
	for y: Dictionary in (e["gente"] as Dictionary).values():
		var p: Array = y.get("p", [0.0, 0.0, 0.0])
		if float(p[2]) > K * lz + 200.0 and float(p[2]) < (K + 1) * lz - 200.0:
			y["p"] = [2.0, 0.5, K * lz + 62.0]
	for q: Array in (e["suelo"] as Dictionary).values():
		if float(q[3]) > K * lz + 200.0 and float(q[3]) < (K + 1) * lz - 200.0:
			q[1] = -3.0 - float(n % 6)
			q[2] = 0.05
			q[3] = K * lz + 62.0 + float(n / 6)
			n += 1
