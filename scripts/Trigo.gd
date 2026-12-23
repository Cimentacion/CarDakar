extends Node3D
## Remolque de 25.000 kg de trigo: el volquete (malla por piezas) y todo el grano que suelta por la pista.
## El grano son montones en una sola MultiMesh, con una rejilla para saber quién los pisa.

const M := preload("res://scripts/Malla.gd")
const Piezas := preload("res://scripts/Piezas.gd")
const Efectos := preload("res://scripts/Efectos.gd")
const Bombarda := preload("res://scripts/Bombarda.gd")
const DURA := 7.0               # segundos que tarda en vaciarse
const PESA := 10000.0           # lo que nota el motor (la carga entera no la movería nadie)
const Z_BISAGRA := -11.9        # bisagra trasera del volquete, desde la bola
const Y_CAJA := 1.32
const CELDA := 3.0
const MAXIMO := 1800
const CHATO := 0.15             # alto de la malla del montón (casi plana: así la luz le da bien al estirarla)

static var _mat: StandardMaterial3D
static var _monton: ArrayMesh

var terreno: Terreno
var mm: MultiMesh
var n := 0                      # montones echados en total
var _celdas := {}
var _crecen: Array = []         # [índice, transform final, t]
var _chorros := {}              # id del coche -> [partículas, polvo]
var _antes := {}                # id del coche -> última posición de la boca
var _salpicas: Array = []
var _salpica_n := 0


static func material() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.albedo_texture = load("res://texturas/t_trigo.png")
		_mat.vertex_color_use_as_albedo = true
		_mat.roughness = 1.0
		_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return _mat


# ------------------------------------------------------------------ el volquete

## parte: 0 todo junto (taller e iconos) · 1 bastidor y ruedas · 2 caja con su portón
static func volquete(s: RefCounted, zt: float, base: float, parte := 0) -> void:
	var rojo := Color(0.80, 0.12, 0.09)
	var verde := Color(0.12, 0.40, 0.20)
	var ama := Color(0.98, 0.76, 0.14)
	var neg := Color(0.09, 0.09, 0.10)
	var hie := Color(0.30, 0.31, 0.34)
	var z0 := zt - 1.5
	var z1 := zt + Z_BISAGRA
	var zm := (z0 + z1) * 0.5
	var lar := z0 - z1
	if parte != 2:
		# lanza, bastidor, cilindro del volquete y tres ejes gemelos
		for x in [-0.34, 0.34]:
			M.t(s, Vector3(0, base * 0.9, zt + 0.1), Vector3(x, 0.72, zt - 1.9), 0.07, 0.08, rojo, 8)
			M.b(s, Vector3(x * 1.5, 0.98, zm), Vector3(0.16, 0.28, lar + 0.2), rojo)
		for k in 6:
			M.b(s, Vector3(0, 0.98, lerpf(z0 - 0.4, z1 + 0.4, k / 5.0)), Vector3(1.0, 0.16, 0.12), hie)
		M.t(s, Vector3(0, 0.7, z0 - 0.5), Vector3(0, 1.25, z0 - 0.15), 0.17, 0.13, ama, 12, M.METAL)
		for lado in [-1.0, 1.0]:
			for k in 3:
				var z := z1 + 1.3 + k * 1.28
				M.rueda(s, Vector3(lado * 1.02, 0.56, z), Vector3(lado, 0, 0), 0.56, 0.44, 9, M.BANDA_TACOS, 16)
			M.b(s, Vector3(lado * 1.02, 1.18, z1 + 2.58), Vector3(0.5, 0.05, 3.9), neg)
			M.b(s, Vector3(lado * 1.02, 0.6, z1 + 0.42), Vector3(0.46, 0.6, 0.03), neg)
			M.rueda(s, Vector3(lado * 0.98, 0.5, z0 - 1.5), Vector3(lado, 0, 0), 0.5, 0.34, 9, M.BANDA_TACOS, 14)
			M.b(s, Vector3(lado * 0.95, 0.92, z1 - 0.06), Vector3(0.34, 0.2, 0.05), Color(1.0, 0.12, 0.08), 0, 0, 0, false, M.LISA)
	if parte != 1:
		# caja: laterales de chapa con costillas y tablas de madera arriba
		var w := 1.32
		var y0 := Y_CAJA
		var y1 := y0 + 1.75
		var y2 := y1 + 0.62
		M.b(s, Vector3(0, y0 - 0.06, zm), Vector3(w * 2.0, 0.12, lar), neg)
		for lado in [-1.0, 1.0]:
			M.b(s, Vector3(lado * w, (y0 + y1) * 0.5, zm), Vector3(0.07, y1 - y0, lar), verde)
			for t in 3:
				M.b(s, Vector3(lado * w, y1 + 0.12 + t * 0.21, zm), Vector3(0.06, 0.18, lar - 0.1), Bombarda._q(Color(1.0, 0.95, 0.85), 0.92 + 0.08 * (t % 2)), 0, 0, 0, false, M.MADERA)
			for k in 9:
				var z := lerpf(z0 - 0.06, z1 + 0.06, k / 8.0)
				M.b(s, Vector3(lado * (w + 0.07), (y0 + y2) * 0.5, z), Vector3(0.09, y2 - y0, 0.12), ama if k % 4 == 0 else Bombarda._q(verde, 0.8))
			M.b(s, Vector3(lado * (w + 0.06), y1, zm), Vector3(0.12, 0.1, lar + 0.1), ama)
			M.b(s, Vector3(lado * (w + 0.06), y0 + 0.04, zm), Vector3(0.12, 0.1, lar + 0.1), ama)
			# placa con los kilos
			M.b(s, Vector3(lado * (w + 0.11), y0 + 0.88, zm), Vector3(0.05, 0.95, 5.0), Color(0.97, 0.95, 0.86))
			Piezas.letrero(s, "25000", Vector3(lado * (w + 0.15), y0 + 0.88, zm), Vector3(0, 0, -lado), 0.68, Vector3(lado, 0, 0), rojo)
		M.b(s, Vector3(0, (y0 + y2) * 0.5, z0), Vector3(w * 2.0 + 0.1, y2 - y0, 0.09), verde)
		M.b(s, Vector3(0, (y0 + y1) * 0.5 + 0.1, z0 + 0.06), Vector3(1.7, 0.9, 0.05), Color(0.97, 0.95, 0.86))
		espiga(s, Vector3(0, y0 + 0.35, z0 + 0.10), 1.15)
		# portón de atrás, medio abierto si es la caja suelta
		var ab := 0.0 if parte == 0 else 0.55
		M.co(s, Vector3(0, lerpf((y0 + y2) * 0.5, y2 - 0.2, ab), z1 - ab * 0.9), Vector3(w + 0.03, 0, 0), Vector3(0, (y2 - y0) * 0.5 * (1.0 - ab * 0.45), -ab * 0.8), Vector3(0, 0, 0.045), verde)
		for lado in [-1.0, 1.0]:
			M.b(s, Vector3(lado * (w - 0.1), (y0 + y2) * 0.5, z1 - 0.07), Vector3(0.1, y2 - y0, 0.06), ama)
	if parte == 0:
		copete(s, zt)


## Una espiga dibujada con bolitas alargadas
static func espiga(s: RefCounted, p: Vector3, e: float) -> void:
	var oro := Color(0.93, 0.66, 0.12)
	M.t(s, p, p + Vector3(0, 0.62 * e, 0), 0.018 * e, 0.014 * e, Bombarda._q(oro, 0.8), 5)
	for k in 4:
		for lado in [-1.0, 1.0]:
			var q := p + Vector3(lado * 0.055, 0.26 + k * 0.11, 0) * e
			M.t(s, q, q + Vector3(lado * 0.07, 0.12, 0) * e, 0.032 * e, 0.012 * e, oro, 6)
	M.t(s, p + Vector3(0, 0.66, 0) * e, p + Vector3(0, 0.84, 0) * e, 0.032 * e, 0.008 * e, oro, 6)


## El trigo colmado, en la malla del coche (taller e iconos)
static func copete(s: RefCounted, zt: float) -> void:
	var g: Array = _lomo()
	for tri: Array in g:
		var a: Vector3 = tri[0] + Vector3(0, 0, zt)
		var b: Vector3 = tri[1] + Vector3(0, 0, zt)
		var c: Vector3 = tri[2] + Vector3(0, 0, zt)
		var nn := (c - a).cross(b - a).normalized()
		s.trian(a, b, c, Bombarda._q(Color(1.0, 0.98, 0.50), 0.82 + 0.18 * fposmod(a.x * 7.3 + a.z * 3.1, 1.0)), Rect2(15.05, 13.03, 0.9, 0.3), nn)


## Triángulos del lomo de grano que asoma por encima de la caja (origen en la bola, z hacia delante)
static func _lomo() -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = 3
	var nx := 7
	var nz := 17
	var z0 := -1.56
	var z1 := Z_BISAGRA + 0.05
	var y := Y_CAJA + 2.05
	var p: Array = []
	for j in nz + 1:
		for i in nx + 1:
			var u := i / float(nx) * 2.0 - 1.0
			var v := j / float(nz)
			var borde := (1.0 - pow(absf(u), 2.2)) * minf(1.0, minf(v, 1.0 - v) * 7.0)
			var lomas := 0.75 + 0.28 * sin(v * 17.0) + r.randf_range(-0.07, 0.07)
			p.append(Vector3(u * 1.27, y + borde * lomas * 0.95 + r.randf_range(-0.03, 0.03), lerpf(z0, z1, v)))
	var t: Array = []
	for j in nz:
		for i in nx:
			var k := j * (nx + 1) + i
			t.append([p[k], p[k + nx + 1], p[k + 1]])
			t.append([p[k + 1], p[k + nx + 1], p[k + nx + 2]])
	return t


## El lomo suelto, con la textura del grano (el que se va hundiendo al vaciarse)
static func lomo() -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_smooth_group(0)
	for tri: Array in _lomo():
		for p: Vector3 in [tri[0], tri[2], tri[1]] if (tri[1] - tri[0]).cross(tri[2] - tri[0]).y > 0.0 else tri:
			s.set_color(Color.WHITE)
			s.set_uv(Vector2(p.x, p.z) * 0.75)
			s.add_vertex(p)
	s.index()
	s.generate_normals()
	var m := s.commit()
	m.surface_set_material(0, material())
	return m


# ------------------------------------------------------------------ el grano en el suelo

static func _malla_monton() -> ArrayMesh:
	if _monton != null:
		return _monton
	var r := RandomNumberGenerator.new()
	r.seed = 8
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_smooth_group(0)
	var aros := [[0.0, 1.0], [0.30, 0.88], [0.58, 0.56], [0.84, 0.17], [1.08, -0.12]]
	var p: Array = []
	for j in aros.size():
		var fila: Array = []
		for i in 9:
			var t := TAU * i / 9.0 + j * 0.2
			var k := r.randf_range(0.88, 1.12) if j > 0 else 1.0
			fila.append(Vector3(cos(t) * float(aros[j][0]) * k, (float(aros[j][1]) + (r.randf_range(-0.06, 0.06) if j > 0 and j < 4 else 0.0)) * CHATO, sin(t) * float(aros[j][0]) * k))
		p.append(fila)
	for j in aros.size() - 1:
		for i in 9:
			var k := (i + 1) % 9
			for tri: Array in ([[p[j][i], p[j + 1][i], p[j + 1][k]], [p[j][i], p[j + 1][k], p[j][k]]] if j > 0 else [[p[0][0], p[1][i], p[1][k]]]):
				if (tri[1] - tri[0]).cross(tri[2] - tri[0]).y > 0.0:
					tri = [tri[0], tri[2], tri[1]]
				for q: Vector3 in tri:
					s.set_color(Color(0.98, 0.86, 0.68) * (0.80 + 0.22 * clampf(q.y / CHATO, 0.0, 1.0)))
					s.set_uv(Vector2(q.x, q.z) * 1.7)
					s.add_vertex(q)
	s.index()
	s.generate_normals()
	_monton = s.commit()
	_monton.surface_set_material(0, material())
	return _monton


func _init(t: Terreno) -> void:
	terreno = t


func _ready() -> void:
	mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _malla_monton()
	mm.instance_count = MAXIMO
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.custom_aabb = AABB(Vector3(-20000, -300, -20000), Vector3(40000, 1200, 40000))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Un golpe de grano en el suelo. Si ya hay debajo, se amontona
func echa(x: float, z: float, r: float, dueno: int, y := NAN) -> void:
	var ys := terreno.altura(x, z, y)
	var k := Vector2i(int(floor(x / CELDA)), int(floor(z / CELDA)))
	var hay := 0
	for ox in range(-1, 2):
		for oz in range(-1, 2):
			for o: Array in _celdas.get(k + Vector2i(ox, oz), []):
				if absf(o[0] - x) < 1.8 and absf(o[1] - z) < 1.8 and absf(o[4] - ys) < 9.0:
					hay += 1
	var alto := minf(0.36 + hay * 0.062, 3.2) * randf_range(0.82, 1.2)
	r *= 1.0 + minf(hay, 26) * 0.02
	if not _celdas.has(k):
		_celdas[k] = []
	(_celdas[k] as Array).append([x, z, r, dueno, ys])
	var i := n % MAXIMO
	n += 1
	mm.visible_instance_count = mini(n, MAXIMO)
	var b := Basis(Vector3.UP, randf() * TAU) * Basis.from_scale(Vector3(r, alto / CHATO, r * randf_range(0.85, 1.15)))
	var tr := Transform3D(b, Vector3(x, ys + 0.02, z))
	mm.set_instance_transform(i, tr.scaled_local(Vector3(0.25, 0.05, 0.25)))
	_crecen.append([i, tr, 0.0])


## Cuánto trigo hay debajo (0 = nada, 1 = en medio de un montón) que no sea suyo
func pisa(p: Vector3, id: int) -> float:
	if _celdas.is_empty():
		return 0.0
	var k := Vector2i(int(floor(p.x / CELDA)), int(floor(p.z / CELDA)))
	var m := 0.0
	for ox in range(-1, 2):
		for oz in range(-1, 2):
			var l = _celdas.get(k + Vector2i(ox, oz))
			if l == null:
				continue
			for o: Array in l:
				if o[3] != id and absf(o[4] - p.y) < 9.0:          # en la torre hay pisos: solo cuenta el tuyo
					var d := Vector2(p.x - o[0], p.z - o[1]).length() / float(o[2])
					if d < 1.0:
						m = maxf(m, 1.0 - d * 0.6)
	return m


## Vacía el remolque de c. boca = por donde sale; atras = hacia dónde
func vuelca(c: CocheSim, boca: Vector3, atras: Vector3, dt: float, cerca: bool) -> void:
	if not _chorros.has(c.id):
		_chorros[c.id] = [_grano(620 if not Datos.graficos_bajos else 200), Efectos.humareda(46 if not Datos.graficos_bajos else 20, 1.8, 1.6, 6.0, Color(0.96, 0.80, 0.46, 0.62), Color(0.95, 0.82, 0.55, 0.0)), _lengua()]
		for g: Node3D in _chorros[c.id]:
			add_child(g)
		_antes[c.id] = boca
	var ch: Array = _chorros[c.id]
	var le: MeshInstance3D = ch[2]
	le.visible = cerca
	var alto := boca.y - terreno.altura(boca.x + atras.x * 2.0, boca.z + atras.z * 2.0, boca.y)
	le.global_transform = Transform3D(Basis(Vector3(atras.z, 0, -atras.x), Vector3.UP, atras).scaled_local(Vector3(1.0, maxf(0.6, alto), 1.0)), boca)
	(le.material_override as StandardMaterial3D).uv1_offset.y -= dt * 2.6
	(ch[0] as GPUParticles3D).emitting = cerca
	(ch[1] as GPUParticles3D).emitting = cerca
	(ch[0] as GPUParticles3D).global_transform = Transform3D(Basis.looking_at(-atras, Vector3.UP) if absf(atras.y) < 0.95 else Basis(), boca)
	(ch[1] as GPUParticles3D).global_position = boca + atras * 2.5 - Vector3(0, boca.y - terreno.altura(boca.x, boca.z, boca.y) - 0.6, 0)
	var de: Vector3 = _antes[c.id]
	var anda := Vector2(boca.x - de.x, boca.z - de.z).length()
	c.trigo_resto += anda / 0.62 + dt * 18.0
	var lado := Vector3(-atras.z, 0, atras.x)
	var pasos := int(c.trigo_resto)
	c.trigo_resto -= pasos
	for i in mini(pasos, 16):
		var q := de.lerp(boca, randf()) + atras * randf_range(1.2, 4.0) + lado * (randf_range(-1.0, 1.0) * randf_range(0.8, 5.2))
		echa(q.x, q.z, randf_range(2.1, 3.7), c.id, boca.y)
	_antes[c.id] = boca


func para(c: CocheSim) -> void:
	if _chorros.has(c.id):
		for g: Node3D in _chorros[c.id]:
			if g is GPUParticles3D:
				(g as GPUParticles3D).emitting = false
			else:
				g.visible = false
		_antes.erase(c.id)
		_chorros[c.id + 100000 + n] = _chorros[c.id]
		_chorros.erase(c.id)


## Granos que saltan bajo las ruedas de quien pasa por encima
func salpica(p: Vector3, v: Vector3) -> void:
	if _salpicas.size() < 6:
		var g := _grano(46)
		g.one_shot = true
		g.explosiveness = 0.8
		g.lifetime = 0.9
		var pm: ParticleProcessMaterial = g.process_material
		pm.direction = Vector3(0, 1, 0)
		pm.spread = 62.0
		pm.initial_velocity_min = 3.0
		pm.initial_velocity_max = 8.5
		pm.emission_box_extents = Vector3(1.0, 0.1, 1.4)
		add_child(g)
		_salpicas.append(g)
	var h: GPUParticles3D = _salpicas[_salpica_n % _salpicas.size()]
	_salpica_n += 1
	h.global_position = p + Vector3(0, 0.3, 0) + v * 0.04
	h.restart()
	h.emitting = true


## La lengua de trigo que cae del portón al suelo (alto 1, se escala)
static func _lengua() -> MeshInstance3D:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_smooth_group(0)
	var p: Array = []
	for j in 9:
		var t := j / 8.0
		var fila: Array = []
		for i in 8:
			var u := i / 7.0 * 2.0 - 1.0
			var w := lerpf(1.12, 2.5, pow(t, 1.4))
			fila.append(Vector3(u * w, -pow(t, 1.7) - 0.04 * absf(u) * t, 0.15 + 2.9 * pow(t, 0.72) + (1.0 - u * u) * 0.45 + 0.13 * sin(i * 2.4 + j * 1.7)))
		p.append(fila)
	for j in 8:
		for i in 7:
			for k: Array in [[0, 0, 1, 0, 0, 1], [0, 1, 1, 0, 1, 1]]:
				var t3: Array = []
				for q in 3:
					t3.append([j + int(k[q * 2]), i + int(k[q * 2 + 1])])
				for q: Array in t3:
					s.set_color(Color(1, 1, 1) * (0.80 + 0.25 * fposmod(q[1] * 0.37 + q[0] * 0.21, 1.0)))
					s.set_uv(Vector2(q[1] / 7.0 * 1.6, q[0] / 8.0 * 2.2))
					s.add_vertex(p[q[0]][q[1]])
	s.index()
	s.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = s.commit()
	var m: StandardMaterial3D = material().duplicate()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func _grano(cuantos: int) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = cuantos
	p.lifetime = 1.05
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-40, -12, -40), Vector3(80, 30, 80))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(1.15, 0.35, 0.25)
	pm.direction = Vector3(0, 0.05, 1)
	pm.spread = 16.0
	pm.initial_velocity_min = 3.0
	pm.initial_velocity_max = 7.5
	pm.gravity = Vector3(0, -11.0, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.5
	pm.angle_min = 0.0
	pm.angle_max = 360.0
	pm.color_ramp = Efectos._rampa(Color(1.0, 0.80, 0.34, 1.0), Color(0.90, 0.62, 0.20, 1.0))
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.24, 0.11)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = m
	p.draw_pass_1 = q
	p.emitting = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


func _process(dt: float) -> void:
	for i in range(_crecen.size() - 1, -1, -1):
		var g: Array = _crecen[i]
		g[2] = minf(1.0, float(g[2]) + dt * 2.6)
		var e: float = 1.0 - pow(1.0 - float(g[2]), 3.0)
		mm.set_instance_transform(g[0], (g[1] as Transform3D).scaled_local(Vector3(0.25 + 0.75 * e, 0.05 + 0.95 * e, 0.25 + 0.75 * e)))
		if g[2] >= 1.0:
			_crecen.remove_at(i)
