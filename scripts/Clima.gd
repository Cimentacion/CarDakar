class_name Clima
extends Node3D
## Tiempo de la carrera: cielo, niebla, viento con rachas, remolinos de arena y rayos.
## También aplica sus efectos a los coches (los levanta por los aires).

enum Tipo {DESPEJADO, VENDAVAL, ARENA, TORMENTA, NOCHE, NEON, COSTA, RUTA, CIUDAD, TUMBA, MOMIA, MAREA, RECTA, MEDIANOCHE, DAKAR}
const NOMBRES := ["Despejado", "Vendaval", "Tormenta de arena", "Tormenta eléctrica", "Noche", "Circuito de neón", "La isla", "Ruta al abismo", "Tintalba", "La tumba", "La momia", "La gran ola", "Valle de Aokawa", "Autopista de medianoche", "Dakar puro"]
# hora del día (con cielo despejado o vendaval): cambia el sol, el cielo y el largo de las sombras
const HORAS := ["mañana", "mediodía", "tarde", "atardecer"]
const CONSEJOS := ["Sol y calor. Ideal para correr.",
	"Rachas fuertes: el viento te empuja de lado.",
	"Visibilidad mínima y remolinos que te sacan volando. El lastre y el antivuelco ayudan.",
	"Lluvia y rayos. La arena mojada se hunde menos, pero agarra peor.",
	"De noche no se ve nada sin faros. Compra luces en CARROCERÍA: las largas ven más lejos.",
	"Pista flotante sobre Ciudad Voltio. Pisa las flechas naranjas y pasa por la banda verde y rosa para recargar.",
	"Carretera de costa alrededor de la isla: playa, ciudad, puente, desierto, montaña, bosque, flores y pueblo.",
	"Solo de ida: playa, bosque de árboles gigantes, presa, fábrica y piscinas bajo tierra. El primero que llega al fondo, gana.",
	"Tintalba, la ciudad dibujada: puerto, cuesta del trole, arcos, plaza, mirador, viaducto y bajada de las brujas. Ojo a los saltos de la cuesta.",
	"Una cúpula enterrada. A cada vuelta se hunde el techo por fuera: métete hacia dentro. Tras la quinta, ¡a la torre del centro!",
	"Un minuto para llegar a la tumba del faraón: solo los rápidos la ven. Si vuelas, ojo a las ballestas, y no te alejes del camino.",
	"Viene la gran ola. Huye hasta el faro: quien toca el agua se queda en la mar.",
	"Todo recto y a fondo hasta el mar. Pisa los destellos del asfalto para ir más rápido y esquiva el tráfico.",
	"De noche, por un nudo de autopistas que sube y baja. Hay cinco desvíos, y uno está roto: cógelo solo si vas a fondo.",
	"Una etapa de desierto distinta en cada carrera: un minuto. Pasa entre las banderas naranjas: cada control que te saltas te quita 120 metros."]

var tipo := Tipo.DESPEJADO
var hora := -1
var fuerza_sombra := 0.9                        # sombras pintadas de los rivales
var color_sombra := Color(0.006, 0.014, 0.036)   # azul noche (lineal)
var fuerza_faros := 0.0                          # manchas de luz de los faros de los rivales (noche y tormentas)
var terreno: Terreno
var rng := RandomNumberGenerator.new()
var entorno: Environment
var sol: DirectionalLight3D
var cielo: ShaderMaterial
var cielo_simple: ProceduralSkyMaterial
var interior := 0.0            # 0..1 dentro de la cueva (luz azul y oscura)
var calido := 0.0             # 1 = el interior es la cantera (luz de lámparas, ámbar)
var luz_ciudad := 0.0         # más luz sobre los coches dentro de la catedral y del submundo
var color_ciudad := Color(1.0, 0.7, 0.42)
var niebla_dentro := Color(0.22, 0.14, 0.07)
var valle := 0.0              # 0..1 en el valle verde (cielo azul lavado y bruma azulada)
var _valle_puesto := 0.0
var _cielo_base := {}
var despeje := 0.0            # 0..1 menos niebla (cerca de las canteras, para ver la cúpula)
var polvo := 0.0
var _densidad_base := 0.0016               # 0..1 dentro de la tormenta de arena móvil
var _amb_base := [Environment.AMBIENT_SOURCE_SKY, Color.WHITE, 0.4]
var t := 0.0
var n_racha := FastNoiseLite.new()
var dir_base := Vector2(1, 0)
var fuerza_base := 1.0
var amplitud_racha := 1.0
var viento := Vector2.ZERO
var fuerza := 0.0
var mult_agarre := 1.0
var remolinos: Array = []   # {"pos": Vector2, "vel": Vector2, "vida": float, "nodo": Node3D}
var rayo_t := 6.0
var destello := 0.0
var trueno_pendiente: Array = []   # [segundos, intensidad]
var trueno := 0.0                  # lo lee el audio
var _energia_sol := 1.0
var _rayo_nodo: MeshInstance3D
var _rayo_vida := 0.0
var _comprobar_t := 0.0
var color_niebla := Color.WHITE
var remoto := false          # en un cliente online el viento, remolinos y rayos los manda el anfitrión
signal rayo(pos: Vector3)


## Cielo estilo PS2: degradado cenit/medio/horizonte, franja de bruma cálida, sol con halo
## y nubes de bandas que se mueven despacio
const SHADER_CIELO := """
shader_type sky;
uniform vec3 cenit : source_color = vec3(0.08, 0.27, 0.7);
uniform vec3 medio : source_color = vec3(0.3, 0.55, 0.9);
uniform vec3 horizonte : source_color = vec3(0.72, 0.84, 0.95);
uniform vec3 bruma : source_color = vec3(0.96, 0.88, 0.74);
uniform vec3 col_nubes : source_color = vec3(0.95, 0.96, 1.0);
uniform vec3 suelo : source_color = vec3(0.6, 0.55, 0.5);
uniform float nubes = 0.35;
uniform float brasa = 0.0;
uniform float estrellas = 0.0;
float h1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1.0, 0.0)), f.x), mix(h1(i + vec2(0.0, 1.0)), h1(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * ruido(p);
		p = p * 2.07 + vec2(3.1, 1.7);
		a *= 0.5;
	}
	return v;
}
void sky() {
	vec3 d = EYEDIR;
	float y = d.y;
	if (y < 0.0) {
		COLOR = mix(mix(horizonte, bruma, 0.55), suelo, clamp(-y * 2.4, 0.0, 1.0));          // (desde lo alto de la torre el horizonte queda por debajo)
	} else {
		vec3 c = mix(horizonte, medio, smoothstep(0.0, 0.22, y));
		c = mix(c, cenit, smoothstep(0.18, 0.9, y));
		c = mix(c, bruma, exp(-y * 16.0) * 0.55);
		// nubes en un plano alto
		vec2 p = d.xz / (y + 0.08) * 0.9 + vec2(TIME * 0.006, TIME * 0.002);
		float n = fbm(p * 1.4);
		n = mix(n, fbm(vec2(p.x * 0.6, p.y * 2.4)), 0.4);
		float cl = smoothstep(0.62 - nubes * 0.3, 0.9 - nubes * 0.2, n) * smoothstep(0.0, 0.25, y);
		vec3 sombra_nube = col_nubes * 0.78;
		c = mix(c, mix(sombra_nube, col_nubes, smoothstep(0.6, 0.95, n)), cl * 0.85);
		// sol
		float s = max(dot(d, LIGHT0_DIRECTION), 0.0);
		c += LIGHT0_COLOR * (pow(s, 900.0) * 3.0 + pow(s, 14.0) * 0.18 + pow(s, 3.0) * 0.05) * (1.0 - cl * 0.7);
		if (estrellas > 0.0) {
			vec2 e = vec2(atan(d.x, d.z) * 38.0, asin(clamp(y, -1.0, 1.0)) * 44.0);
			vec2 ce = floor(e);
			float hs = h1(ce);
			float r = length(fract(e) - vec2(0.3 + 0.4 * h1(ce + 7.0), 0.3 + 0.4 * h1(ce + 3.0)));
			c += vec3(0.8, 0.88, 1.0) * estrellas * step(0.72, hs) * smoothstep(0.09 * hs, 0.0, r) * (hs - 0.6) * 3.0 * smoothstep(0.02, 0.25, y) * (1.0 - cl);
		}
		// atardecer: el horizonte arde alrededor del sol
		vec2 hd = normalize(d.xz + vec2(1e-5));
		float ha = max(0.0, dot(hd, normalize(LIGHT0_DIRECTION.xz + vec2(1e-5))));
		c += brasa * vec3(1.0, 0.42, 0.12) * pow(ha, 5.0) * exp(-y * 6.0) * 0.55;
		COLOR = c;
	}
}
"""


func configurar(tp: int, semilla: int, ter: Terreno, sombras: bool) -> void:
	tipo = tp
	terreno = ter
	rng.seed = semilla
	n_racha.seed = semilla
	n_racha.frequency = 0.35
	var ang := atan2(terreno.lado.z, terreno.lado.x) + rng.randf_range(-0.8, 0.8)
	if rng.randf() < 0.5:
		ang += PI
	dir_base = Vector2(cos(ang), sin(ang))

	entorno = Environment.new()
	var sky := Sky.new()
	if Datos.compatible:
		cielo_simple = ProceduralSkyMaterial.new()
		sky.sky_material = cielo_simple
	else:
		cielo = ShaderMaterial.new()
		var sh_cielo := Shader.new()
		sh_cielo.code = SHADER_CIELO
		cielo.shader = Datos.cache_shader(sh_cielo)
		sky.sky_material = cielo
	entorno.background_mode = Environment.BG_SKY
	entorno.sky = sky
	entorno.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	entorno.ambient_light_energy = 0.4
	entorno.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	entorno.tonemap_exposure = 0.82
	entorno.adjustment_enabled = true
	entorno.adjustment_saturation = 1.08
	entorno.adjustment_contrast = 1.1
	entorno.fog_enabled = true
	entorno.fog_sky_affect = 0.4
	var we := WorldEnvironment.new()
	we.environment = entorno
	add_child(we)

	sol = DirectionalLight3D.new()
	# el sol cae siempre de lado o algo de frente: las sombras cruzan la pista y se ve el relieve de las dunas
	var lado_sol := 1.0 if rng.randf() < 0.5 else -1.0
	var abre := rng.randf()
	hora = rng.randi() % 4
	if Datos.compatible and hora == 3:
		hora = 2          # el cielo liso del modo compatible no da para un atardecer
	var h_env := OS.get_environment("PYC_HORA")   # TODO-TESTEO
	if h_env != "":
		hora = int(h_env)
	var rumbo := terreno.ruta.rumbo(0.0)
	sol.rotation = Vector3(deg_to_rad(-30), rumbo + lado_sol * lerpf(0.9, 2.1, abre), 0)
	sol.shadow_enabled = sombras
	sol.directional_shadow_max_distance = 45.0
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(sol)

	match tipo:
		Tipo.DESPEJADO:
			match hora:
				0:
					_cielo(Color(0.1, 0.33, 0.74), Color(0.78, 0.88, 0.95), Color(1.0, 0.91, 0.76), 0.95, Color(0.86, 0.84, 0.78), 0.0017,
						Color(0.36, 0.62, 0.92), Color(1.0, 0.93, 0.8), 0.45)
					sol.rotation.x = deg_to_rad(-32.0)
				1:
					_cielo(Color(0.05, 0.22, 0.66), Color(0.68, 0.83, 0.96), Color(1.0, 0.97, 0.9), 1.0, Color(0.82, 0.82, 0.8), 0.0014,
						Color(0.24, 0.52, 0.92), Color(0.9, 0.9, 0.86), 0.3)
					sol.rotation.x = deg_to_rad(-56.0)
				2:
					_cielo(Color(0.1, 0.24, 0.58), Color(0.94, 0.82, 0.66), Color(1.0, 0.84, 0.62), 1.05, Color(0.86, 0.72, 0.54), 0.0019,
						Color(0.4, 0.55, 0.8), Color(1.0, 0.76, 0.46), 0.5)
					sol.rotation.x = deg_to_rad(-19.0)
					_luz_suelo(0.45)
					entorno.adjustment_saturation = 1.02
				3:
					_cielo(Color(0.07, 0.12, 0.36), Color(0.96, 0.6, 0.4), Color(1.0, 0.66, 0.42), 1.15, Color(0.7, 0.47, 0.4), 0.0022,
						Color(0.4, 0.34, 0.56), Color(1.0, 0.5, 0.24), 0.65)
					_luz_suelo(0.2)
					entorno.adjustment_saturation = 1.0
					if cielo:
						cielo.set_shader_parameter("brasa", 1.0)
					# el sol, casi de frente y pegado al horizonte
					sol.rotation = Vector3(deg_to_rad(-10.0), rumbo + lado_sol * lerpf(0.22, 0.6, abre), 0)
					entorno.ambient_light_energy = 0.8
					fuerza_faros = 0.22
			fuerza_base = 1.5
			amplitud_racha = 1.5
		Tipo.VENDAVAL:
			_cielo(Color(0.2, 0.38, 0.66), Color(0.82, 0.78, 0.7), Color(1.0, 0.9, 0.74), 0.95, Color(0.8, 0.74, 0.64), 0.0042,
				Color(0.45, 0.6, 0.8), Color(0.9, 0.76, 0.56), 0.6)
			fuerza_base = 8.0
			amplitud_racha = 9.0
		Tipo.ARENA:
			_cielo(Color(0.5, 0.36, 0.24), Color(0.84, 0.56, 0.3), Color(1.0, 0.7, 0.4), 0.6, Color(0.78, 0.5, 0.26), 0.02,
				Color(0.7, 0.48, 0.28), Color(0.86, 0.58, 0.3), 0.9)
			fuerza_sombra = 0.35
			fuerza_faros = 0.2
			fuerza_base = 13.0
			amplitud_racha = 14.0
			entorno.ambient_light_energy = 0.6
		Tipo.TORMENTA:
			_cielo(Color(0.1, 0.12, 0.2), Color(0.34, 0.36, 0.42), Color(0.7, 0.75, 0.9), 0.35, Color(0.3, 0.32, 0.38), 0.0075,
				Color(0.2, 0.22, 0.3), Color(0.4, 0.38, 0.4), 1.0)
			fuerza_base = 6.0
			amplitud_racha = 6.0
			mult_agarre = 0.85
			terreno.poner_mojado(0.8)
			fuerza_sombra = 0.35
			fuerza_faros = 0.2
			entorno.ambient_light_energy = 0.55
		Tipo.NOCHE:
			# luna alta y fría, casi sin luz ambiente: sin faros se ve muy poco
			_cielo(Color(0.03, 0.06, 0.16), Color(0.14, 0.2, 0.34), Color(0.55, 0.68, 1.0), 0.42, Color(0.07, 0.095, 0.17), 0.0036,
				Color(0.07, 0.11, 0.24), Color(0.17, 0.21, 0.34), 0.25)
			if cielo:
				cielo.set_shader_parameter("estrellas", 1.0)
			_luz_suelo(0.0)
			sol.rotation = Vector3(deg_to_rad(-55), sol.rotation.y, 0)
			fuerza_base = 2.0
			amplitud_racha = 2.0
			fuerza_sombra = 0.5
			fuerza_faros = 0.42
			entorno.ambient_light_energy = 0.3
			entorno.tonemap_exposure = 0.95
		Tipo.NEON:
			_cielo(Color(0.05, 0.03, 0.16), Color(0.7, 0.25, 0.5), Color(0.86, 0.84, 1.0), 0.95, Color(0.36, 0.13, 0.37), 0.00042,
				Color(0.2, 0.08, 0.35), Color(0.8, 0.35, 0.5), 0.0)
			entorno.fog_sky_affect = 0.0
			if not Datos.compatible:
				sky.sky_material = Terreno.Neon.cielo()
				cielo = sky.sky_material
			sol.rotation = Vector3(deg_to_rad(-48.0), 2.2, 0)
			sol.shadow_enabled = false
			entorno.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			entorno.ambient_light_color = Color(0.62, 0.5, 0.95)
			entorno.ambient_light_energy = 0.75
			entorno.tonemap_mode = Environment.TONE_MAPPER_LINEAR
			entorno.tonemap_exposure = 1.0
			entorno.adjustment_enabled = false
			_amb_base = [entorno.ambient_light_source, entorno.ambient_light_color, entorno.ambient_light_energy]
			fuerza_base = 0.0
			amplitud_racha = 0.0
			fuerza_sombra = 0.75
			color_sombra = Color(0.02, 0.01, 0.06)
		Tipo.MOMIA:
			_cielo(Color(0.17, 0.30, 0.58), Color(1.0, 0.72, 0.44), Color(1.0, 0.72, 0.42), 1.35, Color(1.0, 0.70, 0.44), 0.0012,
				Color(0.62, 0.66, 0.74), Color(1.0, 0.74, 0.46), 0.30)
			sol.rotation = Vector3(-asin(0.2992), atan2(-0.8576, -0.4188), 0)          # la hora dorada
			fuerza_base = 0.0
			amplitud_racha = 0.0
		Tipo.RECTA:
			_cielo(Color(0.24, 0.55, 0.86), Color(0.74, 0.88, 0.96), Color(1.0, 0.97, 0.90), 1.25, Color(0.74, 0.87, 0.96), 0.0004,
				Color(0.40, 0.68, 0.88), Color(0.80, 0.90, 0.96), 0.4)
			sol.rotation = Vector3(-asin(0.72), atan2(-0.58, 0.38), 0)          # el mismo sol con el que están pintados los árboles (plano.py)
			entorno.background_mode = Environment.BG_COLOR
			entorno.background_color = Color(0.70, 0.84, 0.95)
			entorno.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			entorno.ambient_light_color = Color(0.80, 0.86, 1.0)
			entorno.ambient_light_energy = 0.70
			entorno.tonemap_mode = Environment.TONE_MAPPER_LINEAR
			entorno.tonemap_exposure = 1.0
			entorno.fog_enabled = false
			_amb_base = [entorno.ambient_light_source, entorno.ambient_light_color, entorno.ambient_light_energy]
			fuerza_base = 0.0
			amplitud_racha = 0.0
			color_sombra = Color(0.20, 0.16, 0.42)
		Tipo.MAREA:
			_cielo(Color(0.55, 0.57, 0.58), Color(0.72, 0.73, 0.73), Color(0.95, 0.96, 0.96), 0.55, Color(0.70, 0.72, 0.72), 0.0030,
				Color(0.20, 0.23, 0.27), Color(0.42, 0.46, 0.50), 0.95)
			sol.rotation = Vector3(-asin(0.508), atan2(-0.795, 0.331), 0)          # un claro bajo por poniente (plano.py)
			sol.shadow_enabled = false
			entorno.background_mode = Environment.BG_COLOR
			entorno.background_color = Color(0.71, 0.72, 0.72)
			entorno.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			entorno.ambient_light_color = Color(0.86, 0.88, 0.90)
			entorno.ambient_light_energy = 0.62
			entorno.tonemap_mode = Environment.TONE_MAPPER_LINEAR
			entorno.tonemap_exposure = 1.0
			if not Datos.compatible:
				entorno.adjustment_enabled = true
				entorno.adjustment_saturation = 0.72
				entorno.adjustment_contrast = 1.03
				entorno.adjustment_brightness = 1.05
			_amb_base = [entorno.ambient_light_source, entorno.ambient_light_color, entorno.ambient_light_energy]
			fuerza_base = 0.0
			amplitud_racha = 0.0
			fuerza_sombra = 0.75
			color_sombra = Color(0.012, 0.014, 0.018)
		Tipo.MEDIANOCHE:
			_cielo(Color(0.0, 0.0, 0.0), Color(0.0, 0.0, 0.0), Color(0.80, 0.90, 1.0), 0.62, Color(0.0, 0.0, 0.0), 0.0004,
				Color(0.0, 0.0, 0.0), Color(0.0, 0.0, 0.0), 0.0)
			sol.rotation = Vector3(deg_to_rad(-38.0), PI, 0)          # el flash: Medianoche lo pone detrás de la cámara
			sol.shadow_enabled = false
			entorno.background_mode = Environment.BG_COLOR
			entorno.background_color = Color(0.004, 0.005, 0.007)
			entorno.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			entorno.ambient_light_color = Color(0.60, 0.74, 0.86)
			entorno.ambient_light_energy = 0.34
			entorno.tonemap_mode = Environment.TONE_MAPPER_LINEAR
			entorno.tonemap_exposure = 1.0
			entorno.fog_enabled = false
			_amb_base = [entorno.ambient_light_source, entorno.ambient_light_color, entorno.ambient_light_energy]
			fuerza_base = 0.0
			amplitud_racha = 0.0
			fuerza_sombra = 0.75
			color_sombra = Color(0.002, 0.003, 0.004)
			fuerza_faros = 0.34
		Tipo.DAKAR:
			_cielo(Color(0.1, 0.3, 0.7), Color(0.8, 0.8, 0.8), Color(1.0, 0.9, 0.8), 1.0, Color(0.8, 0.8, 0.8), 0.0004, Color(0.4, 0.6, 0.9), Color(0.9, 0.8, 0.7), 0.0)
			terreno.tumba.ambiente(self, entorno, sol, sky)
		Tipo.TUMBA:
			_cielo(Color(0.03, 0.02, 0.015), Color(0.06, 0.04, 0.025), Color(1.0, 0.80, 0.56), 0.85, Color(0.20, 0.13, 0.08), 0.0011,
				Color(0.04, 0.03, 0.02), Color(0.06, 0.04, 0.03), 0.0)
			entorno.background_mode = Environment.BG_COLOR          # por donde se cae el techo: tierra oscura
			entorno.background_color = Color(0.07, 0.045, 0.03)
			entorno.fog_light_color = Color(0.20, 0.13, 0.08)
			entorno.fog_density = 0.0011
			_densidad_base = 0.0011
			sol.rotation = Vector3(deg_to_rad(-62.0), 0.7, 0)
			sol.shadow_enabled = false
			entorno.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			entorno.ambient_light_color = Color(0.92, 0.74, 0.58)
			entorno.ambient_light_energy = 0.62
			entorno.tonemap_mode = Environment.TONE_MAPPER_LINEAR
			entorno.tonemap_exposure = 1.0
			entorno.adjustment_enabled = false
			_amb_base = [entorno.ambient_light_source, entorno.ambient_light_color, entorno.ambient_light_energy]
			fuerza_base = 0.0
			amplitud_racha = 0.0
			fuerza_sombra = 0.8
			color_sombra = Color(0.03, 0.018, 0.012)
			fuerza_faros = 0.3
		Tipo.COSTA, Tipo.RUTA, Tipo.CIUDAD:
			_cielo(Color(0.05, 0.3, 0.8), Color(0.76, 0.91, 0.98), Color(1.0, 0.96, 0.89), 1.3, Color(0.66, 0.83, 0.96), 0.00026,
				Color(0.25, 0.6, 0.96), Color(1.0, 0.96, 0.86), 0.0)
			if tipo != Tipo.COSTA:
				hora = 0
			Terreno.Costa.ambiente(entorno, sol, hora)
			if not Datos.compatible:
				sky.sky_material = Terreno.Costa.cielo() if tipo != Tipo.CIUDAD else Terreno.Costa.Tinta.cielo()
				cielo = sky.sky_material
			else:
				entorno.fog_enabled = false
			if tipo == Tipo.CIUDAD:
				Terreno.Costa.Tinta.ambiente(entorno, sol)
			_densidad_base = entorno.fog_density
			_amb_base = [entorno.ambient_light_source, entorno.ambient_light_color, entorno.ambient_light_energy]
			fuerza_base = 1.0 if tipo != Tipo.CIUDAD else 0.0
			amplitud_racha = 1.5
			fuerza_sombra = 0.8
			color_sombra = Color(0.010, 0.022, 0.07)
			fuerza_faros = 0.2 if hora == 3 else 0.0
	match tipo:
		Tipo.DESPEJADO, Tipo.VENDAVAL:
			_tono_sombra(0.02 if hora != 3 else 0.05, Color(0.05, 0.1, 0.19))
		Tipo.ARENA, Tipo.TORMENTA:
			_tono_sombra(0.55, Color(0.07, 0.09, 0.14))
	_energia_sol = sol.light_energy
	color_niebla = entorno.fog_light_color

	_rayo_nodo = MeshInstance3D.new()
	var mr := StandardMaterial3D.new()
	mr.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mr.albedo_color = Color(0.85, 0.9, 1.0)
	mr.cull_mode = BaseMaterial3D.CULL_DISABLED
	_rayo_nodo.material_override = mr
	_rayo_nodo.visible = false
	_rayo_nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_rayo_nodo)


## Cuánta franja naranja saca la arena donde el sol le da rasante (con el sol ya naranja sobraba)
func _luz_suelo(k: float) -> void:
	if terreno.material is ShaderMaterial:
		terreno.material.set_shader_parameter("borde_k", k)


## Sombras marcadas y azules sobre la arena: ao = luz de cielo que les llega
var _ao := 1.0
var _ao_puesto := -1.0

func _tono_sombra(ao: float, azul: Color) -> void:
	color_sombra = azul
	_ao = ao
	_ao_puesto = -1.0


## Dentro de cuevas y canteras no hay sol: allí el suelo recibe toda la luz ambiente y nada de azul
func _aplicar_tono() -> void:
	var ao := lerpf(_ao, 1.0, interior)
	if absf(ao - _ao_puesto) < 0.01:
		return
	_ao_puesto = ao
	# (la luz se suma en otra pasada: estos factores la dejan igual que el azul de las sombras pintadas)
	var azul := Vector3(0.0, color_sombra.g * 0.045, color_sombra.b * 0.075) * (1.0 - interior)
	if terreno.material is ShaderMaterial:
		terreno.material.set_shader_parameter("sombra_ao", ao)
		terreno.material.set_shader_parameter("sombra_azul", azul)


func _cielo(arriba: Color, horizonte: Color, luz: Color, energia: float, niebla: Color, densidad: float,
		medio: Color, bruma: Color, nubes: float) -> void:
	# cada mapa tiñe el horizonte y la niebla con su polvo (blanco en las salinas, rojo en el cañón…)
	if terreno and not terreno.mapa.is_empty() and tipo != Tipo.NOCHE:
		var bm: Color = terreno.mapa["bruma"]
		horizonte = horizonte.lerp(bm, 0.35)
		niebla = niebla.lerp(bm, 0.45)
		bruma = bruma.lerp(bm, 0.4)
	if cielo_simple:
		cielo_simple.sky_top_color = arriba
		cielo_simple.sky_horizon_color = horizonte
		cielo_simple.ground_horizon_color = horizonte
		cielo_simple.ground_bottom_color = niebla.darkened(0.25)
		# fondo de color liso y luz ambiente fija: no depende de pintar el cielo
		entorno.background_mode = Environment.BG_COLOR
		entorno.background_color = arriba.lerp(horizonte, 0.45)
		entorno.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		entorno.ambient_light_color = arriba.lerp(horizonte, 0.5).lerp(Color.WHITE, 0.3)
		entorno.ambient_light_energy = 0.45
	else:
		cielo.set_shader_parameter("cenit", arriba)
		cielo.set_shader_parameter("medio", medio)
		cielo.set_shader_parameter("horizonte", horizonte)
		cielo.set_shader_parameter("bruma", bruma)
		cielo.set_shader_parameter("nubes", nubes)
		cielo.set_shader_parameter("col_nubes", horizonte.lerp(Color.WHITE, 0.6) if nubes < 0.8 else horizonte.darkened(0.15))
		cielo.set_shader_parameter("suelo", niebla.darkened(0.10))
	_cielo_base = {"cenit": arriba, "medio": medio, "horizonte": horizonte, "bruma": bruma, "nubes": nubes, "luz": luz, "suelo": niebla.darkened(0.10)}
	sol.light_color = luz
	sol.light_energy = energia
	entorno.fog_light_color = niebla
	entorno.fog_density = densidad
	_densidad_base = densidad
	if Datos.compatible:
		# sin niebla, sin ajustes de color ni tonemap: en algunas gráficas lo dejaban todo color niebla
		entorno.fog_enabled = false
		entorno.adjustment_enabled = false
		entorno.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		entorno.tonemap_exposure = 1.0
	_amb_base = [entorno.ambient_light_source, entorno.ambient_light_color, entorno.ambient_light_energy]


func nombre() -> String:
	if tipo == Tipo.DAKAR:
		return "Dakar puro · " + terreno.tumba.nombre()
	return NOMBRES[tipo] + (" · " + HORAS[hora] if tipo in [Tipo.DESPEJADO, Tipo.COSTA] and hora >= 0 else "")


## Partículas privadas que siguen a cada cámara
func particulas_camara() -> Array:
	var lista: Array = []
	match tipo:
		Tipo.VENDAVAL:
			lista.append(Efectos.arena_viento(90, Color(0.88, 0.72, 0.5, 0.25)))
		Tipo.ARENA:
			lista.append(Efectos.arena_viento(260, Color(0.85, 0.56, 0.3, 0.45)))
		Tipo.TORMENTA:
			lista.append(Efectos.lluvia(420))
		Tipo.DAKAR:
			lista.append_array(terreno.tumba.particulas())
	return lista


func _process(dt: float) -> void:
	t += dt
	if not remoto:
		var r := n_racha.get_noise_1d(t) * 0.5 + 0.5
		fuerza = fuerza_base + r * r * amplitud_racha
		var giro := n_racha.get_noise_1d(t * 0.3 + 100.0) * 0.5
		viento = dir_base.rotated(giro) * fuerza

	# relámpagos
	if destello > 0.0:
		destello = maxf(0.0, destello - dt * 5.0)
	_aplicar_tono()
	sol.light_energy = (_energia_sol + destello * 3.5) * (1.0 - 0.9 * interior)
	entorno.fog_light_color = color_niebla.lerp(Color(0.8, 0.85, 1.0), destello * 0.6).lerp(Color(0.05, 0.1, 0.22).lerp(niebla_dentro, calido), interior).lerp(Color(0.72, 0.55, 0.35) if tipo != Tipo.NOCHE else Color(0.15, 0.13, 0.13), polvo)
	_poner_valle()
	if polvo > 0.01 or despeje > 0.001 or valle > 0.001 or absf(entorno.fog_density - _densidad_base) > 0.0001:
		entorno.fog_density = _densidad_base * (1.0 - 0.75 * despeje) * (1.0 + 0.3 * valle) + polvo * 0.035
	if interior > 0.01:
		# bajo el techo de la cueva: luz ambiente azul y tenue
		entorno.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		entorno.ambient_light_color = Color(0.55, 0.62, 0.75).lerp(Color(0.18, 0.32, 0.75).lerp(color_ciudad, calido), interior)
		entorno.ambient_light_energy = lerpf(float(_amb_base[2]), 0.78 - 0.23 * calido + 0.75 * luz_ciudad, interior)
	elif entorno.ambient_light_source != _amb_base[0] or entorno.ambient_light_energy != _amb_base[2]:
		entorno.ambient_light_source = _amb_base[0]
		entorno.ambient_light_color = _amb_base[1]
		entorno.ambient_light_energy = _amb_base[2]
	if _rayo_vida > 0.0:
		_rayo_vida -= dt
		_rayo_nodo.visible = _rayo_vida > 0.0 and fmod(_rayo_vida, 0.08) > 0.03
	trueno = maxf(0.0, trueno - dt * 0.6)
	for i in range(trueno_pendiente.size() - 1, -1, -1):
		trueno_pendiente[i][0] -= dt
		if trueno_pendiente[i][0] <= 0.0:
			trueno = maxf(trueno, trueno_pendiente[i][1])
			trueno_pendiente.remove_at(i)

	for rm in remolinos:
		var n: Node3D = rm["nodo"]
		var p: Vector2 = rm["pos"]
		n.position = Vector3(p.x, terreno.altura(p.x, p.y), p.y)
		n.rotate_y(dt * 2.5)


## Al entrar en el valle el cielo se lava y se nubla, y lo lejano se va al azul
func _poner_valle() -> void:
	if valle < 0.001 and _valle_puesto < 0.001:
		return
	var k := valle * (1.0 if tipo == Tipo.DESPEJADO or tipo == Tipo.VENDAVAL else 0.35)
	var noche: bool = tipo == Tipo.NOCHE
	entorno.fog_light_color = entorno.fog_light_color.lerp(Color(0.55, 0.67, 0.76) if not noche else Color(0.05, 0.08, 0.14), valle * (0.9 if tipo != Tipo.ARENA else 0.3))
	if absf(valle - _valle_puesto) < 0.004 and valle < 0.999 and valle > 0.001:
		return
	_valle_puesto = valle
	terreno.poner_valle(valle)
	if cielo_simple or noche or _cielo_base.is_empty():
		return
	for q in [["cenit", Color(0.22, 0.4, 0.72)], ["medio", Color(0.47, 0.63, 0.86)], ["horizonte", Color(0.78, 0.86, 0.92)], ["bruma", Color(0.8, 0.87, 0.92)], ["suelo", Color(0.42, 0.52, 0.55)]]:
		cielo.set_shader_parameter(q[0], (_cielo_base[q[0]] as Color).lerp(q[1], k))
	cielo.set_shader_parameter("nubes", lerpf(float(_cielo_base["nubes"]), 0.95, k))
	sol.light_color = (_cielo_base["luz"] as Color).lerp(Color(1.0, 0.95, 0.86), k * 0.8)


## Efectos sobre los coches. lideres_avance = avance del jugador más adelantado (para colocar remolinos)
func aplicar(coches: Array, dt: float, lideres_avance: float, corriendo: bool) -> void:
	if not corriendo:
		return
	# rachas que levantan a los coches ligeros
	_comprobar_t -= dt
	if _comprobar_t <= 0.0:
		_comprobar_t = 0.5
		for c: CocheSim in coches:
			if not c.en_suelo or c.volcado_t > 0.0:
				continue
			var umbral := 13.0 + 7.0 * float(c.st["lastre"]) + 4.0 * float(c.st["antivuelco"])
			var exceso := fuerza - umbral
			if exceso > 0.0 and rng.randf() < 0.12 * exceso / 4.0:
				var d3 := Vector3(viento.x, 0, viento.y).normalized()
				c.lanzar(Vector3(0, 3.0 + exceso * 0.45, 0) + d3 * exceso * 0.5,
					Vector3(rng.randf_range(-1, 1), rng.randf_range(-2, 2), rng.randf_range(-1, 1)) * (0.6 + exceso * 0.1),
					"¡RÁFAGA! ¡VUELAS!")

	if tipo == Tipo.ARENA:
		_remolinos(coches, dt, lideres_avance)
	if tipo == Tipo.TORMENTA and not remoto:
		rayo_t -= dt
		if rayo_t <= 0.0:
			rayo_t = rng.randf_range(3.5, 8.0)
			_rayo(coches)


func _remolinos(coches: Array, dt: float, lideres_avance: float) -> void:
	while remolinos.size() < 5 and not remoto:
		var av := lideres_avance + rng.randf_range(30.0, 170.0)
		var la := rng.randf_range(-80.0, 80.0)
		var p := terreno.punto(av, la)
		remolinos.append({"pos": Vector2(p.x, p.z), "vel": Vector2.from_angle(rng.randf() * TAU) * 2.0,
			"vida": rng.randf_range(18.0, 30.0), "nodo": _nodo_remolino()})
	for i in range(remolinos.size() - 1, -1, -1):
		var rm: Dictionary = remolinos[i]
		rm["vida"] -= dt
		var c2: Vector2 = terreno.a_carrera(rm["pos"].x, rm["pos"].y)
		if remoto:
			continue
		if rm["vida"] <= 0.0 or c2.x < lideres_avance - 120.0:
			rm["nodo"].queue_free()
			remolinos.remove_at(i)
			continue
		rm["vel"] = (rm["vel"] as Vector2).rotated(rng.randf_range(-0.6, 0.6) * dt)
		rm["pos"] += (rm["vel"] + viento * 0.15) * dt
	for c: CocheSim in coches:
		if c.volcado_t > 0.0:
			continue
		var p2 := Vector2(c.pos.x, c.pos.z)
		for rm in remolinos:
			var d: float = p2.distance_to(rm["pos"])
			if d < 9.0:
				var k := (1.0 - d / 9.0) / float(c.st["masa"])
				var hacia: Vector2 = (rm["pos"] - p2).normalized()
				var tang := Vector2(-hacia.y, hacia.x)
				var imp := Vector3(tang.x * 9.0 + hacia.x * 3.0, 22.0, tang.y * 9.0 + hacia.y * 3.0) * k * dt
				if c.en_suelo:
					if k > 0.25:
						c.lanzar(Vector3(0, 6.0 * k, 0) + imp * 10.0, Vector3(0, 6.0 * k, rng.randf_range(-2, 2)), "¡REMOLINO!")
				else:
					c.vel += imp
					c.giro_aire.y += 5.0 * k * dt


func _nodo_remolino() -> Node3D:
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 7.0
	cm.bottom_radius = 1.6
	cm.height = 32.0
	cm.radial_segments = 14
	cm.rings = 4
	cm.cap_top = false
	cm.cap_bottom = false
	mi.mesh = cm
	mi.position.y = 16.0
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
uniform vec4 color : source_color = vec4(0.82, 0.58, 0.32, 0.55);
float h(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p){ vec2 i = floor(p); vec2 f = fract(p); f = f*f*(3.0-2.0*f);
	return mix(mix(h(i), h(i+vec2(1,0)), f.x), mix(h(i+vec2(0,1)), h(i+vec2(1,1)), f.x), f.y); }
void fragment(){
	vec2 uv = UV * vec2(6.0, 3.0) + vec2(TIME * 1.7, -TIME * 0.6);
	float a = n(uv) * 0.6 + n(uv * 2.3) * 0.4;
	float borde = smoothstep(0.0, 0.15, UV.y) * smoothstep(1.0, 0.7, UV.y);
	ALBEDO = color.rgb;
	ALPHA = color.a * smoothstep(0.35, 0.8, a) * borde;
}
"""
	var m := ShaderMaterial.new()
	m.shader = Datos.cache_shader(sh)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	add_child(n)
	return n


func _rayo(coches: Array) -> void:
	if coches.is_empty():
		return
	var objetivo: CocheSim = coches[rng.randi() % coches.size()]
	var off := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, 16.0)
	var x := objetivo.pos.x + off.x
	var z := objetivo.pos.z + off.y
	var y := terreno.altura(x, z)
	rayo_en(Vector3(x, y, z), coches)
	rayo.emit(Vector3(x, y, z))


## Cae un rayo en "p": lo dibuja y lanza a los coches de la lista que estén cerca
func rayo_en(p: Vector3, coches: Array) -> void:
	var x := p.x
	var z := p.z
	_dibujar_rayo(p)
	destello = 1.0
	trueno_pendiente.append([rng.randf_range(0.2, 1.2), 1.0])
	for c: CocheSim in coches:
		var d := Vector2(c.pos.x - x, c.pos.z - z).length()
		if d < 6.0 and c.volcado_t <= 0.0:
			var dirx := Vector2(c.pos.x - x, c.pos.z - z).normalized()
			c.lanzar(Vector3(dirx.x * 6.0, 9.0, dirx.y * 6.0),
				Vector3(rng.randf_range(-3, 3), rng.randf_range(-3, 3), rng.randf_range(-3, 3)), "¡RAYO!")


func _dibujar_rayo(suelo: Vector3) -> void:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p := suelo + Vector3(rng.randf_range(-10, 10), 120.0, rng.randf_range(-10, 10))
	var pasos := 12
	for i in pasos:
		var k := float(i + 1) / pasos
		var sig := p.lerp(suelo, 1.0 / float(pasos - i))
		if i < pasos - 1:
			sig += Vector3(rng.randf_range(-4, 4), 0, rng.randf_range(-4, 4)) * (1.0 - k)
		var w := 0.6 * (1.2 - k * 0.6)
		for eje in [Vector3(w, 0, 0), Vector3(0, 0, w)]:
			s.add_vertex(p - eje)
			s.add_vertex(p + eje)
			s.add_vertex(sig + eje)
			s.add_vertex(p - eje)
			s.add_vertex(sig + eje)
			s.add_vertex(sig - eje)
		p = sig
	_rayo_nodo.mesh = s.commit()
	_rayo_vida = 0.35
	_rayo_nodo.visible = true


# ------------------------------------------------------------------ red

func estado_red() -> PackedFloat32Array:
	var a := PackedFloat32Array([viento.x, viento.y, fuerza, float(remolinos.size())])
	for rm in remolinos:
		a.append(rm["pos"].x)
		a.append(rm["pos"].y)
	return a


func aplicar_red(a: PackedFloat32Array, desde: int) -> int:
	viento = Vector2(a[desde], a[desde + 1])
	fuerza = a[desde + 2]
	var n := int(a[desde + 3])
	var i := desde + 4
	while remolinos.size() < n:
		remolinos.append({"pos": Vector2.ZERO, "vel": Vector2.ZERO, "vida": 99.0, "nodo": _nodo_remolino()})
	while remolinos.size() > n:
		remolinos.pop_back()["nodo"].queue_free()
	for k in n:
		remolinos[k]["pos"] = Vector2(a[i], a[i + 1])
		i += 2
	return i
