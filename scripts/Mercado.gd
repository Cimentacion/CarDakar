extends RefCounted
## Los ocho del mercadillo: autochoque, carrito de la compra, burbuja, furgoneta del pan, El Grajo, la fumigadora, el de los refrescos y las gallinas.
## Cómo se mueve cada uno (mueve lo llama Real.gd) y lo que hacen a los de alrededor (paso lo llama Gentes.gd).

const Fig := preload("res://scripts/Figuras.gd")
const TIPOS := ["choque", "carrito", "burbuja", "furgochapa", "grajo", "fumiga", "bebidas", "jaula"]


## Gira una pieza alrededor de un punto suyo (las mallas llevan el cero en el suelo del coche)
static func _sobre(d: RefCounted, k: String, b: Basis, eje: Vector3) -> void:
	d._pon(k, b, eje - b * eje)


static func mueve(d: RefCounted, tipo: String, v: float, giro: float, c: CocheSim, dt: float) -> void:
	var t: float = d._t
	d._incl = lerpf(d._incl, giro, minf(1.0, dt * 6.0))
	var golpe: float = c.golpe if c != null else maxf(0.0, sin(t * 0.9) - 0.97) * 20.0
	var va := absf(v)
	# lo que acaba de disparar: se nota en que ha bajado la munición
	var tiro: float = maxf(0.0, float(d.get_meta("tiro", 0.0)) - dt)
	var mu: int = c.municion if c != null else -1
	if c == null:
		if fmod(t, 5.0) < dt:
			tiro = 1.4
	elif mu < int(d.get_meta("mu", mu)):
		tiro = 1.4
	d.set_meta("mu", mu)
	d.set_meta("tiro", tiro)
	var mira = -d._incl * 0.5 + 0.12 * sin(t * 0.8)
	var cab := Basis(Vector3.UP, mira) * Basis(Vector3.RIGHT, 0.03 * sin(t * 2.1) + clampf(golpe, 0.0, 1.0) * 0.18)
	match tipo:
		"choque":
			d._pon("cabeza", cab)
			var par := fmod(t * 2.6, 1.0) < 0.5
			(d.p["luz_0"] as Node3D).visible = par
			(d.p["luz_1"] as Node3D).visible = not par
			# el contacto del palo chisporrotea al correr y a cada topetazo
			var chi := golpe > 0.12 or (va > 2.0 or c == null) and hash(int(t * 18.0)) % 9 == 0
			(d.p["luz_chispa"] as Node3D).visible = chi
			if chi:
				_sobre(d, "luz_chispa", Basis(Vector3.UP, t * 31.0), Vector3(0, 0, -0.9))
			# el oso va suelto: bota y se vence en las curvas
			var st: Array = d.get_meta("oso", [0.0, 0.0])
			st[1] = float(st[1]) + (-float(st[0]) * 90.0 - float(st[1]) * 5.0 + (golpe * 26.0 if golpe > 0.12 else 0.0)) * dt
			st[0] = clampf(float(st[0]) + float(st[1]) * dt, -0.5, 0.5)
			d.set_meta("oso", st)
			_sobre(d, "oso", Basis(Vector3(0, 0, 1), d._incl * 0.22 + 0.03 * sin(t * 5.0)) * Basis(Vector3.RIGHT, float(st[0])), Vector3(-0.3, 0.55, -0.4))
		"carrito":
			d._pon("cabeza", cab * Basis(Vector3(0, 0, 1), 0.02 * sin(t * 23.0) * clampf(va * 0.05, 0.0, 1.0)))
		"burbuja", "jaula":
			d._pon("delante", Basis(Vector3.UP, -d._incl * 0.42))
			d._pon("cabeza", cab)
			if d.extra != null:
				d.extra.paso(v, golpe, t, dt, float(d.info.get("sube", 0.0)))
		"furgochapa":
			d._pon("cabeza", cab)
			# al soltar el saco se abre el portón; si no, va dando golpecitos
			var ab: float = lerpf(float(d.get_meta("porton", 0.0)), 1.0 if tiro > 0.45 else 0.0, 1.0 - exp(-9.0 * dt))
			d.set_meta("porton", ab)
			var tr := 0.018 * absf(sin(t * 17.0)) * clampf(va * 0.04, 0.0, 1.0) + clampf(golpe, 0.0, 1.0) * 0.10
			for k in ["puerta_i", "cristal_puerta_i"]:
				d._pon(k, Basis(Vector3.UP, -ab * 1.95 - tr))
			for k in ["puerta_d", "cristal_puerta_d"]:
				d._pon(k, Basis(Vector3.UP, ab * 1.80 + tr * 0.8))
		"grajo":
			d._pon("cabeza", cab)
		"fumiga":
			d._pon("cabeza", cab)
			var ve: float = lerpf(float(d.get_meta("ve", 4.0)), 34.0 if tiro > 0.0 else 7.0 + va * 0.25, 1.0 - exp(-3.0 * dt))
			d.set_meta("ve", ve)
			d._giro = fposmod(d._giro + ve * dt, TAU)
			d._pon("helice", Basis(Vector3(0, 0, 1), d._giro))
			if d.extra != null:
				(d.extra as GPUParticles3D).emitting = tiro > 0.5
		"bebidas":
			d._pon("cabeza2", cab)
			d._pon("cabeza", Basis(Vector3.UP, 0.45 * sin(t * 0.6)) * Basis(Vector3(0, 0, 1), 0.04 * sin(t * 1.9)))
			var al: Array = d.get_meta("toldo", [0.0, 0.0])
			al[1] = float(al[1]) + (-float(al[0]) * 70.0 - float(al[1]) * 4.0 + (golpe * 14.0 if golpe > 0.12 else 0.0) + sin(t * 9.0) * clampf(va * 0.05, 0.0, 2.0)) * dt
			al[0] = clampf(float(al[0]) + float(al[1]) * dt, -0.22, 0.22)
			d.set_meta("toldo", al)
			d._pon("toldo", Basis(Vector3(0, 0, 1), 0.24 + float(al[0])))


## La nube que sale por las boquillas de la turbina
static func chorro() -> GPUParticles3D:
	var p := Efectos.humareda(44 if not Datos.graficos_bajos else 22, 0.9, 0.9, 5.2, Color(0.60, 0.88, 0.34, 0.75), Color(0.66, 0.92, 0.46, 0.0))
	var pm: ParticleProcessMaterial = p.process_material
	pm.direction = Vector3(0, 0.25, -1)
	pm.spread = 38.0
	pm.initial_velocity_min = 7.0
	pm.initial_velocity_max = 13.0
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.7
	p.position = Vector3(0, 1.2, -3.3)
	p.emitting = false
	return p


# ------------------------------------------------------------------ las gallinas de la jaula

class Corral extends Node3D:
	const N := 8
	const SUELO := 1.03
	const COL := [Color(1, 1, 1), Color(0.60, 0.33, 0.17), Color(1, 0.98, 0.94), Color(0.17, 0.15, 0.16), Color(0.72, 0.44, 0.24), Color(1, 1, 1), Color(0.60, 0.33, 0.17), Color(0.94, 0.88, 0.78)]
	var mc: MultiMesh
	var mb: MultiMesh
	var susto := 0.0

	func montar(cuerpo: Mesh, cabeza: Mesh, mat: Material) -> void:
		var caja := AABB(Vector3(-1.2, 0.6, -2.8), Vector3(2.4, 2.6, 3.2))
		mc = Fig.tropa(self, cuerpo, N, caja)
		(get_child(-1) as MultiMeshInstance3D).material_override = mat
		mb = Fig.tropa(self, cabeza, N, caja)
		(get_child(-1) as MultiMeshInstance3D).material_override = mat
		for k in N:
			mc.set_instance_color(k, COL[k])
			mb.set_instance_color(k, COL[k].lerp(Color.WHITE, 0.45))          # la cresta sigue roja aunque la gallina sea parda

	func paso(v: float, golpe: float, t: float, dt: float, sube: float) -> void:
		position.y = sube
		susto = maxf(susto - dt * 0.8, clampf(golpe * 2.0, 0.0, 1.0))
		for k in N:
			var f := k * 1.93
			var x := 0.40 * (1.0 if k % 2 == 0 else -1.0) + 0.13 * sin(t * 0.31 + f)
			var z := -0.36 - 0.50 * (k / 2) + 0.12 * sin(t * 0.27 + f * 2.0) + (0.22 if k % 2 == 0 else 0.0)
			# con el susto aletean y saltan
			var y := SUELO + susto * absf(sin(t * 9.0 + f)) * 0.42
			var ru := sin(t * 0.23 + f) * 1.6 + f + susto * sin(t * 13.0 + f) * 0.8
			var pica := smoothstep(0.55, 0.9, sin(t * 0.9 + f * 1.7)) * (1.0 - susto)
			var b := Basis(Vector3.UP, ru) * Basis(Vector3.RIGHT, 0.10 * sin(t * 2.0 + f) + 0.30 * pica) * Basis(Vector3(0, 0, 1), susto * 0.35 * sin(t * 24.0 + f))
			var o := Vector3(x, y, z)
			mc.set_instance_transform(k, Transform3D(b, o))
			var c0 := Vector3(0, 0.476, 0.162)
			var h := b * c0 + Vector3(0, -0.28 * pica * absf(sin(t * 5.0 + f)), 0) + b * Vector3(0, 0, 0.10 * pica + 0.03 * sin(t * 6.0 + f) * clampf(absf(v) * 0.1, 0.2, 1.0))
			mb.set_instance_transform(k, Transform3D(b * Basis(Vector3.UP, 0.6 * signf(sin(t * 1.7 + f)) * (1.0 - pica)) * Basis(Vector3.RIGHT, 0.9 * pica), o + h))


# ------------------------------------------------------------------ lo que le hacen a los demás

## El autochoque: el que lo toca sale rebotado, y él tan pancho
static func topetazo(ca, c: CocheSim, dt: float, toca: bool) -> void:
	c.respeto_cd = maxf(0.0, c.respeto_cd - dt)
	if c.respeto_cd > 0.0 or not toca or not ca.armas.autoridad or c.volcado_t > 0.0 or ca.estado != "corriendo":
		return
	for o: CocheSim in ca.coches:
		if o == c or o.volcado_t > 0.0 or o.fantasma_t > 0.0 or o.atraviesa() or not o.en_suelo:
			continue
		var d: Vector3 = o.pos - c.pos
		if absf(d.y) > 2.0 or d.length_squared() > 100.0:
			continue
		# de goma a chapa, contando lo largos que son los dos
		var ej := o.base.z
		var q := d - ej * clampf(d.dot(ej), -o.semi, o.semi)
		var mi := c.base.z
		q -= mi * clampf(q.dot(mi), -c.semi, c.semi)
		q.y = 0.0
		var l := q.length()
		if l > o.radio_c + c.radio_c + 0.38 or l < 0.01:
			continue
		var n := q / l
		ca.armas._aplicar(o, "topetazo", n * (8.0 + clampf(absf(c.vf) * 0.22, 0.0, 9.0)) + Vector3(0, 3.6, 0), c.id)
		if not c.remoto:
			c.vel -= n * 2.4
		c.golpe = maxf(c.golpe, 0.3)
		c.golpe_dir = -n
		c.suena("muelle", 0.9)
		c.respeto_cd = 0.4
		return


## El Grajo lleva la de repuesto a mano: a la rueda reventada le quedan dos segundos
static func repuesto(c: CocheSim, dt: float) -> void:
	c.respeto_cd = maxf(0.0, c.respeto_cd - dt)
	if c.remoto or c.volcado_t > 0.0:
		return
	var rota := -1
	for k in c.ruedas_dano.size():
		if float(c.ruedas_dano[k]) >= 1.0:
			rota = k
	if rota < 0:
		c.robo_t = 0.0
		return
	c.robo_t += dt
	if c.robo_t > 2.0 and c.respeto_cd <= 0.0:
		c.ruedas_dano[rota] = 0.0
		c.robo_t = 0.0
		c.respeto_cd = 7.0
		c.suena("campana", 0.7)
		if c.es_jugador:
			c.avisar("¡RUEDA DE REPUESTO PUESTA!", 1.3)
