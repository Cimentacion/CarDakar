extends SceneTree
## /tmp/momia/plano.json+.bin → modelos/momia.res
func _init() -> void:
	var cab: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("/tmp/momia/plano.json"))
	var b := FileAccess.get_file_as_bytes("/tmp/momia/plano.bin")
	var r := Resource.new()
	var d := {}
	for k: String in cab["mallas"]:
		var q: Dictionary = cab["mallas"][k]
		var nv := int(q["nv"])
		var p := int(q["pos"])
		var f := b.slice(p, p + nv * 56).to_float32_array()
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
			j = nv * 12 + i * 2
			u2.push_back(Vector2(f[j], f[j + 1]))
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_TEX_UV] = u
		if bool(q["uv2"]):
			a[Mesh.ARRAY_TEX_UV2] = u2
		a[Mesh.ARRAY_INDEX] = b.slice(p + nv * 56, p + nv * 56 + int(q["ni"]) * 4).to_int32_array()
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		d[k] = m
	r.set_meta("mallas", d)
	for k: String in ["H", "S"]:
		r.set_meta(k, b.slice(int(cab[k][0]), int(cab[k][0]) + int(cab[k][1])).to_float32_array())
	for k: String in ["D", "R", "V"]:
		r.set_meta(k, b.slice(int(cab[k][0]), int(cab[k][0]) + int(cab[k][1])))
	for k: String in ["grid", "sitios", "s"]:
		r.set_meta(k, cab[k])
	for k: String in ["curva", "curva_a", "ancho"]:
		r.set_meta(k, PackedFloat32Array(cab[k]))
	for k: String in ["ruta", "atajo", "ballestas", "antorchas"]:
		var l := PackedVector3Array()
		for q: Array in cab[k]:
			l.push_back(Vector3(q[0], q[1], q[2]))
		r.set_meta(k, l)
	print("importado momia ", ResourceSaver.save(r, "res://modelos/momia.res", ResourceSaver.FLAG_COMPRESS), " ", d.size())
	quit()
