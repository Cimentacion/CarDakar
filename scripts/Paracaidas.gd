extends Node3D
## Paracaídas de frenado que se ve: sale el saquito, se abre de golpe, tira y al acabar se suelta y se queda atrás.

const M := preload("res://scripts/Malla.gd")
static var _copas := {}

var coche: CocheSim
var tipo := 1                 # 1 = detrás, 2 = tres copas en el techo
var suelto := false
var _t := 0.0
var _ts := 0.0
var _dir := Vector3.ZERO
var _copas_n: Array = []
var _v := Vector3.ZERO


## Copa abierta hacia +z con sus cuerdas hasta el origen
static func copa(c1: Color, c2: Color, r: float, largo: float) -> ArrayMesh:
	var clave := "%s%s%.1f" % [c1.to_html(), c2.to_html(), r]
	if _copas.has(clave):
		return _copas[clave]
	var s := M.new()
	var n := 12
	var perfil := [[1.0, 0.0], [0.97, 0.22], [0.82, 0.46], [0.55, 0.66], [0.2, 0.76]]
	for k in n:
		var a := k * TAU / n
		var b := (k + 1) * TAU / n
		var m := (a + b) * 0.5
		for j in 4:
			var ra: float = float(perfil[j][0]) * r
			var rb: float = float(perfil[j + 1][0]) * r
			var za: float = -largo - float(perfil[j][1]) * r
			var zb: float = -largo - float(perfil[j + 1][1]) * r
			var col := c1 if (k + (1 if j == 1 else 0)) % 2 == 0 else c2
			# el gajo se abomba por el medio
			var h := 1.07 if j < 3 else 1.02
			var pm := Vector3(cos(m) * ra * h, sin(m) * ra * h, za - 0.02)
			var qm := Vector3(cos(m) * rb * h, sin(m) * rb * h, zb - 0.04)
			var fuera := Vector3(cos(m), sin(m), -0.6)
			s.cuad(Vector3(cos(a) * ra, sin(a) * ra, za), pm, qm, Vector3(cos(a) * rb, sin(a) * rb, zb), col, M.LISA, fuera)
			s.cuad(pm, Vector3(cos(b) * ra, sin(b) * ra, za), Vector3(cos(b) * rb, sin(b) * rb, zb), qm, col, M.LISA, fuera)
		M.t(s, Vector3(cos(a) * r, sin(a) * r, -largo), Vector3.ZERO, 0.014, 0.014, Color(0.4, 0.37, 0.33), 3, M.LISA)
	_copas[clave] = s.malla()
	return _copas[clave]


func abrir(c: CocheSim, t: int) -> void:
	coche = c
	tipo = t
	var c1 := Color.html(str(c.cfg.get("c1", "d8321f")))
	var c2 := Color.html(str(c.cfg.get("c2", "f4f1e6")))
	if absf(c1.get_luminance() - c2.get_luminance()) < 0.12:
		c2 = Color(0.96, 0.95, 0.9)
	var m := copa(c1, c2, 1.75 if tipo == 1 else 1.5, 5.6 if tipo == 1 else 4.6)
	for k in (1 if tipo == 1 else 3):
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.material_override = ModeloCoche.material_rueda()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(mi)
		_copas_n.append(mi)
	_dir = -c.adelante()


func soltar() -> void:
	if not suelto:
		suelto = true
		_ts = 0.0
		_v = coche.vel * 0.55 + Vector3(0, 2.2, 0)


## ct = postura del coche. false = ya se puede borrar
func paso(ct: Transform3D, dt: float) -> bool:
	_t += dt
	if not suelto:
		var v := coche.vel
		var d := -v.normalized() if v.length() > 3.0 else -ct.basis.z
		if tipo == 2:
			d = (d + Vector3(0, 0.75 if coche.en_suelo else 1.6, 0)).normalized()
		else:
			d = (d + Vector3(0, 0.1, 0)).normalized()
		_dir = _dir.lerp(d, minf(1.0, dt * 7.0)).normalized()
		global_position = ct * (Vector3(0, 0.95, -(coche.semi + coche.radio_c)) if tipo == 1 else Vector3(0, coche.alto_capo + 0.75, -0.3))
		# para los que no simulamos: se suelta con la misma regla
		if coche.remoto and ((_t > 0.6 and v.length() < 5.0) or _t > 4.5):
			soltar()
	else:
		_ts += dt
		_v = _v.lerp(Vector3(0, -1.2, 0), minf(1.0, dt * 1.6))
		global_position += _v * dt
		_dir = _dir.lerp(Vector3(0, 1, 0), minf(1.0, dt * 1.2)).normalized()
		if _ts > 2.2:
			return false
	# el saquito sale disparado, luego la copa se infla pasándose un poco y se queda latiendo con el aire
	var sale := clampf(_t / 0.16, 0.05, 1.0)
	var i := clampf((_t - 0.12) / 0.26, 0.0, 1.0)
	var infla := 0.08 + 0.92 * (1.0 - pow(1.0 - i, 3.0)) + 0.22 * sin(i * PI) * i
	if i >= 1.0:
		infla = 1.0 + 0.035 * sin(_t * 23.0) + 0.03 * sin(_t * 37.0)
	if suelto:
		infla *= clampf(1.0 - _ts * 0.4, 0.15, 1.0)
	var arr := Vector3.UP if absf(_dir.y) < 0.95 else ct.basis.z
	var b := Basis.looking_at(_dir, arr)      # -z hacia la copa
	for k in _copas_n.size():
		var bb := b
		if _copas_n.size() > 1:
			bb = b * Basis(Vector3(0, 0, 1), k * TAU / 3.0 + 0.5) * Basis(Vector3(1, 0, 0), 0.36 * infla)
		bb = bb * Basis(Vector3(0, 1, 0), sin(_t * 6.0 + k * 2.1) * 0.05)
		(_copas_n[k] as Node3D).basis = bb * Basis.from_scale(Vector3(infla, infla, sale * (1.0 - 0.08 * (infla - 1.0))))
	return true
