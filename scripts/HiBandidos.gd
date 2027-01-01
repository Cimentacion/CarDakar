extends Node3D
## MODO HISTORIA: los bandidos. Hay campamentos en algunas paradas; se te echan encima y, con el coche, se atropellan.
## Cada campamento lo mueve el aparato del jugador más cercano (el de número más bajo si hay varios) y los demás lo copian.

const Tipo := preload("res://scripts/HiTipo.gd")
const Panel_ := preload("res://scripts/HiPanel.gd")
const Audio := preload("res://scripts/Audio.gd")
const Hd := preload("res://scripts/HiDatos.gd")
const LZ := 4096.0
const DONDE := ["fuerte", "contenedores", "mina", "bunker", "ruina", "silo", "vuelco", "estacion", "avion", "caravana", "desguace", "petroleo", "barco", "radar", "feria", "descarrilado"]
const VIVE := 250.0          # a esta distancia se despiertan
const VE := 58.0
const CORREA := 105.0          # lo más que se alejan de su sitio
const MODOS := ["anda", "ataca", "apunta", "aire"]

var h          # Historia.gd
var mu
var _grupos := {}          # "sector:sitio" → {l: [...], o, listo}
var _mats := {}
var _caen: Array = []          # los que van por los aires: {n, p, v, g, t, r}
var _balas: Array = []          # [nodo, segundos]
var _nuevo_t := 0.0
var _mira_t := 0.0
var _avisado := {}
var quedan := 0          # los que quedan por aquí (para el letrero)
var dano := 0.0          # lo que llevo recibido (0..1); se pasa solo
var _dano_t := 0.0
var _semilla := -1
var _sitios := {}          # "k:i" → cuántos


func _ready() -> void:
	mu = h.mu
	mu.corre_origen.connect(func(k): _corre(Vector3(0, 0, -k * LZ)))


func _corre(d: Vector3) -> void:
	for g: Dictionary in _grupos.values():
		g["o"] += d
		for b: Dictionary in g["l"]:
			b["p"] += d
			b["casa"] += d
			b["red"] += d
			if b["n"] != null:
				(b["n"] as Node3D).position += d
	for c: Dictionary in _caen:
		c["p"] += d


## Cuántos bandidos tiene cada parada (0 = ninguno). Sale siempre lo mismo con la misma partida
func hay(k: int, i: int) -> int:
	if _semilla != int(h.E["semilla"]):
		_semilla = int(h.E["semilla"])
		_sitios.clear()
		for q in h.plan.size():
			var l: Array = []
			for s in h.plan[q]["sitios"].size():
				if h.plan[q]["sitios"][s][0] in DONDE:
					l.append(s)
			var rng := RandomNumberGenerator.new()
			rng.seed = hash([_semilla, q, "ban"])
			var n := 0
			while q > 0 and not l.is_empty() and n < (1 if q < 3 else 2):
				var s: int = l[rng.randi() % l.size()]
				l.erase(s)
				_sitios["%d:%d" % [q, s]] = 3 + q / 4 + rng.randi() % 2
				n += 1
	return int(_sitios.get("%d:%d" % [k, i], 0))


## Los que quedan vivos en un campamento
func vivos_en(k: int, i: int) -> int:
	var n := _cuantos(k, i)
	var m := int(_muertos().get("%d:%d" % [k, i], 0))
	var o := 0
	for q in n:
		o += int(not m & (1 << q))
	return o


func _cuantos(k: int, i: int) -> int:
	var n := hay(k, i)
	return mini(9, n + (clampi(int(h.E.get("njug", 1)), 1, 4) - 1) * 2) if n > 0 else 0


func _muertos() -> Dictionary:
	if not h.E.has("ban"):
		h.E["ban"] = {}
	return h.E["ban"]


# ------------------------------------------------------------------ cada fotograma

func paso(dt: float) -> void:
	if h._prueba.has("sinban"):   # TODO-TESTEO
		return
	_mira_t -= dt
	if _mira_t <= 0.0:
		_mira_t = 0.4
		_despierta()
	_nuevo_t -= dt
	quedan = 0
	for gid: String in _grupos:
		var g: Dictionary = _grupos[gid]
		var mio := _manda(g["o"]) == int(h.yo)
		var n := 0
		for b: Dictionary in g["l"]:
			if b["muerto"]:
				continue
			n += 1
			if mio:
				_piensa(g, b, dt)
			else:
				b["p"] = (b["p"] as Vector3).lerp(b["red"], 1.0 - exp(-9.0 * dt))
				b["yaw"] = lerp_angle(b["yaw"], b["ryaw"], 1.0 - exp(-10.0 * dt))
			_viste(b, dt)
		if n > 0 and (g["o"] as Vector3).distance_to(h.p) < 130.0:
			quedan += n
			if not _avisado.has(gid) and g.get("alerta", false):
				_avisado[gid] = true
				h.pn.titulo("Bandidos", "Atropéllalos con el coche" if not h.a_pie() else "¡Al coche!")
				Audio.ui("sirena", 0.35)
	_atropella()
	_cae(dt)
	for q: Array in _balas:
		q[1] -= dt
		if q[1] <= 0.0:
			(q[0] as Node).queue_free()
	_balas = _balas.filter(func(q): return q[1] > 0.0)
	_dano_t -= dt
	if _dano_t <= 0.0:
		dano = maxf(0.0, dano - dt * 0.14)


## ¿Qué aparato mueve lo que hay en este punto? El del jugador de número más bajo que ande cerca
func _manda(o: Vector3) -> int:
	var me := 1 << 40
	if o.distance_to(h.p) < VIVE + 40.0:
		me = int(h.yo)
	for id: int in h.gente:
		var q: Dictionary = h.gente[id]
		if q.has("p") and id < me and (h._loc(q["p"]) as Vector3).distance_to(o) < VIVE + 40.0:
			me = id
	return me


func _despierta() -> void:
	var k0: int = h._k_de(h.p)
	for k in [k0 - 1, k0, k0 + 1]:
		if not mu.sec.has(k):
			continue
		var l: Array = mu.sec[k]["sitios"]
		for i in l.size():
			var gid := "%d:%d" % [k, i]
			var n := _cuantos(k, i)
			if n == 0 or _grupos.has(gid) and _grupos[gid]["l"].size() >= n:
				continue
			var o: Vector3 = mu.de_sitio(l[i], Vector3.ZERO)
			if o.distance_to(h.p) > VIVE or vivos_en(k, i) == 0:
				continue
			_monta(gid, l[i], o, n, k)
	for gid: String in _grupos.keys():
		var g: Dictionary = _grupos[gid]
		if (g["o"] as Vector3).distance_to(h.p) > VIVE + 70.0 or not mu.sec.has(int(gid.get_slice(":", 0))):
			for b: Dictionary in g["l"]:
				if b["n"] != null:
					(b["n"] as Node).queue_free()
			_grupos.erase(gid)


func _monta(gid: String, si: Dictionary, o: Vector3, n: int, k: int) -> void:
	if not _grupos.has(gid):
		_grupos[gid] = {"l": [], "o": o, "R": float(si["R"]), "k": k}
	var g: Dictionary = _grupos[gid]
	var m := int(_muertos().get(gid, 0))
	for q in range(g["l"].size(), n):
		var w := o
		for a in 30:          # en claro, fuera de los muros y no encima del camino
			var an := q * 2.4 + a * 1.13 + float(hash(gid) % 100)
			var r := float(si["R"]) * (0.45 + 0.5 * fmod(q * 0.37 + a * 0.19, 1.0))
			w = mu.de_sitio(si, Vector3(sin(an) * r, 0, cos(an) * r))
			w.y = mu.altura(w.x, w.z)
			var z: Vector3 = mu.aparta(w, 0.7, w.y + 0.3, w.y + 1.6)
			if Vector2(z.x - w.x, z.z - w.z).length() < 0.02 and absf(w.y - o.y) < 2.5 and mu._estorba(w + Vector3(0, 0.4, 0), 0.6).x > 0.0:
				break
		var t := "tirador" if k >= 2 and q % 3 == 2 else "bandido"
		g["l"].append({"i": q, "t": t, "p": w, "casa": w, "yaw": q * 1.9, "red": w, "ryaw": q * 1.9, "v": 0.0, "modo": "anda", "golpe": 0.0, "n": null, "muerto": m & (1 << q) != 0, "est": "quieto", "s": randf() * 3.0, "dado": false, "vy": 0.0, "mira": 0.0, "listo": 0.0, "va": w, "aparta": 0.0, "lado": 1.0})


const TINTES := [Color(1.3, 1.3, 1.3), Color(1.7, 1.15, 0.88), Color(1.0, 1.28, 1.55), Color(1.55, 1.42, 1.0)]

func _mat(t: String, n: int) -> ShaderMaterial:
	var q := "%s%d" % [t, n]
	if not _mats.has(q):
		_mats[q] = Tipo.piel(t, TINTES[n])
		mu._todos.append(_mats[q])
		mu._luz_k = -1.0
	return _mats[q]


func _viste(b: Dictionary, dt: float) -> void:
	var d := (b["p"] as Vector3).distance_to(h.cam.global_position)
	if b["n"] == null:
		if d < 190.0 and _nuevo_t <= 0.0:
			_nuevo_t = 0.05
			var t := Tipo.new()
			add_child(t)
			t.montar(null, null, b["t"], _mat(b["t"], int(b["i"]) % 4))
			t.empuna("tubo" if b["t"] == "bandido" else "rifle", mu._m_suelto)
			t.scale = Vector3.ONE * (0.97 + 0.09 * fmod(int(b["i"]) * 0.61, 1.0))
			b["n"] = t
		else:
			return
	var n: Node3D = b["n"]
	n.visible = d < 210.0
	n.position = b["p"]
	n.rotation.y = b["yaw"]
	if not n.visible:
		return
	n.vel = b["v"]
	n.modo = b["modo"]
	n.golpe = b["golpe"]
	n.mira = b["mira"]
	b["cuadro"] = float(b.get("cuadro", 0.0)) + dt
	if d < 45.0 or float(b["cuadro"]) > 0.045:          # de lejos, menos veces
		n.postura(b["cuadro"])
		b["cuadro"] = 0.0


# ------------------------------------------------------------------ lo que hacen

## A quién tienen más cerca: [posición, id del jugador, coche o −1, velocidad del coche]
func _presa(p: Vector3) -> Array:
	var o: Array = [Vector3.ZERO, -1, -1, 0.0]
	var me := INF
	var l: Array = [[h.p, int(h.yo), h.coche]]
	for id: int in h.gente:
		if h.gente[id].has("p"):
			l.append([h._loc(h.gente[id]["p"]), id, int(h.gente[id].get("coche", -1))])
	for q: Array in l:
		var d := p.distance_to(q[0])
		if q[2] < 0:
			d *= 0.8          # mejor el que va a pie
		if d < me:
			me = d
			var c: CocheSim = h.ca.vivos.get(q[2])
			o = [q[0], q[1], q[2], c.vel.length() if c != null else 0.0]
	return o


func _piensa(g: Dictionary, b: Dictionary, dt: float) -> void:
	var p: Vector3 = b["p"]
	var pr := _presa(p)
	var d: Vector3 = pr[0] - p
	var m := Vector2(d.x, d.z).length()
	var lejos := p.distance_to(b["casa"])
	b["s"] = float(b["s"]) - dt
	b["listo"] = maxf(0.0, float(b["listo"]) - dt)
	b["aparta"] = maxf(0.0, float(b["aparta"]) - dt)
	var quiere := 0.0          # a qué velocidad
	var hacia: float = b["yaw"]
	match b["est"]:
		"quieto":
			b["modo"] = "anda"
			if float(b["s"]) <= 0.0:          # da unos pasos por su sitio
				b["s"] = randf_range(2.0, 6.0)
				var a := randf() * TAU
				b["va"] = (b["casa"] as Vector3) + Vector3(sin(a), 0, cos(a)) * randf_range(0.5, 5.0)
			var w: Vector3 = (b["va"] as Vector3) - p
			w.y = 0.0
			if w.length() > 0.5:
				hacia = atan2(w.x, w.z)
				quiere = 1.1
			if m < VE * (1.35 if pr[3] > 9.0 else 1.0) and (pr[0] as Vector3).distance_to(b["casa"]) < CORREA:
				b["est"] = "va"
				g["alerta"] = true
				for q: Dictionary in g["l"]:          # y avisa a los suyos
					if q["est"] == "quieto" and (q["p"] as Vector3).distance_to(p) < 45.0:
						q["est"] = "va"
		"va":
			b["modo"] = "anda"
			hacia = atan2(d.x, d.z)
			if (pr[0] as Vector3).distance_to(b["casa"]) > CORREA + 15.0 or lejos > CORREA or m > VE * 2.0:
				b["est"] = "vuelve"
			elif b["t"] == "tirador":
				quiere = 3.6 if m > 34.0 else (-1.6 if m < 11.0 else 0.0)
				if m <= 38.0 and float(b["listo"]) <= 0.0:
					b["est"] = "apunta"
					b["s"] = randf_range(1.0, 1.7)
			else:
				var al := 1.5
				if pr[2] >= 0:
					var c: CocheSim = h.ca.vivos.get(pr[2])
					if c != null:
						m = maxf(0.2, float(h._al_coche(c, p)[0]))
						al = 0.9
				quiere = 5.0 if m > al else 0.0
				if m <= al + 0.25 and float(b["listo"]) <= 0.0 and pr[3] < 5.0:
					b["est"] = "pega"
					b["golpe"] = 0.0
					b["dado"] = false
			# un coche lanzado encima: algunos se tiran a un lado
			if pr[2] >= 0 and pr[3] > 8.0 and m < 11.0 and int(b["i"]) % 3 == 1 and float(b["aparta"]) <= 0.0 and randf() < dt * 1.4:
				b["aparta"] = 0.7
				b["lado"] = 1.0 if randf() < 0.5 else -1.0
			if float(b["aparta"]) > 0.0:
				hacia += PI * 0.5 * float(b["lado"])
				quiere = 5.6
			elif m < 12.0:
				b["rodea"] = 0
		"pega":
			b["modo"] = "ataca"
			hacia = atan2(d.x, d.z)
			b["golpe"] = float(b["golpe"]) + dt / 0.95
			if float(b["golpe"]) > 0.66 and not b["dado"]:
				b["dado"] = true
				_garrotazo(b, pr)
			if float(b["golpe"]) >= 1.0:
				b["est"] = "va"
				b["listo"] = randf_range(0.35, 0.9)
		"apunta":
			b["modo"] = "apunta"
			hacia = atan2(d.x, d.z)
			b["mira"] = atan2(d.y, m)
			if float(b["s"]) <= 0.0:
				_dispara(b, pr, m)
				b["est"] = "va" if m > 40.0 or m < 9.0 or randf() < 0.25 else "apunta"
				b["s"] = randf_range(1.7, 2.8)
				b["listo"] = 0.6
			if (pr[0] as Vector3).distance_to(b["casa"]) > CORREA + 15.0:
				b["est"] = "vuelve"
		"vuelve":
			b["modo"] = "anda"
			var w: Vector3 = (b["casa"] as Vector3) - p
			hacia = atan2(w.x, w.z)
			quiere = 2.4
			if float(b["aparta"]) > 0.0:
				hacia += PI * 0.5 * float(b["lado"])
			if Vector2(w.x, w.z).length() < 2.0:
				b["est"] = "quieto"
			elif m < VE * 0.6 and lejos < CORREA * 0.8:
				b["est"] = "va"
	b["yaw"] = lerp_angle(b["yaw"], hacia, 1.0 - exp(-9.0 * dt))
	b["v"] = move_toward(b["v"], quiere, 14.0 * dt)
	var f := Vector3(sin(b["yaw"]), 0, cos(b["yaw"])) * float(b["v"])
	for q: Dictionary in g["l"]:          # que no se amontonen
		if q["i"] != b["i"] and not q["muerto"]:
			var w: Vector3 = p - (q["p"] as Vector3)
			w.y = 0.0
			var e := w.length()
			if e < 0.95 and e > 0.01:
				f += w / e * (0.95 - e) * 5.0
	var antes := p
	if f.length_squared() > 0.0001:
		p += f * dt
		var z: Vector3 = mu.aparta(p, 0.36, p.y + 0.44, p.y + 1.6)
		p.x = z.x
		p.z = z.z
		var es: Vector3 = mu._estorba(p + Vector3(0, 0.4, 0), 0.34)
		if es.x < 0.0:
			p.x -= es.y * es.x
			p.z -= es.z * es.x
	if quiere > 1.0:          # ¿me he topado con algo? lo rodeo
		b["topa"] = clampf(float(b.get("topa", 0.0)) + (dt if Vector2(p.x - antes.x, p.z - antes.z).length() < absf(float(b["v"])) * dt * 0.45 else -dt * 2.0), 0.0, 1.0)
		if float(b["topa"]) > 0.35 and float(b["aparta"]) <= 0.0:
			b["topa"] = 0.0
			b["rodea"] = int(b.get("rodea", 0)) + 1
			b["aparta"] = minf(4.0, 0.9 + 0.5 * int(b["rodea"]))
			b["lado"] = -float(b["lado"]) if int(b["rodea"]) % 2 == 0 else float(b["lado"])
	var s: float = mu.piso(p, 0.5)
	p.y = lerpf(p.y, s, 1.0 - exp(-16.0 * dt)) if absf(p.y - s) < 1.5 else s
	b["p"] = p
	b["red"] = p
	b["ryaw"] = b["yaw"]


func _garrotazo(b: Dictionary, pr: Array) -> void:
	var p: Vector3 = b["p"]
	if pr[2] >= 0:
		var c: CocheSim = h.ca.vivos.get(pr[2])
		if c != null and float(h._al_coche(c, p)[0]) < 1.6:
			h._pide({"q": "abolla", "id": pr[2], "f": 0.16, "p": _lis(h._abs(p + Vector3(0, 1.0, 0)))})
	elif p.distance_to(pr[0]) < 2.1:
		h._pide({"q": "zurra", "a": pr[1], "n": 0.21, "d": _lis((pr[0] - p).normalized())})
	else:
		Audio.en("golpe2", p, 0.3, 1.3)


func _dispara(b: Dictionary, pr: Array, m: float) -> void:
	var p: Vector3 = b["p"]
	var o := p + Vector3(sin(b["yaw"]), 0, cos(b["yaw"])) * 0.95 + Vector3(0, 1.44, 0)
	var f: Vector3 = pr[0] + Vector3(0, 1.0, 0)
	var acierta := randf() < clampf(0.78 - m * 0.011 - pr[3] * 0.018, 0.10, 0.75)
	if not mu.sitio(p, 0.0).is_empty() or not mu.sitio(pr[0], 0.0).is_empty():          # los muros paran las balas
		for i in 14:
			var w := o.lerp(f, (i + 1) / 15.0)
			var z: Vector3 = mu.aparta(w, 0.05, w.y - 0.05, w.y + 0.05)
			if Vector2(z.x - w.x, z.z - w.z).length() > 0.001:
				acierta = false
				f = w
				break
	for i in 9:          # y las lomas también
		var w := o.lerp(f, (i + 1) / 10.0)
		if mu.altura(w.x, w.z) > w.y:
			acierta = false
			f = w
			break
	if not acierta:
		f += Vector3(randf_range(-1.6, 1.6), randf_range(-0.8, 1.6), randf_range(-1.6, 1.6))
	h._pide({"q": "tiro", "o": _lis(h._abs(o)), "f": _lis(h._abs(f))})
	if acierta:
		if pr[2] >= 0:
			h._pide({"q": "abolla", "id": pr[2], "f": 0.11, "p": _lis(h._abs(f))})
		else:
			h._pide({"q": "zurra", "a": pr[1], "n": 0.18, "d": _lis((f - o).normalized()), "bala": true})


static func _lis(v: Vector3) -> Array:
	return [v.x, v.y, v.z]


# ------------------------------------------------------------------ atropellar

func _atropella() -> void:
	for c: CocheSim in h.ca.coches:
		if c.remoto:
			continue
		var v := Vector3(c.vel.x, 0, c.vel.z)
		if v.length() < 3.4:
			continue
		for gid: String in _grupos:
			var g: Dictionary = _grupos[gid]
			if (g["o"] as Vector3).distance_to(c.pos) > 190.0:
				continue
			for b: Dictionary in g["l"]:
				var p: Vector3 = b["p"]
				if b["muerto"] or p.distance_squared_to(c.pos) > 90.0 or p.y > c.pos.y + c.alto_total + 0.4 or p.y < c.pos.y - 1.9:
					continue
				var q: Array = h._al_coche(c, p + v.normalized() * -0.15)
				if float(q[0]) > 0.30:
					continue
				b["muerto"] = true          # aquí ya está hecho; a los demás se les cuenta
				h._pide({"q": "atropella", "g": gid, "i": b["i"], "v": _lis(v + (q[1] as Vector3) * 1.5), "p": _lis(h._abs(p))})
				c.vel.x *= 0.955
				c.vel.z *= 0.955
				c.vf *= 0.955
				c.golpe = maxf(c.golpe, 0.35)


## Los que salen volando
func _cae(dt: float) -> void:
	for c: Dictionary in _caen:
		c["t"] += dt
		var n: Node3D = c["n"]
		if c["fin"] < 0.0:
			c["v"].y -= 15.0 * dt
			c["p"] += c["v"] * dt
			var s: float = mu.piso(c["p"] + Vector3(0, 0.3, 0), 0.4)
			c["r"] += float(c["w"]) * dt
			if c["p"].y <= s + 0.18 and c["v"].y < 0.0:
				c["p"].y = s + 0.18
				if c["v"].y < -3.5:
					Audio.en("golpe1", c["p"], 0.45, 0.8)
					h.ca._saltar_trozos(c["p"], Vector3(0, 2.5, 0), 4, mu.color_polvo())
				c["v"] = Vector3(c["v"].x * 0.55, -float(c["v"].y) * 0.28, c["v"].z * 0.55)
				c["w"] *= 0.5
				if c["v"].length() < 1.6:
					c["fin"] = 0.0
					n.modo = "muerto"
		else:
			c["fin"] += dt
			var k := 1.0 - exp(-7.0 * dt)
			c["r"] = lerp_angle(c["r"], (PI * 0.5 if sin(c["r"]) >= 0.0 else -PI * 0.5), k)          # tumbado, de espaldas o de bruces
			if c["fin"] > 7.0:          # la arena se lo va comiendo
				c["p"].y -= dt * 0.16
		var b := Basis(Vector3.UP, c["g"]) * Basis(Vector3.RIGHT, c["r"])
		n.transform = Transform3D(b, c["p"] + b * Vector3(0, -0.95, 0) + Vector3(0, 0.0, 0))
		if c["t"] < 9.0:
			n.postura(dt)
		if c["fin"] > 10.5:
			n.queue_free()
			c["t"] = -1.0
	_caen = _caen.filter(func(c): return c["t"] >= 0.0)


## Ha pasado esto (en todos los aparatos)
func ha_pasado(d: Dictionary) -> void:
	var mio: bool = int(d["de"]) == int(h.yo)
	match d["q"]:
		"atropella":
			var gid: String = d["g"]
			var i := int(d["i"])
			if int(_muertos().get(gid, 0)) & (1 << i) and d.get("rep", false):
				return
			_muertos()[gid] = int(_muertos().get(gid, 0)) | (1 << i)
			var p: Vector3 = h._loc(Vector3(d["p"][0], d["p"][1], d["p"][2]))
			var v := Vector3(d["v"][0], 0, d["v"][2])
			if _grupos.has(gid):
				for b: Dictionary in _grupos[gid]["l"]:
					if int(b["i"]) != i:
						continue
					b["muerto"] = true
					if b["n"] != null:
						var n: Node3D = b["n"]
						b["n"] = null
						n.modo = "cae"
						if n.arma != null:
							n.arma.visible = false
						n.so.visible = false
						var u := v.length()
						_caen.append({"n": n, "p": p + Vector3(0, 0.95, 0), "v": v * 1.12 + Vector3(v.z, 0, -v.x).normalized() * (1.0 if (i + int(u)) % 2 == 0 else -1.0) * randf_range(1.8, 4.0) + Vector3(0, minf(12.0, 4.4 + u * 0.32), 0), "g": atan2(v.x, v.z), "r": 0.0, "w": -(3.0 + u * 0.35), "t": 0.0, "fin": -1.0})
			Audio.en("golpe3", p, 0.95)
			Audio.en("choque", p, 0.4, 1.4)
			h.ca._saltar_trozos(p + Vector3(0, 1.0, 0), v * 0.5 + Vector3(0, 4.0, 0), 7, Color(0.42, 0.33, 0.24))
			if mio:
				_premio(gid, p, v)
		"zurra":
			if int(d["a"]) != int(h.yo) or not h.a_pie():
				return
			dano += float(d["n"])
			_dano_t = 4.0
			h.v += Vector3(d["d"][0], 0, d["d"][2]) * (2.0 if d.has("bala") else 4.5) + Vector3(0, 1.6, 0)
			h.suelo = false
			h._baja_ojo += 0.12
			Audio.ui("golpe1" if not d.has("bala") else "golpe2", 0.8)
			if dano >= 1.0:
				_tumbado()
		"abolla":
			var c: CocheSim = h.ca.vivos.get(int(d["id"]))
			if c == null:
				return
			var p: Vector3 = h._loc(Vector3(d["p"][0], d["p"][1], d["p"][2]))
			h.ca._echar_chispas(p)
			Audio.en("golpe2", p, 0.8, randf_range(0.85, 1.15))
			c.golpe = maxf(c.golpe, 0.25)
			if h.mia(c.id):          # una rueda tocada o un agujero en el depósito
				if randf() < 0.7 and not c.sin_gomas:
					var k := randi() % 4
					c.ruedas_dano[k] = minf(1.0, float(c.ruedas_dano[k]) + float(d["f"]) * randf_range(0.6, 1.5))
				else:
					c.combustible = maxf(0.0, c.combustible - float(d["f"]) * 3.0)
		"tiro":
			_traza(h._loc(Vector3(d["o"][0], d["o"][1], d["o"][2])), h._loc(Vector3(d["f"][0], d["f"][1], d["f"][2])))


func _premio(gid: String, p: Vector3, v: Vector3) -> void:
	var k := int(gid.get_slice(":", 0))
	var n := 12 + 5 * k
	h._paga(-n)
	h.pn.avisa("+%d €" % n, Panel_.AMBAR, "s:dinero", 1.6)
	if randf() < 0.5:
		var q := p + Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5)) + v.normalized() * 2.0
		q.y = mu.piso(Vector3(q.x, p.y + 0.4, q.z), 0.5)
		h._tira(["c:garrafa:5", "c:aceite", "c:chatarra:%d" % (12 + 6 * k), "c:dinero:%d" % (15 + 7 * k), "c:rueda", "c:agua"][randi() % 6], q)
	if vivos_en(k, int(gid.get_slice(":", 1))) == 0:          # el último: el alijo
		h._paga(-(60 + 25 * k))
		h.pn.titulo("Campamento limpio", "+%d € y dos cajas de botín" % (60 + 25 * k))
		Audio.ui("gana", 0.6)
		for i in 2:
			var a := randf() * TAU
			var q := p + Vector3(sin(a), 0, cos(a)) * (2.2 + i)
			q.y = mu.piso(Vector3(q.x, p.y + 0.4, q.z), 0.5)
			var c := Hd.botin(randi() & 0xFFFFFF, k, 0, i, "fuerte", 3 if i == 0 and randf() < 0.6 else int(i == 0), 2)
			if c != "":
				h._tira(c, q)


## Me hago daño yo solo: una caída o el fuego
func duele(n: float, causa: String) -> void:
	if n <= 0.0 or not h.a_pie():
		return
	dano += n
	_dano_t = 3.0
	if dano >= 1.0:
		_descalabrado(causa)


## De una caída o de una quemadura se sale peor de dinero, pero nadie te roba: despiertas junto a tu coche
func _descalabrado(causa: String) -> void:
	dano = 0.0
	var n := int(float(h.Y["dinero"]) * 0.1)
	h._paga(n)
	h.Y["gastado"] = int(h.Y["gastado"]) - n
	if h.Y["mano"] != "":
		h._suelta_mano()
	var c: CocheSim = h.ca.vivos.get(int(h.Y.get("ult", -1)))
	if c != null and c.pos.distance_to(h.p) < 140.0:
		var w := c.pos + c.izquierda() * (c.radio_c + 0.7)
		w.y = h.mu.piso(Vector3(w.x, c.pos.y + 0.7, w.z), 0.5)
		h.p = w
		h.yaw = c.yaw
		h.v = Vector3.ZERO
		h.suelo = true
	else:
		h.ex.vuelve()
	h._negro = 2.4
	h.pn.titulo("Menuda caída" if causa == "caida" else "Te has quemado", "Curarte te ha costado %d €" % n)
	Audio.ui("pierde", 0.7)


## Me han tumbado: me espabilo en la carretera, sin parte del dinero y sin lo que llevaba en brazos
func _tumbado() -> void:
	dano = 0.0
	var n := int(float(h.Y["dinero"]) * 0.2)
	h._paga(n)
	h.Y["gastado"] = int(h.Y["gastado"]) - n
	if h.Y["mano"] != "":
		h._suelta_mano()
	h.ex.vuelve(150.0)
	h._negro = 2.6
	h.pn.titulo("Te han tumbado", "Te han quitado %d €" % n)
	Audio.ui("pierde", 0.7)
	for g: Dictionary in _grupos.values():
		for b: Dictionary in g["l"]:
			if not b["muerto"]:
				b["est"] = "vuelve"


# ------------------------------------------------------------------ balas

static var _m_bala: StandardMaterial3D
static var _malla_bala: BoxMesh

func _traza(o: Vector3, f: Vector3) -> void:
	if _m_bala == null:
		_m_bala = StandardMaterial3D.new()
		_m_bala.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_m_bala.albedo_color = Color(1.0, 0.82, 0.45)
		_m_bala.disable_fog = true
		_malla_bala = BoxMesh.new()
		_malla_bala.size = Vector3(0.013, 0.013, 1.0)
	var d := f - o
	var mi := MeshInstance3D.new()
	mi.mesh = _malla_bala
	mi.material_override = _m_bala
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.look_at_from_position(o + d * 0.5, f, Vector3.UP)
	mi.scale = Vector3(1, 1, d.length())
	_balas.append([mi, 0.07])
	var fo := MeshInstance3D.new()          # el fogonazo
	var s := SphereMesh.new()
	s.radius = 0.11
	s.height = 0.22
	s.radial_segments = 6
	s.rings = 3
	fo.mesh = s
	fo.material_override = _m_bala
	add_child(fo)
	fo.position = o
	fo.scale = Vector3(1, 1, 1.8)
	_balas.append([fo, 0.06])
	Audio.en("disparo", o, 0.8, randf_range(0.92, 1.06))
	if f.distance_to(h.cam.global_position) > 3.5:
		h.ca._saltar_trozos(f, Vector3(0, 2.0, 0), 2, mu.color_polvo())


# ------------------------------------------------------------------ red

func red() -> Dictionary:
	var o := {}
	for gid: String in _grupos:
		var g: Dictionary = _grupos[gid]
		if _manda(g["o"]) != int(h.yo):
			continue
		var a := PackedFloat32Array()
		for b: Dictionary in g["l"]:
			if not b["muerto"]:
				var p: Vector3 = h._abs(b["p"])
				a.append_array([b["i"], p.x, p.y, p.z, b["yaw"], b["v"], MODOS.find(b["modo"]), b["golpe"], b["mira"]])
		if not a.is_empty():
			o[gid] = a
	return o


func aplica(o: Dictionary) -> void:
	for gid: String in o:
		if not _grupos.has(gid):
			continue
		var a: PackedFloat32Array = o[gid]
		var l: Array = _grupos[gid]["l"]
		for i in range(0, a.size() - 8, 9):
			var q := int(a[i])
			if q < 0 or q >= l.size():
				continue
			var b: Dictionary = l[q]
			b["red"] = h._loc(Vector3(a[i + 1], a[i + 2], a[i + 3]))
			if (b["red"] as Vector3).distance_to(b["p"]) > 8.0:
				b["p"] = b["red"]
			b["ryaw"] = a[i + 4]
			b["v"] = a[i + 5]
			b["modo"] = MODOS[clampi(int(a[i + 6]), 0, 3)]
			b["golpe"] = a[i + 7]
			b["mira"] = a[i + 8]
			if int(a[i + 6]) > 0:
				_grupos[gid]["alerta"] = true
