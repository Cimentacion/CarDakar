extends RefCounted
## El golfista: un señor mayor con polo rosa y visera verde. Aquí está el modelo (él, el palo, la bola y su carrito) y
## cómo se mueve; lo que hace de verdad (apuntar, pegarle, ir a por la bola) está en Golf.gd.

const M := preload("res://scripts/Malla.gd")
const Fig := preload("res://scripts/Figuras.gd")
const E := 1.5                              # va algo agigantado: entre camiones no se le vería
const HOMBRE := Vector3(0.46, 0, 0)         # dónde se planta para darle (la bola queda a su izquierda)
const BOLA := Vector3(-0.40, 0.0, 0.02)
const ASIENTO := Vector3(0.24, 0.70, -0.28)
const RUEDAS := [Vector3(0.52, 0.24, 0.86), Vector3(-0.52, 0.24, 0.86), Vector3(0.52, 0.24, -0.82), Vector3(-0.52, 0.24, -0.82)]
const NEGRO := Color(0.07, 0.07, 0.08)
const CREMA := Color(0.95, 0.93, 0.86)
const VERDE := Color(0.1, 0.42, 0.2)

static var _mat_visera: StandardMaterial3D


static func _e(p: Vector3) -> Vector3:
	return p * E


## La pieza principal es el carrito (se esconde cuando está jugando)
static func cuerpo(s: RefCounted, info: Dictionary) -> void:
	var t := M.new()
	t.simple = s.simple
	_carrito(t)
	s.suma(t, Transform3D(Basis.from_scale(Vector3.ONE * E), Vector3.ZERO))
	info["radio"] = 0.24 * E
	info["techo"] = 1.9 * E
	info["alto_real"] = 1.95 * E
	info["capo"] = 0.9 * E
	info["ruedas"] = RUEDAS.map(_e)
	info["escapes"] = []
	info["ancho_rueda"] = 0.2 * E
	info["largo"] = 2.5 * E
	info["ancho"] = 1.25 * E
	info["ruedas_visibles"] = false
	info["orugas_propias"] = true
	info["bidones"] = Vector3(0, 0.75, -1.1) * E


static func _carrito(s: RefCounted) -> void:
	# chasis y suelo
	M.b(s, Vector3(0, 0.3, 0.05), Vector3(0.82, 0.09, 2.0), Color(0.16, 0.16, 0.17))
	M.b(s, Vector3(0, 0.36, 0.32), Vector3(0.96, 0.04, 0.72), Color(0.24, 0.24, 0.25), 0, 0, 0, false, M.DIAMANTE)
	# morro redondeado del color del coche, con faros y su golpe de crema
	M.redonda(s, Vector3(0, 0.56, 0.96), Vector3(1.02, 0.44, 0.5), 0.17, M.PINTA)
	M.co(s, Vector3(0, 0.82, 0.80), Vector3(0.48, 0, 0), Vector3(0, 0.13, -0.09), Vector3(0, 0.012, 0.018), M.PINTA, M.PANEL)
	M.b(s, Vector3(0, 0.47, 1.215), Vector3(0.6, 0.12, 0.03), NEGRO, 0, 0, 0, false, M.LAMAS)
	M.redonda(s, Vector3(0, 0.36, 1.2), Vector3(1.06, 0.1, 0.1), 0.045, Color(0.2, 0.2, 0.21))
	for l in [-1.0, 1.0]:
		M.t(s, Vector3(l * 0.36, 0.64, 1.16), Vector3(l * 0.36, 0.64, 1.225), 0.085, 0.09, M.C_CROMO, 14, M.CROMO_C, M.CROMO_C)
		M.t(s, Vector3(l * 0.36, 0.64, 1.225), Vector3(l * 0.36, 0.64, 1.235), 0.075, 0.068, M.C_FARO, 14, M.FARO_R, M.FARO_R)
		# guardabarros traseros, tapa de las baterías y pilotos
		M.redonda(s, Vector3(l * 0.45, 0.53, -0.72), Vector3(0.2, 0.3, 0.92), 0.09, M.PINTA)
		M.b(s, Vector3(l * 0.45, 0.52, -1.19), Vector3(0.12, 0.09, 0.03), M.C_ROJO, 0, 0, 0, false, M.PILOTO_H)
		# postes del techo y parabrisas
		M.t(s, Vector3(l * 0.47, 0.86, 0.80), Vector3(l * 0.46, 1.84, 0.46), 0.022, 0.022, NEGRO, 7, M.METAL)
		M.t(s, Vector3(l * 0.47, 0.66, -0.98), Vector3(l * 0.46, 1.84, -0.78), 0.022, 0.022, NEGRO, 7, M.METAL)
		# brazos del asiento y tirador
		M.t(s, Vector3(l * 0.47, 0.74, -0.08), Vector3(l * 0.47, 0.84, -0.12), 0.016, 0.016, M.C_CROMO, 6, M.CROMO_C)
		M.t(s, Vector3(l * 0.47, 0.84, -0.12), Vector3(l * 0.47, 0.84, -0.42), 0.02, 0.02, NEGRO, 6)
	M.b(s, Vector3(0, 1.35, 0.632), Vector3(0.9, 0.03, 0.03), NEGRO)
	# asiento corrido y respaldo, color crema con su ribete
	M.b(s, Vector3(0, 0.5, -0.34), Vector3(0.94, 0.3, 0.6), Color(0.9, 0.88, 0.8), 0, 0, 0, false, M.PLASTICO)
	M.redonda(s, Vector3(0, 0.695, -0.3), Vector3(0.96, 0.13, 0.56), 0.055, CREMA)
	M.redonda(s, Vector3(0, 0.98, -0.62), Vector3(0.94, 0.36, 0.12), 0.05, CREMA)
	M.b(s, Vector3(0, 0.695, -0.3), Vector3(0.972, 0.02, 0.572), VERDE)
	# techo con su canalón, y un farolillo de feria debajo
	M.redonda(s, Vector3(0, 1.88, -0.16), Vector3(1.14, 0.075, 1.72), 0.035, CREMA)
	M.b(s, Vector3(0, 1.845, -0.16), Vector3(1.17, 0.03, 1.75), M.PINTA, 0, 0, 0, true)
	# volante con columna y retrovisor
	M.t(s, Vector3(0.24, 0.6, 0.62), Vector3(0.24, 0.98, 0.33), 0.022, 0.022, NEGRO, 7, M.METAL)
	var ej := Vector3(0, 0.79, -0.61).normalized()
	var ux := Vector3.RIGHT
	var uy := ej.cross(ux).normalized()
	for i in 16:
		var a := TAU * i / 16.0
		var b := TAU * (i + 1) / 16.0
		M.t(s, VOLANTE + (ux * cos(a) + uy * sin(a)) * 0.165, VOLANTE + (ux * cos(b) + uy * sin(b)) * 0.165, 0.016, 0.016, NEGRO, 6)
	for a in [0.0, 2.1, 4.2]:
		M.t(s, VOLANTE, VOLANTE + (ux * cos(a) + uy * sin(a)) * 0.16, 0.012, 0.012, M.C_CROMO, 5, M.CROMO_C)
	# detrás: la bolsa de palos en su soporte
	M.b(s, Vector3(0, 0.46, -1.08), Vector3(0.62, 0.05, 0.26), NEGRO)
	_bolsa(s, Vector3(-0.16, 0.48, -1.06), 0.12)
	s.cuad(Vector3(0.13, 0.36, -1.165), Vector3(-0.13, 0.36, -1.165), Vector3(-0.13, 0.43, -1.165), Vector3(0.13, 0.43, -1.165), Color.WHITE, M.matricula(4), Vector3(0, 0, -1))


const VOLANTE := Vector3(0.24, 1.0, 0.315)


## Bolsa con sus palos; c = la base, atras = lo que se inclina
static func _bolsa(s: RefCounted, c: Vector3, atras: float) -> void:
	var y := Vector3(0, 1.0, -atras).normalized()
	M.t(s, c, c + y * 0.8, 0.125, 0.14, VERDE, 14, M.LONA, M.LONA)
	for u in [0.02, 0.3, 0.74]:
		M.t(s, c + y * (u - 0.02), c + y * (u + 0.03), 0.145, 0.145, Color(0.95, 0.94, 0.9), 14, M.CUERO)
	M.co(s, c + y * 0.36 + Vector3(0, 0, 0.14), Vector3(0.085, 0, 0), y * 0.17, Vector3(0, 0, 0.045), Color(0.13, 0.5, 0.25), M.LONA)
	M.t(s, c + y * 0.72 + Vector3(0.12, 0, 0), c + y * 0.2 + Vector3(0.17, 0, 0), 0.022, 0.022, Color(0.95, 0.94, 0.9), 6, M.CUERO)
	for k in 7:
		var a := k * 2.399
		var p := c + y * 0.78 + Vector3(cos(a), 0, sin(a)) * 0.08
		var q := p + y * (0.2 + 0.05 * (k % 3)) + Vector3(cos(a), 0, sin(a)) * 0.03
		M.t(s, p, q, 0.009, 0.008, M.C_CROMO, 5, M.CROMO_C)
		if k % 3 == 0:
			M.bola(s, q, Vector3(0.05, 0.045, 0.06), [Color(0.75, 0.1, 0.12), Color(0.13, 0.2, 0.55), NEGRO][k / 3], 8, M.LONA)        # maderas con su funda
		else:
			M.co(s, q + Vector3(cos(a), 0, sin(a)) * 0.03, Vector3(cos(a), 0, sin(a)) * 0.045, y * 0.028, Vector3(-sin(a), 0, cos(a)) * 0.009, M.C_CROMO, M.CROMO_C)


## El palo: la empuñadura en el origen y la cabeza hacia −y (a 1,02 m)
static func _palo(s: RefCounted) -> void:
	M.t(s, Vector3(0, 0.12, 0), Vector3(0, -0.17, 0), 0.0165, 0.0125, NEGRO, 8, M.CUERO, M.CUERO)
	M.t(s, Vector3(0, -0.17, 0), Vector3(0, -0.98, 0), 0.0085, 0.0065, M.C_CROMO, 7, M.CROMO_C)
	M.t(s, Vector3(0, -0.9, 0), Vector3(0, -0.985, 0), 0.0115, 0.0125, NEGRO, 7, M.PLASTICO)
	# la cabeza mira a +x (hacia donde sale la bola); el talón queda junto a la varilla
	M.bola(s, Vector3(-0.022, -0.985, 0.055), Vector3(0.046, 0.032, 0.062), Color(0.72, 0.07, 0.08), 12, M.ESMALTE)
	M.b(s, Vector3(0.02, -0.985, 0.055), Vector3(0.012, 0.052, 0.09), M.C_CROMO, 0, 0, 0, false, M.CROMO_C)


static func _bolita(s: RefCounted) -> void:
	M.bola(s, Vector3(0, 0.062, 0), Vector3(0.03, 0.03, 0.03), Color(1, 1, 1), 10, M.LISA)
	M.t(s, Vector3(0, -0.02, 0), Vector3(0, 0.03, 0), 0.006, 0.013, Color(1.0, 0.8, 0.25), 6, M.LISA)


## La bolsa de pie, a su lado, mientras juega
static func _bolsa_pie(s: RefCounted) -> void:
	_bolsa(s, Vector3(0, 0.0, 0), 0.28)
	for l in [-1.0, 1.0]:
		M.t(s, Vector3(0, 0.62, -0.18), Vector3(l * 0.18, 0.0, -0.46), 0.012, 0.01, M.C_CROMO, 5, M.CROMO_C)


static func _rueda(s: RefCounted) -> void:
	M.t(s, Vector3(-0.09, 0, 0), Vector3(0.09, 0, 0), 0.24, 0.24, Color(0.09, 0.09, 0.1), 16, M.BANDA_LISA, M.PLASTICO)
	for l in [-1.0, 1.0]:
		M.t(s, Vector3(l * 0.088, 0, 0), Vector3(l * 0.098, 0, 0), 0.15, 0.14, CREMA, 14, M.LISA, M.LISA)
		M.t(s, Vector3(l * 0.096, 0, 0), Vector3(l * 0.108, 0, 0), 0.05, 0.035, M.C_CROMO, 10, M.CROMO_C, M.CROMO_C)
		for k in 5:
			var a := k * TAU / 5.0
			M.bola(s, Vector3(l * 0.099, cos(a) * 0.095, sin(a) * 0.095), Vector3(0.006, 0.022, 0.022), NEGRO, 6, M.PLASTICO)


static func material_visera() -> StandardMaterial3D:
	if _mat_visera == null:
		_mat_visera = StandardMaterial3D.new()
		_mat_visera.albedo_color = Color(1, 1, 1)
		_mat_visera.vertex_color_use_as_albedo = true
		_mat_visera.vertex_color_is_srgb = true
		_mat_visera.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat_visera.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mat_visera.roughness = 0.12
		_mat_visera.metallic_specular = 0.8
	return _mat_visera


## Visera de plástico verde: la cinta alrededor de la cabeza y el ala, que deja pasar la luz
static func malla_visera() -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var ix := PackedInt32Array()
	var pone := func(p: Vector3, q: Vector3, col: Color) -> int:
		v.push_back(p)
		n.push_back(q.normalized())
		c.push_back(col)
		return v.size() - 1
	var cinta := Color(0.02, 0.45, 0.16, 1.0)
	var ala := Color(0.04, 0.72, 0.25, 0.62)
	var m := 28
	# cinta: dos filas por fuera
	for i in m + 1:
		var a := TAU * i / m
		var p := Vector3(sin(a) * 0.0885, 0.0, cos(a) * 0.109 + 0.008)
		var y := 0.243 + 0.012 * cos(a)
		pone.call(p + Vector3(0, y - 0.015, 0), p, cinta)
		pone.call(p * Vector3(0.985, 1, 0.985) + Vector3(0, y + 0.015, 0), p, cinta)
	for i in m:
		var k := i * 2
		ix.append_array(PackedInt32Array([k, k + 1, k + 2, k + 1, k + 3, k + 2]))
	# ala: de sien a sien, curvada hacia abajo en los lados
	var i0 := v.size()
	var na := 18
	for i in na + 1:
		var a := lerpf(-1.35, 1.35, float(i) / na)
		var d := Vector3(sin(a), 0, cos(a))
		var p := Vector3(sin(a) * 0.09, 0.25 + 0.004 * cos(a), cos(a) * 0.111 + 0.008)
		var largo := 0.112 * pow(maxf(0.0, cos(a * 0.98)), 0.62)
		for j in 4:
			var u := j / 3.0
			pone.call(p + d * largo * u + Vector3(0, -0.028 * u * u - 0.05 * u * (1.0 - cos(a)), 0), Vector3(d.x * 0.25, 1, d.z * 0.25), ala if j < 3 else Color(0.02, 0.5, 0.18, 0.9))
	for i in na:
		for j in 3:
			var k := i0 + i * 4 + j
			ix.append_array(PackedInt32Array([k, k + 1, k + 4, k + 1, k + 5, k + 4]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_INDEX] = ix
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return am


const FIGS := {"torso": "torso", "cadera": "cadera", "cabeza": "cabeza", "brazo_i": "brazo", "brazo_d": "brazo", "ante_i": "anteg", "ante_d": "ante",
	"muslo_i": "muslo", "muslo_d": "muslo", "pierna_i": "pierna", "pierna_d": "pierna"}

static func partes(pon: Callable, r: Array) -> void:
	var post := pose({"modo": "apunta"})
	for k: String in FIGS:
		r.append({"id": k, "m": Fig.malla("golf_" + str(FIGS[k])), "mat": Fig.material(), "t": post[k]})
	r.append({"id": "visera", "m": malla_visera(), "mat": material_visera(), "t": post["cabeza"]})
	pon.call("palo", post["palo"], _palo)
	pon.call("bola", Transform3D(Basis.from_scale(Vector3.ONE * E * 1.5), BOLA * E), _bolita)
	pon.call("bolsa", Transform3D(Basis(Vector3.UP, 0.5).scaled(Vector3.ONE * E), Vector3(1.05, 0, -0.55) * E), _bolsa_pie)
	for k in 4:
		pon.call("r_%d" % k, Transform3D(Basis.from_scale(Vector3.ONE * E), RUEDAS[k] * E), _rueda)


# ------------------------------------------------------------------ posturas

static func _hacia(f: Vector3, arriba := Vector3.UP) -> Basis:
	f = f.normalized()
	var x := arriba.cross(f).normalized()
	return Basis(x, f.cross(x), f)


## q: modo "apunta" o "carro" · atras 0..1 (lo que ha subido el palo) · sigue 0..1 (después de darle) · mira 0..1 (de la bola al horizonte)
## · menea (radianes que balancea el palo) · giro (volante) · t (segundos, para respirar)
static func pose(q: Dictionary) -> Dictionary:
	var r := {}
	var t: float = q.get("t", 0.0)
	var esc := Transform3D(Basis.from_scale(Vector3.ONE * E), Vector3.ZERO)
	if q["modo"] == "carro":
		var bote: float = q.get("bote", 0.0)
		var g0 := esc * Transform3D(Basis(), ASIENTO + Vector3(0, 0.1 + bote, 0))
		var tq := Transform3D(Basis(Vector3.RIGHT, 0.1 + float(q.get("lanza", 0.0))) * Basis(Vector3(0, 0, 1), float(q.get("lado", 0.0))), Vector3(0, 0.06, -0.06))
		r["cadera"] = g0 * Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(0, 0.0, -0.04))
		r["torso"] = g0 * tq
		r["cabeza"] = g0 * tq * Transform3D(Basis(Vector3.UP, -float(q.get("giro", 0.0)) * 0.4) * Basis(Vector3.RIGHT, -0.08), Vector3(0, 0.49, 0.015))
		for l in [1.0, -1.0]:
			var n := "i" if l > 0.0 else "d"
			var hom: Vector3 = tq * Vector3(l * 0.185, 0.415, -0.015)
			var a := float(q.get("giro", 0.0)) * 0.7
			var man: Vector3 = VOLANTE - ASIENTO - Vector3(0, 0.1, 0) + Vector3(cos(a) * l * 0.155, 0.045 * 0 + sin(a) * l * 0.10 + 0.02, -0.055)
			var b := Fig.brazo(hom, man, 0.29, 0.30, Vector3(l * 0.7, -0.8, -0.2))
			r["brazo_" + n] = g0 * (b[0] as Transform3D)
			r["ante_" + n] = g0 * (b[1] as Transform3D)
			var pie := Vector3(l * 0.12, 0.385 - ASIENTO.y - 0.1, 0.62)
			var p := Fig.brazo(Vector3(l * 0.095, 0.0, 0.0), pie, 0.43, 0.455, Vector3(l * 0.1, 1.0, 0.3))
			r["muslo_" + n] = g0 * (p[0] as Transform3D)
			r["pierna_" + n] = g0 * (p[1] as Transform3D)
		r["palo"] = esc * Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(-0.16, 1.55, -1.12))
		return r
	var atras: float = q.get("atras", 0.0)
	var sigue: float = q.get("sigue", 0.0)
	var mira: float = q.get("mira", 0.0)
	var men: float = q.get("menea", 0.0)
	# él mira a −x del coche; su izquierda es hacia donde va la bola
	var g := esc * Transform3D(Basis(Vector3.UP, -PI * 0.5), HOMBRE)
	var twist := -0.85 * atras + 1.05 * sigue + men * 0.25
	var inc := lerpf(lerpf(0.42, 0.36, atras), 0.06, sigue)
	var cad := Transform3D(Basis(Vector3.UP, -0.3 * atras + 0.95 * sigue) * Basis(Vector3.RIGHT, 0.15 * (1.0 - sigue)), Vector3(0.05 * sigue - 0.02 * atras, 0.875 + 0.035 * sigue, -0.07 * (1.0 - sigue)))
	r["cadera"] = g * cad
	var tq2 := Transform3D(Basis(Vector3.RIGHT, inc) * Basis(Vector3.UP, twist), cad.origin + Vector3(0, 0.075, 0.015)) * Transform3D(Basis.from_scale(Vector3(1, 1.0 + 0.004 * sin(t * 1.7), 1)), Vector3.ZERO)
	r["torso"] = g * tq2
	# el centro del giro, y el plano que pasa por la bola
	var ce := cad.origin + Vector3(0, 0.075, 0.015) + Basis(Vector3.RIGHT, inc) * Vector3(0, 0.40, 0.03)
	var bola := Vector3(0.0, 0.05, HOMBRE.x - BOLA.x)
	var d0 := (bola - (cad.origin + Vector3(0, 0.44, 0.18))).normalized()
	var ph := deg_to_rad(-112.0 * atras + 122.0 * sigue) + men
	var pc := deg_to_rad(-212.0 * atras + 238.0 * sigue) + men * 1.6
	var dh := d0 * cos(ph) + Vector3.RIGHT * sin(ph)
	var dc := (d0 * cos(pc) + Vector3.RIGHT * sin(pc)).normalized()
	var man := ce + dh * lerpf(0.525, 0.44, maxf(atras, sigue))
	# la cara del palo mira hacia donde va la bola
	var cara := (Vector3.RIGHT * cos(pc) - d0 * sin(pc)).normalized()
	r["palo"] = g * Transform3D(Basis(cara, -dc, cara.cross(-dc)), man)
	for l in [1.0, -1.0]:
		var n := "i" if l > 0.0 else "d"
		var hom: Vector3 = tq2 * Vector3(l * 0.185, 0.415, -0.015)
		var b := Fig.brazo(hom, man + dc * (-0.03 if l > 0.0 else 0.055) - dh * 0.0, 0.29, 0.30, Vector3(l * 0.35, -1.0, -0.25) if sigue < 0.4 else Vector3(l * 0.6, -0.8, 0.3))
		r["brazo_" + n] = g * (b[0] as Transform3D)
		r["ante_" + n] = g * (b[1] as Transform3D)
		# el pie de atrás se levanta de puntillas al acabar
		var pie := Vector3(l * 0.21, 0.0, 0.02)
		if l < 0.0:
			pie += Vector3(0.06, 0.07, 0.03) * sigue
		var p := Fig.brazo(cad * Vector3(l * 0.09, -0.02, 0.0), pie, 0.43, 0.455, Vector3(l * 0.18 + 0.5 * sigue, 0.0, 1.0))
		r["muslo_" + n] = g * (p[0] as Transform3D)
		r["pierna_" + n] = g * (p[1] as Transform3D)
	# la cabeza se queda con la bola y luego la sigue
	var cu: Vector3 = tq2 * Vector3(0, 0.49, 0.015)
	var fb := (bola - cu).normalized().lerp(Vector3(0, 0.05, 1).normalized(), 0.3)
	var fh := Vector3(1.0, float(q.get("sube", 0.25)), 0.25)
	var f := fb.lerp(fh.normalized(), smoothstep(0.0, 1.0, mira)).normalized()
	r["cabeza"] = g * Transform3D(_hacia(f, (Vector3.UP + Vector3(0, 0, 0.35)).normalized()), cu)
	return r


# ------------------------------------------------------------------ vida

static func mueve(d: RefCounted, v: float, c: CocheSim, dt: float) -> void:
	var t: float = d._t
	var q := {"t": t}
	var con_bola := true
	if c == null:
		# en el taller enseña todo: apunta, le pega, mira… y se va en el carrito
		var u := fmod(t, 9.0)
		if u < 6.0:
			q["modo"] = "apunta"
			q["menea"] = 0.12 * sin(t * 5.0) * (1.0 - smoothstep(1.0, 1.5, u))
			q["atras"] = smoothstep(1.7, 2.7, u) * (1.0 - smoothstep(2.9, 3.03, u))
			q["sigue"] = smoothstep(3.0, 3.35, u)
			q["mira"] = smoothstep(3.1, 3.6, u)
			con_bola = u < 3.02
		else:
			q["modo"] = "carro"
			q["giro"] = 0.5 * sin(t * 1.6)
			v = 6.0
	else:
		var g = c.golf
		if g == null:
			return
		q["modo"] = "carro" if g.en_carro else "apunta"
		q["atras"] = g.atras
		q["sigue"] = g.sigue
		q["mira"] = g.mira
		q["sube"] = g.sube_mira
		q["menea"] = 0.1 * sin(t * 4.5) * (1.0 - smoothstep(0.0, 0.1, float(g.atras))) * (1.0 - float(g.sigue))
		q["giro"] = c.giro if g.fase == "libre" else 0.0
		con_bola = g.bola_puesta
	var carro: bool = q["modo"] == "carro"
	if carro:
		d._incl = lerpf(d._incl, clampf((v - d._vf) * 0.03, -0.3, 0.3), minf(1.0, dt * 6.0))
		d._vf = lerpf(d._vf, v, minf(1.0, dt * 4.0))
		q["lanza"] = -d._incl
		q["bote"] = 0.012 * absf(sin(t * 17.0)) * clampf(absf(v) / 8.0, 0.0, 1.0)
	d._fase = fposmod(d._fase + v * dt / (0.24 * E), TAU)
	var ps := pose(q)
	for k: String in FIGS:
		(d.p[k] as Node3D).transform = ps[k]
	(d.p["visera"] as Node3D).transform = ps["cabeza"]
	(d.p["palo"] as Node3D).transform = ps["palo"]
	d.cuerpo.visible = carro
	(d.p["bolsa"] as Node3D).visible = not carro
	(d.p["bola"] as Node3D).visible = not carro and con_bola
	for k in 4:
		var n: Node3D = d.p["r_%d" % k]
		n.visible = carro
		var gi := Basis(Vector3.UP, -float(q.get("giro", 0.0)) * 0.4 if k < 2 else 0.0)
		n.transform = Transform3D((gi * Basis(Vector3.RIGHT, d._fase)).scaled(Vector3.ONE * E), RUEDAS[k] * E)
