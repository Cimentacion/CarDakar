extends RefCounted
## Gruta de cristal: una montaña con dos bocas y por dentro vestíbulo, sala de los gigantes con lagos, puente entre cascadas,
## geoda de amatista con el cristal madre, bosque de setas y salida por una cortina de agua.
## El modelado, la luz y el plano van hechos de antemano (pruebas/gruta/*.py → modelos/gruta_*.res).
## Coordenadas propias: z = metros desde la boca, x = lateral (+ izquierda). La ruta va recta en todo el bioma.

const ANTES := 90.0             # metros de llano antes de la boca
const LARGO := 1010.0
const RX := 80                  # la rejilla del plano: x −80…80, z −40…940, cada metro
const RZ0 := -40
const NZ := 981
const NX := 161
const Z_BOCA := 830.0
const PARTES := ["ext", "in"]
const Z_TAPON := 444.0

static var _mats := {}
static var _menudas: Array = []          # las pequeñas (gráficos bajos), que lee otro núcleo
static var _pedidas := {}
static var _sd := PackedByteArray()
static var _suelo := PackedFloat32Array()
static var _monte := PackedFloat32Array()
static var _eje := PackedFloat32Array()
static var _ancho := PackedFloat32Array()
static var _foso := PackedFloat32Array()
static var _medio := PackedFloat32Array()
static var _alto := PackedFloat32Array()
static var _carriles: Array = []


static func _plano() -> void:
	var r: Resource = load("res://modelos/gruta_plano.res")
	_suelo = r.get_meta("suelo")
	_monte = r.get_meta("monte")
	_carriles = r.get_meta("carriles")
	_eje = r.get_meta("eje")
	_ancho = r.get_meta("ancho")
	_foso = r.get_meta("foso")
	_medio = r.get_meta("medio")
	_alto = r.get_meta("alto")
	_sd = r.get_meta("sd")


static func preparar(tr: Dictionary, ruta: Ruta) -> void:
	if _sd.is_empty():
		_plano()
	tr["M"] = float(tr["a0"]) + ANTES
	tr["o"] = ruta.punto(tr["M"], 0.0)
	tr["rumbo"] = ruta.rumbo(tr["M"])


# ------------------------------------------------------------------ forma del suelo

static func _de(a: PackedFloat32Array, z: float) -> float:
	var f := clampf(z - RZ0, 0.0, NZ - 1.001)
	var i := int(f)
	return lerpf(a[i], a[i + 1], f - i)


static func suelo(z: float) -> float:
	return _de(_suelo, z)


static func monte(x: float, z: float) -> float:
	var fx := clampf((x + 240.0) / 8.0, 0.0, 59.999)
	var fz := clampf((z + 40.0) / 8.0, 0.0, 114.999)
	var i := int(fx)
	var j := int(fz)
	fx -= i
	fz -= j
	var k := j * 61 + i
	return lerpf(lerpf(_monte[k], _monte[k + 1], fx), lerpf(_monte[k + 61], _monte[k + 62], fx), fz)


## Altura del terreno en (x, z) partiendo de la del desierto h. Por el camino coincide con el suelo modelado
static func altura(z: float, x: float, h: float) -> float:
	var al := absf(x)
	if z <= -2.0:
		return lerpf(h, suelo(z), smoothstep(-ANTES, -45.0, z) * (1.0 - smoothstep(120.0, 200.0, al)))
	if z >= Z_BOCA + 4.0:
		return lerpf(suelo(z), h, maxf(smoothstep(Z_BOCA + 40.0, LARGO - ANTES, z), smoothstep(120.0, 200.0, al)))
	# bajo la montaña: el camino, el foso de los lados y, más allá de la pared de roca, la montaña
	var b := suelo(z)
	var fuera := absf(x - _de(_eje, z)) - _de(_ancho, z)
	b -= (_de(_foso, z) + 3.0) * smoothstep(0.3, 5.0, fuera)
	var w := maxf(_de(_medio, z) + 9.0, 26.0)
	return lerpf(b, lerpf(h, monte(x, z), 1.0 - smoothstep(200.0, 238.0, al)), smoothstep(w, w + 12.0, al))


## Hasta qué altura se puede volar bajo techo (metros sobre el suelo)
static func techo(z: float) -> float:
	if z < 0.0 or z > Z_BOCA:
		return 999.0
	return maxf(10.5, _de(_alto, z) * 0.62)


static func bajo_techo(z: float, x: float) -> bool:
	return z > 5.0 and z < Z_BOCA - 5.0 and absf(x) < 85.0


## Color de la luz que da en los coches en cada parte de la gruta
static func luz(z: float) -> Color:
	var cs := [[0.0, Color(0.85, 0.88, 1.0)], [70.0, Color(0.42, 0.66, 1.0)], [150.0, Color(0.55, 0.62, 1.0)], [340.0, Color(0.50, 0.70, 1.0)],
		[395.0, Color(0.42, 0.88, 0.95)], [460.0, Color(0.78, 0.50, 1.0)], [528.0, Color(1.0, 0.55, 0.92)], [600.0, Color(0.75, 0.52, 1.0)],
		[660.0, Color(0.50, 0.90, 0.95)], [690.0, Color(0.95, 0.98, 0.85)], [750.0, Color(0.50, 0.80, 0.95)], [Z_BOCA, Color(0.9, 0.95, 1.0)]]
	for i in range(1, cs.size()):
		if z < float(cs[i][0]):
			return (cs[i - 1][1] as Color).lerp(cs[i][1], clampf(inverse_lerp(float(cs[i - 1][0]), float(cs[i][0]), z), 0.0, 1.0))
	return cs[-1][1]


## Que la cámara no se meta en la roca
static func corrige_camara(tr: Dictionary, p: Vector3) -> Vector3:
	var q := (Vector2(p.x, p.z) - (tr["o"] as Vector2)).rotated(float(tr["rumbo"]))
	if q.y < -2.0 or q.y > Z_BOCA + 4.0:
		return p
	var s := pared(q.x, q.y)
	var falta := s.x + 0.9
	if falta <= 0.0 or falta > 9.0:
		return p
	var n := Vector2(-s.y, -s.z)
	if n.length_squared() < 0.0001:
		return p
	n = n.normalized().rotated(-float(tr["rumbo"])) * falta
	return Vector3(p.x + n.x, p.y, p.z + n.y)


## Desde bien dentro no se dibuja la montaña, y desde lejos no se dibuja lo de dentro
static func ver(tr: Dictionary, zmin: float, zmax: float) -> void:
	if not tr.has("raiz"):
		return
	for g: Node3D in (tr["raiz"] as Node3D).get_children():
		if String(g.name) == "ext":
			g.visible = zmin < 60.0 or zmax > Z_BOCA - 70.0


# ------------------------------------------------------------------ paredes y caminos

## Vector3(distancia con signo a la pared (+ = dentro de ella), gradiente x, gradiente z)
static func pared(x: float, z: float) -> Vector3:
	if absf(x) > RX - 1.0:
		return Vector3(z + 3.0, 0.0, 1.0) if z > -12.0 and z < 14.0 else Vector3(-9.0, 0.0, 0.0)
	var fx := x + RX
	var fz := z - RZ0
	if fz < 0.0 or fz >= NZ - 1.0:
		return Vector3(-9.0, 0.0, 0.0)
	var i := int(fx)
	var j := int(fz)
	fx -= i
	fz -= j
	var k := j * NX + i
	var a := float(_sd[k])
	var b := float(_sd[k + 1])
	var c := float(_sd[k + NX])
	var d := float(_sd[k + NX + 1])
	return Vector3((lerpf(lerpf(a, b, fx), lerpf(c, d, fx), fz) - 128.0) * 0.1, lerpf(b - a, d - c, fz) * 0.1, lerpf(c - a, d - b, fx) * 0.1)


static func carril(cual: int, z: float) -> float:
	return _de(_carriles[clampi(cual, 0, 2)], z)


## 0 izquierda, 1 centro, 2 derecha
static func camino_de(x: float) -> int:
	return 0 if x > 4.5 else (2 if x < -4.5 else 1)


# ------------------------------------------------------------------ materiales

const CRISTAL := "shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
varying vec3 p;
void vertex() { p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float f = 1.0 - abs(dot(normalize(NORMAL), VIEW));
	vec3 w = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float b = sin(dot(w, v) * 23.0 + p.y * 0.55 + (p.x + p.z) * 0.17);
	b = smoothstep(0.72, 1.0, b);
	vec3 c = COLOR.rgb;
	ALBEDO = c * (0.78 + 1.1 * f * f * f + 0.55 * b) + vec3(0.10, 0.11, 0.14) * (b * 0.6 + f * f * f) * smoothstep(0.02, 0.3, max(c.r, max(c.g, c.b)));
}"

const AGUA := "shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
uniform sampler2D t : source_color, repeat_enable, filter_linear_mipmap;
void fragment() {
	vec2 u = UV + vec2(0.0, 0.0);
	float n = texture(t, u * 0.55 + vec2(TIME * 0.011, TIME * 0.007)).g;
	float a = texture(t, u + n * 0.22 + vec2(TIME * 0.013, 0.0)).r;
	float b = texture(t, u * 1.37 - n * 0.2 - vec2(0.0, TIME * 0.016)).r;
	float c = min(a, b) * 1.6 + a * b;
	float f = 1.0 - clamp(VIEW.y * 0.0 + abs(dot(normalize(NORMAL), VIEW)), 0.0, 1.0);
	vec3 hondo = mix(vec3(0.004, 0.10, 0.15), vec3(0.01, 0.30, 0.34), n);
	ALBEDO = hondo + vec3(0.10, 0.85, 0.80) * c * 0.42 * (1.0 - f * 0.55) + vec3(0.10, 0.16, 0.30) * f * f * (0.7 + n);
}"

const AGATA := "shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
uniform sampler2D t : source_color, repeat_disable, filter_linear_mipmap;
uniform sampler2D grano : source_color, repeat_enable, filter_linear_mipmap;
void fragment() {
	vec2 u = UV;
	float g = texture(grano, u * 13.0).g;
	u += (g - 0.4) * 0.0022;
	ALBEDO = COLOR.rgb * texture(t, u).rgb * (0.55 + 2.1 * g);
}"

const CAE := "shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform sampler2D t : source_color, repeat_enable, filter_linear_mipmap;
void fragment() {
	vec4 a = texture(t, vec2(UV.x, UV.y - TIME * 0.95));
	vec4 b = texture(t, vec2(UV.x * 1.7 + 0.3, UV.y * 0.8 - TIME * 1.35));
	ALBEDO = COLOR.rgb * (a.rgb * 0.7 + b.rgb * 0.45);
	ALPHA = clamp(a.a * 0.62 + b.a * 0.5, 0.0, 0.93);
}"


static func _sombreador(codigo: String, textura := "") -> ShaderMaterial:
	var s := Shader.new()
	s.code = codigo
	var m := ShaderMaterial.new()
	m.shader = s
	if textura != "":
		m.set_shader_parameter("t", _textura("res://texturas/%s.png" % textura))
	return m


static func _textura(arch: String) -> Texture2D:
	if Datos.graficos_bajos and not _pedidas.has(arch):
		return Datos.tex(arch, 600)
	if _pedidas.has(arch):
		_pedidas.erase(arch)
		return ResourceLoader.load_threaded_get(arch)
	return load(arch)


static func material(nom: String) -> Material:
	if _mats.has(nom):
		return _mats[nom]
	var t := nom.trim_prefix("i_")
	var res: Material
	match t:
		"cristal":
			res = _sombreador(CRISTAL)
		"agua_g":
			res = _sombreador(AGUA, "g_agua")
		"agata":
			res = _sombreador(AGATA, "g_agata")
			(res as ShaderMaterial).set_shader_parameter("grano", _textura("res://texturas/g_roca.png"))
		"cae":
			res = _sombreador(CAE, "g_cae")
		_:
			var m := StandardMaterial3D.new()
			m.vertex_color_use_as_albedo = true
			m.roughness = 1.0
			m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
			if nom.begins_with("i_") or t == "luz":
				m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED          # por dentro la luz ya va pintada
			var arch: String = {"roca": "g_roca", "piso": "g_piso", "monte": "pared", "haz": "haz", "halo": "brillo"}.get(t, "")
			if arch != "":
				m.albedo_texture = _textura("res://texturas/%s.png" % arch)
				m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if OS.has_feature("mobile") else BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			if t in ["roca", "piso"]:
				m.albedo_color = Color(1.7, 1.7, 1.7)
			if t == "haz" or t == "halo":
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
				m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
				m.cull_mode = BaseMaterial3D.CULL_DISABLED
				m.albedo_color = Color(0.5, 0.5, 0.5) if t == "haz" else Color(0.8, 0.8, 0.8)
			res = m
	_mats[nom] = res
	return res


static func pinta(m: ArrayMesh) -> void:
	for s in m.get_surface_count():
		m.surface_set_material(s, material(m.surface_get_name(s)))


# ------------------------------------------------------------------ carga por trozos

## Pide los modelos en segundo plano (pesan: así la carrera no se para)
static func pedir() -> void:
	_menudas.clear()
	for p: String in PARTES:
		ResourceLoader.load_threaded_request("res://modelos/gruta_%s.res" % p)
	if _mats.is_empty() and _pedidas.is_empty():
		for t: String in ["g_roca", "g_piso", "g_agata", "g_agua", "g_cae"]:
			var arch := "res://texturas/%s.png" % t
			if Datos.graficos_bajos:
				Datos.adelanta(arch, 600)
				_menudas.append(arch)
			elif ResourceLoader.load_threaded_request(arch) == OK:
				_pedidas[arch] = true


static func lista(p: String) -> bool:
	for arch: String in _menudas:
		if not Datos.adelantada(arch, 600):
			return false
	for arch: String in _pedidas:          # las texturas también leídas, que si no se para a esperarlas
		if ResourceLoader.load_threaded_get_status(arch) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
	return ResourceLoader.load_threaded_get_status("res://modelos/gruta_%s.res" % p) != ResourceLoader.THREAD_LOAD_IN_PROGRESS


## Tapón con una foto de la geoda: desde muy lejos se ve esto en vez de medio kilómetro de cristales
static func _tapon(raiz: Node3D) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(76.0, 38.0)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = load("res://texturas/g_fondo.png")
	q.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.position = Vector3(0.0, suelo(Z_TAPON) + 17.0, Z_TAPON)
	mi.rotation.y = PI
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_begin = Z_TAPON - 125.0
	mi.visibility_range_end = 900.0
	raiz.add_child(mi)


## Tareas cortas para colocar una parte ya leída (una por trozo)
static func obras(t: Node3D, tr: Dictionary, p: String, baja: bool) -> Array:
	if not tr.has("raiz"):
		var raiz := Node3D.new()
		raiz.position = Vector3((tr["o"] as Vector2).x, 0.0, (tr["o"] as Vector2).y)
		raiz.rotation.y = tr["rumbo"]
		t.add_child(raiz)
		tr["raiz"] = raiz
	var r: Resource = ResourceLoader.load_threaded_get("res://modelos/gruta_%s.res" % p)
	var ms: Array = r.get_meta("mallas")
	var res: Array = [_tapon.bind(tr["raiz"])] if p == "in" else []
	for i in ms.size():
		var k: Array = r.get_meta("k%d" % i)
		if baja and str(k[0]).ends_with("_haz"):
			continue
		res.append(_coloca.bind(tr["raiz"], ms[i], str(k[0])))
	return res


static func _coloca(raiz: Node3D, m: ArrayMesh, grupo: String) -> void:
	var movil := OS.has_feature("mobile")
	pinta(m)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.visibility_range_end = {"ext": 700.0 if movil else 900.0, "in": 480.0, "in_haz": 230.0}.get(grupo, 400.0)
	if grupo != "ext":
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var g := raiz.get_node_or_null(grupo)
	if g == null:
		g = Node3D.new()
		g.name = grupo
		raiz.add_child(g)
	g.add_child(mi)
