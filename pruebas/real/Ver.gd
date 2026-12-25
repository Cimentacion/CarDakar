extends Node3D
## Mira un modelo suelto: V=nombre OJO="x:y:z:mx:my:mz[:fov];…" SAL=/tmp/ver  (SITIO="parte:x:y:z;…" coloca partes; DOBLE=1 las repite en espejo)
func _ready() -> void:
	var Real = load("res://scripts/Real.gd")
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var ps := ProceduralSkyMaterial.new()
	ps.sky_top_color = Color(0.2, 0.38, 0.7)
	ps.sky_horizon_color = Color(0.78, 0.86, 0.93)
	ps.ground_horizon_color = Color(0.72, 0.62, 0.48)
	ps.ground_bottom_color = Color(0.45, 0.36, 0.26)
	sky.sky_material = ps
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 0.85
	env.environment = e
	add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-38, float(OS.get_environment("SOL")) if OS.get_environment("SOL") != "" else -32.0, 0)
	sol.light_energy = 1.0
	sol.light_color = Color(1.0, 0.92, 0.82)
	sol.shadow_enabled = true
	add_child(sol)
	var suelo := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	var ms := StandardMaterial3D.new()
	ms.albedo_color = Color(0.42, 0.35, 0.28)
	ms.roughness = 1.0
	pm.material = ms
	suelo.mesh = pm
	add_child(suelo)
	var sitio := {}
	for q in OS.get_environment("SITIO").split(";", false):
		var w := q.split(":")
		if not sitio.has(w[0]):
			sitio[w[0]] = []
		(sitio[w[0]] as Array).append(Vector3(float(w[1]), float(w[2]), float(w[3])))
	for nom in OS.get_environment("V").split(",", false):
		for k: String in Real.partes_de(nom):
			if (nom + "/" + k) in OS.get_environment("QUITA").split(";"):
				continue
			for donde: Vector3 in sitio.get(k, [Vector3.ZERO]):
				var mi := MeshInstance3D.new()
				mi.mesh = Real.malla(nom, k)
				mi.material_override = load("res://scripts/Manga.gd").de(nom, k) if OS.get_environment("MANGA") != "" else Real.cristal_claro() if k == "cristal_claro" else Real.cristal() if k.begins_with("cristal") else Real.Maquinas.luz() if k.begins_with("luz") else Real.material(nom)
				mi.position = donde
				add_child(mi)
	var cam := Camera3D.new()
	get_viewport().msaa_3d = Viewport.MSAA_4X
	add_child(cam)
	_fotos.call_deferred(cam)

func _fotos(cam: Camera3D) -> void:
	var n := 0
	for o in OS.get_environment("OJO").split(";", false):
		var f := o.split_floats(":")
		cam.position = Vector3(f[0], f[1], f[2])
		cam.look_at(Vector3(f[3], f[4], f[5]))
		cam.fov = f[6] if f.size() > 6 else 35.0
		for i in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/ver/%02d.png" % n)
		n += 1
	get_tree().quit()
