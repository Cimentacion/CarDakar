class_name GarajeUI
extends Control
## Taller de un jugador dentro de su vista. Detrás de todo, el coche en 3D girando (Taller3D.gd).
## Izquierda: pestañas. Centro: el coche con etiquetas que apuntan a cada pieza (o el motor con sus slots) y
## debajo las piezas para elegir. Derecha: qué hace la pieza, lo que cambia, gráficas y el botón de comprar.
## Mando/teclado: izq/der cambia de sección, arriba/abajo elige, ACEPTAR compra o monta, ATRÁS vuelve/vende.
## Dedo/ratón: toca una pestaña o una etiqueta; toca una pieza para elegirla; arrastra el coche para girarlo.

signal comprado(jugador: int)
signal pide_chatarra(oferta_id: String)
signal pide_pista(cual: int)            # cambiar la próxima carrera: 0 desierto, 1 la isla, 2 circuito de neón, 3 ruta al abismo
signal dona(a: int, cantidad: int)      # donar dinero al jugador de índice a


# paleta: paneles casi negros, texto claro, ámbar = lo elegido o lo que se compra, azul verdoso = puesto,
# verde/rojo = mejora/empeora. El color de cada pestaña es solo una marca a su izquierda.
const PANEL := Color(0.055, 0.063, 0.08, 0.94)
const TEXTO := Color(0.96, 0.97, 0.98)
const GRIS := Color(0.72, 0.77, 0.84)
const TINTA := Color(0.07, 0.055, 0.02)
const AMBAR := Color(1.0, 0.76, 0.18)
const TEAL := Color(0.3, 0.86, 0.78)
const AZUL := Color(0.42, 0.74, 1.0)
const VERDE := Color(0.42, 0.95, 0.48)
const ROJO := Color(1.0, 0.46, 0.38)

const Son := preload("res://scripts/Audio.gd")
var jugador := 0
var ranura_idx := 0
var color := Color.WHITE
var numero := 1
var mercado: Array = []
var dispositivo := ""
var carrera: Carrera
var listo := false
var seccion := "MOTOR"
var sel := 0
var slot_abierto := -1
var noms: Array = []            # cómo se llama cada jugador (online)
var destinos: Array = []        # índices de los otros jugadores humanos (a los que se puede donar)
var donando := false            # dentro de NEGOCIO: lista de a quién donar / cuánto
var donar_a := -1
var _r_donar := Rect2()
var _scroll := 0
var _mensaje := ""
var _mensaje_t := 0.0
var _items: Array = []

var taller: Variant             # Taller3D.gd: el coche en 3D detrás de todo
var _r_coche := Rect2()          # donde se ve el coche (y donde el dedo lo gira)
var _r_etiquetas: Array = []
var _items_t := 0.0
static var _coma: RegEx           # decimales con coma en los textos de las piezas
var _clave_sel := ""
var _clave_vista := ""
var _espera_sel := 0.0
var _toque_ult := Vector2.ZERO
var _arrastra_coche := false
var lienzo: Control             # paneles y textos: solo se redibuja cuando cambia algo
var viva: Control               # lo que se mueve cada cuadro: las líneas que persiguen al coche y los tubos del motor
var _lineas: Array = []
var _tubos: Array = []
var _clave_dibujo := ""
var _font: Font
var _t := 0.0
var _t_compra := -9.0            # cuándo se compró lo último (frena los toques dobles)
var e := 1.0
var _sb := StyleBoxFlat.new()
var _tele_cache := {}
var _r_secciones: Array = []
var _r_tarjetas: Array = []
var _r_listo := Rect2()
var _r_arriba := Rect2()
var _r_abajo := Rect2()
var _r_comprar := Rect2()
var _r_zona := Rect2()
var _paso_fila := 0.0
var _toque_ini := Vector2.ZERO
var _arrastrando := false
var _scroll_ini := 0
var _seguir_sel := true
var _confirmar_t := 0.0
var grande := false              # la sección abierta llena la pantalla de piezas (el coche se ve en el panel de la derecha)
var _cols_g := 1
var _r_ver := Rect2()
var _r_luz := Rect2()
var _r_limpio := Rect2()
var _r_pista := Rect2()

## La lista de mapas: se toca el botón de la pista, se elige uno y solo se carga ese. El orden es el de Main._cambiar_pista
const MAPAS := [["DESIERTO", "Campo a través, con el tiempo que toque", Color(1.0, 0.70, 0.30)], ["LA ISLA", "Carretera de costa alrededor de la isla", Color(0.35, 0.85, 1.0)],
	["CIRCUITO DE NEÓN", "A 400 por hora entre rascacielos", Color(1.0, 0.40, 0.85)], ["RUTA AL ABISMO", "De la playa a la fábrica bajo tierra", Color(0.40, 0.95, 0.80)],
	["TINTALBA", "La ciudad dibujada, cuesta arriba y abajo", Color(0.98, 0.86, 0.62)], ["LA TUMBA", "El techo se hunde: métete hacia dentro", Color(0.55, 0.70, 1.0)],
	["LA MOMIA", "Un minuto para llegar al faraón", Color(1.0, 0.62, 0.22)], ["LA GRAN OLA", "Huye hasta el faro: el agua mata", Color(0.70, 0.80, 0.86)],
	["LA RECTA DE AOKAWA", "Todo recto y a fondo por el valle", Color(1.0, 0.45, 0.42)], ["AUTOPISTA DE MEDIANOCHE", "Un nudo de losas a oscuras, con desvíos", Color(0.62, 0.92, 0.90)],
	["DAKAR PURO", "Trece etapas de desierto, una detrás de otra", Color(1.0, 0.52, 0.14)]]
var puede_mapa := true          # en línea, la pista la elige quien ha creado la partida
var mapas := false
var _mapa_sel := 0
const MC := 4          # mapas por fila (y en la hoja de fotos)
var _r_mapas: Array = []
var _r_mapas_x := Rect2()
var _t_mapas: Texture2D


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	taller = load("res://scripts/Taller3D.gd").new()
	taller.nivel = nivel_taller(_ranura())
	add_child(taller)
	viva = Control.new()
	viva.set_anchors_preset(Control.PRESET_FULL_RECT)
	viva.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(viva)
	viva.draw.connect(_pintar_viva)
	lienzo = Control.new()
	lienzo.set_anchors_preset(Control.PRESET_FULL_RECT)
	lienzo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lienzo)
	lienzo.draw.connect(_pintar)
	lienzo.draw.connect(_pintar_mapas)          # encima de todo lo demás
	_font = ThemeDB.fallback_font


## El taller mejora con lo que inviertes en NEGOCIO: 0 chabola de chapa · 1 taller apañado · 2 box de equipo
static func nivel_taller(ranura: Dictionary) -> int:
	var suma := 0
	for ec in Datos.ECONOMIA:
		suma += Datos.eco_nivel(ranura, ec["id"])
	return 2 if suma >= 12 else (1 if suma >= 4 else 0)


func _ranura() -> Dictionary:
	return Datos.ranuras[ranura_idx]


func _cfg() -> Dictionary:
	return _ranura()["coche"]


func _secciones_visibles() -> Array:
	var r := _ranura()
	var lista: Array = []
	for sec in Datos.SECCIONES:
		if sec == "DESGUACE" and not r["tecnico"]:
			continue
		lista.append(sec)
	return lista


func _avisar(t: String) -> void:
	_mensaje = t
	_mensaje_t = 2.0
	_items_t = 0.0


func _hecho(t: String) -> void:
	Datos.guardar()
	comprado.emit(jugador)
	_avisar(t)
	Son.ui("compra", 0.75)
	_t_compra = _t
	if taller:
		taller.celebrar()


func _pagar(precio: int) -> bool:
	var r := _ranura()
	if int(r["dinero"]) < precio:
		_avisar("No te llega la pasta")
		return false
	r["dinero"] = int(r["dinero"]) - precio
	return true


# ------------------------------------------------------------------ contenido de cada sección

func _item(icono: String, nombre: String, linea: String, precio: String, accion: Callable, extra := {}) -> Dictionary:
	if _coma == null:
		_coma = RegEx.create_from_string("(\\d)\\.(\\d{1,2})(?!\\d)")
	linea = _coma.sub(linea, "$1,$2", true)
	var d := {"icono": icono, "nombre": nombre, "linea": linea, "precio": precio, "accion": accion,
		"puede": true, "previa": {}, "desc": "", "col_icono": Datos.COLOR_SECCION.get(seccion, Color.WHITE).lightened(0.35)}
	d.merge(extra, true)
	d["desc"] = _coma.sub(str(d["desc"]), "$1,$2", true)
	return d


func _previa(cambio: Callable) -> Dictionary:
	var p: Dictionary = _cfg().duplicate(true)
	cambio.call(p)
	return p


var _ir_a_lo_mio := true

## Al entrar en una sección se marca lo que llevas puesto (tu coche), no lo primero de la lista
func _marcar_lo_mio() -> void:
	if not _ir_a_lo_mio:
		return
	_ir_a_lo_mio = false
	if seccion != "CARROCERÍA":
		return
	for i in _items.size():
		if str(_items[i]["precio"]) in ["MONTADA", "MONTADO"]:
			sel = i
			_seguir_sel = true
			return


func _construir_items() -> void:
	var elegido := str(_items[sel]["nombre"]) if sel >= 0 and sel < _items.size() and _sec_items == seccion else ""
	_montar_items()
	_n_puestas = 0
	if seccion in ["CHASIS", "AERO", "LOCURAS", "NITRO", "ARMAS", "TRANSMISIÓN", "GASOLINA"]:
		# lo que llevas puesto, delante; luego lo que ya es tuyo y al final lo que se compra
		var grupos := [[], [], []]
		for it: Dictionary in _items:
			var p := str(it["precio"])
			var g := 0 if p in ["QUITAR", "MONTADA", "MONTADO"] else (1 if p in ["MONTAR", "montar", "tuya", "MÁX"] else 2)
			(grupos[g] as Array).append(it)
		_n_puestas = (grupos[0] as Array).size()
		_items = grupos[0] + grupos[1] + grupos[2]
		if elegido != "":
			for i in _items.size():
				if str(_items[i]["nombre"]) == elegido:
					sel = i
					break
	_sec_items = seccion


var _sec_items := ""
var _n_puestas := 0


func _montar_items() -> void:
	var r := _ranura()
	var cfg := _cfg()
	var dinero := int(r["dinero"])
	_items.clear()
	match seccion:
		"CARROCERÍA":
			for car in Datos.CARROCERIAS:
				var tuya: bool = r["carrocerias"].has(car["id"])
				if not tuya and not Datos.desbloqueado(r, car):
					continue
				var montada: bool = cfg["carroceria"] == car["id"]
				var id: String = car["id"]
				_items.append(_item("c:" + id, car["nombre"], "%d kg%s" % [car["peso"], Datos.texto_extra_carro(car)] if car.has("agarre_x") else "%d kg · aire %.2f · estabilidad %+.1f" % [car["peso"], car["cda"], car["estab"]],
					"MONTADA" if montada else ("tuya" if tuya else "%d €" % car["precio"]),
					func():
						if montada:
							return
						if not tuya:
							if not _pagar(int(car["precio"])):
								return
							r["carrocerias"].append(id)
						cfg["carroceria"] = id
						_hecho("Carrocería montada"),
					{"puede": montada or tuya or dinero >= int(car["precio"]), "desc": car["desc"],
						"previa": {} if montada else _previa(func(p): p["carroceria"] = id), "col_icono": Color.html(cfg["c1"])}))
			var c1i := maxi(0, Datos.PALETA.find(str(cfg["c1"])))
			var c2i := maxi(0, Datos.PALETA.find(str(cfg["c2"])))
			_items.append(_item("s:pintura", "Color principal", "Toca para cambiar", "gratis",
				func():
					cfg["c1"] = Datos.PALETA[(c1i + 1) % Datos.PALETA.size()]
					_hecho("Pintado"), {"col_icono": Color.html(cfg["c1"])}))
			_items.append(_item("s:pintura2", "Color secundario", "Toca para cambiar", "gratis",
				func():
					cfg["c2"] = Datos.PALETA[(c2i + 1) % Datos.PALETA.size()]
					_hecho("Pintado"), {"col_icono": Color.html(cfg["c2"])}))
			_items.append(_item("s:patron", "Diseño: %s" % Datos.PATRONES[int(cfg["patron"])], "Toca para cambiar", "gratis",
				func():
					cfg["patron"] = (int(cfg["patron"]) + 1) % Datos.PATRONES.size()
					_hecho(Datos.PATRONES[int(cfg["patron"])])))
			for n in Datos.niveles_de("CARROCERÍA"):
				if Datos.desbloqueado(r, n) or int(cfg["niv"][n["id"]]) > 0:
					_items.append(_item_nivel(n, cfg, dinero))
		"MOTOR":
			if slot_abierto >= 0:
				_items_slot(r, cfg)
			else:
				_items_motor(r, cfg)
		"TRANSMISIÓN", "CHASIS", "AERO", "LOCURAS", "NITRO":
			for n in Datos.niveles_de(seccion):
				if Datos.desbloqueado(r, n) or int(cfg["niv"][n["id"]]) > 0:
					_items.append(_item_nivel(n, cfg, dinero))
			if seccion == "NITRO" and _items.is_empty():
				_items.append(_item("nitro_botella", "Aún no tienes nitro", "Las botellas salen en la CHATARRERÍA: cómprala allí y aparece aquí", "",
					func(): pass, {"puede": false, "desc": "Con nitro aparece el botón NITRO en carrera: 3 s de +20-30 % por carga."}))
			if seccion == "LOCURAS" and _items.is_empty():
				_items.append(_item("dinosaurio", "Aún no tienes ninguna locura", "Salen en la CHATARRERÍA: cómprala allí y aparece aquí", "",
					func(): pass, {"puede": false, "desc": "Cada carrera llegan 4 cosas raras a la chatarrería."}))
		"RUEDAS" when bool(Datos.carroceria(cfg["carroceria"]).get("sin_eje", false)):
			var nc := str(Datos.carroceria(cfg["carroceria"])["nombre"])
			_items.append(_item("c:" + str(cfg["carroceria"]), "Aquí no caben ruedas", nc, "",
				func(): pass, {"puede": false, "desc": ("%s lleva las suyas de madera: ni se gastan ni se pinchan. Tus juegos de ruedas siguen guardados para otro vehículo." if bool(Datos.carroceria(cfg["carroceria"]).get("animal", false)) else "%s no lleva ruedas: ni se gastan ni se pinchan. Tus juegos de ruedas siguen guardados para otro vehículo.") % nc}))
		"RUEDAS":
			var rd := Datos.ruedas(cfg["ruedas"])
			var gast := int(round(float(cfg["desgaste"]) * 100.0))
			_items.append(_item("r:" + str(cfg["ruedas"]), "Ruedas nuevas: %s" % rd["nombre"], "Ahora gastadas %d %%%s" % [gast, " · ¡PINCHADA!" if gast >= 100 else ""],
				"%d €" % rd["precio"],
				func():
					if _pagar(int(rd["precio"])):
						cfg["desgaste"] = 0.0
						_hecho("Ruedas nuevas"), {"puede": dinero >= int(rd["precio"]) and gast > 0}))
			var p_rep := maxi(10, int(rd["precio"]) / 3)
			_items.append(_item("s:repuesto", "Rueda de repuesto (+1)", "Llevas %d · cada una %d kg · se cambia con RUEDAS" % [cfg["repuestos"], rd["peso"]],
				"%d €" % p_rep,
				func():
					if int(cfg["repuestos"]) >= Datos.MAX_REPUESTOS:
						_avisar("Máximo %d repuestos" % Datos.MAX_REPUESTOS)
					elif _pagar(p_rep):
						cfg["repuestos"] = int(cfg["repuestos"]) + 1
						_hecho("Repuesto cargado"),
				{"puede": dinero >= p_rep and int(cfg["repuestos"]) < Datos.MAX_REPUESTOS,
					"previa": _previa(func(p): p["repuestos"] = int(p["repuestos"]) + 1)}))
			var propias := Datos.ruedas_propias(r)
			# primero los juegos que ya tienes guardados: se montan gratis
			for t in Datos.RUEDAS:
				var tid: String = t["id"]
				if not propias.has(tid) or tid == cfg["ruedas"]:
					continue
				var g_t := int(round(float(propias[tid]) * 100.0))
				_items.append(_item("r:" + str(t["id"]), "MONTAR · " + str(t["nombre"]), "Tuyas, gastadas %d %% · duro %.2f · arena %.2f · %d kg" % [g_t, t["duro"], t["arena"], t["peso"]],
					"GRATIS",
					func():
						Datos.montar_ruedas(r, tid)
						_hecho("Montadas: " + str(t["nombre"])),
					{"puede": true, "desc": str(t["desc"]) + "\nLas que llevas ahora se guardan con su desgaste.",
						"previa": _previa(func(p): p["ruedas"] = tid; p["desgaste"] = float(propias[tid]))}))
			# luego las que se pueden comprar (se montan y quedan guardadas para siempre)
			for t in Datos.RUEDAS:
				var tid: String = t["id"]
				if not Datos.desbloqueado(r, t) or propias.has(tid):
					continue
				_items.append(_item("r:" + str(t["id"]), t["nombre"], "duro %.2f · arena %.2f · hasta %d km/h · %d kg" % [t["duro"], t["arena"], t["vel"], t["peso"]],
					"%d €" % t["precio"],
					func():
						if _pagar(int(t["precio"])):
							Datos.guardar_ruedas(r, tid)
							Datos.montar_ruedas(r, tid)
							_hecho("Comprado y montado (queda guardado)"),
					{"puede": dinero >= int(t["precio"]), "desc": t["desc"], "previa": _previa(func(p): p["ruedas"] = tid; p["desgaste"] = 0.0)}))
			for n in Datos.niveles_de("RUEDAS"):
				if Datos.desbloqueado(r, n) or int(cfg["niv"][n["id"]]) > 0:
					_items.append(_item_nivel(n, cfg, dinero))
		"GASOLINA":
			for n in Datos.niveles_de("GASOLINA"):
				if Datos.desbloqueado(r, n) or int(cfg["niv"][n["id"]]) > 0:
					_items.append(_item_nivel(n, cfg, dinero))
			var garr: Array = cfg["garrafas"]
			var energia: String = str(Datos.stats(cfg).get("energia", "gasolina"))
			for g in ([] if energia == "vapor" else Datos.GARRAFAS):
				var gl: float = g["litros"]
				var nom_g := "Garrafa de %d L" % int(gl)
				if energia == "carbon":
					nom_g = "Saco de carbón de %d kg" % int(gl * 2)
				elif energia == "electrico":
					nom_g = "Batería extra de %d kWh" % int(gl)
				elif energia == "animal":
					nom_g = "Saco de zanahorias (+%d de vida)" % int(gl * 3)
				elif energia == "cera":
					nom_g = "Caja de cirios (%d kg de cera)" % int(gl)
				elif energia == "vino":
					nom_g = "Ánfora de vino de %d L" % int(gl)
				var kg_g := gl * (0.35 if energia == "electrico" else 0.75) + 1.0
				_items.append(_item("s:garrafa", nom_g, "Pesa %d kg · llevas %d/%d" % [int(kg_g), garr.size(), Datos.MAX_GARRAFAS],
					"%d €" % g["precio"],
					func():
						if garr.size() >= Datos.MAX_GARRAFAS:
							_avisar("Máximo %d garrafas" % Datos.MAX_GARRAFAS)
						elif _pagar(int(g["precio"])):
							garr.append(gl)
							_hecho("¡Garrafa cargada!"),
					{"puede": dinero >= int(g["precio"]) and garr.size() < Datos.MAX_GARRAFAS, "garrafa": true,
						"desc": "Se vacía en el depósito con el MOTOR apagado (manteniendo GARRAFA). ATRÁS vende la más pequeña."}))
		"CHATARRERÍA":
			for o in Datos.chatarra:
				if not Datos.ve_chatarra(r, o):
					continue
				var tipo_txt: String = {"motor": "Motor raro", "pieza": "Pieza rara de motor", "carroceria": "Carrocería rara",
					"ruedas": "Ruedas raras", "tecnico": "Desbloquea el DESGUACE", "arma": "¡¡ARMA DE VERDAD!!",
					"nivel": "Pieza rara · %s" % str(Datos.nivel_def(str(o["ref"])).get("sec", ""))}.get(o["tipo"], "")
				var ref: String = o["ref"]
				var ic: String = {"motor": "m:" + ref, "carroceria": "c:" + ref, "ruedas": "r:" + ref, "tecnico": "s:tecnico"}.get(o["tipo"], ref)
				var vendido: String = o["vendido"]
				var oid: String = o["id"]
				var ya_tuyo := Datos.tiene_oferta(r, o)
				var p_tuyo := Datos.precio_chatarra(r, int(o["precio"]))
				var precio_txt := ("VENDIDO a " + vendido) if vendido != "" else ("COMPRADO" if ya_tuyo else "%d €" % p_tuyo)
				_items.append(_item(ic, o["nombre"], tipo_txt + (" · ya lo tienes" if ya_tuyo else " · de segunda mano"), precio_txt,
					func():
						if ya_tuyo:
							_avisar("Ya lo tienes")
						elif vendido != "":
							_avisar("Ya está vendido")
						elif int(r["dinero"]) < p_tuyo:
							_avisar("No te llega la pasta")
						else:
							pide_chatarra.emit(oid),
					{"puede": vendido == "" and not ya_tuyo and dinero >= p_tuyo, "col_icono": Color(1, 0.4, 0.3) if o["tipo"] == "arma" else Color(0.85, 0.7, 0.5),
						"desc": Datos.describir_oferta(o), "ve": ref, "previa": {} if ya_tuyo or vendido != "" else _previa_oferta(str(o["tipo"]), ref)}))
		"NEGOCIO" when donando:
			_items_donar(dinero)
		"NEGOCIO":
			if not destinos.is_empty():
				_items.append(_item("s:donar", "Donar dinero", "Pásale pasta a otro jugador de la partida", "abrir", abrir_donar,
					{"nav": true, "col_icono": Color(0.62, 1.0, 0.6)}))
			for e in Datos.ECONOMIA:
				var eid: String = e["id"]
				var lv := Datos.eco_nivel(r, eid)
				var maxl := int(e["max"])
				var precio := Datos.precio_eco(e, lv)
				var nom: String = e["nombre"]
				_items.append(_item("s:" + eid, nom, "Nivel %d de %d · %s" % [lv, maxl, Datos.texto_eco(e, lv)], "MÁXIMO" if lv >= maxl else "%d €" % precio,
					func():
						if lv >= maxl:
							_avisar("Ya está al máximo")
						elif _pagar(precio):
							Datos.eco(r)[eid] = lv + 1
							_hecho(nom + " · nivel %d" % (lv + 1)),
					{"puede": lv < maxl and dinero >= precio, "desc": e["desc"], "col_icono": Color(1.0, 0.82, 0.25)}))
		"DESGUACE":
			var q: Array = cfg["quitado"]
			for p in Datos.QUITABLES:
				var pid: String = p["id"]
				var fuera := q.has(pid)
				_items.append(_item(pid, ("Volver a poner: " if fuera else "Quitar: ") + p["nombre"],
					"%s%d kg" % ["+" if fuera else "−", p["kg"]], "quitado" if fuera else "gratis",
					func():
						if fuera:
							q.erase(pid)
							_hecho("Puesto otra vez")
						else:
							q.append(pid)
							_hecho("Fuera. −%d kg" % p["kg"]),
					{"desc": p["desc"], "previa": _previa(func(pp):
						if fuera:
							pp["quitado"].erase(pid)
						else:
							pp["quitado"].append(pid))}))
		"ARMAS":
			# las de verdad primero (son rarísimas) y luego las cosas de casa
			for aid in r["armas"]:
				var a := Datos.arma(aid)
				if a.is_empty():
					continue
				var puesta: bool = cfg["arma"] == aid
				_items.append(_item(aid, a["nombre"], "%d por carrera · %d kg" % [a["municion"], a["peso"]],
					"MONTADA" if puesta else "montar",
					func():
						cfg["arma"] = "" if puesta else aid
						_hecho("Desmontada" if puesta else "Arma montada (botón ARMA)"),
					{"desc": a["desc"], "previa": _previa(func(p): p["arma"] = "" if puesta else aid)}))
			for n in Datos.niveles_de("ARMAS"):
				if Datos.desbloqueado(r, n) or int(cfg["niv"][n["id"]]) > 0:
					_items.append(_item_nivel(n, cfg, dinero))
			if _items.is_empty():
				_items.append(_item("tostadora", "Aún no tienes nada", "En la CHATARRERÍA sale siempre al menos una cosa de casa", "",
					func(): pass, {"puede": false, "desc": "Tostadoras, ollas exprés, un piano… y alguna vez, muy de vez en cuando, un arma de verdad.\nCómpralas en la CHATARRERÍA y aparecen aquí. Las que se usan en carrera tienen su botón: CACHARRO (en teclado V, en mando la cruceta) o ARMA."}))
	if _items.is_empty():
		_items.append(_item("s:chatarra", "Nada por aquí", "Prueba en otra sección", "", func(): pass, {"puede": false}))
	sel = clampi(sel, 0, _items.size() - 1)


## Cuántos remolques caben y, si es un vagón, lo que deja
func _texto_remolque(id: String, cfg: Dictionary) -> String:
	if not Datos.REMOLQUES.has(id):
		return ""
	var caben := Datos.caben_remolques(cfg)
	return ("\nSolo cabe un remolque. En la chatarrería hay enganches para llevar dos o hasta seis." if caben == 1 else "\nRemolques: %d de %d." % [Datos.remolques(cfg).size(), caben])


func _item_nivel(n: Dictionary, cfg: Dictionary, dinero: int) -> Dictionary:
	var id: String = n["id"]
	var niv: int = cfg["niv"][id]
	var mx: int = n["max"]
	var pips := "Nivel %d de %d" % [niv, mx]
	var extra_txt := ""
	if id == "caja":
		extra_txt = " · hasta %d km/h" % int(Datos.VEL_CAJA[mini(niv + 1, Datos.VEL_CAJA.size() - 1)])
	elif id == "deposito":
		extra_txt = " · %d L → %d L" % [int(Datos.CAPACIDAD[niv]), int(Datos.CAPACIDAD[mini(niv + 1, mx)])]
	var c := Datos.coste_nivel(id, niv)
	if n.has("fx") and mx == 1:
		# una de cada. Lo que compras es tuyo: se monta y se quita gratis cuando quieras
		var propios := Datos.niv_propios(_ranura())
		var tuya := propios.has(id)
		return _item(id, n["nombre"], "%+d kg%s" % [n["peso"], " · botón CACHARRO" if n.has("cacharro") else ""],
			"QUITAR" if niv > 0 else ("MONTAR" if tuya else "%d €" % c),
			func():
				if niv > 0:
					cfg["niv"][id] = 0
					Datos.revisa_remolques(cfg)
					_hecho("Quitada (sigue siendo tuya)")
				elif tuya or _pagar(c):
					if not propios.has(id):
						propios.append(id)
					cfg["niv"][id] = 1
					var quitadas: Array = []
					for x in Datos.excluidos(id, cfg):
						if int(cfg["niv"].get(x, 0)) > 0:
							cfg["niv"][x] = 0
							quitadas.append(str(Datos.nivel_def(x)["nombre"]))
					_hecho("¡Montada!" if quitadas.is_empty() else "¡Montada! Quitado (se guarda): " + ", ".join(quitadas)),
			{"puede": niv > 0 or tuya or dinero >= c, "desc": Datos.texto_pasaje(id) + str(n["desc"]) + ("\nVa en el TECHO: solo cabe una cosa arriba." if Datos.TECHO.has(id) else "")
				+ _texto_remolque(id, cfg),
				"previa": _previa(func(p):
					p["niv"][id] = 0 if niv > 0 else 1
					if niv == 0:
						for x in Datos.excluidos(id, p):
							p["niv"][x] = 0
					Datos.revisa_remolques(p))})
	return _item(id, n["nombre"], "%s%s · %+d kg" % [pips, extra_txt, n["peso"]],
		"MÁX" if niv >= mx else "%d €" % c,
		func():
			if niv >= mx:
				_avisar("Ya está al máximo")
			elif _pagar(c):
				cfg["niv"][id] = niv + 1
				_hecho("¡Comprado!"),
		{"puede": niv < mx and dinero >= c, "desc": n["desc"], "previa": {} if niv >= mx else _previa(func(p): p["niv"][id] = niv + 1)})


## Cómo quedaría el coche con una oferta de la chatarrería
func _previa_oferta(tipo: String, ref: String) -> Dictionary:
	var p: Dictionary = _cfg().duplicate(true)
	match tipo:
		"carroceria":
			p["carroceria"] = ref
		"ruedas":
			p["ruedas"] = ref
			p["desgaste"] = 0.0
		"nivel":
			p["niv"][ref] = 1
			for x in Datos.excluidos(ref, p):
				p["niv"][x] = 0
		"arma":
			p["arma"] = ref
		"motor":
			Datos.montar_motor({"coche": p, "inventario": {}}, ref)
		"pieza":
			var i := (p["slots"] as Array).find("")
			if i < 0:
				return {}
			p["slots"][i] = ref
		_:
			return {}
	return p


func _txt_pieza(p: Dictionary) -> String:
	var t: Array = []
	if float(p.get("aire", 0)) > 0:
		t.append("aire +%.1f" % p["aire"])
	if float(p.get("gas", 0)) > 0:
		t.append("gasolina +%.1f" % p["gas"])
	if float(p.get("pct", 0)) > 0:
		t.append("+%d %%" % int(p["pct"]))
	if float(p.get("add", 0)) > 0:
		t.append("+%d CV" % int(p["add"]))
	if float(p.get("fiab", 0)) != 0:
		t.append("fiabilidad %+d" % int(float(p["fiab"]) * 100))
	t.append("%s kg" % str(p.get("peso", 0)))
	return " · ".join(t)


func _items_motor(r: Dictionary, cfg: Dictionary) -> void:
	var m := Datos.motor(cfg["motor"])
	var pot := Datos.potencia(cfg)
	var slots: Array = cfg["slots"]
	for i in slots.size():
		var pid: String = slots[i]
		var k := i
		if pid == "":
			_items.append(_item("s:slot", "Slot %d · vacío" % (i + 1), "Toca para meter una pieza", "", func(): slot_abierto = k; sel = 0,
				{"col_icono": Color(0.7, 0.7, 0.7), "slot": i}))
		else:
			var p := Datos.pieza(pid)
			_items.append(_item(pid, "Slot %d · %s" % [i + 1, p["nombre"]], _txt_pieza(p), "cambiar", func(): slot_abierto = k; sel = 0,
				{"desc": p["desc"], "slot": i, "pieza": pid}))
	var mezcla: float = pot["mezcla"]
	var estado_mezcla := "equilibrada" if mezcla <= 1.3 and mezcla >= 0.75 else ("falta gasolina" if mezcla > 1.3 else "sobra gasolina")
	_items.append(_item("s:mezcla", "%s · %d CV" % [m["nombre"], int(round(float(pot["hp"])))], "Mezcla %.2f, %s" % [mezcla, estado_mezcla], "",
		func(): _avisar("Mezcla aire/gasolina %.2f" % mezcla),
		{"desc": "Aire %.1f / gasolina %.1f. Los turbos y admisiones solo rinden si hay inyectores que les den gasolina." % [pot["aire"], pot["gas"]]}))
	var truco := float(cfg["truco"])
	if cfg["roto"]:
		var cr := Datos.coste_reparar(cfg)
		_items.append(_item("s:reparar", "Reparar motor (ROTO: −30 %)", "Vuelve a rendir, pero el trucaje se pierde (+0 %)", "%d €" % cr,
			func():
				if _pagar(cr):
					cfg["roto"] = false
					cfg["truco"] = 0.0
					_hecho("Motor reparado"),
			{"puede": int(r["dinero"]) >= cr, "col_icono": Color(1, 0.4, 0.3), "previa": _previa(func(p): p["roto"] = false; p["truco"] = 0.0)}))
	else:
		var ct := Datos.coste_truco(truco)
		_items.append(_item("s:truco", "Trucar el motor +5 %",
			"Llevas +%d %% · riesgo %d %% → %d %%" % [int(round(truco * 100)), int(round(float(pot["riesgo"]) * 100)), int(round(float(Datos.potencia(_previa(func(p): p["truco"] = truco + 0.05))["riesgo"]) * 100))],
			"MÁX" if truco >= 0.6 else "%d €" % ct,
			func():
				if truco >= 0.6:
					_avisar("No da más de sí")
				elif _pagar(ct):
					cfg["truco"] = snappedf(truco + 0.05, 0.01)
					_hecho("Trucado +%d %%" % int(round(float(cfg["truco"]) * 100))),
			{"puede": truco < 0.6 and int(r["dinero"]) >= ct, "previa": _previa(func(p): p["truco"] = truco + 0.05),
				"desc": "Si se rompe en carrera irá un 30 % peor hasta que lo repares (y repararlo quita el trucaje)."}))
	for mo in Datos.MOTORES:
		var tuyo: bool = r["motores"].has(mo["id"])
		if not tuyo and not Datos.desbloqueado(r, mo):
			continue
		var montado: bool = cfg["motor"] == mo["id"]
		var mid: String = mo["id"]
		_items.append(_item("m:" + mid, mo["nombre"], "%d CV · %d slots · %d kg" % [mo["hp"], mo["slots"], mo["peso"]],
			"MONTADO" if montado else ("tuyo" if tuyo else "%d €" % mo["precio"]),
			func():
				if montado:
					return
				if not tuyo:
					if not _pagar(int(mo["precio"])):
						return
					r["motores"].append(mid)
				Datos.montar_motor(r, mid)
				_hecho("Motor montado (las piezas que no caben van al inventario)"),
			{"puede": montado or tuyo or int(r["dinero"]) >= int(mo["precio"]), "desc": mo["desc"],
				"previa": {} if montado else _previa(func(p):
					var tmp := {"coche": p, "inventario": {}}
					Datos.montar_motor(tmp, mid))}))


func _items_slot(r: Dictionary, cfg: Dictionary) -> void:
	var slots: Array = cfg["slots"]
	if slot_abierto >= slots.size():
		slot_abierto = -1
		return
	var actual: String = slots[slot_abierto]
	var k := slot_abierto
	_items.append(_item("volver", "Volver al motor", "Slot %d" % (k + 1), "", func(): slot_abierto = -1; sel = 0, {"col_icono": Color.WHITE}))
	if actual != "":
		_items.append(_item("s:quitar", "Vaciar slot (%s)" % Datos.pieza(actual)["nombre"], "Vuelve al inventario", "",
			func():
				Datos.guardar_pieza(r, actual)
				slots[k] = ""
				_hecho("Pieza al inventario"),
			{"previa": _previa(func(p): p["slots"][k] = "")}))
	var inv: Dictionary = r["inventario"]
	for p in Datos.PIEZAS:
		var pid: String = p["id"]
		var tengo := int(inv.get(pid, 0))
		if tengo <= 0 and not Datos.desbloqueado(r, p):
			continue
		_items.append(_item(pid, p["nombre"], _txt_pieza(p), ("tienes %d" % tengo) if tengo > 0 else "%d €" % p["precio"],
			func():
				if not Datos.sacar_pieza(r, pid):
					if not _pagar(int(p["precio"])):
						return
				if slots[k] != "":
					Datos.guardar_pieza(r, slots[k])
				slots[k] = pid
				_hecho("%s en el slot %d" % [p["nombre"], k + 1]),
			{"puede": tengo > 0 or int(r["dinero"]) >= int(p["precio"]), "desc": p["desc"],
				"previa": _previa(func(pp): pp["slots"][k] = pid)}))


const CANTIDADES_DONAR := [100, 500, 1000, 5000, 10000]


func abrir_donar() -> void:
	if destinos.is_empty():
		return
	_cambiar_seccion("NEGOCIO")
	donando = true
	donar_a = int(destinos[0]) if destinos.size() == 1 else -1
	sel = 1


func _volver_donar() -> void:
	if donar_a >= 0 and destinos.size() > 1:
		donar_a = -1
	else:
		donando = false
		donar_a = -1
	sel = 0
	_scroll = 0
	_seguir_sel = true


func _nom(i: int) -> String:
	var n := str(noms[i]) if i >= 0 and i < noms.size() else ""
	return n if n != "" else "J%d" % (i + 1)


func _items_donar(dinero: int) -> void:
	_items.append(_item("volver", "Volver", "Elige a quién" if donar_a < 0 else "Donar a %s" % _nom(donar_a), "", _volver_donar, {"col_icono": Color.WHITE}))
	if donar_a < 0:
		for d in destinos:
			var a := int(d)
			_items.append(_item("s:donar", "Donar a %s" % _nom(a), "Elige cuánto dinero le mandas", "elegir",
				func():
					donar_a = a
					sel = 1,
				{"nav": true, "col_icono": Datos.COLORES[a % Datos.COLORES.size()]}))
		return
	var lista: Array = CANTIDADES_DONAR.duplicate()
	if dinero > 0 and not lista.has(dinero):
		lista.append(dinero)
	for c in lista:
		var cant := int(c)
		_items.append(_item("s:dinero", "Todo lo que tienes" if cant == dinero and not CANTIDADES_DONAR.has(cant) else "%s €" % _miles(cant),
			"Se lo das a %s y se te resta a ti" % _nom(donar_a), "%d €" % cant,
			func():
				if int(_ranura()["dinero"]) < cant:
					_avisar("No te llega la pasta")
				else:
					dona.emit(donar_a, cant),
			{"puede": dinero >= cant, "verbo": "DONAR", "col_icono": Color(1.0, 0.82, 0.25),
				"desc": "El dinero pasa de tu bolsillo al de %s. No se puede deshacer." % _nom(donar_a)}))


func _cambiar_seccion(s: String) -> void:
	_items_t = 0.0
	donando = false
	donar_a = -1
	seccion = s
	grande = true
	sel = 0
	_ir_a_lo_mio = true
	slot_abierto = -1
	_scroll = 0
	_seguir_sel = true
	_confirmar_t = 0.0


func _activar(i: int) -> void:
	if i < 0 or i >= _items.size():
		return
	var a: Callable = _items[i]["accion"]
	var clave: String = _items[i]["icono"]
	var donde := "%s|%d|%s|%d" % [seccion, slot_abierto, donando, donar_a]
	a.call()
	_construir_items()
	# al comprar, la lista se reordena: sigue elegida la misma pieza (si no, un segundo toque compraría otra)
	if donde == "%s|%d|%s|%d" % [seccion, slot_abierto, donando, donar_a] and (sel >= _items.size() or _items[sel]["icono"] != clave):
		for k in _items.size():
			if _items[k]["icono"] == clave:
				sel = k
				_seguir_sel = true
				break
	_items_t = 1.0


func _vender_garrafa() -> void:
	var garr: Array = _cfg()["garrafas"]
	if garr.is_empty():
		_avisar("No tienes garrafas")
		return
	var menor := 0
	for k in garr.size():
		if float(garr[k]) < float(garr[menor]):
			menor = k
	var dev := int(float(garr[menor]) * 1.2)
	_ranura()["dinero"] = int(_ranura()["dinero"]) + dev
	garr.remove_at(menor)
	_hecho("Vendida (+%d €)" % dev)


# ------------------------------------------------------------------ entrada

func _process(dt: float) -> void:
	if not visible:
		return
	_t += dt
	if mapas:          # con la lista abierta, los botones son suyos
		_mueve_mapas()
		return
	var secs := _secciones_visibles()
	if not secs.has(seccion):
		seccion = secs[0]
	# la lista de piezas se rehace al cambiar algo (y cada poco, por si otro jugador compra en la chatarrería)
	_items_t -= dt
	if _items_t <= 0.0 or _items.is_empty():
		_items_t = 1.0
		_construir_items()
		_marcar_lo_mio()
		_clave_dibujo = ""
	var si := secs.find(seccion)
	var sel_antes := sel
	# LB/RB cambian de sección siempre; izq/der también, salvo en la bahía, donde saltan de columna
	if Entrada.pulsado(dispositivo, "repostar"):
		_cambiar_seccion(secs[(si - 1 + secs.size()) % secs.size()])
	if Entrada.pulsado(dispositivo, "arma"):
		_cambiar_seccion(secs[(si + 1) % secs.size()])
	for lado in ["izq", "der"]:
		if Entrada.pulsado(dispositivo, lado):
			var dx := 1 if lado == "der" else -1
			if grande and (sel % _cols_g) + dx >= 0 and (sel % _cols_g) + dx < _cols_g and sel + dx < _items.size():
				sel += dx
			elif grande or not _saltar_columna(lado == "der"):
				_cambiar_seccion(secs[(si + (1 if lado == "der" else -1) + secs.size()) % secs.size()])
	if grande and _cols_g > 1:
		if Entrada.pulsado(dispositivo, "arriba"):
			sel = maxi(0, sel - _cols_g) if sel >= _cols_g else _items.size() - 1
		if Entrada.pulsado(dispositivo, "abajo"):
			sel = mini(_items.size() - 1, sel + _cols_g) if sel < _items.size() - 1 else 0
	else:
		if Entrada.pulsado(dispositivo, "arriba"):
			sel = (sel - 1 + _items.size()) % _items.size()
		if Entrada.pulsado(dispositivo, "abajo"):
			sel = (sel + 1) % _items.size()
	if sel != sel_antes:
		_seguir_sel = true
		_confirmar_t = 0.0
	if Entrada.pulsado(dispositivo, "atras"):
		if _confirmar_t > 0.0:
			_confirmar_t = 0.0
		elif slot_abierto >= 0:
			slot_abierto = -1
			sel = 0
		elif donando:
			_volver_donar()
		elif listo:
			listo = false
		elif _items[sel].get("garrafa", false):
			_vender_garrafa()
		elif grande:
			grande = false
	if Entrada.pulsado(dispositivo, "aceptar"):
		_comprar()
	if Entrada.pulsado(dispositivo, "motor"):
		listo = not listo
	if _confirmar_t > 0.0:
		_confirmar_t -= dt
	if _mensaje_t > 0.0:
		_mensaje_t -= dt
	_mover_taller(dt)
	var cd := "%s|%d|%d|%d|%s|%d|%s|%s|%s" % [seccion, slot_abierto, sel, _scroll, listo, donar_a, _confirmar_t > 0.0, size, grande]
	if cd != _clave_dibujo or _mensaje_t > 0.0:
		_clave_dibujo = cd
		lienzo.queue_redraw()
	viva.queue_redraw()


## Le dice al taller qué coche enseñar (con la pieza elegida ya puesta) y hacia dónde mirar
func _mover_taller(dt: float) -> void:
	if taller == null or _items.is_empty():
		return
	var it: Dictionary = _items[clampi(sel, 0, _items.size() - 1)]
	var pv: Dictionary = it.get("previa", {})
	# espera un pelín antes de montarla: así pasar deprisa por la lista no da tirones
	var clave := "%s|%d|%s|%s" % [seccion, slot_abierto, it["icono"], it["nombre"]]
	if clave != _clave_sel:
		_clave_sel = clave
		_espera_sel = 0.12
	_espera_sel -= dt
	if _espera_sel > 0.0:
		return
	# si ya la lleva puesta se enseña puesta (los números de la derecha dicen qué pasa si la quita)
	var c := pv if not pv.is_empty() and it["precio"] != "QUITAR" else _cfg()
	taller.poner(c)
	taller.modo_motor = seccion == "MOTOR"
	if taller.modo_motor:
		taller.poner_motor(str(c["motor"]))
	if _r_coche.size.x > 1.0:
		taller.hueco = _r_coche
	if clave != _clave_vista:
		_clave_vista = clave
		var id := str(it.get("ve", it["icono"]))
		var sec := seccion
		if seccion == "CHATARRERÍA":
			sec = "RUEDAS" if id.begins_with("r:") or str(it["icono"]).begins_with("r:") else str(Datos.nivel_def(id).get("sec", "")) if Datos.NIVELES.any(func(n): return n["id"] == id) else ""
		taller.enfocar(sec, id)


## Toque o clic en coordenadas de esta vista (lo manda Main)
func pulsar(p: Vector2) -> void:
	Son.ui("clic", 0.5)
	if mapas:
		for i in _r_mapas.size():
			if (_r_mapas[i] as Rect2).has_point(p):
				_elige_mapa(i)
				return
		_cierra_mapas()          # la equis o fuera de las tarjetas
		return
	for q in _r_secciones:
		if (q[0] as Rect2).has_point(p):
			_cambiar_seccion(q[1])
			return
	if _r_donar.has_point(p):
		abrir_donar()
		return
	if _r_luz.has_point(p):
		ModeloCoche.poner_estilo(ModeloCoche.estilo + 1)
		Datos.guardar_ajustes()
		_clave_dibujo = ""
		return
	if _r_pista.has_point(p):
		_abrir_mapas()
		return
	if _r_limpio.has_point(p):
		_cfg()["limpio"] = not bool(_cfg().get("limpio", false))
		_hecho("Coche limpio: lo de encima no se ve, pero sigue funcionando" if _cfg()["limpio"] else "Se ve todo lo que llevas puesto")
		return
	if _r_listo.has_point(p):
		listo = not listo
		return
	if _r_ver.has_point(p) or (grande and _r_coche.has_point(p)):
		grande = not grande
		_scroll = 0
		_seguir_sel = true
		return
	# las etiquetas que apuntan al coche abren su pestaña
	for q in _r_etiquetas:
		if (q[0] as Rect2).has_point(p):
			_cambiar_seccion(q[1])
			return
	if _r_comprar.has_point(p):
		_comprar()
		return
	if _r_arriba.has_point(p):
		_scroll = maxi(0, _scroll - 1)
		_seguir_sel = false
		return
	if _r_abajo.has_point(p):
		_scroll += 1
		_seguir_sel = false
		return
	for q in _r_tarjetas:
		if (q[0] as Rect2).has_point(p):
			var idx := int(q[1])
			var it: Dictionary = _items[idx]
			var navegar: bool = it.has("slot") or it.has("nav") or it["icono"] == "volver"
			if sel != idx:
				_confirmar_t = 0.0
			if navegar:
				sel = idx
				_activar(idx)
			elif sel == idx and not _es_compra(it):
				_activar(idx)
			else:
				sel = idx
			return


## Dedo: al soltar sin moverse es un toque; sobre la lista la desplaza y sobre el coche lo gira
func tocar(p: Vector2) -> void:
	_toque_ini = p
	_toque_ult = p
	_arrastrando = false
	_scroll_ini = _scroll


func mover(p: Vector2) -> void:
	if mapas:
		return
	var d := p - _toque_ini
	if not _arrastrando and d.length() > 14.0 * e:
		_arrastra_coche = _r_coche.has_point(_toque_ini) and not _r_zona.has_point(_toque_ini)
		_arrastrando = _arrastra_coche or _r_zona.has_point(_toque_ini)
	if _arrastrando and _arrastra_coche:
		if taller:
			taller.arrastrar(p.x - _toque_ult.x, p.y - _toque_ult.y)
	elif _arrastrando and _paso_fila > 1.0:
		_scroll = maxi(0, _scroll_ini - int(round(d.y / _paso_fila)))
		_seguir_sel = false
	_toque_ult = p


func soltar(p: Vector2) -> void:
	if not _arrastrando:
		pulsar(p)
	_arrastrando = false


func _mapa_puesto() -> int:
	if carrera.terreno.tumba != null:
		var tu = carrera.terreno.tumba
		return 10 if tu.es_dakar else 9 if tu.es_autopista else 8 if tu.es_recta else 7 if tu.es_marea else 6 if tu.es_momia else 5
	if carrera.terreno.neon:
		return 2
	if carrera.terreno.costa:
		return int({Clima.Tipo.RUTA: 3, Clima.Tipo.CIUDAD: 4}.get(carrera.clima.tipo, 1))
	return 0


func _abrir_mapas() -> void:
	if not puede_mapa:
		_avisar("La pista la elige quien ha creado la partida")
		return
	mapas = true
	_mapa_sel = _mapa_puesto()
	if _t_mapas == null:
		_t_mapas = load("res://texturas/mapas_mini.png")
	lienzo.queue_redraw()


func _cierra_mapas() -> void:
	mapas = false
	_r_mapas.clear()
	_clave_dibujo = ""
	lienzo.queue_redraw()


func _elige_mapa(i: int) -> void:
	var otro := i != _mapa_puesto()
	_cierra_mapas()
	if otro:          # el que ya está puesto no se carga otra vez
		pide_pista.emit(i)


func _mueve_mapas() -> void:
	var antes := _mapa_sel
	if Entrada.pulsado(dispositivo, "izq"):
		_mapa_sel = _mapa_sel - 1 if _mapa_sel % MC > 0 else _mapa_sel
	if Entrada.pulsado(dispositivo, "der"):
		_mapa_sel = mini(_mapa_sel + 1, MAPAS.size() - 1) if _mapa_sel % MC < MC - 1 else _mapa_sel
	if Entrada.pulsado(dispositivo, "arriba"):
		_mapa_sel = maxi(_mapa_sel % MC, _mapa_sel - MC)
	if Entrada.pulsado(dispositivo, "abajo"):
		_mapa_sel = _mapa_sel + MC if _mapa_sel + MC < MAPAS.size() else _mapa_sel
	if _mapa_sel != antes:
		Son.ui("clic", 0.4)
		lienzo.queue_redraw()
	if Entrada.pulsado(dispositivo, "atras"):
		_cierra_mapas()
	elif Entrada.pulsado(dispositivo, "aceptar"):
		_elige_mapa(_mapa_sel)


func _pintar_mapas() -> void:
	if not mapas:
		return
	var s := size
	lienzo.draw_rect(Rect2(Vector2.ZERO, s), Color(0.01, 0.012, 0.02, 0.90))
	var m := 14.0 * e
	var cab := 50.0 * e
	_txt_en(Rect2(m * 1.4, m * 0.5, s.x * 0.8, cab), "¿DÓNDE SE CORRE LA PRÓXIMA?", 24, Color(1.0, 0.80, 0.35))
	_r_mapas_x = Rect2(s.x - m - cab * 1.1, m * 0.7, cab * 1.1, cab * 0.9)
	_caja(_r_mapas_x, Color(0.30, 0.08, 0.08), Color(1.0, 0.45, 0.40), 7.0, 1.5)
	var x0 := _r_mapas_x.get_center()
	for q in [Vector2(1, 1), Vector2(1, -1)]:
		lienzo.draw_line(x0 - q * 9.0 * e, x0 + q * 9.0 * e, Color.WHITE, 3.0 * e, true)
	var hu := 10.0 * e
	var w := (s.x - m * 2.0 - hu * (MC - 1)) / MC
	var h := (s.y - cab - m * 2.0 - hu * 2.0) / 3.0
	var puesto := _mapa_puesto()
	_r_mapas.clear()
	for i in MAPAS.size():
		var r := Rect2(m + (w + hu) * (i % MC), cab + m + (h + hu) * (i / MC), w, h)
		_r_mapas.append(r)
		var col: Color = MAPAS[i][2]
		_caja(r, Color(0.05, 0.06, 0.09), col if i == _mapa_sel else Color(col.r, col.g, col.b, 0.40), 7.0, 3.0 if i == _mapa_sel else 1.5)
		var f := r.grow(-4.0 * e)
		var pie := 44.0 * e
		var foto := Rect2(f.position, Vector2(f.size.x, f.size.y - pie))
		# la foto llena su hueco sin deformarse
		var tw := _t_mapas.get_width() / float(MC)
		var th := _t_mapas.get_height() / 3.0
		var k := maxf(foto.size.x / tw, foto.size.y / th)
		var tr := foto.size / k
		lienzo.draw_texture_rect_region(_t_mapas, foto, Rect2(Vector2(tw * (i % MC), th * (i / MC)) + (Vector2(tw, th) - tr) * Vector2(0.5, 0.45), tr))
		_txt_cabe(Rect2(f.position.x + 8.0 * e, foto.end.y + 1.0 * e, f.size.x - 16.0 * e, pie * 0.52), str(MAPAS[i][0]), 17, col, HORIZONTAL_ALIGNMENT_LEFT, 0.6)
		_txt_cabe(Rect2(f.position.x + 8.0 * e, foto.end.y + pie * 0.50, f.size.x - 16.0 * e, pie * 0.46), str(MAPAS[i][1]), 12, Color(0.78, 0.82, 0.88), HORIZONTAL_ALIGNMENT_LEFT, 0.6)
		if i == puesto:
			_pildora(Rect2(f.end.x - 78.0 * e, f.position.y + 6.0 * e, 72.0 * e, 22.0 * e), "PUESTO", 12, Color(0.10, 0.62, 0.28), Color.WHITE)


func _es_compra(it: Dictionary) -> bool:
	return str(it["precio"]).ends_with("€")


func _precio(it: Dictionary) -> int:
	var s := str(it["precio"]).replace("€", "").replace(".", "").strip_edges()
	return int(s) if s.is_valid_int() else 0


## Compra con el botón (o ACEPTAR). Si cuesta más de la mitad de lo que tienes, pide confirmar.
func _comprar() -> void:
	if sel < 0 or sel >= _items.size() or _t - _t_compra < 0.35:
		return
	var it: Dictionary = _items[sel]
	if _es_compra(it) and it["puede"] and _precio(it) * 2 > int(_ranura()["dinero"]) and _confirmar_t <= 0.0:
		_confirmar_t = 2.5
		return
	_confirmar_t = 0.0
	_activar(sel)


## En la bahía, izq/der saltan entre las dos columnas de slots. Devuelve false si no aplica.
func _saltar_columna(a_der: bool) -> bool:
	if seccion != "MOTOR" or slot_abierto >= 0 or not _items[sel].has("slot"):
		return false
	var i := int(_items[sel]["slot"])
	var n := (_cfg()["slots"] as Array).size()
	var izq := int(ceil(n / 2.0))
	var destino := -1
	if a_der and i < izq and n > izq:
		destino = mini(izq + i, n - 1)
	elif not a_der and i >= izq:
		destino = mini(i - izq, izq - 1)
	else:
		return false
	for k in _items.size():
		if _items[k].has("slot") and int(_items[k]["slot"]) == destino:
			sel = k
			return true
	return false


# ------------------------------------------------------------------ utilidades de dibujo

func _num(v: float, dec := 1) -> String:
	return (("%." + str(dec) + "f") % v).replace(".", ",")


func _miles(v: int) -> String:
	var t := str(absi(v))
	var r := ""
	while t.length() > 3:
		r = "." + t.substr(t.length() - 3) + r
		t = t.substr(0, t.length() - 3)
	return ("-" if v < 0 else "") + t + r


func _fs(tam: float) -> int:
	return maxi(7, int(round(tam * e)))


func _cortar(t: String, fs: int, ancho: float) -> String:
	if ancho <= 0.0 or _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= ancho:
		return t
	var n := t.length()
	while n > 1 and _font.get_string_size(t.substr(0, n) + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > ancho:
		n -= 1
	return t.substr(0, n).strip_edges() + "…"


## Texto con su línea base en pos. Sin contorno: todo va sobre paneles oscuros lisos (el contorno emborrona lo pequeño)
func _txt(t: String, pos: Vector2, tam: float, col: Color, ancho := -1.0, alin := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var fs := _fs(tam)
	lienzo.draw_string(_font, pos, _cortar(t, fs, ancho), alin, ancho, fs, col)


## Texto centrado en vertical dentro de r
func _txt_en(r: Rect2, t: String, tam: float, col: Color, alin := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	_txt(t, Vector2(r.position.x, r.position.y + r.size.y * 0.5 + _fs(tam) * 0.36), tam, col, r.size.x, alin)


## Igual, pero si no cabe entero encoge la letra (hasta `minimo`) antes de cortar
func _txt_cabe(r: Rect2, t: String, tam: float, col: Color, alin := HORIZONTAL_ALIGNMENT_LEFT, minimo := 0.8) -> void:
	var w := _ancho(t, tam)
	_txt_en(r, t, tam * clampf(r.size.x / maxf(1.0, w) * 0.96, minimo, 1.0) if w > r.size.x else tam, col, alin)


func _ancho(t: String, tam: float) -> float:
	return _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, _fs(tam)).x


## Título de bloque con una línea fina y, si hay, un dato a la derecha
func _rotulo(pos: Vector2, ancho: float, titulo: String, derecha := "", col_der := TEXTO) -> void:
	_txt(titulo, pos, 13, GRIS)
	var xf := pos.x + _ancho(titulo, 13) + 8.0 * e
	var xd := pos.x + ancho
	if derecha != "":
		xd -= _ancho(derecha, 14) + 8.0 * e
		_txt(derecha, pos, 14, col_der, ancho, HORIZONTAL_ALIGNMENT_RIGHT)
	if xd > xf:
		lienzo.draw_line(Vector2(xf, pos.y - _fs(13) * 0.34), Vector2(xd, pos.y - _fs(13) * 0.34), Color(1, 1, 1, 0.12), maxf(1.0, e))


func _caja(r: Rect2, bg: Color, borde := Color(0, 0, 0, 0), radio := 7.0, grosor := 1.5) -> void:
	_sb.bg_color = bg
	_sb.border_color = borde
	_sb.set_border_width_all(int(maxf(1.0, grosor * e)) if borde.a > 0.0 else 0)
	_sb.set_corner_radius_all(int(radio * e))
	_sb.anti_aliasing = true
	lienzo.draw_style_box(_sb, r)


func _grad_v(r: Rect2, arriba: Color, abajo: Color) -> void:
	lienzo.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([arriba, arriba, abajo, abajo]))


func _grad_h(r: Rect2, izq: Color, der: Color) -> void:
	lienzo.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([izq, der, der, izq]))


func _icono(tipo: String, r: Rect2, col := Color.WHITE) -> void:
	Icono.pintar(lienzo, tipo, col, r)


## Azulejo claro con el icono dentro: así destacan también las piezas negras
func _azulejo(tipo: String, r: Rect2, apagado := false) -> void:
	_caja(r, Color(0.3, 0.35, 0.43) if not apagado else Color(0.17, 0.19, 0.23), Color(0, 0, 0, 0), 6.0)
	_grad_v(Rect2(r.position + Vector2(3, 2) * e, Vector2(r.size.x - 6.0 * e, r.size.y * 0.55)), Color(1, 1, 1, 0.1), Color(1, 1, 1, 0.0))
	_icono(tipo, r.grow(-2.0 * e), Color.WHITE if not apagado else Color(0.55, 0.55, 0.55))


func _pildora(r: Rect2, t: String, tam: float, fondo_c: Color, col: Color) -> void:
	_caja(r, fondo_c, Color(0, 0, 0, 0), r.size.y / e * 0.5)
	_txt_en(r, t, tam, col, HORIZONTAL_ALIGNMENT_CENTER)


func _linea_disc(a: Vector2, b: Vector2, col: Color, ancho: float, paso: float, fase: float) -> void:
	var l := a.distance_to(b)
	if l < 1.0:
		return
	var d := (b - a) / l
	var x := fposmod(fase, paso * 2.0) - paso * 2.0
	while x < l:
		var i := maxf(0.0, x)
		var f := minf(l, x + paso)
		if f > i:
			viva.draw_line(a + d * i, a + d * f, col, ancho, true)
		x += paso * 2.0


func _tele(cfg: Dictionary) -> Dictionary:
	if cfg.is_empty():
		return {}
	var k := var_to_str(cfg).hash()
	if _tele_cache.has(k):
		return _tele_cache[k]
	if _tele_cache.size() > 80:
		_tele_cache.clear()
	var t := Datos.telemetria(cfg)
	_tele_cache[k] = t
	return t


func _color_pieza(pid: String) -> Color:
	var p := Datos.pieza(pid)
	if float(p.get("aire", 0.0)) > 0.0:
		return Color(1.0, 0.6, 0.3)
	if float(p.get("gas", 0.0)) > 0.0:
		return Color(0.45, 0.72, 1.0)
	if p.get("raro", false):
		return Color(0.82, 0.56, 1.0)
	return Color(0.72, 0.88, 0.6)


# ------------------------------------------------------------------ dibujo

func _pintar() -> void:
	if _items.is_empty():
		return
	var secs := _secciones_visibles()
	var r := _ranura()
	var cfg := _cfg()
	var s := size
	e = clampf(minf(s.y / 600.0, s.x / 1040.0), 0.42, 2.2)
	var m := 8.0 * e
	sel = clampi(sel, 0, _items.size() - 1)
	var it: Dictionary = _items[sel]
	var previa: Dictionary = it.get("previa", {})
	var t := _tele(cfg)
	var tn := _tele(previa)
	_r_tarjetas.clear()
	_r_etiquetas.clear()
	_lineas.clear()
	_tubos.clear()

	# el fondo se apaga hacia los bordes: la vista se va al coche
	var osc := Color(0.012, 0.014, 0.02)
	if not grande:
		_grad_h(Rect2(0, 0, s.x * 0.26, s.y), Color(osc.r, osc.g, osc.b, 0.92), Color(osc.r, osc.g, osc.b, 0.0))
		_grad_h(Rect2(s.x * 0.52, 0, s.x * 0.48, s.y), Color(osc.r, osc.g, osc.b, 0.0), Color(osc.r, osc.g, osc.b, 0.9))
		_grad_v(Rect2(0, s.y * 0.55, s.x, s.y * 0.45), Color(osc.r, osc.g, osc.b, 0.0), Color(osc.r, osc.g, osc.b, 0.85))

	# ---- cabecera
	var hh := 46.0 * e
	lienzo.draw_rect(Rect2(0, 0, s.x, hh), Color(0.05, 0.056, 0.07, 0.97))
	var cinta := 4.0 * e
	var paso := 20.0 * e
	lienzo.draw_rect(Rect2(0, hh, s.x, cinta), Color(0.06, 0.05, 0.03))
	var xx := -paso
	while xx < s.x:
		lienzo.draw_colored_polygon(PackedVector2Array([Vector2(xx, hh + cinta), Vector2(xx + paso * 0.3, hh), Vector2(xx + paso * 0.8, hh), Vector2(xx + paso * 0.5, hh + cinta)]), Color(0.95, 0.7, 0.16))
		xx += paso
	var chip := Rect2(m, hh * 0.5 - 15.0 * e, 42.0 * e, 30.0 * e)
	_caja(chip, color.darkened(0.15), Color(0, 0, 0, 0), 5.0)
	_txt_en(chip, "J%d" % (jugador + 1), 19, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	var x := chip.end.x + 12.0 * e
	var yb := hh * 0.5 + _fs(20) * 0.36
	var c_sec: Color = Datos.COLOR_SECCION.get(seccion, Color.WHITE)
	var ruta := ["TALLER", seccion]
	if slot_abierto >= 0:
		ruta.append("SLOT %d" % (slot_abierto + 1))
	if donando:
		ruta.append("DONAR")
	for k in ruta.size():
		var trozo: String = ruta[k]
		_txt(trozo, Vector2(x, yb), 20, GRIS if k == 0 else (c_sec if k == 1 else AMBAR))
		x += _ancho(trozo, 20)
		if k < ruta.size() - 1:
			_txt("›", Vector2(x + 9.0 * e, yb), 20, Color(1, 1, 1, 0.4))
			x += 26.0 * e
	var dinero := "%s €" % _miles(int(r["dinero"]))
	var wd := _ancho(dinero, 24) + 50.0 * e
	var rd := Rect2(s.x - m - wd, hh * 0.5 - 17.0 * e, wd, 34.0 * e)
	_caja(rd, Color(0.05, 0.16, 0.08), Color(0.3, 0.75, 0.38), 6.0, 1.5)
	_icono("s:dinero", Rect2(rd.position + Vector2(5, 2) * e, Vector2(30, 30) * e))
	_txt_en(Rect2(rd.position.x + 36.0 * e, rd.position.y, rd.size.x - 44.0 * e, rd.size.y), dinero, 24, Color(0.68, 1.0, 0.68), HORIZONTAL_ALIGNMENT_RIGHT)
	_r_donar = Rect2()
	var x_der := rd.position.x
	if not destinos.is_empty():
		var wdo := _ancho("DONAR", 17) + 26.0 * e
		_r_donar = Rect2(rd.position.x - wdo - 8.0 * e, rd.position.y, wdo, rd.size.y)
		_caja(_r_donar, AMBAR, Color(1, 1, 1, 0.9) if donando else Color(0, 0, 0, 0), 6.0, 2.0)
		_txt_en(_r_donar, "DONAR", 17, TINTA, HORIZONTAL_ALIGNMENT_CENTER)
		x_der = _r_donar.position.x
	# cómo se iluminan los coches: se cambia aquí y se ve al momento
	var tl := "LUZ: " + str(ModeloCoche.LUCES[ModeloCoche.estilo])
	var wl := _ancho(tl, 14) + 22.0 * e
	_r_luz = Rect2(x_der - wl - 8.0 * e, rd.position.y + 2.0 * e, wl, rd.size.y - 4.0 * e)
	_caja(_r_luz, Color(0.36, 0.18, 0.44), Color(1, 1, 1, 0.3), 6.0, 1.0)
	_txt_en(_r_luz, tl, 14, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	x_der = _r_luz.position.x
	# el coche sin nada encima, para verlo bien (en el taller y en la carrera)
	var limpio := bool(_cfg().get("limpio", false))
	var tl2 := "COCHE LIMPIO"
	var wl2 := _ancho(tl2, 14) + 48.0 * e
	_r_limpio = Rect2(x_der - wl2 - 8.0 * e, rd.position.y + 2.0 * e, wl2, rd.size.y - 4.0 * e)
	_caja(_r_limpio, TEAL.darkened(0.55) if limpio else Color(0.13, 0.15, 0.19), TEAL if limpio else Color(1, 1, 1, 0.3), 6.0, 1.5 if limpio else 1.0)
	var pal := Rect2(_r_limpio.position.x + 8.0 * e, _r_limpio.get_center().y - 7.0 * e, 26.0 * e, 14.0 * e)
	_caja(pal, TEAL if limpio else Color(1, 1, 1, 0.22), Color(0, 0, 0, 0), 7.0)
	lienzo.draw_circle(Vector2(pal.end.x - 7.0 * e if limpio else pal.position.x + 7.0 * e, pal.get_center().y), 5.4 * e, Color.WHITE)
	_txt_en(Rect2(pal.end.x + 6.0 * e, _r_limpio.position.y, _r_limpio.end.x - pal.end.x - 8.0 * e, _r_limpio.size.y), tl2, 14, Color.WHITE)
	x_der = _r_limpio.position.x
	if carrera:
		var info := "Carrera %d · %s" % [numero, carrera.clima.nombre()]
		# la próxima pista: desierto o circuito de neón
		var nn: bool = carrera.terreno.neon
		var is_: bool = carrera.terreno.costa
		var ru: bool = carrera.clima.tipo == Clima.Tipo.RUTA
		var tu: bool = carrera.terreno.tumba != null
		var tp := ("DAKAR PURO %d/%d" % [carrera.terreno.tumba.etapa + 1, carrera.terreno.tumba.ETAPAS.size()] if tu and carrera.terreno.tumba.es_dakar else "MEDIANOCHE" if carrera.terreno.tumba.es_autopista else "LA RECTA DE AOKAWA" if carrera.terreno.tumba.es_recta else "LA GRAN OLA" if carrera.terreno.tumba.es_marea else "LA MOMIA" if carrera.terreno.tumba.es_momia else "LA TUMBA") if tu else "CIRCUITO DE NEÓN" if nn else ("RUTA AL ABISMO" if ru else "TINTALBA" if carrera.clima.tipo == Clima.Tipo.CIUDAD else ("LA ISLA" if is_ else "DESIERTO"))
		var wp := _ancho(tp, 14) + 62.0 * e
		_r_pista = Rect2(x_der - wp - 8.0 * e, rd.position.y + 2.0 * e, wp, rd.size.y - 4.0 * e)
		_caja(_r_pista, (Color(0.55, 0.24, 0.03) if carrera.terreno.tumba.es_dakar else Color(0.05, 0.16, 0.17) if carrera.terreno.tumba.es_autopista else Color(0.62, 0.12, 0.12) if carrera.terreno.tumba.es_recta else Color(0.14, 0.19, 0.23) if carrera.terreno.tumba.es_marea else Color(0.40, 0.24, 0.06) if carrera.terreno.tumba.es_momia else Color(0.05, 0.12, 0.30)) if tu else Color(0.2, 0.05, 0.34) if nn else (Color(0.04, 0.26, 0.24) if ru else Color(0.03, 0.24, 0.42) if is_ else Color(0.36, 0.2, 0.07)), Color(0.35, 0.93, 1.0) if nn else (Color(0.4, 0.95, 0.8) if ru else Color(0.35, 0.85, 1.0) if is_ else Color(1.0, 0.7, 0.3)), 6.0, 1.5)
		_txt_en(Rect2(_r_pista.position.x + 10.0 * e, _r_pista.position.y, wp, _r_pista.size.y), tp, 14, Color.WHITE)
		_txt_en(Rect2(_r_pista.end.x - 46.0 * e, _r_pista.position.y, 36.0 * e, _r_pista.size.y), "▼", 15, Color(1.0, 0.4, 0.85) if nn else Color(1.0, 0.8, 0.4), HORIZONTAL_ALIGNMENT_RIGHT)
		x_der = _r_pista.position.x
		if x_der - _ancho(info, 15) - 24.0 * e > x:
			_txt(info, Vector2(x_der - _ancho(info, 15) - 14.0 * e, hh * 0.5 + _fs(15) * 0.36), 15, GRIS)

	# ---- columnas: pestañas · coche y piezas · datos
	var y0 := hh + cinta + m
	var R := Rect2(m, y0, s.x - 2.0 * m, s.y - y0 - m)
	var cw := 178.0 * e
	var pw := clampf((R.size.x - cw - 2.0 * m) * 0.38, 372.0 * e, 440.0 * e)
	_r_ver = Rect2()
	if grande:
		# el coche se ve por una ventana arriba del panel de datos; el resto va oscuro para leer bien
		var pd := Rect2(R.end.x - pw, R.position.y, pw, R.size.y)
		var vent := Rect2(pd.position, Vector2(pw, pd.size.y * 0.36))
		var f := Color(0.022, 0.026, 0.035, 0.97)
		lienzo.draw_rect(Rect2(0, hh + cinta, vent.position.x, s.y - hh - cinta), f)
		lienzo.draw_rect(Rect2(vent.position.x, hh + cinta, s.x - vent.position.x, vent.position.y - hh - cinta), f)
		lienzo.draw_rect(Rect2(vent.end.x, vent.position.y, s.x - vent.end.x, vent.size.y), f)
		lienzo.draw_rect(Rect2(vent.position.x, vent.end.y, s.x - vent.position.x, s.y - vent.end.y), f)
		_caja(vent, Color(0, 0, 0, 0), Color(1, 1, 1, 0.22), 8.0, 1.5)
		_r_coche = vent.grow(-6.0 * e)
		if not previa.is_empty() and str(it["precio"]) != "QUITAR":
			var wq := _ancho("ASÍ QUEDARÍA", 13) + 22.0 * e
			_pildora(Rect2(vent.position + Vector2(8, 8) * e, Vector2(wq, 22.0 * e)), "ASÍ QUEDARÍA", 13, AMBAR, TINTA)
		_pintar_pestanas(secs, Rect2(R.position, Vector2(cw, R.size.y)))
		_pintar_catalogo(Rect2(R.position.x + cw + m, R.position.y, R.size.x - cw - pw - 2.0 * m, R.size.y), cfg, previa)
		_pintar_datos(Rect2(pd.position.x, vent.end.y + 6.0 * e, pw, pd.end.y - vent.end.y - 6.0 * e), it, t, tn)
		_pintar_mensaje(s, hh + cinta, m)
		return
	_pintar_pestanas(secs, Rect2(R.position, Vector2(cw, R.size.y)))
	_pintar_centro(Rect2(R.position.x + cw + m, R.position.y, R.size.x - cw - pw - 2.0 * m, R.size.y), cfg, previa)
	_pintar_datos(Rect2(R.end.x - pw, R.position.y, pw, R.size.y), it, t, tn)

	_pintar_mensaje(s, hh + cinta, m)


func _pintar_mensaje(s: Vector2, y_cab: float, m: float) -> void:
	if _mensaje_t > 0.0:
		var w := minf(_ancho(_mensaje, 20) + 44.0 * e, s.x - 2.0 * m)
		var rr := Rect2(s.x * 0.5 - w * 0.5, y_cab + 6.0 * e, w, 40.0 * e)
		var a := clampf(_mensaje_t * 3.0, 0.0, 1.0)
		_caja(rr, Color(AMBAR.r, AMBAR.g, AMBAR.b, a), Color(0, 0, 0, 0.5 * a), 20.0, 2.0)
		_txt_en(rr.grow_individual(-12.0 * e, 0, -12.0 * e, 0), _mensaje, 20, Color(TINTA.r, TINTA.g, TINTA.b, a), HORIZONTAL_ALIGNMENT_CENTER)


func _pintar_pestanas(secs: Array, col: Rect2) -> void:
	_r_secciones.clear()
	var alto_listo := 58.0 * e
	var hueco := 4.0 * e
	var bh := minf(46.0 * e, (col.size.y - alto_listo - 4.0 * e) / maxf(1.0, secs.size()))
	var y := col.position.y
	for sec in secs:
		var activo: bool = sec == seccion
		var c: Color = Datos.COLOR_SECCION.get(sec, Color.WHITE)
		var rr := Rect2(col.position.x, y, col.size.x, bh - hueco)
		_r_secciones.append([Rect2(rr.position, Vector2(rr.size.x, bh)), sec])
		_caja(rr, AMBAR if activo else Color(0.085, 0.096, 0.12, 0.94), Color(0, 0, 0, 0), 5.0)
		lienzo.draw_rect(Rect2(rr.position + Vector2(0, 4.0 * e), Vector2(4.0 * e, rr.size.y - 8.0 * e)), c if not activo else TINTA)
		var ics := minf(rr.size.y - 2.0 * e, 36.0 * e)
		_icono(_icono_seccion(sec), Rect2(rr.position.x + 8.0 * e, rr.get_center().y - ics * 0.5, ics, ics))
		var av := _aviso_seccion(sec)
		var w_av := 0.0
		if int(av[0]) > 0 or str(av[1]) != "":
			w_av = maxf(_ancho(av[1], 13) + 12.0 * e, 22.0 * e)
			var ra := Rect2(rr.end.x - w_av - 5.0 * e, rr.get_center().y - 10.0 * e, w_av, 20.0 * e)
			var ca: Color = [Color(0.26, 0.3, 0.36), AMBAR, Color(0.93, 0.2, 0.16)][int(av[0])]
			if activo:
				ca = TINTA if int(av[0]) < 2 else Color(0.8, 0.1, 0.08)
			_pildora(ra, av[1], 13, ca, Color.WHITE if int(av[0]) != 1 or activo else TINTA)
			w_av += 6.0 * e
		var xt := rr.position.x + 13.0 * e + ics
		_txt_cabe(Rect2(xt, rr.position.y, rr.end.x - xt - w_av - 3.0 * e, rr.size.y), sec, 16, TINTA if activo else TEXTO, HORIZONTAL_ALIGNMENT_LEFT, 0.7)
		y += bh
	# LISTO
	_r_listo = Rect2(col.position.x, col.end.y - alto_listo, col.size.x, alto_listo)
	var cv := Color(0.12, 0.42, 0.2) if listo else Color(0.18, 0.72, 0.31)
	_caja(_r_listo, cv, Color(0.75, 1.0, 0.78, 0.9), 7.0, 2.0)
	var tecla := _tecla_listo()
	var texto := "ESPERANDO…" if listo else "¡A CORRER!"
	if tecla != "":
		_txt_en(Rect2(_r_listo.position, Vector2(_r_listo.size.x, _r_listo.size.y * 0.74)), texto, 21, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		_txt(tecla, Vector2(_r_listo.position.x, _r_listo.end.y - 8.0 * e), 13, Color(0.88, 1, 0.88), _r_listo.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		_txt_en(_r_listo, texto, 23, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)


func _tecla_listo() -> String:
	if dispositivo == "teclado1":
		return "[F]"
	if dispositivo == "teclado2":
		return "[CTRL]"
	if dispositivo.begins_with("pad") or dispositivo.begins_with("mando") or dispositivo.is_valid_int():
		return "[Y]"
	return ""


## [nivel 0/1/2, texto] del aviso de cada pestaña: amarillo = conviene mirarlo, rojo = urgente
func _aviso_seccion(sec: String) -> Array:
	var cfg := _cfg()
	match sec:
		"RUEDAS":
			if bool(Datos.carroceria(cfg["carroceria"]).get("sin_eje", false)):
				return [0, ""]
			var d := float(cfg["desgaste"])
			return [2 if d >= 0.85 else (1 if d >= 0.6 else 0), "%d%%" % int(round(d * 100.0))]
		"MOTOR":
			if cfg["roto"]:
				return [2, "ROTO"]
			if (cfg["slots"] as Array).has(""):
				return [1, "+"]
			var mz: float = Datos.potencia(cfg)["mezcla"]
			if mz > 1.3 or mz < 0.75:
				return [1, "!"]
		"GASOLINA":
			var au := float(_tele(cfg)["autonomia"])
			if au < 60.0:
				return [2, "%ds" % int(au)]
		"CHATARRERÍA":
			var libres := 0
			for o in Datos.chatarra:
				if str(o["vendido"]) == "" and Datos.ve_chatarra(Datos.ranuras[ranura_idx], o):
					libres += 1
			if libres > 0:
				return [1, str(libres)]
	return [0, ""]


func _icono_seccion(sec: String) -> String:
	return str({"CARROCERÍA": "c:todoterreno", "MOTOR": "m:v8", "TRANSMISIÓN": "caja", "RUEDAS": "r:dakar",
		"CHASIS": "suspension", "AERO": "aleron", "GASOLINA": "s:garrafa", "CHATARRERÍA": "s:chatarra",
		"DESGUACE": "puertas", "ARMAS": "bombas", "LOCURAS": "dinosaurio", "NEGOCIO": "s:dinero", "NITRO": "nitro"}.get(sec, "s:listo"))


## Centro: arriba el coche con sus etiquetas (o el motor con sus slots), abajo las piezas para elegir y las barras
func _pintar_centro(c: Rect2, cfg: Dictionary, previa: Dictionary) -> void:
	var rb := Rect2(c.position.x, c.end.y - 46.0 * e, c.size.x, 46.0 * e)
	_pintar_barras(rb, cfg, previa)
	var bahia := seccion == "MOTOR" and slot_abierto < 0
	var puesta: bool = _items[sel]["precio"] == "QUITAR"
	var filas := 1 if bahia else 2
	var alto_t := filas * 68.0 * e - 6.0 * e
	var zona := Rect2(c.position.x, rb.position.y - 6.0 * e - alto_t, c.size.x, alto_t)
	var y1 := c.position.y
	if seccion == "MOTOR":
		_pintar_mezcla(Rect2(c.position.x, c.position.y, c.size.x, 46.0 * e), cfg, previa)
		y1 += 52.0 * e
	_r_coche = Rect2(c.position.x, y1 + 4.0 * e, c.size.x, zona.position.y - y1 - 12.0 * e)
	if bahia:
		_pintar_slots(_r_coche, cfg)
	elif seccion != "MOTOR":
		_pintar_etiquetas(_r_coche, cfg if previa.is_empty() or puesta else previa)
	if not previa.is_empty() and not puesta:
		var ta := "ASÍ QUEDARÍA"
		var wa := _ancho(ta, 14) + 26.0 * e
		_pildora(Rect2(_r_coche.get_center().x - wa * 0.5, _r_coche.end.y - 24.0 * e, wa, 24.0 * e), ta, 14, AMBAR, TINTA)
	_pintar_tarjetas(zona, bahia)
	# volver a la lista grande
	var tg := "VER TODAS LAS PIEZAS"
	var wg := _ancho(tg, 14) + 26.0 * e
	_r_ver = Rect2(_r_coche.get_center().x - wg * 0.5, y1 + 2.0 * e, wg, 30.0 * e)
	_caja(_r_ver, Color(0.1, 0.12, 0.16, 0.95), AMBAR, 6.0, 1.5)
	_txt_en(_r_ver, tg, 14, AMBAR, HORIZONTAL_ALIGNMENT_CENTER)


## Qué lleva montado, con una línea que apunta a su sitio en el coche. Tocar una etiqueta abre su pestaña.
func _pintar_etiquetas(r: Rect2, cfg: Dictionary) -> void:
	r = _junto_al_coche(r)
	var techo := ""
	var techo_id := ""
	var otras: Array = []
	for id in cfg["niv"]:
		if int(cfg["niv"][id]) <= 0:
			continue
		var d := Datos.nivel_def(id)
		if d.is_empty() or d["id"] != id:
			continue
		if id in Datos.TECHO:
			techo = str(d["nombre"])
			techo_id = id
		elif str(d.get("sec", "")) in ["LOCURAS", "ARMAS", "AERO"]:
			otras.append([id, str(d["nombre"]), str(d["sec"])])
	var t := _tele(cfg)
	var gasto := int(round(float(cfg["desgaste"]) * 100.0))
	# [pestaña, icono, texto, detalle, ancla, lado, altura 0-1]
	var lista := [
		["MOTOR", "m:" + str(cfg["motor"]), str(Datos.motor(cfg["motor"])["nombre"]), "%d CV · %d Nm" % [int(t["hp"]), int(t["par"])], "motor", 0, 0.0],
		["RUEDAS", "r:" + str(cfg["ruedas"]), str(Datos.ruedas(cfg["ruedas"])["nombre"]), "gastadas %d %%" % gasto if gasto > 0 else "sin gastar", "ruedas", 0, 1.0],
		["GASOLINA", "deposito", "%d litros" % int(round(float(t["litros"]))), "dura %d s" % int(t["autonomia"]) if float(t["autonomia"]) < 300.0 else "de sobra", "deposito", 1, 1.0]]
	if bool(Datos.carroceria(cfg["carroceria"]).get("sin_eje", false)):
		lista.remove_at(1)
	var sec_techo := str(Datos.nivel_def(techo_id).get("sec", "LOCURAS")) if techo_id != "" else "LOCURAS"
	lista.append([sec_techo, techo_id if techo_id != "" else "techo", techo if techo != "" else "Techo libre", "en el techo" if techo != "" else "cabe una cosa", "techo", 1, 0.0])
	if not otras.is_empty():
		lista.append([otras[0][2], otras[0][0], otras[0][1], "y %d cosas más" % (otras.size() - 1) if otras.size() > 2 else ("y 1 cosa más" if otras.size() == 2 else "montado"), "detras", 1, 0.5])
	var w := minf(178.0 * e, r.size.x * 0.35)
	var h := 48.0 * e
	var alto := r.size.y - h - 30.0 * e
	for q in lista:
		var izq: bool = int(q[5]) == 0
		var rr := Rect2(r.position.x if izq else r.end.x - w, r.position.y + float(q[6]) * alto, w, h)
		_r_etiquetas.append([rr, q[0]])
		var activa: bool = q[0] == seccion
		var col: Color = AMBAR if activa else Color(0.62, 0.7, 0.8)
		_lineas.append([Vector2(rr.end.x if izq else rr.position.x, rr.get_center().y), 1.0 if izq else -1.0, q[4], col, activa])
		_caja(rr, Color(0.06, 0.068, 0.085, 0.9), AMBAR if activa else Color(1, 1, 1, 0.14), 6.0, 2.0 if activa else 1.0)
		var ic := h - 10.0 * e
		_azulejo(q[1], Rect2(rr.position + Vector2(5, 5) * e, Vector2(ic, ic)))
		var xt := rr.position.x + ic + 12.0 * e
		_txt(q[2], Vector2(xt, rr.position.y + 21.0 * e), 14.5, TEXTO, rr.end.x - xt - 5.0 * e)
		_txt(q[3], Vector2(xt, rr.position.y + 39.0 * e), 13, GRIS, rr.end.x - xt - 5.0 * e)


## En pantallas muy anchas (dos jugadores) las etiquetas se quedan cerca del coche
func _junto_al_coche(r: Rect2) -> Rect2:
	var w := minf(r.size.x, maxf(r.size.y * 2.6, 560.0 * e))
	return Rect2(r.get_center().x - w * 0.5, r.position.y, w, r.size.y)


## MOTOR: el motor en su caballete y los slots a los lados, con el tubo que va de cada pieza al motor
func _pintar_slots(r: Rect2, cfg: Dictionary) -> void:
	r = _junto_al_coche(r)
	var slots: Array = cfg["slots"]
	var n := slots.size()
	var izq := int(ceil(n / 2.0))
	var tw := minf(178.0 * e, r.size.x * 0.32)
	var th := minf(60.0 * e, (r.size.y - (izq - 1) * 6.0 * e) / maxi(1, izq))
	var idx := {}
	for i in _items.size():
		if _items[i].has("slot"):
			idx[int(_items[i]["slot"])] = i
	for i in n:
		var lado := 0 if i < izq else 1
		var fila := i if lado == 0 else i - izq
		var tr := Rect2(r.position.x if lado == 0 else r.end.x - tw, r.position.y + fila * (th + 6.0 * e), tw, th)
		var pid: String = slots[i]
		var cc := _color_pieza(pid) if pid != "" else GRIS
		if pid != "":
			_tubos.append([Vector2(tr.end.x if lado == 0 else tr.position.x, tr.get_center().y), -46.0 if lado == 0 else 46.0, cc])
		var k: int = idx.get(i, -1)
		if k >= 0:
			_r_tarjetas.append([tr, k])
		var elegido := k == sel
		_caja(tr, Color(0.06, 0.068, 0.085, 0.92) if not elegido else Color(0.2, 0.16, 0.06, 0.95), AMBAR if elegido else Color(cc.r, cc.g, cc.b, 0.75 if pid != "" else 0.35), 6.0, 3.0 if elegido else 1.5)
		var ic := th - 10.0 * e
		var ri := Rect2(tr.position + Vector2(5, 5) * e, Vector2(ic, ic))
		var rt := Rect2(ri.end.x + 7.0 * e, tr.position.y, tr.end.x - ri.end.x - 12.0 * e, th)
		if pid == "":
			_icono("s:slot", ri.grow(-3.0 * e))
			_txt_en(rt, "Slot %d vacío" % (i + 1), 14.5, GRIS)
		else:
			_azulejo(pid, ri)
			var nom := str(Datos.pieza(pid)["nombre"])
			if _ancho(nom, 14.5) <= rt.size.x or not nom.contains(" ") or th < 42.0 * e:
				_txt_en(rt, nom, 14.5, TEXTO)
			else:
				# dos líneas: parte por el espacio que mejor equilibra
				var mejor := nom.find(" ")
				for j in nom.length():
					if nom[j] == " " and absi(j - nom.length() / 2) < absi(mejor - nom.length() / 2):
						mejor = j
				_txt_en(Rect2(rt.position, Vector2(rt.size.x, th * 0.54)), nom.substr(0, mejor), 14, TEXTO)
				_txt_en(Rect2(rt.position + Vector2(0, th * 0.42), Vector2(rt.size.x, th * 0.54)), nom.substr(mejor + 1), 14, TEXTO)


## Lo que se mueve: una línea de cada etiqueta a su sitio en el coche, o el flujo de cada slot al motor
func _pintar_viva() -> void:
	for q in _lineas:
		var p0: Vector2 = q[0]
		var a: Vector2 = taller.ancla(q[2])
		var col: Color = q[3]
		var si: bool = q[4]
		var linea := PackedVector2Array([p0, p0 + Vector2(14.0 * e * float(q[1]), 0), a])
		if si:
			viva.draw_polyline(linea, Color(0, 0, 0, 0.6), 5.0 * e, true)
		viva.draw_polyline(linea, Color(col.r, col.g, col.b, 1.0 if si else 0.5), (2.4 if si else 1.4) * e, true)
		viva.draw_circle(a, (6.0 if si else 4.5) * e, Color(0, 0, 0, 0.7))
		viva.draw_circle(a, (4.2 if si else 2.8) * e, col)
	if _tubos.is_empty():
		return
	var m: Vector2 = taller.ancla("caballete")
	for q in _tubos:
		var p0: Vector2 = q[0]
		var b := m + Vector2(float(q[1]) * e, (p0.y - m.y) * 0.18)
		viva.draw_line(p0, b, Color(0, 0, 0, 0.5), 7.0 * e, true)
		_linea_disc(p0, b, q[2], 3.0 * e, 8.0 * e, _t * 40.0 * e)


func _pintar_mezcla(rm: Rect2, cfg: Dictionary, previa: Dictionary) -> void:
	_caja(rm, PANEL, Color(1, 1, 1, 0.1), 6.0, 1.0)
	var pot := Datos.potencia(cfg)
	var mz: float = pot["mezcla"]
	var bien := mz >= 0.75 and mz <= 1.3
	var est := "equilibrada" if bien else ("pobre, se puede romper" if mz > 1.3 else "rica, gasta y humea")
	var x0 := rm.position.x + 12.0 * e
	var w := rm.size.x - 24.0 * e
	var yb := rm.position.y + 19.0 * e
	_txt("Gasolina %s" % _num(float(pot["gas"])), Vector2(x0, yb), 14.5, Color(0.5, 0.76, 1.0))
	_txt("Mezcla %s: %s" % [_num(mz, 2), est], Vector2(x0, yb), 14.5, VERDE if bien else (ROJO if mz > 1.3 else Color(0.5, 0.76, 1.0)), w, HORIZONTAL_ALIGNMENT_CENTER)
	_txt("Aire %s" % _num(float(pot["aire"])), Vector2(x0, yb), 14.5, Color(1, 0.66, 0.4), w, HORIZONTAL_ALIGNMENT_RIGHT)
	var barra := Rect2(x0, rm.position.y + 28.0 * e, w, 9.0 * e)
	var pos := func(v: float) -> float: return barra.position.x + barra.size.x * clampf((v - 0.4) / 1.4, 0.0, 1.0)
	_grad_h(barra, Color(0.2, 0.42, 0.78), Color(0.86, 0.32, 0.18))
	lienzo.draw_rect(Rect2(pos.call(0.75), barra.position.y, pos.call(1.3) - pos.call(0.75), barra.size.y), Color(0.24, 0.72, 0.3))
	if not previa.is_empty():
		var mzn: float = Datos.potencia(previa)["mezcla"]
		if absf(mzn - mz) > 0.005:
			lienzo.draw_rect(Rect2(pos.call(mzn) - 2.5 * e, barra.position.y - 5.0 * e, 5.0 * e, barra.size.y + 10.0 * e), AMBAR)
	lienzo.draw_rect(Rect2(pos.call(mz) - 3.0 * e, barra.position.y - 5.0 * e, 6.0 * e, barra.size.y + 10.0 * e), Color.WHITE)


## Sección en grande: toda la zona central llena de fichas (12 o más a la vez)
func _pintar_catalogo(c: Rect2, cfg: Dictionary, previa: Dictionary) -> void:
	var hc := 34.0 * e
	var y := c.position.y
	if seccion == "MOTOR":
		_pintar_mezcla(Rect2(c.position.x, y, c.size.x, 46.0 * e), cfg, previa)
		y += 52.0 * e
	var n := _items.size()
	var gap := 7.0 * e
	var zona := Rect2(c.position.x, y + hc + 4.0 * e, c.size.x, c.end.y - y - hc - 4.0 * e)
	var barra := 9.0 * e
	_cols_g = clampi(int((zona.size.x - barra) / (204.0 * e)), 1, 8)
	var filas := maxi(1, int((zona.size.y + gap) / (102.0 * e + gap)))
	var ch := (zona.size.y - gap * (filas - 1)) / filas
	# si hay pocas, fichas más grandes: la combinación que mejor llena el hueco
	var mejor := 0.0
	for cc in range(1, clampi(int(zona.size.x / (204.0 * e)), 1, 8) + 1):
		var ff := int(ceil(float(n) / cc))
		var w1 := minf((zona.size.x - gap * (cc - 1)) / cc, 330.0 * e)
		var h1 := minf((zona.size.y - gap * (ff - 1)) / ff, minf(w1 * 0.8, 236.0 * e))
		if h1 >= 102.0 * e and minf(w1, h1 * 1.7) > mejor - 12.0 * e:
			mejor = maxf(mejor, minf(w1, h1 * 1.7))
			_cols_g = cc
			filas = ff
			ch = h1
	var filas_tot := int(ceil(float(n) / _cols_g))
	if _seguir_sel:
		var fs := sel / _cols_g
		if fs < _scroll:
			_scroll = fs
		if fs >= _scroll + filas:
			_scroll = fs - filas + 1
	_scroll = clampi(_scroll, 0, maxi(0, filas_tot - filas))
	var hay_mas := filas_tot > filas
	var cw := (zona.size.x - (barra + gap if hay_mas else 0.0) - gap * (_cols_g - 1)) / _cols_g
	if mejor > 0.0:
		cw = minf(cw, 330.0 * e)
	_r_zona = zona
	_paso_fila = ch + gap

	# ---- cabecera: cuántas hay, flechas y botón de ver el coche
	var tv := "VER COCHE" if seccion != "MOTOR" else "VER MOTOR"
	var wv := _ancho(tv, 15) + 48.0 * e
	_r_ver = Rect2(c.end.x - wv, y, wv, hc - 2.0 * e)
	_caja(_r_ver, Color(0.12, 0.14, 0.18), Color(1, 1, 1, 0.25), 6.0, 1.0)
	_icono("m:" + str(cfg["motor"]) if seccion == "MOTOR" else "c:" + str(cfg["carroceria"]), Rect2(_r_ver.position + Vector2(5, 2) * e, Vector2(28, 28) * e))
	_txt_en(Rect2(_r_ver.position.x + 36.0 * e, _r_ver.position.y, wv - 42.0 * e, _r_ver.size.y), tv, 15, TEXTO)
	_r_arriba = Rect2()
	_r_abajo = Rect2()
	var x_fin := _r_ver.position.x - 8.0 * e
	if hay_mas:
		_r_abajo = Rect2(x_fin - 42.0 * e, y, 42.0 * e, hc - 2.0 * e)
		_r_arriba = Rect2(x_fin - 90.0 * e, y, 42.0 * e, hc - 2.0 * e)
		for q in [[_r_arriba, -1.0, _scroll > 0], [_r_abajo, 1.0, _scroll + filas < filas_tot]]:
			var rf: Rect2 = q[0]
			_caja(rf, Color(0.12, 0.14, 0.18), Color(1, 1, 1, 0.16), 6.0, 1.0)
			var cf := rf.get_center()
			var d: float = float(q[1]) * 6.0 * e
			lienzo.draw_colored_polygon(PackedVector2Array([cf + Vector2(-9.0 * e, -d), cf + Vector2(9.0 * e, -d), cf + Vector2(0, d)]), AMBAR if q[2] else Color(1, 1, 1, 0.16))
		x_fin = _r_arriba.position.x - 8.0 * e
	var c_sec: Color = Datos.COLOR_SECCION.get(seccion, Color.WHITE)
	lienzo.draw_rect(Rect2(c.position.x, y + 5.0 * e, 4.0 * e, hc - 12.0 * e), c_sec)
	var tit := "ELIGE PIEZA PARA EL SLOT %d" % (slot_abierto + 1) if slot_abierto >= 0 else seccion
	_txt_cabe(Rect2(c.position.x + 12.0 * e, y, x_fin - c.position.x - 14.0 * e, hc - 2.0 * e), ("%s  ·  %d" % [tit, n]) + ("  ·  LLEVAS %d" % _n_puestas if _n_puestas > 0 else ""), 18, TEXTO)

	# ---- fichas
	for f in filas:
		for k2 in _cols_g:
			var i := (_scroll + f) * _cols_g + k2
			if i >= n:
				break
			var rr := Rect2(zona.position.x + k2 * (cw + gap), zona.position.y + f * (ch + gap), cw, ch)
			_r_tarjetas.append([rr, i])
			_ficha(rr, _items[i], i == sel)
	if hay_mas:
		var rb := Rect2(zona.end.x - barra, zona.position.y, barra, zona.size.y)
		_caja(rb, Color(1, 1, 1, 0.07), Color(0, 0, 0, 0), 4.0)
		var hb := maxf(26.0 * e, rb.size.y * filas / filas_tot)
		_caja(Rect2(rb.position.x, rb.position.y + (rb.size.y - hb) * _scroll / maxf(1.0, filas_tot - filas), barra, hb), AMBAR, Color(0, 0, 0, 0), 4.0)


## Quita palabras del final hasta que quepa en esas líneas
func _recorta(t: String, fs: int, ancho: float, lineas: int) -> String:
	var tope := _font.get_height(fs) * (lineas + 0.4)
	if _font.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, ancho, fs).y <= tope:
		return t
	while t.contains(" "):
		t = t.substr(0, t.rfind(" ")).rstrip(" .,;:(")
		if _font.get_multiline_string_size(t + "…", HORIZONTAL_ALIGNMENT_LEFT, ancho, fs).y <= tope:
			break
	return t + "…"


## Ficha grande: dibujo, nombre en dos líneas, qué hace y precio
func _ficha(rr: Rect2, it: Dictionary, elegida: bool) -> void:
	var puede: bool = it["puede"]
	var pr := _precio_texto(it)
	var mia := str(pr[0]) in ["PUESTA", "PUESTO"]
	var fondo := Color(0.22, 0.17, 0.05) if elegida else (Color(0.05, 0.15, 0.145) if mia else Color(0.082, 0.094, 0.12))
	_caja(rr, fondo, AMBAR if elegida else (Color(TEAL.r, TEAL.g, TEAL.b, 0.7) if mia else Color(1, 1, 1, 0.13)), 8.0, 3.0 if elegida else 1.5)
	var p := 7.0 * e
	var alto_pie := 27.0 * e
	var alta := rr.size.y > 150.0 * e
	var ics := minf(rr.size.y - alto_pie - 2.0 * p - 2.0 * e, rr.size.x * (0.4 if not alta else 0.38))
	if alta:
		ics = minf(ics, rr.size.y * 0.5)
	var ir := Rect2(rr.position + Vector2(p, p), Vector2(ics, ics))
	_azulejo(it["icono"], ir, not puede and str(it["precio"]).begins_with("VENDIDO"))
	if str(it["nombre"]).begins_with("Color"):
		_caja(Rect2(ir.end.x - 20.0 * e, ir.end.y - 20.0 * e, 22.0 * e, 22.0 * e), it["col_icono"], Color.WHITE, 11.0, 2.0)
	var tx := ir.end.x + 8.0 * e
	var tw := rr.end.x - tx - p
	# nombre: hasta tres líneas si hacen falta
	var tam := 16.5 if not alta else 20.0
	var nom := str(it["nombre"])
	for w in nom.split(" "):
		while tam > 11.5 and _ancho(w, tam) > tw:
			tam -= 0.5
	var fs := _fs(tam)
	var al := _font.get_height(fs)
	var maxl := maxi(1, int((ics + 4.0 * e) / al))
	while tam > 11.5 and _font.get_multiline_string_size(nom, HORIZONTAL_ALIGNMENT_LEFT, tw, fs).y > al * maxl + 1.0:
		tam -= 0.5
		fs = _fs(tam)
		al = _font.get_height(fs)
		maxl = maxi(1, int((ics + 4.0 * e) / al))
	var lin := clampi(int(round(_font.get_multiline_string_size(nom, HORIZONTAL_ALIGNMENT_LEFT, tw, fs).y / al)), 1, maxl)
	lienzo.draw_multiline_string(_font, Vector2(tx, ir.position.y + _font.get_ascent(fs) + maxf(0.0, (ics - lin * al) * 0.28)), nom, HORIZONTAL_ALIGNMENT_LEFT, tw, fs, lin, TEXTO)
	if alta:
		# hay sitio: lo que hace, contado
		var dsc := str(it.get("desc", ""))
		if dsc.begins_with("VA EN") and dsc.contains("\n"):
			dsc = dsc.substr(dsc.find("\n") + 1)
		var fd := _fs(13.5)
		var ad := _font.get_height(fd)
		var hd := rr.end.y - alto_pie - 8.0 * e - ir.end.y - 5.0 * e
		var ld := int(hd / ad)
		if dsc != "" and ld > 0:
			dsc = _recorta(dsc, fd, rr.size.x - 2.0 * p, ld)
			lienzo.draw_multiline_string(_font, Vector2(rr.position.x + p, ir.end.y + 5.0 * e + _font.get_ascent(fd)), dsc, HORIZONTAL_ALIGNMENT_LEFT, rr.size.x - 2.0 * p, fd, ld, Color(0.84, 0.88, 0.93))
	# pie: lo que hace a la izquierda y el precio a la derecha
	var yp := rr.end.y - alto_pie - 4.0 * e
	var wp := 0.0
	if pr[0] != "":
		wp = minf(_ancho(pr[0], 16) + 16.0 * e, rr.size.x - 2.0 * p)
		var rp := Rect2(rr.end.x - p - wp, yp, wp, alto_pie)
		_caja(rp, pr[1], Color(0, 0, 0, 0), 5.0)
		_txt_cabe(rp.grow_individual(-4.0 * e, 0, -4.0 * e, 0), pr[0], 16, pr[2], HORIZONTAL_ALIGNMENT_CENTER)
	var wl := rr.size.x - 2.0 * p - wp - 6.0 * e
	if wl > 30.0 * e:
		_txt_cabe(Rect2(rr.position.x + p, yp, wl, alto_pie), str(it["linea"]), 13.5, GRIS, HORIZONTAL_ALIGNMENT_LEFT, 0.85)


func _pintar_tarjetas(zona: Rect2, bahia: bool) -> void:
	var lista: Array = []
	for i in _items.size():
		if bahia and _items[i].has("slot"):
			continue
		lista.append(i)
	_r_arriba = Rect2()
	_r_abajo = Rect2()
	if lista.is_empty() or zona.size.y < 30.0 * e:
		return
	var gap := 6.0 * e
	var ch := 62.0 * e
	var cols := 2 if zona.size.x > 470.0 * e else 1
	var filas := maxi(1, int(floor((zona.size.y + gap) / (ch + gap) + 0.02)))
	_r_zona = zona
	_paso_fila = ch + gap
	var pos_sel := lista.find(sel)
	if pos_sel >= 0 and _seguir_sel:
		var fila_sel := pos_sel / cols
		if fila_sel < _scroll:
			_scroll = fila_sel
		if fila_sel >= _scroll + filas:
			_scroll = fila_sel - filas + 1
	var filas_tot := int(ceil(float(lista.size()) / cols))
	_scroll = clampi(_scroll, 0, maxi(0, filas_tot - filas))
	var flecha := 40.0 * e if filas_tot > filas else 0.0
	var cw := (zona.size.x - flecha - gap * (cols - 1)) / cols
	for f in filas:
		for cc in cols:
			var k := (_scroll + f) * cols + cc
			if k >= lista.size():
				break
			var idx: int = lista[k]
			var rr := Rect2(zona.position.x + cc * (cw + gap), zona.position.y + f * (ch + gap), cw, ch)
			_r_tarjetas.append([rr, idx])
			_tarjeta(rr, _items[idx], idx == sel)
	if flecha > 0.0:
		var xa := zona.end.x - flecha + 5.0 * e
		var mitad := zona.size.y * 0.5
		_r_arriba = Rect2(xa, zona.position.y, flecha - 5.0 * e, mitad - 2.0 * e)
		_r_abajo = Rect2(xa, zona.position.y + mitad + 2.0 * e, flecha - 5.0 * e, mitad - 2.0 * e)
		for q in [[_r_arriba, -1.0, _scroll > 0], [_r_abajo, 1.0, _scroll + filas < filas_tot]]:
			var rf: Rect2 = q[0]
			_caja(rf, PANEL, Color(1, 1, 1, 0.12), 6.0, 1.0)
			var cf := rf.get_center()
			var d: float = float(q[1]) * 6.0 * e
			lienzo.draw_colored_polygon(PackedVector2Array([cf + Vector2(-9.0 * e, -d), cf + Vector2(9.0 * e, -d), cf + Vector2(0, d)]), AMBAR if q[2] else Color(1, 1, 1, 0.16))


func _tarjeta(rr: Rect2, it: Dictionary, elegida: bool) -> void:
	var puede: bool = it["puede"]
	_caja(rr, Color(0.2, 0.16, 0.06, 0.97) if elegida else PANEL, AMBAR if elegida else Color(1, 1, 1, 0.12), 7.0, 3.0 if elegida else 1.0)
	var ics := rr.size.y - 12.0 * e
	var ir := Rect2(rr.position + Vector2(6, 6) * e, Vector2(ics, ics))
	_azulejo(it["icono"], ir, not puede and str(it["precio"]).begins_with("VENDIDO"))
	if str(it["nombre"]).begins_with("Color"):
		# muestra del color que lleva
		_caja(Rect2(ir.end.x - 18.0 * e, ir.end.y - 18.0 * e, 20.0 * e, 20.0 * e), it["col_icono"], Color.WHITE, 10.0, 2.0)
	var tx := ir.end.x + 9.0 * e
	var tw := rr.end.x - tx - 8.0 * e
	var pr := _precio_texto(it)
	var wp := 0.0
	var chica := rr.size.x < 270.0 * e
	if pr[0] != "":
		wp = minf(_ancho(pr[0], 16) + 16.0 * e, tw * (1.0 if chica else 0.6))
		var rp := Rect2(tx if chica else rr.end.x - 7.0 * e - wp, rr.position.y + (32.0 if chica else 7.0) * e, wp, 24.0 * e)
		_caja(rp, pr[1], Color(0, 0, 0, 0), 5.0)
		_txt_en(rp, pr[0], 16, pr[2], HORIZONTAL_ALIGNMENT_CENTER)
		wp += 6.0 * e
	if chica:
		# tarjeta estrecha (pantallas 16:9): el nombre entero arriba y el precio debajo; el resto, en el panel
		_txt_cabe(Rect2(tx, rr.position.y + 4.0 * e, tw, 26.0 * e), str(it["nombre"]), 16.5, TEXTO, HORIZONTAL_ALIGNMENT_LEFT, 0.72)
		return
	_txt_cabe(Rect2(tx, rr.position.y + 5.0 * e, tw - wp, 28.0 * e), str(it["nombre"]), 17, TEXTO)
	_txt_cabe(Rect2(tx, rr.position.y + 33.0 * e, tw, 22.0 * e), str(it["linea"]), 14, GRIS)


## Etiqueta del precio de una pieza: [texto, fondo, color]. Verde = te llega · rojo = no te llega · azul = ya es tuya
func _precio_texto(it: Dictionary) -> Array:
	var p := str(it["precio"])
	if p == "":
		return ["", Color(), Color()]
	if p.ends_with("€"):
		p = "%s €" % _miles(_precio(it))
		return [p, Color(0.08, 0.27, 0.13), Color(0.72, 1.0, 0.72)] if it["puede"] else [p, Color(0.3, 0.09, 0.08), Color(1.0, 0.68, 0.62)]
	var u := p.to_upper()
	if u in ["MONTADO", "MONTADA", "QUITAR"]:
		return ["PUESTA" if u != "MONTADO" else "PUESTO", TEAL, TINTA]
	if u.begins_with("VENDIDO"):
		return [u, Color(0.25, 0.25, 0.27), Color(0.75, 0.75, 0.78)]
	if u in ["TUYO", "TUYA", "MONTAR", "GRATIS"] or u.begins_with("TIENES"):
		return ["TUYO" if u in ["TUYO", "MONTAR"] else u, Color(0.1, 0.24, 0.42), Color(0.7, 0.88, 1.0)]
	return [u, Color(0.2, 0.23, 0.28), TEXTO]


func _pintar_barras(rb: Rect2, cfg: Dictionary, previa: Dictionary) -> void:
	_caja(rb, PANEL, Color(1, 1, 1, 0.1), 6.0, 1.0)
	var act := Datos.barras(cfg)
	var nue := Datos.barras(previa) if not previa.is_empty() else act
	var n := act.size()
	var w := (rb.size.x - 14.0 * e) / n
	var tam := 14.0 * clampf((w - 9.0 * e) / _ancho("Estabilidad", 14) * 0.98, 0.7, 1.0)      # todos los nombres del mismo tamaño
	for i in n:
		var x := rb.position.x + 9.0 * e + i * w
		var a: float = act[i][1]
		var b: float = nue[i][1]
		var cambia := absf(b - a) > 0.002
		_txt_cabe(Rect2(x, rb.position.y + 5.0 * e, w - 9.0 * e, 19.0 * e), str(act[i][0]).replace("Potencia/peso", "Pot./peso"), tam, (VERDE if b > a else ROJO) if cambia else TEXTO)
		var br := Rect2(x, rb.position.y + 28.0 * e, w - 11.0 * e, 9.0 * e)
		lienzo.draw_rect(br, Color(1, 1, 1, 0.1))
		lienzo.draw_rect(Rect2(br.position, Vector2(br.size.x * minf(a, b), br.size.y)), Color(0.72, 0.79, 0.88))
		if cambia:
			lienzo.draw_rect(Rect2(br.position.x + br.size.x * minf(a, b), br.position.y, maxf(2.0 * e, br.size.x * absf(b - a)), br.size.y), VERDE if b > a else ROJO)


# ------------------------------------------------------------------ panel de datos

func _pintar_datos(P: Rect2, it: Dictionary, t: Dictionary, tn: Dictionary) -> void:
	var hay := not tn.is_empty()
	_caja(P, PANEL, Color(1, 1, 1, 0.12), 8.0, 1.0)
	var x := P.position.x + 12.0 * e
	var w := P.size.x - 24.0 * e
	var y := P.position.y + 10.0 * e
	var alto_boton := 54.0 * e
	var fin := P.end.y - 10.0 * e - alto_boton - 8.0 * e

	# ---- pieza elegida: foto, nombre y qué hace
	var ics := 58.0 * e
	_azulejo(it["icono"], Rect2(x, y, ics, ics))
	var xt := x + ics + 10.0 * e
	_txt_cabe(Rect2(xt, y + 2.0 * e, w - ics - 10.0 * e, 28.0 * e), str(it["nombre"]), 20, Color.WHITE)
	_txt_cabe(Rect2(xt, y + 31.0 * e, w - ics - 10.0 * e, 22.0 * e), str(it["linea"]), 14.5, GRIS)
	y += ics + 8.0 * e
	var dsc := str(it.get("desc", ""))
	if dsc != "":
		var fs_d := _fs(14.5)
		var alto_l := _font.get_height(fs_d)
		# que siempre quepan los seis datos de debajo
		var hueco := fin - y - 2.0 * 47.0 * e - 22.0 * e
		var caben := clampi(int(hueco / alto_l), 1, 7)
		if _font.get_multiline_string_size(dsc, HORIZONTAL_ALIGNMENT_LEFT, w, fs_d).y > alto_l * (caben + 0.1):
			# no cabe: letra un poco más pequeña y sin gastar un renglón en decir dónde va
			if dsc.begins_with("VA EN: CARROCERÍA"):
				dsc = dsc.substr(dsc.find("\n") + 1)
			fs_d = _fs(13.0)
			alto_l = _font.get_height(fs_d)
			caben = clampi(int(hueco / alto_l), 1, 8)
		dsc = _recorta(dsc, fs_d, w, caben)
		var lin := clampi(int(ceil(_font.get_multiline_string_size(dsc, HORIZONTAL_ALIGNMENT_LEFT, w, fs_d).y / alto_l - 0.1)), 1, caben)
		lienzo.draw_multiline_string(_font, Vector2(x, y + _font.get_ascent(fs_d)), dsc, HORIZONTAL_ALIGNMENT_LEFT, w, fs_d, lin, Color(0.88, 0.91, 0.95))
		y += lin * alto_l + 8.0 * e

	# ---- seis datos grandes, con lo que cambiaría
	var a0 := _arranque(t)
	var a1 := _arranque(tn) if hay else a0
	if str(a0[0]) != str(a1[0]):
		a1 = a0
	var datos := [["Punta km/h", float(t["top_kmh"]), float(tn.get("top_kmh", t["top_kmh"])), true, 0],
		["Potencia CV", float(t["hp"]), float(tn.get("hp", t["hp"])), true, 0],
		["Par Nm", float(t["par"]), float(tn.get("par", t["par"])), true, 0],
		["%s km/h, s" % a0[0], float(a0[1]), float(a1[1]), false, 1],
		["Peso kg", float(t["masa"]), float(tn.get("masa", t["masa"])), false, 0],
		["Gasolina, s", float(t["autonomia"]), float(tn.get("autonomia", t["autonomia"])), true, 0]]
	var g := 6.0 * e
	var dw := (w - 2.0 * g) / 3.0
	var dh := 47.0 * e
	for i in 6:
		var d: Array = datos[i]
		var dr := Rect2(x + (i % 3) * (dw + g), y + (i / 3) * (dh + g), dw, dh)
		var dec := int(d[4])
		var dif := float(d[2]) - float(d[1])
		var cambia := absf(dif) >= (0.05 if dec > 0 else 0.5) and float(d[1]) >= 0.0 and float(d[2]) >= 0.0
		var bueno := (dif > 0.0) == bool(d[3])
		_caja(dr, Color(0.12, 0.135, 0.165) if not cambia else (Color(0.08, 0.23, 0.12) if bueno else Color(0.27, 0.09, 0.08)), Color(0, 0, 0, 0), 5.0)
		_txt(d[0], Vector2(dr.position.x + 8.0 * e, dr.position.y + 17.0 * e), 13, GRIS, dw - 12.0 * e)
		var va := "—" if float(d[1]) < 0.0 else (_num(float(d[1]), 1) if dec > 0 else _miles(int(round(float(d[1])))))
		var tv := 21.0 * (minf(1.0, dw * 0.52 / maxf(1.0, _ancho(va, 21))) if cambia else 1.0)
		_txt(va, Vector2(dr.position.x + 8.0 * e, dr.position.y + 39.0 * e), tv, Color.WHITE)
		if cambia:
			var vn := ("+" if dif > 0.0 else "−") + (_num(absf(dif), 1) if dec > 0 else _miles(int(round(absf(dif)))))
			var libre := dw - 20.0 * e - _ancho(va, tv)
			_txt(vn, Vector2(dr.position.x, dr.position.y + 39.0 * e), clampf(16.0 * libre / maxf(1.0, _ancho(vn, 16)), 10.5, 16.0), VERDE if bueno else ROJO, dw - 8.0 * e, HORIZONTAL_ALIGNMENT_RIGHT)
	y += 2.0 * dh + g + 8.0 * e

	# ---- un aviso, si lo hay
	var aviso := ""
	var c_av := AMBAR
	var riesgo := float(t["riesgo"])
	var riesgo_n := float(tn.get("riesgo", riesgo))
	if absf(riesgo_n - riesgo) >= 0.005:
		aviso = "Riesgo de romper el motor: %d %% → %d %%" % [int(round(riesgo * 100.0)), int(round(riesgo_n * 100.0))]
		c_av = VERDE if riesgo_n < riesgo else ROJO
	elif bool(t.get("limita_caja", false)):
		aviso = "La caja limita la punta: súbela en TRANSMISIÓN"
	if aviso != "":
		_txt_cabe(Rect2(x, y - 2.0 * e, w, 20.0 * e), aviso, 14, c_av)
		y += 22.0 * e

	# ---- gráficas, con el sitio que quede (si falta, se quita primero la curva)
	var alto_gas := 47.0 * e
	var libre := fin - y
	if libre > alto_gas:
		_pintar_consumo(Rect2(x, fin - alto_gas, w, alto_gas), t, tn)
		libre -= alto_gas + 8.0 * e
		var filas := int(ceil((t["marchas"] as Array).size() / 2.0))
		var alto_mar := minf((20.0 + filas * 17.5) * e, libre)
		var alto_curva := libre - alto_mar - 8.0 * e
		if alto_curva <= 62.0 * e:
			alto_mar = minf((20.0 + filas * 23.0) * e, libre)
		if alto_curva > 62.0 * e:
			_pintar_curva(Rect2(x, y, w, alto_curva), t, tn)
			y += alto_curva + 8.0 * e
		if alto_mar > (20.0 + filas * 13.0) * e:
			_pintar_marchas(Rect2(x, y, w, alto_mar), t, tn)
	_boton_comprar(Rect2(x, P.end.y - 10.0 * e - alto_boton, w, alto_boton), it)


## Botón grande: el color dice qué hace (ámbar compra · azul monta · gris oscuro quita · rojo no te llega)
func _boton_comprar(r: Rect2, it: Dictionary) -> void:
	_r_comprar = r
	var p := str(it["precio"])
	var u := p.to_upper()
	var texto := ""
	var fondo_b := AMBAR
	var col := TINTA
	if p.ends_with("€"):
		var falta := _precio(it) - int(_ranura()["dinero"])
		texto = "%s · %s €" % [str(it.get("verbo", "COMPRAR")), _miles(_precio(it))]
		if not it["puede"]:
			fondo_b = Color(0.34, 0.1, 0.09)
			col = Color(1.0, 0.76, 0.7)
			if falta > 0:
				texto = "TE FALTAN %s €" % _miles(falta)
			else:
				texto = "AHORA NO SE PUEDE"
	elif u in ["MONTADO", "MONTADA"]:
		texto = "YA LO LLEVAS PUESTO" if str(it["icono"]).begins_with("m:") or str(it["icono"]).begins_with("c:") else "QUITAR"
		fondo_b = Color(0.2, 0.24, 0.3)
		col = TEXTO
	elif u == "QUITAR":
		texto = "QUITAR"
		fondo_b = Color(0.3, 0.36, 0.45)
		col = Color.WHITE
	elif u in ["TUYO", "TUYA", "MONTAR", "GRATIS"] or u.begins_with("TIENES"):
		texto = "MONTAR" if str(it["precio"]) != "gratis" else "HACERLO GRATIS"
		if u.begins_with("TIENES"):
			texto = "MONTAR (%s)" % p
		fondo_b = Color(0.32, 0.68, 1.0)
	elif u == "CAMBIAR":
		texto = "CAMBIAR PIEZA"
	elif u == "QUITADO":
		texto = "VOLVER A PONER"
		fondo_b = Color(0.32, 0.68, 1.0)
	elif u.begins_with("VENDIDO") or u in ["COMPRADO", "MÁX", "MÁXIMO"]:
		texto = "YA ESTÁ AL MÁXIMO" if u.begins_with("MÁX") else u
		fondo_b = Color(0.2, 0.24, 0.3)
		col = GRIS
	elif it.has("nav"):
		texto = "ELEGIR"
	elif it.has("slot"):
		texto = "METER UNA PIEZA"
	else:
		texto = "ACEPTAR" if it["puede"] else "—"
		if not it["puede"]:
			fondo_b = Color(0.2, 0.24, 0.3)
			col = GRIS
	if _confirmar_t > 0.0:
		texto = "¿SEGURO? TOCA OTRA VEZ"
		fondo_b = Color(1.0, 0.5, 0.2)
		col = TINTA
	_caja(r, fondo_b, Color(1, 1, 1, 0.25), 7.0, 1.5)
	_txt_cabe(r.grow_individual(-8.0 * e, 0, -8.0 * e, 0), texto, 22, col, HORIZONTAL_ALIGNMENT_CENTER)


## Aceleración que tiene sentido para este coche: 0-100, 0-50 o 0 hasta casi su punta
func _arranque(t: Dictionary) -> Array:
	var top := float(t["top_kmh"])
	if top >= 105.0:
		return ["0-100", float(t["t100"])]
	if top >= 55.0:
		return ["0-50", float(t["t50"])]
	return ["0-%d" % int(float(t["v90"])), float(t["t90"])]


## Par (azul) y potencia (ámbar) por vueltas. Con una pieza elegida, lo de ahora queda fino y apagado
func _pintar_curva(r: Rect2, t: Dictionary, tn: Dictionary) -> void:
	var hay := not tn.is_empty()
	var yb := r.position.y + 12.0 * e
	_txt("Curva del motor", Vector2(r.position.x, yb), 13, GRIS)
	var xl := r.end.x
	for q in [["potencia", AMBAR], ["par", AZUL]]:
		xl -= _ancho(q[0], 13)
		_txt(q[0], Vector2(xl, yb), 13, q[1])
		xl -= 20.0 * e
		lienzo.draw_line(Vector2(xl, yb - 4.5 * e), Vector2(xl + 14.0 * e, yb - 4.5 * e), q[1], 3.0 * e)
		xl -= 12.0 * e
	var g := Rect2(r.position.x, r.position.y + 19.0 * e, r.size.x, r.size.y - 36.0 * e)
	if g.size.y < 12.0 * e:
		return
	lienzo.draw_rect(g, Color(1, 1, 1, 0.035))
	for k in 5:
		var xk := g.position.x + g.size.x * k / 4.0
		lienzo.draw_line(Vector2(xk, g.position.y), Vector2(xk, g.end.y), Color(1, 1, 1, 0.08), 1.0)
	lienzo.draw_line(Vector2(g.position.x, g.end.y), g.end, Color(1, 1, 1, 0.3), maxf(1.0, e))
	var rpm_max := maxf(float(t["rpm_max"]), float(tn.get("rpm_max", 0.0)))
	var par_max := maxf(float(t["par"]), float(tn.get("par", 0.0))) * 1.08
	var cv_max := maxf(float(t["hp"]), float(tn.get("hp", 0.0))) * 1.08
	for q in ([[t, 0.4, 1.5], [tn, 1.0, 3.0]] if hay else [[t, 1.0, 3.0]]):
		var d: Dictionary = q[0]
		for v in [["curva_nm", par_max, AZUL], ["curva_cv", cv_max, AMBAR]]:
			var c: PackedFloat32Array = d[v[0]]
			var pts := PackedVector2Array()
			for i in c.size():
				var rpm := float(d["rpm_min"]) + (float(d["rpm_max"]) - float(d["rpm_min"])) * i / (c.size() - 1.0)
				pts.append(Vector2(g.position.x + g.size.x * rpm / rpm_max, g.end.y - g.size.y * c[i] / maxf(1.0, float(v[1]))))
			var col: Color = v[2]
			lienzo.draw_polyline(pts, Color(col.r, col.g, col.b, q[1]), float(q[2]) * e, true)
	for k in 5:
		var tr := _miles(int(round(rpm_max * k / 400.0)) * 100)
		var xk := g.position.x + g.size.x * k / 4.0
		_txt(tr if k < 4 else tr + " rpm", Vector2(clampf(xk - _ancho(tr, 12) * 0.5, g.position.x, g.end.x - _ancho(tr + (" rpm" if k == 4 else ""), 12)), g.end.y + 14.0 * e), 12, GRIS)


## Hasta cuánto corre cada marcha y en cuánto tiempo llegas
func _pintar_marchas(r: Rect2, t: Dictionary, tn: Dictionary) -> void:
	var mar: Array = t["marchas"]
	var marn: Array = tn.get("marchas", [])
	var n := mar.size()
	_rotulo(Vector2(r.position.x, r.position.y + 12.0 * e), r.size.x, "Marchas: hasta qué km/h y en cuánto tiempo")
	var top := r.position.y + 19.0 * e
	var por_col := int(ceil(n / 2.0))
	var fh := minf(23.0 * e, (r.end.y - top) / por_col)
	var fs := clampf(fh / e * 0.8, 9.0, 14.5)
	var cw := (r.size.x - 14.0 * e) / 2.0
	var acel_max := 0.01
	for q in mar + marn:
		acel_max = maxf(acel_max, float(q["acel"]))
	var unidad := " km/h" if _ancho("%d km/h" % int(round(float(mar[n - 1]["hasta"]))), fs) <= cw * 0.37 else ""      # si no cabe, solo el número
	for i in n:
		var x := r.position.x + (i / por_col) * (cw + 14.0 * e)
		var yy := top + fh * (i % por_col)
		var yb := yy + fh * 0.5 + _fs(fs) * 0.36
		var q: Dictionary = mar[i]
		var ok := float(q["t"]) >= 0.0
		_txt("%dª" % (i + 1), Vector2(x, yb), fs, GRIS)
		_txt("%d" % int(round(float(q["hasta"]))) + unidad, Vector2(x + cw * 0.12, yb), fs, TEXTO if ok else Color(0.6, 0.64, 0.7), cw * 0.37)
		var tt := (_num(float(q["t"])) + " s") if ok else "no llega"
		var ct := TEXTO if ok else Color(0.6, 0.64, 0.7)
		if i < marn.size():
			var tb := float(marn[i]["t"])
			if (tb >= 0.0) != ok or (ok and absf(tb - float(q["t"])) > 0.05):
				var mejor := tb >= 0.0 and (not ok or tb < float(q["t"]))
				tt = (_num(tb) + " s") if tb >= 0.0 else "no llega"
				ct = VERDE if mejor else ROJO
		var br := Rect2(x + cw * 0.51, yy + fh * 0.5 - 3.2 * e, cw * 0.21, 6.4 * e)
		lienzo.draw_rect(br, Color(1, 1, 1, 0.1))
		lienzo.draw_rect(Rect2(br.position, Vector2(br.size.x * float((marn[i] if i < marn.size() else q)["acel"]) / acel_max, br.size.y)), Color(0.72, 0.79, 0.88))
		_txt(tt, Vector2(x + cw * 0.7, yb), fs, ct, cw * 0.3, HORIZONTAL_ALIGNMENT_RIGHT)


func _pintar_consumo(r: Rect2, t: Dictionary, tn: Dictionary) -> void:
	var hay := not tn.is_empty()
	var au := float(t["autonomia"])
	var an := float(tn.get("autonomia", au))
	var txt := "te dura %d s a fondo" % int(round(au))
	var col := TEXTO if au >= 60.0 else Color(1.0, 0.7, 0.4)
	if hay and absf(an - au) > 0.5:
		txt = "%d s → %d s a fondo" % [int(round(au)), int(round(an))]
		col = VERDE if an > au else ROJO
	if minf(au, an) > 900.0:
		txt = "te sobra"
	_rotulo(Vector2(r.position.x, r.position.y + 12.0 * e), r.size.x, "Gasolina: %d L · gasta %s L/s" % [int(round(float(tn.get("litros", t["litros"])))), _num(float(tn.get("fondo", t["fondo"])), 2)], txt, col)
	var esc := 120.0
	var br := Rect2(r.position.x, r.position.y + 21.0 * e, r.size.x, 11.0 * e)
	lienzo.draw_rect(br, Color(1, 1, 1, 0.1))
	lienzo.draw_rect(Rect2(br.position, Vector2(br.size.x * clampf(minf(au, an) / esc, 0.0, 1.0), br.size.y)), Color(0.72, 0.79, 0.88) if minf(au, an) >= 60.0 else Color(1.0, 0.56, 0.24))
	if hay and absf(an - au) > 0.5:
		var xa := br.size.x * clampf(minf(au, an) / esc, 0.0, 1.0)
		lienzo.draw_rect(Rect2(br.position.x + xa, br.position.y, br.size.x * clampf(maxf(au, an) / esc, 0.0, 1.0) - xa, br.size.y), VERDE if an > au else ROJO)
	var x60 := br.position.x + br.size.x * 60.0 / esc
	lienzo.draw_rect(Rect2(x60 - 1.5 * e, br.position.y - 3.0 * e, 3.0 * e, br.size.y + 6.0 * e), Color.WHITE)
	_txt("60 s, lo que dura la carrera", Vector2(x60 + 6.0 * e, br.end.y + 14.0 * e), 12.5, GRIS)
