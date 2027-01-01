extends Node3D
## MODO HISTORIA: las armas en la mano. Revólver, escopeta de dos cañones, rifle de palanca y la llave de cruz, que esa no gasta balas.
## Cuelga de la cámara. En las medidas del arma: +z hacia donde apunta, +y arriba, +x a la izquierda, cero en el puño derecho.

const Tipo := preload("res://scripts/HiTipo.gd")
const Hd := preload("res://scripts/HiDatos.gd")
const Audio := preload("res://scripts/Audio.gd")
const ORDEN := ["revolver", "escopeta", "rifle", "llave"]
const ESC := 0.4          # más pequeña y más cerca se ve igual, y no se mete en las paredes
## dónde va cada pieza que se mueve
const EJES := {"tambor": Vector3(0, 0.0555, 0.0455), "percutor": Vector3(0, 0.058, 0.004), "canones": Vector3(0, 0.006, 0.118), "palanca": Vector3(0, 0.004, 0.120)}
## dano = [cuerpo, cabeza], va = segundos entre tiros, abre = lo que se abre el tiro apuntando / sin apuntar / andando, boca = punta del cañón,
## cadera y ojo = dónde se lleva y dónde se pone al apuntar, zoom = campo de visión apuntando, ruido = hasta dónde se oye
const DE := {
	"revolver": {"dano": [1.0, 3.0], "va": 0.40, "abre": [0.004, 0.016, 0.020], "boca": Vector3(0, 0.070, 0.225), "cadera": Vector3(-0.135, -0.170, 0.37), "gira": Vector3(0.0, 0.04, 0.0), "ojo": Vector3(0, -0.1030, 0.42), "ojo_r": Vector3(-0.0195, 0, 0), "zoom": 54.0, "son": "tiro_rev", "ruido": 42.0, "coz": 1.0, "lejos": 90.0},
	"escopeta": {"dano": [0.5, 0.8], "va": 0.34, "abre": [0.036, 0.048, 0.01], "boca": Vector3(0, 0.034, 0.560), "cadera": Vector3(-0.135, -0.165, 0.34), "gira": Vector3(-0.01, 0.055, 0.0), "ojo": Vector3(0, -0.1050, 0.42), "ojo_r": Vector3(-0.0585, 0, 0), "zoom": 58.0, "son": "tiro_esc", "ruido": 62.0, "coz": 1.9, "lejos": 45.0},
	"rifle": {"dano": [2.0, 4.0], "va": 0.62, "abre": [0.0015, 0.014, 0.024], "boca": Vector3(0, 0.048, 0.670), "cadera": Vector3(-0.135, -0.170, 0.34), "gira": Vector3(-0.01, 0.050, 0.0), "ojo": Vector3(0, -0.1120, 0.42), "ojo_r": Vector3(-0.0415, 0, 0), "zoom": 38.0, "son": "tiro_rif", "ruido": 62.0, "coz": 1.3, "lejos": 190.0},
	"llave": {"dano": [0.55, 0.55], "va": 0.62, "cadera": Vector3(-0.17, -0.235, 0.46), "gira": Vector3(0.35, 0.25, 0.30), "ruido": 9.0, "coz": 0.0, "lejos": 2.1}}

static var _res: Resource
static var _mallas := {}
static var _mats := {}
static var _todos: Array = []          # materiales que ya están en la lista del mundo

var h          # Historia.gd
var cual := ""          # lo que llevo sacado
var zoom := 0.0          # 0..1: apuntando
var en_mira := false          # hay alguien justo delante
var _quiere := ""
var _est := "quieta"          # quieta, saca, guarda, tira, abre, mete, cierra, zas
var _t := 0.0
var _piv: Node3D
var _mov := {}          # pieza → nodo
var _tiros: Array = []          # las balas que se ven dentro
var _d: MeshInstance3D          # mano derecha
var _iz: MeshInstance3D          # la izquierda, sujetando
var _po: MeshInstance3D          # la izquierda, metiendo una bala
var _bala: MeshInstance3D
var _gastadas := 0
var _paso := 0.0          # cuánto ha girado el tambor
var _coz := 0.0
var _coz_v := 0.0
var _sube := 0.0          # lo que el retroceso levanta la vista y aún no ha devuelto
var _pr := Vector3.ZERO
var _rr := Vector3.ZERO
var _vai := Vector2.ZERO
var _ant := Vector2.ZERO
var _corre := 0.0
var _dado := false
var _mira_t := 0.0
var _ult_tiro := 9.0
var _suelto: Array = []          # vainas por el aire: [nodo, velocidad, giro, segundos]
var _humo: Array = []
var _avisado := false


static func suelta() -> void:
	_res = null
	_mallas.clear()
	_mats.clear()
	_todos.clear()


# ------------------------------------------------------------------ modelos

static func _datos(que: String) -> Dictionary:
	if _res == null:
		_res = load("res://modelos/hi_armas.res")
	return _res.get_meta(que)


static func _malla(que: String, parte: String) -> ArrayMesh:
	var k := que + "/" + parte
	if not _mallas.has(k):
		var d := _datos(que)
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = d["v"]
		a[Mesh.ARRAY_NORMAL] = d["n"]
		a[Mesh.ARRAY_TEX_UV] = d["u"]
		a[Mesh.ARRAY_COLOR] = d["c"]
		a[Mesh.ARRAY_CUSTOM0] = d["m"]
		a[Mesh.ARRAY_INDEX] = d["partes"][parte]
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		_mallas[k] = m
	return _mallas[k]


static func material(que: String, dentro: float) -> ShaderMaterial:
	var k := "%s|%.2f" % [que, dentro]
	if not _mats.has(k):
		var m := Tipo.piel_de("fp_" + que, _datos(que)["piel"], Color.WHITE, 1024 if que in ["revolver", "escopeta", "rifle"] else 512)
		m.set_shader_parameter("dentro", dentro)
		_mats[k] = m
	return _mats[k]


static func _nodo(que: String, parte := "cuerpo", dentro := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _malla(que, parte)
	mi.material_override = material(que, dentro)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## El arma entera, para dejarla en un sitio o en la mano de otro
static func entera(que: String) -> Node3D:
	var n := Node3D.new()
	for pa: String in _datos(que)["partes"]:
		var mi := _nodo(que, pa)
		mi.position = EJES.get(pa, Vector3.ZERO)
		n.add_child(mi)
	if que == "revolver":
		n.set_meta("corta", true)
	return n


## Tumbada donde la dejaron; la munición, de pie
static func suelta_en_el_suelo(que: String, n: int) -> Node3D:
	var o := Node3D.new()
	if que in ["balas", "cartuchos"]:
		var b := que == "balas"
		for i in clampi(n, 1, 6):
			var mi := _nodo("bala" if b else "cartucho")
			var an := i * 2.39996
			var r := 0.0 if n == 1 else (0.020 if b else 0.028) * sqrt(i + 0.6)
			mi.scale = Vector3.ONE * (1.7 if b else 1.5)          # algo más grandes, que se vean
			if i % 3 == 2:          # una caída
				mi.transform = Transform3D(Basis(Vector3.UP, an).scaled(mi.scale), Vector3(sin(an) * (r + 0.02), 0.011 if b else 0.015, cos(an) * (r + 0.02)))
			else:
				mi.transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5).scaled(mi.scale), Vector3(sin(an) * r, 0.029 if b else 0.047, cos(an) * r))
			o.add_child(mi)
		return o
	var a := entera(que)
	a.transform = Transform3D(Basis(Vector3.UP, 0.4) * Basis(Vector3.BACK, PI * 0.5), Vector3(0.05, {"revolver": 0.022, "escopeta": 0.026, "rifle": 0.022}.get(que, 0.02), 0.0))
	o.add_child(a)
	return o


# ------------------------------------------------------------------ montar la que llevo

func _ready() -> void:
	transform = Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * ESC), Vector3.ZERO)
	_piv = Node3D.new()
	add_child(_piv)


func _monta(que: String) -> void:
	for n in _piv.get_children():
		n.queue_free()
	_mov.clear()
	_tiros.clear()
	_d = null
	_iz = null
	_po = null
	_bala = null
	_gastadas = 0
	cual = que
	if que == "":
		return
	for pa: String in _datos(que)["partes"]:
		var mi := _nodo(que, pa, 0.35)
		_piv.add_child(mi)
		mi.position = EJES.get(pa, Vector3.ZERO)
		_mov[pa] = mi
	_d = _nodo({"revolver": "d_rev", "llave": "d_puno"}.get(que, "d_largo"), "cuerpo", 0.45)
	_piv.add_child(_d)
	if que in ["escopeta", "rifle"]:
		_iz = _nodo("i_apoyo", "cuerpo", 0.45)
		if que == "escopeta":          # va con los cañones
			_mov["canones"].add_child(_iz)
			_iz.position = -EJES["canones"] + Vector3(0, 0.004, -0.085)
		else:
			_piv.add_child(_iz)
			_iz.position = Vector3(0, 0.006, -0.10)
	if que != "llave":
		_po = _nodo("i_pone", "cuerpo", 0.45)
		_piv.add_child(_po)
		_po.visible = false
		_bala = _nodo("cartucho" if que == "escopeta" else "bala", "cuerpo", 0.35)
		_po.add_child(_bala)
	if que == "revolver":
		for i in 6:
			var b := _nodo("bala", "cuerpo", 0.35)
			var a := i * PI / 3.0
			b.position = Vector3(sin(a) * 0.0135, cos(a) * 0.0135, -0.0040)
			_mov["tambor"].add_child(b)
			_tiros.append(b)
	elif que == "escopeta":
		for s: float in [1.0, -1.0]:
			var b := _nodo("cartucho", "cuerpo", 0.35)
			b.position = Vector3(s * 0.0118, 0.028, 0.0245)
			_mov["canones"].add_child(b)
			_tiros.append(b)
	for m: ShaderMaterial in _mats.values():
		if not m in _todos or not m in h.mu._todos:
			_todos.append(m)
			h.mu._todos.append(m)
			h.mu._luz_k = -1.0
	_ve_tiros()


## El revólver enseña las balas que le quedan; las gastadas siguen ahí hasta que se vacía el tambor
func _ve_tiros() -> void:
	var n := dentro() + _gastadas
	for i in _tiros.size():
		(_tiros[i] as Node3D).visible = i < n


# ------------------------------------------------------------------ lo que tengo

func tengo() -> Array:
	return ORDEN.filter(func(q): return q == "llave" or h.Y["armas"].has(q))


func dentro() -> int:
	return int(h.Y["armas"].get(cual, 0))


func reserva(que := "") -> int:
	if que == "":
		que = cual
	return int(h.Y["muni"].get(Hd.ARMAS[que][4], 0)) if Hd.ARMAS.has(que) else 0


## ¿Se puede llevar un arma en la mano ahora?
func puede() -> bool:
	return h.a_pie() and h.Y["mano"] == "" and h.ex.en_mano < 0 and h.ex.manga.is_empty() and h.empuja_t <= 0.0 and h._hace_f.is_null()


func sacada() -> bool:
	return cual != "" and _quiere == cual


## La siguiente (o la que sea). Otra vez la misma: se guarda
func elige(que: String) -> void:
	if que != "" and que != "llave" and not h.Y["armas"].has(que):
		return
	h.Y["arma"] = "" if que == h.Y["arma"] else que
	if h.Y["arma"] != "":
		h.Y["arma_u"] = que
	Audio.ui("clic", 0.5)


func pasa(d: int) -> void:
	var l: Array = tengo() + [""]
	var i := l.find(h.Y["arma"])
	if h.Y["arma"] == "" and str(h.Y.get("arma_u", "")) != "" and h.Y["arma_u"] in l and d > 0:          # la última que llevaba
		elige(h.Y["arma_u"])
		return
	elige(l[posmod(i + d, l.size())] if l[posmod(i + d, l.size())] != "" else str(h.Y["arma"]))


func recarga() -> void:
	if not Hd.ARMAS.has(cual) or _est != "quieta" or dentro() >= int(Hd.ARMAS[cual][3]) or reserva() <= 0:
		if Hd.ARMAS.has(cual) and _est == "quieta" and reserva() <= 0 and dentro() == 0:
			h.pn.avisa("No te quedan %s" % str(Hd.ARMAS[cual][4]), h.Panel_.ROJO, "a:" + str(Hd.ARMAS[cual][4]), 1.4)
		return
	_pasa_a("abre")


## Lo que enseña el botón ARMA: la que llevo o la que saldría
func icono() -> String:
	if cual != "" and sacada():
		return "a:" + cual
	var l := tengo()
	return "a:" + (str(h.Y["arma_u"]) if str(h.Y.get("arma_u", "")) in l else str(l[0]))


func cuadro() -> Dictionary:
	if cual == "" or not sacada():
		return {}
	var a: Array = Hd.ARMAS.get(cual, [])
	return {"ico": "a:" + cual, "nom": a[0] if not a.is_empty() else "Llave de cruz", "n": dentro() if not a.is_empty() else -1, "cap": int(a[3]) if not a.is_empty() else 0, "res": reserva(), "muni": "a:" + str(a[4]) if not a.is_empty() else "", "mira": en_mira, "zoom": zoom, "pued": not a.is_empty() and dentro() < int(a[3]) and reserva() > 0, "abre": 0.0 if cual == "llave" else _abertura()}


func _abertura() -> float:
	var q: Array = DE[cual]["abre"]
	return lerpf(float(q[1]), float(q[0]), zoom) + float(q[2]) * clampf(Vector2(h.v.x, h.v.z).length() / 6.0, 0.0, 1.0)


## Lo que ven los demás: [arma, 0 quieto · 1 apuntando · 2 recargando · 3 golpeando]
func red() -> Array:
	if cual == "" or not sacada():
		return ["", 0]
	return [cual, 3 if _est == "zas" else 2 if _est in ["abre", "mete", "cierra"] else 1 if zoom > 0.4 or _ult_tiro < 1.6 else 0]


# ------------------------------------------------------------------ cada fotograma

func _pasa_a(e: String) -> void:
	_est = e
	_t = 0.0
	_dado = false


func paso(dt: float) -> void:
	_vainas(dt)
	_quiere = str(h.Y["arma"]) if puede() else ""
	if _quiere != "" and _quiere != "llave" and not h.Y["armas"].has(_quiere):
		_quiere = ""
		h.Y["arma"] = ""
	_t += dt
	_ult_tiro += dt
	if cual != _quiere and _est != "guarda" and _est != "saca":
		_pasa_a("guarda")
	if _est == "guarda" and (_t > 0.16 or cual == ""):
		_monta(_quiere)
		_pasa_a("saca" if cual != "" else "quieta")
		if cual != "":
			Audio.ui("abre_arma" if cual != "llave" else "herramienta", 0.35)
	visible = cual != ""
	# lo que sube la vista con el retroceso baja solo
	var dv := _sube * (1.0 - exp(-5.0 * dt))
	_sube -= dv
	h.cab -= dv
	if cual == "":
		zoom = move_toward(zoom, 0.0, dt * 6.0)
		en_mira = false
		return
	if _est == "saca" and _t > 0.30:
		_pasa_a("quieta")
	var ap: bool = h.pn.tiene("apunta") and cual != "llave" and _est in ["quieta", "tira"]
	zoom = move_toward(zoom, float(ap), dt * 5.5)
	_mira_t -= dt
	if _mira_t <= 0.0:
		_mira_t = 0.10
		en_mira = not h.ban.blanco(h.cam.global_position, -h.cam.global_basis.z, float(DE[cual]["lejos"]), 0.05 if h.pn.tactil else 0.012).is_empty()
	if h.pn.toma("recarga"):
		recarga()
	if h.pn.toma("fuego"):
		_gatillo()
	match _est:
		"tira":
			if _t >= float(DE[cual]["va"]):
				_pasa_a("quieta")
		"abre":
			_abre()
		"mete":
			_mete()
		"cierra":
			if _t > 0.34:
				_pasa_a("quieta")
		"zas":
			if _t > 0.17 and not _dado:
				_dado = true
				_llavazo()
			if _t > float(DE["llave"]["va"]):
				_pasa_a("quieta")
	_postura(dt)


func _gatillo() -> void:
	if cual == "llave":
		if _est == "quieta":
			_pasa_a("zas")
			Audio.ui("zas", 0.7)
		return
	if _est == "mete" and dentro() > 0:          # a medio cargar: se cierra con lo que haya
		_cierra()
		return
	if _est != "quieta":
		return
	if dentro() <= 0:
		Audio.ui("seco", 0.8)
		if reserva() > 0:
			recarga()
		else:
			_pasa_a("tira")
			_t = float(DE[cual]["va"]) - 0.12
		return
	_dispara()


# ------------------------------------------------------------------ tirar

func _dispara() -> void:
	var d: Dictionary = DE[cual]
	h.Y["armas"][cual] = dentro() - 1
	if cual != "rifle":
		_gastadas += 1
	_ve_tiros()
	_ult_tiro = 0.0
	_pasa_a("tira")
	var o: Vector3 = h.cam.global_position
	var f: Vector3 = -h.cam.global_basis.z
	# con el dedo no se afina tanto: si hay alguien casi en la cruz, la bala va a él
	var b: Dictionary = h.ban.blanco(o, f, float(d["lejos"]), (0.075 if h.pn.tactil else 0.010) * (1.0 - 0.35 * zoom))
	if not b.is_empty():
		f = b["d"]
	var q: Array = d["abre"]
	var ab := lerpf(float(q[1]), float(q[0]), zoom) + float(q[2]) * clampf(Vector2(h.v.x, h.v.z).length() / 6.0, 0.0, 1.0)
	if not b.is_empty() and cual != "escopeta":
		ab *= 0.45
	var l := f.cross(Vector3.UP).normalized()
	var u := l.cross(f)
	var dan := {}          # a quién le ha dado y cuánto
	var fin: Array = []
	for i in 9 if cual == "escopeta" else 1:
		var a := randf() * TAU
		var r := sqrt(randf()) * ab
		var w := (f + l * cos(a) * r + u * sin(a) * r).normalized()
		var x: Dictionary = h.ban.rayo(o, w, float(d["lejos"]) * 1.2)
		if i % 3 == 0:
			fin.append(x["p"])
		if x.has("gid"):
			var k := "%s|%d" % [x["gid"], x["i"]]
			if not dan.has(k):
				dan[k] = [x["gid"], x["i"], 0.0, x["p"], false]
			var ca: bool = x["cabeza"]
			dan[k][2] = float(dan[k][2]) + float(d["dano"][int(ca)]) * (clampf(1.25 - float(x["m"]) / 26.0, 0.25, 1.0) if cual == "escopeta" else 1.0)
			dan[k][4] = dan[k][4] or ca
		elif i % 3 == 0:
			nube(x["p"], h.mu.color_polvo(), -w * 0.6, 0.35)
	var bo: Vector3 = _piv.global_transform * (d["boca"] as Vector3)
	_fogonazo(bo, f)
	for x: Vector3 in fin:
		h.ban.linea(bo + (x - bo).limit_length(3.5), x)
	Audio.ui(str(d["son"]), 1.0)
	var s := o + f * 0.6 - Vector3(0, 0.2, 0)
	h._pide({"q": "pum", "w": cual, "o": _lis(h._abs(s)), "f": fin.map(func(x): return _lis(h._abs(x)))})
	for k: String in dan:
		h._pide({"q": "bala", "g": dan[k][0], "i": dan[k][1], "n": snappedf(dan[k][2], 0.01), "p": _lis(h._abs(dan[k][3])), "v": _lis(f), "ca": dan[k][4], "w": cual})
	var c := float(d["coz"])
	_coz_v += 9.0 * c
	var s2 := (0.022 + 0.012 * c) * (1.0 - 0.3 * zoom)
	h.cab = minf(1.45, h.cab + s2)
	h.yaw += randf_range(-0.006, 0.006) * c
	_sube += s2 * 0.75
	if cual == "rifle":
		Audio.ui("palanca", 0.6)


func _llavazo() -> void:
	var o: Vector3 = h.cam.global_position
	var f: Vector3 = -h.cam.global_basis.z
	var b: Dictionary = h.ban.cerca_de(h.p, f, 2.25)
	if b.is_empty():
		var x: Dictionary = h.ban.rayo(o, f, 1.9)
		if x.get("dura", false):
			Audio.ui("golpe2", 0.7)
			_coz_v += 4.0
			h.ca._echar_chispas(x["p"])
		return
	Audio.ui("tunda", 0.9)
	_coz_v += 3.0
	h._pide({"q": "bala", "g": b["gid"], "i": b["i"], "n": DE["llave"]["dano"][0], "p": _lis(h._abs(b["p"])), "v": _lis(f), "ca": false, "w": "llave"})


static func _lis(v: Vector3) -> Array:
	return [v.x, v.y, v.z]


## Otro ha disparado: se oye y se ve de dónde
func ha_pasado(d: Dictionary) -> void:
	var o: Vector3 = h._loc(Vector3(d["o"][0], d["o"][1], d["o"][2]))
	var w: Dictionary = DE[d["w"]]
	h.ban.oido(o, float(w["ruido"]))
	if int(d["de"]) == int(h.yo):
		return
	Audio.en(str(w["son"]), o, 1.0, 1.0, 420.0)
	for x: Array in d["f"]:
		h.ban.linea(o, h._loc(Vector3(x[0], x[1], x[2])))
	_fogonazo(o, (h._loc(Vector3(d["f"][0][0], d["f"][0][1], d["f"][0][2])) - o).normalized(), 2.4)


# ------------------------------------------------------------------ recargar

func _abre() -> void:
	var fin: float = {"revolver": 0.55, "escopeta": 0.50, "rifle": 0.34}[cual]
	if not _dado and _t > (0.14 if cual != "escopeta" else 0.12):
		_dado = true
		Audio.ui("abre_arma", 0.9)
	if _gastadas > 0 and _t > fin - 0.16:          # fuera las vainas
		for i in _gastadas:
			var k := dentro() + i
			if k < _tiros.size():
				_echa(_tiros[k])
		_gastadas = 0
		_ve_tiros()
		Audio.ui("vainas", 0.45)
	if _t > fin:
		_pasa_a("mete")


const METE := {"revolver": 0.52, "escopeta": 0.62, "rifle": 0.50}

func _mete() -> void:
	var du: float = METE[cual]
	if not _dado and _t > du * 0.62:          # ya ha entrado
		_dado = true
		h.Y["armas"][cual] = dentro() + 1
		h.Y["muni"][Hd.ARMAS[cual][4]] = reserva() - 1
		_ve_tiros()
		Audio.ui("mete_bala", 0.9)
	if _t > du:
		if dentro() < int(Hd.ARMAS[cual][3]) and reserva() > 0:
			_pasa_a("mete")
		else:
			_cierra()


func _cierra() -> void:
	_pasa_a("cierra")
	_po.visible = false
	Audio.ui("cierra_arma" if cual != "rifle" else "palanca", 0.9)


# ------------------------------------------------------------------ posturas

static func _s(a: float, b: float, x: float) -> float:
	return smoothstep(a, b, x)


## Suave entre puntos: [[segundo, valor]…]
static func _cl(t: float, l: Array):
	if t <= float(l[0][0]):
		return l[0][1]
	for i in l.size() - 1:
		if t < float(l[i + 1][0]):
			return lerp(l[i][1], l[i + 1][1], smoothstep(float(l[i][0]), float(l[i + 1][0]), t))
	return l[-1][1]


func _postura(dt: float) -> void:
	var d: Dictionary = DE[cual]
	var p: Vector3 = (d["cadera"] as Vector3).lerp(d.get("ojo", d["cadera"]), _s(0.0, 1.0, zoom))
	var r: Vector3 = (d["gira"] as Vector3).lerp(d.get("ojo_r", d["gira"]), _s(0.0, 1.0, zoom))
	var k := 14.0
	# al andar, al correr y al girarse
	var ve := Vector2(h.v.x, h.v.z).length() if h.suelo else 0.0
	_corre = move_toward(_corre, float(ve > 4.6 and _est == "quieta" and zoom < 0.1 and _ult_tiro > 0.6), dt * 4.5)
	var m := (1.0 - 0.85 * zoom) * clampf(ve / 3.5, 0.0, 1.4)
	p += Vector3(sin(h._bob * 1.7) * 0.010, -absf(cos(h._bob * 1.7)) * 0.010, 0) * m
	p.y += sin(Time.get_ticks_msec() * 0.0014) * 0.0016 * (1.0 - 0.6 * zoom)
	r += Vector3(0.50, -0.30, 0.0) * _corre * (1.0 if cual != "llave" else -0.3)
	p += Vector3(0.02, -0.02, -0.03) * _corre
	var gi := Vector2(wrapf(h.yaw - _ant.x, -PI, PI), h.cab - _ant.y)
	_ant = Vector2(h.yaw, h.cab)
	_vai = (_vai + gi * 0.55).limit_length(0.10) * exp(-9.0 * dt)
	r += Vector3(_vai.y, -_vai.x, _vai.x * 0.6) * (1.0 - 0.6 * zoom)
	# el retroceso, con muelle
	_coz_v += (-_coz * 260.0 - _coz_v * 21.0) * dt
	_coz += _coz_v * dt
	p.z -= _coz * 0.16
	p.y += _coz * 0.03
	r.x -= _coz * (0.62 if cual == "revolver" else 0.30)
	if _est == "saca" or _est == "guarda":
		var g := 1.0 - _s(0.0, 0.30, _t) if _est == "saca" else _s(0.0, 0.16, _t)
		p += Vector3(0.02, -0.26, -0.10) * g
		r += Vector3(0.9, 0.0, -0.3) * g
	match cual:
		"revolver":
			_p_revolver(p, r, dt)
		"escopeta":
			_p_escopeta(p, r, dt)
		"rifle":
			_p_rifle(p, r, dt)
		"llave":
			_p_llave(p, r, dt)


func _pon(p: Vector3, r: Vector3, dt: float, k := 22.0) -> void:
	var s := 1.0 - exp(-k * dt)
	_pr = _pr.lerp(p, s) if _pr != Vector3.ZERO else p
	_rr = _rr.lerp(r, s)
	_piv.transform = Transform3D(Basis.from_euler(_rr), _pr)


## 0..1: cuánto está abierta
func _abierta(seg: float) -> float:
	match _est:
		"abre":
			return _s(0.10, seg, _t)
		"mete":
			return 1.0
		"cierra":
			return 1.0 - _s(0.02, 0.15, _t)
	return 0.0


func _p_revolver(p: Vector3, r: Vector3, dt: float) -> void:
	var ab := _abierta(0.34)
	var q := _s(0.0, 0.30, _t) if _est == "abre" else 1.0 if _est == "mete" else 1.0 - _s(0.10, 0.34, _t) if _est == "cierra" else 0.0
	p = p.lerp(Vector3(-0.055, -0.125, 0.40), q)
	r = r.lerp(Vector3(-0.50, 0.28, 0.55), q)
	if _est == "abre" and _t > 0.36:          # el golpe a la varilla: caen las vainas
		p.z += 0.03 * sin((_t - 0.36) / 0.19 * PI)
		r.x -= 0.25 * sin((_t - 0.36) / 0.19 * PI)
	_pon(p, r, dt, 26.0)
	var ta: Node3D = _mov["tambor"]
	ta.position = (EJES["tambor"] as Vector3) + Vector3(0.0355, -0.018, 0.0) * ab
	# a cada tiro gira un hueco; al cargar, el que toca queda arriba
	var quiere := float(_gastadas) * PI / 3.0 if ab < 0.5 else -float(dentro() - int(_est == "mete" and _dado)) * PI / 3.0
	if _est == "mete" and _dado:
		quiere = lerpf(-float(dentro() - 1), -float(dentro()), _s(0.66, 1.0, _t / float(METE["revolver"]))) * PI / 3.0
		_paso = quiere
	_paso = lerp_angle(_paso, quiere, 1.0 - exp(-24.0 * dt))
	ta.rotation.z = -_paso
	var pe: Node3D = _mov["percutor"]
	pe.rotation.x = -0.55 * (_s(0.10, 0.24, _t) if _est == "tira" else 1.0 if _est == "quieta" and zoom > 0.5 else 0.0)
	_mano_pone(ta.position + Vector3(0, 0.0135, -0.004), Vector3(0.13, -0.16, -0.10), Vector3(0, 0, -0.055), Vector3.ZERO)


func _p_escopeta(p: Vector3, r: Vector3, dt: float) -> void:
	var ab := _abierta(0.36)
	var q := _s(0.0, 0.32, _t) if _est == "abre" else 1.0 if _est == "mete" else 1.0 - _s(0.10, 0.34, _t) if _est == "cierra" else 0.0
	p = p.lerp(Vector3(-0.085, -0.175, 0.36), q)
	r = r.lerp(Vector3(-0.16, 0.22, 0.30), q)
	if _est == "cierra":
		r.x -= 0.10 * sin(clampf(_t / 0.20, 0.0, 1.0) * PI)
	_pon(p, r, dt, 24.0)
	var ca: Node3D = _mov["canones"]
	ca.rotation.x = 0.60 * ab
	_iz.visible = _est != "mete" and not (_est == "abre" and _t > 0.44) and not (_est == "cierra" and _t < 0.10)
	var s := 1.0 if dentro() - int(_dado) < 1 else -1.0
	var b := Basis(Vector3.RIGHT, 0.60 * ab)
	_mano_pone((EJES["canones"] as Vector3) + b * Vector3(s * 0.0118, 0.028, 0.0245), Vector3(0.14, -0.20, -0.12), b * Vector3(0, 0, -0.075), Vector3(0.60, 0, 0))


func _p_rifle(p: Vector3, r: Vector3, dt: float) -> void:
	var ab := _abierta(0.24)
	if _est == "tira":          # palancazo: abajo, sale la vaina, y arriba
		ab = _s(0.14, 0.27, _t) * (1.0 - _s(0.33, 0.47, _t))
		if _t > 0.24 and not _dado:
			_dado = true
			_echa(null)
	var q := _s(0.0, 0.26, _t) if _est == "abre" else 1.0 if _est == "mete" else 1.0 - _s(0.10, 0.34, _t) if _est == "cierra" else 0.0
	p = p.lerp(Vector3(-0.070, -0.165, 0.36), q)
	r = r.lerp(Vector3(-0.20, 0.26, 0.34), q)
	if _est == "tira":
		p += Vector3(0, -0.012, 0) * ab
		r += Vector3(-0.07, 0.0, 0.10) * ab
	_pon(p, r, dt, 24.0)
	var pa: Node3D = _mov["palanca"]
	pa.rotation.x = -0.95 * ab
	var e: Vector3 = EJES["palanca"]
	var g := Basis(Vector3.RIGHT, -0.55 * ab)          # la mano va con la palanca
	_d.transform = Transform3D(Basis(Vector3.RIGHT, -0.30 * ab), e + g * (Vector3(0, 0, 0.03) - e) - Vector3(0, 0, 0.03))
	_iz.visible = _est != "mete" and not (_est == "abre" and _t > 0.28) and not (_est == "cierra" and _t < 0.10)
	_mano_pone(Vector3(0, 0.060, 0.108), Vector3(0.14, -0.14, -0.06), Vector3(0.018, 0.055, -0.045), Vector3(0.45, 0, 0))


## La mano izquierda trae una bala y la mete: fue = dónde acaba, de = de dónde viene, antes = desde dónde empuja
func _mano_pone(fue: Vector3, de: Vector3, antes: Vector3, gira: Vector3) -> void:
	var ve := _est == "mete" or _est == "abre" and _t > 0.30
	_po.visible = ve
	if not ve:
		return
	var du: float = METE[cual]
	var x := _t / du if _est == "mete" else 0.0
	_po.position = _cl(x, [[0.0, fue + de], [0.42, fue + antes], [0.62, fue], [0.70, fue + Vector3(0.004, 0, -0.006)], [1.0, fue + de]])
	_po.basis = Basis(Vector3.RIGHT, -gira.x * 0.35) * Basis(Vector3.FORWARD, 0.25 * (1.0 - _s(0.2, 0.5, x)))          # la bala va como toca; el brazo, por debajo, que no cruce la cara
	_bala.basis = _po.basis.inverse() * Basis.from_euler(gira)
	_bala.visible = x < 0.64


func _p_llave(p: Vector3, r: Vector3, dt: float) -> void:
	if _est == "zas":          # se echa atrás, cruza por delante y vuelve
		p = _cl(_t, [[0.0, p], [0.11, Vector3(-0.27, -0.10, 0.36)], [0.20, Vector3(0.01, -0.15, 0.56)], [0.30, Vector3(0.16, -0.27, 0.48)], [0.62, p]])
		r = _cl(_t, [[0.0, r], [0.11, Vector3(-0.35, 0.10, -0.60)], [0.20, Vector3(1.50, 0.20, 0.70)], [0.30, Vector3(2.0, 0.30, 1.25)], [0.62, r]])
		_pon(p, r * 0.42, dt, 60.0)
	else:
		_pon(p, r * 0.42, dt, 20.0)
	(_mov["cuerpo"] as Node3D).basis = Basis.from_euler(_rr).inverse() * Basis.from_euler(_rr / 0.42)          # la muñeca gira menos que el hierro


# ------------------------------------------------------------------ humo, fuego y vainas

static var _m_fue: StandardMaterial3D
static var _m_humo: StandardMaterial3D
static var _cuadro: QuadMesh

static func _bola(suma: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 0.9, 1), Color(1, 0.85, 0.45, 0.85), Color(1, 0.45, 0.10, 0.25), Color(1, 0.3, 0.0, 0.0)]) if suma else PackedColorArray([Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.38), Color(1, 1, 1, 0.12), Color(1, 1, 1, 0.0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 64
	t.height = 64
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	m.albedo_texture = t
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if suma else BaseMaterial3D.BLEND_MODE_MIX
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_fog = true
	m.no_depth_test = false
	return m


func _fogonazo(o: Vector3, f: Vector3, gr := 1.0) -> void:
	if _m_fue == null:
		_m_fue = _bola(true)
		_m_humo = _bola(false)
		_cuadro = QuadMesh.new()
	var e := {"escopeta": 0.20, "rifle": 0.13}.get(cual, 0.11) as float * gr
	var l := f.cross(Vector3.UP).normalized()
	var u := l.cross(f)
	for i in 3:          # una estrella: dos a lo largo y una de cara
		var mi := MeshInstance3D.new()
		mi.mesh = _cuadro
		mi.material_override = _m_fue
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		h.add_child(mi)
		var b := Basis(l, u, -f) if i == 2 else Basis(f, u if i == 0 else l, (l if i == 0 else -u))
		var a := randf() * TAU
		mi.global_transform = Transform3D((b * Basis(Vector3.BACK, a) if i == 2 else b).scaled_local(Vector3(e, e, 1) * (0.9 if i == 2 else 1.0) * Vector3(1.0 if i == 2 else 2.2, 1.0 if i == 2 else 0.55, 1.0)), o + f * e * (0.1 if i == 2 else 0.85))
		_humo.append([mi, 0.045, 0.045, Vector3.ZERO, false])
	for i in 3 if not Datos.graficos_bajos else 1:
		var mi := MeshInstance3D.new()
		mi.mesh = _cuadro
		var m: StandardMaterial3D = _m_humo.duplicate()
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		h.add_child(mi)
		mi.global_position = o + f * e * (0.3 + 0.5 * i)
		mi.scale = Vector3.ONE * e * 0.5
		_humo.append([mi, 0.9 + 0.2 * i, 0.9 + 0.2 * i, f * (0.9 - 0.25 * i) * gr + Vector3(randf_range(-0.05, 0.05), 0.12, randf_range(-0.05, 0.05)), true])


## Una nubecilla de polvo donde da la bala
func nube(p: Vector3, col: Color, v := Vector3.ZERO, e := 0.28, n := 3) -> void:
	if _m_fue == null:
		_m_fue = _bola(true)
		_m_humo = _bola(false)
		_cuadro = QuadMesh.new()
	for i in n if not Datos.graficos_bajos else 1:
		var mi := MeshInstance3D.new()
		mi.mesh = _cuadro
		var m: StandardMaterial3D = _m_humo.duplicate()
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
		m.albedo_color = col
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		h.add_child(mi)
		mi.global_position = p + Vector3(randf_range(-0.05, 0.05), randf_range(-0.05, 0.05), randf_range(-0.05, 0.05))
		mi.scale = Vector3.ONE * e * randf_range(0.5, 0.9)
		_humo.append([mi, 0.55, 0.55, v + Vector3(randf_range(-0.4, 0.4), randf_range(0.1, 0.7), randf_range(-0.4, 0.4)), true, col])


## Una vaina al aire: la que se ve en el arma o, si no, la que escupe el rifle
func _echa(de: Node3D) -> void:
	var mi := _nodo("cartucho" if cual == "escopeta" else "bala", "cuerpo", 0.35)
	h.add_child(mi)
	var g: Transform3D = de.global_transform if de != null else _piv.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, 0.066, 0.100))
	mi.global_transform = g
	var c: Basis = h.cam.global_basis
	var v := (c.z * 0.5 + c.y * 0.25 - c.x * 0.1) * 0.7 if cual == "escopeta" else -c.y * 0.15 + c.z * 0.25 if cual == "revolver" else c.x * 0.55 + c.y * 0.75
	_suelto.append([mi, v + Vector3(randf_range(-0.1, 0.1), randf_range(0.0, 0.1), randf_range(-0.1, 0.1)) + h.v, Vector3(randf_range(6, 16), randf_range(-6, 6), randf_range(-9, 9)), 0.9])


func _vainas(dt: float) -> void:
	for q: Array in _suelto:
		q[3] = float(q[3]) - dt
		var n: Node3D = q[0]
		q[1] = (q[1] as Vector3) - Vector3(0, 4.2 * dt, 0)
		n.global_position += (q[1] as Vector3) * dt
		n.basis = Basis.from_euler((q[2] as Vector3) * dt) * n.basis
		if float(q[3]) <= 0.0:
			n.queue_free()
	_suelto = _suelto.filter(func(q): return float(q[3]) > 0.0)
	for q: Array in _humo:
		q[1] = float(q[1]) - dt
		var n: MeshInstance3D = q[0]
		if float(q[1]) <= 0.0:
			n.queue_free()
		elif q[4]:
			var k := 1.0 - float(q[1]) / float(q[2])
			n.global_position += (q[3] as Vector3) * dt * (1.0 - k)
			n.scale = Vector3.ONE * n.scale.x * (1.0 + dt * 2.6 * (1.0 - k))
			var co: Color = q[5] if q.size() > 5 else Color(0.86, 0.84, 0.80, 0.55)
			(n.material_override as StandardMaterial3D).albedo_color = Color(co.r, co.g, co.b, (1.0 - k) * (1.0 - k) * co.a)
	_humo = _humo.filter(func(q): return float(q[1]) > 0.0)
