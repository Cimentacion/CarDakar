extends RefCounted
## Vehículos realistas esculpidos en pruebas/real/*.py: cada uno trae sus mallas (modelos/r_<v>.res), su color con el brillo
## (texturas/r_<v>_c.png) y su relieve con la sombra de los rincones (texturas/r_<v>_n.png). Diseños propios.

const Fig := preload("res://scripts/Figuras.gd")
const M := preload("res://scripts/Malla.gd")
const Vedette := preload("res://scripts/Vedette.gd")
const Maquinas := preload("res://scripts/Maquinas.gd")
const Coronela := preload("res://scripts/Coronela.gd")
const Mercado := preload("res://scripts/Mercado.gd")
const Astillero := preload("res://scripts/Astillero.gd")
const Calle := preload("res://scripts/Calle.gd")
const Comida := preload("res://scripts/Comida.gd")
const Circo := preload("res://scripts/Circo.gd")

static var _res := {}
static var _mats := {}
static var _sh: Shader
static var _cristal: StandardMaterial3D
static var _claro: StandardMaterial3D
static var _ruedas := {}


static func malla(nom: String, parte: String) -> ArrayMesh:
	if not _res.has(nom):
		_res[nom] = (load("res://modelos/r_%s.res" % nom) as Resource).get_meta("mallas")
	return (_res[nom] as Dictionary)[parte]


static func partes_de(nom: String) -> Array:
	malla(nom, "cristal") if false else null
	if not _res.has(nom):
		_res[nom] = (load("res://modelos/r_%s.res" % nom) as Resource).get_meta("mallas")
	return (_res[nom] as Dictionary).keys()


const CODIGO := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D color : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relieve : hint_default_white, filter_linear_mipmap, repeat_disable;
uniform vec3 esc = vec3(1.0);          // si la malla va estirada (ruedas), por cuánto se dividió
uniform float noche = 0.0;
uniform float propia = 0.0;          // luz propia: lo que está alumbrado por dentro
varying mat3 giro;           // en el vértice, que es donde MODEL_MATRIX trae también el sitio de cada copia de un MultiMesh
void vertex() {
	mat3 m = mat3(MODEL_MATRIX);
	giro = mat3(m[0] / dot(m[0], m[0]) * esc.x, m[1] / dot(m[1], m[1]) * esc.y, m[2] / dot(m[2], m[2]) * esc.z);
}
void fragment() {
	vec4 t = texture(color, UV);
	vec4 r = texture(relieve, UV);
	vec3 a = t.rgb;
	float g = t.a;
	float so = r.a;
	if (COLOR.a > 0.01) {
		a = pow(COLOR.rgb, vec3(2.2));
		g = (COLOR.a - 0.02) / 0.98;
		so = 1.0;
	} else {
		a *= COLOR.rgb;
		NORMAL = normalize((VIEW_MATRIX * vec4(giro * (r.rgb * 2.0 - 1.0), 0.0)).xyz);
	}
	float me = smoothstep(0.49, 0.56, g);
	float nm = clamp(g / 0.49, 0.0, 1.0);
	ALBEDO = a * mix(0.45, 1.0, so);
	METALLIC = me * 0.9;
	ROUGHNESS = mix(mix(0.96, 0.16, pow(nm, 0.8)), mix(0.55, 0.14, clamp((g - 0.52) / 0.45, 0.0, 1.0)), me);
	SPECULAR = mix(0.25, 0.5, nm);
	AO = so;
	AO_LIGHT_AFFECT = 0.35;
	EMISSION = ALBEDO * propia;
}
"""


static func _shader() -> Shader:
	if _sh == null:
		_sh = Shader.new()
		_sh.code = CODIGO
		_sh = Datos.cache_shader(_sh)
	return _sh


static func material(nom: String, esc := Vector3.ONE, propia := 0.0) -> ShaderMaterial:
	var k := nom + str(esc) + str(propia)
	if not _mats.has(k):
		var m := ShaderMaterial.new()
		m.shader = _shader()
		m.set_shader_parameter("color", Datos.tex("res://texturas/r_%s_c.png" % nom))
		m.set_shader_parameter("relieve", Datos.tex("res://texturas/r_%s_n.png" % nom))
		m.set_shader_parameter("esc", esc)
		m.set_shader_parameter("propia", propia)
		_mats[k] = m
	return _mats[k]


static func cristal() -> StandardMaterial3D:
	if _cristal == null:
		_cristal = StandardMaterial3D.new()
		_cristal.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_cristal.albedo_color = Color(0.20, 0.27, 0.27, 0.34)
		_cristal.roughness = 0.05
		_cristal.metallic_specular = 0.9
		_cristal.metallic = 0.25
		_cristal.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _cristal


## El de las cúpulas y escaparates: casi no se ve, solo brilla
static func cristal_claro() -> StandardMaterial3D:
	if _claro == null:
		_claro = cristal().duplicate()
		_claro.albedo_color = Color(0.72, 0.82, 0.84, 0.12)
		_claro.roughness = 0.03
		_claro.metallic = 0.0
		_claro.metallic_specular = 1.0
	return _claro


## La rueda propia del vehículo, llevada a radio y ancho 1 (el juego la estira a lo que mida)
static func rueda(nom: String) -> ArrayMesh:
	if not _ruedas.has(nom):
		var suelta := not FICHA.has(nom)          # las que se venden: lunar, panal y palas
		var e := Vector3(0.32, 0.5, 0.5) if suelta else Vector3(float(FICHA[nom]["ancho_rueda"]), float(FICHA[nom]["radio"]), float(FICHA[nom]["radio"]))
		var de := "ruedas_nuevas" if suelta else nom
		var a := malla(de, nom if suelta else "rueda").surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		for i in v.size():
			v[i] /= e
			n[i] = (n[i] * e).normalized()
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		m.surface_set_material(0, material(de, e))
		_ruedas[nom] = m
	return _ruedas[nom]


# ------------------------------------------------------------------ los vehículos

## Motores y transmisiones sueltos (el taller y los iconos): id → [de qué archivo, qué malla]
const PIEZAS := {"m:boxer12": ["motores_nuevos", "boxer12"], "m:hidrogeno": ["motores_nuevos", "hidrogeno"], "m:petrolero": ["motores_nuevos", "petrolero"],
	"doble_embrague": ["cajas_nuevas", "doble_embrague"], "variador": ["cajas_nuevas", "variador"], "superdirecta": ["cajas_nuevas", "superdirecta"]}

## Medidas ya en metros del juego. piezas = {parte: sitio} de lo que se mueve
const FICHA := {
	"motocarro": {"radio": 0.412, "ancho_rueda": 0.192, "techo": 2.40, "capo": 1.6, "alto_real": 2.45, "largo": 4.45, "ancho": 1.90, "cam_alta": 0.2,
		"ruedas": [Vector3(0, 0.412, 1.534), Vector3(0, 0.412, 1.534), Vector3(0.838, 0.412, -1.136), Vector3(-0.838, 0.412, -1.136)],
		"escapes": [Vector3(-0.454, 0.37, -2.30)], "bidones": Vector3(0, 1.95, -1.0), "rueda_real": "r_motocarro",
		"piezas": {"delante": Vector3(0, 0.412, 1.534)}},
	"bici_abuelo": {"radio": 0.4858, "ancho_rueda": 0.07, "techo": 2.62, "capo": 1.7, "alto_real": 2.7, "largo": 2.55, "ancho": 1.0, "cam_alta": -0.1,
		"ruedas": [Vector3(0, 0.4858, 0.754), Vector3(0, 0.4858, -0.711)], "escapes": [], "bidones": Vector3(0, 1.0, -1.0), "rueda_fija": "r_bici_abuelo",
		"piezas": {"delante": Vector3(0, 0.4858, 0.754), "platos": Vector3(0, 0.3988, -0.0725), "cabeza": Vector3(0, 2.4143, 0.0798), "carita": Vector3(0.0653, 1.711, -0.638)},
		"copias": {"muslo_i": "muslo", "muslo_d": "muslo", "pierna_i": "pierna", "pierna_d": "pierna", "pedal_i": "pedal", "pedal_d": "pedal"}},
	"monorrueda": {"radio": 1.2308, "ancho_rueda": 0.13, "techo": 2.44, "capo": 1.6, "alto_real": 2.5, "largo": 2.5, "ancho": 1.0, "cam_alta": 0.0,
		"ruedas": [Vector3(0, 1.2308, 0.22), Vector3(0, 1.2308, -0.22)], "escapes": [Vector3(-0.027, 0.476, -0.78)], "bidones": Vector3(0, 1.0, -0.9),
		"ruedas_visibles": false, "orugas_propias": true, "en_linea": true,
		"piezas": {"aro": Vector3(0, 1.2376, 0), "dentro": Vector3(0, 1.2376, 0), "cabeza": Vector3(0, 1.768, -0.2924)}},
	"oruga_1938": {"radio": 0.5, "ancho_rueda": 0.40, "techo": 1.45, "capo": 1.38, "alto_real": 2.5, "largo": 3.5, "ancho": 0.95, "cam_alta": 0.1,
		"ruedas": [Vector3(0, 0.5, 0.75), Vector3(0, 0.5, -0.85)], "escapes": [Vector3(0.311, 0.382, -1.42), Vector3(-0.311, 0.382, -1.42)], "bidones": Vector3(0, 1.3, -1.3),
		"ruedas_visibles": false, "orugas_propias": true, "en_linea": true,
		"piezas": {"cabeza": Vector3(0, 2.3383, -0.4556)}, "tropa": ["zapata"]},
	"vedette": {"radio": 0.6, "ancho_rueda": 0.3, "techo": 5.7, "capo": 3.4, "alto_real": 6.2, "largo": 2.4, "ancho": 2.0, "cam_alta": 2.4,
		"ruedas": [Vector3(0.3, 0.6, 0.5), Vector3(-0.3, 0.6, 0.5), Vector3(0.3, 0.6, -0.5), Vector3(-0.3, 0.6, -0.5)], "escapes": [], "bidones": Vector3(0, 3.6, -0.9),
		"ruedas_visibles": false, "orugas_propias": true, "piezas": {}},
	"camion_cerdos": {"radio": 0.5, "ancho_rueda": 0.34, "techo": 3.45, "capo": 1.75, "alto_real": 3.6, "largo": 7.7, "ancho": 2.2, "cam_alta": 0.5,
		"ruedas": [Vector3(0.93, 0.5, 3.0), Vector3(-0.93, 0.5, 3.0), Vector3(0.88, 0.5, -1.55), Vector3(-0.88, 0.5, -1.55), Vector3(0.88, 0.5, -2.68), Vector3(-0.88, 0.5, -2.68)],
		"escapes": [Vector3(-0.98, 3.5, 1.33)], "bidones": Vector3(0, 3.6, -0.6), "piezas": {}},
	"dresina": {"radio": 0.2924, "ancho_rueda": 0.17, "techo": 2.52, "capo": 1.6, "alto_real": 2.9, "largo": 3.3, "ancho": 2.1, "cam_alta": 0.3,
		"ruedas": [Vector3(0.979, 0.2924, 0.789), Vector3(-0.979, 0.2924, 0.789), Vector3(0.979, 0.2924, -0.789), Vector3(-0.979, 0.2924, -0.789)],
		"escapes": [Vector3(-0.408, 0.37, -1.55)], "bidones": Vector3(0, 2.55, -0.8), "rueda_fija": "r_dresina",
		"piezas": {"cabeza": Vector3(-0.6256, 2.0468, 0.646)}, "via": 0.979, "sobre_via": 0.10},
	"tranvia_obras": {"radio": 0.35, "ancho_rueda": 0.17, "techo": 3.2, "capo": 1.8, "alto_real": 4.6, "largo": 6.9, "ancho": 2.35, "cam_alta": 0.9,
		"ruedas": [Vector3(0.827, 0.35, 1.431), Vector3(-0.827, 0.35, 1.431), Vector3(0.827, 0.35, -2.279), Vector3(-0.827, 0.35, -2.279)],
		"escapes": [], "bidones": Vector3(-0.5, 1.2, -1.9), "rueda_fija": "r_tranvia_obras",
		"piezas": {"cabeza": Vector3(0.318, 2.1147, 1.802), "panto": Vector3(0, 3.212, 1.219)}, "via": 0.827, "sobre_via": 0.10},
	"avestruz": {"radio": 0.45, "ancho_rueda": 0.17, "techo": 1.6, "capo": 1.4, "alto_real": 2.9, "largo": 2.6, "ancho": 1.0, "cam_alta": 0.3,
		"ruedas": [Vector3(0, 0.45, 0.2), Vector3(0, 0.45, -0.2)], "escapes": [Vector3(-0.269, 1.312, -0.76)], "bidones": Vector3(0, 1.9, -0.8),
		"ruedas_visibles": false, "orugas_propias": true, "en_linea": true,
		"piezas": {"rueda": Vector3(0, 0.45, 0), "caja": Vector3.ZERO, "cuello": Vector3(0, 1.4, 0.525), "cabeza": Vector3(0, 2.606, 0.015)}, "con_rueda": true},
	"amazona": {"radio": 0.5, "ancho_rueda": 0.3, "techo": 1.95, "capo": 1.8, "alto_real": 3.5, "largo": 3.2, "ancho": 1.0, "cam_alta": 0.7,
		"ruedas": [Vector3(0.17, 0.5, 0.55), Vector3(-0.17, 0.5, 0.55), Vector3(0.17, 0.5, -0.75), Vector3(-0.17, 0.5, -0.75)], "escapes": [], "bidones": Vector3(0, 1.9, -0.8),
		"ruedas_visibles": false, "orugas_propias": true, "piezas": {}},
	"reparto": {"radio": 0.3726, "ancho_rueda": 0.207, "techo": 2.70, "capo": 1.2, "alto_real": 2.8, "largo": 4.75, "ancho": 1.98, "cam_alta": 0.3,
		"ruedas": [Vector3(0.828, 0.3726, 1.4214), Vector3(-0.828, 0.3726, 1.4214), Vector3(0.828, 0.3726, -1.4076), Vector3(-0.828, 0.3726, -1.4076)],
		"escapes": [Vector3(0.50, 0.37, -2.42)], "bidones": Vector3(0, 2.75, -1.0), "rueda_real": "r_reparto",
		"piezas": {"cabeza": Vector3(-0.4278, 2.1321, 0.2208)}},
	"grua": {"radio": 0.5, "ancho_rueda": 0.6, "techo": 2.9, "capo": 1.5, "alto_real": 4.6, "largo": 5.6, "ancho": 3.4, "cam_alta": 1.5,
		"ruedas": [Vector3(1.3, 0.5, 1.5), Vector3(-1.3, 0.5, 1.5), Vector3(1.3, 0.5, -1.5), Vector3(-1.3, 0.5, -1.5)], "escapes": [Vector3(-0.93, 3.15, 0.55)], "bidones": Vector3(0, 2.7, -1.4),
		"ruedas_visibles": false, "orugas_propias": true, "tropa": ["zapata"],
		"piezas": {"torre": Vector3(0, 1.3688, 0), "cristal": Vector3(0, 1.3688, 0), "gancho": Vector3(-0.116, 5.8464, 3.8048),
			"dedo_0": Vector3(-0.116, 3.329, 4.048), "dedo_1": Vector3(0.095, 3.329, 3.683), "dedo_2": Vector3(-0.327, 3.329, 3.683)},
		"copias": {"dedo_0": "dedo", "dedo_1": "dedo", "dedo_2": "dedo"}},
	"topo": {"radio": 0.5, "ancho_rueda": 0.7, "techo": 4.3, "capo": 1.4, "alto_real": 4.5, "largo": 7.6, "ancho": 3.7, "cam_alta": 1.3,
		"ruedas": [Vector3(1.4, 0.5, 1.6), Vector3(-1.4, 0.5, 1.6), Vector3(1.4, 0.5, -1.6), Vector3(-1.4, 0.5, -1.6)], "escapes": [Vector3(0.82, 3.6, -2.30), Vector3(0.55, 3.6, -2.30)], "bidones": Vector3(0, 2.95, -1.8),
		"ruedas_visibles": false, "orugas_propias": true, "tropa": ["zapata"],
		"piezas": {"broca": Vector3(0, 2.4168, 1.6188), "corona": Vector3(0, 2.4168, 1.6188), "cab0": Vector3(1.7046, 3.6081, 0.2599), "cab1": Vector3(-1.6831, 3.6081, -1.3412)}},
	"tienda": {"radio": 0.5, "ancho_rueda": 0.6, "techo": 3.95, "capo": 1.6, "alto_real": 4.6, "largo": 5.3, "ancho": 3.6, "cam_alta": 1.2,
		"ruedas": [Vector3(1.18, 0.5, 1.4), Vector3(-1.18, 0.5, 1.4), Vector3(1.18, 0.5, -1.4), Vector3(-1.18, 0.5, -1.4)], "escapes": [Vector3(0.5, 0.95, -2.35)], "bidones": Vector3(0, 4.0, -1.9),
		"ruedas_visibles": false, "orugas_propias": true, "tropa": ["zapata"], "claro": {"dentro": 0.55, "cabeza": 0.35, "toldo": 0.28},
		"piezas": {"canon": Vector3(0, 2.472, 2.304), "cabeza": Vector3(-0.24, 2.862, -1.53)}},
	"triciclo_luna": {"radio": 0.408, "ancho_rueda": 0.1768, "techo": 3.4, "capo": 1.5, "alto_real": 3.5, "largo": 4.1, "ancho": 2.05, "cam_alta": 0.7,
		"ruedas": [Vector3(0, 0.408, 1.768), Vector3(0, 0.408, 1.768), Vector3(0.918, 0.408, -0.979), Vector3(-0.918, 0.408, -0.979)],
		"escapes": [Vector3(0.49, 0.45, -1.95)], "bidones": Vector3(0, 1.4, 0.0), "rueda_real": "r_triciclo_luna",
		"piezas": {"delante": Vector3(0, 0.374, 1.768), "luna": Vector3(0, 1.088, -0.9248), "cabeza": Vector3(0, 1.9788, 0.578), "ojo_i": Vector3(0.35632, 2.4344, -1.8632), "ojo_d": Vector3(-0.35632, 2.4344, -1.8632),
			"parpado_i": Vector3(0.35632, 2.4344, -1.8632), "parpado_d": Vector3(-0.35632, 2.4344, -1.8632), "estrella_i": Vector3(0.68, 1.3328, -1.632), "estrella_d": Vector3(-0.68, 1.3328, -1.632)},
		"copias": {"ojo_i": "ojo", "ojo_d": "ojo", "parpado_i": "parpado", "parpado_d": "parpado", "estrella_i": "estrella", "estrella_d": "estrella"}},
	"choque": {"radio": 0.3, "ancho_rueda": 0.2, "techo": 1.55, "capo": 0.9, "alto_real": 2.1, "largo": 3.3, "ancho": 2.2, "cam_alta": 0.0,
		"ruedas": [Vector3(0.55, 0.3, 0.9), Vector3(-0.55, 0.3, 0.9), Vector3(0.55, 0.3, -0.9), Vector3(-0.55, 0.3, -0.9)], "escapes": [], "bidones": Vector3(0, 1.0, -1.25),
		"ruedas_visibles": false, "orugas_propias": true, "piezas": {"cabeza": Vector3(0.3, 1.4782, -0.442)}},
	"carrito": {"radio": 0.2349, "ancho_rueda": 0.2754, "techo": 2.05, "capo": 1.2, "alto_real": 2.1, "largo": 3.3, "ancho": 1.85, "cam_alta": 0.0,
		"ruedas": [Vector3(0.6966, 0.2349, 1.134), Vector3(-0.6966, 0.2349, 1.134), Vector3(0.7614, 0.2349, -0.81), Vector3(-0.7614, 0.2349, -0.81)],
		"escapes": [Vector3(0.324, 0.82, -1.68)], "bidones": Vector3(0, 1.7, -1.1), "rueda_real": "r_carrito", "piezas": {"cabeza": Vector3(0, 1.69, -0.3032)}},
	"burbuja": {"radio": 0.4104, "ancho_rueda": 0.19, "techo": 2.74, "capo": 1.4, "alto_real": 2.8, "largo": 3.35, "ancho": 2.05, "cam_alta": 0.3,
		"ruedas": [Vector3(0, 0.4104, 1.0032), Vector3(0, 0.4104, 1.0032), Vector3(0.836, 0.4104, -0.76), Vector3(-0.836, 0.4104, -0.76)],
		"escapes": [Vector3(0.365, 0.334, -1.67)], "bidones": Vector3(0, 1.4, -1.3), "rueda_real": "r_burbuja",
		"piezas": {"delante": Vector3(0, 0.4104, 1.0032), "cabeza": Vector3(0, 2.0402, -0.3502)}},
	"furgochapa": {"radio": 0.4347, "ancho_rueda": 0.2139, "techo": 2.69, "capo": 1.3, "alto_real": 2.75, "largo": 4.6, "ancho": 2.1, "cam_alta": 0.3,
		"ruedas": [Vector3(0.9039, 0.4347, 1.3524), Vector3(-0.9039, 0.4347, 1.3524), Vector3(0.9039, 0.4347, -1.3524), Vector3(-0.9039, 0.4347, -1.3524)],
		"escapes": [Vector3(-0.41, 0.42, -2.35)], "bidones": Vector3(0, 2.75, -0.9), "rueda_real": "r_furgochapa",
		"piezas": {"cabeza": Vector3(-0.4278, 2.1003, 0.8608), "puerta_i": Vector3(0.759, 0, -2.3736), "puerta_d": Vector3(-0.759, 0, -2.3736),
			"cristal_puerta_i": Vector3(0.759, 0, -2.3736), "cristal_puerta_d": Vector3(-0.759, 0, -2.3736)}},
	"grajo": {"radio": 0.497, "ancho_rueda": 0.182, "techo": 2.28, "capo": 1.45, "alto_real": 2.4, "largo": 4.5, "ancho": 2.05, "cam_alta": 0.1,
		"ruedas": [Vector3(0.84, 0.497, 1.428), Vector3(-0.84, 0.497, 1.428), Vector3(0, 0.497, -1.708), Vector3(0, 0.497, -1.708)],
		"escapes": [Vector3(-0.46, 0.42, -1.6)], "bidones": Vector3(0, 1.5, -1.6), "rueda_real": "r_grajo", "piezas": {"cabeza": Vector3(-0.336, 2.0055, -0.2653)}},
	"fumiga": {"radio": 0.5828, "ancho_rueda": 0.4712, "techo": 1.82, "capo": 1.2, "alto_real": 2.1, "largo": 6.2, "ancho": 2.35, "cam_alta": 0.5,
		"ruedas": [Vector3(0.9176, 0.5828, 0.1488), Vector3(-0.9176, 0.5828, 0.1488), Vector3(0.9176, 0.5828, -1.5128), Vector3(-0.9176, 0.5828, -1.5128)],
		"escapes": [Vector3(0.37, 1.9, -1.4)], "bidones": Vector3(0, 1.85, -0.6), "rueda_real": "r_fumiga",
		"piezas": {"cabeza": Vector3(0, 1.507, 1.0625), "helice": Vector3(0, 1.0912, -2.8272)}},
	"bebidas": {"radio": 0.4355, "ancho_rueda": 0.2405, "techo": 3.27, "capo": 1.4, "alto_real": 3.4, "largo": 5.5, "ancho": 2.5, "cam_alta": 0.6,
		"ruedas": [Vector3(1.04, 0.4355, 1.534), Vector3(-1.04, 0.4355, 1.534), Vector3(1.04, 0.4355, -1.716), Vector3(-1.04, 0.4355, -1.716)],
		"escapes": [Vector3(-0.39, 0.45, -2.85)], "bidones": Vector3(0, 3.35, -1.0), "rueda_real": "r_bebidas", "claro": {"puesto": 0.45, "vendedor": 0.40, "cabeza": 0.40},
		"piezas": {"cabeza": Vector3(0.325, 2.7885, -0.546), "cabeza2": Vector3(-0.52, 2.102, 1.1164), "toldo": Vector3(1.17, 2.9445, -0.975)}},
	"jaula": {"radio": 0.4047, "ancho_rueda": 0.1846, "techo": 2.46, "capo": 1.6, "alto_real": 2.5, "largo": 4.9, "ancho": 2.0, "cam_alta": 0.2,
		"ruedas": [Vector3(0, 0.4047, 1.9312), Vector3(0, 0.4047, 1.9312), Vector3(0.852, 0.4047, -1.3064), Vector3(-0.852, 0.4047, -1.3064)],
		"escapes": [Vector3(0.40, 0.37, -2.1)], "bidones": Vector3(0, 2.4, -1.1), "rueda_real": "r_jaula",
		"piezas": {"delante": Vector3(0, 0.4047, 1.9312), "cabeza": Vector3(0, 1.914, 0.5215)}},
	"torito": {"radio": 0.4275, "ancho_rueda": 0.2625, "techo": 3.1, "capo": 1.4, "alto_real": 3.5, "largo": 4.6, "ancho": 1.8, "cam_alta": 0.4,
		"ruedas": [Vector3(0.705, 0.4275, 0.78), Vector3(-0.705, 0.4275, 0.78), Vector3(0.705, 0.4275, -1.11), Vector3(-0.705, 0.4275, -1.11)],
		"escapes": [Vector3(0.45, 1.25, -1.75)], "bidones": Vector3(0, 1.5, -1.45), "rueda_real": "r_torito", "tropa": ["suelta"],
		"piezas": {"cabeza": Vector3(0, 2.0741, -0.238)}},
	"lancha": {"radio": 0.4, "ancho_rueda": 0.3, "techo": 2.2, "capo": 1.6, "alto_real": 2.9, "largo": 9.0, "ancho": 3.1, "cam_alta": 0.6,
		"ruedas": [Vector3(1.0, 0.4, 2.6), Vector3(-1.0, 0.4, 2.6), Vector3(1.0, 0.4, -3.2), Vector3(-1.0, 0.4, -3.2)], "escapes": [], "bidones": Vector3(0, 0.75, -3.2),
		"ruedas_visibles": false, "orugas_propias": true, "tropa": ["fardo"],
		"piezas": {"cab_0": Vector3(-0.3264, 2.7404, -1.4824), "cab_1": Vector3(0.3672, 2.7404, -1.4552), "cab_2": Vector3(-0.0272, 2.5637, 1.3536),
			"motor_0": Vector3(-0.8976, 0.816, -4.3792), "motor_1": Vector3(-0.2992, 0.816, -4.3792), "motor_2": Vector3(0.2992, 0.816, -4.3792), "motor_3": Vector3(0.8976, 0.816, -4.3792)},
		"copias": {"motor_0": "motor", "motor_1": "motor", "motor_2": "motor", "motor_3": "motor"}},
	"ferry": {"radio": 0.5, "ancho_rueda": 0.6, "techo": 6.4, "capo": 3.0, "alto_real": 8.1, "largo": 15.6, "ancho": 4.9, "cam_alta": 1.2,
		"ruedas": [Vector3(1.9, 0.5, 4.6), Vector3(-1.9, 0.5, 4.6), Vector3(1.9, 0.5, -5.2), Vector3(-1.9, 0.5, -5.2)], "escapes": [Vector3(0.24, 7.95, -2.7), Vector3(-0.24, 7.95, -2.7)], "bidones": Vector3(0, 3.1, -6.9),
		"ruedas_visibles": false, "orugas_propias": true, "tropa": ["coche"],
		"piezas": {"rampa": Vector3(0, 0.62, 3.35), "radar": Vector3(0, 7.0, 1.43)}},
	"patera": {"radio": 0.4, "ancho_rueda": 0.3, "techo": 2.6, "capo": 1.6, "alto_real": 3.4, "largo": 12.8, "ancho": 3.5, "cam_alta": 1.0,
		"ruedas": [Vector3(1.2, 0.4, 3.6), Vector3(-1.2, 0.4, 3.6), Vector3(1.2, 0.4, -4.0), Vector3(-1.2, 0.4, -4.0)], "escapes": [], "bidones": Vector3(0.6, 1.0, -5.6),
		"ruedas_visibles": false, "orugas_propias": true, "tropa": ["torso_0", "brazo_0", "ante_0", "torso_1", "brazo_1", "ante_1", "torso_2", "brazo_2", "ante_2", "torso_3", "brazo_3", "ante_3", "remo"],
		"piezas": {"patron": Vector3(0, 3.248, -4.9155), "maza": Vector3(0.2581, 2.958, -4.9764)}},
	"giganta": {"radio": 0.5, "ancho_rueda": 0.7, "techo": 5.4, "capo": 2.6, "alto_real": 11.0, "largo": 8.5, "ancho": 4.9, "cam_alta": 5.2,
		"ruedas": [Vector3(1.92, 0.5, 1.5), Vector3(-1.92, 0.5, 1.5), Vector3(1.92, 0.5, -1.5), Vector3(-1.92, 0.5, -1.5)], "escapes": [Vector3(-1.0, 5.4, -2.9), Vector3(-0.62, 5.25, -2.9)], "bidones": Vector3(0, 4.9, -2.1),
		"ruedas_visibles": false, "orugas_propias": true, "tropa": ["zapata"],
		"piezas": {"rodete": Vector3(0, 1.98, 11.2), "luz_baliza": Vector3(0, 10.85, -1.1)}},
	"trio": {"radio": 0.3406, "largo_taller": 8.2, "ancho_rueda": 0.2145, "techo": 2.27, "capo": 1.4, "alto_real": 2.3, "largo": 4.3, "ancho": 1.84, "cam_alta": 0.45,
		"ruedas": [Vector3(0.78, 0.3406, 1.3), Vector3(-0.78, 0.3406, 1.3), Vector3(0.78, 0.3406, -1.274), Vector3(-0.78, 0.3406, -1.274)], "escapes": [Vector3(0.598, 0.45, -2.12)], "bidones": Vector3(0, 0.85, -1.5),
		"ruedas_visibles": false, "orugas_propias": true, "piezas": {}},
	"platano": {"radio": 0.3894, "ancho_rueda": 0.2006, "techo": 2.0, "capo": 1.75, "alto_real": 2.8, "largo": 6.1, "ancho": 1.8, "cam_alta": 0.3,
		"ruedas": [Vector3(0.826, 0.3894, 1.6756), Vector3(-0.826, 0.3894, 1.6756), Vector3(0.826, 0.3894, -1.534), Vector3(-0.826, 0.3894, -1.534)], "escapes": [Vector3(0.61, 0.28, -2.06), Vector3(-0.61, 0.28, -2.06)], "bidones": Vector3(0, 1.75, -1.55), "rueda_real": "r_platano",
		"piezas": {"cab_0": Vector3(0.2714, 1.717, 0.3957), "cab_1": Vector3(-0.2714, 1.717, 0.3957), "cab_2": Vector3(0.2832, 1.717, -0.6663), "cab_3": Vector3(-0.2832, 1.717, -0.6663)}},
	"garbanzo": {"radio": 0.266, "ancho_rueda": 0.152, "techo": 2.05, "capo": 1.15, "alto_real": 2.55, "largo": 2.3, "ancho": 1.4, "cam_alta": -0.1,
		"ruedas": [Vector3(0.5472, 0.266, 0.6688), Vector3(-0.5472, 0.266, 0.6688), Vector3(0, 0.266, -0.7144), Vector3(0, 0.266, -0.7144)], "escapes": [Vector3(0.38, 0.35, -1.22)], "bidones": Vector3(0, 1.1, -1.25), "rueda_real": "r_garbanzo",
		"piezas": {"cabeza": Vector3(0, 2.1856, -0.331)}},
	"batidos": {"radio": 0.408, "ancho_rueda": 0.2312, "techo": 3.3, "capo": 1.4, "alto_real": 5.1, "largo": 5.3, "ancho": 2.6, "cam_alta": 0.6,
		"ruedas": [Vector3(1.088, 0.408, 1.5232), Vector3(-1.088, 0.408, 1.5232), Vector3(1.088, 0.408, -1.5232), Vector3(-1.088, 0.408, -1.5232)], "escapes": [Vector3(0.7, 0.35, -2.7)], "bidones": Vector3(0, 1.0, -2.9), "rueda_real": "r_batidos",
		"piezas": {"cab_0": Vector3(0.4352, 1.9419, 1.0366), "cab_1": Vector3(0.4488, 2.2644, 0.5712)}},
	"pizzero": {"radio": 0.3431, "ancho_rueda": 0.1679, "techo": 3.0, "capo": 1.5, "alto_real": 4.4, "largo": 5.0, "ancho": 2.35, "cam_alta": 0.6,
		"ruedas": [Vector3(0, 0.3431, 1.752), Vector3(0, 0.3431, 1.752), Vector3(0.9052, 0.3431, -1.4308), Vector3(-0.9052, 0.3431, -1.4308)], "escapes": [Vector3(0.6, 0.4, -2.7)], "bidones": Vector3(0, 1.0, -2.85), "rueda_real": "r_pizzero",
		"piezas": {"cab_0": Vector3(0, 2.0119, 0.6336), "cab_1": Vector3(0, 3.8033, -0.5402), "delante": Vector3(0, 0.3431, 1.752), "masa": Vector3(0, 4.12, -0.905)}},
	"teteria": {"radio": 0.49, "ancho_rueda": 0.09, "techo": 3.4, "capo": 1.4, "alto_real": 3.5, "largo": 4.4, "ancho": 1.9, "cam_alta": 0.4,
		"ruedas": [Vector3(0.84, 0.49, 1.9), Vector3(-0.84, 0.49, 1.9), Vector3(0.84, 0.49, -0.868), Vector3(-0.84, 0.49, -0.868)], "escapes": [], "bidones": Vector3(0, 0.8, -2.1), "ruedas_visibles": false, "orugas_propias": true,
		"piezas": {"cabeza": Vector3(0, 2.2127, 0.4308), "delante": Vector3(0, 0.483, 1.988), "rueda_d": Vector3(0, 0.483, 1.988), "rueda_0": Vector3(0.84, 0.497, -0.868), "rueda_1": Vector3(-0.84, 0.497, -0.868), "platos": Vector3(0, 0.588, 0.868), "pedal_0": Vector3(0.15, 0.777, 0.868), "pedal_1": Vector3(-0.15, 0.4, 0.868), "p_muslo_0": Vector3(0.126, 1.379, 0.308), "p_muslo_1": Vector3(-0.126, 1.379, 0.308), "p_pierna_0": Vector3(0.126, 0.9, 0.6), "p_pierna_1": Vector3(-0.126, 0.9, 0.6), "farol_0": Vector3(1.064, 2.898, 0.42), "farol_1": Vector3(-1.064, 2.898, 0.42), "farol_2": Vector3(1.064, 2.898, -1.876), "farol_3": Vector3(-1.064, 2.898, -1.876)},
		"copias": {"p_muslo_0": "p_muslo", "p_muslo_1": "p_muslo", "p_pierna_0": "p_pierna", "p_pierna_1": "p_pierna", "rueda_0": "rueda", "rueda_1": "rueda", "pedal_0": "pedal", "pedal_1": "pedal", "farol_0": "farol", "farol_1": "farol", "farol_2": "farol", "farol_3": "farol"}},
	"heladero": {"radio": 0.3, "ancho_rueda": 0.09, "techo": 3.45, "capo": 1.5, "alto_real": 3.5, "largo": 3.5, "ancho": 1.4, "cam_alta": 0.4,
		"ruedas": [Vector3(0.5256, 0.3, 0.9), Vector3(-0.5256, 0.3, 0.9), Vector3(0.5256, 0.3, -1.5), Vector3(-0.5256, 0.3, -1.5)], "escapes": [], "bidones": Vector3(0, 0.8, -1.2), "ruedas_visibles": false, "orugas_propias": true,
		"piezas": {"cabeza": Vector3(0, 2.2138, -1.7654), "sombrilla": Vector3(0, 0, 0), "pinguino": Vector3(0, 1.577, 0.438), "rueda_0": Vector3(0.5256, 0.1679, 0.6424), "rueda_1": Vector3(-0.5256, 0.1679, 0.6424), "rueda_2": Vector3(0.5256, 0.1679, -0.6424), "rueda_3": Vector3(-0.5256, 0.1679, -0.6424), "p_muslo_0": Vector3(0.1387, 1.3578, -1.9564), "p_muslo_1": Vector3(-0.1387, 1.3578, -1.9564), "p_pierna_0": Vector3(0.1387, 0.73, -1.9564), "p_pierna_1": Vector3(-0.1387, 0.73, -1.9564)},
		"copias": {"p_muslo_0": "p_muslo", "p_muslo_1": "p_muslo", "p_pierna_0": "p_pierna", "p_pierna_1": "p_pierna", "rueda_0": "rueda", "rueda_1": "rueda", "rueda_2": "rueda", "rueda_3": "rueda"}},
	"mototaxi": {"radio": 0.2924, "ancho_rueda": 0.1564, "techo": 2.36, "capo": 1.4, "alto_real": 2.45, "largo": 3.7, "ancho": 1.7, "cam_alta": 0.1,
		"ruedas": [Vector3(0, 0.2924, 1.3328), Vector3(0, 0.2924, 1.3328), Vector3(0.7072, 0.2924, -1.1696), Vector3(-0.7072, 0.2924, -1.1696)],
		"escapes": [Vector3(0.34, 0.38, -1.95)], "bidones": Vector3(0, 1.3, -1.8), "rueda_real": "r_mototaxi",
		"piezas": {"delante": Vector3(0, 0.2924, 1.3328), "cabeza": Vector3(0, 1.7785, 0.0631), "cab_1": Vector3(0.3536, 1.7993, -0.9602), "cab_2": Vector3(-0.3536, 1.7993, -0.9602)}},
	"castanas": {"radio": 0.4686, "ancho_rueda": 0.1, "techo": 2.3, "capo": 1.4, "alto_real": 3.0, "largo": 3.6, "ancho": 1.4, "cam_alta": 0.5,
		"ruedas": [Vector3(0.6958, 0.4686, 0.9), Vector3(-0.6958, 0.4686, 0.9), Vector3(0.6958, 0.4686, -1.5), Vector3(-0.6958, 0.4686, -1.5)], "escapes": [], "bidones": Vector3(0, 0.8, -1.2),
		"ruedas_visibles": false, "orugas_propias": true,
		"piezas": {"cabeza": Vector3(0, 2.1531, -1.9442), "rueda_0": Vector3(0.6958, 0.4686, 0.0568), "rueda_1": Vector3(-0.6958, 0.4686, 0.0568), "p_muslo_0": Vector3(0.1349, 1.3206, -2.13), "p_muslo_1": Vector3(-0.1349, 1.3206, -2.13), "p_pierna_0": Vector3(0.1349, 0.71, -2.13), "p_pierna_1": Vector3(-0.1349, 0.71, -2.13)},
		"copias": {"p_muslo_0": "p_muslo", "p_muslo_1": "p_muslo", "p_pierna_0": "p_pierna", "p_pierna_1": "p_pierna", "rueda_0": "rueda", "rueda_1": "rueda"}},
	"pedales": {"radio": 0.4047, "ancho_rueda": 0.065, "techo": 1.9, "capo": 1.1, "alto_real": 1.95, "largo": 3.3, "ancho": 1.4, "cam_alta": 0.0,
		"ruedas": [Vector3(0.5112, 0.4047, 1.0224), Vector3(-0.5112, 0.4047, 1.0224), Vector3(0.5112, 0.4047, -0.9372), Vector3(-0.5112, 0.4047, -0.9372)], "escapes": [], "bidones": Vector3(0, 1.1, -1.2), "rueda_fija": "r_pedales",
		"piezas": {"cabeza": Vector3(0, 1.6047, -0.6599), "platos": Vector3(0, 0.5964, 0.5112), "pedal_0": Vector3(0.165, 0.76, 0.5112), "pedal_1": Vector3(-0.165, 0.43, 0.5112), "p_muslo_0": Vector3(0.142, 0.7597, -0.568), "p_muslo_1": Vector3(-0.142, 0.7597, -0.568), "p_pierna_0": Vector3(0.142, 0.76, 0), "p_pierna_1": Vector3(-0.142, 0.76, 0)},
		"copias": {"p_muslo_0": "p_muslo", "p_muslo_1": "p_muslo", "p_pierna_0": "p_pierna", "p_pierna_1": "p_pierna", "pedal_0": "pedal", "pedal_1": "pedal"}},
	"burros": {"radio": 0.408, "ancho_rueda": 0.204, "techo": 3.2, "capo": 1.6, "alto_real": 3.4, "largo": 5.9, "ancho": 1.9, "cam_alta": 0.6,
		"ruedas": [Vector3(0.9792, 0.408, 1.7), Vector3(-0.9792, 0.408, 1.7), Vector3(0.9792, 0.408, -1.564), Vector3(-0.9792, 0.408, -1.564)], "escapes": [], "bidones": Vector3(0, 1.0, -3.1),
		"ruedas_visibles": false, "orugas_propias": true, "tropa": ["suelta"],
		"piezas": {"b_cuerpo_0": Vector3(0.4896, 0, 1.6592), "b_cabeza_0": Vector3(0.4896, 1.7952, 2.6112), "b_brazo_0": Vector3(0.6324, 0.9792, 2.1352), "b_cana_0": Vector3(0.6324, 0.5304, 2.1352), "b_muslo_0": Vector3(0.6324, 1.0336, 1.1424), "b_canat_0": Vector3(0.6324, 0.5576, 1.1424), "b_brazo_1": Vector3(0.3468, 0.9792, 2.1352), "b_cana_1": Vector3(0.3468, 0.5304, 2.1352), "b_muslo_1": Vector3(0.3468, 1.0336, 1.1424), "b_canat_1": Vector3(0.3468, 0.5576, 1.1424), "b_cuerpo_1": Vector3(-0.4896, 0, 1.6592), "b_cabeza_1": Vector3(-0.4896, 1.7952, 2.6112), "b_brazo_2": Vector3(-0.3468, 0.9792, 2.1352), "b_cana_2": Vector3(-0.3468, 0.5304, 2.1352), "b_muslo_2": Vector3(-0.3468, 1.0336, 1.1424), "b_canat_2": Vector3(-0.3468, 0.5576, 1.1424), "b_brazo_3": Vector3(-0.6324, 0.9792, 2.1352), "b_cana_3": Vector3(-0.6324, 0.5304, 2.1352), "b_muslo_3": Vector3(-0.6324, 1.0336, 1.1424), "b_canat_3": Vector3(-0.6324, 0.5576, 1.1424), "cabeza": Vector3(0.1656, 3.2232, -0.1225), "rueda_0": Vector3(0.9792, 0.408, -1.564), "rueda_1": Vector3(-0.9792, 0.408, -1.564)},
		"copias": {"b_cuerpo_0": "b_cuerpo", "b_cabeza_0": "b_cabeza", "b_brazo_0": "b_brazo", "b_cana_0": "b_cana", "b_muslo_0": "b_muslo", "b_canat_0": "b_canat", "b_brazo_1": "b_brazo", "b_cana_1": "b_cana", "b_muslo_1": "b_muslo", "b_canat_1": "b_canat", "b_cuerpo_1": "b_cuerpo", "b_cabeza_1": "b_cabeza", "b_brazo_2": "b_brazo", "b_cana_2": "b_cana", "b_muslo_2": "b_muslo", "b_canat_2": "b_canat", "b_brazo_3": "b_brazo", "b_cana_3": "b_cana", "b_muslo_3": "b_muslo", "b_canat_3": "b_canat", "rueda_0": "rueda", "rueda_1": "rueda"}},
	"hinchable": {"radio": 0.3, "ancho_rueda": 0.2, "techo": 2.2, "capo": 1.4, "alto_real": 2.4, "largo": 3.8, "ancho": 1.7, "cam_alta": 0.1,
		"ruedas": [Vector3(0.6, 0.3, 1.2), Vector3(-0.6, 0.3, 1.2), Vector3(0.6, 0.3, -1.3), Vector3(-0.6, 0.3, -1.3)], "escapes": [], "bidones": Vector3(0, 0.7, -1.7), "ruedas_visibles": false, "orugas_propias": true,
		"piezas": {"cabeza": Vector3(0, 1.8023, -0.1537), "cab_1": Vector3(0, 1.8676, -0.8207), "helice": Vector3(0, 0.232, -2.3635)}},
	"scooter": {"radio": 0.426, "ancho_rueda": 0.19, "techo": 2.35, "capo": 1.5, "alto_real": 2.45, "largo": 2.7, "ancho": 0.9, "cam_alta": -0.1,
		"ruedas": [Vector3(0, 0.426, 1.0508), Vector3(0, 0.426, -0.9372)], "escapes": [], "bidones": Vector3(0, 1.45, -1.2), "rueda_fija": "r_scooter",
		"piezas": {"cabeza": Vector3(0, 2.1869, -0.266), "delante": Vector3(0, 0.426, 1.0508)}},
	"caseta": {"radio": 0.4284, "ancho_rueda": 0.3196, "techo": 2.66, "capo": 1.2, "alto_real": 2.9, "largo": 3.4, "ancho": 1.95, "cam_alta": 0.3,
		"ruedas": [Vector3(0.68, 0.4284, 0.8976), Vector3(-0.68, 0.4284, 0.8976), Vector3(0.68, 0.4284, -0.8976), Vector3(-0.68, 0.4284, -0.8976)], "escapes": [Vector3(-0.462, 3.0, -1.292)], "bidones": Vector3(0, 1.1, -1.8), "rueda_real": "r_caseta",
		"piezas": {"cabeza": Vector3(0, 2.0235, -0.4002), "puerta": Vector3(0.8432, 1.5368, -0.0544), "luz_farol": Vector3(0.2448, 1.9992, 0.136)}},
	"chapero": {"radio": 0.3886, "ancho_rueda": 0.2378, "techo": 2.0, "capo": 1.15, "alto_real": 2.4, "largo": 5.0, "ancho": 2.15, "cam_alta": 0.2,
		"ruedas": [Vector3(0.928, 0.3886, 1.5312), Vector3(-0.928, 0.3886, 1.5312), Vector3(0.928, 0.3886, -1.5312), Vector3(-0.928, 0.3886, -1.5312)], "escapes": [Vector3(-0.534, 2.35, -0.72)], "bidones": Vector3(0, 1.25, -2.0), "rueda_real": "r_chapero", "tropa": ["suelta"],
		"piezas": {"cabeza": Vector3(0.4176, 1.4468, 0.075), "antena": Vector3(0.464, 2.0184, -0.87)}},
	"templo": {"radio": 1.1696, "ancho_rueda": 0.38, "techo": 4.9, "capo": 1.6, "alto_real": 6.1, "largo": 5.0, "ancho": 3.8, "cam_alta": 1.2,
		"ruedas": [Vector3(1.632, 1.1696, 1.3872), Vector3(-1.632, 1.1696, 1.3872), Vector3(1.632, 1.1696, -1.3872), Vector3(-1.632, 1.1696, -1.3872)], "escapes": [], "bidones": Vector3(0, 1.4, -2.2), "rueda_fija": "r_templo",
		"piezas": {"cab_0": Vector3(0, 2.3501, 1.8958), "parasol": Vector3(0, 4.76, 0)}},
	"cacharro": {"radio": 0.5152, "ancho_rueda": 0.2912, "techo": 4.5, "capo": 2.2, "alto_real": 6.0, "largo": 7.1, "ancho": 2.7, "cam_alta": 0.8,
		"ruedas": [Vector3(1.0304, 0.5152, 2.184), Vector3(-1.0304, 0.5152, 2.184), Vector3(1.0304, 0.5152, -2.072), Vector3(-1.0304, 0.5152, -2.072)], "escapes": [Vector3(0.28, 5.8, -2.18), Vector3(0.616, 5.35, -1.79)], "bidones": Vector3(0, 2.3, -3.3), "rueda_real": "r_cacharro",
		"piezas": {"cabeza": Vector3(-0.28, 5.572, 1.7136), "molino_0": Vector3(0, 6.104, -0.448), "molino_1": Vector3(0.616, 5.432, -0.336), "turbina": Vector3(0, 1.1424, 3.136), "ventila_0": Vector3(0.784, 3.0464, 1.9264), "ventila_1": Vector3(-0.784, 3.0464, 1.9264), "ventila_l_0": Vector3(1.232, 0.8736, 1.456), "ventila_l_1": Vector3(-1.232, 0.8736, 1.456)},
		"copias": {"molino_0": "molino", "molino_1": "molino", "ventila_0": "ventila", "ventila_1": "ventila", "ventila_l_0": "ventila_l", "ventila_l_1": "ventila_l"}},
	"elefante": {"radio": 0.5, "ancho_rueda": 0.4, "techo": 4.6, "capo": 2.6, "alto_real": 5.6, "largo": 5.2, "ancho": 2.0, "cam_alta": 2.0,
		"ruedas": [Vector3(0.48, 0.5, 0.96), Vector3(-0.48, 0.5, 0.96), Vector3(0.49, 0.5, -1.05), Vector3(-0.49, 0.5, -1.05)], "escapes": [], "bidones": Vector3(0, 3.2, -1.2),
		"ruedas_visibles": false, "orugas_propias": true,
		"piezas": {"tropa_0": Vector3(0.4032, 3.3488, 0.1568), "tropa_1": Vector3(-0.4032, 3.3488, 0.112), "tropa_2": Vector3(0.056, 3.3488, -0.5824), "bandera": Vector3(0.6944, 6.5072, -0.896)}},
	"elefante_acero": {"radio": 0.5, "ancho_rueda": 0.4, "techo": 6.1, "capo": 2.6, "alto_real": 6.3, "largo": 5.2, "ancho": 2.2, "cam_alta": 2.2,
		"ruedas": [Vector3(0.48, 0.5, 0.96), Vector3(-0.48, 0.5, 0.96), Vector3(0.49, 0.5, -1.05), Vector3(-0.49, 0.5, -1.05)], "escapes": [], "bidones": Vector3(0, 3.2, -1.4),
		"ruedas_visibles": false, "orugas_propias": true,
		"piezas": {"tropa_0": Vector3(0.4928, 3.4384, 0.4032), "tropa_1": Vector3(-0.4928, 3.4384, 0.336), "tropa_2": Vector3(0, 3.4384, -0.8288), "penacho": Vector3(0, 3.3152, 1.9264)}},
	"carroza": {"radio": 0.5, "ancho_rueda": 0.5, "techo": 8.2, "capo": 3.5, "alto_real": 9.2, "largo": 5.6, "ancho": 4.2, "cam_alta": 3.0,
		"ruedas": [Vector3(1.9, 0.5, 1.42), Vector3(-1.9, 0.5, 1.42), Vector3(1.9, 0.5, -1.42), Vector3(-1.9, 0.5, -1.42)], "escapes": [], "bidones": Vector3(0, 1.6, -2.3),
		"ruedas_visibles": false, "orugas_propias": true,
		"piezas": {"toldo_0": Vector3(0, 5.55, 0), "toldo_1": Vector3(0, 6.35, 0), "toldo_2": Vector3(0, 7.02, 0), "toldo_3": Vector3(0, 7.60, 0), "toldo_4": Vector3(0, 8.08, 0), "remate": Vector3(0, 8.20, 0),
			"rueda_0": Vector3(1.92, 1.30, 1.42), "rueda_1": Vector3(-1.92, 1.30, 1.42), "rueda_2": Vector3(1.92, 1.30, -1.42), "rueda_3": Vector3(-1.92, 1.30, -1.42),
			"bandera_0": Vector3(1.908, 5.53, 1.908), "bandera_1": Vector3(-1.908, 5.53, 1.908), "bandera_2": Vector3(1.908, 5.53, -1.908), "bandera_3": Vector3(-1.908, 5.53, -1.908)},
		"copias": {"rueda_0": "ruedon", "rueda_1": "ruedon", "rueda_2": "ruedon", "rueda_3": "ruedon", "bandera_0": "bandera", "bandera_1": "bandera", "bandera_2": "bandera", "bandera_3": "bandera"}},
	"altavoces": {"radio": 0.64, "ancho_rueda": 0.44, "techo": 5.6, "capo": 3.0, "alto_real": 8.6, "largo": 10.8, "ancho": 2.8, "cam_alta": 2.0,
		"ruedas": [Vector3(1.16, 0.64, 4.05), Vector3(-1.16, 0.64, 4.05), Vector3(1.16, 0.64, 2.55), Vector3(-1.16, 0.64, 2.55), Vector3(1.16, 0.64, -2.05), Vector3(-1.16, 0.64, -2.05), Vector3(1.16, 0.64, -3.55), Vector3(-1.16, 0.64, -3.55)],
		"escapes": [Vector3(1.16, 3.95, 2.6), Vector3(-1.16, 3.95, 2.6)], "bidones": Vector3(0, 4.2, -1.4), "rueda_real": "r_altavoces",
		"piezas": {"dj": Vector3(0, 5.685, -0.89), "bombo_0": Vector3(0.6, 1.94, 2.47), "bombo_1": Vector3(0.6, 3.04, 2.47), "bombo_2": Vector3(-0.6, 3.04, 2.47), "bombo_3": Vector3(-0.6, 1.94, 2.47)},
		"copias": {"bombo_0": "bombo", "bombo_1": "bombo", "bombo_2": "bombo", "bombo_3": "bombo"}},
	"cuna": {"radio": 0.4988, "ancho_rueda": 0.3944, "techo": 2.1, "capo": 0.9, "alto_real": 2.4, "largo": 5.3, "ancho": 2.4, "cam_alta": 0.1,
		"ruedas": [Vector3(0.9976, 0.4988, 1.0672), Vector3(-0.9976, 0.4988, 1.0672), Vector3(1.0672, 0.4988, -1.4848), Vector3(-1.0672, 0.4988, -1.4848)],
		"escapes": [Vector3(0.58, 0.77, -2.6), Vector3(-0.58, 0.77, -2.6)], "bidones": Vector3(0, 1.0, -2.1), "rueda_real": "r_cuna",
		"piezas": {"cabeza": Vector3(0.3132, 1.5313, -0.4463), "bandera": Vector3(-0.58, 3.70, -1.044)}},
	"cuadriga": {"radio": 0.39, "ancho_rueda": 0.13, "techo": 2.7, "capo": 1.5, "alto_real": 2.9, "largo": 1.8, "ancho": 1.4, "cam_alta": 0.3,
		"ruedas": [Vector3(0.61, 0.39, 0.3), Vector3(-0.61, 0.39, 0.3), Vector3(0.61, 0.39, -0.3), Vector3(-0.61, 0.39, -0.3)], "escapes": [], "bidones": Vector3(0, 0.7, -0.5),
		"ruedas_visibles": false, "orugas_propias": true,
		"piezas": {"cabeza": Vector3(0, 2.5285, -0.026), "brazo": Vector3(-0.2314, 2.2685, -0.0806), "jabalina": Vector3(-0.2314, 2.2685, -0.0806), "capa": Vector3(0, 2.314, -0.065),
			"ruedita_0": Vector3(0.6136, 0.39, 0), "ruedita_1": Vector3(-0.6136, 0.39, 0)},
		"copias": {"ruedita_0": "ruedita", "ruedita_1": "ruedita"}},
	"acorazado": {"radio": 0.4, "ancho_rueda": 0.3, "techo": 1.6, "capo": 1.0, "alto_real": 2.1, "largo": 7.4, "ancho": 1.4, "cam_alta": 0.4,
		"ruedas": [Vector3(0.45, 0.4, 2.2), Vector3(-0.45, 0.4, 2.2), Vector3(0.45, 0.4, -2.4), Vector3(-0.45, 0.4, -2.4)], "escapes": [Vector3(0, 1.38, -1.89)], "bidones": Vector3(0, 0.75, -3.1),
		"ruedas_visibles": false, "orugas_propias": true,
		"piezas": {"torso": Vector3(0, 0.3479, -0.5964), "cabeza": Vector3(0, 1.1822, -0.5147), "pala": Vector3(0, 1.0, 0.03), "radar": Vector3(0, 1.562, 0.7526),
			"torreta_0": Vector3(0, 0.7739, 2.3004), "torreta_1": Vector3(0, 0.9372, 1.5904), "torreta_2": Vector3(0, 0.7881, -2.8684)},
		"copias": {"torreta_0": "torreta", "torreta_1": "torreta", "torreta_2": "torreta", "brazo_0": "brazo", "brazo_1": "brazo", "ante_0": "ante", "ante_1": "ante"}},
	"bote": {"radio": 0.4, "ancho_rueda": 0.3, "techo": 1.8, "capo": 1.1, "alto_real": 2.3, "largo": 3.9, "ancho": 1.9, "cam_alta": 0.3,
		"ruedas": [Vector3(0.6, 0.4, 1.0), Vector3(-0.6, 0.4, 1.0), Vector3(0.6, 0.4, -1.0), Vector3(-0.6, 0.4, -1.0)], "escapes": [], "bidones": Vector3(0, 0.75, -0.2),
		"ruedas_visibles": false, "orugas_propias": true, "tropa": ["bocata"],
		"piezas": {"patron": Vector3(0, 0.6968, -1.072), "cabeza": Vector3(0, 1.4657, -1.1984), "brazo": Vector3(0.2747, 1.2042, -1.1989)}},
}

## Ruedas de la moto oruga (z, y, radio) por las que pasa la cadena, y cuántas zapatas lleva
const ORU := [[0.80, 0.50, 0.40], [0.40, 0.155, 0.125], [-0.10, 0.155, 0.125], [-0.62, 0.155, 0.125], [-0.93, 0.375, 0.270]]
const ZAPATAS := 34
const EO := 1.34
static var _camino := PackedVector2Array()
static var _camino_l := 0.0


static func camino() -> PackedVector2Array:
	if _camino.is_empty():
		var pp := PackedVector2Array()
		for q: Array in ORU:
			for k in 60:
				pp.push_back(Vector2(float(q[0]), float(q[1])) * EO + Vector2.from_angle(TAU * k / 60.0) * float(q[2]) * EO)
		var h := Geometry2D.convex_hull(pp)          # cerrada: el último es el primero, y va en contra de las agujas
		var l := PackedFloat32Array([0.0])
		for k in range(1, h.size()):
			l.push_back(l[k - 1] + h[k].distance_to(h[k - 1]))
		_camino_l = l[l.size() - 1]
		var j := 0
		for k in 256:
			var s := _camino_l * k / 256.0
			while l[j + 1] < s:
				j += 1
			_camino.push_back(h[j].lerp(h[j + 1], (s - l[j]) / maxf(0.0001, l[j + 1] - l[j])))
	return _camino


static func cuerpo(s: RefCounted, tipo: String, info: Dictionary, vivo: bool) -> void:
	var f: Dictionary = FICHA[tipo]
	if vivo:
		# la malla de verdad va aparte (partes); aquí queda un taquito escondido para colgar lo que se compre
		M.b(s, Vector3(0, float(f["techo"]) * 0.4, 0), Vector3(0.02, 0.02, 0.02), Color(0.05, 0.05, 0.05))
	elif tipo == "trio":
		for k in 3:
			Fig.mete(s, "r_furgo_%d" % k, Transform3D(Basis(), TRIO_CUNA[k]), M.CARTON)
	else:
		Fig.mete(s, "r_" + tipo, Transform3D(), M.CARTON)
		if tipo == "amazona":
			Fig.mete(s, "r_coronela", Transform3D(), M.CARTON)          # la jinete va en su propio archivo
	if tipo == "trio" and vivo:          # los tres van en su propio nodo (TrioVista.gd)
		info["nodos_techo"] = [["TrioVista", Vector3.ZERO]]
	for k: String in f:
		if not k in ["piezas", "copias", "tropa", "via", "claro", "con_rueda"]:
			info[k] = (f[k] as Array).duplicate() if f[k] is Array else f[k]


const TRIO_CUNA := [Vector3(0, 0, 2.9), Vector3(2.05, 0, -1.75), Vector3(-2.05, 0, -1.75)]


static func partes(tipo: String, r: Array) -> void:
	if tipo == "trio":
		return
	if tipo == "amazona":
		Coronela.partes(r, func(k: String) -> Mesh: return malla("amazona", k), material("amazona"), CODIGO,
			func(k: String) -> Mesh: return malla("coronela", k), material("coronela"))
		return
	if tipo == "vedette":
		Vedette.partes(r, func(k: String) -> Mesh: return malla("vedette", k), material("vedette"), CODIGO)
		return
	var f: Dictionary = FICHA[tipo]
	var cop: Dictionary = f.get("copias", {})
	for k: String in cop:
		r.append({"id": k, "m": malla(tipo, cop[k]), "mat": _de(tipo, k), "t": _sitio(tipo, k, f)})
	for k: String in partes_de(tipo):
		if k == "rueda" and not f.has("con_rueda") or cop.values().has(k) or (f.get("tropa", []) as Array).has(k):
			continue
		r.append({"id": k, "m": malla(tipo, k), "mat": _de(tipo, k), "t": Transform3D(Basis(), f["piezas"].get(k, Vector3.ZERO))})


static func _sitio(tipo: String, k: String, f: Dictionary) -> Transform3D:
	if tipo == "acorazado":
		var x := Circo.remo(0.9)
		if x.has(k):
			return x[k]
	# la torreta de popa mira para atrás
	return Transform3D(Basis(Vector3.UP, PI) if tipo == "acorazado" and k == "torreta_2" else Basis(), f["piezas"].get(k, Vector3.ZERO))


static func _de(tipo: String, k: String) -> Material:
	if tipo in Circo.TIPOS:
		var mc := Circo.material_de(tipo, k, material(tipo), CODIGO)
		if mc != null:
			return mc
	if k == "cristal_claro":
		return cristal_claro()
	if k.begins_with("cristal"):
		return cristal()
	if k.begins_with("luz"):
		return Maquinas.luz()
	if tipo == "triciclo_luna" and k == "luna":
		return Maquinas.material_luna(material(tipo), CODIGO)          # una por coche: cada luna pone su cara
	return material(tipo, Vector3.ONE, float((FICHA[tipo].get("claro", {}) as Dictionary).get(k, 0.0)))


static func empezar(d: RefCounted, tipo: String) -> void:
	if FICHA[tipo].has("via"):
		d.via = Via.new()
		d.via.montar(d.nodo, float(FICHA[tipo]["via"]), float(FICHA[tipo]["largo"]))
	if Maquinas.TRENES.has(tipo):
		Maquinas.montar_orugas(d, tipo, malla(tipo, "zapata"), material(tipo))
	if tipo in Calle.TIPOS:
		Calle.empezar(d, tipo)
	if tipo in Comida.TIPOS:
		Comida.empezar(d, tipo)
	if tipo in Astillero.TIPOS:
		Astillero.empezar(d, tipo, func(k: String) -> Mesh: return malla(tipo, k), material(tipo))
	match tipo:
		"trio":
			d.extra = d.nodo.get_node_or_null("Trio")
		"jaula":
			d.extra = Mercado.Corral.new()
			d.nodo.add_child(d.extra)
			d.extra.montar(malla("gallina", "cuerpo"), malla("gallina", "cabeza"), material("gallina"))
		"fumiga":
			d.extra = Mercado.chorro()
			d.nodo.add_child(d.extra)
		"camion_cerdos":
			d.extra = Piara.new()
			d.nodo.add_child(d.extra)
			d.extra.montar()
		"oruga_1938":
			d.mm = Fig.tropa(d.cuerpo, malla(tipo, "zapata"), ZAPATAS, AABB(Vector3(-0.3, 0, -1.8), Vector3(0.6, 1.4, 3.6)))
			(d.cuerpo.get_child(-1) as MultiMeshInstance3D).material_override = material(tipo)
			for k in ZAPATAS:
				d.mm.set_instance_color(k, Color(1, 1, 1, 1))
			_cadena(d)


static func mueve(d: RefCounted, tipo: String, v: float, gas: float, c: CocheSim, dt: float) -> void:
	var giro: float = c.giro if c != null else 0.35 * sin(d._t * 0.7)
	if d.via != null:
		d.via.paso(c, d.terreno)
	if tipo in Mercado.TIPOS:
		Mercado.mueve(d, tipo, v, giro, c, dt)
		return
	if tipo in Comida.TIPOS:
		Comida.mueve(d, tipo, v, giro, c, dt)
		return
	if tipo in Calle.TIPOS:
		Calle.mueve(d, tipo, v, giro, c, dt)
		return
	if tipo in Astillero.TIPOS:
		Astillero.mueve(d, tipo, v, giro, c, dt)
		return
	if tipo in Circo.TIPOS:
		Circo.mueve(d, tipo, v, giro, c, dt)
		return
	match tipo:
		"trio":
			if d.extra != null:
				d.extra.mueve(c, v, giro, dt)
		"motocarro":
			d._incl = lerpf(d._incl, giro, minf(1.0, dt * 9.0))
			d._pon("delante", Basis(Vector3.UP, -d._incl * 0.45))
		"amazona":
			Coronela.mueve(d, v, giro, gas, c, dt)
		"avestruz":
			Maquinas.avestruz(d, v, giro, c, dt)
		"reparto":
			d._incl = lerpf(d._incl, giro, minf(1.0, dt * 5.0))
			d._pon("cabeza", Basis(Vector3.UP, -d._incl * 0.6 + 0.18 * sin(d._t * 0.7)) * Basis(Vector3.RIGHT, 0.03 * sin(d._t * 2.1)))
		"grua":
			Maquinas.grua(d, v, giro, c, dt)
		"topo":
			Maquinas.topo(d, v, giro, c, gas, dt)
		"tienda":
			Maquinas.tienda(d, v, giro, c, dt)
		"triciclo_luna":
			Maquinas.luna(d, v, giro, c, dt)
		"bici_abuelo":
			_bici(d, v, giro, dt)
		"camion_cerdos":
			d.extra.paso(v, c, d._t, float(d.info.get("sube", 0.0)))
		"vedette":
			Vedette.mueve(d, v, giro, dt)
		"monorrueda":
			_monorrueda(d, v, giro, c, dt)
		"dresina":
			d._incl = lerpf(d._incl, giro, minf(1.0, dt * 5.0))
			d._pon("cabeza", Basis(Vector3.UP, -d._incl * 0.6 + 0.25 * sin(d._t * 0.6)) * Basis(Vector3.RIGHT, 0.03 * sin(d._t * 2.3)))
		"tranvia_obras":
			d._incl = lerpf(d._incl, giro, minf(1.0, dt * 5.0))
			d._pon("cabeza", Basis(Vector3.UP, -d._incl * 0.6 + 0.15 * sin(d._t * 0.5)))
			# el pantógrafo sube y baja buscando un cable que no existe
			var alza := 1.0 + 0.05 * sin(d._t * 2.7) + clampf(absf(v) * 0.004, 0.0, 0.10) * sin(d._t * 9.0)
			d._pon("panto", Basis.from_scale(Vector3(1, alza, 2.0 - alza)))
		"oruga_1938":
			d._giro += v * dt
			_cadena(d)
			d._incl = lerpf(d._incl, giro, minf(1.0, dt * 6.0))
			d._pon("cabeza", Basis(Vector3.UP, -d._incl * 0.5 + 0.12 * sin(d._t * 0.8)) * Basis(Vector3.RIGHT, 0.03 * sin(d._t * 2.1)))


static func _cadena(d: RefCounted) -> void:
	var h := camino()
	var n := h.size()
	for k in ZAPATAS:
		# la hilera de abajo se queda quieta en el suelo: va hacia atrás tanto como avanza la moto
		var u := fposmod((float(k) / ZAPATAS - d._giro / _camino_l) * n, float(n))
		var i := int(u)
		var a := h[i % n].lerp(h[(i + 1) % n], u - i)
		var t := (h[(i + 4) % n] - h[(i + n - 4) % n]).normalized()          # (z, y)
		var z := Vector3(0, t.y, t.x)
		var y := Vector3(0, -t.x, t.y)
		if y.dot(Vector3(0, a.y - 0.6, a.x + 0.07)) < 0.0:
			y = -y
		d.mm.set_instance_transform(k, Transform3D(Basis(y.cross(z), y, z), Vector3(0, a.y, a.x)))


# ------------------------------------------------------------------ la monorrueda

## Todo lo de dentro cuelga del centro del aro: al acelerar se va hacia atrás, al frenar hacia delante, y si clavas los frenos da la vuelta entera
static func _monorrueda(d: RefCounted, v: float, giro: float, c: CocheSim, dt: float) -> void:
	var ac: float = clampf((v - d._vf) / maxf(dt, 0.001), -60.0, 60.0)
	d._vf = v
	d._giro = fposmod(d._giro + v * dt / 1.2308, TAU)
	d._pon("aro", Basis(Vector3.RIGHT, d._giro))
	if d._k <= 0.0 and v > 14.0 and ac < -26.0:
		d._k = 1.0                   # ¡vuelta de campana dentro de la rueda!
	d._k = maxf(0.0, d._k - dt * 1.25)
	var u: float = 1.0 - d._k
	var vuelta := TAU * smoothstep(0.0, 1.0, u) if d._k > 0.0 else 0.0
	d._incl = lerpf(d._incl, clampf(-ac * 0.030, -0.30, 0.42), minf(1.0, dt * 3.5))
	var t: float = d._t
	var b := Basis(Vector3.RIGHT, d._incl + vuelta + 0.012 * sin(t * 13.0) * clampf(absf(v) * 0.05, 0.1, 1.0))
	d._pon("dentro", b)
	var r: Transform3D = d.reposo["cabeza"]
	var o: Vector3 = (d.reposo["dentro"] as Transform3D).origin
	(d.p["cabeza"] as Node3D).transform = Transform3D(b * Basis(Vector3.UP, -giro * 0.45 + 0.06 * sin(t * 0.7)), o + b * (r.origin - o))


# ------------------------------------------------------------------ la bici: el abuelo pedalea y el nieto va agarrado

static func _bici(d: RefCounted, v: float, giro: float, dt: float) -> void:
	const E := 1.45
	const PED := Vector3(0, 0.275, -0.05)
	d._incl = lerpf(d._incl, giro, minf(1.0, dt * 8.0))
	var va := absf(v)
	# por mucho que corra, las piernas no pasan de un pedaleo creíble
	d._giro = fposmod(d._giro + signf(v) * minf(va * 1.1, 11.0 + va * 0.08) * dt, TAU)
	d._pon("delante", Basis(Vector3.UP, -d._incl * 0.35))
	d._pon("platos", Basis(Vector3.RIGHT, d._giro))
	for l in ["i", "d"]:
		var s := 1.0 if l == "i" else -1.0
		var a: float = d._giro + (0.0 if s > 0.0 else PI)
		# la biela sale hacia −y a la izquierda; al girar sobre x, −y pasa a −z
		var pie := PED + Vector3(s * 0.112, -cos(a) * 0.165, -sin(a) * 0.165)
		(d.p["pedal_" + l] as Node3D).transform = Transform3D(Basis(), pie * E)
		var tob := pie + Vector3(0, 0.088, -0.055)
		var cad := Vector3(s * 0.090, 0.985, -0.175)
		var q := Fig.brazo(cad, tob, 0.415, 0.415, Vector3(s * 0.10, 0.1, 1.0))
		var pi: Transform3D = q[1]
		var de := Vector3(0, 0.12 * sin(a), 0)
		(d.p["muslo_" + l] as Node3D).transform = Transform3D((q[0] as Transform3D).basis, (q[0] as Transform3D).origin * E)
		(d.p["pierna_" + l] as Node3D).transform = Transform3D(pi.basis, (pi.origin + de * 0.0) * E)
	var t: float = d._t
	d._pon("cabeza", Basis(Vector3.UP, -d._incl * 0.35 + 0.05 * sin(t * 0.9)) * Basis(Vector3.RIGHT, 0.03 * sin(t * 1.7) + 0.02 * sin(d._giro * 2.0)))
	# el crío mira a un lado y a otro por detrás de la espalda
	d._pon("carita", Basis(Vector3.UP, 0.25 * sin(t * 0.55) - d._incl * 0.2) * Basis(Vector3.RIGHT, 0.04 * sin(t * 2.3)))


# ------------------------------------------------------------------ los de vías ponen la suya por delante y la recogen por detrás

class Via:
	const PASO := 0.62
	var mm: MultiMesh
	var nodo: MultiMeshInstance3D
	var n := 0
	var largo := 0.0
	var medio := 0.0
	var pp: Array = []             # [sitio, lo que lleva puesta (0..1)]
	var pri := 0
	var ult := Vector3.INF

	func montar(padre: Node3D, x: float, l: float) -> void:
		largo = l
		medio = x
		n = int(ceil((l + 5.0) / PASO))
		var s := M.new()
		for q: float in [-1.0, 1.0]:
			# carril: patín, alma y cabeza
			M.b(s, Vector3(q * x, -0.055, 0), Vector3(0.13, 0.02, PASO + 0.02), Color(0.36, 0.26, 0.20), 0, 0, 0, false, M.METAL)
			M.b(s, Vector3(q * x, -0.032, 0), Vector3(0.025, 0.05, PASO + 0.02), Color(0.36, 0.26, 0.20), 0, 0, 0, false, M.METAL)
			M.b(s, Vector3(q * x, -0.002, 0), Vector3(0.07, 0.03, PASO + 0.02), Color(0.78, 0.76, 0.74), 0, 0, 0, false, M.METAL)
			M.b(s, Vector3(q * x, -0.05, 0), Vector3(0.24, 0.03, 0.13), Color(0.30, 0.22, 0.18), 0, 0, 0, false, M.METAL)
		M.b(s, Vector3(0, -0.105, 0), Vector3(x * 2.0 + 0.62, 0.09, 0.22), Color(0.42, 0.31, 0.22), 0, 0, 0, false, M.MADERA)
		mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = s.malla()
		mm.instance_count = n
		nodo = MultiMeshInstance3D.new()
		nodo.multimesh = mm
		nodo.material_override = load("res://scripts/ModeloCoche.gd").material_mapa()
		nodo.top_level = true
		nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		padre.add_child(nodo)
		for k in n:
			mm.set_instance_color(k, Color.WHITE)
			mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3.ZERO))

	func paso(c: CocheSim, t: Terreno) -> void:
		if c == null or t == null:
			# en el taller, quieta debajo del coche
			nodo.top_level = false
			nodo.custom_aabb = AABB(Vector3(-2, -1, -8), Vector3(4, 2, 16))
			for k in n:
				mm.set_instance_transform(k, Transform3D(Basis(), Vector3(0, 0, (k - (n - 1) * 0.5) * PASO)))
			return
		nodo.top_level = true
		var N = load("res://scripts/Neon.gd") if t.neon else null          # en la pista de neón la física va en plano y se dobla al pintar
		var cen: Vector3 = N.marco(c.pos.z, c.pos.x).origin if N != null else c.pos
		nodo.global_transform = Transform3D(Basis(), cen)
		nodo.custom_aabb = AABB(Vector3(-12, -8, -12), Vector3(24, 16, 24))
		var ad := c.adelante()
		var de := c.pos + ad * (largo * 0.5 + 1.9)
		if ult == Vector3.INF or ult.distance_to(de) > 6.0:
			# recién salido, o lo han mandado a otra parte: vía entera de golpe
			pp.clear()
			for k in n:
				pp.append(c.pos + ad * (largo * 0.5 + 1.9 - (n - 1 - k) * PASO))
			ult = de
		while true:
			var q := de - ult
			q.y = 0.0
			if q.length() < PASO or q.dot(ad) <= 0.0:
				break
			ult += q.normalized() * PASO
			ult.y = c.pos.y
			pp.append(ult)
			pp.pop_front()
		var suelto := clampf(1.0 - c.elev * 2.0, 0.0, 1.0) if c.en_suelo else 0.0
		for k in n:
			var p: Vector3 = pp[k]
			var a: Vector3 = pp[maxi(k - 1, 0)]
			var b: Vector3 = pp[mini(k + 1, n - 1)]
			var y := t.altura(p.x, p.z, c.pos.y + 0.6)
			var f := Vector3(b.x - a.x, 0, b.z - a.z)
			f = f.normalized() if f.length_squared() > 0.0001 else ad
			var up := Vector3.UP if N != null else t.normal(p.x, p.z, c.pos.y + 0.6)
			var x := up.cross(f).normalized()
			# las de las puntas aparecen y se recogen
			var e := minf(clampf((n - 0.5 - k) / 2.0, 0.0, 1.0), clampf((k + 0.5) / 2.0, 0.0, 1.0)) * suelto
			if N == null and absf(y - c.pos.y) > 4.0:
				e = 0.0
			if N != null:
				var m: Transform3D = N.marco(p.z, p.x)
				mm.set_instance_transform(k, Transform3D(m.basis * Basis(x, up, x.cross(up)).scaled(Vector3.ONE * maxf(0.001, e)), m.origin + m.basis.y * 0.115 * e - cen))
				continue
			mm.set_instance_transform(k, Transform3D(Basis(x, up, x.cross(up)).scaled(Vector3.ONE * maxf(0.001, e)), Vector3(p.x, y + 0.115 * e, p.z) - c.pos))


# ------------------------------------------------------------------ los diez cerdos del camión

class Piara extends Node3D:
	const PISOS := [1.00, 2.12]
	const J0 := 1.29
	const TRAMO := 0.964
	const JX := 1.10
	## [piso, tramo, lado]: a un lado y a otro, al tresbolillo (los mismos huecos que hay en la chapa: pruebas/real/camion.py)
	const CERDOS := [[0, 0, 1.0], [0, 1, -1.0], [0, 2, 1.0], [0, 3, -1.0], [0, 4, 1.0], [1, 0, -1.0], [1, 1, 1.0], [1, 2, -1.0], [1, 3, 1.0], [1, 4, -1.0]]
	const RAZA := [0, 1, 0, 0, 1, 1, 0, 1, 0, 1]          # blanco o duroc
	const CUAL := [0, 0, 1, 2, 1, 2, 3, 3, 4, 4]          # qué número hace entre los de su raza
	var cab: Array = []

	func nuca(k: int) -> Vector3:
		var q: Array = CERDOS[k]
		return Vector3(float(q[2]) * (JX - 0.32), float(PISOS[q[0]]) + 0.645, J0 - TRAMO * (float(q[1]) + 0.5))

	func montar() -> void:
		var caja := AABB(Vector3(-1.8, 0.5, -4), Vector3(3.6, 3.2, 6))
		var R = load("res://scripts/Real.gd")
		for q: Array in [["cabeza", 5], ["cabeza2", 5], ["cuerpo", 10]]:
			var mm := Fig.tropa(self, R.malla("cerdo", q[0]), int(q[1]), caja)
			(get_child(-1) as MultiMeshInstance3D).material_override = R.material("cerdo")
			cab.append(mm)
		for k in 10:
			var n := nuca(k)
			var l := float(CERDOS[k][2])
			var duroc: bool = RAZA[k] == 1
			cab[2].set_instance_transform(k, Transform3D(Basis(Vector3.UP, l * PI * 0.5), Vector3(n.x - l * 0.42, float(PISOS[CERDOS[k][0]]) + 0.0, n.z)))
			var j := 0.90 + 0.05 * ((k * 7) % 3)
			cab[2].set_instance_color(k, Color(j * 0.66, j * 0.50, j * 0.40) if duroc else Color(j, j, j))
			cab[RAZA[k]].set_instance_color(CUAL[k], Color(j, j * (0.95 + 0.025 * (k % 3)), j * (0.93 + 0.03 * (k % 3))))

	func paso(v: float, c: CocheSim, t: float, y: float) -> void:
		position.y = y
		var pas := clampf(absf(v) / 20.0, 0.0, 1.0)
		var susto := clampf((c.golpe if c != null else 0.0) * 2.0, 0.0, 1.0)
		for k in 10:
			var l: float = CERDOS[k][2]
			var o := nuca(k)
			# asoman el morro, miran a los lados, olisquean y de vez en cuando se meten para dentro
			var fuera := 0.17 + 0.09 * sin(t * 0.7 + k * 2.3) + 0.05 * sin(t * 1.9 + k)
			fuera = lerpf(fuera, -0.10, susto)
			var gira := 0.34 * sin(t * 0.55 + k * 1.7) + l * 0.30 * pas          # con la carrera, la cara al viento
			var alza := -0.08 + 0.12 * sin(t * 1.3 + k * 2.9) + 0.04 * sin(t * 11.0 + k) * maxf(0.0, sin(t * 0.8 + k * 4.0))
			o += Vector3(l * fuera, 0.012 * sin(t * 6.0 + k * 1.3) * (1.0 + 2.0 * pas), 0)
			cab[RAZA[k]].set_instance_transform(CUAL[k], Transform3D(Basis(Vector3.UP, l * PI * 0.5 - gira) * Basis(Vector3.RIGHT, alza) * Basis(Vector3(0, 0, 1), 0.10 * sin(t * 0.9 + k)), o))
