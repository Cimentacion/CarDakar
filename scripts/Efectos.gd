class_name Efectos
extends RefCounted
## Partículas compartidas: humo de escape, polvo de ruedas, arena con viento y lluvia.

static var _tex_suave: GradientTexture2D


static func tex_suave() -> GradientTexture2D:
	if _tex_suave == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		_tex_suave = GradientTexture2D.new()
		_tex_suave.gradient = g
		_tex_suave.fill = GradientTexture2D.FILL_RADIAL
		_tex_suave.fill_from = Vector2(0.5, 0.5)
		_tex_suave.fill_to = Vector2(0.5, 0.0)
		_tex_suave.width = 64
		_tex_suave.height = 64
	return _tex_suave


static func _mat_billboard(tex: Texture2D) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = tex
	m.disable_receive_shadows = true
	return m


static func _rampa(a: Color, b: Color) -> GradientTexture1D:
	var g := Gradient.new()
	g.set_color(0, a)
	g.set_color(1, b)
	var t := GradientTexture1D.new()
	t.gradient = g
	return t


static func _curva(a: float, b: float) -> CurveTexture:
	var c := Curve.new()
	c.add_point(Vector2(0, a))
	c.add_point(Vector2(1, b))
	var t := CurveTexture.new()
	t.curve = c
	return t


static var _mat_nube: StandardMaterial3D

## Humo gordo con volumen (chimeneas del trasatlántico, remolque cohete): bocanadas grandes que se van hinchando.
## tam0 y tam1: metros de cada bocanada al salir y al deshacerse
static func humareda(cantidad: int, vida: float, tam0: float, tam1: float, c0: Color, c1: Color) -> GPUParticles3D:
	if _mat_nube == null:
		_mat_nube = _mat_billboard(load("res://texturas/humo_nube.png"))
		_mat_nube.particles_anim_h_frames = 2
		_mat_nube.particles_anim_v_frames = 2
		_mat_nube.particles_anim_loop = false
		_mat_nube.billboard_keep_scale = true          # sin esto Godot ignora el tamaño de cada partícula
	var p := humo(cantidad)
	p.lifetime = vida
	p.fixed_fps = 30
	p.draw_order = GPUParticles3D.DRAW_ORDER_REVERSE_LIFETIME
	p.visibility_aabb = AABB(Vector3(-90, -15, -90), Vector3(180, 80, 180))
	var pm: ParticleProcessMaterial = p.process_material
	pm.scale_min = 0.8
	pm.scale_max = 1.2
	var c := Curve.new()
	c.max_value = maxf(1.0, tam1)
	c.add_point(Vector2(0, tam0))
	c.add_point(Vector2(0.35, lerpf(tam0, tam1, 0.6)))
	c.add_point(Vector2(1, tam1))
	var t := CurveTexture.new()
	t.curve = c
	pm.scale_curve = t
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([c0, Color(c0.lerp(c1, 0.45), c0.a * 0.85), Color(c1, 0.0)])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	pm.angle_min = -25.0
	pm.angle_max = 25.0
	pm.angular_velocity_min = -14.0
	pm.angular_velocity_max = 14.0
	pm.anim_offset_min = 0.0
	pm.anim_offset_max = 1.0
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	q.material = _mat_nube
	p.draw_pass_1 = q
	return p


static func humo(cantidad := 48) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = cantidad
	p.lifetime = 2.6
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-40, -10, -40), Vector3(80, 40, 80))
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 25.0
	pm.initial_velocity_min = 0.8
	pm.initial_velocity_max = 1.8
	pm.gravity = Vector3(0, 0.7, 0)
	pm.damping_min = 0.6
	pm.damping_max = 1.2
	pm.scale_min = 0.7
	pm.scale_max = 1.3
	pm.scale_curve = _curva(0.35, 3.2)
	pm.color_ramp = _rampa(Color(0.16, 0.15, 0.15, 0.75), Color(0.45, 0.43, 0.42, 0.0))
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.9, 0.9)
	q.material = _mat_billboard(tex_suave())
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


## Chorro de gasolina que sale del depósito agujereado (hacia el lado y abajo)
static func chorro_gasolina() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 70
	p.lifetime = 0.9
	p.local_coords = false
	p.emitting = false
	p.visibility_aabb = AABB(Vector3(-20, -10, -20), Vector3(40, 20, 40))
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(1, 0.15, -0.4)
	pm.spread = 9.0
	pm.initial_velocity_min = 3.0
	pm.initial_velocity_max = 4.5
	pm.gravity = Vector3(0, -9.8, 0)
	pm.scale_min = 0.7
	pm.scale_max = 1.2
	pm.scale_curve = _curva(1.0, 0.5)
	pm.color_ramp = _rampa(Color(1.0, 0.85, 0.3, 0.95), Color(0.85, 0.6, 0.15, 0.0))
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.24, 0.24)
	q.material = _mat_billboard(tex_suave())
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


## Chorro de sangre de un atropello (de un solo disparo)
static func sangre() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 60
	p.lifetime = 1.1
	p.one_shot = true
	p.explosiveness = 0.95
	p.local_coords = false
	p.emitting = false
	p.visibility_aabb = AABB(Vector3(-15, -10, -15), Vector3(30, 20, 30))
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 70.0
	pm.initial_velocity_min = 3.0
	pm.initial_velocity_max = 8.0
	pm.gravity = Vector3(0, -12.0, 0)
	pm.scale_min = 0.5
	pm.scale_max = 1.4
	pm.scale_curve = _curva(1.0, 0.6)
	pm.color_ramp = _rampa(Color(0.75, 0.02, 0.02, 1.0), Color(0.35, 0.0, 0.0, 0.0))
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.22, 0.22)
	q.material = _mat_billboard(tex_suave())
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


static var color_polvo := Color(0.85, 0.69, 0.48)      # el de la arena de este mapa


## El de los rivales: menos partículas pero más grandes
static func polvo_rival() -> GPUParticles3D:
	var p := polvo()
	p.amount = 22
	p.lifetime = 1.7
	(p.draw_pass_1 as QuadMesh).size = Vector2(1.7, 1.7)
	return p


static func polvo() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 60
	p.lifetime = 1.9
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-30, -10, -30), Vector3(60, 30, 60))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(1.0, 0.1, 0.3)
	pm.direction = Vector3(0, 1, -0.5)
	pm.spread = 40.0
	pm.initial_velocity_min = 1.0
	pm.initial_velocity_max = 2.5
	pm.gravity = Vector3(0, -1.0, 0)
	pm.damping_min = 1.0
	pm.damping_max = 2.0
	pm.scale_curve = _curva(0.45, 3.1)
	pm.scale_min = 0.7
	pm.scale_max = 1.35
	pm.color_ramp = _rampa(Color(color_polvo.r, color_polvo.g, color_polvo.b, 0.5), Color(color_polvo.r, color_polvo.g, color_polvo.b, 0.0))
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(1.2, 1.2)
	q.material = _mat_billboard(tex_suave())
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


## Arena volando alrededor de una cámara (capa privada del jugador)
static func arena_viento(cantidad: int, color: Color) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = cantidad
	p.lifetime = 1.4
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-60, -30, -60), Vector3(120, 60, 120))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(22, 6, 22)
	pm.direction = Vector3(1, 0, 0)
	pm.spread = 8.0
	pm.initial_velocity_min = 10.0
	pm.initial_velocity_max = 18.0
	pm.gravity = Vector3(0, -0.5, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.6
	pm.color_ramp = _rampa(color, Color(color.r, color.g, color.b, 0.0))
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(1.6, 1.6)
	q.material = _mat_billboard(tex_suave())
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


static func lluvia(cantidad: int) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = cantidad
	p.lifetime = 0.9
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-40, -30, -40), Vector3(80, 60, 80))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(18, 2, 18)
	pm.direction = Vector3(0, -1, 0)
	pm.spread = 3.0
	pm.initial_velocity_min = 22.0
	pm.initial_velocity_max = 26.0
	pm.gravity = Vector3(0, -9.8, 0)
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.03, 0.9)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	m.albedo_color = Color(0.75, 0.8, 0.9, 0.45)
	q.material = m
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


## Explosión de mina o bomba (un solo disparo)
static func explosion(grande: bool) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 60 if grande else 30
	p.lifetime = 1.2
	p.one_shot = true
	p.explosiveness = 0.95
	p.emitting = false
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-20, -5, -20), Vector3(40, 30, 40))
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 70.0
	pm.initial_velocity_min = 4.0 if grande else 2.0
	pm.initial_velocity_max = 14.0 if grande else 7.0
	pm.gravity = Vector3(0, -6.0, 0)
	pm.damping_min = 2.0
	pm.damping_max = 4.0
	pm.scale_min = 1.0
	pm.scale_max = 2.5 if grande else 1.5
	pm.scale_curve = _curva(0.6, 2.5)
	pm.color_ramp = _rampa(Color(1.0, 0.75, 0.3, 1.0), Color(0.25, 0.22, 0.2, 0.0))
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(1.4, 1.4)
	q.material = _mat_billboard(tex_suave())
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


## Llamas que salen del capó y se quedan atrás con la velocidad
static func llamas(cantidad := 34, tam := 1.0) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = cantidad
	p.lifetime = 0.62
	p.local_coords = false
	p.emitting = false
	p.visibility_aabb = AABB(Vector3(-25, -6, -25), Vector3(50, 20, 50))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(0.42, 0.06, 0.38) * tam
	m.direction = Vector3(0, 1, 0)
	m.spread = 14.0
	m.initial_velocity_min = 1.6
	m.initial_velocity_max = 3.4
	m.gravity = Vector3(0, 3.0, 0)
	m.scale_min = 0.6 * tam
	m.scale_max = 1.25 * tam
	m.scale_curve = _curva(1.0, 0.15)
	m.color_ramp = _rampa(Color(1.0, 0.62, 0.16, 0.95), Color(0.85, 0.1, 0.0, 0.0))
	p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(0.75, 0.95)
	var mf := _mat_billboard(tex_suave())
	mf.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mf.render_priority = 10
	q.material = mf
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


## Humo negro y espeso de coche ardiendo o de motor tocado
static func humo_negro(cantidad := 40) -> GPUParticles3D:
	var p := humo(cantidad)
	p.lifetime = 2.2
	p.emitting = false
	var m: ParticleProcessMaterial = p.process_material
	m.initial_velocity_min = 1.6
	m.initial_velocity_max = 3.2
	m.gravity = Vector3(0, 1.6, 0)
	m.scale_min = 0.9
	m.scale_max = 1.7
	m.scale_curve = _curva(0.5, 3.6)
	m.color_ramp = _rampa(Color(0.035, 0.033, 0.035, 0.85), Color(0.14, 0.13, 0.13, 0.0))
	return p


## Nube de polvo y óxido que suelta una pieza al arrancarse
static func reventon() -> GPUParticles3D:
	var p := humo(18)
	p.lifetime = 0.9
	p.one_shot = true
	p.explosiveness = 0.95
	p.emitting = false
	var m: ParticleProcessMaterial = p.process_material
	m.direction = Vector3(0, 0.5, 0)
	m.spread = 90.0
	m.initial_velocity_min = 2.0
	m.initial_velocity_max = 6.0
	m.damping_min = 5.0
	m.damping_max = 8.0
	m.scale_min = 0.8
	m.scale_max = 1.5
	m.color_ramp = _rampa(Color(0.42, 0.33, 0.25, 0.7), Color(0.5, 0.42, 0.34, 0.0))
	return p


## Chispas de un golpe: rayitas naranjas que salen disparadas y caen
static func chispas() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 26
	p.lifetime = 0.55
	p.one_shot = true
	p.explosiveness = 1.0
	p.local_coords = false
	p.emitting = false
	p.visibility_aabb = AABB(Vector3(-8, -4, -8), Vector3(16, 10, 16))
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3(0, 0.7, 0)
	m.spread = 75.0
	m.initial_velocity_min = 4.0
	m.initial_velocity_max = 13.0
	m.gravity = Vector3(0, -14, 0)
	m.scale_min = 0.5
	m.scale_max = 1.3
	m.color_ramp = _rampa(Color(1.0, 0.85, 0.45, 1.0), Color(1.0, 0.25, 0.05, 0.0))
	p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(0.09, 0.09)
	var mt := _mat_billboard(tex_suave())
	mt.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	q.material = mt
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


## Vapor blanco de las tuberías (Pack Vapor)
static func vapor(cantidad := 48) -> GPUParticles3D:
	var p := humo(cantidad)
	var pm: ParticleProcessMaterial = p.process_material.duplicate()
	pm.color_ramp = _rampa(Color(0.95, 0.95, 0.97, 0.7), Color(1, 1, 1, 0.0))
	pm.initial_velocity_min = 2.0
	pm.initial_velocity_max = 3.5
	p.process_material = pm
	return p


## Paladas de carbón: trozos negros que vuelan del remolque al coche
static func paladas_carbon() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 14
	p.lifetime = 0.7
	p.local_coords = true
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 1)
	pm.spread = 12.0
	pm.initial_velocity_min = 3.5
	pm.initial_velocity_max = 4.5
	pm.gravity = Vector3(0, -9.8, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.2
	p.process_material = pm
	var b := BoxMesh.new()
	b.size = Vector3(0.12, 0.1, 0.12)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.05, 0.05, 0.06)
	b.material = mat
	p.draw_pass_1 = b
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


## Fuego de las toberas del coche sin ruedas
static func tobera() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 18
	p.lifetime = 0.25
	p.local_coords = true
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, -1, 0)
	pm.spread = 10.0
	pm.initial_velocity_min = 3.0
	pm.initial_velocity_max = 4.5
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.5
	pm.scale_max = 1.0
	pm.scale_curve = _curva(1.0, 0.2)
	pm.color_ramp = _rampa(Color(1.0, 0.85, 0.3, 1.0), Color(1.0, 0.25, 0.05, 0.0))
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.45, 0.45)
	var mt := _mat_billboard(tex_suave())
	mt.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mt.render_priority = 10
	q.material = mt
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


## Llamarada azul del nitro en los escapes
static func nitro() -> GPUParticles3D:
	var p := tobera()
	var pm: ParticleProcessMaterial = p.process_material.duplicate()
	pm.direction = Vector3(0, 0, -1)
	pm.initial_velocity_min = 5.0
	pm.initial_velocity_max = 8.0
	pm.color_ramp = _rampa(Color(0.55, 0.8, 1.0, 1.0), Color(0.1, 0.25, 1.0, 0.0))
	p.process_material = pm
	p.amount = 24
	p.local_coords = false
	p.emitting = false
	return p


## Cañón propulsor: chorro de fuego largo hacia atrás (sale de la boca del cañón)
static func canonazo() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 60
	p.lifetime = 0.45
	p.local_coords = false
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 0.05, -1)
	pm.spread = 8.0
	pm.initial_velocity_min = 14.0
	pm.initial_velocity_max = 20.0
	pm.gravity = Vector3(0, 1.5, 0)
	pm.scale_min = 1.6
	pm.scale_max = 2.6
	pm.scale_curve = _curva(0.6, 1.6)
	pm.color_ramp = _rampa(Color(1.0, 0.5, 0.12, 0.8), Color(0.8, 0.15, 0.02, 0.0))
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(1.0, 1.0)
	# fuego aditivo y pintado al final: brilla por encima del humo
	var mf := _mat_billboard(tex_suave())
	mf.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mf.no_depth_test = false
	mf.render_priority = 10
	q.material = mf
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = false
	return p


## El cañonazo de salida: bola de fuego y humo de golpe
static func fogonazo() -> GPUParticles3D:
	var p := canonazo()
	p.amount = 90
	p.lifetime = 1.2
	p.one_shot = true
	p.explosiveness = 0.95
	var pm: ParticleProcessMaterial = p.process_material.duplicate()
	pm.spread = 35.0
	pm.initial_velocity_min = 6.0
	pm.initial_velocity_max = 16.0
	pm.scale_min = 2.5
	pm.scale_max = 4.5
	pm.color_ramp = _rampa(Color(1.0, 0.85, 0.4, 1.0), Color(0.2, 0.18, 0.17, 0.0))
	p.process_material = pm
	return p
