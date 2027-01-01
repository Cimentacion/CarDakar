extends "res://scripts/Dakar.gd"
## MODO HISTORIA: el desierto entero, trece sectores de 4096 m uno detrás de otro (pruebas/historia lo hornea).
## Solo están cargados el sector donde estás y sus vecinos. El origen se muda contigo: todo se mide desde el sector `base`.

const Mo := preload("res://scripts/HiModelos.gd")
const Hd := preload("res://scripts/HiDatos.gd")
const Ag := preload("res://scripts/HiAgua.gd")
const LZ := 4096.0
const N := 13
const NOMBRES := ["Hierba de camello", "Los leones de barro", "El wadi de los rayos", "El laberinto rojo", "La ciudad amurallada", "El puerto de las nubes", "La muralla de polvo", "El mar de dunas", "El salar", "El desierto blanco", "La noche del erg", "El volcán", "La gran bajada"]
const LEJOS := {"canto1": 130.0, "canto2": 130.0, "canto3": 130.0, "mata": 170.0, "tufo": 150.0, "estaca": 260.0, "huesos": 220.0, "bidon": 220.0, "hoguera": 500.0, "bengala": 500.0, "roca1": 420.0, "roca2": 420.0, "roca3": 420.0, "jaima": 700.0, "camello1": 420.0, "camello2": 420.0, "acacia": 520.0, "humo": 380.0, "camion": 520.0, "seta1": 430.0, "seta2": 360.0, "seta3": 520.0}
const FONDO := {"nubes": 0.5, "rayos": 1.0, "volcan": 0.9, "noche": 0.0, "muralla": 0.3, "erg": 0.22, "salar": 0.4, "blanco": 0.42, "camello": 0.36, "bajada": 0.25}
const TORMENTA := [1500.0, 2750.0]          # la muralla de polvo: entre qué metros de su sector está
const NUBE_Y := -34.0
const MAR_Y := -300.0

signal corre_origen(k: int)          # el origen se ha mudado k sectores (hay que mover lo que no es de aquí)
signal listo(k: int)

var base := 0
var sec := {}          # sector → Dictionary
var pide := {}          # sector → ruta que se está leyendo
var largo: Array = []          # metros de camino de cada sector (el primero)
var acum: Array = [0.0]
var luces: Array = []          # la luz de cada sector
var L := {}          # y la que hay ahora
var dia := 1.0          # 1 de día, 0 de noche
var mis: Array = []          # coches que se simulan en este aparato
var focos: Array = []          # dónde hay alguien (para cargar)
var linterna: Array = []          # [posición, dirección, fuerza] de quien va a pie de noche
var quien: Callable          # devuelve la posición del ojo
var _m_casa: ShaderMaterial
var _m_vid: ShaderMaterial
var _m_suelto: ShaderMaterial
var _m_suelto_v: ShaderMaterial
var _todos: Array = []          # materiales a los que hay que contarles la luz
var _luz_k := -1.0
var _paso_cola: Array = []
var _cam_ant := {}          # coche → [sector, camino, índice]
var _part := {}
var _trueno := 6.0
var _env: Environment
var _sol_n: DirectionalLight3D
var _cl: Clima


func _init() -> void:
	clave = "camello"
	etapa = 0
	_meta = 1.0e9


func elige(_semilla: int) -> void:
	pass


func nombre() -> String:
	return "Historia"


func meta() -> float:
	return INF


func color_polvo() -> Color:
	return Color(0.72, 0.56, 0.38)


func particulas() -> Array:
	return []


func trazar(ru: Ruta) -> void:
	_ruta = ru
	for i in 40:
		ru.puntos.append(Vector2(0, i * 5.0))
		ru.dirs.append(Vector2(0, 1))
	ru._llenar_rejilla(40)


# ------------------------------------------------------------------ cargar y soltar

static func _v3(q: Array) -> Vector3:
	return Vector3(q[0], q[1], q[2])


## Qué luz tiene un sector, lista para mezclar
static func _luz_de(cl: String, l: Dictionary) -> Dictionary:
	var ba: Array = l.get("baja", [0, 30, 0])
	return {"sol": _v3(l["sol"]).normalized(), "luz": _v3(l["luz"]), "cielo": _v3(l["cielo"]), "rebote": _v3(l["rebote"]), "hor": _v3(l["hor"]), "cen": _v3(l["cen"]), "glow": _v3(l["glow"]),
		"niebla": float(l["niebla"]), "baja": Vector3(ba[0] if cl != "bajada" else float(ba[0]) + MAR_Y, ba[1], ba[2]), "nubes": float(FONDO.get(cl, 0.2)), "noche": 1.0 if cl == "noche" else 0.0, "disco": 0.0 if cl == "rayos" else 1.0,
		"faros": {"noche": 1.0, "rayos": 0.30, "volcan": 0.35, "nubes": 0.16}.get(cl, 0.0), "bombilla": {"noche": 1.0, "volcan": 0.75, "blanco": 0.6, "rayos": 0.7, "salar": 0.45, "camello": 0.45}.get(cl, 0.34),
		"sombra": {"noche": 0.5, "rayos": 0.40, "volcan": 0.6, "salar": 0.55, "blanco": 0.55}.get(cl, 0.68)}


## Lee un sector y lo deja listo para consultar alturas. Lo que se ve se monta luego, a ratos
func _abre(k: int, r: Resource) -> void:
	var d := {"k": k, "s": r.get_meta("s"), "dat": r.get_meta("dat"), "tej": r.get_meta("tejas"), "caminos": r.get_meta("caminos"), "sitios": r.get_meta("sitios"), "cosas": r.get_meta("cosas"), "nodo": Node3D.new(), "fuegos": []}
	d["clave"] = str(d["s"]["clave"])
	var tej: PackedInt32Array = d["tej"]
	var a := Vector2i(1 << 30, 1 << 30)
	var b := -a
	var al := a
	var bl := b
	for i in range(0, tej.size(), 4):
		var p := Vector2i(tej[i], tej[i + 1])
		var l := tej[i + 2] * 16
		if l <= 128:
			a = a.min(p)
			b = b.max(p + Vector2i(l, l))
		elif l == 512:
			al = al.min(p)
			bl = bl.max(p + Vector2i(l, l))
	var cn := (b.x - a.x) / 64
	var cm := (b.y - a.y) / 64
	var ln := (bl.x - al.x) / 512
	var lm := (bl.y - al.y) / 512
	var cel := PackedInt32Array()
	cel.resize(cn * cm)
	cel.fill(-1)
	var lej := PackedInt32Array()
	lej.resize(ln * lm)
	lej.fill(-1)
	for i in range(0, tej.size(), 4):
		var l := tej[i + 2] * 16
		if l == 512:
			lej[(tej[i + 1] - al.y) / 512 * ln + (tej[i] - al.x) / 512] = i
		elif l <= 128:
			for z in l / 64:
				for x in l / 64:
					cel[((tej[i + 1] - a.y) / 64 + z) * cn + (tej[i] - a.x) / 64 + x] = i
	d.merge({"cel": cel, "lej": lej, "c": [a.x, a.y, cn, cm], "l": [al.x, al.y, ln, lm]})
	var du: PackedFloat32Array = r.get_meta("duro")
	var dur := {}
	for i in range(0, du.size(), 4):
		var ra := du[i + 2]
		for x in range(int(floorf((du[i] - ra) / 8.0)), int(floorf((du[i] + ra) / 8.0)) + 1):
			for z in range(int(floorf((du[i + 1] - ra) / 8.0)), int(floorf((du[i + 1] + ra) / 8.0)) + 1):
				var q := Vector2i(x, z)
				var l: PackedFloat32Array = dur.get(q, PackedFloat32Array())
				l.append_array(du.slice(i, i + 4))
				dur[q] = l
	d["dur"] = dur
	_poste(d)
	var pru := OS.get_environment("PYC_SITIO").split(":", false)   # TODO-TESTEO: k:i:tipo
	if pru.size() == 3 and int(pru[0]) == k:
		var q: Dictionary = d["sitios"][int(pru[1])]
		q["tipo"] = pru[2]
		q["sol"] = PackedByteArray()
		q["sol"].resize((Mo.obra().get_meta("c_" + pru[2])["v"] as PackedVector3Array).size() * 4)
		q["sol"].fill(235)
	for si: Dictionary in d["sitios"]:
		var mo: Dictionary = r.get_meta("ciudad") if si["tipo"] == "ciudad" else Mo.obra().get_meta("c_" + str(si["tipo"]))
		si["mo"] = mo
		si["k"] = k
		si["R"] = float(mo["R"])
		si["b"] = Basis(Vector3.UP, float(si["giro"]))
		si["bi"] = (si["b"] as Basis).inverse()
		si["rej"] = _rejilla_cajas(mo)
	sec[k] = d
	d["nodo"].position.z = (k - base) * LZ
	add_child(d["nodo"])
	_paso_cola.append_array(_pasos_de(d))


## Las cajas de un edificio repartidas en casillas de 3 m (el faro tiene cuatrocientas). Es la misma para todos los de su tipo
## Donde se parten los dos caminos, un poste que dice qué hay por cada uno
func _poste(d: Dictionary) -> void:
	var l: Array = d["caminos"]
	if l.size() < 2:
		return
	var a: PackedVector2Array = l[0]["p"]
	var b: PackedVector2Array = l[1]["p"]
	for i in range(4, 60):
		if a[i].distance_to(b[i]) < 27.0:
			continue
		var m := (a[i] + b[i]) * 0.5
		var mo: Dictionary = Mo.obra().get_meta("c_cruce")
		var so := PackedByteArray()
		so.resize((mo["v"] as PackedVector3Array).size() * 4)
		so.fill(235)
		d["sitios"] = (d["sitios"] as Array) + [{"tipo": "cruce", "p": Vector3(m.x, float(l[0]["y"][i]) * 0.5 + float(l[1]["y"][i]) * 0.5, m.y), "giro": atan2(m.x, m.y), "camino": 0, "av": i * 5.0, "sol": so, "iz": 0 if (a[i] - m).cross(m) > 0.0 else 1}]
		return


const AVISA := {"pueblo": "NO HAGÁIS RUIDO", "polvorin": "ZONA MILITAR · PROHIBIDO EL PASO", "palacio": "CERRADO POR REFORMA", "convoy": "SE BUSCA. RECOMPENSA"}

## Donde sale la pista de un sitio lejano, un cartel: qué hay, a cuánto y hacia qué lado
func _poste_pista(d: Dictionary, q: Array) -> void:
	var s: Array = q[1]
	var a := Vector2(s[0], s[2])
	var me := INF
	var ru := Vector2(0, 1)
	for c: Dictionary in d["caminos"]:
		var l: PackedVector2Array = c["p"]
		for i in range(1, l.size() - 1):
			var m := l[i].distance_squared_to(a)
			if m < me:
				me = m
				ru = (l[i + 1] - l[i - 1]).normalized()
	var v := (Vector2(s[3], s[4]) - a).normalized()
	var iz := ru.cross(v) < 0.0          # hacia dónde tuerce
	var n := Vector2(ru.y, -ru.x) * (1.0 if iz else -1.0)          # a la izquierda según se va al norte es +x
	var p := a + n * 8.0 - ru * 15.0
	var mo: Dictionary = Mo.obra().get_meta("c_cruce")
	var mi := Mo.nodo(Mo.malla(mo, _sol_lleno(mo)), _m_casa, _m_vid)
	mi.transform = Transform3D(Basis(Vector3.UP, atan2(ru.x, ru.y) + (0.22 if iz else -0.22)), Vector3(p.x, altura(p.x, p.y + (int(d["k"]) - base) * LZ), p.y))
	mi.visibility_range_end = 700.0
	d["nodo"].add_child(mi)
	_rotula(mi, [str(Hd.NOM[q[0]]).to_upper(), ("◄   %s km" if iz else "%s km   ►") % ("%.1f" % (float(q[2]) / 1000.0)).replace(".", ","), str(AVISA[q[0]])])


## Antes de cada río, otro: lo que cubre por el camino y dónde queda el vado
func _poste_rio(d: Dictionary, r: Dictionary) -> void:
	var m: Dictionary = r["m"]
	for c: Dictionary in d["caminos"]:
		var l: PackedVector2Array = c["p"]
		for i in range(8, l.size() - 2):
			var q := (l[i].x - float(m["x0"])) / 16.0
			var j := floori(q)
			if j < 0 or j >= int(m["n"]) - 1 or l[i].y < float(m["z"][j]) - float(m["w"][j]):
				continue
			if l[i].y > float(m["z"][j]) + float(m["w"][j]):
				break
			var hon := 0.0          # lo más hondo que va a encontrar por el camino
			for k in range(i, mini(l.size(), i + 70)):
				hon = maxf(hon, float(r["y"]) - float(c["y"][k]))
			var a := l[i - 7]
			var ru := (l[i - 6] - l[i - 8]).normalized()
			var n := Vector2(-ru.y, ru.x)          # a la derecha del camino
			var p := a + n * 7.0
			var mo: Dictionary = Mo.obra().get_meta("c_cruce")
			var mi := Mo.nodo(Mo.malla(mo, _sol_lleno(mo)), _m_casa, _m_vid)
			mi.transform = Transform3D(Basis(Vector3.UP, atan2(ru.x, ru.y) - 0.20), Vector3(p.x, altura(p.x, p.y + (int(d["k"]) - base) * LZ), p.y))
			mi.visibility_range_end = 500.0
			d["nodo"].add_child(mi)
			var va := roundi(float(r["vado"]) / 10.0) * 10
			_rotula(mi, ["AGUA", "POR AQUÍ CUBRE %d cm" % (roundi(hon * 20.0) * 5), ("◄   VADO A %d m" % va if int(r["lado"]) > 0 else "VADO A %d m   ►" % va) if va > 0 else "SIN PARAR"])
			break


func _rotula(mi: Node3D, te: Array) -> void:
	for f in 3:
		var t: String = te[f]
		var e := Label3D.new()
		e.text = t
		e.font_size = 64
		e.outline_size = 0
		e.modulate = Color(0.10, 0.08, 0.07) if f > 0 else Color(0.98, 0.93, 0.80)
		e.double_sided = false
		e.width = 960.0
		e.position = Vector3(0, [2.71, 2.06, 1.31][f], -0.14)
		e.rotation.y = PI
		e.visibility_range_end = 130.0
		mi.add_child(e)
		var w := e.font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x if e.font != null else ThemeDB.fallback_font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x
		e.pixel_size = minf(0.0034 if f > 0 else 0.0042, (3.1 if f > 0 else 2.2) / maxf(1.0, w))


func _letras_poste(d: Dictionary, si: Dictionary, mi: Node3D) -> void:
	si["p"].y = altura(si["p"].x, si["p"].z + (int(d["k"]) - base) * LZ)
	mi.position.y = si["p"].y
	var k: int = d["k"]
	var iz: int = si["iz"]
	var te: Array = []
	for f in 3:
		var t := "EL FARO  %d km" % int((float(acum[N]) - float(acum[k])) / 1000.0)
		if f > 0:
			var c := iz if f == 1 else 1 - iz
			var q: Array = _pl[k]["sitios"].filter(func(x): return int(x[3]) == c and float(x[4]) > 200.0 and not x[0] in Hd.LEJOS)
			q.sort_custom(func(x, y): return float(x[4]) < float(y[4]))
			var o: Array = []
			for x: Array in q.slice(0, 3):
				o.append(str(Hd.NOM[x[0]]))
			t = ("◄  " if f == 1 else "") + " · ".join(o) + ("  ►" if f == 2 else "")
		te.append(t)
	_rotula(mi, te)


var _pl: Array = []
static var _rejas := {}
static func _rejilla_cajas(mo: Dictionary) -> Dictionary:
	if mo.has("rej"):
		return mo["rej"]
	var o := {}
	var c: PackedFloat32Array = mo["cajas"]
	for i in range(0, c.size(), 7):
		var r := sqrt(c[i + 3] * c[i + 3] + c[i + 5] * c[i + 5]) + 0.5
		for x in range(floori((c[i] - r) / 3.0), floori((c[i] + r) / 3.0) + 1):
			for z in range(floori((c[i + 2] - r) / 3.0), floori((c[i + 2] + r) / 3.0) + 1):
				var q := Vector2i(x, z)
				var l: PackedInt32Array = o.get(q, PackedInt32Array())
				l.append(i)
				o[q] = l
	mo["rej"] = o
	return o


## Lo que hay que montar de un sector, en trozos cortos (uno o dos por fotograma)
func _pasos_de(d: Dictionary) -> Array:
	var o: Array = []
	var tej: PackedInt32Array = d["tej"]
	var bl := {}
	for i in range(0, tej.size(), 4):
		var p := tej[i + 2]
		var g := 256 if p <= 8 else 1
		var k := Vector3i(floori(float(tej[i]) / g), floori(float(tej[i + 1]) / g), p)
		if not bl.has(k):
			bl[k] = []
		bl[k].append(i)
	d["mat"] = _suelo_de(d)
	var ks: Array = bl.keys()
	ks.sort_custom(func(x, y): return x.z > y.z)          # primero lo lejano: que no falte el horizonte
	for k: Vector3i in ks:
		o.append([d["k"], _bloque.bind(d, k, bl[k])])
	for q: Array in d["cosas"]:
		o.append([d["k"], _grupo.bind(d, q)])
	for si: Dictionary in d["sitios"]:
		var tz: Array = si["mo"].get("tz", [])
		for i in tz.size():
			o.append([d["k"], (_levanta_trozo if si["tipo"] != "ciudad" else _levanta_barrio).bind(d, si, i)])
		o.append([d["k"], _levanta.bind(d, si)])
	o.append([d["k"], _remata.bind(d)])
	return o


static var _idx: Array = []
static var _red := {}
static func _prepara_red() -> void:
	if not _idx.is_empty():
		return
	for n in [1, 2, 4]:
		var una := PackedInt32Array()
		for z in range(0, 16, n):
			for x in range(0, 16, n):
				var a: int = z * 17 + x
				una.append_array([a, a + n, a + 17 * n, a + n, a + 18 * n, a + 17 * n])
		var l := PackedInt32Array()
		for k in 16:
			for q in una:
				l.append(q + k * 289)
		_idx.append([l, una.size()])
	for p: int in [4, 8, 32, 128]:
		var lado := 4 if p <= 8 else 1
		for bz in lado:
			for bx in lado:
				var v := PackedVector3Array()
				for z in 17:
					for x in 17:
						v.append(Vector3(bx * 64 + x * p, 0, bz * 64 + z * p))
				_red[[p, bx, bz]] = v


func _bloque(d: Dictionary, k: Vector3i, lista: Array) -> void:
	var p := k.z
	var g := 256 if p <= 8 else 1
	var tej: PackedInt32Array = d["tej"]
	var dat: PackedByteArray = d["dat"]
	var v := PackedVector3Array()
	var c0 := PackedByteArray()
	var c1 := PackedByteArray()
	var c2 := PackedByteArray()
	var y0 := INF
	var y1 := -INF
	for i: int in lista:
		var o := tej[i + 3]
		v.append_array(_red[[p, (tej[i] - k.x * g) / 64, (tej[i + 1] - k.y * g) / 64]])
		c0.append_array(dat.slice(o, o + 1156))
		c1.append_array(dat.slice(o + 1156, o + 2312))
		c2.append_array(dat.slice(o + 2312, o + 3468))
		for q in range(0, 1156, 36):
			var h := (dat[o + q] * 256 + dat[o + q + 1]) * 0.02 - 450.0
			y0 = minf(y0, h)
			y1 = maxf(y1, h)
	var n := lista.size()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_CUSTOM0] = c0
	a[Mesh.ARRAY_CUSTOM1] = c1
	a[Mesh.ARRAY_CUSTOM2] = c2
	a[Mesh.ARRAY_INDEX] = (_idx[0][0] as PackedInt32Array).slice(0, n * int(_idx[0][1]))
	const CANAL := Mesh.ARRAY_CUSTOM_RGBA8_UNORM
	const BANDERAS := (CANAL << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (CANAL << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) | (CANAL << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT)
	var m := ArrayMesh.new()
	var fa := 0.14 if p <= 8 and d["clave"] == "sierra" and y1 - y0 < 5.0 and k.y * g > 600 and k.y * g < 2900 else 1.0          # el suelo de la ciudad es casi llano: con menos sobra
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {p * 0.16 * fa: (_idx[1][0] as PackedInt32Array).slice(0, n * int(_idx[1][1])), p * 0.42 * fa: (_idx[2][0] as PackedInt32Array).slice(0, n * int(_idx[2][1]))} if p <= 8 else {}, BANDERAS)
	var ma := 6.0 + p * 1.4
	var an := 320.0 if p <= 8 else p * 16.0
	m.custom_aabb = AABB(Vector3(0, y0 - ma, 0), Vector3(an, y1 - y0 + ma * 2.0, an))
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = d["mat"]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(k.x * g, 0, k.y * g)
	d["nodo"].add_child(mi)


## Las matas son hojas sueltas: de lejos (y siempre, con los gráficos bajos) se pinta una de cada dos
func _menos_hojas(m: Mesh) -> ArrayMesh:
	var a := m.surface_get_arrays(0)
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var me := PackedInt32Array()
	var po := PackedInt32Array()
	for i in range(0, ix.size(), 3):
		if (ix[i] / 6) % 2 == 0:          # seis vértices por hoja
			me.append_array(ix.slice(i, i + 3))
			if (ix[i] / 6) % 8 == 0:
				po.append_array(ix.slice(i, i + 3))
	var o := ArrayMesh.new()
	if _baja:
		a[Mesh.ARRAY_INDEX] = me
	o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {0.06: po} if _baja else {0.05: me, 0.14: po}, m.surface_get_format(0) & ~0xFFF & ~Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	o.custom_aabb = m.get_aabb()
	return o


func _grupo(d: Dictionary, q: Array) -> void:
	var nom: String = q[0]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _mallas[nom]
	mm.instance_count = q[1]
	mm.buffer = q[2]
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = _mat("cosa")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = q[3]
	if LEJOS.has(nom):
		mi.visibility_range_end = float(LEJOS[nom]) * (0.72 if _baja else 1.0) + 130.0
	d["nodo"].add_child(mi)


func _levanta_trozo(d: Dictionary, si: Dictionary, i: int) -> void:
	var mi := Mo.nodo(Mo.trozo(si["mo"], si["sol"], i), _m_casa, _m_vid)
	mi.transform = Transform3D(si["b"], si["p"])
	mi.visibility_range_end = 2600.0 * (0.75 if _baja else 1.0)
	d["nodo"].add_child(mi)


## Un pedazo de 64 m de la ciudad: la malla viene hecha. Las calles de lejos no se ven (hay casas delante): cuanto más bajo de gráficos, antes se quita
func _levanta_barrio(d: Dictionary, si: Dictionary, i: int) -> void:
	var m: ArrayMesh = si["mo"]["mallas"][i]
	var mi := Mo.nodo(m, _m_casa, _m_vid)
	mi.position = (si["p"] as Vector3) + (si["mo"]["centros"][i] as Vector3)
	mi.visibility_range_end = maxf(480.0, m.get_aabb().size.y * 44.0) if not _baja else maxf(260.0, m.get_aabb().size.y * 26.0)
	d["nodo"].add_child(mi)


## Los coches muertos de la ciudad, juntos por modelo y por barrio (son cientos)
func _pecios_ciudad(d: Dictionary, si: Dictionary) -> void:
	var gr := {}
	for q: Array in si["mo"]["serv"]:
		if str(q[0]) != "pecio":
			continue
		var p := Vector3(q[1], q[2], q[3])
		var k := [PECIOS[absi(hash([roundi(p.x * 3.0), roundi(p.z * 3.0)])) % PECIOS.size()], floori(p.x / 128.0), floori(p.z / 128.0)]
		if not gr.has(k):
			gr[k] = []
		gr[k].append([p, float(q[4]), float(q[5]) if q.size() > 5 else 0.9])
	_hay_pecio()
	for k: Array in gr:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = ModeloCoche.malla_ia(k[0])
		mm.instance_count = gr[k].size()
		var c := Vector3(k[1] * 128.0 + 64.0, 0, k[2] * 128.0 + 64.0)
		for i in gr[k].size():
			var p: Vector3 = gr[k][i][0]
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, gr[k][i][1]) * Basis(Vector3.BACK, sin(p.x * 7.0) * 0.05), p - c - Vector3(0, 0.16, 0)))
			mm.set_instance_custom_data(i, Color(absi(hash(p.z)) % 8, gr[k][i][2], 0.0, 0.0))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = _m_pecio
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = (si["p"] as Vector3) + c
		mi.visibility_range_end = 300.0 if not _baja else 210.0
		d["nodo"].add_child(mi)


func _levanta(d: Dictionary, si: Dictionary) -> void:
	var mi: MeshInstance3D
	if not (si["mo"].get("tz", []) as Array).is_empty():          # ya está montado a trozos
		mi = MeshInstance3D.new()
	else:
		mi = Mo.nodo(Mo.malla(si["mo"], si["sol"]), _m_casa, _m_vid)
		mi.visibility_range_end = maxf(1100.0, mi.mesh.get_aabb().size.y * 220.0) * (0.75 if _baja else 1.0)          # más allá no llega a cuatro puntos de alto
	mi.transform = Transform3D(si["b"], si["p"])
	d["nodo"].add_child(mi)
	si["nodo"] = mi
	if si["tipo"] == "ciudad":
		_pecios_ciudad(d, si)
	_partes(d, si, mi)
	if si["tipo"] == "cruce":
		_letras_poste(d, si, mi)
	si["sol"] = PackedByteArray()


## Lo que se mueve de un sitio (la noria, los balancines, el plato del radiotelescopio) y el pozo que arde
func _partes(d: Dictionary, si: Dictionary, padre: Node3D) -> void:
	for q: Array in si["mo"]["serv"]:
		var t := str(q[0])
		var p := Vector3(q[1], q[2], q[3])
		if t.begins_with("mov_"):
			var mo: Dictionary = Mo.obra().get_meta("c_" + t)
			var n := Mo.nodo(Mo.malla(mo, _sol_lleno(mo)), _m_casa, _m_vid)
			n.position = p
			n.rotation.y = float(q[4])
			padre.add_child(n)
			var e := {"n": n, "t": t, "g": float(q[4]), "f": fmod(p.x * 1.7 + p.z, 6.0), "k": int(d["k"])}
			if t == "mov_noria":          # las barcas cuelgan: no giran con la rueda
				var mb: Dictionary = Mo.obra().get_meta("c_mov_barca")
				var mm := MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.mesh = Mo.malla(mb, _sol_lleno(mb))
				mm.instance_count = 12
				var mi := MultiMeshInstance3D.new()
				mi.multimesh = mm
				mi.material_override = _m_casa
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mi.position = p
				mi.custom_aabb = AABB(Vector3(-13, -14, -3), Vector3(26, 28, 6))
				padre.add_child(mi)
				e["b"] = mm
			_moviles.append(e)
		elif t == "pecio" and si["tipo"] != "ciudad":          # un coche muerto: el modelo de lejos de los de verdad, descolorido
			var n := pecio_suelto(p, float(q[4]))
			padre.add_child(n)
		elif t == "arde":
			var ll := MeshInstance3D.new()
			ll.mesh = _malla_llama()
			ll.material_override = _mat_llama()
			ll.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ll.position = p
			padre.add_child(ll)
			var w: Vector3 = (si["p"] as Vector3) + (si["b"] as Basis) * p
			d["fuegos"].append([w.x, w.y + 3.0, w.z, 0])
			d["columna"] = (d.get("columna", []) as Array) + [[w + Vector3(0, 4.0, 0), 50.0, 0.0, Color(0, 0, 0)], [w + Vector3(0.5, 8.0, 0.5), 84.0, 0.0, Color(0.03, 0, 0)]]


## Un coche muerto suelto: el modelo de lejos de los de verdad, descolorido
func pecio_suelto(p: Vector3, a: float) -> MultiMeshInstance3D:
	var n := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	var ti: String = PECIOS[absi(hash([roundi(p.x * 3.0), roundi(p.z * 3.0)])) % PECIOS.size()]
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = ModeloCoche.malla_ia(ti)
	mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D(Basis(Vector3.BACK, sin(p.x * 7.0) * 0.05), Vector3(0, -0.16, 0)))
	mm.set_instance_custom_data(0, Color(absi(hash(p.z)) % 8, 0.9, 0.0, 0.0))
	n.multimesh = mm
	_hay_pecio()
	n.material_override = _m_pecio
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visibility_range_end = 320.0
	n.position = p
	n.rotation.y = a
	return n


const PECIOS := ["utilitario", "ranchera", "furgo", "pickup", "utilitario", "berlina31", "ranchera"]
var _m_pecio: ShaderMaterial
func _hay_pecio() -> void:
	if _m_pecio == null:
		_m_pecio = Mo.material_pecio()
		_todos.append(_m_pecio)
		_luz_k = -1.0


static func _sol_lleno(mo: Dictionary) -> PackedByteArray:
	if not mo.has("sol1"):
		var so := PackedByteArray()
		so.resize((mo["v"] as PackedVector3Array).size() * 4)
		so.fill(235)
		mo["sol1"] = so
	return mo["sol1"]


var _moviles: Array = []

func _mueve_partes(ti: float) -> void:
	_moviles = _moviles.filter(func(e): return is_instance_valid(e["n"]))
	var o := ojo_en()
	for e: Dictionary in _moviles:
		var n: Node3D = e["n"]
		if not n.is_inside_tree() or n.global_position.distance_squared_to(o) > 420.0 * 420.0:
			continue
		var a := ti + float(e["f"])
		match e["t"]:
			"mov_balancin":
				n.rotation.x = 0.22 * sin(a * 1.15)
			"mov_plato":
				n.rotation.y = float(e["g"]) + a * 0.05
			"mov_noria":
				var g := a * 0.11 + 0.05 * sin(a * 0.9)
				n.rotation.z = -g
				var mm: MultiMesh = e["b"]
				for i in 12:
					var q := TAU * i / 12.0 + g
					mm.set_instance_transform(i, Transform3D(Basis(Vector3(0, 0, 1), 0.10 * sin(a * 1.3 + i * 1.7)), Vector3(sin(q) * 10.6, cos(q) * 10.6, 0)))


static var _mll: ArrayMesh
static var _mal: ShaderMaterial
static func _malla_llama() -> ArrayMesh:
	if _mll != null:
		return _mll
	var v := PackedVector3Array()
	var u := PackedVector2Array()
	var t := PackedInt32Array()
	for q in 3:          # tres telas cruzadas
		var a := PI * q / 3.0
		var d := Vector3(cos(a), 0, sin(a)) * 3.4
		var o := v.size()
		for y in 9:
			for x in 2:
				v.append(d * (x * 2.0 - 1.0) + Vector3(0, y / 8.0 * 17.0, 0))
				u.append(Vector2(x, y / 8.0))
		for y in 8:
			var i := o + y * 2
			t.append_array([i, i + 1, i + 3, i, i + 3, i + 2])
	var ar := []
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX] = v
	ar[Mesh.ARRAY_TEX_UV] = u
	ar[Mesh.ARRAY_INDEX] = t
	_mll = ArrayMesh.new()
	_mll.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
	_mll.custom_aabb = AABB(Vector3(-5, -1, -5), Vector3(10, 20, 10))
	return _mll


func _mat_llama() -> ShaderMaterial:
	if _mal != null:
		return _mal
	var s := Shader.new()
	s.code = """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled, fog_disabled;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
void vertex() {
	VERTEX.xz += vec2(sin(TIME * 2.3 + UV.y * 5.0), cos(TIME * 1.9 + UV.y * 4.0)) * UV.y * UV.y * 0.9;
}
void fragment() {
	float y = UV.y;
	float x = UV.x * 2.0 - 1.0;
	float n = texture(ruido, vec2(UV.x * 0.7 + 0.13, y * 0.75 - TIME * 0.95)).r;
	float m = texture(ruido, vec2(UV.x * 1.6, y * 1.7 - TIME * 1.7)).r;
	float r = (n * 0.65 + m * 0.35) * 2.0 - 1.0;
	float an = mix(0.12, 0.92, smoothstep(0.0, 0.42, y)) * (1.0 - 0.80 * smoothstep(0.42, 1.0, y));
	float f = 1.0 - smoothstep(an * 0.18, an, abs(x + r * 0.55 * y) + 0.22 * abs(r) * y);
	f *= smoothstep(-0.35, 0.45, r * 1.5 + 1.05 - y * 1.55);
	f *= smoothstep(0.0, 0.03, y);
	vec3 c = mix(vec3(0.62, 0.05, 0.005), vec3(1.0, 0.30, 0.02), smoothstep(0.08, 0.45, f));
	c = mix(c, vec3(1.0, 0.72, 0.18), smoothstep(0.45, 0.80, f - 0.25 * y));
	c = mix(c, vec3(1.0, 0.95, 0.62), smoothstep(0.80, 1.0, f - 0.35 * y));
	ALBEDO = c;
	ALPHA = clamp(smoothstep(0.02, 0.40, f), 0.0, 1.0) * 0.96;
}
"""
	_mal = ShaderMaterial.new()
	_mal.shader = s
	_mal.set_shader_parameter("ruido", _tex("res://texturas/i_ruido.png"))
	return _mal


## Lo especial de cada desierto: mar de nubes, mar, lava, humos, bengalas
func _remata(d: Dictionary) -> void:
	var no: Node3D = d["nodo"]
	var cl: String = d["clave"]
	match cl:
		"nubes", "bajada", "volcan":
			var m := _malla_sabana()
			var mi := MeshInstance3D.new()
			mi.mesh = m
			mi.material_override = _sab(cl)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.custom_aabb = AABB(Vector3(-9000, -40, -9000), Vector3(18000, 80, 18000))
			if cl == "volcan":
				var ce: Array = d["s"]["centro"]
				mi.position = Vector3(ce[0], float(ce[3]) - 46.0, ce[1])
				mi.scale = Vector3(0.05, 1, 0.05)
			else:
				mi.position.y = NUBE_Y if cl == "nubes" else MAR_Y
				d["sab"] = mi
			no.add_child(mi)
		"muralla":
			d["telon"] = []
			var ma := _malla_telon()
			for q in 2:
				var mi := MeshInstance3D.new()
				mi.mesh = ma
				mi.material_override = _tel()
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mi.custom_aabb = AABB(Vector3(-6000, -100, -400), Vector3(12000, 1200, 800))
				no.add_child(mi)
				d["telon"].append(mi)
	Ag.monta(self, d)
	for q: Array in d["s"].get("sendas", []):
		_poste_pista(d, q)
	for q: Dictionary in d["s"].get("agua", []):
		_poste_rio(d, q)
	var l: Array = []
	for q: Array in d["s"].get("bocas", []):
		l.append([Vector3(q[0], float(q[1]) + 0.6, q[2]), 9.0, 0.0])
	if cl == "volcan":
		for q: Array in d["s"]["vapor2"]:
			l.append([Vector3(q[0], float(q[2]) + 1.0, q[1]), 13.0, 0.0])
		var ce: Array = d["s"]["centro"]
		for k in 5:
			var a := k * 1.26
			l.append([Vector3(float(ce[0]) + cos(a) * 70.0, float(ce[3]) - 46.0, float(ce[1]) + sin(a) * 70.0), 330.0 + 60.0 * (k % 3), 0.0])
	for si: Dictionary in d["sitios"]:
		for q: Array in si["mo"]["serv"]:
			if str(q[0]) in ["fuego", "antorcha"]:
				var p: Vector3 = (si["p"] as Vector3) + (si["b"] as Basis) * Vector3(q[1], q[2], q[3])
				d["fuegos"].append([p.x, p.y + 0.3, p.z, 0])
				if str(q[0]) == "fuego":          # bajo techo, sin humo
					l.append([p, 3.2, 0.0])
	l.append_array(d.get("columna", []))
	if not l.is_empty():
		_humos_en(no, l)
	var h: Array = []
	for q: Array in d["s"]["fuegos"]:
		d["fuegos"].append(q)
	for q: Array in d["fuegos"]:
		h.append([Vector3(q[0], q[1], q[2]), Color(1.0, 0.30, 0.20) if int(q[3]) == 1 else Color(1.0, 0.55, 0.16), 3.6 if int(q[3]) == 1 else 2.6])
	if not h.is_empty():
		_halos_en(no, h)
	d["entero"] = true
	d["cosas"] = []
	listo.emit(int(d["k"]))


func _cuelga(no: Node3D, l: Array, mat: String, malla: Mesh) -> void:
	var antes := get_child_count()
	_nube_de(l, mat, malla, 0.0)
	var q := get_child(antes)
	remove_child(q)
	no.add_child(q)


func _halos_en(no: Node3D, h: Array) -> void:
	var l: Array = []
	for i in h.size():
		l.append([h[i][0], h[i][1], Color(h[i][2], fmod(i * 0.37, 1.0), 0, 0)])
	_cuelga(no, l, "halo", _malla_cuadro())


func _humos_en(no: Node3D, h: Array) -> void:
	var l: Array = []
	for i in h.size():
		l.append([h[i][0], h[i][3] if h[i].size() > 3 else Color.WHITE, Color(h[i][1], i * 0.61, h[i][2], 0)])
	_cuelga(no, l, "humo", _malla_cuadro(true))


static var _msab: ArrayMesh
func _malla_sabana() -> ArrayMesh:
	if _msab != null:
		return _msab
	var v := PackedVector3Array()
	var t := PackedInt32Array()
	var an := [0.0, 12.0, 30.0, 55.0, 90.0, 140.0, 210.0, 310.0, 460.0, 680.0, 1000.0, 1500.0, 2300.0, 3600.0, 6200.0]
	for r: float in an:
		for i in 49:
			v.append(Vector3(sin(TAU * i / 48.0) * r, 0, cos(TAU * i / 48.0) * r))
	for j in an.size() - 1:
		for i in 48:
			var a: int = j * 49 + i
			t.append_array([a, a + 49, a + 50, a, a + 50, a + 1])
	var a2 := []
	a2.resize(Mesh.ARRAY_MAX)
	a2[Mesh.ARRAY_VERTEX] = v
	a2[Mesh.ARRAY_INDEX] = t
	_msab = ArrayMesh.new()
	_msab.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a2)
	return _msab


static var _mtel: ArrayMesh
func _malla_telon() -> ArrayMesh:
	if _mtel != null:
		return _mtel
	var v := PackedVector3Array()
	var u := PackedVector2Array()
	var t := PackedInt32Array()
	for j in 9:
		for i in 61:
			v.append(Vector3((i / 60.0 - 0.5) * 9000.0, -60.0 + 560.0 * j / 8.0, 0))
			u.append(Vector2(i / 60.0, j / 8.0))
	for j in 8:
		for i in 60:
			var a := j * 61 + i
			t.append_array([a, a + 61, a + 62, a, a + 62, a + 1])
	var a2 := []
	a2.resize(Mesh.ARRAY_MAX)
	a2[Mesh.ARRAY_VERTEX] = v
	a2[Mesh.ARRAY_TEX_UV] = u
	a2[Mesh.ARRAY_INDEX] = t
	_mtel = ArrayMesh.new()
	_mtel.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a2)
	return _mtel


func _suelta(k: int) -> void:
	if not sec.has(k):
		return
	_todos.erase(sec[k]["mat"])
	(sec[k]["nodo"] as Node3D).queue_free()
	sec.erase(k)
	_paso_cola = _paso_cola.filter(func(q): return int(q[0]) != k)


## Que estén los sectores donde hay alguien y sus vecinos. Se llama a menudo; lee en otro núcleo
func atiende(ps: Array, todo := false) -> void:
	var hace := {}
	for p: Vector3 in ps:
		var z := p.z / LZ + base
		var k := clampi(floori(z), 0, N - 1)
		hace[k] = 0
		if k + 1 < N:
			hace[k + 1] = 1
		if k > 0:
			hace[k - 1] = 1
	for k: int in hace:
		if not sec.has(k) and not pide.has(k):
			var ru := "res://modelos/hi_%02d.res" % k
			ResourceLoader.load_threaded_request(ru, "", false, ResourceLoader.CACHE_MODE_IGNORE)
			pide[k] = ru
	for k: int in pide.keys():
		var e := ResourceLoader.load_threaded_get_status(pide[k])
		if e == ResourceLoader.THREAD_LOAD_LOADED:
			_abre(k, ResourceLoader.load_threaded_get(pide[k]))
			pide.erase(k)
			if not todo:
				break
		elif e == ResourceLoader.THREAD_LOAD_FAILED or e == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			pide.erase(k)
	for k: int in sec.keys():
		if not hace.has(k) and ps.all(func(p): return absf(p.z / LZ + base - (k + 0.5)) > 1.75):
			_suelta(k)


## Muda el origen al sector k
func muda(k: int) -> void:
	if k == base:
		return
	var d := k - base
	base = k
	for q: int in sec:
		sec[q]["nodo"].position.z = (q - base) * LZ
	_luz_k = -1.0
	corre_origen.emit(d)


# ------------------------------------------------------------------ el suelo

func _de(z: float) -> Dictionary:
	return sec.get(clampi(floori(z / LZ) + base, 0, N - 1), {})


func hay_suelo(p: Vector3) -> bool:
	return not _de(p.z).is_empty()


func _teja_en(d: Dictionary, x: float, z: float) -> int:
	var c: Array = d["c"]
	var i := floori((x - c[0]) / 64.0)
	var j := floori((z - c[1]) / 64.0)
	if i >= 0 and j >= 0 and i < c[2] and j < c[3]:
		var q: int = d["cel"][j * c[2] + i]
		if q >= 0:
			return q
	c = d["l"]
	i = floori((x - c[0]) / 512.0)
	j = floori((z - c[1]) / 512.0)
	return d["lej"][j * c[2] + i] if i >= 0 and j >= 0 and i < c[2] and j < c[3] else -1


func altura(x: float, z: float, _y := NAN) -> float:
	var d := _de(z)
	if d.is_empty():
		return 0.0
	z -= (int(d["k"]) - base) * LZ
	var q := _teja_en(d, x, z)
	if q < 0:
		return -60.0
	var tej: PackedInt32Array = d["tej"]
	var dat: PackedByteArray = d["dat"]
	var p := float(tej[q + 2])
	var fx := (x - tej[q]) / p
	var fz := (z - tej[q + 1]) / p
	var ix := clampi(int(fx), 0, 15)
	var iz := clampi(int(fz), 0, 15)
	fx -= ix
	fz -= iz
	var k := tej[q + 3] + (iz * 17 + ix) * 4
	var hb := dat[k + 4] * 256 + dat[k + 5]
	var hc := dat[k + 68] * 256 + dat[k + 69]
	if fx + fz <= 1.0:
		var ha := dat[k] * 256 + dat[k + 1]
		return (ha + (hb - ha) * fx + (hc - ha) * fz) * 0.02 - 450.0
	var hd := dat[k + 72] * 256 + dat[k + 73]
	return (hd + (hc - hd) * (1.0 - fx) + (hb - hd) * (1.0 - fz)) * 0.02 - 450.0


func _firme_de(x: float, z: float) -> Vector3:
	var d := _de(z)
	if d.is_empty():
		return Vector3(0.1, 0, 1)
	z -= (int(d["k"]) - base) * LZ
	var q := _teja_en(d, x, z)
	if q < 0:
		return Vector3(0.3, 0.0, 1.0)
	var tej: PackedInt32Array = d["tej"]
	var dat: PackedByteArray = d["dat"]
	var p := float(tej[q + 2])
	var k := tej[q + 3] + (clampi(roundi((z - tej[q + 1]) / p), 0, 16) * 17 + clampi(roundi((x - tej[q]) / p), 0, 16)) * 4
	return Vector3(dat[k + 1156 * 2 + 3], dat[k + 1156 + 3], dat[k + 2]) / 255.0


func muestra(x: float, z: float, y := NAN) -> Vector4:
	var d := _de(z)
	clave = str(d.get("clave", "camello"))
	return super.muestra(x, z, y)


## Punto y rumbo del camino: k sector, c camino, a metros
func camino(k: int, c: int, a: float, lado := 0.0) -> Array:
	var d: Dictionary = sec[k]
	var l: Array = d["caminos"]
	var p: PackedVector2Array = l[clampi(c, 0, l.size() - 1)]["p"]
	var i := clampi(int(a / 5.0), 0, p.size() - 2)
	var q := p[i].lerp(p[i + 1], clampf(a / 5.0 - i, 0.0, 1.0))
	var t := (p[i + 1] - p[i]).normalized()
	q += Vector2(t.y, -t.x) * lado
	var z := q.y + (k - base) * LZ
	return [Vector3(q.x, altura(q.x, z), z), atan2(t.x, t.y)]


func punto(av: float, lado: float) -> Vector3:
	if not sec.has(base):
		return Vector3(lado, 0, av)
	return camino(base, 0, maxf(av, 0.0), lado)[0]


func rumbo_de(_av: float) -> float:
	return 0.0


func ancho(_av: float) -> float:
	return 14.0


func cabe(_x: float, _z: float) -> bool:
	return true


func pared(_x: float, _z: float) -> float:
	return 40.0


func y_ruta(_av: float) -> float:
	return 0.0


## [sector, camino, índice, lateral] del punto del camino más cercano
func cerca(p: Vector3, id := -1) -> Array:
	var k := clampi(floori(p.z / LZ) + base, 0, N - 1)
	if not sec.has(k):
		return [k, 0, 0, 0.0]
	var q := Vector2(p.x, p.z - (k - base) * LZ)
	var me := INF
	var o := [k, 0, 0, 0.0]
	var an: Array = _cam_ant.get(id, [])
	var l: Array = sec[k]["caminos"]
	for c in l.size():
		var pu: PackedVector2Array = l[c]["p"]
		var i0 := 0
		var i1 := pu.size()
		var st := 6
		if not an.is_empty() and int(an[0]) == k:
			if int(an[1]) != c:
				continue
			i0 = maxi(0, int(an[2]) - 14)
			i1 = mini(pu.size(), int(an[2]) + 15)
			st = 1
		for v in 2:
			var b := -1
			for i in range(i0, i1, st):
				var e := pu[i].distance_squared_to(q)
				if e < me:
					me = e
					b = i
			if b >= 0:
				o = [k, c, b, 0.0]
			if st == 1 or b < 0:
				break
			i0 = maxi(0, b - 6)
			i1 = mini(pu.size(), b + 7)
			st = 1
	var pf: PackedVector2Array = l[o[1]]["p"]
	var j: int = clampi(o[2], 0, pf.size() - 2)
	var t := (pf[j + 1] - pf[j]).normalized()
	var w := q - pf[o[2]]
	o[3] = w.x * t.y - w.y * t.x
	if id >= 0:
		if me > 160.0 * 160.0:
			_cam_ant.erase(id)
		else:
			_cam_ant[id] = o
	return o


## Metros de viaje desde el principio, por el camino que se vaya
func avance_de(o: Array) -> float:
	var n: int = maxi(1, (sec[o[0]]["caminos"][o[1]]["p"] as PackedVector2Array).size() - 1) if sec.has(o[0]) else 1
	return float(acum[o[0]]) + float(o[2]) / n * float(largo[o[0]])


var _tb := 0
func proyecta(c: CocheSim) -> Vector3:
	_tb += 1
	if _tb % 90 == 0:
		_cam_ant.erase(c.id)
	var o := cerca(c.pos, c.id)
	return Vector3(avance_de(o), o[3], o[2])


func empieza(c_) -> void:
	carrera = c_
	_agranda(8)


func _agranda(n: int) -> void:
	for a in [_sig, _multa, _lejos_t, _firme, _av_ant, _av_t, _cae_t, _soplo]:
		a.resize(n)


# ------------------------------------------------------------------ los coches de aquí

func paso(dt: float) -> void:
	t += dt
	for c: CocheSim in carrera.activos:
		if not c.arana:
			_paredes(c)
		_piedras(c)
		_casas(c)
		_ayuda(c, dt)
		_viento_losa(c, dt)


const GASTO := 0.115

func _ayuda(c: CocheSim, dt: float) -> void:
	var su := altura(c.pos.x, c.pos.z)
	if not c.en_suelo and c.pos.y - su > 9.0:
		c.vel.y -= minf(14.0, (c.pos.y - su - 9.0) * 1.1) * dt
	if c.en_suelo and c.gas > 0.3 and c.motor_on and c.volcado_t <= 0.0 and c.vf > -1.5:
		if c.base.z.y > 0.02 and c.vf < 22.0:
			c.vel += c.base.z * (9.8 * 0.85 * minf(c.base.z.y, 0.40)) * c.gas * smoothstep(22.0, 11.0, c.vf) * dt
		if c.vf < 9.0:
			c.vel += c.base.z * 3.2 * c.gas * clampf((9.0 - c.vf) * 0.3, 0.0, 1.0) * dt
	if str(_de(c.pos.z).get("clave", "")) == "volcan" and c.en_suelo and _firme_de(c.pos.x, c.pos.z).x > 0.92 and c.pos.y - su < 1.0:
		c.vel.x *= exp(-1.1 * dt)
		c.vel.z *= exp(-1.1 * dt)
		if c.fuego_t <= 0.0:
			c.fuego_t = 3.0
			c.danar(0.5)


func _viento_losa(c: CocheSim, dt: float) -> void:
	var d := _de(c.pos.z)
	if str(d.get("clave", "")) == "muralla" and c.en_suelo and _dentro_losa(c.pos) > 0.5 and absf(c.vf) > 3.0:
		c.vel.x += sin(t * 0.9 + 1.3 * sin(t * 0.37)) * 2.6 * dt * clampf(1300.0 / maxf(300.0, float(c.st["masa_kg"])), 0.5, 1.6)


func _rebota(c: CocheSim, n: Vector3, mete: float, donde: Vector3) -> void:
	c.pos.x += n.x * mete
	c.pos.z += n.z * mete
	var vn := c.vel.x * n.x + c.vel.z * n.z
	if vn >= 0.0:
		return
	var f := -vn
	var roza := 1.0 - minf(0.14, 0.004 + f * 0.006)
	c.vel.x = (c.vel.x - n.x * vn * 1.18) * roza
	c.vel.z = (c.vel.z - n.z * vn * 1.18) * roza
	c.vel.y = minf(c.vel.y, 3.0)
	if f > 3.0:
		var tg := Vector3(-n.z, 0, n.x)
		if tg.x * sin(c.yaw) + tg.z * cos(c.yaw) < 0.0:
			tg = -tg
		c.yaw = lerp_angle(c.yaw, atan2(tg.x + n.x * 0.22, tg.z + n.z * 0.22), minf(0.3, 0.02 + f * 0.008))
	if f > 6.0:
		c.danar((f - 6.0) * 0.03, -n, 0.2)
		c.golpe = maxf(c.golpe, clampf(f / 22.0, 0.2, 1.0))
		c.golpe_dir = -n
	if f > 3.0 and carrera._t_chispa <= 0.0:
		carrera._t_chispa = 0.08
		carrera._echar_chispas(donde)
		if f > 7.0:
			carrera._saltar_trozos(donde, n * 4.0 + Vector3(0, 4.0, 0), 5, Color(0.6, 0.5, 0.4))


func _estorba(p: Vector3, r: float) -> Vector3:
	var o := Vector3(INF, 0, 0)
	var d := _de(p.z)
	if d.is_empty():
		return o
	var z := p.z - (int(d["k"]) - base) * LZ
	var l = d["dur"].get(Vector2i(floori(p.x / 8.0), floori(z / 8.0)))
	if l == null:
		return o
	for i in range(0, l.size(), 4):
		var dx: float = p.x - l[i]
		var dz: float = z - l[i + 1]
		var m: float = l[i + 2] + r
		var e2 := dx * dx + dz * dz
		if e2 < m * m and p.y < l[i + 3]:
			var e := sqrt(e2)
			if e - m < o.x:
				o = Vector3(e - m, dx / maxf(e, 0.01), dz / maxf(e, 0.01))
	return o


# ------------------------------------------------------------------ edificios

## El sitio donde está p (con margen) o {}
func sitio(p: Vector3, margen := 6.0) -> Dictionary:
	var d := _de(p.z)
	for q: Dictionary in ([d] if not d.is_empty() else []) + ([sec[int(d["k"]) - 1]] if not d.is_empty() and sec.has(int(d["k"]) - 1) and fposmod(p.z, LZ) < 60.0 else []) + ([sec[int(d["k"]) + 1]] if not d.is_empty() and sec.has(int(d["k"]) + 1) and fposmod(p.z, LZ) > LZ - 60.0 else []):
		var dz := (int(q["k"]) - base) * LZ
		for si: Dictionary in q["sitios"]:
			var w := Vector2(p.x - si["p"].x, p.z - dz - si["p"].z)
			if w.length_squared() < pow(float(si["R"]) + margen, 2.0):
				return si
	return {}


## De coordenadas del mundo a las del edificio y al revés
func a_sitio(si: Dictionary, p: Vector3) -> Vector3:
	return (si["bi"] as Basis) * (p - (si["p"] as Vector3) - Vector3(0, 0, (int(si["k"]) - base) * LZ))


func de_sitio(si: Dictionary, p: Vector3) -> Vector3:
	return (si["b"] as Basis) * p + (si["p"] as Vector3) + Vector3(0, 0, (int(si["k"]) - base) * LZ)


## Lo que pisa alguien en p: el suelo o lo que haya de los edificios por debajo de los pies (más un escalón)
func piso(p: Vector3, escalon := 0.42) -> float:
	var h := altura(p.x, p.z)
	var si := sitio(p, 0.0)
	if si.is_empty():
		return h
	var q := a_sitio(si, p)
	var c: PackedFloat32Array = si["mo"]["cajas"]
	var sy: float = si["p"].y
	for i: int in si["rej"].get(Vector2i(floori(q.x / 3.0), floori(q.z / 3.0)), PackedInt32Array()):
		h = _pisa(c, i, q, sy, p.y + escalon, h)
	for c2: PackedFloat32Array in _cerca_din(si, q):
		for i in range(0, c2.size(), 7):
			h = _pisa(c2, i, q, sy, p.y + escalon, h)
	return h


static func _pisa(c: PackedFloat32Array, i: int, q: Vector3, sy: float, mx: float, h: float) -> float:
	var top := c[i + 1] + c[i + 4] + sy
	if top <= h or top > mx:
		return h
	var a := c[i + 6]
	var co := cos(a)
	var se := sin(a)
	var dx := q.x - c[i]
	var dz := q.z - c[i + 2]
	return top if absf(dx * co - dz * se) < c[i + 3] + 0.12 and absf(dx * se + dz * co) < c[i + 5] + 0.12 else h


## Lo que se puede apartar y está por aquí (si["din"]: número → cajas; si["din_c"]: casilla de 12 m → números)
static func _cerca_din(si: Dictionary, q: Vector3) -> Array:
	if not si.has("din_c"):
		return []
	var o: Array = []
	for n: int in si["din_c"].get(Vector2i(floori(q.x / 12.0), floori(q.z / 12.0)), []):
		o.append(si["din"][n])
	return o


## Lo lejos que llega una línea recta antes de dar en un muro o en el suelo (o max_ si no da en nada)
func rayo(o: Vector3, d: Vector3, max_: float) -> float:
	var me := max_
	for k: int in sec:
		var dz := (k - base) * LZ
		for si: Dictionary in sec[k]["sitios"]:
			var c: Vector3 = (si["p"] as Vector3) + Vector3(0, 0, dz)
			var w := Vector2(c.x - o.x, c.z - o.z)
			var R := float(si["R"]) + 4.0
			if w.length() > max_ + R:
				continue
			var e := Vector2(d.x, d.z)
			var tt := clampf(w.dot(e) / maxf(0.0001, e.length_squared()), 0.0, max_)
			if (e * tt - w).length() > R:
				continue
			var a := a_sitio(si, o)
			var b: Vector3 = (si["bi"] as Basis) * d
			var q: PackedFloat32Array = si["mo"]["cajas"]
			for i: int in _en_linea(si, a, b, me) if q.size() > 7000 else range(0, q.size(), 7):
				me = minf(me, _da_en(q, i, a, b, me))
			for c2: PackedFloat32Array in si.get("din", {}).values():          # y lo que se ha movido
				for i in range(0, c2.size(), 7):
					me = minf(me, _da_en(c2, i, a, b, me))
	var s := 0.0          # y el suelo
	while s < me:
		var n := minf(me, s + 1.5 + s * 0.03)
		var p := o + d * n
		if altura(p.x, p.z) > p.y:
			for _i in 6:
				var m := (s + n) * 0.5
				p = o + d * m
				if altura(p.x, p.z) > p.y:
					n = m
				else:
					s = m
			return n
		s = n
	return me


static func _da_en(q: PackedFloat32Array, i: int, a: Vector3, b: Vector3, me: float) -> float:
	var ex := q[i] - a.x
	var ez := q[i + 2] - a.z
	var pr := q[i + 3] + q[i + 5]
	var di := ex * b.x + ez * b.z          # lo que queda a un lado se descarta pronto
	if di < -pr or di > me + pr or absf(ex * b.z - ez * b.x) > pr + 0.01:
		return me
	var co := cos(q[i + 6])
	var se := sin(q[i + 6])
	var lo := Vector3(-ex * co + ez * se, a.y - q[i + 1], -ex * se - ez * co)
	var ld := Vector3(b.x * co - b.z * se, b.y, b.x * se + b.z * co)
	var t0 := 0.0
	var t1 := me
	for j in 3:
		var h := q[i + 3 + j]
		if absf(ld[j]) < 0.00001:
			if absf(lo[j]) > h:
				return me
			continue
		var u := (-h - lo[j]) / ld[j]
		var v := (h - lo[j]) / ld[j]
		t0 = maxf(t0, minf(u, v))
		t1 = minf(t1, maxf(u, v))
		if t0 > t1:
			return me
	return minf(me, t0)


## Las cajas de las casillas que cruza una línea (en la ciudad hay once mil: no se miran todas)
static func _en_linea(si: Dictionary, a: Vector3, b: Vector3, me: float) -> Array:
	var rej: Dictionary = si["rej"]
	var o := {}
	var l := Vector2(b.x, b.z).length() * me
	var n := int(l / 1.4) + 1
	var ant := Vector2i(1 << 20, 0)
	for i in n + 1:
		var s := me * i / n
		var c := Vector2i(floori((a.x + b.x * s) / 3.0), floori((a.z + b.z * s) / 3.0))
		if c == ant:
			continue
		ant = c
		for j: int in rej.get(c, PackedInt32Array()):
			o[j] = true
	return o.keys()


## Empuja fuera de los muros un círculo de radio r que va de y0 a y1. Devuelve la posición corregida (en el mundo)
func aparta(p: Vector3, r: float, y0: float, y1: float) -> Vector3:
	var si := sitio(p, 2.0)
	if si.is_empty():
		return p
	var q := a_sitio(si, p)
	var sy: float = si["p"].y
	var c: PackedFloat32Array = si["mo"]["cajas"]
	for i: int in si["rej"].get(Vector2i(floori(q.x / 3.0), floori(q.z / 3.0)), PackedInt32Array()):
		q = _saca(c, i, q, sy, r, y0, y1)
	for c2: PackedFloat32Array in _cerca_din(si, q):
		for i in range(0, c2.size(), 7):
			q = _saca(c2, i, q, sy, r, y0, y1)
	var o := de_sitio(si, q)
	return Vector3(o.x, p.y, o.z)


static func _saca(c: PackedFloat32Array, i: int, q: Vector3, sy: float, r: float, y0: float, y1: float) -> Vector3:
	if c[i + 1] + c[i + 4] + sy >= y0 and c[i + 1] - c[i + 4] + sy <= y1:
		var a := c[i + 6]
		var co := cos(a)
		var se := sin(a)
		var dx := q.x - c[i]
		var dz := q.z - c[i + 2]
		var lx := dx * co - dz * se
		var lz := dx * se + dz * co
		var ox := c[i + 3] + r - absf(lx)
		var oz := c[i + 5] + r - absf(lz)
		if ox <= 0.0 or oz <= 0.0:
			return q
		var ex := absf(lx) - c[i + 3]
		var ez := absf(lz) - c[i + 5]
		if ex > 0.0 and ez > 0.0:          # en la esquina se resbala
			var m := sqrt(ex * ex + ez * ez)
			if m >= r:
				return q
			var k := (r - m) / maxf(m, 0.001)
			lx += signf(lx) * ex * k
			lz += signf(lz) * ez * k
		elif ox < oz:
			lx += signf(lx) * ox
		else:
			lz += signf(lz) * oz
		q.x = c[i] + lx * co + lz * se
		q.z = c[i + 2] - lx * se + lz * co
	return q


func _casas(c: CocheSim) -> void:
	if sitio(c.pos, 6.0).is_empty():
		return
	for q in 3:
		var k: float = [1.0, -1.0, 0.0][q] * c.semi
		var p := c.pos + c.base.z * k
		var o := aparta(p, c.radio_c * 0.92, c.pos.y + 0.45, c.pos.y + 1.5)
		var w := Vector3(o.x - p.x, 0, o.z - p.z)
		var m := w.length()
		if m > 0.002:
			_rebota(c, w / m, minf(m, 0.6), p + Vector3(0, 0.7, 0))


# ------------------------------------------------------------------ materiales

const PIEL_N := 4
func _suelo_de(d: Dictionary) -> ShaderMaterial:
	var k: int = d["k"]
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = COMUN % "cull_back" + ("" if _baja else "#define BUENO\n") + _codigo_suelo()
	if _baja or Datos.compatible:
		sh.code = sh.code.replace("filter_linear_mipmap_anisotropic", "filter_linear_mipmap")
	m.shader = Datos.cache_shader(sh)
	m.set_shader_parameter("ruido", _tex("res://texturas/i_ruido.png"))
	m.set_shader_parameter("ta", _tex("res://texturas/dk_arena.png"))
	m.set_shader_parameter("tr", _tex("res://texturas/dk_roca.png"))
	for q in 3:          # la de aquí, la de antes y la de después
		var pi: Array = PIEL[Terreno.Dakar.ETAPAS[ORDEN[clampi(k + [0, -1, 1][q], 0, N - 1)]][0]]
		var s_: String = ["", "0", "1"][q]
		m.set_shader_parameter("tb" + s_, _tex("res://texturas/dk_%s.png" % pi[1]))
		var e: Vector4 = pi[2]
		# las texturas caen igual al mudar el origen: su paso cabe un número entero de veces en un sector
		var a: float = pi[5]
		var nx := roundf(LZ * sin(a) / e.x / 5.0) * 5.0
		var nz := roundf(LZ * cos(a) / e.x / 5.0) * 5.0
		m.set_shader_parameter("esc" + s_, Vector4(LZ / sqrt(nx * nx + nz * nz), LZ / (roundf(LZ / e.y / 4.0) * 4.0), e.z, e.w))
		m.set_shader_parameter("gira" + s_, Vector2(nz, nx).normalized())
		m.set_shader_parameter("parte" + s_, pi[3])
		m.set_shader_parameter("moja" + s_, pi[4])
	m.set_shader_parameter("pista", PIEL[d["clave"]][6])
	m.set_shader_parameter("centella", 0.0 if _baja else PIEL[d["clave"]][7])
	m.set_shader_parameter("lava", 1.0 if d["clave"] == "volcan" else 0.0)
	var cl: Array = d["s"].get("calor", [])
	if not cl.is_empty():
		m.set_shader_parameter("calor", Vector3(1.0, cl[0][0], cl[0][1]))
	m.set_shader_parameter("playa", MAR_Y + 0.2 if d["clave"] == "bajada" else -999.0)
	if d["clave"] == "volcan":
		var ce: Array = d["s"]["centro"]
		m.set_meta("crater", Vector4(ce[0], ce[1], ce[2], float(ce[3]) - 46.0))
	m.set_meta("k", k)
	_todos.append(m)
	_luz_k = -1.0
	return m


const ORDEN := [4, 8, 6, 1, 7, 3, 11, 0, 2, 10, 9, 12, 5]          # qué etapa de DAKAR PURO es cada sector

## El suelo de la carrera, con dos cambios: las texturas casan de un sector a otro y en cada frontera se funden las de los dos
static var _cod := ""
static func _codigo_suelo() -> String:
	if _cod != "":
		return _cod
	var c: String = SUELO
	var i := c.find("	float ar = smoothstep(parte.x")
	var j := c.find("	float roca = max(tin.a")
	c = c.substr(0, i) + "
	vec4 pz = piel(p, tb, esc, parte, gira, moja, m1, m2, n);
	float zs = mun.z - borde.x;
	float wv = 0.5 * smoothstep(46.0, 0.0, min(zs, 4096.0 - zs) + (m2 - 0.5) * 34.0);
	if (wv > 0.004) {
		vec4 pv = zs < 2048.0 ? piel(p, tb0, esc0, parte0, gira0, moja0, m1, m2, n) : piel(p, tb1, esc1, parte1, gira1, moja1, m1, m2, n);
		pz = mix(pz, pv, wv);
	}
	vec2 re = pz.xy;
	vec3 r = vec3(pz.z);
	float mo = max(pz.w, smoothstep(playa + 1.1, playa + 0.1, mun.y + (m2 - 0.5) * 0.5));
" + c.substr(j)
	c = c.replace("	vec2 g = vec2(p.x * gira.x + p.y * gira.y, -p.x * gira.y + p.y * gira.x);\n", "")
	c = c.replace("p * 0.0113", "p * 0.01123046875").replace("p * 0.047 ", "p * 0.046875 ").replace(") / 9.0)", ") / 9.0021978)").replace(") / 47.0)", ") / 47.0804598)")
	c = c.replace("if (lava > 0.0) {", "if (lava > 0.0 && zs > 260.0 && zs < 3836.0) {")
	c = c.replace("varying vec3 nor;", "uniform sampler2D tb0 : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tb1 : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 esc0 = vec4(9.0, 6.0, 0.9, 0.9);
uniform vec4 esc1 = vec4(9.0, 6.0, 0.9, 0.9);
uniform vec2 parte0 = vec2(2.0, 3.0);
uniform vec2 parte1 = vec2(2.0, 3.0);
uniform vec2 moja0 = vec2(2.0, 3.0);
uniform vec2 moja1 = vec2(2.0, 3.0);
uniform vec2 gira0 = vec2(1.0, 0.0);
uniform vec2 gira1 = vec2(1.0, 0.0);
uniform vec2 borde = vec2(0.0);
varying vec3 nor;")
	c = c.replace("void vertex() {", "vec4 piel(vec2 p, sampler2D tt, vec4 es, vec2 pa, vec2 gi, vec2 mj, float m1, float m2, vec3 n) {
	vec2 g = vec2(p.x * gi.x + p.y * gi.y, -p.x * gi.y + p.y * gi.x);
	float ar = smoothstep(pa.x, pa.y, dat.w + (m2 - 0.5) * 0.16);
	vec2 re = vec2(0.0);
	float r = 0.5;
	if (ar < 0.99) {
		vec3 b = texture(tt, p / es.y).rgb;
#ifdef BUENO
		vec3 b2 = texture(tt, vec2(p.y, -p.x) / (es.y * 4.0) + 0.31).rgb;
		re = (b.xy - 0.5) * 2.0 + vec2(-b2.y + 0.5, b2.x - 0.5) * 1.1;
		r = b.b + (b2.b - 0.5) * 0.7;
#else
		re = (b.xy - 0.5) * 2.0;
		r = b.b;
#endif
		re *= es.w;
	}
	if (ar > 0.01) {
		vec3 a = texture(ta, g / es.x).rgb;
		vec2 ra = (a.xy - 0.5) * 2.0;
#ifdef BUENO
		vec3 a2 = texture(ta, g / (es.x * 5.0) + 0.2).rgb;
		ra = ra * (0.35 + 1.1 * smoothstep(0.35, 0.65, m2)) + (a2.xy - 0.5) * 1.0;
		a.b += (a2.b - 0.5) * 0.5;
#endif
		ra = vec2(ra.x * gi.x - ra.y * gi.y, ra.x * gi.y + ra.y * gi.x) * es.z * smoothstep(0.80, 0.93, n.y) * (0.45 + 0.9 * m1);
		re = mix(re, ra, ar);
		r = mix(r, a.b, ar);
	}
	return vec4(re, r, smoothstep(mj.x, mj.y, dat.w + (m2 - 0.5) * 0.12));
}
void vertex() {")
	i = c.rfind("	ALBEDO = sale(o * bru.a + bru.rgb);")
	c = c.substr(0, i) + "	if (calor.x > 0.0) {
		float zc = mun.z - borde.x;
		float ca = smoothstep(calor.y - 140.0, calor.y + 140.0, zc) * (1.0 - smoothstep(calor.z - 140.0, calor.z + 140.0, zc));
		float on = texture(ruido, vec2(mun.x * 0.006 + reloj * 0.05, mun.z * 0.0045 - reloj * 0.03)).r + 0.4 * texture(ruido, mun.xz * 0.021 + vec2(reloj * 0.11, 0.0)).r;
		float es = smoothstep(0.045, 0.012, -v.y) * smoothstep(55.0, 130.0, d) * smoothstep(900.0, 300.0, d) * smoothstep(0.62, 0.86, on) * smoothstep(0.90, 0.985, n.y);          // el espejismo
		o = mix(o, aire(normalize(vec3(v.x, 0.10 + 0.10 * on, v.z))), es * ca * 0.62);
	}
" + c.substr(i)
	c = c.replace("uniform vec2 borde = vec2(0.0);", "uniform vec2 borde = vec2(0.0);\nuniform vec3 calor = vec3(0.0);")
	_cod = c
	return c


## Los de siempre (cosas, sábanas, humos), que ya no dependen de una etapa
func _mat(nom: String) -> ShaderMaterial:
	if _mats.has(nom):
		return _mats[nom]
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	var cod: String = {"cosa": COSA.replace("u / 7.0", "u / 7.0017094"), "una": COSA, "halo": HALO, "humo": HUMO}[nom]
	sh.code = COMUN % {"halo": "cull_disabled, blend_add, depth_draw_never", "humo": "cull_disabled, depth_draw_never"}.get(nom, "cull_back") + ("#define UNA\n" if nom == "una" else "") + ("" if _baja else "#define BUENO\n") + cod
	m.shader = Datos.cache_shader(sh)
	m.set_shader_parameter("ruido", _tex("res://texturas/i_ruido.png"))
	m.set_shader_parameter("tr", _tex("res://texturas/dk_roca.png"))
	m.set_shader_parameter("viento", 1.0)
	_mats[nom] = m
	_todos.append(m)
	_luz_k = -1.0
	return m


func _sab(cl: String) -> ShaderMaterial:
	if _mats.has(cl):
		return _mats[cl]
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = COMUN % ("cull_disabled, depth_draw_always" if cl != "nubes" else "cull_disabled, depth_draw_never") + (SABANA if cl == "nubes" else SABANA.replace("	ALPHA = al;\n", ""))
	m.shader = Datos.cache_shader(sh)
	m.set_shader_parameter("ruido", _tex("res://texturas/i_ruido.png"))
	m.set_shader_parameter("ta", _tex("res://texturas/dk_%s.png" % ("lava" if cl == "volcan" else "arena")))
	m.set_shader_parameter("que", {"bajada": 0, "nubes": 1, "volcan": 2}[cl])
	_mats[cl] = m
	_todos.append(m)
	_luz_k = -1.0
	return m


func _tel() -> ShaderMaterial:
	if not _mats.has("telon"):
		var m := ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = COMUN % "cull_disabled, depth_draw_never" + TELON
		m.shader = Datos.cache_shader(sh)
		m.set_shader_parameter("ruido", _tex("res://texturas/i_ruido.png"))
		_mats["telon"] = m
		_todos.append(m)
		_luz_k = -1.0
	return _mats["telon"]


# ------------------------------------------------------------------ montar y luz

func montar(baja: bool) -> void:
	_baja = baja or Datos.graficos_bajos
	_prepara_red()
	_mallas = ((load("res://modelos/dk_obra.res") as Resource).get_meta("mallas") as Dictionary).duplicate()
	for nom: String in ["tufo", "mata"]:
		_mallas[nom] = _menos_hojas(_mallas[nom])
	await Datos.respira("piezas")
	_m_casa = Mo.material("casa", _baja)
	_m_vid = Mo.material("cristal", _baja)
	_m_suelto = Mo.material("suelto", _baja)
	_m_suelto_v = Mo.material("suelto_cristal", _baja)
	_todos.append_array([_m_casa, _m_vid, _m_suelto, _m_suelto_v])
	await Datos.respira("texturas")


## La luz y los kilómetros de todos los sectores (van en un archivo pequeño aparte, para no abrirlos todos)
func lee_plan() -> void:
	var r := load("res://modelos/hi_plan.res") as Resource
	luces.clear()
	largo.clear()
	acum = [0.0]
	_pl = r.get_meta("plan")
	for q: Dictionary in _pl:
		luces.append(_luz_de(str(q["clave"]), q["luz"]))
		largo.append(float(q["largo"]))
		acum.append(float(acum[-1]) + float(q["largo"]))


func plan() -> Array:
	return (load("res://modelos/hi_plan.res") as Resource).get_meta("plan")


func ambiente(cl: Clima, en: Environment, so: DirectionalLight3D, sky: Sky) -> void:
	_cl = cl
	_env = en
	_sol_n = so
	so.shadow_enabled = false
	en.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	en.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	en.tonemap_exposure = 1.0
	en.adjustment_enabled = false
	en.fog_enabled = not Datos.compatible
	en.fog_sky_affect = 0.0
	if Datos.compatible:
		en.background_mode = Environment.BG_COLOR
	else:
		var m := ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = CIELO
		m.shader = Datos.cache_shader(sh)
		m.set_shader_parameter("ruido", _tex("res://texturas/i_ruido.png"))
		sky.sky_material = m
		sky.process_mode = Sky.PROCESS_MODE_QUALITY
		sky.radiance_size = Sky.RADIANCE_SIZE_32
		cl.cielo = m
	cl.fuerza_base = 0.0
	cl.amplitud_racha = 1.0
	_pon_luz(0.0)


## Mezcla la luz de dos sectores según por dónde va el ojo (z desde el principio del mundo, en sectores)
var _luz_ca := 0.0

func _pon_luz(z: float) -> void:
	var k := clampi(floori(z), 0, N - 1)
	var f := (z - k) * LZ
	var o := k
	var w := 0.0
	if f < 420.0 and k > 0:
		o = k - 1
		w = 0.5 - 0.5 * smoothstep(0.0, 420.0, f)
	elif f > LZ - 420.0 and k < N - 1:
		o = k + 1
		w = 0.5 * smoothstep(LZ - 420.0, LZ, f)
	var c := k + w * (o - k)
	var ca := float(Ag.calor(self, ojo_en())[0])
	if absf(c - _luz_k) < 0.0008 and absf(ca - _luz_ca) < 0.012:
		return
	_luz_k = c
	_luz_ca = ca
	var a: Dictionary = luces[k]
	var b: Dictionary = luces[o]
	L = {}
	for q: String in a:
		L[q] = a[q] * (1.0 - w) + b[q] * w
	L["sol"] = (L["sol"] as Vector3).normalized()
	if ca > 0.001:
		var hl: Vector3 = L["hor"]
		L["hor"] = hl.lerp(Vector3(1.12, 0.66, 0.36) * (hl.x + hl.y + hl.z) * 0.36, 0.55 * ca)
		L["luz"] = (L["luz"] as Vector3) * Vector3(1.0, 1.0 - 0.07 * ca, 1.0 - 0.18 * ca)
		L["niebla"] = float(L["niebla"]) * (1.0 + 0.7 * ca)
	var lu: Vector3 = L["luz"]
	var ce: Vector3 = L["cielo"]
	var ho: Vector3 = L["hor"]
	dia = clampf((lu.length() * 0.5 + ce.length()) * 0.85, 0.0, 1.0)
	for m: ShaderMaterial in _todos:
		for q in ["sol", "luz", "cielo", "rebote", "hor", "cen", "glow"]:
			m.set_shader_parameter(q, L[q])
		var ba: Vector3 = L["baja"]
		m.set_shader_parameter("nieb", Vector4(L["niebla"], ba.x, ba.y, ba.z))
		if m.has_meta("k"):
			var dz := (int(m.get_meta("k")) - base) * LZ
			m.set_shader_parameter("borde", Vector2(dz, 0))
			if m.has_meta("crater"):
				var cr: Vector4 = m.get_meta("crater")
				m.set_shader_parameter("crater", Vector4(cr.x, cr.y + dz, cr.z, cr.w))
	for m: ShaderMaterial in [_m_casa, _m_vid, _m_suelto, _m_suelto_v]:
		m.set_shader_parameter("bombilla", L["bombilla"])
	if _sol_n == null:
		return
	var sl: Vector3 = L["sol"]
	_sol_n.look_at_from_position(Vector3.ZERO, -sl, Vector3.UP)
	var ma := maxf(0.05, maxf(lu.x, maxf(lu.y, lu.z)))
	_cl._energia_sol = ma * 0.62
	_sol_n.light_color = Color(lu.x / ma, lu.y / ma, lu.z / ma).linear_to_srgb()
	_sol_n.light_energy = ma * 0.62
	var am := ce * 0.8 + ho * 0.2
	var mm := maxf(0.02, maxf(am.x, maxf(am.y, am.z)))
	_env.ambient_light_color = Color(am.x / mm, am.y / mm, am.z / mm).linear_to_srgb()
	_env.ambient_light_energy = clampf(mm * 1.5, 0.10, 1.0)
	_cl._amb_base = [Environment.AMBIENT_SOURCE_COLOR, _env.ambient_light_color, _env.ambient_light_energy]
	if Datos.compatible:
		_env.background_color = Color(ho.x, ho.y, ho.z).linear_to_srgb()
	elif _cl.cielo is ShaderMaterial:
		for q in ["sol", "luz", "hor", "cen", "glow", "nubes", "noche", "disco"]:
			_cl.cielo.set_shader_parameter(q, L[q])
	_cl.fuerza_sombra = L["sombra"]
	_cl.color_sombra = Color(ce.x * 0.16, ce.y * 0.15, ce.z * 0.20)
	_cl.fuerza_faros = float(L["faros"]) * 0.42
	var po: Array = sec[k]["s"]["polvo"] if sec.has(k) else [0.7, 0.55, 0.4]
	Efectos.color_polvo = Color(po[0], po[1], po[2]).lerp(Color(0.95, 0.85, 0.68), 0.35) * Color(dia, dia, dia)


func col(q: String) -> Color:
	var v: Vector3 = L.get(q, Vector3.ONE)
	return Color(v.x, v.y, v.z)


# ------------------------------------------------------------------ cada fotograma

func ojo_en() -> Vector3:
	return quien.call() if quien.is_valid() else Vector3.ZERO


## Monta lo que falte de los sectores, sin pasarse de esos microsegundos
func monta_mas(us: int) -> void:
	var t0 := Time.get_ticks_usec()
	while not _paso_cola.is_empty() and Time.get_ticks_usec() - t0 < us:
		((_paso_cola.pop_front() as Array)[1] as Callable).call()


func _process(dt: float) -> void:
	if luces.is_empty() or _m_casa == null:
		return
	var ti := fmod(Time.get_ticks_msec() * 0.001, 3600.0)
	var ojo := ojo_en()
	var z := ojo.z / LZ + base
	_pon_luz(z)
	_mueve_partes(ti)
	monta_mas(2600)
	var d := _de(ojo.z)
	var cl: String = d.get("clave", "")
	var f := fposmod(ojo.z, LZ)
	# lo que tapa la vista
	var ex := 0.0
	var ex_c := col("hor")
	var bo := smoothstep(0.0, 400.0, f) * smoothstep(LZ, LZ - 400.0, f)
	if cl == "nubes":
		ex = 0.040 * smoothstep(0.50, 0.85, 0.5 + 0.5 * sin(f / 88.0 + 1.0)) * bo
		ex += 0.10 * smoothstep(NUBE_Y + 22.0, NUBE_Y + 6.0, ojo.y)
		ex_c = Color(0.80, 0.80, 0.82)
	elif cl == "bajada":
		ex = 0.010 * smoothstep(0.5, 0.85, 0.5 + 0.5 * sin(f / 210.0)) * smoothstep(2600.0, 3000.0, f) * bo
		ex_c = Color(0.70, 0.70, 0.70)
	_extra = lerpf(_extra, ex, 1.0 - exp(-1.6 * dt))
	_losa = Vector4(0, 1, 1.0e6, 1.0e6)
	for q: int in sec:
		if sec[q]["clave"] == "muralla":
			var dz := (q - base) * LZ
			_losa = Vector4(0, 1, TORMENTA[0] + dz, TORMENTA[1] + dz)
	var den := _dentro_losa(ojo)
	if _cl != null:          # entre nubes o polvo no hay sol que dé sombra
		_cl.fuerza_sombra = float(L["sombra"]) * (0.06 + 0.94 * exp(-_extra * 60.0)) * (1.0 - 0.8 * den)
	if _cl != null and not Datos.compatible:
		_cl._densidad_base = float(L["niebla"]) * 0.9 + _extra + den * 0.016
		_cl.color_niebla = col("hor").lerp(ex_c, clampf(_extra * 60.0, 0.0, 1.0)).lerp(Color(0.45, 0.27, 0.13), den).linear_to_srgb()
		if _cl.cielo is ShaderMaterial:
			_cl.cielo.set_shader_parameter("vela", maxf(1.0 - exp(-_extra * 75.0), den))
			var vc := ex_c.lerp(Color(0.45, 0.27, 0.13), den)
			_cl.cielo.set_shader_parameter("vela_c", Vector3(vc.r, vc.g, vc.b))
	# faros, linternas y hogueras
	var p := PackedVector4Array()
	var dd := PackedVector4Array()
	var fu := maxf(float(L["faros"]), 0.4 * den)
	if carrera != null:
		for c: CocheSim in carrera.coches:
			if p.size() < 3 and fu > 0.01 and c.luces_on and c.pos.distance_squared_to(ojo) < 90000.0:
				var a := c.base.z.normalized()
				var o := c.pos + Vector3(0, 0.75, 0) + a * c.semi
				p.append(Vector4(o.x, o.y, o.z, fu * 2.6 * clampf(0.75 + float(c.st.get("luz", 1.0)) * 0.25, 0.7, 1.6)))
				dd.append(Vector4(a.x, a.y - 0.05, a.z, 0.0))
	for q: Array in linterna:
		if p.size() < 4:
			p.append(Vector4(q[0].x, q[0].y, q[0].z, q[2]))
			dd.append(Vector4(q[1].x, q[1].y, q[1].z, 0.0))
	var nf := p.size()
	while p.size() < 4:
		p.append(Vector4.ZERO)
		dd.append(Vector4.ZERO)
	var fp := PackedVector4Array()
	var fc := PackedVector4Array()
	var l: Array = []
	for q: int in sec:
		var dz := (q - base) * LZ
		for g: Array in sec[q]["fuegos"]:
			var e := Vector2(float(g[0]) - ojo.x, float(g[2]) + dz - ojo.z).length_squared()
			if e < 220.0 * 220.0:
				l.append([e, g, dz])
	l.sort_custom(func(a, b): return a[0] < b[0])
	for q: Array in l.slice(0, 4 if _baja else 6):
		var r: Array = q[1]
		var par := 0.85 + 0.15 * sin(ti * 13.0 + float(r[0])) * sin(ti * 7.1)
		fp.append(Vector4(r[0], float(r[1]) + 0.6, float(r[2]) + float(q[2]), par * (1.1 if int(r[3]) == 1 else 2.0) * lerpf(1.0, 0.45, dia)))
		fc.append(Vector4(1.0, 0.24, 0.14, 0) if int(r[3]) == 1 else Vector4(1.0, 0.50, 0.17, 0))
	var nh := fp.size()
	while fp.size() < 6:
		fp.append(Vector4.ZERO)
		fc.append(Vector4.ZERO)
	var c3 := Vector3(ex_c.r, ex_c.g, ex_c.b)
	for m: ShaderMaterial in _todos:
		m.set_shader_parameter("reloj", ti)
		m.set_shader_parameter("extra", _extra)
		m.set_shader_parameter("extra_c", c3)
		m.set_shader_parameter("losa", _losa)
		m.set_shader_parameter("faros", nf)
		m.set_shader_parameter("faro_p", p)
		m.set_shader_parameter("faro_d", dd)
		m.set_shader_parameter("fuegos", nh)
		m.set_shader_parameter("fuego_p", fp)
		m.set_shader_parameter("fuego_c", fc)
	for q: int in sec:
		var e: Dictionary = sec[q]
		if e.has("sab"):
			var mi: MeshInstance3D = e["sab"]
			mi.position.x = ojo.x
			if q == N - 1:
				mi.position.z = ojo.z - (q - base) * LZ
				mi.visible = absf(z - q) < 1.6
			else:          # el mar de nubes no sale de su puerto
				mi.position.z = clampf(ojo.z - (q - base) * LZ, 0.0, LZ)
				mi.visible = z > q - 0.02 and z < q + 1.02
		if e.has("telon"):
			for i in 2:
				var n: MeshInstance3D = e["telon"][i]
				n.position = Vector3(ojo.x, 0, TORMENTA[i])
				n.rotation.y = 0.0 if i == 0 else PI
				n.visible = absf(ojo.z - (q - base) * LZ - float(TORMENTA[i])) < 4200.0
	_tiempo(cl, f, bo, den, ojo, dt)


func _dentro_losa(p: Vector3) -> float:
	var a := p.z
	return smoothstep(_losa.z - 10.0, _losa.z + 60.0, a) * smoothstep(_losa.w + 10.0, _losa.w - 60.0, a)


## Lluvia, arena y truenos según el sitio
func _tiempo(cl: String, _f: float, bo: float, den: float, ojo: Vector3, dt: float) -> void:
	var quiere := {"lluvia": bo if cl == "rayos" else 0.0, "arena": maxf(den, 0.35 * bo if cl in ["muralla", "erg", "leones", "bajada"] else 0.0)}
	for q: String in quiere:
		var v: float = quiere[q]
		if v > 0.05 and not _part.has(q):
			_part[q] = Efectos.lluvia(260 if _baja else 420) if q == "lluvia" else Efectos.arena_viento(90 if _baja else 170, Color(0.80, 0.58, 0.36, 0.30))
			add_child(_part[q])
		if _part.has(q):
			var n: GPUParticles3D = _part[q]
			n.emitting = v > 0.05
			n.amount_ratio = clampf(v, 0.05, 1.0)
			n.global_position = ojo
	if cl == "rayos" and bo > 0.5:
		_trueno -= dt
		if _trueno <= 0.0:
			_trueno = randf_range(5.0, 13.0)
			var a := randf() * TAU
			var q := ojo + Vector3(cos(a), 0, sin(a)) * randf_range(110.0, 420.0)
			_cl._dibujar_rayo(Vector3(q.x, altura(q.x, q.z), q.z))
			_cl.destello = 1.0
			_cl.trueno_pendiente.append([randf_range(0.3, 1.6), 1.0])
