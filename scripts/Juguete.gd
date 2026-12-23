extends RefCounted
## El Chiquitín: un cochecito de plástico de los de darle cuerda, de verdad diminuto. Se modela a tamaño de coche y ModeloCoche lo encoge
## entero (con todo lo que lleve encima) hasta los 80 cm.

const M := preload("res://scripts/Malla.gd")
const C := preload("res://scripts/Chapa.gd")
const NEGRO := Color(0.09, 0.09, 0.10)
const ESCALA := 0.21
const SEC := [[-1.86, 0.92, 0.03, 0.02], [-1.84, 0.92, 0.70, 0.26], [-1.70, 0.94, 0.86, 0.37], [-1.2, 0.98, 0.95, 0.43], [-0.3, 0.95, 0.93, 0.40], [0.5, 0.93, 0.92, 0.38], [1.1, 0.92, 0.94, 0.37], [1.55, 0.88, 0.86, 0.32], [1.78, 0.83, 0.68, 0.24], [1.84, 0.82, 0.48, 0.16], [1.86, 0.82, 0.03, 0.02]]
const CAB := [[-1.30, 1.24, 0.40, 0.06], [-1.12, 1.36, 0.60, 0.24], [-0.7, 1.44, 0.70, 0.36], [-0.1, 1.45, 0.71, 0.37], [0.25, 1.38, 0.67, 0.30], [0.62, 1.22, 0.60, 0.12], [0.74, 1.16, 0.50, 0.03]]
const BLANCO := Color(0.98, 0.97, 0.94)
const AMA := Color(1.0, 0.80, 0.10)
const CROMADO := Color(0.86, 0.88, 0.92)


static func cuerpo(s: RefCounted, info: Dictionary) -> void:
	var e := 2.9
	C.casco(s, SEC, e, 24, 28, M.PINTA, M.ESMALTE)
	C.casco(s, CAB, 2.7, 12, 24, M.PINTA, M.ESMALTE)
	# lunas de plástico azul ahumado, de una pieza
	var AZ := Color(0.10, 0.16, 0.26)
	C.trozo(s, CAB, 2.7, 0.20, 0.66, PI * 0.14, PI * 0.86, AZ, M.CROMO_C, 0.014, 6, 14)
	C.trozo(s, CAB, 2.7, -1.22, -0.86, PI * 0.18, PI * 0.82, AZ, M.CROMO_C, 0.014, 5, 12)
	for l in [-1.0, 1.0]:
		var q := func(a: float) -> float: return a if l > 0.0 else PI - a
		C.trozo(s, CAB, 2.7, -0.36, 0.22, q.call(0.02), q.call(0.80), AZ, M.CROMO_C, 0.014, 4, 6)
		C.trozo(s, CAB, 2.7, -0.92, -0.44, q.call(0.02), q.call(0.80), AZ, M.CROMO_C, 0.014, 4, 6)
		# costura del molde a media altura, con su rebaba
		C.junta(s, SEC, e, -1.80, 1.80, q.call(-0.02), q.call(-0.02), 0.012, M.PINTA, 18, M.ESMALTE, 0.004)
		# pasos de rueda y taloneras negras
		for z in [1.10, -1.14]:
			M.t(s, Vector3(l * 0.60, 0.50, z), Vector3(l * 0.955, 0.50, z), 0.53, 0.53, NEGRO, 20, M.PLASTICO, M.PLASTICO)
		# pegatinas: llamas del morro a la puerta y el dorsal
		for w in [[0.44, AMA, 0.012, 0.0], [0.30, Color(0.95, 0.30, 0.06), 0.016, 0.10]]:
			for k in 4:
				var a0: float = 0.60 - k * 0.125
				var z1: float = [0.10, -0.28, 0.28, -0.12, 0.40][k] + float(w[3]) * 1.6
				_llama(s, SEC, e, 1.58, z1, q.call(a0 - float(w[3]) * 0.2), q.call(a0 - 0.12 + float(w[3]) * 0.2), w[1], w[2])
		var cd := C.sup(SEC, -0.42, q.call(0.12), e, 0.018)
		M.t(s, cd - Vector3(l * 0.02, 0, 0), cd + Vector3(l * 0.004, 0, 0), 0.27, 0.27, BLANCO, 20, M.LISA, M.LISA)
		M.t(s, cd + Vector3(l * 0.004, 0, 0), cd + Vector3(l * 0.006, 0, 0), 0.24, 0.24, BLANCO, 20, M.dorsal(3), M.dorsal(3))
		# faros: pegatina y cromo de mentira
		M.bola(s, C.sup(SEC, 1.60, q.call(0.62), e, -0.02), Vector3(0.15, 0.12, 0.13), CROMADO, 12, M.CROMO_C)
		M.bola(s, C.sup(SEC, 1.655, q.call(0.62), e, 0.0), Vector3(0.115, 0.09, 0.10), M.C_FARO, 12, M.FARO_R)
		M.b(s, Vector3(l * 0.50, 1.02, -1.80), Vector3(0.28, 0.13, 0.10), M.C_ROJO, 0, 0, 0, false, M.PILOTO_H)
		# patas del alerón
		M.co(s, Vector3(l * 0.62, 1.50, -1.62), Vector3(0.03, 0, 0), Vector3(0, 0.20, -0.04), Vector3(0, 0, 0.10), M.PINTA, M.ESMALTE)
	# franja doble de arriba abajo
	for x in [-1.0, 1.0]:
		C.trozo(s, SEC, e, 0.80, 1.66, PI * (0.5 + x * 0.045) - 0.05, PI * (0.5 + x * 0.045) + 0.05, BLANCO, M.ESMALTE, 0.010, 8, 2)
		C.trozo(s, CAB, 2.7, -0.84, 0.18, PI * (0.5 + x * 0.055) - 0.06, PI * (0.5 + x * 0.055) + 0.06, BLANCO, M.ESMALTE, 0.010, 6, 2)
	M.co(s, Vector3(0, 1.72, -1.68), Vector3(0.86, 0, 0), Vector3(0, 0.028, 0.0), Vector3(0, 0.03, 0.20), M.PINTA, M.ESMALTE)
	# calandra y parachoques de plástico cromado
	M.redonda(s, Vector3(0, 0.80, 1.80), Vector3(0.72, 0.17, 0.12), 0.05, NEGRO)
	for k in 6:
		M.b(s, Vector3(-0.27 + k * 0.108, 0.80, 1.865), Vector3(0.030, 0.13, 0.02), CROMADO, 0, 0, 0, false, M.CROMO_C)
	M.redonda(s, Vector3(0, 0.58, 1.76), Vector3(1.42, 0.13, 0.22), 0.06, CROMADO, [M.CROMO_C, M.CROMO_C, M.CROMO_C, M.CROMO_C])
	M.redonda(s, Vector3(0, 0.60, -1.80), Vector3(1.42, 0.13, 0.20), 0.06, CROMADO, [M.CROMO_C, M.CROMO_C, M.CROMO_C, M.CROMO_C])
	# motor de plástico asomando del capó
	M.b(s, Vector3(0, 1.33, 0.98), Vector3(0.44, 0.12, 0.44), CROMADO, 0, 0, 0, false, M.CROMO_C)
	for l in [-1.0, 1.0]:
		for k in 4:
			M.t(s, Vector3(l * 0.13, 1.36, 0.82 + k * 0.105), Vector3(l * 0.155, 1.54, 0.82 + k * 0.105), 0.040, 0.052, CROMADO, 8, M.CROMO_C, M.PLASTICO)
	# base negra con sus tornillos y ejes de alambre
	M.redonda(s, Vector3(0, 0.50, 0), Vector3(1.50, 0.16, 3.36), 0.10, NEGRO)
	for z in [1.10, -1.14]:
		M.t(s, Vector3(-1.02, 0.47, z), Vector3(1.02, 0.47, z), 0.030, 0.030, CROMADO, 6, M.METAL)
	for z in [0.7, -0.7]:
		M.t(s, Vector3(0, 0.415, z), Vector3(0, 0.44, z), 0.07, 0.07, CROMADO, 8, M.METAL)
	M.t(s, Vector3(0, 1.10, -1.75), Vector3(0, 1.10, -2.05), 0.055, 0.045, AMA, 8, M.PLASTICO)
	if s.simple:
		_llave(s)
	info["radio"] = 0.47
	info["techo"] = 1.84
	info["capo"] = 1.32
	info["ruedas"] = [Vector3(0.92, 0.47, 1.10), Vector3(-0.92, 0.47, 1.10), Vector3(0.92, 0.47, -1.14), Vector3(-0.92, 0.47, -1.14)]
	info["escapes"] = [Vector3(0.45, 0.56, -1.92), Vector3(-0.45, 0.56, -1.92)]
	info["ancho_rueda"] = 0.36
	info["largo"] = 3.9
	info["ancho"] = 1.96


## Lengua de fuego pegada a la chapa: ancha en z0 y en punta en z1
static func _llama(s: RefCounted, sec: Array, e: float, z0: float, z1: float, a0: float, a1: float, col: Color, sale: float) -> void:
	var n := 7
	var pp := PackedVector3Array()
	var tt := PackedVector2Array()
	var am := (a0 + a1) * 0.5
	for j in n + 1:
		var u := float(j) / n
		var g := (1.0 - u * u) * (1.0 + 0.35 * sin(u * 6.0))
		for i in 3:
			pp.push_back(C.sup(sec, lerpf(z0, z1, u), am + (i - 1) * (a1 - a0) * 0.5 * g + 0.05 * sin(u * 7.0) * signf(a1 - a0), e, sale))
			tt.push_back(M.uv(M.ESMALTE, i * 0.5, u))
	s.piel(pp, tt, 3, n + 1, col, Vector3(cos(am), sin(am), 0.001))


## La llave de la cuerda; gira alrededor de z
static func _llave(s: RefCounted) -> void:
	for l in [-1.0, 1.0]:
		for k in 12:
			var a := TAU * k / 12.0
			var b := TAU * (k + 1) / 12.0
			var c := Vector3(l * 0.24, 0, 0)
			M.t(s, c + Vector3(cos(a) * 0.19, sin(a) * 0.15, 0), c + Vector3(cos(b) * 0.19, sin(b) * 0.15, 0), 0.058, 0.058, AMA, 7, M.PLASTICO)
	M.t(s, Vector3(0, 0, 0.12), Vector3(0, 0, -0.06), 0.085, 0.085, AMA, 10, M.PLASTICO, M.PLASTICO)


static func partes(pon: Callable) -> void:
	pon.call("llave", Transform3D(Basis(), Vector3(0, 1.10, -2.10)), _llave)


## Encoge la malla ya montada y todas sus medidas
static func encoge(s: RefCounted, info: Dictionary) -> void:
	for i in s.v.size():
		s.v[i] *= ESCALA
	for k in ["radio", "radio_base", "techo", "capo", "alto_real", "largo", "ancho", "ancho_rueda", "sube", "cam_alta", "radio_patron"]:
		if info.has(k) and (info[k] is float or info[k] is int):
			info[k] = float(info[k]) * ESCALA
	for k in ["ruedas", "escapes"]:
		var r := []
		for p in info.get(k, []):
			r.append((p as Vector3) * ESCALA)
		info[k] = r
	info["mini"] = ESCALA


static func mueve(d: RefCounted, v: float, c: CocheSim, dt: float) -> void:
	# al echar atrás se enrosca; al soltarlo se desenrosca a toda pastilla
	var w := -clampf(v, -6.0, 60.0) * 0.45
	if c != null and c.cuerda_t > 0.0:
		w = 16.0
	elif c == null:
		w = 2.0 * sin(d._t * 0.8)
	d._giro = fposmod(d._giro + w * dt, TAU)
	(d.p["llave"] as Node3D).transform = (d.reposo["llave"] as Transform3D) * Transform3D(Basis(Vector3(0, 0, 1), d._giro), Vector3.ZERO)
