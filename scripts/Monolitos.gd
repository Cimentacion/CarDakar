extends RefCounted
## Desierto de los monolitos: mesas, guantes, agujas y un arco de arenisca roja con sus laderas de derrubios.
## Los modelos y su huella van hechos de antemano (pruebas/monolitos/hacer.py → modelos/monolitos.res).
## La ladera y la pared también están en el terreno (altura), así que se puede trepar por los derrubios y chocar con la roca.

const TAL := 1.42               # lo que se extiende la ladera por cada metro de alto
const ARCO := [[29.5, 9.0], [-29.5, 9.0]]      # patas del arco: lateral y radio

static var _res: Resource
static var _mats := {}


static func ficha(k: String) -> Dictionary:
	if _res == null:
		_res = load("res://modelos/monolitos.res")
	return (_res.get_meta("fichas") as Dictionary)[k]


## Hasta dónde llega la roca en la dirección an (radianes, en el modelo)
static func huella(k: String, an: float) -> float:
	var r: PackedFloat32Array = ficha(k)["r"]
	var f := fposmod(an, TAU) / TAU * 64.0
	var i := int(f) % 64
	return lerpf(r[i], r[(i + 1) % 64], f - floorf(f))


## Reparte los monolitos a los dos lados de la ruta. Cada uno: {k, c (centro), gira, e (escala), l, lejos}
static func preparar(tr: Dictionary, ruta: Ruta, rng: RandomNumberGenerator) -> void:
	var a0 := float(tr["a0"])
	var a1 := float(tr["a1"])
	var lista: Array = []
	tr["arco"] = lerpf(a0, a1, rng.randf_range(0.46, 0.6))
	var dp: Vector2 = ruta.punto(tr["arco"], 0.0)
	tr["arco_c"] = dp
	tr["arco_r"] = ruta.rumbo(tr["arco"])
	var cerca := ["totem", "hermanas", "cerro", "guante", "escalon", "castillo", "totem", "escalon"]
	var lado := 1.0 if rng.randf() < 0.5 else -1.0
	# los de al lado de la pista
	var a := a0 + 125.0
	var n := rng.randi() % cerca.size()
	while a < a1 - 120.0:
		lado = -lado
		n += 1
		_pon(lista, ruta, rng, cerca[n % cerca.size()], a, lado, rng.randf_range(0.5, 0.78), rng.randf_range(15.0, 34.0), dp)
		a += rng.randf_range(52.0, 84.0)
	# los medianos
	a = a0 + 60.0
	while a < a1 - 30.0:
		for s: float in [-1.0, 1.0]:
			_pon(lista, ruta, rng, ["guante", "cerro", "castillo", "hermanas", "mesa", "totem"][rng.randi() % 6], a + rng.randf_range(-30.0, 30.0), s, rng.randf_range(0.9, 1.3), rng.randf_range(70.0, 130.0), dp)
		a += rng.randf_range(150.0, 210.0)
	# y los gigantes del horizonte
	a = a0 - 120.0
	while a < a1 + 260.0:
		for s: float in [-1.0, 1.0]:
			_pon(lista, ruta, rng, ["guante", "mesa", "cerro", "castillo", "mesa"][rng.randi() % 5], a + rng.randf_range(-50.0, 50.0), s, rng.randf_range(1.5, 2.3), rng.randf_range(230.0, 420.0), dp)
		a += rng.randf_range(210.0, 300.0)
	tr["monos"] = lista


static func _pon(lista: Array, ruta: Ruta, rng: RandomNumberGenerator, k: String, a: float, lado: float, e: float, margen: float, arco: Vector2) -> void:
	var f := ficha(k)
	var rmax := 0.0
	for r: float in f["r"]:
		rmax = maxf(rmax, r)
	var lejos := margen > 200.0
	# las alargadas, de lado a la pista
	var borde := (rmax * (0.62 if k in ["mesa", "escalon", "castillo", "hermanas"] and not lejos else 1.0) + float(f["ht"]) * TAL) * e
	var a2 := clampf(a, 2.0, ruta.largo() - 2.0)
	var l := lado * (borde + margen)
	var c: Vector2 = ruta.punto(a2, l)
	var gira := ruta.rumbo(a2) + (PI * 0.5 if k in ["mesa", "escalon", "castillo", "hermanas"] and not lejos else rng.randf() * TAU) + rng.randf_range(-0.25, 0.25)
	if rng.randf() < 0.5:
		gira += PI
	# que no caiga en otra parte de la pista (curvas), ni encima de otro, ni del arco
	var p := ruta.proyectar(c.x, c.y)
	if absf(p.y) < (borde + 10.0 if not lejos else (rmax + float(f["ht"]) * TAL) * e + 30.0):
		return
	if c.distance_to(arco) < borde + 48.0:
		return
	for o: Dictionary in lista:
		if c.distance_to(o["c"]) < (rmax * e + float(o["rm"])) * 0.95 + 10.0:
			return
	lista.append({"k": k, "c": c, "gira": gira, "e": e, "rm": rmax * e, "ht": float(f["ht"]) * e, "muro": minf(26.0, (float(f["bajo"]) - float(f["ht"])) * e * 0.6), "lejos": lejos, "alcance": (rmax + float(f["ht"]) * TAL) * e + 4.0})


## Lo que sube el terreno en (x, z): x = metros de ladera, y = metros de pared (siempre por dentro del modelo)
static func relieve(tr: Dictionary, x: float, z: float) -> Vector2:
	var m := 0.0
	var pared := 0.0
	for o: Dictionary in tr["monos"]:
		if o["lejos"]:
			continue
		var dx := x - (o["c"] as Vector2).x
		var dz := z - (o["c"] as Vector2).y
		var al: float = o["alcance"]
		if absf(dx) > al or absf(dz) > al:
			continue
		var d := sqrt(dx * dx + dz * dz)
		if d > al:
			continue
		# al sistema del modelo: girar −gira alrededor de y
		var g: float = o["gira"]
		var lx := dx * cos(g) - dz * sin(g)
		var lz := dx * sin(g) + dz * cos(g)
		var e: float = o["e"]
		var r0 := (huella(o["k"], atan2(lz, lx)) - 2.5) * e
		var ht: float = o["ht"]
		var v := (d - r0) / (ht * TAL + 2.5 * e)
		if v < 1.0:
			m = maxf(m, ht * pow(1.0 - maxf(0.0, v), 1.22) - 0.45)
			pared = maxf(pared, float(o["muro"]) * (1.0 - smoothstep(r0 - 7.0 * e, r0 - 2.5 * e, d)))
	if tr.has("arco_c"):
		var q := (Vector2(x, z) - (tr["arco_c"] as Vector2)).rotated(float(tr["arco_r"]))
		if absf(q.y) < 14.0 and absf(q.x) < 50.0:
			for pa: Array in ARCO:
				var d := Vector2(q.x - float(pa[0]), q.y * 0.85).length()
				pared = maxf(pared, 16.0 * (1.0 - smoothstep(float(pa[1]) - 3.0, float(pa[1]), d)))
	return Vector2(m, pared)


static func material(nom: String) -> Material:
	if not _mats.has(nom):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.roughness = 1.0
		m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		m.albedo_texture = Datos.tex("res://texturas/%s.png" % nom)
		m.albedo_color = Color(1.12, 1.06, 1.02)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if OS.has_feature("mobile") else BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_mats[nom] = m
	return _mats[nom]


static func malla(k: String) -> ArrayMesh:
	ficha("mesa")
	var m: ArrayMesh = (_res.get_meta("mallas") as Dictionary)[k]
	if m.surface_get_material(0) == null:
		for s in m.get_surface_count():
			m.surface_set_material(s, material(m.surface_get_name(s)))
	return m


static func construir(t: Terreno, tr: Dictionary) -> void:
	var movil := OS.has_feature("mobile")
	for o: Dictionary in tr["monos"]:
		var c: Vector2 = o["c"]
		var mi := MeshInstance3D.new()
		mi.mesh = malla(o["k"])
		mi.transform = Transform3D(Basis(Vector3.UP, o["gira"]).scaled(Vector3.ONE * float(o["e"])), Vector3(c.x, minf(1.5, t.base_llana(c.x, c.y)) if o["lejos"] else t.base_llana(c.x, c.y), c.y))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if o["lejos"] or movil else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		mi.visibility_range_end = 1700.0 if o["lejos"] else (700.0 if movil else 1000.0)
		t.add_child(mi)
	var a: Vector2 = tr["arco_c"]
	var mi := MeshInstance3D.new()
	mi.mesh = malla("arco")
	mi.transform = Transform3D(Basis(Vector3.UP, tr["arco_r"]), Vector3(a.x, t.base_llana(a.x, a.y), a.y))
	t.add_child(mi)


## Mata de salvia: un puñado de ramas en abanico, oscuras por dentro y claras en la punta
static func mata() -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = 4
	for i in 46:
		var t := i * 2.39996
		var abre := sqrt((i + 0.5) / 46.0)          # del centro (tiesas) al borde (tumbadas)
		var d := Vector3(cos(t) * sin(abre * 1.42), cos(abre * 1.42) * 0.92 + 0.10, sin(t) * sin(abre * 1.42))
		var largo := r.randf_range(0.72, 1.05)
		var pie := Vector3(cos(t), 0, sin(t)) * abre * 0.30
		var lado := d.cross(Vector3(-sin(t * 1.7), 0.3, cos(t * 1.7))).normalized() * r.randf_range(0.16, 0.25)
		var medio := pie + d * largo * 0.55
		var punta := pie + d * largo + Vector3(0, -0.10 * abre, 0)
		var nn := (d + Vector3(0, 0.7, 0)).normalized()
		for tri: Array in [[pie, 0.34, medio + lado, 0.80, medio - lado, 0.72], [medio - lado, 0.72, medio + lado, 0.80, punta, 1.18]]:
			for k in 3:
				s.set_color(Color(1, 1, 1) * float(tri[k * 2 + 1]))
				s.set_normal(nn)
				s.add_vertex(tri[k * 2])
	var m := s.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.surface_set_material(0, mat)
	return m
