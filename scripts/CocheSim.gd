class_name CocheSim
extends RefCounted
## Física arcade de un coche, sin motor de físicas: barata para mover 100 a la vez.
## El modelo mira hacia +Z. lat = eje +X local del coche (su izquierda).

const G := 9.8

var id := 0
var nombre := ""
var es_jugador := false
var jugador := -1
var color := Color.WHITE
var mejoras := {}
var st := {}

var pos := Vector3.ZERO
var vel := Vector3.ZERO
var yaw := 0.0
var yaw_rate := 0.0
var en_suelo := true
var base := Basis()
var normal_suelo := Vector3.UP
var giro_aire := Vector3.ZERO
var vuelco := 0.0
var volcado_t := 0.0
var atasco := 0.0
var meneo := 0.0
var ultimo_sentido := 0.0
var hundido := 0.0
var marcha := 1
var rpm := 0.25
var vf := 0.0
var progreso := 0.0
var puesto := 100
var gas := 0.0
var freno := 0.0
var giro := 0.0
var _fase_baile := 0.0
var aviso := ""
var aviso_t := 0.0
var en_arena := 0.0
var lat_acel := 0.0
var golpe := 0.0
var levantado := 0.0     # tiempo en el aire por viento/remolino/rayo
var vueltas_dadas := 0   # volcadas en esta carrera

# combustible
var combustible := 6.0
var garrafas: Array = []    # litros que quedan en cada garrafa
var motor_on := true
var pide_motor := false     # pulsación del botón MOTOR (flanco)
var repostar := false       # botón GARRAFA mantenido
var repostando := false
var fuente: Dictionary = {} # ranura o rival de donde salen las garrafas
var rival := -1

# online: si es remoto no se simula aquí, se sigue lo que llega por la red
var remoto := false
var net_pos := Vector3.ZERO
var net_vel := Vector3.ZERO
var net_rot := Quaternion.IDENTITY
var net_ok := false
const TAM_RED := 15

# IA
var ia_yaw := 0.0
var ia_t := 0.0
var ia_sentido := 1.0
var ia_nervio := 0.0


func configurar(mej: Dictionary) -> void:
	mejoras = mej
	st = Datos.stats(mej)
	combustible = float(st["deposito"])


func litros_totales() -> float:
	var t := combustible
	for l in garrafas:
		t += float(l)
	return t


## La gasolina (en el depósito y en garrafas) pesa: ~0,75 kg por litro
func lastre_gasolina() -> float:
	return 1.0 + 0.008 * litros_totales()


func _combustible(dt: float) -> void:
	repostando = false
	var cap: float = st["deposito"]
	if pide_motor:
		pide_motor = false
		if motor_on:
			motor_on = false
			avisar("Motor apagado", 0.9)
		elif combustible > 0.05:
			motor_on = true
			avisar("¡Brrrum!", 0.7)
		else:
			avisar("¡Sin gasolina! Mantén GARRAFA", 1.5)
	if motor_on:
		combustible -= (0.012 + float(st["consumo"]) * gas) * dt
		if combustible <= 0.0:
			combustible = 0.0
			motor_on = false
			avisar("¡SIN GASOLINA!  mantén GARRAFA", 2.5)
		elif repostar and aviso_t <= 0.0:
			avisar("Apaga el MOTOR para repostar", 0.8)
	elif repostar:
		if combustible >= cap - 0.01:
			if aviso_t <= 0.0:
				avisar("Depósito lleno · enciende el MOTOR", 0.8)
		else:
			var i := -1
			for k in garrafas.size():
				if float(garrafas[k]) > 0.0:
					i = k
					break
			if i < 0:
				if aviso_t <= 0.0:
					avisar("No te quedan garrafas", 0.8)
			else:
				var q := minf(minf(1.3 * dt, float(garrafas[i])), cap - combustible)
				garrafas[i] = float(garrafas[i]) - q
				combustible += q
				repostando = true
				if float(garrafas[i]) <= 0.01:
					garrafas.remove_at(i)
					avisar("Garrafa vacía", 0.8)


func adelante() -> Vector3:
	return Vector3(sin(yaw), 0.0, cos(yaw))


func izquierda() -> Vector3:
	return Vector3(cos(yaw), 0.0, -sin(yaw))


func atascado() -> bool:
	return atasco >= 1.0


func avisar(t: String, dur := 1.6) -> void:
	aviso = t
	aviso_t = dur


func kmh() -> float:
	return absf(vf) * 3.6


func paso(dt: float, t: Terreno, viento: Vector2, mult_agarre: float) -> void:
	if aviso_t > 0.0:
		aviso_t -= dt
		if aviso_t <= 0.0:
			aviso = ""
	golpe = move_toward(golpe, 0.0, dt * 2.0)

	_combustible(dt)
	if volcado_t > 0.0:
		_paso_volcado(dt, t)
		return
	if en_suelo:
		_paso_suelo(dt, t, viento, mult_agarre)
	else:
		_paso_aire(dt, t, viento)


func _paso_suelo(dt: float, t: Terreno, viento: Vector2, mult_agarre: float) -> void:
	var fwd := adelante()
	var lat := izquierda()
	var h := t.altura(pos.x, pos.z)
	var s := t.blandura(pos.x, pos.z)
	en_arena = s
	normal_suelo = normal_suelo.lerp(t.normal(pos.x, pos.z), minf(1.0, dt * 8.0)).normalized()

	vf = vel.x * fwd.x + vel.z * fwd.z
	var vl := vel.x * lat.x + vel.z * lat.z
	var top: float = st["top"]
	var nm: int = st["marchas"]
	var arena_k: float = st["arena"]

	# caja automática
	var frac := absf(vf) / maxf(top, 0.1) * nm
	marcha = clampi(int(frac) + 1, 1, nm)
	var mult_marcha := lerpf(1.0, 0.55, float(marcha - 1) / maxf(1.0, nm - 1.0))

	var acc := 0.0
	var top_ef := top * (1.0 - 0.45 * s * arena_k)
	var g := gas if motor_on else 0.0
	var acel_ef: float = float(st["acel"]) / lastre_gasolina()
	if g > 0.05:
		if vf < -0.3:
			acc += 5.0 * g
		elif vf < top_ef:
			acc += acel_ef * mult_marcha * g
	if freno > 0.05:
		if vf > 0.3:
			acc -= 6.0 * freno
		elif vf > -top_ef * 0.4 and motor_on:
			acc -= acel_ef * 0.6 * freno
	# pendiente
	var h_del := t.altura(pos.x + fwd.x, pos.z + fwd.z)
	var pend := h_del - h
	acc -= G * pend / sqrt(1.0 + pend * pend)
	vf += acc * dt
	# rodadura: la arena blanda frena muchísimo a las ruedas malas
	var roz := (0.3 + s * 1.7 * arena_k) * dt
	if absf(vf) <= roz:
		vf = 0.0
	else:
		vf -= signf(vf) * roz
	if vf > top_ef:
		vf = move_toward(vf, top_ef, 3.0 * dt)

	# atascos en arena blanda
	var empujando := motor_on and (gas > 0.1 or freno > 0.1)
	if s > 0.5 and absf(vf) < 0.7 and empujando:
		atasco = minf(1.6, atasco + dt * s * arena_k * 1.4 * (1.0 - 0.25 * float(st.get("dif", 0.0))))
	elif absf(vf) > 1.5:
		atasco = maxf(0.0, atasco - dt)
	if atasco >= 1.0:
		vf = clampf(vf, -0.35, 0.35)
		var sentido := 1.0 if gas > 0.5 else (-1.0 if freno > 0.5 else 0.0)
		if sentido != 0.0 and sentido != ultimo_sentido:
			meneo += 0.3 + 0.12 * float(st.get("dif", 0.0))
			ultimo_sentido = sentido
		meneo = maxf(0.0, meneo - dt * 0.12)
		if meneo >= 1.0:
			atasco = 0.0
			meneo = 0.0
			vf = 2.2 * (sentido if sentido != 0.0 else 1.0)
			avisar("¡FUERA!", 1.0)
		elif aviso_t <= 0.2:
			avisar("¡ATASCADO!  alterna GAS y FRENO", 0.5)
	hundido = lerpf(hundido, clampf(atasco, 0.0, 1.0) * 0.32 + s * 0.07, dt * 2.0)

	# dirección (baila con suspensión mala)
	_fase_baile += dt * (1.3 + absf(vf) * 0.35)
	var baile := float(st["baile"]) * (sin(_fase_baile * 2.1) * 0.6 + sin(_fase_baile * 5.3) * 0.4)
	var giro_ef := clampf(giro + baile * 0.55, -1.2, 1.2)
	var max_rate := 1.5 / (1.0 + absf(vf) / 8.0)
	var sentido_mov := 1.0 if vf >= 0.0 else -1.0
	var objetivo := -giro_ef * max_rate * clampf(absf(vf) / 2.0, 0.0, 1.0) * sentido_mov
	yaw_rate = lerpf(yaw_rate, objetivo, minf(1.0, float(st["giro_resp"]) * dt))
	yaw += yaw_rate * dt
	fwd = adelante()
	lat = izquierda()

	# agarre lateral
	vl *= exp(-float(st["agarre"]) * mult_agarre * (1.0 - 0.45 * s) * dt * 2.0)
	lat_acel = vf * yaw_rate

	# viento lateral
	var masa := float(st["masa"]) + 0.004 * litros_totales()
	var empuje := Vector3(viento.x, 0.0, viento.y) * (0.03 / masa)
	var vh := fwd * vf + lat * vl + empuje * dt
	vel.x = vh.x
	vel.z = vh.z

	# vertical: el coche sigue el suelo salvo que el suelo "caiga" más rápido que la gravedad
	var nx := pos.x + vel.x * dt
	var nz := pos.z + vel.z * dt
	var h2 := t.altura(nx, nz)
	var vy_suelo := (h2 - h) / dt
	var vy_aire := vel.y - G * dt
	pos.x = nx
	pos.z = nz
	if vy_aire > vy_suelo + 1.2 and absf(vf) > 4.0:
		en_suelo = false
		vel.y = vy_aire
		pos.y = h2 + 0.02
		giro_aire = lat * (0.25 + 0.04 * absf(vf) / 10.0)
	else:
		vel.y = vy_suelo
		pos.y = h2

	# vuelcos por curva y por ladera
	var umbral: float = st["umbral_vuelco"]
	var lado_pend := t.altura(pos.x + lat.x, pos.z + lat.z) - h2
	if absf(lat_acel) > umbral and absf(vf) > 3.0:
		vuelco += signf(lat_acel) * (absf(lat_acel) - umbral) * dt * 0.9
		if aviso_t <= 0.0:
			avisar("¡A DOS RUEDAS!", 0.6)
	elif absf(lado_pend) > 0.6 + 0.15 * float(st["antivuelco"]):
		vuelco += signf(lado_pend) * dt * 0.7
	else:
		vuelco = move_toward(vuelco, 0.0, dt * 1.6)
	if absf(vuelco) > 1.0:
		volcar()
		return

	# rpm para el sonido
	var dentro := clampf(frac - (marcha - 1), 0.0, 1.0)
	var rpm_obj := 0.95 if (atascado() and empujando) else (0.25 + 0.75 * dentro * (1.0 if g > 0.05 or absf(vf) > 0.5 else 0.3))
	rpm = lerpf(rpm, rpm_obj if motor_on else 0.0, dt * 6.0)
	_orientar()


func _orientar() -> void:
	var f := adelante()
	var up := normal_suelo
	var x := up.cross(f).normalized()
	var z := x.cross(up).normalized()
	var inclin := clampf(-lat_acel * 0.03, -0.14, 0.14) + vuelco * 0.9
	base = Basis(x, up, z) * Basis(Vector3(0, 0, 1), inclin)


func _paso_aire(dt: float, t: Terreno, viento: Vector2) -> void:
	var m: float = st["masa"]
	vel.x += viento.x * 0.10 / m * dt
	vel.z += viento.y * 0.10 / m * dt
	vel.y -= G * dt
	pos += vel * dt
	levantado = maxf(0.0, levantado - dt)
	var gl := giro_aire.length()
	if gl > 0.01:
		base = Basis(giro_aire / gl, gl * dt) * base
		base = base.orthonormalized()
	giro_aire *= exp(-0.25 * dt)
	var f := base.z
	if Vector2(f.x, f.z).length() > 0.1:
		yaw = atan2(f.x, f.z)
	rpm = lerpf(rpm, (1.0 if gas > 0.1 else 0.3) if motor_on else 0.0, dt * 4.0)
	var h := t.altura(pos.x, pos.z)
	if pos.y <= h:
		pos.y = h
		_aterrizar(t, -vel.y)


func _aterrizar(t: Terreno, impacto: float) -> void:
	var n := t.normal(pos.x, pos.z)
	en_suelo = true
	giro_aire = Vector3.ZERO
	normal_suelo = n
	if base.y.dot(n) < 0.35:
		volcar()
		return
	var aguante := 3.0 + float(st["susp"]) * 1.6 + float(st.get("bajos", 0.0)) * 1.2
	golpe = clampf(impacto / 9.0, 0.0, 1.0)
	if impacto > aguante:
		var dano := impacto - aguante
		var k := clampf(1.0 - dano * 0.12 / (1.0 + 0.5 * float(st.get("bajos", 0.0))), 0.3, 1.0)
		vel.x *= k
		vel.z *= k
		avisar("¡CASTAÑAZO!", 1.0)
		if dano > 4.0 + float(st["susp"]) * 0.5 and randf() < 0.35 - float(st["antivuelco"]) * 0.08:
			volcar()
			return
	vel.y = 0.0
	var f := base.z
	if Vector2(f.x, f.z).length() > 0.1:
		yaw = atan2(f.x, f.z)
	vuelco = 0.0
	_orientar()


func volcar() -> void:
	if volcado_t > 0.0:
		return
	volcado_t = 2.8
	vueltas_dadas += 1
	en_suelo = true
	vel *= 0.4
	vel.y = 0.0
	vuelco = 0.0
	atasco = 0.0
	avisar("¡VOLCADO!", 2.6)


func _paso_volcado(dt: float, t: Terreno) -> void:
	volcado_t -= dt
	vel.x = move_toward(vel.x, 0.0, 6.0 * dt)
	vel.z = move_toward(vel.z, 0.0, 6.0 * dt)
	pos.x += vel.x * dt
	pos.z += vel.z * dt
	pos.y = t.altura(pos.x, pos.z)
	vf = 0.0
	rpm = lerpf(rpm, 0.1, dt * 3.0)
	var up := t.normal(pos.x, pos.z)
	var f := adelante()
	var x := up.cross(f).normalized()
	base = Basis(x, up, x.cross(up).normalized()) * Basis(Vector3(0, 0, 1), PI)
	if volcado_t <= 0.0:
		vel = Vector3.ZERO
		yaw_rate = 0.0
		normal_suelo = up
		_orientar()
		avisar("¡A seguir!", 0.8)


func lanzar(impulso: Vector3, giro_extra: Vector3, texto := "¡VUELAS!") -> void:
	if volcado_t > 0.0:
		return
	en_suelo = false
	vel += impulso
	giro_aire += giro_extra
	levantado = 2.0
	pos.y += 0.05
	avisar(texto, 1.4)


func transformacion() -> Transform3D:
	var o := pos - Vector3(0, hundido, 0)
	if volcado_t > 0.0:
		o += Vector3(0, 1.45, 0)
	return Transform3D(base, o)


# ------------------------------------------------------------------ red

func empaquetar(a: PackedFloat32Array) -> void:
	var q := base.get_rotation_quaternion()
	var flags := (1 if volcado_t > 0.0 else 0) | (2 if motor_on else 0) | (4 if en_suelo else 0) | (8 if repostando else 0)
	a.append_array([pos.x, pos.y, pos.z, vel.x, vel.y, vel.z, q.x, q.y, q.z, q.w, rpm, float(flags), giro, hundido, combustible])


func desempaquetar(a: PackedFloat32Array, i: int) -> void:
	net_pos = Vector3(a[i], a[i + 1], a[i + 2])
	net_vel = Vector3(a[i + 3], a[i + 4], a[i + 5])
	net_rot = Quaternion(a[i + 6], a[i + 7], a[i + 8], a[i + 9]).normalized()
	rpm = a[i + 10]
	var f := int(a[i + 11])
	volcado_t = 1.0 if f & 1 else 0.0
	motor_on = (f & 2) != 0
	en_suelo = (f & 4) != 0
	repostando = (f & 8) != 0
	giro = a[i + 12]
	hundido = a[i + 13]
	combustible = a[i + 14]
	if not net_ok or pos.distance_to(net_pos) > 25.0:
		pos = net_pos
		base = Basis(net_rot)
	net_ok = true


## Avanza un coche remoto: extrapola con su velocidad y se corrige hacia el último dato
func seguir_red(dt: float) -> void:
	if not net_ok:
		return
	net_pos += net_vel * dt
	pos += vel * dt
	pos = pos.lerp(net_pos, minf(1.0, dt * 8.0))
	vel = net_vel
	base = Basis(base.get_rotation_quaternion().slerp(net_rot, minf(1.0, dt * 10.0)))
	var f := base.z
	if Vector2(f.x, f.z).length() > 0.1:
		yaw = atan2(f.x, f.z)
	vf = vel.x * sin(yaw) + vel.z * cos(yaw)
