class_name Armas
extends Node3D
## Torretas, minas y bombas. Quien tiene la autoridad (juego local o anfitrión online) calcula los impactos;
## los demás solo ven los efectos. Los coches de otros jugadores reciben el golpe por la red (señal "golpe").

signal evento(d: Dictionary)          # para mandar a los clientes: crear / boom
signal golpe(coche_id: int, efecto: String, extra: Vector3)

const M := preload("res://scripts/Malla.gd")
const Piezas := preload("res://scripts/Piezas.gd")
var _log := OS.get_environment("PYC_USA") != ""   # TODO-TESTEO
var carrera
var autoridad := true
var objetos := {}                     # oid -> {"tipo", "pos", "vel", "dueno", "nodo", "t"}
var _cd := {}
var _oid := 0
static var _mat_luz: StandardMaterial3D


## Mira si el coche quiere y puede disparar. Devuelve el disparo a crear o {}.
func intentar(c: CocheSim, dt: float) -> Dictionary:
	var cd: float = _cd.get(c.id, 0.0) - dt
	_cd[c.id] = cd
	if not c.disparar or c.arma == "" or c.municion <= 0 or cd > 0.0 or c.volcado_t > 0.0:
		return {}
	var fwd := c.adelante()
	var techo := c.pos + Vector3(0, 1.9, 0)
	match c.arma:
		"clavos", "perfora", "escopeta", "arpon":
			var obj: CocheSim = _objetivo(c)
			if obj == null:
				if c.aviso_t <= 0.0:
					c.avisar("Nadie a tiro delante", 0.5)
				return {}
			_cd[c.id] = 0.35
			c.municion -= 1
			var destino := obj.pos + Vector3(0, 0.8, 0) + obj.vel * (obj.pos.distance_to(c.pos) / 140.0)
			return {"tipo": c.arma, "pos": techo, "vel": (destino - techo).normalized() * 140.0, "dueno": c.id}
		"minas":
			_cd[c.id] = 0.8
			c.municion -= 1
			var p := c.pos - fwd * 3.2
			return {"tipo": "mina", "pos": p, "vel": Vector3.ZERO, "dueno": c.id}
		"aceite":
			_cd[c.id] = 0.8
			c.municion -= 1
			return {"tipo": "aceite", "pos": c.pos - fwd * 3.5, "vel": Vector3.ZERO, "dueno": c.id}
		"alfombra_pinchos":
			_cd[c.id] = 0.9
			c.municion -= 1
			return {"tipo": "pinchos", "pos": c.pos - fwd * 3.5, "vel": fwd, "dueno": c.id}
		"cortina_humo":
			_cd[c.id] = 1.5
			c.municion -= 1
			return {"tipo": "humo", "pos": c.pos - fwd * 4.0, "vel": Vector3.ZERO, "dueno": c.id}
		"cohetes":
			_cd[c.id] = 1.0
			c.municion -= 1
			return {"tipo": "cohete", "pos": techo + fwd * 1.5, "vel": fwd * (maxf(c.vf, 0.0) + 55.0), "dueno": c.id}
		"bombas":
			_cd[c.id] = 1.2
			c.municion -= 1
			return {"tipo": "bomba", "pos": techo, "vel": fwd * (maxf(c.vf, 0.0) + 16.0) + Vector3(0, 9.0, 0), "dueno": c.id}
	return {}


## Lo que suelta en la pista un cacharro de casa (0, 1 o 2 cosas). `obj` = a quién persigue
func soltar(c: CocheSim) -> Array:
	var id := c.suelta
	c.suelta = ""
	var fwd := c.adelante()
	var lat := c.izquierda()
	match id:
		"tostadora":
			var o := _objetivo(c)
			var r: Array = []
			for k in [-0.35, 0.35]:
				var p: Vector3 = c.pos + Vector3(0, 1.4, 0) + fwd * 1.4 + lat * float(k)
				r.append({"tipo": "tostada", "pos": p, "vel": fwd * (maxf(c.vf, 0.0) + 30.0) + Vector3(0, 6.0, 0) + lat * float(k) * 5.0, "dueno": c.id, "obj": o.id if o else -1})
			return r
		"roomba":
			var o := _objetivo(c)
			return [{"tipo": "roomba", "pos": c.pos + fwd * 3.0, "vel": fwd * (maxf(c.vf, 0.0) + 10.0), "dueno": c.id, "obj": o.id if o else -1}]
		"microondas":
			return [{"tipo": "ding", "pos": c.pos + Vector3(0, 1.0, 0), "vel": Vector3.ZERO, "dueno": c.id}]
		"vater":
			return [{"tipo": "charco", "pos": c.pos - fwd * 4.5, "vel": Vector3.ZERO, "dueno": c.id}, {"tipo": "charco", "pos": c.pos - fwd * 9.0 + lat * randf_range(-1.5, 1.5), "vel": Vector3.ZERO, "dueno": c.id}]
		"tendedero":
			return [{"tipo": "ropa", "pos": c.pos - fwd * 2.5 + Vector3(0, 2.6, 0), "vel": Vector3(c.vel.x, 0, c.vel.z) * 0.35 - fwd * 3.0 + Vector3(0, 3.0, 0), "dueno": c.id, "prenda": randi() % 3}]
		"piano":
			return [{"tipo": "piano", "pos": c.pos - fwd * 3.8 + Vector3(0, 1.6, 0), "vel": Vector3(c.vel.x, 0, c.vel.z) * 0.55 + Vector3(0, 3.0, 0), "dueno": c.id}]
		"extintor":
			return [{"tipo": "nube", "pos": c.pos - fwd * 4.0, "vel": Vector3.ZERO, "dueno": c.id}]
	return []


func _coche(id: int) -> CocheSim:
	return carrera.coches[id] if id >= 0 and id < carrera.coches.size() else null


## Los cacharros que se mueven o esperan en la pista
func _paso_cacharro(oid: int, o: Dictionary, dt: float, t: Terreno) -> void:
	var nodo: Node3D = o["nodo"]
	var p: Vector3 = o["pos"]
	var v: Vector3 = o["vel"]
	match o["tipo"]:
		"tostada":
			# vuela en arco y se va hacia el coche al que apuntaba
			v.y -= 9.8 * dt
			var c := _coche(int(o.get("obj", -1)))
			if c != null:
				var d := c.pos + Vector3(0, 1.0, 0) - p
				var dist := maxf(1.0, d.length())
				v = v.lerp(d / dist * (c.vel.length() + 34.0) + Vector3(0, 2.5, 0) * minf(1.0, dist / 20.0), minf(1.0, dt * 4.5))
			p += v * dt
			nodo.rotate(Vector3(1, 0.4, 0).normalized(), dt * 11.0)
			var suelo := t.altura(p.x, p.z)
			var g := _coche_cerca(p, 2.3, o["dueno"])
			if g != null:
				if autoridad:
					_aplicar(g, "tostada", Vector3.ZERO, o["dueno"])
					_quitar(oid)
					return
			elif p.y < suelo or o["t"] > 4.0:
				if autoridad:
					_quitar(oid)
					return
		"roomba":
			# corre pegado al suelo detrás de su presa; si no tiene, tira recto y muerde al primero que pilla
			var c := _coche(int(o.get("obj", -1)))
			var vh := Vector2(v.x, v.z)
			if c != null and c.volcado_t <= 0.0:
				var d2 := Vector2(c.pos.x - p.x, c.pos.z - p.z)
				var vmax := maxf(24.0, Vector2(c.vel.x, c.vel.z).length() + 11.0)
				vh = vh.lerp(d2.normalized() * vmax, minf(1.0, dt * 3.5))
			v = Vector3(vh.x, 0, vh.y)
			p += v * dt
			p.y = t.altura(p.x, p.z) + 0.1
			nodo.rotation.y = atan2(v.x, v.z) + sin(o["t"] * 14.0) * 0.25
			var g := _coche_cerca(p, 2.1, o["dueno"])
			if g != null and o["t"] > 0.25:
				if autoridad:
					_aplicar(g, "mordisco", Vector3(randi() % 4, 0, 0), o["dueno"])
					_quitar(oid, true)
					return
			elif o["t"] > 10.0 and autoridad:
				_quitar(oid)
				return
		"charco":
			p.y = t.altura(p.x, p.z) + 0.05
			if autoridad and o["t"] > 0.7:
				for c: CocheSim in carrera.coches:
					if c.id != o["dueno"] and c.resbala_t <= 0.0 and c.pos.distance_squared_to(p) < 12.0:
						_aplicar(c, "charco", Vector3.ZERO, o["dueno"])
						c.resbala_t = 2.0
			if o["t"] > 22.0:
				_quitar(oid)
				return
		"ropa":
			# cae planeando como una hoja y se queda en el suelo un rato
			var suelo := t.altura(p.x, p.z) + 0.12
			if p.y > suelo + 0.02:
				v.x *= 1.0 - 0.9 * dt
				v.z *= 1.0 - 0.9 * dt
				v.y = maxf(v.y - 7.0 * dt, -1.5)
				p += v * dt
				p.y = maxf(p.y, suelo)
				nodo.rotation = Vector3(sin(o["t"] * 5.0) * 0.6, o["t"] * 1.7, cos(o["t"] * 4.0) * 0.5)
			else:
				nodo.rotation = Vector3(-PI * 0.5, nodo.rotation.y, 0)
			var g := _coche_cerca(p, 3.0, o["dueno"])
			if g != null and o["t"] > 0.2:
				if autoridad:
					_aplicar(g, "ropa", Vector3(int(o.get("prenda", 0)), 0, 0), o["dueno"])
					_quitar(oid)
					return
			elif o["t"] > 9.0:
				_quitar(oid)
				return
		"piano":
			var suelo := t.altura(p.x, p.z)
			v.y -= 14.0 * dt
			p += v * dt
			if p.y <= suelo:
				p.y = suelo
				v.y = absf(v.y) * 0.32 if v.y < -3.0 else 0.0
				v.x *= 1.0 - minf(1.0, 1.4 * dt)
				v.z *= 1.0 - minf(1.0, 1.4 * dt)
			nodo.rotation.y += dt * Vector2(v.x, v.z).length() * 0.12
			nodo.rotation.z = sin(o["t"] * 9.0) * 0.05 * minf(1.0, Vector2(v.x, v.z).length() * 0.2)
			if autoridad and o["t"] > 0.5:
				var g := _coche_cerca(p + Vector3(0, 0.8, 0), 2.5, o["dueno"])
				if g != null:
					var d := g.pos - p
					_aplicar(g, "piano", Vector3(d.x, 0, d.z).normalized() * 5.0, o["dueno"])
					_quitar(oid, true)
					return
			if o["t"] > 45.0:
				_quitar(oid)
				return
		"ding":
			# la onda crece 30 m en medio segundo
			var k := clampf(float(o["t"]) / 0.5, 0.0, 1.0)
			nodo.scale = Vector3.ONE * maxf(0.05, 30.0 * k)
			var mat: StandardMaterial3D = nodo.get_child(0).material_override
			mat.albedo_color.a = 0.45 * (1.0 - k)
			if o["t"] > 0.55:
				_quitar(oid)
				return
	o["pos"] = p
	o["vel"] = v
	nodo.global_position = p


## Quita un objeto; con autoridad avisa a los demás (con = con explosión pequeña)
func _quitar(oid: int, con := false) -> void:
	if not objetos.has(oid):
		return
	var p: Vector3 = objetos[oid]["pos"]
	if autoridad:
		evento.emit({"t": "arma_fx", "op": "boom" if con else "quita", "oid": oid, "p": p, "g": false})
	if con:
		boom_visual(oid, p, false)
	else:
		quita_visual(oid)


func quita_visual(oid: int) -> void:
	if objetos.has(oid):
		objetos[oid]["nodo"].queue_free()
		objetos.erase(oid)


func _objetivo(c: CocheSim) -> CocheSim:
	var mejor: CocheSim = null
	var dmin := 75.0
	var fwd := c.adelante()
	for o: CocheSim in carrera.coches:
		if o == c or o.volcado_t > 0.0:
			continue
		var d := o.pos - c.pos
		var dist := d.length()
		if dist < dmin and dist > 2.0 and fwd.dot(d / dist) > 0.82:
			dmin = dist
			mejor = o
	return mejor


## Crea el objeto (proyectil, mina o bomba). Si hay autoridad avisa a los demás.
func crear(d: Dictionary) -> void:
	var oid: int = d.get("oid", -1)
	if oid < 0:
		_oid += 1
		oid = _oid * 8 + (1 if autoridad else 0)
		d["oid"] = oid
	if d["tipo"] == "para":
		# no es un objeto: es un coche que ha abierto el paracaídas
		var cp := _coche(int(d["dueno"]))
		if cp != null:
			carrera.abrir_paracaidas(cp)
		if autoridad:
			evento.emit({"t": "arma_fx", "op": "crear", "d": d})
		return
	var nodo := _visual_casa(d["tipo"], int(d.get("prenda", 0))) if d["tipo"] in DE_CASA else _visual(d["tipo"])
	add_child(nodo)
	nodo.global_position = d["pos"]
	if d["tipo"] == "pinchos":
		nodo.rotation.y = atan2(d["vel"].x, d["vel"].z)
	objetos[oid] = {"tipo": d["tipo"], "pos": d["pos"], "vel": d["vel"], "dueno": d["dueno"], "nodo": nodo, "t": 0.0,
		"obj": int(d.get("obj", -1)), "prenda": int(d.get("prenda", 0))}
	if d["tipo"] == "ding" and autoridad:
		for c: CocheSim in carrera.coches:
			if c.id != int(d["dueno"]) and c.pos.distance_squared_to(d["pos"]) < 900.0:
				_aplicar(c, "apagon", Vector3.ZERO, int(d["dueno"]))
	if autoridad:
		evento.emit({"t": "arma_fx", "op": "crear", "d": d})


func boom_visual(oid: int, p: Vector3, grande: bool) -> void:
	if objetos.has(oid):
		objetos[oid]["nodo"].queue_free()
		objetos.erase(oid)
	var fx := Efectos.explosion(grande)
	add_child(fx)
	fx.global_position = p
	fx.emitting = true
	var luz := OmniLight3D.new()
	luz.light_color = Color(1, 0.6, 0.25)
	luz.light_energy = 6.0 if grande else 2.0
	luz.omni_range = 18.0 if grande else 6.0
	fx.add_child(luz)
	get_tree().create_timer(1.6).timeout.connect(fx.queue_free)
	get_tree().create_timer(0.15).timeout.connect(luz.queue_free)


func _physics_process(dt: float) -> void:
	if carrera == null:
		return
	var t: Terreno = carrera.terreno
	for oid in objetos.keys():
		var o: Dictionary = objetos[oid]
		o["t"] += dt
		if o["tipo"] in DE_CASA:
			_paso_cacharro(oid, o, dt, t)
			continue
		match o["tipo"]:
			"clavos", "perfora", "escopeta", "arpon":
				o["pos"] += o["vel"] * dt
				o["nodo"].global_position = o["pos"]
				o["nodo"].look_at(o["pos"] + o["vel"], Vector3.UP)
				var c := _coche_cerca(o["pos"], 2.2, o["dueno"])
				if c != null:
					if autoridad:
						_aplicar(c, o["tipo"], Vector3.ZERO)
					o["nodo"].queue_free()
					objetos.erase(oid)
				elif o["t"] > 1.2:
					o["nodo"].queue_free()
					objetos.erase(oid)
			"mina":
				o["pos"].y = t.altura(o["pos"].x, o["pos"].z) + 0.08
				o["nodo"].global_position = o["pos"]
				var luz: Node3D = o["nodo"].get_child(0)
				luz.visible = fmod(o["t"], 0.8) < 0.15
				if o["t"] > 1.0 and autoridad:
					var c2 := _coche_cerca(o["pos"], 2.6, -1)
					if c2 != null:
						_explotar(oid, o["pos"], 3.0, "mina")
			"aceite":
				o["pos"].y = t.altura(o["pos"].x, o["pos"].z) + 0.04
				o["nodo"].global_position = o["pos"]
				if o["t"] > 0.8 and autoridad:
					var c3 := _coche_cerca(o["pos"], 3.0, -1)
					if c3 != null:
						_aplicar(c3, "aceite", Vector3.ZERO)
				if o["t"] > 25.0:
					o["nodo"].queue_free()
					objetos.erase(oid)
			"pinchos":
				o["pos"].y = t.altura(o["pos"].x, o["pos"].z) + 0.05
				o["nodo"].global_position = o["pos"]
				if o["t"] > 0.6 and autoridad:
					var c4 := _coche_cerca(o["pos"], 2.6, -1)
					if c4 != null:
						_aplicar(c4, "pinchos", Vector3.ZERO)
						o["nodo"].queue_free()
						objetos.erase(oid)
						continue
				if o["t"] > 30.0:
					o["nodo"].queue_free()
					objetos.erase(oid)
			"humo", "nube":
				o["pos"].y = t.altura(o["pos"].x, o["pos"].z) + 1.5
				o["nodo"].global_position = o["pos"]
				if o["t"] > 0.4 and autoridad and int(o["t"] * 4.0) != int((o["t"] - dt) * 4.0):
					for c5: CocheSim in carrera.coches:
						if c5.id != o["dueno"] and c5.pos.distance_squared_to(o["pos"]) < 81.0:
							_aplicar(c5, "humo", Vector3.ZERO)
				if o["t"] > 9.0:
					(o["nodo"].get_child(0) as GPUParticles3D).emitting = false
				if o["t"] > 12.0:
					o["nodo"].queue_free()
					objetos.erase(oid)
			"cohete":
				o["pos"] += o["vel"] * dt
				o["nodo"].global_position = o["pos"]
				o["nodo"].look_at(o["pos"] + o["vel"], Vector3.UP)
				var suelo := t.altura(o["pos"].x, o["pos"].z)
				if o["pos"].y < suelo + 1.0:
					o["pos"].y = suelo + 1.0
				if autoridad and (_coche_cerca(o["pos"], 2.6, o["dueno"]) != null or o["t"] > 3.0):
					_explotar(oid, o["pos"], 7.0, "bomba")
			"bomba":
				o["vel"].y -= 9.8 * dt
				o["pos"] += o["vel"] * dt
				o["nodo"].global_position = o["pos"]
				if o["pos"].y <= t.altura(o["pos"].x, o["pos"].z) + 0.2 and autoridad:
					_explotar(oid, o["pos"], 8.0, "bomba")
				elif o["t"] > 8.0:
					o["nodo"].queue_free()
					objetos.erase(oid)


func _explotar(oid: int, p: Vector3, radio: float, efecto: String) -> void:
	for c: CocheSim in carrera.coches:
		var d := c.pos - p
		var dist := d.length()
		if dist < radio:
			var k := 1.0 - dist / radio
			var hacia := Vector3(d.x, 0, d.z).normalized() * 6.0 * k
			_aplicar(c, efecto, hacia)
	evento.emit({"t": "arma_fx", "op": "boom", "oid": oid, "p": p, "g": efecto == "bomba"})
	boom_visual(oid, p, efecto == "bomba")


## dueno = quién lo ha hecho. A un jugador los rivales de la máquina solo le alcanzan con un cacharro cada 9 segundos
func _aplicar(c: CocheSim, efecto: String, extra: Vector3, dueno := -1) -> void:
	if c.es_jugador and dueno >= 0 and efecto != "chupa":
		var de := _coche(dueno)
		if de != null and not de.es_jugador:
			if Time.get_ticks_msec() < c.inmune_ms:
				return
			c.inmune_ms = Time.get_ticks_msec() + 9000
	if _log:
		printerr("EFECTO %s en %d (%s) v=%.1f" % [efecto, c.id, "humano" if c.es_jugador else "rival", c.vf])
	if c.remoto and c.es_jugador:
		golpe.emit(c.id, efecto, extra)
	elif not c.remoto:
		c.recibir(efecto, extra)


func _coche_cerca(p: Vector3, radio: float, excepto: int) -> CocheSim:
	for c: CocheSim in carrera.coches:
		if c.id != excepto and c.pos.distance_squared_to(p + Vector3(0, -0.8, 0)) < radio * radio:
			return c
	return null


const DE_CASA := ["tostada", "roomba", "charco", "ropa", "piano", "ding"]
static var _mallas_casa := {}


## Los objetos de casa, con el mismo atlas que los coches
func _visual_casa(tipo: String, prenda: int) -> Node3D:
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	if tipo == "ding":
		var sm := SphereMesh.new()
		sm.radius = 1.0
		sm.height = 2.0
		sm.radial_segments = 24
		sm.rings = 12
		mi.mesh = sm
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.albedo_color = Color(0.4, 1.0, 0.65, 0.45)
		mi.material_override = mat
	else:
		var clave := "%s%d" % [tipo, prenda if tipo == "ropa" else 0]
		if not _mallas_casa.has(clave):
			var s := M.new()
			match tipo:
				"tostada":
					Piezas.rebanada(s, Vector3.ZERO, Vector3(1, 0, 0), Vector3(0, 1, 0), 0.55)
				"roomba":
					Piezas.roomba(s, Vector3(0, 0.08, 0))
					var g := M.new()
					g.suma(s, Transform3D(Basis().scaled(Vector3.ONE * 2.2), Vector3.ZERO))
					s = g
				"piano":
					Piezas.piano(s, Vector3.ZERO)
				"ropa":
					# mucho más grandes que en el tendedero: son las de la abuela
					if prenda == 0:
						Piezas.bragas(s, Vector3(0, 0.6, 0), 1.0, Color(1.0, 0.55, 0.7))
					elif prenda == 1:
						Piezas.calzoncillos(s, Vector3(0, 0.6, 0), 1.0)
					else:
						Piezas.camiseta(s, Vector3(0, 0.8, 0), 1.1, Color(0.35, 0.6, 0.95))
				"charco":
					# manchas de agua azul solapadas, con papel higiénico flotando
					for q in [[0.0, 0.0, 2.3], [1.4, 0.8, 1.3], [-1.3, 0.9, 1.2], [0.6, -1.5, 1.4], [-1.0, -1.1, 1.3]]:
						M.t(s, Vector3(q[0], 0, q[1]), Vector3(q[0], 0.03, q[1]), q[2], float(q[2]) * 0.96, Color(0.25, 0.62, 0.95), 14, M.VIDRIO, M.LISA)
					M.b(s, Vector3(0.7, 0.05, 0.3), Vector3(0.9, 0.015, 0.16), Color.WHITE)
					M.b(s, Vector3(-0.8, 0.05, -0.6), Vector3(0.16, 0.015, 0.7), Color.WHITE)
			_mallas_casa[clave] = s.malla()
		mi.mesh = _mallas_casa[clave]
		mi.material_override = ModeloCoche.material_rueda()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	return n


func _visual(tipo: String) -> Node3D:
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	match tipo:
		"clavos", "perfora", "escopeta", "arpon":
			var b := BoxMesh.new()
			b.size = Vector3(0.08, 0.08, 0.7) if tipo != "arpon" else Vector3(0.1, 0.1, 1.6)
			mi.mesh = b
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.albedo_color = {"clavos": Color(1, 0.85, 0.3), "perfora": Color(0.4, 1, 0.5), "escopeta": Color(1, 1, 1), "arpon": Color(0.7, 0.7, 0.75)}[tipo]
		"pinchos":
			# tira de clavos sobre una alfombra
			var b3 := BoxMesh.new()
			b3.size = Vector3(4.5, 0.06, 0.8)
			mi.mesh = b3
			mat.albedo_color = Color(0.2, 0.18, 0.16)
			for k in 12:
				var pin := MeshInstance3D.new()
				var pc := CylinderMesh.new()
				pc.top_radius = 0.0
				pc.bottom_radius = 0.07
				pc.height = 0.25
				pin.mesh = pc
				var mp := StandardMaterial3D.new()
				mp.albedo_color = Color(0.8, 0.8, 0.82)
				mp.metallic = 0.8
				pc.material = mp
				pin.position = Vector3(-2.1 + k * 0.38, 0.15, -0.2 + (k % 2) * 0.4)
				n.add_child(pin)
		"humo", "nube":
			var hm := Efectos.humo(90)
			var pm: ParticleProcessMaterial = hm.process_material.duplicate()
			pm.scale_min = 5.0
			pm.scale_max = 9.0
			pm.initial_velocity_min = 0.5
			pm.initial_velocity_max = 2.5
			pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
			pm.emission_sphere_radius = 4.0
			pm.color_ramp = Efectos._rampa(Color(0.12, 0.12, 0.12, 0.85), Color(0.25, 0.25, 0.25, 0.0)) if tipo == "humo" else Efectos._rampa(Color(0.95, 0.97, 1.0, 0.8), Color(1, 1, 1, 0.0))
			hm.process_material = pm
			hm.lifetime = 3.0
			hm.emitting = true
			n.add_child(hm)
			return n
		"aceite":
			var cm2 := CylinderMesh.new()
			cm2.top_radius = 2.6
			cm2.bottom_radius = 2.6
			cm2.height = 0.03
			mi.mesh = cm2
			mat.albedo_color = Color(0.04, 0.03, 0.03)
			mat.roughness = 0.05
			mat.metallic_specular = 1.0
		"cohete":
			var b2 := BoxMesh.new()
			b2.size = Vector3(0.25, 0.25, 1.1)
			mi.mesh = b2
			mat.albedo_color = Color(0.85, 0.15, 0.1)
		"mina":
			var luz := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.12
			sm.height = 0.24
			luz.mesh = sm
			if _mat_luz == null:
				_mat_luz = StandardMaterial3D.new()
				_mat_luz.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				_mat_luz.albedo_color = Color(1, 0.1, 0.05)
			luz.material_override = _mat_luz
			luz.position = Vector3(0, 0.15, 0)
			n.add_child(luz)
			var cm := CylinderMesh.new()
			cm.top_radius = 0.45
			cm.bottom_radius = 0.55
			cm.height = 0.16
			mi.mesh = cm
			mat.albedo_color = Color(0.2, 0.22, 0.18)
		_:
			var sm2 := SphereMesh.new()
			sm2.radius = 0.35
			sm2.height = 0.7
			mi.mesh = sm2
			mat.albedo_color = Color(0.12, 0.12, 0.12)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	return n
