extends TextureRect
## Taller en 3D: el coche en una plataforma giratoria dentro de una nave a oscuras, con un foco encima.
## Tiene su propio mundo (no usa el de la carrera). GarajeUI le dice qué coche enseñar, en qué hueco de la
## pantalla encuadrarlo y qué pieza se está mirando: la cámara la busca y la pieza parpadea.

const M := preload("res://scripts/Malla.gd")
const Piezas := preload("res://scripts/Piezas.gd")
const Motor3D := preload("res://scripts/Motor3D.gd")
const Andante := preload("res://scripts/Andante.gd")
const Remolque := preload("res://scripts/Remolque.gd")

var sv: SubViewport
var cam: Camera3D
var plato: Node3D
var coche: Node3D
var caja := AABB()
var hueco := Rect2(0, 0, 100, 100)     # zona de la pantalla (px de esta vista) donde tiene que caber el coche
var hueco_rel := Rect2()               # lo mismo pero en tanto por uno (menú)
var giro := 0.6
var nivel := 0                         # 0 nave de chapa · 1 taller apañado · 2 box de equipo (según NEGOCIO)

var con_cartel := true             # en el menú sobra: ya está el logo
var _k := 0
var _cfg := {}
var _vida = null                  # Andante.gd de los que se mueven (robots, tren, alas…)
var _dist := 9.0
var _cen := Vector3(0, 0.9, 0)
var _incl := 0.24
var _vel := 0.35                 # velocidad de giro actual
var _quieto := 0.0               # segundos sin girar solo (tras mover con el dedo o enfocar una pieza)
var _yaw_obj := INF              # ángulo al que se está girando para enseñar una pieza
var _zoom := 1.0
var _zoom_obj := 1.0
var _cen_obj := Vector3.INF
var _alto_obj := 0.24
var _y0 := 0.0                   # altura del coche parado
var _bote := 0.0
var _bote_v := 0.0
var _pop := 0.0
var _brillo: MeshInstance3D
var _mat_brillo: ShaderMaterial
var _brillo_t := 0.0
var _chispas: GPUParticles3D
var _caballete: Node3D
var _motor: MeshInstance3D
var _k_motor := ""
var modo_motor := false
var _t := 0.0
var _esc := 1.0                  # tamaño de la nave: crece con los coches gigantes
var _nave: Node3D                # suelo y paredes
var _trastos: Node3D             # lo del fondo: no crece, solo se aleja con la pared
var _disco: Node3D
var _env: Environment
var _fijas: Array = []           # luces: [nodo, posición, alcance]
var _id_foco := ""
var _mm := 0.0                   # 0 mira al coche · 1 mira al motor
var _foco: SpotLight3D
var _contras: Array = []
var _corre := 0.0              # lo que se desplaza el coche para enseñar un remolque
var _destello := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var movil := OS.has_feature("mobile")
	sv = SubViewport.new()
	sv.own_world_3d = true
	sv.audio_listener_enable_3d = false
	sv.msaa_3d = Viewport.MSAA_2X
	sv.scaling_3d_scale = 0.8 if movil else 1.0
	if Datos.compatible:
		sv.msaa_3d = Viewport.MSAA_DISABLED
		sv.scaling_3d_scale = 1.0
		sv.use_hdr_2d = false
	sv.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(sv)
	texture = sv.get_texture()
	_montar_nave()
	cam = Camera3D.new()
	cam.fov = 34.0
	cam.near = 0.2
	cam.far = 90.0
	sv.add_child(cam)
	cam.current = true


func _mat(tex: String, esc: Vector2, tinte := Color.WHITE, rug := 0.9, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://texturas/%s.png" % tex)
	m.albedo_color = tinte
	m.uv1_scale = Vector3(esc.x, esc.y, 1)
	m.roughness = rug
	m.metallic = metal
	return m


func _plano(pos: Vector3, tam: Vector2, giro_g: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = tam
	q.material = mat
	mi.mesh = q
	mi.position = pos
	mi.rotation_degrees = giro_g
	_nave.add_child(mi)
	return mi


func _letrero(t: String, pos: Vector3, giro_g: Vector3, tam: float, col: Color) -> void:
	var l := Label3D.new()
	l.text = t
	l.font_size = 96
	l.pixel_size = tam / 96.0
	l.modulate = col
	l.outline_size = 0
	l.position = pos
	l.rotation_degrees = giro_g
	l.shaded = true
	_trastos.add_child(l)


func _montar_nave() -> void:
	var env := WorldEnvironment.new()
	var en := Environment.new()
	var sky := Sky.new()
	var ps := ProceduralSkyMaterial.new()
	ps.sky_top_color = Color(0.5, 0.56, 0.66)
	ps.sky_horizon_color = Color(0.3, 0.32, 0.38)
	ps.ground_horizon_color = Color(0.12, 0.11, 0.11)
	ps.ground_bottom_color = Color(0.04, 0.035, 0.03)
	sky.sky_material = ps
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	en.background_mode = Environment.BG_COLOR
	en.background_color = Color(0.012, 0.014, 0.02)
	en.sky = sky
	en.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	en.ambient_light_color = Color(0.5, 0.6, 0.85)
	en.ambient_light_energy = 0.17
	en.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	en.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	en.tonemap_exposure = 1.0
	en.fog_enabled = true              # el fondo se hunde en la oscuridad
	en.fog_light_color = Color(0.03, 0.04, 0.065)
	en.fog_light_energy = 1.0
	en.fog_sun_scatter = 0.0
	en.fog_density = 0.035
	env.environment = en
	_env = en
	sv.add_child(env)
	_nave = Node3D.new()
	sv.add_child(_nave)
	_trastos = Node3D.new()
	sv.add_child(_trastos)

	# nave: suelo, fondo, laterales y techo (el fondo y los lados se alejan si el coche es enorme)
	var tinte: Color = [Color(0.5, 0.55, 0.58), Color(0.42, 0.56, 0.7), Color(0.75, 0.78, 0.82)][nivel]
	var suelo := _mat("hormigon", Vector2(5, 4.5), [Color(0.55, 0.52, 0.5), Color(0.42, 0.48, 0.56), Color(0.3, 0.33, 0.38)][nivel], [0.8, 0.45, 0.25][nivel])
	_plano(Vector3(0, 0, -2), Vector2(30, 26), Vector3(-90, 0, 0), suelo)
	_plano(Vector3(0, 3.6, -9), Vector2(26, 7.2), Vector3.ZERO, _mat("chapa", Vector2(6, 1.7), tinte, 0.7, 0.15))
	_plano(Vector3(12, 3.6, 0), Vector2(22, 7.2), Vector3(0, -90, 0), _mat("chapa", Vector2(5, 1.7), tinte, 0.7, 0.15))
	_plano(Vector3(-12, 3.6, 0), Vector2(22, 7.2), Vector3(0, 90, 0), _mat("chapa", Vector2(5, 1.7), tinte, 0.7, 0.15))
	# zócalo de obra pintado
	var zoc: Color = [Color(0.2, 0.75, 0.7), Color(1.0, 0.62, 0.15), Color(0.95, 0.2, 0.14)][nivel]
	_plano(Vector3(0, 0.65, -8.98), Vector2(26, 1.3), Vector3.ZERO, _mat("asfalto", Vector2(8, 0.5), zoc, 0.8))
	_montar_trastos()

	# luces: un foco fuerte sobre la plataforma, contraluz cálido por detrás y un relleno flojo delante
	_foco = SpotLight3D.new()
	_foco.position = Vector3(1.6, 8.6, 4.6)
	_foco.light_color = Color(1.0, 0.97, 0.91)
	_foco.light_energy = 34.0
	_foco.spot_range = 17.0
	_foco.spot_angle = 27.0
	_foco.spot_angle_attenuation = 1.6
	_foco.shadow_enabled = not Datos.graficos_bajos
	sv.add_child(_foco)
	_foco.look_at(Vector3(0, 0.3, 0.2))
	var contra := SpotLight3D.new()
	contra.position = Vector3(-6.5, 5.2, -5.6)
	contra.light_color = Color(1.0, 0.62, 0.28)
	contra.light_energy = 26.0
	contra.spot_range = 14.0
	contra.spot_angle = 34.0
	sv.add_child(contra)
	contra.look_at(Vector3(0, 0.8, 0))
	_contras.append(contra)
	var frio := SpotLight3D.new()
	frio.position = Vector3(7.5, 4.6, -4.4)
	frio.light_color = Color(0.4, 0.62, 1.0)
	frio.light_energy = 16.0
	frio.spot_range = 14.0
	frio.spot_angle = 32.0
	sv.add_child(frio)
	frio.look_at(Vector3(0, 0.8, 0))
	_contras.append(frio)

	for l in [_foco, contra, frio]:
		_fijas.append([l, l.position, l.spot_range])

	# plataforma giratoria
	plato = Node3D.new()
	sv.add_child(plato)
	var s := M.new()
	M.t(s, Vector3(0, 0, 0), Vector3(0, 0.1, 0), 3.05, 3.0, Color(0.5, 0.52, 0.56), 40, M.METAL, M.DIAMANTE)
	for k in 28:
		var a := k * TAU / 28.0
		var b := (k + 0.55) * TAU / 28.0
		s.cuad(Vector3(cos(a) * 2.76, 0.106, sin(a) * 2.76), Vector3(cos(b) * 2.76, 0.106, sin(b) * 2.76), Vector3(cos(b) * 2.96, 0.106, sin(b) * 2.96), Vector3(cos(a) * 2.96, 0.106, sin(a) * 2.96),
			Color(1.0, 0.74, 0.1), M.LISA, Vector3(0, 1, 0))
	_disco = Node3D.new()
	plato.add_child(_disco)
	_malla(s, _disco)
	var ss := M.new()
	M.t(ss, Vector3(0, 0, 0), Vector3(0, 0.05, 0), 3.3, 3.25, Color(0.13, 0.13, 0.14), 40, M.METAL)
	_malla(ss, _nave)

	# caballete de motores: solo se ve en la pestaña MOTOR
	_caballete = Node3D.new()
	_caballete.visible = false
	sv.add_child(_caballete)
	var c := M.new()
	var amar := Color(1.0, 0.72, 0.1)
	for x in [-0.42, 0.42]:
		M.b(c, Vector3(x, 0.07, 0), Vector3(0.09, 0.09, 1.0), amar, 0, 0, 0, false, M.METAL)
		M.t(c, Vector3(x, 0.1, 0), Vector3(x * 0.86, 0.62, 0), 0.045, 0.045, amar, 10, M.METAL)
		for z in [-0.46, 0.46]:
			M.t(c, Vector3(x - 0.03, 0.05, z), Vector3(x + 0.03, 0.05, z), 0.06, 0.06, Color(0.15, 0.15, 0.16), 12)
	M.b(c, Vector3(0, 0.07, 0), Vector3(0.84, 0.07, 0.09), amar, 0, 0, 0, false, M.METAL)
	M.b(c, Vector3(0, 0.63, 0), Vector3(0.9, 0.05, 0.3), Color(0.3, 0.31, 0.34), 0, 0, 0, false, M.METAL)
	_malla(c, _caballete)
	_motor = MeshInstance3D.new()
	_motor.material_override = ModeloCoche.material_rueda()
	_motor.position.y = 0.66
	_caballete.add_child(_motor)
	var luz_m := OmniLight3D.new()
	luz_m.position = Vector3(0.9, 2.1, 1.5)
	luz_m.light_color = Color(1.0, 0.96, 0.9)
	luz_m.light_energy = 4.2
	luz_m.omni_range = 4.2
	_caballete.add_child(luz_m)

	# chispas de soldar al montar algo
	_chispas = GPUParticles3D.new()
	_chispas.amount = 90
	_chispas.lifetime = 0.8
	_chispas.one_shot = true
	_chispas.explosiveness = 0.85
	_chispas.emitting = false
	_chispas.visibility_aabb = AABB(Vector3(-5, -3, -5), Vector3(10, 8, 10))
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 80.0
	pm.initial_velocity_min = 2.0
	pm.initial_velocity_max = 6.0
	pm.gravity = Vector3(0, -9.8, 0)
	pm.scale_min = 0.5
	pm.scale_max = 1.3
	pm.color = Color(1.0, 0.75, 0.3)
	_chispas.process_material = pm
	var qm := QuadMesh.new()
	qm.size = Vector2(0.13, 0.13)
	var mc := StandardMaterial3D.new()
	mc.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mc.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mc.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mc.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mc.albedo_texture = load("res://texturas/brillo.png")
	mc.albedo_color = Color(1.0, 0.8, 0.45)
	qm.material = mc
	_chispas.draw_pass_1 = qm
	sv.add_child(_chispas)

	# brillo que recorre la pieza que se está mirando
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
uniform float fuerza = 0.0;
void vertex() { VERTEX += NORMAL * 0.012; }
void fragment() {
	float borde = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6);
	ALBEDO = vec3(1.0, 0.66, 0.16) * (0.35 + borde) * fuerza;
}
"""
	_mat_brillo = ShaderMaterial.new()
	_mat_brillo.shader = Datos.cache_shader(sh)
	_brillo = MeshInstance3D.new()
	_brillo.material_override = _mat_brillo
	_brillo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_brillo.visible = false


func _malla(s: RefCounted, padre: Node, mat: Material = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = s.malla()
	mi.material_override = mat if mat else ModeloCoche.material_mapa()
	padre.add_child(mi)
	return mi


func _montar_trastos() -> void:
	var s := M.new()
	var hierro := Color(0.33, 0.34, 0.37)
	var rojo := Color(0.78, 0.12, 0.08)
	# pilares del fondo y tubos de luz medio apagados
	for x in [-9.0, -3.2, 3.2, 9.0]:
		M.b(s, Vector3(x, 3.6, -8.86), Vector3(0.24, 7.2, 0.22), Color(0.9, 0.6, 0.12), 0, 0, 0, false, M.METAL)
	for q in [Vector3(-6.2, 5.4, -7.6), Vector3(0.0, 5.4, -7.6), Vector3(6.2, 5.4, -7.6)] if nivel > 0 else [Vector3(3.6, 5.4, -7.6)]:
		M.b(s, q + Vector3(0, 0.07, 0), Vector3(2.2, 0.08, 0.26), Color(0.85, 0.86, 0.88))
		for d in [-0.07, 0.07]:
			M.t(s, q + Vector3(-1.0, 0, d), q + Vector3(1.0, 0, d), 0.03, 0.03, Color(0.8, 0.9, 1.0, 0.75), 6, M.LED)
		for d in [-0.8, 0.8]:
			M.t(s, q + Vector3(d, 0.1, 0), q + Vector3(d, 1.8, 0), 0.008, 0.008, hierro, 4)
	# banco de trabajo con tornillo y cajonera
	var bx := 5.6
	M.b(s, Vector3(bx, 0.92, -8.3), Vector3(4.6, 0.1, 0.95), Color(0.75, 0.6, 0.42), 0, 0, 0, false, M.MADERA)
	for x in [bx - 2.2, bx + 2.2]:
		for z in [-8.65, -7.95]:
			M.b(s, Vector3(x, 0.44, z), Vector3(0.09, 0.88, 0.09), hierro)
	M.b(s, Vector3(bx, 0.25, -8.3), Vector3(4.4, 0.05, 0.8), Color(0.6, 0.5, 0.4), 0, 0, 0, false, M.MADERA)
	for k in 5:
		M.b(s, Vector3(bx - 1.7 + k * 0.85, 0.45, -8.3), Vector3(0.6, 0.34, 0.5), [Color(0.2, 0.4, 0.75), Color(0.75, 0.6, 0.4), rojo, Color(0.25, 0.5, 0.3), Color(0.75, 0.6, 0.4)][k], 0, 0, 0, false, M.CARTON if k in [1, 4] else M.PLASTICO)
	M.b(s, Vector3(bx - 1.6, 1.08, -8.05), Vector3(0.2, 0.22, 0.34), Color(0.2, 0.35, 0.6))
	M.b(s, Vector3(bx - 1.6, 1.2, -7.88), Vector3(0.26, 0.14, 0.07), hierro)
	M.t(s, Vector3(bx - 1.8, 1.12, -7.72), Vector3(bx - 1.4, 1.12, -7.72), 0.014, 0.014, M.C_CROMO, 6)
	M.b(s, Vector3(bx + 0.2, 1.12, -8.35), Vector3(0.62, 0.3, 0.4), Color(0.25, 0.26, 0.28), 0, 0, 0, false, M.MOTOR)
	M.bola(s, Vector3(bx + 1.3, 1.12, -8.3), Vector3(0.16, 0.16, 0.16), Color(0.95, 0.75, 0.1), 10)
	# panel de herramientas
	M.b(s, Vector3(bx, 2.35, -8.9), Vector3(4.4, 1.7, 0.05), Color(0.95, 0.8, 0.6), 0, 0, 0, false, M.MADERA)
	for k in 9:
		var x := bx - 1.9 + k * 0.32
		M.b(s, Vector3(x, 2.5 - k * 0.02, -8.85), Vector3(0.045, 0.75 - k * 0.055, 0.02), M.C_CROMO)
		for y in [2.5 + (0.75 - k * 0.055) * 0.5, 2.5 - (0.75 - k * 0.055) * 0.5]:
			M.t(s, Vector3(x, y - k * 0.02, -8.86), Vector3(x, y - k * 0.02, -8.83), 0.055, 0.055, M.C_CROMO, 8)
	for k in 4:
		var x := bx + 1.15 + k * 0.28
		M.b(s, Vector3(x, 2.35, -8.85), Vector3(0.035, 0.42, 0.02), M.C_CROMO)
		M.b(s, Vector3(x, 2.72, -8.84), Vector3(0.07, 0.3, 0.05), [rojo, Color(0.95, 0.75, 0.1), Color(0.2, 0.45, 0.8), rojo][k])
	# carro de herramientas rojo
	var cx := Vector3(-0.6, 0, -8.2)
	M.b(s, cx + Vector3(0, 0.72, 0), Vector3(1.25, 1.1, 0.6), rojo)
	for k in 5:
		M.b(s, cx + Vector3(0, 0.34 + k * 0.2, 0.31), Vector3(1.12, 0.17, 0.02), Color(0.88, 0.16, 0.1))
		M.b(s, cx + Vector3(0, 0.38 + k * 0.2, 0.335), Vector3(0.9, 0.025, 0.02), M.C_CROMO)
	for x in [-0.5, 0.5]:
		M.t(s, cx + Vector3(x, 0.08, 0.2), cx + Vector3(x + 0.05, 0.08, 0.2), 0.08, 0.08, Color(0.12, 0.12, 0.12), 8)
	M.b(s, cx + Vector3(0.2, 1.33, 0), Vector3(0.3, 0.12, 0.2), Color(0.95, 0.75, 0.1))
	M.t(s, cx + Vector3(-0.35, 1.27, 0), cx + Vector3(-0.35, 1.52, 0), 0.07, 0.06, Color(0.2, 0.45, 0.8), 10)
	# compresor
	var co := Vector3(10.4, 0, -6.2)
	M.t(s, co + Vector3(0, 0.5, -0.7), co + Vector3(0, 0.5, 0.7), 0.33, 0.33, Color(0.15, 0.35, 0.7), 16)
	M.b(s, co + Vector3(0, 0.98, 0.1), Vector3(0.4, 0.34, 0.5), hierro, 0, 0, 0, false, M.MOTOR)
	for z in [-0.5, 0.5]:
		M.b(s, co + Vector3(0, 0.1, z), Vector3(0.5, 0.2, 0.08), hierro)
	# bidones de aceite
	for q in [[Vector3(-7.7, 0, -8.1), Color(0.15, 0.35, 0.65)], [Vector3(-6.95, 0, -8.35), rojo], [Vector3(-7.2, 0, -7.45), Color(0.9, 0.62, 0.1)]]:
		var b0: Vector3 = q[0]
		M.t(s, b0, b0 + Vector3(0, 0.88, 0), 0.29, 0.29, q[1], 16, M.METAL, M.OXIDO)
		for y in [0.3, 0.6, 0.87]:
			M.t(s, b0 + Vector3(0, y - 0.015, 0), b0 + Vector3(0, y + 0.015, 0), 0.305, 0.305, (q[1] as Color).darkened(0.2), 16, M.METAL)
	# estantería con cajas
	var es := Vector3(11.4, 0, -3.0)
	for y in [0.15, 1.05, 1.95, 2.85]:
		M.b(s, es + Vector3(0, y, 0), Vector3(0.7, 0.05, 3.2), Color(0.95, 0.5, 0.1), 0, 0, 0, false, M.METAL)
	for z in [-1.6, 1.6]:
		for x in [-0.33, 0.33]:
			M.b(s, es + Vector3(x, 1.6, z), Vector3(0.06, 3.2, 0.06), Color(0.15, 0.3, 0.6), 0, 0, 0, false, M.METAL)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for y in [0.18, 1.08, 1.98]:
		var z := -1.35
		while z < 1.3:
			var an := rng.randf_range(0.35, 0.65)
			var al := rng.randf_range(0.28, 0.6)
			var col: Color = [Color(0.85, 0.7, 0.5), Color(0.85, 0.7, 0.5), Color(0.3, 0.45, 0.65), Color(0.7, 0.2, 0.15)][rng.randi() % 4]
			M.b(s, es + Vector3(-0.02, y + al * 0.5, z + an * 0.5), Vector3(0.5, al, an - 0.05), col, 0, 0, 0, false, M.CARTON)
			z += an + 0.05
	for k in 2:
		ModeloCoche.garrafa(s, Vector3(2.0 + k * 0.28 - 0.9, 0.24, -8.25))
	if nivel >= 1:
		# taller apañado: pancarta de patrocinadores y suelo con franja
		for k in 4:
			M.b(s, Vector3(-9.6 + k * 1.5, 1.95, -8.9), Vector3(1.4, 0.5, 0.04), Color.WHITE, 0, 0, 0, false, M.pegatina(k * 2))
	if nivel >= 2:
		# box de equipo: panel retroiluminado y copa
		M.b(s, Vector3(-1.9, 2.3, -8.9), Vector3(5.8, 0.06, 0.05), Color(1.0, 0.3, 0.2, 0.75), 0, 0, 0, false, M.LISA)
		M.b(s, Vector3(-1.9, 4.75, -8.9), Vector3(5.8, 0.06, 0.05), Color(1.0, 0.3, 0.2, 0.75), 0, 0, 0, false, M.LISA)
		for k in 3:
			var q := Vector3(-3.4 + k * 0.45, 0.0, -7.9)
			M.b(s, q + Vector3(0, 0.45, 0), Vector3(0.36, 0.9, 0.36), Color(0.2, 0.2, 0.22))
			M.t(s, q + Vector3(0, 0.92, 0), q + Vector3(0, 1.05, 0), 0.05, 0.05, Color(1.0, 0.78, 0.2), 10)
			M.t(s, q + Vector3(0, 1.05, 0), q + Vector3(0, 1.3 + k * 0.06, 0), 0.05, 0.16, Color(1.0, 0.78, 0.2), 16, M.METAL)
	_malla(s, _trastos)
	# pilas de neumáticos
	var gomas := [["taco", Vector3(-5.6, 0, -8.1), 4], ["serie", Vector3(-4.7, 0, -8.2), 3], ["tractor", Vector3(-3.7, 0, -8.05), 2], ["dakar", Vector3(7.9, 0, -7.9), 4]]
	for q in gomas:
		for k in int(q[2]):
			var mi := MeshInstance3D.new()
			mi.mesh = ModeloCoche.malla_rueda_tipo(q[0])
			mi.material_override = ModeloCoche.material_mapa()
			mi.rotation_degrees = Vector3(k * 37.0, 0, 90)
			mi.scale = Vector3(0.27, 0.42, 0.42)
			mi.position = (q[1] as Vector3) + Vector3(sin(k * 2.1) * 0.03, 0.14 + k * 0.27, cos(k * 1.7) * 0.03)
			_trastos.add_child(mi)
	# carteles
	var car := M.new()
	if con_cartel:
		M.b(car, Vector3(-1.9, 3.55, -8.93), Vector3(5.6, 1.15, 0.06), Color(1.0, 0.72, 0.2), 0, 0, 0, false, M.METAL)
		M.b(car, Vector3(-1.9, 3.55, -8.95), Vector3(5.8, 1.35, 0.05), Color(0.1, 0.09, 0.08))
		_letrero("POLVO Y CHATARRA", Vector3(-1.9, 3.65, -8.88), Vector3.ZERO, 0.62, Color(0.1, 0.07, 0.05))
		_letrero(["TALLER · SE FÍA MAÑANA", "TALLER OFICIAL (CASI)", "EQUIPO DE COMPETICIÓN"][nivel], Vector3(-1.9, 3.18, -8.88), Vector3.ZERO, 0.24, Color(0.35, 0.08, 0.04))
	M.b(car, Vector3(-5.9, 2.3, -8.93), Vector3(1.3, 0.75, 0.04), Color(0.9, 0.9, 0.86))
	_malla(car, _trastos)
	_letrero("PROHIBIDO\nFUMAR\n(casi siempre)", Vector3(-5.9, 2.3, -8.9), Vector3.ZERO, 0.17, Color(0.7, 0.06, 0.04))


## Coche que se enseña. Solo se rehace si ha cambiado algo.
func poner(cfg: Dictionary) -> void:
	var k := var_to_str(cfg).hash()
	if k == _k:
		return
	var cuerpo_nuevo: bool = not _cfg.is_empty() and _cfg.get("carroceria", "") != cfg.get("carroceria", "")
	_k = k
	_cfg = cfg
	if _brillo.get_parent():
		_brillo.get_parent().remove_child(_brillo)
	if coche:
		coche.queue_free()
	_vida = null
	var cid := str(cfg.get("carroceria", ""))
	var idrs := Remolque.de(cfg)
	if bool(Datos.carroceria(cid).get("camina", false)) and not idrs.is_empty():
		cfg = cfg.duplicate(true)
		cfg["_sin_remolque"] = true
	coche = ModeloCoche.construir(cfg)
	plato.add_child(coche)
	if ModeloCoche.Bichos.CON_PARTES.has(cid):
		_vida = Andante.new()
		_vida.empezar(coche, cid)
		if bool(Datos.carroceria(cid).get("camina", false)):
			# los remolques, a la espalda
			for kr in idrs.size():
				var mm: Node3D
				if Remolque.CON_TEXTURA.has(idrs[kr]):
					mm = load("res://scripts/RemolqueVivo.gd").new()
					mm.montar(idrs[kr], float(Remolque.Z_MALLA[idrs[kr]]), null)
				else:
					mm = MeshInstance3D.new()
					(mm as MeshInstance3D).mesh = Remolque.malla(idrs[kr])
					(mm as MeshInstance3D).material_override = (coche.get_child(1) as MeshInstance3D).material_override
				coche.add_child(mm)
				_vida.mochilas.append([mm, Remolque.a_la_espalda(idrs[kr], cid, "" if kr == 0 else str(idrs[kr - 1]))])
		_vida.taller(0.001)
	if cid == "trio":
		load("res://scripts/Manga.gd").pon_luz(Vector2(0.30, 0.42))
	coche.add_child(_brillo)
	_brillo.visible = false
	# que pise la plataforma: el punto más bajo de sus ruedas (o de sus orugas) a ras de la chapa
	caja = _medir()
	_y0 = coche.position.y + 0.105 - caja.position.y
	coche.position.y = _y0
	caja = _medir()
	if cuerpo_nuevo:
		_pop = 1.0


func _medir() -> AABB:
	var r := AABB()
	var primero := true
	for mi: MeshInstance3D in coche.find_children("*", "MeshInstance3D", true, false):
		if mi == _brillo:
			continue
		var b := (plato.global_transform.affine_inverse() * mi.global_transform) * mi.get_aabb()
		r = b if primero else r.merge(b)
		primero = false
	if _vida != null and _vida.tipo == "carro_caballos":
		r = r.merge(AABB(Vector3(-1.0, r.position.y, 0.6), Vector3(2.0, 2.3, 2.9)))          # los caballos van en MultiMesh
	return r


## Costado de la chapa (sin contar alas ni nada que sobresalga)
func _costado() -> float:
	return float((coche.get_meta("info") as Dictionary).get("ancho", 1.7)) * 0.5


## La cámara va a la pieza y la pieza parpadea. sec = pestaña, id = pieza ("" si no es una pieza que se vea)
func enfocar(sec: String, id: String) -> void:
	_id_foco = id
	_zoom_obj = 1.0
	_cen_obj = Vector3.INF
	_yaw_obj = INF
	_alto_obj = 0.24
	_brillo.visible = false
	if coche == null:
		return
	var p := Vector3.INF
	if id != "" and Piezas.VISIBLES.has(id) and int((_cfg.get("niv", {}) as Dictionary).get(id, 0)) > 0:
		var s := M.new()
		Piezas._pieza(s, id, _cfg, (coche.get_meta("info") as Dictionary).duplicate(true))
		if not s.vacia():
			_brillo.mesh = s.malla()
			_brillo.visible = true
			_brillo_t = 1.8
			p = _brillo.mesh.get_aabb().get_center()
	elif id == "aleron" or sec == "AERO":
		p = Vector3(0, 1.0, caja.position.z)
	elif sec == "RUEDAS":
		p = Vector3(_costado(), 0.3, 0.6)
		_alto_obj = 0.14
		_zoom_obj = 0.86
	elif sec in ["TRANSMISIÓN", "CHASIS"]:
		_alto_obj = 0.12
		_zoom_obj = 0.9
		_quieto = 0.0
		return
	elif sec == "GASOLINA":
		p = Vector3(_costado(), 0.8, -1.2)
	if p == Vector3.INF:
		return
	# que la pieza quede de cara a la cámara, un poco de lado
	var plano := Vector2(p.x, p.z)
	var ang := atan2(p.x, p.z) if plano.length() > 0.5 else 0.7
	var obj := -ang + (0.55 if p.x >= 0.0 else -0.55)
	_yaw_obj = giro + wrapf(obj - giro, -PI, PI)
	_quieto = 3.2
	if _brillo.visible:
		_zoom_obj = 0.88


## Acaba de comprar o montar algo: chispas, bote y un golpe de luz
func celebrar() -> void:
	_bote_v = 2.4
	_destello = 1.0
	_chispas.position = Vector3(0, _y0 + 0.5, _caballete.position.z) if modo_motor else plato.global_transform * Vector3(_costado(), maxf(0.5, minf(1.2, caja.size.y * 0.45)), 0.6)
	_chispas.restart()
	_chispas.emitting = true


## Motor en el caballete (pestaña MOTOR)
func poner_motor(id: String) -> void:
	if id == _k_motor:
		return
	_k_motor = id
	var R = ModeloCoche.Bichos.Dos.Real
	if not _motor.has_meta("mat"):
		_motor.set_meta("mat", _motor.material_override)
	if R.PIEZAS.has("m:" + id):
		var q: Array = R.PIEZAS["m:" + id]
		_motor.mesh = R.malla(q[0], q[1])
		_motor.material_override = R.material(q[0])
	else:
		var s := M.new()
		Motor3D.dibuja(s, id)
		_motor.mesh = s.malla()
		_motor.material_override = _motor.get_meta("mat")
	var t := _motor.mesh.get_aabb().size
	_motor.scale = Vector3.ONE * minf(clampf(1.15 / maxf(0.5, t.x), 0.8, 1.25), 0.84 / maxf(0.4, t.y) if R.PIEZAS.has("m:" + id) else 9.0)
	_pop = 1.0


## El dedo gira el coche (dx en píxeles de esta vista)
func arrastrar(dx: float, dy: float) -> void:
	_yaw_obj = INF
	_quieto = 2.5
	giro += dx / maxf(1.0, size.x) * 6.0
	_vel = clampf(dx / maxf(1.0, size.x) * 200.0, -6.0, 6.0)
	_alto_obj = clampf(_alto_obj + dy / maxf(1.0, size.y) * 1.2, 0.04, 0.75)


## Punto del coche en la pantalla: "motor", "ruedas", "techo", "detras", "deposito", "caballete"
func ancla(que: String) -> Vector2:
	if coche == null:
		return Vector2.ZERO
	var p := caja.get_center()
	match que:
		"motor":
			p = Vector3(0, caja.position.y + minf(1.05, caja.size.y * 0.55), minf(caja.end.z - 0.75, 2.2))
		"ruedas":
			var r: Array = coche.get_meta("ruedas")
			if not r.is_empty():
				p = Vector3(0, _y0, 0) + (r[0] as Node3D).position
			else:
				p = Vector3(_costado(), 0.4, 0.6)
		"techo":
			p = Vector3(0, _y0 + float(coche.get_meta("techo")), -0.2)
		"detras":
			p = Vector3(0, caja.position.y + minf(0.9, caja.size.y * 0.5), maxf(caja.position.z + 0.15, -2.4))
		"deposito":
			p = Vector3(_costado() * 0.98, 0.8, maxf(caja.position.z + 0.7, -1.4))
		"caballete":
			return cam.unproject_position(_caballete.position + Vector3(0, 1.1, 0)) * size / Vector2(sv.size)
	return cam.unproject_position(plato.global_transform * p) * size / Vector2(sv.size)


## Coches gigantes: crecen la plataforma, las paredes y las luces, para que no se queden a oscuras
func _agrandar(k: float, dt: float) -> void:
	if absf(k - _esc) < 0.004:
		return
	_esc = lerpf(_esc, k, 1.0 - exp(-8.0 * dt))
	_nave.scale = Vector3.ONE * _esc
	_disco.scale = Vector3(_esc, 1.0, _esc)
	_trastos.position.z = -9.0 * (_esc - 1.0)
	_env.fog_density = 0.035 / _esc
	for q in _fijas:
		(q[0] as SpotLight3D).position = (q[1] as Vector3) * _esc
		(q[0] as SpotLight3D).spot_range = float(q[2]) * _esc


func _process(dt: float) -> void:
	if not is_visible_in_tree() or size.x < 2.0:
		return
	dt = minf(dt, 0.05)
	var q := Vector2i(size)
	if sv.size != q:
		sv.size = q
	if hueco_rel.size.x > 0.0:
		hueco = Rect2(hueco_rel.position * size, hueco_rel.size * size)
	if coche == null:
		return
	# giro: solo, con el dedo (con inercia) o hacia la pieza que se mira
	_quieto = maxf(0.0, _quieto - dt)
	if _yaw_obj != INF:
		giro = lerpf(giro, _yaw_obj, 1.0 - exp(-5.0 * dt))
		if _quieto <= 0.0:
			_yaw_obj = INF
			_vel = 0.0
	else:
		_vel = lerpf(_vel, 0.0 if _quieto > 0.0 else 0.35, 1.0 - exp(-(3.0 if _quieto > 0.0 else 1.2) * dt))
		giro += _vel * dt
	plato.rotation.y = giro

	# bote al montar algo y salto de tamaño al cambiar de carrocería o de motor
	_bote_v += (-_bote * 90.0 - _bote_v * 7.0) * dt
	_bote += _bote_v * dt
	_pop = maxf(0.0, _pop - dt * 3.0)
	if _vida != null:
		_vida.taller(dt)
	coche.position.y = _y0 + maxf(-0.05, _bote) * (0.0 if modo_motor else 1.0)
	coche.rotation.z = _bote * 0.12
	coche.scale = Vector3.ONE * (1.0 - (0.0 if modo_motor else 0.12 * _pop * _pop))
	_destello = maxf(0.0, _destello - dt * 2.5)
	_foco.light_energy = 34.0 * (1.0 + _destello * 0.7) * (1.0 - _mm * 0.93)
	_contras[0].light_energy = 26.0 * (1.0 - _mm * 0.9)
	_contras[1].light_energy = 16.0 * (1.0 - _mm * 0.75)
	if _brillo.visible:
		_brillo_t -= dt
		_mat_brillo.set_shader_parameter("fuerza", (0.5 - 0.5 * cos(_brillo_t * TAU / 0.6)) * 0.85)
		if _brillo_t <= 0.0:
			_brillo.visible = false

	# distancia para que quepa en el hueco girando
	var radio := Vector2(maxf(absf(caja.position.x), absf(caja.end.x)), maxf(absf(caja.position.z), absf(caja.end.z))).length()
	# con remolque se encuadra el coche, y el remolque asoma; entero solo cuando se está mirando el remolque
	var info: Dictionary = coche.get_meta("info")
	var fila_r := Remolque.de(_cfg) if Datos.REMOLQUES.has(_id_foco) and not bool(Datos.carroceria(str(_cfg.get("carroceria", ""))).get("camina", false)) else []
	var kr := fila_r.find(_id_foco)
	var corre := 0.0
	if kr >= 0 and not modo_motor:
		# se corre todo el convoy hasta dejar ese remolque en medio de la plataforma
		var zr := -float(info.get("largo", 4.0)) * 0.5
		for antes in kr:
			zr += Remolque.zaga(fila_r[antes]) - float(Remolque.Z_MALLA[fila_r[antes]])
		var ficha: Dictionary = Remolque.TIPOS[_id_foco]
		corre = -(zr - float(Remolque.Z_MALLA[_id_foco]) + float(ficha["centro"]))
		radio = float(ficha["largo"]) * 0.5 + 0.9
	_corre = lerpf(_corre, corre, 1.0 - exp(-6.0 * dt))
	coche.position.z = _corre
	if kr < 0:
		radio = minf(radio, maxf(float(info.get("largo_taller", info.get("largo", 4.0))) * 0.5 + 1.6, 3.0))
	var alto := caja.end.y
	if kr >= 0:
		alto = maxf(alto, float((Remolque.TIPOS[_id_foco] as Dictionary).get("alto", 0.0)) + 0.4)
	_agrandar(maxf(1.0, maxf(radio / 3.3, alto / 5.2)), dt)
	var tanh := tan(deg_to_rad(cam.fov) * 0.5)
	var fh := hueco.size.y / size.y
	var fw := hueco.size.x / size.y
	var d := maxf((alto + radio * 0.36) / (2.0 * tanh * fh), radio * 1.82 / (2.0 * tanh * fw))
	var cen := Vector3(0, alto * 0.45, 0)
	_mm = lerpf(_mm, 1.0 if modo_motor else 0.0, 1.0 - exp(-6.0 * dt))
	_caballete.visible = _mm > 0.02
	if _caballete.visible:
		var zc := maxf(3.6, radio + 0.9)
		_caballete.position = Vector3(0, 0, zc)
		_t += dt
		_caballete.rotation.y = 0.25 + sin(_t * 0.55) * 0.75
		_motor.position.y = 0.66 + maxf(-0.02, _bote * 0.5) * _mm
		d = lerpf(d, maxf(1.62 / (2.0 * tanh * fh), 2.9 / (2.0 * tanh * fw)), _mm)
		cen = cen.lerp(Vector3(0, 0.86, zc), _mm)
	_zoom = lerpf(_zoom, 1.0 if modo_motor else _zoom_obj, 1.0 - exp(-4.0 * dt))
	# al acercarse a una pieza no se corta lo que lleve en el techo
	var minimo := (alto * 1.12 + 0.5) / (2.0 * tanh * fh) if not modo_motor else 0.0
	_dist = lerpf(_dist, maxf(d * _zoom, minimo), 1.0 - exp(-7.0 * dt))
	_cen = _cen.lerp(cen, 1.0 - exp(-7.0 * dt))
	_incl = lerpf(_incl, 0.2 if modo_motor else _alto_obj, 1.0 - exp(-4.0 * dt))
	cam.position = _cen + Vector3(0.1, sin(_incl), cos(_incl)).normalized() * _dist
	cam.look_at(_cen)
	var hh := _dist * tanh
	var c := hueco.get_center()
	cam.h_offset = -(c.x / size.x - 0.5) * 2.0 * hh * size.x / size.y
	cam.v_offset = (c.y / size.y - 0.5) * 2.0 * hh
