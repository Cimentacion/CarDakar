extends Node3D
## DAKAR PURO: trece etapas de desierto, una por carrera. Un minuto cada una y al taller.
## El relieve, la luz y las piedras salen de pruebas/dakar (etapas.py, exporta.py); aquí se monta, se conduce y se fastidia.
## +z es hacia delante en la salida y +x, la izquierda.

const es_momia := true          # manda el minuto, como en el valle de la momia
const es_marea := false
const es_recta := false
const es_autopista := false
const es_dakar := true
const Son := preload("res://scripts/Audio.gd")

## Por orden de carrera: archivo, nombre, lo que tiene de malo, frase para el cartel
const ETAPAS := [
	["erg", "MAR DE DUNAS", "Cordones ciegos: no sabes qué hay detrás"],
	["laberinto", "EL LABERINTO ROJO", "Horquillas entre paredes y callejones sin salida"],
	["salar", "EL SALAR", "A fondo sobre la sal. Fuera de la costra, barro"],
	["nubes", "EL PUERTO DE LAS NUBES", "Bancos de nubes y un barranco a cada lado"],
	["camello", "HIERBA DE CAMELLO", "Miles de montículos: el que corre, rebota"],
	["bajada", "LA GRAN BAJADA", "Trescientos metros de arena cuesta abajo hasta el mar"],
	["rayos", "EL WADI DE LOS RAYOS", "Barro, pedruscos… y el rayo busca al que vuela"],
	["sierra", "LA SIERRA NEGRA", "Montañas de cuatrocientos metros: aquí no vuela nadie"],
	["leones", "LOS LEONES DE BARRO", "Talco hasta los ejes y rocas talladas por el viento"],
	["noche", "LA NOCHE DEL ERG", "Sin luz: sigue las bengalas"],
	["blanco", "EL DESIERTO BLANCO", "Setas de tiza: eslalon o parachoques"],
	["muralla", "LA MURALLA DE POLVO", "Una tormenta de arena viene de frente"],
	["volcan", "EL VOLCÁN", "Por el borde del cráter, con la lava esperando abajo"]]
const MULTA := 120.0          # metros que cuesta saltarse un control
const LIMITE := {"laberinto": 60.0, "sierra": 120.0, "salar": 150.0, "nubes": 70.0, "volcan": 140.0, "rayos": 95.0}

static var toca := -1          # la que viene (la elige Main; por la semilla la saben todos los móviles)

var etapa := 0
var clave := ""
var fin := -1.0
var t := 0.0
var carrera
var s := {}
var _boca := 1.0e9
var _sup := PackedFloat32Array([500.0])
var _meta := 6000.0
var _baja := false
var _acabado := false
var _desde := float(OS.get_environment("PYC_DESDE")) if OS.get_environment("PYC_DESDE") != "" else -1.0

var _dat := PackedByteArray()
var _tej := PackedInt32Array()
var _cel := PackedInt32Array()          # casilla de 64 m → teja de cerca
var _lej := PackedInt32Array()          # casilla de 512 m → teja lejana
var _cx := 0
var _cz := 0
var _cn := 0
var _cm := 0
var _lx := 0
var _lz := 0
var _ln := 0
var _lm := 0
var _yr := PackedFloat32Array()
var _cur := PackedFloat32Array()
var _ruta: Ruta
var _dur := {}          # Vector2i(8 m) → [x, z, radio, alto…]
var _con: Array = []          # controles: metros de ruta
var _anc: Array = []          # y medio ancho de cada uno
var _puerta := 15.0

# por coche
var _sig := PackedInt32Array()          # próximo control
var _multa := PackedFloat32Array()
var _pasos := {}          # jugador → [true/false por control]
var _lejos_t := PackedFloat32Array()
var _firme := PackedFloat32Array()
var _av_ant := PackedFloat32Array()
var _av_t := PackedFloat32Array()
var _cae_t := PackedFloat32Array()
var _destello := {}          # jugador → segundos de luz verde o roja en el panel (signo)

var _mats := {}
var _mallas := {}
var _heli: Node3D
var _rotor: MeshInstance3D
var _heli_p := Vector3.INF
var _telon: Array = []
var _losa := Vector4(0, 1, 1.0e6, 1.0e6)          # la tormenta: rumbo (x, z) y entre qué metros está
var _extra := 0.0
var _rayo_t := 4.0
var _rayo_p := Vector3.INF
var _aro: MeshInstance3D
var _polv: Array = []
var _soplo := PackedFloat32Array()


func elige(semilla: int) -> void:
	etapa = posmod(semilla, ETAPAS.size())
	if OS.get_environment("PYC_ETAPA") != "":   # TODO-TESTEO
		etapa = int(OS.get_environment("PYC_ETAPA"))
	clave = ETAPAS[etapa][0]
	var r := load("res://modelos/dk_%s.res" % clave) as Resource
	s = r.get_meta("s")
	_dat = r.get_meta("dat")
	_tej = r.get_meta("tejas")
	_yr = r.get_meta("yr")
	_cur = r.get_meta("curva")
	_meta = float(s["meta"])
	_puerta = float(s["puerta"])
	for q: Array in s["controles"]:
		_con.append(float(q[0]))
		_anc.append(float(q[1]))
	# qué teja hay en cada sitio
	var a := Vector2i(1 << 30, 1 << 30)
	var b := -a
	var al := a
	var bl := b
	for i in range(0, _tej.size(), 4):
		var p := Vector2i(_tej[i], _tej[i + 1])
		var l := _tej[i + 2] * 16
		if l <= 128:
			a = a.min(p)
			b = b.max(p + Vector2i(l, l))
		elif l == 512:
			al = al.min(p)
			bl = bl.max(p + Vector2i(l, l))
	_cx = a.x
	_cz = a.y
	_cn = (b.x - a.x) / 64
	_cm = (b.y - a.y) / 64
	_lx = al.x
	_lz = al.y
	_ln = (bl.x - al.x) / 512
	_lm = (bl.y - al.y) / 512
	_cel.resize(_cn * _cm)
	_cel.fill(-1)
	_lej.resize(_ln * _lm)
	_lej.fill(-1)
	for i in range(0, _tej.size(), 4):
		var l := _tej[i + 2] * 16
		if l == 512:
			_lej[(_tej[i + 1] - _lz) / 512 * _ln + (_tej[i] - _lx) / 512] = i
		elif l <= 128:
			for z in l / 64:
				for x in l / 64:
					_cel[((_tej[i + 1] - _cz) / 64 + z) * _cn + (_tej[i] - _cx) / 64 + x] = i
	var du: PackedFloat32Array = r.get_meta("duro")
	for i in range(0, du.size(), 4):
		var ra := du[i + 2]
		for x in range(int(floorf((du[i] - ra) / 8.0)), int(floorf((du[i] + ra) / 8.0)) + 1):
			for z in range(int(floorf((du[i + 1] - ra) / 8.0)), int(floorf((du[i + 1] + ra) / 8.0)) + 1):
				var k := Vector2i(x, z)
				var l: PackedFloat32Array = _dur.get(k, PackedFloat32Array())
				l.append_array(du.slice(i, i + 4))
				_dur[k] = l
	set_meta("cosas", r.get_meta("cosas"))
	set_meta("ruta", r.get_meta("ruta"))
	if clave == "muralla":
		var ru: PackedVector2Array = r.get_meta("ruta")
		var d := (ru[mini(600, ru.size() - 1)] - ru[0]).normalized()
		_losa = Vector4(d.x, d.y, 1.0e6, 1.0e6)


func col(k: String) -> Color:
	var q: Array = s["luz"][k]
	return Color(q[0], q[1], q[2])


## De qué color es el polvo que levantan los coches
func color_polvo() -> Color:
	var q: Array = s["polvo"]
	return Color(q[0], q[1], q[2])


func particulas() -> Array:
	match clave:
		"rayos":
			return [Efectos.lluvia(420 if not _baja else 200)]
		"muralla":
			return [Efectos.arena_viento(150 if not _baja else 70, Color(0.74, 0.47, 0.25, 0.35))]
		"volcan":
			return [Efectos.arena_viento(50, Color(0.35, 0.30, 0.30, 0.5))]
		"erg", "leones", "bajada":
			return [Efectos.arena_viento(60 if not _baja else 30, Color(0.93, 0.78, 0.55, 0.20))]
	return []


func nombre() -> String:
	return ETAPAS[etapa][1]


# ------------------------------------------------------------------ el suelo

func _teja(x: float, z: float) -> int:
	var i := floori((x - _cx) / 64.0)
	var j := floori((z - _cz) / 64.0)
	if i >= 0 and j >= 0 and i < _cn and j < _cm:
		var q := _cel[j * _cn + i]
		if q >= 0:
			return q
	i = floori((x - _lx) / 512.0)
	j = floori((z - _lz) / 512.0)
	return _lej[j * _ln + i] if i >= 0 and j >= 0 and i < _ln and j < _lm else -1


## Los mismos triángulos que se ven
func altura(x: float, z: float, _y := NAN) -> float:
	var q := _teja(x, z)
	if q < 0:
		return -60.0
	var p := float(_tej[q + 2])
	var fx := (x - _tej[q]) / p
	var fz := (z - _tej[q + 1]) / p
	var ix := clampi(int(fx), 0, 15)
	var iz := clampi(int(fz), 0, 15)
	fx -= ix
	fz -= iz
	var k := _tej[q + 3] + (iz * 17 + ix) * 4
	var hb := _dat[k + 4] * 256 + _dat[k + 5]
	var hc := _dat[k + 68] * 256 + _dat[k + 69]
	if fx + fz <= 1.0:
		var ha := _dat[k] * 256 + _dat[k + 1]
		return (ha + (hb - ha) * fx + (hc - ha) * fz) * 0.02 - 450.0
	var hd := _dat[k + 72] * 256 + _dat[k + 73]
	return (hd + (hc - hd) * (1.0 - fx) + (hb - hd) * (1.0 - fz)) * 0.02 - 450.0


## Lo blando (x), la roca (y) y cuánto sol da (z) en este punto
func _firme_de(x: float, z: float) -> Vector3:
	var q := _teja(x, z)
	if q < 0:
		return Vector3(0.3, 0.0, 1.0)
	var p := float(_tej[q + 2])
	var k := _tej[q + 3] + (clampi(roundi((z - _tej[q + 1]) / p), 0, 16) * 17 + clampi(roundi((x - _tej[q]) / p), 0, 16)) * 4
	return Vector3(_dat[k + 1156 * 2 + 3], _dat[k + 1156 + 3], _dat[k + 2]) / 255.0


func muestra(x: float, z: float, y := NAN) -> Vector4:
	var h := altura(x, z, y)
	var f := _firme_de(x, z)
	var bl := f.x
	var mu := 1.0 + 0.12 * f.y
	var ru := 0.18 + 0.5 * f.y
	match clave:
		"salar":
			mu = 1.12
			ru = 0.05
			if bl > 0.5:          # la salmuera: atrapa y resbala
				return Vector4(h, 0.97, 0.7, 0.2)
		"rayos":
			mu = 0.92
			ru = 0.45
			if bl > 0.55:
				return Vector4(h, 0.90, 0.72, 0.25)
		"leones":
			ru = 0.12
		"laberinto", "nubes", "sierra", "volcan", "blanco":
			ru = 0.30 + 0.4 * f.y
			if clave == "volcan" and bl > 0.9:
				return Vector4(h, 0.6, 0.8, 0.5)
		"camello":
			ru = 0.34
	return Vector4(h, minf(bl * bl * 1.12, 0.9), mu, ru)          # la pista está pisada: lo blando de verdad empieza al salirse


func pared(x: float, z: float) -> float:
	return 40.0 - absf(_ruta.proyectar(x, z).y) if _ruta != null else 40.0


func _bil(_m: PackedFloat32Array, _x: float, _z: float) -> float:
	return 500.0


func trazar(ru: Ruta) -> void:
	_ruta = ru
	var p: PackedVector2Array = get_meta("ruta")
	var n := p.size()
	ru.puntos = p.duplicate()
	for i in n:
		ru.dirs.append((p[mini(i + 1, n - 1)] - p[maxi(i - 1, 0)]).normalized())
	ru._llenar_rejilla(n)
	for q: Array in s["curvas"]:
		ru.curvas.append({"avance": float(q[0]), "signo": float(q[1]), "grados": float(q[2]), "largo": float(q[3])})


func punto(av: float, lado: float) -> Vector3:
	if av < 0.0:
		return Vector3(lado, altura(lado, av), av)
	var q := _ruta.punto(av, lado)
	return Vector3(q.x, altura(q.x, q.y), q.y)


func rumbo_de(av: float) -> float:
	return 0.0 if av <= 0.0 else _ruta.rumbo(av)


func ancho(_av: float) -> float:
	return _puerta


func cabe(x: float, z: float) -> bool:
	return absf(_ruta.proyectar(x, z).y) < _puerta * 2.0


func meta() -> float:
	return _meta


func nota(c: CocheSim) -> float:
	return 1.0e6 - c.llegada if c.llegada >= 0.0 else c.progreso


func y_ruta(av: float) -> float:
	var u := clampf(av / 5.0, 0.0, _yr.size() - 1.001)
	var i := int(u)
	return lerpf(_yr[i], _yr[i + 1], u - i)


# ------------------------------------------------------------------ los coches

func empieza(c_) -> void:
	carrera = c_
	if _logd:   # TODO-TESTEO
		printerr("ETAPA %d %s" % [etapa + 1, nombre()])
	var n: int = carrera.coches.size()
	for a in [_sig, _multa, _lejos_t, _firme, _av_ant, _av_t, _cae_t, _soplo]:
		a.resize(n)
	for c: CocheSim in carrera.coches:
		c.gasto_k = 0.55          # se va a fondo y con el suelo blando: que un depósito cunda
	for c: CocheSim in carrera.jugadores_coches:
		_pasos[c.id] = []
		_destello[c.id] = 0.0


func proyecta(c: CocheSim) -> Vector3:
	if c.pos.z < 2.0 and c.avance < 40.0:
		return Vector3(c.pos.z, c.pos.x, 0)
	return _ruta.proyectar(c.pos.x, c.pos.z, c.ruta_idx)


var _tic := 0
var _logd := OS.get_environment("PYC_LOGD") != ""   # TODO-TESTEO
var _nres := 0
var _fallos := {}
var _ngru := 0

func paso(dt: float) -> void:
	t = carrera.tiempo
	_tic += 1
	var corre: bool = carrera.estado == "corriendo"
	if corre and _desde >= 0.0:          # TODO-TESTEO: PYC_DESDE=metro empieza ahí
		for c: CocheSim in carrera.jugadores_coches:
			_firme[c.id] = _desde
			c.avance = _desde
			c.ruta_idx = _ruta.indice(_desde)
			while _sig[c.id] < _con.size() and _con[_sig[c.id]] < _desde:
				_sig[c.id] += 1
				_pasos[c.id].append(true)
			_al_camino(c, 25.0)
		_desde = -1.0
	_tormenta()
	for c: CocheSim in carrera.coches:
		_coche(c, dt, corre)
	if clave == "rayos" and corre:
		_rayos(dt)
	if clave == "volcan" and corre:
		_vapores(dt)
	if _logd and corre and int(t) != int(t - dt):   # TODO-TESTEO
		var vo := 0
		var mu := 0
		var pa := 0
		for c: CocheSim in carrera.coches:
			vo += int(c.volcado_t > 0.0)
			mu += int(_multa[c.id] > 0.0)
			pa += _sig[c.id]
		printerr("DKR t=%.0f volcados=%d con_multa=%d controles=%d rescates=%d gruas=%d fallos=%s" % [t, vo, mu, pa, _nres, _ngru, _fallos])
	carrera._frena_en_meta(dt)
	if corre and not _acabado and carrera.rol != "cliente" and not carrera.demo:
		if carrera.jugadores_coches.all(func(c): return c.llegada >= 0.0) and not carrera.jugadores_coches.is_empty():
			_acabado = true
			carrera._fin_t = 5.0


func _coche(c: CocheSim, dt: float, corre: bool) -> void:
	var i := c.id
	if corre:
		_controles(c)
		c.progreso = minf(c.avance, _meta) - c.avance_salida - _multa[i]
		if c.llegada < 0.0 and c.avance >= _meta:
			carrera._llega(c)
	if c.remoto or c.rebobina_t > 0.0 or c.golf != null and c.golf.fase != "libre":
		return
	if not c.atraviesa() and (c.es_jugador or (_tic + i) % 2 == 0):
		if not c.arana:
			_paredes(c)
		_piedras(c)
	if c.llegada >= 0.0:
		var tope := maxf(0.0, (_meta + 70.0 + float((i * 37) % 130) - c.avance) * 0.5)
		if c.vf > tope:
			c.vel *= maxf(0.0, tope / c.vf) if tope > 0.5 else exp(-6.0 * dt)
	if not corre or c.llegada >= 0.0:
		return
	var su := altura(c.pos.x, c.pos.z)
	var yr := y_ruta(c.avance)
	var lat := absf(c.lateral)
	# hacia arriba no hay nada que ganar: el viento de altura lo baja otra vez
	if not c.en_suelo and c.pos.y - su > 9.0:
		c.vel.y -= minf(14.0, (c.pos.y - su - 9.0) * 1.1) * dt
	if lat < (_puerta if c.avance > 180.0 else 60.0) and c.en_suelo and su > yr - 8.0 and c.volcado_t <= 0.0:
		_firme[i] = c.avance
	# al barranco, a la lava o al mar
	var fondo := false
	match clave:
		"nubes":
			fondo = c.pos.y < yr - 24.0
		"volcan":
			var ce: Array = s["centro"]
			var de := Vector2(c.pos.x - float(ce[0]), c.pos.z - float(ce[1])).length()
			fondo = de < float(ce[2]) - 20.0 and c.pos.y < float(ce[3]) - 34.0
			if c.en_suelo and _firme_de(c.pos.x, c.pos.z).x > 0.92 and c.pos.y - su < 1.0:          # pisar una colada
				c.vel.x *= exp(-1.1 * dt)
				c.vel.z *= exp(-1.1 * dt)
				if c.fuego_t <= 0.0:
					c.fuego_t = 3.0
					c.recibir("calambre")
		"bajada":
			fondo = su < -2.4 and c.pos.y < -1.0
	if fondo:
		_cae_t[i] += dt
		if _cae_t[i] > (0.9 if clave == "nubes" else 0.6):
			_rescate(c)
			return
	else:
		_cae_t[i] = 0.0
	# demasiado lejos: primero el viento, después el helicóptero
	var lim := float(LIMITE.get(clave, 170.0))
	if lat > lim:
		var d := _ruta.direccion(c.avance)
		var k := (lat - lim) / 40.0
		c.vel -= Vector3(d.y, 0, -d.x) * signf(c.lateral) * minf(14.0, 7.0 + 7.0 * k) * dt
		_lejos_t[i] += dt
		if c.es_jugador and c.aviso_t <= 0.0:
			c.avisar("¡FUERA DE LA RUTA!", 0.7)
		if _lejos_t[i] > 4.0 or lat > lim + 90.0:
			_rescate(c)
			return
	else:
		_lejos_t[i] = maxf(0.0, _lejos_t[i] - dt)
	if _soplo[i] > 0.0:
		_soplo[i] -= dt
	if _dentro_losa(c.pos) > 0.5 and c.en_suelo:          # dentro de la tormenta el viento va de lado y a rachas
		var d := _ruta.direccion(c.avance)
		c.vel += Vector3(d.y, 0, -d.x) * sin(t * 0.9 + 1.3 * sin(t * 0.37)) * 4.2 * dt * clampf(1300.0 / maxf(300.0, float(c.st["masa_kg"])), 0.5, 1.6)
	if not c.es_jugador:
		_empuja(c, dt)
	elif c.en_suelo and c.gas > 0.3 and c.motor_on and c.volcado_t <= 0.0 and c.vf > -1.5:          # con el primer cacharro también se sube
		if c.base.z.y > 0.02 and c.vf < 26.0:
			c.vel += c.base.z * (9.8 * 0.85 * minf(c.base.z.y, 0.40)) * c.gas * smoothstep(26.0, 14.0, c.vf) * dt
		if c.vf < 17.0 and lat < _puerta + 6.0:
			c.vel += c.base.z * 3.6 * c.gas * clampf((17.0 - c.vf) * 0.3, 0.0, 1.0) * dt
	# atascado: la organización lo saca
	if c.gas > 0.5 and c.motor_on and absf(c.vf) < 1.4 and c.volcado_t <= 0.0 and c.parado_t <= 0.0 and c.hielo_t <= 0.0 and c.rezo_t <= 0.0 and t > 5.0:
		c.varado_t += dt
		if c.varado_t > 3.0:
			_al_camino(c, 8.0)
			return
	else:
		c.varado_t = maxf(0.0, c.varado_t - dt * 2.0)
	if absf(c.avance - _av_ant[i]) > 6.0 or c.volcado_t > 0.0 or c.gas < 0.2:
		_av_ant[i] = c.avance
		_av_t[i] = t
	elif t - _av_t[i] > 5.0:
		_av_t[i] = t
		_al_camino(c, 8.0)


## Los rivales que se ahogan en una cuesta suben igual, y ninguno se queda sin fuelle en la arena
func _empuja(c: CocheSim, dt: float) -> void:
	if not c.en_suelo or c.gas < 0.4 or not c.motor_on or c.volcado_t > 0.0 or absf(wrapf(c.ia_yaw - c.yaw, -PI, PI)) > 0.7:
		return
	var v := minf(15.0 + float((c.id * 7) % 11), float(c.get_meta("tope_curva", 999.0)))
	if c.vf < v:
		c.vel += c.base.z * minf(7.0 * dt, v - c.vf)


## Pasar entre los dos mástiles. Por fuera cuesta metros
func _controles(c: CocheSim) -> void:
	var i := c.id
	while _sig[i] < _con.size() and c.avance >= _con[_sig[i]]:
		var bien := absf(c.lateral) <= float(_anc[_sig[i]]) + 2.0
		_sig[i] += 1
		if bien:          # avituallamiento: algo de gasolina y un respiro para el motor
			c.combustible = minf(float(c.st["deposito"]), c.combustible + maxf(1.0, float(c.st["deposito"]) * 0.08))
			c.temp = maxf(0.0, c.temp - 0.12)
		else:
			_multa[i] += MULTA
			_fallos[_sig[i] - 1] = int(_fallos.get(_sig[i] - 1, 0)) + 1
		if c.es_jugador:
			_pasos[i].append(bien)
			_destello[i] = 0.7 if bien else -1.2
			if not c.remoto:
				if bien:
					c.suena("clic", 0.9, 1.25)
				else:
					c.suena("alarma", 0.7)
					c.avisar("CONTROL SALTADO  −%d m" % int(MULTA), 1.8)


## Lo que paga la organización por los controles: [letrero, euros]
func prima(c: CocheSim) -> Array:
	var l: Array = _pasos.get(c.id, [])
	var n := 0
	for q in l:
		n += int(q)
	var eu := n * 40 + (150 if n >= 3 and n == l.size() else 0)
	return ["Controles %d de %d%s" % [n, l.size(), " · etapa limpia" if n >= 3 and n == l.size() else ""], eu]


func _rescate(c: CocheSim) -> void:
	var antes := c.avance
	_nres += 1
	_al_camino(c, 0.0)
	if c.es_jugador and antes > 0.0:
		c.avisar("EL HELICÓPTERO TE DEVUELVE A LA PISTA", 1.8)


func _grua(c: CocheSim) -> void:
	_al_camino(c, 0.0)


func _al_camino(c: CocheSim, v: float) -> void:
	_ngru += 1
	var i := c.id
	var av := clampf(_firme[i], 0.0, _meta - 5.0)
	var la := 0.0
	for k in 6:          # un sitio sin pedruscos
		var p := punto(av, la)
		if _estorba(p, 2.6).x == INF:
			break
		la = [3.0, -3.0, 6.0, -6.0, 0.0][mini(k, 4)]
		if k == 4:
			av += 7.0
	c.pos = punto(av, la) + Vector3(0, 0.45, 0)
	c.avance = av
	c.lateral = la
	c.ruta_idx = _ruta.indice(av)
	c.yaw = _ruta.rumbo(av)
	c.ia_yaw = c.yaw
	c.yaw_rate = 0.0
	var ade := Vector3(sin(c.yaw), 0, cos(c.yaw))          # con las cuatro ruedas a la cuesta
	var ez := (Vector3(0, altura(c.pos.x + ade.x * 1.5, c.pos.z + ade.z * 1.5) - altura(c.pos.x - ade.x * 1.5, c.pos.z - ade.z * 1.5), 0) + ade * 3.0).normalized()
	var ex := Vector3.UP.cross(ez).normalized()
	c.base = Basis(ex, ez.cross(ex), ez)
	c.vel = ez * v
	c.vf = v
	c.giro_aire = Vector3.ZERO
	c.normal_suelo = c.base.y
	c.volcado_t = 0.0
	c.varado_t = 0.0
	c.en_suelo = false
	_cae_t[i] = 0.0
	_lejos_t[i] = 0.0
	_av_ant[i] = av
	_av_t[i] = t
	if c.rem != null:
		for q in c.rem.todos():
			q._listo = false


## Donde el suelo se pone de pie no se sube: se rebota
func _paredes(c: CocheSim) -> void:
	for q in 3:
		var k: float = [1.0, -1.0, 0.0][q] * c.semi
		var x := c.pos.x + c.base.z.x * k
		var z := c.pos.z + c.base.z.z * k
		if q == 2:
			var l := signf(c.lateral) * (c.radio_c + 0.4)
			x += c.base.x.x * l
			z += c.base.x.z * l
		var h := altura(x, z)
		if h - c.pos.y < (1.5 if q < 2 else 1.1) + absf(k) * 0.55:
			continue
		var g := Vector2(altura(x + 1.6, z) - altura(x - 1.6, z), altura(x, z + 1.6) - altura(x, z - 1.6)) / 3.2
		var m := g.length()
		if m < 1.25:
			continue
		var n := Vector3(-g.x / m, 0, -g.y / m)
		_rebota(c, n, minf((h - c.pos.y - 1.0) / m, 2.0), Vector3(x, c.pos.y + 0.7, z))
		return


func _rebota(c: CocheSim, n: Vector3, mete: float, donde: Vector3) -> void:
	c.pos.x += n.x * mete
	c.pos.z += n.z * mete
	var vn := c.vel.x * n.x + c.vel.z * n.z
	if vn >= 0.0:
		return
	var f := -vn
	var roza := 1.0 - minf(0.14, 0.004 + f * 0.006)
	c.vel.x = (c.vel.x - n.x * vn * 1.18) * roza
	c.vel.z = (c.vel.z - n.z * vn * 1.18) * roza
	c.vel.y = minf(c.vel.y, 3.0)
	var tg := Vector3(-n.z, 0, n.x)
	var de := tg.x * sin(c.yaw) + tg.z * cos(c.yaw)
	if not c.es_jugador or absf(de) < 0.35:
		var ru := _ruta.rumbo(c.avance)
		de = tg.x * sin(ru) + tg.z * cos(ru)
	if de < 0.0:
		tg = -tg
	c.yaw = lerp_angle(c.yaw, atan2(tg.x + n.x * 0.22, tg.z + n.z * 0.22), minf(0.4, (0.03 if c.es_jugador else 0.12) + f * 0.010))
	if f > 9.0:
		c.danar((f - 9.0) * 0.02, -n, 0.2)
		c.golpe = maxf(c.golpe, clampf(f / 24.0, 0.2, 1.0))
		c.golpe_dir = -n
	if f > 3.0 and carrera._t_chispa <= 0.0 and carrera._cerca_camara(c.pos, 55.0):
		carrera._t_chispa = 0.08
		carrera._echar_chispas(donde)
		if f > 8.0:
			carrera._saltar_trozos(donde, n * 4.0 + Vector3(0, 4.0, 0), 5, col("rebote") * 3.0 + Color(0.25, 0.2, 0.15))


## El pedrusco, la seta o el mástil que pisa este círculo: (hueco que falta con signo negativo, hacia dónde salir). x = INF si no hay
func _estorba(p: Vector3, r: float) -> Vector3:
	var l = _dur.get(Vector2i(floori(p.x / 8.0), floori(p.z / 8.0)))
	var o := Vector3(INF, 0, 0)
	if l == null:
		return o
	for i in range(0, l.size(), 4):
		var dx: float = p.x - l[i]
		var dz: float = p.z - l[i + 1]
		var m: float = l[i + 2] + r
		var d := dx * dx + dz * dz
		if d < m * m and p.y < l[i + 3]:
			var e := sqrt(d)
			if e - m < o.x:
				o = Vector3(e - m, dx / maxf(e, 0.01), dz / maxf(e, 0.01))
	return o


func _piedras(c: CocheSim) -> void:
	for q in 2:
		var p := c.pos + c.base.z * c.semi * (0.7 if q == 0 else -0.7)
		var o := _estorba(p, c.radio_c * 0.85)
		if o.x < INF:
			_rebota(c, Vector3(o.y, 0, o.z), minf(-o.x, 1.6), p + Vector3(0, 0.7, 0))


# ------------------------------------------------------------------ lo que fastidia en cada etapa

## La muralla: un tajo de tormenta de kilómetro y medio que viene de frente. Mismo reloj, misma tormenta en todos los móviles
func _tormenta() -> void:
	if clave != "muralla":
		return
	var u := maxf(0.0, t - 2.0)
	var e := 1180.0 - u * 25.0
	_losa.z = e
	_losa.w = e + 1150.0


func _dentro_losa(p: Vector3) -> float:
	var a := p.x * _losa.x + p.z * _losa.y
	return smoothstep(_losa.z, _losa.z + 40.0, a) * (1.0 - smoothstep(_losa.w - 60.0, _losa.w, a))


## Un rayo cada pocos segundos: primero se ve el aro en el suelo, y siempre va a por el que más alto va
func _rayos(dt: float) -> void:
	_rayo_t -= dt
	if _rayo_t <= 0.0 and _rayo_p == Vector3.INF:
		var mejor: CocheSim = null
		var nota_m := -INF
		for c: CocheSim in carrera.coches:
			if c.remoto or c.llegada >= 0.0 or c.volcado_t > 0.0:
				continue
			var cerca := carrera._cerca_camara(c.pos, 220.0) as bool
			var n := (c.pos.y - altura(c.pos.x, c.pos.z)) * 3.0 + float(c.st.get("vuela", 0.0)) * 14.0 + c.elev * 3.0 + randf() * 6.0 + (4.0 if c.es_jugador else 0.0) + (3.0 if cerca else -40.0)
			if n > nota_m:
				nota_m = n
				mejor = c
		if mejor != null:
			var ad := mejor.vel * 1.15          # donde estará si sigue igual
			var p := mejor.pos + Vector3(ad.x, 0, ad.z) + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))
			_rayo_p = Vector3(p.x, altura(p.x, p.z), p.z)
			_rayo_t = 1.15
			if _aro != null:
				_aro.visible = true
				_aro.position = _rayo_p + Vector3(0, 0.35, 0)
				var g := Vector3(altura(p.x - 3, p.z) - altura(p.x + 3, p.z), 6.0, altura(p.x, p.z - 3) - altura(p.x, p.z + 3)).normalized()
				_aro.basis = Basis(Quaternion(Vector3.UP, g))
		else:
			_rayo_t = 1.0
	elif _rayo_p != Vector3.INF and _rayo_t <= 0.0:
		var l: Array = []
		for c: CocheSim in carrera.coches:
			if not c.remoto:
				l.append(c)
		carrera.clima.rayo_en(_rayo_p, l)
		_rayo_p = Vector3.INF
		_rayo_t = randf_range(1.8, 3.6)
		if _aro != null:
			_aro.visible = false


## Las bocas de vapor soplan por turnos: si pasas por encima, arriba que vas
func _vapores(dt: float) -> void:
	var l: Array = s["vapor"]
	for k in l.size():
		if not _sopla(k):
			continue
		var x := float(l[k][0])
		var z := float(l[k][1])
		for c: CocheSim in carrera.coches:
			if c.remoto or _soplo[c.id] > 0.0 or absf(c.pos.x - x) > 3.4 or absf(c.pos.z - z) > 3.4 or c.pos.y > float(l[k][2]) + 7.0:
				continue
			_soplo[c.id] = 1.2
			c.lanzar(Vector3(0, 8.5, 0), Vector3(randf_range(-1, 1), randf_range(-0.6, 0.6), randf_range(-1, 1)) * 0.5, "")


func _sopla(k: int) -> bool:
	return fmod(t + k * 1.37, 3.4) < 1.5


# ------------------------------------------------------------------ rivales

func ia(c: CocheSim, azar: float) -> void:
	var v := maxf(0.0, c.vf)
	var mira := 9.0 + v * 0.62
	var w := maxf(3.0, _puerta - 5.0)
	var l := clampf(c.ia_carril / 42.0, -1.0, 1.0) * w
	var em := float(s["embudo"][1])
	if c.avance < em:          # de la parrilla ancha a la pista, poco a poco
		l = lerpf(clampf(c.ia_carril * 1.25, -56.0, 56.0), l, smoothstep(30.0, em, c.avance + mira))
	var p := punto(c.avance + mira, l)
	# lo que haya en medio se rodea por el lado que quede más cerca
	if c.avance > 60.0:
		var d := Vector2(p.x - c.pos.x, p.z - c.pos.z)
		var la := d.length()
		d /= maxf(la, 0.1)
		var iz := Vector2(d.y, -d.x)
		var r := c.radio_c + 1.3
		var mejor := INF
		var gira := 0.0
		for q in 5:
			var e := 5.0 + (la - 4.0) * q * 0.25
			var x := c.pos.x + d.x * e
			var z := c.pos.z + d.y * e
			for o in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var li = _dur.get(Vector2i(floori(x / 8.0), floori(z / 8.0)) + o)
				if li == null:
					continue
				for i in range(0, li.size(), 4):
					var ex: float = li[i] - c.pos.x
					var ez: float = li[i + 1] - c.pos.z
					var de := ex * d.x + ez * d.y
					var lt := ex * iz.x + ez * iz.y
					var m: float = li[i + 2] + r
					if de > 1.0 and de < la + 3.0 and de < mejor and absf(lt) < m:
						mejor = de
						gira = lt - m if lt > 0.0 else lt + m
						if absf(l + gira) > w + 3.0:          # por ese lado se sale: por el otro
							gira = lt + m if lt > 0.0 else lt - m
		if mejor < INF:
			p += Vector3(iz.x, 0, iz.y) * gira * (la / maxf(mejor, 6.0))
	c.ia_yaw = atan2(p.x - c.pos.x, p.z - c.pos.z) + azar * 0.4
	var pide := 999.0
	var ag := (13.0 if not clave in ["salar", "laberinto"] else 15.0) * float(c.st["grip_duro"])
	for q in 5:
		var e := v * (0.2 + 0.5 * q)
		var i := clampi(int((maxf(0.0, c.avance) + e) / 5.0), 0, _cur.size() - 1)
		var k := absf(_cur[i])
		if k > 0.0008:
			pide = minf(pide, sqrt(ag / k + 2.0 * 7.0 * e * 0.8))
		if clave in ["erg", "noche", "bajada", "muralla"]:          # y antes de una cresta, que detrás no se ve
			var j := mini(i + 5, _yr.size() - 1)
			var cae := (_yr[i] - _yr[j]) / 25.0
			if cae > 0.12:
				pide = minf(pide, 34.0 + e * 0.35)
	c.set_meta("tope_curva", pide)


# ------------------------------------------------------------------ cámara

func corrige_camara(p: Vector3, _coche: Vector3) -> Vector3:
	p.y = maxf(p.y, altura(p.x, p.z) + 0.9)
	return p


func camara_fin(c: CocheSim, cam: Camera3D) -> bool:
	if carrera.estado == "cuenta" and float(carrera.cuenta) > 0.8:          # se ve por dónde se va: de lo alto de la etapa a la parrilla
		var u := smoothstep(0.0, 1.0, clampf((3.0 - float(carrera.cuenta)) / 2.2, 0.0, 1.0))
		var a := lerpf(330.0, -16.0, u)
		var o := punto(maxf(a, 0.0), 0.0)
		if a < 0.0:
			o = Vector3(c.pos.x * smoothstep(0.4, 1.0, u), 0.0, a)
		else:
			o.x = lerpf(o.x, c.pos.x, smoothstep(0.4, 1.0, u))
		o.y = maxf(y_ruta(maxf(a, 0.0)) + lerpf(46.0, 5.0, u), altura(o.x, o.z) + 5.0)
		var m := punto(maxf(a, 0.0) + lerpf(330.0, 50.0, u), 0.0)
		m.y = lerpf(m.y + 6.0, c.pos.y + 1.0, u)
		cam.global_transform = Transform3D(Basis.looking_at(m - o), o)
		return true
	if c.llegada >= 0.0 and t - c.llegada > 1.0:
		var u := t - c.llegada - 1.0
		var de := punto(_meta + 26.0, 9.0 - u * 0.6) + Vector3(0, 3.0 + u * 1.2, 0)
		if de.distance_to(c.pos) > 1.0:
			cam.global_transform = Transform3D(Basis.looking_at(c.pos + Vector3(0, 1.0, 0) - de), de)
		return true
	return false


# ------------------------------------------------------------------ luz y aire: todo sale de los números de la etapa

const COMUN := "
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, %s;
uniform vec3 sol;
uniform vec3 luz;
uniform vec3 cielo;
uniform vec3 rebote;
uniform vec3 hor;
uniform vec3 cen;
uniform vec3 glow;
uniform vec4 nieb;          // densidad, a qué altura se acumula, en cuántos metros se va, y cuánta
uniform float extra = 0.0;          // nube, polvo de los de delante…
uniform vec3 extra_c = vec3(0.8);
uniform vec4 losa = vec4(0.0, 1.0, 1e6, 1e6);
uniform vec3 losa_c = vec3(0.45, 0.27, 0.13);
uniform float reloj = 0.0;
uniform int faros = 0;
uniform vec4 faro_p[4];
uniform vec4 faro_d[4];
uniform int fuegos = 0;
uniform vec4 fuego_p[6];
uniform vec4 fuego_c[6];
varying vec3 mun;
varying vec4 bru;
vec3 aire(vec3 d) {
	float y = max(d.y, 0.0);
	float k = 1.0 - exp(-y * 4.2);
	float s = max(dot(d, sol), 0.0);
	return mix(hor, cen, k) + glow * (pow(s, 5.0) * 0.45 + pow(s, 40.0) * 0.5) * (1.0 - 0.6 * k);
}
// lo que se ve de algo a través del aire: color de por medio y cuánto pasa
vec4 aire_hasta(vec3 a, vec3 b) {
	vec3 w = b - a;
	float s = length(w);
	vec3 d = w / max(s, 0.001);
	float k = 1.0 - exp(-pow(s * nieb.x, 1.25));
	float h = clamp((nieb.y - 0.5 * (a.y + b.y)) / nieb.z, -9.0, 4.0);
	k = 1.0 - (1.0 - k) * exp(-s * nieb.w * exp(h));
	vec4 r = vec4(aire(d) * k, 1.0 - k);
	float e = 1.0 - exp(-s * extra);
	r = vec4(mix(r.rgb, extra_c, e), r.a * (1.0 - e));
	float a0 = dot(a.xz, losa.xy);
	float a1 = dot(b.xz, losa.xy);
	float l0 = min(a0, a1);
	float l1 = max(a0, a1);
	float q = max(0.0, min(l1, losa.w) - max(l0, losa.z)) / max(l1 - l0, 0.01) * s;
	float m = 1.0 - exp(-q * 0.027);
	return vec4(mix(r.rgb, losa_c * (0.62 + 0.5 * exp(-q * 0.01)), m), r.a * (1.0 - m));
}
vec3 lampara(vec3 p, vec3 n) {
	vec3 l = vec3(0.0);
	for (int i = 0; i < faros; i++) {
		vec3 w = p - faro_p[i].xyz;
		float a = dot(w, faro_d[i].xyz);
		if (a > 0.0 && a < 240.0) {
			vec3 q = w - faro_d[i].xyz * a;
			float r = length(vec3(q.x, q.y * 1.4, q.z)) / (1.8 + a * 0.30);
			float nl = 0.40 + 0.60 * max(0.0, -dot(n, normalize(w)));
			l += vec3(1.0, 0.90, 0.72) * faro_p[i].w * smoothstep(1.0, 0.1, r) * nl * smoothstep(0.0, 5.0, a) / (1.0 + a * a * 0.00022);
		}
	}
	for (int i = 0; i < fuegos; i++) {
		vec3 w = fuego_p[i].xyz - p;
		float d2 = dot(w, w);
		l += fuego_c[i].rgb * fuego_p[i].w * (0.35 + 0.65 * max(0.0, dot(n, w) / sqrt(d2 + 0.01))) / (1.0 + d2 * 0.035);
	}
	return l;
}
vec3 da_luz(vec3 n, float da, float hueco) {
	return luz * max(dot(n, sol), 0.0) * da + cielo * hueco * (0.55 + 0.45 * n.y) + rebote * hueco * (1.0 - 0.6 * n.y);
}
vec3 claro(vec3 c) { return pow(c, vec3(2.2)); }
vec3 sale(vec3 c) { return pow(max(c, vec3(0.0)), vec3(0.4545)); }          // aquí el motor no pasa a pantalla: se hace a mano
"

const SUELO := "
uniform sampler2D ta : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tb : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tr : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec4 esc = vec4(9.0, 6.0, 0.9, 0.9);          // metros de cada textura y cuánto relieve
uniform vec2 parte = vec2(2.0, 3.0);          // desde qué blandura manda la primera (arena) sobre la segunda (tierra)
uniform vec2 moja = vec2(2.0, 3.0);          // y desde cuál está mojado
uniform vec2 gira = vec2(1.0, 0.0);
uniform float pista = 0.5;
uniform float centella = 0.0;
uniform float lava = 0.0;
uniform vec4 crater = vec4(0.0);
uniform float playa = -99.0;
varying vec3 nor;
varying vec4 tin;
varying vec4 dat;          // sol, hueco, lateral, blando
void vertex() {
	float h = floor(CUSTOM0.x * 255.0 + 0.5) * 256.0 + floor(CUSTOM0.y * 255.0 + 0.5);
	VERTEX.y = h * 0.02 - 450.0;
	vec2 q = CUSTOM2.xy * 2.0 - 1.0;
	nor = vec3(q.x, sqrt(max(0.02, 1.0 - dot(q, q))), q.y);
	tin = vec4(claro(CUSTOM1.rgb), CUSTOM1.a);
	dat = vec4(CUSTOM0.zw, (CUSTOM2.z * 255.0 - 127.5) * 0.5, CUSTOM2.w);
	mun = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	bru = aire_hasta(CAMERA_POSITION_WORLD, mun);
}
void fragment() {
	vec3 n = normalize(nor);
	vec3 c = tin.rgb;
	float d = distance(mun, CAMERA_POSITION_WORLD);
	vec2 p = mun.xz;
	float m1 = texture(ruido, p * 0.0113).r;
	float m2 = texture(ruido, p * 0.047 + 0.37).r;
	vec2 g = vec2(p.x * gira.x + p.y * gira.y, -p.x * gira.y + p.y * gira.x);
	float ar = smoothstep(parte.x, parte.y, dat.w + (m2 - 0.5) * 0.16);
	vec3 r = vec3(0.5);
	vec2 re = vec2(0.0);
	if (ar < 0.99) {
		vec3 b = texture(tb, p / esc.y).rgb;
#ifdef BUENO
		vec3 b2 = texture(tb, vec2(p.y, -p.x) / (esc.y * 3.7) + 0.31).rgb;
		re = (b.xy - 0.5) * 2.0 + vec2(-b2.y + 0.5, b2.x - 0.5) * 1.1;
		r = vec3(b.b + (b2.b - 0.5) * 0.7);
#else
		re = (b.xy - 0.5) * 2.0;
		r = vec3(b.b);
#endif
		re *= esc.w;
	}
	if (ar > 0.01) {
		vec3 a = texture(ta, g / esc.x).rgb;
		vec2 ra = (a.xy - 0.5) * 2.0;
#ifdef BUENO
		vec3 a2 = texture(ta, g / (esc.x * 5.3) + 0.2).rgb;
		ra = ra * (0.35 + 1.1 * smoothstep(0.35, 0.65, m2)) + (a2.xy - 0.5) * 1.0;
		a.b += (a2.b - 0.5) * 0.5;
#endif
		ra = vec2(ra.x * gira.x - ra.y * gira.y, ra.x * gira.y + ra.y * gira.x) * esc.z * smoothstep(0.80, 0.93, n.y) * (0.45 + 0.9 * m1);
		re = mix(re, ra, ar);
		r = mix(r, vec3(a.b), ar);
	}
	float mo = smoothstep(moja.x, moja.y, dat.w + (m2 - 0.5) * 0.12);
	mo = max(mo, smoothstep(playa + 1.1, playa + 0.1, mun.y + (m2 - 0.5) * 0.5));
	float roca = max(tin.a, smoothstep(0.80, 0.62, nor.y));          // en lo empinado la arena no se tiene
	// rodadas: por donde han pasado todos los de antes
	float la = dat.z + (m1 - 0.5) * 7.0;
	float ro = 0.0;
	if (abs(dat.z) < 24.0 && d < 260.0) {
		float x = abs(fract(la / 5.2 + 0.5) - 0.5) * 5.2;
		ro = smoothstep(0.42, 0.12, abs(x - 0.85)) * smoothstep(13.0, 3.0, abs(la)) * (0.35 + 0.9 * m2);
		ro += smoothstep(9.0, 1.0, abs(la)) * 0.32;
		ro *= pista * (1.0 - roca) * (1.0 - mo);
		re.x += 0.0;
	}
	n = normalize(n + vec3(re.x, 0.0, re.y) * (1.0 - roca) * (1.0 - mo * 0.85));
	c *= mix(1.0, 2.0 * r.r, 0.95 * (1.0 - roca)) * (0.90 + 0.20 * m1);
	if (roca > 0.02) {
		vec3 w = normalize(cross(dFdx(mun), dFdy(mun)));          // la cara de verdad, no la suavizada: si no, la textura se estira
		w *= w;
		w /= w.x + w.y + w.z;
		vec3 tx = texture(tr, vec2(mun.z, -mun.y) / 9.0).rgb;
		vec3 tz = texture(tr, vec2(mun.x, -mun.y) / 9.0).rgb;
		vec3 q = tx * w.x + tz * w.z + vec3(0.5) * w.y;
		vec3 dn = vec3((tz.x - 0.5) * w.z, -(q.y - 0.5), (tx.x - 0.5) * w.x) * 1.7;
#ifdef BUENO
		vec3 t2 = texture(tr, vec2(mun.x + mun.z, -mun.y) / 47.0).rgb;
		dn.y -= (t2.y - 0.5) * 0.9;
		q.b += (t2.b - 0.5) * 0.8;
#endif
		n = normalize(mix(n, normalize(n + dn), roca));
		c *= mix(1.0, 2.0 * q.b, roca);
	}
	c *= 1.0 - 0.34 * ro;
	vec3 l = da_luz(n, dat.x, dat.y);
	c = mix(c, c * 0.42, mo);
	if (faros + fuegos > 0) {
		l += lampara(mun, n);
	}
	vec3 v = normalize(mun - CAMERA_POSITION_WORLD);
	vec3 o = c * l;
	if (mo > 0.01) {          // charcos: el cielo del revés
		vec2 on = (texture(ta, p / 5.0 + vec2(reloj * 0.02, 0.0)).xy - 0.5) * 0.05;
		vec3 rf = reflect(v, normalize(vec3(on.x, 1.0, on.y)));
		float fr = 0.05 + 0.95 * pow(1.0 - max(-v.y, 0.0), 4.0);
		o = mix(o, aire(normalize(vec3(rf.x, abs(rf.y), rf.z))), clamp(mo * fr * 1.25, 0.0, 0.92));
	}
	if (centella > 0.0 && d < 22.0) {          // granos que brillan
		float gr = texture(ruido, p * 1.7 + v.xz * 0.6).r * texture(ruido, p * 5.9 - v.xz * 0.5).g;
		o += luz * dat.x * smoothstep(0.56, 0.66, gr) * centella * 0.5 * smoothstep(22.0, 5.0, d);
	}
	if (lava > 0.0) {
		float e = smoothstep(0.80, 0.97, dat.w);
		if (e > 0.01) {
			float f1 = texture(ruido, p * 0.035 + vec2(reloj * 0.010, reloj * 0.006)).r;
			float f2 = texture(tb, p / 13.0 + vec2(0.0, reloj * 0.012)).b;
			float ca = smoothstep(0.30, 0.62, f1 * 0.8 + (0.62 - f2) * 1.5 + (e - 1.0) * 0.6);
			o = mix(o, mix(vec3(0.055, 0.016, 0.010), mix(vec3(1.1, 0.10, 0.010), vec3(1.6, 0.42, 0.035), ca), ca), e);
		}
		o += c * vec3(2.6, 0.55, 0.10) * smoothstep(0.30, 0.80, dat.w) * (1.0 - e);          // lo de al lado se pone rojo
		float de = distance(p, crater.xy);
		o += c * vec3(3.4, 0.75, 0.13) * smoothstep(crater.z + 4.0, crater.z - 30.0, de) * exp(-max(0.0, mun.y - crater.w) / 17.0);
	}
	ALBEDO = sale(o * bru.a + bru.rgb);
}
"

const COSA := "
uniform sampler2D tr : filter_linear_mipmap, repeat_enable;
uniform float viento = 1.0;
varying vec3 nor;
varying vec4 tin;
varying vec2 que;
varying float da;
varying vec3 loc;
void vertex() {
	que = UV;
	mat3 m = mat3(MODEL_MATRIX);
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 p = VERTEX;
	loc = p;
	float me = UV.y;
	float gi = o.x * 0.37 + o.z * 0.23;
	if (UV.x > 2.5) {          // bandera
		p.z += (sin(reloj * 7.0 + p.x * 4.2 + gi) * 0.20 + sin(reloj * 11.0 + p.x * 7.0 + p.y + gi) * 0.07) * me * viento;
		p.y -= me * me * 0.25;
	} else if (UV.x > 1.5) {          // llama
		p.x += sin(reloj * 9.0 + p.y * 3.0 + gi) * 0.12 * me;
		p.y *= 1.0 + 0.18 * sin(reloj * 13.0 + p.x * 9.0 + gi) * me;
	} else if (me > 0.0) {
		p.x += sin(reloj * 2.6 + gi) * 0.10 * me * viento;
		p.z += cos(reloj * 2.1 + gi) * 0.08 * me * viento;
	}
	VERTEX = p;
	mun = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
	nor = normalize(m * NORMAL);
	tin = vec4(claro(COLOR.rgb), COLOR.a);
#ifdef UNA
	da = 1.0;
#else
	tin.rgb *= claro(INSTANCE_CUSTOM.rgb);
	da = INSTANCE_CUSTOM.a;
#endif
	bru = aire_hasta(CAMERA_POSITION_WORLD, mun);
}
void fragment() {
	vec3 n = normalize(nor);
	vec3 c = tin.rgb;
	if (que.x > 1.5 && que.x < 2.5) {
		ALBEDO = sale(c * 1.7 * bru.a + bru.rgb);
	} else {
		if (que.x > 0.5 && que.x < 1.5) {
			vec3 w = abs(n);
			vec2 u = w.y > 0.7 ? mun.xz : (w.x > w.z ? vec2(mun.z, -mun.y) : vec2(mun.x, -mun.y));
			vec3 q = texture(tr, u / 7.0).rgb;
			c *= 0.35 + 1.3 * q.b;
			n = normalize(n + vec3((q.x - 0.5) * 0.8, -(q.y - 0.5) * 0.9, (q.x - 0.5) * 0.8));
		}
		vec3 l = da_luz(n, da * (0.35 + 0.65 * tin.a), tin.a);
		if (que.x > 2.5) {          // la tela deja pasar la luz
			l += luz * 0.35 * da;
		}
		if (faros + fuegos > 0) {
			l += lampara(mun, n);
		}
		ALBEDO = sale(c * l * bru.a + bru.rgb);
	}
}
"

## Mar, mar de nubes y lago de lava: la misma sábana, que sigue a la cámara
const SABANA := "
uniform sampler2D ta : filter_linear_mipmap, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform int que = 0;
varying float ola;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float d = distance(w.xz, CAMERA_POSITION_WORLD.xz);
	ola = 0.0;
	if (que == 1) {
		vec2 p = w.xz + vec2(reloj * 5.0, reloj * 2.0);
		ola = textureLod(ruido, p * 0.0021, 0.0).r * 1.4 + textureLod(ruido, p * 0.0074 + 0.3, 0.0).r * 0.6;
		w.y += (ola - 1.0) * 26.0;
	} else if (que == 0) {
		ola = sin(w.z * 0.045 + reloj * 0.8 + sin(w.x * 0.012) * 2.0);
		w.y += ola * 0.35;
	}
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
	mun = w;
	bru = aire_hasta(CAMERA_POSITION_WORLD, mun);
}
void fragment() {
	vec3 v = normalize(mun - CAMERA_POSITION_WORLD);
	float d = distance(mun, CAMERA_POSITION_WORLD);
	vec3 o;
	float al = 1.0;
	if (que == 0) {
		vec2 a = texture(ta, mun.xz / 21.0 + vec2(reloj * 0.03, reloj * 0.05)).xy - 0.5;
		vec2 b = texture(ta, vec2(mun.z, -mun.x) / 57.0 + vec2(reloj * 0.012, -reloj * 0.02)).xy - 0.5;
		vec3 n = normalize(vec3((a.x + b.x) * 0.5, 1.0, (a.y - b.y) * 0.5));
		float fr = 0.03 + 0.97 * pow(1.0 - max(dot(-v, n), 0.0), 5.0);
		vec3 r = reflect(v, n);
		o = mix(vec3(0.020, 0.115, 0.135), aire(normalize(vec3(r.x, abs(r.y), r.z))), clamp(fr, 0.0, 0.85));
		o += luz * pow(max(dot(r, sol), 0.0), 160.0) * 1.4;
		float f = texture(ruido, mun.xz * 0.021 + vec2(0.0, reloj * 0.02)).r;
		o = mix(o, vec3(0.80, 0.84, 0.84), smoothstep(0.86, 1.0, ola + (f - 0.5) * 0.9) * 0.65 * smoothstep(420.0, 120.0, d));
	} else if (que == 1) {
		float f = texture(ruido, (mun.xz + vec2(reloj * 5.0, reloj * 2.0)) * 0.017).r;
		float k = clamp((ola - 0.75) * 0.9 + (f - 0.5) * 0.55 + 0.4, 0.0, 1.0);
		o = mix(cielo * 0.95 + rebote * 0.3, luz * 0.44 + cielo * 0.75, k);
		al = smoothstep(2.0, 40.0, d);
	} else {
		float f = texture(ruido, mun.xz * 0.012 + vec2(reloj * 0.006, 0.0)).r;
		float g = texture(ta, mun.xz / 33.0 + vec2(0.0, reloj * 0.008)).b;
		float k = smoothstep(0.34, 0.66, f + (0.5 - g) * 1.3);
		o = mix(vec3(0.09, 0.018, 0.010), mix(vec3(1.2, 0.11, 0.010), vec3(1.7, 0.48, 0.045), k * k), k);
	}
	ALBEDO = sale(o * bru.a + bru.rgb);
	ALPHA = al;
}
"

## La pared de polvo que viene de frente
const TELON := "
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
varying vec2 u;
void vertex() {
	u = UV;
	mun = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 q = vec2(UV.x * 22.0, UV.y * 2.0);
	float b = textureLod(ruido, q * 0.11 + vec2(0.0, -reloj * 0.020), 0.0).r + 0.5 * textureLod(ruido, q * 0.31 + vec2(0.3, -reloj * 0.05), 0.0).r;
	mun += vec3(losa.x, 0.0, losa.y) * (0.75 - b) * 120.0 * smoothstep(0.0, 0.2, UV.y);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(mun, 1.0)).xyz;
	vec3 w = mun - CAMERA_POSITION_WORLD;
	bru = vec4(aire(normalize(w)), 1.0 - exp(-pow(length(w) * nieb.x * 0.8, 1.25)));
}
void fragment() {
	vec2 q = vec2(u.x * 22.0, u.y * 2.0);
	float a = texture(ruido, q * 0.11 + vec2(0.0, -reloj * 0.020)).r;
	float b = texture(ruido, q * 0.31 + vec2(0.3, -reloj * 0.05)).r;
	float c = texture(ruido, q * 0.93 + vec2(0.1, -reloj * 0.10)).r;
	float k = a * 0.55 + b * 0.30 + c * 0.15;
	float l = smoothstep(0.30, 0.72, k);
	vec3 o = mix(losa_c * 0.42, losa_c * 1.75 + luz * 0.05, l) * mix(0.62, 1.12, smoothstep(0.0, 0.8, u.y));
	float d = distance(mun, CAMERA_POSITION_WORLD);
	ALBEDO = sale(mix(o, bru.rgb, bru.a));
	ALPHA = smoothstep(1.0, 0.62 + 0.3 * (k - 0.5), u.y) * smoothstep(20.0, 130.0, d);
}
"

const HALO := "
varying float al;
varying float fa;
void vertex() {
	vec3 b = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 v = b - CAMERA_POSITION_WORLD;
	float d = length(v);
	vec3 x = normalize(cross(vec3(0.0, 1.0, 0.0), v));
	vec3 y = cross(normalize(v), x);
	float g = INSTANCE_CUSTOM.x * (1.0 + d * 0.010);
	fa = INSTANCE_CUSTOM.y;
	mun = b - normalize(v) * 0.4 + (x * VERTEX.x + y * VERTEX.y) * g;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(mun, 1.0)).xyz;
	al = aire_hasta(CAMERA_POSITION_WORLD, b).a * smoothstep(1.0, 5.0, d);
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float p = 0.86 + 0.14 * sin(reloj * 17.0 + fa * 40.0) * sin(reloj * 7.3 + fa * 11.0);
	float c = 0.9 * smoothstep(0.12, 0.02, r) + 0.42 * exp(-r * 5.0);
	ALBEDO = mix(COLOR.rgb, vec3(1.0), smoothstep(0.7, 1.0, c));
	ALPHA = clamp(c * smoothstep(1.0, 0.7, r) * p, 0.0, 1.0) * al;
}
"

## Humo de fumarolas y vapor
const HUMO := "
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
varying vec2 u;
varying float al;
varying float fa;
varying float gran;
void vertex() {
	vec3 b = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 v = b - CAMERA_POSITION_WORLD;
	v.y = 0.0;
	vec3 x = normalize(cross(vec3(0.0, 1.0, 0.0), v));
	u = UV;
	fa = INSTANCE_CUSTOM.y;
	float ho = INSTANCE_CUSTOM.x;
	gran = ho;
	float k = INSTANCE_CUSTOM.z;          // 0 = siempre; si no, sopla a ratos
	float s = 1.0;
	if (k > 0.5) {
		s = smoothstep(0.0, 0.25, mod(reloj + fa, 3.4)) * smoothstep(1.9, 1.2, mod(reloj + fa, 3.4));
	}
	al = s;
	mun = b + x * VERTEX.x * ho * (0.20 + 0.45 * UV.y) + vec3(0.0, VERTEX.y * ho * (0.4 + 0.6 * s), 0.0) + vec3(1.0, 0.0, 0.4) * UV.y * UV.y * ho * 0.35;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(mun, 1.0)).xyz;
	bru = aire_hasta(CAMERA_POSITION_WORLD, mun);
}
void fragment() {
	float ve = 1.0 / (1.0 + gran * 0.02);
	float n = texture(ruido, vec2(u.x * 0.22 + fa, u.y * 0.34 - reloj * 0.20 * ve)).r * 0.6 + texture(ruido, vec2(u.x * 0.55 - fa, u.y * 0.80 - reloj * 0.45 * ve)).r * 0.4;
	float e = 1.0 - abs(u.x - 0.5) * 2.0;
	float a = smoothstep(0.10, 0.62, n * 0.75 + e * 0.75 - 0.42 - 0.25 * u.y) * smoothstep(0.0, 0.5, e) * smoothstep(1.0, 0.30, u.y) * smoothstep(0.0, 0.08, u.y);
	vec3 o = cielo * 1.5 + luz * 0.42 + rebote * mix(2.6, 0.4, u.y);
	float neg = 1.0 - COLOR.r;          // humo negro
	o = mix(o, o * 0.035 + vec3(0.30, 0.09, 0.015) * smoothstep(0.16, 0.0, u.y), neg);
	ALBEDO = sale(o * bru.a + bru.rgb);
	ALPHA = clamp(a * al * COLOR.a * mix(0.75, 1.25, neg), 0.0, 1.0);
}
"

const CIELO := "
shader_type sky;
uniform vec3 sol;
uniform vec3 luz;
uniform vec3 hor;
uniform vec3 cen;
uniform vec3 glow;
uniform float nubes = 0.0;          // 0 raso · 0.4 cirros · 1 nublado negro
uniform float noche = 0.0;
uniform vec3 nube_c = vec3(1.0);
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform float disco = 1.0;
uniform float vela = 0.0;
uniform vec3 vela_c = vec3(0.8);
float h1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void sky() {
	vec3 d = EYEDIR;
	float y = max(d.y, 0.0);
	float k = 1.0 - exp(-y * 4.2);
	float s = max(dot(d, sol), 0.0);
	vec3 c = mix(hor, cen, k) + glow * (pow(s, 5.0) * 0.45 + pow(s, 40.0) * 0.5) * (1.0 - 0.6 * k);
	if (nubes > 0.01 && d.y > 0.0) {
		vec2 p = d.xz / (y + 0.10);
		float a = texture(ruido, p * vec2(0.050, 0.11) + TIME * 0.0011).r * 0.6 + texture(ruido, p * vec2(0.16, 0.29) + 0.4 + TIME * 0.002).r * 0.4;
		float q = nubes > 0.7 ? smoothstep(0.34, 0.70, a) * 0.9 : smoothstep(0.52, 0.80, a) * nubes * 1.6;
		c = mix(c, nubes > 0.7 ? mix(cen * 0.7, hor * 1.25, smoothstep(0.42, 0.72, a)) : mix(hor, nube_c, 0.7) + glow * pow(s, 6.0), clamp(q, 0.0, 1.0) * smoothstep(0.0, 0.16, d.y));
	}
	if (noche > 0.0) {
		vec3 v = d;
		float vl = exp(-pow((dot(v, normalize(vec3(0.6, 0.35, -0.7)))) * 4.2, 2.0));          // la Vía Láctea
		float pol = texture(ruido, vec2(atan(v.x, v.z) * 0.9, v.y * 1.3)).r;
		c += vec3(0.030, 0.036, 0.060) * vl * (0.35 + 1.3 * pol) * smoothstep(0.0, 0.3, y);
		vec2 e = vec2(atan(d.x, d.z) * 62.0, asin(clamp(d.y, -1.0, 1.0)) * 70.0);
		vec2 ce = floor(e);
		float h = h1(ce);
		float r = length(fract(e) - vec2(0.25 + 0.5 * h1(ce + 7.0), 0.25 + 0.5 * h1(ce + 3.0)));
		c += mix(vec3(1.0, 0.85, 0.7), vec3(0.75, 0.86, 1.0), h1(ce + 1.0)) * step(0.70 - 0.18 * vl, h) * smoothstep(0.10, 0.0, r) * pow(h, 6.0) * 1.5 * smoothstep(0.02, 0.2, d.y);
		float lu = smoothstep(0.99945, 0.99965, s);
		c = mix(c, vec3(0.92, 0.94, 0.90) * (0.72 + 0.35 * texture(ruido, d.xy * 9.0).r), lu);
		c += vec3(0.10, 0.12, 0.16) * pow(s, 260.0);
	} else {
		c += (luz + vec3(0.6)) * (smoothstep(0.99950, 0.99975, s) * 2.0 + pow(s, 700.0) * 0.5) * disco;
	}
	c = mix(c, vela_c, vela * mix(1.0, 0.45, smoothstep(0.0, 0.9, y)));
	COLOR = pow(max(c, vec3(0.0)), vec3(0.4545));
}
"

## Qué suelo lleva cada etapa: [arena, tierra, (metros de una, metros de otra, relieve, relieve), desde qué blandura es arena, desde cuál moja, giro de los rizos, rodadas, centelleo]
const PIEL := {
	"erg": ["arena", "grava", Vector4(4.4, 6.0, 0.62, 0.8), Vector2(-1, 0), Vector2(2, 3), 0.5, 0.8, 0.35],
	"laberinto": ["arena", "grava", Vector4(9.0, 5.5, 0.5, 0.75), Vector2(0.5, 0.7), Vector2(2, 3), 0.0, 0.8, 0.0],
	"salar": ["arena", "sal", Vector4(9.0, 13.0, 0.6, 1.0), Vector2(2, 3), Vector2(0.45, 0.8), 0.0, 0.45, 0.5],
	"nubes": ["arena", "grava", Vector4(9.0, 5.0, 0.5, 0.75), Vector2(0.5, 0.7), Vector2(2, 3), 0.4, 0.8, 0.0],
	"camello": ["arena", "grava", Vector4(4.4, 6.0, 0.5, 0.6), Vector2(0.02, 0.12), Vector2(2, 3), 0.9, 0.7, 0.0],
	"bajada": ["arena", "grava", Vector4(4.6, 6.0, 0.52, 0.6), Vector2(-1, 0), Vector2(2, 3), 1.2, 0.8, 0.25],
	"rayos": ["arena", "grava", Vector4(9.0, 4.5, 0.4, 0.9), Vector2(2, 3), Vector2(0.40, 0.72), 0.0, 0.5, 0.0],
	"sierra": ["arena", "grava", Vector4(9.0, 5.5, 0.6, 0.85), Vector2(0.5, 0.7), Vector2(2, 3), 0.0, 0.8, 0.0],
	"leones": ["arena", "grava", Vector4(5.0, 7.0, 0.4, 0.6), Vector2(0.30, 0.62), Vector2(2, 3), 0.32, 0.9, 0.0],
	"noche": ["arena", "grava", Vector4(4.4, 6.0, 0.62, 0.8), Vector2(-1, 0), Vector2(2, 3), -0.6, 0.8, 0.2],
	"blanco": ["arena", "sal", Vector4(4.4, 19.0, 0.5, 0.7), Vector2(0.10, 0.30), Vector2(2, 3), 0.2, 0.7, 0.2],
	"muralla": ["arena", "grava", Vector4(4.4, 5.0, 0.6, 0.95), Vector2(0.18, 0.42), Vector2(2, 3), 1.1, 0.8, 0.0],
	"volcan": ["arena", "lava", Vector4(9.0, 9.0, 0.5, 0.85), Vector2(2, 3), Vector2(2, 3), 0.0, 0.7, 0.0]}


func _mat(nom: String) -> ShaderMaterial:
	if _mats.has(nom):
		return _mats[nom]
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	var cod: String = {"suelo": SUELO, "cosa": COSA, "una": COSA, "sabana": SABANA, "telon": TELON, "halo": HALO, "humo": HUMO}[nom]
	var modo: String = {"sabana": "cull_disabled, depth_draw_always" if clave != "nubes" else "cull_disabled, depth_draw_never", "telon": "cull_disabled, depth_draw_never", "halo": "cull_disabled, blend_add, depth_draw_never", "humo": "cull_disabled, depth_draw_never"}.get(nom, "cull_back")
	if nom == "sabana" and clave != "nubes":
		cod = cod.replace("	ALPHA = al;\n", "")
	sh.code = COMUN % modo + ("#define UNA\n" if nom == "una" else "") + ("" if _baja else "#define BUENO\n") + cod
	if _baja or Datos.compatible:
		sh.code = sh.code.replace("filter_linear_mipmap_anisotropic", "filter_linear_mipmap")
	m.shader = sh
	var L: Dictionary = s["luz"]
	var so: Array = L["sol"]
	m.set_shader_parameter("sol", Vector3(so[0], so[1], so[2]))
	for k in ["luz", "cielo", "rebote", "hor", "cen", "glow"]:
		var q: Array = L[k]
		m.set_shader_parameter(k, Vector3(q[0], q[1], q[2]))
	var b: Array = L.get("baja", [0, 30, 0])
	m.set_shader_parameter("nieb", Vector4(float(L["niebla"]), float(b[0]), float(b[1]), float(b[2])))
	m.set_shader_parameter("ruido", _tex("res://texturas/i_ruido.png"))
	var pi: Array = PIEL[clave]
	match nom:
		"suelo":
			m.set_shader_parameter("ta", _tex("res://texturas/dk_%s.png" % pi[0]))
			m.set_shader_parameter("tb", _tex("res://texturas/dk_%s.png" % pi[1]))
			m.set_shader_parameter("tr", _tex("res://texturas/dk_roca.png"))
			m.set_shader_parameter("esc", pi[2])
			m.set_shader_parameter("parte", pi[3])
			m.set_shader_parameter("moja", pi[4])
			m.set_shader_parameter("gira", Vector2(cos(pi[5]), sin(pi[5])))
			m.set_shader_parameter("pista", pi[6])
			m.set_shader_parameter("centella", 0.0 if _baja else pi[7])
			m.set_shader_parameter("lava", 1.0 if clave == "volcan" else 0.0)
			if clave == "volcan":
				var ce: Array = s["centro"]
				m.set_shader_parameter("crater", Vector4(ce[0], ce[1], ce[2], float(ce[3]) - 46.0))
			m.set_shader_parameter("playa", 0.2 if clave == "bajada" else -999.0)
		"cosa", "una":
			m.set_shader_parameter("tr", _tex("res://texturas/dk_roca.png"))
			m.set_shader_parameter("viento", 1.6 if clave in ["muralla", "rayos"] else 1.0)
		"sabana":
			m.set_shader_parameter("ta", _tex("res://texturas/dk_%s.png" % ("lava" if clave == "volcan" else "arena")))
			m.set_shader_parameter("que", {"bajada": 0, "nubes": 1, "volcan": 2}.get(clave, 0))
	_mats[nom] = m
	return m


var _txs := {}
func _tex(r: String) -> Texture2D:
	if not _txs.has(r):
		_txs[r] = Datos.tex(r)
	return _txs[r]


## Cielo, niebla de los coches y su luz: a juego con el suelo
func ambiente(cl: Clima, en: Environment, so: DirectionalLight3D, sky: Sky) -> void:
	var L: Dictionary = s["luz"]
	var a: Array = L["sol"]
	so.rotation = Vector3(-asin(float(a[1])), atan2(float(a[0]), float(a[2])) + PI, 0) * Vector3(1, 1, 1)
	so.look_at_from_position(Vector3.ZERO, -Vector3(a[0], a[1], a[2]), Vector3.UP)
	var lu: Array = L["luz"]
	var ma := maxf(0.05, maxf(lu[0], maxf(lu[1], lu[2])))
	so.light_color = Color(lu[0] / ma, lu[1] / ma, lu[2] / ma).linear_to_srgb()
	so.light_energy = ma * 0.62
	so.shadow_enabled = false
	var ce: Array = L["cielo"]
	var ho: Array = L["hor"]
	var am := Color(ce[0] * 0.8 + ho[0] * 0.2, ce[1] * 0.8 + ho[1] * 0.2, ce[2] * 0.8 + ho[2] * 0.2)
	var mm := maxf(0.02, maxf(am.r, maxf(am.g, am.b)))
	en.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	en.ambient_light_color = Color(am.r / mm, am.g / mm, am.b / mm).linear_to_srgb()
	en.ambient_light_energy = clampf(mm * 1.5, 0.10, 1.0)
	en.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	en.tonemap_exposure = 1.0
	en.adjustment_enabled = false
	en.fog_enabled = not Datos.compatible
	en.fog_light_color = Color(ho[0], ho[1], ho[2]).linear_to_srgb()
	en.fog_sky_affect = 0.0
	en.fog_density = float(L["niebla"]) * 0.9
	cl._densidad_base = en.fog_density
	if Datos.compatible:
		en.background_mode = Environment.BG_COLOR
		en.background_color = Color(ho[0], ho[1], ho[2]).linear_to_srgb()
	else:
		var m := ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = CIELO
		m.shader = Datos.cache_shader(sh)
		m.set_shader_parameter("sol", Vector3(a[0], a[1], a[2]))
		for k in ["luz", "hor", "cen", "glow"]:
			var q: Array = L[k]
			m.set_shader_parameter(k, Vector3(q[0], q[1], q[2]))
		m.set_shader_parameter("ruido", _tex("res://texturas/i_ruido.png"))
		m.set_shader_parameter("nubes", {"rayos": 1.0, "volcan": 0.9, "noche": 0.0, "muralla": 0.3, "erg": 0.22, "salar": 0.4, "blanco": 0.42, "camello": 0.36, "bajada": 0.25, "nubes": 0.5}.get(clave, 0.2))
		m.set_shader_parameter("noche", 1.0 if clave == "noche" else 0.0)
		m.set_shader_parameter("disco", 0.0 if clave in ["rayos"] else 1.0)
		sky.sky_material = m
		sky.process_mode = Sky.PROCESS_MODE_QUALITY
		sky.radiance_size = Sky.RADIANCE_SIZE_32
		cl.cielo = m
	cl._amb_base = [en.ambient_light_source, en.ambient_light_color, en.ambient_light_energy]
	cl.fuerza_base = {"muralla": 5.0, "rayos": 4.0, "salar": 2.0}.get(clave, 1.0)
	cl.amplitud_racha = 2.0
	cl.fuerza_sombra = {"noche": 0.5, "rayos": 0.40, "volcan": 0.6, "salar": 0.55, "blanco": 0.55}.get(clave, 0.68)
	cl.color_sombra = Color(ce[0] * 0.16, ce[1] * 0.15, ce[2] * 0.20)
	cl.fuerza_faros = {"noche": 0.42, "rayos": 0.16, "volcan": 0.2, "muralla": 0.12}.get(clave, 0.0)


# ------------------------------------------------------------------ montaje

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
	# los triángulos de hasta dieciséis tejas seguidas, enteros, a la mitad y a la cuarta parte (para cuando quedan lejos)
	var idx: Array = []
	for n in [1, 2, 4]:
		var una := PackedInt32Array()
		for z in range(0, 16, n):
			for x in range(0, 16, n):
				var a: int = z * 17 + x
				una.append_array([a, a + n, a + 17 * n, a + n, a + 18 * n, a + 17 * n])
		var l := PackedInt32Array()
		for k in 16:
			var o := k * 289
			for q in una:
				l.append(q + o)
		idx.append([l, una.size()])
	await Datos.respira("arena")
	# la rejilla de cada paso, puesta en cada sitio de su bloque de 256 m: se comparten y no hay que calcular nada más
	var red := {}
	for p: int in [4, 8, 32, 128]:
		var lado := 4 if p <= 8 else 1
		for bz in lado:
			for bx in lado:
				var v := PackedVector3Array()
				for z in 17:
					for x in 17:
						v.append(Vector3(bx * 64 + x * p, 0, bz * 64 + z * p))
				red[[p, bx, bz]] = v
	var bloques := {}
	for i in range(0, _tej.size(), 4):
		var p := _tej[i + 2]
		var g := 256 if p <= 8 else 1
		var k := Vector3i(floori(float(_tej[i]) / g), floori(float(_tej[i + 1]) / g), p)
		if not bloques.has(k):
			bloques[k] = []
		bloques[k].append(i)
	const CANAL := Mesh.ARRAY_CUSTOM_RGBA8_UNORM
	const BANDERAS := (CANAL << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (CANAL << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) | (CANAL << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT)
	var mat := _mat("suelo")
	var lejos_k := 0.72 if baja else 1.0
	var hechos := 0
	for k: Vector3i in bloques:
		var p := k.z
		var g := 256 if p <= 8 else 1
		var v := PackedVector3Array()
		var c0 := PackedByteArray()
		var c1 := PackedByteArray()
		var c2 := PackedByteArray()
		var y0 := INF
		var y1 := -INF
		for i: int in bloques[k]:
			var o := _tej[i + 3]
			v.append_array(red[[p, (_tej[i] - k.x * g) / 64, (_tej[i + 1] - k.y * g) / 64]])
			c0.append_array(_dat.slice(o, o + 1156))
			c1.append_array(_dat.slice(o + 1156, o + 2312))
			c2.append_array(_dat.slice(o + 2312, o + 3468))
			for q in range(0, 1156, 20):          # la gráfica no sabe lo alto que es: se le dice con unas muestras y margen
				var h := (_dat[o + q] * 256 + _dat[o + q + 1]) * 0.02 - 450.0
				y0 = minf(y0, h)
				y1 = maxf(y1, h)
		var n: int = (bloques[k] as Array).size()
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_CUSTOM0] = c0
		a[Mesh.ARRAY_CUSTOM1] = c1
		a[Mesh.ARRAY_CUSTOM2] = c2
		a[Mesh.ARRAY_INDEX] = (idx[0][0] as PackedInt32Array).slice(0, n * int(idx[0][1]))
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {p * 0.16: (idx[1][0] as PackedInt32Array).slice(0, n * int(idx[1][1])), p * 0.42: (idx[2][0] as PackedInt32Array).slice(0, n * int(idx[2][1]))} if p <= 8 else {}, BANDERAS)
		var ma := 6.0 + p * 1.4
		var an := 320.0 if p <= 8 else p * 16.0
		m.custom_aabb = AABB(Vector3(0, y0 - ma, 0), Vector3(an, y1 - y0 + ma * 2.0, an))
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = Vector3(k.x * g, 0, k.y * g)
		add_child(mi)
		hechos += 1
		if hechos % 12 == 0:
			await Datos.respira("arena")
	var ob := load("res://modelos/dk_obra.res") as Resource
	_mallas = ob.get_meta("mallas")
	const LEJOS := {"canto1": 130.0, "canto2": 130.0, "canto3": 130.0, "mata": 170.0, "tufo": 150.0, "estaca": 260.0, "huesos": 220.0, "bidon": 220.0, "hoguera": 500.0, "bengala": 500.0, "roca1": 420.0, "roca2": 420.0, "roca3": 420.0, "jaima": 700.0, "camello1": 420.0, "camello2": 420.0, "acacia": 520.0, "humo": 380.0, "camion": 520.0, "seta1": 430.0, "seta2": 360.0, "seta3": 520.0}
	for q: Array in get_meta("cosas"):
		var nom: String = q[0]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true          # (van en blanco: sin ellos el motor pinta con basura)
		mm.use_custom_data = true
		mm.mesh = _mallas[nom]
		mm.instance_count = q[1]
		var b: PackedFloat32Array = q[2]
		var ce: Vector3 = q[3]
		for k in range(0, b.size(), 20):          # respecto al centro del grupo, para que se escondan los que quedan lejos
			b[k + 3] -= ce.x
			b[k + 7] -= ce.y
			b[k + 11] -= ce.z
		mm.buffer = b
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = _mat("cosa")
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = ce
		if LEJOS.has(nom):
			mi.visibility_range_end = float(LEJOS[nom]) * lejos_k + 130.0
		add_child(mi)
	remove_meta("cosas")
	await Datos.respira("cosas del desierto")
	_letras()
	match clave:
		"bajada", "nubes", "volcan":
			_sabana()
		"muralla":
			_monta_telon()
		"rayos":
			_monta_aro()
	if clave == "volcan":
		var l: Array = []
		for q: Array in s["vapor2"]:
			l.append([Vector3(q[0], float(q[2]) + 1.0, q[1]), 13.0, 0.0])
		for k in (s["vapor"] as Array).size():
			var q: Array = s["vapor"][k]
			l.append([Vector3(q[0], float(q[2]) - 0.3, q[1]), 11.0, 1.0, k * 1.37])
		var ce: Array = s["centro"]          # y la columna del cráter
		for k in 5:
			var a := k * 1.26
			l.append([Vector3(float(ce[0]) + cos(a) * 70.0, float(ce[3]) - 46.0, float(ce[1]) + sin(a) * 70.0), 330.0 + 60.0 * (k % 3), 0.0])
		_humos(l)
	var h: Array = []
	if clave == "noche":
		for q: Array in s["fuegos"]:
			h.append([Vector3(q[0], q[1], q[2]), Color(1.0, 0.30, 0.20) if int(q[3]) == 1 else Color(1.0, 0.55, 0.16), 3.6 if int(q[3]) == 1 else 5.5])
	if not h.is_empty():
		_halos(h)
	if not clave in ["noche", "nubes", "rayos"]:
		_heli = Node3D.new()
		add_child(_heli)
		_pon(_mallas["heli"], "una", 0.0, _heli).scale = Vector3.ONE * 1.25
		_rotor = _pon(_mallas["rotor"], "una", 0.0, _heli)
		_rotor.position = Vector3(0, 2.45, -0.5)
		_rotor.scale = Vector3.ONE * 1.25


## SALIDA y META en los arcos
func _letras() -> void:
	for q in [["SALIDA", 118.0], ["META", _meta]]:
		var p := _ruta.punto(q[1], 0.0)
		var u := _ruta.rumbo(q[1])
		for lado in [-1.0, 1.0]:
			var l := Label3D.new()
			l.text = q[0]
			l.font_size = 150
			l.outline_size = 0
			l.pixel_size = 0.0105
			l.modulate = Color(1.0, 0.86, 0.20)
			l.shaded = false
			l.double_sided = false
			l.position = Vector3(p.x, altura(p.x, p.y) + 7.34, p.y) + Vector3(sin(u), 0, cos(u)) * lado * 1.16
			l.rotation.y = u + (0.0 if lado > 0.0 else PI)
			l.visibility_range_end = 420.0
			add_child(l)


func _sabana() -> void:
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	var an := 48
	var ra := [0.0, 12.0, 30.0, 60.0, 100.0, 150.0, 215.0, 300.0, 410.0, 560.0, 760.0, 1050.0, 1500.0, 2300.0, 3600.0]
	for r: float in ra:
		for i in an:
			var a := TAU * i / an
			v.append(Vector3(sin(a) * r, 0, cos(a) * r))
	for j in ra.size() - 1:
		for i in an:
			var k := (i + 1) % an
			ix.append_array([j * an + i, (j + 1) * an + k, (j + 1) * an + i, j * an + i, j * an + k, (j + 1) * an + k])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var mi := _pon(m, "sabana")
	mi.custom_aabb = AABB(Vector3(-4000, -120, -4000), Vector3(8000, 240, 8000))
	mi.set_meta("fija", clave == "volcan")
	match clave:
		"bajada":
			mi.position.y = -0.35
		"nubes":
			mi.position.y = -40.0
		"volcan":
			var ce: Array = s["centro"]
			mi.position = Vector3(ce[0], float(ce[3]) - 46.0, ce[1])
			mi.scale = Vector3(0.075, 1, 0.075)          # solo el lago del cráter
	_telon.append(mi)


func _monta_telon() -> void:
	var v := PackedVector3Array()
	var u := PackedVector2Array()
	var ix := PackedInt32Array()
	var nx := 60
	var ny := 9
	for j in ny + 1:
		for i in nx + 1:
			var a := (float(i) / nx - 0.5) * 2.0
			var y := float(j) / ny
			v.append(Vector3(a * 2600.0, -30.0 + 330.0 * y, a * a * 900.0 + y * 40.0))
			u.append(Vector2(float(i) / nx, y))
	for j in ny:
		for i in nx:
			var q := j * (nx + 1) + i
			ix.append_array([q, q + nx + 1, q + 1, q + 1, q + nx + 1, q + nx + 2])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = u
	a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	for k in 2:
		var mi := _pon(m, "telon")
		mi.custom_aabb = AABB(Vector3(-3000, -200, -400), Vector3(6000, 800, 1800))
		mi.sorting_offset = -200.0
		_telon.append(mi)


func _monta_aro() -> void:
	var tm := TorusMesh.new()
	tm.inner_radius = 5.0
	tm.outer_radius = 5.7
	tm.rings = 28
	tm.ring_segments = 4
	_aro = MeshInstance3D.new()
	_aro.mesh = tm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.75, 0.88, 1.0, 0.9)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_aro.material_override = m
	_aro.visible = false
	add_child(_aro)


func _malla_cuadro(alto := false) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var y0 := 0.0 if alto else -1.0
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-1, y0, 0), Vector3(1, y0, 0), Vector3(1, 1, 0), Vector3(-1, 1, 0)])
	a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 2, 1, 0, 3, 2])
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


func _nube_de(l: Array, mat: String, malla: Mesh, lejos: float) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = malla
	mm.instance_count = l.size()
	for i in l.size():
		mm.set_instance_transform(i, Transform3D(Basis(), l[i][0]))
		mm.set_instance_color(i, l[i][1])
		mm.set_instance_custom_data(i, l[i][2])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = _mat(mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-20000, -500, -20000), Vector3(40000, 2000, 40000))
	mi.visibility_range_end = lejos
	add_child(mi)


func _halos(h: Array) -> void:
	var l: Array = []
	for i in h.size():
		l.append([h[i][0], h[i][1], Color(h[i][2], fmod(i * 0.37, 1.0), 0, 0)])
	_nube_de(l, "halo", _malla_cuadro(), 0.0)


func _humos(h: Array) -> void:
	var l: Array = []
	for i in h.size():
		l.append([h[i][0], Color.WHITE, Color(h[i][1], float(h[i][3]) if h[i].size() > 3 else i * 0.61, h[i][2], 0)])
	_nube_de(l, "humo", _malla_cuadro(true), 0.0)


# ------------------------------------------------------------------ cada fotograma

func _process(dt: float) -> void:
	if carrera == null or _mats.is_empty():
		return
	var ti := fmod(Time.get_ticks_msec() * 0.001, 3600.0)
	var focos: Array = carrera._focos_cam
	var ojo := Vector3.ZERO if focos.is_empty() else focos[0] as Vector3
	var yo: CocheSim = null
	for c: CocheSim in carrera.jugadores_coches:
		if not c.remoto and yo == null:
			yo = c
	# lo que tapa la vista: nubes por bancos, el talco de los de delante, volar por encima del techo
	var ex := 0.0
	var ex_c := col("hor") * 1.0
	if yo != null:
		match clave:
			"nubes":
				var a := yo.avance
				ex = 0.050 * smoothstep(0.46, 0.80, 0.5 + 0.5 * sin(a / 58.0 + 3.6)) * smoothstep(160.0, 300.0, a)
				if carrera.estado == "corriendo":          # quien vuele, que vuele a ciegas
					ex += 0.06 * smoothstep(9.0, 20.0, ojo.y - y_ruta(a) - 4.0)
				ex += 0.10 * smoothstep(-12.0, -26.0, ojo.y - y_ruta(a))
				ex_c = Color(0.80, 0.80, 0.82)
			"leones":
				var f := yo.adelante()
				for c: CocheSim in carrera.coches:
					if c == yo:
						continue
					var w := c.pos - yo.pos
					var de := w.x * f.x + w.z * f.z
					if de > 2.0 and de < 70.0 and absf(w.x * f.z - w.z * f.x) < 9.0 + de * 0.12 and c.en_suelo:
						ex += clampf(absf(c.vf) / 30.0, 0.0, 1.2) * (1.0 - de / 70.0) * 0.016
				ex = minf(ex, 0.055)
				ex_c = Color(0.80, 0.62, 0.40)
			"bajada":
				ex = 0.012 * smoothstep(0.5, 0.85, 0.5 + 0.5 * sin(yo.avance / 210.0)) * smoothstep(1900.0, 2300.0, yo.avance)
				ex_c = Color(0.70, 0.70, 0.70)
	_extra = lerpf(_extra, ex, 1.0 - exp(-2.2 * dt))
	var den := _dentro_losa(ojo) if clave == "muralla" else 0.0
	var cl: Clima = carrera.clima
	if cl != null and not Datos.compatible:
		cl._densidad_base = float(s["luz"]["niebla"]) * 0.9 + _extra + den * 0.021
		cl.color_niebla = col("hor").lerp(ex_c, clampf(_extra * 60.0, 0.0, 1.0)).lerp(Color(0.45, 0.27, 0.13), den).linear_to_srgb()
		if cl.cielo is ShaderMaterial:
			cl.cielo.set_shader_parameter("vela", maxf(1.0 - exp(-_extra * 75.0), den))
			var vc := ex_c.lerp(Color(0.45, 0.27, 0.13), den)
			cl.cielo.set_shader_parameter("vela_c", Vector3(vc.r, vc.g, vc.b))
	# faros y hogueras
	var p := PackedVector4Array()
	var d := PackedVector4Array()
	var nf := 0
	var fuerza: float = {"noche": 1.0, "rayos": 0.30, "volcan": 0.22, "nubes": 0.16, "muralla": 0.35 * den}.get(clave, 0.0)
	if fuerza > 0.01:
		for c: CocheSim in carrera.jugadores_coches:
			if p.size() < 4:
				var a := c.base.z.normalized()
				var o := c.pos + Vector3(0, 0.75, 0) + a * c.semi
				p.append(Vector4(o.x, o.y, o.z, fuerza * 1.5 * clampf(0.75 + float(c.st.get("luz", 1.0)) * 0.25, 0.7, 1.6)))
				d.append(Vector4(a.x, a.y - 0.05, a.z, 0.0))
		nf = p.size()
	while p.size() < 4:
		p.append(Vector4.ZERO)
		d.append(Vector4.ZERO)
	var fp := PackedVector4Array()
	var fc := PackedVector4Array()
	var nh := 0
	if clave == "noche":
		var l: Array = []
		for q: Array in s["fuegos"]:
			var e := Vector2(float(q[0]) - ojo.x, float(q[2]) - ojo.z).length_squared()
			if e < 260.0 * 260.0:
				l.append([e, q])
		l.sort_custom(func(a, b): return a[0] < b[0])
		for q: Array in l.slice(0, 6):
			var r: Array = q[1]
			var par := 0.85 + 0.15 * sin(ti * 13.0 + float(r[0])) * sin(ti * 7.1)
			fp.append(Vector4(r[0], float(r[1]) + 0.6, r[2], par * (1.1 if int(r[3]) == 1 else 2.0)))
			fc.append(Vector4(1.0, 0.24, 0.14, 0) if int(r[3]) == 1 else Vector4(1.0, 0.50, 0.17, 0))
		nh = fp.size()
	while fp.size() < 6:
		fp.append(Vector4.ZERO)
		fc.append(Vector4.ZERO)
	var c3 := Vector3(ex_c.r, ex_c.g, ex_c.b)
	for nom: String in _mats:
		var m: ShaderMaterial = _mats[nom]
		m.set_shader_parameter("reloj", ti)
		m.set_shader_parameter("extra", _extra)
		m.set_shader_parameter("extra_c", c3)
		m.set_shader_parameter("losa", _losa)
		if nom in ["suelo", "cosa", "una"]:
			m.set_shader_parameter("faros", nf)
			m.set_shader_parameter("faro_p", p)
			m.set_shader_parameter("faro_d", d)
			m.set_shader_parameter("fuegos", nh)
			m.set_shader_parameter("fuego_p", fp)
			m.set_shader_parameter("fuego_c", fc)
	if not _telon.is_empty():
		if clave == "muralla":
			var eje := Vector3(_losa.x, 0, _losa.y)
			var lat := ojo - eje * ojo.dot(eje)
			var b := Basis(Vector3.UP, atan2(eje.x, eje.z))
			for k in 2:
				var n: MeshInstance3D = _telon[k]
				n.transform = Transform3D(b if k == 0 else b * Basis(Vector3.UP, PI), Vector3(lat.x, 0, lat.z) + eje * (_losa.z if k == 0 else _losa.w))
				n.visible = absf(ojo.dot(eje) - (_losa.z if k == 0 else _losa.w)) < 4200.0
		elif not bool(_telon[0].get_meta("fija")):
			_telon[0].position.x = ojo.x
			_telon[0].position.z = ojo.z
	for q: int in _destello:
		_destello[q] = move_toward(float(_destello[q]), 0.0, dt)
	_vuela_heli(dt, ti)


## El helicóptero de la tele va con el que va primero de los de aquí
func _vuela_heli(dt: float, ti: float) -> void:
	if _heli == null:
		return
	var c: CocheSim = null
	for q: CocheSim in carrera.jugadores_coches:
		if not q.remoto and (c == null or q.avance > c.avance):
			c = q
	if c == null:
		return
	var av := maxf(0.0, c.avance) + 46.0 + 12.0 * sin(ti * 0.21)
	var o := punto(minf(av, _meta + 40.0), 26.0 * sin(ti * 0.13 + 1.0))
	o.y = maxf(maxf(altura(o.x, o.z), y_ruta(av)) + 19.0 + 3.0 * sin(ti * 0.5), c.pos.y + 13.0)
	if clave == "laberinto":
		o.y = maxf(o.y, altura(o.x, o.z) + 24.0)
	if _heli_p == Vector3.INF or _heli_p.distance_to(o) > 400.0:
		_heli_p = o
	var an := _heli_p
	_heli_p = _heli_p.lerp(o, 1.0 - exp(-1.6 * dt))
	var v := (_heli_p - an) / maxf(dt, 0.001)
	var ru := _ruta.rumbo(av) + 0.55 * sin(ti * 0.17)
	_heli.position = _heli_p
	_heli.rotation = Vector3(0, lerp_angle(_heli.rotation.y, ru, 1.0 - exp(-2.0 * dt)), 0)
	_heli.basis = Basis(Vector3(v.z, 0, -v.x).normalized() if Vector2(v.x, v.z).length() > 1.0 else Vector3.RIGHT, clampf(Vector2(v.x, v.z).length() * 0.006, 0.0, 0.35)) * Basis(Vector3.UP, _heli.rotation.y)
	_rotor.rotation.y = fmod(ti * 31.0, TAU)
	_heli.visible = _heli_p.distance_to(c.pos) > 8.0


# ------------------------------------------------------------------ red y panel

func empaquetar(_a: PackedFloat32Array) -> void:
	pass


func desempaquetar(_a: PackedFloat32Array, i: int) -> int:
	return i


const PAPEL := Color(0.93, 0.88, 0.75)
const TINTA := Color(0.13, 0.11, 0.10)
const ROJO := Color(0.80, 0.10, 0.05)

## La hoja de ruta: lo que viene dibujado tal cual es, la próxima curva con su aviso y los controles hechos
func pinta(ci: Control, c: CocheSim, o: Vector2, e: float, fuente: Font) -> void:
	var an := 208.0 * e
	var al := 214.0 * e
	var de := float(_destello.get(c.id, 0.0))
	ci.draw_rect(Rect2(o + Vector2(4, 6) * e, Vector2(an, al)), Color(0, 0, 0, 0.32))
	ci.draw_rect(Rect2(o, Vector2(an, al)), PAPEL if de == 0.0 else PAPEL.lerp(Color(0.45, 0.90, 0.45) if de > 0.0 else Color(1.0, 0.35, 0.28), minf(1.0, absf(de))))
	ci.draw_rect(Rect2(o, Vector2(an, 26.0 * e)), Color(0.90, 0.36, 0.05))
	var fs := int(14.0 * e)
	ci.draw_string(fuente, o + Vector2(8.0 * e, 18.5 * e), "ETAPA %d/%d" % [etapa + 1, ETAPAS.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
	var gan := 0
	var l: Array = _pasos.get(c.id, [])
	for q in l:
		gan += int(q)
	var tx := "%d/%d" % [gan, l.size()]
	ci.draw_string(fuente, o + Vector2(an - 8.0 * e - fuente.get_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, 18.5 * e), tx, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
	# el dibujo: 420 m de ruta por delante, con el coche abajo
	var av := maxf(0.0, c.avance)
	var i0 := _ruta.indice(av)
	var p0 := _ruta.puntos[i0]
	var dir := _ruta.dirs[i0]
	var iz := Vector2(dir.y, -dir.x)
	var caja := Rect2(o + Vector2(0, 26.0 * e), Vector2(an, al - 74.0 * e))
	var pie := Vector2(caja.position.x + an * 0.5, caja.end.y - 12.0 * e)
	var k := (caja.size.y - 26.0 * e) / 330.0
	var li := PackedVector2Array()
	for j in range(i0, mini(i0 + 88, _ruta.puntos.size()), 2):
		var w := _ruta.puntos[j] - p0
		var q := pie + Vector2(-w.dot(iz), -w.dot(dir)) * k
		if not caja.grow(-5.0 * e).has_point(q):
			break
		li.append(q)
	if li.size() > 1:
		ci.draw_polyline(li, Color(TINTA.r, TINTA.g, TINTA.b, 0.20), 13.0 * e)
		ci.draw_polyline(li, TINTA, 3.4 * e)
		var f := li[li.size() - 1]
		var g := (f - li[li.size() - 2]).normalized()
		ci.draw_colored_polygon(PackedVector2Array([f + g * 9.0 * e, f + Vector2(-g.y, g.x) * 6.0 * e, f - Vector2(-g.y, g.x) * 6.0 * e]), TINTA)
	for n in _con.size():
		var a: float = _con[n]
		if a > av and a < av + 420.0:
			for sg in [-1.0, 1.0]:
				var w := _ruta.punto(a, sg * maxf(_anc[n], 14.0)) - p0
				var q := pie + Vector2(-w.dot(iz), -w.dot(dir)) * k
				if caja.grow(-3.0 * e).has_point(q):
					ci.draw_circle(q, 3.4 * e, Color(0.93, 0.36, 0.04))
	ci.draw_circle(pie, 6.0 * e, Color.WHITE)
	ci.draw_circle(pie, 4.6 * e, c.color)
	# la próxima curva
	var y := o.y + al - 46.0 * e
	ci.draw_line(Vector2(o.x, y), Vector2(o.x + an, y), Color(TINTA.r, TINTA.g, TINTA.b, 0.5), maxf(1.0, e))
	var hay := false
	for q: Dictionary in _ruta.curvas:
		var a := float(q["avance"])
		if a > c.avance - 12.0 and a < _meta:
			var gr := float(q["grados"])
			var ce := gr / maxf(20.0, float(q["largo"]))          # grados por metro: lo cerrada que es
			var m := int(maxf(0.0, a - c.avance) / 10.0) * 10
			var dcha := float(q["signo"]) > 0.0
			var col_ := ROJO if ce > 0.95 or gr > 95.0 else TINTA
			if m < 80 and int(Time.get_ticks_msec() / 160) % 2 == 0:
				ci.draw_rect(Rect2(o.x, y, an, 46.0 * e), Color(col_.r, col_.g, col_.b, 0.16))
			ci.draw_string(fuente, Vector2(o.x + 8.0 * e, y + 30.0 * e), "%d m" % m, HORIZONTAL_ALIGNMENT_LEFT, -1, int(21.0 * e), TINTA)
			var ce_ := Vector2(o.x + an * 0.60, y + 34.0 * e)
			var sg := 1.0 if dcha else -1.0
			var am := deg_to_rad(clampf(gr, 22.0, 165.0))
			var cu := ce_ + Vector2(0, -15.0 * e)
			ci.draw_line(ce_, cu, col_, 4.0 * e)
			var fi := cu + Vector2(sin(am) * sg, -cos(am)) * 17.0 * e
			ci.draw_line(cu, fi, col_, 4.0 * e)
			var g := (fi - cu).normalized()
			ci.draw_colored_polygon(PackedVector2Array([fi + g * 9.0 * e, fi + Vector2(-g.y, g.x) * 7.0 * e, fi - Vector2(-g.y, g.x) * 7.0 * e]), col_)
			var pel := "!!!" if ce > 1.25 or gr > 118.0 else "!!" if ce > 0.95 or gr > 88.0 else "!" if ce > 0.62 else ""
			ci.draw_string(fuente, Vector2(o.x + an - 8.0 * e - fuente.get_string_size(pel, HORIZONTAL_ALIGNMENT_LEFT, -1, int(23.0 * e)).x, y + 31.0 * e), pel, HORIZONTAL_ALIGNMENT_LEFT, -1, int(23.0 * e), ROJO)
			hay = true
			break
	if not hay:
		ci.draw_string(fuente, Vector2(o.x + 8.0 * e, y + 30.0 * e), "RECTO A META", HORIZONTAL_ALIGNMENT_LEFT, -1, int(17.0 * e), TINTA)
