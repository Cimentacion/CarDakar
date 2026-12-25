extends Node3D
## La gran ola: una isla británica en ruinas y un tsunami que la va cubriendo. No hay camino bueno: el pueblo, el páramo y el faro se cruzan por
## arriba, por en medio o por abajo. Abajo se corre más, pero el agua llega antes; arriba hay casas, torres y puentes que se vienen abajo, y en cada
## carrera caen unos distintos. Quien se deja coger gasta un salvavidas; sin salvavidas, se lo queda la mar.
## Alturas, paredes y mallas salen hechas de pruebas/marea/plano.py. El anfitrión lleva la ola y se la cuenta a los demás.

const es_momia := true          # se corre por carretera, como en el valle de la momia…
const es_marea := true          # …pero aquí persigue el agua
const Son := preload("res://scripts/Audio.gd")
const NADA := Transform3D(Vector3(0.0001, 0, 0), Vector3(0, 0.0001, 0), Vector3(0, 0, 0.0001), Vector3(0, -400, 0))
const ZONAS := [[-9999.0, "EL ESPIGÓN", "ESPIGÓN"], [120.0, "HIGH STREET", "HIGH STREET"], [600.0, "LA PLAZA DE LA CRUZ", "LA PLAZA"], [672.0, "LA ESCALINATA", "ESCALINATA"], [850.0, "LA CATEDRAL SIN TECHO", "CATEDRAL"], [1000.0, "LA PUERTA DEL PUEBLO", "LA PUERTA"], [1490.0, "EL VIADUCTO", "VIADUCTO"], [1660.0, "EL PÁRAMO", "PÁRAMO"], [2560.0, "EL ACANTILADO", "ACANTILADO"], [2790.0, "EL PUENTE DEL FARO", "EL PUENTE"]]
const DESVIOS := {"L1": ["EL MUELLE VIEJO", "MUELLE"], "H1": ["LAS CALLEJAS ALTAS", "CALLEJAS"], "H2": ["LA CUESTA DEL REVÉS", "LA CUESTA"], "L2": ["LA CALLE BAJA", "CALLE BAJA"], "L4": ["LA PLAYA DE LOS PESCADORES", "LA PLAYA"], "H4": ["EL CEMENTERIO", "CEMENTERIO"], "L5": ["EL NAUFRAGIO", "NAUFRAGIO"], "H5": ["EL CASTILLO", "CASTILLO"], "L6": ["LA CALZADA DE LA MAREA", "LA CALZADA"]}
const PREMIO := 400.0
const SALVAVIDAS := 3
const PEND := 0.10          # lo que sube el agua por cada metro por detrás del frente

var fin := -1.0
var t := 0.0
var carrera
var s := {}
var _h := PackedFloat32Array()
var _sup := PackedFloat32Array()
var _d := PackedByteArray()
var _te := PackedByteArray()
var _gr := PackedByteArray()          # grueso de lo que hay por encima del paso (cuartos de metro)
var _som := PackedByteArray()
var _nx := 0
var _nz := 0
var _x0 := 0.0
var _z0 := 0.0
var _boca := 1.0e9
var _meta := 0.0
var _rutas: Array = []          # [0] = la principal; las demás salen de ella y vuelven
var _costa := PackedVector2Array()
var _puentes: Array = []          # [desde, hasta, altura]
var _rotos: Array = []          # tramos de puente que ya no están: [desde, hasta]

# la ola
var zf := -350.0          # por dónde va el frente
var _zf_red := -INF
var _v_ola := 10.0
var _paso_m := 12.0          # lo que avanza de media el último
var _z_ult := 0.0
var _cae: Array = []          # lo que se derrumba en esta carrera
var _quedan := 100

var _ru := PackedInt32Array()          # por qué ruta va cada uno
var _plan := PackedInt32Array()          # y por cuál piensa tirar la IA en el próximo cruce
var _vidas := PackedInt32Array()
var _mar := PackedByteArray()          # 1 = se lo quedó la mar
var _mar_n := PackedInt32Array()          # en qué puesto cayó
var _zona := PackedInt32Array()
var _dist := PackedFloat32Array()
var _dano_t := PackedFloat32Array()
var _av_ant := PackedFloat32Array()
var _av_t := PackedFloat32Array()
var _salvo := PackedFloat32Array()          # respiro después de salir del agua
var _avisado := PackedFloat32Array()
var _presos := {}          # id → a quién lleva el agua
var _por_atajo := PackedByteArray()          # (lo miran las pruebas)
var _acabado := false
var _cercas := {}          # casilla de 8 m → [[tanda, i, centro, largo, rota]]

var _mats := {}
var _lotes := {}
var _n_cae: Array = []
var _n_agua: MeshInstance3D
var _n_flot: MultiMesh
var _n_barcas: MultiMesh
var _haz: Node3D
var _polvo: Array = []
var _ruido: AudioStreamPlayer
var _sirena := false
var _rayo_n := -1
var _espejo: SubViewport          # el retrovisor: solo con una pantalla y sin gráficos bajos
var _espejo_cam: Camera3D
var _baja := false
var _sin_espejo := false
var _som_v := 0.0


func _init() -> void:
	var r := load("res://modelos/marea.res") as Resource
	var g: Dictionary = r.get_meta("grid")
	_x0 = float(g["x0"])
	_z0 = float(g["z0"])
	_nx = int(g["nx"])
	_nz = int(g["nz"])
	_h = r.get_meta("H")
	_sup = r.get_meta("S")
	_d = r.get_meta("D")
	_te = r.get_meta("R")
	_gr = r.get_meta("G")
	_som = r.get_meta("V")
	_rutas = r.get_meta("rutas")
	_costa = r.get_meta("costa")
	s = r.get_meta("s")
	_meta = float(s["meta"])
	_puentes = s["puentes"]


# ------------------------------------------------------------------ alturas y paredes

func _bil(m: PackedFloat32Array, x: float, z: float) -> float:
	var u := clampf((x - _x0) * 0.5, 0.0, _nx - 1.001)
	var v := clampf((z - _z0) * 0.5, 0.0, _nz - 1.001)
	var i := int(u)
	var j := int(v)
	u -= i
	v -= j
	var k := j * _nx + i
	return (m[k] * (1.0 - u) + m[k + 1] * u) * (1.0 - v) + (m[k + _nx] * (1.0 - u) + m[k + _nx + 1] * u) * v


func _cel(x: float, z: float) -> int:
	return clampi(roundi((z - _z0) * 0.5), 0, _nz - 1) * _nx + clampi(roundi((x - _x0) * 0.5), 0, _nx - 1)


func _tapado(x: float, z: float) -> bool:
	return _te[_cel(x, z)] != 0


func altura(x: float, z: float, y := NAN) -> float:
	if not is_nan(y) and _tapado(x, z):
		var a := _bil(_sup, x, z)
		if y > a - 1.4:
			return a
	return _bil(_h, x, z)


## Lo que falta hasta la pared más cercana (negativo: dentro de ella)
func pared(x: float, z: float) -> float:
	var u := clampf((x - _x0) * 0.5, 0.0, _nx - 1.001)
	var v := clampf((z - _z0) * 0.5, 0.0, _nz - 1.001)
	var i := int(u)
	var j := int(v)
	u -= i
	v -= j
	var k := j * _nx + i
	return ((_d[k] * (1.0 - u) + _d[k + 1] * u) * (1.0 - v) + (_d[k + _nx] * (1.0 - u) + _d[k + _nx + 1] * u) * v - 80.0) * 0.125


func bajo_techo(x: float, z: float, y: float) -> bool:
	return _tapado(x, z) and y < _bil(_sup, x, z) - 1.4


func muestra(x: float, z: float, y := NAN) -> Vector4:
	var h := altura(x, z, y)
	if z < 1105.0 or not is_nan(y) and _tapado(x, z):
		return Vector4(h, 0.03, 2.7, 0.07)          # adoquín mojado
	return Vector4(h, 0.05, 2.3, 0.10)


func trazar(ru: Ruta) -> void:
	var p: PackedVector3Array = _rutas[0]["pts"]
	var n := p.size()
	for i in n:
		ru.puntos.append(Vector2(p[i].x, p[i].y))
	for i in n:
		ru.dirs.append((ru.puntos[mini(i + 1, n - 1)] - ru.puntos[maxi(i - 1, 0)]).normalized())
	ru._llenar_rejilla(n)


func _roto(av: float) -> bool:
	for q: Array in _rotos:
		if av > float(q[0]) - 3.0 and av < float(q[1]) + 3.0:
			return true
	return false


## Metros recorridos por una ruta para un avance de carrera (en los desvíos corre más o menos deprisa)
func _metros(k: int, av: float) -> float:
	var r: Dictionary = _rutas[k]
	if k == 0:
		return av
	return (av - float(r["av0"])) / (float(r["av1"]) - float(r["av0"])) * ((r["pts"] as PackedVector3Array).size() - 1) * 5.0


func _por(k: int, m: float, lado: float) -> Vector3:          # punto a m metros del principio de la ruta k
	var p: PackedVector3Array = _rutas[k]["pts"]
	var u := m / 5.0
	var i := clampi(int(u), 0, p.size() - 2)
	var a := Vector2(p[i].x, p[i].y)
	var b := Vector2(p[i + 1].x, p[i + 1].y)
	var q := (b - a).normalized()
	var o := a + (b - a) * (u - i) + Vector2(q.y, -q.x) * lado
	return Vector3(o.x, altura(o.x, o.y, _y_por(k, m) + 0.8), o.y)


func _y_por(k: int, m: float) -> float:
	var p: PackedVector3Array = _rutas[k]["pts"]
	var u := clampf(m / 5.0, 0.0, p.size() - 1.001)
	var i := int(u)
	return lerpf(p[i].z, p[i + 1].z, u - i)


func _rumbo(k: int, m: float) -> float:
	var p: PackedVector3Array = _rutas[k]["pts"]
	var i := clampi(int(m / 5.0), 0, p.size() - 2)
	return atan2(p[i + 1].x - p[i].x, p[i + 1].y - p[i].y)


func punto(av: float, lado: float) -> Vector3:
	return _por(0, av, lado)


func rumbo_de(av: float) -> float:
	return _rumbo(0, av)


func _y_ruta(av: float) -> float:
	return _y_por(0, av)


func ancho(_av: float) -> float:
	return 8.0


func cabe(x: float, z: float) -> bool:
	return pared(x, z) > 3.0


func meta() -> float:
	return _meta


# ------------------------------------------------------------------ la mar

func _frente(x: float) -> float:
	return zf + 13.0 * sin(x * 0.011 + t * 0.35) + 6.0 * sin(x * 0.031 - t * 0.6)


func _nivel() -> float:          # la marea, que va subiendo por toda la costa
	return minf(4.6, 5.0 * clampf(t / 80.0, 0.0, 1.0))


func _cresta() -> float:
	return 29.0 + 28.0 * clampf((zf + 100.0) / 2700.0, 0.0, 1.0)


## Altura del agua en un punto
func agua(x: float, z: float) -> float:
	var b := _frente(x) - z
	var n := _nivel()
	if b < 0.0:
		return n
	return n + (_cresta() - n) * smoothstep(0.0, 14.0, b) + minf(b * PEND, 45.0)


## Metros que le faltan a la ola para tapar un punto a esa altura
func _margen(p: Vector3) -> float:
	return p.z - _frente(p.x) + maxf(0.0, p.y - _cresta()) / PEND


# ------------------------------------------------------------------ los coches

func empieza(c_) -> void:
	carrera = c_
	var n: int = carrera.coches.size()
	_dist.resize(n)
	_dano_t.resize(n)
	_av_ant.resize(n)
	_av_t.resize(n)
	_salvo.resize(n)
	_avisado.resize(n)
	_ru.resize(n)
	_plan.resize(n)
	_vidas.resize(n)
	_mar.resize(n)
	_mar_n.resize(n)
	_zona.resize(n)
	_por_atajo.resize(n)
	_zona.fill(-1)
	for i in n:          # los rivales también tienen los suyos: van cayendo poco a poco, no todos a la vez
		_vidas[i] = 1 + absi(hash([carrera.semilla_carrera, i, "vidas"])) % 7
	for c: CocheSim in carrera.jugadores_coches:
		_vidas[c.id] = SALVAVIDAS
	_quedan = n
	# qué se cae en esta carrera, y con cuánta ventaja sobre el agua
	var rn := RandomNumberGenerator.new()
	rn.seed = hash([carrera.semilla_carrera, "derrumbes"])
	var r := load("res://modelos/marea.res") as Resource
	var vanos := {}
	var k := 0
	for q: Dictionary in r.get_meta("cae"):
		var o := {"i": k, "tipo": str(q["tipo"]), "piv": _v3(q["piv"]), "dir": Vector3(float(q["dir"][0]), 0, float(q["dir"][1])).normalized(), "cam": int(q["cam"]), "s": float(q["s"]), "esc": q["esc"], "alto": float(q["alto"]), "t0": -1.0, "hecho": false, "va": rn.randf() < 0.74, "antes": rn.randf_range(55.0, 300.0)}
		if q.has("pieza"):
			o["pieza"] = q["pieza"]
		if o["tipo"] == "vano":
			o["a"] = float(q["a"])
			o["b"] = float(q["b"])
			var cual := int(float(q["s"]) > 2200.0)
			o["antes"] = rn.randf_range(150.0, 380.0)
			if not vanos.has(cual):
				vanos[cual] = []
			(vanos[cual] as Array).append(o)
		var e: Array = o["esc"]
		o["zz"] = float(e[1])
		_cae.append(o)
		k += 1
	for cual: int in vanos:          # de cada puente caen uno, dos o ninguno, nunca seguidos
		var l: Array = vanos[cual]
		var cu := rn.randi_range(0, 2)
		for o: Dictionary in l:
			o["va"] = false
		for _q in cu:
			(l[rn.randi() % l.size()] as Dictionary)["va"] = true
		for i in range(1, l.size()):
			if l[i]["va"] and l[i - 1]["va"] and float(l[i]["a"]) - float(l[i - 1]["b"]) < 6.0:
				l[i]["va"] = false


func _v3(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


## Por dónde va: primero cerca de por donde iba; si se aparta, se mira en los desvíos que pasan por aquí
func proyecta(c: CocheSim) -> Vector3:
	var i := c.id
	if _presos.has(i) or _mar[i] == 1:
		return Vector3(c.avance, 0.0, c.ruta_idx)
	var q := Vector2(c.pos.x, c.pos.z)
	var k := _ru[i]
	var r := _busca(k, q, c.pos.y, _metros(k, c.avance), 9)
	var an := float(_rutas[k]["an"])
	if r.y > (an + 3.0) * (an + 3.0) and (r.y > 900.0 or (Engine.get_physics_frames() + i) % 5 == 0):
		for j in _rutas.size():
			var o: Dictionary = _rutas[j]
			if j == k or c.avance < float(o["av0"]) - 25.0 or c.avance > float(o["av1"]) + 25.0:
				continue
			var e := _busca(j, q, c.pos.y, _metros(j, c.avance), 26)
			if sqrt(e.y) < sqrt(r.y) - 2.5:
				r = e
				k = j
		if r.y > 1600.0:          # muy lejos de todo: se rebusca más a lo largo
			var e := _busca(k, q, c.pos.y, _metros(k, c.avance), 70)
			if e.y < r.y:
				r = e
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
		av = float(ru["av0"]) + me / ((p.size() - 1) * 5.0) * (float(ru["av1"]) - float(ru["av0"]))
		if me > (p.size() - 1) * 5.0 - 4.0 or me < -4.0:          # acabado el desvío, otra vez por la principal
			_ru[i] = 0
	return Vector3(av, w.dot(Vector2(tn.y, -tn.x)), int(clampf(av, 0.0, 99999.0) / 5.0))


func _busca(k: int, q: Vector2, y: float, m: float, radio: int) -> Vector2:          # (índice, distancia²)
	var p: PackedVector3Array = _rutas[k]["pts"]
	var i0 := clampi(int(m / 5.0), 0, p.size() - 1)
	var dm := INF
	var mejor := i0
	for i in range(maxi(0, i0 - radio), mini(p.size(), i0 + radio + 1)):
		var a := p[i]
		var dy := maxf(0.0, absf(y - a.z) - 7.0)
		var e := (q.x - a.x) * (q.x - a.x) + (q.y - a.y) * (q.y - a.y) + dy * dy * 2.0
		if e < dm:
			dm = e
			mejor = i
	return Vector2(mejor, dm)


func paso(dt: float) -> void:
	t = carrera.tiempo
	var corre: bool = carrera.estado == "corriendo"
	if corre:
		_mueve_ola(dt)
		_derrumbes()
	var vivos := 0
	for c: CocheSim in carrera.coches:
		if not c.remoto and not bool(c.st.get("marea", false)):          # las losas agarran: que no vuelque a la primera
			c.st["marea"] = true
			c.st["umbral_vuelco"] = maxf(34.0, float(c.st["umbral_vuelco"]) * 2.4)
		if c.remoto:
			_mar[c.id] = int(c.pos.y < -200.0)
		_coche(c, dt, corre)
		vivos += int(_mar[c.id] == 0)
	_quedan = vivos
	carrera._frena_en_meta(dt)
	if corre and not _acabado and carrera.rol != "cliente" and not carrera.demo:          # nadie más que esperar
		if carrera.jugadores_coches.all(func(c): return c.llegada >= 0.0 or _mar[c.id] == 1) and not carrera.jugadores_coches.is_empty():
			_acabado = true
			if carrera._fin_t < 5.0:
				carrera._fin_t = 5.0


## La ola va al paso de los que huyen: sigue de cerca al más rezagado y cada vez le deja menos ventaja. Quien se para, la tiene encima
func _mueve_ola(dt: float) -> void:
	var m := INF
	var lejos := 0.0
	var mas := -INF
	for c: CocheSim in carrera.jugadores_coches:
		if _mar[c.id] == 0 and c.llegada < 0.0:
			var k := _margen(c.pos)
			lejos = maxf(lejos, k)
			if k < m:
				m = k
				mas = c.pos.z
	var v := 16.0
	if m < INF:
		if absf(mas - _z_ult) < 6.0:
			_paso_m = lerpf(_paso_m, maxf(0.0, mas - _z_ult) / dt, 1.0 - exp(-0.35 * dt))
		_z_ult = mas
		m += (lejos - m) * 0.25          # si alguno se ha escapado mucho, también cuenta
		var quiere := lerpf(230.0, 95.0, clampf(t / 85.0, 0.0, 1.0)) + 45.0 * sin(t * 0.55)
		v = _paso_m * 0.92 + (m - quiere) * 0.16
		v = clampf(v, minf(9.0 + 0.05 * t, 3.0 + _paso_m * 1.05), 16.0 + _paso_m * 1.7 + maxf(0.0, m - 320.0) * 0.2)
	else:
		v = 34.0
	v = minf(v, 30.0 + 2.0 * t)
	v *= smoothstep(0.0, 5.0, t)
	_v_ola = lerpf(_v_ola, v, 1.0 - exp(-1.2 * dt))
	zf += _v_ola * dt
	if carrera.rol == "cliente" and _zf_red > -INF:
		zf = maxf(zf, lerpf(zf, _zf_red, 0.25)) if _zf_red > zf else lerpf(zf, _zf_red, 0.04)
	zf = minf(zf, 2790.0)


func _coche(c: CocheSim, dt: float, corre: bool) -> void:
	var i := c.id
	if c.es_jugador and corre and _mar[i] == 0:
		_letrero(c)
	if corre and c.llegada < 0.0 and c.avance >= _meta and _mar[i] == 0 and not _presos.has(i):
		carrera._llega(c)
		if carrera._fin_t > 0.0:          # que se vea llegar la ola al faro
			carrera._fin_t = 7.0
		if c.es_jugador:
			c.avisar("¡A SALVO EN EL FARO!  %dº" % carrera._llegados, 4.0)
			if not c.remoto:
				c.billetes += PREMIO
				c.suena("coro", 1.0)
	if c.remoto and _mar[i] == 0:
		_rompe_cercas(c)
	if c.remoto or c.rebobina_t > 0.0:
		return
	if _mar[i] == 1:
		c.pos = Vector3(c.pos.x, -300.0, c.pos.z)
		c.vel = Vector3.ZERO
		c.vf = 0.0
		c.gas = 0.0
		c.motor_on = false
		return
	if _presos.has(i):
		_flota(c)
		return
	if c.golf != null and c.golf.fase != "libre":
		return
	var y := c.pos.y + c.elev
	if not c.atraviesa():
		_paredes(c, y)
		_cuesta(c)
	if y - _bil(_h, c.pos.x, c.pos.z) < 1.3:
		_rompe_cercas(c)
	if bajo_techo(c.pos.x, c.pos.z, c.pos.y):
		_bajo_piedra(c)
	else:
		_pretiles(c)
	if not corre or c.llegada >= 0.0:
		return
	_dano_t[i] = maxf(0.0, _dano_t[i] - dt)
	_salvo[i] = maxf(0.0, _salvo[i] - dt)
	_moja(c, dt)
	if _presos.has(i) or _mar[i] == 1:
		return
	if y - altura(c.pos.x, c.pos.z, y) > 60.0 and c.vel.y > -6.0:          # el vendaval no deja irse por las nubes
		c.vel.y -= 26.0 * dt
	if _dist[i] > 130.0:
		_al_camino(c, 8.0)
		if c.es_jugador:
			c.avisar("¡DE VUELTA AL CAMINO!", 1.4)
		return
	if c.gas > 0.5 and c.motor_on and absf(c.vf) < 1.4 and c.volcado_t <= 0.0 and c.parado_t <= 0.0 and c.hielo_t <= 0.0 and c.rezo_t <= 0.0 and t > 6.0:
		c.varado_t += dt
		if c.varado_t > 2.6:
			_al_camino(c, 6.0)
			if c.es_jugador:
				c.avisar("¡LA GRÚA TE SACA!", 1.4)
	else:
		c.varado_t = maxf(0.0, c.varado_t - dt * 2.0)
	if absf(c.avance - _av_ant[i]) > 5.0 or c.volcado_t > 0.0 or c.gas < 0.2:
		_av_ant[i] = c.avance
		_av_t[i] = t
	elif t - _av_t[i] > 4.0 and _dist[i] > 11.0:
		_av_t[i] = t
		_al_camino(c, 8.0)
		if c.es_jugador:
			c.avisar("¡DE VUELTA AL CAMINO!", 1.4)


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
		if z < 100 or _dist[i] < 9.0 and _metros(_ru[i], c.avance) > 40.0:
			_zona[i] = z
			if t > 1.0 or z >= 100:
				c.avisar(DESVIOS[_rutas[z - 100]["nom"]][0] if z >= 100 else ZONAS[z][1], 2.0)
	# lo que falta para que te coja
	if c.remoto or c.aviso_t > 0.0 or t < 6.0 or t < _avisado[i]:
		return
	var m := _margen(c.pos)
	if m < 60.0:
		_avisado[i] = t + 3.5
		c.avisar("¡LA OLA TE PISA LOS TALONES!", 1.1)


## El agua: poca, frena; mucha, se lo lleva
func _moja(c: CocheSim, dt: float) -> void:
	var i := c.id
	var w := agua(c.pos.x, c.pos.z)
	var ho := w - c.pos.y - c.elev
	if ho < 0.15 or bajo_techo(c.pos.x, c.pos.z, c.pos.y) and w < c.pos.y:
		return
	if _salvo[i] > 0.0 and ho < 3.0:
		return
	var k := exp(-(0.35 + ho * 0.9) * dt)
	c.vel.x *= k
	c.vel.z *= k
	if absf(c.vf) > 4.0 and fmod(t + i * 0.13, 0.16) < dt and carrera._cerca_camara(c.pos, 90.0):
		carrera._saltar_trozos(c.pos + Vector3(0, 0.5, 0), Vector3(c.vel.x * 0.2, 6.0, c.vel.z * 0.2), 3, Color(0.72, 0.78, 0.80))
		if c.es_jugador:
			Son.en("salpica", c.pos, 0.35)
	if ho > 1.7:
		_traga(c)


func _traga(c: CocheSim) -> void:
	var i := c.id
	_vidas[i] -= 1
	c.varado_t = 0.0
	c.golpe = maxf(c.golpe, 0.7)
	if carrera._cerca_camara(c.pos, 160.0):
		Son.en("salpica", c.pos, 1.0, 0.7)
	if _vidas[i] < 0:
		_mar[i] = 1
		_mar_n[i] = _quedan
		c.gas = 0.0
		c.pos.y = -300.0
		if c.es_jugador:
			c.avisar("LA MAR SE LO QUEDA", 5.0)
			Son.en("campana", c.pos + Vector3(0, 300, 0), 0.9, 0.6)
		return
	_presos[i] = {"t0": t, "de": c.pos + Vector3(0, c.elev, 0), "k": _ru[i], "yaw": c.yaw}
	if c.es_jugador:
		c.avisar("¡TE TRAGA LA OLA!  SALVAVIDAS: %d" % _vidas[i], 2.2)


## Con el salvavidas puesto: la ola lo lleva en la cresta y lo escupe por delante
func _flota(c: CocheSim) -> void:
	var o: Dictionary = _presos[c.id]
	var u := (t - float(o["t0"])) / 2.5
	var de: Vector3 = o["de"]
	if not o.has("m"):          # dónde va a caer: por la misma ruta, un trecho por delante del agua
		var k: int = o["k"]
		var zq := maxf(zf + _v_ola * 2.5 + 75.0 + _v_ola * 1.2 + (0.0 if c.es_jugador else randf_range(0.0, 150.0)), de.z + 15.0)
		var p: PackedVector3Array = _rutas[k]["pts"]
		var m := -1.0
		for j in range(maxi(0, int(_metros(k, c.avance) / 5.0)), p.size()):
			if p[j].y > zq and p[j].z > _nivel() + 1.5 and (k > 0 or j * 5.0 < _meta - 25.0):
				m = j * 5.0
				break
		if m < 0.0:
			k = 0
			p = _rutas[0]["pts"]
			m = _meta - 30.0
			for j in range(maxi(0, int(c.avance / 5.0)), p.size()):
				if p[j].y > zq:
					m = minf(m, j * 5.0)
					break
		while k == 0 and _roto(m):
			m += 5.0
		o["k"] = k
		o["m"] = m
	var k2: int = o["k"]
	var a := _por(k2, float(o["m"]), clampf(c.ia_carril / 42.0, -1.0, 1.0) * 3.0 if not c.es_jugador else 0.0)
	if u >= 1.0:
		_presos.erase(c.id)
		_ru[c.id] = k2
		_salvo[c.id] = 1.5
		var r: Dictionary = _rutas[k2]
		c.avance = float(o["m"]) if k2 == 0 else float(r["av0"]) + float(o["m"]) / (((r["pts"] as PackedVector3Array).size() - 1) * 5.0) * (float(r["av1"]) - float(r["av0"]))
		c.pos = a + Vector3(0, 1.2, 0)
		c.yaw = _rumbo(k2, float(o["m"]))
		_suelta(c, clampf(float(c.st["top"]) * 0.42, 8.0, 34.0))
		c.danar(0.10, Vector3.DOWN, 0.1)
		return
	var p2 := de.lerp(a, smoothstep(0.0, 1.0, u))
	p2.y = lerpf(maxf(de.y, minf(agua(p2.x, p2.z), de.y + 14.0)) - 0.4, a.y + 1.2, u * u * u) + sin(u * PI) * 7.0
	c.vel = Vector3.ZERO
	c.vf = 0.0
	c.yaw_rate = 0.0
	c.pos = p2
	c.en_suelo = false
	c.yaw = lerp_angle(float(o["yaw"]), _rumbo(k2, float(o["m"])), smoothstep(0.0, 1.0, u))
	c.base = Basis(Vector3.UP, c.yaw) * Basis(Vector3(0, 0, 1), sin(u * 11.0) * 0.45 * (1.0 - u)) * Basis(Vector3.RIGHT, sin(u * 8.0) * 0.25 * (1.0 - u))
	c.gas = 0.0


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
	var k := _ru[c.id]
	_dist[c.id] = 0.0
	var m := clampf(_metros(k, c.avance), 0.0, ((_rutas[k]["pts"] as PackedVector3Array).size() - 2) * 5.0)
	while k == 0 and _roto(m):
		m += 4.0
	c.pos = _por(k, m, 0.0) + Vector3(0, 1.2, 0)
	c.yaw = _rumbo(k, m)
	if k == 0:
		c.avance = m
	_suelta(c, v)


## Las cercas de piedra seca del páramo revientan al embestirlas
func _rompe_cercas(c: CocheSim) -> void:
	if c.pos.z < 1100.0:
		return
	var cx := int(floorf(c.pos.x / 8.0))
	var cz := int(floorf(c.pos.z / 8.0))
	for j in range(cz - 1, cz + 2):
		for i in range(cx - 1, cx + 2):
			var l = _cercas.get(Vector2i(i, j))
			if l == null:
				continue
			for e: Array in l:
				if e[4]:
					continue
				var o: Vector3 = e[2]
				var v: Vector3 = e[3]
				var la := Vector2(v.x, v.z)
				var u := la.normalized()
				for q in [c.semi * 0.8, -c.semi * 0.8]:
					var w := Vector2(c.pos.x + c.base.z.x * q - o.x, c.pos.z + c.base.z.z * q - o.z)
					if absf(w.dot(u)) < la.length() * 0.5 + c.radio_c * 0.7 and absf(w.dot(Vector2(-u.y, u.x))) < c.radio_c + 0.4 and absf(c.pos.y - o.y) < 3.0:
						e[4] = true
						(e[0] as MultiMesh).set_instance_transform(e[1], NADA)
						if not c.remoto:
							c.vel.x *= 0.90
							c.vel.z *= 0.90
							c.golpe = maxf(c.golpe, 0.28)
						if carrera._cerca_camara(c.pos, 90.0):
							Son.en("golpe%d" % (1 + randi() % 3), c.pos, 0.6, randf_range(0.7, 0.9))
							carrera._saltar_trozos(o + Vector3(0, 0.7, 0), Vector3(c.vel.x * 0.4, 5.0, c.vel.z * 0.4), 9, Color(0.38, 0.38, 0.36))
						break


## Dos bolas, una en cada punta del coche, contra las paredes
func _paredes(c: CocheSim, y: float) -> void:
	var r := c.radio_c * 0.85 + 0.15
	for q in 2:
		var o := c.base.z * (c.semi * (0.75 if q == 0 else -0.75))
		var x := c.pos.x + o.x
		var z := c.pos.z + o.z
		var d := pared(x, z)
		if d >= r or y > _bil(_sup, x, z) - 1.2 and _tapado(x, z):
			continue
		var n := Vector3(pared(x + 1.0, z) - pared(x - 1.0, z), 0, pared(x, z + 1.0) - pared(x, z - 1.0))
		if n.length_squared() < 0.0001:
			continue
		_rebota(c, n.normalized(), minf(r - d, 3.0), Vector3(x, c.pos.y + 0.6, z))


func _rebota(c: CocheSim, n: Vector3, mete: float, donde: Vector3) -> void:
	c.pos.x += n.x * mete
	c.pos.z += n.z * mete
	var vn := c.vel.x * n.x + c.vel.z * n.z
	if vn >= 0.0:
		return
	var f := -vn
	var roza := 1.0 - minf(0.12, f * 0.006)
	c.vel.x = (c.vel.x - n.x * vn * 1.12) * roza
	c.vel.z = (c.vel.z - n.z * vn * 1.12) * roza
	var tg := Vector3(-n.z, 0, n.x)
	if tg.x * sin(c.yaw) + tg.z * cos(c.yaw) < 0.0:
		tg = -tg
	c.yaw = lerp_angle(c.yaw, atan2(tg.x + n.x * 0.14, tg.z + n.z * 0.14), minf(0.5, 0.04 + f * 0.012))
	if f > 10.0:
		c.danar((f - 10.0) * 0.025, -n, 0.2)
		c.golpe = maxf(c.golpe, clampf(f / 24.0, 0.2, 1.0))
		c.golpe_dir = -n
	if f > 3.0 and carrera._t_chispa <= 0.0 and carrera._cerca_camara(c.pos, 45.0):
		carrera._t_chispa = 0.09
		carrera._echar_chispas(donde - n * 0.4)


## Lo que sube casi a plomo (muros de contención, acantilados) para como una pared
func _cuesta(c: CocheSim) -> void:
	var v := Vector2(c.vel.x, c.vel.z)
	if v.length_squared() < 1.0:
		return
	var d := v.normalized() * (c.semi + 1.4)
	var x := c.pos.x + d.x
	var z := c.pos.z + d.y
	var h := altura(x, z, c.pos.y + 0.6)
	if h - c.pos.y - c.elev < 2.7 or h - altura(c.pos.x, c.pos.z, c.pos.y) < 2.7:
		return
	var n := Vector3(altura(x - 1.5, z, c.pos.y + 0.6) - altura(x + 1.5, z, c.pos.y + 0.6), 0, altura(x, z - 1.5, c.pos.y + 0.6) - altura(x, z + 1.5, c.pos.y + 0.6))
	if n.length_squared() < 0.01:
		return
	_rebota(c, n.normalized(), 0.0, Vector3(x, c.pos.y + 0.6, z))


func _bajo_piedra(c: CocheSim) -> void:
	var tope := _techo(c.pos.x, c.pos.z) - 0.6 - minf(c.alto_total, 4.6) - c.elev
	var su := _bil(_h, c.pos.x, c.pos.z)
	if c.pos.y > tope and c.pos.y > su + 0.3:
		c.pos.y = maxf(tope, su + 0.3)
		c.vel.y = minf(c.vel.y, 0.0)


func _techo(x: float, z: float) -> float:
	return _bil(_sup, x, z) - _gr[_cel(x, z)] * 0.25


## En los puentes, los pretiles paran a quien no vaya volando
func _pretiles(c: CocheSim) -> void:
	for q: Array in _puentes:
		if c.avance < float(q[0]) - 2.0 or c.avance > float(q[1]) + 2.0 or _ru[c.id] != 0:
			continue
		if absf(c.pos.y - float(q[2])) > 1.6 or absf(c.lateral) < 8.6 - c.radio_c or absf(c.lateral) > 11.0:
			return
		var y := _rumbo(0, c.avance)
		var iz := Vector3(cos(y), 0, -sin(y)) * signf(c.lateral)
		_rebota(c, -iz, absf(c.lateral) - 8.6 + c.radio_c, c.pos + iz)
		return


# ------------------------------------------------------------------ derrumbes

const TARDA := {"casa": 1.5, "torre": 2.3, "pieza": 2.2, "vano": 1.0}
const CRUJE := 1.0

func _derrumbes() -> void:
	for o: Dictionary in _cae:
		if not o["va"] or o["hecho"]:
			continue
		if float(o["t0"]) < 0.0:
			if zf + float(o["antes"]) > float(o["zz"]) and t > 3.0:
				o["t0"] = t
				var p: Vector3 = o["piv"]
				Son.en("derrumbe", p, 1.0, 0.8, 260.0)
				for c: CocheSim in carrera.jugadores_coches:
					if not c.remoto and c.pos.distance_to(p) < 130.0 and _margen(c.pos) > 0.0 and c.pos.z < p.z + 20.0:
						c.avisar({"casa": "¡SE CAE LA CASA!", "torre": "¡LA TORRE SE VIENE ABAJO!", "pieza": "¡CAE EL TORREÓN!", "vano": "¡SE HUNDE EL PUENTE!"}[o["tipo"]], 1.6)
			continue
		if t > float(o["t0"]) + CRUJE + float(TARDA[o["tipo"]]):
			o["hecho"] = true
			_impacta(o)


func _impacta(o: Dictionary) -> void:
	var e: Array = o["esc"]
	var p := Vector3(float(e[0]), 0, float(e[1]))
	if o["tipo"] == "vano":
		_rotos.append([o["a"], o["b"]])
		var a := float(o["a"])
		var b := float(o["b"])
		var alto: float = (o["piv"] as Vector3).y
		var m := a - 8.0
		while m < b + 8.0:
			var l := -11.0
			while l <= 11.0:
				var q := _por(0, m, l)
				var k := _cel(q.x, q.z)
				if m > a and m < b:
					_te[k] = 0
					_gr[k] = 0
					_sup[k] = _h[k]
				elif _te[k] != 0:          # el borde queda levantado: a buena velocidad, se salta
					_sup[k] = maxf(_sup[k], alto + 1.1 * smoothstep(8.0, 0.5, a - m if m <= a else m - b))
				l += 1.0
			m += 1.0
		p = o["piv"]
	else:
		_monton(o)
		p.y = altura(p.x, p.z) + 1.0
	o["fin"] = p
	Son.en("derrumbe", p, 1.2, 0.6, 320.0)
	Son.en("explosion2", p, 0.7, 0.5, 220.0)
	if carrera._cerca_camara(p, 200.0):
		for q in 3:
			carrera._saltar_trozos(p + Vector3(randf_range(-4, 4), 1.5, randf_range(-4, 4)), Vector3(randf_range(-3, 3), 9.0, randf_range(-3, 3)), 12, [Color(0.42, 0.40, 0.37), Color(0.34, 0.24, 0.20), Color(0.22, 0.22, 0.24)][q])
	_polvo.append([p, t, 1.4 if o["tipo"] != "vano" else 1.0])
	for c: CocheSim in carrera.jugadores_coches:          # tiembla el suelo
		if c.pos.distance_to(p) < 90.0:
			c.golpe = maxf(c.golpe, 0.5 * (1.0 - c.pos.distance_to(p) / 90.0))
	for c: CocheSim in carrera.coches:
		if c.remoto or _mar[c.id] == 1 or _presos.has(c.id) or c.llegada >= 0.0 or o["tipo"] == "vano":
			continue
		var d := Vector2(c.pos.x - p.x, c.pos.z - p.z)
		if d.length() < maxf(float(e[3]), float(e[5])) * 0.85 + c.semi * 0.5 and absf(c.pos.y - p.y) < 7.0:
			c.vel = Vector3(c.vel.x * 0.35, 5.0, c.vel.z * 0.35)
			c.en_suelo = false
			c.danar(0.55, Vector3.UP, 0.3)
			c.golpe = 1.0
			c.golpe_dir = Vector3.UP
			if c.es_jugador:
				c.avisar("¡TE CAE ENCIMA!", 1.4)


## El montón de cascotes se queda en el suelo: se pasa por encima, pero cuesta
func _monton(o: Dictionary) -> void:
	var e: Array = o["esc"]
	var cx := float(e[0])
	var cz := float(e[1])
	var ya := float(e[2])
	var sx := sin(ya)
	var cc := cos(ya)
	var ra := maxf(float(e[3]), float(e[5])) + 2.0
	for j in range(int((cz - ra - _z0) * 0.5), int((cz + ra - _z0) * 0.5) + 2):
		for i in range(int((cx - ra - _x0) * 0.5), int((cx + ra - _x0) * 0.5) + 2):
			var dx := _x0 + i * 2.0 - cx
			var dz := _z0 + j * 2.0 - cz
			var a := (dx * sx + dz * cc) / float(e[3])          # a lo largo de la calle
			var b := (dx * cc - dz * sx) / (float(e[5]) + 2.0)
			var q := 1.0 - a * a - b * b
			if q > 0.0:
				_h[j * _nx + i] += float(e[4]) * 0.26 * q


# ------------------------------------------------------------------ rivales

func ia(c: CocheSim, azar: float) -> void:
	var i := c.id
	if _presos.has(i) or _mar[i] == 1:
		return
	var v := maxf(0.0, c.vf)
	var mira := 10.0 + v * 0.75
	var k := _ru[i]
	var m := _metros(k, c.avance) + mira
	var largo := ((_rutas[k]["pts"] as PackedVector3Array).size() - 1) * 5.0
	if k > 0 and m > largo:          # se acaba el desvío: sigue por la principal
		m = float(_rutas[k]["av1"]) + m - largo
		k = 0
	if k == 0:
		for j in range(1, _rutas.size()):
			var a0 := float(_rutas[j]["av0"])
			if m < a0 or c.avance > a0 + 45.0:
				continue
			if _plan[i] / 100 != int(a0):          # nuevo cruce: cada uno tira por donde le parece
				var ops := [0]
				for q in range(1, _rutas.size()):
					if absf(float(_rutas[q]["av0"]) - a0) < 8.0:
						ops.append(q)
				var el: int = ops[absi(hash([i, int(a0), carrera.semilla_carrera])) % ops.size()]
				if el == 0 and ops.size() > 1 and _rotos.any(func(q): return float(q[0]) > a0 and float(q[0]) < float(_rutas[ops[1]]["av1"])) and i % 4 != 0:
					el = ops[1 + i % (ops.size() - 1)]
				_plan[i] = int(a0) * 100 + el
			var pl := _plan[i] % 100
			if pl == j:
				m -= a0
				k = j
				break
	var w := maxf(1.5, float(_rutas[k]["an"]) - 2.6)
	var l := clampf(c.ia_carril / 42.0, -1.0, 1.0) * w * 0.85
	if k == 0 and m > 1090.0 and m < 1140.0:          # la puerta del pueblo tiene dos ojos
		l = 5.2 * (1.0 if l >= 0.0 else -1.0)
	var p := _por(k, m, l)
	for q in 3:
		if pared(p.x, p.z) > c.radio_c + 1.3:
			break
		l *= 0.5
		p = _por(k, m, l)
	c.ia_yaw = atan2(p.x - c.pos.x, p.z - c.pos.z) + azar * 0.4
	var pide := 999.0
	var cu: PackedFloat32Array = _rutas[_ru[i]]["curva"]
	var m0 := _metros(_ru[i], c.avance)
	for q in 4:
		var d := v * (0.3 + 0.5 * q)
		var kk := absf(cu[clampi(int((m0 + d) / 5.0), 0, cu.size() - 1)])
		if kk > 0.0006:
			pide = minf(pide, sqrt(15.0 * float(c.st["grip_duro"]) / kk + 2.0 * 7.0 * d * 0.8))
	c.set_meta("tope_curva", pide)


# ------------------------------------------------------------------ cámara

func corrige_camara(p: Vector3, coche: Vector3) -> Vector3:
	var bajo := bajo_techo(coche.x, coche.z, coche.y)
	var ojo := coche + Vector3(0, 2.4, 0)
	for q in 8:
		var mal := pared(p.x, p.z) < 0.7 and (bajo or p.y < _bil(_sup, p.x, p.z) + 0.8)
		if not mal and (bajo or not bajo_techo(p.x, p.z, p.y) or pared(p.x, p.z) > 0.7):
			break
		p = p.lerp(ojo, 0.2)
	if bajo or bajo_techo(p.x, p.z, p.y):
		p.y = minf(p.y, _techo(p.x, p.z) - 0.5)
	return p


## Al que se lo ha quedado la mar le queda mirar: la cámara va delante del primero que siga vivo, con la ola detrás. Y al que llega, el faro
func camara_fin(c: CocheSim, cam: Camera3D) -> bool:
	if c.llegada >= 0.0:
		if t - c.llegada < 1.2:
			return false
		var fa := _v3(s["faro"])
		var u := t - c.llegada - 1.2
		var a := 0.75 + u * 0.10
		var de := fa + Vector3(cos(a) * 62.0, 30.0 + u * 1.5, sin(a) * 62.0)
		cam.global_transform = Transform3D(Basis.looking_at(fa + Vector3(0, 9, -26) - de), de)
		return true
	if carrera.estado == "cuenta" and float(carrera.cuenta) > 1.1:          # mientras cuenta, se mira a la mar: ahí viene
		var de := c.pos + Vector3(5.0, 4.2, 9.0)
		cam.global_transform = Transform3D(Basis.looking_at(Vector3(-6.0, 0.6, -60.0)), de)
		return true
	if _presos.has(c.id):          # y cuando se lo lleva la ola, desde delante
		var o: Dictionary = _presos[c.id]
		var de := c.pos + Vector3(6.0, 6.0, 19.0)
		de.y = maxf(maxf(de.y, maxf(_bil(_sup, de.x, de.z) + 3.0, altura(de.x, de.z, de.y) + 6.5)), agua(de.x, de.z) + 1.5)
		if t - float(o["t0"]) > 0.15:
			de = cam.global_position.lerp(de, 0.25) if cam.global_position.distance_to(de) < 60.0 else de
		cam.global_transform = Transform3D(Basis.looking_at(c.pos + Vector3(0, 1.5, 0) - de), de)
		return true
	if _mar.size() <= c.id or _mar[c.id] == 0:
		return false
	var o: CocheSim = null
	for w: CocheSim in carrera.jugadores_coches:
		if _mar[w.id] == 0 and w.llegada < 0.0 and (o == null or w.avance > o.avance):
			o = w
	if o == null:
		for w: CocheSim in carrera.clasificacion:
			if _mar[w.id] == 0 and w.llegada < 0.0:
				o = w
				break
	if o == null:
		var fa := _v3(s["faro"])
		cam.global_transform = Transform3D(Basis.looking_at(Vector3(-40, -14, 30)), fa + Vector3(70, 40, -20))
		return true
	var quiero := o.pos + Vector3(-sin(o.yaw) * -13.0, 6.5, -cos(o.yaw) * -13.0)
	quiero.y = maxf(quiero.y, altura(quiero.x, quiero.z, quiero.y) + 2.5)
	quiero = corrige_camara(quiero, o.pos)
	var ya: Vector3 = cam.global_position
	var pos := quiero if ya.distance_to(quiero) > 60.0 else ya.lerp(quiero, 0.08)
	cam.global_transform = Transform3D(Basis.looking_at(o.pos + Vector3(0, 2.0, 0) - pos), pos)
	return true


# ------------------------------------------------------------------ dibujo: todo con su propio sombreado, igual en modo normal y en el compatible

const COMUN := "
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, %s;
uniform vec3 niebla = vec3(0.245, 0.278, 0.305);
uniform float densa = 0.0030;
uniform float rayo = 0.0;
varying float bru;
varying vec3 mun;
vec3 lineal(vec3 c) { return pow(c, vec3(2.2)); }
float bruma(vec3 p, vec3 o) {
	float d = distance(p, o) * densa;
	float b = 1.0 - exp(-d * d * 1.25 - d * 0.22);
	return clamp(b + (1.0 - b) * 0.42 * exp(-max(p.y, 0.0) * 0.11) * smoothstep(40.0, 260.0, distance(p, o)), 0.0, 1.0);
}
vec3 tono(vec3 c) { float g = dot(c, vec3(0.30, 0.55, 0.15)); c = mix(vec3(g), c, 0.60); return c * (1.0 + rayo * 0.55); }
"

const OBRA := "
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float fuerza = 1.9;
void vertex() {
	mun = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	bru = bruma(mun, CAMERA_POSITION_WORLD);
	COLOR.rgb = max(lineal(COLOR.rgb), vec3(0.150, 0.162, 0.180));          // ni la sombra más cerrada es negra del todo
}
void fragment() {
	vec3 c = texture(tex, UV).rgb * COLOR.rgb * fuerza;
	ALBEDO = mix(tono(c), niebla * (1.0 + rayo * 0.5), bru);
}
"

const SUELO := "
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D adoquin : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D luz : source_color, filter_linear;
uniform sampler2D masc : filter_linear;
uniform float escala = 0.2;
uniform float fuerza = 2.2;
uniform vec4 caja;
void vertex() {
	mun = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	bru = bruma(mun, CAMERA_POSITION_WORLD);
}
void fragment() {
	vec2 w = (UV - caja.xy) / caja.zw;
	vec3 m = texture(masc, w).rgb;
	vec3 a = texture(adoquin, UV * 0.33).rgb;
	vec3 c = mix(texture(tex, UV * escala).rgb, a * 1.15, m.r) * texture(luz, w).rgb * fuerza;
	vec3 v = normalize(mun - CAMERA_POSITION_WORLD);          // los charcos devuelven el cielo
	float f = pow(1.0 - clamp(-v.y, 0.0, 1.0), 4.0) * smoothstep(0.35, 0.75, m.g + a.g * 0.5);
	c = mix(c, vec3(0.33, 0.365, 0.39), f * 0.62);
	ALBEDO = mix(tono(c), niebla * (1.0 + rayo * 0.5), bru);
}
"

const OLA := "
uniform sampler2D esp : filter_linear_mipmap, repeat_enable;
uniform sampler2D alto : filter_linear;
uniform vec4 caja;
uniform float zf = -600.0;
uniform float nivel = 0.0;
uniform float cresta = 14.0;
uniform float reloj = 0.0;
varying float atras;
varying float cara;
varying float hon;
float frente(float x) { return zf + 13.0 * sin(x * 0.011 + reloj * 0.35) + 6.0 * sin(x * 0.031 - reloj * 0.6); }
void vertex() {
	float x = VERTEX.x;
	float b = VERTEX.z;
	float z = frente(x) - b;
	float h = nivel;
	float on = textureLod(esp, vec2(x, z) * 0.0021 + vec2(0.0, reloj * 0.010), 0.0).b - 0.5;
	float on2 = textureLod(esp, vec2(x, z) * 0.0093 - vec2(reloj * 0.016, 0.0), 0.0).b - 0.5;
	cara = 0.0;
	if (b > 0.0) {
		float s = smoothstep(0.0, 14.0, b);
		s = mix(s * s, s, s);
		float cr = cresta * (1.0 + on * 0.55 + on2 * 0.35);
		h = nivel + (cr - nivel) * s + min(b * 0.10, 45.0) + (on * 14.0 + on2 * 5.0) * smoothstep(6.0, 60.0, b);
		z += (9.0 + 14.0 * on) * smoothstep(5.0, 13.0, b) * smoothstep(40.0, 13.0, b);          // la cresta se vence hacia delante
		cara = smoothstep(0.0, 3.0, b) * smoothstep(26.0, 13.0, b);
	} else {
		h += on * 1.1 + on2 * 0.5;
	}
	atras = b;
	VERTEX = vec3(x, h, z);
	mun = VERTEX;
	bru = bruma(mun, CAMERA_POSITION_WORLD);
}
void fragment() {
	vec2 g = (mun.xz - caja.xy) / caja.zw;
	vec2 f = texture(alto, g).rg;
	float dentro = step(0.0, g.x) * step(g.x, 1.0) * step(0.0, g.y) * step(g.y, 1.0);
	float fondo = mix(-10.0, f.r * 90.0 - 10.0, dentro);
	float muro = mix(20.0, f.g * 20.0, dentro);
	float ho = mun.y - fondo;
	vec2 q = mun.xz * 0.045;
	vec3 a = texture(esp, q + vec2(0.0, reloj * 0.05)).rgb;
	vec3 e = texture(esp, vec2(mun.x * 0.021 + mun.y * 0.004, mun.y * 0.011 + reloj * 0.11)).rgb;
	vec3 e2 = texture(esp, vec2(mun.x * 0.058, mun.y * 0.022 + reloj * 0.24)).rgb;
	float sube = clamp((mun.y - nivel) / max(1.0, cresta - nivel), 0.0, 1.4);
	vec3 d = texture(esp, mun.xz * 0.013 - vec2(reloj * 0.012, reloj * 0.02)).rgb;
	vec3 n = normalize(cross(dFdy(mun), dFdx(mun)));
	n.y = abs(n.y);
	float mira = clamp(dot(normalize(CAMERA_POSITION_WORLD - mun), n), 0.0, 1.0);
	vec3 c = mix(vec3(0.010, 0.020, 0.024), vec3(0.036, 0.062, 0.066), d.b);
	c += vec3(0.10, 0.13, 0.145) * pow(1.0 - mira, 3.0) * (0.5 + d.b) * mix(1.0, 0.35, smoothstep(20.0, 120.0, atras));
	c = mix(c, mix(vec3(0.012, 0.024, 0.027), vec3(0.085, 0.150, 0.145), sube * sube) * (0.45 + 1.1 * e.b), cara * 0.9);          // al trasluz
	vec3 a2 = texture(esp, vec2(mun.z, -mun.x) * 0.083 + a.b * 0.05 + vec2(reloj * 0.03, 0.0)).rgb;
	float fi = smoothstep(0.10, 0.75, a.r * a2.r * 1.9 + a2.g * 0.25);          // espuma fina para el agua somera
	float es = smoothstep(0.75, 1.25, a.r * 0.8 + d.g * 0.5) * mix(0.35, 0.14, smoothstep(60.0, 160.0, atras));
	es += cara * smoothstep(1.32, 1.85, sube * 1.05 + e.b * 0.55 + e2.r * 0.35 + e2.g * 0.25) * 1.1 + cara * smoothstep(0.75, 1.25, e.r + e2.g) * 0.30;
	es += smoothstep(9.0, 15.0, atras) * smoothstep(110.0, 16.0, atras) * (0.55 + 0.8 * a.r);          // la cresta rota
	es += smoothstep(4.0, 0.0, atras) * smoothstep(-13.0, -1.0, atras) * (0.5 + a.r);          // y el pie que hierve
	es += smoothstep(0.7, 0.05, ho) * (0.25 + 0.6 * fi) + smoothstep(4.0, 0.7, ho) * fi * 0.38 + smoothstep(1.6, 0.2, muro) * (0.15 + 0.6 * fi) * step(0.4, ho);
	c = mix(c, vec3(0.60, 0.65, 0.68) * (0.55 + 0.6 * a.g), clamp(es, 0.0, 0.94));
	ALBEDO = mix(tono(c), niebla * (1.0 + rayo * 0.5), bru * mix(1.0, 0.38, smoothstep(0.0, 12.0, atras)));
}
"

const CIELO := "
uniform sampler2D esp : filter_linear_mipmap, repeat_enable;
uniform float reloj = 0.0;
varying vec3 dir;
void vertex() {
	dir = VERTEX;
	VERTEX = VERTEX * 1900.0 + CAMERA_POSITION_WORLD;
}
void fragment() {
	vec3 v = normalize(dir);
	float y = max(v.y, 0.0);
	vec2 p = v.xz / (y + 0.16);
	float n = texture(esp, p * 0.055 + vec2(reloj * 0.0022, -reloj * 0.004)).b * 0.62 + texture(esp, p * 0.17 + vec2(-reloj * 0.004, -reloj * 0.007)).b * 0.38;
	vec3 os = mix(vec3(0.075, 0.088, 0.102), vec3(0.026, 0.032, 0.041), smoothstep(0.0, 0.6, y));
	vec3 cl = mix(vec3(0.300, 0.330, 0.352), vec3(0.120, 0.138, 0.158), smoothstep(0.0, 0.7, y));
	vec3 c = mix(os, cl, smoothstep(0.34, 0.66, n));
	float cla = smoothstep(0.30, 0.0, y) * (0.35 + 0.65 * smoothstep(-0.5, 0.9, v.z * 0.75 - v.x * 0.55));          // el único claro, al norte
	c = mix(c, vec3(0.56, 0.59, 0.60), cla * smoothstep(0.30, 0.62, n) * 0.85);
	c = mix(niebla, c, smoothstep(-0.01, 0.11, v.y));
	ALBEDO = c * (1.0 + rayo * (0.4 + 1.8 * n * n));
}
"

const LLUVIA := "
uniform float reloj = 0.0;
varying float alfa;
void vertex() {
	vec3 b = vec3(UV2.x, UV2.y, COLOR.r);
	vec3 l = vec3(44.0, 26.0, 44.0);
	vec3 v = vec3(-5.0, -24.0, -7.0);
	vec3 o = CAMERA_POSITION_WORLD;
	vec3 p = mod(b * l + v * (reloj + b.x * 3.0) - o, l) - l * 0.5 + o;
	vec3 e = normalize(v);
	vec3 a = normalize(cross(e, p - o));
	alfa = smoothstep(1.0, 4.0, distance(p, o)) * smoothstep(22.0, 10.0, distance(p, o));
	VERTEX = p + a * VERTEX.x + e * VERTEX.y;
}
void fragment() { ALBEDO = vec3(0.42, 0.47, 0.52) * (1.0 + rayo * 2.0); ALPHA = alfa * 0.26; }
"

const ESPUMA := "
uniform sampler2D tex : source_color;
uniform float zf = 0.0;
uniform float nivel = 0.0;
uniform float cresta = 14.0;
uniform float reloj = 0.0;
varying float alfa;
float frente(float x) { return zf + 13.0 * sin(x * 0.011 + reloj * 0.35) + 6.0 * sin(x * 0.031 - reloj * 0.6); }
void vertex() {
	vec3 b = vec3(UV2.x, UV2.y, COLOR.r);
	vec3 o = CAMERA_POSITION_WORLD;
	float x = mod(b.x * 420.0 - o.x, 420.0) - 210.0 + o.x;
	float f = fract(reloj * (0.45 + 0.4 * b.y) + b.z * 7.0);
	float pie = step(0.62, b.y);
	vec3 p = vec3(x, mix(cresta * 0.96, nivel + 1.0, pie) + (18.0 + 14.0 * b.z) * f - 17.0 * f * f, frente(x) - mix(5.0, 1.0, pie) + (10.0 + 16.0 * b.z) * f);
	float r = mix(3.0, 9.0, f) * (0.6 + b.z);
	alfa = smoothstep(0.0, 0.12, f) * (1.0 - f) * (1.0 - bruma(p, o) * 0.7);
	vec3 e = normalize(p - o);
	vec3 a = normalize(cross(e, vec3(0.0, 1.0, 0.0)));
	VERTEX = p + a * VERTEX.x * r + cross(a, e) * VERTEX.y * r;
}
void fragment() { float m = texture(tex, UV).a; ALBEDO = vec3(0.52, 0.57, 0.60) * (1.0 + rayo); ALPHA = alfa * m * m * 0.42; }
"

const TEX := {"hueco": "ma_hueco", "rotulo": "ma_rotulo", "sillar": "ma_sillar", "mampo": "ma_mampo", "ladri": "ma_ladri", "yeso": "ma_yeso", "teja": "ma_teja", "pizarra": "ma_pizarra", "madera": "ma_madera", "losa": "ma_losa", "adoquin": "ma_adoquin", "roca": "ma_roca", "kit": "ma_kit", "cosas": "ma_cosas", "grandes": "ma_grandes"}

func _mat(nom: String) -> Material:
	if _mats.has(nom):
		return _mats[nom]
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	var modo := "cull_back"
	var cod := OBRA
	match nom:
		"suelo_c", "suelo_h":
			cod = SUELO
		"ola":
			cod = OLA
			modo = "cull_disabled"
		"cielo":
			cod = CIELO
			modo = "cull_disabled"
		"lluvia":
			cod = LLUVIA
			modo = "cull_disabled, blend_mix, depth_draw_never"
		"espuma":
			cod = ESPUMA
			modo = "cull_disabled, blend_mix, depth_draw_never"
	# el reloj y las brumas solo son de quien los usa; las alturas del mundo van tal cual en los que se colocan solos
	sh.code = COMUN % modo + cod
	if Datos.compatible:
		sh.code = sh.code.replace("filter_linear_mipmap_anisotropic", "filter_linear_mipmap")
	m.shader = sh
	if TEX.has(nom):
		m.set_shader_parameter("tex", Datos.tex("res://texturas/%s.png" % TEX[nom]))
		m.set_shader_parameter("fuerza", {"kit": 1.0, "cosas": 1.0, "grandes": 1.1, "hueco": 1.25, "rotulo": 1.4}.get(nom, 1.9))
	elif nom == "liso":
		var im := Image.create(4, 4, false, Image.FORMAT_RGB8)
		im.fill(Color.WHITE)
		m.set_shader_parameter("tex", ImageTexture.create_from_image(im))
		m.set_shader_parameter("fuerza", 1.0)
	elif nom.begins_with("suelo_"):
		m.set_shader_parameter("tex", Datos.tex("res://texturas/%s.png" % ("ma_losa" if nom == "suelo_c" else "ma_hierba")))
		m.set_shader_parameter("adoquin", Datos.tex("res://texturas/ma_adoquin.png"))
		m.set_shader_parameter("luz", Datos.tex("res://texturas/ma_luz.png"))
		m.set_shader_parameter("masc", Datos.tex("res://texturas/ma_masc.png"))
		m.set_shader_parameter("escala", 0.2 if nom == "suelo_c" else 0.145)
		m.set_shader_parameter("caja", Vector4(_x0, _z0, (_nx - 1) * 2.0, (_nz - 1) * 2.0))
	elif nom in ["ola", "cielo"]:
		m.set_shader_parameter("esp", Datos.tex("res://texturas/ma_espuma.png"))
		m.set_shader_parameter("caja", Vector4(_x0 - 1.0, _z0 - 1.0, _nx * 2.0, _nz * 2.0))
	elif nom == "espuma":
		m.set_shader_parameter("tex", Efectos.tex_suave())
	_mats[nom] = m
	return m


func _pon(malla: Mesh, mat: String, hasta := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malla
	mi.material_override = _mat(mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = hasta
	add_child(mi)
	return mi


func _mm(malla: Mesh, mat: String, l: Array, hasta := 0.0, desde := 0.0) -> MultiMesh:          # l: [transformada, color]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = malla
	mm.instance_count = l.size()
	var caja := AABB()
	var ma := malla.get_aabb()
	for i in l.size():
		caja = l[i][0] * ma if i == 0 else caja.merge(l[i][0] * ma)
	var cen := caja.get_center()          # cada tanda se cuelga de su centro: así la distancia a la que se deja de ver se mide bien
	for i in l.size():
		mm.set_instance_transform(i, (l[i][0] as Transform3D).translated(-cen))
		mm.set_instance_color(i, l[i][1])
	mm.custom_aabb = AABB(caja.position - cen, caja.size)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.position = cen
	mi.material_override = _mat(mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = hasta
	mi.visibility_range_begin = desde
	add_child(mi)
	return mm


func _suelto(malla: Mesh, mat: String, n: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = malla
	mm.instance_count = n
	for i in n:
		mm.set_instance_transform(i, NADA)
		mm.set_instance_color(i, Color(0.9, 0.95, 1.0))
	mm.custom_aabb = AABB(Vector3(-700, -400, -900), Vector3(1400, 800, 4200))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = _mat(mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mm


const FIGURAS := {          # de qué lote sale cada una, cuánto mide la unidad y hasta dónde se ve
	"ventana_a": ["kit", 4.0, 105.0], "ventana_b": ["kit", 4.0, 105.0], "ventana_c": ["kit", 4.0, 105.0], "ventana_d": ["kit", 4.0, 105.0], "puerta_a": ["kit", 4.0, 130.0], "puerta_b": ["kit", 4.0, 130.0], "tienda_a": ["kit", 4.0, 170.0], "tienda_b": ["kit", 4.0, 170.0],
	"mirador_a": ["kit", 4.0, 190.0], "mirador_b": ["kit", 4.0, 190.0], "chimenea": ["kit", 4.0, 330.0], "farola": ["kit", 4.0, 300.0], "buharda": ["kit", 4.0, 220.0],
	"lapida_a": ["cosas", 2.0, 130.0], "lapida_b": ["cosas", 2.0, 130.0], "cruz_c": ["cosas", 2.0, 170.0], "menhir": ["cosas", 5.0, 420.0], "barca": ["cosas", 8.0, 320.0], "nasas": ["cosas", 2.0, 110.0], "arbol": ["cosas", 8.0, 330.0], "penasco": ["cosas", 5.0, 300.0], "mata": ["", 1.0, 95.0],
	"cruz": ["grandes", 4.0, 420.0], "faro": ["grandes", 10.0, 0.0]}

func montar(baja: bool) -> void:
	var r := load("res://modelos/marea.res") as Resource
	var d: Dictionary = r.get_meta("mallas")
	await Datos.respira("marea")
	for q in ["kit", "cosas", "grandes"]:
		_lotes[q] = (load("res://modelos/r_ma_%s.res" % q) as Resource).get_meta("mallas")
	_alturas()
	var k := 0
	var caen := {}
	for nom: String in d:
		if nom.begins_with("cae"):
			var par := nom.split("|")
			var i := int(par[0].substr(3))
			if not caen.has(i):
				caen[i] = _nudo(i)
			var mi := _pon(d[nom], par[1], 420.0)
			mi.reparent(caen[i], false)
		elif nom in ["mata", "cerca", "monton_sillar", "monton_madera"]:
			continue
		elif nom.begins_with("suelo_"):
			_pon(d[nom], nom.substr(0, 7), 620.0 if baja else 900.0)
		else:
			var tipo := nom.get_slice("@", 0)
			_pon(d[nom], tipo, 300.0 if tipo in ["hueco", "rotulo"] else 380.0 if tipo == "madera" else 620.0 if baja else 900.0)
		k += 1
		if k % 20 == 0:
			await Datos.respira("marea")
	var si: Dictionary = r.get_meta("sitios")
	for nom: String in si:
		if not FIGURAS.has(nom):
			continue
		var fi: Array = FIGURAS[nom]
		var ve := float(fi[2]) * (0.72 if baja and float(fi[2]) > 0.0 and nom != "faro" else 1.0)
		var tandas := {}
		var tam := 50.0 if ve < 140.0 else 100.0
		for e: Array in si[nom]:
			var b := Basis(Vector3.UP, float(e[3])) * Basis(Vector3.RIGHT, float(e[5])) * Basis.from_scale(Vector3.ONE * float(fi[1]) * float(e[4]))
			var cl := Vector2i(int(floorf(float(e[0]) / tam)), int(floorf(float(e[2]) / tam)))
			if not tandas.has(cl):
				tandas[cl] = []
			(tandas[cl] as Array).append([Transform3D(b, Vector3(e[0], e[1], e[2])), Color(float(e[6]), float(e[7]), float(e[8]))])
		if nom == "mata":
			for cl: Vector2i in tandas:
				_mm(d["mata"], "liso", tandas[cl], ve)
			continue
		var lo: Dictionary = _lotes[fi[0]]
		for cl: Vector2i in tandas:
			if lo.has(nom + "_l"):
				_mm(lo[nom], fi[0], tandas[cl], 260.0)
				_mm(lo[nom + "_l"], fi[0], tandas[cl], ve, 260.0)
			else:
				_mm(lo[nom], fi[0], tandas[cl], ve)
		await Datos.respira("marea")
	# las cercas de piedra seca: cada tramo se puede romper
	var tc := {}
	for q: Array in r.get_meta("cercas"):
		var o := Vector3(float(q[0]), float(q[1]), float(q[2]))
		var x := Vector3(float(q[3]), float(q[4]), float(q[5]))
		var z := Vector3(-x.z, 0, x.x).normalized()
		var cl := Vector2i(int(floorf(o.x / 100.0)), int(floorf(o.z / 100.0)))
		if not tc.has(cl):
			tc[cl] = []
		(tc[cl] as Array).append([Transform3D(Basis(x * 1.01, Vector3.UP, z), o), Color.WHITE * float(q[6])])
	for cl: Vector2i in tc:
		var li: Array = tc[cl]
		var mm := _mm(d["cerca"], "mampo", li, 260.0 if baja else 420.0)
		for i in li.size():
			var tr: Transform3D = li[i][0]
			var ca := Vector2i(int(floorf(tr.origin.x / 8.0)), int(floorf(tr.origin.z / 8.0)))
			if not _cercas.has(ca):
				_cercas[ca] = []
			(_cercas[ca] as Array).append([mm, i, tr.origin, tr.basis.x, false])
	# lo que se derrumba
	var defs: Array = r.get_meta("cae")
	for i in defs.size():
		if defs[i].has("pieza"):
			caen[i] = _nudo(i)
			var pz: Array = defs[i]["pieza"]
			for par: Array in [["", 0.0, 260.0], ["_l", 260.0, 700.0]]:
				var mi := _pon(_lotes[pz[0]][str(pz[1]) + par[0]], pz[0], par[2])
				mi.visibility_range_begin = par[1]
				mi.reparent(caen[i], false)
				mi.transform = Transform3D(Basis(Vector3.UP, float(pz[6])) * Basis.from_scale(Vector3.ONE * float(pz[2])), Vector3(float(pz[3]), float(pz[4]), float(pz[5])) - _v3(defs[i]["piv"]))
	_n_cae.resize(defs.size())
	for i in defs.size():
		var no: Node3D = caen.get(i)
		var es := _pon(d["monton_sillar"], "sillar", 420.0)
		_pon(d["monton_madera"], "madera", 420.0).reparent(es, false)
		es.visible = false
		var e: Array = defs[i]["esc"]
		_n_cae[i] = {"n": no, "esc": es, "e": e}
	# la mar, el cielo, la lluvia y la espuma
	_n_agua = _pon(_malla_mar(baja), "ola")
	_n_agua.custom_aabb = AABB(Vector3(-3000, -20, -6000), Vector3(6000, 200, 12000))
	(_mat("ola") as ShaderMaterial).render_priority = 0
	var ci := SphereMesh.new()
	ci.radius = 1.0
	ci.height = 2.0
	ci.radial_segments = 24
	ci.rings = 14
	_pon(ci, "cielo").custom_aabb = AABB(Vector3(-9000, -9000, -9000), Vector3(18000, 18000, 18000))
	_pon(_puntos(260 if baja else 620, true), "lluvia").custom_aabb = AABB(Vector3(-9000, -900, -9000), Vector3(18000, 1800, 18000))
	_pon(_puntos(130 if baja else 420, false), "espuma").custom_aabb = AABB(Vector3(-9000, -900, -9000), Vector3(18000, 1800, 18000))
	_n_barcas = _suelto(_lotes["cosas"]["barca"], "cosas", 5)
	_n_flot = _suelto(_rosco(), "liso", 5)
	_haz_faro()
	_baja = baja
	_ruido = AudioStreamPlayer.new()
	_ruido.bus = "Efectos"
	_ruido.volume_db = -80.0
	add_child(_ruido)


func _nudo(i: int) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = _v3(((load("res://modelos/marea.res") as Resource).get_meta("cae") as Array)[i]["piv"])
	return n


## Las alturas y lo cerca que quedan los muros, en una textura: con eso la espuma sabe dónde rompe
func _alturas() -> void:
	var by := PackedByteArray()
	by.resize(_nx * _nz * 2)
	for i in _nx * _nz:
		by[i * 2] = clampi(int((_h[i] + 10.0) / 90.0 * 255.0), 0, 255)
		by[i * 2 + 1] = clampi(int(maxf(0.0, (_d[i] - 80.0) * 0.125) / 20.0 * 255.0), 0, 255)
	var tx := ImageTexture.create_from_image(Image.create_from_data(_nx, _nz, false, Image.FORMAT_RG8, by))
	(_mat("ola") as ShaderMaterial).set_shader_parameter("alto", tx)


func _malla_mar(baja: bool) -> ArrayMesh:          # x: el mundo; z: metros por detrás (+) o por delante (-) del frente
	var xs: Array = [-2400.0, -1500.0, -950.0, -650.0]
	var p := 24.0 if baja else 14.0
	var x := -480.0
	while x <= 480.0:
		xs.append(x)
		x += p
	xs.append_array([650.0, 950.0, 1500.0, 2400.0])
	var bs: Array = [-5200.0, -3000.0, -1700.0, -1000.0, -600.0, -360.0, -220.0, -130.0, -80.0, -45.0, -25.0, -12.0, -5.0, -1.0, 0.0, 1.5, 3.0, 4.5, 6.0, 7.5, 9.0, 10.5, 12.0, 13.5, 15.0, 18.0, 23.0, 31.0, 44.0, 60.0, 80.0, 105.0, 135.0, 170.0, 215.0, 270.0, 340.0, 430.0, 560.0, 800.0, 1300.0, 2400.0]
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	for b: float in bs:
		for a: float in xs:
			v.append(Vector3(a, 0, b))
	var n := xs.size()
	for j in bs.size() - 1:
		for i in n - 1:
			var k := j * n + i
			ix.append_array([k, k + 1, k + n, k + 1, k + n + 1, k + n])
	var ar := []
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX] = v
	ar[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
	return m


func _puntos(n: int, gota: bool) -> ArrayMesh:          # láminas que el sombreado coloca alrededor de la cámara
	var rn := RandomNumberGenerator.new()
	rn.seed = 7
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var a := Vector2(rn.randf(), rn.randf())
		var c := Color(rn.randf(), 0, 0)
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			st.set_uv(q * 0.5 + Vector2(0.5, 0.5))
			st.set_uv2(a)
			st.set_color(c)
			st.add_vertex(Vector3(q.x * 0.011, q.y * 0.45, 0) if gota else Vector3(q.x, q.y, 0))
		for q in [0, 1, 2, 0, 2, 3]:
			st.add_index(i * 4 + q)
	return st.commit()


func _rosco() -> ArrayMesh:          # el salvavidas: blanco con cuatro bandas rojas. Radio 1
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 25:
		for j in 9:
			var a := i * TAU / 24.0
			var b := j * TAU / 8.0
			var n := Vector3(cos(a) * cos(b), sin(b), sin(a) * cos(b))
			var c := Color(1.0, 0.99, 0.94) if (i / 3) % 2 == 0 else Color(1.0, 0.12, 0.08)
			st.set_color(c * (0.80 + 0.20 * n.dot(Vector3(-0.5, 0.8, 0.3))))
			st.set_uv(Vector2.ZERO)
			st.add_vertex(Vector3(cos(a), 0, sin(a)) + n * 0.20)
	for i in 24:
		for j in 8:
			var k := i * 9 + j
			for q in [k, k + 9, k + 1, k + 1, k + 9, k + 10]:
				st.add_index(q)
	return st.commit()


func _haz_faro() -> void:
	_haz = Node3D.new()
	add_child(_haz)
	_haz.position = _v3(s["faro"]) + Vector3(0, 32.4, 0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sg in [1.0, -1.0]:
		for pl in 3:          # tres láminas cruzadas por haz
			var a := pl * PI / 3.0
			var e := Vector3(cos(a), sin(a), 0)
			var tr := [[Vector3.ZERO, 0.0], [e, 1.0], [-e, 1.0]]
			for q: Array in [[tr[0], tr[1]], [tr[0], tr[2]]]:
				var u: Vector3 = q[1][0]
				var l := [[Vector3(0, 0, 2.0 * sg), 0.30], [u * 1.6 + Vector3(0, 0, 2.0 * sg), 0.0], [u * 46.0 + Vector3(0, 0, 620.0 * sg), 0.0], [Vector3(0, 0, 620.0 * sg), 0.0]]
				for w in [0, 1, 2, 0, 2, 3]:
					st.set_color(Color(1.0, 0.93, 0.74) * float(l[w][1]))
					st.add_vertex(l[w][0])
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_fog = true
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_haz.add_child(mi)
	var g := StandardMaterial3D.new()
	g.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	g.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	g.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	g.disable_fog = true
	g.albedo_texture = Efectos.tex_suave()
	g.albedo_color = Color(1.0, 0.90, 0.66, 0.8)
	var qm := QuadMesh.new()
	qm.size = Vector2(26, 26)
	var ml := MeshInstance3D.new()
	ml.mesh = qm
	ml.material_override = g
	_haz.add_child(ml)


# ------------------------------------------------------------------ lo que se mueve

func _process(dt: float) -> void:
	if _n_agua == null or carrera == null or not is_instance_valid(carrera):
		return
	t = carrera.tiempo
	var ti := fposmod(Time.get_ticks_msec() * 0.001, 3600.0)
	var foco: Vector3 = carrera._focos_cam[0] if not carrera._focos_cam.is_empty() else Vector3.ZERO
	var ra := 0.0
	if carrera.clima != null:
		var cl = carrera.clima
		ra = cl.destello
		cl.interior = 0.0
		var so := float(_som[_cel(foco.x, foco.z)]) / 255.0
		if bajo_techo(foco.x, foco.z, foco.y):
			so = 1.0
		_som_v = move_toward(_som_v, so, dt * 2.5)
		cl._energia_sol = 0.95 * (1.0 - 0.62 * _som_v)
		var n := int(Time.get_ticks_msec() * 0.001 / 7.0)          # relámpagos lejanos, sin hacer daño a nadie
		if n != _rayo_n:
			_rayo_n = n
			if n % 3 != 0 and carrera.estado != "espera":
				var a := n * 2.4
				cl._dibujar_rayo(Vector3(foco.x + sin(a) * 420.0, 0, foco.z + cos(a) * 420.0))
				cl.destello = 0.8
				cl.trueno_pendiente.append([1.4, 0.8])
	for nom: String in _mats:
		(_mats[nom] as ShaderMaterial).set_shader_parameter("rayo", ra)
	for nom in ["ola", "cielo", "lluvia", "espuma"]:
		var m: ShaderMaterial = _mats[nom]
		m.set_shader_parameter("reloj", t if nom in ["ola", "espuma"] else ti)
		if nom in ["ola", "espuma"]:
			m.set_shader_parameter("zf", zf)
			m.set_shader_parameter("nivel", _nivel())
			m.set_shader_parameter("cresta", _cresta())
	_haz.rotation.y = ti * 0.55
	for i in 5:          # barcas que trae la ola
		var x := -150.0 + i * 78.0 + 20.0 * sin(t * 0.3 + i)
		var z := _frente(x) - 24.0 - 9.0 * (i % 3)
		var y := agua(x, z) + 0.6 * sin(t * 1.7 + i * 2.0)
		_n_barcas.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 1.3 + t * 0.12) * Basis(Vector3(0, 0, 1), 0.35 * sin(t * 1.3 + i)) * Basis(Vector3.RIGHT, 0.3 + 0.3 * sin(t * 1.1 + i * 3.0)) * Basis.from_scale(Vector3.ONE * (9.0 + i % 3 * 2.0)), Vector3(x, y, z)))
	var r := 0
	for id in _presos:
		var c: CocheSim = carrera.coches[id]
		if r < 5 and carrera._cerca_camara(c.pos, 200.0):
			var e := maxf(2.2, c.semi + 0.7)
			_n_flot.set_instance_transform(r, Transform3D(c.base * Basis.from_scale(Vector3(maxf(1.7, c.radio_c + 0.8), 1.7, e)), c.pos + Vector3(0, 0.55, 0)))
			r += 1
	for q in range(r, 5):
		_n_flot.set_instance_transform(q, NADA)
	_mueve_cae()
	_suena_mar(dt)
	_mira_atras()


func _mira_atras() -> void:          # el retrovisor se pinta un cuadro sí y otro no
	if _espejo == null:
		if _baja or _sin_espejo:
			return
		_sin_espejo = true
		if not carrera.demo and carrera.jugadores_coches.filter(func(c): return not c.remoto).size() == 1:
			_espejo = SubViewport.new()
			_espejo.size = Vector2i(384, 120)
			_espejo.render_target_update_mode = SubViewport.UPDATE_DISABLED
			_espejo.positional_shadow_atlas_size = 0
			add_child(_espejo)
			_espejo_cam = Camera3D.new()
			_espejo_cam.fov = 34.0
			_espejo_cam.near = 0.3
			_espejo_cam.far = 2400.0
			_espejo.add_child(_espejo_cam)
		return
	if carrera.estado != "corriendo" or Engine.get_process_frames() % 2 == 0:
		_espejo.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	for c: CocheSim in carrera.jugadores_coches:
		if c.remoto:
			continue
		if _espejo.world_3d == null and get_viewport() != null:
			_espejo.world_3d = get_world_3d()
		var y := atan2(c.vel.x, c.vel.z) if absf(c.vf) > 6.0 and c.vf > 0.0 else c.yaw
		var f := Vector3(sin(y), 0, cos(y))
		_espejo_cam.global_transform = Transform3D(Basis.looking_at(-f + Vector3(0, 0.03, 0)), c.pos - f * (c.semi + 0.6) + Vector3(0, 3.4, 0))
		_espejo.render_target_update_mode = SubViewport.UPDATE_ONCE


func _mueve_cae() -> void:
	for o: Dictionary in _cae:
		if float(o["t0"]) < 0.0:
			continue
		var g: Dictionary = _n_cae[o["i"]]
		var n: Node3D = g["n"]
		if n == null:
			continue
		var u := t - float(o["t0"])
		var dur: float = TARDA[o["tipo"]]
		var di: Vector3 = o["dir"]
		var piv: Vector3 = o["piv"]
		if u < CRUJE:          # cruje y tiembla
			n.position = piv + Vector3(sin(u * 53.0), 0, cos(u * 47.0)) * 0.07 * u
			continue
		var w := clampf((u - CRUJE) / dur, 0.0, 1.0)
		if o["tipo"] == "vano":
			var y := 4.9 * pow(maxf(0.0, u - CRUJE), 2.0)
			n.position = piv - Vector3(0, y, 0)
			n.rotation = Vector3(0.05, 0, 0.08) * y * 0.12
			n.visible = y < piv.y + 25.0
			continue
		n.basis = Basis(Vector3.UP.cross(di), 1.50 * pow(w, 2.3))
		n.position = piv
		if w >= 1.0:          # rota contra el suelo: queda el montón
			n.visible = false
			var es: MeshInstance3D = g["esc"]
			if not es.visible:
				var e: Array = g["e"]
				es.visible = true
				var p := Vector3(float(e[0]), 0, float(e[1]))
				p.y = altura(p.x, p.z) - (float(e[4]) * 0.26 if o["hecho"] else 0.0)
				es.transform = Transform3D(Basis(Vector3.UP, float(e[2]) + PI * 0.5) * Basis.from_scale(Vector3(float(e[3]), float(e[4]), (float(e[5]) + 2.0) / 0.72)), p + Vector3(0, 0.05, 0))
	for q in range(_polvo.size() - 1, -1, -1):          # la polvareda sigue un rato
		var pp: Array = _polvo[q]
		if t - float(pp[1]) > 1.6:
			_polvo.remove_at(q)
		elif carrera._cerca_camara(pp[0], 180.0) and randf() < 0.5:
			carrera._saltar_trozos((pp[0] as Vector3) + Vector3(randf_range(-7, 7), 0.5, randf_range(-7, 7)), Vector3(randf_range(-2, 2), 4.0 * float(pp[2]), randf_range(-2, 2)), 2, Color(0.40, 0.39, 0.37))


func _suena_mar(dt: float) -> void:
	var m := INF
	if carrera.estado in ["cuenta", "corriendo"] and not carrera.demo:
		for c: CocheSim in carrera.jugadores_coches:
			if not c.remoto and _mar[c.id] == 0:
				m = minf(m, maxf(0.0, _margen(c.pos)))
		if not _sirena and carrera.estado == "cuenta":
			_sirena = true
			Son.ui("sirena", 0.8)
	var v := 0.0 if m == INF else 0.14 + 0.95 * exp(-m / 120.0)
	var ya := db_to_linear(_ruido.volume_db)
	_ruido.volume_db = linear_to_db(maxf(0.0001, move_toward(ya, v, dt * 0.8)))
	if v > 0.0 and not _ruido.playing and Son.yo != null and is_instance_valid(Son.yo):
		_ruido.stream = Son.yo._s("b_ola")
		_ruido.play()


# ------------------------------------------------------------------ red y plano del cuadro

func empaquetar(a: PackedFloat32Array) -> void:
	a.append(zf)


func desempaquetar(a: PackedFloat32Array, i: int) -> int:
	_zf_red = a[i]
	return i + 1


## Una carta náutica con lo que queda de isla: el agua la va tapando. Debajo, los salvavidas, lo cerca que viene la ola y los que quedan
func pinta(ci: Control, c: CocheSim, o: Vector2, e: float, fuente: Font) -> void:
	var an := 118.0 * e
	var al := 196.0 * e
	ci.draw_rect(Rect2(o + Vector2(4, 6) * e, Vector2(an, al)), Color(0, 0, 0, 0.35))
	ci.draw_rect(Rect2(o, Vector2(an, al)), Color(0.60, 0.65, 0.66))
	ci.draw_rect(Rect2(o + Vector2(3, 3) * e, Vector2(an - 6 * e, al - 6 * e)), Color(0.16, 0.20, 0.23), false, 1.5 * e)
	var k := (al - 36.0 * e) / 3000.0
	var pon := func(p: Vector2) -> Vector2: return o + Vector2(an * 0.5 - p.x * k * 2.0, al - 28.0 * e - (p.y + 60.0) * k)
	var is_ := PackedVector2Array()
	for p in _costa:
		is_.append(pon.call(p))
	ci.draw_colored_polygon(is_, Color(0.40, 0.42, 0.38))
	ci.draw_circle(pon.call(Vector2(60, 2684)), 100.0 * k * 1.5, Color(0.40, 0.42, 0.38))
	is_.append(is_[0])
	ci.draw_polyline(is_, Color(0.12, 0.15, 0.17), 1.2 * e)
	var l := PackedVector2Array()
	for q in range(_rutas.size() - 1, -1, -1):
		l.clear()
		var p: PackedVector3Array = _rutas[q]["pts"]
		for i in range(0, p.size(), 8):
			l.append(pon.call(Vector2(p[i].x, p[i].y)))
		ci.draw_polyline(l, Color(0.86, 0.85, 0.78) if q == 0 else Color(0.74, 0.74, 0.70, 0.85), (1.8 if q == 0 else 1.1) * e)
	for q: Array in _rotos:
		var p := punto((float(q[0]) + float(q[1])) * 0.5, 0.0)
		ci.draw_circle(pon.call(Vector2(p.x, p.z)), 2.6 * e, Color(0.75, 0.10, 0.06))
	var yf: float = clampf((pon.call(Vector2(0, zf)) as Vector2).y, o.y + 4.0 * e, o.y + al - 22.0 * e)          # la ola
	ci.draw_rect(Rect2(o.x + 3.5 * e, yf, an - 7.0 * e, o.y + al - 21.0 * e - yf), Color(0.05, 0.13, 0.18, 0.80))
	l.clear()
	for i in 13:
		l.append(Vector2(o.x + 4.0 * e + (an - 8.0 * e) * i / 12.0, yf + (2.2 * e if i % 2 == 0 else -2.2 * e)))
	ci.draw_polyline(l, Color(0.90, 0.95, 0.97), 1.8 * e)
	for w: CocheSim in carrera.jugadores_coches:
		if w != c and _mar.size() > w.id and _mar[w.id] == 0:
			ci.draw_circle(pon.call(Vector2(w.pos.x, w.pos.z)), 2.6 * e, w.color)
	var hu := _mar.size() > c.id and _mar[c.id] == 1
	if not hu:
		var yo: Vector2 = pon.call(Vector2(c.pos.x, c.pos.z))
		ci.draw_circle(yo, 4.2 * e, Color.WHITE)
		ci.draw_circle(yo, 3.0 * e, Color(0.88, 0.14, 0.08))
	ci.draw_circle(pon.call(Vector2(60, 2700)), 2.6 * e, Color(1.0, 0.86, 0.42))
	var z := _zona[c.id] if _zona.size() > c.id else 0
	var tx: String = DESVIOS[_rutas[z - 100]["nom"]][1] if z >= 100 else ZONAS[maxi(0, z)][2]
	var fs := int(14.0 * e)
	ci.draw_rect(Rect2(o + Vector2(0, al - 20.0 * e), Vector2(an, 20.0 * e)), Color(0.10, 0.13, 0.15))
	ci.draw_string(fuente, o + Vector2((an - fuente.get_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x) * 0.5, al - 5.0 * e), tx, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.90, 0.92, 0.90))
	if _vidas.size() <= c.id:
		return
	if _espejo != null and not c.remoto and carrera.estado == "corriendo" and c.llegada < 0.0 and not hu and not _presos.has(c.id):
		var w := 300.0 * e
		var r := Rect2(ci.size.x * 0.5 - w * 0.5, 62.0 * e, w, w * 0.3125)
		ci.draw_rect(r.grow(4.0 * e), Color(0.03, 0.035, 0.04))
		ci.draw_texture_rect(_espejo.get_texture(), Rect2(r.position, Vector2(-r.size.x, r.size.y)), false)
	var b := o + Vector2(0, al + 6.0 * e)
	ci.draw_rect(Rect2(b, Vector2(an, 62.0 * e)), Color(0.05, 0.07, 0.08, 0.78))
	for i in SALVAVIDAS:
		var p := b + Vector2((20.0 + i * 39.0) * e, 14.0 * e)
		var hay := i < _vidas[c.id]
		ci.draw_arc(p, 7.5 * e, 0.0, TAU, 24, Color(0.93, 0.91, 0.86) if hay else Color(0.3, 0.33, 0.35, 0.6), 4.5 * e)
		if hay:
			for q in 4:
				ci.draw_arc(p, 7.5 * e, q * PI * 0.5 + 0.5, q * PI * 0.5 + 1.1, 6, Color(0.80, 0.14, 0.10), 4.6 * e)
	var me := maxf(0.0, _margen(c.pos))
	var tm := "A SALVO" if c.llegada >= 0.0 else ("AHOGADO" if hu else "OLA A %d m" % int(me))
	var cm := Color(1.0, 0.72, 0.2)
	if me < 90.0 and c.llegada < 0.0 or hu:
		cm = Color(1.0, 0.25, 0.15) if fmod(t, 0.4) < 0.25 else Color(1.0, 0.75, 0.65)
	ci.draw_string(fuente, b + Vector2(8, 39) * e, tm, HORIZONTAL_ALIGNMENT_LEFT, -1, int(15.0 * e), cm)
	ci.draw_string(fuente, b + Vector2(8, 56) * e, "QUEDAN %d" % _quedan, HORIZONTAL_ALIGNMENT_LEFT, -1, int(13.0 * e), Color(0.80, 0.84, 0.86))
