extends RefCounted
## Las carrocerías del juego hechas con Carroceria.gd: una ficha por coche y su montaje (faros, calandra, baca…).

const M := preload("res://scripts/Malla.gd")
const K := preload("res://scripts/Carroceria.gd")
const NEGRO := Color(0.075, 0.078, 0.085)
const CON_FICHA := ["utilitario", "ranchera", "cajon", "todoterreno", "pickup", "prototipo", "barchetta", "furgo", "funebre", "furgoneta_helados"]

static var _fichas := {}


static func ficha(tipo: String) -> Dictionary:
	if _fichas.has(tipo):
		return _fichas[tipo]
	var F := {}
	match tipo:
		"utilitario":
			F = {"L": 3.6, "W": 1.66, "r": 0.38, "yb": 0.37, "ejes": [1.17, -1.17], "rf": 0.34, "rr": 0.22, "cf": 0.17, "cr": 0.1,
				"incl_f": 0.13, "incl_r": 0.05, "ens": 0.035,
				"borde": [[1.8, 0.83], [1.5, 0.92], [0.82, 1.02], [-0.6, 1.05], [-1.8, 1.04]],
				"secc": [[1.8, M.ALETA], [0.66, M.PUERTA], [-0.56, M.ALETA]],
				"cab": {"zb": 0.8, "zf": 0.2, "zt": -1.18, "zl": -1.72, "y": 1.56, "ci": 0.02, "tum": 0.14,
					"vent": [["p", 0.05], ["c", 1.0], ["p", 0.07], ["c", 0.72], ["p", 0.24]]}}
		"ranchera":
			F = {"L": 4.25, "W": 1.68, "r": 0.38, "yb": 0.37, "ejes": [1.38, -1.35], "rf": 0.36, "rr": 0.2, "cf": 0.17, "cr": 0.08,
				"incl_f": 0.12, "incl_r": 0.03, "ens": 0.03,
				"borde": [[2.12, 0.85], [1.8, 0.93], [0.98, 1.02], [-0.6, 1.04], [-2.12, 1.03]],
				"secc": [[2.12, M.ALETA], [0.84, M.PUERTA], [-0.14, M.PUERTA], [-0.98, M.ALETA]],
				"cab": {"zb": 0.96, "zf": 0.34, "zt": -1.86, "zl": -2.08, "y": 1.55, "ci": 0.02, "tum": 0.13,
					"vent": [["p", 0.05], ["c", 0.95], ["p", 0.06], ["c", 0.85], ["p", 0.06], ["c", 0.95], ["p", 0.1]]}}
		"cajon":
			# la "cuatro latas": alta, estrecha, capó de nervios y faros redondos
			F = {"L": 3.35, "W": 1.52, "r": 0.38, "yb": 0.42, "ejes": [1.16, -1.1], "rf": 0.42, "rr": 0.16, "cf": 0.2, "cr": 0.06,
				"incl_f": 0.24, "incl_r": 0.02, "bajo": 0.03, "cint": 0.05, "corona": 0.1,
				"borde": [[1.675, 0.9], [1.35, 1.0], [0.72, 1.06], [-1.675, 1.07]],
				"secc": [[1.675, M.ALETA], [0.58, M.PUERTA], [-0.16, M.PUERTA], [-0.82, M.ALETA]], "cel_capo": M.CAPO_NERVIOS,
				"cab": {"zb": 0.7, "zf": 0.36, "zt": -1.42, "zl": -1.62, "y": 1.68, "ci": 0.015, "tum": 0.08, "abomba": 0.015,
					"vent": [["p", 0.05], ["c", 0.8], ["p", 0.06], ["c", 0.72], ["p", 0.06], ["c", 0.66], ["p", 0.08]]}}
		"todoterreno":
			F = {"L": 4.0, "W": 1.78, "r": 0.5, "yb": 0.66, "ejes": [1.35, -1.35], "arco": 0.1, "rf": 0.1, "rr": 0.08, "cf": 0.05, "cr": 0.03,
				"incl_f": 0.03, "incl_r": 0.0, "bajo": 0.0, "cint": 0.02, "corona": 0.012, "arqueo": 0.0, "labio": 0.1, "labio_sale": 0.075, "labio_col": NEGRO,
				"borde": [[2.0, 1.2], [0.8, 1.22], [-2.0, 1.22]], "capo_sube": 0.1, "capo_ancho": 0.6, "hueco": 0.4,
				"secc": [[2.0, M.ALETA], [0.72, M.PUERTA], [-0.24, M.PUERTA], [-1.0, M.ALETA]],
				"cab": {"zb": 0.76, "zf": 0.62, "zt": -1.94, "zl": -1.97, "y": 2.02, "ci": 0.01, "tum": 0.05, "abomba": 0.0, "curva": 0.02, "curva_t": 0.0,
					"vent": [["p", 0.05], ["c", 0.85], ["p", 0.07], ["c", 0.72], ["p", 0.08], ["c", 0.72], ["p", 0.1]]}}
		"pickup":
			F = {"L": 4.6, "W": 1.92, "r": 0.46, "yb": 0.56, "ejes": [1.5, -1.4], "arco": 0.1, "rf": 0.26, "rr": 0.1, "cf": 0.12, "cr": 0.04,
				"incl_f": 0.06, "incl_r": 0.0, "corona": 0.03, "ens": 0.045, "sin_maletero": true, "capo_sube": 0.05, "capo_ancho": 0.62, "hueco": 0.4,
				"borde": [[2.3, 1.1], [1.95, 1.16], [1.06, 1.2], [-0.5, 1.22], [-2.3, 1.22]],
				"secc": [[2.3, M.ALETA], [0.9, M.PUERTA], [-0.3, M.ALETA]],
				"cab": {"zb": 1.05, "zf": 0.55, "zt": -0.3, "zl": -0.44, "y": 1.84, "ci": 0.03, "tum": 0.13,
					"vent": [["p", 0.05], ["c", 1.0], ["p", 0.16]]}}
		"prototipo":
			# de Dakar: morro corto, pasos de rueda enormes y cabina burbuja
			F = {"L": 4.4, "W": 2.02, "r": 0.44, "yb": 0.42, "ejes": [1.45, -1.45], "arco": 0.12, "rf": 0.5, "rr": 0.3, "cf": 0.3, "cr": 0.14,
				"incl_f": 0.34, "incl_r": -0.05, "bajo": 0.1, "cint": 0.12, "corona": 0.07, "ens": 0.05, "labio": 0.05, "labio_col": NEGRO, "hueco": 0.44,
				"borde": [[2.2, 0.68], [1.95, 0.86], [1.45, 1.06], [0.95, 1.0], [0.1, 0.96], [-0.9, 1.04], [-1.5, 1.1], [-2.2, 1.0]],
				"secc": [[2.2, M.LISA], [0.7, M.PUERTA], [-0.5, M.LISA]], "cel_cola": M.LISA, "cel_capo": M.LISA,
				"cab": {"zb": 1.05, "zf": 0.3, "zt": -0.75, "zl": -1.3, "y": 1.56, "ci": 0.2, "tum": 0.16, "curva": 0.2, "curva_t": 0.1, "cel_techo": M.LISA, "trasera_chapa": true,
					"vent": [["p", 0.06], ["c", 0.95], ["p", 0.45]]}}
		"barchetta":
			F = {"L": 4.05, "W": 1.72, "r": 0.38, "yb": 0.32, "ejes": [1.3, -1.28], "arco": 0.085, "rf": 0.7, "rr": 0.6, "cf": 0.36, "cr": 0.32,
				"incl_f": 0.3, "incl_r": 0.16, "bajo": 0.12, "cint": 0.16, "corona": 0.09, "ens": 0.04, "labio": 0.02,
				"borde": [[2.02, 0.58], [1.7, 0.74], [1.25, 0.86], [0.5, 0.78], [-0.3, 0.76], [-1.2, 0.88], [-1.7, 0.8], [-2.02, 0.66]],
				"secc": [[2.02, M.LISA], [0.45, M.LISA], [-0.75, M.LISA]], "cel_cola": M.LISA,
				"tramos": [[2.02, 0.42, M.CAPO, 0.0], [-0.72, -2.02, M.LISA, 0.0], [0.42, -0.72, M.LISA, 0.72]]}
		"furgo":
			F = {"L": 4.7, "W": 1.92, "r": 0.42, "yb": 0.42, "ejes": [1.62, -1.55], "rf": 0.4, "rr": 0.12, "cf": 0.17, "cr": 0.04,
				"incl_f": 0.2, "incl_r": 0.0, "bajo": 0.04, "cint": 0.03, "corona": 0.06,
				"borde": [[2.35, 0.98], [2.0, 1.12], [1.62, 1.24], [-2.35, 1.24]],
				"secc": [[2.35, M.ALETA], [1.36, M.PUERTA], [0.4, M.CORREDERA], [-0.95, M.CORREDERA]], "cel_cola": M.PORTON,
				"cab": {"zb": 1.6, "zf": 1.12, "zt": -2.26, "zl": -2.33, "y": 2.28, "ci": 0.01, "tum": 0.09, "curva": 0.1, "curva_t": 0.0,
					"vent": [["p", 0.05], ["c", 0.92], ["p", 0.1], ["p", 1.3, M.ACANALADO], ["p", 1.35, M.ACANALADO], ["p", 0.06]]}}
		"funebre":
			F = {"L": 5.6, "W": 1.86, "r": 0.4, "yb": 0.36, "ejes": [1.92, -1.78], "rf": 0.34, "rr": 0.3, "cf": 0.14, "cr": 0.12,
				"incl_f": 0.05, "incl_r": 0.1, "corona": 0.06, "capo_sube": 0.05, "capo_ancho": 0.6,
				"borde": [[2.8, 0.92], [2.4, 0.98], [1.16, 1.03], [-1.0, 1.05], [-2.8, 1.02]],
				"secc": [[2.8, M.ALETA], [1.0, M.PUERTA], [0.0, M.PUERTA], [-1.0, M.ALETA]], "cel_cola": M.PORTON,
				"cab": {"zb": 1.12, "zf": 0.5, "zt": -2.35, "zl": -2.7, "y": 1.64, "ci": 0.02, "tum": 0.13,
					"vent": [["p", 0.05], ["c", 0.9], ["p", 0.07], ["k", 1.0], ["p", 0.06], ["k", 1.05], ["p", 0.14]]}}
		"furgoneta_helados":
			F = {"L": 4.5, "W": 1.94, "r": 0.38, "yb": 0.4, "ejes": [1.45, -1.55], "rf": 0.5, "rr": 0.2, "cf": 0.26, "cr": 0.08,
				"incl_f": 0.3, "incl_r": 0.0, "cint": 0.03, "corona": 0.1,
				"borde": [[2.25, 0.95], [1.85, 1.12], [1.5, 1.2], [-2.25, 1.2]],
				"secc": [[2.25, M.LISA], [1.32, M.PUERTA], [0.5, M.LISA]], "cel_cola": M.PORTON,
				"cab": {"zb": 1.5, "zf": 1.02, "zt": -2.15, "zl": -2.24, "y": 2.3, "ci": 0.01, "tum": 0.08, "curva": 0.12, "curva_t": 0.02, "cel_techo": M.LISA,
					"vent": [["p", 0.05], ["c", 0.8], ["p", 0.08], ["p", 2.7], ["p", 0.06]]}}
	_fichas[tipo] = F
	return F


## La ficha con los pasos de rueda hechos para una rueda de radio rr
static func ficha_rueda(tipo: String, rr: float) -> Dictionary:
	var clave := "%s|%.3f" % [tipo, rr]
	if not _fichas.has(clave):
		_fichas[clave] = K.adapta(ficha(tipo), rr)
	return _fichas[clave]


## Monta el coche `tipo` en la malla y devuelve dónde van ruedas, escapes, techo…
static func monta(s: RefCounted, tipo: String, q: Array, det: bool, rr := 0.0) -> Dictionary:
	var F := ficha(tipo) if rr <= 0.0 else ficha_rueda(tipo, rr)
	if q.has("puertas"):
		F = F.duplicate(false)
		F["_sin_puertas"] = true
	K.coche(s, F, q, det)
	var W: float = F["W"]
	var L: float = F["L"]
	var h := L * 0.5
	var r: float = F["r"]
	var ar := 0.3
	var info := {"radio": r, "ancho_rueda": ar, "largo": L, "ancho": W, "escapes": [], "ruedas": []}
	info["techo"] = float(F["cab"]["y"]) if F.has("cab") else 1.1
	if q.has("techo") and F.has("cab"):
		info["techo"] = float(F["cab"]["y"]) - 0.05
	var con_para := not q.has("paragolpes")
	match tipo:
		"utilitario", "ranchera":
			var y1 := 0.72
			if con_para:
				K.parachoques(s, F, 1.0, 0.5, 0.17, 0.09, NEGRO, M.PLASTICO, det)
				K.parachoques(s, F, -1.0, 0.52, 0.17, 0.08, NEGRO, M.PLASTICO, det)
			for x in [-0.53, 0.53]:
				K.faro(s, F, x, y1, false, Vector2(0.36, 0.17))
			K.placa(s, F, 1.0, 0.0, y1, 0.66, 0.17, M.LAMAS if tipo == "utilitario" else M.PANAL)
			for x in [-0.6, 0.6]:
				if tipo == "utilitario":
					K.placa(s, F, -1.0, x, 0.84, 0.34, 0.16, M.PILOTO_H, M.LUZ, 0.014, x > 0.0)
				else:
					K.placa(s, F, -1.0, x * 1.12, 0.84, 0.16, 0.34, M.PILOTO_V, M.LUZ, 0.014)
			if det:
				K.placa(s, F, 1.0, 0.0, 0.5, 0.44, 0.1, M.matricula(0), Color.WHITE, 0.1)
				K.placa(s, F, -1.0, 0.0, 0.72, 0.44, 0.1, M.matricula(0), Color.WHITE, 0.014)
				K.retrovisores(s, F, 0.62 if tipo == "utilitario" else 0.78, 1.12)
				K.faldillas(s, F, F["ejes"])
				K.escape(s, Vector3(0.45, 0.36, -h - 0.06), Vector3(0, 0, -1))
				if tipo == "ranchera":
					# baca con barras y paneles de madera a los lados (la clásica familiar)
					var t: float = F["cab"]["y"]
					for x in [-0.55, 0.55]:
						M.t(s, Vector3(x, t + 0.1, 0.1), Vector3(x, t + 0.1, -1.75), 0.02, 0.02, M.C_CROMO)
						for z in [0.05, -0.8, -1.7]:
							M.t(s, Vector3(x, t - 0.02, z), Vector3(x, t + 0.1, z), 0.016, 0.016, M.C_CROMO)
					for z in [0.0, -0.85, -1.65]:
						M.t(s, Vector3(-0.55, t + 0.1, z), Vector3(0.55, t + 0.1, z), 0.016, 0.016, M.C_CROMO)
				else:
					M.t(s, Vector3(-0.6, 1.02, 0.95), Vector3(-0.66, 1.75, 0.75), 0.009, 0.005, NEGRO, 5)
			info["escapes"] = [Vector3(0.45, 0.36, -h - 0.08)]
		"cajon":
			if con_para:
				K.parachoques(s, F, 1.0, 0.5, 0.1, 0.1, Color.WHITE, M.CROMO_C, det)
				K.parachoques(s, F, -1.0, 0.54, 0.1, 0.09, Color.WHITE, M.CROMO_C, det)
			for x in [-0.44, 0.44]:
				K.faro(s, F, x, 0.76, true, Vector2(0.115, 0))
				K.placa(s, F, 1.0, x * 1.05, 0.59, 0.13, 0.06, M.INTERMITENTE, M.LUZ)
				K.placa(s, F, -1.0, x * 1.38, 0.86, 0.12, 0.28, M.PILOTO_V, M.LUZ, 0.012)
			K.placa(s, F, 1.0, 0.0, 0.75, 0.5, 0.15, M.LAMAS)
			if det:
				K.placa(s, F, 1.0, 0.0, 0.5, 0.42, 0.095, M.matricula(3), Color.WHITE, 0.115)
				K.placa(s, F, -1.0, 0.0, 0.72, 0.42, 0.095, M.matricula(3), Color.WHITE, 0.014)
				K.retrovisores(s, F, 0.52, 1.16, M.C_CROMO)
				K.faldillas(s, F, F["ejes"])
				K.escape(s, Vector3(-0.42, 0.38, -h - 0.04), Vector3(0, 0, -1), 0.035)
				# baca de tubos con una rueda y una maleta
				var t: float = F["cab"]["y"]
				for x in [-0.5, 0.5]:
					M.t(s, Vector3(x, t + 0.08, 0.2), Vector3(x, t + 0.08, -1.3), 0.018, 0.018, NEGRO)
					for z in [0.1, -1.2]:
						M.t(s, Vector3(x, t - 0.03, z), Vector3(x, t + 0.08, z), 0.015, 0.015, NEGRO)
				for z in [0.15, -0.3, -0.75, -1.25]:
					M.t(s, Vector3(-0.5, t + 0.08, z), Vector3(0.5, t + 0.08, z), 0.015, 0.015, NEGRO)
			ar = 0.24
			info["escapes"] = [Vector3(-0.42, 0.38, -h - 0.06)]
		"todoterreno":
			K.placa(s, F, 1.0, 0.0, 0.98, 0.86, 0.34, M.RADIADOR, Color.WHITE, 0.012)
			for x in [-0.66, 0.66]:
				K.faro(s, F, x, 1.0, true, Vector2(0.13, 0))
				K.placa(s, F, 1.0, x, 0.79, 0.15, 0.08, M.INTERMITENTE, M.LUZ, 0.014)
				K.placa(s, F, -1.0, x * 1.17, 0.95, 0.13, 0.3, M.PILOTO_V, M.LUZ, 0.012)
			if con_para:
				M.b(s, Vector3(0, 0.66, 2.1), Vector3(1.84, 0.2, 0.2), NEGRO)
				M.b(s, Vector3(0, 0.66, -2.08), Vector3(1.78, 0.17, 0.16), NEGRO)
				if det:
					M.b(s, Vector3(0, 0.77, 2.1), Vector3(0.9, 0.03, 0.19), Color(0.7, 0.7, 0.72), 0, 0, 0, false, M.DIAMANTE)
					for x in [-0.42, 0.42]:
						M.t(s, Vector3(x, 0.7, 2.2), Vector3(x, 1.2, 2.2), 0.032, 0.032, NEGRO, 8)
						M.t(s, Vector3(x, 1.2, 2.2), Vector3(x * 0.9, 1.27, 2.16), 0.032, 0.032, NEGRO, 8)
					M.t(s, Vector3(-0.42, 1.2, 2.2), Vector3(0.42, 1.2, 2.2), 0.032, 0.032, NEGRO, 8)
					M.t(s, Vector3(-0.72, 0.95, 2.2), Vector3(0.72, 0.95, 2.2), 0.026, 0.026, NEGRO, 8)
			if det:
				K.placa(s, F, 1.0, 0.0, 0.66, 0.44, 0.1, M.matricula(1), Color.WHITE, 0.215)
				K.placa(s, F, -1.0, -0.5, 0.82, 0.42, 0.1, M.matricula(1), Color.WHITE, 0.012)
				K.retrovisores(s, F, 0.68, 1.42)
				K.faldillas(s, F, F["ejes"])
				# rueda de repuesto en el portón, snorkel, estribos y baca con cofres
				M.rueda(s, Vector3(0.12, 1.32, -2.17), Vector3(0, 0, -1), 0.44, 0.24, 2, M.BANDA_TACOS, 14)
				M.t(s, Vector3(0.93, 1.0, 0.95), Vector3(0.93, 1.05, 0.72), 0.05, 0.05, NEGRO, 8)
				M.t(s, Vector3(0.93, 1.05, 0.72), Vector3(0.87, 2.08, 0.56), 0.05, 0.05, NEGRO, 8)
				M.b(s, Vector3(0.87, 2.14, 0.6), Vector3(0.13, 0.14, 0.24), NEGRO)
				for lx in [-1.0, 1.0]:
					M.t(s, Vector3(lx * 0.94, 0.56, 0.68), Vector3(lx * 0.94, 0.56, -0.68), 0.04, 0.04, NEGRO, 8)
				var t: float = F["cab"]["y"]
				for x in [-0.74, 0.74]:
					M.t(s, Vector3(x, t + 0.14, 0.45), Vector3(x, t + 0.14, -1.85), 0.022, 0.022, NEGRO)
					for z in [0.4, -0.7, -1.8]:
						M.t(s, Vector3(x, t - 0.05, z), Vector3(x, t + 0.14, z), 0.018, 0.018, NEGRO)
				for z in [0.45, -0.1, -0.7, -1.3, -1.85]:
					M.t(s, Vector3(-0.74, t + 0.08, z), Vector3(0.74, t + 0.08, z), 0.018, 0.018, NEGRO)
				M.b(s, Vector3(-0.42, t + 0.22, -1.45), Vector3(0.55, 0.24, 0.6), Color(0.3, 0.36, 0.22))
				# planchas de arena al costado de la baca
				M.co(s, Vector3(0.78, t + 0.16, -0.7), Vector3(0.012, 0, 0), Vector3(0, 0.13, 0), Vector3(0, 0, 0.75), Color(0.95, 0.55, 0.12), M.DIAMANTE)
				K.escape(s, Vector3(-0.6, 0.55, -2.22), Vector3(0, 0, -1))
			info["escapes"] = [Vector3(-0.6, 0.55, -2.26)]
			info["techo"] = float(info["techo"]) + (0.08 if det else 0.0)
			ar = 0.32
		"pickup":
			K.placa(s, F, 1.0, 0.0, 0.96, 1.02, 0.26, M.LAMAS)
			for x in [-0.71, 0.71]:
				K.faro(s, F, x, 0.96, false, Vector2(0.38, 0.22))
				K.placa(s, F, -1.0, x * 1.17, 1.0, 0.15, 0.34, M.PILOTO_V, M.LUZ, 0.012)
			if con_para:
				K.parachoques(s, F, 1.0, 0.68, 0.22, 0.13, Color.WHITE, M.CROMO_C, det)
				K.parachoques(s, F, -1.0, 0.66, 0.2, 0.12, Color.WHITE, M.CROMO_C, det)
			# caja de carga: fondo de chapa, paredes por dentro y borde de goma
			var y1 := 1.22
			var zi := -0.5
			var xi := W * 0.5 - 0.13
			s.cuad(Vector3(-xi, 0.78, -h + 0.08), Vector3(xi, 0.78, -h + 0.08), Vector3(xi, 0.78, zi), Vector3(-xi, 0.78, zi), Color(0.5, 0.5, 0.52), M.DIAMANTE, Vector3.UP)
			for lado in [-1.0, 1.0]:
				s.cuad(Vector3(xi * lado, 0.78, zi), Vector3(xi * lado, 0.78, -h + 0.08), Vector3(xi * lado, y1, -h + 0.08), Vector3(xi * lado, y1, zi), Color(0.62, 0.62, 0.62, 0), M.ACANALADO, Vector3(-lado, 0, 0))
				M.b(s, Vector3(lado * (W * 0.5 - 0.09), y1 + 0.012, (zi - h) * 0.5), Vector3(0.11, 0.035, h + zi), NEGRO)
			s.cuad(Vector3(-xi, 0.78, -h + 0.08), Vector3(xi, 0.78, -h + 0.08), Vector3(xi, y1, -h + 0.08), Vector3(-xi, y1, -h + 0.08), Color(0.62, 0.62, 0.62, 0), M.ACANALADO, Vector3(0, 0, 1))
			s.cuad(Vector3(-xi, 0.78, zi + 0.03), Vector3(xi, 0.78, zi + 0.03), Vector3(xi, y1, zi + 0.03), Vector3(-xi, y1, zi + 0.03), Color(0.7, 0.7, 0.7, 0), M.LISA, Vector3(0, 0, -1))
			M.b(s, Vector3(0, y1 + 0.012, -h + 0.05), Vector3(W - 0.12, 0.035, 0.09), NEGRO)
			if det:
				K.placa(s, F, 1.0, 0.0, 0.68, 0.48, 0.11, M.matricula(2), Color.WHITE, 0.145)
				K.placa(s, F, -1.0, 0.0, 0.66, 0.48, 0.11, M.matricula(2), Color.WHITE, 0.135)
				K.retrovisores(s, F, 0.86, 1.36, M.C_CROMO)
				K.faldillas(s, F, F["ejes"])
				# arco de la caja con focos, rueda de repuesto y cofre de herramientas
				for x in [-0.74, 0.74]:
					M.t(s, Vector3(x, 0.8, -0.66), Vector3(x * 0.94, 1.94, -0.6), 0.036, 0.036, NEGRO, 8)
					M.t(s, Vector3(x * 0.94, 1.94, -0.6), Vector3(x, 1.24, -1.7), 0.03, 0.03, NEGRO, 8)
				M.t(s, Vector3(-0.7, 1.94, -0.6), Vector3(0.7, 1.94, -0.6), 0.036, 0.036, NEGRO, 8)
				M.b(s, Vector3(0, 0.98, -0.72), Vector3(1.4, 0.36, 0.34), Color(0.75, 0.75, 0.78), 0, 0, 0, false, M.DIAMANTE)
				M.rueda(s, Vector3(0.1, 0.92, -1.5), Vector3(0, 1, 0), 0.44, 0.26, 2, M.BANDA_TACOS, 14)
				for x in [-0.985, 0.985]:
					M.t(s, Vector3(x * 0.93, 0.6, -0.42), Vector3(x * 0.93, 2.1, -0.46), 0.05, 0.05, M.C_CROMO, 10)
			info["escapes"] = [Vector3(-0.92, 2.14, -0.46), Vector3(0.92, 2.14, -0.46)]
			ar = 0.34
		"prototipo":
			for x in [-0.5, 0.5]:
				# faros finos y focos LED en el morro
				K.placa(s, F, 1.0, x * 1.05, 0.62, 0.34, 0.1, M.LED, M.LUZ, 0.012)
			K.placa(s, F, 1.0, 0.0, 0.54, 0.5, 0.13, M.PANAL, Color.WHITE, 0.012)
			for x in [-0.66, 0.66]:
				K.placa(s, F, -1.0, x, 0.88, 0.3, 0.09, M.PILOTO_H, M.LUZ, 0.012, x > 0.0)
			K.placa(s, F, -1.0, 0.0, 0.72, 0.9, 0.26, M.PANAL, Color.WHITE, 0.012)
			if con_para:
				M.co(s, Vector3(0, 0.36, 2.0), Vector3(0.7, 0, 0), Vector3(0, 0.02, -0.03), Vector3(0, 0.05, 0.2), Color(0.6, 0.6, 0.62), M.METAL)
			# toma de aire del techo, aletín y soportes
			M.b(s, Vector3(0, 1.66, -0.35), Vector3(0.36, 0.17, 0.62), Color.WHITE, 0.02, 0.35, 0.06, true)
			M.b(s, Vector3(0, 1.665, -0.035), Vector3(0.28, 0.11, 0.02), Color(0.02, 0.02, 0.02))
			M.b(s, Vector3(0, 1.62, -1.98), Vector3(1.75, 0.05, 0.42), Color.WHITE, 0.0, 0.1, 0.0, true)
			for x in [-0.89, 0.89]:
				M.co(s, Vector3(x, 1.6, -1.98), Vector3(0.012, 0, 0), Vector3(0, 0.14, 0), Vector3(0, 0, 0.26), Color(0.9, 0.9, 0.92), M.CARBONO)
			for x in [-0.45, 0.45]:
				M.co(s, Vector3(x, 1.34, -1.9), Vector3(0.016, 0, 0), Vector3(0, 0.27, -0.03), Vector3(0, 0, 0.09), NEGRO)
			if det:
				# ruedas de repuesto tumbadas en los costados y rejillas de la tapa del motor
				for lado in [-1.0, 1.0]:
					M.b(s, Vector3(lado * 0.72, 1.09, -0.45), Vector3(0.2, 0.2, 0.34), NEGRO, 0.02, 0.14, 0.02)
				for k in 4:
					M.co(s, Vector3(0, 1.2 - k * 0.024, -1.36 - k * 0.15), Vector3(0.42, 0, 0), Vector3(0, 0.012, 0), Vector3(0, 0.01, 0.05), Color(0.05, 0.05, 0.055))
				K.retrovisores(s, F, 0.86, 1.18, M.PINTA)
				K.faldillas(s, F, F["ejes"])
				M.t(s, Vector3(-0.3, 1.58, -0.6), Vector3(-0.34, 2.25, -0.85), 0.008, 0.005, NEGRO, 5)
				K.escape(s, Vector3(0.28, 0.5, -2.26), Vector3(0, 0, -1), 0.06)
				K.escape(s, Vector3(-0.28, 0.5, -2.26), Vector3(0, 0, -1), 0.06)
			info["escapes"] = [Vector3(0.28, 0.5, -2.3), Vector3(-0.28, 0.5, -2.3)]
			info["techo"] = 1.62
			ar = 0.38
		"barchetta":
			for x in [-0.44, 0.44]:
				K.faro(s, F, x, 0.56, true, Vector2(0.105, 0))
				var z := K.cara_z(F, -1.0, x, 0.56)
				M.t(s, Vector3(x, 0.56, z + 0.05), Vector3(x, 0.56, z - 0.02), 0.06, 0.055, M.C_ROJO, 12)
			K.placa(s, F, 1.0, 0.0, 0.47, 0.52, 0.15, M.LAMAS)
			if con_para:
				for x in [-0.34, 0.34]:
					M.b(s, Vector3(x, 0.44, 2.03), Vector3(0.06, 0.2, 0.08), M.C_CROMO)
					M.b(s, Vector3(x, 0.44, -2.03), Vector3(0.06, 0.2, 0.08), M.C_CROMO)
			# habitáculo abierto: suelo, asientos, piloto, parabrisas bajo y joroba con arco
			M.co(s, Vector3(0, 0.4, -0.15), Vector3(0.62, 0, 0), Vector3(0, 0.03, 0), Vector3(0, 0, 0.6), Color(0.07, 0.06, 0.06))
			for lado in [-1.0, 1.0]:
				s.cuad(Vector3(lado * 0.56, 0.4, 0.42), Vector3(lado * 0.56, 0.4, -0.72), Vector3(lado * 0.56, 0.86, -0.72), Vector3(lado * 0.56, 0.84, 0.42), Color(0.3, 0.17, 0.1), M.CUERO, Vector3(-lado, 0, 0))
			s.cuad(Vector3(-0.56, 0.4, 0.43), Vector3(0.56, 0.4, 0.43), Vector3(0.56, 0.87, 0.43), Vector3(-0.56, 0.87, 0.43), Color(0.08, 0.08, 0.085), M.PLASTICO, Vector3(0, 0, -1))
			s.cuad(Vector3(-0.56, 0.4, -0.72), Vector3(0.56, 0.4, -0.72), Vector3(0.56, 0.9, -0.72), Vector3(-0.56, 0.9, -0.72), Color(0.3, 0.17, 0.1), M.CUERO, Vector3(0, 0, 1))
			K.asiento(s, Vector3(0.29, 0.42, -0.38), Color(0.42, 0.22, 0.12))
			if not q.has("asiento"):
				K.asiento(s, Vector3(-0.29, 0.42, -0.38), Color(0.42, 0.22, 0.12))
			M.piloto(s, Vector3(0.29, 0.46, -0.32), Color(0.75, 0.72, 0.66), Color(0.8, 0.12, 0.08))
			if not q.has("cristales"):
				var pp := PackedVector3Array()
				var tt := PackedVector2Array()
				for v in [0.0, 1.0]:
					for k in [-1.0, -0.5, 0.0, 0.5, 1.0]:
						pp.push_back(Vector3(k * (0.6 - v * 0.05), 0.85 + v * 0.2, 0.5 + 0.1 * (1.0 - k * k) - v * 0.12))
						tt.push_back(M.uv(M.VIDRIO, 0.5 + 0.5 * k, 1.0 - v))
				s.piel(pp, tt, 5, 2, Color(1, 1, 1), Vector3(0, 0, 1))
			M.b(s, Vector3(0.29, 0.98, -0.98), Vector3(0.36, 0.22, 0.6), Color.WHITE, 0.0, 0.5, 0.06, true)
			M.t(s, Vector3(0.12, 0.86, -0.74), Vector3(0.14, 1.24, -0.76), 0.022, 0.022, M.C_CROMO, 8)
			M.t(s, Vector3(0.46, 0.86, -0.74), Vector3(0.44, 1.24, -0.76), 0.022, 0.022, M.C_CROMO, 8)
			M.t(s, Vector3(0.14, 1.24, -0.76), Vector3(0.44, 1.24, -0.76), 0.022, 0.022, M.C_CROMO, 8)
			if det:
				K.placa(s, F, -1.0, 0.0, 0.5, 0.4, 0.09, M.matricula(1), Color.WHITE, 0.014)
				for x in [-0.72, 0.72]:
					M.b(s, Vector3(x, 0.93, 0.42), Vector3(0.14, 0.09, 0.07), M.C_CROMO)
				K.escape(s, Vector3(0.4, 0.33, -2.1), Vector3(0, 0, -1), 0.045)
				K.escape(s, Vector3(-0.4, 0.33, -2.1), Vector3(0, 0, -1), 0.045)
			info["escapes"] = [Vector3(0.4, 0.33, -2.14), Vector3(-0.4, 0.33, -2.14)]
			info["techo"] = 1.12
			ar = 0.26
		"furgo":
			K.placa(s, F, 1.0, 0.0, 0.8, 0.8, 0.2, M.RADIADOR)
			for x in [-0.63, 0.63]:
				K.faro(s, F, x, 0.8, false, Vector2(0.36, 0.22))
				K.placa(s, F, -1.0, x * 1.36, 0.95, 0.13, 0.42, M.PILOTO_V, M.LUZ, 0.012)
			if con_para:
				K.parachoques(s, F, 1.0, 0.54, 0.24, 0.1, NEGRO, M.PLASTICO, det)
				K.parachoques(s, F, -1.0, 0.52, 0.18, 0.1, NEGRO, M.PLASTICO, det)
			if det:
				K.placa(s, F, 1.0, 0.0, 0.54, 0.46, 0.105, M.matricula(2), Color.WHITE, 0.115)
				K.placa(s, F, -1.0, 0.42, 0.8, 0.44, 0.1, M.matricula(2), Color.WHITE, 0.012)
				K.retrovisores(s, F, 1.42, 1.42)
				K.faldillas(s, F, F["ejes"])
				# escalera y tubos en el techo
				for x in [-0.6, 0.6]:
					M.t(s, Vector3(x, 2.4, 0.7), Vector3(x, 2.4, -2.1), 0.02, 0.02, Color(0.7, 0.7, 0.72))
				for z in [0.6, -0.7, -2.0]:
					M.t(s, Vector3(-0.66, 2.36, z), Vector3(0.66, 2.36, z), 0.02, 0.02, NEGRO)
				for x in [0.2, 0.46]:
					M.t(s, Vector3(x, 2.44, 0.5), Vector3(x, 2.44, -2.0), 0.02, 0.02, Color(0.85, 0.65, 0.15))
				for k in 8:
					M.t(s, Vector3(0.2, 2.44, 0.35 - k * 0.32), Vector3(0.46, 2.44, 0.35 - k * 0.32), 0.014, 0.014, Color(0.85, 0.65, 0.15), 5)
				K.escape(s, Vector3(-0.6, 0.38, -h - 0.06), Vector3(0, 0, -1))
			info["escapes"] = [Vector3(-0.6, 0.38, -h - 0.08)]
		"funebre":
			K.placa(s, F, 1.0, 0.0, 0.76, 0.7, 0.26, M.LAMAS, Color.WHITE, 0.03)
			for x in [-0.6, 0.6]:
				K.faro(s, F, x, 0.78, true, Vector2(0.115, 0))
				K.placa(s, F, -1.0, x * 1.12, 0.8, 0.14, 0.32, M.PILOTO_V, M.LUZ, 0.012)
			if con_para:
				K.parachoques(s, F, 1.0, 0.5, 0.18, 0.12, Color.WHITE, M.CROMO_C, det)
				K.parachoques(s, F, -1.0, 0.5, 0.18, 0.12, Color.WHITE, M.CROMO_C, det)
			if det:
				K.placa(s, F, 1.0, 0.0, 0.5, 0.46, 0.105, M.matricula(3), Color.WHITE, 0.135)
				K.placa(s, F, -1.0, 0.0, 0.68, 0.46, 0.105, M.matricula(3), Color.WHITE, 0.012)
				K.retrovisores(s, F, 0.94, 1.14, M.C_CROMO)
				# moldura cromada, corona de flores en el techo y adorno del capó
				for lado in [-1.0, 1.0]:
					M.t(s, Vector3(lado * 0.915, 0.72, 1.4), Vector3(lado * 0.915, 0.72, -1.2), 0.014, 0.014, M.C_CROMO, 5)
				var t: float = F["cab"]["y"]
				for k in 12:
					var a := k * TAU / 12.0
					M.bola(s, Vector3(cos(a) * 0.36, t + 0.1, -1.0 + sin(a) * 0.36), Vector3(0.11, 0.09, 0.11), Color(0.2, 0.42, 0.18) if k % 2 == 0 else Color(0.92, 0.9, 0.85), 6)
				M.t(s, Vector3(0, 1.06, 2.35), Vector3(0, 1.17, 2.32), 0.022, 0.008, M.C_CROMO, 6)
				K.escape(s, Vector3(-0.6, 0.35, -h - 0.06), Vector3(0, 0, -1))
			info["escapes"] = [Vector3(-0.6, 0.35, -h - 0.08)]
		"furgoneta_helados":
			_helados(s, F, q, det, info)
			ar = 0.26
	info["ancho_rueda"] = ar
	# ruedas metidas en su paso, a ras de la aleta
	for ze in F["ejes"]:
		for lado in [1.0, -1.0]:
			info["ruedas"].append(Vector3(lado * (W * 0.5 - ar * 0.5 - 0.015), r, ze))
	return info


static func _helados(s: RefCounted, F: Dictionary, q: Array, det: bool, info: Dictionary) -> void:
	var crema := Color(0.97, 0.95, 0.9)
	var rosa := Color(1.0, 0.45, 0.65)
	var h: float = F["L"] * 0.5
	var t: float = F["cab"]["y"]
	K.placa(s, F, 1.0, 0.0, 0.72, 0.7, 0.24, M.LAMAS, Color.WHITE, 0.02)
	for x in [-0.55, 0.55]:
		K.faro(s, F, x, 0.76, true, Vector2(0.12, 0))
		K.placa(s, F, 1.0, x * 1.05, 0.57, 0.14, 0.06, M.INTERMITENTE, M.LUZ)
		K.placa(s, F, -1.0, x * 1.5, 0.88, 0.12, 0.36, M.PILOTO_V, M.LUZ, 0.012)
	if not q.has("paragolpes"):
		K.parachoques(s, F, 1.0, 0.46, 0.14, 0.1, Color.WHITE, M.CROMO_C, det)
		K.parachoques(s, F, -1.0, 0.46, 0.14, 0.1, Color.WHITE, M.CROMO_C, det)
	# escaparate de la derecha con mostrador, tarrinas y toldo a rayas
	M.b(s, Vector3(0.955, 1.62, -0.75), Vector3(0.05, 0.72, 1.9), Color(0.05, 0.05, 0.06))
	M.co(s, Vector3(1.08, 1.24, -0.75), Vector3(0.14, 0, 0), Vector3(0, 0.02, 0), Vector3(0, 0, 1.02), Color.WHITE, M.METAL)
	for k in 7:
		var c := rosa if k % 2 == 0 else crema
		M.co(s, Vector3(1.2, 2.06, -1.65 + k * 0.3), Vector3(0.3, -0.1, 0), Vector3(0.004, 0.014, 0), Vector3(0, 0, 0.15), c, M.LISA)
		M.co(s, Vector3(1.5, 1.88, -1.65 + k * 0.3), Vector3(0.008, 0, 0), Vector3(0, 0.08, 0), Vector3(0, 0, 0.15), c, M.LISA)
	# franja rosa, ventanita y pegatinas del otro lado
	for lado in [-1.0, 1.0]:
		K.pegatina(s, F, lado, -1.4, 1.1, 1.5, 0.14, M.LISA, rosa)
	M.b(s, Vector3(-0.955, 1.68, -0.6), Vector3(0.03, 0.5, 1.0), M.C_CRISTAL)
	# el cucurucho gigante
	M.t(s, Vector3(0, t - 0.05, -0.9), Vector3(0, t + 1.05, -0.9), 0.07, 0.52, Color.WHITE, 14, M.BARQUILLO)
	M.t(s, Vector3(0, t + 1.05, -0.9), Vector3(0, t + 1.13, -0.9), 0.57, 0.57, Color.WHITE, 14, M.BARQUILLO)
	M.bola(s, Vector3(0, t + 1.3, -0.9), Vector3(0.56, 0.42, 0.56), rosa, 12)
	M.bola(s, Vector3(0.04, t + 1.75, -0.9), Vector3(0.42, 0.34, 0.42), crema, 12)
	M.bola(s, Vector3(0, t + 2.1, -0.9), Vector3(0.09, 0.09, 0.09), Color(0.8, 0.04, 0.08), 8)
	if det:
		for k in 6:
			M.t(s, Vector3(1.05, 1.26, -1.5 + k * 0.3), Vector3(1.05, 1.36, -1.5 + k * 0.3), 0.07, 0.09,
				[Color(1.0, 0.75, 0.85), Color(0.95, 0.9, 0.6), Color(0.45, 0.27, 0.15), Color(0.6, 0.9, 0.68), crema, Color(0.7, 0.5, 0.92)][k], 8)
		for k in 3:
			var zp := -1.6 + k * 0.42
			M.t(s, Vector3(-0.955, 1.42, zp), Vector3(-0.99, 1.42, zp), 0.13, 0.13, [rosa, Color(0.6, 0.85, 1.0), Color(1.0, 0.85, 0.3)][k], 10)
			M.b(s, Vector3(-0.98, 1.22, zp), Vector3(0.02, 0.2, 0.045), Color(0.85, 0.65, 0.4))
		for x in [-0.4, 0.4]:
			K.placa(s, F, -1.0, x, 1.0, 0.0, 0.0, M.LISA)
		K.placa(s, F, 1.0, 0.0, 0.46, 0.44, 0.1, M.matricula(1), Color.WHITE, 0.115)
		K.retrovisores(s, F, 1.34, 1.36, M.C_CROMO)
		# altavoz de la musiquilla
		M.b(s, Vector3(0, t + 0.12, 0.6), Vector3(0.3, 0.2, 0.24), NEGRO)
		M.t(s, Vector3(0, t + 0.16, 0.68), Vector3(0, t + 0.24, 1.1), 0.07, 0.24, Color(0.92, 0.92, 0.94), 12)
		for x in [-0.72, 0.72]:
			M.t(s, Vector3(x, t + 0.03, 0.8), Vector3(x, t + 0.03, -2.0), 0.018, 0.018, M.C_CROMO)
		K.escape(s, Vector3(-0.6, 0.36, -h - 0.04), Vector3(0, 0, -1))
	info["escapes"] = [Vector3(-0.6, 0.36, -h - 0.06)]


## Dorsal en las puertas y pegatinas de patrocinadores (cambian según el número)
static func adhesivos(s: RefCounted, tipo: String, num: int, q := []) -> void:
	if not CON_FICHA.has(tipo) or tipo == "funebre":
		return
	var F := ficha(tipo)
	var yb: float = F["yb"]
	for lado in ([1.0, -1.0] if not q.has("puertas") else []):
		match tipo:
			"prototipo":
				K.pegatina(s, F, lado, 0.12, 0.74, 0.42, 0.42, M.dorsal(num))
				K.pegatina(s, F, lado, -0.62, 0.62, 0.5, 0.125, M.pegatina(num + 1))
			"barchetta":
				K.pegatina(s, F, lado, -0.15, 0.55, 0.36, 0.36, M.dorsal(num))
			"furgo":
				K.pegatina(s, F, lado, 0.85, 0.86, 0.42, 0.42, M.dorsal(num))
				K.pegatina(s, F, lado, -0.3, 0.98, 1.1, 0.28, M.pegatina(num))
			"furgoneta_helados":
				K.pegatina(s, F, lado, 0.9, 0.8, 0.36, 0.36, M.dorsal(num))
			_:
				var z: float = {"utilitario": 0.12, "ranchera": 0.4, "cajon": 0.24, "todoterreno": 0.28, "pickup": 0.36}[tipo]
				var y1 := K._interp(F["borde"], z)
				K.pegatina(s, F, lado, z, (yb + y1) * 0.5 - 0.02, 0.36, 0.36, M.dorsal(num))
				var ze: float = F["ejes"][1]
				K.pegatina(s, F, lado, ze - float(F["r"]) - 0.02 - 0.1 if tipo == "pickup" else lerpf(z, ze, 0.52), y1 - 0.16, 0.4, 0.1, M.pegatina(num + int(lado)))
	if F.has("cab") and tipo in ["utilitario", "ranchera", "cajon", "pickup"] and not q.has("techo"):
		# tira de patrocinador arriba del parabrisas y número en el techo
		var y: float = F["cab"]["y"] + 0.004
		var zt := (float(F["cab"]["zf"]) + float(F["cab"]["zt"])) * 0.5
		if tipo in ["utilitario", "pickup"]:
			s.cuad(Vector3(0.24, y, zt - 0.24), Vector3(-0.24, y, zt - 0.24), Vector3(-0.24, y, zt + 0.24), Vector3(0.24, y, zt + 0.24), Color.WHITE, M.dorsal(num), Vector3.UP)
