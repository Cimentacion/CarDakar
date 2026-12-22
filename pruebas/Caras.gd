extends Node
## Busca caras del revés: pinta de magenta lo que se ve por detrás y de cian lo que tiene la normal al contrario,
## da vueltas a cada modelo y cuenta píxeles. PYC_CARAS=carpeta [PYC_SOLO=id,id]

const M := preload("res://scripts/Malla.gd")
const P := preload("res://scripts/Piezas.gd")
const MI := preload("res://pruebas/ModelosIconos.gd")
const E3 := preload("res://scripts/Motor3D.gd")
const TAM := 220
var sv: SubViewport
var cam: Camera3D
var mat: ShaderMaterial
var actual: Node3D


func _ready() -> void:
	sv = SubViewport.new()
	sv.size = Vector2i(TAM, TAM)
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	sv.add_child(cam)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color.BLACK
	sv.add_child(we)
	mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled;
varying vec3 nn;
void vertex() { nn = (MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz; }
void fragment() {
	float d = dot(normalize(nn), VIEW);
	if (!FRONT_FACING) { ALBEDO = vec3(1.0, 0.0, 1.0); }
	else if (d < -0.35) { ALBEDO = vec3(0.0, 1.0, 1.0); }
	else { ALBEDO = vec3(0.12 + 0.3 * clamp(d, 0.0, 1.0)); }
}
"""
	mat.shader = sh
	_todo.call_deferred()


func _mi(m: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	return mi


func _pieza(id: String) -> Node3D:
	var cfg := Datos.coche_nuevo("utilitario")
	cfg["garrafas"] = []
	var info := ModeloCoche._cuerpo(M.new(), cfg, true)
	var s := M.new()
	P._pieza(s, id, cfg, info)
	return _mi(s.malla()) if not s.vacia() else null


func _todo() -> void:
	var L: Array = []
	for c in Datos.CARROCERIAS:
		L.append(["c_" + str(c["id"]), func(): var g := Datos.coche_nuevo(c["id"]); g["garrafas"] = []; return ModeloCoche.construir(g)])
		L.append(["lejos_" + str(c["id"]), func(): return _mi(ModeloCoche.malla_ia(c["id"]))])
	for q in [["capo", "utilitario"], ["puertas", "utilitario"], ["paragolpes", "utilitario"], ["techo", "utilitario"], ["cristales", "utilitario"], ["capo", "todoterreno"], ["techo", "pickup"], ["capo", "berlina31"]]:
		L.append(["sin_%s_%s" % q, func(): var g := Datos.coche_nuevo(q[1]); g["garrafas"] = []; g["quitado"] = [q[0]]; return ModeloCoche.construir(g)])
	for r in Datos.RUEDAS:
		L.append(["r_" + str(r["id"]), func(): var g := Datos.coche_nuevo("utilitario"); g["garrafas"] = []; g["ruedas"] = r["id"]; return ModeloCoche.construir(g)])
		var vis := str(r.get("visual", r["id"]))
		if not vis in ["oruga", "oruga_g", "oruga_t", "ninguna", "falda"]:
			L.append(["solo_" + str(r["id"]), func(): var mi := _mi(ModeloCoche.malla_rueda_tipo(vis)); mi.scale = Vector3(0.5, 1, 1); return mi])
			L.append(["solo12_" + str(r["id"]), func(): var mi := _mi(ModeloCoche.malla_rueda_tipo(vis, 12)); mi.scale = Vector3(0.5, 1, 1); return mi])
	for id in P.VISIBLES:
		L.append(["p_" + id, func(): return _pieza(id)])
	for m in Datos.MOTORES:
		L.append(["m_" + str(m["id"]), func(): var s := M.new(); E3.dibuja(s, m["id"]); return _mi(s.malla())])
	var solo := OS.get_environment("PYC_SOLO").split(",", false)
	var dir := OS.get_environment("PYC_CARAS")
	DirAccess.make_dir_recursive_absolute(dir)
	for q in L:
		if not solo.is_empty() and not solo.has(q[0]):
			continue
		var n: Node3D = (q[1] as Callable).call()
		if n == null:
			continue
		if actual:
			actual.free()
		actual = n
		sv.add_child(n)
		_dobles(n, q[0])
		var caja := AABB()
		var pri := true
		var lista := n.find_children("*", "MeshInstance3D", true, false)
		if n is MeshInstance3D:
			lista.append(n)
		for mi: MeshInstance3D in lista:
			mi.material_override = mat
			var b := mi.global_transform * mi.get_aabb()
			caja = b if pri else caja.merge(b)
			pri = false
		var peor := 0
		var total := 0
		var im_peor: Image
		var visto := ""
		cam.size = caja.size.length() * 1.02
		for v in [[20.0, -12.0], [65.0, -12.0], [110.0, -12.0], [155.0, -12.0], [200.0, -12.0], [245.0, -12.0], [290.0, -12.0], [335.0, -12.0], [45.0, -50.0], [225.0, -50.0], [0.0, -2.0], [90.0, -2.0], [180.0, -2.0], [270.0, -2.0]]:
			cam.rotation_degrees = Vector3(v[1], v[0], 0)
			cam.global_position = caja.get_center() + cam.global_transform.basis.z * 60.0
			cam.far = 200.0
			await RenderingServer.frame_post_draw
			var im := sv.get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			var d := im.get_data()
			var malos := 0
			for k in range(0, d.size(), 3):
				if d[k + 2] > 200:
					malos += 1
			total += malos
			if malos > peor:
				peor = malos
				im_peor = im
				visto = "%d/%d" % [int(v[0]), int(v[1])]
		if peor > 25:
			print("CARAS %5d peor=%4d %s vista=%s" % [total, peor, q[0], visto])
			im_peor.save_png("%s/%05d_%s.png" % [dir, 99999 - peor, q[0]])
	print("FIN CARAS")
	get_tree().quit()


## Caras repetidas en el mismo sitio mirando a lados contrarios (con el material de dos caras se pelean)
func _dobles(n: Node3D, nombre: String) -> void:
	var lista := n.find_children("*", "MeshInstance3D", true, false)
	if n is MeshInstance3D:
		lista.append(n)
	for mi: MeshInstance3D in lista:
		var arr := mi.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var vistos := {}
		var rep := 0
		var donde := Vector3.ZERO
		for t in range(0, ix.size(), 3):
			var ps: Array = [v[ix[t]].snappedf(0.001), v[ix[t + 1]].snappedf(0.001), v[ix[t + 2]].snappedf(0.001)]
			if (ps[1] - ps[0]).cross(ps[2] - ps[0]).length() < 0.002:
				continue
			ps.sort()
			var k := str(ps)
			if vistos.has(k):
				rep += 1
				donde = ps[0]
			vistos[k] = true
		if rep > 0:
			print("DOBLES %4d %s %s" % [rep, nombre, donde])
