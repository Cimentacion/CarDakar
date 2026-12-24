extends Node3D
## Mira Tintalba sin carrera. PYC_V="s:l:y:ds:dl:dy[:fov];…" · PYC_SAL carpeta
const T := preload("res://scripts/Tinta.gd")
var B: Dictionary
var cam := Camera3D.new()
var lista: PackedStringArray
var n := 0
var t := 0

func _p(s: float, l: float, y: float) -> Vector3:
	var N := (B["PT"] as Array).size()
	var i := posmod(int(floorf(s / 5.0)), N)
	var f := s / 5.0 - floorf(s / 5.0)
	var j := (i + 1) % N
	var a := Vector2(B["PT"][i][0], B["PT"][i][1]).lerp(Vector2(B["PT"][j][0], B["PT"][j][1]), f)
	var g := Vector2(B["TG"][i][0], B["TG"][i][1])
	return Vector3(a.x + g.y * l, lerpf(B["YR"][i], B["YR"][j], f) + y, a.y - g.x * l)

func _ready() -> void:
	B = JSON.parse_string(FileAccess.get_file_as_string("/tmp/tinta/base.json"))
	var t0 := Time.get_ticks_msec()
	T.montar(self, OS.get_environment("PYC_BAJA") != "")
	print("res:// montar ms ", Time.get_ticks_msec() - t0)
	var sol := DirectionalLight3D.new()
	sol.shadow_enabled = true
	add_child(sol)
	sol.look_at_from_position(Vector3(0.597, 0.696, -0.398) * 10.0, Vector3.ZERO)
	add_child(cam)
	var mar := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(12000, 12000)
	mar.mesh = pl
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.albedo_color = Color(0.16, 0.52, 0.60)
	mar.material_override = mm
	add_child(mar)
	cam.far = 6000.0
	cam.near = 0.25
	cam.environment = T.entorno()
	lista = OS.get_environment("PYC_V").split(";")
	_pon()

func _pon() -> void:
	var q := lista[n].split(":")
	var a := _p(float(q[0]), float(q[1]), float(q[2]))
	var b := _p(float(q[0]) + float(q[3]), float(q[1]) + float(q[4]), 0.0)
	b.y = a.y + float(q[5])
	cam.fov = float(q[6]) if q.size() > 6 else 70.0
	cam.look_at_from_position(a, b)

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
