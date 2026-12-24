extends RefCounted
## La torre: un cilindro de más de mil metros, en ruinas, en el centro de un cráter. Se sube entera por dentro, sala a sala, y cada
## sala se sube de una manera: rampa, montacargas, muro vertical, sacacorchos y cañón. Arriba, un puente roto: se salta y se cae fuera.
## Modelado, luz de dentro y plano hechos de antemano (pruebas/torre/*.py → modelos/torre_*.res).
## Hay varios pisos en el mismo (x, z): todo el que pregunta la altura dice a qué altura está él.
## zt = metros de recorrido desde el borde de fuera del cráter. En planta: X = lateral de la recta de entrada (+ izquierda), Z = su avance.
## El recorrido va por piezas (planot.py): calzada recta, calzada en arco y "vías" (por la pared o por el aire; las mueve Vias.gd).

const ANTES := 100.0            # metros de llano antes del cráter
const RZ0 := -40                # las tablas del recorrido, metro a metro
const RT := 815.0 / TAU         # radio de la rampa
const Z_GIRO := 680.0
const CX := RT                  # eje de la torre
const CZ := Z_GIRO
const RE := 170.0               # radio por fuera y por dentro
const RI := 156.0
const YB := -70.0               # fondo del cráter
const R_CRATER := 520.0
const R_FONDO := 262.0
const BORDE := 27.0
const Z_CARA := 570.0           # fachada
const PISOS := [-70.0, 180.0, 330.0, 485.0, 605.0, 890.0]
const PARTES := ["ext", "in"]

static var _mats := {}
static var _menudas: Array = []          # las pequeñas (gráficos bajos), que lee otro núcleo
static var _pedidas := {}
static var _suelo := PackedFloat32Array()
static var _ancho := PackedFloat32Array()
static var _luz := PackedColorArray()
static var planta_ruta := PackedVector2Array()        # punto y dirección de cada 5 m
static var piezas: Array = []           # [{t, z0, L, p, h, c, R, nom, via}]
static var vias: Array = []             # [{nom, z0, L, P, T, N}]
static var LARGO := 0.0                 # largo del recorrido
static var Z_SALTO := 0.0               # aquí se acaba el puente
static var X_SALTO := 0.0
static var ZP_SALTO := 0.0
static var Z1 := 0.0
static var Z_BOCA := 0.0


static func plano() -> void:
	if not _suelo.is_empty():
		return
	var r: Resource = load("res://modelos/torre_plano.res")
	_ancho = r.get_meta("ancho")
	_luz = r.get_meta("luz")
	planta_ruta = r.get_meta("planta")
	piezas = r.get_meta("piezas")
	vias = r.get_meta("vias")
	for v: Dictionary in vias:
		v["w"] = 0.0
	var u: Dictionary = piezas[-1]
	LARGO = float(u["z0"]) + float(u["L"])
	Z_SALTO = float(u["z0"])
	Z1 = Z_SALTO
	Z_BOCA = Z_SALTO
	X_SALTO = (u["p"] as Vector2).x
	ZP_SALTO = (u["p"] as Vector2).y
	_suelo = r.get_meta("suelo")


static func preparar(tr: Dictionary, ruta: Ruta) -> void:
	plano()
	tr["M"] = float(tr["a0"]) + ANTES
	tr["o"] = ruta.punto(tr["M"], 0.0)
	tr["rumbo"] = ruta.rumbo(tr["M"])
	tr["g"] = PackedFloat32Array([(tr["o"] as Vector2).x, (tr["o"] as Vector2).y, cos(tr["rumbo"]), sin(tr["rumbo"])])


## Segundos de más que da la carrera para poder llegar arriba
static func tiempo_extra(tr: Dictionary) -> float:
	return 0.0 if tr.is_empty() else (70.0 if float(tr["a0"]) < 600.0 else 90.0)


# ------------------------------------------------------------------ forma del suelo

static func _de(a: PackedFloat32Array, z: float) -> float:
	var f := clampf(z - RZ0, 0.0, a.size() - 1.001)
	var i := int(f)
	return lerpf(a[i], a[i + 1], f - i)


## Altura de la pista en ese metro del recorrido
static func suelo(zt: float) -> float:
	return _de(_suelo, zt)


const EMBUDO_Z0 := 340.0          # donde empiezan las dos murallas que llevan a la puerta
## Hasta dónde se puede uno abrir a cada lado antes de la puerta
static func embudo(z: float) -> float:
	return ancho(Z_CARA) + (Z_CARA - clampf(z, EMBUDO_Z0, Z_CARA)) * 0.9


## Medio ancho de la pista (donde están los muretes)
static func ancho(zt: float) -> float:
	return _de(_ancho, zt)


## Del mundo a la planta de la torre
static func planta(tr: Dictionary, x: float, z: float) -> Vector2:
	var g: PackedFloat32Array = tr["g"]
	var dx := x - g[0]
	var dz := z - g[1]
	return Vector2(dx * g[2] - dz * g[3], dx * g[3] + dz * g[2])


## De la planta (X, Z) al mundo
static func mundo(tr: Dictionary, q: Vector2) -> Vector2:
	var g: PackedFloat32Array = tr["g"]
	return Vector2(g[0] + q.x * g[2] + q.y * g[3], g[1] - q.x * g[3] + q.y * g[2])


static var _zt := 0.0           # lo dejan piso() y busca(): metro del recorrido…
static var _lat := 0.0          # …y cuánto a la izquierda del centro
static var _pieza := -1

## Altura del piso que hay debajo de "y" en (x, z), o -INF si ahí no hay torre
static func piso(tr: Dictionary, x: float, z: float, y: float) -> float:
	var g: PackedFloat32Array = tr["g"]
	var dx := x - g[0]
	var dz := z - g[1]
	var X := dx * g[2] - dz * g[3]
	var Z := dx * g[3] + dz * g[2]
	if X < -60.0 or X > CX + RE or Z < CZ - RI - 2.0 or Z > ZP_SALTO + 1.0 or y < YB - 40.0:
		return -INF
	var mejor := -INF
	var dm := INF
	_pieza = -1
	for i in range(0, piezas.size() - 1):
		var p: Dictionary = piezas[i]
		var tipo: int = p["t"]
		if tipo == 2 or y < float(p["y0"]) - 30.0 or y > float(p["y1"]) + 130.0:
			continue
		var a := 0.0
		var l := 0.0
		if tipo == 0:
			var o: Vector2 = p["p"]
			var d: Vector2 = p["d"]
			var ex := X - o.x
			var ez := Z - o.y
			a = ex * d.x + ez * d.y
			l = ex * d.y - ez * d.x
			if a < -3.0 or a > float(p["L"]) + 3.0:
				continue
		else:
			var c: Vector2 = p["c"]
			var R: float = p["R"]
			var ex := X - c.x
			var ez := Z - c.y
			var dd := sqrt(ex * ex + ez * ez)
			l = R - dd
			if absf(l) > 30.0:
				continue
			# ángulo recorrido desde el principio del arco
			a = fposmod(atan2(-ex, -ez) - float(p["a0"]), TAU) * R
			var L: float = p["L"]
			if a > L + 4.0:
				a -= TAU * R
				if a < -4.0:
					continue
			elif a < 6.0 and L > TAU * R - 1.0 and absf(y - _de(_suelo, float(p["z0"]) + a)) > 120.0:
				a += TAU * R          # vuelta entera: el final cae encima del principio
		var zt := float(p["z0"]) + a
		if absf(l) > _de(_ancho, zt) + 6.0:
			continue
		var h := _de(_suelo, zt)
		if h > y + 30.0:
			continue
		var q := absf(y - h)
		if q < dm:
			dm = q
			mejor = h
			_zt = zt
			_lat = l
			_pieza = i
	if mejor > -INF:
		return mejor
	# los suelos de las salas (para lo que se cae)
	var rx := X - CX
	var rz := Z - CZ
	if rx * rx + rz * rz < RI * RI:
		for i in range(PISOS.size() - 1, -1, -1):
			if float(PISOS[i]) < y + 6.0:
				return PISOS[i]
	return -INF


## Busca el punto del recorrido más cercano en 3D (para quien ha perdido el hilo: rebobinados, tele-transportes). Devuelve la distancia
static func busca(tr: Dictionary, pos: Vector3) -> float:
	var q := planta(tr, pos.x, pos.z)
	var dm := INF
	var zt := Z_CARA
	while zt < Z_SALTO:
		var i := mini(int(zt / 5.0), planta_ruta.size() / 2 - 1)
		var c: Vector2 = planta_ruta[i * 2]
		var d := Vector3(q.x - c.x, (pos.y - suelo(zt)) * 1.5, q.y - c.y).length_squared()
		if d < dm:
			dm = d
			_zt = zt
			var v: Vector2 = planta_ruta[i * 2 + 1]
			_lat = (q.x - c.x) * v.y - (q.y - c.y) * v.x
		zt += 5.0
	return sqrt(dm)


## Qué vía toca en ese metro, o -1
static func via_en(zt: float) -> int:
	for i in vias.size():
		var v: Dictionary = vias[i]
		if zt >= float(v["z0"]) and zt < float(v["z0"]) + float(v["L"]):
			return i
	return -1


static func via_nombre(k: int) -> String:
	return str((vias[k] as Dictionary)["nom"])


## Altura del cráter a r metros del centro
static func perfil(r: float) -> float:
	var t := clampf((r - R_FONDO) / (R_CRATER - R_FONDO), 0.0, 1.0)
	var d := YB + (BORDE - YB) * (t * 0.55 + 0.45 * t * t * (3.0 - 2.0 * t))
	var f := BORDE * pow(1.0 - clampf((r - R_CRATER) / 150.0, 0.0, 1.0), 2.0)
	if r < R_CRATER - 22.0:
		return d
	if r > R_CRATER + 22.0:
		return f
	return lerpf(d, f, (r - R_CRATER + 22.0) / 44.0)


## El terreno: el cráter. Devuelve (altura, cuánto es roca, cuánto se puede arrugar)
static func terreno(tr: Dictionary, x: float, z: float, h: float) -> Vector3:
	var p := planta(tr, x, z)
	var r := Vector2(p.x - CX, p.y - CZ).length()
	if r > R_CRATER + 240.0:
		return Vector3(lerpf(h, h * 0.55, smoothstep(R_CRATER + 240.0, R_CRATER + 420.0, r) * (1.0 - smoothstep(120.0, 260.0, absf(p.x - X_SALTO)))), 0.0, 0.0)
	var k := smoothstep(R_CRATER - 10.0, R_CRATER + 235.0, r)
	var pista := 1.0 - smoothstep(48.0, 100.0, absf(p.x)) if p.y < Z_CARA else 0.0
	return Vector3(perfil(r) + h * k * (1.0 - pista * 0.8), (1.0 - smoothstep(R_CRATER + 20.0, R_CRATER + 150.0, r)) * smoothstep(R_FONDO - 60.0, R_FONDO + 40.0, r) * 0.95,
		smoothstep(R_FONDO + 78.0, R_FONDO + 160.0, r) * (1.0 - k) * (1.0 - pista))


## Hasta dónde se puede saltar
static func techo(zt: float) -> float:
	if zt < Z_CARA or zt > Z_SALTO - 130.0:
		return 999.0
	if zt < Z_CARA + 32.0:
		return 32.0
	return 34.0 if zt < Z_GIRO + 815.0 else 70.0


static func bajo_techo(zt: float, _x: float) -> bool:
	return zt > Z_CARA + 3.0 and zt < Z_SALTO - 74.0


## Color de la luz que da en los coches en cada metro (sale de la luz horneada en el suelo)
static func luz(zt: float) -> Color:
	var f := clampf((zt - Z_CARA) / 10.0, 0.0, _luz.size() - 1.001)
	return _luz[int(f)].lerp(_luz[int(f) + 1], f - int(f))


## Que la cámara no se meta en las paredes
static func corrige_camara(tr: Dictionary, p: Vector3) -> Vector3:
	var q := planta(tr, p.x, p.z)
	var c := Vector2(q.x - CX, q.y - CZ)
	var d := c.length()
	if q.y > CZ + 120.0 and q.y < ZP_SALTO + 3.0 and absf(q.x - X_SALTO) < 15.0 and p.y > 780.0:
		# en el puente roto, por encima de las losas: al caer el coche no se mete en la piedra
		return Vector3(p.x, maxf(p.y, suelo(Z_SALTO - maxf(0.0, ZP_SALTO - q.y) - 0.1) + 2.4), p.z)
	if d > RE + 4.0 or p.y < YB:
		return p
	var mueve := Vector2.ZERO
	if q.y < CZ - 12.0 and absf(q.x) < 26.0 and p.y < YB + 60.0:
		mueve.x = clampf(q.x, -13.0, 13.0) - q.x
	elif p.y < float(PISOS[1]) + 30.0 and d > 96.0 and (p.y < float(PISOS[1]) - 4.0 or q.x < 20.0 and q.y < CZ + 8.0):
		mueve = c / d * (clampf(d, 114.5, 146.0) - d)
	elif d > 148.0 and p.y < float(PISOS[5]) - 4.0:
		mueve = c / d * (148.0 - d)
	if mueve == Vector2.ZERO:
		return p
	mueve = mueve.rotated(-float(tr["rumbo"]))
	return Vector3(p.x + mueve.x, p.y, p.z + mueve.y)


## Sitio del recorrido como marco (x = izquierda, y = arriba, z = hacia delante): suelo, muro, sacacorchos o cañón. El montacargas no cuenta: ahí los metros van hacia arriba
static func marco_cam(tr: Dictionary, zt: float) -> Transform3D:
	var k := via_en(zt)
	var de_mas := 0.0
	if k >= 0:
		var v: Dictionary = vias[k]
		if str(v["nom"]) != "montacargas":
			return load("res://scripts/Vias.gd").marco(tr, k, zt - float(v["z0"]))
		var fin := float(v["z0"]) + float(v["L"]) + 0.5
		de_mas = zt - fin
		zt = fin
	var f := maxf(0.0, zt / 5.0)
	var i := clampi(int(f), 0, planta_ruta.size() / 2 - 2)
	var u := clampf(f - i, 0.0, 1.0)
	var p := planta_ruta[i * 2].lerp(planta_ruta[i * 2 + 2], u)
	var d := planta_ruta[i * 2 + 1].lerp(planta_ruta[i * 2 + 3], u).normalized()
	var o := mundo(tr, p)
	var d2 := mundo(tr, p + d) - o
	var t := Vector3(d2.x, 0, d2.y).normalized()
	return Transform3D(Basis(Vector3.UP.cross(t), Vector3.UP, t), Vector3(o.x, suelo(zt), o.y) + t * de_mas)


## Solo se dibuja la sala en la que hay alguien (y la de al lado); desde dentro, la piel de fuera no, y de lejos, solo la mitad que se ve
static func ver(tr: Dictionary, zmin: float, zmax: float) -> void:
	if not tr.has("raiz"):
		return
	for g: Node3D in (tr["raiz"] as Node3D).get_children():
		var n := String(g.name)
		if n == "piel":
			g.visible = zmin < Z_CARA + 22.0 or zmax > Z_ULTIMA
			if g.visible:
				for mi: MeshInstance3D in g.get_children():
					var zc: float = mi.get_meta("zc")
					var v := (zc < CZ + 70.0 or zmax > Z_CARA + 22.0) and (zc > CZ - 70.0 or zmin < Z_SALTO)
					if mi.visible != v:
						mi.visible = v
		elif n.begins_with("s") and n.length() > 1 and n.substr(1, 1).is_valid_int():
			var r: Array = RANGOS[int(n.substr(1, 1))]
			g.visible = zmin < float(r[1]) and zmax > float(r[0])

## de qué metro a qué metro se ve cada sala: 1 rampa, 2 montacargas, 3 muro, 4 sacacorchos, 5 cañón, 6 cima
const RANGOS := [[0, 0], [250.0, 1720.0], [1440.0, 1812.0], [1735.0, 2240.0], [2160.0, 2706.0], [2630.0, 3060.0], [2860.0, 3700.0]]
const Z_ULTIMA := 2900.0


# ------------------------------------------------------------------ caminos

static func carril(cual: int, zt: float) -> float:
	return (1 - clampi(cual, 0, 2)) * minf(ancho(zt) * 0.55, 9.0)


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
	if Datos.graficos_bajos and not _pedidas.has(arch):
		return Datos.tex(arch, 600)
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
			"mosaico": "t_mosaico", "madera": "t_madera", "bronce": "t_bronce", "hierro": "t_bronce", "haz": "haz", "nube": "t_nube"}.get(t, "")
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
		if t == "sombra":          # sombra de contacto en la arena: multiplica lo que hay debajo
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.blend_mode = BaseMaterial3D.BLEND_MODE_MUL
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
			m.disable_fog = true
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
	_menudas.clear()
	for p: String in PARTES:
		ResourceLoader.load_threaded_request("res://modelos/torre_%s.res" % p)
	if _mats.is_empty() and _pedidas.is_empty():
		for t: String in ["t_azulejo", "t_losa", "t_ladrillo", "t_roja", "t_cenefa", "t_mosaico", "t_nube", "t_sillar", "t_escombro", "t_bronce", "t_madera"]:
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
	var det := grupo.ends_with("_det")
	mi.visibility_range_end = 230.0 if det else ({"ext": 1100.0 if movil else 1700.0, "piel": 1350.0 if movil else 1900.0, "casco": 1000.0 if movil else 1500.0, "bruma": 1700.0, "pie": 420.0}.get(grupo, 480.0))
	if not grupo in ["ext", "piel"] or movil:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if grupo == "pad":          # las plataformas del montacargas: las mueve Vias
		var gp := Node3D.new()
		gp.name = "s2_pad"
		raiz.add_child(gp)
		for i in 4:
			var q := mi.duplicate() as MeshInstance3D if i > 0 else mi
			q.set_meta("zc", CZ)
			gp.add_child(q)
		return
	var g := raiz.get_node_or_null(grupo)
	if g == null:
		g = Node3D.new()
		g.name = grupo
		raiz.add_child(g)
	mi.set_meta("zc", m.get_aabb().get_center().z)
	g.add_child(mi)
