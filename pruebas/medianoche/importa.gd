extends SceneTree
## /tmp/med/plano.json+.bin → modelos/medianoche.res
func _init() -> void:
	var cab: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("/tmp/med/plano.json"))
	var b := FileAccess.get_file_as_bytes("/tmp/med/plano.bin")
	var r := Resource.new()
	var d := {}
	for k: String in cab["mallas"]:
		var q: Dictionary = cab["mallas"][k]
		var nv := int(q["nv"])
		var p := int(q["pos"])
		var f := b.slice(p, p + nv * 52).to_float32_array()
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var u := PackedVector2Array()
		var u2 := PackedVector2Array()
		var c := PackedColorArray()
		for i in nv:
			v.push_back(Vector3(f[i * 3], f[i * 3 + 1], f[i * 3 + 2]))
			var j := nv * 3 + i * 3
			n.push_back(Vector3(f[j], f[j + 1], f[j + 2]))
			j = nv * 6 + i * 2
			u.push_back(Vector2(f[j], f[j + 1]))
			j = nv * 8 + i * 4
			c.push_back(Color(f[j], f[j + 1], f[j + 2], f[j + 3]))
			u2.push_back(Vector2(f[nv * 12 + i], 0))
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_TEX_UV] = u
		if k.begins_with("carpinteria"):
			a[Mesh.ARRAY_TEX_UV2] = u2
		a[Mesh.ARRAY_INDEX] = b.slice(p + nv * 52, p + nv * 52 + int(q["ni"]) * 4).to_int32_array()
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		d[k] = m
	r.set_meta("mallas", d)
	r.set_meta("ini", b.slice(int(cab["ini"]), int(cab["ini"]) + int(cab["nini"]) * 4).to_int32_array())
	r.set_meta("sue", b.slice(int(cab["sue"]), int(cab["sue"]) + int(cab["nsue"]) * 4).to_float32_array())
	r.set_meta("grid", cab["grid"])
	var ru: Array = []
	for q: Dictionary in cab["rutas"]:
		var pts := PackedVector3Array()
		var l: Array = q["pts"]
		for i in l.size() / 3:
			pts.append(Vector3(l[i * 3], l[i * 3 + 1], l[i * 3 + 2]))
		q["pts"] = pts
		q["curva"] = PackedFloat32Array(q["curva"])
		ru.append(q)
	r.set_meta("rutas", ru)
	r.set_meta("s", cab["s"])
	print("importado medianoche ", ResourceSaver.save(r, "res://modelos/medianoche.res", ResourceSaver.FLAG_COMPRESS), " ", d.size())
	quit()
