extends Node3D
## Poderes de un botón: levadura (te haces gigante), sábana de fantasma, cambiazo, martillo sísmico, meteorito y ola de frío.
## Aquí está lo que se ve y a quién le toca; las consecuencias en cada coche van en CocheSim.recibir().

const M := preload("res://scripts/Malla.gd")
const IDS := ["levadura", "sabana", "cambiazo", "martillo", "meteorito", "frio"]
const DURA_GIGANTE := 8.0
const DURA_FANTASMA := 7.0
const DURA_HIELO := 3.5

var carrera
var _sabanas := {}            # id de coche → nodo
var _hielos := {}
var _aureolas := {}
var _ondas: Array = []        # [nodo, t, duración, radio]
var _mazos: Array = []        # [nodo, coche, t]
static var _mallas := {}
static var _mat_hielo: StandardMaterial3D
static var _mat_sabana: ShaderMaterial
static var _mat_onda: StandardMaterial3D


static func _malla(k: String, hacer: Callable) -> ArrayMesh:
	if not _mallas.has(k):
		var s := M.new()
		hacer.call(s)
		_mallas[k] = s.malla()
	return _mallas[k]


## Llega a todos los aparatos: d = {"que", "dueno", "pos", …}
func usar(c: CocheSim, d: Dictionary) -> void:
	var manda: bool = carrera.armas.autoridad
	match str(d["que"]):
		"levadura":
			c.crece_t = DURA_GIGANTE
		"sabana":
			c.fantasma_t = DURA_FANTASMA
		"cambiazo":
			if manda:
				_cambia(c)
		"mudanza":
			# lo mueve quien lo lleva; los demás ven el destello en los dos sitios
			_destello(d["pos"])
			_destello(c.pos + Vector3(0, 1, 0))
			if not c.remoto:
				c.pos = d["pos"]
				c.yaw = d["yaw"]
				c.vel = d["v"]
				c.vf = (d["v"] as Vector3).dot(c.adelante())
				c.en_suelo = true
				c.ruta_idx = -1
				c.normal_suelo = Vector3.UP
				c.yaw_rate = 0.0
				if c.golf != null:
					c.golf.reinicia()
				if c.rem != null:
					c.rem.soltar_postura()
				if c.es_jugador:
					c.avisar("¡CAMBIAZO!", 1.2)
		"martillo":
			_mazo(c)
			if manda:
				get_tree().create_timer(0.45).timeout.connect(func():
					if is_instance_valid(carrera):
						carrera.en_llano(_temblor.bind(c)))
		"frio":
			_onda(c.pos + Vector3(0, 0.6, 0), 42.0, 0.7, Color(0.55, 0.85, 1.0, 0.85))
			if manda:
				var ids: Array = []
				for o: CocheSim in carrera.coches:
					if o != c and o.volcado_t <= 0.0 and o.pos.distance_squared_to(c.pos) < 42.0 * 42.0 and o.fantasma_t <= 0.0:
						ids.append(o.id)
						carrera.armas._aplicar(o, "hielo", Vector3.ZERO, c.id)
				if not ids.is_empty():
					carrera.armas.crear({"tipo": "poder", "que": "helados", "dueno": c.id, "pos": c.pos, "vel": Vector3.ZERO, "objs": ids})
		"helados":
			for i in d["objs"]:
				carrera.coches[int(i)].hielo_t = DURA_HIELO


## Se cambia por el siguiente que lleva delante
func _cambia(c: CocheSim) -> void:
	var o: CocheSim = null
	for q: CocheSim in carrera.coches:
		if q != c and q.volcado_t <= 0.0 and q.progreso > c.progreso + 2.0 and q.progreso < c.progreso + 700.0 and q.via < 0 and not q.cae and q.en_suelo:
			if o == null or q.progreso > o.progreso:
				o = q
	if o == null or c.via >= 0 or c.cae:
		c.avisar("No hay nadie delante con quien cambiarse", 1.2)
		return
	var r = carrera.terreno.ruta
	var a := {"tipo": "poder", "que": "mudanza", "dueno": c.id, "pos": o.pos + Vector3(0, 0.1, 0), "yaw": r.rumbo(o.avance), "vel": Vector3.ZERO, "v": Vector3(sin(r.rumbo(o.avance)), 0, cos(r.rumbo(o.avance))) * maxf(20.0, o.vf)}
	var b := {"tipo": "poder", "que": "mudanza", "dueno": o.id, "pos": c.pos + Vector3(0, 0.1, 0), "yaw": r.rumbo(c.avance), "vel": Vector3.ZERO, "v": Vector3(sin(r.rumbo(c.avance)), 0, cos(r.rumbo(c.avance))) * maxf(5.0, minf(c.vf, 25.0))}
	carrera.armas.crear(a)
	carrera.armas.crear(b)


func _temblor(c: CocheSim) -> void:
	for o: CocheSim in carrera.coches:
		if o == c or not o.en_suelo or o.volcado_t > 0.0 or o.elev > 1.5:
			continue
		var d := o.pos - c.pos
		d.y = 0.0
		var l := d.length()
		if l < 58.0 and l > 0.1:
			carrera.armas._aplicar(o, "temblor", d / l * lerpf(9.0, 3.0, l / 58.0) + Vector3(0, lerpf(9.5, 4.5, l / 58.0), 0), c.id)


# ------------------------------------------------------------------ lo que se ve

func _destello(p: Vector3) -> void:
	_onda(p, 7.0, 0.45, Color(0.9, 0.5, 1.0, 0.9))
	Armas.Locas.reventar(self, "te", carrera.M(p))


static func _aro() -> ArrayMesh:
	if not _mallas.has("aro"):
		var v := PackedVector3Array()
		var c := PackedColorArray()
		var ix := PackedInt32Array()
		for q in [[0.78, 0.02, 0.0], [0.97, 0.02, 1.0], [1.0, 0.16, 0.0]]:
			for i in 41:
				var a := TAU * i / 40.0
				v.push_back(Vector3(cos(a) * float(q[0]), q[1], sin(a) * float(q[0])))
				c.push_back(Color(1, 1, 1, q[2]))
		for j in 2:
			for i in 40:
				var k := j * 41 + i
				ix.append_array(PackedInt32Array([k, k + 41, k + 1, k + 1, k + 41, k + 42]))
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_INDEX] = ix
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		_mallas["aro"] = m
	return _mallas["aro"]


func _onda(p: Vector3, radio: float, dura: float, col: Color, en: CocheSim = null) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _aro()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_color = col
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_transform = Transform3D(carrera.Neon.marco(p.z, p.x).basis if carrera.terreno.neon and carrera.terreno.plano else (Basis() if en == null else en.base.orthonormalized()), carrera.M(p))
	mi.scale = Vector3.ONE * 0.1
	_ondas.append([mi, 0.0, dura, radio, col.a])


static func mazo(s: RefCounted) -> void:
	# origen en el extremo del mango; la cabeza a 5,5 m
	M.t(s, Vector3(0, 0, 0), Vector3(0, 5.4, 0), 0.17, 0.21, Color(0.95, 0.72, 0.42), 12, M.LISA, M.LISA)
	for y in [0.3, 0.55, 0.8]:
		M.t(s, Vector3(0, y, 0), Vector3(0, float(y) + 0.12, 0), 0.19, 0.19, Color(0.75, 0.12, 0.1), 12, M.CUERO)
	M.t(s, Vector3(0, 5.3, -1.5), Vector3(0, 5.3, 1.5), 0.95, 0.95, Color(0.92, 0.16, 0.12), 24, M.ESMALTE, M.ESMALTE)
	for l in [-1.0, 1.0]:
		M.t(s, Vector3(0, 5.3, l * 1.15), Vector3(0, 5.3, l * 1.4), 1.05, 1.05, Color(1.0, 0.8, 0.15), 24, M.ESMALTE, M.ESMALTE)


func _mazo(c: CocheSim) -> void:
	var n := MeshInstance3D.new()
	n.mesh = _malla("mazo", mazo)
	n.material_override = ModeloCoche.material_rueda()
	add_child(n)
	_mazos.append([n, c, 0.0])


static func sabana(s: RefCounted) -> void:
	# media esfera de tela con el borde a picos, los ojos y la boca. Medio metro de lado: se estira al tamaño del coche
	var n := 30
	var filas := [[0.0, 1.02, 0.02], [0.18, 0.99, 0.35], [0.42, 0.88, 0.62], [0.65, 0.7, 0.8], [0.82, 0.48, 0.93], [0.95, 0.22, 0.99], [1.0, 0.01, 1.0]]
	var pp := PackedVector3Array()
	var tt := PackedVector2Array()
	for j in filas.size():
		for i in n + 1:
			var a := TAU * i / n
			var on := 0.07 * sin(a * 7.0) * (1.0 - float(filas[j][0]))
			pp.push_back(Vector3(cos(a) * (float(filas[j][1]) + on), float(filas[j][2]) - (0.10 * absf(sin(a * 3.5)) if j == 0 else 0.0), sin(a) * (float(filas[j][1]) + on)))
			tt.push_back(M.uv(M.LISA, 0.5, 0.5))
	s.piel(pp, tt, n + 1, filas.size(), Color(0.98, 0.98, 1.0), Vector3(0, 0.5, 1))
	for l in [-1.0, 1.0]:
		M.bola(s, Vector3(l * 0.27, 0.68, 0.70), Vector3(0.11, 0.15, 0.09), Color(0.03, 0.03, 0.05), 12, M.LISA)
	M.bola(s, Vector3(0, 0.44, 0.87), Vector3(0.13, 0.16, 0.07), Color(0.03, 0.03, 0.05), 12, M.LISA)


static func material_sabana() -> ShaderMaterial:
	if _mat_sabana == null:
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode cull_disabled, depth_draw_always;
void vertex() {
	float k = 1.0 - clamp(VERTEX.y, 0.0, 1.0);
	VERTEX.xz *= 1.0 + 0.05 * k * sin(TIME * 7.0 + VERTEX.x * 6.0 + VERTEX.z * 4.0);
	VERTEX.y += 0.05 * k * sin(TIME * 5.0 + VERTEX.x * 5.0);
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ALPHA = 0.78;
	ROUGHNESS = 1.0;
	EMISSION = COLOR.rgb * 0.18;
}
"""
		_mat_sabana = ShaderMaterial.new()
		_mat_sabana.shader = Datos.cache_shader(sh)
	return _mat_sabana


static func cubito(s: RefCounted) -> void:
	# cubito de hielo de 1×1×1 con las esquinas matadas (la base en y = 0)
	M.redonda(s, Vector3(0, 0.5, 0), Vector3(1, 1, 1), 0.09, Color(0.75, 0.92, 1.0))


static func material_hielo() -> StandardMaterial3D:
	if _mat_hielo == null:
		_mat_hielo = StandardMaterial3D.new()
		_mat_hielo.albedo_color = Color(0.62, 0.86, 1.0, 0.45)
		_mat_hielo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat_hielo.roughness = 0.08
		_mat_hielo.metallic_specular = 0.9
		_mat_hielo.rim_enabled = true
		_mat_hielo.rim = 0.8
		_mat_hielo.emission_enabled = true
		_mat_hielo.emission = Color(0.12, 0.25, 0.35)
	return _mat_hielo


func _process(dt: float) -> void:
	if carrera == null:
		return
	dt = minf(dt, 0.05)
	for i in range(_ondas.size() - 1, -1, -1):
		var o: Array = _ondas[i]
		o[1] = float(o[1]) + dt
		var u := float(o[1]) / float(o[2])
		if u >= 1.0:
			(o[0] as Node).queue_free()
			_ondas.remove_at(i)
			continue
		var r := float(o[3]) * (1.0 - pow(1.0 - u, 2.2))
		(o[0] as Node3D).scale = Vector3(maxf(0.1, r), 4.0, maxf(0.1, r))
		((o[0] as MeshInstance3D).material_override as StandardMaterial3D).albedo_color.a = float(o[4]) * (1.0 - u)
	for i in range(_mazos.size() - 1, -1, -1):
		var q: Array = _mazos[i]
		var antes := float(q[2])
		q[2] = antes + dt
		var t := float(q[2])
		var c: CocheSim = q[1]
		if t > 1.3:
			(q[0] as Node).queue_free()
			_mazos.remove_at(i)
			continue
		# sale por encima, coge impulso y pega delante del coche
		var a := lerpf(-0.9, -1.5, smoothstep(0.0, 0.22, t)) if t < 0.25 else lerpf(-1.5, 1.45, pow(clampf((t - 0.25) / 0.2, 0.0, 1.0), 2.0))
		var e := smoothstep(0.0, 0.15, t) * (1.0 - smoothstep(1.0, 1.3, t))
		var tr := c.transformacion()
		(q[0] as Node3D).global_transform = Transform3D((Basis(Vector3.UP, c.yaw) if not carrera.terreno.neon else c.base.orthonormalized()) * Basis(Vector3.RIGHT, a) * Basis.from_scale(Vector3.ONE * maxf(0.02, e)), tr.origin + Vector3(0, minf(c.alto_total, 3.0) * 0.6 + 0.6, 0))
		if antes < 0.45 and t >= 0.45:
			Armas.Son.en("martillo", c.pos, 1.2, 1.0, 260.0)
			var p := c.pos + c.adelante() * 5.5
			if carrera.terreno.neon:
				p = c.pos + c.base.z * 5.5
			else:
				p.y = carrera.terreno.altura(p.x, p.z, p.y) + 0.3
			_onda(p, 58.0, 0.9, Color(1.0, 0.75, 0.35, 0.95), c if carrera.terreno.neon else null)
			_onda(p, 34.0, 0.6, Color(1.0, 0.95, 0.8, 0.9), c if carrera.terreno.neon else null)
			for k in 6:
				Armas.Locas.reventar(self, "vaca", p + Vector3(cos(k) * 2.5, 0.3, sin(k) * 2.5))
			for h: CocheSim in carrera.jugadores_coches:
				if not h.remoto and h.pos.distance_squared_to(p) < 10000.0:
					h.golpe = maxf(h.golpe, 1.0)
					h._son(48.0, 0.35, 0.0)
					h._son(36.0, 0.5, 0.05)
	for c: CocheSim in carrera.coches:
		_viste(c, c.fantasma_t > 0.0, _sabanas, "sabana")
		_viste(c, c.hielo_t > 0.0, _hielos, "hielo")
		_viste(c, c.rezo_t > 0.0, _aureolas, "aureola")
	_pisotones()
	_pinta_estelas(dt)


## Sábana o cubito encima del coche, a su medida
func _viste(c: CocheSim, lleva: bool, lista: Dictionary, que: String) -> void:
	if not lleva:
		if lista.has(c.id):
			if que == "hielo":
				Armas.Locas.reventar(self, "te", c.pos + Vector3(0, 1, 0))
			(lista[c.id] as Node).queue_free()
			lista.erase(c.id)
			if que == "sabana" and c.es_jugador:
				(carrera.visuales[c.jugador]["nodo"] as Node3D).visible = true
		return
	if que == "aureola":
		if not lista.has(c.id):
			var au := MeshInstance3D.new()
			au.mesh = _malla("aureola", load("res://scripts/Papa.gd").aureola)
			au.material_override = Armas.Locas._brillo()
			au.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(au)
			lista[c.id] = au
		var ta := c.transformacion()
		var ra := clampf(c.radio_c * 0.95, 0.6, 2.2) * (1.0 + 0.06 * sin(c.t_vivo * 9.0)) * smoothstep(0.0, 0.2, c.rezo_t)
		(lista[c.id] as Node3D).global_transform = ta * Transform3D(Basis(Vector3.RIGHT, 0.12) * Basis(Vector3.UP, c.t_vivo * 2.0) * Basis.from_scale(Vector3(ra, ra * 1.2, ra)), Vector3(0, clampf(c.alto_total, 1.4, 7.0) + 0.55 + 0.1 * sin(c.t_vivo * 4.0), 0))
		return
	if not lista.has(c.id):
		var mi := MeshInstance3D.new()
		mi.mesh = _malla("sabana", sabana) if que == "sabana" else _malla("cubito", cubito)
		mi.material_override = material_sabana() if que == "sabana" else material_hielo()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if que == "hielo" else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(mi)
		lista[c.id] = mi
		if que == "sabana" and c.es_jugador:
			(carrera.visuales[c.jugador]["nodo"] as Node3D).visible = false
	var n: Node3D = lista[c.id]
	var t := c.transformacion()
	var an := c.radio_c
	var la := c.semi + c.radio_c
	var al := clampf(c.alto_total, 1.4, 6.0)
	if que == "sabana":
		n.global_transform = t * Transform3D(Basis.from_scale(Vector3(an * 1.25, al * 1.12, la * 1.12)), Vector3(0, 0.12 + 0.08 * sin(c.t_vivo * 5.0), 0))
	else:
		n.global_transform = t * Transform3D(Basis.from_scale(Vector3(an * 2.0 + 0.5, al + 0.35, la * 2.0 + 0.5)), Vector3(0, -0.05, 0))


## Los gigantes aplastan a quien pisan
func _pisotones() -> void:
	for c: CocheSim in carrera.jugadores_coches:
		if c.crece_t <= 0.0 or c.talla.x < 1.6:
			continue
		var r := (c.semi + c.radio_c) * c.talla.x
		for o: CocheSim in carrera.coches:
			if o == c or o.aplasta_t > 0.0 or o.crece_t > 0.0 or bool(o.st.get("barco", false)) or o.atraviesa():
				continue
			var d := o.pos - c.pos
			if absf(d.y) < 4.0 and Vector2(d.x, d.z).length() < r:
				o.aplasta_t = 5.0
				if carrera.armas.autoridad:
					carrera.armas._aplicar(o, "yunque", Vector3.ZERO, c.id)
				c._son(70.0, 0.12, 0.0)


# ------------------------------------------------------------------ estelas de humo de los misiles (cinta que se ensancha y se deshace)

var _estelas := {}            # id → {"p": [], "t": [], "vivo": bool, "ancho": a, "dura": s, "col": Color}
var _est_mi: MeshInstance3D


func humo(id: int, p: Vector3, ancho := 0.9, dura := 2.6, col := Color(0.96, 0.95, 0.94)) -> void:
	if not _estelas.has(id):
		_estelas[id] = {"p": PackedVector3Array(), "t": PackedFloat32Array(), "vivo": true, "ancho": ancho, "dura": dura, "col": col}
	p = carrera.M(p)
	var e: Dictionary = _estelas[id]
	var pp: PackedVector3Array = e["p"]
	if not pp.is_empty() and pp[pp.size() - 1].distance_squared_to(p) < 2.2:
		return
	pp.push_back(p)
	var tt: PackedFloat32Array = e["t"]
	tt.push_back(0.0)
	e["p"] = pp
	e["t"] = tt


func corta_humo(id: int) -> void:
	if _estelas.has(id):
		_estelas[id]["vivo"] = false


func _pinta_estelas(dt: float) -> void:
	if _estelas.is_empty():
		if _est_mi != null and (_est_mi.mesh as ArrayMesh).get_surface_count() > 0:
			(_est_mi.mesh as ArrayMesh).clear_surfaces()
		return
	if _est_mi == null:
		_est_mi = MeshInstance3D.new()
		_est_mi.mesh = ArrayMesh.new()
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_est_mi.material_override = m
		_est_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_est_mi.top_level = true
		_est_mi.custom_aabb = AABB(Vector3(-20000, -2000, -20000), Vector3(40000, 5000, 40000))
		add_child(_est_mi)
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var ix := PackedInt32Array()
	var cam: Vector3 = carrera._focos_cam[0] if not carrera._focos_cam.is_empty() else Vector3(0, 100, 0)
	for id in _estelas.keys():
		var e: Dictionary = _estelas[id]
		var pp: PackedVector3Array = e["p"]
		var tt: PackedFloat32Array = e["t"]
		var dura := float(e["dura"])
		for i in tt.size():
			tt[i] += dt
		var q := 0
		while q < tt.size() and tt[q] > dura:
			q += 1
		if q > 0:
			pp = pp.slice(q)
			tt = tt.slice(q)
		e["p"] = pp
		e["t"] = tt
		if pp.size() < 2:
			if not bool(e["vivo"]) or pp.is_empty():
				_estelas.erase(id)
			continue
		var col: Color = e["col"]
		var base := v.size()
		var n := pp.size()
		for i in n:
			var u := tt[i] / dura
			var d := (pp[mini(i + 1, n - 1)] - pp[maxi(i - 1, 0)]).normalized()
			var x := d.cross(cam - pp[i]).normalized()
			# bocanadas: la cinta no es lisa, va a bultos
			var bulto := 1.0 + 0.28 * sin(i * 1.9 + id) + 0.16 * sin(i * 4.3)
			var a := float(e["ancho"]) * (0.3 + 1.7 * sqrt(u)) * bulto
			var o := pp[i] + Vector3(sin(i * 2.7) * 0.5, 0.9 + cos(i * 1.7) * 0.4, cos(i * 3.1) * 0.5) * u
			var al := pow(1.0 - u, 1.4) * smoothstep(0.0, 0.03, u) * 0.9
			for l in [-1.0, -0.45, 0.45, 1.0]:
				var ll := float(l)
				v.push_back(o + x * ll * a)
				var som := lerpf(1.0, 0.72, clampf(0.5 - ll * 0.5 * signf(x.y if absf(x.y) > 0.05 else 1.0), 0.0, 1.0)) * lerpf(1.0, 0.85, u)
				c.push_back(Color(col.r * som, col.g * som, col.b * som, al if absf(ll) < 0.9 else 0.0))
			if i < n - 1:
				var k := base + i * 4
				for j in 3:
					ix.append_array(PackedInt32Array([k + j, k + j + 1, k + j + 4, k + j + 1, k + j + 5, k + j + 4]))
	var am: ArrayMesh = _est_mi.mesh
	am.clear_surfaces()
	if ix.is_empty():
		return
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_INDEX] = ix
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)


# ------------------------------------------------------------------ meteorito (lo mueve Armas.gd)

static func meteoro(s: RefCounted) -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = 9
	M.bola(s, Vector3.ZERO, Vector3(1.7, 1.6, 1.8), Color(0.24, 0.17, 0.14), 14, M.OXIDO)
	for k in 26:
		var a := rn.randf() * TAU
		var y := rn.randf_range(-1.0, 1.0)
		var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
		M.bola(s, d * rn.randf_range(1.35, 1.6), Vector3.ONE * rn.randf_range(0.3, 0.62), Color(0.3, 0.2, 0.16) if k % 3 else Color(1.0, 0.45, 0.08, 0.75), 7, M.OXIDO if k % 3 else M.LISA)
