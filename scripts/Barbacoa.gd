extends Node3D
## La barbacoa de Bob: el ahumador con ruedas y Bob, que da la vuelta a las hamburguesas sin soltar la suya.
## Modelado en pruebas/real/barbacoa.py; lo mueve RemolqueVivo.gd (paso(coche, dt); sin coche, en el taller)

const Real := preload("res://scripts/Real.gd")
const N := "barbacoa"
const E := 1.32
const SITIO := Vector3(0.66, 0.768, -0.396)          # los pies de Bob en la plataforma
const MIRA := -2.0                                    # de cara a la parrilla, algo vuelto hacia atrás
var _bob: Node3D
var _cab: MeshInstance3D
var _bra: MeshInstance3D
var _ban: MeshInstance3D
var _car: MeshInstance3D
var _rue: Array = []
var _humo: GPUParticles3D
var _t := 0.0
var _giro := 0.0
var _lad := 0.0
var _incl := 0.0
var _bote := 0.0
var _v := 0.0


func _pon(parte: String, padre: Node3D, sitio := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Real.malla(N, parte)
	mi.material_override = Real.material(N)
	mi.position = sitio
	padre.add_child(mi)
	return mi


func montar() -> void:
	_pon("caja", self)
	for s in [1.0, -1.0]:
		_rue.append(_pon("rueda", self, Vector3(s * E, 0.30 * E, 0)))
	_bob = Node3D.new()
	add_child(_bob)
	_pon("bob", _bob)
	_cab = _pon("bob_cab", _bob, Vector3(0, 1.665, 0.055) * E)
	_bra = _pon("bob_brazo", _bob, Vector3(-0.255, 1.42, -0.01) * E)
	_ban = _pon("bandera", self, Vector3(0.78, 2.72, -1.66) * E)
	_ban.material_override = Real.Circo.material_de(N, "bandera", Real.material(N), Real.CODIGO)
	_car = _pon("carne", self)
	_humo = Efectos.humareda(34 if not Datos.graficos_bajos else 16, 2.6, 0.7, 2.6, Color(0.55, 0.55, 0.58, 0.7), Color(0.75, 0.75, 0.78, 0.0))
	_humo.position = Vector3(-0.34, 3.10, 0.64) * E
	_humo.emitting = true
	add_child(_humo)
	var bra := Efectos.humareda(12 if not Datos.graficos_bajos else 6, 1.3, 0.5, 1.3, Color(0.9, 0.9, 0.92, 0.35), Color(1, 1, 1, 0.0))
	bra.position = Vector3(-0.30, 1.5, -0.1) * E
	bra.emitting = true
	add_child(bra)
	paso(null, 0.0)


func paso(c: CocheSim, dt: float) -> void:
	_t += dt
	var v := c.vf if c != null else 0.0
	_giro = fposmod(_giro + v * dt, TAU * 100.0)
	for k in 2:
		(_rue[k] as Node3D).basis = Basis(Vector3.UP, PI if k == 1 else 0.0) * Basis(Vector3.RIGHT, (_giro if k == 0 else -_giro) / (0.30 * E))
	_lad = lerpf(_lad, clampf(-(c.lat_acel if c != null else 0.0) * 0.022, -0.24, 0.24), minf(1.0, dt * 5.0))
	if dt > 0.0:
		_incl = lerpf(_incl, clampf(-(v - _v) / dt * 0.012, -0.16, 0.24), minf(1.0, dt * 4.0))
	_v = v
	_bote = maxf(0.0, _bote - dt * 1.3)
	if c != null and c.golpe > 0.5:
		_bote = 1.0
	var va := clampf(absf(v) / 22.0, 0.0, 1.0)
	# la vuelta a la hamburguesa: cada 2,2 s, un golpe de muñeca y la carne da dos vueltas en el aire
	var u := fposmod(_t / 2.2, 1.0)
	var golpe := smoothstep(0.0, 0.10, u) * (1.0 - smoothstep(0.10, 0.34, u))
	var vuela := clampf(u / 0.42, 0.0, 1.0)
	_car.transform = Transform3D(Basis(Vector3.RIGHT, vuela * TAU * 1.5), Vector3(-0.26, 1.425 + 0.95 * 4.0 * vuela * (1.0 - vuela), -0.34) * E)
	var salto := (absf(sin(_t * 11.0)) * 0.10 * _bote + 0.012 * absf(sin(_t * 9.0)) * va) * E
	_bob.transform = Transform3D(Basis(Vector3(0, 0, 1), _lad) * Basis(Vector3.RIGHT, _incl) * Basis(Vector3.UP, MIRA + 0.10 * sin(_t * 0.9)) * Basis(Vector3(0, 0, 1), 0.035 * sin(_t * 1.7) + 0.12 * _bote * sin(_t * 15.0)), SITIO + Vector3(0, salto, 0))
	_bra.basis = Basis(Vector3.RIGHT, -0.10 - 0.55 * golpe + 0.05 * sin(_t * 3.1))
	# mira la hamburguesa que vuela y, cuando no, la suya
	var mira := 1.0 - smoothstep(0.40, 0.55, u) + smoothstep(0.92, 1.0, u)
	_cab.basis = Basis(Vector3.UP, lerpf(0.42, -0.30, mira)) * Basis(Vector3.RIGHT, lerpf(0.10, -0.12 - 0.25 * vuela * (1.0 - vuela) * 4.0, mira) + 0.03 * sin(_t * 7.0) * (1.0 - mira))
	_ban.basis = Basis(Vector3.UP, 0.18 * sin(_t * 2.1) + _lad)
	_humo.amount_ratio = lerpf(0.5, 1.0, va)
