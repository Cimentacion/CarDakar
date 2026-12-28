extends Node3D
## El valle de la momia: mercado, dunas, oasis, ruinas, templo de los colosos y una gran pirámide que se rodea y por la que se baja,
## entre trampas, hasta la tumba del faraón. Un minuto: cuánto se ve depende de lo que corra el coche.
## Alturas, paredes y mallas salen hechas de pruebas/momia/plano.py. Se puede volar, pero las ballestas tiran redes y, si te alejas,
## una mano de arena te devuelve al camino. Las trampas van con el reloj de la carrera: en todos los aparatos están igual.

const es_momia := true
const es_recta := false
const es_autopista := false
const es_dakar := false
const es_marea := false
const Son := preload("res://scripts/Audio.gd")
const NADA := Transform3D(Vector3(0.0001, 0, 0), Vector3(0, 0.0001, 0), Vector3(0, 0, 0.0001), Vector3(0, -400, 0))
const LETREROS := ["LA CIUDAD DE LAS MIL TORRES", "LA GRAN MEZQUITA", "EL VIADUCTO", "EL ALCÁZAR", "EL MAR DE DUNAS", "EL CAÑÓN DEL OASIS", "LA CIUDAD MUERTA", "EL TEMPLO DE LOS COLOSOS", "LA GRAN PIRÁMIDE", "EL POZO: BAJA... O TÍRATE", "OJO A LAS TRAMPAS", "LA TUMBA DEL FARAÓN"]
const CORTOS := ["CIUDAD", "MEZQUITA", "VIADUCTO", "ALCÁZAR", "DUNAS", "CAÑÓN", "RUINAS", "COLOSOS", "PIRÁMIDE", "EL POZO", "TRAMPAS", "LA TUMBA"]
const LEJOS := 150.0          # más allá de esto del camino, sale la mano
const ALTO_LIBRE := 7.0          # por encima de esto cuenta como volar
const HACIA_SOL := Vector3(-0.8576, 0.2992, -0.4188)          # el mismo con el que se horneó la luz (plano.py)
const PREMIO := 400.0

var fin := -1.0
var t := 0.0
var carrera
var s := {}
var _h := PackedFloat32Array()
var _sup := PackedFloat32Array()
var _d := PackedByteArray()
var _te := PackedByteArray()
var _curva := PackedFloat32Array()
var _ancho := PackedFloat32Array()
var _ruta := PackedVector3Array()
var _nx := 0
var _nz := 0
var _x0 := 0.0
var _z0 := 0.0
var _boca := 0.0
var _meta := 0.0
var _atajo := PackedVector3Array()          # el zoco de abajo: sale de la avenida y vuelve a la carretera en las dunas
var _curva_a := PackedFloat32Array()
var _av0 := 0.0
var _av1 := 0.0
var _por_atajo := PackedByteArray()
var _zoco := PackedByteArray()
var _dist := PackedFloat32Array()          # lo que se ha alejado del camino más cercano
var _zonas: Array = []          # metro en el que empieza cada letrero

var _vuelo := PackedFloat32Array()
var _espera := PackedFloat32Array()          # hasta que otra ballesta se fija en él
var _zona := PackedInt32Array()
var _dano_t := PackedFloat32Array()
var _av_ant := PackedFloat32Array()
var _av_t := PackedFloat32Array()
var _sello_t := PackedFloat32Array()
var _sellos := PackedFloat32Array()
var _sellos_a := PackedFloat32Array()          # los del zoco, también en avance de carrera
var _presos := {}          # id → {modo, t0, de, a, yaw}
var _tiros: Array = []          # dardos de ballesta en el aire
var _hachas: Array = []          # [metro, fase]
var _pinchos: Array = []          # [metro, lado, fase]
var _dardos: Array = []          # [metro, fase]
var _puestos := {}          # casilla de 20 m → [[tipo, i, x, z, base, roto en]]
var _rotos: Array = []

var _mats := {}
var _mm_pu := {}
var _n_hachas: MultiMesh
var _n_pinchos: MultiMesh
var _n_dardos: MultiMesh
var _n_tiros: MultiMesh
var _n_bichos: MultiMesh
var _n_bola: Node3D
var _n_red: Array = []
var _n_mano: Array = []
var _n_tapa: Node3D
var _n_momia: Node3D
var _fuego: MultiMesh
var _abierta := -1.0
var _brillo: MeshInstance3D
var _sarc := Transform3D()
var _dentro_v := 0.0
var _cupulas: Array = []
var _soles: Array = []
var _som := PackedByteArray()          # cuánta sombra hay en cada casilla
var _som_v := 0.0
var _clima = null


func _init() -> void:
	var r := load("res://modelos/momia.res") as Resource
	var g: Dictionary = r.get_meta("grid")
	_x0 = float(g["x0"])
	_z0 = float(g["z0"])
	_nx = int(g["nx"])
	_nz = int(g["nz"])
	_h = r.get_meta("H")
	_sup = r.get_meta("S")
	_d = r.get_meta("D")
	_te = r.get_meta("R")
	_som = r.get_meta("V")
	_curva = r.get_meta("curva")
	_ancho = r.get_meta("ancho")
	_ruta = r.get_meta("ruta")
	_atajo = r.get_meta("atajo")
	_curva_a = r.get_meta("curva_a")
	s = r.get_meta("s")
	_boca = float(s["boca"])
	_meta = float(s["meta"])
	_av0 = float(s["atajo_av"][0])
	_av1 = float(s["atajo_av"][1])
	_zonas = [-9999.0, 330.0, float(s["viaducto"][0]) - 10.0, float(s["viaducto"][1]), float(s["dunas"][0]) - 20.0, float(s["oasis"][0]) - 10.0, float(s["ruinas"][0]) - 10.0, float(s["templo"][0]) - 70.0, float(s["cornisa"][0]) - 20.0, float(s["pozo"][0]) - 30.0, float(s["pozo"][1]) + 5.0, _meta - 70.0]
	var ga: float = s["galeria"][0]
	for k in 4:
		_hachas.append([ga + 12.0 + 25.0 * k, 1.35 * k])
	var f0: float = s["foso"][0]
	var f1: float = s["foso"][1]
	_pinchos = [[f0 - 22.0, 1.0, 0.0], [f0 - 22.0, -1.0, PI], [f1 + 33.0, -1.0, 0.6], [f1 + 33.0, 1.0, PI + 0.6], [float(s["bif"][1]) + 30.0, 1.0, 0.0], [float(s["bif"][1]) + 30.0, -1.0, PI]]
	for av: float in s["sellos"]:
		_sellos.append(av)
	for av: float in s["sellos_a"]:
		_sellos_a.append(_av0 + av / ((_atajo.size() - 1) * 5.0) * (_av1 - _av0))
	for k in 5:
		_dardos.append([float(s["bif"][0]) + 14.0 + 18.0 * k, 0.9 * k])


# ------------------------------------------------------------------ alturas y paredes

func _bil(m: PackedFloat32Array, x: float, z: float) -> float:
	var u := clampf((x - _x0) * 0.5, 0.0, _nx - 1.001)
	var v := clampf((z - _z0) * 0.5, 0.0, _nz - 1.001)
	var i := int(u)
	var j := int(v)
	u -= i
	v -= j
	var k := j * _nx + i
	return (m[k] * (1.0 - u) + m[k + 1] * u) * (1.0 - v) + (m[k + _nx] * (1.0 - u) + m[k + _nx + 1] * u) * v


func _tapado(x: float, z: float) -> bool:          # ¿hay algo encima? (una casa, el risco, la pirámide, la arena sobre las galerías)
	return _te[clampi(roundi((z - _z0) * 0.5), 0, _nz - 1) * _nx + clampi(roundi((x - _x0) * 0.5), 0, _nx - 1)] != 0


func altura(x: float, z: float, y := NAN) -> float:
	if not is_nan(y) and _tapado(x, z):
		var a := _bil(_sup, x, z)
		if y > a - 1.4:
			return a
	return _bil(_h, x, z)


## Lo que falta hasta la pared más cercana (negativo: dentro de ella)
func pared(x: float, z: float) -> float:
	var u := clampf((x - _x0) * 0.5, 0.0, _nx - 1.001)
	var v := clampf((z - _z0) * 0.5, 0.0, _nz - 1.001)
	var i := int(u)
	var j := int(v)
	u -= i
	v -= j
	var k := j * _nx + i
	return ((_d[k] * (1.0 - u) + _d[k + 1] * u) * (1.0 - v) + (_d[k + _nx] * (1.0 - u) + _d[k + _nx + 1] * u) * v - 80.0) * 0.125


func bajo_techo(x: float, z: float, y: float) -> bool:
	return _tapado(x, z) and y < _bil(_sup, x, z) - 1.4


func muestra(x: float, z: float, y := NAN) -> Vector4:
	var h := altura(x, z, y)
	var ch: Array = s["charca"]
	if h < float(ch[2]) - 0.15 and absf(x - float(ch[0])) < 110.0 and absf(z - float(ch[1])) < 110.0:
		return Vector4(h, 0.75, 0.8, 0.2)
	if z < 1008.0 or h < -3.0 or z > 2266.0 and (h > 8.0 or z < 2416.0) or not is_nan(y) and _tapado(x, z):
		return Vector4(h, 0.03, 2.9, 0.07)          # losas: agarran de verdad, que hay que subir la colina a toda pastilla
	return Vector4(h, 0.05, 2.3, 0.10)


func trazar(ru: Ruta) -> void:
	var n := _ruta.size()
	for i in n:
		ru.puntos.append(Vector2(_ruta[i].x, _ruta[i].y))
	for i in n:
		ru.dirs.append((ru.puntos[mini(i + 1, n - 1)] - ru.puntos[maxi(i - 1, 0)]).normalized())
	ru._llenar_rejilla(n)


func _y_ruta(av: float) -> float:
	var u := clampf(av / 5.0, 0.0, _ruta.size() - 1.001)
	var i := int(u)
	return lerpf(_ruta[i].z, _ruta[i + 1].z, u - i)


func punto(av: float, lado: float) -> Vector3:
	var u := av / 5.0
	var i := clampi(int(u), 0, _ruta.size() - 2)
	var a := Vector2(_ruta[i].x, _ruta[i].y)
	var b := Vector2(_ruta[i + 1].x, _ruta[i + 1].y)
	var p := a + (b - a) * (u - i)          # antes de la salida sigue recto hacia atrás
	var q := (b - a).normalized()
	p += Vector2(q.y, -q.x) * lado
	return Vector3(p.x, altura(p.x, p.y, _y_ruta(av) + 0.8), p.y)


## Lo mismo por el zoco: av es el avance de carrera, que en el atajo corre más deprisa
func punto_atajo(av: float, lado: float) -> Vector3:
	var u := clampf((av - _av0) / (_av1 - _av0), 0.0, 1.0) * (_atajo.size() - 1.001)
	var i := int(u)
	var a := Vector2(_atajo[i].x, _atajo[i].y)
	var b := Vector2(_atajo[i + 1].x, _atajo[i + 1].y)
	var q := (b - a).normalized()
	var p := a.lerp(b, u - i) + Vector2(q.y, -q.x) * lado
	return Vector3(p.x, altura(p.x, p.y, lerpf(_atajo[i].z, _atajo[i + 1].z, u - i) + 0.8), p.y)


func rumbo_de(av: float) -> float:
	var i := clampi(int(av / 5.0), 0, _ruta.size() - 2)
	return atan2(_ruta[i + 1].x - _ruta[i].x, _ruta[i + 1].y - _ruta[i].y)


func _rumbo_atajo(av: float) -> float:
	var d := punto_atajo(av + 6.0, 0.0) - punto_atajo(av, 0.0)
	return atan2(d.x, d.z)


func ancho(av: float) -> float:
	return _ancho[clampi(int(av / 5.0), 0, _ancho.size() - 1)]


func cabe(x: float, z: float) -> bool:
	return pared(x, z) > 3.0


func meta() -> float:
	return _meta


# ------------------------------------------------------------------ los coches

func empieza(c_) -> void:
	carrera = c_
	var n: int = carrera.coches.size()
	_vuelo.resize(n)
	_espera.resize(n)
	_zona.resize(n)
	_dano_t.resize(n)
	_zona.fill(-1)
	_por_atajo.resize(n)
	_sello_t.resize(n)
	_zoco.resize(n)
	_av_ant.resize(n)
	_av_t.resize(n)
	_dist.resize(n)


## Dónde va por el camino. Se busca cerca de por donde iba: atajar por encima de la pirámide no cuenta
func proyecta(c: CocheSim) -> Vector3:
	if _presos.has(c.id):
		return Vector3(c.avance, 0.0, c.ruta_idx)
	var q := Vector2(c.pos.x, c.pos.z)
	var i0 := int(clampf(c.avance, 0.0, 99999.0) / 5.0)
	var mejor := -1
	var dm := INF
	for i in range(maxi(0, i0 - 8), mini(_ruta.size(), i0 + 9)):
		var e := _sep(q, c.pos.y, _ruta[i])
		if e < dm:
			dm = e
			mejor = i
	if dm > 700.0:
		for i in range(maxi(0, i0 - 60), mini(_ruta.size(), i0 + (75 if c.avance < _av1 or c.avance > float(s["cornisa"][1]) else 40)), 2):
			if (i * 5.0 > _boca + 12.0) != (c.avance > _boca + 2.0):
				continue
			var e := _sep(q, c.pos.y, _ruta[i])
			if e < dm:
				dm = e
				mejor = i
	# ¿va por el zoco?
	if c.avance > _av0 - 30.0 and c.avance < _av1 + 10.0:
		var ka := (_av1 - _av0) / (_atajo.size() - 1)
		var j0 := int((c.avance - _av0) / ka)
		var ma := -1
		var da := dm if _por_atajo[c.id] == 0 else dm + 60.0
		for i in range(maxi(0, j0 - 60), mini(_atajo.size(), j0 + 60)):
			var e := _sep(q, c.pos.y, _atajo[i])
			if e < da:
				da = e
				ma = i
		if ma >= 0:
			_por_atajo[c.id] = 1
			_dist[c.id] = sqrt(da)
			var k := mini(ma, _atajo.size() - 2)
			var a0 := Vector2(_atajo[k].x, _atajo[k].y)
			var t0 := (Vector2(_atajo[k + 1].x, _atajo[k + 1].y) - a0).normalized()
			var w := q - a0
			var va := _av0 + (k + w.dot(t0) / 5.0) * ka
			return Vector3(va, w.dot(Vector2(t0.y, -t0.x)), int(va / 5.0))
	_por_atajo[c.id] = 0
	_dist[c.id] = sqrt(dm)
	var j := mini(mejor, _ruta.size() - 2)
	var a := Vector2(_ruta[j].x, _ruta[j].y)
	var tn := (Vector2(_ruta[j + 1].x, _ruta[j + 1].y) - a).normalized()
	var r := q - a
	return Vector3(j * 5.0 + r.dot(tn), r.dot(Vector2(tn.y, -tn.x)), j)


func _sep(q: Vector2, y: float, p: Vector3) -> float:          # distancia² al camino; estar muy por debajo o por encima también aleja
	var dy := maxf(0.0, absf(y - p.z) - 9.0)
	return q.distance_squared_to(Vector2(p.x, p.y)) + dy * dy


func paso(dt: float) -> void:
	t = carrera.tiempo
	var corre: bool = carrera.estado == "corriendo"
	for c: CocheSim in carrera.coches:
		if not c.remoto and not bool(c.st.get("momia", false)):          # las losas agarran: que no vuelque a la primera, y que un depósito dé para el minuto
			c.st["momia"] = true
			c.st["umbral_vuelco"] = maxf(34.0, float(c.st["umbral_vuelco"]) * 2.4)
			c.st["consumo"] = float(c.st["consumo"]) * 0.3
		_coche(c, dt, corre)
	if corre:
		_vuelan_tiros()
	carrera._frena_en_meta(dt)


func _coche(c: CocheSim, dt: float, corre: bool) -> void:
	var i := c.id
	if c.es_jugador and corre:
		var z := 0
		for k in _zonas.size():
			if c.avance > float(_zonas[k]):
				z = k
		if z > _zona[i]:
			_zona[i] = z
			if _por_atajo[i] == 0 or z == 0:
				c.avisar(LETREROS[z], 2.2)
		if _por_atajo[i] == 1 and c.avance > _av0 + 100.0 and _zoco[i] == 0:
			_zoco[i] = 1
			c.avisar("EL ZOCO: ATAJO POR LOS CALLEJONES", 2.2)
	if corre and c.llegada < 0.0 and c.avance >= _meta:
		carrera._llega(c)
		if carrera._fin_t > 0.0:          # que dé tiempo a ver salir a la momia
			carrera._fin_t = 6.5
		if _abierta < 0.0:
			_abierta = t
		if c.es_jugador:
			c.avisar("¡LA TUMBA DEL FARAÓN!  %dº" % carrera._llegados, 4.0)
			if not c.remoto:
				c.billetes += PREMIO
				c.suena("coro", 1.0)
	_rompe_puestos(c)
	if corre and c.llegada < 0.0 and not c.remoto:
		_sello(c)
	if c.remoto or c.rebobina_t > 0.0:
		return
	if _presos.has(i):
		_lleva_preso(c)
		return
	if c.golf != null and c.golf.fase != "libre":
		return
	var y := c.pos.y + c.elev
	var fuera := not bajo_techo(c.pos.x, c.pos.z, c.pos.y)
	if not c.atraviesa():
		_paredes(c, y)
		_cuesta(c)
	if not fuera:
		_bajo_piedra(c)
	if not corre or c.llegada >= 0.0:
		return
	_dano_t[i] = maxf(0.0, _dano_t[i] - dt)
	if fuera:
		_vigila(c, y, dt)
	elif c.avance > _boca:
		_trampas(c, dt)
	# empujando sin moverse: la grúa
	if c.gas > 0.5 and c.motor_on and absf(c.vf) < 1.4 and c.volcado_t <= 0.0 and c.parado_t <= 0.0 and c.hielo_t <= 0.0 and c.rezo_t <= 0.0 and t > 6.0:
		c.varado_t += dt
		if c.varado_t > 3.6:
			_al_camino(c, 0.0)
			if c.es_jugador:
				c.avisar("¡LA GRÚA TE SACA!", 1.4)
	else:
		c.varado_t = maxf(0.0, c.varado_t - dt * 2.0)
	# o dando vueltas en un callejón sin salida
	if absf(c.avance - _av_ant[i]) > 5.0 or c.volcado_t > 0.0 or c.gas < 0.2:
		_av_ant[i] = c.avance
		_av_t[i] = t
	elif t - _av_t[i] > 5.0 and _dist[i] > 12.0:
		_av_t[i] = t
		_al_camino(c, 8.0)
		if c.es_jugador:
			c.avisar("¡DE VUELTA AL CAMINO!", 1.4)


## Dos bolas, una en cada punta del coche, contra las paredes
func _paredes(c: CocheSim, y: float) -> void:
	var r := c.radio_c * 0.85 + 0.15
	for q in 2:
		var o := c.base.z * (c.semi * (0.75 if q == 0 else -0.75))
		var x := c.pos.x + o.x
		var z := c.pos.z + o.z
		var d := pared(x, z)
		if d >= r or y > _bil(_sup, x, z) - 1.2:
			continue
		var n := Vector3(pared(x + 1.0, z) - pared(x - 1.0, z), 0, pared(x, z + 1.0) - pared(x, z - 1.0))
		if n.length_squared() < 0.0001:
			continue
		_rebota(c, n.normalized(), minf(r - d, 3.0), Vector3(x, c.pos.y + 0.6, z))


func _rebota(c: CocheSim, n: Vector3, mete: float, donde: Vector3) -> void:
	c.pos.x += n.x * mete
	c.pos.z += n.z * mete
	var vn := c.vel.x * n.x + c.vel.z * n.z
	if vn >= 0.0:
		return
	var f := -vn
	var roza := 1.0 - minf(0.12, f * 0.006)
	c.vel.x = (c.vel.x - n.x * vn * 1.12) * roza
	c.vel.z = (c.vel.z - n.z * vn * 1.12) * roza
	var tg := Vector3(-n.z, 0, n.x)
	if tg.x * sin(c.yaw) + tg.z * cos(c.yaw) < 0.0:
		tg = -tg
	c.yaw = lerp_angle(c.yaw, atan2(tg.x + n.x * 0.14, tg.z + n.z * 0.14), minf(0.5, 0.04 + f * 0.012))
	if f > 10.0:
		c.danar((f - 10.0) * 0.025, -n, 0.2)
		c.golpe = maxf(c.golpe, clampf(f / 24.0, 0.2, 1.0))
		c.golpe_dir = -n
	if f > 3.0 and carrera._t_chispa <= 0.0 and carrera._cerca_camara(c.pos, 45.0):
		carrera._t_chispa = 0.09
		carrera._echar_chispas(donde - n * 0.4)


## Lo que sube casi a plomo (muros de contención, paredes del cañón, la pirámide) para como una pared
func _cuesta(c: CocheSim) -> void:
	var v := Vector2(c.vel.x, c.vel.z)
	if v.length_squared() < 1.0:
		return
	var d := v.normalized() * (c.semi + 1.4)
	var x := c.pos.x + d.x
	var z := c.pos.z + d.y
	var h := altura(x, z, c.pos.y + 0.6)
	if h - c.pos.y - c.elev < 2.7 or h - altura(c.pos.x, c.pos.z, c.pos.y) < 2.7:
		return
	var n := Vector3(altura(x - 1.5, z, c.pos.y + 0.6) - altura(x + 1.5, z, c.pos.y + 0.6), 0, altura(x, z - 1.5, c.pos.y + 0.6) - altura(x, z + 1.5, c.pos.y + 0.6))
	if n.length_squared() < 0.01:
		return
	_rebota(c, n.normalized(), 0.0, Vector3(x, c.pos.y + 0.6, z))


func _techo(x: float, z: float) -> float:
	var sa: Array = s["sala"]
	var po: Array = s["pozo_c"]
	var te: Array = s["templo_c"]
	var h := _bil(_h, x, z)
	if Vector2(x - float(po[0]), z - float(po[1])).length() < float(po[2]) + 1.0:
		return float(po[4])
	if z < float(te[2]) + 10.0:
		return h + float(te[4]) - 3.5
	if absf(x - float(sa[0])) < float(sa[3]) and absf(z - float(sa[2])) < float(sa[4]):
		return h + float(s["alto_sala"])
	return h + (float(s["alto_b"]) if h > 30.0 else float(s["alto"]))


func _bajo_piedra(c: CocheSim) -> void:
	var tope := _techo(c.pos.x, c.pos.z) - 0.8 - minf(c.alto_total, 6.0) - c.elev
	if c.pos.y > tope and c.pos.y > _bil(_h, c.pos.x, c.pos.z) + 0.3:
		c.pos.y = maxf(tope, _bil(_h, c.pos.x, c.pos.z) + 0.3)
		c.vel.y = minf(c.vel.y, 0.0)


## Los sellos del sol: lanzan a cada coche hacia su propia punta. Al rápido le dan muchísimo; al lento, casi nada
func _sello(c: CocheSim) -> void:
	_sello_t[c.id] = maxf(0.0, _sello_t[c.id] - 1.0 / 60.0)
	if _sello_t[c.id] > 0.0 or absf(c.lateral) > 6.5 or c.vf < 2.0:
		return
	for av: float in (_sellos_a if _por_atajo[c.id] == 1 else _sellos):
		if absf(c.avance - av) < 3.0 + c.semi and c.pos.y + c.elev - altura(c.pos.x, c.pos.z, c.pos.y + 0.5) < 2.0:
			_sello_t[c.id] = 0.8
			var tope := float(c.st["top"]) * 1.02
			if c.vf < tope:
				var v := minf(tope, c.vf + 12.0 + (tope - c.vf) * 0.55)
				var d := Vector3(sin(c.yaw), 0, cos(c.yaw))
				c.vel += d * (v - c.vf)
				c.vf = v
			if c.es_jugador:
				c.avisar("¡SELLO DEL SOL!", 0.7)
				Son.en("nitro", c.pos, 0.7)
			return


# ------------------------------------------------------------------ redes y mano

func _vigila(c: CocheSim, y: float, dt: float) -> void:
	var i := c.id
	var alto := y - altura(c.pos.x, c.pos.z, y)
	if _dist[i] > LEJOS and c.avance > 0.0 or alto > 95.0:
		_atrapa(c, "mano")
		return
	_espera[i] -= dt
	if alto < ALTO_LIBRE:
		_vuelo[i] = maxf(0.0, _vuelo[i] - dt * 2.0)
		return
	_vuelo[i] += dt
	if _vuelo[i] < 1.7 or _espera[i] > 0.0 or t < 4.0:
		return
	# la ballesta más cercana le tira a donde va a estar: si cambia de rumbo, falla
	var m := INF
	var de := Vector3.ZERO
	for b: Vector3 in _balles:
		var d := b.distance_to(c.pos)
		if d < m:
			m = d
			de = b
	if m > 260.0:
		_espera[i] = 0.4
		return
	var tv := clampf(m / 170.0, 0.25, 1.4)
	var a := Vector3(c.pos.x, y, c.pos.z) + c.vel * tv
	_tiros.append({"de": de + Vector3(0, 1.8, 0), "a": a, "t0": t, "dur": tv, "c": c})
	_espera[i] = tv + 0.7
	if c.es_jugador:
		c.avisar("¡BALLESTA!  ¡ESQUIVA!", 0.8)
		Son.en("gancho", c.pos, 0.9)


var _balles := PackedVector3Array()

func _vuelan_tiros() -> void:
	for k in range(_tiros.size() - 1, -1, -1):
		var o: Dictionary = _tiros[k]
		if t < float(o["t0"]) + float(o["dur"]):
			continue
		_tiros.remove_at(k)
		var c: CocheSim = o["c"]
		if (c.pos + Vector3(0, c.elev, 0)).distance_to(o["a"]) < 7.0 and not _presos.has(c.id) and c.llegada < 0.0:
			_atrapa(c, "red")


func _atrapa(c: CocheSim, modo: String) -> void:
	var av := clampf(c.avance, 0.0, _meta - 20.0)
	var at := _por_atajo[c.id] == 1 and av > _av0 and av < _av1
	var a := punto_atajo(av, 0.0) if at else punto(av, 0.0)
	_presos[c.id] = {"modo": modo, "t0": t, "de": c.pos + Vector3(0, c.elev, 0), "a": a, "yaw": _rumbo_atajo(av) if at else rumbo_de(av), "giro": c.yaw}
	_vuelo[c.id] = 0.0
	_espera[c.id] = 3.0
	c.varado_t = 0.0
	if c.es_jugador:
		c.avisar("¡ATRAPADO EN LA RED!" if modo == "red" else "¡LA MANO DE ARENA!", 2.0)
		Son.en("derrumbe" if modo == "mano" else "paraca", c.pos, 0.9)
	c.golpe = maxf(c.golpe, 0.6)


func _lleva_preso(c: CocheSim) -> void:
	var o: Dictionary = _presos[c.id]
	var red: bool = o["modo"] == "red"
	var dur := 1.5 if red else 2.4
	var u := (t - float(o["t0"])) / dur
	if u >= 1.0:
		_presos.erase(c.id)
		_al_camino(c, 14.0)
		return
	var de: Vector3 = o["de"]
	var a: Vector3 = o["a"]
	var p: Vector3
	if red:          # cae dando vueltas hasta el camino
		p = de.lerp(a + Vector3(0, 1.0, 0), smoothstep(0.0, 1.0, u))
		p.y = lerpf(de.y, a.y + 1.0, u * u)
	elif u < 0.42:          # la mano sale de la arena, lo agarra y se hunde con él
		var su := altura(de.x, de.z, de.y)
		p = de
		p.y = lerpf(maxf(de.y, su + 6.0), su - 7.0, smoothstep(0.35, 1.0, u / 0.42))
	else:          # y lo saca en mitad del camino
		p = a + Vector3(0, lerpf(-8.0, 6.5, smoothstep(0.0, 0.6, (u - 0.42) / 0.58)), 0)
	c.vel = Vector3.ZERO
	c.vf = 0.0
	c.yaw_rate = 0.0
	c.pos = p
	c.en_suelo = false
	c.yaw = lerp_angle(float(o["giro"]), float(o["yaw"]), u)
	c.base = Basis(Vector3.UP, c.yaw) * Basis(Vector3(0, 0, 1), sin(u * 14.0) * 0.5 * (1.0 - u) if red else 0.0)
	c.gas = 0.0


func _grua(c: CocheSim) -> void:
	_al_camino(c, 0.0)


func _al_camino(c: CocheSim, v: float) -> void:
	_dist[c.id] = 0.0
	var av := clampf(c.avance, 0.0, _meta - 20.0)
	c.varado_t = 0.0
	var at := _por_atajo[c.id] == 1 and av > _av0 and av < _av1
	c.pos = (punto_atajo(av, 0.0) if at else punto(av, 0.0)) + Vector3(0, 1.2, 0)
	c.yaw = _rumbo_atajo(av) if at else rumbo_de(av)
	c.ia_yaw = c.yaw
	c.yaw_rate = 0.0
	c.base = Basis(Vector3.UP, c.yaw)
	c.vel = c.base.z * v
	c.vf = v
	c.normal_suelo = Vector3.UP
	c.volcado_t = 0.0
	c.en_suelo = false
	if c.rem != null:
		for q in c.rem.todos():
			q._listo = false


# ------------------------------------------------------------------ trampas

func _filo(h: Array) -> Array:          # péndulo: [ángulo, lateral de la hoja, altura sobre el suelo]
	var a := 0.98 * sin(t * 1.9 + float(h[1]))
	return [a, sin(a) * 9.0, float(s["alto"]) - 0.3 - cos(a) * 9.0]


func _sube_pincho(p: Array) -> float:
	return smoothstep(0.15, 0.45, sin(t * 2.1 + float(p[2])))


func _metro_bola() -> float:
	return float(s["bif"][0]) - 26.0 + fposmod(t * 27.0, 160.0)


func _sitio_bola() -> Vector3:
	var u := _metro_bola()
	var b0: float = s["bif"][0]
	var b1: float = s["bif"][1]
	var l := -8.0 * smoothstep(b0 - 26.0, b0 - 2.0, u) * (1.0 - smoothstep(b1, b1 + 20.0, u))
	return punto(u, l) + Vector3(0, 3.0, 0)


func _trampas(c: CocheSim, dt: float) -> void:
	var i := c.id
	var av := c.avance
	var alto := c.pos.y + c.elev - _bil(_h, c.pos.x, c.pos.z)
	var fo: Array = s["foso"]
	if av > float(fo[0]) and av < float(fo[1]) + 16.0 and _y_ruta(av) - c.pos.y > 1.6:
		c.vel.x *= exp(-0.9 * dt)
		c.vel.z *= exp(-0.9 * dt)
		if c.es_jugador and c.aviso_t <= 0.0:
			c.avisar("¡ESCARABAJOS!  ¡SAL DE AHÍ!", 1.0)
		if _dano_t[i] <= 0.0:
			_dano_t[i] = 0.8
			c.danar(0.08, Vector3.DOWN, 0.1)
		return
	if _dano_t[i] > 0.0:
		return
	var lz := c.base.z
	for h: Array in _hachas:
		if absf(av - float(h[0])) < 1.0 + c.semi:
			var f := _filo(h)
			if absf(c.lateral - float(f[1])) < 2.3 + c.radio_c and alto < float(f[2]) + 3.4:
				_dano_t[i] = 1.4
				var lado := signf(c.lateral - float(f[1]))
				var iz := Vector3(lz.z, 0, -lz.x)
				c.vel += iz * lado * 9.0 + Vector3(0, 4.0, 0)
				c.vel.x *= 0.72
				c.vel.z *= 0.72
				_pega(c, 0.55, -iz * lado, "¡HACHAZO!", "metralla")
				return
	for p: Array in _pinchos:
		if absf(av - float(p[0])) < 2.2 + c.semi * 0.8 and c.lateral * float(p[1]) > -c.radio_c * 0.5 and alto < 1.2 and _sube_pincho(p) > 0.4:
			_dano_t[i] = 1.4
			c.vel.y = 6.0
			c.vel.x *= 0.8
			c.vel.z *= 0.8
			c.en_suelo = false
			if c.ruedas_dano.size() > 0:
				var q := randi() % c.ruedas_dano.size()
				c.ruedas_dano[q] = minf(1.0, float(c.ruedas_dano[q]) + 0.5)
			_pega(c, 0.3, Vector3.DOWN, "¡PINCHOS!", "reventon")
			return
	var b := _sitio_bola()
	if absf(av - _metro_bola()) < 12.0 and (c.pos + Vector3(0, 1.0, 0)).distance_to(b) < 3.2 + c.radio_c + c.semi * 0.4:
		_dano_t[i] = 1.6
		var e := c.pos - b
		e.y = 0.0
		e = e.normalized() if e.length() > 0.1 else lz
		c.vel += e * 15.0 + Vector3(0, 6.0, 0)
		c.en_suelo = false
		_pega(c, 0.6, -e, "¡LA BOLA!", "choque")
		return
	for q: Array in _dardos:
		if c.lateral > 1.0 and absf(av - float(q[0])) < 2.0 + c.semi and absf(fposmod(t + float(q[1]), 1.5) - 0.2) < 0.2 and alto < 5.0:
			_dano_t[i] = 0.7
			_pega(c, 0.16, Vector3(lz.z, 0, -lz.x), "¡DARDOS!", "metralla")
			return


func _pega(c: CocheSim, f: float, dir: Vector3, texto: String, son: String) -> void:
	c.danar(f, dir, 0.3)
	c.golpe = maxf(c.golpe, 0.4 + f)
	c.golpe_dir = dir
	if c.es_jugador:
		c.avisar(texto, 1.2)
	if carrera._cerca_camara(c.pos, 90.0):
		Son.en(son, c.pos, 0.8)


# ------------------------------------------------------------------ los puestos del mercado se rompen

func _rompe_puestos(c: CocheSim) -> void:
	if c.pos.z > 1100.0 or c.elev > 2.5:
		return
	var k0 := int(floorf(c.pos.z / 20.0))
	for k in range(k0 - 1, k0 + 2):
		var l = _puestos.get(k)
		if l == null:
			continue
		for e: Array in l:
			if float(e[5]) >= 0.0:
				continue
			if absf(c.pos.y - (e[4] as Transform3D).origin.y) > 2.6:
				continue
			var dx := c.pos.x - float(e[2])
			var dz := c.pos.z - float(e[3])
			var r: float = c.radio_c + 1.3
			if dx * dx + dz * dz > (r + c.semi) * (r + c.semi):
				continue
			var a := clampf(-(dx * c.base.z.x + dz * c.base.z.z), -c.semi, c.semi)
			dx += c.base.z.x * a
			dz += c.base.z.z * a
			if dx * dx + dz * dz > r * r:
				continue
			e[5] = t
			e.append(Vector3(c.vel.x * 0.55, 5.0 + minf(9.0, absf(c.vf) * 0.2), c.vel.z * 0.55))
			_rotos.append(e)
			if not c.remoto:
				c.vel.x *= 0.95
				c.vel.z *= 0.95
				c.golpe = maxf(c.golpe, 0.25)
			if carrera._cerca_camara(c.pos, 80.0):
				Son.en("golpe%d" % (1 + randi() % 3), c.pos, 0.6, randf_range(0.9, 1.3))
				var col: Color = [Color(0.86, 0.38, 0.12), Color(0.66, 0.12, 0.14), Color(0.16, 0.44, 0.52), Color(0.6, 0.3, 0.16)][int(e[6]) if e.size() > 7 else randi() % 4]
				carrera._saltar_trozos(Vector3(e[2], c.pos.y + 1.4, e[3]), Vector3(c.vel.x * 0.4, 6.0, c.vel.z * 0.4), 12, col)


# ------------------------------------------------------------------ rivales

func ia(c: CocheSim, azar: float) -> void:
	if _presos.has(c.id):
		return
	var v := maxf(0.0, c.vf)
	var mira := 11.0 + v * 0.8
	var av := c.avance + mira
	var w := maxf(2.0, ancho(av) - 2.6)
	var l := clampf(c.ia_carril / 42.0, -1.0, 1.0) * w * 0.8
	var b0: float = s["bif"][0]
	if av > b0 - 45.0 and av < float(s["bif"][1]) + 4.0:          # la bifurcación: unos por la bola y otros por los dardos
		l = (8.0 if c.id % 2 == 0 else -8.0) + clampf(c.ia_carril / 42.0, -1.0, 1.0) * 2.5
	var zoco := av > _av0 and av < _av1 and (_por_atajo[c.id] == 1 and c.avance > _av0 + 90.0 or c.id % 3 == 1 and c.avance < _av0 + 95.0)
	if zoco:
		av = c.avance + mira * (_av1 - _av0) / ((_atajo.size() - 1) * 5.0)
		zoco = av < _av1
		l = clampf(c.ia_carril / 42.0, -1.0, 1.0) * 3.4
	var p := punto_atajo(av, l) if zoco else punto(av, l)
	for q in 3:
		if pared(p.x, p.z) > c.radio_c + 1.4:
			break
		l *= 0.55
		p = punto_atajo(av, l) if zoco else punto(av, l)
	c.ia_yaw = atan2(p.x - c.pos.x, p.z - c.pos.z) + azar * (0.35 if av > _boca - 30.0 or c.pos.z < 1008.0 else 1.0)
	var pide := 999.0
	for m in 4:
		var d := v * (0.3 + 0.5 * m)
		var k := absf(_curva[clampi(int((c.avance + d) / 5.0), 0, _curva.size() - 1)])
		if zoco:
			k = absf(_curva_a[clampi(int((c.avance - _av0) / (_av1 - _av0) * (_atajo.size() - 1) + d / 5.0), 0, _curva_a.size() - 1)])
		if k > 0.0006:
			pide = minf(pide, sqrt(15.0 * float(c.st["grip_duro"]) / k + 2.0 * 7.0 * d * 0.8))
	c.set_meta("tope_curva", pide)


# ------------------------------------------------------------------ cámara

func corrige_camara(p: Vector3, coche: Vector3) -> Vector3:
	var bajo := bajo_techo(coche.x, coche.z, coche.y)
	var ojo := coche + Vector3(0, 2.6, 0)
	for q in 8:
		var mal := pared(p.x, p.z) < 0.9 and (bajo or p.y < _bil(_sup, p.x, p.z) + 0.8)
		if not mal and (bajo or not bajo_techo(p.x, p.z, p.y) or pared(p.x, p.z) > 0.9):
			break
		p = p.lerp(ojo, 0.2)
	if bajo or bajo_techo(p.x, p.z, p.y):
		p.y = minf(p.y, _techo(p.x, p.z) - 0.8)
	return p


## En la tumba la cámara deja el coche y mira cómo sale la momia
func camara_fin(c: CocheSim, cam: Camera3D) -> bool:
	if c.llegada < 0.0 or t - c.llegada < 0.5:
		return false
	var u := clampf((t - c.llegada - 0.5) / 5.0, 0.0, 1.0)
	var cen := _sarc.origin
	var de := cen + Vector3(lerpf(15.0, -7.0, u), lerpf(10.0, 5.0, u), lerpf(56.0, 46.0, u))
	cam.global_transform = Transform3D(Basis.looking_at(cen + Vector3(0, lerpf(6.0, 13.0, smoothstep(0.0, 0.6, u)), 0) - de), de)
	return true


# ------------------------------------------------------------------ montaje

func _mat(nom: String) -> StandardMaterial3D:
	if _mats.has(nom):
		return _mats[nom]
	var m := StandardMaterial3D.new()          # la luz va hecha en las texturas: vale igual para el modo compatible
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.disable_receive_shadows = true
	var tx: String = {"casas": "mo_casa", "casas_m": "mo_casa", "toldos": "mo_casa", "pir": "mo_bloques", "sil": "mo_bloques", "mamp": "mo_bloques", "sil_h": "mo_piedra", "ta": "mo_piedra", "lfa0": "mo_fa0", "lfa1": "mo_fa1", "lfa2": "mo_fa2", "lfa3": "mo_fa3", "roca": "mo_risco", "roca_l": "mo_risco", "friso": "tu_muro", "friso_f": "tu_muro",
		"fa0": "mo_fa0", "fa1": "mo_fa1", "fa2": "mo_fa2", "fa3": "mo_fa3", "azu": "mo_azulejo", "cup": "mo_cupula", "suelo": "tu_suelo", "techo": "mo_estrellas",
		"sil_d": "mo_bloques", "sil_p": "mo_bloques", "azu_p": "mo_azulejo", "cup_p": "mo_cupula", "pirl": "mo_bloques", "pa0": "mo_pared0", "pa1": "mo_pared1", "pa2": "mo_pared2", "ciudad": "mo_ciudad", "desierto": "mo_desierto", "mercado": "mo_mercado", "ruinas": "mo_ruinas", "tumba": "mo_tumba", "agua": "i_nubes"}.get(nom, "")
	if tx != "" and nom != "agua":
		m.albedo_texture = Datos.tex("res://texturas/%s.png" % tx)
	match nom:
		"oro", "oro_p":
			m.albedo_color = Color(1.0, 0.76, 0.30)
		"casas_m":          # la celda de los tablones
			m.uv1_scale = Vector3(0.246, 0.246, 1)
			m.uv1_offset = Vector3(0.502, 0.748, 0)
		"soplo":
			m.albedo_texture = Datos.tex("res://texturas/mo_soplo.png")
			m.albedo_color = Color(1.0, 0.80, 0.58, 0.8)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"disco", "corona":
			m.vertex_color_use_as_albedo = false
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			m.billboard_keep_scale = true
			m.disable_fog = true
			m.albedo_texture = Efectos.tex_suave()
			m.albedo_color = Color(1.0, 0.80, 0.50, 1.0) if nom == "disco" else Color(1.0, 0.50, 0.20, 0.42)
		"cascada":
			m.albedo_texture = Datos.tex("res://texturas/mo_agua.png")
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"sello":
			m.albedo_texture = Datos.tex("res://texturas/mo_sello.png")
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.vertex_color_use_as_albedo = false
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"rayo":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"arena", "calle", "losa":
			if nom == "losa":
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				m.albedo_color = Color(1.12, 1.06, 0.98)
			m.albedo_texture = Datos.tex("res://texturas/mo_arena.png" if nom == "arena" else "res://texturas/mo_losa.png")
			m.detail_enabled = true
			m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
			m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
			m.detail_albedo = Datos.tex("res://texturas/mo_luz.png")
			if not Datos.compatible:
				m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		"cielo":
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.disable_fog = true
		"toldos", "liso2":
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"agua":
			m.albedo_color = Color(0.30, 0.42, 0.44, 0.88)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		"fuego", "halo", "brillo":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			m.billboard_keep_scale = true
			m.albedo_texture = Efectos.tex_suave()
			m.albedo_color = {"fuego": Color(1.0, 0.62, 0.22, 0.95), "halo": Color(1.0, 0.45, 0.14, 0.22), "brillo": Color(1.0, 0.78, 0.32, 0.5)}[nom]
	_mats[nom] = m
	return m


func _pon(malla: Mesh, mat: String, hasta := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malla
	mi.material_override = _mat(mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = hasta
	add_child(mi)
	return mi


func _mm(malla: Mesh, mat: String, l: Array, hasta := 0.0, colores := false, desde := 0.0) -> MultiMesh:          # l: transformadas (y, si acaso, colores)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = colores
	mm.mesh = malla
	mm.instance_count = l.size()
	var cen := Vector3.ZERO
	var caja := AABB()
	var ma := malla.get_aabb()
	for i in l.size():
		var tr: Transform3D = l[i][0] if colores else l[i]
		if colores:
			mm.set_instance_color(i, l[i][1])
		mm.set_instance_transform(i, tr)
		caja = tr * ma if i == 0 else caja.merge(tr * ma)
	cen = caja.get_center()
	# cada tanda se cuelga de su centro: así la distancia a la que se deja de ver se mide bien
	for i in l.size():
		mm.set_instance_transform(i, mm.get_instance_transform(i).translated(-cen))
	mm.custom_aabb = AABB(caja.position - cen, caja.size)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.position = cen
	mi.material_override = _mat(mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = hasta
	mi.visibility_range_begin = desde
	add_child(mi)
	return mm


func _suelto(malla: Mesh, mat: String, n: int, colores := false, hasta := 0.0) -> MultiMesh:          # las que se mueven: caja enorme y en su sitio
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = colores
	mm.mesh = malla
	mm.instance_count = n
	for i in n:
		mm.set_instance_transform(i, NADA)
	mm.custom_aabb = AABB(Vector3(-600, -140, -400), Vector3(1300, 500, 4100))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = _mat(mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = hasta
	add_child(mi)
	return mm


const FIGURAS := {          # de qué lote y pieza sale cada una, cuánto mide la unidad y hasta dónde se ve
	"puesto_a": ["mercado", "puesto_a", 4.6, 115.0], "puesto_b": ["mercado", "puesto_b", 4.6, 115.0], "puesto_c": ["mercado", "puesto_c", 4.6, 115.0], "anfora": ["mercado", "anfora", 1.3, 90.0],
	"camello": ["mercado", "camello", 2.5, 190.0], "ballesta": ["mercado", "ballesta", 3.4, 420.0], "columna_g": ["ruinas", "columna", 22.0, 900.0], "columna_d": ["ruinas", "columna", 10.0, 320.0],
	"columna_rota": ["ruinas", "columna_rota", 10.0, 600.0], "obelisco": ["ruinas", "obelisco", 10.0, 0.0], "esfinge": ["ruinas", "esfinge", 10.0, 900.0], "esfinge_p": ["ruinas", "esfinge", 3.6, 420.0],
	"faraon": ["ruinas", "faraon", 10.0, 1300.0], "chacal": ["ruinas", "chacal", 9.0, 420.0], "tesoro": ["tumba", "tesoro", 3.4, 260.0], "mano_g": ["tumba", "mano", 10.0, 900.0], "palmera": ["", "", 1.0, 380.0], "mata": ["", "", 1.0, 150.0],
	"mirador": ["ciudad", "mirador", 4.0, 195.0], "portal": ["ciudad", "portal", 4.0, 170.0], "tienda": ["ciudad", "tienda", 4.0, 170.0], "ventana": ["ciudad", "ventana", 4.0, 185.0], "balcon": ["ciudad", "balcon", 4.0, 190.0],
	"azotea": ["ciudad", "azotea", 4.6, 240.0], "viento": ["ciudad", "viento", 4.0, 420.0], "farol": ["ciudad", "farol", 2.4, 90.0], "acacia": ["desierto", "acacia", 5.0, 480.0], "penasco": ["desierto", "penasco", 1.6, 260.0],
	"yardang": ["desierto", "yardang", 20.0, 780.0], "craneo": ["desierto", "craneo", 10.0, 900.0], "bloque": ["desierto", "bloque", 2.6, 300.0]}

func montar(baja: bool) -> void:
	var r := load("res://modelos/momia.res") as Resource
	var d: Dictionary = r.get_meta("mallas")
	_balles = r.get_meta("ballestas")
	await Datos.respira("momia")
	var k := 0
	for nom: String in d:
		var par := nom.split("|")
		var tipo := nom.get_slice("@", 0)
		if par.size() == 2:
			_pon(d[nom], par[1], 420.0)
		elif nom.begins_with("losa_"):
			_pon(d[nom], "losa", 330.0)
		elif nom.begins_with("arena_") or nom.begins_with("calle_"):
			_pon(d[nom], nom.get_slice("_", 0), 1100.0 if baja else 1700.0)
		elif nom.contains("@") or nom in ["toldos", "agua", "sil_h", "cascada", "soplo", "negro"]:
			var mi := _pon(d[nom], tipo, 1100.0 if tipo.begins_with("casas") else (190.0 if baja else 300.0) if tipo == "sil_d" else (260.0 if baja else 420.0) if tipo.ends_with("_p") else 1500.0 if tipo == "roca" else 0.0)
			if tipo.begins_with("lfa"):
				mi.visibility_range_begin = 122.0 if baja else 175.0
			elif tipo == "pir" and nom.ends_with("_%d" % int(s["pir"][0])):          # la grande, de lejos, con cuatro triángulos
				mi.visibility_range_end = 760.0
			elif tipo == "pirl":
				mi.visibility_range_begin = 760.0
		k += 1
		if k % 12 == 0:
			await Datos.respira("momia")
	var lotes := {}
	for q in ["mercado", "ruinas", "tumba", "ciudad", "desierto"]:
		lotes[q] = (load("res://modelos/r_mo_%s.res" % q) as Resource).get_meta("mallas")
	var si: Dictionary = r.get_meta("sitios")
	var orden := {"puesto_a": 0, "puesto_b": 1, "puesto_c": 2, "anfora": 3}
	for nom: String in si:
		var l: Array = si[nom]
		if l.is_empty():
			continue
		if nom == "sarcofago":
			var e0: Array = l[0]
			var b0 := Basis(Vector3.UP, float(e0[3])) * Basis.from_scale(Vector3.ONE * 11.0 * float(e0[4]))
			_sarc = Transform3D(b0, Vector3(e0[0], e0[1], e0[2]))
			_pon(lotes["tumba"]["sarcofago"], "tumba", 300.0).transform = _sarc
			_n_tapa = _pon(lotes["tumba"]["tapa"], "tumba", 300.0)
			_n_tapa.transform = _sarc.translated(Vector3(0, 2.95 * float(e0[4]), 0))
			_n_momia = _pon(lotes["tumba"]["momia"], "tumba", 300.0)
			_n_momia.visible = false
			continue
		var fi: Array = (FIGURAS[nom] as Array).duplicate()
		if baja and fi[0] in ["ciudad", "mercado", "desierto"]:          # en el móvil el detalle fino se dibuja más cerca
			fi[3] = float(fi[3]) * 0.70
		var tandas := {}          # por trozos de 180 m, para dibujar solo los que se ven
		for i in l.size():
			var e: Array = l[i]
			var b := Basis(Vector3.UP, float(e[3])) * Basis(Vector3.RIGHT, float(e[5])) * Basis.from_scale(Vector3.ONE * float(fi[2]) * float(e[4]))
			var tr := Transform3D(b, Vector3(e[0], e[1], e[2]))
			var lu: float = e[6]
			var luz := Color(lu, float(e[7]), float(e[8])) if lu >= 0.0 else Color(0.88, 0.68, 0.48)
			var tam := 60.0 if orden.has(nom) or fi[0] == "ciudad" and nom != "viento" or nom == "mata" else 180.0
			var cl := Vector3i(int(floorf(float(e[0]) / tam)), int(floorf(float(e[2]) / tam)), int(lu < 0.0))
			if not tandas.has(cl):
				tandas[cl] = []
			(tandas[cl] as Array).append([tr, luz, e])
		for cl: Vector3i in tandas:
			var li: Array = tandas[cl]
			if orden.has(nom):          # estos se rompen: van en una tanda suelta, en su sitio
				var mm := _suelto(lotes["mercado"][nom], "mercado", li.size(), true, float(fi[3]))
				mm.custom_aabb = AABB(Vector3(cl.x * 60.0 - 5.0, float((li[0][2] as Array)[1]) - 14.0, cl.y * 60.0 - 5.0), Vector3(70, 34, 70))
				for i in li.size():
					mm.set_instance_transform(i, li[i][0])
					mm.set_instance_color(i, li[i][1])
					var o: Vector3 = (li[i][0] as Transform3D).origin
					var ca := int(floorf(o.z / 20.0))
					if not _puestos.has(ca):
						_puestos[ca] = []
					(_puestos[ca] as Array).append([mm, i, o.x, o.z, li[i][0], -1.0])
			elif nom == "palmera" or nom == "mata":
				_mm(d[nom], "liso", li, float(fi[3]), true)
			else:
				var lig: String = fi[1] + "_l"          # los grandes tienen su versión ligera para cuando están lejos
				if lotes[fi[0]].has(lig):
					var corte: float = maxf(110.0, 75.0 * float(li[0][2][4]) * float(fi[2]) / 10.0) + 60.0
					_mm(lotes[fi[0]][fi[1]], str(fi[0]), li, corte, true)
					_mm(lotes[fi[0]][lig], str(fi[0]), li, float(fi[3]), true, corte)
				else:
					_mm(lotes[fi[0]][fi[1]], str(fi[0]), li, float(fi[3]), true)
		await Datos.respira("momia")
	_boveda()
	for q in 4:          # el sol, rozando el horizonte
		var so := Node3D.new()
		add_child(so)
		for e: Array in [["corona", 1500.0], ["disco", 300.0]]:
			var mi := _pon(QuadMesh.new(), e[0])
			mi.layers = 1 << (10 + q)
			mi.reparent(so)
			mi.transform = Transform3D(Basis.from_scale(Vector3.ONE * float(e[1])), HACIA_SOL * 2000.0)
		_soles.append(so)
	var sm := PlaneMesh.new()
	sm.size = Vector2(11, 7)
	var ls: Array = []
	for q in _sellos.size() + _sellos_a.size():
		var at := q >= _sellos.size()
		var av: float = _sellos_a[q - _sellos.size()] if at else _sellos[q]
		var o := punto_atajo(av, 0.0) if at else punto(av, 0.0)
		var o2 := punto_atajo(av + 3.0, 0.0) if at else punto(av + 3.0, 0.0)
		var z := (o2 - o).normalized()
		var x := Vector3.UP.cross(z).normalized()
		ls.append(Transform3D(Basis(x * (0.7 if at else 1.0), z.cross(x), z), o + Vector3(0, 0.16, 0)))
	_mm(sm, "sello", ls)
	# antorchas
	var an: PackedVector3Array = r.get_meta("antorchas")
	var qm := QuadMesh.new()
	qm.size = Vector2.ONE
	var ta := {}
	for p: Vector3 in an:
		var c2 := Vector2i(int(floorf(p.x / 120.0)), int(floorf(p.z / 120.0)))
		if not ta.has(c2):
			ta[c2] = [[], []]
		ta[c2][0].append(Transform3D(Basis.from_scale(Vector3(1.0, 1.7, 1.0)), p))
		ta[c2][1].append(Transform3D(Basis.from_scale(Vector3.ONE * 6.5), p))
	for c2 in ta:
		_mm(qm, "fuego", ta[c2][0], 300.0)
		_mm(qm, "halo", ta[c2][1], 300.0)
	await Datos.respira("momia")
	_n_hachas = _suelto(lotes["tumba"]["hacha"], "tumba", _hachas.size())
	_n_pinchos = _suelto(d["pinchos"], "liso", _pinchos.size())
	_n_dardos = _suelto(d["dardo"], "liso2", _dardos.size() * 3)
	_n_tiros = _suelto(d["dardo"], "liso2", 6)
	_n_bichos = _suelto(d["bicho"], "liso", 40 if baja else 90)
	_n_bola = _pon(lotes["tumba"]["bola"], "tumba", 320.0)
	for q in 3:
		var n1 := _pon(d["red"], "liso2")
		var n2 := _pon(lotes["tumba"]["mano"], "tumba")
		n1.visible = false
		n2.visible = false
		_n_red.append(n1)
		_n_mano.append(n2)
	_brillo = _pon(qm, "brillo")
	_brillo.transform = Transform3D(Basis.from_scale(Vector3(90, 60, 1)), _sarc.origin + Vector3(0, 12, -6))
	_brillo.visible = false
	# el rayo de luz que cae por el centro del pozo
	var po: Array = s["pozo_c"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for a in 17:
		for q in 3:
			var ra: float = [9.0, 15.0, 22.0][q]
			st.set_color(Color(1.0, 0.78, 0.42) * [0.17, 0.10, 0.0][q])
			st.add_vertex(Vector3(cos(a * TAU / 16.0) * ra, [80.0, 38.0, 0.0][q], sin(a * TAU / 16.0) * ra))
	for a in 16:
		for q in 2:
			for w in [0, 3, 1, 1, 3, 4]:
				st.add_index(a * 3 + q + w)
	_pon(st.commit(), "rayo", 300.0).position = Vector3(po[0], po[3], po[1])


## El cielo del atardecer: una bóveda con su degradado, brasa hacia el sol y malva a la espalda
func _boveda() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var su := HACIA_SOL
	for f in 11:
		for a in 33:
			var el := deg_to_rad([-6.0, 0.0, 3.0, 7.0, 12.0, 18.0, 26.0, 36.0, 50.0, 68.0, 90.0][f])
			var d := Vector3(cos(el) * cos(a * TAU / 32.0), sin(el), cos(el) * sin(a * TAU / 32.0))
			var ha := pow(maxf(0.0, Vector2(d.x, d.z).normalized().dot(Vector2(su.x, su.z).normalized()) * 0.5 + 0.5), 1.6)          # hacia el sol, brasa; a la espalda, malva
			var c := Color(1.0, 0.72, 0.50).lerp(Color(1.0, 0.74, 0.36), ha).lerp(Color(0.74, 0.62, 0.62).lerp(Color(0.98, 0.72, 0.48), ha), smoothstep(0.03, 0.26, d.y)).lerp(Color(0.20, 0.34, 0.60), smoothstep(0.14, 0.80, d.y))
			st.set_color(c.lerp(Color(1.0, 0.88, 0.62), pow(maxf(0.0, d.dot(su)), 22.0) * 0.8))
			st.add_vertex(Vector3(d.x * 2150.0, d.y * 1500.0 - 20.0, d.z * 2150.0))
	for f in 10:
		for a in 32:
			var k := f * 33 + a
			for q in [k, k + 1, k + 33, k + 1, k + 34, k + 33]:
				st.add_index(q)
	var malla := st.commit()
	for q in 4:          # una para cada pantalla, que va con su cámara
		var mi := _pon(malla, "cielo")
		mi.layers = 1 << (10 + q)
		_cupulas.append(mi)


# ------------------------------------------------------------------ lo que se mueve

func _process(dt: float) -> void:
	if _n_bola == null:
		return
	if carrera == null or not is_instance_valid(carrera):
		return
	t = carrera.tiempo
	var ti := Time.get_ticks_msec() * 0.001
	var par := 0.88 + 0.08 * sin(ti * 11.0) + 0.05 * sin(ti * 17.3)
	if _mats.has("fuego"):
		_mats["fuego"].albedo_color.a = par
		_mats["halo"].albedo_color.a = 0.22 * par
	var foco: Vector3 = carrera._focos_cam[0] if not carrera._focos_cam.is_empty() else Vector3.ZERO
	# la luz de los coches: de día fuera, de antorcha dentro
	if carrera.clima != null:
		var den := 1.0 if bajo_techo(foco.x, foco.z, foco.y) else 0.0
		_dentro_v = move_toward(_dentro_v, den, dt * 2.5)
		carrera.clima.interior = _dentro_v * 0.8
		carrera.clima.calido = 1.0
		carrera.clima.luz_ciudad = 0.7
		var so := float(_som[clampi(roundi((foco.z - _z0) * 0.5), 0, _nz - 1) * _nx + clampi(roundi((foco.x - _x0) * 0.5), 0, _nx - 1)]) / 255.0 if foco.y < altura(foco.x, foco.z, foco.y) + 14.0 else 0.0
		_som_v = move_toward(_som_v, so, dt * 3.0)
		carrera.clima._energia_sol = 1.35 * (1.0 - 0.78 * _som_v)
	var hondo := false
	for q in carrera._focos_cam.size():
		var f: Vector3 = carrera._focos_cam[q]
		hondo = hondo or f.z > 2440.0 and f.y < 30.0
		if q < _cupulas.size():
			_cupulas[q].position = Vector3(f.x, 0, f.z)
		if q < _soles.size():
			_soles[q].position = f
	if _mats.has("sello"):
		_mats["sello"].albedo_color = Color.WHITE * (1.15 + 0.35 * sin(ti * 5.0))
	if _mats.has("soplo"):
		_mats["soplo"].uv1_offset.x = -fposmod(ti * 0.42, 1.0)
	if _mats.has("cascada"):
		_mats["cascada"].uv1_offset.y = -fposmod(ti * 0.9, 1.0)
	if hondo:
		_mueve_trampas()
	_mueve_rotos()
	_mueve_tiros()
	_mueve_presos()
	_mueve_tumba(dt)


func _mueve_trampas() -> void:
	for k in _hachas.size():
		var h: Array = _hachas[k]
		var a: float = _filo(h)[0]
		var p := punto(float(h[0]), 0.0)
		_n_hachas.set_instance_transform(k, Transform3D(Basis(Vector3.UP, rumbo_de(float(h[0]))) * Basis(Vector3(0, 0, 1), a) * Basis.from_scale(Vector3.ONE * 10.0), p + Vector3(0, float(s["alto"]) - 0.3, 0)))
	for k in _pinchos.size():
		var q: Array = _pinchos[k]
		var w := ancho(float(q[0]))
		var p := punto(float(q[0]), float(q[1]) * w * 0.5)
		_n_pinchos.set_instance_transform(k, Transform3D(Basis(Vector3.UP, rumbo_de(float(q[0]))) * Basis.from_scale(Vector3(w / 5.6, 1, 1)), p + Vector3(0, -2.2 + 2.2 * _sube_pincho(q), 0)))
	var b := _sitio_bola()
	_n_bola.transform = Transform3D(Basis(Vector3.UP, rumbo_de(_metro_bola())) * Basis(Vector3.RIGHT, _metro_bola() / 3.0) * Basis.from_scale(Vector3.ONE * 3.0), b)
	for k in _dardos.size():
		var q: Array = _dardos[k]
		var f := fposmod(t + float(q[1]), 1.5) / 0.4
		for j in 3:
			if f > 1.0:
				_n_dardos.set_instance_transform(k * 3 + j, NADA)
				continue
			var p := punto(float(q[0]) + (j - 1) * 1.1, lerpf(14.8, 1.4, f))
			_n_dardos.set_instance_transform(k * 3 + j, Transform3D(Basis(Vector3.UP, rumbo_de(float(q[0])) - PI * 0.5), p + Vector3(0, 1.2 + 0.5 * j, 0)))
	var fo: Array = s["foso"]
	var n := _n_bichos.instance_count
	for k in n:
		var a := k * 2.399
		var u := fposmod(k * 0.137 + t * 0.05 * (1.0 + (k % 5) * 0.2), 1.0)
		var av: float = lerpf(float(fo[0]) + 1.2, float(fo[1]) + 9.0, u)
		var p := punto(av, sin(a + t * (0.6 + (k % 7) * 0.1)) * 6.4)
		p.y = _bil(_h, p.x, p.z) + 0.05
		_n_bichos.set_instance_transform(k, Transform3D(Basis(Vector3.UP, rumbo_de(av) + cos(a + t) * 0.8) * Basis.from_scale(Vector3.ONE * (1.5 + (k % 3) * 0.5)), p))


func _mueve_rotos() -> void:
	for k in range(_rotos.size() - 1, -1, -1):
		var e: Array = _rotos[k]
		var u: float = t - float(e[5])
		var tr: Transform3D = e[4]
		if u > 1.1 or u < 0.0:
			(e[0] as MultiMesh).set_instance_transform(e[1], NADA)
			_rotos.remove_at(k)
			continue
		var v: Vector3 = e[6]
		var eje := Vector3(v.z, 0.4, -v.x).normalized()
		(e[0] as MultiMesh).set_instance_transform(e[1], Transform3D(Basis(eje, u * 5.0) * tr.basis.scaled(Vector3.ONE * (1.0 - 0.75 * u)), tr.origin + v * u + Vector3(0, 0.8 - 9.0 * u * u, 0)))


func _mueve_tiros() -> void:
	for k in _n_tiros.instance_count:
		if k >= _tiros.size():
			_n_tiros.set_instance_transform(k, NADA)
			continue
		var o: Dictionary = _tiros[k]
		var de: Vector3 = o["de"]
		var a: Vector3 = o["a"]
		var p := de.lerp(a, clampf((t - float(o["t0"])) / float(o["dur"]), 0.0, 1.0))
		_n_tiros.set_instance_transform(k, Transform3D(Basis.looking_at(de - a, Vector3.UP) * Basis.from_scale(Vector3.ONE * 3.2), p))


func _mueve_presos() -> void:
	var r := 0
	var m := 0
	for id in _presos:
		var o: Dictionary = _presos[id]
		var c: CocheSim = carrera.coches[id]
		if not carrera._cerca_camara(c.pos, 260.0):
			continue
		var u := t - float(o["t0"])
		if o["modo"] == "red" and r < 3:
			_n_red[r].visible = true
			_n_red[r].transform = Transform3D(c.base * Basis.from_scale(Vector3.ONE * maxf(1.0, (c.semi + c.radio_c) / 2.3)), c.pos - Vector3(0, 0.5, 0))
			r += 1
		elif o["modo"] == "mano" and m < 3:
			var uu := u / 2.4
			var p: Vector3 = o["de"] if uu < 0.42 else o["a"]
			var su := altura(p.x, p.z, p.y if uu < 0.42 else p.y + 1.0)
			var e := 17.0 if uu < 0.42 else 11.0
			var sube := smoothstep(0.0, 0.14, uu) * (1.0 - smoothstep(0.24, 0.42, uu)) if uu < 0.42 else smoothstep(0.42, 0.72, uu) * (1.0 - smoothstep(0.90, 1.0, uu))
			_n_mano[m].visible = true
			_n_mano[m].transform = Transform3D(Basis(Vector3.UP, float(o["yaw"]) + PI) * Basis.from_scale(Vector3.ONE * e), Vector3(p.x, su - e * 1.45 * (1.0 - sube), p.z) + Basis(Vector3.UP, float(o["yaw"])) * Vector3(0, 0, e * 0.22))
			m += 1
	for q in range(r, 3):
		_n_red[q].visible = false
	for q in range(m, 3):
		_n_mano[q].visible = false


## Cuando llega el primero, la tapa salta y sale la momia
func _mueve_tumba(_dt: float) -> void:
	if _abierta < 0.0 or _n_tapa == null:
		return
	var u := t - _abierta
	var cen := _sarc.origin
	if u < 5.0:
		var w := clampf(u / 1.8, 0.0, 1.0)
		_n_tapa.transform = Transform3D(Basis(Vector3(0, 0, 1), -TAU * w) * _sarc.basis, cen + Vector3(24.0 * w, 4.0 + 15.0 * sin(w * PI) - 6.2 * w, 5.0 * w))
	_n_momia.visible = true
	_brillo.visible = true
	var su := smoothstep(0.5, 3.4, u)          # sale de su tumba hasta casi tocar el techo
	_n_momia.transform = Transform3D(Basis(Vector3.UP, 0.14 * sin(t * 1.4)) * Basis.from_scale(Vector3.ONE * 24.0), cen + Vector3(0, lerpf(-27.0, 2.0 + 0.6 * sin(t * 1.8), su), -3.0))


# ------------------------------------------------------------------ red y plano del cuadro

func empaquetar(_a: PackedFloat32Array) -> void:
	pass


func desempaquetar(_a: PackedFloat32Array, i: int) -> int:
	return i


## Un papiro con el camino: lo recorrido en rojo
func pinta(ci: Control, c: CocheSim, o: Vector2, e: float, fuente: Font) -> void:
	var an := 118.0 * e
	var al := 176.0 * e
	ci.draw_rect(Rect2(o + Vector2(4, 6) * e, Vector2(an, al)), Color(0, 0, 0, 0.3))
	ci.draw_rect(Rect2(o, Vector2(an, al)), Color(0.90, 0.80, 0.58))
	ci.draw_rect(Rect2(o + Vector2(3, 3) * e, Vector2(an - 6 * e, al - 6 * e)), Color(0.55, 0.38, 0.18), false, 1.5 * e)
	var k := (al - 40.0 * e) / 2960.0
	var pon := func(p: Vector2) -> Vector2: return o + Vector2(an * 0.52 - p.x * k * 1.7, al - 30.0 * e - p.y * k)
	ci.draw_rect(Rect2(pon.call(Vector2(400, 1010)), Vector2(760.0 * k * 1.7, 940.0 * k)), Color(0.78, 0.62, 0.40))
	for q: Vector2 in [Vector2(172, 540), Vector2(-134, 925), Vector2(300, 760), Vector2(-240, 330), Vector2(290, 250)]:
		ci.draw_circle(pon.call(q), (5.0 if q.x == 172.0 else 2.6) * e, Color(0.16, 0.48, 0.55))
	ci.draw_circle(pon.call(Vector2(14, 1745)), 4.0 * e, Color(0.22, 0.50, 0.52))
	ci.draw_rect(Rect2(pon.call(Vector2(250, 2410)), Vector2(420.0 * k * 1.7, 140.0 * k)), Color(0.62, 0.42, 0.24))
	for q: Array in [[Vector2(40, 2660), 17.0], [Vector2(-330, 2900), 9.0], [Vector2(345, 2920), 10.0]]:
		var pp: Vector2 = pon.call(q[0])
		var w: float = q[1] * e
		ci.draw_colored_polygon(PackedVector2Array([pp + Vector2(-w, w * 0.6), pp + Vector2(w, w * 0.6), pp + Vector2(0, -w)]), Color(0.80, 0.60, 0.30))
	var l := PackedVector2Array()
	var h := PackedVector2Array()
	for i in range(0, _atajo.size(), 6):
		l.append(pon.call(Vector2(_atajo[i].x, _atajo[i].y)))
	ci.draw_polyline(l, Color(0.35, 0.22, 0.12, 0.6), 1.2 * e)
	l.clear()
	for i in range(0, _ruta.size(), 8):
		var q: Vector2 = pon.call(Vector2(_ruta[i].x, _ruta[i].y))
		l.append(q)
		if i * 5.0 < c.avance and not (_por_atajo.size() > c.id and _por_atajo[c.id] == 1 and i * 5.0 > _av0):
			h.append(q)
	ci.draw_polyline(l, Color(0.35, 0.22, 0.12), 1.8 * e)
	var yo: Vector2 = pon.call(Vector2(c.pos.x, c.pos.z))
	h.append(yo)
	if h.size() > 1:
		ci.draw_polyline(h, Color(0.80, 0.14, 0.08), 2.6 * e)
	var fi := l[l.size() - 1]
	ci.draw_line(fi + Vector2(-3, -3) * e, fi + Vector2(3, 3) * e, Color(0.7, 0.1, 0.06), 2.0 * e)
	ci.draw_line(fi + Vector2(3, -3) * e, fi + Vector2(-3, 3) * e, Color(0.7, 0.1, 0.06), 2.0 * e)
	for w: CocheSim in carrera.jugadores_coches:
		if w != c:
			ci.draw_circle(pon.call(Vector2(w.pos.x, w.pos.z)), 2.6 * e, w.color)
	ci.draw_circle(yo, 4.2 * e, Color.WHITE)
	ci.draw_circle(yo, 3.0 * e, Color(0.9, 0.12, 0.08))
	var z := 0
	for q in _zonas.size():
		if c.avance > float(_zonas[q]):
			z = q
	var fs := int(14.0 * e)
	var tx: String = CORTOS[z]
	ci.draw_rect(Rect2(o + Vector2(0, al - 20.0 * e), Vector2(an, 20.0 * e)), Color(0.24, 0.15, 0.08))
	ci.draw_string(fuente, o + Vector2((an - fuente.get_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x) * 0.5, al - 5.0 * e), tx, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 0.82, 0.42))
