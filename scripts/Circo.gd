extends RefCounted
## Los dos elefantes de guerra, la carroza de los toldos, La Verbena, La Cuña, El Auriga, El Tremendo y El Bocata.
## Cómo se mueve cada uno (lo llama Real.gd) y lo que hacen a los de alrededor (lo llama Gentes.gd). Se esculpen en pruebas/real.

const Fig := preload("res://scripts/Figuras.gd")
const Huesos := preload("res://scripts/Huesos.gd")
const Astillero := preload("res://scripts/Astillero.gd")
const TIPOS := ["elefante", "elefante_acero", "carroza", "altavoces", "cuna", "cuadriga", "acorazado", "bote"]

# ------------------------------------------------------------------ materiales que no son los de todos

static func material_de(tipo: String, k: String, base: ShaderMaterial, codigo: String) -> Material:
	if k == "animal":
		var m := Huesos.material(base, codigo, 25)          # uno por animal: cada cual lleva su paso
		var quieto: Array = []
		for i in 25:
			quieto.append(Transform3D())
		Huesos.doblar(m, quieto, E)
		return m
	if k.begins_with("bandera"):
		return Huesos.material_viento(base, codigo, Vector3.ZERO, Vector3(0, 0, -1), 0.9, 0.16, 9.0)
	if k == "capa":
		return Huesos.material_viento(base, codigo, Vector3.ZERO, Vector3(0, -0.85, -0.52), 1.25, 0.10, 8.0)
	return null


# ------------------------------------------------------------------ el elefante

const E := 1.12
## articulaciones en reposo, lado +x y sin agrandar: las mismas que en pruebas/real/elefante.py
const LOMO := Vector3(0, 2.0, -0.1)
const NUCA := Vector3(0, 2.45, 1.25)
const TROMPA := [Vector3(0, 2.28, 2.00), Vector3(0, 2.04, 2.12), Vector3(0, 1.80, 2.19), Vector3(0, 1.56, 2.22), Vector3(0, 1.32, 2.23), Vector3(0, 1.08, 2.23), Vector3(0, 0.84, 2.23), Vector3(0, 0.62, 2.25)]
const PATAS := [[Vector3(0.42, 1.85, 0.85), Vector3(0.43, 0.86, 0.86), Vector3(0.43, 0.30, 0.84)], [Vector3(0.42, 1.75, -0.95), Vector3(0.44, 1.02, -0.84), Vector3(0.44, 0.30, -0.95)]]
const OREJA := Vector3(0.40, 2.50, 1.40)
const RABO := Vector3(0, 2.36, -1.45)
const FASE := [0.25, 0.75, 0.0, 0.5]          # delante izq., delante der., detrás izq., detrás der.
const TROMPAZO := 1.5                          # lo que tarda en volver a dar


static func _x(a: float) -> Basis:
	return Basis(Vector3.RIGHT, a)


static func _dobla(padre: Transform3D, desde: Vector3, b: Basis, en: Vector3) -> Transform3D:
	return padre * Transform3D(b, en - desde)


## f = vueltas del paso · k = 0 parado … 1 a la carrera · golpe = 1 → 0 el trompazo (lado = ±1) · echado = 0..1 tumbado a descansar
static func huesos(f: float, k: float, t: float, giro: float, golpe: float, lado: float, echado: float, embiste: bool) -> Array:
	var c := TAU * f
	var va := smoothstep(0.0, 0.25, k)
	var y := (0.045 * absf(sin(c * 2.0)) * va + 0.012 * sin(t * 1.3) * (1.0 - va)) - 1.02 * echado
	var tr := Transform3D(Basis(Vector3.UP, 0.05 * sin(c) * va) * Basis(Vector3(0, 0, 1), 0.050 * sin(c) * va - giro * 0.05) * _x(0.035 * k * sin(c * 2.0 + 0.6) - 0.02 * k), LOMO + Vector3(0.05 * sin(c) * va, y, 0))
	var r: Array = [tr]
	# la cabeza cabecea con el paso; al dar el trompazo baja y barre
	var sube := sin(PI * clampf(golpe, 0.0, 1.0))
	var ca := _dobla(tr, LOMO, Basis(Vector3.UP, -giro * 0.30 + 0.10 * sin(t * 0.6) * (1.0 - va) + lado * 0.45 * sube * (0.2 if embiste else 1.0)) * _x(0.07 * va * sin(c * 2.0 - 0.8) + 0.04 * sin(t * 0.9) + (0.42 * sin(TAU * golpe) if embiste else 0.10 * sube) + 0.25 * echado), NUCA)
	r.append(ca)
	var pa := ca
	var an := NUCA
	for i in 8:
		var u := i / 7.0
		# suelta se mece como un péndulo; corriendo la recoge; al golpear la levanta y la descarga
		var dx := -0.05 - 0.16 * k * u + 0.07 * sin(c * 2.0 - 1.2 - u * 2.2) * va + 0.05 * sin(t * 1.1 - u * 2.5) - 0.34 * sube * (1.0 if not embiste else 1.35) * (0.4 + 0.6 * u) + 0.10 * echado
		var dz := (0.07 * sin(c - 0.6 - u * 1.8) * va + 0.075 * sin(t * 0.8 - u * 2.0) * (1.0 - va) - giro * 0.05) + lado * 0.30 * sin(TAU * golpe) * (0.15 if embiste else 1.0)
		pa = _dobla(pa, an, Basis(Vector3(0, 0, 1), dz) * _x(dx), TROMPA[i])
		an = TROMPA[i]
		r.append(pa)
	var hu := {}
	for l in 4:
		var s := Vector3(1, 1, 1) if l % 2 == 0 else Vector3(-1, 1, 1)
		var q: Array = PATAS[l / 2]
		var u := fposmod(f - float(FASE[l]), 1.0)
		var am := lerpf(0.20, 0.47, k) * va
		var apoyo := lerpf(0.68, 0.52, k)
		var a := lerpf(-am, am, u / apoyo) if u < apoyo else lerpf(am, -am, smoothstep(0.0, 1.0, (u - apoyo) / (1.0 - apoyo)))
		var v := clampf((u - apoyo) / (1.0 - apoyo), 0.0, 1.0)
		var dob := sin(PI * v) * lerpf(0.55, 0.80, k) * va
		if l == int(floorf(t / 5.0)) % 4 and va < 0.05:          # parado, de vez en cuando cambia una pata
			var w := sin(PI * clampf(fposmod(t, 5.0) / 1.1, 0.0, 1.0))
			dob += 0.5 * w
			a -= 0.16 * w
		a = lerpf(a, -1.25 if l < 2 else -0.95, echado)
		dob = lerpf(dob, 2.35 if l < 2 else 2.0, echado)
		var hb: Basis = tr.basis.inverse() * Basis(Vector3.UP, 0.0) * _x(a)          # las patas caen a plomo aunque el lomo se mueva
		var h := _dobla(tr, LOMO, hb, (q[0] as Vector3) * s)
		var ro := _dobla(h, (q[0] as Vector3) * s, _x(dob), (q[1] as Vector3) * s)
		var pi := _dobla(ro, (q[1] as Vector3) * s, _x(clampf(-a * 0.85 + dob * 0.22, -0.8, 0.5) * (1.0 - echado)), (q[2] as Vector3) * s)
		hu[l] = [h, ro, pi]
	for d in 2:
		for m in 3:
			for l in 2:
				r.append(hu[d * 2 + l][m])
	# las orejas se abanican, y se abren enteras cuando va a dar
	for l in 2:
		var s := 1.0 if l == 0 else -1.0
		var ab := 0.20 * sin(t * 2.3 + l * 0.5) + 0.12 * sin(c * 2.0 + l) * va - 0.05 - 0.45 * sube
		r.append(_dobla(ca, NUCA, Basis(Vector3.UP, s * ab), OREJA * Vector3(s, 1, 1)))
	r.append(_dobla(tr, LOMO, Basis(Vector3(0, 0, 1), 0.28 * sin(t * 1.9) + 0.12 * sin(c)) * _x(0.10 + 0.25 * k), RABO))
	# por la inversa de su reposo
	var reposo: Array = [LOMO, NUCA] + TROMPA
	for d in 2:
		for m in 3:
			for l in 2:
				reposo.append((PATAS[d][m] as Vector3) * Vector3(1 if l == 0 else -1, 1, 1))
	reposo.append_array([OREJA, OREJA * Vector3(-1, 1, 1), RABO])
	for i in r.size():
		r[i] = (r[i] as Transform3D) * Transform3D(Basis(), -(reposo[i] as Vector3))
	return r


## Lo que va atado a un hueso: la torre, la tropa, el cornaca…
static func _atado(d: RefCounted, k: String, h: Transform3D, b := Basis()) -> void:
	var re: Transform3D = d.reposo[k]
	var su := Vector3(0, float(d.info.get("sube", 0.0)), 0)
	(d.p[k] as Node3D).transform = Transform3D(Basis(), su) * Transform3D(h.basis, h.origin * E) * Transform3D(re.basis * b, re.origin - su)


static func _elefante(d: RefCounted, tipo: String, v: float, giro: float, c: CocheSim, dt: float) -> void:
	var va := absf(v)
	var acero := tipo == "elefante_acero"
	var k := clampf(va / 26.0, 0.0, 1.0)
	d._k = lerpf(d._k, k if va > 0.4 else 0.0, 1.0 - exp(-4.0 * dt))
	d._giro = fposmod(d._giro + signf(v) * minf(va * 0.36, 0.55 + va * 0.055) * dt, 1.0)
	var go: float = 0.0
	if c != null:
		go = clampf((c.respeto_cd - (TROMPAZO - 0.75)) / 0.75, 0.0, 1.0)
	elif fmod(d._t, 9.0) < 0.9:
		go = 1.0 - fmod(d._t, 9.0) / 0.9
	var la: float = signf(c.torre_yaw) if c != null and c.torre_yaw != 0.0 else 1.0
	var ech: float = move_toward(float(d.get_meta("echado", 0.0)), 1.0 if c != null and c.desmayo_t > 0.8 else 0.0, dt * 0.9)
	d.set_meta("echado", ech)
	var l := huesos(d._giro, d._k, d._t, d._incl, go, la, smoothstep(0.0, 1.0, ech), acero)
	Huesos.doblar((d.p["animal"] as MeshInstance3D).material_override, l, E)
	var tr: Transform3D = l[0]
	var tiro := Astillero._tiro(d, c, dt, 0.45)
	for q: String in d.p:
		if q == "animal":
			continue
		var b := Basis()
		var h := tr
		if q.begins_with("tropa_"):          # se vuelven hacia el que apuntan y acusan el tiro
			var n := int(q.substr(6))
			var yw: float = c.torre_yaw if c != null else 0.6 * sin(d._t * 0.5)
			var suyo := lerpf(float(d.get_meta(q, 0.0)), clampf(yw, -1.5, 1.5) + 0.08 * sin(d._t * 1.1 + n * 2.0), 1.0 - exp(-5.0 * dt))
			d.set_meta(q, suyo)
			b = Basis(Vector3.UP, suyo) * _x(0.03 * sin(d._t * 1.7 + n) - (0.10 * tiro / 0.45 if n < 2 else 0.0))
		elif q == "penacho":
			h = l[1]
		elif q == "cornaca":
			b = Basis(Vector3(0, 0, 1), 0.04 * sin(TAU * d._giro))
		_atado(d, q, h, b)


# ------------------------------------------------------------------ los demás

static func mueve(d: RefCounted, tipo: String, v: float, giro: float, c: CocheSim, dt: float) -> void:
	var t: float = d._t
	d._incl = lerpf(d._incl, giro, minf(1.0, dt * 5.0))
	var va := absf(v)
	var golpe: float = c.golpe if c != null else 0.0
	var cab := Basis(Vector3.UP, -d._incl * 0.5 + 0.12 * sin(t * 0.8)) * _x(0.03 * sin(t * 2.1) + clampf(golpe, 0.0, 1.0) * 0.18)
	if not tipo.begins_with("elefante"):
		for k: String in d.p:
			(d.p[k] as Node3D).transform = d.reposo[k]
	# los barcos van un palmo metidos en la arena
	var hunde := 0.12 if tipo == "bote" else (0.07 if tipo == "acorazado" else 0.0)
	match tipo:
		"elefante", "elefante_acero":
			_elefante(d, tipo, v, giro, c, dt)
		"carroza":
			d._giro = fposmod(d._giro + v * dt / 1.30, TAU)
			for k in 4:
				d._pon("rueda_%d" % k, _x(d._giro))
			# la torre se vence en las curvas y los toldos van llegando tarde, cada uno un poco más que el de abajo
			var s: Array = d.get_meta("vaiven", [Vector2.ZERO, Vector2.ZERO, v])
			var ac := clampf((v - float(s[2])) / maxf(dt, 0.001), -25.0, 25.0)
			var la := clampf(c.lat_acel if c != null else 4.0 * sin(t * 0.9), -14.0, 14.0)
			var a: Vector2 = s[0]
			var w: Vector2 = s[1]
			w += (Vector2(la, -ac) * 0.22 - a * 38.0 - w * 3.2 + Vector2(0, golpe * 6.0 if golpe > 0.12 else 0.0)) * dt
			a = (a + w * dt).limit_length(0.11)
			d.set_meta("vaiven", [a, w, v])
			var bote := 0.006 * sin(t * 11.0) * clampf(va / 15.0, 0.0, 1.0)
			var tf := Transform3D()
			for k in 6:
				var id := "toldo_%d" % k if k < 5 else "remate"
				var pie := Vector3(0, 3.55 if k == 0 else (d.reposo["toldo_%d" % (k - 1)] as Transform3D).origin.y, 0)
				var ba := Basis(Vector3(0, 0, 1), a.x * (0.55 + 0.12 * k) + bote) * _x(-a.y * (0.55 + 0.12 * k) + 0.006 * sin(t * 1.7 + k))
				tf = tf * Transform3D(ba, pie - ba * pie)
				(d.p[id] as Node3D).transform = tf * (d.reposo[id] as Transform3D)
		"altavoces":
			# a 128 golpes por minuto, y más fuerte al soltar el bombazo
			var tiro := Astillero._tiro(d, c, dt, 0.6)
			var gol := pow(1.0 - fposmod(t * 2.133, 1.0), 3.0)
			var fu := 0.05 * gol + 0.10 * tiro
			for k in 4:
				var b2 := gol if k % 2 == 0 else pow(1.0 - fposmod(t * 2.133 + 0.5, 1.0), 3.0)
				d._pon("bombo_%d" % k, Basis(), Vector3(0, 0, 0.045 * b2 + 0.12 * tiro))
			d._pon("dj", Basis(Vector3.UP, 0.35 * sin(t * 1.1)) * _x(0.22 * gol - 0.05))
			(d.p["luz_0"] as Node3D).visible = fposmod(t * 1.066, 1.0) < 0.5
			(d.p["luz_1"] as Node3D).visible = not (d.p["luz_0"] as Node3D).visible
			d._pon("caja", Basis.from_scale(Vector3(1.0 + fu * 0.05, 1.0, 1.0)))
		"cuna":
			d._pon("cabeza", cab)
		"cuadriga":
			# se aguanta sola: se echa hacia delante para correr y hacia atrás para frenar
			var vf: float = d.get_meta("vf", v)
			var ac := clampf((v - vf) / maxf(dt, 0.001), -40.0, 40.0)
			d.set_meta("vf", v)
			d._k = lerpf(d._k, clampf(ac * 0.030 + v * 0.006, -0.30, 0.34) + 0.02 * sin(t * 1.9) + 0.012 * sin(t * 5.1), 1.0 - exp(-4.0 * dt))
			d._giro = fposmod(d._giro + v * dt / 0.39, TAU)
			for k in 2:
				d._pon("ruedita_%d" % k, _x(d._giro))
			d._pon("cabeza", cab)
			d._pon("capa", _x(0.10 + 0.70 * clampf(va / 28.0, 0.0, 1.0) + 0.04 * sin(t * 3.0)) * Basis(Vector3(0, 0, 1), d._incl * 0.15))
			var tiro := Astillero._tiro(d, c, dt, 0.55)
			var u := 1.0 - tiro / 0.55 if tiro > 0.0 else 1.0
			# latigazo hacia delante y vuelta a cogerla de atrás
			var br := _x(1.25 * sin(PI * minf(1.0, u * 1.25)) * (1.0 if u < 0.8 else 0.0) + 0.05 * sin(t * 1.3)) * Basis(Vector3.UP, 0.05 * sin(t * 0.9))
			d._pon("brazo", br)
			d._pon("jabalina", br)
			(d.p["jabalina"] as Node3D).visible = tiro <= 0.0 or u > 0.72
			var ru := {}
			for k in 2:
				ru[k] = (d.p["ruedita_%d" % k] as Node3D).transform
			Astillero._mece(d, _x(d._k) * Basis(Vector3(0, 0, 1), -d._incl * 0.10 * clampf(va / 15.0, 0.0, 1.0)), Vector3(0, 0.39, 0))
			for k in 2:
				(d.p["ruedita_%d" % k] as Node3D).transform = ru[k]
		"acorazado":
			_tremendo(d, va, c, cab, dt)
		"bote":
			var tiro := Astillero._tiro(d, c, dt, 0.7)
			var u := 1.0 - tiro / 0.7 if tiro > 0.0 else 1.0
			# un bocado cada tres segundos
			var bo := pow(maxf(0.0, sin(t * 2.1)), 6.0)
			var lanza := sin(PI * minf(1.0, u * 1.5)) if tiro > 0.0 else 0.0
			d._pon("brazo", _x(0.30 - 0.36 * bo - 1.3 * lanza + 0.02 * sin(t * 1.4)))
			d._pon("cabeza", cab * _x(0.05 * sin(t * 11.0) * (1.0 - bo) * float(fposmod(t, 6.0) < 4.5) + 0.14 * bo))
			var tem := 1.0 + 0.012 * sin(t * 13.0) * clampf(va / 12.0, 0.0, 1.0) + 0.04 * clampf(golpe, 0.0, 1.0) * sin(t * 30.0)
			d._pon("patron", Basis.from_scale(Vector3(tem, 2.0 - tem, tem)))
			# proa al cielo: cuanto más corre, más se empina
			d._k = lerpf(d._k, 0.24 + 0.16 * clampf(va / 25.0, 0.0, 1.0), 1.0 - exp(-2.0 * dt))
			Astillero._mece(d, _x(-d._k + 0.035 * sin(t * 1.5)) * Basis(Vector3(0, 0, 1), 0.05 * sin(t * 1.1) - d._incl * 0.12 * clampf(va / 15.0, 0.0, 1.0)), Vector3(0, 0.05, -1.35))
	if hunde > 0.0:
		for k: String in d.p:
			(d.p[k] as Node3D).position.y -= hunde


# ------------------------------------------------------------------ El Tremendo: el señor rema y las torretas buscan

const EA := 1.42
const CADERA := Vector3(0, 0.245, -0.42)

## La pala, el torso y los brazos en un momento de la palada
static func remo(f: float) -> Dictionary:
	# la pala entra por un lado y por el otro
	var ba := Basis(Vector3.UP, 0.42 * cos(f)) * Basis(Vector3(0, 0, 1), 0.60 * sin(f))
	var pc := Vector3(0, 0.735 + 0.03 * cos(f * 2.0), 0.02)
	var bt := Basis(Vector3.UP, 0.30 * cos(f)) * Basis(Vector3(0, 0, 1), 0.05 * sin(f)) * _x(0.06)
	var pt := CADERA * EA
	var r := {"pala": Transform3D(ba, pc * EA), "torso": Transform3D(bt, pt)}
	for l in 2:
		var s := 1.0 if l == 0 else -1.0
		var ho := pt + bt * (Vector3(s * 0.178, 0.388, 0.006) * EA)
		var mano := (pc + ba * Vector3(s * 0.36, 0, 0) + Vector3(0, 0.035, -0.045)) * EA
		var qa := Fig.brazo(ho, mano, 0.27 * EA, 0.336 * EA, Vector3(s * 0.8, -1.0, -0.30))
		r["brazo_%d" % l] = qa[0]
		var an: Transform3D = qa[1]
		var yy := an.basis.y
		var xx := (ba.x - yy * yy.dot(ba.x)).normalized()
		r["ante_%d" % l] = Transform3D(Basis(xx, yy, xx.cross(yy)), an.origin)
	return r


static func _tremendo(d: RefCounted, va: float, c: CocheSim, cab: Basis, dt: float) -> void:
	var t: float = d._t
	d._giro = fposmod(d._giro + lerpf(1.6, 9.0, clampf((va if c != null else 9.0) / 32.0, 0.0, 1.0)) * dt, TAU)
	var f: float = d._giro
	var su := Vector3(0, float(d.info.get("sube", 0.0)), 0)
	var cu := (d.reposo["cabeza"] as Transform3D).origin - CADERA * EA
	var x := remo(f)
	for k: String in x:
		(d.p[k] as Node3D).transform = Transform3D(Basis(), su) * (x[k] as Transform3D)
	var to: Transform3D = (d.p["torso"] as Node3D).transform
	(d.p["cabeza"] as Node3D).transform = Transform3D(to.basis * Basis(Vector3.UP, -0.24 * cos(f)) * cab, to * cu)
	var yw: float = c.torre_yaw if c != null else 0.7 * sin(t * 0.6)
	var tiro := Astillero._tiro(d, c, dt, 0.35)
	for k in 3:
		var quiere := yw + (PI if k == 2 else 0.0)          # la de popa, en reposo, mira atrás
		quiere = clampf(wrapf(quiere, -PI, PI), -2.3, 2.3)
		var ant: float = d.get_meta("t%d" % k, 0.0)
		ant = lerpf(ant, quiere, 1.0 - exp(-6.0 * dt))
		d.set_meta("t%d" % k, ant)
		var tb := Basis(Vector3.UP, ant)
		d._pon("torreta_%d" % k, tb, (d.reposo["torreta_%d" % k] as Transform3D).basis * tb * Vector3(0, 0, -0.10 * tiro / 0.35))
	d._pon("radar", Basis(Vector3.UP, t * 3.0))
	Astillero._mece(d, _x(0.012 * sin(t * 1.3) - 0.03 * clampf(va / 30.0, 0.0, 1.0)) * Basis(Vector3(0, 0, 1), 0.035 * sin(f) - d._incl * 0.10 * clampf(va / 15.0, 0.0, 1.0)), Vector3(0, 0.2, -0.3))


# ------------------------------------------------------------------ lo que le hacen a los demás

## El que esté tocando la parte de delante (ancho = a cada lado, alcance = desde el morro)
static func _delante(ca, c: CocheSim, alcance: float, ancho: float) -> CocheSim:
	var ad := c.adelante()
	var iz := c.izquierda()
	var mejor: CocheSim = null
	var dm := 1e9
	for o: CocheSim in ca.coches:
		if not Astillero._vale(c, o) or not o.en_suelo:
			continue
		var q: Vector3 = o.pos - c.pos
		if absf(q.y) > 3.5 or q.length_squared() > 900.0:
			continue
		var ej := o.base.z
		var pu: Vector3 = c.pos + ad * (c.semi + c.radio_c)
		var r: Vector3 = q + c.pos - pu
		r -= ej * clampf(r.dot(ej), -o.semi, o.semi)
		var z := r.dot(ad)
		var x := r.dot(iz)
		if z < -1.6 or z > alcance + o.radio_c or absf(x) > ancho + o.radio_c:
			continue
		if r.length() < dm:
			dm = r.length()
			mejor = o
	return mejor


## El elefante: trompazo al que tiene delante, y a un lado. El de acero mete los colmillos por debajo y lo tira por encima
static func trompa(ca, c: CocheSim, dt: float, toca: bool) -> void:
	c.respeto_cd = maxf(0.0, c.respeto_cd - dt)
	if c.respeto_cd > 0.0 or not toca or c.volcado_t > 0.0 or c.desmayo_t > 0.0 or ca.estado != "corriendo":
		return
	var o := _delante(ca, c, 1.6, 1.0)
	if o == null:
		return
	var iz := c.izquierda()
	var s := signf((o.pos - c.pos).dot(iz))
	s = 1.0 if s == 0.0 else s
	var acero := str(c.st.get("carroceria", "")) == "elefante_acero"
	c.respeto_cd = TROMPAZO
	c.torre_yaw = s * maxf(0.05, absf(c.torre_yaw))
	if ca.armas.autoridad:
		if acero:
			ca.armas._aplicar(o, "colmillada", c.vel * 0.3 - c.adelante() * 7.0 + iz * s * 3.0 + Vector3(0, 13.0, 0), c.id)
		else:
			ca.armas._aplicar(o, "trompazo", c.vel * 0.6 + iz * s * 13.0 + Vector3(0, 7.0, 0), c.id)
	if ca._cerca_camara(c.pos, 100.0):
		ca.Son.en("golpe3", ca.M(o.pos), 0.9, 0.7, 120.0)


## La carroza: ruedas de dos metros y medio. El que se mete debajo sale planchado
static func apisona(ca, c: CocheSim, dt: float, toca: bool) -> void:
	c.respeto_cd = maxf(0.0, c.respeto_cd - dt)
	if c.respeto_cd > 0.0 or not toca or not ca.armas.autoridad or c.volcado_t > 0.0 or ca.estado != "corriendo" or c.vf < 4.0:
		return
	var o := _delante(ca, c, 0.7, 1.6)
	if o == null:
		return
	ca.armas._aplicar(o, "apisonado", c.vel * 0.25 + c.izquierda() * (1.0 if (o.pos - c.pos).dot(c.izquierda()) > 0.0 else -1.0) * 4.0, c.id)
	c.respeto_cd = 0.8
	c.golpe = maxf(c.golpe, 0.2)


## La cuña: el que se la encuentra de cara (o por detrás) sube por la chapa y sale volando por encima
static func rampa(ca, c: CocheSim, dt: float, toca: bool) -> void:
	c.respeto_cd = maxf(0.0, c.respeto_cd - dt)
	if c.respeto_cd > 0.0 or not toca or not ca.armas.autoridad or c.volcado_t > 0.0 or ca.estado != "corriendo":
		return
	var o := _delante(ca, c, 0.9, 0.9)
	if o == null:
		return
	var ad := c.adelante()
	var cierre := (c.vel - o.vel).dot(ad)          # a lo que se le acerca
	if cierre < 1.5:
		return
	ca.armas._aplicar(o, "rampazo", o.vel * 0.55 + c.vel * 0.15 - ad * minf(5.0 + cierre * 0.18, 12.0) + Vector3(0, clampf(8.0 + cierre * 0.22, 8.0, 17.0), 0), c.id)
	c.respeto_cd = 0.5
