class_name Carrera
extends Node3D
## Una carrera: desierto, clima, 100 coches (jugadores + IA), choques, clasificación y 60 s de reloj.

signal terminada

const DURACION := 60.0
const N_COCHES := 100
const RADIO_CHOQUE := 1.6

var terreno: Terreno
var clima: Clima
var coches: Array = []
var jugadores_coches: Array = []
var dispositivos: Array = []
var visuales: Array = []
var ia: Array = []
var mm_cuerpo: MultiMesh
var mm_ruedas: MultiMesh
var humo_pool: Array = []
var estado := "espera"        # espera, cuenta, corriendo, fin
var demo := false
var tiempo := 0.0
var cuenta := 3.0
var rng := RandomNumberGenerator.new()
var _orden_t := 0.0
var clasificacion: Array = []
var _rejilla := {}
var _humo_t := 0.0
var rol := "local"
var mi_jugador := 0


## jugadores: [{"mejoras", "garrafas", "color", "nombre", "dispositivo", "remoto", "fuente"}]
## rol: "local" (pantalla partida), "host" o "cliente" (online)
func preparar(semilla: int, tipo_clima: int, jugadores: Array, es_demo: bool, rol_ := "local",
		rivales_lista: Array = [], mi := 0) -> void:
	demo = es_demo
	rol = rol_
	mi_jugador = mi
	if rivales_lista.is_empty():
		rivales_lista = Datos.rivales
	rng.seed = semilla
	var angulo := rng.randf() * TAU
	terreno = Terreno.new()
	add_child(terreno)
	terreno.configurar(semilla, angulo)
	terreno.construir()
	clima = Clima.new()
	add_child(clima)
	clima.configurar(tipo_clima, semilla + 5, terreno, jugadores.size() <= 2 or rol != "local")
	clima.remoto = rol == "cliente"

	# reparto de la parrilla: igual en todos los aparatos (misma semilla)
	var huecos: Array = []
	for i in N_COCHES:
		huecos.append(i)
	var huecos_jug := [12, 13, 11, 14]
	for h in huecos_jug.slice(0, jugadores.size()):
		huecos.erase(h)
	var rng_p := RandomNumberGenerator.new()
	rng_p.seed = semilla + 99
	for i in range(huecos.size() - 1, 0, -1):
		var j := rng_p.randi() % (i + 1)
		var tmp = huecos[i]
		huecos[i] = huecos[j]
		huecos[j] = tmp

	for i in N_COCHES:
		var c := CocheSim.new()
		c.id = i
		var hueco: int
		if i < jugadores.size():
			var j: Dictionary = jugadores[i]
			c.es_jugador = true
			c.jugador = i
			c.color = j["color"]
			c.nombre = j["nombre"]
			c.configurar(j["mejoras"])
			c.garrafas = j["garrafas"].duplicate()
			c.fuente = j.get("fuente", {})
			c.remoto = bool(j.get("remoto", false))
			hueco = huecos_jug[i]
			jugadores_coches.append(c)
			dispositivos.append(j.get("dispositivo", ""))
		else:
			# los 96 rivales son siempre los mismos y compran sus mejoras
			var k := i - jugadores.size()
			var r: Dictionary = rivales_lista[k % rivales_lista.size()]
			c.rival = k
			c.configurar(r["mejoras"])
			c.garrafas = r["garrafas"].duplicate()
			c.fuente = r if rol != "cliente" else {}
			c.color = Color.html(r["color"])
			c.nombre = r["nombre"]
			c.ia_nervio = r.get("nervio", 0.1)
			c.remoto = rol == "cliente"
			hueco = huecos.pop_back()
			ia.append(c)
		var fila := hueco / 25
		var col := hueco % 25
		c.pos = terreno.punto(-6.0 - fila * 8.0, (col - 12) * 5.0)
		c.yaw = atan2(terreno.dir.x, terreno.dir.z)
		c.ia_yaw = c.yaw
		c.normal_suelo = terreno.normal(c.pos.x, c.pos.z)
		c._orientar()
		coches.append(c)

	_crear_multimesh()
	for c: CocheSim in jugadores_coches:
		_crear_visual(c)
	for i in 14:
		var h := Efectos.humo(28)
		h.emitting = false
		add_child(h)
		humo_pool.append({"nodo": h, "coche": null})
	if demo:
		estado = "corriendo"


func _crear_multimesh() -> void:
	mm_cuerpo = MultiMesh.new()
	mm_cuerpo.transform_format = MultiMesh.TRANSFORM_3D
	mm_cuerpo.use_colors = true
	mm_cuerpo.mesh = ModeloCoche.malla_ia()
	mm_cuerpo.instance_count = ia.size()
	for i in ia.size():
		mm_cuerpo.set_instance_color(i, ia[i].color)
	var a := MultiMeshInstance3D.new()
	a.multimesh = mm_cuerpo
	a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(a)
	mm_ruedas = MultiMesh.new()
	mm_ruedas.transform_format = MultiMesh.TRANSFORM_3D
	mm_ruedas.mesh = ModeloCoche.malla_rueda()
	mm_ruedas.instance_count = ia.size() * 4
	var b := MultiMeshInstance3D.new()
	b.multimesh = mm_ruedas
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(b)


func _crear_visual(c: CocheSim) -> void:
	if c.jugador < visuales.size() and visuales[c.jugador] != null:
		visuales[c.jugador]["nodo"].queue_free()
		for h in visuales[c.jugador]["humos"]:
			h.queue_free()
		visuales[c.jugador]["polvo"].queue_free()
	var nodo := ModeloCoche.construir(c.mejoras, c.color, c.garrafas.size())
	add_child(nodo)
	var humos: Array = []
	for m in nodo.get_meta("puntas"):
		var h := Efectos.humo(56)
		add_child(h)
		humos.append({"p": h, "m": m})
	var polvo := Efectos.polvo()
	add_child(polvo)
	var v := {"nodo": nodo, "humos": humos.map(func(x): return x["p"]), "marcas": humos.map(func(x): return x["m"]),
		"polvo": polvo, "giro_ruedas": 0.0}
	while visuales.size() <= c.jugador:
		visuales.append(null)
	visuales[c.jugador] = v


## Llamar tras comprar en el garaje (o cuando llegan las compras de otro jugador online)
func actualizar_jugador(i: int, mejoras: Dictionary, garrafas: Array) -> void:
	var c: CocheSim = jugadores_coches[i]
	c.configurar(mejoras)
	c.garrafas = garrafas.duplicate()
	_crear_visual(c)


func empezar() -> void:
	estado = "cuenta"
	cuenta = 3.0
	tiempo = 0.0


func restante() -> float:
	return maxf(0.0, DURACION - tiempo)


func _physics_process(dt: float) -> void:
	var corriendo := estado == "corriendo"
	if estado == "cuenta":
		cuenta -= dt
		if cuenta <= 0.0 and rol != "cliente":
			estado = "corriendo"
	if corriendo and not demo:
		tiempo += dt
		if tiempo >= DURACION and rol != "cliente":
			_terminar()
			return

	# controles
	for i in jugadores_coches.size():
		var c: CocheSim = jugadores_coches[i]
		var dev: String = dispositivos[i]
		if c.remoto:
			continue
		if not corriendo:
			c.gas = 0.0
			c.freno = 1.0
			c.giro = 0.0
		elif dev == "bot":   # TODO-TESTEO
			_ia_decidir(c, dt)
		else:
			c.gas = Entrada.valor(dev, "gas")
			c.freno = Entrada.valor(dev, "freno")
			c.giro = Entrada.valor(dev, "giro")
			c.repostar = Entrada.valor(dev, "repostar") > 0.5
			if Entrada.pulsado(dev, "motor"):
				c.pide_motor = true
	for c: CocheSim in ia:
		if c.remoto:
			continue
		if corriendo:
			_ia_decidir(c, dt)
		else:
			c.gas = 0.0
			c.freno = 1.0
			c.giro = 0.0

	var v := clima.viento
	var locales: Array = []
	for c: CocheSim in coches:
		if c.remoto:
			c.seguir_red(dt)
			c.progreso = terreno.a_carrera(c.pos.x, c.pos.z).x
		else:
			c.paso(dt, terreno, v, clima.mult_agarre)
			_limites(c)
			locales.append(c)
	_choques()
	var lider := 0.0
	for c: CocheSim in jugadores_coches:
		lider = maxf(lider, c.progreso)
	if demo and jugadores_coches.is_empty():
		lider = clasificacion[0].progreso if not clasificacion.is_empty() else 0.0
	clima.aplicar(locales, dt, lider, corriendo)

	_orden_t -= dt
	if _orden_t <= 0.0:
		_orden_t = 0.25
		_ordenar()


func _limites(c: CocheSim) -> void:
	var k := terreno.a_carrera(c.pos.x, c.pos.z)
	c.progreso = k.x
	if absf(k.y) > Terreno.BORDE + 50.0:
		var vuelta := -terreno.lado * signf(k.y)
		c.vel += vuelta * 6.0 * get_physics_process_delta_time()
		if c.es_jugador and c.aviso_t <= 0.0:
			c.avisar("¡Te sales del mapa!", 0.8)
	if k.x > Terreno.LARGO - 40.0:
		c.vel.x *= 0.9
		c.vel.z *= 0.9


func _ordenar() -> void:
	clasificacion = coches.duplicate()
	clasificacion.sort_custom(func(a, b): return a.progreso > b.progreso)
	for i in clasificacion.size():
		clasificacion[i].puesto = i + 1


func _choques() -> void:
	_rejilla.clear()
	for c: CocheSim in coches:
		var clave := Vector2i(int(floor(c.pos.x / 4.0)), int(floor(c.pos.z / 4.0)))
		if _rejilla.has(clave):
			_rejilla[clave].append(c)
		else:
			_rejilla[clave] = [c]
	var min_d := RADIO_CHOQUE * 2.0
	for c: CocheSim in coches:
		var cx := int(floor(c.pos.x / 4.0))
		var cz := int(floor(c.pos.z / 4.0))
		for ox in range(-1, 2):
			for oz in range(-1, 2):
				var lista = _rejilla.get(Vector2i(cx + ox, cz + oz))
				if lista == null:
					continue
				for o: CocheSim in lista:
					if o.id <= c.id:
						continue
					var dx := o.pos.x - c.pos.x
					var dz := o.pos.z - c.pos.z
					var d2 := dx * dx + dz * dz
					if d2 >= min_d * min_d or absf(o.pos.y - c.pos.y) > 1.6:
						continue
					var d := sqrt(d2)
					var n := Vector3(dx / d, 0, dz / d) if d > 0.001 else Vector3(1, 0, 0)
					if c.remoto and o.remoto:
						continue
					var kc := 0.0 if c.remoto else (1.0 if o.remoto else 0.5)
					var ko := 0.0 if o.remoto else (1.0 if c.remoto else 0.5)
					var meter := min_d - d
					c.pos -= n * meter * kc
					o.pos += n * meter * ko
					var rel := (o.vel - c.vel).dot(n)
					if rel < 0.0:
						var mc: float = c.st["masa"]
						var mo: float = o.st["masa"]
						var imp := -rel * 1.3 / (mc + mo)
						c.vel -= n * imp * mo * kc * 2.0
						o.vel += n * imp * mc * ko * 2.0


# ------------------------------------------------------------------ IA

func _ia_decidir(c: CocheSim, dt: float) -> void:
	c.ia_t -= dt
	if c.ia_t <= 0.0:
		c.ia_t = rng.randf_range(0.2, 0.35)
		var base := atan2(terreno.dir.x, terreno.dir.z)
		var k := terreno.a_carrera(c.pos.x, c.pos.z)
		if absf(k.y) > 110.0:
			base -= signf(k.y) * 0.5   # lateral + = lado izquierdo: vuelve girando a la derecha
		var mejor := base
		var coste_min := INF
		var mirar := 7.0 + absf(c.vf) * 1.5
		var h0 := terreno.altura(c.pos.x, c.pos.z)
		var debil := 2.5 / float(c.st["acel"])
		for off in [-0.5, -0.25, 0.0, 0.25, 0.5]:
			var a: float = base + off
			var px := c.pos.x + sin(a) * mirar
			var pz := c.pos.z + cos(a) * mirar
			var sube := maxf(0.0, terreno.altura(px, pz) - h0) / mirar
			var coste := sube * 18.0 * debil + terreno.blandura(px, pz) * 2.2 * float(c.st["arena"]) + absf(off) * 0.9
			if coste < coste_min:
				coste_min = coste
				mejor = a
		c.ia_yaw = mejor + rng.randf_range(-1.0, 1.0) * c.ia_nervio
		if c.atascado():
			c.ia_sentido = -c.ia_sentido
	# gasolina: apagar, vaciar garrafa, encender
	var cap: float = c.st["deposito"]
	if c.motor_on and c.combustible < cap * 0.1 and not c.garrafas.is_empty():
		c.pide_motor = true
	if not c.motor_on:
		if c.combustible < cap * 0.97 and not c.garrafas.is_empty():
			c.repostar = true
		else:
			c.repostar = false
			if c.combustible > 0.1:
				c.pide_motor = true
	else:
		c.repostar = false
	var d := wrapf(c.ia_yaw - c.yaw, -PI, PI)
	c.giro = clampf(-d * 2.5, -1.0, 1.0)
	if c.atascado():
		c.gas = 1.0 if c.ia_sentido > 0.0 else 0.0
		c.freno = 0.0 if c.ia_sentido > 0.0 else 1.0
	else:
		c.gas = 1.0
		c.freno = 0.0
		if absf(c.lat_acel) > float(c.st["umbral_vuelco"]) * 0.8:
			c.gas = 0.3
			c.giro *= 0.5


func _terminar() -> void:
	estado = "fin"
	_ordenar()
	for c: CocheSim in coches:
		c.gas = 0.0
		c.freno = 1.0
		# las garrafas que sobran se guardan para la próxima
		if not demo and not c.fuente.is_empty():
			var quedan: Array = []
			for l in c.garrafas:
				if float(l) > 0.05:
					quedan.append(snappedf(float(l), 0.1))
			c.fuente["garrafas"] = quedan
	terminada.emit()


# ------------------------------------------------------------------ visual

func _process(dt: float) -> void:
	for i in ia.size():
		var c: CocheSim = ia[i]
		var tr := c.transformacion()
		mm_cuerpo.set_instance_transform(i, tr)
		var r := 0.42
		var ruedas := [Vector3(0.98, r, 1.25), Vector3(-0.98, r, 1.25), Vector3(0.98, r, -1.25), Vector3(-0.98, r, -1.25)]
		for k in 4:
			var b := Basis(Vector3(0, 0, 1), PI * 0.5).scaled(Vector3(r, 0.34, r))
			mm_ruedas.set_instance_transform(i * 4 + k, tr * Transform3D(b, ruedas[k]))

	for c: CocheSim in jugadores_coches:
		var v: Dictionary = visuales[c.jugador]
		var nodo: Node3D = v["nodo"]
		nodo.transform = c.transformacion()
		v["giro_ruedas"] += c.vf * dt / float(nodo.get_meta("radio"))
		var ruedas: Array = nodo.get_meta("ruedas")
		for k in ruedas.size():
			var piv: Node3D = ruedas[k]
			var delante := k < 2
			piv.rotation = Vector3(v["giro_ruedas"], -c.giro * 0.45 if delante else 0.0, 0)
		var humo_k := float(c.st["humo"]) * (0.35 + 0.65 * c.rpm)
		if c.volcado_t > 0.0:
			humo_k = 0.6
		for j in v["humos"].size():
			var p: GPUParticles3D = v["humos"][j]
			var m: Marker3D = v["marcas"][j]
			p.global_position = m.global_position
			p.amount_ratio = clampf(humo_k / 2.5, 0.05, 1.0)
			p.emitting = c.motor_on or c.volcado_t > 0.0
		var polvo: GPUParticles3D = v["polvo"]
		polvo.global_position = nodo.global_transform * Vector3(0, 0.2, -1.6)
		polvo.emitting = c.en_suelo and (absf(c.vf) > 2.0 or (c.atascado() and c.gas > 0.1))
		polvo.amount_ratio = clampf(0.3 + c.en_arena + absf(c.vf) / 20.0, 0.2, 1.0)

	_humo_t -= dt
	if _humo_t <= 0.0:
		_humo_t = 0.5
		_repartir_humo()
	for e in humo_pool:
		var c: CocheSim = e["coche"]
		var h: GPUParticles3D = e["nodo"]
		if c == null:
			h.emitting = false
			continue
		h.global_position = c.transformacion() * Vector3(-0.9, 2.3, 0.45)
		h.amount_ratio = clampf(float(c.st["humo"]) * (0.3 + 0.7 * c.rpm) / 2.5, 0.05, 1.0)
		h.emitting = c.motor_on


## Las 14 columnas de humo de la IA van a los rivales más cercanos a algún jugador
func _repartir_humo() -> void:
	var refs: Array = []
	for c: CocheSim in jugadores_coches:
		refs.append(c.pos)
	if refs.is_empty() and not clasificacion.is_empty():
		refs.append(clasificacion[min(10, clasificacion.size() - 1)].pos)
	if refs.is_empty():
		return
	var cerca := ia.duplicate()
	cerca.sort_custom(func(a, b):
		var da := INF
		var db := INF
		for r in refs:
			da = minf(da, a.pos.distance_squared_to(r))
			db = minf(db, b.pos.distance_squared_to(r))
		return da < db)
	for i in humo_pool.size():
		humo_pool[i]["coche"] = cerca[i] if i < cerca.size() else null


# ------------------------------------------------------------------ red

const ESTADOS := ["espera", "cuenta", "corriendo", "fin"]


## Anfitrión → todos: reloj, clima y los 100 coches
func empaquetar() -> PackedByteArray:
	var a := PackedFloat32Array([float(ESTADOS.find(estado)), cuenta, tiempo])
	a.append_array(clima.estado_red())
	for c: CocheSim in coches:
		c.empaquetar(a)
	return a.to_byte_array()


func aplicar_snapshot(b: PackedByteArray) -> void:
	var a := b.to_float32_array()
	if a.size() < 7:
		return
	var e := int(a[0])
	if e >= 0 and e < ESTADOS.size() and estado != "fin":
		estado = ESTADOS[e]
	cuenta = a[1]
	tiempo = a[2]
	var i := clima.aplicar_red(a, 3)
	for c: CocheSim in coches:
		if i + CocheSim.TAM_RED > a.size():
			break
		if c.remoto:
			c.desempaquetar(a, i)
		i += CocheSim.TAM_RED


## Cliente → anfitrión: su propio coche
func empaquetar_propio() -> PackedByteArray:
	var a := PackedFloat32Array()
	jugadores_coches[mi_jugador].empaquetar(a)
	return a.to_byte_array()


func aplicar_coche(indice: int, b: PackedByteArray) -> void:
	if indice < 0 or indice >= jugadores_coches.size():
		return
	var a := b.to_float32_array()
	if a.size() >= CocheSim.TAM_RED:
		jugadores_coches[indice].desempaquetar(a, 0)


func terminar_remoto() -> void:
	estado = "fin"
	_ordenar()
	for c: CocheSim in jugadores_coches:
		if not c.remoto and not c.fuente.is_empty():
			var quedan: Array = []
			for l in c.garrafas:
				if float(l) > 0.05:
					quedan.append(snappedf(float(l), 0.1))
			c.fuente["garrafas"] = quedan
