extends RefCounted
## Lo que comparten el carro de caballos y los romanos: las mallas esculpidas (pruebas/figuras.py), su material y los
## MultiMesh con los que se mueven muchas piezas de una vez.

static var _mallas := {}
static var _mat: ShaderMaterial
static var _palo: ArrayMesh


static func malla(id: String) -> Mesh:
	if not _mallas.has(id):
		_mallas[id] = load("res://modelos/fig_%s.res" % id)
	return _mallas[id]


## Color del vértice; el alfa es el brillo (0 tela, 0,5 pelo y cuero, 1 metal)
static func material() -> ShaderMaterial:
	if _mat == null:
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode cull_disabled;
varying vec3 lp;
float hash(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
void vertex() { lp = VERTEX; }
void fragment() {
	vec3 b = pow(COLOR.rgb, vec3(2.2));
	float pelo = hash(floor(lp * vec3(160.0, 38.0, 90.0)));
	float metal = smoothstep(0.75, 0.95, COLOR.a);
	ALBEDO = b * (1.0 + 0.2 * (pelo - 0.5) * (1.0 - metal) * smoothstep(0.2, 0.45, COLOR.a));
	ROUGHNESS = mix(0.95, 0.3, COLOR.a);
	METALLIC = metal * 0.45;
	SPECULAR = 0.25 + 0.35 * COLOR.a;
	RIM = 0.35 * (1.0 - metal);
	RIM_TINT = 0.6;
}
"""
		_mat = ShaderMaterial.new()
		_mat.shader = sh
	return _mat


## Palo de radio y largo 1 a lo largo de +y (riendas, látigo)
static func palo() -> ArrayMesh:
	if _palo == null:
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var c := PackedColorArray()
		var ix := PackedInt32Array()
		for j in 2:
			for i in 7:
				var a := TAU * i / 6.0
				v.push_back(Vector3(cos(a), j, sin(a)))
				n.push_back(Vector3(cos(a), 0, sin(a)))
				c.push_back(Color(1, 1, 1, 0.4))
		for i in 6:
			ix.append_array(PackedInt32Array([i, i + 1, i + 7, i + 1, i + 8, i + 7]))
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_INDEX] = ix
		_palo = ArrayMesh.new()
		_palo.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return _palo


## Mete una malla esculpida dentro de otra hecha con Malla.gd (con la casilla k del atlas)
static func mete(s: RefCounted, id: String, t: Transform3D, k: Rect2) -> void:
	var a := (malla(id) as ArrayMesh).surface_get_arrays(0)
	var i0: int = s.v.size()
	var uv: Vector2 = load("res://scripts/Malla.gd").uv(k, 0.5, 0.5)
	for q: Vector3 in a[Mesh.ARRAY_VERTEX]:
		s.v.push_back(t * q)
		s.u.push_back(uv)
	for q: Vector3 in a[Mesh.ARRAY_NORMAL]:
		s.n.push_back((t.basis * q).normalized())
	# la casilla de cartón es la única mate del todo, pero tira a marrón: se compensa
	var tinte := Vector3(1.37, 1.82, 2.75) if k == load("res://scripts/Malla.gd").CARTON else Vector3.ONE
	for q: Color in a[Mesh.ARRAY_COLOR]:
		s.c.push_back(Color(minf(1.0, q.r * tinte.x), minf(1.0, q.g * tinte.y), minf(1.0, q.b * tinte.z), 1.0))          # alfa 1 = color fijo (con 0 cogía la pintura del coche)
	for q: int in a[Mesh.ARRAY_INDEX]:
		s.ix.push_back(i0 + q)


static func tropa(padre: Node3D, m: Mesh, cuantos: int, caja: AABB) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = m
	mm.instance_count = cuantos
	for k in cuantos:
		mm.set_instance_color(k, Color.WHITE)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = material()
	mi.custom_aabb = caja
	padre.add_child(mi)
	return mm


## Palo de a hasta b con radio r
static func tramo(a: Vector3, b: Vector3, r: float) -> Transform3D:
	var d := b - a
	var l := maxf(0.001, d.length())
	var y := d / l
	var x := y.cross(Vector3(0, 0, 1) if absf(y.z) < 0.9 else Vector3(1, 0, 0)).normalized()
	return Transform3D(Basis(x * r, y * l, x.cross(y) * r), a)


## Hombro o cadera → codo o rodilla para llegar a `fin` (los huesos cuelgan hacia −y). Devuelve [arriba, abajo]
static func brazo(ini: Vector3, fin: Vector3, l1: float, l2: float, polo: Vector3) -> Array:
	var d := fin - ini
	var l := clampf(d.length(), 0.1, (l1 + l2) * 0.995)
	d = d.normalized()
	var ca := clampf((l1 * l1 + l * l - l2 * l2) / (2.0 * l1 * l), -1.0, 1.0)
	var pe := (polo - d * polo.dot(d)).normalized()
	var cod := ini + d * ca * l1 + pe * sqrt(1.0 - ca * ca) * l1
	return [Transform3D(hueso(ini - cod), ini), Transform3D(hueso(cod - (ini + d * l)), cod)]


static func hueso(arr: Vector3) -> Basis:
	var y := arr.normalized()
	var x := y.cross(Vector3(0, 0, 1)).normalized() if absf(y.z) < 0.98 else Vector3(1, 0, 0)
	return Basis(x, y, x.cross(y))
