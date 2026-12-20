extends CanvasLayer
## Controles táctiles en pantalla. Modos: "oculto", "unirse" (cualquier toque = aceptar),
## "menu" (▲ ▼ ✓) y "carrera" (◀ ▶ freno gas).

var modo := "oculto":
	set(v):
		modo = v
		if lienzo:
			lienzo.queue_redraw()
var toques := {}
var lienzo: Control
var _toque_nuevo := false
var botones := {}
var con_arma := false
var coche_arma = null      # el coche del que se enseña la munición en el botón


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	lienzo = Control.new()
	lienzo.set_anchors_preset(Control.PRESET_FULL_RECT)
	lienzo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lienzo)
	lienzo.draw.connect(_dibujar)


func _input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		if ev.pressed:
			toques[ev.index] = ev.position
			_toque_nuevo = true
		else:
			toques.erase(ev.index)
	elif ev is InputEventScreenDrag:
		toques[ev.index] = ev.position


func _calcular_botones() -> void:
	var s := lienzo.size
	var w := s.x
	var h := s.y
	botones.clear()
	if modo == "carrera":
		botones["izq"] = Rect2(w * 0.01, h * 0.55, w * 0.13, h * 0.42)
		botones["der"] = Rect2(w * 0.15, h * 0.55, w * 0.13, h * 0.42)
		botones["freno"] = Rect2(w * 0.66, h * 0.62, w * 0.14, h * 0.35)
		botones["gas"] = Rect2(w * 0.81, h * 0.45, w * 0.18, h * 0.52)
		botones["motor"] = Rect2(w * 0.66, h * 0.40, w * 0.14, h * 0.2)
		botones["repostar"] = Rect2(w * 0.01, h * 0.33, w * 0.27, h * 0.2)
		if con_arma:
			# abajo en el centro, entre la dirección y los pedales
			botones["arma"] = Rect2(w * 0.38, h * 0.78, w * 0.24, h * 0.19)
	elif modo == "menu":
		botones["arriba"] = Rect2(w * 0.86, h * 0.22, w * 0.13, h * 0.2)
		botones["abajo"] = Rect2(w * 0.86, h * 0.44, w * 0.13, h * 0.2)
		botones["aceptar"] = Rect2(w * 0.86, h * 0.68, w * 0.13, h * 0.26)


func _process(_dt: float) -> void:
	_calcular_botones()
	var t := Entrada.vacio()
	if modo == "unirse":
		t["aceptar"] = _toque_nuevo
	else:
		for p in toques.values():
			for nombre in botones.keys():
				if botones[nombre].has_point(p):
					match nombre:
						"izq": t["giro"] -= 1.0
						"der": t["giro"] += 1.0
						"gas": t["gas"] = 1.0
						"freno": t["freno"] = 1.0
						"arriba": t["arriba"] = true
						"abajo": t["abajo"] = true
						"aceptar": t["aceptar"] = true
						"tab_izq": t["izq"] = true
						"tab_der": t["der"] = true
						"motor": t["motor"] = true
						"repostar": t["repostar"] = true
						"arma": t["arma"] = true
	t["giro"] = clampf(t["giro"], -1.0, 1.0)
	Entrada.tactil = t
	_toque_nuevo = false
	if modo != "oculto" and modo != "unirse":
		lienzo.queue_redraw()


func _dibujar() -> void:
	if modo == "oculto" or modo == "unirse":
		return
	var etiquetas := {"izq": "◀", "der": "▶", "gas": "GAS", "freno": "FRENO", "arriba": "▲",
		"abajo": "▼", "aceptar": "✓", "motor": "MOTOR", "repostar": "GARRAFA (mantén)", "arma": "ARMA"}
	var fuente := ThemeDB.fallback_font
	for nombre in botones.keys():
		var r: Rect2 = botones[nombre]
		var activo := false
		for p in toques.values():
			if r.has_point(p):
				activo = true
		lienzo.draw_rect(r, Color(1, 1, 1, 0.28 if activo else 0.12))
		lienzo.draw_rect(r, Color(1, 1, 1, 0.45), false, 2.0)
		var txt: String = etiquetas[nombre]
		if nombre == "arma" and coche_arma != null:
			txt = "ARMA ×%d" % int(coche_arma.municion) if int(coche_arma.municion) > 0 else "SIN BALAS"
			lienzo.draw_rect(r, Color(0.9, 0.15, 0.1, 0.25 if int(coche_arma.municion) > 0 else 0.08))
		var tam := int(r.size.y * 0.22)
		var ts := fuente.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam)
		lienzo.draw_string(fuente, r.get_center() + Vector2(-ts.x * 0.5, tam * 0.35), txt,
			HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(1, 1, 1, 0.8))
