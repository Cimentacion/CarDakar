extends Node3D
## Fotos sueltas del circuito. PYC_SS="s[:x:alto:atras];…" (cámara de carrera a s metros) PYC_CAPTURA=carpeta
const Neon := preload("res://scripts/Neon.gd")
func _ready() -> void:
	var we := WorldEnvironment.new()
	var en := Environment.new()
	var sky := Sky.new()
	sky.sky_material = Neon.cielo()
	en.background_mode = Environment.BG_SKY
	en.sky = sky
	en.fog_enabled = true
	en.fog_light_color = Color(0.36, 0.13, 0.37)
	en.fog_density = 0.00042
	en.fog_sky_affect = 0.0
	we.environment = en
	add_child(we)
	Neon.montar(self)
	var cam := Camera3D.new()
	cam.far = 4500.0
	cam.near = 0.15
	add_child(cam)
	cam.current = true
	DirAccess.make_dir_recursive_absolute(OS.get_environment("PYC_CAPTURA"))
	var i := 0
	for c in OS.get_environment("PYC_SS").split(";"):
		var v := c.split_floats(":")
		var x := v[1] if v.size() > 1 else 0.0
		var y := v[2] if v.size() > 2 else 4.2
		var at := v[3] if v.size() > 3 else 10.0
		cam.fov = 82.0
		var a := Neon.marco(v[0] - at, x)
		var b := Neon.marco(v[0] + 14.0, x)
		cam.look_at_from_position(a.origin + a.basis.y * y, b.origin + b.basis.y * 1.6, Neon.marco(v[0], x).basis.y)
		if v.size() > 4:          # desde fuera
			cam.look_at_from_position(b.origin + Vector3(v[4], v[5], v[6]), b.origin)
		for k in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%02d.png" % [OS.get_environment("PYC_CAPTURA"), i])
		print("foto ", i, " dibujos=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tri=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		i += 1
	get_tree().quit()
