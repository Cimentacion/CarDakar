extends RefCounted
## Mallas de una pieza que se doblan: cada punto trae hasta 4 huesos (CUSTOM0) y sus pesos (CUSTOM1), y el sombreador los mezcla con
## cuaterniones dobles. También lo que ondea al viento (crines, colas, melenas y capas).

static var _sh := {}


static func _copia(base: ShaderMaterial, s: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = s
	for k in ["color", "relieve"]:
		m.set_shader_parameter(k, base.get_shader_parameter(k))
	return m


static func material(base: ShaderMaterial, codigo: String, n: int) -> ShaderMaterial:
	if not _sh.has(n):
		var s := Shader.new()
		s.code = codigo.substr(0, codigo.find("void vertex() {")) + """
uniform vec4 hq[%d];
uniform vec4 hd[%d];
void vertex() {
	ivec4 h = ivec4(CUSTOM0 * 255.0 + 0.5);
	vec4 w = CUSTOM1;
	vec4 q0 = hq[h.x];
	vec4 q = q0 * w.x;
	vec4 d = hd[h.x] * w.x;
	float s = dot(q0, hq[h.y]) < 0.0 ? -w.y : w.y;
	q += hq[h.y] * s;
	d += hd[h.y] * s;
	s = dot(q0, hq[h.z]) < 0.0 ? -w.z : w.z;
	q += hq[h.z] * s;
	d += hd[h.z] * s;
	s = dot(q0, hq[h.w]) < 0.0 ? -w.w : w.w;
	q += hq[h.w] * s;
	d += hd[h.w] * s;
	float l = 1.0 / length(q);
	q *= l;
	d *= l;
	VERTEX = VERTEX + 2.0 * cross(q.xyz, cross(q.xyz, VERTEX) + q.w * VERTEX) + 2.0 * (q.w * d.xyz - d.w * q.xyz + cross(q.xyz, d.xyz));
	NORMAL = NORMAL + 2.0 * cross(q.xyz, cross(q.xyz, NORMAL) + q.w * NORMAL);
	mat3 r = mat3(
		vec3(1.0 - 2.0 * (q.y * q.y + q.z * q.z), 2.0 * (q.x * q.y + q.w * q.z), 2.0 * (q.x * q.z - q.w * q.y)),
		vec3(2.0 * (q.x * q.y - q.w * q.z), 1.0 - 2.0 * (q.x * q.x + q.z * q.z), 2.0 * (q.y * q.z + q.w * q.x)),
		vec3(2.0 * (q.x * q.z + q.w * q.y), 2.0 * (q.y * q.z - q.w * q.x), 1.0 - 2.0 * (q.x * q.x + q.y * q.y)));
	mat3 m = mat3(MODEL_MATRIX);
	giro = mat3(m[0] / dot(m[0], m[0]), m[1] / dot(m[1], m[1]), m[2] / dot(m[2], m[2])) * r;
}
""" % [n, n] + codigo.substr(codigo.find("void fragment() {"))
		_sh[n] = Datos.cache_shader(s)
	return _copia(base, _sh[n])


## Lo que ondea: raíz (quieta), hacia dónde se aleja de ella, cuánto mide y cuánto se mueve
static func material_viento(base: ShaderMaterial, codigo: String, raiz: Vector3, hacia: Vector3, largo: float, amp: float, ritmo: float) -> ShaderMaterial:
	if not _sh.has("v"):
		var s := Shader.new()
		s.code = codigo.substr(0, codigo.find("void vertex() {")) + """
uniform vec3 raiz;
uniform vec3 hacia;
uniform float largo = 1.0;
uniform float amp = 0.1;
uniform float ritmo = 8.0;
uniform float brio = 1.0;
void vertex() {
	mat3 m = mat3(MODEL_MATRIX);
	giro = mat3(m[0] / dot(m[0], m[0]), m[1] / dot(m[1], m[1]), m[2] / dot(m[2], m[2]));
	float k = clamp(dot(VERTEX - raiz, hacia) / largo, 0.0, 1.3);
	float f = TIME * ritmo - k * 4.2 + VERTEX.x * 2.5;
	VERTEX.y += amp * brio * k * k * (sin(f) + 0.35 * sin(f * 2.3 + 1.0));
	VERTEX.x += amp * brio * 0.7 * k * k * sin(f * 0.71 + 2.0);
}
""" + codigo.substr(codigo.find("void fragment() {"))
		_sh["v"] = Datos.cache_shader(s)
	var r := _copia(base, _sh["v"])
	r.set_shader_parameter("raiz", raiz)
	r.set_shader_parameter("hacia", hacia.normalized())
	r.set_shader_parameter("largo", largo)
	r.set_shader_parameter("amp", amp)
	r.set_shader_parameter("ritmo", ritmo)
	return r


## l = por hueso, su postura ya multiplicada por la inversa de la de reposo (en metros sin agrandar); e = escala de la malla
static func doblar(m: ShaderMaterial, l: Array, e: float) -> void:
	var q := PackedVector4Array()
	var d := PackedVector4Array()
	for t: Transform3D in l:
		var g := t.basis.orthonormalized().get_rotation_quaternion()
		var o := t.origin * e * 0.5
		q.append(Vector4(g.x, g.y, g.z, g.w))
		d.append(Vector4(o.x * g.w + o.y * g.z - o.z * g.y, o.y * g.w + o.z * g.x - o.x * g.z, o.z * g.w + o.x * g.y - o.y * g.x, -(o.x * g.x + o.y * g.y + o.z * g.z)))
	m.set_shader_parameter("hq", q)
	m.set_shader_parameter("hd", d)
