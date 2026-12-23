extends Node3D
## Lo que se ve del golpe del golfista: la trayectoria de puntos, la bandera donde va a caer, la bola y su estela.

const M := preload("res://scripts/Malla.gd")
const PUNTOS := 26

static var _mat: StandardMaterial3D
static var _malla_band: ArrayMesh

var _pt: MultiMesh
var _mi_pt: MultiMeshInstance3D
var _band: MeshInstance3D
var _aro: MeshInstance3D
var _bola: MeshInstance3D
var _est: MeshInstance3D
var _t := 0.0


static func _liso() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat.vertex_color_use_as_albedo = true
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mat.disable_fog = true
	return _mat


func _ready() -> void:
	top_level = true
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 10
	sm.rings = 5
	_pt = MultiMesh.new()
	_pt.transform_format = MultiMesh.TRANSFORM_3D
	_pt.use_colors = true
	_pt.mesh = sm
	_pt.instance_count = PUNTOS
	_mi_pt = MultiMeshInstance3D.new()
	_mi_pt.multimesh = _pt
	_mi_pt.material_override = _liso()
	_mi_pt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mi_pt.custom_aabb = AABB(Vector3(-2000, -500, -2000), Vector3(4000, 2000, 4000))
	add_child(_mi_pt)
	_band = MeshInstance3D.new()
	_band.mesh = _bandera()
	_band.material_override = _liso()
	_band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_band)
	_aro = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.82
	tm.outer_radius = 1.0
	tm.rings = 28
	tm.ring_segments = 6
	_aro.mesh = tm
	var ma := _liso().duplicate() as StandardMaterial3D
	ma.vertex_color_use_as_albedo = false
	ma.albedo_color = Color(1.0, 0.95, 0.3, 0.9)
	_aro.material_override = ma
	_aro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_aro)
	_bola = MeshInstance3D.new()
	_bola.mesh = sm
	var mb := _liso().duplicate() as StandardMaterial3D
	mb.vertex_color_use_as_albedo = false
	mb.albedo_color = Color(1, 1, 1)
	_bola.material_override = mb
	add_child(_bola)
	_est = MeshInstance3D.new()
	_est.mesh = ImmediateMesh.new()
	_est.material_override = _liso()
	_est.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_est.custom_aabb = _mi_pt.custom_aabb
	add_child(_est)


## Banderín de golf de 1 m de alto (se agranda con la distancia)
static func _bandera() -> ArrayMesh:
	if _malla_band == null:
		var s := M.new()
		M.t(s, Vector3.ZERO, Vector3(0, 1, 0), 0.012, 0.01, Color(1, 1, 1), 6, M.LISA)
		for f in [1.0, -1.0]:
			s.trian(Vector3(0, 0.98, 0), Vector3(0, 0.66, 0), Vector3(0.44, 0.82, 0), Color(1.0, 0.16, 0.12), M.LISA, Vector3(0, 0, f))
		_malla_band = s.malla()
	return _malla_band


## propio = lo lleva alguien de este aparato: enseña a dónde va a ir
func actualiza(c: CocheSim, cam: Vector3, propio: bool, dt: float) -> void:
	_t += dt
	var g = c.golf
	var apunta: bool = propio and g.fase == "apunta" and g.camino.size() > 1
	var vuela: bool = g.fase == "vuelo"
	var marca: bool = apunta or (propio and g.fase in ["golpe", "vuelo"])
	_mi_pt.visible = apunta
	_band.visible = marca
	_aro.visible = marca
	_bola.visible = vuela or (g.fase == "golpe" and not g.bola_puesta)
	_est.visible = vuela or (g.fase == "carro" and g.t < 0.7)
	if apunta:
		var fijo: bool = g.cargando
		for i in PUNTOS:
			# los puntos corren hacia delante: se ve para dónde va
			var u := fposmod((i + fposmod(_t * 1.6, 1.0)) / PUNTOS, 1.0)
			var p: Vector3 = g.en_camino(u)
			var e := clampf(p.distance_to(cam) * 0.0062, 0.04, 5.0)
			_pt.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * e), p))
			var col := Color(1.0, 1.0, 1.0, 0.45) if not fijo else Color(1.0, 0.92, 0.25).lerp(Color(1.0, 0.3, 0.1), clampf(float(g.pot) * 1.2 - 0.3, 0.0, 1.0))
			_pt.set_instance_color(i, col)
	if marca:
		var f: Vector3 = g.camino[g.camino.size() - 1]
		var d := f.distance_to(cam)
		var e := clampf(d * 0.085, 2.2, 70.0)
		var ha := cam - f
		_band.global_transform = Transform3D(Basis(Vector3.UP, atan2(ha.x, ha.z)).scaled(Vector3.ONE * e), f)
		var r := clampf(d * 0.02, 1.2, 16.0) * (1.0 + 0.12 * sin(_t * 6.0))
		_aro.global_transform = Transform3D(Basis.from_scale(Vector3(r, r * 0.5, r)), f + Vector3(0, 0.15, 0))
	if vuela:
		var e := clampf((g.bola as Vector3).distance_to(cam) * 0.0085, 0.06, 7.0)
		_bola.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * e), g.bola)
	if _est.visible:
		var im: ImmediateMesh = _est.mesh
		im.clear_surfaces()
		var hasta: float = clampf(g.t / g.dura, 0.0, 1.0) if vuela else 1.0
		var alfa: float = 0.75 if vuela else 0.75 * (1.0 - g.t / 0.7)
		if hasta > 0.01:
			_est.global_transform = Transform3D()
			im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
			for i in 25:
				var u := hasta * i / 24.0
				var p: Vector3 = g.en_camino(u)
				var q: Vector3 = g.en_camino(minf(1.0, u + 0.02))
				var x := (q - p).cross(p - cam).normalized() * clampf(p.distance_to(cam) * 0.0055, 0.03, 4.0) * (0.25 + 0.75 * i / 24.0)
				if x == Vector3.ZERO:
					x = Vector3(0.02, 0, 0)
				im.surface_set_color(Color(1, 1, 1, alfa * i / 24.0))
				im.surface_add_vertex(p - x)
				im.surface_set_color(Color(1, 1, 1, alfa * i / 24.0))
				im.surface_add_vertex(p + x)
			im.surface_end()
