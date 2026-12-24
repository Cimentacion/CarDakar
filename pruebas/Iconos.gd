extends Node
## Hace una foto con fondo transparente de cada pieza. Luego pruebas/iconos_atlas.py monta texturas/iconos.png.
## Uso: PYC_ICONOS=carpeta [PYC_SOLO=id,id] godot --path . res://pruebas/Iconos.tscn

const M := preload("res://scripts/Malla.gd")
const MI := preload("res://pruebas/ModelosIconos.gd")
const E3 := preload("res://scripts/Motor3D.gd")
const P := preload("res://scripts/Piezas.gd")
const Andante := preload("res://scripts/Andante.gd")
const TAM := 448
const COL_COCHES := ["d8321f", "2f6fe0", "f2b91e", "2fa04e", "e8751a", "c02a50", "8a45d8", "3a4048", "e02a20", "eef0f2", "2c2c34", "5b7d3a"]

var sv: SubViewport
var cam: Camera3D
var actual: Node3D
var hechos := 0


func _ready() -> void:
	sv = SubViewport.new()
	sv.size = Vector2i(TAM, TAM)
	sv.transparent_bg = true
	sv.own_world_3d = true
	sv.msaa_3d = Viewport.MSAA_4X
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	var we := WorldEnvironment.new()
	var en := Environment.new()
	var sky := Sky.new()
	var ps := ProceduralSkyMaterial.new()
	ps.sky_top_color = Color(0.85, 0.9, 1.0)
	ps.sky_horizon_color = Color(1.0, 0.98, 0.94)
	ps.ground_horizon_color = Color(0.5, 0.47, 0.45)
	ps.ground_bottom_color = Color(0.2, 0.19, 0.2)
	sky.sky_material = ps
	en.background_mode = Environment.BG_COLOR
	en.background_color = Color(0, 0, 0, 0)
	en.sky = sky
	en.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	en.ambient_light_color = Color(0.86, 0.9, 1.0)
	en.ambient_light_energy = 0.75
	en.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	we.environment = en
	sv.add_child(we)
	for q in [[Vector3(-38, -38, 0), 1.5, Color(1.0, 0.97, 0.9)], [Vector3(-12, 62, 0), 0.6, Color(0.7, 0.82, 1.0)], [Vector3(-30, 168, 0), 1.0, Color(1, 1, 1)]]:
		var l := DirectionalLight3D.new()
		l.rotation_degrees = q[0]
		l.light_energy = q[1]
		l.light_color = q[2]
		sv.add_child(l)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.near = 0.1
	cam.far = 100.0
	sv.add_child(cam)
	_todo.call_deferred()


func _malla(s: RefCounted) -> Node3D:
	var mi := MeshInstance3D.new()
	mi.mesh = s.malla()
	mi.material_override = ModeloCoche.material_rueda()
	return mi


func _coche(id: String, i: int) -> Node3D:
	var cfg := Datos.coche_nuevo(id)
	cfg["c1"] = COL_COCHES[i % COL_COCHES.size()]
	cfg["c2"] = "f4f1e6" if i % COL_COCHES.size() != 9 else "d8321f"
	cfg["garrafas"] = []
	if id == "berlina31":
		cfg["c1"] = "1d3f86"
		cfg["ruedas"] = "radios_clasicas"
	if id == "carro_caballos":
		cfg["c1"] = "17171c"
	if id == "testudo":
		cfg["c1"] = "b3261c"
	if id == "salchicha":
		cfg["c1"] = "a9602c"
	if id == "avispon":
		cfg["c1"] = "f2b91e"
		cfg["ruedas"] = "slicks"
	var n := ModeloCoche.construir(cfg)
	for mi: MeshInstance3D in n.find_children("Cuerpo", "MeshInstance3D", true, false):
		(mi.material_override as ShaderMaterial).set_shader_parameter("suciedad", 0.0)
	if n.has_meta("piezas"):
		var an := Andante.new()
		add_child(n)
		an.empezar(n, id)
		for k in 20:
			an.taller(0.05)
		remove_child(n)
	return n


func _rueda(id: String) -> Node3D:
	var s := M.new()
	var vis := str(Datos.ruedas(id).get("visual", ""))
	match id:
		"oruga", "oruga_gigante", "oruga_ligera", "oruga_trepadora":
			var r: float = {"oruga": 0.36, "oruga_gigante": 0.5, "oruga_ligera": 0.3, "oruga_trepadora": 0.42}[id]
			M.oruga(s, 0.0, 0.42 if id != "oruga_ligera" else 0.3, M.perfil_oruga(-0.75, 0.75, r), 0.08 if id == "oruga_trepadora" else 0.03)
			for k in 4:
				var z := -0.66 + k * 0.44
				M.t(s, Vector3(0.0, r, z), Vector3(0.22, r, z), r * 0.62, r * 0.62, Color(0.55, 0.6, 0.4) if id != "oruga_ligera" else Color(1.0, 0.6, 0.1), 18)
				M.t(s, Vector3(0.22, r, z), Vector3(0.24, r, z), r * 0.25, r * 0.25, Color(0.85, 0.86, 0.9), 12)
			return _malla(s)
		"arana":
			var l: Array = []
			for k in 4:
				var a := lerpf(-1.0, 1.0, k / 3.0)
				for l2 in [-1.0, 1.0]:
					l.append({"cad": Vector3(l2 * 0.25, 1.35, a * 0.5), "pie": Vector3(l2 * (1.75 - 0.3 * absf(a)), 0.0, a * 1.5)})
			ModeloCoche.Patas.estatica(s, {"patas": l, "L1": 1.45, "L2": 2.25, "tipo": "arana"})
			M.redonda(s, Vector3(0, 1.4, 0), Vector3(0.75, 0.5, 1.5), 0.2, Color(0.8, 0.16, 0.12))
			return _malla(s)
		"sin_ruedas":
			for z in [-0.42, 0.42]:
				M.t(s, Vector3(0, 0.1, z), Vector3(0, 0.3, z), 0.34, 0.26, Color(0.82, 0.84, 0.88), 24, M.METAL)
				M.t(s, Vector3(0, 0.02, z), Vector3(0, 0.1, z), 0.3, 0.34, Color(0.2, 0.75, 1.0, 0.75), 24, M.LISA, M.LISA)
				for k in 3:
					M.t(s, Vector3(0, -0.1 - k * 0.11, z), Vector3(0, -0.07 - k * 0.11, z), 0.26 - k * 0.06, 0.26 - k * 0.06, Color(0.3, 0.8, 1.0, 0.75), 24, M.LISA, M.LISA)
			return _malla(s)
		"colchon":
			M.redonda(s, Vector3(0, 0.16, 0), Vector3(1.0, 0.34, 1.5), 0.16, Color(0.2, 0.21, 0.24))
			M.redonda(s, Vector3(0, 0.36, 0), Vector3(0.86, 0.14, 1.34), 0.06, Color(0.95, 0.6, 0.1))
			M.t(s, Vector3(0, 0.42, 0), Vector3(0, 0.5, 0), 0.32, 0.32, Color(0.8, 0.82, 0.86), 22, M.METAL, M.PANAL)
			return _malla(s)
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	var tipo := id
	mi.mesh = ModeloCoche.malla_rueda_tipo(tipo if ModeloCoche.NEUMATICOS.has(tipo) else (vis if vis != "" else "normal"))
	mi.material_override = null if vis.begins_with("r_") else ModeloCoche.material_rueda()
	var an: float = {"record": 0.2, "avion": 0.24, "estrechas": 0.2, "balonas": 0.42, "slicks": 0.44, "tractor": 0.4, "balon_playa": 0.5, "carretilla": 0.22, "carruaje": 0.18, "radios_clasicas": 0.34, "tren": 0.24}.get(id, 0.32)
	mi.scale = Vector3(an, 0.5, 0.5)
	n.add_child(mi)
	return n


func _real(id: String) -> Node3D:
	var R = ModeloCoche.Bichos.Dos.Real
	var mi := MeshInstance3D.new()
	mi.mesh = R.malla(R.PIEZAS[id][0], R.PIEZAS[id][1])
	mi.material_override = R.material(R.PIEZAS[id][0])
	return mi


func _nivel(id: String) -> Node3D:
	if ModeloCoche.Bichos.Dos.Real.PIEZAS.has(id):
		return _real(id)
	var s := M.new()
	if MI.pieza(s, id):
		return _malla(s)
	var cfg := Datos.coche_nuevo("utilitario")
	cfg["garrafas"] = []
	var info := ModeloCoche._cuerpo(M.new(), cfg, true)
	s = M.new()
	if P.VISIBLES.has(id):
		P._pieza(s, id, cfg, info)
	else:
		cfg["niv"][id] = 4
		ModeloCoche._extras(s, cfg, info)
	if info.has("nodos_techo"):
		var kb: Node3D = load("res://scripts/Kebab.gd").new()
		kb.montar(Vector3.ZERO)
		kb.rotation.y = PI
		return kb
	if info.has("figuras_remolque"):
		var rv: Node3D = load("res://scripts/RemolqueVivo.gd").new()
		rv.montar(id, 0.0, ModeloCoche.material_rueda())
		return rv
	if s.vacia():
		return null
	return _malla(s)


func _foto(clave: String, n: Node3D, yaw := 35.0, pitch := -22.0) -> void:
	if n == null:
		printerr("SIN MODELO ", clave)
		return
	if actual:
		actual.free()
	actual = n
	sv.add_child(n)
	cam.rotation_degrees = Vector3(pitch, yaw, 0)
	# encuadre exacto con los vértices proyectados
	var b := cam.global_transform.basis
	var mn := Vector2(1e9, 1e9)
	var mx := Vector2(-1e9, -1e9)
	var lista := n.find_children("*", "MeshInstance3D", true, false)
	if n is MeshInstance3D:
		lista.append(n)
	var cz := 0.0
	for mi: MeshInstance3D in lista:
		if not mi.is_visible_in_tree():
			continue
		var t := mi.global_transform
		for v in (mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
			var q := t * v
			var p := Vector2(q.dot(b.x), q.dot(b.y))
			mn = mn.min(p)
			mx = mx.max(p)
	for mm: MultiMeshInstance3D in n.find_children("*", "MultiMeshInstance3D", true, false):
		var ab := mm.multimesh.mesh.get_aabb()
		for k in mm.multimesh.instance_count:
			for e in 8:
				var q := mm.global_transform * (mm.multimesh.get_instance_transform(k) * ab.get_endpoint(e))
				var p := Vector2(q.dot(b.x), q.dot(b.y))
				mn = mn.min(p)
				mx = mx.max(p)
	var c := (mn + mx) * 0.5
	cam.size = maxf(mx.x - mn.x, mx.y - mn.y) * 1.12
	if clave == "c:vedette":
		cam.size *= 1.24          # los brazos los dobla el shader: suben más que su malla
	cam.global_position = b.x * c.x + b.y * c.y + b.z * 40.0
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	sv.get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("PYC_ICONOS"), clave.replace(":", "+")])
	hechos += 1


func _todo() -> void:
	DirAccess.make_dir_recursive_absolute(OS.get_environment("PYC_ICONOS"))
	var solo := OS.get_environment("PYC_SOLO").split(",", false)
	var L: Array = []
	for i in Datos.CARROCERIAS.size():
		var id: String = Datos.CARROCERIAS[i]["id"]
		L.append(["c:" + id, _coche.bind(id, i), {"golfista": -48.0, "triciclo_luna": 148.0}.get(id, 38.0), -16.0])
	for r in Datos.RUEDAS:
		L.append(["r:" + r["id"], _rueda.bind(r["id"]), 58.0, -14.0])
	for m in Datos.MOTORES:
		if ModeloCoche.Bichos.Dos.Real.PIEZAS.has("m:" + str(m["id"])):
			L.append(["m:" + m["id"], _real.bind("m:" + str(m["id"])), 34.0, -20.0])
			continue
		L.append(["m:" + m["id"], func():
			var s := M.new()
			E3.dibuja(s, m["id"])
			return _malla(s), 34.0, -20.0])
	for g in [Datos.PIEZAS, Datos.NIVELES, Datos.QUITABLES, Datos.ARMAS]:
		for p in g:
			L.append([str(p["id"]), _nivel.bind(p["id"]), 145.0 if p["id"] in ["vater", "ventilador"] else (218.0 if p["id"] == "remolque_barbacoa" else 35.0), -22.0])
	for id in ["dinero", "donar", "listo", "volver", "quitar", "slot", "reparar", "tecnico", "truco", "pintura", "pintura2", "patron", "garrafa", "mezcla",
			"patrocinio", "prima", "kilometraje", "apuestas", "contactos", "surtido", "repuesto", "chatarra"]:
		L.append(["s:" + id, func():
			var s := M.new()
			MI.simbolo(s, id)
			return _malla(s), 22.0, -16.0])
	for id in ["rebobinar", "trago", "latigo", "cuerda"]:
		L.append([id, _nivel.bind(id), 20.0, -14.0])
	for id in ["pizza_luna", "batido_luna", "loncha_luna"]:
		L.append([id, _nivel.bind(id), 0.0, 0.0])
	L.append(["piel", _nivel.bind("piel"), 30.0, -24.0])
	var vistos := {}
	for q in L:
		if vistos.has(q[0]) or (not solo.is_empty() and not solo.has(q[0])):
			continue
		vistos[q[0]] = true
		await _foto(q[0], (q[1] as Callable).call(), q[2], q[3])
	print("ICONOS ", hechos)
	get_tree().quit()
