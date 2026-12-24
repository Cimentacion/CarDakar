extends RefCounted
## Da vida a los vehículos de Bichos.gd: el robot anda de verdad (cada pie se planta en el suelo y se queda quieto hasta
## que le toca otra vez), el Cernícalo vuela, los vagones siguen al tren, las agujas giran… Es solo dibujo: no viaja por la
## red ni toca la física, así que cada aparato se calcula lo suyo.

const M := preload("res://scripts/Malla.gd")
const B := preload("res://scripts/Bichos.gd")

static var _malla_llama: ArrayMesh
static var _mat_llama: StandardMaterial3D

var tipo := ""
var nodo: Node3D
var cuerpo: Node3D
var p := {}                    # piezas sueltas
var reposo := {}               # su sitio de reposo
var info := {}
var mochilas: Array = []       # los remolques, a la espalda de los robots: [[nodo, sitio], …]
var llamas: Array = []
var pisadas: Array = []        # polvo de cada pie
var cola := Transform3D()      # postura del último vagón (ahí se engancha el remolque del tren)
var largo_cola := 0.0
var _t := 0.0

# robot
var _fase := 0.0
var _pie := [Vector3.ZERO, Vector3.ZERO]        # tobillos en el mundo, a ras de suelo
var _de := [Vector3.ZERO, Vector3.ZERO]         # de dónde salió el paso
var _planta := [false, false]
var _paso_u := [1.0, 1.0]                       # paso suelto (parado o girando en el sitio)
var _alza := [0.0, 0.0]
var _punta := [0.0, 0.0]
var _polvo_t := [0.0, 0.0]
var _alto := 5.2
var _caido := 0.0
var _incl := 0.0
var _vf := 0.0
var _listo := false
# tren
var _rastro := PackedVector3Array()
var escobazo := 0.0            # 1 → 0 mientras da el escobazo
var _lado := 1.0
# otras
var _k := 0.0
var _giro := 0.0
var mm: MultiMesh              # cabezas de cerdo, cestas de la noria
var tropas                     # luchadores, costaleros, nazarenos
var extra: Node3D
var tropa: RefCounted          # Carruaje o Legion: lo suyo va aparte
var terreno: Terreno           # solo en carrera (en el taller es null)
var via: RefCounted            # los que ponen su propia vía


func empezar(n: Node3D, carro: String) -> void:
	tipo = carro
	nodo = n
	cuerpo = n.get_child(0)
	info = n.get_meta("info")
	p = n.get_meta("piezas", {})
	for k: String in p.keys():
		reposo[k] = (p[k] as Node3D).transform
	if tipo == "carro_caballos" or tipo == "testudo":
		tropa = (B.Carruaje if tipo == "carro_caballos" else B.Legion).new()
		tropa.empezar(nodo, p)
	if tipo == "cernicalo":
		for l in ["i", "d"]:
			for q: Vector3 in B.TOBERAS:
				var f := llama(0.24, 2.0)
				f.position = Vector3(q.x * (1.0 if l == "i" else -1.0), q.y - 0.78, q.z)
				(p["ala_" + l] as Node3D).add_child(f)
				llamas.append(f)
	B.Dos.Futuro.empezar(self, tipo)
	B.Dos.empezar(self, tipo)
	if tipo == "tren_bruja":
		largo_cola = B.VAGON_L * 0.5
	if tipo == "trasatlantico":
		for l in [1.0, -1.0]:
			var e := Label3D.new()
			e.text = "CHATARRITÁNIC"
			e.font_size = 64
			e.pixel_size = 0.0052
			e.modulate = Color(0.98, 0.97, 0.92)
			e.outline_size = 0
			e.shaded = true
			e.position = Vector3(l * 1.42, 2.42, 5.75)
			e.rotation = Vector3(0.0, l * (PI * 0.5 - 0.42), 0)
			cuerpo.add_child(e)
		var pr := Label3D.new()
		pr.text = "CHATARRITÁNIC\nBENIDORM"
		pr.font_size = 64
		pr.pixel_size = 0.0046
		pr.line_spacing = -8.0
		pr.modulate = Color(0.98, 0.97, 0.92)
		pr.outline_size = 0
		pr.shaded = true
		pr.position = Vector3(0, 1.85, -8.75)
		pr.rotation = Vector3(-0.1, PI, 0)
		cuerpo.add_child(pr)


## Llamarada que sale hacia −y (r = radio de la boca)
static func llama(r: float, largo: float) -> MeshInstance3D:
	if _malla_llama == null:
		var v := PackedVector3Array()
		var c := PackedColorArray()
		var ix := PackedInt32Array()
		# dos conos: uno ancho naranja y otro dentro casi blanco
		for q in [[1.0, 1.0, Color(1.0, 0.42, 0.08, 0.75), Color(0.9, 0.12, 0.02, 0.0)], [0.55, 0.62, Color(1.0, 0.95, 0.7, 0.95), Color(1.0, 0.6, 0.15, 0.0)]]:
			var i0 := v.size()
			var filas := [[0.0, 0.85], [0.16, 1.0], [0.5, 0.62], [1.0, 0.04]]
			for f in filas:
				for i in 9:
					var a := TAU * i / 8.0
					v.push_back(Vector3(cos(a) * float(f[1]) * float(q[0]), -float(f[0]) * float(q[1]), sin(a) * float(f[1]) * float(q[0])))
					c.push_back((q[2] as Color).lerp(q[3], float(f[0])))
			for j in 3:
				for i in 8:
					var a := i0 + j * 9 + i
					ix.append_array(PackedInt32Array([a, a + 1, a + 9, a + 1, a + 10, a + 9]))
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_INDEX] = ix
		_malla_llama = ArrayMesh.new()
		_malla_llama.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		_mat_llama = StandardMaterial3D.new()
		_mat_llama.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat_llama.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat_llama.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_mat_llama.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mat_llama.vertex_color_use_as_albedo = true
		_mat_llama.no_depth_test = false
		_mat_llama.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = _malla_llama
	mi.material_override = _mat_llama
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.scale = Vector3(r, largo, r)
	mi.set_meta("r", r)
	mi.set_meta("l", largo)
	return mi


## k = 0 apagada · 1 a tope
static func arde(f: MeshInstance3D, k: float) -> void:
	f.visible = k > 0.02
	if f.visible:
		var r: float = f.get_meta("r")
		var g := randf_range(0.82, 1.15)
		f.scale = Vector3(r * (0.75 + 0.35 * k), float(f.get_meta("l")) * k * g, r * (0.75 + 0.35 * k))


## En carrera: nodo.transform ya trae la postura del coche
func paso(c: CocheSim, t: Terreno, dt: float) -> void:
	dt = minf(dt, 0.05)
	terreno = t
	_t += dt
	if tropa != null:
		tropa.paso(c.vf, c.gas if c.motor_on else 0.0, c, dt)
		return
	match tipo:
		"transformer":
			_andar(c, t, dt)
		"cernicalo":
			_volar(c, t, dt)
		"trasatlantico":
			_navegar(c, dt)
		"tren_bruja":
			_vagones(c, t, dt)
		_:
			_detalles(c.vf, c.gas if c.motor_on else 0.0, c, dt)


## En el taller y en el menú: respira, se mueve un poco y enseña lo que hace
func taller(dt: float) -> void:
	dt = minf(dt, 0.05)
	_t += dt
	if tropa != null:
		tropa.paso(2.2 + 2.2 * sin(_t * 0.5), 0.5, null, dt)
		return
	match tipo:
		"transformer":
			_en_el_sitio(dt)
		"cernicalo":
			_pose_vuelo(0.0, 0.0, 0.35 + 0.15 * sin(_t * 1.3), 0.25 + 0.25 * sin(_t * 1.1))
		"trasatlantico":
			_giro += dt * 2.0
			_girar_helices()
		"tren_bruja":
			_escoba(dt)
			if fmod(_t, 4.0) < dt:
				dar_escobazo(1.0 if randf() < 0.5 else -1.0)
		_:
			_detalles(4.0 + 4.0 * sin(_t * 0.6), 0.5, null, dt)


# ------------------------------------------------------------------ robot que camina

## Postura del cuerpo: cadera a `alto`, girado sobre ella
func _torso(alto: float, dx: float, cabeceo: float, giro: float, ladeo: float) -> Transform3D:
	var r := Basis(Vector3.UP, giro) * Basis(Vector3.RIGHT, cabeceo) * Basis(Vector3(0, 0, 1), ladeo)
	return Transform3D(r, Vector3(dx, alto, 0)) * Transform3D(Basis(), Vector3(0, -B.CADERA.y, 0))


func _poner_torso(t: Transform3D, giro_cabeza: float) -> void:
	cuerpo.transform = t
	(p["cabeza"] as Node3D).transform = t * (reposo["cabeza"] as Transform3D) * Transform3D(Basis(Vector3.UP, giro_cabeza), Vector3.ZERO)
	for q: Array in mochilas:
		(q[0] as Node3D).transform = t * (q[1] as Transform3D)


## Muslo y pierna para que el tobillo llegue a `a` (todo en ejes del robot). La rodilla sale hacia delante.
func _pata(n: String, cad: Vector3, a: Vector3, pie_b: Basis, polo := Vector3(0, 0, 1)) -> void:
	var L1 := B.MUSLO
	var L2 := B.PIERNA
	var d := a - cad
	var l := clampf(d.length(), 1.2, (L1 + L2) * 0.998)
	d = d.normalized()
	a = cad + d * l
	var ca := clampf((L1 * L1 + l * l - L2 * L2) / (2.0 * L1 * l), -1.0, 1.0)
	var perp := (polo - d * polo.dot(d)).normalized()
	var rod := cad + d * ca * L1 + perp * sqrt(1.0 - ca * ca) * L1
	(p["muslo_" + n] as Node3D).transform = Transform3D(_hueso(cad - rod), cad)
	(p["pierna_" + n] as Node3D).transform = Transform3D(_hueso(rod - a), rod)
	(p["pie_" + n] as Node3D).transform = Transform3D(pie_b, a)


## Base con +y a lo largo del hueso (hacia arriba) y z hacia delante
func _hueso(arr: Vector3) -> Basis:
	var y := arr.normalized()
	var x := y.cross(Vector3(0, 0, 1)).normalized()
	return Basis(x, y, x.cross(y))


func _brazos(t: Transform3D, ai: float, ad: float, codo: float, abre := 0.08) -> void:
	for q in [["i", 1.0, ai], ["d", -1.0, ad]]:
		var n: String = q[0]
		var l: float = q[1]
		var hom := t * Vector3(B.HOMBRO.x * l, B.HOMBRO.y, 0)
		var b := t.basis * Basis(Vector3(0, 0, 1), abre * l) * Basis(Vector3.RIGHT, q[2])
		(p["brazo_" + n] as Node3D).transform = Transform3D(b, hom)
		(p["antebrazo_" + n] as Node3D).transform = Transform3D(b * Basis(Vector3.RIGHT, -codo), hom + b * Vector3(0, -B.CODO, 0))


func _andar(c: CocheSim, t: Terreno, dt: float) -> void:
	var esc := nodo.transform.basis.get_scale()
	var e := esc.y
	var yaw := Basis(Vector3.UP, c.yaw)
	var recto := yaw.slerp(c.base.orthonormalized(), 0.18 if c.en_suelo else 0.55) if c.volcado_t <= 0.0 else yaw
	# si vuelca, se cae de bruces y patalea
	_caido = move_toward(_caido, 1.0 if c.volcado_t > 0.35 else 0.0, dt * (2.6 if c.volcado_t > 0.35 else 1.9))
	var suave := _caido * _caido * (3.0 - 2.0 * _caido)
	var origen := c.pos
	if suave > 0.0:
		recto = recto * Basis(Vector3.RIGHT, PI * 0.5 * suave)
		origen += Vector3(0, 0.9 * suave, 0) * e - yaw.z * 4.6 * e * suave
	nodo.transform = Transform3D(recto * Basis.from_scale(esc), origen)
	var v := c.vf
	var va := absf(v)
	var f := yaw.z
	var amp := smoothstep(0.4, 6.0, va)
	var corre := smoothstep(7.0, 20.0, va)
	_vf = lerpf(_vf, v, minf(1.0, dt * 4.0))
	_incl = lerpf(_incl, clampf(0.03 + va * 0.011, 0.0, 0.3) * signf(v + 0.01) + clampf((v - _vf) * 0.05, -0.2, 0.22), minf(1.0, dt * 6.0))
	if suave > 0.02:
		# en el suelo: brazos y piernas a su aire
		_poner_torso(_torso(B.CADERA.y, 0, 0, 0, 0), sin(_t * 5.0) * 0.4)
		for i in 2:
			var n: String = ["i", "d"][i]
			var l := 1.0 if i == 0 else -1.0
			var cad := Vector3(B.CADERA.x * l, B.CADERA.y, 0)
			var s := sin(_t * 11.0 + i * PI) * suave
			_pata(n, cad, cad + Vector3(l * 0.15, -4.5 + 0.5 * absf(s), -1.1 * s), Basis(Vector3.RIGHT, 0.5 * suave))
			_planta[i] = false
			_pie[i] = nodo.transform * (cad + Vector3(0, -4.8, 0))
		_brazos(cuerpo.transform, -2.4 * suave + sin(_t * 9.0) * 0.4 * suave, -2.4 * suave - sin(_t * 9.0) * 0.4 * suave, 0.5)
		_listo = false
		return
	var inv := nodo.transform.affine_inverse()
	# zancada: más larga cuanto más corre
	var zan := clampf(2.3 + va * 0.2, 2.3, 5.2) * e
	var apoyo := lerpf(0.62, 0.4, corre)
	var mueve := va > 0.7 and c.en_suelo
	if mueve:
		_fase = fposmod(_fase + v * dt / (2.0 * zan), 1.0)
	var tob: Array = [Vector3.ZERO, Vector3.ZERO]
	for i in 2:
		var l := 1.0 if i == 0 else -1.0
		var casa := c.pos + yaw.x * l * B.CADERA.x * e
		if not _listo:
			_pie[i] = Vector3(casa.x, t.altura(casa.x, casa.z, casa.y), casa.z)
			_planta[i] = true
			_paso_u[i] = 1.0
		_polvo_t[i] = maxf(0.0, _polvo_t[i] - dt)
		if not c.en_suelo or c.via >= 0:
			# en el aire: las piernas cuelgan y se quedan atrás
			var col := nodo.transform * Vector3(B.CADERA.x * l, B.CADERA.y - 4.35 + 0.25 * sin(_t * 5.0 + i * 2.0), -0.7 - 0.9 * smoothstep(5.0, 25.0, va) + 0.35 * l)
			_pie[i] = col
			_planta[i] = false
			_alza[i] = 0.0
			_punta[i] = lerpf(_punta[i], 0.7, minf(1.0, dt * 6.0))
			tob[i] = inv * col
			continue
		if mueve:
			_paso_u[i] = 1.0
			var fi := fposmod(_fase + 0.5 * i, 1.0)
			if v < 0.0:
				fi = 1.0 - fi
			if fi < apoyo:
				if not _planta[i]:
					_planta[i] = true
					_pie[i].y = t.altura(_pie[i].x, _pie[i].z, _pie[i].y)
					_pisar(c, i)
				# el suelo manda: ese pie ya no se mueve (salvo que se quede imposible de lejos)
				var lejos := Vector2(_pie[i].x - casa.x, _pie[i].z - casa.z).length()
				if lejos > 3.6 * e:
					_pie[i] = Vector3(casa.x, t.altura(casa.x, casa.z, casa.y), casa.z)
				_alza[i] = 0.0
				# despega primero el talón
				_punta[i] = lerpf(_punta[i], 0.75 * smoothstep(apoyo * 0.72, apoyo, fi), minf(1.0, dt * 20.0))
			else:
				if _planta[i]:
					_planta[i] = false
					_de[i] = _pie[i]
				var u := (fi - apoyo) / (1.0 - apoyo)
				var falta := (1.0 - fi) * 2.0 * zan / maxf(va, 0.7)
				var fin := casa + f * signf(v) * zan * apoyo + Vector3(c.vel.x, 0, c.vel.z) * falta
				fin.y = t.altura(fin.x, fin.z, fin.y)
				var q := u * u * (3.0 - 2.0 * u)
				_pie[i] = (_de[i] as Vector3).lerp(fin, q)
				_alza[i] = sin(u * PI) * (0.55 + 0.05 * va) * e
				_punta[i] = lerpf(0.75, -0.38, smoothstep(0.1, 0.75, u)) * (1.0 - smoothstep(0.9, 1.0, u))
		else:
			# parado o girando en el sitio: un paso corto cuando el pie se ha quedado fuera de su sitio
			var d := Vector2(_pie[i].x - casa.x, _pie[i].z - casa.z).length()
			if _paso_u[i] >= 1.0:
				_planta[i] = true
				_pie[i].y = t.altura(_pie[i].x, _pie[i].z, _pie[i].y)
				_alza[i] = 0.0
				if d > 0.45 * e and _paso_u[1 - i] >= 1.0:
					_paso_u[i] = 0.0
					_de[i] = _pie[i]
			else:
				_paso_u[i] = minf(1.0, _paso_u[i] + dt / 0.38)
				var u: float = _paso_u[i]
				_pie[i] = (_de[i] as Vector3).lerp(Vector3(casa.x, t.altura(casa.x, casa.z, casa.y), casa.z), u * u * (3.0 - 2.0 * u))
				_alza[i] = sin(u * PI) * 0.6 * e
				if u >= 1.0:
					_pisar(c, i)
			_punta[i] = lerpf(_punta[i], 0.0, minf(1.0, dt * 10.0))
		tob[i] = inv * ((_pie[i] as Vector3) + Vector3(0, _alza[i] + B.TOBILLO * e, 0))
		# de puntillas el tobillo sube
		tob[i].y += maxf(0.0, _punta[i]) * 0.55
	_listo = true
	# la cadera va tan alta como dejan las piernas: sube sobre la pierna recta y baja en cada zancada
	var balanceo := sin(_fase * TAU) * amp
	var dx := 0.16 * balanceo
	var tope := B.CADERA.y - 0.1
	var L := (B.MUSLO + B.PIERNA) * 0.985
	for i in 2:
		var l := 1.0 if i == 0 else -1.0
		var h := Vector2(tob[i].x - (dx + B.CADERA.x * l), tob[i].z).length()
		if _planta[i] or not mueve:
			tope = minf(tope, tob[i].y + sqrt(maxf(1.0, L * L - h * h)))
	if corre > 0.0 and not (_planta[0] or _planta[1]):
		tope = _alto + 0.02          # corriendo hay un momento en el que no pisa ninguno
	_alto = lerpf(_alto, clampf(tope, 3.4, B.CADERA.y - 0.1), minf(1.0, dt * 13.0))
	var tor := _torso(_alto, dx, _incl, 0.13 * cos(_fase * TAU) * amp - c.giro * 0.08, -0.05 * balanceo - clampf(c.lat_acel * 0.012, -0.12, 0.12))
	_poner_torso(tor, -c.giro * 0.5)
	for i in 2:
		var l := 1.0 if i == 0 else -1.0
		var pie_b := Basis(Vector3.RIGHT, _punta[i])
		if _planta[i]:
			var q: Vector3 = _pie[i]
			var nor := inv.basis * t.normal(q.x, q.z, q.y)
			pie_b = Basis(Quaternion(Vector3.UP, nor.normalized().slerp(Vector3.UP, 0.15))) * pie_b
		_pata(["i", "d"][i], tor * Vector3(B.CADERA.x * l, B.CADERA.y, 0), tob[i], pie_b)
	# los brazos van al revés que las piernas; corriendo, doblados
	var a := cos(_fase * TAU) * amp * lerpf(0.55, 1.0, corre)
	if not c.en_suelo or c.via >= 0:
		_brazos(tor, 0.7 + 0.2 * sin(_t * 7.0), 0.7 - 0.2 * sin(_t * 7.0), 0.4, 0.5)
	else:
		_brazos(tor, a + 0.03 * sin(_t * 1.7), -a + 0.03 * sin(_t * 1.7 + 1.0), 0.32 + 0.95 * corre + 0.2 * amp)
	for i in pisadas.size():
		var g: GPUParticles3D = pisadas[i]
		g.global_position = _pie[i]
		g.emitting = _polvo_t[i] > 0.0


func _pisar(c: CocheSim, i: int) -> void:
	_polvo_t[i] = 0.16
	if c.es_jugador:
		c._son(58.0 + 14.0 * i, 0.1, 0.0)
		c.golpe = maxf(c.golpe, 0.09)


## En el taller marca el paso y de vez en cuando se queda parado respirando
func _en_el_sitio(dt: float) -> void:
	var marcha := smoothstep(0.0, 0.6, sin(_t * 0.55) + 0.35)
	_fase = fposmod(_fase + dt * 0.62 * maxf(marcha, 0.0 if marcha < 0.02 else 0.25), 1.0)
	if marcha < 0.02:
		_fase = lerpf(_fase, roundf(_fase * 2.0) * 0.5, minf(1.0, dt * 4.0))
	var bal := sin(_fase * TAU) * marcha
	var alto := B.CADERA.y - 0.12 - 0.12 * absf(cos(_fase * TAU)) * marcha + 0.025 * sin(_t * 1.8)
	var tor := _torso(alto, 0.14 * bal, 0.02, 0.1 * cos(_fase * TAU) * marcha, -0.04 * bal)
	_poner_torso(tor, 0.35 * sin(_t * 0.7) * (1.0 - marcha))
	for i in 2:
		var l := 1.0 if i == 0 else -1.0
		var u := maxf(0.0, -sin(_fase * TAU + i * PI)) * marcha
		_pata(["i", "d"][i], tor * Vector3(B.CADERA.x * l, B.CADERA.y, 0), Vector3(B.CADERA.x * l, B.TOBILLO + 1.15 * u, 0.55 * u), Basis(Vector3.RIGHT, 0.35 * u))
	var a := cos(_fase * TAU + PI * 0.5) * marcha * 0.5
	_brazos(tor, a, -a, 0.35 + 0.35 * marcha + 0.05 * sin(_t * 1.8))


# ------------------------------------------------------------------ Cernícalo

## Cómo de tumbado va (0 de pie, 1 volando a tope) y los movimientos de alas, patas y garras
func _pose_vuelo(tumba: float, banda: float, aleteo: float, fuerza: float) -> void:
	var r := Basis(Vector3(0, 0, 1), banda) * Basis(Vector3.RIGHT, 0.06 + 1.12 * tumba)
	var t := Transform3D(r, B.C_CENTRO) * Transform3D(Basis(), -B.C_CENTRO)
	cuerpo.transform = t
	for q: Array in mochilas:
		(q[0] as Node3D).transform = t * (q[1] as Transform3D)
	for q in [["i", 1.0], ["d", -1.0]]:
		var n: String = q[0]
		var l: float = q[1]
		var ala: Transform3D = reposo["ala_" + n]
		# de pie bate despacio; deprisa las echa atrás y las deja casi quietas
		var bate := lerpf(sin(_t * 3.4) * 0.16 * aleteo * 2.0, sin(_t * 9.0) * 0.025, tumba)
		ala.basis = Basis(Vector3(0, 0, 1), l * (lerpf(0.1, -0.32, tumba) + bate)) * Basis(Vector3.UP, l * lerpf(0.18, 0.1, tumba))
		(p["ala_" + n] as Node3D).transform = t * ala
		var pata: Transform3D = reposo["garra_" + n]
		pata.basis = Basis(Vector3.RIGHT, lerpf(0.12, 0.42, tumba) + 0.07 * sin(_t * 2.3 + l)) * Basis(Vector3(0, 0, 1), 0.06 * l)
		(p["garra_" + n] as Node3D).transform = t * pata
		var mano: Transform3D = reposo["mano_" + n]
		mano.basis = Basis(Vector3(0, 0, 1), l * lerpf(0.3, 0.16, tumba)) * Basis(Vector3.RIGHT, lerpf(-0.3, 0.55, tumba) + 0.06 * sin(_t * 2.0 + l * 2.0))
		(p["mano_" + n] as Node3D).transform = t * mano
	for f in llamas:
		arde(f, fuerza)


func _volar(c: CocheSim, _terr: Terreno, dt: float) -> void:
	var esc := nodo.transform.basis.get_scale()
	var v := Vector2(c.vel.x, c.vel.z).length()
	var yaw := Basis(Vector3.UP, c.yaw)
	_caido = move_toward(_caido, 1.0 if c.volcado_t > 0.35 else 0.0, dt * 2.2)
	_k = lerpf(_k, smoothstep(4.0, 38.0, v) * (1.0 if c.en_suelo or v > 12.0 else 0.6), minf(1.0, dt * 3.0))
	_giro = lerpf(_giro, clampf(-c.giro * 0.5 + c.lat_acel * 0.02, -0.75, 0.75), minf(1.0, dt * 4.0))
	var b := yaw if c.en_suelo else yaw.slerp(c.base.orthonormalized(), 0.6)
	var o := c.transformacion().origin
	if c.volcado_t > 0.0 or _caido > 0.0:
		b = yaw * Basis(Vector3.RIGHT, 1.45 * _caido) * Basis(Vector3.UP, 0.25 * sin(_t * 6.0) * _caido)
		o = c.pos + Vector3(0, c.elev * (1.0 - _caido) + 0.8 * _caido, 0) - yaw.z * 4.4 * _caido
	# tumbado ocupa menos de alto: baja un poco para no verse perdido en el cielo
	o.y += (0.1 * sin(_t * 1.9) - 1.0 * _k) * (1.0 - _caido)
	nodo.transform = Transform3D(b * Basis.from_scale(esc), o)
	var pot := (0.35 + 0.65 * c.gas) * (1.0 if c.motor_on else 0.0) * (1.0 - _caido)
	if c.nitro_t > 0.0 or c.cohete_on:
		pot = 1.5
	_pose_vuelo(_k * (1.0 - _caido), _giro * (1.0 - _caido), 0.5 + 2.0 * _caido, pot)


# ------------------------------------------------------------------ trasatlántico

func _girar_helices() -> void:
	for l in ["i", "d"]:
		(p["helice_" + l] as Node3D).transform = (reposo["helice_" + l] as Transform3D) * Transform3D(Basis(Vector3(0, 0, 1), _giro * (1.0 if l == "i" else -1.0)), Vector3.ZERO)


func _navegar(c: CocheSim, dt: float) -> void:
	# mece como un barco: despacio, y se tumba un poco en las curvas
	var v := absf(c.vf)
	_k = lerpf(_k, clampf(c.lat_acel * 0.016, -0.13, 0.13), minf(1.0, dt * 1.6))
	var mece := 0.35 + 0.65 * smoothstep(1.0, 18.0, v)
	nodo.transform = nodo.transform * Transform3D(Basis(Vector3(0, 0, 1), _k + 0.022 * sin(_t * 0.9) * mece) * Basis(Vector3.RIGHT, 0.014 * sin(_t * 1.25 + 0.6) * mece), Vector3(0, 0.1 * sin(_t * 1.1) * mece, 0))
	_giro += (c.vf * 0.7 + 6.0 * c.gas) * dt
	_girar_helices()


# ------------------------------------------------------------------ tren de la bruja

func dar_escobazo(lado: float) -> void:
	escobazo = 1.0
	_lado = lado


func _escoba(dt: float) -> void:
	escobazo = maxf(0.0, escobazo - dt * 2.6)
	var base: Transform3D = reposo["escoba"]
	# la levanta y barre de lado a lado; en reposo la menea amenazante
	var u := 1.0 - escobazo
	var golpe := sin(u * PI) if escobazo > 0.0 else 0.0
	var a := lerpf(0.0, -_lado * 1.7, smoothstep(0.15, 0.6, u) - smoothstep(0.7, 1.0, u)) if escobazo > 0.0 else 0.0
	base.basis = Basis(Vector3.UP, a + 0.1 * sin(_t * 2.4)) * Basis(Vector3.RIGHT, -0.7 * golpe * (1.0 - smoothstep(0.3, 0.6, u)) + 0.35 * smoothstep(0.35, 0.6, u) * golpe + 0.08 * sin(_t * 3.1)) * base.basis
	(p["escoba"] as Node3D).transform = base


## Cada vagón pisa por donde pisó la bruja: se guarda el rastro y se colocan a su distancia
func _vagones(c: CocheSim, t: Terreno, dt: float) -> void:
	_escoba(dt)
	var tr := nodo.transform
	var e := tr.basis.get_scale().z
	var z0 := (-2.05 + 0.1) * e
	var ang := tr * Vector3(0, 0, -1.95)
	var n := B.VAGONES
	var total := (B.VAGON_HUECO + B.VAGON_L) * n * e + 1.0
	if c.volcado_t > 0.0:
		_rastro.clear()
		for k in n:
			(p["vagon_%d" % k] as Node3D).transform = reposo["vagon_%d" % k]
		cola = tr * (reposo["vagon_%d" % (n - 1)] as Transform3D)
		return
	ang.y = tr.origin.y
	if _rastro.is_empty() or _rastro[0].distance_squared_to(ang) > 100.0:
		_rastro.clear()
		var atras := -Vector3(sin(c.yaw), 0, cos(c.yaw))
		for k in 26:
			var q := ang + atras * k * total / 25.0
			q.y = t.altura(q.x, q.z, q.y)
			_rastro.push_back(q)
	# marcha atrás: el rastro se recoge
	var sig := _rastro[1] if _rastro.size() > 1 else _rastro[0]
	var ade := Vector3(sin(c.yaw), 0, cos(c.yaw))
	while _rastro.size() > 3 and (ang - _rastro[1]).dot(ade) < 0.25:
		_rastro.remove_at(0)
	if _rastro[0].distance_squared_to(ang) > 0.16:
		_rastro.insert(0, ang)
	else:
		pass
	while _rastro.size() > 90:
		_rastro.remove_at(_rastro.size() - 1)
	var inv := tr.affine_inverse()
	var d := B.VAGON_HUECO * e
	for k in n:
		var pa := _en_rastro(ang, d, t)
		var pb := _en_rastro(ang, d + B.VAGON_L * e, t)
		var z := (pa - pb)
		if z.length_squared() < 0.01:
			z = ade
		z = z.normalized()
		var x := Vector3.UP.cross(z).normalized()
		# traquetea como en la feria
		var b := Basis(x, z.cross(x), z) * Basis(Vector3(0, 0, 1), 0.02 * sin(_t * 8.0 + k * 2.0) * minf(1.0, absf(c.vf) * 0.1))
		var g := Transform3D(b * Basis.from_scale(Vector3.ONE * e), (pa + pb) * 0.5)
		(p["vagon_%d" % k] as Node3D).transform = inv * g
		cola = Transform3D(b, g.origin)
		d += (B.VAGON_HUECO + B.VAGON_L) * e
	sig = sig
	z0 = z0


## Punto del rastro a `d` metros por detrás del enganche
func _en_rastro(ang: Vector3, d: float, t: Terreno) -> Vector3:
	var a := ang
	for q in _rastro:
		var l := a.distance_to(q)
		if l >= d and l > 0.0001:
			var r := a.lerp(q, d / l)
			r.y = t.altura(r.x, r.z, r.y)
			return r
		d -= l
		a = q
	# se acabó el rastro: sigue recto
	var m := _rastro.size()
	var dir := (_rastro[m - 1] - _rastro[maxi(0, m - 3)])
	dir.y = 0.0
	dir = dir.normalized() if dir.length_squared() > 0.001 else Vector3(0, 0, -1)
	var f := a + dir * d
	f.y = t.altura(f.x, f.z, f.y)
	return f


# ------------------------------------------------------------------ detalles de los demás

func _pon(n: String, b: Basis, d := Vector3.ZERO) -> void:
	var r: Transform3D = reposo[n]
	(p[n] as Node3D).transform = Transform3D(r.basis * b, r.origin + d)


func _detalles(v: float, gas: float, c: CocheSim, dt: float) -> void:
	var va := absf(v)
	match tipo:
		"tanque_tortuga":
			# al disparar o recibir un golpe mete la cabeza
			if c != null:
				if c.golpe > 0.35 or c.calambre_t > 0.0:
					_k = 1.0
				if c.municion < int(_giro):
					_k = maxf(_k, 0.45)
				_giro = float(c.municion)
			_k = maxf(0.0, _k - dt * 0.9)
			var m := smoothstep(0.0, 0.35, _k)
			_pon("morro", Basis(Vector3.UP, (-c.giro if c != null else sin(_t * 0.8)) * 0.35 * (1.0 - m)) * Basis(Vector3.RIGHT, 0.05 * sin(_t * 2.1 + va * 0.3)), Vector3(0, 0.03 * sin(_t * 2.6), -0.85 * m))
		"bombarda":
			# los doce tubos se meten de golpe con cada andanada; la bandera ondea con el viento de la marcha
			if c != null:
				if c.municion < int(_giro):
					_k = 1.0
				_giro = float(c.municion)
			elif fmod(_t, 5.0) < dt:
				_k = 1.0
			_k = maxf(0.0, _k - dt * 1.1)
			var en := 1.0 - 0.17 * _k * _k
			_pon("tubos", Basis.from_scale(Vector3(en, 1.0, en)))
			var vv := clampf(absf(v) / 25.0, 0.15, 1.0)
			_pon("bandera", Basis(Vector3.UP, 0.16 * sin(_t * (3.0 + 5.0 * vv)) + 0.07 * sin(_t * 11.0) * vv) * Basis(Vector3(0, 0, 1), 0.05 * sin(_t * 7.0)))
		"cazacarros", "obus", "torreon":
			# el tubo retrocede de golpe con cada disparo y vuelve despacio
			if c != null:
				if c.municion < int(_giro):
					_k = 1.0
				_giro = float(c.municion)
			elif fmod(_t, 5.0) < dt:
				_k = 1.0
			_k = maxf(0.0, _k - dt * 1.3)
			var atras := -(0.75 if tipo == "obus" else 0.5) * _k * _k
			if tipo == "torreon":
				var quiere: float = c.torre_yaw if c != null else 0.9 * sin(_t * 0.5)
				if c != null and _k <= 0.0:
					c.torre_yaw = lerpf(c.torre_yaw, 0.0, minf(1.0, dt * 0.6))
				_incl = lerp_angle(_incl, quiere, minf(1.0, dt * (14.0 if _k > 0.6 else 5.0)))
				var b := Basis(Vector3.UP, _incl)
				var eje: Vector3 = (reposo["torre"] as Transform3D).origin
				(p["torre"] as Node3D).transform = Transform3D(b, eje)
				var oc: Vector3 = (reposo["canon"] as Transform3D).origin - eje
				(p["canon"] as Node3D).transform = Transform3D(b, eje + b * (oc + Vector3(0, 0, atras)))
			else:
				var rc: Transform3D = reposo["canon"]
				(p["canon"] as Node3D).transform = Transform3D(rc.basis, rc.origin + rc.basis.z * atras)
		"jacuzzi":
			# el agua se va al lado contrario, y el señor bebe cuando toca (o por gusto, cada rato)
			var ax := clampf((c.lat_acel if c != null else 5.0 * sin(_t * 0.9)) * 0.03, -0.22, 0.22)
			_vf = lerpf(_vf, v, minf(1.0, dt * 3.0))
			var az := clampf((v - _vf) * 0.05, -0.16, 0.16)
			_giro = lerpf(_giro, ax, minf(1.0, dt * 5.0))
			_pon("agua", Basis(Vector3(0, 0, 1), -_giro + 0.02 * sin(_t * 5.0)) * Basis(Vector3.RIGHT, az + 0.015 * sin(_t * 6.3)), Vector3(0, 0.015 * sin(_t * 7.0), 0))
			var bebe := 0.0
			if c != null and c.trago_t > 2.6:
				bebe = smoothstep(4.5, 4.1, c.trago_t) * smoothstep(2.6, 3.0, c.trago_t)
			else:
				var u := fmod(_t, 7.0)
				bebe = smoothstep(4.6, 5.1, u) * (1.0 - smoothstep(6.3, 6.8, u))
			# el cuerpo se balancea con las curvas y respira; la risa le mueve los hombros
			var risa := absf(sin(_t * 9.0)) * 0.008 * (1.0 - bebe)
			var cu := Transform3D(Basis(Vector3(0, 0, 1), _giro * 0.4) * Basis(Vector3.RIGHT, -az * 0.4 - 0.06), B.SENOR + Vector3(0, float(info.get("sube", 0.0)) + 0.012 * sin(_t * 1.9), 0))
			(p["tronco"] as Node3D).transform = cu
			var cab := cu * Transform3D(Basis(), Vector3(0, 1.22 + risa, 0)) * Transform3D(Basis(Vector3.UP, 0.22 * sin(_t * 0.6) * (1.0 - bebe) - (c.giro * 0.35 if c != null else 0.0)) * Basis(Vector3.RIGHT, -0.2 * bebe + 0.03 * sin(_t * 1.3)) * Basis(Vector3(0, 0, 1), -_giro * 0.5), Vector3.ZERO) * Transform3D(Basis(), Vector3(0, -1.22, 0))
			(p["cabeza"] as Node3D).transform = cab
			(p["cara"] as Node3D).transform = cab
			# la jarra va de la mano: hombro, codo y muñeca se calculan
			var jb := Basis(Vector3(0, 0, 1), 0.07 * sin(_t * 1.8) * (1.0 - bebe)) * Basis(Vector3.RIGHT, -1.12 * bebe)
			var jc := Vector3(-0.5, 0.86 + 0.02 * sin(_t * 2.2), 0.5).lerp(Vector3(0, 1.335, 0.74), bebe)
			var man := jc + jb * Vector3(-0.21, 0.2, 0)
			var hom := Vector3(-0.66, 1.0, -0.05)
			var dd := man - hom
			var lar := clampf(dd.length(), 0.2, 0.955)
			dd = dd.normalized()
			var ca := clampf((0.46 * 0.46 + lar * lar - 0.5 * 0.5) / (2.0 * 0.46 * lar), -1.0, 1.0)
			var polo := Vector3(-0.75, -0.7, 0.1)
			var pe := (polo - dd * polo.dot(dd)).normalized()
			var cod := hom + dd * ca * 0.46 + pe * sqrt(1.0 - ca * ca) * 0.46
			(p["brazo"] as Node3D).transform = cu * Transform3D(_hueso(hom - cod), hom)
			# el antebrazo gira para que la palma dé al asa
			var y := (cod - man).normalized()
			var x := (jb.x - y * jb.x.dot(y)).normalized() * -1.0
			(p["ante"] as Node3D).transform = cu * Transform3D(Basis(x, y, x.cross(y)), cod)
			(p["jarra"] as Node3D).transform = cu * Transform3D(jb, jc)
		"tanque_tetera":
			# hierve: la tapa baila
			var h := 0.25 + 0.75 * gas
			_pon("tapa", Basis(Vector3(0, 0, 1), 0.07 * sin(_t * 23.0) * h) * Basis(Vector3.RIGHT, 0.06 * sin(_t * 19.0 + 1.0) * h), Vector3(0, absf(sin(_t * 21.0)) * 0.07 * h, 0))
		"cazatormentas":
			_giro += dt * (1.4 + va * 0.45)
			_pon("radar", Basis(Vector3.UP, _t * 1.5))
			_pon("molinillo", Basis(Vector3.UP, _giro * 2.0))
		"cronomovil":
			var atras := c != null and c.rebobina_t > 0.0
			_giro += dt * (-26.0 if atras else 0.5)
			_pon("aguja_m", Basis(Vector3(0, 0, 1), -_giro * -1.0))
			_pon("aguja_h", Basis(Vector3(0, 0, 1), _giro / 12.0))
			var suena: bool = atras or (c == null and fmod(_t, 6.0) > 5.0)
			_pon("martillo", Basis(Vector3(0, 0, 1), sin(_t * 60.0) * 0.5 if suena else 0.0))
		"salchicha":
			var aire := smoothstep(3.0, 30.0, va)
			for l in ["i", "d"]:
				var s := 1.0 if l == "i" else -1.0
				var o := lerpf(0.05 * sin(_t * 2.0), 1.15 + 0.16 * sin(_t * 17.0 + s), aire)
				_pon("oreja_" + l, Basis(Vector3.UP, s * 0.5 * aire) * Basis(Vector3(0, 0, 1), s * o * 0.75) * Basis(Vector3.RIGHT, o * 0.55))
			var feliz := 0.25 + (0.35 if gas > 0.5 else 0.0)
			if c != null and c.en_rebufo:
				feliz = 0.9
			_pon("rabo", Basis(Vector3(0, 0, 1), sin(_t * (7.0 + 8.0 * feliz)) * feliz))
			_pon("lengua", Basis(Vector3(0, 0, 1), 0.25 * sin(_t * 4.0)) * Basis(Vector3.RIGHT, 0.25 * aire + 0.12 * sin(_t * 13.0) * aire) )
		_:
			B.Dos.mueve(self, tipo, v, gas, c, dt)
