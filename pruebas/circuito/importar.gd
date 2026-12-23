extends SceneTree
## Pasa /tmp/circ/mallas.* y plano.json (pruebas/circuito/*.py) a modelos/neon.res
func _init() -> void:
	var cab: Array = JSON.parse_string(FileAccess.get_file_as_string("/tmp/circ/mallas.json"))
	var f := FileAccess.open("/tmp/circ/mallas.bin", FileAccess.READ)
	var todo := Resource.new()
	var lista: Array = []
	for t: Dictionary in cab:
		var m := ArrayMesh.new()
		for s: Dictionary in t["sup"]:
			var nv := int(s["nv"])
			f.seek(int(s["pos"]))
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = f.get_buffer(nv * 12).to_vector3_array()
			a[Mesh.ARRAY_NORMAL] = f.get_buffer(nv * 12).to_vector3_array()
			a[Mesh.ARRAY_TEX_UV] = f.get_buffer(nv * 8).to_vector2_array()
			a[Mesh.ARRAY_TEX_UV2] = f.get_buffer(nv * 8).to_vector2_array()
			a[Mesh.ARRAY_COLOR] = f.get_buffer(nv * 16).to_color_array()
			a[Mesh.ARRAY_INDEX] = f.get_buffer(int(s["ni"]) * 4).to_int32_array()
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES if s["mat"] != "fachada" else 0)
			m.surface_set_name(m.get_surface_count() - 1, str(s["mat"]))
		lista.append([str(t["grupo"]), int(t["k"]), m])
	todo.set_meta("mallas", lista)
	var q: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("/tmp/circ/plano.json"))
	for k in ["P", "T", "N"]:
		var v := PackedVector3Array()
		for u: Array in q[k]:
			v.append(Vector3(u[0], u[1], u[2]))
		todo.set_meta(k, v)
	for k in ["W", "K", "cur", "h"]:
		todo.set_meta(k, PackedFloat32Array(q[k]))
	var co := PackedColorArray()
	for u: Array in q["col"]:
		co.append(Color(u[0], u[1], u[2]))
	todo.set_meta("col", co)
	for k in ["pads", "rec", "huecos", "trafico"]:
		var l: Array = []
		for u: Array in q[k]:
			l.append(PackedFloat32Array(u))
		todo.set_meta(k, l)
	var ts: Array = []
	for u: Array in q["torres"]:
		var pf := PackedFloat32Array()
		for t2: Array in u:
			pf.append_array(PackedFloat32Array(t2))
		ts.append(pf)
	todo.set_meta("torres", ts)
	todo.set_meta("marc", q["marc"])
	todo.set_meta("trozo", float(q["trozo"]))
	ResourceSaver.save(todo, "res://modelos/neon.res", ResourceSaver.FLAG_COMPRESS)
	print("neon.res ", lista.size(), " mallas ", FileAccess.get_file_as_bytes("res://modelos/neon.res").size() / 1024, " KB")
	quit()
