extends Node
## Segundo paso del arranque, y este sí viaja en los parches (Arranque.gd va dentro del APK y no se puede cambiar).
## Los autoloads del APK ya han cargado código viejo antes de que se ponga el parche: Datos tira de Terreno, ModeloCoche…
## y esos se quedaban en la memoria con lo de antes. Con un APK antiguo y un parche nuevo, el juego abría pero no
## dejaba correr. Aquí se pone al día todo lo que se hubiera quedado viejo y luego se abre el juego.

const Novedades := preload("res://scripts/Novedades.gd")
const AUTOLOADS := ["Datos", "Entrada", "Red"]


func _ready() -> void:
	if int(Engine.get_meta("parche", 0)) > 0:
		_repasa()
	get_tree().change_scene_to_file.call_deferred("res://escenas/Juego.tscn")


func _repasa() -> void:
	var t0 := Time.get_ticks_msec()
	# texturas, mallas y demás que ya estuvieran cargadas del APK y el parche traiga cambiadas
	var otros := 0
	for r: String in Novedades.lee_dir(Novedades.PARCHE).get("f", {}):
		var q := "res://" + r.trim_suffix(".import").trim_suffix(".remap")
		if q.get_extension() in ["gd", "gdc", "cfg", "bin", "tscn", "scn", "gdshader"] or r.begins_with(".godot/"):
			continue
		if ResourceLoader.has_cached(q):
			ResourceLoader.load(q, "", ResourceLoader.CACHE_MODE_REPLACE)
			otros += 1
	# los guiones de los que tiran los autoloads, directamente o a través de otros: esos son los que ya estaban cargados
	var clases := {}
	for c: Dictionary in ProjectSettings.get_global_class_list():
		clases[str(c["class"])] = str(c["path"])
	var re := RegEx.new()
	re.compile("\\b[A-Z][A-Za-z0-9_]+\\b|res://scripts/[A-Za-z0-9_]+\\.gd")
	var rutas: Array = []
	var cola: Array = []
	for a: String in AUTOLOADS:
		cola.append(str(ProjectSettings.get_setting("autoload/" + a, "")).trim_prefix("*"))
	while not cola.is_empty():
		var r: String = cola.pop_back()
		if rutas.has(r) or not FileAccess.file_exists(r):
			continue
		rutas.append(r)
		var vistos := {}
		for m in re.search_all(FileAccess.get_file_as_string(r)):
			var q := m.get_string()
			if not vistos.has(q):
				vistos[q] = true
				if q.begins_with("res://"):
					cola.append(q)
				elif clases.has(q):
					cola.append(clases[q])
	rutas.reverse()          # los del fondo, primero
	for s: Signal in [multiplayer.peer_connected, multiplayer.peer_disconnected, multiplayer.connected_to_server, multiplayer.connection_failed, multiplayer.server_disconnected]:
		for c: Dictionary in s.get_connections():
			s.disconnect(c["callable"])
	for a: String in AUTOLOADS:
		var nodo := get_tree().root.get_node_or_null(a)
		if nodo != null:
			nodo.set_script(null)
	var mal := _pon_al_dia(rutas)
	for a: String in AUTOLOADS:
		var nodo := get_tree().root.get_node_or_null(a)
		if nodo == null:
			continue
		nodo.set_script(load(str(ProjectSettings.get_setting("autoload/" + a, "")).trim_prefix("*")))
		if nodo.has_method("_ready"):
			nodo.call("_ready")
	printerr("REPASO %d guiones (%d mal) y %d recursos al día en %d ms" % [rutas.size(), mal, otros, Time.get_ticks_msec() - t0])


## Relee los guiones del parche que estén con código viejo. Antes se suelta lo que Godot tuviera apuntado de cada uno, con
## un guion de pega que dice llamarse igual: si no, releer uno obliga a repasar todos los que tiran de él. El de pega
## va mal a propósito, para que Godot lea el de verdad en cuanto haga falta
func _pon_al_dia(rutas: Array) -> int:
	Engine.print_error_messages = false
	for r: String in rutas:
		var g := GDScript.new()
		g.source_code = "("
		g.set_path_cache(r)
		g.reload()
		g.source_code = FileAccess.get_file_as_string(r)          # y ya con lo suyo dentro
	Engine.print_error_messages = true
	var queda := rutas
	for vuelta in 5:
		var mal: Array = []
		for r: String in queda:
			var s := load(r) as GDScript
			if s == null or s.source_code != FileAccess.get_file_as_string(r) or not s.can_instantiate():
				s = ResourceLoader.load(r, "", ResourceLoader.CACHE_MODE_IGNORE) as GDScript
			if s == null or not s.can_instantiate():
				mal.append(r)
		if mal.is_empty():
			return 0
		printerr("REPASO vuelta %d: %d mal %s" % [vuelta, mal.size(), mal.slice(0, 6)])
		queda = mal
	return queda.size()
