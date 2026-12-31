class_name ModeloCoche
extends RefCounted
## Coches hechos a mano con bloques. Miran hacia +Z, origen en el suelo.
## Las piezas pintables llevan el alfa del color de vértice a 0: el shader las pinta con
## dos colores y un patrón (liso, degradado, franjas, dos tonos, rayo, cuadros, llamas, desierto) y les echa polvo.

const OSCURO := Color(0.09, 0.1, 0.12)
const CRISTAL := Color(0.1, 0.14, 0.19)
const GRIS := Color(0.36, 0.36, 0.38)
const CROMO := Color(0.78, 0.79, 0.8)
const ROJO := Color(0.75, 0.1, 0.07)
const FARO := Color(1, 0.95, 0.75)
const INTERIOR := Color(0.16, 0.13, 0.11)

const M := preload("res://scripts/Malla.gd")
const Clasico := preload("res://scripts/Clasico.gd")
const Fichas := preload("res://scripts/Fichas.gd")
const Piezas := preload("res://scripts/Piezas.gd")
const Avispon := preload("res://scripts/Avispon.gd")
const Bichos := preload("res://scripts/Bichos.gd")
const Patas := preload("res://scripts/Patas.gd")
const Locas := preload("res://scripts/Locas.gd")

static var _shader: Shader
static var _mat_ia: ShaderMaterial
static var _mat_rueda: ShaderMaterial
static var _mallas_ia := {}
static var _bases := {}           # carrocerías ya montadas (sin piezas): se copian en vez de volver a hacerse
static var _malla_bidon: ArrayMesh
static var _mat_fijo: StandardMaterial3D
static var _noche := 0.0
static var _polvo := Color(0.62, 0.48, 0.32)
static var _vivos: Array = []      # materiales de los coches de jugadores (WeakRef), para cambiarles la luz


## Cómo reciben la luz los coches (el mapa no cambia). Se elige en el menú o en el taller
const LUCES := ["REALISTA", "CÓMIC", "JUGUETE", "ACUARELA", "ARCADE"]
static var estilo := 2
static var _shader_toon: Shader
static var _mat_mapa: ShaderMaterial


static func poner_estilo(n: int) -> void:
	estilo = posmod(n, LUCES.size())
	for m in [_mat_ia, _mat_rueda] + _vivos.map(func(w): return w.get_ref()):
		if m != null:
			(m as ShaderMaterial).shader = shader()
			(m as ShaderMaterial).set_shader_parameter("estilo", estilo)


static func shader() -> Shader:
	return _toon() if estilo > 0 else _realista()


## El mismo shader con otra luz: la ambiente la pone él (sin degradados del cielo) y el sol entra a escalones.
## Cuesta menos que el realista: no hay reflejos ni luz especular física que calcular
static func _toon() -> Shader:
	if _shader_toon == null:
		var c := _realista().code
		c = c.replace("render_mode cull_disabled;", "render_mode cull_disabled, ambient_light_disabled;")
		c = c.replace("varying float pat;", """varying float pat;
varying float lustre;
varying float curva;
uniform int estilo = 1;
uniform float dentro = 0.0;
""")
		c = c.replace("	ALBEDO = mix(base, color_polvo, polvo);\n}", """	polvo *= 0.55;
	vec3 al = mix(base, color_polvo, polvo);
	// colores más vivos que los del desierto: es lo que los separa del fondo
	float lu = dot(al, vec3(0.3, 0.59, 0.11));
	al = max(mix(vec3(lu), al, estilo == 3 ? 1.1 : (estilo == 4 ? 1.45 : 1.3)), vec3(0.0));
	// nada llega a negro del todo: las gomas quedan en un azul pizarra que se lee bien
	al = max(al, mix(vec3(0.028, 0.03, 0.045), vec3(0.05, 0.045, 0.075), estilo == 3 ? 1.0 : 0.3)) ;
	if (estilo == 3) { al = mix(al, vec3(0.9, 0.86, 0.82), 0.1); }
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 rw = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz);
	// cromo y cristal de dibujo: tres franjas (cielo, horizonte oscuro y suelo) en vez de reflejo
	float espejo = FRONT_FACING ? smoothstep(0.93, 0.985, brillo) * step(0.5, COLOR.a) * (1.0 - step(0.73, COLOR.a) * step(COLOR.a, 0.78)) : 0.0;
	vec3 franja = rw.y > 0.24 ? vec3(0.62, 0.8, 1.0) : (rw.y > 0.04 ? vec3(0.95, 0.98, 1.0) : (rw.y > -0.12 ? vec3(0.13, 0.13, 0.18) : vec3(0.62, 0.47, 0.32)));
	al = mix(al, max(al, vec3(lu * 0.9 + 0.05)) * franja * 1.25, espejo * 0.85);
	vec3 amb = mix(vec3(0.5), vec3(0.13, 0.15, 0.26), noche) * (1.0 - 0.45 * dentro);
	float fr = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	// lo curva que es la chapa (1/m): en un panel plano y grande el brillo no puede encender la cara entera
	curva = smoothstep(0.03, 0.3, length(fwidth(NORMAL)) / max(1e-5, length(fwidth(VERTEX))));
	vec3 em;
	if (estilo == 1) {
		// CÓMIC: una sombra plana y azulada
		em = al * amb * vec3(0.5, 0.54, 0.98) * 1.1;
	} else if (estilo == 2) {
		// JUGUETE: plástico, con el borde encendido
		em = al * amb * (0.82 + 0.45 * step(0.35, nw.y)) + (al * 0.8 + 0.1) * smoothstep(0.62, 0.66, fr) * amb * 1.3 * step(-0.25, nw.y) * (0.35 + 0.65 * curva);
	} else if (estilo == 3) {
		// ACUARELA: sombras moradas que se funden con luces cálidas
		em = al * amb * mix(vec3(1.15, 0.7, 1.2), vec3(1.2, 1.35, 1.6), nw.y * 0.5 + 0.5) + vec3(0.6, 0.55, 0.85) * fr * fr * fr * amb * 0.7;
	} else {
		// ARCADE: casi sin sombra, más claro por arriba y con un canto de luz cálida
		em = al * amb * 2.1 * mix(0.6, 1.1, smoothstep(0.15, 1.5, lp.y)) + (al * 0.8 + vec3(0.3, 0.17, 0.03)) * smoothstep(0.64, 0.68, fr) * amb * 1.8;
	}
	if (COLOR.a > 0.72 && COLOR.a < 0.78) { em += base * (0.55 + noche * 1.6); }
	EMISSION = em;
	ALBEDO = al;
	METALLIC = 0.0;
	SPECULAR = 0.0;
	ROUGHNESS = 1.0;
	lustre = FRONT_FACING ? brillo * (1.0 - polvo) : 0.0;
}
void light() {
	float ndl = dot(NORMAL, LIGHT);
	float s = dot(NORMAL, normalize(LIGHT + VIEW));
	float t;
	float b = 0.0;
	if (estilo == 1) {
		// entre la luz y la sombra, trama de puntos como en los tebeos
		vec2 q = mat2(vec2(0.707, 0.707), vec2(-0.707, 0.707)) * FRAGCOORD.xy / max(3.0, VIEWPORT_SIZE.y / 150.0);
		float punto = length(fract(q) - 0.5);
		float k = smoothstep(0.02, 0.42, ndl);
		t = smoothstep(punto - 0.09, punto + 0.09, k * 0.95) * step(0.02, ndl) * 1.02;
		b = smoothstep(mix(0.9988, 0.988, curva), mix(0.9993, 0.991, curva), s) * 0.5 * step(0.35, lustre);
	} else if (estilo == 2) {
		t = 0.4 * smoothstep(-0.03, 0.02, ndl) + 0.55 * smoothstep(0.42, 0.46, ndl);
		b = smoothstep(mix(0.9982, 0.955, curva), mix(0.9990, 0.962, curva), s) * 0.8 * step(0.22, lustre);
	} else if (estilo == 3) {
		t = smoothstep(-0.55, 0.95, ndl) * 0.95;
	} else {
		t = 0.34 * smoothstep(0.3, 0.33, ndl);
		b = smoothstep(mix(0.9985, 0.98, curva), mix(0.9992, 0.985, curva), s) * 0.6 * step(0.35, lustre);
	}
	vec3 l = LIGHT_COLOR * ATTENUATION / PI;
	DIFFUSE_LIGHT += l * t;
	SPECULAR_LIGHT += l * b * SPECULAR_AMOUNT;
}""")
		_shader_toon = Shader.new()
		_shader_toon.code = c
		_shader_toon = Datos.cache_shader(_shader_toon)
	return _shader_toon


static func _realista() -> Shader:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = """
shader_type spatial;
render_mode cull_disabled;      // por las rendijas, los capós abiertos y las lunas rotas se ve el interior, no el paisaje
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform bool usar_custom = false;
uniform vec3 c1 : source_color = vec3(0.8, 0.2, 0.1);
uniform vec3 c2 : source_color = vec3(0.95, 0.95, 0.9);
uniform vec3 color_polvo : source_color = vec3(0.62, 0.48, 0.32);
uniform float patron = 0.0;
uniform float suciedad = 0.35;
uniform float noche = 0.0;
uniform vec3 paleta[16];
uniform vec3 medidas = vec3(-1.0);      // medio ancho, alto y medio largo (0 o menos: no se comprueba)
uniform float quemado = 0.0;        // 0..1: el morro se tizna con el fuego
uniform float muy_cerca = 0.0;      // ruedas: a menos de estos metros de la cámara tampoco se dibujan
varying vec3 lp;
varying vec3 p1;
varying vec3 p2;
varying float pat;
// color de la paleta con índices fijos: indexar un array uniforme con una variable rompe el shader en algunas gráficas
vec3 pal(float f) {
	int i = int(f + 0.5);
	if (i < 4) { if (i == 0) return paleta[0]; if (i == 1) return paleta[1]; if (i == 2) return paleta[2]; return paleta[3]; }
	if (i < 8) { if (i == 4) return paleta[4]; if (i == 5) return paleta[5]; if (i == 6) return paleta[6]; return paleta[7]; }
	if (i < 12) { if (i == 8) return paleta[8]; if (i == 9) return paleta[9]; if (i == 10) return paleta[10]; return paleta[11]; }
	if (i == 12) return paleta[12]; if (i == 13) return paleta[13]; if (i == 14) return paleta[14]; return paleta[15];
}
void vertex() {
	lp = VERTEX;
	if (usar_custom) {
		p1 = pal(INSTANCE_CUSTOM.r);
		p2 = pal(INSTANCE_CUSTOM.g);
		pat = INSTANCE_CUSTOM.b;
	} else {
		p1 = c1;
		p2 = c2;
		pat = patron;
	}
	// si la cámara está metida dentro de este coche, no se dibuja (si no, tapaba la pantalla entera).
	// Las medidas de los rivales van en los decimales de los colores: ancho, alto y, en la alfa, medio largo.
	vec3 dim = usar_custom ? vec3(fract(INSTANCE_CUSTOM.g) * 7.0, fract(INSTANCE_CUSTOM.r) * 16.0, INSTANCE_CUSTOM.a) : medidas;
	if (dim.z > 0.0) {
		vec3 cl = transpose(mat3(MODEL_MATRIX)) * (CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz);
		if (abs(cl.x) < dim.x + 0.4 && abs(cl.z) < dim.z + 0.4 && cl.y > -1.0 && cl.y < dim.y + 0.4) { VERTEX = vec3(0.0); }
	}
	if (muy_cerca > 0.0 && distance(CAMERA_POSITION_WORLD, MODEL_MATRIX[3].xyz) < muy_cerca) { VERTEX = vec3(0.0); }
}
void fragment() {
	vec4 tx = texture(atlas, UV);
	vec3 vc = COLOR.rgb * sqrt(COLOR.rgb);      // los colores de vértice van a ojo, en sRGB
	vec3 base = vc * tx.rgb;
	float brillo = tx.a;
	// polvo pegado abajo, a manchas (la textura hace de ruido)
	float polvo = smoothstep(1.05, 0.1, lp.y + (tx.g - 0.5) * 0.25) * suciedad;
	if (COLOR.a < 0.5) {
		float t = 0.0;
		int pid = int(pat + 0.5);
		if (pid == 1) { t = smoothstep(0.35, 1.7, lp.y); }
		else if (pid == 2) { t = step(abs(lp.x), 0.2) * step(0.05, abs(abs(lp.x) - 0.1) + 0.06); }
		else if (pid == 3) { t = step(1.12, lp.y); }
		else if (pid == 4) { t = step(abs(lp.y - 0.78 + lp.z * 0.12 + sin(lp.z * 3.0) * 0.06), 0.07); }
		else if (pid == 5) { t = mod(floor(lp.x * 3.0) + floor(lp.z * 3.0) + floor(lp.y * 3.0), 2.0); }
		else if (pid == 6) { float fl = 0.55 + 0.22 * sin(lp.x * 7.0 + lp.z * 2.0) + 0.12 * sin(lp.x * 17.0); t = step(lp.y + (lp.z - 1.0) * 0.35, fl) * step(-0.2, lp.z); }
		else if (pid == 7) { t = smoothstep(-2.0, 2.2, lp.z + sin(lp.y * 5.0) * 0.4); }
		base *= mix(p1, p2, clamp(t, 0.0, 1.0));
		METALLIC = 0.1;
		ROUGHNESS = mix(0.8, 0.24, brillo) + polvo * 0.6;
	} else {
		METALLIC = smoothstep(0.93, 0.99, brillo) * 0.85;
		ROUGHNESS = mix(0.95, 0.08, brillo) + polvo * 0.5;
		if (abs(COLOR.a - 0.75) < 0.03) { EMISSION = base * (0.12 + noche * 1.6); }
		polvo *= 0.75;
	}
	if (!FRONT_FACING) {
		// la chapa por dentro es oscura; velas, palas y lonas se ven por los dos lados
		base = COLOR.a < 0.5 ? vec3(0.022, 0.021, 0.02) : base * 0.6;
		METALLIC = 0.0;
		ROUGHNESS = 1.0;
	}
	if (quemado > 0.0) {
		float qz = smoothstep(-0.6, 1.3, lp.z + (tx.g - 0.5) * 0.6) * smoothstep(0.25, 0.75, lp.y / max(medidas.y, 0.5));
		float qq = clamp(quemado * 1.35 * qz, 0.0, 0.94);
		base = mix(base, vec3(0.012, 0.011, 0.012), qq);
		polvo *= 1.0 - qq;
		ROUGHNESS = mix(ROUGHNESS, 1.0, qq);
	}
	ALBEDO = mix(base, color_polvo, polvo);
}
"""
		_shader = Datos.cache_shader(_shader)
	return _shader


static func atlas() -> Texture2D:
	return load("res://texturas/coche.png")


static func _material(sucio: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader()
	m.set_shader_parameter("atlas", atlas())
	m.set_shader_parameter("suciedad", sucio)
	m.set_shader_parameter("noche", _noche)
	m.set_shader_parameter("estilo", estilo)
	m.set_shader_parameter("color_polvo", _polvo)
	return m


static func material_pintura(c1: Color, c2: Color, patron: int) -> ShaderMaterial:
	var m := _material(0.3)
	m.set_shader_parameter("c1", c1)
	m.set_shader_parameter("c2", c2)
	m.set_shader_parameter("patron", float(patron))
	_vivos = _vivos.filter(func(w): return w.get_ref() != null)
	_vivos.append(weakref(m))
	return m


const SERIOS := {"cazacarros": 0.62, "obus": 0.62, "torreon": 0.88, "torre_andante": 0.9, "escarabajo": 0.86, "moto_oruga": 0.8, "rodadiscos": 0.88}      # cuánto tira a verde oliva

## Pintura militar: el color elegido, apagado y tirando a oliva, mate, con desconchones y óxido. Nunca lleva luz de juguete
static func material_militar(c1: Color, c2: Color, patron: int, oliva := 0.62, verde := Color(0.33, 0.34, 0.2)) -> ShaderMaterial:
	var gris := c1.get_luminance()
	var m := _material(0.6)
	m.shader = _militar()
	m.set_shader_parameter("c1", c1.lerp(Color(gris, gris, gris), 0.45).lerp(verde, oliva))
	m.set_shader_parameter("c2", c2.lerp(Color(0.5, 0.46, 0.33), 0.6))
	m.set_shader_parameter("patron", float(patron))
	_militares = _militares.filter(func(w): return w.get_ref() != null)
	_militares.append(weakref(m))
	return m


static var _militares: Array = []
static var _shader_militar: Shader

static func _militar() -> Shader:
	if _shader_militar == null:
		var c := _realista().code
		c = c.replace("varying float pat;", """varying float pat;
float ruido(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(0.0, 57.0, 113.0, 170.0) + dot(i, vec3(1.0, 57.0, 113.0))) * 43758.5453);
	vec4 g = fract(sin(vec4(1.0, 58.0, 114.0, 171.0) + dot(i, vec3(1.0, 57.0, 113.0))) * 43758.5453);
	vec4 x = mix(h, g, f.x);
	vec2 y = mix(x.xz, x.yw, f.y);
	return mix(y.x, y.y, f.z);
}""")
		c = c.replace("	ALBEDO = mix(base, color_polvo, polvo);\n}", """	float n1 = ruido(lp * 2.3);
	float n2 = ruido(lp * 9.0 + 7.0);
	float n3 = ruido(vec3(lp.x * 7.0, lp.y * 0.9, lp.z * 7.0));
	if (COLOR.a < 0.5 && FRONT_FACING) {
		// tonos desiguales, chorretones hacia abajo y pintura saltada que deja ver el óxido
		base *= 0.78 + 0.34 * n1 + 0.12 * n2;
		base = mix(base, base * 0.55, smoothstep(0.6, 0.86, n3) * 0.6);
		float salta = smoothstep(0.7, 0.78, n1 * 0.42 + n2 * 0.62);
		base = mix(base, mix(vec3(0.16, 0.065, 0.03), vec3(0.3, 0.13, 0.05), n2), salta * 0.85);
		METALLIC = 0.05;
		ROUGHNESS = 0.82 - 0.12 * n2;
	} else {
		base *= 0.72 + 0.36 * n2;
		base = mix(base, vec3(0.2, 0.09, 0.045), smoothstep(0.62, 0.8, n1) * 0.35 * step(0.8, COLOR.a));
		ROUGHNESS = max(ROUGHNESS, 0.45);
	}
	polvo *= 1.25;
	ALBEDO = mix(base, color_polvo, clamp(polvo, 0.0, 0.85));
}""")
		_shader_militar = Shader.new()
		_shader_militar.code = c
		_shader_militar = Datos.cache_shader(_shader_militar)
	return _shader_militar


## Luz y polvo de la carrera: de noche brillan los faros, y la suciedad es del color de la arena de este mapa
static func ambiente(noche: float, polvo: Color) -> void:
	_noche = noche
	_polvo = polvo
	for m in [_mat_ia, _mat_rueda, _mat_mapa] + _vivos.map(func(w): return w.get_ref()) + _militares.map(func(w): return w.get_ref()):
		if m != null:
			(m as ShaderMaterial).set_shader_parameter("noche", noche)
			(m as ShaderMaterial).set_shader_parameter("color_polvo", polvo)


static func material_ia() -> ShaderMaterial:
	if _mat_ia == null:
		_mat_ia = _material(0.42)
		_mat_ia.set_shader_parameter("usar_custom", true)
		var pal := PackedVector3Array()
		for h in Datos.PALETA:
			var c := Color.html(h)
			var l := c.srgb_to_linear()
			pal.append(Vector3(l.r, l.g, l.b))
		_mat_ia.set_shader_parameter("paleta", pal)
	return _mat_ia


## Lo del mapa hecho con piezas de coche (iglesia, tiendas, contenedores…): siempre con luz normal
static func material_mapa() -> ShaderMaterial:
	if _mat_mapa == null:
		_mat_mapa = _material(0.0)
		_mat_mapa.shader = _realista()
	return _mat_mapa


static func material_rueda() -> ShaderMaterial:
	if _mat_rueda == null:
		_mat_rueda = _material(0.0)
		_mat_rueda.set_shader_parameter("muy_cerca", 1.9)
	return _mat_rueda


static var _ruedas_tipo := {}


## Neumático que lleva cada juego de ruedas: [cara (goma y llanta), banda de rodadura, hombro, tacos salientes]
const NEUMATICOS := {
	"serie": [0, "lisa", 0.9, 0], "mixtas": [8, "mixta", 0.88, 0], "taco": [2, "tacos", 0.9, 0], "balonas": [2, "tacos", 0.8, 0],
	"rally": [1, "mixta", 0.88, 0], "dakar": [1, "tacos", 0.88, 0], "carretilla": [7, "lisa", 0.85, 0], "tractor": [4, "tacos", 0.9, 12],
	"record": [3, "lisa", 0.93, 0], "avion": [0, "lisa", 0.78, 0], "macizas": [7, "lisa", 0.96, 0], "clavos_nieve": [8, "tacos", 0.88, 0],
	"slicks": [3, "lisa", 0.94, 0], "estrechas": [5, "mixta", 0.86, 0], "recauchutadas": [0, "mixta", 0.88, 0], "all_terrain": [2, "tacos", 0.88, 0],
	"balon_playa": [6, "balon", 0.55, 0], "camion": [9, "tacos", 0.92, 0]}


## Rueda en unidades: radio 1 y ancho ±0,5 (se estira al montarla). Con hombros redondos y la llanta metida hacia dentro.
static func malla_neumatico(id: String, lados := 16) -> ArrayMesh:
	var clave := "%s_%d" % [id, lados]
	if _ruedas_tipo.has(clave):
		return _ruedas_tipo[clave]
	var d: Array = NEUMATICOS.get(id, NEUMATICOS["mixtas"])
	var s := M.new()
	var banda: Rect2 = {"lisa": M.BANDA_LISA, "mixta": M.BANDA_MIXTA, "tacos": M.BANDA_TACOS, "balon": M.LISA}[d[1]]
	var hom: float = d[2]
	var filas := [[-0.5, hom - 0.04], [-0.44, lerpf(hom, 1.0, 0.65)], [-0.24, 1.0], [0.24, 1.0], [0.44, lerpf(hom, 1.0, 0.65)], [0.5, hom - 0.04]]
	if lados <= 12:
		filas = [[-0.5, hom - 0.04], [-0.38, 1.0], [0.38, 1.0], [0.5, hom - 0.04]]
	if d[1] == "balon":
		filas = [[-0.62, 0.35], [-0.5, 0.68], [-0.25, 0.93], [0.25, 0.93], [0.5, 0.68], [0.62, 0.35]]
	var pp := PackedVector3Array()
	var tt := PackedVector2Array()
	for f in filas:
		for i in lados + 1:
			var a := TAU * i / lados
			pp.push_back(Vector3(f[0], cos(a) * float(f[1]), sin(a) * float(f[1])))
			if d[1] == "balon":
				tt.push_back(M.uv(M.cara_rueda(6), 0.5 + 0.49 * cos(a) * float(f[1]), 0.5 + 0.49 * sin(a) * float(f[1])))
			else:
				tt.push_back(M.uv(banda, clampf(float(f[0]) + 0.5, 0.0, 1.0), absf(fposmod(float(i) / lados * 6.0, 2.0) - 1.0)))
	s.piel(pp, tt, lados + 1, filas.size(), Color.WHITE, Vector3(0, 0, 1))
	for k in filas.size():      # la costura comparte normal
		var n0: Vector3 = s.n[k * (lados + 1)]
		var n1: Vector3 = s.n[k * (lados + 1) + lados]
		s.n[k * (lados + 1)] = (n0 + n1).normalized()
		s.n[k * (lados + 1) + lados] = (n0 + n1).normalized()
	var cel := M.cara_rueda(int(d[0]))
	for lado in [-1.0, 1.0]:
		var i0: int = s.v.size()
		var r0 := hom - 0.04
		var anillos := [[r0, 0.5, 0.2], [0.6, 0.46, -0.5], [0.55, 0.27, -0.3], [0.0, 0.31, 0.0]]
		if lados <= 12:
			anillos = [[r0, 0.5, 0.2], [0.58, 0.44, -0.3], [0.0, 0.33, 0.0]]
		if d[1] == "balon":
			anillos = [[0.35, 0.62, 0.5], [0.0, 0.66, 0.0]]
		for an in anillos:
			for i in lados + 1:
				var a := TAU * i / lados
				var q := Vector3(0, cos(a), sin(a))
				s.v.push_back(Vector3(lado * float(an[1]), 0, 0) + q * float(an[0]))
				s.n.push_back((Vector3(lado, 0, 0) + q * float(an[2])).normalized())
				s.c.push_back(Color.WHITE)
				s.u.push_back(M.uv(cel, 0.5 - 0.5 * sin(a) * float(an[0]) * lado, 0.5 - 0.5 * cos(a) * float(an[0])))
		for j in anillos.size() - 1:
			for i in lados:
				var a0: int = i0 + j * (lados + 1) + i
				var e := a0 + lados + 1
				s._tri_ix(a0, a0 + 1, e, Vector3(lado, 0, 0) + (Vector3.ZERO if j != 1 else -(s.v[a0] as Vector3) * 0.3))
				if float(anillos[j + 1][0]) > 0.0:
					s._tri_ix(a0 + 1, e + 1, e, Vector3(lado, 0, 0) + (Vector3.ZERO if j != 1 else -(s.v[a0] as Vector3) * 0.3))
	if int(d[3]) > 0:
		# tacos de tractor en espiga
		var nt: int = d[3]
		for i in nt * 2:
			var a := TAU * i / (nt * 2.0)
			var lado := 1.0 if i % 2 == 0 else -1.0
			var q := Vector3(0, cos(a), sin(a))
			var t := Vector3(0, -sin(a), cos(a))
			M.co(s, q * 1.0 + Vector3(lado * 0.25, 0, 0), Vector3(0.27, 0, 0) + t * 0.1 * lado, q * 0.075, t * 0.045, Color(0.13, 0.125, 0.12), M.PLASTICO)
	var m: ArrayMesh = s.malla()
	m.surface_set_material(0, material_rueda())
	_ruedas_tipo[clave] = m
	return m


## Rueda según su tipo: un neumático, o las raras: carruaje (madera con radios), engranaje, tren, pinchos (cuchillas), cadenas
static func malla_rueda_tipo(tipo: String, lados := 16) -> ArrayMesh:
	if tipo == "normal" or tipo == "":
		return malla_neumatico("mixtas", lados)
	if tipo.begins_with("r_"):
		return Bichos.Dos.Real.rueda(tipo.substr(2)) if lados >= 14 else malla_neumatico("mixtas", lados)
	if NEUMATICOS.has(tipo):
		return malla_neumatico(tipo, lados)
	if _ruedas_tipo.has(tipo):
		return _ruedas_tipo[tipo]
	var s := M.new()
	var ejx := Vector3(1, 0, 0)
	if tipo == "pinchos" or tipo == "cadenas":
		var nm := malla_neumatico("all_terrain" if tipo == "pinchos" else "taco", 16)
		var ar := nm.surface_get_arrays(0)
		s.v = ar[Mesh.ARRAY_VERTEX]
		s.n = ar[Mesh.ARRAY_NORMAL]
		s.c = ar[Mesh.ARRAY_COLOR]
		s.u = ar[Mesh.ARRAY_TEX_UV]
		s.ix = ar[Mesh.ARRAY_INDEX]
	match tipo:
		"radios":
			# alta y estrecha: ocupa dos tercios del ancho de una normal
			Clasico.rueda(s, Vector3.ZERO, ejx, 1.0, 0.68, 20 if lados >= 14 else 12)
		"tablones":
			Bichos.Bombarda.rueda(s)
		"calesa":
			Bichos.Carruaje.rueda(s)
		"banda_blanca":
			Bichos.Dos.Mafia.rueda(s)
		"aro_gordo":
			Bichos.Dos.Marcha.rueda_gorda(s)
		"disco_tapado":
			Bichos.Dos.Futuro.disco(s)
		"carruaje":
			# aro de hierro, pinas de madera, radios torneados y buje
			for f in [[0.18, 1.0, 0.95, Color(0.35, 0.35, 0.37), M.METAL], [0.17, 0.95, 0.82, Color.WHITE, M.MADERA]]:
				for i in 20:
					var a0 := TAU * i / 20.0
					var a1 := TAU * (i + 1) / 20.0
					var p0 := Vector3(0, cos(a0), sin(a0))
					var p1 := Vector3(0, cos(a1), sin(a1))
					var w := ejx * float(f[0])
					s.cuad(p0 * f[1] - w, p1 * f[1] - w, p1 * f[1] + w, p0 * f[1] + w, f[3], f[4], p0)
					s.cuad(p0 * f[2] - w, p1 * f[2] - w, p1 * f[2] + w, p0 * f[2] + w, f[3], f[4], -p0)
					for lado in [-1.0, 1.0]:
						s.cuad(p0 * f[2] + w * lado, p1 * f[2] + w * lado, p1 * f[1] + w * lado, p0 * f[1] + w * lado, f[3], f[4], ejx * lado)
			for i in 10:
				var a := TAU * i / 10.0
				M.t(s, Vector3(0, cos(a), sin(a)) * 0.12, Vector3(0, cos(a), sin(a)) * 0.84, 0.055, 0.035, Color(0.85, 0.75, 0.6), 6, M.MADERA)
			M.t(s, Vector3(-0.4, 0, 0), Vector3(0.4, 0, 0), 0.17, 0.17, Color(0.7, 0.6, 0.5), 12, M.MADERA, M.METAL)
		"tren":
			# llanta de acero macizo con su pestaña, disco rojo y contrapeso
			M.t(s, Vector3(-0.5, 0, 0), Vector3(0.5, 0, 0), 1.0, 0.97, Color(0.7, 0.7, 0.73), 22, M.METAL, M.METAL)
			M.t(s, Vector3(-0.62, 0, 0), Vector3(-0.48, 0, 0), 1.13, 1.13, Color(0.55, 0.55, 0.58), 22, M.METAL, M.METAL)
			for lado in [-1.0, 1.0]:
				M.t(s, Vector3(lado * 0.5, 0, 0), Vector3(lado * 0.64, 0, 0), 0.82, 0.8, Color(0.3, 0.05, 0.04), 18, M.LISA, M.LISA)
				for i in 6:
					var a := TAU * i / 6.0
					M.co(s, Vector3(lado * 0.67, cos(a) * 0.48, sin(a) * 0.48), Vector3(0.04, 0, 0), Vector3(0, cos(a), sin(a)) * 0.33, Vector3(0, -sin(a), cos(a)) * 0.08, Color(0.8, 0.16, 0.1))
				M.t(s, Vector3(lado * 0.5, 0, 0), Vector3(lado * 0.8, 0, 0), 0.22, 0.18, Color(0.85, 0.85, 0.88), 12, M.METAL)
				M.co(s, Vector3(lado * 0.68, 0.62, 0), Vector3(0.06, 0, 0), Vector3(0, 0.14, 0), Vector3(0, 0, 0.32), Color(0.8, 0.16, 0.1))
		"engranaje":
			M.t(s, Vector3(-0.5, 0, 0), Vector3(0.5, 0, 0), 0.97, 0.97, Color(0.6, 0.6, 0.63), 20, M.METAL, M.OXIDO)
			for i in 16:
				var a := TAU * i / 16.0
				var c := Vector3(0, cos(a), sin(a))
				M.co(s, c * 1.06, Vector3(0.5, 0, 0), c * 0.12, Vector3(0, -sin(a), cos(a)) * 0.1, Color(0.66, 0.67, 0.7), M.METAL)
			for lado in [-1.0, 1.0]:
				M.t(s, Vector3(lado * 0.5, 0, 0), Vector3(lado * 0.56, 0, 0), 0.78, 0.76, Color(0.3, 0.3, 0.32), 18, M.METAL, M.METAL)
				for i in 5:
					var a := TAU * i / 5.0
					M.co(s, Vector3(lado * 0.57, cos(a) * 0.45, sin(a) * 0.45), Vector3(0.05, 0, 0), Vector3(0, cos(a), sin(a)) * 0.34, Vector3(0, -sin(a), cos(a)) * 0.09, Color(0.85, 0.62, 0.15))
				M.t(s, Vector3(lado * 0.5, 0, 0), Vector3(lado * 0.72, 0, 0), 0.24, 0.2, Color(0.85, 0.62, 0.15), 12, M.METAL)
		"pinchos":
			for lado in [-1.0, 1.0]:
				M.t(s, Vector3(lado * 0.3, 0, 0), Vector3(lado * 0.85, 0, 0), 0.24, 0.2, Color(0.35, 0.35, 0.37), 10, M.METAL)
				M.t(s, Vector3(lado * 0.85, 0, 0), Vector3(lado * 2.3, 0, 0), 0.13, 0.01, M.C_CROMO, 8)
				for k in 4:
					var a := k * TAU / 4.0 + PI / 4.0
					M.t(s, Vector3(lado * 0.5, cos(a) * 0.3, sin(a) * 0.3), Vector3(lado * 1.6, cos(a) * 0.42, sin(a) * 0.42), 0.08, 0.008, M.C_CROMO, 6)
		"cadenas":
			for i in 12:
				var a := TAU * i / 12.0
				var c := Vector3(0, cos(a), sin(a))
				var t := Vector3(0, -sin(a), cos(a))
				for k in 4:
					M.co(s, c * 1.02 + Vector3(-0.39 + k * 0.26, 0, 0), Vector3(0.1, 0, 0) + t * (0.05 if k % 2 == 0 else -0.05), c * 0.03, t * 0.035, M.C_CROMO)
			for lado in [-1.0, 1.0]:
				for i in 12:
					var a := TAU * i / 12.0
					M.co(s, Vector3(lado * 0.52, cos(a) * 0.8, sin(a) * 0.8), Vector3(0.02, 0, 0), Vector3(0, cos(a), sin(a)) * 0.03, Vector3(0, -sin(a), cos(a)) * 0.19, M.C_CROMO)
	var m: ArrayMesh = s.malla()
	if m.get_surface_count() > 0:
		m.surface_set_material(0, material_rueda())
	_ruedas_tipo[tipo] = m
	return m


## Garrafa de chapa: cuerpo con estampado en cruz, asa y tapón
static func garrafa(s: RefCounted, c: Vector3, girada := false) -> void:
	var rojo := Color(0.8, 0.13, 0.08)
	var t := Vector3(0.18, 0.4, 0.32) if not girada else Vector3(0.32, 0.4, 0.18)
	M.b(s, c, t, rojo)
	if not girada:
		for lado in [-1.0, 1.0]:
			for k in [-1.0, 1.0]:
				M.co(s, c + Vector3(lado * 0.09, 0, 0), Vector3(0.006, 0, 0), Vector3(0, 0.13, 0.1 * k), Vector3(0, -0.008 * k, 0.011), Color(0.6, 0.08, 0.05), M.LISA)
	else:
		for lado in [-1.0, 1.0]:
			for k in [-1.0, 1.0]:
				M.co(s, c + Vector3(0, 0, lado * 0.09), Vector3(0.011, -0.008 * k, 0), Vector3(0.1 * k, 0.13, 0), Vector3(0, 0, 0.006), Color(0.6, 0.08, 0.05), M.LISA)
	M.b(s, c + Vector3(0, 0.235, 0), Vector3(0.045, 0.045, 0.2) if not girada else Vector3(0.2, 0.045, 0.045), Color(0.12, 0.1, 0.1))
	M.t(s, c + (Vector3(0, 0.19, 0.12) if not girada else Vector3(0.12, 0.19, 0)), c + (Vector3(0, 0.26, 0.13) if not girada else Vector3(0.13, 0.26, 0)), 0.035, 0.035, Color(0.85, 0.75, 0.2), 8)


## Garrafa de gasolina (para el techo): cuerpo rojo, asa y tapón
static func malla_bidon() -> ArrayMesh:
	if _malla_bidon == null:
		var s := M.new()
		garrafa(s, Vector3.ZERO)
		_malla_bidon = s.malla()
		_malla_bidon.surface_set_material(0, material_rueda())
	return _malla_bidon


static func mat_fijo() -> StandardMaterial3D:
	if _mat_fijo == null:
		_mat_fijo = StandardMaterial3D.new()
		_mat_fijo.vertex_color_use_as_albedo = true
		_mat_fijo.roughness = 0.85
	return _mat_fijo


# ------------------------------------------------------------------ geometría

static func _tri(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color, fuera: Vector3) -> void:
	var n := (b - a).cross(c - a).normalized()
	if n.dot(fuera) < 0.0:
		var t := b
		b = c
		c = t
		n = -n
	# Godot: cara frontal en sentido horario visto desde fuera
	for p in [a, c, b]:
		s.set_normal(n)
		s.set_color(col)
		s.add_vertex(p)


## Caja orientada: centro c y medios ejes ex, ey, ez (vectores)
static func _caja_orientada(s: SurfaceTool, c: Vector3, ex: Vector3, ey: Vector3, ez: Vector3, col: Color) -> void:
	var p: Array = []
	for i in 8:
		p.append(c + ex * (1.0 if i & 1 else -1.0) + ey * (1.0 if i & 2 else -1.0) + ez * (1.0 if i & 4 else -1.0))
	for cara in [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]:
		_quad(s, p[cara[0]], p[cara[1]], p[cara[2]], p[cara[3]], col, c)


## Tubo de 12 lados entre a y b (radios ra y rb), con tapas
static func _tubo(s: SurfaceTool, a: Vector3, b: Vector3, ra: float, rb: float, col: Color) -> void:
	var eje := (b - a).normalized()
	var u := eje.cross(Vector3.UP if absf(eje.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := eje.cross(u)
	var n := 12
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		var d0 := u * cos(a0) + v * sin(a0)
		var d1 := u * cos(a1) + v * sin(a1)
		var sombra := 0.8 + 0.25 * maxf(0.0, (d0 + d1).normalized().dot(Vector3.UP))
		_quad(s, a + d0 * ra, a + d1 * ra, b + d1 * rb, b + d0 * rb, col * Color(sombra, sombra, sombra, 1.0), (a + b) * 0.5)
		_tri(s, a, a + d1 * ra, a + d0 * ra, col * 0.8, a - eje)
		_tri(s, b, b + d0 * rb, b + d1 * rb, col * 0.9, b + eje)


static func _quad(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, centro: Vector3) -> void:
	var fuera := (a + b + c + d) * 0.25 - centro
	_tri(s, a, b, c, col, fuera)
	_tri(s, a, c, d, col, fuera)


## Caja con el techo encogido: sf delante, sb detrás, ss a los lados (para parabrisas y lunetas)
static func bloque(s: SurfaceTool, c: Vector3, t: Vector3, col: Color, sf := 0.0, sb := 0.0, ss := 0.0, pintar := false) -> void:
	var hx := t.x * 0.5
	var hz := t.z * 0.5
	var y0 := c.y - t.y * 0.5
	var y1 := c.y + t.y * 0.5
	var k := Color(col.r, col.g, col.b, 0.0 if pintar else 1.0)
	var b0 := c + Vector3(-hx, -t.y * 0.5, -hz)
	var b1 := c + Vector3(hx, -t.y * 0.5, -hz)
	var b2 := c + Vector3(hx, -t.y * 0.5, hz)
	var b3 := c + Vector3(-hx, -t.y * 0.5, hz)
	var t0 := c + Vector3(-hx + ss, t.y * 0.5, -hz + sb)
	var t1 := c + Vector3(hx - ss, t.y * 0.5, -hz + sb)
	var t2 := c + Vector3(hx - ss, t.y * 0.5, hz - sf)
	var t3 := c + Vector3(-hx + ss, t.y * 0.5, hz - sf)
	_quad(s, b0, b1, b2, b3, k * Color(0.6, 0.6, 0.6, 1), c)
	_quad(s, t0, t1, t2, t3, k * Color(1.08, 1.08, 1.08, 1), c)
	_quad(s, b3, b2, t2, t3, k * Color(0.95, 0.95, 0.95, 1), c)
	_quad(s, b0, b1, t1, t0, k * Color(0.88, 0.88, 0.88, 1), c)
	_quad(s, b1, b2, t2, t1, k, c)
	_quad(s, b0, b3, t3, t0, k * Color(0.92, 0.92, 0.92, 1), c)


static func _pinta(s: RefCounted, c: Vector3, t: Vector3, sf := 0.0, sb := 0.0, ss := 0.0) -> void:
	M.b(s, c, t, Color.WHITE, sf, sb, ss, true)


## Cabina: chapa abajo, cristales en medio y techo (cada parte se puede quitar en el desguace)
static func _cabina(s: RefCounted, zc: float, largo: float, ancho: float, y0: float, alto: float, sf: float, sb: float, q: Array) -> float:
	var y_cr := y0 + alto * 0.28
	var alto_cr := alto * 0.55
	_pinta(s, Vector3(0, y0 + alto * 0.14, zc), Vector3(ancho, alto * 0.28, largo))
	var frac_f := sf * (alto_cr / alto)
	var frac_b := sb * (alto_cr / alto)
	if not q.has("cristales"):
		M.b(s, Vector3(0, y_cr + alto_cr * 0.5, zc), Vector3(ancho * 0.98, alto_cr, largo), CRISTAL, frac_f, frac_b, 0.06)
	else:
		for zz in [zc + largo * 0.5 - frac_f - 0.06, zc - largo * 0.5 + frac_b + 0.06]:
			for xx in [-ancho * 0.45, ancho * 0.45]:
				_pinta(s, Vector3(xx, y_cr + alto_cr * 0.5, zz), Vector3(0.08, alto_cr, 0.08))
	var y_t := y_cr + alto_cr
	if not q.has("techo"):
		_pinta(s, Vector3(0, y_t + alto * 0.08, zc - (sf - sb) * 0.5), Vector3(ancho * 0.94, alto * 0.16, largo - sf - sb), 0.05, 0.05, 0.04)
	if q.has("techo") or q.has("cristales"):
		# asientos a la vista
		M.b(s, Vector3(0.38, y0 + alto * 0.45, zc - 0.1), Vector3(0.5, 0.6, 0.5), INTERIOR)
		if not q.has("asiento"):
			M.b(s, Vector3(-0.38, y0 + alto * 0.45, zc - 0.1), Vector3(0.5, 0.6, 0.5), INTERIOR)
		if not q.has("traseros") and largo > 1.8:
			M.b(s, Vector3(0, y0 + alto * 0.4, zc - largo * 0.35), Vector3(ancho * 0.85, 0.5, 0.4), INTERIOR)
	return y_t + alto * 0.16


static func _puertas(s: RefCounted, zc: float, largo: float, ancho: float, y0: float, alto: float, q: Array) -> void:
	for lado in [-1.0, 1.0]:
		var x: float = lado * (ancho * 0.5 + 0.015)
		if q.has("puertas"):
			M.b(s, Vector3(x * 0.98, y0 + alto * 0.5, zc), Vector3(0.04, alto * 0.8, largo * 0.85), INTERIOR)
		else:
			_pinta(s, Vector3(x, y0 + alto * 0.5, zc), Vector3(0.03, alto * 0.86, largo * 0.88))
			M.b(s, Vector3(x * 1.006, y0 + alto * 0.5, zc), Vector3(0.02, alto * 0.86, 0.025), OSCURO)
			M.b(s, Vector3(x * 1.01, y0 + alto * 0.65, zc + largo * 0.18), Vector3(0.03, 0.05, 0.16), CROMO)


static func _morro(s: RefCounted, z_frente: float, ancho: float, y: float, q: Array) -> void:
	for xx in [-ancho * 0.33, ancho * 0.33]:
		M.b(s, Vector3(xx, y, z_frente + 0.01), Vector3(0.3, 0.16, 0.04), FARO)
	M.b(s, Vector3(0, y - 0.02, z_frente + 0.012), Vector3(ancho * 0.36, 0.16, 0.03), OSCURO)
	if not q.has("paragolpes"):
		M.b(s, Vector3(0, y - 0.22, z_frente + 0.08), Vector3(ancho * 1.02, 0.14, 0.16), GRIS)


static func _cola(s: RefCounted, z_cola: float, ancho: float, y: float, q: Array) -> void:
	for xx in [-ancho * 0.38, ancho * 0.38]:
		M.b(s, Vector3(xx, y, z_cola - 0.01), Vector3(0.26, 0.12, 0.04), ROJO)
	if not q.has("paragolpes"):
		M.b(s, Vector3(0, y - 0.2, z_cola - 0.08), Vector3(ancho * 1.02, 0.14, 0.16), GRIS)


static func _motor_visto(s: RefCounted, zc: float, y: float, cfg: Dictionary) -> void:
	M.b(s, Vector3(0, y + 0.18, zc), Vector3(0.62, 0.36, 0.6), Color.WHITE, 0.0, 0.0, 0.05, false, M.MOTOR)
	for xx in [-0.36, 0.36]:
		for k in 3:
			M.t(s, Vector3(xx * 0.85, y + 0.22, zc - 0.2 + k * 0.2), Vector3(xx * 1.15, y + 0.02, zc - 0.24 + k * 0.2), 0.035, 0.035, Color(0.55, 0.4, 0.3), 6, M.METAL)
	M.t(s, Vector3(0, y + 0.36, zc), Vector3(0, y + 0.46, zc), 0.16, 0.16, CROMO, 12, M.CROMO_C, M.METAL)
	var i := 0
	for p in cfg.get("slots", []):
		if p == "":
			continue
		var c := Vector3(-0.3 + (i % 4) * 0.2, y + 0.46 + (i / 4) * 0.12, zc + 0.16)
		if str(p).contains("turbo") or p == "compresor":
			M.t(s, c + Vector3(-0.06, 0, 0), c + Vector3(0.06, 0, 0), 0.1, 0.1, Color(0.75, 0.75, 0.78), 12, M.METAL)
			M.t(s, c + Vector3(0.06, 0, 0), c + Vector3(0.1, 0, 0), 0.06, 0.075, Color(0.05, 0.05, 0.05), 10)
		elif p == "nitro":
			M.t(s, c + Vector3(0, 0, -0.14), c + Vector3(0, 0, 0.14), 0.07, 0.07, Color(0.15, 0.35, 0.8), 10)
		else:
			M.b(s, c, Vector3(0.15, 0.14, 0.18), Color(0.6, 0.52, 0.42))
		i += 1


# ------------------------------------------------------------------ carrocerías

## Cuánto sube la carrocería por nivel de suspensión (los que no tienen, no suben)
const SIN_SUSP := ["cosechadora", "camion_minero", "tanque_ligero", "tanque_medio", "tanque_pesado", "moto_engranaje", "avispon", "transformer",
	"cernicalo", "trasatlantico", "tanque_tortuga", "tanque_tetera", "record_plata", "cazacarros", "obus", "torreon", "carro_caballos", "testudo", "bombarda", "barco_pirata", "golfista", "moto_oruga", "torre_andante", "escarabajo", "aerotaxi", "bolido", "paso_palio", "grua", "topo", "tienda", "choque", "lancha", "ferry", "patera", "giganta", "trio", "teteria", "heladero", "castanas", "burros", "hinchable", "scooter", "pedales", "templo", "elefante", "elefante_acero", "carroza", "altavoces", "cuna", "cuadriga", "acorazado", "bote"]
## Tamaño de la rueda según el neumático
const TAM_RUEDA := {"balonas": 1.18, "macizas": 0.9, "avion": 1.1, "carretilla": 0.55, "carruaje": 1.7, "oruga": 1.05, "oruga_gigante": 1.6, "tren": 1.1, "tractor": 1.5, "lunar": 1.08, "palas": 1.2, "panal": 1.03}
const DE_CAMION := ["camion", "cisterna", "autobus", "camion_minero", "camion_cerdos", "ring_sumo"]


## Aparta los ejes para que las ruedas de radio r no se toquen. Devuelve [z de cada rueda, radio que cabe]
static func separa_ejes(zs: Array, r: float, largo: float) -> Array:
	var ejes: Array = []
	for z in zs:
		if not ejes.any(func(q): return absf(q - z) < 0.05):
			ejes.append(z)
	if ejes.size() < 2:
		return [zs, r]
	ejes.sort()
	var viejos := ejes.duplicate()
	var cabe := largo + r * 0.5
	r = minf(r, (cabe / (ejes.size() - 1) - 0.05) / 2.06)
	var hueco := r * 2.06 + 0.05
	for _v in 40:
		var quieto := true
		for i in ejes.size() - 1:
			var falta: float = hueco - (ejes[i + 1] - ejes[i])
			if falta > 0.002:
				ejes[i] -= falta * 0.5
				ejes[i + 1] += falta * 0.5
				quieto = false
		if quieto:
			break
	# si se ha salido más por un lado que por el otro, se centra
	var de_mas := maxf(0.0, ejes[-1] - cabe * 0.5) - maxf(0.0, -cabe * 0.5 - ejes[0])
	for i in ejes.size():
		ejes[i] -= de_mas
	var nuevos: Array = []
	for z in zs:
		for i in viejos.size():
			if absf(viejos[i] - z) < 0.05:
				nuevos.append(ejes[i])
				break
	return [nuevos, r]


## Puntas del amortiguador de la rueda p: [en el chasis, en el buje]
static func anclaje(p: Vector3, info: Dictionary) -> Array:
	var r0: float = info["radio_base"]
	var d := signf(p.x) if absf(p.x) > 0.01 else 0.0
	var xb := absf(p.x) - float(info["ancho_rueda"]) * 0.5 - 0.1
	return [Vector3(d * (xb - 0.12), r0 + 0.3 + float(info["sube"]), p.z), Vector3(d * xb, p.y + 0.02, p.z)]


## Cuánto crece la rueda respecto a la de serie del coche
static func _mult_rueda(cfg: Dictionary) -> float:
	return float(TAM_RUEDA.get(cfg.get("ruedas", "serie"), 1.0)) * (1.9 if int((cfg.get("niv", {}) as Dictionary).get("monster", 0)) > 0 else 1.0)


## Carrocería pelada (sin piezas): se monta una vez por tipo y luego se copia
static func _base(cfg: Dictionary, detalle: bool) -> Array:
	var tipo: String = cfg.get("carroceria", "utilitario")
	var mult := _mult_rueda(cfg)
	var rr := 0.0
	var q: Array = (cfg.get("quitado", []) as Array).duplicate() if detalle else []
	q.sort()
	var clave := "%s|%s|%s" % [tipo, detalle, ",".join(q)]
	if bool(cfg.get("_vivo", false)):
		clave += "|v"
	if q.has("capo") or tipo == "buggy":
		clave += "|" + ",".join(cfg.get("slots", []))
	if mult > 1.001:
		clave += "|r%.2f" % mult
		if Fichas.CON_FICHA.has(tipo):
			rr = float(Fichas.ficha(tipo)["r"]) * mult
	if not _bases.has(clave):
		var sb := M.new()
		sb.simple = not detalle
		var inf := {}
		if Fichas.CON_FICHA.has(tipo):
			inf = Fichas.monta(sb, tipo, q, detalle, rr)
			if rr > 0.0:
				inf["sube_arco"] = Fichas.ficha_rueda(tipo, rr)["_sube"]
			if q.has("capo"):
				var F := Fichas.ficha(tipo)
				var zb: float = F["cab"]["zb"] if F.has("cab") else 0.4
				var zm := (float(F["L"]) * 0.5 + zb) * 0.5
				_motor_visto(sb, zm, Fichas.K._interp(F["borde"], zm) - 0.42, cfg)
		else:
			inf = _cuerpo_base(sb, cfg, q, detalle)
		_bases[clave] = [sb, inf]
	return [_bases[clave][0], (_bases[clave][1] as Dictionary).duplicate(true)]


## Construye la carrocería con todo lo que lleva y devuelve dónde van ruedas, escapes, torreta, techo...
static func _cuerpo(s: RefCounted, cfg: Dictionary, detalle: bool) -> Dictionary:
	var bs := _base(cfg, detalle)
	var info: Dictionary = bs[1]
	var tipo: String = cfg.get("carroceria", "utilitario")
	var rd: String = cfg.get("ruedas", "serie")
	var r0: float = info["radio"]
	var r: float = r0 * float(TAM_RUEDA.get(rd, 1.0))
	info["radio_base"] = r0
	var visual := str(Datos.ruedas(rd).get("visual", rd))
	if info.has("rueda_fija"):
		# lleva las suyas de serie: las compradas no le caben
		visual = info["rueda_fija"]
		r = r0
		cfg = cfg.duplicate()
		cfg["ruedas"] = "serie"
	if DE_CAMION.has(tipo) and visual in ["serie", "mixtas", "recauchutadas", "taco", "all_terrain"]:
		visual = "camion"
	elif info.has("rueda_real") and rd == "serie":
		visual = info["rueda_real"]
	info["rueda_tipo"] = visual
	var niv: Dictionary = cfg.get("niv", {})
	var monster := int(niv.get("monster", 0)) > 0
	if monster:
		r *= 1.9
	# seis, ocho ruedas… con ruedas grandes se metían unas dentro de otras: los ejes se separan y, si no caben, la rueda se queda en lo que cabe
	var sep := separa_ejes((info["ruedas"] as Array).map(func(p): return p.z), r, float(info["largo"]))
	r = sep[1]
	for k in (info["ruedas"] as Array).size():
		info["ruedas"][k].z = sep[0][k]
	var gorda := r > r0 * 1.12 and not SIN_SUSP.has(tipo)
	# la carrocería sube lo justo para que la rueda quepa entera: las que tienen paso de rueda lo agrandan y las demás suben el doble
	var sube := maxf(0.0, r - r0) * (1.0 if tipo in ["buggy", "moto_engranaje", "avispon", "tren_bruja", "record_plata"] else 2.0)
	if info.has("sube_arco"):
		sube = info["sube_arco"]
	if visual == "arana":
		sube = 0.85
	if monster:
		sube = maxf(sube, (r - r0) * 1.3 + 0.35)
	var alza := 0.0 if SIN_SUSP.has(tipo) else 0.03 * float(niv.get("suspension", 0))
	s.suma(bs[0], Transform3D(Basis(), Vector3(0, sube + alza, 0)))
	if detalle:
		var ad := M.new()
		Fichas.adhesivos(ad, tipo, int(cfg.get("_dorsal", hash(str(cfg.get("c1", "")) + tipo) % 97)), cfg.get("quitado", []))
		if not ad.vacia():
			s.suma(ad, Transform3D(Basis(), Vector3(0, sube + alza, 0)))
	var con_patas := sube > 0.05 and visual != "arana"
	sube += alza
	var ruedas: Array = []
	for p in info["ruedas"]:
		var x: float = p.x * (1.0 + (0.22 if monster else 0.0))
		if (gorda or monster) and Fichas.CON_FICHA.has(tipo):
			x += signf(p.x) * float(info["ancho_rueda"]) * (0.55 if monster else 0.3)      # las ruedas enormes asoman por fuera de la aleta
		ruedas.append(Vector3(x, r * float(info["r_ruedas"][ruedas.size()]) if info.has("r_ruedas") else r, p.z))
	info["ruedas"] = ruedas
	info["radio"] = r
	info["sube"] = sube
	if monster:
		info["ancho_rueda"] = float(info["ancho_rueda"]) * 1.9
	info["techo"] = float(info["techo"]) + sube
	var esc: Array = []
	for e in info["escapes"]:
		esc.append(e + Vector3(0, sube, 0))
	info["escapes"] = esc
	var rt: String = info.get("rueda_tipo", "normal")
	if info.get("orugas_propias", false) or info.get("camina", false):
		info["ruedas_visibles"] = false
		rt = "propias"
	if rt == "arana":
		info["ruedas_visibles"] = false
		info["y_patas"] = r + sube * 0.92
		info["patas"] = Patas.arana(info)
		if not cfg.has("_susp_viva") and not cfg.get("_patas_vivas", false):
			Patas.estatica(s, info["patas"])
	elif rt == "oruga" or rt == "oruga_g" or rt == "oruga_t" or rt == "ninguna" or rt == "falda":
		info["ruedas_visibles"] = false
		var zs: Array = []
		for p in ruedas:
			zs.append(p.z)
		var z0: float = zs.min() - r
		var z1: float = zs.max() + r
		for lado in [-1.0, 1.0]:
			var xo: float = absf(ruedas[0].x) * lado
			if rt == "falda":
				continue
			if rt == "oruga_t":
				# oruga en cuña: rueda motriz enorme detrás, rueda pequeña delante, tacos de acero
				var rg2 := r * 1.55
				var rp2 := r * 0.6
				var zt := z0 + rg2 * 0.5
				var zd := z1 - rp2 * 0.3
				M.t(s, Vector3(xo - lado * 0.3, rg2, zt), Vector3(xo + lado * 0.3, rg2, zt), rg2, rg2, Color(0.12, 0.12, 0.11))
				M.t(s, Vector3(xo - lado * 0.3, rp2, zd), Vector3(xo + lado * 0.3, rp2, zd), rp2, rp2, Color(0.12, 0.12, 0.11))
				M.t(s, Vector3(xo + lado * 0.31, rg2, zt), Vector3(xo + lado * 0.36, rg2, zt), rg2 * 0.55, rg2 * 0.55, Color(0.8, 0.55, 0.1))
				M.t(s, Vector3(xo + lado * 0.31, rp2, zd), Vector3(xo + lado * 0.36, rp2, zd), rp2 * 0.55, rp2 * 0.55, Color(0.8, 0.55, 0.1))
				# banda de arriba y de abajo uniendo las dos ruedas
				for yy in [[rg2 * 2.0 - 0.06, rp2 * 2.0 - 0.06], [0.06, 0.06]]:
					var pa := Vector3(xo, yy[0], zt)
					var pb := Vector3(xo, yy[1], zd)
					s.cuad(pa + Vector3(-0.3, 0, 0), pa + Vector3(0.3, 0, 0), pb + Vector3(0.3, 0, 0), pb + Vector3(-0.3, 0, 0), Color.WHITE, M.BANDA_TACOS, Vector3(0, 1 if yy[0] > 1.0 else -1, 0))
				var kz := zt
				while kz < zd:
					var kk := (kz - zt) / maxf(0.01, zd - zt)
					M.b(s, Vector3(xo, 0.05, kz), Vector3(0.64, 0.12, 0.14), Color(0.5, 0.5, 0.52))
					M.b(s, Vector3(xo, lerpf(rg2 * 2.0, rp2 * 2.0, kk), kz), Vector3(0.64, 0.12, 0.14), Color(0.5, 0.5, 0.52))
					kz += 0.38
				continue
			if rt == "oruga_g":
				# oruga de excavadora minera: ancha, alta, con zapatas enormes y ruedas amarillas
				xo = (absf(ruedas[0].x) + 0.25) * lado
				M.oruga(s, xo, 0.8, M.perfil_oruga(z0, z1, r), 0.12)
				for k in 5:
					var zr2 := lerpf(z0 + r * 0.95, z1 - r * 0.95, k / 4.0)
					M.t(s, Vector3(xo + lado * 0.38, r * 0.9, zr2), Vector3(xo + lado * 0.46, r * 0.9, zr2), r * 0.62, r * 0.6, Color.WHITE, 14, M.METAL, M.cara_rueda(4))
				M.b(s, Vector3(xo, r * 2.0 + 0.1, (z0 + z1) * 0.5), Vector3(0.86, 0.06, z1 - z0 - 0.2), Color(0.95, 0.72, 0.12))
				continue
			if rt == "oruga":
				# oruga con sus zapatas y las ruedas de rodadura
				M.oruga(s, xo, 0.42, M.perfil_oruga(z0, z1, r), 0.07)
				var nr := maxi(3, int((z1 - z0) / (r * 1.25)))
				for k in nr:
					var zr := lerpf(z0 + r * 0.95, z1 - r * 0.95, float(k) / (nr - 1))
					M.t(s, Vector3(xo + lado * 0.2, r * 0.85, zr), Vector3(xo + lado * 0.245, r * 0.85, zr), r * 0.6, r * 0.58, Color.WHITE, 12, M.METAL, M.cara_rueda(0))
			else:
				# coche del futuro: toberas que escupen fuego en vez de ruedas
				for p in ruedas:
					if signf(p.x) == lado:
						M.b(s, Vector3(p.x * 0.85, r * 0.9, p.z), Vector3(0.45, 0.3, 0.6), Color(0.2, 0.2, 0.24), 0.08, 0.08, 0.08)
						M.b(s, Vector3(p.x * 0.85, r * 0.72, p.z), Vector3(0.32, 0.06, 0.45), Color(1.0, 0.55, 0.1))
		if rt == "falda":
			# aerodeslizador: faldón de goma negra alrededor y un ventilador enorme detrás
			var lf: float = float(info["largo"]) + 0.3
			var af: float = float(info["ancho"]) + 0.35
			M.b(s, Vector3(0, r * 0.55, 0), Vector3(af, r * 1.1, lf), Color(0.06, 0.06, 0.06), 0.3, 0.3, 0.12)
			M.b(s, Vector3(0, r * 1.15, 0), Vector3(af + 0.08, 0.12, lf + 0.08), Color(0.2, 0.2, 0.22))
			var zv := -lf * 0.5 + 0.25
			var yv: float = float(info["techo"]) * 0.75
			M.b(s, Vector3(0, yv, zv), Vector3(1.7, 1.7, 0.18), Color(0.3, 0.3, 0.33))
			M.b(s, Vector3(0, yv, zv), Vector3(1.45, 1.45, 0.2), Color(0.06, 0.06, 0.07))
			for k in 3:
				var a := k * TAU / 3.0
				M.b(s, Vector3(sin(a) * 0.35, yv + cos(a) * 0.35, zv - 0.02), Vector3(0.2, 0.7, 0.04), Color(0.75, 0.75, 0.78))
			M.b(s, Vector3(0, yv, zv), Vector3(0.22, 0.22, 0.3), Color(0.8, 0.2, 0.1))
			M.b(s, Vector3(0, yv * 0.5, zv + 0.2), Vector3(0.15, yv, 0.15), GRIS)
	elif rt != "propias":
		info["ruedas_visibles"] = true
	info["con_patas"] = con_patas and info.get("ruedas_visibles", true)
	if con_patas and not cfg.get("_susp_viva", false):
		# amortiguadores con su muelle y ejes a la vista entre la carrocería y las ruedas
		for p in ruedas:
			var an := anclaje(p, info)
			if detalle:
				M.amortiguador(s, an[0], an[1])
			M.t(s, Vector3(p.x * 0.05, r + 0.04, p.z), Vector3(p.x * 0.92, r, p.z), 0.05, 0.05, GRIS, 6)
	if detalle:
		_extras(s, pelado(cfg) if bool(cfg.get("limpio", false)) else cfg, info)
	if str(cfg.get("carroceria", "")) == "chiquitin":
		Bichos.Dos.Juguete.encoge(s, info)
	return info


## El coche sin nada puesto encima (botón COCHE LIMPIO): las piezas siguen funcionando, pero no se ven. Los remolques sí, que ocupan sitio
static func pelado(cfg: Dictionary) -> Dictionary:
	var c := cfg.duplicate()
	var niv := {}
	for k: String in cfg.get("niv", {}):
		niv[k] = int(cfg["niv"][k]) if Datos.REMOLQUES.has(k) and not k.begins_with("pack_") or k in ["enganche_doble", "enganche_seis", "monster"] else 0
	c["niv"] = niv
	c["garrafas"] = []
	c["repuestos"] = 0
	c["arma"] = ""
	c["slots"] = []
	return c


static func _cuerpo_base(s: RefCounted, cfg: Dictionary, q: Array, detalle: bool) -> Dictionary:
	var tipo: String = cfg.get("carroceria", "utilitario")
	var su := 0.0
	var r := 0.4
	var info := {"ruedas": [], "radio": r, "ancho_rueda": 0.3, "techo": 1.5, "escapes": [], "largo": 3.8, "ancho": 1.7}
	match tipo:
		"berlina31":
			info = Clasico.cuerpo(s, q, detalle)
			if q.has("capo"):
				_motor_visto(s, 1.2, 0.62, cfg)
			return info
		"buggy":
			r = 0.5
			var y0 := 0.5
			var tub := Color(0.13, 0.135, 0.15)
			# bañera: suelo de chapa, morro y pontones con curva
			M.b(s, Vector3(0, y0, 0.0), Vector3(1.3, 0.1, 3.1), GRIS, 0, 0, 0, false, M.DIAMANTE)
			M.b(s, Vector3(0, y0 + 0.24, 1.32), Vector3(0.95, 0.4, 0.95), Color.WHITE, 0.45, 0.0, 0.12, true)
			for xx in [-0.66, 0.66]:
				M.b(s, Vector3(xx, y0 + 0.2, -0.12), Vector3(0.28, 0.32, 1.7), Color.WHITE, 0.3, 0.25, 0.05, true)
			M.b(s, Vector3(0, y0 + 0.5, 0.72), Vector3(1.05, 0.12, 0.3), Color.WHITE, 0.12, 0.0, 0.06, true)
			# jaula de tubos
			for xx in [-1.0, 1.0]:
				var a := Vector3(xx * 0.58, y0 + 0.12, 0.85)
				var b := Vector3(xx * 0.5, y0 + 1.12, 0.35)
				var c := Vector3(xx * 0.5, y0 + 1.15, -0.6)
				var d := Vector3(xx * 0.55, y0 + 0.4, -1.62)
				M.t(s, a, b, 0.034, 0.034, tub, 8)
				M.t(s, b, c, 0.034, 0.034, tub, 8)
				M.t(s, c, d, 0.034, 0.034, tub, 8)
				M.t(s, c, Vector3(xx * 0.6, y0 + 0.1, -0.7), 0.034, 0.034, tub, 8)
				M.t(s, a, Vector3(xx * 0.38, y0 + 0.2, 1.7), 0.03, 0.03, tub, 8)
				M.t(s, d, Vector3(xx * 0.5, y0 + 0.05, -1.6), 0.03, 0.03, tub, 8)
				M.t(s, b, Vector3(xx * 0.6, y0 + 0.35, -0.65), 0.022, 0.022, tub, 6)
				# amortiguadores con muelle amarillo y brazos de suspensión
				for zz in [1.25, -1.2]:
					var p0 := Vector3(xx * 0.45, y0 + 0.62, zz * 0.86)
					var p1 := Vector3(xx * 0.78, y0 + 0.02, zz)
					M.t(s, p0, p1, 0.022, 0.022, CROMO, 6)
					M.t(s, p0.lerp(p1, 0.15), p0.lerp(p1, 0.7), 0.05, 0.05, Color(0.95, 0.7, 0.1), 8)
					M.t(s, Vector3(xx * 0.4, y0 - 0.02, zz * 0.85), Vector3(xx * 0.85, y0, zz), 0.03, 0.025, tub, 6)
			for zz in [[0.35, 1.12], [-0.6, 1.15]]:
				M.t(s, Vector3(-0.5, y0 + zz[1], zz[0]), Vector3(0.5, y0 + zz[1], zz[0]), 0.034, 0.034, tub, 8)
			M.t(s, Vector3(-0.55, y0 + 0.4, -1.62), Vector3(0.55, y0 + 0.4, -1.62), 0.034, 0.034, tub, 8)
			M.t(s, Vector3(-0.5, y0 + 1.15, -0.6), Vector3(0.6, y0 + 0.1, -0.7), 0.025, 0.025, tub, 6)
			M.b(s, Vector3(0, y0 + 1.17, -0.12), Vector3(0.98, 0.03, 0.9), Color.WHITE, 0.0, 0.0, 0.0, true)
			Fichas.K.asiento(s, Vector3(0.26, y0 + 0.08, -0.1), Color(0.5, 0.12, 0.1))
			if not q.has("asiento"):
				Fichas.K.asiento(s, Vector3(-0.26, y0 + 0.08, -0.1), Color(0.5, 0.12, 0.1))
			M.piloto(s, Vector3(0.26, y0 + 0.14, -0.04), Color(0.7, 0.15, 0.1), Color(0.95, 0.8, 0.15))
			_motor_visto(s, -1.15, y0 + 0.08, cfg)
			for xx in [-0.24, 0.24]:
				M.t(s, Vector3(xx, y0 + 0.42, 1.62), Vector3(xx, y0 + 0.42, 1.7), 0.1, 0.1, FARO, 12)
				M.t(s, Vector3(xx, y0 + 1.27, 0.32), Vector3(xx, y0 + 1.27, 0.42), 0.09, 0.09, FARO, 12)
				M.b(s, Vector3(xx * 1.9, y0 + 0.4, -1.68), Vector3(0.16, 0.08, 0.03), ROJO)
				M.t(s, Vector3(xx, y0 + 0.3, -1.35), Vector3(xx * 1.2, y0 + 0.62, -1.8), 0.045, 0.06, CROMO, 8)
			M.t(s, Vector3(-0.5, y0 + 1.15, -0.6), Vector3(-0.55, y0 + 2.1, -0.75), 0.008, 0.005, OSCURO, 5)
			M.b(s, Vector3(-0.68, y0 + 1.98, -0.73), Vector3(0.26, 0.17, 0.012), Color(1.0, 0.5, 0.05))
			info["techo"] = y0 + 1.2
			info["ruedas"] = [Vector3(0.95, r, 1.25), Vector3(-0.95, r, 1.25), Vector3(1.0, r, -1.2), Vector3(-1.0, r, -1.2)]
			info["escapes"] = [Vector3(0.29, y0 + 0.64, -1.84), Vector3(-0.29, y0 + 0.64, -1.84)]
			info["ancho_rueda"] = 0.42
			info["largo"] = 3.4
			info["ancho"] = 1.6
		"camion":
			# camión de asistencia: cabina avanzada, caja con lona, depósitos y ruedas de repuesto
			r = 0.6
			var y0 := 0.95
			info["techo"] = _cabina_camion(s, 2.55, 1.85, 2.34, y0 - 0.1, 2.25, q, detalle)
			for xx in [-0.5, 0.5]:
				M.b(s, Vector3(xx, y0 - 0.05, -0.6), Vector3(0.16, 0.26, 5.6), OSCURO)
			M.b(s, Vector3(0, y0 + 0.2, -1.15), Vector3(2.36, 0.24, 4.6), Color.WHITE, 0, 0, 0, true)
			M.redonda(s, Vector3(0, y0 + 1.42, -1.15), Vector3(2.36, 2.2, 4.6), 0.12, Color(0.93, 0.92, 0.88), [M.LONA, M.LONA, M.LONA, M.LONA])
			for lado in [-1.0, 1.0]:
				# patrocinadores grandes en la lona y franja del color del coche
				s.cuad(Vector3(lado * 1.195, y0 + 1.35, -1.15 + lado * 1.7), Vector3(lado * 1.195, y0 + 1.35, -1.15 - lado * 1.7), Vector3(lado * 1.195, y0 + 2.15, -1.15 - lado * 1.7),
					Vector3(lado * 1.195, y0 + 2.15, -1.15 + lado * 1.7), Color.WHITE, M.pegatina(5 if lado > 0 else 3), Vector3(lado, 0, 0))
				M.b(s, Vector3(lado * 1.185, y0 + 0.72, -1.15), Vector3(0.02, 0.42, 4.4), Color.WHITE, 0, 0, 0, true)
				M.t(s, Vector3(lado * 0.95, y0 - 0.15, 1.35), Vector3(lado * 0.95, y0 - 0.15, 0.15), 0.27, 0.27, CROMO, 14, M.METAL, M.METAL)
				M.b(s, Vector3(lado * 1.02, 0.42, -3.35), Vector3(0.5, 0.5, 0.03), OSCURO)
				for zz in [-1.2, -2.6]:
					M.b(s, Vector3(lado * 1.1, 1.3 + 0.02, zz), Vector3(0.5, 0.06, 1.25), OSCURO, 0.2, 0.2, 0.0)
			M.rueda(s, Vector3(-0.45, y0 + 1.0, 1.36), Vector3(0, 0, 1), 0.56, 0.3, 9, M.BANDA_TACOS, 14)
			M.rueda(s, Vector3(0.7, y0 + 1.0, 1.36), Vector3(0, 0, 1), 0.56, 0.3, 9, M.BANDA_TACOS, 14)
			s.cuad(Vector3(1.0, y0 + 0.4, -3.47), Vector3(-1.0, y0 + 0.4, -3.47), Vector3(-1.0, y0 + 2.3, -3.47), Vector3(1.0, y0 + 2.3, -3.47), Color(0.93, 0.92, 0.88), M.PORTON, Vector3(0, 0, -1))
			_cola(s, -3.44, 2.3, y0 + 0.12, q)
			info["ruedas"] = [Vector3(1.0, r, 2.5), Vector3(-1.0, r, 2.5), Vector3(1.0, r, -1.2), Vector3(-1.0, r, -1.2),
				Vector3(1.0, r, -2.6), Vector3(-1.0, r, -2.6)]
			M.t(s, Vector3(-1.05, y0 + 0.2, 1.5), Vector3(-1.05, y0 + 2.75, 1.5), 0.075, 0.075, CROMO, 10, M.CROMO_C, M.PLASTICO)
			info["escapes"] = [Vector3(-1.05, y0 + 2.8, 1.5)]
			info["ancho_rueda"] = 0.45
			info["largo"] = 7.0
			info["ancho"] = 2.4
		"ocho_ruedas":
			# blindado 8x8: casco en cuña con planchas, mirillas, escotillas, herramientas y cuatro ejes
			r = 0.46
			var y0 := 0.61
			_pinta(s, Vector3(0, y0 + 0.42, -0.1), Vector3(1.75, 0.62, 5.9), 0.9, 0.4, 0.0)
			for lado in [-1.0, 1.0]:
				M.b(s, Vector3(lado * 1.0, y0 + 0.56, -0.15), Vector3(0.34, 0.12, 5.7), Color.WHITE, 0.3, 0.2, 0.1, true)      # aletas corridas
				M.b(s, Vector3(lado * 0.98, y0 + 0.72, -0.6), Vector3(0.24, 0.26, 3.4), Color.WHITE, 0.1, 0.1, 0.1, true)     # cofres
				for k in 5:
					M.co(s, Vector3(lado * 1.085, y0 + 0.72, 0.85 - k * 0.7), Vector3(0.006, 0, 0), Vector3(0, 0.1, 0), Vector3(0, 0, 0.012), OSCURO)
				M.t(s, Vector3(lado * 1.1, y0 + 0.86, 0.6), Vector3(lado * 1.1, y0 + 0.86, -0.7), 0.022, 0.022, Color(0.5, 0.35, 0.2), 6, M.MADERA)
			M.b(s, Vector3(0, y0 + 0.02, 0), Vector3(1.5, 0.3, 5.9), Color(0.12, 0.12, 0.13))
			_pinta(s, Vector3(0, y0 + 0.98, -0.1), Vector3(1.75, 0.56, 3.1), 0.75, 0.35, 0.22)
			for xx in [-0.42, 0.42]:
				M.co(s, Vector3(xx, y0 + 1.03, 1.1), Vector3(0.3, 0, 0), Vector3(0, 0.1, -0.13), Vector3(0, 0.02, 0.015), CRISTAL)
				M.b(s, Vector3(xx, y0 + 0.55, 2.52), Vector3(0.34, 0.14, 0.3), FARO)
				M.t(s, Vector3(xx, y0 + 1.25, 0.15), Vector3(xx, y0 + 1.31, 0.15), 0.27, 0.25, Color.WHITE * Color(1, 1, 1, 0), 14)
				M.b(s, Vector3(xx * 1.7, y0 + 0.5, -3.06), Vector3(0.12, 0.26, 0.04), ROJO, 0, 0, 0, false, M.PILOTO_V)
			for lado in [-1.0, 1.0]:
				for zz in [0.35, -0.45]:
					M.co(s, Vector3(lado * 0.79, y0 + 1.02, zz), Vector3(0.015, 0, 0), Vector3(-0.03 * lado, 0.09, 0), Vector3(0, 0, 0.22), CRISTAL)
			info["techo"] = y0 + 1.3
			M.b(s, Vector3(0, y0 + 0.8, -2.2), Vector3(1.5, 0.12, 1.3), Color(0.1, 0.1, 0.11), 0, 0, 0, false, M.RADIADOR)
			M.rueda(s, Vector3(0, y0 + 0.55, -3.1), Vector3(0, 0, -1), 0.4, 0.26, 2, M.BANDA_TACOS, 12)
			M.b(s, Vector3(0, y0 + 0.12, 3.0), Vector3(1.7, 0.18, 0.12), Color(0.2, 0.2, 0.22))
			M.t(s, Vector3(-0.6, y0 + 1.25, -1.3), Vector3(-0.7, y0 + 2.7, -1.5), 0.012, 0.006, OSCURO, 5)
			info["ruedas"] = [Vector3(1.0, r, 2.15), Vector3(-1.0, r, 2.15), Vector3(1.0, r, 0.85), Vector3(-1.0, r, 0.85),
				Vector3(1.0, r, -0.85), Vector3(-1.0, r, -0.85), Vector3(1.0, r, -2.15), Vector3(-1.0, r, -2.15)]
			info["escapes"] = [Vector3(0.7, y0 + 0.4, -3.1), Vector3(-0.7, y0 + 0.4, -3.1)]
			info["ancho_rueda"] = 0.34
			info["largo"] = 6.3
			info["ancho"] = 2.2
		"locomotora":
			# locomotora de vapor: caldera redonda con zunchos de latón, chimenea, domo, cabina, ténder con carbón y quitapiedras
			r = 0.55
			var y0 := 0.75
			var negro := Color(0.09, 0.09, 0.1)
			var laton := Color(0.85, 0.64, 0.2)
			M.b(s, Vector3(0, y0, 0), Vector3(1.7, 0.26, 6.6), negro)
			M.t(s, Vector3(0, y0 + 0.95, -0.75), Vector3(0, y0 + 0.95, 2.55), 0.72, 0.68, Color(1, 1, 1, 0), 20)
			for zf in [-0.55, 0.35, 1.2, 2.05]:
				M.t(s, Vector3(0, y0 + 0.95, zf), Vector3(0, y0 + 0.95, zf + 0.07), 0.735, 0.735, laton, 20, M.CROMO_C)
			M.t(s, Vector3(0, y0 + 0.95, 2.55), Vector3(0, y0 + 0.95, 3.0), 0.7, 0.7, negro, 20)
			M.t(s, Vector3(0, y0 + 0.95, 3.0), Vector3(0, y0 + 0.95, 3.07), 0.52, 0.48, Color(0.2, 0.2, 0.21), 18, M.METAL, M.METAL)
			M.t(s, Vector3(0, y0 + 0.95, 3.07), Vector3(0, y0 + 0.95, 3.14), 0.06, 0.05, laton, 8)
			M.t(s, Vector3(0, y0 + 1.75, 2.75), Vector3(0, y0 + 1.75, 3.05), 0.17, 0.19, FARO, 14)
			M.t(s, Vector3(0, y0 + 1.6, 2.35), Vector3(0, y0 + 2.2, 2.35), 0.19, 0.24, negro, 14)
			M.t(s, Vector3(0, y0 + 2.2, 2.35), Vector3(0, y0 + 2.42, 2.35), 0.36, 0.33, negro, 14)
			M.t(s, Vector3(0, y0 + 2.42, 2.35), Vector3(0, y0 + 2.43, 2.35), 0.24, 0.24, Color(0.01, 0.01, 0.01), 12)
			M.t(s, Vector3(0, y0 + 1.55, 1.0), Vector3(0, y0 + 1.82, 1.0), 0.3, 0.28, laton, 14, M.CROMO_C)
			M.bola(s, Vector3(0, y0 + 1.82, 1.0), Vector3(0.28, 0.17, 0.28), laton, 12, M.CROMO_C)
			M.t(s, Vector3(0, y0 + 1.55, 0.05), Vector3(0, y0 + 1.86, 0.05), 0.09, 0.12, laton, 10, M.CROMO_C)
			# cabina y ténder
			_pinta(s, Vector3(0, y0 + 1.05, -1.45), Vector3(1.9, 1.85, 1.5))
			M.redonda(s, Vector3(0, y0 + 2.1, -1.5), Vector3(2.15, 0.28, 1.95), 0.22, negro)
			for xx in [-1.0, 1.0]:
				M.b(s, Vector3(xx * 0.955, y0 + 1.42, -1.45), Vector3(0.03, 0.6, 0.85), CRISTAL)
				M.b(s, Vector3(xx * 0.96, y0 + 0.6, -1.45), Vector3(0.02, 0.34, 1.1), laton, 0, 0, 0, false, M.PANEL)
				M.t(s, Vector3(xx * 0.99, y0 + 0.28, -0.85), Vector3(xx * 0.99, y0 + 1.75, -0.85), 0.022, 0.022, laton, 6, M.CROMO_C)
				M.t(s, Vector3(xx * 0.55, y0 + 1.5, -0.6), Vector3(xx * 0.5, y0 + 1.45, 2.7), 0.02, 0.02, laton, 6, M.CROMO_C)
				# cilindro y bielas
				M.t(s, Vector3(xx * 0.98, y0 - 0.05, 2.9), Vector3(xx * 0.98, y0 - 0.05, 2.25), 0.2, 0.2, Color(1, 1, 1, 0), 12)
				M.b(s, Vector3(xx * 1.13, r, 0.55), Vector3(0.05, 0.09, 3.4), CROMO)
				M.b(s, Vector3(xx * 1.16, r + 0.1, 1.5), Vector3(0.04, 0.06, 1.7), CROMO)
				M.b(s, Vector3(xx * 0.96, y0 + 0.24, 1.0), Vector3(0.34, 0.05, 3.4), negro)
			M.b(s, Vector3(0, y0 + 1.42, -0.69), Vector3(1.5, 0.42, 0.03), CRISTAL)
			_pinta(s, Vector3(0, y0 + 0.62, -2.9), Vector3(1.8, 1.0, 1.1))
			for k in 7:
				M.bola(s, Vector3(-0.6 + (k % 4) * 0.4, y0 + 1.15 + (k % 2) * 0.06, -2.7 - (k / 4) * 0.42), Vector3(0.27, 0.17, 0.26), Color(0.05, 0.05, 0.055), 7)
			# quitapiedras de barrotes
			for k in 9:
				var xx := -0.8 + k * 0.2
				M.t(s, Vector3(xx, y0 - 0.12, 3.3), Vector3(xx * 0.85, 0.16, 3.85 - absf(xx) * 0.3), 0.032, 0.026, Color(0.75, 0.12, 0.08), 6, M.LISA)
			M.b(s, Vector3(0, y0 - 0.05, 3.3), Vector3(1.8, 0.16, 0.1), Color(0.75, 0.12, 0.08))
			info["techo"] = y0 + 2.25
			info["ruedas"] = [Vector3(0.95, r, 2.0), Vector3(-0.95, r, 2.0), Vector3(0.95, r, 0.4), Vector3(-0.95, r, 0.4),
				Vector3(0.95, r, -1.2), Vector3(-0.95, r, -1.2), Vector3(0.95, r, -2.8), Vector3(-0.95, r, -2.8)]
			info["escapes"] = [Vector3(0, y0 + 2.5, 2.35)]
			info["ancho_rueda"] = 0.3
			info["largo"] = 6.8
			info["ancho"] = 2.1
		"tren_bala":
			# morro larguísimo en curva, ventanillas en fila, franja y pantógrafo
			r = 0.42
			var F := {"L": 7.3, "W": 2.12, "r": r, "yb": 0.3, "ejes": [1.75, 0.15, -1.5, -2.95], "arco": 0.07, "hueco": 0.42, "rf": 2.6, "rr": 0.2, "cf": 0.86, "cr": 0.05,
				"incl_f": 0.5, "incl_r": 0.0, "bajo": 0.1, "cint": 0.24, "corona": 0.13, "arqueo": 0.18, "labio": 0.0, "cel_cola": M.LISA,
				"borde": [[3.65, 0.55], [3.2, 0.78], [2.6, 1.02], [1.9, 1.32], [1.3, 1.55], [0.6, 1.66], [-3.65, 1.66]],
				"secc": [[3.65, M.LISA]], "tramos": [[3.65, 0.6, M.LISA, 0.0], [0.6, -3.65, M.LISA, 0.0]]}
			if _mult_rueda(cfg) > 1.001:
				var sep := separa_ejes(F["ejes"], r * _mult_rueda(cfg), 7.2)
				F["ejes"] = sep[0]
				F = Fichas.K.adapta(F, sep[1])
				info["sube_arco"] = F["_sube"]
			Fichas.K.coche(s, F, [], detalle)
			for lado in [1.0, -1.0]:
				for zz in [0.45, -0.25, -0.95, -1.65, -2.35, -3.05]:
					Fichas.K.pegatina(s, F, lado, zz, 1.3, 0.55, 0.34, M.VIDRIO)
				Fichas.K.pegatina(s, F, lado, 1.02, 1.18, 0.34, 0.7, M.VENTANA)
				for k in 8:
					Fichas.K.pegatina(s, F, lado, 2.2 - k * 0.75, 0.82, 0.75, 0.14, M.CROMO_C)
				var z1 := Fichas.K.cara_z(F, 1.0, lado * 0.42, 0.5)
				M.co(s, Vector3(lado * 0.42, 0.5, z1), Vector3(0.14, 0, -0.03 * lado), Vector3(0, 0.05, -0.02), Vector3(0, 0, 0.012), Color(1, 1, 1, 0.75), M.LED)
			# parabrisas metido en la curva del morro
			var pp := PackedVector3Array()
			var tt := PackedVector2Array()
			for j in 3:
				var z := 2.35 - j * 0.42
				for k in [-0.62, -0.3, 0.0, 0.3, 0.62]:
					pp.push_back(Fichas.K.arriba(F, z, k) + Vector3(0, 0.012, 0))
					tt.push_back(M.uv(M.PARABRISAS, 0.5 + k / 1.24, 1.0 - j * 0.5))
			s.piel(pp, tt, 5, 3, Color.WHITE, Vector3.UP)
			info["techo"] = 1.8
			M.b(s, Vector3(0, 1.85, -1.5), Vector3(0.7, 0.14, 0.9), GRIS)
			M.t(s, Vector3(0, 1.9, -1.2), Vector3(0, 2.25, -1.75), 0.03, 0.03, GRIS, 6)
			M.t(s, Vector3(0, 2.25, -1.75), Vector3(0, 2.6, -1.2), 0.025, 0.025, GRIS, 6)
			M.b(s, Vector3(0, 2.62, -1.2), Vector3(1.2, 0.05, 0.08), CROMO)
			info["ruedas"] = []
			for z in F["ejes"]:
				info["ruedas"].append(Vector3(0.88, r, z))
				info["ruedas"].append(Vector3(-0.88, r, z))
			info["escapes"] = []
			info["ancho_rueda"] = 0.26
			info["largo"] = 7.2
			info["ancho"] = 2.1
		"cosechadora":
			# cosechadora: cabezal ancho con molinete, sinfín y dedos de corte, embocador inclinado, cabina con
			# escalera y plataforma, tolva de grano con alzas, sinfín de descarga plegado y motor detrás con criba giratoria
			r = 0.8
			var y0 := r + 0.3
			var verde2 := Color(0.15, 0.42, 0.17)
			var oscuro := Color(0.08, 0.08, 0.09)
			var acero := Color(0.55, 0.56, 0.58)
			var amarillo2 := Color(0.95, 0.78, 0.12)
			# cuerpo principal (pintable) con rejillas, puertas de servicio y franjas
			_pinta(s, Vector3(0, y0 + 1.2, -0.9), Vector3(3.0, 2.4, 4.6), 0.15, 0.25, 0.1)
			M.b(s, Vector3(0, y0 + 0.02, -0.9), Vector3(2.4, 0.3, 4.4), oscuro)
			for xx in [-1.51, 1.51]:
				for k in 7:
					M.b(s, Vector3(xx, y0 + 1.6, -2.7 + k * 0.17), Vector3(0.04, 0.9, 0.06), oscuro)      # rejilla del motor
				M.b(s, Vector3(xx, y0 + 0.9, -0.4), Vector3(0.035, 1.5, 0.03), oscuro * 2.0)            # puertas de servicio
				M.b(s, Vector3(xx, y0 + 0.9, 0.6), Vector3(0.035, 1.5, 0.03), oscuro * 2.0)
				M.b(s, Vector3(xx, y0 + 1.66, 0.1), Vector3(0.035, 0.03, 1.0), oscuro * 2.0)
				M.b(s, Vector3(xx, y0 + 0.3, -0.9), Vector3(0.04, 0.12, 4.4), amarillo2)               # franja
				M.b(s, Vector3(xx * 1.01, y0 + 1.2, 0.1), Vector3(0.03, 0.08, 0.22), acero)            # tirador
			# motor detrás: criba giratoria redonda, esparcidor de paja y pilotos
			M.t(s, Vector3(1.52, y0 + 1.7, -2.3), Vector3(1.62, y0 + 1.7, -2.3), 0.5, 0.5, oscuro)
			for k in 6:
				var ang := k * TAU / 6.0
				M.b(s, Vector3(1.63, y0 + 1.7 + sin(ang) * 0.25, -2.3 + cos(ang) * 0.25), Vector3(0.02, 0.06, 0.06), acero)
			M.b(s, Vector3(0, y0 - 0.15, -3.45), Vector3(2.2, 0.35, 0.9), acero, 0.0, 0.5, 0.0)
			for k in 5:
				M.b(s, Vector3(-0.8 + k * 0.4, y0 - 0.32, -3.6), Vector3(0.05, 0.05, 0.7), oscuro)
			for xx in [-1.2, 1.2]:
				M.b(s, Vector3(xx, y0 + 1.9, -3.22), Vector3(0.25, 0.18, 0.05), Color(0.9, 0.08, 0.05))
				M.b(s, Vector3(xx, y0 + 1.6, -3.22), Vector3(0.25, 0.1, 0.05), Color(1.0, 0.55, 0.05))
			for k in 8:
				M.b(s, Vector3(-1.05 + k * 0.3, y0 + 0.75, -3.22), Vector3(0.15, 0.6, 0.04), Color(0.9, 0.1, 0.05) if k % 2 == 0 else Color(0.95, 0.95, 0.95))
			# tolva de grano con alzas inclinadas y el grano asomando
			M.b(s, Vector3(0, y0 + 2.75, -1.4), Vector3(2.7, 0.7, 2.6), verde2)
			for xx in [-1.0, 1.0]:
				M.b(s, Vector3(xx * 1.55, y0 + 3.4, -1.4), Vector3(0.08, 0.6, 2.6), verde2 * 1.1)
			M.b(s, Vector3(0, y0 + 3.4, -0.08), Vector3(3.1, 0.6, 0.08), verde2 * 1.1)
			M.b(s, Vector3(0, y0 + 3.4, -2.72), Vector3(3.1, 0.6, 0.08), verde2 * 1.1)
			M.b(s, Vector3(0, y0 + 3.3, -1.4), Vector3(2.9, 0.25, 2.5), Color(0.86, 0.7, 0.3), 0.0, 0.0, 0.6)
			# sinfín de descarga plegado por el lado izquierdo, con su codo y su boca
			M.t(s, Vector3(-1.6, y0 + 2.3, -2.6), Vector3(-1.6, y0 + 3.2, -2.6), 0.2, 0.2, verde2)
			M.t(s, Vector3(-1.6, y0 + 3.2, -2.6), Vector3(-1.75, y0 + 3.3, 1.9), 0.2, 0.2, verde2)
			M.t(s, Vector3(-1.75, y0 + 3.3, 1.9), Vector3(-1.75, y0 + 2.9, 2.2), 0.2, 0.14, oscuro)
			for zz in [-1.4, 0.0, 1.2]:
				M.b(s, Vector3(-1.66, y0 + 2.9, zz), Vector3(0.12, 0.6, 0.12), acero)
			# escape con sombrerete
			M.t(s, Vector3(1.0, y0 + 2.4, -2.5), Vector3(1.0, y0 + 3.8, -2.5), 0.11, 0.11, Color(0.2, 0.2, 0.2))
			M.b(s, Vector3(1.0, y0 + 3.85, -2.5), Vector3(0.28, 0.04, 0.28), Color(0.15, 0.15, 0.15))
			# cabina: cristal con montantes, techo volado, faros de trabajo, rotativo y retrovisores
			M.b(s, Vector3(0, y0 + 2.45, 1.25), Vector3(2.4, 0.15, 2.1), oscuro)                     # plataforma
			M.b(s, Vector3(0, y0 + 3.2, 1.2), Vector3(1.9, 1.35, 1.6), CRISTAL, 0.25, 0.0, 0.0)
			for xx in [-0.95, 0.95]:
				for zz in [0.42, 1.98]:
					M.b(s, Vector3(xx, y0 + 3.2, zz), Vector3(0.07, 1.4, 0.07), oscuro)
			M.b(s, Vector3(0, y0 + 2.6, 1.2), Vector3(1.95, 0.18, 1.65), verde2)
			M.b(s, Vector3(0, y0 + 3.95, 1.3), Vector3(2.2, 0.16, 2.0), Color(0.92, 0.92, 0.9))
			for xx in [-0.8, -0.3, 0.3, 0.8]:
				M.b(s, Vector3(xx, y0 + 3.92, 2.32), Vector3(0.28, 0.14, 0.06), FARO)
			M.b(s, Vector3(0.75, y0 + 4.12, 0.6), Vector3(0.2, 0.2, 0.2), Color(1.0, 0.55, 0.05))
			for xx in [-1.0, 1.0]:
				M.t(s, Vector3(xx * 0.95, y0 + 3.6, 2.0), Vector3(xx * 1.45, y0 + 3.5, 2.2), 0.025, 0.025, oscuro)
				M.b(s, Vector3(xx * 1.5, y0 + 3.4, 2.2), Vector3(0.05, 0.4, 0.22), oscuro)
				M.b(s, Vector3(xx * 1.52, y0 + 3.4, 2.2), Vector3(0.02, 0.33, 0.17), CRISTAL)
			# escalera de subida a la cabina con pasamanos
			for k in 5:
				M.b(s, Vector3(-1.3, 0.55 + k * 0.42, 2.25), Vector3(0.5, 0.05, 0.22), acero)
			for zz in [2.13, 2.37]:
				M.b(s, Vector3(-1.56, 1.4, zz), Vector3(0.04, 2.3, 0.04), acero)
			M.t(s, Vector3(-1.2, y0 + 2.55, 2.3), Vector3(-1.2, y0 + 3.4, 2.3), 0.025, 0.025, amarillo2)
			M.t(s, Vector3(-1.2, y0 + 3.4, 2.3), Vector3(-1.2, y0 + 3.4, 0.5), 0.025, 0.025, amarillo2)
			# guardabarros de las ruedas motrices
			for xx in [-1.35, 1.35]:
				M.b(s, Vector3(xx, r * 2.0 + 0.12, 1.3), Vector3(0.65, 0.08, 1.9), verde2, 0.3, 0.3, 0.0)
			# embocador inclinado del cabezal al cuerpo
			var d_emb := Vector3(0, 1.0, -1.5).normalized()
			M.co(s, Vector3(0, y0 + 0.45, 2.15), Vector3(0.62, 0, 0), Vector3(0, d_emb.z, -d_emb.y) * -0.38, d_emb * 0.95, verde2 * 0.9)
			for k in 3:
				M.co(s, Vector3(0, y0 + 0.45, 2.15) + d_emb * (-0.6 + k * 0.6), Vector3(0.64, 0, 0), Vector3(0, d_emb.z, -d_emb.y) * -0.4, d_emb * 0.04, oscuro)
			# cabezal: pared trasera, bandeja, dedos de corte, puntas divisoras, sinfín con espiras
			M.b(s, Vector3(0, y0 + 0.25, 2.75), Vector3(6.0, 1.2, 0.12), verde2 * 0.95)
			M.b(s, Vector3(0, y0 - 0.38, 3.35), Vector3(6.0, 0.08, 1.25), acero * 0.8)
			for k in 40:
				M.b(s, Vector3(-2.92 + k * 0.15, y0 - 0.4, 4.06), Vector3(0.05, 0.05, 0.28), acero * 1.2)
			M.b(s, Vector3(0, y0 - 0.38, 3.96), Vector3(6.0, 0.06, 0.08), oscuro)
			for xx in [-3.05, 3.05]:
				M.b(s, Vector3(xx, y0 + 0.05, 3.3), Vector3(0.1, 0.95, 1.3), verde2)
				M.t(s, Vector3(xx, y0 - 0.3, 3.9), Vector3(xx, y0 - 0.45, 4.7), 0.22, 0.02, amarillo2)
			M.t(s, Vector3(-2.9, y0 - 0.05, 3.1), Vector3(2.9, y0 - 0.05, 3.1), 0.22, 0.22, acero)
			for k in 22:
				var xs := -2.7 + k * 0.26
				var ang2 := k * 1.1
				M.b(s, Vector3(xs, y0 - 0.05 + sin(ang2) * 0.2, 3.1 + cos(ang2) * 0.2), Vector3(0.04, 0.16, 0.16), acero * 1.2)
			# molinete: brazos, tubo central y seis palas con púas
			for xx in [-2.9, 2.9]:
				M.t(s, Vector3(xx, y0 + 0.9, 2.8), Vector3(xx, y0 + 0.75, 3.55), 0.05, 0.05, verde2)
				M.t(s, Vector3(xx, y0 + 0.75, 3.55), Vector3(xx * 1.01, y0 + 0.75, 3.55), 0.5, 0.5, Color(0.85, 0.2, 0.12))
			M.t(s, Vector3(-2.9, y0 + 0.75, 3.55), Vector3(2.9, y0 + 0.75, 3.55), 0.07, 0.07, acero)
			for k in 6:
				var ang := k * TAU / 6.0
				var cy := y0 + 0.75 + cos(ang) * 0.5
				var cz := 3.55 + sin(ang) * 0.5
				M.b(s, Vector3(0, cy, cz), Vector3(5.8, 0.06, 0.06), Color(0.9, 0.2, 0.12))
				for m in 10:
					M.b(s, Vector3(-2.6 + m * 0.58, cy - 0.12, cz), Vector3(0.02, 0.24, 0.02), oscuro)
			info["techo"] = y0 + 4.0
			info["ruedas"] = [Vector3(1.35, r, 1.3), Vector3(-1.35, r, 1.3), Vector3(1.3, 0.55, -2.6), Vector3(-1.3, 0.55, -2.6)]
			info["escapes"] = [Vector3(1.0, y0 + 3.9, -2.5)]
			info["ancho_rueda"] = 0.55
			info["largo"] = 7.6
			info["ancho"] = 3.0
		"camion_minero":
			# dumper de mina: caja basculante con nervios, visera, cabina subida a un lado, escaleras y barandillas
			r = 1.5
			var y0 := r * 2.0 + 0.2
			var amarillo := Color(0.95, 0.74, 0.12)
			var oscuro := Color(0.12, 0.12, 0.13)
			M.b(s, Vector3(0, r + 0.2, 0), Vector3(2.2, 0.9, 8.0), oscuro)
			for zz in [2.9, -2.6]:
				M.t(s, Vector3(-1.6, r, zz), Vector3(1.6, r, zz), 0.42, 0.42, Color(0.2, 0.2, 0.21), 12, M.METAL)
			# caja: suelo inclinado, paredes con nervios y carga de piedra
			M.b(s, Vector3(0, y0 + 0.5, -1.1), Vector3(5.0, 0.5, 6.8), Color.WHITE, 0.0, 0.0, 0.0, true)
			for lado in [-1.0, 1.0]:
				_pinta(s, Vector3(lado * 2.62, y0 + 1.55, -1.0), Vector3(0.26, 2.2, 6.9), 0.0, 0.5)
				for k in 7:
					M.b(s, Vector3(lado * 2.82, y0 + 1.5, 1.9 - k * 1.0), Vector3(0.2, 2.1, 0.2), Color.WHITE, 0.0, 0.0, 0.0, true)
				M.b(s, Vector3(lado * 2.72, y0 + 2.72, -1.0), Vector3(0.42, 0.2, 6.9), Color.WHITE, 0, 0, 0, true)
			_pinta(s, Vector3(0, y0 + 1.55, 2.4), Vector3(5.4, 2.2, 0.26))
			M.b(s, Vector3(0, y0 + 2.75, 3.55), Vector3(5.7, 0.2, 2.5), Color.WHITE, 0, 0, 0, true)
			for k in 5:
				M.b(s, Vector3(-2.2 + k * 1.1, y0 + 2.92, 3.5), Vector3(0.18, 0.16, 2.4), Color.WHITE, 0, 0, 0, true)
			for k in 9:
				M.bola(s, Vector3(-1.6 + (k % 3) * 1.6, y0 + 1.55 + (k % 2) * 0.25, 1.3 - (k / 3) * 1.9), Vector3(1.15, 0.85, 1.2), Color(0.5, 0.42, 0.33) * (0.85 + 0.1 * (k % 3)), 8, M.OXIDO if k % 4 == 3 else M.PANEL)
			# morro: capó, calandra enorme, faros, plataforma con barandilla y cabina
			M.b(s, Vector3(0, y0 - 0.35, 3.5), Vector3(4.9, 1.0, 1.5), amarillo)
			M.b(s, Vector3(0.2, y0 - 0.6, 4.28), Vector3(2.2, 1.5, 0.08), Color.WHITE, 0, 0, 0, false, M.LAMAS)
			M.b(s, Vector3(0, y0 - 1.5, 4.2), Vector3(4.6, 0.4, 0.4), oscuro)
			for xx in [-1.9, 1.9]:
				M.b(s, Vector3(xx, y0 - 0.5, 4.28), Vector3(0.6, 0.32, 0.06), FARO)
				for k in 6:
					M.b(s, Vector3(xx, 0.7 + k * 0.42, 4.3), Vector3(0.7, 0.05, 0.24), Color(0.7, 0.7, 0.72), 0, 0, 0, false, M.DIAMANTE)
				for dx in [-0.38, 0.38]:
					M.t(s, Vector3(xx + dx, 0.6, 4.36), Vector3(xx + dx, y0 + 0.9, 4.2), 0.03, 0.03, amarillo, 6)
			M.b(s, Vector3(0, y0 + 0.18, 3.5), Vector3(5.2, 0.08, 1.7), Color(0.6, 0.6, 0.62), 0, 0, 0, false, M.DIAMANTE)
			for yy in [0.6, 1.05]:
				M.t(s, Vector3(-0.5, y0 + yy, 4.3), Vector3(2.55, y0 + yy, 4.3), 0.03, 0.03, amarillo, 6)
			M.b(s, Vector3(-1.55, y0 + 1.25, 3.45), Vector3(1.6, 1.95, 1.3), amarillo)
			M.b(s, Vector3(-1.55, y0 + 1.5, 4.12), Vector3(1.4, 1.0, 0.04), CRISTAL, 0, 0, 0, false, M.PARABRISAS)
			M.b(s, Vector3(-2.37, y0 + 1.5, 3.45), Vector3(0.04, 0.95, 1.0), CRISTAL, 0, 0, 0, false, M.VENTANA)
			M.t(s, Vector3(1.3, y0 + 0.2, 3.1), Vector3(1.3, y0 + 2.4, 3.1), 0.12, 0.12, CROMO, 10, M.CROMO_C, M.PLASTICO)
			info["techo"] = y0 + 3.0
			info["ruedas"] = [Vector3(2.0, r, 2.9), Vector3(-2.0, r, 2.9), Vector3(2.0, r, -2.6), Vector3(-2.0, r, -2.6)]
			info["escapes"] = [Vector3(1.3, y0 + 2.45, 3.1)]
			info["ancho_rueda"] = 1.1
			info["largo"] = 9.0
			info["ancho"] = 5.8
		"cisterna":
			# cabeza tractora y cisterna de 3000 L pulida, con escalera, pasarela y bocas de carga
			r = 0.5
			var y0 := 0.7
			for xx in [-0.45, 0.45]:
				M.b(s, Vector3(xx, y0, -0.4), Vector3(0.16, 0.24, 7.2), Color(0.1, 0.1, 0.11))
			info["techo"] = _cabina_camion(s, 2.75, 1.7, 2.2, y0, 2.05, q, detalle)
			M.t(s, Vector3(0, y0 + 1.3, 1.35), Vector3(0, y0 + 1.3, -3.6), 1.02, 1.02, Color(0.95, 0.96, 0.98), 24, M.METAL, M.METAL)
			for fin in [[1.35, 1.0], [-3.6, -1.0]]:
				M.t(s, Vector3(0, y0 + 1.3, fin[0]), Vector3(0, y0 + 1.3, fin[0] + fin[1] * 0.14), 1.02, 0.72, Color(0.9, 0.91, 0.93), 24, M.METAL, M.METAL)
			for zz in [1.0, -0.5, -2.0, -3.4]:
				M.t(s, Vector3(0, y0 + 1.3, zz), Vector3(0, y0 + 1.3, zz - 0.09), 1.05, 1.05, CROMO, 24, M.CROMO_C, M.METAL)
			M.t(s, Vector3(0, y0 + 1.3, 0.35), Vector3(0, y0 + 1.3, 0.05), 1.035, 1.035, Color(1, 1, 1, 0), 24)
			M.t(s, Vector3(0, y0 + 1.3, -2.6), Vector3(0, y0 + 1.3, -2.9), 1.035, 1.035, Color(1, 1, 1, 0), 24)
			for lado in [-1.0, 1.0]:
				# rótulo y placa de peligro sobre la chapa
				var pr := PackedVector3Array()
				var tr := PackedVector2Array()
				for j in 5:
					var dy := -0.42 + j * 0.16
					for i in 2:
						pr.push_back(Vector3(lado * (sqrt(1.02 * 1.02 - dy * dy) + 0.02), y0 + 1.3 + dy, -1.25 + (1.25 - i * 2.5) * lado))
						tr.push_back(M.uv(M.pegatina(4), float(i), 1.0 - j / 4.0))
				s.piel(pr, tr, 2, 5, Color.WHITE, Vector3(lado, 0, 0))
				M.b(s, Vector3(lado * 0.85, 1.12, -2.45), Vector3(0.5, 0.06, 2.3), OSCURO, 0.2, 0.2)
				M.t(s, Vector3(lado * 0.85, y0 - 0.1, 1.3), Vector3(lado * 0.85, y0 - 0.1, 0.3), 0.24, 0.24, CROMO, 12, M.METAL, M.METAL)
			M.b(s, Vector3(0, y0 + 2.36, -1.2), Vector3(0.55, 0.05, 4.4), Color(0.7, 0.7, 0.72), 0, 0, 0, false, M.DIAMANTE)
			for zz in [0.2, -1.2, -2.6]:
				M.t(s, Vector3(0, y0 + 2.3, zz), Vector3(0, y0 + 2.5, zz), 0.24, 0.24, Color(0.75, 0.12, 0.08), 12)
			for xx in [-0.2, 0.2]:
				M.t(s, Vector3(xx, y0 + 0.2, -3.82), Vector3(xx, y0 + 2.4, -3.62), 0.022, 0.022, CROMO, 6)
			for k in 7:
				M.t(s, Vector3(-0.2, y0 + 0.4 + k * 0.3, -3.8 + k * 0.026), Vector3(0.2, y0 + 0.4 + k * 0.3, -3.8 + k * 0.026), 0.018, 0.018, CROMO, 5)
			M.b(s, Vector3(-0.6, y0 + 1.0, -3.76), Vector3(0.45, 0.32, 0.03), Color(1.0, 0.5, 0.05))
			_cola(s, -3.74, 2.0, y0 + 0.05, q)
			M.t(s, Vector3(0.95, y0 + 0.1, 1.72), Vector3(0.95, y0 + 2.75, 1.72), 0.08, 0.08, CROMO, 10, M.CROMO_C, M.PLASTICO)
			info["ruedas"] = [Vector3(0.94, r, 2.7), Vector3(-0.94, r, 2.7), Vector3(0.88, r, -1.9), Vector3(-0.88, r, -1.9), Vector3(0.88, r, -3.0), Vector3(-0.88, r, -3.0)]
			info["escapes"] = [Vector3(0.95, y0 + 2.8, 1.72)]
			info["ancho_rueda"] = 0.36
			info["largo"] = 7.6
			info["ancho"] = 2.2
		"autobus":
			# autobús urbano de 12 m: caja redondeada, ventanillas en fila, puertas, letrero y aire acondicionado
			r = 0.5
			var y0 := 0.6
			# bajos con sus pasos de rueda recortados y, encima, la caja con las ventanillas
			var F := {"L": 11.6, "W": 2.5, "r": r, "yb": 0.42, "ejes": [3.72, -3.2], "arco": 0.09, "hueco": 0.46, "rf": 0.32, "rr": 0.32, "cf": 0.32, "cr": 0.32,
				"incl_f": 0.0, "incl_r": 0.0, "bajo": 0.03, "cint": 0.0, "corona": 0.0, "arqueo": 0.0, "labio": 0.05, "labio_col": OSCURO, "cel_cola": M.LISA,
				"borde": [[5.8, 1.62], [-5.8, 1.62]], "secc": [[5.8, M.LISA]]}
			if _mult_rueda(cfg) > 1.001:
				F = Fichas.K.adapta(F, r * _mult_rueda(cfg))
				info["sube_arco"] = F["_sube"]
			Fichas.K.coche(s, F, [], detalle)
			M.redonda(s, Vector3(0, 2.36, 0), Vector3(2.5, 1.52, 11.6), 0.32, Color(1, 1, 1, 0), [], 0.1, 0.05)
			info["techo"] = y0 + 2.52
			for lado in [-1.0, 1.0]:
				var x: float = lado * 1.256
				for z in [4.97, 3.72, 2.57, 1.42, 0.27, -0.88, -2.03, -3.18, -4.33]:
					if lado > 0.0 and z in [4.97, 0.27]:
						# puertas de dos hojas
						for m in 2:
							var zz: float = z + 0.27 - m * 0.54
							s.cuad(Vector3(x, 0.55, zz + 0.26), Vector3(x, 0.55, zz - 0.26), Vector3(x, y0 + 2.1, zz - 0.26), Vector3(x, y0 + 2.1, zz + 0.26), Color.WHITE, M.VIDRIO, Vector3(lado, 0, 0))
						continue
					s.cuad(Vector3(x, y0 + 1.1, z + 0.55 * lado), Vector3(x, y0 + 1.1, z - 0.55 * lado), Vector3(x, y0 + 2.05, z - 0.55 * lado), Vector3(x, y0 + 2.05, z + 0.55 * lado), Color.WHITE,
						M.VENTANA if int(absf(z) * 10.0) % 2 == 0 else M.VIDRIO, Vector3(lado, 0, 0))
				# publicidad del costado y franja oscura de abajo entre las ruedas
				var zc := -1.45 if lado > 0.0 else 0.3
				var me := 1.0 if lado > 0.0 else 2.1
				s.cuad(Vector3(x, 1.06, zc + me * lado), Vector3(x, 1.06, zc - me * lado), Vector3(x, 1.56, zc - me * lado), Vector3(x, 1.56, zc + me * lado), Color.WHITE, M.pegatina(2 if lado > 0 else 7), Vector3(lado, 0, 0))
				var rz := Fichas.K._radio_arco(F) + 0.06
				M.b(s, Vector3(lado * 1.236, 0.5, (3.72 - 3.2) * 0.5), Vector3(0.03, 0.16, 3.72 + 3.2 - rz * 2.0), OSCURO)
				M.t(s, Vector3(lado * 1.2, y0 + 2.0, 5.6), Vector3(lado * 1.5, y0 + 1.85, 5.95), 0.03, 0.03, OSCURO, 6)
				M.b(s, Vector3(lado * 1.5, y0 + 1.6, 5.97), Vector3(0.22, 0.42, 0.08), OSCURO)
			M.b(s, Vector3(0, y0 + 1.47, 5.78), Vector3(2.15, 0.9, 0.09), Color.WHITE, 0.08, 0.0, 0.05, false, M.PARABRISAS)
			M.b(s, Vector3(0, y0 + 2.18, 5.75), Vector3(1.7, 0.27, 0.1), Color(1, 1, 1, 0.75), 0.02, 0.0, 0.0, false, M.pegatina(3))
			for xx in [-0.9, 0.9]:
				M.b(s, Vector3(xx, y0 + 0.42, 5.8), Vector3(0.42, 0.22, 0.05), FARO)
				M.b(s, Vector3(xx * 1.15, y0 + 1.0, -5.8), Vector3(0.16, 0.5, 0.05), ROJO, 0, 0, 0, false, M.PILOTO_V)
			M.b(s, Vector3(0, y0 + 0.12, 5.8), Vector3(2.4, 0.26, 0.14), OSCURO)
			M.b(s, Vector3(0, y0 + 0.12, -5.8), Vector3(2.4, 0.26, 0.14), OSCURO)
			M.b(s, Vector3(0, y0 + 0.42, 5.83), Vector3(0.52, 0.12, 0.02), Color.WHITE, 0, 0, 0, false, M.matricula(1))
			M.b(s, Vector3(0, y0 + 1.6, -5.78), Vector3(1.9, 0.9, 0.06), Color.WHITE, 0, 0, 0, false, M.LUNETA)
			M.b(s, Vector3(0, y0 + 0.75, -5.81), Vector3(1.7, 0.6, 0.04), Color.WHITE, 0, 0, 0, false, M.RADIADOR)
			M.redonda(s, Vector3(0, y0 + 2.62, 1.6), Vector3(1.6, 0.32, 2.4), 0.14, Color(0.9, 0.9, 0.92))
			M.redonda(s, Vector3(0, y0 + 2.62, -2.6), Vector3(1.6, 0.32, 2.0), 0.14, Color(0.9, 0.9, 0.92))
			info["ruedas"] = [Vector3(1.05, r, 3.72), Vector3(-1.05, r, 3.72), Vector3(1.05, r, -3.2), Vector3(-1.05, r, -3.2)]
			info["escapes"] = [Vector3(-0.9, y0 + 0.1, -5.9)]
			info["ancho_rueda"] = 0.36
			info["largo"] = 11.8
			info["ancho"] = 2.5
		"tanque_ligero", "tanque_medio", "tanque_pesado":
			# tanques: casco de planchas, orugas con sus ruedas y faldón, torreta con mantelete, escotilla, cofres y cañón
			var k: float = {"tanque_ligero": 1.0, "tanque_medio": 1.25, "tanque_pesado": 1.5}[tipo]
			r = 0.38 * k
			var verde := Color(0.42, 0.46, 0.28)
			var y0 := r * 2.0 + 0.05
			var L := 4.8 * k
			var A := 2.5 * k
			M.b(s, Vector3(0, y0 - 0.12 * k, 0), Vector3(A * 0.56, 0.6 * k, L * 0.92), verde * 0.8, 0.0, 0.0, 0.0)
			_pinta(s, Vector3(0, y0 + 0.3 * k, -0.1 * k), Vector3(A * 0.86, 0.52 * k, L * 0.94), 1.15 * k, 0.45 * k, 0.12 * k)
			for lado in [-1.0, 1.0]:
				var xo: float = lado * A * 0.42
				var hz := L * 0.48
				# la cadena: larga por arriba, con la rueda tractora y la tensora levantadas
				M.oruga(s, xo, 0.5 * k, [[-hz * 0.72, 0.0], [hz * 0.68, 0.0], [hz * 0.9, r * 0.75], [hz, r * 1.35], [hz * 0.9, r * 2.05], [-hz * 0.9, r * 2.05], [-hz, r * 1.4], [-hz * 0.92, r * 0.8]], 0.08)
				for j in 6:
					var zr := lerpf(-L * 0.31, L * 0.29, j / 5.0)
					M.t(s, Vector3(xo + lado * 0.2 * k, r * 0.82, zr), Vector3(xo + lado * 0.29 * k, r * 0.82, zr), r * 0.72, r * 0.7, Color(0.85, 0.9, 0.7), 12, M.METAL, M.cara_rueda(9))
				for ez in [-0.4, 0.4]:
					M.t(s, Vector3(xo + lado * 0.2 * k, r * 1.38, ez * L), Vector3(xo + lado * 0.28 * k, r * 1.38, ez * L), r * 0.55, r * 0.5, Color(0.8, 0.8, 0.82), 10, M.METAL, M.cara_rueda(0))
				M.b(s, Vector3(xo, r * 2.0 + 0.1 * k, 0), Vector3(0.62 * k, 0.05 * k, L * 0.98), Color.WHITE, 0, 0, 0, true)          # guardabarros
				for j in 4:
					M.b(s, Vector3(xo + lado * 0.3 * k, r * 1.72 + 0.05, -L * 0.33 + j * L * 0.22), Vector3(0.035, r * 0.75, L * 0.2), Color.WHITE, 0, 0, 0, true)   # faldones
				M.b(s, Vector3(xo, r * 2.0 + 0.26 * k, -L * 0.3), Vector3(0.44 * k, 0.24 * k, 0.8 * k), verde)      # cofres
				M.b(s, Vector3(xo, r * 2.0 + 0.24 * k, L * 0.1), Vector3(0.36 * k, 0.2 * k, 0.55 * k), verde)
				M.t(s, Vector3(xo * 0.72, y0 + 0.36 * k, L * 0.33), Vector3(xo * 0.72, y0 + 0.36 * k, L * 0.37), 0.1 * k, 0.1 * k, FARO, 12)
			M.b(s, Vector3(0, y0 + 0.5 * k, -L * 0.33), Vector3(1.3 * k, 0.14 * k, 0.9 * k), Color(0.7, 0.7, 0.66), 0, 0, 0, false, M.RADIADOR)
			var yt := y0 + 0.56 * k
			M.t(s, Vector3(0, yt - 0.04 * k, -0.15 * k), Vector3(0, yt + 0.06 * k, -0.15 * k), 0.82 * k, 0.8 * k, verde * 0.7, 18)
			_pinta(s, Vector3(0, yt + 0.36 * k, -0.25 * k), Vector3(1.7 * k, 0.6 * k, 2.1 * k), 0.4 * k, 0.12 * k, 0.24 * k)
			_pinta(s, Vector3(0, yt + 0.36 * k, -1.45 * k), Vector3(1.3 * k, 0.4 * k, 0.5 * k))
			M.b(s, Vector3(0, yt + 0.36 * k, 0.72 * k), Vector3(0.7 * k, 0.44 * k, 0.35 * k), verde, 0.08 * k, 0, 0.06 * k)      # mantelete
			M.t(s, Vector3(0.36 * k, yt + 0.64 * k, -0.5 * k), Vector3(0.36 * k, yt + 0.8 * k, -0.5 * k), 0.27 * k, 0.24 * k, verde, 14)
			M.t(s, Vector3(0.36 * k, yt + 0.8 * k, -0.5 * k), Vector3(0.36 * k, yt + 0.84 * k, -0.5 * k), 0.19 * k, 0.17 * k, verde * 0.7, 12)
			M.b(s, Vector3(-0.4 * k, yt + 0.72 * k, 0.1 * k), Vector3(0.2 * k, 0.12 * k, 0.16 * k), verde * 0.8)
			for lado in [-1.0, 1.0]:
				for j in 3:
					M.t(s, Vector3(lado * 0.8 * k, yt + 0.4 * k, 0.25 * k - j * 0.15 * k), Vector3(lado * 0.93 * k, yt + 0.52 * k, 0.32 * k - j * 0.15 * k), 0.05 * k, 0.05 * k, Color(0.2, 0.2, 0.2), 8)
			M.t(s, Vector3(0, yt + 0.38 * k, 0.85 * k), Vector3(0, yt + 0.4 * k, 1.5 * k), 0.17 * k, 0.15 * k, verde, 14)
			M.t(s, Vector3(0, yt + 0.4 * k, 1.5 * k), Vector3(0, yt + 0.42 * k, 3.3 * k), 0.12 * k, 0.1 * k, verde, 14)
			M.t(s, Vector3(0, yt + 0.42 * k, 2.2 * k), Vector3(0, yt + 0.42 * k, 2.5 * k), 0.16 * k, 0.16 * k, verde * 0.85, 14)
			M.t(s, Vector3(0, yt + 0.42 * k, 3.2 * k), Vector3(0, yt + 0.42 * k, 3.5 * k), 0.17 * k, 0.17 * k, verde * 0.7, 14, M.METAL, M.METAL)
			M.t(s, Vector3(0, yt + 0.42 * k, 3.5 * k), Vector3(0, yt + 0.42 * k, 3.51 * k), 0.1 * k, 0.1 * k, Color(0.01, 0.01, 0.01), 12)
			M.t(s, Vector3(-0.6 * k, yt + 0.6 * k, -1.2 * k), Vector3(-0.7 * k, yt + 2.0 * k, -1.5 * k), 0.012, 0.006, OSCURO, 5)
			info["techo"] = yt + 0.9 * k
			info["ruedas"] = [Vector3(A * 0.42, r, L * 0.35), Vector3(-A * 0.42, r, L * 0.35), Vector3(A * 0.42, r, -L * 0.35), Vector3(-A * 0.42, r, -L * 0.35)]
			info["escapes"] = [Vector3(A * 0.3, y0 + 0.4 * k, -L * 0.5), Vector3(-A * 0.3, y0 + 0.4 * k, -L * 0.5)]
			info["ancho_rueda"] = 0.55 * k
			info["largo"] = L
			info["ancho"] = A
			info["ruedas_visibles"] = false
			info["orugas_propias"] = true
		"avispon":
			Avispon.monta(s, info)
			r = info["radio"]
		"moto_engranaje":
			# dos ruedas enormes en línea, horquillas y la cabina arriba del todo
			r = 0.85
			var y0 := r
			M.b(s, Vector3(0, y0, 0), Vector3(0.35, 0.3, 2.6), Color(0.15, 0.15, 0.16))
			for zz in [1.45, -1.45]:
				for xx in [-0.32, 0.32]:
					M.b(s, Vector3(xx, y0 + 0.75, zz * 0.75), Vector3(0.08, 1.9, 0.08), CROMO)
			M.redonda(s, Vector3(0, y0 + 1.72, 0), Vector3(1.15, 0.6, 1.7), 0.24, Color(1, 1, 1, 0))
			_pinta(s, Vector3(0, y0 + 2.42, -0.06), Vector3(1.0, 0.1, 1.05), 0.05, 0.05, 0.05)
			M.b(s, Vector3(0, y0 + 2.18, -0.04), Vector3(1.06, 0.42, 1.35), CRISTAL, 0.34, 0.16, 0.05)
			M.t(s, Vector3(0, y0 + 1.72, 0.84), Vector3(0, y0 + 1.72, 0.92), 0.15, 0.15, FARO, 14)
			M.b(s, Vector3(0, y0 + 1.75, -0.86), Vector3(0.5, 0.12, 0.04), ROJO)
			for lado in [-1.0, 1.0]:
				M.t(s, Vector3(lado * 0.24, y0 + 0.1, -0.2), Vector3(lado * 0.34, y0 + 1.45, 0.3), 0.045, 0.045, OSCURO, 8)
				M.t(s, Vector3(lado * 0.24, y0 + 0.1, 0.2), Vector3(lado * 0.34, y0 + 1.45, -0.3), 0.045, 0.045, OSCURO, 8)
				s.cuad(Vector3(lado * 0.58, y0 + 1.5, 0.22 * lado), Vector3(lado * 0.58, y0 + 1.5, -0.22 * lado), Vector3(lado * 0.58, y0 + 1.94, -0.22 * lado), Vector3(lado * 0.58, y0 + 1.94, 0.22 * lado), Color.WHITE, M.dorsal(1), Vector3(lado, 0, 0))
			M.b(s, Vector3(0, y0 + 0.36, 0), Vector3(0.44, 0.5, 0.7), Color.WHITE, 0, 0, 0, false, M.MOTOR)
			info["techo"] = y0 + 2.5
			info["ruedas"] = [Vector3(0, r, 1.45), Vector3(0, r, -1.45)]
			info["escapes"] = [Vector3(0.25, y0 + 0.2, -0.9)]
			info["ancho_rueda"] = 0.36
			info["largo"] = 3.2
			info["ancho"] = 1.2
		_:
			if Bichos.TIPOS.has(tipo):
				r = Bichos.cuerpo(s, tipo, info, bool(cfg.get("_vivo", false)))
				if info.has("patas") and not bool(cfg.get("_vivo", false)):
					Patas.estatica(s, info["patas"])
	info["radio"] = r
	return info


## Cabina avanzada de camión: caja redondeada con parabrisas, puertas, calandra, visera y focos. Devuelve la altura del techo
static func _cabina_camion(s: RefCounted, zc: float, largo: float, ancho: float, y0: float, alto: float, q: Array, det: bool) -> float:
	var zf := zc + largo * 0.5
	M.redonda(s, Vector3(0, y0 + alto * 0.5 + 0.1, zc), Vector3(ancho, alto - 0.2, largo), 0.16, Color(1, 1, 1, 0), [], 0.14, 0.0)
	var yv := y0 + alto * 0.68
	if not q.has("cristales"):
		M.co(s, Vector3(0, yv, zf - 0.075), Vector3(ancho * 0.46, 0, 0), Vector3(0, alto * 0.2, -0.045), Vector3(0, 0, 0.03), Color.WHITE, M.PARABRISAS)
	for lado in [-1.0, 1.0]:
		var x: float = lado * (ancho * 0.5 + 0.006)
		s.cuad(Vector3(x, y0 + 0.12, zf - 0.22), Vector3(x, y0 + 0.12, zc - largo * 0.36), Vector3(x, y0 + alto * 0.5, zc - largo * 0.36), Vector3(x, y0 + alto * 0.5, zf - 0.22), M.PINTA, M.PUERTA, Vector3(lado, 0, 0))
		if not q.has("cristales"):
			s.cuad(Vector3(x, y0 + alto * 0.51, zf - 0.28), Vector3(x, y0 + alto * 0.51, zc - largo * 0.34), Vector3(x, y0 + alto * 0.84, zc - largo * 0.34), Vector3(x, y0 + alto * 0.84, zf - 0.34), Color.WHITE, M.VENTANA, Vector3(lado, 0, 0))
		# retrovisores, peldaños y faros
		M.t(s, Vector3(x, yv + 0.2, zf - 0.2), Vector3(x + lado * 0.24, yv + 0.12, zf - 0.02), 0.022, 0.022, OSCURO, 6)
		M.b(s, Vector3(x + lado * 0.25, yv - 0.08, zf - 0.02), Vector3(0.2, 0.42, 0.08), OSCURO)
		M.b(s, Vector3(lado * ancho * 0.37, y0 + 0.12, zf + 0.1), Vector3(0.4, 0.2, 0.05), FARO)
		if det:
			M.b(s, Vector3(lado * (ancho * 0.5 - 0.1), y0 - 0.12, zf - 0.3), Vector3(0.24, 0.05, 0.42), Color(0.7, 0.7, 0.72), 0, 0, 0, false, M.DIAMANTE)
			M.t(s, Vector3(lado * 0.42, y0 + alto + 0.12, zf - 0.75), Vector3(lado * 0.42, y0 + alto + 0.15, zf - 0.2), 0.04, 0.09, CROMO, 10)
	M.b(s, Vector3(0, y0 + alto * 0.36, zf + 0.012), Vector3(ancho * 0.8, alto * 0.2, 0.04), Color.WHITE, 0, 0, 0, false, M.RADIADOR)
	if not q.has("paragolpes"):
		M.b(s, Vector3(0, y0 + 0.1, zf + 0.02), Vector3(ancho * 1.02, 0.34, 0.16), Color(0.16, 0.16, 0.17))
		M.b(s, Vector3(0, y0 + 0.02, zf + 0.115), Vector3(0.5, 0.12, 0.015), Color.WHITE, 0, 0, 0, false, M.matricula(2))
	M.b(s, Vector3(0, y0 + alto * 0.93, zf + 0.02), Vector3(ancho * 0.94, 0.07, 0.3), OSCURO)
	for k in 4:
		M.b(s, Vector3(-0.6 + k * 0.4, y0 + alto + 0.06, zf - 0.24), Vector3(0.26, 0.13, 0.08), Color(1, 1, 1, 0.75), 0, 0, 0, false, M.LED)
	return y0 + alto + 0.02


## Piezas que se ven: alerón, carenado, jaula, lastre, garrafas, repuestos, toma del turbo, escape, arma
static func _extras(s: RefCounted, cfg: Dictionary, info: Dictionary) -> void:
	var niv: Dictionary = cfg.get("niv", {})
	var techo: float = info["techo"]
	var largo: float = info["largo"]
	var ancho: float = info["ancho"]
	var al := int(niv.get("aleron", 0))
	if al > 0:
		# alerón con perfil, placas de carbono con pegatina y patas
		var yy := techo - 0.2 + 0.1 * al
		var zz := -largo * 0.47
		var cu := 0.4 + 0.08 * al
		var pp := PackedVector3Array()
		var tt := PackedVector2Array()
		for q in [[0.5, 0.0], [0.2, 0.05], [-0.2, 0.06], [-0.5, 0.13], [-0.2, 0.02], [0.2, -0.02], [0.5, 0.0]]:
			for x in [-ancho * 0.47, ancho * 0.47]:
				pp.push_back(Vector3(x, yy + float(q[1]) * (0.7 + 0.12 * al), zz + cu * float(q[0])))
				tt.push_back(M.uv(M.CARBONO, 0.0 if x < 0.0 else 1.0, float(q[0]) + 0.5))
		var b0: int = s.v.size()
		s.piel(pp, tt, 2, 7, Color.WHITE, Vector3.UP)
		for k in range(b0 + 8, s.v.size()):
			s.n[k] = Vector3.DOWN
		for lado in [-1.0, 1.0]:
			M.co(s, Vector3(lado * ancho * 0.475, yy + 0.05, zz), Vector3(0.012, 0, 0), Vector3(0, 0.15, 0), Vector3(0, 0, cu * 0.5 + 0.06), Color(0.85, 0.14, 0.09), M.LISA)
			M.t(s, Vector3(lado * ancho * 0.3, yy - 0.38, zz + 0.12), Vector3(lado * ancho * 0.28, yy + 0.01, zz), 0.03, 0.025, OSCURO, 8)
	var su := float(info.get("sube", 0.0))
	if int(niv.get("carenado", 0)) > 0:
		M.b(s, Vector3(0, su + float(info["radio_base"]) * 0.72, largo * 0.5 + 0.04), Vector3(ancho * 0.92, 0.035, 0.34), Color.WHITE, 0.08, 0.0, 0.06, false, M.CARBONO)
		for lado in [-1.0, 1.0]:
			M.co(s, Vector3(lado * ancho * 0.505, su + float(info["radio_base"]) * 0.85, 0), Vector3(0.022, 0, 0), Vector3(0, 0.07, 0), Vector3(0, 0, largo * 0.17), Color.WHITE, M.CARBONO)
	var av := int(niv.get("antivuelco", 0))
	if av >= 2 and cfg.get("carroceria", "") != "buggy":
		# jaula exterior de tubos: arcos delante y detrás unidos por arriba
		var tubo := Color(0.93, 0.92, 0.88)
		var zf := 0.4
		var zt := -1.05
		var xa := ancho * 0.44
		for zz in [zf, zt]:
			for lado in [-1.0, 1.0]:
				M.t(s, Vector3(lado * (xa + 0.07), techo - 0.62, zz + (0.35 if zz > 0.0 else -0.2)), Vector3(lado * xa, techo + 0.12, zz), 0.036, 0.036, tubo, 8)
			M.t(s, Vector3(-xa, techo + 0.12, zz), Vector3(xa, techo + 0.12, zz), 0.036, 0.036, tubo, 8)
		for x in [-xa, 0.0, xa]:
			M.t(s, Vector3(x, techo + 0.12, zf), Vector3(x, techo + 0.12, zt), 0.034, 0.034, tubo, 8)
	for i in int(niv.get("lastre", 0)):
		M.redonda(s, Vector3(-0.42 + (i % 3) * 0.42, techo + 0.13 + (i / 3) * 0.2, -0.95), Vector3(0.4, 0.2, 0.46), 0.1, Color(0.78, 0.66, 0.46), [M.LONA, M.LONA, M.LONA, M.LONA])
	# si hay algo encima del techo, las garrafas van colgadas a los lados y los repuestos detrás
	var techo_ocupado := false
	for x in Datos.TECHO:
		if int(niv.get(x, 0)) > 0:
			techo_ocupado = true
	var huecos := [Vector3(-0.42, techo + 0.24, 0.1), Vector3(0.42, techo + 0.24, 0.1), Vector3(-0.42, techo + 0.24, 0.45), Vector3(0.42, techo + 0.24, 0.45)]
	if techo_ocupado:
		var xl := ancho * 0.5 + 0.11
		huecos = [Vector3(-xl, techo * 0.55, -largo * 0.22), Vector3(xl, techo * 0.55, -largo * 0.22),
			Vector3(-xl, techo * 0.55, -largo * 0.06), Vector3(xl, techo * 0.55, -largo * 0.06)]
	elif info.has("bidones"):
		# en estos no van en el techo, sino donde caben
		var bb: Vector3 = info["bidones"]
		huecos = [bb + Vector3(-0.3, 0, 0), bb + Vector3(0.3, 0, 0), bb + Vector3(-0.3, 0, 0.36), bb + Vector3(0.3, 0, 0.36)]
	var garr: Array = cfg.get("garrafas", [])
	for i in mini(garr.size(), 4):
		garrafa(s, huecos[i], not techo_ocupado)
	for i in mini(int(cfg.get("repuestos", 0)), 2) if not info.has("bidones") else 0:
		if techo_ocupado:
			M.rueda(s, Vector3(-0.36 + i * 0.72, techo * 0.55, -largo * 0.5 - 0.14), Vector3(0, 0, -1), 0.34, 0.2, 0, M.BANDA_MIXTA, 12)
		else:
			M.rueda(s, Vector3(0, techo + 0.14 + i * 0.23, -0.7), Vector3(0, 1, 0), 0.4, 0.22, 0, M.BANDA_MIXTA, 14)
	var slots: Array = cfg.get("slots", [])
	var turbos := 0
	for p in slots:
		if str(p).contains("turbo") or p == "compresor":
			turbos += 1
	if turbos > 0 and not (cfg.get("quitado", []) as Array).has("capo") and cfg.get("carroceria", "") in ["utilitario", "ranchera", "cajon", "todoterreno", "pickup", "funebre"]:
		# toma de aire del capó
		var yc := techo * 0.55
		if Fichas.CON_FICHA.has(cfg.get("carroceria", "")):
			yc = Fichas.K.arriba(Fichas.ficha(cfg["carroceria"]), largo * 0.32, 0.0).y + float(info.get("sube", 0.0)) + 0.04
		M.b(s, Vector3(0, yc, largo * 0.32), Vector3(0.45 + 0.08 * turbos, 0.12 + 0.04 * turbos, 0.55), Color.WHITE, 0.03, 0.25, 0.05, true)
		M.b(s, Vector3(0, yc, largo * 0.32 + 0.27), Vector3(0.38 + 0.08 * turbos, 0.07 + 0.04 * turbos, 0.02), Color.WHITE, 0, 0, 0, false, M.PANAL)
	if slots.has("escape"):
		for e in info["escapes"]:
			M.b(s, e + Vector3(0, 0, -0.1), Vector3(0.16, 0.16, 0.35), CROMO)
	if Fichas.CON_FICHA.has(cfg.get("carroceria", "")):
		info["capo"] = Fichas.K.arriba(Fichas.ficha(cfg["carroceria"]), largo * 0.32, 0.0).y + float(info.get("sube", 0.0))
	Piezas.pon(s, cfg, info)
	var arma_id: String = cfg.get("arma", "")
	if arma_id in ["clavos", "perfora", "escopeta", "arpon", "cohetes"]:
		# torreta: peana giratoria, escudo y cañones
		var c := Vector3(0, techo + 0.02, -0.35)
		M.t(s, c, c + Vector3(0, 0.14, 0), 0.24, 0.2, GRIS, 14)
		M.b(s, c + Vector3(0, 0.26, 0), Vector3(0.34, 0.24, 0.4), Color(0.36, 0.4, 0.26))
		M.co(s, c + Vector3(0, 0.32, 0.22), Vector3(0.32, 0, 0), Vector3(0, 0.2, -0.05), Vector3(0, 0, 0.015), Color(0.36, 0.4, 0.26), M.DIAMANTE)
		var bocas: Array = {"clavos": [0.0], "perfora": [-0.08, 0.08], "escopeta": [-0.05, 0.05], "arpon": [0.0], "cohetes": [-0.14, 0.14]}[arma_id]
		for x in bocas:
			var rc := 0.09 if arma_id == "cohetes" else 0.04
			M.t(s, c + Vector3(x, 0.32, 0.1), c + Vector3(x, 0.32, 0.8 if arma_id != "cohetes" else 0.5), rc, rc, OSCURO, 10)
			if arma_id == "arpon":
				M.t(s, c + Vector3(x, 0.32, 0.8), c + Vector3(x, 0.32, 1.05), 0.07, 0.004, CROMO, 6)
	elif arma_id == "guante":
		Locas.en_coche(s, arma_id, Vector3(0, float(info.get("sube", 0.0)) + float(info["radio_base"]) + 0.36, largo * 0.5 + 0.1))
	elif Locas.ARMAS.has(arma_id):
		Locas.en_coche(s, arma_id, Vector3(0, techo, -0.35 if not bool(info.get("orugas_propias", false)) else -0.1))
	elif arma_id != "":
		# las que sueltan cosas: cajón de munición con su trampilla
		var c := Vector3(0, float(info.get("sube", 0.0)) + float(info["radio_base"]) + 0.32, -largo * 0.5 - 0.16)
		M.b(s, c, Vector3(0.8, 0.3, 0.3), Color(0.36, 0.4, 0.26))
		M.b(s, c + Vector3(0, 0, -0.155), Vector3(0.6, 0.18, 0.015), Color(1, 1, 1), 0, 0, 0, false, M.DIAMANTE)
		for x in [-0.25, 0.0, 0.25]:
			M.bola(s, c + Vector3(x, 0.19, 0), Vector3(0.09, 0.09, 0.09), Color(0.16, 0.16, 0.17), 8)


# ------------------------------------------------------------------ montaje

static func _pintura_de(carro: String, c1: Color, cfg: Dictionary) -> ShaderMaterial:
	var c2 := Color.html(str(cfg.get("c2", "e8e2d0")))
	return material_militar(c1, c2, int(cfg.get("patron", 0)), float(SERIOS.get(carro, 0.62)), Color(0.33, 0.44, 0.19) if carro in ["torre_andante", "escarabajo", "moto_oruga", "rodadiscos"] else Color(0.33, 0.34, 0.2)) if SERIOS.has(carro) else material_pintura(c1, c2, int(cfg.get("patron", 0)))


## Coche de jugador: nodo con malla pintada, ruedas que giran y marcadores de escape
static func construir(cfg: Dictionary, col_jugador := Color(-1, 0, 0)) -> Node3D:
	var raiz := Node3D.new()
	var s := M.new()
	var carro := str(cfg.get("carroceria", ""))
	var vivo := Bichos.CON_PARTES.has(carro)
	cfg = cfg.duplicate()
	cfg["_patas_vivas"] = true
	if vivo:
		cfg["_vivo"] = true
	var info := _cuerpo(s, cfg, true)
	var mi := MeshInstance3D.new()
	mi.mesh = s.malla()
	var c1 := Color.html(str(cfg.get("c1", "c83a24")))
	if col_jugador.r >= 0.0:
		c1 = col_jugador
	mi.material_override = _pintura_de(carro, c1, cfg)
	(mi.material_override as ShaderMaterial).set_shader_parameter("medidas", Vector3(float(info["ancho"]) * 0.5, float(info["techo"]), float(info["largo"]) * 0.5))
	mi.name = "Cuerpo"
	raiz.add_child(mi)
	if vivo:
		# piernas, alas, vagones, agujas…: cada cosa en su nodo, y Andante.gd las mueve
		var piezas := {}
		# (sin polvo: se calcula por la altura de cada malla y las piezas sueltas tienen el cero en su articulación)
		var mat_p := _pintura_de(carro, c1, cfg)
		mat_p.set_shader_parameter("suciedad", 0.0)
		for q: Dictionary in Bichos.partes(carro):
			var mp := MeshInstance3D.new()
			mp.mesh = q["m"] if q.has("m") else (q["s"] as M).malla()
			mp.material_override = q["mat"] if q.has("mat") else mat_p
			mp.transform = Transform3D(Basis.from_scale(Vector3.ONE * float(info.get("mini", 1.0))), Vector3(0, float(info.get("sube", 0.0)), 0)) * (q["t"] as Transform3D)
			mp.name = str(q["id"])
			raiz.add_child(mp)
			piezas[str(q["id"])] = mp
		raiz.set_meta("piezas", piezas)
	if info.has("patas"):
		var pt := Patas.new()
		var mat_a := _pintura_de(carro, c1, cfg)
		mat_a.set_shader_parameter("suciedad", 0.0)
		pt.montar(info["patas"], mat_a)
		pt.name = "Patas"
		raiz.add_child(pt)
		raiz.set_meta("patas", pt)
	for tq: Array in info.get("nodos_techo", []):
		var nt: Node3D = load("res://scripts/%s.gd" % tq[0]).new()
		nt.montar(tq[1])
		raiz.add_child(nt)
	for fr: Array in info.get("figuras_remolque", []):
		var rv: Node3D = load("res://scripts/RemolqueVivo.gd").new()
		var zm: float = load("res://scripts/Remolque.gd").Z_MALLA[str(fr[0])]
		rv.montar(str(fr[0]), zm, material_rueda())
		rv.position.z = float(fr[1]) - zm
		rv.name = "Remolque_" + str(fr[0])
		raiz.add_child(rv)
	var r: float = info["radio"]
	var ruedas: Array = []
	for p in (info["ruedas"] if info.get("ruedas_visibles", true) else []):
		var pivote := Node3D.new()
		pivote.position = p
		raiz.add_child(pivote)
		var rueda := MeshInstance3D.new()
		rueda.mesh = malla_rueda_tipo(str(info.get("rueda_tipo", "normal")))
		var rk: float = r * (float(info["r_ruedas"][ruedas.size()]) if info.has("r_ruedas") else 1.0)
		rueda.scale = Vector3(float(info["ancho_rueda"]), rk, rk)
		if str(info.get("rueda_tipo", "")).begins_with("r_") and p.x < -0.01:
			rueda.rotation.y = PI          # la cara buena, hacia fuera
		pivote.add_child(rueda)
		ruedas.append(pivote)
	raiz.set_meta("ruedas", ruedas)
	raiz.set_meta("radio", r)
	var puntas: Array = []
	for p in info["escapes"]:
		var m := Marker3D.new()
		m.position = p
		if vivo:
			mi.add_child(m)          # se mueve con el cuerpo
		else:
			raiz.add_child(m)
		puntas.append(m)
	raiz.set_meta("puntas", puntas)
	if info.has("boca_canon"):
		raiz.set_meta("boca_canon", info["boca_canon"])
	if info.has("reactores"):
		raiz.set_meta("reactores", info["reactores"])
	raiz.set_meta("techo", info["techo"])
	raiz.set_meta("info", info)
	return raiz


## Lo que se ve de las mejoras de un rival (para agrupar en MultiMesh los que se ven igual)
static func firma_ia(cfg: Dictionary) -> String:
	var niv: Dictionary = cfg.get("niv", {})
	var turbos := 0
	for p in cfg.get("slots", []):
		if str(p).contains("turbo") or p == "compresor":
			turbos += 1
	return "%s|%s|a%d|c%d|j%d|l%d|g%d|r%d|t%d|e%d" % [cfg.get("carroceria", "utilitario"), cfg.get("ruedas", "serie"),
		mini(int(niv.get("aleron", 0)), 6), mini(int(niv.get("carenado", 0)), 1), 1 if int(niv.get("antivuelco", 0)) >= 2 else 0,
		mini(int(niv.get("lastre", 0)), 3), mini((cfg.get("garrafas", []) as Array).size(), 4), mini(int(cfg.get("repuestos", 0)), 2),
		mini(turbos, 3), 1 if (cfg.get("slots", []) as Array).has("escape") else 0] + _firma_locuras(niv)


static func _firma_locuras(niv: Dictionary) -> String:
	var f := "|"
	for k in LOCURAS_VISIBLES:
		f += "1" if int(niv.get(k, 0)) > 0 else "0"
	return f


const LOCURAS_VISIBLES := Piezas.VISIBLES


## Malla de un rival con sus mejoras a la vista (alerón, carenado, jaula, lastre, garrafas, repuestos, toma del turbo, escape)
static func malla_ia_cfg(cfg: Dictionary) -> ArrayMesh:
	var f := firma_ia(cfg)
	if not _mallas_ia.has(f):
		var s := M.new()
		var c := Datos.coche_nuevo(str(cfg.get("carroceria", "utilitario")))
		c["ruedas"] = cfg.get("ruedas", "serie")
		for k in ["aleron", "carenado", "antivuelco", "lastre", "suspension"] + LOCURAS_VISIBLES:
			c["niv"][k] = int(cfg.get("niv", {}).get(k, 0))
		c["garrafas"] = (cfg.get("garrafas", []) as Array).duplicate()
		c["repuestos"] = int(cfg.get("repuestos", 0))
		c["slots"] = (cfg.get("slots", []) as Array).duplicate()
		c["arma"] = ""
		c["quitado"] = []
		c["_sin_remolque"] = true      # el remolque va aparte, articulado
		c["_dorsal"] = hash(f) % 97
		var info := _cuerpo(s, c, true)
		var m: ArrayMesh = s.malla()
		m.surface_set_material(0, material_ia())
		m.set_meta("info", info)
		_mallas_ia[f] = m
	return _mallas_ia[f]


## Malla sencilla para los rivales lejanos (MultiMesh, colores por instancia), una por tipo: carrocería con menos cortes
## y ruedas de 10 lados ya puestas
static func malla_ia(tipo: String) -> ArrayMesh:
	if not _mallas_ia.has(tipo):
		var s := M.new()
		s.simple = true
		var cfg := Datos.coche_nuevo(tipo)
		var info := _cuerpo(s, cfg, false)
		if info.get("ruedas_visibles", true):
			var r: float = info["radio"]
			var w: float = info["ancho_rueda"]
			for p in info["ruedas"]:
				var d := signf(p.x) if absf(p.x) > 0.01 else 1.0
				M.t(s, p - Vector3(w * 0.5 * d, 0, 0), p + Vector3(w * 0.5 * d, 0, 0), r, r, Color(0.35, 0.35, 0.35), 10, M.BANDA_LISA, M.cara_rueda(0))
		var m: ArrayMesh = s.malla()
		m.surface_set_material(0, material_ia())
		m.set_meta("info", info)
		_mallas_ia[tipo] = m
	return _mallas_ia[tipo]


## Un coche visto a más de 130 m: carrocería, franja de cristales y ruedas en tres cajas, en unidades (ancho, alto y largo 1)
static func malla_punto() -> ArrayMesh:
	if not _mallas_ia.has("punto"):
		var s := M.new()
		s._caras(_caja8(Vector3(0, 0.42, 0), Vector3(1.0, 0.36, 1.0), 0.0, 0.0), M.PINTA, M.LISA, Vector3(0, 0.42, 0))
		s._caras(_caja8(Vector3(0, 0.79, -0.06), Vector3(0.88, 0.38, 0.62), 0.12, 0.06), Color.WHITE, M.VIDRIO, Vector3(0, 0.79, -0.06))
		s.cuad(Vector3(-0.38, 0.985, -0.32), Vector3(0.38, 0.985, -0.32), Vector3(0.38, 0.985, 0.14), Vector3(-0.38, 0.985, 0.14), M.PINTA, M.LISA, Vector3.UP)
		s._caras(_caja8(Vector3(0, 0.13, 0), Vector3(0.96, 0.26, 0.82), 0.0, 0.0), Color(0.12, 0.12, 0.12), M.PLASTICO, Vector3(0, 0.13, 0))
		var m: ArrayMesh = s.malla()
		m.surface_set_material(0, material_ia())
		_mallas_ia["punto"] = m
	return _mallas_ia["punto"]


static func _caja8(c: Vector3, t: Vector3, sf: float, sb: float) -> Array:
	var h := t * 0.5
	return [c + Vector3(-h.x, -h.y, -h.z), c + Vector3(h.x, -h.y, -h.z), c + Vector3(h.x, -h.y, h.z), c + Vector3(-h.x, -h.y, h.z),
		c + Vector3(-h.x * 0.86, h.y, -h.z + sb), c + Vector3(h.x * 0.86, h.y, -h.z + sb), c + Vector3(h.x * 0.86, h.y, h.z - sf), c + Vector3(-h.x * 0.86, h.y, h.z - sf)]
