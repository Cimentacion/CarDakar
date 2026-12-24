extends Node3D
## Mira la ruta al abismo sin carrera. PYC_V="s:l:y:ds:dl:dy[:fov];…" · PYC_SAL carpeta
const K := preload("res://scripts/Costa.gd")
var cam := Camera3D.new()
var sol := DirectionalLight3D.new()
var lista: PackedStringArray
var n := 0
var t := 0

func _p(s: float, l: float, y: float) -> Vector3:
	var i := clampi(int(s / 5.0), 0, K.N - 2)
	var f := s / 5.0 - i
	var a := K.PT[i].lerp(K.PT[i + 1], f)
	var g := K.TG[i]
	return Vector3(a.x + g.y * l, lerpf(K.YR[i], K.YR[i + 1], f) + y, a.y - g.x * l)

func _ready() -> void:
	K.cual = 1
	var t0 := Time.get_ticks_msec()
	K.montar(self, OS.get_environment("PYC_BAJA") != "")
	print("res:// montar ms ", Time.get_ticks_msec() - t0)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	add_child(we)
	sol.shadow_enabled = true
	add_child(sol)
	add_child(cam)
	cam.far = 6000.0
	cam.near = 0.25
	cam.environment = K.Abismo.entorno()
	lista = OS.get_environment("PYC_V").split(";")
	_pon()

func _pon() -> void:
	var q := lista[n].split(":")
	var s := float(q[0])
	var a := _p(s, float(q[1]), float(q[2]))
	var b := _p(s + float(q[3]), float(q[1]) + float(q[4]), 0.0)
	b.y = a.y + float(q[5])
	cam.fov = float(q[6]) if q.size() > 6 else 70.0
	cam.look_at_from_position(a, b)
	K.Abismo.tinte(cam.environment, s, 9.0, {})
	var l: Array = K.Abismo.luz(s)
	sol.light_energy = l[6]
	sol.light_color = l[5]
	sol.rotation = Vector3(-0.72 if s < 4330.0 else -1.38, 0.9, 0)
	K.sol_piezas(sol)
	K.Abismo.bruma(l[1], l[2], sol.shadow_enabled)
	var mar = K._mats.get("mar")
	if mar is ShaderMaterial:
		mar.set_shader_parameter("luz", Vector3(1, 1, 1).lerp(Vector3(0.42, 0.46, 0.48), l[8]))
		mar.set_shader_parameter("cielo", Vector3(0.24, 0.52, 0.86).lerp(Vector3(0.34, 0.40, 0.44), l[8]))
	K._relleno = Vector3(0.42, 0.49, 0.62)

func _process(_d: float) -> void:
	t += 1
	if t % 3 == 0:
		get_viewport().get_texture().get_image().save_png("%s/v_%02d.png" % [OS.get_environment("PYC_SAL"), n])
		var r := RenderingServer
		print("v%d dibujos=%d tri=%d" % [n, r.get_rendering_info(r.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), r.get_rendering_info(r.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		n += 1
		if n >= lista.size():
			get_tree().quit()
			return
		_pon()
