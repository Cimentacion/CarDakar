class_name Carrera
extends Node3D
## Una carrera: desierto, ruta con curvas, clima, 100 coches, armas, choques, clasificación y 60 s de reloj.
## El avance de cada coche se mide desde SU sitio de salida, así que da igual la fila en la que empieces.

signal terminada
signal arma_evento(d: Dictionary)
signal arma_golpe(coche_id: int, efecto: String, extra: Vector3)
signal pide_disparo(d: Dictionary)

const Suspension := preload("res://scripts/Suspension.gd")
const Sombras := preload("res://scripts/Sombras.gd")
const Remolque := preload("res://scripts/Remolque.gd")
const EstelaLuz := preload("res://scripts/EstelaLuz.gd")
const Paracaidas := preload("res://scripts/Paracaidas.gd")
const Ambiente := preload("res://scripts/Ambiente.gd")
const Roturas := preload("res://scripts/Roturas.gd")
const Malla3 := preload("res://scripts/Malla.gd")
const Andante := preload("res://scripts/Andante.gd")
const GolfVista := preload("res://scripts/GolfVista.gd")
const RemolqueVivo := preload("res://scripts/RemolqueVivo.gd")
const Neon := preload("res://scripts/Neon.gd")
const Son := preload("res://scripts/Audio.gd")
const Poderes := preload("res://scripts/Poderes.gd")
const DURACION := 60.0
const N_COCHES := 100
var n_coches := 100           # 20 con gráficos bajos (el anfitrión manda en el online)
const COLUMNAS := 13
const HUECO_LADO := 8.2        # metros entre coches de una misma fila en la salida
const HUECO_FILA := 11.0       # y entre filas (van al tresbolillo)
const CELDA := 5.0             # rejilla de los choques

var terreno: Terreno
var clima: Clima
var armas: Armas
var poderes: Node3D
var coches: Array = []
var jugadores_coches: Array = []
var dispositivos: Array = []
var visuales: Array = []
var ia: Array = []
var grupos_ia := {}                 # firma visual -> {"mm": MultiMesh, "coches": [CocheSim], "info": {}}
var mm_ruedas: MultiMesh
var humo_pool: Array = []
var estado := "espera"
var demo := false
var tiempo := 0.0
var cuenta := 3.0
var rng := RandomNumberGenerator.new()
var _orden_t := 0.0
var clasificacion: Array = []
var _rejilla := {}
var tras_visual := Callable()          # lo que hay que hacer cuando ya está todo colocado (la cámara de dentro de la cabina)
var fisicos: Array = []          # los coches y, además, los camioncitos que van detrás en el trío
const Trio := preload("res://scripts/Trio.gd")
const Manga := preload("res://scripts/Manga.gd")
var _humo_t := 0.0
var rol := "local"
var progreso := 0.0             # 0..1 de la carga
var cancelada := false          # se ha salido mientras cargaba: preparar() lo deja
var mi_jugador := 0


## jugadores: [{"cfg", "nombre", "dispositivo", "remoto", "persistir"}]; rivales_lista: [{"nombre", "coche", "nervio"}]
func preparar(semilla: int, tipo_clima: int, jugadores: Array, es_demo: bool, rol_ := "local",
		rivales_lista: Array = [], mi := 0) -> void:
	demo = es_demo
	rol = rol_
	mi_jugador = mi
	if rivales_lista.is_empty():
		rivales_lista = Datos.rivales
	rng.seed = semilla
	semilla_carrera = semilla
	var angulo := rng.randf() * TAU
	terreno = Terreno.new()
	terreno.radio = 320.0 if Datos.graficos_bajos else Terreno.RADIO
	terreno.calidad_baja = Datos.graficos_bajos
	terreno.neon = tipo_clima == Clima.Tipo.NEON
	if tipo_clima == Clima.Tipo.TUMBA:
		terreno.tumba = Terreno.Tumba.new()
	elif tipo_clima == Clima.Tipo.MOMIA:
		terreno.tumba = Terreno.Momia.new()
	elif tipo_clima == Clima.Tipo.MAREA:
		n_coches = mini(n_coches, 40 + maxi(1, jugadores.size()))          # las calles son estrechas
		terreno.tumba = Terreno.Marea.new()
	elif tipo_clima == Clima.Tipo.RECTA:
		n_coches = mini(n_coches, 40 + maxi(1, jugadores.size()))          # los que caben en la cochera
		terreno.tumba = Terreno.Recta.new()
	elif tipo_clima == Clima.Tipo.MEDIANOCHE:
		n_coches = mini(n_coches, 29 + maxi(1, jugadores.size()))          # la calzada va de pretil a pretil
		terreno.tumba = Terreno.Medianoche.new()
	elif tipo_clima == Clima.Tipo.DAKAR:
		terreno.tumba = Terreno.Dakar.new()
		terreno.tumba.elige(semilla)
		n_coches = mini(n_coches, int(terreno.tumba.s["coches"]) - 1 + maxi(1, jugadores.size()))
	terreno.costa = tipo_clima in [Clima.Tipo.COSTA, Clima.Tipo.RUTA, Clima.Tipo.CIUDAD]
	Terreno.Costa.cual = {Clima.Tipo.RUTA: 1, Clima.Tipo.CIUDAD: 2}.get(tipo_clima, 0)
	add_child(terreno)
	await Datos.respira("nueva carrera")
	terreno.configurar(semilla, angulo)
	await Datos.respira("ruta")
	await terreno.construir()
	if cancelada:
		return
	progreso = 0.25
	await Datos.respira("terreno")
	ModeloCoche.Patas.suelo = terreno.altura
	clima = Clima.new()
	add_child(clima)
	clima.configurar(tipo_clima, semilla + 5, terreno, (jugadores.size() <= 2 or rol != "local") and not Datos.graficos_bajos)
	await Datos.respira("clima")
	# los faros brillan de noche y el polvo de los coches es de la arena de este mapa
	_noche_coches = {Clima.Tipo.NOCHE: 1.0, Clima.Tipo.TORMENTA: 0.6, Clima.Tipo.ARENA: 0.45, Clima.Tipo.TUMBA: 0.5, Clima.Tipo.MEDIANOCHE: 0.85}.get(clima.tipo, 0.0)
	_noche_puesta = _noche_coches
	_polvo_coches = (terreno.mapa.get("fesh", Color(0.62, 0.48, 0.32)) as Color).lerp(terreno.mapa.get("erg", Color(0.62, 0.48, 0.32)), 0.5)
	ModeloCoche.ambiente(_noche_coches, _polvo_coches)
	Torre.noche({Clima.Tipo.NOCHE: 1.0, Clima.Tipo.TORMENTA: 0.45}.get(clima.tipo, 0.0))
	Ciudad.noche({Clima.Tipo.NOCHE: 1.0, Clima.Tipo.TORMENTA: 0.5}.get(clima.tipo, 0.0))
	var arena: Color = (terreno.mapa.get("erg", Color(0.85, 0.69, 0.48)) as Color)
	var noche_k: float = {Clima.Tipo.NOCHE: 0.32, Clima.Tipo.TORMENTA: 0.6}.get(clima.tipo, 1.0)
	Efectos.color_polvo = arena.lerp(Color(0.95, 0.85, 0.68), 0.45) * Color(noche_k, noche_k, noche_k * 1.1)
	terreno.poner_nubes({Clima.Tipo.NOCHE: 0.4, Clima.Tipo.ARENA: 0.0, Clima.Tipo.TORMENTA: 0.0}.get(clima.tipo, 0.85))
	clima.remoto = rol == "cliente"
	armas = Armas.new()
	armas.carrera = self
	armas.autoridad = rol != "cliente"
	add_child(armas)
	poderes = Poderes.new()
	poderes.carrera = self
	add_child(poderes)
	armas.evento.connect(func(d): arma_evento.emit(d))
	armas.golpe.connect(func(id, ef, ex): arma_golpe.emit(id, ef, ex))

	await Datos.respira("armas")
	# parrilla ancha y al tresbolillo; los humanos delante en el centro. Igual en todos los aparatos.
	var huecos: Array = []
	for i in n_coches:
		huecos.append(i)
	var huecos_jug := [6, 7, 5, 8, 4, 9] if not terreno.costa and (terreno.tumba == null or terreno.tumba.es_dakar) else [2, 3, 1, 4, 0, 5]          # en la isla, en primera fila
	for h in huecos_jug.slice(0, jugadores.size()):
		huecos.erase(h)
	var rng_p := RandomNumberGenerator.new()
	rng_p.seed = semilla + 99
	for i in range(huecos.size() - 1, 0, -1):
		var j := rng_p.randi() % (i + 1)
		var tmp = huecos[i]
		huecos[i] = huecos[j]
		huecos[j] = tmp

	# en las carreras cortas salen rivales distintos cada vez (sorteados con la semilla, igual en todos los aparatos)
	var orden_riv: Array = []
	for k in rivales_lista.size():
		orden_riv.append(k)
	if n_coches < N_COCHES:
		var rng_r := RandomNumberGenerator.new()
		rng_r.seed = semilla + 4242
		for i2 in range(orden_riv.size() - 1, 0, -1):
			var j2 := rng_r.randi() % (i2 + 1)
			var tmp2 = orden_riv[i2]
			orden_riv[i2] = orden_riv[j2]
			orden_riv[j2] = tmp2
	# los que más corren salen más bien delante (con algo de suerte por medio): así no se comen a los lentos en los primeros metros
	var fuerza := {}
	for k in rivales_lista.size():
		var est: Dictionary = Datos.stats(rivales_lista[k]["coche"])
		fuerza[k] = float(est["hp"]) / maxf(1.0, float(est["masa_kg"])) * 1000.0
	var salen: Array = []
	for i in range(jugadores.size(), n_coches):
		salen.append(orden_riv[(i - jugadores.size()) % orden_riv.size()])
	var por_fuerza := range(salen.size())
	por_fuerza.sort_custom(func(a, b): return fuerza[salen[a]] > fuerza[salen[b]] if fuerza[salen[a]] != fuerza[salen[b]] else a < b)
	huecos.sort()
	var nota: Array = []          # [puesto por fuerza con suerte, cuál]
	for q in por_fuerza.size():
		nota.append([float(q) + rng_p.randf_range(-0.35, 0.35) * por_fuerza.size(), q])
	nota.sort_custom(func(a, b): return a[0] < b[0] if a[0] != b[0] else a[1] < b[1])
	var hueco_de := {}
	for q in nota.size():
		hueco_de[por_fuerza[nota[q][1]]] = huecos[q]
	for i in n_coches:
		await Datos.respira("coche")
		if cancelada:
			return
		var c := CocheSim.new()
		c.id = i
		var hueco: int
		if i < jugadores.size():
			var j: Dictionary = jugadores[i]
			c.es_jugador = true
			c.jugador = i
			c.color = Datos.COLORES[i]
			c.nombre = j["nombre"]
			c.configurar(j["cfg"])
			c.garrafas = (j["cfg"]["garrafas"] as Array).duplicate()
			c.fuente = j["cfg"] if j.get("persistir", false) else {}
			c.remoto = bool(j.get("remoto", false))
			hueco = huecos_jug[i]
			jugadores_coches.append(c)
			dispositivos.append(j.get("dispositivo", ""))
		else:
			var k: int = orden_riv[(i - jugadores.size()) % orden_riv.size()]
			var r: Dictionary = rivales_lista[k]
			c.rival = k
			c.configurar(r["coche"])
			c.garrafas = (r["coche"]["garrafas"] as Array).duplicate()
			c.fuente = r["coche"] if rol != "cliente" and not demo else {}
			c.nombre = r["nombre"]
			c.ia_nervio = float(r.get("nervio", 0.1))
			c.remoto = rol == "cliente"
			hueco = hueco_de[i - jugadores.size()]
			ia.append(c)
		var fila := hueco / COLUMNAS
		var col := hueco % COLUMNAS
		var av := -5.0 - fila * HUECO_FILA
		var la := (col - (COLUMNAS - 1) * 0.5) * HUECO_LADO + (HUECO_LADO * 0.5 if fila % 2 == 1 else 0.0)
		if terreno.neon or terreno.costa or terreno.tumba != null and not terreno.tumba.es_dakar:          # seis por fila, dentro de la pista
			fila = hueco / 6
			av = -6.0 - fila * 11.0
			la = (hueco % 6 - 2.5) * 4.9 + (1.2 if fila % 2 == 1 else -1.2)
		if not c.es_jugador:
			av += rng_p.randf_range(-1.2, 1.2)
			la += rng_p.randf_range(-0.8, 0.8)
			# cada uno tira por su lado del desierto en vez de meterse todos en el centro
			c.ia_carril = clampf(la * 1.05 + rng_p.randf_range(-14.0, 14.0), -58.0, 58.0)
			c.sale_t = 0.12 * fila + rng_p.randf_range(0.0, 0.35)
			if terreno.neon:
				c.sale_t = 0.05 * fila + rng_p.randf_range(0.0, 0.3)
				c.ia_carril = rng_p.randf_range(-0.8, 0.8)
			if terreno.costa or terreno.tumba != null:
				c.sale_t = 0.05 * fila + rng_p.randf_range(0.0, 0.3)
				c.ia_carril = clampf(la * 5.0 + rng_p.randf_range(-12.0, 12.0), -42.0, 42.0)
		c.pos = terreno.punto(av, la)
		c.yaw = terreno.ruta.rumbo(0.0) if terreno.tumba == null else terreno.tumba.rumbo_de(av)
		c.ia_yaw = c.yaw
		c.avance = av
		c.avance_salida = av
		c.lateral = la
		c.ruta_idx = 0
		c.normal_suelo = terreno.normal(c.pos.x, c.pos.z, c.pos.y)
		if terreno.neon:
			av += float(OS.get_environment("PYC_NEON_S"))   # TODO-TESTEO: salir más adelante
			c.pos = Vector3(la, 0.0, av)
			c.avance = av
			c.avance_salida = av
			c.ll_z = av
			c.ll_vuelta = int(floorf(av / Neon.L))
			c.normal_suelo = Vector3.UP
			c.para_neon()
		c._orientar()
		coches.append(c)
		_pon_trio(c)
	_junta_fisicos()

	var pt := OS.get_environment("PYC_TRAMO")   # TODO-TESTEO: "tipo[:metros antes][:lateral]" pone al jugador antes de ese tramo
	if pt != "":
		var partes := pt.split(":")
		for tr: Dictionary in terreno.tramos.lista:
			if int(tr["tipo"]) == int(partes[0]):
				var av: float = float(tr.get("ac", tr["a0"])) - (float(partes[1]) if partes.size() > 1 else 60.0)
				if partes.size() > 1 and not tr.has("ac"):
					av = float(tr["a0"]) + float(partes[1])
				var la := (float(tr["lp"]) if partes[2] == "p" else float(partes[2])) if partes.size() > 2 else 0.0
				for c: CocheSim in jugadores_coches:
					if c.trio != null:
						c.trio.rastro.clear()
					c.pos = terreno.punto(av, la)
					c.yaw = terreno.ruta.rumbo(av)
					c.ia_yaw = c.yaw
					c.avance = av
					c.ruta_idx = terreno.ruta.indice(av)
					c.normal_suelo = terreno.normal(c.pos.x, c.pos.z, c.pos.y)
					c._orientar()
				break
	_duracion = 90.0 if terreno.neon else (Terreno.Costa.duracion() if terreno.costa else DURACION + Torre.tiempo_extra(terreno.torre))
	if terreno.costa:          # dos minutos de carrera: gasta bastante menos, que aquí se viene a correr
		for c: CocheSim in coches:
			c.gasto_k = [0.32, 0.16, 0.28][Terreno.Costa.cual]
		_meta = Terreno.Costa.meta(terreno.ruta)
	if terreno.tumba != null:
		_duracion = 205.0 if terreno.tumba.es_marea else 125.0 if terreno.tumba.es_recta else 230.0 if terreno.tumba.es_autopista else 60.0 if terreno.tumba.es_momia else 300.0          # en la cúpula no manda el reloj: manda el techo
		_meta = terreno.tumba.meta()
		for c: CocheSim in coches:
			if not terreno.tumba.es_momia:
				c.para_tumba()
			elif terreno.tumba.es_autopista:
				c.gasto_k = 0.10
			elif terreno.tumba.es_marea:          # se corre a fondo todo el rato: que un depósito dé para llegar al faro
				c.gasto_k = 0.07
		terreno.tumba.empieza(self)
	if OS.get_environment("PYC_DURACION") != "":   # TODO-TESTEO: carreras más cortas
		_duracion = float(OS.get_environment("PYC_DURACION"))
	progreso = 0.35
	await _crear_multimesh()
	progreso = 0.85
	if cancelada:
		return
	_somb_real = clima.sol.shadow_enabled and not OS.has_feature("mobile") and OS.get_environment("PYC_MOVIL") == ""      # TODO-TESTEO
	_crear_sombras()
	for c: CocheSim in jugadores_coches:
		await Datos.respira("sombras o jugador")
		_crear_visual(c)
	for f in grupos_ia.keys():
		await Datos.respira("medidas")
		for c: CocheSim in grupos_ia[f]["coches"]:
			_medir(c, grupos_ia[f]["info"])
			_pon_estela(c)
	# el público con sus pancartas (con los motes de los pilotos; los humanos salen más)
	var nombres: Array = []
	for c: CocheSim in coches:
		var nom := c.nombre
		var i1 := nom.find("«")
		var i2 := nom.find("»")
		if i1 >= 0 and i2 > i1:
			nom = nom.substr(i1 + 1, i2 - i1 - 1)
		nombres.append(nom)
		if c.jugador >= 0:
			for _k in 6:
				nombres.append(nom)
	# (sin carteles ni público: Publico.gd queda en el proyecto por si se quiere volver a poner)
	await Datos.respira("nombres")
	if not terreno.neon and not terreno.costa and terreno.tumba == null:
		banderas = Banderas.new()
		add_child(banderas)
		banderas.construir(terreno, coches, clima)
	await Datos.respira("banderas")
	if not Datos.compatible:
		ambiente = Ambiente.new()
		add_child(ambiente)
		var n_cam := 0
		for c: CocheSim in jugadores_coches:
			if not c.remoto:
				n_cam += 1
		ambiente.solo_rayas = terreno.neon or terreno.costa or terreno.tumba != null
		ambiente.preparar(terreno, clima, maxi(1, n_cam), Datos.graficos_bajos or OS.has_feature("mobile") or OS.get_environment("PYC_MOVIL") != "")
	progreso = 0.93
	await Datos.respira("ambiente")
	for i in 14:
		var h := Efectos.humo(28)
		h.emitting = false
		add_child(h)
		humo_pool.append({"nodo": h, "coche": null})
	await Datos.respira("humo")
	# se estrenan ahora (bajo el suelo) para que el primer golpe no dé un tirón preparando el dibujo
	if not jugadores_coches.is_empty():
		var p0: Vector3 = (jugadores_coches[0] as CocheSim).pos + (jugadores_coches[0] as CocheSim).adelante() * 6.0 - Vector3(0, 4.0, 0)
		_saltar_trozos(p0, Vector3.ZERO, 2, Color.WHITE)
		_echar_chispas(p0)
		_crear_fuegos()
		_reventar(p0, Vector3.ZERO)
		var cj := MeshInstance3D.new()
		cj.mesh = Cajas.malla()
		cj.material_override = Cajas.material()
		add_child(cj)
		cj.position = p0
		get_tree().create_timer(3.0).timeout.connect(cj.queue_free)
		for e: Dictionary in _fuegos + _estelas:
			for q in [e.get("llamas"), e.get("humo"), e.get("p")]:
				if q != null:
					(q as GPUParticles3D).global_position = p0
					(q as GPUParticles3D).emitting = true
	await Datos.respira("efectos")
	if demo:
		estado = "corriendo"
	if terreno.neon:
		_luces_neon()
		_junta_fisicos()
		for c: CocheSim in fisicos:
			c.ll_ok = true
			c.ll = [c.pos, c.vel, c.base, c.yaw, c.normal_suelo]
			if c.es_jugador:
				_pon_estela(c)
		_a_mundo()
	# el suelo de la salida lo está calculando otro núcleo desde el principio: casi siempre ya está
	while not cancelada and not terreno.listo_en(Vector3.ZERO, 190.0):
		terreno.actualizar([Vector3.ZERO], 4)
		await get_tree().process_frame


# ------------------------------------------------------------------ circuito de neón

## Lo que les ha hecho a los camioncitos cada tanda de choques (k = cuánto cuenta: un empujón de otro coche, menos que un muro)
func _mide_trios(k: float) -> void:
	for c: CocheSim in jugadores_coches:
		if c.trio != null and not c.remoto:
			c.trio.mide(c, k)


## Los otros dos camioncitos (también cuando alguien cambia de coche en el taller mientras espera)
func _pon_trio(c: CocheSim) -> void:
	if c.es_jugador and Trio.es(c):
		c.trio = Trio.new()
		c.trio.empezar(self, c)


## Los coches y los que van con ellos
func _junta_fisicos() -> void:
	fisicos = coches
	for c: CocheSim in jugadores_coches:
		if c.trio != null:
			if fisicos == coches:
				fisicos = coches.duplicate()
			fisicos.append_array(c.trio.escoltas())


## Antes de cada paso de física: todos a su sitio en llano
func _a_plano() -> void:
	terreno.plano = true
	_junta_fisicos()
	for c: CocheSim in fisicos:
		var l: Array = c.ll
		c.pos = l[0]
		c.vel = l[1]
		c.base = l[2]
		c.yaw = l[3]
		c.normal_suelo = l[4]
		c.via = -1
	armas.a_plano()


## Y al acabar, doblados sobre la pista: desde aquí hasta el paso siguiente todo se dibuja en el mundo de verdad
func _a_mundo() -> void:
	_junta_fisicos()
	for c: CocheSim in fisicos:
		var l: Array = c.ll
		var movido: bool = c.ll_m[0] == Vector3.INF or l[0] != c.pos or l[2] != c.base or c.vel != l[1]
		l[0] = c.pos
		l[1] = c.vel
		l[2] = c.base
		l[3] = c.yaw
		l[4] = c.normal_suelo
		c.via_p = Vector3(c.pos.x, c.pos.y - Neon.alto(c.pos.z), 0)
		c.via_s = 0.0
		var w: Array = c.ll_m
		if movido:
			var m := Neon.marco(c.pos.z, c.pos.x)
			w[0] = m.origin + m.basis.y * c.pos.y
			w[1] = m.basis * c.vel
			w[2] = m.basis * c.base
			var z: Vector3 = (w[2] as Basis).z
			if absf(z.y) < 0.9:
				w[3] = atan2(z.x, z.z)
			w[4] = m.basis * c.normal_suelo
		c.pos = w[0]
		c.vel = w[1]
		c.base = w[2]
		c.yaw = w[3]
		c.normal_suelo = w[4]
		c.via = 99
	armas.a_mundo()
	terreno.plano = false


## Lo que llega por la red (o de un temporizador) entre paso y paso
func en_llano(f: Callable) -> void:
	if terreno == null or not terreno.neon or terreno.plano:
		f.call()
		return
	_a_plano()
	f.call()
	_a_mundo()


## Un punto de la física, donde se ve
func M(p: Vector3) -> Vector3:
	return Neon.mundo(p) if terreno.neon and terreno.plano else p


func M_dir(p: Vector3, d: Vector3) -> Vector3:
	return Neon.marco(p.z, p.x).basis * d if terreno.neon and terreno.plano else d


## Lo que hace la pista con cada coche: peralte, barreras, flechas, recarga y cuestas
func _pista_neon(c: CocheSim, dt: float) -> void:
	c.volcado_t = 0.0
	var s := c.pos.z
	var i := int(fposmod(s, Neon.L)) % Neon.P.size()
	var v := c.vel.z
	var k := Neon.K[i]
	var w := Neon.W[i]
	# las curvas echan hacia fuera; las cuestas empujan o tiran
	c.vel.x -= clampf(Neon.cur[i] * v * v * 0.075, -16.0, 16.0) * dt
	c.vel.z -= 9.8 * Neon.T[i].y * 0.7 * dt
	if not c.en_suelo:
		c.vel.y -= 24.0 * dt
		c.giro_aire = Vector3.ZERO
		c.base = c.base.orthonormalized().slerp(Basis(Vector3.UP, c.yaw), minf(1.0, 5.0 * dt))
	# siempre mirando hacia delante
	c.yaw = wrapf(c.yaw, -PI, PI)
	if absf(c.yaw) > 0.62 and c.rebobina_t <= 0.0:
		var y := move_toward(c.yaw, signf(c.yaw) * 0.6, 4.0 * dt)
		var gi := Basis(Vector3.UP, y - c.yaw)
		c.yaw = y
		c.base = gi * c.base
		c.vel = gi * c.vel
	# la pista arrastra un poco: sin gasolina o recién golpeado nadie se queda tirado
	c.fuga = 0.0
	if c.pinchado:          # aquí se flota: las ruedas se van hinchando solas
		for r in 4:
			c.ruedas_dano[r] = maxf(0.0, float(c.ruedas_dano[r]) - 0.3 * dt)
		c.pinchado = c.planas() > 0
	if estado == "corriendo" and c.freno < 0.3 and c.vel.z < 42.0 and c.hielo_t <= 0.0 and c.rezo_t <= 0.0 and c.parado_t <= 0.0 and c.rebobina_t <= 0.0 and tiempo > 1.0:
		c.vel.z = move_toward(c.vel.z, 42.0, 16.0 * dt)
	c.ll_toca = maxf(0.0, c.ll_toca - dt)
	c.ll_pad = maxf(0.0, c.ll_pad - dt)
	c.ll_recarga = maxf(0.0, c.ll_recarga - dt)
	if k * w > 2.95:
		# dentro del tubo se da la vuelta entera
		var pi_r := PI / k
		if absf(c.pos.x) > pi_r:
			c.pos.x -= signf(c.pos.x) * 2.0 * pi_r
	else:
		var lim := w - c.radio_c * 0.92 - 0.1
		if absf(c.pos.x) > lim:
			var sg := signf(c.pos.x)
			c.pos.x = sg * (lim if absf(c.pos.x) - lim < 3.0 else absf(c.pos.x) - minf(absf(c.pos.x) - lim, 60.0 * dt))
			if c.vel.x * sg > 0.0:
				var fuerte := absf(c.vel.x)
				c.vel.x *= -0.32
				c.vel.z *= 1.0 - minf(0.05, fuerte * 0.004)
				c.yaw *= 0.4
				c.yaw_rate *= 0.3
				if c.ll_toca <= 0.0 and fuerte > 1.5:
					c.ll_toca = 0.16
					if c.es_jugador:
						c.golpe = maxf(c.golpe, clampf(fuerte * 0.04, 0.12, 0.6))
						c.suena("barrera", clampf(fuerte / 14.0, 0.25, 0.8))
					if _cerca_camara(c.pos, 90.0):
						_echar_chispas(c.pos + Vector3(sg * c.radio_c, 0.7, 0.0))
	# flechas de impulso
	var z1 := fposmod(c.pos.z, Neon.L)
	var av := c.pos.z - c.ll_z
	c.ll_z = c.pos.z
	if c.en_suelo and av > 0.0 and av < 60.0:
		for q: PackedFloat32Array in _pads.get(int(z1 / 60.0), []):
			if z1 >= q[0] - q[3] * 0.5 and z1 - av <= q[0] + q[3] * 0.5 and absf(wrapf(c.pos.x - q[1], -72.0, 72.0)) < q[2] + c.radio_c * 0.6 and c.ll_pad < 0.9:
				c.ll_pad = 1.3
				if _test_traza and c.es_jugador:   # TODO-TESTEO
					printerr("FLECHA t=%.1f s=%.0f v=%.0f" % [tiempo, z1, c.vel.z])
				c.vel.z = maxf(c.vel.z, minf(c.vel.z + 34.0, float(c.st["top_caja"]) * 1.5))
				if c.es_jugador:
					c.golpe = maxf(c.golpe, 0.16)
					c.suena("turbo", 0.8)
		# banda de recarga: gasolina, ruedas y motor
		for q: PackedFloat32Array in Neon.recargas:
			if z1 > q[0] and z1 < q[0] + q[3] and absf(c.pos.x - q[1]) < q[2] + 0.5:
				c.ll_recarga = 0.2
				c.combustible = minf(maxf(c.combustible, float(c.st["deposito"])), c.combustible + float(c.st["deposito"]) * 0.45 * dt)
				c.temp = maxf(0.3, c.temp - 0.5 * dt)
				c.desgaste = maxf(0.0, c.desgaste - 0.3 * dt)
				for r in 4:
					c.ruedas_dano[r] = maxf(0.0, float(c.ruedas_dano[r]) - 0.5 * dt)
				c.pinchado = c.planas() > 0
				if c.combustible > 0.5 and not c.motor_on:
					c.motor_on = true
				if c.es_jugador and c.aviso_t <= 0.1:
					c.avisar("RECARGANDO", 0.5)
	# vueltas
	var vu := int(floorf(c.pos.z / Neon.L))
	if vu > c.ll_vuelta:
		c.ll_vuelta = vu
		if c.es_jugador and vu > 0:
			var tv := tiempo - c.ll_t0
			c.ll_t0 = tiempo
			c.ll_mejor = tv if c.ll_mejor <= 0.0 else minf(c.ll_mejor, tv)
			c.avisar("VUELTA %d   %d:%05.2f" % [vu + 1, int(tv) / 60, fmod(tv, 60.0)], 2.2)


var _pads := {}
var _halos: MultiMesh
var _halos_mi: MultiMeshInstance3D

## Un resplandor de neón bajo cada coche (flotan sobre la pista) y las flechas repartidas por tramos
func _luces_neon() -> void:
	for q: PackedFloat32Array in Neon.pads:
		for d in [-0.5, 0.5]:
			var b := int(fposmod(q[0] + q[3] * float(d), Neon.L) / 60.0)
			if not _pads.has(b):
				_pads[b] = []
			if not _pads[b].has(q):
				_pads[b].append(q)
			if not _pads.has(b + 1):
				_pads[b + 1] = []
			if not _pads[b + 1].has(q):
				_pads[b + 1].append(q)
	_halos = MultiMesh.new()
	_halos.transform_format = MultiMesh.TRANSFORM_3D
	_halos.use_colors = true
	var pl := PlaneMesh.new()
	pl.size = Vector2(2, 2)
	_halos.mesh = pl
	_halos.instance_count = coches.size()
	_halos_mi = MultiMeshInstance3D.new()
	_halos_mi.multimesh = _halos
	_halos_mi.material_override = Neon.halo()
	_halos_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_halos_mi.custom_aabb = AABB(Vector3(-20000, -2000, -20000), Vector3(40000, 5000, 40000))
	add_child(_halos_mi)


func _pinta_halos() -> void:
	var n := 0
	for c: CocheSim in coches:
		var d := INF
		for f: Vector3 in _focos_cam:
			d = minf(d, c.pos.distance_squared_to(f))
		if d > 90000.0:
			continue
		var h := maxf(0.0, c.via_p.y)
		var o := c.pos - c.normal_suelo * (h - 0.07) + c.vel * (0.0 if c.es_jugador else c.dt_acum)
		var e := clampf(1.0 - h / 14.0, 0.15, 1.0)
		var b := c.base.orthonormalized()
		_halos.set_instance_transform(n, Transform3D(Basis(b.x * (c.radio_c * 1.55), b.y, b.z * (c.semi + c.radio_c * 1.55)), o))
		var co: Color = c.color if c.es_jugador else Color.from_hsv(fmod(c.id * 0.137, 1.0), 0.75, 1.0)
		if c.ll_pad > 0.0:
			co = co.lerp(Color(1.0, 0.65, 0.2), minf(1.0, c.ll_pad))
		elif c.ll_recarga > 0.0:
			co = Color(0.3, 1.0, 0.6)
		_halos.set_instance_color(n, co * (0.75 * e + (0.9 if c.ll_pad > 0.0 else 0.0)))
		n += 1
	_halos.visible_instance_count = n


## Los rivales en la pista: buscan flechas, cada uno por su carril, y se apartan de quien llevan delante
func _ia_neon(c: CocheSim, dt: float) -> void:
	c.ia_t -= dt
	var v := maxf(10.0, c.vel.z)
	if c.ia_t <= 0.0:
		c.ia_t = rng.randf_range(0.25, 0.4)
		var i := int(fposmod(c.pos.z + v * 0.5, Neon.L)) % Neon.P.size()
		var w := minf(Neon.W[i], 40.0) - c.radio_c - 0.6
		c.ia_x = clampf(c.ia_carril, -1.0, 1.0) * w
		if rng.randf() < 0.05:
			c.ia_carril = rng.randf_range(-0.85, 0.85)
		# ¿hay una flecha a tiro?
		var z1 := fposmod(c.pos.z, Neon.L)
		var mejor := 13.0 + 6.0 * sin(c.id * 1.7)
		for b in 3:
			for q: PackedFloat32Array in _pads.get(int(z1 / 60.0) + 1 + b, []):
				if q[0] > z1 + v * 0.25 and absf(q[1] - c.pos.x) < mejor and absf(q[1]) < 40.0:
					mejor = absf(q[1] - c.pos.x)
					c.ia_x = q[1]
		# adelantar: si lleva a alguien delante y más lento, se va al lado con más sitio
		var lado := 0.0
		for o: CocheSim in _delante(c, clampf(v * 0.45, 12.0, 60.0)):
			lado += signf(c.pos.x - o.pos.x + 0.01 * (c.id % 7 - 3)) * 3.4
		c.ia_x = clampf(c.ia_x + clampf(lado, -7.0, 7.0), -w, w)
	var dq := atan2(c.ia_x - c.pos.x, 14.0 + v * 0.42) - c.yaw
	c.giro = clampf(-dq * 3.5, -1.0, 1.0)
	c.gas = 1.0
	c.freno = 0.0
	if not c.motor_on and c.combustible > 0.1:
		c.pide_motor = true
	c.repostar = not c.motor_on and not c.garrafas.is_empty()


## Los que lleva delante a menos de d metros y en su camino
func _delante(c: CocheSim, d: float) -> Array:
	var r: Array = []
	var cx := int(floor(c.pos.x / CELDA))
	var cz := int(floor(c.pos.z / CELDA))
	for k in range(1, int(d / CELDA) + 1):
		for x in [-1, 0, 1]:
			var l = _rejilla.get(Vector2i(cx + int(x), cz + k))
			if l != null:
				for o: CocheSim in l:
					if o != c and o.vel.z < c.vel.z + 2.0 and absf(o.pos.x - c.pos.x) < o.radio_c + c.radio_c + 0.8 and not r.has(o):
						r.append(o)
		if r.size() > 1:
			break
	return r


var _dicho_torre := false
var _estela_luz: EstelaLuz = null
var _paracas: Array = []
var _quiere_polvo: Array = []
var _polvos: Array = []           # [emisor, coche]


## Los rivales rápidos de cerca también levantan polvo (6 nubes para los que más se notan; 3 en el móvil flojo)
func _repartir_polvo() -> void:
	if _polvos.is_empty():
		for k in (3 if Datos.graficos_bajos else 6):
			var p := Efectos.polvo_rival()
			p.emitting = false
			add_child(p)
			_polvos.append([p, null])
	var quien := {}
	if not _quiere_polvo.is_empty():
		_quiere_polvo.sort_custom(func(a, b): return a[0] < b[0])
		for k in mini(_polvos.size(), _quiere_polvo.size()):
			quien[_quiere_polvo[k][1]] = _quiere_polvo[k]
	for e: Array in _polvos:
		if e[1] != null and not quien.has(e[1]):
			e[1] = null
			(e[0] as GPUParticles3D).emitting = false
		elif e[1] != null:
			_pon_polvo(e[0], quien[e[1]])
			quien.erase(e[1])
	for q in quien.values():
		for e: Array in _polvos:
			if e[1] == null:
				e[1] = q[1]
				_pon_polvo(e[0], q)
				break
	_quiere_polvo.clear()


func _pon_polvo(p: GPUParticles3D, q: Array) -> void:
	var c: CocheSim = q[1]
	p.global_position = (q[2] as Transform3D) * Vector3(0, 0.25, -float(q[3]))
	p.emitting = true
	p.amount_ratio = clampf(0.25 + c.en_arena * 0.5 + c.vf / 50.0, 0.25, 1.0)
var ambiente: Ambiente = null
var semilla_carrera := 0
const Cajas := preload("res://scripts/Cajas.gd")
var cajas: Node3D = null       # las cajas de poderes de los jugadores de este aparato
var capas_vista := {}          # CocheSim → capa de su cámara (la pone Main)


## Al salir: ya se sabe qué poderes lleva puestos cada uno
func montar_cajas() -> void:
	if cajas != null:
		cajas.queue_free()
	cajas = Cajas.new()
	add_child(cajas)
	cajas.montar(self, jugadores_coches)


func _pon_estela(c: CocheSim) -> void:
	if not bool(c.st.get("estela", false)) and not terreno.neon or terreno.neon and not c.es_jugador:
		if _estela_luz != null:
			_estela_luz.quita(c)
		return
	if _estela_luz == null:
		_estela_luz = EstelaLuz.new()
		add_child(_estela_luz)
	_estela_luz.quita(c)
	_estela_luz.pon(c)


## Lo ha soltado antes de tiempo
func soltar_paracaidas(c: CocheSim) -> void:
	for p in _paracas:
		if p.coche == c:
			p.soltar()


## La bruja le da un escobazo a quien está en `p`
func ver_escobazo(c: CocheSim, p: Vector3) -> void:
	if not c.es_jugador or c.jugador >= visuales.size() or visuales[c.jugador] == null:
		return
	var v: Dictionary = visuales[c.jugador]
	if v.has("vida"):
		v["vida"].dar_escobazo(signf((p - c.pos).dot(c.izquierda())) * -1.0)


## Chispazo azul al saltar en el tiempo
## El Cernícalo revienta: tres pepinazos, las alas y la cabeza volando cada una por su lado, y de la bola de fuego sale Paco en su moto
func revienta_pajaro(c: CocheSim) -> void:
	if str(c.cfg.get("carroceria", "")) != "cernicalo":
		return
	var alto := 3.0 + c.elev
	for k in 4:
		armas.boom_visual(-1, c.pos + Vector3(randf_range(-2.2, 2.2), alto + randf_range(-1.5, 3.0), randf_range(-1.5, 1.5)), k < 3)
	var v = visuales[c.jugador] if c.es_jugador and c.jugador < visuales.size() else null
	if v != null and (v as Dictionary).has("vida") and v["vida"] != null:
		for n: String in v["vida"].p:
			var o := v["vida"].p[n] as MeshInstance3D
			if o == null or o.mesh == null:
				continue
			_trozo_pajaro(o)
	c.sale_mecanico()
	_crear_visual(c)
	_echar_chispas(c.pos + Vector3(0, alto, 0))


## Un camioncito menos: bola de fuego, y la cabina, la caja, las ruedas y lo que llevaba, cada cosa por su lado
func revienta_furgo(c: CocheSim, k: int, tr: Transform3D, vel: Vector3) -> void:
	var p := tr.origin + Vector3(0, 1.1, 0)
	armas.boom_visual(-1, p, true)
	armas.boom_visual(-1, p + Vector3(randf_range(-1.4, 1.4), 0.7, randf_range(-1.4, 1.4)), false)
	_reventar(tr.origin + Vector3(0, 0.8, 0), Vector3(vel.x * 0.3, 0.0, vel.z * 0.3))
	_echar_chispas(p)
	var v = visuales[c.jugador] if c.jugador >= 0 and c.jugador < visuales.size() else null
	if v == null or not (v as Dictionary).has("vida") or v["vida"] == null or v["vida"].extra == null:
		return
	for q: Array in v["vida"].extra.trozos(k):
		_trozo_furgo(q[0], q[1], Transform3D(M_dir_base(tr) * (q[2] as Transform3D).basis, M(tr * (q[2] as Transform3D).origin)), M_dir(tr.origin, Vector3(vel.x, maxf(0.0, vel.y * 0.3), vel.z)))


## Los ojos del que conduce el camioncito
func ojo_trio(c: CocheSim) -> Transform3D:
	var v = visuales[c.jugador] if c.jugador < visuales.size() else null
	if v == null or not (v as Dictionary).has("vida") or v["vida"] == null or v["vida"].extra == null:
		return Transform3D()
	return v["vida"].extra.ojo(c.trio.mando)


func M_dir_base(tr: Transform3D) -> Basis:
	return Neon.marco(tr.origin.z, tr.origin.x).basis * tr.basis if terreno.neon and terreno.plano else tr.basis


## Un cacho por los aires: bota en el suelo un par de veces, se queda tirado y al rato desaparece
func _trozo_furgo(malla: Mesh, mat: Material, t0: Transform3D, vel: Vector3) -> void:
	var m := MeshInstance3D.new()
	m.mesh = malla
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	m.global_transform = t0
	var e := {"p": t0.origin, "v": vel * randf_range(0.5, 0.95) + Vector3(randf_range(-6, 6), randf_range(7.0, 15.0), randf_range(-6, 6)), "b": t0.basis.orthonormalized(), "k": t0.basis.get_scale(),
		"w": Vector3(randf_range(-1, 1), randf_range(-0.6, 0.6), randf_range(-1, 1)).normalized() * randf_range(4.0, 10.0), "t": 0.0}
	var r := malla.get_aabb().size.length() * 0.22
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void:
		var h: float = t - e["t"]
		e["t"] = t
		e["v"].y -= 21.0 * h
		e["p"] += e["v"] * h
		if not terreno.neon:
			var y: float = terreno.altura(e["p"].x, e["p"].z, e["p"].y) + r
			if e["p"].y < y and e["v"].y < 0.0:
				e["p"].y = y
				e["v"] = Vector3(e["v"].x * 0.62, -e["v"].y * 0.38 if e["v"].y < -3.0 else 0.0, e["v"].z * 0.62)
				e["w"] *= 0.55
		var g: Vector3 = e["w"]
		if g.length() > 0.05:
			e["b"] = (Basis(g.normalized(), g.length() * h) * (e["b"] as Basis)).orthonormalized()
		m.global_transform = Transform3D((e["b"] as Basis).scaled_local((e["k"] as Vector3) * (1.0 - smoothstep(4.2, 5.0, t) * 0.98)), e["p"]), 0.0, 5.0, 5.0)
	tw.tween_callback(m.queue_free)


func _trozo_pajaro(o: MeshInstance3D) -> void:
	var m := MeshInstance3D.new()
	m.mesh = o.mesh
	m.material_override = o.material_override
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	var t0 := o.global_transform
	m.global_transform = t0
	var fuera := (t0.origin - (o.get_parent() as Node3D).global_position)
	fuera.y = 0.0
	var vel := fuera.normalized() * randf_range(5.0, 13.0) + Vector3(randf_range(-3, 3), randf_range(8.0, 17.0), randf_range(-3, 3))
	var eje := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized()
	var gira := randf_range(3.0, 8.0)
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void:
		m.global_transform = Transform3D(Basis(eje, gira * t) * t0.basis.scaled(Vector3.ONE * (1.0 - smoothstep(2.2, 3.0, t) * 0.98)), t0.origin + vel * t + Vector3(0, -9.0 * t * t, 0)), 0.0, 3.0, 3.0)
	tw.tween_callback(m.queue_free)


func ver_rebobina(c: CocheSim) -> void:
	_echar_chispas(c.pos + Vector3(0, 0.8, 0))
	armas.boom_visual(-1, c.pos + Vector3(0, 0.6, 0), false)


## La bruja pega a todo el que se arrima, a ella o a los vagones. Lo mira quien conduce el tren
func _escobas(dt: float) -> void:
	for c: CocheSim in jugadores_coches:
		if c.remoto or not bool(c.st.get("escoba", false)) or c.volcado_t > 0.0:
			continue
		_escoba_t[c.id] = float(_escoba_t.get(c.id, 0.0)) - dt
		if float(_escoba_t[c.id]) > 0.0:
			continue
		var mejor: CocheSim = null
		var dm := 42.0
		for o: CocheSim in coches:
			if o == c or o.volcado_t > 0.0 or absf(o.pos.y - c.pos.y) > 3.5:
				continue
			var d := o.pos - c.pos - c.base.z * clampf((o.pos - c.pos).dot(c.base.z), -4.0, 1.5)
			d.y = 0.0
			var q := d.length_squared()
			if q < dm:
				dm = q
				mejor = o
		if mejor == null:
			_escoba_t[c.id] = 0.12
			continue
		_escoba_t[c.id] = 0.95
		var lado := signf((mejor.pos - c.pos).dot(c.izquierda()))
		var de := {"tipo": "escobazo", "pos": mejor.pos, "vel": c.izquierda() * lado * 7.5, "dueno": c.id, "obj": mejor.id}
		c._son(520.0, 0.05, 0.0)
		if armas.autoridad:
			armas.crear(de)
		else:
			pide_disparo.emit(de)


var _escoba_t := {}


## Lo abre el que lo lleva; a los demás les llega por la red como un disparo más
func abrir_paracaidas(c: CocheSim) -> void:
	for p in _paracas:
		if p.coche == c and not p.suelto:
			return
	if not c.es_jugador and not _cerca_camara(c.pos, 130.0):
		return
	var n := Paracaidas.new()
	add_child(n)
	n.abrir(c, maxi(1, int(c.st.get("para", 1))))
	n.global_position = c.pos
	_paracas.append(n)


## Lo que ha hecho este coche y tienen que ver los demás
## A quién van los misiles: los ocho más cercanos (mejor los de delante)
func _para_misiles(c: CocheSim) -> Array:
	var f := c.adelante()
	var l: Array = []
	for o: CocheSim in coches:
		if o == c or o.volcado_t > 0.0 or o.parado_t > 0.0 or o.fantasma_t > 0.0:
			continue
		var d := o.pos - c.pos
		var dist := d.length()
		if dist < 340.0 and dist > 6.0:
			l.append([dist * (1.0 if f.dot(d / dist) > 0.1 else 2.6), o.id])
	l.sort_custom(func(a, b): return a[0] < b[0])
	return l.slice(0, 8).map(func(q): return q[1])


func sale_misil(id: int, k: int) -> void:
	var c: CocheSim = coches[id]
	if c.es_jugador and c.jugador < visuales.size() and visuales[c.jugador] != null and visuales[c.jugador].has("misiles"):
		visuales[c.jugador]["misiles"].dispara(k)


## Los de las metralletas: cada banda tira a quien tenga al lado. El dibujo se lo calcula cada aparato; las balas, quien manda
const ALCANCE_MAFIA := 30.0
var _mafia_mira := 0.0
var gentes: RefCounted = load("res://scripts/Gentes.gd").new()          # el papa que mira y los mapaches que roban
var _mafia_im: MeshInstance3D
func _mafiosos(dt: float) -> void:
	var hay := false
	_mafia_mira -= dt
	var busca := _mafia_mira <= 0.0
	if busca:
		_mafia_mira = 0.12
	for c: CocheSim in jugadores_coches:
		if not bool(c.st.get("mafia", false)):
			continue
		hay = true
		for k in 4:
			c.mafia_t[k] = float(c.mafia_t[k]) + dt
		if c.volcado_t > 0.0 or estado != "corriendo":
			c.mafia = [null, null]
			continue
		if busca:
			var frente := bool(c.st.get("mafia_frente", false))
			var lat := c.izquierda() if not frente else c.adelante()
			for l in 2:
				var sg := 1.0 if l == 0 or frente else -1.0
				var mejor: CocheSim = null
				var dm := ALCANCE_MAFIA if not frente else 48.0
				for o: CocheSim in coches:
					if o == c or o.volcado_t > 0.0 or o.fantasma_t > 0.0 or o.combustible <= 0.0:
						continue
					var d := o.pos - c.pos
					var dist := d.length()
					if dist < dm and dist > 1.0 and absf(d.y) < 6.0 and lat.dot(d / dist) * sg > (0.7 if not frente else 0.94):
						dm = dist
						mejor = o
				c.mafia[l] = mejor
		for l in 2:
			var o: CocheSim = c.mafia[l]
			if o == null:
				continue
			for k in [l, l + 2]:
				if float(c.mafia_t[k]) >= 0.18 + 0.02 * k:
					c.mafia_t[k] = 0.0
					c.mafia_n[l] = int(c.mafia_n[l]) + 1
					if not c.remoto or _cerca_camara(c.pos, 80.0):
						Son.en("metralla", M(c.pos), 0.5, 1.0, 90.0)
					_bala_visual(c, k, o)
			if int(c.mafia_n[l]) >= 5:
				if armas.autoridad:
					armas._aplicar(o, "balas", Vector3(int(c.mafia_n[l]), 0, 0), c.id)
				c.mafia_n[l] = 0
	if hay:
		_pinta_balas(dt)


var _balas: Array = []          # [de, a, t]
func _bala_visual(c: CocheSim, k: int, o: CocheSim) -> void:
	var de := Vector3.ZERO
	if str(c.st["carroceria"]) == "mafiosos":
		var s: Vector3 = ModeloCoche.Bichos.Dos.Mafia.SITIOS[k]
		de = M(c.transformacion() * (s + Vector3(signf(s.x) * 1.15, 0.2, 0.0)))
	else:
		de = M(c.transformacion() * (ModeloCoche.Bichos.Dos.Marcha.bocas(str(c.st["carroceria"]))[k] as Vector3))
	var a := M(o.pos + Vector3(randf_range(-0.8, 0.8), 0.8 + randf_range(-0.4, 0.5) + o.elev, randf_range(-1.2, 1.2)))
	_balas.append([de, a, 0.0])
	if randf() < 0.35:
		_echar_chispas(a if not terreno.neon else o.pos + Vector3(0, 0.9, 0))


func _pinta_balas(dt: float) -> void:
	if _mafia_im == null:
		_mafia_im = MeshInstance3D.new()
		_mafia_im.mesh = ImmediateMesh.new()
		_mafia_im.material_override = Armas.Locas._brillo()
		_mafia_im.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_mafia_im.top_level = true
		_mafia_im.custom_aabb = AABB(Vector3(-20000, -2000, -20000), Vector3(40000, 5000, 40000))
		add_child(_mafia_im)
	var im: ImmediateMesh = _mafia_im.mesh
	im.clear_surfaces()
	for i in range(_balas.size() - 1, -1, -1):
		_balas[i][2] = float(_balas[i][2]) + dt
		if float(_balas[i][2]) > 0.09:
			_balas.remove_at(i)
	if _balas.is_empty():
		return
	var cam: Vector3 = _focos_cam[0] if not _focos_cam.is_empty() else Vector3.ZERO
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for b: Array in _balas:
		var u := clampf(float(b[2]) / 0.09, 0.0, 1.0)
		var p0: Vector3 = (b[0] as Vector3).lerp(b[1], maxf(0.0, u * 1.2 - 0.35))
		var p1: Vector3 = (b[0] as Vector3).lerp(b[1], minf(1.0, u * 1.2 + 0.1))
		var x := (p1 - p0).cross((p0 + p1) * 0.5 - cam).normalized() * 0.045
		for q in [p0 - x, p0 + x, p1 + x, p0 - x, p1 + x, p1 - x]:
			im.surface_set_color(Color(1.0, 0.85, 0.35, 0.95))
			im.surface_add_vertex(q)
	im.surface_end()


## Los golfistas: el carrito va tan lanzado que a quien pilla lo manda por los aires
func _golfistas(dt: float) -> void:
	for c: CocheSim in jugadores_coches:
		if c.golf == null:
			continue
		if c.remoto:
			c.golf.paso_remoto(c, dt)
		if c.golf.puf:
			c.golf.puf = false
			Armas.Locas.reventar(self, "te", c.pos + Vector3(0, 1.2, 0))
			Armas.Locas.reventar(self, "vaca", c.pos + Vector3(0, 0.4, 0))
		if armas.autoridad and c.golf.fase in ["apunta", "golpe", "vuelo"] and corriendo_ya():
			# de pie es como un bolardo: el que se le echa encima sale rebotado
			for o: CocheSim in coches:
				if o == c or o.volcado_t > 0.0 or o.elev > 2.5 or absf(o.pos.y - c.pos.y) > 2.0 or o.atraviesa():
					continue
				var q := Vector2(o.pos.x - c.pos.x, o.pos.z - c.pos.z)
				if q.length_squared() > 160.0:
					continue
				var ej := Vector2(o.base.z.x, o.base.z.z)
				var cerca := q - ej * clampf(q.dot(ej), -o.semi, o.semi)
				var d2 := cerca.length()
				var junto := o.radio_c + 0.75
				if d2 >= junto:
					continue
				var n := cerca / d2 if d2 > 0.05 else Vector2(c.adelante().z, -c.adelante().x)
				var ve := -Vector2(o.vel.x, o.vel.z).dot(n)
				if ve > 7.0 and o.en_suelo:
					armas._aplicar(o, "abuelo", Vector3(n.x, 0, n.y) * clampf(ve * 0.5, 4.0, 11.0), c.id)
					c._son(90.0, 0.1, 0.0)
				elif not (o.remoto and o.es_jugador):
					o.pos += Vector3(n.x, 0, n.y) * (junto - d2)
					o.vel += Vector3(n.x, 0, n.y) * maxf(0.0, ve + 1.0)
		if armas.autoridad and c.golf.fase == "carro":
			var v := Vector2(c.vel.x, c.vel.z)
			if v.length() < 25.0:
				continue
			var d := v.normalized()
			for o: CocheSim in coches:
				if o == c or o.volcado_t > 0.0 or not o.en_suelo or o.elev > 2.5:
					continue
				var q := Vector2(c.pos.x - o.pos.x, c.pos.z - o.pos.z)
				var al := q.dot(d)          # lo que ha recorrido en este paso, y un poco más
				if al > -2.0 and al < v.length() * dt + 2.5 and absf(q.cross(d)) < o.radio_c + 1.3:
					armas._aplicar(o, "carrito", Vector3(d.x, 0, d.y) * 9.0 + Vector3(d.y, 0, -d.x) * (4.0 if q.cross(d) > 0.0 else -4.0), c.id)


func _avisos_de(c: CocheSim) -> Array:
	var l: Array = []
	if c.para_fin_ev:
		c.para_fin_ev = false
		l.append({"tipo": "para", "fin": true, "pos": c.pos, "vel": Vector3.ZERO, "dueno": c.id})
	if c.cohete_ev:
		c.cohete_ev = false
		l.append({"tipo": "cohete_rem", "on": c.cohete_on, "pos": c.pos, "vel": Vector3.ZERO, "dueno": c.id})
	if c.trigo_ev:
		c.trigo_ev = false
		l.append({"tipo": "trigo", "pos": c.pos, "vel": Vector3.ZERO, "dueno": c.id})
	if c.derrama_ev:
		c.derrama_ev = false
		l.append({"tipo": "charco", "pos": c.pos - c.adelante() * (c.semi + c.radio_c + 0.6), "vel": Vector3.ZERO, "dueno": c.id})
	if c.golf != null and not c.golf.evento.is_empty():
		var eg: Dictionary = c.golf.evento
		c.golf.evento = {}
		eg.merge({"tipo": "golf", "pos": c.pos, "vel": Vector3.ZERO, "dueno": c.id})
		l.append(eg)
	if c.misil_ev >= 0:
		var km := c.misil_ev
		c.misil_ev = -1
		var vm: Dictionary = visuales[c.jugador] if c.es_jugador and c.jugador < visuales.size() and visuales[c.jugador] != null else {}
		var bm: Transform3D = vm["misiles"].boca(km) if vm.has("misiles") and not terreno.neon else Transform3D(Basis(Vector3.UP, c.yaw), c.pos + Vector3(0, 3, 0))
		var obs := _para_misiles(c)
		l.append({"tipo": "misil", "pos": bm.origin, "vel": c.vel * 0.7 + bm.basis.z * 34.0 + Vector3(0, 9.0, 0), "dueno": c.id, "prenda": km, "obj": int(obs[km % obs.size()]) if not obs.is_empty() else -1})
	if c.pajaro_ev:
		c.pajaro_ev = false
		l.append({"tipo": "pajaro", "pos": c.pos, "vel": Vector3.ZERO, "dueno": c.id})
	if c.rebobina_ev:
		c.rebobina_ev = false
		l.append({"tipo": "rebobina", "pos": c.pos, "vel": Vector3.ZERO, "dueno": c.id})
	return l


func _cerca_camara(p: Vector3, d: float) -> bool:
	p = M(p)
	for f: Vector3 in _focos_cam:
		if p.distance_squared_to(f) < d * d:
			return true
	return false


func _mover_paracas(dt: float) -> void:
	for i in range(_paracas.size() - 1, -1, -1):
		var p = _paracas[i]
		var c: CocheSim = p.coche
		if not c.remoto and c.para_t < 0.0:
			p.soltar()
		if not p.paso(c.transformacion(), dt):
			p.queue_free()
			_paracas.remove_at(i)


func _medir(c: CocheSim, info: Dictionary) -> void:
	var largo := float(info.get("largo", 3.8))
	var ancho := float(info.get("ancho", 1.7))
	c.radio_c = maxf(0.6 if not info.has("mini") else 0.24, ancho * 0.5 + 0.05)
	c.semi = maxf(0.0, largo * 0.5 - c.radio_c + 0.08)
	var zs: Array = []
	for p: Vector3 in info.get("ruedas", []):
		if not zs.any(func(q): return absf(q - p.z) < 0.05):
			zs.append(p.z)
	zs.sort()
	zs.reverse()
	if zs.size() >= 2 and zs[0] > 0.1 and zs[-1] < -0.1:
		c.ejes = PackedFloat32Array(zs)
		c.batalla = zs[0] - zs[-1]
	c.en_linea = bool(info.get("en_linea", false)) or ((info.get("ruedas", []) as Array).size() == 2 and bool(info.get("ruedas_visibles", true)))
	c.alto_total = float(info.get("techo", 1.6))
	c.cam_alta = float(info.get("cam_alta", 0.0))
	c.alto_capo = minf(float(info.get("capo", float(info.get("techo", 1.5)) * 0.62)), 2.6) + 0.05


func _crear_multimesh() -> void:
	# los rivales que se ven igual (misma carrocería y mismas mejoras a la vista) comparten MultiMesh
	for c: CocheSim in ia:
		var tipo := ModeloCoche.firma_ia(c.cfg)
		if not grupos_ia.has(tipo):
			# "carro" se apunta aquí: el rival puede comprar otro coche mientras aún se ve esta carrera (resultados)
			grupos_ia[tipo] = {"coches": [], "cfg": c.cfg, "carro": str(c.cfg.get("carroceria", "utilitario"))}
		grupos_ia[tipo]["coches"].append(c)
	var cuantas := {}
	for tipo in grupos_ia.keys():
		progreso += 0.45 / grupos_ia.size()
		await Datos.respira("rival")
		if cancelada:
			return
		var g: Dictionary = grupos_ia[tipo]
		var malla := ModeloCoche.malla_ia_cfg(g["cfg"])
		g["info"] = malla.get_meta("info")
		g["rec"] = _recorrido(g["info"])
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.use_colors = true          # sin esto, en Compatibility los colores del vértice llegan a negro (cristales, faros, rejilla…)
		mm.mesh = malla
		mm.instance_count = g["coches"].size()
		for i in g["coches"].size():
			var c: CocheSim = g["coches"][i]
			var i1 := maxi(0, Datos.PALETA.find(str(c.cfg["c1"])))
			var i2 := maxi(0, Datos.PALETA.find(str(c.cfg["c2"])))
			mm.set_instance_custom_data(i, Color(i1 + clampf(float(g["info"]["techo"]) / 16.0, 0.0, 0.45), i2 + clampf(float(g["info"]["ancho"]) * 0.5 / 7.0, 0.0, 0.45),
				int(c.cfg["patron"]), float(g["info"]["largo"]) * 0.5))
			mm.set_instance_color(i, Color.WHITE)
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.layers = CAPA_RIVALES
		add_child(mi)
		g["mm"] = mm
		g["mi"] = mi
		if g["info"].get("ruedas_visibles", true):
			var rt := str(g["info"].get("rueda_tipo", "normal"))
			g["rt"] = rt
			cuantas[rt] = int(cuantas.get(rt, 0)) + g["coches"].size() * (g["info"]["ruedas"] as Array).size()
	# todas las ruedas del mismo tipo van juntas en un MultiMesh, sea del coche que sea (menos llamadas de dibujo)
	for rt in cuantas.keys():
		var mmr := MultiMesh.new()
		mmr.transform_format = MultiMesh.TRANSFORM_3D
		mmr.use_colors = true
		await Datos.respira("ruedas")
		mmr.mesh = ModeloCoche.malla_rueda_tipo(rt, 12)
		mmr.instance_count = cuantas[rt]
		mmr.visible_instance_count = 0
		for k in mmr.instance_count:
			mmr.set_instance_color(k, Color.WHITE)
		var mir := MultiMeshInstance3D.new()
		mir.multimesh = mmr
		mir.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mir.layers = CAPA_RIVALES
		add_child(mir)
		grupos_ruedas[rt] = {"mm": mmr, "mi": mir}
	for c: CocheSim in ia:
		var idrs := Remolque.de(c.cfg)
		if idrs.is_empty():
			continue
		c.rem = Remolque.new()
		c.rem.empezar(idrs)
		for idr: String in idrs:
			if not grupos_rem.has(idr):
				grupos_rem[idr] = {"n": 0}
			grupos_rem[idr]["n"] = int(grupos_rem[idr]["n"]) + 1
	for idr in grupos_rem.keys():
		await Datos.respira("remolque")
		var mmk := MultiMesh.new()
		mmk.transform_format = MultiMesh.TRANSFORM_3D
		mmk.use_custom_data = true
		mmk.use_colors = true
		mmk.mesh = Remolque.malla(idr)
		mmk.instance_count = int(grupos_rem[idr]["n"])
		mmk.visible_instance_count = 0
		for k in mmk.instance_count:
			mmk.set_instance_color(k, Color.WHITE)
			mmk.set_instance_custom_data(k, Color(0, 1, 0, 0))
		var mik := MultiMeshInstance3D.new()
		mik.multimesh = mmk
		mik.material_override = ModeloCoche.material_ia()
		mik.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mik.layers = CAPA_RIVALES
		add_child(mik)
		grupos_rem[idr] = {"mm": mmk, "mi": mik, "n": 0}
	# de lejos cada rival se pinta con la malla sencilla de su carrocería (ruedas incluidas, sin piezas)
	for c: CocheSim in ia:
		var tc: String = str(c.cfg.get("carroceria", "utilitario"))
		if not grupos_lejos.has(tc):
			await Datos.respira("rival de lejos")
			var mml := MultiMesh.new()
			mml.transform_format = MultiMesh.TRANSFORM_3D
			mml.use_custom_data = true
			mml.use_colors = true
			mml.mesh = ModeloCoche.malla_ia(tc)
			var mil := MultiMeshInstance3D.new()
			mil.multimesh = mml
			mil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mil.layers = CAPA_RIVALES
			add_child(mil)
			grupos_lejos[tc] = {"mm": mml, "n": 0, "mi": mil}
		grupos_lejos[tc]["n"] = int(grupos_lejos[tc]["n"]) + 1
	for tc in grupos_lejos.keys():
		var gl: Dictionary = grupos_lejos[tc]
		(gl["mm"] as MultiMesh).instance_count = int(gl["n"])
		(gl["mm"] as MultiMesh).visible_instance_count = 0
	# y los que son un punto en el horizonte (a más de 130 m), todos de una vez con una caja con cristales estirada a su tamaño
	if not ia.is_empty():
		mm_puntos = MultiMesh.new()
		mm_puntos.transform_format = MultiMesh.TRANSFORM_3D
		mm_puntos.use_custom_data = true
		mm_puntos.use_colors = true
		mm_puntos.mesh = ModeloCoche.malla_punto()
		mm_puntos.instance_count = ia.size()
		mm_puntos.visible_instance_count = 0
		mi_puntos = MultiMeshInstance3D.new()
		mi_puntos.multimesh = mm_puntos
		mi_puntos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi_puntos.layers = CAPA_RIVALES
		add_child(mi_puntos)


func _crear_visual(c: CocheSim) -> void:
	var marcador_capas := 0
	if c.jugador < visuales.size() and visuales[c.jugador] != null:
		var viejo: Dictionary = visuales[c.jugador]
		marcador_capas = viejo["marcador"].get_child(0).layers
		viejo["nodo"].queue_free()
		for h in viejo["humos"]:
			h.queue_free()
		viejo["polvo"].queue_free()
		for pt in viejo.get("polvos_trio", []):
			pt.queue_free()
		viejo["marcador"].queue_free()
		if viejo.has("chorro"):
			viejo["chorro"].queue_free()
		for vr in viejo.get("remolques", []):
			vr.queue_free()
		if viejo.has("cohete"):
			viejo["cohete"][2].queue_free()
		for pp in viejo.get("pisadas", []):
			pp.queue_free()
	var cfg_vis: Dictionary = c.cfg.duplicate()
	cfg_vis["garrafas"] = []   # las garrafas del techo van sueltas, con física
	cfg_vis["_susp_viva"] = true   # y los amortiguadores se mueven
	cfg_vis["_sin_remolque"] = true   # el remolque va aparte, enganchado
	var nodo := ModeloCoche.construir(cfg_vis)
	_poner_capas(nodo, 1 << (14 + c.jugador % 4))
	# faros: solo de noche o con tormenta (el alcance depende de las luces que hayas comprado)
	if clima and (clima.tipo == Clima.Tipo.NOCHE or clima.tipo == Clima.Tipo.TORMENTA):
		var luz := float(c.st.get("luz", 0.5))
		var ancha := float(c.st.get("luz_ancha", 0.0))
		var foco := SpotLight3D.new()
		foco.position = Vector3(0, 1.0 + float(nodo.get_meta("techo")) * 0.2, 2.1)
		foco.rotation = Vector3(deg_to_rad(-7.0 + 2.0 * minf(luz, 3.0)), PI, 0)
		foco.spot_range = 14.0 + 30.0 * luz
		foco.spot_angle = 30.0 + 22.0 * ancha
		foco.spot_attenuation = 0.8
		foco.light_energy = 2.2 + 0.7 * luz
		foco.light_color = Color(1.0, 0.92, 0.75) if not c.cfg.get("niv", {}).get("antinieblas", 0) else Color(1.0, 0.85, 0.45)
		foco.shadow_enabled = false
		nodo.add_child(foco)
		c.luces_on = true
	var chorro := Efectos.chorro_gasolina()
	add_child(chorro)
	add_child(nodo)
	var energia := str(c.st.get("energia", "gasolina"))
	if energia == "carbon":
		# paladas de carbón del fogonero al coche y brasas que alumbran de noche
		var pal := Efectos.paladas_carbon()
		nodo.add_child(pal)
		pal.position = Vector3(0, 1.6, -float(c.st.get("masa", 1.0)) * 0.0 - 2.6)
		var brasa := OmniLight3D.new()
		brasa.light_color = Color(1.0, 0.55, 0.2)
		brasa.omni_range = 16.0 if (clima and clima.tipo == Clima.Tipo.NOCHE) else 5.0
		brasa.light_energy = 1.6
		brasa.position = Vector3(0, 2.0, -2.0)
		brasa.shadow_enabled = false
		nodo.add_child(brasa)
	if bool(c.st.get("toberas", false)):
		for p in [Vector3(0.75, 0.25, 1.3), Vector3(-0.75, 0.25, 1.3), Vector3(0.75, 0.25, -1.3), Vector3(-0.75, 0.25, -1.3)]:
			var fuego := Efectos.tobera()
			nodo.add_child(fuego)
			fuego.position = p
	var humos: Array = []
	var marcas: Array = []
	var nitros: Array = []
	var reactores: Array = []
	for pr in nodo.get_meta("reactores", []):
		var mr := Marker3D.new()
		mr.position = pr
		nodo.add_child(mr)
		var fr := Efectos.canonazo()
		fr.amount = 30
		add_child(fr)
		reactores.append([fr, mr])
	var canon: Array = []
	if nodo.has_meta("boca_canon"):
		var mb := Marker3D.new()
		mb.position = nodo.get_meta("boca_canon")
		nodo.add_child(mb)
		var chorro_c := Efectos.canonazo()
		add_child(chorro_c)
		var fog_c := Efectos.fogonazo()
		add_child(fog_c)
		canon = [chorro_c, fog_c, mb]
	for m in nodo.get_meta("puntas"):
		var h := _humo_de_barco() if bool(c.st.get("barco", false)) else (Efectos.vapor(56) if energia == "vapor" else Efectos.humo(56))
		if int(c.st.get("nitro_cargas", 0)) > 0:
			var nz := Efectos.nitro()
			add_child(nz)
			nitros.append([nz, m])
		add_child(h)
		humos.append(h)
		marcas.append(m)
	var polvo := Efectos.polvo()
	add_child(polvo)
	# triángulo encima de los humanos (no se ve en la vista del propio jugador)
	var marcador := Node3D.new()
	var tri := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(1.1, 0.9, 0.25)
	tri.mesh = pm
	tri.rotation = Vector3(PI, 0, 0)
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.albedo_color = Datos.COLORES[c.jugador % Datos.COLORES.size()]
	tri.material_override = mt
	tri.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marcador.add_child(tri)
	var et := Label3D.new()
	et.text = c.nombre
	et.font_size = 96
	et.outline_size = 22
	et.pixel_size = 0.012
	et.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	et.position = Vector3(0, 0.9, 0)
	et.modulate = Datos.COLORES[c.jugador % Datos.COLORES.size()].lightened(0.3)
	et.no_depth_test = true
	marcador.add_child(et)
	if marcador_capas != 0:
		tri.layers = marcador_capas
		et.layers = marcador_capas
	add_child(marcador)
	var bases_ruedas: Array = []
	for piv in nodo.get_meta("ruedas"):
		bases_ruedas.append((piv as Node3D).position)
	var v := {"nodo": nodo, "humos": humos, "marcas": marcas, "nitros": nitros, "canon": canon, "reactores": reactores, "polvo": polvo, "giro_ruedas": 0.0, "marcador": marcador,
		"chorro": chorro, "bases_ruedas": bases_ruedas, "bidones": [], "pos_prev": c.pos, "vel_prev": Vector3.ZERO, "golpe_prev": 0.0,
		"techo": float(nodo.get_meta("techo"))}
	var info: Dictionary = nodo.get_meta("info")
	v["susp"] = Suspension.new()
	v["rec"] = _recorrido(info)
	_medir(c, info)
	_pon_estela(c)
	c.rem = null
	var idrs := Remolque.de(c.cfg)
	if ModeloCoche.Bichos.CON_PARTES.has(str(c.cfg.get("carroceria", ""))):
		v["vida"] = Andante.new()
		v["vida"].empezar(nodo, str(c.cfg["carroceria"]))
		if bool(c.st.get("camina", false)):
			for k in 2:
				var pp := Efectos.polvo()
				add_child(pp)
				pp.emitting = false
				v["vida"].pisadas.append(pp)
			v["pisadas"] = v["vida"].pisadas
	if c.golf != null:
		v["golf"] = GolfVista.new()
		add_child(v["golf"])
	c.cola_larga = 0.0
	if str(c.cfg.get("carroceria", "")) == "tren_bruja":
		c.cola_larga = 9.4
	if not idrs.is_empty():
		var a_cuestas := bool(c.st.get("camina", false))          # los robots se los echan a la espalda
		if not a_cuestas:
			c.rem = Remolque.new()
			c.rem.empezar(idrs)
			v["remolques"] = []
		for k in idrs.size():
			var idr: String = idrs[k]
			var mr2 := MeshInstance3D.new()
			mr2.mesh = Remolque.malla(idr, RemolqueVivo.tiene(idr))
			mr2.material_override = ModeloCoche.material_pintura(Color.html(str(c.cfg.get("c1", "c83a24"))), Color.html(str(c.cfg.get("c2", "e8e2d0"))), 0)
			mr2.layers = 1 << (14 + c.jugador % 4)
			if a_cuestas:
				(mr2.material_override as ShaderMaterial).set_shader_parameter("suciedad", 0.0)
				nodo.add_child(mr2)
				v["vida"].mochilas.append([mr2, Remolque.a_la_espalda(idr, str(c.cfg["carroceria"]), "" if k == 0 else str(idrs[k - 1]))])
			else:
				add_child(mr2)
				v["remolques"].append(mr2)
			_pon_cohete(c, v, mr2, idr)
			if RemolqueVivo.tiene(idr):
				var rv := RemolqueVivo.new()
				rv.montar(idr, float(Remolque.Z_MALLA[idr]), mr2.material_override)
				rv.coche = c
				mr2.add_child(rv)
				_poner_capas(rv, 1 << (14 + c.jugador % 4))
				if idr == "remolque_misiles":
					v["misiles"] = rv
	_poner_capas(nodo, 1 << (14 + c.jugador % 4))
	c.pot_clima = float(c.st.get("tormenta", 0.0)) if clima != null and clima.tipo in [Clima.Tipo.VENDAVAL, Clima.Tipo.ARENA, Clima.Tipo.TORMENTA] else 0.0
	if bool(info.get("con_patas", false)):
		# coches levantados: un amortiguador con su muelle por rueda, que se estira y se encoge
		var ms := MultiMesh.new()
		ms.transform_format = MultiMesh.TRANSFORM_3D
		ms.use_colors = true
		ms.mesh = _malla_amortiguador()
		ms.instance_count = bases_ruedas.size() * 2
		for k in ms.instance_count:
			ms.set_instance_color(k, Color.WHITE)
		var mis := MultiMeshInstance3D.new()
		mis.multimesh = ms
		mis.material_override = ModeloCoche.material_rueda()
		mis.layers = 1 << (14 + c.jugador % 4)
		nodo.add_child(mis)
		v["muelles"] = ms
	while visuales.size() <= c.jugador:
		visuales.append(null)
	visuales[c.jugador] = v


## Cuatro chimeneas de carbón: columnas negras enormes que se quedan atrás
func _humo_de_barco() -> GPUParticles3D:
	var h := Efectos.humareda(60 if not Datos.graficos_bajos else 26, 4.8, 2.2, 13.0, Color(0.17, 0.165, 0.175, 0.97), Color(0.52, 0.5, 0.5, 0.0))
	var pm: ParticleProcessMaterial = h.process_material
	pm.initial_velocity_min = 5.5
	pm.initial_velocity_max = 8.0
	pm.spread = 9.0
	pm.gravity = Vector3(0, 0.8, 0)
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.25
	return h


## Fuego, humo y luz del remolque cohete, colgados de su malla
const Trigo := preload("res://scripts/Trigo.gd")
var _trigo: Node3D

## El volquete va por piezas: el bastidor, la caja que se levanta y el grano que baja
func _pon_trigo(c: CocheSim, v: Dictionary, padre: MeshInstance3D) -> void:
	padre.mesh = Remolque.malla_trigo(1)
	var caja := MeshInstance3D.new()
	caja.mesh = Remolque.malla_trigo(2)
	caja.material_override = padre.material_override
	caja.position = Vector3(0, Trigo.Y_CAJA, float(Remolque.Z_MALLA["remolque_trigo"]) + Trigo.Z_BISAGRA)
	padre.add_child(caja)
	var g := MeshInstance3D.new()
	g.mesh = Trigo.lomo()
	g.position = -Vector3(0, Trigo.Y_CAJA, Trigo.Z_BISAGRA)
	caja.add_child(g)
	for mi: MeshInstance3D in [caja, g]:
		mi.layers = padre.layers
	v["trigo"] = [caja, g, padre]


## Trigo que va cayendo de los volquetes y lo que les pasa a los que lo pisan
func _mover_trigo(dt: float) -> void:
	for c: CocheSim in jugadores_coches:
		if c.jugador >= visuales.size() or visuales[c.jugador] == null:
			continue
		var v: Dictionary = visuales[c.jugador]
		if not v.has("trigo"):
			continue
		var suelta := c.trigo_t > 0.0
		if suelta:
			if _trigo == null:
				_trigo = Trigo.new(terreno)
				add_child(_trigo)
			c.trigo_t = maxf(0.0, c.trigo_t - dt)
			c.trigo_k = c.trigo_t / Trigo.DURA
			var pa: Node3D = v["trigo"][2]
			var boca := pa.global_transform * Vector3(0, 1.5, float(Remolque.Z_MALLA["remolque_trigo"]) + Trigo.Z_BISAGRA - 0.3)
			var atras := -pa.global_basis.z
			if absf(atras.y) > 0.6:
				atras = -c.adelante()          # a la espalda de un robot
			atras = Vector3(atras.x, 0, atras.z).normalized()
			_trigo.vuelca(c, boca, atras, dt, _cerca_camara(boca, 160.0))
			if c.trigo_t <= 0.0:
				_trigo.para(c)
		var caja: Node3D = v["trigo"][0]
		var sube := 0.72 if suelta and c.trigo_t > 0.5 else 0.0
		caja.rotation.x = move_toward(caja.rotation.x, -sube, dt * (0.9 if suelta else 0.5))
		var g: Node3D = v["trigo"][1]
		g.visible = c.trigo_k > 0.03
		g.position.y = -Trigo.Y_CAJA - (1.0 - c.trigo_k) * 1.9
	if _trigo == null:
		return
	if _test_usa.size() > 0 and int(tiempo) != int(tiempo - dt):   # TODO-TESTEO
		var rotos := 0
		var pisan := 0
		for c: CocheSim in coches:
			rotos += 1 if (c.ruedas_dano.max() as float) >= 1.0 else 0
			pisan += 1 if float(_trigo.pisa(c.pos, c.id)) > 0.0 else 0
		printerr("TRIGO t=%.0f montones=%d pisan=%d con_rueda_rota=%d kg=%d v=%.1f" % [tiempo, _trigo.n, pisan, rotos, int(jugadores_coches[0].masa_kg()), jugadores_coches[0].vf])
	for c: CocheSim in coches:
		if c.remoto or not c.en_suelo or c.volcado_t > 0.0:
			continue
		var k: float = _trigo.pisa(c.pos, c.id)
		if k <= 0.0:
			continue
		c.en_trigo(k, dt)
		if absf(c.vf) > 5.0 and randf() < dt * 9.0 and _cerca_camara(c.pos, 60.0):
			_trigo.salpica(c.pos, c.vel)


func _pon_cohete(c: CocheSim, v: Dictionary, padre: Node3D, id: String) -> void:
	if id == "remolque_trigo":
		_pon_trigo(c, v, padre as MeshInstance3D)
	if id != "remolque_cohete":
		return
	var f := Andante.llama(0.5, 7.5)
	f.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Remolque.TOBERA) * Transform3D(Basis.from_scale(f.scale), Vector3.ZERO)
	f.visible = false
	f.layers = 1 << (14 + c.jugador % 4)
	padre.add_child(f)
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.6, 0.25)
	luz.omni_range = 16.0
	luz.light_energy = 5.0
	luz.position = Remolque.TOBERA + Vector3(0, 0.4, -1.6)
	luz.visible = false
	padre.add_child(luz)
	var h := Efectos.humareda(60 if not Datos.graficos_bajos else 26, 2.0, 1.4, 6.5, Color(1.0, 0.95, 0.88, 0.85), Color(0.92, 0.9, 0.88, 0.0))
	(h.process_material as ParticleProcessMaterial).spread = 22.0
	h.emitting = false
	add_child(h)
	v["cohete"] = [f, luz, h, padre]


## Metros que suben y bajan las ruedas de este coche
func _recorrido(info: Dictionary) -> float:
	if not bool(info.get("ruedas_visibles", true)):
		return 0.025          # orugas, tanques, aerodeslizador: van en la misma malla y no se pueden hundir
	var r := float(info.get("radio", 0.4))
	return clampf(r * 0.22 + (0.05 if bool(info.get("con_patas", false)) else 0.0), 0.07, 0.24)


var _malla_amort: ArrayMesh

## De y = 0 (chasis) a y = −1 (buje): se estira con la escala
func _malla_amortiguador() -> ArrayMesh:
	if _malla_amort == null:
		var s := Malla3.new()
		Malla3.amortiguador(s, Vector3.ZERO, Vector3(0, -1, 0), 0.075, true)
		_malla_amort = s.malla()
	return _malla_amort


## Coloca los amortiguadores entre el chasis y cada buje, y los ejes
func _mover_muelles(v: Dictionary, bases: Array, off: PackedFloat32Array, info: Dictionary) -> void:
	var ms: MultiMesh = v["muelles"]
	for k in bases.size():
		var b: Vector3 = bases[k]
		var an := ModeloCoche.anclaje(b, info)
		var p0: Vector3 = an[0]
		var p1: Vector3 = (an[1] as Vector3) + Vector3(0, off[k], 0)
		ms.set_instance_transform(k, _palo(p0, p1, 1.0))
		ms.set_instance_transform(bases.size() + k, _palo(Vector3(b.x * 0.1, b.y + 0.1, b.z), Vector3(p1.x, b.y + off[k], b.z), 0.62))


func _palo(p0: Vector3, p1: Vector3, grueso: float) -> Transform3D:
	var e := p0 - p1
	var l := maxf(0.05, e.length())
	e /= l
	var x := e.cross(Vector3(0, 0, 1)).normalized()
	return Transform3D(Basis(x * grueso, e * l, x.cross(e) * grueso), p0)


## Capas de render: los rivales van en la 2 y cada humano en la 15+i, para que la vitrina del garaje
## enseñe solo tu coche
var _bidones_sueltos: Array = []
var publico: Publico
var banderas: Banderas
var _tick := 0
var grupos_lejos := {}
var grupos_rem := {}              # remolques de los rivales
var mm_puntos: MultiMesh
var _max_cerca := 10 if Datos.graficos_bajos else (16 if OS.has_feature("mobile") else 22)
var mi_puntos: MultiMeshInstance3D
var grupos_ruedas := {}           # tipo de rueda → MultiMesh compartido por todos los rivales cercanos
var _focos_cam: Array = []
var _perf := OS.get_environment("PYC_PERF") != ""   # TODO-TESTEO
var _perf_acc := 0
var _perf_paso := 0
var _perf_ruta := 0
var _perf_choq := 0
var _perf_n := 0
var _log_tramo := OS.get_environment("PYC_TRAMO") != ""   # TODO-TESTEO
var _test_recto := OS.get_environment("PYC_ATROPELLO") != ""   # TODO-TESTEO
var _test_traza := OS.get_environment("PYC_TRAZA") != ""   # TODO-TESTEO
var _test_usa := OS.get_environment("PYC_USA").split(",", false)   # TODO-TESTEO: segundos en los que el bot pulsa CACHARRO
var _test_altos := OS.get_environment("PYC_ALTOS") != ""   # TODO-TESTEO
var _test_vel := float(OS.get_environment("PYC_VEL")) if OS.get_environment("PYC_VEL") != "" else 0.0   # TODO-TESTEO
var _test_para := float(OS.get_environment("PYC_PARA")) if OS.get_environment("PYC_PARA") != "" else 0.0   # TODO-TESTEO
var _test_cruza := float(OS.get_environment("PYC_CRUZA")) if OS.get_environment("PYC_CRUZA") != "" else 0.0   # TODO-TESTEO
var _test_gancho := OS.get_environment("PYC_GANCHO") != ""   # TODO-TESTEO
var _test_rompe := OS.get_environment("PYC_ROMPE").split(",", false)
var _test_apreton := OS.get_environment("PYC_APRETON") != ""   # TODO-TESTEO
const CAPA_RIVALES := 2
const CAPAS_HUMANOS := 0xF << 14


func _poner_capas(n: Node, capas: int) -> void:
	if n is VisualInstance3D:
		(n as VisualInstance3D).layers = capas
	for ch in n.get_children():
		_poner_capas(ch, capas)


## seguidos[i] = coche al que sigue la vista i. El triángulo de un coche no sale en su propia vista.
func configurar_marcadores(seguidos: Array) -> void:
	for c: CocheSim in jugadores_coches:
		var capas := 0
		for i in 4:
			if i >= seguidos.size() or seguidos[i] != c:
				capas |= 1 << (10 + i)
		var m: Node3D = visuales[c.jugador]["marcador"]
		for ch in m.get_children():
			ch.layers = capas


func actualizar_jugador(i: int, cfg: Dictionary) -> void:
	var c: CocheSim = jugadores_coches[i]
	var comb := c.combustible
	c.configurar(cfg)
	c.garrafas = (cfg["garrafas"] as Array).duplicate()
	if c.remoto:
		c.combustible = comb
	if terreno.neon:
		c.para_neon()
	if terreno.tumba != null and not terreno.tumba.es_momia:
		c.para_tumba()
	_pon_trio(c)
	_crear_visual(c)


func empezar() -> void:
	montar_cajas()
	estado = "cuenta"
	cuenta = 3.0
	tiempo = 0.0
	if terreno.costa or terreno.tumba != null:          # la carretera es estrecha para cien: los primeros segundos los rivales no te tiran nada
		for c: CocheSim in jugadores_coches:
			c.inmune_ms = Time.get_ticks_msec() + 11000
	# ¿se romperá el motor trucado en esta carrera?
	for c: CocheSim in coches:
		if not c.remoto and not c.roto and rng.randf() < float(c.st["riesgo"]):
			c.rotura_t = rng.randf_range(6.0, 55.0)


func restante() -> float:
	if terreno.tumba != null and terreno.tumba.fin >= 0.0:
		return maxf(0.0, terreno.tumba.fin + 10.0 - tiempo)
	return maxf(0.0, _duracion - tiempo)


func actualizar_terreno(focos: Array) -> void:
	_focos_cam = focos
	if terreno:
		var _qa := Time.get_ticks_usec()
		var mas := focos
		for c: CocheSim in jugadores_coches:
			if c.golf != null and c.golf.fase in ["golpe", "vuelo", "carro"] and not c.golf.camino.is_empty():
				mas = mas + [c.golf.camino[c.golf.camino.size() - 1] + Vector3(0, 5, 0)]          # el terreno de donde va a caer la bola se prepara ya
		terreno.actualizar(mas, 2)
		if _perf:
			_pz["terreno_frame"] = int(_pz.get("terreno_frame", 0)) + Time.get_ticks_usec() - _qa


var _duracion := DURACION          # con la torre delante se da más tiempo
var _pz := {}
func _pt(k: String, t0: int) -> int:
	if not _perf:
		return 0
	var t1 := Time.get_ticks_usec()
	_pz[k] = int(_pz.get(k, 0)) + t1 - t0
	return t1


func _physics_process(dt: float) -> void:
	if terreno == null or not terreno.neon:
		_fisica(dt)
		return
	_a_plano()
	_fisica(dt)
	armas.paso(dt)
	_a_mundo()


func _fisica(dt: float) -> void:
	var _q := Time.get_ticks_usec()
	if OS.get_environment("PYC_LITROS") != "" and tiempo > 3.0 and tiempo < 3.1 and not jugadores_coches.is_empty():   # TODO-TESTEO
		(jugadores_coches[0] as CocheSim).combustible = float(OS.get_environment("PYC_LITROS"))
	if _test_usa.size() > 0 and estado == "corriendo" and not jugadores_coches.is_empty() and int(tiempo * 2.0) != int((tiempo - dt) * 2.0):   # TODO-TESTEO
		var ct: CocheSim = jugadores_coches[0]
		printerr("CACH t=%.1f v=%.1f y=%.1f suelo=%s presion=%.2f bate=%.2f temp=%.2f cach_t=%.1f surf=%.1f alarma=%s comb=%.2f tapado=%s kg=%d hp=%d aviso=%s" % [tiempo, ct.vf, ct.pos.y - terreno.altura(ct.pos.x, ct.pos.z, ct.pos.y), ct.en_suelo,
			ct.presion, ct.bate, ct.temp, ct.cach_t, ct.surf_t, ct.alarma, ct.combustible, ct.tapado if ct.tapado_t > 0.0 else "-", int(ct.masa_kg()), int(ct.potencia_w() / 745.7 / 0.85), ct.aviso])
	var corriendo := estado == "corriendo"
	_junta_fisicos()
	if estado == "cuenta":
		cuenta -= dt
		if cuenta <= 0.0 and rol != "cliente":
			estado = "corriendo"
		if cuenta < 3.0 and not _dicho_torre and Torre.tiempo_extra(terreno.torre) > 0.0:          # para que nadie crea que el reloj va mal
			_dicho_torre = true
			for ct2: CocheSim in jugadores_coches:
				ct2.avisar("HAY TORRE: +%d SEGUNDOS DE CARRERA" % int(Torre.tiempo_extra(terreno.torre)), 4.5)
	if corriendo and not demo:
		tiempo += dt
		CocheSim.Vias.reloj = tiempo
		if not terreno.torre.is_empty():
			CocheSim.Vias.plataformas(terreno.torre)
		if tiempo >= _duracion and rol != "cliente":
			_terminar()
			return

	for i in jugadores_coches.size():
		var c: CocheSim = jugadores_coches[i]
		var dev: String = dispositivos[i]
		if c.remoto:
			continue
		if not corriendo:
			c.gas = 0.0
			c.freno = 1.0
			c.giro = 0.0
			c.disparar = false
		elif dev == "bot":   # TODO-TESTEO
			_ia_decidir(c, dt)
			if c.golf != null:
				c.golf.auto = true
				if c.golf.fase != "libre":
					c.giro = 0.0
			c.disparar = c.arma != ""
			_ia_cacharro(c, dt * 4.0)
			if _test_vel > 0.0 and tiempo > 5.0:   # TODO-TESTEO: va a esa velocidad (m/s)
				var fv := c.adelante()
				if c.via >= 0:
					c.via_v.z = _test_vel if c.via_t <= 0.0 else c.via_v.z
				elif not c.cae:
					c.vel.x = fv.x * _test_vel
					c.vel.z = fv.z * _test_vel
			if _test_para > 0.0 and absf(tiempo - _test_para) < dt * 0.6:
				c.vel = c.adelante() * 50.0 + Vector3(0, 9.0 if int(c.st["para"]) == 2 else 0.0, 0)
				if int(c.st["para"]) == 2:
					c.en_suelo = false
				c.usar_para()
				printerr("PARA t=%.1f v=%.1f" % [tiempo, c.vf])
			if _test_para > 0.0 and OS.get_environment("PYC_SUELTA") != "" and absf(tiempo - _test_para - 0.8) < dt * 0.6:
				c.usar_para()
				printerr("SUELTA t=%.1f v=%.1f para=%.1f" % [tiempo, c.vf, c.para_t])
			if c.para_t >= 0.0 and _test_para > 0.0 and int(tiempo * 4.0) != int((tiempo - dt) * 4.0):
				printerr("  para %.2f v=%.1f y=%.1f" % [c.para_t, Vector2(c.vel.x, c.vel.z).length(), c.pos.y - terreno.altura(c.pos.x, c.pos.z, c.pos.y)])
			if _test_usa.size() > 0:
				c.usa_cacharro = false
				for tr in OS.get_environment("PYC_RECIBE").split(",", false):      # "efecto:segundo:extra"
					var q := tr.split(":")
					if absf(tiempo - float(q[1])) < dt * 0.6:
						if q[0] == "meteoro":
							armas.crear({"tipo": "meteoro", "pos": c.pos + Vector3(-40.0, 120.0, -30.0), "vel": Vector3.ZERO, "dueno": 50, "obj": c.id})
						else:
							c.recibir(q[0], Vector3(float(q[2]) if q.size() > 2 else 0.0, 0, 0))
				for tu in _test_usa:
					if absf(tiempo - float(tu)) < dt * 0.6:
						c.usa_cacharro = true
						printerr("USA %s t=%.1f usos=%d v=%.1f" % [c.cacharro, tiempo, c.cach_usos, c.vf])
			for tg in OS.get_environment("PYC_GIRO").split(",", false):   # TODO-TESTEO: "desde:hasta:giro"
				var qg := tg.split(":")
				if tiempo >= float(qg[0]) and tiempo < float(qg[1]):
					c.giro = float(qg[2])
					c.gas = 1.0
					c.freno = 0.0
			if _test_recto:
				c.giro = 0.0
				c.gas = 1.0
				c.freno = 0.0
		else:
			c.gas = Entrada.valor(dev, "gas")
			c.freno = Entrada.valor(dev, "freno")
			c.giro = Entrada.valor(dev, "giro")
			c.repostar = Entrada.valor(dev, "repostar") > 0.5
			c.disparar = Entrada.valor(dev, "arma") > 0.5
			if Entrada.pulsado(dev, "motor"):
				c.pide_motor = true
			if Entrada.pulsado(dev, "ruedas"):
				c.pide_ruedas = true
			if Entrada.pulsado(dev, "nitro"):
				c.usar_nitro()
			if Entrada.pulsado(dev, "gancho"):
				_gancho(c)
			if Entrada.pulsado(dev, "cacharro") and (c.trio == null or not Entrada.pulsado(dev, "vista")):          # (en el mando, la cruceta abajo es la vista)
				c.usa_cacharro = true
			if Entrada.pulsado(dev, "para"):
				c.usar_para()
			if c.trio != null and Entrada.pulsado(dev, "vista"):
				c.trio.dentro = not c.trio.dentro
				c.suena("clic", 0.6)
		if c.trio != null and c.trio.corte_t > 0.0:          # la cámara aún mira el pepinazo: el relevo espera parado
			c.gas = 0.0
			c.freno = 0.0
			c.giro = 0.0
			c.disparar = false
			c.usa_cacharro = false
	_q = _pt("entrada", _q)
	# cada cuántos pasos se simula cada rival (los lejos de todas las cámaras, menos)
	var focos_lod: Array = []
	for hc: CocheSim in jugadores_coches:
		focos_lod.append(hc.pos)
	for c: CocheSim in ia:
		var cada_c := 3
		if not focos_lod.is_empty():
			var dmin := INF
			for f: Vector3 in focos_lod:
				dmin = minf(dmin, c.pos.distance_squared_to(f))
			if dmin > 450.0 * 450.0:
				cada_c = 12
			elif dmin > 160.0 * 160.0:
				cada_c = 7
			elif dmin > 60.0 * 60.0:
				cada_c = 4
		c.cada_lod = cada_c
	for c: CocheSim in ia:
		if c.remoto:
			continue
		if corriendo and (_tick + 1 + c.id) % c.cada_lod != 0:
			continue
		if corriendo and c.sale_t > tiempo and not demo:
			c.gas = 0.0
			c.freno = 1.0
			c.giro = 0.0
		elif corriendo:
			_ia_decidir(c, dt * c.cada_lod)
			if c.confuso_t > 0.0:
				c.giro = clampf(c.giro + sin(tiempo * 6.0 + c.id) * 0.8, -1.0, 1.0)
				c.gas *= 0.8
			# nitro de los rivales: en recta y a fondo, de vez en cuando
			if c.nitro_cargas > 0 and c.gas > 0.9 and absf(c.giro) < 0.15 and randf() < dt * 0.1:
				c.usar_nitro()
			if c.cacharro != "":
				_ia_cacharro(c, dt * c.cada_lod)
			if c.para_usos > 0 and c.freno > 0.7 and c.vf > 34.0 and c.en_suelo:
				c.usar_para()
		else:
			c.gas = 0.0
			c.freno = 1.0
			c.giro = 0.0

	# en el garaje (espera) la parrilla está congelada: nadie se mueve hasta la cuenta atrás
	if estado == "espera":
		return
	_q = _pt("ia", _q)
	var _t0 := Time.get_ticks_usec()
	var v := clima.viento
	var locales: Array = []
	var calor: float = [1.05, 0.95, 1.2, 0.85, 0.8, 0.8, 1.0][clampi(int(clima.tipo), 0, 6)]
	# los rivales lejos de todas las cámaras se simulan menos veces (nadie los ve): 1 de cada 3 o de cada 6 pasos
	_tick += 1
	var focos_h: Array = []
	for hc: CocheSim in jugadores_coches:
		focos_h.append(hc.pos)
	for c: CocheSim in coches:
		var movido := false
		if c.remoto:
			c.seguir_red(dt)
		else:
			c.calor_ext = calor
			c.resta = _duracion - tiempo if corriendo and not demo else 99.0
			var cada := 1 if c.es_jugador else c.cada_lod
			c.dt_acum += dt
			if cada == 1 or (_tick + c.id) % cada == 0:
				var antes := c.pos
				c.paso(c.dt_acum, terreno, v, clima.mult_agarre)
				if terreno.neon:
					_pista_neon(c, c.dt_acum)
				c.dt_acum = 0.0
				movido = true
				if estado == "cuenta":
					# durante la cuenta atrás el coche se queda clavado en la parrilla (solo asienta la suspensión)
					c.pos.x = antes.x
					c.pos.z = antes.z
					c.vel.x = 0.0
					c.vel.z = 0.0
			locales.append(c)
			if c.trio != null:
				for av in c.trio.avisos():
					if armas.autoridad:
						armas.crear(av)
					else:
						pide_disparo.emit(av)
			if corriendo and c.rotura_t > 0.0:
				c.rotura_t -= dt
				if c.rotura_t <= 0.0:
					c.rotura_t = -1.0
					c.romper_motor()
			for av in _avisos_de(c):
				if armas.autoridad:
					armas.crear(av)
				else:
					# en el propio aparato se ve ya; la vuelta por la red no lo repite
					pide_disparo.emit(av)
					if av["tipo"] == "rebobina":
						ver_rebobina(c)
					elif av["tipo"] == "pajaro":
						revienta_pajaro(c)
			if c.para_ev:
				c.para_ev = false
				abrir_paracaidas(c)
				var dp := {"tipo": "para", "pos": c.pos, "vel": Vector3.ZERO, "dueno": c.id}
				if armas.autoridad:
					armas.crear(dp)
				else:
					pide_disparo.emit(dp)
			if c.suelta != "":
				for d2: Dictionary in armas.soltar(c):
					if armas.autoridad:
						armas.crear(d2)
					else:
						pide_disparo.emit(d2)
			if corriendo and c.arma != "":
				var d := armas.intentar(c, dt)
				if not d.is_empty():
					if armas.autoridad:
						armas.crear(d)
					else:
						pide_disparo.emit(d)
		if float(c.st.get("vuela", 0.0)) > 0.0 and c.via < 0 and not c.cae:
			c.volar(terreno, dt)
		if c.via_ev != "":
			_ver_torre(c, c.via_ev)
			c.via_ev = ""
		if c.remoto or c.es_jugador or movido:
			_ruta(c)
		if c.trio != null:
			c.trio.paso(self, c, dt, v, clima.mult_agarre)
	if cajas != null:
		cajas.paso(dt)
	_escobas(dt)
	_golfistas(dt)
	_mafiosos(dt)
	gentes.paso(self, dt)
	_q = _pt("paso+ruta", _q)
	_mide_trios(0.0)
	_choques()
	_mide_trios(0.45)
	if not terreno.neon:
		_choques_remolques()
	_mover_trigo(dt)
	if terreno.costa:
		_rail_costa(dt)
	if terreno.tumba != null:
		_t_chispa -= dt
		terreno.tumba.paso(dt)
		if estado == "fin":
			return
	elif _meta < INF:
		_frena_en_meta(dt)
	_rail_valle()
	_muros_ciudad(dt)
	_mide_trios(1.0)
	for c: CocheSim in jugadores_coches:
		if c.trio != null:
			c.trio.juzga(self, c, dt)
	if _test_altos and int(tiempo * 2.0) != int((tiempo - dt) * 2.0):   # TODO-TESTEO
		var na := 0
		var mx := 0.0
		var qn := ""
		for ca: CocheSim in ia:
			var al2 := ca.pos.y - terreno.altura(ca.pos.x, ca.pos.z, ca.pos.y)
			if al2 > 3.0:
				na += 1
			if al2 > mx:
				mx = al2
				qn = "%s vy=%.1f av=%s" % [ca.cfg["carroceria"], ca.vel.y, ca.aviso]
		if OS.get_environment("PYC_ALTOS") == "2":
			var nd := 0
			var nf := 0
			var sv := 0.0
			var fuera_v := 0
			for ca: CocheSim in ia:
				if ca.valle_lado > 0:
					nd += 1
					sv += absf(ca.vf)
					var tv2 := terreno.tramos.tramo_en(ca.avance)
					if not tv2.is_empty() and absf(ca.lateral) > terreno.tramos.medio_valle(tv2, ca.avance) + 0.5:
						fuera_v += 1
				elif ca.valle_lado < 0:
					nf += 1
			printerr("VALLE t=%.1f dentro=%d v=%.1f fuera=%d colados=%d" % [tiempo, nd, sv / maxf(1.0, nd), nf, fuera_v])
			for ca: CocheSim in ia:
				if ca.base.y.y < 0.4:
					printerr("TUMBADO t=%.1f #%d %s y.y=%.2f volc=%.1f suelo=%s alto=%.1f v=%.1f av=%.0f l=%.0f" % [tiempo, ca.id, ca.cfg["carroceria"], ca.base.y.y, ca.volcado_t, ca.en_suelo, ca.pos.y - terreno.altura(ca.pos.x, ca.pos.z, ca.pos.y), ca.vel.length(), ca.avance, ca.lateral])
		printerr("ALTOS t=%.1f n=%d max=%.1f %s" % [tiempo, na, mx, qn])
	if _estela_luz != null and not terreno.neon:
		for cr: Array in _estela_luz.cruces(_rejilla, CELDA):
			var tocado: CocheSim = cr[0]
			if tocado.calambre_t <= 0.0:
				tocado.recibir("calambre")
				if _cerca_camara(tocado.pos, 70.0):
					_echar_chispas(tocado.pos + Vector3(0, 0.6, 0))
	_q = _pt("choques", _q)
	_arrastrar_ganchos(dt)
	_despistes()
	_chupar(dt)
	_ataudes()
	_biomas_dinamicos(dt)
	_q = _pt("biomas", _q)
	if _test_gancho and not jugadores_coches.is_empty():   # TODO-TESTEO
		var jg: CocheSim = jugadores_coches[0]
		if absf(tiempo - 4.0) < dt * 0.6:
			_gancho(jg)
			printerr("GANCHO lanzado -> ", jg.enganchado != null)
		if jg.enganchado != null and int(tiempo * 2.0) != int((tiempo - dt) * 2.0):
			printerr("GANCHO t=%.1f dist=%.1f vel=%.1f/%.1f" % [tiempo, jg.pos.distance_to(jg.enganchado.pos), Vector2(jg.vel.x, jg.vel.z).length(), Vector2(jg.enganchado.vel.x, jg.enganchado.vel.z).length()])
	var lider := 0.0
	for c: CocheSim in jugadores_coches:
		lider = maxf(lider, c.avance)
	if demo and jugadores_coches.is_empty():
		lider = clasificacion[0].avance if not clasificacion.is_empty() else 0.0
	clima.aplicar(locales, dt, lider, corriendo)
	_q = _pt("clima", _q)
	if _perf:   # TODO-TESTEO
		_perf_n += 1
		if _perf_n >= 120:
			var s := "PERF"
			for k in _pz.keys():
				s += " %s=%.2f" % [k, _pz[k] / 120000.0]
			printerr(s)
			_perf_mallas()
			_pz.clear()
			_perf_n = 0

	for tr in _test_rompe:   # TODO-TESTEO: PYC_ROMPE="id:segundo,…" arranca piezas del primer jugador ("rueda0"… quita una rueda)
		if str(tr).begins_with("pajaro:"):
			if int(tiempo * 30.0) == int(float(str(tr).split(":")[1]) * 30.0):
				jugadores_coches[0].danar(1.6)
				jugadores_coches[0].pupa = 9.0
				jugadores_coches[0].danar(1.0)
			continue
		var q := str(tr).split(":")
		if absf(tiempo - float(q[1])) < dt * 0.6 and corriendo:
			var cj: CocheSim = jugadores_coches[0]
			if q[0].begins_with("rueda"):
				cj.ruedas_dano[int(q[0].substr(5))] = 1.0
				cj.ruedas_fuera[int(q[0].substr(5))] = true
				cj.cola_rotas.append(q[0])
			elif q[0] == "fuego":
				cj.fuego_t = 6.0
			elif q[0] == "volcar":
				cj.volcar()
			elif q[0] == "lanzar":
				cj.lanzar(Vector3(0, 9, 0), Vector3.ZERO)
			else:
				cj.perder(q[0])
			cj.golpe = 0.7
			cj.golpe_dir = cj.adelante()
	if _test_apreton and int(tiempo) != int(tiempo - dt):   # TODO-TESTEO
		_medir_apreton()

	if _test_traza and corriendo and int(tiempo * 2.0) != int((tiempo - dt) * 2.0) and not jugadores_coches.is_empty():   # TODO-TESTEO
		var tz: CocheSim = jugadores_coches[0]
		if fmod(tiempo, 10.0) < 0.55:
			var avs: Array = []
			var parados := {}
			for cq: CocheSim in coches:
				avs.append(cq.avance)
				if absf(cq.vf) < 2.0:
					var kq := int(cq.avance / 25.0) * 25
					parados[kq] = int(parados.get(kq, 0)) + 1
			for cq: CocheSim in coches:
				if absf(cq.vf) < 2.0 and tiempo > 40.0 and not (terreno.ruta.ciudad.is_empty() and terreno.ruta.gruta.is_empty()):
					var en_g := terreno.ruta.ciudad.is_empty() and not terreno.ruta.gruta.is_empty()
					var mm := float(terreno.ruta.gruta["a0"]) + 90.0 if en_g else float(terreno.ruta.ciudad["a0"]) + 112.0
					printerr("  QUIETO x=%.1f z=%.1f giro=%.0f volc=%.1f gas=%.1f motor=%s sem=%.1f sd=%.1f atasc=%s" % [cq.lateral, cq.avance - mm, rad_to_deg(wrapf(cq.yaw - terreno.ruta.rumbo(mm), -PI, PI)), cq.volcado_t, cq.gas, cq.motor_on, cq.semi, (Gruta.pared(cq.lateral, cq.avance - mm) if en_g else Ciudad.pared(cq.lateral, cq.avance - mm)).x, cq.atascado()])
			var por := {}
			for cq: CocheSim in coches:
				if absf(cq.vf) < 2.0:
					var pq := "volcado" if cq.volcado_t > 0.0 else ("sin_gas" if cq.combustible <= 0.0 else ("motor_off" if not cq.motor_on else ("sin_ruedas" if cq.planas() > 1 else "otro")))
					por[pq] = int(por.get(pq, 0)) + 1
			printerr("PARADOS ", por)
			var perdidos := 0
			var arriba := 0
			var saltos := 0
			for cq: CocheSim in coches:
				var ztq := cq.avance - float(terreno.torre.get("M", 1e9))
				if cq.torre_fase == 1:
					arriba += 1 if ztq > Torre.Z_GIRO + 815.0 else 0
					perdidos += 1 if absf(cq.pos.y - Torre.suelo(ztq)) > 14.0 and cq.via < 0 else 0
				saltos += 1 if cq.torre_fase >= 2 else 0
			if not terreno.torre.is_empty():
				printerr("TORRE perdidos=%d salas=%d han_saltado=%d" % [perdidos, arriba, saltos])
			avs.sort()
			printerr("PELOTON t=%.0f min=%d q25=%d med=%d q75=%d max=%d parados=%s" % [tiempo, avs[0], avs[avs.size() / 4], avs[avs.size() / 2], avs[avs.size() * 3 / 4], avs[-1], parados])
		printerr("LAT yr=%.4f tromp=%.3f gv=%.4f dano=%s l=%.2f dyaw=%.4f vlat=%.2f" % [tz.yaw_rate, tz.trompo, tz.giro_via, tz.ruedas_dano, tz.lateral, wrapf(tz.yaw - terreno.ruta.rumbo(tz.avance), -PI, PI), tz.vel.dot(tz.izquierda())])
		printerr("TRAZA y=%.1f t=%.1f v=%.1f alto=%.2f elev=%.2f y.y=%.2f volc=%.1f vueltas=%d comb=%.1f/%.0f av=%.0f puesto=%d reb=%.1f coh=%s zona=%d %s" % [tz.pos.y - (Terreno.Costa.YR[Terreno.Costa.u_i] if terreno.costa and Terreno.Costa.donde(tz.pos.x, tz.pos.z) else 0.0), tiempo, tz.vf, tz.pos.y - terreno.altura(tz.pos.x, tz.pos.z, tz.pos.y), tz.elev, tz.base.y.y, tz.volcado_t, tz.vueltas_dadas, tz.combustible, tz.st["deposito"], tz.avance, tz.puesto, tz.rebobina_t, tz.cohete_on, tz._suelo_tipo, tz.aviso])
	_orden_t -= dt
	if _orden_t <= 0.0:
		_orden_t = 0.25
		_ordenar()


func _medir_apreton() -> void:   # TODO-TESTEO: cómo de juntos van
	var sv := 0.0
	var sp := 0.0
	var pegados := 0
	var volc := 0
	for c: CocheSim in ia:
		var dm := INF
		for o: CocheSim in coches:
			if o != c:
				dm = minf(dm, c.pos.distance_to(o.pos))
		sv += dm
		sp += c.progreso
		pegados += 1 if dm < 4.5 else 0
		volc += 1 if c.volcado_t > 0.0 else 0
	var j: CocheSim = jugadores_coches[0]
	printerr("APRETON t=%d vecino=%.1f pegados=%d a20m=%d progreso=%.0f volcados=%d puesto=%d" % [int(tiempo), sv / ia.size(), pegados, _vecinos(j, 20.0, 0), sp / ia.size(), volc, j.puesto])
	if int(tiempo) >= int(_duracion) - 1:
		for cj: CocheSim in jugadores_coches:
			printerr("ROTAS j%d %s ruedas=%s fuera=%s vuelcos=%d prog=%.0f" % [cj.jugador, cj.rotas, cj.ruedas_dano.map(func(x): return snappedf(x, 0.01)), cj.ruedas_fuera, cj.vueltas_dadas, cj.progreso])


const ALTO_PUERTA := 34.0          # más arriba, lo que hay es muro


## Metro del recorrido, lateral e índice de quien está subiendo la torre (o a punto de entrar, o cayendo desde arriba). INF = no toca
func _en_torre(c: CocheSim) -> Vector3:
	c.curva_via = 0.0
	c.giro_via = 0.0
	c.cuesta_k = 1.0
	c.gasto_k = DURACION / _duracion
	var tt := terreno.torre
	var M := float(tt["M"])
	var q := Torre.planta(tt, c.pos.x, c.pos.z)
	if c.torre_fase == 0 and c.avance > M + Torre.Z_CARA + 60.0 and c.avance < M + Torre.Z_SALTO and Vector2(q.x - Torre.CX, q.y - Torre.CZ).length() < Torre.RI:
		c.torre_fase = 1          # aparece ya dentro
	if c.torre_fase == 0:
		if c.avance < float(tt["a0"]) - 150.0 or c.avance > M + 2.0 * Torre.Z_CARA or q.y < -150.0 or absf(q.x) > 1200.0:
			return Vector3(INF, 0, 0)
		if q.y > Torre.Z_CARA - 3.0 and absf(q.x) < Torre.ancho(Torre.Z_CARA) + 6.0 and q.y < Torre.Z_CARA + 60.0 and c.pos.y < Torre.YB + ALTO_PUERTA:
			c.torre_fase = 1
		var z0 := minf(q.y, Torre.Z_CARA - 1.0)
		return Vector3(M + z0, q.x, terreno.ruta.indice(M + z0))
	if c.torre_fase == 2:
		var z2 := Torre.Z_SALTO + maxf(0.0, q.y - Torre.ZP_SALTO)
		if z2 > Torre.LARGO - 40.0:
			c.torre_fase = 3
		return Vector3(M + z2, q.x - Torre.X_SALTO, terreno.ruta.indice(M + z2))
	# dentro
	if c.via >= 0:
		c.gasto_k *= 0.6
		return Vector3(c.avance, c.lateral, c.ruta_idx)
	var zt := c.avance - M
	var lat := c.lateral
	var h := Torre.piso(tt, c.pos.x, c.pos.z, c.pos.y)
	if h > -INF and Torre._pieza >= 0 and absf(Torre._zt - zt) < 90.0 and c.rebobina_t <= 0.0:
		zt = Torre._zt
		lat = Torre._lat
	elif q.y > Torre.ZP_SALTO - 2.0 and c.pos.y > 700.0 or zt > Torre.Z_SALTO - 8.0:
		# se acabó el puente: ¡a volar!
		c.torre_fase = 2
		if not c.remoto:
			c.cae = true
			c.via_t = 0.0
			c.via_l = 0.0
			c.via_yaw = 0.0
			if c.es_jugador:
				c.avisar("¡AL VACÍO!", 1.6)
		return Vector3(M + Torre.Z_SALTO, q.x - Torre.X_SALTO, terreno.ruta.indice(M + Torre.Z_SALTO))
	elif c.remoto or c.rebobina_t > 0.0 or c.en_suelo or c.pos.y < Torre.suelo(zt) - 12.0:
		# ha perdido el hilo (rebobinado, tele-transporte, o es un coche de otro que va por una vía)
		if Torre.busca(tt, c.pos) < 90.0 or not c.remoto:
			zt = Torre._zt
			lat = clampf(Torre._lat, -9.0, 9.0)
			if not c.remoto and c.rebobina_t <= 0.0 and Torre.via_en(zt) < 0:
				var p := Torre.mundo(tt, _planta_de(zt, lat))
				c.pos = Vector3(p.x, Torre.suelo(zt) + 0.4, p.y)
	elif Torre.busca(tt, c.pos) < 90.0:
		# va por el aire y se ha salido de la pista: hay muro, así que se queda en su carril
		zt = Torre._zt
		var wa := maxf(1.0, Torre.ancho(zt) - c.radio_c)
		lat = clampf(Torre._lat, -wa, wa)
		if Torre.via_en(zt) < 0:
			var pa := Torre.mundo(tt, _planta_de(zt, lat))
			c.pos.x = pa.x
			c.pos.z = pa.y
			var da := terreno.ruta.dirs[terreno.ruta.indice(M + zt)]
			var va := c.vel.x * da.x + c.vel.z * da.y
			c.vel.x = da.x * va
			c.vel.z = da.y * va
	if not c.remoto and c.rebobina_t <= 0.0:
		var k := Torre.via_en(zt)
		if k >= 0:
			var vk: Dictionary = Torre.vias[k]
			if zt > float(vk["z0"]) + float(vk["L"]) - 8.0:
				zt = float(vk["z0"]) + float(vk["L"]) + 0.1          # acaba de salir de ella
			else:
				c.Vias.entra(c, tt, k, zt)
				zt = float(vk["z0"]) + c.via_s
	if Torre._pieza >= 0 and c.via < 0:
		var pz: Dictionary = Torre.piezas[Torre._pieza]
		if int(pz["t"]) == 1:
			c.curva_via = 1.0 / float(pz["R"])
			c.dir_via = terreno.ruta.dirs[terreno.ruta.indice(M + zt)]
	if zt > Torre.Z_GIRO:
		c.cuesta_k = 0.22
		c.gasto_k *= 0.75
	if c.es_jugador:          # altímetro: un aviso cada 100 m de subida
		var piso_m := int((c.pos.y - Torre.YB) / 100.0)
		if piso_m > c.metros_torre and piso_m < 10:
			c.metros_torre = piso_m
			c.avisar("%d METROS" % (piso_m * 100), 1.1)
	return Vector3(M + zt, lat, terreno.ruta.indice(M + zt))


func _planta_de(zt: float, lat: float) -> Vector2:
	var i := clampi(int(zt / 5.0), 0, Torre.planta_ruta.size() / 2 - 1)
	var d := Torre.planta_ruta[i * 2 + 1]
	return Torre.planta_ruta[i * 2] + d * fmod(zt, 5.0) + Vector2(d.y, -d.x) * lat


## Proyecta el coche sobre la ruta y le empuja de vuelta si se aleja demasiado
func _ruta(c: CocheSim) -> void:
	var r := _en_torre(c) if not terreno.torre.is_empty() and c.torre_fase < 3 else Vector3(INF, 0, 0)
	if terreno.tumba != null:
		r = terreno.tumba.proyecta(c)
	elif r.x == INF:
		r = terreno.ruta.proyectar(c.pos.x, c.pos.z, c.ruta_idx)
	c.avance = r.x
	c.lateral = r.y
	c.ruta_idx = int(r.z)
	c.progreso = c.avance - c.avance_salida
	if _meta < INF:
		if terreno.tumba == null and c.llegada < 0.0 and c.avance >= _meta and estado == "corriendo":
			_llega(c)
		c.progreso = minf(c.progreso, _meta - c.avance_salida)
	if c.es_jugador:
		c.cobra_pasaje(1.0, 1.0 / Engine.physics_ticks_per_second)
	if c.es_jugador and _log_tramo and Engine.get_physics_frames() % 15 == 0:   # TODO-TESTEO
		printerr("JUG av=%.0f v=%.1f temp=%.2f atasco=%.2f hund=%.2f gas=%.1f motor=%s comb=%.1f s=%.2f %s" % [c.avance, c.vf, c.temp, c.atasco, c.hundido, c.gas, c.motor_on, c.combustible, c.en_arena, "VOLCADO" if c.volcado_t > 0.0 else ""])
	if c.es_jugador:
		var tr := terreno.tramos.tramo_en(c.avance + 60.0)
		var ti := terreno.tramos.lista.find(tr) if not tr.is_empty() else -1
		if ti >= 0 and ti != c.tramo_visto:
			c.tramo_visto = ti
			c.avisar(Tramos.NOMBRES[int(tr["tipo"])], 1.6)
		if not tr.is_empty() and int(tr["tipo"]) == Tramos.ACANTILADO and not c.aviso_grieta:
			if c.avance > float(tr["ac"]) - 170.0:
				c.aviso_grieta = true
				c.avisar("¡PRECIPICIO!  salta por la duna o cruza el puente", 2.2)
	if not c.remoto:
		_caida_cornisa(c)
	if terreno.costa and c.es_jugador and not c.remoto:
		var zc := int(Terreno.Costa.zi[Terreno.Costa.fila(terreno.ruta, c.avance - 40.0)])
		if zc != c.tramo_visto and c.avance > 45.0:
			c.tramo_visto = zc
			c.avisar(Terreno.Costa.avisos()[zc], 1.8)
	if not c.remoto and absf(c.lateral) > Terreno.BORDE and terreno.tumba == null:
		var t := terreno.ruta.direccion(c.avance)
		var izq := Vector3(t.y, 0, -t.x)
		c.vel -= izq * signf(c.lateral) * 8.0 * get_physics_process_delta_time()
		if c.es_jugador and c.aviso_t <= 0.0:
			c.avisar("¡Te sales de la ruta!", 0.8)


## La meta de la ruta de ida: se apunta la hora y el coche se va parando solo. Cuando han llegado todos los humanos, se acaba
var _meta := INF
var _llegados := 0
var _fin_t := -1.0

func _llega(c: CocheSim) -> void:
	c.llegada = tiempo
	_llegados += 1
	if not c.es_jugador:
		return
	c.avisar("¡META!  %dº" % _llegados, 4.0)
	for q: CocheSim in jugadores_coches:
		if q.llegada < 0.0:
			return
	_fin_t = 2.6


func _frena_en_meta(dt: float) -> void:
	for c: CocheSim in coches:
		if c.llegada < 0.0 or c.remoto:
			continue
		var pasa := c.avance - _meta - 300.0          # al fondo hay una pared
		if pasa > 0.0:
			var d := terreno.ruta.direccion(c.avance)
			c.pos.x -= d.x * pasa
			c.pos.z -= d.y * pasa
			var vd := maxf(0.0, c.vel.x * d.x + c.vel.z * d.y)
			c.vel.x -= d.x * vd * 1.2
			c.vel.z -= d.y * vd * 1.2
		c.gas = 0.0
		c.freno = 0.7
		c.disparar = false
		var k := exp(-1.0 * dt)
		c.vel.x *= k
		c.vel.z *= k
	if _fin_t > 0.0 and rol != "cliente":
		_fin_t -= dt
		if _fin_t <= 0.0:
			_terminar()


func _ordenar() -> void:
	clasificacion = coches.duplicate()
	if terreno.tumba != null and terreno.tumba.es_marea:
		clasificacion.sort_custom(func(a, b): return terreno.tumba.nota(a) > terreno.tumba.nota(b))
	elif _meta < INF:          # primero los que ya han llegado, por orden de llegada
		clasificacion.sort_custom(func(a, b): return (a.llegada < b.llegada if b.llegada >= 0.0 else true) if a.llegada >= 0.0 else (false if b.llegada >= 0.0 else a.progreso > b.progreso))
	else:
		clasificacion.sort_custom(func(a, b): return a.progreso > b.progreso)
	for i in clasificacion.size():
		clasificacion[i].puesto = i + 1
		# rebufo: justo detrás de otro coche (lo aprovecha quien lleva piezas de rebufo)
		var c: CocheSim = clasificacion[i]
		c.en_rebufo = false
		if i > 0:
			var de: CocheSim = clasificacion[i - 1]
			c.en_rebufo = de.progreso - c.progreso < 14.0 and absf(de.lateral - c.lateral) < 3.5


func _apunta(c: CocheSim, x: float, z: float) -> void:
	var clave := Vector2i(int(floor(x / CELDA)), int(floor(z / CELDA)))
	if _rejilla.has(clave):
		if not _rejilla[clave].has(c):
			_rejilla[clave].append(c)
	else:
		_rejilla[clave] = [c]


const VECINAS := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1)]

## Cada coche es una cápsula tumbada con su largo y su ancho de verdad (antes un círculo igual para todos: los largos se atravesaban)
func _choques() -> void:
	_rejilla.clear()
	var en_via: Array = []
	for c: CocheSim in fisicos:
		if c.llegada >= 0.0 and terreno.tumba != null and not terreno.tumba.es_momia:          # ya va por el techo
			continue
		if c.via >= 0 or c.cae:
			if c.via >= 0 and not c.remoto:
				en_via.append(c)
			continue          # por la pared: se miran entre ellos en llano
		if c.semi < 2.2:
			_apunta(c, c.pos.x, c.pos.z)
		else:
			# camiones, trenes, autobuses: ocupan varias casillas
			var n0 := int(ceil(c.semi * 2.0 / 4.0))
			for k in n0 + 1:
				var u := lerpf(-c.semi, c.semi, float(k) / n0)
				_apunta(c, c.pos.x + c.base.z.x * u, c.pos.z + c.base.z.z * u)
	for i in en_via.size():
		var a: CocheSim = en_via[i]
		for k in range(i + 1, en_via.size()):
			var b: CocheSim = en_via[k]
			if a.via != b.via or absf(a.via_s - b.via_s) > a.semi + b.semi + 1.4 or str(Torre.vias[a.via]["nom"]) in ["montacargas", "cañón"]:
				continue
			var dl := b.via_p.x - a.via_p.x
			var junto := a.radio_c + b.radio_c
			if absf(dl) >= junto or absf(a.via_p.y - b.via_p.y) > 2.0:
				continue
			var em := (junto - absf(dl)) * 0.5
			var sg := 1.0 if dl >= 0.0 else -1.0
			a.via_p.x -= sg * em * 0.5
			b.via_p.x += sg * em * 0.5
			a.via_v.x -= sg * 1.5
			b.via_v.x += sg * 1.5
			if absf(a.via_s - b.via_s) > (a.semi + b.semi) * 0.7:          # por detrás: se pasan la velocidad
				var va := a.via_v.z
				a.via_v.z = lerpf(va, b.via_v.z, 0.6)
				b.via_v.z = lerpf(b.via_v.z, va, 0.6)
	for clave: Vector2i in _rejilla.keys():
		var aqui: Array = _rejilla[clave]
		for ve: Vector2i in VECINAS:
			var lista: Array = aqui
			if ve != Vector2i.ZERO:
				var otra = _rejilla.get(clave + ve)
				if otra == null:
					continue
				lista = otra
			for c0: CocheSim in aqui:
				for o0: CocheSim in lista:
					if o0 == c0 or (ve == Vector2i.ZERO and o0.id < c0.id):
						continue
					var c := c0 if c0.id < o0.id else o0
					var o := o0 if c0.id < o0.id else c0
					if _tick % 2 == 1 and not c.es_jugador and not o.es_jugador and c.cada_lod > 3:
						continue
					var min_d := c.radio_c + o.radio_c
					var dx := o.pos.x - c.pos.x
					var dz := o.pos.z - c.pos.z
					var lejos := min_d + c.semi + o.semi
					if dx * dx + dz * dz >= lejos * lejos or absf(o.pos.y - c.pos.y) > maxf(1.6, min_d * 0.9):
						continue
					# el que vuela pasa por encima; el que viaja en el tiempo no choca con nadie
					if absf(o.elev - c.elev) > 1.9 or c.rebobina_t > 0.0 or o.rebobina_t > 0.0 or c.atraviesa() or o.atraviesa():
						continue
					if bool(c.st.get("mini", false)) != bool(o.st.get("mini", false)):          # el de plástico pasa por debajo
						continue
					# puntos más cercanos de los dos ejes: t en el de c, w en el de o
					var ux := c.base.z.x
					var uz := c.base.z.z
					var wx := o.base.z.x
					var wz := o.base.z.z
					var b0 := ux * wx + uz * wz
					var d0 := ux * dx + uz * dz
					var e0 := wx * dx + wz * dz
					var den := 1.0 - b0 * b0
					var tc := clampf((d0 - b0 * e0) / den, -c.semi, c.semi) if den > 0.02 else clampf(d0 * 0.5, -c.semi, c.semi)
					var tw := clampf(tc * b0 - e0, -o.semi, o.semi)
					tc = clampf(tw * b0 + d0, -c.semi, c.semi)
					dx += wx * tw - ux * tc
					dz += wz * tw - uz * tc
					var d2 := dx * dx + dz * dz
					if d2 >= min_d * min_d:
						continue
					if c.remoto and o.remoto:
						continue
					var d := sqrt(d2)
					var n := Vector3(dx / d, 0, dz / d) if d > 0.001 else Vector3(1, 0, 0)
					if terreno.neon and not (o.familia >= 0 and (o.familia == c.id or o.familia == c.familia)):
						_choque_neon(c, o, n, min_d - d)
						continue
					var kc := 0.0 if c.remoto else (1.0 if o.remoto else 0.5)
					var ko := 0.0 if o.remoto else (1.0 if c.remoto else 0.5)
					if o.familia >= 0 and (o.familia == c.id or o.familia == c.familia):          # los de la misma cuña no se hacen daño: se apartan
						c.pos -= n * (min_d - d) * (0.5 if c.familia >= 0 else 0.0)
						o.pos += n * (min_d - d) * (0.5 if c.familia >= 0 else 0.8)
						continue
					var meter := maxf(0.0, min_d - d - 0.02) * 0.8
					c.pos -= n * meter * kc
					o.pos += n * meter * ko
					var rel := (o.vel - c.vel).dot(n)
					# el golpe en una punta hace girar el coche
					if rel < -2.0:
						var gc := (ux * n.z - uz * n.x) * tc
						var go := (wx * n.z - wz * n.x) * tw
						if kc > 0.0 and c.en_suelo:
							c.trompo = clampf(c.trompo + gc * -rel * 0.028 * minf(2.0, float(o.st["masa"]) / float(c.st["masa"])), -1.0, 1.0)
						if ko > 0.0 and o.en_suelo:
							o.trompo = clampf(o.trompo - go * -rel * 0.028 * minf(2.0, float(c.st["masa"]) / float(o.st["masa"])), -1.0, 1.0)
					# choque fuerte: puede romper una rueda del lado del golpe o agujerear el depósito
					if rel < -6.0:
						var fuerza := (-rel - 6.0) / 6.0
						# cuernos de toro: el que los lleva hace más daño al otro
						if kc > 0.0:
							c.danar(fuerza * float(o.st.get("dano_k", 1.0)), n, 1.0 if c.es_jugador else 0.35)
						if ko > 0.0:
							o.danar(fuerza * float(c.st.get("dano_k", 1.0)), -n, 1.0 if o.es_jugador else 0.35)
						c.golpe = maxf(c.golpe, clampf(fuerza, 0.2, 1.0))
						o.golpe = maxf(o.golpe, clampf(fuerza, 0.2, 1.0))
						c.golpe_dir = n
						o.golpe_dir = -n
					# ruedas con pinchos: roce de lado = rueda del otro reventada
					for par in [[c, o, n], [o, c, -n]]:
						var a: CocheSim = par[0]
						var b2: CocheSim = par[1]
						var nn: Vector3 = par[2]
						if bool(a.st.get("pincha", false)) and not b2.remoto and absf(nn.dot(a.izquierda())) > 0.55 and not bool(b2.st.get("sin_ruedas", false)):
							var izq_b := nn.dot(b2.izquierda()) < 0.0
							var k := (0 if nn.dot(b2.adelante()) < 0.0 else 2) + (0 if izq_b else 1)
							if float(b2.ruedas_dano[k]) < 1.0:
								b2.ruedas_dano[k] = 1.0
					# parachoques remolcador: al que alcanzas corriendo lo levantas
					for par2 in [[c, o, n], [o, c, -n]]:
						var a2: CocheSim = par2[0]
						var b3: CocheSim = par2[1]
						var nn2: Vector3 = par2[2]
						if bool(a2.st.get("rampa", false)) and not b3.remoto and b3.en_suelo and nn2.dot(a2.adelante()) > 0.6:
							var rel_f := (a2.vel - b3.vel).dot(a2.adelante())
							if rel_f > 5.0:
								var lado := a2.izquierda() * (1.0 if randf() < 0.5 else -1.0)
								b3.lanzar(Vector3(0, 6.0 + rel_f * 0.35, 0) + lado * rel_f * 0.4 - a2.adelante() * rel_f * 0.3,
									Vector3(randf_range(-3, 3), randf_range(-2, 2), randf_range(-3, 3)), "¡TE HAN LEVANTADO!")
					# colchones: el que los lleva no pierde velocidad y al otro lo manda rebotado (o sale él disparado si le dan por detrás)
					if rel < -1.2 and (bool(c.st.get("rebota", false)) or bool(o.st.get("rebota", false))):
						for par3 in [[c, o, n], [o, c, -n]]:
							var a3: CocheSim = par3[0]
							var b4: CocheSim = par3[1]
							var nn3: Vector3 = par3[2]
							if not bool(a3.st.get("rebota", false)):
								continue
							var f3 := minf(26.0, -rel)
							if nn3.dot(a3.adelante()) > 0.35:
								if not b4.remoto:
									b4.vel += nn3 * f3 * 0.9
									if f3 > 9.0 and b4.en_suelo:
										b4.lanzar(Vector3(0, 3.0 + f3 * 0.15, 0), Vector3.ZERO, "¡BOING!")
							elif not a3.remoto:
								a3.vel -= nn3 * f3 * 0.9
							if not a3.remoto:
								a3.boing()
						continue
					if rel < 0.0:
						var mc: float = c.st["masa"]
						var mo: float = o.st["masa"]
						var imp := -rel * 1.3 / (mc + mo)
						# pala quitanieves / cuernos: empujas más de lo que te empujan
						var pc := float(c.st.get("choque", 1.0))
						var po := float(o.st.get("choque", 1.0))
						# (los camioncitos del trío van cargados hasta arriba: un empujón no los manda a la cuneta)
						if c.trio != null or c.familia >= 0:
							kc *= 0.4
						if o.trio != null or o.familia >= 0:
							ko *= 0.4
						# (con tope: dos piezas de empujar juntas mandaban al otro a 500 km/h)
						c.vel -= n * minf(28.0, imp * mo * kc * 2.0 * clampf(po / pc, 0.2, 4.0))
						o.vel += n * minf(28.0, imp * mc * ko * 2.0 * clampf(pc / po, 0.2, 4.0))
						# rozarse también frena: chapa contra chapa
						var tg := Vector3(-n.z, 0, n.x)
						var roce := clampf((o.vel - c.vel).dot(tg) * 0.12, -1.6, 1.6)
						if kc > 0.0:
							c.vel += tg * roce * kc * 2.0 * mo / (mc + mo)
						if ko > 0.0:
							o.vel -= tg * roce * ko * 2.0 * mc / (mc + mo)
						if rel < -8.0:
							_encontronazo(c, o, n, -rel, mo / mc, kc > 0.0)
							_encontronazo(o, c, -n, -rel, mc / mo, ko > 0.0)


## Quitamiedos del valle: no se atraviesan ni a empujones, ni saltando, ni a 500 km/h
## En el circuito se empujan y siguen: nada de vuelcos ni de frenazos en seco
func _choque_neon(c: CocheSim, o: CocheSim, n: Vector3, mete: float) -> void:
	var mc := c.masa_kg()
	var mo := o.masa_kg()
	var kc := 0.0 if c.remoto else (1.0 if o.remoto else clampf(mo / (mc + mo), 0.12, 0.88))
	var ko := 0.0 if o.remoto else (1.0 if c.remoto else 1.0 - clampf(mo / (mc + mo), 0.12, 0.88))
	var lado := 1.0 if absf(n.x) > 0.25 else 0.0
	c.pos -= n * mete * kc * 0.7
	o.pos += n * mete * ko * 0.7
	if lado == 0.0:          # de frente contra la trasera: se abre hacia el lado que tenga más cerca
		var sg := signf(o.pos.x - c.pos.x + 0.01 * (c.id - o.id))
		c.vel.x -= sg * 2.2 * kc
		o.vel.x += sg * 2.2 * ko
	var rel := (o.vel - c.vel).dot(n)
	if rel >= 0.0:
		return
	var im := -rel * (1.25 if lado > 0.0 else 1.05)
	c.vel -= n * im * kc
	o.vel += n * im * ko
	var fuerte := -rel
	if fuerte > 5.0:
		for q: CocheSim in [c, o]:
			if not q.remoto:
				q.golpe = maxf(q.golpe, clampf(fuerte / 30.0, 0.12, 0.7))
				q.danar(clampf((fuerte - 8.0) / 22.0, 0.0, 0.8), n if q == o else -n, 0.2)
		if _t_chispa <= 0.0 and _cerca_camara(c.pos, 60.0):
			_t_chispa = 0.08
			_echar_chispas(c.pos + n * c.radio_c + Vector3(0, 0.7, 0))


## La isla: barandillas, muros y casas a los lados (por dentro, macizos) y el mar, que frena y te devuelve a la arena
func _rail_costa(dt: float) -> void:
	_t_chispa -= dt
	var K := Terreno.Costa
	for c: CocheSim in fisicos:
		if c.remoto or c.rebobina_t > 0.0 or c.golf != null and c.golf.fase != "libre":
			continue
		# palmeras, farolas, macetas, casetas: redondas, se resbala por el lado
		var cerca = terreno.postes.get(Vector2i(int(floor(c.pos.x / Terreno.TAM_TROZO)), int(floor(c.pos.z / Terreno.TAM_TROZO))))
		if cerca != null and c.fantasma_t <= 0.0 and c.pos.y < terreno.altura(c.pos.x, c.pos.z) + 5.0:
			for e: PackedFloat32Array in cerca:
				var dx := c.pos.x - e[0]
				var dz := c.pos.z - e[1]
				var u := clampf(-(dx * c.base.z.x + dz * c.base.z.z), -c.semi, c.semi)          # el punto del coche más cercano al poste
				dx += c.base.z.x * u
				dz += c.base.z.z * u
				var r := e[2] + c.radio_c * 0.75
				var d2 := dx * dx + dz * dz
				if d2 >= r * r or d2 < 0.0001:
					continue
				var dd := sqrt(d2)
				dx /= dd
				dz /= dd
				c.pos.x += dx * (r - dd)
				c.pos.z += dz * (r - dd)
				var vp := c.vel.x * dx + c.vel.z * dz
				if vp < 0.0:
					c.vel.x -= dx * vp * 1.2
					c.vel.z -= dz * vp * 1.2
					# de morro: el coche se va hacia el lado que tenga más fácil
					var sg := 1.0 if dx * c.base.z.z - dz * c.base.z.x > 0.0 else -1.0
					c.yaw += sg * minf(0.06, 0.02 - vp * 0.002)
					if vp < -8.0:
						c.danar((-vp - 8.0) * 0.05, Vector3(-dx, 0, -dz), 0.2)
						c.golpe = maxf(c.golpe, clampf(-vp / 22.0, 0.25, 1.0))
						c.golpe_dir = Vector3(-dx, 0, -dz)
						if _t_chispa <= 0.0 and _cerca_camara(c.pos, 45.0):
							_t_chispa = 0.09
							_echar_chispas(Vector3(e[0], c.pos.y + 0.8, e[1]))
		var en_carretera := K.donde(c.pos.x, c.pos.z)
		if c.pos.y < 0.25 and terreno.altura(c.pos.x, c.pos.z) < -0.05:
			# al mar: salpicón, y si no es la orilla de una playa, la grúa lo devuelve a la carretera
			if c.mojado_t <= 0.0 and _cerca_camara(c.pos, 90.0):
				_saltar_trozos(c.pos + Vector3(0, 0.6, 0), Vector3(c.vel.x * 0.4, 7.0, c.vel.z * 0.4), 14, Color(0.86, 0.96, 1.0))
				c.suena("salpica", 1.0)
			c.mojado_t += dt
			var playa: bool = en_carretera and K.agua[K.u_i] < 900.0 and K.u_l > 0.0
			if c.mojado_t > (12.0 if bool(c.st.get("barco", false)) or bool(c.st.get("flota", false)) else (7.0 if playa else 1.1)):
				if c.trio != null or c.familia >= 0:          # al fondo: este ya no vuelve
					c.revienta = true
					c.mojado_t = 0.0
					continue
				_a_la_carretera(c)
				continue
		else:
			c.mojado_t = maxf(0.0, c.mojado_t - dt * 2.0)
		# acelerando a fondo y sin moverse (en un terraplén, contra algo): a los pocos segundos viene la grúa
		if c.gas > 0.5 and c.motor_on and absf(c.vf) < 1.6 and c.volcado_t <= 0.0 and c.parado_t <= 0.0 and c.hielo_t <= 0.0 and c.rezo_t <= 0.0 and tiempo > 6.0:
			c.varado_t += dt
			if c.varado_t > 4.5:
				_a_la_carretera(c)
				continue
		else:
			c.varado_t = maxf(0.0, c.varado_t - dt * 2.0)
		if en_carretera and K.cual >= 1:
			_bajo_techo_ruta(c, dt)
		if not en_carretera:
			# por el medio de la isla no se ataja, ni volando ni en modo fantasma
			_a_la_carretera(c)
			continue
		var i := K.u_i
		var l := K.u_l
		# mar adentro no se va nadie
		var fondo := l - K.agua[i]
		if fondo > 0.0:
			var tm := K.TG[i]
			c.vel.x -= tm.y * (6.0 + fondo * 2.0) * dt
			c.vel.z += tm.x * (6.0 + fondo * 2.0) * dt
			c.vel.x *= exp(-1.2 * dt)
			c.vel.z *= exp(-1.2 * dt)
			if fondo > 14.0:
				c.pos.x -= tm.y * (fondo - 14.0)
				c.pos.z += tm.x * (fondo - 14.0)
			if c.es_jugador and c.aviso_t <= 0.0:
				c.avisar("¡AL AGUA!", 0.8)
		var lado := 1.0 if l > 0.0 else -1.0
		var lim := K.izq[i] if l > 0.0 else -K.der[i]
		var t := K.TG[i]
		if lim > 74.0:
			# campo abierto (el desierto): hay sitio de sobra, pero más allá te va devolviendo y al final no pasas
			var pasa := absf(l) - (K.CAMPO if l < 0.0 else K.CAMPO + 10.0)
			if pasa <= 0.0:
				continue
			var hx := -t.y * lado
			var hz := t.x * lado
			var va := c.vel.x * hx + c.vel.z * hz          # hacia la carretera
			if va < 14.0:
				var mete := (10.0 + pasa * 4.0) * dt
				c.vel.x += hx * mete
				c.vel.z += hz * mete
			if pasa > 14.0:
				c.pos.x += hx * (pasa - 14.0)
				c.pos.z += hz * (pasa - 14.0)
				if va < 0.0:
					c.vel.x -= hx * va
					c.vel.z -= hz * va
			if absf(c.vf) > 3.0:
				var hacia := atan2(t.x + hx * 0.5, t.y + hz * 0.5)
				c.yaw = lerp_angle(c.yaw, hacia, 1.0 - exp(-1.6 * dt))
			if c.es_jugador and c.aviso_t <= 0.0:
				c.avisar("¡POR AHÍ NO SE ATAJA!", 1.0)
			continue
		var grueso := c.radio_c * 0.9 + 0.12 + c.semi * absf(c.base.z.x * t.y - c.base.z.z * t.x)
		var sale := absf(l) - (lim - grueso)
		if sale <= 0.0:
			continue
		var j := (i + 1) % K.N
		var pend := ((K.izq[j] if l > 0.0 else -K.der[j]) - lim) * 0.2          # la barrera se abre o se cierra
		var iz := Vector2(t.y, -t.x)
		var n := (-iz * lado + t * clampf(pend, -0.6, 0.6)).normalized()
		c.pos.x -= iz.x * lado * sale
		c.pos.z -= iz.y * lado * sale
		var vn := c.vel.x * n.x + c.vel.z * n.y
		if vn < 0.0:
			var fuerte := -vn
			var rebote := 1.12 if c.es_jugador else 1.04
			c.vel.x -= n.x * vn * rebote
			c.vel.z -= n.y * vn * rebote
			var roza := 1.0 - minf(0.1, fuerte * 0.006)
			c.vel.x *= roza
			c.vel.z *= roza
			var a_favor := t if c.vel.x * t.x + c.vel.z * t.y >= 0.0 else -t
			if c.gas > 0.1 and absf(c.vf) < 6.0:
				c.yaw = lerp_angle(c.yaw, atan2(t.x, t.y), 0.05)          # de morro y parado: se va enderezando solo
			elif fuerte > 1.0 and c.vf > 3.0:
				c.yaw = lerp_angle(c.yaw, atan2(a_favor.x, a_favor.y), clampf(fuerte * 0.02, 0.02, 0.25))
			if fuerte > 8.0:
				c.danar((fuerte - 8.0) * 0.06, Vector3(-n.x, 0, -n.y), 0.3)
				c.golpe = maxf(c.golpe, clampf(fuerte / 20.0, 0.25, 1.0))
				c.golpe_dir = Vector3(-n.x, 0, -n.y)
			if fuerte > 2.5 and _t_chispa <= 0.0 and _cerca_camara(c.pos, 45.0):
				_t_chispa = 0.09
				_echar_chispas(c.pos + Vector3(-n.x * c.radio_c, 0.7, -n.y * c.radio_c))


## En la ruta al abismo: los techos paran a los que vuelan, y en las piscinas se chapotea
func _bajo_techo_ruta(c: CocheSim, dt: float) -> void:
	var K := Terreno.Costa
	var te := K.techo[K.u_i]
	if te < 900.0:
		var y := K.YR[K.u_i] + te - minf(3.0, c.alto_total * 0.5)
		if c.pos.y > y:
			c.pos.y = y
			c.vel.y = minf(c.vel.y, 0.0)
	var moja := K.charco() and c.pos.y < K.YR[K.u_i] + 0.5
	if not moja:
		c.charco_t = 0.0
		c.en_charco = false
		return
	var v := Vector2(c.vel.x, c.vel.z).length()
	if c.charco_t <= 0.0:
		c.charco_t = 0.12 + randf() * 0.1
		if v > 5.0 and _cerca_camara(c.pos, 70.0):
			_saltar_trozos(c.pos + Vector3(0, 0.4, 0), Vector3(c.vel.x * 0.45, 3.0 + v * 0.07, c.vel.z * 0.45), 5, Color(0.72, 0.95, 0.96))
			if not c.en_charco:
				c.suena("salpica", 0.8)
		c.en_charco = true
	c.charco_t -= dt
	var k := exp(-0.35 * dt)
	c.vel.x *= k
	c.vel.z *= k


## La grúa: de vuelta al centro de la calzada, parado y mirando hacia delante
func _a_la_carretera(c: CocheSim) -> void:
	c.mojado_t = 0.0
	c.varado_t = 0.0
	var i := Terreno.Costa.fila(terreno.ruta, c.avance)
	var p := terreno.punto(c.avance, Terreno.Costa.carril(i, c.ia_carril))
	c.pos = p + Vector3(0, 1.6, 0)
	c.vel = Vector3.ZERO
	c.vf = 0.0
	c.yaw = terreno.ruta.rumbo(c.avance)
	c.ia_yaw = c.yaw
	c.yaw_rate = 0.0
	c.giro_aire = Vector3.ZERO
	c.base = Basis(Vector3.UP, c.yaw)
	c.normal_suelo = Vector3.UP
	c.volcado_t = 0.0
	c.en_suelo = false
	if c.es_jugador:
		c.avisar("¡LA GRÚA TE SACA!", 1.4)
	if c.rem != null:
		for r in c.rem.todos():
			r._listo = false


func _rail_valle() -> void:
	_t_chispa -= get_physics_process_delta_time()
	var tm := terreno.tramos
	for tr: Dictionary in tm.lista:
		if int(tr["tipo"]) != Tramos.VALLE:
			continue
		var a0 := float(tr["a0"])
		var a1 := float(tr["a1"])
		for c: CocheSim in fisicos:
			if c.remoto or c.avance < a0 or c.avance > a1:
				if c.valle_lado != 0 and (c.avance < a0 - 5.0 or c.avance > a1 + 5.0) and c.valle_a0 == a0:
					c.valle_lado = 0
				continue
			if c.atraviesa():          # el carrito de golf lanzado se los salta
				c.valle_lado = 0
				continue
			var p := terreno.ruta.proyectar(c.pos.x, c.pos.z, c.ruta_idx)
			var m := tm.medio_valle(tr, p.x)
			if m > 1000.0:
				c.valle_lado = 0
				continue
			var al := absf(p.y)
			if c.valle_lado == 0:
				c.valle_lado = 1 if al < m else -1
				c.valle_a0 = a0
			var grueso := c.radio_c * 0.9 + 0.12
			# un coche cruzado ocupa más
			var dirv := terreno.ruta.direccion(p.x)
			grueso += c.semi * absf(c.base.z.x * dirv.y - c.base.z.z * dirv.x)
			var sale := al - (m - grueso) if c.valle_lado > 0 else (m + grueso) - al
			if sale <= 0.0:
				continue
			var izq := Vector2(dirv.y, -dirv.x)
			var lado := signf(p.y)
			if c.valle_lado < 0:
				# se quedó por fuera: puede volver a la carretera saltando por encima (salir, nunca)
				c.valle_lado = 1
				c.pos.x -= izq.x * lado * (sale + grueso * 2.0)
				c.pos.z -= izq.y * lado * (sale + grueso * 2.0)
				c.vel.x -= izq.x * lado * 3.0
				c.vel.z -= izq.y * lado * 3.0
				c.vel.y = 5.0
				c.pos.y += 1.2
				c.en_suelo = false
				continue
			# la normal del rail tuerce con el embudo
			var pend := (tm.medio_valle(tr, p.x + 1.0) - m) if tm.medio_valle(tr, p.x + 1.0) < 1000.0 else 0.0
			var n := (-izq * lado + dirv * pend).normalized() * float(c.valle_lado)
			c.pos.x += -izq.x * lado * sale * c.valle_lado
			c.pos.z += -izq.y * lado * sale * c.valle_lado
			var vn := c.vel.x * n.x + c.vel.z * n.y
			if vn < 0.0:
				var fuerte := -vn
				var rebote := 1.12 if c.es_jugador else 1.05
				c.vel.x -= n.x * vn * rebote
				c.vel.z -= n.y * vn * rebote
				# rozar la chapa frena un poco y echa chispas
				var roza := 1.0 - minf(0.1, fuerte * 0.006)
				c.vel.x *= roza
				c.vel.z *= roza
				# y endereza el coche a lo largo del rail
				var a_favor := dirv if c.vel.x * dirv.x + c.vel.z * dirv.y >= 0.0 else -dirv
				if fuerte > 1.0 and c.vf > 3.0:
					c.yaw = lerp_angle(c.yaw, atan2(a_favor.x, a_favor.y), clampf(fuerte * 0.02, 0.02, 0.25))
				if fuerte > 8.0:
					c.danar((fuerte - 8.0) * 0.06, Vector3(-n.x, 0, -n.y), 0.3)
					c.golpe = maxf(c.golpe, clampf(fuerte / 20.0, 0.25, 1.0))
					c.golpe_dir = Vector3(-n.x, 0, -n.y)
				if fuerte > 2.5 and _t_chispa <= 0.0 and _cerca_camara(c.pos, 45.0):
					_t_chispa = 0.09
					_echar_chispas(c.pos + Vector3(-n.x * c.radio_c, 0.7, -n.y * c.radio_c))


var _t_chispa := 0.0
const Ciudad := preload("res://scripts/Ciudad.gd")
const Gruta := preload("res://scripts/Gruta.gd")
const Torre := preload("res://scripts/Torre.gd")


## Muretes de los viaductos y de la rampa de la torre: un pasillo que sigue a la ruta
func _muros_torre(tr: Dictionary) -> void:
	var cen := Torre.mundo(tr, Vector2(Torre.CX, Torre.CZ))
	for c: CocheSim in fisicos:
		if c.remoto or c.torre_fase > 1 or c.via >= 0 or c.rebobina_t > 0.0:
			continue
		var zt := c.avance - float(tr["M"])
		if c.torre_fase == 0:
			# por fuera, la torre es un muro redondo
			var fu := Vector2(c.pos.x, c.pos.z) - cen
			var dt := fu.length()
			var falta := Torre.RE + 8.0 + c.radio_c + c.semi * 0.6 - dt
			if falta > 0.0 and dt > 1.0 and not (absf(c.lateral) < Torre.ancho(zt) + 1.0 and zt > Torre.Z_CARA - 60.0 and c.pos.y < Torre.YB + ALTO_PUERTA):
				var nf := fu / dt
				c.pos.x += nf.x * falta
				c.pos.z += nf.y * falta
				var vf := c.vel.x * nf.x + c.vel.z * nf.y
				if vf < 0.0:
					c.vel.x -= nf.x * vf * 1.2
					c.vel.z -= nf.y * vf * 1.2
			# y a los lados de la puerta hay dos murallas en embudo: nadie se va por detrás de la torre
			var qe := Torre.planta(tr, c.pos.x, c.pos.z)
			if qe.y > Torre.EMBUDO_Z0 - 140.0 and not (absf(qe.x) < Torre.ancho(Torre.Z_CARA) and qe.y > Torre.Z_CARA - 60.0):
				var lim := Torre.embudo(qe.y) - c.radio_c
				var pasa := absf(qe.x) - lim
				if pasa > 0.0:
					var sg := signf(qe.x)
					var np := Vector2(-sg, -0.9 if qe.y > Torre.EMBUDO_Z0 else 0.0).normalized()
					var nw := Torre.mundo(tr, qe + np) - Vector2(c.pos.x, c.pos.z)
					var mete := minf(pasa * absf(np.x), 0.9)
					c.pos.x += nw.x * mete
					c.pos.z += nw.y * mete
					var ve := c.vel.x * nw.x + c.vel.z * nw.y
					if ve < 0.0:
						c.vel.x -= nw.x * ve * 1.05
						c.vel.z -= nw.y * ve * 1.05
						var tw := Vector2(-nw.y, nw.x)
						if tw.dot(terreno.ruta.direccion(c.avance)) < 0.0:
							tw = -tw
						if absf(c.vf) > 3.0 or c.gas > 0.1:
							c.yaw = lerp_angle(c.yaw, atan2(tw.x, tw.y), clampf(-ve * 0.03, 0.04, 0.25))
						if ve < -8.0:
							c.golpe = maxf(c.golpe, clampf(-ve / 20.0, 0.25, 1.0))
							c.golpe_dir = Vector3(nw.x, 0, nw.y)
			if zt < Torre.Z_CARA - 60.0 or absf(c.lateral) > Torre.ancho(zt) + 6.0:
				continue
		var y := Torre.suelo(zt)
		if zt > Torre.Z_CARA:
			var tope := y + maxf(0.3, Torre.techo(zt) - c.alto_total - c.elev)
			if c.pos.y > tope:
				c.pos.y = tope
				c.vel.y = minf(c.vel.y, 0.0)
		var w := Torre.ancho(zt)
		var dirv := terreno.ruta.direccion(c.avance)
		var sale := absf(c.lateral) + c.radio_c * 0.9 + 0.1 + c.semi * absf(c.base.z.x * dirv.y - c.base.z.z * dirv.x) - w
		if sale <= 0.0:
			continue
		if c.torre_fase == 0:
			sale = minf(sale, 0.7)          # quien llega de lado a la puerta va entrando, sin saltos
		var n := Vector2(-dirv.y, dirv.x) * signf(c.lateral)
		c.pos.x += n.x * sale
		c.pos.z += n.y * sale
		c.lateral -= signf(c.lateral) * sale
		var vn := c.vel.x * n.x + c.vel.z * n.y
		if vn >= 0.0:
			continue
		var fuerte := -vn
		var rebote := 1.12 if c.es_jugador else 1.05
		c.vel.x -= n.x * vn * rebote
		c.vel.z -= n.y * vn * rebote
		var roza := 1.0 - minf(0.1, fuerte * 0.006)
		c.vel.x *= roza
		c.vel.z *= roza
		var a_favor := dirv if c.vel.x * dirv.x + c.vel.z * dirv.y >= -2.0 else -dirv
		if c.vf > 3.0 and fuerte > 1.0 or absf(c.vf) < 3.0 and c.gas > 0.1:
			c.yaw = lerp_angle(c.yaw, atan2(a_favor.x, a_favor.y), clampf(fuerte * 0.02, 0.03, 0.25))
		if fuerte > 8.0:
			c.danar((fuerte - 8.0) * 0.06, Vector3(-n.x, 0, -n.y), 0.3)
			c.golpe = maxf(c.golpe, clampf(fuerte / 20.0, 0.25, 1.0))
			c.golpe_dir = Vector3(-n.x, 0, -n.y)
		if fuerte > 2.5 and _t_chispa <= 0.0 and _cerca_camara(c.pos, 45.0):
			_t_chispa = 0.09
			_echar_chispas(c.pos + Vector3(-n.x * c.radio_c, 0.7, -n.y * c.radio_c))


## Humo y ruido de lo que pasa en la torre: el cañonazo que te sube y el morrazo al caer
func _ver_torre(c: CocheSim, que: String) -> void:
	if not _cerca_camara(c.pos, 260.0):
		return
	armas.boom_visual(-1, c.pos + (Vector3(0, 4, 0) if que == "canonazo" else Vector3(0, 0.5, 0)), true)
	if que == "aterriza" and c.es_jugador:
		c.avisar("¡ENTERO!", 1.4)


## Casas, murallas, pilares, bordes del submundo y paredes de la gruta: no se atraviesan ni saltando ni a 500 km/h
func _muros_ciudad(dt: float) -> void:
	for tr: Dictionary in terreno.tramos.lista:
		if not int(tr["tipo"]) in Tramos.ENTEROS:
			continue
		var G = Tramos.modulo(int(tr["tipo"]))
		if G == Torre:
			_muros_torre(tr)
			continue
		var a0 := float(tr["a0"])
		var a1 := float(tr["a1"])
		var o: Vector2 = tr["o"]
		var ez := terreno.ruta.direccion(tr["M"])          # hacia delante
		var ex := Vector2(ez.y, -ez.x)                      # hacia la izquierda
		for c: CocheSim in fisicos:
			if c.remoto or c.avance < a0 or c.avance > a1 or c.rebobina_t > 0.0:
				continue
			c.clavado = maxf(0.0, c.clavado - dt)
			var zt := c.avance - float(tr["M"])
			if zt > (Ciudad.Z_CAT if G == Ciudad else 0.0) and zt < float(G.Z_BOCA):
				# techo: ni los robots con cohete lo atraviesan
				var tope := terreno.altura(c.pos.x, c.pos.z, c.pos.y) + maxf(0.3, float(G.techo(zt)) - c.alto_total - c.elev)
				if c.pos.y > tope:
					c.pos.y = tope
					c.vel.y = minf(c.vel.y, 0.0)
			for _vuelta in 2:
				var q := Vector2(c.pos.x, c.pos.z) - o
				var x := q.dot(ex)
				var z := q.dot(ez)
				var s: Vector3 = G.pared(x, z)
				if s.x < -7.0 or (s.y == 0.0 and s.z == 0.0):
					break
				var n := (ex * -s.y + ez * -s.z)
				if n.length_squared() < 0.0001:
					break
				n = n.normalized()
				# un coche cruzado ocupa más
				var sale := s.x + c.radio_c * 0.9 + 0.1 + c.semi * absf(c.base.z.x * n.x + c.base.z.z * n.y)
				if sale <= 0.0:
					break
				if s.x > 7.0:
					# metido en una pared (no debería pasar): vuelve a la calle
					var xl: float = G.carril(G.camino_de(x), z)
					var p := o + ex * xl + ez * z
					c.pos = Vector3(p.x, terreno.altura(p.x, p.y) + 0.5, p.y)
					c.vel = Vector3.ZERO
					break
				c.pos.x += n.x * sale
				c.pos.z += n.y * sale
				var vn := c.vel.x * n.x + c.vel.z * n.y
				if vn < 0.0:
					var fuerte := -vn
					var rebote := 1.12 if c.es_jugador else 1.04
					c.vel.x -= n.x * vn * rebote
					c.vel.z -= n.y * vn * rebote
					var roza := 1.0 - minf(0.12, fuerte * 0.006)
					c.vel.x *= roza
					c.vel.z *= roza
					# endereza el coche a lo largo de la pared
					var t := Vector2(-n.y, n.x)
					var a_lo_largo := c.vel.x * t.x + c.vel.z * t.y
					if absf(a_lo_largo) < 2.0:
						# de morro contra la pared: se va girando hacia donde sigue la calle
						var hacia := Vector2(float(G.carril(G.camino_de(c.ia_carril if not c.es_jugador else x), z + 14.0)) - x, 14.0)
						if t.dot(ex * hacia.x + ez * hacia.y) < 0.0:
							t = -t
						if c.gas > 0.1 and c.vf > -0.5:
							c.yaw = lerp_angle(c.yaw, atan2(t.x, t.y), 0.03 if c.es_jugador else 0.07)
							c.clavado += dt * 2.0
					elif a_lo_largo < 0.0:
						t = -t
					if c.gas > 0.1 and absf(a_lo_largo) < 9.0 and absf(c.vf) < 9.0:
						# arrimado y despacio: la pared lo endereza; y si lleva un rato clavado, lo va escupiendo hacia la calle
						c.yaw = lerp_angle(c.yaw, atan2(t.x, t.y), 0.09 if c.clavado > 0.8 else 0.035)
						if c.clavado > 0.8:
							c.vel.x += t.x * 20.0 * dt
							c.vel.z += t.y * 20.0 * dt
					if fuerte > 1.0 and c.vf > 3.0:
						c.yaw = lerp_angle(c.yaw, atan2(t.x, t.y), clampf(fuerte * 0.022, 0.02, 0.3))
					if fuerte > 8.0:
						c.danar((fuerte - 8.0) * 0.06, Vector3(-n.x, 0, -n.y), 0.3)
						c.golpe = maxf(c.golpe, clampf(fuerte / 20.0, 0.25, 1.0))
						c.golpe_dir = Vector3(-n.x, 0, -n.y)
					if fuerte > 2.5 and _t_chispa <= 0.0 and _cerca_camara(c.pos, 45.0):
						_t_chispa = 0.09
						_echar_chispas(c.pos + Vector3(-n.x * c.radio_c, 0.7, -n.y * c.radio_c))


## Los remolques de los jugadores (y los de los rivales que se ven) también ocupan sitio: quien se los come rebota,
## y el remolque se va de lado y tira del coche
func _choques_remolques() -> void:
	for c: CocheSim in coches:
		if c.rem == null or not c.rem._listo or c.volcado_t > 0.0:
			continue
		if not c.es_jugador and not _cerca_camara(c.pos, 55.0):
			continue
		for m: Remolque in c.rem.todos():
			_choca_remolque(c, m)


func _choca_remolque(c: CocheSim, m: Remolque) -> void:
	var semi := float(m.t["largo"]) * 0.5 - float(m.t["ancho"]) * 0.5
	var rad := float(m.t["ancho"]) * 0.5
	var p := m.centro()
	var u := Vector3(m.base.z.x, 0, m.base.z.z).normalized()
	var vistos := {c: true}
	var n0 := maxi(1, int(ceil(semi * 2.0 / 4.0)))
	for k in n0 + 1:
		var q := p + u * lerpf(-semi, semi, float(k) / n0)
		var cx := int(floor(q.x / CELDA))
		var cz := int(floor(q.z / CELDA))
		for ox in range(-1, 2):
			for oz in range(-1, 2):
				var lista = _rejilla.get(Vector2i(cx + ox, cz + oz))
				if lista == null:
					continue
				for o: CocheSim in lista:
					if vistos.has(o) or (o.remoto and c.remoto):
						continue
					vistos[o] = true
					var min_d := rad + o.radio_c
					var dx := o.pos.x - p.x
					var dz := o.pos.z - p.z
					if absf(o.pos.y - p.y) > 2.2:
						continue
					var w := o.base.z
					var b0 := u.x * w.x + u.z * w.z
					var d0 := u.x * dx + u.z * dz
					var e0 := w.x * dx + w.z * dz
					var den := 1.0 - b0 * b0
					var ta := clampf((d0 - b0 * e0) / den, -semi, semi) if den > 0.02 else clampf(d0 * 0.5, -semi, semi)
					var tb := clampf(ta * b0 - e0, -o.semi, o.semi)
					ta = clampf(tb * b0 + d0, -semi, semi)
					dx += w.x * tb - u.x * ta
					dz += w.z * tb - u.z * ta
					var d2 := dx * dx + dz * dz
					if d2 >= min_d * min_d or d2 < 0.0001:
						continue
					var d := sqrt(d2)
					var n := Vector3(dx / d, 0, dz / d)
					var rel := (o.vel - c.vel).dot(n)
					if not o.remoto:
						o.pos += n * (min_d - d) * 0.8
						if rel < 0.0:
							o.vel -= n * rel * 1.1
							if rel < -6.0:
								o.danar((-rel - 6.0) / 7.0, -n, 0.3)
								o.golpe = maxf(o.golpe, clampf(-rel / 14.0, 0.2, 1.0))
								o.golpe_dir = -n
					# el golpe hace girar el remolque sobre la bola
					if rel < -1.0:
						var brazo := float(m.t["d"]) - float(m.t["centro"]) - ta
						var lado := Vector3(u.z, 0, -u.x).dot(n)
						m.w = clampf(m.w + lado * -rel * brazo * 0.05 * minf(1.5, float(o.st["masa"]) / maxf(0.5, float(m.t["kg"]) / 900.0)), -2.5, 2.5)
						if not c.remoto:
							if rel < -2.5:
								c.multa(-rel / 7.0)
							c.vel += n * rel * 0.12 * clampf(o.masa_kg() / c.masa_kg() * 1.5, 0.02, 1.0)
							c.golpe = maxf(c.golpe, clampf(-rel / 25.0, 0.0, 0.7))


## Golpe serio de `por` a `c` (n apunta de c a por): de lado lo tumba y, si es más pesado, lo levanta del suelo
func _encontronazo(c: CocheSim, _por: CocheSim, n: Vector3, fuerza: float, peso: float, mio: bool) -> void:
	if not mio or not c.en_suelo or c.volcado_t > 0.0 or c.pegado():
		return
	var k := (fuerza - 8.0) * clampf(peso, 0.25, 2.5)
	var de_lado := n.dot(c.izquierda())
	# empujado hacia −n: se va sobre las ruedas de ese lado
	if absf(de_lado) > 0.5:
		c.vuelco = clampf(c.vuelco + signf(de_lado) * k * 0.035 / maxf(0.6, float(c.st["umbral_vuelco"]) / 6.0), -0.95, 0.95)
	if k > 7.0 and c.levantado <= 0.0:
		c.en_suelo = false
		c.levantado = 1.0
		c.vel.y = clampf(k * 0.16, 1.0, 4.2)
		c.pos.y += 0.05
		c.giro_aire = Vector3.UP.cross(-n) * clampf(k * 0.05, 0.2, 1.1)


## Aspirador de gasolina: pegado detrás de otro le va sacando el combustible
var _chupa_t := 0.0
func _chupar(dt: float) -> void:
	_chupa_t += dt
	var toca := _chupa_t >= 0.5
	if toca:
		_chupa_t = 0.0
	for c: CocheSim in coches:
		if c.remoto or not bool(c.st.get("aspira", false)):
			continue
		if not toca:
			continue
		c.chupando = false
		if c.volcado_t > 0.0 or not en_carrera():
			continue
		var f := c.adelante()
		for o: CocheSim in coches:
			if o == c or o.combustible < 0.6:
				continue
			var d := o.pos - c.pos
			var l := d.length()
			if l < 9.0 and l > 0.5 and f.dot(d / l) > 0.6:
				if o.remoto and o.es_jugador:
					armas._aplicar(o, "chupa", Vector3.ZERO, c.id)
				elif not o.remoto:
					o.recibir("chupa")
				c.combustible = minf(float(c.st["deposito"]), c.combustible + 0.3)
				c.chupando = true
				if c.aviso_t <= 0.0:
					c.avisar("CHUPANDO GASOLINA  +0,6 L/s", 0.6)
				c._son(240.0, 0.12, 0.0)
				break


## Dónde está la cámara que sigue a este coche (o la primera que haya)
var camaras := {}
func camara_de(c: CocheSim) -> Vector3:
	return camaras.get(c.jugador, _focos_cam[0] if not _focos_cam.is_empty() else c.pos + Vector3(0, 3, -8))


func corriendo_ya() -> bool:
	return estado == "corriendo"


func en_carrera() -> bool:
	return estado == "corriendo"


## Cuándo usan los rivales su cacharro: con cabeza y no todo el rato
func _ia_cacharro(c: CocheSim, dt: float) -> void:
	match c.cacharro:
		"olla":
			if c.presion > 0.9 and c.en_suelo and absf(c.giro) < 0.2 and randf() < dt * 0.8:
				c.usa_cacharro = true
		"batidora":
			if c.gas > 0.9 and c.temp < 0.95 and randf() < dt * 3.0:
				c.usa_cacharro = true
		"extintor":
			if c.temp > 0.98 or (c.gas > 0.9 and absf(c.giro) < 0.1 and randf() < dt * 0.05):
				c.usa_cacharro = true
		"tostadora", "roomba":
			if c.cach_cd <= 0.0 and randf() < dt * 0.12 and armas._objetivo(c) != null:
				c.usa_cacharro = true
		"microondas":
			if c.cach_cd <= 0.0 and randf() < dt * 0.05 and _vecinos(c, 25.0, 0) >= 3:
				c.usa_cacharro = true
		"vater", "tendedero", "piano":
			if c.cach_cd <= 0.0 and randf() < dt * 0.14 and _vecinos(c, 26.0, -1) >= 1:
				c.usa_cacharro = true


## Cuántos coches tiene cerca (lado: 0 alrededor, -1 solo detrás)
func _vecinos(c: CocheSim, radio: float, lado: int) -> int:
	var n := 0
	var f := c.adelante()
	for o: CocheSim in coches:
		if o == c:
			continue
		var d := o.pos - c.pos
		if d.length_squared() < radio * radio and (lado == 0 or f.dot(d.normalized()) < -0.7):
			n += 1
	return n


# ------------------------------------------------------------------ IA

## Radianes que conviene desviarse para no pegarse al de delante ni a los de los lados (+ = hacia su izquierda)
func _apartarse(c: CocheSim) -> float:
	var cx := int(floor(c.pos.x / CELDA))
	var cz := int(floor(c.pos.z / CELDA))
	var fx := sin(c.yaw)
	var fz := cos(c.yaw)
	var r := 0.0
	var visto := {}
	# las casillas de alrededor y las que tiene delante según corre
	var alcance := clampf(8.0 + maxf(0.0, c.vf) * 0.7, 8.0, 26.0)
	for paso in [[0.0, 1], [alcance * 0.5, 1], [alcance, 1]]:
		var qx := int(floor((c.pos.x + fx * float(paso[0])) / CELDA))
		var qz := int(floor((c.pos.z + fz * float(paso[0])) / CELDA))
		for ox in range(-1, 2):
			for oz in range(-1, 2):
				var k := Vector2i(qx + ox, qz + oz)
				if visto.has(k):
					continue
				visto[k] = true
				var lista = _rejilla.get(k)
				if lista == null:
					continue
				for o: CocheSim in lista:
					if o == c or o.familia == c.id:
						continue
					var dx := o.pos.x - c.pos.x
					var dz := o.pos.z - c.pos.z
					var de := dx * fx + dz * fz                 # delante
					var la := dx * fz - dz * fx                 # a su izquierda
					var sitio := c.radio_c + o.radio_c + 3.2    # hueco que le gusta dejar
					if absf(la) > sitio or de < -(c.semi + o.semi) or de > alcance + o.semi:
						continue
					var cerca := 1.0 - clampf((de - c.semi - o.semi) / alcance, 0.0, 1.0)
					if de > c.semi + o.semi and c.vf < o.vf - 0.5:
						cerca *= 0.25      # se aleja solo
					var lado := -signf(la) if absf(la) > 0.15 else (1.0 if c.id % 2 == 0 else -1.0)
					r += lado * (1.0 - absf(la) / sitio) * cerca
	c.ia_esquiva = clampf(r, -1.0, 1.0) * lerpf(0.55, 0.24, clampf(c.vf / 40.0, 0.0, 1.0))
	return c.ia_esquiva


## Por la carretera de la isla: su carril (o su calzada, cuando se parte en dos) y levantar el pie antes de las curvas
func _ia_costa(c: CocheSim) -> void:
	var K := Terreno.Costa
	c.ia_t = rng.randf_range(0.12, 0.2)
	var v := maxf(0.0, c.vf)
	var mirar := 12.0 + v * 0.95
	var i := K.fila(terreno.ruta, c.avance + mirar)
	var obj := terreno.ruta.punto(c.avance + mirar, K.carril(i, c.ia_carril))
	c.ia_yaw = atan2(obj.x - c.pos.x, obj.y - c.pos.z) + rng.randf_range(-0.2, 0.2) * c.ia_nervio + _apartarse(c) * 0.4
	if _test_cruza > 0.0 and c.es_jugador:   # TODO-TESTEO: derecho a otro punto de la isla, por el medio
		var lejos: Vector2 = K.PT[int(_test_cruza / 5.0)]
		c.ia_yaw = atan2(lejos.x - c.pos.x, lejos.y - c.pos.z)
	var pide := 999.0
	for m in 4:
		var d := v * (0.35 + 0.55 * m)
		var k := absf(K.CU[K.fila(terreno.ruta, c.avance + d)])
		if k > 0.0006:
			pide = minf(pide, sqrt(12.0 * float(c.st["grip_duro"]) / k + 2.0 * 7.0 * d * 0.8))
	c.set_meta("tope_curva", pide)
	if c.atascado():
		c.ia_sentido = -c.ia_sentido


func _ia_decidir(c: CocheSim, dt: float) -> void:
	if terreno.neon:
		_ia_neon(c, dt)
		return
	if c.via >= 0 or c.cae:
		var dq := atan2(clampf(c.ia_carril * 0.2, -6.0, 6.0) - c.via_p.x, 26.0) - c.via_yaw if c.via >= 0 else 0.0
		c.giro = clampf(-dq * 2.5, -1.0, 1.0)
		c.gas = 1.0
		c.freno = 0.0
		return
	c.ia_t -= dt
	if c.ia_t <= 0.0 and terreno.tumba != null:
		c.ia_t = rng.randf_range(0.10, 0.18)
		terreno.tumba.ia(c, rng.randf_range(-0.2, 0.2) * c.ia_nervio + _apartarse(c) * 0.4)
		if c.atascado():
			c.ia_sentido = -c.ia_sentido
	elif c.ia_t <= 0.0 and terreno.costa:
		_ia_costa(c)
	elif c.ia_t <= 0.0:
		c.ia_t = rng.randf_range(0.2, 0.35)
		var mirar := 10.0 + absf(c.vf) * 1.6
		if c.torre_fase == 1:
			# dentro de la torre no se mira más allá de la próxima vía (la planta se cruza consigo misma)
			for vi: Dictionary in Torre.vias:
				var falta := float(terreno.torre["M"]) + float(vi["z0"]) - c.avance
				if falta > -1.0:
					mirar = clampf(falta - 1.0, 4.0, mirar)
					break
		var pw := float(c.st["hp"]) * 634.0 / float(c.st["masa_kg"])
		var carril := terreno.tramos.carril_ia(c.avance + mirar, clampf(c.ia_carril, -60.0, 60.0), pw, float(c.st["top"]))
		var objetivo := terreno.ruta.punto(c.avance + mirar, clampf(carril, -140.0, 140.0))
		var base := atan2(objetivo.x - c.pos.x, objetivo.y - c.pos.z)
		if c.torre_fase == 1:          # la pista ya le lleva por las curvas: solo busca su carril
			base = terreno.ruta.rumbo(c.avance) + atan2(carril - c.lateral, 12.0 + absf(c.vf) * 0.9)
		var mejor := base
		var coste_min := INF
		var mirar2 := 7.0 + absf(c.vf) * 1.2
		var h0 := terreno.altura(c.pos.x, c.pos.z, c.pos.y)
		var debil := clampf(60.0 / maxf(1.0, float(c.st["hp"]) / float(c.st["masa_kg"]) * 1000.0), 0.05, 3.0)
		var desvios := [-0.5, -0.25, 0.0, 0.25, 0.5]
		if terreno.tramos.carril_preciso:
			desvios = [0.0]
		for off in desvios:
			var a: float = base + off
			var px := c.pos.x + sin(a) * mirar2
			var pz := c.pos.z + cos(a) * mirar2
			var sube := maxf(0.0, terreno.altura(px, pz, c.pos.y) - h0) / mirar2
			var coste := sube * 18.0 * debil + terreno.blandura(px, pz) * 2.2 * float(c.st["arena"]) + absf(off) * 0.9
			if coste < coste_min:
				coste_min = coste
				mejor = a
		c.ia_yaw = mejor + rng.randf_range(-1.0, 1.0) * c.ia_nervio * (0.0 if terreno.tramos.carril_preciso else 1.0)
		c.ia_yaw += _apartarse(c) * (0.35 if terreno.tramos.carril_preciso else 1.0)
		if c.atascado():
			c.ia_sentido = -c.ia_sentido
	# gasolina
	var cap: float = c.st["deposito"]
	if c.motor_on and c.combustible < cap * 0.1 and not c.garrafas.is_empty():
		c.pide_motor = true
	if not c.motor_on:
		if c.combustible < cap * 0.97 and not c.garrafas.is_empty():
			c.repostar = true
		else:
			c.repostar = false
			if c.combustible > 0.1:
				c.pide_motor = true
	else:
		c.repostar = false
	if c.pinchado and c.repuestos > 0 and c.cambiando_t <= 0.0:
		c.pide_ruedas = true
	var d := wrapf(c.ia_yaw - c.yaw, -PI, PI)
	c.giro = clampf(-d * 2.5, -1.0, 1.0)
	if c.atascado():
		c.gas = 1.0 if c.ia_sentido > 0.0 else 0.0
		c.freno = 0.0 if c.ia_sentido > 0.0 else 1.0
	else:
		c.gas = 1.0
		c.freno = 0.0
		if absf(c.lat_acel) > float(c.st["umbral_vuelco"]) * 0.8:
			c.gas = 0.3
			c.giro *= 0.5
		# frena antes de las curvas si va muy rápido
		if absf(d) > 0.5 and c.vf > 25.0:
			c.gas = 0.0
			c.freno = 0.5
		if terreno.costa or terreno.tumba != null:
			var tc := float(c.get_meta("tope_curva", 999.0))
			if c.vf > tc:
				c.gas = 0.0
				c.freno = clampf((c.vf - tc) * 0.12, 0.0, 0.9)


func _persistir(c: CocheSim) -> void:
	if c.fuente.is_empty():
		return
	var quedan: Array = []
	for l in c.garrafas:
		if float(l) > 0.05:
			quedan.append(snappedf(float(l), 0.1))
	c.fuente["garrafas"] = quedan
	var gaste := minf(c.desgaste, 1.0)
	# ruedas autorreparables: al acabar se arreglan un 35 % por nivel
	var ar := int(c.st.get("autorep", 0))
	if ar > 0:
		gaste *= maxf(0.0, 1.0 - 0.35 * ar) if ar < 3 else 0.0
	if not c.sin_gomas:          # las ruedas guardadas siguen como estaban
		c.fuente["desgaste"] = snappedf(gaste, 0.001)
	c.fuente["repuestos"] = c.repuestos
	if c.roto:
		c.fuente["roto"] = true


func _terminar() -> void:
	estado = "fin"
	_ordenar()
	for c: CocheSim in coches:
		c.gas = 0.0
		c.freno = 1.0
		_persistir(c)
	terminada.emit()


func terminar_remoto() -> void:
	estado = "fin"
	_ordenar()
	for c: CocheSim in jugadores_coches:
		if not c.remoto:
			_persistir(c)


# ------------------------------------------------------------------ visual

## Botón GANCHO: engancha al coche que tengas delante (hasta 40 m, en un cono de ±25°) o te suelta
func _gancho(c: CocheSim) -> void:
	if not bool(c.st.get("gancho", false)):
		return
	if c.enganchado != null:
		c.enganchado = null
		c.gancho_cd = 2.0
		c.avisar("SUELTO", 0.8)
		return
	if c.gancho_cd > 0.0 or c.volcado_t > 0.0:
		return
	var f := c.adelante()
	var mejor: CocheSim = null
	var dmin := 40.0
	for o: CocheSim in coches:
		if o == c or o.volcado_t > 0.0:
			continue
		var d := o.pos - c.pos
		d.y = 0.0
		var dist := d.length()
		if dist < dmin and dist > 3.0 and d.normalized().dot(f) > 0.9:
			dmin = dist
			mejor = o
	if mejor == null:
		c.avisar("NADIE A TIRO", 0.8)
		c.gancho_cd = 0.6
		return
	c.enganchado = mejor
	c.gancho_t = 8.0
	c.avisar("¡ENGANCHADO!", 1.0)


## Los enganchados van pegados detrás del coche al que han enganchado
func _arrastrar_ganchos(dt: float) -> void:
	for c: CocheSim in jugadores_coches:
		c.gancho_cd = maxf(0.0, c.gancho_cd - dt)
		if c.enganchado == null:
			continue
		var o: CocheSim = c.enganchado
		c.gancho_t -= dt
		if c.gancho_t <= 0.0 or o.volcado_t > 0.0 or c.volcado_t > 0.0 or c.pos.distance_to(o.pos) > 60.0:
			c.enganchado = null
			c.gancho_cd = 4.0
			c.avisar("SE SUELTA LA CADENA", 0.8)
			continue
		var detras := o.pos - o.adelante() * (float(o.st.get("masa_kg", 1000.0)) / 900.0 + 6.5)
		var k := minf(1.0, dt * 9.0)
		c.pos.x = lerpf(c.pos.x, detras.x, k)
		c.pos.z = lerpf(c.pos.z, detras.z, k)
		c.vel.x = o.vel.x
		c.vel.z = o.vel.z
		c.yaw = lerp_angle(c.yaw, o.yaw, k)


## Si te caes al barranco de la cornisa: aviso (se sale por abajo, al final de la zona)
func _caida_cornisa(c: CocheSim) -> void:
	if not c.es_jugador:
		return
	var tm := terreno.tramos
	tm.evaluar(c.pos.x, c.pos.z)
	if tm.b_tipo != Tramos.CORNISA or tm.b_peso < 0.5:
		c.set_meta("en_barranco", false)
		return
	var tr := tm.b_tr
	var d := (tm.b_l - tm.centro_cornisa(tr, tm.b_a)) * float(tr["lado"])
	var dentro := d > float(tr["ancho"]) * 0.5 + 8.0
	if dentro and not bool(c.get_meta("en_barranco", false)):
		c.avisar("¡AL BARRANCO!  sigue por abajo: sube al final", 2.5)
	c.set_meta("en_barranco", dentro)


## Altavoces y furgonetas de helados: cada medio segundo despistan a los rivales que tienen cerca delante
func _despistes() -> void:
	if _tick % 30 != 0:
		return
	for c: CocheSim in coches:
		if not bool(c.st.get("distrae", false)) or c.remoto:
			continue
		var f := c.adelante()
		for o: CocheSim in ia:
			if o == c:
				continue
			var d := o.pos - c.pos
			if d.length_squared() < 900.0 and d.normalized().dot(f) > 0.3:
				o.confuso_t = maxf(o.confuso_t, 1.2)


## Coche fúnebre: en un aterrizaje de un salto largo se le cae el ataúd por detrás (y pesa 80 kg menos)
func _ataudes() -> void:
	for c: CocheSim in coches:
		if not bool(c.st.get("ataud", false)) or not c.aterrizaje_largo or c.has_meta("sin_ataud"):
			continue
		c.aterrizaje_largo = false
		c.set_meta("sin_ataud", true)
		c.st["masa_kg"] = float(c.st["masa_kg"]) - 80.0
		if c.es_jugador:
			c.avisar("¡SE TE HA CAÍDO EL ATAÚD!", 2.0)
		var at := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.7, 0.5, 2.1)
		var mm := StandardMaterial3D.new()
		mm.albedo_color = Color(0.35, 0.2, 0.1)
		bm.material = mm
		at.mesh = bm
		add_child(at)
		var detras := c.pos - c.adelante() * 4.0
		at.global_position = c.pos + Vector3(0, 1.2, 0)
		at.rotation.y = c.yaw
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(at, "global_position", Vector3(detras.x, terreno.altura(detras.x, detras.z, detras.y) + 0.25, detras.z), 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(at, "rotation", Vector3(0.0, c.yaw + 1.2, 0.25), 0.7)


## Gasolinera, tren, puestos del oasis, rachas del parque eólico y tormenta de arena móvil
func _biomas_dinamicos(dt: float) -> void:
	var tm := terreno.tramos
	var a_min := INF
	var a_max := -INF
	for c: CocheSim in coches:
		a_min = minf(a_min, c.avance)
		a_max = maxf(a_max, c.avance)
	for tr: Dictionary in tm.lista:
		if float(tr["a1"]) < a_min - 60.0 or float(tr["a0"]) > a_max + 400.0:
			continue
		match int(tr["tipo"]):
			Tramos.GASOLINERA:
				for c: CocheSim in coches:
					if c.remoto:
						continue
					var a: float = c.avance
					if absf(a - float(tr["ac"])) > 14.0:
						continue
					tm.evaluar(c.pos.x, c.pos.z)
					var dentro := absf(tm.b_a - float(tr["ac"])) < 11.0 and absf(tm.b_l - float(tr["lc"])) < 6.0
					var parado := Vector2(c.vel.x, c.vel.z).length() < 1.5
					var t_s: float = (float(c.get_meta("surtidor", 0.0)) + dt) if (dentro and parado) else 0.0
					c.set_meta("surtidor", t_s)
					if t_s > 1.5 and t_s - dt <= 1.5:
						c.combustible = float(c.st["deposito"])
						if c.es_jugador:
							c.avisar("¡DEPÓSITO LLENO!", 1.5)
			Tramos.VIA_TREN:
				var largo_t := (float(tr["vagones"]) + 1.0) * 13.0
				var ciclo := 680.0 + largo_t
				var recorrido := fmod((tiempo + float(tr["fase"])) * float(tr["vel"]), ciclo + float(tr["periodo"]) * float(tr["vel"]))
				var cabeza := -340.0 + recorrido
				var activo := recorrido < ciclo
				var sentido: float = tr["sentido"]
				var tren: Node3D = tr["tren"]
				tren.visible = activo
				if activo:
					var l_cab := cabeza * sentido
					var q := terreno.ruta.punto(float(tr["ac"]), l_cab)
					var q2 := terreno.ruta.punto(float(tr["ac"]), l_cab + sentido)
					tren.global_position = Vector3(q.x, terreno.altura(q.x, q.y) + 0.25, q.y)
					tren.look_at(Vector3(q2.x, tren.global_position.y, q2.y), Vector3.UP)
					# choque: coches entre la cola y la cabeza, sobre la vía
					for c: CocheSim in coches:
						if c.remoto or c.volcado_t > 0.0 or absf(c.avance - float(tr["ac"])) > 12.0:
							continue
						tm.evaluar(c.pos.x, c.pos.z)
						if absf(tm.b_a - float(tr["ac"])) < 2.6:
							var l_rel := (tm.b_l * sentido) - cabeza
							if l_rel < 1.0 and l_rel > -largo_t - 1.0:
								var dir_t := Vector3(q2.x - q.x, 0, q2.y - q.y).normalized()
								c.danar(2.0)
								c.lanzar(dir_t * float(tr["vel"]) * 0.7 + Vector3(0, 9.0, 0), Vector3(randf_range(-4, 4), randf_range(-2, 2), randf_range(-4, 4)), "¡EL TREN!")
				var cerca := activo and absf(cabeza) < 160.0
				for luz: MeshInstance3D in tr["luces"]:
					luz.visible = cerca and fmod(tiempo, 0.8) < 0.4
			Tramos.OASIS:
				pass
			Tramos.EOLICO:
				for rot: MeshInstance3D in tr["rotores"]:
					rot.rotate_object_local(Vector3(0, 0, 1), dt * 1.4)
				# rachas laterales que empujan a los coches dentro del parque
				var racha := sin(tiempo * 0.6 + float(tr["fase"])) * 0.6 + sin(tiempo * 1.7) * 0.4
				for c: CocheSim in coches:
					if c.remoto or c.avance < float(tr["a0"]) + float(tr["f"]) or c.avance > float(tr["a1"]) - float(tr["f"]):
						continue
					var dir := terreno.ruta.direccion(c.avance)
					var izq := Vector3(dir.y, 0, -dir.x)
					if c.en_suelo:
						c.vel += izq * racha * 2.6 * dt / clampf(float(c.st["masa_kg"]) / 1200.0, 0.6, 6.0)
					if c.es_jugador and absf(racha) > 0.75 and c.aviso_t <= 0.0:
						c.avisar("¡VIENTO LATERAL!", 0.8)
			Tramos.TORMENTA:
				var lt := float(tr["amp"]) * sin(tiempo * TAU / float(tr["periodo"]) + float(tr["fase"]))
				var vl := float(tr["amp"]) * cos(tiempo * TAU / float(tr["periodo"]) + float(tr["fase"])) * TAU / float(tr["periodo"])
				var qc := terreno.ruta.punto(float(tr["ac"]), lt)
				var centro := Vector3(qc.x, terreno.altura(qc.x, qc.y) + 6.0, qc.y)
				var polvo: GPUParticles3D = tr["polvo"]
				polvo.global_position = centro
				# el polvo gira: cada capa a su ritmo
				var km := 0
				for mp: StandardMaterial3D in tr["polvo_mats"]:
					km += 1
					mp.uv1_offset.x = fmod(tiempo * 0.04 * km, 1.0)
					mp.uv1_offset.y = sin(tiempo * 0.3 + km) * 0.03
				var dir2 := terreno.ruta.direccion(float(tr["ac"]))
				var izq2 := Vector3(dir2.y, 0, -dir2.x)
				var radio: float = tr["radio"]
				for c: CocheSim in coches:
					if c.remoto:
						continue
					var dd := Vector2(c.pos.x - centro.x, c.pos.z - centro.z).length()
					if dd < radio:
						var k := 1.0 - dd / radio
						c.vel += izq2 * signf(vl) * 9.0 * k * dt
						c.vel.x *= 1.0 - 0.5 * k * dt
						c.vel.z *= 1.0 - 0.5 * k * dt
						if c.es_jugador and c.aviso_t <= 0.0:
							c.avisar("¡TORMENTA DE ARENA!", 0.8)
	# niebla de polvo si la cámara del primer jugador está dentro de una tormenta
	var dentro_p := 0.0
	for c: CocheSim in jugadores_coches:
		if c.remoto:
			continue
		for tr: Dictionary in tm.lista:
			if int(tr["tipo"]) == Tramos.TORMENTA:
				var pol: GPUParticles3D = tr["polvo"]
				var dd2 := Vector2(c.pos.x - pol.global_position.x, c.pos.z - pol.global_position.z).length()
				dentro_p = maxf(dentro_p, clampf(1.2 - dd2 / float(tr["radio"]), 0.0, 1.0))
		break
	clima.polvo = move_toward(clima.polvo, dentro_p, dt * 1.5)


var _noche_coches := 0.0
var _noche_puesta := 0.0
var _polvo_coches := Color.WHITE

func _luz_cueva(dt: float) -> void:
	if terreno.tumba != null:
		return
	if _meta < INF:
		Terreno.Costa.Abismo.luz_coches(self, dt)
		return
	if terreno.costa and Terreno.Costa.cual == 2:
		Terreno.Costa.Tinta.luz_coches(self, dt)
		return
	var repartidos := false          # en pantalla partida, unos bajo techo y otros en la calle: manda la luz de fuera
	var bajo := {}
	for tc: Dictionary in terreno.tramos.lista:
		if int(tc["tipo"]) in Tramos.ENTEROS:
			var G = Tramos.modulo(int(tc["tipo"]))
			var zmin := INF
			var zmax := -INF
			for c: CocheSim in jugadores_coches:
				if not c.remoto:
					zmin = minf(zmin, c.avance - float(tc["M"]))
					zmax = maxf(zmax, c.avance - float(tc["M"]))
					if bool(G.bajo_techo(c.avance - float(tc["M"]), c.lateral)):
						bajo[c] = true
			G.ver(tc, zmin, zmax)
			if G == Ciudad and zmax > 0.0 and zmin < Ciudad.LARGO:
				Ciudad.paso(tiempo)
	for c: CocheSim in jugadores_coches:
		repartidos = repartidos or (not c.remoto and not bajo.has(c))
	var dentro := 0.0
	var calido := 0.0
	var vv := 0.0
	for c: CocheSim in jugadores_coches:
		if c.remoto:
			continue
		var tm := terreno.tramos
		tm.evaluar(c.pos.x, c.pos.z)
		var desp := 0.0
		if tm.b_tipo == Tramos.VALLE:
			vv = tm.b_peso
		else:
			for tv: Dictionary in tm.lista:
				# se empieza a notar 150 m antes: ya se ve verde al fondo
				if int(tv["tipo"]) == Tramos.VALLE and c.avance > float(tv["a0"]) - 150.0 and c.avance < float(tv["a0"]):
					vv = 0.35 * smoothstep(-150.0, 0.0, c.avance - float(tv["a0"]))
		for tq2: Dictionary in tm.lista:
			if int(tq2["tipo"]) == Tramos.OASIS and c.avance > float(tq2["P0"]) - 450.0 and c.avance < float(tq2["P1"]) + 200.0:
				desp = 1.0
			if int(tq2["tipo"]) == Tramos.CIUDAD:
				var zc := c.avance - float(tq2["M"])
				if zc > -500.0 and zc < 480.0:
					desp = 0.8          # que se vea la catedral desde lejos
				if zc > 0.0 and zc < Ciudad.LARGO:
					if not repartidos and Ciudad.bajo_techo(zc, c.lateral):
						dentro = 1.0
						calido = 1.0
						clima.luz_ciudad = 1.0
						clima.niebla_dentro = Color(0.22, 0.14, 0.07)
						clima.color_ciudad = Color(1.0, 0.84, 0.68).lerp(Color(1.0, 0.62, 0.44), smoothstep(600.0, 740.0, zc))
			if int(tq2["tipo"]) == Tramos.TORRE:
				var zt := c.avance - float(tq2["M"])
				if zt > -900.0 and zt < Torre.Z_CARA or zt > Torre.Z_ULTIMA + 160.0:
					desp = (1.02 if zt > -60.0 else 0.85) if zt < Torre.Z_ULTIMA else 1.17          # la torre se ve desde lejísimos; y desde arriba, el desierto entero
				if not repartidos and Torre.bajo_techo(zt, c.lateral):
					dentro = 1.0
					calido = 1.0
					clima.luz_ciudad = 1.0
					var nt := 1.0 if clima.tipo == Clima.Tipo.NOCHE else 0.0
					clima.color_ciudad = Torre.luz(zt).lerp(Color(0.42, 0.52, 0.86), nt)
					clima.niebla_dentro = Color(0.55, 0.52, 0.50).lerp(Color(0.10, 0.12, 0.20), nt)
			if int(tq2["tipo"]) == Tramos.CUEVA:
				var zg := c.avance - float(tq2["M"])
				if zg > -400.0 and zg < 40.0:
					desp = maxf(desp, 0.7)
				if zg > 0.0 and zg < Gruta.LARGO and not repartidos and Gruta.bajo_techo(zg, c.lateral):
					dentro = 1.0
					calido = 1.0
					clima.luz_ciudad = 1.0
					clima.color_ciudad = Gruta.luz(zg)
					clima.niebla_dentro = Gruta.luz(zg) * Color(0.10, 0.12, 0.26)
		clima.despeje = move_toward(clima.despeje, desp, dt * 0.5)
		if tm.b_tipo == Tramos.OASIS:
			var tq := tm.b_tr
			if tm.b_a > float(tq["A0"]) - 2.0 and tm.b_a < float(tq["A1"]) + 2.0 and tm.b_l > float(tq["borde_-1"]) - 1.0 and tm.b_l < float(tq["borde_1"]) + 1.0:
				dentro = 1.0
				calido = 1.0
		break
	clima.interior = move_toward(clima.interior, dentro, dt * 1.5)
	# dentro de la catedral hay luz aunque fuera sea de noche: los coches se ven igual
	var nk := _noche_coches * (1.0 - clima.interior * clima.luz_ciudad)
	if absf(nk - _noche_puesta) > 0.04:
		_noche_puesta = nk
		ModeloCoche.ambiente(nk, _polvo_coches)
	clima.valle = move_toward(clima.valle, vv, dt * 0.6)
	if dentro > 0.5:
		clima.calido = calido
	elif clima.interior < 0.01:
		clima.luz_ciudad = 0.0
		clima.color_ciudad = Color(1.0, 0.7, 0.42)
		clima.niebla_dentro = Color(0.22, 0.14, 0.07)


## Cuántos rivales se pintan con cada malla y sus triángulos (TODO-TESTEO, con PYC_PERF)
func _perf_mallas() -> void:
	var t := [0, 0, 0, 0]
	var nn := [0, 0, 0, 0]
	for tipo in grupos_ia.keys():
		var g: Dictionary = grupos_ia[tipo]
		if (g["mi"] as MultiMeshInstance3D).visible:
			nn[0] += 1
			t[0] += (g["mm"] as MultiMesh).instance_count * int((g["mm"] as MultiMesh).mesh.surface_get_array_index_len(0) / 3)
	for d in [[grupos_ruedas, 1], [grupos_lejos, 2]]:
		for k in d[0].keys():
			var mm: MultiMesh = d[0][k]["mm"]
			if mm.visible_instance_count > 0:
				nn[d[1]] += mm.visible_instance_count
				t[d[1]] += mm.visible_instance_count * int(mm.mesh.surface_get_array_index_len(0) / 3)
	printerr("MALLAS grupos cerca=%d (%d tri) ruedas=%d (%d) lejos=%d (%d) puntos=%d" % [nn[0], t[0], nn[1], t[1], nn[2], t[2], mm_puntos.visible_instance_count if mm_puntos else 0])


func _process(dt: float) -> void:
	var _qp := Time.get_ticks_usec()
	_process_real(dt)
	if _perf:
		_pz["proc_frame"] = int(_pz.get("proc_frame", 0)) + Time.get_ticks_usec() - _qp


func _process_real(dt: float) -> void:
	if terreno.neon:
		_pinta_halos()
	else:
		_luz_cueva(dt)
	if _estela_luz != null:
		_estela_luz.paso(dt, _focos_cam)
	if not _paracas.is_empty():
		_mover_paracas(dt)
	if ambiente != null:
		ambiente.paso(dt, _focos_cam, jugadores_coches, coches)
	var n_rue := {}
	for rt in grupos_ruedas.keys():
		n_rue[rt] = 0
	var dl := 28.0 if Datos.graficos_bajos else 42.0      # a partir de aquí, malla sencilla
	dl *= dl
	# como mucho los 22 (16 en el móvil) más cercanos a cada cámara llevan la malla buena (en la parrilla están todos juntos)
	if ia.size() > _max_cerca and not _focos_cam.is_empty():
		var tope := 0.0
		for f: Vector3 in _focos_cam:
			var ds := PackedFloat32Array()
			for c: CocheSim in ia:
				ds.push_back(c.pos.distance_squared_to(f))
			ds.sort()
			tope = maxf(tope, ds[mini(_max_cerca if _focos_cam.size() <= 2 else 10, ds.size() - 1)])
		dl = minf(dl, tope)
	# hasta dónde llegan las sombras exactas
	var dsil := 0.0
	if _sombras and not _somb_real:
		for f: Vector3 in _focos_cam:
			var ds2 := PackedFloat32Array()
			for c: CocheSim in ia:
				ds2.push_back(c.pos.distance_squared_to(f))
			ds2.sort()
			if not ds2.is_empty():
				dsil = maxf(dsil, ds2[mini(_max_silueta if _focos_cam.size() <= 2 else 5, ds2.size()) - 1])
		dsil = minf(dsil, 26.0 * 26.0)
	var dreal := 41.0 * 41.0 if _somb_real else 0.0
	var dp := 130.0 * 130.0
	var n_pun := 0
	var cero := Transform3D(Basis().scaled(Vector3.ZERO), Vector3(0, -500, 0))
	var usados := {}
	for tc in grupos_lejos.keys():
		usados[tc] = 0
	for tipo in grupos_ia.keys():
		var g: Dictionary = grupos_ia[tipo]
		var mm: MultiMesh = g["mm"]
		var info: Dictionary = g["info"]
		var r: float = info["radio"]
		var w: float = info["ancho_rueda"]
		var b := Basis().scaled(Vector3(w, r, r))
		var con_ruedas: bool = g.has("rt")
		var mmr: MultiMesh = grupos_ruedas[g["rt"]]["mm"] if con_ruedas else null
		var k_rueda: int = n_rue[g["rt"]] if con_ruedas else 0
		var cerca_g := 0
		for i in g["coches"].size():
			var c: CocheSim = g["coches"][i]
			var tr := c.transformacion()
			tr.origin += c.vel * c.dt_acum      # se adelanta lo que ha avanzado desde su último paso: se mueve fluido aunque se simule menos
			var d_cam := INF if not _focos_cam.is_empty() else 0.0
			for f: Vector3 in _focos_cam:
				d_cam = minf(d_cam, c.pos.distance_squared_to(f))
			var silueta := d_cam <= dsil
			if _sombras and d_cam < 122.0 * 122.0:
				if not silueta and d_cam >= dreal:
					_poner_sombra(c, tr, info)
				_poner_luz(c, tr, info, 1.0)
			if c.rem != null:
				if d_cam < 115.0 * 115.0:
					c.rem.paso(c, tr, -(c.semi + c.radio_c - 0.08), terreno, dt)
					for m: Remolque in c.rem.todos():
						var gr: Dictionary = grupos_rem[m.id]
						(gr["mm"] as MultiMesh).set_instance_transform(int(gr["n"]), m.transformacion())
						gr["n"] = int(gr["n"]) + 1
					if _sombras and d_cam >= dreal:
						_sombra_remolque(c)
				else:
					c.rem.soltar_postura()
			var lejos := d_cam >= dl and not silueta
			if terreno.neon and d_cam < pow(c.semi + c.radio_c + 2.6, 2.0):
				mm.set_instance_transform(i, cero)          # pegado a la cámara: taparía todo
				if con_ruedas:
					for _r in info["ruedas"].size():
						mmr.set_instance_transform(k_rueda, cero)
						k_rueda += 1
				continue
			if lejos and not grupos_lejos.has(g["carro"]):
				lejos = false
			if lejos:
				mm.set_instance_transform(i, cero)
				if d_cam > dp:
					var esc := Vector3(float(info["ancho"]), float(info["techo"]), float(info["largo"]))
					mm_puntos.set_instance_transform(n_pun, Transform3D(tr.basis * Basis().scaled(esc), tr.origin))
					mm_puntos.set_instance_custom_data(n_pun, mm.get_instance_custom_data(i))
					mm_puntos.set_instance_color(n_pun, Color.WHITE)
					n_pun += 1
					continue
				var tc: String = g["carro"]
				var gl: Dictionary = grupos_lejos[tc]
				var mml: MultiMesh = gl["mm"]
				var j: int = usados[tc]
				usados[tc] = j + 1
				mml.set_instance_transform(j, tr)
				mml.set_instance_custom_data(j, mm.get_instance_custom_data(i))
				mml.set_instance_color(j, Color.WHITE)
				continue
			cerca_g += 1
			if c.susp == null:
				c.susp = Suspension.new()
			var tc2: Transform3D = tr * c.susp.paso(c, dt, float(g["rec"]))
			mm.set_instance_transform(i, tc2)
			if silueta:
				_poner_silueta(c, tr, tc2, g["ms"])
			if con_ruedas and ambiente != null and d_cam < 48.0 * 48.0:
				ambiente.huella(c, tr, info["ruedas"], w, 2.2)
			if c.en_suelo and not c.asfalto and d_cam < 75.0 * 75.0 and c.vf > 9.0:
				_quiere_polvo.append([d_cam - c.vf * 25.0, c, tr, float(info["largo"]) * 0.45])
			if con_ruedas:
				# en el aire las ruedas cuelgan; en el suelo pisan y es la carrocería la que se mueve
				c.cuelga = lerpf(c.cuelga, float(g["rec"]) * -0.8 if not c.en_suelo and c.volcado_t <= 0.0 else 0.0, minf(1.0, dt * 14.0))
				var bg := b if c.giro_rueda == 0.0 else Basis(Vector3.RIGHT, c.giro_rueda) * b
				var bd := Basis(Vector3.UP, clampf(-c.giro, -1.0, 1.0) * 0.4) * bg
				c.giro_rueda = fposmod(c.giro_rueda + c.vf * dt / r, TAU)
				var nr := 0
				for p: Vector3 in info["ruedas"]:
					var trr := tr * Transform3D(bd if nr < 2 else bg, p + Vector3(0, c.cuelga, 0))
					mmr.set_instance_transform(k_rueda, trr)
					if silueta:
						_poner_silueta_rueda(c, tr, trr, grupos_ruedas[g["rt"]]["ms"])
					k_rueda += 1
					nr += 1
		(g["mi"] as MultiMeshInstance3D).visible = cerca_g > 0
		if con_ruedas:
			n_rue[g["rt"]] = k_rueda
	_repartir_polvo()
	if _sombras:
		# los jugadores solo si no llevan la sombra de verdad
		for g: Dictionary in grupos_ia.values() + grupos_ruedas.values():
			if g.has("ms"):
				var ns: int = _n_sil.get(g["ms"], 0)
				(g["ms"] as MultiMeshInstance3D).multimesh.visible_instance_count = ns
				(g["ms"] as MultiMeshInstance3D).visible = ns > 0
		_n_sil.clear()
		# dentro de cuevas y canteras no hay sol: la sombra cae a plomo y la llevan todos
		var dentro := clima.interior > 0.5
		if dentro != _somb_dentro:
			_somb_dentro = dentro
			var ms: ShaderMaterial = _sombras.material_override
			ms.set_shader_parameter("sol", Vector3(0.08, 1, 0.05) if dentro else clima.sol.global_basis.z.normalized())
			ms.set_shader_parameter("tinte", Vector3(0.05, 0.03, 0.03) if dentro else Vector3(clima.color_sombra.r, clima.color_sombra.g, clima.color_sombra.b))
			ms.set_shader_parameter("sube", 0.14 if dentro else 0.03)      # el suelo de la cantera va algo por encima del terreno
		(_sombras.material_override as ShaderMaterial).set_shader_parameter("fuerza", ((0.8 if clima.niebla_dentro.r > clima.niebla_dentro.b else 0.55) if dentro else clima.fuerza_sombra) * (1.0 - 0.75 * clampf(clima.polvo, 0.0, 1.0)))
		if not clima.sol.shadow_enabled or dentro:
			for c: CocheSim in jugadores_coches:
				_poner_sombra(c, c.transformacion(), (visuales[c.jugador]["nodo"] as Node3D).get_meta("info"))
				if c.trio != null:
					for e: CocheSim in c.trio.escoltas():
						_poner_sombra(e, e.transformacion(), (visuales[c.jugador]["nodo"] as Node3D).get_meta("info"))
				if c.rem != null:
					_sombra_remolque(c)
		if _luces:
			for c: CocheSim in jugadores_coches:
				_poner_luz(c, c.transformacion(), (visuales[c.jugador]["nodo"] as Node3D).get_meta("info"), clampf(0.7 + 0.35 * float(c.st.get("luz", 0.5)), 0.7, 2.2))
		_sombras.multimesh.visible_instance_count = _n_som
		_sombras.visible = _n_som > 0
		_n_som = 0
		if _luces:
			_luces.multimesh.visible_instance_count = _n_luz
			_luces.visible = _n_luz > 0
			_n_luz = 0
	for gr: Dictionary in grupos_rem.values():
		(gr["mm"] as MultiMesh).visible_instance_count = int(gr["n"])
		(gr["mi"] as MultiMeshInstance3D).visible = int(gr["n"]) > 0
		gr["n"] = 0
	if mm_puntos:
		mm_puntos.visible_instance_count = n_pun
		mi_puntos.visible = n_pun > 0
	for rt in grupos_ruedas.keys():
		(grupos_ruedas[rt]["mm"] as MultiMesh).visible_instance_count = n_rue[rt]
		(grupos_ruedas[rt]["mi"] as MultiMeshInstance3D).visible = int(n_rue[rt]) > 0
	for tc in grupos_lejos.keys():
		(grupos_lejos[tc]["mm"] as MultiMesh).visible_instance_count = int(usados[tc])
		(grupos_lejos[tc]["mi"] as MultiMeshInstance3D).visible = int(usados[tc]) > 0

	for c: CocheSim in jugadores_coches:
		var v: Dictionary = visuales[c.jugador]
		var nodo: Node3D = v["nodo"]
		var info: Dictionary = nodo.get_meta("info")
		var sus: Suspension = v["susp"]
		var rec: float = v["rec"]
		if c.rem != null:
			var ct_r := c.transformacion()
			var z_r := -(c.semi + c.radio_c - 0.08)
			var y_r := c.yaw
			if v.has("vida") and v["vida"].largo_cola > 0.0 and v["vida"].cola.origin != Vector3.ZERO:
				# detrás del último vagón
				ct_r = v["vida"].cola
				z_r = -float(v["vida"].largo_cola)
				y_r = atan2(ct_r.basis.z.x, ct_r.basis.z.z)
			var tira: float = c.rem.paso(c, ct_r, z_r, terreno, dt, y_r)
			if c.en_suelo and not c.remoto and estado == "corriendo":
				c.trompo = clampf(c.trompo + tira * dt, -1.2, 1.2)
			var ms_r: Array = c.rem.todos()
			for k in ms_r.size():
				(v["remolques"][k] as Node3D).transform = ms_r[k].transformacion()
		var post := c.transformacion() * sus.paso(c, dt, rec)
		nodo.transform = post.translated_local(Vector3(0, float(info["sobre_via"]), 0)) if info.has("sobre_via") else post
		if v.has("vida"):
			v["vida"].paso(c, terreno, dt)
		if c.trio != null and clima != null:
			Manga.luz(clima.entorno, clima.sol)
		if v.has("golf") and c.golf != null:
			v["golf"].actualiza(c, camara_de(c), not c.remoto, dt)
		v["marcador"].position = c.pos + Vector3(0, float(v["techo"]) + 1.6 + c.elev, 0)
		if v.has("cohete"):
			var co: Array = v["cohete"]
			var fz: float = move_toward(float(v.get("cohete_k", 0.0)), 1.0 if c.cohete_on else 0.0, dt * 4.0)
			v["cohete_k"] = fz
			Andante.arde(co[0], fz)
			(co[1] as Node3D).visible = fz > 0.05
			(co[1] as OmniLight3D).light_energy = 5.0 * fz * randf_range(0.8, 1.2)
			(co[2] as GPUParticles3D).global_position = (co[3] as Node3D).global_transform * (Remolque.TOBERA + Vector3(0, 0, -5.0))
			(co[2] as GPUParticles3D).emitting = fz > 0.3
		v["giro_ruedas"] += c.vf * dt / float(nodo.get_meta("radio"))
		var ruedas: Array = nodo.get_meta("ruedas")
		var bases: Array = v["bases_ruedas"]
		var radio := float(nodo.get_meta("radio"))
		while not c.cola_rotas.is_empty():
			_romper_visual(c, v, str(c.cola_rotas.pop_front()))
		if not ruedas.is_empty():
			sus.pisa(c, post, bases, terreno, dt, rec)
			if v.has("muelles"):
				_mover_muelles(v, bases, sus.ruedas, info)
		for k in ruedas.size():
			var piv: Node3D = ruedas[k]
			piv.rotation = Vector3(v["giro_ruedas"], -c.giro * 0.45 if k < (1 if c.en_linea else 2) else 0.0, 0)
			piv.position = (bases[k] as Vector3) + Vector3(0, sus.ruedas[k], 0)
			# rueda reventada: la goma se aplasta y el coche cojea de ese lado
			var plana := k < 4 and c.estado_rueda(k) >= 1.0
			var al := radio * (0.72 if plana else 1.0) * (float(info["r_ruedas"][k]) if info.has("r_ruedas") else 1.0)
			(piv.get_child(0) as Node3D).scale = Vector3(float(info["ancho_rueda"]) * (1.2 if plana else 1.0), al, al)
			if plana:
				piv.position.y -= radio * 0.28
			piv.visible = not (k < 4 and c.ruedas_fuera[k])
		if ambiente != null and info.get("ruedas_visibles", true):
			ambiente.huella(c, c.transformacion(), info["ruedas"], float(info["ancho_rueda"]))
		var chorro: GPUParticles3D = v["chorro"]
		chorro.emitting = c.fuga > 0.0 and c.combustible > 0.0
		if chorro.emitting:
			chorro.global_transform = nodo.global_transform * Transform3D(Basis(), Vector3(0.75, 0.55, -1.1))
			chorro.amount_ratio = clampf(0.35 + c.fuga * 1.5, 0.35, 1.0)
		_bidones(c, v, dt)
		var humo_k := float(c.st["humo"]) * (0.35 + 0.65 * c.rpm)
		if bool(c.st.get("barco", false)):
			humo_k = 1.5 + c.rpm
		if c.roto_en_carrera:
			humo_k = 2.5
		if c.volcado_t > 0.0:
			humo_k = 0.6
		if c.vapor_t > 0.0:
			humo_k = 2.5          # sobrepresión: todas las válvulas soltando vapor
		if c.caldera_rota and not v.get("boom", false):
			v["boom"] = true
			armas.boom_visual(-1, c.pos + Vector3(0, 1.0, 0), true)
		for j in v["humos"].size():
			var p: GPUParticles3D = v["humos"][j]
			var m: Marker3D = v["marcas"][j]
			p.global_position = m.global_position
			p.amount_ratio = clampf(humo_k / 2.5, 0.05, 1.0)
			p.emitting = c.motor_on or c.volcado_t > 0.0 or c.vapor_t > 0.0
		# cadena del gancho tensa entre los dos coches
		if c.enganchado != null:
			if not v.has("cadena"):
				var cm := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(0.12, 0.12, 1.0)
				var mc := StandardMaterial3D.new()
				mc.albedo_color = Color(0.3, 0.3, 0.32)
				mc.metallic = 0.6
				bm.material = mc
				cm.mesh = bm
				cm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(cm)
				v["cadena"] = cm
			var cad: MeshInstance3D = v["cadena"]
			var o: CocheSim = c.enganchado
			var p0 := c.pos + Vector3(0, 0.7, 0) + c.adelante() * 2.0
			var p1 := o.pos + Vector3(0, 0.7, 0) - o.adelante() * 2.0
			var largo_c := maxf(0.5, p0.distance_to(p1))
			cad.visible = true
			cad.global_transform = Transform3D(Basis.looking_at((p1 - p0) / largo_c, Vector3.UP).scaled(Vector3(1, 1, largo_c)), (p0 + p1) * 0.5)
		elif v.has("cadena"):
			(v["cadena"] as MeshInstance3D).visible = false
		for rx in v.get("reactores", []):
			var pr2: GPUParticles3D = rx[0]
			pr2.global_position = (rx[1] as Marker3D).global_position
			pr2.emitting = c.volando
		var cn: Array = v.get("canon", [])
		if not cn.is_empty():
			var boca := (cn[2] as Marker3D).global_position
			var chorro_p: GPUParticles3D = cn[0]
			chorro_p.global_position = boca
			chorro_p.emitting = c.motor_on and c.gas > 0.3 and c.volcado_t <= 0.0
			# cañonazo en la salida (y cada vez que arranca desde parado)
			var fog_p: GPUParticles3D = cn[1]
			fog_p.global_position = boca
			var parado: bool = Vector2(c.vel.x, c.vel.z).length() < 2.0
			if c.gas > 0.5 and c.motor_on and v.get("canon_listo", true) and parado:
				fog_p.restart()
				fog_p.emitting = true
				v["canon_listo"] = false
			elif not parado:
				v["canon_listo"] = true
		for nz in v.get("nitros", []):
			var pn: GPUParticles3D = nz[0]
			pn.global_position = (nz[1] as Marker3D).global_position
			pn.emitting = c.nitro_t > 0.0
		var polvo: GPUParticles3D = v["polvo"]
		polvo.global_position = nodo.global_transform * Vector3(0, 0.2, -(c.semi + c.radio_c) * 0.8)
		if bool(c.st.get("barco", false)):
			# la proa abre la arena como si fuera agua: el polvo sale de delante
			polvo.global_position = nodo.global_transform * Vector3(0, 0.0, (c.semi + c.radio_c) * 0.8)
		if c.cohete_on:
			polvo.global_position = c.pos
		polvo.emitting = c.en_suelo and (not bool(c.st.get("camina", false)) or (c.elev > 0.0 and c.elev < 6.0)) and (not c.asfalto or c.derrape > 2.5 or c.patina) and (absf(c.vf) > 2.0 or c.patina or (c.atascado() and c.gas > 0.1))
		polvo.amount_ratio = clampf(0.2 + 0.4 * c.en_arena + absf(c.vf) / 45.0 + (0.5 if c.patina else 0.0) + 0.5 * maxf(c.frenando, clampf(c.derrape / 5.0, 0.0, 1.0)), 0.2, 1.0)
		if c.trio != null:          # los que van detrás también levantan lo suyo
			if not v.has("polvos_trio"):
				v["polvos_trio"] = [Efectos.polvo(), Efectos.polvo()]
				for pt: GPUParticles3D in v["polvos_trio"]:
					pt.amount = maxi(8, pt.amount / 2)
					add_child(pt)
			var es: Array = c.trio.escoltas()
			for q in 2:
				var pt: GPUParticles3D = v["polvos_trio"][q]
				var e: CocheSim = es[q] if q < es.size() else null
				pt.emitting = e != null and e.en_suelo and not c.asfalto and absf(e.vf) > 5.0 and polvo.visible
				if e != null:
					pt.global_position = e.transformacion() * Vector3(0, 0.2, -1.7)
					pt.amount_ratio = polvo.amount_ratio
	if tras_visual.is_valid():          # con todos los jugadores ya en su sitio de este fotograma
		tras_visual.call(dt)
		tras_visual = Callable()
	_bidones_volando(dt)
	_montar_rotos()
	_mover_trozos(dt)
	_mover_fuegos(dt)

	_humo_t -= dt
	if _humo_t <= 0.0:
		_humo_t = 0.5
		_repartir_humo()
	for e in humo_pool:
		var c: CocheSim = e["coche"]
		var h: GPUParticles3D = e["nodo"]
		if c == null:
			h.emitting = false
			continue
		h.global_position = c.transformacion() * Vector3(-0.5, 0.6, -2.0)
		h.amount_ratio = clampf(float(c.st["humo"]) * (0.3 + 0.7 * c.rpm) / 2.5, 0.05, 1.0)
		h.emitting = c.motor_on


## Garrafas del techo con física de muelle: botan con los baches, se deslizan al frenar y girar,
## saltan con los golpes; la que se vacía sale volando.
func _bidones(c: CocheSim, v: Dictionary, dt: float) -> void:
	if dt <= 0.0:
		return
	var nodo: Node3D = v["nodo"]
	var lista: Array = v["bidones"]
	var techo := float(v["techo"])
	var huecos := [Vector3(-0.42, techo + 0.24, 0.1), Vector3(0.42, techo + 0.24, 0.1), Vector3(-0.42, techo + 0.24, 0.45), Vector3(0.42, techo + 0.24, 0.45)]
	var info_b: Dictionary = nodo.get_meta("info")
	if info_b.has("bidones"):
		var bb: Vector3 = info_b["bidones"]
		huecos = [bb + Vector3(-0.3, 0, 0), bb + Vector3(0.3, 0, 0), bb + Vector3(-0.3, 0, 0.36), bb + Vector3(0.3, 0, 0.36)]
	var quiero := mini(4, c.garrafas.size())
	while lista.size() < quiero:
		var mi := MeshInstance3D.new()
		mi.mesh = ModeloCoche.malla_bidon()
		mi.layers = 1 << (14 + c.jugador % 4)
		mi.visible = not bool(c.cfg.get("limpio", false))
		nodo.add_child(mi)
		lista.append({"nodo": mi, "base": huecos[lista.size()], "o": Vector3(0, 0.25, 0), "vo": Vector3.ZERO})
	while lista.size() > quiero:
		var b: Dictionary = lista.pop_back()
		_soltar_bidon(b["nodo"], c)
	# aceleración del coche en sus propios ejes
	var vel_real := (c.pos - (v["pos_prev"] as Vector3)) / dt
	var acel := ((vel_real - (v["vel_prev"] as Vector3)) / dt).limit_length(60.0)
	v["pos_prev"] = c.pos
	v["vel_prev"] = vel_real
	var a_loc := c.base.inverse() * acel
	var golpe_nuevo := c.golpe > float(v["golpe_prev"]) + 0.15
	v["golpe_prev"] = c.golpe
	for b in lista:
		var o: Vector3 = b["o"]
		var vo: Vector3 = b["vo"]
		if golpe_nuevo:
			vo += Vector3(randf_range(-1.5, 1.5), randf_range(1.5, 3.5) * c.golpe, randf_range(-1.5, 1.5))
		var ac := Vector3(-a_loc.x * 0.6 - 70.0 * o.x - 7.0 * vo.x, -9.8 - clampf(a_loc.y, -30.0, 30.0), -a_loc.z * 0.6 - 70.0 * o.z - 7.0 * vo.z)
		vo += ac * dt
		o += vo * dt
		if o.y < 0.0:
			o.y = 0.0
			if vo.y < 0.0:
				vo.y = -vo.y * 0.3
				vo.x *= 0.8
				vo.z *= 0.8
		o.y = minf(o.y, 0.5)
		for eje in [0, 2]:
			if absf(o[eje]) > 0.17:
				o[eje] = signf(o[eje]) * 0.17
				vo[eje] = -vo[eje] * 0.25
		b["o"] = o
		b["vo"] = vo
		var mi: MeshInstance3D = b["nodo"]
		mi.position = (b["base"] as Vector3) + o
		mi.rotation = Vector3(clampf(o.z * 2.5 + vo.z * 0.08, -0.6, 0.6), vo.x * 0.05, clampf(-o.x * 2.5 - vo.x * 0.08, -0.6, 0.6))


func _bidones_volando(dt: float) -> void:
	for k in range(_bidones_sueltos.size() - 1, -1, -1):
		var s: Dictionary = _bidones_sueltos[k]
		var n3: Node3D = s["nodo"]
		s["t"] = float(s["t"]) - dt
		var vv: Vector3 = s["vel"]
		vv.y -= 9.8 * dt
		n3.global_position += vv * dt
		var w: Vector3 = s.get("w", Vector3(7, 0, 4))
		var wl := w.length()
		if wl > 0.05:
			n3.global_basis = (Basis(w / wl, wl * dt) * n3.global_basis)
		var suelo := terreno.altura(n3.global_position.x, n3.global_position.z, n3.global_position.y) + float(s.get("apoyo", 0.15))
		if n3.global_position.y < suelo:
			n3.global_position.y = suelo
			if s.get("rueda", false):
				# una rueda suelta sigue rodando de pie y dando botes
				vv = Vector3(vv.x * (1.0 - 0.35 * dt), maxf(absf(vv.y) * 0.45, 0.0) if absf(vv.y) > 1.2 else 0.0, vv.z * (1.0 - 0.35 * dt))
				var vh := Vector2(vv.x, vv.z).length()
				s["w"] = Vector3(vv.z, 0, -vv.x) / maxf(0.2, float(s["apoyo"]))
				if vh < 1.0:
					s["rueda"] = false
					s["apoyo"] = 0.12
			else:
				# las chapas botan, se arrastran y acaban tumbadas
				vv = Vector3(vv.x * 0.62, absf(vv.y) * 0.32 if absf(vv.y) > 1.0 else 0.0, vv.z * 0.62)
				s["w"] = w * (0.55 if absf(vv.y) > 0.5 else maxf(0.0, 1.0 - dt * 9.0))
		s["vel"] = vv
		if s.has("estela"):
			var es: Dictionary = s["estela"]
			(es["p"] as Node3D).global_position = n3.global_position
			s["estela_t"] = float(s["estela_t"]) - dt
			if float(s["estela_t"]) <= 0.0:
				_quitar_estela(s)
		if float(s["t"]) <= 0.0:
			_quitar_estela(s)
			n3.queue_free()
			_bidones_sueltos.remove_at(k)
		elif float(s["t"]) < 0.4:
			n3.scale = n3.scale.normalized() * 1.7320508 * maxf(0.02, float(s["t"]) / 0.4) * float(s.get("esc", 1.0))


# ------------------------------------------------------------------ piezas arrancadas

var _roturas: Array = []          # trabajos pendientes: {c, v, cfg, antes, id}
var _tarea := -1
var _trozos: MultiMesh
var _trozos_v: Array = []         # [pos, vel, eje, giro, ángulo, tiempo, tamaño, suelo]
var _chispas: Array = []
var _chispa_n := 0
const N_TROZOS := 64


# ------------------------------------------------------------------ sombras y luces en el suelo

var _sombras: MultiMeshInstance3D
var _luces: MultiMeshInstance3D

func _crear_sombras() -> void:
	if Datos.compatible:
		return
	var m := Sombras.material(Sombras.SHADER)
	m.set_shader_parameter("sol", clima.sol.global_basis.z.normalized())
	m.set_shader_parameter("tinte", Vector3(clima.color_sombra.r, clima.color_sombra.g, clima.color_sombra.b))
	m.set_shader_parameter("fuerza", clima.fuerza_sombra)
	m.render_priority = -1
	_sombras = Sombras.grupo(Sombras.malla(), m, coches.size() + 24)
	_sombras.layers = CAPA_RIVALES
	add_child(_sombras)
	if _somb_real:
		# en el ordenador el mapa de sombras puede con todos: la sombra es la de verdad, también de unos coches sobre otros
		for g: Dictionary in grupos_ia.values() + grupos_ruedas.values() + grupos_lejos.values() + grupos_rem.values():
			(g["mi"] as MultiMeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	else:
		# en el móvil, los más cercanos proyectan su propia malla (alas, vela, llantas…) aplastada contra el suelo
		for g: Dictionary in grupos_ia.values():
			g["ms"] = _grupo_silueta((g["mm"] as MultiMesh).mesh, mini((g["coches"] as Array).size(), _max_silueta))
		for g: Dictionary in grupos_ruedas.values():
			g["ms"] = _grupo_silueta((g["mm"] as MultiMesh).mesh, 0)
	if clima.fuerza_faros > 0.0:
		var ml := Sombras.material(Sombras.SHADER_LUZ)
		ml.set_shader_parameter("fuerza", clima.fuerza_faros)
		_luces = Sombras.grupo(Sombras.malla_luz(), ml, coches.size())
		_luces.layers = CAPA_RIVALES
		add_child(_luces)


func _grupo_silueta(malla_s: Mesh, n: int) -> MultiMeshInstance3D:
	var mi := Sombras.grupo(malla_s, _sombras.material_override, n)
	mi.layers = CAPA_RIVALES
	add_child(mi)
	return mi


## Altura del coche sobre el suelo en el que cae su sombra
func _alto_sombra(c: CocheSim, tr: Transform3D, n: Vector3) -> float:
	if c.volcado_t > 0.0:
		return tr.origin.dot(n) - c.pos.dot(n)
	return 0.0 if c.en_suelo else maxf(0.0, tr.origin.y - terreno.altura(tr.origin.x, tr.origin.z, tr.origin.y))


## Sombra con la forma exacta: la misma malla del coche (y sus ruedas) aplastada en la dirección del sol
func _poner_silueta(c: CocheSim, tr: Transform3D, cuerpo: Transform3D, mi: MultiMeshInstance3D) -> void:
	var n := c.normal_suelo if c.en_suelo else Vector3.UP
	var h := _alto_sombra(c, tr, n) + (cuerpo.origin - tr.origin).dot(n)
	var mm := mi.multimesh
	var k: int = _n_sil.get(mi, 0)
	if k >= mm.instance_count:
		_crecer(mm, k + 4)
	mm.set_instance_transform(k, cuerpo)
	mm.set_instance_custom_data(k, Color(n.x, n.y, n.z, h))
	_n_sil[mi] = k + 1


func _poner_silueta_rueda(c: CocheSim, tr: Transform3D, rueda: Transform3D, mi: MultiMeshInstance3D) -> void:
	var n := c.normal_suelo if c.en_suelo else Vector3.UP
	var mm := mi.multimesh
	var k: int = _n_sil.get(mi, 0)
	if k >= mm.instance_count:
		_crecer(mm, k + 24)
	mm.set_instance_transform(k, rueda)
	mm.set_instance_custom_data(k, Color(n.x, n.y, n.z, _alto_sombra(c, tr, n) + (rueda.origin - tr.origin).dot(n)))
	_n_sil[mi] = k + 1


## Al agrandar un MultiMesh se pierde lo que tenía: se vuelve a poner
func _crecer(mm: MultiMesh, n: int) -> void:
	var t: Array = []
	for i in mm.instance_count:
		t.append([mm.get_instance_transform(i), mm.get_instance_custom_data(i)])
	mm.instance_count = n
	for i in t.size():
		mm.set_instance_transform(i, t[i][0])
		mm.set_instance_custom_data(i, t[i][1])


var _n_sil := {}
var _max_silueta := 3 if Datos.graficos_bajos else 5      # rivales con sombra exacta (los más cercanos a cada cámara)
var _somb_real := false


func _poner_sombra(c: CocheSim, tr: Transform3D, info: Dictionary) -> void:
	if _en_el_aire(c):
		return
	var n := c.normal_suelo if c.en_suelo or c.via >= 0 else Vector3.UP
	var h := _alto_sombra(c, tr, n) if c.via < 0 else -c.via_p.y - 0.001          # negativo: por la pared, a plomo sobre la pista
	var mm := _sombras.multimesh
	if _n_som >= mm.instance_count:
		_crecer(mm, _n_som + 8)
	mm.set_instance_transform(_n_som, tr * Transform3D(Basis().scaled(Vector3(float(info["ancho"]), float(info["techo"]), float(info["largo"]))), Vector3.ZERO))
	mm.set_instance_custom_data(_n_som, Color(n.x, n.y, n.z, h))
	_n_som += 1


## Volando por el cañón o cayendo desde el puente: no hay suelo cerca donde dar sombra
func _en_el_aire(c: CocheSim) -> bool:
	return c.via >= 0 and c.via < 99 and c.via_s > CocheSim.Vias.BOCA and str(Torre.vias[c.via]["nom"]) == "cañón" or c.cae and c.pos.y > terreno.altura(c.pos.x, c.pos.z, c.pos.y) + 60.0


func _sombra_remolque(c: CocheSim) -> void:
	if _en_el_aire(c):
		return
	for m: Remolque in c.rem.todos():
		_pon_sombra_remolque(m, c.via >= 0)


func _pon_sombra_remolque(m: Remolque, por_via := false) -> void:
	var t: Dictionary = m.t
	var mm := _sombras.multimesh
	if _n_som >= mm.instance_count:
		_crecer(mm, _n_som + 8)
	var n: Vector3 = m.base.y
	mm.set_instance_transform(_n_som, Transform3D(m.base, m.centro()) * Transform3D(Basis().scaled(Vector3(float(t["ancho"]), float(t["alto"]), float(t["largo"]))), Vector3.ZERO))
	mm.set_instance_custom_data(_n_som, Color(n.x, n.y, n.z, -0.001 if por_via else maxf(0.0, m.pos.y - terreno.altura(m.pos.x, m.pos.z, m.pos.y))))
	_n_som += 1


## Mancha de los faros en el suelo; largo = 1 los de serie, más con mejores luces
func _poner_luz(c: CocheSim, tr: Transform3D, info: Dictionary, largo: float) -> void:
	if _luces == null or c.roto_en_carrera or c.volcado_t > 0.0:
		return
	var n := c.normal_suelo if c.en_suelo else Vector3.UP
	_luces.multimesh.set_instance_transform(_n_luz, tr * Transform3D(Basis().scaled(Vector3(lerpf(1.0, largo, 0.4), 1.0, largo)), Vector3(0, 0, float(info["largo"]) * 0.5)))
	_luces.multimesh.set_instance_custom_data(_n_luz, Color(n.x, n.y, n.z, 0.0 if c.en_suelo else tr.origin.y - terreno.altura(tr.origin.x, tr.origin.z, tr.origin.y)))
	_n_luz += 1


var _somb_dentro := false
var _n_som := 0
var _n_luz := 0


func _romper_visual(c: CocheSim, v: Dictionary, id: String) -> void:
	var nodo: Node3D = v["nodo"]
	if id.begins_with("rueda"):
		var k := int(id.substr(5))
		var piv: Node3D = nodo.get_meta("ruedas")[k] if k < (nodo.get_meta("ruedas") as Array).size() else null
		if piv == null:
			return
		var mia: MeshInstance3D = piv.get_child(0)
		var suelta := MeshInstance3D.new()
		suelta.mesh = mia.mesh
		suelta.layers = mia.layers
		var raiz := Node3D.new()
		add_child(raiz)
		raiz.global_position = piv.global_position + Vector3(0, 0.2, 0)
		raiz.global_basis = nodo.global_basis.orthonormalized()
		var rr := float(nodo.get_meta("radio"))
		suelta.scale = Vector3(float((nodo.get_meta("info") as Dictionary)["ancho_rueda"]), rr, rr)
		raiz.add_child(suelta)
		var fuera := nodo.global_basis.x.normalized() * signf((v["bases_ruedas"][k] as Vector3).x)
		_bidones_sueltos.append({"nodo": raiz, "vel": c.vel * 1.05 + fuera * 3.0 + Vector3(0, 4.0, 0), "t": 9.0, "rueda": true, "apoyo": rr, "w": nodo.global_basis.x * (c.vf / rr)})
		_saltar_trozos(piv.global_position, c.vel, 10, Color(0.12, 0.12, 0.12))
		_reventar(piv.global_position, c.vel)
		_echar_chispas(piv.global_position)
		return
	var antes: Dictionary = c.cfg.duplicate(true)
	if Roturas.CHAPA.has(id) and id != "aleron":
		(antes["quitado"] as Array).erase(id)
	else:
		antes["niv"][id] = 1 if id != "aleron" else maxi(1, int((c.fuente if not c.fuente.is_empty() else c.cfg).get("niv", {}).get("aleron", 1)))
	var cfg_vis: Dictionary = c.cfg.duplicate(true)
	cfg_vis["garrafas"] = []
	cfg_vis["_susp_viva"] = true
	cfg_vis["_sin_remolque"] = true
	cfg_vis["_vivo"] = v.has("vida")
	_roturas.append({"c": c, "v": v, "cfg": cfg_vis, "antes": antes, "id": id, "listo": false})
	var p := nodo.global_transform * Vector3(0, float(v["techo"]) * 0.6, 0)
	if id == "cristales":
		_saltar_trozos(p, c.vel, 26, Color(0.7, 0.85, 0.9))
	else:
		_saltar_trozos(p, c.vel, 12, Color.html(str(c.cfg.get("c1", "c83a24"))))
		_reventar(p, c.vel)
		_echar_chispas(p)
	# cuantas más piezas ha perdido, más fácil es que se prenda
	if randf() < 0.25 + 0.15 * c.rotas.size() + (0.35 if c.fuga > 0.0 else 0.0):
		c.fuego_t = maxf(c.fuego_t, randf_range(4.0, 8.0))


## El coche sin la pieza se monta en otro hilo (en un móvil son varios fotogramas) y aquí solo se cambia la malla
func _montar_rotos() -> void:
	if _roturas.is_empty():
		return
	var t: Dictionary = _roturas[0]
	if _tarea < 0:
		_tarea = WorkerThreadPool.add_task(Roturas.montar.bind(t), false, "piezas rotas")
		return
	if not WorkerThreadPool.is_task_completed(_tarea):
		return
	WorkerThreadPool.wait_for_task_completion(_tarea)
	_tarea = -1
	_roturas.pop_front()
	var c: CocheSim = t["c"]
	var v: Dictionary = t["v"]
	if not t["listo"] or visuales[c.jugador] != v:
		return          # mientras tanto se ha montado otro coche
	var nodo: Node3D = v["nodo"]
	var cuerpo: MeshInstance3D = nodo.get_node("Cuerpo")
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t["matrices"])
	cuerpo.mesh = am
	var info: Dictionary = nodo.get_meta("info")
	info["techo"] = t["info"]["techo"]
	if v.has("reactores") and not (t["info"] as Dictionary).has("reactores"):
		for rx in v["reactores"]:
			(rx[0] as GPUParticles3D).emitting = false
	for q in t["sueltas"]:
		var ms := ArrayMesh.new()
		ms.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, q[0])
		var mi := MeshInstance3D.new()
		mi.mesh = ms
		mi.material_override = cuerpo.material_override
		mi.layers = cuerpo.layers
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		var c0: Vector3 = q[1]
		mi.global_transform = Transform3D(nodo.global_basis, nodo.global_transform * c0)
		var fuera := nodo.global_basis * Vector3(signf(c0.x) * minf(1.0, absf(c0.x)) * 3.0, 0, clampf(c0.z, -1.5, 1.5) * 1.2)
		var caja := ms.get_aabb().size
		_bidones_sueltos.append({"nodo": mi, "vel": c.vel * 0.72 + fuera + Vector3(randf_range(-1, 1), randf_range(3.5, 6.0), randf_range(-1, 1)), "t": 9.0,
			"w": Vector3(randf_range(-7, 7), randf_range(-3, 3), randf_range(-6, 6)), "apoyo": clampf(minf(caja.x, minf(caja.y, caja.z)) * 0.5, 0.05, 0.6)})
		_poner_estela(_bidones_sueltos[-1], c.fuego_t > 0.0)
	while _bidones_sueltos.size() > 18:
		_quitar_estela(_bidones_sueltos[0])
		(_bidones_sueltos[0]["nodo"] as Node3D).queue_free()
		_bidones_sueltos.pop_front()


## Trocitos de chapa, plástico o cristal que saltan en los golpes (todos los coches), en un solo dibujo
func _saltar_trozos(p: Vector3, vel: Vector3, n: int, col: Color) -> void:
	if _trozos == null:
		_trozos = MultiMesh.new()
		_trozos.transform_format = MultiMesh.TRANSFORM_3D
		_trozos.use_colors = true
		var s := Malla3.new()
		s.trian(Vector3(-0.5, 0, -0.35), Vector3(0.45, 0.06, -0.3), Vector3(0.3, 0, 0.4), Color.WHITE, Malla3.LISA, Vector3.UP)
		s.trian(Vector3(-0.5, 0, -0.35), Vector3(0.3, 0, 0.4), Vector3(-0.3, 0.12, 0.35), Color.WHITE, Malla3.LISA, Vector3.UP)
		_trozos.mesh = s.malla()
		_trozos.instance_count = N_TROZOS
		for i in N_TROZOS:
			_trozos.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3(0, -500, 0)))
			_trozos.set_instance_color(i, Color.WHITE)
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = _trozos
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.5
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-9000, -500, -9000), Vector3(18000, 1000, 18000))
		add_child(mi)
	var suelo := terreno.altura(p.x, p.z, p.y) + 0.03
	for i in n:
		if _trozos_v.size() >= N_TROZOS:
			_trozos_v.pop_front()
		var d := Vector3(randf_range(-1, 1), randf_range(0.3, 1.2), randf_range(-1, 1))
		_trozos_v.append([p + d * 0.5, vel * randf_range(0.5, 0.95) + d * randf_range(2.0, 5.0), Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5).normalized(), randf_range(6.0, 20.0), randf() * TAU,
			randf_range(1.2, 2.6), randf_range(0.1, 0.32), suelo, col.lightened(randf() * 0.15)])


func _mover_trozos(dt: float) -> void:
	# golpes de los coches que se ven: chispas y trocitos
	for c: CocheSim in coches:
		if c.golpe > c.golpe_visto + 0.22 and not _focos_cam.is_empty():
			var d := INF
			for f: Vector3 in _focos_cam:
				d = minf(d, c.pos.distance_squared_to(f))
			if d < 65.0 * 65.0:
				var p := c.pos + Vector3(0, 0.7, 0) + c.golpe_dir * 1.4
				if c.golpe > 0.34:
					_saltar_trozos(p, c.vel, 2 + int(c.golpe * 4.0), Color.html(str(c.cfg.get("c1", "c83a24"))) if randf() < 0.6 else Color(0.13, 0.13, 0.14))
				if c.golpe_dir != Vector3.ZERO:
					_echar_chispas(p)
				# un golpe gordo prende el motor (con el depósito goteando, casi seguro)
				if c.golpe > 0.6 and randf() < (0.6 if c.fuga > 0.0 else 0.22):
					c.fuego_t = maxf(c.fuego_t, randf_range(3.0, 7.0))
		c.golpe_visto = c.golpe
		if c.golpe < 0.05:
			c.golpe_dir = Vector3.ZERO
	if _trozos == null:
		return
	for i in N_TROZOS:
		if i >= _trozos_v.size():
			_trozos.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3(0, -500, 0)))
			continue
		var q: Array = _trozos_v[i]
		q[5] -= dt
		q[1].y -= 11.0 * dt
		q[0] += q[1] * dt
		q[4] += q[3] * dt
		if q[0].y < q[7]:
			q[0].y = q[7]
			q[1] = Vector3(q[1].x * 0.5, absf(q[1].y) * 0.3, q[1].z * 0.5)
			q[3] *= 0.5
		var e: float = q[6] * clampf(q[5] * 3.0, 0.0, 1.0)
		_trozos.set_instance_transform(i, Transform3D(Basis(q[2], q[4]).scaled(Vector3(e, e, e)), q[0]))
		_trozos.set_instance_color(i, q[8])
	while not _trozos_v.is_empty() and float(_trozos_v[0][5]) <= 0.0:
		_trozos_v.pop_front()


# ------------------------------------------------------------------ fuego y humo de los golpes

var _estelas: Array = []          # {p, libre, fuego}: rastro de humo (o de fuego) de las piezas que vuelan
var _polvazos: Array = []
var _polvazo_n := 0
var _fuegos: Array = []           # {llamas, humo, luz, coche}
var _fuego_mira := 0.0
var _estreno := 0.8

func _crear_fuegos() -> void:
	for i in (3 if Datos.graficos_bajos else (4 if OS.has_feature("mobile") else 6)):
		var ll := Efectos.llamas()
		var hu := Efectos.humo_negro()
		add_child(ll)
		add_child(hu)
		var luz: OmniLight3D = null
		if i < 2 and not Datos.graficos_bajos and not Datos.compatible:
			luz = OmniLight3D.new()
			luz.light_color = Color(1.0, 0.5, 0.16)
			luz.omni_range = 8.0
			luz.light_energy = 0.0
			luz.shadow_enabled = false
			luz.visible = false
			add_child(luz)
		_fuegos.append({"llamas": ll, "humo": hu, "luz": luz, "coche": null})
	for i in 4:
		var con_fuego := i % 2 == 1
		var e := Efectos.llamas(14, 0.55) if con_fuego else Efectos.humo_negro(16)
		add_child(e)
		_estelas.append({"p": e, "libre": true, "fuego": con_fuego})
	for i in 2:
		var pv := Efectos.reventon()
		add_child(pv)
		_polvazos.append(pv)


func _poner_estela(s: Dictionary, ardiendo: bool) -> void:
	for e: Dictionary in _estelas:
		if e["libre"] and e["fuego"] == ardiendo:
			e["libre"] = false
			s["estela"] = e
			s["estela_t"] = 2.6
			(e["p"] as GPUParticles3D).global_position = (s["nodo"] as Node3D).global_position
			(e["p"] as GPUParticles3D).emitting = true
			return


func _quitar_estela(s: Dictionary) -> void:
	if s.has("estela"):
		s["estela"]["libre"] = true
		(s["estela"]["p"] as GPUParticles3D).emitting = false
		s.erase("estela")


func _reventar(p: Vector3, vel: Vector3) -> void:
	if _polvazos.is_empty():
		return
	var g: GPUParticles3D = _polvazos[_polvazo_n % _polvazos.size()]
	_polvazo_n += 1
	g.global_position = p + vel * 0.03
	g.restart()
	g.emitting = true


## Reparte los fuegos: primero los jugadores y luego los rivales más cercanos que ardan o echen humo
func _mover_fuegos(dt: float) -> void:
	if _fuegos.is_empty():
		return
	if _estreno > 0.0:
		_estreno -= dt          # bajo tierra, para que la gráfica los prepare antes de salir
		if _estreno <= 0.0:
			for e: Dictionary in _estelas:
				(e["p"] as GPUParticles3D).emitting = false
		return
	for c: CocheSim in coches:
		c.fuego_t = maxf(0.0, c.fuego_t - dt) if c.golf == null else 0.0          # el abuelo no arde
		# al volcar, a veces se prende
		var v := c.volcado_t > 0.0
		if v and not c._volc_visto and randf() < 0.45:
			c.fuego_t = maxf(c.fuego_t, randf_range(3.0, 6.0))
		c._volc_visto = v
	_fuego_mira -= dt
	if _fuego_mira <= 0.0:
		_fuego_mira = 0.2
		var quieren: Array = []
		for c: CocheSim in coches:
			var tocado := c.es_jugador and c.rotas.size() >= 3
			if c.golf != null or c.fuego_t <= 0.0 and not c.roto_en_carrera and not tocado:
				continue
			var d := 0.0
			if not c.es_jugador:
				d = INF
				for f: Vector3 in _focos_cam:
					d = minf(d, c.pos.distance_squared_to(f))
				if d > 140.0 * 140.0:
					continue
			quieren.append([d, c])
		quieren.sort_custom(func(a, b): return a[0] < b[0])
		var eligidos: Array = quieren.slice(0, _fuegos.size()).map(func(q): return q[1])
		for e: Dictionary in _fuegos:
			if e["coche"] != null and not eligidos.has(e["coche"]):
				e["coche"] = null
			elif e["coche"] != null:
				eligidos.erase(e["coche"])
		for e: Dictionary in _fuegos:
			if e["coche"] == null and not eligidos.is_empty():
				e["coche"] = eligidos.pop_front()
	for e: Dictionary in _fuegos:
		var c: CocheSim = e["coche"]
		var ll: GPUParticles3D = e["llamas"]
		var hu: GPUParticles3D = e["humo"]
		var luz: OmniLight3D = e["luz"]
		if c == null:
			ll.emitting = false
			hu.emitting = false
			if luz:
				luz.visible = false
			continue
		var tr := c.transformacion()
		if c.es_jugador:
			tr = (visuales[c.jugador]["nodo"] as Node3D).global_transform
		else:
			tr.origin += c.vel * c.dt_acum
		var p := tr * Vector3(0, c.alto_capo, c.semi * 0.72 if c.semi < 2.2 else c.semi + 0.3)
		var arde := c.fuego_t > 0.0 or c.roto_en_carrera
		ll.global_position = p
		hu.global_position = p + Vector3(0, 0.35, 0)
		ll.emitting = arde
		ll.amount_ratio = 1.0 if c.fuego_t > 0.0 else 0.45
		hu.emitting = true
		hu.amount_ratio = 1.0 if arde else 0.3
		if luz:
			luz.visible = arde
			luz.global_position = p + Vector3(0, 0.7, 0)
			luz.light_energy = (1.0 if clima.tipo != Clima.Tipo.NOCHE else 1.7) * (1.0 + sin(tiempo * 23.0) * 0.22 + sin(tiempo * 37.0) * 0.16) * (1.0 if c.fuego_t > 0.0 else 0.5)
	# la chapa se va quemando
	for c: CocheSim in jugadores_coches:
		if c.fuego_t > 0.0 or c.roto_en_carrera:
			var vq: Dictionary = visuales[c.jugador]
			var q0 := float(vq.get("quemado", 0.0))
			var q1 := minf(0.25 if ModeloCoche.Bichos.TIPOS.has(str(c.cfg.get("carroceria", ""))) else 0.9, q0 + dt * 0.14)
			vq["quemado"] = q1
			if int(q1 * 30.0) != int(q0 * 30.0):
				(((vq["nodo"] as Node3D).get_node("Cuerpo") as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("quemado", q1)


func _echar_chispas(p: Vector3) -> void:
	p = M(p)
	Son.en("chispa", p, 0.3, 1.0, 40.0)
	if _chispas.size() < 3:
		var h := Efectos.chispas()
		add_child(h)
		_chispas.append(h)
	var g: GPUParticles3D = _chispas[_chispa_n % _chispas.size()]
	_chispa_n += 1
	g.global_position = p
	g.restart()
	g.emitting = true


func _exit_tree() -> void:
	ModeloCoche.Patas.suelo = Callable()
	if _tarea >= 0:
		WorkerThreadPool.wait_for_task_completion(_tarea)
		_tarea = -1


func _soltar_bidon(mi: MeshInstance3D, c: CocheSim) -> void:
	var gt := mi.global_transform
	mi.get_parent().remove_child(mi)
	add_child(mi)
	mi.global_transform = gt
	mi.layers = 1
	var lado := c.izquierda() * (1.0 if randf() < 0.5 else -1.0)
	_bidones_sueltos.append({"nodo": mi, "vel": c.vel * 0.8 + Vector3(0, 3.5, 0) + lado * 2.5, "t": 3.0})


func _repartir_humo() -> void:
	var refs: Array = []
	for c: CocheSim in jugadores_coches:
		refs.append(c.pos)
	if refs.is_empty() and not clasificacion.is_empty():
		refs.append(clasificacion[min(10, clasificacion.size() - 1)].pos)
	if refs.is_empty():
		return
	var cerca := ia.duplicate()
	cerca.sort_custom(func(a, b):
		var da := INF
		var db := INF
		for r in refs:
			da = minf(da, a.pos.distance_squared_to(r))
			db = minf(db, b.pos.distance_squared_to(r))
		return da < db)
	for i in humo_pool.size():
		humo_pool[i]["coche"] = cerca[i] if i < cerca.size() else null


# ------------------------------------------------------------------ red

const ESTADOS := ["espera", "cuenta", "corriendo", "fin"]


func empaquetar() -> PackedByteArray:
	var a := PackedFloat32Array([float(ESTADOS.find(estado)), cuenta, tiempo])
	a.append_array(clima.estado_red())
	if terreno.tumba != null:
		terreno.tumba.empaquetar(a)
	for c: CocheSim in coches:
		c.empaquetar(a)
	return a.to_byte_array()


func aplicar_snapshot(b: PackedByteArray) -> void:
	var a := b.to_float32_array()
	if a.size() < 7:
		return
	var e := int(a[0])
	if e >= 0 and e < ESTADOS.size() and estado != "fin":
		estado = ESTADOS[e]
	cuenta = a[1]
	tiempo = a[2]
	var i := clima.aplicar_red(a, 3)
	if terreno.tumba != null and (terreno.tumba.es_momia or i + 6 <= a.size()):
		i = terreno.tumba.desempaquetar(a, i)
	for c: CocheSim in coches:
		if i + CocheSim.TAM_RED > a.size():
			break
		if c.remoto:
			c.desempaquetar(a, i)
		i += CocheSim.TAM_RED


func empaquetar_propio() -> PackedByteArray:
	var a := PackedFloat32Array()
	jugadores_coches[mi_jugador].empaquetar(a)
	return a.to_byte_array()


func aplicar_coche(indice: int, b: PackedByteArray) -> void:
	if indice < 0 or indice >= jugadores_coches.size():
		return
	var a := b.to_float32_array()
	if a.size() >= CocheSim.TAM_RED:
		jugadores_coches[indice].desempaquetar(a, 0)
