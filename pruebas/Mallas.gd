extends Node
## Triángulos y tiempo de montaje de cada carrocería: de cerca, de lejos y las ruedas
func _ready() -> void:
	var t := 0.0
	for c in Datos.CARROCERIAS:
		var id: String = c["id"]
		var t0 := Time.get_ticks_usec()
		var a := ModeloCoche.malla_ia_cfg(Datos.coche_nuevo(id))
		var t1 := Time.get_ticks_usec()
		var b := ModeloCoche.malla_ia(id)
		var t2 := Time.get_ticks_usec()
		t += (t2 - t0) / 1000.0
		print("%-18s cerca %5d (%.1f ms)  lejos %5d (%.1f ms)" % [id, a.get_faces().size() / 3, (t1 - t0) / 1000.0, b.get_faces().size() / 3, (t2 - t1) / 1000.0])
	print("total %.0f ms" % t)
	for r in ["mixtas", "taco", "tractor", "balon_playa", "tren", "engranaje", "carruaje", "pinchos", "cadenas"]:
		print("rueda %-12s 16 lados %d  12 lados %d" % [r, ModeloCoche.malla_rueda_tipo(r, 16).get_faces().size() / 3, ModeloCoche.malla_rueda_tipo(r, 12).get_faces().size() / 3])
	get_tree().quit()
