extends "res://pruebas/real/Ver.gd"
## Mira a la Vedette montada y en postura de baile. BAILE=tiempo[;tiempo…] (0..32; la patada va en el 15) AN=0..1 andando GIRO=volante CALVA=1 sin cabeza OJO="x:y:z:mx:my:mz[:fov];…" → /tmp/ver
var nodos := {}
var ved := load("res://scripts/Vedette.gd")

func _ready() -> void:
	super()
	var r := []
	load("res://scripts/Real.gd").partes("vedette", r)
	for q: Dictionary in r:
		var mi := MeshInstance3D.new()
		mi.mesh = q["m"]
		mi.material_override = q["mat"]
		add_child(mi)
		nodos[q["id"]] = mi

func _fotos(cam: Camera3D) -> void:
	var n := 0
	(nodos["cabeza"] as Node3D).visible = OS.get_environment("CALVA") == ""
	for b in OS.get_environment("BAILE").split_floats(";", false):
		ved.coloca(nodos, ved.postura(b, float("0" + OS.get_environment("AN")), OS.get_environment("GIRO").to_float(), b * 0.5))
		for o in OS.get_environment("OJO").split(";", false):
			var f := o.split_floats(":")
			cam.position = Vector3(f[0], f[1], f[2])
			cam.look_at(Vector3(f[3], f[4], f[5]))
			cam.fov = f[6] if f.size() > 6 else 35.0
			for i in 2:
				await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("/tmp/ver/%03d.png" % n)
			n += 1
	get_tree().quit()
