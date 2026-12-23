extends RefCounted
## Suspensión que se ve: la carrocería flota sobre muelles (bota en los baches y al caer, hunde el morro al frenar,
## lo levanta al acelerar y se tumba en las curvas) y cada rueda busca su suelo. Es solo dibujo: no cambia la física
## del coche ni viaja por la red, cada aparato se calcula la suya.

var y := 0.0            # cuánto está la carrocería por encima (+) o por debajo (−) de su sitio
var vy := 0.0
var cab := 0.0          # cabeceo (+ = morro abajo)
var vcab := 0.0
var bal := 0.0          # balanceo
var vbal := 0.0
var _y_mundo := 0.0
var _vf := 0.0
var _ac := 0.0
var _golpe := 0.0
var _suelo := true
var _listo := false
var ruedas := PackedFloat32Array()      # lo que sube o baja cada rueda respecto a su sitio en la carrocería


## Mueve la carrocería. rec = recorrido (m). Devuelve lo que hay que añadir a la postura del coche.
func paso(c: CocheSim, dt: float, rec: float) -> Transform3D:
	dt = minf(dt, 0.05)
	var yo := c.pos.y
	if not _listo or (absf(yo - _y_mundo) > 3.0 and c.via < 0) or c.volcado_t > 0.0:
		_listo = true
		_y_mundo = yo
		_vf = c.vf
		_ac = 0.0
		y = 0.0
		vy = 0.0
		cab = 0.0
		vcab = 0.0
		bal = 0.0
		vbal = 0.0
		return Transform3D()
	if dt <= 0.0:
		return _tr()
	var susp := float(c.st.get("susp", 0.0))
	# mejores amortiguadores: botan menos veces
	var w := 11.0
	var amort := 2.0 * w * (0.26 + 0.05 * minf(susp, 5.0))
	# --- arriba y abajo: la masa se queda atrás cuando el suelo sube o baja
	# (la velocidad vertical de la física va suavizada; restando posiciones temblaba con los fotogramas)
	var v_suelo := clampf(c.vel.y, -30.0, 30.0) if c.via < 0 else 0.0
	_y_mundo = yo
	if c.en_suelo:
		vy -= v_suelo - _v_ant if absf(v_suelo - _v_ant) < 22.0 else 0.0
	_v_ant = v_suelo
	vy = clampf(vy, -5.0, 5.0)
	vy += (-w * w * (y - (rec * 0.45 if not c.en_suelo else 0.0)) - amort * vy) * dt
	y += vy * dt
	if y < -rec:
		y = -rec
		vy = absf(vy) * 0.25
	elif y > rec * 1.3:
		y = rec * 1.3
		vy = -absf(vy) * 0.2
	# --- morro: aceleración de verdad (gas, freno, golpes)
	var a := clampf((c.vf - _vf) / dt, -25.0, 25.0)
	_vf = c.vf
	_ac = lerpf(_ac, a if c.en_suelo else 0.0, minf(1.0, dt * 9.0))
	var k_rec := rec / 0.1
	var ob := clampf(-_ac * 0.0105 * k_rec, -0.075 * k_rec, 0.085 * k_rec)
	# ruedas reventadas: esa esquina va más baja
	var ob_r := 0.0
	var ob_y := 0.0
	if c.pinchado and c.es_jugador:
		for k in 4:
			if c.estado_rueda(k) >= 1.0:
				var h := 0.1 if not c.ruedas_fuera[k] else 0.22
				ob += h * 0.2 * (1.0 if k < 2 else -1.0)
				ob_r += h * 0.36 * (-1.0 if k % 2 == 0 else 1.0)
				ob_y -= h * 0.25
	# acaba de caer torcido: se endereza sobre los muelles
	if c.resto_cab != 0.0 or c.resto_bal != 0.0:
		cab += c.resto_cab
		bal += c.resto_bal
		c.resto_cab = 0.0
		c.resto_bal = 0.0
		_ancho = 0.55
	_ancho = move_toward(_ancho, 0.14, dt * 0.9)
	vcab += (-90.0 * (cab - ob) - 7.0 * vcab) * dt
	cab = clampf(cab + vcab * dt, -_ancho, _ancho)
	# --- balanceo: lo que se tumba en las curvas ya lo da la física; aquí solo el vaivén al volver
	var ob2 := (clampf(c.lat_acel * 0.005, -0.06, 0.06) * k_rec if not c.en_linea else 0.0) + ob_r
	vbal += (-85.0 * (bal - ob2) - 5.5 * vbal) * dt
	bal = clampf(bal + vbal * dt, -_ancho, _ancho)
	# --- golpes: sacudida
	if c.golpe > _golpe + 0.12:
		vbal += randf_range(-1.0, 1.0) * c.golpe * 1.7
		vcab += randf_range(-0.6, 1.0) * c.golpe * 1.2
		vy -= c.golpe * 0.7
	_golpe = c.golpe
	return _tr()


var _v_ant := 0.0
var _ancho := 0.14            # topes del cabeceo y el balanceo (más abiertos recién caído)


func _tr() -> Transform3D:
	return Transform3D(Basis(Vector3(1, 0, 0), cab) * Basis(Vector3(0, 0, 1), bal), Vector3(0, y, 0))


## Lo que sube o baja cada rueda para pisar su trozo de suelo. t = postura ya con la suspensión.
func pisa(c: CocheSim, t: Transform3D, bases: Array, terreno: Terreno, dt: float, rec: float) -> void:
	if ruedas.size() != bases.size():
		ruedas.resize(bases.size())
	var up := maxf(0.5, t.basis.y.y)
	var k := 1.0 - exp(-dt * 28.0)
	for i in bases.size():
		var b: Vector3 = bases[i]
		var d := -rec * 1.5
		if c.volcado_t > 0.0:
			d = -rec * 0.6
		elif c.en_suelo:
			var p := t * Vector3(b.x, 0.0, b.z)
			d = 0.0 if c.via >= 0 else clampf((terreno.altura(p.x, p.z, p.y) - c.hundido - p.y) / up, -rec * 1.5, rec)
		ruedas[i] = lerpf(ruedas[i], d, k)
