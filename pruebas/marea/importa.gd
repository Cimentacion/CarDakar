extends SceneTree
## /tmp/marea/plano.json+.bin → modelos/marea.res
func _init() -> void:
	var cab: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("/tmp/marea/plano.json"))
	var b := FileAccess.get_file_as_bytes("/tmp/marea/plano.bin")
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
		for i in nv:
			v.push_back(Vector3(f[i * 3], f[i * 3 + 1], f[i * 3 + 2]))
			var j := nv * 3 + i * 3
			n.push_back(Vector3(f[j], f[j + 1], f[j + 2]))
			j = nv * 6 + i * 2
			u.push_back(Vector2(f[j], f[j + 1]))
			j = nv * 8 + i * 4
			c.push_back(Color(f[j], f[j + 1], f[j + 2], f[j + 3]))
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_TEX_UV] = u
		a[Mesh.ARRAY_INDEX] = b.slice(p + nv * 48, p + nv * 48 + int(q["ni"]) * 4).to_int32_array()
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		d[k] = m
	r.set_meta("mallas", d)
	for k: String in ["H", "S"]:
		r.set_meta(k, b.slice(int(cab[k][0]), int(cab[k][0]) + int(cab[k][1])).to_float32_array())
	for k: String in ["D", "R", "G", "V"]:
		r.set_meta(k, b.slice(int(cab[k][0]), int(cab[k][0]) + int(cab[k][1])))
	for k: String in ["grid", "sitios", "s", "cae", "cercas"]:
		r.set_meta(k, cab[k])
	var ru := []
	for q: Dictionary in cab["rutas"]:
		var l := PackedVector3Array()
		for p: Array in q["pts"]:
			l.push_back(Vector3(p[0], p[1], p[2]))
		ru.append({"nom": q["nom"], "pts": l, "curva": PackedFloat32Array(q["curva"]), "av0": float(q["av0"]), "av1": float(q["av1"]), "an": float(q["an"])})
	r.set_meta("rutas", ru)
	var co := PackedVector2Array()
	for p: Array in cab["costa"]:
		co.push_back(Vector2(p[0], p[1]))
	r.set_meta("costa", co)
	print("importado marea ", ResourceSaver.save(r, "res://modelos/marea.res", ResourceSaver.FLAG_COMPRESS), " ", d.size())
	quit()
