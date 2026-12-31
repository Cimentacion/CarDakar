extends Node3D
func _ready() -> void:
	var en := WorldEnvironment.new()
	en.environment = Environment.new()
	en.environment.background_mode = Environment.BG_COLOR
	en.environment.background_color = Color(0.6, 0.7, 0.8)
	en.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	en.environment.ambient_light_color = Color.WHITE
	en.environment.ambient_light_energy = 0.6
	add_child(en)
	var so := DirectionalLight3D.new()
	so.rotation = Vector3(-0.8, 0.6, 0)
	add_child(so)
	var cam := Camera3D.new()
	cam.fov = 40
	add_child(cam)
	var i := 0
	var la := Label.new()
	la.add_theme_font_size_override("font_size", 26)
	add_child(la)
	for id in OS.get_environment("VI").split(","):
		var cfg := Datos.coche_nuevo(id)
		cfg["garrafas"] = []
		var t0 := Time.get_ticks_usec()
		var n := ModeloCoche.construir(cfg)
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		add_child(n)
		var f: Dictionary = n.get_meta("info")
		var te := float(f["techo"])
		var la_ := float(f.get("largo", 4.0))
		la.text = "%s %.0fms %s" % [id, ms, str(f.get("ruedas_visibles", true))]
		var d := maxf(la_, te * 1.4) * 1.25 + 1.0
		cam.look_at_from_position(Vector3(-d * 0.75, te * 0.75, d * 0.75), Vector3(0, te * 0.45, 0))
		for _k in 2:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/gal/%02d.png" % i)
		# perfil: por delante (x=0.3) a cada altura y ancho
		if OS.get_environment("PERFIL") != "":
			var fa := PackedVector3Array()
			for h: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
				if h.mesh == null: continue
				var tr := h.global_transform
				for v in h.mesh.get_faces():
					fa.append(tr * v)
			var tm := TriangleMesh.new()
			tm.create_from_faces(fa)
			var s: String = id + ": "
			var y := te + 0.15
			while y > 0.7:
				var a := tm.intersect_ray(Vector3(0.30, y, 14), Vector3(0, 0, -1))
				var b := tm.intersect_ray(Vector3(0.30, y, -14), Vector3(0, 0, 1))
				var za := (a["position"] as Vector3).z if not a.is_empty() else -99.0
				var zb := (b["position"] as Vector3).z if not b.is_empty() else -99.0
				var x := tm.intersect_ray(Vector3(9, y, minf(za, 9.0) - 0.8), Vector3(-1, 0, 0))
				s += "%.2f[%.2f %.2f x%.2f] " % [y, za, zb, (x["position"] as Vector3).x if not x.is_empty() else -9.0]
				y -= 0.10
			print(s)
		n.queue_free()
		i += 1
	get_tree().quit()
