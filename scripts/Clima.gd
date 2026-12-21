class_name Clima
extends Node3D
## Tiempo de la carrera: cielo, niebla, viento con rachas, remolinos de arena y rayos.
## También aplica sus efectos a los coches (los levanta por los aires).

enum Tipo {DESPEJADO, VENDAVAL, ARENA, TORMENTA, NOCHE}
const NOMBRES := ["Despejado", "Vendaval", "Tormenta de arena", "Tormenta eléctrica", "Noche"]
const CONSEJOS := ["Sol y calor. Ideal para correr.",
	"Rachas fuertes: el viento te empuja de lado.",
	"Visibilidad mínima y remolinos que te sacan volando. El lastre y el antivuelco ayudan.",
	"Lluvia y rayos. La arena mojada se hunde menos, pero agarra peor.",
	"De noche no se ve nada sin faros. Compra luces en CARROCERÍA: las largas ven más lejos."]

var tipo := Tipo.DESPEJADO
var terreno: Terreno
var rng := RandomNumberGenerator.new()
var entorno: Environment
var sol: DirectionalLight3D
var cielo: ShaderMaterial
var cielo_simple: ProceduralSkyMaterial
var interior := 0.0            # 0..1 dentro de la cueva (luz azul y oscura)
var calido := 0.0             # 1 = el interior es la cantera (luz de lámparas, ámbar)
var despeje := 0.0            # 0..1 menos niebla (cerca de las canteras, para ver la cúpula)
var polvo := 0.0
var _densidad_base := 0.0016               # 0..1 dentro de la tormenta de arena móvil
var _amb_base := [Environment.AMBIENT_SOURCE_SKY, Color.WHITE, 0.4]
var t := 0.0
var n_racha := FastNoiseLite.new()
var dir_base := Vector2(1, 0)
var fuerza_base := 1.0
var amplitud_racha := 1.0
var viento := Vector2.ZERO
var fuerza := 0.0
var mult_agarre := 1.0
var remolinos: Array = []   # {"pos": Vector2, "vel": Vector2, "vida": float, "nodo": Node3D}
var rayo_t := 6.0
var destello := 0.0
var trueno_pendiente: Array = []   # [segundos, intensidad]
var trueno := 0.0                  # lo lee el audio
var _energia_sol := 1.0
var _rayo_nodo: MeshInstance3D
var _rayo_vida := 0.0
var _comprobar_t := 0.0
var color_niebla := Color.WHITE
var remoto := false          # en un cliente online el viento, remolinos y rayos los manda el anfitrión
signal rayo(pos: Vector3)


## Cielo estilo PS2: degradado cenit/medio/horizonte, franja de bruma cálida, sol con halo
## y nubes de bandas que se mueven despacio
const SHADER_CIELO := """
shader_type sky;
uniform vec3 cenit : source_color = vec3(0.08, 0.27, 0.7);
uniform vec3 medio : source_color = vec3(0.3, 0.55, 0.9);
uniform vec3 horizonte : source_color = vec3(0.72, 0.84, 0.95);
uniform vec3 bruma : source_color = vec3(0.96, 0.88, 0.74);
uniform vec3 col_nubes : source_color = vec3(0.95, 0.96, 1.0);
uniform vec3 suelo : source_color = vec3(0.6, 0.55, 0.5);
uniform float nubes = 0.35;
float h1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1.0, 0.0)), f.x), mix(h1(i + vec2(0.0, 1.0)), h1(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * ruido(p);
		p = p * 2.07 + vec2(3.1, 1.7);
		a *= 0.5;
	}
	return v;
}
void sky() {
	vec3 d = EYEDIR;
	float y = d.y;
	if (y < 0.0) {
		COLOR = mix(horizonte, suelo, clamp(-y * 4.0, 0.0, 1.0));
	} else {
		vec3 c = mix(horizonte, medio, smoothstep(0.0, 0.22, y));
		c = mix(c, cenit, smoothstep(0.18, 0.9, y));
		c = mix(c, bruma, exp(-y * 16.0) * 0.55);
		// nubes en un plano alto
		vec2 p = d.xz / (y + 0.08) * 0.9 + vec2(TIME * 0.006, TIME * 0.002);
		float n = fbm(p * 1.4);
		n = mix(n, fbm(vec2(p.x * 0.6, p.y * 2.4)), 0.4);
		float cl = smoothstep(0.62 - nubes * 0.3, 0.9 - nubes * 0.2, n) * smoothstep(0.0, 0.25, y);
		vec3 sombra_nube = col_nubes * 0.78;
		c = mix(c, mix(sombra_nube, col_nubes, smoothstep(0.6, 0.95, n)), cl * 0.85);
		// sol
		float s = max(dot(d, LIGHT0_DIRECTION), 0.0);
		c += LIGHT0_COLOR * (pow(s, 900.0) * 3.0 + pow(s, 14.0) * 0.18 + pow(s, 3.0) * 0.05) * (1.0 - cl * 0.7);
		COLOR = c;
	}
}
"""


func configurar(tp: int, semilla: int, ter: Terreno, sombras: bool) -> void:
	tipo = tp
	terreno = ter
	rng.seed = semilla
	n_racha.seed = semilla
	n_racha.frequency = 0.35
	var ang := atan2(terreno.lado.z, terreno.lado.x) + rng.randf_range(-0.8, 0.8)
	if rng.randf() < 0.5:
		ang += PI
	dir_base = Vector2(cos(ang), sin(ang))

	entorno = Environment.new()
	var sky := Sky.new()
	if Datos.compatible:
		cielo_simple = ProceduralSkyMaterial.new()
		sky.sky_material = cielo_simple
	else:
		cielo = ShaderMaterial.new()
		var sh_cielo := Shader.new()
		sh_cielo.code = SHADER_CIELO
		cielo.shader = Datos.cache_shader(sh_cielo)
		sky.sky_material = cielo
	entorno.background_mode = Environment.BG_SKY
	entorno.sky = sky
	entorno.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	entorno.ambient_light_energy = 0.4
	entorno.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	entorno.tonemap_exposure = 0.82
	entorno.adjustment_enabled = true
	entorno.adjustment_saturation = 1.08
	entorno.adjustment_contrast = 1.1
	entorno.fog_enabled = true
	entorno.fog_sky_affect = 0.4
	var we := WorldEnvironment.new()
	we.environment = entorno
	add_child(we)

	sol = DirectionalLight3D.new()
	sol.rotation = Vector3(deg_to_rad(-27), rng.randf() * TAU, 0)   # sol bajo: sombras largas en las dunas
	sol.shadow_enabled = sombras
	sol.directional_shadow_max_distance = 45.0
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(sol)

	match tipo:
		Tipo.DESPEJADO:
			_cielo(Color(0.08, 0.27, 0.7), Color(0.72, 0.84, 0.95), Color(1.0, 0.88, 0.72), 0.95, Color(0.84, 0.8, 0.74), 0.0016,
				Color(0.3, 0.55, 0.9), Color(0.96, 0.88, 0.74), 0.35)
			fuerza_base = 1.5
			amplitud_racha = 1.5
		Tipo.VENDAVAL:
			_cielo(Color(0.2, 0.38, 0.66), Color(0.82, 0.78, 0.7), Color(1.0, 0.9, 0.74), 0.95, Color(0.8, 0.74, 0.64), 0.0042,
				Color(0.45, 0.6, 0.8), Color(0.9, 0.76, 0.56), 0.6)
			fuerza_base = 8.0
			amplitud_racha = 9.0
		Tipo.ARENA:
			_cielo(Color(0.5, 0.36, 0.24), Color(0.84, 0.56, 0.3), Color(1.0, 0.7, 0.4), 0.6, Color(0.78, 0.5, 0.26), 0.02,
				Color(0.7, 0.48, 0.28), Color(0.86, 0.58, 0.3), 0.9)
			fuerza_base = 13.0
			amplitud_racha = 14.0
			entorno.ambient_light_energy = 0.6
		Tipo.TORMENTA:
			_cielo(Color(0.1, 0.12, 0.2), Color(0.34, 0.36, 0.42), Color(0.7, 0.75, 0.9), 0.35, Color(0.3, 0.32, 0.38), 0.0075,
				Color(0.2, 0.22, 0.3), Color(0.4, 0.38, 0.4), 1.0)
			fuerza_base = 6.0
			amplitud_racha = 6.0
			mult_agarre = 0.85
			terreno.poner_mojado(0.8)
			entorno.ambient_light_energy = 0.55
		Tipo.NOCHE:
			# luna alta y fría, casi sin luz ambiente: sin faros se ve muy poco
			_cielo(Color(0.005, 0.012, 0.04), Color(0.05, 0.07, 0.13), Color(0.5, 0.6, 0.95), 0.13, Color(0.02, 0.025, 0.045), 0.0045,
				Color(0.02, 0.03, 0.07), Color(0.07, 0.08, 0.13), 0.25)
			sol.rotation = Vector3(deg_to_rad(-55), sol.rotation.y, 0)
			fuerza_base = 2.0
			amplitud_racha = 2.0
			entorno.ambient_light_energy = 0.04
			entorno.tonemap_exposure = 0.95
	_energia_sol = sol.light_energy
	color_niebla = entorno.fog_light_color

	_rayo_nodo = MeshInstance3D.new()
	var mr := StandardMaterial3D.new()
	mr.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mr.albedo_color = Color(0.85, 0.9, 1.0)
	mr.cull_mode = BaseMaterial3D.CULL_DISABLED
	_rayo_nodo.material_override = mr
	_rayo_nodo.visible = false
	_rayo_nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_rayo_nodo)


func _cielo(arriba: Color, horizonte: Color, luz: Color, energia: float, niebla: Color, densidad: float,
		medio: Color, bruma: Color, nubes: float) -> void:
	# cada mapa tiñe el horizonte y la niebla con su polvo (blanco en las salinas, rojo en el cañón…)
	if terreno and not terreno.mapa.is_empty() and tipo != Tipo.NOCHE:
		var bm: Color = terreno.mapa["bruma"]
		horizonte = horizonte.lerp(bm, 0.35)
		niebla = niebla.lerp(bm, 0.45)
		bruma = bruma.lerp(bm, 0.4)
	if cielo_simple:
		cielo_simple.sky_top_color = arriba
		cielo_simple.sky_horizon_color = horizonte
		cielo_simple.ground_horizon_color = horizonte
		cielo_simple.ground_bottom_color = niebla.darkened(0.25)
		# fondo de color liso y luz ambiente fija: no depende de pintar el cielo
		entorno.background_mode = Environment.BG_COLOR
		entorno.background_color = arriba.lerp(horizonte, 0.45)
		entorno.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		entorno.ambient_light_color = arriba.lerp(horizonte, 0.5).lerp(Color.WHITE, 0.3)
		entorno.ambient_light_energy = 0.45
	else:
		cielo.set_shader_parameter("cenit", arriba)
		cielo.set_shader_parameter("medio", medio)
		cielo.set_shader_parameter("horizonte", horizonte)
		cielo.set_shader_parameter("bruma", bruma)
		cielo.set_shader_parameter("nubes", nubes)
		cielo.set_shader_parameter("col_nubes", horizonte.lerp(Color.WHITE, 0.6) if nubes < 0.8 else horizonte.darkened(0.15))
		cielo.set_shader_parameter("suelo", niebla.darkened(0.25))
	sol.light_color = luz
	sol.light_energy = energia
	entorno.fog_light_color = niebla
	entorno.fog_density = densidad
	_densidad_base = densidad
	if Datos.compatible:
		# sin niebla, sin ajustes de color ni tonemap: en algunas gráficas lo dejaban todo color niebla
		entorno.fog_enabled = false
		entorno.adjustment_enabled = false
		entorno.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		entorno.tonemap_exposure = 1.0
	_amb_base = [entorno.ambient_light_source, entorno.ambient_light_color, entorno.ambient_light_energy]


func nombre() -> String:
	return NOMBRES[tipo]


## Partículas privadas que siguen a cada cámara
func particulas_camara() -> Array:
	var lista: Array = []
	match tipo:
		Tipo.VENDAVAL:
			lista.append(Efectos.arena_viento(90, Color(0.88, 0.72, 0.5, 0.25)))
		Tipo.ARENA:
			lista.append(Efectos.arena_viento(260, Color(0.85, 0.56, 0.3, 0.45)))
		Tipo.TORMENTA:
			lista.append(Efectos.lluvia(420))
	return lista


func _process(dt: float) -> void:
	t += dt
	if not remoto:
		var r := n_racha.get_noise_1d(t) * 0.5 + 0.5
		fuerza = fuerza_base + r * r * amplitud_racha
		var giro := n_racha.get_noise_1d(t * 0.3 + 100.0) * 0.5
		viento = dir_base.rotated(giro) * fuerza

	# relámpagos
	if destello > 0.0:
		destello = maxf(0.0, destello - dt * 5.0)
	sol.light_energy = (_energia_sol + destello * 3.5) * (1.0 - 0.9 * interior)
	entorno.fog_light_color = color_niebla.lerp(Color(0.8, 0.85, 1.0), destello * 0.6).lerp(Color(0.05, 0.1, 0.22).lerp(Color(0.22, 0.14, 0.07), calido), interior).lerp(Color(0.72, 0.55, 0.35), polvo)
	if polvo > 0.01 or despeje > 0.001 or absf(entorno.fog_density - _densidad_base) > 0.0001:
		entorno.fog_density = _densidad_base * (1.0 - 0.75 * despeje) + polvo * 0.035
	if interior > 0.01:
		# bajo el techo de la cueva: luz ambiente azul y tenue
		entorno.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		entorno.ambient_light_color = Color(0.55, 0.62, 0.75).lerp(Color(0.18, 0.32, 0.75).lerp(Color(1.0, 0.7, 0.42), calido), interior)
		entorno.ambient_light_energy = lerpf(float(_amb_base[2]), 0.55, interior)
	elif entorno.ambient_light_source != _amb_base[0] or entorno.ambient_light_energy != _amb_base[2]:
		entorno.ambient_light_source = _amb_base[0]
		entorno.ambient_light_color = _amb_base[1]
		entorno.ambient_light_energy = _amb_base[2]
	if _rayo_vida > 0.0:
		_rayo_vida -= dt
		_rayo_nodo.visible = _rayo_vida > 0.0 and fmod(_rayo_vida, 0.08) > 0.03
	trueno = maxf(0.0, trueno - dt * 0.6)
	for i in range(trueno_pendiente.size() - 1, -1, -1):
		trueno_pendiente[i][0] -= dt
		if trueno_pendiente[i][0] <= 0.0:
			trueno = maxf(trueno, trueno_pendiente[i][1])
			trueno_pendiente.remove_at(i)

	for rm in remolinos:
		var n: Node3D = rm["nodo"]
		var p: Vector2 = rm["pos"]
		n.position = Vector3(p.x, terreno.altura(p.x, p.y), p.y)
		n.rotate_y(dt * 2.5)


## Efectos sobre los coches. lideres_avance = avance del jugador más adelantado (para colocar remolinos)
func aplicar(coches: Array, dt: float, lideres_avance: float, corriendo: bool) -> void:
	if not corriendo:
		return
	# rachas que levantan a los coches ligeros
	_comprobar_t -= dt
	if _comprobar_t <= 0.0:
		_comprobar_t = 0.5
		for c: CocheSim in coches:
			if not c.en_suelo or c.volcado_t > 0.0:
				continue
			var umbral := 13.0 + 7.0 * float(c.st["lastre"]) + 4.0 * float(c.st["antivuelco"])
			var exceso := fuerza - umbral
			if exceso > 0.0 and rng.randf() < 0.12 * exceso / 4.0:
				var d3 := Vector3(viento.x, 0, viento.y).normalized()
				c.lanzar(Vector3(0, 3.0 + exceso * 0.45, 0) + d3 * exceso * 0.5,
					Vector3(rng.randf_range(-1, 1), rng.randf_range(-2, 2), rng.randf_range(-1, 1)) * (0.6 + exceso * 0.1),
					"¡RÁFAGA! ¡VUELAS!")

	if tipo == Tipo.ARENA:
		_remolinos(coches, dt, lideres_avance)
	if tipo == Tipo.TORMENTA and not remoto:
		rayo_t -= dt
		if rayo_t <= 0.0:
			rayo_t = rng.randf_range(3.5, 8.0)
			_rayo(coches)


func _remolinos(coches: Array, dt: float, lideres_avance: float) -> void:
	while remolinos.size() < 5 and not remoto:
		var av := lideres_avance + rng.randf_range(30.0, 170.0)
		var la := rng.randf_range(-80.0, 80.0)
		var p := terreno.punto(av, la)
		remolinos.append({"pos": Vector2(p.x, p.z), "vel": Vector2.from_angle(rng.randf() * TAU) * 2.0,
			"vida": rng.randf_range(18.0, 30.0), "nodo": _nodo_remolino()})
	for i in range(remolinos.size() - 1, -1, -1):
		var rm: Dictionary = remolinos[i]
		rm["vida"] -= dt
		var c2: Vector2 = terreno.a_carrera(rm["pos"].x, rm["pos"].y)
		if remoto:
			continue
		if rm["vida"] <= 0.0 or c2.x < lideres_avance - 120.0:
			rm["nodo"].queue_free()
			remolinos.remove_at(i)
			continue
		rm["vel"] = (rm["vel"] as Vector2).rotated(rng.randf_range(-0.6, 0.6) * dt)
		rm["pos"] += (rm["vel"] + viento * 0.15) * dt
	for c: CocheSim in coches:
		if c.volcado_t > 0.0:
			continue
		var p2 := Vector2(c.pos.x, c.pos.z)
		for rm in remolinos:
			var d: float = p2.distance_to(rm["pos"])
			if d < 9.0:
				var k := (1.0 - d / 9.0) / float(c.st["masa"])
				var hacia: Vector2 = (rm["pos"] - p2).normalized()
				var tang := Vector2(-hacia.y, hacia.x)
				var imp := Vector3(tang.x * 9.0 + hacia.x * 3.0, 22.0, tang.y * 9.0 + hacia.y * 3.0) * k * dt
				if c.en_suelo:
					if k > 0.25:
						c.lanzar(Vector3(0, 6.0 * k, 0) + imp * 10.0, Vector3(0, 6.0 * k, rng.randf_range(-2, 2)), "¡REMOLINO!")
				else:
					c.vel += imp
					c.giro_aire.y += 5.0 * k * dt


func _nodo_remolino() -> Node3D:
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 7.0
	cm.bottom_radius = 1.6
	cm.height = 32.0
	cm.radial_segments = 14
	cm.rings = 4
	cm.cap_top = false
	cm.cap_bottom = false
	mi.mesh = cm
	mi.position.y = 16.0
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
uniform vec4 color : source_color = vec4(0.82, 0.58, 0.32, 0.55);
float h(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p){ vec2 i = floor(p); vec2 f = fract(p); f = f*f*(3.0-2.0*f);
	return mix(mix(h(i), h(i+vec2(1,0)), f.x), mix(h(i+vec2(0,1)), h(i+vec2(1,1)), f.x), f.y); }
void fragment(){
	vec2 uv = UV * vec2(6.0, 3.0) + vec2(TIME * 1.7, -TIME * 0.6);
	float a = n(uv) * 0.6 + n(uv * 2.3) * 0.4;
	float borde = smoothstep(0.0, 0.15, UV.y) * smoothstep(1.0, 0.7, UV.y);
	ALBEDO = color.rgb;
	ALPHA = color.a * smoothstep(0.35, 0.8, a) * borde;
}
"""
	var m := ShaderMaterial.new()
	m.shader = Datos.cache_shader(sh)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	add_child(n)
	return n


func _rayo(coches: Array) -> void:
	if coches.is_empty():
		return
	var objetivo: CocheSim = coches[rng.randi() % coches.size()]
	var off := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, 16.0)
	var x := objetivo.pos.x + off.x
	var z := objetivo.pos.z + off.y
	var y := terreno.altura(x, z)
	rayo_en(Vector3(x, y, z), coches)
	rayo.emit(Vector3(x, y, z))


## Cae un rayo en "p": lo dibuja y lanza a los coches de la lista que estén cerca
func rayo_en(p: Vector3, coches: Array) -> void:
	var x := p.x
	var z := p.z
	_dibujar_rayo(p)
	destello = 1.0
	trueno_pendiente.append([rng.randf_range(0.2, 1.2), 1.0])
	for c: CocheSim in coches:
		var d := Vector2(c.pos.x - x, c.pos.z - z).length()
		if d < 6.0 and c.volcado_t <= 0.0:
			var dirx := Vector2(c.pos.x - x, c.pos.z - z).normalized()
			c.lanzar(Vector3(dirx.x * 6.0, 9.0, dirx.y * 6.0),
				Vector3(rng.randf_range(-3, 3), rng.randf_range(-3, 3), rng.randf_range(-3, 3)), "¡RAYO!")


func _dibujar_rayo(suelo: Vector3) -> void:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p := suelo + Vector3(rng.randf_range(-10, 10), 120.0, rng.randf_range(-10, 10))
	var pasos := 12
	for i in pasos:
		var k := float(i + 1) / pasos
		var sig := p.lerp(suelo, 1.0 / float(pasos - i))
		if i < pasos - 1:
			sig += Vector3(rng.randf_range(-4, 4), 0, rng.randf_range(-4, 4)) * (1.0 - k)
		var w := 0.6 * (1.2 - k * 0.6)
		for eje in [Vector3(w, 0, 0), Vector3(0, 0, w)]:
			s.add_vertex(p - eje)
			s.add_vertex(p + eje)
			s.add_vertex(sig + eje)
			s.add_vertex(p - eje)
			s.add_vertex(sig + eje)
			s.add_vertex(sig - eje)
		p = sig
	_rayo_nodo.mesh = s.commit()
	_rayo_vida = 0.35
	_rayo_nodo.visible = true


# ------------------------------------------------------------------ red

func estado_red() -> PackedFloat32Array:
	var a := PackedFloat32Array([viento.x, viento.y, fuerza, float(remolinos.size())])
	for rm in remolinos:
		a.append(rm["pos"].x)
		a.append(rm["pos"].y)
	return a


func aplicar_red(a: PackedFloat32Array, desde: int) -> int:
	viento = Vector2(a[desde], a[desde + 1])
	fuerza = a[desde + 2]
	var n := int(a[desde + 3])
	var i := desde + 4
	while remolinos.size() < n:
		remolinos.append({"pos": Vector2.ZERO, "vel": Vector2.ZERO, "vida": 99.0, "nodo": _nodo_remolino()})
	while remolinos.size() > n:
		remolinos.pop_back()["nodo"].queue_free()
	for k in n:
		remolinos[k]["pos"] = Vector2(a[i], a[i + 1])
		i += 2
	return i
