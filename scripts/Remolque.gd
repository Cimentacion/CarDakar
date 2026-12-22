extends RefCounted
## Remolque articulado: va enganchado por la bola y lo siguen sus ruedas. Recorta en las curvas, culebrea si corres,
## hace la tijera marcha atrás, bota solo y, si se cruza, tira del coche. Los de los rivales son solo dibujo.

const M := preload("res://scripts/Malla.gd")
const Piezas := preload("res://scripts/Piezas.gd")
const IDS := ["remolque_10000", "remolque_cohete", "remolque_gasolina", "pack_carbon"]   # si llevara dos manda el más grande
# d = de la bola al eje · largo, ancho, alto = bulto · centro = del eje al medio del bulto · kg en vacío
const TIPOS := {
	"pack_carbon": {"d": 2.0, "largo": 3.1, "ancho": 1.6, "alto": 1.6, "centro": 0.0, "kg": 400.0},
	"remolque_gasolina": {"d": 2.2, "largo": 3.6, "ancho": 1.7, "alto": 2.0, "centro": 0.0, "kg": 420.0},
	"remolque_10000": {"d": 8.8, "largo": 10.2, "ancho": 2.3, "alto": 3.0, "centro": 3.37, "kg": 3400.0},
	"remolque_cohete": {"d": 5.6, "largo": 7.8, "ancho": 1.9, "alto": 2.4, "centro": 1.4, "kg": 900.0}}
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
var _listo := false


static func de(cfg: Dictionary) -> String:
	for k in IDS:
		if int((cfg.get("niv", {}) as Dictionary).get(k, 0)) > 0:
			return k
	return ""


## Malla del remolque con el origen en el suelo bajo su eje
static func malla(k: String) -> ArrayMesh:
	if not _mallas.has(k):
		var s := M.new()
		Piezas._remolque(s, k, {"largo": 0.0, "ancho": 1.8, "techo": 1.5}, 0.52, "remolque")
		var z := (0.8 + 4.75 + 3.37) if k == "remolque_10000" else (5.7 if k == "remolque_cohete" else 0.6 + (1.5 if k == "pack_carbon" else 1.7))
		for i in s.v.size():
			s.v[i].z += z
		_mallas[k] = s.malla()
	return _mallas[k]


## Sitio del remolque a la espalda de un robot: de pie, con las ruedas contra la espalda
static func a_la_espalda(k: String, carro: String) -> Transform3D:
	var g := carro == "transformer"
	return Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)), Vector3(0, (7.0 if g else 6.0) - float(TIPOS[k]["centro"]), -1.5 if g else -1.15))


func empezar(k: String) -> void:
	id = k
	t = TIPOS[k]
	_listo = false


## ct = postura del coche, zt = z de su parte de atrás. Devuelve el tirón lateral que da al coche (rad/s²)
func paso(c: CocheSim, ct: Transform3D, zt: float, terreno: Terreno, dt: float, yaw_c := INF) -> float:
	if yaw_c == INF:
		yaw_c = c.yaw
	dt = minf(dt, 0.05)
	var d: float = t["d"]
	var bola := ct * Vector3(0, 0.45, zt - 0.1)
	var f := Vector3(sin(yaw), 0, cos(yaw))
	if not _listo or pos.distance_squared_to(bola) > (d + 6.0) * (d + 6.0) or dt <= 0.0:
		_listo = true
		yaw = yaw_c
		w = 0.0
		vy = 0.0
		f = Vector3(sin(yaw), 0, cos(yaw))
		pos = bola - f * d
		pos.y = terreno.altura(pos.x, pos.z)
	# velocidad de la bola de lado respecto al remolque: es lo que lo hace girar
	var vb := c.vel + Vector3.UP.cross(ct.basis.z * zt) * c.yaw_rate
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
		w = c.yaw_rate
	f = Vector3(sin(yaw), 0, cos(yaw))
	var nx := bola.x - f.x * d
	var nz := bola.z - f.z * d
	# su propio bote: cae con la gravedad y el suelo lo levanta
	var suelo := terreno.altura(nx, nz)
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
	var ladeo := atan((terreno.altura(nx + x.x * 0.8, nz + x.z * 0.8) - terreno.altura(nx - x.x * 0.8, nz - x.z * 0.8)) / 1.6)
	_balanceo = lerpf(_balanceo, clampf(ladeo, -0.5, 0.5) + clampf(w * v * 0.012, -0.22, 0.22), minf(1.0, dt * 9.0))
	base = Basis(x, eje.cross(x), eje) * Basis(Vector3(0, 0, 1), _balanceo)
	# lo que tira de la zaga del coche
	var peso := (float(t["kg"]) + (float(c.combustible) * 0.75 if id != "pack_carbon" else 0.0)) / maxf(300.0, float(c.st.get("masa_kg", 900.0)))
	return clampf(acel * d * 0.5 * clampf(peso, 0.1, 1.6) * absf(zt) * 0.16, -2.2, 2.2)


func transformacion() -> Transform3D:
	return Transform3D(base, pos)


## Centro del bulto (para los choques y la sombra)
func centro() -> Vector3:
	return pos + base.z * float(t["centro"])
