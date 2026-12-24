extends RefCounted
## La Coronela: el galope del caballo y lo que hace ella encima. Lo esculpido: el caballo en pruebas/real/amazona.py y ella en pruebas/real/coronela.py

const Fig := preload("res://scripts/Figuras.gd")
const Huesos := preload("res://scripts/Huesos.gd")
const Pelo := preload("res://scripts/Pelo.gd")
const E := 1.25
## articulaciones en reposo (metros, lado izquierdo)
const TRONCO := Vector3(0, 1.20, 0)
const CUELLO := Vector3(0, 1.30, 0.48)
const CABEZA := Vector3(0, 1.86, 0.97)
const FS := Vector3(0.135, 1.08, 0.40)
const FK := Vector3(0.125, 0.56, 0.40)
const FF := Vector3(0.125, 0.20, 0.385)
const HH := Vector3(0.140, 1.20, -0.48)
const HT := Vector3(0.155, 0.93, -0.36)
const HC := Vector3(0.135, 0.58, -0.66)
const HF := Vector3(0.135, 0.21, -0.62)
## Ella: el cuerpo es como el de la Vedette (mismas articulaciones y mismo sombreador), a su tamaño
const Cuerpo := preload("res://scripts/Vedette.gd")
const S := 0.92                                  # de las medidas de su cuerpo a los metros del caballo
const SENTADA := Vector3(0, 1.735, -0.085)       # dónde queda su cintura en la silla
const EN_PIE := Vector3(0, 1.775, -0.130)        # y de pie en los estribos
const ESTRIBO := Vector3(0.312, 0.972, -0.015)   # tobillo
const RIENDA := Vector3(0.075, 1.800, 0.400)     # mano izquierda
const CABEZA_X := 1.13
## cuándo pisa cada pata en el ciclo (galope a la mano derecha): atrás izq., atrás der., delante izq., delante der.
const FASE := [0.0, 0.12, 0.36, 0.50]


static func _x(a: float) -> Basis:
	return Basis(Vector3.RIGHT, a)


static func _mas(u: float, a: float, b: float, c: float) -> float:
	return smoothstep(a, b, u) * (1.0 - smoothstep(b, c, u))


## Postura del caballo. f = fase del galope (vueltas), k = 0 parado … 1 a tope, alza = 0..1 encabritado, aire = 0..1 saltando
static func caballo(f: float, k: float, alza: float, aire: float, t: float, giro: float) -> Dictionary:
	var r := {}
	var c := TAU * f
	var pitch := -0.115 * k * sin(c + 0.5) - 0.62 * alza
	var y := 0.075 * k * sin(c - 1.1) - 0.05 * k + 0.012 * sin(t * 1.7) * (1.0 - k)
	# al encabritarse gira sobre los cuartos traseros
	var eje := HH * Vector3(0, 1, 1)
	var bt := _x(pitch) * Basis(Vector3(0, 0, 1), -giro * 0.10)
	var tr := Transform3D(bt, eje * alza + TRONCO * (1.0 - alza) + Vector3(0, y, 0)) * Transform3D(Basis(), (TRONCO - eje) * alza)
	r["tronco"] = tr
	var cu := tr * Transform3D(_x(0.16 * k * sin(c + 0.9) + 0.13 * k + 0.05 * sin(t * 1.1) * (1.0 - k) + 0.25 * alza) * Basis(Vector3.UP, -giro * 0.25), CUELLO - TRONCO)
	r["cuello"] = cu
	r["cabeza"] = cu * Transform3D(_x(-0.10 * k * sin(c + 0.4) - 0.16 * k + 0.20 * alza + 0.10 * (1.0 - k) * sin(t * 0.9 + 1.0)) * Basis(Vector3.UP, -giro * 0.2 + 0.06 * sin(t * 1.3)), CABEZA - CUELLO)
	for l in 2:
		var s := Vector3(1, 1, 1) if l == 0 else Vector3(-1, 1, 1)
		var n := "_i" if l == 0 else "_d"
		# delanteras: ángulos negativos = hacia delante
		var u := fposmod(f - float(FASE[2 + l]), 1.0)
		var hom := k * (0.92 * -cos(TAU * u + 0.35) * 0.82 + 0.02)
		var rod := k * 1.75 * _mas(u, 0.38, 0.66, 0.98)
		var men := k * (0.95 * _mas(u, 0.32, 0.58, 0.9) - 0.35 * _mas(u, 0.92, 1.0, 1.08))
		if k < 0.2:          # parado, escarba con una mano
			var e := fposmod(t * 0.55 + l * 0.5, 1.0)
			var es := _mas(e, 0.05, 0.22, 0.42) * (1.0 - k * 5.0)
			hom -= 0.55 * es
			rod += 1.1 * es
		hom = lerpf(hom, -0.95 - 0.35 * sin(t * 9.0 + l * PI), alza)
		rod = lerpf(rod, 1.5 + 0.4 * sin(t * 9.0 + l * PI + 1.0), alza)
		men = lerpf(men, 0.6, alza)
		hom = lerpf(hom, -1.05 + 0.15 * l, aire)
		rod = lerpf(rod, 0.45 + 0.5 * l, aire)
		var a := tr * Transform3D(_x(hom), FS * s - TRONCO)
		var b := a * Transform3D(_x(rod), (FK - FS) * s)
		r["fbr" + n] = a
		r["fca" + n] = b
		r["fpe" + n] = b * Transform3D(_x(men), (FF - FK) * s)
		# traseras: la babilla dobla hacia delante y el corvejón hacia atrás
		var w := fposmod(f - float(FASE[l]), 1.0)
		var cad := k * (-0.80 * cos(TAU * w + 0.25) + 0.06)
		var bab := -k * 0.75 * _mas(w, 0.36, 0.64, 0.98)
		var cor := k * (1.05 * _mas(w, 0.36, 0.62, 0.95) - 0.25 * _mas(w, 0.18, 0.34, 0.48))
		var pe := k * 0.8 * _mas(w, 0.32, 0.56, 0.9)
		cad = lerpf(cad, 0.42 + 0.10 * (l * 2.0 - 1.0), alza)
		bab = lerpf(bab, -0.05, alza)
		cor = lerpf(cor, 0.22, alza)
		cad = lerpf(cad, 0.75, aire)
		bab = lerpf(bab, -0.10, aire)
		cor = lerpf(cor, 0.35, aire)
		var h := tr * Transform3D(_x(cad), HH * s - TRONCO)
		var g := h * Transform3D(_x(bab), (HT - HH) * s)
		var q := g * Transform3D(_x(cor), (HC - HT) * s)
		r["hmu" + n] = h
		r["hga" + n] = g
		r["hca" + n] = q
		r["hpe" + n] = q * Transform3D(_x(pe), (HF - HC) * s)
	return r


const ORDEN := [["tronco", TRONCO], ["cuello", CUELLO], ["cabeza", CABEZA], ["fbr", FS], ["fca", FK], ["fpe", FF], ["hmu", HH], ["hga", HT], ["hca", HC], ["hpe", HF]]

static func huesos_caballo(p: Dictionary) -> Array:
	var l: Array = []
	for i in ORDEN.size():
		var n: String = ORDEN[i][0]
		var o: Vector3 = ORDEN[i][1]
		if i < 3:
			l.append((p[n] as Transform3D) * Transform3D(Basis(), -o))
		else:
			l.append((p[n + "_i"] as Transform3D) * Transform3D(Basis(), -o))
			l.append((p[n + "_d"] as Transform3D) * Transform3D(Basis(), -o * Vector3(-1, 1, 1)))
	return l


## Lo que hace ella. apunta = 0 revólver en alto … 1 al frente; dir = hacia dónde (ejes del caballo); tiro = 1 → 0 el retroceso.
## Todo en medidas de su cuerpo (metros del caballo / S)
static func postura(p: Dictionary, f: float, k: float, alza: float, apunta: float, dir: Vector3, tiro: float, giro: float, t: float) -> Dictionary:
	var c := TAU * f
	var tr: Transform3D = p["tronco"]
	var r := {"d": {"extra": Vector4(), "mano": Vector4(), "dedos": Vector2(), "ola": Vector4()}}
	dir = dir.normalized()
	# hasta dónde da: a un lado y a otro, no hacia atrás. Hacia su izquierda el brazo del revólver tiene que cruzar, así que gira más el tronco
	var yaw := clampf(atan2(dir.x, dir.z), -1.95, 1.70)
	var alza_v := asin(clampf(dir.y, -0.8, 0.8))
	dir = Vector3(sin(yaw) * cos(alza_v), sin(alza_v), cos(yaw) * cos(alza_v))
	var gi := yaw * apunta
	var cruza := smoothstep(0.0, 1.2, yaw)
	# galopando va de pie en los estribos, echada sobre el cuello; las piernas se comen el bote y el tronco apenas cabecea
	var pie := maxf(smoothstep(0.15, 0.7, k), alza * 0.8)
	var bote := 0.040 * k * sin(c - 1.1 + PI) - 0.006 * k
	var ci := (tr * (SENTADA.lerp(EN_PIE, pie) - TRONCO + Vector3(0, bote, -0.05 * alza))) / S
	var quita := tr.basis.get_rotation_quaternion().slerp(Quaternion(), 0.55 * k * (1.0 - alza))
	var ba := Basis(quita)
	var bc := ba * Basis(Vector3.UP, gi * lerpf(0.10, 0.24, cruza)) * _x(0.42 * pie + 0.05 * k * sin(c + 0.6) + 0.25 * alza) * Basis(Vector3(0, 0, 1), -giro * 0.06)
	var bt := ba * Basis(Vector3.UP, gi * lerpf(0.42, 0.68, cruza) - giro * 0.15) * _x(0.10 + 0.62 * pie * (1.0 - 0.30 * apunta) * (1.0 - 0.6 * alza) + 0.06 * k * sin(c + 0.2) + 0.34 * alza + 0.015 * sin(t * 1.6) - 0.10 * tiro) * Basis(Vector3(0, 0, 1), -giro * 0.14 + 0.05 * k * sin(c))
	r["torso"] = Transform3D(bt, ci)
	r["d"]["q_c"] = (bt.inverse() * bc).get_rotation_quaternion()
	# la cabeza mira a donde apunta, y nunca más allá de lo que da el cuello
	var bm := bt.inverse() * tr.basis * Basis(Vector3.UP, yaw * apunta - giro * 0.35) * _x(0.05 + 0.10 * alza)
	var em := bm.get_euler(EULER_ORDER_YXZ)
	var bz := Basis(Vector3.UP, clampf(em.y, -1.05, 1.05)) * _x(clampf(em.x, -0.55, 0.40)) * Basis(Vector3(0, 0, 1), clampf(em.z, -0.2, 0.2) - 0.07 * apunta)
	r["cabeza"] = Transform3D(bt * bz * Basis.from_scale(Vector3.ONE * CABEZA_X), ci + bt * (Cuerpo.NUCA + bz * (Vector3(0, 0.622, 0.006) - Cuerpo.NUCA)))
	# brazos
	var mira := bt.inverse() * tr.basis * (dir + Vector3(0, 0.55 * tiro * tiro, 0)).normalized()
	var alto := Vector3(-0.42, 0.86, 0.28).normalized()
	for n: String in ["i", "d"]:
		var s := 1.0 if n == "i" else -1.0
		var m: Vector3
		var polo: Vector3
		var su := 0.0
		if n == "d":
			var va := alto.slerp(mira.normalized(), smoothstep(0.0, 1.0, apunta))
			m = va * lerpf(0.40, 0.488, apunta) * (1.0 - 0.14 * tiro)
			polo = Vector3(-0.9, -0.75 * apunta - 0.1, -0.35)
			su = 0.030 * smoothstep(0.0, 0.4, m.y) + 0.010 * apunta
		else:
			var rie := (p["tronco"] as Transform3D) * (RIENDA - TRONCO + Vector3(0, 0.02 * k * sin(c + 0.9), 0.05 * k * sin(c + 0.9) + 0.03 * k)) / S
			m = bt.inverse() * (rie - ci) - Vector3(Cuerpo.HOMBRO.x, Cuerpo.HOMBRO.y, Cuerpo.HOMBRO.z)
			polo = Vector3(0.8, -0.75, -0.45)
		var ho := Vector3(s * Cuerpo.HOMBRO.x, Cuerpo.HOMBRO.y + su, Cuerpo.HOMBRO.z)
		var x := Fig.brazo(ho, ho + m, Cuerpo.LB, Cuerpo.LA, polo)
		var codo: Vector3 = (x[1] as Transform3D).origin
		var ante := -(x[1] as Transform3D).basis.y          # del codo a la muñeca
		var cruz := Vector3(s, 0, 0)
		var qh := Quaternion(cruz, (codo - ho).normalized())
		r["d"]["q_h" + n] = qh
		r["d"]["q_e" + n] = Quaternion(cruz, (qh.inverse() * ante).normalized())
		r["d"]["extra"][2 if n == "i" else 3] = su
		# la mano, aparte: cuelga de la muñeca
		var mu := ci + bt * (codo + ante * Cuerpo.LA)
		var z := bt * ante
		if n == "d":
			var ap := (bt * mira).normalized()
			z = z.slerp(ap, apunta) if apunta < 0.999 else ap
			z = (z + Vector3.UP * 0.35 * (1.0 - apunta)).normalized()
			var lx := Vector3.UP.cross(z)
			lx = lx.normalized() if lx.length() > 0.12 else (bt * Vector3(1, 0, 0) - z * z.dot(bt * Vector3(1, 0, 0))).normalized()
			r["mano"] = Transform3D(Basis(lx, z.cross(lx), z), mu)
		else:
			var lx := (tr.basis.x + tr.basis.z * -0.35).normalized()
			lx = (lx - z * z.dot(lx)).normalized()
			r["mano_i"] = Transform3D(Basis(lx, z.cross(lx), z), mu)
	# piernas: el pie clavado en el estribo; la rodilla, hacia fuera, abrazando al caballo
	for n: String in ["i", "d"]:
		var s := 1.0 if n == "i" else -1.0
		var ca := ci + bc * Vector3(s * Cuerpo.CADERA_X, -0.125, 0.0)
		var y := Cuerpo._pierna(ca, (tr * (ESTRIBO * Vector3(s, 1, 1) - TRONCO)) / S, tr.basis * (Basis(Vector3.UP, s * 0.62) * Vector3(1, 0, 0)))
		r["d"]["q_l" + n] = (bc.inverse() * (y[0] as Transform3D).basis * Basis(Vector3(0, 0, 1), -s * Cuerpo.ABRE)).get_rotation_quaternion()
		r["d"]["q_r" + n] = y[1]
	_gestos(r, apunta, tiro, alza, k, t)
	return r


## Va de mala leche: ceño, dientes apretados cuando dispara, un grito cuando se encabrita, y guiña un ojo para apuntar
static func _gestos(r: Dictionary, apunta: float, tiro: float, alza: float, k: float, t: float) -> void:
	var n := floorf(t / 2.9)
	var u := t - n * 2.9 - 0.4 - 1.6 * Cuerpo._azar(n)
	var cie := smoothstep(0.0, 1.0, maxf(0.0, 1.0 - absf(u) / 0.09))
	var gui := apunta * smoothstep(0.3, 0.9, sin(t * 0.9) + 0.4)
	r["gesto"] = Vector4(maxf(cie, 0.92 * gui), cie, 0.80 + 0.25 * maxf(apunta, alza) + 0.10 * sin(t * 0.7), clampf(-0.05 + 0.42 * apunta + 0.35 * tiro + 0.95 * alza + 0.20 * k * (0.5 + 0.5 * sin(t * 0.6)), -0.2, 1.05))
	r["gesto2"] = Vector4(0.25 * sin(t * 0.8) * (1.0 - apunta), 0.0, -0.10 - 0.25 * tiro + 0.25 * gui, 0.10 - 0.25 * tiro)
	r["ceno"] = clampf(0.62 + 0.30 * apunta - 0.45 * alza, 0.0, 1.0)


static func partes(r: Array, mallas: Callable, base: ShaderMaterial, codigo: String, ella: Callable, base_e: ShaderMaterial) -> void:
	var p := caballo(0.62, 1.0, 0.0, 0.0, 0.0, 0.0)
	var j := postura(p, 0.62, 1.0, 0.0, 1.0, Vector3(-0.35, 0.05, 1.0), 0.0, 0.0, 0.0)
	var mc := Huesos.material(base, codigo, 17)
	var ms := Huesos.material(base, codigo, 17)
	r.append({"id": "caballo_v", "m": mallas.call("caballo"), "mat": mc, "t": Transform3D()})
	r.append({"id": "silla_v", "m": mallas.call("silla"), "mat": ms, "t": Transform3D()})
	for k: String in ["torso", "cabeza"]:
		var m: ArrayMesh = ella.call(k)
		m.custom_aabb = AABB(Vector3(-3.6, -4.2, -3.6), Vector3(7.2, 8.4, 7.2))
		var ma := Cuerpo.material_de(base_e, codigo, 1 if k == "torso" else 3)
		ma.set_shader_parameter("peinado", 1.0 if k == "cabeza" else 0.0)
		ma.set_shader_parameter("iris_a", Vector3(1.0, 0.84, 0.42))
		ma.set_shader_parameter("iris_b", Vector3(0.86, 0.42, 0.10))
		ma.set_shader_parameter("iris_c", Vector3(0.36, 0.10, 0.06))
		r.append({"id": k, "m": m, "mat": ma, "t": Transform3D()})
	for k: String in ["riendas", "mano", "mano_i"]:
		r.append({"id": k, "m": (mallas if k == "riendas" else ella).call(k), "mat": base if k == "riendas" else base_e, "t": Transform3D()})
	for k: String in PELOS:
		r.append({"id": k, "m": _mechones(k), "mat": _tinte(k), "t": Transform3D()})
	var nodos := {}
	for q: Dictionary in r:
		nodos[q["id"]] = q
	_reparte(nodos, p, j, func(q: Dictionary, t: Transform3D) -> void: q["t"] = t, func(q: Dictionary) -> Material: return q["mat"])
	# de salida, peinada por el viento
	var pe := pelos()
	for i in 70:
		_peina(pe, p, j, Basis(), Vector3(0, 0, 11), 1.0 / 40.0)
	for k: String in PELOS:
		_pinta_pelo(pe[k], nodos[k]["mat"], k, p, j, Basis())


# ------------------------------------------------------------------ el pelo: melena, cola y crin (la simulación, en Pelo.gd)

const PELOS := ["melena", "cola", "crin"]
static var _mech := {}


static func pelos() -> Dictionary:
	return {"melena": Pelo.new(5, 12, 0.96, 0.10, 2.6, 3, 0.10), "cola": Pelo.new(3, 9, 1.30, 0.55, 2.2), "crin": Pelo.new(7, 5, 0.46, 0.10, 2.4)}


static func _tinte(k: String) -> ShaderMaterial:
	match k:
		"melena":
			var m := Pelo.material(5, 12, Color(0.76, 0.77, 0.85), Color(0.34, 0.35, 0.48), Color(0.64, 0.66, 0.80))
			m.set_shader_parameter("arco", 1.0)
			return m
		"cola": return Pelo.material(3, 9, Color(0.105, 0.085, 0.10), Color(0.016, 0.012, 0.018), Color(0.085, 0.055, 0.06))
	return Pelo.material(7, 5, Color(0.20, 0.165, 0.195), Color(0.045, 0.036, 0.05), Color(0.17, 0.12, 0.13))


static func _mechones(k: String) -> ArrayMesh:
	if _mech.has(k):
		return _mech[k]
	var az := RandomNumberGenerator.new()
	az.seed = 11
	var l: Array = []
	match k:
		"melena":
			# de oreja a oreja, en tres capas: la de debajo tapa y la de encima suelta mechones
			for i in 66:
				var capa := i % 3
				l.append([4.0 * fposmod(i * 0.618, 1.0), 0.0, 0.001 + 0.006 * capa, az.randf_range(0.060, 0.088), az.randf_range(0.70, 1.0) - 0.06 * capa, az.randf_range(-0.16, 0.16), az.randf_range(1.0, 5.0)])
		"cola":
			for i in 50:
				var a := i * 2.399
				var ra := 1.0 if i % 3 != 0 else 0.4
				l.append([1.0 + clampf(cos(a) * ra, -1.0, 1.0), cos(a) * ra * 0.020, sin(a) * ra * 0.042, az.randf_range(0.085, 0.13), az.randf_range(0.62, 1.0), a + PI * 0.5 + az.randf_range(-0.4, 0.4), az.randf_range(2.2, 4.2)])
		"crin":
			for i in 64:
				l.append([5.0 * (i + az.randf()) / 64.0, 0.0, (0.022 if i % 2 == 0 else -0.012) + az.randf_range(-0.006, 0.006), az.randf_range(0.075, 0.115), az.randf_range(0.62, 1.0), az.randf_range(-0.45, 0.45), az.randf_range(0.8, 2.2)])
			for i in 8:
				l.append([6.0, (i - 3.5) * 0.013, az.randf_range(-0.01, 0.012), az.randf_range(0.05, 0.075), az.randf_range(0.45, 0.72), az.randf_range(-0.3, 0.3), 1.5])
	_mech[k] = Pelo.malla(l, {"melena": 15, "cola": 10, "crin": 6}[k])
	return _mech[k]


## De dónde nace cada guía, hacia dónde sale y con qué choca. Todo en metros del juego y ejes del vehículo: [raíces, direcciones, bolas, espalda, tras]
static func _nace(k: String, p: Dictionary, j: Dictionary) -> Array:
	var ra := PackedVector3Array()
	var di := PackedVector3Array()
	var bo: Array = []
	var ke := S * E
	match k:
		"melena":
			var ca: Transform3D = j["cabeza"]
			var to: Transform3D = j["torso"]
			for a in 5:
				# nace bajo el chascás, baja peinada sobre el cráneo y se suelta en la nuca
				var an := (a - 2.0) * 0.86
				var se := sin(an)
				var co := cos(an)
				ra.append(ca * Vector3(se * 0.071, 0.088, -0.020 - 0.077 * co) * ke)
				ra.append(ca * Vector3(se * 0.102, -0.004, -0.022 - 0.121 * co) * ke)
				ra.append(ca * Vector3(se * 0.092, -0.085, -0.034 - 0.106 * co) * ke)
				di.append((ca.basis * Vector3(se * 0.05, -0.88, -0.42)).normalized())
			bo = [[ca * Vector3(0, 0.030, -0.016) * ke, 0.122], [to * Vector3(0, 0.400, -0.030) * ke, 0.095], [to * Vector3(0, 0.300, -0.025) * ke, 0.135], [to * Vector3(0, 0.140, -0.010) * ke, 0.115], [to * Vector3(0.115, 0.375, -0.02) * ke, 0.085], [to * Vector3(-0.115, 0.375, -0.02) * ke, 0.085]]
		"cola":
			var tr := (p["tronco"] as Transform3D) * Transform3D(Basis(), -TRONCO)
			for a in 3:
				ra.append(tr * Vector3((a - 1.0) * 0.040, 1.345, -0.735) * E)
				di.append((tr.basis * Vector3((a - 1.0) * 0.26, 0.20, -0.95)).normalized())
			bo = [[tr * Vector3(0, 1.24, -0.50) * E, 0.295], [tr * Vector3(0.13, 1.02, -0.47) * E, 0.19], [tr * Vector3(-0.13, 1.02, -0.47) * E, 0.19]]
		"crin":
			var cu := (p["cuello"] as Transform3D) * Transform3D(Basis(), -CUELLO)
			var cb := (p["cabeza"] as Transform3D) * Transform3D(Basis(), -CABEZA)
			for a in 6:
				var u := a / 5.0
				var t := cu.interpolate_with(cb, 0.45 * u * u)
				ra.append(t * Vector3(0, 1.405 + 0.565 * u, 0.490 + 0.440 * u) * E)
				di.append((t.basis * Vector3(-0.62, 0.62, -0.46)).normalized())
			ra.append(cb * Vector3(0, 1.990, 0.985) * E)
			di.append((cb.basis * Vector3(0.10, 0.12, 1.0)).normalized())
			bo = [[cu * Vector3(0, 1.36, 0.50) * E, 0.185], [cu * Vector3(0, 1.52, 0.65) * E, 0.165], [cu * Vector3(0, 1.68, 0.79) * E, 0.142], [cb * Vector3(0, 1.84, 0.93) * E, 0.130], [cb * Vector3(0, 1.855, 1.06) * E, 0.125]]
	var to2: Transform3D = j["torso"]
	return [ra, di, bo, to2 * Vector3(0, 0.25, -0.075) * ke, -to2.basis.z.normalized() if k == "melena" else Vector3.ZERO]


## b = cómo está girado el vehículo en el mundo. La simulación va en ejes del mundo; el dibujo, en los del vehículo
static func _peina(pe: Dictionary, p: Dictionary, j: Dictionary, b: Basis, vel: Vector3, dt: float) -> void:
	for k: String in PELOS:
		var q := _nace(k, p, j)
		var ra: PackedVector3Array = q[0]
		var di: PackedVector3Array = q[1]
		for i in ra.size():
			ra[i] = b * ra[i]
		for i in di.size():
			di[i] = b * di[i]
		for o: Array in q[2]:
			o[0] = b * (o[0] as Vector3)
		(pe[k] as Pelo).paso(ra, di, vel, q[2], 0.03, dt, b * (q[3] as Vector3), b * (q[4] as Vector3), b * (j["torso"] as Transform3D).basis.x.normalized())


static func _pinta_pelo(h: Pelo, m: ShaderMaterial, k: String, p: Dictionary, j: Dictionary, b: Basis) -> void:
	var la: Vector3
	match k:
		"melena": la = (j["cabeza"] as Transform3D).basis.x
		"cola": la = (p["tronco"] as Transform3D).basis.x
		_: la = (p["cuello"] as Transform3D).basis * Vector3(0, 0.79, 0.61)
	h.pinta(m, b.inverse(), la.normalized())


## Reparte la postura: pon(nodo, transformación) y mat(nodo) → su material
static func _reparte(nodos: Dictionary, p: Dictionary, j: Dictionary, pon: Callable, mat: Callable) -> void:
	var hc := huesos_caballo(p)
	Huesos.doblar(mat.call(nodos["caballo_v"]), hc, E)
	Huesos.doblar(mat.call(nodos["silla_v"]), hc, E)
	var cu := (p["cuello"] as Transform3D) * Transform3D(Basis(), -CUELLO)
	var suelto := {"riendas": cu.interpolate_with((p["cabeza"] as Transform3D) * Transform3D(Basis(), -CABEZA), 0.4)}
	for k: String in suelto:
		var t: Transform3D = suelto[k]
		pon.call(nodos[k], Transform3D(t.basis, t.origin * E))
	# las mallas de ella están esculpidas a tres por metro
	var e := S * E / 3.0
	for k: String in ["torso", "cabeza", "mano", "mano_i"]:
		var t: Transform3D = j[k]
		pon.call(nodos[k], Transform3D(t.basis * Basis.from_scale(Vector3.ONE * e), t.origin * S * E))
	var mt: ShaderMaterial = mat.call(nodos["torso"])
	for u: String in j["d"]:
		mt.set_shader_parameter(u, j["d"][u])
	mt = mat.call(nodos["cabeza"])
	for u: String in ["gesto", "gesto2", "ceno"]:
		mt.set_shader_parameter(u, j[u])


static func mueve(d: RefCounted, v: float, giro: float, gas: float, c: CocheSim, dt: float) -> void:
	var va := absf(v)
	var t: float = d._t
	d._incl = lerpf(d._incl, giro, minf(1.0, dt * 7.0))
	d._k = lerpf(d._k, clampf(va / 7.0, 0.0, 1.0), minf(1.0, dt * 4.0))
	d._giro += dt * lerpf(0.9, 1.5 + minf(va, 60.0) * 0.032, d._k) * (1.0 if v > -0.5 else -1.0)
	var st: Array = d.get_meta("cor", [0.0, 0.0, 0.0, 0.0, -1])          # [encabritado, en el aire, apuntando, retroceso, balas]
	var quiere := 0.0
	if c == null:
		var u := fmod(t, 9.0)
		quiere = smoothstep(5.6, 6.1, u) * (1.0 - smoothstep(7.3, 7.8, u))
		d._k = lerpf(d._k, 0.0 if quiere > 0.0 or u > 5.0 else 1.0, minf(1.0, dt * 3.0))
		st[2] = lerpf(st[2], 1.0 if u < 4.6 else 0.0, minf(1.0, dt * 5.0))
		if u < 4.2 and fmod(u, 1.4) < dt:
			st[3] = 1.0
	else:
		if va < 2.0 and gas > 0.2:
			quiere = 1.0
		if c.municion < int(st[4]):
			st[3] = 1.0
			d.set_meta("apunta", 1.3)
		st[4] = c.municion
		var ap: float = float(d.get_meta("apunta", 0.0)) - dt
		d.set_meta("apunta", ap)
		st[2] = lerpf(st[2], 1.0 if ap > 0.0 else 0.0, minf(1.0, dt * (14.0 if ap > 0.0 else 4.0)))
	st[0] = lerpf(st[0], quiere, minf(1.0, dt * 5.0))
	st[1] = lerpf(st[1], 1.0 if c != null and not c.en_suelo and c.vel.y > -14.0 else 0.0, minf(1.0, dt * 7.0))
	st[3] = maxf(0.0, float(st[3]) - dt * 6.0)
	d.set_meta("cor", st)
	# de un blanco a otro barre rápido, pero barre
	var yaw := lerp_angle(float(d.get_meta("yaw", 0.0)), c.torre_yaw if c != null else 0.9 * sin(t * 0.7), minf(1.0, dt * 16.0))
	d.set_meta("yaw", yaw)
	var dir := Vector3(sin(yaw), -0.03, cos(yaw))
	var p := caballo(d._giro, d._k * (1.0 - float(st[0])), st[0], float(st[1]) * (1.0 - float(st[0])), t, d._incl)
	var j := postura(p, d._giro, d._k * (1.0 - float(st[0])), st[0], st[2], dir, st[3], d._incl, t)
	coloca(d.p, p, j)
	var nuevo := not d.has_meta("pelo")
	if nuevo:
		d.set_meta("pelo", pelos())
	var pe: Dictionary = d.get_meta("pelo")
	var pa := (d.p["torso"] as Node3D).get_parent() as Node3D
	var b := pa.global_basis.orthonormalized() if pa != null and pa.is_inside_tree() else Basis()
	var vel: Vector3 = c.vel if c != null else b.z * 10.0 * float(d._k) * (1.0 - float(st[0]))
	for i in (40 if nuevo else 1):          # la primera vez sale ya caído, no tieso
		_peina(pe, p, j, b, vel, dt if not nuevo else 0.025)
	for k: String in PELOS:
		_pinta_pelo(pe[k], (d.p[k] as MeshInstance3D).material_override, k, p, j, b)


## Pone cada pieza en su sitio (nodos: id → MeshInstance3D)
static func coloca(nodos: Dictionary, p: Dictionary, j: Dictionary) -> void:
	for k: String in ["caballo_v", "silla_v"]:
		var mi: MeshInstance3D = nodos[k]
		if not mi.has_meta("listo"):
			mi.set_meta("listo", true)
			mi.custom_aabb = AABB(Vector3(-2.5, -0.8, -3.0), Vector3(5.0, 6.0, 6.0))
	_reparte(nodos, p, j, func(n: Node3D, t: Transform3D) -> void: n.transform = t, func(n: MeshInstance3D) -> Material: return n.material_override)
