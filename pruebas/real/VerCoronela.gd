extends "res://pruebas/real/Ver.gd"
## Mira a la Coronela montada y en marcha. DT=segundos entre posturas (simula el pelo; 0 = un segundo largo en cada una) VEL=m/s · gira con el séptimo dato de GAL (radianes). GAL=fase:k:alza:aire:apunta:yaw[;…]  OJO="x:y:z:mx:my:mz[:fov];…" SIN=id,id (esconde piezas) → /tmp/ver
const Cor := preload("res://scripts/Coronela.gd")
var nodos := {}

func _ready() -> void:
	super()
	var r := []
	load("res://scripts/Real.gd").partes("amazona", r)
	for q: Dictionary in r:
		var mi := MeshInstance3D.new()
		mi.mesh = q["m"]
		mi.material_override = q["mat"]
		add_child(mi)
		nodos[q["id"]] = mi
	for k in OS.get_environment("SIN").split(",", false):
		(nodos[k] as Node3D).visible = false

func _fotos(cam: Camera3D) -> void:
	var n := 0
	var pe := Cor.pelos()
	var dt := OS.get_environment("DT").to_float()
	var ve := OS.get_environment("VEL")
	for ga in OS.get_environment("GAL").split(";", false):
		var g := ga.split_floats(":")
		var p: Dictionary = Cor.caballo(g[0], g[1], g[2], g[3], g[0] * 0.6, 0.0)
		var j: Dictionary = Cor.postura(p, g[0], g[1], g[2], g[4], Vector3(sin(g[5]), -0.03, cos(g[5])), 0.0, 0.0, g[0] * 0.6)
		Cor.coloca(nodos, p, j)
		var b := Basis(Vector3.UP, g[6] if g.size() > 6 else 0.0)
		for i in (1 if dt > 0.0 else 60):
			Cor._peina(pe, p, j, b, b.z * (ve.to_float() if ve != "" else 11.0) * g[1], dt if dt > 0.0 else 1.0 / 40.0)
		for k: String in Cor.PELOS:
			Cor._pinta_pelo(pe[k], (nodos[k] as MeshInstance3D).material_override, k, p, j, b)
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
