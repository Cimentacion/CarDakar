extends RefCounted
## Los camioncitos a tinta y acuarela: luz en dos tonos planos, la sombra en gris azulado y rota a rayitas de plumilla, el color apagado
## y subido hacia el papel, y el perfil a tinta con el pulso de la mano. Todo sale del modelo (las líneas de dentro ya van pintadas), así que
## en el móvil cuesta como un material normal.

const PIEL := """
shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled;
uniform sampler2D color : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relieve : hint_default_white, filter_linear_mipmap, repeat_disable;
uniform vec3 esc = vec3(1.0);
uniform float gris = 0.92;
uniform float trama = 15.0;          // rayas de plumilla por metro (dentro de la cabina, más finas)
uniform float fuerza = 1.0;
uniform float dentro = 1.0;
uniform float ambiente = 0.46;          // lo clara que es la sombra y lo que suma el sol: los pone la carrera (luz)
uniform float sol = 0.42;
varying mat3 giro;
varying vec3 op;
varying vec3 nv;
varying float raya;
varying float ao_;
void vertex() {
	mat3 m = mat3(MODEL_MATRIX);
	giro = mat3(m[0] / dot(m[0], m[0]) * esc.x, m[1] / dot(m[1], m[1]) * esc.y, m[2] / dot(m[2], m[2]) * esc.z);
	op = VERTEX;
}
void fragment() {
	vec4 t = texture(color, UV);
	vec4 r = texture(relieve, UV);
	vec3 a = t.rgb;
	ao_ = r.a;
	vec3 no = r.rgb * 2.0 - 1.0;
	if (COLOR.a > 0.01) {
		a = pow(COLOR.rgb, vec3(2.2));
		ao_ = 1.0;
		nv = NORMAL;
	} else {
		a *= COLOR.rgb;
		nv = normalize((VIEW_MATRIX * vec4(giro * no, 0.0)).xyz);
	}
	float l = dot(a, vec3(0.2126, 0.7152, 0.0722));
	a = mix(vec3(l), a, gris);
	// plumilla: rayas al bies que no se mueven con la cámara; de lejos se funden
	float q = (op.x * 0.75 + op.z * 0.75 + op.y * 1.15) * trama + sin(op.y * 5.0 + op.x * 3.0) * 0.35;
	float w = fwidth(q);
	float s = abs(fract(q) - 0.5) * 2.0;
	raya = mix(clamp(s + 0.35 * sin(floor(q) * 12.9 + op.y * 2.0), 0.0, 1.0), 0.5, smoothstep(0.35, 0.9, w));
	float hondo = smoothstep(0.62, 0.30, ao_);
	float tr = smoothstep(raya - 0.16, raya + 0.16, hondo * 0.62) * smoothstep(0.02, 0.10, l);
	a = mix(a, a * vec3(0.30, 0.31, 0.37), tr * 0.60 * fuerza);
	a *= mix(vec3(0.60, 0.62, 0.70), vec3(1.0), smoothstep(0.24, 0.52, ao_));
	ALBEDO = a;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	// la sombra es un solo tono, gris azulado, sin los degradados del cielo
	EMISSION = a * vec3(0.93, 0.945, 0.98) * ambiente * dentro;
	NORMAL = nv;
}
void light() {
	float d = dot(nv, LIGHT);
	if (LIGHT_IS_DIRECTIONAL) {
		float b = smoothstep(raya * 0.13 * fuerza - 0.02, raya * 0.13 * fuerza + 0.03, d);          // el paso a la sombra, roto a rayas
		vec3 lc = LIGHT_COLOR / PI;
		lc = mix(vec3(dot(lc, vec3(0.30, 0.59, 0.11))) * vec3(1.04, 1.0, 0.92), lc, 0.30);          // luz de papel: solo un poco del color del sol
		DIFFUSE_LIGHT += b * smoothstep(0.25, 0.65, ATTENUATION) * lc * sol * (0.94 + 0.12 * step(0.62, d));
	} else {
		DIFFUSE_LIGHT += smoothstep(0.0, 0.25, d) * ATTENUATION * LIGHT_COLOR / PI * 0.42;
	}
}
"""
## El perfil: la malla dada la vuelta y un pelo más gorda; el grosor va con la pantalla y tiembla como a mano
const TINTA := """
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
uniform float gordo = 1.0;
void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float d = length(p - CAMERA_POSITION_WORLD);
	float t = sin(VERTEX.x * 9.0 + VERTEX.z * 6.0) * sin(VERTEX.y * 11.0 + VERTEX.z * 3.0) * 0.5 + 0.5;
	float g = clamp(d * 0.0019 / PROJECTION_MATRIX[1][1] * 2.6, 0.002, 0.040) * (0.6 + 1.3 * t) * gordo;
	mat3 m = mat3(MODEL_MATRIX);
	VERTEX += NORMAL * g / max(length(m[1]), 0.001) * smoothstep(0.7, 1.8, d);
}
void fragment() {
	ALBEDO = vec3(0.018, 0.014, 0.017);
}
"""
const VIDRIO := """
shader_type spatial;
render_mode cull_disabled, shadows_disabled, specular_disabled, depth_draw_never, ambient_light_disabled;
uniform float ambiente = 0.46;
uniform float sol = 0.42;
varying vec3 op;
varying float cerca;
void vertex() {
	op = VERTEX;
	cerca = smoothstep(1.7, 3.0, length((MODEL_MATRIX * vec4(0.0, 1.5, 0.9, 1.0)).xyz - CAMERA_POSITION_WORLD));
}
void fragment() {
	float q = op.y * 0.95 - (op.x + op.z * 0.6) * 0.85;
	float o = sin(op.y * 7.0 + op.x * 3.0) * 0.012;
	float a = smoothstep(0.012, 0.0, abs(q + o - 1.02) - 0.055) + smoothstep(0.010, 0.0, abs(q + o - 1.17) - 0.020) + smoothstep(0.012, 0.0, abs(q - o - 1.92) - 0.040);
	a = clamp(a, 0.0, 1.0) * mix(0.10, 0.62, cerca);
	vec3 c = mix(vec3(0.40, 0.53, 0.58), vec3(0.92, 0.95, 0.93), a);
	ALBEDO = vec3(0.0);
	EMISSION = c * (ambiente + sol * 0.9) * 0.95;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	ALPHA = clamp(mix(0.03, 0.27, cerca) + a, 0.0, 1.0);
}
"""
## Las grietas del parabrisas, según los golpes que lleve (roto, 0 a 1): van saliendo desde el primer impacto
const GRIETA := """
shader_type spatial;
render_mode cull_disabled, shadows_disabled, unshaded, depth_draw_never;
uniform sampler2D dibujo : filter_linear_mipmap, repeat_disable;
uniform float roto = 0.0;
uniform float claro = 0.9;
varying vec3 op;
void vertex() {
	op = VERTEX;
}
void fragment() {
	vec2 q = vec2(0.5 - op.x / 1.56, 1.0 - (op.y - 1.33) / 0.84);
	float g = texture(dibujo, q).r;
	float a = smoothstep(1.02 - roto, 1.10 - roto, g + 0.04) * smoothstep(0.04, 0.16, g);
	ALBEDO = vec3(0.95, 0.97, 0.98) * claro;
	ALPHA = a * 0.9;
}
"""
static var _sh := {}
static var _luz := Vector2(0.58, 0.42)
static var _mats := {}


static func _shader(q: String) -> Shader:
	if not _sh.has(q):
		var s := Shader.new()
		s.code = {"piel": PIEL, "tinta": TINTA, "vidrio": VIDRIO, "grieta": GRIETA}[q]
		_sh[q] = Datos.cache_shader(s)
	return _sh[q]


static func tinta() -> ShaderMaterial:
	if not _mats.has("tinta"):
		var m := ShaderMaterial.new()
		m.shader = _shader("tinta")
		_mats["tinta"] = m
	return _mats["tinta"]


static func material(nom: String, esc := Vector3.ONE, perfil := true) -> Material:
	var k := nom + str(esc) + str(perfil)
	if not _mats.has(k):
		var m := ShaderMaterial.new()
		m.shader = _shader("piel")
		m.set_shader_parameter("color", Datos.tex("res://texturas/r_%s_c.png" % nom))
		m.set_shader_parameter("relieve", Datos.tex("res://texturas/r_%s_n.png" % nom))
		m.set_shader_parameter("esc", esc)
		m.set_shader_parameter("ambiente", _luz.x)
		m.set_shader_parameter("sol", _luz.y)
		if nom.begins_with("cabina"):
			m.set_shader_parameter("trama", 44.0)
			m.set_shader_parameter("fuerza", 0.45)
			m.set_shader_parameter("gris", 1.0)
			m.set_shader_parameter("dentro", 1.22)
		if perfil and not Datos.compatible:
			m.next_pass = tinta()
		_mats[k] = m
	return _mats[k]


static func vidrio() -> Material:
	if not _mats.has("vidrio"):
		var m := ShaderMaterial.new()
		m.shader = _shader("vidrio")
		m.set_shader_parameter("ambiente", _luz.x)
		m.set_shader_parameter("sol", _luz.y)
		_mats["vidrio"] = m
	return _mats["vidrio"]


static func de(nom: String, k: String) -> Material:
	return vidrio() if k.begins_with("cristal") else material(nom, Vector3.ONE, k in ["caja", "cama", "cuerpo", "cabeza", "rueda", "_lejos"])


## Lo claro que está el sitio: la sombra y el sol suman siempre casi lo mismo, así el dibujo no se quema de día ni se apaga en una cueva
static func luz(e: Environment, s: DirectionalLight3D) -> void:
	var a := 0.0
	var es := s.light_energy if s != null and s.visible else 0.0
	if e.ambient_light_source == Environment.AMBIENT_SOURCE_COLOR:
		a = e.ambient_light_color.srgb_to_linear().get_luminance() * e.ambient_light_energy
	else:
		a = 0.10 + 0.40 * minf(1.0, es)
	a = clampf(a * 1.75, 0.17, 0.66)
	pon_luz(Vector2(a, clampf((1.04 - a) / maxf(es, 0.6), 0.2, 0.9)))


static func pon_luz(v: Vector2) -> void:
	if v.distance_squared_to(_luz) < 0.0002:
		return
	_luz = v
	for k: String in _mats:
		if k != "tinta":
			(_mats[k] as ShaderMaterial).set_shader_parameter("ambiente", v.x)
			(_mats[k] as ShaderMaterial).set_shader_parameter("sol", v.y)


static func grietas() -> ShaderMaterial:
	var g := ShaderMaterial.new()
	g.shader = _shader("grieta")
	g.set_shader_parameter("dibujo", Datos.tex("res://texturas/r_grietas.png"))
	return g


static func testigo(c: Color) -> StandardMaterial3D:
	var k := "luz_" + c.to_html()
	if not _otros.has(k):
		var t := StandardMaterial3D.new()
		t.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		t.albedo_color = c
		_otros[k] = t
	return _otros[k]


## Los camioncitos de frente, para el retrovisor
static func reflejo(i: int) -> StandardMaterial3D:
	var k := "reflejo_%d" % i
	if not _otros.has(k):
		var t := StandardMaterial3D.new()
		t.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		t.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		t.cull_mode = BaseMaterial3D.CULL_DISABLED
		t.albedo_texture = Datos.tex("res://texturas/r_trio_frente.png")
		t.uv1_scale = Vector3(1.0 / 3.0, 1, 1)
		t.uv1_offset = Vector3(i / 3.0, 0, 0)
		_otros[k] = t
	var l := clampf(_luz.x + _luz.y * 0.9, 0.30, 1.0)
	(_otros[k] as StandardMaterial3D).albedo_color = Color(l, l, l)
	return _otros[k]


static var _otros := {}


static func suelta(nom: String) -> void:
	for k: String in _mats.keys():
		if k.begins_with(nom):
			_mats.erase(k)
