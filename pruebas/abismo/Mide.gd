extends Node3D
## Cronometra la ruta: qué cuesta cada material en cada sitio. PYC_S="200;900;…" PYC_BAJA=1
const K := preload("res://scripts/Costa.gd")
var cam := Camera3D.new()
var grupos := {}

func _ready() -> void:
	K.cual = int(OS.get_environment("PYC_CUAL")) if OS.get_environment("PYC_CUAL") != "" else 1
	K.montar(self, OS.get_environment("PYC_BAJA") != "")
	var nom := {}
	for d: Dictionary in [K._mats, K.Abismo._mats]:
		for k in d:
			nom[d[k]] = str(k)
	_junta(self, nom)
	var sol := DirectionalLight3D.new()
	sol.shadow_enabled = OS.get_environment("PYC_SOMBRA") != ""
	sol.directional_shadow_max_distance = 45.0
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(sol)
	sol.rotation = Vector3(-0.72, 0.9, 0)
	K.sol_piezas(sol)
	add_child(cam)
	cam.fov = 70.0
	cam.far = 6000.0
	cam.environment = (K.Abismo.entorno() if K.cual == 1 else Environment.new())
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	Engine.max_fps = 0
	for q in OS.get_environment("PYC_S").split(";"):
		await _sitio(float(q))
	get_tree().quit()

func _junta(n: Node, nom: Dictionary) -> void:
	for h in n.get_children():
		var m: Material = null
		if h is MeshInstance3D and (h as MeshInstance3D).mesh != null:
			m = (h as MeshInstance3D).material_override if (h as MeshInstance3D).material_override != null else (h as MeshInstance3D).mesh.surface_get_material(0)
		elif h is MultiMeshInstance3D:
			m = (h as MultiMeshInstance3D).material_override if (h as MultiMeshInstance3D).material_override != null else (h as MultiMeshInstance3D).multimesh.mesh.surface_get_material(0)
		if h is GeometryInstance3D:
			var k: String = ("mm:" if h is MultiMeshInstance3D else "") + str(nom.get(m, "?"))
			if not grupos.has(k):
				grupos[k] = []
			grupos[k].append(h)
		_junta(h, nom)

func _ms(n := 5) -> float:
	await get_tree().process_frame
	await get_tree().process_frame
	var l: Array = []
	for i in n:
		var t := Time.get_ticks_usec()
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image()
		l.append((Time.get_ticks_usec() - t) / 1000.0)
		await get_tree().process_frame
	l.sort()
	return l[n / 2]

func _sitio(s: float) -> void:
	var i := int(s / 5.0)
	var p := K.PT[i]
	var t := K.TG[i]
	cam.look_at_from_position(Vector3(p.x, K.YR[i] + 3.0, p.y), Vector3(p.x + t.x * 30.0, K.YR[mini(i + 6, K.N - 1)] + 2.6, p.y + t.y * 30.0))
	var v := {}
	if K.cual == 1:
		K.Abismo.tinte(cam.environment, s, 1.0, v)
	var base := await _ms(7)
	var r := RenderingServer
	var tx := "s=%d total %.0f ms, dibujos %d, tri %d · " % [s, base, r.get_rendering_info(r.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), r.get_rendering_info(r.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)]
	var tri0: int = r.get_rendering_info(r.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var dc0: int = r.get_rendering_info(r.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	if OS.get_environment("PYC_TOTAL") != "":
		print(tx)
		return
	var l: Array = []
	for k: String in grupos:
		for g in grupos[k]:
			g.visible = false
	tx += "vacío %.0f · " % (await _ms(5))
	for k: String in grupos:
		for g in grupos[k]:
			g.visible = true
	for k: String in grupos:
		for g in grupos[k]:
			g.visible = false
		var m := await _ms(5)
		l.append([base - m, k, tri0 - int(r.get_rendering_info(r.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)), dc0 - int(r.get_rendering_info(r.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))])
		for g in grupos[k]:
			g.visible = true
	l.sort_custom(func(a, b): return a[0] > b[0])
	for q in l.slice(0, 9):
		if q[2] > 0:
			tx += "%s %.0fms %dktri %dd | " % [q[1], q[0], q[2] / 1000, q[3]]
	print(tx)
