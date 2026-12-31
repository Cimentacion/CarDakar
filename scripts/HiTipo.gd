extends Node3D
## MODO HISTORIA: el tío, por piezas (pruebas/historia/tipo.py). Cero en los pies, mira a +z.

const Mo := preload("res://scripts/HiModelos.gd")
const CAMISAS := [Color(1.0, 1.0, 1.0), Color(1.25, 0.72, 0.50), Color(0.62, 0.86, 1.35), Color(1.35, 1.12, 0.52), Color(1.2, 0.7, 1.1), Color(0.7, 1.2, 0.8)]
const ALTO := 1.75

static var _sombra: StandardMaterial3D
var p := {}          # pieza → Node3D (articulación)
var modo := "anda"          # anda, conduce, copiloto, empuja, carga, aire
var vel := 0.0          # metros por segundo hacia delante (con signo)
var mira := 0.0          # cabeceo de la cabeza
var volante := 0.0
var _f := 0.0          # fase del paso
var _k := {}          # lo que se va suavizando


func montar(op: ShaderMaterial, cr: ShaderMaterial, quien := 0) -> void:
	var ro: ShaderMaterial = op.duplicate()
	var t: Color = CAMISAS[quien % CAMISAS.size()]
	ro.set_shader_parameter("tinta", Vector4(t.r, t.g, t.b, 1.0))
	set_meta("mats", [ro])
	var so := MeshInstance3D.new()          # la sombra, un manchón a los pies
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
	_pon("cadera", self, "g_cadera", Vector3(0, 0.95, 0), op, cr)
	_pon("torso", p["cadera"], "g_torso", Vector3(0, 0.02, 0), ro, cr)
	_pon("cabeza", p["torso"], "g_cabeza", Vector3(0, 0.475, 0.0), op, cr)
	for s in [1, -1]:
		var n := "i" if s > 0 else "d"
		_pon("brazo_" + n, p["torso"], "g_brazo", Vector3(s * 0.196, 0.372, -0.005), ro, cr, s < 0)
		_pon("ante_" + n, p["brazo_" + n], "g_ante", Vector3(0, -0.290, 0), op if quien % CAMISAS.size() == 0 else op, cr, s < 0)
		_pon("muslo_" + n, p["cadera"], "g_muslo", Vector3(s * 0.098, -0.055, 0), op, cr, s < 0)
		_pon("pierna_" + n, p["muslo_" + n], "g_pierna", Vector3(0, -0.435, 0), op, cr, s < 0)


func _pon(nom: String, padre: Node3D, mo: String, donde: Vector3, op: Material, cr: Material, espejo := false) -> void:
	var n := Node3D.new()
	n.position = donde
	padre.add_child(n)
	p[nom] = n
	var mi := Mo.nodo(Mo.suelta_de(mo, espejo), op, cr)
	n.add_child(mi)


func _a(nom: String, v: Vector3, dt: float) -> void:
	_k[nom] = (_k.get(nom, v) as Vector3).lerp(v, 1.0 - exp(-11.0 * dt))
	(p[nom] as Node3D).rotation = _k[nom]


func postura(dt: float) -> void:
	var v := absf(vel)
	var co := smoothstep(2.6, 5.2, v)          # corre
	_f = fposmod(_f + signf(vel) * dt * (0.0 if v < 0.15 else 2.6 + 1.05 * v + 1.2 * co), TAU)
	var a := clampf(v / 1.5, 0.0, 1.0) * (0.48 + 0.34 * co)
	var s := sin(_f)
	var c := cos(_f)
	var y := 0.95
	var res := sin(Time.get_ticks_msec() * 0.0017) * 0.012
	if modo in ["conduce", "copiloto"]:
		y = 0.10
		_a("cadera", Vector3(0, 0, 0), dt)
		_a("torso", Vector3(-0.16 + res * 0.5, 0, 0), dt)
		for q in [["i", 1.0], ["d", -1.0]]:
			_a("muslo_" + q[0], Vector3(-1.42, -0.12 * q[1], 0), dt)
			_a("pierna_" + q[0], Vector3(1.05, 0, 0), dt)
			if modo == "conduce":
				_a("brazo_" + q[0], Vector3(-0.72 - 0.25 * volante * q[1], 0.0, 0.10 * q[1]), dt)
				_a("ante_" + q[0], Vector3(-0.72 + 0.20 * volante * q[1], -0.25 * q[1], 0), dt)
			else:
				_a("brazo_" + q[0], Vector3(-0.30, 0, 0.12 * q[1]), dt)
				_a("ante_" + q[0], Vector3(-0.95, -0.5 * q[1], 0), dt)
	else:
		y -= 0.018 * absf(s) * a * 2.0 - 0.010
		var inc := 0.05 * a + 0.16 * co
		var bra := 1.0
		if modo == "empuja":
			inc = 0.62
			y -= 0.10
		_a("cadera", Vector3(inc * 0.35, s * 0.07 * a, 0), dt)
		_a("torso", Vector3(inc * 0.75 + res, -s * 0.13 * a, 0), dt)
		for q in [["i", 1.0], ["d", -1.0]]:
			var m: float = s * q[1]
			var cc: float = c * q[1]
			if modo == "aire":
				_a("muslo_" + q[0], Vector3(-0.35 + 0.25 * q[1], 0, 0), dt)
				_a("pierna_" + q[0], Vector3(0.75, 0, 0), dt)
			else:
				_a("muslo_" + q[0], Vector3(-m * a - inc * 0.5 - 0.10 * co, 0, 0.02 * q[1]), dt * 3.0)
				_a("pierna_" + q[0], Vector3(0.06 + maxf(0.0, cc) * a * (1.35 + 0.7 * co) + 0.18 * co, 0, 0), dt * 3.0)
			if modo == "empuja":
				_a("brazo_" + q[0], Vector3(-1.95, 0, 0.10 * q[1]), dt)
				_a("ante_" + q[0], Vector3(-0.35, 0, 0), dt)
			elif modo == "carga":
				_a("brazo_" + q[0], Vector3(-0.62, 0, 0.12 * q[1]), dt)
				_a("ante_" + q[0], Vector3(-0.95, -0.30 * q[1], 0), dt)
			else:
				_a("brazo_" + q[0], Vector3(m * a * 0.85 * bra, 0, (0.10 + 0.05 * co) * q[1]), dt * 2.0)
				_a("ante_" + q[0], Vector3(-0.18 - 0.35 * a * maxf(0.0, -m) - 1.15 * co, 0, 0), dt * 2.0)
	(p["cadera"] as Node3D).position.y = lerpf((p["cadera"] as Node3D).position.y, y, 1.0 - exp(-16.0 * dt))
	_a("cabeza", Vector3(clampf(-mira, -0.7, 0.7) - (p["torso"] as Node3D).rotation.x - (p["cadera"] as Node3D).rotation.x, 0, 0), dt)
