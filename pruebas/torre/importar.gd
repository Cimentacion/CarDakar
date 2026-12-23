extends SceneTree
## Pasa /tmp/tr/*.json + .bin (pruebas/torre/hacer.py) a modelos/torre_*.res y el plano a modelos/torre_plano.res
func _init() -> void:
	for nom in ["ext", "in"]:
		if not FileAccess.file_exists("/tmp/tr/%s.json" % nom):
			continue
		var cab: Array = JSON.parse_string(FileAccess.get_file_as_string("/tmp/tr/%s.json" % nom))
		var f := FileAccess.open("/tmp/tr/%s.bin" % nom, FileAccess.READ)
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
		ResourceSaver.save(todo, "res://modelos/torre_%s.res" % nom, ResourceSaver.FLAG_COMPRESS)
		print(nom, " ", lista.size(), " mallas ", FileAccess.get_file_as_bytes("res://modelos/torre_%s.res" % nom).size() / 1024, " KB")
	if FileAccess.file_exists("/tmp/tr/plano.json"):
		var q: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("/tmp/tr/plano.json"))
		var r := Resource.new()
		r.set_meta("suelo", PackedFloat32Array(q["suelo"]))
		r.set_meta("ancho", PackedFloat32Array(q["ancho"]))
		var pr := PackedVector2Array()
		for v: Array in q["planta"]:
			pr.append(Vector2(v[0], v[1]))
			pr.append(Vector2(v[2], v[3]))
		r.set_meta("planta", pr)
		var pz: Array = []
		for p: Dictionary in q["piezas"]:
			var d := {"t": int(p["t"]), "z0": float(p["z0"]), "L": float(p["L"]), "p": Vector2(p["p"][0], p["p"][1]), "h": float(p["h"]), "d": Vector2(sin(p["h"]), cos(p["h"])), "nom": str(p["nom"]), "y0": float(p["y0"]), "y1": float(p["y1"])}
			if d["t"] == 1:
				d["c"] = Vector2(p["c"][0], p["c"][1])
				d["R"] = float(p["R"])
				d["a0"] = float(p["h"]) + PI * 0.5
			pz.append(d)
		r.set_meta("piezas", pz)
		var vs: Array = []
		for v: Dictionary in q["vias"]:
			var d := {"nom": str(v["nom"]), "z0": float(v["z0"]), "L": float(v["L"])}
			for k in ["P", "T", "N"]:
				var a := PackedVector3Array()
				for u: Array in v[k]:
					a.append(Vector3(u[0], u[1], u[2]))
				d[k] = a
			vs.append(d)
		r.set_meta("vias", vs)
		var cl := PackedColorArray([Color(1, 1, 1), Color(1, 1, 1)])
		if FileAccess.file_exists("/tmp/tr/luz.bin"):          # luz horneada en el suelo cada 10 m
			cl = FileAccess.get_file_as_bytes("/tmp/tr/luz.bin").to_color_array()
		r.set_meta("luz", cl)
		ResourceSaver.save(r, "res://modelos/torre_plano.res", ResourceSaver.FLAG_COMPRESS)
		print("plano ok")
	quit()
