extends AudioStreamPlayer
## Sonido sintetizado: motores petardeando de cada jugador, rumor de la manada, viento, truenos y pitidos.

const MIX := 22050.0
var gen: AudioStreamGeneratorPlayback
var carrera: Carrera
var fases := [0.0, 0.0, 0.0, 0.0]
var _ruido_viento := 0.0
var _ruido_manada := 0.0
var _ruido_trueno := 0.0
var pitidos: Array = []   # {"f": Hz, "t": segundos, "fase": float}
var _ultima_cuenta := 4


func _ready() -> void:
	var s := AudioStreamGenerator.new()
	s.mix_rate = MIX
	s.buffer_length = 0.12
	stream = s
	volume_db = -5.0
	play()
	gen = get_stream_playback()


func pitar(f: float, t: float, retraso := 0.0) -> void:
	if pitidos.size() < 24:
		pitidos.append({"f": f, "t": t, "fase": 0.0, "d": retraso})


func _process(_dt: float) -> void:
	if gen == null:
		return
	var n := gen.get_frames_available()
	if n <= 0:
		return
	var freqs: Array = []
	var amps: Array = []
	var viento := 0.0
	var manada := 0.0
	var trueno := 0.0
	if carrera and is_instance_valid(carrera):
		var propios := carrera.jugadores_coches.filter(func(x): return not x.remoto)
		var nj := propios.size()
		for c: CocheSim in propios:
			for so in c.sonidos:      # tostadora, olla, campanas…
				pitar(so[0], so[1], so[2])
			c.sonidos.clear()
			var hp: float = c.st["hp"]
			freqs.append((14.0 + c.rpm * (30.0 + sqrt(hp) * 3.0)) * float(c.st.get("tono", 1.0)))
			amps.append(0.55 / maxf(1.0, nj * 0.8))
		viento = clampf(carrera.clima.fuerza / 30.0, 0.0, 0.8)
		trueno = carrera.clima.trueno
		if carrera.estado == "corriendo" or carrera.estado == "cuenta":
			manada = 0.12
		if carrera.estado == "cuenta":
			var k := int(ceil(carrera.cuenta))
			if k != _ultima_cuenta:
				_ultima_cuenta = k
				pitar(880.0 if k <= 0 else 440.0, 0.35 if k <= 0 else 0.15)
		elif carrera.estado == "corriendo" and _ultima_cuenta > 0:
			_ultima_cuenta = 0
			pitar(880.0, 0.35)
	var buf := PackedVector2Array()
	buf.resize(n)
	var nm := freqs.size()
	for i in n:
		var s := 0.0
		for k in nm:
			fases[k] += freqs[k] / MIX
			if fases[k] >= 1.0:
				fases[k] -= 1.0
			var f: float = fases[k]
			if f < 0.18:
				var pulso := 1.0 - f / 0.18
				s += (pulso * 0.8 + (randf() - 0.5) * 0.5 * pulso) * amps[k]
		_ruido_viento += ((randf() * 2.0 - 1.0) - _ruido_viento) * 0.04
		s += _ruido_viento * viento
		_ruido_manada += ((randf() * 2.0 - 1.0) - _ruido_manada) * 0.015
		s += _ruido_manada * manada * 3.0
		if trueno > 0.0:
			_ruido_trueno += ((randf() * 2.0 - 1.0) - _ruido_trueno) * 0.008
			s += _ruido_trueno * trueno * 6.0
		for p in pitidos:
			if p["d"] > 0.0:
				continue
			p["fase"] += p["f"] / MIX
			s += (0.25 if fmod(p["fase"], 1.0) < 0.5 else -0.25)
		buf[i] = Vector2(s, s)
	for j in range(pitidos.size() - 1, -1, -1):
		if pitidos[j]["d"] > 0.0:
			pitidos[j]["d"] -= float(n) / MIX
			continue
		pitidos[j]["t"] -= float(n) / MIX
		if pitidos[j]["t"] <= 0.0:
			pitidos.remove_at(j)
	gen.push_buffer(buf)
