extends Node3D
## Lo que se ve de los tres camioncitos: cada uno con su cabina por dentro (volante, aguja, muñeco en el salpicadero y amuleto en el retrovisor).
## En la carrera el que conduces va en su sitio y los otros dos donde los tenga Trio.gd; en el taller, los tres en cuña. Modelados en pruebas/real/furgos.py

const Real := preload("res://scripts/Real.gd")
const Manga := preload("res://scripts/Manga.gd")
const CUNA := [Vector3(0, 0, 2.9), Vector3(2.05, 0, -1.75), Vector3(-2.05, 0, -1.75)]
const SITIOS := {"cabeza": Vector3(-0.416, 1.7847, 0.9844), "volante": Vector3(-0.416, 1.2805, 1.4014), "aguja": Vector3(-0.416, 1.4014, 1.6536), "muneco": Vector3(0.0715, 1.3806, 1.82), "amuleto": Vector3(0.0975, 1.989, 1.5236),
	"palanca": Vector3(-0.0455, 0.8515, 1.209), "llave": Vector3(-0.4992, 1.1687, 1.4508)}
const ANTENA := [Vector3(0.728, 1.365, 1.872), Vector3(-0.728, 1.365, 1.872), Vector3(0.728, 1.365, 1.872)]
const RUEDAS := [Vector3(0.78, 0.3406, 1.30), Vector3(-0.78, 0.3406, 1.30), Vector3(0.78, 0.3406, -1.274), Vector3(-0.78, 0.3406, -1.274)]
const RADIO := 0.3406
const EJE_V := Vector3(0, 0.80, -0.60)
const EJE_A := Vector3(0, 0, 1)
const OJO := Vector3(-0.416, 1.82, 0.90)
const ESPEJO := Vector3(-0.0715, 2.0306, 1.5405)          # el retrovisor de dentro y hacia dónde mira
const ESPEJO_N := Vector3(-0.238, -0.158, -0.958)
var uno: Array = []
var _t := 0.0
var _jug := -1
var _oculta := false


class Furgo:
	extends Node3D
	var k := 0
	var chasis := Node3D.new()
	var p := {}
	var ruedas: Array = []
	var anda := 0.0
	var giro := 0.0
	var v0 := 0.0
	var inc := Vector2.ZERO          # balanceo y cabeceo
	var inc_v := Vector2.ZERO
	var baila := Vector2.ZERO        # el muñeco, el amuleto y la antena
	var baila_v := Vector2.ZERO
	var fina: Node3D = null          # el interior bueno: solo mientras conduces desde dentro
	var q := {}                       # sus piezas que se mueven
	var gr: ShaderMaterial = null    # grietas del parabrisas
	var palo := Vector2.ZERO
	var llav := Vector2.ZERO
	var llav_v := Vector2.ZERO

	func montar(q: int) -> void:
		k = q
		var nom := "furgo_%d" % q
		add_child(chasis)
		for n: String in Real.partes_de(nom):
			if n == "rueda" or n.begins_with("_"):
				continue
			var mi := MeshInstance3D.new()
			mi.mesh = Real.malla(nom, n)
			mi.material_override = Manga.de(nom, n)
			mi.position = ANTENA[q] if n == "antena" else SITIOS.get(n, Vector3.ZERO)
			if n in ["volante", "aguja", "muneco", "amuleto", "antena"] or n.begins_with("cristal"):
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if n in ["volante", "aguja", "muneco", "amuleto"]:
				mi.visibility_range_end = 26.0
			chasis.add_child(mi)
			p[n] = mi
		# los golpes rajan el parabrisas antes de que reviente
		gr = Manga.grietas()
		var g := MeshInstance3D.new()
		g.mesh = Real.malla(nom, "cristal_del")
		g.material_override = gr
		g.position = Vector3(0, 0, -0.012)
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.visible = false
		chasis.add_child(g)
		p["grietas"] = g
		for q2 in [["gasolina", 0.1404], ["calor", -0.1404]]:          # las otras dos agujas: la misma, más corta
			var a := MeshInstance3D.new()
			a.mesh = Real.malla(nom, "aguja")
			a.material_override = Manga.de(nom, "aguja")
			a.position = SITIOS["aguja"] + Vector3(q2[1], 0, 0)
			a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			a.visibility_range_end = 26.0
			chasis.add_child(a)
			p[q2[0]] = a
		for i in 4:
			var r := MeshInstance3D.new()
			r.mesh = Real.malla(nom, "rueda")
			r.material_override = Manga.de(nom, "rueda")
			r.position = RUEDAS[i]
			add_child(r)
			ruedas.append(r)

	func dano(v: float) -> void:
		var a := clampf((v - 0.12) / 0.80, 0.0, 1.0)
		var g: MeshInstance3D = p["grietas"]
		g.visible = a > 0.02
		if g.visible:
			gr.set_shader_parameter("roto", a)

	## Entra o sale de la cabina: el interior en basto se cambia por el bueno, que ya está cargado
	func entra(si: bool) -> void:
		if si and fina == null:
			var nom := "cabina_%d" % k
			fina = Node3D.new()
			for n: String in Real.partes_de(nom):
				var mi := MeshInstance3D.new()
				mi.mesh = Real.malla(nom, n)
				mi.material_override = Manga.de(nom, n)
				mi.position = SITIOS.get(n, Vector3.ZERO)
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				fina.add_child(mi)
				q[n] = mi
			# el retrovisor enseña a los otros dos: si uno revienta, deja de salir
			var es := Node3D.new()
			es.transform = _espejo()
			fina.add_child(es)
			for i in 3:
				var c := MeshInstance3D.new()
				var qm := QuadMesh.new()
				qm.size = Vector2(1, 1)
				c.mesh = qm
				c.material_override = Manga.reflejo(i)
				c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				c.visible = false
				es.add_child(c)
				q["ve_%d" % i] = c
			# testigos: gasolina, motor caliente e intermitentes
			for t: Array in [["t_gas", Vector3(-0.33995, 1.3494, 1.6545), Color(1.0, 0.62, 0.12)], ["t_calor", Vector3(-0.49205, 1.3494, 1.6545), Color(1.0, 0.16, 0.10)],
					["t_izq", Vector3(-0.33995, 1.4534, 1.6545), Color(0.35, 1.0, 0.45)], ["t_der", Vector3(-0.49205, 1.4534, 1.6545), Color(0.35, 1.0, 0.45)]]:
				var l := MeshInstance3D.new()
				var sm := SphereMesh.new()
				sm.radius = 0.0078
				sm.height = 0.006
				sm.radial_segments = 10
				sm.rings = 4
				l.mesh = sm
				l.material_override = Manga.testigo(t[2])
				l.position = t[1]
				l.rotation.x = PI * 0.5
				l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				l.visible = false
				fina.add_child(l)
				q[t[0]] = l
			chasis.add_child(fina)
		if not si and fina != null:
			fina.queue_free()
			fina = null
			q.clear()
		for n in ["dentro", "volante"]:
			(p[n] as Node3D).visible = not si
		# desde dentro, la chapa sin su perfil de tinta: se veía el borde a dientes por las ventanillas
		(p["caja"] as MeshInstance3D).material_override = Manga.material("furgo_%d" % k, Vector3.ONE, not si)

	static func _espejo() -> Transform3D:
		var n := ESPEJO_N.normalized()
		var x := (-n).cross(Vector3.UP).normalized()
		return Transform3D(Basis(x, x.cross(-n), n), ESPEJO + n * 0.0035)

	## Lo que se mueve dentro: la palanca con las marchas, el llavero, los testigos y lo que se ve por el retrovisor
	func vive(c: RefCounted, dt: float, t: float) -> void:
		if fina == null:
			return
		(q["volante"] as Node3D).basis = Basis(EJE_V, giro * 1.7)
		var m := clampi(int(c.marcha), 1, 8)
		var a := Vector2((float((m - 1) / 2) - 1.0) * 0.13, 0.15 if m % 2 == 1 else -0.15)
		palo = palo.lerp(a, 1.0 - exp(-16.0 * dt))
		(q["palanca"] as Node3D).basis = Basis(Vector3(0, 0, 1), palo.x) * Basis(Vector3(1, 0, 0), palo.y + 0.006 * sin(t * 47.0))
		llav_v += ((baila * 1.5 - llav) * 95.0 - llav_v * 2.2 + Vector2(sin(anda * 2.7), cos(anda * 3.1)) * minf(absf(c.vf), 50.0) * 0.16) * dt
		llav = (llav + llav_v * dt).limit_length(0.9)
		(q["llave"] as Node3D).basis = Basis(Vector3(0, 0, 1), llav.x) * Basis(Vector3(1, 0, 0), llav.y)
		var pal := fmod(t, 0.7) < 0.38
		(q["t_gas"] as Node3D).visible = c.combustible < float(c.st["deposito"]) * 0.18 and (pal or c.combustible > float(c.st["deposito"]) * 0.08)
		(q["t_calor"] as Node3D).visible = c.temp > 0.98 and pal
		(q["t_izq"] as Node3D).visible = giro < -0.55 and pal
		(q["t_der"] as Node3D).visible = giro > 0.55 and pal
		var mio: Transform3D = (get_parent() as Node3D).global_transform.affine_inverse()
		for i in 3:
			var ve: MeshInstance3D = q["ve_%d" % i]
			ve.visible = false
			var o: Furgo = (get_parent() as Node3D).uno[i]
			if i == k or not o.visible:
				continue
			var d: Vector3 = mio * o.global_position
			if d.z > -1.5 or d.z < -60.0:
				continue
			var al := clampf(0.31 / -d.z, 0.007, 0.064)
			ve.visible = true
			ve.scale = Vector3(-al, al, 1.0)
			ve.position = Vector3(clampf(-d.x / -d.z * 0.22, -0.118 + al * 0.45, 0.118 - al * 0.45) * -1.0, clampf(0.004 - al * 0.24 + d.y * 0.010, -0.036 + al * 0.5, 0.036 - al * 0.5), 0.0006 + 0.0004 * i)

	func relojes(gas: float, calor: float) -> void:
		(p["gasolina"] as Node3D).basis = Basis(EJE_A, lerpf(-1.05, 1.05, clampf(gas, 0.0, 1.0))).scaled_local(Vector3.ONE * 0.70)
		(p["calor"] as Node3D).basis = Basis(EJE_A, lerpf(-1.05, 1.05, clampf((calor - 0.3) / 0.9, 0.0, 1.0))).scaled_local(Vector3.ONE * 0.70)

	func mueve(v: float, g: float, suelo: bool, dt: float) -> void:
		dt = clampf(dt, 0.0, 0.05)
		anda = fposmod(anda + v * dt / RADIO, TAU)
		giro = lerpf(giro, g, 1.0 - exp(-9.0 * dt))
		var ac := clampf((v - v0) / maxf(dt, 0.001), -30.0, 30.0)
		v0 = v
		# la caja se vence hacia fuera en las curvas, cabecea al frenar y tiembla con el motor
		var quiere := Vector2(clampf(-giro * v * 0.0022, -0.07, 0.07), clampf(-ac * 0.0022, -0.05, 0.05))
		inc_v += ((quiere - inc) * 130.0 - inc_v * 11.0) * dt
		inc += inc_v * dt
		var tem := 0.0035 * sin(anda * 3.0 + k) * clampf(v / 12.0, 0.0, 1.0)
		chasis.transform = Transform3D(Basis(Vector3(0, 0, 1), inc.x) * Basis(Vector3(1, 0, 0), inc.y), Vector3(0, tem + (0.0 if suelo else 0.05), 0))
		baila_v += ((Vector2(-giro * minf(v, 45.0) * 0.012, -ac * 0.013) - baila) * 60.0 - baila_v * 3.2 + Vector2(sin(anda * 2.0 + k * 2.0), cos(anda * 1.3)) * minf(v, 60.0) * 0.05) * dt
		baila = (baila + baila_v * dt).limit_length(0.8)
		for i in 4:
			var b := Basis(Vector3.RIGHT, anda)
			if i % 2 == 1:
				b = b * Basis(Vector3.UP, PI)
			(ruedas[i] as Node3D).transform = Transform3D(Basis(Vector3.UP, -giro * 0.42) * b if i < 2 else b, RUEDAS[i])
		(p["volante"] as Node3D).basis = Basis(EJE_V, giro * 1.7)
		var kmh := absf(v) * 3.6
		(p["aguja"] as Node3D).basis = Basis(EJE_A, minf(2.12, -1.9 + kmh / 60.0 * 0.95) + (0.03 * sin(anda * 5.0) if kmh > 230.0 else 0.0))
		(p["muneco"] as Node3D).basis = Basis(Vector3(0, 0, 1), baila.x * 0.7) * Basis(Vector3(1, 0, 0), baila.y * 0.7)
		(p["amuleto"] as Node3D).basis = Basis(Vector3(0, 0, 1), baila.x * 1.25) * Basis(Vector3(1, 0, 0), baila.y * 1.25)
		(p["antena"] as Node3D).basis = Basis(Vector3(0, 0, 1), baila.x * 0.35) * Basis(Vector3(1, 0, 0), baila.y * 0.35 - clampf(v * 0.004, 0.0, 0.3))
		(p["cabeza"] as Node3D).basis = Basis(Vector3.UP, -giro * 0.45) * Basis(Vector3(0, 0, 1), baila.x * 0.22) * Basis(Vector3(1, 0, 0), baila.y * 0.16)


func montar(sitio: Vector3) -> void:
	position = sitio
	name = "Trio"
	for k in 3:
		var f := Furgo.new()
		add_child(f)
		f.montar(k)
		f.position = CUNA[k]
		f.mueve(0.0, 0.0, true, 0.0)
		f.relojes(0.85, 0.6)
		uno.append(f)


func _exit_tree() -> void:
	_quien.erase(get_instance_id())


## En el taller y en la galería (c = null) van en cuña
func mueve(c: RefCounted, v: float, giro: float, dt: float) -> void:
	_t += dt
	var tr = c.trio if c != null else null
	for k in 3:
		var f: Furgo = uno[k]
		if tr == null:
			f.mueve(v, giro if v > 0.5 else 0.25 * sin(_t * 0.6 + k), true, dt)
			continue
		f.visible = tr.vivas[k]
		if not f.visible:
			continue
		if k == tr.mando:
			f.top_level = false
			f.transform = Transform3D()
			f.mueve(c.vf, c.giro, c.en_suelo, dt)
			f.relojes(c.combustible / maxf(1.0, float(c.st["deposito"])), c.temp)
			if not c.remoto:
				var quiere: bool = tr.dentro and tr.corte_t <= 0.0
				_pide(k, get_instance_id())
				if quiere != (f.fina != null) and (not quiere or _lista(k)):
					f.entra(quiere)
		elif tr.sims[k] != null:
			var e: RefCounted = tr.sims[k]
			f.top_level = true
			f.global_transform = e.transformacion()
			f.mueve(e.vf if not e.remoto else c.vf, e.giro, e.en_suelo, dt)
			if f.fina != null:
				f.entra(false)
	if tr != null and not c.remoto:
		for k in 3:
			(uno[k] as Furgo).dano(float(tr.pupa[k]))
		(uno[tr.mando] as Furgo).vive(c, clampf(dt, 0.0, 0.05), _t)
		# desde dentro, la cabeza del que conduce estorba: solo la dejan de ver sus ojos
		_jug = c.jugador % 4
		var h: bool = tr.dentro and tr.corte_t <= 0.0
		for k in 3:
			var ca: MeshInstance3D = (uno[k] as Furgo).p["cabeza"]
			var cu: MeshInstance3D = (uno[k] as Furgo).p["cuerpo"]
			ca.layers = (0xF << 10) & ~(1 << (10 + _jug)) if h and k == tr.mando else cu.layers


## Los ojos del que conduce
func ojo(k: int) -> Transform3D:
	var f: Furgo = uno[k]
	return f.chasis.global_transform.orthonormalized() * Transform3D(Basis(), OJO)


## Lo que sale volando: [malla, material, sitio]
func trozos(k: int) -> Array:
	var f: Furgo = uno[k]
	var r: Array = []
	for n: String in ["caja", "cama", "volante", "antena", "muneco", "cristal_del"]:
		var mi: MeshInstance3D = f.p[n]
		var cen := mi.mesh.get_aabb().get_center()
		r.append([_centrada("furgo_%d" % k, n, cen), mi.material_override, Transform3D(Basis(), mi.position + cen)])
	for i in 4:
		r.append([(f.ruedas[i] as MeshInstance3D).mesh, (f.ruedas[i] as MeshInstance3D).material_override, Transform3D(Basis(), RUEDAS[i])])
	return r


static var _cen := {}

## La misma malla con el cero en su centro, para que dé vueltas sobre sí misma
static func _centrada(nom: String, n: String, cen: Vector3) -> Mesh:
	var id := nom + n
	if not _cen.has(id):
		var a := Real.malla(nom, n).surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for i in v.size():
			v[i] -= cen
		a[Mesh.ARRAY_VERTEX] = v
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		_cen[id] = m
	return _cen[id]


# ---- el interior bueno se va cargando por detrás al empezar la carrera (y el del relevo mientras se mira la explosión), para que entrar no dé tirón
static var _pre := {}
static var _quien := {}

static func _rutas(k: int) -> Array:
	return ["res://modelos/r_cabina_%d.res" % k, "res://texturas/r_cabina_%d_c.png" % k, "res://texturas/r_cabina_%d_n.png" % k]


static func _pide(k: int, quien: int) -> void:
	_quien[quien] = k          # en pantalla partida cada uno puede llevar uno distinto
	for q in 3:
		for r: String in _rutas(q):
			if q != k and _quien.values().has(q):
				continue
			if q != k:
				if _pre.has(r):          # solo se guarda lo que alguien conduce
					_pre.erase(r)
					Real._res.erase("cabina_%d" % q)
					Manga.suelta("cabina_%d" % q)
			elif not _pre.has(r):
				ResourceLoader.load_threaded_request(r)
				_pre[r] = null
			elif _pre[r] == null and ResourceLoader.load_threaded_get_status(r) == ResourceLoader.THREAD_LOAD_LOADED:
				_pre[r] = ResourceLoader.load_threaded_get(r)


static func _lista(k: int) -> bool:
	for r: String in _rutas(k):
		if _pre.get(r) == null:
			return false
	return true
