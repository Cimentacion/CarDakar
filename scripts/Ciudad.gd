extends RefCounted
## Ciudad amurallada: murallas, calles, plaza, catedral y, por una rampa dentro de ella, el submundo.
## El modelado, la luz de dentro y el plano van hechos de antemano (pruebas/ciudad/*.py → modelos/ciudad_*.res).
## Coordenadas propias: z = metros desde la muralla de fuera, x = lateral (+ izquierda). La ruta va recta en todo el bioma.

const ANTES := 112.0            # metros de llano antes de la muralla
const LARGO := 1384.0
const RX := 80                  # la rejilla del plano: x −80…80, z −40…1300, cada metro
const RZ0 := -40
const NZ := 1341
const NX := 161
const Z_CAT := 462.0            # fachada de la catedral
const Z_RAMPA := 516.0
const Z_CAV0 := 700.0           # caverna
const Z_CAV1 := 1052.0
const Z_BOCA := 1200.0
const Y_CAT := 11.4

static var _mats := {}
static var _sd := PackedByteArray()
static var _suelo := PackedFloat32Array()
static var _monte := PackedFloat32Array()
static var _carriles: Array = []
static var _eje := PackedFloat32Array()      # x del centro del camino del submundo


static func _plano() -> void:
	var r: Resource = load("res://modelos/ciudad_plano.res")
	_sd = r.get_meta("sd")
	_suelo = r.get_meta("suelo")
	_monte = r.get_meta("monte")
	_carriles = r.get_meta("carriles")
	_eje = r.get_meta("eje")


static func preparar(tr: Dictionary, ruta: Ruta) -> void:
	if _sd.is_empty():
		_plano()
	tr["M"] = float(tr["a0"]) + ANTES
	tr["o"] = ruta.punto(tr["M"], 0.0)
	tr["rumbo"] = ruta.rumbo(tr["M"])


# ------------------------------------------------------------------ forma del suelo

static func suelo(z: float) -> float:
	var f := clampf(z - RZ0, 0.0, NZ - 1.001)
	var i := int(f)
	return lerpf(_suelo[i], _suelo[i + 1], f - i)


static func monte(x: float, z: float) -> float:
	var fx := clampf((x + 240.0) / 8.0, 0.0, 59.999)
	var fz := clampf((z - 620.0) / 8.0, 0.0, 84.999)
	var i := int(fx)
	var j := int(fz)
	fx -= i
	fz -= j
	var k := j * 61 + i
	return lerpf(lerpf(_monte[k], _monte[k + 1], fx), lerpf(_monte[k + 61], _monte[k + 62], fx), fz)


## Altura del terreno en (x, z) partiendo de la del desierto h. Por donde se pasa coincide con los suelos modelados
static func altura(z: float, x: float, h: float) -> float:
	var al := absf(x)
	if z < 0.0:
		return lerpf(h, suelo(z), smoothstep(-ANTES, -52.0, z) * (1.0 - smoothstep(150.0, 235.0, al)))
	if z < 640.0:
		var s := suelo(z)
		if z > Z_RAMPA - 2.0:
			# la rampa va encajada: a los lados el suelo sigue a la altura de la catedral
			s = lerpf(s, Y_CAT, smoothstep(19.0, 25.0, al))
		return lerpf(s, h, smoothstep(158.0, 215.0, al))
	if z > Z_BOCA + 14.0:
		return lerpf(suelo(z), h, maxf(smoothstep(1222.0, LARGO - ANTES, z), smoothstep(150.0, 235.0, al)))
	# bajo el cerro: túnel, caverna y galería de salida
	var dentro := 13.5 if z > 1150.0 else 19.0
	var fuera := dentro + (5.0 if z > 1150.0 else 7.0)
	if z > Z_CAV0 and z < Z_CAV1:
		dentro = 90.0
		fuera = 106.0
	var b := suelo(z)
	if dentro > 50.0:
		b -= 6.0 * smoothstep(21.3, 25.0, absf(x - _eje[int(z) - RZ0]))          # a los lados, el hueco de la lava
	var m := lerpf(h, monte(x, z), 1.0 - smoothstep(200.0, 238.0, al))
	return lerpf(b, m, smoothstep(dentro, fuera, al))


## Hasta qué altura se puede volar bajo techo (metros sobre el suelo)
static func techo(z: float) -> float:
	if z < Z_CAT + 1.0 or z > Z_BOCA:
		return 999.0
	if z < 585.0:
		return Y_CAT + 27.0 - suelo(z)
	if z > Z_CAV0 + 22.0 and z < Z_CAV1 - 18.0:
		return 24.0
	return 12.6


## Que la cámara no se meta en las casas: si hace falta, se arrima a la calle
static func corrige_camara(tr: Dictionary, p: Vector3) -> Vector3:
	var q := (Vector2(p.x, p.z) - (tr["o"] as Vector2)).rotated(float(tr["rumbo"]))
	var s := pared(q.x, q.y)
	var falta := s.x + 0.9
	if falta <= 0.0 or falta > 9.0 or q.y < -2.0 or q.y > 1206.0:
		return p
	var n := Vector2(-s.y, -s.z)
	if n.length_squared() < 0.0001:
		return p
	n = n.normalized().rotated(-float(tr["rumbo"])) * falta
	return Vector3(p.x + n.x, p.y, p.z + n.y)


## Bajo tierra no se dibuja lo de fuera, y dentro de la iglesia sobran los adornos de la calle
static func ver(tr: Dictionary, zmin: float, zmax: float) -> void:
	if not tr.has("raiz"):
		return
	for g: Node3D in (tr["raiz"] as Node3D).get_children():
		match String(g.name):
			"ext":
				g.visible = zmin < 650.0 or zmax > 1140.0
			"det", "catdet":
				g.visible = zmin < 478.0


static func bajo_techo(z: float, x: float) -> bool:
	return z > Z_CAT + 1.0 and z < Z_BOCA - 3.0 and absf(x) < 95.0


# ------------------------------------------------------------------ paredes y caminos

## Vector3(distancia con signo a la pared (+ = dentro de ella), gradiente x, gradiente z)
static func pared(x: float, z: float) -> Vector3:
	if absf(x) > RX - 1.0:
		# más allá de la rejilla solo hay muralla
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
	return Vector3((lerpf(lerpf(a, b, fx), lerpf(c, d, fx), fz) - 128.0) * 0.1, lerpf(b - a, d - c, fx * 0.0 + fz) * 0.1, lerpf(c - a, d - b, fx) * 0.1)


## x del camino (0 = puerta izquierda, 1 = central, 2 = derecha) en z
static func carril(cual: int, z: float) -> float:
	return (_carriles[cual] as PackedFloat32Array)[clampi(int(z) - RZ0, 0, NZ - 1)]


static func camino_de(c: float) -> int:
	return 0 if c > 17.0 else (2 if c < -17.0 else 1)


# ------------------------------------------------------------------ mallas

static var _menudas: Array = []          # las pequeñas (gráficos bajos), que lee otro núcleo
static var _pedidas := {}          # texturas que se están leyendo en segundo plano

static func _textura(arch: String) -> Texture2D:
	if Datos.graficos_bajos and not _pedidas.has(arch):
		return Datos.tex(arch, 600)
	if _pedidas.has(arch):
		_pedidas.erase(arch)
		var t: Texture2D = ResourceLoader.load_threaded_get(arch)
		if t != null:
			return t
	return load(arch)


static var _noche := 0.0

static func material(nom: String) -> Material:
	if _mats.has(nom):
		return _mats[nom]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	if nom.begins_with("i_"):
		# interiores: la luz ya va pintada
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var t := nom.trim_prefix("i_")
	var arch := "res://texturas/c_%s.png" % t
	if t == "madera":
		arch = "res://texturas/madera.png"
	elif t == "roca":
		arch = "res://texturas/pared.png"
	elif t == "hueso":
		arch = "res://texturas/enlucido.png"
	if ResourceLoader.exists(arch):
		m.albedo_texture = _textura(arch)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if OS.has_feature("mobile") else BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if t == "luz" or t == "vidriera" or t == "lava":
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if t == "haz":
		# haces de luz de las vidrieras: suman, no tapan
		m.albedo_texture = load("res://texturas/haz.png")
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = Color(0.5, 0.5, 0.5)
	if t == "agua":
		m.metallic = 0.1
		m.roughness = 0.25
		m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	_mats[nom] = m
	if _noche > 0.0:
		noche(_noche)
	return m


## De noche se encienden las ventanas y las fachadas se adivinan a la luz de los faroles
static func noche(k: float) -> void:
	_noche = k
	for nom: String in _mats:
		var m: StandardMaterial3D = _mats[nom]
		if m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED or m.albedo_texture == null:
			continue
		m.emission_enabled = k > 0.0
		if k <= 0.0:
			continue
		if nom == "casas":
			m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			m.emission_texture = load("res://texturas/c_casas_noche.png")
			m.emission = Color.WHITE
			m.emission_energy_multiplier = 1.5 * k
		else:
			m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			m.emission_texture = m.albedo_texture
			m.emission = Color(1.0, 0.72, 0.46) if nom != "teja" else Color(0.5, 0.6, 1.0)
			m.emission_energy_multiplier = (0.075 if nom != "teja" else 0.03) * k


static func pinta(m: ArrayMesh) -> void:
	for s in m.get_surface_count():
		m.surface_set_material(s, material(m.surface_get_name(s)))


const PARTES := ["ext", "cat", "sub"]

## Pide los modelos en segundo plano (pesan: así la carrera no se para)
static func pedir() -> void:
	_menudas.clear()
	for p: String in PARTES:
		ResourceLoader.load_threaded_request("res://modelos/ciudad_%s.res" % p)
	if _mats.is_empty() and _pedidas.is_empty():
		for t: String in ["teja", "adoquin", "muralla", "sillar", "marmol", "vidriera", "oro", "boveda", "lava", "casas"]:
			var arch := "res://texturas/c_%s.png" % t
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
	return ResourceLoader.load_threaded_get_status("res://modelos/ciudad_%s.res" % p) != ResourceLoader.THREAD_LOAD_IN_PROGRESS


## Tareas cortas para colocar una parte ya leída (una por trozo)
static func obras(t: Node3D, tr: Dictionary, p: String, baja: bool) -> Array:
	if not tr.has("raiz"):
		var raiz := Node3D.new()
		raiz.position = Vector3((tr["o"] as Vector2).x, 0.0, (tr["o"] as Vector2).y)
		raiz.rotation.y = tr["rumbo"]
		t.add_child(raiz)
		tr["raiz"] = raiz
	var r: Resource = ResourceLoader.load_threaded_get("res://modelos/ciudad_%s.res" % p)
	var ms: Array = r.get_meta("mallas")
	var res: Array = []
	for i in ms.size():
		var k: Array = r.get_meta("k%d" % i)
		if baja and (k[0] == "det" or str(k[0]).ends_with("_haz")):
			continue
		res.append(_coloca.bind(tr["raiz"], ms[i], str(k[0])))
	return res


static func _coloca(raiz: Node3D, m: ArrayMesh, grupo: String) -> void:
	var movil := OS.has_feature("mobile")
	pinta(m)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.visibility_range_end = {"ext": 620.0 if movil else 780.0, "det": 70.0 if movil else 130.0, "catdet": 170.0 if movil else 300.0, "cat": 300.0, "cat_haz": 160.0, "sub": 470.0}.get(grupo, 500.0)
	if grupo != "ext" and grupo != "catdet":
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var g := raiz.get_node_or_null(grupo)
	if g == null:
		g = Node3D.new()
		g.name = grupo
		raiz.add_child(g)
	g.add_child(mi)


## La lava corre despacio
static func paso(t: float) -> void:
	if _mats.has("i_lava"):
		(_mats["i_lava"] as StandardMaterial3D).uv1_offset = Vector3(sin(t * 0.13) * 0.04, -t * 0.012, 0.0)
