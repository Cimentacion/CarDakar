extends SceneTree
## Pasa /tmp/cd/*.json + .bin (pruebas/ciudad/hacer.py) a modelos/ciudad_*.res y el plano a modelos/ciudad_plano.res
func _init() -> void:
	for nom in ["ext", "cat", "sub"]:
		if not FileAccess.file_exists("/tmp/cd/%s.json" % nom):
			continue
		var cab: Array = JSON.parse_string(FileAccess.get_file_as_string("/tmp/cd/%s.json" % nom))
		var f := FileAccess.open("/tmp/cd/%s.bin" % nom, FileAccess.READ)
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
				a[Mesh.ARRAY_COLOR] = f.get_buffer(nv * 16).to_color_array()
				a[Mesh.ARRAY_INDEX] = f.get_buffer(int(s["ni"]) * 4).to_int32_array()
				m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
				m.surface_set_name(m.get_surface_count() - 1, str(s["mat"]))
			lista.append(m)
			todo.set_meta("k%d" % (lista.size() - 1), [str(t["grupo"]), int(t["k"][0]), int(t["k"][1])])
		todo.set_meta("mallas", lista)
		ResourceSaver.save(todo, "res://modelos/ciudad_%s.res" % nom, ResourceSaver.FLAG_COMPRESS)
		print(nom, " ", lista.size(), " mallas ", FileAccess.get_file_as_bytes("res://modelos/ciudad_%s.res" % nom).size() / 1024, " KB")
	if FileAccess.file_exists("/tmp/cd/plano.bin"):
		var f2 := FileAccess.open("/tmp/cd/plano.bin", FileAccess.READ)
		var r := Resource.new()
		var nz := 1341
		r.set_meta("sd", f2.get_buffer(nz * 161))
		r.set_meta("suelo", f2.get_buffer(nz * 4).to_float32_array())
		r.set_meta("carriles", [f2.get_buffer(nz * 4).to_float32_array(), f2.get_buffer(nz * 4).to_float32_array(), f2.get_buffer(nz * 4).to_float32_array()])
		r.set_meta("monte", f2.get_buffer(61 * 86 * 4).to_float32_array())      # x −240…240, z 620…1300, cada 8 m
		r.set_meta("eje", f2.get_buffer(nz * 4).to_float32_array())
		ResourceSaver.save(r, "res://modelos/ciudad_plano.res", ResourceSaver.FLAG_COMPRESS)
		print("plano ok")
	quit()
