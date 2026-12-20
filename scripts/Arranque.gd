extends Node
## Arranque: antes de cargar el juego mira si hay un parche descargado (user://parche.pck, el juego entero
## empaquetado) más nuevo que el APK instalado y, si vale para este APK, lo carga encima.
## Así las actualizaciones normales no necesitan reinstalar el APK.
## Este script va siempre dentro del APK: lo que se pone aquí lo rellena la compilación.

const VERSION_APK := 0          # lo pone la compilación
const FIRMA_APK := "dev"        # huella de lo que un parche no puede cambiar (clases, autoloads, permisos, librerías)
const PARCHE := "user://parche.pck"
const PARCHE_INFO := "user://parche.cfg"


func _ready() -> void:
	Engine.set_meta("version_apk", VERSION_APK)
	Engine.set_meta("firma_apk", FIRMA_APK)
	Engine.set_meta("parche", 0)
	var cf := ConfigFile.new()
	if FileAccess.file_exists(PARCHE) and cf.load(PARCHE_INFO) == OK:
		var v := int(cf.get_value("parche", "version", 0))
		var firma := str(cf.get_value("parche", "firma", ""))
		printerr("ARRANQUE parche v%d firma %s (apk v%d %s)" % [v, firma, VERSION_APK, FIRMA_APK])
		if v > VERSION_APK and firma == FIRMA_APK:
			if ProjectSettings.load_resource_pack(ProjectSettings.globalize_path(PARCHE), true):
				Engine.set_meta("parche", v)
				printerr("ARRANQUE parche cargado")
				_recargar_autoloads()
		else:
			# el APK instalado ya es igual o más nuevo (o el parche no le vale): fuera parche viejo
			DirAccess.remove_absolute(ProjectSettings.globalize_path(PARCHE))
			DirAccess.remove_absolute(ProjectSettings.globalize_path(PARCHE_INFO))
	get_tree().change_scene_to_file.call_deferred("res://escenas/Main.tscn")


## Los autoloads ya se cargaron del APK antes de este script: se les pone el código nuevo del parche
func _recargar_autoloads() -> void:
	for nombre in ["Datos", "Entrada", "Red"]:
		var nodo := get_tree().root.get_node_or_null(nombre)
		if nodo == null:
			continue
		var ruta := str(ProjectSettings.get_setting("autoload/" + nombre, "")).trim_prefix("*")
		# el script ya está cargado (y cacheado) del APK: se le mete el código del parche y se recompila
		var sc := nodo.get_script() as GDScript
		var src := FileAccess.get_file_as_string(ruta)
		if sc == null or src == "" or src == sc.source_code:
			continue
		nodo.set_script(null)
		sc.source_code = src
		if sc.reload() == OK:
			nodo.set_script(sc)
			if nodo.has_method("_ready"):
				nodo.call("_ready")
		else:
			printerr("ARRANQUE no se pudo recargar ", ruta)
