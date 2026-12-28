extends Control
## Puente para quien aún tiene el actualizador de antes: ese solo sabe bajar un paquete de golpe, así que se le da uno
## diminuto con esta pantalla, que baja lo demás a trozos (con pausa y aguantando cortes) y abre el juego nuevo.

const Novedades := preload("res://novedades/Novedades.gd")
const FICHA := "https://github.com/Cimentacion/CarDakar/releases/download/latest/version.json"
const AMBAR := Color(1.0, 0.72, 0.25)
const CREMA := Color(1.0, 0.94, 0.84)
const GRIS := Color(0.70, 0.75, 0.82)

var nov: Node
var _h: HTTPRequest
var _t := 0.0
var _boton := Rect2()
var _f: Font
var _fb: Font
var _sin := false


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_f = ThemeDB.fallback_font
	var sb := SystemFont.new()
	sb.font_names = PackedStringArray(["Roboto Condensed", "Roboto", "Droid Sans", "DejaVu Sans", "Liberation Sans", "sans-serif"])
	sb.font_weight = 800
	_fb = sb
	nov = Novedades.new()
	add_child(nov)
	nov.caducada.connect(func(_v): _mira())
	_mira()


func _mira() -> void:
	if _h != null:
		return
	_h = HTTPRequest.new()
	_h.timeout = 15.0
	add_child(_h)
	_h.request_completed.connect(func(res: int, cod: int, _c, b: PackedByteArray):
		_h.queue_free()
		_h = null
		var d = JSON.parse_string(b.get_string_from_utf8()) if res == HTTPRequest.RESULT_SUCCESS and cod == 200 else null
		_sin = not (d is Dictionary and d.get("novedades") is Dictionary)
		if _sin:
			get_tree().create_timer(4.0).timeout.connect(_mira)
			return
		nov.busca(d["novedades"], str(Engine.get_meta("firma_apk", ""))))
	var u := OS.get_environment("PYC_NOVEDADES")
	if _h.request(u if u != "" else FICHA, ["User-Agent: PolvoYChatarra"]) != OK:
		_h.queue_free()
		_h = null
		get_tree().create_timer(4.0).timeout.connect(_mira)


func _process(dt: float) -> void:
	_t += dt
	if nov.estado == "lista":
		nov.reinicia()
		set_process(false)
	queue_redraw()


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and _boton.has_point(ev.position):
		_pulsa()


func _unhandled_key_input(ev: InputEvent) -> void:
	if ev.is_action_pressed("ui_accept"):
		_pulsa()


func _pulsa() -> void:
	match str(nov.estado):
		"bajando", "sinred", "wifi": nov.pausa(true)
		"pregunta": nov.adelante()
		"pausa", "error": nov.pausa(false)


func _megas(b: int) -> String:
	return "%d MB" % roundi(b / 1.0e6)


func _draw() -> void:
	var S := size
	var e := clampf(S.y / 720.0, 0.5, 2.0)
	draw_rect(Rect2(Vector2.ZERO, S), Color(0.035, 0.04, 0.055))
	for i in 24:
		draw_colored_polygon(PackedVector2Array([Vector2(i * 80, 0) * e, Vector2(i * 80 + 40, 0) * e, Vector2(i * 80 + 30, 10) * e, Vector2(i * 80 - 10, 10) * e]), AMBAR)
	var m := 70.0 * e
	draw_string(_fb, Vector2(m, 120 * e), "POLVO Y CHATARRA", HORIZONTAL_ALIGNMENT_LEFT, -1, int(58 * e), AMBAR)
	draw_string(_f, Vector2(m, 166 * e), "Descargas nuevas: a partir de ahora solo se baja lo que cambia, se puede", HORIZONTAL_ALIGNMENT_LEFT, S.x - m * 2, int(22 * e), CREMA)
	draw_string(_f, Vector2(m, 196 * e), "pausar y aguanta si se va la señal. Esta primera vez toca ponerse al día.", HORIZONTAL_ALIGNMENT_LEFT, S.x - m * 2, int(22 * e), CREMA)
	var es := str(nov.estado)
	var pr := clampf(float(nov.hechos) / maxf(1.0, nov.total), 0.0, 1.0)
	var tx: String = {"": "Sin conexión, reintentando…" if _sin else "Buscando la versión…", "mirando": "Mirando qué te falta (la primera vez tarda un poco)…", "pregunta": "Estás con datos móviles: son %s" % _megas(nov.total - nov.hechos),
		"bajando": "Bajando la v%d" % nov.version, "pausa": "En pausa", "sinred": "Sin señal: en cuanto vuelva, sigue sola", "wifi": "Esperando a la wifi", "montando": "Preparándola…",
		"lista": "Lista. Abriendo…", "error": nov.nota}.get(es, "")
	draw_string(_fb, Vector2(m, 330 * e), tx, HORIZONTAL_ALIGNMENT_LEFT, S.x - m * 2, int(32 * e), CREMA)
	var r := Rect2(m, 356 * e, S.x - m * 2, 34 * e)
	draw_rect(r, Color(1, 1, 1, 0.10))
	draw_rect(Rect2(r.position, Vector2(r.size.x * pr, r.size.y)), Color(0.28, 0.78, 0.38) if es in ["bajando", "montando", "lista"] else AMBAR)
	if es in ["mirando", ""]:
		draw_rect(Rect2(r.position.x + (r.size.x - 120 * e) * (0.5 + 0.5 * sin(_t * 2.0)), r.position.y, 120 * e, r.size.y), Color(1, 1, 1, 0.12))
	if nov.total > 0:
		var li := "%d %%   ·   %s de %s" % [int(pr * 100.0), _megas(nov.hechos), _megas(nov.total)]
		if es == "bajando" and nov.velocidad > 2000.0:
			li += "   ·   %.1f MB/s   ·   quedan %d min" % [nov.velocidad / 1.0e6, ceili((nov.total - nov.hechos) / nov.velocidad / 60.0)]
		draw_string(_f, Vector2(m, 424 * e), li, HORIZONTAL_ALIGNMENT_LEFT, -1, int(22 * e), GRIS)
	draw_string(_f, Vector2(m, 462 * e), "Puedes salir: el teléfono la sigue bajando. Tu partida no se toca.", HORIZONTAL_ALIGNMENT_LEFT, S.x - m * 2, int(20 * e), GRIS)
	var bt: String = {"bajando": "PAUSAR", "sinred": "PAUSAR", "wifi": "PAUSAR", "pausa": "SEGUIR", "pregunta": "BAJARLA AHORA", "error": "OTRA VEZ"}.get(es, "")
	_boton = Rect2(m, 520 * e, 420 * e, 100 * e) if bt != "" else Rect2()
	if bt != "":
		draw_rect(_boton, AMBAR)
		var w := _fb.get_string_size(bt, HORIZONTAL_ALIGNMENT_LEFT, -1, int(34 * e)).x
		draw_string(_fb, _boton.position + Vector2((_boton.size.x - w) * 0.5, 62 * e), bt, HORIZONTAL_ALIGNMENT_LEFT, -1, int(34 * e), Color(0.07, 0.055, 0.02))
