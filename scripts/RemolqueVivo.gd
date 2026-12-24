extends Node3D
## Lo que se mueve en los remolques: el de la gasolinera echando gasolina y el cajón de misiles, que se levanta, dispara y recarga.
## Va colgado de la malla del remolque (origen en el suelo, bajo su eje).

const M := preload("res://scripts/Malla.gd")
const R := preload("res://scripts/Remolques2.gd")
const Fig := preload("res://scripts/Figuras.gd")
const Vag := preload("res://scripts/Vagones.gd")
const RECARGA := 9.0

var id := ""
var zt := 0.0                 # de la bola del coche al origen de la malla
var coche: CocheSim
var _t := 0.0
var _cuerpo: MeshInstance3D
var _brazos: Array = []
var _pist: MeshInstance3D
var _mang: MultiMesh
var _chorro: MeshInstance3D
var _cajon: Node3D
var _mis: Array = []
var _radar: MeshInstance3D
var _inc := 0.12
var _tiro := 99.0
var _lad := 0.0
var _india: Node3D            # el vagón de la India lleva su propio guion
var _ejes: MultiMesh          # vagones: los ejes que ruedan y los viajeros, por figura
var _giro_e := 0.0
var _gente := {}              # figura → [MultiMesh, asientos]
var _bote := 0.0
var _v_ant := 0.0
var _incl_g := 0.0

static var _mallas := {}


static func tiene(k: String) -> bool:
	return k in ["remolque_gasolinera", "remolque_misiles"] or Vag.es(k)


static func _malla(k: String, hacer: Callable) -> ArrayMesh:
	if not _mallas.has(k):
		var s := M.new()
		hacer.call(s)
		_mallas[k] = s.malla()
	return _mallas[k]


func _pon(m: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	return mi


func montar(k: String, z_malla: float, mat: Material) -> void:
	id = k
	zt = z_malla
	if id == "vagon_india":
		_india = load("res://scripts/India.gd").new()
		_india.position.z = zt
		add_child(_india)
		_india.montar()
		return
	if Vag.es(id):
		_monta_vagon(mat)
		return
	if id == "remolque_gasolinera":
		_cuerpo = _pon(Fig.malla("gas_cuerpo"), Fig.material())
		add_child(_cuerpo)
		for q in 4:
			var b := _pon(Fig.malla("gas_brazo" if q % 2 == 0 else "gas_ante"), Fig.material())
			add_child(b)
			_brazos.append(b)
		_pist = _pon(_malla("pistola", func(s): R._pistola(s, Transform3D())), mat)
		add_child(_pist)
		_mang = Fig.tropa(self, Fig.palo(), 12, AABB(Vector3(-3, 0, zt - 8.0), Vector3(6, 5, 9)))
		for q in 12:
			_mang.set_instance_color(q, Color(0.07, 0.07, 0.08))
		_chorro = MeshInstance3D.new()
		_chorro.mesh = ImmediateMesh.new()
		var mc := StandardMaterial3D.new()
		mc.albedo_color = Color(1.0, 0.76, 0.2, 0.8)
		mc.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mc.vertex_color_use_as_albedo = true
		mc.roughness = 0.1
		mc.emission_enabled = true
		mc.emission = Color(0.45, 0.28, 0.02)
		mc.cull_mode = BaseMaterial3D.CULL_DISABLED
		_chorro.material_override = mc
		_chorro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_chorro)
	else:
		_cajon = Node3D.new()
		add_child(_cajon)
		_cajon.add_child(_pon(_malla("cajon", R.cajon), mat))
		for q in 8:
			var mm := _pon(_malla("misil", R.misil), mat)
			mm.transform = R.tubo(q)
			_cajon.add_child(mm)
			_mis.append(mm)
		_radar = _pon(_malla("radar", R.radar), mat)
		add_child(_radar)


## Boca del tubo k en el mundo, y hacia dónde sale
func boca(k: int) -> Transform3D:
	var t := _cajon.global_transform * R.tubo(k)
	return Transform3D(t.basis.orthonormalized(), t.origin + t.basis.z * 0.9)


func dispara(k: int) -> void:
	_tiro = 0.0
	if k < _mis.size():
		(_mis[k] as Node3D).visible = false


func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	dt = minf(dt, 0.05)
	_t += dt
	if _india != null:
		_india.paso(coche, dt)
	elif _ejes != null:
		_viaja(dt)
	elif id == "remolque_gasolinera":
		_echa(dt)
	else:
		_apunta(dt)


func _monta_vagon(mat: Material) -> void:
	var ejes: Array = Vag.EJES[id]
	var rad := Vag.de_radios(id)
	_ejes = MultiMesh.new()
	_ejes.transform_format = MultiMesh.TRANSFORM_3D
	_ejes.use_colors = true
	_ejes.mesh = _malla("eje_r" if rad else "eje_d", Vag.eje_radios if rad else Vag.eje_disco)
	_ejes.instance_count = ejes.size()
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _ejes
	mi.material_override = mat
	mi.custom_aabb = AABB(Vector3(-2, 0, zt - 14.0), Vector3(4, 2, 14))
	add_child(mi)
	var por := {}
	for a: Array in Vag.asientos(id):
		var f := int(a[2])
		if not por.has(f):
			por[f] = []
		por[f].append(a)
	for f: int in por.keys():
		var mm := Fig.tropa(self, Fig.malla("pas_%d" % f), por[f].size(), AABB(Vector3(-2, 0, zt - 14.0), Vector3(4, 5, 14)))
		for k in por[f].size():
			mm.set_instance_color(k, por[f][k][3])
		_gente[f] = [mm, por[f]]
	for k in ejes.size():
		_ejes.set_instance_color(k, Color.WHITE)
	_viaja(0.0)


## Las ruedas giran y la gente va de charla: se mecen en las curvas, se van hacia delante al frenar y botan si les dan
func _viaja(dt: float) -> void:
	var v := coche.vf if coche != null else 0.0
	_giro_e = fposmod(_giro_e + v * dt, TAU * 100.0)
	var ejes: Array = Vag.EJES[id]
	for k in ejes.size():
		var r: float = ejes[k][1]
		var an := _giro_e / r + k * 0.7
		_ejes.set_instance_transform(k, Transform3D(Basis(Vector3.RIGHT, an).scaled(Vector3(1.0 / 2.1, r, r)), Vector3(0, r, zt + float(ejes[k][0]))))
	var lat := coche.lat_acel if coche != null else 0.0
	_lad = lerpf(_lad, clampf(-lat * 0.035, -0.4, 0.4), minf(1.0, dt * 5.0))
	if dt > 0.0:
		_incl_g = lerpf(_incl_g, clampf(-(v - _v_ant) / dt * 0.02, -0.25, 0.45), minf(1.0, dt * 4.0))
	_v_ant = v
	_bote = maxf(0.0, _bote - dt * 1.4)
	if coche != null and coche.multa_t > 1.3:
		_bote = 1.0
	var n := 0
	for f: int in _gente.keys():
		var mm: MultiMesh = _gente[f][0]
		var l: Array = _gente[f][1]
		for k in l.size():
			n += 1
			var a: Array = l[k]
			var t := Vag.postura(a, zt)
			var mira := 0.3 * sin(_t * (0.5 + 0.07 * (n % 5)) + n * 1.9) + 0.35 * smoothstep(0.6, 0.9, sin(_t * 0.31 + n * 2.7))
			var salto := absf(sin(_t * 13.0 + n * 2.1)) * 0.16 * _bote + 0.012 * absf(sin(_t * 8.0 + n)) * clampf(absf(v) / 20.0, 0.0, 1.0)
			t.origin.y += salto
			# el vaivén va en ejes del vagón y el giro de la cabeza, en los suyos
			t.basis = Basis(Vector3(0, 0, 1), _lad + 0.03 * sin(_t * 1.3 + n) + 0.3 * _bote * sin(_t * 17.0 + n * 3.0)) * Basis(Vector3.RIGHT, _incl_g) * t.basis * Basis(Vector3.UP, mira)
			mm.set_instance_transform(k, t)


func _apunta(dt: float) -> void:
	_tiro += dt
	var alza := 0.62 if _tiro < 2.2 or (coche != null and coche.misil_cola > 0) else 0.12
	_inc = move_toward(_inc, alza, dt * (2.6 if alza > 0.3 else 0.5))
	var sac := 0.05 * exp(-_tiro * 9.0) * sin(_tiro * 60.0)
	_cajon.transform = Transform3D(Basis(Vector3.RIGHT, -_inc + sac), R.GIRO + Vector3(0, 0, zt))
	if _tiro > RECARGA - 0.8:
		# los va metiendo de uno en uno
		for q in 8:
			if _tiro > RECARGA - 0.8 + q * 0.09:
				(_mis[q] as Node3D).visible = true
	_radar.transform = Transform3D(Basis(Vector3.UP, _t * 2.4), R.RADAR + Vector3(0, 0, zt))


func _echa(dt: float) -> void:
	var lat := coche.lat_acel if coche != null else 0.0
	_lad = lerpf(_lad, clampf(-lat * 0.03, -0.3, 0.3), minf(1.0, dt * 5.0))
	var bote := 0.02 * absf(sin(_t * 9.0)) * (clampf(absf(coche.vf) / 20.0, 0.0, 1.0) if coche != null else 0.0)
	var t := Transform3D(Basis(Vector3.UP, 0.12 + 0.08 * sin(_t * 0.7)) * Basis(Vector3(0, 0, 1), _lad) * Basis(Vector3.RIGHT, 0.06 + 0.02 * sin(_t * 1.6)), R.HOMBRE + Vector3(0, bote, zt))
	_cuerpo.transform = t
	var mv := Vector3(0.05 * sin(_t * 1.9), 0.04 * sin(_t * 2.7), 0.02 * sin(_t * 1.3))
	var b := R.brazos(t, mv)
	for q in 4:
		(_brazos[q] as Node3D).transform = b[q]
	var p := R.pistola_en(t, mv)
	_pist.transform = p
	var cu := R.curva(Vector3(R.SURT.x - 0.24, R.SURT.y + 0.95, zt + R.SURT.z), p * Vector3(0, -0.02, -0.12))
	for q in 12:
		_mang.set_instance_transform(q, Fig.tramo(cu[q], cu[q + 1], 0.034))
	# el chorro: de la pistola a la zaga del coche
	var im: ImmediateMesh = _chorro.mesh
	im.clear_surfaces()
	var ini := p * Vector3(0, 0.0, 0.48)
	var fin := Vector3(0.05, 0.82, zt + 0.28)
	var n := 10
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := PackedVector3Array()
	for q in n + 1:
		var u := float(q) / n
		pts.push_back(ini.lerp(fin, u) + Vector3(0, 0.42 * 4.0 * u * (1.0 - u) * 0.5, 0) + Vector3(sin(_t * 31.0 + u * 9.0), sin(_t * 27.0 + u * 7.0), 0) * 0.012 * u)
	for q in n:
		var a := pts[q]
		var c := pts[q + 1]
		var g := lerpf(0.03, 0.062, float(q) / n) * (1.0 + 0.25 * sin(_t * 40.0 - q * 1.7))
		for e in [[Vector3(g, 0, 0)], [Vector3(0, g, 0)]]:
			var x: Vector3 = e[0]
			for v in [a - x, a + x, c + x, a - x, c + x, c - x]:
				im.surface_set_normal(Vector3.UP)
				im.surface_set_color(Color(1, 1, 1, 0.9))
				im.surface_add_vertex(v)
	# salpicón
	for q in 7:
		var u := fposmod(_t * 2.6 + q * 0.37, 1.0)
		var d := Vector3(sin(q * 2.4) * 0.5, 0.75 * u - 1.4 * u * u + 0.02, cos(q * 2.4) * 0.35) * Vector3(u, 1.0, u)
		var o := fin + d
		var g := 0.028 * (1.0 - u)
		for v in [Vector3(-g, -g, 0), Vector3(g, -g, 0), Vector3(0, g, 0)]:
			im.surface_set_normal(Vector3.UP)
			im.surface_set_color(Color(1, 1, 1, 0.9))
			im.surface_add_vertex(o + v)
	im.surface_end()
