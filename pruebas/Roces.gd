extends Node
## Cuenta los triángulos de la carrocería que se meten dentro de cada rueda (recta, girada y con la suspensión hundida)
const M := preload("res://scripts/Malla.gd")

func _ready() -> void:
	var res: Array = []
	for c in Datos.CARROCERIAS:
		if c["id"] in ["transformer", "tanque_ligero", "tanque_medio", "tanque_pesado"]:
			continue
		for r in Datos.RUEDAS:
			var g := Datos.coche_nuevo(c["id"])
			g["garrafas"] = []
			g["ruedas"] = r["id"]
			var s := M.new()
			var info := ModeloCoche._cuerpo(s, g, true)
			if not info.get("ruedas_visibles", true):
				continue
			var rr: float = float(info["radio"]) * 0.93
			var w: float = float(info["ancho_rueda"]) * 0.5 * (0.68 if str(r.get("visual", "")) == "radios" else 0.92)
			var v: PackedVector3Array = s.v
			var ix: PackedInt32Array = s.ix
			var tot := {}
			for caso in [["recta", 0.0, 0.0], ["girada", 0.45, 0.0], ["hundida", 0.0, 0.09]]:
				var n := 0
				for k in (info["ruedas"] as Array).size():
					var p: Vector3 = info["ruedas"][k]
					if caso[0] == "girada" and k > 1:
						continue
					var giro := Basis(Vector3.UP, float(caso[1]))
					var inv := giro.inverse()
					for t in range(0, ix.size(), 3):
						var q := (v[ix[t]] + v[ix[t + 1]] + v[ix[t + 2]]) / 3.0
						q.y -= float(caso[2])
						if absf(q.z - p.z) > 1.2 or absf(q.x - p.x) > 0.9:
							continue
						var l := inv * (q - p)
						if absf(l.x) < w and Vector2(l.y, l.z).length() < rr and Vector2(l.y, l.z).length() > rr * 0.4:
							n += 1
				tot[caso[0]] = n
			res.append([int(tot["recta"]) * 3 + int(tot["girada"]) + int(tot["hundida"]), c["id"], r["id"], tot])
	res.sort_custom(func(a, b): return a[0] > b[0])
	var por := {}
	for q in res:
		por[q[1]] = por.get(q[1], []) + ["%s:%d/%d/%d" % [q[2], q[3]["recta"], q[3]["girada"], q[3]["hundida"]]]
	for k in por.keys():
		print("ROCE ", k, " ", " ".join((por[k] as Array).slice(0, 9)))
	get_tree().quit()
