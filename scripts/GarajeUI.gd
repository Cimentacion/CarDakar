class_name GarajeUI
extends Control
## Garaje de un jugador dentro de su vista.
## Pestañas (izq/der): MOTORES · MOTOR · TRANSMISIÓN · CHASIS · RUEDAS · GASOLINA
## Arriba/abajo elige pieza, ACEPTAR compra o monta, ATRÁS vende garrafa o quita el "listo".
## Con el dedo o el ratón: toca una pestaña para cambiar; toca una pieza para verla y otra vez para comprarla.

signal comprado(jugador: int)

const FILAS_MAX := 8
const C_FONDO := Color(0.08, 0.06, 0.05, 0.86)
const C_FILA := Color(1, 1, 1, 0.05)
const C_SEL := Color(1, 0.75, 0.25, 0.22)
const C_ORO := Color(1, 0.85, 0.3)
const C_GRIS := Color(0.6, 0.55, 0.5)

var jugador := 0
var ranura_idx := 0
var color := Color.WHITE
var numero := 1
var mercado: Array = []
var dispositivo := ""
var carrera: Carrera
var tab := 0
var sel := 0
var listo := false

var panel: Panel
var titulo: Label
var dinero: Label
var tabs_fondo: Array = []
var tabs_txt: Array = []
var filas_fondo: Array = []
var filas_txt: Array = []
var filas_der: Array = []
var desc: Label
var prevision: Label
var panel_stats: Panel
var l_stats_tit: Label
var barras_txt: Array = []
var barras_fondo: Array = []
var barras_val: Array = []
var barras_delta: Array = []
var l_resumen: Label
var _filas: Array = []
var _rects_tabs: Array = []
var _rects_filas: Array = []
var _mensaje := ""
var _mensaje_t := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel = _panel(C_FONDO, color)
	titulo = _l(26, color)
	dinero = _l(24, Color(0.6, 1.0, 0.5))
	dinero.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for i in Datos.CATEGORIAS.size():
		tabs_fondo.append(_rect(C_FILA))
		var t := _l(14)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tabs_txt.append(t)
	for i in FILAS_MAX:
		filas_fondo.append(_rect(C_FILA))
		filas_txt.append(_l(18))
		var d := _l(17)
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		filas_der.append(d)
	desc = _l(15, Color(0.95, 0.88, 0.75))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prevision = _l(16, Color(1, 0.85, 0.5))
	prevision.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	prevision.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel_stats = _panel(Color(0.06, 0.05, 0.04, 0.82), Color(1, 1, 1, 0.15))
	l_stats_tit = _l(16, Color(0.85, 0.9, 1.0))
	for i in 6:
		barras_txt.append(_l(14, Color(0.9, 0.9, 0.9)))
		barras_fondo.append(_rect(Color(1, 1, 1, 0.1)))
		barras_val.append(_rect(Color(1, 0.62, 0.2)))
		barras_delta.append(_rect(Color(0.4, 1, 0.4)))
	l_resumen = _l(14, Color(0.85, 0.9, 1.0))
	l_resumen.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _panel(fondo: Color, borde: Color) -> Panel:
	var p := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = fondo
	sb.border_color = borde
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(6)
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
	return p


func _rect(c: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = c
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	return r


func _l(tam: int, col := Color.WHITE) -> Label:
	var l := Label.new()
	l.label_settings = Hud.ajustes(tam, col, 4)
	l.set_meta("tam", tam)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.clip_text = true
	add_child(l)
	return l


func _ranura() -> Dictionary:
	return Datos.ranuras[ranura_idx]


# ------------------------------------------------------------------ filas de cada pestaña

func _construir_filas() -> void:
	var cat: String = Datos.CATEGORIAS[tab]
	_filas.clear()
	if cat == "MOTORES":
		for m in Datos.MOTORES:
			_filas.append({"tipo": "motor", "def": m})
	else:
		for m in Datos.mejoras_de(cat):
			_filas.append({"tipo": "mejora", "def": m})
		if cat == "GASOLINA":
			for i in Datos.GARRAFAS.size():
				_filas.append({"tipo": "garrafa", "def": Datos.GARRAFAS[i]})
	_filas.append({"tipo": "listo"})
	sel = clampi(sel, 0, _filas.size() - 1)


## Mejoras como quedarían si se activa la fila (para la vista previa); {} si no cambia nada
func _vista_previa(f: Dictionary) -> Dictionary:
	var mej: Dictionary = _ranura()["mejoras"]
	match f["tipo"]:
		"motor":
			if mej["motor_tipo"] == f["def"]["id"]:
				return {}
			var p := mej.duplicate()
			p["motor_tipo"] = f["def"]["id"]
			return p
		"mejora":
			var id: String = f["def"]["id"]
			if mej[id] >= int(f["def"]["max"]):
				return {}
			var p2 := mej.duplicate()
			p2[id] = mej[id] + 1
			return p2
	return {}


func _activar(f: Dictionary) -> void:
	var r := _ranura()
	var mej: Dictionary = r["mejoras"]
	var garr: Array = r["garrafas"]
	match f["tipo"]:
		"listo":
			listo = not listo
		"motor":
			if listo:
				return
			var m: Dictionary = f["def"]
			var motores: Array = r["motores"]
			if mej["motor_tipo"] == m["id"]:
				_avisar("Ya lo llevas montado")
			elif motores.has(m["id"]):
				mej["motor_tipo"] = m["id"]
				_hecho("Motor montado")
			elif int(r["dinero"]) >= int(m["precio"]):
				r["dinero"] = int(r["dinero"]) - int(m["precio"])
				motores.append(m["id"])
				mej["motor_tipo"] = m["id"]
				_hecho("¡Motor nuevo montado!")
			else:
				_avisar("No te llega la pasta")
		"mejora":
			if listo:
				return
			var m2: Dictionary = f["def"]
			var nivel: int = mej[m2["id"]]
			if nivel >= int(m2["max"]):
				_avisar("Ya está al máximo")
				return
			var c := Datos.coste(m2["id"], nivel)
			if int(r["dinero"]) < c:
				_avisar("No te llega la pasta")
				return
			r["dinero"] = int(r["dinero"]) - c
			mej[m2["id"]] = nivel + 1
			_hecho("¡Comprado!")
		"garrafa":
			if listo:
				return
			var g: Dictionary = f["def"]
			if garr.size() >= Datos.MAX_GARRAFAS:
				_avisar("Máximo %d garrafas" % Datos.MAX_GARRAFAS)
			elif int(r["dinero"]) < int(g["precio"]):
				_avisar("No te llega la pasta")
			else:
				r["dinero"] = int(r["dinero"]) - int(g["precio"])
				garr.append(float(g["litros"]))
				_hecho("¡Garrafa cargada!")


func _hecho(t: String) -> void:
	Datos.guardar()
	comprado.emit(jugador)
	_avisar(t)


func _vender_garrafa() -> void:
	var r := _ranura()
	var garr: Array = r["garrafas"]
	if garr.is_empty():
		_avisar("No tienes garrafas")
		return
	var menor := 0
	for k in garr.size():
		if float(garr[k]) < float(garr[menor]):
			menor = k
	var dev := int(float(garr[menor]) * 1.2)
	r["dinero"] = int(r["dinero"]) + dev
	garr.remove_at(menor)
	_hecho("Vendida (+%d €)" % dev)


# ------------------------------------------------------------------ entrada

func _process(dt: float) -> void:
	if not visible:
		return
	_construir_filas()
	var n := Datos.CATEGORIAS.size()
	if Entrada.pulsado(dispositivo, "izq"):
		tab = (tab - 1 + n) % n
		sel = 0
		_construir_filas()
	if Entrada.pulsado(dispositivo, "der"):
		tab = (tab + 1) % n
		sel = 0
		_construir_filas()
	if Entrada.pulsado(dispositivo, "arriba"):
		sel = (sel - 1 + _filas.size()) % _filas.size()
	if Entrada.pulsado(dispositivo, "abajo"):
		sel = (sel + 1) % _filas.size()
	if Entrada.pulsado(dispositivo, "atras"):
		if listo:
			listo = false
		elif _filas[sel]["tipo"] == "garrafa":
			_vender_garrafa()
	if Entrada.pulsado(dispositivo, "aceptar"):
		_activar(_filas[sel])
	if _mensaje_t > 0.0:
		_mensaje_t -= dt
	_dibujar()


## Toque o clic en coordenadas de esta vista (lo manda Main)
func pulsar(p: Vector2) -> void:
	for i in _rects_tabs.size():
		if _rects_tabs[i].has_point(p):
			tab = i
			sel = 0
			return
	for i in _rects_filas.size():
		if _rects_filas[i].has_point(p):
			if sel == i:
				_activar(_filas[i])
			else:
				sel = i
			return


# ------------------------------------------------------------------ dibujo

func _dibujar() -> void:
	var r := _ranura()
	var mej: Dictionary = r["mejoras"]
	var garr: Array = r["garrafas"]
	var s := size
	var e := clampf(s.y / 560.0, 0.62, 1.6)
	for ch in get_children():
		if ch is Label:
			ch.label_settings.font_size = int(float(ch.get_meta("tam")) * e)
			ch.label_settings.outline_size = int(maxf(2.0, 4.0 * e))
	var m := 8.0 * e
	var pw := clampf(s.x * 0.56, 300.0 * e, 640.0 * e)
	panel.position = Vector2(m, m)
	panel.size = Vector2(pw, s.y - 2 * m)
	var x := m + 12 * e
	var w := pw - 24 * e
	var y := m + 6 * e
	titulo.text = "GARAJE  J%d" % (jugador + 1)
	titulo.position = Vector2(x, y)
	titulo.size = Vector2(w * 0.5, 32 * e)
	dinero.text = "%d €" % int(r["dinero"])
	if _mensaje_t > 0.0:
		dinero.text = _mensaje + "   " + dinero.text
	dinero.position = Vector2(x + w * 0.3, y)
	dinero.size = Vector2(w * 0.7, 32 * e)
	y += 36 * e

	# pestañas
	_rects_tabs.clear()
	var n := Datos.CATEGORIAS.size()
	var tw := w / n
	for i in n:
		var rr := Rect2(x + i * tw, y, tw - 3 * e, 28 * e)
		_rects_tabs.append(rr)
		tabs_fondo[i].position = rr.position
		tabs_fondo[i].size = rr.size
		tabs_fondo[i].color = C_SEL if i == tab else C_FILA
		var nombre: String = Datos.CATEGORIAS[i]
		tabs_txt[i].text = nombre if tw > 92 * e else nombre.substr(0, 5) + "."
		tabs_txt[i].position = rr.position
		tabs_txt[i].size = rr.size
		tabs_txt[i].label_settings.font_color = C_ORO if i == tab else Color(0.85, 0.8, 0.75)
	y += 34 * e

	# filas
	_rects_filas.clear()
	var alto_fila := 30.0 * e
	for i in FILAS_MAX:
		var visible_f := i < _filas.size()
		filas_fondo[i].visible = visible_f
		filas_txt[i].visible = visible_f
		filas_der[i].visible = visible_f
		if not visible_f:
			continue
		var f: Dictionary = _filas[i]
		var rr := Rect2(x, y, w, alto_fila - 3 * e)
		_rects_filas.append(rr)
		filas_fondo[i].position = rr.position
		filas_fondo[i].size = rr.size
		filas_fondo[i].color = C_SEL if i == sel else C_FILA
		var izq := ""
		var der := ""
		var col := Color.WHITE
		match f["tipo"]:
			"motor":
				var mo: Dictionary = f["def"]
				izq = mo["nombre"]
				if mej["motor_tipo"] == mo["id"]:
					der = "MONTADO"
					col = Color(0.5, 1, 0.5)
				elif r["motores"].has(mo["id"]):
					der = "tuyo · montar"
				else:
					der = "%d €" % int(mo["precio"])
					if int(r["dinero"]) < int(mo["precio"]):
						col = C_GRIS
			"mejora":
				var me: Dictionary = f["def"]
				var niv: int = mej[me["id"]]
				var pips := ""
				for k in int(me["max"]):
					pips += "■" if k < niv else "□"
				izq = "%s  %s" % [me["nombre"], pips]
				if niv >= int(me["max"]):
					der = "MÁX"
					col = Color(0.5, 1, 0.5)
				else:
					var c := Datos.coste(me["id"], niv)
					der = "%d €" % c
					if int(r["dinero"]) < c:
						col = C_GRIS
			"garrafa":
				var g: Dictionary = f["def"]
				izq = "Garrafa de %d L" % int(g["litros"])
				der = "%d €" % int(g["precio"])
				if int(r["dinero"]) < int(g["precio"]) or garr.size() >= Datos.MAX_GARRAFAS:
					col = C_GRIS
			"listo":
				izq = "✔ LISTO · esperando a los demás" if listo else "¡LISTO PARA CORRER!"
				col = Color(0.5, 1, 0.5) if listo else Color(1, 0.95, 0.7)
		filas_txt[i].text = ("▶ " if i == sel else "  ") + izq
		filas_txt[i].label_settings.font_color = C_ORO if i == sel and col != C_GRIS else col
		filas_txt[i].position = rr.position + Vector2(4 * e, 2 * e)
		filas_txt[i].size = Vector2(rr.size.x * 0.72, rr.size.y)
		filas_der[i].text = der
		filas_der[i].label_settings.font_color = col
		filas_der[i].position = rr.position + Vector2(rr.size.x * 0.6, 2 * e)
		filas_der[i].size = Vector2(rr.size.x * 0.4 - 6 * e, rr.size.y)
		y += alto_fila

	# descripción de lo elegido
	y += 4 * e
	var fs: Dictionary = _filas[sel]
	match fs["tipo"]:
		"motor", "mejora":
			desc.text = fs["def"]["desc"]
		"garrafa":
			var lg: Array = garr.map(func(l): return "%d" % int(round(float(l))))
			desc.text = "Se vacía en el depósito con el MOTOR apagado (manteniendo GARRAFA). Pesa. ATRÁS vende la más pequeña.  Llevas: %s" % (
				"ninguna" if lg.is_empty() else " · ".join(lg) + " L")
		"listo":
			desc.text = "Cuando todos estén listos empieza la carrera.  ◀ ▶ cambia de pestaña."
	if DisplayServer.is_touchscreen_available():
		desc.text += "  (Toca otra vez para comprar)"
	desc.position = Vector2(x, y)
	desc.size = Vector2(w, maxf(10.0, s.y - m - y - 4 * e))

	_dibujar_derecha(mej, garr, pw + 2 * m, s, e)


func _dibujar_derecha(mej: Dictionary, garr: Array, x0: float, s: Vector2, e: float) -> void:
	var ancho := s.x - x0 - 8 * e
	var hay_sitio := ancho > 200 * e
	panel_stats.visible = hay_sitio
	l_stats_tit.visible = hay_sitio
	l_resumen.visible = hay_sitio
	prevision.visible = hay_sitio and s.y > 300 * e
	for i in 6:
		barras_txt[i].visible = hay_sitio
		barras_fondo[i].visible = hay_sitio
		barras_val[i].visible = hay_sitio
		barras_delta[i].visible = hay_sitio
	if not hay_sitio:
		return
	# barras abajo a la derecha
	var alto_stats := 240.0 * e
	var py := s.y - alto_stats - 8 * e
	panel_stats.position = Vector2(x0, py)
	panel_stats.size = Vector2(ancho, alto_stats)
	var previa := _vista_previa(_filas[sel])
	var actual := Datos.barras(mej)
	var nuevo := Datos.barras(previa) if not previa.is_empty() else actual
	var mt := Datos.motor(str(mej["motor_tipo"]))
	l_stats_tit.text = "TU COCHE · %s" % mt["nombre"]
	if not previa.is_empty():
		l_stats_tit.text += "   (verde/rojo = lo que cambia)"
	l_stats_tit.position = Vector2(x0 + 10 * e, py + 6 * e)
	l_stats_tit.size = Vector2(ancho - 20 * e, 22 * e)
	var by := py + 32 * e
	var etiqueta_w := 96.0 * e
	var bw := ancho - etiqueta_w - 24 * e
	for i in 6:
		var a: float = actual[i][1]
		var b: float = nuevo[i][1]
		barras_txt[i].text = actual[i][0]
		barras_txt[i].position = Vector2(x0 + 10 * e, by - 2 * e)
		barras_txt[i].size = Vector2(etiqueta_w, 20 * e)
		var bx := x0 + 12 * e + etiqueta_w
		barras_fondo[i].position = Vector2(bx, by + 3 * e)
		barras_fondo[i].size = Vector2(bw, 12 * e)
		barras_val[i].position = barras_fondo[i].position
		barras_val[i].size = Vector2(bw * minf(a, b), 12 * e)
		if absf(b - a) > 0.002:
			barras_delta[i].visible = true
			barras_delta[i].color = Color(0.35, 1, 0.35) if b > a else Color(1, 0.3, 0.25)
			barras_delta[i].position = Vector2(bx + bw * minf(a, b), by + 3 * e)
			barras_delta[i].size = Vector2(bw * absf(b - a), 12 * e)
		else:
			barras_delta[i].visible = false
		by += 24 * e
	var st := Datos.stats(mej)
	var litros := float(st["deposito"])
	for l in garr:
		litros += float(l)
	l_resumen.text = "%d km/h · %d marcha%s · depósito %d L · gasta %.2f L/s · a bordo %d L (%d kg)" % [
		int(round(st["top_kmh"])), st["marchas"], "" if st["marchas"] == 1 else "s", int(st["deposito"]),
		st["consumo"], int(litros), int(litros * 0.75)]
	l_resumen.position = Vector2(x0 + 10 * e, by + 2 * e)
	l_resumen.size = Vector2(ancho - 20 * e, 44 * e)

	# previsión y mercado arriba a la derecha
	if carrera and prevision.visible:
		var t := "Carrera %d · Previsión: %s\n%s" % [numero, carrera.clima.nombre(), Clima.CONSEJOS[carrera.clima.tipo]]
		if not mercado.is_empty() and py > 200 * e:
			t += "\n\nMERCADO DE RIVALES\n"
			for i in mini(4, mercado.size()):
				t += str(mercado[i]) + "\n"
		prevision.text = t
		prevision.position = Vector2(x0, 10 * e)
		prevision.size = Vector2(ancho, py - 16 * e)


func _avisar(t: String) -> void:
	_mensaje = t
	_mensaje_t = 1.6
