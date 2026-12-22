extends SceneTree
## Pasa /tmp/senor.json (pruebas/senor.py) a mallas de Godot: modelos/senor_*.res
func _init() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("/tmp/senor.json"))
	for k: String in d.keys():
		var q: Dictionary = d[k]
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var c := PackedColorArray()
		for i in (q["h"] as Array).size():
			v.push_back(Vector3(q["v"][i * 3], q["v"][i * 3 + 1], q["v"][i * 3 + 2]))
			n.push_back(Vector3(q["n"][i * 3], q["n"][i * 3 + 1], q["n"][i * 3 + 2]))
			c.push_back(Color(q["c"][i * 3], q["c"][i * 3 + 1], q["c"][i * 3 + 2], float(q["h"][i]) * 0.5))
		var ix := PackedInt32Array()
		for t in q["t"]:
			ix.push_back(int(t))
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_INDEX] = ix
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		ResourceSaver.save(m, "res://modelos/senor_%s.res" % k, ResourceSaver.FLAG_COMPRESS)
	quit()
