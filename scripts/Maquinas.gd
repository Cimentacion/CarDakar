extends RefCounted
## Las máquinas sobre orugas (grúa, tuneladora, tienda) y el triciclo de la luna: cómo se mueven. Lo esculpido, en pruebas/real/*.py.

const Fig := preload("res://scripts/Figuras.gd")
## [ruedas (z, y, radio), ancho entre orugas, zapatas por lado, escala]: lo mismo que en su .py
const TRENES := {
	"grua": [[[1.95, 0.50, 0.40], [1.28, 0.235, 0.205], [-1.28, 0.235, 0.205], [-1.95, 0.50, 0.40]], 1.12, 42, 1.16],
	"topo": [[[2.05, 0.52, 0.43], [1.25, 0.24, 0.21], [-1.25, 0.24, 0.21], [-2.05, 0.52, 0.43]], 1.20, 42, 1.14],
	"tienda": [[[1.62, 0.70, 0.36], [1.08, 0.27, 0.235], [-1.08, 0.27, 0.235], [-1.62, 0.70, 0.36]], 0.98, 34, 1.2],
	"giganta": [[[1.55, 0.50, 0.40], [0.95, 0.36, 0.27], [0.32, 0.36, 0.27], [-0.32, 0.36, 0.27], [-0.95, 0.36, 0.27], [-1.55, 0.50, 0.40]], 1.92, 40, 1.0]}
const GARRA_DURA := 2.3          # lo que tarda la grúa en ir, agarrar y soltar
const GARRA_COGE := 0.95

static var _caminos := {}
static var _mat_luz: StandardMaterial3D
static var _sh_luna: Shader


## Bombillas, tubos y rótulos: color por vértice y sin sombra
static func luz() -> StandardMaterial3D:
	if _mat_luz == null:
		_mat_luz = StandardMaterial3D.new()
		_mat_luz.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat_luz.vertex_color_use_as_albedo = true
		_mat_luz.vertex_color_is_srgb = true
	return _mat_luz


# ------------------------------------------------------------------ orugas

## Contorno de la oruga (z, y) en 256 puntos y su largo
static func camino(tipo: String) -> Array:
	if not _caminos.has(tipo):
		var tr: Array = TRENES[tipo]
		var e: float = tr[3]
		var pp := PackedVector2Array()
		for q: Array in tr[0]:
			for k in 60:
				pp.push_back(Vector2(float(q[0]), float(q[1])) * e + Vector2.from_angle(TAU * k / 60.0) * float(q[2]) * e)
		var h := Geometry2D.convex_hull(pp)
		var l := PackedFloat32Array([0.0])
		for k in range(1, h.size()):
			l.push_back(l[k - 1] + h[k].distance_to(h[k - 1]))
		var tot := l[l.size() - 1]
		var r := PackedVector2Array()
		var j := 0
		for k in 256:
			var s := tot * k / 256.0
			while l[j + 1] < s:
				j += 1
			r.push_back(h[j].lerp(h[j + 1], (s - l[j]) / maxf(0.0001, l[j + 1] - l[j])))
		_caminos[tipo] = [r, tot]
	return _caminos[tipo]


static func montar_orugas(d: RefCounted, tipo: String, malla: Mesh, mat: Material) -> void:
	var n := int(TRENES[tipo][2]) * 2
	d.mm = Fig.tropa(d.cuerpo, malla, n, AABB(Vector3(-2.6, -0.2, -3.2), Vector3(5.2, 1.8, 6.4)))
	(d.cuerpo.get_child(-1) as MultiMeshInstance3D).material_override = mat
	for k in n:
		d.mm.set_instance_color(k, Color(1, 1, 1, 1))
	d.set_meta("gira", [0.0, 0.0])
	orugas(d, tipo, 0.0, 0.0, 0.0)


## Cada lado va a lo suyo: al girar, la de fuera corre más
static func orugas(d: RefCounted, tipo: String, v: float, giro: float, dt: float) -> void:
	var c := camino(tipo)
	var h: PackedVector2Array = c[0]
	var tot: float = c[1]
	var n := int(TRENES[tipo][2])
	var x: float = float(TRENES[tipo][1]) * float(TRENES[tipo][3])
	var g: Array = d.get_meta("gira")
	for l in 2:
		var s := 1.0 if l == 0 else -1.0
		g[l] = fposmod(float(g[l]) + (v - s * giro * (1.6 + absf(v) * 0.05)) * dt, tot)
		for k in n:
			var u := fposmod((float(k) / n - float(g[l]) / tot) * 256.0, 256.0)
			var i := int(u)
			var a := h[i % 256].lerp(h[(i + 1) % 256], u - i)
			var t := (h[(i + 4) % 256] - h[(i + 252) % 256]).normalized()          # (z, y)
			# el contorno va en contra de las agujas en (z, y): hacia fuera es la tangente girada −90°
			var z := Vector3(0, t.y, t.x)
			var y := Vector3(0, -t.x, t.y)
			d.mm.set_instance_transform(l * n + k, Transform3D(Basis(y.cross(z), y, z), Vector3(s * x, a.y, a.x)))
	d.set_meta("gira", g)


# ------------------------------------------------------------------ péndulo: lo que cuelga se va hacia donde lo lleva la inercia

static func pendulo(d: RefCounted, v: float, c: CocheSim, dt: float, largo: float) -> Vector2:
	var q: Array = d.get_meta("pend", [Vector2.ZERO, Vector2.ZERO, v])
	var ac := clampf((v - float(q[2])) / maxf(dt, 0.001), -30.0, 30.0)
	var la := clampf(c.lat_acel if c != null else 0.0, -18.0, 18.0)
	var a: Vector2 = q[0]          # (hacia los lados, hacia delante)
	var w: Vector2 = q[1]
	w += (Vector2(la, -ac) * 0.55 / largo - a * 9.8 / largo - w * 1.1) * dt
	a += w * dt
	a = a.limit_length(0.62)
	d.set_meta("pend", [a, w, v])
	return a


static func _balanceo(a: Vector2) -> Basis:
	return Basis(Vector3(0, 0, 1), a.x) * Basis(Vector3.RIGHT, -a.y)


# ------------------------------------------------------------------ la grúa

static func grua(d: RefCounted, v: float, giro: float, c: CocheSim, dt: float) -> void:
	orugas(d, "grua", v, giro, dt)
	var t: float = d._t
	var quiere := 0.35 * sin(t * 0.5) + 0.2 * sin(t * 0.23)
	var cierra := 0.12 + 0.10 * sin(t * 0.8)
	var estira := Vector2.ZERO
	var prisa := 1.6
	if c != null:
		quiere = -giro * 0.35
		if c.robo_t < GARRA_DURA and c.robo_o != null:
			var u: float = c.robo_t
			var o: CocheSim = c.robo_o
			var loc: Vector3 = c.base.inverse() * (o.pos - c.pos)
			if u < GARRA_COGE:
				quiere = atan2(loc.x, loc.z)
				d.set_meta("yaw", quiere)
				# la pinza sale disparada hacia el rival y se abre
				var k := smoothstep(0.35, GARRA_COGE, u)
				estira = Vector2(0, clampf((Vector2(loc.x, loc.z).length() - 3.8) * 0.22, -0.7, 1.0)) * k
				cierra = -0.45 * smoothstep(0.0, 0.4, u)
			else:
				# lo tiene: latigazo hacia atrás
				quiere = float(d.get_meta("yaw", 0.0)) + 2.6 * smoothstep(GARRA_COGE, 1.7, u)
				cierra = 0.42 if u < 1.6 else -0.3
			prisa = 7.0
	else:
		if fmod(t, 6.0) > 4.6:
			cierra = 0.42
	d._incl = lerp_angle(d._incl, quiere, minf(1.0, dt * prisa))
	d._k = lerpf(d._k, cierra, minf(1.0, dt * 9.0))
	var eje: Vector3 = (d.reposo["torre"] as Transform3D).origin
	var b := Basis(Vector3.UP, d._incl)
	(d.p["torre"] as Node3D).transform = Transform3D(b, eje)
	(d.p["cristal"] as Node3D).transform = Transform3D(b, eje)
	var a := pendulo(d, v, c, dt, 2.6)
	var e: Vector2 = d.get_meta("est", Vector2.ZERO)
	e = e.lerp(estira, minf(1.0, dt * 8.0))
	d.set_meta("est", e)
	# el péndulo va en ejes de la máquina; el estirón, en los de la pluma
	var g := _balanceo(a) * b * Basis(Vector3.RIGHT, -e.y)
	var og: Vector3 = eje + b * ((d.reposo["gancho"] as Transform3D).origin - eje)
	(d.p["gancho"] as Node3D).transform = Transform3D(g, og)
	for k in 3:
		var an := TAU * k / 3.0
		var bd := g * Basis(Vector3.UP, an)
		(d.p["dedo_%d" % k] as Node3D).transform = Transform3D(bd * Basis(Vector3.RIGHT, float(d._k)), og + g * Vector3(sin(an) * 0.2436, -2.5172, cos(an) * 0.2436))


# ------------------------------------------------------------------ la tuneladora

static func topo(d: RefCounted, v: float, giro: float, c: CocheSim, gas: float, dt: float) -> void:
	orugas(d, "topo", v, giro, dt)
	d._vf = lerpf(d._vf, 3.0 + clampf(absf(v) * 0.22, 0.0, 9.0) + gas * 3.0, minf(1.0, dt * 1.5))
	d._giro = fposmod(d._giro + d._vf * dt, TAU * 10.0)
	var tiembla := Vector3(sin(d._t * 47.0), cos(d._t * 53.0), 0) * 0.006 * clampf(d._vf * 0.1, 0.2, 1.0)
	d._pon("broca", Basis(Vector3(0, 0, 1), d._giro), tiembla)
	d._pon("corona", Basis(Vector3(0, 0, 1), -d._giro * 0.4), tiembla)
	d._incl = lerpf(d._incl, giro, minf(1.0, dt * 4.0))
	var t: float = d._t
	d._pon("cab0", Basis(Vector3.UP, 0.5 * sin(t * 0.7) - d._incl * 0.3) * Basis(Vector3.RIGHT, 0.05 * sin(t * 2.3)))
	d._pon("cab1", Basis(Vector3.UP, 0.6 * sin(t * 0.5 + 2.0)) * Basis(Vector3.RIGHT, 0.06 * sin(t * 1.9)))


# ------------------------------------------------------------------ la tienda

static func tienda(d: RefCounted, v: float, giro: float, c: CocheSim, dt: float) -> void:
	orugas(d, "tienda", v, giro, dt)
	if c != null:
		if c.municion < int(d._giro):
			d._k = 1.0
		d._giro = float(c.municion)
		if d._k <= 0.0:
			c.torre_yaw = lerpf(c.torre_yaw, 0.0, minf(1.0, dt * 0.8))
	elif fmod(d._t, 5.0) < dt:
		d._k = 1.0
	d._k = maxf(0.0, d._k - dt * 1.6)
	var quiere: float = clampf(c.torre_yaw, -0.6, 0.6) if c != null else 0.35 * sin(d._t * 0.6)
	d._incl = lerpf(d._incl, quiere, minf(1.0, dt * (16.0 if d._k > 0.6 else 5.0)))
	var b := Basis(Vector3.UP, d._incl) * Basis(Vector3.RIGHT, -0.10 * d._k * d._k)
	d._pon("canon", b, b * Vector3(0, 0, -0.55 * d._k * d._k))
	# Paquita saluda con la cabeza y se agacha con cada cañonazo
	d._pon("cabeza", Basis(Vector3.UP, 0.5 * sin(d._t * 0.6) + 0.2 * sin(d._t * 1.7)) * Basis(Vector3.RIGHT, 0.05 * sin(d._t * 2.6)), Vector3(0, -0.07 * d._k, 0))


# ------------------------------------------------------------------ la luna

## La cara se deforma en el vértice: cierra = labio de abajo que sube, rie = mofletes y comisuras, ceja = cejas arriba
static func material_luna(base: ShaderMaterial, codigo: String) -> ShaderMaterial:
	if _sh_luna == null:
		_sh_luna = Shader.new()
		var i := codigo.find("void vertex() {")
		_sh_luna.code = codigo.substr(0, i) + """
uniform float cierra = 0.0;
uniform float rie = 0.0;
uniform float ceja = 0.0;
void vertex() {
	mat3 m = mat3(MODEL_MATRIX);
	giro = mat3(m[0] / dot(m[0], m[0]), m[1] / dot(m[1], m[1]), m[2] / dot(m[2], m[2]));
	vec3 q = vec3(-VERTEX.x, VERTEX.y - 1.1424, -VERTEX.z) / 1.36;          // ejes de la cara
	float x = abs(q.x);
	float f = smoothstep(0.30, 0.55, q.z);
	float ys = -0.255 + 1.25 * x * x;
	float w = pow(clamp(1.0 - x * x / 0.0686, 0.0, 1.0), 0.7);
	float dd = ys - 0.012 - q.y;
	float hay = max(0.205 * w, 0.02);
	// de la comisura para abajo todo sube; se apaga llegando a la barbilla
	float k = smoothstep(0.0, hay, dd) * (1.0 - smoothstep(hay + 0.05, hay + 0.34, dd)) * f;
	vec3 o = vec3(0.0);
	o.y += cierra * 0.170 * w * k;
	o.z += cierra * 0.020 * w * k;
	vec2 mo = (vec2(x, q.y) - vec2(0.395, -0.13)) / vec2(0.17, 0.15);
	float mf = exp(-dot(mo, mo)) * f;
	o.y += rie * 0.050 * mf;
	o.z += rie * 0.045 * mf;
	vec2 co = (vec2(x, q.y) - vec2(0.262, -0.17)) / vec2(0.09, 0.08);
	o.y += rie * 0.030 * exp(-dot(co, co)) * f;
	o.x += rie * 0.020 * sign(q.x) * exp(-dot(co, co)) * f;
	vec2 ce = (vec2(x, q.y) - vec2(0.262, 0.42)) / vec2(0.20, 0.085);
	o.y += ceja * 0.060 * exp(-dot(ce, ce)) * f;
	VERTEX += vec3(-o.x, o.y, -o.z) * 1.36;
}
""" + codigo.substr(codigo.find("void fragment() {"))
		_sh_luna = Datos.cache_shader(_sh_luna)
	var r := ShaderMaterial.new()
	r.shader = _sh_luna
	for k in ["color", "relieve"]:
		r.set_shader_parameter(k, base.get_shader_parameter(k))
	r.set_shader_parameter("propia", 0.34)
	return r


const O_LUNA := Vector3(0, 1.088, -0.9248)          # donde se apoya
const O_OJO := Vector3(0.35632, 2.4344, -1.8632)

static func luna(d: RefCounted, v: float, giro: float, c: CocheSim, dt: float) -> void:
	var t: float = d._t
	d._incl = lerpf(d._incl, giro, minf(1.0, dt * 8.0))
	d._pon("delante", Basis(Vector3.UP, -d._incl * 0.42))
	d._pon("cabeza", Basis(Vector3.UP, -d._incl * 0.4 + 0.10 * sin(t * 0.8)) * Basis(Vector3.RIGHT, 0.03 * sin(t * 2.2)))
	# muelle: con los baches y los saltos se aplasta y se estira; con las curvas se vence
	var st: Array = d.get_meta("muelle", [0.0, 0.0, 0.0])          # [cuánto, velocidad, y de antes]
	var emp := 0.0
	if c != null:
		var vy: float = c.vel.y
		emp = clampf((vy - float(st[2])) * 0.9, -6.0, 6.0) if dt > 0.0 else 0.0
		st[2] = vy
	else:
		emp = 1.1 * maxf(0.0, sin(t * 2.4) - 0.96) * 20.0
	st[1] = float(st[1]) + (-float(st[0]) * 150.0 - float(st[1]) * 7.0) * dt - emp * 0.5
	st[0] = clampf(float(st[0]) + float(st[1]) * dt, -0.17, 0.17)
	d.set_meta("muelle", st)
	var y := 1.0 + float(st[0]) + 0.018 * sin(t * 2.6)
	var xz := 1.0 / sqrt(y)
	var a := pendulo(d, v, c, dt, 1.8) * 0.45
	var b := _balanceo(a) * Basis(Vector3(0, 0, 1), 0.045 * sin(t * 1.3)) * Basis(Vector3.UP, 0.05 * sin(t * 0.9)) * Basis.from_scale(Vector3(xz, y, xz))
	(d.p["luna"] as Node3D).transform = Transform3D(b, O_LUNA)
	# emociones: canta casi siempre, se ríe a ratos; volando pone cara de susto feliz y con un golpe cierra los ojos
	var volando := c != null and not c.en_suelo
	var golpe: float = c.golpe if c != null else 0.0
	var fr := fmod(t, 11.0)
	var carcajada := smoothstep(7.2, 7.5, fr) * (1.0 - smoothstep(9.6, 10.0, fr))
	var canta := 0.42 + 0.34 * sin(t * 5.2) * sin(t * 1.7 + 0.6)
	var ci := lerpf(canta, 0.18 + 0.16 * sin(t * 17.0), carcajada)
	var ri := lerpf(0.35, 1.0, carcajada)
	var cj := 0.25 + 0.25 * sin(t * 1.1)
	if volando:
		ci = 0.0
		cj = 1.0
	var e: Array = d.get_meta("cara", [0.4, 0.3, 0.2, 0.0])
	var r := minf(1.0, dt * 14.0)
	e[0] = lerpf(e[0], ci, r)
	e[1] = lerpf(e[1], ri, minf(1.0, dt * 7.0))
	e[2] = lerpf(e[2], cj, minf(1.0, dt * 9.0))
	var m: ShaderMaterial = (d.p["luna"] as MeshInstance3D).material_override
	m.set_shader_parameter("cierra", e[0])
	m.set_shader_parameter("rie", e[1])
	m.set_shader_parameter("ceja", e[2])
	# parpadeo: dos seguidos de vez en cuando; 0 abierto, 1 cerrado
	var p := fmod(t, 3.7)
	var pa := maxf(1.0 - absf(p - 0.12) / 0.12, 1.0 - absf(p - 0.42) / 0.11 if int(t / 3.7) % 3 == 0 else 0.0)
	pa = clampf(maxf(pa, golpe * 1.6), 0.0, 1.0)
	var entorna := lerpf(0.10, 0.27, carcajada) if not volando else -0.05
	e[3] = lerpf(e[3], maxf(entorna, pa), minf(1.0, dt * 30.0))
	d.set_meta("cara", e)
	# mira a quien va detrás, a los lados y de vez en cuando arriba
	var mx = 0.42 * sin(t * 0.7) + 0.2 * sin(t * 1.9) + d._incl * 0.35
	var my := 0.16 * sin(t * 0.53 + 1.0) + (0.25 if volando else 0.0)
	for k in 2:
		var s := 1.0 if k == 0 else -1.0
		var n := "i" if k == 0 else "d"
		var of := Vector3(O_OJO.x * s, O_OJO.y, O_OJO.z) - O_LUNA
		var pos := O_LUNA + b * of
		(d.p["ojo_" + n] as Node3D).transform = Transform3D(b * Basis(Vector3.UP, mx) * Basis(Vector3.RIGHT, my), pos)
		# la cara mira a −z: el párpado baja girando hacia delante sobre x
		var an := lerpf(1.02, -0.72, float(e[3]))
		(d.p["parpado_" + n] as Node3D).transform = Transform3D(b * Basis(Vector3(0, 0, 1), s * 0.10) * Basis(Vector3.RIGHT, an), pos)
		# las estrellas dan botes en su esquina
		var u := absf(sin(t * 3.1 + k * 1.4))
		var ap := 1.0 - 0.16 * smoothstep(0.35, 0.0, u) + float(st[0]) * 0.5
		var re: Transform3D = d.reposo["estrella_" + n]
		(d.p["estrella_" + n] as Node3D).transform = Transform3D(Basis(Vector3(0, 0, 1), 0.16 * sin(t * 3.1 + k * 1.4)) * Basis(Vector3.UP, s * 0.25) * Basis.from_scale(Vector3(1.0 / sqrt(ap), ap, 1.0 / sqrt(ap))), re.origin + Vector3(0, 0.10 * u, 0))


# ------------------------------------------------------------------ la moto avestruz: toda la moto cabecea sobre su única rueda

static func avestruz(d: RefCounted, v: float, giro: float, c: CocheSim, dt: float) -> void:
	var t: float = d._t
	var ac := clampf((v - d._vf) / maxf(dt, 0.001), -40.0, 40.0)
	d._vf = v
	d._giro = fposmod(d._giro + v * dt / 0.45, TAU)
	d._pon("rueda", Basis(Vector3.RIGHT, d._giro))
	d._incl = lerpf(d._incl, clampf(-ac * 0.022, -0.30, 0.40), minf(1.0, dt * 4.0))
	var va := absf(v)
	# parada, busca el equilibrio a trompicones; en marcha, brinca con el motor
	var quieta := 1.0 - clampf(va * 0.15, 0.0, 1.0)
	var b := Basis(Vector3.RIGHT, d._incl + 0.10 * quieta * sin(t * 2.7) + 0.008 * sin(t * 31.0)) * Basis(Vector3(0, 0, 1), 0.07 * quieta * sin(t * 1.9))
	var eje := Vector3(0, 0.45, 0)
	var sube := Vector3(0, 0.025 * absf(sin(t * (5.0 + minf(va, 30.0) * 0.25))), 0)
	(d.p["caja"] as Node3D).transform = Transform3D(b, eje - b * eje + sube)
	var o: Vector3 = (d.reposo["cuello"] as Transform3D).origin
	# picotea al ritmo, como las palomas
	var f := t * (4.0 + minf(va, 40.0) * 0.16)
	var cu := Basis(Vector3.UP, -giro * 0.35 + 0.18 * sin(t * 0.8)) * Basis(Vector3.RIGHT, 0.13 * sin(f) + 0.05 * sin(f * 2.0) - d._incl * 0.5)
	(d.p["cuello"] as Node3D).transform = Transform3D(b * cu, eje + b * (o - eje) + sube)
	var h: Vector3 = (d.reposo["cabeza"] as Transform3D).origin
	(d.p["cabeza"] as Node3D).transform = Transform3D(b * Basis(Vector3.UP, -giro * 0.4 + 0.15 * sin(t * 0.6)) * Basis(Vector3.RIGHT, 0.04 * sin(t * 2.4)), eje + b * (h - eje) + sube)
