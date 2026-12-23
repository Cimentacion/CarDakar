extends Node3D
## Fotos sueltas de la torre. PYC_CIUDAD="ext,cat" PYC_CAMS="x,y,z,mx,my,mz[,fov];…" PYC_CAPTURA=carpeta
const Torre := preload("res://scripts/Torre.gd")
func _ready() -> void:
	var we := WorldEnvironment.new()
	var en := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.25, 0.45, 0.8)
	sm.sky_horizon_color = Color(0.8, 0.8, 0.78)
	sm.ground_horizon_color = Color(0.7, 0.6, 0.45)
	sm.ground_bottom_color = Color(0.5, 0.4, 0.28)
	sky.sky_material = sm
	en.background_mode = Environment.BG_SKY
	en.sky = sky
	en.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	en.ambient_light_color = Color(0.62, 0.68, 0.82)
	en.ambient_light_energy = 0.75
	we.environment = en
	add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-42, float(OS.get_environment("PYC_SOL")) if OS.get_environment("PYC_SOL") != "" else 205.0, 0)
	sol.light_energy = 1.25
	sol.light_color = Color(1.0, 0.93, 0.8)
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 260.0
	add_child(sol)
	for nom in OS.get_environment("PYC_CIUDAD").split(","):
		var r: Resource = load("res://modelos/torre_%s.res" % nom)
		var tri := 0
		for m: ArrayMesh in r.get_meta("mallas"):
			var mi := MeshInstance3D.new()
			mi.mesh = m
			if nom != "ext":
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			Torre.pinta(m)
			for s in m.get_surface_count():
				tri += m.surface_get_array_index_len(s) / 3
			var kk: Array = r.get_meta("k%d" % (r.get_meta("mallas") as Array).find(m))
			if OS.get_environment("SOLO") != "" and kk[0] != OS.get_environment("SOLO"):
				continue
			if str(kk[0]).ends_with("_haz") and OS.get_environment("SINHAZ") != "":
				continue
			if str(kk[0]).ends_with("_det") or (OS.get_environment("SIN") != "" and kk[0] == OS.get_environment("SIN")):
				mi.visibility_range_end = 230.0
			add_child(mi)
		print(nom, " tri=", tri)
	for z in range(-200, 1100, 20):          # el llano de fuera
		if z >= -5 and z < 868:
			continue
		var mi := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(600, 20)
		mi.mesh = pm
		mi.position = Vector3(0, 0.25, z + 10 - (5 if z == -20 else 0))
		var mm := StandardMaterial3D.new()
		mm.albedo_color = Color(0.72, 0.54, 0.34)
		mi.material_override = mm
		add_child(mi)
	var cam := Camera3D.new()
	cam.far = 1500.0
	if OS.get_environment("PYC_CERCA") != "":
		cam.near = float(OS.get_environment("PYC_CERCA"))
	add_child(cam)
	cam.current = true
	DirAccess.make_dir_recursive_absolute(OS.get_environment("PYC_CAPTURA"))
	var i := 0
	for c in OS.get_environment("PYC_CAMS").split(";"):
		var v := c.split_floats(",")
		cam.fov = v[6] if v.size() > 6 else 65.0
		cam.look_at_from_position(Vector3(v[0], v[1], v[2]), Vector3(v[3], v[4], v[5]))
		for k in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%02d.png" % [OS.get_environment("PYC_CAPTURA"), i])
		print("foto ", i, " dibujos=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tri=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		i += 1
	get_tree().quit()
