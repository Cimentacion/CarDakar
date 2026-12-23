extends Node3D
## Lo que da vida al desierto cerca de la cámara: hierba seca que se mueve con el viento y se aplasta al pasar,
## huellas de ruedas, plantas rodadoras, buitres y rayas de velocidad. Todo en muy pocas llamadas de dibujo.

const M := preload("res://scripts/Malla.gd")
const CELDA := 4.6
const VIDA_H := 11.0           # segundos que aguanta una huella

var terreno: Terreno
var clima: Clima
var _baja := false
var solo_rayas := false        # en el circuito de neón ni hierba ni huellas ni pájaros
var _lado := 20                # celdas de hierba por lado
var _prados: Array = []        # uno por cámara: {mm, mm2, cx, cz}
var _mat_h: ShaderMaterial
var _mat_p: ShaderMaterial
var _hu: MultiMesh
var _mat_hu: ShaderMaterial
var _hu_n := 0
var _rastro := {}              # id de coche -> {l, r}
var _t := 0.0
var _rod: Array = []           # plantas rodadoras
var _mm_rod: MultiMesh
var _mat_av: ShaderMaterial
var _aves: MultiMeshInstance3D
var _rayas: Array = []         # una por cámara: [nodo, material, avance]
var _rng := RandomNumberGenerator.new()


func preparar(t: Terreno, c: Clima, n_cam: int, baja: bool) -> void:
	terreno = t
	clima = c
	_baja = baja
	_rng.seed = t.semilla + 77
	if solo_rayas:
		return
	_lado = 12 if baja else (20 if n_cam <= 2 else 13)
	_mat_h = _shader(SH_HIERBA)
	_mat_p = _shader(SH_HIERBA)
	_mat_p.set_shader_parameter("mueve", 0.0)
	var seca: Color = (t.mapa.get("hierba", Color(0.6, 0.5, 0.31)) as Color)
	_mat_h.set_shader_parameter("tinte", seca)
	_mat_p.set_shader_parameter("tinte", (t.mapa.get("erg", Color(0.7, 0.5, 0.33)) as Color).lerp(Color(0.5, 0.42, 0.36), 0.55))
	for i in n_cam:
		var e := {"cx": 999999, "cz": 999999}
		for q in [["mm", _malla_hierba(), _mat_h], ["mm2", _malla_piedras(), _mat_p]]:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.use_custom_data = true
			mm.mesh = q[1]
			mm.instance_count = _lado * _lado
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.material_override = q[2]
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.custom_aabb = AABB(Vector3(-30000, -500, -30000), Vector3(60000, 2000, 60000))
			add_child(mi)
			e[q[0]] = mm
		_prados.append(e)
	_crear_huellas()
	_crear_rodadoras()
	if clima.tipo != Clima.Tipo.NOCHE and clima.tipo != Clima.Tipo.ARENA:
		_crear_aves()


static func _shader(cod: String) -> ShaderMaterial:
	var s := Shader.new()
	s.code = cod
	var m := ShaderMaterial.new()
	m.shader = Datos.cache_shader(s)
	return m


const SH_HIERBA := """
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform vec2 viento = vec2(3.0, 0.0);
uniform float mueve = 1.0;
uniform vec3 tinte : source_color = vec3(0.7, 0.6, 0.35);
uniform vec4 coches[4];
uniform float lejos = 44.0;
varying vec3 col;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float d = distance(w.xz, CAMERA_POSITION_WORLD.xz);
	float k = 1.0 - smoothstep(lejos * 0.72, lejos, d);
	float h = VERTEX.y;
	VERTEX *= k;
	float f = length(viento);
	vec2 dir = f > 0.01 ? viento / f : vec2(1.0, 0.0);
	float s = clamp(f / 12.0, 0.1, 1.3);
	vec2 dobla = dir * (0.12 * s + sin(TIME * (2.0 + 4.0 * s) + INSTANCE_CUSTOM.r * 6.28 + w.x * 0.3) * 0.1 * s);
	float piso = 0.0;
	for (int i = 0; i < 4; i++) {
		vec2 q = w.xz - coches[i].xz;
		float a = (1.0 - smoothstep(1.0, 2.4, length(q))) * step(abs(w.y - coches[i].y), 1.5) * coches[i].w;
		dobla += normalize(q + vec2(0.001)) * a * 0.7;
		piso = max(piso, a);
	}
	vec3 wd = vec3(dobla.x, -piso * 0.55, dobla.y) * h * mueve;
	VERTEX += (transpose(mat3(MODEL_MATRIX)) * wd) / max(dot(MODEL_MATRIX[1].xyz, MODEL_MATRIX[1].xyz), 0.01);
	col = COLOR.rgb * tinte * (0.82 + 0.36 * INSTANCE_CUSTOM.g);
	NORMAL = mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.65 * mueve);
}
void fragment() {
	ALBEDO = col;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = 1.0;
}
"""


## Mata de esparto: hojas finas que salen del centro y se curvan
func _malla_hierba() -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var hojas := 11 if _baja else 20
	for k in hojas:
		var a := TAU * k / hojas + r.randf() * 0.5
		var d := Vector3(cos(a), 0, sin(a))
		var l := Vector3(-d.z, 0, d.x) * r.randf_range(0.014, 0.027)
		var alto := r.randf_range(0.32, 0.72)
		var ab := r.randf_range(0.16, 0.5)
		var p0 := d * 0.05
		var p1 := d * (0.05 + ab * 0.35) + Vector3(0, alto * 0.65, 0)
		var p2 := d * (0.05 + ab) + Vector3(0, alto * r.randf_range(0.75, 1.0), 0)
		var c0 := Color(0.5, 0.46, 0.4)
		var c1 := Color(0.95, 0.93, 0.85)
		var c2 := Color(1.1, 1.06, 0.95)
		for q in [[p0 - l, c0], [p0 + l, c0], [p1 + l * 0.8, c1], [p0 - l, c0], [p1 + l * 0.8, c1], [p1 - l * 0.8, c1], [p1 - l * 0.8, c1], [p1 + l * 0.8, c1], [p2, c2]]:
			v.push_back(q[0])
			c.push_back(q[1])
			n.push_back(d)
	return _junta(v, n, c)


## Puñado de piedras con caras planas
func _malla_piedras() -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var r := RandomNumberGenerator.new()
	r.seed = 9
	for k in (3 if _baja else 5):
		var ce := Vector3(r.randf_range(-0.9, 0.9), 0.0, r.randf_range(-0.9, 0.9)) * (0.0 if k == 0 else 1.0)
		var t := r.randf_range(0.1, 0.2) if k > 0 else 0.3
		piedra(v, n, c, ce, t, r, 5)
	return _junta(v, n, c)


static func piedra(v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, ce: Vector3, t: float, r: RandomNumberGenerator, lados: int) -> void:
	var aro: Array = []
	var aro2: Array = []
	for i in lados:
		var a := TAU * i / lados + r.randf() * 0.4
		var q := r.randf_range(0.8, 1.2) * t
		aro.append(ce + Vector3(cos(a) * q, -t * 0.25, sin(a) * q))
		aro2.append(ce + Vector3(cos(a + 0.2) * q * 0.78, t * r.randf_range(0.35, 0.6), sin(a + 0.2) * q * 0.78))
	var cima := ce + Vector3(r.randf_range(-0.2, 0.2) * t, t * r.randf_range(0.62, 0.85), r.randf_range(-0.2, 0.2) * t)
	for i in lados:
		var j := (i + 1) % lados
		for tri in [[aro[i], aro[j], aro2[j]], [aro[i], aro2[j], aro2[i]], [aro2[i], aro2[j], cima]]:
			var nn: Vector3 = ((tri[1] as Vector3) - tri[0]).cross((tri[2] as Vector3) - tri[0]).normalized()
			if nn.dot((tri[0] + tri[1] + tri[2]) / 3.0 - ce) < 0.0:
				nn = -nn
			var tono := r.randf_range(0.82, 1.1) * (0.8 + 0.3 * maxf(0.0, nn.y))
			for q in 3:
				v.push_back(tri[q])
				n.push_back(nn)
				c.push_back(Color(tono, tono * 0.98, tono * 0.95))


static func _junta(v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


## Rejilla en anillo: solo se recolocan las filas nuevas al avanzar
func _mover_prado(e: Dictionary, f: Vector3) -> void:
	var cx := int(floor(f.x / CELDA)) - _lado / 2
	var cz := int(floor(f.z / CELDA)) - _lado / 2
	if cx == int(e["cx"]) and cz == int(e["cz"]):
		return
	var ox: int = e["cx"]
	var oz: int = e["cz"]
	e["cx"] = cx
	e["cz"] = cz
	for i in _lado:
		for j in _lado:
			var x := cx + i
			var z := cz + j
			if x >= ox and x < ox + _lado and z >= oz and z < oz + _lado:
				continue
			_plantar(e, x, z)


func _plantar(e: Dictionary, x: int, z: int) -> void:
	var k := posmod(x, _lado) * _lado + posmod(z, _lado)
	var h := hash(Vector3i(x, z, terreno.semilla))
	var a := float(h & 0xFF) / 255.0
	var b := float((h >> 8) & 0xFF) / 255.0
	var c := float((h >> 16) & 0xFF) / 255.0
	var d := float((h >> 24) & 0x7F) / 127.0
	var px := (x + a) * CELDA
	var pz := (z + b) * CELDA
	var nada := Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(px, -900, pz))
	var hierba := false
	var piedras := false
	var y := 0.0
	var m := terreno.muestra(px, pz)
	var tipo := terreno.tramos.b_tipo if terreno.tramos.b_peso > 0.35 else Tramos.NINGUNO
	var campo := terreno.n_zona2.get_noise_2d(px * 3.0, pz * 3.0) * 0.5 + 0.5      # manchas de más y de menos
	if not tipo in [Tramos.TORRE, Tramos.CIUDAD, Tramos.CUEVA, Tramos.FABRICAS, Tramos.AERODROMO, Tramos.OASIS, Tramos.ACANTILADO, Tramos.CORNISA, Tramos.PANTANO] and m.x > Tramos.NIVEL_AGUA + 0.4:
		y = m.x
		var p := (0.75 if m.y < 0.5 else 0.28) * smoothstep(0.25, 0.7, campo) + (0.35 if tipo == Tramos.RIO else 0.0)
		hierba = c < p
		piedras = not hierba and d < (0.42 if m.y < 0.5 else 0.08)
		if hierba or piedras:
			# en la pista no crece nada, y en lo empinado tampoco
			if absf(terreno.ruta.proyectar(px, pz).y) < 4.6 or absf(terreno.altura(px + 1.0, pz) - y) > 0.8:
				hierba = false
				piedras = false
	var col := Color.WHITE
	if terreno.tramos.b_tipo == Tramos.VALLE and terreno.tramos.b_peso > 0.35:
		# prado: hierba verde y espesa fuera de la carretera
		var la := absf(terreno.ruta.proyectar(px, pz).y)
		hierba = la > 10.6 and c < 0.96
		piedras = false
		y = m.x
		col = Color(0.42, 0.86, 0.4).lerp(Color(0.7, 0.98, 0.5), d)
	var t := (0.5 + 0.6 * d)
	var ba := Basis(Vector3.UP, c * 40.0)
	(e["mm"] as MultiMesh).set_instance_transform(k, Transform3D(ba.scaled(Vector3(t, t, t)), Vector3(px, y - 0.03, pz)) if hierba else nada)
	(e["mm2"] as MultiMesh).set_instance_transform(k, Transform3D(ba.scaled(Vector3(t, t, t)), Vector3(px, y, pz)) if piedras else nada)
	for q in ["mm", "mm2"]:
		(e[q] as MultiMesh).set_instance_color(k, col)
		(e[q] as MultiMesh).set_instance_custom_data(k, Color(a, b, 0, 0))


# ------------------------------------------------------------------ huellas

const SH_HUELLA := """
shader_type spatial;
render_mode unshaded, blend_mul, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
uniform float ahora = 0.0;
varying float fza;
varying float dibujo;
void vertex() {
	// acercarla al ojo en su misma línea de visión: se ve igual y nunca pelea con el suelo
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz * 0.985;
	float vida = clamp(1.0 - (ahora - INSTANCE_CUSTOM.r) / 11.0, 0.0, 1.0);
	fza = INSTANCE_CUSTOM.g * smoothstep(0.0, 0.5, vida) * (1.0 - smoothstep(45.0, 75.0, -VERTEX.z));
	dibujo = INSTANCE_CUSTOM.b;
}
void fragment() {
	float x = abs(UV.x * 2.0 - 1.0);
	float borde = 1.0 - smoothstep(0.6, 1.0, x);
	// de cerca se ve el dibujo del taco; de lejos se funde para que no parpadee
	float p = UV.y * dibujo + x * 0.5;
	float f = abs(fract(p) - 0.5) * 2.0;
	float taco = mix(0.8, 0.55 + 0.45 * smoothstep(0.35, 0.65, f), 1.0 - smoothstep(0.15, 0.5, fwidth(p)));
	float a = fza * borde * taco;
	ALBEDO = vec3(1.0) - a * vec3(0.5, 0.52, 0.5);
}
"""


func _crear_huellas() -> void:
	_mat_hu = _shader(SH_HUELLA)
	_hu = MultiMesh.new()
	_hu.transform_format = MultiMesh.TRANSFORM_3D
	_hu.use_custom_data = true
	var q := ArrayMesh.new()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.5, 0, 0), Vector3(0.5, 0, 0), Vector3(0.5, 0, 1), Vector3(-0.5, 0, 1)])
	a[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
	a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	q.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	_hu.mesh = q
	_hu.instance_count = 420 if _baja else 1100
	for i in _hu.instance_count:
		_hu.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0, -900, 0)))
		_hu.set_instance_custom_data(i, Color(-100, 0, 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _hu
	mi.material_override = _mat_hu
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-30000, -500, -30000), Vector3(60000, 2000, 60000))
	add_child(mi)


## Deja las marcas de las ruedas de atrás. ruedas = posiciones en el coche, ancho = de la goma
func huella(c: CocheSim, tr: Transform3D, ruedas: Array, ancho: float, tramo := 1.3) -> void:
	if solo_rayas:
		return
	if ruedas.is_empty() or not c.en_suelo or c.volcado_t > 0.0:
		_rastro.erase(c.id)
		return
	var e = _rastro.get(c.id)
	if e == null:
		e = {}
		_rastro[c.id] = e
	# frenando a fondo, derrapando o patinando se marca mucho más
	var fuerza := 0.26 + 0.26 * c.en_arena + 0.4 * maxf(c.frenando, clampf(c.derrape / 5.0, 0.0, 1.0)) + (0.3 if c.patina else 0.0)
	if c.asfalto:
		fuerza = 0.75 * maxf(c.frenando, clampf(c.derrape / 5.0, 0.0, 1.0)) + (0.5 if c.patina else 0.0)
		if fuerza < 0.12:
			_rastro.erase(c.id)
			return
	var zt := 1e9
	for p: Vector3 in ruedas:
		zt = minf(zt, p.z)
	for i in ruedas.size():
		var p: Vector3 = ruedas[i]
		if p.z > zt + 0.05:
			continue
		var w := tr * Vector3(p.x, 0, p.z)
		w.y = terreno.altura(w.x, w.z, c.pos.y) + 0.025
		if not e.has(i):
			e[i] = w
			continue
		var a: Vector3 = e[i]
		var d := w - a
		var l := d.length()
		if l < tramo:
			continue
		e[i] = w
		if l > tramo * 4.0:
			continue
		var x := d.cross(Vector3.UP).normalized()
		_hu.set_instance_transform(_hu_n, Transform3D(Basis(x * ancho, d.cross(x).normalized(), d * 1.005), a))
		_hu.set_instance_custom_data(_hu_n, Color(_t, clampf(fuerza, 0.0, 1.0), roundf(l / 0.15), 0))
		_hu_n = (_hu_n + 1) % _hu.instance_count


# ------------------------------------------------------------------ plantas rodadoras

func _crear_rodadoras() -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var r := RandomNumberGenerator.new()
	r.seed = 3
	# ovillo de ramas: arcos finos por la superficie de una bola
	for k in (14 if _baja else 26):
		var eje := Vector3(r.randf() - 0.5, r.randf() - 0.5, r.randf() - 0.5).normalized()
		var u := eje.cross(Vector3(0.3, 1, 0.2)).normalized()
		var w := eje.cross(u)
		var ra := r.randf_range(0.6, 1.0)
		var a0 := r.randf() * TAU
		for j in 6:
			var a := a0 + j * 0.5
			var b := a + 0.5
			var p := (u * cos(a) + w * sin(a)) * ra
			var q := (u * cos(b) + w * sin(b)) * ra
			var g := eje * 0.035
			var tono := r.randf_range(0.7, 1.1)
			for x in [p - g, p + g, q + g, p - g, q + g, q - g]:
				v.push_back(x)
				n.push_back((x as Vector3).normalized())
				c.push_back(Color(0.6 * tono, 0.46 * tono, 0.27 * tono))
	_mm_rod = MultiMesh.new()
	_mm_rod.transform_format = MultiMesh.TRANSFORM_3D
	_mm_rod.use_colors = true
	_mm_rod.mesh = _junta(v, n, c)
	_mm_rod.instance_count = 4 if _baja else 9
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _mm_rod
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	mi.custom_aabb = AABB(Vector3(-30000, -500, -30000), Vector3(60000, 2000, 60000))
	add_child(mi)
	for i in _mm_rod.instance_count:
		_mm_rod.set_instance_color(i, Color.WHITE)
		_mm_rod.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0, -900, 0)))
		_rod.append({"p": Vector3.ZERO, "v": Vector3.ZERO, "b": Basis(), "r": _rng.randf_range(0.35, 0.7), "viva": false})


func _mover_rodadoras(dt: float, focos: Array, coches: Array) -> void:
	if focos.is_empty():
		return
	var w := clima.viento
	var wn := w.normalized() if w.length() > 0.5 else Vector2(1, 0)
	for i in _rod.size():
		var e: Dictionary = _rod[i]
		var p: Vector3 = e["p"]
		var f: Vector3 = focos[i % focos.size()]
		if not e["viva"] or p.distance_squared_to(f) > 90.0 * 90.0:
			# nace a barlovento, fuera de la vista cercana
			var lat := Vector2(-wn.y, wn.x) * _rng.randf_range(-55.0, 55.0)
			var q := Vector2(f.x, f.z) - wn * _rng.randf_range(35.0, 75.0) + lat
			p = Vector3(q.x, terreno.altura(q.x, q.y) + 0.5, q.y)
			e["v"] = Vector3(wn.x, 0, wn.y) * 3.0
			e["viva"] = p.y > Tramos.NIVEL_AGUA + 0.8 and not terreno.tramos.b_tipo in [Tramos.TORRE, Tramos.CUEVA, Tramos.OASIS, Tramos.VALLE, Tramos.CIUDAD]
			if not e["viva"]:
				continue
		var v: Vector3 = e["v"]
		var r: float = e["r"]
		var emp := maxf(w.length(), 4.0)
		v.x = lerpf(v.x, wn.x * emp * 0.9, dt * 0.7)
		v.z = lerpf(v.z, wn.y * emp * 0.9, dt * 0.7)
		v.y -= 7.0 * dt
		for c: CocheSim in coches:
			var d := p - c.pos
			if d.length_squared() < 6.5 and c.vel.length_squared() > 9.0:
				v = c.vel * 0.8 + Vector3(_rng.randf_range(-3, 3), 4.0, _rng.randf_range(-3, 3))
		p += v * dt
		var h := terreno.altura(p.x, p.z, p.y) + r * 0.85
		if p.y < h:
			p.y = h
			v.y = absf(v.y) * 0.45 + _rng.randf_range(0.3, 1.8)
		e["p"] = p
		e["v"] = v
		var eje := Vector3(v.z, 0, -v.x)
		var l := eje.length()
		if l > 0.1:
			e["b"] = (Basis(eje / l, l / r * dt) * (e["b"] as Basis)).orthonormalized()
		_mm_rod.set_instance_transform(i, Transform3D((e["b"] as Basis).scaled(Vector3(r, r, r)), p))


# ------------------------------------------------------------------ buitres

const SH_AVES := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform vec3 centro = vec3(0.0);
void vertex() {
	// cada uno da vueltas en su térmica, planeando y aleteando de vez en cuando
	float f = INSTANCE_CUSTOM.r * 6.28;
	float a = TIME * (0.16 + 0.1 * INSTANCE_CUSTOM.g) + f;
	float r = 14.0 + 26.0 * INSTANCE_CUSTOM.b;
	float aleteo = smoothstep(0.2, 0.7, sin(TIME * 0.5 + f * 3.0)) * sin(TIME * 7.0 + f) * 0.5 + 0.12;
	vec3 p = VERTEX;
	p.y += abs(p.x) * aleteo;
	float gi = -0.45;
	p.xy = vec2(p.x * cos(gi) - p.y * sin(gi), p.x * sin(gi) + p.y * cos(gi));
	vec2 t = vec2(cos(a), sin(a));
	vec3 w = vec3(p.x * t.x - p.z * t.y, p.y, p.x * t.y + p.z * t.x);
	VERTEX = w * 1.5 + vec3(t.x * r, INSTANCE_CUSTOM.g * 16.0, t.y * r) + centro;
}
void fragment() { ALBEDO = vec3(0.07, 0.055, 0.05); }
"""


func _crear_aves() -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	for l in [-1.0, 1.0]:
		for q in [Vector3(l * 0.12, 0, 0.35), Vector3(l * 1.0, 0, 0.3), Vector3(l * 0.12, 0, -0.2), Vector3(l * 1.0, 0, 0.3), Vector3(l * 0.95, 0, -0.12), Vector3(l * 0.12, 0, -0.2),
				Vector3(l * 1.0, 0, 0.3), Vector3(l * 1.75, 0, 0.0), Vector3(l * 0.95, 0, -0.12), Vector3(0, 0, 0.7), Vector3(l * 0.13, 0, 0.3), Vector3(0, 0, -0.8), Vector3(l * 0.13, 0, 0.3), Vector3(l * 0.22, 0, -0.75), Vector3(0, 0, -0.8)]:
			v.push_back(q)
			n.push_back(Vector3.UP)
			c.push_back(Color.WHITE)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _junta(v, n, c)
	mm.instance_count = 7
	for i in 7:
		mm.set_instance_transform(i, Transform3D())
		mm.set_instance_custom_data(i, Color(_rng.randf(), _rng.randf(), _rng.randf(), 0))
	_mat_av = _shader(SH_AVES)
	_aves = MultiMeshInstance3D.new()
	_aves.multimesh = mm
	_aves.material_override = _mat_av
	_aves.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_aves.custom_aabb = AABB(Vector3(-30000, -500, -30000), Vector3(60000, 2000, 60000))
	add_child(_aves)


var _c_aves := Vector3.INF


# ------------------------------------------------------------------ rayas de velocidad (pegadas a cada cámara)

const SH_RAYAS := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float avance = 0.0;
uniform float fza = 0.0;
uniform float largo = 1.0;
uniform vec3 tinte : source_color = vec3(1.0, 0.93, 0.8);
varying float a;
void vertex() {
	float an = INSTANCE_CUSTOM.r * 6.2832;
	float r = 2.6 + 4.6 * INSTANCE_CUSTOM.g;
	float t = fract(INSTANCE_CUSTOM.b + avance / 46.0);
	vec2 d = vec2(cos(an), sin(an) * 0.72);
	vec3 p = vec3(d * r, -46.0 * (1.0 - t) + VERTEX.z * largo * (0.7 + INSTANCE_CUSTOM.a));
	p.xy += vec2(-d.y, d.x) * VERTEX.x * 0.022;
	VERTEX = p;
	a = fza * smoothstep(0.0, 0.35, t) * (1.0 - smoothstep(0.86, 1.0, t)) * (0.35 + 0.65 * INSTANCE_CUSTOM.a);
}
void fragment() {
	ALBEDO = tinte;
	ALPHA = a * sin(UV.y * 3.1416);
}
"""


func rayas_en(cam: Camera3D, capa: int) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q := ArrayMesh.new()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.5, 0, 0), Vector3(0.5, 0, 0), Vector3(0.5, 0, -1), Vector3(-0.5, 0, -1)])
	a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	q.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	mm.mesh = q
	mm.instance_count = 22 if _baja else 44
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D())
		mm.set_instance_custom_data(i, Color(_rng.randf(), _rng.randf(), _rng.randf(), _rng.randf()))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var m := _shader(SH_RAYAS)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-60, -60, -60), Vector3(120, 120, 120))
	mi.layers = capa
	mi.visible = false
	cam.add_child(mi)
	_rayas.append([mi, m, 0.0])


## v = velocidad en m/s, extra = nitro y demás empujones
func velocidad(i: int, v: float, extra: float, dt: float) -> void:
	if i >= _rayas.size():
		return
	var e: Array = _rayas[i]
	var f := smoothstep(24.0, 72.0, v) * 0.75 + extra * 0.3
	(e[0] as Node3D).visible = f > 0.02
	e[2] = fmod(float(e[2]) + v * dt * 1.25, 46000.0)
	if f > 0.02:
		var m: ShaderMaterial = e[1]
		m.set_shader_parameter("avance", e[2])
		m.set_shader_parameter("fza", f)
		m.set_shader_parameter("largo", 0.8 + v * 0.055)


# ------------------------------------------------------------------ cada cuadro

func paso(dt: float, focos: Array, jugadores: Array, coches: Array) -> void:
	if solo_rayas:
		return
	_t += dt
	_mat_hu.set_shader_parameter("ahora", _t)
	for i in mini(focos.size(), _prados.size()):
		_mover_prado(_prados[i], focos[i])
	var cs := PackedVector4Array()
	for i in 4:
		if i < jugadores.size():
			var c: CocheSim = jugadores[i]
			cs.push_back(Vector4(c.pos.x, c.pos.y, c.pos.z, 1.0 if c.en_suelo else 0.0))
		else:
			cs.push_back(Vector4(0, -999, 0, 0))
	_mat_h.set_shader_parameter("coches", cs)
	_mat_h.set_shader_parameter("viento", clima.viento)
	_mover_rodadoras(dt, focos, coches)
	if _aves != null and not focos.is_empty():
		var f: Vector3 = focos[0]
		if _c_aves == Vector3.INF or Vector2(_c_aves.x - f.x, _c_aves.z - f.z).length() > 420.0:
			var de := Vector3(terreno.dir.x, 0, terreno.dir.z) if _c_aves == Vector3.INF else (f - _c_aves).normalized()
			_c_aves = f + de.rotated(Vector3.UP, _rng.randf_range(-0.5, 0.5)) * 210.0
			_c_aves.y = terreno.altura(_c_aves.x, _c_aves.z) + 42.0
			_mat_av.set_shader_parameter("centro", _c_aves)
