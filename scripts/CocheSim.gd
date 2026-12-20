class_name CocheSim
extends RefCounted
## Física arcade de un coche, sin motor de físicas (100 a la vez).
## Fuerza = potencia / velocidad, limitada por el agarre; frenan el aire, la rodadura y la arena.
## El modelo mira hacia +Z. lat = eje +X local del coche (su izquierda).

const G := 9.8
const TAM_RED := 15

var id := 0
var nombre := ""
var es_jugador := false
var jugador := -1
var color := Color.WHITE
var cfg := {}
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
var avance := 0.0
var avance_salida := 0.0
var lateral := 0.0
var ruta_idx := -1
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
var patina := false
var levantado := 0.0
var vueltas_dadas := 0

# combustible
var combustible := 6.0
var garrafas: Array = []
var motor_on := true
var pide_motor := false
var repostar := false
var repostando := false
var fuente: Dictionary = {}
var rival := -1

# ruedas, motor y armas
var desgaste := 0.0
var pinchado := false
var repuestos := 0
var cambiando_t := 0.0
var pide_ruedas := false
var rotura_t := -1.0          # segundos hasta que se rompe el motor trucado (-1 = no se rompe)
var roto := false
var roto_en_carrera := false
var arma := ""
var municion := 0
var disparar := false
var lento_t := 0.0
# daños: cada rueda por separado (0 sana .. 1 reventada; orden: del. izq, del. der, tras. izq, tras. der),
# fuga del depósito (L/s) y temperatura del motor (0,45 al salir · >1 se calienta · 1,18 sostenido lo funde)
var ruedas_dano: Array = [0.0, 0.0, 0.0, 0.0]
var fuga := 0.0
var fuga_t := 0.0             # la fuga dura unos segundos y se tapona sola
var temp := 0.45
var calor_ext := 1.0
var _caliente_t := 0.0
var _planas_antes := 0

# online
var remoto := false
var net_pos := Vector3.ZERO
var net_vel := Vector3.ZERO
var net_rot := Quaternion.IDENTITY
var net_ok := false

# IA
var ia_yaw := 0.0
var ia_t := 0.0
var ia_sentido := 1.0
var ia_nervio := 0.0
var ia_carril := 0.0


func configurar(c: Dictionary) -> void:
	cfg = c
	st = Datos.stats(c)
	combustible = float(st["deposito"])
	desgaste = float(c.get("desgaste", 0.0))
	ruedas_dano = [0.0, 0.0, 0.0, 0.0]
	fuga = 0.0
	fuga_t = 0.0
	temp = 0.45
	_caliente_t = 0.0
	pinchado = desgaste >= 1.0
	_planas_antes = planas()
	repuestos = int(c.get("repuestos", 0))
	roto = bool(c.get("roto", false))
	arma = str(c.get("arma", ""))
	municion = int(Datos.arma(arma).get("municion", 0)) if arma != "" else 0


func adelante() -> Vector3:
	return Vector3(sin(yaw), 0.0, cos(yaw))


func izquierda() -> Vector3:
	return Vector3(cos(yaw), 0.0, -sin(yaw))


func atascado() -> bool:
	return atasco >= 1.0


func avisar(t: String, dur := 1.6) -> void:
	aviso = t
	aviso_t = dur


## Estado de una rueda (0..1): lo peor entre el desgaste general y su daño propio
func estado_rueda(i: int) -> float:
	return maxf(desgaste, float(ruedas_dano[i]))


func planas() -> int:
	var n := 0
	for i in 4:
		if estado_rueda(i) >= 1.0:
			n += 1
	return n


func grados() -> float:
	return 60.0 + temp * 55.0


## Golpe de un choque, un aterrizaje o un arma: puede dañar una rueda (la del lado del golpe)
## y/o agujerear el depósito. dir = hacia dónde está el golpe visto desde el coche.
func danar(fuerza: float, dir := Vector3.ZERO, deposito_k := 1.0) -> void:
	if fuerza <= 0.0 or remoto:
		return
	var i := randi() % 4
	if dir != Vector3.ZERO:
		var delante := dir.dot(adelante()) > 0.0
		var izq := dir.dot(izquierda()) > 0.0
		i = (0 if delante else 2) + (0 if izq else 1)
	if randf() < clampf(0.15 + fuerza * 0.3, 0.0, 0.9):
		ruedas_dano[i] = minf(1.0, float(ruedas_dano[i]) + fuerza * randf_range(0.25, 0.6))
	if randf() < clampf(fuerza * 0.16 * deposito_k, 0.0, 0.6):
		var antes := fuga
		fuga = minf(0.8, fuga + randf_range(0.12, 0.35) * (0.6 + fuerza * 0.5))
		fuga_t = maxf(fuga_t, randf_range(5.0, 9.0))
		if antes <= 0.0:
			avisar("¡FUGA EN EL DEPÓSITO!", 2.0)


func _temperatura(dt: float) -> void:
	var v := absf(vf)
	var calor := 0.0
	if motor_on:
		var carga := 0.25 + 0.75 * gas
		calor = (0.015 + 0.05 * carga) * (1.0 + float(cfg.get("truco", 0.0)) * 0.8 + maxf(0.0, float(st["mezcla"]) - 1.3) * 0.8) * calor_ext
		if roto_en_carrera:
			calor *= 1.3
	# los rivales levantan el pie si se les calienta
	if jugador < 0 and temp > 1.0:
		gas = minf(gas, 0.4)
	var aire := 0.03 + minf(v, 40.0) * 0.0033
	if not motor_on:
		aire += 0.05
	var antes := temp
	temp = clampf(temp + (calor - (temp - 0.3) * aire) * dt, 0.2, 1.3)
	if antes < 1.0 and temp >= 1.0 and not remoto:
		avisar("¡MOTOR CALIENTE!  afloja o apágalo", 2.0)
	if temp > 1.22 and motor_on:
		_caliente_t += dt
		if _caliente_t > 5.0 and not roto_en_carrera:
			romper_motor()
			avisar("¡MOTOR FUNDIDO!  rinde un 30 % menos", 3.0)
	else:
		_caliente_t = maxf(0.0, _caliente_t - dt)


func kmh() -> float:
	return absf(vf) * 3.6


func litros_totales() -> float:
	var t := combustible
	for l in garrafas:
		t += float(l)
	return t


## Masa real ahora mismo: coche + gasolina (0,75 kg/L), descontando repuestos usados
func masa_kg() -> float:
	var usados := int(cfg.get("repuestos", 0)) - repuestos
	return float(st["masa_kg"]) - usados * float(st["peso_rueda"]) + 0.75 * litros_totales()


func potencia_w() -> float:
	var hp: float = st["hp"]
	if roto_en_carrera:
		hp = hp / (1.0 + float(cfg.get("truco", 0.0))) * 0.7
	return hp * 745.7 * 0.85 * (1.0 - clampf((temp - 1.0) * 2.0, 0.0, 0.35))


# ------------------------------------------------------------------ combustible, ruedas, motor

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
	if fuga > 0.0 and not remoto:
		combustible = maxf(0.0, combustible - fuga * dt)
		fuga_t -= dt
		if fuga_t <= 0.0:
			fuga = 0.0
	if motor_on:
		combustible -= (0.012 + float(st["consumo"]) * gas) * sqrt(masa_kg() / 1000.0) * dt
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


func _ruedas(dt: float, rug: float) -> void:
	if pide_ruedas:
		pide_ruedas = false
		if cambiando_t > 0.0:
			pass
		elif jugador >= 0 and int(cfg.get("niv", {}).get("gato", 0)) <= 0:
			avisar("Sin GATO no se cambian ruedas (garaje › RUEDAS)", 1.6)
		elif jugador >= 0 and motor_on:
			avisar("Apaga el MOTOR para cambiar la rueda", 1.4)
		elif repuestos <= 0:
			avisar("No llevas ruedas de repuesto", 1.2)
		else:
			cambiando_t = 4.0
			avisar("Cambiando ruedas…", 4.0)
	if cambiando_t > 0.0:
		cambiando_t -= dt
		if cambiando_t <= 0.0:
			repuestos -= 1
			# el repuesto va a la rueda más rota; si ninguna está tocada, renueva el desgaste como antes
			var peor := 0
			for k in 4:
				if float(ruedas_dano[k]) > float(ruedas_dano[peor]):
					peor = k
			if float(ruedas_dano[peor]) > 0.35:
				ruedas_dano[peor] = 0.0
				avisar("¡Rueda cambiada!", 1.0)
			else:
				desgaste = 0.0
				avisar("¡Ruedas nuevas!", 1.0)
			pinchado = planas() > 0
			_planas_antes = planas()
		return
	var v := absf(vf)
	if v < 0.5 or not en_suelo:
		return
	var exceso := 4.0 if v > float(st["vel_rueda"]) else 1.0
	desgaste += dt * v * 0.00004 * float(st["desgaste_k"]) * exceso * (1.0 + rug * 0.6 + (2.0 if patina else 0.0) + absf(lat_acel) / 20.0)
	desgaste = minf(desgaste, 1.0)
	if v > float(st["vel_rueda"]) * 1.12 and randf() < 0.15 * dt:
		ruedas_dano[randi() % 4] = 1.0
	var n := planas()
	pinchado = n > 0
	if n > _planas_antes:
		golpe = 0.6
		avisar("¡PINCHAZO!  pulsa RUEDAS" if repuestos > 0 else "¡PINCHAZO! y sin repuesto…", 2.5)
	_planas_antes = n


func romper_motor() -> void:
	if roto_en_carrera:
		return
	roto_en_carrera = true
	roto = true
	golpe = 0.8
	avisar("¡MOTOR ROTO!  rinde un 30 % menos", 3.0)


# ------------------------------------------------------------------ paso

func paso(dt: float, t: Terreno, viento: Vector2, mult_agarre: float) -> void:
	if aviso_t > 0.0:
		aviso_t -= dt
		if aviso_t <= 0.0:
			aviso = ""
	golpe = move_toward(golpe, 0.0, dt * 2.0)
	lento_t = maxf(0.0, lento_t - dt)
	_temperatura(dt)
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
	var m4 := t.muestra(pos.x, pos.z)
	var h := m4.x
	var s := m4.y
	var mu_suelo := m4.z * mult_agarre
	en_arena = s
	_ruedas(dt, m4.w)
	var h_del := t.altura(pos.x + fwd.x, pos.z + fwd.z)
	var h_lat := t.altura(pos.x + lat.x, pos.z + lat.z)
	var nrm := (Vector3(0, 1, 0) - fwd * (h_del - h) - lat * (h_lat - h)).normalized()
	normal_suelo = normal_suelo.lerp(nrm, minf(1.0, dt * 8.0)).normalized()

	vf = vel.x * fwd.x + vel.z * fwd.z
	var vl := vel.x * lat.x + vel.z * lat.z
	var v := absf(vf)
	var masa := masa_kg()
	var nm: int = st["marchas"]
	var top_caja: float = st["top_caja"]
	var frac := v / maxf(top_caja, 0.1) * nm
	marcha = clampi(int(frac) + 1, 1, nm)

	# agarre
	var grip := lerpf(float(st["grip_duro"]), float(st["grip_arena"]), s) * mu_suelo
	grip *= 1.0 - 0.3 * desgaste * desgaste
	if pinchado:
		grip *= 1.0 - 0.15 * planas()
	var carga := float(st["carga"]) * v * v / 900.0
	var g := gas if (motor_on and cambiando_t <= 0.0) else 0.0
	var f_trac := grip * masa * G * (0.55 + 0.03 * float(st["embrague"]) + carga)
	var f_mot := potencia_w() / maxf(v, 2.5)
	var acc := 0.0
	patina = false
	if g > 0.05:
		if vf < -0.3:
			acc += 6.0 * g
		else:
			var f := minf(f_mot, f_trac)
			patina = f_mot > f_trac * 1.05 and v < 25.0
			acc += f * g / masa
	if freno > 0.05 or cambiando_t > 0.0:
		var fr := 1.0 if cambiando_t > 0.0 else freno
		if vf > 0.3:
			acc -= 7.0 * fr * clampf(grip, 0.3, 1.3)
		elif motor_on and cambiando_t <= 0.0:
			acc -= minf(f_mot, f_trac) * 0.5 * fr / masa
	# pendiente
	var pend := h_del - h
	acc -= G * pend / sqrt(1.0 + pend * pend)
	vf += acc * dt
	# resistencias: aire, rodadura y arena blanda
	var res := (0.6 * float(st["cda"]) * v * v + masa * G * (0.015 + s * 0.22 * float(st["arena"]))) / masa
	var dec := res * dt
	if absf(vf) <= dec:
		vf = 0.0
	else:
		vf -= signf(vf) * dec
	var tope := top_caja
	if pinchado:
		tope *= 1.0 - 0.14 * planas()
	if lento_t > 0.0:
		tope = minf(tope, v * 0.98)
	if vf > tope:
		vf = move_toward(vf, tope, 4.0 * dt)
	if vf < -tope * 0.35 - 0.5:
		vf = -tope * 0.35 - 0.5

	# atascos en arena blanda
	var empujando := motor_on and (gas > 0.1 or freno > 0.1)
	var arena_k: float = st["arena"]
	if s > 0.5 and absf(vf) < 0.7 and empujando:
		atasco = minf(1.6, atasco + dt * s * arena_k * 1.4 * (1.0 - 0.15 * float(st["dif"])))
	elif absf(vf) > 1.5:
		atasco = maxf(0.0, atasco - dt)
	if atasco >= 1.0:
		vf = clampf(vf, -0.35, 0.35)
		var sentido := 1.0 if gas > 0.5 else (-1.0 if freno > 0.5 else 0.0)
		if sentido != 0.0 and sentido != ultimo_sentido:
			meneo += 0.3 + 0.1 * float(st["dif"])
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

	# dirección
	_fase_baile += dt * (1.3 + v * 0.35)
	var baile := float(st["baile"]) * (sin(_fase_baile * 2.1) * 0.6 + sin(_fase_baile * 5.3) * 0.4)
	if pinchado:
		baile += 0.35 * sin(_fase_baile * 1.3)
	# una rueda reventada tira hacia su lado
	var tiron := 0.0
	if pinchado:
		tiron = -0.2 * ((1 if estado_rueda(0) >= 1.0 else 0) + (1 if estado_rueda(2) >= 1.0 else 0)
			- (1 if estado_rueda(1) >= 1.0 else 0) - (1 if estado_rueda(3) >= 1.0 else 0))
	var giro_ef := clampf(giro + baile * 0.55 + tiron, -1.2, 1.2)
	var max_rate := 1.6 / (1.0 + v / 16.0)
	var sentido_mov := 1.0 if vf >= 0.0 else -1.0
	var objetivo := -giro_ef * max_rate * clampf(v / 2.0, 0.0, 1.0) * sentido_mov
	yaw_rate = lerpf(yaw_rate, objetivo, minf(1.0, float(st["giro_resp"]) * dt))
	if cambiando_t > 0.0:
		yaw_rate = 0.0
	yaw += yaw_rate * dt
	fwd = adelante()
	lat = izquierda()

	# agarre lateral
	var agarre := 1.5 + 3.0 * grip + 6.0 * carga
	vl *= exp(-agarre * (1.0 - 0.45 * s) * dt * 2.0)
	lat_acel = vf * yaw_rate

	# viento lateral
	var empuje := Vector3(viento.x, 0.0, viento.y) * (0.03 * float(st["viento_k"]))
	var vh := fwd * vf + lat * vl + empuje * dt
	vel.x = vh.x
	vel.z = vh.z

	# vertical: sigue el suelo salvo que el suelo "caiga" más rápido que la gravedad (saltos)
	var nx := pos.x + vel.x * dt
	var nz := pos.z + vel.z * dt
	var h2 := t.altura(nx, nz)
	var vy_suelo := (h2 - h) / dt
	var vy_aire := vel.y - G * dt
	pos.x = nx
	pos.z = nz
	if vy_aire > vy_suelo + 1.2 and v > 4.0:
		en_suelo = false
		vel.y = vy_aire
		pos.y = h2 + 0.02
		giro_aire = lat * (0.25 + 0.04 * v / 10.0)
	else:
		vel.y = vy_suelo
		pos.y = h2
		# baches de la hamada
		if m4.w > 0.6 and v > 15.0 and randf() < m4.w * dt * v / 40.0:
			golpe = maxf(golpe, 0.25)

	# vuelcos por curva y por ladera
	var umbral: float = float(st["umbral_vuelco"]) + carga * 6.0
	var lado_pend := h_lat - h
	if absf(lat_acel) > umbral and v > 3.0:
		vuelco += signf(lat_acel) * (absf(lat_acel) - umbral) * dt * 0.9
		if aviso_t <= 0.0:
			avisar("¡A DOS RUEDAS!", 0.6)
	elif absf(lado_pend) > 0.6 + 0.12 * float(st["antivuelco"]):
		vuelco += signf(lado_pend) * dt * 0.7
	else:
		vuelco = move_toward(vuelco, 0.0, dt * 1.6)
	if absf(vuelco) > 1.0:
		volcar()
		return

	var dentro := clampf(frac - (marcha - 1), 0.0, 1.0)
	var rpm_obj := 0.95 if ((atascado() and empujando) or patina) else (0.25 + 0.75 * dentro * (1.0 if g > 0.05 or v > 0.5 else 0.3))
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
	var k := 0.10 * float(st["viento_k"])
	vel.x += viento.x * k * dt
	vel.z += viento.y * k * dt
	vel.y -= G * dt
	var v := Vector2(vel.x, vel.z).length()
	var arrastre := 0.6 * float(st["cda"]) * v * v / masa_kg()
	if v > 0.1:
		vel.x -= vel.x / v * arrastre * dt
		vel.z -= vel.z / v * arrastre * dt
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
	var aguante := 3.0 + float(st["susp"]) * 1.2 + float(st["bajos"]) * 1.0
	golpe = clampf(impacto / 9.0, 0.0, 1.0)
	if impacto > aguante:
		var dano := impacto - aguante
		var k := clampf(1.0 - dano * 0.12 / (1.0 + 0.4 * maxf(0.0, float(st["bajos"]))), 0.3, 1.0)
		vel.x *= k
		vel.z *= k
		avisar("¡CASTAÑAZO!", 1.0)
		desgaste += dano * 0.003
		danar(dano * 0.25, Vector3.ZERO, 0.3)
		if dano > 4.0 + float(st["susp"]) * 0.4 and randf() < 0.35 - float(st["antivuelco"]) * 0.05:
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


## Efectos de las armas
func recibir(efecto: String, extra := Vector3.ZERO) -> void:
	match efecto:
		"clavos":
			vel.x *= 0.65
			vel.z *= 0.65
			lento_t = 1.5
			var k := randi() % 4
			ruedas_dano[k] = minf(1.0, float(ruedas_dano[k]) + randf_range(0.35, 0.7))
			avisar("¡CLAVOS!", 1.0)
		"perfora":
			combustible = maxf(0.0, combustible - 1.5)
			fuga = minf(0.8, fuga + 0.4)
			fuga_t = maxf(fuga_t, 7.0)
			avisar("¡TE HAN AGUJEREADO EL DEPÓSITO!", 1.2)
		"mina":
			lanzar(Vector3(0, 9.0, 0) + extra, Vector3(randf_range(-3, 3), randf_range(-2, 2), randf_range(-3, 3)), "¡MINA!")
			danar(2.0)
		"bomba":
			lanzar(Vector3(0, 7.0, 0) + extra, Vector3(randf_range(-3, 3), randf_range(-2, 2), randf_range(-3, 3)), "¡BOMBA!")
			danar(1.6, -extra)


func transformacion() -> Transform3D:
	var o := pos - Vector3(0, hundido, 0)
	if volcado_t > 0.0:
		o += Vector3(0, 1.45, 0)
	return Transform3D(base, o)


# ------------------------------------------------------------------ red

func empaquetar(a: PackedFloat32Array) -> void:
	var q := base.get_rotation_quaternion()
	var flags := (1 if volcado_t > 0.0 else 0) | (2 if motor_on else 0) | (4 if en_suelo else 0) | (8 if repostando else 0) \
		| (16 if pinchado else 0) | (32 if cambiando_t > 0.0 else 0) | (64 if roto_en_carrera else 0) | (128 if fuga > 0.0 else 0)
	for k in 4:
		if estado_rueda(k) >= 1.0:
			flags |= 256 << k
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
	pinchado = (f & 16) != 0
	cambiando_t = 1.0 if f & 32 else 0.0
	roto_en_carrera = (f & 64) != 0
	fuga = 0.2 if (f & 128) != 0 else 0.0
	for k in 4:
		ruedas_dano[k] = 1.0 if (f & (256 << k)) != 0 else 0.0
	giro = a[i + 12]
	hundido = a[i + 13]
	combustible = a[i + 14]
	if not net_ok or pos.distance_to(net_pos) > 25.0:
		pos = net_pos
		base = Basis(net_rot)
	net_ok = true


## Coche remoto: extrapola con su velocidad y se corrige hacia el último dato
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
