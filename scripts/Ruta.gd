class_name Ruta
extends RefCounted
## Recorrido de la etapa: sale recto 250 m y luego encadena rectas y curvas a izquierda y derecha.
## Muestras cada PASO metros. Para saber "cuánto has avanzado" se busca la muestra más cercana.

const PASO := 5.0
const LARGO := 13000.0
const CELDA := 60.0

var puntos := PackedVector2Array()    # x, z
var dirs := PackedVector2Array()      # tangente unitaria
var origen := Vector2.ZERO
var lazo := 0                          # carretera cerrada (la isla): muestras por vuelta. "puntos" trae dos vueltas
var lazo0 := 0                         # por qué muestra de la isla se sale
var _rejilla := {}                    # Vector2i -> PackedInt32Array de índices
var curvas: Array = []                # [{"avance": a, "signo": +1 derecha / -1 izquierda}]
var crater: Dictionary = {}           # curva enorme por dentro de un cráter: {a0, a1, c (centro), rr (radio de la ruta)}
var ciudad: Dictionary = {}           # recta larguísima para la ciudad amurallada: {a0}
const LARGO_CIUDAD := 1384.0
var gruta: Dictionary = {}            # otra recta larga para la montaña de la gruta de cristal: {a0}
const LARGO_GRUTA := 1010.0
var torre: Dictionary = {}            # y otra para la torre: {a0}
const TorreP := preload("res://scripts/Torre.gd")          # el recorrido de la torre viene hecho: ver pruebas/torre/planot.py
const RADIO_CRATER := 400.0           # la ruta va por la pared interior de un cráter de 1000 m


func _largo_torre() -> float:
	TorreP.plano()
	return TorreP.LARGO + TorreP.ANTES


## Recta larguísima (el circuito de neón se corre en llano y se dobla al dibujarlo)
func recta(largo: float) -> void:
	for i in int(largo / PASO):
		puntos.append(Vector2(0, i * PASO))
		dirs.append(Vector2(0, 1))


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
	var crater_en := rng.randf_range(1700.0, 4200.0) if rng.randf() < 0.7 else -1.0
	# los biomas de una pieza (ciudad, gruta y torre) van cada uno en su recta: uno nada más salir o tras el primer bioma,
	# y en algunas carreras otro distinto más adelante
	var az := posmod(semilla * 7919 + 13, 100)
	var tarde := rng.randf_range(850.0, 1100.0)
	var cuales := ["torre", "gruta", "ciudad"]
	var primero: String = cuales[0 if az % 10 < 4 else (1 if az % 10 < 7 else 2)]
	var enteros: Array = []          # [nombre, a partir de qué metro]
	if az < 80:
		enteros.append([primero, 0.0 if az < 48 else tarde])
	if az < 30:
		enteros.append([cuales[(cuales.find(primero) + 1 + az % 2) % 3], 2300.0])
	if OS.get_environment("PYC_ZONA1") != "":   # TODO-TESTEO
		enteros = [[{"19": "ciudad", "6": "gruta", "20": "torre"}[OS.get_environment("PYC_ZONA1")], 0.0]] if OS.get_environment("PYC_ZONA1") in ["19", "6", "20"] else []
	while total < LARGO:
		if not enteros.is_empty() and total >= float(enteros[0][1]):
			var cual: String = (enteros.pop_front() as Array)[0]
			var lar: float = {"ciudad": LARGO_CIUDAD, "gruta": LARGO_GRUTA, "torre": _largo_torre()}[cual]
			set(cual, {"a0": total + 24.0})
			if cual == "torre":
				plan.append([24.0 + 6.0 + TorreP.ANTES, 0.0])
				plan.append([lar - TorreP.ANTES, 0.0, "torre"])
				plan.append([60.0, 0.0])
				total += lar + 90.0
				continue
			plan.append([lar + 60.0, 0.0])
			total += lar + 60.0
			continue
		if crater_en > 0.0 and total >= crater_en:
			# el cráter: una curva de 115° con radio 400 m por dentro de su pared
			crater_en = -1.0
			var desvio_c := wrapf(rumbo - rumbo0, -PI, PI)
			var signo_c := -signf(desvio_c) if absf(desvio_c) > deg_to_rad(10.0) else (1.0 if rng.randf() < 0.5 else -1.0)
			var ang_c := deg_to_rad(115.0)
			plan.append([200.0, 0.0])
			plan.append([RADIO_CRATER * ang_c, signo_c * ang_c, true])
			plan.append([260.0, 0.0])
			rumbo += signo_c * ang_c
			total += 460.0 + RADIO_CRATER * ang_c
			continue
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
	var i_crater := -1
	var n_crater := 0
	for tramo in plan:
		var largo: float = tramo[0]
		var giro: float = tramo[1]
		if tramo.size() > 2 and tramo[2] is String:
			# la torre: sus puntos ya están calculados (da vueltas, sube y sale recta otra vez)
			torre["a0"] = avance - TorreP.ANTES
			var pr := TorreP.planta_ruta
			var dv := Vector2(sin(rumbo), cos(rumbo))
			var iz := Vector2(dv.y, -dv.x)
			var p0 := p
			for k in pr.size() / 2:
				if puntos.size() >= n:
					break
				p = p0 + iz * pr[k * 2].x + dv * pr[k * 2].y
				puntos.append(p)
				dirs.append(iz * pr[k * 2 + 1].x + dv * pr[k * 2 + 1].y)
				avance += PASO
			p += dv * PASO
			continue
		if tramo.size() > 2:
			i_crater = puntos.size()
			n_crater = maxi(1, int(largo / PASO))
			crater = {"a0": avance, "a1": avance + largo, "rr": RADIO_CRATER}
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
	if i_crater >= 0 and i_crater + n_crater < puntos.size():
		# centro del cráter: circuncentro de tres puntos del arco
		var p1 := puntos[i_crater]
		var p2 := puntos[i_crater + n_crater / 2]
		var p3 := puntos[i_crater + n_crater - 1]
		var d := 2.0 * (p1.x * (p2.y - p3.y) + p2.x * (p3.y - p1.y) + p3.x * (p1.y - p2.y))
		if absf(d) > 0.001:
			var ux := ((p1.length_squared()) * (p2.y - p3.y) + (p2.length_squared()) * (p3.y - p1.y) + (p3.length_squared()) * (p1.y - p2.y)) / d
			var uy := ((p1.length_squared()) * (p3.x - p2.x) + (p2.length_squared()) * (p1.x - p3.x) + (p3.length_squared()) * (p2.x - p1.x)) / d
			crater["c"] = Vector2(ux, uy)
		else:
			crater = {}
	else:
		crater = {}
	_llenar_rejilla(puntos.size())


func _llenar_rejilla(n: int) -> void:
	for i in n:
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
	if _rejilla.is_empty():          # la recta del circuito
		return Vector3(z, x, indice(z))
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
	if lazo > 0 and mejor >= 0 and pista >= 0:
		# la rejilla solo conoce la primera vuelta: a la que lleva el coche (puede salir negativo detrás de la salida)
		mejor -= roundi(float(mejor - pista) / lazo) * lazo
		if mejor < 0:
			var tn := dirs[mejor + lazo]
			var rn := q - puntos[mejor + lazo]
			return Vector3(mejor * PASO + rn.dot(tn), rn.dot(Vector2(tn.y, -tn.x)), 0)
	if mejor < 0:
		# lejos de todo: busca a lo bruto (pasa muy poco)
		for i in range(0, lazo if lazo > 0 else puntos.size(), 4):
			var d3 := q.distance_squared_to(puntos[i])
			if d3 < dmin:
				dmin = d3
				mejor = i
		if lazo > 0 and pista >= 0:
			mejor = maxi(0, mejor - roundi(float(mejor - pista) / lazo) * lazo)
	var t := dirs[mejor]
	var rel := q - puntos[mejor]
	var izq := Vector2(t.y, -t.x)          # eje +X local cuando se mira hacia t
	return Vector3(mejor * PASO + rel.dot(t), rel.dot(izq), mejor)


func indice(avance: float) -> int:
	return clampi(int(avance / PASO), 0, puntos.size() - 1)


## Punto del mundo (x, z) a "avance" metros y "lateral" metros a la izquierda
func punto(avance: float, lateral := 0.0) -> Vector2:
	if lazo > 0 and avance < 0.0:
		var k := int(floorf(avance / PASO))
		var tk := dirs[k + lazo]
		return puntos[k + lazo] + tk * (avance - k * PASO) + Vector2(tk.y, -tk.x) * lateral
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
