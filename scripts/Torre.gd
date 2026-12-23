extends RefCounted
## La torre: un cilindro de 700 m en ruinas que se sube entero. La ruta entra recta por un viaducto, da dos vueltas completas por una
## rampa pegada al muro por dentro, sale por la cima rota y baja al desierto por un acueducto larguísimo.
## Modelado, luz de dentro y plano hechos de antemano (pruebas/torre/*.py → modelos/torre_*.res).
## Hay varios pisos en el mismo (x, z): todo el que pregunta la altura dice a qué altura está él, y se le da el piso más cercano.
## zt = metros de recorrido desde el arranque del viaducto. En planta: X = lateral de la recta (+ izquierda), Z = avance de la recta.

const ANTES := 100.0            # metros de llano antes del viaducto
const LARGO := 3930.0
const RZ0 := -40                # la tabla del recorrido, metro a metro
const NZ := 3881
const LAZO := 1630.0            # las dos vueltas
const VUELTAS := 2
const RT := LAZO / (TAU * VUELTAS)      # radio de la calzada
const Z_GIRO := 339.0           # aquí empieza la espiral…
const Z_CIMA := Z_GIRO + LAZO   # …y aquí acaba, arriba del todo
const CX := RT                  # eje de la torre
const CZ := Z_GIRO - 2.5
const RE := 170.0               # radio por fuera y por dentro
const RI := 156.0
const R_VACIO := 108.5          # de aquí para dentro, el vacío
const Z0 := -4.0                # el tablero va de aquí…
const Z1 := 3734.0              # …hasta aquí
const Z_CARA := 230.0           # fachada
const Z_BOCA := Z_CIMA + 112.0  # sale de la torre por arriba
const FONDO := -110.0
const PARTES := ["ext", "in"]

static var _mats := {}
static var _pedidas := {}
static var _suelo := PackedFloat32Array()
static var _ancho := PackedFloat32Array()
static var _luz := PackedColorArray()
static var _grupos := {}


static func _plano() -> void:
	var r: Resource = load("res://modelos/torre_plano.res")
	_suelo = r.get_meta("suelo")
	_ancho = r.get_meta("ancho")
	_luz = r.get_meta("luz")


static func preparar(tr: Dictionary, ruta: Ruta) -> void:
	if _suelo.is_empty():
		_plano()
	tr["M"] = float(tr["a0"]) + ANTES
	tr["o"] = ruta.punto(tr["M"], 0.0)
	tr["rumbo"] = ruta.rumbo(tr["M"])
	tr["g"] = PackedFloat32Array([(tr["o"] as Vector2).x, (tr["o"] as Vector2).y, cos(tr["rumbo"]), sin(tr["rumbo"])])


## Segundos de más que da la carrera para poder llegar arriba
static func tiempo_extra(tr: Dictionary) -> float:
	return 0.0 if tr.is_empty() else (45.0 if float(tr["a0"]) < 600.0 else 60.0)


# ------------------------------------------------------------------ forma del suelo

static func _de(a: PackedFloat32Array, z: float) -> float:
	var f := clampf(z - RZ0, 0.0, NZ - 1.001)
	var i := int(f)
	return lerpf(a[i], a[i + 1], f - i)


## Altura de la pista en ese metro del recorrido
static func suelo(zt: float) -> float:
	return _de(_suelo, zt)


## Medio ancho de la pista (donde están los muretes)
static func ancho(zt: float) -> float:
	return _de(_ancho, zt)


## Del mundo a la planta de la torre
static func planta(tr: Dictionary, x: float, z: float) -> Vector2:
	var g: PackedFloat32Array = tr["g"]
	var dx := x - g[0]
	var dz := z - g[1]
	return Vector2(dx * g[2] - dz * g[3], dx * g[3] + dz * g[2])


static var _zt := 0.0           # lo deja piso(): metro del recorrido del piso encontrado

## Altura del piso más cercano a "y", o -INF si en (x, z) no hay pista
static func piso(tr: Dictionary, x: float, z: float, y: float) -> float:
	var g: PackedFloat32Array = tr["g"]
	var dx := x - g[0]
	var dz := z - g[1]
	var X := dx * g[2] - dz * g[3]
	var Z := dx * g[3] + dz * g[2]
	if Z < Z0 - 8.0 or Z > Z1 - LAZO + 4.0 or X < -30.0 or X > CX + RI:
		return -INF
	var mejor := -INF
	var dm := INF
	# las dos rectas: la de entrar, abajo, y la de salir, arriba
	if absf(X) < 46.0:
		if Z <= Z_GIRO and absf(X) <= _de(_ancho, Z) + 3.0:
			mejor = _de(_suelo, Z)
			dm = absf(y - mejor)
			_zt = Z
		if Z >= Z_GIRO and absf(X) <= _de(_ancho, Z + LAZO) + 3.0:
			var h := _de(_suelo, Z + LAZO)
			if absf(y - h) < dm:
				mejor = h
				dm = absf(y - h)
				_zt = Z + LAZO
	# la rampa: cada vuelta, un piso
	var cx := X - CX
	var cz := Z - CZ
	var d2 := cx * cx + cz * cz
	if d2 < RI * RI:
		if d2 > R_VACIO * R_VACIO:
			var s := fposmod(atan2(-cx, -cz) - 1.59007, TAU) * RT
			for k in range(-1, VUELTAS + 1):
				if k < 0 and s < LAZO / VUELTAS - 12.0 or k == VUELTAS and s > 12.0:
					continue          # (en las dos juntas con las rectas, un poco más allá de cada punta)
				var zt := Z_GIRO + s + k * LAZO / VUELTAS
				var h := _de(_suelo, zt)
				if absf(y - h) < dm:
					mejor = h
					dm = absf(y - h)
					_zt = zt
		elif mejor == -INF:
			_zt = Z_GIRO
			return 6.8          # el patio del fondo
	return mejor


## El terreno: llano en las dos orillas y, en medio, el abismo del que sale la torre. Devuelve (altura, cuánto es roca)
static func terreno(tr: Dictionary, x: float, z: float, h: float) -> Vector2:
	var p := planta(tr, x, z)
	var X := absf(p.x)
	var Z := p.y
	# para el tobogán y para la salida del desierto, llano
	var fin := Z1 - LAZO
	h = lerpf(h, 0.0, smoothstep(fin - 330.0, fin - 60.0, Z) * (1.0 - smoothstep(fin + 60.0, fin + 150.0, Z)) * (1.0 - smoothstep(60.0, 130.0, X)))
	h = lerpf(h, 0.3, smoothstep(-ANTES, -30.0, Z) * (1.0 - smoothstep(170.0, 235.0, X)) * (1.0 - smoothstep(200.0, 300.0, Z)))
	var dt := Vector2(p.x - CX, Z - CZ).length()
	var redondo := 1.0 - smoothstep(236.0, 278.0, dt)
	var paso := (1.0 - smoothstep(136.0, 172.0, X)) * smoothstep(3.0, 17.0, Z) * (1.0 - smoothstep(300.0, 380.0, Z))
	var b := maxf(redondo, paso)
	return Vector2(lerpf(h, FONDO, b), smoothstep(0.02, 0.2, b) * 0.9)


## Hasta dónde se puede saltar
static func techo(zt: float) -> float:
	if zt < Z_CARA or zt > Z_BOCA:
		return 999.0
	if zt < 262.0:
		return 32.0
	return 34.0 if zt < Z_CIMA - 260.0 else 120.0


static func bajo_techo(zt: float, _x: float) -> bool:
	return zt > Z_CARA + 3.0 and zt < Z_BOCA - 12.0


## Color de la luz que da en los coches en cada metro (sale de la luz horneada en el suelo)
static func luz(zt: float) -> Color:
	var f := clampf((zt - Z_CARA) / 10.0, 0.0, _luz.size() - 1.001)
	return _luz[int(f)].lerp(_luz[int(f) + 1], f - int(f))


## Que la cámara no se meta en las paredes
static func corrige_camara(tr: Dictionary, p: Vector3) -> Vector3:
	var q := planta(tr, p.x, p.z)
	var c := Vector2(q.x - CX, q.y - CZ)
	var d := c.length()
	if d > RE + 4.0 or p.y < 0.0:
		return p
	var mueve := Vector2.ZERO
	if absf(q.x) < 26.0 and (q.y < Z_GIRO - 12.0 and p.y < suelo(Z_GIRO) + 60.0 or q.y > Z_GIRO and p.y > suelo(Z_CIMA) - 25.0):
		mueve.x = clampf(q.x, -13.0, 13.0) - q.x
	elif d > 60.0:
		mueve = c / d * (clampf(d, 114.5, 146.0) - d)
	if mueve == Vector2.ZERO:
		return p
	mueve = mueve.rotated(-float(tr["rumbo"]))
	return Vector3(p.x + mueve.x, p.y, p.z + mueve.y)


## Desde dentro no se dibuja la piel de fuera; desde lejos no se dibuja la rampa, ni la mitad de la torre que da la espalda
static func ver(tr: Dictionary, zmin: float, zmax: float) -> void:
	if not tr.has("raiz"):
		return
	for g: Node3D in (tr["raiz"] as Node3D).get_children():
		var n := String(g.name)
		if n in ["in", "det", "in_haz"]:
			g.visible = zmin < Z_BOCA + 60.0 and zmax > Z_CARA - 330.0
		elif n == "piel":
			g.visible = zmin < Z_CARA + 22.0 or zmax > Z_CIMA - 330.0
			if g.visible:
				for mi: MeshInstance3D in g.get_children():
					var zc: float = mi.get_meta("zc")
					var v := (zc < CZ + 70.0 or zmax > Z_CARA + 22.0) and (zc > CZ - 70.0 or zmin < Z_BOCA)
					if mi.visible != v:
						mi.visible = v


# ------------------------------------------------------------------ caminos

static func carril(cual: int, zt: float) -> float:
	return (1 - clampi(cual, 0, 2)) * minf(ancho(zt) * 0.5, 9.0)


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
	mi.visibility_range_end = {"ext": 1100.0 if movil else 1700.0, "piel": 1350.0 if movil else 1900.0, "casco": 1000.0 if movil else 1500.0, "in": 340.0, "det": 215.0, "in_haz": 240.0, "bruma": 1700.0}.get(grupo, 400.0)
	if not grupo in ["ext", "piel"] or movil:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var g := raiz.get_node_or_null(grupo)
	if g == null:
		g = Node3D.new()
		g.name = grupo
		raiz.add_child(g)
	mi.set_meta("zc", m.get_aabb().get_center().z)
	g.add_child(mi)
