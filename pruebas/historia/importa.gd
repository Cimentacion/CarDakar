extends SceneTree
## /tmp/hi/*.json+.bin → modelos/hi_*.res
func _init() -> void:
	var solo := OS.get_environment("HI")
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("/tmp/hi/obra.json"))
	var b := FileAccess.get_file_as_bytes("/tmp/hi/obra.bin")
	var r := Resource.new()
	var ca: Array = []
	for q: Array in d["_capas"]:
		ca.append(b.slice(int(q[0]), int(q[0]) + int(q[1])))
	r.set_meta("capas", ca)
	d.erase("_capas")
	for n: String in d:
		var e: Dictionary = d[n]
		var nv := int(e["nv"])
		var o := int(e["o"])
		var f := b.slice(o, o + nv * 24).to_float32_array()
		var v := PackedVector3Array()
		var no := PackedVector3Array()
		var u := PackedVector2Array()
		var fu := b.slice(o + nv * 28, o + nv * 36).to_float32_array()
		for i in nv:
			v.append(Vector3(f[i * 3], f[i * 3 + 1], f[i * 3 + 2]))
			no.append(Vector3(f[(nv + i) * 3], f[(nv + i) * 3 + 1], f[(nv + i) * 3 + 2]))
			u.append(Vector2(fu[i * 2], fu[i * 2 + 1]))
		var c := PackedColorArray()
		for i in nv:
			var k := o + nv * 24 + i * 4
			c.append(Color8(b[k], b[k + 1], b[k + 2], b[k + 3]))
		r.set_meta("c_" + n, {"v": v, "n": no, "u": u, "c": c, "m": b.slice(o + nv * 36, o + nv * 40), "t": b.slice(o + nv * 40, o + nv * 40 + int(e["nt"]) * 12).to_int32_array(), "no": int(e["no"]), "l": e.get("l", []), "tz": e.get("tz", []),
			"cajas": PackedFloat32Array(e["cajas"]), "botin": PackedFloat32Array(e["botin"]), "serv": e["serv"], "notas": e["notas"], "R": float(e["R"])})
	print("obra ", ResourceSaver.save(r, "res://modelos/hi_obra.res", ResourceSaver.FLAG_COMPRESS))
	if solo == "obra":
		quit()
		return
	for k in 13:
		d = JSON.parse_string(FileAccess.get_file_as_string("/tmp/hi/%02d.json" % k))
		b = FileAccess.get_file_as_bytes("/tmp/hi/%02d.bin" % k)
		r = Resource.new()
		r.set_meta("dat", b.slice(0, int(d["ndat"])))
		var t := PackedInt32Array()
		for q: Array in d["tejas"]:
			for w in q:
				t.append(int(w))
		r.set_meta("tejas", t)
		var cs: Array = []
		for q: Array in d["cosas"]:
			var n := int(q[1])
			var bu := b.slice(int(q[2]), int(q[2]) + n * 80).to_float32_array()
			for i in range(0, bu.size(), 20):          # respecto al centro de su grupo
				bu[i + 3] -= float(q[3])
				bu[i + 7] -= float(q[4])
				bu[i + 11] -= float(q[5])
			cs.append([str(q[0]), n, bu, Vector3(q[3], q[4], q[5])])
		r.set_meta("cosas", cs)
		r.set_meta("duro", PackedFloat32Array(d["duro"]))
		var si: Array = []
		for q: Array in d["sitios"]:
			si.append({"tipo": str(q[0]), "p": Vector3(q[1], q[2], q[3]), "giro": float(q[4]), "camino": int(q[5]), "av": float(q[6]), "sol": b.slice(int(q[7]), int(q[7]) + int(q[8]) * 4)})
		r.set_meta("sitios", si)
		var cm: Array = []
		for q: Dictionary in d["caminos"]:
			var pu := PackedVector2Array()
			var l: Array = q["p"]
			for i in l.size() / 2:
				pu.append(Vector2(l[i * 2], l[i * 2 + 1]))
			cm.append({"p": pu, "y": PackedFloat32Array(q["y"])})
		r.set_meta("caminos", cm)
		for q in ["tejas", "ndat", "cosas", "duro", "sitios", "caminos"]:
			d.erase(q)
		r.set_meta("s", d)
		print("sector ", k, " ", ResourceSaver.save(r, "res://modelos/hi_%02d.res" % k, ResourceSaver.FLAG_COMPRESS))
	plan()
	quit()


## El plan: luz, nombre, metros y paradas de cada sector, para el mapa y para no abrirlos todos
static func plan() -> void:
	var l: Array = []
	for k in 13:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("/tmp/hi/%02d.json" % k))
		var si: Array = []
		for q: Array in d["sitios"]:
			si.append([str(q[0]), float(q[1]), float(q[3]), int(q[5]), float(q[6])])
		var li: Array = []
		var la: Array = []
		for c: Dictionary in d["caminos"]:
			var p := PackedVector2Array()
			var q: Array = c["p"]
			for i in range(0, q.size() / 2, 12):
				p.append(Vector2(q[i * 2], q[i * 2 + 1]))
			p.append(Vector2(q[-2], q[-1]))
			li.append(p)
			la.append((q.size() / 2 - 1) * 5.0)
		l.append({"clave": d["clave"], "luz": d["luz"], "largo": la[0], "largos": la, "sitios": si, "lineas": li})
	var r := Resource.new()
	r.set_meta("plan", l)
	print("plan ", ResourceSaver.save(r, "res://modelos/hi_plan.res", ResourceSaver.FLAG_COMPRESS))
