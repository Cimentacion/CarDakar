extends SceneTree
## Pasa /tmp/costa/*.json + .bin + juego.npz (vía datos.json) a modelos/costa_*.res. Uso: -- suelo piezas …
var DE := OS.get_environment("PYC_DE") if OS.get_environment("PYC_DE") != "" else "costa"          # costa o abismo

func _init() -> void:
	for nom in OS.get_cmdline_user_args():
		if nom == "datos":
			_datos()
			continue
		if nom == "sitios":
			var r := Resource.new()
			r.set_meta("tabla", JSON.parse_string(FileAccess.get_file_as_string("/tmp/%s/" % DE + "sitios.json")))
			r.set_meta("buf", FileAccess.get_file_as_bytes("/tmp/%s/" % DE + "sitios.bin").to_float32_array())
			ResourceSaver.save(r, "res://modelos/%s_sitios.res" % DE, ResourceSaver.FLAG_COMPRESS)
			print("costa_sitios.res ", FileAccess.get_file_as_bytes("res://modelos/%s_sitios.res" % DE).size() / 1024, " KB")
			continue
		var cab: Array = JSON.parse_string(FileAccess.get_file_as_string("/tmp/%s/%s.json" % [DE, nom]))
		var f := FileAccess.open("/tmp/%s/%s.bin" % [DE, nom], FileAccess.READ)
		var todo := Resource.new()
		var lista: Array = []
		var por := {}
		for s: Dictionary in cab:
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
			var p: PackedStringArray = str(s["mat"]).split("|")
			var cl := "%s_%d" % [s["grupo"], int(s["k"])]
			var m: ArrayMesh = por.get(cl)
			if m == null:
				m = ArrayMesh.new()
				por[cl] = m
				lista.append([str(s["grupo"]), int(s["k"]), m, Vector3(float(p[1]), 0, float(p[2])) if p.size() > 2 else Vector3.ZERO, float(p[3]) if p.size() > 3 else 0.0])
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
			m.surface_set_name(m.get_surface_count() - 1, p[0])
		todo.set_meta("mallas", lista)
		var sal := "res://modelos/%s_%s.res" % [DE, nom]
		ResourceSaver.save(todo, sal, ResourceSaver.FLAG_COMPRESS)
		print(sal, " ", lista.size(), " mallas ", FileAccess.get_file_as_bytes(sal).size() / 1024, " KB")
	quit()


func _datos() -> void:
	var cab: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("/tmp/%s/" % DE + "datos.json"))
	var f := FileAccess.open("/tmp/%s/" % DE + "datos.bin", FileAccess.READ)
	var todo := Resource.new()
	for k: String in cab["arr"]:
		var q: Array = cab["arr"][k]          # [pos, bytes, tipo]
		f.seek(int(q[0]))
		var b := f.get_buffer(int(q[1]))
		match str(q[2]):
			"f": todo.set_meta(k, b.to_float32_array())
			"i": todo.set_meta(k, b.to_int32_array())
			"v2": todo.set_meta(k, b.to_vector2_array())
			"b": todo.set_meta(k, b)
	for k: String in cab["num"]:
		todo.set_meta(k, cab["num"][k])
	ResourceSaver.save(todo, "res://modelos/%s_datos.res" % DE, ResourceSaver.FLAG_COMPRESS)
	print("costa_datos.res ", FileAccess.get_file_as_bytes("res://modelos/%s_datos.res" % DE).size() / 1024, " KB")
