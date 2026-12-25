extends RefCounted
## Lo que hace el golfista: apunta (GIRO), carga el golpe (mantener GAS) y al soltar le pega. La bola va tan lejos como dé el
## motor; en cuanto cae, saca el carrito y va solo a por ella. En las zonas con techo o murallas conduce el carrito como un coche.

const G := preload("res://scripts/Golfista.gd")
const SIN_GOLF := [Tramos.CUEVA, Tramos.CIUDAD, Tramos.TORRE, Tramos.OASIS, Tramos.FABRICAS, Tramos.CORNISA]
const SUBE := 0.95                 # segundos que tarda la barra en llenarse
const PALOS := [[0.0, "PUTT"], [0.16, "HIERRO 9"], [0.34, "HIERRO 7"], [0.52, "HIERRO 5"], [0.7, "MADERA 3"], [0.88, "DRIVER"]]

var fase := "apunta"               # apunta · golpe · vuelo · carro · libre
var en_carro := false
var bola_puesta := true
var atras := 0.0
var sigue := 0.0
var mira := 0.0
var sube_mira := 0.25
var cargando := false
var carga := 0.0
var pot := 0.0
var ultima := 0.0
var alcance := 300.0
var desvio := 0.0
var largo := 0.0                   # metros del golpe en curso (o del que está cargando)
var golpes := 0
var auto := false                  # lo lleva la máquina (pruebas)
var camino := PackedVector3Array() # por dónde va a ir (o va) la bola
var bola := Vector3.ZERO
var t := 0.0
var dura := 2.0
var puf := false                   # acaba de aparecer o desaparecer el carrito: lo pinta la carrera
var evento := {}                   # golpe nuevo, para que lo vean los demás
var ensena := true                 # enseñar la trayectoria (solo en el aparato de quien juega)
var _fin := Vector3.ZERO           # dónde se queda la bola
var _de := Vector3.ZERO
var _a := Vector3.ZERO
var _yv := 0.0
var _t_camino := 0.0
var _suelto := false


func palo() -> String:
	var r := ""
	for q: Array in PALOS:
		if (pot if cargando or fase != "apunta" else 1.0) >= float(q[0]):
			r = q[1]
	return r


## Cuánto llega la bola a tope con este motor (m)
static func alcance_de(hp: float) -> float:
	return clampf(60.0 + 9.5 * sqrt(maxf(0.0, hp)), 90.0, 850.0)


func reinicia() -> void:
	fase = "apunta"
	en_carro = false
	bola_puesta = true
	atras = 0.0
	sigue = 0.0
	mira = 0.0
	cargando = false
	carga = 0.0
	pot = 0.0
	t = 0.0
	camino = PackedVector3Array()


## Metros que puede avanzar antes de llegar a una zona sin golf (0 = ya está dentro)
func _sitio(c: CocheSim, te: Terreno, hasta: float) -> float:
	if te.neon:
		return 0.0
	var tr := te.tramos
	for q in [-25.0, 0.0, 30.0]:
		if _tapado(tr, c.avance + float(q)):
			return 0.0
	var d := 40.0
	while d < hasta + 60.0:
		if _tapado(tr, c.avance + d):
			return d - 35.0
		d += 20.0
	return hasta + 60.0


func _tapado(tr: Tramos, a: float) -> bool:
	var q := tr.tramo_en(a)
	return not q.is_empty() and int(q["tipo"]) in SIN_GOLF


## Trayectoria de un golpe de d metros hacia yaw. Si por medio hay una pared, ahí se queda
func _calcula(c: CocheSim, te: Terreno, yaw: float, d: float, n := 34) -> PackedVector3Array:
	var dir := Vector3(sin(yaw), 0, cos(yaw))
	var p0 := c.pos + Basis(Vector3.UP, yaw) * (G.BOLA * G.E) + Vector3(0, 0.12, 0)
	var y1 := te.altura(p0.x + dir.x * d, p0.z + dir.z * d)
	var alto := maxf(2.0, d * 0.17)
	var r := PackedVector3Array([p0])
	for i in range(1, n + 1):
		var u := float(i) / n
		var p := p0 + dir * d * u
		p.y = lerpf(p0.y, y1 + 0.05, u) + 4.0 * alto * u * (1.0 - u)
		if te.costa and Terreno.Costa.cual >= 1 and Terreno.Costa.donde(p.x, p.z) and Terreno.Costa.techo[Terreno.Costa.u_i] < 900.0:          # bajo techo, raso
			p.y = minf(p.y, Terreno.Costa.YR[Terreno.Costa.u_i] + Terreno.Costa.techo[Terreno.Costa.u_i] - 0.5)
		if u > 0.05 and u < 1.0:
			var h := te.altura(p.x, p.z)
			if h > p.y:
				var q := r[r.size() - 1]
				var hq := te.altura(q.x, q.z)
				if hq < q.y - 1.0:
					r.push_back(Vector3(q.x, hq + 0.05, q.z))
				return r
		r.push_back(p)
	return r


## Busca un golpe válido: ni dentro de una zona con techo ni fuera de la ruta
func _golpe(c: CocheSim, te: Terreno, yaw: float, d: float, sitio: float) -> PackedVector3Array:
	var r := _calcula(c, te, yaw, d)
	var base := _rumbo(c, te, d)
	for _i in 7:
		var f := r[r.size() - 1]
		var q := te.ruta.proyectar(f.x, f.z, c.ruta_idx if te.costa else -1)
		var mal := false
		if q.x > c.avance + sitio:
			d *= 0.8
			mal = true
		if absf(q.y) > Terreno.BORDE - 12.0:
			yaw = lerp_angle(yaw, base, 0.5)
			mal = true
		if te.tumba != null and not mal and not te.tumba.cabe(f.x, f.z):
			yaw = lerp_angle(yaw, base, 0.5)
			d *= 0.85
			mal = true
		if te.costa and not mal and Terreno.Costa.cual >= 1:          # que la bola no atraviese la roca: hasta la siguiente curva y ya
			for k in [1, 2, 3]:
				var g := r[r.size() * k / 4]
				if not mal and not Terreno.Costa.cabe(g.x, g.z, 0.5):
					d *= 0.8
					mal = true
		if te.costa and not mal and not Terreno.Costa.cabe(f.x, f.z):          # en la isla, siempre a la carretera o a su orilla
			yaw = lerp_angle(yaw, base, 0.5)
			mal = true
		if not mal:
			return r
		base = _rumbo(c, te, d)
		r = _calcula(c, te, yaw, d)
	if te.costa:
		var fin := r[r.size() - 1]
		if not Terreno.Costa.cabe(fin.x, fin.z):          # ni a la de siete: al centro de la calzada
			var fila := Terreno.Costa.fila(te.ruta, c.avance + d)
			var cen := te.ruta.punto(c.avance + d, Terreno.Costa.carril(fila, 0.0))
			r = _calcula(c, te, atan2(cen.x - c.pos.x, cen.y - c.pos.z), Vector2(cen.x - c.pos.x, cen.y - c.pos.z).length())
	return r


## Hacia dónde sigue la ruta a d metros de aquí
func _rumbo(c: CocheSim, te: Terreno, d: float) -> float:
	var q := te.ruta.punto(c.avance + maxf(60.0, d), clampf(c.lateral, -30.0, 30.0) * 0.5)
	return atan2(q.x - c.pos.x, q.y - c.pos.z)


## Devuelve true si se ha ocupado de mover al coche; false = que lo mueva la física de siempre
func paso(c: CocheSim, dt: float, te: Terreno) -> bool:
	t += dt
	if c.volcado_t > 0.0 or not c.en_suelo or c.via >= 0 or c.cae:
		# le han dado (o va por la torre): eso ya es cosa de la física
		if fase != "libre":
			reinicia()
			en_carro = c.via >= 0 or c.cae
			if en_carro:
				fase = "libre"
		return false
	var hp := c.potencia_w() / 745.7 / 0.85
	alcance = alcance_de(hp) * (1.0 if c.motor_on and c.combustible > 0.0 else 0.25)
	var sitio := _sitio(c, te, alcance) if fase in ["apunta", "libre"] else 9999.0
	if fase == "libre":
		en_carro = true
		if sitio >= 60.0 and c.tiene_suelo_firme():
			c.gas = 0.0
			c.freno = 1.0
			c.vel *= exp(-2.5 * dt)
			if absf(c.vf) < 5.0:
				reinicia()
				puf = true
				c.avisar("¡A JUGAR!", 0.9)
		return false
	if fase == "apunta" and sitio < 60.0:
		reinicia()
		fase = "libre"
		en_carro = true
		puf = true
		c.avisar("AQUÍ NO SE PUEDE JUGAR: ¡AL CARRITO!", 1.6)
		return false
	match fase:
		"apunta":
			_apunta(c, dt, te, sitio)
		"golpe":
			_pegar(c, dt)
		"vuelo":
			_vuelo(c, dt)
		"carro":
			_ir(c, dt, te)
	return true


func _quieto(c: CocheSim, te_y: float) -> void:
	c.vel = Vector3.ZERO
	c.vf = 0.0
	c.yaw_rate = 0.0
	c.lat_acel = 0.0
	c.vuelco = 0.0
	c.trompo = 0.0
	c.atasco = 0.0
	c.hundido = 0.0
	c.derrape = 0.0
	c.pos.y = te_y
	c.normal_suelo = Vector3.UP
	c.apoyo = 0.0
	c.marcha = 1
	c._orientar()


func _apunta(c: CocheSim, dt: float, te: Terreno, sitio: float) -> void:
	atras = lerpf(atras, 0.12 + 0.88 * pot if cargando else 0.0, minf(1.0, dt * 14.0))
	sigue = 0.0
	mira = lerpf(mira, 0.0, minf(1.0, dt * 6.0))
	bola_puesta = true
	desvio = clampf(desvio - c.giro * dt * 1.1, -1.2, 1.2)
	var quiere := _rumbo(c, te, alcance * (0.75 if not cargando else 0.8)) + desvio
	c.yaw = lerp_angle(c.yaw, quiere, minf(1.0, dt * 9.0))
	var gas := c.gas > 0.4
	if auto:
		gas = not (cargando and pot > 0.93)
	if gas and not cargando and not _suelto:
		cargando = true
		carga = 0.0
	elif gas and cargando:
		carga += dt
		var u := fmod(carga / SUBE, 2.0)
		pot = u if u <= 1.0 else 2.0 - u
		ultima = pot
	elif not gas and cargando:
		cargando = false
		if pot > 0.05:
			var perfecto := pot > 0.95
			largo = maxf(12.0, alcance * pot * (1.1 if perfecto else 1.0))
			camino = _golpe(c, te, c.yaw, largo, sitio)
			_prepara(c)
			c.avisar("¡PERFECTO!  %d m" % int(largo) if perfecto else "%s · %d m" % [palo(), int(largo)], 1.4)
			evento = {"a": camino[camino.size() - 1], "yaw": c.yaw, "l": largo, "de": c.pos}
			return
		pot = 0.0
	if not gas:
		_suelto = false
	if not cargando:
		pot = 0.0
		c.gas = 0.0
	c.rpm = lerpf(c.rpm, 0.2 + 0.8 * pot if c.motor_on else 0.0, minf(1.0, dt * 8.0))
	c.freno = 0.0
	_quieto(c, te.altura(c.pos.x, c.pos.z, c.pos.y))
	_t_camino -= dt
	if _t_camino <= 0.0 and ensena:
		_t_camino = 0.066
		largo = maxf(12.0, alcance * (pot if cargando else 1.0))
		camino = _golpe(c, te, c.yaw, largo, sitio)
		largo = Vector2(camino[-1].x - camino[0].x, camino[-1].z - camino[0].z).length()


func _prepara(c: CocheSim) -> void:
	fase = "golpe"
	t = 0.0
	golpes += 1
	var d := Vector2(camino[-1].x - camino[0].x, camino[-1].z - camino[0].z).length()
	dura = clampf(0.85 + 0.0036 * d, 0.95, 4.0)
	sube_mira = 0.45
	bola = camino[0]
	_fin = camino[camino.size() - 1]
	c.gas = 0.0


## El palo baja, le da y sigue
func _pegar(c: CocheSim, _dt: float) -> void:
	_quieto(c, c.pos.y)
	var a0 := 0.12 + 0.88 * ultima
	if t < 0.13:
		atras = a0 * (1.0 - smoothstep(0.0, 0.13, t))
	else:
		if bola_puesta:
			c._son(2600.0, 0.02, 0.0)
			c._son(1500.0, 0.035, 0.012)
			c._son(420.0, 0.05, 0.02)
		atras = 0.0
		bola_puesta = false
		fase = "vuelo"
		t = 0.0


func _vuelo(c: CocheSim, _dt: float) -> void:
	_quieto(c, c.pos.y)
	sigue = smoothstep(0.0, 0.34, t)
	mira = smoothstep(0.08, 0.6, t)
	var u := clampf(t / dura, 0.0, 1.0)
	bola = en_camino(u)
	sube_mira = clampf((bola.y - c.pos.y - 2.0) / maxf(6.0, Vector2(bola.x - c.pos.x, bola.z - c.pos.z).length()), -0.2, 0.9)
	if u >= 1.0:
		# ha tocado el suelo: el carrito, ya
		fase = "carro"
		en_carro = true
		puf = true
		t = 0.0
		c._son(150.0, 0.08, 0.0)
		c._son(660.0, 0.06, 0.05)
		c._son(880.0, 0.08, 0.11)
		_de = c.pos
		var d := _fin - c.pos
		var y := atan2(d.x, d.z)
		c.yaw = y
		_a = _fin - Basis(Vector3.UP, y) * (G.BOLA * G.E)
		dura = clampf(Vector2(_a.x - _de.x, _a.z - _de.z).length() / 165.0, 0.55, 3.2) + 0.15
		_yv = 0.0


func en_camino(u: float) -> Vector3:
	var x := u * (camino.size() - 1)
	var i := clampi(int(x), 0, maxi(0, camino.size() - 2))
	return camino[i].lerp(camino[mini(i + 1, camino.size() - 1)], x - i) if camino.size() > 0 else bola


## El carrito va solo, en línea recta y a lo loco, hasta la bola
func _ir(c: CocheSim, dt: float, te: Terreno) -> void:
	en_carro = true
	var u := clampf(t / dura, 0.0, 1.0)
	var s := u * u * (3.0 - 2.0 * u)
	var p := _de.lerp(_a, s)
	var v := (p - c.pos) / maxf(dt, 0.001)
	v.y = 0.0
	c.vel = v
	var h := te.altura(p.x, p.z, c.pos.y)
	# en los huecos no cae a plomo: pasa volando
	_yv = maxf(-90.0, _yv - 70.0 * dt)
	var y := c.pos.y + _yv * dt
	if y <= h:
		_yv = maxf(0.0, (h - c.pos.y) / maxf(dt, 0.001)) if h > c.pos.y else 0.0
		_yv = minf(_yv, 25.0)
		y = h
	c.pos = Vector3(p.x, y, p.z)
	c.vf = Vector2(v.x, v.z).length()
	c.gas = 1.0
	c.freno = 0.0
	c.rpm = 1.0
	c.marcha = int(c.st["marchas"])
	c.patina = u < 0.15
	var f := Vector3(sin(c.yaw), 0, cos(c.yaw))
	var l := Vector3(f.z, 0, -f.x)
	var nrm := (Vector3.UP - f * clampf((te.altura(p.x + f.x * 2.0, p.z + f.z * 2.0, y) - h) / 2.0, -0.8, 0.8) - l * clampf((te.altura(p.x + l.x * 1.5, p.z + l.z * 1.5, y) - h) / 1.5, -0.6, 0.6)).normalized()
	c.normal_suelo = c.normal_suelo.lerp(nrm, minf(1.0, dt * 14.0)).normalized()
	c.lat_acel = 0.0
	c._orientar()
	if u >= 1.0:
		reinicia()
		puf = true
		desvio = 0.0
		_suelto = false
		c.patina = false
		c.vel = Vector3.ZERO
		c._son(520.0, 0.05, 0.0)


# ------------------------------------------------------------------ copia de los demás (online): solo dibujo

func desde_red(d: Dictionary, te: Terreno) -> void:
	var a: Vector3 = d["a"]
	var de: Vector3 = d["de"]
	var y: float = d["yaw"]
	var p0 := de + Basis(Vector3.UP, y) * (G.BOLA * G.E)
	var l := Vector2(a.x - p0.x, a.z - p0.z).length()
	camino = PackedVector3Array()
	for i in 25:
		var u := i / 24.0
		var p := p0.lerp(a, u)
		p.y += 4.0 * maxf(2.0, l * 0.17) * u * (1.0 - u)
		camino.push_back(p)
	ultima = 1.0
	fase = "golpe"
	t = 0.0
	dura = clampf(0.85 + 0.0036 * l, 0.95, 4.0)
	bola = p0
	bola_puesta = true


func paso_remoto(c: CocheSim, dt: float) -> void:
	t += dt
	var antes := en_carro
	var v := Vector2(c.vel.x, c.vel.z).length()
	match fase:
		"golpe":
			en_carro = false
			atras = 1.0 - smoothstep(0.0, 0.13, t)
			if t > 0.13:
				fase = "vuelo"
				t = 0.0
				bola_puesta = false
		"vuelo":
			en_carro = false
			sigue = smoothstep(0.0, 0.34, t)
			mira = smoothstep(0.08, 0.6, t)
			bola = en_camino(clampf(t / dura, 0.0, 1.0))
			if t >= dura:
				fase = "carro"
				t = 0.0
		_:
			en_carro = v > 5.0 or (fase == "carro" and t < 0.5)
			if not en_carro:
				fase = "apunta"
				sigue = 0.0
				mira = 0.0
				bola_puesta = true
				atras = 0.35 + 0.35 * sin(t * 3.0)
	if antes != en_carro:
		puf = true
