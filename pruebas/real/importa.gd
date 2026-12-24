extends SceneTree
## /tmp/real/<v>.json+.bin → modelos/r_<v>.res (mallas por partes en "mallas") y modelos/fig_r_<v>.res (la de lejos). Uso: -- v1 v2 …
func _init() -> void:
	for nom: String in OS.get_cmdline_user_args():
		var cab: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("/tmp/real/%s.json" % nom))
		var b := FileAccess.get_file_as_bytes("/tmp/real/%s.bin" % nom)
		var r := Resource.new()
		var d := {}
		for k: String in cab:
			var q: Dictionary = cab[k]
			var nv := int(q["nv"])
			var p := int(q["pos"])
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			var f := b.slice(p, p + nv * 48).to_float32_array()
			var v := PackedVector3Array()
			var n := PackedVector3Array()
			var u := PackedVector2Array()
			var c := PackedColorArray()
			for i in nv:
				v.push_back(Vector3(f[i * 3], f[i * 3 + 1], f[i * 3 + 2]))
				var j := nv * 3 + i * 3
				n.push_back(Vector3(f[j], f[j + 1], f[j + 2]))
				j = nv * 6 + i * 2
				u.push_back(Vector2(f[j], f[j + 1]))
				j = nv * 8 + i * 4
				c.push_back(Color(f[j], f[j + 1], f[j + 2], f[j + 3]))
			a[Mesh.ARRAY_VERTEX] = v
			a[Mesh.ARRAY_NORMAL] = n
			a[Mesh.ARRAY_COLOR] = c
			if k != "_lejos":
				a[Mesh.ARRAY_TEX_UV] = u
			a[Mesh.ARRAY_INDEX] = b.slice(p + nv * 48, p + nv * 48 + int(q["ni"]) * 4).to_int32_array()
			var m := ArrayMesh.new()
			var hue := "/tmp/real/%s_%s.hue" % [nom, k]
			if FileAccess.file_exists(hue):          # mallas que se doblan: 4 huesos y 4 pesos por punto
				var h := FileAccess.get_file_as_bytes(hue)
				a[Mesh.ARRAY_CUSTOM0] = h.slice(0, nv * 4)
				a[Mesh.ARRAY_CUSTOM1] = h.slice(nv * 4, nv * 8)
				m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
			else:
				m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			if k == "_lejos":
				ResourceSaver.save(m, "res://modelos/fig_r_%s.res" % nom, ResourceSaver.FLAG_COMPRESS)
			else:
				d[k] = m
		r.set_meta("mallas", d)
		ResourceSaver.save(r, "res://modelos/r_%s.res" % nom, ResourceSaver.FLAG_COMPRESS)
		print("importado ", nom, " ", d.keys())
	quit()
