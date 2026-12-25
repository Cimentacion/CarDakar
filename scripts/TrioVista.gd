extends Node3D
## Lo que se ve de los tres camioncitos: cada uno con su cabina por dentro (volante, aguja, muñeco en el salpicadero y amuleto en el retrovisor).
## En la carrera el que conduces va en su sitio y los otros dos donde los tenga Trio.gd; en el taller, los tres en cuña. Modelados en pruebas/real/furgos.py

const Real := preload("res://scripts/Real.gd")
const Manga := preload("res://scripts/Manga.gd")
const CUNA := [Vector3(0, 0, 2.9), Vector3(2.05, 0, -1.75), Vector3(-2.05, 0, -1.75)]
const SITIOS := {"cabeza": Vector3(-0.416, 1.7847, 0.9844), "volante": Vector3(-0.416, 1.287, 1.3806), "aguja": Vector3(-0.416, 1.4105, 1.5808), "muneco": Vector3(0.104, 1.352, 1.872), "amuleto": Vector3(0, 1.9955, 1.495)}
const ANTENA := [Vector3(0.728, 1.365, 1.872), Vector3(-0.728, 1.365, 1.872), Vector3(0.728, 1.365, 1.872)]
const RUEDAS := [Vector3(0.78, 0.3406, 1.30), Vector3(-0.78, 0.3406, 1.30), Vector3(0.78, 0.3406, -1.274), Vector3(-0.78, 0.3406, -1.274)]
const RADIO := 0.3406
const EJE_V := Vector3(0, 0.80, -0.60)
const EJE_A := Vector3(0, -0.13865, 0.99034)
const OJO := Vector3(-0.416, 1.80, 0.985)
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
	var polvo: GPUParticles3D = null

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
		for q2 in [["gasolina", 0.143], ["calor", -0.143]]:          # las otras dos agujas: la misma, más corta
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

	func relojes(gas: float, calor: float) -> void:
		(p["gasolina"] as Node3D).basis = Basis(EJE_A, lerpf(-1.05, 1.05, clampf(gas, 0.0, 1.0))).scaled_local(Vector3.ONE * 0.62)
		(p["calor"] as Node3D).basis = Basis(EJE_A, lerpf(-1.05, 1.05, clampf((calor - 0.3) / 0.9, 0.0, 1.0))).scaled_local(Vector3.ONE * 0.62)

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
		elif tr.sims[k] != null:
			var e: RefCounted = tr.sims[k]
			f.top_level = true
			f.global_transform = e.transformacion()
			f.mueve(e.vf if not e.remoto else c.vf, e.giro, e.en_suelo, dt)
	if tr != null and not c.remoto:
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
