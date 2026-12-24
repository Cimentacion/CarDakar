extends RefCounted
## El torito, La Goma, el ferry, la patera de los remeros y La Giganta.
## Cómo se mueve cada uno (mueve lo llama Real.gd) y lo que hacen a los de alrededor (lo llama Gentes.gd).

const Fig := preload("res://scripts/Figuras.gd")
const TIPOS := ["torito", "lancha", "ferry", "patera", "giganta"]
const SUBE_UNAS := 0.34         # lo que tardan las uñas en levantar al que pillan
const RODETE := Vector3(0, 1.98, 11.2)
const BRAZO_MAX := 0.55         # lo que gira la pluma a cada lado


static func _sobre(d: RefCounted, k: String, b: Basis, eje: Vector3) -> void:
	d._pon(k, b, eje - b * eje)


## Cabecea y se mece entero, alrededor de un punto: para lo que flota
static func _mece(d: RefCounted, b: Basis, eje: Vector3) -> Transform3D:
	var t := Transform3D(b, eje - b * eje)
	for k: String in d.p:
		(d.p[k] as Node3D).transform = t * (d.p[k] as Node3D).transform
	return t


## Acaba de disparar: se nota en que ha bajado la munición
static func _tiro(d: RefCounted, c: CocheSim, dt: float, dura: float) -> float:
	var tiro: float = maxf(0.0, float(d.get_meta("tiro", 0.0)) - dt)
	var mu: int = c.municion if c != null else -1
	if c == null:
		if fmod(d._t, 6.0) < dt:
			tiro = dura
	elif mu < int(d.get_meta("mu", mu)):
		tiro = dura
	d.set_meta("mu", mu)
	d.set_meta("tiro", tiro)
	return tiro


static func empezar(d: RefCounted, tipo: String, malla: Callable, mat: Material) -> void:
	match tipo:
		"patera":
			d.extra = Remeros.new()
			d.nodo.add_child(d.extra)
			d.extra.montar(malla, mat)
		"lancha":
			d.extra = _espuma()
			d.nodo.add_child(d.extra)


static func mueve(d: RefCounted, tipo: String, v: float, giro: float, c: CocheSim, dt: float) -> void:
	var t: float = d._t
	d._incl = lerpf(d._incl, giro, minf(1.0, dt * 5.0))
	var golpe: float = c.golpe if c != null else 0.0
	var va := absf(v)
	var cab := Basis(Vector3.UP, -d._incl * 0.5 + 0.12 * sin(t * 0.8)) * Basis(Vector3.RIGHT, 0.03 * sin(t * 2.1) + clampf(golpe, 0.0, 1.0) * 0.18)
	if tipo in ["lancha", "ferry", "patera"]:          # se mecen enteros: cada cuadro se parte del sitio de reposo
		for k: String in d.p:
			(d.p[k] as Node3D).transform = d.reposo[k]
	match tipo:
		"torito":
			d._pon("cabeza", cab)
			var tiro := _tiro(d, c, dt, 0.7)
			# las uñas: a un palmo del suelo, y arriba de golpe cuando pillan a alguien
			var quiere := 0.10 + 0.03 * sin(t * 1.3)
			var prisa := 3.0
			if c != null and c.robo_o != null and c.robo_t < 1.5:
				quiere = 2.0 if c.robo_t < 0.8 else 0.10
				prisa = 11.0 if c.robo_t < 0.8 else 3.0
			elif tiro > 0.35:
				quiere = 1.1
				prisa = 10.0
			elif c == null and fmod(t, 6.0) > 3.4:
				quiere = 1.3
			d._k = lerpf(d._k, quiere, 1.0 - exp(-prisa * dt))
			d._pon("horquilla", Basis(), Vector3(0, d._k, 0))
			d._pon("mastil", Basis(), Vector3(0, maxf(0.0, d._k - 0.5) * 0.55, 0))
			# las cajas van sueltas encima del palé
			var s: Array = d.get_meta("cajas", [Vector2.ZERO, Vector2.ZERO, v])
			var ac := clampf((v - float(s[2])) / maxf(dt, 0.001), -25.0, 25.0)
			var la := clampf(c.lat_acel if c != null else 0.0, -15.0, 15.0)
			var a: Vector2 = s[0]
			var w: Vector2 = s[1]
			w += (Vector2(la, -ac) * 0.35 - a * 120.0 - w * 7.0 + Vector2(0, golpe * 9.0 if golpe > 0.12 else 0.0)) * dt
			a = (a + w * dt).limit_length(0.13)
			d.set_meta("cajas", [a, w, v])
			var ba := Basis(Vector3(0, 0, 1), a.x) * Basis(Vector3.RIGHT, -a.y)
			var eje := Vector3(0, 0.33, 2.25)
			d._pon("carga", ba, Vector3(0, d._k, 0) + eje - ba * eje)
		"lancha":
			d._pon("cab_0", cab)
			d._pon("cab_1", Basis(Vector3.UP, 0.9 * sin(t * 0.55)) * Basis(Vector3.RIGHT, 0.05 * sin(t * 1.7)))          # este mira a ver si viene alguien
			d._pon("cab_2", Basis(Vector3.UP, 1.1 * sin(t * 0.4 + 1.0)))
			for k in 4:
				d._pon("motor_%d" % k, Basis(Vector3.UP, d._incl * 0.42) * Basis(Vector3.RIGHT, -0.05 - 0.10 * clampf(va / 40.0, 0.0, 1.0) + 0.006 * sin(t * 61.0 + k)))
			# levanta la proa al coger velocidad y va dando pantocazos
			var alza: float = lerpf(float(d.get_meta("alza", 0.0)), 0.115 * smoothstep(3.0, 26.0, va), 1.0 - exp(-2.5 * dt))
			d.set_meta("alza", alza)
			var bo := alza + 0.022 * sin(t * 6.3) * clampf(va / 25.0, 0.0, 1.0) + 0.012 * sin(t * 1.3)
			_mece(d, Basis(Vector3.RIGHT, -bo) * Basis(Vector3(0, 0, 1), -d._incl * 0.14 * clampf(va / 20.0, 0.0, 1.0) + 0.012 * sin(t * 1.1)), Vector3(0, 0.1, -3.6))
			if d.extra != null:
				(d.extra as GPUParticles3D).emitting = va > 4.0 or c == null
				(d.extra as GPUParticles3D).amount_ratio = clampf(va / 30.0, 0.5, 1.0)
		"ferry":
			var ab: float = lerpf(float(d.get_meta("proa", 0.0)), 1.0 if _tiro(d, c, dt, 1.5) > 0.0 else 0.0, 1.0 - exp(-7.0 * dt))
			d.set_meta("proa", ab)
			_sobre(d, "morro", Basis(Vector3.RIGHT, -1.15 * ab), Vector3(0, 3.35, 5.3))
			d._pon("rampa", Basis(Vector3.RIGHT, 0.24 * ab), Vector3(0, 0, 2.0 * ab))
			d._pon("radar", Basis(Vector3.UP, t * 2.4))
			_mece(d, Basis(Vector3.RIGHT, 0.008 * sin(t * 0.9)) * Basis(Vector3(0, 0, 1), 0.012 * sin(t * 0.7) - d._incl * 0.05 * clampf(va / 20.0, 0.0, 1.0)), Vector3.ZERO)
		"patera":
			var re: Remeros = d.extra
			if re == null:
				return
			re.avanza(va if c != null else 14.0, dt)
			d._pon("patron", Basis(Vector3.UP, -d._incl * 0.4 + 0.2 * sin(t * 0.6)) * Basis(Vector3.RIGHT, 0.10 * re.golpe_bombo()))
			d._pon("maza", Basis(Vector3.RIGHT, 1.24 * re.golpe_bombo()))
			# cada palada le da un tirón a la barca
			var tb := _mece(d, Basis(Vector3.RIGHT, 0.014 * sin(re.fase + 0.6) - 0.004) * Basis(Vector3(0, 0, 1), 0.014 * sin(t * 0.8) - d._incl * 0.06 * clampf(va / 20.0, 0.0, 1.0)), Vector3(0, 0.2, -2.0))
			re.transform = Transform3D(Basis(), Vector3(0, float(d.info.get("sube", 0.0)), 0)) * tb
			re.rema()
		"giganta":
			Maquinas.orugas(d, "giganta", v, giro, dt)
			var yaw := 0.16 * sin(t * 0.35)
			var brio := 1.1 + va * 0.07
			if c != null:
				yaw = c.torre_yaw
				if c.respeto_cd > 0.0:
					brio += 7.0 * c.respeto_cd
			d._k = lerpf(d._k, yaw, 1.0 - exp(-3.2 * dt))
			d._giro = fposmod(d._giro + brio * dt, TAU)
			var by := Basis(Vector3.UP, d._k)
			d._pon("torre", by)
			d._pon("rodete", by * Basis(Vector3.RIGHT, d._giro), by * RODETE - RODETE)
			var lu := Vector3(0, 10.85, -1.1)
			d._pon("luz_baliza", Basis(), by * lu - lu)
			(d.p["luz_baliza"] as Node3D).visible = fmod(t, 1.0) < 0.55


const Maquinas := preload("res://scripts/Maquinas.gd")


## Lo que levantan los cuatro motores
static func _espuma() -> GPUParticles3D:
	var p := Efectos.humareda(48 if not Datos.graficos_bajos else 20, 0.8, 1.0, 4.4, Color(1, 1, 1, 0.85), Color(0.95, 0.97, 1.0, 0.0))
	var pm: ParticleProcessMaterial = p.process_material
	pm.direction = Vector3(0, 0.75, -1)
	pm.spread = 24.0
	pm.initial_velocity_min = 5.0
	pm.initial_velocity_max = 11.0
	pm.gravity = Vector3(0, -9.0, 0)
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(1.1, 0.1, 0.2)
	p.position = Vector3(0, 0.25, -4.9)
	p.emitting = false
	return p


# ------------------------------------------------------------------ los ocho remeros

class Remeros extends Node3D:
	const E := 1.45
	const BZ := [2.30, 1.05, -0.20, -1.45]          # bancos
	const CADERA := Vector3(0.50, 0.90, 0.0)
	const TOLETE := Vector3(1.17, 1.02, -0.50)
	var fase := 0.0
	var _to: Array = []
	var _br: Array = []
	var _an: Array = []
	var _re: MultiMesh

	func montar(malla: Callable, mat: Material) -> void:
		var caja := AABB(Vector3(-6.0, 0.0, -5.5), Vector3(12.0, 4.0, 11.0))
		for k in 4:
			for q in [[_to, "torso_", 2], [_br, "brazo_", 4], [_an, "ante_", 4]]:
				(q[0] as Array).append(Fig.tropa(self, malla.call(str(q[1]) + str(k)), int(q[2]), caja))
				(get_child(-1) as MultiMeshInstance3D).material_override = mat
		_re = Fig.tropa(self, malla.call("remo"), 8, caja)
		(get_child(-1) as MultiMeshInstance3D).material_override = mat
		rema()

	func avanza(va: float, dt: float) -> void:
		fase = fposmod(fase + lerpf(1.5, 7.0, clampf(va / 32.0, 0.0, 1.0)) * dt, TAU)

	## 1 con la maza en el parche, 0 con el brazo arriba: un golpe por palada
	func golpe_bombo() -> float:
		return pow(0.5 + 0.5 * cos(fase), 3.0)

	func rema() -> void:
		# estirados y con la pala fuera en 0; tiran de 0 a π con la pala dentro
		var le := 0.12 + 0.34 * cos(fase)
		var h := Vector3(0.52, 0.90 + 0.245 + 0.075 * sin(fase), -(0.50 + 0.20 * cos(fase)))
		var dentro := smoothstep(-0.35, 0.35, sin(fase))
		var tb := Basis(Vector3.RIGHT, le)
		for l in 2:
			var s := 1.0 if l == 0 else -1.0
			for k in 4:
				var o := Vector3(0, 0, BZ[k])
				var base := Transform3D(Basis(Vector3.UP, PI), (Vector3(s * CADERA.x, CADERA.y, 0) + o) * E)
				(_to[k] as MultiMesh).set_instance_transform(l, base * Transform3D(tb * Basis(Vector3.UP, s * 0.10), Vector3.ZERO))
				var lo := Vector3(s * TOLETE.x, TOLETE.y, TOLETE.z) + o
				var u := (lo - (Vector3(s * h.x, h.y, h.z) + o)).normalized()
				# la pala: de canto fuera del agua, de plano al tirar
				var y := (Vector3.UP - u * u.y).normalized()
				var br := Basis(u, y, u.cross(y)) * Basis(Vector3.RIGHT, PI * 0.5 * dentro)
				_re.set_instance_transform(l * 4 + k, Transform3D(br.scaled_local(Vector3.ONE), lo * E))
				var inv := base.affine_inverse()
				for m in 2:
					var sm := 1.0 if m == 0 else -1.0          # brazo del lado +x del remero
					# a babor el remero tiene el remo a su izquierda y a estribor a su derecha
					var ag := lo - u * (0.65 - 0.13 * sm * -s)
					var mano: Vector3 = inv * (ag * E) + Vector3(0, 0.05, 0)
					var ho: Vector3 = tb * (Vector3(sm * 0.185, 0.385, -0.010) * E)
					var qa := Fig.brazo(ho, mano, 0.27 * E, 0.336 * E, Vector3(sm * 0.75, -1.0, -0.35))
					(_br[k] as MultiMesh).set_instance_transform(l * 2 + m, base * (qa[0] as Transform3D))
					var an: Transform3D = qa[1]
					var yy := an.basis.y
					var xx := (Vector3.RIGHT - yy * yy.x).normalized()
					(_an[k] as MultiMesh).set_instance_transform(l * 2 + m, base * Transform3D(Basis(xx, yy, xx.cross(yy)), an.origin))


# ------------------------------------------------------------------ lo que le hacen a los demás

static func _vale(c: CocheSim, o: CocheSim) -> bool:
	return o != c and o.volcado_t <= 0.0 and o.fantasma_t <= 0.0 and not o.atraviesa()


## El torito: al que tiene justo delante le mete las uñas, lo levanta y se lo echa por encima
static func horquilla(ca, c: CocheSim, dt: float, toca: bool) -> void:
	c.robo_t += dt
	c.robo_cd = maxf(0.0, c.robo_cd - dt)
	if c.volcado_t > 0.0 or ca.estado != "corriendo":
		return
	if c.robo_o != null and c.robo_t >= SUBE_UNAS and c.robo_t - dt < SUBE_UNAS:
		var v: CocheSim = c.robo_o
		if v.pos.distance_squared_to(c.pos) < 13.0 * 13.0:
			if ca.armas.autoridad:
				ca.armas._aplicar(v, "horquilla", c.vel * 0.35 - c.adelante() * 9.0 + Vector3(0, 12.5, 0), c.id)
			if ca._cerca_camara(c.pos, 90.0):
				ca.Son.en("gancho", ca.M(v.pos), 0.9, 1.1, 120.0)
	if c.robo_cd > 0.0 or not toca:
		return
	var pu: Vector3 = c.pos + c.adelante() * (c.semi + c.radio_c + 1.0)
	for o: CocheSim in ca.coches:
		if not _vale(c, o) or not o.en_suelo:
			continue
		var d: Vector3 = o.pos - pu
		if absf(d.y) > 2.5:
			continue
		var ej := o.base.z
		d -= ej * clampf(d.dot(ej), -o.semi, o.semi)
		d.y = 0.0
		if d.length() < 1.9 + o.radio_c:
			c.robo_o = o
			c.robo_t = 0.0
			c.robo_cd = 2.6
			return


## La patera: el que se arrima a los lados se lleva un remazo por cada palada
static func remazo(ca, c: CocheSim, dt: float, toca: bool) -> void:
	c.respeto_cd = maxf(0.0, c.respeto_cd - dt)
	if c.respeto_cd > 0.0 or not toca or not ca.armas.autoridad or c.volcado_t > 0.0 or ca.estado != "corriendo":
		return
	var iz := c.izquierda()
	var ad := c.adelante()
	var dio := false
	for o: CocheSim in ca.coches:
		if not _vale(c, o) or o.elev > 1.2:
			continue
		var d: Vector3 = o.pos - c.pos
		if absf(d.y) > 2.5 or d.length_squared() > 120.0:
			continue
		var x := d.dot(iz)
		if absf(d.dot(ad)) < 4.6 + o.semi and absf(x) > 1.2 and absf(x) < 5.2 + o.radio_c:
			ca.armas._aplicar(o, "remazo", iz * signf(x) * 8.5 - ad * 4.0 + Vector3(0, 4.6, 0), c.id)
			dio = true
	if dio:
		c.respeto_cd = 0.8


## La Giganta: la pluma busca al de delante y el rodete se lo lleva a paladas para atrás
static func rodete(ca, c: CocheSim, dt: float, toca: bool) -> void:
	c.respeto_cd = maxf(0.0, c.respeto_cd - dt)
	if not toca:
		return
	if c.volcado_t > 0.0 or ca.estado != "corriendo":
		c.torre_yaw = 0.0
		return
	var ad := c.adelante()
	var iz := c.izquierda()
	var mejor: CocheSim = null
	var dm := 24.0
	for o: CocheSim in ca.coches:
		if not _vale(c, o):
			continue
		var d: Vector3 = o.pos - c.pos
		var z := d.dot(ad)
		if z < 5.0 or absf(d.y) > 5.0 or absf(atan2(d.dot(iz), z)) > BRAZO_MAX + 0.15:
			continue
		if d.length() < dm:
			dm = d.length()
			mejor = o
	if mejor != null:
		var q: Vector3 = mejor.pos - c.pos
		c.torre_yaw = clampf(atan2(q.dot(iz), q.dot(ad)), -BRAZO_MAX, BRAZO_MAX)
	else:
		c.torre_yaw = clampf(-c.giro * 0.25, -0.25, 0.25)
	if c.respeto_cd > 0.0 or not ca.armas.autoridad:
		return
	var pu: Vector3 = c.pos + (ad * cos(c.torre_yaw) + iz * sin(c.torre_yaw)) * RODETE.z
	for o: CocheSim in ca.coches:
		if not _vale(c, o) or not o.en_suelo:
			continue
		var d: Vector3 = o.pos - pu
		if absf(d.y) > 4.5:
			continue
		d.y = 0.0
		if d.length() < 2.6 + o.radio_c:
			ca.armas._aplicar(o, "rodete", c.vel * 0.3 - ad * 15.0 + iz * randf_range(-5.0, 5.0) + Vector3(0, 13.5, 0), c.id)
			c.respeto_cd = 0.7
			c.golpe = maxf(c.golpe, 0.15)
			return
