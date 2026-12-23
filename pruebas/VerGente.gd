extends Node3D
## Fotos de las figuras: PYC_IDS=a,b PYC_SAL=/tmp/x.png
func _ready() -> void:
	var F = preload("res://scripts/Figuras.gd")
	var ids := OS.get_environment("PYC_IDS").split(",")
	var we := WorldEnvironment.new()
	var en := Environment.new()
	en.background_mode = Environment.BG_COLOR
	en.background_color = Color(0.45, 0.5, 0.56)
	en.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	en.ambient_light_color = Color(0.8, 0.86, 1.0)
	en.ambient_light_energy = 0.55
	we.environment = en
	add_child(we)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-40, -35, 0)
	l.light_energy = 1.2
	l.shadow_enabled = true
	add_child(l)
	var cam := Camera3D.new()
	cam.fov = 28
	add_child(cam)
	var n := 0
	for id in ids:
		for ang in [25.0, 100.0, 200.0, 0.0]:
			var mi := MeshInstance3D.new()
			mi.mesh = F.malla(id)
			mi.material_override = F.material()
			add_child(mi)
			var b := mi.mesh.get_aabb()
			var c := b.get_center()
			var d := b.size.length() * 2.0
			if ang == 0.0:
				c.y = b.end.y - 0.17
				d = 1.2
			cam.position = c + Vector3(sin(deg_to_rad(ang)), 0.12, cos(deg_to_rad(ang))) * d
			cam.look_at(c)
			for k in 3:
				await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%02d.png" % [OS.get_environment("PYC_SAL"), n])
			n += 1
			mi.free()
	get_tree().quit()
