extends RefCounted
## MODO HISTORIA: las piezas de verdad, en 3D, para dejarlas en las estanterías y llevarlas en la mano

const M := preload("res://scripts/Malla.gd")
const E3 := preload("res://scripts/Motor3D.gd")
const P := preload("res://scripts/Piezas.gd")
const MP := preload("res://scripts/ModelosPiezas.gd")
const Hd := preload("res://scripts/HiDatos.gd")
const Armas := preload("res://scripts/HiArmas.gd")
static var _hechos := {}          # cosa → [Mesh, Material, escala, centro]
static var _mat: ShaderMaterial


static func suelta() -> void:
	_hechos.clear()
	_mat = null


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ModeloCoche._material(0.0)
	return _mat


static func _malla_de(c: String) -> Array:
	var q := Hd.parte(c)
	var s: RefCounted = M.new()
	match q[0]:
		"m":
			var R = ModeloCoche.Bichos.Dos.Real
			if R.PIEZAS.has("m:" + q[1]):
				return [R.malla(R.PIEZAS["m:" + q[1]][0], R.PIEZAS["m:" + q[1]][1]), R.material(R.PIEZAS["m:" + q[1]][0])]
			E3.dibuja(s, q[1])
			return [s.malla(), material()]
		"c":
			var ic := str(Hd.CONSUMO[q[1]][3])
			if ic.begins_with("s:"):
				MP.simbolo(s, ic.substr(2))
			else:
				MP.pieza(s, ic)
			return [s.malla(), material()]
		_:
			var R = ModeloCoche.Bichos.Dos.Real
			if R.PIEZAS.has(q[1]):
				return [R.malla(R.PIEZAS[q[1]][0], R.PIEZAS[q[1]][1]), R.material(R.PIEZAS[q[1]][0])]
			if not MP.pieza(s, q[1]):
				var cfg := Datos.coche_nuevo("utilitario")
				cfg["garrafas"] = []
				var info := ModeloCoche._cuerpo(M.new(), cfg, true)
				s = M.new()
				if P.VISIBLES.has(q[1]):
					P._pieza(s, q[1], cfg, info)
				else:
					cfg["niv"][q[1]] = 4
					ModeloCoche._extras(s, cfg, info)
				if s.vacia():
					MP.simbolo(s, "chatarra")
			return [s.malla(), material()]
	return []


static func tam(c: String) -> float:
	var q := Hd.parte(c)
	match q[0]:
		"m":
			return 0.85
		"a":
			return 0.32
		"p":
			return 0.34
		"c":
			return {"garrafa": 0.46, "rueda": 0.62, "aceite": 0.28, "agua": 0.36, "kit": 0.42, "chatarra": 0.40, "dinero": 0.20}.get(q[1], 0.3)
	return 0.72 if Hd.grande(c) else 0.36


## La cosa apoyada en el suelo: cero abajo y en el centro
static func nodo(c: String) -> Node3D:
	var n := Node3D.new()
	var q := Hd.parte(c)
	if q[0] == "a" or q[0] == "c" and q[1] in ["balas", "cartuchos"]:
		return Armas.suelta_en_el_suelo(q[1], int(Hd.valor(c)))
	if q[0] == "r":
		var vis := str(Datos.ruedas(q[1]).get("visual", ""))
		var m: Mesh = ModeloCoche.malla_rueda_tipo(q[1] if ModeloCoche.NEUMATICOS.has(q[1]) else (vis if vis != "" else "normal"))
		for k in 4:
			var mi := MeshInstance3D.new()
			mi.mesh = m
			if not vis.begins_with("r_"):
				mi.material_override = material()
			mi.transform = Transform3D(Basis(Vector3.UP, k * 0.7) * Basis(Vector3(0, 0, 1), PI * 0.5) * Basis.from_scale(Vector3(0.22, 0.33, 0.33)), Vector3(0.012 * (k % 2), 0.11 + k * 0.215, 0.01 * (k % 3)))
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.add_child(mi)
		return n
	var k := q[0] + ":" + q[1]
	if not _hechos.has(k):
		var d := _malla_de(c)
		var a: AABB = (d[0] as Mesh).get_aabb()
		var e := tam(c) / maxf(0.01, maxf(a.size.x, maxf(a.size.y, a.size.z)))
		_hechos[k] = [d[0], d[1], e, Vector3(a.get_center().x, a.position.y, a.get_center().z)]
	var h: Array = _hechos[k]
	var mi := MeshInstance3D.new()
	mi.mesh = h[0]
	mi.material_override = h[1]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.scale = Vector3.ONE * float(h[2])
	mi.position = -(h[3] as Vector3) * float(h[2])
	n.add_child(mi)
	return n
