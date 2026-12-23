extends RefCounted
## Sombras de sol para todos los coches en una sola llamada de dibujo: una silueta sencilla (carrocería, cabina y
## ruedas) aplastada contra el suelo en la dirección del sol, y manchas de luz de los faros por la noche.
## Mucho más barato que el mapa de sombras, así los rivales dejan de "flotar" también en el móvil.

const M := preload("res://scripts/Malla.gd")

static var _malla: ArrayMesh
static var _malla_luz: ArrayMesh

# cada instancia: transformación del coche · datos: normal del suelo (xyz) y altura sobre él (w)
const SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
stencil_mode read, write, compare_not_equal, 7;
uniform vec3 sol = vec3(0.3, 0.6, 0.3);
uniform vec3 tinte = vec3(0.006, 0.014, 0.036);      // azul noche
uniform float fuerza = 0.6;
uniform float sube = 0.03;
varying float lejos;
varying float alto;
void vertex() {
	vec3 n = normalize(INSTANCE_CUSTOM.xyz);
	vec3 o = MODEL_MATRIX[3].xyz - n * abs(INSTANCE_CUSTOM.w);
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// con el sol muy bajo la sombra se saldría de este trozo de suelo: se acorta
	vec3 s = INSTANCE_CUSTOM.w < 0.0 ? n : normalize(sol + n * max(0.0, 0.36 - dot(sol, n)));
	p -= s * (max(0.0, dot(p - o, n)) / dot(s, n));
	p += n * sube;
	vec3 v = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	lejos = -v.z;
	alto = abs(INSTANCE_CUSTOM.w);
	VERTEX = v * 0.993;      // un pelo hacia la cámara para que las ondas de la arena no la corten
	NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	ALBEDO = tinte;
	ALPHA = fuerza * smoothstep(125.0, 70.0, lejos) * clamp(1.0 - alto * 0.05, 0.35, 1.0);
}
"""

const SHADER_LUZ := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;
uniform float fuerza = 0.5;
varying float lejos;
varying vec2 q;
void vertex() {
	vec3 n = normalize(INSTANCE_CUSTOM.xyz);
	vec3 o = MODEL_MATRIX[3].xyz - n * INSTANCE_CUSTOM.w;
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	p -= n * dot(p - o, n);
	p += n * 0.05;
	q = UV;
	vec3 v = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	lejos = -v.z;
	VERTEX = v * 0.985;
	NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	// dos haces que se abren y se juntan
	float z = q.y;
	float ancho = mix(0.1, 0.42, z);
	float a = exp(-pow((q.x - 0.36 + 0.06 * z) / ancho * 2.0, 2.0)) + exp(-pow((q.x - 0.64 - 0.06 * z) / ancho * 2.0, 2.0));
	float l = a * smoothstep(0.0, 0.1, z) * pow(1.0 - z, 1.4);
	ALBEDO = vec3(1.0, 0.86, 0.58);
	ALPHA = clamp(l * fuerza, 0.0, 1.0) * smoothstep(160.0, 60.0, lejos);
}
"""


## Coche de cajas en unidades (ancho, alto y largo 1)
static func malla() -> ArrayMesh:
	if _malla == null:
		var s := M.new()
		for q in [[Vector3(0, 0.36, 0), Vector3(0.98, 0.3, 0.97), 0.02, 0.02], [Vector3(0, 0.72, -0.07), Vector3(0.88, 0.5, 0.6), 0.13, 0.07]]:
			var c: Vector3 = q[0]
			var h: Vector3 = (q[1] as Vector3) * 0.5
			s._caras([c + Vector3(-h.x, -h.y, -h.z), c + Vector3(h.x, -h.y, -h.z), c + Vector3(h.x, -h.y, h.z), c + Vector3(-h.x, -h.y, h.z),
				c + Vector3(-h.x * 0.88, h.y, -h.z + float(q[3])), c + Vector3(h.x * 0.88, h.y, -h.z + float(q[3])), c + Vector3(h.x * 0.88, h.y, h.z - float(q[2])), c + Vector3(-h.x * 0.88, h.y, h.z - float(q[2]))],
				Color.WHITE, M.LISA, c)
		for x in [-0.42, 0.42]:
			for z in [-0.33, 0.33]:
				M.co(s, Vector3(x, 0.14, z), Vector3(0.08, 0, 0), Vector3(0, 0.14, 0), Vector3(0, 0, 0.09), Color.WHITE, M.LISA)
		_malla = s.malla()
	return _malla


## Alfombra de luz delante del coche: 9 m de ancho y 16 de largo desde el morro (z = 0)
static func malla_luz() -> ArrayMesh:
	if _malla_luz == null:
		var s := M.new()
		var pp := PackedVector3Array()
		var tt := PackedVector2Array()
		for j in 5:
			for i in 3:
				pp.push_back(Vector3((i - 1) * 4.5, 0, j * 4.0))
				tt.push_back(Vector2(i * 0.5, j / 4.0))
		s.piel(pp, tt, 3, 5, Color.WHITE, Vector3.UP)
		_malla_luz = s.malla()
	return _malla_luz


static func material(codigo: String) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = codigo
	var m := ShaderMaterial.new()
	m.shader = Datos.cache_shader(sh)
	return m


static func grupo(malla_g: ArrayMesh, mat: ShaderMaterial, n: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = malla_g
	mm.instance_count = n
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-9000, -900, -9000), Vector3(18000, 1800, 18000))
	return mi
