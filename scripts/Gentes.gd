extends RefCounted
## Lo que hacen solos los que van dentro de los coches: el papa del papamóvil (a quien mira se queda clavado) y los mapaches del
## coche viejo (roban 25 litros o una rueda). El dibujo se lo calcula cada aparato; los efectos los reparte quien manda.

const Papa := preload("res://scripts/Papa.gd")
const Viejo := preload("res://scripts/Viejo.gd")
const Sumo := preload("res://scripts/Sumo.gd")
const Maquinas := preload("res://scripts/Maquinas.gd")
const Mercado := preload("res://scripts/Mercado.gd")
const Astillero := preload("res://scripts/Astillero.gd")
const Calle := preload("res://scripts/Calle.gd")
const Comida := preload("res://scripts/Comida.gd")
const Circo := preload("res://scripts/Circo.gd")
const ALCANCE_SUMO := 24.0
const ALCANCE_RESPETO := 20.0
const ALCANCE_PAPA := 32.0
const TARDA := 0.55           # lo que tarda en hacer efecto la mirada
const DURA := 3.0
const ALCANCE_MAPA := 6.5     # entre chapa y chapa
var _im: MeshInstance3D
var _busca := 0.0
var _hay_rayo := false


func paso(ca, dt: float) -> void:
	_busca -= dt
	var toca := _busca <= 0.0
	if toca:
		_busca = 0.12
	var rayos: Array = []
	for c: CocheSim in ca.jugadores_coches:
		if bool(c.st.get("papa", false)):
			_papa(ca, c, dt, toca, rayos)
		if bool(c.st.get("mapaches", false)):
			_mapaches(ca, c, dt, toca)
		if bool(c.st.get("sumo", false)):
			_sumo(ca, c, dt)
		if bool(c.st.get("garra", false)):
			_garra(ca, c, dt, toca)
		if bool(c.st.get("taladro", false)):
			_taladro(ca, c, dt, toca)
		if bool(c.st.get("respeto", false)):
			_respeto(ca, c, dt, toca)
		if bool(c.st.get("feria", false)):
			Mercado.topetazo(ca, c, dt, toca)
		if bool(c.st.get("de_repuesto", false)):
			Mercado.repuesto(c, dt)
		if bool(c.st.get("horquilla", false)):
			Astillero.horquilla(ca, c, dt, toca)
		if bool(c.st.get("remos", false)):
			Astillero.remazo(ca, c, dt, toca)
		if int(c.st.get("vende", 0)) > 0:
			Comida.vende(ca, c, dt, toca)
		if bool(c.st.get("kebab", false)):
			Comida.kebab(ca, c, dt, toca)
		if bool(c.st.get("portazo", false)):
			Calle.portazo(ca, c, dt, toca)
		if bool(c.st.get("rodete", false)):
			Astillero.rodete(ca, c, dt, toca)
		if bool(c.st.get("trompa", false)):
			Circo.trompa(ca, c, dt, toca)
		if bool(c.st.get("apisona", false)):
			Circo.apisona(ca, c, dt, toca)
		if bool(c.st.get("cuna", false)):
			Circo.rampa(ca, c, dt, toca)
		if c.noria_t > 0.0:
			c.noria_t = maxf(0.0, c.noria_t - dt)
	if not rayos.is_empty() or _hay_rayo:
		_pinta(ca, rayos)
	_hay_rayo = not rayos.is_empty()


func _vale(ca, c: CocheSim, o: CocheSim) -> bool:
	return o != c and o.volcado_t <= 0.0 and o.fantasma_t <= 0.0 and not o.atraviesa()


func _papa(ca, c: CocheSim, dt: float, toca: bool, rayos: Array) -> void:
	if c.volcado_t > 0.0 or ca.estado != "corriendo":
		c.mira_o = null
		return
	c.mira_cd = maxf(0.0, c.mira_cd - dt)
	if c.mira_o == null:
		if c.mira_cd > 0.0 or not toca:
			return
		var mejor: CocheSim = null
		var dm := ALCANCE_PAPA
		for o: CocheSim in ca.coches:
			if not _vale(ca, c, o) or o.rezo_t > 0.0 or o.parado_t > 0.0 or absf(o.vf) < 4.0:
				continue
			var d: Vector3 = o.pos - c.pos
			# mejor los de delante y los de al lado
			var pesa := d.length() * (1.0 if d.dot(c.adelante()) > -3.0 else 1.6)
			if pesa < dm and absf(d.y) < 9.0:
				dm = pesa
				mejor = o
		if mejor != null:
			c.mira_o = mejor
			c.mira_t = 0.0
		return
	var o: CocheSim = c.mira_o
	c.mira_t += dt
	if o.volcado_t > 0.0 or o.pos.distance_squared_to(c.pos) > 60.0 * 60.0:
		c.mira_o = null
		c.mira_cd = 0.6
		return
	if c.mira_t >= TARDA and c.mira_t - dt < TARDA:
		o.rezo_t = DURA
		if ca.armas.autoridad:
			ca.armas._aplicar(o, "bendito", Vector3.ZERO, c.id)
		if not c.remoto or ca._cerca_camara(c.pos, 90.0):
			ca.Son.en("coro", ca.M(o.pos), 0.8, 1.0, 120.0)
	if c.mira_t > TARDA + 0.9:
		c.mira_o = null
		c.mira_cd = 1.4
		return
	var tr := c.transformacion()
	rayos.append([ca.M(tr * (Papa.PAPA + Vector3(0, 0.75, 0.25))), ca.M(o.pos + Vector3(0, 0.9 + o.elev, 0)), c.mira_t, maxf(1.0, o.radio_c)])


## Los luchadores: cuando cae el pie, la onda levanta y aparta a los que estén cerca
func _sumo(ca, c: CocheSim, dt: float) -> void:
	if c.volcado_t > 0.0 or ca.estado != "corriendo":
		return
	var antes := fposmod(c.sumo_t, Sumo.CICLO)
	c.sumo_t += dt
	if not (antes < Sumo.PISOTON and antes + dt >= Sumo.PISOTON):
		return
	ca.poderes._onda(c.pos + Vector3(0, 0.4, 0), ALCANCE_SUMO, 0.55, Color(1.0, 0.82, 0.5, 0.85))
	Armas.Locas.reventar(ca, "vaca", ca.M(c.pos + Vector3(0, 0.5, 0)))
	c.golpe = maxf(c.golpe, 0.28)
	if ca._cerca_camara(c.pos, 120.0):
		ca.Son.en("yunque", ca.M(c.pos), 0.8, 0.55, 140.0)
	if not ca.armas.autoridad:
		return
	for o: CocheSim in ca.coches:
		if not _vale(ca, c, o) or not o.en_suelo or o.elev > 1.5:
			continue
		var d: Vector3 = o.pos - c.pos
		if absf(d.y) > 5.0:
			continue
		d.y = 0.0
		var l := d.length()
		if l < ALCANCE_SUMO and l > 0.1:
			ca.armas._aplicar(o, "sumo", d / l * lerpf(10.0, 4.0, l / ALCANCE_SUMO) + Vector3(0, lerpf(7.5, 3.5, l / ALCANCE_SUMO), 0), c.id)


## La grúa: engancha al que se arrima y lo tira para atrás
func _garra(ca, c: CocheSim, dt: float, toca: bool) -> void:
	c.robo_t += dt
	c.robo_cd = maxf(0.0, c.robo_cd - dt)
	if c.volcado_t > 0.0 or ca.estado != "corriendo":
		return
	if c.robo_o != null and c.robo_t >= Maquinas.GARRA_COGE and c.robo_t - dt < Maquinas.GARRA_COGE:
		var v: CocheSim = c.robo_o
		if v.pos.distance_squared_to(c.pos) < 16.0 * 16.0:
			if ca.armas.autoridad:
				ca.armas._aplicar(v, "grua", c.adelante() * -15.0 + Vector3(0, 9.0, 0), c.id)
			if ca._cerca_camara(c.pos, 90.0):
				ca.Son.en("gancho", ca.M(v.pos), 0.9, 0.7, 120.0)
	if c.robo_cd > 0.0 or not toca:
		return
	var mejor: CocheSim = null
	var dm := 11.5
	for o: CocheSim in ca.coches:
		if not _vale(ca, c, o) or not o.en_suelo:
			continue
		var d: Vector3 = o.pos - c.pos
		if absf(d.y) > 4.0:
			continue
		# mejor los de delante: a los de atrás ya los ha adelantado
		var l := d.length() * (1.0 if d.dot(c.adelante()) > -2.0 else 1.9)
		if l < dm:
			dm = l
			mejor = o
	if mejor == null:
		return
	c.robo_o = mejor
	c.robo_t = 0.0
	c.robo_cd = 4.2


## La tuneladora: al que pilla la broca le revienta una rueda y lo aparta
func _taladro(ca, c: CocheSim, dt: float, toca: bool) -> void:
	c.respeto_cd = maxf(0.0, c.respeto_cd - dt)
	if c.respeto_cd > 0.0 or not toca or not ca.armas.autoridad or c.volcado_t > 0.0 or ca.estado != "corriendo" or absf(c.vf) < 3.0:
		return
	var pu: Vector3 = c.pos + c.adelante() * (c.semi + c.radio_c + 0.6)
	for o: CocheSim in ca.coches:
		if not _vale(ca, c, o) or not o.en_suelo:
			continue
		var d: Vector3 = o.pos - pu
		if absf(d.y) > 3.0:
			continue
		d.y = 0.0
		if d.length() < 2.3 + o.radio_c:
			var la := signf(d.dot(c.izquierda()) + 0.01)
			ca.armas._aplicar(o, "taladro", c.izquierda() * la * 9.0 + c.adelante() * maxf(0.0, c.vf) * 0.25 + Vector3(0, 6.0, 0), c.id)
			c.respeto_cd = 0.5
			c.golpe = maxf(c.golpe, 0.2)


## La procesión: el que pasa cerca corriendo, frena
func _respeto(ca, c: CocheSim, dt: float, toca: bool) -> void:
	c.respeto_cd = maxf(0.0, c.respeto_cd - dt)
	if c.respeto_cd > 0.0 or not toca or not ca.armas.autoridad or c.volcado_t > 0.0 or ca.estado != "corriendo":
		return
	c.respeto_cd = 0.45
	for o: CocheSim in ca.coches:
		if not _vale(ca, c, o) or absf(o.vf) < 14.0:
			continue
		var d: Vector3 = o.pos - c.pos
		if absf(d.y) < 6.0 and d.length_squared() < ALCANCE_RESPETO * ALCANCE_RESPETO:
			ca.armas._aplicar(o, "respeto", Vector3.ZERO, c.id if not o.es_jugador else -1)


func _mapaches(ca, c: CocheSim, dt: float, toca: bool) -> void:
	c.robo_t += dt
	c.robo_cd = maxf(0.0, c.robo_cd - dt)
	if c.volcado_t > 0.0 or ca.estado != "corriendo":
		return
	# a mitad de camino, la garra llega y se lo queda
	var mitad := Viejo.DURA * 0.48
	if c.robo_o != null and c.robo_t >= mitad and c.robo_t - dt < mitad:
		var v: CocheSim = c.robo_o
		if ca.armas.autoridad:
			ca.armas._aplicar(v, "robo_gas" if c.robo_que == 0 else "robo_rueda", Vector3.ZERO, c.id)
		if not v.es_jugador and not v.remoto and c.robo_que == 1:
			v.lento_t = maxf(v.lento_t, 2.5)
	if c.robo_o != null and c.robo_t >= Viejo.DURA and c.robo_t - dt < Viejo.DURA and ca.armas.autoridad:
		ca.armas._aplicar(c, "botin_gas" if c.robo_que == 0 else "botin_rueda", Vector3.ZERO, -1)
	if c.robo_cd > 0.0 or not toca:
		return
	var lat := c.izquierda()
	var mejor: CocheSim = null
	var dm := ALCANCE_MAPA
	for o: CocheSim in ca.coches:
		if not _vale(ca, c, o) or o.combustible <= 1.0:
			continue
		var d: Vector3 = o.pos - c.pos
		if absf(d.y) > 3.0 or d.length_squared() > 400.0:
			continue
		# distancia de chapa a chapa contando lo largo que es el otro
		var ej := o.base.z
		var q := d - ej * clampf(d.dot(ej), -o.semi, o.semi)
		var dist := q.length() - o.radio_c - c.radio_c
		if dist < dm:
			dm = dist
			mejor = o
	if mejor == null:
		return
	c.robo_o = mejor
	c.robo_l = 0 if lat.dot(mejor.pos - c.pos) > 0.0 else 1
	# una de cada tres, la rueda (con un número que sale igual en todos los aparatos)
	c.robo_que = 1 if (int(ca.tiempo * 2.0) + mejor.id) % 3 == 0 else 0
	c.robo_t = 0.0
	c.robo_cd = 2.8


## El haz de luz: de la cara del papa al coche, con aros que van corriendo
func _pinta(ca, rayos: Array) -> void:
	if _im == null or not is_instance_valid(_im):
		_im = MeshInstance3D.new()
		_im.mesh = ImmediateMesh.new()
		_im.material_override = Armas.Locas._brillo()
		_im.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_im.top_level = true
		_im.custom_aabb = AABB(Vector3(-20000, -2000, -20000), Vector3(40000, 5000, 40000))
		ca.add_child(_im)
	var im: ImmediateMesh = _im.mesh
	im.clear_surfaces()
	if rayos.is_empty():
		return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for r: Array in rayos:
		var a: Vector3 = r[0]
		var b: Vector3 = r[1]
		var t: float = r[2]
		var u := clampf(t / TARDA, 0.0, 1.0)
		var fin := a.lerp(b, smoothstep(0.0, 1.0, u))
		var ap := 1.0 - smoothstep(TARDA + 0.3, TARDA + 0.9, t)
		var ej := (b - a).normalized()
		var x := ej.cross(Vector3.UP).normalized()
		var y := x.cross(ej)
		var ra := 0.10
		var rb: float = lerpf(0.10, float(r[3]) * 1.05, u)
		var n := 10
		for i in n:
			var p := TAU * i / n + t * 1.5
			var q := TAU * (i + 1) / n + t * 1.5
			var dp := x * cos(p) + y * sin(p)
			var dq := x * cos(q) + y * sin(q)
			var c0 := Color(1.0, 0.9, 0.55, (0.34 if i % 2 == 0 else 0.16) * ap)
			var c1 := Color(1.0, 0.8, 0.35, 0.06 * ap)
			for w in [[a + dp * ra, c0], [a + dq * ra, c0], [fin + dq * rb, c1], [a + dp * ra, c0], [fin + dq * rb, c1], [fin + dp * rb, c1]]:
				im.surface_set_color(w[1])
				im.surface_add_vertex(w[0])
			for k in 3:
				var f := fposmod(t * 1.6 + k / 3.0, 1.0)
				var o := a.lerp(fin, f)
				var rr := lerpf(ra, rb, f) * 1.12
				var g := 0.05 + 0.1 * f
				var cc := Color(1.0, 0.88, 0.45, 0.75 * ap * (1.0 - f * 0.5))
				var c2 := Color(1.0, 0.8, 0.3, 0.0)
				for w in [[o + dp * rr, cc], [o + dq * rr, cc], [o + dq * (rr - g), c2], [o + dp * rr, cc], [o + dq * (rr - g), c2], [o + dp * (rr - g), c2]]:
					im.surface_set_color(w[1])
					im.surface_add_vertex(w[0])
	im.surface_end()
