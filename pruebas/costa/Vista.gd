extends Node3D
## Mira la isla sin arrancar la carrera. PYC_V="s:l:y:ds:dl:dy[:fov];…" (y sobre la carretera; mira a s+ds, l+dl, y+dy) · PYC_HORA · PYC_SAL carpeta
const Costa := preload("res://scripts/Costa.gd")
var cam := Camera3D.new()
var lista: PackedStringArray
var n := 0
var t := 0

func _p(s: float, l: float, y: float) -> Vector3:
	var i := posmod(int(floor(s / 5.0)), Costa.N)
	var q := Costa.PT[i] + Costa.TG[i] * fposmod(s, 5.0)
	return Vector3(q.x + Costa.TG[i].y * l, Costa.YR[i] + y, q.y - Costa.TG[i].x * l)

func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	if OS.get_environment("PYC_PIEZAS") != "":
		_piezas()
		return
	Costa.plano()
	var t1 := Time.get_ticks_msec()
	Costa.montar(self, OS.get_environment("PYC_BAJA") != "")
	print("datos %d ms, montar %d ms" % [t1 - t0, Time.get_ticks_msec() - t1])
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = Costa.cielo()
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sol := DirectionalLight3D.new()
	add_child(sol)
	Costa.ambiente(env, sol, int(OS.get_environment("PYC_HORA")) if OS.get_environment("PYC_HORA") != "" else 0)
	add_child(cam)
	cam.far = 6000.0
	lista = OS.get_environment("PYC_V").split(";")
	_pon()

func _pon() -> void:
	var q := lista[n].split(":")
	if modo_p:
		var cc := Vector3(float(q[0]), float(q[1]), float(q[2]))
		cam.fov = 40.0
		cam.look_at_from_position(cc + Vector3(0.45, 0.28, 1.0).normalized() * float(q[3]) * 1.75, cc)
		return
	var a := _p(float(q[0]), float(q[1]), float(q[2]))
	var b := _p(float(q[0]) + float(q[3]), float(q[1]) + float(q[4]), 0.0)
	if q[0].begins_with("@"):
		pass
	b.y = a.y + float(q[5])
	cam.fov = float(q[6]) if q.size() > 6 else 70.0
	cam.look_at_from_position(a, b)

func _process(_d: float) -> void:
	t += 1
	if t % 3 == 0:
		var im := get_viewport().get_texture().get_image()
		im.save_png("%s/v_%02d.png" % [OS.get_environment("PYC_SAL"), n])
		var r := RenderingServer
		print("v%d dibujos=%d tri=%d" % [n, r.get_rendering_info(r.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), r.get_rendering_info(r.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		n += 1
		if n >= lista.size():
			get_tree().quit()
			return
		_pon()


## Catálogo de piezas en fila: PYC_PIEZAS="palma0,pino0,…"  PYC_V="dist:alto:giro"
func _piezas() -> void:
	Costa.plano()
	var res: Resource = load("res://modelos/costa_piezas.res")
	var nom: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("/tmp/costa/piezas_info.json"))
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = Costa.cielo()
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sol := DirectionalLight3D.new()
	add_child(sol)
	Costa.ambiente(env, sol, 0)
	add_child(cam)
	cam.far = 6000.0
	var su := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(400, 400)
	su.mesh = pl
	var ms := StandardMaterial3D.new()
	ms.albedo_color = Color(0.86, 0.78, 0.6)
	su.material_override = ms
	add_child(su)
	var n0 := 0
	for id in OS.get_environment("PYC_PIEZAS").split(","):
		var m: ArrayMesh
		for q: Array in res.get_meta("mallas"):
			if int(q[1]) == int(nom[id][0]):
				m = q[2]
		var ab := m.get_aabb()
		var o := Vector3(n0 * 500.0, 0, 0)
		for i in m.get_surface_count():
			m.surface_set_material(i, Costa.material(m.surface_get_name(i)))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.use_colors = true
		mm.mesh = m
		mm.instance_count = 2
		mm.set_instance_transform(0, Transform3D(Basis(), o))
		mm.set_instance_transform(1, Transform3D(Basis(Vector3.UP, 2.4), o + Vector3(ab.size.x * 0.75 + ab.size.z * 0.6 + 0.4, 0, 0)))
		mm.set_instance_color(0, Color.WHITE)
		mm.set_instance_color(1, Color.WHITE)
		mm.set_instance_custom_data(0, Color(0.9, 0.12, 0.1, 0.1))
		mm.set_instance_custom_data(1, Color(0.1, 0.4, 0.8, 0.4))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		add_child(mi)
		var s2 := su.duplicate()
		s2.position = o + Vector3(0, minf(0.0, ab.position.y), 0)
		add_child(s2)
		var c := o + Vector3(ab.size.x * 0.4, ab.get_center().y, 0)
		var r := maxf(ab.size.length(), 1.0)
		lista.append("%f:%f:%f:%f:%f:%f" % [c.x, c.y, c.z, r, 0, 0])
		n0 += 1
	modo_p = true
	_pon()

var modo_p := false
