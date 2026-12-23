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


static var _finos := {}
## Lo mismo, pero con la cara y los bordados pintados en cada píxel según el punto de la escultura: nítido aunque la malla sea ligera.
## que = "virgen" · "manto" · "sumo" · "cerdo"
static func fino(que: String) -> ShaderMaterial:
	if _finos.has(que):
		return _finos[que]
	var sh := Shader.new()
	var luz := """	ROUGHNESS = mix(0.95, 0.28, br);
	METALLIC = smoothstep(0.75, 0.95, br) * 0.45;
	SPECULAR = 0.25 + 0.35 * br;
	RIM = 0.3 * (1.0 - smoothstep(0.75, 0.95, br));
	RIM_TINT = 0.6;
"""
	var base := """
shader_type spatial;
render_mode cull_disabled;
varying vec3 lp;
vec3 lin(vec3 c) { return pow(c, vec3(2.2)); }
float el(vec2 p, vec2 r) { return length(p / r); }
float seg(vec2 p, vec2 a, vec2 b) { vec2 q = b - a; return length(p - a - q * clamp(dot(p - a, q) / dot(q, q), 0.0, 1.0)); }
float hay(float d, float r) { float w = max(fwidth(d), 1e-5); return 1.0 - smoothstep(r - w, r + w, d); }
// hojarasca barroca: volutas que se enroscan a un lado y a otro, con sus bolitas
float roleo(vec2 u) {
	vec2 c = floor(u);
	vec2 q = fract(u) - 0.5;
	float s = mod(c.x + c.y, 2.0) < 0.5 ? 1.0 : -1.0;
	q.x *= s;
	float r = length(q) + 0.001;
	float a = atan(q.y, q.x) / 6.28318;
	float f = abs(fract(log(r) * 0.62 + a) - 0.5);
	float d = f * r * 2.4;
	float o = hay(d, 0.040 + 0.05 * r) * step(r, 0.56);
	vec2 g = abs(fract(u + 0.5) - 0.5);
	return max(o, max(hay(length(g), 0.085), hay(length(q), 0.045)));
}
void vertex() { lp = VERTEX; }
"""
	var cab := """
vec3 mira(vec3 p) { vec3 q = p - vec3(0.0, 1.5, 0.01); float s = sin(0.16); float k = cos(0.16); return vec3(q.x, q.y * k + q.z * s, -q.y * s + q.z * k) + vec3(0.0, 1.5, 0.01); }
"""
	var cuerpo := ""
	match que:
		"virgen":
			cuerpo = cab + """
void fragment() {
	vec3 q = mira(lp);
	float a = atan(lp.x, lp.z);
	vec3 oro = vec3(0.96, 0.74, 0.30);
	vec3 c = vec3(0.94, 0.91, 0.83);
	float br = 0.05;
	float bo = roleo(vec2(a * 2.6 + 0.5, lp.y * 5.2)) * step(lp.y, 1.02);
	bo = max(bo, step(lp.y, 0.045));
	bo = max(bo, step(abs(lp.y - 1.03), 0.012) * step(length(lp.xz), 0.2));
	// pechera de encaje y fajín
	float en = max(hay(abs(fract((lp.x + lp.y) * 34.0) - 0.5), 0.13), hay(abs(fract((lp.x - lp.y) * 34.0) - 0.5), 0.13)) * step(1.17, lp.y) * step(lp.y, 1.475) * step(abs(lp.x), 0.125) * step(0.02, lp.z);
	c = mix(c, vec3(0.80, 0.75, 0.63), en * 0.8);
	c = mix(c, vec3(0.50, 0.06, 0.10), step(abs(lp.y - 1.10), 0.045) * step(length(lp.xz), 0.18));
	c = mix(c, oro, bo);
	br = mix(br, 0.95, bo);
	float piel = step(1.478, q.y) * step(-0.03, q.z);
	float mano = step(length((lp - vec3(0.0, 1.165, 0.318)) / vec3(1.15, 0.95, 1.0)), 0.060) * step(0.283, lp.z);
	c = mix(c, vec3(0.95, 0.79, 0.70), max(piel, mano));
	br = mix(br, 0.3, max(piel, mano));
	if (piel > 0.5 && q.z > 0.06) {
		vec2 f = vec2(abs(q.x), q.y);
		c = mix(c, vec3(0.90, 0.52, 0.47), 0.5 * exp(-dot(f - vec2(0.038, 1.572), f - vec2(0.038, 1.572)) / 0.00022));
		c = mix(c, vec3(0.80, 0.55, 0.48), 0.45 * exp(-pow(el(f - vec2(0.027, 1.606), vec2(0.021, 0.012)), 2.0)));
		vec2 e = f - vec2(0.0275, 1.6005);
		float ojo = hay(max(length(e - vec2(0.0, -0.0105)) - 0.0185, length(e - vec2(0.0, 0.0125)) - 0.0185), 0.0);
		c = mix(c, vec3(0.95, 0.93, 0.90), ojo);
		c = mix(c, vec3(0.27, 0.15, 0.08), ojo * hay(length(e - vec2(-0.0005, 0.0005)), 0.0072));
		c = mix(c, vec3(0.03, 0.02, 0.02), ojo * hay(length(e - vec2(-0.0005, 0.0005)), 0.0036));
		c = mix(c, vec3(1.0), ojo * hay(length(vec2(q.x, q.y) - vec2(sign(q.x) * 0.0275 + 0.003, 1.6035)), 0.0017));
		br = mix(br, 0.8, ojo);
		float par = hay(abs(length(e - vec2(0.0, -0.0105)) - 0.0187), 0.0013) * step(-0.002, e.y);
		c = mix(c, vec3(0.16, 0.09, 0.06), par);
		// cejas de pena: la parte de dentro más alta
		c = mix(c, vec3(0.33, 0.21, 0.14), hay(min(seg(f, vec2(0.0135, 1.6285), vec2(0.028, 1.6285)), seg(f, vec2(0.028, 1.6285), vec2(0.044, 1.6195))), 0.0021));
		// labios
		vec2 b = vec2(f.x, q.y - 1.552);
		c = mix(c, vec3(0.74, 0.29, 0.28), hay(length(b / vec2(0.0165, 0.0058 + 0.0016 * cos(f.x * 420.0))), 1.0));
		c = mix(c, vec3(0.42, 0.12, 0.13), hay(abs(b.y - 0.0003 + 6.0 * f.x * f.x), 0.0008) * step(f.x, 0.0155));
		// lágrimas
		float la = hay(el(f - vec2(0.033, 1.578), vec2(0.0024, 0.0042)), 1.0) + hay(el(f - vec2(0.038, 1.560), vec2(0.0024, 0.0042)), 1.0) + hay(el(f - vec2(0.022, 1.582), vec2(0.0020, 0.0036)), 1.0);
		c = mix(c, vec3(0.93, 0.98, 1.0), min(la, 1.0) * 0.9);
		br = mix(br, 1.0, min(la, 1.0));
	}
	float pa = step(0.325, lp.z) * step(lp.y, 1.128) * step(0.88, lp.y) * step(abs(lp.x + 0.02), 0.14);
	c = mix(c, vec3(0.99, 0.985, 0.96), pa);
	br = mix(br, 0.0, pa);
	ALBEDO = lin(c);
""" + luz + "}\n"
		"manto":
			cuerpo = cab + """
void fragment() {
	vec3 oro = vec3(0.96, 0.74, 0.30);
	float t = 1.0 - clamp(lp.y, 0.0, 1.75) / 1.75;
	float a = atan(lp.x, lp.z);
	vec3 c = vec3(0.10, 0.22, 0.40);
	vec3 q = mira(lp);
	float cola = clamp(-lp.z, 0.0, 1.4);
	// hacia arriba, volutas más pequeñas y luego estrellas
	float ro = roleo(vec2(a * 3.2 + 0.5, (lp.y - 0.10) * 4.4)) * step(0.10, lp.y) * step(lp.y, 0.80);
	vec2 e = vec2(a * 4.5, lp.y * 7.0);
	e.x += 0.5 * mod(floor(e.y), 2.0);
	vec2 g = fract(e) - 0.5;
	float es = hay(length(g) * (1.0 + 0.45 * cos(atan(g.y, g.x) * 8.0)), 0.17) * step(0.84, lp.y) * step(lp.y, 1.52);
	float ab = abs(a) - (0.62 + 0.30 * t);
	float gal = max(step(lp.y, 0.075), step(ab * length(lp.xz), 0.045) * step(lp.y, 1.45));
	gal = max(gal, step(abs(lp.y - 0.815), 0.012));
	gal = max(gal, step(abs(q.z - 0.050), 0.016) * step(1.47, lp.y));
	float o = max(max(ro, es), gal);
	c = mix(c, oro, o);
	float br = mix(0.12, 0.95, o);
	if (!FRONT_FACING && lp.y < 1.45) {
		c = vec3(0.90, 0.87, 0.80);
		br = 0.05;
	}
	ALBEDO = lin(c);
""" + luz + "}\n"
		"sumo":
			cuerpo = """
void fragment() {
	vec3 c = COLOR.rgb;
	float br = 0.2;
	if (lp.z > 0.04) {
		vec2 f = vec2(abs(lp.x), lp.y);
		vec2 e = f - vec2(0.041, 0.1765);
		float ojo = hay(max(length(e - vec2(0.0, -0.016)) - 0.0245, length(e - vec2(0.0, 0.019)) - 0.0245), 0.0);
		c = mix(c, vec3(0.96, 0.94, 0.91), ojo);
		c = mix(c, vec3(0.05, 0.03, 0.03), ojo * hay(length(e - vec2(-0.004, 0.001)), 0.0082));
		c = mix(c, vec3(0.05, 0.035, 0.03), hay(abs(length(e - vec2(0.0, -0.016)) - 0.025), 0.0021) * step(-0.002, e.y));
		c = mix(c, vec3(0.05, 0.04, 0.045), hay(seg(f, vec2(0.017, 0.2015), vec2(0.066, 0.2235)) - 0.004 * smoothstep(0.066, 0.017, f.x), 0.0052));
		c = mix(c, vec3(0.90, 0.45, 0.38), 0.55 * exp(-dot(f - vec2(0.080, 0.128), f - vec2(0.080, 0.128)) / 0.0007));
		c = mix(c, vec3(0.70, 0.32, 0.29), hay(el(vec2(f.x, lp.y - 0.0995), vec2(0.032, 0.0105)), 1.0) * step(0.1, lp.z));
		c = mix(c, vec3(0.25, 0.08, 0.08), hay(abs(lp.y - 0.0995 + 3.0 * f.x * f.x), 0.0018) * step(f.x, 0.030) * step(0.1, lp.z));
		c = mix(c, vec3(0.62, 0.36, 0.28), hay(seg(f, vec2(0.004, 0.2005), vec2(0.006, 0.218)), 0.0014) * 0.8);
		br = mix(br, 0.7, ojo);
	}
	ALBEDO = lin(c * COLOR.a / max(COLOR.a, 0.001));
""" + luz + "}\n"
		"capirote":
			cuerpo = """
void fragment() {
	vec3 c = COLOR.rgb;
	if (lp.z > 0.04) {
		c = mix(c, vec3(0.02), hay(el(vec2(abs(lp.x), lp.y) - vec2(0.040, 1.622), vec2(0.021, 0.014)), 1.0));
	}
	float br = 0.12;
	ALBEDO = lin(c);
""" + luz + "}\n"
		"cerdo":
			cuerpo = """
void fragment() {
	vec3 c = COLOR.rgb;
	float br = 0.22;
	vec2 f = vec2(abs(lp.x), lp.y);
	if (lp.z > 0.335) {
		c = mix(c, vec3(0.28, 0.10, 0.11), hay(el(f - vec2(0.031, -0.048), vec2(0.0165, 0.025)), 1.0));
	}
	vec3 o = vec3(f.x, lp.yz) - vec3(0.086, 0.0575, 0.197);
	float ojo = hay(length(o), 0.0205);
	c = mix(c, vec3(0.035, 0.025, 0.025), ojo);
	c = mix(c, vec3(1.0), hay(length(o - vec3(-0.004, 0.0085, 0.0165)), 0.0065));
	br = mix(br, 1.0, ojo);
	ALBEDO = lin(c);
""" + luz + "}\n"
	sh.code = base + cuerpo
	var m := ShaderMaterial.new()
	m.shader = sh
	_finos[que] = m
	return m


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
