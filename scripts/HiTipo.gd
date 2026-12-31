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
static var _sh: Shader
static var _pieles := {}
var es: Skeleton3D
var mi: MeshInstance3D
var so: MeshInstance3D
var arma: Node3D
var modo := "anda"          # anda, empuja, carga, aire, ataca, apunta, cae, muerto
var vel := 0.0          # metros por segundo hacia delante (con signo)
var mira := 0.0          # cabeceo de la cabeza
var golpe := 0.0          # 0..1: por dónde va el garrotazo
var _f := 0.0          # fase del paso
var _k := {}          # lo que se va suavizando
var _n := {}          # hueso → número
var _t := 0.0
var _arma_t := Transform3D()
var _suelta_arma := false


static func suelta() -> void:
	_gente = null
	_mallas.clear()
	_pieles.clear()
	_sh = null


static func _res() -> Resource:
	if _gente == null:
		_gente = load("res://modelos/hi_gente.res")
	return _gente


## La piel de uno: el mismo material de las cosas sueltas, pero con su textura; el alfa dice dónde se tiñe la ropa
static func piel(que: String, tinta := Color.WHITE) -> ShaderMaterial:
	if _sh == null:
		var b: ShaderMaterial = Mo.material("suelto", Datos.graficos_bajos)
		var s := Shader.new()
		s.code = b.shader.code.replace("uniform sampler2DArray capas : ", "uniform sampler2D piel : source_color_no, ").replace("source_color_no, ", "").replace("vec4 t = texture(capas, vec3(UV, mate.x));", "vec4 t = texture(piel, UV);") \
			.replace("claro(t.rgb) * tin.rgb * tinta.rgb", "claro(t.rgb) * mix(vec3(1.0), tinta.rgb, max(0.0, t.a - 0.063) * 1.067)").replace("mate = vec3(floor(CUSTOM0.x * 255.0 + 0.5), CUSTOM0.y, CUSTOM0.z);", "mate = vec3(0.0, CUSTOM0.y, 0.0);").replace("#ifdef BUENO\n	if (dentro", "#ifdef NUNCA\n	if (dentro")
		_sh = Datos.cache_shader(s)
	if not _pieles.has(que):
		var i := Image.new()
		i.load_webp_from_buffer(_res().get_meta(que)["piel"])
		if Datos.graficos_bajos or Datos.compatible:
			i.resize(512, 512, Image.INTERPOLATE_BILINEAR)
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


## quien: número de jugador, o el nombre del cuerpo. mat: si se da, se usa ese (los bandidos lo comparten)
func montar(_op: ShaderMaterial, _cr: ShaderMaterial, quien = 0, mat: ShaderMaterial = null) -> void:
	var que: String = quien if quien is String else QUIEN[int(quien) % QUIEN.size()]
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


func postura(dt: float) -> void:
	_t += dt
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
		to += Vector3(0.05, -0.62, 0)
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
			_ik(q[0], Vector3(-0.13, 1.37, 0.17) if q[1] < 0.0 else Vector3(-0.02, 1.40, 0.44), Vector3(-0.8 if q[1] < 0.0 else 0.5, -1.0, -0.1), dt)
		elif arma != null and q[1] < 0.0:          # con el arma en la mano: el brazo algo doblado
			_a("brazo_d", Vector3(0.10 + m * a * 0.5, 0, -0.16), dt * 2.0)
			_a("ante_d", Vector3(-0.75 - 0.5 * co, 0, 0), dt * 2.0)
		else:
			_a("brazo_" + q[0], Vector3(m * a * 0.85, 0, (0.09 + 0.05 * co) * q[1]), dt * 2.0)
			_a("ante_" + q[0], Vector3(-0.20 - 0.35 * a * maxf(0.0, -m) - 1.15 * co, 0, 0), dt * 2.0)
	var ca := es.get_bone_pose_position(_n["cadera"])
	es.set_bone_pose_position(_n["cadera"], Vector3(0, lerpf(ca.y, y, 1.0 - exp(-16.0 * dt)), 0))
	_a("cabeza", Vector3(clampf(-mira, -0.7, 0.7) - to.x - inc * 0.35, -to.y * 0.9, 0), dt)
	if modo == "apunta" and arma != null:          # el cañón, siempre hacia donde mira
		var gm := es.get_bone_global_pose(_n["mano_d"])
		arma.transform = gm.affine_inverse() * Transform3D(Basis(Vector3.RIGHT, -mira), gm * Vector3(0, -0.075, 0) + Vector3(0, 0.05, 0))
		_suelta_arma = true
	elif _suelta_arma:
		_suelta_arma = false
		arma.transform = _arma_t
