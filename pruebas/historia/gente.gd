extends SceneTree
## /tmp/gente/* → modelos/hi_gente.res (cuerpos con esqueleto, su textura y las armas)
func _init() -> void:
	var r := Resource.new()
	for n in ["viajero", "veterano", "mecanico", "bandido", "tirador", "zombi", "zombi_m", "zombi_p"]:
		var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("/tmp/gente/%s.json" % n))
		var b := FileAccess.get_file_as_bytes("/tmp/gente/%s.bin" % n)
		var nv := int(j["nv"])
		var o := 0
		var f := b.slice(0, nv * 4 * 10).to_float32_array()
		var v := PackedVector3Array()
		var no := PackedVector3Array()
		var u := PackedVector2Array()
		var c := PackedColorArray()
		var m := PackedByteArray()
		for i in nv:
			v.append(Vector3(f[i * 3], f[i * 3 + 1], f[i * 3 + 2]))
			no.append(Vector3(f[(nv + i) * 3], f[(nv + i) * 3 + 1], f[(nv + i) * 3 + 2]))
			u.append(Vector2(f[nv * 6 + i * 2], f[nv * 6 + i * 2 + 1]))
			c.append(Color(1, 1, 1, f[nv * 8 + i]))
			m.append_array([0, int(f[nv * 9 + i] * 255.0), 0, 0])
		o = nv * 40
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = no
		a[Mesh.ARRAY_TEX_UV] = u
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_BONES] = b.slice(o, o + nv * 16).to_int32_array()
		a[Mesh.ARRAY_WEIGHTS] = b.slice(o + nv * 16, o + nv * 32).to_float32_array()
		a[Mesh.ARRAY_INDEX] = b.slice(o + nv * 32).to_int32_array()
		var im := ImporterMesh.new()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
		im.generate_lods(25.0, 60.0, [])
		var lo := {}
		for i in im.get_surface_lod_count(0):
			lo[im.get_surface_lod_size(0, i)] = im.get_surface_lod_indices(0, i)
		print(n, " vértices ", nv, " triángulos ", int(j["nt"]), " niveles ", lo.keys().map(func(k): return [snappedf(k, 0.0001), lo[k].size() / 3]))
		a[Mesh.ARRAY_CUSTOM0] = m
		var foto := Image.load_from_file("/tmp/gente/%s.png" % n)
		r.set_meta(n, {"a": a, "lod": lo, "piel": foto.save_webp_to_buffer(true, 0.86)})
		print("   textura ", r.get_meta(n)["piel"].size() / 1000, " KB")
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("/tmp/gente/armas.json"))
	var b := FileAccess.get_file_as_bytes("/tmp/gente/armas.bin")
	for n: String in j:
		var nv := int(j[n]["nv"])
		var o := int(j[n]["o"])
		var f := b.slice(o, o + nv * 32).to_float32_array()
		var v := PackedVector3Array()
		var no := PackedVector3Array()
		var u := PackedVector2Array()
		var c := PackedColorArray()
		for i in nv:
			v.append(Vector3(f[i * 3], f[i * 3 + 1], f[i * 3 + 2]))
			no.append(Vector3(f[(nv + i) * 3], f[(nv + i) * 3 + 1], f[(nv + i) * 3 + 2]))
			u.append(Vector2(f[nv * 6 + i * 2], f[nv * 6 + i * 2 + 1]))
			var k := o + nv * 32 + i * 4
			c.append(Color8(b[k], b[k + 1], b[k + 2], b[k + 3]))
		r.set_meta("arma_" + n, {"v": v, "n": no, "u": u, "c": c, "m": b.slice(o + nv * 36, o + nv * 40), "t": b.slice(o + nv * 40, o + nv * 40 + int(j[n]["nt"]) * 12).to_int32_array(), "no": int(j[n]["nt"])})
	print("gente ", ResourceSaver.save(r, "res://modelos/hi_gente.res", ResourceSaver.FLAG_COMPRESS))
	quit()
