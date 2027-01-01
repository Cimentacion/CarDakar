extends SceneTree
## /tmp/gente/fp_* → modelos/hi_armas.res (armas y manos de primera persona: por partes, con su textura)
func _init() -> void:
	var r := Resource.new()
	for n in ["revolver", "escopeta", "rifle", "llave", "bala", "cartucho", "d_rev", "d_largo", "i_apoyo", "i_pone", "d_puno"]:
		var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("/tmp/gente/fp_%s.json" % n))
		var b := FileAccess.get_file_as_bytes("/tmp/gente/fp_%s.bin" % n)
		var nv := int(j["nv"])
		var f := b.slice(0, nv * 40).to_float32_array()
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
			m.append_array([0, int(f[nv * 9 + i] * 255.0 * (0.42 if not "_" in n else 1.0)), 0, 0])
		var pa := {}
		for q: Array in j["partes"]:
			pa[q[0]] = b.slice(int(q[1]), int(q[1]) + int(q[2]) * 12).to_int32_array()
		var foto := Image.load_from_file("/tmp/gente/fp_%s.png" % n)
		r.set_meta(n, {"v": v, "n": no, "u": u, "c": c, "m": m, "partes": pa, "piel": foto.save_webp_to_buffer(true, 0.88)})
	print("armas ", ResourceSaver.save(r, "res://modelos/hi_armas.res", ResourceSaver.FLAG_COMPRESS))
	quit()
