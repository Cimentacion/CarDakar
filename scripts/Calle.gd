extends RefCounted
## Los de la calle: moto-taxi, castañero, coche de pedales, burros con garrafas, moto hinchable, scooter, caseta con ruedas,
## coche de chapa, carroza de las campanas y palacio de chatarra. Cómo se mueven (Real.gd) y las ondas que sueltan (Armas.gd).

const Fig := preload("res://scripts/Figuras.gd")
const TIPOS := ["mototaxi", "castanas", "pedales", "burros", "hinchable", "scooter", "caseta", "chapero", "carroza", "cacharro"]
## Lo que se propaga: hasta dónde llega, a qué velocidad, el coseno del cono (−1 = a la redonda) y su color
const ONDAS := {
	"campanazo": {"radio": 27.0, "vel": 42.0, "cono": -1.0, "color": Color(1.0, 0.80, 0.25)},
	"bocinazo": {"radio": 34.0, "vel": 75.0, "cono": 0.80, "color": Color(1.0, 0.92, 0.35)},
	"pulso": {"radio": 42.0, "vel": 95.0, "cono": 0.86, "color": Color(0.35, 0.95, 1.0)},
	"vendaval": {"radio": 32.0, "vel": 48.0, "cono": 0.72, "color": Color(0.92, 0.95, 1.0)}}
const ES := 1.36          # a cuánto van los burros


static func _sobre(d: RefCounted, k: String, b: Basis, eje: Vector3) -> void:
	d._pon(k, b, eje - b * eje)


## Hueso que cuelga hacia −y de `a` y llega a `b`, con la puntera hacia +z
static func _hueso(a: Vector3, b: Vector3) -> Transform3D:
	var y := (a - b).normalized()
	var x := (Vector3.RIGHT - y * y.x).normalized()
	return Transform3D(Basis(x, y, x.cross(y)), a)


static func _pierna(d: RefCounted, muslo: String, pierna: String, cad: Vector3, pie: Vector3, l1: float, l2: float, polo: Vector3) -> void:
	var q := pie - cad
	var l := minf(q.length(), (l1 + l2) * 0.995)
	var e := q.normalized()
	var a := (l1 * l1 - l2 * l2 + l * l) / (2.0 * l)
	var w := (polo - e * polo.dot(e)).normalized()
	var ro := cad + e * a + w * sqrt(maxf(0.0, l1 * l1 - a * a))
	var su := Vector3(0, float(d.info.get("sube", 0.0)), 0)
	(d.p[muslo] as Node3D).transform = Transform3D(Basis(), su) * _hueso(cad, ro)
	(d.p[pierna] as Node3D).transform = Transform3D(Basis(), su) * _hueso(ro, cad + e * l)


static func _tiro(d: RefCounted, c: CocheSim, dt: float, dura: float, cada := 5.0) -> float:
	var tiro: float = maxf(0.0, float(d.get_meta("tiro", 0.0)) - dt)
	var mu: int = c.municion if c != null else -1
	if c == null:
		if fmod(d._t, cada) < dt:
			tiro = dura
	elif mu < int(d.get_meta("mu", mu)):
		tiro = dura
	d.set_meta("mu", mu)
	d.set_meta("tiro", tiro)
	return tiro


static func empezar(d: RefCounted, tipo: String) -> void:
	if tipo == "hinchable" or tipo == "castanas":
		var p := Efectos.humareda(26 if not Datos.graficos_bajos else 12, 0.8 if tipo == "hinchable" else 2.2, 0.5, 1.7, Color(1, 1, 1, 0.8) if tipo == "hinchable" else Color(0.75, 0.80, 0.90, 0.55), Color(1, 1, 1, 0.0))
		p.position = Vector3(0, 0.25, -2.3) if tipo == "hinchable" else Vector3(0, 2.35, 0.71)
		p.emitting = tipo == "castanas"
		d.extra = p
		d.nodo.add_child(p)


static func mueve(d: RefCounted, tipo: String, v: float, giro: float, c: CocheSim, dt: float) -> void:
	var t: float = d._t
	d._incl = lerpf(d._incl, giro, minf(1.0, dt * 6.0))
	d._giro = fposmod(d._giro + v * dt, 10000.0)
	var golpe: float = c.golpe if c != null else 0.0
	var va := absf(v)
	var bota := clampf(golpe, 0.0, 1.0)
	var cab := Basis(Vector3.UP, -d._incl * 0.5 + 0.12 * sin(t * 0.8)) * Basis(Vector3.RIGHT, 0.03 * sin(t * 2.1) + bota * 0.18)
	match tipo:
		"mototaxi":
			d._pon("cabeza", cab)
			d._pon("cab_1", Basis(Vector3.UP, 0.5 * sin(t * 0.7)) * Basis(Vector3.RIGHT, bota * 0.4))
			d._pon("cab_2", Basis(Vector3.UP, -0.8 + 0.5 * sin(t * 0.45)) * Basis(Vector3.RIGHT, 0.05 * sin(t * 3.0) + bota * 0.4))
			d._pon("delante", Basis(Vector3.UP, d._incl * 0.5))
		"castanas":
			d._pon("cabeza", cab)
			for k in 2:
				d._pon("rueda_%d" % k, Basis(Vector3.RIGHT, d._giro / 0.4686))
			# corre detrás del puesto: zancada más larga cuanto más rápido, y parado cambia el peso de pierna
			var pr := clampf(va / 14.0, 0.0, 1.0) if c != null else 0.85
			d.set_meta("paso", fposmod(float(d.get_meta("paso", 0.0)) + dt * lerpf(4.0, 17.0, pr) * (1.0 if v >= -0.2 else -1.0), TAU))
			for k in 2:
				var s := 1.0 if k == 0 else -1.0
				var f: float = float(d.get_meta("paso", 0.0)) + PI * k
				var pie := Vector3(s * 0.15, 0.13 + 0.42 * pr * maxf(0.0, sin(f)), -2.18 + 0.52 * pr * cos(f) - 0.10 * pr)
				_pierna(d, "p_muslo_%d" % k, "p_pierna_%d" % k, Vector3(s * 0.1349, 1.3206, -2.13), pie, 0.6106, 0.5964, Vector3(0, 0.3, 1.0))
		"pedales":
			d._pon("cabeza", cab)
			var gi = (d._giro / 0.4047) * 0.55 if c != null else t * 5.0
			var a := fposmod(gi, TAU)
			var ce := Vector3(0, 0.5964, 0.5112)
			d._pon("platos", Basis(Vector3.RIGHT, a))
			for k in 2:
				var s := 1.0 if k == 0 else -1.0
				var pe := ce + Vector3(s * 0.165, 0.163 * s * cos(a), 0.163 * s * sin(a))
				(d.p["pedal_%d" % k] as Node3D).transform = Transform3D(Basis(Vector3.RIGHT, 0.25), pe + Vector3(0, float(d.info.get("sube", 0.0)), 0))
				_pierna(d, "p_muslo_%d" % k, "p_pierna_%d" % k, Vector3(s * 0.142, 0.7597, -0.568), pe + Vector3(0, 0.10, -0.10), 0.6106, 0.5964, Vector3(s * 0.25, 1.0, 0.2))
		"burros":
			d._pon("cabeza", cab)
			for k in 2:
				d._pon("rueda_%d" % k, Basis(Vector3.RIGHT, d._giro / 0.408))
				_burro(d, k, v if c != null else 7.0, giro, dt)
			d.set_meta("fase", fposmod(float(d.get_meta("fase", 0.0)) + clampf((va if c != null else 7.0) / lerpf(1.5, 5.0, smoothstep(3.0, 16.0, va)), 0.0, 3.8) * dt * (1.0 if v >= 0.0 else -1.0), 1.0))
		"hinchable":
			d._pon("cabeza", cab)
			d._pon("cab_1", Basis(Vector3.UP, 0.4 * sin(t * 0.7)) * Basis(Vector3.RIGHT, 0.05 * sin(t * 2.7) + bota * 0.3))
			d._pon("helice", Basis(Vector3(0, 0, 1), t * (8.0 + va)))
			var ni := c != null and c.nitro_t > 0.0
			(d.extra as GPUParticles3D).emitting = va > 3.0 or c == null
			(d.extra as GPUParticles3D).amount_ratio = 1.0 if ni else clampf(va / 30.0, 0.35, 0.8)
			# de goma: se bambolea entera, y con la válvula abierta culebrea
			var bo := 0.02 * sin(t * 5.1) + 0.05 * bota * sin(t * 26.0)
			var b := Basis(Vector3.UP, (0.22 * sin(t * 17.0)) if ni else 0.0) * Basis(Vector3(0, 0, 1), -d._incl * 0.22 + bo) * Basis(Vector3.RIGHT, -0.05 * smoothstep(3.0, 25.0, va) + 0.02 * sin(t * 6.7))
			for k: String in d.p:
				if k == "caja":
					(d.p[k] as Node3D).transform = d.reposo[k]
				(d.p[k] as Node3D).transform = Transform3D(b, Vector3(0, 0.05 * absf(sin(t * 4.0)) * clampf(va / 20.0, 0.0, 1.0), 0)) * (d.p[k] as Node3D).transform
		"scooter":
			d._pon("cabeza", cab)
			d._pon("delante", Basis(Vector3.UP, d._incl * 0.35))
		"caseta":
			d._pon("cabeza", cab)
			# la puerta no cierra: se abre en las curvas y con los baches, y de un portazo cuando hay alguien al lado
			var st: Array = d.get_meta("puerta", [0.3, 0.0])
			var abre := 0.0
			if c != null:
				abre = c.lat_acel * 0.5 + (40.0 if c.respeto_cd > 0.75 else 0.0)
			else:
				abre = 14.0 * sin(t * 1.4)
			st[1] = float(st[1]) + (abre - (float(st[0]) - 0.25) * 22.0 - float(st[1]) * 3.0 + golpe * 20.0) * dt
			st[0] = float(st[0]) + float(st[1]) * dt
			if float(st[0]) < 0.0 or float(st[0]) > 1.9:
				st[0] = clampf(st[0], 0.0, 1.9)
				st[1] = -float(st[1]) * 0.45
			d.set_meta("puerta", st)
			d._pon("puerta", Basis(Vector3.UP, -float(st[0])))
			d._pon("luz_farol", Basis(), Vector3(-d._incl * 0.08 + 0.02 * sin(t * 4.0), 0, 0.02 * sin(t * 3.1)))
		"chapero":
			d._pon("cabeza", cab)
			d._pon("antena", Basis(Vector3.UP, t * 0.9) * Basis(Vector3.RIGHT, 0.6 + 0.05 * sin(t * 13.0) * clampf(va / 20.0, 0.0, 1.0)))
		"carroza":
			d._pon("cab_0", cab)
			var ti := _tiro(d, c, dt, 1.6)
			var am := 0.035 + 0.05 * clampf(va / 25.0, 0.0, 1.0) + 0.16 * clampf(ti, 0.0, 1.0) + 0.1 * bota
			for k in 3:
				# cada vuelta de campanas se mece para un lado
				var fa := t * (5.2 + k * 0.7) * (2.2 if ti > 0.0 else 1.0) + k * 1.9
				d._pon("camp_%d" % k, Basis(Vector3.UP, am * 0.55 * sin(fa)), Vector3(sin(fa) * am * 0.25, absf(cos(fa)) * am * 0.10, cos(fa * 0.8) * am * 0.25))
			d._pon("parasol", Basis(Vector3.UP, t * 0.8) * Basis(Vector3(0, 0, 1), -d._incl * 0.1 + 0.04 * sin(t * 2.2)))
		"cacharro":
			d._pon("cabeza", cab)
			var ti := _tiro(d, c, dt, 1.4)
			d.set_meta("sop", lerpf(float(d.get_meta("sop", 6.0)), 46.0 if ti > 0.0 else 5.0 + va * 0.5, 1.0 - exp(-4.0 * dt)))
			d._k = fposmod(d._k + float(d.get_meta("sop", 6.0)) * dt, TAU)
			d._pon("turbina", Basis(Vector3(0, 0, 1), d._k))
			var g := t * (2.0 + va * 0.12)
			d._pon("molino_0", Basis(Vector3.UP, d._incl * 0.5) * Basis(Vector3(0, 0, 1), t * 2.6 + va * 0.02 * t))
			d._pon("molino_1", Basis(Vector3.UP, 0.3 + d._incl * 0.5) * Basis(Vector3(0, 0, 1), -t * 3.4) * Basis.from_scale(Vector3.ONE * 0.72))
			for k in 2:
				d._pon("ventila_%d" % k, Basis(Vector3(0, 0, 1), g * (3.0 if k == 0 else -3.0)))
				d._pon("ventila_l_%d" % k, Basis(Vector3.RIGHT, g * 4.0))


## Un burro al trote o al galope: lomo, cabeza y las cuatro patas de dos tramos
static func _burro(d: RefCounted, k: int, v: float, giro: float, dt: float) -> void:
	var t: float = d._t
	var va := absf(v)
	var g := smoothstep(5.0, 15.0, va)
	var mu := smoothstep(0.1, 1.6, va)
	var f: float = float(d.get_meta("fase", 0.0)) + 0.13 * k
	var des := [lerpf(0.0, 0.32, g), 0.5, lerpf(0.5, 0.0, g), lerpf(0.0, 0.12, g)]          # delante +x, −x, detrás +x, −x
	var ama := lerpf(0.36, 0.78, g) * mu
	var bma := lerpf(0.8, 1.5, g) * mu
	var bx := (0.36 if k == 0 else -0.36) * ES
	var bajo := 9.0
	var an: Array = []
	for i in 4:
		var th := (f + float(des[i])) * TAU
		var de := i < 2
		var a1 := -ama * sin(th) - 0.04 * mu
		var ro := bma * pow(maxf(0.0, cos(th)), 1.25)
		an.append([a1, ro])
		bajo = minf(bajo, ((0.72 if de else 0.76) - (0.33 if de else 0.35) * cos(a1) - (0.39 if de else 0.41) * cos(a1 + ro)) * ES)
	var alza := -bajo + 0.06 * g * mu * maxf(0.0, sin(f * TAU + 2.6))
	var o := Vector3(0, alza, 0)
	d._pon("b_cuerpo_%d" % k, Basis(Vector3.RIGHT, 0.05 * g * mu * sin(f * TAU + 0.9)), o)
	d._pon("b_cabeza_%d" % k, Basis(Vector3.UP, -giro * 0.3 + 0.15 * sin(t * 0.6 + k * 2.0) * (1.0 - mu)) * Basis(Vector3.RIGHT, 0.10 * mu * sin(f * TAU * 2.0) + 0.10 * g + 0.04 * sin(t * 1.1 + k)), o)
	for i in 4:
		var de := i < 2
		var s := 1.0 if i % 2 == 0 else -1.0
		var j := k * 2 + i % 2
		var a1: float = an[i][0]
		var l := (0.33 if de else 0.35) * ES
		var cad := Vector3(bx + s * 0.105 * ES, (0.72 if de else 0.76) * ES, (1.22 + (0.35 if de else -0.38)) * ES)
		var b1 := Basis(Vector3.RIGHT, a1)
		d._pon("%s_%d" % ["b_brazo" if de else "b_muslo", j], b1, o)
		var ro := cad + b1 * Vector3(0, -l, 0)
		d._pon("%s_%d" % ["b_cana" if de else "b_canat", j], Basis(Vector3.RIGHT, a1 + float(an[i][1])), o + ro - Vector3(cad.x, (0.39 if de else 0.41) * ES, cad.z))


# ------------------------------------------------------------------ lo que le hacen a los demás

## La caseta: portazo al que se le arrima por el lado de la puerta
static func portazo(ca, c: CocheSim, dt: float, toca: bool) -> void:
	c.respeto_cd = maxf(0.0, c.respeto_cd - dt)
	if c.respeto_cd > 0.0 or not toca or c.volcado_t > 0.0 or ca.estado != "corriendo":
		return
	var iz := c.izquierda()
	for o: CocheSim in ca.coches:
		if o == c or o.volcado_t > 0.0 or o.fantasma_t > 0.0 or o.atraviesa():
			continue
		var d: Vector3 = o.pos - c.pos
		if absf(d.y) > 2.5 or absf(d.dot(c.adelante())) > 1.8 + o.semi or d.length_squared() > 60.0:
			continue
		var x := d.dot(iz)
		if x > 0.5 and x < 2.6 + o.radio_c:
			c.respeto_cd = 0.95
			if ca.armas.autoridad:
				ca.armas._aplicar(o, "portazo", iz * 13.0 + Vector3(0, 4.4, 0), c.id)
			return


## Una onda avanza: a quién pilla en este cuadro. hechos = los que ya se la han llevado
static func pilla(ca, tipo: String, p: Vector3, dir: Vector3, r0: float, r1: float, due: int, hechos: Dictionary) -> Array:
	var on: Dictionary = ONDAS[tipo]
	var r: Array = []
	for o: CocheSim in ca.coches:
		if o.id == due or hechos.has(o.id) or o.volcado_t > 0.0 or o.fantasma_t > 0.0:
			continue
		var d: Vector3 = o.pos - p
		if absf(d.y) > 9.0:
			continue
		d.y = 0.0
		var l := d.length()
		if l > r1 + o.radio_c or l > float(on["radio"]) or l < r0 - 4.0:
			continue
		if l > 3.0 and d.dot(dir) / l < float(on["cono"]):
			continue
		hechos[o.id] = true
		r.append(o)
	return r


## El dibujo de la onda: tres aros que se abren (a la redonda, tumbados; las de frente, de pie y avanzando)
static func aros(tipo: String) -> Node3D:
	var n := Node3D.new()
	var on: Dictionary = ONDAS[tipo]
	var co: Color = on["color"]
	for k in 3:
		var mi := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.90
		tm.outer_radius = 1.0
		tm.rings = 36
		tm.ring_segments = 5
		mi.mesh = tm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = Color(co.r, co.g, co.b, 0.7)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if float(on["cono"]) > 0.0:
			mi.rotation.x = PI * 0.5
		n.add_child(mi)
	return n


static func anima_aros(n: Node3D, tipo: String, ti: float) -> void:
	var on: Dictionary = ONDAS[tipo]
	var ra: float = on["radio"]
	for k in n.get_child_count():
		var mi: MeshInstance3D = n.get_child(k)
		var r := maxf(0.05, ti - k * 0.09) * float(on["vel"])
		var q := clampf(r / ra, 0.0, 1.0)
		if float(on["cono"]) > 0.0:
			mi.position = Vector3(0, 0, r)
			mi.scale = Vector3.ONE * (0.8 + r * sqrt(1.0 - pow(float(on["cono"]), 2.0)) * 0.75)
		else:
			mi.scale = Vector3(r, 3.0 + r * 0.12, r)
		(mi.material_override as StandardMaterial3D).albedo_color.a = 0.7 * (1.0 - q) * (1.0 - 0.22 * k)
