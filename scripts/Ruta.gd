class_name Ruta
extends RefCounted
## Recorrido de la etapa: sale recto 250 m y luego encadena rectas y curvas a izquierda y derecha.
## Muestras cada PASO metros. Para saber "cuánto has avanzado" se busca la muestra más cercana.

const PASO := 5.0
const LARGO := 11000.0
const CELDA := 60.0

var puntos := PackedVector2Array()    # x, z
var dirs := PackedVector2Array()      # tangente unitaria
var origen := Vector2.ZERO
var _rejilla := {}                    # Vector2i -> PackedInt32Array de índices
var curvas: Array = []                # [{"avance": a, "signo": +1 derecha / -1 izquierda}]


func construir(semilla: int, angulo0: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla + 777
	var p := Vector2.ZERO
	var rumbo := angulo0                    # dirección = (sin, cos) como el resto del juego
	var rumbo0 := angulo0
	var n := int(LARGO / PASO)
	# plan de tramos: [longitud, giro total]
	var plan: Array = [[250.0, 0.0]]
	var total := 250.0
	while total < LARGO:
		# las primeras curvas son cerradas (coches lentos); más lejos, rectas largas y curvas abiertas para ir a 500
		var lejos := clampf(total / 3000.0, 0.0, 1.0)
		var recta := rng.randf_range(150.0, 450.0) + lejos * rng.randf_range(200.0, 700.0)
		var ang := deg_to_rad(rng.randf_range(25.0, 75.0) * (1.0 - 0.4 * lejos))
		var radio := rng.randf_range(110.0, 280.0) + lejos * rng.randf_range(200.0, 500.0)
		# que no dé la vuelta: si se ha ido mucho hacia un lado, gira hacia el otro
		var desvio := wrapf(rumbo - rumbo0, -PI, PI)
		var signo := 1.0 if rng.randf() < 0.5 else -1.0
		if absf(desvio) > deg_to_rad(55.0):
			signo = -signf(desvio)
		plan.append([radio * ang, signo * ang])
		plan.append([recta, 0.0])
		rumbo += signo * ang
		total += radio * ang + recta
	rumbo = angulo0
	var avance := 0.0
	for tramo in plan:
		var largo: float = tramo[0]
		var giro: float = tramo[1]
		if giro != 0.0:
			# en este juego girar a la derecha es reducir el rumbo
			curvas.append({"avance": avance, "signo": -signf(giro), "grados": rad_to_deg(absf(giro)), "largo": largo})
		var pasos := maxi(1, int(largo / PASO))
		for _k in pasos:
			if puntos.size() >= n:
				break
			puntos.append(p)
			dirs.append(Vector2(sin(rumbo), cos(rumbo)))
			rumbo += giro / pasos
			p += Vector2(sin(rumbo), cos(rumbo)) * PASO
			avance += PASO
	for i in puntos.size():
		var c := _celda(puntos[i])
		for ox in range(-1, 2):
			for oz in range(-1, 2):
				var k := c + Vector2i(ox, oz)
				if not _rejilla.has(k):
					_rejilla[k] = PackedInt32Array()
				var arr: PackedInt32Array = _rejilla[k]
				arr.append(i)
				_rejilla[k] = arr


func _celda(p: Vector2) -> Vector2i:
	return Vector2i(int(floor(p.x / CELDA)), int(floor(p.y / CELDA)))


func largo() -> float:
	return (puntos.size() - 1) * PASO


## Devuelve Vector3(avance, lateral, índice). lateral > 0 = a la izquierda de la marcha (eje +X local).
## pista: índice aproximado conocido (busca solo cerca) o -1 para buscar en la rejilla.
func proyectar(x: float, z: float, pista := -1) -> Vector3:
	var q := Vector2(x, z)
	var mejor := -1
	var dmin := INF
	if pista >= 0:
		for i in range(maxi(0, pista - 6), mini(puntos.size(), pista + 7)):
			var d := q.distance_squared_to(puntos[i])
			if d < dmin:
				dmin = d
				mejor = i
		if dmin > 40.0 * 40.0:
			mejor = -1
	if mejor < 0:
		dmin = INF
		var lista = _rejilla.get(_celda(q))
		if lista != null:
			for i in lista:
				var d2 := q.distance_squared_to(puntos[i])
				if d2 < dmin:
					dmin = d2
					mejor = i
	if mejor < 0:
		# lejos de todo: busca a lo bruto (pasa muy poco)
		for i in range(0, puntos.size(), 4):
			var d3 := q.distance_squared_to(puntos[i])
			if d3 < dmin:
				dmin = d3
				mejor = i
	var t := dirs[mejor]
	var rel := q - puntos[mejor]
	var izq := Vector2(t.y, -t.x)          # eje +X local cuando se mira hacia t
	return Vector3(mejor * PASO + rel.dot(t), rel.dot(izq), mejor)


func indice(avance: float) -> int:
	return clampi(int(avance / PASO), 0, puntos.size() - 1)


## Punto del mundo (x, z) a "avance" metros y "lateral" metros a la izquierda
func punto(avance: float, lateral := 0.0) -> Vector2:
	var i := indice(avance)
	var t := dirs[i]
	var resto := avance - i * PASO
	return puntos[i] + t * resto + Vector2(t.y, -t.x) * lateral


func direccion(avance: float) -> Vector2:
	return dirs[indice(avance)]


## Rumbo (ángulo como el yaw de los coches) en ese avance
func rumbo(avance: float) -> float:
	var t := direccion(avance)
	return atan2(t.x, t.y)
