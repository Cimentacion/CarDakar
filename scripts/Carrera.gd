class_name Carrera
extends Node3D
## Una carrera: desierto, ruta con curvas, clima, 100 coches, armas, choques, clasificación y 60 s de reloj.
## El avance de cada coche se mide desde SU sitio de salida, así que da igual la fila en la que empieces.

signal terminada
signal arma_evento(d: Dictionary)
signal arma_golpe(coche_id: int, efecto: String, extra: Vector3)
signal pide_disparo(d: Dictionary)

const DURACION := 60.0
const N_COCHES := 100
var n_coches := 100           # 20 con gráficos bajos (el anfitrión manda en el online)
const RADIO_CHOQUE := 1.6
const COLUMNAS := 20

var terreno: Terreno
var clima: Clima
var armas: Armas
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
var _humo_t := 0.0
var rol := "local"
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
	var angulo := rng.randf() * TAU
	terreno = Terreno.new()
	terreno.radio = 320.0 if Datos.graficos_bajos else Terreno.RADIO
	terreno.calidad_baja = Datos.graficos_bajos
	add_child(terreno)
	terreno.configurar(semilla, angulo)
	terreno.construir()
	clima = Clima.new()
	add_child(clima)
	clima.configurar(tipo_clima, semilla + 5, terreno, (jugadores.size() <= 2 or rol != "local") and not Datos.graficos_bajos)
	# los faros brillan de noche y el polvo de los coches es de la arena de este mapa
	ModeloCoche.ambiente({Clima.Tipo.NOCHE: 1.0, Clima.Tipo.TORMENTA: 0.6, Clima.Tipo.ARENA: 0.45}.get(clima.tipo, 0.0),
		(terreno.mapa.get("fesh", Color(0.62, 0.48, 0.32)) as Color).lerp(terreno.mapa.get("erg", Color(0.62, 0.48, 0.32)), 0.5))
	clima.remoto = rol == "cliente"
	armas = Armas.new()
	armas.carrera = self
	armas.autoridad = rol != "cliente"
	add_child(armas)
	armas.evento.connect(func(d): arma_evento.emit(d))
	armas.golpe.connect(func(id, ef, ex): arma_golpe.emit(id, ef, ex))

	# parrilla: 5 filas de 20; los humanos delante en el centro. Igual en todos los aparatos.
	var huecos: Array = []
	for i in n_coches:
		huecos.append(i)
	var huecos_jug := [9, 10, 8, 11]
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
	for i in n_coches:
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
			c.ia_carril = rng_p.randf_range(-25.0, 25.0)
			c.remoto = rol == "cliente"
			hueco = huecos.pop_back()
			ia.append(c)
		var fila := hueco / COLUMNAS
		var col := hueco % COLUMNAS
		var av := -5.0 - fila * 7.0
		var la := (col - 9.5) * 4.8
		c.pos = terreno.punto(av, la)
		c.yaw = terreno.ruta.rumbo(0.0)
		c.ia_yaw = c.yaw
		c.avance = av
		c.avance_salida = av
		c.lateral = la
		c.ruta_idx = 0
		c.normal_suelo = terreno.normal(c.pos.x, c.pos.z)
		c._orientar()
		coches.append(c)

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
					c.pos = terreno.punto(av, la)
					c.yaw = terreno.ruta.rumbo(av)
					c.ia_yaw = c.yaw
					c.avance = av
					c.ruta_idx = terreno.ruta.indice(av)
					c.normal_suelo = terreno.normal(c.pos.x, c.pos.z)
					c._orientar()
				break
	_crear_multimesh()
	for c: CocheSim in jugadores_coches:
		_crear_visual(c)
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
	banderas = Banderas.new()
	add_child(banderas)
	banderas.construir(terreno, coches, clima)
	for i in 14:
		var h := Efectos.humo(28)
		h.emitting = false
		add_child(h)
		humo_pool.append({"nodo": h, "coche": null})
	if demo:
		estado = "corriendo"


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
		var g: Dictionary = grupos_ia[tipo]
		var malla := ModeloCoche.malla_ia_cfg(g["cfg"])
		g["info"] = malla.get_meta("info")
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
			mm.set_instance_custom_data(i, Color(i1, i2, int(c.cfg["patron"]), 0))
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
	# de lejos cada rival se pinta con la malla sencilla de su carrocería (ruedas incluidas, sin piezas)
	for c: CocheSim in ia:
		var tc: String = str(c.cfg.get("carroceria", "utilitario"))
		if not grupos_lejos.has(tc):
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
		viejo["marcador"].queue_free()
		if viejo.has("chorro"):
			viejo["chorro"].queue_free()
	var cfg_vis: Dictionary = c.cfg.duplicate()
	cfg_vis["garrafas"] = []   # las garrafas del techo van sueltas, con física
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
	if bool(c.st.get("sin_ruedas", false)):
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
		var h := Efectos.vapor(56) if energia == "vapor" else Efectos.humo(56)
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
	mt.albedo_color = Datos.COLORES[c.jugador % 4]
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
	et.modulate = Datos.COLORES[c.jugador % 4].lightened(0.3)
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
	while visuales.size() <= c.jugador:
		visuales.append(null)
	visuales[c.jugador] = v


## Capas de render: los rivales van en la 2 y cada humano en la 15+i, para que la vitrina del garaje
## enseñe solo tu coche
var _bidones_sueltos: Array = []
var publico: Publico
var banderas: Banderas
var _tick := 0
var grupos_lejos := {}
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
var _test_usa := OS.get_environment("PYC_USA").split(",", false)   # TODO-TESTEO: segundos en los que el bot pulsa CACHARRO
var _test_gancho := OS.get_environment("PYC_GANCHO") != ""   # TODO-TESTEO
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
	_crear_visual(c)


func empezar() -> void:
	estado = "cuenta"
	cuenta = 3.0
	tiempo = 0.0
	# ¿se romperá el motor trucado en esta carrera?
	for c: CocheSim in coches:
		if not c.remoto and not c.roto and rng.randf() < float(c.st["riesgo"]):
			c.rotura_t = rng.randf_range(6.0, 55.0)


func restante() -> float:
	return maxf(0.0, DURACION - tiempo)


func actualizar_terreno(focos: Array) -> void:
	_focos_cam = focos
	if terreno:
		var _qa := Time.get_ticks_usec()
		terreno.actualizar(focos, 2)
		if _perf:
			_pz["terreno_frame"] = int(_pz.get("terreno_frame", 0)) + Time.get_ticks_usec() - _qa


var _duracion := float(OS.get_environment("PYC_DURACION")) if OS.get_environment("PYC_DURACION") != "" else DURACION   # TODO-TESTEO: carreras más cortas
var _pz := {}
func _pt(k: String, t0: int) -> int:
	if not _perf:
		return 0
	var t1 := Time.get_ticks_usec()
	_pz[k] = int(_pz.get(k, 0)) + t1 - t0
	return t1


func _physics_process(dt: float) -> void:
	var _q := Time.get_ticks_usec()
	if _test_usa.size() > 0 and estado == "corriendo" and not jugadores_coches.is_empty() and int(tiempo * 2.0) != int((tiempo - dt) * 2.0):   # TODO-TESTEO
		var ct: CocheSim = jugadores_coches[0]
		printerr("CACH t=%.1f v=%.1f y=%.1f suelo=%s presion=%.2f bate=%.2f temp=%.2f cach_t=%.1f surf=%.1f alarma=%s comb=%.2f tapado=%s kg=%d hp=%d aviso=%s" % [tiempo, ct.vf, ct.pos.y - terreno.altura(ct.pos.x, ct.pos.z), ct.en_suelo,
			ct.presion, ct.bate, ct.temp, ct.cach_t, ct.surf_t, ct.alarma, ct.combustible, ct.tapado if ct.tapado_t > 0.0 else "-", int(ct.masa_kg()), int(ct.potencia_w() / 745.7 / 0.85), ct.aviso])
	var corriendo := estado == "corriendo"
	if estado == "cuenta":
		cuenta -= dt
		if cuenta <= 0.0 and rol != "cliente":
			estado = "corriendo"
	if corriendo and not demo:
		tiempo += dt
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
			c.disparar = c.arma != ""
			_ia_cacharro(c, dt * 4.0)
			if _test_usa.size() > 0:
				c.usa_cacharro = false
				for tr in OS.get_environment("PYC_RECIBE").split(",", false):      # "efecto:segundo:extra"
					var q := tr.split(":")
					if absf(tiempo - float(q[1])) < dt * 0.6:
						c.recibir(q[0], Vector3(float(q[2]) if q.size() > 2 else 0.0, 0, 0))
				for tu in _test_usa:
					if absf(tiempo - float(tu)) < dt * 0.6:
						c.usa_cacharro = true
						printerr("USA %s t=%.1f usos=%d v=%.1f" % [c.cacharro, tiempo, c.cach_usos, c.vf])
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
			if Entrada.pulsado(dev, "cacharro"):
				c.usa_cacharro = true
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
		if corriendo:
			_ia_decidir(c, dt * c.cada_lod)
			if c.confuso_t > 0.0:
				c.giro = clampf(c.giro + sin(tiempo * 6.0 + c.id) * 0.8, -1.0, 1.0)
				c.gas *= 0.8
			# nitro de los rivales: en recta y a fondo, de vez en cuando
			if c.nitro_cargas > 0 and c.gas > 0.9 and absf(c.giro) < 0.15 and randf() < dt * 0.1:
				c.usar_nitro()
			if c.cacharro != "":
				_ia_cacharro(c, dt * c.cada_lod)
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
	var calor: float = [1.05, 0.95, 1.2, 0.85, 0.8][clamp(int(clima.tipo), 0, 4)]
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
				c.dt_acum = 0.0
				movido = true
				if estado == "cuenta":
					# durante la cuenta atrás el coche se queda clavado en la parrilla (solo asienta la suspensión)
					c.pos.x = antes.x
					c.pos.z = antes.z
					c.vel.x = 0.0
					c.vel.z = 0.0
			locales.append(c)
			if corriendo and c.rotura_t > 0.0:
				c.rotura_t -= dt
				if c.rotura_t <= 0.0:
					c.rotura_t = -1.0
					c.romper_motor()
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
		if c.remoto or c.es_jugador or movido:
			_ruta(c)
	_q = _pt("paso+ruta", _q)
	_choques()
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

	_orden_t -= dt
	if _orden_t <= 0.0:
		_orden_t = 0.25
		_ordenar()


## Proyecta el coche sobre la ruta y le empuja de vuelta si se aleja demasiado
func _ruta(c: CocheSim) -> void:
	var r := terreno.ruta.proyectar(c.pos.x, c.pos.z, c.ruta_idx)
	c.avance = r.x
	c.lateral = r.y
	c.ruta_idx = int(r.z)
	c.progreso = c.avance - c.avance_salida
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
	if not c.remoto and absf(c.lateral) > Terreno.BORDE:
		var t := terreno.ruta.direccion(c.avance)
		var izq := Vector3(t.y, 0, -t.x)
		c.vel -= izq * signf(c.lateral) * 8.0 * get_physics_process_delta_time()
		if c.es_jugador and c.aviso_t <= 0.0:
			c.avisar("¡Te sales de la ruta!", 0.8)


func _ordenar() -> void:
	clasificacion = coches.duplicate()
	clasificacion.sort_custom(func(a, b): return a.progreso > b.progreso)
	for i in clasificacion.size():
		clasificacion[i].puesto = i + 1
		# rebufo: justo detrás de otro coche (lo aprovecha quien lleva piezas de rebufo)
		var c: CocheSim = clasificacion[i]
		c.en_rebufo = false
		if i > 0:
			var de: CocheSim = clasificacion[i - 1]
			c.en_rebufo = de.progreso - c.progreso < 14.0 and absf(de.lateral - c.lateral) < 3.5


func _choques() -> void:
	_rejilla.clear()
	for c: CocheSim in coches:
		var clave := Vector2i(int(floor(c.pos.x / 4.0)), int(floor(c.pos.z / 4.0)))
		if _rejilla.has(clave):
			_rejilla[clave].append(c)
		else:
			_rejilla[clave] = [c]
	var min_d := RADIO_CHOQUE * 2.0
	for c: CocheSim in coches:
		var cx := int(floor(c.pos.x / 4.0))
		var cz := int(floor(c.pos.z / 4.0))
		for ox in range(-1, 2):
			for oz in range(-1, 2):
				var lista = _rejilla.get(Vector2i(cx + ox, cz + oz))
				if lista == null:
					continue
				for o: CocheSim in lista:
					if o.id <= c.id:
						continue
					if _tick % 2 == 1 and not c.es_jugador and not o.es_jugador and c.cada_lod > 3:
						continue
					var dx := o.pos.x - c.pos.x
					var dz := o.pos.z - c.pos.z
					var d2 := dx * dx + dz * dz
					if d2 >= min_d * min_d or absf(o.pos.y - c.pos.y) > 1.6:
						continue
					if c.remoto and o.remoto:
						continue
					var d := sqrt(d2)
					var n := Vector3(dx / d, 0, dz / d) if d > 0.001 else Vector3(1, 0, 0)
					var kc := 0.0 if c.remoto else (1.0 if o.remoto else 0.5)
					var ko := 0.0 if o.remoto else (1.0 if c.remoto else 0.5)
					var meter := min_d - d
					c.pos -= n * meter * kc
					o.pos += n * meter * ko
					var rel := (o.vel - c.vel).dot(n)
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
								b2.avisar("¡TE HAN RAJADO UNA RUEDA!", 1.2)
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
						# (con tope: dos piezas de empujar juntas mandaban al otro a 500 km/h)
						c.vel -= n * minf(28.0, imp * mo * kc * 2.0 * clampf(po / pc, 0.2, 4.0))
						o.vel += n * minf(28.0, imp * mc * ko * 2.0 * clampf(pc / po, 0.2, 4.0))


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

func _ia_decidir(c: CocheSim, dt: float) -> void:
	c.ia_t -= dt
	if c.ia_t <= 0.0:
		c.ia_t = rng.randf_range(0.2, 0.35)
		var mirar := 10.0 + absf(c.vf) * 1.6
		var pw := float(c.st["hp"]) * 634.0 / float(c.st["masa_kg"])
		var carril := terreno.tramos.carril_ia(c.avance + mirar, clampf(c.ia_carril, -60.0, 60.0), pw, float(c.st["top"]))
		var objetivo := terreno.ruta.punto(c.avance + mirar, clampf(carril, -140.0, 140.0))
		var base := atan2(objetivo.x - c.pos.x, objetivo.y - c.pos.z)
		var mejor := base
		var coste_min := INF
		var mirar2 := 7.0 + absf(c.vf) * 1.2
		var h0 := terreno.altura(c.pos.x, c.pos.z)
		var debil := clampf(60.0 / maxf(1.0, float(c.st["hp"]) / float(c.st["masa_kg"]) * 1000.0), 0.05, 3.0)
		var desvios := [-0.5, -0.25, 0.0, 0.25, 0.5]
		if terreno.tramos.carril_preciso:
			desvios = [0.0]
		for off in desvios:
			var a: float = base + off
			var px := c.pos.x + sin(a) * mirar2
			var pz := c.pos.z + cos(a) * mirar2
			var sube := maxf(0.0, terreno.altura(px, pz) - h0) / mirar2
			var coste := sube * 18.0 * debil + terreno.blandura(px, pz) * 2.2 * float(c.st["arena"]) + absf(off) * 0.9
			if coste < coste_min:
				coste_min = coste
				mejor = a
		c.ia_yaw = mejor + rng.randf_range(-1.0, 1.0) * c.ia_nervio * (0.0 if terreno.tramos.carril_preciso else 1.0)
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
		tw.tween_property(at, "global_position", Vector3(detras.x, terreno.altura(detras.x, detras.z) + 0.25, detras.z), 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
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


func _luz_cueva(dt: float) -> void:
	var dentro := 0.0
	var calido := 0.0
	for c: CocheSim in jugadores_coches:
		if c.remoto:
			continue
		var tm := terreno.tramos
		tm.evaluar(c.pos.x, c.pos.z)
		var desp := 0.0
		for tq2: Dictionary in tm.lista:
			if int(tq2["tipo"]) == Tramos.OASIS and c.avance > float(tq2["P0"]) - 450.0 and c.avance < float(tq2["P1"]) + 200.0:
				desp = 1.0
		clima.despeje = move_toward(clima.despeje, desp, dt * 0.5)
		if tm.b_tipo == Tramos.OASIS:
			var tq := tm.b_tr
			if tm.b_a > float(tq["A0"]) - 2.0 and tm.b_a < float(tq["A1"]) + 2.0 and tm.b_l > float(tq["borde_-1"]) - 1.0 and tm.b_l < float(tq["borde_1"]) + 1.0:
				dentro = 1.0
				calido = 1.0
		if tm.b_tipo == Tramos.CUEVA:
			var tr := tm.b_tr
			var f: float = tr["f"]
			if tm.b_a > float(tr["a0"]) + f - 6.0 and tm.b_a < float(tr["a1"]) - f + 6.0 and absf(tm.b_l) < float(tr["ancho"]) * 0.5 + 7.0:
				dentro = 1.0
		break
	clima.interior = move_toward(clima.interior, dentro, dt * 1.5)
	if dentro > 0.5:
		clima.calido = calido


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
	_luz_cueva(dt)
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
			var lejos := d_cam >= dl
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
			mm.set_instance_transform(i, tr)
			if con_ruedas:
				for p in info["ruedas"]:
					mmr.set_instance_transform(k_rueda, tr * Transform3D(b, p))
					k_rueda += 1
		(g["mi"] as MultiMeshInstance3D).visible = cerca_g > 0
		if con_ruedas:
			n_rue[g["rt"]] = k_rueda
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
		nodo.transform = c.transformacion()
		v["marcador"].position = c.pos + Vector3(0, float(v["techo"]) + 1.6, 0)
		v["giro_ruedas"] += c.vf * dt / float(nodo.get_meta("radio"))
		var ruedas: Array = nodo.get_meta("ruedas")
		var bases: Array = v["bases_ruedas"]
		var radio := float(nodo.get_meta("radio"))
		for k in ruedas.size():
			var piv: Node3D = ruedas[k]
			piv.rotation = Vector3(v["giro_ruedas"], -c.giro * 0.45 if k < 2 else 0.0, 0)
			# rueda reventada: se hunde (el coche cojea de ese lado)
			if k < 4 and k < bases.size():
				var plana := c.estado_rueda(k) >= 1.0
				piv.position = (bases[k] as Vector3) - Vector3(0, radio * 0.3 if plana else 0.0, 0)
		var chorro: GPUParticles3D = v["chorro"]
		chorro.emitting = c.fuga > 0.0 and c.combustible > 0.0
		if chorro.emitting:
			chorro.global_transform = nodo.global_transform * Transform3D(Basis(), Vector3(0.75, 0.55, -1.1))
			chorro.amount_ratio = clampf(0.35 + c.fuga * 1.5, 0.35, 1.0)
		_bidones(c, v, dt)
		var humo_k := float(c.st["humo"]) * (0.35 + 0.65 * c.rpm)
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
		if str(c.cfg.get("carroceria", "")) == "transformer":
			var vel_h := Vector2(c.vel.x, c.vel.z).length()
			var paso_t: float = float(v.get("paso_t", 0.0)) + dt * clampf(vel_h * 0.35, 0.0, 7.0)
			v["paso_t"] = paso_t
			var cuerpo: Node3D = v["nodo"].get_child(0)
			var amp := clampf(vel_h / 8.0, 0.0, 1.0)
			cuerpo.position.y = absf(sin(paso_t)) * 0.45 * amp
			cuerpo.rotation.z = sin(paso_t) * 0.06 * amp
			cuerpo.rotation.x = -0.05 * amp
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
		polvo.global_position = nodo.global_transform * Vector3(0, 0.2, -1.6)
		polvo.emitting = c.en_suelo and (absf(c.vf) > 2.0 or c.patina or (c.atascado() and c.gas > 0.1))
		polvo.amount_ratio = clampf(0.3 + c.en_arena + absf(c.vf) / 20.0 + (0.5 if c.patina else 0.0), 0.2, 1.0)
	_bidones_volando(dt)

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
	var quiero := mini(4, c.garrafas.size())
	while lista.size() < quiero:
		var mi := MeshInstance3D.new()
		mi.mesh = ModeloCoche.malla_bidon()
		mi.layers = 1 << (14 + c.jugador % 4)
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
		s["vel"] = vv
		n3.global_position += vv * dt
		n3.rotate_x(dt * 7.0)
		n3.rotate_z(dt * 4.0)
		var suelo := terreno.altura(n3.global_position.x, n3.global_position.z) + 0.15
		if n3.global_position.y < suelo:
			n3.global_position.y = suelo
			s["vel"] = Vector3(vv.x * 0.5, absf(vv.y) * 0.35, vv.z * 0.5)
		if float(s["t"]) <= 0.0:
			n3.queue_free()
			_bidones_sueltos.remove_at(k)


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
