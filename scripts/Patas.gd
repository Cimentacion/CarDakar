extends Node3D
## Patas que andan solas: arañas (en vez de ruedas), torre andante, escarabajo… Es solo dibujo y se calcula aquí mismo:
## mira cuánto se ha movido el coche, planta cada pie en el suelo, lo deja quieto mientras pisa y lo adelanta por el aire.

const M := preload("res://scripts/Malla.gd")
const NEGRO := Color(0.09, 0.08, 0.09)

static var suelo := Callable()           # altura del terreno (la pone la carrera); sin ella, suelo llano
static var _mallas := {}

var patas: Array = []                    # {"cad": cadera, "pie": reposo, "polo": hacia dónde va la rodilla, "f": fase}
var L1 := 1.2
var L2 := 1.8
var paso_l := 2.2                        # largo de la zancada
var alza := 0.55
var cad_max := 5.0                       # pasos por segundo como mucho
var base := Transform3D()                # postura extra (para quien quiera mecer las caderas)
var andando := 0.0                       # sin carrera (taller): a esta velocidad hace como que anda
var _fem: MultiMesh
var _tib: MultiMesh
var _antes := Vector3.INF
var _v := Vector3.ZERO
var _w := 0.0
var _yaw := 0.0
var _fase := 0.0
var _pies: Array = []


## Ocho patas de araña para un coche con las ruedas en `info["ruedas"]`; `y` = altura de las caderas
static func arana(info: Dictionary) -> Dictionary:
	var zs: Array = (info["ruedas"] as Array).map(func(p): return p.z)
	var x: float = absf((info["ruedas"][0] as Vector3).x)
	var y: float = float(info["y_patas"])
	var z0: float = zs.min()
	var z1: float = zs.max()
	var l: Array = []
	for lado in [1.0, -1.0]:
		for k in 4:
			var u := k / 3.0
			var z := lerpf(z1 * 0.8, z0 * 0.8, u)
			var abre: float = [0.95, 0.3, -0.35, -1.0][k]
			l.append({"cad": Vector3(lado * maxf(0.3, x - 0.22), y, z), "pie": Vector3(lado * (x + [1.15, 1.6, 1.6, 1.2][k]), 0.0, z + abre * 1.25),
				"f": 0.5 * float((k + (0 if lado > 0.0 else 1)) % 2) + 0.06 * k})
	return {"patas": l, "L1": 1.45, "L2": 2.25, "tipo": "arana"}


func montar(d: Dictionary, mat: Material) -> void:
	patas = d["patas"]
	L1 = d["L1"]
	L2 = d["L2"]
	paso_l = float(d.get("paso", 2.2))
	alza = float(d.get("alza", 0.55))
	cad_max = float(d.get("cad_max", 5.0))
	var t: String = d["tipo"]
	for q in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = false
		mm.mesh = malla(t, q)
		mm.instance_count = patas.size()
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = mat
		mi.custom_aabb = AABB(Vector3(-9, -4, -9), Vector3(18, 14, 18))
		add_child(mi)
		if q == 0:
			_fem = mm
		else:
			_tib = mm
	for p: Dictionary in patas:
		_pies.append(p["pie"])
	_colocar()


## Pieza 0 = muslo, 1 = de la rodilla al pie. Origen en la articulación de arriba y la pierna hacia −y; +z = hacia fuera
static func malla(tipo: String, cual: int) -> ArrayMesh:
	var k := "%s%d" % [tipo, cual]
	if not _mallas.has(k):
		var s := M.new()
		_hueso_de(s, tipo, cual)
		_mallas[k] = s.malla()
	return _mallas[k]


static func _hueso_de(s: RefCounted, tipo: String, cual: int) -> void:
	match tipo:
		"arana":
			_arana_pieza(s, cual)
		"torre":
			_torre_pieza(s, cual)
		"mosca":
			_mosca_pieza(s, cual)


static func _pelos(s: RefCounted, y0: float, y1: float, r: float, n: int, largo: float) -> void:
	for i in n:
		var u := (i + 0.5) / n
		var a := i * 2.4
		var d := Vector3(cos(a), 0, sin(a))
		var p := Vector3(0, lerpf(y0, y1, u), 0) + d * r
		M.t(s, p, p + d * largo + Vector3(0, -largo * 0.7, 0), 0.012, 0.002, Color(0.16, 0.11, 0.08), 3, M.LISA)


static func _arana_pieza(s: RefCounted, cual: int) -> void:
	var nar := Color(0.95, 0.42, 0.08)
	var bri := M.ESMALTE
	if cual == 0:
		# cadera, muslo gordo y rodilla con su banda naranja
		M.bola(s, Vector3.ZERO, Vector3(0.21, 0.21, 0.21), NEGRO, 10, bri)
		M.t(s, Vector3(0, 0, 0), Vector3(0, -0.3, 0), 0.13, 0.19, NEGRO, 10, bri)
		M.t(s, Vector3(0, -0.3, 0), Vector3(0, -0.95, 0), 0.19, 0.15, NEGRO, 10, bri)
		M.t(s, Vector3(0, -0.95, 0), Vector3(0, -1.45, 0), 0.15, 0.11, NEGRO, 10, bri)
		for y in [-0.22, -1.2]:
			M.t(s, Vector3(0, float(y) + 0.06, 0), Vector3(0, float(y) - 0.06, 0), 0.172 if y > -1.0 else 0.142, 0.18 if y > -1.0 else 0.134, nar, 10, M.LISA)
		_pelos(s, -0.35, -1.15, 0.16, 22, 0.13)
	else:
		M.bola(s, Vector3.ZERO, Vector3(0.155, 0.155, 0.155), nar, 10, M.LISA)
		M.t(s, Vector3.ZERO, Vector3(0, -0.42, 0), 0.11, 0.135, NEGRO, 9, bri)
		M.t(s, Vector3(0, -0.42, 0), Vector3(0, -1.25, 0), 0.135, 0.08, NEGRO, 9, bri)
		M.bola(s, Vector3(0, -1.25, 0), Vector3(0.095, 0.095, 0.095), nar, 8, M.LISA)
		M.t(s, Vector3(0, -1.25, 0), Vector3(0, -2.1, 0), 0.075, 0.038, NEGRO, 8, bri)
		M.t(s, Vector3(0, -2.05, 0), Vector3(0, -2.25, 0.02), 0.045, 0.006, Color(0.75, 0.72, 0.66), 6, M.METAL)
		M.t(s, Vector3(0, -2.02, 0.02), Vector3(0, -2.2, 0.12), 0.026, 0.004, Color(0.75, 0.72, 0.66), 5, M.METAL)
		for y in [-0.62, -1.62]:
			M.t(s, Vector3(0, float(y) + 0.05, 0), Vector3(0, float(y) - 0.05, 0), 0.133 if y > -1.0 else 0.066, 0.126 if y > -1.0 else 0.062, nar, 9, M.LISA)
		_pelos(s, -0.2, -1.95, 0.085, 30, 0.12)


static func _torre_pieza(s: RefCounted, cual: int) -> void:
	load("res://scripts/Marcha.gd").pata_torre(s, cual)


static func _mosca_pieza(_s: RefCounted, _cual: int) -> void:
	pass


## Dónde va cada hueso para que el pie llegue a `pie`. Devuelve [muslo, pierna]
static func dobla(cad: Vector3, pie: Vector3, l1: float, l2: float) -> Array:
	var d := pie - cad
	var l := clampf(d.length(), absf(l1 - l2) + 0.05, (l1 + l2) * 0.995)
	d = d.normalized()
	var fuera := Vector3(pie.x - cad.x, 0, pie.z - cad.z).normalized()
	var ca := clampf((l1 * l1 + l * l - l2 * l2) / (2.0 * l1 * l), -1.0, 1.0)
	var perp := (Vector3.UP - d * d.y).normalized()
	var rod := cad + d * ca * l1 + perp * sqrt(1.0 - ca * ca) * l1
	var fin := cad + d * l
	return [Transform3D(_eje(cad - rod, fuera), cad), Transform3D(_eje(rod - fin, fuera), rod)]


static func _eje(arr: Vector3, z: Vector3) -> Basis:
	var y := arr.normalized()
	var x := y.cross(z)
	x = x.normalized() if x.length_squared() > 1e-6 else Vector3.RIGHT
	return Basis(x, y, x.cross(y))


func _colocar() -> void:
	for i in patas.size():
		var h := dobla(base * (patas[i]["cad"] as Vector3), _pies[i], L1, L2)
		_fem.set_instance_transform(i, h[0])
		_tib.set_instance_transform(i, h[1])


func _process(dt: float) -> void:
	if dt <= 0.0 or not is_visible_in_tree():
		return
	dt = minf(dt, 0.05)
	var g := global_transform
	var bi := g.basis.orthonormalized()
	if _antes == Vector3.INF:
		_antes = g.origin
		_yaw = atan2(bi.z.x, bi.z.z)
	var mov := (g.origin - _antes) / dt
	_antes = g.origin
	if mov.length() > 260.0:
		mov = _v
	_v = _v.lerp(mov, minf(1.0, dt * 14.0))
	var y1 := atan2(bi.z.x, bi.z.z)
	_w = lerpf(_w, clampf(wrapf(y1 - _yaw, -PI, PI) / dt, -4.0, 4.0), minf(1.0, dt * 10.0))
	_yaw = y1
	var vl := bi.inverse() * _v                  # velocidad vista desde el coche
	vl.y = 0.0
	if andando > 0.0:
		vl = Vector3(0, 0, andando)
	var rap := maxf(vl.length(), absf(_w) * 1.6)
	var cad := clampf(rap / paso_l, 0.0, cad_max)
	_fase += cad * dt
	# por encima de su cadencia máxima no puede seguir pisando: las patas van a toda pastilla y resbalan
	var k := minf(1.0, cad_max * paso_l / maxf(0.1, rap))
	var esc := maxf(0.01, g.basis.get_scale().y)
	for i in patas.size():
		var rep: Vector3 = patas[i]["pie"]
		var u := fposmod(_fase + float(patas[i]["f"]), 1.0)
		var s := 0.0
		var alto := 0.0
		if u < 0.56:
			s = 0.5 - u / 0.56                   # pisa: va hacia atrás con el suelo
		else:
			var q := (u - 0.56) / 0.44
			s = -0.5 + q * q * (3.0 - 2.0 * q)
			alto = sin(q * PI)
		var anda := clampf(rap / 0.8, 0.0, 1.0)
		var gira := Vector3(rep.z, 0, -rep.x) * _w      # de girar en el sitio
		var pv := (vl + gira) * k * 0.56 / maxf(0.35, cad) if cad > 0.0 else Vector3.ZERO
		pv = pv.limit_length(paso_l * 0.62)
		var p := rep + pv * s + Vector3(0, alto * alza * anda, 0)
		if anda < 1.0:
			p.y += (1.0 - anda) * 0.03 * maxf(0.0, sin(_fase * 0.0 + Time.get_ticks_msec() * 0.002 + i * 1.7))
		# el pie va al suelo de verdad
		if suelo.is_valid() and andando <= 0.0:
			var w := g * Vector3(p.x, 0, p.z)
			var hs: float = suelo.call(w.x, w.z, w.y + 0.5)
			p.y += clampf((hs - w.y) / esc * clampf(bi.y.y, 0.35, 1.0), -0.95, 0.95)
		_pies[i] = p
	_colocar()


## Las patas quietas, para iconos y copias de lejos
static func estatica(s: RefCounted, d: Dictionary) -> void:
	var partes: Array = []
	for q in 2:
		var h := M.new()
		_hueso_de(h, d["tipo"], q)
		partes.append(h)
	for p: Dictionary in d["patas"]:
		var t := dobla(p["cad"], p["pie"], d["L1"], d["L2"])
		s.suma(partes[0], t[0])
		s.suma(partes[1], t[1])
