extends Node3D
## El valle de Aokawa: seis kilómetros y medio en línea recta, a todo lo que dé el coche. Se sale de una cochera cerrada y a oscuras: la persiana sube
## durante la cuenta atrás. Bosque de abetos con toboganes, mirador del lago, arrozales, pueblo, puente rojo, mil toriis, cerezos y el mar.
## Como no hay curvas, se corre eligiendo carril: los destellos del asfalto empujan, el tráfico estorba y las lomas te echan a volar.
## La geometría sale de pruebas/valle/plano.py y la pintura de pruebas/valle/pincel.py. +z es hacia delante y +x, la izquierda.

const es_momia := true          # se corre por carretera
const es_marea := false
const es_recta := true
const es_autopista := false
const es_dakar := false
const Son := preload("res://scripts/Audio.gd")
const ZONAS := [[-9999.0, "LA COCHERA", "COCHERA", Color(0.42, 0.40, 0.30)], [20.0, "EL ALTO DE AOKAWA", "EL ALTO", Color(0.62, 0.66, 0.62)], [540.0, "EL BOSQUE DE ABETOS", "ABETOS", Color(0.13, 0.42, 0.27)], [1240.0, "EL MIRADOR DEL LAGO", "EL LAGO", Color(0.22, 0.50, 0.80)], [1980.0, "LOS ARROZALES", "ARROZALES", Color(0.62, 0.80, 0.30)], [2770.0, "EL PUEBLO", "EL PUEBLO", Color(0.55, 0.36, 0.28)], [3480.0, "EL PUENTE ROJO", "PUENTE", Color(0.86, 0.22, 0.14)], [4000.0, "LOS MIL TORIIS", "MIL TORIIS", Color(0.95, 0.42, 0.14)], [4590.0, "EL TÚNEL DE CEREZOS", "CEREZOS", Color(0.96, 0.66, 0.80)], [5330.0, "LA RECTA DEL MAR", "AL MAR", Color(0.98, 0.80, 0.20)]]
const PUERTA := 13.0
const ALTO_P := 7.3

var fin := -1.0
var t := 0.0
var carrera
var s := {}
var _per := PackedFloat32Array()
var _lad := PackedFloat32Array()
var _xh := PackedFloat32Array()
var _sup := PackedFloat32Array([-500.0])
var _boca := 1.0e9
var _meta := 6400.0
var _acabado := false
var _zona := PackedInt32Array()
var _av_ant := PackedFloat32Array()
var _av_t := PackedFloat32Array()
var _punta := PackedFloat32Array()          # lo más que ha corrido cada uno (km/h)
var _brillo := PackedFloat32Array()          # hasta cuándo dura el empujón del último destello
var _dest: Array = []          # [z, x, largo]
var _traf: Array = []          # {z, x, v, tipo, col, golpe, vel}
var _tren_z := -1.0e9
var _tren_v := 88.0
var _via := PackedVector2Array()

var _mats := {}
var _n_pers: MeshInstance3D
var _n_traf: Array = []
var _n_tren: Array = []
var _abre := 0.0
var _luz_puesta := -1.0
var _sol0 := -1.0
var _amb0 := 0.0
var _baja := false


func _init() -> void:
	var r := load("res://modelos/recta.res") as Resource
	_per = r.get_meta("perfil")
	_lad = r.get_meta("lados")
	_xh = r.get_meta("xh")
	s = r.get_meta("s")
	_meta = float(s["meta"])
	for q: Array in s["via"]:
		_via.append(Vector2(float(q[0]), float(q[1])))


# ------------------------------------------------------------------ alturas y orillas

func _y(z: float) -> float:
	var u := clampf((z + 140.0) * 0.5, 0.0, _per.size() - 1.001)
	var i := int(u)
	return lerpf(_per[i], _per[i + 1], u - i)


func altura(x: float, z: float, _yy := NAN) -> float:
	if absf(x) <= 14.0:
		return _y(z)
	var n := _xh.size()
	var v := clampf((z + 140.0) * 0.25, 0.0, _lad.size() / n - 1.001)
	var j := int(v)
	v -= j
	var a := 0
	while a < n - 2 and x > _xh[a + 1]:
		a += 1
	var u := clampf((x - _xh[a]) / (_xh[a + 1] - _xh[a]), 0.0, 1.0)
	return lerpf(lerpf(_lad[j * n + a], _lad[j * n + a + 1], u), lerpf(_lad[j * n + n + a], _lad[j * n + n + a + 1], u), v)


func _bil(_m: PackedFloat32Array, _x: float, _z: float) -> float:
	return -500.0


func ancho(z: float) -> float:          # hasta dónde llega la orilla
	if z < PUERTA + 1.0:
		return 12.2 if z < PUERTA - 1.0 else 10.9
	if z > 3492.0 and z < 3908.0:
		return 11.6
	if z > 4000.0 and z < 4575.0:
		return 11.1
	return 13.2


func pared(x: float, z: float) -> float:
	return ancho(z) - absf(x)


func muestra(x: float, z: float, _yy := NAN) -> Vector4:
	if absf(x) < 10.2:
		return Vector4(_y(z), 0.0, 2.4, 0.03)
	return Vector4(altura(x, z), 0.10, 1.8, 0.12)          # la hierba de la orilla


func trazar(ru: Ruta) -> void:
	for i in 1360:
		ru.puntos.append(Vector2(0.0, i * 5.0))
		ru.dirs.append(Vector2(0.0, 1.0))
	ru._llenar_rejilla(1360)


func punto(av: float, lado: float) -> Vector3:
	var x := lado * (0.80 if av < 0.0 else 1.0)          # en la cochera se aprietan un poco
	return Vector3(x, _y(av), av)


func rumbo_de(_av: float) -> float:
	return 0.0


func cabe(x: float, z: float) -> bool:
	return pared(x, z) > 1.0


func meta() -> float:
	return _meta


func nota(c: CocheSim) -> float:
	return 1.0e6 - c.llegada if c.llegada >= 0.0 else c.progreso


# ------------------------------------------------------------------ los coches

func empieza(c_) -> void:
	carrera = c_
	var n: int = carrera.coches.size()
	for a in [_av_ant, _av_t, _punta, _brillo]:
		a.resize(n)
	_zona.resize(n)
	_zona.fill(-1)
	var rn := RandomNumberGenerator.new()
	rn.seed = hash([carrera.semilla_carrera, "aokawa"])
	# destellos: siempre hay uno a mano, pero hay que ir a por él
	var z := 210.0
	var x := 0.0
	while z < _meta - 220.0:
		var nx: float = [-6.6, -2.3, 2.3, 6.6][rn.randi() % 4]
		if absf(nx - x) < 1.0:
			nx = -nx
		x = nx
		_dest.append([z, x, 34.0])
		if rn.randf() < 0.35:
			_dest.append([z, x + (8.8 if x < 0.0 else -8.8), 34.0])
		z += rn.randf_range(150.0, 250.0)
	# tráfico: por la izquierda los que van y por la derecha los que vienen, como allí
	z = 560.0
	while z < _meta - 300.0:
		var va := rn.randf() < 0.62
		_traf.append({"z": z, "x": (5.6 if va else -5.6) + rn.randf_range(-0.7, 0.7), "v": rn.randf_range(13.0, 19.0) * (1.0 if va else -1.0), "tipo": ["kei0", "kei1", "kei2", "kei0", "bus"][rn.randi() % 5], "golpe": -1.0, "vel": Vector3.ZERO, "p": Vector3.ZERO})
		z += rn.randf_range(240.0, 420.0)


func proyecta(c: CocheSim) -> Vector3:
	return Vector3(c.pos.z, c.pos.x, int(clampf(c.pos.z, 0.0, 6790.0) / 5.0))


## Aquí todos corren: hasta el primer cacharro pasa de 230, y el que lleva motor, de 400
func _pon_a_punto(c: CocheSim) -> void:
	var st: Dictionary = c.st
	st["recta"] = true
	var t0 := clampf(float(st["top_caja"]), 5.0, 130.0)
	var tope := 64.0 + 0.62 * t0
	var kg := float(st["masa_kg"])
	var p := 215.0 + 0.45 * clampf(float(st["hp"]) * 634.0 / maxf(300.0, kg), 0.0, 1400.0)          # W/kg
	st["hp"] = p * kg / 634.0
	st["top_caja"] = tope
	st["top"] = tope
	st["top_kmh"] = tope * 3.6
	st["cda"] = 0.5 * p * kg / (0.6 * tope * tope * tope)
	st["grip_duro"] = clampf(float(st["grip_duro"]) * 1.35, 1.6, 3.0)
	st["grip_arena"] = maxf(float(st["grip_arena"]), float(st["grip_duro"]) * 0.8)
	st["umbral_vuelco"] = 900.0
	st["baile"] = 0.0
	st["viento_k"] = 0.0
	st["giro_resp"] = maxf(4.0, float(st["giro_resp"]))
	st["vel_rueda"] = maxf(float(st["vel_rueda"]), tope * 1.6)
	st["desgaste_k"] = float(st["desgaste_k"]) * 0.25
	st["calor_k"] = float(st.get("calor_k", 1.0)) * 0.4
	st["consumo"] = minf(float(st["consumo"]) * 0.3, float(st["deposito"]) / 230.0 / sqrt(maxf(0.3, (kg + Datos.peso_combustible(float(st["deposito"]), float(st.get("kg_litro", 0.75)))) / 1000.0)))


func paso(dt: float) -> void:
	t = carrera.tiempo
	var corre: bool = carrera.estado == "corriendo"
	for c: CocheSim in carrera.coches:
		if not c.remoto and not bool(c.st.get("recta", false)):
			_pon_a_punto(c)
		_coche(c, dt, corre)
	if corre:
		_choca_trafico()
	carrera._frena_en_meta(dt)
	if corre and not _acabado and carrera.rol != "cliente" and not carrera.demo:
		if carrera.jugadores_coches.all(func(c): return c.llegada >= 0.0) and not carrera.jugadores_coches.is_empty():
			_acabado = true
			carrera._fin_t = 6.0


func _coche(c: CocheSim, dt: float, corre: bool) -> void:
	var i := c.id
	if corre:
		_punta[i] = maxf(_punta[i], c.vf * 3.6)
		if c.es_jugador:
			_letrero(c)
	if corre and c.llegada < 0.0 and c.avance >= _meta:
		carrera._llega(c)
		if c.es_jugador:
			c.avisar("¡META!  %dº · PUNTA %d KM/H" % [carrera._llegados, int(_punta[i])], 4.0)
	if c.remoto or c.rebobina_t > 0.0 or c.golf != null and c.golf.fase != "libre":
		return
	_orillas(c)
	var y := _y(c.pos.z)
	var sube := c.pos.y - y
	if sube > 2.5:          # se vuela, pero sin eternizarse: aquí se viene a correr
		c.vel.y -= (7.0 + 1.6 * minf(sube, 16.0)) * dt * smoothstep(2.5, 7.0, sube)
	if not c.en_suelo and c.base.y.y > 0.0:          # y se cae con las ruedas hacia donde va la carretera
		var cu := (_y(c.pos.z + 4.0) - _y(c.pos.z - 4.0)) / 8.0
		var ez := Vector3(sin(c.yaw), cu, cos(c.yaw)).normalized()
		var ex := Vector3.UP.cross(ez).normalized()
		c.base = c.base.orthonormalized().slerp(Basis(ex, ez.cross(ex), ez), minf(1.0, dt * (6.0 if sube < 3.0 and c.vel.y < 0.0 else 1.4)))
		c.giro_aire *= exp(-3.0 * dt)
	if not corre or c.llegada >= 0.0:
		return
	if c.en_suelo and c.gas > 0.5 and c.motor_on and c.base.z.y > 0.02:          # el muro no ahoga a nadie
		c.vel += c.base.z * (9.8 * 0.80 * minf(c.base.z.y, 0.4)) * dt
	if t > _brillo[i]:
		for q: Array in _dest:
			if absf(c.pos.z - float(q[0])) < float(q[2]) * 0.5 and absf(c.pos.x - float(q[1])) < 2.1 + c.radio_c * 0.4 and sube < 2.0:
				_brillo[i] = t + 1.1
				if c.es_jugador:
					c.suena("turbo", 0.9)
					c.avisar("¡DESTELLO!", 0.5)
				break
	if t < _brillo[i]:
		c.vel.z += 21.0 * dt * clampf(1.6 - c.vf / (float(c.st["top"]) * 1.35), 0.0, 1.0)
	if c.gas > 0.5 and c.motor_on and absf(c.vf) < 1.4 and c.volcado_t <= 0.0 and c.parado_t <= 0.0 and c.hielo_t <= 0.0 and c.rezo_t <= 0.0 and t > 4.0:
		c.varado_t += dt
		if c.varado_t > 2.2:
			_grua(c)
			c.vel = Vector3(0, 0, 14.0)
	else:
		c.varado_t = maxf(0.0, c.varado_t - dt * 2.0)
	if absf(c.avance - _av_ant[i]) > 6.0 or c.gas < 0.2:
		_av_ant[i] = c.avance
		_av_t[i] = t
	elif t - _av_t[i] > 4.0:
		_av_t[i] = t
		_grua(c)


func _letrero(c: CocheSim) -> void:
	var k := 0
	for j in ZONAS.size():
		if c.avance >= float(ZONAS[j][0]):
			k = j
	if k > _zona[c.id]:
		if _zona[c.id] >= 0 and not c.remoto:
			c.avisar(str(ZONAS[k][1]), 1.5)
		_zona[c.id] = k


func _grua(c: CocheSim) -> void:
	c.pos = Vector3(clampf(c.pos.x, -6.0, 6.0), _y(c.pos.z) + 1.0, c.pos.z)
	c.yaw = 0.0
	c.vel = Vector3.ZERO
	c.vf = 0.0
	c.varado_t = 0.0
	c.volcado_t = 0.0
	c._orientar()


## Quitamiedos, pretiles y pies de torii: se roza, saltan chispas y se sigue
func _orillas(c: CocheSim) -> void:
	for q in 2:
		var k := 0.75 if q == 0 else -0.75
		var ox := c.base.z.x * c.semi * k
		var x := c.pos.x + ox
		var z := c.pos.z + c.base.z.z * c.semi * k
		var lim := ancho(z) - c.radio_c * 0.85
		var mete := absf(x) - lim
		if mete <= 0.0:
			continue
		var n := -signf(x)
		c.pos.x += n * minf(mete, 3.0)
		var vn := c.vel.x * n
		if vn < 0.0:
			var f := -vn
			c.vel.x -= n * vn * 1.18
			c.vel.z *= 1.0 - minf(0.10, 0.004 + f * 0.005)
			c.yaw = lerp_angle(c.yaw, -n * -0.03, minf(0.5, 0.10 + f * 0.015))
			if f > 9.0:
				c.danar((f - 9.0) * 0.015, Vector3(-n, 0, 0), 0.2)
				c.golpe = maxf(c.golpe, clampf(f / 26.0, 0.2, 1.0))
				c.golpe_dir = Vector3(-n, 0, 0)
			if carrera._t_chispa <= 0.0 and carrera._cerca_camara(c.pos, 60.0):
				carrera._t_chispa = 0.06
				carrera._echar_chispas(Vector3(x - n * 0.4, c.pos.y + 0.6, z))
	if c.pos.z < -100.0:          # el fondo de la cochera
		c.pos.z = -100.0
		c.vel.z = maxf(0.0, c.vel.z)


# ------------------------------------------------------------------ tráfico

func _sitio(o: Dictionary) -> Vector3:
	var z := float(o["z"]) + float(o["v"]) * t
	return Vector3(float(o["x"]), _y(z), z)


func _choca_trafico() -> void:
	for o: Dictionary in _traf:
		if float(o["golpe"]) >= 0.0:
			continue
		var p := _sitio(o)
		if p.z < 60.0 or p.z > _meta + 250.0:
			continue
		var la := 4.6 if o["tipo"] == "bus" else 1.9
		var an := 1.3 if o["tipo"] == "bus" else 0.85
		for c: CocheSim in carrera.coches:
			if absf(c.pos.z - p.z) < la + c.semi + absf(c.vf) * 0.008 and absf(c.pos.x - p.x) < an + c.radio_c * 0.85 and c.pos.y - p.y < 2.2 and c.vf > 3.0:
				o["golpe"] = t
				o["p"] = p
				o["vel"] = Vector3(signf(p.x - c.pos.x + 0.01) * 9.0, 11.0 + minf(9.0, c.vf * 0.10), c.vf * 0.75)
				if not c.remoto and not c.atraviesa():
					var k := 0.62 if o["tipo"] == "bus" else 0.80
					c.vel.z *= k
					c.vel.x += signf(c.pos.x - p.x + 0.01) * 3.5
					c.danar(0.06, Vector3(0, 0, 1), 0.2)
					c.golpe = maxf(c.golpe, 0.7)
				if c.es_jugador and not c.remoto:
					c.avisar("¡ADIÓS FURGONETA!" if o["tipo"] != "bus" else "¡PERDÓN, SEÑORES!", 1.0)
				if carrera._cerca_camara(p, 140.0):
					Son.en("golpe3", p, 1.0, randf_range(0.8, 1.0))
					carrera._saltar_trozos(p + Vector3(0, 1.0, 0), Vector3(0, 7.0, c.vf * 0.6), 14, Color(0.9, 0.92, 0.95))
				break


# ------------------------------------------------------------------ rivales

func ia(c: CocheSim, azar: float) -> void:
	var v := maxf(0.0, c.vf)
	var mira := 16.0 + v * 0.70
	var l := clampf(c.ia_carril / 42.0, -1.0, 1.0) * 7.4
	if c.pos.z < PUERTA + 6.0:
		l = clampf(c.pos.x, -8.6, 8.6)
	elif c.id % 3 != 0:          # dos de cada tres van a por los destellos
		for q: Array in _dest:
			var d := float(q[0]) - c.pos.z
			if d > 4.0 and d < 40.0 + v * 1.6 and absf(float(q[1]) - c.pos.x) < 7.0:
				l = float(q[1])
				break
	for o: Dictionary in _traf:          # y nadie quiere comerse el autobús
		if float(o["golpe"]) >= 0.0:
			continue
		var p := _sitio(o)
		var d := p.z - c.pos.z
		if d > -4.0 and d < 30.0 + (v - float(o["v"])) * 1.5 and absf(p.x - l) < 3.4:
			l = p.x + (-4.2 if p.x > 0.0 else 4.2) * (1.0 if c.id % 4 != 0 or absf(p.x) > 6.0 else -0.85)
	l = clampf(l, -ancho(c.pos.z + mira) + 2.6, ancho(c.pos.z + mira) - 2.6)
	c.ia_yaw = atan2(l - c.pos.x, mira) + azar * 0.12
	c.set_meta("tope_curva", 999.0)


# ------------------------------------------------------------------ cámara

func corrige_camara(p: Vector3, coche: Vector3) -> Vector3:
	var lim := ancho(p.z) - 0.8
	p.x = clampf(p.x, -lim, lim)
	if p.z < PUERTA:
		p.y = minf(p.y, _y(p.z) + 5.6)
		p.z = maxf(p.z, -102.5)
	elif coche.z > 4000.0 and coche.z < 4575.0:          # por debajo de los toriis
		p.y = minf(p.y, _y(p.z) + 5.4)
	return p


func camara_fin(c: CocheSim, cam: Camera3D) -> bool:
	if carrera.estado == "cuenta" and float(carrera.cuenta) > 0.75:          # desde detrás y casi en el suelo: el coche a contraluz delante de la persiana
		var u := clampf((3.0 - float(carrera.cuenta)) / 2.25, 0.0, 1.0)
		var de := Vector3(clampf(c.pos.x * 0.72, -9.0, 9.0), _y(c.pos.z) + 1.25 + u * 0.9, maxf(-102.0, c.pos.z - 8.6 + u * 0.8))
		cam.global_transform = Transform3D(Basis.looking_at(Vector3(c.pos.x * 0.55, 102.9, PUERTA) - de), de)
		return true
	if c.llegada >= 0.0 and t - c.llegada > 1.0:          # desde la playa, con el gran torii y el coche que llega
		var u := t - c.llegada - 1.0
		var de := Vector3(-9.0 + u * 1.6, _y(c.pos.z) + 2.2 + u * 0.35, c.pos.z - 15.0 + u * 0.8)
		cam.global_transform = Transform3D(Basis.looking_at(Vector3(c.pos.x * 0.5, _y(c.pos.z) + 5.5, c.pos.z + 40.0) - de), de)
		return true
	return false


# ------------------------------------------------------------------ dibujo: gouache y luz plana, igual en modo normal y en el compatible

const COMUN := "
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, %s;
uniform vec3 niebla = vec3(0.70, 0.84, 0.95);
uniform float reloj = 0.0;
varying float bru;
varying vec3 mun;
float bruma(vec3 p, vec3 o) {
	float d = distance(p, o);
	return clamp(1.0 - exp(-pow(d * 0.00062, 1.5)), 0.0, 0.92);
}
"

const OBRA := "
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float corte = 0.0;
void vertex() {
	mun = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	bru = bruma(mun, CAMERA_POSITION_WORLD);
}
void fragment() {
	vec4 x = texture(tex, UV);
	if (x.a < corte) discard;
	ALBEDO = mix(x.rgb * COLOR.rgb * 2.0, niebla, bru);
}
"

const LISO := "
void vertex() {
	mun = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	bru = bruma(mun, CAMERA_POSITION_WORLD);
}
void fragment() { ALBEDO = mix(COLOR.rgb * 2.0, niebla, bru); }
"

const TELA := "
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
void vertex() {
	float a = COLOR.a;
	mun = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float f = reloj * 5.5 + mun.z * 0.21 + mun.y * 0.4;
	VERTEX.z += sin(f - a * 5.0) * 0.55 * a;
	VERTEX.y += sin(f * 0.7 - a * 3.6) * 0.42 * a - a * a * 0.5;
	bru = bruma(mun, CAMERA_POSITION_WORLD);
}
void fragment() {
	vec4 x = texture(tex, UV);
	if (x.a < 0.5) discard;
	ALBEDO = mix(x.rgb * COLOR.rgb * 2.0, niebla, bru);
}
"

const LAMINA := "
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float corte = 0.42;
uniform float mece = 0.35;
void vertex() {
	vec3 pie = VERTEX;
	vec3 v = pie - CAMERA_POSITION_WORLD;
	vec3 d = normalize(cross(vec3(0.0, 1.0, 0.0), -vec3(v.x, 0.0, v.z) + vec3(0.0, 0.0, 0.001)));
	float k = UV2.y;
	VERTEX = pie + d * (UV2.x + sin(reloj * 1.7 + pie.z * 0.35 + pie.x) * mece * k * k * 0.012) + vec3(0.0, k, 0.0);
	mun = VERTEX;
	bru = bruma(pie, CAMERA_POSITION_WORLD);
}
void fragment() {
	vec4 x = texture(tex, UV);
	if (x.a < corte) discard;
	ALBEDO = mix(x.rgb * COLOR.rgb * 2.0, niebla * vec3(0.92, 0.97, 1.0), bru);
}
"

const SUELO := "
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D piedra : source_color, filter_linear_mipmap, repeat_enable;
void vertex() {
	mun = VERTEX;
	bru = bruma(mun, CAMERA_POSITION_WORLD);
}
void fragment() {
	vec3 g = texture(tex, mun.xz * 0.115).rgb;
	vec3 h = texture(tex, mun.xz * 0.013 + 0.3).rgb;
	vec3 c = g * mix(vec3(1.0), h * 2.1, 0.45);
	vec3 r = texture(piedra, vec2((mun.x + mun.z) * 0.045, mun.y * 0.055)).rgb * vec3(1.02, 0.98, 1.04);
	c = mix(c, r, smoothstep(0.35, 0.65, COLOR.a + (g.g - 0.55) * 0.5));
	ALBEDO = mix(c * COLOR.rgb * 2.0, niebla, bru);
}
"

const CALZADA := "
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D som : filter_linear_mipmap_anisotropic, repeat_enable;
void vertex() {
	mun = VERTEX;
	bru = bruma(mun, CAMERA_POSITION_WORLD);
}
void fragment() {
	vec3 c = texture(tex, mun.xz * vec2(0.13, 0.045)).rgb;
	float s = texture(som, vec2(0.5 - mun.x * 0.05, mun.z * 0.0125)).r;
	c *= mix(vec3(1.0), vec3(0.56, 0.52, 0.80), (1.0 - s) * COLOR.a);
	c = mix(c, vec3(1.0), 0.10 * smoothstep(60.0, 260.0, distance(mun, CAMERA_POSITION_WORLD)));
	ALBEDO = mix(c * COLOR.rgb * 1.84, niebla, bru * 0.8);
}
"

const AGUA := "
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D nubes : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 hondo = vec3(0.16, 0.42, 0.74);
uniform vec3 claro = vec3(0.62, 0.83, 0.95);
uniform float esc = 0.02;
uniform float corre = 0.0;
void vertex() {
	mun = VERTEX;
	bru = bruma(mun, CAMERA_POSITION_WORLD);
}
void fragment() {
	vec3 v = normalize(mun - CAMERA_POSITION_WORLD);
	float f = pow(1.0 - clamp(-v.y, 0.0, 1.0), 3.0);
	vec2 q = mun.xz * esc;
	vec3 a = texture(tex, q + vec2(reloj * 0.012 + reloj * corre, 0.0)).rgb;
	vec3 b = texture(tex, q * 0.31 - vec2(reloj * 0.006, 0.1)).rgb;
	vec3 c = mix(hondo, claro, clamp(f * 0.95 + (a.g - 0.55) * 0.75 + (b.g - 0.55) * 0.55, 0.0, 1.0));
	float br = smoothstep(0.80, 0.92, a.r * 0.55 + b.r * 0.55);
	c = mix(c, vec3(1.0), br * 0.75);
	ALBEDO = mix(c, niebla, bru * 0.75);
}
"

const CASCADA := "
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
void vertex() { mun = VERTEX; bru = bruma(mun, CAMERA_POSITION_WORLD); }
void fragment() {
	float a = texture(tex, vec2(UV.y * 1.2 + reloj * 0.55, UV.x * 1.4)).r;
	float b = texture(tex, vec2(UV.y * 0.6 + reloj * 0.35, UV.x * 0.7 + 0.3)).r;
	ALBEDO = mix(mix(vec3(0.62, 0.80, 0.94), vec3(1.0), smoothstep(0.25, 0.75, a * 0.6 + b * 0.5)), niebla, bru);
}
"

const SOMBRA := "
void vertex() { mun = VERTEX; bru = bruma(mun, CAMERA_POSITION_WORLD); }
void fragment() { ALBEDO = COLOR.rgb * 2.0; ALPHA = COLOR.a * (1.0 - bru); }
"

const COCHERA := "
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float abre = 0.0;
void vertex() { mun = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 c = texture(tex, UV).rgb * COLOR.rgb * 2.0;
	float d = 13.0 - mun.z;
	float h = mun.y - 100.0;
	float hp = abre * 7.3;
	// lo que se ve de la puerta desde aquí: de la rendija sale un abanico que barre el suelo hacia dentro
	float cae = exp(-max(d, 0.0) / (9.0 + 90.0 * abre));
	float alto = smoothstep(hp + 0.6 + d * (0.03 + 0.10 * abre), hp * 0.2 - 0.6, h);
	float lado = smoothstep(17.0, 9.0, abs(mun.x) + (1.0 - abre) * 1.5);
	float l = cae * alto * mix(1.0, lado, 0.35);
	float filo = exp(-max(d, 0.0) * 1.1) * exp(-h * 1.4) * smoothstep(0.0, 0.03, abre + 0.02);
	vec3 luz = vec3(0.115, 0.120, 0.105) + mix(vec3(0.62, 0.92, 1.20), vec3(0.66, 0.68, 0.62), abre) * l * (0.85 - 0.25 * abre) + vec3(1.0, 1.25, 1.5) * filo * (1.0 - abre * 0.8) + vec3(0.30, 0.31, 0.27) * abre;
	ALBEDO = c * luz;
}
"

const HAZ := "
uniform float abre = 0.0;
varying vec3 p;
void vertex() { p = VERTEX; mun = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float r = smoothstep(0.0, 0.05, abre + 0.012) * (1.0 - smoothstep(0.55, 1.0, abre));
	ALBEDO = vec3(0.70, 0.88, 1.0);
	ALPHA = clamp(COLOR.a * r * (0.70 + 0.15 * smoothstep(0.0, 0.3, abre)), 0.0, 1.0);
}
"

const DESTELLO := "
varying float al;
void vertex() {
	vec3 b = VERTEX;
	vec3 v = b - CAMERA_POSITION_WORLD;
	float d = length(v);
	float p = 0.5 + 0.5 * sin(reloj * (5.0 + COLOR.r * 7.0) + COLOR.g * 40.0);
	float g = UV2.x * (0.55 + 0.75 * p) * (1.0 + d * 0.006);
	vec3 x = normalize(cross(vec3(0.0, 1.0, 0.0), v));
	vec3 y = cross(normalize(v), x);
	VERTEX = b + (x * (UV.x - 0.5) + y * (UV.y - 0.5)) * 2.0 * g + vec3(0.0, 0.10, 0.0);
	al = smoothstep(900.0, 500.0, d) * (0.5 + 0.5 * p);
	mun = VERTEX;
}
void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	float r = length(q);
	float c = smoothstep(0.42, 0.10, r) + smoothstep(0.10, 0.0, abs(q.x * q.y) * 5.0) * smoothstep(1.0, 0.0, r) * 0.8 + 0.35 * smoothstep(1.0, 0.0, r);
	ALBEDO = mix(vec3(1.0, 0.93, 0.60), vec3(1.0), smoothstep(0.4, 1.0, c));
	ALPHA = clamp(c, 0.0, 1.0) * al;
}
"

const PETALO := "
varying float al;
varying vec2 u;
void vertex() {
	vec3 b = vec3(UV2.x, UV2.y, COLOR.r);
	vec3 o = CAMERA_POSITION_WORLD;
	vec3 l = vec3(40.0, 14.0, 70.0);
	vec3 v = vec3(-2.6, -1.3, 1.2);
	vec3 p = mod(b * l + v * (reloj + b.x * 5.0) + vec3(sin(reloj * 1.3 + b.z * 30.0) * 1.2, 0.0, 0.0) - o, l) - l * 0.5 + o;
	p.z += 18.0;
	float zo = smoothstep(4540.0, 4640.0, o.z) * smoothstep(5480.0, 5330.0, o.z) + 0.35 * smoothstep(20.0, 60.0, o.z) * smoothstep(560.0, 440.0, o.z);
	float a = reloj * (2.0 + b.y * 3.0) + b.z * 20.0;
	vec3 e = normalize(p - o);
	vec3 x = normalize(cross(vec3(0.0, 1.0, 0.0), e));
	vec3 y = cross(e, x);
	u = VERTEX.xy;
	VERTEX = p + (x * (u.x * cos(a) - u.y * sin(a) * 0.5) + y * (u.x * sin(a) + u.y * cos(a) * 0.5)) * 0.085 * step(b.x, zo);
	al = step(b.x, zo);
}
void fragment() { if (length(u) > 1.0) discard; ALBEDO = mix(vec3(0.97, 0.70, 0.84), vec3(1.0, 0.93, 0.96), step(0.0, u.x)); }
"

const CIELO := "
uniform sampler2D sierra : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D volcan : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D nubes : source_color, filter_linear_mipmap, repeat_disable;
varying vec3 dir;
void vertex() {
	dir = VERTEX;
	VERTEX = VERTEX * 2300.0 + CAMERA_POSITION_WORLD;
}
vec3 nube(vec3 c, float az, float el, vec2 p, vec2 t, int k, float fu) {
	vec2 q = vec2((az - p.x) / t.x + 0.5, 0.5 - (el - p.y) / t.y);
	if (q.x < 0.0 || q.x > 1.0 || q.y < 0.0 || q.y > 1.0) return c;
	vec4 n = textureLod(nubes, (clamp(q, vec2(0.004), vec2(0.996)) + vec2(float(k % 2), float(k / 2))) * 0.5, 1.0);
	return mix(c, n.rgb, n.a * fu);
}
void fragment() {
	vec3 v = normalize(dir);
	float az = atan(v.x, v.z);          // 0 = hacia la meta
	float el = v.y;
	float h = clamp(el, 0.0, 1.0);
	vec3 c = mix(vec3(0.74, 0.88, 0.96), vec3(0.36, 0.66, 0.88), smoothstep(0.0, 0.22, h));
	c = mix(c, vec3(0.13, 0.42, 0.76), smoothstep(0.16, 0.75, h));
	float m = reloj * 0.0012;
	c = nube(c, az, el, vec2(0.62 - m, 0.215), vec2(0.86, 0.34), 0, 1.0);
	c = nube(c, az, el, vec2(-0.72 - m, 0.19), vec2(0.74, 0.28), 1, 1.0);
	c = nube(c, az, el, vec2(1.55 - m, 0.26), vec2(1.0, 0.42), 2, 1.0);
	c = nube(c, az, el, vec2(-1.62 - m, 0.25), vec2(1.0, 0.40), 0, 1.0);
	c = nube(c, az, el, vec2(2.65 - m, 0.22), vec2(0.9, 0.34), 1, 1.0);
	c = nube(c, az, el, vec2(-2.6 - m, 0.24), vec2(1.0, 0.38), 2, 1.0);
	c = nube(c, az, el, vec2(0.10 - m * 2.0, 0.40), vec2(0.60, 0.16), 3, 0.85);
	c = nube(c, az, el, vec2(-0.36 - m * 2.0, 0.52), vec2(0.62, 0.15), 3, 0.7);
	vec2 q = vec2(0.5 - (az + 0.085) / 0.62, 1.0 - (el + 0.012) / 0.235);
	if (q.x > 0.0 && q.x < 1.0 && q.y > 0.0 && q.y < 1.0) { vec4 n = textureLod(volcan, q, 0.0); c = mix(c, n.rgb, n.a); }
	// la sierra se abre delante para que se vea el volcán
	float ab = smoothstep(0.10, 0.62, abs(az + 0.05));
	float s = 0.5 - (el + 0.02) / (0.17 * mix(0.42, 1.0, ab)) * 0.5;
	if (s > 0.005 && s < 0.5) { vec4 n = textureLod(sierra, vec2(-az * 0.3183 * 1.0, s), 0.0); c = mix(c, n.rgb, n.a); }
	else if (s >= 0.5) c = vec3(0.70, 0.84, 0.95);
	ALBEDO = c;
}
"

const TEX := {"madera": "madera", "yeso": "yeso", "hormigon": "hormigon", "kawara": "kawara", "paja": "paja", "sillares": "sillares", "tierra": "tierra", "chapa": "chapa", "cosas": "cosas", "roca": "roca", "tela": "cosas", "arboles": "arboles", "copas": "copas", "matas": "matas", "suelo": "hierba", "calzada": "asfalto", "verde": "hierba", "rio": "agua", "lago": "agua", "mar": "agua", "arrozal": "agua", "cascada": "agua"}
const VISTA := {"matas": 230.0, "cosas": 620.0, "tela": 520.0, "sombra": 420.0, "madera": 620.0, "tierra": 420.0, "arrozal": 900.0, "verde": 900.0, "sillares": 800.0, "arboles": 1300.0, "copas": 1100.0, "suelo": 2600.0, "calzada": 1900.0, "liso": 1300.0}
const RELOJ := ["tela", "arboles", "copas", "matas", "rio", "lago", "mar", "arrozal", "cascada", "destello", "petalo", "cielo"]


func _mat(nom: String) -> ShaderMaterial:
	if _mats.has(nom):
		return _mats[nom]
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	var modo := "cull_back"
	var cod := OBRA
	match nom:
		"liso":
			cod = LISO
		"tela":
			cod = TELA
			modo = "cull_disabled"
		"arboles", "copas", "matas":
			cod = LAMINA
			modo = "cull_disabled"
		"suelo":
			cod = SUELO
		"calzada":
			cod = CALZADA
		"rio", "lago", "mar", "arrozal":
			cod = AGUA
			modo = "cull_disabled"
		"cascada":
			cod = CASCADA
			modo = "cull_disabled"
		"sombra":
			cod = SOMBRA
			modo = "cull_disabled, blend_mix, depth_draw_never"
		"haz":
			cod = HAZ
			modo = "cull_disabled, blend_add, depth_draw_never"
		"destello":
			cod = DESTELLO
			modo = "cull_disabled, blend_mix, depth_draw_never"
		"petalo":
			cod = PETALO
			modo = "cull_disabled"
		"cielo":
			cod = CIELO
			modo = "cull_disabled"
	if nom.begins_with("cochera"):
		cod = COCHERA
		modo = "cull_disabled"
	sh.code = COMUN % modo + cod
	if Datos.compatible:
		sh.code = sh.code.replace("filter_linear_mipmap_anisotropic", "filter_linear_mipmap")
	m.shader = sh
	var te := nom.get_slice("|", 1) if nom.begins_with("cochera|") else str(TEX.get(nom, ""))
	if te == "liso" or nom == "cochera":
		var im := Image.create(4, 4, false, Image.FORMAT_RGB8)
		im.fill(Color.WHITE)
		m.set_shader_parameter("tex", ImageTexture.create_from_image(im))
	elif te != "":
		m.set_shader_parameter("tex", Datos.tex("res://texturas/va_%s.png" % te))
	match nom:
		"cosas":
			m.set_shader_parameter("corte", 0.5)
		"suelo":
			m.set_shader_parameter("piedra", Datos.tex("res://texturas/va_roca.png"))
		"calzada":
			m.set_shader_parameter("som", Datos.tex("res://texturas/va_sombras.png"))
		"matas":
			m.set_shader_parameter("mece", 9.0)
		"copas":
			m.set_shader_parameter("mece", 0.7)
		"arrozal":
			m.set_shader_parameter("hondo", Vector3(0.36, 0.58, 0.72))
			m.set_shader_parameter("claro", Vector3(0.80, 0.92, 0.98))
			m.set_shader_parameter("esc", 0.035)
		"rio":
			m.set_shader_parameter("hondo", Vector3(0.10, 0.44, 0.56))
			m.set_shader_parameter("claro", Vector3(0.60, 0.88, 0.90))
			m.set_shader_parameter("corre", 0.05)
		"mar":
			m.set_shader_parameter("esc", 0.012)
		"cielo":
			for q in ["sierra", "volcan", "nubes"]:
				m.set_shader_parameter(q, Datos.tex("res://texturas/va_%s.png" % q))
	_mats[nom] = m
	return m


func _pon(malla: Mesh, mat: String, hasta := 0.0, padre: Node = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malla
	mi.material_override = _mat(mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = hasta
	(padre if padre != null else self).add_child(mi)
	return mi


func montar(baja: bool) -> void:
	_baja = baja
	var r := load("res://modelos/recta.res") as Resource
	var d: Dictionary = r.get_meta("mallas")
	await Datos.respira("recta")
	var k := 0
	for nom: String in d:
		if nom.begins_with("*"):
			continue
		var mat := nom.get_slice("@", 0)
		var ve := float(VISTA.get(mat, 900.0))
		if mat in ["mar", "lago", "rio"] or mat.begins_with("cochera"):
			ve = 0.0
		elif baja:
			ve *= 0.55 if mat in ["matas", "cosas", "tela", "madera"] else 0.8
		var mi := _pon(d[nom], mat, ve)
		if mat.begins_with("cochera"):
			mi.visibility_range_end = 420.0
		k += 1
		if k % 24 == 0:
			await Datos.respira("recta")
	_n_pers = _pon(d["*persiana"], "cochera")
	_n_pers.position = Vector3(0, 100, PUERTA - 0.1)
	_pon(_malla_haz(), "haz", 300.0)
	var ci := SphereMesh.new()
	ci.radius = 1.0
	ci.height = 2.0
	ci.radial_segments = 24
	ci.rings = 14
	_pon(ci, "cielo").custom_aabb = AABB(Vector3(-9000, -9000, -9000), Vector3(18000, 18000, 18000))
	_pon(_malla_petalos(90 if baja else 260), "petalo").custom_aabb = AABB(Vector3(-9000, -900, -9000), Vector3(18000, 1800, 18000))
	# el tren bala: morro, vagones y cola
	for i in 8:
		var n := Node3D.new()
		add_child(n)
		for par: Array in [["*vagon|cosas", "cosas"], ["*vagon|liso", "liso"]] if i > 0 and i < 7 else [["*morro|liso", "liso"]]:
			_pon(d[par[0]], par[1], 1100.0, n)
		n.visible = false
		_n_tren.append(n)


## Lo que depende de la carrera (destellos y tráfico) se monta cuando ya se sabe cuál es
func _monta_carrera() -> void:
	var d: Dictionary = (load("res://modelos/recta.res") as Resource).get_meta("mallas")
	for o: Dictionary in _traf:
		var n := Node3D.new()
		add_child(n)
		_pon(d["*%s|liso" % o["tipo"]], "liso", 700.0, n)
		if d.has("*%s|cosas" % o["tipo"]):
			_pon(d["*%s|cosas" % o["tipo"]], "cosas", 400.0, n)
		_n_traf.append(n)
	var v := PackedVector3Array()
	var u := PackedVector2Array()
	var u2 := PackedVector2Array()
	var c := PackedColorArray()
	var ix := PackedInt32Array()
	var rn := RandomNumberGenerator.new()
	rn.seed = 7
	var pon := func(p: Vector3, g: float) -> void:
		var j := v.size()
		var co := Color(rn.randf(), rn.randf(), 0.0)
		for q in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			v.append(p)
			u.append(q)
			u2.append(Vector2(g, 0))
			c.append(co)
		ix.append_array([j, j + 1, j + 2, j, j + 2, j + 3])
	for q: Array in _dest:
		for i in (22 if _baja else 40):
			var z := float(q[0]) + (rn.randf() - 0.5) * float(q[2])
			pon.call(Vector3(float(q[1]) + rn.randf_range(-1.7, 1.7), _y(z), z), rn.randf_range(0.16, 0.42))
	for i in (260 if _baja else 640):          # y brillos sueltos por todo el asfalto, como en el bosque
		var z := rn.randf_range(560.0, 1230.0) if i % 2 == 0 else rn.randf_range(60.0, _meta)
		pon.call(Vector3(rn.randf_range(-9.0, 9.0), _y(z), z), rn.randf_range(0.05, 0.13))
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = u
	a[Mesh.ARRAY_TEX_UV2] = u2
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	_pon(m, "destello")
	# una banda clara debajo de cada tanda, para verla venir de lejos
	var b := SurfaceTool.new()
	b.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Array in _dest:
		for i in 6:
			var z0 := float(q[0]) + (i / 6.0 - 0.5) * float(q[2])
			var z1 := z0 + float(q[2]) / 6.0
			var x := float(q[1])
			var f0 := 0.55 * sin(PI * i / 6.0)
			var f1 := 0.55 * sin(PI * (i + 1) / 6.0)
			for e: Array in [[-2.0, 0.0], [0.0, 2.0]]:
				var p := [Vector3(x + e[0], _y(z0) + 0.045, z0), Vector3(x + e[1], _y(z0) + 0.045, z0), Vector3(x + e[1], _y(z1) + 0.045, z1), Vector3(x + e[0], _y(z1) + 0.045, z1)]
				var al := [f0 if e[0] == 0.0 else 0.0, f0 if e[1] == 0.0 else 0.0, f1 if e[1] == 0.0 else 0.0, f1 if e[0] == 0.0 else 0.0]
				for w in [0, 1, 2, 0, 2, 3]:
					b.set_color(Color(0.5, 0.46, 0.28, al[w]))
					b.add_vertex(p[w])
	_pon(b.commit(), "sombra")


func _malla_haz() -> ArrayMesh:          # el resplandor de la rendija: láminas tumbadas y de pie que se apagan hacia dentro
	var b := SurfaceTool.new()
	b.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Array in [[0.05, 0.06, 34.0, 1.0], [0.10, 2.4, 10.0, 0.42], [0.10, 1.0, 18.0, 0.42]]:
		var z := PUERTA - 0.25
		var p := [Vector3(11.0, 100.0 + q[0], z), Vector3(-11.0, 100.0 + q[0], z), Vector3(-12.8, 100.0 + q[1], z - q[2]), Vector3(12.8, 100.0 + q[1], z - q[2])]
		for w in [0, 1, 2, 0, 2, 3]:
			b.set_color(Color(1, 1, 1, q[3] if w < 2 else 0.0))
			b.add_vertex(p[w])
	for w in [0, 1, 2, 0, 2, 3]:          # el filo de luz
		b.set_color(Color(1, 1, 1, 1.0 if w < 2 else 0.0))
		b.add_vertex([Vector3(11.1, 100.0, PUERTA - 0.22), Vector3(-11.1, 100.0, PUERTA - 0.22), Vector3(-11.1, 100.55, PUERTA - 0.22), Vector3(11.1, 100.55, PUERTA - 0.22)][w])
	return b.commit()


func _malla_petalos(n: int) -> ArrayMesh:
	var v := PackedVector3Array()
	var u2 := PackedVector2Array()
	var c := PackedColorArray()
	for i in n:
		var b := Vector3(float(i) / n, randf(), randf())
		for q in [Vector3(-1, -1, 0), Vector3(1, -1, 0), Vector3(1, 1, 0), Vector3(-1, -1, 0), Vector3(1, 1, 0), Vector3(-1, 1, 0)]:
			v.append(q)
			u2.append(Vector2(b.x, b.y))
			c.append(Color(b.z, 0, 0))
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV2] = u2
	a[Mesh.ARRAY_COLOR] = c
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


# ------------------------------------------------------------------ cada cuadro

func _process(dt: float) -> void:
	if carrera == null:
		return
	if _n_traf.is_empty() and not _traf.is_empty():
		_monta_carrera()
	var ti := Time.get_ticks_msec() * 0.001
	for nom: String in RELOJ:
		if _mats.has(nom):
			(_mats[nom] as ShaderMaterial).set_shader_parameter("reloj", fmod(ti, 3600.0))
	_mueve_puerta(dt)
	_mueve_trafico()
	_mueve_tren(dt)


func _mueve_puerta(dt: float) -> void:
	var quiere := 1.0
	if carrera.estado == "espera":
		quiere = 0.0
	elif carrera.estado == "cuenta":          # una rendija primero, y luego de un tirón
		var u := clampf((3.0 - float(carrera.cuenta)) / 2.9, 0.0, 1.0)
		quiere = 0.035 * smoothstep(0.0, 0.18, u) + 0.965 * pow(smoothstep(0.20, 1.0, u), 1.35)
	_abre = quiere if carrera.estado != "corriendo" else move_toward(_abre, 1.0, dt * 2.0)
	_n_pers.position.y = 100.0 + _abre * (ALTO_P - 0.35)
	_n_pers.visible = _abre < 0.995
	for nom: String in _mats:
		if nom.begins_with("cochera") or nom == "haz":
			(_mats[nom] as ShaderMaterial).set_shader_parameter("abre", _abre)
	# dentro, los coches también están a oscuras y con los pilotos encendidos
	if carrera.clima == null:
		return
	if _sol0 < 0.0:
		_sol0 = carrera.clima.sol.light_energy
		_amb0 = carrera.clima.entorno.ambient_light_energy
	var k := smoothstep(0.10, 1.0, _abre)
	if absf(k - _luz_puesta) > 0.01 or k >= 1.0 and _luz_puesta < 1.0:
		_luz_puesta = k
		carrera.clima.sol.light_energy = _sol0 * lerpf(0.03, 1.0, k * k)
		carrera.clima.entorno.ambient_light_energy = _amb0 * lerpf(0.16, 1.0, k)
		ModeloCoche.ambiente(1.0 - k, Color(0.80, 0.78, 0.84))


func _exit_tree() -> void:
	ModeloCoche.ambiente(0.0, Color(0.8, 0.7, 0.5))


func _mueve_trafico() -> void:
	for i in _n_traf.size():
		var o: Dictionary = _traf[i]
		var n: Node3D = _n_traf[i]
		var g := float(o["golpe"])
		if g < 0.0:
			var p := _sitio(o)
			n.visible = p.z > 40.0 and p.z < _meta + 260.0
			var in_ := (_y(p.z + 2.0) - _y(p.z - 2.0)) / 4.0
			n.transform = Transform3D(Basis(Vector3.UP, 0.0 if float(o["v"]) > 0.0 else PI) * Basis(Vector3.RIGHT, -atan(in_) * signf(float(o["v"]))), p)
			continue
		var u := t - g          # sale por los aires dando vueltas
		n.visible = u < 3.0
		var q: Vector3 = o["p"] + (o["vel"] as Vector3) * u + Vector3(0, -11.0 * u * u, 0)
		n.transform = Transform3D(Basis(Vector3(0.7, 0.3, 0.6).normalized(), u * 7.0), q)


func _yv(z: float) -> float:
	var u := clampf((z - _via[0].x) / 40.0, 0.0, _via.size() - 1.001)
	var i := int(u)
	return lerpf(_via[i].y, _via[i + 1].y, u - i)


## El tren bala sale cuando el primer jugador de aquí llega al pueblo: se corre contra él hasta el mar
func _mueve_tren(dt: float) -> void:
	if _tren_z < -1.0e8:
		for c: CocheSim in carrera.jugadores_coches:
			if not c.remoto and c.avance > 3300.0 and c.avance < 5600.0:
				_tren_z = 3380.0
				_tren_v = clampf(maxf(c.vf, 60.0) * 1.04, 66.0, 118.0)
				Son.en("claxon", Vector3(-71, _yv(3400.0) + 3.0, 3400.0), 1.0, 0.6)
		return
	_tren_z += _tren_v * dt
	for i in _n_tren.size():
		var z := _tren_z - i * 25.4
		var n: Node3D = _n_tren[i]
		n.visible = z > 3345.0 and z < 6660.0
		var y := _yv(z)
		var b := Basis(Vector3.RIGHT, -atan((_yv(z + 6.0) - _yv(z - 6.0)) / 12.0))
		if i == 0:
			n.transform = Transform3D(b, Vector3(-73.2, y + 0.1, z - 12.5))
		elif i == 7:
			n.transform = Transform3D(b * Basis(Vector3.UP, PI), Vector3(-73.2, y + 0.1, z + 12.5))
		else:
			n.transform = Transform3D(b, Vector3(-73.2, y + 0.1, z))


# ------------------------------------------------------------------ red y panel

func empaquetar(_a: PackedFloat32Array) -> void:
	pass


func desempaquetar(_a: PackedFloat32Array, i: int) -> int:
	return i


## La recta puesta de pie, por colores, con el perfil al lado; debajo, la velocidad punta
func pinta(ci: Control, c: CocheSim, o: Vector2, e: float, fuente: Font) -> void:
	var an := 118.0 * e
	var al := 196.0 * e
	ci.draw_rect(Rect2(o + Vector2(4, 6) * e, Vector2(an, al)), Color(0, 0, 0, 0.35))
	ci.draw_rect(Rect2(o, Vector2(an, al)), Color(0.97, 0.94, 0.86))
	ci.draw_rect(Rect2(o + Vector2(3, 3) * e, Vector2(an - 6 * e, al - 6 * e)), Color(0.80, 0.16, 0.14), false, 1.5 * e)
	var y0 := o.y + al - 28.0 * e
	var k := (al - 40.0 * e) / _meta
	var px := PackedVector2Array()
	for i in 49:
		var z := _meta * i / 48.0
		px.append(Vector2(o.x + 62.0 * e + (_y(z)) * 0.44 * e, y0 - z * k))
	for j in range(1, ZONAS.size()):
		var a := maxf(0.0, float(ZONAS[j][0]))
		var b := float(ZONAS[j + 1][0]) if j + 1 < ZONAS.size() else _meta
		ci.draw_rect(Rect2(o.x + 14.0 * e, y0 - b * k, 22.0 * e, (b - a) * k - 1.0 * e), ZONAS[j][3])
	ci.draw_polyline(px, Color(0.20, 0.30, 0.48), 2.0 * e)
	ci.draw_line(Vector2(o.x + 10.0 * e, y0 - _meta * k), Vector2(o.x + an - 10.0 * e, y0 - _meta * k), Color(0.80, 0.16, 0.14), 2.0 * e)
	for w: CocheSim in carrera.jugadores_coches:
		if w != c:
			ci.draw_circle(Vector2(o.x + 25.0 * e, y0 - clampf(w.avance, 0.0, _meta) * k), 3.0 * e, w.color)
	var z := clampf(c.avance, 0.0, _meta)
	for p: Vector2 in [Vector2(o.x + 25.0 * e, y0 - z * k), Vector2(o.x + 62.0 * e + _y(z) * 0.44 * e, y0 - z * k)]:
		ci.draw_circle(p, 4.4 * e, Color.WHITE)
		ci.draw_circle(p, 3.2 * e, Color(0.88, 0.14, 0.08))
	var tx: String = ZONAS[maxi(0, _zona[c.id] if _zona.size() > c.id else 0)][2]
	var fs := int(14.0 * e)
	ci.draw_rect(Rect2(o + Vector2(0, al - 20.0 * e), Vector2(an, 20.0 * e)), Color(0.80, 0.16, 0.14))
	ci.draw_string(fuente, o + Vector2((an - fuente.get_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x) * 0.5, al - 5.0 * e), tx, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 0.97, 0.90))
	if _punta.size() <= c.id:
		return
	var b := o + Vector2(0, al + 6.0 * e)
	ci.draw_rect(Rect2(b, Vector2(an, 26.0 * e)), Color(0.05, 0.07, 0.10, 0.78))
	ci.draw_string(fuente, b + Vector2(8, 18) * e, "PUNTA %d" % int(_punta[c.id]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(15.0 * e), Color(1.0, 0.85, 0.30) if t < (_brillo[c.id] if _brillo.size() > c.id else 0.0) else Color(1.0, 0.97, 0.90))
