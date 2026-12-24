extends RefCounted
## Los de comer: el plátano, el microcoche rojo, el furgón de batidos, la pizzería de tres ruedas, el triciclo de té y el carrito de helados.
## Cómo se mueven (Real.gd), lo que tiran (Armas.gd y Locas.gd), lo que venden por el camino y las lonchas del kebab del tejado (Gentes.gd).

const M := preload("res://scripts/Malla.gd")
const Calle := preload("res://scripts/Calle.gd")
const TIPOS := ["platano", "garbanzo", "batidos", "pizzero", "teteria", "heladero"]
const QUESO := Color(0.98, 0.78, 0.34)
const TOMATE := Color(0.80, 0.18, 0.09)
const PAN := Color(0.80, 0.55, 0.28)


static func empezar(d: RefCounted, tipo: String) -> void:
	if tipo == "pizzero" or tipo == "teteria":
		var p := Efectos.humareda(24 if not Datos.graficos_bajos else 12, 2.0, 0.5, 1.7, Color(0.80, 0.80, 0.84, 0.6) if tipo == "pizzero" else Color(1, 1, 1, 0.45), Color(1, 1, 1, 0.0))
		p.position = Vector3(0, 4.0, -1.98) if tipo == "pizzero" else Vector3(-0.05, 1.86, -0.30)
		p.emitting = true
		d.extra = p
		d.nodo.add_child(p)


static func mueve(d: RefCounted, tipo: String, v: float, giro: float, c: CocheSim, dt: float) -> void:
	var t: float = d._t
	d._incl = lerpf(d._incl, giro, minf(1.0, dt * 6.0))
	d._giro = fposmod(d._giro + v * dt, 10000.0)
	var va := absf(v)
	var bota := clampf(c.golpe if c != null else 0.0, 0.0, 1.0)
	var sube := float(d.info.get("sube", 0.0))
	var cab := Basis(Vector3.UP, -d._incl * 0.5 + 0.12 * sin(t * 0.8)) * Basis(Vector3.RIGHT, 0.03 * sin(t * 2.1) + bota * 0.18)
	match tipo:
		"platano":
			d._pon("cab_0", cab)
			for k in range(1, 4):
				# la cuadrilla va de fiesta: cada uno mira a un lado y botan con los baches
				d._pon("cab_%d" % k, Basis(Vector3.UP, 0.6 * sin(t * (0.5 + 0.13 * k) + k * 2.1)) * Basis(Vector3(0, 0, 1), 0.12 * sin(t * 5.2 + k)) * Basis(Vector3.RIGHT, 0.10 * sin(t * 5.2 + k * 1.3) + bota * 0.3))
		"garbanzo":
			d._pon("cabeza", Basis(Vector3.UP, -d._incl * 0.7 + 0.5 * sin(t * 0.55)) * Basis(Vector3.RIGHT, 0.05 * sin(t * 2.4) + bota * 0.25))
		"batidos":
			d._pon("cab_0", cab)
			d._pon("cab_1", Basis(Vector3.UP, 0.5 * sin(t * 0.7)) * Basis(Vector3(0, 0, 1), 0.08 * sin(t * 1.9)))
			# el neón chisporrotea de vez en cuando
			(d.p["luz_neon"] as Node3D).visible = fposmod(t, 5.0) > 0.35 or fposmod(t * 14.0, 1.0) > 0.5
		"pizzero":
			d._pon("cab_0", cab)
			d._pon("delante", Basis(Vector3.UP, d._incl * 0.5))
			var ti := Calle._tiro(d, c, dt, 0.7)
			var u := fposmod(t * 0.72, 1.0)
			var al := 1.7 * 4.0 * u * (1.0 - u)
			# la masa sube girando, se estira arriba y vuelve a las manos; al disparar no hay masa: va volando hacia alguien
			var ab := 1.0 + 0.45 * (4.0 * u * (1.0 - u))
			d._pon("masa", Basis(Vector3.RIGHT, 0.12 * sin(t * 3.0)) * Basis(Vector3.UP, t * 13.0) * Basis.from_scale(Vector3(ab, 1.0, ab)), Vector3(0, al, 0))
			(d.p["masa"] as Node3D).visible = ti <= 0.0
			d._pon("cab_1", Basis(Vector3.RIGHT, 0.12 + 0.42 * (4.0 * u * (1.0 - u))) * Basis(Vector3.UP, 0.1 * sin(t)))
		"teteria":
			d._pon("cabeza", cab)
			var gd := Basis(Vector3.UP, d._incl * 0.55)
			d._pon("delante", gd)
			d._pon("rueda_d", gd * Basis(Vector3.RIGHT, d._giro / 0.483))
			for k in 2:
				d._pon("rueda_%d" % k, Basis(Vector3.RIGHT, d._giro / 0.497))
			var a := fposmod((d._giro / 0.497) * 0.55 if c != null else t * 4.0, TAU)
			var ce := Vector3(0, 0.588, 0.868)
			d._pon("platos", Basis(Vector3.RIGHT, a))
			for k in 2:
				var s := 1.0 if k == 0 else -1.0
				var pe := ce + Vector3(s * 0.15, 0.189 * s * cos(a), 0.189 * s * sin(a))
				(d.p["pedal_%d" % k] as Node3D).transform = Transform3D(Basis(Vector3.RIGHT, 0.2), pe + Vector3(0, sube, 0))
				Calle._pierna(d, "p_muslo_%d" % k, "p_pierna_%d" % k, Vector3(s * 0.126, 1.379, 0.308), pe + Vector3(0, 0.12, -0.08), 0.56, 0.56, Vector3(s * 0.2, 0.5, 1.0))
			for k in 4:
				d._pon("farol_%d" % k, Basis(Vector3(0, 0, 1), -d._incl * 0.35 + 0.12 * sin(t * 2.3 + k * 1.7) + bota * 0.4 * sin(t * 20.0)) * Basis(Vector3.RIGHT, 0.10 * sin(t * 1.9 + k) + clampf(v * 0.012, -0.3, 0.45)))
		"heladero":
			d._pon("cabeza", cab)
			for k in 4:
				d._pon("rueda_%d" % k, Basis(Vector3.UP, d._incl * 0.4 if k < 2 else 0.0) * Basis(Vector3.RIGHT, d._giro / 0.168))
			d._pon("sombrilla", Basis(Vector3.UP, 0.25 * sin(t * 0.6)) * Basis(Vector3.RIGHT, -clampf(v * 0.006, -0.1, 0.16) + 0.03 * sin(t * 6.0) * clampf(va / 20.0, 0.0, 1.0)))
			var ti := Calle._tiro(d, c, dt, 0.5)
			# el pingüino se asoma, mira a los lados y pega un bote cuando sale un cubito
			d._pon("pinguino", Basis(Vector3.UP, 0.9 * sin(t * 0.7)) * Basis(Vector3(0, 0, 1), 0.12 * sin(t * 3.1)), Vector3(0, 0.05 * sin(t * 1.7) + 0.35 * sin(clampf(ti / 0.5, 0.0, 1.0) * PI) + 0.12 * bota, 0))
			var pr := clampf(va / 14.0, 0.0, 1.0) if c != null else 0.85
			d.set_meta("paso", fposmod(float(d.get_meta("paso", 0.0)) + dt * lerpf(4.0, 17.0, pr) * (1.0 if v >= -0.2 else -1.0), TAU))
			for k in 2:
				var s := 1.0 if k == 0 else -1.0
				var f: float = float(d.get_meta("paso", 0.0)) + PI * k
				Calle._pierna(d, "p_muslo_%d" % k, "p_pierna_%d" % k, Vector3(s * 0.1387, 1.3578, -1.9564), Vector3(s * 0.15, 0.13 + 0.42 * pr * maxf(0.0, sin(f)), -2.0 + 0.52 * pr * cos(f) - 0.10 * pr), 0.6278, 0.6132, Vector3(0, 0.3, 1.0))


# ------------------------------------------------------------------ lo que venden y lo que sueltan solos

## Los puestos: a cada uno que pasa cerca le venden algo (una vez cada 14 segundos). Tú cobras y él frena a comérselo
static func vende(ca, c: CocheSim, dt: float, toca: bool) -> void:
	c.venta_t = maxf(0.0, c.venta_t - dt)
	if c.venta_t <= 0.0:
		c.venta_v = 0
	c.venta_cd = maxf(0.0, c.venta_cd - dt)
	if not toca or c.venta_cd > 0.0 or c.volcado_t > 0.0 or ca.estado != "corriendo":
		return
	for o: CocheSim in ca.coches:
		if o == c or o.volcado_t > 0.0 or o.fantasma_t > 0.0 or o.pos.distance_squared_to(c.pos) > 121.0 or ca.tiempo - float(c.clientes.get(o.id, -99.0)) < 14.0:
			continue
		c.clientes[o.id] = ca.tiempo
		c.venta_cd = 0.7
		c.ventas += 1
		var e := int(c.st["vende"])
		c.billetes += e
		c.venta_v = e
		c.venta_t = 1.6
		if not c.remoto:
			c.suena("cobro", 0.45, 1.25)
		if ca.armas.autoridad:
			ca.armas._aplicar(o, "hambre", Vector3.ZERO, c.id)
		return


## El kebab del tejado: cada poco sale una loncha con salsa hacia el que lleves pegado detrás (o al lado)
static func kebab(ca, c: CocheSim, dt: float, toca: bool) -> void:
	c.kebab_cd = maxf(0.0, c.kebab_cd - dt)
	if not toca or c.kebab_cd > 0.0 or c.volcado_t > 0.0 or ca.estado != "corriendo" or not ca.armas.autoridad:
		return
	var mejor: CocheSim = null
	var dm := 34.0
	for o: CocheSim in ca.coches:
		if o == c or o.volcado_t > 0.0 or o.fantasma_t > 0.0 or o.tapado_t > 0.0:
			continue
		var q: Vector3 = o.pos - c.pos
		if q.length() < dm and q.normalized().dot(c.adelante()) < 0.45:
			dm = q.length()
			mejor = o
	if mejor == null:
		c.kebab_cd = 0.3
		return
	c.kebab_cd = 2.3
	var p := c.pos + Vector3(0, 2.6, 0)
	ca.armas.crear({"tipo": "loncha", "pos": p, "vel": c.vel + Vector3(0, 5.0, 0) + (mejor.pos - c.pos).normalized() * 9.0, "dueno": c.id, "obj": mejor.id})


# ------------------------------------------------------------------ los dibujos de lo que vuela

static func pizza(s: RefCounted, r := 0.62) -> void:
	M.t(s, Vector3(0, -0.04, 0), Vector3(0, 0.03, 0), r, r * 0.98, PAN, 20, M.LISA, M.LISA)
	M.t(s, Vector3(0, 0.03, 0), Vector3(0, 0.045, 0), r * 0.88, r * 0.86, TOMATE, 20, M.LISA, M.LISA)
	for k in 9:
		var a := k * 2.4
		var q := r * (0.22 + 0.55 * fposmod(k * 0.37, 1.0))
		M.t(s, Vector3(cos(a) * q, 0.045, sin(a) * q), Vector3(cos(a) * q, 0.056, sin(a) * q), r * 0.19, r * 0.17, QUESO, 8, M.LISA, M.LISA)
	for k in 7:
		var a := k * TAU / 6.0 + 0.4
		var q := r * (0.58 if k < 6 else 0.0)
		M.t(s, Vector3(cos(a) * q, 0.05, sin(a) * q), Vector3(cos(a) * q, 0.075, sin(a) * q), r * 0.135, r * 0.125, Color(0.58, 0.10, 0.08), 9, M.LISA, M.LISA)
	for k in 5:
		var a := k * TAU / 5.0
		M.bola(s, Vector3(cos(a) * r * 0.36, 0.065, sin(a) * r * 0.36), Vector3(r * 0.07, 0.012, r * 0.04), Color(0.2, 0.5, 0.2), 6)


static func batido(s: RefCounted) -> void:
	M.t(s, Vector3(0, -0.34, 0), Vector3(0, 0.16, 0), 0.15, 0.25, Color(0.96, 0.50, 0.70), 12, M.LISA, M.LISA)
	M.t(s, Vector3(0, -0.02, 0), Vector3(0, 0.05, 0), 0.215, 0.232, Color(0.98, 0.98, 0.96), 12)
	M.bola(s, Vector3(0, 0.18, 0), Vector3(0.24, 0.13, 0.24), Color(1.0, 0.98, 0.93), 10)
	M.bola(s, Vector3(0.02, 0.29, 0), Vector3(0.15, 0.10, 0.15), Color(1.0, 0.98, 0.93), 9)
	M.bola(s, Vector3(0.02, 0.41, 0), Vector3(0.07, 0.07, 0.07), Color(0.82, 0.08, 0.12), 8)
	M.t(s, Vector3(-0.06, 0.1, 0), Vector3(-0.18, 0.62, 0.04), 0.03, 0.03, Color(0.92, 0.2, 0.45), 6)


static func piel(s: RefCounted) -> void:
	var am := Color(0.98, 0.80, 0.14)
	for k in 4:
		var a := k * TAU / 4.0 + 0.3
		var d := Vector3(cos(a), 0, sin(a))
		var q := [Vector3(0, 0.40, 0), d * 0.17 + Vector3(0, 0.30, 0), d * 0.40 + Vector3(0, 0.08, 0), d * 0.72 + Vector3(0, 0.03, 0)]
		for i in 3:
			M.t(s, q[i], q[i + 1], [0.09, 0.13, 0.12][i], [0.13, 0.12, 0.02][i], am.lerp(Color(0.90, 0.68, 0.12), i * 0.3), 6, M.LISA, M.LISA)
	M.t(s, Vector3(0, 0.38, 0), Vector3(0.02, 0.60, 0), 0.08, 0.045, Color(0.66, 0.66, 0.2), 7, M.LISA, M.LISA)
	M.bola(s, Vector3(0.02, 0.61, 0), Vector3(0.05, 0.03, 0.05), Color(0.2, 0.14, 0.08), 6)


static func loncha(s: RefCounted) -> void:
	for k in 4:
		var x := -0.2 + 0.13 * k
		M.co(s, Vector3(x, 0.03 * sin(k * 2.0), 0.05 * cos(k * 1.7)), Vector3(0.10, 0.02, 0.01), Vector3(0, 0.02, 0), Vector3(0.02, 0, 0.17), Color(0.62, 0.32, 0.14) if k % 2 else Color(0.78, 0.46, 0.20), M.LISA)
	M.bola(s, Vector3(0.0, 0.05, 0), Vector3(0.22, 0.035, 0.12), Color(1.0, 0.99, 0.94), 8)
	M.bola(s, Vector3(-0.16, 0.05, 0.08), Vector3(0.05, 0.03, 0.05), Color(0.84, 0.16, 0.10), 6)


static func cubito(s: RefCounted) -> void:
	M.redonda(s, Vector3.ZERO, Vector3(0.62, 0.62, 0.62), 0.09, Color(0.66, 0.88, 1.0), [M.VIDRIO, M.VIDRIO, M.VIDRIO, M.VIDRIO])
	for k in 3:
		M.co(s, Vector3(-0.12 + 0.13 * k, 0.05 * (k - 1), 0.32), Vector3(0.015, 0.03, 0), Vector3(-0.05, 0.09, 0), Vector3(0, 0, 0.004), Color(1, 1, 1), M.LISA)


## Lo que se queda pegado al cristal (icono que tapa la pantalla): de cara a +z
static func pegado(s: RefCounted, que: String) -> void:
	var col: Color = {"batido_luna": Color(0.97, 0.55, 0.74), "loncha_luna": Color(1.0, 0.99, 0.94)}.get(que, QUESO)
	if que == "pizza_luna":
		var giro := Basis(Vector3.RIGHT, PI * 0.5)
		var n0: int = s.v.size()
		pizza(s, 1.0)
		for k in range(n0, s.v.size()):
			s.v[k] = giro * s.v[k]
			s.n[k] = giro * s.n[k]
		for k in 5:          # el queso que chorrea
			var x := -0.62 + 0.3 * k
			var h := 0.35 + 0.25 * fposmod(k * 0.62, 1.0)
			M.t(s, Vector3(x, -0.55, 0.05), Vector3(x, -0.75 - h, 0.05), 0.09, 0.055, QUESO, 7, M.LISA)
			M.bola(s, Vector3(x, -0.75 - h, 0.05), Vector3(0.075, 0.10, 0.05), QUESO, 7)
		return
	for k in 9:
		var a := k * TAU / 9.0
		var r := 0.62 + 0.30 * fposmod(k * 0.37, 1.0)
		M.t(s, Vector3.ZERO, Vector3(cos(a) * r, sin(a) * r, 0), 0.24, 0.12, col, 10, M.LISA)
		M.bola(s, Vector3(cos(a) * r, sin(a) * r, 0), Vector3(0.17, 0.17, 0.13), col, 10)
	M.bola(s, Vector3.ZERO, Vector3(0.68, 0.62, 0.34), col, 18)
	for k in 4:
		var x := -0.45 + 0.3 * k
		M.t(s, Vector3(x, -0.3, 0.02), Vector3(x, -1.0 - 0.25 * (k % 2), 0.02), 0.10, 0.05, col, 7, M.LISA)
		M.bola(s, Vector3(x, -1.0 - 0.25 * (k % 2), 0.02), Vector3(0.075, 0.10, 0.05), col, 7)
	if que == "batido_luna":
		M.bola(s, Vector3(0.18, 0.12, 0.36), Vector3(0.16, 0.16, 0.12), Color(0.82, 0.08, 0.12), 10)
		M.t(s, Vector3(-0.62, 0.62, 0.34), Vector3(0.06, -0.24, 0.38), 0.05, 0.05, Color(0.92, 0.2, 0.45), 7)
	else:
		# un montón revuelto de lonchas, lechuga, tomate y aros de cebolla
		for k in 5:
			var a := k * 2.3 + 0.5
			M.bola(s, Vector3(cos(a) * 0.40, sin(a) * 0.34, 0.24), Vector3(0.20, 0.13, 0.08), Color(0.40, 0.66, 0.22) if k % 2 else Color(0.52, 0.76, 0.30), 9)
		for k in 9:
			var a := k * 2.4
			var r := 0.10 + 0.045 * k
			var g := k * 1.1 + 0.4
			M.co(s, Vector3(cos(a) * r, sin(a) * r * 0.9, 0.38 - 0.012 * k), Vector3(cos(g), sin(g), 0) * (0.17 + 0.03 * (k % 3)), Vector3(-sin(g), cos(g), 0) * 0.055, Vector3(0, 0, 0.03), [Color(0.70, 0.38, 0.16), Color(0.52, 0.26, 0.11), Color(0.80, 0.50, 0.24)][k % 3], M.LISA)
		for q: Vector2 in [Vector2(-0.38, 0.22), Vector2(0.10, -0.40)]:
			M.t(s, Vector3(q.x, q.y, 0.30), Vector3(q.x, q.y, 0.40), 0.13, 0.13, Color(0.86, 0.18, 0.12), 12, M.LISA, M.LISA)
			M.t(s, Vector3(q.x, q.y, 0.40), Vector3(q.x, q.y, 0.405), 0.09, 0.09, Color(0.95, 0.45, 0.32), 10, M.LISA, M.LISA)
