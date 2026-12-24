extends RefCounted
## Remolque articulado: va enganchado por la bola y lo siguen sus ruedas. Recorta en las curvas, culebrea si corres,
## hace la tijera marcha atrás, bota solo y, si se cruza, tira del coche. Los de los rivales son solo dibujo.

const M := preload("res://scripts/Malla.gd")
const Piezas := preload("res://scripts/Piezas.gd")
const Trigo := preload("res://scripts/Trigo.gd")
# d = de la bola al eje · largo, ancho, alto = bulto · centro = del eje al medio del bulto · kg en vacío
const TIPOS := {
	"remolque_gasolinera": {"d": 11.9, "largo": 13.6, "ancho": 3.2, "alto": 4.7, "centro": 4.4, "kg": 11000.0},
	"remolque_misiles": {"d": 5.0, "largo": 6.4, "ancho": 2.3, "alto": 3.0, "centro": 1.05, "kg": 4200.0},
	"pack_carbon": {"d": 2.0, "largo": 3.1, "ancho": 1.6, "alto": 1.6, "centro": 0.0, "kg": 400.0},
	"remolque_gasolina": {"d": 2.2, "largo": 3.6, "ancho": 1.7, "alto": 2.0, "centro": 0.0, "kg": 420.0},
	"remolque_10000": {"d": 8.8, "largo": 10.2, "ancho": 2.3, "alto": 3.0, "centro": 3.37, "kg": 3400.0},
	"remolque_50000": {"d": 11.9, "largo": 13.4, "ancho": 2.8, "alto": 3.8, "centro": 4.45, "kg": 7600.0},
	"remolque_trigo": {"d": 9.4, "largo": 11.0, "ancho": 2.8, "alto": 3.9, "centro": 2.7, "kg": 5200.0},
	"remolque_cohete": {"d": 5.6, "largo": 7.8, "ancho": 1.9, "alto": 2.4, "centro": 1.4, "kg": 900.0},
	"remolque_barbacoa": {"d": 4.1, "largo": 4.3, "ancho": 2.9, "alto": 4.1, "centro": -0.2, "kg": 1900.0},
	"remolque_tijera": {"d": 4.6, "largo": 4.3, "ancho": 2.5, "alto": 5.0, "centro": 0.0, "kg": 3000.0},
	"vagon_1830": {"d": 5.2, "largo": 5.7, "ancho": 1.9, "alto": 2.9, "centro": 1.5, "kg": 1700.0},
	"vagon_1880": {"d": 8.9, "largo": 9.8, "ancho": 2.5, "alto": 3.5, "centro": 2.95, "kg": 4200.0},
	"vagon_1930": {"d": 9.6, "largo": 10.9, "ancho": 2.55, "alto": 3.4, "centro": 3.25, "kg": 5600.0},
	"vagon_india": {"d": 9.6, "largo": 11.2, "ancho": 2.8, "alto": 4.4, "centro": 3.25, "kg": 9800.0},
	"vagon_1960": {"d": 10.0, "largo": 11.4, "ancho": 2.65, "alto": 3.9, "centro": 3.4, "kg": 5200.0},
	"vagon_bala": {"d": 10.2, "largo": 12.8, "ancho": 2.75, "alto": 3.1, "centro": 2.75, "kg": 4800.0}}
# de la bola del coche al origen de cada malla
const Z_MALLA := {"remolque_gasolinera": 12.0, "remolque_misiles": 5.12, "pack_carbon": 2.1, "remolque_gasolina": 2.3, "remolque_10000": 8.92, "remolque_50000": 12.0, "remolque_trigo": 9.5, "remolque_cohete": 5.7,
	"remolque_tijera": 4.72, "remolque_barbacoa": 4.2, "vagon_1830": 5.3, "vagon_1880": 8.98, "vagon_1930": 9.7, "vagon_india": 9.7, "vagon_1960": 10.1, "vagon_bala": 10.3}
const TOBERA := Vector3(0, 1.5, -2.75)      # boca del cohete, en la malla del remolque

static var _mallas := {}

var id := ""
var t := {}                   # su ficha de TIPOS
var pos := Vector3.ZERO       # punto del suelo bajo el eje
var yaw := 0.0
var w := 0.0                  # rad/s
var base := Basis()
var vy := 0.0
var _balanceo := 0.0
var _tiron := 0.0
var _listo := false
var detras: RefCounted        # el que va enganchado a este


## Los remolques que lleva puestos, del más cercano al coche al último
static func de(cfg: Dictionary) -> Array:
	return Datos.remolques(cfg)


## Donde se engancha el siguiente (z desde el eje, hacia atrás)
static func zaga(k: String) -> float:
	return float(TIPOS[k]["centro"]) - float(TIPOS[k]["largo"]) * 0.5


## Este y los que lleve detrás
func todos() -> Array:
	return [self] if detras == null else [self] + detras.todos()


func soltar_postura() -> void:
	for m in todos():
		m._listo = false


## Los que llevan textura y gente suelta: en el taller se enseñan montados (RemolqueVivo.gd), no como malla de colores
const CON_TEXTURA := ["vagon_india", "remolque_tijera", "remolque_barbacoa"]


## Malla del remolque con el origen en el suelo bajo su eje
## (vivo = sin lo que se mueve, que lo pone RemolqueVivo.gd)
static func malla(k: String, vivo := false) -> ArrayMesh:
	var c := k + ("|v" if vivo else "")
	if not _mallas.has(c):
		var s := M.new()
		Piezas._remolque(s, k, {"largo": 0.0, "ancho": 1.8, "techo": 1.5, "vivo": vivo}, 0.52, "remolque")
		var z: float = Z_MALLA[k]
		for i in s.v.size():
			s.v[i].z += z
		_mallas[c] = s.malla()
	return _mallas[c]


## El volquete por piezas: 1 bastidor, 2 caja (con el origen en la bisagra)
static func malla_trigo(parte: int) -> ArrayMesh:
	var k := "trigo%d" % parte
	if not _mallas.has(k):
		var s := M.new()
		Trigo.volquete(s, 0.0, 0.52, parte)
		var o := Vector3(0, 0, Z_MALLA["remolque_trigo"]) if parte == 1 else -Vector3(0, Trigo.Y_CAJA, Trigo.Z_BISAGRA)
		for i in s.v.size():
			s.v[i] += o
		_mallas[k] = s.malla()
	return _mallas[k]


## Sitio del remolque a la espalda de un robot: de pie, con las ruedas contra la espalda
static func a_la_espalda(k: String, carro: String, antes := "") -> Transform3D:
	var g := carro == "transformer"
	var fuera := float(TIPOS[antes]["alto"]) * 0.8 if antes != "" else 0.0          # el segundo va encima del primero
	return Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)), Vector3(0, (7.0 if g else 6.0) - float(TIPOS[k]["centro"]), (-1.5 if g else -1.15) - fuera))


func empezar(ids: Array) -> void:
	id = ids[0]
	t = TIPOS[id]
	_listo = false
	detras = null
	if ids.size() > 1:
		detras = (get_script() as GDScript).new()
		detras.empezar(ids.slice(1))


## ct = postura del coche, zt = z de su parte de atrás. Devuelve el tirón lateral que da al coche (rad/s²)
## (vb0 = velocidad del enganche; si no se da, la de la bola del coche)
func paso(c: CocheSim, ct: Transform3D, zt: float, terreno: Terreno, dt: float, yaw_c := INF, vb0 := Vector3.INF) -> float:
	if yaw_c == INF:
		yaw_c = c.yaw
	dt = minf(dt, 0.05)
	var d: float = t["d"]
	var bola := ct * Vector3(0, 0.45, zt - 0.1)
	if vb0 == Vector3.INF:
		_apunta_rastro(ct, zt)
	if c.via >= 0 or c.cae:          # por la torre, por el circuito o cayendo: toda la fila pasa por donde ha pasado el coche
		_por_rastro(c)
		return 0.0
	var f := Vector3(sin(yaw), 0, cos(yaw))
	if not _listo or pos.distance_squared_to(bola) > (d + 6.0) * (d + 6.0) or dt <= 0.0:
		_listo = true
		yaw = yaw_c
		w = 0.0
		vy = 0.0
		_tiron = 0.0
		f = Vector3(sin(yaw), 0, cos(yaw))
		pos = bola - f * d
		pos.y = terreno.altura(pos.x, pos.z, pos.y)
	# velocidad de la bola de lado respecto al remolque: es lo que lo hace girar
	var vb := c.vel + Vector3.UP.cross(ct.basis.z * zt) * c.yaw_rate if vb0 == Vector3.INF else vb0
	var lado := Vector3(f.z, 0, -f.x)
	var quiere := (vb.x * lado.x + vb.z * lado.z) / d
	var v := Vector2(vb.x, vb.z).length()
	var agarra := 7.0 if c.en_suelo else 1.0
	var acel := (quiere - w) * agarra
	w += acel * dt
	yaw += w * dt
	# tijera: no puede doblar más
	var rel := wrapf(yaw - yaw_c, -PI, PI)
	if absf(rel) > 1.3:
		yaw = yaw_c + signf(rel) * 1.3
		w = c.yaw_rate if vb0 == Vector3.INF else clampf(w, -0.6, 0.6)
	f = Vector3(sin(yaw), 0, cos(yaw))
	var nx := bola.x - f.x * d
	var nz := bola.z - f.z * d
	# su propio bote: cae con la gravedad y el suelo lo levanta
	var suelo := terreno.altura(nx, nz, pos.y)
	vy -= 9.8 * dt
	var y := pos.y + vy * dt
	if y < suelo:
		var sube := (suelo - pos.y) / maxf(dt, 0.001)
		vy = clampf(sube, -6.0, 6.0) if sube > vy else -vy * 0.25
		y = suelo
	y = clampf(y, bola.y - 0.45 - d * 0.7, bola.y - 0.45 + d * 0.7)
	pos = Vector3(nx, y, nz)
	# postura: del eje a la bola, y de lado lo que mande el suelo más el vaivén de la curva
	var eje := (bola - Vector3(0, 0.45, 0) - pos).normalized()
	var x := Vector3.UP.cross(eje).normalized()
	var ladeo := atan((terreno.altura(nx + x.x * 0.8, nz + x.z * 0.8, y) - terreno.altura(nx - x.x * 0.8, nz - x.z * 0.8, y)) / 1.6)
	_balanceo = lerpf(_balanceo, clampf(ladeo, -0.5, 0.5) + clampf(w * v * 0.012, -0.22, 0.22), minf(1.0, dt * 9.0))
	base = Basis(x, eje.cross(x), eje) * Basis(Vector3(0, 0, 1), _balanceo)
	# lo que tira de la zaga del coche
	var peso := (float(t["kg"]) + (float(c.combustible) * 0.75 if id != "pack_carbon" else 0.0)) / maxf(300.0, float(c.st.get("masa_kg", 900.0)))
	# (con uno largo y pesado el tirón a tirones hacía dar bandazos al coche: va suavizado, y despacio casi no tira)
	var fuerza := clampf(acel * minf(d, 5.5) * 0.5 * clampf(peso, 0.1, 1.6) * absf(zt) * 0.13, -1.3, 1.3) * smoothstep(3.0, 13.0, v)
	_tiron = lerpf(_tiron, fuerza, minf(1.0, dt * 7.0))
	var tira := _tiron
	if detras != null:
		# el segundo sigue a la bola que lleva este en la zaga
		var zz := zaga(id)
		var va := f * (vb.x * f.x + vb.z * f.z) + Vector3.UP.cross(f * zz) * w
		var t2: float = detras.paso(c, Transform3D(base, pos), zz, terreno, dt, yaw, va)
		w = clampf(w + t2 * dt * 0.35, -2.5, 2.5)
		tira += t2 * 0.3
	return tira


var _ras := PackedVector3Array()          # por dónde ha pasado la bola del coche (a ras de suelo) y hacia dónde era arriba
var _arr := PackedVector3Array()


func _apunta_rastro(ct: Transform3D, zt: float) -> void:
	var p := ct * Vector3(0, 0, zt - 0.1)
	var y := ct.basis.y.normalized()
	if _ras.is_empty() or _ras[-1].distance_squared_to(p) > 400.0:
		var z := ct.basis.z.normalized()
		_ras.clear()
		_arr.clear()
		for k in 100:
			_ras.push_back(p - z * float(99 - k))
			_arr.push_back(y)
		return
	if _ras[-1].distance_squared_to(p) > 0.36:
		_ras.push_back(p)
		_arr.push_back(y)
		if _ras.size() > 400:
			_ras = _ras.slice(200)
			_arr = _arr.slice(200)
	else:
		_ras[-1] = p if _ras.size() > 1 and _ras[-2].distance_squared_to(p) > 0.04 else _ras[-1]


## Coloca este y los de detrás a lo largo del rastro, cada uno a su distancia
func _por_rastro(c: CocheSim) -> void:
	var i := _ras.size() - 1
	var hecho := 0.0          # metros andados hacia atrás hasta el punto i
	var s := 0.0
	for m in todos():
		var pu: Array = []
		for q: float in [s, s + float(m.t["d"])]:
			while i > 0 and hecho + _ras[i].distance_to(_ras[i - 1]) < q:
				hecho += _ras[i].distance_to(_ras[i - 1])
				i -= 1
			var j := maxi(0, i - 1)
			var tr := _ras[i].distance_to(_ras[j])
			var u := clampf((q - hecho) / tr, 0.0, 1.0) if tr > 0.001 else 0.0
			pu.append([_ras[i].lerp(_ras[j], u), _arr[i].lerp(_arr[j], u).normalized()])
		var eje: Vector3 = (pu[0][0] - pu[1][0]).normalized()
		var x: Vector3 = (pu[1][1] as Vector3).cross(eje).normalized()
		m.pos = pu[1][0]
		m.base = Basis(x, eje.cross(x), eje)
		m.vy = c.vel.y
		m.yaw = atan2(eje.x, eje.z)
		m.w = 0.0
		m._listo = true
		s += float(m.t["d"]) - zaga(m.id) + 0.1


func transformacion() -> Transform3D:
	return Transform3D(base, pos)


## Centro del bulto (para los choques y la sombra)
func centro() -> Vector3:
	return pos + base.z * float(t["centro"])
