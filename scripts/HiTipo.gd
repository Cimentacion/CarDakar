extends Node3D
## MODO HISTORIA: la gente. Un cuerpo de una pieza con esqueleto y su propia textura (pruebas/historia/gente.py). Cero en los pies, mira a +z.

const Mo := preload("res://scripts/HiModelos.gd")
const QUIEN := ["viajero", "veterano", "mecanico"]
const CAMISAS := [Color(1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0), Color(0.62, 0.86, 1.35), Color(1.35, 1.12, 0.52), Color(0.7, 1.2, 0.8)]
const ALTO := 1.82
## hueso → [padre, dónde va desde su padre]
const HUESOS := [["cadera", "", Vector3(0, 0.96, 0)], ["torso", "cadera", Vector3(0, 0.10, 0)], ["pecho", "torso", Vector3(0, 0.18, -0.01)], ["cabeza", "pecho", Vector3(0, 0.25, -0.01)],
	["brazo_i", "pecho", Vector3(0.176, 0.19, -0.008)], ["ante_i", "brazo_i", Vector3(0, -0.285, 0)], ["mano_i", "ante_i", Vector3(0, -0.255, 0)],
	["brazo_d", "pecho", Vector3(-0.176, 0.19, -0.008)], ["ante_d", "brazo_d", Vector3(0, -0.285, 0)], ["mano_d", "ante_d", Vector3(0, -0.255, 0)],
	["muslo_i", "cadera", Vector3(0.095, -0.035, 0)], ["pierna_i", "muslo_i", Vector3(0.004, -0.425, 0.004)], ["pie_i", "pierna_i", Vector3(0.003, -0.40, 0)],
	["muslo_d", "cadera", Vector3(-0.095, -0.035, 0)], ["pierna_d", "muslo_d", Vector3(-0.004, -0.425, 0.004)], ["pie_d", "pierna_d", Vector3(-0.003, -0.40, 0)]]
const ABRE := 0.733038          # los brazos se esculpen abiertos 42 grados

static var _sombra: StandardMaterial3D
static var _gente: Resource
static var _mallas := {}
static var _pocas := {}
static var _sh: Shader
static var _pieles := {}
var es: Skeleton3D
var mi: MeshInstance3D
var so: MeshInstance3D
var arma: Node3D
var modo := "anda"          # anda, empuja, carga, aire, ataca, apunta, cae, muerto, zombi, muerde
var vel := 0.0          # metros por segundo hacia delante (con signo)
var mira := 0.0          # cabeceo de la cabeza
var golpe := 0.0          # 0..1: por dónde va el garrotazo
var _f := 0.0          # fase del paso
var _k := {}          # lo que se va suavizando
var _n := {}          # hueso → número
var _t := 0.0
var _arma_t := Transform3D()
var _suelta_arma := false
var raro := 0.0          # a cada zombi le falla una cosa distinta (0..1)
var largo := false          # el arma se coge con las dos manos
var carga := 0.0          # segundos que lleva recargando (para mover las manos)
var _lejos := false
var _des := 0.0
var _que := ""


static func suelta() -> void:
	_gente = null
	_mallas.clear()
	_pocas.clear()
	_pieles.clear()
	_sh = null


static func _res() -> Resource:
	if _gente == null:
		_gente = load("res://modelos/hi_gente.res")
	return _gente


## La piel de uno: el mismo material de las cosas sueltas, pero con su textura; el alfa dice dónde se tiñe la ropa
static func piel(que: String, tinta := Color.WHITE) -> ShaderMaterial:
	return piel_de(que, _res().get_meta(que)["piel"], tinta)


static func piel_de(que: String, foto: PackedByteArray, tinta := Color.WHITE, lado := 512) -> ShaderMaterial:
	if _sh == null:
		var b: ShaderMaterial = Mo.material("suelto", Datos.graficos_bajos)
		var s := Shader.new()
		s.code = b.shader.code.replace("uniform sampler2DArray capas : ", "uniform sampler2D piel : source_color_no, ").replace("source_color_no, ", "").replace("vec4 t = texture(capas, vec3(UV, mate.x));", "vec4 t = texture(piel, UV);") \
			.replace("claro(t.rgb) * tin.rgb * tinta.rgb", "claro(t.rgb) * mix(vec3(1.0), tinta.rgb, max(0.0, t.a - 0.063) * 1.067)").replace("mate = vec3(floor(CUSTOM0.x * 255.0 + 0.5), CUSTOM0.y, CUSTOM0.z);", "mate = vec3(0.0, CUSTOM0.y, 0.0);").replace("#ifdef BUENO\n	if (dentro", "#ifdef NUNCA\n	if (dentro")
		_sh = Datos.cache_shader(s)
	if not _pieles.has(que):
		var i := Image.new()
		i.load_webp_from_buffer(foto)
		if (Datos.graficos_bajos or Datos.compatible) and i.get_width() > lado:
			i.resize(lado, lado, Image.INTERPOLATE_BILINEAR)
		i.generate_mipmaps()
		_pieles[que] = ImageTexture.create_from_image(i)
	var m := ShaderMaterial.new()
	m.shader = _sh
	m.set_shader_parameter("piel", _pieles[que])
	m.set_shader_parameter("tinta", Vector4(tinta.r, tinta.g, tinta.b, 1.0))
	return m


static func _malla(que: String) -> ArrayMesh:
	if not _mallas.has(que):
		var d: Dictionary = _res().get_meta(que)
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d["a"], [], d["lod"], Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		m.custom_aabb = AABB(Vector3(-1.1, -0.4, -1.1), Vector3(2.2, 2.7, 2.2))
		_mallas[que] = m
	return _mallas[que]


## La de lejos: solo los vértices que usa el tercer nivel de detalle (mover huesos cuesta por vértice, no por triángulo)
static func _malla_poca(que: String) -> ArrayMesh:
	if not _pocas.has(que):
		var d: Dictionary = _res().get_meta(que)
		var a: Array = d["a"]
		var ks: Array = (d["lod"] as Dictionary).keys()
		ks.sort()
		var t: PackedInt32Array = d["lod"][ks[mini(1, ks.size() - 1)]]
		var nv: int = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var va := PackedInt32Array()
		va.resize(nv)
		va.fill(-1)
		var us := PackedInt32Array()
		var t2 := PackedInt32Array()
		t2.resize(t.size())
		for i in t.size():
			var q := t[i]
			if va[q] < 0:
				va[q] = us.size()
				us.append(q)
			t2[i] = va[q]
		var o := []
		o.resize(Mesh.ARRAY_MAX)
		for w in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_COLOR, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS, Mesh.ARRAY_CUSTOM0]:
			var s = a[w]
			var n: int = s.size() / nv
			var r = s.duplicate()
			r.resize(us.size() * n)
			for i in us.size():
				for j in n:
					r[i * n + j] = s[us[i] * n + j]
			o[w] = r
		o[Mesh.ARRAY_INDEX] = t2
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o, [], {}, Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		m.custom_aabb = _malla(que).custom_aabb
		_pocas[que] = m
	return _pocas[que]


func lejos(si: bool) -> void:
	if si != _lejos:
		_lejos = si
		mi.mesh = _malla_poca(_que) if si else _malla(_que)


## quien: número de jugador, o el nombre del cuerpo. mat: si se da, se usa ese (los bandidos lo comparten)
func montar(_op: ShaderMaterial, _cr: ShaderMaterial, quien = 0, mat: ShaderMaterial = null) -> void:
	var que: String = quien if quien is String else QUIEN[int(quien) % QUIEN.size()]
	_que = que
	if mat == null:
		mat = piel(que, CAMISAS[int(quien) % CAMISAS.size()] if not quien is String else Color.WHITE)
	set_meta("mats", [mat])
	so = MeshInstance3D.new()          # la sombra, un manchón a los pies
	var pl := PlaneMesh.new()
	pl.size = Vector2(1.3, 1.3)
	so.mesh = pl
	if _sombra == null:
		_sombra = StandardMaterial3D.new()
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(0.03, 0.02, 0.04, 0.85), Color(0.03, 0.02, 0.04, 0.0)])
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.width = 64
		gt.height = 64
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		_sombra.albedo_texture = gt
		_sombra.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_sombra.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_sombra.disable_fog = true
	so.material_override = _sombra
	so.position.y = 0.035
	so.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(so)
	es = Skeleton3D.new()
	for q: Array in HUESOS:
		var i := es.add_bone(q[0])
		_n[q[0]] = i
		if q[1] != "":
			es.set_bone_parent(i, _n[q[1]])
		var b := Basis()
		if str(q[0]).begins_with("brazo"):
			b = Basis(Vector3(0, 0, 1), ABRE if str(q[0]).ends_with("i") else -ABRE)
		es.set_bone_rest(i, Transform3D(b, q[2]))
		es.set_bone_pose_position(i, q[2])
	add_child(es)
	mi = MeshInstance3D.new()
	mi.mesh = _malla(que)
	mi.skin = es.create_skin_from_rest_transforms()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	es.add_child(mi)
	mi.skeleton = NodePath("..")
	postura(1.0)


## Algo cogido con la mano derecha
func empuna(que: String, mat: Material) -> void:
	var b := BoneAttachment3D.new()
	b.bone_name = "mano_d"
	es.add_child(b)
	arma = MeshInstance3D.new()
	(arma as MeshInstance3D).mesh = Mo.malla(_res().get_meta("arma_" + que))
	(arma as MeshInstance3D).material_override = mat
	(arma as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(arma)
	if que == "tubo":          # sale del puño hacia delante
		arma.transform = Transform3D(Basis(Vector3.RIGHT, 1.45), Vector3(0.012, -0.085, 0.0))
	else:
		arma.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.015, -0.075, 0.0))
	_arma_t = arma.transform


## Lo mismo con un arma de las de primera persona (o nada). tipo: llave, revolver, escopeta o rifle
func coge(no: Node3D, tipo: String) -> void:
	if arma != null:
		arma.get_parent().queue_free()
		arma = null
	_suelta_arma = false
	if no == null:
		return
	largo = tipo in ["escopeta", "rifle"]
	var b := BoneAttachment3D.new()
	b.bone_name = "mano_d"
	es.add_child(b)
	b.add_child(no)
	arma = no
	arma.transform = Transform3D(Basis(Vector3.RIGHT, 1.45), Vector3(0.012, -0.085, 0.0)) if tipo == "llave" else Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.015, -0.075, 0.0))
	_arma_t = arma.transform


func _a(nom: String, v: Vector3, dt: float) -> void:
	_k[nom] = (_k.get(nom, v) as Vector3).lerp(v, 1.0 - exp(-11.0 * dt))
	es.set_bone_pose_rotation(_n[nom], Quaternion.from_euler(_k[nom]))


## Lleva una mano a un punto (en el espacio del cuerpo) doblando el codo hacia «codo»
func _ik(l: String, punto: Vector3, codo: Vector3, dt: float) -> void:
	var gp := es.get_bone_global_pose(_n["pecho"])
	var q := gp.affine_inverse() * punto
	var h: Vector3 = es.get_bone_pose_position(_n["brazo_" + l])
	var d := q - h
	const A1 := 0.285
	const A2 := 0.335
	var m := clampf(d.length(), 0.08, A1 + A2 - 0.005)
	d = d.normalized()
	var po := gp.basis.inverse() * codo
	po = (po - d * d.dot(po)).normalized()
	var x := (A1 * A1 - A2 * A2 + m * m) / (2.0 * m)
	var e := h + d * x + po * sqrt(maxf(0.0, A1 * A1 - x * x))
	var b1 := _cuelga(e - h, po)
	var b2 := _cuelga(h + d * m - e, po)
	var k := 1.0 - exp(-14.0 * dt)
	var r1 := es.get_bone_pose_rotation(_n["brazo_" + l]).slerp(b1.get_rotation_quaternion(), k)
	var r2 := es.get_bone_pose_rotation(_n["ante_" + l]).slerp((b1.inverse() * b2).get_rotation_quaternion(), k)
	es.set_bone_pose_rotation(_n["brazo_" + l], r1)
	es.set_bone_pose_rotation(_n["ante_" + l], r2)
	_k["brazo_" + l] = r1.get_euler()
	_k["ante_" + l] = r2.get_euler()


static func _cuelga(hacia: Vector3, detras: Vector3) -> Basis:
	var y := -hacia.normalized()
	var z := -(detras - y * y.dot(detras)).normalized()
	return Basis(y.cross(z), y, z)


## Los del pueblo: arrastran una pierna, van torcidos y con los brazos por delante. Con «golpe» se echan encima
func _zombi(dt: float) -> void:
	var v := absf(vel)
	_des = move_toward(_des, float(v > 0.75), dt * (1.6 if v > 0.75 else 0.5))
	var co := smoothstep(2.4, 4.2, v)
	_f = fposmod(_f + dt * (0.0 if v < 0.08 else 2.3 + 1.9 * v), TAU)
	var a := clampf(v / 0.9, 0.0, 1.0) * (0.34 + 0.42 * co)
	var s := sin(_f)
	var c := cos(_f)
	var coja := 1.0 if raro < 0.5 else -1.0          # de qué pierna cojea
	var va := sin(_t * 1.15 + raro * 20.0)
	var vb := sin(_t * 0.73 + raro * 47.0)
	var mu := smoothstep(0.15, 0.55, golpe) * (1.0 - smoothstep(0.70, 1.0, golpe)) if modo == "muerde" else 0.0
	var inc := 0.14 + 0.12 * raro + 0.20 * co + 0.28 * mu
	var lad := (raro - 0.5) * 0.30 + 0.05 * va
	_a("cadera", Vector3(inc * 0.3, s * 0.10 * a, 0.10 * c * a * coja), dt)
	_a("torso", Vector3(inc * 0.5 + 0.02 * vb, -s * 0.10 * a, lad * 0.6), dt)
	_a("pecho", Vector3(inc * 0.6, 0.10 * vb, lad * 0.6), dt)
	for q in [["i", 1.0], ["d", -1.0]]:
		var ma: bool = q[1] == coja and co < 0.5
		var m: float = s * q[1]
		var cc: float = c * q[1]
		var ms := -m * a * (0.55 if ma else 1.0) - inc * 0.35 + (0.10 if ma else 0.0)
		var pi_ := 0.16 + maxf(0.0, cc) * a * (0.35 if ma else 1.5) + 0.25 * co
		_a("muslo_" + q[0], Vector3(ms, (0.25 if ma else 0.0) * q[1], 0.05 * q[1]), dt * 1.6)
		_a("pierna_" + q[0], Vector3(pi_, 0, 0), dt * 1.6)
		_a("pie_" + q[0], Vector3(clampf(-(ms + pi_ + inc * 0.3) + (0.45 if ma else 0.3) * maxf(0.0, cc) * a, -0.5, 0.75), 0, 0), dt * 1.6)
		var lev := 0.85 + 0.35 * sin(raro * 31.0 + q[1]) + 0.10 * sin(_t * 1.9 + q[1] * 2.0 + raro * 9.0)          # cada brazo a su altura
		if modo == "zombi":          # solo levanta los brazos cuando va a por alguien
			lev *= 0.22 + 0.78 * _des
		_a("brazo_" + q[0], Vector3(-lev - 0.75 * mu - 0.4 * co, 0, (0.06 - 0.16 * mu) * q[1]), dt)
		_a("ante_" + q[0], Vector3(-0.45 - 0.25 * sin(_t * 1.4 + q[1] + raro * 13.0) + 0.25 * mu, 0, 0), dt)
		_a("mano_" + q[0], Vector3(0.55 - 0.9 * mu, 0, 0), dt)
	var ca := es.get_bone_pose_position(_n["cadera"])
	es.set_bone_pose_position(_n["cadera"], Vector3(0, lerpf(ca.y, 0.915 - 0.035 * absf(s) * a, 1.0 - exp(-16.0 * dt)), 0))
	_a("cabeza", Vector3(-inc * 0.9 + 0.25 * vb * (1.0 - mu), 0.16 * va, -lad * 1.2 + 0.22 * sin(raro * 17.0)), dt)


func postura(dt: float) -> void:
	_t += dt
	if modo == "zombi" or modo == "muerde":
		_zombi(dt)
		return
	var v := absf(vel)
	var co := smoothstep(2.6, 5.2, v)          # corre
	_f = fposmod(_f + signf(vel) * dt * (0.0 if v < 0.15 else 2.6 + 1.05 * v + 1.2 * co), TAU)
	var a := clampf(v / 1.5, 0.0, 1.0) * (0.48 + 0.34 * co)
	var s := sin(_f)
	var c := cos(_f)
	var y := 0.95
	var res := sin(_t * 1.7) * 0.012
	var inc := 0.05 * a + 0.16 * co
	if modo in ["cae", "muerto"]:
		# por los aires, brazos y piernas a su aire; en el suelo, estirado
		var q := 1.0 if modo == "cae" else 0.25
		_a("cadera", Vector3(0, 0, 0), dt)
		_a("torso", Vector3(0.18 * sin(_t * 7.0) * q, 0, 0.1), dt)
		_a("pecho", Vector3(0.18 * sin(_t * 7.0 + 0.6) * q, 0.1, 0), dt)
		_a("cabeza", Vector3(0.3 * sin(_t * 8.0) * q, 0.35, 0), dt)
		for w in [["i", 1.0], ["d", -1.0]]:
			_a("muslo_" + w[0], Vector3(-0.35 + 0.8 * sin(_t * 9.0 + w[1]) * q, 0, 0.16 * w[1]), dt)
			_a("pierna_" + w[0], Vector3(0.5 + 0.6 * sin(_t * 11.0 + 2.0 * w[1]) * q, 0, 0), dt)
			_a("pie_" + w[0], Vector3(0.4, 0, 0), dt)
			_a("brazo_" + w[0], Vector3(-0.6 + 1.2 * sin(_t * 10.0 + 1.5 * w[1]) * q, 0, 1.1 * w[1]), dt)
			_a("ante_" + w[0], Vector3(-0.6, 0, 0), dt)
		es.set_bone_pose_position(_n["cadera"], Vector3(0, 0.95, 0))
		return
	y -= 0.018 * absf(s) * a * 2.0 - 0.010
	if modo == "empuja":
		inc = 0.62
		y -= 0.10
	_a("cadera", Vector3(inc * 0.35, s * 0.07 * a, 0), dt)
	var to := Vector3(inc * 0.75 + res, -s * 0.13 * a, 0)
	var gi := 0.0
	if modo == "ataca":          # levanta el tubo por encima del hombro y lo baja de golpe
		gi = lerpf(-0.55, 0.65, smoothstep(0.45, 0.75, golpe))
		to += Vector3(lerpf(-0.12, 0.30, smoothstep(0.45, 0.75, golpe)), gi, 0)
	elif modo == "apunta":
		to += Vector3(0.05, -0.62 if largo or arma == null or not arma.has_meta("corta") else -0.18, 0)
	elif modo == "recarga":
		to += Vector3(0.16, -0.20, 0)
	_a("torso", to * 0.5, dt * (3.0 if modo == "ataca" else 1.0))
	_a("pecho", to * 0.5, dt * (3.0 if modo == "ataca" else 1.0))
	for q in [["i", 1.0], ["d", -1.0]]:
		var m: float = s * q[1]
		var cc: float = c * q[1]
		var mu: float
		var pi_: float
		if modo == "aire":
			mu = -0.35 + 0.25 * q[1]
			pi_ = 0.75
			_a("muslo_" + q[0], Vector3(mu, 0, 0), dt)
			_a("pierna_" + q[0], Vector3(pi_, 0, 0), dt)
		else:
			mu = -m * a - inc * 0.5 - 0.10 * co
			pi_ = 0.06 + maxf(0.0, cc) * a * (1.35 + 0.7 * co) + 0.18 * co
			if modo in ["ataca", "apunta"] and v < 0.3:          # plantado, un pie delante
				mu = -0.30 if q[1] > 0.0 else 0.22
				pi_ = 0.18
			_a("muslo_" + q[0], Vector3(mu, 0, 0.02 * q[1]), dt * 3.0)
			_a("pierna_" + q[0], Vector3(pi_, 0, 0), dt * 3.0)
		_a("pie_" + q[0], Vector3(clampf(-(mu + pi_ + inc * 0.35) + 0.45 * maxf(0.0, cc) * a, -0.5, 0.75), 0, 0), dt * 3.0)
		_a("mano_" + q[0], Vector3(0, 0, 0), dt)
		if modo == "empuja":
			_a("brazo_" + q[0], Vector3(-1.95, 0, 0.10 * q[1]), dt)
			_a("ante_" + q[0], Vector3(-0.35, 0, 0), dt)
			_a("mano_" + q[0], Vector3(0, 0, 1.0 * q[1]), dt)
		elif modo == "carga":
			_a("brazo_" + q[0], Vector3(-0.62, 0, 0.12 * q[1]), dt)
			_a("ante_" + q[0], Vector3(-0.95, -0.30 * q[1], 0), dt)
			_a("mano_" + q[0], Vector3(0, -0.9 * q[1], 0), dt)
		elif modo == "ataca" and q[1] < 0.0:
			var g := smoothstep(0.45, 0.72, golpe)
			_a("brazo_d", Vector3(lerpf(-2.55, -0.75, g), 0.0, lerpf(-0.55, 0.15, g)), dt * 4.0)
			_a("ante_d", Vector3(lerpf(-1.35, -0.25, g), 0, 0), dt * 4.0)
			_a("mano_d", Vector3(lerpf(0.2, -0.3, g), 0, 0), dt * 4.0)
		elif modo == "apunta":
			if arma != null and arma.has_meta("corta"):          # el revólver, con los brazos por delante
				_ik(q[0], Vector3(-0.05, 1.42, 0.52) if q[1] < 0.0 else Vector3(0.01, 1.375, 0.50), Vector3(-0.8 if q[1] < 0.0 else 0.8, -1.0, -0.1), dt)
			else:
				_ik(q[0], Vector3(-0.13, 1.37, 0.17) if q[1] < 0.0 else Vector3(-0.02, 1.40, 0.44), Vector3(-0.8 if q[1] < 0.0 else 0.5, -1.0, -0.1), dt)
		elif modo == "recarga":          # el arma a la altura del pecho y la otra mano va y viene
			_ik(q[0], Vector3(-0.12, 1.20, 0.26) if q[1] < 0.0 else Vector3(0.06 + 0.05 * sin(carga * 6.3), 1.20 - 0.14 * maxf(0.0, sin(carga * 6.3)), 0.36), Vector3(-0.8 if q[1] < 0.0 else 0.8, -1.0, -0.1), dt)
		elif arma != null and q[1] < 0.0:          # con el arma en la mano: el brazo algo doblado
			_a("brazo_d", Vector3(0.10 + m * a * 0.5, 0, -0.16), dt * 2.0)
			_a("ante_d", Vector3(-0.75 - 0.5 * co, 0, 0), dt * 2.0)
		else:
			_a("brazo_" + q[0], Vector3(m * a * 0.85, 0, (0.09 + 0.05 * co) * q[1]), dt * 2.0)
			_a("ante_" + q[0], Vector3(-0.20 - 0.35 * a * maxf(0.0, -m) - 1.15 * co, 0, 0), dt * 2.0)
	var ca := es.get_bone_pose_position(_n["cadera"])
	es.set_bone_pose_position(_n["cadera"], Vector3(0, lerpf(ca.y, y, 1.0 - exp(-16.0 * dt)), 0))
	_a("cabeza", Vector3(clampf(-mira, -0.7, 0.7) - to.x - inc * 0.35, -to.y * 0.9, 0), dt)
	if modo in ["apunta", "recarga"] and arma != null:          # el cañón, siempre hacia donde mira
		var gm := es.get_bone_global_pose(_n["mano_d"])
		arma.transform = gm.affine_inverse() * Transform3D(Basis(Vector3.RIGHT, -mira if modo == "apunta" else -0.45), gm * Vector3(0, -0.075, 0) + Vector3(0, 0.05 if not arma.has_meta("corta") else 0.0, 0))
		_suelta_arma = true
	elif _suelta_arma:
		_suelta_arma = false
		arma.transform = _arma_t
