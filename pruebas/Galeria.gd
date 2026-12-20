extends Node3D
## Galería de pruebas: monta un coche por cada pieza nueva y guarda una foto de cada uno.
## Uso: godot --path . res://pruebas/Galeria.tscn   (PYC_GALERIA=carpeta de salida)

const EJEMPLOS := [
	["Pack Carbón", "todoterreno", "serie", ["pack_carbon"], "carbon"],
	["Pack Vapor", "pickup", "serie", ["pack_vapor"], "vapor"],
	["Remolque 500 L", "ranchera", "serie", ["remolque_gasolina"], ""],
	["Parachoques remolcador", "camion", "taco", ["remolcador"], ""],
	["Orugas de tanque", "todoterreno", "oruga", [], ""],
	["Ruedas de carruaje", "funebre", "carruaje", [], ""],
	["Pinchos laterales", "buggy", "pinchos_lado", [], ""],
	["Cadenas de nieve", "pickup", "cadenas", [], ""],
	["Sin ruedas (futuro)", "prototipo", "sin_ruedas", [], "toberas"],
	["Dinosaurio + ventilador", "utilitario", "serie", ["dinosaurio", "ventilador"], ""],
	["Globo + ancla", "furgo", "serie", ["globo", "ancla"], ""],
	["Bola de demolición + rodillo", "camion", "serie", ["bola_demolicion", "rodillo"], ""],
	["Órgano + gatito + antena", "barchetta", "serie", ["organo", "gatito", "antena"], "humo"],
	["Paneles + rueda gigante + escoba", "cajon", "serie", ["paneles_nave", "rueda_gigante", "escoba"], ""],
	["Nevera + radar + imán + bocina", "ranchera", "serie", ["nevera", "radar_rally", "iman", "bocina_barco"], ""],
	["Confeti + cohete + eyectable + cama", "buggy", "serie", ["confeti", "cohete_botella", "asiento_eyectable", "cama_elastica"], ""],
]
const COLS := [Color(0.85, 0.2, 0.15), Color(0.15, 0.45, 0.85), Color(0.95, 0.75, 0.15), Color(0.2, 0.65, 0.3),
	Color(0.55, 0.3, 0.7), Color(0.9, 0.45, 0.1), Color(0.85, 0.85, 0.88), Color(0.2, 0.2, 0.22)]

var cam: Camera3D
var actual: Node3D


func _ready() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.62, 0.74, 0.9)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.75, 0.8)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, -35, 0)
	sol.light_energy = 1.25
	sol.shadow_enabled = true
	add_child(sol)
	var suelo := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 80)
	var ms := StandardMaterial3D.new()
	ms.albedo_color = Color(0.62, 0.48, 0.3)
	ms.roughness = 1.0
	pm.material = ms
	suelo.mesh = pm
	add_child(suelo)
	cam = Camera3D.new()
	cam.fov = 40
	add_child(cam)
	_hacer_fotos.call_deferred()


func _hacer_fotos() -> void:
	var salida := OS.get_environment("PYC_GALERIA")
	if salida == "":
		salida = "user://galeria"
	DirAccess.make_dir_recursive_absolute(salida)
	for i in EJEMPLOS.size():
		var ej: Array = EJEMPLOS[i]
		if actual:
			actual.queue_free()
		var cfg := Datos.coche_nuevo(ej[1])
		cfg["c1"] = COLS[i % COLS.size()].to_html(false)
		cfg["ruedas"] = ej[2]
		for id in ej[3]:
			if cfg["niv"].has(id):
				cfg["niv"][id] = 1
			else:
				printerr("GALERIA falta ", id)
		actual = ModeloCoche.construir(cfg)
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
		if ej[3].has("pack_carbon") or ej[3].has("remolque_gasolina") or ej[3].has("globo") or ej[3].has("bola_demolicion"):
			lejos = 13.5
		cam.position = Vector3(-lejos * 0.62, lejos * 0.38, lejos * 0.72) + Vector3(0, 0, -1.0 if lejos > 10 else 0.0)
		cam.look_at(Vector3(0, 1.3 if lejos < 10 else 2.0, -1.2 if lejos > 10 else 0.0))
		for f in 50:
			await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		img.save_png("%s/%02d.png" % [salida, i])
		printerr("GALERIA ", i, " ", ej[0])
	get_tree().quit()
