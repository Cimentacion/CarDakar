class_name CocheSim
extends RefCounted
## Física arcade de un coche, sin motor de físicas (100 a la vez).
## Fuerza = potencia / velocidad, limitada por el agarre; frenan el aire, la rodadura y la arena.
## El modelo mira hacia +Z. lat = eje +X local del coche (su izquierda).

const Roturas := preload("res://scripts/Roturas.gd")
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
var tramo_visto := -1
var t_vivo := 0.0
var dt_acum := 0.0
var cada_lod := 1
var _suelo := Vector4.ZERO
var _suelo_pos := Vector3(1e9, 0, 0)
var _suelo_tipo := 0
var _suelo_peso := 0.0          # cada cuántos pasos de física se simula (los rivales lejos, menos)
var en_rebufo := false
var luces_on := false
var vapor_t := 0.0          # parado soltando vapor (sobrepresión)
var nitro_cargas := 0       # cargas de nitro que quedan en esta carrera
var nitro_t := 0.0          # segundos de nitro activo
var enganchado = null        # coche al que vas enganchado con el gancho (CocheSim) o null
var gancho_t := 0.0          # segundos que quedan enganchado
var gancho_cd := 0.0         # espera hasta poder volver a lanzarlo
var barro := 0.0
var confuso_t := 0.0         # despistado (música, humo): da bandazos
var flota_t := 0.0           # segundos de globo que quedan en este salto
var aire_t := 0.0            # tiempo en el aire del salto actual (para el ataúd)            # 0..1 cuánto te está chupando el barro del pantano
var vuelo_t := 0.0          # segundos de vuelo que quedan en este salto (kit de avioneta)
var volando := false
var aterrizaje_largo := false   # el último aterrizaje venía de un salto largo (lo usa el ataúd)
var caldera_rota := false   # el vapor reventó al volcar (lo pinta Carrera)
var aviso_grieta := false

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

# piezas arrancadas en esta carrera (la configuración guardada no se toca: cfg pasa a ser una copia)
var ruedas_fuera: Array = [false, false, false, false]
var rotas: Array = []
var cola_rotas: Array = []    # recién rotas: las recoge Carrera para pintarlas ("rueda0"… o el id de la pieza)
var trastos: Array = []       # los tres trastos que pueden salir volando
var _vida := {}
var _cfg_copia := false
var _rotura_ms := 0

# cacharros de casa (botón CACHARRO)
var cacharro := ""
var cach_usos := 0            # usos que quedan (-1 = sin límite)
var cach_cd := 0.0            # espera hasta poder volver a usarlo
var cach_t := 0.0             # segundos de empujón que quedan (váter, extintor)
var cach_fuerza := 0.0        # m/s² del empujón
var usa_cacharro := false     # ha pulsado el botón (se consume en el siguiente paso)
var suelta := ""              # lo que hay que soltar en la pista: lo recoge Carrera y lo crea Armas
var presion := 0.0            # olla exprés, 0..1
var pito_t := 0.0             # segundos pitando al máximo
var bate := 0.0               # batidora, 0..1
var apagon_t := 0.0           # motor apagado por un microondas
var tapado := ""              # lo que llevas pegado en el parabrisas ("tostada", "bragas", "calzoncillos", "camiseta")
var tapado_t := 0.0
var resbala_t := 0.0          # recién pasado por un charco (no resbala otra vez seguida)
var surf_t := 0.0             # tablas de planchar: segundos de deslizamiento que quedan
var resta := 99.0             # segundos que quedan de carrera (lo pone Carrera)
var alarma := false
var suave := false            # el próximo aterrizaje no duele (salto de la olla)
var inmune_ms := 0            # hasta cuándo no le hacen nada los cacharros de los rivales (ticks)
var chupando := false         # aspirador de gasolina enganchado a otro
var sonidos: Array = []       # [frecuencia, duración, retraso] para Audio (solo coches de este aparato)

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
var golpe_visto := 0.0
var golpe_dir := Vector3.ZERO      # por dónde le han dado (para las chispas)
var susp = null               # Suspension.gd de los rivales que se ven de cerca (solo dibujo)
var cuelga := 0.0             # lo que cuelgan sus ruedas en el aire
var giro_rueda := 0.0
var ia_esquiva := 0.0         # radianes que se aparta de los coches de alrededor
var sale_t := 0.0             # los rivales no arrancan todos a la vez
# bulto del coche para los choques: una cápsula de radio `radio_c` y medio largo `semi` (la pone Carrera con las medidas del modelo)
var semi := 1.2
var trompo := 0.0             # giro de más por un golpe en una esquina (rad/s); no cuenta para volcar
var radio_c := 0.88


func configurar(c: Dictionary) -> void:
	cfg = c
	st = Datos.stats(c)
	combustible = float(st["deposito"])
	desgaste = float(c.get("desgaste", 0.0))
	ruedas_dano = [0.0, 0.0, 0.0, 0.0]
	ruedas_fuera = [false, false, false, false]
	rotas = []
	cola_rotas = []
	_vida = {}
	_cfg_copia = false
	trastos = Roturas.trastos(c) if es_jugador else []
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
	nitro_cargas = int(st.get("nitro_cargas", 0))
	nitro_t = 0.0
	vuelo_t = float(st.get("vuelo", 0.0))
	cacharro = str(st.get("cacharro", ""))
	cach_usos = int((Datos.nivel_def(cacharro).get("cacharro", {}) as Dictionary).get("usos", 0)) if cacharro != "" else 0
	cach_cd = 0.0
	cach_t = 0.0
	usa_cacharro = false
	suelta = ""
	presion = 0.0
	pito_t = 0.0
	bate = 0.0
	apagon_t = 0.0
	tapado = ""
	tapado_t = 0.0
	surf_t = 0.0
	resta = 99.0
	alarma = false


## Botón CACHARRO: olla, tostadora, batidora… Lo que afecta a tu coche se hace aquí; lo que se suelta en la
## pista se apunta en `suelta` y lo crea Armas (en online, el anfitrión)
func _cacharro(dt: float) -> void:
	cach_cd = maxf(0.0, cach_cd - dt)
	cach_t = maxf(0.0, cach_t - dt)
	resbala_t = maxf(0.0, resbala_t - dt)
	surf_t = maxf(0.0, surf_t - dt)
	tapado_t = maxf(0.0, tapado_t - dt)
	if apagon_t > 0.0:
		apagon_t -= dt
		motor_on = false
		if apagon_t <= 0.0 and combustible > 0.05:
			motor_on = true
			avisar("¡Vuelve la luz!", 0.8)
	# despertador: los últimos 12 segundos
	if bool(st.get("despierta", false)) and resta < 12.0 and not alarma:
		alarma = true
		avisar("¡RIIIIIING!  ¡A TODO GAS!", 2.0)
		for k in 8:
			_son(1480.0 if k % 2 == 0 else 1180.0, 0.09, k * 0.11)
	var usa := usa_cacharro
	usa_cacharro = false
	if cacharro == "":
		return
	var de_pie := volcado_t <= 0.0
	match cacharro:
		"olla":
			if motor_on and gas > 0.5:
				presion = minf(1.0, presion + dt / 7.0)
			if presion >= 1.0:
				if pito_t <= 0.0 or int(pito_t * 4.0) != int((pito_t + dt) * 4.0):
					_son(1900.0 + pito_t * 400.0, 0.14, 0.0)
				pito_t += dt
				if es_jugador and aviso_t <= 0.2:
					avisar("¡LA OLLA PITA!  ¡SUÉLTALA YA!", 0.4)
				if pito_t > 3.0 and de_pie:
					presion = 0.0
					pito_t = 0.0
					temp = minf(1.25, temp + 0.2)
					lanzar(Vector3(randf_range(-7, 7), 13.0, randf_range(-7, 7)), Vector3(randf_range(-3, 3), randf_range(-3, 3), randf_range(-3, 3)), "¡LA OLLA HA REVENTADO!")
					danar(0.8)
			if usa and de_pie:
				if presion < 0.2:
					avisar("Aún no tiene presión: acelera", 0.8)
				elif en_suelo:
					var f := adelante()
					lanzar(f * (4.0 + 10.0 * presion) + Vector3(0, 5.0 + 9.5 * presion, 0), Vector3.ZERO, "¡PSSSSHH!" if presion < 0.7 else "¡OLLA EXPRÉS A TOPE!")
					_son(700.0 + 900.0 * presion, 0.25, 0.0)
					suave = true
					presion = 0.0
					pito_t = 0.0
			return
		"batidora":
			bate = maxf(0.0, bate - dt * (0.32 + 0.2 * bate))
			if usa and motor_on:
				bate = minf(1.0, bate + 0.13)
				_son(200.0 + 500.0 * bate, 0.05, 0.0)
			if bate > 0.9:
				temp = minf(1.3, temp + dt * 0.07)
			return
	if not usa or not de_pie:
		return
	if cach_usos == 0:
		avisar("¡Ya no queda!", 0.8)
		return
	if cach_cd > 0.0:
		return
	var d: Dictionary = Datos.nivel_def(cacharro).get("cacharro", {})
	cach_cd = float(d.get("espera", 3.0))
	if cach_usos > 0:
		cach_usos -= 1
	suelta = cacharro
	match cacharro:
		"tostadora":
			avisar("¡TOSTADAS VAN!", 0.9)
			_son(520.0, 0.06, 0.0)
			_son(1040.0, 0.1, 0.06)
		"microondas":
			avisar("¡DING!", 1.0)
			temp = minf(1.2, temp + 0.16)
			_son(2093.0, 0.5, 0.0)
		"roomba":
			avisar("¡A POR ÉL, BICHO!", 1.0)
			for k in 3:
				_son(660.0 + 220.0 * k, 0.08, k * 0.09)
		"vater":
			avisar("¡TIRO DE LA CADENA!", 1.0)
			cach_t = 1.5
			cach_fuerza = 10.0
			for k in 7:
				_son(520.0 - k * 55.0, 0.08, k * 0.08)
		"tendedero":
			avisar("¡COLADA VA!", 0.9)
			_son(900.0, 0.05, 0.0)
			_son(1200.0, 0.05, 0.07)
		"piano":
			avisar("¡PIANO VA!", 1.2)
			for k in 6:
				_son([262.0, 311.0, 392.0, 233.0, 370.0, 175.0][k], 0.12, k * 0.1)
		"extintor":
			avisar("¡PFFFFSSS!", 1.0)
			cach_t = 2.0
			cach_fuerza = 8.0
			temp = minf(temp, 0.5)
			_caliente_t = 0.0


## Botón NITRO: 3 segundos de +20-30 % (según la botella)
func usar_nitro() -> void:
	if nitro_cargas <= 0 or nitro_t > 0.0 or volcado_t > 0.0 or not motor_on:
		return
	nitro_cargas -= 1
	nitro_t = 3.0
	avisar("¡NITRO!", 1.0)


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
	fuerza *= float(st.get("blindaje", 1.0))
	if not bool(st.get("sin_ruedas", false)) and randf() < clampf(0.15 + fuerza * 0.3, 0.0, 0.9):
		ruedas_dano[i] = minf(1.0, float(ruedas_dano[i]) + fuerza * randf_range(0.25, 0.6))
	if randf() < clampf(fuerza * 0.16 * deposito_k * float(st.get("fuga_k", 1.0)), 0.0, 0.6):
		var antes := fuga
		fuga = minf(0.8, fuga + randf_range(0.12, 0.35) * (0.6 + fuerza * 0.5))
		fuga_t = maxf(fuga_t, randf_range(5.0, 9.0))
		if antes <= 0.0:
			avisar("¡FUGA EN EL DEPÓSITO!", 2.0)
	if es_jugador:
		_desmontar(fuerza, dir, i)


## Un golpe afloja lo que tenga por ese lado; cuando no aguanta más, sale volando
func _desmontar(fuerza: float, dir: Vector3, i: int) -> void:
	if fuerza < 0.12 or Time.get_ticks_msec() - _rotura_ms < 700:
		return
	if dir != Vector3.ZERO and float(ruedas_dano[i]) >= 1.0 and not ruedas_fuera[i] and not bool(st.get("sin_ruedas", false)) \
			and planas() < 4 and ruedas_fuera.count(true) < 2 and randf() < 0.15 + fuerza * 0.3:
		ruedas_fuera[i] = true
		cola_rotas.append("rueda%d" % i)
		_rotura_ms = Time.get_ticks_msec()
		avisar("¡SE TE HA IDO UNA RUEDA!", 2.2)
		return
	var zona := "alto"
	if dir != Vector3.ZERO:
		var d := dir.dot(adelante())
		zona = "del" if d > 0.6 else ("tra" if d < -0.6 else "lat")
	var hay: Array = []
	var frente: Array = []
	for id in Roturas.chapa(cfg) + trastos.filter(func(x): return not rotas.has(x)):
		if Roturas.zonas(id).has(zona):
			hay.append(id)
			if zona == "del" and Roturas.DELANTE.has(id):
				frente.append(id)
	if not frente.is_empty():
		hay = frente          # la pala o la defensa se lleva el golpe antes que la chapa
	if hay.is_empty():
		return
	var id2: String = hay[randi() % hay.size()]
	_vida[id2] = float(_vida.get(id2, 0.0)) + fuerza * randf_range(0.35, 0.8)
	if float(_vida[id2]) >= Roturas.aguante(id2):
		perder(id2)
		avisar(Roturas.texto(id2), 2.0)


func perder(id: String) -> void:
	if rotas.has(id):
		return
	if not _cfg_copia:
		cfg = cfg.duplicate(true)
		_cfg_copia = true
	Roturas.quitar(cfg, id)
	st = Datos.stats(cfg)
	if cacharro == id:
		cacharro = ""
		cach_usos = 0
	rotas.append(id)
	cola_rotas.append(id)
	_rotura_ms = Time.get_ticks_msec()


## Lo roto en 12 bits (4 ruedas, 5 de chapa y 3 trastos) para que los demás lo vean
func bits_rotas() -> int:
	var b := 0
	for k in 4:
		if ruedas_fuera[k]:
			b |= 1 << k
	for k in Roturas.CHAPA.size():
		if rotas.has(Roturas.CHAPA[k]):
			b |= 16 << k
	for k in trastos.size():
		if rotas.has(trastos[k]):
			b |= 512 << k
	return b


func poner_bits_rotas(b: int) -> void:
	for k in 4:
		var f := (b & (1 << k)) != 0
		if f and not ruedas_fuera[k]:
			cola_rotas.append("rueda%d" % k)
		ruedas_fuera[k] = f
	for k in Roturas.CHAPA.size():
		if (b & (16 << k)) != 0:
			perder(Roturas.CHAPA[k])
	for k in trastos.size():
		if (b & (512 << k)) != 0:
			perder(trastos[k])


func _temperatura(dt: float) -> void:
	var v := absf(vf)
	var calor := 0.0
	if motor_on:
		var carga := 0.25 + 0.75 * gas
		calor = (0.015 + 0.05 * carga) * (1.0 + float(cfg.get("truco", 0.0)) * 0.8 + maxf(0.0, float(st["mezcla"]) - 1.3) * 0.8) * calor_ext
		if roto_en_carrera:
			calor *= 1.3
		calor *= float(st.get("calor_k", 1.0))
	# los rivales levantan el pie si se les calienta
	if jugador < 0 and temp > 1.0:
		gas = minf(gas, 0.4)
	var aire := (0.11 + minf(v, 40.0) * 0.0025) * float(st.get("frio", 1.0))
	var es_vapor := str(st.get("energia", "")) == "vapor"
	if es_vapor:
		aire *= 0.45      # la caldera no se enfría: la presión no para de subir mientras aceleras
		if vapor_t > 0.0:
			vapor_t -= dt
			gas = 0.0
			temp = maxf(0.55, temp - dt * 0.15)
			calor = 0.0
		elif temp >= 1.22:
			vapor_t = 5.0
			avisar("¡SOBREPRESIÓN!  soltando vapor 5 s", 2.0)
	if not motor_on:
		aire += 0.05
	var antes := temp
	temp = clampf(temp + (calor - (temp - 0.3) * aire) * dt, 0.2, 1.3)
	if antes < 1.0 and temp >= 1.0 and not remoto:
		avisar("¡MOTOR CALIENTE!  afloja o apágalo", 2.0)
	if temp > 1.22 and motor_on and not es_vapor:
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
	var tirado := 280.0 if cacharro == "piano" and cach_usos == 0 else 0.0
	return float(st["masa_kg"]) - tirado - usados * float(st["peso_rueda"]) + float(st.get("kg_litro", 0.75)) * litros_totales()


func potencia_w() -> float:
	var hp: float = st["hp"]
	if roto_en_carrera:
		hp = hp / (1.0 + float(cfg.get("truco", 0.0))) * 0.7
	var salida := float(st.get("salida", 0.0)) if t_vivo < 4.0 else 0.0
	if nitro_t > 0.0:
		salida += float(st.get("nitro", 0.0))
	salida += bate * 0.45
	if alarma:
		salida += 0.6
	return hp * (1.0 + salida) * 745.7 * 0.85 * (1.0 - clampf((temp - 1.0) * 2.0, 0.0, 0.35))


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
		if str(st.get("energia", "")) != "vapor":
			combustible -= (0.012 + float(st["consumo"]) * gas) * sqrt(masa_kg() / 1000.0) * dt
		if luces_on:
			combustible -= float(st.get("luz_gasto", 0.0)) * dt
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
				var q := minf(minf(1.3 * float(st.get("repostar_k", 1.0)) * dt, float(garrafas[i])), cap - combustible)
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
			cambiando_t = 4.0 * float(st.get("cambio_k", 1.0))
			avisar("Cambiando ruedas…", 4.0)
	if cambiando_t > 0.0:
		cambiando_t -= dt
		if cambiando_t <= 0.0:
			repuestos -= 1
			# el repuesto va a la rueda más rota; si ninguna está tocada, renueva el desgaste como antes
			var peor := 0
			for k in 4:
				if float(ruedas_dano[k]) + (1.0 if ruedas_fuera[k] else 0.0) > float(ruedas_dano[peor]) + (1.0 if ruedas_fuera[peor] else 0.0):
					peor = k
			if float(ruedas_dano[peor]) > 0.35:
				ruedas_dano[peor] = 0.0
				ruedas_fuera[peor] = false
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
	nitro_t = maxf(0.0, nitro_t - dt)
	t_vivo += dt
	# ruedas que se reparan solas y gasolina "solar"
	var rg := float(st.get("regen", 0.0))
	if rg > 0.0:
		for k in 4:
			ruedas_dano[k] = maxf(0.0, float(ruedas_dano[k]) - rg * dt)
	var sol := float(st.get("solar", 0.0))
	if sol > 0.0 and motor_on:
		combustible = minf(float(st["deposito"]), combustible + sol * dt)
	# dinamo: a buena velocidad recupera un cuarto de lo que gasta el motor
	if bool(st.get("dinamo", false)) and motor_on:
		var vh := Vector2(vel.x, vel.z).length()
		combustible = minf(float(st["deposito"]), combustible + float(st["consumo"]) * 0.25 * clampf(vh / maxf(10.0, float(st["top"])), 0.0, 1.0) * dt)
	confuso_t = maxf(0.0, confuso_t - dt)
	_cacharro(dt)
	# cabrestante: si te atascas, tira de ti
	if bool(st.get("cabrestante", false)) and atasco > 0.35:
		atasco = maxf(0.0, atasco - dt * 2.5)
		var fw := adelante()
		vel.x += fw.x * 6.0 * dt
		vel.z += fw.z * 6.0 * dt
		if aviso_t <= 0.0 and es_jugador:
			avisar("CABRESTANTE", 0.6)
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
	# el tipo de suelo cambia poco en un metro y medio: se reutiliza (la altura sí se mira siempre)
	var m4: Vector4
	if pos.distance_squared_to(_suelo_pos) < 2.25:
		m4 = Vector4(t.altura(pos.x, pos.z), _suelo.y, _suelo.z, _suelo.w)
	else:
		m4 = t.muestra(pos.x, pos.z)
		_suelo = m4
		_suelo_pos = pos
		_suelo_tipo = t.tramos.b_tipo
		_suelo_peso = t.tramos.b_peso
	var h := m4.x
	var s := m4.y
	var mu_suelo := m4.z * mult_agarre
	# pantano: el barro atrapa (las cadenas, orugas y ruedas de tractor se libran bastante)
	barro = 0.0
	if _suelo_tipo == Tramos.PANTANO and _suelo_peso > 0.0:
		barro = _suelo_peso * float(st.get("barro_k", 1.0))
		s = lerpf(s, 0.97, _suelo_peso)
	if bool(st.get("flota", false)):
		# aerodeslizador: el colchón de aire pasa por encima de la arena blanda y del agua
		s *= 0.25
		mu_suelo = maxf(mu_suelo, 0.95 * mult_agarre)
		barro *= 0.15
	en_arena = s
	_ruedas(dt, m4.w)
	# bordes (puente, grieta, pared): no cuentan como pendiente bajo las ruedas
	var h_del := h + clampf(t.altura(pos.x + fwd.x, pos.z + fwd.z) - h, -1.5, 1.5)
	var h_lat := h + clampf(t.altura(pos.x + lat.x, pos.z + lat.z) - h, -1.2, 1.2)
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
	# cuestas de arena blanda: sin caballos las ruedas escarban y no sube (dunas gigantes)
	var cuesta := h_del - h
	if cuesta > 0.2 and s > 0.3 and not bool(st.get("trepa", false)):
		var pw := potencia_w() / masa
		var req := 35.0 + 330.0 * (cuesta - 0.2)
		f_trac *= lerpf(1.0, clampf(pow(pw / req, 1.5), 0.12, 1.0), clampf((s - 0.3) / 0.4, 0.0, 1.0))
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
			acc -= 7.0 * fr * clampf(grip, 0.3, 1.3) * float(st.get("freno", 1.0))
		elif motor_on and cambiando_t <= 0.0:
			acc -= minf(f_mot, f_trac) * 0.5 * fr / masa
	# pendiente
	var pend := h_del - h
	# orugas trepadoras: los tacos se clavan y la cuesta casi no frena
	acc -= G * pend / sqrt(1.0 + pend * pend) * (float(st.get("pend_k", 1.0)) if pend > 0.0 else 1.0)
	# empujón del váter o de los extintores
	if cach_t > 0.0:
		acc += cach_fuerza
	# tablas de planchar: cuesta abajo por la arena se surfea
	if s > 0.25 and pend < -0.06 and v > 4.0 and bool(st.get("surf", false)):
		if surf_t <= 0.0:
			if aviso_t <= 0.0 and es_jugador:
				avisar("¡SURF!", 0.7)
			_son(740.0, 0.07, 0.0)
			_son(988.0, 0.1, 0.07)
		surf_t = 3.0
		acc += minf(6.0, G * -pend * 0.9)
	vf += acc * dt
	# resistencias: aire, rodadura y arena blanda
	var cda_ef := float(st["cda"]) * (1.0 - clampf(float(st.get("rebufo", 0.0)), 0.0, 0.7) if en_rebufo else 1.0)
	var res := (0.6 * cda_ef * v * v + masa * G * (0.015 + s * 0.22 * float(st["arena"]) * (1.0 + 1.4 * barro) * (0.15 if surf_t > 0.0 else 1.0))) / masa
	var dec := res * dt
	if absf(vf) <= dec:
		vf = 0.0
	else:
		vf -= signf(vf) * dec
	var tope := top_caja
	if nitro_t > 0.0:
		tope *= 1.0 + float(st.get("nitro", 0.0)) * 0.6
		if vf > top_caja * 0.97:
			vf += 3.0 * float(st.get("nitro", 0.0)) * dt * 10.0
	if alarma:
		tope *= 1.12
	if surf_t > 0.0:
		tope *= 1.15
	if cach_t > 0.0:
		tope *= 1.15
	tope *= 1.0 + 0.08 * bate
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
		atasco = minf(1.6, atasco + dt * s * arena_k * 1.4 * (1.0 - 0.15 * float(st["dif"])) * (1.0 + 2.2 * barro))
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
	# ancla de arena: frenando a fondo y girando, el coche pivota en seco
	if bool(st.get("ancla_giro", false)) and freno > 0.6 and absf(giro) > 0.3 and v > 4.0:
		objetivo *= 2.4
		vel.x *= 1.0 - 0.6 * dt
		vel.z *= 1.0 - 0.6 * dt
	yaw_rate = lerpf(yaw_rate, objetivo, minf(1.0, float(st["giro_resp"]) * dt))
	if cambiando_t > 0.0:
		yaw_rate = 0.0
	yaw += (yaw_rate + trompo) * dt
	trompo *= exp(-3.5 * dt)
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
	# pared (desfiladero, grieta, montaña): no se trepa, se rebota
	var paso := Vector2(vel.x, vel.z).length() * dt
	var tope_pared := maxf(1.6, paso * 4.0) if bool(st.get("trepa", false)) else (maxf(0.9, paso * 2.2) if float(st.get("pend_k", 1.0)) < 0.9 else maxf(0.45, paso * 1.3))
	if h2 - h > tope_pared or t.tramos.choca_barrera(pos.x, pos.z, nx, nz):
		_chocar_pared(t, nx, nz)
		nx = pos.x
		nz = pos.z
		h2 = h
	var vy_suelo := (h2 - h) / dt
	# velocidad vertical "de suspensión": la pendiente media bajo el coche, no el escalón de un fotograma
	# (así un bordillo de 10 cm no te lanza por los aires; las rampas de verdad sí)
	# (pendiente de detrás hacia delante bajo el coche, sin consultar más el terreno)
	var vy_pend := lerpf(vel.y, clampf(vy_suelo, -40.0, 40.0), minf(1.0, dt * 12.0))
	var vy_aire := vel.y - G * dt
	pos.x = nx
	pos.z = nz
	if vy_aire > vy_suelo + 2.0 and v > 4.0:
		en_suelo = false
		vel.y = vy_aire * (1.0 + float(st.get("salto", 0.0)) if vy_aire > 0.0 else 1.0)
		pos.y = h2 + 0.02
		giro_aire = lat * (0.25 + 0.04 * v / 10.0)
	else:
		vel.y = vy_pend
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
	elif absf(lado_pend) > 0.72 + 0.12 * float(st["antivuelco"]) and absf(lado_pend) < 1.15:
		vuelco += signf(lado_pend) * dt * 0.5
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
	# alas / hélice: planea (cae más despacio mientras baja)
	vel.y -= G * dt * (1.0 - (clampf(float(st.get("planeo", 0.0)), 0.0, 0.8) if vel.y < 0.0 else 0.0))
	aire_t += dt
	# globo: con el freno pisado flota unos segundos en el salto
	if flota_t > 0.0 and freno > 0.5 and volcado_t <= 0.0:
		flota_t -= dt
		vel.y = maxf(vel.y, -0.6)
	# kit de avioneta: con gas pisado vuela unos segundos por salto (sustentación + empuje de la hélice)
	volando = false
	var libre := bool(st.get("vuelo_libre", false)) and combustible > 0.0
	if (vuelo_t > 0.0 or libre) and gas > 0.1 and motor_on and volcado_t <= 0.0:
		volando = true
		vuelo_t -= dt
		if libre:
			# reactores: vuelo sin límite pero gastan 10 veces más
			combustible = maxf(0.0, combustible - float(st["consumo"]) * gas * 9.0 * dt)
		vel.y += G * dt * 1.12
		vel.y = minf(vel.y, 3.5)
		var fz := Vector3(base.z.x, 0.0, base.z.z).normalized()
		var vh := Vector2(vel.x, vel.z).length()
		if vh < float(st["top"]) * 1.05:
			vel.x += fz.x * 7.0 * dt
			vel.z += fz.z * 7.0 * dt
		# en vuelo el giro manda el morro como un avión
		var vn := Vector2(vel.x, vel.z).rotated(giro * 0.9 * dt)
		vel.x = vn.x
		vel.z = vn.y
	if cach_t > 0.0:
		var fe := Vector3(base.z.x, 0.0, base.z.z).normalized()
		vel.x += fe.x * cach_fuerza * 0.8 * dt
		vel.z += fe.z * cach_fuerza * 0.8 * dt
	var v := Vector2(vel.x, vel.z).length()
	var arrastre := 0.6 * float(st["cda"]) * v * v / masa_kg()
	if v > 0.1:
		vel.x -= vel.x / v * arrastre * dt
		vel.z -= vel.z / v * arrastre * dt
	pos += vel * dt
	if pos.y < t.altura(pos.x, pos.z) - 1.2:
		# se mete de lado en una pared (no ha llegado al otro lado de la grieta)
		pos.x -= vel.x * dt
		pos.z -= vel.z * dt
		_chocar_pared(t, pos.x + vel.x * dt, pos.z + vel.z * dt)
	levantado = maxf(0.0, levantado - dt)
	var gl := giro_aire.length()
	if gl > 0.01:
		base = Basis(giro_aire / gl, gl * dt) * base
		base = base.orthonormalized()
	giro_aire *= exp(-0.25 * dt)
	# cometa: en el aire se puede girar el coche
	var ag := float(st.get("aire_giro", 0.0))
	if ag > 0.0 and absf(giro) > 0.05:
		base = Basis(Vector3.UP, -giro * ag * 1.6 * dt) * base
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
	vuelo_t = float(st.get("vuelo", 0.0))
	volando = false
	flota_t = float(st.get("flota_globo", 0.0))
	aterrizaje_largo = aire_t > 0.7
	aire_t = 0.0
	normal_suelo = n
	if base.y.dot(n) < 0.35:
		volcar()
		return
	if suave:
		suave = false
		impacto *= 0.3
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


func _chocar_pared(t: Terreno, x: float, z: float) -> void:
	var gx := t.altura(x + 1.0, z) - t.altura(x - 1.0, z)
	var gz := t.altura(x, z + 1.0) - t.altura(x, z - 1.0)
	var n := Vector2(-gx, -gz)
	if t.tramos.normal_barrera != Vector2.ZERO:
		n = t.tramos.normal_barrera
		t.tramos.normal_barrera = Vector2.ZERO
	if n.length() < 0.001:
		n = Vector2(-vel.x, -vel.z)
	if n.length() < 0.001:
		return
	n = n.normalized()
	var v := Vector2(vel.x, vel.z)
	var vn := v.dot(n)
	if vn < 0.0:
		var goma := bool(st.get("rebota", false))
		v -= n * vn * (1.95 if goma else 1.35)
		var imp := -vn
		if goma and imp > 4.0:
			boing()
			v /= 0.85
		elif imp > 9.0:
			golpe = maxf(golpe, clampf(imp / 20.0, 0.3, 1.0))
			golpe_dir = Vector3(-n.x, 0.0, -n.y)
			danar((imp - 9.0) * 0.08, Vector3(-n.x, 0.0, -n.y), 0.25)
			if aviso_t <= 0.0:
				avisar("¡PARED!", 0.7)
		v *= 0.85
	vel.x = v.x
	vel.z = v.y


func volcar() -> void:
	if volcado_t > 0.0:
		return
	if str(st.get("energia", "")) == "vapor" and not caldera_rota and en_suelo:
		caldera_rota = true
		danar(2.5)
		vel *= 0.3
		lanzar(Vector3(randf_range(-4, 4), 17.0, randf_range(-4, 4)), Vector3(randf_range(-4, 4), randf_range(-3, 3), randf_range(-4, 4)), "¡LA CALDERA HA REVENTADO!")
		return
	if bool(st.get("eyectable", false)):
		# asiento eyectable: sales disparado con el coche y caes de pie
		vueltas_dadas += 1
		vuelco = 0.0
		atasco = 0.0
		vel *= 0.5
		lanzar(Vector3(0, 11.0, 0), Vector3.ZERO, "¡ASIENTO EYECTABLE!")
		return
	volcado_t = 2.8 * float(st.get("vuelco_k", 1.0))
	if es_jugador and not remoto:
		_desmontar(randf_range(0.8, 1.6) * float(st.get("blindaje", 1.0)), Vector3.ZERO, 0)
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
	if t.altura(pos.x + vel.x * dt, pos.z + vel.z * dt) > pos.y + 1.0:
		vel.x = 0.0
		vel.z = 0.0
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


## Apunta un pitido para Audio (solo suenan los coches de los jugadores de este aparato)
func _son(f: float, t: float, retraso: float) -> void:
	if jugador >= 0 and not remoto and sonidos.size() < 30:
		sonidos.append([f, t, retraso])


func boing() -> void:
	if aviso_t <= 0.4:
		avisar("¡BOING!", 0.7)
	_son(180.0, 0.05, 0.0)
	_son(260.0, 0.05, 0.05)
	_son(390.0, 0.07, 0.1)


## Efectos de las armas y de los cacharros
func recibir(efecto: String, extra := Vector3.ZERO) -> void:
	match efecto:
		"tostada":
			vel.x *= 0.75
			vel.z *= 0.75
			lento_t = 1.0
			yaw_rate += randf_range(-0.8, 0.8)
			confuso_t = maxf(confuso_t, 1.8)
			tapado = "tostada"
			tapado_t = 2.6
			avisar("¡TOSTADA EN TODA LA CARA!", 1.2)
		"ropa":
			vel.x *= 0.92
			vel.z *= 0.92
			confuso_t = maxf(confuso_t, 2.8)
			tapado = ["bragas", "calzoncillos", "camiseta"][int(extra.x) % 3]
			tapado_t = 3.2
			avisar({"bragas": "¡UNAS BRAGAS EN EL PARABRISAS!", "calzoncillos": "¡LOS CALZONCILLOS DEL ABUELO!", "camiseta": "¡NO VES NADA!"}[tapado], 1.4)
		"apagon":
			apagon_t = 2.5
			motor_on = false
			avisar("¡MICROONDAZO!  motor apagado", 1.6)
		"mordisco":
			vel.x *= 0.72
			vel.z *= 0.72
			lento_t = 1.0
			if not bool(st.get("sin_ruedas", false)):
				ruedas_dano[int(extra.x) % 4] = 1.0
			avisar("¡EL ROBOT TE HA MORDIDO UNA RUEDA!", 1.6)
		"charco":
			if resbala_t <= 0.0 and en_suelo and absf(vf) > 4.0:
				resbala_t = 2.0
				yaw_rate += 3.0 * (1.0 if randf() < 0.5 else -1.0)
				lento_t = 0.6
				confuso_t = maxf(confuso_t, 0.8)
				avisar("¡CHARCO DE VÁTER!", 1.0)
		"piano":
			lanzar(Vector3(0, 7.5, 0) + extra, Vector3(randf_range(-3, 3), randf_range(-2, 2), randf_range(-3, 3)), "¡PLOOONNNC!")
			danar(1.5)
			for k in 5:
				_son(randf_range(130.0, 700.0), 0.16, k * 0.04)
		"chupa":
			combustible = maxf(0.0, combustible - (0.1 if es_jugador else 0.3))
			if aviso_t <= 0.0:
				avisar("¡TE CHUPAN LA GASOLINA!", 0.8)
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
		"escopeta":
			vel.x *= 0.85
			vel.z *= 0.85
			yaw_rate += randf_range(-1.2, 1.2)
			avisar("¡PERDIGONAZO DE SAL!", 0.8)
		"arpon":
			vel.x *= 0.45
			vel.z *= 0.45
			lento_t = 2.0
			avisar("¡ARPONEADO!", 1.2)
		"pinchos":
			vel.x *= 0.7
			vel.z *= 0.7
			lento_t = 1.5
			var p1 := randi() % 4
			ruedas_dano[p1] = 1.0
			ruedas_dano[(p1 + 2) % 4] = 1.0
			avisar("¡ALFOMBRA DE PINCHOS!", 1.2)
		"humo":
			confuso_t = maxf(confuso_t, 2.5)
			lento_t = maxf(lento_t, 0.8)
			if aviso_t <= 0.0:
				avisar("¡NO VES NADA!", 1.0)
		"aceite":
			yaw_rate += 3.5 * (1.0 if randf() < 0.5 else -1.0)
			vel *= 0.8
			lento_t = 1.2
			avisar("¡ACEITE!", 1.0)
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
	if es_jugador:
		flags |= bits_rotas() << 12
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
	if es_jugador:
		poner_bits_rotas(f >> 12)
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
