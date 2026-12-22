extends RefCounted
## La torre: un cilindro colosal en ruinas. Viaducto sobre el abismo, brecha de entrada, sala de columnas con la bóveda medio hundida,
## pozo redondo con el pilar de la escalera, segunda sala ya sin techo y viaducto de salida. Sillares y azulejo blancos con piedra roja. Modelado, luz de dentro y plano hechos de antemano (pruebas/torre/*.py → modelos/torre_*.res).
## Coordenadas propias: z = metros desde el arranque del viaducto, x = lateral (+ izquierda). La ruta va recta en todo el bioma.

const ANTES := 100.0            # metros de llano antes del viaducto
const LARGO := 1080.0
const RX := 80                  # la rejilla del plano: x −80…80, z −40…940, cada metro
const RZ0 := -40
const NZ := 981
const NX := 161
const Z0 := -4.0                # el tablero va de aquí…
const Z1 := 872.0               # …hasta aquí
const Z_CARA := 230.0           # fachada
const Z_BOCA := 660.0           # puerta de atrás
const Z_CENTRO := 445.0         # eje del cilindro
const FONDO := -76.0
const PARTES := ["ext", "in"]

static var _mats := {}
static var _pedidas := {}
static var _sd := PackedByteArray()
static var _suelo := PackedFloat32Array()
static var _ancho := PackedFloat32Array()
static var _carriles: Array = []


static func _plano() -> void:
	var r: Resource = load("res://modelos/torre_plano.res")
	_suelo = r.get_meta("suelo")
	_carriles = r.get_meta("carriles")
	_ancho = r.get_meta("ancho")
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


## El terreno: llano en las dos orillas y, en medio, el abismo del que sale la torre. Por encima va el tablero (puente)
static func altura(z: float, x: float, h: float) -> float:
	# el abismo se ensancha alrededor de la torre, que es redonda y tiene 430 m de lado a lado
	var al := absf(x) - 122.0 * (1.0 - smoothstep(165.0, 345.0, absf(z - Z_CENTRO)))
	if z <= Z0:
		return lerpf(h, suelo(z), smoothstep(-ANTES, -30.0, z) * (1.0 - smoothstep(170.0, 235.0, al)))
	if z >= Z1:
		return lerpf(suelo(z), h, maxf(smoothstep(Z1 + 30.0, LARGO - ANTES, z), smoothstep(170.0, 235.0, al)))
	var orilla := minf(z - Z0, Z1 - z)
	var b := smoothstep(0.0, 14.0, orilla) * (1.0 - smoothstep(172.0, 205.0, al))
	return lerpf(lerpf(0.3, h, smoothstep(170.0, 235.0, al)), FONDO, b)


## Tablero de los viaductos, suelos de la torre y puente del pozo (para la física), o -INF si (x, z) no está encima
static func tablero(x: float, z: float) -> float:
	if z < Z0 - 8.0 or z > Z1 + 8.0:
		return -INF
	var w := _de(_ancho, z) + 3.0
	if z > 400.0 and z < 504.0:
		w = maxf(w, sqrt(maxf(0.0, 1680.0 - (z - 452.0) * (z - 452.0))))
	elif z > 236.0 and z < 654.0:
		w += 8.0
	return suelo(z) if absf(x) <= w else -INF


static func techo(z: float) -> float:
	if z < Z_CARA or z > Z_BOCA:
		return 999.0
	if z < 248.0 or z > 642.0 or (z > 356.0 and z < 372.0) or (z > 532.0 and z < 548.0):
		return 42.0
	return 52.0 if z < 360.0 else (60.0 if z < 534.0 else 90.0)


static func bajo_techo(z: float, x: float) -> bool:
	return z > Z_CARA + 3.0 and z < Z_BOCA - 3.0 and absf(x) < 90.0


## Color de la luz que da en los coches en cada parte de la torre
static func luz(z: float) -> Color:
	var cs := [[Z_CARA, Color(0.98, 0.97, 0.96)], [252.0, Color(0.74, 0.75, 0.82)], [284.0, Color(0.74, 0.74, 0.77)], [302.0, Color(1.04, 1.0, 0.93)], [328.0, Color(1.04, 1.0, 0.93)], [346.0, Color(0.76, 0.74, 0.74)],
		[400.0, Color(0.84, 0.82, 0.80)], [424.0, Color(1.08, 1.03, 0.94)], [500.0, Color(1.16, 1.10, 1.0)], [544.0, Color(0.98, 0.95, 0.89)], [592.0, Color(1.17, 1.11, 1.0)], [Z_BOCA, Color(1.06, 1.03, 0.97)]]
	for i in range(1, cs.size()):
		if z < float(cs[i][0]):
			return (cs[i - 1][1] as Color).lerp(cs[i][1], clampf(inverse_lerp(float(cs[i - 1][0]), float(cs[i][0]), z), 0.0, 1.0))
	return cs[-1][1]


## Que la cámara no se meta en las paredes
static func corrige_camara(tr: Dictionary, p: Vector3) -> Vector3:
	var q := (Vector2(p.x, p.z) - (tr["o"] as Vector2)).rotated(float(tr["rumbo"]))
	if q.y < -2.0 or q.y > Z1 + 4.0:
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


## Desde bien dentro no se dibuja la piel de fuera, y desde lejos no se dibujan las salas
static func ver(tr: Dictionary, zmin: float, zmax: float) -> void:
	if not tr.has("raiz"):
		return
	for g: Node3D in (tr["raiz"] as Node3D).get_children():
		if String(g.name) == "in" or String(g.name) == "in_haz":
			g.visible = zmin < Z_BOCA + 60.0 and zmax > Z_CARA - 330.0
		elif String(g.name) == "piel":
			g.visible = zmin < Z_CARA + 22.0 or zmax > Z_BOCA - 22.0
			if g.visible:          # la mitad que da la espalda a todas las cámaras no se manda a dibujar
				for mi: MeshInstance3D in g.get_children():
					var zc: float = mi.get_meta("zc")
					var v := (zc < Z_CENTRO + 75.0 or zmax > Z_CENTRO) and (zc > Z_CENTRO - 75.0 or zmin < Z_CENTRO)
					if mi.visible != v:
						mi.visible = v


# ------------------------------------------------------------------ paredes y caminos

## Vector3(distancia con signo a la pared (+ = dentro de ella), gradiente x, gradiente z)
static func pared(x: float, z: float) -> Vector3:
	if absf(x) > RX - 1.0:
		return Vector3(z + 5.0, 0.0, 1.0) if z > -12.0 and z < 14.0 else Vector3(-9.0, 0.0, 0.0)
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

const BRUMA := "shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform sampler2D t : source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 tinte = vec3(0.86, 0.84, 0.86);
void fragment() {
	float a = texture(t, UV + vec2(TIME * 0.004, TIME * 0.002)).a;
	float b = texture(t, UV * 1.7 - vec2(TIME * 0.003, TIME * 0.005) + 0.37).a;
	ALBEDO = tinte;
	ALPHA = clamp((a + b) * 0.75, 0.0, 1.0) * COLOR.r;
}"

static func _textura(arch: String) -> Texture2D:
	if _pedidas.has(arch):
		_pedidas.erase(arch)
		return ResourceLoader.load_threaded_get(arch)
	return load(arch)


static var _noche := 0.0

static func material(nom: String) -> Material:
	if _mats.has(nom):
		return _mats[nom]
	var t := nom.trim_prefix("i_")
	var res: Material
	if t == "bruma":
		var s := Shader.new()
		s.code = BRUMA
		var ms := ShaderMaterial.new()
		ms.shader = s
		ms.set_shader_parameter("t", load("res://texturas/niebla.png"))
		res = ms
	else:
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.roughness = 1.0
		m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		if nom.begins_with("i_") or t in ["luz", "cielo", "nube"]:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED          # por dentro la luz ya va pintada
		var arch: String = {"azulejo": "t_azulejo", "losa": "t_losa", "ladrillo": "t_ladrillo", "lad_g": "t_ladrillo", "sillar": "t_sillar", "sil_g": "t_sillar", "escombro": "t_escombro", "roja": "t_roja", "roja_g": "t_roja", "cenefa": "t_cenefa",
			"mosaico": "t_mosaico", "haz": "haz", "nube": "t_nube"}.get(t, "")
		if arch != "":
			m.albedo_texture = _textura("res://texturas/%s.png" % arch)
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if OS.has_feature("mobile") else BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if t == "ventana":
			m.albedo_color = Color(0.10, 0.08, 0.08)
		if t == "haz":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		if t == "nube":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
		res = m
	_mats[nom] = res
	noche(_noche)
	return res


## De noche: por dentro entra luz de luna y por fuera se encienden las ventanas
static func noche(k: float) -> void:
	_noche = k
	for nom: String in _mats:
		if _mats[nom] is ShaderMaterial:
			(_mats[nom] as ShaderMaterial).set_shader_parameter("tinte", Vector3(0.86, 0.84, 0.86).lerp(Vector3(0.10, 0.12, 0.19), k))
			continue
		var m: StandardMaterial3D = _mats[nom]
		if nom == "ventana":
			m.emission_enabled = k > 0.0
			m.emission = Color(1.0, 0.62, 0.24)
			m.emission_energy_multiplier = 1.6 * k
		elif nom == "nube":
			m.albedo_color = Color(1, 1, 1, 0.8).lerp(Color(0.16, 0.19, 0.30, 0.6), k)
		elif nom.begins_with("i_") and nom != "i_luz":
			m.albedo_color = Color(1.12, 1.12, 1.12).lerp(Color(0.40, 0.50, 0.86), k)


static func pinta(m: ArrayMesh) -> void:
	for s in m.get_surface_count():
		m.surface_set_material(s, material(m.surface_get_name(s)))


# ------------------------------------------------------------------ carga por trozos

## Pide los modelos en segundo plano (pesan: así la carrera no se para)
static func pedir() -> void:
	for p: String in PARTES:
		ResourceLoader.load_threaded_request("res://modelos/torre_%s.res" % p)
	if _mats.is_empty() and _pedidas.is_empty():
		for t: String in ["t_azulejo", "t_losa", "t_ladrillo", "t_roja", "t_cenefa", "t_mosaico", "t_nube", "t_sillar", "t_escombro"]:
			var arch := "res://texturas/%s.png" % t
			if ResourceLoader.load_threaded_request(arch) == OK:
				_pedidas[arch] = true


static func lista(p: String) -> bool:
	return ResourceLoader.load_threaded_get_status("res://modelos/torre_%s.res" % p) != ResourceLoader.THREAD_LOAD_IN_PROGRESS


## Tareas cortas para colocar una parte ya leída (una por trozo)
static func obras(t: Node3D, tr: Dictionary, p: String, baja: bool) -> Array:
	if not tr.has("raiz"):
		var raiz := Node3D.new()
		raiz.position = Vector3((tr["o"] as Vector2).x, 0.0, (tr["o"] as Vector2).y)
		raiz.rotation.y = tr["rumbo"]
		t.add_child(raiz)
		tr["raiz"] = raiz
	var r: Resource = ResourceLoader.load_threaded_get("res://modelos/torre_%s.res" % p)
	var ms: Array = r.get_meta("mallas")
	var res: Array = []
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
	mi.visibility_range_end = {"ext": 1000.0 if movil else 1500.0, "piel": 1250.0 if movil else 1700.0, "casco": 900.0 if movil else 1500.0, "in": 460.0, "in_haz": 240.0, "bruma": 1600.0}.get(grupo, 400.0)
	if not grupo in ["ext", "piel"] or movil:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var g := raiz.get_node_or_null(grupo)
	if g == null:
		g = Node3D.new()
		g.name = grupo
		raiz.add_child(g)
	mi.set_meta("zc", m.get_aabb().get_center().z)
	g.add_child(mi)
