extends SceneTree
## Hace texturas/r_trio_frente.png: los tres camioncitos vistos de frente, sin fondo (lo que se ve en el retrovisor de la cabina)
func _init() -> void:
	_va.call_deferred()

func _va() -> void:
	var Vista: GDScript = load("res://scripts/TrioVista.gd")
	load("res://scripts/Manga.gd").pon_luz(Vector2(0.72, 0.42))
	var t := Image.create(576, 192, false, Image.FORMAT_RGBA8)
	for k in 3:
		var sv := SubViewport.new()
		sv.size = Vector2i(384, 384)
		sv.transparent_bg = true
		sv.own_world_3d = true
		sv.msaa_3d = Viewport.MSAA_4X
		sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(sv)
		var f: Node3D = Vista.Furgo.new()
		sv.add_child(f)
		f.montar(k)
		f.mueve(0.0, 0.0, true, 0.0)
		var sol := DirectionalLight3D.new()
		sol.rotation_degrees = Vector3(-42, 150, 0)
		sv.add_child(sol)
		var c := Camera3D.new()
		c.projection = Camera3D.PROJECTION_ORTHOGONAL
		c.size = 2.55
		sv.add_child(c)
		c.position = Vector3(0, 1.22, 9)
		for i in 6:
			await process_frame
		var im := sv.get_texture().get_image()
		im.convert(Image.FORMAT_RGBA8)
		im.resize(192, 192, Image.INTERPOLATE_LANCZOS)
		t.blit_rect(im, Rect2i(0, 0, 192, 192), Vector2i(192 * k, 0))
		sv.queue_free()
	t.save_png("res://texturas/r_trio_frente.png")
	quit()
