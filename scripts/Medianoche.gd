extends Node3D
## La autopista de medianoche: un nudo de losas de hormigón a oscuras que sube, baja, se cruza consigo mismo y pasa por debajo de un caserón.
## Casas de pueblo que no han parado de crecer, luz de linterna y nada más allá. Hay cinco desvíos; uno de ellos está roto por la mitad.
## El trazado sale de pruebas/medianoche/trazado.py, la obra y la luz cocida de plano.py y las texturas de pincel.py. +z es hacia delante y +x, la izquierda.

const es_momia := true          # se corre por carretera
const es_marea := false
const es_recta := false
const es_autopista := true
const es_dakar := false
const Son := preload("res://scripts/Audio.gd")
const ZONAS := [[-9999.0, "LA CALLE", "LA CALLE"], [120.0, "LA RAMPA", "LA RAMPA"], [280.0, "EL NUDO", "EL NUDO"], [1000.0, "LAS LOSAS", "LAS LOSAS"], [1530.0, "EL CASERÓN", "EL CASERÓN"], [1850.0, "EL CARACOL", "EL CARACOL"], [2330.0, "LA MONTAÑA RUSA", "MONTAÑA R."], [2720.0, "EL BARRIO", "EL BARRIO"], [3200.0, "LA ÚLTIMA SUBIDA", "LA SUBIDA"]]
const DESVIOS := {"hoyo": ["EL HOYO", "EL HOYO"], "roto": ["EL TRAMO ROTO: ¡A FONDO!", "TRAMO ROTO"], "ronda": ["LA RONDA", "LA RONDA"], "cornisa": ["LA CORNISA", "CORNISA"], "puente": ["POR ENCIMA DEL BARRIO", "EL PUENTE"]}
const G := 2.0          # lado de las casillas del suelo

var fin := -1.0
var t := 0.0
var carrera
var s := {}
var _rutas: Array = []
var _x0 := 0.0
var _z0 := 0.0
var _nx := 0
var _nz := 0
var _ini := PackedInt32Array()
var _sue := PackedFloat32Array()          # por entrada: y, dy/dx, dy/dz, metros a la orilla y hacia dónde crece
var _sup := PackedFloat32Array([500.0])
var _boca := 1.0e9
var _meta := 3800.0
var _acabado := false
var _baja := false
var _desde := float(OS.get_environment("PYC_DESDE")) if OS.get_environment("PYC_DESDE") != "" else -1.0

var _dist := PackedFloat32Array()
var _ru := PackedInt32Array()
var _plan := PackedInt32Array()
var _zona := PackedInt32Array()
var _por_atajo := PackedInt32Array()
var _av_ant := PackedFloat32Array()
var _av_t := PackedFloat32Array()
var _brio := PackedFloat32Array()
var _cae_t := PackedFloat32Array()
var _firme := PackedFloat32Array()          # último metro en el que pisaba calzada de la suya, y por qué ruta iba
var _firme_r := PackedInt32Array()
var _paso_m := 20.0
var _av_ult := -INF
var _traf: Array = []          # {s, l, v, tipo, col, golpe, vel, p, giro}

var _mats := {}
var _n_traf: Array = []


func _init() -> void:
	var r := load("res://modelos/medianoche.res") as Resource
	var g: Dictionary = r.get_meta("grid")
	_x0 = float(g["x0"])
	_z0 = float(g["z0"])
	_nx = int(g["nx"])
	_nz = int(g["nz"])
	_ini = r.get_meta("ini")
	_sue = r.get_meta("sue")
	_rutas = r.get_meta("rutas")
	s = r.get_meta("s")
	_meta = float(s["meta"])


# ------------------------------------------------------------------ alturas y orillas

## La calzada que hay debajo de este punto (o a sus pies): la más alta que no quede por encima. −0,09 es el descampado
func altura(x: float, z: float, y := NAN) -> float:
	var i := int((x - _x0) * 0.5)
	var j := int((z - _z0) * 0.5)
	var h := -0.09
	if i < 0 or j < 0 or i >= _nx or j >= _nz:
		return h
	var k := j * _nx + i
	var a := _ini[k]
	var b := _ini[k + 1]
	if a == b:
		return h
	var dx := x - _x0 - i * G - 1.0
	var dz := z - _z0 - j * G - 1.0
	var tope := 1.0e9 if is_nan(y) else y + 1.5
	while a < b:
		var e := a * 6
		if _sue[e + 3] + _sue[e + 4] * dx + _sue[e + 5] * dz > -0.35:
			var q := _sue[e] + _sue[e + 1] * dx + _sue[e + 2] * dz
			if q > h and q < tope:
				h = q
		a += 1
	return h


## Lo que falta hasta la orilla de la calzada que haya a esta altura, y hacia dónde queda el centro. x = INF si no hay ninguna
func _orilla(x: float, z: float, y: float, alto := 1.9) -> Vector3:
	var i := int((x - _x0) * 0.5)
	var j := int((z - _z0) * 0.5)
	if i < 0 or j < 0 or i >= _nx or j >= _nz:
		return Vector3(INF, 0, 0)
	var k := j * _nx + i
	var dx := x - _x0 - i * G - 1.0
	var dz := z - _z0 - j * G - 1.0
	var r := Vector3(INF, 0, 0)
	for a in range(_ini[k], _ini[k + 1]):
		var e := a * 6
		var q := y - _sue[e] - _sue[e + 1] * dx - _sue[e + 2] * dz
		if q > -1.9 and q < alto:
			var d := _sue[e + 3] + _sue[e + 4] * dx + _sue[e + 5] * dz
			if r.x == INF or d > r.x:
				r = Vector3(d, _sue[e + 4], _sue[e + 5])
	return r


## La panza de la losa que haya encima (INF si se ve el cielo, que es negro)
func _techo(x: float, z: float, y: float) -> float:
	var i := int((x - _x0) * 0.5)
	var j := int((z - _z0) * 0.5)
	var r := INF
	if i < 0 or j < 0 or i >= _nx or j >= _nz:
		return r
	var k := j * _nx + i
	for a in range(_ini[k], _ini[k + 1]):
		if _sue[a * 6] - 1.7 > y + 0.4:
			r = minf(r, _sue[a * 6] - 1.75)
	return r


func pared(x: float, z: float) -> float:          # sin saber a qué altura: la calzada que más sitio tenga
	var i := int((x - _x0) * 0.5)
	var j := int((z - _z0) * 0.5)
	if i < 0 or j < 0 or i >= _nx or j >= _nz:
		return -9.0
	var k := j * _nx + i
	var r := -9.0
	for a in range(_ini[k], _ini[k + 1]):
		r = maxf(r, _sue[a * 6 + 3])
	return r


func _bil(_m: PackedFloat32Array, _x: float, _z: float) -> float:
	return 500.0


func muestra(x: float, z: float, y := NAN) -> Vector4:
	var h := altura(x, z, y)
	return Vector4(h, 0.0, 2.5, 0.03) if h > -0.05 else Vector4(h, 0.12, 1.7, 0.14)


func trazar(ru: Ruta) -> void:
	var p: PackedVector3Array = _rutas[0]["pts"]
	var n := p.size()
	for i in n:
		ru.puntos.append(Vector2(p[i].x, p[i].y))
	for i in n:
		ru.dirs.append((ru.puntos[mini(i + 1, n - 1)] - ru.puntos[maxi(i - 1, 0)]).normalized())
	ru._llenar_rejilla(n)


## Metros recorridos por una ruta para un avance de carrera (en los desvíos corre más o menos deprisa)
func _metros(k: int, av: float) -> float:
	var r: Dictionary = _rutas[k]
	if k == 0:
		return av
	return (av - float(r["av0"])) / (float(r["av1"]) - float(r["av0"])) * ((r["pts"] as PackedVector3Array).size() - 1) * 5.0


func _por(k: int, m: float, lado: float) -> Vector3:          # punto a m metros del principio de la ruta k
	var p: PackedVector3Array = _rutas[k]["pts"]
	var u := m / 5.0
	var i := clampi(int(floorf(u)), 0, p.size() - 2)
	var a := Vector2(p[i].x, p[i].y)
	var b := Vector2(p[i + 1].x, p[i + 1].y)
	var q := (b - a).normalized()
	var o := a + (b - a) * (u - i) + Vector2(q.y, -q.x) * lado
	return Vector3(o.x, altura(o.x, o.y, _y_por(k, m) + 0.4), o.y)


func _y_por(k: int, m: float) -> float:
	var p: PackedVector3Array = _rutas[k]["pts"]
	var u := clampf(m / 5.0, 0.0, p.size() - 1.001)
	var i := int(u)
	return lerpf(p[i].z, p[i + 1].z, u - i)


func _rumbo(k: int, m: float) -> float:
	var p: PackedVector3Array = _rutas[k]["pts"]
	var i := clampi(int(m / 5.0), 0, p.size() - 2)
	return atan2(p[i + 1].x - p[i].x, p[i + 1].y - p[i].y)


func _largo(k: int) -> float:
	return ((_rutas[k]["pts"] as PackedVector3Array).size() - 1) * 5.0


## En la salida las filas de seis no caben: van de tres en tres
func punto(av: float, lado: float) -> Vector3:
	if av < -2.0:
		var c := clampi(roundi(lado / 4.9 + 2.5), 0, 5)
		var x := ((c % 3) - 1) * 4.3 + clampf(lado - (c - 2.5) * 4.9, -1.6, 1.6) * 0.3
		return Vector3(x, 0.0, av - (5.2 if c > 2 else 0.0))
	return _por(0, av, lado)


func rumbo_de(av: float) -> float:
	return 0.0 if av < 0.0 else _rumbo(0, av)


func ancho(_av: float) -> float:
	return 7.0


func cabe(x: float, z: float) -> bool:
	return pared(x, z) > 2.0


func meta() -> float:
	return _meta


func nota(c: CocheSim) -> float:
	return 1.0e6 - c.llegada if c.llegada >= 0.0 else c.progreso


# ------------------------------------------------------------------ los coches

func empieza(c_) -> void:
	carrera = c_
	var n: int = carrera.coches.size()
	for a in [_dist, _av_ant, _av_t, _brio, _cae_t, _firme, _ru, _plan, _zona, _por_atajo, _firme_r]:
		a.resize(n)
	_zona.fill(-1)
	for i in n:
		_brio[i] = 0.82 + 0.23 * float(absi(hash([carrera.semilla_carrera, i, "brio"])) % 1000) / 1000.0
	# por la derecha los que van y por la izquierda los que vienen, todos con las luces puestas y nadie dentro
	var rn := RandomNumberGenerator.new()
	rn.seed = hash([carrera.semilla_carrera, "medianoche"])
	var m := 380.0
	while m < _meta - 260.0:
		var va := rn.randf() < 0.45
		_traf.append({"s": m, "l": (-3.5 if va else 3.5) + rn.randf_range(-0.5, 0.5), "v": rn.randf_range(9.0, 13.0) * (1.0 if va else -1.0), "tipo": ["ranchera", "utilitario", "furgo", "utilitario"][rn.randi() % 4], "col": rn.randi(), "golpe": -1.0, "vel": Vector3.ZERO, "p": Vector3.ZERO})
		m += rn.randf_range(150.0, 290.0)


## Por dónde va: primero cerca de por donde iba; si se aparta, se mira en los desvíos que pasan por aquí
func proyecta(c: CocheSim) -> Vector3:
	var i := c.id
	if c.pos.z < 0.0 and absf(c.pos.x) < 12.0 and c.pos.y < 6.0 and c.avance < 40.0:
		_dist[i] = 0.0
		_ru[i] = 0
		return Vector3(c.pos.z, c.pos.x, 0)
	var q := Vector2(c.pos.x, c.pos.z)
	var k := _ru[i]
	var r := _busca(k, q, c.pos.y, _metros(k, c.avance), 9)
	var an := float(_rutas[k]["an"])
	if r.y > (an + 0.5) * (an + 0.5) and (r.y > 700.0 or randi() % 3 == 0):
		for j in _rutas.size():
			var o: Dictionary = _rutas[j]
			if j == k or c.avance < float(o["av0"]) - 25.0 or c.avance > float(o["av1"]) + 25.0:
				continue
			var e := _busca(j, q, c.pos.y, _metros(j, c.avance), 26)
			if sqrt(e.y) < sqrt(r.y) - 1.5:
				r = e
				k = j
	_ru[i] = k
	_por_atajo[i] = int(k > 0)
	_dist[i] = sqrt(r.y)
	var p: PackedVector3Array = _rutas[k]["pts"]
	var m := clampi(int(r.x), 0, p.size() - 2)
	var a := Vector2(p[m].x, p[m].y)
	var tn := (Vector2(p[m + 1].x, p[m + 1].y) - a).normalized()
	var w := q - a
	var me := m * 5.0 + w.dot(tn)
	var av := me
	if k > 0:
		var ru: Dictionary = _rutas[k]
		av = float(ru["av0"]) + me / _largo(k) * (float(ru["av1"]) - float(ru["av0"]))
		if me > _largo(k) - 4.0 or me < -4.0:          # acabado el desvío, otra vez por la principal
			_ru[i] = 0
	return Vector3(av, w.dot(Vector2(tn.y, -tn.x)), int(clampf(av, 0.0, 99999.0) / 5.0))


func _busca(k: int, q: Vector2, y: float, m: float, radio: int) -> Vector2:          # (índice, distancia²)
	var p: PackedVector3Array = _rutas[k]["pts"]
	var i0 := clampi(int(m / 5.0), 0, p.size() - 1)
	var dm := INF
	var mejor := i0
	for i in range(maxi(0, i0 - radio), mini(p.size(), i0 + radio + 1)):
		var a := p[i]
		var dy := maxf(0.0, absf(y - a.z) - 6.0)
		var e := (q.x - a.x) * (q.x - a.x) + (q.y - a.y) * (q.y - a.y) + dy * dy * 2.0
		if e < dm:
			dm = e
			mejor = i
	return Vector2(mejor, dm)


func paso(dt: float) -> void:
	t = carrera.tiempo
	var corre: bool = carrera.estado == "corriendo"
	var lejos := -INF
	for c: CocheSim in carrera.jugadores_coches:
		if c.llegada < 0.0:
			lejos = maxf(lejos, c.avance)
	if lejos > -INF:
		if absf(lejos - _av_ult) < 6.0:
			_paso_m = lerpf(_paso_m, maxf(0.0, lejos - _av_ult) / dt, 1.0 - exp(-0.35 * dt))
		_av_ult = lejos
	for c: CocheSim in carrera.coches:
		if not c.remoto and not bool(c.st.get("autopista", false)):          # el asfalto agarra: que no vuelque a la primera
			c.st["autopista"] = true
			c.st["umbral_vuelco"] = maxf(40.0, float(c.st["umbral_vuelco"]) * 2.6)
		_coche(c, dt, corre, lejos)
	if corre:
		_choca_trafico()
	if corre and _desde >= 0.0:          # TODO-TESTEO: PYC_DESDE=metro empieza ahí
		for c: CocheSim in carrera.jugadores_coches:
			_firme[c.id] = _desde
			_firme_r[c.id] = 0
			_al_camino(c, 20.0)
		_desde = -1.0
	carrera._frena_en_meta(dt)
	if corre and not _acabado and carrera.rol != "cliente" and not carrera.demo:
		if carrera.jugadores_coches.all(func(c): return c.llegada >= 0.0) and not carrera.jugadores_coches.is_empty():
			_acabado = true
			carrera._fin_t = 6.0


func _coche(c: CocheSim, dt: float, corre: bool, lejos: float) -> void:
	var i := c.id
	if c.es_jugador and corre:
		_letrero(c)
	if corre and c.llegada < 0.0 and c.avance >= _meta and _ru[i] == 0:
		carrera._llega(c)
		if c.es_jugador:
			c.avisar("¡ÚLTIMA SALIDA!  %dº" % carrera._llegados, 4.0)
	if c.remoto or c.rebobina_t > 0.0 or c.golf != null and c.golf.fase != "libre":
		return
	if not c.atraviesa():
		_pretiles(c)
	if not c.en_suelo:
		var sube := c.pos.y - _y_por(_ru[i], _metros(_ru[i], c.avance))
		var h: Array = _rutas[_ru[i]].get("roto", [])
		if sube > 0.8 and sube < 14.0 and _dist[i] < 12.0 and (h.is_empty() or absf(_metros(_ru[i], c.avance) - float(h[0]) - 6.0) > 24.0):          # se vuela, pero lo justo: el nudo no perdona
			c.vel.y -= (6.0 + 2.2 * minf(sube, 8.0)) * smoothstep(0.8, 2.4, sube) * dt
		var te := _techo(c.pos.x, c.pos.z, c.pos.y)
		var tope := te - 0.4 - minf(c.alto_total, 4.4) - c.elev
		if c.pos.y > tope and tope > altura(c.pos.x, c.pos.z, c.pos.y) + 0.2:
			c.pos.y = tope
			c.vel.y = minf(c.vel.y, 0.0)
		if c.base.y.y > 0.0 and c.vel.y < 4.0 and _dist[i] < 9.0:          # en los toboganes se cae con las ruedas hacia donde va la calzada
			var k := _ru[i]
			var m := _metros(k, c.avance)
			var cu := (_y_por(k, m + 5.0) - _y_por(k, m - 1.0)) / 6.0
			var ez := Vector3(sin(c.yaw), cu * cos(wrapf(c.yaw - _rumbo(k, m), -PI, PI)), cos(c.yaw)).normalized()
			var ex := Vector3.UP.cross(ez).normalized()
			c.base = c.base.orthonormalized().slerp(Basis(ex, ez.cross(ex), ez), minf(1.0, dt * 2.6))
			c.giro_aire *= exp(-2.4 * dt)
	if c.llegada >= 0.0:          # pasada la meta se van parando, cada uno donde le toca, antes de que se acabe la losa
		var tope := maxf(0.0, (_meta + 60.0 + float((i * 37) % 110) - c.avance) * 0.55)
		if c.vf > tope:
			c.vel *= maxf(0.0, tope / c.vf) if tope > 0.5 else exp(-6.0 * dt)
	if not corre or c.llegada >= 0.0:
		return
	if not c.es_jugador:
		_aprieta(c, dt, lejos)
	if c.en_suelo and c.gas > 0.5 and c.motor_on and c.base.z.y > 0.02 and c.vf > -2.0 and c.vf < 24.0:          # las rampas no ahogan a los motores flojos
		c.vel += c.base.z * (9.8 * 0.92 * minf(c.base.z.y, 0.45) + 1.4) * dt
	if c.es_jugador and c.en_suelo and c.gas > 0.5 and c.motor_on and c.volcado_t <= 0.0 and c.vf > -1.0 and c.vf < 22.0:          # y con el primer cacharro también se sube
		c.vel += c.base.z * 5.0 * c.gas * clampf((22.0 - c.vf) * 0.4, 0.0, 1.0) * dt
	# en la calzada, o cayendo al descampado
	var su := altura(c.pos.x, c.pos.z, c.pos.y)
	var abajo := su < -0.05 or _dist[i] > 14.0
	if not abajo:
		_cae_t[i] = 0.0
		if c.en_suelo and _dist[i] < 8.0:
			_firme[i] = c.avance
			_firme_r[i] = _ru[i]
	elif c.pos.y - su < 1.6 or c.pos.y < _y_por(_ru[i], _metros(_ru[i], c.avance)) - 5.0:
		_cae_t[i] += dt
		if _cae_t[i] > 0.7:
			_al_camino(c, 12.0)
			if c.es_jugador:
				c.avisar("¡DE VUELTA A LA AUTOPISTA!", 1.4)
			return
	if c.gas > 0.5 and c.motor_on and absf(c.vf) < 1.4 and c.volcado_t <= 0.0 and c.parado_t <= 0.0 and c.hielo_t <= 0.0 and c.rezo_t <= 0.0 and t > 5.0:
		c.varado_t += dt
		if c.varado_t > 2.4:
			_al_camino(c, 9.0)
			if c.es_jugador:
				c.avisar("¡LA GRÚA TE SACA!", 1.4)
	else:
		c.varado_t = maxf(0.0, c.varado_t - dt * 2.0)
	if absf(c.avance - _av_ant[i]) > 5.0 or c.volcado_t > 0.0 or c.gas < 0.2:
		_av_ant[i] = c.avance
		_av_t[i] = t
	elif t - _av_t[i] > 4.0:
		_av_t[i] = t
		_al_camino(c, 9.0)


func _letrero(c: CocheSim) -> void:
	var i := c.id
	var z := 0
	if _ru[i] > 0:
		z = 100 + _ru[i]
	else:
		for k in ZONAS.size():
			if c.avance > float(ZONAS[k][0]):
				z = k
	if z != _zona[i] and (z >= 100 or z > (_zona[i] if _zona[i] < 100 else -1)):
		if z < 100 or _dist[i] < 7.0 and _metros(_ru[i], c.avance) > 34.0:
			_zona[i] = z
			if not c.remoto and (t > 1.0 or z >= 100):
				c.avisar(DESVIOS[_rutas[z - 100]["nom"]][0] if z >= 100 else ZONAS[z][1], 1.8)


## Los rivales van al paso de los jugadores, cada uno con su brío: ni se escapan ni se quedan en la oscuridad
func _aprieta(c: CocheSim, dt: float, lejos: float) -> void:
	if c.volcado_t > 0.0 or not c.en_suelo or c.gas < 0.3 or lejos == -INF:
		return
	var d := c.avance - lejos
	var v := clampf(_paso_m, 17.0, 46.0) * _brio[c.id] * smoothstep(0.5, 4.0, t) * lerpf(1.15, 0.86, clampf((d + 160.0) / 320.0, 0.0, 1.0))
	v = minf(v, float(c.get_meta("tope_curva", 999.0)) * 0.95)
	if absf(wrapf(c.ia_yaw - c.yaw, -PI, PI)) < 0.5 and c.vf < v:
		c.vel += c.base.z * minf(9.0 * dt, v - c.vf)


func _suelta(c: CocheSim, v: float) -> void:
	c.ia_yaw = c.yaw
	c.yaw_rate = 0.0
	c.base = Basis(Vector3.UP, c.yaw)
	c.vel = c.base.z * v
	c.vf = v
	c.normal_suelo = Vector3.UP
	c.volcado_t = 0.0
	c.varado_t = 0.0
	c.en_suelo = false
	if c.rem != null:
		for q in c.rem.todos():
			q._listo = false


func _grua(c: CocheSim) -> void:
	_al_camino(c, 0.0)


func _al_camino(c: CocheSim, v: float) -> void:
	var i := c.id
	var k := _firme_r[i]
	var m := clampf(_metros(k, _firme[i]), 0.0, _largo(k) - 10.0)
	if _rutas[k].has("roto"):          # no se le deja otra vez al borde del hueco
		var h: Array = _rutas[k]["roto"]
		if m > float(h[0]) - 70.0 and m < float(h[1]) + 3.0:
			m = float(h[1]) + 7.0
	_ru[i] = k
	_dist[i] = 0.0
	_cae_t[i] = 0.0
	c.pos = _por(k, m, 0.0) + Vector3(0, 1.1, 0)
	c.yaw = _rumbo(k, m)
	c.avance = m if k == 0 else float(_rutas[k]["av0"]) + m / _largo(k) * (float(_rutas[k]["av1"]) - float(_rutas[k]["av0"]))
	_firme[i] = c.avance
	_suelta(c, v)


## Dos bolas, una en cada punta del coche, contra los pretiles. Por encima de ellos se pasa volando
func _pretiles(c: CocheSim) -> void:
	var r := c.radio_c * 0.85 + 0.1
	for q in 2:
		var k := c.semi * (0.75 if q == 0 else -0.75)
		var x := c.pos.x + c.base.z.x * k
		var z := c.pos.z + c.base.z.z * k
		var y := c.pos.y + c.base.z.y * k
		var o := _orilla(x, z, y, 1.9 if c.es_jugador else 5.5)          # a los rivales no se les deja salir volando
		if o.x == INF or o.x >= r or o.x < -1.3:
			continue
		if y + c.elev - altura(x + o.y * 1.5, z + o.z * 1.5, y) > 1.15 and c.es_jugador:
			continue
		_rebota(c, Vector3(o.y, 0, o.z).normalized(), minf(r - o.x, 2.4), Vector3(x, y + 0.6, z))


func _rebota(c: CocheSim, n: Vector3, mete: float, donde: Vector3) -> void:
	c.pos.x += n.x * mete
	c.pos.z += n.z * mete
	var vn := c.vel.x * n.x + c.vel.z * n.z
	if vn >= 0.0:
		return
	var f := -vn
	var roza := 1.0 - minf(0.10, 0.003 + f * 0.005)
	c.vel.x = (c.vel.x - n.x * vn * 1.12) * roza
	c.vel.z = (c.vel.z - n.z * vn * 1.12) * roza
	var tg := Vector3(-n.z, 0, n.x)
	var de := tg.x * sin(c.yaw) + tg.z * cos(c.yaw)
	if not c.es_jugador or absf(de) < 0.45:          # de frente contra el pretil: se sale hacia donde sigue la calzada
		var ru := _rumbo(_ru[c.id], _metros(_ru[c.id], c.avance)) if c.es_jugador else c.ia_yaw
		de = tg.x * sin(ru) + tg.z * cos(ru)
	if de < 0.0:
		tg = -tg
	c.yaw = lerp_angle(c.yaw, atan2(tg.x + n.x * 0.16, tg.z + n.z * 0.16), minf(0.5, (0.05 if c.es_jugador else 0.12) + f * 0.012))
	if f > 10.0:
		c.danar((f - 10.0) * 0.018, -n, 0.2)
		c.golpe = maxf(c.golpe, clampf(f / 24.0, 0.2, 1.0))
		c.golpe_dir = -n
	if f > 2.0 and carrera._t_chispa <= 0.0 and carrera._cerca_camara(c.pos, 55.0):
		carrera._t_chispa = 0.07
		carrera._echar_chispas(donde - n * 0.4)


# ------------------------------------------------------------------ los que pasan por allí

func _sitio(o: Dictionary) -> float:
	return float(o["s"]) + float(o["v"]) * t


func _choca_trafico() -> void:
	for o: Dictionary in _traf:
		if float(o["golpe"]) >= 0.0:
			continue
		var m := _sitio(o)
		if m < 150.0 or m > _meta + 60.0:
			continue
		for c: CocheSim in carrera.coches:
			if absf(c.avance - m) > 14.0 or _ru[c.id] != 0:
				continue
			var p := _por(0, m, float(o["l"]))
			var w := c.pos - p
			var u := _rumbo(0, m)
			var a := w.x * sin(u) + w.z * cos(u)
			var b := w.x * cos(u) - w.z * sin(u)
			if absf(a) < 2.1 + c.semi + absf(c.vf) * 0.008 and absf(b) < 0.9 + c.radio_c * 0.8 and absf(w.y) < 2.2 and absf(c.vf) > 3.0:
				o["golpe"] = t
				o["p"] = p
				o["giro"] = u + (0.0 if float(o["v"]) > 0.0 else PI)
				var ade := Vector3(sin(u), 0, cos(u))
				o["vel"] = ade * c.vf * 0.55 + Vector3(cos(u), 0, -sin(u)) * -signf(b + 0.01) * 7.0 + Vector3(0, 8.0 + minf(8.0, absf(c.vf) * 0.10), 0)
				if not c.remoto and not c.atraviesa():
					var k := 0.84 if float(o["v"]) > 0.0 else 0.70
					c.vel.x *= k
					c.vel.z *= k
					c.danar(0.05, Vector3(0, 0, 1), 0.2)
					c.golpe = maxf(c.golpe, 0.7)
				if carrera._cerca_camara(p, 140.0):
					Son.en("golpe3", p, 1.0, randf_range(0.8, 1.0))
					carrera._saltar_trozos(p + Vector3(0, 1.0, 0), ade * c.vf * 0.5 + Vector3(0, 7.0, 0), 14, Color(0.5, 0.52, 0.56))
				break


# ------------------------------------------------------------------ rivales

func ia(c: CocheSim, azar: float) -> void:
	var i := c.id
	var v := maxf(0.0, c.vf)
	var mira := 9.0 + v * 0.62
	var k := _ru[i]
	var m := _metros(k, c.avance) + mira
	if c.avance < -1.0:
		c.ia_yaw = atan2(clampf(c.pos.x, -4.4, 4.4) - c.pos.x, 14.0)
		c.set_meta("tope_curva", 999.0)
		return
	if k > 0 and m > _largo(k):          # se acaba el desvío: sigue por la principal
		m = float(_rutas[k]["av1"]) + m - _largo(k)
		k = 0
	if k == 0:
		for j in range(1, _rutas.size()):
			var a0 := float(_rutas[j]["av0"])
			if m < a0 - 6.0 or c.avance > a0 + 34.0:
				continue
			if _plan[i] / 10 != int(a0):          # nuevo cruce: cada uno tira por donde le parece, pero al roto solo va el que va lanzado
				var si := absi(hash([i, j, carrera.semilla_carrera])) % 100 < 38
				if _rutas[j].has("roto") and v < 27.0:
					si = false
				_plan[i] = int(a0) * 10 + int(si)
			if _plan[i] % 10 == 1:
				m = maxf(0.0, m - a0)
				k = j
				break
	var w := float(_rutas[k]["an"]) - 1.9
	var l := clampf(c.ia_carril / 42.0, -1.0, 1.0) * w * 0.8
	if k == 0:
		for o: Dictionary in _traf:          # nadie quiere comerse a un fantasma de frente
			if float(o["golpe"]) >= 0.0:
				continue
			var d := _sitio(o) - c.avance
			if d > -3.0 and d < 24.0 + (v - float(o["v"])) * 1.3 and absf(float(o["l"]) - l) < 3.2:
				l = float(o["l"]) + (-4.6 if float(o["l"]) > 0.0 else 4.6)
	var p := _por(k, m, clampf(l, -w, w))
	c.ia_yaw = atan2(p.x - c.pos.x, p.z - c.pos.z) + azar * 0.3
	var pide := 999.0
	var cu: PackedFloat32Array = _rutas[_ru[i]]["curva"]
	var m0 := _metros(_ru[i], c.avance)
	for q in 4:
		var d := v * (0.3 + 0.5 * q)
		var kk := absf(cu[clampi(int((m0 + d) / 5.0), 0, cu.size() - 1)])
		if kk > 0.0006:
			pide = minf(pide, sqrt(19.0 * float(c.st["grip_duro"]) / kk + 2.0 * 8.0 * d * 0.8))
	c.set_meta("tope_curva", pide)


# ------------------------------------------------------------------ cámara

func corrige_camara(p: Vector3, coche: Vector3) -> Vector3:
	var te := _techo(p.x, p.z, coche.y + 1.0)
	if te < INF:
		p.y = minf(p.y, maxf(coche.y + 1.4, te - 0.6))
	var su := altura(p.x, p.z, maxf(p.y, coche.y) + 1.0)
	p.y = maxf(p.y, su + 0.9)
	var ca: Array = s["casona"]          # debajo del caserón no se sale por el techo ni por las paredes
	if Vector2(p.x - float(ca[0]), p.z - float(ca[1])).length() < 13.0:
		p.y = minf(p.y, float(ca[2]) + 6.6)
	return p


func camara_fin(c: CocheSim, cam: Camera3D) -> bool:
	if carrera.estado == "cuenta" and float(carrera.cuenta) > 0.9:          # la calle vacía y, al fondo, la rampa que se pierde en lo negro
		var u := clampf((3.0 - float(carrera.cuenta)) / 2.1, 0.0, 1.0)
		var de := Vector3(clampf(c.pos.x * 0.5, -4.0, 4.0) + 2.6 - u * 1.5, 1.3 + u * 1.7, c.pos.z - 8.5 + u * 0.6)
		cam.global_transform = Transform3D(Basis.looking_at(Vector3(0.0, 7.0 - u * 3.0, 120.0) - de), de)
		return true
	if c.llegada >= 0.0 and t - c.llegada > 1.0:          # se queda atrás y sube: el coche se va hacia la oscuridad
		var u := t - c.llegada - 1.0
		var k := _rumbo(0, _meta)
		var o := _por(0, _meta + 12.0, 0.0)
		var de := o + Vector3(cos(k), 0, -sin(k)) * (4.0 - u * 0.5) + Vector3(0, 3.0 + u * 1.3, 0)
		cam.global_transform = Transform3D(Basis.looking_at(c.pos + Vector3(0, 1.0, 0) - de), de)
		return true
	return false


# ------------------------------------------------------------------ dibujo: negro, lo que alcanza el flash y las cuatro luces que hay

## La luz de linterna sale de la cámara y se come a sí misma con la distancia. El tono cambia por barrios, como en las fotos viejas
const COMUN := "
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, %s;
uniform float reloj = 0.0;
uniform vec4 faro_p[4];
uniform vec4 faro_d[4];
uniform int faros = 0;
varying vec3 mun;
varying vec3 nor;
varying vec3 tono;
varying vec3 ojo;
vec3 barrio(vec3 p) {
	float a = 0.5 + 0.5 * sin(p.x * 0.0085 + 0.8) * cos(p.z * 0.0060 - 0.5);
	float b = smoothstep(150.0, 60.0, distance(p.xz, vec2(-150.0, 570.0)));
	vec3 c = mix(vec3(0.62, 0.86, 1.10), vec3(0.62, 1.02, 0.88), smoothstep(0.25, 0.80, a));
	return mix(c, vec3(0.86, 0.80, 1.16), b);
}
vec3 luz(vec3 n, vec3 cocida, float hueco, float brillo) {
	vec3 v = ojo - mun;
	float d = length(v);
	v /= max(d, 0.001);
	float nv = max(dot(n, v), 0.0);
	float f = (0.24 + 0.96 * nv) * (0.72 / (1.0 + d * d * 0.0016) + 0.36 / (1.0 + d * d * 0.00014)) * smoothstep(420.0, 160.0, d);
	f += brillo * pow(nv, 26.0) * 0.9 / (1.0 + d * d * 0.0011);
	vec3 l = tono * f * hueco * 1.32 + cocida * (2.0 + brillo);
	for (int i = 0; i < faros; i++) {
		vec3 w = mun - faro_p[i].xyz;
		float a = dot(w, faro_d[i].xyz);
		if (a > 0.0 && a < 95.0) {
			vec3 q = w - faro_d[i].xyz * a;
			float r = length(vec3(q.x, q.y * 1.5, q.z)) / (1.4 + a * 0.30);
			float nl = 0.25 + 0.75 * max(0.0, -dot(n, normalize(w)));
			l += vec3(1.0, 0.93, 0.80) * faro_p[i].w * smoothstep(1.0, 0.15, r) * nl * smoothstep(0.0, 5.0, a) / (1.0 + a * a * 0.0012);
		}
	}
	return l;
}
"

const VERTICE := "
void vertex() {
	mun = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nor = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	ojo = CAMERA_POSITION_WORLD;
	tono = barrio(mun);
}
"

const OBRA := "
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float brillo = 0.12;
uniform float viveza = 1.0;
void fragment() {
	vec3 c = texture(tex, UV).rgb * viveza;
	ALBEDO = c * luz(normalize(nor), COLOR.rgb, COLOR.a, brillo);
}
"

## Asfalto: lo mojado (la alfa) devuelve la luz
const CALZADA := "
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
void fragment() {
	vec4 x = texture(tex, UV);
	float m = 1.0 - x.a;
	vec3 l = luz(normalize(nor), COLOR.rgb, COLOR.a, 0.05 + m * 0.5);
	vec3 v = normalize(ojo - mun);
	float ras = pow(1.0 - max(dot(normalize(nor), v), 0.0), 4.0);
	ALBEDO = x.rgb * 1.55 * l + COLOR.rgb * ras * (0.10 + 0.95 * m) * 0.8;
}
"

## Ventanas y carpintería: la alfa de la textura es lo que alumbra desde dentro. Alguna se enciende cuando pasas
const CARPINTERIA := "
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying flat float cual;
void vertex() {
	mun = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nor = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	ojo = CAMERA_POSITION_WORLD;
	tono = barrio(mun);
	cual = UV2.x;
}
void fragment() {
	vec4 x = texture(tex, UV);
	vec3 c = x.rgb * luz(normalize(nor), COLOR.rgb, COLOR.a, 0.1);
	float e = 1.0;
	if (cual > 0.001 && cual < 1.5) {
		float d = distance(mun, ojo);
		e = cual < 0.55 ? 1.0 : smoothstep(74.0, 66.0, d + cual * 20.0);
		e *= 0.80 + 0.20 * step(0.15, fract(sin(floor(reloj * 9.0 + cual * 91.0)) * 43758.5)) ;
	}
	float a = x.a * e;
	ALBEDO = mix(c, x.rgb * mix(vec3(1.0), vec3(1.9, 1.6, 1.3), step(0.001, cual)) * (cual < 0.001 ? 2.2 : 1.35), a) * mix(vec3(1.0), vec3(0.16, 0.22, 0.30), x.a * (1.0 - e) * 0.85);
}
"

const HALO := "
uniform float gira = 0.0;
varying float al;
void vertex() {
	vec3 b = VERTEX;
	vec3 v = b - CAMERA_POSITION_WORLD;
	float d = length(v);
	vec3 x = normalize(cross(vec3(0.0, 1.0, 0.0), v));
	vec3 y = cross(normalize(v), x);
	float g = UV2.x * (1.0 + d * 0.012);
	VERTEX = b - normalize(v) * 0.6 + (x * (UV.x - 0.5) + y * (UV.y - 0.5)) * 2.0 * g;
	al = smoothstep(620.0, 260.0, d) * smoothstep(1.5, 6.0, d);
	mun = VERTEX;
}
void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	float r = length(q);
	float c = 0.9 * smoothstep(0.10, 0.02, r) + 0.34 * exp(-r * 6.5) + 0.16 * exp(-abs(q.y) * 30.0) * exp(-abs(q.x) * 3.0);
	ALBEDO = mix(COLOR.rgb, vec3(1.0), smoothstep(0.5, 0.9, c));
	ALPHA = clamp(c * smoothstep(1.0, 0.75, r), 0.0, 1.0) * al;
}
"

const TEX := {"asfalto": "asfalto", "hormigon": "hormigon", "tabla": "tabla", "teja": "teja", "tierra": "tierra", "hierba": "hierba", "carpinteria": "carpinteria", "carteles": "carteles"}


func _mat(nom: String) -> ShaderMaterial:
	if _mats.has(nom):
		return _mats[nom]
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	var modo := "cull_back"
	var cod := VERTICE + OBRA
	match nom:
		"asfalto":
			cod = VERTICE + CALZADA
		"carpinteria":
			cod = CARPINTERIA
		"halo":
			cod = HALO
			modo = "cull_disabled, blend_add, depth_draw_never"
	sh.code = COMUN % modo + cod
	if Datos.compatible:
		sh.code = sh.code.replace("filter_linear_mipmap_anisotropic", "filter_linear_mipmap")
	m.shader = sh
	if TEX.has(nom):
		m.set_shader_parameter("tex", Datos.tex("res://texturas/me_%s.png" % TEX[nom]) if nom != "hierba" else Datos.tex("res://texturas/me_tierra.png"))
	match nom:
		"hormigon":
			m.set_shader_parameter("brillo", 0.34)
		"tabla":
			m.set_shader_parameter("brillo", 0.05)
		"tierra":
			m.set_shader_parameter("brillo", 0.0)
		"hierba":
			m.set_shader_parameter("brillo", 0.0)
			m.set_shader_parameter("viveza", 1.25)
		"carteles":
			m.set_shader_parameter("brillo", 0.8)
			m.set_shader_parameter("viveza", 1.2)
	_mats[nom] = m
	return m


func _pon(malla: Mesh, mat: String, hasta := 0.0, padre: Node = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malla
	mi.material_override = _mat(mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = hasta
	(padre if padre != null else self).add_child(mi)
	return mi


func montar(baja: bool) -> void:
	_baja = baja
	var r := load("res://modelos/medianoche.res") as Resource
	var d: Dictionary = r.get_meta("mallas")
	await Datos.respira("medianoche")
	var k := 0
	for nom: String in d:
		var mat := nom.get_slice("@", 0)
		_pon(d[nom], mat, (300.0 if mat in ["tierra", "hierba"] else 430.0) * (0.72 if baja else 1.0))
		k += 1
		if k % 24 == 0:
			await Datos.respira("medianoche")
	var h: Array = []
	for q: Array in s["halos"]:
		h.append([Vector3(float(q[0]), float(q[1]), float(q[2])), Color(float(q[3]), float(q[4]), float(q[5])), 1.5 * float(q[6])])
	_pon(_malla_halos(h), "halo").custom_aabb = AABB(Vector3(-900, -50, -900), Vector3(1800, 250, 2200))


func _malla_halos(l: Array) -> ArrayMesh:
	var v := PackedVector3Array()
	var u := PackedVector2Array()
	var u2 := PackedVector2Array()
	var c := PackedColorArray()
	var ix := PackedInt32Array()
	for q: Array in l:
		var j := v.size()
		for e in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			v.append(q[0])
			u.append(e)
			u2.append(Vector2(q[2], 0))
			c.append(q[1])
		ix.append_array([j, j + 1, j + 2, j, j + 2, j + 3])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = u
	a[Mesh.ARRAY_TEX_UV2] = u2
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


## Los coches vacíos: los mismos cacharros del juego, con dos faros delante y dos brasas detrás
func _monta_trafico() -> void:
	var luces := _malla_halos([[Vector3(0.62, 0.72, 2.15), Color(1.0, 0.95, 0.82), 1.7], [Vector3(-0.62, 0.72, 2.15), Color(1.0, 0.95, 0.82), 1.7], [Vector3(0.62, 0.78, -2.1), Color(1.0, 0.12, 0.05), 0.8], [Vector3(-0.62, 0.78, -2.1), Color(1.0, 0.12, 0.05), 0.8]])
	luces.custom_aabb = AABB(Vector3(-14, -10, -14), Vector3(28, 24, 28))
	for o: Dictionary in _traf:
		var n := Node3D.new()
		add_child(n)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = ModeloCoche.malla_ia(o["tipo"])
		mm.instance_count = 1
		mm.set_instance_transform(0, Transform3D())
		mm.set_instance_color(0, Color.WHITE)
		var info: Dictionary = mm.mesh.get_meta("info")
		var pa := Datos.PALETA.size()
		mm.set_instance_custom_data(0, Color(float(int(o["col"]) % pa) + clampf(float(info["techo"]) / 16.0, 0.0, 0.45), float((int(o["col"]) / 7) % pa) + clampf(float(info["ancho"]) * 0.5 / 7.0, 0.0, 0.45), 0.0, float(info["largo"]) * 0.5))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = ModeloCoche.material_ia()
		mi.visibility_range_end = 320.0
		n.add_child(mi)
		_pon(luces, "halo", 620.0, n)
		_n_traf.append(n)


func _process(_dt: float) -> void:
	if carrera == null:
		return
	if _n_traf.is_empty() and not _traf.is_empty():
		_monta_trafico()
	var ti := fmod(Time.get_ticks_msec() * 0.001, 3600.0)
	_mats["carpinteria"].set_shader_parameter("reloj", ti)
	# los faros de los jugadores alumbran la calzada y lo que haya delante
	var p := PackedVector4Array()
	var d := PackedVector4Array()
	for c: CocheSim in carrera.jugadores_coches:
		if p.size() >= 4:
			break
		var a := c.base.z.normalized()
		var o := c.pos + Vector3(0, 0.75, 0) + a * c.semi
		p.append(Vector4(o.x, o.y, o.z, 0.85 * clampf(0.75 + float(c.st.get("luz", 1.0)) * 0.25, 0.7, 1.6)))
		d.append(Vector4(a.x, a.y - 0.05, a.z, 0.0))
	var n := p.size()
	while p.size() < 4:
		p.append(Vector4.ZERO)
		d.append(Vector4.ZERO)
	for nom: String in _mats:
		if nom != "halo":
			var m: ShaderMaterial = _mats[nom]
			m.set_shader_parameter("faro_p", p)
			m.set_shader_parameter("faro_d", d)
			m.set_shader_parameter("faros", n)
	_mueve_trafico()


func _mueve_trafico() -> void:
	for i in _n_traf.size():
		var o: Dictionary = _traf[i]
		var n: Node3D = _n_traf[i]
		var g := float(o["golpe"])
		if g < 0.0:
			var m := _sitio(o)
			n.visible = m > 130.0 and m < _meta + 60.0
			if not n.visible:
				continue
			var p := _por(0, m, float(o["l"]))
			var u := _rumbo(0, m)
			var sg := signf(float(o["v"]))
			var cu := (_y_por(0, m + 3.0) - _y_por(0, m - 3.0)) / 6.0
			n.transform = Transform3D(Basis(Vector3.UP, u + (0.0 if sg > 0.0 else PI)) * Basis(Vector3.RIGHT, -atan(cu) * sg), p)
			continue
		var u := t - g          # sale por los aires dando vueltas
		n.visible = u < 3.0
		n.transform = Transform3D(Basis(Vector3.UP, float(o.get("giro", 0.0))) * Basis(Vector3(0.7, 0.3, 0.6).normalized(), u * 6.0), (o["p"] as Vector3) + (o["vel"] as Vector3) * u + Vector3(0, -11.0 * u * u, 0))


# ------------------------------------------------------------------ red y panel

func empaquetar(_a: PackedFloat32Array) -> void:
	pass


func desempaquetar(_a: PackedFloat32Array, i: int) -> int:
	return i


## El nudo visto desde arriba: lo que no lleva a ninguna parte, apagado; la buena, más clara cuanto más alta
func pinta(ci: Control, c: CocheSim, o: Vector2, e: float, fuente: Font) -> void:
	var an := 118.0 * e
	var al := 196.0 * e
	ci.draw_rect(Rect2(o + Vector2(4, 6) * e, Vector2(an, al)), Color(0, 0, 0, 0.35))
	ci.draw_rect(Rect2(o, Vector2(an, al)), Color(0.025, 0.035, 0.045, 0.94))
	ci.draw_rect(Rect2(o + Vector2(3, 3) * e, Vector2(an - 6 * e, al - 6 * e)), Color(0.42, 0.56, 0.60, 0.7), false, 1.2 * e)
	var k := minf((an - 14.0 * e) / 590.0, (al - 34.0 * e) / 900.0)
	var pon := func(x: float, z: float) -> Vector2: return o + Vector2(an * 0.5 - (x + 47.0) * k, (al - 20.0 * e) * 0.5 - (z - 240.0) * k)
	var l := PackedVector2Array()
	for q in range(_rutas.size() - 1, 0, -1):
		l.clear()
		for a: Vector3 in _rutas[q]["pts"]:
			l.append(pon.call(a.x, a.y))
		ci.draw_polyline(l, Color(0.34, 0.45, 0.48), 1.2 * e)
	var p: PackedVector3Array = _rutas[0]["pts"]
	for i in range(0, p.size() - 6, 6):
		var h := clampf(p[i].z / 56.0, 0.0, 1.0)
		ci.draw_line(pon.call(p[i].x, p[i].y), pon.call(p[i + 6].x, p[i + 6].y), Color(0.40, 0.60, 0.62).lerp(Color(1.0, 0.98, 0.90), h), (1.5 + h) * e)
	var f := _por(0, _meta, 0.0)
	ci.draw_circle(pon.call(f.x, f.z), 3.0 * e, Color(0.85, 0.12, 0.08))
	for w: CocheSim in carrera.jugadores_coches:
		if w != c:
			ci.draw_circle(pon.call(w.pos.x, w.pos.z), 2.8 * e, w.color)
	var yo: Vector2 = pon.call(c.pos.x, c.pos.z)
	ci.draw_circle(yo, 4.4 * e, Color.WHITE)
	ci.draw_circle(yo, 3.2 * e, Color(1.0, 0.55, 0.12))
	var z := _zona[c.id] if _zona.size() > c.id else 0
	var tx: String = DESVIOS[_rutas[z - 100]["nom"]][1] if z >= 100 else ZONAS[maxi(0, z)][2]
	var fs := int(14.0 * e)
	ci.draw_rect(Rect2(o + Vector2(0, al - 20.0 * e), Vector2(an, 20.0 * e)), Color(0.03, 0.26, 0.17))
	ci.draw_string(fuente, o + Vector2((an - fuente.get_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x) * 0.5, al - 5.0 * e), tx, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.90, 0.95, 0.92))
