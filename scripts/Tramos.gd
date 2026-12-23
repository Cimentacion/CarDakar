class_name Tramos
extends RefCounted
## Zonas especiales a lo largo de la ruta: dunas gigantes, acantilado con salto o puente de piedra,
## montañas con varios caminos, desfiladero y río verde. Todo se calcula en coordenadas de carrera
## (avance por la ruta, lateral), así las paredes y los caminos siguen las curvas de la ruta.

enum { NINGUNO, MEGADUNAS, ACANTILADO, MONTANAS, DESFILADERO, RIO, CUEVA, CRATER, SALTOS, PANTANO, CORNISA, FABRICAS,
	AERODROMO, GASOLINERA, VIA_TREN, OASIS, EOLICO, TORMENTA, VALLE, CIUDAD, TORRE, MONOLITOS }
const Ciudad := preload("res://scripts/Ciudad.gd")
const Gruta := preload("res://scripts/Gruta.gd")
const Torre := preload("res://scripts/Torre.gd")
const Monolitos := preload("res://scripts/Monolitos.gd")
const ENTEROS := [CIUDAD, CUEVA, TORRE]          # biomas modelados de una pieza, cada uno en su recta
const NOMBRES := ["", "DUNAS GIGANTES", "ACANTILADO", "MONTAÑAS", "DESFILADERO", "RÍO VERDE", "GRUTA DE CRISTAL", "CRÁTER", "ZONA DE SALTOS", "PANTANO",
	"CORNISA DEL PRECIPICIO", "FÁBRICAS ABANDONADAS", "AERÓDROMO ABANDONADO", "GASOLINERA", "PASO A NIVEL", "CANTERAS SUBTERRÁNEAS", "PARQUE EÓLICO",
	"TORMENTA DE ARENA", "VALLE VERDE", "CIUDAD AMURALLADA", "LA TORRE", "DESIERTO DE LOS MONOLITOS"]
const LARGOS := [0.0, 680.0, 430.0, 760.0, 660.0, 640.0, 1010.0, 0.0, 580.0, 620.0, 720.0, 1250.0, 760.0, 380.0, 420.0, 1980.0, 720.0, 600.0, 1500.0, 1384.0, 3930.0, 1040.0]
const FUNDIDO := [0.0, 120.0, 90.0, 170.0, 150.0, 130.0, 45.0, 160.0, 90.0, 120.0, 130.0, 90.0, 100.0, 70.0, 80.0, 100.0, 120.0, 90.0, 150.0, 45.0, 45.0, 110.0]
const VIA_V := 8.6             # medio ancho del asfalto en el valle
const RAIL_V := 9.9            # donde van los quitamiedos
var normal_barrera := Vector2.ZERO    # normal del último quitamiedos contra el que se ha chocado
const NIVEL_AGUA := -3.6
const PUENTE_C := 110.0       # puentes de entrada y salida de las canteras
const REPISA_C := 26.0        # repisa de roca delante de cada fachada
const ABISMO := -150.0
const CELDA := 100.0          # rejilla gorda para buscar el punto de ruta más cercano
const ESQ := 16.0             # rejilla fina cacheada (avance, lateral) que se interpola

var ruta: Ruta
var lista: Array = []                   # [{tipo, a0, a1, f, ...}]
var tramo_i := PackedInt32Array()       # tramo de cada muestra de ruta (-1 = desierto normal)
var _celdas := {}
var _esq := {}

var n_monte := FastNoiseLite.new()
var n_monte2 := FastNoiseLite.new()
var n_det := FastNoiseLite.new()
var n_borde := FastNoiseLite.new()

# resultado de la última evaluación (se reutiliza si se pregunta por el mismo punto)
var b_x := INF
var b_z := INF
var b_tipo := NINGUNO
var b_ti := -1
var b_peso := 0.0
var llano := false       # true = altura() sin los monolitos (para apoyarlos)
var b_a := 0.0
var b_l := 0.0
var b_tr: Dictionary = {}
# lo rellena altura()
var b_roca := 0.0       # 0..1 cuánto es roca (paredes, montañas)
var b_verde := 0.0      # 0..1 hierba del río
var b_blanda := -1.0    # blandura forzada (-1 = la normal)
var b_rio := 999.0      # distancia al cauce


func construir(r: Ruta, semilla: int, zonas_mapa: Array = []) -> void:
	ruta = r
	var cfg := [[n_monte, 0.0065], [n_monte2, 0.019], [n_det, 0.09], [n_borde, 0.03]]
	for i in cfg.size():
		var n: FastNoiseLite = cfg[i][0]
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.fractal_type = FastNoiseLite.FRACTAL_NONE
		n.seed = semilla * 7 + 300 + i * 17
		n.frequency = cfg[i][1]
	# rejilla gorda: cada punto de ruta en su celda
	for i in ruta.puntos.size():
		var p := ruta.puntos[i]
		var k := Vector2i(int(floor(p.x / CELDA)), int(floor(p.y / CELDA)))
		if not _celdas.has(k):
			_celdas[k] = PackedInt32Array()
		var arr: PackedInt32Array = _celdas[k]
		arr.append(i)
		_celdas[k] = arr
	# plan: salida limpia y luego las cinco zonas en orden aleatorio, separadas por desierto normal
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla * 31 + 5
	var largo := ruta.largo()
	var a := 340.0 + rng.randf_range(0.0, 60.0)
	var ultimo := -1
	# el cráter lo pone la ruta (es una curva enorme): las demás zonas lo esquivan
	var cr0 := INF
	var cr1 := -INF
	if not r.crater.is_empty():
		cr0 = float(r.crater["a0"]) - 170.0
		cr1 = float(r.crater["a1"]) + 170.0
		var trc := {"tipo": CRATER, "a0": cr0, "a1": cr1, "f": FUNDIDO[CRATER], "c": r.crater["c"], "rr": float(r.crater["rr"])}
		lista.append(trc)
	# la ciudad también va donde la ruta le ha dejado una recta
	var fijos: Array = [[cr0, cr1]]
	if not r.ciudad.is_empty():
		var c0 := float(r.ciudad["a0"])
		var trv := {"tipo": CIUDAD, "a0": c0, "a1": c0 + LARGOS[CIUDAD], "f": FUNDIDO[CIUDAD]}
		Ciudad.preparar(trv, r)
		lista.append(trv)
		fijos.append([c0 - 40.0, c0 + LARGOS[CIUDAD] + 40.0])
	if not r.gruta.is_empty():
		var g0 := float(r.gruta["a0"])
		var trg := {"tipo": CUEVA, "a0": g0, "a1": g0 + LARGOS[CUEVA], "f": FUNDIDO[CUEVA]}
		Gruta.preparar(trg, r)
		lista.append(trg)
		fijos.append([g0 - 40.0, g0 + LARGOS[CUEVA] + 40.0])
	if not r.torre.is_empty():
		var t0 := float(r.torre["a0"])
		var trt := {"tipo": TORRE, "a0": t0, "f": FUNDIDO[TORRE]}
		Torre.preparar(trt, r)
		trt["a1"] = t0 + Torre.LARGO + Torre.ANTES
		lista.append(trt)
		fijos.append([t0 - 40.0, float(trt["a1"]) + 40.0])
	fijos.sort_custom(func(p, q): return p[0] < q[0])
	while a < largo - 300.0:
		var orden: Array = zonas_mapa.duplicate() if not zonas_mapa.is_empty() else [MEGADUNAS, ACANTILADO, MONTANAS, DESFILADERO, RIO, SALTOS, PANTANO]
		if lista.size() == int(not r.crater.is_empty()) and posmod(semilla * 31 + 7, 100) < 45 and OS.get_environment("PYC_ZONA1") == "":
			orden.push_front(MONOLITOS)          # muchas veces, lo primero
		while orden.has(CUEVA):
			orden.erase(CUEVA)          # la gruta la coloca la ruta, en su recta
		for i in range(orden.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var tmp = orden[i]
			orden[i] = orden[j]
			orden[j] = tmp
		if orden[0] == ultimo:
			orden.push_back(orden.pop_front())
		if OS.get_environment("PYC_ZONA1") != "" and not OS.get_environment("PYC_ZONA1") in ["19", "6", "20"] and lista.size() < 2:   # TODO-TESTEO
			orden.push_front(int(OS.get_environment("PYC_ZONA1")))
		var cabe := false
		for t: int in orden:
			var L: float = LARGOS[t] * rng.randf_range(0.92, 1.12)
			for fj: Array in fijos:
				if a + L > float(fj[0]) - 60.0 and a < float(fj[1]) + 60.0:
					a = float(fj[1]) + rng.randf_range(130.0, 200.0)
			if a + L > largo - 120.0:
				continue
			cabe = true
			var tr := {"tipo": t, "a0": a, "a1": a + L, "f": FUNDIDO[t]}
			_extra(tr, rng)
			lista.append(tr)
			ultimo = t
			a += L + rng.randf_range(130.0, 240.0)
		if a >= largo - 300.0 or not cabe:
			break
	tramo_i.resize(ruta.puntos.size())
	tramo_i.fill(-1)
	for ti in lista.size():
		var tr: Dictionary = lista[ti]
		for i in range(ruta.indice(tr["a0"]), ruta.indice(tr["a1"]) + 1):
			tramo_i[i] = ti


func _extra(tr: Dictionary, rng: RandomNumberGenerator) -> void:
	var L: float = tr["a1"] - tr["a0"]
	match int(tr["tipo"]):
		MEGADUNAS:
			# dunas estrella enormes: unas en mitad de la ruta (súbela o rodéala), otras a un lado
			var domos: Array = []
			var a: float = tr["a0"] + 120.0
			var lados := [0.0, 40.0, -40.0, 0.0, 58.0, -58.0]
			var k := rng.randi() % lados.size()
			while a < tr["a1"] - 110.0:
				var lc: float = lados[k % lados.size()] + rng.randf_range(-8.0, 8.0)
				k += 1 + rng.randi() % 2
				var rl := minf(rng.randf_range(85.0, 110.0), (138.0 - absf(lc)) / 1.2 - 6.0)
				rl = maxf(rl, 60.0)
				var ra := rng.randf_range(100.0, 130.0)
				var alto := rng.randf_range(26.0, 44.0) * clampf(rl / 95.0, 0.7, 1.0)
				domos.append(PackedFloat32Array([a, lc, ra, rl, alto, rng.randf() * TAU]))
				a += ra * rng.randf_range(1.15, 1.45)
			tr["domos"] = domos
		ACANTILADO:
			tr["ac"] = tr["a0"] + L * 0.56
			tr["ancho"] = rng.randf_range(30.0, 36.0)
			tr["prof"] = rng.randf_range(24.0, 30.0)
			tr["caida"] = 3.0
			tr["sesgo"] = rng.randf_range(-0.22, 0.22)
			tr["lado"] = 1.0 if rng.randf() < 0.5 else -1.0      # lado del puente; por el otro la grieta se acaba
			tr["lp"] = tr["lado"] * rng.randf_range(34.0, 42.0)
		MONTANAS:
			tr["alto"] = rng.randf_range(22.0, 38.0)           # puerto que sube el camino
			tr["monte"] = rng.randf_range(80.0, 130.0)
			tr["amp1"] = rng.randf_range(55.0, 80.0) * (1.0 if rng.randf() < 0.5 else -1.0)
			tr["ciclos1"] = rng.randf_range(0.8, 1.2)
			tr["f1"] = rng.randf() * TAU
			tr["amp2"] = rng.randf_range(70.0, 100.0)
			tr["f2"] = rng.randf() * TAU
		DESFILADERO:
			tr["alto"] = rng.randf_range(85.0, 115.0)
			tr["ancho"] = rng.randf_range(19.0, 25.0)
		MONOLITOS:
			Monolitos.preparar(tr, ruta, rng)
		CORNISA:
			tr["lado"] = 1.0 if rng.randf() < 0.5 else -1.0     # lado del precipicio
			tr["amp"] = rng.randf_range(18.0, 28.0)
			tr["ciclos"] = rng.randf_range(2.0, 3.0)
			tr["fase"] = rng.randf() * TAU
			tr["ancho"] = rng.randf_range(15.0, 19.0)
			tr["alto"] = rng.randf_range(55.0, 80.0)
			tr["prof"] = rng.randf_range(60.0, 75.0)
			var rails: Array = []
			var ar: float = float(tr["a0"]) + FUNDIDO[CORNISA]
			while ar < float(tr["a1"]) - FUNDIDO[CORNISA]:
				var lr := rng.randf_range(40.0, 90.0)
				rails.append([ar, ar + lr])
				ar += lr + rng.randf_range(6.0, 16.0)
			tr["rails"] = rails
		FABRICAS:
			# polígono industrial en cuadrícula: calle principal, dos paralelas a cada lado y transversales.
			# Las manzanas se llenan de naves, almacenes altos y fábricas con chimeneas
			var calles := [[-10.5, 10.5], [40.0, 52.0], [-52.0, -40.0], [86.0, 98.0], [-98.0, -86.0]]
			tr["calles"] = calles
			var cruces: Array = []
			var ac0: float = float(tr["a0"]) + FUNDIDO[FABRICAS] + 20.0
			while ac0 < float(tr["a1"]) - FUNDIDO[FABRICAS] - 40.0:
				cruces.append([ac0, ac0 + 12.0])
				ac0 += rng.randf_range(105.0, 150.0)
			tr["cruces"] = cruces
			var manzanas_l := [[13.5, 37.5], [55.0, 83.0], [101.0, 138.0]]
			var naves: Array = []
			var limites: Array = [float(tr["a0"]) + 50.0]
			for cr in cruces:
				limites.append(float(cr[0]) - 3.0)
				limites.append(float(cr[1]) + 3.0)
			limites.append(float(tr["a1"]) - 50.0)
			var i := 0
			while i + 1 < limites.size():
				var ma0: float = limites[i]
				var ma1: float = limites[i + 1]
				i += 2
				if ma1 - ma0 < 20.0:
					continue
				for lado in [-1.0, 1.0]:
					for mz in manzanas_l:
						var an := ma0
						while an < ma1 - 16.0:
							var largo := minf(rng.randf_range(20.0, 46.0), ma1 - an - 2.0)
							if largo < 14.0:
								break
							var lc0: float = mz[0]
							var lc1: float = mz[1]
							# a veces una nave ocupa toda la manzana a lo ancho, a veces dos
							var trozos := [[lc0, lc1]] if rng.randf() < 0.55 else [[lc0, (lc0 + lc1) * 0.5 - 2.5], [(lc0 + lc1) * 0.5 + 2.5, lc1]]
							for tz in trozos:
								if rng.randf() < 0.9:
									var anch: float = float(tz[1]) - float(tz[0])
									var alto_n := rng.randf_range(9.0, 16.0)
									var fabrica := rng.randf() < 0.3
									if rng.randf() < 0.35:
										alto_n = rng.randf_range(17.0, 26.0)     # almacén alto
									naves.append({"a": an + largo * 0.5, "l": lado * (float(tz[0]) + anch * 0.5), "la": largo, "an": anch,
										"alto": alto_n, "cruza": false, "chimenea": fabrica, "tono": rng.randf(), "cumbrera_a": false})
							an += largo + rng.randf_range(4.0, 9.0)
				# almacén que cruza la calle principal de vez en cuando
				if rng.randf() < 0.35 and ma1 - ma0 > 50.0:
					var ax := rng.randf_range(ma0 + 10.0, ma1 - 40.0)
					naves.append({"a": ax + 14.0, "l": 0.0, "la": 28.0, "an": 26.0, "alto": 11.0, "cruza": true,
						"chimenea": false, "tono": rng.randf(), "cumbrera_a": false})
			tr["naves"] = naves
			var cubos := {}
			for k2 in naves.size():
				var nv: Dictionary = naves[k2]
				var k0 := int(floor((float(nv["a"]) - float(nv["la"]) * 0.5 - 4.0) / 20.0))
				var k1 := int(floor((float(nv["a"]) + float(nv["la"]) * 0.5 + 4.0) / 20.0))
				for k in range(k0, k1 + 1):
					if not cubos.has(k):
						cubos[k] = []
					cubos[k].append(k2)
			tr["cubos"] = cubos
		AERODROMO:
			tr["lado"] = 1.0 if rng.randf() < 0.5 else -1.0
			tr["rampa"] = float(tr["a1"]) - FUNDIDO[AERODROMO] - 70.0     # rampa gigante al final de la pista
		GASOLINERA:
			tr["lado"] = 1.0 if rng.randf() < 0.5 else -1.0
			tr["ac"] = (float(tr["a0"]) + float(tr["a1"])) * 0.5
			tr["lc"] = float(tr["lado"]) * 19.0                            # centro de los surtidores
		VIA_TREN:
			tr["ac"] = (float(tr["a0"]) + float(tr["a1"])) * 0.5
			tr["periodo"] = rng.randf_range(18.0, 26.0)
			tr["vel"] = rng.randf_range(28.0, 36.0)
			tr["vagones"] = rng.randi_range(4, 8)
			tr["fase"] = rng.randf() * 30.0
			tr["sentido"] = 1.0 if rng.randf() < 0.5 else -1.0
		OASIS:
			# canteras subterráneas: naves de 20 m excavadas en arenisca, separadas por muros con huecos
			# tierra · puente · repisa · roca de 1500 m · repisa · puente · tierra; a los lados, abismo
			var P0: float = float(tr["a0"]) + FUNDIDO[OASIS]
			var P1: float = float(tr["a1"]) - FUNDIDO[OASIS]
			var R0 := P0 + PUENTE_C
			var R1 := P1 - PUENTE_C
			var A0 := R0 + REPISA_C
			var A1 := R1 - REPISA_C
			tr["P0"] = P0
			tr["P1"] = P1
			tr["R0"] = R0
			tr["R1"] = R1
			var bloques: Array = []        # [a0, a1, l0, l1] rocas macizas (huella en el suelo)
			# filas de muros: [l0, l1]; la nave central va de -13 a 13
			var filas: Array = []
			for lado in [-1.0, 1.0]:
				var e1 := 13.0
				var e2 := e1 + rng.randf_range(5.0, 7.0)
				var e3 := e2 + rng.randf_range(14.0, 18.0)
				var e4 := e3 + rng.randf_range(5.0, 7.0)
				var e5 := e4 + rng.randf_range(13.0, 17.0)
				filas.append([minf(lado * e1, lado * e2), maxf(lado * e1, lado * e2), lado, 0])
				filas.append([minf(lado * e3, lado * e4), maxf(lado * e3, lado * e4), lado, 1])
				tr["borde_%d" % int(lado)] = lado * e5
				bloques.append([A0, A1, minf(lado * e5, lado * (e5 + 6.0)), maxf(lado * e5, lado * (e5 + 6.0))])
				# muros transversales a medias en la nave lateral (rompen la línea recta)
				var at := A0 + rng.randf_range(40.0, 80.0)
				while at < A1 - 40.0:
					var media := rng.randf() < 0.5
					var l_a := e2 if media else e3 - 9.0
					var l_b := e2 + 8.0 if media else e3
					bloques.append([at, at + rng.randf_range(5.0, 8.0), minf(lado * l_a, lado * l_b), maxf(lado * l_a, lado * l_b)])
					at += rng.randf_range(60.0, 110.0)
			# solo hay un arco de entrada (y otro de salida): los primeros y los últimos 45 m son roca maciza salvo la nave central
			for lado in [-1.0, 1.0]:
				var e5b := absf(float(tr["borde_%d" % int(lado)]))
				bloques.append([A0, A0 + 45.0, minf(lado * 13.0, lado * e5b), maxf(lado * 13.0, lado * e5b), true])
				bloques.append([A1 - 45.0, A1, minf(lado * 13.0, lado * e5b), maxf(lado * 13.0, lado * e5b), true])
			for fl in filas:
				var a := A0 + 45.0
				while a < A1 - 46.0:
					var largo := rng.randf_range(26.0, 48.0)
					var fin := minf(a + largo, A1 - 45.0)
					if A1 - 45.0 - fin < 20.0:
						fin = A1 - 45.0
					bloques.append([a, fin, fl[0], fl[1]])
					a = fin + rng.randf_range(9.0, 14.0)
			tr["bloques"] = bloques
			tr["A0"] = A0
			tr["A1"] = A1
			# pozos de luz en las naves laterales (agujero en el techo)
			var pozos: Array = []
			for k in 4:
				var lado2 := -1.0 if k % 2 == 0 else 1.0
				var ap := lerpf(A0, A1, (k + 0.5) / 4.0 + rng.randf_range(-0.06, 0.06))
				# en medio de la nave lateral (entre la primera y la segunda fila de muros)
				var f1: Array = filas[0 if k % 2 == 0 else 2]
				var f2: Array = filas[1 if k % 2 == 0 else 3]
				var lc := (absf(float(f1[0] if lado2 < 0 else f1[1])) + absf(float(f2[1] if lado2 < 0 else f2[0]))) * 0.5
				pozos.append([ap, lado2 * lc])
			tr["pozos"] = pozos
		EOLICO:
			var molinos: Array = []
			var am: float = float(tr["a0"]) + FUNDIDO[EOLICO]
			while am < float(tr["a1"]) - FUNDIDO[EOLICO]:
				for lado in [-1.0, 1.0]:
					if rng.randf() < 0.8:
						molinos.append([am + rng.randf_range(-15.0, 15.0), lado * rng.randf_range(38.0, 120.0), rng.randf_range(0.0, TAU), rng.randf_range(0.8, 1.3)])
				am += rng.randf_range(55.0, 90.0)
			tr["molinos"] = molinos
			tr["fase"] = rng.randf() * TAU
		VALLE:
			tr["f1"] = rng.randf() * TAU
			tr["f2"] = rng.randf() * TAU
			var li := 1.0 if rng.randf() < 0.5 else -1.0
			# [avance, lateral] de la iglesia (en su loma, cerca de la carretera) y de los caseríos y rebaños
			tr["iglesia"] = [float(tr["a0"]) + L * rng.randf_range(0.36, 0.46), li * rng.randf_range(47.0, 53.0)]
			tr["casas"] = [[float(tr["a0"]) + L * rng.randf_range(0.6, 0.66), -li * rng.randf_range(44.0, 56.0)], [float(tr["a0"]) + L * rng.randf_range(0.76, 0.82), li * rng.randf_range(42.0, 54.0)]]
			tr["vacas"] = [[float(tr["a0"]) + L * rng.randf_range(0.22, 0.28), -li * rng.randf_range(26.0, 34.0)], [float(tr["a0"]) + L * rng.randf_range(0.5, 0.56), li * rng.randf_range(26.0, 34.0)], [float(tr["a0"]) + L * rng.randf_range(0.68, 0.74), li * rng.randf_range(26.0, 34.0)]]
			tr["balas"] = [[float(tr["a0"]) + L * rng.randf_range(0.3, 0.34), li * rng.randf_range(26.0, 34.0)], [float(tr["a0"]) + L * rng.randf_range(0.84, 0.87), -li * rng.randf_range(24.0, 34.0)]]
		TORMENTA:
			tr["ac"] = (float(tr["a0"]) + float(tr["a1"])) * 0.5
			tr["amp"] = rng.randf_range(90.0, 130.0)
			tr["periodo"] = rng.randf_range(14.0, 22.0)
			tr["fase"] = rng.randf() * TAU
			tr["radio"] = rng.randf_range(32.0, 42.0)
		SALTOS:
			tr["periodo"] = rng.randf_range(44.0, 56.0)
			tr["rampa"] = rng.randf_range(3.2, 4.4)
			tr["pared"] = rng.randf_range(24.0, 36.0)
		PANTANO:
			tr["cauce"] = 150.0
		RIO:
			tr["amp"] = rng.randf_range(48.0, 66.0)
			tr["ciclos"] = rng.randf_range(1.0, 1.5)
			tr["fase"] = rng.randf() * TAU
			tr["cauce"] = rng.randf_range(13.0, 17.0)


# ------------------------------------------------------------------ coordenadas de carrera

## (avance, lateral) de un punto cualquiera, interpolando una rejilla de 16 m que se va cacheando
func rc(x: float, z: float) -> Vector2:
	var fx := x / ESQ
	var fz := z / ESQ
	var ix := int(floor(fx))
	var iz := int(floor(fz))
	var tx := fx - ix
	var tz := fz - iz
	var a := _esquina(ix, iz)
	var b := _esquina(ix + 1, iz)
	var c := _esquina(ix, iz + 1)
	var d := _esquina(ix + 1, iz + 1)
	return a.lerp(b, tx).lerp(c.lerp(d, tx), tz)


func _esquina(ix: int, iz: int) -> Vector2:
	var k := Vector2i(ix, iz)
	var v = _esq.get(k)
	if v != null:
		return v
	var r := _proyectar(ix * ESQ, iz * ESQ)
	_esq[k] = r
	return r


func _proyectar(x: float, z: float) -> Vector2:
	var q := Vector2(x, z)
	var cx := int(floor(x / CELDA))
	var cz := int(floor(z / CELDA))
	var mejor := -1
	var dmin := INF
	for r in 70:
		if mejor >= 0 and (r - 1) * CELDA > sqrt(dmin):
			break
		for ox in range(-r, r + 1):
			for oz in range(-r, r + 1):
				if maxi(absi(ox), absi(oz)) != r:
					continue
				var arr = _celdas.get(Vector2i(cx + ox, cz + oz))
				if arr == null:
					continue
				for i in arr:
					var d2 := q.distance_squared_to(ruta.puntos[i])
					if d2 < dmin:
						dmin = d2
						mejor = i
	if mejor < 0:
		return Vector2(0.0, 999.0)
	var t := ruta.dirs[mejor]
	var rel := q - ruta.puntos[mejor]
	return Vector2(mejor * Ruta.PASO + rel.dot(t), rel.dot(Vector2(t.y, -t.x)))


## Qué tramo toca en (x, z) y con cuánto peso (fundido en las entradas y salidas)
func evaluar(x: float, z: float) -> void:
	if x == b_x and z == b_z:
		return
	b_x = x
	b_z = z
	if lista.is_empty():
		b_ti = -1
		b_tipo = NINGUNO
		b_peso = 0.0
		return
	var p := rc(x, z)
	b_a = p.x
	b_l = p.y
	var ti := tramo_i[clampi(int(p.x / Ruta.PASO), 0, tramo_i.size() - 1)]
	b_ti = ti
	if ti < 0:
		b_tipo = NINGUNO
		b_peso = 0.0
		return
	b_tr = lista[ti]
	b_tipo = b_tr["tipo"]
	var a0: float = b_tr["a0"]
	var a1: float = b_tr["a1"]
	var f: float = b_tr["f"]
	b_peso = smoothstep(a0, a0 + f, p.x) * (1.0 - smoothstep(a1 - f, a1, p.x))


func tramo_en(av: float) -> Dictionary:
	if lista.is_empty():
		return {}
	var ti := tramo_i[clampi(int(av / Ruta.PASO), 0, tramo_i.size() - 1)]
	return {} if ti < 0 else lista[ti]


# ------------------------------------------------------------------ alturas

## Altura del tramo en (x, z) partiendo de la del desierto normal. Llamar después de evaluar().
func altura(x: float, z: float, h: float) -> float:
	b_roca = 0.0
	b_verde = 0.0
	b_blanda = -1.0
	b_rio = 999.0
	if b_peso <= 0.0:
		return h
	var w := b_peso
	var a := b_a
	var l := b_l
	var tr := b_tr
	match b_tipo:
		MEGADUNAS:
			var m := 0.0
			for d: PackedFloat32Array in tr["domos"]:
				var da := a - d[0]
				var dl := l - d[1]
				# barlovento largo y suave detrás, cara de avalancha corta y empinada delante
				var ra := d[2] * (1.2 if da < 0.0 else 0.8)
				var u := da / ra
				var v := dl / d[3]
				var r2 := u * u + v * v
				if r2 >= 1.9:
					continue
				var ang := atan2(v, u)
				var brazos := 1.0 + 0.2 * cos(3.0 * ang + d[5]) + 0.08 * n_borde.get_noise_2d(x, z)
				var rr := sqrt(r2) / brazos
				if rr >= 1.0:
					continue
				var s := 1.0 - rr * rr
				var hh := d[4] * s * s
				# cresta afilada arriba
				hh += d[4] * 0.12 * pow(maxf(0.0, 1.0 - rr * 2.2), 1.5)
				m = maxf(m, hh)
			b_blanda = 0.92
			return h + m * w
		ACANTILADO:
			var hw: float = tr["ancho"] * 0.5 + n_borde.get_noise_1d(l * 0.6) * 2.5
			var d := a - (float(tr["ac"]) + l * float(tr["sesgo"]))
			var meseta := n_det.get_noise_2d(x, z) * 0.25 - float(tr["caida"]) * smoothstep(-hw, hw, d)
			# la grieta: honda en el centro, por un lado el fondo sube y acaba saliendo a la meseta
			var salida := -float(tr["lado"])
			var prof: float = tr["prof"] * (1.0 - smoothstep(35.0, 125.0, l * salida))
			var hueco := 1.0 - smoothstep(hw - 3.5, hw, absf(d))
			var fondo := hueco * prof
			# duna-rampa en la ruta justo antes del borde
			var rampa := 0.0
			var dr := d + hw
			if dr > -28.0 and dr < 0.5:
				var t := clampf((dr + 28.0) / 28.0, 0.0, 1.0)
				rampa = 3.8 * pow(t, 1.7) * (1.0 - smoothstep(6.0, 11.0, absf(l)))
			var hc := meseta - fondo + rampa
			b_roca = hueco * clampf(prof / 6.0, 0.0, 1.0)
			b_blanda = 0.55 if rampa > 0.3 else (0.45 if hueco > 0.9 else 0.06)
			return lerpf(h, hc, w)
		MONTANAS:
			var k := clampf((a - float(tr["a0"])) / (float(tr["a1"]) - float(tr["a0"])), 0.0, 1.0)
			var subida := float(tr["alto"]) * sin(PI * k)
			var l1 := float(tr["amp1"]) * sin(TAU * k * float(tr["ciclos1"]) + float(tr["f1"]))
			var l2 := -signf(float(tr["amp1"])) * float(tr["amp2"]) * (0.55 + 0.45 * sin(TAU * k * 0.7 + float(tr["f2"])))
			var dp := minf(absf(l), minf(absf(l - l1), absf(l - l2)))
			var mascara := smoothstep(9.0, 60.0, dp)
			# macizos con faldas suaves; las crestas (y los barrancos) solo en lo alto, retorcidas
			var wx := x + n_borde.get_noise_2d(x * 0.5, z * 0.5) * 40.0
			var wz := z + n_borde.get_noise_2d(z * 0.5 + 50.0, x * 0.5) * 40.0
			var masa := clampf(n_monte.get_noise_2d(wx * 0.6, wz * 0.6) * 0.6 + 0.55, 0.0, 1.0)
			masa = masa * masa * (3.0 - 2.0 * masa)
			var cresta := 1.0 - absf(n_monte2.get_noise_2d(wx, wz))
			cresta = cresta * cresta
			var barranco := absf(n_monte.get_noise_2d(wx * 2.6, wz * 2.6))
			var monte := float(tr["monte"]) * pow(mascara, 1.4) * (0.62 * masa + 0.38 * cresta * masa * masa) * (0.8 + 0.2 * barranco)
			monte += n_borde.get_noise_2d(x * 1.7, z * 1.7) * 2.5 * mascara
			var hm := subida + monte + n_det.get_noise_2d(x, z) * 0.3
			b_roca = smoothstep(0.06, 0.32, mascara)
			b_blanda = lerpf(0.04, 0.2, mascara)
			return lerpf(h, hm, w)
		DESFILADERO:
			var media: float = tr["ancho"] + 6.0 * n_monte.get_noise_1d(a * 0.9) + 3.0 * n_monte2.get_noise_2d(x, z)
			var dl := absf(l) - media
			var s := clampf(dl / 17.0, 0.0, 1.0)
			# paredes con repisas (estratos)
			var t5 := s * 5.0
			var terr: float = (floorf(t5) + smoothstep(0.5, 1.0, t5 - floorf(t5))) / 5.0
			if s >= 1.0:
				terr = 1.0
			var alto: float = tr["alto"] * (0.85 + 0.2 * n_monte.get_noise_2d(x * 0.7, z * 0.7))
			var suelo := n_det.get_noise_2d(x, z) * 0.2 + n_monte2.get_noise_2d(x * 0.3, z * 0.3) * 0.8
			var hc := suelo + terr * alto + maxf(0.0, dl - 17.0) * 0.08 * (1.0 + n_monte2.get_noise_2d(x, z))
			b_roca = smoothstep(0.0, 0.15, s)
			b_blanda = 0.12
			return lerpf(h, hc, w)
		RIO:
			var k := (a - float(tr["a0"])) / (float(tr["a1"]) - float(tr["a0"]))
			var lr := rio_lateral(tr, a)
			var dr := absf(l - lr)
			b_rio = dr
			var cauce: float = tr["cauce"] * 0.5 + n_borde.get_noise_2d(x, z) * 1.5
			var valle := -2.9 + n_monte2.get_noise_2d(x, z) * 0.4 + n_det.get_noise_2d(x, z) * 0.1
			var hv := lerpf(valle, maxf(h, valle), smoothstep(35.0, 150.0, dr))
			hv -= 2.3 * (1.0 - smoothstep(cauce - 2.5, cauce + 3.0, dr))
			b_verde = (1.0 - smoothstep(cauce + 2.0, 75.0 + 25.0 * n_monte.get_noise_2d(x, z), dr)) * smoothstep(cauce - 1.0, cauce + 2.5, dr)
			b_blanda = 0.1 + 0.4 * (1.0 - b_verde)
			k = k
			return lerpf(h, hv, w)
		CUEVA:
			var zg := a - float(tr["M"])
			var bajo := Gruta.bajo_techo(zg, l)
			b_roca = 0.95 if zg > -4.0 and zg < Gruta.Z_BOCA + 4.0 and not bajo else (0.0 if absf(l) < 60.0 else 0.4)
			b_blanda = 0.02 if zg > -6.0 and zg < Gruta.Z_BOCA + 6.0 else 0.12
			b_rio = 99.0
			return Gruta.altura(zg, l, h)
		MONOLITOS:
			# arena roja casi llana con lomas largas; de ella salen las laderas y las paredes
			var hm := h * 0.22 + n_monte.get_noise_2d(x * 0.45, z * 0.45) * 2.6 + n_monte2.get_noise_2d(x * 0.8, z * 0.8) * 0.7 + 1.0
			var base := lerpf(h, hm, w)
			b_blanda = 0.16
			b_verde = 0.0
			if llano:
				return base
			var re := Monolitos.relieve(tr, x, z)
			b_roca = clampf(re.x * 0.12 + re.y * 0.1, 0.0, 0.95)
			return base + re.x + re.y
		TORRE:
			var zt := a - float(tr["M"])
			var ht := Torre.terreno(tr, x, z, h)
			b_roca = ht.y
			b_blanda = 0.14 if ht.z > 0.1 else 0.06
			var bulto := n_monte.get_noise_2d(x * 0.9, z * 0.9) * 13.0 + n_monte2.get_noise_2d(x * 0.8, z * 0.8) * 4.0 if ht.z > 0.0 else 0.0
			return lerpf(h, ht.x + bulto * ht.z, w)
		CRATER:
			# cráter de 1000 m: fondo hundido, pared interior larga (por donde va la ruta) y borde que sobresale
			var c: Vector2 = tr["c"]
			var d := Vector2(x, z).distance_to(c) + n_borde.get_noise_2d(x * 0.3, z * 0.3) * 18.0
			var t1 := clampf((d - 200.0) / 310.0, 0.0, 1.0)
			var pared := -42.0 + 66.0 * t1 * t1 * (3.0 - 2.0 * t1)
			var fuera := 24.0 * (1.0 - smoothstep(510.0, 660.0, d))
			var hc2 := pared if d < 510.0 else fuera
			hc2 += n_monte.get_noise_2d(x * 0.8, z * 0.8) * 2.5 + n_det.get_noise_2d(x, z) * 0.3
			b_roca = smoothstep(440.0, 510.0, d) * (1.0 - smoothstep(540.0, 600.0, d)) * 0.9 + smoothstep(0.25, 0.45, t1 * (1.0 - t1) * 1.6) * 0.25
			b_blanda = 0.22
			return lerpf(h, hc2, w)
		SALTOS:
			# rampas cortas una detrás de otra (cada una acaba en un cortado de 3-4 m) entre paredes de roca
			var per: float = tr["periodo"]
			var u := fposmod(a - float(tr["a0"]), per) / per
			var rampa: float = tr["rampa"] * (pow(u / 0.78, 1.7) if u < 0.78 else 1.0 - smoothstep(0.78, 0.83, u))
			rampa *= 1.0 - smoothstep(46.0, 60.0, absf(l))
			var pared2: float = tr["pared"] * smoothstep(64.0, 78.0, absf(l) + n_borde.get_noise_2d(x * 1.3, z * 1.3) * 9.0)
			pared2 *= 0.7 + 0.5 * absf(n_monte2.get_noise_2d(x * 1.4, z * 1.4))
			var hs := n_det.get_noise_2d(x, z) * 0.3 + rampa + pared2
			b_roca = smoothstep(62.0, 72.0, absf(l)) * 0.9
			b_blanda = 0.3 if rampa > 0.2 else 0.18
			return lerpf(h, hs, w)
		CORNISA:
			# repisa estrecha y sinuosa: a un lado el foso mortal, al otro una montaña enorme
			var c := centro_cornisa(tr, a)
			var d := (l - c) * float(tr["lado"])     # >0 hacia el precipicio
			var u := clampf((a - float(tr["a0"])) / (float(tr["a1"]) - float(tr["a0"])), 0.0, 1.0)
			var hl := 10.0 * sin(u * PI) + n_det.get_noise_2d(x, z) * 0.15
			var media: float = tr["ancho"] * 0.5
			var hc3 := hl
			if d > media:
				# barranco: si caes, sigues por abajo hasta que el fondo vuelve a subir al acabar la zona
				var env := pow(sin(u * PI), 0.6)
				var d2 := d - media
				var fondo: float = float(tr["prof"]) * env
				hc3 = hl - fondo * smoothstep(0.0, 6.0, d2) + fondo * 0.8 * smoothstep(38.0, 62.0, d2)
				hc3 += n_monte.get_noise_2d(x, z) * 2.0 * smoothstep(6.0, 14.0, d2)
				b_roca = 0.95 if d2 < 8.0 or d2 > 36.0 else 0.4
			elif d < -media:
				var subida := smoothstep(-media, -media - 12.0, d)
				hc3 = hl + float(tr["alto"]) * subida * (0.8 + 0.4 * absf(n_monte2.get_noise_2d(x * 0.8, z * 0.8))) + n_monte.get_noise_2d(x * 2.0, z * 2.0) * 6.0 * subida
				b_roca = clampf(subida * 1.4, 0.0, 0.95)
			else:
				b_roca = 0.15
			b_blanda = 0.05
			return lerpf(h, hc3, w)
		FABRICAS:
			# polígono industrial: suelo de hormigón llano; bajo cada nave el suelo sube (es lo que choca)
			var hf := 0.25 + n_det.get_noise_2d(x * 0.4, z * 0.4) * 0.05
			b_roca = 0.0
			b_blanda = 0.02
			# llano del todo 40 m antes de la primera nave, y en todo el ancho del polígono (las dunas no asoman)
			var wf := smoothstep(0.0, 40.0, minf(a - float(tr["a0"]), float(tr["a1"]) - a))
			wf *= 1.0 - smoothstep(160.0, 210.0, absf(l))
			return lerpf(h, hf, wf)
		AERODROMO:
			# llano para la pista y, al final, una rampa enorme de 10 m para saltar
			var ha := 0.3 + n_det.get_noise_2d(x * 0.3, z * 0.3) * 0.05
			var ra: float = tr["rampa"]
			if a > ra - 70.0 and a < ra and absf(l) < 26.0:
				var kr := (a - (ra - 70.0)) / 70.0
				ha += 10.0 * kr * kr * (1.0 - smoothstep(20.0, 26.0, absf(l)))
			b_roca = 0.0
			b_blanda = 0.05
			var wa := smoothstep(0.0, 35.0, minf(a - float(tr["a0"]), float(tr["a1"]) - a)) * (1.0 - smoothstep(140.0, 190.0, absf(l)))
			return lerpf(h, ha, wa)
		GASOLINERA, VIA_TREN:
			var hg := 0.3 + n_det.get_noise_2d(x * 0.3, z * 0.3) * 0.05
			if int(tr["tipo"]) == VIA_TREN:
				hg += 0.5 * (1.0 - smoothstep(3.0, 8.0, absf(a - float(tr["ac"]))))    # terraplén de la vía
			b_roca = 0.0
			b_blanda = 0.1
			return lerpf(h, hg, w * (1.0 - smoothstep(90.0, 150.0, absf(l))))
		OASIS:
			# suelo llano en toda la cantera y la explanada de la entrada
			b_roca = 0.0
			b_blanda = 0.15
			b_verde = 0.0
			var P0: float = tr["P0"]
			var P1: float = tr["P1"]
			if a < P0 or a > P1:
				# tierra firme: explanada llana hasta el borde del abismo
				return lerpf(h, 0.3, w * (1.0 - smoothstep(25.0, 70.0, absf(l))))
			var bi: float = tr["borde_-1"]
			var bd: float = tr["borde_1"]
			var solido := false
			if (a >= float(tr["R0"]) and a < float(tr["A0"]) + 8.0) or (a > float(tr["A1"]) - 8.0 and a <= float(tr["R1"])):
				solido = absf(l) <= 22.0
			elif a < float(tr["A0"]) + 45.0 or a > float(tr["A1"]) - 45.0:
				solido = absf(l) <= 13.0
			elif a >= float(tr["A0"]) and a <= float(tr["A1"]):
				solido = l >= bi - 3.5 and l <= bd + 3.5
			if solido:
				return 0.3
			b_roca = 1.0
			return ABISMO + n_det.get_noise_2d(x * 0.3, z * 0.3) * 8.0
		EOLICO:
			# lomas suaves con hierba seca
			var he := h * 0.35 + n_monte.get_noise_2d(x * 0.5, z * 0.5) * 3.0 + 1.0
			b_verde = 0.25
			b_roca = 0.0
			b_blanda = 0.2
			return lerpf(h, he, w)
		TORMENTA:
			return h
		CIUDAD:
			var zc := a - float(tr["M"])
			b_roca = 0.9 if zc > 636.0 and zc < 1230.0 else 0.0
			b_blanda = 0.02 if zc > -20.0 else 0.12
			return Ciudad.altura(zc, l, h)
		VALLE:
			var al := absf(l)
			var hr := rasante_valle(tr, a)
			var loma := 0.0
			if al > 9.5:
				var m := n_monte.get_noise_2d(x * 0.62, z * 0.62) * 0.5 + 0.5
				var m2 := n_monte2.get_noise_2d(x * 0.55, z * 0.55)
				loma = (3.0 + 56.0 * pow(m, 1.35)) * smoothstep(18.0, 175.0, al) + (m2 + 0.35) * 7.0 * smoothstep(15.0, 70.0, al)
				# la iglesia tiene su propia loma, redonda y despejada; las casas, un llano
				var ig: Array = tr["iglesia"]
				var di := Vector2(a - float(ig[0]), l - float(ig[1])).length()
				if di < 95.0:
					loma = lerpf(loma, 12.0 * (1.0 - pow(minf(di, 85.0) / 95.0, 2.0)) * smoothstep(12.0, 38.0, al), smoothstep(95.0, 45.0, di))
				for ca: Array in tr["casas"]:
					var dc := Vector2(a - float(ca[0]), l - float(ca[1])).length()
					if dc < 40.0:
						loma = lerpf(loma, 3.0 * smoothstep(12.0, 40.0, al), smoothstep(40.0, 18.0, dc))
				loma -= 0.7 * smoothstep(10.2, 12.5, al) * (1.0 - smoothstep(13.0, 19.0, al))      # cuneta
			b_verde = 1.0
			b_roca = 0.0
			b_blanda = 0.0 if al < 9.7 else 0.1
			# la carretera ya está llana cuando empieza el asfalto (las dunas de los lados se funden más despacio)
			var wc := smoothstep(0.0, 55.0, a - float(tr["a0"])) * (1.0 - smoothstep(-55.0, 0.0, a - float(tr["a1"])))
			return lerpf(h, hr + loma, lerpf(maxf(wc, w), w, smoothstep(12.0, 46.0, al)))
		PANTANO:
			# llano encharcado: barro, charcos y matas (el agua es una lámina al nivel del agua)
			var charco := n_monte.get_noise_2d(x * 1.8, z * 1.8) * 1.4 + n_borde.get_noise_2d(x * 4.0, z * 4.0) * 0.4
			var hp := NIVEL_AGUA + 0.35 + charco
			hp = lerpf(hp, maxf(hp, NIVEL_AGUA + 0.15), 1.0 - smoothstep(4.0, 10.0, absf(l)))   # el camino, casi seco
			b_verde = clampf(n_monte2.get_noise_2d(x * 2.2, z * 2.2) * 1.6 + 0.2, 0.0, 1.0) * smoothstep(5.0, 14.0, absf(l))
			b_blanda = 0.97
			b_rio = 0.0
			return lerpf(h, hp, w)
	return h


## Altura de la carretera del valle: sube y baja con las lomas
func rasante_valle(tr: Dictionary, a: float) -> float:
	var d := a - float(tr["a0"])
	return 2.0 + 6.5 * sin(d / 92.0 + float(tr["f1"])) + 2.2 * sin(d / 43.0 + float(tr["f2"]))


## Medio ancho del pasillo entre quitamiedos: al entrar es un embudo que lleva a la carretera, al salir se abre. INF = no hay
func medio_valle(tr: Dictionary, a: float) -> float:
	var d0 := a - (float(tr["a0"]) + 12.0)
	var d1 := float(tr["a1"]) - 25.0 - a
	if d0 < 0.0 or d1 < 0.0:
		return INF
	return lerpf(62.0, RAIL_V, smoothstep(0.0, 1.0, minf(d0 / 215.0, d1 / 110.0)))


## 0..1 cuánto bosque hay en ese punto del valle (llamar después de evaluar)
func bosque(tr: Dictionary, x: float, z: float, a: float, l: float) -> float:
	var al := absf(l)
	if al < 22.0:
		return 0.0
	var n := n_monte2.get_noise_2d(x * 0.8 + 311.0, z * 0.8 - 97.0)
	var k := smoothstep(-0.02, 0.16, n + clampf((al - 55.0) / 170.0, -0.25, 0.75))
	var ig: Array = tr["iglesia"]
	k *= smoothstep(50.0, 82.0, Vector2(a - float(ig[0]), l - float(ig[1])).length())
	for ca: Array in tr["casas"]:
		k *= smoothstep(20.0, 34.0, Vector2(a - float(ca[0]), l - float(ca[1])).length())
	return k * smoothstep(medio_valle(tr, a) + 5.0, medio_valle(tr, a) + 16.0, al) if medio_valle(tr, a) < 1000.0 else 0.0


## Centro de la repisa de la cornisa (serpentea y vuelve a la ruta en los extremos)
func centro_cornisa(tr: Dictionary, a: float) -> float:
	var u := clampf((a - float(tr["a0"])) / (float(tr["a1"]) - float(tr["a0"])), 0.0, 1.0)
	return float(tr["amp"]) * sin(float(tr["fase"]) + u * float(tr["ciclos"]) * TAU) * sin(u * PI) - float(tr["amp"]) * sin(float(tr["fase"])) * 0.0


## Nave de fábrica que pisa el punto (a, l), o {} (con el margen de la pared)
func nave_en(tr: Dictionary, a: float, l: float, margen := 2.5) -> Dictionary:
	var k := int(floor(a / 20.0))
	var cubos: Dictionary = tr["cubos"]
	if not cubos.has(k):
		return {}
	for i in cubos[k]:
		var nv: Dictionary = tr["naves"][i]
		if absf(a - float(nv["a"])) < float(nv["la"]) * 0.5 - margen and absf(l - float(nv["l"])) < float(nv["an"]) * 0.5 - margen:
			# los almacenes que cruzan la calle se pasan por dentro (solo chocan sus laterales)
			if bool(nv["cruza"]) and absf(l) < 11.5:
				return {}
			return nv
	return {}


## Quitamiedos de la cornisa: ¿el paso de (x0,z0) a (x1,z1) lo atraviesa? (deja la normal en normal_barrera)
func choca_barrera(x0: float, z0: float, x1: float, z1: float) -> bool:
	evaluar(x1, z1)
	if b_tipo == FABRICAS and b_peso > 0.5:
		return _choca_nave(x0, z0)
	if b_tipo == OASIS and b_peso > 0.3:
		return _choca_roca(x0, z0)
	if b_tipo != CORNISA or b_peso < 0.5:
		return false
	var tr := b_tr
	var a1 := b_a
	var l1 := b_l
	var rail := false
	for rg in tr["rails"]:
		if a1 >= float(rg[0]) and a1 <= float(rg[1]):
			rail = true
			break
	if not rail:
		return false
	var lado: float = tr["lado"]
	var lr := centro_cornisa(tr, a1) + lado * (float(tr["ancho"]) * 0.5 - 0.6)
	evaluar(x0, z0)
	var l0 := b_l
	if (l1 - lr) * lado > 0.0 and (l0 - lr) * lado <= 0.05:
		var dir := ruta.direccion(a1)
		var izq := Vector2(dir.y, -dir.x)
		normal_barrera = -izq * lado
		return true
	return false


## Pared de una nave: si el paso entra en una nave desde fuera, rebota contra la cara por la que entra
func _choca_nave(x0: float, z0: float) -> bool:
	var tr := b_tr
	var a1 := b_a
	var l1 := b_l
	var nv := nave_en(tr, a1, l1, -0.6)
	if nv.is_empty():
		return false
	evaluar(x0, z0)
	var a0 := b_a
	var l0 := b_l
	if not nave_en(tr, a0, l0, -0.6).is_empty():
		return false      # ya estaba dentro (salida o fallo): que salga
	var da := absf(absf(a0 - float(nv["a"])) - float(nv["la"]) * 0.5)
	var dl := absf(absf(l0 - float(nv["l"])) - float(nv["an"]) * 0.5)
	var dir := ruta.direccion(a1)
	var izq := Vector2(dir.y, -dir.x)
	if dl < da:
		normal_barrera = izq * signf(l0 - float(nv["l"]))
	else:
		normal_barrera = dir * signf(a0 - float(nv["a"]))
	return true


## Cubierta de los puentes de las canteras (algo abombada; en los extremos al nivel de la repisa), o -INF
func cubierta_cantera(tr: Dictionary, a: float, l: float) -> float:
	if absf(l) > 14.0:
		return -INF
	for tp in [[float(tr["P0"]), float(tr["R0"])], [float(tr["R1"]), float(tr["P1"])]]:
		if a >= tp[0] - 1.5 and a <= tp[1] + 1.5:
			return 0.32
	return -INF


## ¿Está (a, l) sobre el abismo de las canteras? (ni puente, ni repisa, ni roca)
func abismo_cantera(tr: Dictionary, a: float, l: float) -> bool:
	if a < float(tr["P0"]) or a > float(tr["P1"]):
		return false
	if a < float(tr["R0"]) or a > float(tr["R1"]):
		return absf(l) > 13.6
	if a < float(tr["A0"]) or a > float(tr["A1"]):
		return absf(l) > 22.0
	return l < float(tr["borde_-1"]) - 6.0 or l > float(tr["borde_1"]) + 6.0


## Roca maciza de la cantera que pisa el punto (a, l), o []
func roca_en(tr: Dictionary, a: float, l: float, margen := 0.0) -> Array:
	for bq: Array in tr["bloques"]:
		if a > float(bq[0]) - margen and a < float(bq[1]) + margen and l > float(bq[2]) - margen and l < float(bq[3]) + margen:
			return bq
	return []


## Muros de la cantera: rebota contra la cara de la roca por la que se entra
func _choca_roca(x0: float, z0: float) -> bool:
	var tr := b_tr
	var a1 := b_a
	var l1 := b_l
	# pretiles de los puentes y de las repisas: al abismo no se cae
	if abismo_cantera(tr, a1, l1):
		evaluar(x0, z0)
		var a_0 := b_a
		var l_0 := b_l
		if abismo_cantera(tr, a_0, l_0):
			return false
		var dir0 := ruta.direccion(a1)
		var izq0 := Vector2(dir0.y, -dir0.x)
		if not abismo_cantera(tr, a1, l_0):
			normal_barrera = izq0 * signf(l_0 - l1)
		else:
			normal_barrera = dir0 * signf(a_0 - a1)
		return true
	var bq := roca_en(tr, a1, l1, 0.6)
	if bq.is_empty():
		return false
	evaluar(x0, z0)
	var a0 := b_a
	var l0 := b_l
	if not roca_en(tr, a0, l0, 0.6).is_empty():
		return false
	var dir := ruta.direccion(a1)
	var izq := Vector2(dir.y, -dir.x)
	var da := minf(absf(a0 - float(bq[0])), absf(a0 - float(bq[1])))
	var dl := minf(absf(l0 - float(bq[2])), absf(l0 - float(bq[3])))
	if (l0 < float(bq[2]) or l0 > float(bq[3])) and (dl < da or (a0 > float(bq[0]) and a0 < float(bq[1]))):
		normal_barrera = izq * (-1.0 if l0 < float(bq[2]) else 1.0)
	else:
		normal_barrera = dir * (-1.0 if a0 < float(bq[0]) else 1.0)
	return true


func rio_lateral(tr: Dictionary, a: float) -> float:
	if int(tr["tipo"]) == PANTANO:
		return 0.0
	var k := (a - float(tr["a0"])) / (float(tr["a1"]) - float(tr["a0"]))
	return float(tr["amp"]) * sin(TAU * k * float(tr["ciclos"]) + float(tr["fase"]))


## Pesos de suelo (erg, hamada, fesh, chott) dentro de los tramos
func zonas(zw: Vector4) -> Vector4:
	if b_peso <= 0.0:
		return zw
	var obj := Vector4(0, 1, 0, 0)
	if b_tipo == MEGADUNAS:
		obj = Vector4(1, 0, 0, 0)
	return zw.lerp(obj, b_peso)


var _cajas_puente: Array = []


## Rápido: ¿está (x, z) en la caja de algún puente? (para no evaluar tramos en cada consulta de altura)
func cerca_de_puente(x: float, z: float) -> bool:
	if _cajas_puente.is_empty() and not lista.is_empty():
		_cajas_puente.append(Rect2())   # marca de "ya calculadas"
		for tr: Dictionary in lista:
			if int(tr["tipo"]) == OASIS:
				for tramo_p in [[float(tr["P0"]), float(tr["R0"])], [float(tr["R1"]), float(tr["P1"])]]:
					var rp := Rect2(ruta.punto(tramo_p[0], 0.0), Vector2.ZERO)
					var ap: float = tramo_p[0] - 4.0
					while ap <= tramo_p[1] + 4.0:
						for la in [-16.0, 16.0]:
							rp = rp.expand(ruta.punto(ap, la))
						ap += 10.0
					_cajas_puente.append(rp.grow(4.0))
			if int(tr["tipo"]) == ACANTILADO:
				var hw: float = tr["ancho"] * 0.5 + 8.0
				var a_c: float = float(tr["ac"]) + float(tr["lp"]) * float(tr["sesgo"])
				var r := Rect2(ruta.punto(a_c - hw, float(tr["lp"])), Vector2.ZERO)
				for d in [-hw, 0.0, hw]:
					for la in [-7.0, 7.0]:
						r = r.expand(ruta.punto(a_c + d, float(tr["lp"]) + la))
				_cajas_puente.append(r.grow(4.0))
	for i in range(1, _cajas_puente.size()):
		if (_cajas_puente[i] as Rect2).has_point(Vector2(x, z)):
			return true
	return false


## Altura del puente de piedra (para la física), o -INF si (x, z) no está encima
func puente(x: float, z: float) -> float:
	evaluar(x, z)
	if b_tipo == OASIS and b_peso >= 0.5:
		return cubierta_cantera(b_tr, b_a, b_l)
	if b_tipo != ACANTILADO or b_peso < 0.5:
		return -INF
	var tr := b_tr
	var lp: float = tr["lp"]
	if absf(b_l - lp) > 5.2:
		return -INF
	var hw: float = tr["ancho"] * 0.5 + 6.0
	var d := b_a - (float(tr["ac"]) + lp * float(tr["sesgo"]))
	if absf(d) > hw:
		return -INF
	# en los extremos la cubierta se mete bajo la meseta: se pasa de una a otra sin escalón
	return cubierta(tr, d) - 0.4 * smoothstep(hw - 5.0, hw, absf(d))


## Altura de la cubierta del puente a "d" metros del centro de la grieta
func cubierta(tr: Dictionary, d: float) -> float:
	var hw: float = tr["ancho"] * 0.5 + 6.0
	var t := clampf(d / hw, -1.0, 1.0)
	return -float(tr["caida"]) * (t * 0.5 + 0.5) + 1.3 * (1.0 - t * t) + 0.12


# ------------------------------------------------------------------ ayudas para la carrera

## Carril que busca la IA: los flojos cruzan el puente o rodean las dunas gigantes
var carril_preciso := false   # la IA va al carril exacto (puente, rampa)


func carril_ia(av: float, carril: float, pw: float, vmax: float) -> float:
	carril_preciso = false
	# el valle se ve venir: todos a la carretera antes del embudo
	var sig := tramo_en(av + 190.0)
	var ya := tramo_en(av)
	if not ya.is_empty() and int(ya["tipo"]) in ENTEROS:
		sig = ya          # hasta salir por la otra boca se sigue el camino de dentro
	if not sig.is_empty() and int(sig["tipo"]) == VALLE:
		carril = clampf(carril, -5.8, 5.8)
	elif not sig.is_empty() and int(sig["tipo"]) == CIUDAD:
		# cada uno elige una de las tres puertas y sigue sus calles hasta la catedral
		var zc := av - float(sig["M"])
		var cual := Ciudad.camino_de(carril)
		carril_preciso = zc > -70.0 and zc < 1215.0
		return Ciudad.carril(cual, zc) + clampf(fmod(carril * 7.31, 7.0), -3.4, 3.4) * (1.0 if zc < 440.0 or zc > 730.0 else 0.6)
	elif not sig.is_empty() and int(sig["tipo"]) == CUEVA:
		# a la boca de la gruta y por el camino, cada uno por su lado de las columnas
		var zg := av - float(sig["M"])
		carril_preciso = zg > -60.0 and zg < Gruta.Z_BOCA + 6.0
		return Gruta.carril(Gruta.camino_de(carril), zg) + clampf(fmod(carril * 7.31, 7.4), -3.7, 3.7)
	elif not sig.is_empty() and int(sig["tipo"]) == TORRE:
		# todos al viaducto antes del abismo, y dentro cada uno por su lado del guardián
		var zt := av - float(sig["M"])
		if zt < Torre.Z_CARA - 260.0:
			return clampf(carril, -34.0, 34.0)          # bajando al cráter, sueltos
		if zt > Torre.Z_SALTO:
			return clampf(carril, -30.0, 30.0)
		carril_preciso = true
		return clampf(Torre.carril(Torre.camino_de(carril), zt) + clampf(fmod(carril * 7.31, 5.6), -2.8, 2.8), 2.5 - Torre.ancho(zt), Torre.ancho(zt) - 2.5)
	var tr := tramo_en(av)
	if tr.is_empty():
		return carril
	match int(tr["tipo"]):
		ACANTILADO:
			var d := av - float(tr["ac"])
			var flojo := pw < 75.0 or vmax < 19.0
			if d > -190.0 and d < 25.0:
				carril_preciso = d > -90.0
				if flojo:
					return float(tr["lp"])
				if d > -110.0:
					return 0.0
			elif d >= 25.0 and d < 160.0 and flojo:
				# al salir del puente vuelve poco a poco a la ruta (de golpe vuelca)
				return lerpf(float(tr["lp"]), carril, smoothstep(25.0, 160.0, d))
		MEGADUNAS:
			if pw < 100.0:
				for dd: PackedFloat32Array in tr["domos"]:
					if absf(av - dd[0]) < dd[2]:
						var lc := dd[1]
						var margen := dd[3] * 1.25 + 12.0
						if absf(carril - lc) < margen:
							var izq := lc + margen
							var der := lc - margen
							return izq if absf(izq) < absf(der) else der
		RIO, DESFILADERO, MONTANAS:
			return clampf(carril, -8.0, 8.0)
		CRATER, PANTANO:
			return clampf(carril, -9.0, 9.0)
		SALTOS:
			return clampf(carril, -25.0, 25.0)
		AERODROMO:
			return clampf(carril, -14.0, 14.0)
		OASIS:
			return clampf(carril, -4.5, 4.5)
		VIA_TREN, GASOLINERA:
			return clampf(carril, -8.0, 8.0)
		CORNISA:
			# por el centro de la repisa, algo pegado a la montaña
			return centro_cornisa(tr, av) - float(tr["lado"]) * 1.5 + clampf(carril, -2.0, 2.0)
		FABRICAS:
			return clampf(carril, -5.0, 5.0)
		VALLE:
			return clampf(carril, -5.8, 5.8)
	return carril


## El guion que lleva cada bioma de una pieza
static func modulo(tipo: int) -> GDScript:
	return Ciudad if tipo == CIUDAD else (Gruta if tipo == CUEVA else Torre)


## Sin banderas en la grieta
func hueco(av: float, la: float) -> bool:
	var tr := tramo_en(av)
	if not tr.is_empty() and int(tr["tipo"]) in [CUEVA, CORNISA, FABRICAS, AERODROMO, GASOLINERA, OASIS, VIA_TREN, VALLE, CIUDAD, TORRE]:
		return true
	if tr.is_empty() or int(tr["tipo"]) != ACANTILADO:
		return false
	return absf(av - (float(tr["ac"]) + la * float(tr["sesgo"]))) < float(tr["ancho"]) * 0.5 + 30.0
