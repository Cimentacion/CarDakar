extends RefCounted
## El circuito de neón: una pista flotante sobre la ciudad, con rizo, tirabuzón, tubo, salto y canal.
## Toda la carrera se hace en llano (x = lateral, y = altura sobre la pista, z = metros desde la salida, que no para de crecer) y al
## terminar cada paso se dobla sobre el trazado: así sirven la física, las armas, la IA y los golpes de siempre, y nadie se puede salir.
## Trazado, mallas y ciudad: pruebas/circuito/*.py → modelos/neon.res

const VELO := 1.0
static var L := 0.0
static var P: PackedVector3Array
static var T: PackedVector3Array
static var N: PackedVector3Array
static var W: PackedFloat32Array
static var K: PackedFloat32Array
static var cur: PackedFloat32Array
static var alt: PackedFloat32Array
static var col: PackedColorArray
static var pads: Array = []
static var recargas: Array = []
static var huecos: Array = []
static var marc: Dictionary = {}
static var _res: Resource
static var _mats := {}
static var _tex := {}


static func plano() -> void:
	if L > 0.0:
		return
	_res = load("res://modelos/neon.res")
	P = _res.get_meta("P")
	T = _res.get_meta("T")
	N = _res.get_meta("N")
	W = _res.get_meta("W")
	K = _res.get_meta("K")
	cur = _res.get_meta("cur")
	alt = _res.get_meta("h")
	col = _res.get_meta("col")
	pads = _res.get_meta("pads")
	recargas = _res.get_meta("rec")
	huecos = _res.get_meta("huecos")
	marc = _res.get_meta("marc")
	L = float(P.size())


# ------------------------------------------------------------------ del llano a la pista

static func ancho(s: float) -> float:
	return W[int(fposmod(s, L)) % P.size()]


static func alto(s: float) -> float:
	var f := fposmod(s, L)
	var i := int(f) % P.size()
	var j := (i + 1) % P.size()
	var h0 := alt[i]
	var h1 := alt[j]
	return h0 if h1 < h0 - 1.0 else lerpf(h0, h1, f - floorf(f))


static func color(s: float) -> Color:
	var f := fposmod(s, L) / 8.0
	var i := int(f) % col.size()
	return col[i].lerp(col[(i + 1) % col.size()], f - floorf(f))


## Marco de la pista a s metros y x de lado: x = izquierda, y = arriba, z = hacia delante
static func marco(s: float, x := 0.0) -> Transform3D:
	var f := fposmod(s, L)
	var i := int(f)
	var n0 := P.size()
	if i >= n0:
		i = 0
	var j := i + 1
	if j == n0:
		j = 0
	var u := f - floorf(f)
	var p := P[i].lerp(P[j], u)
	var t := T[i].lerp(T[j], u).normalized()
	var n := N[i].lerp(N[j], u)
	n = (n - t * n.dot(t)).normalized()
	var l := n.cross(t)
	var k := lerpf(K[i], K[j], u)
	if k > 0.00001:
		var a := x * k
		var c := cos(a)
		var se := sin(a)
		return Transform3D(Basis(l * c + n * se, n * c - l * se, t), p + l * (se / k) + n * ((1.0 - c) / k))
	return Transform3D(Basis(l, n, t), p + l * x)


## Punto del llano → punto del mundo
static func mundo(p: Vector3) -> Vector3:
	var m := marco(p.z, p.x)
	return m.origin + m.basis.y * p.y


static func dobla(t: Transform3D) -> Transform3D:
	var m := marco(t.origin.z, t.origin.x)
	return Transform3D(m.basis * t.basis, m.origin + m.basis.y * t.origin.y)


# ------------------------------------------------------------------ materiales

const CAB := "shader_type spatial;
render_mode unshaded, shadows_disabled%s;
"
# el firme: paneles brillantes que reflejan el cielo y los cantos de neón
const FIRME := """
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cielo : source_color, repeat_enable, filter_linear_mipmap;
varying vec3 vw;
varying vec3 nw;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vw = w - CAMERA_POSITION_WORLD;
	nw = NORMAL;
}
void fragment() {
	vec4 t = texture(tex, UV / 12.0);
	vec3 neon = COLOR.rgb;
	float u = abs(UV2.x);
	float ab = UV2.y;
	float m = u * abs(UV.x / max(abs(UV2.x), 0.02)) ;
	float borde = max(abs(UV.x / max(abs(UV2.x), 0.02)) - abs(UV.x), 0.0);      // metros hasta el canto
	vec3 v = normalize(vw);
	vec3 n = normalize(nw);
	float f = pow(1.0 - clamp(dot(-v, n), 0.0, 1.0), 3.0);
	vec3 r = reflect(v, normalize(n + (t.rgb - 0.45) * 0.10));
	vec2 q = vec2(atan(r.x, r.z) / 6.2832 + 0.5, clamp((1.0 - r.y) / 1.35, 0.0, 1.0));
	vec3 refl = textureLod(cielo, q, 3.0).rgb;
	vec3 base = t.rgb * mix(vec3(0.62, 0.58, 0.86), neon, 0.18);
	// la luz de los cantos cae sobre la pista
	base += t.rgb * neon * (exp(-borde * 0.42) * 0.85 * ab + 0.07);
	base = mix(base, refl * 1.15 + neon * exp(-borde * 0.3) * 0.5 * ab, clamp(0.10 + f * 0.62, 0.0, 0.7) * (0.55 + t.r * 0.6));
	// rayas: dos continuas junto al canto y una discontinua en el centro
	float w = fwidth(UV.x) * 0.7 + 0.01;
	float ray = (1.0 - smoothstep(0.10, 0.10 + w, abs(borde - 1.5))) * ab;
	float cen = (1.0 - smoothstep(0.13, 0.13 + w, abs(UV.x))) * step(0.5, fract(UV.y / 14.0)) * ab;
	// barra de luz que recorre la pista cada 88 metros
	float pulso = pow(fract(UV.y / 88.0 - TIME * 0.9), 14.0);
	vec3 luz = neon * (ray * (0.9 + pulso * 2.5) + t.a * (0.35 + pulso * 1.6)) + mix(vec3(1.0), neon, 0.35) * cen * 0.75;
	ALBEDO = base + luz;
}
"""
const CASCO := """
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap;
void fragment() {
	vec4 t = texture(tex, UV);
	float em = 1.0 - COLOR.a;
	vec3 c = t.rgb * COLOR.rgb * 0.95 + COLOR.rgb * t.a * 1.1;
	// alfa 0 = tubo de neón: blanco por dentro
	ALBEDO = mix(c, COLOR.rgb * 1.25 + vec3(0.28), em);
}
"""
const MURO := """
void fragment() {
	float y = UV.y;
	float g = fract(UV.x * 0.5 + y * 0.5);
	float h = fract(UV.x * 0.5 - y * 0.5);
	float red = max(smoothstep(0.90, 0.98, g), smoothstep(0.90, 0.98, h));
	float olas = 0.5 + 0.5 * sin(UV.x * 0.8 - TIME * 9.0);
	float a = (0.10 + red * 0.34 + 0.10 * olas) * (1.0 - y * 0.75) + smoothstep(0.90, 0.97, y) * 0.75;
	ALBEDO = COLOR.rgb * a * COLOR.a * 0.95;
}
"""
const PUENTE := """
void fragment() {
	vec2 g = abs(fract(UV / 3.0) - 0.5);
	float l = smoothstep(0.455, 0.49, max(g.x, g.y));
	float olas = pow(fract(UV.y / 40.0 - TIME * 1.6), 5.0);
	float canto = smoothstep(0.93, 0.98, abs(UV2.x));
	ALBEDO = COLOR.rgb * (0.07 + l * 0.55 + olas * 0.35 + canto) * 0.9;
}
"""
const IMPULSO := """
void fragment() {
	float x = abs(UV.x - 0.5) * 2.0;
	float f = fract(UV.y * 1.15 + x * 0.42 - TIME * 2.6);
	float w = fwidth(UV.y) * 1.2 + 0.03;
	float fl = smoothstep(0.0, w, f) * (1.0 - smoothstep(0.46, 0.46 + w, f));
	float marco = smoothstep(0.90, 0.95, x);
	vec3 c = mix(vec3(1.0, 0.25, 0.05), vec3(1.0, 0.86, 0.25), 1.0 - x);
	ALBEDO = c * (0.16 + fl * 1.25) + vec3(1.0, 0.6, 0.2) * marco;
}
"""
const RECARGA := """
void fragment() {
	float x = abs(UV.x - 0.5) * 2.0;
	float f = sin(UV.y * 6.0 - TIME * 10.0) * 0.5 + 0.5;
	float r = smoothstep(0.90, 0.95, x);
	float p = smoothstep(0.75, 0.95, abs(fract(UV.y * 2.0) - 0.5) * 2.0);
	vec3 c = mix(vec3(0.15, 1.0, 0.55), vec3(1.0, 0.35, 0.85), smoothstep(0.2, 0.9, f));
	ALBEDO = c * (0.22 + 0.45 * f + 0.4 * p) * (1.0 - r * 0.4) + vec3(0.75, 1.0, 0.85) * r;
}
"""
const LETRERO := """
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
void fragment() {
	vec3 t = texture(tex, UV).rgb;
	ALBEDO = t * COLOR.rgb;
}
"""
const FACHADA := """
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap;
uniform float suelo = -330.0;
varying vec3 tinte;
varying float yw;
varying float lu;
void vertex() {
	vec3 e = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	UV = UV * vec2((e.x + e.z) * 0.5, e.y) / vec2(64.0, 96.0) + INSTANCE_CUSTOM.xy * 7.0;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	yw = w.y;
	vec3 n = normalize((MODEL_MATRIX * vec4(NORMAL / max(e * e, vec3(0.01)), 0.0)).xyz);
	lu = 0.55 + 0.45 * dot(n, normalize(vec3(0.8, 0.25, -0.55)));
	float h = INSTANCE_CUSTOM.x;
	tinte = mix(mix(vec3(0.15, 0.85, 1.0), vec3(1.0, 0.25, 0.75), step(0.33, h)), vec3(1.0, 0.6, 0.2), step(0.7, h));
}
void fragment() {
	vec4 t = texture(tex, UV);
	float em = 1.0 - COLOR.a;
	vec3 fac = t.rgb * (1.0 - t.a) * (0.7 + 1.5 * lu) * COLOR.rgb + vec3(0.10, 0.045, 0.13) * lu;
	vec3 c = fac + t.rgb * t.a * 1.25;
	c = mix(c, tinte * 1.3 + 0.15, step(0.9, em));
	// abajo se pierde en el resplandor de la calle
	float b = smoothstep(120.0, suelo, yw);
	c = mix(c, vec3(0.62, 0.20, 0.46), b * b * 0.85);
	ALBEDO = c;
}
"""
const TRAFICO := """
void vertex() {
	float l = INSTANCE_CUSTOM.x;
	float d = mod(INSTANCE_CUSTOM.y * l + TIME * INSTANCE_CUSTOM.z, l) - l * 0.5;
	VERTEX.z += d;
}
void fragment() {
	ALBEDO = COLOR.rgb * 1.3;
}
"""
const SUELO := """
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap;
varying vec2 q;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	q = w.xz / 400.0;
}
void fragment() {
	float l = length(VERTEX);
	ALBEDO = mix(mix(texture(tex, q).rgb * 1.4, vec3(0.42, 0.14, 0.36), 0.35), vec3(0.42, 0.15, 0.44), smoothstep(700.0, 3200.0, l));
}
"""
const CIELO := """
shader_type sky;
render_mode use_debanding;
uniform sampler2D tex : source_color, repeat_enable, filter_linear;
void sky() {
	vec3 d = EYEDIR;
	vec2 q = vec2(atan(d.x, d.z) / 6.2832 + 0.5, clamp((1.0 - asin(clamp(d.y, -1.0, 1.0)) / 1.5708) / 1.35, 0.002, 0.998));
	COLOR = textureLod(tex, q, 0.0).rgb;
}
"""


static func _t(nom: String) -> Texture2D:
	if not _tex.has(nom):
		_tex[nom] = Datos.tex("res://texturas/%s" % nom)
	return _tex[nom]


static func material(nom: String) -> Material:
	if _mats.has(nom):
		return _mats[nom]
	var cod: String = {"firme": FIRME, "casco": CASCO, "muro": MURO, "puente": PUENTE, "impulso": IMPULSO, "recarga": RECARGA, "letrero": LETRERO, "fachada": FACHADA, "trafico": TRAFICO, "suelo": SUELO}[nom]
	var modo: String = {"muro": ", blend_add, cull_disabled, depth_draw_never, fog_disabled", "puente": ", blend_add, cull_disabled, depth_draw_never, fog_disabled", "trafico": ", fog_disabled", "suelo": ", fog_disabled"}.get(nom, "")
	var s := Shader.new()
	s.code = CAB % modo + cod
	var m := ShaderMaterial.new()
	m.shader = Datos.cache_shader(s)
	var arch: String = {"firme": "neon_firme.png", "casco": "neon_casco.png", "letrero": "neon_letreros.png", "fachada": "neon_fachada.png", "suelo": "neon_calles.png"}.get(nom, "")
	if arch != "":
		m.set_shader_parameter("tex", _t(arch))
	if nom == "firme":
		m.set_shader_parameter("cielo", _t("neon_cielo.jpg"))
	_mats[nom] = m
	return m


## Resplandor en el suelo, debajo del coche
static func halo() -> ShaderMaterial:
	var s := Shader.new()
	s.code = CAB % ", blend_add, cull_disabled, depth_draw_never, fog_disabled" + """
void fragment() {
	vec2 q = abs(UV - 0.5) * 2.0;
	float d = length(max(q - vec2(0.42, 0.66), 0.0)) / 0.36;
	float a = pow(clamp(1.0 - d, 0.0, 1.0), 1.7);
	ALBEDO = COLOR.rgb * a;
}
"""
	var m := ShaderMaterial.new()
	m.shader = Datos.cache_shader(s)
	return m


static func cielo() -> ShaderMaterial:
	var s := Shader.new()
	s.code = CIELO
	var m := ShaderMaterial.new()
	m.shader = Datos.cache_shader(s)
	m.set_shader_parameter("tex", _t("neon_cielo.jpg"))
	return m


# ------------------------------------------------------------------ montar

## Pone la pista y la ciudad dentro de "raiz"
static func montar(raiz: Node3D, baja := false) -> void:
	plano()
	var torres_m := {}
	for q: Array in _res.get_meta("mallas"):
		await Datos.respira("neón")
		var m: ArrayMesh = q[2]
		for s in m.get_surface_count():
			m.surface_set_material(s, material(m.surface_get_name(s)))
		if str(q[0]).begins_with("torre"):
			torres_m[int(str(q[0]).substr(5))] = m
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if q[0] == "pista":
			mi.visibility_range_end = 1500.0 if baja else 2400.0
		raiz.add_child(mi)
	var ts: Array = _res.get_meta("torres")
	for k in ts.size():
		await Datos.respira("neón")
		var f: PackedFloat32Array = ts[k]
		var n := f.size() / 9
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.use_colors = true
		mm.mesh = torres_m[k]
		mm.instance_count = n
		for i in n:
			var o := i * 9
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, f[o + 3]) * Basis.from_scale(Vector3(f[o + 4], f[o + 5], f[o + 6])), Vector3(f[o], f[o + 1], f[o + 2])))
			mm.set_instance_custom_data(i, Color(f[o + 7], f[o + 8], 0, 0))
			mm.set_instance_color(i, Color.WHITE)
		_grupo(raiz, mm)
	# calles de abajo
	var su := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(14000, 14000)
	su.mesh = pl
	su.material_override = material("suelo")
	su.position = Vector3(1200, -330, 300)
	su.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(su)
	# coches voladores en sus carriles
	var ca: Array = _res.get_meta("trafico")
	var por := 14 if baja else 30
	var mt := MultiMesh.new()
	mt.transform_format = MultiMesh.TRANSFORM_3D
	mt.use_custom_data = true
	mt.use_colors = true
	var cj := BoxMesh.new()
	cj.size = Vector3(1.6, 1.0, 7.0)
	mt.mesh = cj
	mt.instance_count = ca.size() * por * 2
	var r := RandomNumberGenerator.new()
	r.seed = 3
	var c2 := [Color(1.0, 0.95, 0.8), Color(1.0, 0.18, 0.12)]
	for i in ca.size():
		await Datos.respira("neón")
		var q: PackedFloat32Array = ca[i]
		for l in 2:
			for j in por:
				var b := Basis(Vector3.UP, q[3])
				mt.set_instance_transform(i * por * 2 + l * por + j, Transform3D(b, Vector3(q[0], q[1], q[2]) + b * Vector3((l * 2 - 1) * 5.0, r.randf_range(-2.0, 2.0), 0)))
				mt.set_instance_custom_data(i * por * 2 + l * por + j, Color(q[4], (j + r.randf()) / por, q[5] * (l * 2 - 1), 0))
				mt.set_instance_color(i * por * 2 + l * por + j, c2[l])
	_grupo(raiz, mt).material_override = material("trafico")


static func _grupo(raiz: Node3D, mm: MultiMesh) -> MultiMeshInstance3D:
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-4000, -400, -4000), Vector3(9000, 1200, 9000))
	raiz.add_child(mi)
	return mi
