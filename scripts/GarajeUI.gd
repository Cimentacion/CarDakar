class_name GarajeUI
extends Control
## Garaje de un jugador, dentro de su vista. Arriba/abajo elige, aceptar compra,
## atrás vende una garrafa (si estás sobre ellas), último = LISTO.

signal comprado(jugador: int)

var jugador := 0
var ranura_idx := 0
var color := Color.WHITE
var numero := 1          # número de carrera que se muestra
var mercado: Array = []  # compras de los rivales a mostrar
var dispositivo := ""
var carrera: Carrera
var sel := 0
var listo := false
var panel: Panel
var titulo: Label
var dinero: Label
var filas: Array = []
var desc: Label
var datos: Label
var prevision: Label
var _mensaje := ""
var _mensaje_t := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel = Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.06, 0.05, 0.82)
	sb.border_color = color
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(6)
	panel.add_theme_stylebox_override("panel", sb)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	titulo = _l(28, color)
	dinero = _l(24, Color(0.6, 1.0, 0.5))
	for i in _n_filas():
		filas.append(_l(18))
	desc = _l(16, Color(0.95, 0.88, 0.75))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	datos = _l(16, Color(0.8, 0.85, 1.0))
	prevision = _l(18, Color(1, 0.85, 0.5))
	prevision.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	prevision.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _n_filas() -> int:
	return Datos.MEJORAS.size() + Datos.GARRAFAS.size() + 1


func _l(tam: int, col := Color.WHITE) -> Label:
	var l := Label.new()
	l.label_settings = Hud.ajustes(tam, col, 4)
	l.set_meta("tam", tam)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func _ranura() -> Dictionary:
	return Datos.ranuras[ranura_idx]


func _process(dt: float) -> void:
	if not visible:
		return
	var r := _ranura()
	var mej: Dictionary = r["mejoras"]
	var garr: Array = r["garrafas"]
	var nm := Datos.MEJORAS.size()
	var ng := Datos.GARRAFAS.size()
	var total := _n_filas()
	var fila_listo := total - 1
	if Entrada.pulsado(dispositivo, "arriba"):
		sel = (sel - 1 + total) % total
	if Entrada.pulsado(dispositivo, "abajo"):
		sel = (sel + 1) % total
	if Entrada.pulsado(dispositivo, "atras"):
		if listo:
			listo = false
		elif sel >= nm and sel < nm + ng and not garr.is_empty():
			# vender la garrafa más pequeña a mitad de precio
			var menor := 0
			for k in garr.size():
				if float(garr[k]) < float(garr[menor]):
					menor = k
			var dev := int(float(garr[menor]) * 1.2)
			r["dinero"] = int(r["dinero"]) + dev
			garr.remove_at(menor)
			Datos.guardar()
			comprado.emit(jugador)
			_avisar("Vendida (+%d €)" % dev)
	if Entrada.pulsado(dispositivo, "aceptar"):
		if sel == fila_listo:
			listo = not listo
		elif not listo and sel < nm:
			var m: Dictionary = Datos.MEJORAS[sel]
			var nivel: int = mej[m["id"]]
			if nivel >= int(m["max"]):
				_avisar("Ya está al máximo")
			else:
				var c := Datos.coste(m["id"], nivel)
				if int(r["dinero"]) >= c:
					r["dinero"] = int(r["dinero"]) - c
					mej[m["id"]] = nivel + 1
					Datos.guardar()
					comprado.emit(jugador)
					_avisar("¡Comprado!")
				else:
					_avisar("No te llega la pasta")
		elif not listo:
			var g: Dictionary = Datos.GARRAFAS[sel - nm]
			if garr.size() >= Datos.MAX_GARRAFAS:
				_avisar("Máximo %d garrafas" % Datos.MAX_GARRAFAS)
			elif int(r["dinero"]) < int(g["precio"]):
				_avisar("No te llega la pasta")
			else:
				r["dinero"] = int(r["dinero"]) - int(g["precio"])
				garr.append(float(g["litros"]))
				Datos.guardar()
				comprado.emit(jugador)
				_avisar("¡Garrafa cargada!")
	if _mensaje_t > 0.0:
		_mensaje_t -= dt
	_dibujar(r, mej, garr)


func _dibujar(r: Dictionary, mej: Dictionary, garr: Array) -> void:
	var nm := Datos.MEJORAS.size()
	var ng := Datos.GARRAFAS.size()
	var s := size
	var esc := clampf(s.y / 560.0, 0.62, 1.6)
	for ch in get_children():
		if ch is Label:
			ch.label_settings.font_size = int(float(ch.get_meta("tam")) * esc)
	var pw := clampf(s.x * 0.5, 300 * esc, 560 * esc)
	panel.position = Vector2(10, 10) * esc
	panel.size = Vector2(pw, s.y - 20 * esc)
	var x := panel.position.x + 14 * esc
	var y := panel.position.y + 8 * esc
	titulo.text = "GARAJE  J%d" % (jugador + 1)
	titulo.position = Vector2(x, y)
	y += 34 * esc
	dinero.text = "%d €" % int(r["dinero"])
	if _mensaje_t > 0.0:
		dinero.text += "   " + _mensaje
	dinero.position = Vector2(x, y)
	y += 32 * esc
	for i in nm:
		var m: Dictionary = Datos.MEJORAS[i]
		var nivel: int = mej[m["id"]]
		var pips := ""
		for k in int(m["max"]):
			pips += "■" if k < nivel else "□"
		var precio := "MÁX" if nivel >= int(m["max"]) else "%d €" % Datos.coste(m["id"], nivel)
		var puede := nivel < int(m["max"]) and int(r["dinero"]) >= Datos.coste(m["id"], nivel)
		_fila(i, "%s  %s  %s" % [m["nombre"], pips, precio], puede, x, y)
		y += 24 * esc
	y += 4 * esc
	for i in ng:
		var g: Dictionary = Datos.GARRAFAS[i]
		var puede := int(r["dinero"]) >= int(g["precio"]) and garr.size() < Datos.MAX_GARRAFAS
		_fila(nm + i, "Garrafa %d L  ·  %d €" % [int(g["litros"]), int(g["precio"])], puede, x, y)
		y += 24 * esc
	var fl: Label = filas[nm + ng]
	var sel_listo := sel == nm + ng
	fl.text = ("▶ " if sel_listo else "  ") + ("✔ LISTO (esperando)" if listo else "¡LISTO PARA CORRER!")
	fl.label_settings.font_color = Color(0.5, 1, 0.5) if listo else (Color(1, 0.85, 0.3) if sel_listo else Color.WHITE)
	fl.position = Vector2(x, y + 4 * esc)
	y += 36 * esc
	if sel < nm:
		desc.text = Datos.MEJORAS[sel]["desc"]
	elif sel < nm + ng:
		desc.text = "Se vacía en el depósito con el MOTOR apagado (manteniendo GARRAFA). Pesa como la gasolina. ATRÁS vende la más pequeña."
	else:
		desc.text = "Cuando todos estén listos empieza la carrera."
	desc.position = Vector2(x, y)
	desc.size = Vector2(pw - 28 * esc, 0)
	y += 46 * esc
	var st := Datos.stats(mej)
	var litros := float(st["deposito"])
	var lg: Array = []
	for l in garr:
		litros += float(l)
		lg.append("%d" % int(round(float(l))))
	datos.text = "Vel. máx %d km/h · %d marcha%s · Acel. %.1f\nDepósito %d L · gasta %.2f L/s a fondo · Garrafas: %s\nGasolina a bordo %d L (pesa %d kg)" % [
		int(round(st["top_kmh"])), st["marchas"], "" if st["marchas"] == 1 else "s", st["acel"],
		int(st["deposito"]), st["consumo"], ("ninguna" if lg.is_empty() else " · ".join(lg) + " L"),
		int(litros), int(litros * 0.75)]
	datos.position = Vector2(x, y)
	if carrera:
		var t := "Carrera %d\nPrevisión: %s\n%s" % [numero, carrera.clima.nombre(),
			Clima.CONSEJOS[carrera.clima.tipo]]
		if not mercado.is_empty():
			t += "\n\nMERCADO DE RIVALES\n"
			for i in mini(6, mercado.size()):
				t += mercado[i] + "\n"
		prevision.text = t
		prevision.size = Vector2(s.x - pw - 40 * esc, 0)
		prevision.position = Vector2(pw + 20 * esc, 14 * esc)
		prevision.visible = s.x - pw > 220 * esc


func _fila(i: int, texto: String, puede: bool, x: float, y: float) -> void:
	var f: Label = filas[i]
	f.text = ("▶ " if sel == i else "  ") + texto
	f.label_settings.font_color = Color(1, 0.85, 0.3) if sel == i else (Color.WHITE if puede else Color(0.6, 0.55, 0.5))
	f.position = Vector2(x, y)


func _avisar(t: String) -> void:
	_mensaje = t
	_mensaje_t = 1.5
