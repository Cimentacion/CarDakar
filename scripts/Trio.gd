extends RefCounted
## Los tres camioncitos: el que conduces (un CocheSim como los demás) y los otros dos, que son otros CocheSim de verdad que se colocan solos
## en cuña detrás. Cada uno lleva su cuenta de golpes: el que se estrella, se cae o vuelca revienta y no vuelve en toda la carrera.
## Si revienta el que conduces, coges al azar uno de los que quedan (parado, para volver a arrancar); si no queda ninguno, revive uno al azar.
## Solo decide quien lo conduce; a los demás aparatos les llega como un suceso («furgo») con su número, así que da igual que llegue dos veces.

const NOMBRES := ["TANUKI 550", "DARUMA 550", "KAPPA 550"]
const SEMI := 1.22
const RADIO := 0.96
const CORTE := 1.25          # lo que la cámara se queda mirando el pepinazo
const AGUANTE := 21.0        # m/s que pierdes de golpe para que reviente a la primera
const ROCE := 5.0            # por debajo de esto no cuenta

var vivas := [true, true, true]
var mando := 0
var n := 0                              # sucesos ya vistos
var sims: Array = [null, null, null]       # CocheSim de los que van detrás (null = el que conduces o el que ya no está)
var pupa := [0.0, 0.0, 0.0]
var v_antes := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var v_ant2 := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var paz := [14.0, 14.0, 14.0]              # segundos en que no le pasa nada
var bajada := [0.0, 0.0, 0.0]           # lo rápido que venía cayendo
var toque := [0.0, 0.0, 0.0]            # recién golpeado: la cuña no tira de él, que se vea el golpe
var perdido := [0.0, 0.0, 0.0]
var junta := 1.0                        # 1 = cuña abierta, 0 = en fila (puentes, túneles, torre)
var rastro: Array = []                  # por dónde ha pasado el de delante: [sitio, postura, metros]
var corte_t := 0.0
var corte_p := Vector3.ZERO
var dentro := false                      # cámara en primera persona
var _boom := false
var _avisa: Array = []


static func es(c: RefCounted) -> bool:
	return bool(c.st.get("trio", false))


func quedan() -> int:
	return int(vivas[0]) + int(vivas[1]) + int(vivas[2])


## Los tres a la parrilla
func empezar(carrera: Node, c: CocheSim) -> void:
	mando = int(OS.get_environment("PYC_MANDO")) if OS.get_environment("PYC_MANDO") != "" else 0   # TODO-TESTEO
	dentro = OS.get_environment("PYC_DENTRO") != ""   # TODO-TESTEO
	for k in 3:
		if k == mando:
			continue
		var e := CocheSim.new()
		var cf: Dictionary = c.cfg.duplicate(true)
		cf["arma"] = ""
		e.configurar(cf)
		e.arma = ""
		e.cacharro = ""
		e.id = 1000 + c.id * 4 + k
		e.familia = c.id
		e.remoto = c.remoto
		e.semi = SEMI
		e.radio_c = RADIO
		e.alto_total = 2.3
		e.sale_t = 0.0
		var l := 1.0 if _hueco(k) == 0 else -1.0
		var t: Terreno = carrera.terreno
		if t.neon:
			var p0: Vector3 = c.ll[0] if c.ll_ok else c.pos
			e.pos = p0 + Vector3(l * 2.5, 0, -4.4)
			e.para_neon()
		else:
			e.pos = t.punto(c.avance - 4.4, c.lateral + l * 2.5)
		e.yaw = c.yaw if not t.neon else 0.0
		e.avance = c.avance - 4.4
		e.avance_salida = c.avance_salida
		e.lateral = c.lateral + l * 2.5
		e.ruta_idx = c.ruta_idx
		e.normal_suelo = Vector3.UP if t.neon else t.normal(e.pos.x, e.pos.z, e.pos.y)
		e._orientar()
		if t.neon:
			e.ll_ok = true
			e.ll = [e.pos, e.vel, e.base, e.yaw, e.normal_suelo]
		sims[k] = e


## 0 = a la izquierda, 1 = a la derecha
func _hueco(k: int) -> int:
	var h := 0
	for q in 3:
		if q != mando and q < k:
			h += 1
	return h


func escoltas() -> Array:
	return sims.filter(func(e): return e != null)


func _apunta(c: CocheSim) -> void:
	if not rastro.is_empty() and (rastro[-1][0] as Vector3).distance_squared_to(c.pos) > 400.0:
		rastro.clear()          # teletransporte
	var m := 0.0 if rastro.is_empty() else float(rastro[-1][2]) + (rastro[-1][0] as Vector3).distance_to(c.pos)
	if rastro.is_empty() or m - float(rastro[-1][2]) > 0.35:
		rastro.append([c.pos, c.base, m])
	while rastro.size() > 2 and m - float(rastro[1][2]) > 34.0:
		rastro.pop_front()


## Dónde estaba el de delante hace `d` metros: [sitio, postura]
func _hace(c: CocheSim, d: float) -> Array:
	var falta := d
	var p := c.pos
	var b := c.base
	for i in range(rastro.size() - 1, -1, -1):
		var q: Vector3 = rastro[i][0]
		var l := p.distance_to(q)
		if l >= falta and l > 0.001:
			var u := falta / l
			return [p.lerp(q, u), b.slerp((rastro[i][1] as Basis).orthonormalized(), u) if u > 0.0 else b]
		falta -= l
		p = q
		b = (rastro[i][1] as Basis).orthonormalized()
	return [p - b.z * falta, b]


## En la torre, en sus ascensores y cayendo al vacío no hay sitio para la cuña: van en fila por donde ha pasado el primero
func _en_fila(carrera: Node, c: CocheSim) -> bool:
	return not carrera.terreno.neon and (c.via >= 0 or c.cae or (c.torre_fase > 0 and c.torre_fase < 3) or (carrera.terreno.tumba != null and (c.llegada >= 0.0 or c.pos.y < -30.0)))


## Mueve a los dos de detrás. Se llama justo después de mover al que conduces
func paso(carrera: Node, c: CocheSim, dt: float, viento: Vector2, agarre: float) -> void:
	corte_t = maxf(0.0, corte_t - dt)
	if corte_t > 0.0 and not c.remoto:          # parado del todo hasta que vuelves a tener el volante
		c.vel.x = 0.0
		c.vel.z = 0.0
		c.vf = 0.0
	var b := c.base.orthonormalized()
	c.base = b
	_apunta(c)
	var t: Terreno = carrera.terreno
	var fila := _en_fila(carrera, c)
	var v := Vector2(c.vel.x, c.vel.z).length()
	# ¿cabe la cuña?
	var hueco := 1.0
	if fila:
		hueco = 0.0
	elif not t.neon:
		var a := _hace(c, 5.0 + v * 0.03)
		var y0 := t.altura(a[0].x, a[0].z, a[0].y)
		for l in [-3.1, 3.1]:
			var q: Vector3 = a[0] + (a[1] as Basis).x * float(l)
			var y1 := t.altura(q.x, q.z, a[0].y)
			if absf(y1 - y0 - (a[1] as Basis).x.y * float(l)) > 1.5:
				hueco = 0.0
	junta = move_toward(junta, hueco, dt * (2.2 if hueco < junta else 0.5))
	for k in 3:
		if carrera.estado == "corriendo":
			paz[k] = maxf(0.0, float(paz[k]) - dt)
		toque[k] = maxf(0.0, float(toque[k]) - dt)
		pupa[k] = maxf(0.0, float(pupa[k]) - 0.06 * dt)
		var e: CocheSim = sims[k]
		if e == null or not vivas[k]:
			continue
		var h := _hueco(k)
		var l := (1.0 if h == 0 else -1.0) * lerpf(0.0, 2.5 + minf(v, 90.0) * 0.012, junta)
		var d := lerpf(5.6 + h * 5.2, 4.3 + minf(v, 90.0) * 0.018, junta)
		var s := _hace(c, d)
		var meta: Vector3 = _dentro(carrera, c, s[0] + (s[1] as Basis).x * l, s[0])
		if fila or c.remoto or carrera.estado == "cuenta" or t.tumba != null:          # (bajo la cúpula van por las rodadas del primero)
			_pega(carrera, c, e, s, meta, dt, fila)
			continue
		e.combustible = float(e.st["deposito"])
		e.temp = 0.45
		e.motor_on = true
		e.fuga = 0.0
		e.pinchado = false
		e.torre_fase = 3 if c.torre_fase >= 3 else 0
		e.gasto_k = 0.0
		e.volcado_t = 0.0
		e.atasco = 0.0
		var dif := meta - e.pos
		dif.y = 0.0
		if e.pos.distance_squared_to(meta) > 85.0 * 85.0 or float(perdido[k]) > 3.5:
			_teletrae(e, meta, s[1], c)
			perdido[k] = 0.0
			paz[k] = maxf(float(paz[k]), 2.0)
			dif = Vector3.ZERO
		perdido[k] = float(perdido[k]) + dt if dif.length() > 14.0 and Vector2(e.vel.x, e.vel.z).length() < v * 0.5 + 2.0 else maxf(0.0, float(perdido[k]) - dt * 2.0)
		# velocidad que quiere: la del de delante por su mismo camino, más lo que le falte para llegar a su sitio
		var rumbo: Vector3 = (s[1] as Basis).z
		rumbo.y = 0.0
		rumbo = rumbo.normalized() if rumbo.length() > 0.05 else e.adelante()
		var quiere := rumbo * maxf(-3.0, c.vel.dot(c.base.z)) + (dif * 1.7).limit_length(9.0 + v * 0.22)
		if quiere.dot(rumbo) < 0.0 and v < 4.0:
			quiere -= rumbo * quiere.dot(rumbo)          # no da marcha atrás para colocarse
		var qv := Vector2(quiere.x, quiere.z).length()
		var va := Vector2(e.vel.x, e.vel.z).length()
		if qv > 1.2:
			var y := atan2(quiere.x, quiere.z)
			var g := wrapf(y - e.yaw, -PI, PI)
			e.giro = clampf(-g * 3.0, -1.0, 1.0)
			if e.en_suelo:
				e.yaw += g * minf(1.0, dt * 5.0)
		else:
			e.giro = 0.0
		e.gas = clampf((qv - va) * 0.3 + (0.35 if qv > 2.0 else 0.0), 0.0, 1.0)
		e.freno = clampf((va - qv) * 0.12, 0.0, 1.0) if va > qv + 2.0 or qv < 0.6 else 0.0
		e.resta = c.resta
		e.paso(dt, t, viento, agarre)
		if t.neon:
			carrera._pista_neon(e, dt)
		var fz := (6.0 if e.en_suelo else 1.2) * (0.12 if float(toque[k]) > 0.0 else 1.0)
		var kb := 1.0 - exp(-fz * dt)
		e.vel.x = lerpf(e.vel.x, quiere.x, kb)
		e.vel.z = lerpf(e.vel.z, quiere.z, kb)
		carrera._ruta(e)


## Que su sitio no caiga al mar, al otro lado del quitamiedos ni fuera de la pista
func _dentro(carrera: Node, c: CocheSim, p: Vector3, centro: Vector3) -> Vector3:
	var t: Terreno = carrera.terreno
	if t.neon:
		var i = int(fposmod(p.z, carrera.Neon.L)) % carrera.Neon.P.size()
		if carrera.Neon.K[i] * carrera.Neon.W[i] <= 2.95:
			var w: float = carrera.Neon.W[i] - RADIO - 0.3
			p.x = clampf(p.x, -w, w)
		return p
	if t.tumba != null and t.tumba.es_momia:          # si no cabe entre los muros, por las rodadas del primero
		return centro if t.tumba.pared(p.x, p.z) < RADIO + 1.0 and p.y < t.tumba._bil(t.tumba._sup, p.x, p.z) - 1.4 else p
	if t.tumba != null:
		var rr := Vector2(p.x, p.z).length()
		var lim: float = t.tumba.borde(fposmod(atan2(p.z, p.x), TAU)) - 2.0
		return p if rr < lim or rr < 1.0 else Vector3(p.x * lim / rr, p.y, p.z * lim / rr)
	var izq := INF
	var der := INF
	var r := t.ruta.proyectar(p.x, p.z, c.ruta_idx)
	if t.costa:
		var i := Terreno.Costa.fila(t.ruta, r.x)
		izq = Terreno.Costa.izq[i]
		der = Terreno.Costa.der[i]
	else:
		var tr := t.tramos.tramo_en(r.x)
		if not tr.is_empty() and int(tr["tipo"]) == Tramos.VALLE:
			izq = t.tramos.medio_valle(tr, r.x)
			der = izq
	if izq == INF:
		return p
	var l := clampf(r.y, -absf(der) + 1.5, absf(izq) - 1.5)
	if l == r.y:
		return p
	var d := t.ruta.direccion(r.x)
	return p + Vector3(d.y, 0, -d.x) * (l - r.y)


## Pegado a su sitio, sin física (en fila, en la salida y los de los demás)
func _pega(carrera: Node, c: CocheSim, e: CocheSim, s: Array, meta: Vector3, dt: float, fila: bool) -> void:
	var t: Terreno = carrera.terreno
	var antes := e.pos
	if fila:
		e.pos = meta
		e.base = s[1]
	else:
		var y := meta.y
		if not t.neon:
			var hs := t.altura(meta.x, meta.z, meta.y + 0.6)
			y = hs if absf(hs - meta.y) < 2.5 or c.en_suelo else maxf(hs, meta.y)
			e.normal_suelo = t.normal(meta.x, meta.z, y)
		var k := minf(1.0, dt * 7.0)
		var p := Vector3(meta.x, y, meta.z)
		e.pos = p if e.pos.distance_squared_to(p) > 900.0 else (e.pos + c.vel * dt).lerp(p, k)
		if not t.neon and c.en_suelo:
			e.pos.y = lerpf(e.pos.y, t.altura(e.pos.x, e.pos.z, e.pos.y + 0.6), minf(1.0, dt * 20.0))
		e.base = Basis((e.base.orthonormalized().get_rotation_quaternion()).slerp((s[1] as Basis).get_rotation_quaternion(), minf(1.0, dt * 6.0)))
	e.vel = c.vel if e.pos.distance_squared_to(antes) > 100.0 or dt <= 0.0 else (e.pos - antes) / dt
	e.vf = c.vf
	e.yaw = atan2(e.base.z.x, e.base.z.z)
	e.giro = c.giro
	e.en_suelo = c.en_suelo
	e.avance = c.avance - 5.0
	e.lateral = c.lateral
	e.ruta_idx = c.ruta_idx
	e.torre_fase = c.torre_fase


func _teletrae(e: CocheSim, p: Vector3, b: Basis, c: CocheSim) -> void:
	e.pos = p + Vector3(0, 0.3, 0)
	e.base = b
	e.yaw = atan2(b.z.x, b.z.z)
	e.vel = c.vel
	e.ruta_idx = c.ruta_idx
	e.avance = c.avance
	e.lateral = c.lateral
	e.valle_lado = c.valle_lado
	e.valle_a0 = c.valle_a0
	e.mojado_t = 0.0
	e.varado_t = 0.0
	e.revienta = false


## Al final del paso, con los choques ya resueltos: ¿ha reventado alguno?
func juzga(carrera: Node, c: CocheSim, dt: float) -> void:
	if c.remoto or carrera.estado != "corriendo":
		for k in 3:
			var o: CocheSim = c if k == mando else sims[k]
			if o != null:
				v_antes[k] = o.vel
		return
	var especial: bool = c.rebobina_t > 0.0 or _en_fila(carrera, c) or c.atraviesa()
	var caen: Array = []
	for k in 3:
		var o: CocheSim = c if k == mando else sims[k]
		if o == null or not vivas[k]:
			continue
		if especial or c.llegada >= 0.0:
			paz[k] = maxf(float(paz[k]), 2.5)
		var vy := -(v_antes[k] as Vector3).y
		v_antes[k] = o.vel
		var golpazo := false
		if carrera.terreno.tumba != null and not carrera.terreno.tumba.es_momia and k != mando and Vector2(o.pos.x, o.pos.z).length() > carrera.terreno.tumba.borde(fposmod(atan2(o.pos.z, o.pos.x), TAU)) + 3.0:
			o.revienta = true          # le ha caído el techo encima
		if o.tumbos > 0:
			if float(paz[k]) <= 0.0:
				pupa[k] = float(pupa[k]) + 0.62
			o.tumbos = 0
		if o.pared_v > 0.0:
			_apunta_golpe(k, o.pared_v)
			o.pared_v = 0.0
		if vy > 13.0 and o.en_suelo and not carrera.terreno.neon and o.normal_suelo.y > 0.7 and not _barranco(carrera, o):          # ha caído de muy alto
			_apunta_golpe(k, (vy - 13.0) * 1.5)
			golpazo = vy > 26.0
		if float(paz[k]) > 0.0:
			if not o.revienta:
				continue
			o.revienta = false
			continue
		if float(pupa[k]) >= 1.0 or golpazo or o.revienta or (o.en_suelo and o.base.y.y < 0.15 and not o.arana):
			if OS.get_environment("PYC_TRIO") != "":   # TODO-TESTEO
				printerr("FURGO t=%.1f k=%d mando=%d pupa=%.2f vy=%.1f vuelca=%s av=%.0f v=%.0f" % [carrera.tiempo, k, mando, pupa[k], vy, o.revienta, o.avance, o.vf])
			caen.append(k)
	for k: int in caen:
		_muere(carrera, c, k)


## Al cráter de la torre se salta desde arriba, y lo hacen todos: esa caída no cuenta
func _barranco(carrera: Node, o: CocheSim) -> bool:
	var tr: Dictionary = carrera.terreno.tramos.tramo_en(o.avance)
	return not tr.is_empty() and int(tr["tipo"]) == Tramos.TORRE


func mide(c: CocheSim, cuenta: float) -> void:
	for k in 3:
		var o: CocheSim = c if k == mando else sims[k]
		if o == null:
			continue
		if cuenta > 0.0:
			var dv: Vector3 = o.vel - (v_ant2[k] as Vector3)
			dv.y = 0.0
			var f := o.adelante()
			dv -= f * maxf(0.0, dv.dot(f))          # que te empujen por detrás no duele
			_apunta_golpe(k, dv.length() * cuenta)
		v_ant2[k] = o.vel


func _apunta_golpe(k: int, g: float) -> void:
	if g < ROCE or float(paz[k]) > 0.0:
		return
	pupa[k] = float(pupa[k]) + (g - ROCE) / (AGUANTE - ROCE) * (1.0 if k == mando else 0.75)
	toque[k] = 0.35
	if OS.get_environment("PYC_TRIO") == "2":   # TODO-TESTEO
		printerr("  golpe k=%d%s g=%.1f pupa=%.2f" % [k, "*" if k == mando else "", g, pupa[k]])


## Un pepinazo cerca (misiles, minas, otra furgoneta no)
func boom(p: Vector3, grande: bool, c: CocheSim) -> void:
	if _boom or c.remoto:
		return
	for k in 3:
		var o: CocheSim = c if k == mando else sims[k]
		if o != null and vivas[k] and float(paz[k]) <= 0.0 and o.pos.distance_squared_to(p) < (30.0 if grande else 7.0):
			pupa[k] = float(pupa[k]) + (0.75 if grande else 0.3)


func _muere(carrera: Node, c: CocheSim, k: int) -> void:
	if not vivas[k]:
		return
	var o: CocheSim = c if k == mando else sims[k]
	var quedan_v: Array = []
	for q in 3:
		if q != k and vivas[q]:
			quedan_v.append(q)
	var m := mando
	if k == mando:
		m = quedan_v[randi() % quedan_v.size()] if not quedan_v.is_empty() else randi() % 3
	var bits := 0
	for q in 3:
		if quedan_v.has(q) or q == m:
			bits |= 1 << q
	var d := {"tipo": "furgo", "pos": o.pos, "vel": v_antes[k], "dueno": c.id, "k": k, "m": m, "vivas": bits, "n": n + 1}
	aplica(carrera, c, d)
	_avisa.append(d)


func avisos() -> Array:
	var l := _avisa
	_avisa = []
	return l


## Lo que se ve y lo que cambia (aquí y en los demás aparatos)
func aplica(carrera: Node, c: CocheSim, d: Dictionary) -> void:
	if int(d["n"]) <= n:
		return
	n = int(d["n"])
	var k := int(d["k"])
	if c.remoto and OS.get_environment("PYC_TRIO") != "":   # TODO-TESTEO
		printerr("RED t=%.1f coche=%d revienta=%d manda=%d quedan=%d" % [carrera.tiempo, c.id, k, int(d["m"]), int(d["vivas"])])
	var m := int(d["m"])
	var o: CocheSim = c if k == mando else sims[k]
	_boom = true
	if o != null:
		carrera.revienta_furgo(c, k, o.transformacion(), d["vel"] if c.remoto else o.vel * 0.3 + (d["vel"] as Vector3) * 0.5)
	_boom = false
	for q in 3:
		vivas[q] = (int(d["vivas"]) >> q) & 1 == 1
		if not vivas[q]:
			sims[q] = null
	pupa[k] = 0.0
	if k != mando:
		sims[k] = null
		return
	# el relevo
	var e: CocheSim = sims[m]
	corte_p = c.pos
	corte_t = CORTE
	mando = m
	sims[m] = null
	pupa[m] = 0.0
	paz[m] = 4.0
	if c.remoto:
		return
	var t: Terreno = carrera.terreno
	var vale: bool = e != null and e.en_suelo and e.mojado_t <= 0.0 and e.normal_suelo.y > 0.75 and e.pos.distance_squared_to(c.pos) < 90.0 * 90.0
	if not vale and t.tumba != null:
		t.tumba._grua(c)
		c.aviso_t = 0.0
	elif vale:
		c.pos = e.pos
		c.yaw = e.yaw
		c.base = e.base
		c.normal_suelo = e.normal_suelo
		c.ruta_idx = e.ruta_idx
		c.avance = e.avance
		c.lateral = e.lateral
		c.valle_lado = e.valle_lado
		c.valle_a0 = e.valle_a0
		c.hundido = e.hundido
		c.en_suelo = true
	else:
		if t.neon:
			c.pos = Vector3(0, 0.2, c.pos.z)
			c.yaw = 0.0
			c.normal_suelo = Vector3.UP
		else:
			var la := clampf(c.lateral, -3.0, 3.0)
			if t.costa:
				la = Terreno.Costa.carril(Terreno.Costa.fila(t.ruta, c.avance), c.ia_carril)
			c.pos = t.punto(c.avance, la) + Vector3(0, 0.5, 0)
			c.yaw = t.ruta.rumbo(c.avance)
			c.normal_suelo = Vector3.UP
			c.valle_lado = 0
			c.lateral = la
		c.base = Basis(Vector3.UP, c.yaw)
		c.en_suelo = false
	if t.tumba != null and not t.tumba.es_momia:
		t.tumba._r[c.id] = Vector2(c.pos.x, c.pos.z).length()
	c.vel = Vector3.ZERO
	c.vf = 0.0
	c.yaw_rate = 0.0
	c.trompo = 0.0
	c.giro_aire = Vector3.ZERO
	c.volcado_t = 0.0
	c.mojado_t = 0.0
	c.varado_t = 0.0
	c.atasco = 0.0
	c.vuelco = 0.0
	c.marcha = 1
	c.rpm = 0.25
	c.nitro_t = 0.0
	c.fuego_t = 0.0          # lo que arde es el otro
	c.golpe = 0.0
	c.golpe_visto = 0.0
	c.revienta = false
	c.tumbos = 0
	c.pared_v = 0.0
	c.combustible = maxf(c.combustible, float(c.st["deposito"]) * 0.7)          # cada camioncito lleva su depósito
	c.temp = 0.45
	c.motor_on = true
	v_antes[m] = Vector3.ZERO
	rastro.clear()
