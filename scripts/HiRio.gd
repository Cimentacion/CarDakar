extends Node3D
## MODO HISTORIA: los ríos y el calor. El agua frena, salpica y, si llega a la toma de aire, ahoga el motor:
## hay que sacarlo a empujones (o con el cable) y esperar a que se seque. Las piezas que meten aire suben la toma.

const Ag := preload("res://scripts/HiAgua.gd")
const Audio := preload("res://scripts/Audio.gd")
const SECA := 7.0          # segundos fuera del agua hasta que vuelve a arrancar

var h          # Historia.gd
var ca := 0.0          # 0..1: lo que aprieta el calor aquí
var grados := 30.0
var moja := 0.0          # lo que me cubre a mí
var cerca_agua := false
var hondo := 0.0          # el coche que llevo: agua que tiene debajo…
var aguanta := 0.5          # …la que aguanta…
var traga := 0.0          # …y lo cerca que está de ahogarse
var _t := 0.0
var _cl_antes := 0.0
var _agua := {}          # coche → agua que le cubre
var _gotas := {}          # coche → partículas
var _ola_t := {}


func paso(dt: float) -> void:
	_t -= dt
	if _t <= 0.0:
		_t = 0.25
		var q: Array = Ag.calor(h.mu, h.p)
		ca = q[0]
		grados = q[1]
		if ca > 0.35 and _cl_antes <= 0.35:
			h.pn.titulo("%d grados" % int(q[2]), "Aquí los motores se calientan casi el doble. Vigila el agua")
			_cl_antes = 1.0
		elif ca < 0.05:
			_cl_antes = 0.0
		cerca_agua = false
		if not h.a_pie():
			var c: CocheSim = h.ca.vivos.get(h.coche)
			if c != null:
				for i in 4:
					cerca_agua = cerca_agua or Ag.cubre(h.mu, c.pos + c.adelante() * (12.0 + 14.0 * i)) > 0.1
	var antes := moja
	moja = Ag.cubre(h.mu, h.p) if h.a_pie() else 0.0
	if moja > 0.35 and antes < 0.08:
		Audio.en("chapuzon", h.p, 0.5, 1.3)
	for c: CocheSim in h.ca.coches:
		if c.pos.distance_squared_to(h.p) > 40000.0 and not _agua.has(c.id):
			continue
		_coche(c, dt)
	for id: int in _gotas.keys():
		if not h.ca.vivos.has(id):
			(_gotas[id] as Node).queue_free()
			_gotas.erase(id)
			_agua.erase(id)


func _coche(c: CocheSim, dt: float) -> void:
	var f := c.adelante()
	var d := maxf(Ag.cubre(h.mu, c.pos), Ag.cubre(h.mu, c.pos + f * (c.semi * 0.8 if c.vf >= 0.0 else -c.semi * 0.8)))
	var antes := float(_agua.get(c.id, 0.0))
	var v := Vector2(c.vel.x, c.vel.z).length()
	c.set_meta("agua", d)
	if d > 0.02:
		_agua[c.id] = d
		c.set_meta("rio", c.pos)
		if antes <= 0.08 and d > 0.08 and v > 4.5:
			Audio.en("chapuzon", c.pos, clampf(v / 14.0, 0.35, 1.0), 1.0)
			for s: float in [-1.0, 1.0]:          # dos cortinas de agua
				h.arm.nube(c.pos + f * c.semi * 0.6 + c.izquierda() * s * (c.radio_c + 0.4) + Vector3(0, 0.3, 0), Color(0.90, 0.95, 0.97, 0.75), c.izquierda() * s * (1.5 + v * 0.15) + f * v * 0.35 + Vector3(0, 1.6 + v * 0.16, 0), 1.0 + v * 0.05, 5)
		_ola_t[c.id] = float(_ola_t.get(c.id, 0.0)) - dt
		if v > 1.4 and float(_ola_t[c.id]) <= 0.0:
			_ola_t[c.id] = 0.34
			Audio.en("vadea", c.pos, clampf(0.25 + v * 0.05, 0.2, 0.7), 0.8)
	elif antes > 0.0:
		_agua.erase(c.id)
	_salpica(c, d, v)
	if c.remoto or not h.mia(c.id):
		return
	if d > 0.03 and not h.ca.empujes.has(c.id):          # el agua frena, y cuanto más honda y más deprisa, más
		var k := exp(-(0.20 * d + 0.85 * d * d + 0.075 * v * d) * dt)
		c.vel.x *= k
		c.vel.z *= k
		c.vf *= k
		c.temp = move_toward(c.temp, minf(c.temp, 0.45), dt * 0.05 * minf(1.0, d))          # y refresca
	var vh: Dictionary = h._vh(c.id)
	if float(vh.get("ahogado", 0.0)) > 0.0:
		c.motor_on = false
		if d < 0.14:
			vh["ahogado"] = maxf(0.0, float(vh["ahogado"]) - dt / SECA)
			if float(vh["ahogado"]) <= 0.0:
				vh.erase("ahogado")
				h._pide({"q": "coche", "id": c.id, "s": true, "d": {"ahogado": 0.0}})
				Audio.en("herramienta", c.pos, 0.5)
				if c.pos.distance_to(h.p) < 30.0:
					h.pn.avisa("Ya ha escurrido el agua: arranca", h.Panel_.VERDE, "s:tecnico")


## El que va al volante: ¿le llega el agua a la toma?
func al_volante(c: CocheSim, vh: Dictionary, dt: float) -> void:
	hondo = float(_agua.get(c.id, 0.0))
	aguanta = Ag.vadeo(vh["cfg"], c.st)
	if float(vh.get("ahogado", 0.0)) > 0.0:
		traga = 1.0
		c.motor_on = false
		c.gas = 0.0
		return
	var ri := hondo / aguanta
	var s := 0.0
	if ri > 1.0:
		s = 0.35 + 1.5 * (ri - 1.0)
	elif ri > 0.72 and absf(c.vf) < 0.9:          # parado con el agua al cuello
		s = 0.42 if c.motor_on else (2.5 if c.gas > 0.05 else 0.0)
	if s > 0.0 and (c.motor_on or c.gas > 0.05):
		traga += s * dt
	else:
		traga = maxf(0.0, traga - dt * (0.35 if hondo > 0.05 else 0.9))
	if traga >= 1.0:
		_ahoga(c, vh)


func _ahoga(c: CocheSim, vh: Dictionary) -> void:
	traga = 1.0
	vh["ahogado"] = 1.0
	c.motor_on = false
	c.gas = 0.0
	Audio.en("ahoga", c.pos, 1.0)
	h.arm.nube(c.pos + Vector3(0, 1.0, 0) + c.adelante() * c.semi, Color(0.95, 0.96, 0.97, 0.8), Vector3(0, 1.6, 0), 1.3, 6)
	h._cuenta_coche(c.id)


# ------------------------------------------------------------------ salpicaduras

static var _pm: ParticleProcessMaterial
static var _q: QuadMesh

func _salpica(c: CocheSim, d: float, v: float) -> void:
	var on := d > 0.06 and v > 1.6
	if not _gotas.has(c.id):
		if not on or _gotas.size() >= (4 if not Datos.graficos_bajos else 2):
			return
		if _pm == null:
			_pm = ParticleProcessMaterial.new()
			_pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
			_pm.emission_box_extents = Vector3(1.15, 0.05, 2.0)
			_pm.direction = Vector3(0, 1, -0.15)
			_pm.spread = 58.0
			_pm.initial_velocity_min = 1.6
			_pm.initial_velocity_max = 4.6
			_pm.gravity = Vector3(0, -9.0, 0)
			_pm.scale_curve = Efectos._curva(0.7, 1.25)
			_pm.scale_min = 0.10
			_pm.scale_max = 0.38
			_pm.color_ramp = Efectos._rampa(Color(0.90, 0.95, 0.96, 0.75), Color(0.85, 0.92, 0.95, 0.0))
			_q = QuadMesh.new()
			_q.size = Vector2(0.55, 0.55)
			_q.material = Efectos._mat_billboard(Efectos.tex_suave())
		var p := GPUParticles3D.new()
		p.amount = 190 if not Datos.graficos_bajos else 60
		p.lifetime = 0.7
		p.local_coords = false
		p.visibility_aabb = AABB(Vector3(-12, -4, -12), Vector3(24, 12, 24))
		p.process_material = _pm
		p.draw_pass_1 = _q
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)
		_gotas[c.id] = p
	var g: GPUParticles3D = _gotas[c.id]
	g.emitting = on
	if on:
		g.global_transform = Transform3D(Basis(Vector3.UP, c.yaw if c.vf >= 0.0 else c.yaw + PI), c.pos + Vector3(0, minf(d, 0.8) + 0.05, 0))
		g.amount_ratio = clampf(v / 10.0, 0.25, 1.0)
