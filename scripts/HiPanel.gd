extends Control
## MODO HISTORIA: todo lo que se dibuja encima (relojes, avisos, mochila, tiendas) y lo que se toca con el dedo.
## No sabe de reglas: Historia.gd le dice qué enseñar y él devuelve lo que se ha pulsado.

const AMBAR := Color(1.0, 0.72, 0.25)
const CREMA := Color(1.0, 0.94, 0.84)
const FONDO := Color(0.055, 0.063, 0.08, 0.95)
const FILA := Color(0.10, 0.115, 0.145, 0.97)
const GRIS := Color(0.74, 0.79, 0.86)
const TINTA := Color(0.07, 0.055, 0.02)
const VERDE := Color(0.30, 0.78, 0.40)
const ROJO := Color(0.90, 0.27, 0.17)
const AZUL := Color(0.35, 0.66, 0.95)

var h          # Historia.gd
var e := 1.0
var tactil := false
var fu: Font
var fb: Font
var t := 0.0
# lo que se lleva pulsado
var mueve := Vector2.ZERO          # a pie, −1..1 (x = derecha, y = delante)
var mira := Vector2.ZERO          # lo que se ha girado desde la última vez que se miró (radianes)
var gas := 0.0
var freno := 0.0
var giro := 0.0
var corre := false
var _apunta := false          # en el móvil, apuntar se queda puesto
var _gat := false
var _botones := {}          # nombre → [centro, radio, texto, color, icono]
var _pulsados := {}          # nombre → true mientras se pulsa
var _nuevos := {}          # nombre → true: recién pulsado
var _dedos := {}          # índice → {que, ini, pos}
# avisos
var _avisos: Array = []          # [texto, color, segundos, icono]
var _titulo := ["", "", 0.0]
var _baja_tit := 0.0          # con la flecha de la carretera encima, el título baja
var negro := 0.0          # 1 = pantalla en negro
# panel abierto
var panel := {}          # {tit, sub, pest: [..], filas: Callable(int) -> Array, cierra: Callable}
var pest := 0
var _filas: Array = []
var _rects: Array = []          # [Rect2, Callable, bien]
var _sel := 0
var _roll := 0.0
var _alto := 0.0
var _arr := {}
var _caja_l := Rect2()
var _d: CanvasItem
var _lista: Control          # las filas se dibujan aquí, recortadas
var _fic: Control          # la ficha de «antes → ahora» va por encima de todo
var _ficha := {}          # {tit, ico, filas, nota, t}
var _hecho := -1.0          # progreso 0..1 de lo que se está haciendo (−1 = nada)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	fu = ThemeDB.fallback_font
	var sb := SystemFont.new()
	sb.font_names = PackedStringArray(["Roboto Condensed", "Roboto", "Droid Sans", "DejaVu Sans", "Liberation Sans", "sans-serif"])
	sb.font_weight = 800
	fb = sb
	_d = self
	_lista = Control.new()
	_lista.clip_contents = true
	_lista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lista.draw.connect(_filas_dib)
	add_child(_lista)
	_fic = Control.new()
	_fic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fic.draw.connect(_ficha_dib)
	add_child(_fic)
	tactil = DisplayServer.is_touchscreen_available() or OS.has_feature("mobile") or OS.get_environment("PYC_MOVIL") != ""


# ------------------------------------------------------------------ entrada

func toma(n: String) -> bool:
	if _nuevos.has(n):
		_nuevos.erase(n)
		return true
	return false


func tiene(n: String) -> bool:
	return _pulsados.has(n)


func _input(ev: InputEvent) -> void:
	if h == null or not visible:
		return
	if ev is InputEventScreenTouch:
		tactil = true
		if ev.pressed:
			_baja(ev.index, ev.position)
		else:
			_suelta(ev.index, ev.position)
		get_viewport().set_input_as_handled()
	elif ev is InputEventScreenDrag:
		_arrastra(ev.index, ev.position, ev.relative)
		get_viewport().set_input_as_handled()
	elif ev is InputEventMouse and ev.device == InputEvent.DEVICE_ID_EMULATION:
		return
	elif ev is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			mira += ev.relative * 0.0024
		elif _dedos.has(-1):
			_arrastra(-1, ev.position, ev.relative)
	elif ev is InputEventMouseButton:
		if ev.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			if ev.pressed:
				_roll += (70.0 if ev.button_index == MOUSE_BUTTON_WHEEL_DOWN else -70.0) * e
			if ev.pressed and panel.is_empty() and h.a_pie():
				_nuevos["arma" if ev.button_index == MOUSE_BUTTON_WHEEL_DOWN else "arma_a"] = true
		elif ev.button_index == MOUSE_BUTTON_LEFT and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and panel.is_empty() and h.a_pie():
			if ev.pressed:
				_nuevos["fuego"] = true
		elif ev.button_index == MOUSE_BUTTON_LEFT:
			if ev.pressed:
				_baja(-1, ev.position)
			else:
				_suelta(-1, ev.position)
	elif ev is InputEventKey and ev.pressed and not ev.echo:
		_tecla(ev.keycode)
	elif ev is InputEventJoypadButton and ev.pressed:
		_mando(ev.button_index)


func _tecla(k: Key) -> void:
	if not _ficha.is_empty() and t - float(_ficha["ini"]) > 0.4 and k in [KEY_E, KEY_ENTER, KEY_SPACE, KEY_ESCAPE]:
		_ficha["t"] = minf(float(_ficha["t"]), 0.3)
		return
	if not panel.is_empty():
		match k:
			KEY_ESCAPE, KEY_BACK, KEY_TAB, KEY_B:
				cierra()
			KEY_UP, KEY_W:
				_mueve(-1)
			KEY_DOWN, KEY_S:
				_mueve(1)
			KEY_LEFT, KEY_A:
				_pestana(-1)
			KEY_RIGHT, KEY_D:
				_pestana(1)
			KEY_ENTER, KEY_KP_ENTER, KEY_E, KEY_SPACE:
				_acepta()
		return
	match k:
		KEY_E:
			_nuevos["usa"] = true
		KEY_Q:
			_nuevos["coche"] = true
		KEY_TAB, KEY_I:
			_nuevos["mochila"] = true
		KEY_L:
			_nuevos["luz"] = true
		KEY_G:
			_nuevos["suelta"] = true
		KEY_R:          # con un arma en la mano y sin un coche delante, recarga
			_nuevos["recarga" if h.a_pie() and h.arm.sacada() and not h.objetivo().get("acc", []).any(func(q): return q[0] == "R") else "cable"] = true
		KEY_X:
			_nuevos["arma"] = true
		KEY_1, KEY_2, KEY_3, KEY_4:
			_nuevos["arma%d" % (k - KEY_0)] = true
		KEY_H, KEY_C:
			_nuevos["claxon"] = true
		KEY_SPACE:
			_nuevos["salta"] = true
		KEY_ESCAPE, KEY_BACK, KEY_P:
			_nuevos["menu"] = true


func _mando(b: JoyButton) -> void:
	if not panel.is_empty():
		match b:
			JOY_BUTTON_B, JOY_BUTTON_START:
				cierra()
			JOY_BUTTON_DPAD_UP:
				_mueve(-1)
			JOY_BUTTON_DPAD_DOWN:
				_mueve(1)
			JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_LEFT_SHOULDER:
				_pestana(-1)
			JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_RIGHT_SHOULDER:
				_pestana(1)
			JOY_BUTTON_A:
				_acepta()
		return
	var m := {JOY_BUTTON_X: "usa", JOY_BUTTON_Y: "coche", JOY_BUTTON_BACK: "mochila", JOY_BUTTON_DPAD_UP: "luz", JOY_BUTTON_B: "suelta", JOY_BUTTON_DPAD_LEFT: "cable", JOY_BUTTON_LEFT_STICK: "claxon", JOY_BUTTON_START: "menu"}
	if h.a_pie():
		m[JOY_BUTTON_A] = "salta"
		m[JOY_BUTTON_RIGHT_SHOULDER] = "arma"
		m[JOY_BUTTON_LEFT_SHOULDER] = "recarga"
	if m.has(b):
		_nuevos[m[b]] = true


## Lo que se lleva pulsado de verdad en teclado y mando
func _sigue(dt: float) -> void:
	mueve = Vector2.ZERO
	gas = 0.0
	freno = 0.0
	giro = 0.0
	corre = false
	for n in ["usa", "empuja", "apunta"]:
		_pulsados.erase(n)
	if not panel.is_empty():
		return
	var K := func(k: Key) -> bool: return Input.is_physical_key_pressed(k) or Input.is_key_pressed(k)
	var x := float(K.call(KEY_D) or K.call(KEY_RIGHT)) - float(K.call(KEY_A) or K.call(KEY_LEFT))
	var y := float(K.call(KEY_W) or K.call(KEY_UP)) - float(K.call(KEY_S) or K.call(KEY_DOWN))
	mueve = Vector2(x, y)
	giro = x
	gas = maxf(0.0, y)
	freno = maxf(0.0, -y)
	corre = K.call(KEY_SHIFT)
	if K.call(KEY_E):
		_pulsados["usa"] = true
	if K.call(KEY_F):
		_pulsados["empuja"] = true
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or _apunta and h.arm.sacada():
		_pulsados["apunta"] = true
	for id in Input.get_connected_joypads():
		var ax := Input.get_joy_axis(id, JOY_AXIS_LEFT_X)
		var ay := Input.get_joy_axis(id, JOY_AXIS_LEFT_Y)
		var bx := Input.get_joy_axis(id, JOY_AXIS_RIGHT_X)
		var by := Input.get_joy_axis(id, JOY_AXIS_RIGHT_Y)
		if Vector2(ax, ay).length() > 0.2:
			mueve = Vector2(ax, -ay)
			giro = ax
		if Vector2(bx, by).length() > 0.16:
			mira += Vector2(bx, by) * 2.6 * dt
		gas = maxf(gas, Input.get_joy_axis(id, JOY_AXIS_TRIGGER_RIGHT))
		freno = maxf(freno, Input.get_joy_axis(id, JOY_AXIS_TRIGGER_LEFT))
		if not h.a_pie():
			if Input.is_joy_button_pressed(id, JOY_BUTTON_A):
				gas = 1.0
		else:
			var ar: bool = h.arm.sacada()
			corre = corre or Input.get_joy_axis(id, JOY_AXIS_TRIGGER_LEFT) > 0.4 and not ar or mueve.length() > 0.97
			if ar and Input.get_joy_axis(id, JOY_AXIS_TRIGGER_LEFT) > 0.4:
				_pulsados["apunta"] = true
			if Input.get_joy_axis(id, JOY_AXIS_TRIGGER_RIGHT) > 0.4:
				if not ar:
					_pulsados["empuja"] = true
				elif not _gat:
					_nuevos["fuego"] = true
				_gat = true
			else:
				_gat = false
		if Input.is_joy_button_pressed(id, JOY_BUTTON_X):
			_pulsados["usa"] = true
	for d: Dictionary in _dedos.values():
		match d["que"]:
			"joy":
				var q: Vector2 = (d["pos"] - d["ini"]) / (78.0 * e)
				if q.length() > 1.0:
					corre = corre or q.length() > 1.25
					q = q.normalized()
				mueve = Vector2(q.x, -q.y)
			"b:gas":
				gas = 1.0
			"b:freno":
				freno = 1.0
			"b:izq":
				giro -= 1.0
			"b:der":
				giro += 1.0
			"b:usa":
				_pulsados["usa"] = true
			"b:empuja":
				_pulsados["empuja"] = true
	giro = clampf(giro, -1.0, 1.0)


func _baja(i: int, p: Vector2) -> void:
	if not _ficha.is_empty() and t - float(_ficha["ini"]) > 0.4:          # un toque y fuera
		_ficha["t"] = minf(float(_ficha["t"]), 0.3)
		if not panel.is_empty():
			return
	if not panel.is_empty():
		_arr = {"i": i, "p": p, "y": p.y, "roll": _roll, "movido": false}
		_dedos[i] = {"que": "panel", "ini": p, "pos": p}
		return
	for n: String in _botones:
		var b: Array = _botones[n]
		if p.distance_to(b[0]) < float(b[1]) * 1.22:
			_dedos[i] = {"que": "b:" + n, "ini": p, "pos": p}
			_nuevos[n] = true
			if n == "apunta":
				_apunta = not _apunta
			return
	if h.a_pie() and p.x < size.x * 0.42 and tactil:
		_dedos[i] = {"que": "joy", "ini": p, "pos": p}
	else:
		_dedos[i] = {"que": "mira", "ini": p, "pos": p}


func _arrastra(i: int, p: Vector2, r: Vector2) -> void:
	if not _dedos.has(i):
		return
	var d: Dictionary = _dedos[i]
	d["pos"] = p
	if d["que"] in ["mira", "b:fuego"]:          # con el dedo en el gatillo también se gira
		mira += r / e * 0.0056
	elif d["que"] == "panel" and _arr.get("i", -9) == i:
		if absf(p.y - float(_arr["y"])) > 12.0 * e:
			_arr["movido"] = true
		if _arr["movido"]:
			_roll = float(_arr["roll"]) - (p.y - float(_arr["y"]))
	elif d["que"] in ["b:izq", "b:der"]:          # el dedo pasa de una flecha a la otra sin levantarse
		for n in ["izq", "der"]:
			if _botones.has(n) and p.distance_to(_botones[n][0]) < float(_botones[n][1]) * 1.3:
				d["que"] = "b:" + n


func _suelta(i: int, p: Vector2) -> void:
	var d: Dictionary = _dedos.get(i, {})
	_dedos.erase(i)
	if d.get("que", "") == "panel" and _arr.get("i", -9) == i and not _arr["movido"]:
		for q: Array in _rects:
			if (q[0] as Rect2).has_point(p) and (not q[3] or _caja_l.has_point(p)):
				if q[2]:
					(q[1] as Callable).call()
				else:
					Audio.ui("error")
				return


# ------------------------------------------------------------------ panel (tienda, taller, mochila…)

const Audio := preload("res://scripts/Audio.gd")

func abre(d: Dictionary, p := 0) -> void:
	panel = d
	pest = p
	_roll = 0.0
	_sel = 0
	_dedos.clear()
	refresca()
	Audio.ui("clic")


func cierra() -> void:
	var c: Callable = panel.get("cierra", Callable())
	panel = {}
	_rects.clear()
	Audio.ui("atras")
	if c.is_valid():
		c.call()


func refresca() -> void:
	if panel.is_empty():
		return
	_filas = (panel["filas"] as Callable).call(pest)
	queue_redraw()


func _pestana(d: int) -> void:
	var n: int = (panel["pest"] as Array).size()
	if n > 1:
		_ve_a(posmod(pest + d, n))


func _ve_a(i: int) -> void:
	pest = i
	_roll = 0.0
	_sel = 0
	refresca()
	Audio.ui("clic")


func _mueve(d: int) -> void:
	var l := _elegibles()
	if l.is_empty():
		_roll += d * 90.0 * e
		return
	_sel = posmod(_sel + d, l.size())
	var r: Rect2 = l[_sel][0]
	if r.position.y < _caja_l.position.y:
		_roll -= _caja_l.position.y - r.position.y + 8.0 * e
	elif r.end.y > _caja_l.end.y:
		_roll += r.end.y - _caja_l.end.y + 8.0 * e
	Audio.ui("clic")


func _elegibles() -> Array:
	return _rects.filter(func(q): return q[3])


func _acepta() -> void:
	var l := _elegibles()
	if _sel < l.size():
		if l[_sel][2]:
			(l[_sel][1] as Callable).call()
		else:
			Audio.ui("error")


# ------------------------------------------------------------------ avisos

func avisa(txt: String, col := CREMA, ico := "", dur := 2.8) -> void:
	for q: Array in _avisos:
		if q[0] == txt:
			q[2] = dur
			return
	_avisos.append([txt, col, dur, ico, 0.0])
	if _avisos.size() > 4:
		_avisos.pop_front()


## Lo que ha cambiado: filas = [[nombre, antes, ahora, +1 mejor / −1 peor, …]…]
func ficha(tit: String, ico: String, filas: Array, nota := "") -> void:
	_ficha = {"tit": tit, "ico": ico, "filas": filas.slice(0, 6), "nota": nota, "t": 6.5, "ini": t}


func _ficha_dib() -> void:
	if _ficha.is_empty():
		return
	_d = _fic
	var f := _ficha
	var a := smoothstep(0.0, 0.18, t - float(f["ini"])) * smoothstep(0.0, 0.35, float(f["t"]))
	var W := minf(size.x - 40.0 * e, 620.0 * e)
	var fi: Array = f["filas"]
	var nl := 0.0
	if str(f["nota"]) != "":
		nl = fu.get_multiline_string_size(f["nota"], HORIZONTAL_ALIGNMENT_LEFT, W - 48.0 * e, int(16 * e)).y + 14.0 * e
	var H := (78.0 + maxi(1, fi.size()) * 37.0 + 12.0) * e + nl
	var r := Rect2((size.x - W) * 0.5, size.y * 0.5 - H * 0.5 - (1.0 - a) * 24.0 * e, W, H)
	_caja(r, Color(0.05, 0.057, 0.072, 0.965 * a), Color(AMBAR.r, AMBAR.g, AMBAR.b, 0.8 * a), 14.0)
	Icono.pintar(_fic, f["ico"], Color(1, 1, 1, a), Rect2(r.position + Vector2(18, 13) * e, Vector2(50, 50) * e))
	_txt(f["tit"], r.position + Vector2(80, 47) * e, 25, Color(CREMA.r, CREMA.g, CREMA.b, a), W - 100.0 * e, fb)
	var y := r.position.y + 78.0 * e
	if fi.is_empty():
		_txt("No cambia nada que se note en este coche", Vector2(r.position.x + 24.0 * e, y + 25.0 * e), 19, Color(GRIS.r, GRIS.g, GRIS.b, a), W - 48.0 * e)
		y += 37.0 * e
	for i in fi.size():
		var q: Array = fi[i]
		var k := smoothstep(0.0, 0.22, t - float(f["ini"]) - 0.16 - i * 0.07) * a          # van entrando de una en una
		var c: Color = VERDE.lightened(0.18) if int(q[3]) > 0 else Color(1.0, 0.45, 0.33)
		_d.draw_rect(Rect2(r.position.x + 16.0 * e, y, W - 32.0 * e, 33.0 * e), Color(1, 1, 1, 0.045 * k))
		_txt(q[0], Vector2(r.position.x + 26.0 * e, y + 23.5 * e), 18.5, Color(CREMA.r, CREMA.g, CREMA.b, k), W * 0.44, null)
		_txt(q[1], Vector2(r.position.x + W * 0.665, y + 23.5 * e), 18.5, Color(GRIS.r, GRIS.g, GRIS.b, k), W * 0.17, null, 2)
		var ax := r.position.x + W * 0.70
		var ay := y + 17.0 * e
		_d.draw_line(Vector2(ax - 10.0 * e, ay), Vector2(ax + 5.0 * e, ay), Color(c.r, c.g, c.b, k), 3.0 * e)
		_d.draw_colored_polygon(PackedVector2Array([Vector2(ax + 13.0 * e, ay), Vector2(ax + 3.0 * e, ay - 7.0 * e), Vector2(ax + 3.0 * e, ay + 7.0 * e)]), Color(c.r, c.g, c.b, k))
		_txt(q[2], Vector2(r.position.x + W * 0.74, y + 25.0 * e), 22, Color(c.r, c.g, c.b, k), W * 0.22, fb)
		y += 37.0 * e
	if nl > 0.0:
		_d.draw_multiline_string(fu, Vector2(r.position.x + 24.0 * e, y + 22.0 * e), f["nota"], HORIZONTAL_ALIGNMENT_LEFT, W - 48.0 * e, int(16 * e), -1, Color(AMBAR.r, AMBAR.g, AMBAR.b, 0.95 * a))
	_d = self


func titulo(a: String, b := "") -> void:
	_titulo = [a, b, 5.0]


func _process(dt: float) -> void:
	if h == null:
		return
	t += dt
	if size != get_viewport_rect().size:
		size = get_viewport_rect().size
	e = maxf(0.6, minf(size.y / 720.0, size.x / 1180.0))
	_sigue(dt)
	for q: Array in _avisos:
		q[2] -= dt
		q[4] = minf(1.0, float(q[4]) + dt * 6.0)
	_avisos = _avisos.filter(func(q): return q[2] > 0.0)
	_titulo[2] = maxf(0.0, float(_titulo[2]) - dt)
	if not _ficha.is_empty():
		_ficha["t"] = float(_ficha["t"]) - dt
		if float(_ficha["t"]) <= 0.0:
			_ficha = {}
		_fic.queue_redraw()
	queue_redraw()


# ------------------------------------------------------------------ dibujo

func _txt(s: String, p: Vector2, tam: float, col: Color, ancho := -1.0, f: Font = null, al := 0) -> void:
	var fo := f if f else fu
	var ts := int(tam * e)
	if ancho > 0.0:
		while ts > 9 and fo.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, ts).x > ancho:
			ts -= 1
	if al != 0:
		var w := fo.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, ts).x
		p.x -= w * (0.5 if al == 1 else 1.0)
	_d.draw_string(fo, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, ts, col)


## Con sombra, para lo que va directamente sobre el paisaje
func _som(s: String, p: Vector2, tam: float, col: Color, ancho := -1.0, f: Font = null, al := 0) -> void:
	_txt(s, p + Vector2(1.6, 1.8) * e, tam, Color(0, 0, 0, 0.75 * col.a), ancho, f, al)
	_txt(s, p, tam, col, ancho, f, al)


func _caja(r: Rect2, bg: Color, borde := Color(0, 0, 0, 0), rad := 8.0) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(int(rad * e))
	if borde.a > 0.0:
		s.border_color = borde
		s.set_border_width_all(int(maxf(1.0, 1.5 * e)))
	_d.draw_style_box(s, r)


func _draw() -> void:
	_d = self
	_lista.visible = not panel.is_empty()
	if h == null:
		return
	_botones.clear()
	if panel.is_empty():
		if h.a_pie():
			_a_pie()
		else:
			_coche()
		_arriba()
	else:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.012, 0.02, 0.55))
		_panel()
	_titulo_dib()
	_avisos_dib()
	if negro > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, minf(1.0, negro)))


func _arriba() -> void:
	var m := 22.0 * e
	var d: Dictionary = h.resumen()
	# dinero
	var s := "%s €" % _miles(int(d["dinero"]))
	Icono.pintar(self, "s:dinero", Color.WHITE, Rect2(m, m - 6.0 * e, 40.0 * e, 40.0 * e))
	_som(s, Vector2(m + 46.0 * e, m + 24.0 * e), 26, AMBAR, -1, fb)
	if str(d["sala"]) != "":
		_som("Sala %s · esperando a tu amigo" % d["sala"], Vector2(m, m + 54.0 * e), 17, VERDE, -1, fb)
	# el camino: por dónde vas de los trece desiertos, y el compañero
	var w := minf(size.x * 0.30, 380.0 * e)
	var x := (size.x - w) * 0.5
	var y := m + 8.0 * e
	draw_line(Vector2(x, y), Vector2(x + w, y), Color(0, 0, 0, 0.55), 7.0 * e)
	draw_line(Vector2(x, y), Vector2(x + w * float(d["frac"]), y), AMBAR, 4.0 * e)
	for i in 14:
		var px := x + w * float(d["marcas"][i])
		draw_circle(Vector2(px, y), 4.4 * e, Color(0, 0, 0, 0.6))
		draw_circle(Vector2(px, y), 3.0 * e, AMBAR if float(d["marcas"][i]) <= float(d["frac"]) + 0.001 else GRIS)
	for q: Array in d["otros"]:
		var px := x + w * float(q[0])
		draw_colored_polygon(PackedVector2Array([Vector2(px, y + 5.0 * e), Vector2(px - 6.0 * e, y + 15.0 * e), Vector2(px + 6.0 * e, y + 15.0 * e)]), q[1])
	var px2 := x + w * float(d["frac"])
	draw_circle(Vector2(px2, y), 8.0 * e, CREMA)
	draw_circle(Vector2(px2, y), 5.0 * e, ROJO)
	_som(str(d["prox"]), Vector2(size.x * 0.5, y + 32.0 * e), 17, CREMA, w * 1.5, null, 1)
	if float(d["auton"]) >= 0.0:          # hasta dónde se llega con lo que queda
		_som("Con esa gasolina: %s km" % h.num(float(d["auton"])) + (" · no llega a la siguiente" if d["corto"] else ""), Vector2(size.x * 0.5, y + 54.0 * e), 16, Color(1.0, 0.50, 0.38) if d["corto"] else GRIS, w * 1.6, fb if d["corto"] else null, 1)
	if int(d["band"]) > 0:
		var bx := size.x * 0.5 + w * 0.5 + 34.0 * e
		_caja(Rect2(bx, y - 15.0 * e, 128.0 * e, 32.0 * e), Color(0.45, 0.08, 0.05, 0.72) if not d["z"] else Color(0.14, 0.26, 0.10, 0.78))
		_txt("%s  %d" % ["BANDIDOS" if not d["z"] else "ZOMBIS", int(d["band"])], Vector2(bx + 64.0 * e, y + 6.0 * e), 16, CREMA, 120.0 * e, fb, 1)
	if float(d["dano"]) > 0.02:          # me han dado: los bordes, en rojo
		var k := clampf(float(d["dano"]), 0.0, 1.0) * (0.75 + 0.25 * sin(t * 9.0))
		for i in 16:
			var g := (16 - i) * 4.6 * e
			draw_rect(Rect2(Vector2(g, g) * 0.5, size - Vector2(g, g)), Color(0.75, 0.05, 0.02, k * 0.022 * (i + 1) * 0.5), false, g)
	_baja_tit = 0.0 if (d["carre"] as Array).is_empty() else 62.0
	if not (d["carre"] as Array).is_empty():          # lejos del camino: hacia dónde queda
		var a := float(d["carre"][0])
		var c := Vector2(size.x * 0.5, y + 66.0 * e)
		var u := Vector2(-sin(a), -cos(a))
		var n := Vector2(-u.y, u.x)
		draw_circle(c, 21.0 * e, Color(0.03, 0.035, 0.05, 0.62))
		draw_colored_polygon(PackedVector2Array([c + u * 15.0 * e, c - u * 9.0 * e + n * 10.0 * e, c - u * 4.0 * e, c - u * 9.0 * e - n * 10.0 * e]), AMBAR)
		_som("CARRETERA A %d m" % (int(float(d["carre"][1]) / 10.0) * 10), Vector2(size.x * 0.5, y + 106.0 * e), 16, AMBAR, -1, fb, 1)
	for q: Array in d["nombres"]:          # el nombre del compañero encima de él
		var p: Vector2 = q[0]
		_som(q[1], p, 16, q[2], -1, fb, 1)
	_boton("menu", Vector2(size.x - m - 18.0 * e, m + 16.0 * e), 22.0 * e, "≡", Color(1, 1, 1, 0.8))


func _miles(n: int) -> String:
	var s := str(absi(n))
	var o := ""
	while s.length() > 3:
		o = "." + s.right(3) + o
		s = s.left(-3)
	return ("-" if n < 0 else "") + s + o


func _boton(n: String, c: Vector2, r: float, txt: String, col: Color, ico := "", sub := "") -> void:
	_botones[n] = [c, r]
	if not tactil and n != "menu":
		return
	var pu := _dedos.values().any(func(d): return d["que"] == "b:" + n)
	draw_circle(c, r, Color(0.04, 0.045, 0.06, 0.72 if pu else 0.50))
	if n == "menu":
		for i in 3:
			draw_line(c + Vector2(-9, (i - 1) * 7) * e, c + Vector2(9, (i - 1) * 7) * e, col, 2.6 * e)
		return
	draw_arc(c, r, 0, TAU, 40, Color(col.r, col.g, col.b, 1.0 if pu else 0.75), 2.6 * e, true)
	if ico != "":
		if ico == "mochila":
			var k := r * 0.5
			draw_arc(c + Vector2(0, -k * 0.95), k * 0.42, PI, TAU, 14, col, k * 0.18, true)
			_caja(Rect2(c + Vector2(-k * 0.85, -k * 0.95), Vector2(k * 1.7, k * 2.0)), Color(0.78, 0.44, 0.20), Color.TRANSPARENT, k / e * 0.5)
			_caja(Rect2(c + Vector2(-k * 0.6, k * 0.02), Vector2(k * 1.2, k * 0.82)), Color(0.93, 0.62, 0.32), Color.TRANSPARENT, k / e * 0.2)
			draw_line(c + Vector2(-k * 0.6, -k * 0.35), c + Vector2(k * 0.6, -k * 0.35), Color(0.4, 0.2, 0.1), k * 0.14)
		elif ico == "s:cable":
			var k := r * 0.5
			draw_arc(c + Vector2(0, k * 0.35), k * 0.55, -0.35, PI + 0.5, 20, col, k * 0.26, true)
			draw_line(c + Vector2(k * 0.52, k * 0.25), c + Vector2(k * 0.52, -k * 0.35), col, k * 0.26, true)
			draw_circle(c + Vector2(k * 0.52, -k * 0.55), k * 0.26, col)
			draw_circle(c + Vector2(k * 0.52, -k * 0.55), k * 0.11, Color(0.05, 0.05, 0.07))
			draw_arc(c + Vector2(k * 0.02, -k * 0.95), k * 0.5, -0.2, PI * 0.75, 12, Color(col.r, col.g, col.b, 0.7), k * 0.12, true)
		else:
			Icono.pintar(self, ico, Color(1, 1, 1, 0.95), Rect2(c - Vector2(r, r) * 0.62, Vector2(r, r) * 1.24))
		if sub != "":
			_som(sub, c + Vector2(0, r + 13.0 * e), 12.5, Color(1, 1, 1, 0.85), r * 2.6, fb, 1)
	else:
		_txt(txt, c + Vector2(0, r * 0.26), r / e * 0.62 if txt.length() < 3 else r / e * 0.40, col, r * 1.7, fb, 1)


## Lo que queda: las de dentro, dibujadas una a una, y las del bolsillo
func _municion(a: Dictionary) -> void:
	var m := 24.0 * e
	var p := Vector2(m + 330.0 * e, size.y - m - 30.0 * e) if tactil else Vector2(size.x - m - 190.0 * e, size.y - m - 34.0 * e)
	Icono.pintar(self, str(a["ico"]), Color.WHITE, Rect2(p + Vector2(-70.0, -36.0) * e, Vector2(64, 64) * e))
	if int(a["n"]) < 0:
		_som(str(a["nom"]), p + Vector2(4.0, 6.0) * e, 17, CREMA, -1, fb)
		return
	var ca: bool = a["muni"] == "a:cartuchos"
	for i in int(a["cap"]):
		var q := p + Vector2(8.0 + i * (17.0 if ca else 13.0), -14.0) * e
		var on := i < int(a["n"])
		var w := (11.0 if ca else 7.0) * e
		if ca:
			draw_rect(Rect2(q - Vector2(w * 0.5, 9.0 * e), Vector2(w, 16.0 * e)), Color(0.80, 0.20, 0.14) if on else Color(0, 0, 0, 0.45))
			draw_rect(Rect2(q + Vector2(-w * 0.5, 7.0 * e), Vector2(w, 6.0 * e)), Color(0.92, 0.72, 0.34) if on else Color(0, 0, 0, 0.45))
		else:
			draw_rect(Rect2(q + Vector2(-w * 0.5, -3.0 * e), Vector2(w, 15.0 * e)), Color(0.92, 0.72, 0.34) if on else Color(0, 0, 0, 0.45))
			draw_circle(q + Vector2(0, -3.0 * e), w * 0.5, Color(0.70, 0.62, 0.55) if on else Color(0, 0, 0, 0.45))
	_som("+%d" % int(a["res"]) if int(a["res"]) > 0 else "no quedan más", p + Vector2(4.0, 20.0) * e, 19 if int(a["res"]) > 0 else 14, CREMA if int(a["res"]) > 0 else Color(1.0, 0.55, 0.42), -1, fb)


func _a_pie() -> void:
	var c := size * 0.5
	var o: Dictionary = h.objetivo()
	var ar: Dictionary = h.arm.cuadro()
	if ar.is_empty() or float(ar["abre"]) <= 0.0:
		draw_circle(c, 3.2 * e, Color(0, 0, 0, 0.45))
		draw_circle(c, 2.0 * e, Color(1, 1, 1, 0.9) if o.is_empty() else AMBAR)
	elif float(ar["zoom"]) < 0.75:          # la cruz se abre lo que se abre el tiro
		var co := Color(1.0, 0.34, 0.22) if ar["mira"] else Color(1, 1, 1, 0.9)
		var g := tan(float(ar["abre"])) / tan(deg_to_rad(h.cam.fov * 0.5)) * size.y * 0.5 + 5.0 * e
		for i in 4:
			var u := Vector2.RIGHT.rotated(i * PI * 0.5)
			draw_line(c + u * g, c + u * (g + 10.0 * e), Color(0, 0, 0, 0.5), 4.6 * e)
			draw_line(c + u * (g + 1.0 * e), c + u * (g + 9.0 * e), co, 2.4 * e)
		draw_circle(c, 1.7 * e, co)
	elif ar["mira"]:
		draw_arc(c, 15.0 * e, 0, TAU, 30, Color(1.0, 0.34, 0.22, 0.75), 2.0 * e, true)
	if not ar.is_empty():
		_municion(ar)
	var y := c.y + 58.0 * e
	if not o.is_empty():
		_som(str(o["t"]), Vector2(c.x, y), 23, CREMA, size.x * 0.6, fb, 1)
		if str(o.get("s", "")) != "":
			_som(str(o["s"]), Vector2(c.x, y + 23.0 * e), 16, GRIS, size.x * 0.6, null, 1)
			y += 22.0 * e
		if str(o.get("e", "")) != "":          # lo que haría en tu coche
			_som(str(o["e"]), Vector2(c.x, y + 25.0 * e), 18, o.get("ec", VERDE), size.x * 0.62, fb, 1)
			y += 26.0 * e
		var l: Array = o.get("acc", [])          # [[tecla, texto]…]
		if not tactil:
			var tx := ""
			for q: Array in l:
				tx += ("     " if tx != "" else "") + "[%s] %s" % [q[0], q[1]]
			_som(tx, Vector2(c.x, y + 28.0 * e), 17, AMBAR, size.x * 0.7, fb, 1)
	if _hecho >= 0.0:
		draw_arc(c, 26.0 * e, -PI * 0.5, -PI * 0.5 + TAU, 48, Color(0, 0, 0, 0.55), 7.0 * e, true)
		draw_arc(c, 26.0 * e, -PI * 0.5, -PI * 0.5 + TAU * _hecho, 48, AMBAR, 5.0 * e, true)
	var m := 24.0 * e
	var ma: String = h.mano_txt()
	if ma != "":
		_som(ma, Vector2(size.x * 0.5, size.y - 26.0 * e), 18, CREMA, size.x * 0.5, fb, 1)
	if tactil:
		var jo: Dictionary = {}
		for d: Dictionary in _dedos.values():
			if d["que"] == "joy":
				jo = d
		var jc: Vector2 = jo["ini"] if not jo.is_empty() else Vector2(m + 105.0 * e, size.y - m - 105.0 * e)
		draw_circle(jc, 78.0 * e, Color(0.04, 0.045, 0.06, 0.35))
		draw_arc(jc, 78.0 * e, 0, TAU, 48, Color(1, 1, 1, 0.4), 2.4 * e, true)
		var jp: Vector2 = jc
		if not jo.is_empty():
			jp = jc + (jo["pos"] - jo["ini"]).limit_length(78.0 * e)
		draw_circle(jp, 32.0 * e, Color(1, 1, 1, 0.45))
		var bx := size.x - m - 66.0 * e
		var by := size.y - m - 70.0 * e
		var pr := ""
		for q: Array in o.get("acc", []):
			if q[0] == "E":
				pr = q[1]
		if pr != "":
			_boton("usa", Vector2(bx, by), 62.0 * e, pr, AMBAR)
		var hay: Array = o.get("acc", []).map(func(q): return q[0])
		if "Q" in hay:
			_boton("coche", Vector2(bx - 128.0 * e, by + 18.0 * e), 42.0 * e, "", AZUL, "s:tecnico", "PIEZAS")
		if "F" in hay:
			_boton("empuja", Vector2(bx - 108.0 * e, by - 86.0 * e), 44.0 * e, "EMPUJA", VERDE)
		if "R" in hay:
			var cb := ""
			for q: Array in o.get("acc", []):
				if q[0] == "R":
					cb = q[1]
			_boton("cable", Vector2(bx - 216.0 * e, by - 48.0 * e), 38.0 * e, "", AMBAR if cb != "CABLE" else CREMA, "s:cable", cb)
		if ma != "":
			_boton("suelta", Vector2(bx, by - 124.0 * e), 38.0 * e, "SOLTAR", GRIS)
		_boton("mochila", Vector2(size.x - m - 34.0 * e, m + 82.0 * e), 32.0 * e, "", CREMA, "mochila", "MOCHILA")
		_boton("luz", Vector2(size.x - m - 34.0 * e, m + 168.0 * e), 28.0 * e, "", CREMA, "faros_serie", "LUZ")
		if ma == "":
			_boton("arma", Vector2(size.x - m - 34.0 * e, m + 254.0 * e), 31.0 * e, "", AMBAR if not ar.is_empty() else CREMA, h.arm.icono(), "ARMA")
		if not ar.is_empty():
			_boton("fuego", Vector2(bx - 8.0 * e, by - 158.0 * e), 56.0 * e, "", ROJO, "a:fuego" if int(ar["n"]) >= 0 else "a:llave")
			if int(ar["n"]) >= 0:
				_boton("apunta", Vector2(bx - 118.0 * e, by - 190.0 * e), 34.0 * e, "", AMBAR if _apunta else CREMA, "a:mira")
				if ar["pued"]:
					_boton("recarga", Vector2(bx - 196.0 * e, by - 136.0 * e), 34.0 * e, "", CREMA, str(ar["muni"]), "CARGAR")
		else:
			_apunta = false


# ------------------------------------------------------------------ el cuadro del coche

const A0 := deg_to_rad(132.0)
const A1 := deg_to_rad(408.0)

func _p(c: Vector2, r: float, a: float) -> Vector2:
	return c + Vector2(cos(a), sin(a)) * r


func _aro(c: Vector2, r: float) -> void:
	draw_circle(c, r + 5.0 * e, Color(0.02, 0.022, 0.03, 0.86))
	draw_arc(c, r + 3.0 * e, 0, TAU, 72, Color(0.62, 0.60, 0.56, 0.9), 3.4 * e, true)
	draw_arc(c, r + 0.6 * e, 0, TAU, 72, Color(0.20, 0.20, 0.21, 0.9), 2.0 * e, true)


func _aguja(c: Vector2, r: float, a: float, gr: float) -> void:
	var d := Vector2(cos(a), sin(a))
	var n := Vector2(-d.y, d.x) * gr
	draw_colored_polygon(PackedVector2Array([c - d * r * 0.2 + n, c - d * r * 0.2 - n, c + d * r - n * 0.25, c + d * r + n * 0.25]), Color(1.0, 0.36, 0.16))
	draw_circle(c, gr * 2.6, Color(0.12, 0.12, 0.13))
	draw_circle(c, gr * 1.5, Color(0.55, 0.53, 0.5))


## Reloj pequeño: k 0..1, bajo = desde dónde avisa (negativo: avisa por arriba)
func _reloj(c: Vector2, r: float, k: float, nom: String, val: String, col: Color, bajo: float) -> void:
	var mal := k < bajo if bajo > 0.0 else k > -bajo
	_aro(c, r)
	if mal:
		draw_circle(c, r, Color(0.8, 0.12, 0.06, 0.30 + 0.25 * sin(t * 8.0)))
	draw_arc(c, r * 0.80, A0, A1, 40, Color(1, 1, 1, 0.14), r * 0.16, true)
	if k > 0.01:
		draw_arc(c, r * 0.80, A0, lerpf(A0, A1, clampf(k, 0.0, 1.0)), 40, ROJO if mal else col, r * 0.16, true)
	if bajo > 0.0:
		draw_arc(c, r * 0.66, A0, lerpf(A0, A1, bajo), 12, Color(ROJO.r, ROJO.g, ROJO.b, 0.9), 2.0 * e, true)
	else:
		draw_arc(c, r * 0.66, lerpf(A0, A1, -bajo), A1, 12, Color(ROJO.r, ROJO.g, ROJO.b, 0.9), 2.0 * e, true)
	_txt(val, c + Vector2(0, r * 0.14), r / e * 0.44, CREMA, r * 1.2, fb, 1)
	_txt(nom, c + Vector2(0, r * 0.56), r / e * 0.25, GRIS, r * 1.15, fb, 1)


func _coche() -> void:
	var d: Dictionary = h.cuadro()
	if d.is_empty():
		return
	var R := 100.0 * e
	var r := 42.0 * e
	var b := size.y - 18.0 * e
	var c := Vector2(size.x * 0.5, b - R - 4.0 * e) if tactil else Vector2(size.x - R - 28.0 * e, b - R - 6.0 * e)
	# velocidad: la escala llega algo más allá de lo que da el coche, y lo que puede dar va en ámbar
	var top: float = maxf(20.0, d["tope"])
	var paso := 10.0 if top < 75.0 else 20.0 if top < 170.0 else 40.0 if top < 330.0 else 50.0
	var mx := ceilf(top * 1.18 / paso) * paso
	_aro(c, R)
	draw_arc(c, R * 0.93, A0, A1, 72, Color(1, 1, 1, 0.10), R * 0.075, true)
	draw_arc(c, R * 0.93, A0, lerpf(A0, A1, top / mx), 72, Color(AMBAR.r, AMBAR.g, AMBAR.b, 0.75), R * 0.075, true)
	var go: float = d["goma"]
	if go > 0.0 and go < top:          # a partir de aquí revientan las gomas que llevas
		draw_arc(c, R * 0.93, lerpf(A0, A1, go / mx), lerpf(A0, A1, top / mx), 40, Color(ROJO.r, ROJO.g, ROJO.b, 0.9), R * 0.075, true)
	var n := int(mx / paso)
	for i in n * 2 + 1:
		var a := lerpf(A0, A1, i / float(n * 2))
		var g := i % 2 == 0
		draw_line(_p(c, R * 0.88, a), _p(c, R * (0.76 if g else 0.81), a), CREMA if i * paso * 0.5 <= top + 0.1 else Color(1, 1, 1, 0.35), (2.6 if g else 1.4) * e, true)
		if g:
			var q := _p(c, R * 0.62, a)
			_txt(str(int(i * paso * 0.5)), q + Vector2(0, 5.0 * e), 14.5 if mx < 200 else 13.0, CREMA if i * paso * 0.5 <= top + 0.1 else Color(1, 1, 1, 0.40), -1, fb, 1)
	var at := lerpf(A0, A1, top / mx)          # la marca de lo que da de sí
	var u := Vector2(cos(at), sin(at))
	var w := Vector2(-u.y, u.x)
	draw_colored_polygon(PackedVector2Array([c + u * R * 0.86, c + u * R * 1.02 + w * R * 0.065, c + u * R * 1.02 - w * R * 0.065]), ROJO)
	_txt("TOPE %d" % int(top), c + Vector2(0, R * 0.93), 13, AMBAR, -1, fb, 1)
	_aguja(c, R * 0.80, lerpf(A0, A1, clampf(float(d["kmh"]) / mx, 0.0, 1.02)), 2.8 * e)
	_txt(str(int(d["kmh"])), c + Vector2(0, R * 0.52), 34, Color.WHITE, -1, fb, 1)
	_txt("km/h", c + Vector2(0, R * 0.70), 13, GRIS, -1, null, 1)
	_txt(str(d["marcha"]), c + Vector2(-R * 0.40, R * 0.70), 17, AMBAR, -1, fb, 1)
	if not d["motor"]:
		_txt("OFF", c + Vector2(R * 0.40, R * 0.70), 14, ROJO, -1, fb, 1)
	# los pequeños: gasolina, aceite, agua y temperatura
	var l := [["GASOLINA", float(d["comb"]) / maxf(0.1, float(d["cap"])), "%s L" % h.num(float(d["comb"])), AMBAR, 0.16], ["ACEITE", d["aceite"], "%d %%" % int(float(d["aceite"]) * 100.0), Color(0.86, 0.68, 0.30), 0.18],
		["AGUA", d["agua"], "%d %%" % int(float(d["agua"]) * 100.0), AZUL, 0.18], ["MOTOR", clampf((float(d["temp"]) - 0.3) / 0.95, 0.0, 1.0), "%d°" % int(20.0 + float(d["temp"]) * 78.0), VERDE, -0.72]]
	for i in 4:
		var q: Vector2
		if tactil:
			q = c + Vector2([-R - r - 14.0 * e, -R - r * 3.0 - 30.0 * e, R + r + 14.0 * e, R + r * 3.0 + 30.0 * e][i], R - r + 2.0 * e)
		else:
			q = c + Vector2(-R - r - 16.0 * e - (i / 2) * (r * 2.0 + 16.0 * e), R - r - (1 - i % 2) * (r * 2.0 + 14.0 * e))
		_reloj(q, r, l[i][1], l[i][0], l[i][2], l[i][3], l[i][4])
	if float(d["ca"]) > 0.15:          # lo que hace fuera
		var q := c + (Vector2(R + r * 3.0 + 30.0 * e, -r - 22.0 * e) if tactil else Vector2(-R - r - 16.0 * e - (r * 2.0 + 16.0 * e), -r * 2.0 - 34.0 * e))
		_som("%d° FUERA" % int(d["grados"]), q, 17, Color(1.0, 0.62, 0.26).lerp(Color(1.0, 0.36, 0.16), 0.5 + 0.5 * sin(t * 4.0)), -1, fb, 1)
	if float(d["hondo"]) > 0.04 and float(d["ahogado"]) <= 0.0:          # el agua: por dónde llega y hasta dónde aguanta
		var w2 := 210.0 * e
		var q := Vector2((size.x - w2) * 0.5, size.y * 0.30)
		var mal := float(d["hondo"]) > float(d["aguanta"])
		var mx2 := maxf(float(d["aguanta"]), float(d["hondo"])) * 1.25
		_caja(Rect2(q - Vector2(12, 26) * e, Vector2(w2 + 24.0 * e, 58.0 * e)), Color(0.03, 0.05, 0.07, 0.66))
		_txt("AGUA %d cm · aguanta %d" % [int(float(d["hondo"]) * 100.0), int(float(d["aguanta"]) * 100.0)], Vector2(size.x * 0.5, q.y - 5.0 * e), 16, CREMA if not mal else Color(1.0, 0.55, 0.42), w2, fb, 1)
		draw_rect(Rect2(q + Vector2(0, 8.0 * e), Vector2(w2, 12.0 * e)), Color(1, 1, 1, 0.16))
		draw_rect(Rect2(q + Vector2(0, 8.0 * e), Vector2(w2 * float(d["hondo"]) / mx2, 12.0 * e)), AZUL if not mal else ROJO)
		var xx := q.x + w2 * float(d["aguanta"]) / mx2
		draw_line(Vector2(xx, q.y + 4.0 * e), Vector2(xx, q.y + 24.0 * e), AMBAR, 3.0 * e)
		if float(d["traga"]) > 0.02:
			draw_rect(Rect2(q + Vector2(0, 23.0 * e), Vector2(w2 * clampf(float(d["traga"]), 0.0, 1.0), 4.0 * e)), Color(1.0, 0.3, 0.2, 0.6 + 0.4 * sin(t * 16.0)))
	if float(d["ahogado"]) > 0.0:
		_som("MOTOR AHOGADO", Vector2(size.x * 0.5, size.y * 0.40), 30, AZUL, -1, fb, 1)
		_som("Baja y empújalo a lo seco, o que te saquen con el cable" if float(d["hondo"]) > 0.14 else "Escurriendo el agua… %d s" % ceili(float(d["ahogado"]) * 7.0), Vector2(size.x * 0.5, size.y * 0.40 + 28.0 * e), 18, CREMA, -1, null, 1)
	elif d["conduce"] and d["atasco"]:
		_som("ATASCADO", Vector2(size.x * 0.5, size.y * 0.40), 30, ROJO, -1, fb, 1)
		_som("Alterna GAS y FRENO, o baja y empuja", Vector2(size.x * 0.5, size.y * 0.40 + 28.0 * e), 18, CREMA, -1, null, 1)
	elif d["conduce"] and float(d["comb"]) <= 0.01:
		_som("SIN GASOLINA", Vector2(size.x * 0.5, size.y * 0.40), 30, ROJO, -1, fb, 1)
		_som("Baja y empuja, échale un bidón o pide ayuda en el menú", Vector2(size.x * 0.5, size.y * 0.40 + 28.0 * e), 18, CREMA, -1, null, 1)
	elif go > 0.0 and float(d["kmh"]) > go:
		_som("LAS RUEDAS NO AGUANTAN ESTA VELOCIDAD", Vector2(size.x * 0.5, size.y * 0.36), 20, ROJO, size.x * 0.7, fb, 1)
	if d["ruedas"] > 0:
		Icono.pintar(self, "s:repuesto", Color(1, 0.5, 0.4, 0.6 + 0.4 * sin(t * 7.0)), Rect2(c + Vector2(-R - 60.0 * e, -R - 44.0 * e), Vector2(44, 44) * e))
	if d["roto"]:
		Icono.pintar(self, "s:reparar", Color(1, 0.5, 0.4, 0.6 + 0.4 * sin(t * 7.0)), Rect2(c + Vector2(-R - 6.0 * e, -R - 44.0 * e), Vector2(44, 44) * e))
	var m := 24.0 * e
	if tactil:
		if d["conduce"]:
			_boton("izq", Vector2(m + 62.0 * e, size.y - m - 66.0 * e), 58.0 * e, "◀", Color.WHITE)
			_boton("der", Vector2(m + 200.0 * e, size.y - m - 66.0 * e), 58.0 * e, "▶", Color.WHITE)
			_boton("gas", Vector2(size.x - m - 66.0 * e, size.y - m - 84.0 * e), 64.0 * e, "GAS", VERDE)
			_boton("freno", Vector2(size.x - m - 202.0 * e, size.y - m - 60.0 * e), 50.0 * e, "FRENO", ROJO)
		_boton("usa", Vector2(size.x - m - 34.0 * e, m + 88.0 * e), 34.0 * e, "BAJAR", AMBAR)
		_boton("luz", Vector2(size.x - m - 34.0 * e, m + 172.0 * e), 28.0 * e, "", CREMA, "faros_serie", "LUZ")
		_boton("claxon", Vector2(size.x - m - 34.0 * e, m + 250.0 * e), 28.0 * e, "PIII", CREMA)
		if str(d["cable"]) != "":
			_boton("cable", Vector2(size.x - m - 34.0 * e, m + 330.0 * e), 32.0 * e, "", AMBAR, "s:cable", d["cable"])
	else:
		_som("[E] bajar    [L] luces    [H] claxon    " + ("[R] %s    " % ("cable" if d["cable"] == "CABLE" else "soltar el cable") if str(d["cable"]) != "" else "") + "ratón: mirar alrededor", Vector2(m, size.y - 22.0 * e), 15, Color(1, 1, 1, 0.6))


func _titulo_dib() -> void:
	var q: float = _titulo[2]
	if q <= 0.0 or not panel.is_empty():
		return
	var a := smoothstep(0.0, 1.0, q) * smoothstep(5.0, 4.3, q)
	var y := size.y * 0.24 + _baja_tit * e
	_som(str(_titulo[0]).to_upper(), Vector2(size.x * 0.5, y), 46, Color(CREMA.r, CREMA.g, CREMA.b, a), size.x * 0.8, fb, 1)
	draw_line(Vector2(size.x * 0.5 - 90.0 * e * a, y + 14.0 * e), Vector2(size.x * 0.5 + 90.0 * e * a, y + 14.0 * e), Color(AMBAR.r, AMBAR.g, AMBAR.b, a), 3.0 * e)
	_som(str(_titulo[1]), Vector2(size.x * 0.5, y + 40.0 * e), 19, Color(1, 1, 1, a * 0.9), size.x * 0.8, null, 1)


func _avisos_dib() -> void:
	var y := 112.0 * e if panel.is_empty() else 20.0 * e
	for q: Array in _avisos:
		var a := minf(1.0, float(q[2]) * 2.5) * float(q[4])
		var ts := 18.0
		var w := fb.get_string_size(q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, int(ts * e)).x + (54.0 if q[3] != "" else 28.0) * e
		var x := 22.0 * e - (1.0 - float(q[4])) * 60.0 * e
		_caja(Rect2(x, y, w, 36.0 * e), Color(0.03, 0.035, 0.05, 0.78 * a))
		var tx := x + 14.0 * e
		if q[3] != "":
			Icono.pintar(self, q[3], Color(1, 1, 1, a), Rect2(x + 6.0 * e, y + 3.0 * e, 30.0 * e, 30.0 * e))
			tx += 26.0 * e
		_txt(q[0], Vector2(tx, y + 25.0 * e), ts, Color(q[1].r, q[1].g, q[1].b, a), -1, fb)
		y += 42.0 * e


func _panel() -> void:
	_rects.clear()
	var W := minf(size.x - 36.0 * e, 900.0 * e)
	var H := minf(size.y - 30.0 * e, 660.0 * e)
	if _filas.size() == 1 and _filas[0].has("txt") and (panel["pest"] as Array).size() == 1:          # un papel: del tamaño del papel
		_caja_l.size.x = W - 44.0 * e
		H = minf(H, _alto_fila(_filas[0]) + 118.0 * e)
	var r := Rect2((size - Vector2(W, H)) * 0.5, Vector2(W, H))
	_caja(r, FONDO, Color(1, 0.72, 0.25, 0.35), 12.0)
	var m := 22.0 * e
	_txt(str(panel["tit"]), r.position + Vector2(m, 42.0 * e), 28, AMBAR, W - 330.0 * e, fb)
	var su = panel.get("sub", "")
	_txt(str((su as Callable).call()) if su is Callable else str(su), r.position + Vector2(m, 66.0 * e), 16, GRIS, W - 330.0 * e)
	_txt("%s €" % _miles(int(h.resumen()["dinero"])), Vector2(r.end.x - 78.0 * e, r.position.y + 42.0 * e), 25, AMBAR, -1, fb, 2)
	var rx := Rect2(r.end.x - 62.0 * e, r.position.y + 14.0 * e, 46.0 * e, 42.0 * e)
	_caja(rx, Color(0.45, 0.12, 0.08))
	_txt("X", rx.get_center() + Vector2(0, 8.0 * e), 22, Color.WHITE, -1, fb, 1)
	_rects.append([rx, cierra, true, false])
	var y := r.position.y + 80.0 * e
	var pe: Array = panel["pest"]
	if pe.size() > 1:
		var pw := (W - m * 2.0 - 8.0 * e * (pe.size() - 1)) / pe.size()
		for i in pe.size():
			var q := Rect2(r.position.x + m + i * (pw + 8.0 * e), y, pw, 42.0 * e)
			_caja(q, AMBAR if i == pest else Color(0.17, 0.19, 0.23))
			_txt(pe[i], q.get_center() + Vector2(0, 6.5 * e), 18, TINTA if i == pest else CREMA, pw - 10.0 * e, fb, 1)
			_rects.append([q, _ve_a.bind(i), true, false])
		y += 52.0 * e
	_caja_l = Rect2(r.position.x + m, y, W - m * 2.0, r.end.y - y - 14.0 * e)
	_roll = clampf(_roll, 0.0, maxf(0.0, _alto - _caja_l.size.y))
	_lista.position = _caja_l.position
	_lista.size = _caja_l.size
	_lista.queue_redraw()
	_alto = 0.0
	for f: Dictionary in _filas:
		_alto += _alto_fila(f)
	if _alto > _caja_l.size.y + 2.0:
		var k := _caja_l.size.y / _alto
		draw_rect(Rect2(_caja_l.end.x + 6.0 * e, _caja_l.position.y + _roll * k, 4.0 * e, _caja_l.size.y * k), Color(1, 1, 1, 0.35))


func _filas_dib() -> void:
	if panel.is_empty():
		return
	_d = _lista
	_lista.draw_set_transform(-_caja_l.position)
	var yy := _caja_l.position.y - _roll
	var nb := 0
	for f: Dictionary in _filas:
		var al := _alto_fila(f)
		nb = _fila(f, Rect2(_caja_l.position.x, yy, _caja_l.size.x, al - 6.0 * e), nb)
		yy += al
	_d = self


func _alto_fila(f: Dictionary) -> float:
	if f.has("txt"):
		return fu.get_multiline_string_size(f["txt"], HORIZONTAL_ALIGNMENT_LEFT, _caja_l.size.x - 30.0 * e, int(19 * e)).y + 26.0 * e
	if f.has("cab"):
		return 34.0 * e
	return (86.0 if str(f.get("e", "")) != "" else 66.0) * e


func _fila(f: Dictionary, r: Rect2, nb: int) -> int:
	if f.has("txt"):
		_d.draw_multiline_string(fu, r.position + Vector2(12.0 * e, 26.0 * e), f["txt"], HORIZONTAL_ALIGNMENT_LEFT, _caja_l.size.x - 30.0 * e, int(19 * e), -1, CREMA)
		return nb
	if f.has("cab"):
		_txt(f["cab"], r.position + Vector2(4.0 * e, 21.0 * e), 16, AMBAR, r.size.x, fb)
		return nb
	_caja(r, FILA)
	var x := r.position.x + 8.0 * e
	if str(f.get("ico", "")) != "":
		Icono.pintar(_d, f["ico"], Color.WHITE, Rect2(x, r.position.y + 5.0 * e, 50.0 * e, 50.0 * e))
		x += 58.0 * e
	var bx := r.end.x - 8.0 * e
	var bs: Array = f.get("b", [])
	for i in range(bs.size() - 1, -1, -1):
		var b: Array = bs[i]
		var bw := maxf(92.0 * e, fb.get_string_size(b[0], HORIZONTAL_ALIGNMENT_LEFT, -1, int(17 * e)).x + 24.0 * e)
		var q := Rect2(bx - bw, r.position.y + (r.size.y - 42.0 * e) * 0.5, bw, 42.0 * e)
		var col: Color = (b[3] if b.size() > 3 else AMBAR) if b[2] else Color(0.22, 0.24, 0.28)
		_caja(q, col)
		_txt(b[0], q.get_center() + Vector2(0, 6.0 * e), 17, (TINTA if col.get_luminance() > 0.42 else Color.WHITE) if b[2] else Color(1, 1, 1, 0.45), bw - 8.0 * e, fb, 1)
		bx -= bw + 8.0 * e
	for i in bs.size():          # (en orden de lectura para el mando)
		var b: Array = bs[i]
		var bw := 0.0
		var q := Rect2()
		var ex := r.end.x - 8.0 * e
		for j in range(bs.size() - 1, i - 1, -1):
			bw = maxf(92.0 * e, fb.get_string_size(bs[j][0], HORIZONTAL_ALIGNMENT_LEFT, -1, int(17 * e)).x + 24.0 * e)
			q = Rect2(ex - bw, r.position.y + (r.size.y - 42.0 * e) * 0.5, bw, 42.0 * e)
			ex -= bw + 8.0 * e
		_rects.append([q, b[1], b[2], true])
		if nb == _sel and not tactil:
			_d.draw_rect(q.grow(3.0 * e), Color.WHITE, false, 2.6 * e)
		nb += 1
	var w := bx - x - 6.0 * e
	if str(f.get("s", "")) != "":
		_txt(f["t"], Vector2(x, r.position.y + 25.0 * e), 19, f.get("c", CREMA), w, fb)
		_txt(f["s"], Vector2(x, r.position.y + 46.0 * e), 14.5, GRIS, w)
		if str(f.get("e", "")) != "":
			_txt(f["e"], Vector2(x, r.position.y + 68.0 * e), 16.5, f.get("ec", VERDE.lightened(0.15)), w, fb)
	else:
		_txt(f["t"], Vector2(x, r.position.y + 37.0 * e), 19, f.get("c", CREMA), w, fb)
	return nb
