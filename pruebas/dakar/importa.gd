extends SceneTree
## /tmp/dk/*.json+.bin → modelos/dk_*.res
func _init() -> void:
	var cuales := OS.get_environment("DK").split(",", false)
	if cuales.is_empty():
		cuales = ["obra", "erg", "laberinto", "salar", "nubes", "camello", "bajada", "rayos", "sierra", "leones", "noche", "blanco", "muralla", "volcan"]
	for k in cuales:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("/tmp/dk/%s.json" % k))
		var b := FileAccess.get_file_as_bytes("/tmp/dk/%s.bin" % k)
		var r := Resource.new()
		if k == "obra":
			var mm := {}
			for n: String in d:
				var nv := int(d[n][0])
				var p := int(d[n][2])
				var f := b.slice(p, p + nv * 48).to_float32_array()
				var v := PackedVector3Array()
				var no := PackedVector3Array()
				var c := PackedColorArray()
				var u := PackedVector2Array()
				for i in nv:
					v.append(Vector3(f[i * 3], f[i * 3 + 1], f[i * 3 + 2]))
					var j := nv * 3 + i * 3
					no.append(Vector3(f[j], f[j + 1], f[j + 2]))
					j = nv * 6 + i * 4
					c.append(Color(f[j], f[j + 1], f[j + 2], f[j + 3]))
					j = nv * 10 + i * 2
					u.append(Vector2(f[j], f[j + 1]))
				var a := []
				a.resize(Mesh.ARRAY_MAX)
				a[Mesh.ARRAY_VERTEX] = v
				a[Mesh.ARRAY_NORMAL] = no
				a[Mesh.ARRAY_COLOR] = c
				a[Mesh.ARRAY_TEX_UV] = u
				a[Mesh.ARRAY_INDEX] = b.slice(p + nv * 48, p + nv * 48 + int(d[n][1]) * 4).to_int32_array()
				var m := ArrayMesh.new()
				m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
				mm[n] = m
			r.set_meta("mallas", mm)
		else:
			r.set_meta("dat", b.slice(0, int(d["ndat"])))
			var t := PackedInt32Array()
			for q: Array in d["tejas"]:
				for w in q:
					t.append(int(w))
			r.set_meta("tejas", t)
			var cs: Array = []
			for q: Array in d["cosas"]:
				var n := int(q[1])
				cs.append([str(q[0]), n, b.slice(int(q[2]), int(q[2]) + n * 80).to_float32_array(), Vector3(q[3], q[4], q[5])])
			r.set_meta("cosas", cs)
			var du := PackedFloat32Array()
			for q: Array in d["duro"]:
				du.append_array(PackedFloat32Array(q))
			r.set_meta("duro", du)
			var ru := PackedVector2Array()
			var l: Array = d["ruta"]
			for i in l.size() / 2:
				ru.append(Vector2(l[i * 2], l[i * 2 + 1]))
			r.set_meta("ruta", ru)
			r.set_meta("yr", PackedFloat32Array(d["yr"]))
			r.set_meta("curva", PackedFloat32Array(d["curva"]))
			for q in ["ndat", "tejas", "cosas", "duro", "ruta", "yr", "curva"]:
				d.erase(q)
			r.set_meta("s", d)
		print("importado ", k, " ", ResourceSaver.save(r, "res://modelos/dk_%s.res" % k, ResourceSaver.FLAG_COMPRESS))
	quit()
