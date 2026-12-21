class_name Hud
extends Control
## HUD de un jugador dentro de su SubViewport: puesto, reloj, flecha de dirección,
## velocímetro limitado y avisos. Incluye el filtro de película (grano + viñeta).

var carrera: Carrera
var coche: CocheSim
var camara: Camera3D
var post: ColorRect
var l_puesto: Label
var l_total: Label
var l_tiempo: Label
var l_dist: Label
var l_vel: Label
var l_unid: Label
var l_max: Label
var l_aviso: Label
var l_cuenta: Label
var l_clima: Label
var barra_fondo: ColorRect
var barra: ColorRect
var flecha: Polygon2D
var flecha_viento: Polygon2D
var caja_ruedas: Panel
var l_ruedas: Label
var l_estado: Label
var rect_ruedas := Rect2()
var l_gasolina: Label
var gas_fondo: ColorRect
var gas_barra: ColorRect
var _escala := 1.0
var panel: PanelEstado
var _sv_panel: SubViewport
var _tr_panel: TextureRect
var _panel_t := 0.0
var con_tactil := false


static func ajustes(tam: int, color := Color.WHITE, borde := 6) -> LabelSettings:
	var s := LabelSettings.new()
	s.font_size = tam
	s.font_color = color
	s.outline_size = borde
	s.outline_color = Color(0.08, 0.05, 0.03, 0.9)
	return s


static func shader_post() -> Shader:
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform sampler2D pantalla : hint_screen_texture, filter_linear;
uniform float grano = 0.05;
uniform vec3 tinte = vec3(1.05, 1.0, 0.9);
uniform float horizonte = 0.4;     // altura del horizonte en pantalla (0 arriba, 1 abajo)
uniform float desenfoque = 1.0;
void fragment() {
	// desenfoque de distancia: lo que queda cerca del horizonte (lo lejano) se difumina
	float dy = UV.y - horizonte;
	float w = dy > 0.0 ? 1.0 - smoothstep(0.0, 0.1, dy) : 1.0 - smoothstep(0.0, 0.05, -dy);
	w = w * w * desenfoque;
	vec3 c = texture(pantalla, SCREEN_UV).rgb;
	if (w > 0.02) {
		vec2 px = SCREEN_PIXEL_SIZE * (1.0 + 6.0 * w);
		vec3 acc = c * 0.2;
		acc += texture(pantalla, SCREEN_UV + vec2(px.x, 0.0)).rgb * 0.1;
		acc += texture(pantalla, SCREEN_UV - vec2(px.x, 0.0)).rgb * 0.1;
		acc += texture(pantalla, SCREEN_UV + vec2(0.0, px.y)).rgb * 0.1;
		acc += texture(pantalla, SCREEN_UV - vec2(0.0, px.y)).rgb * 0.1;
		acc += texture(pantalla, SCREEN_UV + px).rgb * 0.1;
		acc += texture(pantalla, SCREEN_UV - px).rgb * 0.1;
		acc += texture(pantalla, SCREEN_UV + vec2(px.x, -px.y)).rgb * 0.1;
		acc += texture(pantalla, SCREEN_UV + vec2(-px.x, px.y)).rgb * 0.1;
		c = mix(c, acc, clamp(w * 1.6, 0.0, 1.0));
	}
	c *= tinte;
	vec2 uv = UV - 0.5;
	float vig = 1.0 - dot(uv, uv) * 0.85;
	float g = fract(sin(dot(UV * 917.0 + vec2(TIME * 37.0, TIME * 11.0), vec2(12.9898, 78.233))) * 43758.5453);
	c += (g - 0.5) * grano;
	COLOR = vec4(c * vig, 1.0);
}
"""
	return sh


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	post = ColorRect.new()
	post.set_anchors_preset(Control.PRESET_FULL_RECT)
	post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = shader_post()
	post.material = m
	add_child(post)
	# sin pasada de pantalla completa: copiar la pantalla cada fotograma es carísimo en el móvil (y el desenfoque molestaba)
	post.visible = false

	l_puesto = _label(64, Color(1, 0.86, 0.4))
	l_total = _label(26)
	l_tiempo = _label(48)
	l_dist = _label(24)
	l_vel = _label(64)
	l_unid = _label(22)
	l_max = _label(20, Color(1, 0.75, 0.55))
	l_aviso = _label(40, Color(1, 0.95, 0.8))
	l_cuenta = _label(150, Color(1, 0.85, 0.3))
	l_clima = _label(20, Color(0.95, 0.9, 0.8))
	l_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l_cuenta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l_dist.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l_tiempo.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l_vel.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l_max.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l_gasolina = _label(19, Color(0.95, 0.92, 0.8))
	caja_ruedas = Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.08, 0.06, 0.75)
	sb.border_color = Color(1, 0.8, 0.3)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	caja_ruedas.add_theme_stylebox_override("panel", sb)
	caja_ruedas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(caja_ruedas)
	l_ruedas = _label(17, Color(1, 0.95, 0.8))
	l_ruedas.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l_ruedas.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l_estado = _label(17, Color(1, 0.85, 0.6))
	l_gasolina.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	gas_fondo = ColorRect.new()
	gas_fondo.color = Color(0, 0, 0, 0.45)
	add_child(gas_fondo)
	gas_barra = ColorRect.new()
	add_child(gas_barra)
	barra_fondo = ColorRect.new()
	barra_fondo.color = Color(0, 0, 0, 0.45)
	add_child(barra_fondo)
	barra = ColorRect.new()
	barra.color = Color(1, 0.6, 0.15)
	add_child(barra)
	flecha = Polygon2D.new()
	flecha.polygon = PackedVector2Array([Vector2(0, -26), Vector2(18, 10), Vector2(6, 4), Vector2(6, 20),
		Vector2(-6, 20), Vector2(-6, 4), Vector2(-18, 10)])
	flecha.color = Color(1, 0.85, 0.2)
	add_child(flecha)
	flecha_viento = Polygon2D.new()
	flecha_viento.polygon = PackedVector2Array([Vector2(0, -12), Vector2(7, 4), Vector2(0, 0), Vector2(-7, 4)])
	flecha_viento.color = Color(0.85, 0.9, 1.0, 0.85)
	add_child(flecha_viento)


func _label(tam: int, col := Color.WHITE) -> Label:
	var l := Label.new()
	l.label_settings = ajustes(tam, col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.set_meta("tam", tam)
	add_child(l)
	return l


func mostrar_carrera(v: bool) -> void:
	for n in [l_aviso, l_cuenta, flecha]:
		n.visible = v
	# lo viejo lo sustituye el HUD de rally (roadbook, tripmaster y cuadro del coche)
	for n in [l_puesto, l_total, l_tiempo, l_dist, l_vel, l_unid, l_max, l_clima, barra_fondo, barra,
			flecha_viento, caja_ruedas, l_ruedas, l_estado, l_gasolina, gas_fondo, gas_barra]:
		n.visible = false
	if panel == null:
		# el panel de rally se pinta en su propia capa 15 veces por segundo y aquí se ve como una sola imagen
		# (antes eran ~150 llamadas de dibujo en cada fotograma)
		_sv_panel = SubViewport.new()
		_sv_panel.transparent_bg = true
		_sv_panel.disable_3d = true
		_sv_panel.gui_disable_input = true
		_sv_panel.render_target_update_mode = SubViewport.UPDATE_ONCE
		add_child(_sv_panel)
		panel = PanelEstado.new()
		_sv_panel.add_child(panel)
		_tr_panel = TextureRect.new()
		_tr_panel.texture = _sv_panel.get_texture()
		_tr_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tr_panel.stretch_mode = TextureRect.STRETCH_SCALE
		add_child(_tr_panel)
	panel.visible = v
	_tr_panel.visible = v


func _process(_dt: float) -> void:
	var s := size
	if s.x < 10.0:
		return
	var esc := clampf(s.y / 640.0, 0.58, 1.6)
	if absf(esc - _escala) > 0.01:
		_escala = esc
		for n in get_children():
			if n is Label:
				n.label_settings.font_size = int(float(n.get_meta("tam")) * esc)
				n.label_settings.outline_size = int(maxf(3.0, 6.0 * esc))
	if carrera == null or coche == null or not flecha.visible:
		return
	var m := 16.0 * esc
	l_puesto.text = "%dº" % coche.puesto
	l_puesto.position = Vector2(m, m * 0.5)
	l_total.text = "de 100"
	l_total.position = Vector2(m + 4, m * 0.5 + 72.0 * esc)
	l_clima.text = "%s · viento %d km/h" % [carrera.clima.nombre(), int(carrera.clima.fuerza * 3.6)]
	l_clima.position = Vector2(m + 4, m * 0.5 + 104.0 * esc)
	flecha_viento.position = l_clima.position + Vector2(l_clima.size.x + 18 * esc, 12 * esc)
	flecha_viento.scale = Vector2.ONE * esc

	var r := carrera.restante()
	l_tiempo.text = "%d:%02d" % [int(r) / 60, int(r) % 60]
	l_tiempo.size.x = 200 * esc
	l_tiempo.position = Vector2(s.x - 200 * esc - m, m * 0.5)
	l_tiempo.label_settings.font_color = Color(1, 0.35, 0.25) if r < 10.0 else Color.WHITE

	# flecha a la dirección de la carrera, relativa a la cámara
	var cf := -camara.global_basis.z
	cf.y = 0.0
	cf = cf.normalized()
	var t2 := carrera.terreno.ruta.direccion(coche.avance + 45.0)
	var d := Vector3(t2.x, 0, t2.y)
	var ang := atan2(cf.cross(d).y, cf.dot(d))
	flecha.rotation = -ang
	flecha.position = Vector2(s.x * 0.5, 44.0 * esc)
	flecha.scale = Vector2.ONE * esc * 1.2
	var w := carrera.clima.viento
	var w3 := Vector3(w.x, 0, w.y).normalized()
	flecha_viento.rotation = -atan2(cf.cross(w3).y, cf.dot(w3))
	l_dist.text = "%d m" % int(maxf(0.0, coche.progreso))
	l_dist.size.x = 200 * esc
	l_dist.position = Vector2(s.x * 0.5 - 100 * esc, 72.0 * esc)

	# velocímetro
	var kmh := coche.kmh()
	var top: float = coche.st["top_kmh"]
	l_vel.text = "%d" % int(round(kmh))
	l_vel.size.x = 200 * esc
	l_vel.position = Vector2(s.x - 200 * esc - m - 70 * esc, s.y - 120 * esc)
	l_unid.text = "km/h"
	l_unid.position = Vector2(s.x - m - 62 * esc, s.y - 82 * esc)
	l_max.text = "MÁX %d · MARCHA %d/%d" % [int(round(top)), coche.marcha, int(coche.st["marchas"])]
	l_max.size.x = 360 * esc
	l_max.position = Vector2(s.x - 360 * esc - m, s.y - 40 * esc)
	var bw := 240.0 * esc
	barra_fondo.position = Vector2(s.x - bw - m, s.y - 48 * esc)
	barra_fondo.size = Vector2(bw, 6 * esc)
	barra.position = barra_fondo.position
	barra.size = Vector2(bw * clampf(kmh / maxf(top, 1.0), 0.0, 1.0), 6 * esc)
	barra.color = Color(1, 0.25, 0.15) if kmh >= top - 0.5 else Color(1, 0.6, 0.15)

	# ruedas (botón arriba a la derecha), arma y motor
	var bw2 := 200.0 * esc
	rect_ruedas = Rect2(s.x - bw2 - m, m * 0.5 + 58.0 * esc, bw2, 52.0 * esc)
	caja_ruedas.position = rect_ruedas.position
	caja_ruedas.size = rect_ruedas.size
	l_ruedas.position = rect_ruedas.position
	l_ruedas.size = rect_ruedas.size
	var gastadas := int(round(clampf(coche.desgaste, 0.0, 1.0) * 100.0))
	if coche.cambiando_t > 0.0:
		l_ruedas.text = "CAMBIANDO… %.1f s" % coche.cambiando_t
	else:
		var peor := 0.0
		for k in 4:
			peor = maxf(peor, float(coche.ruedas_dano[k]))
		var estado_r := "gastadas %d %%" % gastadas
		if coche.pinchado:
			estado_r = "¡%d REVENTADA%s!" % [coche.planas(), "S" if coche.planas() > 1 else ""]
		elif peor > 0.35:
			estado_r = "una tocada %d %%" % int(round(peor * 100.0))
		l_ruedas.text = "CAMBIAR RUEDA (%d)\n%s" % [coche.repuestos, estado_r]
	var sbr: StyleBoxFlat = caja_ruedas.get_theme_stylebox("panel")
	sbr.border_color = Color(1, 0.25, 0.2) if coche.pinchado else (Color(1, 0.7, 0.2) if gastadas > 70 or coche.ruedas_dano.max() > 0.35 else Color(0.8, 0.75, 0.6, 0.6))
	var est := ""
	if coche.arma != "":
		est += "%s ×%d\n" % [Datos.arma(coche.arma).get("nombre", ""), coche.municion]
	if coche.roto_en_carrera:
		est += "MOTOR ROTO (−30 %)\n"
	elif float(coche.cfg.get("truco", 0.0)) > 0.0:
		est += "Trucado +%d %%\n" % int(round(float(coche.cfg["truco"]) * 100.0))
	l_estado.text = est
	l_estado.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l_estado.size = Vector2(300 * esc, 0)
	l_estado.position = Vector2(s.x - 300 * esc - m, rect_ruedas.end.y + 4 * esc)

	# gasolina y garrafas
	var cap: float = coche.st["deposito"]
	var tg := "GASOLINA %.1f / %d L" % [coche.combustible, int(cap)]
	if not coche.garrafas.is_empty():
		var partes: Array = []
		for l in coche.garrafas:
			partes.append("%.0f" % float(l))
		tg = "Garrafas: %s L\n" % " · ".join(partes) + tg
	else:
		tg = "Sin garrafas\n" + tg
	if coche.repostando:
		tg = "REPOSTANDO…\n" + tg
	elif not coche.motor_on:
		tg = "MOTOR APAGADO\n" + tg
	l_gasolina.text = tg
	l_gasolina.size = Vector2(360 * esc, 0)
	l_gasolina.position = Vector2(s.x - 360 * esc - m, s.y - 140 * esc - l_gasolina.get_line_count() * 24 * esc)
	gas_fondo.position = Vector2(s.x - bw - m, s.y - 128 * esc)
	gas_fondo.size = Vector2(bw, 7 * esc)
	gas_barra.position = gas_fondo.position
	var fr := coche.combustible / maxf(cap, 0.1)
	gas_barra.size = Vector2(bw * clampf(fr, 0.0, 1.0), 7 * esc)
	gas_barra.color = Color(0.95, 0.2, 0.15) if fr < 0.2 else (Color(0.4, 0.9, 1.0) if coche.repostando else Color(0.35, 0.85, 0.35))
	l_gasolina.label_settings.font_color = Color(1, 0.45, 0.35) if (not coche.motor_on or fr < 0.2) else Color(0.95, 0.92, 0.8)

	# altura del horizonte en pantalla para el desenfoque de distancia
	if camara and post and post.material:
		var fwd := -camara.global_basis.z
		fwd.y = 0.0
		if fwd.length() > 0.01:
			var lejos := camara.global_position + fwd.normalized() * 900.0
			lejos.y = camara.global_position.y - 8.0
			if not camara.is_position_behind(lejos):
				var sp := camara.unproject_position(lejos)
				(post.material as ShaderMaterial).set_shader_parameter("horizonte", clampf(sp.y / maxf(1.0, s.y), 0.0, 1.0))

	# panel de estado: abajo en el centro, entre los mandos táctiles
	if panel:
		panel.coche = coche
		panel.carrera = carrera
		panel.con_tactil = con_tactil
		panel.size = s
		panel.position = Vector2.ZERO
		var tam_sv := Vector2i(int(s.x), int(s.y))
		if _sv_panel.size != tam_sv:
			_sv_panel.size = tam_sv
		_tr_panel.position = Vector2.ZERO
		_tr_panel.size = s
		_panel_t -= get_process_delta_time()
		if _panel_t <= 0.0:
			_panel_t = 1.0 / 15.0
			panel.queue_redraw()
			_sv_panel.render_target_update_mode = SubViewport.UPDATE_ONCE
		rect_ruedas = panel.rect_ruedas

	# avisos y cuenta atrás
	l_aviso.text = coche.aviso
	l_aviso.size.x = s.x
	l_aviso.position = Vector2(0, s.y * 0.62)
	if carrera.estado == "cuenta":
		var n := int(ceil(carrera.cuenta))
		l_cuenta.text = str(n) if n > 0 else "¡YA!"
	elif carrera.estado == "corriendo" and carrera.tiempo < 1.0:
		l_cuenta.text = "¡YA!"
	elif carrera.estado == "fin":
		l_cuenta.text = "¡TIEMPO!"
	else:
		l_cuenta.text = ""
	l_cuenta.size.x = s.x
	l_cuenta.position = Vector2(0, s.y * 0.22)
