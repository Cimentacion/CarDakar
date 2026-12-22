extends SceneTree
## Pasa /tmp/mo/mono.json + .bin y meta.json (pruebas/monolitos/hacer.py) a modelos/monolitos.res
func _init() -> void:
	var cab: Array = JSON.parse_string(FileAccess.get_file_as_string("/tmp/mo/mono.json"))
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("/tmp/mo/meta.json"))
	var f := FileAccess.open("/tmp/mo/mono.bin", FileAccess.READ)
	var todo := Resource.new()
	var ms := {}
	for t: Dictionary in cab:
		var m := ArrayMesh.new()
		for s: Dictionary in t["sup"]:
			var nv := int(s["nv"])
			f.seek(int(s["pos"]))
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			var v := f.get_buffer(nv * 12).to_vector3_array()
			for i in nv:
				v[i].z -= 2000.0
			a[Mesh.ARRAY_VERTEX] = v
			a[Mesh.ARRAY_NORMAL] = f.get_buffer(nv * 12).to_vector3_array()
			a[Mesh.ARRAY_TEX_UV] = f.get_buffer(nv * 8).to_vector2_array()
			a[Mesh.ARRAY_COLOR] = f.get_buffer(nv * 16).to_color_array()
			a[Mesh.ARRAY_INDEX] = f.get_buffer(int(s["ni"]) * 4).to_int32_array()
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
			m.surface_set_name(m.get_surface_count() - 1, str(s["mat"]))
		ms[str(t["grupo"])] = m
	for k: String in meta:
		meta[k]["r"] = PackedFloat32Array(meta[k]["r"])
	todo.set_meta("mallas", ms)
	todo.set_meta("fichas", meta)
	ResourceSaver.save(todo, "res://modelos/monolitos.res", ResourceSaver.FLAG_COMPRESS)
	print(ms.keys(), " ", FileAccess.get_file_as_bytes("res://modelos/monolitos.res").size() / 1024, " KB")
	quit()
