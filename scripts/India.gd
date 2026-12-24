extends Node3D
## El vagón de la India con todos sus pasajeros: los del techo, los sentados al borde, los colgados de las puertas y los de atrás.
## La caja y la gente están modeladas en pruebas/real/vagon_india.py; el sitio de cada uno, en VagonIndia.gd. Lo mueve RemolqueVivo.gd.

const Real := preload("res://scripts/Real.gd")
const Fig := preload("res://scripts/Figuras.gd")
const Datos_ := preload("res://scripts/VagonIndia.gd")
const N := "vagon_india"
const TONOS := [Color(1, 1, 1), Color(1.0, 0.90, 0.78), Color(0.80, 0.86, 1.0), Color(0.86, 0.78, 0.70), Color(0.92, 1.0, 0.88)]

var _ejes: MultiMesh
var _cu: Array = []
var _br: Array = []
var _por: Array = [[], [], [], [], [], [], []]
var _t := 0.0
var _giro := 0.0
var _lad := 0.0
var _incl := 0.0
var _bote := 0.0
var _vuela := 9.0             # segundos desde el último golpe: unos cuantos saltan por los aires y vuelven a caer en su sitio
var _v := 0.0


func montar() -> void:
	var mat := Real.material(N)
	var caja := AABB(Vector3(-3.0, 0.0, -13.5), Vector3(6.0, 8.0, 14.0))
	var mi := MeshInstance3D.new()
	mi.mesh = Real.malla(N, "caja")
	mi.material_override = mat
	add_child(mi)
	_ejes = _tropa("eje", 4, caja, mat)
	var salta := 0
	for s: Array in Datos_.SITIOS:
		salta += 1
		if Datos.graficos_bajos and salta % 3 == 0:          # en móviles justos, dos de cada tres
			continue
		_por[int(s[0])].append(s)
	for k in 7:
		_cu.append(_tropa("cu_%d" % k, _por[k].size(), caja, mat))
		_br.append(_tropa("br_%d" % k, _por[k].size(), caja, mat))
		for q in _por[k].size():
			var c: Color = TONOS[int(_por[k][q][6])]
			(_cu[k] as MultiMesh).set_instance_color(q, c)
			(_br[k] as MultiMesh).set_instance_color(q, c)
	paso(null, 0.0)


func _tropa(parte: String, n: int, caja: AABB, mat: Material) -> MultiMesh:
	var m := Fig.tropa(self, Real.malla(N, parte), n, caja)
	var mi := get_child(-1) as MultiMeshInstance3D
	mi.material_override = mat
	if parte.begins_with("br_") or Datos.graficos_bajos:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if parte != "eje":
		mi.visibility_range_end = 95.0 if Datos.graficos_bajos else 170.0          # de lejos no se distinguen
	return m


func paso(c: CocheSim, dt: float) -> void:
	_t += dt
	var v := c.vf if c != null else 0.0
	_giro = fposmod(_giro + v * dt, TAU * 100.0)
	for k in 4:
		_ejes.set_instance_transform(k, Transform3D(Basis(Vector3.RIGHT, _giro / 0.46 + k * 0.7), Vector3(0, 0.46, Datos_.EJES[k])))
	_lad = lerpf(_lad, clampf(-(c.lat_acel if c != null else 0.0) * 0.03, -0.32, 0.32), minf(1.0, dt * 5.0))
	if dt > 0.0:
		_incl = lerpf(_incl, clampf(-(v - _v) / dt * 0.016, -0.22, 0.35), minf(1.0, dt * 4.0))
	_v = v
	_bote = maxf(0.0, _bote - dt * 1.2)
	_vuela += dt
	if c != null and c.multa_t > 1.5 and _vuela > 1.6:
		_bote = 1.0
		_vuela = 0.0
	var va := clampf(absf(v) / 20.0, 0.0, 1.0)
	var b0 := Basis(Vector3(0, 0, 1), _lad) * Basis(Vector3.RIGHT, _incl)
	var n := 0
	for k in 7:
		var ho: Vector3 = Datos_.HOMBRO[k]
		var cu: MultiMesh = _cu[k]
		var br: MultiMesh = _br[k]
		for q in _por[k].size():
			n += 1
			var s: Array = _por[k][q]
			var f := n * 1.9
			var p := Vector3(s[1], s[2], s[3])
			var salto := absf(sin(_t * 12.0 + f)) * 0.14 * _bote + 0.014 * absf(sin(_t * 8.0 + f)) * va
			var gira := float(s[4]) + 0.18 * sin(_t * (0.5 + 0.06 * (n % 5)) + f)
			var ba := b0
			# uno de cada cuatro de los de arriba sale volando con el golpe, da la vuelta y cae otra vez en su sitio
			if _vuela < 1.5 and n % 4 == 1 and p.y > 2.5:
				var u := _vuela / 1.5
				salto += (2.2 + 0.5 * (n % 3)) * 4.0 * u * (1.0 - u)
				ba = Basis(Vector3(cos(f), 0, sin(f)), TAU * smoothstep(0.05, 0.95, u))
			if c != null and c.empujan and p.z < -12.0:
				# al suelo, los brazos contra los topes y a correr
				p = Vector3(p.x, 0.02, -12.75)
				gira = 0.0
				ba = Basis(Vector3.RIGHT, 0.42)
				salto = absf(sin(_t * 9.0 + f)) * 0.12
			var t := Transform3D(ba * Basis(Vector3.UP, gira) * Basis(Vector3(0, 0, 1), 0.04 * sin(_t * 1.4 + f) + 0.25 * _bote * sin(_t * 16.0 + f)), p + Vector3(0, salto, 0))
			cu.set_instance_transform(q, t)
			var a := -2.75 + 0.08 * sin(_t * 1.1 + f)
			if int(s[5]) == 1 or _bote > 0.35:
				a = -0.30 + (0.34 + 0.2 * _bote) * sin(_t * (5.5 + 0.4 * (n % 4)) + f)
			br.set_instance_transform(q, t * Transform3D(Basis(Vector3(0, 0, 1), a), ho))
