extends Node3D
## Fotos de las figuras: PYC_IDS=a,b PYC_SAL=/tmp/x.png
func _ready() -> void:
	var F = preload("res://scripts/Figuras.gd")
	var ids := OS.get_environment("PYC_IDS").split(";" if ";" in OS.get_environment("PYC_IDS") else ",")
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
			# "a+b@x:y:z" monta varias piezas, cada una en su sitio
			var pzs := (id as String).split("+")
			mi.mesh = F.malla(pzs[0].get_slice("@", 0))
			for w in range(1, pzs.size()):
				var h := MeshInstance3D.new()
				h.mesh = F.malla(pzs[w].get_slice("@", 0))
				h.material_override = _mat(F, pzs[w].get_slice("@", 0))
				var q := pzs[w].get_slice("@", 1).split(":")
				h.position = Vector3(float(q[0]), float(q[1]), float(q[2]))
				mi.add_child(h)
			mi.material_override = _mat(F, pzs[0].get_slice("@", 0))
			add_child(mi)
			var b := mi.mesh.get_aabb()
			var c := b.get_center()
			var d := b.size.length() * 2.0
			if ang == 0.0:
				c.y = b.end.y - (0.17 if id != "virgen+virgen_manto@0:0:0" else 0.16)
				d = 1.2
			cam.position = c + Vector3(sin(deg_to_rad(ang)), 0.12, cos(deg_to_rad(ang))) * d
			cam.look_at(c)
			for k in 3:
				await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%02d.png" % [OS.get_environment("PYC_SAL"), n])
			n += 1
			mi.free()
	get_tree().quit()


func _mat(F, id: String) -> Material:
	var q: String = {"virgen": "virgen", "virgen_manto": "manto", "sumo_cabeza": "sumo", "cerdo_cabeza": "cerdo"}.get(id, "")
	return F.fino(q) if q != "" else F.material()
