extends RefCounted
## Tintalba, la ciudad ilustrada: todo va pintado a tinta y acuarela (pruebas/tinta/). La luz es de dibujo: sol crema, sombra parda con el borde
## duro, sacada de un mapa de sombras propio (calle y las dos fachadas desenrolladas). Las tablas las lleva Costa.gd (cual = 2).

const AVISOS := ["PUERTO TINTA", "CUESTA DEL TROLE", "LOS ARCOS", "PLAZA DEL RELOJ", "MIRADOR", "EL VIADUCTO", "BAJADA DE LAS BRUJAS"]
const DUR := 130.0
static var _mats := {}
static var _tex := {}

const COMUN := """
shader_type spatial;
render_mode MODO;
uniform sampler2D sombra : repeat_disable, filter_linear;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
varying vec3 wp;
varying vec3 wn;
const vec3 SOLD = vec3(0.597, 0.696, -0.398);
/// c lineal; ab = 1 si le puede dar el sol
vec3 ilumina(vec3 c, float sol) {
	float m = texture(ruido, vec2(wp.x + wp.z, wp.y * 1.3 + wp.x * 0.3) * 0.021).r;
	float m2 = texture(ruido, vec2(wp.z - wp.x, wp.y + wp.z * 0.2) * 0.11).r;
	vec3 luz = c * vec3(1.10, 1.045, 0.90);
	vec3 som = c * mix(vec3(0.365, 0.320, 0.280), vec3(0.490, 0.455, 0.430), clamp(m * 1.2 + wn.y * 0.25, 0.0, 1.0));
	c = mix(som, luz, sol);
	return c * (0.86 + 0.28 * m) * (0.93 + 0.14 * m2);
}
float alSol(vec2 q, vec3 n, float propia) {
	vec2 t = vec2(texture(ruido, wp.xz * 0.083 + wp.y * 0.05).r, texture(ruido, wp.zx * 0.071 + wp.y * 0.09).r) - 0.5;
	float s = texture(sombra, q + t * vec2(0.0004, 0.0006)).r;
	return smoothstep(0.40, 0.60, s) * smoothstep(0.02, 0.10, dot(n, SOLD)) * step(0.5, propia);
}
"""
const VERT := """
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
"""
## Fachadas: RGB = dibujo, A = cuánto coge el color de la pared (COLOR.rgb)
const CASA := """
uniform sampler2D tex : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
void fragment() {
	vec4 t = texture(tex, UV);
	vec3 c = t.rgb * mix(vec3(1.0), COLOR.rgb, clamp((t.a - 0.06) / 0.94, 0.0, 1.0));
	ALBEDO = ilumina(c, alSol(UV2, normalize(wn), COLOR.a));
}
"""
const REJA := """
uniform sampler2D tex : source_color, repeat_disable, filter_linear_mipmap;
void fragment() {
	vec4 t = texture(tex, UV);
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.38;
	vec3 n = normalize(wn);
	ALBEDO = ilumina(t.rgb * COLOR.rgb, max(alSol(UV2, n, COLOR.a), alSol(UV2, -n, COLOR.a) * 0.85));
}
"""
## Piedra, teja y losa: se repiten
const PIEL := """
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
void fragment() {
	vec3 c = texture(tex, UV).rgb * COLOR.rgb;
	ALBEDO = ilumina(c, alSol(UV2, normalize(wn), COLOR.a));
}
"""
const SUELO := """
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
void fragment() {
	vec3 c = texture(tex, UV).rgb * COLOR.rgb;
	ALBEDO = ilumina(c, alSol(UV2, vec3(0.0, 1.0, 0.0), COLOR.a));
	AO = 0.0;
}
"""
const BORDE := """
void fragment() {
	vec3 c = vec3(0.60, 0.51, 0.36) * COLOR.rgb;
	float j = abs(fract(UV.x / 1.25) - 0.5) * 1.25;
	c *= 1.0 - 0.75 * smoothstep(0.60, 0.615, j) * clamp(0.05 / (fwidth(UV.x) + 0.02), 0.0, 1.0);
	c *= 0.86 + 0.28 * texture(ruido, vec2(floor(UV.x / 1.25) * 0.37, 0.4)).r;
	ALBEDO = ilumina(c, alSol(UV2, vec3(0.0, 1.0, 0.0), COLOR.a));
	AO = 0.0;
}
"""
## Calzada: firme viejo o adoquín, rayas a brocha y el borde a tinta. COLOR = (adoquín, rayas, —, luz)
const CALLE := """
uniform sampler2D firme : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D adoquin : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
float pincel(float x, float c, float w, float t) {
	float f = fwidth(x) + 0.01;
	return 1.0 - smoothstep(w * 0.5 - f + t, w * 0.5 + f + t, abs(x - c));
}
void fragment() {
	float s = UV.x;
	float l = UV.y;
	float al = abs(l);
	float n = texture(ruido, wp.xz * 0.23).r;
	float n2 = texture(ruido, wp.xz * 0.045).r;
	vec3 f = texture(firme, UV * 0.1).rgb * vec3(0.90, 0.86, 0.80);
	vec3 a = texture(adoquin, UV.yx * 0.15).rgb * vec3(0.98, 0.94, 0.86);
	float k = smoothstep(0.35, 0.65, COLOR.r + (n2 - 0.5) * 0.7);
	vec3 c = mix(f, a, k);
	float t = (n - 0.5) * 0.16;
	float p = pincel(l, 0.0, 0.26, t) * step(fract(s / 10.0), 0.5) + pincel(al, 10.6, 0.24, t);
	c = mix(c, vec3(0.80, 0.76, 0.64), clamp(p, 0.0, 1.0) * COLOR.g * smoothstep(0.20, 0.42, n + 0.1));
	c *= 1.0 - 0.16 * smoothstep(0.9, 0.0, abs(abs(al - 4.6) - 0.9)) * (0.6 + 0.8 * n2);
	c *= 1.0 - 0.62 * smoothstep(11.72, 11.98, al + (n - 0.5) * 0.35);          // la cuneta
	ALBEDO = ilumina(c, alSol(UV2, vec3(0.0, 1.0, 0.0), 1.0));
	AO = 0.0;
}
"""
const PINTURA := """
void fragment() {
	float n = texture(ruido, wp.xz * 0.23).r;
	float n2 = texture(ruido, wp.xz * 0.9).r;
	ALPHA = step(0.36, n * 0.6 + n2 * 0.4);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALBEDO = ilumina(vec3(0.78, 0.74, 0.62), alSol(UV2, vec3(0.0, 1.0, 0.0), 1.0));
	AO = 0.0;
}
"""
## Cables: cinta de cara a la cámara que nunca baja de medio píxel. NORMAL = hacia dónde va, UV = (lado, grosor)
const CABLE := """
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 v = p - CAMERA_POSITION_WORLD;
	vec3 l = normalize(cross(NORMAL, v) + vec3(0.0001));
	VERTEX += l * UV.x * max(UV.y, length(v) * 0.00062);
}
void fragment() {
	ALBEDO = vec3(0.030, 0.022, 0.018);
}
"""
## Lo que pisan los coches coge su sombra (el sol del juego solo sirve para eso)
const PISO := """
void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += vec3(mix(0.42, 1.0, ATTENUATION));
	}
}
"""
const CIELO := """
shader_type sky;
render_mode use_debanding;
uniform sampler2D tex : source_color, repeat_enable, filter_linear;
void sky() {
	float y = max(EYEDIR.y, 0.0);
	vec3 c = mix(vec3(0.60, 0.80, 0.80), vec3(0.130, 0.480, 0.660), smoothstep(0.0, 0.34, y));
	c = mix(c, vec3(0.030, 0.270, 0.500), smoothstep(0.25, 1.0, y));
	vec2 q = vec2(atan(EYEDIR.x, EYEDIR.z) / 3.14159265 + TIME * 0.0004, 1.0 - asin(clamp(EYEDIR.y, 0.0, 1.0)) / 0.80);
	vec4 t = textureLod(tex, vec2(q.x, max(q.y, 0.002)), 0.0);
	t.a = clamp((t.a - 0.06) / 0.94, 0.0, 1.0);
	c = mix(c, t.rgb, t.a * step(0.0, q.y));
	COLOR = mix(c, vec3(0.45, 0.66, 0.68), smoothstep(0.0, -0.04, EYEDIR.y));
}
"""


static func _t(nom: String) -> Texture2D:
	if not _tex.has(nom):
		_tex[nom] = Datos.tex("res://texturas/" + nom)
	return _tex[nom]


static func material(nom: String) -> Material:
	if _mats.has(nom):
		return _mats[nom]
	var m: Material
	if Datos.compatible:
		m = _sencillo(nom)
	elif nom == "cable":
		var sc := Shader.new()
		sc.code = CABLE
		m = ShaderMaterial.new()
		(m as ShaderMaterial).shader = Datos.cache_shader(sc)
	else:
		var piso := nom in ["calle", "losa", "bordillo", "pintura"]
		var modo := "diffuse_lambert, specular_disabled" if piso else "unshaded, shadows_disabled"
		if nom in ["reja", "cosas"]:
			modo += ", cull_disabled"
		var cuerpo: String = {"casa": CASA, "lejos": CASA, "reja": REJA, "cosas": REJA, "calle": CALLE, "losa": SUELO, "bordillo": BORDE, "pintura": PINTURA}.get(nom, PIEL)
		var s := Shader.new()
		s.code = COMUN.replace("MODO", modo) + VERT + cuerpo + (PISO if piso else "")
		var q := ShaderMaterial.new()
		q.shader = Datos.cache_shader(s)
		q.set_shader_parameter("ruido", _t("i_ruido.png"))
		q.set_shader_parameter("sombra", _t("tz_sombra.png"))
		match nom:
			"calle":
				q.set_shader_parameter("firme", _t("tz_firme.png"))
				q.set_shader_parameter("adoquin", _t("tz_adoquin.png"))
			"casa":
				q.set_shader_parameter("tex", _t("tz_fachadas.png"))
			"bordillo", "pintura":
				pass
			_:
				q.set_shader_parameter("tex", _t("tz_%s.png" % {"reja": "rejas", "hierba": "firme"}.get(nom, nom)))
		m = q
	_mats[nom] = m
	return m


static func _sencillo(nom: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = nom != "calle"
	match nom:
		"calle":
			m.albedo_color = Color(0.62, 0.58, 0.50)
		"bordillo", "pintura":
			m.albedo_color = Color(0.70, 0.62, 0.46)
		"cable":
			m.albedo_color = Color(0.1, 0.08, 0.07)
		"casa", "muro", "teja", "losa", "lejos":
			m.albedo_texture = _t("tz_%s.png" % {"casa": "fachadas"}.get(nom, nom))
		"reja":
			m.albedo_texture = _t("tz_rejas.png")
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			m.alpha_scissor_threshold = 0.34
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## Vecinos de papel: siempre de cara a la cámara, de frente o de espaldas según hacia dónde miren. CUSTOM = (cuál/16, al sol, semilla, espejo)
const GENTE := """
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, skip_vertex_transform;
uniform sampler2D tex : source_color, repeat_disable, filter_linear_mipmap;
varying float sol;
void vertex() {
	vec3 c = MODEL_MATRIX[3].xyz;
	vec2 f = MODEL_MATRIX[2].xz;
	float e = length(MODEL_MATRIX[1].xyz);
	vec2 v = normalize(CAMERA_POSITION_WORLD.xz - c.xz + vec2(0.001));
	float lado = INSTANCE_CUSTOM.w > 0.5 ? 1.0 : -1.0;
	float o = sin(TIME * (1.2 + INSTANCE_CUSTOM.z * 1.3) + INSTANCE_CUSTOM.z * 40.0);
	float y = VERTEX.y;
	c += vec3(v.y, 0.0, -v.x) * (VERTEX.x * lado * e + o * 0.022 * y);
	c.y += y * e * (1.0 + 0.010 * sin(TIME * 2.3 + INSTANCE_CUSTOM.z * 30.0));
	VERTEX = (VIEW_MATRIX * vec4(c, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
	float k = floor(INSTANCE_CUSTOM.x * 16.0);
	UV = (vec2(mod(k, 8.0), floor(k / 8.0) + (dot(f, v) > 0.0 ? 0.0 : 2.0)) + UV) / vec2(8.0, 4.0);
	sol = INSTANCE_CUSTOM.y;
}
void fragment() {
	vec4 t = texture(tex, UV);
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	ALBEDO = t.rgb * mix(vec3(0.50, 0.46, 0.45), vec3(1.10, 1.045, 0.92), sol);
}
"""
## Brujas: dan vueltas ellas solas. MODEL = centro, X = achatado; CUSTOM = (cuál/4, radio/200, velocidad, fase)
const BRUJA := """
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, skip_vertex_transform;
uniform sampler2D tex : source_color, repeat_disable, filter_linear_mipmap;
void vertex() {
	vec3 c = MODEL_MATRIX[3].xyz;
	float ac = length(MODEL_MATRIX[0].xyz);
	vec2 ex = MODEL_MATRIX[0].xz / ac;
	vec2 ez = vec2(-ex.y, ex.x);
	float r = INSTANCE_CUSTOM.y * 200.0;
	float w = INSTANCE_CUSTOM.z;
	float a = TIME * w + INSTANCE_CUSTOM.w * 6.2832;
	c.xz += (ex * cos(a) + ez * sin(a) * ac) * r;
	c.y += sin(a * 2.0 + INSTANCE_CUSTOM.w * 9.0) * 3.0 + sin(TIME * 1.9 + INSTANCE_CUSTOM.w * 20.0) * 0.35;
	vec2 h = normalize((ez * cos(a) * ac - ex * sin(a)) * sign(w));
	vec2 v = normalize(CAMERA_POSITION_WORLD.xz - c.xz + vec2(0.001));
	float vista = floor(acos(clamp(dot(h, v), -0.999, 0.999)) / 0.7854 + 0.5);
	float lado = h.y * v.x - h.x * v.y > 0.0 ? -1.0 : 1.0;
	c += vec3(v.y, 0.0, -v.x) * VERTEX.x * lado * 1.3;
	c.y += VERTEX.y * 1.3;
	VERTEX = (VIEW_MATRIX * vec4(c, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
	UV = (vec2(vista, floor(INSTANCE_CUSTOM.x * 4.0)) + 0.01 + UV * 0.98) * 204.0 / vec2(1024.0, 640.0);
}
void fragment() {
	vec4 t = texture(tex, UV);
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	ALBEDO = t.rgb * vec3(1.08, 1.04, 0.94);
}
"""


static func _lamina(cod: String, tex: String) -> ShaderMaterial:
	if not _mats.has(tex):
		var s := Shader.new()
		s.code = cod
		var m := ShaderMaterial.new()
		m.shader = Datos.cache_shader(s)
		m.set_shader_parameter("tex", _t(tex))
		_mats[tex] = m
	return _mats[tex]


static func montar(raiz: Node3D, baja := false) -> void:
	for q: Array in (load("res://modelos/tinta_ciudad.res") as Resource).get_meta("mallas"):
		await Datos.respira("tinta")
		if baja and Datos.compatible and q[0] in ["cable"]:
			continue
		var m: ArrayMesh = q[2]
		for i in m.get_surface_count():
			m.surface_set_material(i, material(m.surface_get_name(i)))
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.position = q[3]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = float(q[4]) * (0.68 if baja and float(q[4]) < 1000.0 else (0.62 if baja and q[0] == "ladera" else 1.0))
		raiz.add_child(mi)
	if Datos.compatible:          # sin shaders propios no hay láminas que miren a la cámara
		return
	var st: Resource = load("res://modelos/tinta_sitios.res")
	var buf: PackedFloat32Array = st.get_meta("buf")
	for q: Array in st.get_meta("tabla"):
		await Datos.respira("tinta")
		var gente: bool = q[0] == "gente"
		var pl := QuadMesh.new()
		pl.size = Vector2(1.032, 2.064) if gente else Vector2(2.52, 2.52)
		pl.center_offset = Vector3(0, 0.98 if gente else 0.38, 0)
		pl.material = _lamina(GENTE if gente else BRUJA, "tz_gente.png" if gente else "tz_brujas.png")
		var n := int(q[2])
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = pl
		mm.instance_count = n
		mm.buffer = buf.slice(int(q[3]), int(q[3]) + n * 16)
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.custom_aabb = AABB(Vector3(q[8], q[9], q[10]), Vector3(q[11], q[12], q[13]))
		mi.position = Vector3(q[6], 0, q[7])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = float(q[4]) * (0.75 if baja else 1.0)
		raiz.add_child(mi)


# ------------------------------------------------------------------ cielo, luz y cámara

static func cielo() -> ShaderMaterial:
	if not _mats.has("cielo"):
		var s := Shader.new()
		s.code = CIELO
		var m := ShaderMaterial.new()
		m.shader = Datos.cache_shader(s)
		m.set_shader_parameter("tex", _t("tz_cielo.png"))
		_mats["cielo"] = m
	return _mats["cielo"]


static func ambiente(e: Environment, sol: DirectionalLight3D) -> void:
	sol.look_at_from_position(Vector3(0.597, 0.696, -0.398) * 10.0, Vector3.ZERO)
	sol.light_color = Color(1.0, 0.95, 0.84)
	sol.light_energy = 1.25
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.80, 0.80, 0.84)
	e.ambient_light_energy = 0.74
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	e.fog_enabled = not Datos.compatible
	e.fog_light_color = Color(0.74, 0.86, 0.88)
	e.fog_density = 0.00055
	e.fog_sky_affect = 0.0
	e.fog_sun_scatter = 0.0
	if Datos.compatible:
		return
	var K = load("res://scripts/Costa.gd")
	var mar: ShaderMaterial = K.material("mar")
	mar.set_shader_parameter("luz", Vector3(0.92, 0.96, 0.92))
	mar.set_shader_parameter("cielo", Vector3(0.20, 0.50, 0.58))


static func entorno() -> Environment:          # para el visor de pruebas
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky.sky_material = cielo()
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	e.sky = sky
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	return e


## ¿Le da el sol a este sitio de la calle? (0..1)
static var _som: Image

static func al_sol(s: float, l: float) -> float:
	if _som == null:
		_som = (load("res://texturas/tz_sombra.png") as Texture2D).get_image()          # entera siempre: se lee píxel a píxel
		if _som.is_compressed():
			_som.decompress()
		_som.clear_mipmaps()
		_som.convert(Image.FORMAT_R8)
	var f := int(s / 1000.0)
	return _som.get_pixel(clampi(int((s - f * 1000.0 + 12.0) * 2.0), 0, 2047), clampi(f * 296 + int((clampf(l, -29.0, 29.0) + 30.0) * 2.0), 0, _som.get_height() - 1)).r


## El sol es uno para todos: si los jugadores de este aparato van por la sombra, sus coches se apagan un poco
static func luz_coches(carrera, dt: float) -> void:
	var K = load("res://scripts/Costa.gd")
	var s := 0.0
	var n := 0
	for c in carrera.jugadores_coches:
		if not c.remoto and K.donde(c.pos.x, c.pos.z):
			s += al_sol((K.u_i + K.u_f) * 5.0, K.u_l) if c.pos.y < K.YR[K.u_i] + 14.0 else 1.0
			n += 1
	if n > 0:
		var cl: Clima = carrera.clima
		cl._energia_sol = lerpf(cl._energia_sol, lerpf(0.34, 1.25, s / n), 1.0 - exp(-7.0 * dt))


## Entre fachadas y bajo los arcos: la cámara se queda en la calle
static func corrige_camara(p: Vector3, fila: int) -> Vector3:
	var K = load("res://scripts/Costa.gd")
	if not K.donde(p.x, p.z):
		return p
	var i: int = K.u_i
	var l: float = K.u_l
	var j: int = (i + 1) % K.N
	var li := clampf(l, lerpf(K.der[i], K.der[j], K.u_f) - 0.9, lerpf(K.izq[i], K.izq[j], K.u_f) + 0.9)
	if li != l:
		p.x += K.TG[i].y * (li - l)
		p.z -= K.TG[i].x * (li - l)
	var te := 999.0
	for k in range(-2, 3):
		te = minf(te, K.techo[posmod(i + k, K.N)])
	te = minf(te, K.techo[posmod(fila, K.N)])
	if te < 900.0:
		p.y = minf(p.y, K.YR[i] + te - 0.2)
	return p
