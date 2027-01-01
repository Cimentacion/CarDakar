extends SceneTree
## /tmp/hi/*.json+.bin → modelos/hi_*.res
func _init() -> void:
	var solo := OS.get_environment("HI")
	if solo == "ciudad":
		sector(4)
		plan()
		quit()
		return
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
	var ci: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("/tmp/hi/ciudad.json"))          # de la ciudad, aquí solo lo que hace falta sin abrirla
	r.set_meta("c_ciudad", {"v": PackedVector3Array(), "cajas": PackedFloat32Array(), "botin": PackedFloat32Array(), "serv": [], "notas": ci["notas"], "tz": [], "R": float(ci["R"])})
	print("obra ", ResourceSaver.save(r, "res://modelos/hi_obra.res", ResourceSaver.FLAG_COMPRESS))
	if solo == "obra":
		quit()
		return
	for k in 13:
		sector(k)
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


static func sector(k: int) -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("/tmp/hi/%02d.json" % k))
	var b := FileAccess.get_file_as_bytes("/tmp/hi/%02d.bin" % k)
	var r := Resource.new()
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
	if k == 4:
		r.set_meta("ciudad", ciudad())
	print("sector ", k, " ", ResourceSaver.save(r, "res://modelos/hi_%02d.res" % k, ResourceSaver.FLAG_COMPRESS))


## VALDESOL: cada trozo de 64 m, ya hecho malla (comprimida), y sus choques repartidos en casillas
static func ciudad() -> Dictionary:
	var e: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("/tmp/hi/ciudad.json"))
	var b := FileAccess.get_file_as_bytes("/tmp/hi/ciudad.bin")
	var so := FileAccess.get_file_as_bytes("/tmp/hi/ciudad_sol.bin")
	var nv := int(e["nv"])
	var o := int(e["o"])
	var fv := b.slice(o, o + nv * 24).to_float32_array()
	var fu := b.slice(o + nv * 28, o + nv * 36).to_float32_array()
	var ti := b.slice(o + nv * 40, o + nv * 40 + int(e["nt"]) * 12).to_int32_array()
	var ma: Array = []
	var ce: Array = []
	for q: Array in e["tz"]:
		var i0 := int(q[0])
		var n := int(q[1])
		var c := Vector3(roundf(fv[i0 * 3] / 64.0) * 64.0, 0, roundf(fv[i0 * 3 + 2] / 64.0) * 64.0)
		var v := PackedVector3Array()
		var no := PackedVector3Array()
		var u := PackedVector2Array()
		var co := PackedColorArray()
		var s4 := PackedByteArray()
		for i in range(i0, i0 + n):
			v.append(Vector3(fv[i * 3], fv[i * 3 + 1], fv[i * 3 + 2]) - c)
			no.append(Vector3(fv[(nv + i) * 3], fv[(nv + i) * 3 + 1], fv[(nv + i) * 3 + 2]).normalized())
			u.append(Vector2(fu[i * 2], fu[i * 2 + 1]))
			var k := o + nv * 24 + i * 4
			co.append(Color8(b[k], b[k + 1], b[k + 2], b[k + 3]))
			s4.append_array([so[i], so[i], so[i], so[i]])
		var t := ti.slice(int(q[2]) * 3, (int(q[2]) + int(q[3])) * 3)
		for i in t.size():
			t[i] -= i0
		ma.append(malla({"v": v, "n": no, "u": u, "c": co, "m": b.slice(o + nv * 36 + i0 * 4, o + nv * 36 + (i0 + n) * 4), "t": t, "no": int(q[4]), "l": [int(q[5]), int(q[6])]}, s4))
		ce.append(c)
	var d := {"mallas": ma, "centros": ce, "cajas": PackedFloat32Array(e["cajas"]), "botin": PackedFloat32Array(e["botin"]), "serv": e["serv"], "notas": e["notas"], "tz": e["tz"], "R": float(e["R"]), "zonas": e["zonas"], "obst": e["obst"]}
	d["rej"] = rejilla(d["cajas"])
	print("ciudad: %d mallas, %d casillas" % [ma.size(), d["rej"].size()])
	return d


const CANAL := Mesh.ARRAY_CUSTOM_RGBA8_UNORM
const BANDA := (CANAL << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (CANAL << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) | Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES

static func malla(d: Dictionary, sol: PackedByteArray) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = d["v"]
	a[Mesh.ARRAY_NORMAL] = d["n"]
	a[Mesh.ARRAY_TEX_UV] = d["u"]
	a[Mesh.ARRAY_COLOR] = d["c"]
	a[Mesh.ARRAY_CUSTOM0] = d["m"]
	if not sol.is_empty():
		a[Mesh.ARRAY_CUSTOM1] = sol
	var t: PackedInt32Array = d["t"]
	var no := int(d["no"]) * 3
	var m := ArrayMesh.new()
	a[Mesh.ARRAY_INDEX] = t.slice(0, no)
	# de lejos, sin los cacharros: la lista va de los triángulos grandes a los pequeños
	var l: Array = d.get("l", [])
	var lo := {}
	if l.size() == 2 and no > 6000:
		if int(l[1]) > 60 and int(l[1]) * 3 < no * 0.9:
			lo[0.07] = t.slice(0, int(l[1]) * 3)
		if int(l[0]) > 200:
			lo[0.17] = t.slice(0, int(l[0]) * 3)
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lo, BANDA)
	if t.size() > no:
		a[Mesh.ARRAY_INDEX] = t.slice(no)
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, BANDA)
	return m


## Lo mismo que HiMundo._rejilla_cajas, pero ya hecho
static func rejilla(c: PackedFloat32Array) -> Dictionary:
	var o := {}
	for i in range(0, c.size(), 7):
		var r := sqrt(c[i + 3] * c[i + 3] + c[i + 5] * c[i + 5]) + 0.5
		var co := cos(c[i + 6])
		var se := sin(c[i + 6])
		for x in range(floori((c[i] - r) / 3.0), floori((c[i] + r) / 3.0) + 1):
			for z in range(floori((c[i + 2] - r) / 3.0), floori((c[i + 2] + r) / 3.0) + 1):
				var dx := x * 3.0 + 1.5 - c[i]
				var dz := z * 3.0 + 1.5 - c[i + 2]
				if absf(dx * co - dz * se) > c[i + 3] + 3.2 or absf(dx * se + dz * co) > c[i + 5] + 3.2:          # la caja no llega a esta casilla (ni de lejos)
					continue
				var q := Vector2i(x, z)
				var l: PackedInt32Array = o.get(q, PackedInt32Array())
				l.append(i)
				o[q] = l
	return o
