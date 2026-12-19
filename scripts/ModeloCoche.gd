class_name ModeloCoche
extends RefCounted
## Coches hechos con cajas. El modelo mira hacia +Z y su origen está en el suelo.

static var _mat_vc: StandardMaterial3D
static var _mat_rueda: StandardMaterial3D
static var _malla_rueda: CylinderMesh


static func mat_vc() -> StandardMaterial3D:
	if _mat_vc == null:
		_mat_vc = StandardMaterial3D.new()
		_mat_vc.vertex_color_use_as_albedo = true
		_mat_vc.roughness = 0.75
	return _mat_vc


static func mat_rueda() -> StandardMaterial3D:
	if _mat_rueda == null:
		_mat_rueda = StandardMaterial3D.new()
		_mat_rueda.albedo_color = Color(0.09, 0.08, 0.08)
		_mat_rueda.roughness = 1.0
	return _mat_rueda


static func malla_rueda() -> CylinderMesh:
	if _malla_rueda == null:
		_malla_rueda = CylinderMesh.new()
		_malla_rueda.top_radius = 1.0
		_malla_rueda.bottom_radius = 1.0
		_malla_rueda.height = 1.0
		_malla_rueda.radial_segments = 10
		_malla_rueda.rings = 1
		_malla_rueda.material = mat_rueda()
	return _malla_rueda


static func caja(s: SurfaceTool, c: Vector3, t: Vector3, col: Color) -> void:
	var h := t * 0.5
	var caras := [
		[Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)],
		[Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)],
		[Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)],
		[Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)],
		[Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)],
		[Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0)],
	]
	var luz := [1.0, 0.9, 1.08, 0.6, 0.95, 0.88]
	for i in 6:
		var n: Vector3 = caras[i][0]
		var u: Vector3 = caras[i][1]
		var v: Vector3 = caras[i][2]
		var cc: Vector3 = c + n * h
		var uu: Vector3 = u * h
		var vv: Vector3 = v * h
		var p := [cc - uu - vv, cc + uu - vv, cc + uu + vv, cc - uu + vv]
		var colf: Color = col * luz[i]
		colf.a = 1.0
		for k in [0, 2, 1, 0, 3, 2]:
			s.set_normal(n)
			s.set_color(colf)
			s.add_vertex(p[k])


static func _cuerpo(s: SurfaceTool, mej: Dictionary, col: Color, oxido: bool, n_garrafas := 0) -> Dictionary:
	var ru := float(mej.get("ruedas", 0))
	var su := float(mej.get("suspension", 0))
	var tu := int(mej.get("turbo", 0))
	var av := int(mej.get("antivuelco", 0))
	var la := int(mej.get("lastre", 0))
	var es := int(mej.get("escape", 0))
	var r := 0.42 + 0.06 * ru
	var bajo := r + 0.12 + 0.07 * su
	var oscuro := Color(0.10, 0.11, 0.13)
	var gris := Color(0.35, 0.35, 0.36)
	var marron := Color(0.45, 0.25, 0.12)
	# chasis y capó
	caja(s, Vector3(0, bajo + 0.28, 0), Vector3(1.8, 0.56, 3.8), col)
	caja(s, Vector3(0, bajo + 0.02, 0), Vector3(1.6, 0.12, 3.5), oscuro)
	# cabina
	var techo := bajo + 0.56
	caja(s, Vector3(0, techo + 0.33, -0.35), Vector3(1.62, 0.66, 1.9), col * 0.92)
	caja(s, Vector3(0, techo + 0.38, -0.35), Vector3(1.66, 0.34, 1.6), oscuro)
	caja(s, Vector3(0, techo + 0.38, 0.55), Vector3(1.5, 0.34, 0.06), oscuro)
	# defensa delantera y faros
	caja(s, Vector3(0, bajo + 0.25, 1.98), Vector3(1.9, 0.12, 0.12), gris)
	caja(s, Vector3(0.6, bajo + 0.45, 2.0), Vector3(0.1, 0.5, 0.1), gris)
	caja(s, Vector3(-0.6, bajo + 0.45, 2.0), Vector3(0.1, 0.5, 0.1), gris)
	caja(s, Vector3(0.55, bajo + 0.42, 1.91), Vector3(0.28, 0.18, 0.04), Color(1, 0.95, 0.7))
	caja(s, Vector3(-0.55, bajo + 0.42, 1.91), Vector3(0.28, 0.18, 0.04), Color(1, 0.95, 0.7))
	# baca con rueda de repuesto y bidones
	caja(s, Vector3(0, techo + 0.7, -0.4), Vector3(1.5, 0.06, 1.7), gris)
	caja(s, Vector3(0, techo + 0.85, -0.7), Vector3(0.9, 0.25, 0.9), oscuro)
	caja(s, Vector3(0.5, bajo + 0.75, -1.6), Vector3(0.3, 0.45, 0.3), Color(0.7, 0.15, 0.1))
	# dorsal
	caja(s, Vector3(0.91, bajo + 0.32, 0.3), Vector3(0.02, 0.36, 0.6), Color(0.95, 0.95, 0.9))
	caja(s, Vector3(-0.91, bajo + 0.32, 0.3), Vector3(0.02, 0.36, 0.6), Color(0.95, 0.95, 0.9))
	if oxido:
		caja(s, Vector3(0.6, bajo + 0.57, 1.2), Vector3(0.5, 0.02, 0.4), marron)
		caja(s, Vector3(-0.91, bajo + 0.15, -1.1), Vector3(0.02, 0.25, 0.7), marron)
		caja(s, Vector3(-0.3, bajo + 0.57, 1.5), Vector3(0.3, 0.02, 0.3), marron * 0.9)
	# turbo: toma de aire en el capó
	if tu > 0:
		var tam := 0.25 + 0.1 * tu
		caja(s, Vector3(0, bajo + 0.62 + tam * 0.25, 1.05), Vector3(0.5 + 0.08 * tu, tam * 0.5, 0.7), oscuro)
	# antivuelco: jaula exterior
	if av > 0:
		for x in [-0.86, 0.86]:
			caja(s, Vector3(x, techo + 0.4, 0.55), Vector3(0.08, 0.85, 0.08), gris)
			caja(s, Vector3(x, techo + 0.4, -1.25), Vector3(0.08, 0.85, 0.08), gris)
			caja(s, Vector3(x, techo + 0.82, -0.35), Vector3(0.08, 0.08, 1.9), gris)
		if av > 1:
			caja(s, Vector3(0, techo + 0.82, 0.55), Vector3(1.8, 0.08, 0.08), gris)
			caja(s, Vector3(0, techo + 0.82, -1.25), Vector3(1.8, 0.08, 0.08), gris)
		if av > 2:
			for x in [-1.0, 1.0]:
				caja(s, Vector3(x, bajo + 0.3, 0), Vector3(0.08, 0.08, 3.6), gris)
	# lastre: sacos atrás
	for i in la:
		caja(s, Vector3(-0.45 + i * 0.45, bajo + 0.7, -1.6), Vector3(0.4, 0.3, 0.45), Color(0.6, 0.5, 0.33))
	# piezas que se ven: alerón, protección de bajos y algunos motores
	var al := int(mej.get("aleron", 0))
	if al > 0:
		caja(s, Vector3(0, techo + 0.55 + 0.1 * al, -1.75), Vector3(1.7, 0.06, 0.45 + 0.1 * al), oscuro)
		caja(s, Vector3(0.7, techo + 0.3, -1.75), Vector3(0.06, 0.5 + 0.2 * al, 0.2), gris)
		caja(s, Vector3(-0.7, techo + 0.3, -1.75), Vector3(0.06, 0.5 + 0.2 * al, 0.2), gris)
	if int(mej.get("bajos", 0)) > 0:
		caja(s, Vector3(0, bajo - 0.04, 0.9), Vector3(1.5, 0.06, 1.8), Color(0.55, 0.56, 0.58))
	match str(mej.get("motor_tipo", "bici")):
		"v8":
			caja(s, Vector3(0, bajo + 0.75, 1.1), Vector3(0.6, 0.3, 0.6), Color(0.75, 0.75, 0.78))
			caja(s, Vector3(0, bajo + 0.95, 1.1), Vector3(0.45, 0.12, 0.4), oscuro)
		"dakar":
			caja(s, Vector3(0, techo + 0.75, 0.3), Vector3(1.4, 0.12, 0.2), Color(0.95, 0.95, 0.85))
		"rotativo":
			caja(s, Vector3(0, bajo + 0.58, 1.3), Vector3(1.0, 0.04, 0.9), Color(0.9, 0.9, 0.9))
		"tractor":
			caja(s, Vector3(0.6, bajo + 0.9, 1.4), Vector3(0.14, 0.7, 0.14), oscuro)
	# garrafas atadas en la baca y en los laterales
	var huecos_g := [Vector3(-0.45, techo + 0.92, 0.2), Vector3(0.45, techo + 0.92, 0.2),
		Vector3(-0.98, bajo + 0.75, -1.0), Vector3(0.98, bajo + 0.75, -1.0)]
	for i in mini(n_garrafas, huecos_g.size()):
		caja(s, huecos_g[i], Vector3(0.36, 0.42, 0.18) if i < 2 else Vector3(0.18, 0.42, 0.36), Color(0.75, 0.12, 0.08))
	# escape tipo snorkel (más grande y doble con el "escape rabioso")
	var grosor := 0.12 + 0.03 * es
	var alto := 1.25 + 0.15 * es
	var puntas := [Vector3(-0.9, techo + alto - 0.5, 0.45)]
	caja(s, Vector3(-0.9, bajo + alto * 0.5 + 0.1, 0.45), Vector3(grosor, alto + 0.2, grosor), gris)
	if es >= 2:
		caja(s, Vector3(0.9, bajo + alto * 0.5 + 0.1, 0.45), Vector3(grosor, alto + 0.2, grosor), gris)
		puntas.append(Vector3(0.9, techo + alto - 0.5, 0.45))
	var ruedas := [Vector3(0.98, r, 1.25), Vector3(-0.98, r, 1.25), Vector3(0.98, r, -1.25), Vector3(-0.98, r, -1.25)]
	return {"radio": r, "puntas": puntas, "ruedas": ruedas}


## Coche de jugador: nodo con malla, ruedas y marcadores de escape
static func construir(mej: Dictionary, col: Color, n_garrafas := 0) -> Node3D:
	var raiz := Node3D.new()
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var info := _cuerpo(s, mej, col, int(mej.get("motor", 0)) < 2, n_garrafas)
	var mi := MeshInstance3D.new()
	mi.mesh = s.commit()
	mi.material_override = mat_vc()
	mi.name = "Cuerpo"
	raiz.add_child(mi)
	var r: float = info["radio"]
	var ruedas: Array = []
	for p in info["ruedas"]:
		var pivote := Node3D.new()
		pivote.position = p
		raiz.add_child(pivote)
		var rueda := MeshInstance3D.new()
		rueda.mesh = malla_rueda()
		rueda.scale = Vector3(r, 0.34, r)
		rueda.rotation = Vector3(0, 0, PI * 0.5)
		pivote.add_child(rueda)
		ruedas.append(pivote)
	raiz.set_meta("ruedas", ruedas)
	raiz.set_meta("radio", r)
	var puntas: Array = []
	for p in info["puntas"]:
		var m := Marker3D.new()
		m.position = p
		raiz.add_child(m)
		puntas.append(m)
	raiz.set_meta("puntas", puntas)
	return raiz


## Malla única de carrocería para los coches de la IA (MultiMesh, color por instancia)
static func malla_ia() -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	_cuerpo(s, Datos.mejoras_vacias(), Color(1, 1, 1), false)
	var m := s.commit()
	m.surface_set_material(0, mat_vc())
	return m
