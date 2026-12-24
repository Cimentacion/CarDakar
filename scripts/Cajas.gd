extends Node3D
## Cajas de poderes: flotan en filas por toda la ruta. Cada jugador ve SOLO las suyas (con los poderes que lleva puestos dando vueltas
## en las caras) y al tocar una le sale uno de los suyos al azar. En pantalla partida cada vista tiene su capa; en online cada aparato
## se hace las de su gente, y lo que viaja por la red es lo de siempre: el poder cuando se usa.

const Neon := preload("res://scripts/Neon.gd")
const Atlas := preload("res://scripts/IconosAtlas.gd")
const CADA := 330.0            # metros entre filas
const PRIMERA := 190.0
const HUECO := 4.8             # entre caja y caja
const LADO := 2.35
const VE := 5                  # filas que se dibujan por delante

static var _mat: ShaderMaterial
static var _malla: ArrayMesh

var carrera: Node3D
var gente: Array = []          # [{c, pool, mm, nodo, fila, cogidas}]
var _sitios := {}              # fila → Array de [posición de la física, base] ([] si ahí no caben)
var _t := 0.0


func montar(car: Node3D, jugadores: Array) -> void:
	carrera = car
	for c: CocheSim in jugadores:
		var pool: Array = c.st.get("poderes", [])
		if c.remoto or pool.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = malla()
		mm.instance_count = VE * 3
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = material()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-1e5, -1e4, -1e5), Vector3(2e5, 2e4, 2e5))
		mi.layers = int(car.capas_vista.get(c, 1))
		add_child(mi)
		gente.append({"c": c, "pool": pool, "mm": mm, "nodo": mi, "cogidas": {}, "ap": c.pos, "pausa": 0.0})


## Dónde van las tres cajas de una fila: siempre en el mismo sitio para la misma carrera
func _fila(n: int) -> Array:
	if _sitios.has(n):
		return _sitios[n]
	var r: Array = []
	var t: Terreno = carrera.terreno
	var rn := RandomNumberGenerator.new()
	rn.seed = hash([carrera.semilla_carrera, "cajas", n])
	var s := PRIMERA + CADA * n + rn.randf_range(-60.0, 60.0)
	var cen := rn.randf_range(-1.0, 1.0)
	for k in [-1.0, 0.0, 1.0]:
		var p: Vector3
		var b := Basis()
		if t.neon:
			var w: float = minf(Neon.ancho(s), 40.0) - 3.0
			var x := clampf(cen * w * 0.5 + k * minf(HUECO, w * 0.45), -w, w)
			p = Vector3(x, 0.0, s)
		elif t.tumba != null:
			p = t.punto(s, cen * 3.0 + k * minf(HUECO, 6.0))
		elif t.costa:
			var i: int = Terreno.Costa.fila(t.ruta, s)
			var of: float = Terreno.Costa.OFF[i]
			# donde la carretera se parte en dos, la fila entera va por uno de los lados
			var x = clampf(cen * 3.6 + k * HUECO, -8.6, 8.6) if of < 0.5 else (1.0 if cen >= 0.0 else -1.0) * of + k * minf(HUECO, 3.6)
			p = t.punto(s, x)
		else:
			var en_torre: bool = not t.torre.is_empty() and s > float(t.torre["a0"]) and s < float(t.torre["a1"])
			p = t.punto(s, k * 3.4 if en_torre else cen * 5.0 + k * HUECO)
		r.append([p, b])
	if not t.neon and not t.costa and t.tumba == null:
		# solo donde el suelo sea de fiar: ni en un barranco ni pegadas a una pared
		var y0: float = r[1][0].y
		for q: Array in r:
			var p: Vector3 = q[0]
			if absf(p.y - y0) > 1.8 or t.normal(p.x, p.z, p.y).y < 0.86 or t.choca_hito(p.x, p.z):
				r = []
				break
	if t.costa and Terreno.Costa.meta(t.ruta) < s + 40.0 or t.tumba != null and t.tumba.meta() < s + 150.0:
		r = []
	if OS.get_environment("PYC_TRAZA") != "":   # TODO-TESTEO
		printerr("CAJA fila %d s=%.0f %s" % [n, s, str(r[1][0]) if not r.is_empty() else "no cabe"])
	_sitios[n] = r
	return r


func paso(dt: float) -> void:
	_t += dt
	for g: Dictionary in gente:
		var c: CocheSim = g["c"]
		var mm: MultiMesh = g["mm"]
		var pool: Array = g["pool"]
		var cog: Dictionary = g["cogidas"]
		var av: float = c.pos.z if carrera.terreno.neon else c.avance
		var n0 := maxi(0, int(floor((av - PRIMERA - 20.0) / CADA)))
		var antes: Vector3 = g["ap"]
		g["ap"] = c.pos
		g["pausa"] = float(g["pausa"]) - dt       # una caja por fila: un coche ancho no se lleva las tres de golpe
		var i := 0
		for n in range(n0, n0 + VE):
			var f := _fila(n)
			for k in 3:
				if k >= f.size() or cog.has(n * 3 + k):
					mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), c.pos))
					i += 1
					continue
				var p: Vector3 = f[k][0]
				var ph := (n * 3 + k) * 1.7
				var alt := 2.05 + 0.25 * sin(_t * 2.1 + ph)
				# ¿la ha tocado? (se mira todo lo recorrido desde el fotograma anterior: a 500 km/h se saltaría la caja)
				var toca := false
				if carrera.corriendo_ya() and c.volcado_t <= 0.0 and float(g["pausa"]) <= 0.0:
					var q := Geometry3D.get_closest_point_to_segment(p, antes, c.pos) if antes.distance_to(c.pos) < 40.0 else c.pos
					toca = Vector2(q.x - p.x, q.z - p.z).length() < maxf(1.0, c.radio_c) + LADO * 0.75 and absf(q.y - p.y) < 3.0 + c.alto_total * 0.3
				if toca and c.coger_poder(pool):
					cog[n * 3 + k] = true
					g["pausa"] = 0.8
					if OS.get_environment("PYC_TRAZA") != "":   # TODO-TESTEO
						printerr("CAJA cogida %d → %s" % [n * 3 + k, str(c.poderes)])
					_revienta(p + Vector3(0, alt, 0), (g["nodo"] as VisualInstance3D).layers)
					mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), c.pos))
					i += 1
					continue
				var b := Basis(Vector3.UP, _t * 1.1 + ph) * Basis(Vector3(1, 0, 0), 0.16 * sin(_t * 1.3 + ph))
				if carrera.terreno.neon:
					var m := Neon.marco(p.z, p.x)
					mm.set_instance_transform(i, Transform3D(m.basis * b, m.origin + m.basis.y * alt))
				else:
					mm.set_instance_transform(i, Transform3D(b, p + Vector3(0, alt, 0)))
				# cada cara enseña uno de tus poderes, y van pasando
				var cual: int = Atlas.MAPA.get(pool[(int(_t * 1.6 + ph) + n + k) % pool.size()], 0)
				mm.set_instance_custom_data(i, Color(cual % Atlas.COLS, cual / Atlas.COLS, fposmod(_t * 1.6 + ph, 1.0), 0))
				i += 1


func _revienta(p: Vector3, capas: int) -> void:
	for q: Array in [[26, 0.20, Color(1.0, 0.62, 0.14)], [18, 0.12, Color(0.75, 0.95, 1.0)]]:
		var e := CPUParticles3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1, 0.7, 0.18) * float(q[1])
		var m := StandardMaterial3D.new()
		m.albedo_color = q[2]
		m.emission_enabled = true
		m.emission = q[2]
		m.emission_energy_multiplier = 0.7
		bm.material = m
		e.mesh = bm
		e.amount = int(q[0])
		e.one_shot = true
		e.explosiveness = 1.0
		e.lifetime = 0.9
		e.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		e.emission_box_extents = Vector3.ONE * LADO * 0.4
		e.spread = 180.0
		e.initial_velocity_min = 4.0
		e.initial_velocity_max = 11.0
		e.angular_velocity_min = -500.0
		e.angular_velocity_max = 500.0
		e.particle_flag_rotate_y = true
		e.gravity = Vector3(0, -14, 0)
		e.layers = capas
		e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(e)
		e.global_position = carrera.M(p)
		e.emitting = true
		get_tree().create_timer(1.4).timeout.connect(e.queue_free)


## Cubo con los cantos achaflanados: UV 0..1 en cada cara; UV2.x = 1 en el marco
static func malla() -> ArrayMesh:
	if _malla == null:
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var u := PackedVector2Array()
		var ix := PackedInt32Array()
		var h := LADO * 0.5
		var i := h - 0.09
		var pon := func(a: Array, nn: Array, uv: Array) -> void:
			var i0 := v.size()
			for k in a.size():
				v.push_back(a[k])
				n.push_back((nn[k] as Vector3).normalized())
				u.push_back(uv[k])
			for k in range(1, a.size() - 1):
				var x = ((a[k] as Vector3) - a[0]).cross((a[k + 1] as Vector3) - a[0])
				ix.append_array(PackedInt32Array([i0, i0 + k + 1, i0 + k] if x.dot(nn[0]) > 0.0 else [i0, i0 + k, i0 + k + 1]))
		var ejes := [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]
		for d: Vector3 in ejes:
			var y := Vector3.UP if absf(d.y) < 0.5 else Vector3.FORWARD
			var x := y.cross(d)
			pon.call([d * h - x * i - y * i, d * h + x * i - y * i, d * h + x * i + y * i, d * h - x * i + y * i], [d, d, d, d], [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)])
		var no := Vector2(-1, -1)
		for a in 3:
			for b in range(a + 1, 3):
				for sa: float in [-1.0, 1.0]:
					for sb: float in [-1.0, 1.0]:
						var da: Vector3 = ejes[a * 2] * sa
						var db: Vector3 = ejes[b * 2] * sb
						var dc: Vector3 = ejes[(3 - a - b) * 2]
						pon.call([da * h + db * i - dc * i, da * h + db * i + dc * i, da * i + db * h + dc * i, da * i + db * h - dc * i], [da + db, da + db, da + db, da + db], [no, no, no, no])
		for sx: float in [-1.0, 1.0]:
			for sy: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					var q := Vector3(sx, sy, sz)
					pon.call([q * Vector3(h, i, i), q * Vector3(i, h, i), q * Vector3(i, i, h)], [q, q, q], [no, no, no])
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_TEX_UV] = u
		arr[Mesh.ARRAY_INDEX] = ix
		_malla = ArrayMesh.new()
		_malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return _malla


static func material() -> ShaderMaterial:
	if _mat == null:
		var s := Shader.new()
		s.code = """
shader_type spatial;
uniform sampler2D iconos : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 casillas = vec2(18.0, 21.0);
varying flat vec3 cual;
void vertex() { cual = INSTANCE_CUSTOM.rgb; }
void fragment() {
	vec3 acero = vec3(0.10, 0.11, 0.13);
	ALBEDO = acero;
	METALLIC = 0.7;
	ROUGHNESS = 0.34;
	if (UV.x >= 0.0) {
		vec2 q = abs(UV - 0.5) * 2.0;
		float borde = max(q.x, q.y);
		float marco = smoothstep(0.84, 0.855, borde);
		// esquinas naranjas de caja de herramientas y un tornillo en cada una
		float esq = step(1.42, q.x + q.y) * marco;
		float tor = 1.0 - smoothstep(0.035, 0.05, length(q - 0.90));
		vec3 m = mix(acero, vec3(1.0, 0.30, 0.02), esq);
		m = mix(m, vec3(0.75), tor);
		// panel de luz: el icono encogiéndose y creciendo al cambiar
		float g = 1.0 + 0.9 * pow(1.0 - min(1.0, cual.z * 5.0), 2.0);
		vec2 u = (UV - 0.5) * 1.22 * g + 0.5;
		vec4 ic = vec4(0.0);
		if (min(u.x, u.y) > 0.01 && max(u.x, u.y) < 0.99) { ic = texture(iconos, (cual.xy + u) / casillas); }
		float r = length(UV - 0.5);
		vec3 fondo = mix(vec3(0.35, 0.95, 1.0), vec3(0.03, 0.22, 0.50), smoothstep(0.0, 0.62, r)) + 0.12 * step(0.86, fract((UV.x + UV.y) * 5.0 - TIME * 0.35));
		vec3 p = mix(fondo, ic.rgb, ic.a);
		ALBEDO = mix(p * 0.35, m, marco);
		EMISSION = mix(p * 1.05, m * esq * 0.8, marco);
		METALLIC = mix(0.0, 0.6 * (1.0 - esq), marco);
		ROUGHNESS = mix(0.12, 0.4, marco);
	}
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION += vec3(1.0, 0.55, 0.15) * f * 0.35;
}
"""
		_mat = ShaderMaterial.new()
		_mat.shader = Datos.cache_shader(s)
		var tx: Texture2D = load("res://texturas/iconos.png")
		_mat.set_shader_parameter("iconos", tx)
		_mat.set_shader_parameter("casillas", Vector2(tx.get_width(), tx.get_height()) / Atlas.LADO)
	return _mat
