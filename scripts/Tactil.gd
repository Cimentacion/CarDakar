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
## Botones de acción de esta carrera, en su orden: {id, icono, texto}. Cada uno tiene su sitio fijo aunque otro se gaste
var acciones: Array = []
var arrastra := {}         # dedos que han empezado fuera de los botones: giran la cámara
var giros: Array = []      # [punto donde empezó, cuánto se ha movido] desde la última vez que miró Main
var coche_arma = null      # el coche del que se enseña la munición en el botón

const COLORES := {
	"gas": Color(0.35, 0.9, 0.45), "freno": Color(1.0, 0.35, 0.3), "izq": Color(0.95, 0.95, 0.95),
	"der": Color(0.95, 0.95, 0.95), "motor": Color(1.0, 0.8, 0.3), "repostar": Color(1.0, 0.6, 0.2),
	"arma": Color(1.0, 0.3, 0.25), "arriba": Color(0.95, 0.95, 0.95), "abajo": Color(0.95, 0.95, 0.95),
	"aceptar": Color(0.35, 0.9, 0.45), "nitro": Color(0.3, 0.65, 1.0), "gancho": Color(0.95, 0.75, 0.2), "cacharro": Color(0.2, 0.9, 0.85), "para": Color(1.0, 0.45, 0.35), "vista": Color(0.62, 0.86, 0.55)}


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
			if modo in ["carrera", "oculto"] and not botones.values().any(func(z): return z.has_point(ev.position)):
				arrastra[ev.index] = ev.position
		else:
			toques.erase(ev.index)
			arrastra.erase(ev.index)
	elif ev is InputEventScreenDrag:
		if arrastra.has(ev.index):
			# no pulsa nada aunque pase por encima de un botón
			giros.append([arrastra[ev.index], ev.relative])
			toques.erase(ev.index)
		else:
			toques[ev.index] = ev.position


## Pone un botón redondo de radio `r` centrado en `c`; la zona táctil es `zona` (o un cuadrado algo mayor)
func _boton(nombre: String, c: Vector2, r: float, zona := Rect2()) -> void:
	circulos[nombre] = [c, r]
	if zona.size == Vector2.ZERO:
		var z := r * 1.45
		zona = Rect2(c - Vector2(z, z), Vector2(z, z) * 2.0)
	botones[nombre] = zona


## Sitios de los botones de acción, en abanico alrededor del pulgar derecho (de la esquina, en unidades de pantalla)
const HUECOS := [Vector2(0.135, 0.405), Vector2(0.325, 0.355), Vector2(0.515, 0.27), Vector2(0.135, 0.605), Vector2(0.325, 0.555), Vector2(0.515, 0.47)]


## Qué lleva este coche que se use con un botón
func preparar(c) -> void:
	coche_arma = c
	acciones.clear()
	var niv: Dictionary = c.cfg.get("niv", {})
	var el_que := func(ids: Array, si_no: String) -> String:
		for id in ids:
			if int(niv.get(id, 0)) > 0:
				return id
		return si_no
	if c.trio != null:
		acciones.append({"id": "vista", "icono": "vista", "texto": "VISTA"})
	if c.cacharro != "" or not (c.st.get("poderes", []) as Array).is_empty():
		acciones.append({"id": "cacharro", "icono": c.cacharro, "texto": _corto(str(Datos.nivel_def(c.cacharro).get("nombre", ""))) if c.cacharro != "" else "BUSCA CAJA"})
	if c.arma != "":
		acciones.append({"id": "arma", "icono": c.arma, "texto": _corto(str(Datos.arma(c.arma).get("nombre", "")))})
	if int(c.st.get("nitro_cargas", 0)) > 0:
		acciones.append({"id": "nitro", "icono": el_que.call(["nitro_carreras", "nitro_doble", "nitro_botella", "nitro_lejia"], "nitro"), "texto": "NITRO"})
	if int(c.st.get("para", 0)) > 0:
		acciones.append({"id": "para", "icono": el_que.call(["paracaidas", "paracaidas_techo"], "paracaidas"), "texto": "FRENAR"})
	if bool(c.st.get("gancho", false)):
		acciones.append({"id": "gancho", "icono": "gancho", "texto": "GANCHO"})


## Una palabra (o dos cortas) que quepa debajo del botón
static func _corto(t: String) -> String:
	var p := t.to_upper().split(" ", false)
	if p.is_empty():
		return ""
	var r := p[0]
	if r.length() <= 4 and p.size() > 1 and p[1].length() <= 7:
		r += " " + p[1]
	return r.left(12)


func _calcular_botones() -> void:
	var s := lienzo.size
	var w := s.x
	var h := s.y
	botones.clear()
	circulos.clear()
	var u := minf(h, w * 0.6)        # unidad: así no crecen sin fin en pantallas anchas
	if modo == "carrera":
		var abajo := h - u * 0.13
		# dirección: dos flechas abajo a la izquierda (zonas táctiles hasta media pantalla de alto)
		_boton("izq", Vector2(maxf(w * 0.065, u * 0.11), abajo), u * 0.082, Rect2(0, h * 0.55, w * 0.125, h * 0.45))
		_boton("der", Vector2(maxf(w * 0.185, u * 0.31), abajo), u * 0.082, Rect2(w * 0.125, h * 0.55, w * 0.135, h * 0.45))
		# pedales abajo a la derecha
		_boton("gas", Vector2(w - u * 0.135, abajo - u * 0.03), u * 0.1, Rect2(w - u * 0.245, h - u * 0.3, u * 0.245, u * 0.3))
		_boton("freno", Vector2(w - u * 0.355, abajo + u * 0.005), u * 0.076, Rect2(w - u * 0.45, h - u * 0.245, u * 0.2, u * 0.245))
		# encima de la dirección, lo que casi no se toca: apagar el motor y echar la garrafa
		var yz := abajo - u * 0.19
		_boton("motor", Vector2(maxf(w * 0.065, u * 0.11), yz), u * 0.045, Rect2(0, yz - u * 0.075, w * 0.12, u * 0.14))
		if coche_arma != null and (not coche_arma.garrafas.is_empty() or coche_arma.repostando):
			_boton("repostar", Vector2(maxf(w * 0.185, u * 0.31), yz), u * 0.045, Rect2(w * 0.125, yz - u * 0.075, w * 0.12, u * 0.14))
		for k in mini(acciones.size(), HUECOS.size()):
			var q: Vector2 = HUECOS[k]
			var c := Vector2(w - u * q.x, h - u * q.y)
			_boton(acciones[k]["id"], c, u * 0.068, Rect2(c - Vector2(0.092, 0.092) * u, Vector2(0.184, 0.19) * u))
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
						"vista": t["vista"] = true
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
	for a: Dictionary in (acciones if modo == "carrera" else []):
		if circulos.has(a["id"]):
			_accion(fuente, a)
	for nombre: String in circulos.keys():
		if ACCIONES.has(nombre):
			continue
		var c: Vector2 = circulos[nombre][0]
		var r: float = circulos[nombre][1]
		var col: Color = COLORES.get(nombre, Color.WHITE)
		var on := _pulsado(nombre)
		# sombra, disco oscuro y aro de color
		lienzo.draw_circle(c + Vector2(0, r * 0.06), r, Color(0, 0, 0, 0.2))
		lienzo.draw_circle(c, r, Color(0.05 + col.r * 0.16, 0.05 + col.g * 0.16, 0.06 + col.b * 0.16, 0.72 if on else 0.5))
		if on:
			lienzo.draw_circle(c, r * 0.92, Color(col.r, col.g, col.b, 0.38))
		lienzo.draw_arc(c, r, 0, TAU, 48, Color(col.r, col.g, col.b, 1.0 if on else 0.8), maxf(2.0, r * 0.07), true)
		var blanco := Color(1, 1, 1, 1.0 if on else 0.92)
		var k := r * 0.42
		match nombre:
			"izq", "der", "arriba", "abajo":
				var dir: Vector2 = {"izq": Vector2.LEFT, "der": Vector2.RIGHT, "arriba": Vector2.UP, "abajo": Vector2.DOWN}[nombre]
				var perp := Vector2(-dir.y, dir.x)
				lienzo.draw_colored_polygon(PackedVector2Array([c + dir * k * 1.1, c - dir * k * 0.6 + perp * k, c - dir * k * 0.6 - perp * k]), blanco)
			"gas":
				# dos chevrones hacia arriba
				for j in 2:
					var y := c.y - k * 0.05 + j * k * 0.75
					lienzo.draw_polyline(PackedVector2Array([Vector2(c.x - k * 0.8, y + k * 0.4), Vector2(c.x, y - k * 0.4), Vector2(c.x + k * 0.8, y + k * 0.4)]),
						blanco, maxf(2.0, r * 0.11), true)
				_texto(fuente, "GAS", c + Vector2(0, -r * 0.56), r * 0.27, blanco)
			"freno":
				_texto(fuente, "FRENO", c + Vector2(0, -r * 0.5), r * 0.29, blanco)
				for x in [-0.62, 0.18]:
					lienzo.draw_rect(Rect2(c.x + k * x, c.y - k * 0.38, k * 0.44, k * 1.3), blanco)
			"aceptar":
				lienzo.draw_polyline(PackedVector2Array([c + Vector2(-k, 0), c + Vector2(-k * 0.25, k * 0.75), c + Vector2(k, -k * 0.7)]),
					blanco, maxf(2.0, r * 0.12), true)
			"motor":
				# símbolo de encendido
				lienzo.draw_arc(c, k, deg_to_rad(-60), deg_to_rad(240), 24, blanco, maxf(2.0, r * 0.12), true)
				lienzo.draw_line(c + Vector2(0, -k * 1.2), c + Vector2(0, -k * 0.1), blanco, maxf(2.0, r * 0.12), true)
				_texto(fuente, "MOTOR", c + Vector2(0, r * 1.38), r * 0.42, blanco)
			"repostar":
				# garrafa: cuerpo con asa
				lienzo.draw_rect(Rect2(c.x - k * 0.65, c.y - k * 0.6, k * 1.3, k * 1.5), blanco)
				lienzo.draw_rect(Rect2(c.x - k * 0.3, c.y - k * 1.05, k * 0.6, k * 0.35), blanco, false, maxf(1.5, r * 0.08))
				_texto(fuente, "GARRAFA", c + Vector2(0, r * 1.38), r * 0.42, blanco)


const ACCIONES := ["vista", "arma", "nitro", "cacharro", "para", "gancho"]


## Botón de algo que llevas: su foto, un aro que se llena mientras carga, su nombre y lo que queda. Lo gastado se apaga
func _accion(f: Font, a: Dictionary) -> void:
	var id: String = a["id"]
	var c: Vector2 = circulos[id][0]
	var r: float = circulos[id][1]
	var col: Color = COLORES.get(id, Color.WHITE)
	var on := _pulsado(id)
	var lleno := 1.0
	var gastado := false
	var pie: String = a["texto"]
	var q = coche_arma
	if q == null:
		return
	match id:
		"arma":
			gastado = int(q.municion) <= 0
			pie += " ×%d" % int(q.municion)
		"nitro":
			gastado = int(q.nitro_cargas) <= 0 and q.nitro_t <= 0.0
			pie = "¡YA!" if q.nitro_t > 0.0 else "NITRO ×%d" % int(q.nitro_cargas)
		"para":
			gastado = int(q.para_usos) <= 0 and q.para_t < 0.0
			pie = "SOLTAR" if q.para_t >= 0.0 else pie
		"vista":
			if q.trio != null:
				pie = "FUERA" if q.trio.dentro else "DENTRO"
		"gancho":
			pie = "SOLTAR" if q.enganchado != null else "GANCHO"
		"cacharro":
			var ca: String = q.cacharro
			var listo: bool = q.cach_cd <= 0.0 and q.cach_usos != 0
			if not q.poderes.is_empty():
				# lo que ha salido de una caja: dorado y latiendo
				a["icono"] = q.boton_cacharro()
				var gira: bool = q.ruleta_t > 0.0 and q.poderes.size() == 1
				col = Color(0.7, 0.85, 1.0) if gira else Color(1.0, 0.72, 0.18)
				pie = "¿…?" if gira else _corto(str(Datos.nivel_def(a["icono"]).get("nombre", "")))
				r *= 1.0 if gira else 1.05 + 0.05 * sin(Time.get_ticks_msec() * 0.008)
				ca = "caja"
				listo = true
				if q.poderes.size() > 1:
					var c2 := c + Vector2(-r * 1.05, -r * 0.85)
					lienzo.draw_circle(c2, r * 0.46, Color(0.06, 0.065, 0.08, 0.75))
					Icono.pintar(lienzo, q.poderes[1], Color(0.9, 0.9, 0.9), Rect2(c2 - Vector2(r, r) * 0.34, Vector2(r, r) * 0.68))
			elif ca == "":
				# lleva poderes de caja pero aún no ha cogido ninguna: enseña los suyos, apagados
				var pl: Array = q.st.get("poderes", [])
				a["icono"] = pl[(Time.get_ticks_msec() / 1400) % pl.size()]
				lienzo.draw_circle(c, r, Color(0.06, 0.065, 0.08, 0.45))
				var l0 := r * 1.2
				Icono.pintar(lienzo, a["icono"], Color(0.6, 0.6, 0.6, 0.42), Rect2(c - Vector2(l0, l0) * 0.5, Vector2(l0, l0)))
				lienzo.draw_arc(c, r, 0, TAU, 40, Color(1.0, 0.72, 0.18, 0.35), maxf(2.0, r * 0.06), true)
				_texto(f, "BUSCA CAJA", c + Vector2(0, r * 1.2), r * 0.30, Color(1, 1, 1, 0.75))
				return
			else:
				a["icono"] = ca
			if ca != "caja" and q.cach_usos > 0:
				pie += " ×%d" % q.cach_usos
			if ca == "olla":
				lleno = q.presion
				col = Color(0.3, 0.9, 0.4).lerp(Color(1.0, 0.2, 0.1), lleno)
				pie = "¡SUELTA!" if lleno >= 1.0 else "OLLA %d %%" % int(lleno * 100.0)
			elif ca == "batidora":
				lleno = q.bate
				col = Color(1.0, 0.8, 0.2).lerp(Color(1.0, 0.2, 0.1), clampf((lleno - 0.7) * 3.3, 0.0, 1.0))
				pie = "¡MACHACA!" if lleno < 0.5 else "+%d %%" % int(lleno * 45.0)
			elif ca == "rebobinar" or ca == "remolque_cohete":
				# lo que manda es la gasolina que queda
				lleno = clampf(q.combustible / maxf(0.1, float(q.st["deposito"])), 0.0, 1.0)
				col = Color(0.45, 0.75, 1.0) if ca == "rebobinar" else Color(1.0, 0.6, 0.15)
				pie = ("◀◀" if q.rebobina_t > 0.0 else "ATRÁS") if ca == "rebobinar" else ("APAGAR" if q.cohete_on else "¡FUEGO!")
			elif ca == "cuerda" and not listo:
				lleno = 1.0 - clampf(q.cach_cd / 6.0, 0.0, 1.0)
			elif ca == "trago" and not listo:
				lleno = 1.0 - clampf(q.cach_cd / 5.0, 0.0, 1.0)
			elif not listo:
				gastado = q.cach_usos == 0
				var esp := float((Datos.nivel_def(ca).get("cacharro", {}) as Dictionary).get("espera", 1.0))
				lleno = 0.0 if gastado else 1.0 - clampf(q.cach_cd / maxf(0.1, esp), 0.0, 1.0)
				if not gastado and q.cach_cd > 0.95:
					pie = "%.0f s" % ceilf(q.cach_cd)
	var al := 0.38 if gastado else 1.0
	lienzo.draw_circle(c + Vector2(0, r * 0.06), r, Color(0, 0, 0, 0.22 * al))
	lienzo.draw_circle(c, r, Color(0.06 + col.r * 0.14, 0.065 + col.g * 0.14, 0.08 + col.b * 0.14, (0.85 if on else 0.68) * al))
	if on:
		lienzo.draw_circle(c, r * 0.94, Color(col.r, col.g, col.b, 0.4 * al))
	var li := r * 1.42
	Icono.pintar(lienzo, a["icono"], Color(1, 1, 1, al) if lleno >= 1.0 or id == "cacharro" and lleno > 0.99 else Color(0.62, 0.62, 0.62, al), Rect2(c - Vector2(li, li) * 0.5, Vector2(li, li)))
	lienzo.draw_arc(c, r, 0, TAU, 48, Color(col.r, col.g, col.b, 0.35 * al), maxf(2.0, r * 0.08), true)
	if lleno > 0.0 and not gastado:
		lienzo.draw_arc(c, r, -PI * 0.5, -PI * 0.5 + TAU * lleno, 48, col, maxf(3.0, r * 0.12), true)
	# el nombre, en su chapita para que se lea sobre cualquier fondo
	var ts := int(maxf(11.0, r * 0.36))
	pie = "GASTADO" if gastado else pie
	var an := minf(f.get_string_size(pie, HORIZONTAL_ALIGNMENT_LEFT, -1, ts).x, r * 2.7)
	var ch := Rect2(c.x - an * 0.5 - ts * 0.45, c.y + r * 0.92, an + ts * 0.9, ts * 1.35)
	lienzo.draw_rect(ch, Color(0.04, 0.045, 0.06, 0.8 * al))
	lienzo.draw_string(f, Vector2(ch.position.x + ts * 0.45, ch.position.y + ts * 1.03), pie, HORIZONTAL_ALIGNMENT_LEFT, r * 2.75, ts, Color(1, 1, 1, al))


func _texto(f: Font, t: String, centro: Vector2, tam: float, col: Color) -> void:
	var ts := int(maxf(10.0, tam))
	var sz := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, ts)
	var p := centro + Vector2(-sz.x * 0.5, ts * 0.35)
	lienzo.draw_string(f, p + Vector2(1, 1), t, HORIZONTAL_ALIGNMENT_LEFT, -1, ts, Color(0, 0, 0, col.a * 0.6))
	lienzo.draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, ts, col)
