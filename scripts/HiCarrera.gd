extends Carrera
## MODO HISTORIA: el mismo coche, la misma física y los mismos choques que en las carreras, pero sin rivales ni reloj:
## aquí solo están los coches que hay cerca de alguien, y se simulan los que se mueven.

const Mundo := preload("res://scripts/HiMundo.gd")
const LZ := 4096.0
var mu
var activos: Array = []          # los que se simulan en este aparato ahora mismo
var vivos := {}          # id → CocheSim
var despierto := {}          # id → segundos que le quedan de moverse
var empujes := {}          # id → [dirección, fuerza, segundos]
var quietos := {}          # id → lo que se hunde un coche sin ruedas
var con_gente := {}          # id → true: hay alguien al volante
var oye: Array = []          # lo que se oye: [[coche, volumen]…]
var pista := "dakar"          # música


func prepara() -> void:
	rol = "local"
	estado = "corriendo"
	n_coches = 0
	terreno = Terreno.new()
	terreno.radio = 320.0
	terreno.calidad_baja = Datos.graficos_bajos
	mu = Mundo.new()
	mu.carrera = self
	mu.lee_plan()
	terreno.tumba = mu
	add_child(terreno)
	terreno.configurar(1, 0.0)
	await Datos.respira("historia: mapa")
	progreso = 0.15
	await terreno.construir()
	if cancelada:
		return
	progreso = 0.4
	ModeloCoche.Patas.suelo = terreno.altura
	clima = Clima.new()
	add_child(clima)
	clima.configurar(Clima.Tipo.DAKAR, 1, terreno, false)
	clima.sol.light_specular = 0.25          # sin manchurrones de sol en las lunas al acercarse
	mu.empieza(self)
	ModeloCoche.ambiente(0.0, Color(0.72, 0.56, 0.38))
	_crear_sombras()
	await Datos.respira("historia: luz")
	_crear_fuegos()
	mu.corre_origen.connect(_corre)


## El mundo se ha mudado de sitio (para no andar con números enormes): lo que va suelto, detrás
func _corre(k: int) -> void:
	var d := Vector3(0, 0, -k * LZ)
	for c: CocheSim in coches:
		c.pos += d
		c.net_pos += d
		c._suelo_pos = Vector3(1e9, 0, 0)
		if c.jugador < visuales.size() and visuales[c.jugador] != null:
			visuales[c.jugador]["pos_prev"] = c.pos
			(visuales[c.jugador]["nodo"] as Node3D).position += d
	for q: Array in _trozos_v:
		q[0] += d


func aparece(id: int, v: Dictionary, p: Vector3) -> CocheSim:
	var c := CocheSim.new()
	c.id = id
	c.es_jugador = true
	c.jugador = jugadores_coches.size()
	_ajusta(c, v)
	c.pos = p
	c.yaw = float(v.get("yaw", 0.0))
	c.net_ok = false
	c._orientar()
	coches.append(c)
	jugadores_coches.append(c)
	dispositivos.append("hi")
	vivos[id] = c
	_visual(c, v)
	fisicos = coches
	despierto[id] = 0.6
	return c


func _ajusta(c: CocheSim, v: Dictionary) -> void:
	c.configurar(v["cfg"])
	c.garrafas = []
	c.combustible = minf(float(v["comb"]), float(c.st["deposito"]))
	c.motor_on = false
	c.temp = 0.3
	c.gasto_k = Mundo.GASTO
	c.st["desgaste_k"] = float(c.st["desgaste_k"]) * 0.22          # las ruedas tienen que durar un viaje, no una carrera
	var d: Array = v.get("dano", [0.0, 0.0, 0.0, 0.0])
	var f: Array = v.get("fuera", [false, false, false, false])
	for k in 4:
		c.ruedas_dano[k] = float(d[k])
		c.ruedas_fuera[k] = bool(f[k])
	if "ruedas" in v["falta"]:
		c.ruedas_fuera = [true, true, true, true]


func _visual(c: CocheSim, v: Dictionary) -> void:
	_crear_visual(c)
	var vi: Dictionary = visuales[c.jugador]
	(vi["marcador"] as Node3D).visible = false
	# hasta dónde llega de verdad, con la rueda de repuesto y la defensa (para no meterse dentro al andar a su lado)
	var za := -c.semi - c.radio_c
	var zb := c.semi + c.radio_c
	for mi: MeshInstance3D in (vi["nodo"] as Node).find_children("*", "MeshInstance3D", true, false):
		if mi.mesh != null:
			var b := ((vi["nodo"] as Node3D).global_transform.affine_inverse() * mi.global_transform) * mi.get_aabb()
			za = clampf(b.position.z, za - 1.2, za)
			zb = clampf(b.end.z, zb, zb + 1.2)
	c.set_meta("largo", Vector2(za, zb))
	# de cerca también se ve: aquí la cámara no se mete dentro de los coches
	for mi: MeshInstance3D in (vi["nodo"] as Node).find_children("*", "MeshInstance3D", true, false):
		var m := mi.material_override
		if m is ShaderMaterial and m != ModeloCoche.material_rueda() and (m as ShaderMaterial).get_shader_parameter("medidas") != null:
			(m as ShaderMaterial).set_shader_parameter("medidas", Vector3(-1, -1, -1))
	quietos.erase(c.id)
	if "ruedas" in v["falta"]:          # sobre los tambores, en el suelo
		quietos[c.id] = float((vi["nodo"] as Node3D).get_meta("radio")) * 0.72


## Ha cambiado lo que lleva: se vuelve a montar sin moverlo del sitio
func rehace(id: int, v: Dictionary) -> void:
	var c: CocheSim = vivos.get(id)
	if c == null:
		return
	var g := [c.motor_on, c.temp, c.vel, c.vf]
	_ajusta(c, v)
	c.motor_on = g[0]
	c.temp = g[1]
	c.vel = g[2]
	c.vf = g[3]
	_visual(c, v)


func quita(id: int) -> void:
	var c: CocheSim = vivos.get(id)
	if c == null:
		return
	var i := c.jugador
	var vi: Dictionary = visuales[i]
	for k: String in ["nodo", "polvo", "marcador", "chorro", "cadena"]:
		if vi.has(k):
			(vi[k] as Node).queue_free()
	for h: Node in vi["humos"]:
		h.queue_free()
	for q: Array in vi["nitros"] + vi["reactores"]:
		(q[0] as Node).queue_free()
	for q in vi.get("canon", []).slice(0, 2):
		(q as Node).queue_free()
	for e: Dictionary in _fuegos:
		if e.get("coche") == c:
			e["coche"] = null
	_roturas = _roturas.filter(func(r): return r.get("c") != c)
	visuales.remove_at(i)
	jugadores_coches.remove_at(i)
	dispositivos.remove_at(i)
	coches.erase(c)
	activos.erase(c)
	vivos.erase(id)
	despierto.erase(id)
	empujes.erase(id)
	quietos.erase(id)
	for q in jugadores_coches.size():
		(jugadores_coches[q] as CocheSim).jugador = q
	mu._cam_ant.erase(id)
	fisicos = coches


## Lo más que se mueve empujando: un camión no lo mueve cualquiera
static func empujon(c: CocheSim, n := 1) -> float:
	return clampf(1.55 * n * clampf(1900.0 / maxf(300.0, float(c.st["masa_kg"])), 0.12, 1.15), 0.2, 2.6)


func _physics_process(dt: float) -> void:
	if terreno == null or clima == null:
		return
	tiempo += dt
	_tick += 1
	_t_chispa -= dt
	activos.clear()
	for c: CocheSim in coches:
		if c.remoto:
			c.seguir_red(dt)
			continue
		if not mu.hay_suelo(c.pos):
			continue
		if quietos.has(c.id):
			c.vel = Vector3.ZERO
			c.vf = 0.0
			c.en_suelo = true
			c.pos.y = terreno.altura(c.pos.x, c.pos.z)
			c.hundido = quietos[c.id]
			if c.normal_suelo.y > 0.9999:
				c.normal_suelo = terreno.normal(c.pos.x, c.pos.z, c.pos.y)
				c._orientar()
			continue
		var e: Array = empujes.get(c.id, [])
		if con_gente.has(c.id) or not e.is_empty() or c.vel.length_squared() > 0.12 or c.volcado_t > 0.0 or not c.en_suelo:
			despierto[c.id] = 0.8
		elif despierto.has(c.id):
			despierto[c.id] = float(despierto[c.id]) - dt
			if float(despierto[c.id]) <= 0.0:
				despierto.erase(c.id)
				c.vel = Vector3.ZERO
		if not despierto.has(c.id):
			continue
		activos.append(c)
		var antes := c.pos
		if not e.is_empty():
			c.freno = 0.0
			c.gas = 0.0
		c.paso(dt, terreno, Vector2.ZERO, 1.0)
		if not e.is_empty() and c.en_suelo and c.volcado_t <= 0.0:
			var f := c.adelante()
			var s := signf(float(e[0]))
			var cu := clampf(1.0 - s * c.base.z.y * 3.0, 0.0, 1.6)          # cuesta arriba, menos; muy arriba, nada
			c.vf = move_toward(c.vf, s * float(e[1]) * cu, 3.0 * dt)
			c.vel.x = f.x * c.vf
			c.vel.z = f.z * c.vf
			c.pos.x = antes.x + c.vel.x * dt
			c.pos.z = antes.z + c.vel.z * dt
			c.pos.y = terreno.altura(c.pos.x, c.pos.z)
			c.yaw += float(e[3]) * dt * clampf(absf(c.vf), 0.0, 1.0)
			e[2] = float(e[2]) - dt
			if float(e[2]) <= 0.0:
				empujes.erase(c.id)
		elif c.en_suelo and c.gas < 0.05 and absf(c.vf) < 0.55 and c.volcado_t <= 0.0 and (c.freno > 0.05 and not c.motor_on or c.freno < 0.05):          # el freno de mano
			c.pos.x = antes.x
			c.pos.z = antes.z
			c.pos.y = terreno.altura(antes.x, antes.z)
			c.vel = Vector3.ZERO
			c.vf = 0.0
	_choques()
	mu.paso(dt)


func _process(dt: float) -> void:
	if terreno == null or clima == null or _sombras == null and not Datos.compatible:
		return
	if _sombras != null:
		var m: ShaderMaterial = _sombras.material_override
		m.set_shader_parameter("sol", clima.sol.global_basis.z.normalized())
		m.set_shader_parameter("tinte", Vector3(clima.color_sombra.r, clima.color_sombra.g, clima.color_sombra.b))
	_process_real(dt)


func oidos() -> Array:
	return oye
