extends RefCounted
## Las maneras raras de subir la torre: montacargas, muro vertical, sacacorchos y cañón, y la caída libre desde el puente roto.
## En una "vía" el coche va agarrado: se le hace la física de siempre como si la pista fuera llana y recta (x = lateral, y = lo que
## salta, z = metros de vía) y luego se coloca en su sitio de la pared. Así sirven el motor, la dirección y los golpes de siempre.

const Torre := preload("res://scripts/Torre.gd")
const PERIODO := 3.4            # sale un montacargas cada…
const SUBIDA := 4.6             # …y tarda en subir
const PAD := 22.0

static var reloj := 0.0         # segundos de carrera (lo pone la carrera)


## Marco (izquierda, arriba, delante) y punto de la vía a "s" metros, en el mundo
static func marco(tr: Dictionary, k: int, s: float) -> Transform3D:
	var v: Dictionary = Torre.vias[k]
	var P: PackedVector3Array = v["P"]
	var T: PackedVector3Array = v["T"]
	var N: PackedVector3Array = v["N"]
	var f := clampf(s, 0.0, P.size() - 1.001)
	var i := int(f)
	var u := f - i
	var t := T[i].lerp(T[i + 1], u).normalized()
	var n := N[i].lerp(N[i + 1], u)
	n = (n - t * n.dot(t)).normalized()
	var g := Basis(Vector3.UP, float(tr["rumbo"]))
	var o: Vector2 = tr["o"]
	return Transform3D(g * Basis(n.cross(t), n, t), g * P[i].lerp(P[i + 1], u) + Vector3(o.x, 0, o.y))


static func entra(c: CocheSim, tr: Dictionary, k: int, zt: float) -> void:
	var v: Dictionary = Torre.vias[k]
	c.via = k
	c.via_s = clampf(zt - float(v["z0"]), 0.0, 4.0 if str(v["nom"]) in ["montacargas", "cañón"] else float(v["L"]))
	var m := marco(tr, k, c.via_s)
	var r := m.basis.inverse()
	var q := r * (c.pos - m.origin)
	c.via_p = Vector3(q.x, maxf(0.0, q.y), 0.0)
	c.via_v = r * c.vel
	c.via_v.z = maxf(c.via_v.z, 6.0)
	var f := r * c.adelante()
	c.via_yaw = clampf(atan2(f.x, f.z), -0.6, 0.6)
	c.via_b = r * c.base
	c.volcado_t = 0.0
	c.trompo = 0.0
	if not c.en_suelo and c.via_p.y < 0.6:
		c.en_suelo = true
	if absf(c.via_b.y.y) < 0.6 or c.via_b.z.z < 0.3:
		c.via_b = Basis(Vector3.UP, c.via_yaw)
	c.via_t = 0.0
	if str(v["nom"]) == "montacargas":
		c.via_t = ceilf((reloj + 0.25) / PERIODO) * PERIODO          # en el que se sube
		c.via_p.z = 0.0


## Un paso de c por su vía. Al acabar, c.via = -1 y sigue por la calzada
static func paso(c: CocheSim, dt: float, t: Terreno, mult: float) -> void:
	var tr := t.torre
	var v: Dictionary = Torre.vias[c.via]
	var L: float = v["L"]
	var w := Torre.ancho(float(v["z0"]) + c.via_s) - c.radio_c * 0.9
	c.volcado_t = 0.0
	match str(v["nom"]):
		"montacargas":
			_montacargas(c, dt, v, w)
		"cañón":
			_canon(c, dt, L, w)
		_:
			_agarrado(c, dt, t, mult, tr, w)
	var k := c.via
	var s := c.via_s
	var m := marco(tr, k, s)
	if str(v["nom"]) == "montacargas":
		var y := altura_montacargas(reloj - c.via_t)
		m = marco(tr, k, 0.0)
		m.origin += m.basis.z * c.via_p.z + Vector3(0, y, 0)
	c.pos = m * Vector3(c.via_p.x, c.via_p.y, 0.0)
	c.vel = m.basis * c.via_v
	c.base = (m.basis * c.via_b).orthonormalized()
	c.normal_suelo = m.basis.y
	c.avance = float(tr["M"]) + float(v["z0"]) + minf(s, L - 0.01)
	c.lateral = c.via_p.x
	c.vf = c.via_v.z
	var fin := s >= L
	if absf(c.base.z.y) < 0.85:
		c.yaw = atan2(c.base.z.x, c.base.z.z)
	if fin:
		c.via = -1
		var h := t.ruta.rumbo(float(tr["M"]) + float(v["z0"]) + L + 2.0)
		c.yaw = h + c.via_yaw * 0.5
		var z := Vector3(sin(c.yaw), 0, cos(c.yaw))
		c.base = Basis(Vector3.UP.cross(z), Vector3.UP, z)
		c.normal_suelo = Vector3.UP
		c.vel = z * maxf(8.0, c.via_v.z)
		c.pos.y = Torre.suelo(float(v["z0"]) + L + 0.5)
		c.en_suelo = true
		c.avance = float(tr["M"]) + float(v["z0"]) + L + 0.05
	c.ruta_idx = t.ruta.indice(c.avance)


## Muro y sacacorchos: la física de siempre en llano, más la cuesta. Si vas flojo, la pista tira de ti: aquí no se queda nadie
static func _agarrado(c: CocheSim, dt: float, t: Terreno, mult: float, tr: Dictionary, w: float) -> void:
	var m := marco(tr, c.via, c.via_s)
	c.pos = Vector3(c.via_p.x, c.via_p.y, 0.0)
	c.vel = c.via_v
	c.yaw = c.via_yaw
	c.base = c.via_b
	c.normal_suelo = Vector3.UP
	t.plano = true
	if c.en_suelo:
		c._paso_suelo(dt, t, Vector2.ZERO, mult)
	else:
		c._paso_aire(dt, t, Vector2.ZERO)
	t.plano = false
	c.volcado_t = 0.0
	c.via_s += c.pos.z
	c.via_p = Vector3(c.pos.x, clampf(c.pos.y, 0.0, 9.0), 0.0)
	c.via_v = c.vel
	c.via_yaw = clampf(wrapf(c.yaw, -PI, PI), -0.7, 0.7)
	c.via_b = c.base if c.base.y.y > 0.5 and c.base.z.z > 0.2 else Basis(Vector3.UP, c.via_yaw)
	c.via_v.z -= 9.8 * m.basis.z.y * 0.2 * dt
	if c.via_v.z < 17.0:
		c.via_v.z = move_toward(c.via_v.z, 17.0, 22.0 * dt)
	if absf(c.via_p.x) > w:
		c.via_p.x = signf(c.via_p.x) * w
		if c.via_v.x * c.via_p.x > 0.0:
			c.via_v.x *= -0.2
		c.via_yaw *= 1.0 - minf(1.0, 5.0 * dt)
		c.via_b = Basis(Vector3.UP, c.via_yaw)


## Entras en la plataforma, esperas a que arranque y sube con todos los que quepan
static func altura_montacargas(q: float) -> float:
	var u := clampf(q / SUBIDA, 0.0, 1.0)
	return (float(Torre.PISOS[2]) - float(Torre.PISOS[1])) * u * u * (3.0 - 2.0 * u)


## Coloca las cuatro plataformas: la que espera abajo, las que suben y la que ya llegó
static func plataformas(tr: Dictionary) -> void:
	if not tr.has("raiz"):
		return
	var g := (tr["raiz"] as Node3D).get_node_or_null("s2_pad")
	if g == null or not (g as Node3D).visible:
		return
	var n := floorf(reloj / PERIODO) + 1.0
	for i in g.get_child_count():
		var q := reloj - (n - i) * PERIODO
		var mi := g.get_child(i) as MeshInstance3D
		mi.visible = q < SUBIDA + PERIODO
		mi.position.y = altura_montacargas(q)


static func _montacargas(c: CocheSim, dt: float, v: Dictionary, w: float) -> void:
	var q := reloj - c.via_t
	var L: float = v["L"]
	c.via_p.y = move_toward(c.via_p.y, 0.0, 8.0 * dt)
	c.via_yaw = move_toward(c.via_yaw, 0.0, 1.2 * dt)
	c.via_b = c.via_b.orthonormalized().slerp(Basis(Vector3.UP, c.via_yaw), minf(1.0, 6.0 * dt))
	c.via_v.x = move_toward(c.via_v.x, 0.0, 14.0 * dt)
	c.via_p.x = clampf(c.via_p.x + c.via_v.x * dt - c.giro * 3.0 * dt, -w, w)
	if q < SUBIDA:
		if c.via_s < 5.0:
			c.via_s = 5.0
			c.via_t0 = maxf(14.0, c.via_v.z)          # la velocidad con la que venía: se la devuelve arriba
		# frena dentro de la plataforma (cada uno en su sitio)
		var tope := 4.0 + fmod(c.id * 5.3, 12.0)
		c.via_v.z = minf(c.via_v.z, sqrt(maxf(0.0, 2.0 * 45.0 * (tope - c.via_p.z))))
		c.via_p.z = minf(tope, c.via_p.z + c.via_v.z * dt)
		c.via_s = maxf(c.via_s, L * 0.94 * clampf(q / SUBIDA, 0.0, 1.0))
		c.gas_visual = 0.0
	else:
		c.via_v.z = move_toward(maxf(c.via_v.z, 5.0), c.via_t0, 30.0 * dt)
		c.via_p.z += c.via_v.z * dt
		if c.via_p.z > PAD:
			c.via_s = L + 0.1


const BOCA := 41.0 + 46.0       # metros de tubo
## Entra por la culata, se atasca un instante y… ¡bum!
static func _canon(c: CocheSim, dt: float, L: float, w: float) -> void:
	c.via_p.x = lerpf(clampf(c.via_p.x, -w, w), 0.0, minf(1.0, 5.0 * dt))
	c.via_p.y = 0.0
	c.via_yaw = lerpf(c.via_yaw, 0.0, minf(1.0, 8.0 * dt))
	c.via_b = Basis(Vector3.UP, c.via_yaw)
	c.en_suelo = true
	c.via_v = Vector3(0, 0, c.via_v.z)
	if c.via_t <= 0.0:
		c.via_v.z = move_toward(c.via_v.z, 16.0, 60.0 * dt)
		if c.via_s > 30.0:
			c.via_t = 1.0
			c.via_ev = "canonazo"
			c.golpe = 1.0
	if c.via_t > 0.0:
		var q := clampf((c.via_s - 30.0) / (L - 30.0), 0.0, 1.0)
		c.via_v.z = 46.0 + 96.0 * pow(1.0 - q, 1.25)
	c.via_s += c.via_v.z * dt


## Del puente roto al desierto: casi 900 m cayendo. Con el volante te mueves de lado; el coche se endereza solo antes de llegar
static func caida(c: CocheSim, dt: float, t: Terreno) -> void:
	var tr := t.torre
	var d := t.ruta.direccion(float(tr["M"]) + Torre.Z_SALTO + 20.0)
	var fw := Vector3(d.x, 0, d.y)
	var iz := Vector3(d.y, 0, -d.x)
	var vz := c.vel.dot(fw)
	var vx := c.vel.dot(iz)
	var con_para := c.para_t >= 0.0
	vz = move_toward(vz, clampf(vz, 24.0 if con_para else 58.0, 95.0), 16.0 * dt)
	vx = lerpf(vx, -c.giro * 30.0, minf(1.0, 1.6 * dt))
	var tope := -17.0 if con_para else -135.0
	c.vel.y = maxf(c.vel.y - 22.0 * dt, tope) if c.vel.y > tope else move_toward(c.vel.y, tope, 60.0 * dt)
	c.vel = fw * vz + iz * vx + Vector3(0, c.vel.y, 0)
	c.pos += c.vel * dt
	c.vf = vz
	c.via_t += dt
	var h := t.altura(c.pos.x, c.pos.z, c.pos.y)
	var falta := c.pos.y - h
	# postura: el morro cae, y se levanta al acercarse al suelo; al principio, una voltereta si vas con el freno (o el gas) pisado
	var cae := smoothstep(60.0, 420.0, falta)
	var morro := clampf(-c.vel.y / 112.0, -0.2, 1.0) * 0.95 * cae
	c.via_yaw = lerpf(c.via_yaw, morro, minf(1.0, 2.5 * dt))
	if falta > 260.0 and c.freno > 0.5:
		c.via_l += 4.4 * dt
	else:
		c.via_l = lerpf(c.via_l, roundf(c.via_l / TAU) * TAU, minf(1.0, 3.0 * dt))
	c.yaw = lerp_angle(c.yaw, atan2(c.vel.x, c.vel.z), minf(1.0, 3.0 * dt))
	c.base = Basis(Vector3.UP, c.yaw) * Basis(Vector3.RIGHT, c.via_yaw - c.via_l) * Basis(Vector3.BACK, -vx * 0.018)
	c.volcado_t = 0.0
	c.en_suelo = false
	if falta <= 0.4:
		c.cae = false
		c.pos.y = h + 0.1
		c.yaw = atan2(c.vel.x, c.vel.z)
		c.base = Basis(Vector3.UP, c.yaw)
		c.vel.y = 6.5
		c.via_ev = "aterriza"
		c.golpe = 1.0
		c.blindado_t = 2.5          # el morrazo no rompe nada: bastante ha sido llegar
