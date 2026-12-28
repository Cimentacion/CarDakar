class_name Terreno
extends Node3D
## Desierto infinito: se genera por trozos alrededor de las cámaras.
## Tipos de suelo (zonas): ERG (dunas de arena), HAMADA (llanura de piedras, dura y bacheada),
## FESH-FESH (polvo finísimo, te hunde) y CHOTT (salar blanco, plano y resbaladizo).
## Las dunas son transversales al viento: ladera suave de barlovento y cara de avalancha empinada.

const Hitos := preload("res://scripts/Hitos.gd")
const Ambiente := preload("res://scripts/Ambiente.gd")
const Valle := preload("res://scripts/Valle.gd")
const Ciudad := preload("res://scripts/Ciudad.gd")
const Gruta := preload("res://scripts/Gruta.gd")
const Neon := preload("res://scripts/Neon.gd")
const Tumba := preload("res://scripts/Tumba.gd")
const Momia := preload("res://scripts/Momia.gd")
const Marea := preload("res://scripts/Marea.gd")
const Recta := preload("res://scripts/Recta.gd")
const Medianoche := preload("res://scripts/Medianoche.gd")
const Dakar := preload("res://scripts/Dakar.gd")
var tumba = null          # la carrera es la cúpula enterrada (ver Tumba.gd)
const Costa := preload("res://scripts/Costa.gd")
var costa := false            # la carrera es la isla: el suelo sale de sus tablas (ver Costa.gd)
var neon := false             # la carrera es el circuito de neón: aquí no hay desierto (ver Neon.gd)
const TAM_TROZO := 64.0
const RADIO := 470.0
const RADIO_LOD := 230.0
var radio := RADIO
var calidad_baja := false
const BORDE := 150.0          # a partir de aquí te empuja de vuelta a la pista
const ANCHO_PISTA := 5.0

var ruta := Ruta.new()
var tramos := Tramos.new()
var agua: MeshInstance3D
var origen := Vector3.ZERO
var dir := Vector3(0, 0, 1)       # dirección de salida (para el clima y la parrilla)
var lado := Vector3(1, 0, 0)
var eje_dunas := Vector2(1, 0)
var mojado := 0.0
var material: Material
var mapa: Dictionary = {}
var _mats := {}   # materiales con textura en coordenadas del mundo (chapa, hormigón, asfalto, roca)   # paleta y zonas del mapa de esta carrera (Datos.MAPAS)
var _ruido_tex: Texture2D
var rng := RandomNumberGenerator.new()
var semilla := 0
var _mallas_extra: Array = []
var fondo: MeshInstance3D           # dunas grandes del horizonte, siguen a la cámara
var fondo_alto: MeshInstance3D      # desde lo alto de la torre se ve el hueco entre el terreno y el horizonte: esto lo tapa
var _alturas := {}                 # Vector2i -> alturas de la malla del trozo (para la física)
var trozos := {}                   # Vector2i -> {"nodo": Node3D, "lod": int}

var n_zona := FastNoiseLite.new()
var n_zona2 := FastNoiseLite.new()
var n_warp := FastNoiseLite.new()
var n_campo := FastNoiseLite.new()
var n_fase := FastNoiseLite.new()
var n_ondula := FastNoiseLite.new()
var n_rizo := FastNoiseLite.new()
var n_piedra := FastNoiseLite.new()
var n_blanda := FastNoiseLite.new()

static var _malla_roca: Mesh
static var _malla_mata: Mesh


func configurar(sem: int, angulo: float) -> void:
	_malla_roca = null         # cada mapa tiene la piedra de su color
	semilla = sem
	mapa = Datos.mapa_de(sem)
	rng.seed = sem
	dir = Vector3(sin(angulo), 0, cos(angulo))
	lado = Vector3(cos(angulo), 0, -sin(angulo))
	torre = {}
	if neon:
		dir = Vector3(0, 0, 1)
		lado = Vector3(1, 0, 0)
		ruta.recta(34000.0)
		Neon.plano()
		return
	if tumba != null:
		mapa = mapa.duplicate()
		mapa.merge({"nombre": "Cúpula enterrada", "bruma": Color(0.30, 0.20, 0.13), "erg": Color(0.80, 0.62, 0.40), "fesh": Color(0.72, 0.55, 0.36)} if not tumba.es_momia else {"nombre": "Isla de Morrow", "bruma": Color(0.42, 0.46, 0.49), "erg": Color(0.38, 0.38, 0.36), "fesh": Color(0.34, 0.33, 0.31)} if tumba.es_marea else {"nombre": "Valle de Aokawa", "bruma": Color(0.70, 0.84, 0.95), "erg": Color(0.84, 0.82, 0.88), "fesh": Color(0.78, 0.76, 0.82)} if tumba.es_recta else {"nombre": "Autopista de medianoche", "bruma": Color(0.0, 0.0, 0.0), "erg": Color(0.20, 0.21, 0.22), "fesh": Color(0.16, 0.16, 0.17)} if tumba.es_autopista else {"nombre": tumba.nombre(), "bruma": tumba.col("hor").linear_to_srgb(), "erg": tumba.color_polvo(), "fesh": tumba.color_polvo()} if tumba.es_dakar else {"nombre": "Valle de la momia", "bruma": Color(0.94, 0.78, 0.54), "erg": Color(0.90, 0.70, 0.44), "fesh": Color(0.84, 0.64, 0.40)}, true)
		tumba.trazar(ruta)
		dir = Vector3(0, 0, 1)
		lado = Vector3(1, 0, 0)
		return
	if costa:
		mapa = mapa.duplicate()
		mapa.merge({"nombre": ["Carretera de la costa", "Ruta al abismo", "Tintalba"][Costa.cual], "bruma": Color(0.86, 0.93, 0.98), "erg": Color(0.96, 0.88, 0.70), "fesh": Color(0.96, 0.88, 0.72)}, true)
		Costa.trazar(ruta, sem)
		dir = Vector3(ruta.dirs[0].x, 0, ruta.dirs[0].y)
		lado = Vector3(dir.z, 0, -dir.x)
		return
	ruta.construir(sem, angulo)
	tramos.construir(ruta, sem, mapa.get("zonas", []))
	for trt: Dictionary in tramos.lista:
		if int(trt["tipo"]) == Tramos.TORRE:
			torre = trt
	var ae := rng.randf() * TAU
	eje_dunas = Vector2(cos(ae), sin(ae))
	var cfg := [[n_zona, 0.0011], [n_zona2, 0.0015], [n_warp, 0.004], [n_campo, 0.0035], [n_fase, 0.006],
		[n_ondula, 0.003], [n_rizo, 0.06], [n_piedra, 0.12], [n_blanda, 0.02]]
	for i in cfg.size():
		var n: FastNoiseLite = cfg[i][0]
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.fractal_type = FastNoiseLite.FRACTAL_NONE
		n.seed = sem + i * 13
		n.frequency = cfg[i][1]


# ------------------------------------------------------------------ funciones del suelo

## Pesos de cada zona: x = erg, y = hamada, z = fesh-fesh, w = chott
func zonas(x: float, z: float) -> Vector4:
	var d0 := sqrt(x * x + z * z)
	var n1 := n_zona.get_noise_2d(x, z)
	var n2 := n_zona2.get_noise_2d(x, z)
	var ham := smoothstep(0.12, 0.32, n1)
	ham = maxf(ham, 1.0 - smoothstep(170.0, 270.0, d0))    # salida dura; a los ~250 m cambia
	var chott := smoothstep(0.42, 0.58, -n2) * (1.0 - ham)
	var fesh := smoothstep(0.3, 0.48, n2) * (1.0 - ham)
	var erg := maxf(0.0, 1.0 - ham - chott - fesh)
	tramos.evaluar(x, z)
	return tramos.zonas(Vector4(erg, ham, fesh, chott))


func _altura_con(x: float, z: float, zw: Vector4) -> float:
	var d0 := sqrt(x * x + z * z)
	var fuerza := smoothstep(60.0, 700.0, d0)
	var p := Vector2(x, z)
	var u := p.dot(eje_dunas) + n_warp.get_noise_2d(x, z) * 52.0
	var v := p.x * -eje_dunas.y + p.y * eje_dunas.x
	var campo := n_campo.get_noise_2d(x * 0.8, z * 0.8) * 0.5 + 0.5
	var lam := 88.0 + 72.0 * campo
	var ph := fposmod(u / lam + n_fase.get_noise_1d(v) * 0.8, 1.0)
	var perfil: float
	if ph < 0.74:
		var a := ph / 0.74
		perfil = a * a * (3.0 - 2.0 * a)
	else:
		var b := (ph - 0.74) / 0.26
		perfil = 1.0 - b * b * (3.0 - 2.0 * b)
	var dunas := perfil * (3.0 + 24.0 * pow(campo, 1.35)) * (0.8 + 0.4 * n_fase.get_noise_2d(x * 0.7, z * 0.7)) * zw.x * fuerza
	# dunas pequeñas cruzadas encima de las grandes (como en el erg de verdad)
	var e2 := eje_dunas.rotated(0.6)
	var u2 := p.dot(e2) + n_warp.get_noise_2d(x * 2.3, z * 2.3) * 9.0
	var ph2 := fposmod(u2 / 23.0, 1.0)
	var perfil2 := ph2 / 0.7 if ph2 < 0.7 else 1.0 - (ph2 - 0.7) / 0.3
	perfil2 = perfil2 * perfil2 * (3.0 - 2.0 * perfil2)
	dunas += perfil2 * 1.4 * zw.x * fuerza * (0.35 + 0.65 * campo)
	var ond := n_ondula.get_noise_2d(x, z)
	var h := dunas + ond * (2.0 + 7.0 * zw.x * fuerza) + ond * 2.0 * zw.z
	h += n_piedra.get_noise_2d(x, z) * 0.35 * zw.y
	h += n_rizo.get_noise_2d(x, z) * 0.2 * (zw.x + zw.z)
	h = lerpf(h, -1.2 + n_rizo.get_noise_2d(x, z) * 0.04, zw.w)
	h *= smoothstep(30.0, 110.0, d0)
	tramos.evaluar(x, z)
	return tramos.altura(x, z, h)


var torre: Dictionary = {}          # el tramo de la torre, si hay: es lo único con pisos unos encima de otros
var y_ref := 0.0                    # a qué altura va el jugador: para lo que pregunta sin decir su piso
const Torre := preload("res://scripts/Torre.gd")


## y = altura de quien pregunta: en la torre hay varios pisos en el mismo sitio
var plano := false          # mientras un coche va por la pared (Vias.gd), para él el suelo es llano

func altura(x: float, z: float, y := NAN) -> float:
	if tumba != null:
		return tumba.altura(x, z, y)
	if costa:
		return Costa.alto(x, z)
	if neon:
		return Neon.alto(z) if plano else -330.0
	if plano:
		return 0.0
	if not torre.is_empty():
		var ht := Torre.piso(torre, x, z, y_ref if is_nan(y) else y)
		if ht > -INF:
			return ht
	# rápido: la altura ya calculada de la malla del trozo (los mismos triángulos que se ven)
	var k := Vector2i(int(floor(x / TAM_TROZO)), int(floor(z / TAM_TROZO)))
	var a = _alturas.get(k)
	var h: float
	if a != null:
		var arr: PackedFloat32Array = a
		var n := int(round(sqrt(float(arr.size()))))
		var paso := TAM_TROZO / (n - 1)
		var fx := (x - k.x * TAM_TROZO) / paso
		var fz := (z - k.y * TAM_TROZO) / paso
		var ix := clampi(int(fx), 0, n - 2)
		var iz := clampi(int(fz), 0, n - 2)
		fx -= ix
		fz -= iz
		var ha := arr[iz * n + ix]
		var hb := arr[iz * n + ix + 1]
		var hc := arr[(iz + 1) * n + ix]
		if fx + fz <= 1.0:
			h = ha + (hb - ha) * fx + (hc - ha) * fz
		else:
			var hd := arr[(iz + 1) * n + ix + 1]
			h = hd + (hc - hd) * (1.0 - fx) + (hb - hd) * (1.0 - fz)
	else:
		h = _altura_con(x, z, zonas(x, z))
	if tramos.cerca_de_puente(x, z):
		h = maxf(h, tramos.puente(x, z))
	return h


## Altura del suelo sin contar los monolitos (donde se apoyan)
func base_llana(x: float, z: float) -> float:
	if tumba != null:
		return tumba.altura(x, z)
	if costa:
		return Costa.alto(x, z)
	tramos.llano = true
	var h := _altura_con(x, z, zonas(x, z))
	tramos.llano = false
	return h


## Vector4(altura, blandura 0..1, agarre del suelo, rugosidad)
func muestra(x: float, z: float, y := NAN) -> Vector4:
	if tumba != null:
		return tumba.muestra(x, z, y)
	if costa:
		return Costa.muestra(x, z)
	if neon:
		return Vector4(altura(x, z), 0.0, 1.25, 0.0)
	if plano:
		return Vector4(0.0, 0.02, 1.2, 0.09)
	var zw := zonas(x, z)
	# la altura sale de la malla (igual que altura()); del tramo solo hace falta saber lo blando que es
	if tramos.b_peso > 0.0:
		tramos.altura(x, z, 0.0)
	else:
		tramos.b_blanda = -1.0
	var h := altura(x, z, y)
	var bl := clampf(n_blanda.get_noise_2d(x, z) * 1.5 + 0.35, 0.0, 1.0)
	var s := zw.x * bl * 0.85 + zw.y * 0.03 + zw.z * 0.95 + zw.w * 0.08
	s *= 1.0 - mojado * 0.55
	var mu := 1.0 - 0.35 * zw.w - 0.1 * mojado
	var rug := zw.y * 1.0 + 0.15
	if tramos.b_blanda >= 0.0:
		var w := tramos.b_peso
		s = lerpf(s, tramos.b_blanda * (1.0 - mojado * 0.4), w)
		if tramos.b_tipo == Tramos.MONTANAS or tramos.b_tipo == Tramos.DESFILADERO:
			rug = lerpf(rug, 0.65, w)
		if tramos.b_tipo == Tramos.VALLE:
			# asfalto: agarra más que nada y no hay un bache; la hierba, algo resbaladiza
			var via := absf(tramos.b_l) < Tramos.RAIL_V
			rug = lerpf(rug, 0.02 if via else 0.3, w)
			mu = lerpf(mu, 1.25 if via else 0.88, w)
		if tramos.b_tipo == Tramos.CIUDAD or tramos.b_tipo == Tramos.TORRE:
			# adoquín y losas: agarre bueno y un traqueteo leve
			rug = lerpf(rug, 0.09, w)
			mu = lerpf(mu, 1.12, w)
		if tramos.b_tipo == Tramos.CUEVA:
			# losas de piedra mojada: agarre normal y traqueteo leve
			rug = lerpf(rug, 0.12, w)
			mu = lerpf(mu, 1.06, w)
		if (tramos.b_tipo == Tramos.RIO or tramos.b_tipo == Tramos.PANTANO) and h < Tramos.NIVEL_AGUA:
			s = 0.8
			mu = 0.75
			rug = 0.2
	var hp := tramos.puente(x, z) if tramos.cerca_de_puente(x, z) else -INF
	if hp >= h - 0.01:
		s = 0.02
		rug = 0.35
		mu = 1.0
	return Vector4(h, s, mu, rug)


func blandura(x: float, z: float) -> float:
	return muestra(x, z).y


func normal(x: float, z: float, y := NAN) -> Vector3:
	var hx := altura(x - 1.0, z, y) - altura(x + 1.0, z, y)
	var hz := altura(x, z - 1.0, y) - altura(x, z + 1.0, y)
	return Vector3(hx, 2.0, hz).normalized()


## Coordenadas de carrera: x = avance por la ruta, y = lateral (positivo a la izquierda)
func a_carrera(x: float, z: float, pista := -1) -> Vector2:
	var r := ruta.proyectar(x, z, pista)
	return Vector2(r.x, r.y)


func punto(avance: float, lateral: float) -> Vector3:
	if tumba != null:
		return tumba.punto(avance, lateral)
	if neon:
		return Vector3(lateral, 0.0, avance)
	var q := ruta.punto(avance, lateral)
	return Vector3(q.x, altura(q.x, q.y, y_de(avance)), q.y)


## A qué altura va la pista en ese metro (solo cuenta en la torre)
func y_de(avance: float) -> float:
	return Torre.suelo(avance - float(torre["M"])) if not torre.is_empty() and avance > float(torre["a0"]) and avance < float(torre["a1"]) else 0.0


# ------------------------------------------------------------------ construcción

func construir() -> void:
	if tumba != null:
		material = StandardMaterial3D.new()
		add_child(tumba)
		await tumba.montar(calidad_baja or OS.has_feature("mobile") or OS.get_environment("PYC_MOVIL") != "")
		return
	if neon:
		material = StandardMaterial3D.new()
		await Neon.montar(self, calidad_baja)
		return
	if costa:
		material = Costa.material("suelo") if Costa.cual == 0 else (Costa.Abismo.material("tierra") if Costa.cual == 1 else Costa.Tinta.material("losa"))
		await Costa.montar(self, calidad_baja or OS.has_feature("mobile") or OS.get_environment("PYC_MOVIL") != "")
		for e: PackedFloat32Array in Costa.duros():
			# postes, palmeras y casetas: contra esto se choca. Cada uno, en todos los trozos que toca
			for a in [-e[2] - 2.0, e[2] + 2.0]:
				for b in [-e[2] - 2.0, e[2] + 2.0]:
					var k := Vector2i(int(floor((e[0] + a) / TAM_TROZO)), int(floor((e[1] + b) / TAM_TROZO)))
					if not postes.has(k):
						postes[k] = []
					if (postes[k] as Array).is_empty() or postes[k][-1] != e:
						postes[k].append(e)
		return
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform float mojado = 0.0;
uniform float borde_k = 1.0;
uniform float sombra_ao = 1.0;      // cuánta luz del cielo llega a lo que está en sombra (menos = sombras más negras)
uniform vec3 sombra_azul = vec3(0.0);
uniform float nubes = 0.0;          // sombras de nubes que cruzan el desierto
uniform vec2 eje = vec2(1.0, 0.0);
uniform bool baja = false;
uniform sampler2D tex_arena : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D tex_tierra : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D tex_roca : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D tex_pared : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D tex_estratos : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D tex_asfalto : source_color, repeat_enable, filter_linear_mipmap;
uniform float valle = 0.0;          // 1 = la cámara está en el valle verde (el horizonte también se pone verde)
varying vec3 wpos;
varying vec3 wnor;
varying float nube;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnor = NORMAL;
}
// raya pintada de ancho w con el centro en c
float raya(float x, float c, float w) {
	float f = fwidth(x) + 0.004;
	return 1.0 - smoothstep(w * 0.5 - f * 0.5, w * 0.5 + f, abs(x - c));
}
float lum(vec3 c) { return dot(c, vec3(0.33, 0.34, 0.33)); }
// proyección en tres planos (paredes verticales sin estirar la textura)
vec3 triplanar(sampler2D t, vec3 p, vec3 nrm, vec2 escala) {
	vec3 w = pow(abs(nrm), vec3(4.0));
	w /= (w.x + w.y + w.z);
	vec3 cx = texture(t, vec2(p.z, -p.y) / escala).rgb;
	vec3 cz = texture(t, vec2(p.x, -p.y) / escala).rgb;
	vec3 cy = texture(t, p.xz / escala.x).rgb;
	return cx * w.x + cz * w.z + cy * w.y;
}
void fragment() {
	float n = texture(ruido, wpos.xz * 0.045).r;
	float n2 = texture(ruido, wpos.xz * 0.29 + vec2(0.37, 0.11)).r;
	float n3 = texture(ruido, wpos.xz * 1.7).r;
	float nm = texture(ruido, wpos.xz * 0.006 + vec2(0.5, 0.2)).r;
	float roca = UV.x;
	float verde = UV.y;
	float ham0 = COLOR.a;
	float ham = max(ham0, max(roca, verde));
	float grava = ham0 * (1.0 - roca) * (1.0 - verde);
	// rizos de arena perpendiculares al viento, retorcidos con ruido; se iluminan (tocan la normal)
	// rizos de arena de la foto, girados para quedar de cara al viento y algo retorcidos con ruido
	vec2 perp = vec2(-eje.y, eje.x);
	vec2 ua = vec2(dot(wpos.xz, eje), dot(wpos.xz, perp)) + vec2(n - 0.5, nm - 0.5) * 2.5;
	ua = mat2(vec2(0.82, 0.57), vec2(-0.57, 0.82)) * ua;
	vec2 uva = ua / 6.5;
	float e = 1.0 / 512.0;
	float ra = lum(texture(tex_arena, uva).rgb);
	float rax = ra;
	float ray = ra;
	float ra2 = ra;
	if (!baja) {
		rax = lum(texture(tex_arena, uva + vec2(e * 3.0, 0.0)).rgb);
		ray = lum(texture(tex_arena, uva + vec2(0.0, e * 3.0)).rgb);
		ra2 = lum(texture(tex_arena, ua / 31.0 + vec2(0.3, 0.6)).rgb);
	}
	float rip = clamp(mix(ra, ra2, 0.25) / 0.4, 0.7, 1.3);
	float fuerza = (1.0 - ham) * (0.6 + 0.4 * n2) * smoothstep(0.6, 0.95, wnor.y);
	// relieve de los rizos sacado del brillo de la foto (la cresta clara mira al sol)
	vec2 grad = vec2(ra - rax, ra - ray) * 4.0;
	vec2 gw = grad.x * vec2(0.82, -0.57) + grad.y * vec2(0.57, 0.82);
	vec3 nw = normalize(wnor + (vec3(eje.x, 0.0, eje.y) * gw.x + vec3(perp.x, 0.0, perp.y) * gw.y) * fuerza);
	nw = normalize(nw + vec3(n2 - 0.5, 0.0, n3 - 0.5) * 0.7 * roca);
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	// color: grandes manchas ocre/claro, crestas más claras, caras al viento más rojizas
	vec3 c = COLOR.rgb;
	c *= mix(vec3(0.93, 0.9, 0.88), vec3(1.07, 1.04, 0.98), nm);
	// zonas de arena naranja intensa (erg rojo) y otras más pálidas
	float naranja = smoothstep(0.42, 0.66, texture(ruido, wpos.xz * 0.0023 + vec2(0.13, 0.77)).r) * (1.0 - ham);
	c = mix(c, c * vec3(1.15, 0.86, 0.6), naranja * 0.6);
	float palido = smoothstep(0.6, 0.8, texture(ruido, wpos.xz * 0.0031 + vec2(0.61, 0.29)).r) * (1.0 - ham);
	c = mix(c, c * vec3(1.06, 1.04, 1.0) + vec3(0.05), palido * 0.5);
	c *= 0.88 + 0.16 * n + 0.06 * n2;
	c = mix(c, c * vec3(1.08, 0.94, 0.82), smoothstep(0.92, 0.55, wnor.y) * (1.0 - ham) * 0.6);
	c *= mix(1.0, rip, fuerza * 0.5);
	// vetas que deja el viento
	float veta = baja ? 0.0 : smoothstep(0.55, 0.75, texture(ruido, vec2(dot(wpos.xz, eje) * 0.02, dot(wpos.xz, vec2(-eje.y, eje.x)) * 0.35)).r);
	c = mix(c, c * vec3(1.06, 1.03, 0.98), veta * 0.35 * (1.0 - ham));
	// granos que brillan y piedrecitas en la hamada
	c += vec3(0.08, 0.07, 0.05) * smoothstep(0.86, 0.9, n3) * (1.0 - ham);
	// llanura de grava: piedras sueltas y escasas, lenguas de arena que trae el viento y manchas de grava más oscura
	float ng = texture(ruido, wpos.xz * 0.55 + vec2(0.71, 0.33)).r;
	float piedra = smoothstep(0.8, 0.84, ng) * grava;
	c = mix(c, vec3(0.42, 0.33, 0.26), piedra * 0.7);
	c = mix(c, c * vec3(0.9, 0.86, 0.82), smoothstep(0.45, 0.8, n) * grava * 0.35);
	float lengua = baja ? 0.0 : smoothstep(0.5, 0.7, texture(ruido, vec2(dot(wpos.xz, eje) * 0.012, dot(wpos.xz, vec2(-eje.y, eje.x)) * 0.05)).r);
	c = mix(c, vec3(0.8, 0.58, 0.34), lengua * grava * 0.6);
	c += (n3 - 0.5) * 0.05 * grava;
	float suelo_duro = ham0 * (1.0 - roca) * (1.0 - verde);
	vec3 tt = texture(tex_tierra, wpos.xz / 6.0).rgb;
	if (!baja) {
		tt = mix(tt, texture(tex_tierra, wpos.xz / 23.0 + 0.37).rgb, 0.35);
	}
	c *= mix(vec3(1.0), clamp(tt / vec3(0.7, 0.51, 0.36), 0.45, 1.6), suelo_duro * 0.85);
	// roca: estratos horizontales, repisas con polvo de arena encima y grietas
	float banda = texture(ruido, vec2(wpos.y * 0.085 + n * 0.25, (wpos.x + wpos.z) * 0.0015)).r;
	float banda2 = texture(ruido, vec2(wpos.y * 0.31, (wpos.x - wpos.z) * 0.004)).r;
	if (roca > 0.01 && baja) {
		// calidad baja: una sola foto de pared proyectada de lado
		vec3 tb = texture(tex_pared, vec2(wpos.x + wpos.z, -wpos.y) / 15.0).rgb;
		c = mix(c, mix(tb, lum(tb) * COLOR.rgb * 2.0, 0.4) * (0.86 + 0.28 * banda), roca);
	} else if (roca > 0.01) {
		float canon = max(UV2.x, 0.0);
		float monte = max(-UV2.x, 0.0);
		vec3 tp = triplanar(tex_pared, wpos, wnor, vec2(16.0, 13.0));
		// estratos: capas horizontales según la altura, con la foto de la pared encima para el detalle
		float hz = (wpos.x * 0.7 + wpos.z * 0.7) + n * 20.0;
		vec3 te = texture(tex_estratos, vec2(hz / 60.0, -(wpos.y + (n2 - 0.5) * 2.0) / 34.0)).rgb;
		te *= clamp(lum(tp) / 0.5, 0.6, 1.4);
		vec3 tr = triplanar(tex_roca, wpos, wnor, vec2(20.0, 20.0));
		vec3 tf = mix(tp, te * 0.95, canon * 0.75);
		tf = mix(tf, mix(tr * 1.45, tp, smoothstep(0.75, 0.4, wnor.y) * 0.5), monte);
		// el color de la zona tiñe un poco la foto, y los estratos grandes rompen la repetición
		vec3 cr = mix(tf, lum(tf) * COLOR.rgb * 2.0, 0.35) * (0.86 + 0.28 * banda) * (0.94 + 0.12 * banda2);
		cr = mix(cr, vec3(0.8, 0.6, 0.4) * (0.8 + 0.4 * n3), smoothstep(0.78, 0.92, wnor.y) * 0.45);
		c = mix(c, cr, roca);
	}
	// hierba del río: matas más oscuras y claros
	float mata = texture(ruido, wpos.xz * 0.6 + vec2(0.4, 0.8)).r;
	vec3 cg = COLOR.rgb * (0.72 + 0.5 * mata) * (0.92 + 0.12 * n3);
	cg = mix(cg, cg * vec3(1.15, 1.08, 0.7), smoothstep(0.6, 0.8, n) * 0.5);
	c = mix(c, cg, verde);
	float val = step(5000.0, UV2.x);
	if (val > 0.5) {
		// prado del valle: calvas de hierba seca que siguen las curvas de nivel, como peinadas
		float tira = texture(ruido, vec2(wpos.y * 0.42 + n * 0.5, (wpos.x + wpos.z) * 0.021)).r;
		float seca = smoothstep(0.56, 0.72, tira) * smoothstep(0.35, 0.6, n2 * 0.5 + n * 0.5);
		c = mix(c, vec3(0.43, 0.42, 0.26) * (0.85 + 0.3 * n3), seca * 0.8 * verde * smoothstep(0.05, 0.14, lum(COLOR.rgb)));
		// carretera: asfalto gastado con sus rayas, arcén y parches
		float lt = UV2.y - 1000.0;
		float al = abs(lt);
		float av = UV2.x - 10000.0;
		float hay = smoothstep(0.42, 0.6, COLOR.a + (n - 0.5) * 0.5);
		float asf = (1.0 - smoothstep(8.45, 8.75, al + (n3 - 0.5) * 0.35)) * hay;
		vec3 ta = texture(tex_asfalto, wpos.xz / 5.0).rgb;
		vec3 as = vec3(0.21, 0.215, 0.225) * clamp(ta / 0.42, 0.6, 1.5) * (0.88 + 0.24 * nm + 0.1 * n);
		as *= 1.0 - 0.16 * (smoothstep(0.75, 0.0, abs(abs(al - 4.1) - 1.0)));          // rodera más oscura
		as = mix(as, as * 0.72, smoothstep(0.66, 0.7, texture(ruido, wpos.xz * 0.021 + 0.4).r) * 0.6);
		float gasto = 0.72 + 0.28 * smoothstep(0.3, 0.55, n2);
		float pint = raya(al, 7.75, 0.17) + raya(al, 0.16, 0.12) + raya(al, 4.1, 0.13) * step(fract(av / 12.0), 0.42);
		as = mix(as, vec3(0.8, 0.8, 0.77), clamp(pint, 0.0, 1.0) * gasto * 0.9);
		c = mix(c, as, asf);
		// gravilla del borde
		c = mix(c, vec3(0.42, 0.38, 0.31) * (0.8 + 0.4 * n3), (smoothstep(8.4, 8.8, al) - smoothstep(9.3, 10.4, al + n * 0.8)) * hay * 0.8);
	}
	if (UV2.y < 1.0) {
		// las dunas del horizonte pasan a lomas con bosque
		c = mix(c, mix(vec3(0.1, 0.17, 0.12), vec3(0.18, 0.27, 0.12), smoothstep(0.4, 0.62, nm)), valle);
	}
	// capa de arena por encima: grano fino irregular y polvo que corre a ras de suelo con el viento
	if (!baja) {
		float g1 = texture(ruido, wpos.xz * 3.7 + vec2(0.2, 0.9)).r;
		float g2 = texture(ruido, wpos.xz * 9.3 + vec2(0.6, 0.1)).r;
		c *= 0.95 + 0.07 * g1 + 0.05 * g2;
		vec2 corre = wpos.xz * 0.08 - eje * TIME * 0.35;
		float polvo = smoothstep(0.55, 0.85, texture(ruido, corre).r) * smoothstep(0.4, 0.8, texture(ruido, corre * 0.37 + vec2(0.3, 0.7)).r);
		c = mix(c, vec3(0.95, 0.8, 0.58), polvo * 0.18);
	}
	// pista: rodadas pintadas en el suelo (siguen el relieve, nunca lo atraviesan)
	float lat = UV2.y - 1000.0;
	float xp = lat / 5.0;
	float banda_p = smoothstep(1.0, 0.55, abs(xp));
	float rodada = smoothstep(0.16, 0.0, abs(abs(xp) - 0.42));
	float corte = texture(ruido, vec2(dot(wpos.xz, vec2(0.13, 0.07)), lat * 0.05)).r;
	float pista = banda_p * (0.22 + 0.4 * rodada) * (0.75 + 0.5 * corte) * (1.0 - roca) * (1.0 - verde * 0.6) * (1.0 - val);
	c = mix(c, c * vec3(0.62, 0.52, 0.42), clamp(pista, 0.0, 1.0));
	c = mix(c, c * vec3(0.55, 0.5, 0.48), mojado);
	// lo muy claro (sal, arena pálida) se comprime: al sol se quemaba y se perdía todo el dibujo
	float mx = max(c.r, max(c.g, c.b));
	c *= mix(1.0, (0.5 + (mx - 0.5) * 0.42) / max(mx, 0.001), step(0.5, mx));
	nube = nubes > 0.01 ? nubes * smoothstep(0.5, 0.66, texture(ruido, wpos.xz * 0.0012 + eje * TIME * 0.0085).r) : 0.0;
	ALBEDO = c;
	AO = sombra_ao;
	ROUGHNESS = mix(0.95, 0.45, mojado);
}
// luz de la arena: crestas muy iluminadas, sotavento en sombra fría y una franja naranja saturada en el borde
void light() {
	float ndl = dot(NORMAL, LIGHT);
	float luz = smoothstep(-0.05, 0.6, ndl) * (0.9 + 0.16 * (1.0 - sombra_ao));
	vec3 borde = vec3(1.0, 0.45, 0.12) * exp(-pow((ndl - 0.08) * 6.0, 2.0)) * 0.55 * borde_k;
	vec3 sombra = vec3(0.32, 0.36, 0.55) * (1.0 - luz) * 0.35;
	if (!LIGHT_IS_DIRECTIONAL) {
		// faros: llegan rasantes y la arena los devuelve igual (antes solo salía la franja naranja)
		luz = 0.3 + 0.7 * smoothstep(-0.05, 0.4, ndl);
		borde = vec3(0.0);
		sombra = vec3(0.0);
	}
	float at = LIGHT_IS_DIRECTIONAL ? ATTENUATION * (1.0 - 0.58 * nube) : ATTENUATION;
	DIFFUSE_LIGHT += LIGHT_COLOR * at * (luz + borde + sombra) / PI;
	// donde no da el sol (sombras de los coches, sotavento de las dunas) todo tira a azul noche
	if (LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += sombra_azul * (1.0 - at * smoothstep(-0.05, 0.12, ndl)) / max(ALBEDO, vec3(0.06));
	}
}
"""
	var nt := NoiseTexture2D.new()
	nt.width = 256
	nt.height = 256
	nt.seamless = true
	var fn := FastNoiseLite.new()
	fn.frequency = 0.02
	nt.noise = fn
	_ruido_tex = nt
	if Datos.compatible:
		# solo los colores por vértice (arena, roca, hierba ya calculados): lo más seguro para gráficas viejas
		var sm := StandardMaterial3D.new()
		sm.vertex_color_use_as_albedo = true
		sm.roughness = 1.0
		sm.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		material = sm
	else:
		var shm := ShaderMaterial.new()
		shm.shader = Datos.cache_shader(sh)
		shm.set_shader_parameter("ruido", nt)
		shm.set_shader_parameter("mojado", mojado)
		shm.set_shader_parameter("eje", eje_dunas)
		# en el móvil siempre el camino ligero del shader (roca en un plano, sin relieve de rizos ni grano)
		shm.set_shader_parameter("baja", calidad_baja or OS.has_feature("mobile"))
		for nom in ["arena", "tierra", "roca", "pared", "estratos", "asfalto"]:
			shm.set_shader_parameter("tex_" + nom, load("res://texturas/%s.png" % nom))
		material = shm
	await Datos.respira("material del suelo")
	_construir_marcas()
	await _construir_fondo()
	await Datos.respira("horizonte")
	await _construir_tramos()
	# solo lo de alrededor de la salida; el resto se va haciendo mientras se juega (antes tardaba muchísimo en cargar)
	_crear_gemelo()
	_hace_lista([Vector3.ZERO])
	_encarga(26)
	await _montar_muestra()
	while _recoge_troceos(3):
		await get_tree().process_frame
		Datos._resp_t = Time.get_ticks_usec()


var _valles: Array = []


## Un trocito de obra por llamada: el quitamiedos y las casas del valle que se acerca
func _obras_valle(focos: Array) -> void:
	for v: Dictionary in _valles:
		if v["obras"] == null:
			for f: Vector3 in focos:
				var av := tramos.rc(f.x, f.z).x
				if av > float(v["tr"]["a0"]) - 750.0 and av < float(v["tr"]["a1"]) + 100.0:
					v["obras"] = Valle.obras(self, v["tr"], av)
					break
		if v["obras"] != null and not (v["obras"] as Array).is_empty():
			es_tramo = true
			((v["obras"] as Array).pop_front() as Callable).call()
			es_tramo = false
			return


var _ciudades: Array = []


func _tr_de(tipo: int) -> Dictionary:
	for c: Dictionary in _ciudades:
		if int(c["tr"]["tipo"]) == tipo:
			return c["tr"]
	return {}


## Va colocando la ciudad o la gruta (primero lo de fuera, luego la catedral por dentro y el submundo) según se van leyendo los modelos
func _obras_ciudad(focos: Array, todo := false) -> void:
	for c: Dictionary in _ciudades:
		var cola: Array = c["cola"]
		var G = c["mod"]          # Ciudad o Gruta: se cargan igual
		if cola.is_empty() and not (c["faltan"] as Array).is_empty():
			var cerca := todo
			for f: Vector3 in focos:
				var av := tramos.rc(f.x, f.z).x
				cerca = cerca or (av > float(c["tr"]["a0"]) - 900.0 and av < float(c["tr"]["a1"]) + 200.0)
			while todo and not bool(G.lista(c["faltan"][0])):          # que lo acabe de leer sin parar el dibujo
				await get_tree().process_frame
				Datos._resp_t = Time.get_ticks_usec()
			if cerca and (todo or bool(G.lista(c["faltan"][0]))):
				cola.append_array(G.obras(self, c["tr"], (c["faltan"] as Array).pop_front(), calidad_baja))
		var t0 := Time.get_ticks_usec()
		for _k in (cola.size() if todo else mini(2, cola.size())):
			if todo:
				await Datos.respira("obras")
			elif Time.get_ticks_usec() - t0 > 2500:
				break
			(cola.pop_front() as Callable).call()


## Mantiene generados los trozos alrededor de los focos (cámaras). presupuesto = trozos nuevos por llamada
func actualizar(focos: Array, presupuesto := 3) -> void:
	if neon or costa or tumba != null:
		return
	if fondo and not focos.is_empty():
		var f0: Vector3 = focos[0]
		fondo.position = Vector3(f0.x, 0.0, f0.z)
		if fondo_alto:
			fondo_alto.position = fondo.position
			fondo_alto.visible = f0.y > 70.0
			for p: String in ([] if Datos.compatible else ["nubes", "sombra_azul", "sombra_ao", "borde_k", "mojado"]):          # el suelo del horizonte es una copia: que siga al bueno
				(fondo.material_override as ShaderMaterial).set_shader_parameter(p, (material as ShaderMaterial).get_shader_parameter(p))
		if not _valles.is_empty():
			_obras_valle(focos)
		if not _ciudades.is_empty():
			_obras_ciudad(focos)
	if _muestra != null and focos.size() > 0 and focos[0] != Vector3.ZERO:
		_muestra_n += 1
		if _muestra_n > 45:
			_muestra.queue_free()
			_muestra = null
	_recoge(presupuesto)
	if not _troceos.is_empty():
		_recoge_troceos(1)
	# la lista solo se rehace cuando la cámara se ha movido unos metros
	var ahora := PackedVector2Array()
	for f: Vector3 in focos:
		ahora.append((Vector2(f.x, f.z) / 8.0).floor())
	if ahora != _vistos:
		_vistos = ahora
		_hace_lista(focos)
	_encarga(3)


func _hace_lista(focos: Array) -> void:
	var necesarios := {}
	var r_celdas := int(ceil(radio / TAM_TROZO))
	for f in focos:
		var fc := Vector2i(int(floor(f.x / TAM_TROZO)), int(floor(f.z / TAM_TROZO)))
		for dx in range(-r_celdas, r_celdas + 1):
			for dz in range(-r_celdas, r_celdas + 1):
				var k := fc + Vector2i(dx, dz)
				var centro := Vector2((k.x + 0.5) * TAM_TROZO, (k.y + 0.5) * TAM_TROZO)
				var d := centro.distance_to(Vector2(f.x, f.z))
				if d > radio:
					continue
				var lod := 0 if d < RADIO_LOD else 1
				if not necesarios.has(k) or necesarios[k][0] > lod:
					necesarios[k] = [lod, d]
	_necesarios = necesarios
	# quitar los que sobran
	for k in trozos.keys():
		if not necesarios.has(k):
			trozos[k]["nodo"].queue_free()
			trozos.erase(k)
			_alturas.erase(k)
			hitos.erase(k)
	# los que faltan, primero los más cercanos (los que no tienen nada puesto, antes que los que solo mejoran)
	var ya := {}
	for d: Dictionary in _listos:
		ya[d["k"]] = d["lod"]
	for q: Array in _en_obra:
		ya[q[1]] = q[2]
	_pend = []
	for k in necesarios.keys():
		var lod: int = necesarios[k][0]
		if (not trozos.has(k) or trozos[k]["lod"] != lod) and ya.get(k, -1) != lod:
			_pend.append([necesarios[k][1] + (90.0 if trozos.has(k) else 0.0), k, lod])
	_pend.sort_custom(func(a, b): return a[0] < b[0])


## Todas las cuentas de un trozo, sin tocar nada del juego: esto corre en otro núcleo (lo hace el gemelo, ver _crear_gemelo)
func _calcula(k: Vector2i, lod: int) -> Dictionary:
	var celdas := 16 if lod == 0 else 8
	var x0 := k.x * TAM_TROZO
	var z0 := k.y * TAM_TROZO
	var paso := TAM_TROZO / celdas
	var n := celdas + 1
	var w := n + 2
	var hs := PackedFloat32Array()
	hs.resize(w * w)
	var zs: Array = []
	zs.resize(n * n)
	var rocas := PackedFloat32Array()
	rocas.resize(n * n)
	var verdes := PackedFloat32Array()
	verdes.resize(n * n)
	var tipos := PackedInt32Array()
	tipos.resize(n * n)
	var pesos := PackedFloat32Array()
	pesos.resize(n * n)
	var lats := PackedFloat32Array()
	lats.resize(n * n)
	var avs := PackedFloat32Array()        # valle: avance de cada vértice y cuánto bosque tiene
	var bos := PackedFloat32Array()
	for jz in range(-1, n + 1):
		for ix in range(-1, n + 1):
			var x := x0 + ix * paso
			var z := z0 + jz * paso
			var zw := zonas(x, z)
			hs[(jz + 1) * w + (ix + 1)] = _altura_con(x, z, zw)
			if ix >= 0 and jz >= 0 and ix < n and jz < n:
				var kk0 := jz * n + ix
				zs[kk0] = zw
				rocas[kk0] = tramos.b_roca * tramos.b_peso
				verdes[kk0] = tramos.b_verde * tramos.b_peso
				tipos[kk0] = tramos.b_tipo
				pesos[kk0] = tramos.b_peso
				lats[kk0] = tramos.b_l
				if tramos.b_tipo == Tramos.VALLE:
					if avs.is_empty():
						avs.resize(n * n)
						bos.resize(n * n)
					avs[kk0] = tramos.b_a
					bos[kk0] = tramos.bosque(tramos.b_tr, x, z, tramos.b_a, tramos.b_l)
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	uvs.resize(n * n)
	var uvs2 := PackedVector2Array()
	uvs2.resize(n * n)
	verts.resize(n * n)
	norms.resize(n * n)
	cols.resize(n * n)
	# colores del mapa de esta carrera (Gran Erg, Salinas, Cañón Rojo, Desierto Negro)
	var c_erg: Color = mapa["erg"]
	var c_cara: Color = mapa["cara"]
	var c_ham: Color = mapa["ham"]       # llanura de grava (reg)
	var c_fesh: Color = mapa["fesh"]
	var c_chott: Color = mapa["chott"]
	var c_m1: Color = mapa["mancha1"]
	var c_m2: Color = mapa["mancha2"]
	var k_roca: Color = mapa["roca"]
	for jz in n:
		for ix in n:
			var kk := jz * n + ix
			var h := hs[(jz + 1) * w + (ix + 1)]
			var hl := hs[(jz + 1) * w + ix]
			var hr := hs[(jz + 1) * w + ix + 2]
			var hb := hs[jz * w + ix + 1]
			var hf := hs[(jz + 2) * w + ix + 1]
			var x := x0 + ix * paso
			var z := z0 + jz * paso
			verts[kk] = Vector3(x, h, z)
			var nn := Vector3(hl - hr, 2.0 * paso, hb - hf).normalized()
			norms[kk] = nn
			var zw: Vector4 = zs[kk]
			var empinado := clampf((1.0 - nn.y) * 3.0, 0.0, 1.0)
			var erg := c_erg.lerp(c_cara, empinado * 0.7)
			var bl := clampf(n_blanda.get_noise_2d(x, z) * 1.5 + 0.35, 0.0, 1.0)
			erg = erg.lerp(c_fesh, bl * 0.35)
			var c := erg * zw.x + c_ham * zw.y + c_fesh * zw.z + c_chott * zw.w
			# vertex colors no uniformes (estilo PS2): manchas grandes que tiran a rojo o a amarillo,
			# valles más oscuros y un temblor de color distinto en cada vértice
			var vm := n_campo.get_noise_2d(x * 3.1 + 517.0, z * 3.1 - 211.0)
			var vt := n_ondula.get_noise_2d(x * 2.4 - 93.0, z * 2.4 + 41.0)
			c = c.lerp(c_m1, clampf(vm, 0.0, 1.0) * 0.38)
			c = c.lerp(c_m2, clampf(-vm, 0.0, 1.0) * 0.3)
			c = c * (1.0 + vt * 0.12)
			var hv := hash(Vector2i(int(x * 2.0), int(z * 2.0)))
			var j1 := float(hv & 255) / 255.0 - 0.5
			var j2 := float((hv >> 8) & 255) / 255.0 - 0.5
			c = Color(c.r * (1.0 + j1 * 0.09), c.g * (1.0 + (j1 + j2) * 0.045), c.b * (1.0 + j2 * 0.08))
			c = c.darkened(clampf(-(h - (hl + hr + hb + hf) * 0.25) * 0.6, 0.0, 0.18))
			# tramos: roca de las paredes y montañas, hierba del río, arena mojada del cauce
			var tp := tipos[kk]
			var pw := pesos[kk]
			var roca := rocas[kk]
			if tp != Tramos.NINGUNO and tp != Tramos.MEGADUNAS:
				roca = maxf(roca, smoothstep(0.8, 0.55, nn.y) * pw)
			var verde := verdes[kk]
			if roca > 0.0:
				var c_roca := Color(0.56, 0.45, 0.36)
				if tp == Tramos.MONTANAS:
					c_roca = Color(0.5, 0.4, 0.33).lerp(Color(0.46, 0.44, 0.43), clampf((h - 25.0) / 70.0, 0.0, 1.0))
				elif tp == Tramos.DESFILADERO:
					c_roca = Color(0.7, 0.36, 0.2)
				elif tp == Tramos.ACANTILADO:
					c_roca = Color(0.64, 0.42, 0.27)
				elif tp == Tramos.CUEVA:
					c_roca = Color(0.62, 0.45, 0.33)
				elif tp == Tramos.MONOLITOS:
					c_roca = Color(0.70, 0.38, 0.25)
				elif tp == Tramos.TORRE:
					c_roca = Color(0.58, 0.32, 0.23).lerp(Color(0.34, 0.22, 0.22), clampf(-h / 60.0, 0.0, 1.0))
				elif tp == Tramos.CRATER:
					c_roca = Color(0.42, 0.34, 0.3)
				elif tp == Tramos.SALTOS:
					c_roca = Color(0.6, 0.44, 0.3)
				elif tp == Tramos.CORNISA:
					c_roca = Color(0.52, 0.4, 0.32).lerp(Color(0.3, 0.26, 0.24), clampf(-h / 50.0, 0.0, 1.0))
				c_roca = c_roca * k_roca * (1.0 + vt * 0.15 + j1 * 0.08)
				c = c.lerp(c_roca, roca)
			if tp == Tramos.PANTANO and pw > 0.0:
				# barro oscuro con matas verdes
				var c_barro := Color(0.27, 0.23, 0.14).lerp(Color(0.33, 0.3, 0.17), clampf(vm + 0.5, 0.0, 1.0)) * (1.0 + j1 * 0.1)
				c = c.lerp(c_barro, pw * 0.9)
				c = c.lerp(Color(0.24, 0.36, 0.13) * (1.0 + vt * 0.15), verde * pw)
			if tp == Tramos.MONOLITOS and pw > 0.0:
				# arena roja con manchas claras de arcilla y corros de hierba seca
				var c_ar := Color(0.70, 0.36, 0.215).lerp(Color(0.80, 0.50, 0.33), clampf(vm * 1.2 + 0.35, 0.0, 1.0)) * (1.0 + j1 * 0.09 + vt * 0.14)
				c = c.lerp(c_ar, pw * 0.92 * (1.0 - roca))
			if tp == Tramos.FABRICAS and pw > 0.0:
				# hormigón sucio con manchas de aceite; la calle principal, asfalto
				var c_horm := Color(0.46, 0.44, 0.41) * (1.0 + j1 * 0.12 + vm * 0.08)
				var lat_f := absf(tramos.b_l) if tramos.b_tipo == Tramos.FABRICAS else 99.0
				if lat_f < 11.0:
					c_horm = Color(0.24, 0.24, 0.25) * (1.0 + j1 * 0.1)
				c = c.lerp(c_horm, pw)
			if tp == Tramos.CIUDAD and pw > 0.0:
				var zc := tramos.rc(x, z).x - float(_tr_de(Tramos.CIUDAD).get("M", 0.0))
				if zc > 2.0 and zc < 642.0 and absf(lats[kk]) < 150.0:
					c = c.lerp(Color(0.24, 0.19, 0.14) * (1.0 + j1 * 0.1), pw)          # tierra de los patios
				if zc > 600.0 and zc < 1212.0 and h < 9.0 and absf(lats[kk]) < 112.0:
					c = Color(0.11, 0.045, 0.035) * (1.0 + j1 * 0.2)          # roca quemada junto a la lava
					roca = 0.0
			if tp == Tramos.CUEVA and pw > 0.0:
				# bajo la montaña, piedra a oscuras (casi todo lo tapa el modelo)
				var zg := tramos.rc(x, z).x - float(_tr_de(Tramos.CUEVA).get("M", 0.0))
				if Gruta.bajo_techo(zg, lats[kk]):
					c = Color(0.045, 0.05, 0.085) * (1.0 + j1 * 0.2)
					roca = 0.0
			if tp == Tramos.RIO and pw > 0.0:
				var humedo := (1.0 - smoothstep(Tramos.NIVEL_AGUA - 0.3, Tramos.NIVEL_AGUA + 1.2, h)) * pw
				c = c.lerp(Color(0.42, 0.34, 0.24), humedo * 0.8)
				var c_verde := Color(0.36, 0.5, 0.19).lerp(Color(0.52, 0.56, 0.22), clampf(vm + 0.5, 0.0, 1.0))
				c_verde = c_verde * (1.0 + j1 * 0.12 + vt * 0.1)
				c = c.lerp(c_verde, verde)
			var en_valle := tp == Tramos.VALLE and pw > 0.02
			if en_valle:
				roca = 0.0
				var bo := bos[kk]
				# prado: verde vivo con manchas; bajo los árboles, casi negro
				var c_prado := Color(0.13, 0.235, 0.075).lerp(Color(0.235, 0.33, 0.1), clampf(vm * 1.3 + 0.5, 0.0, 1.0)) * (1.0 + j1 * 0.1 + vt * 0.16)
				c_prado = c_prado.lerp(Color(0.06, 0.1, 0.045), clampf(bo * 1.15, 0.0, 0.92))
				c = c.lerp(c_prado, verde)
			uvs[kk] = Vector2(roca, verde)
			# x: desfiladero (+) o montaña (-); y: lateral respecto a la ruta (+1000: así 0 = lejos, para el fondo)
			uvs2[kk] = Vector2(pw if tp == Tramos.DESFILADERO else (-pw if tp == Tramos.MONTANAS else 0.0), clampf(lats[kk], -60.0, 60.0) + 1000.0)
			c.a = zw.y
			if en_valle:
				# avance y lateral exactos para pintar la carretera (los de la rejilla de 16 m harían eses)
				var ex := Vector2(avs[kk], lats[kk])
				if absf(ex.y) < 18.0:
					var ep := ruta.proyectar(x, z, ruta.indice(ex.x))
					ex = Vector2(ep.x, ep.y)
				uvs2[kk] = Vector2(10000.0 + ex.x, clampf(ex.y, -60.0, 60.0) + 1000.0)
				c.a = pw
				if Datos.compatible and absf(ex.y) < 9.5 and pw > 0.4:
					c = Color(0.27, 0.27, 0.28) if absf(ex.y) > 1.2 else Color(0.5, 0.5, 0.48)      # sin shader propio: gris a mano
			cols[kk] = c
	var idx := PackedInt32Array()
	for jz in celdas:
		for ix in celdas:
			var a := jz * n + ix
			var b := a + 1
			var c2 := a + n
			var d := c2 + 1
			idx.append_array([a, b, c2, b, d, c2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_TEX_UV2] = uvs2
	arr[Mesh.ARRAY_INDEX] = idx
	var alt := PackedFloat32Array()
	alt.resize(n * n)
	for jz in n:
		for ix in n:
			alt[jz * n + ix] = hs[(jz + 1) * w + (ix + 1)]
	_alturas = {k: alt}          # lo que se apoya en el suelo se apoya en esta malla
	hitos.clear()
	var cosas: Array = []
	var hito := {}
	if tipos.has(Tramos.VALLE):
		Valle.arboles(self, cosas, k, x0, z0, lod, {"n": n, "hs": hs, "bos": bos, "lats": lats, "avs": avs, "pesos": pesos, "tipos": tipos})
	if lod == 0:
		hito = _props(cosas, k, x0, z0)
	return {"k": k, "lod": lod, "arr": arr, "alt": alt, "cosas": cosas, "hito": hito, "choca": hitos.get(k)}


## Pone en el mapa un trozo ya calculado: aquí solo se crean los nodos
func _monta(d: Dictionary) -> void:
	var k: Vector2i = d["k"]
	if trozos.has(k):
		trozos[k]["nodo"].queue_free()
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d["arr"])
	var raiz := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(mi)
	for q: Dictionary in d["cosas"]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = q.get("col", false)
		mm.use_custom_data = q.get("cus", false)
		mm.mesh = _malla_de(q["m"])
		mm.instance_count = q["n"]
		mm.buffer = q["b"]
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		if q["m"] == "arbol":
			mmi.material_override = Valle.material_arbol()
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if q.get("som", false) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = q.get("ran", 0.0)
		raiz.add_child(mmi)
	if d["choca"] != null:
		hitos[k] = d["choca"]
	else:
		hitos.erase(k)
	if not (d["hito"] as Dictionary).is_empty():
		_monta_hito(raiz, d["hito"])
	add_child(raiz)
	_alturas[k] = d["alt"]
	trozos[k] = {"nodo": raiz, "lod": d["lod"]}


var _muestra: Node3D               # un ejemplar de cada cosa bajo la salida: la gráfica lo prepara todo antes de arrancar
var _muestra_n := 0


## Enseña una vez cada cosa del mapa (enterrada delante de la salida) para que la gráfica no se pare a prepararla a mitad de carrera
func _montar_muestra() -> void:
	_muestra = Node3D.new()
	add_child(_muestra)
	var p := punto(9.0, 0.0)
	_muestra.position = p - Vector3(0, 3.0, 0)
	var ids := ["roca", "mata", "0", "1", "2", "3", "salvia"]
	if tramos.lista.any(func(t: Dictionary) -> bool: return int(t["tipo"]) == Tramos.RIO):
		ids.append_array(["palmera", "arbusto"])
	if not _valles.is_empty():
		ids.append("arbol")
	for q: String in ids:
		await Datos.respira("muestra " + q)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = q == "salvia"
		mm.use_custom_data = q == "arbol"
		mm.mesh = _malla_de(q)
		mm.instance_count = 1
		mm.set_instance_transform(0, Transform3D(Basis.from_scale(Vector3.ONE * 0.05), Vector3.ZERO))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		if q == "arbol":
			mmi.material_override = Valle.material_arbol()
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_muestra.add_child(mmi)
	for id: String in Hitos.TIPOS + (["iglesia", "caserio", "vacas", "balas"] if not _valles.is_empty() else []):
		await Datos.respira("hito " + id)
		Hitos.malla(id)          # hacerlas cuesta varios milisegundos: aquí no se nota
	Hitos.aspas()
	# los materiales de los biomas, en un cuadradito cada uno
	var cu := QuadMesh.new()
	cu.size = Vector2(0.1, 0.1)
	var vistos := {}
	for t: Dictionary in _troceos:
		vistos[t["mat"]] = true
	vistos[ModeloCoche.material_mapa()] = true
	for mat: Material in vistos:
		var mi := MeshInstance3D.new()
		mi.mesh = cu
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_muestra.add_child(mi)


func _malla_de(q: String) -> Mesh:
	match q:
		"roca":
			if _malla_roca == null:
				_malla_roca = _hacer_roca((mapa.get("cara", Color(0.6, 0.42, 0.25)) as Color).lerp(Color(0.5, 0.44, 0.38), 0.45))
			return _malla_roca
		"mata":
			if _malla_mata == null:
				_malla_mata = _hacer_mata()
			return _malla_mata
		"salvia":
			if _malla_salvia == null:
				_malla_salvia = Tramos.Monolitos.mata()
			return _malla_salvia
		"palmera":
			if _malla_palmera == null:
				_malla_palmera = _hacer_palmera()
			return _malla_palmera
		"arbusto":
			if _malla_arbusto == null:
				_malla_arbusto = _hacer_arbusto()
			return _malla_arbusto
		"arbol":
			return Valle._cuadro()
	if _mallas_extra.is_empty():
		_mallas_extra = [_malla_cactus(), _malla_huesos(), _malla_neumatico(), _malla_chatarra()]
	return _mallas_extra[int(q)]


## Apunta una copia en la lista de un MultiMesh (el formato que se manda entero a la gráfica)
static func apunta(b: PackedFloat32Array, t: Transform3D) -> void:
	b.append_array([t.basis.x.x, t.basis.y.x, t.basis.z.x, t.origin.x, t.basis.x.y, t.basis.y.y, t.basis.z.y, t.origin.y,
		t.basis.x.z, t.basis.y.z, t.basis.z.z, t.origin.z])


# ------------------------------------------------------------------ el hilo que calcula los trozos

var _gemelo: Terreno               # hace las cuentas en otro núcleo: misma ruta y mismos ruidos, pero sus propios apuntes
var _tarea := -1
var _salida: Array = []            # (del gemelo) lo que lleva calculado del encargo
var _en_obra: Array = []           # el encargo que tiene ahora entre manos
var _listos: Array = []            # calculados, a falta de ponerlos
var _pend: Array = []              # los que faltan: [distancia, trozo, detalle], el más cercano primero
var _necesarios := {}
var _vistos := PackedVector2Array()          # dónde estaban las cámaras al hacer la lista


func _crear_gemelo() -> void:
	var g := Terreno.new()
	g.radio = radio
	g.calidad_baja = calidad_baja
	g.semilla = semilla
	g.mapa = mapa
	g.eje_dunas = eje_dunas
	g.ruta = ruta
	for q in ["n_zona", "n_zona2", "n_warp", "n_campo", "n_fase", "n_ondula", "n_rizo", "n_piedra", "n_blanda"]:
		g.set(q, get(q))
	var t := Tramos.new()
	t.ruta = ruta
	t.lista = tramos.lista.duplicate(true)
	t.tramo_i = tramos.tramo_i
	t._celdas = tramos._celdas
	for q in ["n_monte", "n_monte2", "n_det", "n_borde"]:
		t.set(q, tramos.get(q))
	g.tramos = t
	for c: Dictionary in _ciudades:
		g._ciudades.append({"tr": c["tr"]})
	_gemelo = g


func _faena(lote: Array) -> void:
	for q: Array in lote:
		_salida.append(_calcula(q[1], q[2]))


func _encarga(cuantos: int) -> void:
	if _tarea >= 0 or _pend.is_empty() or _gemelo == null:
		return
	var lote := _pend.slice(0, cuantos)
	_pend = _pend.slice(cuantos)
	_en_obra = lote
	_tarea = WorkerThreadPool.add_task(_gemelo._faena.bind(lote), false, "trozos de mapa")


func _recoge(cuantos: int) -> void:
	if _tarea >= 0 and WorkerThreadPool.is_task_completed(_tarea):
		WorkerThreadPool.wait_for_task_completion(_tarea)
		_tarea = -1
		_en_obra = []
		_listos.append_array(_gemelo._salida)
		_gemelo._salida = []
	var puestos := 0
	while puestos < cuantos and not _listos.is_empty():
		var d: Dictionary = _listos.pop_front()
		if _necesarios.has(d["k"]) and int(_necesarios[d["k"]][0]) == int(d["lod"]):
			_monta(d)
			puestos += 1


## ¿Está ya puesto lo que rodea a este sitio?
func listo_en(p: Vector3, dist := 150.0) -> bool:
	if neon or costa or tumba != null:
		return true
	for k: Vector2i in _necesarios:
		if not trozos.has(k) and Vector2((k.x + 0.5) * TAM_TROZO, (k.y + 0.5) * TAM_TROZO).distance_to(Vector2(p.x, p.z)) < dist:
			return false
	return not _necesarios.is_empty()


func _exit_tree() -> void:
	for t: Dictionary in _troceos:
		if int(t["id"]) >= 0:
			WorkerThreadPool.wait_for_task_completion(t["id"])
	_troceos.clear()
	if _tarea >= 0:
		WorkerThreadPool.wait_for_task_completion(_tarea)
		_tarea = -1
	if _gemelo != null:
		_gemelo.free()
		_gemelo = null


func _props(cosas: Array, k: Vector2i, x0: float, z0: float) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = hash(Vector3i(k.x, k.y, semilla))
	var cz := zonas(x0 + 32.0, z0 + 32.0)
	var bt := tramos.b_tipo
	var bw := tramos.b_peso
	if bt == Tramos.VALLE and bw > 0.3 or (bt in Tramos.ENTEROS) and bw > 0.5:
		return {}
	var n_rocas := int(cz.y * 12.0 + cz.x * 2.0)
	var n_matas := int(cz.x * 5.0 + cz.z * 2.0)
	var rocoso := bt == Tramos.MONTANAS or bt == Tramos.DESFILADERO or bt == Tramos.ACANTILADO
	if rocoso:
		n_rocas = int(lerpf(n_rocas, 18.0, bw))
		n_matas = int(n_matas * (1.0 - bw * 0.6))
	elif bt == Tramos.MEGADUNAS:
		n_rocas = int(n_rocas * (1.0 - bw))
		n_matas = int(n_matas * (1.0 - bw * 0.7))
	elif bt == Tramos.RIO:
		n_rocas = int(n_rocas * (1.0 - bw * 0.7))
		n_matas = int(n_matas * (1.0 - bw))
	elif bt == Tramos.MONOLITOS:
		n_matas = 0
		n_rocas = int(n_rocas * (1.0 - bw * 0.5))
		_salvias(cosas, r, x0, z0, bw)
	if bw > 0.2 and bt == Tramos.RIO:
		_props_rio(cosas, r, x0, z0, bw)
	for tipo in 2:
		var cuantos := n_rocas if tipo == 0 else n_matas
		if cuantos <= 0:
			continue
		var b2 := PackedFloat32Array()
		for i in cuantos:
			var x := x0 + r.randf() * TAM_TROZO
			var z := z0 + r.randf() * TAM_TROZO
			var e := r.randf_range(0.3, 1.4) if tipo == 0 else r.randf_range(0.5, 1.1)
			if tipo == 0 and r.randf() < (0.06 + (0.14 * bw if rocoso else 0.0)):
				e = r.randf_range(2.5, 6.0 if rocoso else 5.0)
			if rocoso and normal(x, z).y < 0.8:
				e = 0.01
			var b := Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(e, e * r.randf_range(0.5, 0.9), e * r.randf_range(0.7, 1.2)))
			apunta(b2, Transform3D(b, Vector3(x, altura(x, z) - e * 0.12, z)))
		cosas.append({"m": "roca" if tipo == 0 else "mata", "b": b2, "n": cuantos, "ran": 160.0})      # piedras y matas pequeñas: de lejos ni se distinguen
	var hito := _hito(k, x0, z0, bt, bw, r.randi())
	# cactus, huesos, neumáticos viejos y coches abandonados (fuera de la pista)
	var cuantos_x := [int(cz.y * 4.0 + cz.z * 3.0 + cz.x * 1.2 + r.randf() * 1.5), int(r.randf() * 2.2), 1 if r.randf() < 0.25 else 0, 1 if r.randf() < 0.07 else 0]
	if bt != Tramos.NINGUNO:
		cuantos_x[0] = int(cuantos_x[0] * (1.0 - bw * (0.5 if rocoso else 0.9)))
		cuantos_x[3] = 0 if bw > 0.3 else cuantos_x[3]
	for tipo in 4:
		if cuantos_x[tipo] <= 0:
			continue
		var b3 := PackedFloat32Array()
		for i in cuantos_x[tipo]:
			var x := x0 + r.randf() * TAM_TROZO
			var z := z0 + r.randf() * TAM_TROZO
			var q := ruta.proyectar(x, z)
			if absf(q.y) < 14.0 or (rocoso and normal(x, z).y < 0.85) or altura(x, z) < Tramos.NIVEL_AGUA + 0.3:
				continue
			var e := r.randf_range(0.7, 1.4)
			var b := Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * e)
			if tipo == 3:
				b = b.rotated(Vector3.FORWARD, r.randf_range(-0.3, 0.3))
			apunta(b3, Transform3D(b, Vector3(x, altura(x, z) - (0.35 if tipo == 3 else 0.05), z)))
		if not b3.is_empty():
			cosas.append({"m": str(tipo), "b": b3, "n": b3.size() / 12, "ran": 260.0, "som": tipo in [0, 3]})
	return hito


func poner_valle(k: float) -> void:
	if material is ShaderMaterial:
		(material as ShaderMaterial).set_shader_parameter("valle", k)


func poner_nubes(k: float) -> void:
	if material is ShaderMaterial:
		(material as ShaderMaterial).set_shader_parameter("nubes", k)


var postes := {}                     # en la isla: trozo -> [x, z, radio] de palmeras, farolas, casetas… (los aparta Carrera._rail_costa)
var hitos := {}                      # trozo -> [x, z, radio]: contra esto se choca


## De vez en cuando, cerca de la ruta, algo grande que mirar (y contra lo que darse)
func _hito(k: Vector2i, x0: float, z0: float, bt: int, bw: float, sem: int) -> Dictionary:
	if bw > 0.05 or bt != Tramos.NINGUNO:
		return {}
	var r := RandomNumberGenerator.new()
	r.seed = hash(Vector3i(k.x * 3 + 1, k.y, semilla))
	var c := Vector2(x0 + r.randf_range(20.0, 44.0), z0 + r.randf_range(20.0, 44.0))
	var q := ruta.proyectar(c.x, c.y)
	var de := absf(q.y)
	if r.randf() > (0.42 if de < 120.0 else 0.12) or c.length() < 90.0:
		return {}
	var id: String = Hitos.TIPOS[r.randi() % Hitos.TIPOS.size()]
	var rad: float = Hitos.RADIOS[id]
	if de < rad + 15.0:
		return {}
	# solo donde el suelo sea medio llano
	var mn := INF
	var mx := -INF
	for a in 6:
		var p := c + Vector2.from_angle(a * TAU / 6.0) * rad * 0.8
		var y := _altura_con(p.x, p.y, zonas(p.x, p.y))
		mn = minf(mn, y)
		mx = maxf(mx, y)
		if tramos.b_tipo != Tramos.NINGUNO:
			return {}
	if mx - mn > (2.4 if id in ["arco", "costillas", "radiofaro", "molino"] else 1.3) or mn < Tramos.NIVEL_AGUA + 0.6:
		return {}
	var giro := r.randf() * TAU
	if id == "arco":
		# por debajo del arco se pasa: solo chocan las patas
		var d := Vector2(cos(giro), -sin(giro)) * 7.0
		hitos[k] = [[c.x + d.x, c.y + d.y, 2.9], [c.x - d.x, c.y - d.y, 2.9]]
	else:
		hitos[k] = [[c.x, c.y, rad * 0.72]]
	return {"id": id, "p": Vector3(c.x, mn - 0.05, c.y), "g": giro}


func _monta_hito(raiz: Node3D, d: Dictionary) -> void:
	var id: String = d["id"]
	var n := Node3D.new()
	n.position = d["p"]
	n.rotation.y = d["g"]
	var mi := MeshInstance3D.new()
	mi.mesh = Hitos.malla(id)
	mi.material_override = ModeloCoche.material_mapa()
	mi.visibility_range_end = 420.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	n.add_child(mi)
	raiz.add_child(n)
	if id == "molino":
		var g := MeshInstance3D.new()
		g.mesh = Hitos.aspas()
		g.material_override = ModeloCoche.material_mapa()
		g.position = Vector3(0, 7.7, 0.62)
		g.visibility_range_end = 300.0
		n.add_child(g)
		g.tree_entered.connect(func(): g.create_tween().set_loops().tween_property(g, "rotation:z", TAU, 3.4).as_relative())
	elif id == "campamento":
		var h := Efectos.humo(14)
		h.lifetime = 4.0
		h.position = Vector3(0.6, 0.9, -1.6)
		h.amount_ratio = 0.6
		h.emitting = true
		n.add_child(h)


## ¿Se mete en algo grande? Deja la normal como los quitamiedos
func choca_hito(x: float, z: float) -> bool:
	if hitos.is_empty():
		return false
	var k := Vector2i(int(floor(x / TAM_TROZO)), int(floor(z / TAM_TROZO)))
	var l = hitos.get(k)
	if l == null:
		return false
	for e: Array in l:
		var dx := x - float(e[0])
		var dz := z - float(e[1])
		if dx * dx + dz * dz < float(e[2]) * float(e[2]):
			tramos.normal_barrera = Vector2(dx, dz).normalized()
			return true
	return false


## Pedrusco de caras planas, más claro por arriba
static func _hacer_roca(col: Color) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var r := RandomNumberGenerator.new()
	r.seed = 21
	Ambiente.piedra(v, n, c, Vector3.ZERO, 0.62, r, 8)
	Ambiente.piedra(v, n, c, Vector3(0.42, -0.05, 0.28), 0.34, r, 6)
	for i in c.size():
		c[i] = Color(col.r * c[i].r * 1.08, col.g * c[i].g * 1.06, col.b * c[i].b * 1.04)
	var m := Ambiente._junta(v, n, c)
	m.surface_set_material(0, _mat_color(false))
	return m


## Arbusto seco: ramas que salen del suelo con sus hojas pequeñas
static func _hacer_mata() -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var r := RandomNumberGenerator.new()
	r.seed = 12
	for k in 24:
		var a := r.randf() * TAU
		var e := r.randf_range(0.25, 1.25)
		var d := Vector3(cos(a) * sin(e), cos(e), sin(a) * sin(e))
		var l := r.randf_range(0.45, 0.78)
		var p := d * l * Vector3(1.0, 0.95, 1.0).x
		var x := d.cross(Vector3(0.2, 1, 0.1)).normalized() * r.randf_range(0.09, 0.17)
		var y := d.rotated(x.normalized(), r.randf_range(-0.6, 0.6)) * r.randf_range(0.14, 0.24)
		var t := r.randf_range(0.7, 1.15)
		var verde := Color(0.42, 0.43, 0.22).lerp(Color(0.56, 0.46, 0.24), r.randf()) * t
		for q in [p - x, p + x, p + y, p + x, p - x, p - y]:
			v.push_back(q)
			n.push_back((d + Vector3(0, 0.6, 0)).normalized())
			c.push_back(Color(verde.r, verde.g, verde.b))
		if k % 3 == 0:
			var g := x * 0.12
			for q in [Vector3.ZERO - g, Vector3.ZERO + g, p]:
				v.push_back(q)
				n.push_back(Vector3.UP)
				c.push_back(Color(0.36, 0.27, 0.18))
	var m := Ambiente._junta(v, n, c)
	m.surface_set_material(0, _mat_color(true))
	return m


static func _mat_color(dos_caras: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	if dos_caras:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## Saguaro: columna acanalada con el cogollo redondo y dos brazos con codo
static func _malla_cactus() -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	_columna(v, n, c, [Vector3(0, -0.2, 0), Vector3(0, 1.4, 0), Vector3(0.03, 2.9, 0), Vector3(0.05, 3.75, 0)], 0.3, 10)
	_columna(v, n, c, [Vector3(0.18, 1.35, 0), Vector3(0.72, 1.5, 0.05), Vector3(0.86, 1.95, 0.05), Vector3(0.87, 2.75, 0.05)], 0.19, 6)
	_columna(v, n, c, [Vector3(-0.18, 1.8, 0), Vector3(-0.6, 1.95, -0.08), Vector3(-0.72, 2.3, -0.08), Vector3(-0.72, 3.15, -0.08)], 0.17, 6)
	var m := Ambiente._junta(v, n, c)
	m.surface_set_material(0, _mat_color(false))
	return m


static func _columna(v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, ps: Array, r: float, lados: int) -> void:
	var aros: Array = []
	var tot := ps.size() + 2
	for j in tot:
		var p: Vector3 = ps[mini(j, ps.size() - 1)]
		var d: Vector3 = (ps[mini(j + 1, ps.size() - 1)] as Vector3) - ps[maxi(0, mini(j, ps.size() - 1) - 1)]
		d = d.normalized()
		var rr := r
		if j == ps.size():
			p += d * r * 0.7
			rr = r * 0.72
		elif j == ps.size() + 1:
			p += d * r * 1.0
			rr = r * 0.12
		var x := d.cross(Vector3(0, 0, 1)).normalized()
		var y := d.cross(x)
		var aro: Array = []
		for i in lados + 1:
			var a := TAU * i / lados
			var k := 1.0 if i % 2 == 0 else 0.8      # costillas
			var u := x * cos(a) + y * sin(a)
			aro.append([p + u * rr * k, (u + d * (0.0 if j < ps.size() else 0.9)).normalized(), Color(0.33, 0.47, 0.24) if i % 2 == 0 else Color(0.17, 0.29, 0.14)])
		aros.append(aro)
	for j in tot - 1:
		for i in lados:
			for q in [aros[j][i], aros[j + 1][i], aros[j][i + 1], aros[j][i + 1], aros[j + 1][i], aros[j + 1][i + 1]]:
				v.push_back(q[0])
				n.push_back(q[1])
				var t := 0.86 + 0.3 * float(j) / tot
				c.push_back(Color(q[2].r * t, q[2].g * t, q[2].b * t))


static func _malla_huesos() -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := Color(0.9, 0.86, 0.76)
	ModeloCoche.bloque(s, Vector3(0, 0.25, 0), Vector3(0.5, 0.42, 0.6), h)
	ModeloCoche.bloque(s, Vector3(0, 0.15, 0.42), Vector3(0.36, 0.25, 0.3), h)
	ModeloCoche.bloque(s, Vector3(-0.12, 0.3, 0.29), Vector3(0.12, 0.12, 0.05), Color(0.1, 0.08, 0.06))
	ModeloCoche.bloque(s, Vector3(0.12, 0.3, 0.29), Vector3(0.12, 0.12, 0.05), Color(0.1, 0.08, 0.06))
	ModeloCoche.bloque(s, Vector3(0.6, 0.06, -0.6), Vector3(1.2, 0.1, 0.12), h)
	ModeloCoche.bloque(s, Vector3(-0.4, 0.06, -0.9), Vector3(0.12, 0.1, 0.9), h)
	var m := s.commit()
	m.surface_set_material(0, ModeloCoche.mat_fijo())
	return m


static func _malla_neumatico() -> Mesh:
	var tm := TorusMesh.new()
	tm.inner_radius = 0.28
	tm.outer_radius = 0.55
	tm.rings = 10
	tm.ring_segments = 6
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color(0.09, 0.08, 0.08)
	mt.roughness = 1.0
	tm.material = mt
	return tm


static func _malla_chatarra() -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var oxido := Color(0.55, 0.28, 0.14)
	var oxido2 := Color(0.42, 0.22, 0.12)
	ModeloCoche.bloque(s, Vector3(0, 0.45, 0), Vector3(1.7, 0.7, 3.8), oxido, 0.3, 0.1)
	ModeloCoche.bloque(s, Vector3(0, 1.05, -0.3), Vector3(1.5, 0.55, 1.8), oxido2, 0.4, 0.2, 0.1)
	ModeloCoche.bloque(s, Vector3(0, 1.0, 0.35), Vector3(1.3, 0.4, 0.05), Color(0.1, 0.1, 0.1))
	ModeloCoche.bloque(s, Vector3(0.9, 0.25, 1.2), Vector3(0.3, 0.6, 0.6), Color(0.1, 0.09, 0.09))
	var m := s.commit()
	m.surface_set_material(0, ModeloCoche.mat_fijo())
	return m


## Pista marcada por las rodadas: una cinta oscura que sigue la ruta
func _construir_pista() -> void:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var paso := 2.5
	var n := int(ruta.largo() / paso)
	for i in n:
		var av := i * paso
		for s in [-1.0, 0.0, 1.0]:
			var q := ruta.punto(av, ANCHO_PISTA * s)
			verts.append(Vector3(q.x, altura(q.x, q.y) + 0.07, q.y))
			uvs.append(Vector2((s + 1.0) * 0.5, av / 10.0))
		if i > 0:
			var a := (i - 1) * 3
			var b := i * 3
			# se salta los tramos donde la cinta plana cortaría el terreno (dunas gigantes, grieta)
			var ok := true
			for j in 3:
				if absf(verts[a + j].y - verts[b + j].y) > 2.0:
					ok = false
			if ok:
				for j in 2:
					var mid := (verts[a + j] + verts[b + j + 1]) * 0.5
					if absf(altura(mid.x, mid.z) + 0.07 - mid.y) > 0.3:
						ok = false
			if ok:
				for j in 2:
					idx.append_array([a + j, b + j, a + j + 1, a + j + 1, b + j, b + j + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled, depth_draw_never, blend_mix;
void fragment() {
	float x = UV.x;
	float borde = smoothstep(0.0, 0.25, x) * smoothstep(1.0, 0.75, x);
	float rodada = smoothstep(0.06, 0.0, abs(x - 0.3)) + smoothstep(0.06, 0.0, abs(x - 0.7));
	float marcas = 0.5 + 0.5 * sin(UV.y * 40.0);
	ALBEDO = vec3(0.42, 0.29, 0.17) * (0.85 + 0.15 * marcas * rodada);
	ALPHA = borde * (0.32 + 0.35 * rodada);
}
"""
	var mat: Material
	if Datos.compatible:
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color(0.42, 0.29, 0.17, 0.35)
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.cull_mode = BaseMaterial3D.CULL_DISABLED
		sm.render_priority = -1
		mat = sm
	else:
		var shm := ShaderMaterial.new()
		shm.shader = Datos.cache_shader(sh)
		shm.render_priority = -1
		mat = shm
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Anillo de dunas grandes en el horizonte (de 520 m a 1,7 km), más allá de los trozos que se cargan.
## Sale con el mismo material de arena, así que coge las mismas luces, naranjas y sombras.
func _construir_fondo() -> void:
	var n := FastNoiseLite.new()
	n.seed = semilla + 31
	n.frequency = 0.9
	var segs := 160
	var anillos := 9
	var r0 := 520.0
	var r1 := 1700.0
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	for j in anillos:
		await Datos.respira("horizonte")
		var f := float(j) / (anillos - 1)
		var r := lerpf(r0, r1, pow(f, 1.3))
		for i in segs:
			var a := TAU * i / segs
			var dirv := Vector2(cos(a), sin(a))
			var crestas := absf(n.get_noise_2d(dirv.x * 3.0 + f * 2.0, dirv.y * 3.0)) 
			var h := (1.0 - crestas) * (25.0 + 85.0 * f) * smoothstep(0.0, 0.25, f) * (0.6 + 0.4 * n.get_noise_2d(a * 4.0, f * 6.0))
			h = maxf(h, 0.0) - 2.0
			verts.append(Vector3(dirv.x * r, h, dirv.y * r))
			var c_fo: Color = mapa["fondo"]
			var tono := c_fo.lerp(c_fo.lightened(0.15), n.get_noise_2d(a * 9.0, f * 3.0) * 0.5 + 0.5)
			if not torre.is_empty():          # se ve desde muy arriba: que no cambie de color donde acaba el terreno de verdad
				tono = (mapa["ham"] as Color).lerp(tono, 0.05 + 0.25 * f)
			cols.append(Color(tono.r, tono.g, tono.b, 0.0 if torre.is_empty() else 1.0))
	var idx := PackedInt32Array()
	for j in anillos - 1:
		await Datos.respira("horizonte")
		for i in segs:
			var a0 := j * segs + i
			var a1 := j * segs + (i + 1) % segs
			var b0 := (j + 1) * segs + i
			var b1 := (j + 1) * segs + (i + 1) % segs
			idx.append_array([a0, b0, a1, a1, b0, b1])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in idx:
		await Datos.respira("horizonte")
		st.set_color(cols[k])
		st.add_vertex(verts[k])
	fondo = MeshInstance3D.new()
	fondo.mesh = await _suaviza(st)
	fondo.material_override = _material_con_hueco() if not torre.is_empty() else material
	fondo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fondo)
	if torre.is_empty():
		return
	var st2 := SurfaceTool.new()
	st2.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_f := (mapa["ham"] as Color).lerp(mapa["fondo"], 0.3)
	for q in [[radio - 95.0, 560.0, -7.0, -2.0], [1690.0, 6000.0, -4.0, -40.0]]:
		await Datos.respira("horizonte")
		for i in 80:
			var v: Array = []
			for w in [[0, i], [1, i], [0, i + 1], [1, i + 1]]:
				var a2 := TAU * int(w[1]) / 80.0
				v.append(Vector3(cos(a2) * float(q[int(w[0])]), float(q[2 + int(w[0])]), sin(a2) * float(q[int(w[0])])))
			for k2 in [0, 1, 2, 2, 1, 3]:
				st2.set_color(Color(c_f.r, c_f.g, c_f.b, 1.0))
				st2.set_normal(Vector3.UP)
				st2.add_vertex(v[k2])
	fondo_alto = MeshInstance3D.new()
	fondo_alto.mesh = st2.commit()
	fondo_alto.material_override = material
	fondo_alto.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fondo_alto.visible = false
	add_child(fondo_alto)
	await _cuenco()


## Calcula las normales en otro núcleo, que con miles de triángulos cuesta
func _suaviza(st: SurfaceTool) -> ArrayMesh:
	var sale: Array = []
	var ta := WorkerThreadPool.add_task(func() -> void:
		st.generate_normals()
		sale.append(st.commit_to_arrays()), false, "normales")
	while not WorkerThreadPool.is_task_completed(ta):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(ta)
	Datos._resp_t = Time.get_ticks_usec()
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, sale[0])
	return m


## El horizonte de mentira va a ras de suelo: dentro del cráter hay que recortarlo
func _material_con_hueco() -> Material:
	if not material is ShaderMaterial:
		return material
	var m2 := material.duplicate() as ShaderMaterial
	var sh := Shader.new()
	var cod := ((material as ShaderMaterial).shader as Shader).code
	var i := cod.find("void fragment()")
	var j := cod.find("{", i)
	sh.code = cod.substr(0, i) + "uniform vec3 hueco = vec3(0.0);\n" + cod.substr(i, j - i + 1) + "\n	if (distance(wpos.xz, hueco.xy) < hueco.z) discard;\n" + cod.substr(j + 1)
	m2.shader = sh
	var c := Torre.mundo(torre, Vector2(Torre.CX, Torre.CZ))
	m2.set_shader_parameter("hueco", Vector3(c.x, c.y, Torre.R_CRATER + 60.0))
	return m2


## El cráter entero, basto, un poco por debajo del terreno fino: así desde el borde se ve la otra punta
func _cuenco() -> void:
	var c := Torre.mundo(torre, Vector2(Torre.CX, Torre.CZ))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var radios := [0.0, 130.0, 210.0, 262.0, 300.0, 340.0, 380.0, 420.0, 460.0, 490.0, 510.0, 525.0, 545.0, 585.0, 660.0]
	var N := 72
	var v: Array = []
	var cr: Array = []
	for r: float in radios:
		await Datos.respira("cuenco")
		for i in N:
			var a := TAU * i / N
			var x := c.x + cos(a) * r
			var z := c.y + sin(a) * r
			tramos.evaluar(x, z)
			var ht := Torre.terreno(torre, x, z, 0.0)
			var h := ht.x + (tramos.n_monte.get_noise_2d(x * 0.9, z * 0.9) * 13.0 + tramos.n_monte2.get_noise_2d(x * 0.8, z * 0.8) * 4.0) * ht.z
			v.append(Vector3(x, h - 2.6, z))
			var co := (mapa["ham"] as Color).lerp(Color(0.58, 0.32, 0.23), ht.y)
			cr.append(Color(co.r, co.g, co.b, 0.5))
	for j in radios.size() - 1:
		await Datos.respira("cuenco")
		for i in N:
			var i1 := (i + 1) % N
			for k: int in [j * N + i, (j + 1) * N + i, j * N + i1, j * N + i1, (j + 1) * N + i, (j + 1) * N + i1]:
				st.set_color(cr[k])
				st.set_uv(Vector2(0.8 if (v[k] as Vector3).y > -68.0 else 0.0, 0.0))
				st.set_uv2(Vector2(0.0, 1000.0))
				st.add_vertex(v[k])
	var mi := MeshInstance3D.new()
	mi.mesh = await _suaviza(st)
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Banderas cada 100 m a los dos lados de la ruta
func _construir_marcas() -> void:
	pass   # las banderas ahora tienen física y viento: ver Banderas.gd (las crea la carrera)


func poner_mojado(v: float) -> void:
	mojado = v
	if material is ShaderMaterial:
		(material as ShaderMaterial).set_shader_parameter("mojado", v)


# ------------------------------------------------------------------ tramos: agua, puente y vegetación

func _construir_tramos() -> void:
	es_tramo = true
	for tr: Dictionary in tramos.lista:
		es_tramo = false
		await Datos.respira("tramo %d" % int(tr["tipo"]))
		es_tramo = true
		match int(tr["tipo"]):
			Tramos.RIO:
				_construir_rio(tr)
			Tramos.ACANTILADO:
				_construir_puente(tr)
			Tramos.PANTANO:
				_construir_rio(tr)
			Tramos.SALTOS:
				_construir_agujas(tr)
			Tramos.CORNISA:
				_construir_quitamiedos(tr)
			Tramos.AERODROMO:
				_construir_aerodromo(tr)
			Tramos.GASOLINERA:
				_construir_gasolinera(tr)
			Tramos.VIA_TREN:
				_construir_via(tr)
			Tramos.OASIS:
				await _construir_oasis(tr)
			Tramos.EOLICO:
				_construir_eolico(tr)
			Tramos.TORMENTA:
				_construir_tormenta(tr)
			Tramos.VALLE:
				# se levanta cuando te acercas, a trocitos: hacerlos todos al cargar tardaba demasiado
				_valles.append({"tr": tr, "obras": null})
			Tramos.FABRICAS:
				await _construir_fabricas(tr)
			Tramos.MONOLITOS:
				Tramos.Monolitos.construir(self, tr)
			Tramos.CIUDAD, Tramos.CUEVA, Tramos.TORRE:
				var G = Tramos.modulo(int(tr["tipo"]))
				G.pedir()
				_ciudades.append({"tr": tr, "mod": G, "faltan": (G.PARTES as Array).duplicate(), "cola": []})
				if float(tr["a0"]) < 700.0:
					await _obras_ciudad([Vector3.ZERO], true)          # se ve desde la salida: la muralla tiene que estar ya
	es_tramo = false


func _construir_rio(tr: Dictionary) -> void:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var a0: float = tr["a0"]
	var a1: float = tr["a1"]
	var hw: float = tr["cauce"] * 0.5 + 6.0
	var a := a0
	var i := 0
	while a <= a1:
		var lr := tramos.rio_lateral(tr, a)
		for s in [-1.0, 1.0]:
			var q := ruta.punto(a, lr + s * hw)
			verts.append(Vector3(q.x, Tramos.NIVEL_AGUA, q.y))
			uvs.append(Vector2(s * hw, a))
		if i > 0:
			var b := (i - 1) * 2
			idx.append_array([b, b + 2, b + 1, b + 1, b + 2, b + 3])
		i += 1
		a += 4.0
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_always, specular_schlick_ggx;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
varying vec3 wpos;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 corre = vec2(0.0, -TIME * 0.6);
	float n1 = texture(ruido, vec2(UV.x * 0.08, UV.y * 0.03) + corre * 0.05).r;
	float n2 = texture(ruido, wpos.xz * 0.21 + vec2(TIME * 0.03, -TIME * 0.05)).r;
	float n3 = texture(ruido, wpos.xz * 0.5 - vec2(TIME * 0.04, TIME * 0.02)).r;
	float orilla = smoothstep(4.0, 0.0, abs(abs(UV.x) - 9.0));
	vec3 hondo = vec3(0.07, 0.3, 0.27);
	vec3 claro = vec3(0.24, 0.52, 0.38);
	vec3 c = mix(hondo, claro, n1 * 0.6 + orilla * 0.4);
	c += vec3(0.55, 0.6, 0.5) * smoothstep(0.7, 0.78, n2 * 0.6 + n3 * 0.5) * 0.35;
	ALBEDO = c;
	ROUGHNESS = 0.12;
	SPECULAR = 0.6;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3((n2 - 0.5) * 0.35, 1.0, (n3 - 0.5) * 0.35)), 0.0)).xyz);
	ALPHA = 0.86 - orilla * 0.25;
}
"""
	var mat: Material
	if Datos.compatible:
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color(0.2, 0.42, 0.3, 0.82)
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.roughness = 0.15
		mat = sm
	else:
		var shm := ShaderMaterial.new()
		shm.shader = Datos.cache_shader(sh)
		shm.set_shader_parameter("ruido", _ruido_tex)
		mat = shm
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Puente natural de piedra sobre la grieta, con pretiles rotos
func _construir_puente(tr: Dictionary) -> void:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lp: float = tr["lp"]
	var hw: float = tr["ancho"] * 0.5 + 6.0
	var a_c: float = float(tr["ac"]) + lp * float(tr["sesgo"])
	var n := 20
	var anch := 5.5
	var r := RandomNumberGenerator.new()
	r.seed = semilla + 99
	var prev: Array = []
	for i in n + 1:
		var d := lerpf(-hw - 1.0, hw + 1.0, float(i) / n)
		var tt := clampf(d / hw, -1.0, 1.0)
		var y := tramos.cubierta(tr, d)
		var abajo := y - 1.9 - 18.0 * pow(absf(tt), 2.4)
		var izq := ruta.punto(a_c + d, lp + anch)
		var der := ruta.punto(a_c + d, lp - anch)
		var izq2 := ruta.punto(a_c + d, lp + anch + 0.7)
		var der2 := ruta.punto(a_c + d, lp - anch - 0.7)
		var cur := [Vector3(izq.x, y, izq.y), Vector3(der.x, y, der.y),
			Vector3(izq2.x, abajo, izq2.y), Vector3(der2.x, abajo, der2.y)]
		if not prev.is_empty():
			var col := Color(0.6, 0.43, 0.31) * (0.9 + r.randf() * 0.2)
			var cen: Vector3 = (prev[0] + prev[1] + cur[0] + cur[1]) * 0.25 + Vector3(0, -1.5, 0)
			ModeloCoche._quad(s, prev[0], prev[1], cur[1], cur[0], col * 1.05, cen)                       # cubierta
			ModeloCoche._quad(s, prev[2], prev[3], cur[3], cur[2], col * 0.55, cen + Vector3(0, 8, 0))     # panza
			ModeloCoche._quad(s, prev[0], prev[2], cur[2], cur[0], col * 0.85, cen)                       # lado izq
			ModeloCoche._quad(s, prev[1], prev[3], cur[3], cur[1], col * 0.8, cen)                        # lado der
			# pretil de piedras sueltas
			if i % 3 != 0:
				for lado in [1.0, -1.0]:
					var p0 := ruta.punto(a_c + d - 1.0, lp + lado * (anch - 0.35))
					var y0 := tramos.cubierta(tr, d - 1.0)
					ModeloCoche.bloque(s, Vector3(p0.x, y0 + 0.3, p0.y), Vector3(0.7, 0.6 + r.randf() * 0.4, 0.8), Color(0.55, 0.4, 0.3) * (0.85 + r.randf() * 0.3))
		prev = cur
	# agujas de roca en los dos bordes de la grieta (se ve de lejos dónde está) y dos más altas
	# a los lados de la duna-rampa, como una puerta
	var hw0: float = tr["ancho"] * 0.5
	var la := -140.0
	while la <= 140.0:
		var cerca_rampa := absf(la) < 13.0
		if not cerca_rampa and absf(la - lp) > 8.0:
			for lado in [-1.0, 1.0]:
				if r.randf() < 0.75:
					_aguja(s, r, tr, la + r.randf_range(-4.0, 4.0), lado * (hw0 + r.randf_range(2.0, 9.0)), r.randf_range(3.0, 10.0))
		la += r.randf_range(9.0, 20.0)
	for lado in [-1.0, 1.0]:
		_aguja(s, r, tr, lado * 12.5, -hw0 - 6.0, 13.0)
		# pilares de piedra a la entrada y salida del puente
		for extremo in [-1.0, 1.0]:
			_aguja(s, r, tr, lp + lado * 6.8, extremo * (hw0 + 7.5), 6.5)
	var m := s.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_texture = load("res://texturas/pared.png")
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3.ONE / 9.0
	mat.albedo_color = Color(1.45, 1.45, 1.45)
	m.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	add_child(mi)


var _malla_salvia: ArrayMesh

## Matas de salvia por todas partes, cada una de su verde
func _salvias(cosas: Array, r: RandomNumberGenerator, x0: float, z0: float, bw: float) -> void:
	var b := PackedFloat32Array()
	var movil := OS.has_feature("mobile") or calidad_baja
	for i in int((70 if movil else 150) * bw):
		var x := x0 + r.randf() * TAM_TROZO
		var z := z0 + r.randf() * TAM_TROZO
		if absf(ruta.proyectar(x, z).y) < 6.5 + r.randf() * 6.0 or n_zona2.get_noise_2d(x * 3.0, z * 3.0) < r.randf_range(-0.6, 0.1) or normal(x, z).y < 0.75:
			continue
		var e := r.randf_range(0.45, 1.0) * (1.9 if r.randf() < 0.12 else 1.0)
		apunta(b, Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(e, e * r.randf_range(0.7, 1.05), e)), Vector3(x, altura(x, z) - 0.06, z)))
		var co: Color = [Color(0.36, 0.36, 0.22), Color(0.50, 0.48, 0.33), Color(0.27, 0.29, 0.17), Color(0.62, 0.50, 0.30)][r.randi() % 4] * r.randf_range(0.8, 1.15)
		b.append_array([co.r, co.g, co.b, co.a])
	if not b.is_empty():
		cosas.append({"m": "salvia", "b": b, "n": b.size() / 16, "col": true, "ran": 150.0 if movil else 230.0})


func _props_rio(cosas: Array, r: RandomNumberGenerator, x0: float, z0: float, bw: float) -> void:
	for tipo in 2:
		var b1 := PackedFloat32Array()
		var intentos := int((10.0 if tipo == 0 else 26.0) * bw)
		for i in intentos:
			var x := x0 + r.randf() * TAM_TROZO
			var z := z0 + r.randf() * TAM_TROZO
			var h := altura(x, z)
			tramos.evaluar(x, z)          # de aquí salen el cauce y el verde de este punto
			tramos.altura(x, z, h)
			var dr := tramos.b_rio
			if h < Tramos.NIVEL_AGUA + 0.35 or absf(tramos.b_l) < 9.0:
				continue
			if tipo == 0 and (dr > 55.0 or r.randf() > 1.0 - dr / 70.0):
				continue
			if tipo == 1 and tramos.b_verde < 0.25:
				continue
			var e := r.randf_range(0.8, 1.25) if tipo == 0 else r.randf_range(0.6, 1.6)
			var b := Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(e, e * (r.randf_range(0.85, 1.2) if tipo == 0 else r.randf_range(0.6, 1.0)), e))
			apunta(b1, Transform3D(b, Vector3(x, h - 0.1, z)))
		if not b1.is_empty():
			cosas.append({"m": "palmera" if tipo == 0 else "arbusto", "b": b1, "n": b1.size() / 12, "ran": 420.0, "som": tipo == 0})


var _malla_palmera: Mesh
var _malla_arbusto: Mesh


static func _mat_doble() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.9
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func _hacer_palmera() -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tronco := Color(0.45, 0.33, 0.22)
	var x := 0.0
	var y := 0.0
	for i in 8:
		var w := 0.42 - i * 0.025
		ModeloCoche.bloque(s, Vector3(x, y + 0.45, 0), Vector3(w, 0.92, w), tronco * (0.85 + 0.15 * (i % 2)))
		y += 0.9
		x += 0.05 + i * 0.035
	var copa := Vector3(x, y, 0)
	var verde := Color(0.24, 0.45, 0.16)
	for k in 9:
		var ang := TAU * k / 9.0 + 0.3 * (k % 2)
		var dirv := Vector3(cos(ang), 0, sin(ang))
		var lado := Vector3(-dirv.z, 0, dirv.x)
		var largo := 2.6 + 0.5 * (k % 3)
		var prev_c := copa
		var prev_w := 0.1
		for j in 4:
			var t := float(j + 1) / 4.0
			var c := copa + dirv * largo * t + Vector3(0, 0.6 * t - 1.9 * t * t, 0)
			var wj := 0.55 * sin(t * PI) + 0.05
			var col := verde.lerp(Color(0.42, 0.55, 0.2), t * 0.6)
			ModeloCoche._quad(s, prev_c - lado * prev_w, prev_c + lado * prev_w, c + lado * wj, c - lado * wj, col, prev_c + Vector3(0, -1, 0))
			prev_c = c
			prev_w = wj
	# cocos
	for k in 3:
		ModeloCoche.bloque(s, copa + Vector3(cos(k * 2.1) * 0.25, -0.3, sin(k * 2.1) * 0.25), Vector3(0.22, 0.22, 0.22), Color(0.35, 0.25, 0.12))
	var m := s.commit()
	m.surface_set_material(0, _mat_doble())
	return m


static func _hacer_arbusto() -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols := [Color(0.28, 0.42, 0.15), Color(0.36, 0.48, 0.18), Color(0.22, 0.36, 0.13)]
	ModeloCoche.bloque(s, Vector3(0, 0.35, 0), Vector3(1.1, 0.7, 1.0), cols[0], 0.2, 0.2, 0.2)
	ModeloCoche.bloque(s, Vector3(0.45, 0.28, 0.2), Vector3(0.8, 0.55, 0.7), cols[1], 0.15, 0.15, 0.15)
	ModeloCoche.bloque(s, Vector3(-0.35, 0.25, -0.3), Vector3(0.7, 0.5, 0.8), cols[2], 0.15, 0.15, 0.15)
	# juncos
	for k in 5:
		var a := k * 1.3
		ModeloCoche.bloque(s, Vector3(cos(a) * 0.7, 0.7, sin(a) * 0.7), Vector3(0.06, 1.4, 0.06), Color(0.45, 0.5, 0.22))
	var m := s.commit()
	m.surface_set_material(0, _mat_doble())
	return m


## Caja orientada con la ruta: de a0 a a1 a lo largo, de l0 a l1 de lado y de y0 a y1 de alto
func _caja_ruta(s: SurfaceTool, a0: float, a1: float, l0: float, l1: float, y0: float, y1: float, col: Color) -> void:
	var p := [ruta.punto(a0, l0), ruta.punto(a0, l1), ruta.punto(a1, l1), ruta.punto(a1, l0)]
	var b: Array = []
	var t: Array = []
	for q: Vector2 in p:
		b.append(Vector3(q.x, y0, q.y))
		t.append(Vector3(q.x, y1, q.y))
	var cen: Vector3 = (b[0] + t[2]) * 0.5
	ModeloCoche._quad(s, t[0], t[1], t[2], t[3], col * 1.05, cen)
	ModeloCoche._quad(s, b[3], b[2], b[1], b[0], col * 0.7, cen)
	for i in 4:
		var j := (i + 1) % 4
		ModeloCoche._quad(s, b[i], b[j], t[j], t[i], col * (0.8 + 0.1 * i), cen)


## Cuadrilátero con color distinto abajo y arriba (suciedad que sube desde el suelo)
func _quad_grad(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, abajo: Color, arriba: Color, fuera: Vector3) -> void:
	var n := (b - a).cross(d - a).normalized()
	if n.dot(fuera) < 0.0:
		var t := b
		b = d
		d = t
		n = -n
	for v in [[a, abajo], [b, abajo], [c, arriba], [a, abajo], [c, arriba], [d, arriba]]:
		s.set_color(v[1])
		s.set_normal(n)
		s.add_vertex(v[0])


## Paredes de una nave en paneles verticales de 2,5-4 m, cada uno con su tono, y más sucias abajo
func _paredes_nave(s: SurfaceTool, r: RandomNumberGenerator, a0: float, a1: float, l0: float, l1: float, y0: float, y1: float, tinte: Color, centro_l: float) -> void:
	var ac := (a0 + a1) * 0.5
	var lados := [[a0, l0, a1, l0], [a1, l0, a1, l1], [a1, l1, a0, l1], [a0, l1, a0, l0]]
	for ld in lados:
		var largo := Vector2(ld[2] - ld[0], ld[3] - ld[1]).length()
		var n := maxi(1, int(largo / r.randf_range(2.5, 4.0)))
		for i in n:
			var k0 := float(i) / n
			var k1 := float(i + 1) / n
			var pa := ruta.punto(lerpf(ld[0], ld[2], k0), lerpf(ld[1], ld[3], k0))
			var pb := ruta.punto(lerpf(ld[0], ld[2], k1), lerpf(ld[1], ld[3], k1))
			var tono := tinte * r.randf_range(0.85, 1.08)
			if r.randf() < 0.12:
				tono = tinte.lerp(Color(0.95, 0.95, 0.95), 0.4)      # chapa cambiada, más nueva
			var sucio := tono * Color(0.55, 0.5, 0.45)
			var cen := ruta.punto(ac, centro_l)
			var mid := Vector3((pa.x + pb.x) * 0.5, (y0 + y1) * 0.5, (pa.y + pb.y) * 0.5)
			_quad_grad(s, Vector3(pa.x, y0, pa.y), Vector3(pb.x, y0, pb.y), Vector3(pb.x, y1, pb.y), Vector3(pa.x, y1, pa.y),
				sucio, tono, mid - Vector3(cen.x, mid.y, cen.y))


## Escalera de incendios: tramos paralelos a la pared que suben en zigzag de rellano en rellano
func _escalera_incendios(s: SurfaceTool, ae0: float, pared: float, fuera: float, suelo: float, alto: float) -> void:
	var gris := Color(0.17, 0.18, 0.19)
	var amarillo := Color(0.85, 0.7, 0.15)
	var largo := 4.0          # largo de cada tramo
	var sube := 3.0           # altura de cada tramo
	var ancho := 1.0
	var l_in := pared + fuera * 0.05          # pegada a la pared
	var l_out := pared + fuera * (ancho + 0.05)
	var n := int((alto - 1.0) / sube)
	for k in n:
		var y0 := suelo + k * sube
		var y1 := y0 + sube
		var va := k % 2 == 0
		var a_ini := ae0 if va else ae0 + largo
		var a_fin := ae0 + largo if va else ae0
		# peldaños
		var pasos := 12
		for p in pasos:
			var f0 := float(p) / pasos
			var f1 := float(p + 1) / pasos
			var aa := lerpf(a_ini, a_fin, f0)
			var ab := lerpf(a_ini, a_fin, f1)
			var yp := lerpf(y0, y1, f1)
			_caja_ruta(s, minf(aa, ab), maxf(aa, ab), minf(l_in, l_out), maxf(l_in, l_out), yp - 0.05, yp, gris)
		# zancas y barandilla exterior siguiendo la pendiente
		for ll in [l_in, l_out]:
			var q0 := ruta.punto(a_ini, ll)
			var q1 := ruta.punto(a_fin, ll)
			ModeloCoche._tubo(s, Vector3(q0.x, y0 - 0.1, q0.y), Vector3(q1.x, y1 - 0.1, q1.y), 0.06, 0.06, gris)
		var r0 := ruta.punto(a_ini, l_out)
		var r1 := ruta.punto(a_fin, l_out)
		ModeloCoche._tubo(s, Vector3(r0.x, y0 + 0.95, r0.y), Vector3(r1.x, y1 + 0.95, r1.y), 0.035, 0.035, amarillo)
		# rellano al final del tramo, con barandilla y montante
		var a_r0 := minf(a_fin, a_fin + (0.0 if va else -1.0))
		var a_r := a_fin + (1.0 if va else -1.0)
		_caja_ruta(s, minf(a_fin, a_r), maxf(a_fin, a_r), minf(l_in, l_out), maxf(l_in, l_out), y1 - 0.08, y1, gris)
		var pm := ruta.punto(a_r, l_out)
		ModeloCoche._tubo(s, Vector3(pm.x, y1, pm.y), Vector3(pm.x, y1 + 1.0, pm.y), 0.035, 0.035, amarillo)
		var pb0 := ruta.punto(a_fin, l_out)
		ModeloCoche._tubo(s, Vector3(pb0.x, y1 + 0.95, pb0.y), Vector3(pm.x, y1 + 0.95, pm.y), 0.035, 0.035, amarillo)
		var pr := ruta.punto(a_r, l_in)
		ModeloCoche._tubo(s, Vector3(pm.x, y1 + 0.95, pm.y), Vector3(pr.x, y1 + 0.95, pr.y), 0.035, 0.035, amarillo)
		# pie que baja hasta el suelo en el primer tramo
		if k == 0:
			ModeloCoche._tubo(s, Vector3(pm.x, suelo, pm.y), Vector3(pm.x, y1, pm.y), 0.05, 0.05, gris)


## Material con textura proyectada en coordenadas del mundo (sin UV): color de vértice × textura
func _mat_tex(nombre: String, metros: float, rugoso := 0.9, metal := 0.0, desplaza := 0.0) -> StandardMaterial3D:
	var k := "%s_%.1f_%.2f" % [nombre, metros, desplaza]
	if _mats.has(k):
		return _mats[k]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = load("res://texturas/%s.png" % nombre)
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / metros
	m.uv1_offset = Vector3(desplaza, desplaza * 0.61, desplaza * 0.37)
	m.roughness = rugoso
	m.metallic = metal
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mats[k] = m
	return m


func _malla(s: SurfaceTool, mat: Material, sombra := true) -> void:
	# las mallas grandes (biomas enteros) se trocean: así solo se dibuja lo que está delante y cerca
	if es_tramo:
		var arr := s.commit_to_arrays()
		if arr[Mesh.ARRAY_VERTEX] == null or (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty():
			return
		_a_trocear(arr, mat, sombra)
		return
	var m := s.commit()
	if m.get_surface_count() == 0:
		return
	m.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	if not sombra:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


const CELDA_TROZO := 300.0
var es_tramo := false        # mientras se construyen los biomas: sus mallas se trocean y no se dibujan de lejos
const VISTA_TROZO := 800.0


var _troceos: Array = []


## Encarga a otro núcleo trocear una malla; los nodos los pone _recoge_troceos
func _a_trocear(arr: Array, mat: Material, sombra: bool) -> void:
	var sale: Array = []
	_troceos.append({"id": WorkerThreadPool.add_task(_trocear.bind(arr, sale), false, "trocear bioma"), "sale": sale, "mat": mat, "sombra": sombra})


## Pone en el mapa lo que ya esté troceado (como mucho "cuantos" bloques). Devuelve si queda algo
func _recoge_troceos(cuantos: int) -> bool:
	while cuantos > 0 and not _troceos.is_empty():
		var t: Dictionary = _troceos[0]
		if int(t["id"]) >= 0:
			if not WorkerThreadPool.is_task_completed(t["id"]):
				return true
			WorkerThreadPool.wait_for_task_completion(t["id"])
			t["id"] = -1
		var sale: Array = t["sale"]
		if sale.is_empty():
			_troceos.pop_front()
			continue
		var q: Array = sale.pop_back()
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, q[1])
		am.surface_set_material(0, t["mat"])
		var mi := MeshInstance3D.new()
		mi.mesh = am
		mi.position = q[0]
		mi.visibility_range_end = VISTA_TROZO
		mi.visibility_range_end_margin = 60.0
		if not t["sombra"]:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		cuantos -= 1
	return not _troceos.is_empty()


## Reparte los triángulos de una malla grande en bloques de 300 m (cada uno su nodo, con distancia máxima de dibujo). Corre en otro núcleo
static func _trocear(arr: Array, sale: Array) -> void:
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL] if arr[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
	var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR] if arr[Mesh.ARRAY_COLOR] != null else PackedColorArray()
	var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV] if arr[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	var n_tri := (idx.size() if not idx.is_empty() else verts.size()) / 3
	var cubos := {}
	for tri in n_tri:
		var i0 := idx[tri * 3] if not idx.is_empty() else tri * 3
		var i1 := idx[tri * 3 + 1] if not idx.is_empty() else tri * 3 + 1
		var i2 := idx[tri * 3 + 2] if not idx.is_empty() else tri * 3 + 2
		var cen := (verts[i0] + verts[i1] + verts[i2]) / 3.0
		var k := Vector2i(int(floor(cen.x / CELDA_TROZO)), int(floor(cen.z / CELDA_TROZO)))
		if not cubos.has(k):
			cubos[k] = PackedInt32Array()
		var lst: PackedInt32Array = cubos[k]
		lst.append(i0)
		lst.append(i1)
		lst.append(i2)
		cubos[k] = lst
	for k: Vector2i in cubos.keys():
		var lst: PackedInt32Array = cubos[k]
		var origen := Vector3((k.x + 0.5) * CELDA_TROZO, 0.0, (k.y + 0.5) * CELDA_TROZO)
		var v2 := PackedVector3Array()
		var n2 := PackedVector3Array()
		var c2 := PackedColorArray()
		var u2 := PackedVector2Array()
		v2.resize(lst.size())
		if not norms.is_empty():
			n2.resize(lst.size())
		if not cols.is_empty():
			c2.resize(lst.size())
		if not uvs.is_empty():
			u2.resize(lst.size())
		for j in lst.size():
			var iv := lst[j]
			v2[j] = verts[iv] - origen
			if not norms.is_empty():
				n2[j] = norms[iv]
			if not cols.is_empty():
				c2[j] = cols[iv]
			if not uvs.is_empty():
				u2[j] = uvs[iv]
		var a2 := []
		a2.resize(Mesh.ARRAY_MAX)
		a2[Mesh.ARRAY_VERTEX] = v2
		if not norms.is_empty():
			a2[Mesh.ARRAY_NORMAL] = n2
		if not cols.is_empty():
			a2[Mesh.ARRAY_COLOR] = c2
		if not uvs.is_empty():
			a2[Mesh.ARRAY_TEX_UV] = u2
		sale.append([origen, a2])


## Cono/pincho de roca (estalactita o estalagmita) de base a punta
func _pincho(s: SurfaceTool, base: Vector3, punta: Vector3, r: float, col: Color) -> void:
	var mitad := base.lerp(punta, 0.55)
	ModeloCoche._tubo(s, base, mitad, r, r * 0.55, col)
	ModeloCoche._tubo(s, mitad, punta, r * 0.55, 0.02, col * 1.08)


## Árbol de palmera: tronco curvado en tramos y hojas colgando
func _palmera(s: SurfaceTool, r: RandomNumberGenerator, x: float, z: float, y: float, alto: float) -> void:
	var p := Vector3(x, y, z)
	var inc := Vector3(r.randf_range(-0.15, 0.15), 1.0, r.randf_range(-0.15, 0.15)).normalized()
	for k in 5:
		var q := p + inc * (alto / 5.0)
		ModeloCoche._tubo(s, p, q, 0.3 - k * 0.03, 0.27 - k * 0.03, Color(0.5, 0.38, 0.25) * (0.9 + 0.1 * (k % 2)))
		p = q
		inc = (inc + Vector3(r.randf_range(-0.1, 0.1), 0, r.randf_range(-0.1, 0.1))).normalized()
	for k in 8:
		var ang := k * TAU / 8.0 + r.randf() * 0.3
		var d := Vector3(cos(ang), 0, sin(ang))
		var punta := p + d * 3.2 + Vector3(0, -1.3, 0)
		var lado := d.cross(Vector3.UP) * 0.5
		ModeloCoche._quad(s, p + lado * 0.3, p - lado * 0.3, punta - lado * 0.1, punta + lado * 0.1, Color(0.25, 0.48, 0.18) * r.randf_range(0.85, 1.1), p + Vector3(0, 3, 0))


## Aeródromo: pista con marcas, hangares, torre de control, avión estrellado, manga de viento y rampa gigante
func _construir_aerodromo(tr: Dictionary) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = int(float(tr["a0"])) * 17 + semilla
	var sa := SurfaceTool.new()
	var sl := SurfaceTool.new()
	var sw := SurfaceTool.new()
	var sh := SurfaceTool.new()
	for st in [sa, sl, sw, sh]:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var f: float = tr["f"]
	var a0: float = float(tr["a0"]) + f * 0.4
	var ra: float = tr["rampa"]
	var y := 0.36
	# pista de 40 m con línea central discontinua y barras de cabecera
	var a := a0
	while a < ra - 70.0:
		var b := minf(a + 8.0, ra - 70.0)
		var q := [ruta.punto(a, -20.0), ruta.punto(a, 20.0), ruta.punto(b, 20.0), ruta.punto(b, -20.0)]
		ModeloCoche._quad(sa, Vector3(q[0].x, y, q[0].y), Vector3(q[1].x, y, q[1].y), Vector3(q[2].x, y, q[2].y), Vector3(q[3].x, y, q[3].y), Color(0.6, 0.6, 0.6) * r.randf_range(0.9, 1.05), Vector3(q[0].x, y - 5, q[0].y))
		if int((a - a0) / 8.0) % 3 == 0:
			var m := [ruta.punto(a, -0.3), ruta.punto(a, 0.3), ruta.punto(a + 5.0, 0.3), ruta.punto(a + 5.0, -0.3)]
			ModeloCoche._quad(sl, Vector3(m[0].x, y + 0.02, m[0].y), Vector3(m[1].x, y + 0.02, m[1].y), Vector3(m[2].x, y + 0.02, m[2].y), Vector3(m[3].x, y + 0.02, m[3].y), Color(0.9, 0.9, 0.85), Vector3(m[0].x, y - 5, m[0].y))
		a = b
	for k in 8:
		var lb := -17.0 + k * 4.6
		var m2 := [ruta.punto(a0 + 6.0, lb), ruta.punto(a0 + 6.0, lb + 1.8), ruta.punto(a0 + 26.0, lb + 1.8), ruta.punto(a0 + 26.0, lb)]
		ModeloCoche._quad(sl, Vector3(m2[0].x, y + 0.02, m2[0].y), Vector3(m2[1].x, y + 0.02, m2[1].y), Vector3(m2[2].x, y + 0.02, m2[2].y), Vector3(m2[3].x, y + 0.02, m2[3].y), Color(0.9, 0.9, 0.85), Vector3(m2[0].x, y - 5, m2[0].y))
	# rampa: tablones de madera sobre la subida del terreno
	var ar := ra - 70.0
	while ar < ra:
		var ar2 := minf(ar + 2.0, ra)
		var h0 := altura(ruta.punto(ar, 0.0).x, ruta.punto(ar, 0.0).y) + 0.06
		var h1 := altura(ruta.punto(ar2, 0.0).x, ruta.punto(ar2, 0.0).y) + 0.06
		var p := [ruta.punto(ar, -20.0), ruta.punto(ar, 20.0), ruta.punto(ar2, 20.0), ruta.punto(ar2, -20.0)]
		ModeloCoche._quad(sl, Vector3(p[0].x, h0, p[0].y), Vector3(p[1].x, h0, p[1].y), Vector3(p[2].x, h1, p[2].y), Vector3(p[3].x, h1, p[3].y),
			Color(0.55, 0.4, 0.25) * r.randf_range(0.8, 1.1), Vector3(p[0].x, h0 - 5, p[0].y))
		ar = ar2
	for lado in [-1.0, 1.0]:
		var pr := ruta.punto(ra - 0.5, lado * 20.0)
		ModeloCoche._tubo(sl, Vector3(pr.x, 0.3, pr.y), Vector3(pr.x, 10.5, pr.y), 0.25, 0.25, Color(0.85, 0.2, 0.1))
	# hangares con tejado curvo y puertones, y la torre de control
	var lado2: float = tr["lado"]
	for k in 3:
		var ah := a0 + 60.0 + k * 75.0
		var l0 := lado2 * 34.0
		var l1 := lado2 * 66.0
		var lmin := minf(l0, l1)
		var lmax := maxf(l0, l1)
		_caja_ruta(sh, ah, ah + 50.0, lmin, lmax, 0.0, 0.6, Color(0.8, 0.78, 0.74))
		_paredes_nave(sw, r, ah, ah + 50.0, lmin, lmax, 0.6, 9.0, Color(0.8, 0.82, 0.85), (lmin + lmax) * 0.5)
		# bóveda: arcos a lo largo
		var arcos := 10
		for i in arcos:
			var aa := ah + i * 5.0
			var ab := aa + 5.0
			for j in 10:
				var t0 := float(j) / 10.0 * PI
				var t1 := float(j + 1) / 10.0 * PI
				var la0 := lerpf(lmin, lmax, 0.5 - 0.5 * cos(t0))
				var la1 := lerpf(lmin, lmax, 0.5 - 0.5 * cos(t1))
				var ya0 := 9.0 + sin(t0) * 7.0
				var ya1 := 9.0 + sin(t1) * 7.0
				var q0 := ruta.punto(aa, la0)
				var q1 := ruta.punto(aa, la1)
				var q2 := ruta.punto(ab, la1)
				var q3 := ruta.punto(ab, la0)
				var cen := ruta.punto((aa + ab) * 0.5, (lmin + lmax) * 0.5)
				ModeloCoche._quad(sw, Vector3(q0.x, ya0, q0.y), Vector3(q1.x, ya1, q1.y), Vector3(q2.x, ya1, q2.y), Vector3(q3.x, ya0, q3.y), Color(0.75, 0.76, 0.78), Vector3(cen.x, 5.0, cen.y))
		var lp := lado2 * 34.0 - lado2 * 0.1
		var qa := ruta.punto(ah + 8.0, lp)
		var qb := ruta.punto(ah + 42.0, lp)
		var cen2 := ruta.punto(ah + 25.0, lado2 * 50.0)
		ModeloCoche._quad(sl, Vector3(qa.x, 0.4, qa.y), Vector3(qb.x, 0.4, qb.y), Vector3(qb.x, 8.0, qb.y), Vector3(qa.x, 8.0, qa.y), Color(0.25, 0.28, 0.3), Vector3(cen2.x, 4.0, cen2.y))
	var qt := ruta.punto(a0 + 300.0, lado2 * 80.0)
	ModeloCoche._tubo(sh, Vector3(qt.x, 0.0, qt.y), Vector3(qt.x, 16.0, qt.y), 2.2, 1.8, Color(0.82, 0.8, 0.76))
	ModeloCoche._tubo(sl, Vector3(qt.x, 16.0, qt.y), Vector3(qt.x, 19.0, qt.y), 3.2, 3.6, Color(0.25, 0.4, 0.45))
	ModeloCoche._tubo(sl, Vector3(qt.x, 19.0, qt.y), Vector3(qt.x, 19.6, qt.y), 3.8, 3.8, Color(0.3, 0.3, 0.32))
	ModeloCoche._tubo(sl, Vector3(qt.x, 19.6, qt.y), Vector3(qt.x, 23.0, qt.y), 0.06, 0.06, Color(0.2, 0.2, 0.2))
	# avión estrellado junto a la pista: fuselaje roto, ala clavada y cola
	var qv := ruta.punto(a0 + 210.0, -lado2 * 42.0)
	var dirv := Vector3(0.6, 0.0, 0.8).normalized()
	var cola := Vector3(qv.x, 1.6, qv.y) - dirv * 9.0
	ModeloCoche._tubo(sl, Vector3(qv.x, 1.4, qv.y) + dirv * 5.0, Vector3(qv.x, 1.6, qv.y) - dirv * 4.0, 1.6, 1.6, Color(0.82, 0.82, 0.8))
	ModeloCoche._tubo(sl, Vector3(qv.x, 1.6, qv.y) - dirv * 5.0, cola, 1.4, 0.6, Color(0.78, 0.78, 0.76))
	ModeloCoche._tubo(sl, Vector3(qv.x, 1.4, qv.y) + dirv * 5.0, Vector3(qv.x, 1.2, qv.y) + dirv * 6.5, 1.6, 0.4, Color(0.2, 0.2, 0.22))
	ModeloCoche._caja_orientada(sl, Vector3(qv.x, 0.8, qv.y) + dirv.cross(Vector3.UP) * 5.0, dirv.cross(Vector3.UP) * 4.5 + Vector3(0, 0.6, 0), dirv * 1.2, Vector3(0, 0.15, 0), Color(0.75, 0.75, 0.74))
	ModeloCoche._caja_orientada(sl, cola + Vector3(0, 1.6, 0), Vector3(0, 1.4, 0), dirv * 0.9, dirv.cross(Vector3.UP) * 0.08, Color(0.7, 0.15, 0.1))
	# manga de viento
	var qm := ruta.punto(a0 + 30.0, lado2 * 26.0)
	ModeloCoche._tubo(sl, Vector3(qm.x, 0.3, qm.y), Vector3(qm.x, 7.0, qm.y), 0.08, 0.08, Color(0.8, 0.8, 0.8))
	ModeloCoche._tubo(sl, Vector3(qm.x, 7.0, qm.y), Vector3(qm.x + 2.2, 6.6, qm.y), 0.4, 0.2, Color(1.0, 0.45, 0.1))
	_malla(sa, _mat_tex("asfalto", 8.0), false)
	_malla(sh, _mat_tex("hormigon", 12.0))
	_malla(sw, _mat_tex("chapa", 8.0, 0.6, 0.3, 0.21))
	var ml := StandardMaterial3D.new()
	ml.vertex_color_use_as_albedo = true
	ml.cull_mode = BaseMaterial3D.CULL_DISABLED
	_malla(sl, ml)


## Gasolinera: marquesina con surtidores, tienda y poste de precios (parando en los surtidores se llena el depósito)
func _construir_gasolinera(tr: Dictionary) -> void:
	var s := SurfaceTool.new()
	var sh := SurfaceTool.new()
	for st in [s, sh]:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ac: float = tr["ac"]
	var lc: float = tr["lc"]
	var lado: float = tr["lado"]
	# explanada y zona de surtidores pintada
	_caja_ruta(sh, ac - 40.0, ac + 40.0, minf(lc - 9.0 * lado, lc + 30.0 * lado), maxf(lc - 9.0 * lado, lc + 30.0 * lado), 0.25, 0.33, Color(0.75, 0.74, 0.72))
	_caja_ruta(s, ac - 12.0, ac + 12.0, lc - 6.0, lc + 6.0, 0.33, 0.35, Color(0.85, 0.75, 0.2))
	_caja_ruta(s, ac - 11.6, ac + 11.6, lc - 5.6, lc + 5.6, 0.34, 0.36, Color(0.3, 0.3, 0.32))
	# marquesina sobre 4 pilares
	for pa in [ac - 10.0, ac + 10.0]:
		for pl in [lc - 4.5, lc + 4.5]:
			var q := ruta.punto(pa, pl)
			ModeloCoche._tubo(s, Vector3(q.x, 0.3, q.y), Vector3(q.x, 5.5, q.y), 0.25, 0.25, Color(0.9, 0.9, 0.9))
	_caja_ruta(s, ac - 13.0, ac + 13.0, lc - 7.0, lc + 7.0, 5.5, 6.4, Color(0.85, 0.15, 0.1))
	_caja_ruta(s, ac - 13.05, ac + 13.05, lc - 7.05, lc + 7.05, 5.75, 6.05, Color(0.95, 0.95, 0.95))
	# surtidores
	for pa2 in [ac - 6.0, ac, ac + 6.0]:
		var q2 := ruta.punto(pa2, lc)
		ModeloCoche.bloque(s, Vector3(q2.x, 0.6, q2.y), Vector3(1.0, 0.5, 2.2), Color(0.8, 0.8, 0.8))
		ModeloCoche._caja_orientada(s, Vector3(q2.x, 1.75, q2.y), Vector3(0.45, 0, 0), Vector3(0, 0.95, 0), Vector3(0, 0, 0.35), Color(0.9, 0.2, 0.12))
		ModeloCoche._caja_orientada(s, Vector3(q2.x, 2.2, q2.y), Vector3(0.47, 0, 0), Vector3(0, 0.25, 0), Vector3(0, 0, 0.37), Color(0.15, 0.2, 0.25))
	# tienda
	var lt0 := lc + lado * 14.0
	var lt1 := lc + lado * 28.0
	_caja_ruta(s, ac - 14.0, ac + 14.0, minf(lt0, lt1), maxf(lt0, lt1), 0.3, 4.2, Color(0.92, 0.9, 0.85))
	_caja_ruta(s, ac - 14.3, ac + 14.3, minf(lt0, lt1) - 0.3, maxf(lt0, lt1) + 0.3, 4.2, 4.6, Color(0.85, 0.15, 0.1))
	var qa := ruta.punto(ac - 10.0, lt0 - lado * 0.05)
	var qb := ruta.punto(ac + 10.0, lt0 - lado * 0.05)
	var cen := ruta.punto(ac, (lt0 + lt1) * 0.5)
	ModeloCoche._quad(s, Vector3(qa.x, 0.8, qa.y), Vector3(qb.x, 0.8, qb.y), Vector3(qb.x, 3.5, qb.y), Vector3(qa.x, 3.5, qa.y), Color(0.3, 0.45, 0.5), Vector3(cen.x, 2.0, cen.y))
	# poste alto con el letrero de precios
	var qp := ruta.punto(ac - 30.0, lado * 13.0)
	ModeloCoche._tubo(s, Vector3(qp.x, 0.3, qp.y), Vector3(qp.x, 12.0, qp.y), 0.3, 0.3, Color(0.85, 0.85, 0.85))
	ModeloCoche.bloque(s, Vector3(qp.x, 13.2, qp.y), Vector3(3.6, 2.4, 0.5), Color(0.85, 0.15, 0.1))
	ModeloCoche.bloque(s, Vector3(qp.x, 13.0, qp.y), Vector3(3.0, 0.9, 0.55), Color(0.1, 0.1, 0.1))
	ModeloCoche.bloque(s, Vector3(qp.x, 13.0, qp.y), Vector3(2.4, 0.4, 0.58), Color(1.0, 0.8, 0.2))
	_malla(sh, _mat_tex("hormigon", 10.0), false)
	var ml := StandardMaterial3D.new()
	ml.vertex_color_use_as_albedo = true
	ml.cull_mode = BaseMaterial3D.CULL_DISABLED
	_malla(s, ml)


## Paso a nivel: vía que cruza la ruta de lado a lado, señales con luces y el tren (lo mueve la carrera)
func _construir_via(tr: Dictionary) -> void:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ac: float = tr["ac"]
	var l := -340.0
	while l < 340.0:
		var q0 := ruta.punto(ac - 1.4, l)
		var q1 := ruta.punto(ac + 1.4, l)
		var hy := altura((q0.x + q1.x) * 0.5, (q0.y + q1.y) * 0.5)
		var t0 := Vector3(q0.x, hy + 0.05, q0.y)
		var t1 := Vector3(q1.x, hy + 0.05, q1.y)
		ModeloCoche._caja_orientada(s, (t0 + t1) * 0.5, (t1 - t0) * 0.55, Vector3(0, 0.08, 0), (t1 - t0).cross(Vector3.UP).normalized() * 0.13, Color(0.35, 0.25, 0.17))
		l += 0.9
	for lr in [-0.72, 0.72]:
		var lv := -340.0
		while lv < 340.0:
			var p0 := ruta.punto(ac + lr, lv)
			var p1 := ruta.punto(ac + lr, lv + 6.0)
			ModeloCoche._tubo(s, Vector3(p0.x, altura(p0.x, p0.y) + 0.22, p0.y), Vector3(p1.x, altura(p1.x, p1.y) + 0.22, p1.y), 0.07, 0.07, Color(0.55, 0.52, 0.5))
			lv += 6.0
	# cruces de San Andrés con su luz roja a los dos lados de la carretera
	var luces: Array = []
	for lado in [-1.0, 1.0]:
		var qs := ruta.punto(ac - lado * 6.0, lado * 11.0)
		var base := Vector3(qs.x, 0.3, qs.y)
		ModeloCoche._tubo(s, base, base + Vector3(0, 4.0, 0), 0.08, 0.08, Color(0.9, 0.9, 0.9))
		ModeloCoche._caja_orientada(s, base + Vector3(0, 3.6, 0), Vector3(0.85, 0.85, 0) * 0.7, Vector3(-0.1, 0.1, 0), Vector3(0, 0, 0.04), Color(0.9, 0.1, 0.08))
		ModeloCoche._caja_orientada(s, base + Vector3(0, 3.6, 0), Vector3(-0.85, 0.85, 0) * 0.7, Vector3(0.1, 0.1, 0), Vector3(0, 0, 0.05), Color(0.95, 0.95, 0.95))
		var foco := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.25
		sm.height = 0.5
		var mf := StandardMaterial3D.new()
		mf.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mf.albedo_color = Color(1.0, 0.1, 0.05)
		sm.material = mf
		foco.mesh = sm
		foco.position = base + Vector3(0, 2.6, 0)
		foco.visible = false
		add_child(foco)
		luces.append(foco)
	tr["luces"] = luces
	var ml := StandardMaterial3D.new()
	ml.vertex_color_use_as_albedo = true
	_malla(s, ml)
	# el tren: locomotora y vagones (MeshInstance que mueve la carrera)
	var tren := Node3D.new()
	add_child(tren)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n_v: int = tr["vagones"]
	for k in n_v + 1:
		var z := -k * 13.0
		if k == 0:
			ModeloCoche.bloque(st, Vector3(0, 2.2, z), Vector3(3.0, 3.6, 12.0), Color(0.75, 0.15, 0.1))
			ModeloCoche.bloque(st, Vector3(0, 3.0, z + 6.0), Vector3(2.6, 1.0, 0.05), ModeloCoche.CRISTAL)
			ModeloCoche.bloque(st, Vector3(0, 1.2, z + 6.05), Vector3(0.6, 0.4, 0.05), ModeloCoche.FARO)
			ModeloCoche.bloque(st, Vector3(0, 4.15, z - 1.0), Vector3(1.6, 0.4, 5.0), Color(0.3, 0.3, 0.32))
		else:
			var col: Color = [Color(0.35, 0.3, 0.25), Color(0.25, 0.32, 0.4), Color(0.55, 0.4, 0.2), Color(0.3, 0.3, 0.32)][k % 4]
			ModeloCoche.bloque(st, Vector3(0, 2.3, z), Vector3(3.0, 3.4, 12.2), col)
			ModeloCoche.bloque(st, Vector3(0, 4.05, z), Vector3(2.8, 0.15, 12.0), col * 0.8)
		for zr in [z + 4.0, z - 4.0]:
			for xr in [-1.0, 1.0]:
				ModeloCoche._tubo(st, Vector3(xr * 0.72 - 0.1, 0.5, zr), Vector3(xr * 0.72 + 0.1, 0.5, zr), 0.5, 0.5, Color(0.15, 0.15, 0.15))
	var mt := st.commit()
	var mm := StandardMaterial3D.new()
	mm.vertex_color_use_as_albedo = true
	mt.surface_set_material(0, mm)
	var mi := MeshInstance3D.new()
	mi.mesh = mt
	tren.add_child(mi)
	tren.visible = false
	tr["tren"] = tren


## Canteras subterráneas: naves de 20 m excavadas a pico en la arenisca, muros que se estrechan hacia arriba,
## techo de roca, pozos de luz y una fachada con relieves tallados. Dentro la luz va horneada (sin sombreado)
func _construir_oasis(tr: Dictionary) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = int(float(tr["a0"])) * 29 + semilla
	var A0: float = tr["A0"]
	var A1: float = tr["A1"]
	var bi: float = float(tr["borde_-1"])
	var bd: float = float(tr["borde_1"])
	var YT := 21.6
	var YL := 21.5
	var lean := 1.2
	var nz := FastNoiseLite.new()
	nz.seed = semilla + 91
	nz.frequency = 0.05
	nz.fractal_octaves = 3
	var pozos: Array = tr["pozos"]
	var si := SurfaceTool.new()     # muros de dentro
	si.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sc := SurfaceTool.new()     # techo
	sc.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sl := SurfaceTool.new()     # suelo pulido
	sl.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sp := SurfaceTool.new()     # piezas de dentro sin textura
	sp.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sg := SurfaceTool.new()     # brillos en las paredes y haces de luz
	sg.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ss := SurfaceTool.new()     # brillos en el suelo
	ss.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sf := SurfaceTool.new()     # fachadas talladas (con luz del sol)
	sf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st := SurfaceTool.new()     # roca de fuera: costados, lomo y visera
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sv := SurfaceTool.new()     # setos, palmeras
	sv.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sb := SurfaceTool.new()     # sillares apilados (dentro)
	sb.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sw := SurfaceTool.new()     # madera: carros de cantero y andamios
	sw.begin(Mesh.PRIMITIVE_TRIANGLES)
	var luz_lampara := Color(1.0, 0.68, 0.36, 0.62)

	# ---- muros de dentro (pilares con las esquinas achaflanadas y muros exteriores)
	for bq: Array in tr["bloques"]:
		await Datos.respira("canteras")
		var ba0: float = bq[0]
		var ba1: float = bq[1]
		var bl0: float = bq[2]
		var bl1: float = bq[3]
		var tono := r.randf_range(0.9, 1.06)
		var exterior_izq := absf(bl1 - bi) < 0.01 and bl0 < bi
		var exterior_der := absf(bl0 - bd) < 0.01 and bl1 > bd
		var paredes: Array = []       # [pa, pb, oa, ob, centro]
		if exterior_izq or exterior_der:
			var lf := bi if exterior_izq else bd
			var dl := -lean if exterior_izq else lean
			var cut := [A0 + 45.0, A0 + 60.0, A1 - 60.0, A1 - 45.0]
			var off := [0.0, 1.0, 1.0, 0.0]
			for k in 3:
				paredes.append([Vector2(cut[k], lf), Vector2(cut[k + 1], lf), Vector2(0, dl * off[k]), Vector2(0, dl * off[k + 1]),
					Vector2((cut[k] + cut[k + 1]) * 0.5, lf + (-10.0 if exterior_izq else 10.0))])
		else:
			if bq.size() > 4:
				# roca de la entrada: sus muros empiezan donde acaba el túnel del arco (si no, asoman por delante de la cúpula)
				ba0 = maxf(ba0, A0 + 14.0) if absf(ba0 - A0) < 0.01 else ba0
				ba1 = minf(ba1, A1 - 14.0) if absf(ba1 - A1) < 0.01 else ba1
			var cen := Vector2((ba0 + ba1) * 0.5, (bl0 + bl1) * 0.5)
			var esq := [Vector2(ba0, bl0), Vector2(ba1, bl0), Vector2(ba1, bl1), Vector2(ba0, bl1)]
			var poli: Array = []
			var cf := 0.9
			for k in 4:
				var pc: Vector2 = esq[k]
				var fach := absf(pc.x - A0) < 0.01 or absf(pc.x - A1) < 0.01
				if fach:
					poli.append(pc)
				else:
					var prev: Vector2 = esq[(k + 3) % 4]
					var sig: Vector2 = esq[(k + 1) % 4]
					poli.append(pc + (prev - pc).normalized() * cf)
					poli.append(pc + (sig - pc).normalized() * cf)
			var ml := minf(lean, (bl1 - bl0) * 0.5 - 0.6)
			var ma := minf(lean, (ba1 - ba0) * 0.5 - 0.6)
			var offs: Array = []
			for pc: Vector2 in poli:
				var fach2 := absf(pc.x - A0) < 0.01 or absf(pc.x - A1) < 0.01
				if fach2:
					offs.append(Vector2.ZERO)
				else:
					offs.append(Vector2(-signf(pc.x - cen.x) * ma, -signf(pc.y - cen.y) * ml))
			var cierre := bq.size() > 4
			for k in poli.size():
				var pa: Vector2 = poli[k]
				var pb: Vector2 = poli[(k + 1) % poli.size()]
				var en_fachada := (absf(pa.x - A0) < 0.01 and absf(pb.x - A0) < 0.01) or (absf(pa.x - A1) < 0.01 and absf(pb.x - A1) < 0.01)
				# roca maciza de la entrada: solo la cara de la nave central y la del fondo (lo demás queda dentro de la cúpula)
				if cierre and not (absf(absf(pa.y) - 13.0) < 1.0 and absf(absf(pb.y) - 13.0) < 1.0) and not (absf(pa.x - pb.x) < 0.01 and absf(pa.x - A0) > 1.0 and absf(pa.x - A1) > 1.0):
					continue
				if not en_fachada:
					paredes.append([pa, pb, offs[k], offs[(k + 1) % poli.size()], cen])
		for pd: Array in paredes:
			await Datos.respira("canteras")
			var pa: Vector2 = pd[0]
			var pb: Vector2 = pd[1]
			var oa: Vector2 = pd[2]
			var ob: Vector2 = pd[3]
			var cen2: Vector2 = pd[4]
			_muro_cantera(si, pa, pb, oa, ob, YT, tono)
			var largo := pa.distance_to(pb)
			if largo < 8.0:
				continue
			var e := (pb - pa).normalized()
			var perp := Vector2(-e.y, e.x)
			if perp.dot((pa + pb) * 0.5 - cen2) < 0.0:
				perp = -perp
			# lámparas cada ~12 m con su abanico de luz en la pared y su reflejo en el suelo
			var nl := maxi(1, int(largo / 12.0))
			for k in nl:
				var tl := (k + 0.5) / nl
				var hw := 2.6 / largo
				var cl := _punto_muro(pa, pb, oa, ob, tl, 3.0, YT, perp, 0.12)
				var ex3 := _punto_muro(pa, pb, oa, ob, tl + 0.12 / largo, 3.0, YT, perp, 0.12) - cl
				var nx := _punto_muro(pa, pb, oa, ob, tl, 3.0, YT, perp, 0.4) - cl
				ModeloCoche._caja_orientada(sp, cl + nx * 0.5, ex3.normalized() * 0.22, Vector3(0, 0.14, 0), nx.normalized() * 0.08, Color(1.0, 0.96, 0.85))
				_quad_uv(sg, _punto_muro(pa, pb, oa, ob, tl - hw, -0.3, YT, perp, 0.08), _punto_muro(pa, pb, oa, ob, tl + hw, -0.3, YT, perp, 0.08),
					_punto_muro(pa, pb, oa, ob, tl + hw, 9.7, YT, perp, 0.08), _punto_muro(pa, pb, oa, ob, tl - hw, 9.7, YT, perp, 0.08), luz_lampara)
				var f0 := _punto_muro(pa, pb, oa, ob, tl - hw, 0.0, YT, perp, 0.3)
				var f1 := _punto_muro(pa, pb, oa, ob, tl + hw, 0.0, YT, perp, 0.3)
				var fo := _punto_muro(pa, pb, oa, ob, tl, 0.0, YT, perp, 4.3) - _punto_muro(pa, pb, oa, ob, tl, 0.0, YT, perp, 0.3)
				f0.y = 0.39
				f1.y = 0.39
				fo.y = 0.0
				_quad_uv(ss, f0, f1, f1 + fo, f0 + fo, Color(1.0, 0.72, 0.42, 0.32))
			# carros de cantero de madera y andamios en las naves laterales
			if not (absf(absf(pa.y) - 13.0) < 0.05 and absf(absf(pb.y) - 13.0) < 0.05) and r.randf() < 0.5:
				var tc := r.randf_range(0.25, 0.75)
				var bc := _punto_muro(pa, pb, oa, ob, tc, 0.0, YT, perp, 1.6)
				var ed := Vector3(e.x, 0, e.y).normalized()
				var pf := Vector3(perp.x, 0, perp.y).normalized()
				var mad := Color(0.62, 0.55, 0.5)
				if r.randf() < 0.6:
					ModeloCoche._caja_orientada(sw, bc + Vector3(0, 1.05, 0), ed * 1.4, Vector3(0, 0.08, 0), pf * 0.8, mad)
					for sx in [-1.0, 1.0]:
						ModeloCoche._caja_orientada(sw, bc + Vector3(0, 1.35, 0) + pf * 0.75 * sx, ed * 1.4, Vector3(0, 0.25, 0), pf * 0.05, mad * 0.9)
						ModeloCoche._tubo(sw, bc + Vector3(0, 0.62, 0) + pf * 0.95 * sx, bc + Vector3(0, 0.62, 0) + pf * 1.12 * sx, 0.62, 0.62, mad * 0.75)
					ModeloCoche._caja_orientada(sw, bc + Vector3(0, 1.0, 0) + ed * 2.3, ed * 0.9, Vector3(0, 0.05, 0), pf * 0.06, mad * 0.85)
					ModeloCoche._caja_orientada(sb, bc + Vector3(0, 1.55, 0), ed * 0.7, Vector3(0, 0.42, 0), pf * 0.5, _luz_cantera(2.0))
				else:
					var b0 := _punto_muro(pa, pb, oa, ob, tc, 0.0, YT, perp, 0.6)
					for hx in [-2.0, 2.0]:
						for hz in [0.0, 1.3]:
							var pie: Vector3 = b0 + ed * hx + pf * hz
							ModeloCoche._tubo(sw, pie, pie + Vector3(0, 7.5, 0), 0.09, 0.09, mad)
					for hy in [2.5, 5.0, 7.3]:
						ModeloCoche._caja_orientada(sw, b0 + pf * 0.65 + Vector3(0, hy, 0), ed * 2.2, Vector3(0, 0.05, 0), pf * 0.75, mad * 0.95)
						ModeloCoche._caja_orientada(sw, b0 + pf * 1.3 + Vector3(0, hy + 1.0, 0), ed * 2.1, Vector3(0, 0.04, 0), pf * 0.04, mad * 0.8)
			# ruedas de molino y ánforas apoyadas en los muros de la nave central
			if absf(absf(pa.y) - 13.0) < 0.05 and absf(absf(pb.y) - 13.0) < 0.05:
				var u := 6.0
				while u < largo - 6.0:
					var tt := u / largo
					var base := _punto_muro(pa, pb, oa, ob, tt, 0.0, YT, perp, 0.45)
					var fuera3 := _punto_muro(pa, pb, oa, ob, tt, 0.0, YT, perp, 1.45) - base
					fuera3.y = 0.0
					fuera3 = fuera3.normalized()
					if r.randf() < 0.55:
						var cm := base + Vector3(0, 0.78, 0)
						ModeloCoche._tubo(sp, cm - fuera3 * 0.1, cm + fuera3 * 0.1, 0.78, 0.78, Color(0.24, 0.23, 0.22))
						ModeloCoche._tubo(sp, cm + fuera3 * 0.1, cm + fuera3 * 0.13, 0.16, 0.16, Color(0.1, 0.09, 0.08))
					else:
						for q in r.randi_range(1, 3):
							var ce := base + fuera3 * 0.2 + Vector3(e.x, 0, e.y).normalized() * (q * 0.95)
							var barro := Color(0.55, 0.32, 0.2) * r.randf_range(0.8, 1.05)
							ModeloCoche._tubo(sp, ce, ce + Vector3(0, 0.55, 0), 0.22, 0.42, barro)
							ModeloCoche._tubo(sp, ce + Vector3(0, 0.55, 0), ce + Vector3(0, 1.05, 0), 0.42, 0.14, barro * 1.08)
							ModeloCoche._tubo(sp, ce + Vector3(0, 1.05, 0), ce + Vector3(0, 1.3, 0), 0.12, 0.15, barro)
					u += r.randf_range(9.0, 18.0)

	# ---- sillares cortados apilados contra los muros de fuera
	for lado in [-1.0, 1.0]:
		await Datos.respira("canteras")
		var lf2: float = bi if lado < 0.0 else bd
		var ab := A0 + r.randf_range(55.0, 75.0)
		while ab < A1 - 55.0:
			await Datos.respira("canteras")
			var filas_s := r.randi_range(1, 3)
			for fy in filas_s:
				for k in r.randi_range(2, 4) - fy:
					var a_s := ab + k * 1.5 + fy * 0.7
					var dentro: float = -lado * (0.4 + lean * (fy * 0.9) / YT)
					var l_a: float = lf2 + dentro
					var l_b: float = l_a - lado * 1.0
					_caja_ruta(sb, a_s, a_s + 1.35, minf(l_a, l_b), maxf(l_a, l_b), 0.37 + fy * 0.9, 0.37 + fy * 0.9 + 0.88,
						_luz_cantera(1.5 + fy) * r.randf_range(0.95, 1.12))
			ab += r.randf_range(35.0, 70.0)

	# ---- techo de roca (con los agujeros de los pozos de luz)
	var cortes_a := _cortes(A0, A1, 5.0, pozos, 0, 5.5)
	var cortes_l := _cortes(bi - 1.6, bd + 1.6, 5.0, pozos, 1, 5.5)
	for i in cortes_a.size() - 1:
		await Datos.respira("canteras")
		for j in cortes_l.size() - 1:
			await Datos.respira("canteras")
			var a0c: float = cortes_a[i]
			var a1c: float = cortes_a[i + 1]
			var l0c: float = cortes_l[j]
			var l1c: float = cortes_l[j + 1]
			if _en_pozo(pozos, (a0c + a1c) * 0.5, (l0c + l1c) * 0.5, 5.5):
				continue
			var amc := (a0c + a1c) * 0.5
			var lmc := absf((l0c + l1c) * 0.5)
			if amc < A0 + 14.0 or amc > A1 - 14.0 or ((amc < A0 + 45.0 or amc > A1 - 45.0) and lmc > 13.0):
				continue
			var vs: Array = []
			for pa in [[a0c, l0c], [a1c, l0c], [a1c, l1c], [a0c, l1c]]:
				var w := ruta.punto(pa[0], pa[1])
				var hy := 20.3 + nz.get_noise_2d(pa[0] * 1.3, pa[1] * 1.3) * 1.1
				var k := 0.34 + 0.05 * nz.get_noise_2d(pa[1] * 3.0, pa[0] * 3.0)
				for pz: Array in pozos:
					k += 0.45 * exp(-(pow(pa[0] - float(pz[0]), 2.0) + pow(pa[1] - float(pz[1]), 2.0)) / 140.0)
				vs.append([Vector3(w.x, hy, w.y), Color(k * 1.05, k, k * 0.9)])
			_quad_col(sc, vs)

	# ---- suelo pulido
	var ca2 := _cortes(A0, A1, 6.0, [], 0, 0.0)
	var cl2 := _cortes(bi, bd, 6.0, [], 1, 0.0)
	for i in ca2.size() - 1:
		await Datos.respira("canteras")
		for j in cl2.size() - 1:
			await Datos.respira("canteras")
			var amf := (float(ca2[i]) + float(ca2[i + 1])) * 0.5
			if (amf < A0 + 45.0 or amf > A1 - 45.0) and absf((float(cl2[j]) + float(cl2[j + 1])) * 0.5) > 13.0:
				continue
			var vs2: Array = []
			for pa in [[ca2[i], cl2[j]], [ca2[i + 1], cl2[j]], [ca2[i + 1], cl2[j + 1]], [ca2[i], cl2[j + 1]]]:
				var w2 := ruta.punto(pa[0], pa[1])
				var k2 := 0.84 + 0.08 * nz.get_noise_2d(pa[0] * 2.0, pa[1] * 2.0)
				for pz: Array in pozos:
					k2 += 0.5 * exp(-(pow(pa[0] - float(pz[0]), 2.0) + pow(pa[1] - float(pz[1]), 2.0)) / 60.0)
				vs2.append([Vector3(w2.x, 0.37, w2.y), Color(k2, k2 * 0.93, k2 * 0.82)])
			_quad_col(sl, vs2)

	# ---- la gran cúpula de roca: nace en el abismo, cubre las naves y por delante deja asomar el bloque tallado
	var YF := 30.0                       # alto del bloque de la fachada
	var Wd := 150.0                      # media anchura de la cúpula en su base (y = Y0)
	var Hd := 165.0                      # altura de la cúpula desde su base
	var Y0 := -55.0
	var D := 62.0                        # largo de los casquetes de delante y detrás
	var Ac0 := A0 + 58.0                 # centro del casquete delantero
	var Ac1 := A1 - 58.0
	var nm := FastNoiseLite.new()
	nm.seed = semilla + 133
	nm.frequency = 0.02
	nm.fractal_octaves = 3
	# punto de la cúpula para (avance, ángulo de 0 a PI de un costado al otro, ángulo del casquete)
	var punto_cupula := func(a: float, th: float) -> Vector3:
		var s := 1.0
		if a < Ac0:
			s = sqrt(maxf(0.0, 1.0 - pow((Ac0 - a) / D, 2.0)))
		elif a > Ac1:
			s = sqrt(maxf(0.0, 1.0 - pow((a - Ac1) / D, 2.0)))
		# natural salvo cerca del arco: bultos grandes, cima más plana y altura que sube y baja a lo largo
		var liso_a := smoothstep(Ac0 - D + 6.0, Ac0 - D + 34.0, a) * smoothstep(Ac1 + D - 6.0, Ac1 + D - 34.0, a)
		var lsurf := cos(th) * Wd * s
		var liso := maxf(liso_a, smoothstep(26.0, 58.0, absf(lsurf)))
		var bulto := (nm.get_noise_2d(a * 0.35, th * 40.0) * 0.16 + nm.get_noise_2d(a * 1.2 + 200.0, th * 120.0) * 0.06) * liso
		var alto := 1.0 + nm.get_noise_1d(a * 0.22 + 50.0) * 0.22 * liso
		var sy := pow(sin(th), lerpf(1.0, 0.7, liso))
		var l := cos(th) * Wd * s * (1.0 + bulto)
		var y := Y0 + sy * Hd * s * (1.0 + bulto) * alto
		var w := ruta.punto(a, l)
		return Vector3(w.x, y, w.y)
	var frente_cupula := func(l: float, y: float, delante: bool) -> float:
		var s2 := pow(l / Wd, 2.0) + pow((y - Y0) / Hd, 2.0)
		var dd := D * sqrt(maxf(0.0, 1.0 - minf(s2, 1.0)))
		return (Ac0 - dd) if delante else (Ac1 + dd)
	var alto_lomo := func(a: float, l: float) -> float:
		var s := 1.0
		if a < Ac0:
			s = sqrt(maxf(0.0, 1.0 - pow((Ac0 - a) / D, 2.0)))
		elif a > Ac1:
			s = sqrt(maxf(0.0, 1.0 - pow((a - Ac1) / D, 2.0)))
		var q := clampf(l / maxf(Wd * s, 1.0), -1.0, 1.0)
		return Y0 + Hd * s * sqrt(1.0 - q * q)
	var sd := SurfaceTool.new()       # roca de la cúpula y de las lenguas
	sd.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sdo := SurfaceTool.new()      # la cúpula sola, con normales suavizadas
	sdo.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cortes_c: Array = []
	var ac := Ac0 - D
	while ac < Ac0:
		await Datos.respira("canteras")
		cortes_c.append(ac)
		ac += 0.5 if ac < Ac0 - D + 14.0 else 3.0
	ac = Ac0
	while ac < Ac1:
		await Datos.respira("canteras")
		cortes_c.append(ac)
		ac += 9.0
	ac = Ac1
	while ac <= Ac1 + D + 0.01:
		await Datos.respira("canteras")
		cortes_c.append(ac)
		ac += 4.0
	var NT := 64
	for i in cortes_c.size() - 1:
		await Datos.respira("canteras")
		for j in NT:
			await Datos.respira("canteras")
			var a0c: float = cortes_c[i]
			var a1c: float = cortes_c[i + 1]
			var t0 := PI * float(j) / NT
			var t1 := PI * float(j + 1) / NT
			# hueco de los pozos de luz en lo alto
			var am := (a0c + a1c) * 0.5
			var lm := cos((t0 + t1) * 0.5) * Wd
			# hueco del arco (con margen; las dovelas tapan el borde)
			var pmid: Vector3 = punto_cupula.call(am, (t0 + t1) * 0.5)
			if am < A0 + 18.0 or am > A1 - 18.0:
				var sc2 := sqrt(maxf(0.0, 1.0 - pow((Ac0 - am) / D, 2.0))) if am < Ac0 else (sqrt(maxf(0.0, 1.0 - pow((am - Ac1) / D, 2.0))) if am > Ac1 else 1.0)
				var lreal := cos((t0 + t1) * 0.5) * Wd * sc2
				if absf(lreal) < 13.6 and (pmid.y < 8.0 or pow(lreal, 2.0) + pow(pmid.y - 8.0, 2.0) < 13.6 * 13.6):
					continue
			var vs6: Array = []
			for pa in [[a0c, t0], [a1c, t0], [a1c, t1], [a0c, t1]]:
				var pp: Vector3 = punto_cupula.call(pa[0], pa[1])
				var vet := nm.get_noise_2d(pa[0] * 3.0 + 77.0, pa[1] * 200.0)
				var col6 := Color(0.72, 0.6, 0.48) * (0.85 + 0.2 * vet) * lerpf(0.6, 1.05, clampf((pp.y + 40.0) / 120.0, 0.0, 1.0))
				vs6.append([pp, col6])
			var cen6: Vector3 = punto_cupula.call((a0c + a1c) * 0.5, PI * 0.5)
			cen6.y = Y0
			var med: Vector3 = (vs6[0][0] + vs6[2][0]) * 0.5
			_quad_liso(sdo, vs6, med - cen6)
	# zócalo: del borde de la cúpula baja en vertical al fondo del abismo
	for i in cortes_c.size() - 1:
		await Datos.respira("canteras")
		for lado in [0.0, PI]:
			await Datos.respira("canteras")
			var p0c: Vector3 = punto_cupula.call(cortes_c[i], lado)
			var p1c: Vector3 = punto_cupula.call(cortes_c[i + 1], lado)
			var f0 := Vector3(p0c.x, Tramos.ABISMO - 14.0, p0c.z)
			var f1 := Vector3(p1c.x, Tramos.ABISMO - 14.0, p1c.z)
			var cz0: Vector3 = punto_cupula.call(cortes_c[i], PI * 0.5)
			_quad_col(sd, [[f0, Color(0.32, 0.27, 0.22)], [f1, Color(0.32, 0.27, 0.22)], [p1c, Color(0.55, 0.45, 0.34)], [p0c, Color(0.55, 0.45, 0.34)]],
				(p0c - cz0) * Vector3(1, 0, 1))
	# ---- un arco de medio punto en cada extremo: dovelas en cuña, clave saliente, impostas, jambas con basa y túnel
	var sk := SurfaceTool.new()        # dovelas (piedra lisa)
	sk.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sj := SurfaceTool.new()        # jambas, impostas y basas (sillares)
	sj.begin(Mesh.PRIMITIVE_TRIANGLES)
	var RA := 12.5        # radio del hueco
	var GR := 2.6         # grosor de las dovelas
	var YS := 8.0         # arranque del arco
	for af in [A0, A1]:
		await Datos.respira("canteras")
		var out: float = -1.0 if af == A0 else 1.0
		var pw := func(a: float, l: float, y: float) -> Vector3:
			var w := ruta.punto(a, l)
			return Vector3(w.x, y, w.y)
		var delante: bool = af == A0
		# la cara del arco sigue la pendiente de la cúpula: asoma 0,7 m y se mete 3 m en la roca
		var a_en := func(l: float, y: float, d: float) -> float:
			return float(frente_cupula.call(l, y, delante)) + out * d
		var a_fr: float = af + out * 2.6
		var a_tr: float = af - out * 1.2
		var n_d := 15
		var junta := 0.012
		for k in n_d:
			await Datos.respira("canteras")
			var clave := k == n_d / 2
			var f0 := PI * float(k) / n_d + junta
			var f1 := PI * float(k + 1) / n_d - junta
			var r_in := RA
			var r_out := RA + GR + (0.7 if clave else 0.0)
			var a_f2: float = a_fr + out * (0.35 if clave else 0.0)
			var tono := Color(0.86, 0.78, 0.66) * (0.93 + 0.07 * float((k * 7) % 3))
			var pasos := 4
			for s in pasos:
				var g0 := lerpf(f0, f1, float(s) / pasos)
				var g1 := lerpf(f0, f1, float(s + 1) / pasos)
				var sale := 1.1 if clave else 0.7
				var pv := func(g: float, rr: float, d: float) -> Vector3:
					var lq := cos(g) * rr
					var yq := YS + sin(g) * rr
					return pw.call(a_en.call(lq, yq, d), lq, yq)
				var i0f: Vector3 = pv.call(g0, r_in, sale)
				var i1f: Vector3 = pv.call(g1, r_in, sale)
				var o0f: Vector3 = pv.call(g0, r_out, sale)
				var o1f: Vector3 = pv.call(g1, r_out, sale)
				var i0b: Vector3 = pv.call(g0, r_in, -3.0)
				var i1b: Vector3 = pv.call(g1, r_in, -3.0)
				var o0b: Vector3 = pv.call(g0, r_out, -3.0)
				var o1b: Vector3 = pv.call(g1, r_out, -3.0)
				var cen: Vector3 = (i0f + o1f + i1b + o0b) * 0.25
				ModeloCoche._quad(sk, i0f, i1f, o1f, o0f, tono, cen)          # cara
				ModeloCoche._quad(sk, o0f, o1f, o1b, o0b, tono * 0.92, cen)   # trasdós
				ModeloCoche._quad(sk, i0f, i1f, i1b, i0b, tono * 0.8, cen)    # intradós
			# caras de las juntas (los lados de la cuña)
			var sale2 := 1.1 if clave else 0.7
			for g in [f0, f1]:
				var gm := (f0 + f1) * 0.5
				var lc := cos(gm) * (r_in + r_out) * 0.5
				var yc := YS + sin(gm) * (r_in + r_out) * 0.5
				var cj: Vector3 = pw.call(a_en.call(lc, yc, -1.0), lc, yc)
				var pj := []
				for q in [[r_in, sale2], [r_out, sale2], [r_out, -3.0], [r_in, -3.0]]:
					var lq: float = cos(g) * q[0]
					var yq: float = YS + sin(g) * q[0]
					pj.append(pw.call(a_en.call(lq, yq, q[1]), lq, yq))
				ModeloCoche._quad(sk, pj[0], pj[1], pj[2], pj[3], tono * 0.55, cj)
		# jambas de sillares, imposta moldurada en el arranque y basa abajo
		for lado in [-1.0, 1.0]:
			await Datos.respira("canteras")
			var la: float = lado * RA
			var lb: float = lado * (RA + GR)
			var a_j: float = a_en.call(lado * (RA + GR), YS, 0.7)
			var a_jb: float = a_en.call(lado * RA, 0.0, -3.0)
			_caja_ruta(sj, minf(a_j, a_jb), maxf(a_j, a_jb), minf(la, lb), maxf(la, lb), 1.2, YS - 0.6, Color(0.84, 0.76, 0.64))
			var la2: float = lado * (RA - 0.3)
			var lb2: float = lado * (RA + GR + 0.4)
			_caja_ruta(sj, minf(a_j + out * 0.45, a_jb), maxf(a_j + out * 0.45, a_jb), minf(la2, lb2), maxf(la2, lb2), YS - 0.6, YS, Color(0.9, 0.82, 0.7))
			_caja_ruta(sj, minf(a_j + out * 0.25, a_jb), maxf(a_j + out * 0.25, a_jb), minf(la2, lb2), maxf(la2, lb2), YS - 0.9, YS - 0.6, Color(0.8, 0.72, 0.6))
			_caja_ruta(sj, minf(a_j + out * 0.45, a_jb), maxf(a_j + out * 0.45, a_jb), minf(la2, lb2), maxf(la2, lb2), -0.5, 1.2, Color(0.78, 0.7, 0.58))
		# túnel de la boca hasta la nave (paredes y bóveda de medio punto, con la luz de dentro)
		var a_f: float = a_en.call(0.0, 0.0, -1.0)
		var a_i: float = af - out * 14.0
		for lado in [-1.0, 1.0]:
			await Datos.respira("canteras")
			var q0: Vector3 = pw.call(a_f, lado * RA, -0.3)
			var q1: Vector3 = pw.call(a_i, lado * RA, -0.3)
			var q2: Vector3 = pw.call(a_i, lado * RA, YS)
			var q3: Vector3 = pw.call(a_f, lado * RA, YS)
			_quad_col(si, [[q0, _luz_cantera(0.0)], [q1, _luz_cantera(0.0)], [q2, _luz_cantera(YS)], [q3, _luz_cantera(YS)]])
		for k in 18:
			await Datos.respira("canteras")
			var f0 := PI * float(k) / 18.0
			var f1 := PI * float(k + 1) / 18.0
			var y0 := YS + sin(f0) * RA
			var y1 := YS + sin(f1) * RA
			var v0: Vector3 = pw.call(a_f, cos(f0) * RA, y0)
			var v1: Vector3 = pw.call(a_f, cos(f1) * RA, y1)
			var v2: Vector3 = pw.call(a_i, cos(f1) * RA, y1)
			var v3: Vector3 = pw.call(a_i, cos(f0) * RA, y0)
			_quad_col(si, [[v0, _luz_cantera(y0)], [v1, _luz_cantera(y1)], [v2, _luz_cantera(y1)], [v3, _luz_cantera(y0)]])
			_quad_col(si, [[v3, _luz_cantera(y0)], [v2, _luz_cantera(y1)], [Vector3(v2.x, 23.0, v2.z), _luz_cantera(21.0)], [Vector3(v3.x, 23.0, v3.z), _luz_cantera(21.0)]])
	_malla(sk, _mat_tex("enlucido", 3.0, 0.9))
	_malla(sj, _mat_tex("sillares", 2.5, 0.95))

	# ---- lengua de roca natural que cruza el abismo, piedras en los bordes, agujas de roca y mar de niebla
	_calzadas_cantera(tr, sd, sf, r)
	var m_cup := _mat_tex("enlucido_roca", 9.0, 0.95).duplicate() as StandardMaterial3D
	m_cup.uv1_triplanar_sharpness = 12.0
	m_cup.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_malla(sd, m_cup, false)
	sdo.index()
	sdo.generate_normals()
	_malla(sdo, m_cup, false)
	for k in 34:
		await Datos.respira("canteras")
		var ax := lerpf(float(tr["P0"]) - 150.0, float(tr["P1"]) + 150.0, r.randf())
		var lx := (1.0 if r.randf() < 0.5 else -1.0) * r.randf_range(Wd + 40.0, 520.0)
		var wq := ruta.punto(ax, lx)
		var alto := r.randf_range(110.0, 210.0)
		var rad := r.randf_range(9.0, 26.0)
		var c_prev := Vector3(wq.x, Tramos.ABISMO - 15.0, wq.y)
		var n_tr := 6
		for mm in n_tr:
			await Datos.respira("canteras")
			var f1 := float(mm + 1) / n_tr
			var c_sig := Vector3(wq.x + r.randf_range(-3.0, 3.0), Tramos.ABISMO - 15.0 + alto * f1, wq.y + r.randf_range(-3.0, 3.0))
			var r0 := rad * (1.0 - float(mm) / n_tr * 0.7)
			var r1 := rad * (1.0 - f1 * 0.7) if mm < n_tr - 1 else rad * 0.15
			ModeloCoche._tubo(st, c_prev, c_sig, r0, r1, Color(0.5, 0.42, 0.34) * (0.8 + 0.2 * float(mm % 2)))
			c_prev = c_sig
	var sn := SurfaceTool.new()
	sn.begin(Mesh.PRIMITIVE_TRIANGLES)
	for capa in [[-55.0, 0.3], [-90.0, 0.5]]:
		await Datos.respira("canteras")
		var an := float(tr["P0"]) - 260.0
		while an < float(tr["P1"]) + 260.0:
			await Datos.respira("canteras")
			var bn := an + 40.0
			var q0 := ruta.punto(an, -520.0)
			var q1 := ruta.punto(bn, -520.0)
			var q2 := ruta.punto(bn, 520.0)
			var q3 := ruta.punto(an, 520.0)
			var cn := Color(0.86, 0.84, 0.82, capa[1])
			_quad_uv(sn, Vector3(q0.x, capa[0], q0.y), Vector3(q1.x, capa[0], q1.y), Vector3(q2.x, capa[0], q2.y), Vector3(q3.x, capa[0], q3.y), cn)
			an = bn
	var mn := StandardMaterial3D.new()
	mn.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mn.vertex_color_use_as_albedo = true
	mn.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mn.albedo_texture = load("res://texturas/niebla.png")
	mn.uv1_triplanar = true
	mn.uv1_world_triplanar = true
	mn.uv1_scale = Vector3.ONE / 220.0
	mn.cull_mode = BaseMaterial3D.CULL_DISABLED
	mn.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_a_trocear(sn.commit().surface_get_arrays(0), mn, false)

	# ---- pozos de luz: chimenea abierta al cielo, haz de luz y matojos colgando
	for pz: Array in pozos:
		await Datos.respira("canteras")
		var ap: float = pz[0]
		var lp2: float = pz[1]
		var h := 5.5
		var esq2 := [Vector2(ap - h, lp2 - h), Vector2(ap + h, lp2 - h), Vector2(ap + h, lp2 + h), Vector2(ap - h, lp2 + h)]
		for k in 4:
			await Datos.respira("canteras")
			var pa2: Vector2 = esq2[k]
			var pb2: Vector2 = esq2[(k + 1) % 4]
			for sub in 3:
				var u0 := lerp(pa2, pb2, sub / 3.0) as Vector2
				var u1 := lerp(pa2, pb2, (sub + 1) / 3.0) as Vector2
				var w0 := ruta.punto(u0.x, u0.y)
				var w1 := ruta.punto(u1.x, u1.y)
				var h0 := 27.0
				var h1 := 27.0
				_quad_col(si, [[Vector3(w0.x, 19.2, w0.y), Color(0.6, 0.52, 0.4)], [Vector3(w1.x, 19.2, w1.y), Color(0.6, 0.52, 0.4)],
					[Vector3(w1.x, h1, w1.y), Color(0.95, 0.85, 0.68)], [Vector3(w0.x, h0, w0.y), Color(0.95, 0.85, 0.68)]])
				for m in 2:
					var tv := r.randf()
					var pv2: Vector2 = u0.lerp(u1, tv)
					var cen3 := Vector2(ap, lp2)
					var adentro := (cen3 - pv2).normalized() * 0.15
					var wv := ruta.punto(pv2.x + adentro.x, pv2.y + adentro.y)
					var hv := 27.0
					var cae := r.randf_range(1.5, 5.0)
					ModeloCoche._tubo(sp, Vector3(wv.x, hv + 0.2, wv.y), Vector3(wv.x, hv - cae, wv.y), 0.35, 0.08, Color(0.25, 0.38, 0.14) * r.randf_range(0.8, 1.2))
		var cz := ruta.punto(ap, lp2)
		var top := 27.0
		var bq0 := ruta.punto(ap - h, lp2 - h)
		var bq1 := ruta.punto(ap + h, lp2 - h)
		var bq2 := ruta.punto(ap + h, lp2 + h)
		var bq3 := ruta.punto(ap - h, lp2 + h)
		_quad_col(sp, [[Vector3(bq0.x, top, bq0.y), Color(1.0, 0.97, 0.9)], [Vector3(bq1.x, top, bq1.y), Color(1.0, 0.97, 0.9)], [Vector3(bq2.x, top, bq2.y), Color(1.0, 0.97, 0.9)], [Vector3(bq3.x, top, bq3.y), Color(1.0, 0.97, 0.9)]])
		for ang in [0.35, 0.35 + PI * 0.5]:
			await Datos.respira("canteras")
			var dx := Vector3(cos(ang), 0, sin(ang)) * h
			var c3 := Vector3(cz.x, 0.4, cz.y)
			_quad_uv(sg, c3 - dx, c3 + dx, c3 + dx + Vector3(0, top - 0.4, 0), c3 - dx + Vector3(0, top - 0.4, 0), Color(1.0, 0.93, 0.78, 0.3))
		var dir := ruta.direccion(ap)
		var d3 := Vector3(dir.x, 0, dir.y) * (h + 1.5)
		var i3 := Vector3(dir.y, 0, -dir.x) * (h + 1.5)
		var c4 := Vector3(cz.x, 0.4, cz.y)
		_quad_uv(ss, c4 - d3 - i3, c4 + d3 - i3, c4 + d3 + i3, c4 - d3 + i3, Color(1.0, 0.92, 0.75, 0.55))

	_malla(si, _mat_sin_luz("enlucido", 5.0), false)
	_malla(sc, _mat_sin_luz("adobe", 7.0), false)
	_malla(sb, _mat_sin_luz("sillares", 3.0), false)
	_malla(sw, _mat_sin_luz("madera", 2.0), false)
	_malla(sl, _mat_sin_luz("suelo_cantera", 9.0), false)
	var mp := StandardMaterial3D.new()
	mp.vertex_color_use_as_albedo = true
	mp.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mp.cull_mode = BaseMaterial3D.CULL_DISABLED
	_malla(sp, mp, false)
	_malla(sg, _mat_brillo("brillo_pared"), false)
	_malla(ss, _mat_brillo("brillo"), false)
	_malla(sf, _mat_tex("sillares", 3.0, 0.95))
	_malla(st, _mat_tex("adobe", 8.0, 0.95))
	var mv := StandardMaterial3D.new()
	mv.vertex_color_use_as_albedo = true
	mv.roughness = 0.95
	mv.cull_mode = BaseMaterial3D.CULL_DISABLED
	_malla(sv, mv)


## Lenguas de roca natural sobre el abismo (de la orilla a la repisa), anchas abajo, con piedras sueltas en los bordes,
## y piedras también en los bordes de las repisas
func _calzadas_cantera(tr: Dictionary, st: SurfaceTool, sf: SurfaceTool, r: RandomNumberGenerator) -> void:
	var bi: float = tr["borde_-1"]
	var bd: float = tr["borde_1"]
	var nz := FastNoiseLite.new()
	nz.seed = semilla + 61
	nz.frequency = 0.05
	var fondo := Tramos.ABISMO - 14.0
	for tp in [[float(tr["P0"]) - 6.0, float(tr["R0"]) + 4.0], [float(tr["R1"]) - 4.0, float(tr["P1"]) + 6.0]]:
		var a0: float = tp[0]
		var a1: float = tp[1]
		var ca := _cortes(a0, a1, 5.0, [], 0, 0.0)
		for i in ca.size() - 1:
			var aa: float = ca[i]
			var ab: float = ca[i + 1]
			# perfil liso: arriba plano y laderas rectas hasta el fondo
			var perfil := [[-14.4, 0.3], [-16.5, -3.0], [-42.0, fondo]]
			for lado in [-1.0, 1.0]:
				for s in perfil.size() - 1:
					var vs: Array = []
					for pa in [[aa, s], [ab, s], [ab, s + 1], [aa, s + 1]]:
						var pr: Array = perfil[pa[1]]
						var w := ruta.punto(pa[0], lado * absf(pr[0]))
						vs.append([Vector3(w.x, pr[1], w.y), Color(0.66, 0.55, 0.43) * (1.0 - float(pa[1]) * 0.2)])
					var dr := ruta.direccion(aa)
					_quad_col(st, vs, Vector3(dr.y, 0.6, -dr.x) * lado)
			var c0 := ruta.punto(aa, -14.4)
			var c1 := ruta.punto(ab, -14.4)
			var c2 := ruta.punto(ab, 14.4)
			var c3 := ruta.punto(aa, 14.4)
			_quad_col(st, [[Vector3(c0.x, 0.32, c0.y), Color(0.72, 0.6, 0.47)], [Vector3(c1.x, 0.32, c1.y), Color(0.72, 0.6, 0.47)], [Vector3(c2.x, 0.32, c2.y), Color(0.72, 0.6, 0.47)], [Vector3(c3.x, 0.32, c3.y), Color(0.72, 0.6, 0.47)]], Vector3.UP)
	# suelo de las repisas igual que el del puente (tapa el terreno del desierto)
	for rp2 in [[float(tr["R0"]) - 0.5, float(tr["A0"]) + 2.0], [float(tr["A1"]) - 2.0, float(tr["R1"]) + 0.5]]:
		var cr := _cortes(rp2[0], rp2[1], 5.0, [], 0, 0.0)
		for i in cr.size() - 1:
			var c0 := ruta.punto(cr[i], -22.0)
			var c1 := ruta.punto(cr[i + 1], -22.0)
			var c2 := ruta.punto(cr[i + 1], 22.0)
			var c3 := ruta.punto(cr[i], 22.0)
			_quad_col(st, [[Vector3(c0.x, 0.34, c0.y), Color(0.72, 0.6, 0.47)], [Vector3(c1.x, 0.34, c1.y), Color(0.72, 0.6, 0.47)], [Vector3(c2.x, 0.34, c2.y), Color(0.72, 0.6, 0.47)], [Vector3(c3.x, 0.34, c3.y), Color(0.72, 0.6, 0.47)]], Vector3.UP)
	# caras de roca del abismo: bajo cada repisa, sus costados y el borde de tierra firme
	var R0: float = tr["R0"]
	var R1: float = tr["R1"]
	_cara_abismo(st, R0, -22.0, -14.4, -1.0, true, nz)
	_cara_abismo(st, R0, 14.4, 22.0, -1.0, true, nz)
	_cara_abismo(st, R1, -22.0, -14.4, 1.0, true, nz)
	_cara_abismo(st, R1, 14.4, 22.0, 1.0, true, nz)
	for lado in [-1.0, 1.0]:
		var ls: float = 22.0 * lado
		_cara_abismo(st, ls, R0, float(tr["A0"]) + 8.0, lado, false, nz)
		_cara_abismo(st, ls, float(tr["A1"]) - 8.0, R1, lado, false, nz)
	_cara_abismo(st, float(tr["P0"]), -320.0, -14.4, 1.0, true, nz)
	_cara_abismo(st, float(tr["P0"]), 14.4, 320.0, 1.0, true, nz)
	_cara_abismo(st, float(tr["P1"]), -320.0, -14.4, -1.0, true, nz)
	_cara_abismo(st, float(tr["P1"]), 14.4, 320.0, -1.0, true, nz)
	pass


## Pared de roca del abismo, de la superficie (0,3) al fondo. frente=true: pared a avance fijo "fijo" que va de v0 a v1 de lateral,
## asomando hacia "hacia" (±1 en avance); si no, pared a lateral fijo que va de v0 a v1 de avance, asomando hacia ±lateral
func _cara_abismo(s: SurfaceTool, fijo: float, v0: float, v1: float, hacia: float, frente: bool, nz: FastNoiseLite) -> void:
	var cv := _cortes(v0, v1, 6.0, [], 0, 0.0)
	for i in cv.size() - 1:
		var yy := Tramos.ABISMO - 14.0
		while yy < 0.29:
			var y1 := minf(yy + (3.0 if yy > -15.0 else 15.0), 0.3)
			var vs: Array = []
			for pa in [[cv[i], yy], [cv[i + 1], yy], [cv[i + 1], y1], [cv[i], y1]]:
				var sale := 0.05
				var w := ruta.punto(fijo + hacia * sale, pa[0]) if frente else ruta.punto(pa[0], fijo + hacia * sale)
				var capa := 0.78 + 0.22 * sin(float(pa[1]) * 1.7 + nz.get_noise_2d(float(pa[0]) * 0.2, 3.0) * 3.0)
				vs.append([Vector3(w.x, pa[1], w.y), Color(0.6, 0.48, 0.36) * capa * (0.7 if pa[1] < -30.0 else 1.0)])
			var d := ruta.direccion(fijo if frente else cv[i])
			var fuera := Vector3(d.x, 0, d.y) * hacia if frente else Vector3(d.y, 0, -d.x) * hacia
			_quad_col(s, vs, fuera)
			yy = y1


## Luz horneada de las paredes de la cantera según la altura: el pie algo sucio, la zona de las lámparas clara, arriba en penumbra
func _luz_cantera(y: float) -> Color:
	var k := 0.46 + 0.36 * smoothstep(0.0, 3.5, y) - 0.44 * smoothstep(7.0, 21.0, y)
	return Color(k * 1.04, k, k * 0.9)


## Punto de un muro de la cantera: t a lo largo (0..1), y en metros, y separado d metros de la pared
func _punto_muro(pa: Vector2, pb: Vector2, oa: Vector2, ob: Vector2, t: float, y: float, alto: float, perp: Vector2, d: float) -> Vector3:
	var v := clampf(y / alto, -0.05, 1.0)
	var q := pa.lerp(pb, t) + oa.lerp(ob, t) * v + perp * d
	var w := ruta.punto(q.x, q.y)
	return Vector3(w.x, y, w.y)


## Muro de la cantera en rejilla (4 m de largo × 2,4 m de alto) con su luz horneada
func _muro_cantera(s: SurfaceTool, pa: Vector2, pb: Vector2, oa: Vector2, ob: Vector2, alto: float, tono: float) -> void:
	var largo := pa.distance_to(pb)
	var nu := maxi(1, int(largo / 4.0))
	var nv := 9
	for i in nu:
		var t0 := float(i) / nu
		var t1 := float(i + 1) / nu
		for j in nv:
			var y0 := lerpf(-0.2, alto, float(j) / nv)
			var y1 := lerpf(-0.2, alto, float(j + 1) / nv)
			var c0 := _luz_cantera(y0) * tono
			var c1 := _luz_cantera(y1) * tono
			_quad_col(s, [[_punto_muro(pa, pb, oa, ob, t0, y0, alto, Vector2.ZERO, 0.0), c0], [_punto_muro(pa, pb, oa, ob, t1, y0, alto, Vector2.ZERO, 0.0), c0],
				[_punto_muro(pa, pb, oa, ob, t1, y1, alto, Vector2.ZERO, 0.0), c1], [_punto_muro(pa, pb, oa, ob, t0, y1, alto, Vector2.ZERO, 0.0), c1]])


## Cuadrilátero con color por vértice: vs = [[pos, color] × 4]; si se da hacia dónde mira, calcula la normal (lo que recibe sol)
func _quad_col(s: SurfaceTool, vs: Array, fuera := Vector3.ZERO) -> void:
	# la normal hace falta siempre: el triplanar elige la proyección con ella
	var p0: Vector3 = vs[0][0]
	var p1: Vector3 = vs[1][0]
	var p3: Vector3 = vs[3][0]
	var n := (p1 - p0).cross(p3 - p0).normalized()
	if n == Vector3.ZERO:
		n = Vector3.UP
	var orden := [0, 2, 1, 0, 3, 2]
	if fuera != Vector3.ZERO and n.dot(fuera) < 0.0:
		n = -n
		orden = [0, 1, 2, 0, 2, 3]     # el giro de los vértices tiene que ir con la normal (si no, sale a oscuras)
	for k in orden:
		s.set_normal(n)
		s.set_color(vs[k][1])
		s.add_vertex(vs[k][0])


## Como _quad_col pero sin normal: para mallas que luego se suavizan con generate_normals (el giro va hacia "fuera")
func _quad_liso(s: SurfaceTool, vs: Array, fuera: Vector3) -> void:
	var p0: Vector3 = vs[0][0]
	var n := (Vector3(vs[1][0]) - p0).cross(Vector3(vs[3][0]) - p0)
	var orden := [0, 2, 1, 0, 3, 2] if n.dot(fuera) >= 0.0 else [0, 1, 2, 0, 2, 3]
	for k in orden:
		s.set_color(vs[k][1])
		s.add_vertex(vs[k][0])


## Cuadrilátero texturado de 0..1 (p0 abajo izq, p1 abajo der, p2 arriba der, p3 arriba izq)
func _quad_uv(s: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, col: Color) -> void:
	var n := (p1 - p0).cross(p3 - p0).normalized()
	for v in [[p0, Vector2(0, 1)], [p2, Vector2(1, 0)], [p1, Vector2(1, 1)], [p0, Vector2(0, 1)], [p3, Vector2(0, 0)], [p2, Vector2(1, 0)]]:
		s.set_normal(n)
		s.set_color(col)
		s.set_uv(v[1])
		s.add_vertex(v[0])


## Cortes regulares de v0 a v1 cada paso, más los bordes de los pozos (eje 0 = avance, 1 = lateral)
func _cortes(v0: float, v1: float, paso: float, pozos: Array, eje: int, h: float) -> Array:
	var n := maxi(1, int((v1 - v0) / paso))
	var c: Array = []
	for i in n + 1:
		c.append(lerpf(v0, v1, float(i) / n))
	for pz: Array in pozos:
		for d in [-h, h]:
			var x: float = float(pz[eje]) + d
			if x > v0 and x < v1:
				c.append(x)
	c.sort()
	return c


func _en_pozo(pozos: Array, a: float, l: float, h: float) -> bool:
	for pz: Array in pozos:
		if absf(a - float(pz[0])) < h and absf(l - float(pz[1])) < h:
			return true
	return false


## Relieve tallado en el frente de un pilar: pilastras con capitel y un guerrero con escudo y espada
func _relieve(s: SurfaceTool, af: float, out: float, l0: float, l1: float) -> void:
	var piedra := Color(0.92, 0.8, 0.62)
	var claro := Color(0.98, 0.88, 0.7)
	var caja := func(la: float, lb: float, y0: float, y1: float, d0: float, d1: float, col: Color) -> void:
		_caja_ruta(s, minf(af + out * d0, af + out * d1), maxf(af + out * d0, af + out * d1), la, lb, y0, y1, col)
	for lado in [0, 1]:
		var p0 := l0 + 0.25 if lado == 0 else l1 - 0.85
		caja.call(p0, p0 + 0.6, 0.3, 12.5, 0.0, 0.3, piedra)
		caja.call(p0 - 0.15, p0 + 0.75, 12.5, 13.2, 0.0, 0.45, claro)
		caja.call(p0 - 0.15, p0 + 0.75, 0.3, 0.9, 0.0, 0.45, piedra * 0.95)
		for k in 3:
			caja.call(p0 + 0.12 + k * 0.15, p0 + 0.2 + k * 0.15, 1.0, 12.4, 0.0, 0.33, piedra * 0.85)
	var lp0 := l0 + 1.15
	var lp1 := l1 - 1.15
	if lp1 - lp0 < 2.6:
		return
	caja.call(lp0, lp1, 2.3, 2.6, 0.0, 0.14, claro)
	caja.call(lp0, lp1, 11.0, 11.3, 0.0, 0.14, claro)
	caja.call(lp0, lp0 + 0.3, 2.3, 11.3, 0.0, 0.14, claro)
	caja.call(lp1 - 0.3, lp1, 2.3, 11.3, 0.0, 0.14, claro)
	caja.call(lp0 + 0.3, lp1 - 0.3, 2.6, 11.0, 0.0, 0.03, piedra * 0.78)
	var lc := (lp0 + lp1) * 0.5
	var fig := Color(0.95, 0.84, 0.66)
	caja.call(lc - 0.55, lc - 0.15, 3.0, 5.6, 0.03, 0.24, fig)
	caja.call(lc + 0.2, lc + 0.6, 3.0, 5.3, 0.03, 0.24, fig)
	caja.call(lc - 0.7, lc + 0.75, 5.3, 6.5, 0.03, 0.3, fig * 0.96)
	caja.call(lc - 0.6, lc + 0.62, 6.4, 8.3, 0.03, 0.32, fig)
	caja.call(lc - 0.14, lc + 0.14, 8.25, 8.6, 0.03, 0.26, fig)
	caja.call(lc - 0.32, lc + 0.32, 8.55, 9.35, 0.03, 0.3, fig)
	caja.call(lc - 0.45, lc + 0.3, 9.3, 9.6, 0.03, 0.28, fig * 1.03)
	caja.call(lc + 0.6, lc + 0.88, 7.5, 9.5, 0.03, 0.26, fig)
	caja.call(lc + 0.68, lc + 0.8, 9.5, 11.0, 0.03, 0.2, claro)
	caja.call(lc + 0.5, lc + 1.0, 9.45, 9.6, 0.03, 0.22, claro)
	var c0 := ruta.punto(af + out * 0.05, lc - 0.85)
	var c1 := ruta.punto(af + out * 0.4, lc - 0.85)
	ModeloCoche._tubo(s, Vector3(c0.x, 7.1, c0.y), Vector3(c1.x, 7.1, c1.y), 0.95, 0.9, fig * 0.98)
	var c2 := ruta.punto(af + out * 0.48, lc - 0.85)
	ModeloCoche._tubo(s, Vector3(c1.x, 7.1, c1.y), Vector3(c2.x, 7.1, c2.y), 0.25, 0.18, claro)


func _mat_sin_luz(nombre: String, metros: float) -> StandardMaterial3D:
	var k := "sinluz_%s_%.1f" % [nombre, metros]
	if _mats.has(k):
		return _mats[k]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = load("res://texturas/%s.png" % nombre)
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / metros
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mats[k] = m
	return m


func _mat_brillo(nombre: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = load("res://texturas/%s.png" % nombre)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## Parque eólico: aerogeneradores con el rotor girando (la carrera mueve los rotores y empuja con rachas)
func _construir_eolico(tr: Dictionary) -> void:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rotores: Array = []
	var blanco := Color(0.92, 0.93, 0.94)
	var malla_rotor: ArrayMesh = null
	for mo in tr["molinos"]:
		var q := ruta.punto(float(mo[0]), float(mo[1]))
		var esc: float = mo[3]
		var base := Vector3(q.x, altura(q.x, q.y) - 0.5, q.y)
		var alto := 38.0 * esc
		ModeloCoche._tubo(s, base, base + Vector3(0, alto, 0), 1.6 * esc, 0.9 * esc, blanco)
		var dir := Vector3(cos(float(tr["fase"])), 0, sin(float(tr["fase"])))
		ModeloCoche._caja_orientada(s, base + Vector3(0, alto + 0.9 * esc, 0), dir * 2.6 * esc, Vector3(0, 0.9 * esc, 0), dir.cross(Vector3.UP) * 0.9 * esc, blanco)
		if malla_rotor == null:
			var sr := SurfaceTool.new()
			sr.begin(Mesh.PRIMITIVE_TRIANGLES)
			ModeloCoche._tubo(sr, Vector3(0, 0, -0.4), Vector3(0, 0, 1.2), 0.7, 0.2, blanco)
			for k in 3:
				var ang := k * TAU / 3.0
				var d := Vector3(cos(ang), sin(ang), 0)
				var perp := Vector3(-d.y, d.x, 0)
				ModeloCoche._quad(sr, d * 0.5 + perp * 0.6, d * 0.5 - perp * 0.3, d * 16.0 - perp * 0.15, d * 16.0 + perp * 0.35, blanco, Vector3(0, 0, -3))
			malla_rotor = sr.commit()
			var mr := StandardMaterial3D.new()
			mr.vertex_color_use_as_albedo = true
			mr.cull_mode = BaseMaterial3D.CULL_DISABLED
			malla_rotor.surface_set_material(0, mr)
		var rot := MeshInstance3D.new()
		rot.mesh = malla_rotor
		add_child(rot)
		rot.position = base + Vector3(0, alto + 0.9 * esc, 0) + dir * 2.8 * esc
		rot.scale = Vector3.ONE * esc
		rot.look_at(rot.position + dir, Vector3.UP)
		rot.set_meta("giro", float(mo[2]))
		rotores.append(rot)
	var ml := StandardMaterial3D.new()
	ml.vertex_color_use_as_albedo = true
	_malla(s, ml)
	tr["rotores"] = rotores


## Tormenta de arena móvil: una columna de polvo gigante que cruza la ruta de lado a lado (la mueve la carrera)
func _construir_tormenta(tr: Dictionary) -> void:
	var p := GPUParticles3D.new()
	p.amount = 140 if not Datos.graficos_bajos else 70
	p.lifetime = 4.0
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-80, -10, -80), Vector3(160, 90, 160))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = float(tr["radio"]) * 0.8
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 60.0
	pm.initial_velocity_min = 3.0
	pm.initial_velocity_max = 9.0
	pm.gravity = Vector3(0, 1.5, 0)
	pm.scale_min = 10.0
	pm.scale_max = 22.0
	pm.orbit_velocity_min = 0.08
	pm.orbit_velocity_max = 0.18
	pm.color_ramp = Efectos._rampa(Color(0.75, 0.58, 0.38, 0.75), Color(0.7, 0.55, 0.38, 0.0))
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	q.material = Efectos._mat_billboard(Efectos.tex_suave())
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	# cuerpo de la tormenta: dos columnas de polvo translúcidas que se ven venir desde lejos
	var mats: Array = []
	for capa in [[1.0, 0.9, 80.0], [0.72, 1.0, 110.0], [0.45, 1.0, 120.0]]:
		var col := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = float(tr["radio"]) * float(capa[0]) * 0.75
		cm.bottom_radius = float(tr["radio"]) * float(capa[0])
		cm.height = capa[2]
		cm.radial_segments = 24
		cm.cap_top = false
		cm.cap_bottom = false
		var mc := StandardMaterial3D.new()
		mc.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mc.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mc.albedo_color = Color(1, 1, 1, capa[1])
		mc.albedo_texture = load("res://texturas/polvo.png")
		mc.uv1_scale = Vector3(2.0, 1.0, 1.0)
		mc.cull_mode = BaseMaterial3D.CULL_DISABLED
		mats.append(mc)
		mc.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		cm.material = mc
		col.mesh = cm
		col.position = Vector3(0, float(capa[2]) * 0.5 - 6.0, 0)
		col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.add_child(col)
	tr["polvo"] = p
	# en su sitio desde el principio: se quedaba en la salida hasta que arrancaba la carrera y lo tapaba todo de polvo
	var qt := ruta.punto(float(tr["ac"]), 0.0)
	p.position = Vector3(qt.x, 6.0, qt.y)
	tr["polvo_mats"] = mats


## Quitamiedos grandes en el borde del precipicio (los tramos con barrera chocan de verdad)
func _construir_quitamiedos(tr: Dictionary) -> void:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lado: float = tr["lado"]
	var acero := Color(0.62, 0.64, 0.66)
	for rg in tr["rails"]:
		var a := float(rg[0])
		while a < float(rg[1]):
			var a2 := minf(a + 4.0, float(rg[1]))
			var lr0 := tramos.centro_cornisa(tr, a) + lado * (float(tr["ancho"]) * 0.5 - 0.6)
			var lr1 := tramos.centro_cornisa(tr, a2) + lado * (float(tr["ancho"]) * 0.5 - 0.6)
			var q0 := ruta.punto(a, lr0)
			var q1 := ruta.punto(a2, lr1)
			var y0 := altura(q0.x, q0.y)
			var y1 := altura(q1.x, q1.y)
			# banda doble de chapa ondulada y franjas reflectantes
			for hb in [[0.55, 0.95], [1.05, 1.45]]:
				var A := Vector3(q0.x, y0 + hb[0], q0.y)
				var B := Vector3(q1.x, y1 + hb[0], q1.y)
				var C := Vector3(q1.x, y1 + hb[1], q1.y)
				var D := Vector3(q0.x, y0 + hb[1], q0.y)
				ModeloCoche._quad(s, A, B, C, D, acero, (A + C) * 0.5 + Vector3(0, 0, 0.01))
				ModeloCoche._quad(s, D, C, B, A, acero * 0.8, (A + C) * 0.5)
			# poste cada 4 m
			ModeloCoche.bloque(s, Vector3(q0.x, y0 + 0.8, q0.y), Vector3(0.2, 1.7, 0.2), Color(0.35, 0.35, 0.37))
			if int(a / 4.0) % 3 == 0:
				ModeloCoche.bloque(s, Vector3(q0.x, y0 + 1.25, q0.y), Vector3(0.24, 0.18, 0.24), Color(1.0, 0.75, 0.1))
			a = a2
	var m := s.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.metallic = 0.4
	mat.roughness = 0.5
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	add_child(mi)


## Polígono de fábricas viejas: calles asfaltadas, naves de chapa oxidada con tejados a dos aguas o en diente de sierra,
## ventanales, portones, carteles, contenedores, postes de luz, depósito de agua y chimeneas que humean
func _construir_fabricas(tr: Dictionary) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = int(float(tr["a0"])) * 31 + semilla
	var suelo := 0.25
	var sws: Array = [SurfaceTool.new(), SurfaceTool.new(), SurfaceTool.new()]   # chapa en 3 variantes
	var sw: SurfaceTool = sws[0]
	var sh := SurfaceTool.new()      # hormigón (zócalos, aceras, explanadas)
	var sa := SurfaceTool.new()      # asfalto
	var sl := SurfaceTool.new()      # liso (cristales, marcos, puertas, carteles, postes, tuberías, ladrillo)
	for st in [sws[0], sws[1], sws[2], sh, sa, sl]:
		await Datos.respira("fábricas")
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var f: float = tr["f"]
	var z0: float = float(tr["a0"]) + f * 0.6
	var z1: float = float(tr["a1"]) - f * 0.6
	# ---- suelo: calles, líneas, bordillos, aceras y explanadas de hormigón
	var a := z0
	var calles: Array = tr["calles"]
	var cruces: Array = tr["cruces"]
	while a < z1:
		await Datos.respira("fábricas")
		var b := minf(a + 6.0, z1)
		var en_cruce := false
		for cr in cruces:
			await Datos.respira("fábricas")
			if b > float(cr[0]) and a < float(cr[1]):
				en_cruce = true
		var piezas: Array = [[-10.5, 10.5, sa, suelo + 0.06, Color(0.55, 0.55, 0.56)], [10.8, 13.5, sh, suelo + 0.2, Color(0.82, 0.8, 0.77)],
				[-13.5, -10.8, sh, suelo + 0.2, Color(0.82, 0.8, 0.77)], [13.5, 140.0, sh, suelo + 0.05, Color(0.7, 0.68, 0.64)],
				[-140.0, -13.5, sh, suelo + 0.05, Color(0.7, 0.68, 0.64)]]
		for cl in calles.slice(1):
			await Datos.respira("fábricas")
			piezas.append([cl[0], cl[1], sa, suelo + 0.08, Color(0.52, 0.52, 0.53)])
		if en_cruce:
			piezas.append([-138.0, -10.5, sa, suelo + 0.09, Color(0.5, 0.5, 0.51)])
			piezas.append([10.5, 138.0, sa, suelo + 0.09, Color(0.5, 0.5, 0.51)])
		for tramo in piezas:
			await Datos.respira("fábricas")
			var qa := ruta.punto(a, tramo[0])
			var qb := ruta.punto(a, tramo[1])
			var qc := ruta.punto(b, tramo[1])
			var qd := ruta.punto(b, tramo[0])
			var y: float = tramo[3]
			ModeloCoche._quad(tramo[2], Vector3(qa.x, y, qa.y), Vector3(qb.x, y, qb.y), Vector3(qc.x, y, qc.y), Vector3(qd.x, y, qd.y), tramo[4], Vector3(qa.x, y - 5.0, qa.y))
		# bordillos
		for lado in [-1.0, 1.0]:
			await Datos.respira("fábricas")
			_caja_ruta(sh, a, b, lado * 10.5, lado * 10.8, suelo, suelo + 0.2, Color(0.9, 0.88, 0.85))
		# línea discontinua en el centro y continuas a los lados
		for ll in [[-0.12, 0.12, 0.5], [-9.9, -9.7, 1.0], [9.7, 9.9, 1.0]]:
			await Datos.respira("fábricas")
			var lb := a + 6.0 * float(ll[2])
			var qa2 := ruta.punto(a, ll[0])
			var qb2 := ruta.punto(a, ll[1])
			var qc2 := ruta.punto(minf(lb, b), ll[1])
			var qd2 := ruta.punto(minf(lb, b), ll[0])
			var y2 := suelo + 0.08
			ModeloCoche._quad(sl, Vector3(qa2.x, y2, qa2.y), Vector3(qb2.x, y2, qb2.y), Vector3(qc2.x, y2, qc2.y), Vector3(qd2.x, y2, qd2.y),
				Color(0.85, 0.82, 0.7) if ll[2] < 1.0 else Color(0.85, 0.75, 0.3), Vector3(qa2.x, y2 - 5.0, qa2.y))
		a = b
	# ---- naves
	var tintes := [Color(1.0, 0.82, 0.7), Color(0.75, 0.85, 0.95), Color(0.8, 0.9, 0.78), Color(0.95, 0.95, 0.95), Color(1.0, 0.7, 0.55), Color(0.9, 0.86, 0.75)]
	var humos := 0
	for nv: Dictionary in tr["naves"]:
		await Datos.respira("fábricas")
		var a0: float = float(nv["a"]) - float(nv["la"]) * 0.5
		var a1: float = float(nv["a"]) + float(nv["la"]) * 0.5
		var l0: float = float(nv["l"]) - float(nv["an"]) * 0.5
		var l1: float = float(nv["l"]) + float(nv["an"]) * 0.5
		var alto: float = nv["alto"]
		var tinte: Color = tintes[int(float(nv["tono"]) * 997.0) % tintes.size()]
		var cruza: bool = nv["cruza"]
		sw = sws[int(float(nv["tono"]) * 7919.0) % 3]
		var calle := l0 if float(nv["l"]) > 0.0 else l1          # pared que da a la calle
		var hacia_calle := -1.0 if float(nv["l"]) > 0.0 else 1.0
		var mejor_d := INF
		for cl in tr["calles"]:
			await Datos.respira("fábricas")
			for borde in [float(cl[0]), float(cl[1])]:
				if absf(borde - l0) < mejor_d:
					mejor_d = absf(borde - l0)
					calle = l0
					hacia_calle = -1.0
				if absf(borde - l1) < mejor_d:
					mejor_d = absf(borde - l1)
					calle = l1
					hacia_calle = 1.0
		if cruza:
			_caja_ruta(sh, a0, a1, l0, -11.0, suelo - 0.3, suelo + 1.2, Color(0.8, 0.78, 0.74))
			_caja_ruta(sh, a0, a1, 11.0, l1, suelo - 0.3, suelo + 1.2, Color(0.8, 0.78, 0.74))
			_paredes_nave(sw, r, a0, a1, l0, -11.0, suelo + 1.2, suelo + alto, tinte, (l0 - 11.0) * 0.5)
			_paredes_nave(sw, r, a0, a1, 11.0, l1, suelo + 1.2, suelo + alto, tinte, (l1 + 11.0) * 0.5)
			for ab in [a0, a1 - 0.4]:
				_caja_ruta(sw, ab, ab + 0.4, -11.0, 11.0, suelo + 7.0, suelo + alto, tinte * 0.95)
				# marco amarillo y negro del portón por el que se pasa
				_caja_ruta(sl, ab - 0.05, ab + 0.45, -11.0, 11.0, suelo + 6.6, suelo + 7.0, Color(0.95, 0.75, 0.1))
			# lámparas colgadas dentro
			for k in 2:
				var ql := ruta.punto(lerpf(a0, a1, 0.33 + k * 0.34), 0.0)
				ModeloCoche._tubo(sl, Vector3(ql.x, suelo + alto - 0.2, ql.y), Vector3(ql.x, suelo + alto - 1.6, ql.y), 0.05, 0.05, Color(0.2, 0.2, 0.2))
				ModeloCoche._tubo(sl, Vector3(ql.x, suelo + alto - 1.6, ql.y), Vector3(ql.x, suelo + alto - 2.0, ql.y), 0.2, 0.7, Color(0.3, 0.32, 0.3))
				ModeloCoche._tubo(sl, Vector3(ql.x, suelo + alto - 2.0, ql.y), Vector3(ql.x, suelo + alto - 2.05, ql.y), 0.5, 0.5, Color(1.0, 0.95, 0.7))
		else:
			_caja_ruta(sh, a0 - 0.05, a1 + 0.05, l0 - 0.05, l1 + 0.05, suelo - 0.3, suelo + 1.2, Color(0.8, 0.78, 0.74))
			_paredes_nave(sw, r, a0, a1, l0, l1, suelo + 1.2, suelo + alto, tinte, float(nv["l"]))
			# escalera de incendios pegada a la pared: tramos con peldaños, zancas, rellanos y barandillas
			if alto > 16.0 and r.randf() < 0.6:
				var ae0 := a0 + r.randf_range(3.0, maxf(3.5, float(nv["la"]) - 10.0))
				_escalera_incendios(sl, ae0, calle, hacia_calle, suelo, alto)
			# ventanales con marco (algunos rotos) en las dos paredes largas
			for lw in [l0 - 0.06, l1 + 0.06]:
				var fv := a0 + 1.5
				while fv < a1 - 3.0:
					var qv := ruta.punto(fv, lw)
					var qw := ruta.punto(fv + 2.4, lw)
					var yv := suelo + alto - 3.2
					var cen_v := ruta.punto(fv + 1.2, float(nv["l"]))
					var centro_v := Vector3(cen_v.x, yv, cen_v.y)
					ModeloCoche._quad(sl, Vector3(qv.x, yv - 0.12, qv.y), Vector3(qw.x, yv - 0.12, qw.y), Vector3(qw.x, yv + 1.72, qw.y), Vector3(qv.x, yv + 1.72, qv.y), Color(0.75, 0.74, 0.7), centro_v)
					var roto := r.randf() < 0.3
					var cv := Color(0.05, 0.06, 0.07) if roto else Color(0.3, 0.38, 0.4).lerp(Color(0.5, 0.55, 0.5), r.randf())
					var qv2 := ruta.punto(fv + 0.12, lw + 0.02 * signf(lw - float(nv["l"])))
					var qw2 := ruta.punto(fv + 2.28, lw + 0.02 * signf(lw - float(nv["l"])))
					ModeloCoche._quad(sl, Vector3(qv2.x, yv, qv2.y), Vector3(qw2.x, yv, qw2.y), Vector3(qw2.x, yv + 1.6, qw2.y), Vector3(qv2.x, yv + 1.6, qv2.y), cv, centro_v)
					fv += 3.2
			# portón enrollable con su rampa, en la pared que da a la calle
			var am := float(nv["a"]) + r.randf_range(-float(nv["la"]) * 0.2, float(nv["la"]) * 0.2)
			var lp := calle - hacia_calle * -0.08
			var cen_p := ruta.punto(am, float(nv["l"]))
			for k in 10:
				var y0 := suelo + 0.4 + k * 0.45
				var qp := ruta.punto(am - 2.6, lp)
				var qq := ruta.punto(am + 2.6, lp)
				ModeloCoche._quad(sl, Vector3(qp.x, y0, qp.y), Vector3(qq.x, y0, qq.y), Vector3(qq.x, y0 + 0.42, qq.y), Vector3(qp.x, y0 + 0.42, qp.y),
					Color(0.48, 0.5, 0.5) * (0.85 + 0.15 * (k % 2)), Vector3(cen_p.x, y0, cen_p.y))
			_caja_ruta(sh, am - 3.0, am + 3.0, calle + hacia_calle * 0.0, calle + hacia_calle * 2.5, suelo, suelo + 0.4, Color(0.78, 0.76, 0.72))
			# cartel descolorido
			if r.randf() < 0.55:
				var ac := float(nv["a"]) + r.randf_range(-float(nv["la"]) * 0.15, float(nv["la"]) * 0.15)
				var cc: Color = [Color(0.65, 0.18, 0.12), Color(0.15, 0.3, 0.55), Color(0.2, 0.45, 0.25), Color(0.8, 0.6, 0.15)][r.randi() % 4]
				var qs := ruta.punto(ac - 4.0, calle + hacia_calle * 0.15)
				var qt := ruta.punto(ac + 4.0, calle + hacia_calle * 0.15)
				var ys := suelo + alto - 1.0
				var cen_s := ruta.punto(ac, float(nv["l"]))
				ModeloCoche._quad(sl, Vector3(qs.x, ys - 1.1, qs.y), Vector3(qt.x, ys - 1.1, qt.y), Vector3(qt.x, ys + 0.6, qt.y), Vector3(qs.x, ys + 0.6, qs.y), cc, Vector3(cen_s.x, ys, cen_s.y))
				var qs2 := ruta.punto(ac - 3.4, calle + hacia_calle * 0.18)
				var qt2 := ruta.punto(ac + 3.4, calle + hacia_calle * 0.18)
				ModeloCoche._quad(sl, Vector3(qs2.x, ys - 0.45, qs2.y), Vector3(qt2.x, ys - 0.45, qt2.y), Vector3(qt2.x, ys - 0.05, qt2.y), Vector3(qs2.x, ys - 0.05, qs2.y), Color(0.9, 0.88, 0.8), Vector3(cen_s.x, ys, cen_s.y))
			# bajantes en las esquinas
			for ab2 in [a0 + 0.2, a1 - 0.2]:
				for lb2 in [l0 - 0.15, l1 + 0.15]:
					var qd := ruta.punto(ab2, lb2)
					ModeloCoche._tubo(sl, Vector3(qd.x, suelo, qd.y), Vector3(qd.x, suelo + alto, qd.y), 0.09, 0.09, Color(0.45, 0.42, 0.38))
		# ---- tejado: a dos aguas o en diente de sierra (con lucernarios)
		var am2 := (l0 + l1) * 0.5
		var techo_t := Color(0.7, 0.68, 0.66).lerp(tinte, 0.35)
		if not cruza and float(nv["an"]) > 18.0 and r.randf() < 0.45:
			var ad := a0
			while ad < a1 - 0.5:
				var ae := minf(ad + 6.0, a1)
				var qa3 := ruta.punto(ad, l0)
				var qb3 := ruta.punto(ad, l1)
				var qc3 := ruta.punto(ae, l1)
				var qd3 := ruta.punto(ae, l0)
				var yb := suelo + alto
				var yt := suelo + alto + 3.0
				ModeloCoche._quad(sw, Vector3(qa3.x, yb, qa3.y), Vector3(qb3.x, yb, qb3.y), Vector3(qc3.x, yt, qc3.y), Vector3(qd3.x, yt, qd3.y), techo_t, Vector3(qa3.x, yb - 20.0, qa3.y))
				ModeloCoche._quad(sl, Vector3(qd3.x, yt, qd3.y), Vector3(qc3.x, yt, qc3.y), Vector3(qc3.x, yb, qc3.y), Vector3(qd3.x, yb, qd3.y), Color(0.42, 0.5, 0.52), Vector3(qa3.x, yb, qa3.y))
				for lx in [l0, l1]:
					var qe := ruta.punto(ad, lx)
					var qf := ruta.punto(ae, lx)
					ModeloCoche._tri(sw, Vector3(qe.x, yb, qe.y), Vector3(qf.x, yb, qf.y), Vector3(qf.x, yt, qf.y), tinte * 0.9, Vector3(ruta.punto(ad, am2).x, yb, ruta.punto(ad, am2).y))
				ad = ae
		else:
			var cum := alto + minf(float(nv["an"]), 30.0) * 0.22
			var pasos := maxi(1, int((a1 - a0) / 4.0))
			var da := (a1 - a0 + 1.2) / pasos
			for i in pasos:
				var b0 := a0 - 0.6 + i * da
				var b1 := b0 + da
				var e0 := ruta.punto(b0, l0 - 0.8)
				var e1 := ruta.punto(b1, l0 - 0.8)
				var c0 := ruta.punto(b0, am2)
				var c1 := ruta.punto(b1, am2)
				var f0 := ruta.punto(b0, l1 + 0.8)
				var f1 := ruta.punto(b1, l1 + 0.8)
				var ye := suelo + alto - 0.2
				var yc := suelo + cum
				ModeloCoche._quad(sw, Vector3(e0.x, ye, e0.y), Vector3(e1.x, ye, e1.y), Vector3(c1.x, yc, c1.y), Vector3(c0.x, yc, c0.y), techo_t, Vector3(c0.x, yc - 30.0, c0.y))
				ModeloCoche._quad(sw, Vector3(c0.x, yc, c0.y), Vector3(c1.x, yc, c1.y), Vector3(f1.x, ye, f1.y), Vector3(f0.x, ye, f0.y), techo_t * 0.9, Vector3(c0.x, yc - 30.0, c0.y))
				# lucernario: franja translúcida en una de las aguas
				if i % 2 == 0:
					var m0 := e0.lerp(c0, 0.35)
					var m1 := e1.lerp(c1, 0.35)
					var n0 := e0.lerp(c0, 0.6)
					var n1 := e1.lerp(c1, 0.6)
					var y_m := lerpf(ye, yc, 0.35) + 0.04
					var y_n := lerpf(ye, yc, 0.6) + 0.04
					ModeloCoche._quad(sl, Vector3(m0.x, y_m, m0.y), Vector3(m1.x, y_m, m1.y), Vector3(n1.x, y_n, n1.y), Vector3(n0.x, y_n, n0.y), Color(0.75, 0.8, 0.78), Vector3(c0.x, yc - 30.0, c0.y))
			# caballete
			_caja_ruta(sl, a0 - 0.6, a1 + 0.6, am2 - 0.25, am2 + 0.25, suelo + cum - 0.1, suelo + cum + 0.15, Color(0.35, 0.33, 0.3))
			for ab in [a0, a1]:
				var g0 := ruta.punto(ab, l0)
				var g1 := ruta.punto(ab, l1)
				var gc := ruta.punto(ab, am2)
				var fuera := ruta.punto(ab + (1.0 if ab == a1 else -1.0), am2)
				ModeloCoche._tri(sw, Vector3(g0.x, suelo + alto, g0.y), Vector3(g1.x, suelo + alto, g1.y), Vector3(gc.x, suelo + cum, gc.y), tinte * 0.92, Vector3(fuera.x, suelo + alto, fuera.y) * 0.0 + Vector3(ruta.punto(ab - (1.0 if ab == a1 else -1.0), am2).x, suelo + alto, ruta.punto(ab - (1.0 if ab == a1 else -1.0), am2).y))
			# extractores en el tejado
			for k in r.randi_range(0, 3):
				var qx := ruta.punto(lerpf(a0 + 2.0, a1 - 2.0, r.randf()), am2)
				ModeloCoche._tubo(sl, Vector3(qx.x, suelo + cum - 0.5, qx.y), Vector3(qx.x, suelo + cum + 1.0, qx.y), 0.45, 0.45, Color(0.6, 0.6, 0.62))
				ModeloCoche._tubo(sl, Vector3(qx.x, suelo + cum + 1.0, qx.y), Vector3(qx.x, suelo + cum + 1.4, qx.y), 0.65, 0.1, Color(0.5, 0.5, 0.52))
		# ---- chimenea de ladrillo que humea
		if bool(nv["chimenea"]) and not cruza:
			var qc := ruta.punto(float(nv["a"]) + float(nv["la"]) * 0.3, float(nv["l"]) + (l1 - l0) * 0.25)
			var hc := alto + r.randf_range(18.0, 34.0)
			ModeloCoche._tubo(sl, Vector3(qc.x, suelo, qc.y), Vector3(qc.x, suelo + hc, qc.y), 1.7, 1.1, Color(0.55, 0.27, 0.18))
			for k in 4:
				var yk := suelo + hc * (0.3 + k * 0.2)
				ModeloCoche._tubo(sl, Vector3(qc.x, yk, qc.y), Vector3(qc.x, yk + 0.45, qc.y), 1.65 - k * 0.12, 1.6 - k * 0.12, Color(0.32, 0.16, 0.1))
			ModeloCoche._tubo(sl, Vector3(qc.x, suelo + hc, qc.y), Vector3(qc.x, suelo + hc + 0.6, qc.y), 1.3, 1.3, Color(0.2, 0.12, 0.08))
			if humos < (5 if Datos.graficos_bajos else 10):
				var hm := Efectos.humo(30)
				hm.position = Vector3(qc.x, suelo + hc + 1.0, qc.y)
				hm.emitting = true
				hm.amount_ratio = 0.6
				add_child(hm)
				humos += 1
	# ---- contenedores apilados en las explanadas
	var a5 := z0 + 10.0
	while a5 < z1 - 10.0:
		await Datos.respira("fábricas")
		var lado := 1.0 if r.randf() < 0.5 else -1.0
		var lcn := lado * r.randf_range(15.0, 30.0)
		if tramos.nave_en(tr, a5, lcn).is_empty() and tramos.nave_en(tr, a5 + 6.0, lcn).is_empty():
			var col_cont: Color = [Color(0.8, 0.3, 0.2), Color(0.25, 0.45, 0.75), Color(0.3, 0.6, 0.35), Color(0.9, 0.6, 0.2), Color(0.7, 0.7, 0.72)][r.randi() % 5]
			var pisos := r.randi_range(1, 3)
			for k in pisos:
				var col_k: Color = col_cont if k == 0 else [Color(0.8, 0.3, 0.2), Color(0.25, 0.45, 0.75), Color(0.3, 0.6, 0.35), Color(0.9, 0.6, 0.2)][r.randi() % 4]
				_caja_ruta(sw, a5, a5 + 6.1, lcn - 1.22, lcn + 1.22, suelo + k * 2.6, suelo + k * 2.6 + 2.55, col_k)
		a5 += r.randf_range(12.0, 26.0)
	# ---- postes de la luz con cables, a los dos lados de la calle
	var postes := {-1.0: [], 1.0: []}
	var a6 := z0 + 5.0
	while a6 < z1:
		await Datos.respira("fábricas")
		for lado in [-1.0, 1.0]:
			await Datos.respira("fábricas")
			var qp2 := ruta.punto(a6, lado * 12.6)
			var top := Vector3(qp2.x, suelo + 9.0, qp2.y)
			ModeloCoche._tubo(sl, Vector3(qp2.x, suelo, qp2.y), top, 0.16, 0.12, Color(0.36, 0.27, 0.18))
			var qx2 := ruta.punto(a6, lado * 13.6)
			var qy2 := ruta.punto(a6, lado * 11.6)
			ModeloCoche._tubo(sl, Vector3(qy2.x, suelo + 8.6, qy2.y), Vector3(qx2.x, suelo + 8.6, qx2.y), 0.07, 0.07, Color(0.3, 0.24, 0.16))
			# farola hacia la calle
			var qf2 := ruta.punto(a6, lado * 10.8)
			ModeloCoche._tubo(sl, Vector3(qp2.x, suelo + 7.6, qp2.y), Vector3(qf2.x, suelo + 7.9, qf2.y), 0.05, 0.05, Color(0.3, 0.3, 0.3))
			ModeloCoche.bloque(sl, Vector3(qf2.x, suelo + 7.85, qf2.y), Vector3(0.5, 0.15, 0.5), Color(0.9, 0.85, 0.6))
			if not (postes[lado] as Array).is_empty():
				var ant: Vector3 = postes[lado][-1]
				for dy in [-0.4, 0.0]:
					var p_a := ant + Vector3(0, dy - 0.2, 0)
					var p_b := top + Vector3(0, dy - 0.2, 0)
					var med := (p_a + p_b) * 0.5 - Vector3(0, 0.8, 0)
					ModeloCoche._tubo(sl, p_a, med, 0.025, 0.025, Color(0.1, 0.1, 0.1))
					ModeloCoche._tubo(sl, med, p_b, 0.025, 0.025, Color(0.1, 0.1, 0.1))
			postes[lado].append(top)
		a6 += 30.0
	# ---- puentes de tuberías que cruzan las calles (entre naves), a 7-9 m de altura
	var a7 := z0 + 30.0
	while a7 < z1 - 30.0:
		await Datos.respira("fábricas")
		var cl7: Array = calles[r.randi() % calles.size()]
		var lc0: float = float(cl7[0]) - 2.0
		var lc1: float = float(cl7[1]) + 2.0
		var y7 := suelo + r.randf_range(7.0, 9.0)
		var colp: Color = [Color(0.7, 0.62, 0.2), Color(0.55, 0.56, 0.58), Color(0.6, 0.3, 0.15)][r.randi() % 3]
		for k in 3:
			await Datos.respira("fábricas")
			var qa7 := ruta.punto(a7 + k * 0.55, lc0)
			var qb7 := ruta.punto(a7 + k * 0.55, lc1)
			ModeloCoche._tubo(sl, Vector3(qa7.x, y7 + (k % 2) * 0.3, qa7.y), Vector3(qb7.x, y7 + (k % 2) * 0.3, qb7.y), 0.22 - k * 0.04, 0.22 - k * 0.04, colp * (1.0 - k * 0.1))
		for lp in [lc0, lc1]:
			await Datos.respira("fábricas")
			var qp7 := ruta.punto(a7 + 0.55, lp)
			ModeloCoche._tubo(sl, Vector3(qp7.x, suelo, qp7.y), Vector3(qp7.x, y7 + 0.4, qp7.y), 0.18, 0.18, Color(0.4, 0.4, 0.42))
			_caja_ruta(sl, a7 - 0.4, a7 + 1.5, lp - 0.4, lp + 0.4, y7 - 0.3, y7 - 0.15, Color(0.35, 0.35, 0.37))
		a7 += r.randf_range(60.0, 110.0)
	# ---- depósito de agua sobre patas
	var at := lerpf(z0, z1, r.randf_range(0.3, 0.7))
	var lt := (1.0 if r.randf() < 0.5 else -1.0) * r.randf_range(18.0, 26.0)
	if tramos.nave_en(tr, at, lt).is_empty():
		var qt3 := ruta.punto(at, lt)
		var base_t := Vector3(qt3.x, suelo, qt3.y)
		for k in 4:
			await Datos.respira("fábricas")
			var ang := k * TAU / 4.0 + 0.6
			var pie := base_t + Vector3(cos(ang), 0, sin(ang)) * 3.2
			ModeloCoche._tubo(sl, pie, base_t + Vector3(cos(ang), 0, sin(ang)) * 2.2 + Vector3(0, 16.0, 0), 0.22, 0.18, Color(0.35, 0.3, 0.26))
		ModeloCoche._tubo(sw, base_t + Vector3(0, 16.0, 0), base_t + Vector3(0, 21.0, 0), 3.0, 3.0, Color(0.85, 0.8, 0.75))
		ModeloCoche._tubo(sw, base_t + Vector3(0, 21.0, 0), base_t + Vector3(0, 23.0, 0), 3.0, 0.2, Color(0.7, 0.62, 0.55))
	# ---- bidones y palés en las aceras
	var a3 := z0 + 6.0
	while a3 < z1 - 6.0:
		await Datos.respira("fábricas")
		var lado3 := 1.0 if r.randf() < 0.5 else -1.0
		var q3 := ruta.punto(a3, lado3 * r.randf_range(11.8, 13.0))
		if r.randf() < 0.5:
			for k in r.randi_range(2, 5):
				var qk := ruta.punto(a3 + k * 0.7, lado3 * 12.4)
				ModeloCoche._tubo(sl, Vector3(qk.x, suelo + 0.2, qk.y), Vector3(qk.x, suelo + 1.15, qk.y), 0.3, 0.3,
					[Color(0.15, 0.3, 0.55), Color(0.6, 0.15, 0.1), Color(0.3, 0.35, 0.2)][r.randi() % 3])
		else:
			ModeloCoche.bloque(sl, Vector3(q3.x, suelo + 0.45, q3.y), Vector3(1.2, 0.5, 1.0), Color(0.55, 0.42, 0.25))
		a3 += r.randf_range(8.0, 18.0)
	_malla(sws[0], _mat_tex("chapa", 8.0, 0.6, 0.3, 0.0))
	_malla(sws[1], _mat_tex("chapa", 6.5, 0.6, 0.3, 0.43))
	_malla(sws[2], _mat_tex("chapa", 9.5, 0.6, 0.3, 0.71))
	_malla(sh, _mat_tex("hormigon", 12.0), false)
	_malla(sa, _mat_tex("asfalto", 8.0), false)
	var ml := StandardMaterial3D.new()
	ml.vertex_color_use_as_albedo = true
	ml.roughness = 0.6
	ml.cull_mode = BaseMaterial3D.CULL_DISABLED
	_malla(sl, ml)


## Zona de saltos: agujas y crestas verticales de roca en los bordes, de decorado
func _construir_agujas(tr: Dictionary) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = int(float(tr["a0"])) * 7 + semilla
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a := float(tr["a0"]) + 40.0
	while a < float(tr["a1"]) - 40.0:
		for lado in [-1.0, 1.0]:
			if r.randf() < 0.8:
				var l: float = lado * r.randf_range(56.0, 95.0)
				var q := ruta.punto(a + r.randf_range(-6.0, 6.0), l)
				var alto := r.randf_range(10.0, 34.0)
				var y := altura(q.x, q.y) - 0.5
				var w := r.randf_range(3.0, 6.5)
				var x := q.x
				var z := q.y
				var base := Color(0.62, 0.43, 0.28) * r.randf_range(0.85, 1.1)
				var nt := 3 + int(alto / 5.0)
				for i in nt:
					var h := alto / nt
					ModeloCoche.bloque(s, Vector3(x, y + h * 0.5, z), Vector3(w, h, w * r.randf_range(0.7, 1.3)), base * (0.85 + 0.25 * (i % 2)), w * 0.06, w * 0.06, w * 0.08)
					y += h * 0.97
					w *= r.randf_range(0.78, 0.92)
					x += r.randf_range(-0.4, 0.4)
					z += r.randf_range(-0.4, 0.4)
		a += r.randf_range(18.0, 34.0)
	var m := s.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	m.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	add_child(mi)


func _aguja(s: SurfaceTool, r: RandomNumberGenerator, tr: Dictionary, la: float, d: float, alto: float) -> void:
	var q := ruta.punto(float(tr["ac"]) + la * float(tr["sesgo"]) + d, la)
	var y := altura(q.x, q.y) - 0.5
	var base := Color(0.62, 0.4, 0.26) * r.randf_range(0.85, 1.1)
	var w := r.randf_range(2.2, 3.6) * (0.7 + alto / 20.0)
	var tramos_n := 3 + int(alto / 4.0)
	var x := q.x
	var z := q.y
	for i in tramos_n:
		var h := alto / tramos_n
		var col := base * (0.85 + 0.25 * (i % 2)) * (1.0 + 0.04 * i)
		ModeloCoche.bloque(s, Vector3(x, y + h * 0.5, z), Vector3(w, h, w * r.randf_range(0.8, 1.2)), col, w * 0.08, w * 0.08, w * 0.1)
		y += h * 0.97
		w *= r.randf_range(0.72, 0.88)
		x += r.randf_range(-0.25, 0.25)
		z += r.randf_range(-0.25, 0.25)
