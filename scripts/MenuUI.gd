class_name MenuUI
extends Control
## Menú principal dibujado a mano, por páginas: inicio · partidas (buscar, crear, código) · amigos · sala · ajustes.
## Solo dibuja y avisa con señales; quien hace las cosas es Main.gd, y lo de los amigos, Amigos.gd.

signal jugar
signal crear_sala(publica: bool)
signal unirse(codigo: String)
signal publicar(si: bool)
signal empezar_sala
signal salir_sala
signal compartir(que: String, whatsapp: bool)
signal hacer_amigo(id: int, nombre: String)
signal cambiar_graficos
signal nueva_partida
signal actualizar
signal descarga_op(que: String)
signal historia(que: String)

const AMBAR := Color(1.0, 0.72, 0.25)
const CREMA := Color(1.0, 0.94, 0.84)
const FONDO := Color(0.055, 0.063, 0.08, 0.94)
const FILA := Color(0.10, 0.115, 0.145, 0.96)
const GRIS := Color(0.74, 0.79, 0.86)
const TINTA := Color(0.07, 0.055, 0.02)
const AZULADO := Color(0.22, 0.3, 0.42)
const VERDE := Color(0.28, 0.78, 0.38)
const ROJO := Color(0.85, 0.25, 0.16)
const APAGADO := Color(0.17, 0.19, 0.23)

const Son := preload("res://scripts/Audio.gd")
const Amigos := preload("res://scripts/Amigos.gd")
var amigos: Amigos
var version := 0
var unidos: Array = []          # nombres de dispositivo ya unidos a la pantalla partida
var carrera_num := 1
var online_ok := true
var online_txt := ""            # nota larga (se quita tocándola)
var invitacion := ""            # código de sala encontrado en el portapapeles (o en la wifi)
var inv_texto := ""             # subtítulo del botón de la invitación (vacío = la del portapapeles)
var wifi_vista: Array = []      # salas de la wifi cuyo aviso ya se cerró a mano
var amigo_copiado := ""         # código de amigo encontrado en el portapapeles
var invita := {}                # invitación en directo de un amigo: {nom, sala, t}
var update_txt := ""            # "" = nada; si no, texto del botón de actualizar
var update_estado := "buscando" # buscando · bajando · aldia · nueva · error
var nov: Node                   # Novedades.gd: la descarga de la versión nueva
var tactil := false
var pagina := "inicio"
var sala := {}                  # lo que hay que enseñar en la sala (lo rellena Main)

var e := 1.0
var _t := 0.0
var _rects := {}
var _pulsado := ""
var _confirmar_nueva := 0.0
var _quitar := ""               # amigo que se está a punto de borrar (hay que tocar dos veces)
var _quitar_t := 0.0
var _toast := ""
var _toast_t := 0.0
var _rapida := false
var _invitados := {}            # amigo → segundos desde que se le invitó
var _por_invitar := ""          # invitar a este en cuanto la sala esté abierta
var _entra := 1.0               # animación de entrada de la página
var _rueda := 0.0               # desplazamiento de la lista
var _rueda_v := 0.0
var _alto_lista := 0.0
var _arrastre := -1.0
var _movido := false
var fuente: Font
var fuente_b: Font
var campo: LineEdit
var campo_amigo: LineEdit
var campo_nombre: LineEdit
var _lista: Control             # las filas se dibujan aquí, recortadas
var _filas: Array = []
var _d: Control                 # dónde se está dibujando ahora
var _r_lista := Rect2()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	fuente = ThemeDB.fallback_font
	var sb := SystemFont.new()
	sb.font_names = PackedStringArray(["Roboto Condensed", "Roboto", "Droid Sans", "DejaVu Sans", "Liberation Sans", "sans-serif"])
	sb.font_weight = 800
	fuente_b = sb
	_d = self
	_lista = Control.new()
	_lista.clip_contents = true
	_lista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lista.draw.connect(_dibuja_lista)
	add_child(_lista)
	campo = _campo("CÓDIGO", 4, true)
	campo.text_submitted.connect(func(_t2): unirse.emit(campo.text))
	campo_amigo = _campo("ABCD-EFGH", 9, true)
	campo_amigo.text_submitted.connect(func(_t2): _anadir())
	campo_nombre = _campo("Tu nombre", 12, false)
	campo_nombre.text_submitted.connect(func(_t2): campo_nombre.release_focus())
	campo_nombre.focus_exited.connect(func():
		if amigos:
			amigos.poner_nombre(campo_nombre.text)
			campo_nombre.text = amigos.nombre)


func _campo(pista: String, largo: int, mayus: bool) -> LineEdit:
	var c := LineEdit.new()
	c.placeholder_text = pista
	c.max_length = largo
	c.alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.visible = false
	c.add_theme_font_override("font", fuente)
	c.add_theme_color_override("font_color", AMBAR)
	c.add_theme_color_override("font_placeholder_color", Color(1, 1, 1, 0.3))
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0, 0, 0, 0.55)
	st.border_color = Color(1, 0.72, 0.25, 0.5)
	st.set_border_width_all(2)
	st.set_corner_radius_all(6)
	c.add_theme_stylebox_override("normal", st)
	var st2 := st.duplicate()
	st2.border_color = AMBAR
	c.add_theme_stylebox_override("focus", st2)
	if mayus:
		c.text_changed.connect(func(tx: String):
			var k := c.caret_column
			c.text = tx.to_upper()
			c.caret_column = k)
	add_child(c)
	return c


func escribiendo() -> bool:
	return campo.has_focus() or campo_amigo.has_focus() or campo_nombre.has_focus()


func ir(p: String) -> void:
	if p == pagina:
		return
	pagina = p
	if p == "historia":
		_hist_txt = Hist.resumen_partida()
	_confirmar_nueva = 0.0
	_entra = 0.0
	_rueda = 0.0
	_rueda_v = 0.0
	_rapida = false
	_quitar = ""
	for c: LineEdit in [campo, campo_amigo, campo_nombre]:
		c.release_focus()
	if p != "sala":
		_por_invitar = ""
	if p == "amigos" and amigos:
		campo_nombre.text = amigos.nombre
	if amigos:
		amigos.buscar(p == "partidas")


## Botón atrás: true si ha servido para algo (si no, se sale del juego)
func atras() -> bool:
	if escribiendo():
		for c: LineEdit in [campo, campo_amigo, campo_nombre]:
			c.release_focus()
		return true
	if pagina == "sala":
		salir_sala.emit()
		return true
	if pagina != "inicio":
		ir("inicio")
		return true
	return false


func avisar(t: String) -> void:
	_toast = t
	_toast_t = 3.6


func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	_t += dt
	_entra = minf(1.0, _entra + dt * 5.0)
	_toast_t = maxf(0.0, _toast_t - dt)
	_confirmar_nueva = maxf(0.0, _confirmar_nueva - dt)
	_quitar_t -= dt
	if _quitar_t <= 0.0:
		_quitar = ""
	for k in _invitados.keys():
		_invitados[k] = float(_invitados[k]) + dt
		if float(_invitados[k]) > 12.0:
			_invitados.erase(k)
	if not invita.is_empty():
		invita["t"] = float(invita["t"]) - dt
		if float(invita["t"]) <= 0.0:
			invita = {}
	if Input.is_action_just_pressed("ui_cancel") and pagina != "inicio":
		atras()
	if amigos:
		if pagina == "partidas" and not amigos.buscando:
			amigos.buscar(true)
		if _rapida and amigos.lleva_buscando() > 2.6:
			_rapida = false
			var s := amigos.mejor_sala(version)
			if s != "":
				unirse.emit(s)
			else:
				crear_sala.emit(true)
				avisar("No había ninguna con sitio: has abierto una pública")
		if _por_invitar != "" and pagina == "sala" and str(sala.get("txt", "")).begins_with("Sala abierta"):
			_invita_a(_por_invitar)
			_por_invitar = ""
	if _arrastre < 0.0:
		_rueda += _rueda_v * dt
		_rueda_v = lerpf(_rueda_v, 0.0, 1.0 - exp(-5.0 * dt))
	_rueda = clampf(_rueda, 0.0, maxf(0.0, _alto_lista - _r_lista.size.y))
	queue_redraw()
	_lista.queue_redraw()


# ------------------------------------------------------------------ dibujo

func _draw() -> void:
	var S := size
	_d = self
	e = clampf(S.y / 720.0, 0.55, 2.0)
	_rects.clear()
	_filas = []
	campo.visible = pagina in ["partidas", "historia"] and online_ok
	campo_amigo.visible = pagina == "amigos" and online_ok
	campo_nombre.visible = pagina == "amigos" and online_ok
	_lista.visible = pagina in ["partidas", "amigos"]
	if pagina == "inicio":
		_inicio(S)
	else:
		draw_rect(Rect2(Vector2.ZERO, S), Color(0.02, 0.024, 0.034, 0.80 + 0.08 * _entra))
		match pagina:
			"partidas": _partidas(S)
			"amigos": _amigos(S)
			"sala": _sala(S)
			"ajustes": _ajustes(S)
			"descarga": _descarga(S)
			"historia": _historia(S)
	_franjas(Rect2(0, 0, S.x, 7.0 * e))
	_avisos(S)


func _inicio(S: Vector2) -> void:
	var m := 28.0 * e
	var izq := clampf(S.x * 0.36, 400.0 * e, 520.0 * e)
	var ve := Color(0.012, 0.014, 0.02, 0.9)
	var ve2 := Color(0.012, 0.014, 0.02, 0.0)
	var xm := izq * 0.92
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(xm, 0), Vector2(xm, S.y), Vector2(0, S.y)]), PackedColorArray([ve, ve, ve, ve]))
	draw_polygon(PackedVector2Array([Vector2(xm, 0), Vector2(izq * 1.5, 0), Vector2(izq * 1.5, S.y), Vector2(xm, S.y)]), PackedColorArray([ve, ve2, ve2, ve]))
	draw_polygon(PackedVector2Array([Vector2(0, S.y * 0.80), Vector2(S.x, S.y * 0.80), Vector2(S.x, S.y), Vector2(0, S.y)]), PackedColorArray([ve2, ve2, ve, ve]))

	# logo
	var w := izq - m
	var y := 24.0 * e
	var tam := 74.0
	_txt("POLVO", Vector2(m + 3.0 * e, y + 68.0 * e + 3.0 * e), tam, Color(0, 0, 0, 0.6), w, fuente_b)
	_txt("POLVO", Vector2(m, y + 68.0 * e), tam, AMBAR, w, fuente_b)
	var wp := fuente_b.get_string_size("POLVO", HORIZONTAL_ALIGNMENT_LEFT, -1, int(tam * e)).x
	draw_colored_polygon(PackedVector2Array([Vector2(m + wp + 14.0 * e, y + 68.0 * e), Vector2(m + wp + 34.0 * e, y + 16.0 * e), Vector2(m + wp + 42.0 * e, y + 16.0 * e), Vector2(m + wp + 22.0 * e, y + 68.0 * e)]), ROJO)
	_txt("Y CHATARRA", Vector2(m + 2.0 * e, y + 112.0 * e + 2.0 * e), 45, Color(0, 0, 0, 0.6), w, fuente_b)
	_txt("Y CHATARRA", Vector2(m, y + 112.0 * e), 45, CREMA, w, fuente_b)
	y += 132.0 * e

	var des := (1.0 - ease(_entra, 0.3)) * -40.0 * e
	var x := m + des
	_boton("jugar", Rect2(x, y, w, 96.0 * e), AMBAR, TINTA, "JUGAR", "Tú solo contra %d rivales" % (Datos.n_coches() - 1), 40, "s:prima")
	y += 104.0 * e
	_boton("ir:historia", Rect2(x, y, w, 66.0 * e), Color(0.50, 0.22, 0.12), Color.WHITE, "MODO HISTORIA", "A pie y en coche, solo o con un amigo", 25, "", "camino")
	y += 74.0 * e
	var w2 := (w - 10.0 * e) * 0.5
	var con := amigos.conectados() if amigos else 0
	_tarjeta("ir:partidas", Rect2(x, y, w2, 92.0 * e), Color(0.13, 0.34, 0.50), "PARTIDAS", "Busca y entra", "globo", 0)
	_tarjeta("ir:amigos", Rect2(x + w2 + 10.0 * e, y, w2, 92.0 * e), Color(0.16, 0.42, 0.27), "AMIGOS",
		("%d conectado%s" % [con, "" if con == 1 else "s"]) if con > 0 else "Añade a los tuyos", "gente", amigos.pedidas.size() if amigos else 0)
	y += 101.0 * e
	_boton("crear:0", Rect2(x, y, w, 62.0 * e), AZULADO, Color.WHITE, "CREAR SALA", "Hasta %d, cada uno en su móvil" % Red.MAX_JUGADORES, 22, "", "mas")
	y += 70.0 * e
	if not tactil or not unidos.is_empty() or not Input.get_connected_joypads().is_empty():
		_partida_local(Rect2(x, y, w, 96.0 * e))

	# abajo: ajustes y versión
	var yb := S.y - 62.0 * e
	_boton("ir:ajustes", Rect2(m, yb, 190.0 * e, 46.0 * e), APAGADO, Color.WHITE, "AJUSTES", "", 18, "", "mandos")
	_version(Rect2(m + 200.0 * e, yb, w - 200.0 * e, 46.0 * e))

	# el coche que llevas
	var car := Datos.carroceria(str(Datos.ranuras[0]["coche"].get("carroceria", "utilitario")))
	var cxm := S.x * 0.54
	var nom := str(car.get("nombre", ""))
	var tn := minf(fuente_b.get_string_size(nom, HORIZONTAL_ALIGNMENT_LEFT, -1, int(26 * e)).x, S.x * 0.3)
	_txt(nom, Vector2(cxm - tn * 0.5, S.y - 56.0 * e), 26, CREMA, S.x * 0.3, fuente_b)
	var inf := "Carrera %d   ·   %s €" % [carrera_num, _miles(int(Datos.ranuras[0]["dinero"]))]
	var ti := fuente.get_string_size(inf, HORIZONTAL_ALIGNMENT_LEFT, -1, int(17 * e)).x
	_txt(inf, Vector2(cxm - ti * 0.5, S.y - 30.0 * e), 17, AMBAR, -1, fuente)

	# derecha: mi ficha y quién anda por ahí
	var wd := clampf(S.x * 0.27, 300.0 * e, 370.0 * e)
	var xd := S.x - m - wd - des
	y = 26.0 * e
	if not online_ok or amigos == null:
		_panel(Rect2(xd, y, wd, 60.0 * e))
		_txt("Online no disponible en este aparato", Vector2(xd + 14.0 * e, y + 36.0 * e), 16, GRIS, wd - 28.0 * e)
		return
	_rects["ir:amigos#"] = Rect2(xd, y, wd, 62.0 * e)
	_panel(_rects["ir:amigos#"])
	_avatar(Vector2(xd + 34.0 * e, y + 31.0 * e), 20.0 * e, amigos.nombre, amigos.cod, not amigos.sin_red())
	_txt(amigos.nombre, Vector2(xd + 66.0 * e, y + 28.0 * e), 20, CREMA, wd - 130.0 * e, fuente_b)
	_txt("Sin conexión: reintentando…" if amigos.sin_red() else ("Ponte un nombre tocando aquí" if amigos.nombre.begins_with("Piloto ") else "Código " + Amigos.bonito(amigos.cod)),
		Vector2(xd + 66.0 * e, y + 49.0 * e), 14.5, GRIS, wd - 80.0 * e)
	y += 76.0 * e
	var gente: Array = amigos.lista().filter(func(a): return a["on"])
	if amigos.amigos.is_empty():
		_panel(Rect2(xd, y, wd, 150.0 * e))
		_txt("JUEGA CON LOS TUYOS", Vector2(xd + 16.0 * e, y + 30.0 * e), 18, CREMA, wd - 32.0 * e, fuente_b)
		_txt("Mándales tu código y los verás aquí", Vector2(xd + 16.0 * e, y + 54.0 * e), 15, GRIS, wd - 32.0 * e)
		_txt("cuando estén jugando.", Vector2(xd + 16.0 * e, y + 74.0 * e), 15, GRIS, wd - 32.0 * e)
		_boton("mandar:amigo:1", Rect2(xd + 12.0 * e, y + 90.0 * e, wd - 24.0 * e, 48.0 * e), VERDE, TINTA, "MANDAR MI CÓDIGO", "", 18, "s:contactos")
		y += 162.0 * e
	else:
		_txt("CONECTADOS" if not gente.is_empty() else "NADIE CONECTADO AHORA", Vector2(xd + 2.0 * e, y + 14.0 * e), 15, GRIS, wd, fuente_b)
		y += 24.0 * e
		var tope := S.y - 100.0 * e - (90.0 * e if online_txt != "" else 0.0)
		for a: Dictionary in gente:
			if y + 66.0 * e > tope:
				break
			_fila_amigo(Rect2(xd, y, wd, 62.0 * e), a, true)
			y += 69.0 * e
	if online_txt != "":
		var li := online_txt.split("\n")
		var hn := (24.0 + 20.0 * li.size()) * e
		var rn := Rect2(xd, maxf(y + 6.0 * e, S.y - 76.0 * e - hn), wd, hn)
		_rects["nota"] = rn
		_caja(rn, Color(0.10, 0.09, 0.05, 0.95), Color(1, 0.72, 0.25, 0.5))
		for i in li.size():
			_txt(li[i], rn.position + Vector2(14.0, 27.0 + 20.0 * i) * e, 14.5, CREMA, wd - 28.0 * e)


func _partida_local(r: Rect2) -> void:
	_panel(r)
	_txt("PANTALLA PARTIDA", r.position + Vector2(12, 22) * e, 14, GRIS, -1, fuente_b)
	_txt("pulsa Aceptar en cada mando", r.position + Vector2(152, 22) * e, 14, GRIS, r.size.x - 164.0 * e)
	var cw := (r.size.x - 24.0 * e - 3 * 8.0 * e) / 4.0
	for i in 4:
		var rc := Rect2(r.position + Vector2(12.0 * e + i * (cw + 8.0 * e), 32.0 * e), Vector2(cw, 54.0 * e))
		var col: Color = Datos.COLORES[i]
		var dentro := i < unidos.size()
		_caja(rc, Color(col.r, col.g, col.b, 0.34 if dentro else 0.1), Color(col.r, col.g, col.b, 1.0 if dentro else 0.5), 6.0)
		_txt("J%d" % (i + 1), rc.position + Vector2(9, 23) * e, 18, Color.WHITE if dentro else GRIS, -1, fuente_b)
		_txt(str(unidos[i]) if dentro else "libre", rc.position + Vector2(9, 43) * e, 13.5, CREMA if dentro else GRIS, rc.size.x - 14.0 * e)


func _version(r: Rect2) -> void:
	if nov != null and nov.activa():
		_version_nueva(r)
	elif update_estado == "nueva":
		var pul := 0.5 + 0.5 * sin(_t * 4.0)
		_boton("actualizar", r, VERDE.lerp(Color(0.5, 1, 0.5), pul * 0.4), TINTA, update_txt, "", 16)
	else:
		_panel(r)
		_txt("v%d" % version, r.position + Vector2(12, 30) * e, 18, AMBAR, -1, fuente_b)
		_txt({"buscando": "Buscando versión…", "aldia": "Última versión", "error": "Sin conexión", "limite": "Prueba en un rato"}.get(update_estado, ""),
			r.position + Vector2(56, 29) * e, 14, GRIS, r.size.x - 66.0 * e)


## El botón de abajo mientras hay versión nueva: cómo va, y al tocarlo, la página de la descarga
func _version_nueva(r: Rect2) -> void:
	var es: String = nov.estado
	if es == "lista":
		var pul := 0.5 + 0.5 * sin(_t * 4.0)
		_boton("ir:descarga", r, VERDE.lerp(Color(0.5, 1, 0.5), pul * 0.4), TINTA, "ESTRENAR v%d" % nov.version, "", 16)
		return
	_rects["ir:descarga"] = r
	_caja(r, FONDO if _pulsado != "ir:descarga" else APAGADO, Color(1, 0.72, 0.25, 0.45))
	var pr := clampf(float(nov.hechos) / maxf(1.0, nov.total), 0.0, 1.0)
	var col := VERDE if es in ["bajando", "montando"] else AMBAR
	draw_rect(Rect2(r.position + Vector2(10, 35) * e, Vector2(r.size.x - 20.0 * e, 5.0 * e)), Color(1, 1, 1, 0.12))
	draw_rect(Rect2(r.position + Vector2(10, 35) * e, Vector2((r.size.x - 20.0 * e) * pr, 5.0 * e)), col)
	var tx: String = {"mirando": "MIRANDO v%d…", "pregunta": "BAJAR v%d", "bajando": "BAJANDO v%d", "pausa": "v%d EN PAUSA",
		"sinred": "v%d SIN SEÑAL", "wifi": "v%d SIN WIFI", "montando": "MONTANDO v%d", "error": "v%d HA FALLADO"}.get(es, "v%d") % nov.version
	var der := "%d %%" % int(pr * 100.0) if nov.total > 0 and es != "pregunta" else (_megas(nov.total) if nov.total > 0 else "")
	var wd := fuente_b.get_string_size(der, HORIZONTAL_ALIGNMENT_LEFT, -1, int(15 * e)).x
	_txt(tx, r.position + Vector2(12, 25) * e, 15, CREMA, r.size.x - 30.0 * e - wd, fuente_b)
	_txt(der, r.position + Vector2(r.size.x - 12.0 * e - wd, 25.0 * e), 15, col, -1, fuente_b)


static func _megas(b: int) -> String:
	return ("%.1f MB" % (b / 1.0e6)).replace(".", ",") if b < 10_000_000 else "%d MB" % roundi(b / 1.0e6)


# ------------------------------------------------------------------ páginas de dentro

## Cabecera con la flecha de volver. Devuelve dónde empieza el contenido
func _cabecera(S: Vector2, titulo: String, sub: String) -> float:
	var m := 28.0 * e
	var r := Rect2(m, 24.0 * e, 60.0 * e, 56.0 * e)
	_rects["atras"] = r
	_caja(r, APAGADO if _pulsado != "atras" else APAGADO.lightened(0.15), Color(1, 1, 1, 0.25))
	var c := r.get_center()
	draw_polyline(PackedVector2Array([c + Vector2(6, -11) * e, c + Vector2(-6, 0) * e, c + Vector2(6, 11) * e]), CREMA, 4.0 * e, true)
	_txt(titulo, Vector2(m + 78.0 * e, 54.0 * e), 34, CREMA, S.x * 0.5, fuente_b)
	_txt(sub, Vector2(m + 80.0 * e, 77.0 * e), 15.5, GRIS, S.x * 0.55)
	return 100.0 * e


## Reparte la pantalla: lista a la izquierda y columna de acciones a la derecha
func _reparto(S: Vector2, y0: float) -> Array:
	var m := 28.0 * e
	var wd := clampf(S.x * 0.32, 360.0 * e, 460.0 * e)
	var des := (1.0 - ease(_entra, 0.3)) * 30.0 * e
	return [Rect2(m, y0 + des, S.x - wd - m * 2.0 - 18.0 * e, S.y - y0 - 24.0 * e), Rect2(S.x - m - wd, y0 + des, wd, S.y - y0 - 24.0 * e)]


func _partidas(S: Vector2) -> void:
	var l := _juntas()
	var abiertas := l.size()
	var sub := "Conectando…" if amigos == null or amigos.lleva_buscando() <= 0.0 else ("Buscando" + ".".repeat(1 + int(_t * 2.0) % 3) if amigos.lleva_buscando() < 2.0 and abiertas == 0 else ("%d partida%s abierta%s" % [abiertas, "" if abiertas == 1 else "s", "" if abiertas == 1 else "s"]))
	var y0 := _cabecera(S, "PARTIDAS", sub)
	var q := _reparto(S, y0)
	_pon_lista(q[0], l.map(func(i): return ["sala", i]), 78.0)
	if l.is_empty():
		_vacio(q[0], "globo", "No hay partidas abiertas ahora mismo" if amigos and amigos.lleva_buscando() > 2.0 else "Buscando partidas…",
			"Abre tú una pública: quien busque te verá y entrará,", "aunque ya hayáis empezado a correr.")
	var r: Rect2 = q[1]
	var y := r.position.y
	_boton("rapida", Rect2(r.position.x, y, r.size.x, 88.0 * e), AMBAR, TINTA, "BUSCANDO…" if _rapida else "PARTIDA RÁPIDA", "Te mete en la mejor; si no hay, abre una", 28, "s:prima")
	y += 102.0 * e
	_boton("crear:1", Rect2(r.position.x, y, r.size.x, 66.0 * e), Color(0.13, 0.34, 0.50), Color.WHITE, "CREAR SALA PÚBLICA", "La ve cualquiera que busque partida", 20, "", "globo")
	y += 76.0 * e
	_boton("crear:0", Rect2(r.position.x, y, r.size.x, 66.0 * e), AZULADO, Color.WHITE, "CREAR SALA PRIVADA", "Solo con el código o siendo tu amigo", 20, "", "candado")
	y += 86.0 * e
	_panel(Rect2(r.position.x, y, r.size.x, 106.0 * e))
	_txt("¿TIENES UN CÓDIGO DE SALA?", Vector2(r.position.x + 14.0 * e, y + 26.0 * e), 15, GRIS, r.size.x - 28.0 * e, fuente_b)
	var cw := (r.size.x - 38.0 * e) * 0.5
	_pon_campo(campo, Rect2(r.position.x + 14.0 * e, y + 38.0 * e, cw, 54.0 * e), 26)
	_boton("unirse", Rect2(r.position.x + 24.0 * e + cw, y + 38.0 * e, cw, 54.0 * e), VERDE, TINTA, "ENTRAR", "", 20)


const Hist := preload("res://scripts/Historia.gd")

## MODO HISTORIA: seguir, empezar, abrirlo a un amigo o entrar en el suyo
func _historia(S: Vector2) -> void:
	var y0 := _cabecera(S, "MODO HISTORIA", "65 kilómetros de desierto hasta el faro. Solo o con un amigo")
	var q := _reparto(S, y0)
	var hay := Hist.hay_partida()
	var a: Rect2 = q[0]
	if _hist_foto == null and ResourceLoader.exists("res://texturas/historia.jpg"):
		_hist_foto = load("res://texturas/historia.jpg")
	var im := _hist_foto
	var al := minf(a.size.y - 176.0 * e, a.size.x * 9.0 / 16.0)
	_panel(a)
	if im != null:
		var ts := im.get_size()
		var k := maxf((a.size.x - 16.0 * e) / ts.x, al / ts.y)
		var tr := Vector2((a.size.x - 16.0 * e) / k, al / k)
		draw_texture_rect_region(im, Rect2(a.position + Vector2(8, 8) * e, Vector2(a.size.x - 16.0 * e, al)), Rect2((ts - tr) * 0.5, tr))
	var y := a.position.y + al + 36.0 * e
	for l: String in ["Andas en primera persona, te subes al coche y conduces en tercera.", "Busca piezas en ruinas, silos y gasolineras. Móntalas o véndelas.", "Los coches abandonados se arreglan y son tuyos.", "Cada gasolinera tiene unos litros. Cuando se acaban, se acaban.", "Vigila gasolina, aceite y agua. Cuanto más lejos llegas, más dinero."]:
		_txt("·  " + l, Vector2(a.position.x + 18.0 * e, y), 17, CREMA, a.size.x - 36.0 * e)
		y += 27.0 * e
	var r: Rect2 = q[1]
	y = r.position.y
	if hay:
		_boton("hist:sigue", Rect2(r.position.x, y, r.size.x, 88.0 * e), AMBAR, TINTA, "CONTINUAR", _hist_txt, 30, "s:kilometraje")
		y += 98.0 * e
	_boton("hist:nueva", Rect2(r.position.x, y, r.size.x, (60.0 if hay else 88.0) * e), AZULADO if hay else AMBAR, Color.WHITE if hay else TINTA, ("¿SEGURO? SE BORRA LA OTRA" if _confirmar_nueva > 0.0 else "EMPEZAR DE CERO") if hay else "EMPEZAR EL VIAJE", "", 20 if hay else 28, "", "mas")
	y += (72.0 if hay else 100.0) * e
	_boton("hist:ciudad", Rect2(r.position.x, y, r.size.x, 62.0 * e), Color(0.34, 0.20, 0.16), Color.WHITE, "IR DIRECTO A VALDESOL", "La ciudad amurallada, desde sus puertas. Tu viaje no se toca", 20, "s:chatarra")
	y += 74.0 * e
	if online_ok:
		_boton("hist:amigo", Rect2(r.position.x, y, r.size.x, 72.0 * e), Color(0.16, 0.42, 0.27), Color.WHITE, "JUGAR CON UN AMIGO", "Abre tu viaje: aparecerá a tu lado", 21, "", "gente")
		y += 86.0 * e
		_panel(Rect2(r.position.x, y, r.size.x, 106.0 * e))
		_txt("¿TIENES EL CÓDIGO DE SU SALA?", Vector2(r.position.x + 14.0 * e, y + 26.0 * e), 15, GRIS, r.size.x - 28.0 * e, fuente_b)
		var cw := (r.size.x - 38.0 * e) * 0.5
		_pon_campo(campo, Rect2(r.position.x + 14.0 * e, y + 38.0 * e, cw, 54.0 * e), 26)
		_boton("unirse", Rect2(r.position.x + 24.0 * e + cw, y + 38.0 * e, cw, 54.0 * e), VERDE, TINTA, "ENTRAR", "", 20)


var _hist_txt := ""
var _hist_foto: Texture2D


## Todas las salas a las que se puede entrar: amigos, wifi y públicas, sin repetir
func _juntas() -> Array:
	var l: Array = []
	var vistas := {}
	if amigos:
		for a: Dictionary in amigos.lista():
			var i: Dictionary = a["info"]
			if a["on"] and str(i.get("sala", "")) != "" and not vistas.has(i["sala"]):
				vistas[i["sala"]] = true
				l.append(i.merged({"de": "amigo", "quien": a["nom"], "cod": a["cod"]}, true))
	for c: String in Red.salas_lan:
		if not vistas.has(c):
			vistas[c] = true
			var i: Dictionary = amigos.salas.get(c, {}) if amigos else {}
			l.append(i.merged({"sala": c, "de": "wifi"}, true))
	if amigos:
		var p: Array = []
		for c: String in amigos.salas:
			if not vistas.has(c):
				p.append((amigos.salas[c] as Dictionary).merged({"de": "publica"}, true))
		p.sort_custom(func(x, y): return int(x["n"]) > int(y["n"]) if x["n"] != y["n"] else str(x["sala"]) < str(y["sala"]))
		l.append_array(p)
	return l


static func estado_de(i: Dictionary) -> String:
	var est := str(i.get("est", ""))
	var t: String = {"EN LA SALA": "Esperando gente en la sala", "EN EL TALLER": "En el taller", "EN CARRERA": "En carrera", "RESULTADOS": "Viendo resultados", "EN EL MENÚ": "En el menú"}.get(est, est.capitalize())
	if str(i.get("mapa", "")) != "" and est != "EN LA SALA":
		t += " · " + str(i["mapa"])
	if est == "EN CARRERA" and int(i.get("queda", 0)) > 0:
		t += " · quedan %d s" % int(i["queda"])
	return t


func _amigos(S: Vector2) -> void:
	var y0 := _cabecera(S, "AMIGOS", "Sin conexión: reintentando…" if amigos.sin_red() else "%d conectados de %d" % [amigos.conectados(), amigos.amigos.size()])
	var q := _reparto(S, y0)
	var f: Array = []
	for p: Dictionary in amigos.pedidas:
		f.append(["pide", p])
	for a: Dictionary in amigos.lista():
		f.append(["amigo", a])
	_pon_lista(q[0], f, 78.0)
	if f.is_empty():
		_vacio(q[0], "gente", "Todavía no tienes amigos aquí", "Mándales tu código, o escribe el suyo a la derecha.", "También puedes añadir a quien juegue contigo en una sala.")
	var r: Rect2 = q[1]
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	_panel(Rect2(x, y, w, 176.0 * e))
	_txt("TU CÓDIGO DE AMIGO", Vector2(x + 16.0 * e, y + 28.0 * e), 15, GRIS, w - 32.0 * e, fuente_b)
	var cb := Amigos.bonito(amigos.cod)
	var tw := fuente_b.get_string_size(cb, HORIZONTAL_ALIGNMENT_LEFT, -1, int(46 * e)).x
	_txt(cb, Vector2(x + (w - tw) * 0.5, y + 84.0 * e), 46, AMBAR, w - 32.0 * e, fuente_b)
	var w2 := (w - 38.0 * e) * 0.5
	_boton("mandar:amigo:1", Rect2(x + 14.0 * e, y + 108.0 * e, w2, 54.0 * e), VERDE, TINTA, "WHATSAPP", "", 18, "s:contactos")
	_boton("mandar:amigo:0", Rect2(x + 24.0 * e + w2, y + 108.0 * e, w2, 54.0 * e), AZULADO, Color.WHITE, "COPIAR", "", 18)
	y += 190.0 * e
	_panel(Rect2(x, y, w, 108.0 * e))
	_txt("AÑADIR A ALGUIEN", Vector2(x + 16.0 * e, y + 27.0 * e), 15, GRIS, w - 32.0 * e, fuente_b)
	_pon_campo(campo_amigo, Rect2(x + 14.0 * e, y + 40.0 * e, w * 0.56, 54.0 * e), 23)
	_boton("anadir", Rect2(x + 24.0 * e + w * 0.56, y + 40.0 * e, w * 0.44 - 38.0 * e, 54.0 * e), VERDE, TINTA, "AÑADIR", "", 18)
	y += 122.0 * e
	_panel(Rect2(x, y, w, 108.0 * e))
	_txt("TU NOMBRE", Vector2(x + 16.0 * e, y + 27.0 * e), 15, GRIS, w - 32.0 * e, fuente_b)
	_pon_campo(campo_nombre, Rect2(x + 14.0 * e, y + 40.0 * e, w - 28.0 * e, 54.0 * e), 23)


func _sala(S: Vector2) -> void:
	var jug: Array = sala.get("jug", [])
	var esp: Dictionary = sala.get("espera", {})
	var host := bool(sala.get("host", false))
	var tit := "TU SALA" if host else ("SALA DE %s" % str(jug[0]["nom"]).to_upper() if not jug.is_empty() else "SALA %s" % str(sala.get("codigo", "")))
	var sub := str(sala.get("txt", "")).split("\n")[0]
	if not esp.is_empty():
		sub = "Ya estás dentro"
	elif jug.size() > 1:
		var nc := int(sala.get("coches", 0))
		sub = "%d de %d jugadores" % [jug.size(), int(sala.get("max", 6))] + ("  ·  carrera de %d coches, para el móvil más justo" % nc if nc > 0 and nc < 100 else "")
	var y0 := _cabecera(S, tit, sub)
	var q := _reparto(S, y0)
	var r: Rect2 = q[0]
	var mx := int(sala.get("max", 6))
	if not esp.is_empty():
		_espera(r, esp)
	else:
		var gap := 12.0 * e
		var cw := (r.size.x - gap) * 0.5
		var ch := minf(150.0 * e, (r.size.y - gap * 2.0) / 3.0)
		for i in mx:
			var rc := Rect2(r.position + Vector2((i % 2) * (cw + gap), (i / 2) * (ch + gap)), Vector2(cw, ch))
			_plaza(rc, i, jug[i] if i < jug.size() else {})
	# columna
	r = q[1]
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	var alto := 238.0 if host else 172.0
	_panel(Rect2(x, y, w, alto * e))
	_txt("CÓDIGO DE LA SALA", Vector2(x + 16.0 * e, y + 28.0 * e), 15, GRIS, w - 32.0 * e, fuente_b)
	var cb := " ".join(str(sala.get("codigo", "")).split(""))
	var tw := fuente_b.get_string_size(cb, HORIZONTAL_ALIGNMENT_LEFT, -1, int(46 * e)).x
	_txt(cb, Vector2(x + (w - tw) * 0.5, y + 82.0 * e), 46, AMBAR, w - 32.0 * e, fuente_b)
	var w2 := (w - 38.0 * e) * 0.5
	_boton("mandar:sala:1", Rect2(x + 14.0 * e, y + 104.0 * e, w2, 54.0 * e), VERDE, TINTA, "WHATSAPP", "", 18, "s:contactos")
	_boton("mandar:sala:0", Rect2(x + 24.0 * e + w2, y + 104.0 * e, w2, 54.0 * e), AZULADO, Color.WHITE, "COPIAR", "", 18)
	if host:
		var pu := bool(sala.get("publica", false))
		var rp := Rect2(x + 14.0 * e, y + 170.0 * e, w - 28.0 * e, 54.0 * e)
		_rects["publica"] = rp
		_caja(rp, FILA, Color(1, 1, 1, 0.15))
		_glifo("globo" if pu else "candado", rp.position + Vector2(28, 27) * e, 13.0 * e, VERDE if pu else GRIS)
		_txt("SALA PÚBLICA" if pu else "SALA PRIVADA", rp.position + Vector2(54, 24) * e, 16, CREMA, w * 0.5, fuente_b)
		_txt("La ve quien busca partida" if pu else "Solo código o amigos", rp.position + Vector2(54, 43) * e, 13.5, GRIS, w - 150.0 * e)
		_interruptor(Vector2(rp.end.x - 44.0 * e, rp.get_center().y), pu)
	y += (alto + 14.0) * e
	var yf := r.end.y - 88.0 * e
	if amigos:
		var on: Array = amigos.lista().filter(func(a): return a["on"] and str(a["info"].get("sala", "")) != str(sala.get("codigo", "")))
		if not on.is_empty() and y + 80.0 * e < yf:
			_txt("INVITA A UN AMIGO", Vector2(x + 2.0 * e, y + 14.0 * e), 14, GRIS, w, fuente_b)
			y += 22.0 * e
			for a: Dictionary in on:
				if y + 58.0 * e > yf - 6.0 * e:
					break
				_fila_amigo(Rect2(x, y, w, 56.0 * e), a, false)
				y += 62.0 * e
	if host:
		var pue := bool(sala.get("puede", false))
		_boton("empezar", Rect2(x, yf, w, 88.0 * e), AMBAR if pue else APAGADO, TINTA if pue else GRIS, "¡EMPEZAR!", "Pueden seguir entrando después" if pue else "Hace falta alguien más", 34, "s:prima")
	elif esp.is_empty():
		_panel(Rect2(x, yf, w, 88.0 * e))
		_txt("Esperando a que empiece" if not jug.is_empty() else str(sala.get("txt", "")).split("\n")[0], Vector2(x + 18.0 * e, yf + 50.0 * e), 19, CREMA, w - 36.0 * e, fuente_b)


func _espera(r: Rect2, i: Dictionary) -> void:
	_panel(r)
	var c := Vector2(r.get_center().x, r.position.y + minf(150.0 * e, r.size.y * 0.32))
	var corre := str(i.get("est", "")) == "EN CARRERA"
	var q := int(i.get("queda", 0))
	draw_arc(c, 62.0 * e, 0.0, TAU, 48, Color(1, 1, 1, 0.12), 9.0 * e, true)
	var a := _t * 2.4
	draw_arc(c, 62.0 * e, a, a + 1.5, 20, AMBAR, 9.0 * e, true)
	var n := "%d" % q if corre and q > 0 else "…"
	var tn := fuente_b.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, int(44 * e)).x
	_txt(n, c + Vector2(-tn * 0.5, 15.0 * e), 44, CREMA, -1, fuente_b)
	var li := ["HAY CARRERA EN MARCHA" if corre else "PREPARANDO LA SIGUIENTE", "Entras en la siguiente, sin hacer nada.", "%s · %d jugadores" % [estado_de(i), int(i.get("n", 1))]]
	var noms: Array = i.get("noms", [])
	if not noms.is_empty():
		li.append("Dentro: " + ", ".join(noms.map(func(z): return Amigos.limpio(str(z)))))
	for k in li.size():
		var tm: float = [26.0, 18.0, 16.0, 16.0][k]
		var fo: Font = fuente_b if k == 0 else fuente
		var an := minf(fo.get_string_size(li[k], HORIZONTAL_ALIGNMENT_LEFT, -1, int(tm * e)).x, r.size.x - 40.0 * e)
		_txt(li[k], Vector2(c.x - an * 0.5, c.y + (118.0 + [0.0, 32.0, 64.0, 88.0][k]) * e), tm, [CREMA, CREMA, GRIS, GRIS][k], r.size.x - 40.0 * e, fo)


func _plaza(r: Rect2, i: int, j: Dictionary) -> void:
	var col: Color = Datos.COLORES[i % Datos.COLORES.size()]
	if j.is_empty():
		_caja(r, Color(0.06, 0.07, 0.09, 0.7), Color(1, 1, 1, 0.10))
		_glifo("mas", r.position + Vector2(38.0 * e, r.size.y * 0.5), 11.0 * e, Color(1, 1, 1, 0.22))
		_txt("Sitio libre", Vector2(r.position.x + 70.0 * e, r.get_center().y + 6.0 * e), 17, Color(1, 1, 1, 0.35), r.size.x - 80.0 * e)
		return
	_caja(r, Color(col.r, col.g, col.b, 0.20).blend(Color(0.05, 0.06, 0.08, 0.55)), Color(col.r, col.g, col.b, 0.75))
	draw_rect(Rect2(r.position + Vector2(5, 8) * e, Vector2(5.0 * e, r.size.y - 16.0 * e)), col)
	_avatar(Vector2(r.position.x + 44.0 * e, r.get_center().y), 23.0 * e, str(j["nom"]), "", true, col)
	var x := r.position.x + 80.0 * e
	var puede := not bool(j["tu"]) and amigos != null and amigos.amigos.all(func(a): return a["nom"] != j["nom"])
	var an := r.end.x - x - (74.0 * e if puede else 14.0 * e)
	_txt(str(j["nom"]), Vector2(x, r.get_center().y - 2.0 * e), 21, CREMA, an, fuente_b)
	var et := "Tú" if bool(j["tu"]) else ("Anfitrión" if bool(j["anf"]) else "Listo")
	if bool(j["tu"]) and bool(j["anf"]):
		et = "Tú, el anfitrión"
	if bool(j.get("vieja", false)):
		et = "Otra versión: que actualice"
	_txt(et, Vector2(x, r.get_center().y + 21.0 * e), 14.5, ROJO.lightened(0.4) if bool(j.get("vieja", false)) else GRIS, an)
	if puede:
		var rb := Rect2(r.end.x - 66.0 * e, r.get_center().y - 27.0 * e, 54.0 * e, 54.0 * e)
		_rects["amistad:%d:%s" % [int(j["id"]), str(j["nom"])]] = rb
		_caja(rb, Color(0.16, 0.42, 0.27), Color(1, 1, 1, 0.25))
		_glifo("gente", rb.get_center() + Vector2(-5, 0) * e, 12.0 * e, Color.WHITE)
		_glifo("mas", rb.get_center() + Vector2(15, -10) * e, 5.5 * e, Color.WHITE)


func _ajustes(S: Vector2) -> void:
	var y0 := _cabecera(S, "AJUSTES", "Se guardan solos")
	var m := 28.0 * e
	var gap := 16.0 * e
	var w := (S.x - m * 2.0 - gap) * 0.5
	var y := y0
	# izquierda
	var k := 2 if Datos.compatible else (1 if Datos.graficos_bajos else 0)
	_opciones("graf", Rect2(m, y, w, 128.0 * e), "GRÁFICOS", ["ALTOS", "BAJOS", "COMPATIBLES"], k,
		["Todo puesto: 100 coches", "Para móviles justos: 20 coches y menos memoria", "Lo más básico. Ponlo si el juego se ve gris o se cierra"][k])
	y += 142.0 * e
	_opciones("luz", Rect2(m, y, w, 104.0 * e), "LUZ DE LOS COCHES", ModeloCoche.LUCES, ModeloCoche.estilo, "")
	y += 118.0 * e
	_panel(Rect2(m, y, w, 104.0 * e))
	_txt("TU MÓVIL", Vector2(m + 16.0 * e, y + 28.0 * e), 15, GRIS, -1, fuente_b)
	_txt("Gráfica: " + Datos.nombre_gpu(), Vector2(m + 16.0 * e, y + 56.0 * e), 16, CREMA, w - 32.0 * e)
	_txt("Memoria: %d MB   ·   Versión %d" % [Datos.ram_mb(), version], Vector2(m + 16.0 * e, y + 82.0 * e), 16, CREMA, w - 32.0 * e)
	# derecha
	var x := m + w + gap
	y = y0
	_opciones("mus", Rect2(x, y, w, 104.0 * e), "MÚSICA", Son.NOMBRE_VOL, Datos.vol_musica, "")
	y += 118.0 * e
	_opciones("son", Rect2(x, y, w, 104.0 * e), "SONIDO", Son.NOMBRE_VOL, Datos.vol_sonido, "")
	y += 118.0 * e
	_panel(Rect2(x, y, w, 128.0 * e))
	_txt("EMPEZAR DE CERO", Vector2(x + 16.0 * e, y + 28.0 * e), 15, GRIS, -1, fuente_b)
	_txt("Borra coches, dinero y mejoras. Los amigos se quedan.", Vector2(x + 16.0 * e, y + 52.0 * e), 15, GRIS, w - 32.0 * e)
	_boton("nueva", Rect2(x + 14.0 * e, y + 64.0 * e, w - 28.0 * e, 50.0 * e), ROJO if _confirmar_nueva > 0.0 else APAGADO, Color.WHITE,
		"¿BORRAR TODO? TOCA OTRA VEZ" if _confirmar_nueva > 0.0 else "BORRAR MI PARTIDA", "", 17)
	_version(Rect2(x, S.y - 70.0 * e, w, 46.0 * e))


## La versión nueva: cómo va la descarga y qué hacer con ella
func _descarga(S: Vector2) -> void:
	var es: String = nov.estado if nov != null else ""
	var y0 := _cabecera(S, "VERSIÓN %d" % nov.version if es != "" else "VERSIÓN %d" % version, "Tienes la %d. Solo se baja lo que ha cambiado" % version if es != "" else "Ya tienes la última")
	var m := 28.0 * e
	var gap := 16.0 * e
	var w := (S.x - m * 2.0 - gap) * 0.56
	var x := m
	var y := y0
	var al := S.y - y0 - 24.0 * e
	_panel(Rect2(x, y, w, al))
	var pr := clampf(float(nov.hechos) / maxf(1.0, nov.total), 0.0, 1.0)
	var col := VERDE if es in ["bajando", "montando", "lista"] else AMBAR
	if es == "lista":
		pr = 1.0
	var gr := "%d %%" % int(pr * 100.0)
	_txt(gr, Vector2(x + 24.0 * e, y + 104.0 * e), 88, col, -1, fuente_b)
	var tx: String = {"mirando": "Mirando qué ha cambiado…", "pregunta": "Estás con datos móviles", "bajando": "Bajando", "pausa": "En pausa", "sinred": "Sin señal",
		"wifi": "Esperando a la wifi", "montando": "Preparándola…", "lista": "Lista", "error": "No ha salido bien", "": "Nada que bajar"}.get(es, "")
	var wg := fuente_b.get_string_size(gr, HORIZONTAL_ALIGNMENT_LEFT, -1, int(88 * e)).x + 46.0 * e
	_txt(tx, Vector2(x + wg, y + 64.0 * e), 30, CREMA, w - wg - 16.0 * e, fuente_b)
	var li := ""
	if nov.total > 0 and es != "lista":
		li = "%s de %s" % [_megas(nov.hechos), _megas(nov.total)]
		if es == "bajando" and nov.velocidad > 2000.0:
			var q := int((nov.total - nov.hechos) / nov.velocidad)
			li += "  ·  %s/s  ·  %s" % [_megas(int(nov.velocidad)), "queda %d s" % q if q < 90 else "quedan %d min" % roundi(q / 60.0)]
	elif es == "lista":
		li = "Se cierra y se abre solo en un momento"
	_txt(li, Vector2(x + wg, y + 96.0 * e), 18, GRIS, w - wg - 16.0 * e)
	var rb := Rect2(x + 24.0 * e, y + 134.0 * e, w - 48.0 * e, 26.0 * e)
	_caja(rb, Color(0, 0, 0, 0.5), Color(1, 1, 1, 0.15), 6.0)
	if pr > 0.0:
		_caja(Rect2(rb.position, Vector2(maxf(rb.size.y, rb.size.x * pr), rb.size.y)), col, Color(0, 0, 0, 0), 6.0)
	if es == "bajando":          # un brillo que corre: se ve que está viva
		var k := fmod(_t * 0.6, 1.0)
		draw_rect(Rect2(rb.position.x + maxf(0.0, rb.size.x * pr - 60.0 * e) * k, rb.position.y + 3.0 * e, 60.0 * e * minf(1.0, pr * 8.0), rb.size.y - 6.0 * e), Color(1, 1, 1, 0.16))
	var ex: String = {"pregunta": "Son %s. Si prefieres, déjalo para cuando tengas wifi." % _megas(nov.total - nov.hechos), "bajando": "Puedes jugar mientras. Si se va la señal, sigue sola por donde iba.",
		"pausa": "Lo que ya ha bajado está guardado.", "sinred": "En cuanto vuelva sigue sola por donde iba. No hay que hacer nada.", "wifi": "Seguirá sola en cuanto te conectes a una wifi.",
		"error": nov.nota, "lista": "Tu partida se queda como está. También se pone sola la próxima vez que abras el juego."}.get(es, "")
	_txt(ex, Vector2(x + 24.0 * e, y + 194.0 * e), 17, CREMA, w - 48.0 * e)
	var bt := Rect2(x + 24.0 * e, y + al - 112.0 * e, w - 48.0 * e, 88.0 * e)
	match es:
		"lista": _boton("desc:reinicia", bt, VERDE, TINTA, "ESTRENARLA YA", "", 30)
		"pregunta": _boton("desc:adelante", bt, AMBAR, TINTA, "BAJARLA AHORA", "", 30)
		"bajando", "sinred", "wifi": _boton("desc:pausa", bt, AZULADO, Color.WHITE, "PAUSAR", "", 30)
		"pausa", "error": _boton("desc:sigue", bt, AMBAR, TINTA, "SEGUIR" if es == "pausa" else "OTRA VEZ", "", 30)
	x += w + gap
	w = S.x - m - x
	_opciones("dwifi", Rect2(x, y, w, 132.0 * e), "CON QUÉ SE BAJA", ["WIFI Y DATOS", "SOLO WIFI"], 1 if nov.solo_wifi else 0,
		"Con datos no gasta nada" if nov.solo_wifi else "Con datos pregunta si son más de 25 MB")
	y += 148.0 * e
	_opciones("dfuera", Rect2(x, y, w, 132.0 * e), "AL SALIR DEL JUEGO", ["SE ESPERA", "SIGUE BAJANDO"], 1 if nov.fuera else 0,
		"La termina el gestor de descargas del teléfono" if nov.fuera else "Sigue cuando vuelvas a abrir el juego")


func _opciones(id: String, r: Rect2, titulo: String, ops: Array, cual: int, nota: String) -> void:
	_panel(r)
	_txt(titulo, r.position + Vector2(16, 28) * e, 15, GRIS, -1, fuente_b)
	var n := ops.size()
	var w := (r.size.x - 28.0 * e - (n - 1) * 6.0 * e) / n
	for i in n:
		var rb := Rect2(r.position + Vector2(14.0 * e + i * (w + 6.0 * e), 40.0 * e), Vector2(w, 50.0 * e))
		_rects["op:%s:%d" % [id, i]] = rb
		_caja(rb, AMBAR if i == cual else APAGADO, Color(1, 1, 1, 0.2), 6.0)
		_centrado(str(ops[i]), rb, 16, TINTA if i == cual else CREMA)
	if nota != "":
		_txt(nota, r.position + Vector2(16, 113) * e, 14.5, GRIS, r.size.x - 32.0 * e)


# ------------------------------------------------------------------ listas

func _pon_lista(r: Rect2, filas: Array, alto: float) -> void:
	_r_lista = r
	_filas = filas
	_alto_lista = filas.size() * (alto + 8.0) * e
	_lista.position = r.position
	_lista.size = r.size


func _dibuja_lista() -> void:
	if not pagina in ["partidas", "amigos"]:
		return
	_d = _lista
	var h := 78.0 * e
	for i in _filas.size():
		var y := i * (h + 8.0 * e) - _rueda
		if y > _r_lista.size.y or y + h < 0.0:
			continue
		var r := Rect2(0, y, _r_lista.size.x - (10.0 * e if _alto_lista > _r_lista.size.y else 0.0), h)
		match str(_filas[i][0]):
			"sala": _fila_sala(r, _filas[i][1])
			"amigo": _fila_amigo(r, _filas[i][1], true, true)
			"pide": _fila_pide(r, _filas[i][1])
	if _alto_lista > _r_lista.size.y:
		var k := _r_lista.size.y / _alto_lista
		_lista.draw_rect(Rect2(_r_lista.size.x - 4.0 * e, _rueda * k, 4.0 * e, _r_lista.size.y * k), Color(1, 1, 1, 0.25))
	_d = self


func _vacio(r: Rect2, g: String, t1: String, t2: String, t3: String) -> void:
	_caja(r, Color(0.05, 0.06, 0.08, 0.6), Color(1, 1, 1, 0.08))
	var c := r.get_center() - Vector2(0, 60.0 * e)
	_glifo(g, c, 38.0 * e, Color(1, 1, 1, 0.16))
	var y := c.y + 84.0 * e
	for q: Array in [[t1, 21.0, CREMA, fuente_b], [t2, 16.0, GRIS, fuente], [t3, 16.0, GRIS, fuente]]:
		var an := minf((q[3] as Font).get_string_size(q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, int(float(q[1]) * e)).x, r.size.x - 40.0 * e)
		_txt(q[0], Vector2(c.x - an * 0.5, y), q[1], q[2], r.size.x - 40.0 * e, q[3])
		y += 28.0 * e


func _fila_sala(r: Rect2, i: Dictionary) -> void:
	var de := str(i.get("de", "publica"))
	var col: Color = {"amigo": VERDE, "wifi": AMBAR}.get(de, Color(0.35, 0.62, 0.9))
	_caja(r, FILA, Color(col.r, col.g, col.b, 0.35))
	_d.draw_rect(Rect2(r.position + Vector2(4, 8) * e, Vector2(4.0 * e, r.size.y - 16.0 * e)), col)
	var quien := str(i.get("quien", i.get("nom", "")))
	_avatar(r.position + Vector2(40.0 * e, r.size.y * 0.5), 21.0 * e, quien if quien != "" else "?", str(i.get("cod", quien)), true)
	var n := int(i.get("n", 0))
	var mx := int(i.get("max", 6))
	var llena := n >= mx and n > 0
	var otra := de == "publica" and int(i.get("v", version)) != version
	var wb := 128.0 * e
	var x := r.position.x + 74.0 * e
	var an := r.size.x - 74.0 * e - wb - 24.0 * e
	_txt("Sala de %s" % quien if quien != "" else "Sala %s" % i["sala"], Vector2(x, r.position.y + 28.0 * e), 19, CREMA, an - 90.0 * e, fuente_b)
	var tx := {"amigo": "AMIGO", "wifi": "TU WIFI"}.get(de, "PÚBLICA") as String
	_chapita(tx, Vector2(x + an - 78.0 * e, r.position.y + 13.0 * e), col)
	_txt(estado_de(i) if i.has("est") else "Partida en tu misma wifi", Vector2(x, r.position.y + 49.0 * e), 14.5, GRIS, an)
	for k in mx if n > 0 else 0:
		_d.draw_circle(Vector2(x + (6.0 + k * 16.0) * e, r.position.y + 63.0 * e), 5.0 * e, AMBAR if k < n else Color(1, 1, 1, 0.16))
	if n > 0:
		_txt("%d/%d" % [n, mx], Vector2(x + (12.0 + mx * 16.0) * e, r.position.y + 68.0 * e), 13.5, GRIS)
	var rb := Rect2(r.end.x - wb - 10.0 * e, r.position.y + 12.0 * e, wb, r.size.y - 24.0 * e)
	if llena or otra:
		_caja(rb, APAGADO, Color(1, 1, 1, 0.12))
		_centrado("LLENA" if llena else "OTRA VERSIÓN", rb, 15, GRIS)
	else:
		_boton("entrar:" + str(i["sala"]), rb, VERDE, TINTA, "ENTRAR", "", 18)


func _fila_amigo(r: Rect2, a: Dictionary, entrar: bool, grande := false) -> void:
	_caja(r, FILA, Color(1, 1, 1, 0.10))
	var on := bool(a["on"])
	var i: Dictionary = a["info"]
	_avatar(r.position + Vector2((40.0 if grande else 32.0) * e, r.size.y * 0.5), (21.0 if grande else 18.0) * e, str(a["nom"]), str(a["cod"]), on)
	var x := r.position.x + (74.0 if grande else 60.0) * e
	var en_sala := str(i.get("sala", "")) != ""
	var sitio := int(i.get("n", 0)) < int(i.get("max", 6))
	var ac := ""
	if on and en_sala and entrar and sitio:
		ac = "entrar"
	elif on and not en_sala:
		ac = "invitar"
	var wb := (124.0 if grande else 104.0) * e
	var quita := 54.0 * e if grande else 0.0
	var an := r.end.x - x - 14.0 * e - (wb if ac != "" else 0.0) - quita
	var medio := r.get_center().y
	_txt(str(a["nom"]), Vector2(x, medio - 3.0 * e), 19 if grande else 17, CREMA if on else Color(1, 1, 1, 0.55), an, fuente_b)
	var sub := "Petición enviada: falta que acepte" if not bool(a["ok"]) else (estado_de(i) if on else "Desconectado")
	if on and en_sala:
		sub += " · %d/%d" % [int(i["n"]), int(i["max"])]
	_txt(sub, Vector2(x, medio + 17.0 * e), 14 if grande else 13, GRIS if on else Color(1, 1, 1, 0.35), an)
	var rb := Rect2(r.end.x - wb - quita - 8.0 * e, r.position.y + 8.0 * e, wb, r.size.y - 16.0 * e)
	if ac == "entrar":
		_boton("entrar:" + str(i["sala"]), rb, VERDE, TINTA, "ENTRAR", "", 16 if grande else 15, "", "", false)
	elif ac == "invitar":
		var ya := _invitados.has(a["cod"])
		_boton("invitar:" + str(a["cod"]), rb, APAGADO if ya else AZULADO, GRIS if ya else Color.WHITE, "ENVIADA" if ya else "INVITAR", "", 16 if grande else 15, "", "", false)
	if grande:
		var rq := Rect2(r.end.x - 54.0 * e, r.position.y + 12.0 * e, 46.0 * e, r.size.y - 24.0 * e)
		_apunta("quitar:" + str(a["cod"]), rq)
		var seguro := _quitar == str(a["cod"])
		_caja(rq, ROJO if seguro else Color(0, 0, 0, 0.0), Color(1, 1, 1, 0.3 if seguro else 0.08))
		_glifo("equis", rq.get_center(), 8.0 * e, Color.WHITE if seguro else Color(1, 1, 1, 0.4))


func _fila_pide(r: Rect2, p: Dictionary) -> void:
	_caja(r, Color(0.12, 0.16, 0.12, 0.96), Color(VERDE.r, VERDE.g, VERDE.b, 0.6))
	_avatar(r.position + Vector2(40.0 * e, r.size.y * 0.5), 21.0 * e, str(p["nom"]), str(p["cod"]), true)
	var x := r.position.x + 74.0 * e
	var an := r.size.x - 74.0 * e - 220.0 * e
	_txt(str(p["nom"]), Vector2(x, r.get_center().y - 3.0 * e), 19, CREMA, an, fuente_b)
	_txt("quiere ser tu amigo · " + Amigos.bonito(str(p["cod"])), Vector2(x, r.get_center().y + 17.0 * e), 14, GRIS, an)
	_boton("acepta:" + str(p["cod"]), Rect2(r.end.x - 200.0 * e, r.position.y + 11.0 * e, 132.0 * e, r.size.y - 22.0 * e), VERDE, TINTA, "ACEPTAR", "", 16, "", "", false)
	var rq := Rect2(r.end.x - 60.0 * e, r.position.y + 11.0 * e, 50.0 * e, r.size.y - 22.0 * e)
	_apunta("rechaza:" + str(p["cod"]), rq)
	_caja(rq, APAGADO, Color(1, 1, 1, 0.2))
	_glifo("equis", rq.get_center(), 8.0 * e, CREMA)


# ------------------------------------------------------------------ avisos de arriba

func _avisos(S: Vector2) -> void:
	var q: Array = []          # [título, texto, botón, id, id de cerrar]
	if not invita.is_empty() and pagina != "sala":
		q = ["%s te invita a correr" % invita["nom"], "Sala %s · toca para entrar" % invita["sala"], "ENTRAR", "entrar:" + str(invita["sala"]), "no_invita"]
	elif invitacion != "" and pagina in ["inicio", "partidas"]:
		q = ["Partida en tu wifi" if inv_texto != "" else "Te han pasado la sala %s" % invitacion, inv_texto if inv_texto != "" else "El código estaba copiado", "ENTRAR", "entrar:" + invitacion, "no_copiada"]
	elif amigo_copiado != "" and pagina in ["inicio", "amigos"]:
		q = ["Código de amigo copiado", Amigos.bonito(amigo_copiado), "AÑADIR", "anade:" + amigo_copiado, "no_amigo"]
	if not q.is_empty():
		var w := minf(560.0 * e, S.x * 0.44)
		var r := Rect2((S.x * 0.54 if pagina == "inicio" else S.x * 0.5) - w * 0.5, 16.0 * e, w, 78.0 * e)
		if pagina == "inicio":          # entre el logo y la ficha
			var izq := clampf(S.x * 0.36, 400.0 * e, 520.0 * e) + 12.0 * e
			var der := S.x - 28.0 * e - clampf(S.x * 0.27, 300.0 * e, 370.0 * e) - 12.0 * e
			r = Rect2(izq, 16.0 * e, der - izq, 78.0 * e)
		_caja(r, Color(0.07, 0.16, 0.10, 0.98), Color(VERDE.r, VERDE.g, VERDE.b, 0.6 + 0.4 * sin(_t * 5.0)), 10.0)
		var wb := 118.0 * e
		_txt(q[0], r.position + Vector2(16, 34) * e, 19, CREMA, r.size.x - wb - 76.0 * e, fuente_b)
		_txt(q[1], r.position + Vector2(16, 57) * e, 14.5, GRIS, r.size.x - wb - 76.0 * e)
		for viejo in _rects.keys():          # lo de debajo no se toca
			if (_rects[viejo] as Rect2).intersects(r):
				_rects.erase(viejo)
		_boton(q[3], Rect2(r.end.x - wb - 54.0 * e, r.position.y + 12.0 * e, wb, 54.0 * e), VERDE, TINTA, q[2], "", 17, "", "", false)
		var rq := Rect2(r.end.x - 48.0 * e, r.position.y + 12.0 * e, 40.0 * e, 54.0 * e)
		_rects[q[4]] = rq
		_glifo("equis", rq.get_center(), 8.0 * e, GRIS)
	if _toast_t > 0.0:
		var k := minf(1.0, _toast_t * 3.0)
		var tw := minf(fuente_b.get_string_size(_toast, HORIZONTAL_ALIGNMENT_LEFT, -1, int(18 * e)).x, S.x * 0.7)
		var rt := Rect2(S.x * 0.5 - tw * 0.5 - 22.0 * e, S.y - 74.0 * e * k, tw + 44.0 * e, 50.0 * e)
		_caja(rt, Color(0.03, 0.035, 0.045, 0.97 * k), Color(AMBAR.r, AMBAR.g, AMBAR.b, k), 25.0)
		_txt(_toast, Vector2(rt.position.x + 22.0 * e, rt.position.y + 32.0 * e), 18, Color(CREMA.r, CREMA.g, CREMA.b, k), tw + 2.0, fuente_b)


# ------------------------------------------------------------------ piezas de dibujo

func _apunta(id: String, r: Rect2) -> void:
	if _d == _lista:          # lo de la lista cuenta solo si se ve
		r = Rect2(r.position + _r_lista.position, r.size).intersection(_r_lista)
		if r.size.y < 12.0 * e:
			return
	_rects[id] = r


func _pon_campo(c: LineEdit, r: Rect2, tam: float) -> void:
	c.position = r.position
	c.size = r.size
	c.add_theme_font_size_override("font_size", int(tam * e))


func _boton(id: String, r: Rect2, c1: Color, letra: Color, texto: String, sub: String, tam: float, icono := "", glifo := "", flecha := true) -> void:
	_apunta(id, r)
	var pulsado := _pulsado == id
	var rr := r.grow(-2.0 * e) if pulsado else r
	_caja(rr, c1.darkened(0.15) if pulsado else c1, Color(1, 1, 1, 0.28), 8.0)
	# brillo de chapa en la mitad de arriba
	_d.draw_rect(Rect2(rr.position + Vector2(6.0, 3.0) * e, Vector2(rr.size.x - 12.0 * e, rr.size.y * 0.42)), Color(1, 1, 1, 0.055))
	if icono == "" and glifo == "" and sub == "" and (not flecha or rr.size.x < 230.0 * e):
		_centrado(texto, rr, tam, letra)
		return
	var tx := rr.position.x + 16.0 * e
	if icono != "":
		var ic := minf(rr.size.y - 10.0 * e, 70.0 * e)
		Icono.pintar(_d, icono, Color.WHITE, Rect2(tx - 6.0 * e, rr.get_center().y - ic * 0.5, ic, ic))
		tx += ic + 4.0 * e
	elif glifo != "":
		_glifo(glifo, Vector2(tx + 14.0 * e, rr.get_center().y), 13.0 * e, letra)
		tx += 42.0 * e
	flecha = flecha and rr.size.x >= 230.0 * e
	var ancho := rr.end.x - tx - (34.0 if flecha else 12.0) * e
	if sub != "":
		_txt(texto, Vector2(tx, rr.get_center().y + tam * e * 0.1), tam, letra, ancho, fuente_b)
		_txt(sub, Vector2(tx, rr.get_center().y + tam * e * 0.1 + 20.0 * e), 15, Color(letra.r, letra.g, letra.b, 0.86), ancho, fuente)
	else:
		_txt(texto, Vector2(tx, rr.get_center().y + tam * e * 0.36), tam, letra, ancho, fuente_b)
	if flecha:
		var cf := Vector2(rr.end.x - 20.0 * e, rr.get_center().y)
		_d.draw_polyline(PackedVector2Array([cf + Vector2(-5, -8) * e, cf + Vector2(4, 0) * e, cf + Vector2(-5, 8) * e]), Color(letra.r, letra.g, letra.b, 0.8), 3.0 * e, true)


func _tarjeta(id: String, r: Rect2, c1: Color, texto: String, sub: String, glifo: String, bolita: int) -> void:
	_apunta(id, r)
	var p := _pulsado == id
	var rr := r.grow(-2.0 * e) if p else r
	_caja(rr, c1.darkened(0.15) if p else c1, Color(1, 1, 1, 0.28))
	draw_rect(Rect2(rr.position + Vector2(6.0, 3.0) * e, Vector2(rr.size.x - 12.0 * e, rr.size.y * 0.42)), Color(1, 1, 1, 0.055))
	_glifo(glifo, rr.position + Vector2(rr.size.x - 34.0 * e, 32.0 * e), 17.0 * e, Color(1, 1, 1, 0.85))
	_txt(texto, rr.position + Vector2(16.0 * e, rr.size.y - 38.0 * e), 23, Color.WHITE, rr.size.x - 28.0 * e, fuente_b)
	_txt(sub, rr.position + Vector2(16.0 * e, rr.size.y - 16.0 * e), 15, Color(1, 1, 1, 0.85), rr.size.x - 28.0 * e)
	if bolita > 0:
		var c := rr.position + Vector2(24, 26) * e
		draw_circle(c, (13.0 + sin(_t * 5.0)) * e, ROJO)
		_centrado(str(bolita), Rect2(c - Vector2(13, 13) * e, Vector2(26, 26) * e), 16, Color.WHITE)


func _avatar(c: Vector2, rad: float, nom: String, semilla: String, on: bool, col := Color(0, 0, 0, 0)) -> void:
	var base := col if col.a > 0.0 else Color.from_hsv(fposmod(float(hash(semilla) % 997) / 997.0, 1.0), 0.55, 0.72)
	if not on:
		base = Color(0.3, 0.32, 0.36)
	_d.draw_circle(c, rad, base.darkened(0.35))
	_d.draw_circle(c, rad * 0.88, base)
	_centrado(nom.left(1).to_upper(), Rect2(c - Vector2(rad, rad), Vector2(rad, rad) * 2.0), rad * 1.15 / e, Color.WHITE if on else Color(1, 1, 1, 0.6))
	if col.a <= 0.0:
		_d.draw_circle(c + Vector2(rad, rad) * 0.72, rad * 0.33, Color(0.05, 0.06, 0.08))
		_d.draw_circle(c + Vector2(rad, rad) * 0.72, rad * 0.24, VERDE if on else Color(0.45, 0.48, 0.52))


func _chapita(t: String, p: Vector2, col: Color) -> void:
	var r := Rect2(p, Vector2(78, 20) * e)
	_caja(r, Color(col.r, col.g, col.b, 0.22), Color(col.r, col.g, col.b, 0.7), 5.0)
	_centrado(t, r, 11.5, col.lightened(0.35))


func _interruptor(c: Vector2, si: bool) -> void:
	var r := Rect2(c - Vector2(27, 14) * e, Vector2(54, 28) * e)
	_caja(r, VERDE if si else Color(0.25, 0.27, 0.31), Color(1, 1, 1, 0.3), 14.0)
	_d.draw_circle(c + Vector2(13.0 if si else -13.0, 0) * e, 10.5 * e, Color.WHITE)


func _glifo(g: String, c: Vector2, k: float, col: Color) -> void:
	var gr := maxf(1.5, k * 0.17)
	match g:
		"gente":
			_d.draw_circle(c + Vector2(k * 0.45, -k * 0.42), k * 0.32, col.darkened(0.25))
			_d.draw_colored_polygon(_arco(c + Vector2(k * 0.45, k * 0.72), k * 0.62), col.darkened(0.25))
			_d.draw_circle(c + Vector2(-k * 0.35, -k * 0.40), k * 0.42, col)
			_d.draw_colored_polygon(_arco(c + Vector2(-k * 0.35, k * 0.88), k * 0.78), col)
		"globo":
			_d.draw_arc(c, k, 0, TAU, 40, col, gr, true)
			var o := PackedVector2Array()
			for i in 33:
				o.append(c + Vector2(cos(i / 32.0 * TAU) * k * 0.45, sin(i / 32.0 * TAU) * k))
			_d.draw_polyline(o, col, gr * 0.8, true)
			_d.draw_line(c - Vector2(k, 0), c + Vector2(k, 0), col, gr * 0.8, true)
			for s: float in [-0.5, 0.5]:
				_d.draw_line(c + Vector2(-k * 0.86, k * s), c + Vector2(k * 0.86, k * s), col, gr * 0.7, true)
		"mandos":
			for i in 3:
				var y := (i - 1) * k * 0.68
				_d.draw_line(c + Vector2(-k, y), c + Vector2(k, y), col, gr, true)
				_d.draw_circle(c + Vector2([0.35, -0.4, 0.1][i] * k, y), k * 0.24, col)
		"camino":
			_d.draw_colored_polygon(PackedVector2Array([c + Vector2(-k * 0.95, k), c + Vector2(-k * 0.2, -k), c + Vector2(k * 0.2, -k), c + Vector2(k * 0.95, k)]), col)
			for i in 3:
				_d.draw_line(c + Vector2(0, k * (0.85 - i * 0.62)), c + Vector2(0, k * (0.5 - i * 0.58)), Color(0.25, 0.1, 0.05), gr)
		"mas":
			_d.draw_line(c - Vector2(k, 0), c + Vector2(k, 0), col, gr * 1.6)
			_d.draw_line(c - Vector2(0, k), c + Vector2(0, k), col, gr * 1.6)
		"equis":
			_d.draw_line(c - Vector2(k, k), c + Vector2(k, k), col, gr * 1.6, true)
			_d.draw_line(c - Vector2(-k, k), c + Vector2(-k, k), col, gr * 1.6, true)
		"candado":
			_d.draw_arc(c + Vector2(0, -k * 0.2), k * 0.5, PI, TAU, 16, col, gr * 1.2, true)
			_d.draw_rect(Rect2(c + Vector2(-k * 0.75, -k * 0.2), Vector2(k * 1.5, k * 1.15)), col)


## Medio círculo con la base plana (hombros)
func _arco(c: Vector2, r: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 13:
		var a := PI + PI * i / 12.0
		p.append(c + Vector2(cos(a) * r, sin(a) * r))
	return p


func _panel(r: Rect2) -> void:
	_caja(r, FONDO, Color(1, 1, 1, 0.12), 8.0)


var _sb := StyleBoxFlat.new()


func _caja(r: Rect2, bg: Color, borde: Color, radio := 8.0) -> void:
	_sb.bg_color = bg
	_sb.border_color = borde
	_sb.set_border_width_all(int(maxf(1.0, 1.5 * e)))
	_sb.set_corner_radius_all(int(radio * e))
	_sb.shadow_size = 0
	_d.draw_style_box(_sb, r)


func _franjas(r: Rect2) -> void:
	draw_rect(r, Color(0.08, 0.07, 0.05))
	var paso := 22.0 * e
	var x := -paso + fmod(_t * 20.0 * e, paso)
	while x < r.end.x:
		draw_colored_polygon(PackedVector2Array([Vector2(x, r.end.y), Vector2(x + paso * 0.5, r.position.y), Vector2(x + paso, r.position.y), Vector2(x + paso * 0.5, r.end.y)]), Color(0.95, 0.7, 0.15, 0.85))
		x += paso


func _txt(t: String, pos: Vector2, tam: float, col: Color, ancho := -1.0, f: Font = null) -> void:
	var fo := f if f else fuente
	var ts := int(tam * e)
	if ancho > 0.0:
		var minimo := int(maxf(8.0, ts * 0.72))
		while ts > minimo and fo.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, ts).x > ancho:
			ts -= 1
		if fo.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, ts).x > ancho:          # antes que hacerse ilegible, se corta
			while t.length() > 2 and fo.get_string_size(t + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, ts).x > ancho:
				t = t.left(-1)
			t += "…"
	_d.draw_string(fo, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, ts, col)


func _centrado(t: String, r: Rect2, tam: float, col: Color) -> void:
	var ts := int(tam * e)
	while ts > 8 and fuente_b.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, ts).x > r.size.x - 10.0 * e:
		ts -= 1
	var w := fuente_b.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, ts).x
	_d.draw_string(fuente_b, Vector2(r.get_center().x - w * 0.5, r.get_center().y + ts * 0.36), t, HORIZONTAL_ALIGNMENT_LEFT, -1, ts, col)


static func _miles(n: int) -> String:
	var s := str(absi(n))
	var o := ""
	while s.length() > 3:
		o = "." + s.right(3) + o
		s = s.left(-3)
	return ("-" if n < 0 else "") + s + o


# ------------------------------------------------------------------ toques

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion:
		if _arrastre >= 0.0 and absf(ev.position.y - _arrastre) > (3.0 if _movido else 12.0) * e:
			_movido = true
			_pulsado = ""
			_rueda_v = -ev.velocity.y
			_rueda -= ev.position.y - _arrastre
			_arrastre = ev.position.y
		return
	if not ev is InputEventMouseButton:
		return
	if ev.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_rueda += (60.0 if ev.button_index == MOUSE_BUTTON_WHEEL_DOWN else -60.0) * e
		return
	if ev.button_index != MOUSE_BUTTON_LEFT:
		return
	var id := ""
	for k: String in _rects:
		if (_rects[k] as Rect2).has_point(ev.position):
			id = k
	if ev.pressed:
		_movido = false
		_rueda_v = 0.0
		_arrastre = ev.position.y if _lista.visible and _r_lista.has_point(ev.position) else -1.0
		_pulsado = id
		if id != "" or _arrastre >= 0.0:
			accept_event()
		if id == "":
			for c: LineEdit in [campo, campo_amigo, campo_nombre]:
				c.release_focus()
		return
	_arrastre = -1.0
	var toca := id != "" and id == _pulsado and not _movido
	_pulsado = ""
	if toca:
		accept_event()
		Son.ui("clic", 0.6)
		_hace(id)


func _anadir() -> void:
	if campo_amigo.has_focus():
		campo_amigo.release_focus()
	var m := amigos.pedir(campo_amigo.text)
	if m == "":
		campo_amigo.text = ""
	avisar(m if m != "" else "Petición enviada: cuando acepte, os veréis los dos")


func _invita_a(c: String) -> void:
	amigos.invitar(c, Red.codigo)
	_invitados[c] = 0.0


func _hace(id: String) -> void:
	var p := id.trim_suffix("#").split(":")
	match p[0]:
		"ir": ir(p[1])
		"atras": atras()
		"nota": online_txt = ""
		"jugar": jugar.emit()
		"hist":
			if p[1] == "nueva" and Hist.hay_partida() and _confirmar_nueva <= 0.0:
				_confirmar_nueva = 3.5
			else:
				historia.emit(p[1])
		"crear": crear_sala.emit(p[1] == "1")
		"rapida": _rapida = not _rapida
		"unirse":
			campo.release_focus()
			unirse.emit(campo.text)
		"entrar":
			invita = {}
			unirse.emit(p[1])
		"publica": publicar.emit(not bool(sala.get("publica", false)))
		"empezar":
			if bool(sala.get("puede", false)):
				empezar_sala.emit()
		"mandar": compartir.emit(p[1], p[2] == "1")
		"amistad":
			hacer_amigo.emit(int(p[1]), p[2])
		"invitar":
			if _invitados.has(p[1]):
				return
			if pagina == "sala":
				_invita_a(p[1])
			else:          # aún no tengo sala: se crea y se le invita en cuanto esté abierta
				crear_sala.emit(false)
				_por_invitar = p[1]
		"anadir": _anadir()
		"anade":
			var m := amigos.pedir(p[1])
			amigo_copiado = ""
			avisar(m if m != "" else "Petición enviada")
		"acepta": amigos.aceptar(p[1])
		"rechaza": amigos.rechazar(p[1])
		"quitar":
			if _quitar == p[1]:
				amigos.quitar(p[1])
				_quitar = ""
			else:
				_quitar = p[1]
				_quitar_t = 3.0
				avisar("Toca otra vez la X para quitarlo")
		"no_invita": invita = {}
		"no_copiada":
			if inv_texto != "":
				wifi_vista.append(invitacion)
			invitacion = ""
			inv_texto = ""
		"no_amigo": amigo_copiado = ""
		"actualizar": actualizar.emit()
		"desc": descarga_op.emit(p[1])
		"op":
			var i := int(p[2])
			match p[1]:
				"graf":
					Datos.graficos_bajos = i >= 1
					Datos.compatible = i == 2
				"dwifi": descarga_op.emit("wifi%d" % i)
				"dfuera": descarga_op.emit("fuera%d" % i)
				"luz": ModeloCoche.poner_estilo(i)
				"mus": Datos.vol_musica = i
				"son": Datos.vol_sonido = i
			Datos.guardar_ajustes()
			if p[1] in ["mus", "son"]:
				Son.yo.volumen()
				Son.ui("compra", 0.6)
		"nueva":
			if _confirmar_nueva > 0.0:
				_confirmar_nueva = 0.0
				nueva_partida.emit()
				avisar("Partida nueva: a empezar de cero")
			else:
				_confirmar_nueva = 3.0
