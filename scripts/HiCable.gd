extends Node3D
## MODO HISTORIA: un cable de acero con ganchos o una manguera de gasolina entre dos puntos. Se comba según lo flojo que vaya.
## El tubo es una malla fija y lo dobla la tarjeta gráfica: aquí solo se dicen los extremos.

const TRAMOS := 18
const LADOS := 6
const COD := "shader_type spatial;
render_mode cull_disabled;
uniform vec3 a;
uniform vec3 b;
uniform float comba = 0.0;
uniform float gordo = 0.02;
uniform float suelo = -1000.0;
uniform vec3 c1 : source_color = vec3(0.5);
uniform vec3 c2 : source_color = vec3(0.2);
uniform float vueltas = 60.0;
uniform float onda = 0.0;
uniform float brillo = 0.5;
varying vec2 u;
vec3 punto(float t) {
	vec3 p = mix(a, b, t) - vec3(0.0, comba * 4.0 * t * (1.0 - t), 0.0);
	p += vec3(sin(t * 22.0 + TIME * 5.0), cos(t * 17.0 + TIME * 6.0), sin(t * 19.0 - TIME * 4.0)) * onda * t * (1.0 - t) * 4.0;
	p.y = max(p.y, mix(p.y, suelo, step(-900.0, suelo)));
	return p;
}
void vertex() {
	float t = UV.y;
	vec3 p = punto(t);
	vec3 d = normalize(punto(min(1.0, t + 0.02)) - punto(max(0.0, t - 0.02)));
	vec3 x = normalize(cross(d, abs(d.y) > 0.9 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0)));
	vec3 y = cross(d, x);
	vec3 n = x * cos(UV.x * TAU) + y * sin(UV.x * TAU);
	VERTEX = p + n * gordo;
	NORMAL = n;
	u = vec2(UV.x, t);
}
void fragment() {
	float s = smoothstep(0.25, 0.6, abs(fract(u.y * vueltas + u.x) - 0.5) * 2.0);
	ALBEDO = mix(c2, c1, s);
	ROUGHNESS = 0.5;
	METALLIC = 0.0;
	SPECULAR = brillo;
}"

static var _malla: ArrayMesh
static var _sh: Shader
static var _gancho: ArrayMesh
static var _pistola: ArrayMesh
var tipo := "cable"          # cable o manga
var largo := 6.0
var m: ShaderMaterial
var g1: MeshInstance3D
var g2: MeshInstance3D
var _t := 0.0          # tiembla un poco al tensarse


func _init(t := "cable") -> void:
	tipo = t
	if _malla == null:
		_malla = _tubo_liso()
		_sh = Shader.new()
		_sh.code = COD
		_gancho = tubo(_curva([Vector3(0, 0, -0.11), Vector3(0, 0, -0.03), Vector3(0, 0.030, 0.022), Vector3(0, 0.044, 0.062), Vector3(0, 0.026, 0.102), Vector3(0, -0.016, 0.110), Vector3(0, -0.046, 0.082), Vector3(0, -0.047, 0.046), Vector3(0, -0.034, 0.024)], 4), _curva([0.015, 0.016, 0.0135, 0.0135, 0.0145, 0.0135, 0.011, 0.008, 0.003], 4), 10)
		_pistola = tubo(_curva([Vector3(0, 0, -0.14), Vector3(0, 0, -0.04), Vector3(0, 0.0, 0.0), Vector3(0, -0.02, 0.07), Vector3(0, -0.07, 0.16)], 3), _curva([0.030, 0.034, 0.024, 0.016, 0.014], 3), 10)
	m = ShaderMaterial.new()
	m.shader = _sh
	var mi := MeshInstance3D.new()
	mi.mesh = _malla
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-40, -20, -40), Vector3(80, 40, 80))
	add_child(mi)
	var mg := StandardMaterial3D.new()
	mg.albedo_color = Color(0.34, 0.33, 0.33) if tipo == "cable" else Color(0.70, 0.52, 0.22)
	mg.metallic_specular = 0.7
	mg.roughness = 0.42
	for i in 2:
		var g := MeshInstance3D.new()
		g.mesh = _gancho if tipo == "cable" else _pistola
		g.material_override = mg
		g.scale = Vector3.ONE * (1.45 if tipo == "cable" else 1.2)
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(g)
		if i == 0:
			g1 = g
		else:
			g2 = g
	if tipo == "manga":
		m.set_shader_parameter("c1", Color(0.05, 0.05, 0.055))
		m.set_shader_parameter("c2", Color(0.13, 0.12, 0.12))
		m.set_shader_parameter("vueltas", 14.0)
		m.set_shader_parameter("gordo", 0.026)
		largo = 7.0
	else:
		m.set_shader_parameter("c1", Color(0.60, 0.58, 0.54))
		m.set_shader_parameter("c2", Color(0.16, 0.15, 0.15))
		m.set_shader_parameter("vueltas", 46.0)
		m.set_shader_parameter("gordo", 0.017)


static func _tubo_liso() -> ArrayMesh:
	var v := PackedVector3Array()
	var u := PackedVector2Array()
	var t := PackedInt32Array()
	for j in TRAMOS + 1:
		for i in LADOS + 1:
			v.append(Vector3(i, j, 0))
			u.append(Vector2(float(i) / LADOS, float(j) / TRAMOS))
	for j in TRAMOS:
		for i in LADOS:
			var a := j * (LADOS + 1) + i
			t.append_array([a, a + 1, a + LADOS + 1, a + 1, a + LADOS + 2, a + LADOS + 1])
	return _hecho(v, u, PackedVector3Array(), t)


static func _hecho(v: PackedVector3Array, u: PackedVector2Array, n: PackedVector3Array, t: PackedInt32Array) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = u
	if not n.is_empty():
		a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_INDEX] = t
	var o := ArrayMesh.new()
	o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return o


## La misma lista con puntos de en medio, en curva suave
static func _curva(l: Array, n: int) -> Array:
	var o: Array = []
	for i in l.size() - 1:
		var a = l[maxi(0, i - 1)]
		var b = l[i]
		var c = l[i + 1]
		var d = l[mini(l.size() - 1, i + 2)]
		for k in n:
			var t := float(k) / n
			o.append((b * 2.0 + (c - a) * t + (a * 2.0 - b * 5.0 + c * 4.0 - d) * t * t + (b * 3.0 - a - c * 3.0 + d) * t * t * t) * 0.5)
	o.append(l[-1])
	return o


## Un tubo que pasa por unos puntos, con su grueso en cada uno (el gancho, la pistola)
static func tubo(ps: Array, r: Array, lados := 8) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var u := PackedVector2Array()
	var t := PackedInt32Array()
	for j in ps.size():
		var d: Vector3 = ((ps[mini(j + 1, ps.size() - 1)] as Vector3) - (ps[maxi(j - 1, 0)] as Vector3)).normalized()
		var x := Vector3.RIGHT
		var y := d.cross(x).normalized()
		for i in lados + 1:
			var a := TAU * i / lados
			var q := x * cos(a) + y * sin(a)
			v.append((ps[j] as Vector3) + q * float(r[j]))
			n.append(q)
			u.append(Vector2(float(i) / lados, j))
	for j in ps.size() - 1:
		for i in lados:
			var a := j * (lados + 1) + i
			t.append_array([a, a + lados + 1, a + 1, a + 1, a + lados + 1, a + lados + 2])
	for q in [0, ps.size() - 1]:          # las puntas, tapadas
		var c := v.size()
		v.append(ps[q])
		var d: Vector3 = ((ps[1] as Vector3) - (ps[0] as Vector3)).normalized() * -1.0 if q == 0 else ((ps[-1] as Vector3) - (ps[-2] as Vector3)).normalized()
		n.append(d)
		u.append(Vector2.ZERO)
		for i in lados:
			var a: int = q * (lados + 1) + i
			t.append_array([c, a, a + 1] if q == 0 else [c, a + 1, a])
	return _hecho(v, u, n, t)


## a y b en el mundo; suelo: para que no se hunda en la arena; tenso 0..1
func pon(a: Vector3, b: Vector3, suelo: float, tenso := 0.0, dt := 0.016) -> void:
	var o := (a + b) * 0.5
	global_transform = Transform3D(Basis(), o)
	var d := a.distance_to(b)
	var co := 0.0
	if d < largo:
		co = minf(0.62 * sqrt(maxf(0.0, largo * largo - d * d)) * 0.55, 1.6)
	_t = lerpf(_t, tenso, 1.0 - exp(-8.0 * dt))
	m.set_shader_parameter("a", a - o)
	m.set_shader_parameter("b", b - o)
	m.set_shader_parameter("comba", co)
	m.set_shader_parameter("onda", 0.012 * _t)
	m.set_shader_parameter("suelo", suelo + 0.03 - o.y)
	var ta := (b - a) / maxf(d, 0.01) * maxf(d, 0.3) - Vector3(0, co * 4.0, 0)
	var tb := (b - a) / maxf(d, 0.01) * maxf(d, 0.3) + Vector3(0, co * 4.0, 0)
	g1.global_transform = Transform3D(_mira(-ta), a - ta.normalized() * 0.02).scaled_local(g1.scale)
	g2.global_transform = Transform3D(_mira(tb), b + tb.normalized() * 0.02).scaled_local(g2.scale)


static func _mira(z: Vector3) -> Basis:
	z = z.normalized() if z.length() > 0.001 else Vector3.BACK
	var x := Vector3.UP.cross(z)
	if x.length() < 0.01:
		x = Vector3.RIGHT
	x = x.normalized()
	return Basis(x, z.cross(x), z)
