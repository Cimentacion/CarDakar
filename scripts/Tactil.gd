extends CanvasLayer
## Controles táctiles en pantalla. Modos: "oculto", "unirse" (cualquier toque = aceptar),
## "menu" (▲ ▼ ✓) y "carrera" (◀ ▶ freno gas).
## Los botones se dibujan redondos y pequeños, pero la zona que se puede tocar es más grande que el dibujo.

var modo := "oculto":
	set(v):
		modo = v
		if lienzo:
			lienzo.queue_redraw()
var toques := {}
var lienzo: Control
var _toque_nuevo := false
var botones := {}          # nombre → Rect2 (zona táctil, invisible)
var circulos := {}         # nombre → [centro: Vector2, radio: float] (lo que se dibuja)
var con_arma := false
var con_nitro := false
var con_gancho := false
var con_para := false
var con_cacharro := false
var coche_arma = null      # el coche del que se enseña la munición en el botón

const COLORES := {
	"gas": Color(0.35, 0.9, 0.45), "freno": Color(1.0, 0.35, 0.3), "izq": Color(0.95, 0.95, 0.95),
	"der": Color(0.95, 0.95, 0.95), "motor": Color(1.0, 0.8, 0.3), "repostar": Color(1.0, 0.6, 0.2),
	"arma": Color(1.0, 0.3, 0.25), "arriba": Color(0.95, 0.95, 0.95), "abajo": Color(0.95, 0.95, 0.95),
	"aceptar": Color(0.35, 0.9, 0.45), "nitro": Color(0.3, 0.65, 1.0), "gancho": Color(0.95, 0.75, 0.2), "cacharro": Color(0.2, 0.9, 0.85), "para": Color(1.0, 0.45, 0.35)}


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


## Pone un botón redondo de radio `r` centrado en `c`; la zona táctil es `zona` (o un cuadrado algo mayor)
func _boton(nombre: String, c: Vector2, r: float, zona := Rect2()) -> void:
	circulos[nombre] = [c, r]
	if zona.size == Vector2.ZERO:
		var z := r * 1.45
		zona = Rect2(c - Vector2(z, z), Vector2(z, z) * 2.0)
	botones[nombre] = zona


func _calcular_botones() -> void:
	var s := lienzo.size
	var w := s.x
	var h := s.y
	botones.clear()
	circulos.clear()
	var u := minf(h, w * 0.6)        # unidad: así no crecen sin fin en pantallas anchas
	if modo == "carrera":
		var abajo := h - u * 0.12
		# dirección: dos flechas abajo a la izquierda (zonas táctiles hasta media pantalla de alto)
		_boton("izq", Vector2(w * 0.06, abajo), u * 0.07, Rect2(0, h * 0.55, w * 0.12, h * 0.45))
		_boton("der", Vector2(w * 0.17, abajo), u * 0.07, Rect2(w * 0.12, h * 0.55, w * 0.12, h * 0.45))
		# pedales abajo a la derecha
		_boton("gas", Vector2(w - u * 0.12, abajo - u * 0.03), u * 0.088, Rect2(w * 0.86, h * 0.5, w * 0.14, h * 0.5))
		_boton("freno", Vector2(w - u * 0.32, abajo + u * 0.01), u * 0.066, Rect2(w * 0.73, h * 0.62, w * 0.13, h * 0.38))
		# pequeños: motor encima del freno, garrafa encima de la dirección
		_boton("motor", Vector2(w - u * 0.32, abajo - u * 0.17), u * 0.042)
		_boton("repostar", Vector2(w * 0.115, abajo - u * 0.17), u * 0.042)
		if con_arma:
			# encima del gas, a mano del pulgar derecho y lejos del velocímetro
			_boton("arma", Vector2(w - u * 0.12, abajo - u * 0.25), u * 0.058)
		if con_gancho:
			# encima del freno, junto al motor
			_boton("gancho", Vector2(w - u * 0.44, abajo - u * 0.25), u * 0.05)
		if con_para:
			# pegado al freno, que es cuando hace falta
			_boton("para", Vector2(w - u * 0.45, abajo - u * 0.07), u * 0.052)
		if con_nitro:
			# a la izquierda del arma, también al alcance del pulgar derecho
			_boton("nitro", Vector2(w - u * (0.28 if con_arma else 0.12), abajo - u * 0.25), u * 0.058)
		if con_cacharro:
			# el cacharro de casa: el primer hueco libre encima de los pedales, bien grande (hay que machacarlo)
			var hueco := Vector2(0.13, 0.27)
			if con_arma and con_nitro:
				hueco = Vector2(0.2, 0.41)
			elif con_arma or con_nitro:
				hueco = Vector2(0.3, 0.27)
			_boton("cacharro", Vector2(w - u * hueco.x, abajo - u * hueco.y), u * 0.07)
	elif modo == "menu":
		_boton("arriba", Vector2(w - u * 0.12, h * 0.32), u * 0.08)
		_boton("abajo", Vector2(w - u * 0.12, h * 0.54), u * 0.08)
		_boton("aceptar", Vector2(w - u * 0.12, h * 0.8), u * 0.1)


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
						"nitro": t["nitro"] = true
						"gancho": t["gancho"] = true
						"cacharro": t["cacharro"] = true
						"para": t["para"] = true
	t["giro"] = clampf(t["giro"], -1.0, 1.0)
	Entrada.tactil = t
	_toque_nuevo = false
	if modo != "oculto" and modo != "unirse":
		lienzo.queue_redraw()


func _pulsado(nombre: String) -> bool:
	for p in toques.values():
		if botones[nombre].has_point(p):
			return true
	return false


func _dibujar() -> void:
	if modo == "oculto" or modo == "unirse":
		return
	var fuente := ThemeDB.fallback_font
	for nombre in circulos.keys():
		var c: Vector2 = circulos[nombre][0]
		var r: float = circulos[nombre][1]
		var col: Color = COLORES.get(nombre, Color.WHITE)
		var on := _pulsado(nombre)
		var vacio: bool = nombre == "arma" and coche_arma != null and int(coche_arma.municion) <= 0
		var a := 0.35 if vacio else 1.0
		# sombra, disco oscuro translúcido y aro de color
		lienzo.draw_circle(c + Vector2(0, r * 0.06), r, Color(0, 0, 0, 0.18 * a))
		lienzo.draw_circle(c, r, Color(col.r * 0.25, col.g * 0.25, col.b * 0.25, (0.55 if on else 0.32) * a))
		if on:
			lienzo.draw_circle(c, r * 0.92, Color(col.r, col.g, col.b, 0.3))
		lienzo.draw_arc(c, r, 0, TAU, 48, Color(col.r, col.g, col.b, (0.95 if on else 0.6) * a), maxf(2.0, r * 0.07), true)
		var blanco := Color(1, 1, 1, (0.95 if on else 0.8) * a)
		var k := r * 0.42
		match nombre:
			"izq", "der", "arriba", "abajo":
				var dir: Vector2 = {"izq": Vector2.LEFT, "der": Vector2.RIGHT, "arriba": Vector2.UP, "abajo": Vector2.DOWN}[nombre]
				var perp := Vector2(-dir.y, dir.x)
				lienzo.draw_colored_polygon(PackedVector2Array([c + dir * k * 1.1, c - dir * k * 0.6 + perp * k, c - dir * k * 0.6 - perp * k]), blanco)
			"gas":
				# dos chevrones hacia arriba
				for j in 2:
					var y := c.y - k * 0.15 + j * k * 0.75
					lienzo.draw_polyline(PackedVector2Array([Vector2(c.x - k * 0.8, y + k * 0.4), Vector2(c.x, y - k * 0.4), Vector2(c.x + k * 0.8, y + k * 0.4)]),
						blanco, maxf(2.0, r * 0.11), true)
				_texto(fuente, "GAS", c + Vector2(0, -r * 0.55), r * 0.26, blanco)
			"freno":
				lienzo.draw_rect(Rect2(c.x - k * 0.75, c.y - k * 0.7, k * 0.5, k * 1.4), blanco)
				lienzo.draw_rect(Rect2(c.x + k * 0.25, c.y - k * 0.7, k * 0.5, k * 1.4), blanco)
			"aceptar":
				lienzo.draw_polyline(PackedVector2Array([c + Vector2(-k, 0), c + Vector2(-k * 0.25, k * 0.75), c + Vector2(k, -k * 0.7)]),
					blanco, maxf(2.0, r * 0.12), true)
			"motor":
				# símbolo de encendido
				lienzo.draw_arc(c, k, deg_to_rad(-60), deg_to_rad(240), 24, blanco, maxf(2.0, r * 0.12), true)
				lienzo.draw_line(c + Vector2(0, -k * 1.2), c + Vector2(0, -k * 0.1), blanco, maxf(2.0, r * 0.12), true)
			"repostar":
				# garrafa: cuerpo con asa
				lienzo.draw_rect(Rect2(c.x - k * 0.65, c.y - k * 0.6, k * 1.3, k * 1.5), blanco)
				lienzo.draw_rect(Rect2(c.x - k * 0.3, c.y - k * 1.05, k * 0.6, k * 0.35), blanco, false, maxf(1.5, r * 0.08))
			"gancho":
				# gancho: anzuelo con su eslabón
				lienzo.draw_arc(c + Vector2(0, k * 0.2), k * 0.55, deg_to_rad(0), deg_to_rad(200), 16, blanco, maxf(2.0, r * 0.11), true)
				lienzo.draw_line(c + Vector2(k * 0.55, k * 0.2), c + Vector2(k * 0.55, -k * 0.9), blanco, maxf(2.0, r * 0.11), true)
				lienzo.draw_arc(c + Vector2(k * 0.55, -k * 1.05), k * 0.2, 0, TAU, 12, blanco, maxf(1.5, r * 0.08), true)
				if coche_arma != null and coche_arma.enganchado != null:
					_texto(fuente, "SOLTAR", c + Vector2(0, r * 1.35), r * 0.3, Color(1, 1, 1, 0.85))
			"para":
				# copa con sus cuerdas
				var gast: bool = coche_arma != null and int(coche_arma.para_usos) <= 0
				var bl := Color(blanco.r, blanco.g, blanco.b, blanco.a * (0.35 if gast else 1.0))
				var pp := PackedVector2Array()
				for j in 13:
					pp.push_back(c + Vector2(cos(PI + PI * j / 12.0) * k * 1.15, sin(PI + PI * j / 12.0) * k * 0.95 - k * 0.05))
				lienzo.draw_colored_polygon(pp, bl)
				for j in 4:
					lienzo.draw_line(c + Vector2(k * 1.1 * (j / 1.5 - 1.0), -k * 0.05), c + Vector2(0, k * 1.15), bl, maxf(1.5, r * 0.05), true)
				if gast:
					_texto(fuente, "USADO", c + Vector2(0, r * 1.35), r * 0.3, Color(1, 1, 1, 0.6))
			"nitro":
				# rayo
				lienzo.draw_colored_polygon(PackedVector2Array([c + Vector2(k * 0.25, -k * 1.1), c + Vector2(-k * 0.55, k * 0.15),
					c + Vector2(-k * 0.05, k * 0.15), c + Vector2(-k * 0.3, k * 1.1), c + Vector2(k * 0.55, -k * 0.2), c + Vector2(k * 0.05, -k * 0.2)]), blanco)
				if coche_arma != null:
					var n := int(coche_arma.nitro_cargas)
					_texto(fuente, "×%d" % n if coche_arma.nitro_t <= 0.0 else "¡YA!", c + Vector2(0, r * 1.35), r * 0.34, Color(1, 1, 1, 0.85))
			"cacharro":
				# su dibujo, un aro que se llena (presión, vueltas de la batidora o recarga) y lo que queda
				if coche_arma != null and coche_arma.cacharro != "":
					var ca: String = coche_arma.cacharro
					var listo: bool = coche_arma.cach_cd <= 0.0 and coche_arma.cach_usos != 0
					Icono.pintar(lienzo, ca, Color(0.95, 0.95, 0.95) if listo else Color(0.55, 0.55, 0.55), Rect2(c - Vector2(r, r) * 0.68, Vector2(r, r) * 1.36))
					var lleno := 1.0
					var col_l := Color(0.3, 1.0, 0.9)
					var pie := "×%d" % coche_arma.cach_usos if coche_arma.cach_usos >= 0 else "¡YA!"
					if ca == "olla":
						lleno = coche_arma.presion
						col_l = Color(0.3, 0.9, 0.4).lerp(Color(1.0, 0.2, 0.1), lleno)
						pie = "¡SUELTA!" if lleno >= 1.0 else "%d %%" % int(lleno * 100.0)
					elif ca == "batidora":
						lleno = coche_arma.bate
						col_l = Color(1.0, 0.8, 0.2).lerp(Color(1.0, 0.2, 0.1), clampf((lleno - 0.7) * 3.3, 0.0, 1.0))
						pie = "¡MACHACA!" if lleno < 0.5 else "+%d %%" % int(lleno * 45.0)
					elif ca == "rebobinar" or ca == "remolque_cohete":
						# lo que manda es la gasolina que queda
						lleno = clampf(coche_arma.combustible / maxf(0.1, float(coche_arma.st["deposito"])), 0.0, 1.0)
						col_l = Color(0.45, 0.75, 1.0) if ca == "rebobinar" else Color(1.0, 0.6, 0.15)
						pie = ("◀◀" if coche_arma.rebobina_t > 0.0 else "ATRÁS") if ca == "rebobinar" else ("APAGAR" if coche_arma.cohete_on else "¡FUEGO!")
					elif ca == "trago" and not listo:
						lleno = 1.0 - clampf(coche_arma.cach_cd / 5.0, 0.0, 1.0)
						col_l = Color(1.0, 0.8, 0.3)
					elif not listo:
						var esp := float((Datos.nivel_def(ca).get("cacharro", {}) as Dictionary).get("espera", 1.0))
						lleno = 1.0 - clampf(coche_arma.cach_cd / maxf(0.1, esp), 0.0, 1.0)
						col_l = Color(0.7, 0.7, 0.7)
						if coche_arma.cach_usos < 0:
							pie = "%.0f s" % ceilf(coche_arma.cach_cd)
						elif coche_arma.cach_usos == 0:
							pie = "VACÍO"
							lleno = 0.0
					lienzo.draw_arc(c, r * 1.06, -PI * 0.5, -PI * 0.5 + TAU * lleno, 40, col_l, maxf(3.0, r * 0.13), true)
					_texto(fuente, pie, c + Vector2(0, r * 1.38), r * 0.32, Color(1, 1, 1, 0.9))
			"arma":
				# punto de mira y munición debajo
				lienzo.draw_arc(c, k * 0.75, 0, TAU, 32, blanco, maxf(2.0, r * 0.08), true)
				for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
					lienzo.draw_line(c + d * k * 0.35, c + d * k * 1.15, blanco, maxf(2.0, r * 0.08), true)
				if coche_arma != null:
					var m := int(coche_arma.municion)
					_texto(fuente, "×%d" % m if m > 0 else "VACÍA", c + Vector2(0, r * 1.35), r * 0.34, Color(1, 1, 1, 0.85))


func _texto(f: Font, t: String, centro: Vector2, tam: float, col: Color) -> void:
	var ts := int(maxf(10.0, tam))
	var sz := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, ts)
	var p := centro + Vector2(-sz.x * 0.5, ts * 0.35)
	lienzo.draw_string(f, p + Vector2(1, 1), t, HORIZONTAL_ALIGNMENT_LEFT, -1, ts, Color(0, 0, 0, col.a * 0.6))
	lienzo.draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, ts, col)
