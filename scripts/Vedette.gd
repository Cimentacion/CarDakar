extends RefCounted
## La Vedette: una bailarina gigante de Las Vegas (diseño propio) que no conduce nada, baila. Aquí va cómo se mueve:
## anda contoneándose, cambia de brazos cada cuatro tiempos y de vez en cuando suelta una patada alta. Lo esculpido, en pruebas/real/vedette.py.

const Fig := preload("res://scripts/Figuras.gd")
const E := 3.0
const LB := 0.268
const LA := 0.245
const LM := 0.445
const LP := 0.430
const PIE := 0.128             # del tobillo al suelo, subida en sus tacones
const PLUMAS := 14

## Huesos del cuerpo (el orden, el de HU en vedette.py) y dónde está cada uno en la postura en que se esculpió: brazos en cruz y piernas rectas
const HUESOS := ["cadera", "torso", "cabeza", "brazo_i", "brazo_d", "codo_i", "codo_d", "ante_i", "ante_d", "muslo_i", "muslo_d", "pierna_i", "pierna_d"]
const ABRE := 0.139626          # 8 grados

static var _mat_p: ShaderMaterial
static var _sh_c: Shader
static var _reposo: Array = []
static var _malla_p: Array = []

## Brazos: dónde va cada mano (desde el hombro, ya en su lado: x hacia fuera) y hacia dónde sale el codo
const BRAZOS := [
	[Vector3(0.34, 0.36, 0.06), Vector3(1.0, -0.2, -0.3)],            # en alto, abiertos
	[Vector3(0.10, -0.36, 0.05), Vector3(1.0, 0.0, -0.7)],            # en la cadera
	[Vector3(0.48, 0.05, 0.10), Vector3(0.2, -1.0, -0.3)],            # en cruz
	[Vector3(0.05, 0.47, 0.06), Vector3(1.0, 0.0, 0.1)],              # arco por encima de la cabeza
	[Vector3(0.24, -0.10, 0.36), Vector3(0.7, -0.8, 0.0)],            # hacia delante, saludando al público
]
## Coreografía: [brazo izquierdo, brazo derecho] cada cuatro tiempos
const BAILE := [[0, 0], [1, 0], [2, 2], [0, 1], [3, 3], [4, 2], [1, 1], [2, 4]]


static func reposo() -> Array:
	if _reposo.is_empty():
		for k: String in HUESOS:
			var s := 1.0 if k.ends_with("_i") else -1.0
			var di := Vector3(s * cos(ABRE), -sin(ABRE), 0)
			var ho := Vector3(s * 0.158, 1.475, -0.014)
			match k.split("_")[0]:
				"cadera": _reposo.append(Transform3D(Basis(), Vector3(0, 0.985, 0)))
				"torso": _reposo.append(Transform3D(Basis(), Vector3(0, 1.09, 0)))
				"cabeza": _reposo.append(Transform3D(Basis(), Vector3(0, 1.72, 0.012)))
				"brazo": _reposo.append(Transform3D(Fig.hueso(-di), ho))
				"codo", "ante": _reposo.append(Transform3D(Fig.hueso(-di), ho + di * LB))
				"muslo": _reposo.append(Transform3D(Basis(), Vector3(s * 0.082, 0.965, 0)))
				"pierna": _reposo.append(Transform3D(Basis(), Vector3(s * 0.082, 0.52, 0)))
		for i in _reposo.size():
			_reposo[i] = (_reposo[i] as Transform3D).affine_inverse()
	return _reposo


## El cuerpo es una sola malla: cada punto va con sus huesos (cuaterniones dobles, para que ni codos ni rodillas se chafen al doblarse)
static func material_cuerpo(base: ShaderMaterial, codigo: String) -> ShaderMaterial:
	if _sh_c == null:
		_sh_c = Shader.new()
		var i := codigo.find("void vertex() {")
		var j := codigo.find("void fragment() {")
		_sh_c.code = codigo.substr(0, i) + """
uniform vec4 hq[13];
uniform vec4 hd[13];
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
""" + codigo.substr(j)
		_sh_c = Datos.cache_shader(_sh_c)
	var m := ShaderMaterial.new()
	m.shader = _sh_c
	for k in ["color", "relieve"]:
		m.set_shader_parameter(k, base.get_shader_parameter(k))
	return m


static func doblar(m: ShaderMaterial, p: Dictionary) -> void:
	var q := PackedVector4Array()
	var d := PackedVector4Array()
	var re := reposo()
	for i in HUESOS.size():
		var t: Transform3D = (p[HUESOS[i]] as Transform3D) * (re[i] as Transform3D)
		var g := t.basis.orthonormalized().get_rotation_quaternion()
		var o := t.origin * E * 0.5
		q.append(Vector4(g.x, g.y, g.z, g.w))
		# parte dual: media traslación por el giro
		d.append(Vector4(o.x * g.w + o.y * g.z - o.z * g.y, o.y * g.w + o.z * g.x - o.x * g.z, o.z * g.w + o.x * g.y - o.y * g.x, -(o.x * g.x + o.y * g.y + o.z * g.z)))
	m.set_shader_parameter("hq", q)
	m.set_shader_parameter("hd", d)


static func material_pluma() -> ShaderMaterial:
	if _mat_p == null:
		var s := Shader.new()
		s.code = """
shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float aire = 0.0;
void vertex() {
	float k = COLOR.r;          // 0 en el cañón, 1 en la punta
	float f = COLOR.g * 6.28;
	VERTEX.z += k * k * (0.10 * sin(TIME * 3.1 + f) + 0.05 * sin(TIME * 7.3 + f * 2.0)) - k * k * aire * 0.5;
	VERTEX.x += k * k * 0.05 * sin(TIME * 2.3 + f * 1.7);
}
void fragment() {
	vec4 c = texture(tex, UV);
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	ALBEDO = c.rgb * (0.62 + 0.38 * COLOR.r);
	ROUGHNESS = 0.75;
	SPECULAR = 0.3;
	BACKLIGHT = c.rgb * 0.25;
}
"""
		_mat_p = ShaderMaterial.new()
		_mat_p.shader = Datos.cache_shader(s)
		_mat_p.set_shader_parameter("tex", load("res://texturas/pluma.png"))
	return _mat_p


## Una pluma: tres láminas cruzadas y curvadas. lado 0 esmeralda, 1 blanca
static func _pluma(v: PackedVector3Array, n: PackedVector3Array, u: PackedVector2Array, c: PackedColorArray, ix: PackedInt32Array, t: Transform3D, largo: float, ancho: float, cae: float, lado: int, fase: float) -> void:
	for h in 3:
		var g := (h - 1) * 0.62
		var i0 := v.size()
		for j in 9:
			var k := j / 8.0
			# el cañón sale recto y la punta se vence
			var an := cae * k * k
			var p := Vector3(0, largo * k * cos(an * 0.6), -largo * k * sin(an * 0.6) - largo * 0.10 * k * k)
			for l in [-1.0, 0.0, 1.0]:
				var q := p + Vector3(l * ancho * 0.5 * cos(g), 0, l * ancho * 0.5 * sin(g) - absf(l) * ancho * 0.10)
				v.push_back(t * q)
				n.push_back((t.basis * Vector3(l * 0.35, 0.25, 1.0)).normalized())
				u.push_back(Vector2((0.25 + l * 0.245) + 0.5 * lado, 0.995 - 0.86 * k))
				c.push_back(Color(k, fase, 0, 1))
		for j in 8:
			for i in 2:
				var a := i0 + j * 3 + i
				ix.append_array(PackedInt32Array([a, a + 3, a + 1, a + 1, a + 3, a + 4]))


## [abanico de la espalda, plumero de la tiara]
static func plumas() -> Array:
	if _malla_p.is_empty():
		for que in 2:
			var v := PackedVector3Array()
			var n := PackedVector3Array()
			var u := PackedVector2Array()
			var c := PackedColorArray()
			var ix := PackedInt32Array()
			if que == 0:
				for f in 2:
					var m: int = [PLUMAS, 10][f]
					for k in m:
						var w := (float(k) / (m - 1) - 0.5) * 2.0
						var a: float = signf(w + 0.001) * ([0.40, 0.55][f] + absf(w) * [1.40, 1.05][f])
						var b := Basis(Vector3(0, 0, 1), -a) * Basis(Vector3.RIGHT, -0.34 + 0.16 * f - 0.10 * absf(w))
						_pluma(v, n, u, c, ix, Transform3D(b, Vector3(0, 0.06, -0.115 - 0.03 * (1 - f)) * E), E * (0.86 - 0.14 * absf(absf(w) - 0.35)) * [1.0, 0.68][f], E * [0.34, 0.27][f], 0.75, f, fposmod(k * 0.381 + f * 0.5, 1.0))
			else:
				for k in 7:
					var w := (k / 6.0 - 0.5) * 2.0
					_pluma(v, n, u, c, ix, Transform3D(Basis(Vector3(0, 0, 1), -w * 0.62) * Basis(Vector3.RIGHT, 0.10 - 0.10 * absf(w)), Vector3(w * 0.045, 0.115, 0.045 - 0.05 * absf(w)) * E), E * (0.52 - 0.12 * absf(w)), E * 0.21, 0.95, (k + 1) % 2, k * 0.143)
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = v
			a[Mesh.ARRAY_NORMAL] = n
			a[Mesh.ARRAY_TEX_UV] = u
			a[Mesh.ARRAY_COLOR] = c
			a[Mesh.ARRAY_INDEX] = ix
			var me := ArrayMesh.new()
			me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			_malla_p.append(me)
	return _malla_p


## Postura completa. b = tiempo del baile (un paso por unidad), an = cuánto anda (0 en el sitio, 1 zancada), giro del volante
static func postura(b: float, an: float, giro: float, t: float) -> Dictionary:
	var r := {}
	var f := b * PI                              # cada paso, media vuelta
	var com := fposmod(b, 16.0)                  # frase de 16 tiempos
	var pat := 0.0                               # patada alta en el tiempo 15
	var pk := -1.0
	if com > 14.0:
		pk = (com - 14.0) / 2.0
		pat = sin(PI * clampf(pk, 0.0, 1.0))
		pat = pat * pat
	var pi_l := 1.0 if int(b / 16.0) % 2 == 0 else -1.0          # qué pierna sube
	# pies: suben y bajan por turnos; andando, además, van de delante atrás
	var pies := []
	for s: float in [1.0, -1.0]:
		var u := f + (0.0 if s > 0.0 else PI)
		var alza := maxf(0.0, sin(u))
		var p := Vector3(s * 0.060, PIE + alza * lerpf(0.10, 0.15, an), cos(u) * -lerpf(0.05, 0.30, an) + 0.02)
		var punta := alza * 0.55 + maxf(0.0, -cos(u)) * 0.0
		if s == pi_l and pat > 0.0:
			p = p.lerp(Vector3(s * 0.12, 1.28, 0.62), smoothstep(0.0, 1.0, pat))
		elif pat > 0.0:
			p = p.lerp(Vector3(s * 0.03, PIE, -0.02), smoothstep(0.0, 1.0, pat))
		pies.append([p, punta])
	# la cadera carga sobre la pierna que apoya
	var car := cos(f + PI * 0.5)                 # +1 carga en la izquierda
	var car2 := lerpf(car, -pi_l, pat)
	var bajo := 0.028 + 0.018 * absf(cos(f)) + 0.03 * an * absf(cos(f)) - 0.015 * pat
	var ce := Vector3(car2 * 0.050, 0.985 - bajo + 0.005, -0.02 - 0.05 * pat)
	var bc := Basis(Vector3.UP, 0.20 * sin(f) * (0.6 + 0.6 * an) - giro * 0.12) * Basis(Vector3(0, 0, 1), -car2 * 0.13) * Basis(Vector3.RIGHT, 0.10 * pat)
	r["cadera"] = Transform3D(bc, ce)
	# el tronco compensa al revés y ondula
	var ci := ce + bc * Vector3(0, 0.105, 0)
	var bt := Basis(Vector3.UP, -0.24 * sin(f) * (0.6 + 0.5 * an) - giro * 0.2) * Basis(Vector3(0, 0, 1), car2 * 0.115 + 0.03 * sin(t * 0.9)) * Basis(Vector3.RIGHT, -0.05 + 0.035 * sin(f * 2.0) - 0.10 * pat)
	r["torso"] = Transform3D(bt, ci)
	var cu := ci + bt * Vector3(0, 0.63, 0.012)
	r["cabeza"] = Transform3D(Basis(Vector3.UP, 0.32 * sin(t * 0.63) - giro * 0.45) * Basis(Vector3(0, 0, 1), -car2 * 0.09) * Basis(Vector3.RIGHT, 0.02 + 0.03 * sin(f * 2.0 + 0.6)), cu)
	# brazos: de una figura a la siguiente cada cuatro tiempos, con un rizo por el camino
	var fig := int(floor(b / 4.0))
	var q := smoothstep(0.0, 1.0, clampf(fposmod(b, 4.0) / 1.3, 0.0, 1.0))
	for k in 2:
		var s := 1.0 if k == 0 else -1.0
		var n := "i" if k == 0 else "d"
		var a: Array = BRAZOS[BAILE[posmod(fig - 1, BAILE.size())][k]]
		var z: Array = BRAZOS[BAILE[posmod(fig, BAILE.size())][k]]
		var m: Vector3 = (a[0] as Vector3).lerp(z[0], q)
		if m.length() < 0.30:
			m = m.normalized() * 0.30 if m.length() > 0.01 else Vector3(0.3, 0, 0)
		m += Vector3(0.030 * sin(f + k * 1.6), 0.035 * sin(f * 2.0 + k), 0.05 * sin(PI * q))
		var cod: Vector3 = (a[1] as Vector3).lerp(z[1], q)
		var ho := ci + bt * Vector3(s * 0.158, 0.385, -0.014)
		var fin := ho + bt * Vector3(s * m.x, m.y, m.z)
		var x := Fig.brazo(ho, fin, LB, LA, bt * Vector3(s * cod.x, cod.y, cod.z))
		r["brazo_" + n] = x[0]
		var an_: Transform3D = x[1]
		# la palma mira hacia fuera y la muñeca se dobla con el compás
		r["codo_" + n] = an_
		r["ante_" + n] = Transform3D(an_.basis * Basis(Vector3.UP, s * (0.5 + 0.4 * sin(f + k)) + (0.0 if k == 0 else 0.0)), an_.origin)
		var pie: Array = pies[k]
		var ca := ce + bc * Vector3(s * 0.082, -0.020, 0.0)
		var y := Fig.brazo(ca, pie[0], LM, LP, Vector3(s * 0.10, 0.1, 1.0))
		r["muslo_" + n] = y[0]
		r["pierna_" + n] = y[1]
	return r


static func partes(r: Array, mallas: Callable, mat: ShaderMaterial, codigo: String) -> void:
	var p := postura(1.5, 0.0, 0.0, 0.0)
	var mc := material_cuerpo(mat, codigo)
	doblar(mc, p)
	r.append({"id": "cuerpo_v", "m": mallas.call("cuerpo"), "mat": mc, "t": Transform3D()})
	for k: String in ["cadera", "cabeza"]:
		var t: Transform3D = p[k]
		r.append({"id": k, "m": mallas.call(k), "mat": mat, "t": Transform3D(t.basis, t.origin * E)})
	r.append({"id": "plumas", "m": plumas()[0], "mat": material_pluma(), "t": Transform3D(p["cadera"].basis, p["cadera"].origin * E)})
	r.append({"id": "plumero", "m": plumas()[1], "mat": material_pluma(), "t": Transform3D(p["cabeza"].basis, p["cabeza"].origin * E)})


static func mueve(d: RefCounted, v: float, giro: float, dt: float) -> void:
	var va := absf(v)
	# el compás se anima al correr, pero sin pasarse: sigue siendo un baile
	d._giro += dt * (1.9 + minf(va * 0.085, 2.1)) * (1.0 if v > -0.5 else -1.0)
	d._k = lerpf(d._k, clampf(va / 7.0, 0.0, 1.0), minf(1.0, dt * 3.0))
	d._incl = lerpf(d._incl, giro, minf(1.0, dt * 5.0))
	var p := postura(d._giro + 1000.0 * 16.0, d._k, d._incl, d._t)
	var cu: MeshInstance3D = d.p["cuerpo_v"]
	if not cu.has_meta("listo"):
		cu.set_meta("listo", true)
		cu.custom_aabb = AABB(Vector3(-3.2, -0.6, -3.2), Vector3(6.4, 7.6, 6.4))
	doblar(cu.material_override, p)
	for k: String in ["cadera", "cabeza"]:
		var t: Transform3D = p[k]
		(d.p[k] as Node3D).transform = Transform3D(t.basis, t.origin * E)
	(d.p["plumas"] as Node3D).transform = Transform3D((p["cadera"] as Transform3D).basis.slerp((p["torso"] as Transform3D).basis, 0.5), (p["cadera"] as Transform3D).origin * E)
	(d.p["plumero"] as Node3D).transform = Transform3D((p["cabeza"] as Transform3D).basis, (p["cabeza"] as Transform3D).origin * E)
