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
var mojado_t := 0.0         # cuánto lleva en el mar (la isla)
var varado_t := 0.0         # cuánto lleva acelerando sin moverse (la isla)
var clavado := 0.0          # cuánto lleva de morro contra una pared de la ciudad
var atasco := 0.0
var meneo := 0.0
var ultimo_sentido := 0.0
var hundido := 0.0
var marcha := 1
var rpm := 0.25
var vf := 0.0
var progreso := 0.0
var llegada := -1.0            # en la ruta de ida: segundo en que cruzó la meta
var charco_t := 0.0
var en_charco := false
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
var ladera_k := 0.0               # cuánta más ladera aguanta sin volcar
var parado_t := 0.0             # le ha dado un misil: motor muerto
var misil_cola := 0             # misiles que faltan por salir de esta tanda
var misil_t := 0.0
var misil_ev := -1              # acaba de salir este (0..7)
var crece_t := 0.0              # levadura: gigante
var fantasma_t := 0.0           # sábana: nadie le toca
var hielo_t := 0.0              # dentro de un cubito
var mafia := [null, null]        # a quién disparan los de cada ventanilla (izquierda, derecha)
var mafia_t := [9.0, 9.0, 9.0, 9.0]
var mafia_n := [0, 0]
var mira_o = null              # papamóvil: a quién mira, cuánto lleva y cuánto falta para el siguiente
var mira_t := 0.0
var mira_cd := 1.5
var rezo_t := 0.0              # clavado por la mirada del papa
var robo_o = null              # mapaches: a quién roban, cuál de ellos, qué y hace cuánto
var robo_l := 0
var robo_que := 0
var robo_t := 99.0
var robo_cd := 2.0
var golf = null                 # Golf.gd si es el golfista
var trio = null                 # Trio.gd si son los tres camioncitos
var familia := -1               # los que van detrás en el trío: id del que manda
var pared_v := 0.0              # lo fuerte que se acaba de dar contra una pared (Trio.gd)
var tumbos := 0                 # vueltas de campana por apuntar
var revienta := false           # ha volcado o se ha caído: Trio.gd lo remata
var arana := false                # patas de araña: sube por donde sea y no se despega
var sin_gomas := false            # orugas propias, robots, barco: ni se gastan ni se pinchan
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
var _ay_t := 0.0
var _rotura_ms := 0

# cacharros de casa (botón CACHARRO)
var cacharro := ""
var cach_usos := 0            # usos que quedan (-1 = sin límite)
var poderes: Array = []        # los que han salido de las cajas y aún no ha usado (dos como mucho)
var ruleta_t := 0.0            # la caja está decidiendo cuál toca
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
var fuego_t := 0.0            # segundos que le quedan ardiendo (solo dibujo)
var _volc_visto := false
var golpe_dir := Vector3.ZERO      # por dónde le han dado (para las chispas)
var susp = null               # Suspension.gd de los rivales que se ven de cerca (solo dibujo)
var cuelga := 0.0             # lo que cuelgan sus ruedas en el aire
var giro_rueda := 0.0
var ia_esquiva := 0.0         # radianes que se aparta de los coches de alrededor
var sale_t := 0.0             # los rivales no arrancan todos a la vez
# bulto del coche para los choques: una cápsula de radio `radio_c` y medio largo `semi` (la pone Carrera con las medidas del modelo)
var semi := 1.2
var rem = null                # Remolque.gd si lleva algo enganchado
var calambre_t := 0.0         # acaba de cruzar una estela de luz (mientras dure no le da otra)
var valle_lado := 0          # quitamiedos del valle: 1 = va por dentro, -1 = por fuera, 0 = no está allí
var valle_a0 := 0.0
var asfalto := false         # rueda por carretera (ni polvo ni surcos)
var alto_total := 1.6         # del suelo a lo más alto (para la cámara)
var para_usos := 0            # paracaídas sin abrir
var para_t := -1.0            # segundos desde que se abrió (-1 = plegado)
var para_ev := false          # se acaba de abrir: Carrera lo dibuja y avisa a los demás
var para_fin_ev := false      # lo ha soltado él antes de tiempo
var elev := 0.0               # robots voladores: metros por encima del suelo
var _yv := INF
var _vyv := 0.0
var cohete_on := false        # remolque cohete encendido
var trigo_t := 0.0            # segundos que le quedan de soltar trigo
var trigo_k := 0.0            # carga que lleva (1 = los 25000 kilos)
var trigo_ev := false
var trigo_resto := 0.0
var _cach_luego := ""
var cohete_ev := false
var rebobina_t := 0.0         # viajando hacia atrás en el tiempo (segundos que le quedan)
var rebobina_ev := false
var _hist: Array = []         # por dónde ha pasado, cada 0,1 s
var _hist_t := 0.0
var _reb_de := 0.0            # punto del historial por el que va
var _reb_a := 0.0
var _reb_gasta := 0.0
var encoge_t := 0.0           # rayo encogedor
var aplasta_t := 0.0          # yunque
var baila_t := 0.0            # bola de discoteca
var talla := Vector3.ONE      # tamaño con que se ve (encogido, aplastado)
var pot_clima := 0.0          # cazatormentas: potencia de más con mal tiempo
var trompo := 0.0             # giro de más por un golpe en una esquina (rad/s); no cuenta para volcar
var radio_c := 0.88
var alto_capo := 1.0          # por dónde salen las llamas
# ejes de verdad (z de cada uno, de delante a atrás): el coche se apoya en ellos, no en un punto
var ejes := PackedFloat32Array([1.2, -1.2])
var batalla := 2.4
var en_linea := false         # moto: dos ruedas en línea, se tumba hacia dentro
var apoyo := 0.0              # lo que sube o baja el coche por apoyarse en los ejes (crestas y vaguadas)
var _pend_ejes := 0.0
var _cae := 0.0
var _vel_cabeceo := 0.0       # rad/s con que venía girando el morro (+ = hacia arriba): al despegar sigue girando
var resto_cab := 0.0          # al caer torcido, lo que le falta para asentarse: lo gasta la suspensión
var resto_bal := 0.0
var _tumbada := 0.0
var derrape := 0.0            # m/s que va de lado (humo, marcas)
var frenando := 0.0


func configurar(c: Dictionary) -> void:
	cfg = c
	st = Datos.stats(c)
	combustible = float(st["deposito"])
	sin_gomas = bool(st.get("sin_ruedas", false))
	var clase := Datos.carroceria(c["carroceria"])
	# un robot va de pie por una ladera; un tanque ancho y bajo aguanta bastante más que un coche
	ladera_k = 9.0 if bool(clase.get("camina", false)) else (0.07 * maxf(0.0, float(clase.get("estab", 1.0)) - 1.0) if bool(clase.get("orugas_propias", false)) else 0.0)
	arana = bool(st.get("arana", false))
	if arana:
		ladera_k = 9.0          # con patas no hay ladera que la tumbe
	desgaste = 0.0 if sin_gomas else float(c.get("desgaste", 0.0))
	ruedas_dano = [0.0, 0.0, 0.0, 0.0]
	ruedas_fuera = [false, false, false, false]
	rotas = []
	cola_rotas = []
	_vida = {}
	_cfg_copia = false
	trastos = Roturas.trastos(c) if es_jugador else []
	fuga = 0.0
	desmayo_t = 0.0
	fuga_t = 0.0
	temp = 0.45
	_caliente_t = 0.0
	pinchado = desgaste >= 1.0
	_planas_antes = planas()
	repuestos = int(c.get("repuestos", 0))
	roto = bool(c.get("roto", false))
	arma = str(c.get("arma", ""))
	if arma == "":
		arma = str(st.get("arma_serie", ""))      # la que trae el vehículo
	municion = int(Datos.arma(arma).get("municion", 0)) if arma != "" else 0
	nitro_cargas = int(st.get("nitro_cargas", 0))
	nitro_t = 0.0
	vuelo_t = float(st.get("vuelo", 0.0))
	para_usos = 1 if int(st.get("para", 0)) > 0 else 0
	para_t = -1.0
	para_ev = false
	para_fin_ev = false
	elev = 0.0
	_yv = INF
	_vyv = 0.0
	cohete_on = false
	cohete_ev = false
	rebobina_t = 0.0
	rebobina_ev = false
	pupa = 0.0
	pajaro_ev = false
	golf = Golf.new() if bool(st.get("golf", false)) else null
	trio = null
	revienta = false
	tumbos = 0
	pared_v = 0.0
	_hist.clear()
	encoge_t = 0.0
	aplasta_t = 0.0
	baila_t = 0.0
	parado_t = 0.0
	misil_cola = 0
	misil_ev = -1
	crece_t = 0.0
	fantasma_t = 0.0
	hielo_t = 0.0
	mafia = [null, null]
	mafia_t = [9.0, 9.0, 9.0, 9.0]
	mira_o = null
	mira_t = 0.0
	mira_cd = 1.5
	rezo_t = 0.0
	robo_o = null
	robo_t = 99.0
	robo_cd = 2.0
	talla = Vector3.ONE
	calambre_t = 0.0
	cacharro = str(st.get("cacharro", ""))
	trigo_t = 0.0
	trigo_ev = false
	trigo_k = 0.0
	trigo_resto = 0.0
	if Datos.remolques(cfg).has("remolque_trigo"):
		# mientras lleve el trigo, el botón es para soltarlo; luego vuelve a ser lo que fuera
		_cach_luego = cacharro
		cacharro = "remolque_trigo"
		trigo_k = 1.0
	pasaje = Datos.pasaje(cfg)
	billetes = 0.0
	clientes.clear()
	ventas = 0
	venta_t = 0.0
	_pas_max = 0.0
	multa_t = 0.0
	trago_t = 0.0
	cuerda_t = 0.0
	noria_t = 0.0
	noria_fin = -9.0
	sumo_t = 0.0
	poderes = []
	ruleta_t = 0.0
	if cacharro == "" and not es_jugador and not (st.get("poderes", []) as Array).is_empty():
		cacharro = st["poderes"][0]          # los rivales no ven cajas: lo suyo va en el botón
	cach_usos = _usos_de(cacharro)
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


## Metros de más que necesita la cámara para que quepa todo lo que lleva
func sitio_camara() -> float:
	var e := maxf(0.0, semi + radio_c - 2.4) * 0.9 + maxf(0.0, alto_total - 2.6) * 0.75
	if rem != null:
		for m in rem.todos():
			e += {"remolque_10000": 8.5, "remolque_50000": 11.5, "remolque_trigo": 9.5, "remolque_cohete": 6.0, "remolque_gasolinera": 12.0, "remolque_misiles": 5.0, "vagon_1830": 5.0, "vagon_1880": 8.5, "vagon_1930": 9.0, "vagon_india": 11.5, "vagon_1960": 9.5, "vagon_bala": 9.5, "remolque_tijera": 5.5, "remolque_barbacoa": 5.0}.get(m.id, 2.6)
	if cola_larga > 0.0:
		e += cola_larga * 0.75
	if talla.x > 1.05:
		e += (talla.x - 1.0) * 5.5
	if bool(st.get("mini", false)) and e < 1.0:
		return -4.3
	if en_linea and e < 0.6:          # motos y bicis: más cerca, que si no no se ven
		return e - 2.3
	if trio != null:
		return e + 4.6 * minf(1.0, trio.quedan() - 1.0) - 0.9
	if str(cfg.get("carroceria", "")) == "amazona":
		return -1.9
	if str(cfg.get("carroceria", "")) == "giganta":          # el contrapeso va muy atrás y tapa
		return e + 4.5
	var nr := 0 if rem == null else rem.todos().size() as int
	return minf(e, 14.0 if nr < 2 else 19.0 + (nr - 2) * 2.4)


# ---- viajeros de los vagones: lo que llevan ganado y lo que pierden con cada golpe
var pasaje := [0, 0]          # [viajeros, euros por km]
var billetes := 0.0
var _pas_max := 0.0
var multa_t := 0.0            # lo que queda de enseñar el último descuento
var multa_v := 0
var clientes := {}            # los puestos de comida: id del coche → cuándo compró por última vez
var ventas := 0
var venta_t := 0.0
var venta_v := 0
var venta_cd := 0.0
var kebab_cd := 1.5


func cobra_pasaje(k: float, dt: float) -> void:
	multa_t = maxf(0.0, multa_t - dt)
	if int(pasaje[1]) > 0 and progreso > _pas_max:
		billetes += (progreso - _pas_max) * k * float(pasaje[1]) / 1000.0
		_pas_max = progreso


## Un golpe: los viajeros reclaman (como mucho, lo que llevas ganado)
func multa(fuerza: float) -> void:
	if int(pasaje[1]) == 0 or remoto or multa_t > 0.9 or billetes < 1.0:
		return
	var v := minf(billetes, float(pasaje[1]) * 0.09 * clampf(fuerza, 0.35, 2.0))
	billetes -= v
	multa_v = int(round(v))
	multa_t = 1.6
	suena("pierde", 0.5, 1.5)


var torre_yaw := 0.0          # hacia dónde apunta la torre (respecto al casco)
var cola_larga := 0.0         # metros de vagones que arrastra
var cam_alta := 0.0           # metros de más de altura para la cámara (lo que hay que ver va delante)


## A qué altura mira la cámara (a los robots, al pecho; a los que vuelan, más arriba)
func mira_alto() -> float:
	if bool(st.get("mini", false)):
		return 0.62
	return 1.3 + maxf(0.0, alto_total - 4.5) * 0.52 + elev * 0.8


## Botón PARACAÍDAS: un uso por carrera. Si está abierto, otra pulsación lo suelta
func usar_para() -> void:
	if int(st.get("para", 0)) <= 0 or volcado_t > 0.0:
		return
	if para_t >= 0.0:
		if para_t > 0.15:
			para_t = -1.0
			para_fin_ev = true
			avisar("¡PARACAÍDAS FUERA!", 0.7)
			_son(330.0, 0.05, 0.0)
			_son(660.0, 0.07, 0.05)
		return
	if para_usos <= 0:
		avisar("Paracaídas ya usado", 0.7)
		return
	if Vector2(vel.x, vel.z).length() < 6.0 and en_suelo:
		avisar("Vas muy despacio para abrirlo", 0.7)
		return
	para_usos -= 1
	para_t = 0.0
	para_ev = true
	_son(240.0, 0.1, 0.0)


func _paracaidas(dt: float) -> void:
	var antes := para_t
	para_t += dt
	var alto := int(st.get("para", 0)) == 2
	var v := Vector2(vel.x, vel.z).length()
	# se abre en un cuarto de segundo: el tirón se nota
	var k := smoothstep(0.14, 0.36, para_t)
	if antes < 0.3 and para_t >= 0.3:
		golpe = 1.0
		golpe_dir = adelante()
		suena("paraca", 0.9)
	var peso := clampf(sqrt(1000.0 / maxf(250.0, masa_kg())), 0.5, 1.35)
	var fr := minf(46.0, 6.0 + v * 0.92) * k * peso * (0.72 if alto and en_suelo else 1.0)
	if v > 0.5:
		var q := maxf(0.0, v - fr * dt) / v
		vel.x *= q
		vel.z *= q
		# tira de la zaga: el coche se pone recto con lo que lleva
		var rumbo := atan2(vel.x, vel.z)
		if absf(wrapf(rumbo - yaw, -PI, PI)) < 1.8:
			yaw = lerp_angle(yaw, rumbo, minf(1.0, k * 2.4 * dt))
			trompo *= exp(-6.0 * dt)
	vuelco = move_toward(vuelco, 0.0, dt * 1.5)
	if not en_suelo:
		if alto:
			# las tres copas: bajas a 4 m/s y derecho
			vel.y = lerpf(vel.y, maxf(vel.y, -4.0), minf(1.0, k * 7.0 * dt))
			var plano := Basis(Vector3.UP, atan2(base.z.x, base.z.z))
			base = base.orthonormalized().slerp(plano, minf(1.0, k * 3.0 * dt))
			giro_aire *= exp(-5.0 * dt)
		else:
			vel.y *= exp(-0.5 * k * dt)
	var fin := (v < 5.0 and en_suelo and para_t > 0.6) or para_t > (3.4 if en_suelo else 9.0) or volcado_t > 0.0
	if fin:
		para_t = -1.0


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
	var de_pie := volcado_t <= 0.0
	if ruleta_t > 0.0:
		var pr := int(ruleta_t * 14.0)
		ruleta_t -= dt
		if ruleta_t <= 0.0:
			var ult: String = poderes[-1]
			avisar("¡%s!" % str(Datos.nivel_def(ult).get("nombre", "")).to_upper(), 1.4)
			for k in 3:
				_son([880.0, 1175.0, 1760.0][k], 0.09, k * 0.07)
		elif int(ruleta_t * 14.0) != pr:
			_son(900.0 + 60.0 * (pr % 5), 0.02, 0.0)
	# lo de las cajas va primero en el botón; cuando se gasta, vuelve el cacharro de siempre
	if usa and not poderes.is_empty() and (ruleta_t <= 0.0 or poderes.size() > 1):
		usa = false
		if de_pie:
			_efecto_cacharro(poderes.pop_front())
	if cacharro == "":
		return
	match cacharro:
		"remolque_trigo":
			if usa and de_pie:
				trigo_t = 7.0
				trigo_ev = true
				avisar("¡¡AHÍ VA LA COSECHA!!", 1.4)
				golpe = maxf(golpe, 0.35)
				for k in 5:
					_son(95.0 + 18.0 * k, 0.14, k * 0.09)
				cacharro = _cach_luego
				cach_usos = _usos_de(cacharro)
				cach_cd = 0.6
			return
		"trago":
			_derrame(dt)
			if usa and de_pie and cach_cd <= 0.0:
				if cach_usos == 0:
					avisar("¡Se acabó la cerveza!", 0.9)
					return
				cach_usos -= 1
				cach_cd = 5.0
				cach_t = 2.4
				cach_fuerza = 11.0
				trago_t = 4.5
				avisar(["¡GLUP, GLUP, GLUP!", "¡SALUD!", "¡AAAAH, QUÉ FRESQUITA!"][randi() % 3], 1.2)
				for k in 6:
					_son(300.0 + 60.0 * (k % 2), 0.06, k * 0.11)
			# con la risa floja: va haciendo eses
			if trago_t > 0.0:
				trago_t -= dt
				if trago_t < 2.4 and en_suelo:
					giro = clampf(giro + sin(t_vivo * 6.5) * 0.42, -1.0, 1.0)
			return
		"cuerda":
			if cuerda_t > 0.0:
				# para atrás, cric-cric-cric… y sale disparado
				cuerda_t -= dt
				if en_suelo:
					var at := -adelante() * 3.2
					vel.x = lerpf(vel.x, at.x, minf(1.0, dt * 9.0))
					vel.z = lerpf(vel.z, at.z, minf(1.0, dt * 9.0))
				if cuerda_t <= 0.0:
					var ad := adelante()
					vel.x = ad.x * maxf(16.0, _cuerda_v)
					vel.z = ad.z * maxf(16.0, _cuerda_v)
					cach_t = 3.0
					cach_fuerza = 17.0
					avisar("¡¡FIIIUUUUU!!", 0.9)
					suena("muelle", 0.9, 1.3)
			elif usa and de_pie and en_suelo and cach_cd <= 0.0:
				_cuerda_v = absf(vf) * 1.25
				cuerda_t = 0.55
				cach_cd = 6.0
				for k in 9:
					_son(1500.0 + 90.0 * k, 0.018, k * 0.055)
			return
		"latigo":
			if usa and de_pie and cach_cd <= 0.0:
				if combustible < 14.0 or not motor_on:
					avisar("Los caballos no pueden más", 1.0)
					return
				cach_cd = 3.4
				cach_t = 2.3
				cach_fuerza = 9.5
				combustible -= 9.0
				avisar(["¡ARRE!", "¡JÍA, JÍA!", "¡VAMOS, GUAPO!", "¡VENGA YA!"][randi() % 4], 1.1)
				for k in 4:
					_son([3100.0, 1700.0, 2600.0, 900.0][k], 0.013, k * 0.012)
					_son([3300.0, 1900.0, 2700.0, 1000.0][k], 0.013, 0.5 + k * 0.012)
				# relincho
				for k in 11:
					_son(1650.0 - 85.0 * k + (170.0 if k % 2 == 0 else 0.0), 0.05, 0.14 + k * 0.05)
			return
		"rebobinar":
			_apunta_historial(dt)
			if usa:
				_empezar_rebobinar()
			return
		"remolque_misiles":
			if misil_cola > 0:
				misil_t -= dt
				if misil_t <= 0.0:
					misil_t = 0.17
					if combustible < 3000.0:
						misil_cola = 0
						avisar("¡Sin litros para más misiles!", 1.2)
						return
					combustible -= 3000.0
					temp = minf(1.3, temp + 0.055)
					misil_ev = 8 - misil_cola
					misil_cola -= 1
					golpe = maxf(golpe, 0.2)
					_son(90.0, 0.2, 0.0)
					_son(240.0, 0.25, 0.03)
			elif usa and de_pie:
				if cach_cd > 0.0:
					avisar("Recargando misiles…", 0.7)
				elif combustible < 3000.0:
					avisar("Cada misil gasta 3000 litros: engancha una cisterna", 2.0)
				else:
					misil_cola = 8
					misil_t = 0.4
					cach_cd = 9.0
					avisar("¡¡MISILES FUERA!!", 1.4)
					suena("aviso_misil", 0.7)
					for k in 5:
						_son(880.0, 0.05, k * 0.09)
			return
		"remolque_cohete":
			if usa and de_pie:
				if cohete_on:
					cohete_on = false
					cohete_ev = true
					avisar("Cohete apagado", 0.7)
				elif combustible > 0.3:
					cohete_on = true
					cohete_ev = true
					avisar("¡¡DESPEGUE!!", 1.4)
					golpe = maxf(golpe, 0.6)
					for k in 6:
						_son(70.0 + 25.0 * k, 0.16, k * 0.07)
				else:
					avisar("Sin gasolina no hay cohete", 1.0)
			if cohete_on:
				# el depósito entero en unos siete segundos (con una cisterna de las grandes delante, hasta veinte)
				var cabe := float(st["deposito"])
				combustible = maxf(0.0, combustible - (maxf(1.2, cabe / 7.0) if cabe < 5000.0 else maxf(715.0, cabe / 20.0)) * dt)
				golpe = maxf(golpe, 0.1)
				if combustible <= 0.0 or not de_pie:
					cohete_on = false
					cohete_ev = true
			return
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
	_efecto_cacharro(cacharro)


## Ha tocado una caja: le toca uno de los suyos (false si ya no le caben más)
func coger_poder(pool: Array) -> bool:
	if poderes.size() >= 2 or pool.is_empty():
		return false
	var sin := pool.filter(func(k): return not poderes.has(k))
	poderes.append((sin if not sin.is_empty() else pool).pick_random())
	ruleta_t = 0.9
	suena("muelle", 0.7, 1.5)
	return true


## Lo que se ve en el botón: el poder de caja si hay (dando vueltas mientras decide) o el cacharro
func boton_cacharro() -> String:
	if poderes.is_empty():
		return cacharro
	if ruleta_t > 0.0 and poderes.size() == 1:
		var p: Array = st.get("poderes", [])
		return p[int(ruleta_t * 14.0) % p.size()]
	return poderes[0]


func _efecto_cacharro(cual: String) -> void:
	suelta = cual
	suena(str(SON_CACH.get(cual, "")))
	match cual:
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
		"levadura":
			avisar("¡TE HINCHAS!", 1.3)
			for k in 10:
				_son(140.0 + 45.0 * k, 0.07, k * 0.05)
		"sabana":
			avisar("¡BUUUUUH!", 1.3)
			for k in 12:
				_son(520.0 + 160.0 * sin(k * 0.7), 0.09, k * 0.08)
		"cambiazo":
			for k in 6:
				_son([1200.0, 700.0, 1500.0, 600.0, 1900.0, 500.0][k], 0.05, k * 0.045)
		"martillo":
			avisar("¡MARTILLAZO!", 1.2)
		"meteorito":
			avisar("¡QUE CAIGA!", 1.3)
			for k in 12:
				_son(1900.0 - 110.0 * k, 0.09, k * 0.1)
		"frio":
			avisar("¡OLA DE FRÍO!", 1.2)
			for k in 8:
				_son(2400.0 + 190.0 * (k % 3), 0.05, k * 0.05)
		"extintor":
			avisar("¡PFFFFSSS!", 1.0)
			cach_t = 2.0
			cach_fuerza = 8.0
			temp = minf(temp, 0.5)
			_caliente_t = 0.0


var trago_t := 0.0
var cuerda_t := 0.0           # dándole cuerda (El Chiquitín)
var noria_t := 0.0            # la noria anda rodando por ahí
var noria_fin := -9.0
var sumo_t := 0.0             # por dónde va la pelea
var respeto_cd := 0.0
var derrama_ev := false
var _derrame_t := 0.0

## Jacuzzi: en curva fuerte o derrapando el agua se sale y deja un charco
func _derrame(dt: float) -> void:
	_derrame_t = maxf(0.0, _derrame_t - dt)
	if _derrame_t <= 0.0 and en_suelo and (absf(lat_acel) > 7.0 or derrape > 4.0 or (frenando > 0.7 and vf > 18.0)) and vf > 9.0:
		_derrame_t = 1.8
		derrama_ev = true
		_son(420.0, 0.05, 0.0)
		_son(260.0, 0.08, 0.05)


## m/s² que da el remolque cohete
func empuje_cohete() -> float:
	return clampf(30000.0 / maxf(500.0, masa_kg()), 6.0, 24.0) if cohete_on else 0.0


## Cronomóvil: se apunta cada décima por dónde va (los últimos 6 segundos de ir de pie)
func _apunta_historial(dt: float) -> void:
	_hist_t += dt
	if _hist_t < 0.1 or volcado_t > 0.0 or rebobina_t > 0.0:
		return
	_hist_t = 0.0
	_hist.append([pos, base, vel, yaw, en_suelo, ruedas_dano.duplicate(), ruedas_fuera.duplicate(), roto_en_carrera, desgaste, fuga, normal_suelo])
	if _hist.size() > 60:
		_hist.pop_front()


func _empezar_rebobinar() -> void:
	if rebobina_t > 0.0:
		return
	if _hist.size() < 12:
		avisar("Aún no has ido a ningún sitio", 0.8)
		return
	if combustible < float(st["deposito"]) * 0.03:
		avisar("Sin gasolina no se viaja en el tiempo", 1.2)
		return
	_reb_de = float(_hist.size() - 1)
	_reb_a = maxf(0.0, _reb_de - 50.0)
	_reb_gasta = minf(combustible - 0.05, float(st["deposito"]) * 0.2)
	rebobina_t = 1.5 * (_reb_de - _reb_a) / 50.0
	_reb_tot = rebobina_t
	rebobina_ev = true
	avisar("◀◀  ATRÁS EN EL TIEMPO", rebobina_t + 0.2)
	suena("rebobina")
	for k in 14:
		_son(1500.0 - 85.0 * k, 0.05, k * 0.1)


var _reb_tot := 1.0

## Desanda la ruta: empieza suave, acelera y se posa en el momento elegido con la velocidad que llevaba
func _rebobinar(dt: float) -> void:
	rebobina_t -= dt
	combustible = maxf(0.05, combustible - _reb_gasta * dt / _reb_tot)
	var u := clampf(1.0 - rebobina_t / _reb_tot, 0.0, 1.0)
	u = u * u * (3.0 - 2.0 * u)
	var x := lerpf(_reb_de, _reb_a, u)
	var i := clampi(int(floor(x)), 0, _hist.size() - 1)
	var j := mini(i + 1, _hist.size() - 1)
	var k := x - i
	var a: Array = _hist[i]
	var b: Array = _hist[j]
	var antes := pos
	pos = (a[0] as Vector3).lerp(b[0], k)
	base = (a[1] as Basis).orthonormalized().slerp((b[1] as Basis).orthonormalized(), k)
	yaw = lerp_angle(float(a[3]), float(b[3]), k)
	vel = (pos - antes) / maxf(dt, 0.001)
	vf = vel.dot(adelante())
	volcado_t = 0.0
	en_suelo = bool(a[4])
	yaw_rate = 0.0
	giro_aire = Vector3.ZERO
	vuelco = 0.0
	atasco = 0.0
	trompo = 0.0
	if rebobina_t <= 0.0:
		rebobina_t = 0.0
		vel = a[2]
		normal_suelo = a[10]
		ruedas_dano = (a[5] as Array).duplicate()
		ruedas_fuera = (a[6] as Array).duplicate()
		desgaste = float(a[8])
		fuga = float(a[9])
		if roto_en_carrera and not bool(a[7]):
			roto_en_carrera = false
			roto = false
		pinchado = planas() > 0
		_planas_antes = planas()
		vf = vel.dot(adelante())
		motor_on = combustible > 0.05
		lento_t = 0.0
		confuso_t = 0.0
		_hist.resize(maxi(1, i + 1))
		avisar("¡OTRA VEZ!", 0.9)
		_son(1760.0, 0.12, 0.0)


## Botón NITRO: 3 segundos de +20-30 % (según la botella)
func usar_nitro() -> void:
	if nitro_cargas <= 0 or nitro_t > 0.0 or volcado_t > 0.0 or not motor_on:
		return
	nitro_cargas -= 1
	nitro_t = 3.0
	suena("nitro", 0.9)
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
	return 0.0 if sin_gomas else maxf(desgaste, float(ruedas_dano[i]))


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
const AGUANTE_PAJARO := 5.0
var pupa := 0.0                # lo que lleva encajado el Cernícalo; a los AGUANTE_PAJARO revienta y sale el mecánico
var pajaro_ev := false


## El robot ha reventado: a partir de aquí se sigue con lo que llevaba dentro
func sale_mecanico() -> void:
	cfg = cfg.duplicate(true)
	_cfg_copia = true
	cfg["carroceria"] = "avestruz"
	var en_neon := bool(st.get("neon", false))
	var en_tumba := bool(st.get("tumba", false))
	var comb := combustible
	st = Datos.stats(cfg)
	if en_neon:
		para_neon()
	if en_tumba:
		para_tumba()
	combustible = clampf(comb, float(st["deposito"]) * 0.6, float(st["deposito"]))
	sin_gomas = bool(st.get("sin_ruedas", false))
	arana = bool(st.get("arana", false))
	ladera_k = 9.0 if arana else 0.0
	elev = 0.0
	pupa = 0.0
	fuga = 0.0
	ruedas_dano = [0.0, 0.0, 0.0, 0.0]
	ruedas_fuera = [false, false, false, false]
	trastos = Roturas.trastos(cfg) if es_jugador else []
	blindado_t = maxf(blindado_t, 3.0)
	if not remoto:
		volcado_t = 0.0
		vel.y = 0.0
		lanzar(Vector3(0, 9.0, 0) + adelante() * 4.0, Vector3.ZERO, "¡AÚN QUEDA PACO!")


func danar(fuerza: float, dir := Vector3.ZERO, deposito_k := 1.0) -> void:
	if fuerza <= 0.0 or remoto or blindado_t > 0.0 or bool(st.get("feria", false)):          # el autochoque es todo goma
		return
	if trio != null or familia >= 0:          # a estos no se les cae nada: aguantan o revientan (Trio.gd)
		return
	if es_jugador and bool(st.get("pajaro", false)):
		var antes := pupa
		pupa += minf(fuerza, 1.6)
		if pupa >= AGUANTE_PAJARO:
			pajaro_ev = true
			return
		if antes < AGUANTE_PAJARO * 0.6 and pupa >= AGUANTE_PAJARO * 0.6:
			avisar("¡EL ROBOT NO AGUANTA MÁS!", 1.6)
	if fuerza > 0.12:
		multa(fuerza)
	var i := randi() % 4
	if dir != Vector3.ZERO:
		var delante := dir.dot(adelante()) > 0.0
		var izq := dir.dot(izquierda()) > 0.0
		i = (0 if delante else 2) + (0 if izq else 1)
	fuerza *= float(st.get("blindaje", 1.0))
	if bool(st.get("animal", false)):
		if _ay_t <= 0.0:          # cada golpe les duele, pero uno detrás de otro no los remata
			combustible = maxf(0.0, combustible - minf(fuerza * 7.0, float(st["deposito"]) * 0.09))
			_ay_t = 0.7
	if not bool(st.get("sin_ruedas", false)) and randf() < clampf(0.15 + fuerza * 0.3, 0.0, 0.9):
		ruedas_dano[i] = minf(1.0, float(ruedas_dano[i]) + fuerza * randf_range(0.25, 0.6))
	if randf() < clampf(fuerza * 0.16 * deposito_k * float(st.get("fuga_k", 1.0)), 0.0, 0.6):
		fuga = minf(0.8, fuga + randf_range(0.12, 0.35) * (0.6 + fuerza * 0.5))
		fuga_t = maxf(fuga_t, randf_range(5.0, 9.0))
	if es_jugador:
		_desmontar(fuerza, dir, i)


## Le quitan una rueda entera (la que esté mejor); a los que van sin ruedas, 25 litros
func _pierde_rueda() -> void:
	if bool(st.get("sin_ruedas", false)) or ruedas_fuera.count(true) >= 2:
		combustible = maxf(0.0, combustible - 25.0)
		avisar("¡TE HAN ROBADO 25 LITROS!", 1.4)
		return
	var i := 0
	for k in 4:
		if not ruedas_fuera[k] and (ruedas_fuera[i] or float(ruedas_dano[k]) < float(ruedas_dano[i])):
			i = k
	ruedas_dano[i] = 1.0
	if es_jugador:
		ruedas_fuera[i] = true
		cola_rotas.append("rueda%d" % i)
	avisar("¡TE HAN ROBADO UNA RUEDA!", 1.4)


var _cuerda_v := 0.0


func _usos_de(id: String) -> int:
	if id == "":
		return 0
	if id == "remolque_trigo":
		return 1
	if id == "cuerda":
		return -1
	return 6 if id == "trago" else int((Datos.nivel_def(id).get("cacharro", {}) as Dictionary).get("usos", -1))


## Con las ruedas metidas en el trigo (k = cuánto): se clava, patina y las gomas revientan
func en_trigo(k: float, dt: float) -> void:
	var f := exp(-(0.35 + 0.95 * k) * clampf((absf(vf) - 4.5) / 7.0, 0.0, 1.0) * dt)          # despacio siempre se sale
	vel.x *= f
	vel.z *= f
	trompo = clampf(trompo + randf_range(-3.2, 3.2) * k * dt, -1.2, 1.2)
	if bool(st.get("sin_ruedas", false)) or absf(vf) < 1.5:
		return
	for i in 4:
		if ruedas_fuera[i]:
			continue
		ruedas_dano[i] = minf(1.0, float(ruedas_dano[i]) + dt * k * (0.75 + 0.35 * i))
		if es_jugador and float(ruedas_dano[i]) >= 1.0 and ruedas_fuera.count(true) < 2 and randf() < dt * 1.3:
			ruedas_fuera[i] = true
			cola_rotas.append("rueda%d" % i)


## Un golpe afloja lo que tenga por ese lado; cuando no aguanta más, sale volando
func _desmontar(fuerza: float, dir: Vector3, i: int) -> void:
	if fuerza < 0.12 or Time.get_ticks_msec() - _rotura_ms < 700:
		return
	if dir != Vector3.ZERO and float(ruedas_dano[i]) >= 1.0 and not ruedas_fuera[i] and not bool(st.get("sin_ruedas", false)) \
			and planas() < 4 and ruedas_fuera.count(true) < 2 and randf() < 0.15 + fuerza * 0.3:
		ruedas_fuera[i] = true
		cola_rotas.append("rueda%d" % i)
		_rotura_ms = Time.get_ticks_msec()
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


func perder(id: String) -> void:
	if rotas.has(id):
		return
	if not _cfg_copia:
		cfg = cfg.duplicate(true)
		_cfg_copia = true
	Roturas.quitar(cfg, id)
	var en_neon := bool(st.get("neon", false))
	var en_tumba := bool(st.get("tumba", false))
	st = Datos.stats(cfg)
	if en_neon:
		para_neon()
	if en_tumba:
		para_tumba()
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
	return float(st["masa_kg"]) + trigo_k * 10000.0 - tirado - usados * float(st["peso_rueda"]) + Datos.peso_combustible(litros_totales(), float(st.get("kg_litro", 0.75)))


func potencia_w() -> float:
	var hp: float = st["hp"]
	if roto_en_carrera:
		hp = hp / (1.0 + float(cfg.get("truco", 0.0))) * 0.7
	var salida := float(st.get("salida", 0.0)) if t_vivo < 4.0 else 0.0
	if nitro_t > 0.0:
		salida += float(st.get("nitro", 0.0))
	salida += bate * 0.45 + pot_clima
	if alarma:
		salida += 0.6
	return hp * (1.0 + salida) * 745.7 * 0.85 * (1.0 - clampf((temp - 1.0) * 2.0, 0.0, 0.35))


# ------------------------------------------------------------------ combustible, ruedas, motor

## Coche de caballos: en vez de gasolina, la vida de los animales. Galopar los cansa, levantar el pie los recupera y a cero
## se tumban un rato
var desmayo_t := 0.0

func _vida_animal(dt: float) -> void:
	var cap: float = st["deposito"]
	fuga = 0.0
	_ay_t -= dt
	if desmayo_t > 0.0:
		desmayo_t -= dt
		motor_on = false
		var fr := exp(-1.6 * dt)
		vel.x *= fr
		vel.z *= fr
		if desmayo_t <= 0.0:
			combustible = maxf(combustible, 25.0)
			motor_on = true
			avisar("¡Arriba otra vez!", 1.2)
		return
	if pide_motor:
		pide_motor = false
		motor_on = not motor_on
		avisar("¡Arre!" if motor_on else "¡Sooo!", 0.8)
	if motor_on:
		var k := sqrt(clampf(masa_kg() / 1500.0, 0.6, 9.0))
		if gas > 0.12:
			combustible -= (0.1 + float(st["consumo"]) * gas) * k * dt * gasto_k
		else:
			combustible = minf(cap, combustible + 2.4 * dt)
	else:
		combustible = minf(cap, combustible + 3.5 * dt)
	if repostar and combustible < cap - 0.5:
		# zanahorias: se dan en marcha, de una en una
		for i in garrafas.size():
			if float(garrafas[i]) > 0.0:
				var q := minf(minf(2.2 * float(st.get("repostar_k", 1.0)) * dt, float(garrafas[i])), (cap - combustible) / 3.0)
				garrafas[i] = float(garrafas[i]) - q
				combustible += q * 3.0
				repostando = true
				if float(garrafas[i]) <= 0.01:
					garrafas.remove_at(i)
					avisar("¡Se han comido el saco!", 0.9)
				break
		if not repostando and aviso_t <= 0.0:
			avisar("No te quedan zanahorias", 0.8)
	if combustible <= 0.0:
		combustible = 0.0
		motor_on = false
		desmayo_t = 5.0
		avisar("¡SE HAN TUMBADO!  déjalos respirar", 3.0)
		for k in 8:
			_son(900.0 - 70.0 * k, 0.07, k * 0.07)


var empujan := false          # sin gasolina y con el vagón de la India: se bajan a empujar


func de_pie_ruedas() -> bool:
	return base.y.y > 0.5


func _combustible(dt: float) -> void:
	repostando = false
	if bool(st.get("animal", false)):
		_vida_animal(dt)
		return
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
	empujan = false
	if combustible <= 0.05 and not motor_on and en_suelo and de_pie_ruedas() and gas > 0.15 and int((cfg.get("niv", {}) as Dictionary).get("vagon_india", 0)) > 0:
		# los del vagón se bajan y empujan: a paso de carrera, pero llegas
		empujan = true
		if vf < 15.0:
			vel += adelante() * minf(7.0, 15.0 - vf) * dt * gas
		if aviso_t <= 0.0:
			avisar("¡TODOS A EMPUJAR!", 1.4)
	if motor_on:
		if str(st.get("energia", "")) != "vapor":
			combustible -= (0.012 + float(st["consumo"]) * gas) * sqrt(masa_kg() / 1000.0) * dt * gasto_k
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
	if v < 0.5 or not en_suelo or sin_gomas:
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
	_planas_antes = n


func romper_motor() -> void:
	if roto_en_carrera:
		return
	roto_en_carrera = true
	roto = true
	golpe = 0.8


# ------------------------------------------------------------------ paso

func paso(dt: float, t: Terreno, viento: Vector2, mult_agarre: float) -> void:
	if aviso_t > 0.0:
		aviso_t -= dt
		if aviso_t <= 0.0:
			aviso = ""
	golpe = move_toward(golpe, 0.0, dt * 2.0)
	blindado_t = maxf(0.0, blindado_t - dt)
	levantado = maxf(0.0, levantado - dt)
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
	if parado_t > 0.0:
		parado_t -= dt
		gas = 0.0
		giro *= 0.3
		freno = 0.0 if absf(vf) < 1.0 else 1.0
		nitro_t = 0.0
		cach_t = 0.0
		cohete_on = false
		if en_suelo:
			vel.x *= exp(-2.2 * dt)
			vel.z *= exp(-2.2 * dt)
		if es_jugador and aviso_t <= 0.15:
			avisar("MOTOR TOCADO · %d s" % int(ceilf(parado_t)), 0.4)
	if rezo_t > 0.0:
		# clavado: ni gas ni volante, y las ruedas bloqueadas
		gas = 0.0
		giro = 0.0
		freno = 0.0 if absf(vf) < 1.0 else 1.0
		nitro_t = 0.0
		if en_suelo:
			vel.x *= exp(-3.0 * dt)
			vel.z *= exp(-3.0 * dt)
	if hielo_t > 0.0:
		# en el cubito no manda nadie: resbala con lo que llevara
		gas = 0.0
		freno = 0.0
		giro = 0.0
		nitro_t = 0.0
	_cacharro(dt)
	# cabrestante: si te atascas, tira de ti
	if bool(st.get("cabrestante", false)) and atasco > 0.35:
		atasco = maxf(0.0, atasco - dt * 2.5)
		var fw := adelante()
		vel.x += fw.x * 6.0 * dt
		vel.z += fw.z * 6.0 * dt
		if aviso_t <= 0.0 and es_jugador:
			avisar("CABRESTANTE", 0.6)
	if golf != null and golf.fase in ["golpe", "vuelo"]:
		gas = 0.0          # viendo volar la bola no se gasta
	_temperatura(dt)
	_combustible(dt)
	calambre_t = maxf(0.0, calambre_t - dt)
	_tallas(dt)
	if rebobina_t > 0.0:
		via = -1
		cae = false
		_rebobinar(dt)
		return
	if baila_t > 0.0:
		_bailar(dt)
	if para_t >= 0.0:
		_paracaidas(dt)
	if via >= 0:
		Vias.paso(self, dt, t, mult_agarre)
		return
	if cae:
		Vias.caida(self, dt, t)
		return
	if golf != null and golf.paso(self, dt, t):
		return
	if curva_via != 0.0:
		_seguir_via(dt)
	if volcado_t > 0.0:
		_paso_volcado(dt, t)
		return
	if en_suelo:
		_paso_suelo(dt, t, viento, mult_agarre)
	else:
		_paso_aire(dt, t, viento)


# lo pone la carrera: en la rampa de la torre la pista gira sin parar y sube mucho
var curva_via := 0.0            # 1 / radio (+ = a la izquierda)
var dir_via := Vector2.ZERO
var giro_via := 0.0             # rad/s que está girando la pista bajo el coche
var cuesta_k := 1.0             # cuánto pesan las cuestas
var metros_torre := 0
# subiendo la torre por la pared, en el montacargas… (ver Vias.gd)
const Vias := preload("res://scripts/Vias.gd")
var via := -1                   # por qué vía va (-1 = por el suelo)
var via_s := 0.0                # metros recorridos de la vía
var via_p := Vector3.ZERO       # dónde va dentro de la vía: lateral, alto, y en el montacargas cuánto ha entrado
var via_v := Vector3.ZERO
var via_b := Basis()
var via_yaw := 0.0
var via_t := 0.0
var via_t0 := 0.0
var via_l := 0.0
var via_ev := ""                # "canonazo", "aterriza": la carrera pone el humo y el ruido
var cae := false                # cayendo desde el puente roto
var blindado_t := 0.0           # no se le rompe nada
var gas_visual := 1.0
var torre_fase := 0             # 0 aún no ha entrado · 1 dentro · 2 ha saltado · 3 ya ha acabado
var gasto_k := 1.0              # las carreras con torre duran más: se gasta menos para poder llegar arriba

## Rampa en espiral: el coche gira con la pista, como si fuera peraltada. Conducir es como ir en recta
func _seguir_via(dt: float) -> void:
	giro_via = (vel.x * dir_via.x + vel.z * dir_via.y) * curva_via / maxf(0.5, 1.0 - lateral * curva_via)
	var w := giro_via * dt
	vel = vel.rotated(Vector3.UP, w)
	yaw += w
	ia_yaw += w
	base = Basis(Vector3.UP, w) * base
	normal_suelo = normal_suelo.rotated(Vector3.UP, w)


## Encogido, aplastado… (también corre en los coches de los demás, que solo se dibujan)
func _tallas(dt: float) -> void:
	encoge_t = maxf(0.0, encoge_t - dt)
	aplasta_t = maxf(0.0, aplasta_t - dt)
	baila_t = maxf(0.0, baila_t - dt)
	crece_t = maxf(0.0, crece_t - dt)
	fantasma_t = maxf(0.0, fantasma_t - dt)
	hielo_t = maxf(0.0, hielo_t - dt)
	rezo_t = maxf(0.0, rezo_t - dt)
	if encoge_t <= 0.0 and aplasta_t <= 0.0 and crece_t <= 0.0 and talla == Vector3.ONE:
		return
	var q := Vector3.ONE
	if encoge_t > 0.0:
		q *= 0.42
	if aplasta_t > 0.0:
		q *= Vector3(1.28, 0.26, 1.18)
	if crece_t > 0.0:
		q *= 3.0
	# vuelve a su tamaño con un par de rebotes
	_v_talla += ((q - talla) * 160.0 - _v_talla * 11.0) * minf(dt, 0.04)
	talla += _v_talla * minf(dt, 0.04)
	talla = talla.clamp(Vector3.ONE * 0.2, Vector3.ONE * (1.6 if crece_t <= 0.0 and talla.x < 1.7 else 3.4))
	if q == Vector3.ONE and (talla - q).length() < 0.01 and _v_talla.length() < 0.1:
		talla = q
		_v_talla = Vector3.ZERO


var _v_talla := Vector3.ZERO


## Bola de discoteca: el coche se pone a bailar solo
func _bailar(_dt: float) -> void:
	giro = sin(t_vivo * 7.0)
	gas = 0.35
	freno = 0.0
	if en_suelo and volcado_t <= 0.0:
		trompo = 2.6 * sin(t_vivo * 3.6)
		if absf(sin(t_vivo * 3.6)) > 0.97 and not pegado():
			en_suelo = false
			vel.y = 2.4
			pos.y += 0.03


## No choca con nadie: el carrito de golf lanzado, el fantasma…
func atraviesa() -> bool:
	return golf != null and golf.fase != "libre" or fantasma_t > 0.0


## Suelo normal bajo las ruedas (ni torre ni vías)
func tiene_suelo_firme() -> bool:
	return en_suelo and via < 0 and not cae and curva_via == 0.0


static var Golf: GDScript = load("res://scripts/Golf.gd")

## El barco y los robots voladores no despegan nunca del suelo por las rampas
func pegado() -> bool:
	return arana or bool(st.get("barco", false)) or float(st.get("vuela", 0.0)) > 0.0


## Robots voladores: `pos` va por el suelo y `elev` es lo que vuelan por encima, mirando lo que viene (no copia los baches)
func volar(t: Terreno, dt: float) -> void:
	var alto := float(st.get("vuela", 0.0))
	if alto <= 0.0:
		return
	dt = minf(dt, 0.05)
	var h := t.altura(pos.x, pos.z, pos.y)
	var h1 := maxf(t.altura(pos.x + vel.x * 0.35, pos.z + vel.z * 0.35, pos.y), t.altura(pos.x + vel.x * 0.8, pos.z + vel.z * 0.8, pos.y))
	var quiere := maxf(h, lerpf(h, h1, 0.85)) + alto
	if volcado_t > 0.0:
		quiere = h
	if _yv == INF or absf(_yv - pos.y) > 40.0:
		_yv = h + alto * 0.4
		_vyv = 0.0
	_vyv += ((quiere - _yv) * (14.0 if quiere > _yv else 5.0) - _vyv * (6.5 if quiere > _yv else 4.0)) * dt
	_yv += _vyv * dt
	if _yv < h + 0.5 and volcado_t <= 0.0:
		_yv = h + 0.5
		_vyv = maxf(_vyv, 0.0)
	elev = maxf(0.0, _yv - pos.y)


func _paso_suelo(dt: float, t: Terreno, viento: Vector2, mult_agarre: float) -> void:
	var fwd := adelante()
	var lat := izquierda()
	# el tipo de suelo cambia poco en un metro y medio: se reutiliza (la altura sí se mira siempre)
	var m4: Vector4
	if pos.distance_squared_to(_suelo_pos) < 2.25:
		m4 = Vector4(t.altura(pos.x, pos.z, pos.y), _suelo.y, _suelo.z, _suelo.w)
	else:
		m4 = t.muestra(pos.x, pos.z, pos.y)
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
	if bool(st.get("flota", false)) or float(st.get("vuela", 0.0)) > 0.0:
		# aerodeslizador: el colchón de aire pasa por encima de la arena blanda y del agua
		s *= 0.25
		mu_suelo = maxf(mu_suelo, 0.95 * mult_agarre)
		barro *= 0.15
	en_arena = s
	asfalto = m4.w < 0.03 if t.costa else _suelo_tipo == Tramos.VALLE and _suelo_peso > 0.5 and m4.w < 0.2
	_ruedas(dt, m4.w)
	# bordes (puente, grieta, pared): no cuentan como pendiente bajo las ruedas
	var h_del := h + (clampf(t.altura(pos.x + fwd.x, pos.z + fwd.z, pos.y) - h, -1.5, 1.5) if not arana else clampf(t.altura(pos.x + fwd.x, pos.z + fwd.z, pos.y) - h, -6.0, 6.0))
	var h_lat := h + clampf(t.altura(pos.x + lat.x, pos.z + lat.z, pos.y) - h, -1.2, 1.2)
	var ritmo := 8.0
	if es_jugador:
		var antes_p := atan(_pend_ejes)
		_apoyar(t, fwd, h)
		# subir, sube lo que mande la rueda; bajar, solo lo que tarda en caer el morro cuando el eje se queda sin suelo
		var quiere := atan(_pend_ejes)
		if quiere < antes_p - 0.01:
			_cae = minf(_cae + _caida_morro() * dt, 3.5)
			quiere = maxf(quiere, antes_p - _cae * dt)
		else:
			_cae = 0.0
			quiere = minf(quiere, antes_p + 5.0 * dt)
		_pend_ejes = tan(quiere)
		h_del = h + _pend_ejes
		ritmo = 15.0
		_vel_cabeceo = lerpf(_vel_cabeceo, clampf((quiere - antes_p) / maxf(dt, 0.001), -3.5, 3.5), minf(1.0, dt * 14.0))
	var nrm := (Vector3(0, 1, 0) - fwd * (h_del - h) - lat * (h_lat - h)).normalized()
	normal_suelo = normal_suelo.lerp(nrm, minf(1.0, dt * ritmo)).normalized()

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
			acc -= 11.0 * fr * clampf(grip, 0.35, 1.5) * float(st.get("freno", 1.0))
		elif motor_on and cambiando_t <= 0.0:
			acc -= minf(f_mot, f_trac) * 0.5 * fr / masa
	# pendiente
	var pend := h_del - h
	# orugas trepadoras: los tacos se clavan y la cuesta casi no frena
	acc -= G * pend / sqrt(1.0 + pend * pend) * (float(st.get("pend_k", 1.0)) if pend > 0.0 or arana else 1.0) * cuesta_k
	# empujón del váter o de los extintores
	if cach_t > 0.0:
		acc += cach_fuerza
	if cohete_on:
		acc += empuje_cohete()
		if bool(st.get("camina", false)) and not pegado() and gas > 0.1:
			# con el cohete a la espalda, el robot despega
			en_suelo = false
			vel.y = maxf(vel.y, 5.0)
			pos.y += 0.1
			giro_aire = Vector3.ZERO
			return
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
	if cohete_on:
		tope = tope * 1.6 + 20.0
	if en_rebufo and bool(st.get("olfato", false)):
		tope *= 1.25
	if encoge_t > 0.0 or aplasta_t > 0.0:
		tope *= 0.6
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
	var resp := float(st["giro_resp"])
	frenando = freno if vf > 1.0 else 0.0
	if es_jugador:
		# radio de giro según la batalla (un autobús necesita una plaza) y límite por agarre; frenando mete más el morro
		var por_radio := v / (2.2 + batalla * 1.15)
		var por_agarre := clampf(grip, 0.25, 2.2) * G * 1.35 / maxf(v, 1.0)
		max_rate = clampf(minf(por_radio, por_agarre), max_rate * 0.95 * clampf(v / (3.0 + batalla * 2.0), 0.0, 1.0), 1.2)
		if v > 6.0:
			max_rate *= 1.0 + 0.28 * freno - 0.08 * gas
		# lo largo y pesado tarda en empezar a girar… y en dejar de hacerlo
		resp *= clampf(sqrt(5600.0 / maxf(400.0, masa * batalla * batalla)), 0.4, 1.3)
		if absf(giro) < 0.1:
			resp *= 1.5
		# ya va cruzado: el coche deja de meterse más (si no, haría trompos sin parar)
		var cruzado := atan2(absf(vl), maxf(3.0, absf(vf)))
		if vl * -giro < 0.0:
			max_rate *= 1.0 - 0.85 * smoothstep(0.25, 0.75, cruzado)
	max_rate *= float(st.get("giro_k", 1.0))
	var sentido_mov := 1.0 if vf >= 0.0 else -1.0
	var objetivo := -giro_ef * max_rate * clampf(v / 2.0, 0.0, 1.0) * sentido_mov
	# ancla de arena: frenando a fondo y girando, el coche pivota en seco
	if bool(st.get("ancla_giro", false)) and freno > 0.6 and absf(giro) > 0.3 and v > 4.0:
		objetivo *= 2.4
		vel.x *= 1.0 - 0.6 * dt
		vel.z *= 1.0 - 0.6 * dt
	yaw_rate = lerpf(yaw_rate, objetivo, minf(1.0, resp * dt))
	if cambiando_t > 0.0:
		yaw_rate = 0.0
	yaw += (yaw_rate + trompo) * dt
	trompo *= exp(-3.5 * dt)
	var iba := fwd * vf + lat * vl
	fwd = adelante()
	lat = izquierda()
	if es_jugador:
		# inercia: al girar el morro el coche sigue yendo hacia donde iba, y son las ruedas las que tiran de él
		# (antes la velocidad giraba con el coche, como si fuera sobre raíles)
		vf = iba.dot(fwd)
		vl = iba.dot(lat)

	# agarre lateral
	var agarre := 1.5 + 3.0 * grip + 6.0 * carga
	if es_jugador:
		# el agarre de lado tiene tope: si le pides más (o frenas a fondo girando) la zaga se va y derrapa de verdad
		var tope_lat := (clampf(grip, 0.2, 2.5) * 1.28 + 4.0 * carga) * G
		if v > 7.0 and freno > 0.3 and absf(giro) > 0.35:
			tope_lat *= 1.0 - 0.5 * freno
		var quita := vl * (1.0 - exp(-agarre * (1.0 - 0.45 * s) * dt * 2.0))
		vl -= clampf(quita, -tope_lat * dt, tope_lat * dt)
		if absf(vl) > 2.5:
			vf -= signf(vf) * minf(absf(vf), absf(vl) * 0.35 * dt)      # arrastrar goma frena
	else:
		vl *= exp(-agarre * (1.0 - 0.45 * s) * dt * 2.0)
	derrape = lerpf(derrape, absf(vl), minf(1.0, dt * 10.0))
	lat_acel = vf * yaw_rate
	if es_jugador:
		# lo que vuelca es la fuerza de las ruedas, y esa tiene tope: resbalando no se vuelca
		var maximo := (clampf(grip, 0.2, 2.5) * 1.28 + 4.0 * carga) * G
		lat_acel = clampf(lat_acel, -maximo, maximo)
	if en_linea:
		_tumbada = lerpf(_tumbada, clampf(-atan(lat_acel / G), -0.95, 0.95), minf(1.0, dt * 6.0))

	# viento lateral
	var empuje := Vector3(viento.x, 0.0, viento.y) * (0.03 * float(st["viento_k"]))
	var vh := fwd * vf + lat * vl + empuje * dt
	vel.x = vh.x
	vel.z = vh.z

	# vertical: sigue el suelo salvo que el suelo "caiga" más rápido que la gravedad (saltos)
	var nx := pos.x + vel.x * dt
	var nz := pos.z + vel.z * dt
	var h2 := t.altura(nx, nz, pos.y)
	# pared (desfiladero, grieta, montaña): no se trepa, se rebota
	var paso := Vector2(vel.x, vel.z).length() * dt
	var tope_pared := maxf(1.6, paso * 4.0) if bool(st.get("trepa", false)) else (maxf(0.9, paso * 2.2) if float(st.get("pend_k", 1.0)) < 0.9 else maxf(0.45, paso * 1.3))
	if arana:
		# a cuatro… a ocho patas: por una pared avanza lo que da de sí la superficie, no de golpe
		var sube_max := clampf(paso * 1.3, 7.0 * dt, 45.0 * dt)
		if absf(h2 - h) > maxf(sube_max, paso * 1.3) and (h - h2 < 8.0 or t.torre.is_empty()):
			var k0 := 0.0
			var k1 := 1.0
			for _i in 7:
				var km := (k0 + k1) * 0.5
				if absf(t.altura(pos.x + vel.x * dt * km, pos.z + vel.z * dt * km, pos.y) - h) > sube_max:
					k1 = km
				else:
					k0 = km
			nx = pos.x + vel.x * dt * k1
			nz = pos.z + vel.z * dt * k1
			h2 = t.altura(nx, nz, pos.y)
		tope_pared = INF
	if h2 - h > tope_pared or not t.plano and (t.tramos.choca_barrera(pos.x, pos.z, nx, nz) or t.choca_hito(nx, nz)):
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
	if h - h2 > 8.0 and not t.torre.is_empty():          # se acaba el puente roto de la torre: debajo no hay nada en 900 m
		en_suelo = false
		vel.y = vy_aire
		pos.y += vy_aire * dt
	elif vy_aire > vy_suelo + 2.0 and v > 4.0 and not pegado():
		en_suelo = false
		# los muelles suman un empujón, no multiplican (con tres piezas de salto la gente acababa a 40 m de altura)
		vel.y = vy_aire + (clampf(vy_aire * float(st.get("salto", 0.0)), 0.0, 4.5) if vy_aire > 0.0 else 0.0)
		if not es_jugador:
			vel.y = minf(vel.y, 11.0)
		pos.y = h2 + 0.02
		if es_jugador:
			# sigue girando como venía (una rampa lo levanta de morro) y, mientras el eje de atrás aún pisa, el morro cae:
			# cuanto más despacio y más largo es el coche, más tiempo cae
			var cae := _caida_morro() * batalla * 0.5 / v * 0.7
			giro_aire = lat * (clampf(cae, 0.0, 1.0) - clampf(_vel_cabeceo, -1.4, 1.2) * 0.8) + fwd * clampf(-lat_acel * 0.012, -0.25, 0.25)
		else:
			giro_aire = lat * (0.25 + 0.04 * v / 10.0)
	else:
		vel.y = vy_pend
		pos.y = h2
		# baches de la hamada
		if m4.w > 0.6 and v > 15.0 and randf() < m4.w * dt * v / 40.0:
			golpe = maxf(golpe, 0.25)

	# vuelcos por curva y por ladera
	var umbral: float = float(st["umbral_vuelco"]) + carga * 6.0
	if es_jugador:
		umbral += 9.0          # antes de volcar, derrapa: da tiempo a corregir
	var lado_pend := h_lat - h
	if absf(lat_acel) > umbral and v > 3.0:
		vuelco += signf(lat_acel) * (absf(lat_acel) - umbral) * dt * (0.38 if es_jugador else 0.9)
		if aviso_t <= 0.0:
			avisar("¡A DOS RUEDAS!", 0.6)
	elif absf(lado_pend) > 0.72 + 0.12 * float(st["antivuelco"]) + ladera_k and absf(lado_pend) < 1.15:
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


## rad/s² con que baja el morro si el eje de delante se queda en el aire (un coche corto cae antes que un autobús)
func _caida_morro() -> float:
	var a := batalla * 0.5
	var k2 := (semi + radio_c) * (semi + radio_c) * 0.36 + 0.15
	return G * a / (k2 + a * a)


## El coche descansa en la recta más alta que pasa por dos de sus ejes con el centro en medio: en una cresta se balancea
## sobre el eje que toca, un autobús hace de puente y un 8x8 reparte. Guarda la pendiente y lo que sube o baja el centro.
func _apoyar(t: Terreno, fwd: Vector3, h: float) -> void:
	var hs := PackedFloat32Array()
	for z in ejes:
		var mk := 1.3 if not arana else 6.0
		hs.push_back(h + clampf(t.altura(pos.x + fwd.x * z, pos.z + fwd.z * z, pos.y) - h, -mk * absf(z) - 0.3, mk * absf(z) + 0.3))
	var mejor := -INF
	var pend := 0.0
	for i in ejes.size():
		if ejes[i] < 0.0:
			continue
		for j in ejes.size():
			if ejes[j] >= 0.0:
				continue
			var p := (hs[i] - hs[j]) / (ejes[i] - ejes[j])
			var y0 := hs[j] - ejes[j] * p
			if y0 > mejor:
				mejor = y0
				pend = p
	if mejor == -INF:
		apoyo = 0.0
		_pend_ejes = 0.0
		return
	_pend_ejes = clampf(pend, -1.5, 1.5) if not arana else clampf(pend, -5.0, 5.0)
	apoyo = clampf(mejor - h, -0.35, maxf(0.6, batalla * 0.12))


func _orientar() -> void:
	var f := adelante()
	var up := normal_suelo
	if up.y < 0.92 and bool(st.get("barco", false)):
		# el barco va flotando: en las cuestas de verdad mete el casco en la arena en vez de empinarse
		var pl := Vector2(up.x, up.z).normalized() * 0.392
		up = Vector3(pl.x, 0.92, pl.y)
	elif bool(st.get("camina", false)):
		up = up.lerp(Vector3.UP, 0.75).normalized()          # anda derecho: las piernas se adaptan al suelo
	var x := up.cross(f).normalized()
	var z := x.cross(up).normalized()
	# un coche se tumba hacia fuera de la curva; una moto, hacia dentro
	var inclin := clampf(lat_acel * 0.014, -0.12, 0.12) + vuelco * 0.9
	if en_linea:
		inclin = _tumbada + vuelco * 0.9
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
	if cohete_on:
		var fc := Vector3(base.z.x, 0.0, base.z.z).normalized()
		var ec := empuje_cohete()
		vel.x += fc.x * ec * 0.85 * dt
		vel.z += fc.z * ec * 0.85 * dt
		if bool(st.get("camina", false)):
			# mochila: sostiene mientras das gas, y se gira como un avión
			if gas > 0.1:
				vel.y = minf(vel.y + (G + 7.0) * dt, clampf((14.0 - (pos.y - t.altura(pos.x, pos.z, pos.y))) * 0.9, -3.0, 7.0))
			suave = true          # aterriza de pie
			var vg := Vector2(vel.x, vel.z).rotated(giro * 1.1 * dt)
			vel.x = vg.x
			vel.z = vg.y
			giro_aire *= exp(-6.0 * dt)
			var recto := Basis(Vector3.UP, atan2(vel.x, vel.z) if vg.length() > 3.0 else yaw)
			base = base.orthonormalized().slerp(recto, minf(1.0, 3.0 * dt))
		else:
			vel.y += maxf(0.0, base.z.y) * ec * 0.6 * dt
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
	if pos.y < t.altura(pos.x, pos.z, pos.y) - 1.2:
		# se mete de lado en una pared (no ha llegado al otro lado de la grieta)
		pos.x -= vel.x * dt
		pos.z -= vel.z * dt
		_chocar_pared(t, pos.x + vel.x * dt, pos.z + vel.z * dt)
	var gl := giro_aire.length()
	if gl > 0.01:
		base = Basis(giro_aire / gl, gl * dt) * base
		base = base.orthonormalized()
	if es_jugador and not volando:
		_equilibrio_aire(dt)
	elif not es_jugador and levantado <= 0.0:
		# los rivales también caen como una flecha: antes acababan volando de pie, con el morro al cielo
		var z := Vector3(vel.x, clampf(vel.y, -14.0, 14.0) * 0.7, vel.z)
		if z.length_squared() > 9.0:
			z = z.normalized()
			var x := Vector3.UP.cross(z).normalized()
			if base.z.dot(z) > -0.7:
				base = base.orthonormalized().slerp(Basis(x, z.cross(x), z), minf(1.0, dt * 1.8))
				giro_aire *= exp(-2.5 * dt)
	giro_aire *= exp(-(0.7 if es_jugador else 0.25) * dt)
	# cometa: en el aire se puede girar el coche
	var ag := float(st.get("aire_giro", 0.0))
	if ag > 0.0 and absf(giro) > 0.05:
		base = Basis(Vector3.UP, -giro * ag * 1.6 * dt) * base
	var f := base.z
	if Vector2(f.x, f.z).length() > 0.1:
		yaw = atan2(f.x, f.z)
	rpm = lerpf(rpm, (1.0 if gas > 0.1 else 0.3) if motor_on else 0.0, dt * 4.0)
	var h := t.altura(pos.x, pos.z, pos.y)
	if pos.y <= h:
		pos.y = h
		_aterrizar(t, -vel.y)


## En el aire el coche es una veleta: el morro sigue la trayectoria. Gas y freno lo mueven (las ruedas girando
## empujan al revés): gas = morro arriba, freno = morro abajo, y la dirección lo ladea un poco.
func _equilibrio_aire(dt: float) -> void:
	var vh := Vector2(vel.x, vel.z).length()
	var traza := atan2(vel.y, maxf(vh, 3.0)) * 0.75
	var morro := asin(clampf(base.z.y, -1.0, 1.0))
	var boca_abajo := base.y.y < 0.1
	if not boca_abajo:
		var veleta := 1.2 + 2.2 * float(st["carga"]) + vh * 0.02
		giro_aire -= base.x * (traza - morro) * veleta * dt
		giro_aire -= base.z * base.x.y * 1.1 * dt
		giro_aire -= base.x * giro_aire.dot(base.x) * minf(1.0, 1.7 * dt)
	var ruedas_k := clampf(1000.0 / maxf(300.0, masa_kg()), 0.25, 1.5) * (2.4 if en_linea else 1.15)
	giro_aire += base.x * (freno - gas * 0.55) * ruedas_k * dt
	giro_aire += Vector3.UP * -giro * 0.5 * dt


func _aterrizar(t: Terreno, impacto: float) -> void:
	if blindado_t > 0.0 or t.neon or bool(st.get("recta", false)):          # en la recta se vuela en cada loma: caer no puede costar la carrera
		impacto = minf(impacto, 3.0)
	var n := t.normal(pos.x, pos.z, pos.y)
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
	if impacto > 2.5:
		suena("aterriza", clampf(impacto / 11.0, 0.2, 1.0))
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
	var b_aire := base
	_orientar()
	# cae como venga: lo que le falta para asentarse se lo come la suspensión en vez de enderezarse de golpe
	var dif := base.inverse() * b_aire
	resto_cab = clampf(-dif.z.y, -0.55, 0.55)
	resto_bal = clampf(dif.x.y, -0.5, 0.5)
	if es_jugador and not suave and impacto > 3.5:
		# rebota: con buenos amortiguadores casi nada; si cae de un eje, el otro da el latigazo
		var bote := clampf(0.3 - 0.04 * float(st["susp"]), 0.05, 0.3) * impacto
		if bote > 0.9:
			en_suelo = false
			vel.y = minf(bote, 4.5)
			pos.y += 0.03
			giro_aire = izquierda() * clampf(-resto_cab * 2.6, -1.3, 1.3)
			resto_cab *= 0.4


func _chocar_pared(t: Terreno, x: float, z: float) -> void:
	var gx := t.altura(x + 1.0, z, pos.y) - t.altura(x - 1.0, z, pos.y)
	var gz := t.altura(x, z + 1.0, pos.y) - t.altura(x, z - 1.0, pos.y)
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
			if trio != null or familia >= 0:
				pared_v = maxf(pared_v, imp)
			golpe = maxf(golpe, clampf(imp / 20.0, 0.3, 1.0))
			golpe_dir = Vector3(-n.x, 0.0, -n.y)
			danar((imp - 9.0) * 0.08, Vector3(-n.x, 0.0, -n.y), 0.25)
			if aviso_t <= 0.0:
				avisar("¡PARED!", 0.7)
		v *= 0.85
	vel.x = v.x
	vel.z = v.y


func volcar() -> void:
	if via >= 0 or cae or blindado_t > 0.0 or bool(st.get("neon", false)):
		return
	if volcado_t > 0.0:
		return
	if trio != null or familia >= 0:          # da la vuelta de campana y cae de pie, pero tocado: a la segunda revienta (Trio.gd)
		tumbos += 1
		vuelco = 0.0
		atasco = 0.0
		en_suelo = true
		vel *= 0.55
		vel.y = 0.0
		golpe = 0.9
		_orientar()
		return
	if bool(st.get("barco", false)):
		vuelco = 0.0          # insumergible
		return
	if str(st.get("energia", "")) == "vapor" and not caldera_rota and en_suelo:
		caldera_rota = true
		danar(2.5)
		vel *= 0.3
		lanzar(Vector3(randf_range(-4, 4), 17.0, randf_range(-4, 4)), Vector3(randf_range(-4, 4), randf_range(-3, 3), randf_range(-4, 4)), "")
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
	if t.altura(pos.x + vel.x * dt, pos.z + vel.z * dt, pos.y) > pos.y + 1.0:
		vel.x = 0.0
		vel.z = 0.0
	pos.x += vel.x * dt
	pos.z += vel.z * dt
	pos.y = t.altura(pos.x, pos.z, pos.y)
	vf = 0.0
	rpm = lerpf(rpm, 0.1, dt * 3.0)
	var up := t.normal(pos.x, pos.z, pos.y)
	var f := adelante()
	var x := up.cross(f).normalized()
	base = Basis(x, up, x.cross(up).normalized()) * Basis(Vector3(0, 0, 1), PI)
	if volcado_t <= 0.0:
		vel = Vector3.ZERO
		yaw_rate = 0.0
		normal_suelo = up
		if up.y < 0.8:
			yaw = atan2(up.x, up.z)          # en una ladera, de morro cuesta abajo: atravesado volvería a volcar
		_orientar()
		avisar("¡A seguir!", 0.8)


func lanzar(impulso: Vector3, giro_extra: Vector3, texto := "¡VUELAS!") -> void:
	if via >= 0 or cae:
		return
	if volcado_t > 0.0 or rebobina_t > 0.0:
		return
	if bool(st.get("barco", false)):
		# al barco lo que explota debajo solo lo mece
		golpe = maxf(golpe, 0.5)
		vel.x += impulso.x * 0.12
		vel.z += impulso.z * 0.12
		resto_bal += clampf(giro_extra.z * 0.03, -0.06, 0.06)
		avisar("¡TODO A BABOR!", 0.9)
		return
	# a los que pesan muchas toneladas cuesta levantarlos
	var kp := clampf(sqrt(5000.0 / maxf(5000.0, masa_kg())), 0.4, 1.0)
	en_suelo = false
	vel += impulso * kp
	giro_aire += giro_extra * kp
	levantado = 2.0
	pos.y += 0.05
	avisar(texto, 1.4)


var _mudo_f := -1

## Un sonido de la carpeta sonido/ (sin el "s_"). Los pitidos de este mismo paso sobran
func suena(id: String, vol := 1.0, tono := 1.0) -> void:
	if id == "":
		return
	_mudo_f = Engine.get_physics_frames()
	if jugador >= 0 and not remoto and sonidos.size() < 30:
		sonidos.append([id, vol, tono])


## Qué suena al usar cada cacharro y al recibir cada cosa
const SON_CACH := {"tostadora": "muelle", "microondas": "campana", "roomba": "robo", "vater": "salpica", "tendedero": "paraca", "piano": "yunque", "levadura": "gigante", "sabana": "fantasma", "cambiazo": "cambiazo",
	"meteorito": "aviso_misil", "frio": "hielo", "extintor": "vapor", "vacas": "vaca", "gallinas": "gallina", "tartas": "splat", "guante": "muelle", "yunque": "clic", "encoge": "encoge", "agujero": "agujero", "disco": "campana", "rayo": "rayo", "martillo": "clic"}
const SON_RECIBE := {"piel": "derrapa", "batido": "splat", "pizza": "splat", "farolillo": "explosion2", "loncha": "splat", "campanazo": "campana", "bocinazo": "claxon", "vendaval": "vapor", "pulso": "encoge", "castana": "golpe1", "garrafa": "salpica", "chapa": "choque", "portazo": "golpe2", "trompazo": "golpe3", "colmillada": "golpe3", "apisonado": "yunque", "musicazo": "campana", "rampazo": "muelle", "bocata": "splat", "horquilla": "gancho", "remazo": "salpica", "rodete": "choque", "caja": "golpe2", "fardo": "golpe1", "atropello": "claxon", "topetazo": "muelle", "sandia": "splat", "harina": "splat", "fumigado": "vapor", "refresco": "salpica", "cerdo": "cerdo", "noria": "choque", "sumo": "aterriza", "grua": "gancho", "taladro": "choque", "bendito": "coro", "robo_gas": "robo", "robo_rueda": "robo", "botin_gas": "cobro", "botin_rueda": "herramienta", "misil": "choque", "temblor": "aterriza", "hielo": "hielo", "balas": "chispa", "bolazo": "golpe3", "te": "salpica", "escupe": "agujero", "carrito": "golpe2", "abuelo": "golf", "metralla": "golpe2", "vaca": "vaca", "gallina": "gallina",
	"tarta": "splat", "col": "splat", "piano": "yunque", "yunque": "yunque", "guante": "golpe3", "encoge": "encoge", "calambre": "rayo", "charco": "salpica", "tostada": "splat", "clavos": "reventon", "perfora": "reventon", "escopeta": "reventon", "pinchos": "reventon",
	"arpon": "gancho", "aceite": "derrapa", "bomba": "explosion3", "mina": "explosion3", "disco": "campana", "apagon": "encoge", "humo": "vapor", "escobazo": "golpe1"}


## Apunta un pitido para Audio (solo suenan los coches de los jugadores de este aparato)
func _son(f: float, t: float, retraso: float) -> void:
	if _mudo_f == Engine.get_physics_frames():
		return          # ya ha sonado el efecto de verdad
	if jugador >= 0 and not remoto and sonidos.size() < 30:
		sonidos.append([f, t, retraso])


func boing() -> void:
	suena("muelle", 0.8)
	if aviso_t <= 0.4:
		avisar("¡BOING!", 0.7)
	_son(180.0, 0.05, 0.0)
	_son(260.0, 0.05, 0.05)
	_son(390.0, 0.07, 0.1)


## Efectos de las armas y de los cacharros
const REBOTAN := ["clavos", "perfora", "escopeta", "arpon", "tostada", "mina", "bomba", "col", "vaca", "piano", "gallina"]

## Bajo la cúpula el techo no espera a nadie: hasta un ciclomotor pasa de 120 (y el que corre, corre más)
func para_tumba() -> void:
	if bool(st.get("tumba", false)):
		return
	st["tumba"] = true
	var t0 := float(st["top_caja"])
	var tope := maxf(t0, 33.0 + 0.45 * t0)
	var kg := float(st["masa_kg"])
	var p0 := float(st["hp"]) * 634.0 / maxf(80.0, kg)          # W/kg
	var p := maxf(p0, 85.0 + 0.55 * p0)
	st["hp"] = p * kg / 634.0
	if tope > t0:
		st["top_caja"] = tope
		st["top"] = maxf(tope, float(st["top"]))
		st["top_kmh"] = float(st["top"]) * 3.6
	st["cda"] = minf(float(st["cda"]), 0.5 * p * kg / (0.6 * tope * tope * tope))
	st["grip_duro"] = clampf(float(st["grip_duro"]) * 1.12, 1.15, 3.0)
	st["grip_arena"] = maxf(float(st["grip_arena"]), float(st["grip_duro"]) * 0.95)
	st["umbral_vuelco"] = maxf(17.0, float(st["umbral_vuelco"]) * 1.5)
	st["giro_resp"] = maxf(3.5, float(st["giro_resp"]))
	st["vel_rueda"] = maxf(float(st["vel_rueda"]), tope * 1.45)          # siempre girando: que las ruedas aguanten
	st["desgaste_k"] = float(st["desgaste_k"]) * 0.4
	# un depósito da para la carrera entera
	st["consumo"] = minf(float(st["consumo"]) * 0.24, float(st["deposito"]) / 260.0 / sqrt(maxf(0.3, (kg + Datos.peso_combustible(float(st["deposito"]), float(st.get("kg_litro", 0.75)))) / 1000.0)))


## En el circuito manda la pista: imanes en vez de arena, y hasta el más lento pasa de 400 km/h (pero el que corre, corre más)
func para_neon() -> void:
	if bool(st.get("neon", false)):
		return
	st["neon"] = true
	var t0 := clampf(float(st["top_caja"]), 14.0, 170.0)
	var tope := 92.0 + 0.55 * t0
	var kg := float(st["masa_kg"])
	var p := 250.0 + 0.5 * clampf(float(st["hp"]) * 634.0 / maxf(300.0, kg), 0.0, 1600.0)      # W/kg
	st["hp"] = p * kg / 634.0
	st["top_caja"] = tope
	st["top"] = tope
	st["top_kmh"] = tope * 3.6
	st["cda"] = 0.5 * p * kg / (0.6 * tope * tope * tope)
	st["grip_duro"] = clampf(float(st["grip_duro"]) * 1.5, 1.9, 3.0)
	st["grip_arena"] = st["grip_duro"]
	st["umbral_vuelco"] = 900.0
	st["baile"] = 0.0
	st["viento_k"] = 0.0
	st["salto"] = 0.0
	st["arena"] = 0.0
	st["giro_k"] = clampf(float(st.get("giro_k", 1.0)), 0.9, 1.3)
	st["giro_resp"] = maxf(4.5, float(st["giro_resp"]))
	# con el depósito lleno se aguanta un minuto a fondo; el resto, en las bandas de recarga
	st["consumo"] = minf(float(st["consumo"]) * 0.45, float(st["deposito"]) / 62.0 / sqrt(maxf(0.3, (kg + Datos.peso_combustible(float(st["deposito"]), float(st.get("kg_litro", 0.75)))) / 1000.0)))
	st["calor_k"] = float(st.get("calor_k", 1.0)) * 0.6
	if golf != null:
		golf.fase = "libre"
		golf.en_carro = true


## Circuito de neón: su sitio en llano mientras se dibuja doblado [pos, vel, base, yaw, normal] y el doblado, por si no se mueve
var ll: Array = [Vector3.ZERO, Vector3.ZERO, Basis(), 0.0, Vector3.UP]
var ll_m: Array = [Vector3.INF, Vector3.ZERO, Basis(), 0.0, Vector3.UP]
var ll_ok := false
var ll_vuelta := 0
var ll_pad := 0.0               # empujón de una flecha
var ll_toca := 0.0              # rozando la barrera
var ll_recarga := 0.0
var ll_z := 0.0
var ll_t0 := 0.0
var ll_mejor := 0.0
var ia_x := 0.0


func recibir(efecto: String, extra := Vector3.ZERO) -> void:
	if rebobina_t > 0.0 or fantasma_t > 0.0:
		return
	if SON_RECIBE.has(efecto) and SON_RECIBE[efecto] != "derrapa":
		suena(SON_RECIBE[efecto], 0.9)
	if bool(st.get("caparazon", false)) and efecto in REBOTAN:
		golpe = maxf(golpe, 0.5)
		avisar("¡REBOTA EN EL CAPARAZÓN!", 0.9)
		_son(880.0, 0.05, 0.0)
		_son(1320.0, 0.09, 0.05)
		return
	match efecto:
		"vaca":
			lanzar(Vector3(0, 6.0, 0) + extra, Vector3(randf_range(-2.5, 2.5), randf_range(-2, 2), randf_range(-2.5, 2.5)), "¡UNA VACA!")
			danar(1.2)
			for k in 5:
				_son(240.0 - k * 14.0, 0.12, k * 0.09)
		"gallina":
			vel.x *= 0.82
			vel.z *= 0.82
			lento_t = maxf(lento_t, 0.7)
			confuso_t = maxf(confuso_t, 1.6)
			yaw_rate += randf_range(-1.4, 1.4)
			avisar("¡GALLINAS!", 0.8)
			for k in 3:
				_son(randf_range(900.0, 1500.0), 0.05, k * 0.06)
		"tarta":
			vel.x *= 0.88
			vel.z *= 0.88
			confuso_t = maxf(confuso_t, 2.6)
			tapado = "tartas"
			tapado_t = 3.2
			avisar("¡TARTAZO!", 1.0)
			_son(180.0, 0.12, 0.0)
		"guante":
			lanzar(Vector3(0, 4.5, 0) + extra, Vector3(randf_range(-2, 2), randf_range(-3, 3), randf_range(-2, 2)), "¡GANCHO DE DERECHA!")
			danar(0.9)
			_son(110.0, 0.12, 0.0)
		"yunque":
			aplasta_t = 5.0
			vel.x *= 0.35
			vel.z *= 0.35
			lento_t = 0.8
			golpe = 1.0
			danar(1.0)
			avisar("¡YUNQUE!", 1.4)
			_son(1400.0, 0.3, 0.0)
		"encoge":
			encoge_t = 8.0
			avisar("¡HAS ENCOGIDO!", 1.4)
			for k in 8:
				_son(500.0 + 160.0 * k, 0.05, k * 0.05)
		"disco":
			if baila_t <= 0.0:
				avisar("¡A BAILAR!", 1.4)
			baila_t = maxf(baila_t, 1.2)
		"succion":
			vel.x += extra.x
			vel.z += extra.z
			lento_t = 0.0
			if en_suelo and es_jugador and aviso_t <= 0.0:
				avisar("¡TE TRAGA!", 0.5)
		"escupe":
			lanzar(Vector3(0, 9.5, 0) + extra, Vector3(randf_range(-3, 3), randf_range(-3, 3), randf_range(-3, 3)), "¡ESCUPIDO!")
		"te":
			vel.x *= 0.93
			vel.z *= 0.93
			lento_t = maxf(lento_t, 0.5)
			temp = minf(1.3, temp + 0.05)
			confuso_t = maxf(confuso_t, 0.8)
			if aviso_t <= 0.0:
				avisar("¡QUEMA!", 0.6)
		"cerdo":
			lanzar(Vector3(0, 5.0, 0) + extra, Vector3(randf_range(-2.4, 2.4), randf_range(-2.4, 2.4), randf_range(-2.4, 2.4)), "¡OIIINK!  TE HA PILLADO UN CERDO")
			danar(0.9, -extra)
		"noria":
			lanzar(Vector3(0, 7.5, 0) + extra, Vector3(randf_range(-3, 3), randf_range(-2, 2), randf_range(-3, 3)), "¡UNA NORIA!")
			danar(1.6, -extra)
		"sumo":
			lanzar(extra, Vector3(randf_range(-2.0, 2.0), randf_range(-1.5, 1.5), randf_range(-2.0, 2.0)), "¡PISOTÓN DE SUMO!")
			danar(0.5)
		"topetazo":
			lanzar(extra, Vector3(randf_range(-1.2, 1.2), randf_range(-3.0, 3.0), randf_range(-1.2, 1.2)), "¡AUTOCHOQUE!")
			danar(0.25)
		"sandia":
			vel.x *= 0.78
			vel.z *= 0.78
			yaw_rate += 2.6 if randf() < 0.5 else -2.6
			confuso_t = maxf(confuso_t, 1.3)
			golpe = maxf(golpe, 0.4)
			avisar("¡SANDIAZO!", 1.0)
			_son(140.0, 0.12, 0.0)
		"harina":
			vel.x *= 0.95
			vel.z *= 0.95
			confuso_t = maxf(confuso_t, 1.2)
			if tapado_t <= 0.3:
				tapado = "tartas"
			tapado_t = maxf(tapado_t, 1.6)
			if aviso_t <= 0.0:
				avisar("¡HARINA!", 0.9)
		"fumigado":
			vel.x *= 0.94
			vel.z *= 0.94
			lento_t = maxf(lento_t, 0.6)
			confuso_t = maxf(confuso_t, 0.9)
			if aviso_t <= 0.0:
				avisar("¡COF, COF!", 0.8)
		"refresco":
			lanzar(Vector3(0, 5.0, 0) + extra, Vector3(randf_range(-2, 2), randf_range(-3, 3), randf_range(-2, 2)), "¡REFRESCADO!")
			danar(0.6)
			tapado = "tartas"
			tapado_t = maxf(tapado_t, 1.4)
		"grua":
			lanzar(extra, Vector3(randf_range(-2.0, 2.0), randf_range(-2.0, 2.0), randf_range(-1.5, 1.5)), "¡TE HA PILLADO LA GRÚA!")
			danar(0.4)
		"piel":
			yaw_rate += 8.0 if randf() < 0.5 else -8.0
			confuso_t = maxf(confuso_t, 1.3)
			golpe = maxf(golpe, 0.3)
			avisar("¡PLATANAZO!", 1.2)
		"batido", "loncha":
			vel.x *= 0.92
			vel.z *= 0.92
			confuso_t = maxf(confuso_t, 0.8)
			tapado = efecto + "_luna"
			tapado_t = 3.2 if efecto == "batido" else 2.4
			avisar("¡BATIDAZO!" if efecto == "batido" else ["¡CON TODO!", "¡SALSA BLANCA!", "¡KEBABAZO!"][randi() % 3], 1.0)
		"pizza":
			vel.x *= 0.85
			vel.z *= 0.85
			confuso_t = maxf(confuso_t, 1.0)
			tapado = "pizza_luna"
			tapado_t = 2.8
			golpe = maxf(golpe, 0.4)
			danar(0.2)
			avisar("¡PIZZA!", 1.0)
		"farolillo":
			lanzar(Vector3(0, 5.2, 0) + extra, Vector3(randf_range(-1.8, 1.8), randf_range(-3.0, 3.0), randf_range(-1.8, 1.8)), "¡FAROLAZO!")
			temp += 0.12
			danar(0.7)
		"hambre":
			vel.x *= 0.84
			vel.z *= 0.84
			lento_t = maxf(lento_t, 0.7)
			avisar(["¡QUÉ BIEN HUELE!", "¡PONME UNO!", "¡ESO ME LO COMO!"][randi() % 3], 1.0)
		"campanazo":
			vel.x *= 0.6
			vel.z *= 0.6
			confuso_t = maxf(confuso_t, 2.4)
			golpe = maxf(golpe, 0.4)
			avisar("¡TE ZUMBAN LOS OÍDOS!", 1.6)
		"bocinazo":
			vel += extra
			golpe = maxf(golpe, 0.3)
			yaw_rate += 1.6 * signf(extra.dot(izquierda()))
			avisar("¡QUE TE QUITES!", 1.0)
		"vendaval":
			lanzar(extra, Vector3(randf_range(-1.6, 1.6), randf_range(-3.0, 3.0), randf_range(-1.6, 1.6)), "¡SE TE LLEVA EL VIENTO!")
		"pulso":
			apagon_t = 2.0
			motor_on = false
			avisar("¡PULSO!  motor apagado", 1.4)
		"castana":
			temp += 0.075
			vel.x *= 0.96
			vel.z *= 0.96
			golpe = maxf(golpe, 0.18)
			danar(0.08)
			if aviso_t <= 0.0:
				avisar(["¡QUEMA!", "¡CASTAÑAZO!", "¡CALENTITA!"][randi() % 3], 0.6)
		"garrafa":
			yaw_rate += 4.2 if randf() < 0.5 else -4.2
			confuso_t = maxf(confuso_t, 1.0)
			golpe = maxf(golpe, 0.35)
			danar(0.2)
			avisar("¡GARRAFAZO!", 1.0)
		"chapa":
			lanzar(Vector3(0, 4.2, 0) + extra, Vector3(randf_range(-1.6, 1.6), randf_range(-2.6, 2.6), randf_range(-2.0, 2.0)), "¡CHAPA!")
			danar(0.8, -extra)
		"portazo":
			lanzar(extra, Vector3(randf_range(-1.0, 1.0), randf_range(-2.5, 2.5), randf_range(-2.6, 2.6)), "¡PORTAZO!")
			danar(0.6)
		"horquilla":
			lanzar(extra, Vector3(randf_range(-3.0, -1.6), randf_range(-1.2, 1.2), randf_range(-1.2, 1.2)), "¡AL PALÉ!")
			danar(0.5)
		"remazo":
			lanzar(extra, Vector3(randf_range(-1.5, 1.5), randf_range(-2.5, 2.5), randf_range(-2.0, 2.0)), "¡REMAZO!")
			danar(0.35)
		"trompazo":
			lanzar(extra, Vector3(randf_range(-1.5, 1.5), randf_range(-3.0, 3.0), randf_range(-2.4, 2.4)), "¡TROMPAZO!")
			danar(0.6)
		"colmillada":
			lanzar(extra, Vector3(randf_range(-3.0, -1.4), randf_range(-1.5, 1.5), randf_range(-1.8, 1.8)), "¡A LOS COLMILLOS!")
			danar(0.9)
		"apisonado":
			vel.x = vel.x * 0.25 + extra.x
			vel.z = vel.z * 0.25 + extra.z
			confuso_t = maxf(confuso_t, 1.2)
			golpe = maxf(golpe, 0.8)
			danar(1.1)
			avisar("¡TE HA PLANCHADO!", 1.3)
		"musicazo":
			lanzar(extra, Vector3(randf_range(-1.2, 1.2), randf_range(-3.0, 3.0), randf_range(-1.6, 1.6)), ["¡TEMAZO!", "¡SUBIDÓN!", "¡QUE NO PARE!"][randi() % 3])
			danar(0.3)
		"rampazo":
			lanzar(extra, Vector3(randf_range(-4.0, -2.0), randf_range(-0.8, 0.8), randf_range(-1.5, 1.5)), "¡POR LA RAMPA!")
			danar(0.4)
		"bocata":
			vel.x *= 0.55
			vel.z *= 0.55
			confuso_t = maxf(confuso_t, 1.6)
			golpe = maxf(golpe, 0.35)
			avisar(["¡PUES ESTÁ BUENO!", "¡DE MORTADELA!", "¡BOCATAZO!"][randi() % 3], 1.2)
		"rodete":
			lanzar(extra, Vector3(randf_range(-3.0, 3.0), randf_range(-2.0, 2.0), randf_range(-3.0, 3.0)), "¡TE HA RECOGIDO LA GIGANTA!")
			danar(1.0)
		"caja":
			lanzar(Vector3(0, 4.8, 0) + extra, Vector3(randf_range(-2.0, 2.0), randf_range(-2.5, 2.5), randf_range(-2.0, 2.0)), ["¡ERAN YUNQUES!", "¡FRÁGIL!", "¡CAJAZO!"][randi() % 3])
			danar(0.7, -extra)
		"fardo":
			vel.x *= 0.62
			vel.z *= 0.62
			yaw_rate += 5.2 if randf() < 0.5 else -5.2
			confuso_t = maxf(confuso_t, 1.5)
			golpe = maxf(golpe, 0.5)
			danar(0.3)
			avisar("¡TE HAS COMIDO UN FARDO!", 1.1)
		"atropello":
			lanzar(Vector3(0, 5.6, 0) + extra, Vector3(randf_range(-2.4, 2.4), randf_range(-2.0, 2.0), randf_range(-2.4, 2.4)), "¡ATROPELLADO!")
			danar(1.0, -extra)
		"taladro":
			lanzar(extra, Vector3(randf_range(-1.5, 1.5), randf_range(-2.5, 2.5), randf_range(-3.0, 3.0)), "¡TALADRADO!")
			danar(0.9)
			if not bool(st.get("sin_ruedas", false)):
				ruedas_dano[randi() % ruedas_dano.size()] = 1.0
		"respeto":
			vel.x *= 0.80
			vel.z *= 0.80
			lento_t = maxf(lento_t, 0.55)
			if es_jugador and aviso_t <= 0.1:
				avisar("UN RESPETO, QUE PASA LA VIRGEN", 1.2)
		"bolazo":
			lanzar(Vector3(0, 5.2, 0) + extra, Vector3(randf_range(-2.6, 2.6), randf_range(-2, 2), randf_range(-2.6, 2.6)), "¡BOLAZO DE PIEDRA!")
			danar(1.3, -extra)
		"misil":
			# un cuarto del depósito y seis segundos parado
			combustible = maxf(0.0, combustible - 0.25 * float(st["deposito"]))
			parado_t = 6.0
			lanzar(Vector3(0, 6.0, 0) + extra, Vector3(randf_range(-1.6, 1.6), randf_range(-1.5, 1.5), randf_range(-1.6, 1.6)), "¡MISIL!  −25 % DE GASOLINA")
			danar(1.2, -extra)
		"balas":
			# extra.x = cuántas; cada una, un 1 % del depósito
			combustible = maxf(0.0, combustible - 0.01 * extra.x * float(st["deposito"]))
			golpe = maxf(golpe, 0.22)
			golpe_dir = Vector3(0, 0, 0)
			if es_jugador and aviso_t <= 0.1:
				avisar("¡TE ESTÁN AGUJEREANDO EL DEPÓSITO!", 0.7)
			for k in 2:
				_son(randf_range(1800.0, 3200.0), 0.015, k * 0.05)
		"bendito":
			rezo_t = 3.0
			avisar("¡BENDECIDO!", 1.6)
		"robo_gas":
			combustible = maxf(0.0, combustible - 25.0)
			avisar("¡TE HAN ROBADO 25 LITROS!", 1.4)
		"robo_rueda":
			_pierde_rueda()
		"botin_gas":
			combustible = minf(float(st["deposito"]), combustible + 25.0)
			avisar("+25 LITROS", 1.0)
		"botin_rueda":
			repuestos += 1
			avisar("+1 RUEDA DE REPUESTO", 1.0)
		"temblor":
			lanzar(extra, Vector3(randf_range(-2.0, 2.0), randf_range(-1.5, 1.5), randf_range(-2.0, 2.0)), "¡TERREMOTO!")
			danar(0.5)
		"hielo":
			hielo_t = 3.5
			avisar("¡CONGELADO!", 1.4)
			for k in 5:
				_son(2600.0 - 200.0 * k, 0.05, k * 0.04)
		"carrito":
			lanzar(Vector3(0, 7.5, 0) + extra, Vector3(randf_range(-3, 3), randf_range(-3, 3), randf_range(-3, 3)), "¡TE HA PILLADO EL CARRITO DE GOLF!")
			danar(1.0, -extra)
		"abuelo":
			lanzar(Vector3(0, 4.6, 0) + extra, Vector3(randf_range(-2.5, 2.5), randf_range(-3, 3), randf_range(-2.5, 2.5)), "¡EL ABUELO NO SE APARTA!")
			danar(0.7, -extra)
		"metralla":
			vel.x += extra.x * 0.5
			vel.z += extra.z * 0.5
			golpe = maxf(golpe, 0.45)
			lento_t = maxf(lento_t, 0.3)
			danar(0.35, -extra)
		"col":
			vel.x = vel.x * 0.7 + extra.x
			vel.z = vel.z * 0.7 + extra.z
			lento_t = maxf(lento_t, 0.6)
			golpe = maxf(golpe, 0.6)
			trompo = clampf(trompo + randf_range(-1.6, 1.6), -2.0, 2.0)
			avisar("¡COLIFLORAZO!", 0.9)
			danar(0.4)
		"escobazo":
			vel.x += extra.x
			vel.z += extra.z
			confuso_t = maxf(confuso_t, 2.2)
			golpe = maxf(golpe, 0.5)
			trompo = clampf(trompo + (1.8 if randf() < 0.5 else -1.8), -2.0, 2.0)
			avisar("¡ESCOBAZO!", 1.0)
			_son(300.0, 0.08, 0.0)
			_son(220.0, 0.1, 0.07)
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
		"calambre":
			vel.x *= 0.52
			vel.z *= 0.52
			lento_t = 0.7
			trompo += randf_range(0.5, 1.0) * (1.0 if randf() < 0.5 else -1.0)
			golpe = maxf(golpe, 0.7)
			calambre_t = 2.5
			avisar("¡CALAMBRAZO!", 0.9)
			for k in 4:
				_son(randf_range(1500.0, 3000.0), 0.03, k * 0.035)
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
			avisar("¡EL ROBOT TE HA MORDIDO!", 1.2)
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
			avisar("¡TE HAN DADO!", 0.8)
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
	var o := pos - (normal_suelo if via >= 0 else Vector3.UP) * (hundido - (apoyo if en_suelo and volcado_t <= 0.0 else 0.0) - elev)
	if volcado_t > 0.0:
		o += Vector3(0, 1.45 * talla.y, 0)
	return Transform3D(base if talla == Vector3.ONE else base * Basis.from_scale(talla), o)


# ------------------------------------------------------------------ red

func empaquetar(a: PackedFloat32Array) -> void:
	if ll_ok and via >= 0:          # en el circuito de neón va todo en llano
		var gu := [pos, vel, base]
		pos = ll[0]
		vel = ll[1]
		base = ll[2]
		via = -1
		empaquetar(a)
		via = 99
		pos = gu[0]
		vel = gu[1]
		base = gu[2]
		return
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
	if ll_ok:
		if not net_ok or (ll[0] as Vector3).distance_to(net_pos) > 40.0:
			ll[0] = net_pos
			ll[2] = Basis(net_rot)
	elif not net_ok or pos.distance_to(net_pos) > 25.0:
		pos = net_pos
		base = Basis(net_rot)
	net_ok = true


## Coche remoto: extrapola con su velocidad y se corrige hacia el último dato
func seguir_red(dt: float) -> void:
	if not net_ok:
		return
	_tallas(dt)
	rebobina_t = maxf(0.0, rebobina_t - dt)
	net_pos += net_vel * dt
	pos += vel * dt
	pos = pos.lerp(net_pos, minf(1.0, dt * 8.0))
	vel = net_vel
	base = Basis(base.get_rotation_quaternion().slerp(net_rot, minf(1.0, dt * 10.0)))
	var f := base.z
	if Vector2(f.x, f.z).length() > 0.1:
		yaw = atan2(f.x, f.z)
	vf = vel.x * sin(yaw) + vel.z * cos(yaw)
