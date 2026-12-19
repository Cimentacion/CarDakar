class_name GarajeUI
extends Control
## Garaje de un jugador dentro de su vista.
## Izquierda: botones de colores por sección. Centro: tarjetas con el dibujo de cada pieza.
## Derecha: barras del coche (en verde/rojo lo que cambia la pieza elegida).
## Mando/teclado: izq/der cambia de sección, arriba/abajo elige, ACEPTAR compra o monta, ATRÁS vuelve/vende.
## Dedo/ratón: toca una sección; toca una tarjeta para elegirla y otra vez para comprarla.

signal comprado(jugador: int)
signal pide_chatarra(oferta_id: String)

const MAX_TARJETAS := 18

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
var _scroll := 0
var _mensaje := ""
var _mensaje_t := 0.0
var _items: Array = []

var cabecera: Label
var b_secciones: Array = []        # [{"panel", "icono", "texto", "sec"}]
var b_listo: Dictionary
var tarjetas: Array = []           # [{"panel", "icono", "nombre", "linea", "precio"}]
var desc: Label
var panel_stats: Panel
var l_stats_tit: Label
var barras_txt: Array = []
var barras_fondo: Array = []
var barras_val: Array = []
var barras_delta: Array = []
var l_resumen: Label
var l_scroll_arriba: Label
var l_scroll_abajo: Label
var _r_secciones: Array = []
var _r_tarjetas: Array = []
var _r_listo := Rect2()
var _r_arriba := Rect2()
var _r_abajo := Rect2()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	cabecera = _l(22, color)
	cabecera.clip_text = true
	for sec in Datos.SECCIONES:
		b_secciones.append(_boton(sec, Datos.COLOR_SECCION[sec]))
	b_listo = _boton("¡LISTO!", Color(0.15, 0.6, 0.2))
	b_listo["icono"].tipo = "listo"
	for i in MAX_TARJETAS:
		var p := _panel(Color(0.1, 0.08, 0.07, 0.88), Color(1, 1, 1, 0.12))
		var ic := Icono.new()
		add_child(ic)
		var n := _l(17)
		n.clip_text = true
		var li := _l(13, Color(0.82, 0.84, 0.9))
		li.clip_text = true
		var pr := _l(16, Color(0.6, 1, 0.5))
		pr.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		tarjetas.append({"panel": p, "icono": ic, "nombre": n, "linea": li, "precio": pr})
	desc = _l(14, Color(0.95, 0.88, 0.75))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l_scroll_arriba = _l(20, Color(1, 0.85, 0.3))
	l_scroll_arriba.text = "▲ más"
	l_scroll_abajo = _l(20, Color(1, 0.85, 0.3))
	l_scroll_abajo.text = "▼ más"
	panel_stats = _panel(Color(0.06, 0.05, 0.04, 0.85), Color(1, 1, 1, 0.15))
	l_stats_tit = _l(15, Color(0.85, 0.9, 1.0))
	l_stats_tit.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for i in 7:
		barras_txt.append(_l(13, Color(0.9, 0.9, 0.9)))
		barras_fondo.append(_rect(Color(1, 1, 1, 0.1)))
		barras_val.append(_rect(Color(1, 0.62, 0.2)))
		barras_delta.append(_rect(Color(0.4, 1, 0.4)))
	l_resumen = _l(13, Color(0.85, 0.9, 1.0))
	l_resumen.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _panel(fondo: Color, borde: Color) -> Panel:
	var p := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = fondo
	sb.border_color = borde
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(7)
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
	return p


func _boton(texto: String, c: Color) -> Dictionary:
	var p := _panel(c.darkened(0.35), c.lightened(0.2))
	var ic := Icono.new()
	ic.color = Color(1, 1, 1, 0.95)
	ic.tipo = {"CARROCERÍA": "carroceria", "MOTOR": "motor", "TRANSMISIÓN": "caja", "RUEDAS": "rueda",
		"CHASIS": "muelle", "AERO": "aleron", "GASOLINA": "garrafa", "CHATARRERÍA": "tecnico",
		"DESGUACE": "quitar", "ARMAS": "torreta"}.get(texto, "listo")
	add_child(ic)
	var l := _l(14)
	l.text = texto
	l.clip_text = true
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return {"panel": p, "icono": ic, "texto": l, "sec": texto, "color": c}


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
	add_child(l)
	return l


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
		if sec == "ARMAS" and (r["armas"] as Array).is_empty():
			continue
		lista.append(sec)
	return lista


func _avisar(t: String) -> void:
	_mensaje = t
	_mensaje_t = 2.0


func _hecho(t: String) -> void:
	Datos.guardar()
	comprado.emit(jugador)
	_avisar(t)


func _pagar(precio: int) -> bool:
	var r := _ranura()
	if int(r["dinero"]) < precio:
		_avisar("No te llega la pasta")
		return false
	r["dinero"] = int(r["dinero"]) - precio
	return true


# ------------------------------------------------------------------ contenido de cada sección

func _item(icono: String, nombre: String, linea: String, precio: String, accion: Callable, extra := {}) -> Dictionary:
	var d := {"icono": icono, "nombre": nombre, "linea": linea, "precio": precio, "accion": accion,
		"puede": true, "previa": {}, "desc": "", "col_icono": Datos.COLOR_SECCION.get(seccion, Color.WHITE).lightened(0.35)}
	d.merge(extra, true)
	return d


func _previa(cambio: Callable) -> Dictionary:
	var p: Dictionary = _cfg().duplicate(true)
	cambio.call(p)
	return p


func _construir_items() -> void:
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
				_items.append(_item("carroceria", car["nombre"], "%d kg · aire %.2f · estabilidad %+.1f" % [car["peso"], car["cda"], car["estab"]],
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
			_items.append(_item("pintura", "Color principal", "Toca para cambiar", "gratis",
				func():
					cfg["c1"] = Datos.PALETA[(c1i + 1) % Datos.PALETA.size()]
					_hecho("Pintado"), {"col_icono": Color.html(cfg["c1"])}))
			_items.append(_item("pintura", "Color secundario", "Toca para cambiar", "gratis",
				func():
					cfg["c2"] = Datos.PALETA[(c2i + 1) % Datos.PALETA.size()]
					_hecho("Pintado"), {"col_icono": Color.html(cfg["c2"])}))
			_items.append(_item("pintura", "Diseño: %s" % Datos.PATRONES[int(cfg["patron"])], "Toca para cambiar", "gratis",
				func():
					cfg["patron"] = (int(cfg["patron"]) + 1) % Datos.PATRONES.size()
					_hecho(Datos.PATRONES[int(cfg["patron"])])))
		"MOTOR":
			if slot_abierto >= 0:
				_items_slot(r, cfg)
			else:
				_items_motor(r, cfg)
		"TRANSMISIÓN", "CHASIS", "AERO":
			for n in Datos.niveles_de(seccion):
				_items.append(_item_nivel(n, cfg, dinero))
		"RUEDAS":
			var rd := Datos.ruedas(cfg["ruedas"])
			var gast := int(round(float(cfg["desgaste"]) * 100.0))
			_items.append(_item("rueda", "Ruedas nuevas: %s" % rd["nombre"], "Ahora gastadas %d %%%s" % [gast, " · ¡PINCHADA!" if gast >= 100 else ""],
				"%d €" % rd["precio"],
				func():
					if _pagar(int(rd["precio"])):
						cfg["desgaste"] = 0.0
						_hecho("Ruedas nuevas"), {"puede": dinero >= int(rd["precio"]) and gast > 0}))
			var p_rep := maxi(10, int(rd["precio"]) / 3)
			_items.append(_item("rueda", "Rueda de repuesto (+1)", "Llevas %d · cada una %d kg · se cambia con RUEDAS" % [cfg["repuestos"], rd["peso"]],
				"%d €" % p_rep,
				func():
					if int(cfg["repuestos"]) >= Datos.MAX_REPUESTOS:
						_avisar("Máximo %d repuestos" % Datos.MAX_REPUESTOS)
					elif _pagar(p_rep):
						cfg["repuestos"] = int(cfg["repuestos"]) + 1
						_hecho("Repuesto cargado"),
				{"puede": dinero >= p_rep and int(cfg["repuestos"]) < Datos.MAX_REPUESTOS,
					"previa": _previa(func(p): p["repuestos"] = int(p["repuestos"]) + 1)}))
			for t in Datos.RUEDAS:
				if not Datos.desbloqueado(r, t) or t["id"] == cfg["ruedas"]:
					continue
				var tid: String = t["id"]
				_items.append(_item("rueda", t["nombre"], "duro %.2f · arena %.2f · hasta %d km/h · %d kg" % [t["duro"], t["arena"], t["vel"], t["peso"]],
					"%d €" % t["precio"],
					func():
						if _pagar(int(t["precio"])):
							cfg["ruedas"] = tid
							cfg["desgaste"] = 0.0
							_hecho("Juego montado"),
					{"puede": dinero >= int(t["precio"]), "desc": t["desc"], "previa": _previa(func(p): p["ruedas"] = tid)}))
			for n in Datos.niveles_de("RUEDAS"):
				_items.append(_item_nivel(n, cfg, dinero))
		"GASOLINA":
			for n in Datos.niveles_de("GASOLINA"):
				_items.append(_item_nivel(n, cfg, dinero))
			var garr: Array = cfg["garrafas"]
			for g in Datos.GARRAFAS:
				var gl: float = g["litros"]
				_items.append(_item("garrafa", "Garrafa de %d L" % int(gl), "Pesa %d kg llena · llevas %d/%d" % [int(gl * 0.75 + 1), garr.size(), Datos.MAX_GARRAFAS],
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
				var tipo_txt: String = {"motor": "Motor raro", "pieza": "Pieza rara de motor", "carroceria": "Carrocería rara",
					"ruedas": "Ruedas raras", "tecnico": "Desbloquea el DESGUACE", "arma": "¡¡ARMA!! (menú secreto)"}.get(o["tipo"], "")
				var ic: String = {"motor": "motor", "pieza": _icono_pieza(o["ref"]), "carroceria": "carroceria", "ruedas": "rueda",
					"tecnico": "tecnico", "arma": str(Datos.arma(o["ref"]).get("icono", "torreta"))}.get(o["tipo"], "tecnico")
				var vendido: String = o["vendido"]
				var oid: String = o["id"]
				_items.append(_item(ic, o["nombre"], tipo_txt + " · de segunda mano", ("VENDIDO a " + vendido) if vendido != "" else "%d €" % o["precio"],
					func():
						if vendido != "":
							_avisar("Ya está vendido")
						elif int(r["dinero"]) < int(o["precio"]):
							_avisar("No te llega la pasta")
						else:
							pide_chatarra.emit(oid),
					{"puede": vendido == "" and dinero >= int(o["precio"]), "col_icono": Color(1, 0.4, 0.3) if o["tipo"] == "arma" else Color(0.85, 0.7, 0.5),
						"desc": "Cada carrera llegan 3 cosas raras. Lo que compras aquí queda desbloqueado en la tienda."}))
		"DESGUACE":
			var q: Array = cfg["quitado"]
			for p in Datos.QUITABLES:
				var pid: String = p["id"]
				var fuera := q.has(pid)
				_items.append(_item("quitar", ("Volver a poner: " if fuera else "Quitar: ") + p["nombre"],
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
			for aid in r["armas"]:
				var a := Datos.arma(aid)
				var puesta: bool = cfg["arma"] == aid
				_items.append(_item(a["icono"], a["nombre"], "%d por carrera · %d kg" % [a["municion"], a["peso"]],
					"MONTADA" if puesta else "montar",
					func():
						cfg["arma"] = "" if puesta else aid
						_hecho("Desmontada" if puesta else "Arma montada (botón ARMA)"),
					{"desc": a["desc"], "col_icono": Color(1, 0.35, 0.3)}))
	_items.append(_item("listo", "✔ LISTO · esperando a los demás" if listo else "¡LISTO PARA CORRER!", "", "",
		func(): listo = not listo, {"col_icono": Color(0.4, 1, 0.45)}))
	sel = clampi(sel, 0, _items.size() - 1)


func _item_nivel(n: Dictionary, cfg: Dictionary, dinero: int) -> Dictionary:
	var id: String = n["id"]
	var niv: int = cfg["niv"][id]
	var mx: int = n["max"]
	var pips := ""
	for k in mx:
		pips += "■" if k < niv else "□"
	var extra_txt := ""
	if id == "caja":
		extra_txt = " · hasta %d km/h" % int(Datos.VEL_CAJA[mini(niv + 1, Datos.VEL_CAJA.size() - 1)])
	elif id == "deposito":
		extra_txt = " · %d L → %d L" % [int(Datos.CAPACIDAD[niv]), int(Datos.CAPACIDAD[mini(niv + 1, mx)])]
	var c := Datos.coste_nivel(id, niv)
	return _item(n["icono"], n["nombre"], "%s%s · %+d kg/nivel" % [pips, extra_txt, n["peso"]],
		"MÁX" if niv >= mx else "%d €" % c,
		func():
			if niv >= mx:
				_avisar("Ya está al máximo")
			elif _pagar(c):
				cfg["niv"][id] = niv + 1
				_hecho("¡Comprado!"),
		{"puede": niv < mx and dinero >= c, "desc": n["desc"], "previa": {} if niv >= mx else _previa(func(p): p["niv"][id] = niv + 1)})


func _icono_pieza(id: String) -> String:
	return str(Datos.pieza(id).get("icono", "motor"))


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
			_items.append(_item("slot", "Slot %d · vacío" % (i + 1), "Toca para meter una pieza", "", func(): slot_abierto = k; sel = 0,
				{"col_icono": Color(0.7, 0.7, 0.7)}))
		else:
			var p := Datos.pieza(pid)
			_items.append(_item(p["icono"], "Slot %d · %s" % [i + 1, p["nombre"]], _txt_pieza(p), "cambiar", func(): slot_abierto = k; sel = 0,
				{"desc": p["desc"]}))
	var mezcla: float = pot["mezcla"]
	var estado_mezcla := "equilibrada" if mezcla <= 1.3 and mezcla >= 0.75 else ("POBRE: sobra aire, falta gasolina (riesgo)" if mezcla > 1.3 else "RICA: sobra gasolina (gasta y humea)")
	_items.append(_item("culata", "%s · %d CV" % [m["nombre"], int(round(float(pot["hp"])))], "Mezcla %.2f %s" % [mezcla, estado_mezcla], "",
		func(): _avisar("Mezcla aire/gasolina %.2f" % mezcla),
		{"desc": "Aire %.1f / gasolina %.1f. Los turbos y admisiones solo rinden si hay inyectores que les den gasolina." % [pot["aire"], pot["gas"]]}))
	var truco := float(cfg["truco"])
	if cfg["roto"]:
		var cr := Datos.coste_reparar(cfg)
		_items.append(_item("reparar", "Reparar motor (ROTO: −30 %)", "Vuelve a rendir, pero el trucaje se pierde (+0 %)", "%d €" % cr,
			func():
				if _pagar(cr):
					cfg["roto"] = false
					cfg["truco"] = 0.0
					_hecho("Motor reparado"),
			{"puede": int(r["dinero"]) >= cr, "col_icono": Color(1, 0.4, 0.3), "previa": _previa(func(p): p["roto"] = false; p["truco"] = 0.0)}))
	else:
		var ct := Datos.coste_truco(truco)
		_items.append(_item("truco", "Trucar +5 %% (ahora +%d %%)" % int(round(truco * 100)),
			"Riesgo de romperse en una carrera: %d %% → %d %%" % [int(float(pot["riesgo"]) * 100), int(float(Datos.potencia(_previa(func(p): p["truco"] = truco + 0.05))["riesgo"]) * 100)],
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
		_items.append(_item("motor", mo["nombre"], "%d CV · %d slots · %d kg" % [mo["hp"], mo["slots"], mo["peso"]],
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
	_items.append(_item("volver", "◀ Volver al motor", "Slot %d" % (k + 1), "", func(): slot_abierto = -1; sel = 0, {"col_icono": Color.WHITE}))
	if actual != "":
		_items.append(_item("quitar", "Vaciar slot (%s)" % Datos.pieza(actual)["nombre"], "Vuelve al inventario", "",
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
		_items.append(_item(p["icono"], p["nombre"], _txt_pieza(p), ("tienes %d" % tengo) if tengo > 0 else "%d €" % p["precio"],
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


# ------------------------------------------------------------------ entrada

func _process(dt: float) -> void:
	if not visible:
		return
	var secs := _secciones_visibles()
	if not secs.has(seccion):
		seccion = secs[0]
	_construir_items()
	var si := secs.find(seccion)
	if Entrada.pulsado(dispositivo, "izq"):
		_cambiar_seccion(secs[(si - 1 + secs.size()) % secs.size()])
	if Entrada.pulsado(dispositivo, "der"):
		_cambiar_seccion(secs[(si + 1) % secs.size()])
	if Entrada.pulsado(dispositivo, "arriba"):
		sel = (sel - 1 + _items.size()) % _items.size()
	if Entrada.pulsado(dispositivo, "abajo"):
		sel = (sel + 1) % _items.size()
	if Entrada.pulsado(dispositivo, "atras"):
		if slot_abierto >= 0:
			slot_abierto = -1
			sel = 0
		elif listo:
			listo = false
		elif _items[sel].get("garrafa", false):
			_vender_garrafa()
	if Entrada.pulsado(dispositivo, "aceptar"):
		_activar(sel)
	if _mensaje_t > 0.0:
		_mensaje_t -= dt
	_dibujar(secs)


func _cambiar_seccion(s: String) -> void:
	seccion = s
	sel = 0
	slot_abierto = -1
	_scroll = 0


func _activar(i: int) -> void:
	if i < 0 or i >= _items.size():
		return
	var a: Callable = _items[i]["accion"]
	a.call()
	_construir_items()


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


## Toque o clic en coordenadas de esta vista (lo manda Main)
func pulsar(p: Vector2) -> void:
	for e in _r_secciones:
		if e[0].has_point(p):
			_cambiar_seccion(e[1])
			return
	if _r_listo.has_point(p):
		listo = not listo
		return
	if _r_arriba.has_point(p):
		_scroll = maxi(0, _scroll - 2)
		return
	if _r_abajo.has_point(p):
		_scroll += 2
		return
	for e in _r_tarjetas:
		if e[0].has_point(p):
			if sel == e[1]:
				_activar(e[1])
			else:
				sel = e[1]
			return


# ------------------------------------------------------------------ dibujo

func _dibujar(secs: Array) -> void:
	var r := _ranura()
	var cfg := _cfg()
	var s := size
	var e := clampf(minf(s.y / 600.0, s.x / 1000.0), 0.5, 1.6)
	for ch in get_children():
		if ch is Label:
			ch.label_settings.font_size = int(float(ch.get_meta("tam")) * e)
			ch.label_settings.outline_size = int(maxf(2.0, 4.0 * e))
	var m := 8.0 * e
	var st := Datos.stats(cfg)
	var masa := float(st["masa_kg"])
	cabecera.text = "GARAJE J%d · %d € · %d kg · %d CV · %d km/h" % [jugador + 1, int(r["dinero"]), int(masa), int(round(float(st["hp"]))), int(round(float(st["top_kmh"])))]
	if _mensaje_t > 0.0:
		cabecera.text = _mensaje + "   ·   " + cabecera.text
	cabecera.position = Vector2(m, m * 0.5)
	cabecera.size = Vector2(s.x - 2 * m, 30 * e)
	var y0 := 38.0 * e

	# columna de secciones
	var cw := 150.0 * e if s.x > 760.0 * e else 118.0 * e
	var alto_listo := 52.0 * e
	var bh := minf(46.0 * e, (s.y - y0 - alto_listo - 3 * m) / maxf(1.0, secs.size()))
	_r_secciones.clear()
	var yy := y0
	for b in b_secciones:
		var vis: bool = secs.has(b["sec"])
		b["panel"].visible = vis
		b["icono"].visible = vis
		b["texto"].visible = vis
		if not vis:
			continue
		var rr := Rect2(m, yy, cw, bh - 3 * e)
		_r_secciones.append([rr, b["sec"]])
		var activo: bool = b["sec"] == seccion
		var sb: StyleBoxFlat = b["panel"].get_theme_stylebox("panel")
		sb.bg_color = b["color"] if activo else b["color"].darkened(0.55)
		sb.border_color = Color(1, 0.9, 0.4) if activo else b["color"].darkened(0.2)
		b["panel"].position = rr.position
		b["panel"].size = rr.size
		var ics := rr.size.y - 6 * e
		b["icono"].position = rr.position + Vector2(4 * e, 3 * e)
		b["icono"].size = Vector2(ics, ics)
		b["texto"].position = rr.position + Vector2(ics + 8 * e, 0)
		b["texto"].size = Vector2(rr.size.x - ics - 10 * e, rr.size.y)
		yy += bh
	_r_listo = Rect2(m, s.y - alto_listo - m, cw, alto_listo)
	var sbl: StyleBoxFlat = b_listo["panel"].get_theme_stylebox("panel")
	sbl.bg_color = Color(0.2, 0.75, 0.25) if listo else Color(0.12, 0.4, 0.15)
	b_listo["panel"].position = _r_listo.position
	b_listo["panel"].size = _r_listo.size
	b_listo["icono"].position = _r_listo.position + Vector2(4 * e, 4 * e)
	b_listo["icono"].size = Vector2(alto_listo - 8 * e, alto_listo - 8 * e)
	b_listo["texto"].text = "ESPERANDO" if listo else "¡LISTO!"
	b_listo["texto"].position = _r_listo.position + Vector2(alto_listo, 0)
	b_listo["texto"].size = Vector2(cw - alto_listo, alto_listo)

	# panel de estadísticas a la derecha
	var x_items := cw + 2 * m
	var spw := 250.0 * e if s.x - x_items > 760.0 * e else 0.0
	var ancho_items := s.x - x_items - spw - (m if spw > 0.0 else 0.0) - m
	var cols := 2 if ancho_items > 560.0 * e else 1
	var ch_h := 60.0 * e
	var gap := 6.0 * e
	var alto_desc := 40.0 * e
	var filas_cab := int(floor((s.y - y0 - alto_desc - m) / (ch_h + gap)))
	filas_cab = maxi(1, filas_cab)
	var por_pagina := filas_cab * cols
	var fila_sel := sel / cols
	if fila_sel < _scroll:
		_scroll = fila_sel
	if fila_sel >= _scroll + filas_cab:
		_scroll = fila_sel - filas_cab + 1
	var filas_tot := int(ceil(float(_items.size()) / cols))
	_scroll = clampi(_scroll, 0, maxi(0, filas_tot - filas_cab))
	var cw_card := (ancho_items - gap * (cols - 1)) / cols
	_r_tarjetas.clear()
	for i in MAX_TARJETAS:
		var t: Dictionary = tarjetas[i]
		var idx := _scroll * cols + i
		var vis := i < por_pagina and idx < _items.size()
		for k in t.keys():
			t[k].visible = vis
		if not vis:
			continue
		var it: Dictionary = _items[idx]
		var fila := i / cols
		var col := i % cols
		var rr := Rect2(x_items + col * (cw_card + gap), y0 + fila * (ch_h + gap), cw_card, ch_h)
		_r_tarjetas.append([rr, idx])
		var sb2: StyleBoxFlat = t["panel"].get_theme_stylebox("panel")
		var c_sec: Color = Datos.COLOR_SECCION.get(seccion, Color.GRAY)
		sb2.bg_color = c_sec.darkened(0.72) if idx != sel else c_sec.darkened(0.4)
		sb2.bg_color.a = 0.9
		sb2.border_color = Color(1, 0.88, 0.35) if idx == sel else c_sec.darkened(0.25)
		sb2.set_border_width_all(int(3 * e) if idx == sel else int(maxf(1.0, 1.5 * e)))
		t["panel"].position = rr.position
		t["panel"].size = rr.size
		var ics := ch_h - 10 * e
		t["icono"].position = rr.position + Vector2(5 * e, 5 * e)
		t["icono"].size = Vector2(ics, ics)
		t["icono"].tipo = it["icono"]
		t["icono"].color = it["col_icono"]
		var tx := rr.position.x + ics + 12 * e
		var tw := rr.size.x - ics - 18 * e
		t["nombre"].text = it["nombre"]
		t["nombre"].position = Vector2(tx, rr.position.y + 4 * e)
		t["nombre"].size = Vector2(tw * 0.72, 24 * e)
		t["nombre"].label_settings.font_color = Color.WHITE if it["puede"] else Color(0.6, 0.56, 0.52)
		t["linea"].text = it["linea"]
		t["linea"].position = Vector2(tx, rr.position.y + 30 * e)
		t["linea"].size = Vector2(tw, 22 * e)
		t["precio"].text = it["precio"]
		t["precio"].position = Vector2(tx + tw * 0.55, rr.position.y + 4 * e)
		t["precio"].size = Vector2(tw * 0.45, 24 * e)
		var pr: String = it["precio"]
		t["precio"].label_settings.font_color = Color(1, 0.4, 0.3) if pr.begins_with("VENDIDO") else (Color(0.5, 1, 0.5) if it["puede"] else Color(0.65, 0.55, 0.5))
	_r_arriba = Rect2()
	_r_abajo = Rect2()
	l_scroll_arriba.visible = _scroll > 0
	l_scroll_abajo.visible = _scroll + filas_cab < filas_tot
	if l_scroll_arriba.visible:
		_r_arriba = Rect2(x_items + ancho_items - 90 * e, y0 - 30 * e, 90 * e, 30 * e)
		l_scroll_arriba.position = _r_arriba.position
	if l_scroll_abajo.visible:
		_r_abajo = Rect2(x_items + ancho_items - 90 * e, s.y - alto_desc - m - 4 * e, 90 * e, 30 * e)
		l_scroll_abajo.position = _r_abajo.position
	var it_sel: Dictionary = _items[sel]
	desc.text = str(it_sel.get("desc", ""))
	if DisplayServer.is_touchscreen_available():
		desc.text += "  (toca otra vez para comprar)"
	desc.position = Vector2(x_items, s.y - alto_desc - m + 4 * e)
	desc.size = Vector2(ancho_items - 100 * e, alto_desc)

	_dibujar_stats(cfg, it_sel.get("previa", {}), s, e, spw, m, y0)


func _dibujar_stats(cfg: Dictionary, previa: Dictionary, s: Vector2, e: float, spw: float, m: float, y0: float) -> void:
	var hay := spw > 0.0
	for n in [panel_stats, l_stats_tit, l_resumen]:
		n.visible = hay
	for i in 7:
		barras_txt[i].visible = hay
		barras_fondo[i].visible = hay
		barras_val[i].visible = hay
		barras_delta[i].visible = hay
	if not hay:
		return
	var x0 := s.x - spw - m
	panel_stats.position = Vector2(x0, y0)
	panel_stats.size = Vector2(spw, s.y - y0 - m)
	var st := Datos.stats(cfg)
	var titulo := "%s\n%s" % [Datos.carroceria(cfg["carroceria"])["nombre"], Datos.motor(cfg["motor"])["nombre"]]
	if carrera:
		titulo += "\nCarrera %d · %s" % [numero, carrera.clima.nombre()]
	l_stats_tit.text = titulo
	l_stats_tit.position = Vector2(x0 + 10 * e, y0 + 6 * e)
	l_stats_tit.size = Vector2(spw - 20 * e, 60 * e)
	var actual := Datos.barras(cfg)
	var nuevo := Datos.barras(previa) if not previa.is_empty() else actual
	var by := y0 + 72 * e
	var lw := 92.0 * e
	var bw := spw - lw - 24 * e
	for i in 7:
		var a: float = actual[i][1]
		var b: float = nuevo[i][1]
		barras_txt[i].text = actual[i][0]
		barras_txt[i].position = Vector2(x0 + 10 * e, by - 3 * e)
		barras_txt[i].size = Vector2(lw, 20 * e)
		var bx := x0 + 12 * e + lw
		barras_fondo[i].position = Vector2(bx, by + 2 * e)
		barras_fondo[i].size = Vector2(bw, 11 * e)
		barras_val[i].position = barras_fondo[i].position
		barras_val[i].size = Vector2(bw * minf(a, b), 11 * e)
		if absf(b - a) > 0.002:
			barras_delta[i].visible = true
			barras_delta[i].color = Color(0.35, 1, 0.35) if b > a else Color(1, 0.3, 0.25)
			barras_delta[i].position = Vector2(bx + bw * minf(a, b), by + 2 * e)
			barras_delta[i].size = Vector2(bw * absf(b - a), 11 * e)
		else:
			barras_delta[i].visible = false
		by += 23 * e
	var t := "%d km/h · %d CV · %d kg\nDepósito %d L · gasta %.2f L/s a fondo\nRuedas: %s (%d %% gastadas, %d repuestos)" % [
		int(round(float(st["top_kmh"]))), int(round(float(st["hp"]))), int(st["masa_kg"]), int(st["deposito"]),
		float(st["consumo"]), Datos.ruedas(cfg["ruedas"])["nombre"], int(round(float(cfg["desgaste"]) * 100.0)), int(cfg["repuestos"])]
	if not previa.is_empty():
		var sp := Datos.stats(previa)
		t += "\n\nCon esto: %d km/h · %d CV · %d kg" % [int(round(float(sp["top_kmh"]))), int(round(float(sp["hp"]))), int(sp["masa_kg"])]
	if carrera and not mercado.is_empty():
		t += "\n\nMERCADO DE RIVALES"
		for i in mini(3, mercado.size()):
			t += "\n" + str(mercado[i])
	l_resumen.text = t
	l_resumen.position = Vector2(x0 + 10 * e, by + 6 * e)
	l_resumen.size = Vector2(spw - 20 * e, s.y - by - 16 * e - m)
	l_resumen.clip_text = true
