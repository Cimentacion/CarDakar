class_name GarajeUI
extends Control
## Garaje de un jugador dentro de su vista.
## Izquierda: pestañas de colores con degradado. Centro: bahía del motor con sus slots (o tarjetas de piezas).
## Derecha: vitrina con el coche + telemetría (par/potencia, aceleración por marcha, consumo, autonomía).
## Fondo animado con polvo y grano en movimiento.
## Mando/teclado: izq/der cambia de sección, arriba/abajo elige, ACEPTAR compra o monta, ATRÁS vuelve/vende.
## Dedo/ratón: toca una sección; toca una pieza para elegirla y otra vez (o COMPRAR) para comprarla.

signal comprado(jugador: int)
signal pide_chatarra(oferta_id: String)
signal dona(a: int, cantidad: int)      # donar dinero al jugador de índice a

const SHADER_FONDO := """
shader_type canvas_item;
uniform vec4 hueco = vec4(0.0);
uniform vec2 px = vec2(1600.0, 720.0);
uniform float radio = 12.0;
float h1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1.0, 0.0)), f.x), mix(h1(i + vec2(0.0, 1.0)), h1(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * ruido(p);
		p = p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v;
}
void fragment() {
	vec2 uv = UV;
	vec2 p = uv * px;
	float t = TIME;
	vec2 q = p / 260.0;
	float polvo = fbm(q * vec2(1.0, 1.6) + vec2(t * 0.07, t * 0.018));
	float polvo2 = fbm(q * 2.3 - vec2(t * 0.13, -t * 0.035) + polvo * 1.5);
	vec3 col = mix(vec3(0.05, 0.042, 0.034), vec3(0.12, 0.085, 0.055), clamp(uv.y * 0.5 + polvo * 0.7, 0.0, 1.0));
	col += vec3(0.15, 0.085, 0.035) * pow(polvo2, 2.6);
	float d = (p.x + p.y) * 0.5 - t * 16.0;
	col += vec3(0.018, 0.013, 0.007) * step(0.5, fract(d / 46.0));
	vec2 g = abs(fract(p / 32.0) - 0.5);
	col += vec3(0.045, 0.036, 0.026) * smoothstep(0.465, 0.5, max(g.x, g.y));
	float barrido = exp(-pow((uv.x - fract(t * 0.045) * 1.8 + 0.4) * 3.5, 2.0)) * 0.025;
	col += vec3(1.2, 0.8, 0.4) * barrido;
	col += (h1(floor(p * 0.5) + fract(t * 7.0) * vec2(91.0, 37.0)) - 0.5) * 0.03;
	vec2 c = uv - 0.5;
	col *= 1.0 - dot(c, c) * 0.9;
	float a = 1.0;
	if (hueco.z > 0.0) {
		vec2 hs = hueco.zw * px * 0.5;
		vec2 cen = hueco.xy * px + hs;
		vec2 dd = abs(p - cen) - hs + vec2(radio);
		float sd = length(max(dd, 0.0)) + min(max(dd.x, dd.y), 0.0) - radio;
		a = smoothstep(-1.5, 1.5, sd);
	}
	COLOR = vec4(col, a);
}
"""

const TEAL := Color(0.22, 0.88, 0.75)
const AMARILLO := Color(1.0, 0.82, 0.4)
const VERDE := Color(0.45, 1.0, 0.45)
const ROJO := Color(1.0, 0.42, 0.32)
const GRIS := Color(0.66, 0.73, 0.8)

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
var destinos: Array = []        # índices de los otros jugadores humanos (a los que se puede donar)
var donando := false            # dentro de NEGOCIO: lista de a quién donar / cuánto
var donar_a := -1
var _r_donar := Rect2()
var _scroll := 0
var _mensaje := ""
var _mensaje_t := 0.0
var _items: Array = []

## Hueco transparente del fondo donde se ve el coche (Main apunta ahí la cámara)
var vitrina := Rect2()

var fondo: ColorRect
var lienzo: Control
var _font: Font
var _mono: Font
var _t := 0.0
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


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	fondo = ColorRect.new()
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = SHADER_FONDO
	var mat := ShaderMaterial.new()
	mat.shader = Datos.cache_shader(sh)
	fondo.material = mat
	add_child(fondo)
	lienzo = Control.new()
	lienzo.set_anchors_preset(Control.PRESET_FULL_RECT)
	lienzo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lienzo)
	lienzo.draw.connect(_pintar)
	_font = ThemeDB.fallback_font
	var sf := SystemFont.new()
	sf.font_names = PackedStringArray(["JetBrains Mono", "Roboto Mono", "Droid Sans Mono", "DejaVu Sans Mono", "Liberation Mono", "Consolas", "Cutive Mono", "monospace"])
	sf.fallbacks = [_font]
	_mono = sf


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
			for n in Datos.niveles_de("CARROCERÍA"):
				if Datos.desbloqueado(r, n) or int(cfg["niv"][n["id"]]) > 0:
					_items.append(_item_nivel(n, cfg, dinero))
		"MOTOR":
			if slot_abierto >= 0:
				_items_slot(r, cfg)
			else:
				_items_motor(r, cfg)
		"TRANSMISIÓN", "CHASIS", "AERO", "LOCURAS", "NITRO", "CASA":
			for n in Datos.niveles_de(seccion):
				if Datos.desbloqueado(r, n) or int(cfg["niv"][n["id"]]) > 0:
					_items.append(_item_nivel(n, cfg, dinero))
			if seccion == "NITRO" and _items.is_empty():
				_items.append(_item("listo", "Aún no tienes nitro", "Las botellas salen en la CHATARRERÍA: cómprala allí y aparece aquí", "",
					func(): pass, {"puede": false, "desc": "Con nitro aparece el botón NITRO en carrera: 3 s de +20-30 % por carga."}))
			if seccion == "CASA" and _items.is_empty():
				_items.append(_item("tostadora", "Aún no tienes nada de casa", "En la CHATARRERÍA sale siempre al menos una: cómprala y aparece aquí", "",
					func(): pass, {"puede": false, "desc": "Tostadoras, ollas exprés, un piano… Las que se usan en carrera tienen su botón CACHARRO (en teclado V, en mando la cruceta)."}))
			if seccion == "LOCURAS" and _items.is_empty():
				_items.append(_item("listo", "Aún no tienes ninguna locura", "Salen en la CHATARRERÍA: cómprala allí y aparece aquí", "",
					func(): pass, {"puede": false, "desc": "Cada carrera llegan 4 cosas raras a la chatarrería."}))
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
			var propias := Datos.ruedas_propias(r)
			# primero los juegos que ya tienes guardados: se montan gratis
			for t in Datos.RUEDAS:
				var tid: String = t["id"]
				if not propias.has(tid) or tid == cfg["ruedas"]:
					continue
				var g_t := int(round(float(propias[tid]) * 100.0))
				_items.append(_item("rueda", "MONTAR · " + str(t["nombre"]), "Tuyas, gastadas %d %% · duro %.2f · arena %.2f · %d kg" % [g_t, t["duro"], t["arena"], t["peso"]],
					"GRATIS",
					func():
						Datos.montar_ruedas(r, tid)
						_hecho("Montadas: " + str(t["nombre"])),
					{"puede": true, "desc": str(t["desc"]) + "\nLas que llevas ahora se guardan con su desgaste.",
						"previa": _previa(func(p): p["ruedas"] = tid)}))
			# luego las que se pueden comprar (se montan y quedan guardadas para siempre)
			for t in Datos.RUEDAS:
				var tid: String = t["id"]
				if not Datos.desbloqueado(r, t) or propias.has(tid):
					continue
				_items.append(_item("rueda", t["nombre"], "duro %.2f · arena %.2f · hasta %d km/h · %d kg" % [t["duro"], t["arena"], t["vel"], t["peso"]],
					"%d €" % t["precio"],
					func():
						if _pagar(int(t["precio"])):
							Datos.guardar_ruedas(r, tid)
							Datos.montar_ruedas(r, tid)
							_hecho("Comprado y montado (queda guardado)"),
					{"puede": dinero >= int(t["precio"]), "desc": t["desc"], "previa": _previa(func(p): p["ruedas"] = tid)}))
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
				var kg_g := gl * (0.35 if energia == "electrico" else 0.75) + 1.0
				_items.append(_item("garrafa", nom_g, "Pesa %d kg · llevas %d/%d" % [int(kg_g), garr.size(), Datos.MAX_GARRAFAS],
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
					"ruedas": "Ruedas raras", "tecnico": "Desbloquea el DESGUACE", "arma": "¡¡ARMA!! (menú secreto)",
					"nivel": "Pieza rara · %s" % str(Datos.nivel_def(str(o["ref"])).get("sec", ""))}.get(o["tipo"], "")
				var ic: String = {"motor": "motor", "pieza": _icono_pieza(o["ref"]), "carroceria": "carroceria", "ruedas": "rueda",
					"tecnico": "tecnico", "arma": str(Datos.arma(o["ref"]).get("icono", "torreta")),
					"nivel": str(Datos.nivel_def(str(o["ref"])).get("icono", "tecnico"))}.get(o["tipo"], "tecnico")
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
						"desc": Datos.describir_oferta(o)}))
		"NEGOCIO" when donando:
			_items_donar(dinero)
		"NEGOCIO":
			if not destinos.is_empty():
				_items.append(_item("dinero", "Donar dinero", "Pásale pasta a otro jugador de la partida", "abrir", abrir_donar,
					{"nav": true, "col_icono": Color(0.62, 1.0, 0.6)}))
			for e in Datos.ECONOMIA:
				var eid: String = e["id"]
				var lv := Datos.eco_nivel(r, eid)
				var maxl := int(e["max"])
				var precio := Datos.precio_eco(e, lv)
				var nom: String = e["nombre"]
				_items.append(_item("dinero", "%s · nivel %d/%d" % [nom, lv, maxl], Datos.texto_eco(e, lv), "MÁXIMO" if lv >= maxl else "%d €" % precio,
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
	if _items.is_empty():
		_items.append(_item("listo", "Nada por aquí", "Prueba en otra sección", "", func(): pass, {"puede": false}))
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
	if n.has("fx") and mx == 1:
		# una de cada. Lo que compras es tuyo: se monta y se quita gratis cuando quieras
		var propios := Datos.niv_propios(_ranura())
		var tuya := propios.has(id)
		return _item(n["icono"], n["nombre"], "%+d kg%s" % [n["peso"], " · MONTADA" if niv > 0 else (" · TUYA, GUARDADA" if tuya else "")],
			"QUITAR" if niv > 0 else ("MONTAR" if tuya else "%d €" % c),
			func():
				if niv > 0:
					cfg["niv"][id] = 0
					_hecho("Quitada (sigue siendo tuya)")
				elif tuya or _pagar(c):
					if not propios.has(id):
						propios.append(id)
					cfg["niv"][id] = 1
					var quitadas: Array = []
					for x in Datos.excluidos(id):
						if int(cfg["niv"].get(x, 0)) > 0:
							cfg["niv"][x] = 0
							quitadas.append(str(Datos.nivel_def(x)["nombre"]))
					_hecho("¡Montada!" if quitadas.is_empty() else "¡Montada! Quitado (se guarda): " + ", ".join(quitadas)),
			{"puede": niv > 0 or tuya or dinero >= c, "desc": str(n["desc"]) + ("\nVa en el TECHO: solo cabe una cosa arriba." if Datos.TECHO.has(id) else ""),
				"previa": _previa(func(p):
					p["niv"][id] = 0 if niv > 0 else 1
					if niv == 0:
						for x in Datos.excluidos(id):
							p["niv"][x] = 0)})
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
				{"col_icono": Color(0.7, 0.7, 0.7), "slot": i}))
		else:
			var p := Datos.pieza(pid)
			_items.append(_item(p["icono"], "Slot %d · %s" % [i + 1, p["nombre"]], _txt_pieza(p), "cambiar", func(): slot_abierto = k; sel = 0,
				{"desc": p["desc"], "slot": i, "pieza": pid}))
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


func _items_donar(dinero: int) -> void:
	_items.append(_item("volver", "◀ Volver", "Elige a quién" if donar_a < 0 else "Donar a J%d" % (donar_a + 1), "", _volver_donar, {"col_icono": Color.WHITE}))
	if donar_a < 0:
		for d in destinos:
			var a := int(d)
			_items.append(_item("dinero", "Donar a J%d" % (a + 1), "Elige cuánto dinero le mandas", "elegir",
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
		_items.append(_item("dinero", "Todo lo que tienes" if cant == dinero and not CANTIDADES_DONAR.has(cant) else "%s €" % _miles(cant),
			"Se lo das a J%d y se te resta a ti" % (donar_a + 1), "%d €" % cant,
			func():
				if int(_ranura()["dinero"]) < cant:
					_avisar("No te llega la pasta")
				else:
					dona.emit(donar_a, cant),
			{"puede": dinero >= cant, "verbo": "DONAR", "col_icono": Color(1.0, 0.82, 0.25),
				"desc": "El dinero pasa de tu bolsillo al de J%d. No se puede deshacer." % (donar_a + 1)}))


func _cambiar_seccion(s: String) -> void:
	donando = false
	donar_a = -1
	seccion = s
	sel = 0
	slot_abierto = -1
	_scroll = 0
	_seguir_sel = true
	_confirmar_t = 0.0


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


# ------------------------------------------------------------------ entrada

func _process(dt: float) -> void:
	if not visible:
		return
	_t += dt
	var secs := _secciones_visibles()
	if not secs.has(seccion):
		seccion = secs[0]
	_construir_items()
	var si := secs.find(seccion)
	var sel_antes := sel
	# LB/RB cambian de sección siempre; izq/der también, salvo en la bahía, donde saltan de columna
	if Entrada.pulsado(dispositivo, "repostar"):
		_cambiar_seccion(secs[(si - 1 + secs.size()) % secs.size()])
	if Entrada.pulsado(dispositivo, "arma"):
		_cambiar_seccion(secs[(si + 1) % secs.size()])
	for lado in ["izq", "der"]:
		if Entrada.pulsado(dispositivo, lado):
			if not _saltar_columna(lado == "der"):
				_cambiar_seccion(secs[(si + (1 if lado == "der" else -1) + secs.size()) % secs.size()])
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
	if Entrada.pulsado(dispositivo, "aceptar"):
		_comprar()
	if Entrada.pulsado(dispositivo, "motor"):
		listo = not listo
	if _confirmar_t > 0.0:
		_confirmar_t -= dt
	if _mensaje_t > 0.0:
		_mensaje_t -= dt
	var mat := fondo.material as ShaderMaterial
	var s := size
	if s.x > 1.0 and s.y > 1.0:
		mat.set_shader_parameter("px", s)
		mat.set_shader_parameter("radio", 12.0 * e)
		if vitrina.size.x > 1.0:
			mat.set_shader_parameter("hueco", Vector4(vitrina.position.x / s.x, vitrina.position.y / s.y, vitrina.size.x / s.x, vitrina.size.y / s.y))
		else:
			mat.set_shader_parameter("hueco", Vector4.ZERO)
	lienzo.queue_redraw()


## Toque o clic en coordenadas de esta vista (lo manda Main)
func pulsar(p: Vector2) -> void:
	for q in _r_secciones:
		if (q[0] as Rect2).has_point(p):
			_cambiar_seccion(q[1])
			return
	if _r_donar.has_point(p):
		abrir_donar()
		return
	if _r_listo.has_point(p):
		listo = not listo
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


## Dedo: al soltar sin moverse es un toque; arrastrando arriba/abajo se desplaza la lista de piezas
func tocar(p: Vector2) -> void:
	_toque_ini = p
	_arrastrando = false
	_scroll_ini = _scroll


func mover(p: Vector2) -> void:
	var d := p - _toque_ini
	if not _arrastrando and d.length() > 14.0 * e and _r_zona.has_point(_toque_ini):
		_arrastrando = true
	if _arrastrando and _paso_fila > 1.0:
		_scroll = maxi(0, _scroll_ini - int(round(d.y / _paso_fila)))
		_seguir_sel = false


func soltar(p: Vector2) -> void:
	if not _arrastrando:
		pulsar(p)
	_arrastrando = false


func _es_compra(it: Dictionary) -> bool:
	return str(it["precio"]).ends_with("€")


func _precio(it: Dictionary) -> int:
	var s := str(it["precio"]).replace("€", "").replace(".", "").strip_edges()
	return int(s) if s.is_valid_int() else 0


## Compra con el botón (o ACEPTAR). Si cuesta más de la mitad de lo que tienes, pide confirmar.
func _comprar() -> void:
	if sel < 0 or sel >= _items.size():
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


## Fuente: la monoespaciada (técnica) para datos y etiquetas pequeñas; mono = -1 la elige sola
func _fuente(tam: float, mono: int) -> Font:
	if mono == 1 or (mono == -1 and tam <= 12.0):
		return _mono
	return _font


func _cortar(t: String, fs: int, ancho: float, f: Font = null) -> String:
	if f == null:
		f = _font
	if ancho <= 0.0 or f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= ancho:
		return t
	var n := t.length()
	while n > 1 and f.get_string_size(t.substr(0, n) + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > ancho:
		n -= 1
	return t.substr(0, n) + "…"


## Texto con su línea base en pos
func _txt(t: String, pos: Vector2, tam: float, col: Color, ancho := -1.0, alin := HORIZONTAL_ALIGNMENT_LEFT, borde := true, mono := -1) -> void:
	var fs := _fs(tam)
	var f := _fuente(tam, mono)
	var tt := _cortar(t, fs, ancho, f)
	if borde:
		lienzo.draw_string_outline(f, pos, tt, alin, ancho, fs, maxi(2, int(3.0 * e)), Color(0, 0, 0, 0.7))
	lienzo.draw_string(f, pos, tt, alin, ancho, fs, col)


## Texto centrado en vertical dentro de r
func _txt_en(r: Rect2, t: String, tam: float, col: Color, alin := HORIZONTAL_ALIGNMENT_LEFT, borde := true, mono := -1) -> void:
	var fs := _fs(tam)
	_txt(t, Vector2(r.position.x, r.position.y + r.size.y * 0.5 + fs * 0.36), tam, col, r.size.x, alin, borde, mono)


func _ancho(t: String, tam: float, mono := -1) -> float:
	return _fuente(tam, mono).get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, _fs(tam)).x


## Cabecera de bloque técnica: marca de color, código y título en mayúsculas, con una línea fina
func _rotulo(pos: Vector2, ancho: float, codigo: String, titulo: String, acento: Color, derecha := "") -> void:
	var fs := 11.0
	lienzo.draw_rect(Rect2(pos.x, pos.y - _fs(fs) * 0.85, 3.0 * e, _fs(fs) * 1.0), acento)
	var x := pos.x + 7.0 * e
	if codigo != "":
		_txt(codigo, Vector2(x, pos.y), fs, acento, -1.0, HORIZONTAL_ALIGNMENT_LEFT, false, 1)
		x += _ancho(codigo, fs, 1) + 6.0 * e
	_txt(titulo, Vector2(x, pos.y), fs, Color(0.86, 0.9, 0.94), pos.x + ancho - x, HORIZONTAL_ALIGNMENT_LEFT, false, 1)
	var xf := x + _ancho(titulo, fs, 1) + 8.0 * e
	var xd := pos.x + ancho
	if derecha != "":
		xd -= _ancho(derecha, fs, 1) + 8.0 * e
		_txt(derecha, Vector2(pos.x, pos.y), fs, Color(0.86, 0.9, 0.94), ancho, HORIZONTAL_ALIGNMENT_RIGHT, false, 1)
	if xd > xf:
		lienzo.draw_line(Vector2(xf, pos.y - _fs(fs) * 0.32), Vector2(xd, pos.y - _fs(fs) * 0.32), Color(1, 1, 1, 0.1), 1.0)


## Escuadras en las esquinas (marco técnico)
func _esquinas(r: Rect2, col: Color, largo := 12.0) -> void:
	var l := largo * e
	var g := maxf(1.5, 2.0 * e)
	for c in [[r.position, Vector2(1, 1)], [Vector2(r.end.x, r.position.y), Vector2(-1, 1)], [r.end, Vector2(-1, -1)], [Vector2(r.position.x, r.end.y), Vector2(1, -1)]]:
		var p: Vector2 = c[0]
		var d: Vector2 = c[1]
		lienzo.draw_line(p, p + Vector2(d.x * l, 0), col, g)
		lienzo.draw_line(p, p + Vector2(0, d.y * l), col, g)


func _caja(r: Rect2, bg: Color, borde: Color, radio := 8.0, grosor := 1.5) -> void:
	_sb.bg_color = bg
	_sb.border_color = borde
	_sb.set_border_width_all(int(maxf(1.0, grosor * e)) if borde.a > 0.0 else 0)
	_sb.set_corner_radius_all(int(radio * e))
	_sb.anti_aliasing = true
	_sb.shadow_size = 0
	lienzo.draw_style_box(_sb, r)


func _sombra(r: Rect2, radio := 10.0) -> void:
	_sb.bg_color = Color(0, 0, 0, 0)
	_sb.border_color = Color(0, 0, 0, 0)
	_sb.set_border_width_all(0)
	_sb.set_corner_radius_all(int(radio * e))
	_sb.shadow_color = Color(0, 0, 0, 0.45)
	_sb.shadow_size = int(10.0 * e)
	_sb.shadow_offset = Vector2(0, 3.0 * e)
	lienzo.draw_style_box(_sb, r)
	_sb.shadow_size = 0


func _grad_v(r: Rect2, arriba: Color, abajo: Color) -> void:
	lienzo.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([arriba, arriba, abajo, abajo]))


func _grad_h(r: Rect2, izq: Color, der: Color) -> void:
	lienzo.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([izq, der, der, izq]))


func _icono(tipo: String, r: Rect2, col: Color) -> void:
	Icono.pintar(lienzo, tipo, col, r)


func _linea_disc(a: Vector2, b: Vector2, col: Color, ancho: float, paso: float, fase: float) -> void:
	var l := a.distance_to(b)
	if l < 1.0:
		return
	var dir := (b - a) / l
	var x := fmod(fase, paso * 2.0) - paso * 2.0
	while x < l:
		var x0 := maxf(0.0, x)
		var x1 := minf(l, x + paso)
		if x1 > x0:
			lienzo.draw_line(a + dir * x0, a + dir * x1, col, ancho)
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
		return Color(1.0, 0.55, 0.28)
	if float(p.get("gas", 0.0)) > 0.0:
		return Color(0.36, 0.68, 1.0)
	if p.get("raro", false):
		return Color(0.78, 0.48, 1.0)
	return Color(0.7, 0.85, 0.6)


# ------------------------------------------------------------------ dibujo

func _pintar() -> void:
	if _items.is_empty():
		return
	var secs := _secciones_visibles()
	var r := _ranura()
	var cfg := _cfg()
	var s := size
	e = clampf(minf(s.y / 600.0, s.x / 1000.0), 0.45, 1.8)
	var m := 8.0 * e
	sel = clampi(sel, 0, _items.size() - 1)
	var it_sel: Dictionary = _items[sel]
	var previa: Dictionary = it_sel.get("previa", {})
	var tele := _tele(cfg)
	var tele_n := _tele(previa)
	_r_tarjetas.clear()

	# ---- cabecera con cinta de peligro
	var hh := 44.0 * e
	_grad_v(Rect2(0, 0, s.x, hh), Color(0.17, 0.14, 0.1, 0.96), Color(0.09, 0.075, 0.055, 0.96))
	var cinta := 5.0 * e
	var paso := 22.0 * e
	var fase := fmod(_t * 30.0 * e, paso)
	lienzo.draw_rect(Rect2(0, hh, s.x, cinta), Color(0.06, 0.05, 0.03))
	var xx := -paso * 2.0 + fase
	while xx < s.x + paso:
		lienzo.draw_colored_polygon(PackedVector2Array([Vector2(xx, hh + cinta), Vector2(xx + paso * 0.5, hh), Vector2(xx + paso, hh), Vector2(xx + paso * 0.5, hh + cinta)]), Color(0.85, 0.64, 0.2, 0.85))
		xx += paso
	# J1 + ruta de dónde estás (GARAJE › MOTOR › SLOT 3) + dinero
	var yb := hh * 0.5 + _fs(20) * 0.36
	var chip := Rect2(m * 1.5, hh * 0.5 - 13.0 * e, 40.0 * e, 26.0 * e)
	_caja(chip, color.darkened(0.2), Color(0, 0, 0, 0), 4.0)
	_txt_en(chip, "J%d" % (jugador + 1), 17, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, false, 1)
	var x := chip.end.x + 12.0 * e
	var c_sec: Color = Datos.COLOR_SECCION.get(seccion, Color.GRAY)
	var ruta := ["GARAJE", seccion]
	if slot_abierto >= 0:
		ruta.append("SLOT %d" % (slot_abierto + 1))
	if donando:
		ruta.append("DONAR")
	for k in ruta.size():
		var trozo: String = ruta[k]
		var col_t := Color(0.6, 0.62, 0.66) if k == 0 else (c_sec.lightened(0.45) if k == 1 else AMARILLO)
		_txt(trozo, Vector2(x, yb), 20, col_t, -1.0, HORIZONTAL_ALIGNMENT_LEFT, true, 1)
		x += _ancho(trozo, 20, 1)
		if k < ruta.size() - 1:
			_txt("  ›  ", Vector2(x, yb), 20, Color(1, 1, 1, 0.35), -1.0, HORIZONTAL_ALIGNMENT_LEFT, false, 1)
			x += _ancho("  ›  ", 20, 1)
	var dinero := "%s €" % _miles(int(r["dinero"]))
	var info := ""
	if carrera:
		info = "CARRERA %02d · %s" % [numero, carrera.clima.nombre().to_upper()]
	var xr := s.x - m * 1.5
	var wd := _ancho(dinero, 22, 1)
	var rd := Rect2(xr - wd - 20.0 * e, hh * 0.5 - 15.0 * e, wd + 20.0 * e, 30.0 * e)
	_caja(rd, Color(0.1, 0.25, 0.12, 0.9), Color(0.45, 0.9, 0.45, 0.5), 4.0)
	_txt_en(rd, dinero, 22, Color(0.62, 1.0, 0.6), HORIZONTAL_ALIGNMENT_CENTER, false, 1)
	# botón de donar, pegado al dinero (solo si hay más jugadores)
	_r_donar = Rect2()
	if not destinos.is_empty():
		var wdo := _ancho("DONAR", 16) + 24.0 * e
		_r_donar = Rect2(rd.position.x - wdo - 8.0 * e, rd.position.y, wdo, rd.size.y)
		_caja(_r_donar, Color(0.95, 0.71, 0.2, 1.0 if donando else 0.9), Color(1, 1, 1, 0.5), 4.0)
		_txt_en(_r_donar, "DONAR", 16, Color(0.12, 0.08, 0.02), HORIZONTAL_ALIGNMENT_CENTER, false)
		rd = Rect2(_r_donar.position, Vector2(rd.end.x - _r_donar.position.x, rd.size.y))
	if info != "" and rd.position.x - _ancho(info, 13, 1) - 16.0 * e > x:
		_txt(info, Vector2(rd.position.x - _ancho(info, 13, 1) - 14.0 * e, hh * 0.5 + _fs(13) * 0.36), 13, GRIS, -1.0, HORIZONTAL_ALIGNMENT_LEFT, false, 1)
	var y0 := hh + cinta + m
	var h_cuerpo := s.y - y0 - m

	# ---- columnas
	var cw := 186.0 * e
	var resto := s.x - cw - 3.0 * m
	var spw := clampf(resto * 0.46, 330.0 * e, 540.0 * e)
	var cwid := resto - spw - m
	if cwid < 330.0 * e:
		spw = 0.0
		cwid = resto
	var cx := cw + 2.0 * m

	_pintar_pestanas(secs, Rect2(m, y0, cw, h_cuerpo))
	_pintar_centro(Rect2(cx, y0, cwid, h_cuerpo), cfg, previa)
	if spw > 0.0:
		_pintar_telemetria(Rect2(s.x - spw - m, y0, spw, h_cuerpo), cfg, it_sel, tele, tele_n)
	else:
		vitrina = Rect2()
		_r_comprar = Rect2()

	# ---- aviso
	if _mensaje_t > 0.0:
		var fs := 20.0
		var w := _ancho(_mensaje, fs) + 40.0 * e
		var rr := Rect2(s.x * 0.5 - w * 0.5, hh + cinta + 4.0 * e, w, 36.0 * e)
		var a := clampf(_mensaje_t * 3.0, 0.0, 1.0)
		_sombra(rr)
		_caja(rr, Color(0.95, 0.71, 0.2, 0.95 * a), Color(1, 1, 1, 0.6 * a), 18.0)
		_txt_en(rr, _mensaje, fs, Color(0.12, 0.08, 0.02, a), HORIZONTAL_ALIGNMENT_CENTER, false)


func _pintar_pestanas(secs: Array, col: Rect2) -> void:
	_r_secciones.clear()
	var alto_listo := 56.0 * e
	var hueco := 5.0 * e
	var bh := minf(52.0 * e, (col.size.y - alto_listo - 2.0 * hueco) / maxf(1.0, secs.size()))
	var y := col.position.y
	for sec in secs:
		var activo: bool = sec == seccion
		var c: Color = Datos.COLOR_SECCION.get(sec, Color.GRAY)
		var ext := 10.0 * e if activo else 0.0
		var rr := Rect2(col.position.x, y, col.size.x + ext, bh - hueco)
		_r_secciones.append([Rect2(rr.position, Vector2(col.size.x + 10.0 * e, rr.size.y)), sec])
		var corte := rr.size.y * 0.35
		var pts := PackedVector2Array([rr.position, Vector2(rr.end.x - corte, rr.position.y), Vector2(rr.end.x, rr.position.y + corte),
			rr.end, Vector2(rr.position.x, rr.end.y)])
		var c1 := c.lightened(0.28) if activo else c.darkened(0.35)
		var c2 := c.darkened(0.35) if activo else c.darkened(0.78)
		var c1b := c1.darkened(0.25)
		var c2b := c2.darkened(0.25)
		if not activo:
			c1.a = 0.92
			c2.a = 0.85
			c1b.a = 0.92
			c2b.a = 0.85
		lienzo.draw_polygon(pts, PackedColorArray([c1, c2, c2, c2b, c1b]))
		# brillo arriba
		lienzo.draw_line(rr.position + Vector2(2.0 * e, 1.5 * e), Vector2(rr.end.x - corte, rr.position.y + 1.5 * e), Color(1, 1, 1, 0.35 if activo else 0.12), maxf(1.0, 1.5 * e))
		if activo:
			# destello que recorre la pestaña
			var fx := rr.position.x + fmod(_t * 0.6, 1.6) * rr.size.x * 1.25 - rr.size.x * 0.25
			var bw := 26.0 * e
			if fx > rr.position.x and fx + bw < rr.end.x - corte:
				lienzo.draw_colored_polygon(PackedVector2Array([Vector2(fx, rr.end.y), Vector2(fx + bw * 0.6, rr.position.y), Vector2(fx + bw, rr.position.y), Vector2(fx + bw * 0.4, rr.end.y)]), Color(1, 1, 1, 0.12))
			var borde := pts.duplicate()
			borde.append(pts[0])
			lienzo.draw_polyline(borde, AMARILLO, maxf(1.5, 2.0 * e), true)
		var ics := rr.size.y - 10.0 * e
		_icono(_icono_seccion(sec), Rect2(rr.position + Vector2(6.0 * e, 5.0 * e), Vector2(ics, ics)), Color(1, 1, 1, 0.95 if activo else 0.7))
		var av := _aviso_seccion(sec)
		var w_av := 0.0
		if int(av[0]) > 0 or str(av[1]) != "":
			var ta: String = av[1]
			w_av = maxf(_ancho(ta, 12, 1) + 10.0 * e, rr.size.y * 0.5)
			var ra := Rect2(rr.end.x - corte * 0.6 - w_av - 4.0 * e, rr.get_center().y - 9.0 * e, w_av, 18.0 * e)
			var ca: Color = [Color(0.3, 0.33, 0.36), Color(0.95, 0.72, 0.2), Color(0.92, 0.25, 0.2)][int(av[0])]
			if int(av[0]) == 2:
				ca = ca.lerp(Color(1, 0.5, 0.45), 0.5 + 0.5 * sin(_t * 6.0))
			_caja(ra, ca, Color(0, 0, 0, 0), 9.0)
			_txt_en(ra, ta, 12, Color(0.08, 0.05, 0.03) if int(av[0]) > 0 else Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, false, 1)
		_txt_en(Rect2(rr.position.x + ics + 12.0 * e, rr.position.y, rr.size.x - ics - 18.0 * e - corte * 0.5 - w_av, rr.size.y), sec,
			16 if activo else 14, Color.WHITE if activo else Color(0.85, 0.85, 0.85))
		y += bh
	# LISTO
	_r_listo = Rect2(col.position.x, col.end.y - alto_listo, col.size.x, alto_listo)
	var pulso := 0.5 + 0.5 * sin(_t * 4.0)
	var cv := Color(0.25, 0.85, 0.3) if listo else Color(0.15, 0.55, 0.2).lerp(Color(0.2, 0.7, 0.25), pulso)
	_sombra(_r_listo)
	_caja(_r_listo, Color(0, 0, 0, 0), Color(0, 0, 0, 0), 10.0)
	lienzo.draw_polygon(PackedVector2Array([_r_listo.position, Vector2(_r_listo.end.x, _r_listo.position.y), _r_listo.end, Vector2(_r_listo.position.x, _r_listo.end.y)]),
		PackedColorArray([cv.lightened(0.25), cv.lightened(0.1), cv.darkened(0.35), cv.darkened(0.2)]))
	lienzo.draw_rect(_r_listo, Color(0.7, 1, 0.7, 0.8), false, maxf(1.5, 2.0 * e))
	var tecla := _tecla_listo()
	if tecla != "":
		_txt_en(Rect2(_r_listo.position.x, _r_listo.position.y, _r_listo.size.x, _r_listo.size.y * 0.72), "ESPERANDO…" if listo else "¡LISTO!", 22, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		_txt(tecla, Vector2(_r_listo.position.x, _r_listo.end.y - 7.0 * e), 11, Color(0.85, 1, 0.85), _r_listo.size.x, HORIZONTAL_ALIGNMENT_CENTER, false, 1)
	else:
		_txt_en(_r_listo, "ESPERANDO…" if listo else "¡LISTO!", 24, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)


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
	return str({"CARROCERÍA": "carroceria", "MOTOR": "motor", "TRANSMISIÓN": "caja", "RUEDAS": "rueda",
		"CHASIS": "muelle", "AERO": "aleron", "GASOLINA": "garrafa", "CHATARRERÍA": "tecnico",
		"DESGUACE": "quitar", "ARMAS": "torreta", "LOCURAS": "cohete", "NEGOCIO": "dinero", "CASA": "tostadora", "NITRO": "nitro"}.get(sec, "listo"))


func _panel(r: Rect2) -> void:
	_sombra(r, 12.0)
	_caja(r, Color(0.07, 0.062, 0.052, 0.9), Color(1, 1, 1, 0.07), 6.0)
	_esquinas(r, Color(1, 1, 1, 0.22), 10.0)


func _pintar_centro(c: Rect2, cfg: Dictionary, previa: Dictionary) -> void:
	var bahia := seccion == "MOTOR" and slot_abierto < 0
	var alto_barras := 44.0 * e
	var r_barras := Rect2(c.position.x, c.end.y - alto_barras, c.size.x, alto_barras)
	var zona: Rect2
	if bahia:
		var bh := c.size.y * 0.5
		var rb := Rect2(c.position, Vector2(c.size.x, bh))
		_pintar_bahia(rb, cfg, previa)
		var rm := Rect2(c.position.x, rb.end.y + 6.0 * e, c.size.x, 44.0 * e)
		_pintar_mezcla(rm, cfg, previa)
		zona = Rect2(c.position.x, rm.end.y + 6.0 * e, c.size.x, r_barras.position.y - rm.end.y - 12.0 * e)
	else:
		var rt := Rect2(c.position, Vector2(c.size.x, 22.0 * e))
		var col: Color = Datos.COLOR_SECCION.get(seccion, Color.GRAY)
		var sub := "%d OPCIONES" % _items.size()
		var tit := "PIEZAS · " + seccion
		if slot_abierto >= 0:
			tit = "SLOT %d · ELIGE PIEZA" % (slot_abierto + 1)
		elif seccion == "CHATARRERÍA":
			tit = "CHATARRERÍA · %d RAREZAS POR CARRERA" % (4 + Datos.eco_nivel(Datos.ranuras[ranura_idx], "surtido"))
		elif seccion == "DESGUACE":
			tit = "DESGUACE · QUITAR ALIGERA"
		elif donando:
			tit = "DONAR · ¿A QUIÉN?" if donar_a < 0 else "DONAR A J%d · ¿CUÁNTO?" % (donar_a + 1)
		elif seccion == "NEGOCIO":
			tit = "NEGOCIO · GANA MÁS PASTA EN CADA CARRERA"
		elif seccion == "ARMAS":
			tit = "ARMAS · SOLO PARA TI"
		_rotulo(Vector2(rt.position.x + 4.0 * e, rt.position.y + 15.0 * e), rt.size.x - 8.0 * e, "01", tit, col.lightened(0.35), sub)
		zona = Rect2(c.position.x, rt.end.y + 6.0 * e, c.size.x, r_barras.position.y - rt.end.y - 12.0 * e)
	_pintar_tarjetas(zona, bahia)
	_pintar_barras(r_barras, cfg, previa)


func _pintar_bahia(rb: Rect2, cfg: Dictionary, previa: Dictionary) -> void:
	_panel(rb)
	var mo := Datos.motor(cfg["motor"])
	var c_sec: Color = Datos.COLOR_SECCION.get("MOTOR", Color.RED)
	_rotulo(rb.position + Vector2(12.0 * e, 22.0 * e), rb.size.x - 24.0 * e, "01", "BAHÍA · " + str(mo["nombre"]).to_upper(), c_sec.lightened(0.3),
		"%d SLOTS · %d KG" % [int(mo["slots"]), int(mo["peso"])])
	var slots: Array = cfg["slots"]
	var n := slots.size()
	var izq := int(ceil(n / 2.0))
	var der := n - izq
	var top := rb.position.y + 38.0 * e
	var alto := rb.end.y - top - 10.0 * e
	var tw := clampf(rb.size.x * 0.22, 90.0 * e, 150.0 * e)
	var filas := maxi(izq, 1)
	var th := minf(84.0 * e, (alto - (filas - 1) * 8.0 * e) / filas)
	var motor_r := Rect2(rb.position.x + tw + 34.0 * e, top + 4.0 * e, rb.size.x - 2.0 * tw - 68.0 * e, alto - 8.0 * e)
	# índices de las tarjetas de cada slot
	var idx_slot := {}
	for i in _items.size():
		if _items[i].has("slot"):
			idx_slot[int(_items[i]["slot"])] = i
	var tiles: Array = []
	for i in n:
		var lado := 0 if i < izq else 1
		var fila := i if lado == 0 else i - izq
		var cuantas := izq if lado == 0 else der
		var y := top + (alto - (cuantas * th + (cuantas - 1) * 8.0 * e)) * 0.5 + fila * (th + 8.0 * e)
		var x := rb.position.x + 12.0 * e if lado == 0 else rb.end.x - tw - 12.0 * e
		tiles.append([Rect2(x, y, tw, th), lado, i])
	# tubos animados del slot al motor
	for q in tiles:
		var tr: Rect2 = q[0]
		var pid: String = slots[int(q[2])]
		if pid == "":
			continue
		var cc := _color_pieza(pid)
		var a := Vector2(tr.end.x if int(q[1]) == 0 else tr.position.x, tr.get_center().y)
		var b := Vector2(motor_r.position.x + motor_r.size.x * (0.22 if int(q[1]) == 0 else 0.78), motor_r.get_center().y + (tr.get_center().y - motor_r.get_center().y) * 0.4)
		lienzo.draw_line(a, b, Color(cc.r, cc.g, cc.b, 0.25), 6.0 * e)
		_linea_disc(a, b, cc, 2.5 * e, 7.0 * e, _t * 40.0 * e * (1.0 if int(q[1]) == 0 else -1.0) * -1.0)
	_pintar_motor(motor_r, str(cfg["motor"]), bool(cfg["roto"]))
	for q in tiles:
		var tr: Rect2 = q[0]
		var i: int = q[2]
		var pid: String = slots[i]
		var idx: int = idx_slot.get(i, -1)
		var elegido := idx == sel
		if idx >= 0:
			_r_tarjetas.append([tr, idx])
		if pid == "":
			_caja(tr, Color(1, 1, 1, 0.03), Color(0, 0, 0, 0), 10.0)
			var pts := [tr.position, Vector2(tr.end.x, tr.position.y), tr.end, Vector2(tr.position.x, tr.end.y), tr.position]
			for k in 4:
				_linea_disc(pts[k], pts[k + 1], AMARILLO if elegido else Color(0.6, 0.56, 0.5), maxf(1.0, 2.0 * e), 6.0 * e, 0.0)
			_txt_en(tr, "+ SLOT %d" % (i + 1), 16, AMARILLO if elegido else Color(0.75, 0.7, 0.62), HORIZONTAL_ALIGNMENT_CENTER)
		else:
			var cc := _color_pieza(pid)
			_sombra(tr)
			_caja(tr, cc.darkened(0.72), AMARILLO if elegido else cc, 10.0, 3.0 if elegido else 2.0)
			_grad_v(Rect2(tr.position + Vector2(3, 3) * e, Vector2(tr.size.x - 6.0 * e, tr.size.y * 0.45)), Color(1, 1, 1, 0.08), Color(1, 1, 1, 0.0))
			var ics := minf(tr.size.y - 26.0 * e, tr.size.x * 0.5)
			_icono(str(Datos.pieza(pid).get("icono", "motor")), Rect2(tr.get_center().x - ics * 0.5, tr.position.y + 4.0 * e, ics, ics), cc.lightened(0.45))
			_txt(str(Datos.pieza(pid)["nombre"]).to_upper(), Vector2(tr.position.x + 4.0 * e, tr.end.y - 7.0 * e), 13, Color.WHITE, tr.size.x - 8.0 * e, HORIZONTAL_ALIGNMENT_CENTER)
		if elegido:
			var g := 0.5 + 0.5 * sin(_t * 6.0)
			lienzo.draw_rect(tr.grow(3.0 * e), Color(1, 0.85, 0.35, 0.25 + 0.3 * g), false, maxf(1.0, 2.0 * e))


func _cilindros(id: String) -> Array:
	match id:
		"mono50", "micro74":
			return [1, "linea"]
		"bici125":
			return [2, "linea"]
		"tres600":
			return [3, "linea"]
		"cuatro16", "diesel25":
			return [4, "linea"]
		"seis30":
			return [6, "linea"]
		"bloque7":
			return [7, "linea"]
		"v8":
			return [8, "v"]
		"v10":
			return [10, "v"]
		"v12lancha":
			return [12, "v"]
		"w16":
			return [16, "v"]
		"rotativo":
			return [2, "rotor"]
		"radial":
			return [9, "estrella"]
	return [4, "linea"]


func _pintar_motor(r: Rect2, id: String, roto: bool) -> void:
	var cil := _cilindros(id)
	var n: int = cil[0]
	var tipo: String = cil[1]
	var vib := Vector2(sin(_t * 47.0), cos(_t * 39.0)) * 0.8 * e
	var gris := Color(0.42, 0.44, 0.48)
	var oscuro := Color(0.16, 0.17, 0.19)
	var claro := Color(0.6, 0.63, 0.68)
	if roto:
		gris = Color(0.45, 0.32, 0.28)
		claro = Color(0.6, 0.42, 0.36)
	var cen := r.get_center() + vib
	var u := minf(r.size.x / 300.0, r.size.y / 220.0) * 1.0
	match tipo:
		"estrella":
			var rad := 74.0 * u
			for k in n:
				var a := TAU * k / n - PI * 0.5
				var d := Vector2(cos(a), sin(a))
				var p1 := cen + d * rad * 0.55
				var p2 := cen + d * rad * 1.25
				lienzo.draw_line(p1, p2, oscuro, 26.0 * u)
				lienzo.draw_line(p1, p2, claro, 20.0 * u)
				for f in 4:
					var pf := p1.lerp(p2, 0.3 + f * 0.18)
					lienzo.draw_line(pf - Vector2(-d.y, d.x) * 13.0 * u, pf + Vector2(-d.y, d.x) * 13.0 * u, gris, 2.0 * u)
			lienzo.draw_circle(cen, rad * 0.62, oscuro)
			lienzo.draw_circle(cen, rad * 0.55, gris)
			lienzo.draw_circle(cen, rad * 0.2, oscuro)
		"rotor":
			var rr := Rect2(cen - Vector2(110, 70) * u, Vector2(220, 140) * u)
			_caja(rr, gris, oscuro, 60.0 * u / e, 4.0 * u / e)
			for j in 2:
				var c2 := cen + Vector2((j - 0.5) * 100.0 * u, 0)
				lienzo.draw_circle(c2, 46.0 * u, oscuro)
				var pts := PackedVector2Array()
				for k in 3:
					var a := _t * 9.0 * (1.0 if j == 0 else -1.0) + TAU * k / 3.0
					pts.append(c2 + Vector2(cos(a), sin(a)) * 38.0 * u)
				lienzo.draw_colored_polygon(pts, claro)
				lienzo.draw_circle(c2, 8.0 * u, oscuro)
		_:
			var filas := 2 if tipo == "v" else 1
			var por_fila := int(ceil(float(n) / filas))
			var bw := clampf(por_fila * 52.0 * u, 120.0 * u, 280.0 * u)
			var bloque := Rect2(cen.x - bw * 0.5 - 10.0 * u, cen.y - 6.0 * u, bw + 20.0 * u, 92.0 * u)
			for f in filas:
				var off := Vector2(14.0 * u, -22.0 * u) * (filas - 1 - f)
				var cwid := bw / por_fila
				for k in por_fila:
					var cr := Rect2(cen.x - bw * 0.5 + k * cwid + 4.0 * u + off.x, cen.y - 72.0 * u + off.y, cwid - 8.0 * u, 70.0 * u)
					var tono := claro.darkened(0.25 * (filas - 1 - f))
					_caja(cr, tono, oscuro, 6.0 * u / e, 3.0 * u / e)
					lienzo.draw_circle(Vector2(cr.get_center().x, cr.position.y), minf(cwid * 0.22, 10.0 * u), oscuro)
					# chispa de bujía según el orden de encendido
					var fase := fmod(_t * 14.0 + (k + f * 0.5) * 2.4, float(por_fila))
					if fase < 0.35 and not roto:
						lienzo.draw_circle(Vector2(cr.get_center().x, cr.position.y), minf(cwid * 0.14, 6.0 * u), Color(1, 0.9, 0.5))
			_caja(bloque, gris, oscuro, 10.0 * u / e, 4.0 * u / e)
			lienzo.draw_rect(Rect2(bloque.position + Vector2(10, 10) * u, Vector2(bloque.size.x - 20.0 * u, 30.0 * u)), claro.darkened(0.1))
			# polea con correa girando
			var pc := Vector2(bloque.position.x - 4.0 * u, bloque.end.y - 26.0 * u)
			lienzo.draw_circle(pc, 20.0 * u, oscuro)
			lienzo.draw_circle(pc, 15.0 * u, gris.darkened(0.2))
			for k in 3:
				var a := _t * 12.0 + TAU * k / 3.0
				lienzo.draw_line(pc, pc + Vector2(cos(a), sin(a)) * 14.0 * u, oscuro, 3.0 * u)
			lienzo.draw_circle(Vector2(cen.x, bloque.end.y - 26.0 * u), 18.0 * u, oscuro)
	if roto:
		_txt("ROTO −30 %", Vector2(r.position.x, r.end.y - 4.0 * e), 18, ROJO, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _pintar_mezcla(rm: Rect2, cfg: Dictionary, previa: Dictionary) -> void:
	_panel(rm)
	var pot := Datos.potencia(cfg)
	var mz: float = pot["mezcla"]
	var est := "equilibrada" if mz >= 0.75 and mz <= 1.3 else ("POBRE · riesgo" if mz > 1.3 else "RICA · gasta y humea")
	var colm := VERDE if mz >= 0.75 and mz <= 1.3 else (ROJO if mz > 1.3 else Color(0.5, 0.75, 1.0))
	var x0 := rm.position.x + 12.0 * e
	var w := rm.size.x - 24.0 * e
	var yb := rm.position.y + 17.0 * e
	_txt("GASOLINA %s" % _num(float(pot["gas"])), Vector2(x0, yb), 14, Color(0.45, 0.72, 1.0))
	_txt("MEZCLA %s · %s" % [_num(mz, 2), est], Vector2(x0, yb), 14, colm, w, HORIZONTAL_ALIGNMENT_CENTER)
	_txt("AIRE %s" % _num(float(pot["aire"])), Vector2(x0, yb), 14, Color(1, 0.6, 0.35), w, HORIZONTAL_ALIGNMENT_RIGHT)
	var barra := Rect2(x0, rm.position.y + 25.0 * e, w, 9.0 * e)
	var pos := func(v: float) -> float: return barra.position.x + barra.size.x * clampf((v - 0.4) / 1.4, 0.0, 1.0)
	lienzo.draw_polygon(PackedVector2Array([barra.position, Vector2(barra.end.x, barra.position.y), barra.end, Vector2(barra.position.x, barra.end.y)]),
		PackedColorArray([Color(0.25, 0.47, 0.8), Color(0.88, 0.4, 0.22), Color(0.88, 0.4, 0.22), Color(0.25, 0.47, 0.8)]))
	lienzo.draw_rect(Rect2(pos.call(0.75), barra.position.y, pos.call(1.3) - pos.call(0.75), barra.size.y), Color(0.3, 0.75, 0.32))
	if not previa.is_empty():
		var mzn: float = Datos.potencia(previa)["mezcla"]
		if absf(mzn - mz) > 0.005:
			var xn: float = pos.call(mzn)
			lienzo.draw_rect(Rect2(xn - 2.0 * e, barra.position.y - 5.0 * e, 4.0 * e, barra.size.y + 10.0 * e), AMARILLO)
	var xm: float = pos.call(mz)
	lienzo.draw_rect(Rect2(xm - 3.0 * e, barra.position.y - 5.0 * e, 6.0 * e, barra.size.y + 10.0 * e), Color.WHITE)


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
	var cols := 2 if zona.size.x > 520.0 * e else 1
	var gap := 6.0 * e
	var ch := 58.0 * e
	var filas := maxi(1, int(floor((zona.size.y + gap) / (ch + gap))))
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
	var flecha := 28.0 * e if filas_tot > filas else 0.0
	var cw := (zona.size.x - flecha - gap * (cols - 1)) / cols
	var c_sec: Color = Datos.COLOR_SECCION.get(seccion, Color.GRAY)
	for f in filas:
		for cc in cols:
			var k := (_scroll + f) * cols + cc
			if k >= lista.size():
				break
			var idx: int = lista[k]
			var it: Dictionary = _items[idx]
			var rr := Rect2(zona.position.x + cc * (cw + gap), zona.position.y + f * (ch + gap), cw, ch)
			_r_tarjetas.append([rr, idx])
			_tarjeta(rr, it, idx == sel, c_sec)
	if flecha > 0.0:
		var xa := zona.end.x - flecha + 4.0 * e
		_r_arriba = Rect2(xa, zona.position.y, flecha - 4.0 * e, zona.size.y * 0.5 - 3.0 * e)
		_r_abajo = Rect2(xa, zona.position.y + zona.size.y * 0.5 + 3.0 * e, flecha - 4.0 * e, zona.size.y * 0.5 - 3.0 * e)
		_caja(_r_arriba, Color(1, 1, 1, 0.08 if _scroll > 0 else 0.03), Color(0, 0, 0, 0), 6.0)
		_caja(_r_abajo, Color(1, 1, 1, 0.08 if _scroll + filas < filas_tot else 0.03), Color(0, 0, 0, 0), 6.0)
		_txt_en(_r_arriba, "▲", 16, AMARILLO if _scroll > 0 else Color(1, 1, 1, 0.2), HORIZONTAL_ALIGNMENT_CENTER)
		_txt_en(_r_abajo, "▼", 16, AMARILLO if _scroll + filas < filas_tot else Color(1, 1, 1, 0.2), HORIZONTAL_ALIGNMENT_CENTER)


func _tarjeta(rr: Rect2, it: Dictionary, elegida: bool, c_sec: Color) -> void:
	var puede: bool = it["puede"]
	_sombra(rr, 9.0)
	_caja(rr, Color(0.07, 0.06, 0.05, 0.92), AMARILLO if elegida else Color(1, 1, 1, 0.07), 9.0, 3.0 if elegida else 1.0)
	var fondo_c := c_sec.darkened(0.35 if elegida else 0.62)
	_grad_h(Rect2(rr.position + Vector2(2, 2) * e, Vector2(rr.size.x * 0.6, rr.size.y - 4.0 * e)), Color(fondo_c.r, fondo_c.g, fondo_c.b, 0.6), Color(fondo_c.r, fondo_c.g, fondo_c.b, 0.0))
	lienzo.draw_rect(Rect2(rr.position + Vector2(2.0 * e, 6.0 * e), Vector2(5.0 * e, rr.size.y - 12.0 * e)), c_sec.lightened(0.2))
	var ics := rr.size.y - 12.0 * e
	var ir := Rect2(rr.position + Vector2(12.0 * e, 6.0 * e), Vector2(ics, ics))
	_caja(ir, Color(0, 0, 0, 0.3), Color(0, 0, 0, 0), 7.0)
	_icono(str(it["icono"]), ir.grow(-3.0 * e), it["col_icono"])
	var tx := ir.end.x + 10.0 * e
	var precio: String = it["precio"]
	var wp := _ancho(precio, 16) + 6.0 * e
	var tw := rr.end.x - tx - 8.0 * e
	_txt(str(it["nombre"]), Vector2(tx, rr.position.y + 23.0 * e), 17, Color.WHITE if puede else Color(0.62, 0.58, 0.54), tw - wp - 6.0 * e)
	_txt(str(it["linea"]), Vector2(tx, rr.position.y + 44.0 * e), 13, Color(0.78, 0.8, 0.85), tw)
	var cp := ROJO if precio.begins_with("VENDIDO") else (VERDE if puede else Color(0.66, 0.56, 0.5))
	if precio == "MONTADO" or precio == "MONTADA":
		cp = TEAL
	_txt(precio, Vector2(rr.end.x - 8.0 * e - wp, rr.position.y + 23.0 * e), 16, cp, wp, HORIZONTAL_ALIGNMENT_RIGHT)


func _pintar_barras(rb: Rect2, cfg: Dictionary, previa: Dictionary) -> void:
	_panel(rb)
	var act := Datos.barras(cfg)
	var nue := Datos.barras(previa) if not previa.is_empty() else act
	var n := act.size()
	var w := (rb.size.x - 16.0 * e) / n
	for i in n:
		var x := rb.position.x + 8.0 * e + i * w
		var a: float = act[i][1]
		var b: float = nue[i][1]
		_txt(str(act[i][0]).replace("Potencia/peso", "Pot./peso"), Vector2(x + 2.0 * e, rb.position.y + 17.0 * e), 12, GRIS, w - 8.0 * e)
		var br := Rect2(x + 2.0 * e, rb.position.y + 25.0 * e, w - 10.0 * e, 8.0 * e)
		lienzo.draw_rect(br, Color(1, 1, 1, 0.08))
		_grad_h(Rect2(br.position, Vector2(br.size.x * minf(a, b), br.size.y)), Color(0.95, 0.5, 0.15), Color(1.0, 0.75, 0.25))
		if absf(b - a) > 0.002:
			lienzo.draw_rect(Rect2(br.position.x + br.size.x * minf(a, b), br.position.y, br.size.x * absf(b - a), br.size.y), VERDE if b > a else ROJO)


func _pintar_telemetria(R: Rect2, cfg: Dictionary, it: Dictionary, t: Dictionary, tn: Dictionary) -> void:
	var hay_n := not tn.is_empty()
	# sin vitrina: toda la columna para las estadísticas
	vitrina = Rect2()
	var P := R
	_sombra(P, 12.0)
	_caja(P, Color(0.035, 0.05, 0.065, 0.92), Color(TEAL.r, TEAL.g, TEAL.b, 0.18), 6.0)
	_esquinas(P, Color(TEAL.r, TEAL.g, TEAL.b, 0.7), 12.0)
	var x := P.position.x + 12.0 * e
	var w := P.size.x - 24.0 * e
	var y := P.position.y + 8.0 * e
	_rotulo(Vector2(x, y + 11.0 * e), w, "02", "SELECCIÓN", TEAL)
	y += 18.0 * e

	# pieza elegida
	var ics := 44.0 * e
	var ir := Rect2(x, y, ics, ics)
	_caja(ir, Color(1, 1, 1, 0.06), Color(0, 0, 0, 0), 8.0)
	_icono(str(it["icono"]), ir.grow(-4.0 * e), it["col_icono"])
	_txt(str(it["nombre"]), Vector2(ir.end.x + 10.0 * e, y + 18.0 * e), 18, Color.WHITE, w - ics - 10.0 * e)
	var dsc := str(it.get("desc", ""))
	if dsc == "":
		dsc = str(it["linea"])
	# la explicación entera (hasta 6 líneas): la gráfica de abajo se encoge lo que haga falta
	var fs_d := _fs(12)
	var alto_l := _font.get_height(fs_d)
	var lin := clampi(int(ceil(_font.get_multiline_string_size(dsc, HORIZONTAL_ALIGNMENT_LEFT, w - ics - 10.0 * e, fs_d).y / alto_l - 0.1)), 1, 6)
	lienzo.draw_multiline_string(_font, Vector2(ir.end.x + 10.0 * e, y + 34.0 * e), dsc, HORIZONTAL_ALIGNMENT_LEFT, w - ics - 10.0 * e, fs_d, lin, Color(0.78, 0.84, 0.9))
	y += maxf(ics + 10.0 * e, 34.0 * e + (lin - 1) * alto_l + 12.0 * e)

	# cuatro datos
	var datos := [["PUNTA km/h", float(t["top_kmh"]), float(tn.get("top_kmh", 0.0)), true, 0],
		["PAR Nm", float(t["par"]), float(tn.get("par", 0.0)), true, 0],
		["POTENCIA CV", float(t["hp"]), float(tn.get("hp", 0.0)), true, 0],
		["PESO kg", float(t["masa"]), float(tn.get("masa", 0.0)), false, 0]]
	var dw := (w - 3.0 * 6.0 * e) / 4.0
	var dh := 44.0 * e
	for i in 4:
		var d: Array = datos[i]
		var dr := Rect2(x + i * (dw + 6.0 * e), y, dw, dh)
		_caja(dr, Color(1, 1, 1, 0.045), Color(0, 0, 0, 0), 7.0)
		_txt(str(d[0]), Vector2(dr.position.x + 7.0 * e, dr.position.y + 15.0 * e), 11, GRIS, dw - 10.0 * e)
		var va := _miles(int(round(float(d[1]))))
		_txt(va, Vector2(dr.position.x + 7.0 * e, dr.position.y + 36.0 * e), 19, Color.WHITE, dw - 10.0 * e, HORIZONTAL_ALIGNMENT_LEFT, true, 1)
		if hay_n and absf(float(d[2]) - float(d[1])) >= 0.5:
			var mejor: bool = (float(d[2]) > float(d[1])) == bool(d[3])
			var dif := float(d[2]) - float(d[1])
			var vn := ("+" if dif > 0.0 else "−") + _miles(int(round(absf(dif))))
			var xv := dr.position.x + 10.0 * e + _ancho(va, 19, 1)
			var hueco := dr.end.x - xv - 4.0 * e
			if _ancho(vn, 13, 1) <= hueco:
				_txt(vn, Vector2(xv, dr.position.y + 36.0 * e), 13, VERDE if mejor else ROJO, hueco, HORIZONTAL_ALIGNMENT_LEFT, true, 1)
			else:
				_txt(vn, Vector2(dr.position.x, dr.position.y + 15.0 * e), 11, VERDE if mejor else ROJO, dr.size.x - 6.0 * e, HORIZONTAL_ALIGNMENT_RIGHT)
	y += dh + 4.0 * e
	if bool(t.get("limita_caja", false)):
		_txt("La CAJA DE CAMBIOS frena tu punta: súbela en TRANSMISIÓN (el motor ya da para más)", Vector2(x, y + 11.0 * e), 11, Color(1.0, 0.72, 0.25), w)
		y += 16.0 * e
	y += 6.0 * e

	# reparto del alto restante
	var alto_boton := 46.0 * e
	var alto_cons := 72.0 * e
	var alto_res := 24.0 * e if hay_n else 0.0
	var libre := P.end.y - 10.0 * e - alto_boton - 8.0 * e - alto_res - alto_cons - 8.0 * e - y
	var alto_curva := clampf(libre * 0.45, 60.0 * e, 120.0 * e) if libre > 110.0 * e else 0.0
	var alto_marchas := libre - alto_curva - (8.0 * e if alto_curva > 0.0 else 0.0)
	if alto_curva > 0.0:
		_pintar_curva(Rect2(x, y, w, alto_curva), t, tn)
	if alto_curva > 0.0:
		y += alto_curva + 8.0 * e
	_pintar_marchas(Rect2(x, y, w, alto_marchas), t, tn)
	y += alto_marchas + 8.0 * e
	_pintar_consumo(Rect2(x, y, w, alto_cons), t, tn)
	if hay_n:
		_pintar_resumen(Rect2(x, P.end.y - 10.0 * e - alto_boton - 4.0 * e - alto_res, w, alto_res), t, tn)

	# botón de comprar
	_r_comprar = Rect2(x, P.end.y - 10.0 * e - alto_boton, w, alto_boton)
	var precio: String = it["precio"]
	var accion := ("QUITAR · " + precio.trim_prefix("quitar ")) if precio.begins_with("quitar") else str(it.get("verbo", "COMPRAR")) + " · " + precio
	if precio in ["QUITAR", "MONTAR"]:
		accion = precio
	var activo: bool = it["puede"]
	if precio == "MONTADO" or precio == "MONTADA":
		accion = precio
		activo = false
	elif precio == "tuyo" or precio == "tuya" or precio == "montar":
		accion = "MONTAR"
	elif precio == "cambiar":
		accion = "CAMBIAR PIEZA"
	elif precio == "quitado":
		accion = "VOLVER A PONER"
	elif precio == "gratis":
		accion = "HACERLO · gratis"
	elif precio.begins_with("tienes"):
		accion = "MONTAR (" + precio + ")"
	elif precio.begins_with("VENDIDO"):
		accion = precio
		activo = false
	elif precio == "MÁX":
		accion = "AL MÁXIMO"
		activo = false
	elif precio == "":
		accion = "ACEPTAR"
	if it.has("nav"):
		accion = "ELEGIR"
	if it["icono"] == "listo":
		accion = "ESPERANDO A LOS DEMÁS" if listo else "¡LISTO PARA CORRER!"
		activo = true
	var confirma := _confirmar_t > 0.0
	if confirma:
		accion = "¿SEGURO? TOCA OTRA VEZ · " + precio
	var cb := (Color(1.0, 0.55, 0.25) if confirma else TEAL) if activo else Color(0.25, 0.3, 0.34)
	_sombra(_r_comprar)
	lienzo.draw_polygon(PackedVector2Array([_r_comprar.position, Vector2(_r_comprar.end.x, _r_comprar.position.y), _r_comprar.end, Vector2(_r_comprar.position.x, _r_comprar.end.y)]),
		PackedColorArray([cb.lightened(0.2), cb.lightened(0.1), cb.darkened(0.25), cb.darkened(0.15)]))
	if activo:
		var fx := _r_comprar.position.x + fmod(_t * 0.5, 1.4) * _r_comprar.size.x
		if fx + 30.0 * e < _r_comprar.end.x:
			lienzo.draw_colored_polygon(PackedVector2Array([Vector2(fx, _r_comprar.end.y), Vector2(fx + 18.0 * e, _r_comprar.position.y), Vector2(fx + 30.0 * e, _r_comprar.position.y), Vector2(fx + 12.0 * e, _r_comprar.end.y)]), Color(1, 1, 1, 0.18))
	_txt_en(_r_comprar, accion, 21, Color(0.02, 0.15, 0.13) if activo else Color(0.65, 0.7, 0.74), HORIZONTAL_ALIGNMENT_CENTER, false)


## Aceleración que tiene sentido para este coche: 0-100, 0-50 o 0 hasta casi su punta
func _arranque(t: Dictionary) -> Array:
	var top := float(t["top_kmh"])
	if top >= 105.0:
		return ["0-100", float(t["t100"])]
	if top >= 55.0:
		return ["0-50", float(t["t50"])]
	return ["0-%d" % int(float(t["v90"])), float(t["t90"])]


## Una línea grande con lo que cambia de verdad si compras lo elegido
func _pintar_resumen(r: Rect2, t: Dictionary, tn: Dictionary) -> void:
	var partes: Array = []
	var dv := float(tn["top_kmh"]) - float(t["top_kmh"])
	if absf(dv) >= 0.5:
		partes.append(["%+d km/h" % int(round(dv)), dv > 0.0])
	var a0 := _arranque(t)
	var a1 := _arranque(tn)
	if str(a0[0]) == str(a1[0]) and float(a0[1]) > 0.0 and float(a1[1]) > 0.0 and absf(float(a1[1]) - float(a0[1])) >= 0.05:
		var d := float(a1[1]) - float(a0[1])
		partes.append(["%s %s%s s" % [a0[0], "+" if d > 0.0 else "−", _num(absf(d))], d < 0.0])
	var da := float(tn["autonomia"]) - float(t["autonomia"])
	if absf(da) >= 1.0:
		partes.append(["autonomía %+d s" % int(round(da)), da > 0.0])
	var dm := float(tn["masa"]) - float(t["masa"])
	if absf(dm) >= 1.0:
		partes.append(["%+d kg" % int(round(dm)), dm < 0.0])
	var dr := float(tn["riesgo"]) - float(t["riesgo"])
	if absf(dr) >= 0.005:
		partes.append(["riesgo %+d %%" % int(round(dr * 100.0)), dr < 0.0])
	_caja(r, Color(1, 1, 1, 0.05), Color(0, 0, 0, 0), 4.0)
	if partes.is_empty():
		_txt_en(r.grow_individual(-8.0 * e, 0, 0, 0), "SIN CAMBIOS EN EL RENDIMIENTO", 13, GRIS, HORIZONTAL_ALIGNMENT_LEFT, false, 1)
		return
	var x := r.position.x + 8.0 * e
	_txt_en(Rect2(x, r.position.y, 60.0 * e, r.size.y), "CAMBIA", 11, GRIS, HORIZONTAL_ALIGNMENT_LEFT, false, 1)
	x += _ancho("CAMBIA", 11, 1) + 10.0 * e
	for q in partes:
		var s: String = q[0]
		var wq := _ancho(s, 15, 1)
		if x + wq > r.end.x - 6.0 * e:
			break
		_txt_en(Rect2(x, r.position.y, wq + 2.0, r.size.y), s, 15, VERDE if bool(q[1]) else ROJO, HORIZONTAL_ALIGNMENT_LEFT, false, 1)
		x += wq + 14.0 * e


func _pintar_curva(r: Rect2, t: Dictionary, tn: Dictionary) -> void:
	var ley := "— par  ‒ ‒ potencia"
	var w_ley := _ancho(ley, 11)
	if not tn.is_empty():
		w_ley += _ancho("con la pieza", 11) + 10.0 * e
		_txt("con la pieza", Vector2(r.position.x, r.position.y + 11.0 * e), 11, AMARILLO, r.size.x - _ancho(ley, 11) - 10.0 * e, HORIZONTAL_ALIGNMENT_RIGHT)
	_txt(ley, Vector2(r.position.x, r.position.y + 11.0 * e), 11, TEAL, r.size.x, HORIZONTAL_ALIGNMENT_RIGHT)
	_rotulo(Vector2(r.position.x, r.position.y + 11.0 * e), r.size.x - w_ley - 10.0 * e, "A", "PAR Y POTENCIA", TEAL)
	var g := Rect2(r.position.x + 30.0 * e, r.position.y + 18.0 * e, r.size.x - 34.0 * e, r.size.y - 34.0 * e)
	if g.size.y < 10.0:
		return
	for k in 4:
		var yy := g.position.y + g.size.y * k / 3.0
		lienzo.draw_line(Vector2(g.position.x, yy), Vector2(g.end.x, yy), Color(1, 1, 1, 0.07), 1.0)
	var rpm_max := maxf(float(t["rpm_max"]), float(tn.get("rpm_max", 0.0)))
	var par_max := maxf(float(t["par"]), float(tn.get("par", 0.0))) * 1.12
	var cv_max := maxf(float(t["hp"]), float(tn.get("hp", 0.0))) * 1.12
	var curvas := [[t, TEAL]]
	if not tn.is_empty():
		curvas.append([tn, AMARILLO])
	for q in curvas:
		var d: Dictionary = q[0]
		var col: Color = q[1]
		var nm: PackedFloat32Array = d["curva_nm"]
		var cv: PackedFloat32Array = d["curva_cv"]
		var pts_nm := PackedVector2Array()
		var pts_cv := PackedVector2Array()
		for i in nm.size():
			var rpm := float(d["rpm_min"]) + (float(d["rpm_max"]) - float(d["rpm_min"])) * i / (nm.size() - 1.0)
			var px := g.position.x + g.size.x * rpm / rpm_max
			pts_nm.append(Vector2(px, g.end.y - g.size.y * nm[i] / maxf(1.0, par_max)))
			pts_cv.append(Vector2(px, g.end.y - g.size.y * cv[i] / maxf(1.0, cv_max)))
		if col == TEAL:
			var relleno := pts_nm.duplicate()
			relleno.append(Vector2(pts_nm[pts_nm.size() - 1].x, g.end.y))
			relleno.append(Vector2(pts_nm[0].x, g.end.y))
			var cols_r := PackedColorArray()
			for i in relleno.size():
				var fy := clampf((g.end.y - relleno[i].y) / g.size.y, 0.0, 1.0)
				cols_r.append(Color(TEAL.r, TEAL.g, TEAL.b, 0.22 * fy))
			lienzo.draw_polygon(relleno, cols_r)
		lienzo.draw_polyline(pts_nm, col, maxf(1.5, 2.5 * e), true)
		for i in pts_cv.size() - 1:
			if i % 2 == 0:
				lienzo.draw_line(pts_cv[i], pts_cv[i + 1], col, maxf(1.0, 1.8 * e), true)
	for k in 4:
		var rpm := rpm_max * k / 3.0
		_txt(str(int(round(rpm / 100.0)) * 100), Vector2(g.position.x + g.size.x * k / 3.0 - 14.0 * e, g.end.y + 13.0 * e), 10, GRIS, -1.0, HORIZONTAL_ALIGNMENT_LEFT, false)
	_txt(str(int(par_max)), Vector2(r.position.x, g.position.y + 8.0 * e), 10, TEAL, -1.0, HORIZONTAL_ALIGNMENT_LEFT, false)
	_txt("rpm", Vector2(g.end.x - 20.0 * e, g.end.y - 4.0 * e), 10, GRIS, -1.0, HORIZONTAL_ALIGNMENT_LEFT, false)


func _pintar_marchas(r: Rect2, t: Dictionary, tn: Dictionary) -> void:
	var mar: Array = t["marchas"]
	var marn: Array = tn.get("marchas", [])
	var n := mar.size()
	var t100 := float(t["t100"])
	var a0 := _arranque(t)
	var txt100 := "%s: %s" % [a0[0], "—" if float(a0[1]) < 0.0 else _num(float(a0[1])) + " s"]
	if not tn.is_empty():
		var a1 := _arranque(tn)
		if str(a1[0]) == str(a0[0]) and float(a1[1]) > 0.0 and absf(float(a1[1]) - float(a0[1])) > 0.05:
			txt100 += " → " + _num(float(a1[1])) + " s"
	_rotulo(Vector2(r.position.x, r.position.y + 11.0 * e), r.size.x, "B", "MARCHAS", TEAL, txt100)
	var top := r.position.y + 18.0 * e
	var alto := r.end.y - top
	if alto < 12.0 * e:
		return
	var cols := 1
	var fh := alto / (n + 1)
	if fh < 12.0 * e and n > 1:
		cols = 2
		fh = alto / (int(ceil(n / 2.0)) + 1)
	fh = minf(fh, 22.0 * e)
	var fs := clampf(fh / e * 0.62, 8.0, 13.0)
	var cw := (r.size.x - (cols - 1) * 10.0 * e) / cols
	var acel_max := 0.01
	for q in mar:
		acel_max = maxf(acel_max, float(q["acel"]))
	for q in marn:
		acel_max = maxf(acel_max, float(q["acel"]))
	var por_col := int(ceil(float(n) / cols))
	for c in cols:
		var x := r.position.x + c * (cw + 10.0 * e)
		var yb := top + fh * 0.7
		_txt("HASTA", Vector2(x + cw * 0.17, yb), fs * 0.85, GRIS, cw * 0.25, HORIZONTAL_ALIGNMENT_LEFT, false)
		_txt("EMPUJE", Vector2(x + cw * 0.42, yb), fs * 0.85, GRIS, cw * 0.25, HORIZONTAL_ALIGNMENT_LEFT, false)
		_txt("TIEMPO", Vector2(x + cw * 0.7, yb), fs * 0.85, GRIS, cw * 0.3, HORIZONTAL_ALIGNMENT_LEFT, false)
	for i in n:
		var c := i / por_col
		var fila := i % por_col
		var x := r.position.x + c * (cw + 10.0 * e)
		var yy := top + fh * (fila + 1)
		var yb := yy + fh * 0.72
		var q: Dictionary = mar[i]
		var ok := float(q["t"]) >= 0.0
		var col := Color(0.92, 0.95, 1.0) if ok else Color(0.55, 0.6, 0.65)
		_txt("%dª" % (i + 1), Vector2(x, yb), fs, col, cw * 0.17, HORIZONTAL_ALIGNMENT_LEFT, false)
		_txt("%d km/h" % int(round(float(q["hasta"]))), Vector2(x + cw * 0.17, yb), fs, col, cw * 0.25, HORIZONTAL_ALIGNMENT_LEFT, false)
		var bw := cw * 0.24
		var br := Rect2(x + cw * 0.42, yy + fh * 0.3, bw, maxf(3.0, fh * 0.4))
		lienzo.draw_rect(br, Color(1, 1, 1, 0.06))
		var fa := float(q["acel"]) / acel_max
		lienzo.draw_rect(Rect2(br.position, Vector2(bw * fa, br.size.y)), TEAL if ok else Color(0.3, 0.45, 0.45))
		if i < marn.size():
			var fb := float(marn[i]["acel"]) / acel_max
			if absf(fb - fa) > 0.01:
				lienzo.draw_rect(Rect2(br.position.x + bw * fb - 1.0 * e, br.position.y - 2.0 * e, 2.0 * e, br.size.y + 4.0 * e), AMARILLO)
		var tt := (_num(float(q["t"])) + " s") if ok else "no llega"
		_txt(tt, Vector2(x + cw * 0.7, yb), fs, col, cw * 0.3, HORIZONTAL_ALIGNMENT_LEFT, false)
		if i < marn.size():
			var tb := float(marn[i]["t"])
			if (tb >= 0.0) != ok or (ok and absf(tb - float(q["t"])) > 0.05):
				var xn := x + cw * 0.7 + _ancho(tt, fs) + 4.0 * e
				var mejor := tb >= 0.0 and (not ok or tb < float(q["t"]))
				_txt("→" + (_num(tb) if tb >= 0.0 else "no"), Vector2(xn, yb), fs, VERDE if mejor else ROJO, x + cw - xn, HORIZONTAL_ALIGNMENT_LEFT, false)


func _pintar_consumo(r0: Rect2, t: Dictionary, tn: Dictionary) -> void:
	var hay := not tn.is_empty()
	_rotulo(Vector2(r0.position.x, r0.position.y + 11.0 * e), r0.size.x, "C", "GASOLINA", TEAL)
	var r := Rect2(r0.position.x, r0.position.y + 17.0 * e, r0.size.x, r0.size.y - 17.0 * e)
	var f := float(t["fondo"])
	var yb := r.position.y + 11.0 * e
	var l1 := "A FONDO %s L/s" % _num(f, 2)
	_txt(l1, Vector2(r.position.x, yb), 12, Color(0.88, 0.92, 0.96), -1.0, HORIZONTAL_ALIGNMENT_LEFT, false, 1)
	if hay and absf(float(tn["fondo"]) - f) > 0.004:
		var peor := float(tn["fondo"]) > f
		_txt("→ %s" % _num(float(tn["fondo"]), 2), Vector2(r.position.x + _ancho(l1, 12, 1) + 6.0 * e, yb), 12, ROJO if peor else VERDE, -1.0, HORIZONTAL_ALIGNMENT_LEFT, false, 1)
	_txt("MEDIO %s L/s · %d L" % [_num(float(t["medio"]), 2), int(round(float(t["litros"])))], Vector2(r.position.x, yb), 12, GRIS, r.size.x, HORIZONTAL_ALIGNMENT_RIGHT, false, 1)
	var au := float(t["autonomia"])
	var esc := 120.0
	var br := Rect2(r.position.x, r.position.y + 19.0 * e, r.size.x, 10.0 * e)
	lienzo.draw_rect(br, Color(1, 1, 1, 0.06))
	var ca := TEAL if au >= 60.0 else Color(1.0, 0.55, 0.3)
	_grad_h(Rect2(br.position, Vector2(br.size.x * clampf(au / esc, 0.0, 1.0), br.size.y)), ca.darkened(0.3), ca)
	for k in range(15, 120, 15):
		var xk := br.position.x + br.size.x * k / esc
		lienzo.draw_line(Vector2(xk, br.end.y), Vector2(xk, br.end.y + 3.0 * e), Color(1, 1, 1, 0.25), 1.0)
	var x60 := br.position.x + br.size.x * 60.0 / esc
	lienzo.draw_rect(Rect2(x60 - 1.0 * e, br.position.y - 3.0 * e, 2.0 * e, br.size.y + 6.0 * e), Color.WHITE)
	if hay:
		var xn := br.position.x + br.size.x * clampf(float(tn["autonomia"]) / esc, 0.0, 1.0)
		lienzo.draw_rect(Rect2(xn - 1.5 * e, br.position.y - 3.0 * e, 3.0 * e, br.size.y + 6.0 * e), AMARILLO)
	var ta := "AUTONOMÍA %s s" % _num(au, 0)
	if hay and absf(float(tn["autonomia"]) - au) > 0.5:
		ta += " → %s s" % _num(float(tn["autonomia"]), 0)
	_txt(ta, Vector2(r.position.x, br.end.y + 15.0 * e), 12, Color(0.88, 0.92, 0.96), -1.0, HORIZONTAL_ALIGNMENT_LEFT, false, 1)
	_txt("| = 60 s DE CARRERA", Vector2(r.position.x, br.end.y + 15.0 * e), 12, GRIS, r.size.x, HORIZONTAL_ALIGNMENT_RIGHT, false, 1)
