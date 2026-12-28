extends Node3D
## La cúpula enterrada: cinco anillos en escalones alrededor de una torre. Al acabar el líder cada vuelta se hunde el techo sobre el
## anillo de fuera (el derrumbe persigue a los rezagados) y se abre brecha al de dentro. Al final solo queda la torre del centro: el
## primero que entra sale disparado, la revienta, rompe el techo, y los demás tienen diez segundos para salir por el mismo agujero.
## Todo sale de seis horas (T y fin): quien manda las decide, van en la foto de red y cada aparato pinta lo mismo.
## Las piezas las hace pruebas/tumba/hace.py; las alturas y radios de aquí tienen que ser los de allí.

const es_momia := false
const es_recta := false
const es_autopista := false
const es_dakar := false
const es_marea := false
const VUELTAS := 5
const O := [245.0, 205.0, 167.0, 131.0, 97.0, 40.0]          # borde de fuera de cada anillo; el último, lo que queda alrededor de la torre
const W := [215.0, 177.0, 141.0, 107.0, 34.0]          # murete de dentro
const RN := [230.0, 191.0, 154.0, 119.0, 62.0]          # por donde se corre
const ALTO := [0.0, -5.0, -10.0, -15.0, -20.0]
const BARRE := [25.0, 23.0, 21.0, 19.0, 17.0]          # segundos que tarda el derrumbe en dar la vuelta a cada anillo
const TOPE := [58.0, 48.0, 44.0, 40.0, 36.0]          # si nadie llega, se cae igual
const EMBUDO := 0.30          # radianes antes de la raya en los que el escombro va cerrando el paso
const BRECHA := 0.62
const AVISA := 0.78          # a esto de la raya va el líder cuando el techo empieza a caer
const CAE := 2.4          # lo que tarda en llegar al suelo la primera piedra
const DURA_FIN := 10.0
const TORRE := 16.2
const PISOS := ["bajo", "medio", "cupula", "remate"]          # la torre, por piezas (pruebas/tumba/torre.py)
const G := 22.0
const COLMOS := [8.0, 7.2, 6.4, 5.8, 5.2, 6.0]
const Son := preload("res://scripts/Audio.gd")

var T := PackedFloat32Array([-1, -1, -1, -1, -1])
var fin := -1.0
var t := 0.0
var L := PackedFloat32Array()          # metros hasta el final de cada vuelta
var carrera
var th := PackedFloat32Array()          # ángulo que lleva dado cada coche desde la raya
var _an := PackedFloat32Array()
var _r := PackedFloat32Array()
var _enterrado := PackedByteArray()
var _pillado := PackedFloat32Array()
var _orden: Array = []          # ids, según van saliendo por el techo
var _dicho := {}

var _losas: Array = []          # por anillo: {mm: [3], de: [[cual, i, ang, r, fila, reposo, eje, vel, se_queda]…], hechas}
var _muros: Array = []
var _monton: Array = []
var _adornos: Array = []          # por murete: [mm, i, ángulo, reposo, desde]
var _fuego: MultiMeshInstance3D
var _halo: MultiMeshInstance3D
var _brasa: MultiMeshInstance3D
var _antorchas: Array = []          # [sitio, anillo del murete o -1, ángulo, apagada]
var _torre_mm: Array = []
var _haz: MeshInstance3D
var _cielo: MeshInstance3D
var _polvo: Array = []
var _polvo_t := PackedFloat32Array()
var _boquete := false
var _estalla := false
var _mats := {}
var _t_vista := 0.0
var _seg := -1


# ------------------------------------------------------------------ números

static func alto(r: float) -> float:
	if r < 33.0:
		var u := clampf((33.0 - r) / 19.0, 0.0, 1.0)
		return -20.0 + 2.2 * u * u * (3.0 - 2.0 * u)
	var y := 0.0
	for k in 4:
		var a: float = W[k] - 0.8
		if r >= a:
			break
		var u := minf(1.0, (a - r) / (a - O[k + 1]))
		y -= 5.0 * u * u * (3.0 - 2.0 * u)
	return y


static func techo(r: float) -> float:
	return 22.0 + 58.0 * pow(clampf(1.0 - (r / 262.0) * (r / 262.0), 0.0, 1.0), 0.8)


## Hora a la que cae el techo sobre el anillo k en ese ángulo (0..TAU desde la raya)
func cae(k: int, a: float) -> float:
	var h := INF
	if k < 5 and T[k] >= 0.0:
		h = T[k] + CAE + a / TAU * float(BARRE[k])
	if fin >= 0.0:
		h = minf(h, fin + 2.7 + k * 1.25 + 0.8 * sin(a * 3.0 + k * 2.0) + (0.4 if k == 5 else 0.0))
	return h


## Hasta dónde se puede uno ir hacia fuera
func borde(a: float) -> float:
	for k in 5:
		if t >= cae(k, a):
			continue
		var r: float = O[k]
		if T[k] >= 0.0 and a > TAU - EMBUDO and t >= T[k] + CAE:
			r = lerpf(r, O[k + 1] + 1.0, (a - TAU + EMBUDO) / EMBUDO)
		return r
	return O[5]


func roto(k: int, a: float) -> bool:
	if fin >= 0.0:
		return true
	if T[k] < 0.0:
		return false
	if k == 4:
		return t > T[k] + 0.9 + 1.4 * a / TAU
	return t > T[k] + 0.8 and (a > TAU - BRECHA or a < 0.35) or t > cae(k, a) - 2.0


func vuelta(id: int) -> int:
	return clampi(int(floorf(th[id] / TAU)) + 1, 1, VUELTAS)


func dentro(id: int) -> bool:          # ¿ya puede entrar en la torre?
	return fin >= 0.0 or T[4] >= 0.0 and th[id] >= TAU * VUELTAS - 0.45


static func nominal(h: float) -> float:
	var k := clampi(int(floorf((h + 0.5) / TAU)), 0, VUELTAS)
	var r: float = RN[mini(k, 4)]
	var f := h - TAU * k
	if k > 0 and k < VUELTAS and f < 0.12:
		r = lerpf(RN[k - 1], r, smoothstep(-0.5, 0.12, f))
	elif k == VUELTAS:
		r = lerpf(62.0, 26.0, smoothstep(-0.5, 0.3, f))
	return r


func _metros() -> void:
	L.resize(VUELTAS + 1)
	L[0] = 0.0
	for k in VUELTAS:
		L[k + 1] = L[k] + TAU * float(RN[k])


func meta() -> float:
	return L[VUELTAS]


func avance_de(h: float) -> float:
	if h < 0.0:
		return h * float(RN[0])
	var k := mini(int(h / TAU), VUELTAS - 1)
	return L[k] + (h - TAU * k) * float(RN[k])


func angulo_de(av: float) -> float:
	if av < 0.0:
		return av / float(RN[0])
	for k in VUELTAS:
		if av < L[k + 1] or k == VUELTAS - 1:
			return TAU * k + (av - L[k]) / float(RN[k])
	return 0.0


## El recorrido, para el resto del juego: una espiral hacia el centro
func trazar(ru: Ruta) -> void:
	_metros()
	var n := int(meta() / 5.0) + 8
	for i in n:
		var h := angulo_de(i * 5.0)
		var r := nominal(h)
		var q := Vector2(cos(h), sin(h)) * r
		var h2 := h + 0.004
		var q2 := Vector2(cos(h2), sin(h2)) * nominal(h2)
		ru.puntos.append(q)
		ru.dirs.append((q2 - q).normalized())
	ru._llenar_rejilla(n)


func punto(av: float, lado: float) -> Vector3:
	var h := angulo_de(av)
	var r := nominal(h) + lado
	return Vector3(cos(h) * r, alto(r), sin(h) * r)


func altura(x: float, z: float, _y := NAN) -> float:
	return alto(sqrt(x * x + z * z))


func rumbo_de(av: float) -> float:
	return -angulo_de(av)


func muestra(x: float, z: float, _y := NAN) -> Vector4:
	var r := sqrt(x * x + z * z)
	var cuesta := r < 215.0 and r > 97.0 and absf(alto(r - 0.5) - alto(r + 0.5)) > 0.05
	return Vector4(alto(r), 0.08 if cuesta else 0.03, 1.12, 0.12 if cuesta else 0.07)


func cabe(x: float, z: float) -> bool:
	var r := sqrt(x * x + z * z)
	return r < borde(fposmod(atan2(z, x), TAU)) - 3.0 and r > TORRE + 3.0


# ------------------------------------------------------------------ los coches

func empieza(c_) -> void:
	carrera = c_
	var n: int = carrera.coches.size()
	th.resize(n)
	_an.resize(n)
	_r.resize(n)
	_pillado.resize(n)
	_enterrado.resize(n)
	for c: CocheSim in carrera.coches:
		_an[c.id] = atan2(c.pos.z, c.pos.x)
		_r[c.id] = Vector2(c.pos.x, c.pos.z).length()
		th[c.id] = wrapf(_an[c.id], -PI, PI)


func proyecta(c: CocheSim) -> Vector3:
	var i := c.id
	if i >= th.size():
		return Vector3(c.avance, 0, 0)
	if _enterrado[i] == 0 and c.llegada < 0.0:
		var a := atan2(c.pos.z, c.pos.x)
		var r := Vector2(c.pos.x, c.pos.z).length()
		if r < 300.0 and r > 3.0:
			var d := wrapf(a - _an[i], -PI, PI)
			if absf(d) < 1.2:
				th[i] += d
			_an[i] = a
	var av := avance_de(th[i])
	if c.llegada < 0.0:
		av = minf(av, meta() - 1.0)
	else:
		av = meta() + 1.0
	return Vector3(av, Vector2(c.pos.x, c.pos.z).length() - nominal(th[i]), carrera.terreno.ruta.indice(av))


## Lo decide quien manda: cuándo se cae cada anillo y cuándo empieza el final
func _manda() -> void:
	var lider := -INF
	for c: CocheSim in carrera.coches:
		if _enterrado[c.id] == 0:
			lider = maxf(lider, th[c.id])
	for k in 5:
		if T[k] >= 0.0:
			continue
		var antes := 0.0 if k == 0 else T[k - 1]
		if (lider > TAU * (k + 1) - AVISA and t > antes + (9.0 if k > 0 else 0.0)) or t > antes + float(TOPE[k]):
			T[k] = t
		break
	if fin < 0.0 and T[4] >= 0.0 and t > T[4] + 45.0:
		fin = t


func paso(dt: float) -> void:
	t = carrera.tiempo
	var corre: bool = carrera.estado == "corriendo"
	if corre and carrera.rol != "cliente":
		_manda()
		if fin >= 0.0 and t > fin + DURA_FIN + 0.9:
			carrera._terminar()
			return
	if corre:
		_avisos()
	for c: CocheSim in carrera.coches:
		_coche(c, dt, corre)


func _avisos() -> void:
	for k in 5:
		if T[k] >= 0.0 and not _dicho.has(k):
			_dicho[k] = true
			for c: CocheSim in carrera.jugadores_coches:
				if c.llegada < 0.0:
					c.avisar(["¡SE HUNDE EL TECHO!  ¡ADENTRO!", "¡CAE OTRO ANILLO!  ¡ADENTRO!", "¡SIGUE CAYENDO!  ¡ADENTRO!", "¡ÚLTIMO ANILLO!  ¡A LA PLAZA!", "¡A LA TORRE!  ¡AL CENTRO!"][k], 2.6)
			for f: Vector3 in carrera._focos_cam:
				Son.en("derrumbe", f, 0.95, 1.0)
	if fin >= 0.0:
		var q := ceili(fin + DURA_FIN - t)
		if q != _seg and q >= 0 and q <= 10:
			_seg = q
			for c: CocheSim in carrera.jugadores_coches:
				if c.llegada < 0.0:
					c.avisar("¡SE HUNDE TODO!  ¡AL AGUJERO!  %d" % q if q > 0 else "¡SEPULTADO!", 1.15)
				elif q > 0 and q < 8:
					c.avisar("SE HUNDE EN %d" % q, 1.1)


func _coche(c: CocheSim, dt: float, corre: bool) -> void:
	var i := c.id
	if c.llegada >= 0.0:
		_sale_volando(c)
		return
	if _enterrado[i] == 1:
		_fuera(c)
		return
	var r := Vector2(c.pos.x, c.pos.z).length()
	if c.remoto:
		if r > 400.0:
			_enterrado[i] = 1
		elif corre and r < 7.0 and dentro(i):
			_entra(c)
		_r[i] = r
		return
	var a := fposmod(atan2(c.pos.z, c.pos.x), TAU)
	var n := Vector3(cos(a), 0, sin(a))          # hacia fuera
	var grueso := c.radio_c * 0.9 + 0.3 + c.semi * absf(c.base.z.x * n.x + c.base.z.z * n.z)
	if corre and dentro(i) and r < 7.5 and c.rebobina_t <= 0.0:
		_entra(c)
		return
	if c.rebobina_t > 0.0:
		_r[i] = r
		return
	# muretes: se queda en el lado del que venía
	if not c.atraviesa():
		for k in 5:
			var w: float = W[k]
			var d := r - w
			if absf(d) > grueso + 4.0 and (_r[i] - w) * d > 0.0 or roto(k, a):
				continue
			var lado := 1.0 if _r[i] > w else -1.0
			if d * lado < grueso + 0.6:
				_topa(c, n * lado, w + lado * (grueso + 0.6) - r, lado)
				r = w + lado * (grueso + 0.6)
	# la torre: solo entra quien ha dado sus vueltas
	if r < TORRE + grueso and not dentro(i):
		_topa(c, n, TORRE + grueso - r, 1.0)
		r = TORRE + grueso
		if c.es_jugador and c.aviso_t <= 0.0:
			c.avisar("TE FALTAN VUELTAS", 1.0)
	# el escombro (o el muro de fuera)
	var lim := borde(a) - grueso
	_pillado[i] = maxf(0.0, _pillado[i] - dt)
	if r > lim:
		if a > TAU - EMBUDO and fin < 0.0 and corre and r > lim + 26.0 * dt:          # en la brecha el escombro empuja hacia dentro, no aplasta
			lim = r - 26.0 * dt
		elif r > lim + 5.0 and corre:
			_aplasta(c, a, n, r)
			lim = minf(lim, borde(a) - grueso - 2.0)
		_topa(c, -n, r - lim, -1.0)
		r = lim
	_r[i] = r
	# ni volando se sale por el techo
	var tope := techo(r) - 3.0 - c.alto_total
	if c.pos.y > tope:
		c.pos.y = tope
		c.vel.y = minf(c.vel.y, 0.0)
	# empujando contra algo sin moverse: la grúa
	if corre and c.gas > 0.5 and c.motor_on and absf(c.vf) < 1.4 and c.volcado_t <= 0.0 and c.parado_t <= 0.0 and c.hielo_t <= 0.0 and c.rezo_t <= 0.0 and t > 6.0:
		c.varado_t += dt
		if c.varado_t > 3.6:
			_grua(c)
	else:
		c.varado_t = maxf(0.0, c.varado_t - dt * 2.0)


## Contra una pared circular: n apunta hacia donde se le devuelve
func _topa(c: CocheSim, n: Vector3, mete: float, _lado: float) -> void:
	c.pos.x += n.x * mete
	c.pos.z += n.z * mete
	var vn := c.vel.x * n.x + c.vel.z * n.z
	if vn >= 0.0:
		return
	var f := -vn
	var reb := 1.12 if c.es_jugador else 1.05
	var roza := 1.0 - minf(0.1, f * 0.006)
	c.vel.x = (c.vel.x - n.x * vn * reb) * roza
	c.vel.z = (c.vel.z - n.z * vn * reb) * roza
	# el morro se endereza con la pared
	var tg := Vector3(-n.z, 0, n.x)
	if tg.x * sin(c.yaw) + tg.z * cos(c.yaw) < 0.0:
		tg = -tg
	c.yaw = lerp_angle(c.yaw, atan2(tg.x + n.x * 0.12, tg.z + n.z * 0.12), minf(0.5, 0.05 + f * 0.012))
	if f > 10.0:
		c.danar((f - 10.0) * 0.025, -n, 0.2)
		c.golpe = maxf(c.golpe, clampf(f / 24.0, 0.2, 1.0))
		c.golpe_dir = -n
	if f > 3.0 and carrera._t_chispa <= 0.0 and carrera._cerca_camara(c.pos, 45.0):
		carrera._t_chispa = 0.09
		carrera._echar_chispas(c.pos - n * (c.radio_c + 0.2) + Vector3(0, 0.6, 0))


## Le ha caído el techo encima
func _aplasta(c: CocheSim, _a: float, n: Vector3, r: float) -> void:
	if _pillado[c.id] > 0.0:
		return
	_pillado[c.id] = 3.0
	if not c.es_jugador and (hash([c.id, carrera.semilla_carrera, int(r / 40.0)]) % 100) < 62:
		_enterrado[c.id] = 1
		_fuera(c)
		return
	c.vel = -n * 9.0 + Vector3(-n.z, 0, n.x) * minf(14.0, absf(c.vf) * 0.5) + Vector3(0, 8.0, 0)
	c.en_suelo = false
	c.danar(0.55, n, 0.3)
	c.golpe = 1.0
	c.golpe_dir = n
	if c.es_jugador:
		c.avisar("¡TE HA CAÍDO EL TECHO ENCIMA!", 1.8)
		Son.en("choque", c.pos, 0.9)


## Sepultado: fuera de la cúpula, donde no estorba a nadie
func _fuera(c: CocheSim) -> void:
	c.pos = Vector3(700.0 + 14.0 * c.id, -40.0, 700.0)
	c.vel = Vector3.ZERO
	c.vf = 0.0
	c.gas = 0.0
	c.disparar = false
	c.motor_on = false
	c.volcado_t = 0.0


func _grua(c: CocheSim) -> void:
	c.varado_t = 0.0
	var a := fposmod(atan2(c.pos.z, c.pos.x), TAU)
	var r := clampf(nominal(th[c.id]), 22.0, borde(a) - 7.0)
	c.pos = Vector3(cos(a) * r, alto(r) + 1.6, sin(a) * r)
	c.vel = Vector3.ZERO
	c.vf = 0.0
	c.yaw = atan2(-sin(a), cos(a))
	c.ia_yaw = c.yaw
	c.yaw_rate = 0.0
	c.base = Basis(Vector3.UP, c.yaw)
	c.volcado_t = 0.0
	c.en_suelo = false
	_r[c.id] = r
	if c.es_jugador:
		c.avisar("¡LA GRÚA TE SACA!", 1.4)
	if c.rem != null:
		for q in c.rem.todos():
			q._listo = false


## Ha entrado en la torre: se apunta la hora; si es el primero, aquí empieza el hundimiento
func _entra(c: CocheSim) -> void:
	c.llegada = t
	carrera._llegados += 1
	_orden.append(c.id)
	if fin < 0.0 and carrera.rol != "cliente":
		fin = t
	c.set_meta("tu_de", c.pos)
	if c.es_jugador:
		c.avisar("¡PRIMERO!  ¡AGÁRRATE!" if carrera._llegados == 1 else "¡ESCAPAS!  %dº" % carrera._llegados, 2.6)


const RETEN := 0.9          # segundos sobre el plato antes de salir disparado
const VUELO := 1.45          # del plato al techo

func _sale_volando(c: CocheSim) -> void:
	c.gas = 0.0
	c.freno = 0.0
	c.disparar = false
	c.volcado_t = 0.0
	if c.remoto:
		return
	var u := t - c.llegada
	var de: Vector3 = c.get_meta("tu_de", c.pos)
	var y0 := alto(0.0) + 0.6
	var p: Vector3
	var rueda := 0.0
	if u < RETEN:
		var k := smoothstep(0.0, 0.5, u)
		p = Vector3(de.x, y0, de.z).lerp(Vector3(0, y0, 0), k) + Vector3(sin(u * 90.0), 0, cos(u * 77.0)) * 0.05 * u
		p.y += 0.3 * absf(sin(u * 40.0)) * u
	else:
		var q := u - RETEN
		var h := techo(0.0) - y0
		if q < VUELO:
			p = Vector3(0, y0 + h * (q / VUELO), 0)
			rueda = q * 2.4
		else:
			# por encima del agujero: vuelta de campana y se queda asomado al borde
			q = minf(q - VUELO, 1.7)
			var a := 0.6 + 1.1 * float(_orden.find(c.id))
			var w := q / 1.7
			p = Vector3(cos(a), 0, sin(a)) * 27.0 * w
			p.y = techo(0.0) + 8.0 * w + 26.0 * w * (1.0 - w) * 2.0
			rueda = VUELO * 2.4 + (1.0 - (1.0 - w) * (1.0 - w)) * (TAU - VUELO * 2.4)
	var y := c.yaw
	c.vel = (p - c.pos) * float(Engine.physics_ticks_per_second) if c.pos.distance_to(p) < 6.0 else Vector3.ZERO
	c.pos = p
	c.vf = 0.0
	c.yaw_rate = 0.0
	c.en_suelo = u < RETEN
	c.base = Basis(Vector3.UP, y) * Basis(Vector3.RIGHT, -rueda)
	if c.es_jugador:
		if u >= RETEN and not c.has_meta("tu_a"):
			c.set_meta("tu_a", 1)
			c.golpe = 1.0
			Son.en("canon", c.pos, 1.0, 0.7)
		elif u >= RETEN + VUELO and int(c.get_meta("tu_a", 0)) == 1:
			c.set_meta("tu_a", 2)
			c.golpe = 1.0
			c.golpe_dir = Vector3.UP
			Son.en("choque", c.pos, 1.0, 0.8)


## Por dónde tira un rival
func ia(c: CocheSim, azar: float) -> void:
	var i := c.id
	if _enterrado[i] == 1 or c.llegada >= 0.0:
		return
	var v := maxf(0.0, c.vf)
	var a := fposmod(atan2(c.pos.z, c.pos.x), TAU)
	var r := maxf(1.0, Vector2(c.pos.x, c.pos.z).length())
	var mira := 11.0 + v * 0.75
	var pide := 999.0
	if dentro(i) and (r < 60.0 or roto(4, a)):
		# ¡al centro! sin pasarse de frenada
		c.ia_yaw = atan2(-c.pos.x, -c.pos.z) + (azar * 0.5 if r > 30.0 else 0.0)
		pide = 7.0 + r * 0.26
		c.set_meta("tope_curva", pide)
		return
	var da := mira / r
	var a2 := fposmod(a + da, TAU)
	var h2 := th[i] + da
	var k2 := clampi(int(floorf((h2 + 0.3) / TAU)), 0, 4)
	var ro := nominal(h2) + clampf(c.ia_carril / 42.0, -1.0, 1.0) * float([10.5, 9.5, 8.5, 7.5, 15.0][k2])
	var b := minf(borde(a), borde(a2)) - c.radio_c - 2.5
	if b < 50.0:
		ro = 27.0
	ro = minf(maxf(ro, r - 0.6 * mira), b)
	for k in 5:          # por donde el murete sigue en pie no se pasa
		var w: float = W[k]
		if r > w and ro < w + 3.5 and not roto(k, a2):
			ro = w + 3.5
		elif r < w and ro > w - 3.5 and not roto(k, a2):
			ro = w - 3.5
	c.ia_yaw = atan2(cos(a2) * ro - c.pos.x, sin(a2) * ro - c.pos.z) + azar
	pide = sqrt(13.0 * float(c.st["grip_duro"]) * maxf(20.0, minf(r, ro)))
	if ro < r - 14.0:
		pide = minf(pide, 32.0)
	c.set_meta("tope_curva", pide)


# ------------------------------------------------------------------ cámara

func _tapa(p: Vector3) -> bool:          # ¿hay escombro en ese sitio? (los montones se salen un poco de su gajo)
	var r := Vector2(p.x, p.z).length()
	var a := atan2(p.z, p.x)
	var d := 5.0 / maxf(20.0, r)
	return r > minf(borde(fposmod(a, TAU)), minf(borde(fposmod(a - d, TAU)), borde(fposmod(a + d, TAU)))) - 0.4


## Que no se meta en el escombro (si el derrumbe viene pegado, se arrima al coche), ni en el suelo ni en el techo
func corrige_camara(p: Vector3, coche: Vector3) -> Vector3:
	if _tapa(p):
		for q in 7:
			p = p.lerp(coche + Vector3(0, 3.4, 0), 0.22)
			if not _tapa(p):
				break
	var r := Vector2(p.x, p.z).length()
	p.y = clampf(p.y, alto(r) + 1.2, techo(r) - 2.6)
	return p


## Quien ha salido por el techo lo ve primero desde abajo y luego, asomado al agujero, cómo se hunden los demás
func camara_fin(c: CocheSim, cam: Camera3D) -> bool:
	if c.llegada < 0.0 or t - c.llegada > 900.0:
		return false
	var u := t - c.llegada
	var tem := Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * (0.12 + 0.9 * maxf(0.0, c.golpe))
	if u < RETEN + 0.12:
		var a := 0.70 + u * 0.10
		cam.global_position = Vector3(cos(a) * 24.0, alto(24.0) + 3.0, sin(a) * 24.0) + tem
		cam.fov = 66.0
		cam.look_at(c.pos + Vector3(0, 1.5, 0), Vector3.UP)
	elif u < RETEN + VUELO + 0.75:
		# sube detrás de él, desde debajo, y se queda mirando el boquete
		var s := u - RETEN - 0.12
		var a := 0.70 + s * 0.9
		var ry := lerpf(20.0, 8.5, smoothstep(0.0, 0.5, s))
		var y := minf(lerpf(alto(20.0) + 3.0, c.pos.y - 6.5, smoothstep(0.0, 0.45, s)), techo(0.0) - 17.0)
		cam.global_position = Vector3(cos(a) * ry, y, sin(a) * ry) + tem
		cam.fov = 78.0
		cam.look_at(Vector3(0, minf(c.pos.y + 1.0, techo(0.0) + 1.0), 0), Vector3.UP)
	else:
		var a2 := 0.9 + (u - RETEN - VUELO) * 0.10
		cam.global_position = Vector3(cos(a2) * 20.0, techo(20.0) - 5.0, sin(a2) * 20.0) + tem * 0.7
		cam.fov = 82.0
		cam.look_at(Vector3(-cos(a2) * 34.0, -20.0, -sin(a2) * 34.0), Vector3.UP)
	return true


# ------------------------------------------------------------------ montaje

func _mat(nom: String) -> StandardMaterial3D:
	if _mats.has(nom):
		return _mats[nom]
	var m := StandardMaterial3D.new()          # la luz va en la textura y en el color de cada punto: ni sol ni sombras (y vale para el modo compatible)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.disable_receive_shadows = true
	match nom:
		"suelo", "muro", "techo", "coloso", "torre", "adornos", "arena":
			m.albedo_texture = Datos.tex("res://texturas/tu_%s.png" % nom)
			if nom == "suelo" and not Datos.compatible:
				m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			if nom == "arena":
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				m.cull_mode = BaseMaterial3D.CULL_DISABLED
				m.albedo_color = Color(1.0, 0.86, 0.68, 0.8)
		"roca":
			m.albedo_texture = Datos.tex("res://texturas/tu_roca.png")
		"haz":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.disable_fog = true
		"cielo":
			var g := Gradient.new()
			g.offsets = PackedFloat32Array([0.0, 0.8, 0.9, 1.0])
			g.colors = PackedColorArray([Color(1.0, 0.98, 0.90), Color(0.72, 0.88, 1.0), Color(1.0, 0.86, 0.60, 0.5), Color(1.0, 0.7, 0.4, 0.0)])
			var tg := GradientTexture2D.new()
			tg.gradient = g
			tg.fill = GradientTexture2D.FILL_RADIAL
			tg.fill_from = Vector2(0.5, 0.5)
			tg.fill_to = Vector2(0.5, 0.0)
			m.albedo_texture = tg
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.disable_fog = true
		"fuego", "halo":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			m.billboard_keep_scale = true
			m.albedo_texture = Efectos.tex_suave()
			m.albedo_color = Color(1.0, 0.62, 0.22, 0.95) if nom == "fuego" else Color(1.0, 0.45, 0.14, 0.20)
	_mats[nom] = m
	return m


func _pon(malla: Mesh, mat: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malla
	mi.material_override = _mat(mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _mm(malla: Mesh, mat: String, n: int, colores := false) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = colores
	mm.mesh = malla
	mm.instance_count = n
	mm.custom_aabb = AABB(Vector3(-265, -40, -265), Vector3(530, 150, 530))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = _mat(mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


const FILAS := [[262.0, 243.0, 224.0, 205.0], [205.0, 186.0, 167.0], [167.0, 149.0, 131.0], [131.0, 114.0, 97.0], [97.0, 78.0, 59.0, 40.0], [40.0, 22.0, 9.0]]
const NADA := Transform3D(Vector3(0.0001, 0, 0), Vector3(0, 0.0001, 0), Vector3(0, 0, 0.0001), Vector3(0, -300, 0))

func montar(baja: bool) -> void:
	var d: Dictionary = (load("res://modelos/r_tumba.res") as Resource).get_meta("mallas")
	await Datos.respira("tumba")
	for g in 8:
		_pon(d["suelo_%d" % g], "suelo")
		_pon(d["muro_%d" % g], "muro")
	_pon(d["boveda"], "roca")
	var pl := _pon(d["plato"], "liso")
	pl.position.y = alto(0.0)
	pl.scale = Vector3(1.2, 1.0, 1.2)
	await Datos.respira("tumba")
	var col: Mesh = ((load("res://modelos/r_coloso.res") as Resource).get_meta("mallas") as Dictionary)["todo"]
	for k in 12:
		var a := (k + 0.5) * TAU / 12.0 + TAU / 24.0 * 0.0
		var co := _pon(col, "coloso")
		co.transform = Transform3D(Basis(Vector3(-sin(a), 0, cos(a)) * -10.0, Vector3(0, 10.5, 0), Vector3(-cos(a), 0, -sin(a)) * 10.0), Vector3(cos(a) * 252.0, -0.1, sin(a) * 252.0))
	var ra := RandomNumberGenerator.new()
	ra.seed = 77
	# el techo, losa a losa
	for k in 6:
		var de: Array = []
		var cuantas := [0, 0, 0]
		var filas: Array = FILAS[k]
		for f in filas.size() - 1:
			var r1: float = filas[f]
			var r0: float = filas[f + 1]
			var rm := (r0 + r1) * 0.5
			var n := maxi(6, roundi(TAU * rm / 18.0))
			for j in n:
				var a := (j + 0.5) * TAU / n
				var cual := (j + f) % 3 if k < 5 else 1
				var ra_ := Vector3(cos(a), 0, sin(a))
				var tg := Vector3(-ra_.z, 0, ra_.x)
				var z := ra_ * (r1 - r0) + Vector3(0, techo(r1) - techo(r0), 0)
				var arr := z.normalized().cross(tg).normalized()
				if arr.y < 0.0:
					arr = -arr
				var b := Basis(tg * (TAU * r1 / n * 1.01), arr * 2.2, z * 1.02)
				if b.determinant() < 0.0:
					b.x = -b.x
				var o := ra_ * rm + Vector3(0, (techo(r1) + techo(r0)) * 0.5, 0)
				de.append([cual, cuantas[cual], a, rm, f, Transform3D(b, o), Vector3(ra.randf_range(-1, 1), ra.randf_range(-0.3, 0.3), ra.randf_range(-1, 1)).normalized(), ra.randf_range(0.5, 1.5), ra.randf() < (0.16 if baja else 0.30), ra.randf_range(-0.55, 0.25), 0])
				cuantas[cual] += 1
		if k == 5:          # la clave de la cúpula
			var y := techo(0.0)
			de.append([2, 0, 0.0, 0.0, 9, Transform3D(Basis(Vector3(19, 0, 0), Vector3(0, 2.2, 0), Vector3(0, 0, 19)), Vector3(0, y + 0.1, 0)), Vector3.RIGHT, 1.0, false, 0.0, 0])
			cuantas[2] += 1
		var mms: Array = []
		for q in 3:
			mms.append(_mm(d["losa_%d" % q], "techo", maxi(1, cuantas[q]), true).multimesh)
			(mms[q] as MultiMesh).set_instance_transform(0, NADA)
		for e: Array in de:
			var mm: MultiMesh = mms[e[0]]
			mm.set_instance_transform(e[1], e[5])
			var luz: float = 0.62 + 0.22 * exp(-pow((float(e[3]) - 250.0) / 40.0, 2.0)) + 0.20 * exp(-pow(float(e[3]) / 70.0, 2.0)) + 0.07 * sin(float(e[2]) * 7.0 + float(e[3]))
			mm.set_instance_color(e[1], Color(luz, luz * 0.94, luz * 0.90))
		_losas.append({"mm": mms, "de": de, "queda": de.size()})
		await Datos.respira("tumba")
	# muretes y braseros
	for k in 5:
		var w: float = W[k]
		var n := roundi(TAU * w / 9.0)
		var mm := _mm(d["murete"], "muro", n, true).multimesh
		var de: Array = []
		for j in n:
			var a := (j + 0.5) * TAU / n
			var ra_ := Vector3(cos(a), 0, sin(a))
			var tr := Transform3D(Basis(Vector3(-ra_.z, 0, ra_.x) * -(TAU * w / n * 1.01), Vector3.UP, ra_), ra_ * w + Vector3(0, float(ALTO[k]) + 0.12, 0))
			mm.set_instance_transform(j, tr)
			var luz := 0.76 + 0.18 * cos(a * float([24, 20, 16, 12, 8][k]))
			mm.set_instance_color(j, Color(luz, luz * 0.9, luz * 0.78))
			de.append([a, tr, 0])
		_muros.append({"mm": mm, "de": de, "queda": n})
		for j: int in int([24, 20, 16, 12, 8][k]):
			var a := (j + 0.5) * TAU / float([24, 20, 16, 12, 8][k])
			_antorchas.append([Vector3(cos(a) * w, float(ALTO[k]) + 1.75, sin(a) * w), k, a, false])
	# encima de los muretes, entre brasero y brasero: columna, guardián o biombo, columna
	var da: Dictionary = (load("res://modelos/r_adornos.res") as Resource).get_meta("mallas")
	for k in 5:
		var nb: int = [24, 20, 16, 12, 8][k]
		var trozos: int = [6, 6, 4, 4, 1][k]          # por gajos, para no dibujar los que quedan a la espalda
		var lista: Array = []
		for g in trozos:
			var hay := {"pilar": [], "guarda": [], "biombo": []}
			for j in range(g * nb / trozos, (g + 1) * nb / trozos):
				var a := j * TAU / nb          # a mitad de camino entre dos braseros
				(hay["guarda" if j % 2 == 0 or baja and k < 4 else "biombo"] as Array).append(a)
				var ab := TAU / nb * (0.27 if k < 4 else 0.25)
				(hay["pilar"] as Array).append(a - ab)
				if not baja or k == 4:
					(hay["pilar"] as Array).append(a + ab)
			for nom: String in hay:
				var angs: Array = hay[nom]
				if angs.is_empty():
					continue
				var mm := _mm(da[nom], "adornos", angs.size()).multimesh
				var caja := AABB()
				for i in angs.size():
					var a: float = angs[i]
					var fu := Vector3(cos(a), 0, sin(a))
					var e: float = {"pilar": 9.0, "guarda": 8.6, "biombo": 9.5}[nom] * (1.0 if k < 4 else 1.12)
					var tr := Transform3D(Basis(Vector3(-fu.z, 0, fu.x) * -e, Vector3(0, e, 0), fu * e), fu * float(W[k]) + Vector3(0, float(ALTO[k]) + 1.70, 0))
					mm.set_instance_transform(i, tr)
					caja = AABB(tr.origin, Vector3.ONE) if i == 0 else caja.expand(tr.origin)
					lista.append([mm, i, a, tr, -1.0])
				mm.custom_aabb = caja.grow(16.0)
		_adornos.append(lista)
	for j in 24:
		var a := (j + 0.5) * TAU / 24.0
		_antorchas.append([Vector3(cos(a) * 252.2, 7.0, sin(a) * 252.2), -1, a, false])
	for j in 8:          # y en la cornisa de la torre (las ocho últimas de la lista)
		var a := j * TAU / 8.0
		_antorchas.append([Vector3(cos(a) * 15.9, alto(12.0) + 24.2, sin(a) * 15.9), -2, a, false])
	_brasa = _mm(d["brasero"], "liso", _antorchas.size())
	var qm := QuadMesh.new()
	qm.size = Vector2.ONE
	_halo = _mm(qm, "halo", _antorchas.size())
	_fuego = _mm(qm, "fuego", _antorchas.size())
	for j in _antorchas.size():
		_luce(j, true)
	# escombros: escondidos hasta que toque
	for k in 6:
		var n: int = [84, 68, 54, 42, 24, 9][k]
		var mms := [_mm(d["escombro_0"], "roca", n).multimesh, _mm(d["escombro_1"], "roca", n).multimesh, _mm(d["cascote_0"], "techo", n).multimesh, _mm(d["cascote_1"], "techo", n).multimesh]
		var de: Array = []
		for j in n:
			for q in 4:
				(mms[q] as MultiMesh).set_instance_transform(j, NADA)
			de.append([(j + 0.5) * TAU / n, 0, -1.0])
		_monton.append({"mm": mms, "de": de, "queda": n})
	# la torre
	var dt: Dictionary = (load("res://modelos/r_torre.res") as Resource).get_meta("mallas")
	for nom in PISOS:
		var n := 1 if nom == "remate" else 8
		var mm := _mm(dt[nom], "torre", n).multimesh
		mm.custom_aabb = AABB(Vector3(-70, -30, -70), Vector3(140, 140, 140))
		for j in n:
			mm.set_instance_transform(j, _gajo(j))
		_torre_mm.append(mm)
	# arena que se cuela por las grietas
	for k in 12:
		var a := k * TAU / 12.0
		var r := 249.0
		var ch := _pon(d["chorro"], "arena")
		ch.transform = Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(1.0, techo(r) + 1.0, 1.0)), Vector3(cos(a) * r, 0.5, sin(a) * r))
		_pon(d["arena"], "liso").position = Vector3(cos(a) * r, 0, sin(a) * r)
	_haz = _pon(d["haz"], "haz")
	_haz.position.y = -20.0
	_haz.visible = false
	# el cielo de fuera, que solo se ve cuando se abre el agujero
	var qc := PlaneMesh.new()
	qc.size = Vector2(170, 170)
	qc.flip_faces = true
	_cielo = _pon(qc, "cielo")
	_cielo.position.y = techo(0.0) + 62.0          # por delante se ve pasar al que sale
	_cielo.visible = false
	for q in 5:
		var p := Efectos.humareda(26 if baja else 40, 3.4, 4.0, 15.0, Color(0.66, 0.50, 0.33, 0.62), Color(0.52, 0.40, 0.28, 0.0))
		var pm: ParticleProcessMaterial = p.process_material
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = Vector3(13, 1.5, 13)
		pm.initial_velocity_min = 2.0
		pm.initial_velocity_max = 8.0
		pm.spread = 80.0
		pm.gravity = Vector3(0, 0.6, 0)
		p.visibility_aabb = AABB(Vector3(-120, -20, -120), Vector3(240, 90, 240))
		p.emitting = false
		add_child(p)
		_polvo.append(p)
		_polvo_t.append(0.0)


func _gajo(j: int) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, (j + 0.5) * TAU / 8.0) * Basis.from_scale(Vector3.ONE * 12.0), Vector3(0, alto(12.0) - 0.05, 0))


func _luce(j: int, si: bool) -> void:
	var p: Vector3 = _antorchas[j][0]
	_antorchas[j][3] = not si
	_brasa.multimesh.set_instance_transform(j, Transform3D(Basis(), p) if si else NADA)
	_halo.multimesh.set_instance_transform(j, Transform3D(Basis.from_scale(Vector3.ONE * 11.0), p + Vector3(0, 1.3, 0)) if si else NADA)
	_fuego.multimesh.set_instance_transform(j, Transform3D(Basis.from_scale(Vector3(1.9, 3.1, 1.9)), p + Vector3(0, 1.5, 0)) if si else NADA)


# ------------------------------------------------------------------ lo que se mueve

func _process(dt: float) -> void:
	_t_vista += dt
	if _mats.has("arena"):
		(_mats["arena"] as StandardMaterial3D).uv1_offset.y = -fposmod(_t_vista * 0.9, 1.0)
		var par := 0.88 + 0.08 * sin(_t_vista * 11.0) + 0.05 * sin(_t_vista * 17.3)
		(_mats["fuego"] as StandardMaterial3D).albedo_color.a = par
		(_mats["halo"] as StandardMaterial3D).albedo_color.a = 0.21 * par
	if carrera == null or not is_instance_valid(carrera):
		return
	t = carrera.tiempo
	for k in 6:
		if fin >= 0.0 or k < 5 and T[k] >= 0.0:
			_cae_techo(k)
			_crece(k)
	for k in 5:
		if fin >= 0.0 or T[k] >= 0.0:
			_rompe(k)
	if fin >= 0.0:
		_revienta()
	_nubes(dt)


func _cae_techo(k: int) -> void:
	var g: Dictionary = _losas[k]
	if int(g["queda"]) <= 0:
		return
	var filas: int = (FILAS[k] as Array).size() - 1
	for e: Array in g["de"]:
		var est: int = e[10]
		if est == 2:
			continue
		var a: float = e[2]
		var h := cae(k, a) + float(e[9])
		if k < 5 and T[k] >= 0.0 and int(e[4]) < filas - 1 and a > TAU - EMBUDO - 0.03:
			h = minf(h, T[k] + CAE)
		if k == 5 and float(e[3]) < 25.0:
			h = fin + RETEN + VUELO + 2.6 if fin >= 0.0 else INF
			if fin >= 0.0:          # la clave salta hacia arriba con el golpe
				var s2 := t - fin - RETEN - VUELO
				if s2 >= 0.0:
					var tr0: Transform3D = e[5]
					var m0: MultiMesh = (g["mm"] as Array)[e[0]]
					if s2 > 2.6:
						m0.set_instance_transform(e[1], NADA)
						e[10] = 2
						g["queda"] = int(g["queda"]) - 1
					else:
						var ha := Vector3(cos(a), 0, sin(a)) * (0.0 if float(e[3]) < 1.0 else 1.0)
						m0.set_instance_transform(e[1], Transform3D(Basis(e[6], float(e[7]) * s2 * 3.0) * tr0.basis, tr0.origin + ha * 17.0 * s2 + Vector3(0, 27.0 * s2 - 4.0 * s2 * s2 if float(e[3]) < 1.0 else 9.0 * s2 - 16.0 * s2 * s2, 0)))
				continue
		if h == INF:
			continue
		var tr: Transform3D = e[5]
		var y1 := alto(float(e[3])) + 1.2
		var tf := sqrt(2.0 * (tr.origin.y - y1) / G)
		var s := t - (h - tf)
		if s < -0.8:
			continue
		var mm: MultiMesh = (g["mm"] as Array)[e[0]]
		if s < 0.0:          # avisa: se desencaja y tiembla
			var te := (s + 0.8) / 0.8
			mm.set_instance_transform(e[1], Transform3D(Basis(e[6], 0.05 * te) * tr.basis, tr.origin + Vector3(sin(t * 60.0 + a), -2.0 * te, cos(t * 53.0 + a)) * 0.25 * te))
		elif s < tf:
			var o := tr.origin - Vector3(0, 0.5 + 0.5 * G * s * s, 0)
			mm.set_instance_transform(e[1], NADA if carrera._cerca_camara(o, 15.0) else Transform3D(Basis(e[6], 0.05 + float(e[7]) * s * 0.55) * tr.basis, o))          # que no cruce por delante de los ojos
		else:
			if e[8]:          # algunas se quedan clavadas en el montón
				mm.set_instance_transform(e[1], Transform3D(Basis(e[6], 0.05 + float(e[7]) * tf * 0.55) * tr.basis.scaled_local(Vector3(0.62, 1.0, 0.62)), Vector3(tr.origin.x, y1 + float(COLMOS[k]) * 0.62, tr.origin.z)))
			else:
				mm.set_instance_transform(e[1], NADA)
			e[10] = 2
			g["queda"] = int(g["queda"]) - 1


func _crece(k: int) -> void:
	var g: Dictionary = _monton[k]
	if int(g["queda"]) <= 0:
		return
	var de: Array = g["de"]
	for j in de.size():
		var e: Array = de[j]
		if int(e[1]) == 2:
			continue
		var a: float = e[0]
		var h := cae(k, a)
		var r0: float = O[k + 1] if k < 5 else 0.0
		var r1: float = 260.0 if k == 0 else float(O[k]) + 1.0
		var emb := false
		if t < h and k < 5 and T[k] >= 0.0 and a > TAU - EMBUDO and t >= T[k] + CAE:
			emb = true
			h = T[k] + CAE
			r0 = lerpf(float(O[k]), float(O[k + 1]) + 1.0, (a - TAU + EMBUDO) / EMBUDO)
			if int(e[1]) == 1:
				continue
		if t < h:
			continue
		if float(e[2]) < 0.0 or (int(e[1]) == 1 and not emb):
			if float(e[2]) < 0.0 or h > float(e[2]) + 1.0:
				_golpazo(k, a, (r0 + r1) * 0.5)
			e[2] = h
			if not emb:
				e[1] = 0
		r0 = minf(r0 + 2.6, r1 - 3.0)          # la punta no se mete en la pista
		var u := clampf((t - h) / 0.35, 0.0, 1.0)
		var ra_ := Vector3(cos(a), 0, sin(a))
		var an := TAU * (r0 + r1) * 0.5 / de.size()
		var colmo := float(COLMOS[k]) * (0.82 + 0.36 * absf(sin(a * 9.0 + k)))
		var b := Basis(Vector3(-ra_.z, 0, ra_.x) * -an * 1.25, Vector3(0, colmo * (0.1 + 0.9 * u), 0), ra_ * (r1 - r0))
		var tm := Transform3D(b, ra_ * (r0 + r1) * 0.5 + Vector3(0, alto(r0 + 1.0) - 0.2 - 5.0 * (1.0 - u), 0))
		((g["mm"] as Array)[j % 2] as MultiMesh).set_instance_transform(j, tm)
		((g["mm"] as Array)[2 + j % 2] as MultiMesh).set_instance_transform(j, tm)
		if u >= 1.0:
			e[1] = 1 if emb else 2
			if not emb:
				g["queda"] = int(g["queda"]) - 1


func _golpazo(_k: int, a: float, r: float) -> void:
	var p := Vector3(cos(a) * r, alto(r) + 2.0, sin(a) * r)
	if not carrera._cerca_camara(p, 170.0):
		return
	Son.en("derrumbe" if randf() < 0.25 else "golpe%d" % (1 + randi() % 3), p, 0.6, randf_range(0.5, 0.8), 170.0)
	for c: CocheSim in carrera.jugadores_coches:
		if not c.remoto and c.llegada < 0.0:
			var d := c.pos.distance_to(p)
			if d < 60.0:
				c.golpe = maxf(c.golpe, 0.34 * (1.0 - d / 60.0))
	# la nube más vieja se viene aquí
	var m := 0
	for q in _polvo.size():
		if _polvo_t[q] < _polvo_t[m]:
			m = q
	if _polvo_t[m] < 0.9:
		(_polvo[m] as GPUParticles3D).global_position = p
		(_polvo[m] as GPUParticles3D).emitting = true
		_polvo_t[m] = 1.7


func _nubes(dt: float) -> void:
	for q in _polvo.size():
		if _polvo_t[q] > 0.0:
			_polvo_t[q] -= dt
			if _polvo_t[q] <= 0.0:
				(_polvo[q] as GPUParticles3D).emitting = false


## Las columnas y estatuas del murete se vencen hacia dentro cuando este se rompe
func _vuelca(k: int) -> void:
	var l: Array = _adornos[k]
	for i in range(l.size() - 1, -1, -1):
		var e: Array = l[i]
		if float(e[4]) < 0.0:
			if not roto(k, e[2]):
				continue
			e[4] = t
		var u := (t - float(e[4])) / 1.3
		var tr: Transform3D = e[3]
		if u >= 1.0:
			(e[0] as MultiMesh).set_instance_transform(e[1], NADA)
			l.remove_at(i)
			continue
		var eje := tr.basis.x.normalized()
		(e[0] as MultiMesh).set_instance_transform(e[1], Transform3D(Basis(eje, -1.75 * u * u) * tr.basis, tr.origin + Vector3(0, -1.6 * u - 7.0 * maxf(0.0, u - 0.7), 0)))


func _rompe(k: int) -> void:
	_vuelca(k)
	var g: Dictionary = _muros[k]
	if int(g["queda"]) <= 0:
		return
	var mm: MultiMesh = g["mm"]
	var de: Array = g["de"]
	for j in de.size():
		var e: Array = de[j]
		if int(e[2]) == 2 or not roto(k, e[0]):
			continue
		if e.size() < 4:
			e.append(t)
		var u := (t - float(e[3])) / 0.7
		var tr: Transform3D = e[1]
		if u >= 1.0:
			mm.set_instance_transform(j, NADA)
			e[2] = 2
			g["queda"] = int(g["queda"]) - 1
		else:
			var b := tr.basis
			mm.set_instance_transform(j, Transform3D(Basis(b.x.normalized(), (1.5 if j % 2 else 1.1) * u) * b, tr.origin - b.z * 2.5 * u + Vector3(0, 1.6 * u - 5.5 * u * u, 0)))
	for j in _antorchas.size():
		var q: Array = _antorchas[j]
		if q[3]:
			continue
		if int(q[1]) == k and roto(k, q[2]) or int(q[1]) == -1 and k == 0 and t > cae(0, q[2]):
			_luce(j, false)


## La torre por los aires y el agujero del techo
func _revienta() -> void:
	var s := t - fin - RETEN
	if s >= 0.0 and s < 4.2:
		if not _estalla:
			_estalla = true
			Son.en("explosion3", Vector3(0, -15, 0), 1.0, 0.8, 400.0)
			(_polvo[0] as GPUParticles3D).global_position = Vector3(0, -14, 0)
			(_polvo[0] as GPUParticles3D).emitting = true
			_polvo_t[0] = 1.6
		if not bool(_antorchas[-1][3]):
			for j in range(_antorchas.size() - 8, _antorchas.size()):
				_luce(j, false)
		for q in 4:
			var mm: MultiMesh = _torre_mm[q]
			for j in mm.instance_count:
				var a := (j + 0.5) * TAU / 8.0
				var tr := _gajo(j)
				var ra_ := Vector3(cos(-a), 0, sin(-a))
				var eje := Vector3(-ra_.z, 0, ra_.x)
				# los pisos de arriba salen antes, más alto y más vueltos
				var vh: float = [15.0, 21.0, 25.0, 6.0][q] + (j * 37 % 9)
				var vy: float = [11.0, 22.0, 36.0, 62.0][q] + (j * 53 % 9)
				var cen := ra_ * float([13.8, 10.8, 7.2, 0.0][q]) + Vector3(0, [12.0, 32.0, 48.0, 61.0][q], 0)
				var gi := Basis(eje, -(1.3 + 0.8 * q + (j % 3) * 0.6) * s) * Basis(Vector3.UP, (j % 2 - 0.5) * s)
				var o := tr.origin + cen + ra_ * vh * s + Vector3(0, vy * s - 0.5 * G * s * s, 0)
				mm.set_instance_transform(j, NADA if o.y < -25.0 else Transform3D(gi * tr.basis, o - gi * cen))
	elif s >= 4.2 and _estalla:
		for mm: MultiMesh in _torre_mm:
			for j in mm.instance_count:
				mm.set_instance_transform(j, NADA)
		_estalla = false
	if s >= VUELO and not _boquete:
		_boquete = true
		_haz.visible = true
		_cielo.visible = true
		Son.en("derrumbe", carrera._focos_cam[0] if not carrera._focos_cam.is_empty() else Vector3.ZERO, 1.0)
		(_polvo[1] as GPUParticles3D).global_position = Vector3(0, techo(0.0) - 4.0, 0)
		(_polvo[1] as GPUParticles3D).emitting = true
		_polvo_t[1] = 1.2


# ------------------------------------------------------------------ red y mapa del cuadro

func empaquetar(a: PackedFloat32Array) -> void:
	a.append_array(T)
	a.append(fin)


func desempaquetar(a: PackedFloat32Array, i: int) -> int:
	for k in 5:
		T[k] = a[i + k]
	fin = a[i + 5]
	return i + 6


## El plano de la tumba: lo hundido, en marrón; tú, en rojo
func pinta(ci: Control, c: CocheSim, o: Vector2, e: float, fuente: Font) -> void:
	var R := 74.0 * e
	var m := o + Vector2(R + 8.0 * e, R + 8.0 * e)
	var k := R / 245.0
	ci.draw_circle(m + Vector2(3, 5) * e, R + 6.0 * e, Color(0, 0, 0, 0.3))
	ci.draw_circle(m, R + 6.0 * e, Color(0.94, 0.89, 0.78))
	for q in 5:
		var medio := (float(O[q]) + float(O[q + 1])) * 0.5 * k
		var an := (float(O[q]) - float(O[q + 1])) * k
		ci.draw_arc(m, medio, 0.0, TAU, 40, Color(0.80, 0.66, 0.44) if q % 2 == 0 else Color(0.86, 0.74, 0.54), an)
		if T[q] >= 0.0 or fin >= 0.0:
			var n := 24
			for j in n:
				var a := (j + 0.5) * TAU / n
				if t >= cae(q, a):
					ci.draw_arc(m, medio, a - PI / n, a + PI / n, 3, Color(0.30, 0.20, 0.13), an + 0.6 * e)
	ci.draw_line(m + Vector2(34.0 * k, 0), m + Vector2(R, 0), Color(0.16, 0.12, 0.08), 2.0 * e)
	ci.draw_circle(m, 13.0 * k + 1.5 * e, Color(0.72, 0.20, 0.12))
	for w: CocheSim in carrera.coches:
		if _enterrado.size() > w.id and _enterrado[w.id] == 0 and w.llegada < 0.0 and w != c:
			ci.draw_circle(m + Vector2(w.pos.x, w.pos.z) * k, (2.6 if w.es_jugador else 1.2) * e, w.color if w.es_jugador else Color(0.16, 0.12, 0.08, 0.7))
	if c.llegada < 0.0:
		ci.draw_circle(m + Vector2(c.pos.x, c.pos.z) * k, 5.0 * e, Color.WHITE)
		ci.draw_circle(m + Vector2(c.pos.x, c.pos.z) * k, 3.6 * e, Color(0.9, 0.12, 0.08))
	var tx := "¡FUERA!" if c.llegada >= 0.0 else ("¡A LA TORRE!" if c.id < th.size() and dentro(c.id) else "VUELTA %d/%d" % [vuelta(c.id) if c.id < th.size() else 1, VUELTAS])
	var fs := int(18.0 * e)
	var an2 := fuente.get_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 16.0 * e
	var rr := Rect2(m.x - an2 * 0.5, m.y + R + 1.0 * e, an2, 25.0 * e)
	ci.draw_rect(rr, Color(0.16, 0.12, 0.08))
	ci.draw_string(fuente, rr.position + Vector2(8.0 * e, 19.0 * e), tx, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 0.80, 0.35))
