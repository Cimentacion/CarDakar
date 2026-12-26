extends SceneTree
## /tmp/valle/plano.json+.bin → modelos/recta.res
func _init() -> void:
	var cab: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("/tmp/valle/plano.json"))
	var b := FileAccess.get_file_as_bytes("/tmp/valle/plano.bin")
	var r := Resource.new()
	var d := {}
	for k: String in cab["mallas"]:
		var q: Dictionary = cab["mallas"][k]
		var nv := int(q["nv"])
		var p := int(q["pos"])
		var f := b.slice(p, p + nv * 48).to_float32_array()
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var u := PackedVector2Array()
		var c := PackedColorArray()
		var c0 := PackedFloat32Array()
		var lam := k.get_slice("@", 0) in ["arboles", "copas", "matas"]
		for i in nv:
			v.push_back(Vector3(f[i * 3], f[i * 3 + 1], f[i * 3 + 2]))
			var j := nv * 3 + i * 3
			n.push_back(Vector3(f[j], f[j + 1], f[j + 2]) if not lam else Vector3.UP)
			c0.append_array([f[j], f[j + 1]])
			j = nv * 6 + i * 2
			u.push_back(Vector2(f[j], f[j + 1]))
			j = nv * 8 + i * 4
			c.push_back(Color(f[j] * 0.5, f[j + 1] * 0.5, f[j + 2] * 0.5, f[j + 3]))          # a la mitad: así caben las luces de más de 1
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_TEX_UV] = u
		if lam:          # láminas: lo que se aparta cada esquina de su pie
			var u2 := PackedVector2Array()
			for i in nv:
				u2.push_back(Vector2(c0[i * 2], c0[i * 2 + 1]))
			a[Mesh.ARRAY_TEX_UV2] = u2
		a[Mesh.ARRAY_INDEX] = b.slice(p + nv * 48, p + nv * 48 + int(q["ni"]) * 4).to_int32_array()
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		if lam:
			var ca := m.get_aabb()
			m.custom_aabb = AABB(ca.position - Vector3(8, 1, 8), ca.size + Vector3(16, 26, 16))
		d[k] = m
	r.set_meta("mallas", d)
	r.set_meta("perfil", PackedFloat32Array(cab["perfil"]))
	var l := PackedFloat32Array()
	for q: Array in cab["lados"]:
		l.append_array(PackedFloat32Array(q))
	r.set_meta("lados", l)
	r.set_meta("xh", PackedFloat32Array(cab["xh"]))
	r.set_meta("s", cab["s"])
	print("importado recta ", ResourceSaver.save(r, "res://modelos/recta.res", ResourceSaver.FLAG_COMPRESS), " ", d.size())
	quit()
