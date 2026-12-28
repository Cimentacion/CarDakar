class_name PanelEstado
extends Control
## HUD de carrera estilo rally:
## · arriba a la izquierda, el ROADBOOK de papel con los próximos giros (distancia, viñeta y nota)
## · arriba a la derecha, el TRIPMASTER LCD: metros, rumbo, puesto y tiempo
## · abajo a la derecha (en el centro si hay mandos táctiles), sin caja: el coche visto desde arriba
##   con sus 4 ruedas, la gasolina en grande con la fuga y las garrafas, la velocidad y debajo la temperatura
## · el botón de CAMBIAR RUEDA solo aparece con el gato comprado y el motor apagado

const Billete := preload("res://scripts/Billete.gd")
const AMBAR := Color(1.0, 0.69, 0.18)
const AMBAR_OFF := Color(1.0, 0.69, 0.18, 0.13)
const NARANJA := Color(1.0, 0.48, 0.18)
const ROJO := Color(1.0, 0.29, 0.18)
const TINTA := Color(0.16, 0.12, 0.08)
const TINTA_ROJA := Color(0.7, 0.15, 0.12)
const PAPEL := Color(0.94, 0.89, 0.78)
const LCD := Color(0.08, 0.067, 0.047, 0.9)

var coche: CocheSim
var carrera: Carrera
var con_tactil := false
## Botón de cambiar rueda (vacío si no se puede); Hud lo pasa a Main para los toques
var rect_ruedas := Rect2()

var _mono: Font
var _maquina: Font
var _t := 0.0
var e := 1.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var base := ThemeDB.fallback_font
	var sf := SystemFont.new()
	sf.font_names = PackedStringArray(["Share Tech Mono", "JetBrains Mono", "Roboto Mono", "Droid Sans Mono", "DejaVu Sans Mono", "Liberation Mono", "Consolas", "monospace"])
	sf.fallbacks = [base]
	_mono = sf
	var sm := SystemFont.new()
	sm.font_names = PackedStringArray(["Special Elite", "Courier Prime", "Courier New", "Courier", "Nimbus Mono PS", "Liberation Mono", "Cutive Mono", "monospace"])
	sm.font_weight = 600
	sm.fallbacks = [base]
	_maquina = sm


func _process(dt: float) -> void:
	_t += dt   # se redibuja desde el HUD, 15 veces por segundo


# ------------------------------------------------------------------ utilidades

func _fs(t: float) -> int:
	return maxi(7, int(round(t * e)))


func _num(v: float, dec := 1) -> String:
	return (("%." + str(dec) + "f") % v).replace(".", ",")


func _ancho(f: Font, t: String, tam: float) -> float:
	return f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, _fs(tam)).x


## Texto LCD: brillo alrededor y sombra para que se lea sobre la arena sin caja
func _lcd(t: String, pos: Vector2, tam: float, col: Color, ancho := -1.0, alin := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var fs := _fs(tam)
	draw_string_outline(_mono, pos + Vector2(0, 2.0 * e), t, alin, ancho, fs, maxi(3, int(6.0 * e)), Color(0, 0, 0, 0.45))
	draw_string_outline(_mono, pos, t, alin, ancho, fs, maxi(2, int(5.0 * e)), Color(col.r, col.g, col.b, 0.22))
	draw_string_outline(_mono, pos, t, alin, ancho, fs, maxi(1, int(1.5 * e)), Color(0, 0, 0, 0.6))
	draw_string(_mono, pos, t, alin, ancho, fs, col)


func _tinta(t: String, pos: Vector2, tam: float, col := TINTA, ancho := -1.0, alin := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(_maquina, pos, t, alin, ancho, _fs(tam), col)


func _parpadeo(c: Color) -> Color:
	return c if fmod(_t, 0.5) < 0.3 else c.darkened(0.6)


func _segmento(r: Rect2, encendido: bool, col: Color) -> void:
	if encendido:
		draw_rect(r.grow(1.5 * e), Color(col.r, col.g, col.b, 0.25))
		draw_rect(r, col)
	else:
		draw_rect(r, AMBAR_OFF)


func _sombra_suave(centro: Vector2, radio: Vector2, alfa: float) -> void:
	var c0 := Color(0, 0, 0, alfa)
	var c1 := Color(0, 0, 0, 0)
	for k in 32:
		var a0 := TAU * k / 32.0
		var a1 := TAU * (k + 1) / 32.0
		draw_polygon(PackedVector2Array([centro, centro + Vector2(cos(a0) * radio.x, sin(a0) * radio.y), centro + Vector2(cos(a1) * radio.x, sin(a1) * radio.y)]),
			PackedColorArray([c0, c1, c1]))


# ------------------------------------------------------------------ dibujo

func _draw() -> void:
	if coche == null or carrera == null:
		return
	var s := size
	e = clampf(minf(s.y / 720.0, s.x / 1280.0), 0.42, 1.6)
	_roadbook(Vector2(24.0 * e, 20.0 * e))
	_tripmaster(Vector2(s.x - 24.0 * e, 20.0 * e))
	var abajo := Vector2(s.x - 16.0 * e, s.y - 10.0 * e)
	if con_tactil:
		abajo = Vector2(s.x * 0.47 + 140.0 * e, s.y - 10.0 * e)
	# el cuadro del coche va algo más grande que el resto
	var e0 := e
	e *= 1.2
	if coche.trio == null or not coche.trio.dentro or coche.trio.corte_t > 0.0:          # desde dentro ya están los relojes de la cabina
		_cuadro(abajo)
	e = e0


## Hoja de roadbook con los 3 próximos giros
func _roadbook(o: Vector2) -> void:
	if carrera.terreno.tumba != null:
		carrera.terreno.tumba.pinta(self, coche, o, e, _mono)
		Billete.pinta(self, ThemeDB.fallback_font, o + Vector2(284.0 * e, 2.0 * e), e, coche)
		return
	var w := 270.0 * e
	var fila := 62.0 * e
	var curvas: Array = carrera.terreno.ruta.curvas
	var prox: Array = []
	for c in curvas:
		if float(c["avance"]) > coche.avance - 5.0:
			prox.append(c)
			if prox.size() >= 3:
				break
	var n := maxi(1, prox.size())
	var r := Rect2(o, Vector2(w, fila * n))
	draw_set_transform(o + r.size * 0.5, deg_to_rad(-0.6), Vector2.ONE)
	var rl := Rect2(-r.size * 0.5, r.size)
	draw_rect(Rect2(rl.position + Vector2(4, 6) * e, rl.size), Color(0, 0, 0, 0.28))
	draw_rect(rl, PAPEL)
	for k in range(1, n):
		draw_line(Vector2(rl.position.x, rl.position.y + fila * k), Vector2(rl.end.x, rl.position.y + fila * k), Color(0.55, 0.48, 0.36, 0.7), maxf(1.0, e))
	if prox.is_empty():
		_tinta("RECTO HASTA META", rl.position + Vector2(12.0 * e, fila * 0.58), 15)
	for k in prox.size():
		var c: Dictionary = prox[k]
		var y := rl.position.y + fila * k
		var dist := maxf(0.0, float(c["avance"]) - coche.avance)
		if dist < 70.0:
			draw_rect(Rect2(rl.position.x, y, w, fila), Color(1.0, 0.55, 0.2, 0.18 + 0.12 * sin(_t * 8.0)))
		_tinta("%d m" % int(round(dist / 10.0) * 10.0), Vector2(rl.position.x + 10.0 * e, y + 20.0 * e), 14)
		# viñeta (tulipa): punto, tramo recto y salida girada
		var signo := float(c["signo"])
		var grados := float(c.get("grados", 45.0))
		var base := Vector2(rl.position.x + w * 0.38, y + fila - 8.0 * e)
		var cruce := base + Vector2(0, -fila * 0.45)
		var ang := deg_to_rad(clampf(grados * 1.3, 25.0, 110.0)) * signo
		var dir := Vector2(sin(ang), -cos(ang))
		var fin := cruce + dir * fila * 0.38
		var g := maxf(2.0, 4.0 * e)
		draw_circle(base, 4.5 * e, TINTA)
		draw_line(base, cruce, TINTA, g)
		draw_line(cruce, fin, TINTA, g)
		var lado := Vector2(-dir.y, dir.x)
		draw_colored_polygon(PackedVector2Array([fin + dir * 9.0 * e, fin + lado * 6.0 * e, fin - lado * 6.0 * e]), TINTA)
		# pista que sigue recto (la que no hay que coger)
		var p := cruce
		for q in 3:
			draw_line(p, p + Vector2(0, -5.0 * e), Color(TINTA.r, TINTA.g, TINTA.b, 0.6), maxf(1.0, 1.5 * e))
			p += Vector2(0, -9.0 * e)
		var nota := "DCHA." if signo > 0.0 else "IZDA."
		var col := TINTA
		var extra := "abierta"
		if grados > 60.0:
			extra = "CERRADA !!"
			col = TINTA_ROJA
		elif grados > 40.0:
			extra = "media !"
		_tinta(nota, Vector2(rl.position.x + w * 0.6, y + 24.0 * e), 15, col)
		_tinta(extra, Vector2(rl.position.x + w * 0.6, y + 44.0 * e), 13, col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	Billete.pinta(self, ThemeDB.fallback_font, o + Vector2(w + 14.0 * e, 2.0 * e), e, coche)


## Tripmaster: metros, rumbo, puesto y tiempo (anclado por su esquina de arriba a la derecha)
func _tripmaster(esq: Vector2) -> void:
	var w := 250.0 * e
	var h := 124.0 * e
	var r := Rect2(esq.x - w, esq.y, w, h)
	draw_rect(Rect2(r.position + Vector2(0, 5) * e, r.size), Color(0, 0, 0, 0.3))
	var sb := StyleBoxFlat.new()
	sb.bg_color = LCD
	sb.border_color = Color(0.23, 0.2, 0.15)
	sb.set_border_width_all(maxi(1, int(2.0 * e)))
	sb.set_corner_radius_all(int(6.0 * e))
	draw_style_box(sb, r)
	var x := r.position.x + 14.0 * e
	_lcd("TRIP", Vector2(x, r.position.y + 18.0 * e), 11, AMBAR)
	var m := "%04d" % int(clampf(coche.progreso, 0.0, 9999.0))
	_lcd(m, Vector2(x, r.position.y + 62.0 * e), 46, AMBAR)
	_lcd("m", Vector2(x + _ancho(_mono, m, 46) + 2.0 * e, r.position.y + 62.0 * e), 15, AMBAR)
	var cap := int(round(fposmod(rad_to_deg(coche.yaw), 360.0)))
	_lcd("CAP", Vector2(r.position.x, r.position.y + 18.0 * e), 11, AMBAR, w - 14.0 * e, HORIZONTAL_ALIGNMENT_RIGHT)
	_lcd("%03d°" % cap, Vector2(r.position.x, r.position.y + 44.0 * e), 22, AMBAR, w - 14.0 * e, HORIZONTAL_ALIGNMENT_RIGHT)
	draw_line(Vector2(x, r.position.y + 76.0 * e), Vector2(r.end.x - 14.0 * e, r.position.y + 76.0 * e), Color(0.23, 0.2, 0.15), maxf(1.0, e))
	var yb := r.position.y + 112.0 * e
	_lcd("P", Vector2(x, yb), 12, AMBAR)
	var pu := str(coche.puesto)
	_lcd(pu, Vector2(x + 14.0 * e, yb), 32, AMBAR)
	_lcd("/%d" % carrera.n_coches if carrera.terreno.tumba != null and (carrera.terreno.tumba.es_marea or carrera.terreno.tumba.es_recta or carrera.terreno.tumba.es_autopista or carrera.terreno.tumba.es_dakar) else "/100", Vector2(x + 16.0 * e + _ancho(_mono, pu, 32), yb), 14, AMBAR)
	var rest := carrera.restante()
	if carrera.terreno.tumba != null and not carrera.terreno.tumba.es_momia and carrera.terreno.tumba.fin < 0.0:          # aquí no manda el reloj: enseña lo que llevas
		rest = carrera.tiempo
	var tt := "%d:%02d" % [int(rest) / 60, int(rest) % 60]
	var ct := _parpadeo(ROJO) if rest < 10.0 and carrera.restante() < 10.0 else AMBAR
	_lcd(tt, Vector2(r.position.x, yb), 32, ct, w - 14.0 * e, HORIZONTAL_ALIGNMENT_RIGHT)
	_lcd("T", Vector2(r.position.x, yb), 12, AMBAR, w - 20.0 * e - _ancho(_mono, tt, 32), HORIZONTAL_ALIGNMENT_RIGHT)
	# clima y viento, pequeño, debajo
	var cl := "%s · %s · VIENTO %d" % [str(carrera.terreno.mapa.get("nombre", "")).to_upper(), carrera.clima.nombre().to_upper(), int(carrera.clima.fuerza * 3.6)]
	if con_tactil:          # en el móvil, una línea corta en su chapa (lo de las armas ya va en su botón)
		cl = "%s · VIENTO %d" % [carrera.clima.nombre().to_upper(), int(carrera.clima.fuerza * 3.6)]
	var wc := minf(w, _ancho(_mono, cl, 13) + 16.0 * e)
	draw_rect(Rect2(r.end.x - wc, r.end.y + 5.0 * e, wc, 19.0 * e), Color(0.05, 0.042, 0.03, 0.72))
	draw_string(_mono, Vector2(r.end.x - wc + 8.0 * e, r.end.y + 19.0 * e), cl, HORIZONTAL_ALIGNMENT_LEFT, wc - 12.0 * e, _fs(13), AMBAR)
	if coche.arma != "" and not con_tactil:
		_lcd("%s ×%d" % [str(Datos.arma(coche.arma).get("nombre", "")).to_upper(), coche.municion], Vector2(r.position.x, r.end.y + 42.0 * e), 13, AMBAR, w, HORIZONTAL_ALIGNMENT_RIGHT)


## Cochecito visto desde arriba con sus 4 ruedas, el motor (color de temperatura), el depósito
## y debajo los grados del motor. o = esquina de arriba a la izquierda.
func _cochecito(o: Vector2) -> void:
	var cw := 22.0 * e
	var ch := 66.0 * e
	var rw := 7.0 * e
	var rh := 15.0 * e
	var cx := o.x + rw + 3.0 * e
	var cy := o.y
	_sombra_suave(Vector2(cx + cw * 0.5, cy + ch * 0.6), Vector2(48.0 * e, 70.0 * e), 0.4)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.06, 0.04, 0.45)
	sb.border_color = AMBAR
	sb.set_border_width_all(maxi(1, int(1.5 * e)))
	sb.set_corner_radius_all(int(6.0 * e))
	draw_style_box(sb, Rect2(cx, cy, cw, ch))
	var col_m := AMBAR if coche.temp < 0.85 else (NARANJA if coche.temp < 1.0 else _parpadeo(ROJO))
	if coche.roto_en_carrera:
		col_m = ROJO
	draw_rect(Rect2(cx + 4.0 * e, cy + 5.0 * e, cw - 8.0 * e, 11.0 * e), col_m)
	draw_line(Vector2(cx + 3.0 * e, cy + 22.0 * e), Vector2(cx + cw - 3.0 * e, cy + 22.0 * e), AMBAR, maxf(1.0, 1.5 * e))
	var cap := maxf(0.1, float(coche.st["deposito"]))
	var fr := clampf(coche.combustible / cap, 0.0, 1.0)
	var dr := Rect2(cx + 4.0 * e, cy + 40.0 * e, cw - 8.0 * e, 20.0 * e)
	draw_rect(dr, AMBAR, false, maxf(1.0, e))
	draw_rect(Rect2(dr.position.x, dr.end.y - dr.size.y * fr, dr.size.x, dr.size.y * fr), ROJO if fr < 0.2 else AMBAR)
	var pos := [Vector2(cx - rw - 2.0 * e, cy + 6.0 * e), Vector2(cx + cw + 2.0 * e, cy + 6.0 * e),
		Vector2(cx - rw - 2.0 * e, cy + 44.0 * e), Vector2(cx + cw + 2.0 * e, cy + 44.0 * e)]
	for k in 4 if not coche.sin_gomas else 0:
		var x := coche.estado_rueda(k)
		var rr := Rect2(pos[k], Vector2(rw, rh))
		var g := maxf(1.0, 1.5 * e)
		if x >= 1.0:
			var cr := _parpadeo(ROJO)
			draw_rect(rr, cr, false, g)
			draw_line(rr.position, rr.end, cr, g)
			draw_line(Vector2(rr.end.x, rr.position.y), Vector2(rr.position.x, rr.end.y), cr, g)
		else:
			var cr2 := AMBAR if x < 0.6 else NARANJA
			draw_rect(rr, cr2, false, g)
			var queda := clampf(1.0 - x, 0.1, 1.0)
			draw_rect(Rect2(rr.position.x, rr.end.y - rr.size.y * queda, rr.size.x, rr.size.y * queda), cr2)
	# grados del motor: ámbar normal, naranja caliente, rojo parpadeando = se sobrecalienta



## Cuadro del coche, sin caja y pegado a la esquina (anclado por su esquina de abajo a la derecha):
## arriba el coche con sus ruedas y la gasolina (litros del depósito en grande + litros en garrafas),
## los grados del motor bajo el cochecito y abajo la velocidad
func _cuadro(esq: Vector2) -> void:
	var W := 200.0 * e
	var x0 := esq.x - W
	var y_vel := esq.y - 8.0 * e                 # línea base de la velocidad
	var alto_vel := 70.0 * e
	var y_top := y_vel - alto_vel - 80.0 * e     # arriba del bloque de gasolina
	if con_tactil:          # caja oscura: sobre la arena clara las letras se perdían
		var sbc := StyleBoxFlat.new()
		sbc.bg_color = Color(0.05, 0.042, 0.03, 0.62)
		sbc.set_corner_radius_all(int(9.0 * e))
		draw_style_box(sbc, Rect2(x0 - 62.0 * e, y_top - 6.0 * e, W + 72.0 * e, esq.y - y_top + 8.0 * e))
	else:
		_sombra_suave(Vector2(esq.x - W * 0.45, (y_top + esq.y) * 0.5), Vector2(W * 0.95, (esq.y - y_top) * 0.85), 0.45)


	# --- gasolina: litros del depósito en grande, barra fina y litros en garrafas
	var gx := x0
	var cap := maxf(0.1, float(coche.st["deposito"]))
	var fr := clampf(coche.combustible / cap, 0.0, 1.0)
	var c_gas := ROJO if fr < 0.2 else AMBAR
	var gw := esq.x - gx
	var energia := str(coche.st.get("energia", "gasolina"))
	_lcd({"carbon": "CARBÓN", "vapor": "PRESIÓN", "electrico": "BATERÍA", "animal": "VIDA", "vino": "VINO", "cera": "CERA"}.get(energia, "GAS"), Vector2(gx, y_top + 12.0 * e), 11, AMBAR)
	if int(coche.st.get("nitro_cargas", 0)) > 0 and not con_tactil:
		var tn := "NITRO ×%d" % coche.nitro_cargas if coche.nitro_t <= 0.0 else "NITRO %.1f s" % coche.nitro_t
		_lcd(tn, Vector2(gx + 110.0 * e, y_top + 12.0 * e), 11, Color(0.4, 0.75, 1.0) if (coche.nitro_cargas > 0 or coche.nitro_t > 0.0) else Color(0.4, 0.5, 0.6, 0.5))
	if coche.repostando:
		_lcd("REPOSTANDO", Vector2(gx, y_top + 12.0 * e), 11, Color(0.45, 0.85, 1.0), gw, HORIZONTAL_ALIGNMENT_RIGHT)
	elif not coche.motor_on:
		_lcd("MOTOR OFF" if energia != "animal" else ("DESCANSANDO" if coche.desmayo_t > 0.0 else "PARADOS"), Vector2(gx, y_top + 12.0 * e), 11, AMBAR, gw, HORIZONTAL_ALIGNMENT_RIGHT)
	var litros := _num(coche.combustible)
	if energia == "vapor":
		# combustible infinito: se enseña la presión de la caldera
		fr = clampf((coche.temp - 0.3) / 0.92, 0.0, 1.0)
		c_gas = ROJO if (fr > 0.85 or coche.vapor_t > 0.0) else Color(0.85, 0.92, 1.0)
		litros = "∞" if coche.vapor_t <= 0.0 else "PURGA"
	_lcd(litros, Vector2(gx, y_top + 44.0 * e), 32, c_gas)
	if energia != "vapor":
		_lcd({"carbon": "/ %d kg", "electrico": "/ %d kWh", "animal": "/ %d", "cera": "/ %d kg"}.get(energia, "/ %d L") % int(cap), Vector2(gx + _ancho(_mono, litros, 32) + 6.0 * e, y_top + 44.0 * e), 14, AMBAR)
	var nseg := 12
	var sw := gw / nseg
	for k in nseg:
		_segmento(Rect2(gx + k * sw, y_top + 51.0 * e, sw - 2.0 * e, 7.0 * e), float(k) < fr * nseg - 0.01, c_gas)
	var en_garrafas := 0.0
	for l in coche.garrafas:
		en_garrafas += float(l)
	if energia == "vapor":
		_lcd("CALDERA · SIN COMBUSTIBLE", Vector2(gx, y_top + 74.0 * e), 12, Color(AMBAR.r, AMBAR.g, AMBAR.b, 0.6))
	elif en_garrafas > 0.05:
		_lcd({"carbon": "+ %s kg EN SACOS", "electrico": "+ %s kWh EN BATERÍAS", "animal": "+ %s kg DE ZANAHORIAS", "vino": "+ %s L EN ÁNFORAS", "cera": "+ %s kg EN CIRIOS"}.get(energia, "+ %s L EN GARRAFAS") % _num(en_garrafas), Vector2(gx, y_top + 74.0 * e), 12, AMBAR)
	elif not con_tactil:
		_lcd({"carbon": "SIN SACOS", "electrico": "SIN BATERÍAS EXTRA", "animal": "SIN ZANAHORIAS", "vino": "SIN ÁNFORAS", "cera": "SIN CIRIOS"}.get(energia, "SIN GARRAFAS"), Vector2(gx, y_top + 74.0 * e), 12, Color(AMBAR.r, AMBAR.g, AMBAR.b, 0.5))

	# --- botón de cambiar rueda: solo con gato y motor apagado
	rect_ruedas = Rect2()
	var gato := int(coche.cfg.get("niv", {}).get("gato", 0)) > 0
	var tocada := coche.pinchado or float((coche.ruedas_dano as Array).max()) > 0.35 or coche.desgaste > 0.7
	if coche.cambiando_t > 0.0:
		_lcd("CAMBIANDO RUEDA %s s" % _num(coche.cambiando_t), Vector2(x0 - 60.0 * e, y_top - 14.0 * e), 13, AMBAR, W, HORIZONTAL_ALIGNMENT_RIGHT)
	elif gato and not coche.motor_on and tocada:
		rect_ruedas = Rect2(esq.x - 54.0 * e - 190.0 * e, y_top - 42.0 * e, 190.0 * e, 32.0 * e)
		var sb2 := StyleBoxFlat.new()
		sb2.bg_color = LCD
		sb2.border_color = AMBAR
		sb2.set_border_width_all(maxi(1, int(2.0 * e)))
		sb2.set_corner_radius_all(int(5.0 * e))
		draw_style_box(sb2, rect_ruedas)
		_lcd("CAMBIAR RUEDA (%d)" % coche.repuestos, Vector2(rect_ruedas.position.x, rect_ruedas.position.y + 22.0 * e), 13, AMBAR, rect_ruedas.size.x, HORIZONTAL_ALIGNMENT_CENTER)

	# --- velocidad, pegada a la derecha
	var kmh := coche.kmh()
	var top: float = coche.st["top_kmh"]
	var vtxt := "%03d" % int(round(kmh))
	var col_v := ROJO if kmh >= top - 0.5 else AMBAR
	var w_marcha := 48.0 * e
	var tv := 78 if vtxt.length() < 4 else 58
	_lcd(vtxt, Vector2(esq.x - w_marcha - 6.0 * e - _ancho(_mono, vtxt, tv), y_vel), tv, col_v)
	_lcd("KM/H", Vector2(esq.x - w_marcha, y_vel - 40.0 * e), 12, AMBAR)
	_lcd("%d/%d" % [coche.marcha, int(coche.st["marchas"])], Vector2(esq.x - w_marcha, y_vel - 6.0 * e), 22, AMBAR)
	# grados del motor, pequeño encima de las marchas (ámbar normal, naranja caliente, rojo parpadeando)
	var ctmp := AMBAR if coche.temp < 0.85 else (NARANJA if coche.temp < 1.0 else _parpadeo(ROJO))
	_lcd("%d°" % int(round(coche.grados())), Vector2(esq.x - w_marcha, y_vel - 58.0 * e), 14, ctmp)
	# el coche con sus ruedas, a la izquierda de la velocidad
	_cochecito(Vector2(esq.x - w_marcha - 6.0 * e - _ancho(_mono, "000", 78) - 54.0 * e, y_vel - 80.0 * e))
