extends Node3D
## Galería de pruebas: monta un coche por cada pieza nueva y guarda una foto de cada uno.
## Uso: godot --path . res://pruebas/Galeria.tscn   (PYC_GALERIA=carpeta de salida)

const EJEMPLOS := [
	["Cosechadora", "cosechadora", "tractor", [], ""],
	["Furgoneta de helados", "furgoneta_helados", "mixtas", [], ""],
]
## PYC_LISTA="carroceria:ruedas:pieza+pieza:humo,..." cambia la lista de ejemplos sin tocar el código
var ejemplos: Array = EJEMPLOS
var detras := OS.get_environment("PYC_DETRAS") != ""
var cerca := float(OS.get_environment("PYC_CERCA")) if OS.get_environment("PYC_CERCA") != "" else 1.0
const COLS := [Color(0.85, 0.2, 0.15), Color(0.15, 0.45, 0.85), Color(0.95, 0.75, 0.15), Color(0.2, 0.65, 0.3),
	Color(0.55, 0.3, 0.7), Color(0.9, 0.45, 0.1), Color(0.85, 0.85, 0.88), Color(0.2, 0.2, 0.22)]

var cam: Camera3D
var actual: Node3D


func _ready() -> void:
	# misma luz que en una carrera despejada: cielo, tono y sol
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var ps := ProceduralSkyMaterial.new()
	ps.sky_top_color = Color(0.08, 0.27, 0.7)
	ps.sky_horizon_color = Color(0.72, 0.84, 0.95)
	ps.ground_horizon_color = Color(0.72, 0.6, 0.42)
	ps.ground_bottom_color = Color(0.5, 0.36, 0.2)
	sky.sky_material = ps
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.4
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 0.82
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.08
	e.adjustment_contrast = 1.1
	env.environment = e
	add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-38, -32, 0)
	sol.light_energy = 0.95
	sol.light_color = Color(1.0, 0.88, 0.72)
	sol.shadow_enabled = true
	add_child(sol)
	var suelo := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 80)
	var ms := StandardMaterial3D.new()
	ms.albedo_color = Color(0.5, 0.33, 0.17)
	ms.roughness = 1.0
	pm.material = ms
	suelo.mesh = pm
	add_child(suelo)
	cam = Camera3D.new()
	cam.fov = 40
	get_viewport().msaa_3d = Viewport.MSAA_2X
	add_child(cam)
	_hacer_fotos.call_deferred()


func _hacer_fotos() -> void:
	var salida := OS.get_environment("PYC_GALERIA")
	if OS.get_environment("PYC_LISTA") != "":
		ejemplos = []
		for e in OS.get_environment("PYC_LISTA").split(","):
			var q := Array(e.split(":"))
			while q.size() < 4:
				q.append("")
			ejemplos.append([q[0], q[0], q[1] if q[1] != "" else "mixtas", Array(str(q[2]).split("+", false)), q[3]])
	if salida == "":
		salida = "user://galeria"
	DirAccess.make_dir_recursive_absolute(salida)
	for i in ejemplos.size():
		var ej: Array = ejemplos[i]
		if actual:
			actual.queue_free()
		if str(ej[1]).begins_with("hito_"):
			# cosas grandes del desierto: "hito_avion"
			var idh := str(ej[1]).substr(5)
			var mh := MeshInstance3D.new()
			mh.mesh = preload("res://scripts/Hitos.gd").malla(idh)
			mh.material_override = ModeloCoche.material_rueda()
			actual = Node3D.new()
			actual.add_child(mh)
			add_child(actual)
			printerr("MALLA %s %d triángulos" % [idh, mh.mesh.get_faces().size() / 3])
			var dh := 24.0 if idh != "radiofaro" else 32.0
			cam.position = Vector3(-dh * 0.55, dh * 0.3, dh * 0.7) * cerca
			cam.look_at(Vector3(0, 2.0 if idh != "radiofaro" else 7.0, 0))
			for f in 4:
				await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%02d.png" % [salida, i])
			continue
		var cfg := Datos.coche_nuevo(ej[1])
		cfg["c1"] = COLS[i % COLS.size()].to_html(false) if OS.get_environment("PYC_COL") == "" else OS.get_environment("PYC_COL")
		cfg["ruedas"] = ej[2]
		if OS.get_environment("PYC_GARRAFA") == "":
			cfg["garrafas"] = []
		for id in ej[3]:
			if cfg["niv"].has(id):
				cfg["niv"][id] = 1
			else:
				printerr("GALERIA falta ", id)
		var t0 := Time.get_ticks_usec()
		actual = ModeloCoche.construir(cfg)
		var tris := 0
		for ch in actual.find_children("*", "MeshInstance3D", true, false):
			tris += (ch as MeshInstance3D).mesh.get_faces().size() / 3
		printerr("MALLA %s %d triángulos en %.1f ms" % [ej[1], tris, (Time.get_ticks_usec() - t0) / 1000.0])
		add_child(actual)
		var r: float = actual.get_meta("radio")
		actual.position.y = r if Datos.ruedas(ej[2]).get("visual", "") != "ninguna" else 0.55
		var fx: String = ej[4]
		for m: Marker3D in actual.get_meta("puntas"):
			if fx == "" and ej[3].is_empty():
				break
			var p: GPUParticles3D = Efectos.vapor(56) if fx == "vapor" else Efectos.humo(56)
			actual.add_child(p)
			p.position = m.position
			p.emitting = true
		if fx == "canon" and actual.has_meta("boca_canon"):
			var ch := Efectos.canonazo()
			actual.add_child(ch)
			ch.local_coords = true
			ch.position = actual.get_meta("boca_canon")
			ch.emitting = true
		if fx == "reactores":
			for pr in actual.get_meta("reactores", []):
				var fr := Efectos.canonazo()
				fr.amount = 30
				actual.add_child(fr)
				fr.local_coords = true
				fr.position = pr
				fr.emitting = true
		if fx == "carbon":
			var pal := Efectos.paladas_carbon()
			actual.add_child(pal)
			pal.position = Vector3(0, 1.6, -2.6)
		if fx == "toberas":
			for q in [Vector3(0.75, -0.3, 1.3), Vector3(-0.75, -0.3, 1.3), Vector3(0.75, -0.3, -1.3), Vector3(-0.75, -0.3, -1.3)]:
				var t := Efectos.tobera()
				actual.add_child(t)
				t.position = q
		# encuadre 3/4 desde delante a la izquierda; más lejos si lleva remolque o cosas altas
		var lejos := 9.5
		if ej[1] in ["camion", "locomotora", "tren_bala", "ocho_ruedas"]:
			lejos = 13.0
		if ej[1] in ["autobus", "tanque_pesado", "cisterna", "cosechadora"]:
			lejos = 16.0
		if ej[1] == "transformer" or ej[1] == "camion_minero":
			lejos = 24.0
		if ej[3].has("remolque_10000") or ej[3].has("remolque_gasolinera"):
			lejos = 19.0
		if ej[3].has("pack_carbon") or ej[3].has("remolque_misiles") or ej[3].has("remolque_gasolina") or ej[3].has("globo") or ej[3].has("bola_demolicion"):
			lejos = 13.5
		var alto_v := 1.3 if lejos < 10 else 2.0
		if ModeloCoche.Bichos.TIPOS.has(ej[1]):
			var caja := AABB()
			for ch: MeshInstance3D in actual.find_children("*", "MeshInstance3D", true, false):
				caja = caja.merge(ch.transform * ch.get_aabb()) if caja.size != Vector3.ZERO else ch.transform * ch.get_aabb()
			lejos = maxf(caja.size.length() * 1.28, 5.0)
			alto_v = caja.get_center().y
			actual.position.y = 0.0
		if ModeloCoche.Bichos.CON_PARTES.has(ej[1]):
			var vida = preload("res://scripts/Andante.gd").new()
			vida.empezar(actual, ej[1])
			for k in int(float(OS.get_environment("PYC_POSE")) * 30.0) + 2:
				if vida.tropa != null and OS.get_environment("PYC_GV") != "":
					vida.tropa.paso(float(OS.get_environment("PYC_GV")), 1.0, null, 1.0 / 30.0)          # en marcha, a esta velocidad
				else:
					vida.taller(1.0 / 30.0)
		if ModeloCoche.Bichos.TIPOS.has(ej[1]):
			cam.position = Vector3(-lejos * 0.6, lejos * 0.3, lejos * 0.7 * (-1.0 if detras else 1.0)) * cerca + Vector3(0, alto_v * 0.6, 0)
			cam.look_at(Vector3(0, alto_v, 0))
			if OS.get_environment("PYC_OJO") != "":      # "x:y:z:mx:my:mz" cámara a mano
				var oj := OS.get_environment("PYC_OJO").split_floats(":")
				cam.position = Vector3(oj[0], oj[1], oj[2])
				cam.look_at(Vector3(oj[3], oj[4], oj[5]))
			for f in 4:
				await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%02d.png" % [salida, i])
			continue
		cam.position = Vector3(-lejos * 0.62, lejos * 0.38, lejos * 0.72) + Vector3(0, 0, -1.0 if lejos > 10 else 0.0)
		if fx == "canon" or fx == "reactores":
			cam.position = Vector3(-8.5, 4.2, -9.5)
		cam.look_at(Vector3(0, 5.0 if ej[1] == "transformer" else (1.3 if lejos < 10 else 2.0), -4.0 if ej[3].has("remolque_10000") or ej[3].has("remolque_gasolinera") else (-1.2 if lejos > 10 else 0.0)))
		cam.position *= cerca
		if detras:
			cam.position.z *= -1.0
			cam.look_at(Vector3(0, 1.0, 0))
		for f in (50 if not ej[3].is_empty() or fx != "" else 4):
			await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		img.save_png("%s/%02d.png" % [salida, i])
		printerr("GALERIA ", i, " ", ej[0])
	get_tree().quit()
