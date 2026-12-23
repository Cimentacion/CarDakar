extends Node3D
## Fotos de los remolques: PYC_IDS=a,b PYC_SAL=/tmp/x PYC_VISTAS="ang:dist:alto:desp[:fov];…" (desp = metros por el largo desde el centro)
const Rem := preload("res://scripts/Remolque.gd")
const Vivo := preload("res://scripts/RemolqueVivo.gd")
func _ready() -> void:
	var we := WorldEnvironment.new()
	var en := Environment.new()
	en.background_mode = Environment.BG_COLOR
	en.background_color = Color(0.62, 0.72, 0.82)
	en.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	en.ambient_light_color = Color(0.75, 0.82, 1.0)
	en.ambient_light_energy = 0.5
	we.environment = en
	add_child(we)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-42, -40, 0)
	l.light_energy = 1.25
	l.shadow_enabled = true
	add_child(l)
	var su := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 80)
	su.mesh = pm
	var ms := StandardMaterial3D.new()
	ms.albedo_color = Color(0.8, 0.62, 0.42)
	su.material_override = ms
	add_child(su)
	var cam := Camera3D.new()
	add_child(cam)
	var n := 0
	for id in OS.get_environment("PYC_IDS").split(","):
		var nodo := MeshInstance3D.new()
		nodo.mesh = Rem.malla(id, Vivo.tiene(id))
		nodo.material_override = ModeloCoche.material_pintura(Color.html("e8562a"), Color.html("f2ead6"), 0)
		(nodo.material_override as ShaderMaterial).set_shader_parameter("suciedad", 0.0)
		add_child(nodo)
		var tri := 0
		for k in nodo.mesh.get_surface_count():
			tri += (nodo.mesh.surface_get_arrays(k)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		if Vivo.tiene(id):
			var v := Vivo.new()
			v.montar(id, float(Rem.Z_MALLA[id]), nodo.material_override)
			nodo.add_child(v)
		var b := nodo.mesh.get_aabb()
		print(id, " tri=", tri, " caja=", b)
		for q in OS.get_environment("PYC_VISTAS").split(";"):
			var p := q.split(":")
			var c := b.get_center() + Vector3(0, 0, float(p[3]))
			var a := deg_to_rad(float(p[0]))
			cam.fov = float(p[4]) if p.size() > 4 else 35.0
			cam.position = Vector3(c.x + sin(a) * float(p[1]), float(p[2]), c.z + cos(a) * float(p[1]))
			cam.look_at(Vector3(c.x, minf(c.y, 1.9), c.z))
			for k in 4:
				await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%02d.png" % [OS.get_environment("PYC_SAL"), n])
			n += 1
		nodo.free()
	get_tree().quit()
