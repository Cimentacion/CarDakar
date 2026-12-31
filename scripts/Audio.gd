extends Node
## Todo lo que se oye. Los sonidos y la música vienen ya hechos (pruebas/audio/*.py → sonido/): aquí solo se mezclan.
## Motores y ruidos continuos son bucles a los que se les cambia el tono; lo demás suena una vez, más flojo cuanto más lejos.

const Carruaje := preload("res://scripts/Carruaje.gd")
const Legion := preload("res://scripts/Legion.gd")
const VOCES := 20
## explosiones por segundo a las que está grabado cada motor
const BASE := {"peq": 56.0, "v8": 52.0, "bestia": 62.0, "diesel": 40.0, "moto": 74.0}
const MOTOR := {"mono50": "moto", "bici125": "moto", "cortacesped": "moto", "micro74": "moto", "diesel25": "diesel", "tanque": "diesel", "v8": "v8", "w16": "v8", "bloque7": "v8", "radial": "v8",
	"corazon_dragon": "v8", "volcan_bolsillo": "bestia", "v12lancha": "bestia", "v24": "bestia", "turbina_salar": "turb", "cohete_hibrido": "turb", "sol_enlatado": "turb", "motor_tren_bala": "elec", "cafetera_nuclear": "vapor"}
const PIEDRA := [6, 7, 19, 20]          # cueva, cráter, ciudad y torre
const VOL := [0.0, 0.35, 0.65, 1.0]
const NOMBRE_VOL := ["NO", "BAJA", "MEDIA", "ALTA"]

static var yo: Node = null
var carrera
var _voces: Array = []
var _voz_n := 0
var _cache := {}
var _ult := {}                 # sonido -> cuándo sonó
var _bucles := {}              # nombre -> [AudioStreamPlayer, volumen]
var _motores: Array = []       # uno por jugador de este aparato: {p, tipo, v}
var _golpe := {}
var _suelo := {}
var _mus: Array = []           # dos reproductores para fundir una canción con otra
var _mus_n := 0
var _mus_id := ""
var _mus_pos := {}             # por dónde iba cada una
var _mus_t := 0.0
var _duck := 0.0
var _estado := ""
var _k_cuenta := 4
var _pub_t := 0.0
var _vuelta := {}


func _ready() -> void:
	yo = self
	for b in ["Musica", "Efectos"]:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	var lim := AudioEffectHardLimiter.new()
	lim.ceiling_db = -0.5
	if AudioServer.get_bus_effect_count(0) == 0:
		AudioServer.add_bus_effect(0, lim)
	for i in VOCES:
		var p := AudioStreamPlayer.new()
		p.bus = "Efectos"
		add_child(p)
		_voces.append(p)
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = "Musica"
		p.volume_db = -80.0
		add_child(p)
		_mus.append(p)
	volumen()


## Lo que hay puesto en el menú (0 nada … 3 alto)
func volumen() -> void:
	var m := AudioServer.get_bus_index("Musica")
	var f := AudioServer.get_bus_index("Efectos")
	AudioServer.set_bus_mute(m, Datos.vol_musica <= 0)
	AudioServer.set_bus_mute(f, Datos.vol_sonido <= 0)
	AudioServer.set_bus_volume_db(m, linear_to_db(maxf(0.001, VOL[Datos.vol_musica])) - 2.0)
	AudioServer.set_bus_volume_db(f, linear_to_db(maxf(0.001, VOL[Datos.vol_sonido])) - 2.5)


func _s(nom: String) -> AudioStream:
	if not _cache.has(nom):
		var r := "res://sonido/%s" % nom
		var s: AudioStream = load(r + (".wav" if nom.begins_with("b_") else ".ogg"))
		if s is AudioStreamWAV:
			var w := s as AudioStreamWAV
			w.loop_mode = AudioStreamWAV.LOOP_FORWARD
			w.loop_begin = 0
			w.loop_end = int(w.get_length() * w.mix_rate)
		_cache[nom] = s
	return _cache[nom]


## Un sonido suelto. vol 0..1, tono 1 = tal cual
func toca(id: String, vol := 1.0, tono := 1.0) -> void:
	if vol < 0.02 or Datos.vol_sonido <= 0:
		return
	var t := Time.get_ticks_msec()
	if t - int(_ult.get(id, -999)) < 45:
		return
	_ult[id] = t
	var p: AudioStreamPlayer = null
	for i in VOCES:
		_voz_n = (_voz_n + 1) % VOCES
		if not (_voces[_voz_n] as AudioStreamPlayer).playing:
			p = _voces[_voz_n]
			break
	if p == null:
		_voz_n = (_voz_n + 1) % VOCES
		p = _voces[_voz_n]
	p.stream = _s("s_" + id)
	p.pitch_scale = clampf(tono, 0.25, 4.0)
	p.volume_db = linear_to_db(clampf(vol, 0.0, 1.4))
	p.play()


## Un pitido corto con nota (los de antes, pero con cuerpo)
func _pitido(f: float, d: float, retraso: float) -> void:
	if retraso > 0.02:
		get_tree().create_timer(retraso).timeout.connect(_pitido.bind(f, d, 0.0))
		return
	_ult.erase("clic")
	toca("clic", clampf(0.3 + d * 1.5, 0.3, 0.7), clampf(f / 900.0, 0.3, 3.2))


## Desde cualquier sitio: algo que pasa en un punto del mundo
static func en(id: String, p: Vector3, vol := 1.0, tono := 1.0, alcance := 140.0) -> void:
	if yo == null or not is_instance_valid(yo) or yo.carrera == null or not is_instance_valid(yo.carrera):
		return
	var d := INF
	for f: Vector3 in yo.carrera._focos_cam:
		d = minf(d, f.distance_to(p))
	if d > alcance:
		return
	yo.toca(id, vol * pow(1.0 - d / alcance, 1.6), tono * randf_range(0.94, 1.06))


static func ui(id: String, vol := 0.7) -> void:
	if yo != null and is_instance_valid(yo):
		yo.toca(id, vol)


## Bucle de fondo: se le dice cada cuadro a qué volumen y tono; si no se le dice nada, se apaga solo
func _bucle(nom: String, vol: float, tono := 1.0) -> void:
	if not _bucles.has(nom):
		if vol < 0.01:
			return
		var p := AudioStreamPlayer.new()
		p.bus = "Efectos"
		p.stream = _s("b_" + nom)
		p.volume_db = -80.0
		add_child(p)
		_bucles[nom] = [p, 0.0, 0.0, 1.0]
	var b: Array = _bucles[nom]
	b[2] = maxf(float(b[2]), vol)
	b[3] = tono


func _mueve_bucles(dt: float) -> void:
	for b: Array in _bucles.values():
		var p: AudioStreamPlayer = b[0]
		b[1] = lerpf(float(b[1]), float(b[2]), 1.0 - exp(-9.0 * dt))
		b[2] = 0.0
		if float(b[1]) < 0.008:
			if p.playing:
				p.stop()
			continue
		if not p.playing:
			p.play(randf() * p.stream.get_length() * 0.9)
		p.volume_db = linear_to_db(float(b[1]))
		p.pitch_scale = clampf(lerpf(p.pitch_scale, float(b[3]), minf(1.0, dt * 12.0)), 0.2, 4.0)


# ------------------------------------------------------------------ música

func _que_musica() -> String:
	if carrera != null and is_instance_valid(carrera) and carrera.has_method("oidos"):
		return carrera.pista if ResourceLoader.exists("res://sonido/m_%s.ogg" % carrera.pista) else "desierto"
	if carrera == null or not is_instance_valid(carrera) or carrera.demo:
		return "desierto" if _estado != "resultados" else "taller"
	if carrera.estado == "espera" or carrera.estado == "fin":
		return "taller"
	if carrera.terreno.neon:
		return "neon"
	if carrera.terreno.tumba != null:
		if carrera.terreno.tumba.es_recta:
			return "aokawa" if ResourceLoader.exists("res://sonido/m_aokawa.ogg") else "neon"
		if carrera.terreno.tumba.es_dakar:
			return "dakar" if ResourceLoader.exists("res://sonido/m_dakar.ogg") else "desierto"
		if carrera.terreno.tumba.es_autopista:
			return "medianoche" if ResourceLoader.exists("res://sonido/m_medianoche.ogg") else "abismo"
		if carrera.terreno.tumba.es_marea:
			return "abismo"
		return "piedra" if not carrera.terreno.tumba.es_momia or carrera.jugadores_coches.any(func(c): return not c.remoto and c.avance > carrera.terreno.tumba._boca - 30.0) else "desierto"
	if carrera.terreno.costa:
		if carrera.clima.tipo == Clima.Tipo.RUTA:          # la presa, la fábrica y las piscinas tienen la suya
			for c: CocheSim in carrera.jugadores_coches:
				if not c.remoto:
					return "costa" if Terreno.Costa.fila(carrera.terreno.ruta, c.avance) < 612 else "abismo"
		return "tinta" if carrera.clima.tipo == Clima.Tipo.CIUDAD else "costa"
	for c: CocheSim in carrera.jugadores_coches:
		if not c.remoto:
			var tr: Dictionary = carrera.terreno.tramos.tramo_en(c.avance + 25.0)
			if not tr.is_empty():
				if int(tr["tipo"]) in PIEDRA:
					return "piedra"
				if int(tr["tipo"]) == 18:
					return "valle"
			break
	return "desierto"


func _musica(dt: float) -> void:
	var id := _que_musica()
	if id != _mus_id:
		_mus_t += dt
		# que no cambie por un instante al pasar por un borde
		if _mus_t > 0.6 or _mus_id == "":
			_mus_t = 0.0
			var va: AudioStreamPlayer = _mus[_mus_n]
			if va.playing:
				_mus_pos[_mus_id] = va.get_playback_position()
			_mus_n = 1 - _mus_n
			var p: AudioStreamPlayer = _mus[_mus_n]
			var s: AudioStream = _s("m_" + id)
			if s is AudioStreamOggVorbis:
				(s as AudioStreamOggVorbis).loop = true
			p.stream = s
			p.play(float(_mus_pos.get(id, 0.0)) if id != "neon" else 0.0)
			_mus_id = id
	else:
		_mus_t = 0.0
	_duck = move_toward(_duck, 0.0, dt * 1.6)
	for i in 2:
		var p: AudioStreamPlayer = _mus[i]
		if not p.playing:
			continue
		var quiere := (1.0 if carrera != null and is_instance_valid(carrera) and carrera.estado != "espera" and not carrera.demo else 0.7) * (1.0 - 0.45 * minf(1.0, _duck)) if i == _mus_n else 0.0
		var v := move_toward(db_to_linear(p.volume_db), quiere, dt * (1.4 if i == _mus_n else 0.9))
		p.volume_db = linear_to_db(maxf(0.0001, v))
		if v <= 0.001 and i != _mus_n:
			p.stop()


# ------------------------------------------------------------------ cada cuadro

func _tipo_motor(c: CocheSim) -> String:
	var pa := str(c.st.get("pasos", ""))
	if pa != "":
		return pa if pa in ["caballos", "tambor"] else "legion"
	var en_ := str(c.st.get("energia", ""))
	if en_.begins_with("elec"):
		return "elec"
	if en_ == "vapor" or en_ == "carbon":
		return "vapor"
	return MOTOR.get(str(c.cfg.get("motor", "")), "peq")


func _suena_motor(i: int, c: CocheSim, dt: float, reparto: float) -> void:
	while _motores.size() <= i:
		var p := AudioStreamPlayer.new()
		p.bus = "Efectos"
		p.volume_db = -80.0
		add_child(p)
		_motores.append({"p": p, "tipo": "", "v": 0.0, "f": 1.0, "g": 0.0})
	var m: Dictionary = _motores[i]
	var p: AudioStreamPlayer = m["p"]
	var tipo := _tipo_motor(c)
	if m["tipo"] != tipo:
		m["tipo"] = tipo
		p.stream = _s("b_" + (tipo if tipo in ["caballos", "legion", "tambor"] else "mot_" + tipo))
		p.play()
	m["g"] = lerpf(float(m["g"]), c.gas if c.motor_on else 0.0, 1.0 - exp(-8.0 * dt))
	var v := 0.0
	var tono := 1.0
	match tipo:
		"caballos", "legion":
			var z := Carruaje.zancada(absf(c.vf)) if tipo == "caballos" else Legion.zancada(absf(c.vf))
			tono = z / (2.0 if tipo == "caballos" else 1.0)
			v = clampf(absf(c.vf) / 3.0, 0.0, 1.0) * 0.8 if c.en_suelo or c.via >= 0 else 0.0
		"tambor":
			tono = 0.92 + 0.30 * smoothstep(3.0, 45.0, absf(c.vf))
			v = 0.95 if c.volcado_t <= 0.0 else 0.0
		"turb", "elec", "vapor":
			tono = {"turb": 0.6 + c.rpm * 0.95, "elec": 0.35 + c.rpm * 1.5, "vapor": 0.45 + c.rpm * 2.6}[tipo]
			v = (0.3 + 0.45 * float(m["g"]) + 0.2 * c.rpm) if c.motor_on else 0.0
		_:
			var hp: float = minf(float(c.st["hp"]), 2200.0)
			var f := (15.0 + c.rpm * (30.0 + sqrt(hp) * 3.0)) * float(c.st.get("tono", 1.0))
			tono = f / float(BASE[tipo])
			v = (0.34 + 0.34 * float(m["g"]) + 0.16 * c.rpm) if c.motor_on else 0.0
			if c.nitro_t > 0.0:
				tono *= 1.12
	v *= 0.5          # la música manda
	if carrera.estado == "fin":
		v *= 0.3
	m["v"] = lerpf(float(m["v"]), v * reparto, 1.0 - exp(-10.0 * dt))
	m["f"] = lerpf(float(m["f"]), clampf(tono, 0.22, 3.2), 1.0 - exp(-14.0 * dt))
	p.volume_db = linear_to_db(maxf(0.0001, float(m["v"])))
	p.pitch_scale = maxf(0.1, float(m["f"]))


func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	_musica(dt)
	var viva: bool = carrera != null and is_instance_valid(carrera) and not carrera.demo and carrera.estado in ["cuenta", "corriendo", "fin"]
	var n := 0
	if viva and carrera.has_method("oidos"):          # el modo historia: mi coche y los que pasan cerca
		for q: Array in carrera.oidos():
			_suena_motor(n, q[0], dt, float(q[1]))
			n += 1
			if bool(q[2]):
				_del_coche(q[0], float(q[1]), dt)
			else:
				(q[0] as CocheSim).sonidos.clear()
	elif viva:
		var mios: Array = carrera.jugadores_coches.filter(func(x): return not x.remoto)
		var rep := 1.0 / sqrt(maxf(1.0, mios.size() * 1.1))
		for c: CocheSim in mios:
			_suena_motor(n, c, dt, rep)
			n += 1
			_del_coche(c, rep, dt)
		_carrera(mios)
	for i in range(n, _motores.size()):
		var m: Dictionary = _motores[i]
		m["v"] = lerpf(float(m["v"]), 0.0, minf(1.0, dt * 8.0))
		(m["p"] as AudioStreamPlayer).volume_db = linear_to_db(maxf(0.0001, float(m["v"])))
		if float(m["v"]) < 0.004 and m["tipo"] != "":
			(m["p"] as AudioStreamPlayer).stop()
			m["tipo"] = ""
	if not viva and carrera != null and is_instance_valid(carrera):
		for c: CocheSim in carrera.jugadores_coches:
			c.sonidos.clear()
		_k_cuenta = 4
		_golpe.clear()
		_vuelta.clear()
	_mueve_bucles(dt)


## Lo que hace cada coche de este aparato: golpes, rodadura, derrapes, viento y los sonidos que ha pedido
func _del_coche(c: CocheSim, rep: float, _dt: float) -> void:
	for so in c.sonidos:
		if so[0] is String:
			if so[0] in ["explosion1", "canon", "choque", "martillo", "trueno"]:
				_duck = 1.0
			toca(so[0], float(so[1]) * rep, float(so[2]) * randf_range(0.96, 1.05))
		else:
			_pitido(so[0], so[1], so[2])
	c.sonidos.clear()
	var v := absf(c.vf)
	var g: float = c.golpe
	var ga: float = float(_golpe.get(c.id, 0.0))
	if g > ga + 0.24:
		if g > 0.75:
			toca("choque", 0.85 * rep, randf_range(0.9, 1.1))
			_duck = maxf(_duck, 0.6)
		else:
			toca("golpe%d" % (1 + randi() % 3), clampf(g * 1.1, 0.25, 0.8) * rep, randf_range(0.85, 1.2))
	_golpe[c.id] = g
	if carrera.terreno.neon:
		_bucle("neon", (0.12 + 0.34 * clampf(v / 160.0, 0.0, 1.0)) * rep, 0.75 + v / 170.0)
		_bucle("viento", 0.3 * clampf((v - 60.0) / 130.0, 0.0, 1.0) * rep, 1.0 + v / 260.0)
		if c.ll_recarga > 0.0:
			_bucle("recarga", 0.4 * rep)
		var vu: int = c.ll_vuelta
		if _vuelta.has(c.id) and vu > int(_vuelta[c.id]) and vu > 0:
			toca("vuelta", 0.8)
			toca("publico", 0.7)
		_vuelta[c.id] = vu
	else:
		var suelo := c.en_suelo and c.volcado_t <= 0.0
		if suelo and not c.asfalto:
			_bucle("grava", clampf(v / 45.0, 0.0, 1.0) * 0.4 * rep, 0.7 + v / 90.0)
		_bucle("viento", (clampf(carrera.clima.fuerza / 40.0, 0.03, 0.4) + 0.28 * clampf((v - 25.0) / 80.0, 0.0, 1.0)) * rep, 0.8 + v / 160.0)
		if suelo and (c.derrape > 2.6 or c.frenando > 0.7 and v > 12.0) and v > 6.0:
			_bucle("derrape" if c.asfalto else "grava", clampf(c.derrape / 9.0 + 0.2, 0.0, 0.6) * rep, 1.0 if c.asfalto else 1.35)


func _carrera(mios: Array) -> void:
	# el pelotón de cerca
	var cerca := 0.0
	if not mios.is_empty():
		var p: Vector3 = (mios[0] as CocheSim).pos
		for o: CocheSim in carrera.ia:
			var d := o.pos.distance_squared_to(p)
			if d < 2500.0:
				cerca += 1.0 - d / 2500.0
	_bucle("manada", clampf(0.05 + cerca * 0.035, 0.0, 0.34), 0.85 + 0.2 * sin(carrera.tiempo * 0.7))
	if carrera.clima.trueno > 0.75 and Time.get_ticks_msec() - int(_ult.get("trueno", -9999)) > 1500:
		toca("trueno", 0.9)
	if carrera.estado == "cuenta":
		var k := int(ceil(carrera.cuenta))
		if k != _k_cuenta:
			_k_cuenta = k
			if k > 0:
				toca("cuenta", 0.75)
			else:
				toca("salida", 0.85)
				toca("publico", 0.6)
	elif carrera.estado == "corriendo" and _k_cuenta > 0:
		_k_cuenta = 0
		toca("salida", 0.85)
		if carrera.terreno.neon:
			toca("publico", 0.7)
	if carrera.estado == "fin" and _k_cuenta != -1:
		_k_cuenta = -1
		var mejor := 999
		for c: CocheSim in mios:
			mejor = mini(mejor, c.puesto)
		toca("gana" if mejor <= 3 else ("fin" if mejor <= carrera.n_coches / 2 else "pierde"), 0.9)
