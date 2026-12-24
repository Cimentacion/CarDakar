extends RefCounted
## Las piezas que se ven montadas en el coche: locuras del chatarrero, remolques, energías raras y las cosas de casa.
## Cada una se dibuja con las formas de Malla.gd. info trae techo, largo, ancho, ruedas y escapes del coche.

const M := preload("res://scripts/Malla.gd")
const NEGRO := Color(0.09, 0.09, 0.1)
const BLANCO := Color(0.95, 0.94, 0.9)
const ROJO := Color(0.82, 0.14, 0.09)
const AMARILLO := Color(0.95, 0.74, 0.12)
const NARANJA := Color(0.96, 0.5, 0.1)
const ACERO := Color(0.72, 0.73, 0.76)
const HIERRO := Color(0.4, 0.4, 0.42)
const COBRE := Color(0.78, 0.45, 0.22)
const MADERA := Color(0.9, 0.85, 0.8)

## Lo que se ve de los rivales (su firma). Si una pieza se dibuja, tiene que estar aquí
const VISIBLES := ["pala_excavadora", "placa_dinamo", "cabrestante", "alas_propulsor", "canon_propulsor", "gancho", "alas_avion", "kit_avioneta", "pack_electrico",
	"monster", "chimenea", "turbo_gigante", "cohete_feria", "helice", "butano", "pala", "alas", "sofa", "nitro_lejia", "cuernos",
	"vela", "altavoces", "jacuzzi", "kebab", "reaccion", "pinchos", "trampolin", "cabra", "lavadora", "muelle_gigante", "defensa", "faros_rally", "blindado",
	"pack_carbon", "pack_vapor", "remolque_gasolinera", "remolque_misiles", "remolque_tijera", "remolque_barbacoa", "remolque_gasolina", "remolque_10000", "remolque_50000", "remolque_trigo", "vagon_1830", "vagon_1880", "vagon_1930", "vagon_1960", "vagon_india", "vagon_bala", "enganche_doble", "enganche_seis", "remolcador", "bola_demolicion", "ventilador", "ancla", "globo", "antena", "gatito",
	"organo", "rodillo", "dinosaurio", "confeti", "rueda_gigante", "nevera", "escoba", "radar_rally",
	"tostadora", "olla", "microondas", "roomba", "vater", "tendedero", "piano", "extintor", "batidora", "colchon_casa", "tabla_planchar", "despertador", "aspiradora",
	"paracaidas", "paracaidas_techo", "estela_luz", "remolque_cohete"]


static func pon(s: RefCounted, cfg: Dictionary, info: Dictionary) -> void:
	var niv: Dictionary = cfg.get("niv", {})
	for id in VISIBLES:
		if int(niv.get(id, 0)) > 0:
			_pieza(s, id, cfg, info)
	if float(Datos.locuras_fx(cfg)["electrico"]) > 0.0:
		# baterías en los costados con cables naranjas
		var b: float = float(info.get("sube", 0.0)) + float(info.get("radio_base", 0.4)) + 0.12
		for lado in [-1.0, 1.0]:
			var x: float = lado * (float(info["ancho"]) * 0.5 + 0.1)
			for k in 3:
				M.b(s, Vector3(x, b + 0.22, -0.72 + k * 0.52), Vector3(0.2, 0.36, 0.48), Color(0.16, 0.34, 0.7))
				M.b(s, Vector3(x + lado * 0.1, b + 0.24, -0.72 + k * 0.52), Vector3(0.012, 0.16, 0.2), Color(1.0, 0.85, 0.1))
			M.t(s, Vector3(x, b + 0.44, -0.9), Vector3(x, b + 0.44, 0.55), 0.028, 0.028, Color(1.0, 0.42, 0.05), 6)


static func _pieza(s: RefCounted, id: String, cfg: Dictionary, info: Dictionary) -> void:
	var te: float = info["techo"]
	var L: float = info["largo"]
	var A: float = info["ancho"]
	var h := L * 0.5
	var base: float = float(info.get("sube", 0.0)) + float(info.get("radio_base", 0.4)) + 0.1
	var zt := -h                      # la trasera
	var cap: float = info.get("capo", base + 0.52)            # altura del capó
	match id:
		"paracaidas":
			# el saco del paracaídas, atado atrás, con su anilla
			var yb := base + 0.42
			M.t(s, Vector3(-0.2, yb, zt - 0.16), Vector3(0.2, yb, zt - 0.16), 0.15, 0.15, Color(0.75, 0.13, 0.08), 12, M.CUERO, M.CUERO)
			for x in [-0.12, 0.12]:
				M.t(s, Vector3(x - 0.02, yb, zt - 0.16), Vector3(x + 0.02, yb, zt - 0.16), 0.158, 0.158, NEGRO, 12)
			M.b(s, Vector3(0, yb, zt - 0.02), Vector3(0.3, 0.12, 0.1), HIERRO)
			M.b(s, Vector3(0, yb - 0.12, zt - 0.3), Vector3(0.05, 0.12, 0.02), Color(1.0, 0.8, 0.1))
		"paracaidas_techo":
			# tres sacos detrás del techo (en la moto, sobre la cola)
			if str(cfg.get("carroceria", "")) == "avispon":
				te = 1.3
			for x in [-0.36, 0.0, 0.36]:
				M.t(s, Vector3(x * A * 0.55, te + 0.03, -L * 0.16 - 0.26), Vector3(x * A * 0.55, te + 0.03, -L * 0.16 + 0.14), 0.13, 0.13, Color(0.86, 0.42, 0.06), 10, M.CUERO, M.CUERO)
			M.b(s, Vector3(0, te - 0.03, -L * 0.16 - 0.06), Vector3(A * 0.62, 0.05, 0.12), HIERRO)
		"estela_luz":
			# dos emisores con su rejilla encendida (la moto ya trae los suyos)
			if str(cfg.get("carroceria", "")) == "avispon":
				return
			for x in [-A * 0.26, A * 0.26]:
				M.t(s, Vector3(x, base + 0.12, zt - 0.16), Vector3(x, base + 0.12, zt + 0.06), 0.11, 0.13, NEGRO, 12)
				M.t(s, Vector3(x, base + 0.12, zt - 0.17), Vector3(x, base + 0.12, zt - 0.155), 0.08, 0.08, Color(0.35, 0.95, 1.0, 0.75), 12, M.LISA, M.LISA)
		"chimenea":
			info["escapes"] = [Vector3(-A * 0.4, te + 1.35, -L * 0.18), Vector3(A * 0.4, te + 1.35, -L * 0.18)]
			for x in [-A * 0.4, A * 0.4]:
				M.t(s, Vector3(x, te - 0.35, -L * 0.18), Vector3(x, te + 1.22, -L * 0.18), 0.09, 0.09, M.C_CROMO, 12)
				M.t(s, Vector3(x, te + 1.22, -L * 0.18), Vector3(x, te + 1.34, -L * 0.18), 0.1, 0.15, M.C_CROMO, 12)
				for k in 5:
					M.t(s, Vector3(x, te + 0.02 + k * 0.17, -L * 0.18), Vector3(x, te + 0.07 + k * 0.17, -L * 0.18), 0.12, 0.12, NEGRO, 10)
		"turbo_gigante":
			# caracol: voluta, boca con rejilla y salida
			var c := Vector3(0.1, cap + 0.42, L * 0.3)
			M.t(s, c + Vector3(0, 0, -0.16), c + Vector3(0, 0, 0.12), 0.42, 0.42, ACERO, 18, M.METAL, M.METAL)
			M.t(s, c + Vector3(0, 0, 0.12), c + Vector3(0, 0, 0.36), 0.24, 0.3, ACERO, 16, M.METAL, M.PANAL)
			M.t(s, c + Vector3(-0.3, 0.2, -0.02), c + Vector3(-0.78, 0.2, -0.02), 0.15, 0.17, M.C_CROMO, 12)
			M.t(s, c + Vector3(0, 0, -0.16), c + Vector3(0, 0, -0.5), 0.2, 0.16, Color(0.5, 0.32, 0.22), 12, M.OXIDO)
			for k in 6:
				var a := k * TAU / 6.0
				M.t(s, c + Vector3(cos(a) * 0.36, sin(a) * 0.36, 0.11), c + Vector3(cos(a) * 0.36, sin(a) * 0.36, 0.15), 0.03, 0.03, HIERRO, 6)
		"cohete_feria":
			var c := Vector3(0, te + 0.5, -0.2)
			M.t(s, c + Vector3(0, 0, -1.3), c + Vector3(0, 0, 0.9), 0.27, 0.27, BLANCO, 16)
			for z in [-0.9, -0.1, 0.7]:
				M.t(s, c + Vector3(0, 0, z), c + Vector3(0, 0, z + 0.14), 0.278, 0.278, ROJO, 16)
			M.t(s, c + Vector3(0, 0, 0.9), c + Vector3(0, 0, 1.55), 0.27, 0.02, ROJO, 16)
			M.t(s, c + Vector3(0, 0, -1.3), c + Vector3(0, 0, -1.5), 0.17, 0.24, HIERRO, 14, M.METAL, M.FUEGO)
			for k in 4:
				var a := k * TAU / 4.0 + PI * 0.25
				M.co(s, c + Vector3(cos(a) * 0.4, sin(a) * 0.4, -1.1), Vector3(cos(a), sin(a), 0) * 0.17, Vector3(-sin(a), cos(a), 0) * 0.02, Vector3(0, 0, 0.26), ROJO)
			for z in [-0.7, 0.4]:
				M.b(s, Vector3(0, te + 0.13, z), Vector3(0.3, 0.26, 0.12), HIERRO)
		"helice":
			var c := Vector3(0, te * 0.6 + 0.3, zt - 0.4)
			M.t(s, c + Vector3(0, 0, 0.4), c, 0.13, 0.13, HIERRO, 12)
			M.t(s, c, c + Vector3(0, 0, -0.2), 0.14, 0.03, ROJO, 12)
			_aspas(s, c, 1.05, 4, MADERA, M.MADERA)
			M.t(s, Vector3(0, base, zt + 0.1), c + Vector3(0, 0, 0.3), 0.05, 0.05, HIERRO, 8)
		"butano":
			# dos bombonas naranjas atadas con cinchas
			for x in [-0.31, 0.31]:
				var c := Vector3(x, te + 0.34, -0.15)
				M.t(s, c + Vector3(0, 0, -0.62), c + Vector3(0, 0, 0.5), 0.29, 0.29, NARANJA, 14)
				M.bola(s, c + Vector3(0, 0, 0.5), Vector3(0.29, 0.29, 0.2), NARANJA, 14)
				M.bola(s, c + Vector3(0, 0, -0.62), Vector3(0.29, 0.29, 0.16), NARANJA, 14)
				M.t(s, c + Vector3(0, 0, 0.66), c + Vector3(0, 0, 0.8), 0.13, 0.13, NARANJA * 0.85, 10)
			for z in [-0.5, 0.15]:
				M.b(s, Vector3(0, te + 0.36, z), Vector3(1.24, 0.6, 0.05), Color(0.2, 0.3, 0.55))
		"pala", "remolcador", "pala_excavadora", "rodillo", "trampolin", "defensa", "cabrestante", "gancho", "ventilador", "cuernos":
			_delante(s, id, info, base, cap)
		"alas", "alas_avion", "kit_avioneta", "alas_propulsor":
			_alas(s, id, info, base)
		"sofa":
			var tela := Color.WHITE
			M.b(s, Vector3(0, te + 0.2, -0.36), Vector3(1.5, 0.22, 0.74), tela, 0, 0, 0, false, M.FLORES)
			for x in [-0.36, 0.36]:
				M.redonda(s, Vector3(x, te + 0.37, -0.3), Vector3(0.68, 0.17, 0.66), 0.08, tela, [M.FLORES, M.FLORES, M.FLORES, M.FLORES])
				M.redonda(s, Vector3(x, te + 0.64, -0.68), Vector3(0.68, 0.46, 0.18), 0.08, tela, [M.FLORES, M.FLORES, M.FLORES, M.FLORES])
				M.t(s, Vector3(x * 1.9, te, -0.02), Vector3(x * 1.9, te + 0.1, -0.02), 0.03, 0.045, MADERA, 8, M.MADERA)
			for x in [-0.78, 0.78]:
				M.redonda(s, Vector3(x, te + 0.36, -0.38), Vector3(0.2, 0.42, 0.78), 0.09, tela, [M.FLORES, M.FLORES, M.FLORES, M.FLORES])
		"nitro_lejia":
			for x in [-0.32, 0.32]:
				var c := Vector3(x, te + 0.26, -L * 0.24)
				M.redonda(s, c, Vector3(0.3, 0.5, 0.24), 0.1, Color(0.97, 0.97, 1.0))
				M.t(s, c + Vector3(0, 0.25, 0), c + Vector3(0, 0.36, 0), 0.06, 0.055, Color(0.15, 0.35, 0.85), 10)
				M.b(s, c + Vector3(0, 0, 0.123), Vector3(0.22, 0.2, 0.01), Color(0.95, 0.85, 0.15))
				M.t(s, c + Vector3(0, 0.34, 0), Vector3(x * 0.4, cap, h * 0.5), 0.02, 0.02, Color(0.2, 0.5, 0.95), 6)
		"vela":
			# mástil, botavara y vela a rayas hinchada por el viento
			M.t(s, Vector3(0, te - 0.05, 0.25), Vector3(0, te + 3.1, 0.25), 0.05, 0.035, MADERA, 8, M.MADERA)
			M.t(s, Vector3(0, te + 0.42, 0.25), Vector3(0.12, te + 0.42, -1.7), 0.035, 0.03, MADERA, 8, M.MADERA)
			for k in 6:
				var y0 := te + 0.46 + k * 0.42
				var w0 := 1.85 * (1.0 - k / 6.2)
				var w1 := 1.85 * (1.0 - (k + 1) / 6.2)
				var pp := PackedVector3Array()
				var tt := PackedVector2Array()
				for j in 2:
					var w: float = [w0, w1][j]
					for i in 4:
						var u := i / 3.0
						pp.push_back(Vector3(0.34 * sin(PI * u) * (0.6 + 0.4 * w / 1.85), y0 + j * 0.42, 0.2 - w * u))
						tt.push_back(M.uv(M.LONA, u, 1.0 - j))
				var col := BLANCO if k % 2 == 0 else ROJO
				s.piel(pp, tt, 4, 2, col, Vector3(1, 0, 0))
			M.b(s, Vector3(0.01, te + 3.15, 0.05), Vector3(0.015, 0.16, 0.36), ROJO)
		"altavoces":
			for x in [-0.42, 0.42]:
				M.b(s, Vector3(x, te + 0.42, -0.3), Vector3(0.78, 0.82, 0.56), Color(0.12, 0.12, 0.13))
				for q in [[0.2, 0.26], [0.66, 0.15]]:
					var c := Vector3(x, te + q[0] + 0.02, -0.02)
					M.t(s, c, c + Vector3(0, 0, 0.03), q[1], q[1], HIERRO, 16, M.METAL, M.PANAL)
					M.bola(s, c + Vector3(0, 0, 0.03), Vector3(q[1] * 0.35, q[1] * 0.35, 0.04), M.C_CROMO, 8)
			M.b(s, Vector3(0, te + 0.88, -0.3), Vector3(1.3, 0.08, 0.1), Color(1, 1, 1, 0.75), 0, 0, 0, false, M.LED)
		"kebab":
			M.b(s, Vector3(0, te + 0.03, -0.30), Vector3(minf(A * 0.8, 1.1), 0.06, 0.9), HIERRO)
			if not info.has("nodos_techo"):
				info["nodos_techo"] = []
			(info["nodos_techo"] as Array).append(["Kebab", Vector3(0, te + 0.06, -0.30)])
		"jacuzzi":
			var c := Vector3(0, te + 0.25, -0.35)
			M.redonda(s, c, Vector3(A * 0.86, 0.5, 1.2), 0.26, Color(0.96, 0.97, 1.0))
			M.t(s, c + Vector3(0, 0.25, 0), c + Vector3(0, 0.275, 0), A * 0.36, A * 0.36, Color(0.2, 0.62, 0.85), 16, M.VIDRIO, M.LISA)
			for k in 7:
				M.bola(s, c + Vector3(cos(k * 2.4) * 0.32, 0.28, sin(k * 2.4) * 0.36), Vector3.ONE * (0.05 + 0.02 * (k % 3)), Color.WHITE, 6)
			# el patito
			M.bola(s, c + Vector3(0.2, 0.33, 0.12), Vector3(0.1, 0.08, 0.13), Color(1.0, 0.85, 0.1), 8)
			M.bola(s, c + Vector3(0.2, 0.44, 0.2), Vector3(0.065, 0.065, 0.065), Color(1.0, 0.85, 0.1), 8)
			M.b(s, c + Vector3(0.2, 0.43, 0.28), Vector3(0.05, 0.025, 0.06), NARANJA)
		"reaccion":
			var c := Vector3(0, te + 0.38, -L * 0.2)
			M.t(s, c + Vector3(0, 0, -1.0), c + Vector3(0, 0, 1.0), 0.36, 0.42, ACERO, 18, M.METAL, M.PANAL)
			M.t(s, c + Vector3(0, 0, 1.0), c + Vector3(0, 0, 1.14), 0.42, 0.36, M.C_CROMO, 18, M.CROMO_C, M.PLASTICO)
			M.t(s, c + Vector3(0, 0, 1.14), c + Vector3(0, 0, 1.3), 0.14, 0.02, HIERRO, 10)
			M.t(s, c + Vector3(0, 0, -1.0), c + Vector3(0, 0, -1.4), 0.32, 0.24, Color(0.35, 0.3, 0.28), 16, M.METAL, M.FUEGO)
			for z in [-0.5, 0.3]:
				M.t(s, c + Vector3(0, 0, z), c + Vector3(0, 0, z + 0.07), 0.43, 0.43, Color(0.9, 0.6, 0.1), 18)
				M.b(s, Vector3(0, te + 0.05, z), Vector3(0.36, 0.22, 0.16), HIERRO)
			info["escapes"] = (info["escapes"] as Array) + [Vector3(0, te + 0.38, -L * 0.2 - 1.45)]
		"pinchos":
			for p in info["ruedas"]:
				var lado := signf(p.x)
				var x: float = p.x + lado * float(info["ancho_rueda"]) * 0.5
				M.t(s, Vector3(x, p.y, p.z), Vector3(x + lado * 0.12, p.y, p.z), 0.12, 0.1, HIERRO, 10, M.METAL)
				M.t(s, Vector3(x + lado * 0.12, p.y, p.z), Vector3(x + lado * 0.62, p.y, p.z), 0.06, 0.005, M.C_CROMO, 8)
				for k in 3:
					var a := k * TAU / 3.0
					M.t(s, Vector3(x + lado * 0.08, p.y + sin(a) * 0.09, p.z + cos(a) * 0.09), Vector3(x + lado * 0.3, p.y + sin(a) * 0.2, p.z + cos(a) * 0.2), 0.025, 0.004, M.C_CROMO, 6)
		"cabra":
			var c := Vector3(0.28, te + 0.52, -0.3)
			var pelo := Color(0.96, 0.94, 0.88)
			M.bola(s, c, Vector3(0.22, 0.24, 0.42), pelo, 10)
			M.t(s, c + Vector3(0, 0.12, 0.3), c + Vector3(0, 0.4, 0.46), 0.12, 0.09, pelo, 8)
			M.bola(s, c + Vector3(0, 0.46, 0.55), Vector3(0.1, 0.11, 0.19), pelo, 8)
			M.t(s, c + Vector3(0, 0.36, 0.62), c + Vector3(0, 0.22, 0.6), 0.04, 0.01, Color(0.75, 0.7, 0.6), 6)
			for x in [-0.07, 0.07]:
				M.t(s, c + Vector3(x, 0.54, 0.48), c + Vector3(x * 2.2, 0.78, 0.3), 0.03, 0.008, Color(0.4, 0.33, 0.26), 6)
				M.co(s, c + Vector3(x * 2.0, 0.48, 0.44), Vector3(0.07, -0.02, 0), Vector3(0, 0.02, 0), Vector3(0, 0, 0.035), Color(0.9, 0.75, 0.7))
				M.b(s, c + Vector3(x * 1.2, 0.5, 0.66), Vector3(0.03, 0.03, 0.03), NEGRO)
				for z in [-0.26, 0.24]:
					M.t(s, c + Vector3(x * 1.8, -0.12, z), c + Vector3(x * 1.8, -0.5, z), 0.045, 0.03, pelo * 0.85, 6)
			M.bola(s, c + Vector3(0, 0.12, -0.44), Vector3(0.05, 0.08, 0.05), pelo, 6)
		"lavadora":
			_electro(s, Vector3(-0.3, te + 0.43, -0.45), Vector3(0.76, 0.84, 0.72))
			var c := Vector3(-0.3, te + 0.4, -0.08)
			M.t(s, c, c + Vector3(0, 0, 0.03), 0.27, 0.27, M.C_CROMO, 18, M.CROMO_C, M.VIDRIO)
			M.b(s, c + Vector3(-0.14, 0.34, 0.0), Vector3(0.3, 0.08, 0.02), Color(0.8, 0.82, 0.86))
			for k in 3:
				M.t(s, c + Vector3(0.08 + k * 0.1, 0.34, 0), c + Vector3(0.08 + k * 0.1, 0.34, 0.03), 0.03, 0.03, [ROJO, HIERRO, HIERRO][k], 8)
		"muelle_gigante":
			for k in 26:
				var a := k * 0.75
				var a2 := (k + 1) * 0.75
				M.t(s, Vector3(cos(a) * 0.45, base - 0.02 - k * 0.013, sin(a) * 0.45), Vector3(cos(a2) * 0.45, base - 0.02 - (k + 1) * 0.013, sin(a2) * 0.45), 0.035, 0.035, M.C_CROMO, 6)
		"faros_rally":
			M.t(s, Vector3(-A * 0.4, te + 0.06, 0.42), Vector3(A * 0.4, te + 0.06, 0.42), 0.025, 0.025, NEGRO, 6)
			for k in 4:
				var c := Vector3((-1.5 + k) * A * 0.21, te + 0.2, 0.4)
				M.t(s, c, c + Vector3(0, 0, 0.12), 0.13, 0.145, M.C_FARO, 14)
				M.t(s, Vector3(c.x, te + 0.06, 0.42), c + Vector3(0, 0, 0.04), 0.02, 0.02, NEGRO, 5)
		"blindado":
			for lado in [-1.0, 1.0]:
				for k in 3:
					var z := (k - 1) * L * 0.25
					M.b(s, Vector3(lado * (A * 0.5 + 0.045), base + 0.42, z), Vector3(0.05, 0.5, L * 0.24), Color(0.42, 0.44, 0.4), 0, 0, 0, false, M.DIAMANTE)
					for q in [[-0.1, 0.2], [0.1, 0.2], [-0.1, -0.2], [0.1, -0.2]]:
						M.t(s, Vector3(lado * (A * 0.5 + 0.06), base + 0.42 + q[1], z + q[0] * L), Vector3(lado * (A * 0.5 + 0.09), base + 0.42 + q[1], z + q[0] * L), 0.025, 0.02, ACERO, 6)
			M.b(s, Vector3(0, base + 0.42, h + 0.07), Vector3(A * 0.86, 0.42, 0.05), Color(0.42, 0.44, 0.4), 0, 0, 0, false, M.DIAMANTE)
		"placa_dinamo":
			for x in [-A * 0.21, A * 0.21]:
				M.co(s, Vector3(x, te + 0.12, -0.15), Vector3(A * 0.2, 0, 0), Vector3(0, 0.02, 0), Vector3(0, 0, L * 0.17), Color(0.1, 0.18, 0.5), M.VIDRIO)
				for k in 3:
					M.co(s, Vector3(x, te + 0.145, -0.15 + (k - 1) * L * 0.09), Vector3(A * 0.2, 0, 0), Vector3(0, 0.004, 0), Vector3(0, 0, 0.012), ACERO)
				M.t(s, Vector3(x, te - 0.02, 0.2), Vector3(x, te + 0.1, 0.2), 0.02, 0.02, HIERRO, 6)
				M.t(s, Vector3(x, te - 0.02, -0.5), Vector3(x, te + 0.1, -0.5), 0.02, 0.02, HIERRO, 6)
		"canon_propulsor":
			var y := base + 0.72
			var z0 := -h + 0.9
			var bronce := Color(0.72, 0.52, 0.26)
			M.t(s, Vector3(0, y, z0), Vector3(0, y, z0 - 2.6), 0.42, 0.32, bronce, 18, M.METAL)
			M.bola(s, Vector3(0, y, z0 + 0.08), Vector3(0.42, 0.42, 0.3), bronce, 14)
			M.bola(s, Vector3(0, y, z0 + 0.42), Vector3(0.11, 0.11, 0.11), bronce, 8)
			for k in 4:
				M.t(s, Vector3(0, y, z0 - 0.25 - k * 0.62), Vector3(0, y, z0 - 0.38 - k * 0.62), 0.46 - k * 0.03, 0.46 - k * 0.03, bronce * 0.75, 18, M.METAL)
			M.t(s, Vector3(0, y, z0 - 2.35), Vector3(0, y, z0 - 2.65), 0.36, 0.45, bronce, 18, M.METAL)
			M.t(s, Vector3(0, y, z0 - 2.65), Vector3(0, y, z0 - 2.66), 0.31, 0.31, Color(0.02, 0.02, 0.02), 16)
			for lado in [-1.0, 1.0]:
				M.co(s, Vector3(lado * 0.5, base + 0.45, z0 - 0.5), Vector3(0.07, 0, 0), Vector3(0, 0.26, -0.1), Vector3(0, 0, 0.75), MADERA, M.MADERA)
				M.t(s, Vector3(lado * 0.4, y, z0 - 0.45), Vector3(lado * 0.62, y, z0 - 0.45), 0.08, 0.08, HIERRO, 10)
			info["boca_canon"] = Vector3(0, y, z0 - 2.7)
			(info["escapes"] as Array).append(Vector3(0, y, z0 - 2.7))
		"pack_carbon", "remolque_gasolina", "remolque_10000", "remolque_50000", "remolque_trigo", "remolque_cohete", "remolque_gasolinera", "remolque_misiles", "remolque_tijera", "remolque_barbacoa", "vagon_1830", "vagon_1880", "vagon_1930", "vagon_1960", "vagon_india", "vagon_bala":
			var fila: Array = Datos.remolques(cfg)
			if cfg.get("_sin_remolque", false):
				_remolque(s, id, info, base, "coche")
			elif load("res://scripts/Remolque.gd").CON_TEXTURA.has(id):
				var RT: GDScript = load("res://scripts/Remolque.gd")
				var zf := -float(info["largo"]) * 0.5
				for q in maxi(0, fila.find(id)):
					zf += RT.zaga(fila[q]) - float(RT.Z_MALLA[fila[q]])
				if not info.has("figuras_remolque"):
					info["figuras_remolque"] = []
				(info["figuras_remolque"] as Array).append([id, zf])
			elif fila.find(id) >= 1:
				# cada uno se engancha a la zaga del de delante
				var Rem: GDScript = load("res://scripts/Remolque.gd")
				var n0: int = s.v.size()
				_remolque(s, id, info, base, "remolque")
				var atras := 0.0
				for q in fila.find(id):
					atras += Rem.zaga(fila[q]) - float(Rem.Z_MALLA[fila[q]])
				for k in range(n0, s.v.size()):
					s.v[k].z += atras
			else:
				_remolque(s, id, info, base, "todo")
		"enganche_seis":
			_enganche_convoy(s, -L * 0.5)
		"enganche_doble":
			# quinta rueda con plancha, dos bolas, cadenas y luces
			var ze := -L * 0.5
			M.b(s, Vector3(0, 0.5, ze - 0.02), Vector3(1.25, 0.32, 0.1), Color(0.95, 0.72, 0.12))
			for k in 4:
				M.co(s, Vector3(-0.47 + k * 0.31, 0.5, ze - 0.073), Vector3(0.05, 0, 0), Vector3(0.06, 0.155, 0), Vector3(0, 0, 0.003), NEGRO)
			M.b(s, Vector3(0, 0.46, ze - 0.22), Vector3(0.3, 0.12, 0.42), HIERRO)
			M.t(s, Vector3(0, 0.52, ze - 0.3), Vector3(0, 0.6, ze - 0.3), 0.26, 0.26, ACERO, 16, M.METAL)
			for x in [-0.42, 0.42]:
				M.t(s, Vector3(x, 0.44, ze - 0.05), Vector3(x * 0.75, 0.34, ze - 0.24), 0.028, 0.028, ACERO, 6, M.METAL)
				M.t(s, Vector3(x * 0.75, 0.34, ze - 0.24), Vector3(x * 0.3, 0.4, ze - 0.42), 0.028, 0.028, ACERO, 6, M.METAL)
				M.b(s, Vector3(x * 1.3, 0.62, ze - 0.075), Vector3(0.14, 0.07, 0.03), M.C_ROJO)
		"pack_vapor":
			var c := Vector3(0, te + 0.4, -L * 0.22)
			M.t(s, c + Vector3(0, 0, -0.65), c + Vector3(0, 0, 0.65), 0.42, 0.42, Color(0.24, 0.24, 0.26), 18)
			for z in [-0.6, -0.2, 0.2, 0.55]:
				M.t(s, c + Vector3(0, 0, z), c + Vector3(0, 0, z + 0.07), 0.44, 0.44, COBRE, 18, M.CROMO_C)
			M.t(s, c + Vector3(0, 0.4, 0.3), c + Vector3(0, 0.75, 0.3), 0.1, 0.13, COBRE, 12)
			M.t(s, c + Vector3(0, 0, 0.65), c + Vector3(0, 0, 0.7), 0.2, 0.2, BLANCO, 14, M.METAL, M.FARO_R)
			var puntas: Array = []
			for lado in [-1.0, 1.0]:
				var x: float = lado * (A * 0.5 + 0.06)
				M.t(s, Vector3(x, base + 0.42, L * 0.4), Vector3(x, base + 0.42, -L * 0.42), 0.045, 0.045, COBRE, 8)
				M.t(s, Vector3(x, base + 0.14, L * 0.28), Vector3(x, base + 0.14, -L * 0.3), 0.035, 0.035, COBRE, 8)
				for z in [L * 0.28, -L * 0.15]:
					M.t(s, Vector3(x, base + 0.14, z), Vector3(x, te + 0.1, z), 0.04, 0.04, COBRE, 8)
					M.bola(s, Vector3(x, te + 0.12, z), Vector3(0.08, 0.08, 0.08), Color(0.9, 0.75, 0.3), 8)
					puntas.append(Vector3(x, te + 0.22, z))
			info["escapes"] = puntas
		"bola_demolicion":
			M.t(s, Vector3(0, te - 0.05, -0.55), Vector3(0, te + 0.85, -0.7), 0.09, 0.07, AMARILLO, 8)
			M.t(s, Vector3(0, te + 0.85, -0.7), Vector3(0, te + 1.0, -2.1), 0.07, 0.05, AMARILLO, 8)
			M.t(s, Vector3(0, te + 0.4, -0.6), Vector3(0, te + 0.92, -1.35), 0.035, 0.035, AMARILLO, 6)
			_cadena(s, Vector3(0, te + 0.98, -2.1), Vector3(0, te - 0.1, -2.1), 9)
			M.bola(s, Vector3(0, te - 0.45, -2.1), Vector3(0.38, 0.38, 0.38), Color(0.22, 0.22, 0.24), 12, M.PANEL)
		"ancla":
			var c := Vector3(0, base + 0.3, zt - 0.35)
			M.t(s, c + Vector3(0, 0.55, 0), c + Vector3(0, -0.35, 0), 0.05, 0.06, HIERRO, 8, M.METAL)
			M.t(s, c + Vector3(-0.28, 0.4, 0), c + Vector3(0.28, 0.4, 0), 0.035, 0.035, HIERRO, 8, M.METAL)
			for lado in [-1.0, 1.0]:
				M.t(s, c + Vector3(0, -0.35, 0), c + Vector3(lado * 0.3, -0.26, 0), 0.06, 0.05, HIERRO, 8, M.METAL)
				M.t(s, c + Vector3(lado * 0.3, -0.26, 0), c + Vector3(lado * 0.44, -0.02, 0), 0.05, 0.02, HIERRO, 8, M.METAL)
				M.t(s, c + Vector3(lado * 0.44, -0.04, 0), c + Vector3(lado * 0.34, -0.1, 0), 0.02, 0.07, HIERRO, 6, M.METAL)
			_cadena(s, c + Vector3(0, 0.55, 0), Vector3(0, te * 0.75, zt + 0.1), 5)
		"globo":
			var c := Vector3(0, te + 3.5, 0)
			var cols := [ROJO, AMARILLO, Color(0.15, 0.45, 0.85), BLANCO]
			for k in 8:
				var pp := PackedVector3Array()
				var tt := PackedVector2Array()
				for j in 7:
					var a := PI * j / 6.0
					var rr := sin(a) * 1.55 + (0.16 if j == 6 else 0.0)
					var y := c.y + cos(a) * 1.55 - (0.5 * maxf(0.0, -cos(a)))
					for i in 3:
						var g := (k + i * 0.5) * TAU / 8.0
						pp.push_back(Vector3(cos(g) * rr, y, sin(g) * rr))
						tt.push_back(M.uv(M.LONA, i * 0.5, j / 6.0))
				var gm := (k + 0.5) * TAU / 8.0
				s.piel(pp, tt, 3, 7, cols[k % 4], Vector3(cos(gm), 0, sin(gm)))
			for k in 4:
				var g := k * TAU / 4.0 + PI * 0.25
				M.t(s, Vector3(cos(g) * 0.5, te, sin(g) * 0.6), Vector3(cos(g) * 0.3, te + 1.5, sin(g) * 0.3), 0.012, 0.012, Color(0.6, 0.45, 0.3), 5)
			M.t(s, Vector3(0, te + 0.05, 0), Vector3(0, te + 0.35, 0), 0.1, 0.12, M.C_CROMO, 10, M.CROMO_C, M.FUEGO)
		"antena":
			M.t(s, Vector3(A * 0.4, te - 0.1, -0.8), Vector3(A * 0.42, te + 2.8, -1.1), 0.018, 0.006, ACERO, 6)
			M.bola(s, Vector3(A * 0.42, te + 2.82, -1.1), Vector3(0.06, 0.06, 0.06), ROJO, 8)
			M.b(s, Vector3(A * 0.42, te + 2.5, -1.24), Vector3(0.012, 0.2, 0.32), Color(1.0, 0.45, 0.05))
		"gatito":
			var c := Vector3(0.3, te + 0.02, 0.1)
			var p := Color(0.96, 0.6, 0.25)
			M.bola(s, c + Vector3(0, 0.12, 0), Vector3(0.12, 0.13, 0.18), p, 8)
			M.bola(s, c + Vector3(0, 0.3, 0.14), Vector3(0.1, 0.09, 0.09), p, 8)
			for x in [-0.055, 0.055]:
				M.t(s, c + Vector3(x, 0.36, 0.13), c + Vector3(x * 1.2, 0.44, 0.13), 0.035, 0.003, p * 0.9, 5)
				M.b(s, c + Vector3(x * 0.7, 0.31, 0.225), Vector3(0.025, 0.03, 0.02), Color(0.1, 0.3, 0.12))
			M.t(s, c + Vector3(0, 0.1, -0.16), c + Vector3(0.1, 0.36, -0.26), 0.03, 0.02, p * 0.85, 6)
		"organo":
			for k in 8:
				var al := 0.75 + 0.55 * (1.0 - absf(3.5 - k) / 3.5)
				var c := Vector3((k - 3.5) * 0.17, te, -L * 0.36)
				M.t(s, c, c + Vector3(0, al, 0), 0.07, 0.07, Color(0.95, 0.8, 0.4), 10, M.CROMO_C, M.PLASTICO)
				M.b(s, c + Vector3(0, al * 0.32, 0.068), Vector3(0.06, 0.05, 0.02), NEGRO)
			M.b(s, Vector3(0, te + 0.1, -L * 0.36), Vector3(1.5, 0.22, 0.26), MADERA, 0, 0, 0, false, M.MADERA)
			info["escapes"] = (info["escapes"] as Array) + [Vector3(0, te + 1.4, -L * 0.36)]
		"dinosaurio":
			_dinosaurio(s, Vector3(0, te, -0.3))
		"confeti":
			var c := Vector3(-A * 0.3, te + 0.3, -0.1)
			M.t(s, c + Vector3(0, -0.05, -0.4), c + Vector3(0, 0.2, 0.5), 0.17, 0.2, Color(0.9, 0.2, 0.6), 14, M.LISA, M.PLASTICO)
			for k in 3:
				M.t(s, c + Vector3(0, 0.02 + k * 0.06, -0.15 + k * 0.22), c + Vector3(0, 0.035 + k * 0.06, -0.09 + k * 0.22), 0.195, 0.197, [AMARILLO, Color(0.2, 0.7, 0.9), BLANCO][k], 14)
			for lado in [-1.0, 1.0]:
				M.t(s, c + Vector3(lado * 0.2, -0.16, -0.1), c + Vector3(lado * 0.24, -0.16, -0.1), 0.17, 0.17, AMARILLO, 12, M.MADERA, M.MADERA)
		"rueda_gigante":
			M.rueda(s, Vector3(0, base + 0.55, zt - 0.3), Vector3(0, 0, -1), 0.72, 0.4, 9, M.BANDA_TACOS, 16)
			for a in [-0.5, 0.5]:
				M.t(s, Vector3(a, base + 1.15, zt - 0.05), Vector3(-a, base - 0.05, zt - 0.52), 0.02, 0.02, Color(0.85, 0.3, 0.1), 5)
		"nevera":
			_electro(s, Vector3(-0.36, te + 0.38, -0.85), Vector3(0.54, 0.76, 0.52))
			M.b(s, Vector3(-0.36, te + 0.52, -0.585), Vector3(0.52, 0.012, 0.01), HIERRO)
			M.b(s, Vector3(-0.54, te + 0.38, -0.57), Vector3(0.03, 0.2, 0.03), M.C_CROMO)
			M.b(s, Vector3(-0.3, te + 0.3, -0.586), Vector3(0.12, 0.09, 0.01), AMARILLO)
			M.b(s, Vector3(-0.22, te + 0.62, -0.586), Vector3(0.07, 0.07, 0.01), ROJO)
		"escoba":
			var x := A * 0.5 + 0.1
			M.t(s, Vector3(x, te * 0.6, 1.0), Vector3(x, te * 0.6, -1.1), 0.028, 0.028, MADERA, 8, M.MADERA)
			M.t(s, Vector3(x, te * 0.6, -1.05), Vector3(x, te * 0.6, -1.25), 0.05, 0.1, Color(0.6, 0.2, 0.15), 10)
			for k in 7:
				var a := k * TAU / 7.0
				M.t(s, Vector3(x + cos(a) * 0.06, te * 0.6 + sin(a) * 0.06, -1.22), Vector3(x + cos(a) * 0.17, te * 0.6 + sin(a) * 0.17, -1.72), 0.035, 0.02, Color(0.88, 0.7, 0.35), 5, M.MADERA)
		"radar_rally":
			M.b(s, Vector3(0, te + 0.06, 0.35), Vector3(0.36, 0.1, 0.3), NEGRO)
			M.t(s, Vector3(0, te + 0.1, 0.35), Vector3(0, te + 0.24, 0.35), 0.04, 0.04, HIERRO, 8)
			M.co(s, Vector3(0, te + 0.36, 0.34), Vector3(0.36, 0, 0.06), Vector3(0, 0.13, -0.03), Vector3(0, 0.005, 0.02), ACERO, M.PANAL)
			M.t(s, Vector3(0, te + 0.36, 0.36), Vector3(0, te + 0.4, 0.56), 0.02, 0.03, ROJO, 6)
		_:
			_casa(s, id, info, base, cap)


# ------------------------------------------------------------------ ayudas

static func _aspas(s: RefCounted, c: Vector3, r: float, n: int, col: Color, k: Rect2) -> void:
	for i in n:
		var a := i * TAU / n + 0.3
		var d := Vector3(cos(a), sin(a), 0)
		var t := Vector3(-sin(a), cos(a), 0.45).normalized()
		M.co(s, c + d * r * 0.52, d * r * 0.46, t * 0.09, t.cross(d) * 0.014, col, k)


static func _cadena(s: RefCounted, a: Vector3, b: Vector3, n: int) -> void:
	for i in n:
		var p := a.lerp(b, (i + 0.5) / n)
		var d := (b - a) / n * 0.62
		var l := d.cross(Vector3.RIGHT if absf(d.normalized().x) < 0.9 else Vector3.UP).normalized() * 0.03
		if i % 2 == 1:
			l = d.normalized().cross(l)
		M.co(s, p, d, l, d.normalized().cross(l) * 0.4, HIERRO, M.METAL)


## Electrodoméstico: caja esmaltada con cantos redondos, zócalo y patas
static func _electro(s: RefCounted, c: Vector3, t: Vector3) -> void:
	M.redonda(s, c + Vector3(0, 0.02, 0), t - Vector3(0, 0.04, 0), 0.05, Color.WHITE, [M.ESMALTE, M.ESMALTE, M.ESMALTE, M.ESMALTE], 0, 0, 1)
	M.b(s, c - Vector3(0, t.y * 0.5 - 0.02, 0), Vector3(t.x * 0.92, 0.05, t.z * 0.92), HIERRO)


static func _delante(s: RefCounted, id: String, info: Dictionary, base: float, cap: float) -> void:
	var L: float = info["largo"]
	var A: float = info["ancho"]
	var te: float = info["techo"]
	var h := L * 0.5
	match id:
		"pala", "pala_excavadora":
			# hoja curva con franjas y dientes, sobre dos brazos
			var w := (A + (0.9 if id == "pala" else 0.5)) * 0.5
			var z := h + (0.5 if id == "pala" else 0.8)
			var pp := PackedVector3Array()
			var tt := PackedVector2Array()
			for j in 5:
				var a := lerpf(-0.95, 0.85, j / 4.0)
				for x in [-w, w]:
					pp.push_back(Vector3(x, base + 0.3 + sin(a) * 0.55, z - cos(a) * 0.36 + 0.34))
					tt.push_back(M.uv(M.PANEL, 0.0 if x < 0.0 else 1.0, 1.0 - j / 4.0))
			s.piel(pp, tt, 2, 5, AMARILLO, Vector3(0, 0, 1))
			for lado in [-1.0, 1.0]:
				M.co(s, Vector3(lado * w, base + 0.28, z + 0.1), Vector3(0.025, 0, 0), Vector3(0, 0.5, 0), Vector3(0, 0, 0.24), AMARILLO * 0.85)
				M.t(s, Vector3(lado * A * 0.3, base + 0.1, h - 0.1), Vector3(lado * A * 0.3, base + 0.15, z), 0.07, 0.07, NEGRO, 8)
				M.t(s, Vector3(lado * A * 0.3, base + 0.45, h - 0.2), Vector3(lado * A * 0.34, base + 0.5, z), 0.04, 0.04, M.C_CROMO, 8)
			for k in 7:
				var x := -w * 0.9 + k * w * 0.3
				if id == "pala_excavadora":
					M.t(s, Vector3(x, base - 0.14, z + 0.12), Vector3(x, base - 0.2, z + 0.42), 0.07, 0.02, ACERO, 6, M.METAL)
				elif k % 2 == 0:
					M.co(s, Vector3(x, base + 0.3, z + 0.0), Vector3(0.1, 0, 0), Vector3(0.06, 0.36, 0), Vector3(0, 0, 0.012), NEGRO)
		"remolcador":
			for k in 6:
				var x := (k - 2.5) * A * 0.17
				M.b(s, Vector3(x, base - 0.14, h + 0.42), Vector3(A * 0.17, 0.2, 0.9), AMARILLO if k % 2 == 0 else NEGRO, 0.82, 0.0, 0.0)
			for lado in [-1.0, 1.0]:
				M.t(s, Vector3(lado * A * 0.3, base + 0.2, h - 0.05), Vector3(lado * A * 0.3, base - 0.02, h + 0.4), 0.045, 0.045, M.C_CROMO, 8)
		"rodillo":
			var z := h + 0.85
			M.t(s, Vector3(-A * 0.5 - 0.15, 0.55, z), Vector3(A * 0.5 + 0.15, 0.55, z), 0.55, 0.55, Color(0.62, 0.62, 0.65), 22, M.METAL, M.PANEL)
			for lado in [-1.0, 1.0]:
				M.t(s, Vector3(lado * (A * 0.5 + 0.15), 0.55, z), Vector3(lado * (A * 0.5 + 0.3), 0.55, z), 0.12, 0.12, HIERRO, 10)
				M.co(s, Vector3(lado * (A * 0.5 + 0.22), 0.62, z - 0.5), Vector3(0.04, 0, 0), Vector3(0, 0.07, 0), Vector3(0, -0.06, 0.6), AMARILLO)
			M.b(s, Vector3(0, base + 0.5, h + 0.1), Vector3(A * 0.7, 0.12, 0.2), AMARILLO)
		"trampolin":
			var c := Vector3(0, base + 0.12, h + 0.6)
			M.t(s, c, c + Vector3(0, 0.04, 0), 0.62, 0.62, Color(0.15, 0.4, 0.85), 18, M.LISA, M.LISA)
			M.t(s, c + Vector3(0, 0.03, 0), c + Vector3(0, 0.05, 0), 0.5, 0.5, Color(0.08, 0.08, 0.09), 18)
			for k in 10:
				var a := k * TAU / 10.0
				M.t(s, c + Vector3(cos(a) * 0.5, 0.05, sin(a) * 0.5), c + Vector3(cos(a) * 0.62, 0.05, sin(a) * 0.62), 0.018, 0.018, M.C_CROMO, 5)
			for lado in [-1.0, 1.0]:
				M.t(s, c + Vector3(lado * 0.4, 0, 0.2), c + Vector3(lado * 0.4, -0.4, -0.5), 0.03, 0.03, M.C_CROMO, 6)
		"defensa":
			var z := h + 0.2
			for y in [0.08, 0.46]:
				M.t(s, Vector3(-A * 0.42, base + y, z), Vector3(A * 0.42, base + y, z), 0.045, 0.045, ACERO, 10, M.CROMO_C)
				for lado in [-1.0, 1.0]:
					M.t(s, Vector3(lado * A * 0.42, base + y, z), Vector3(lado * A * 0.48, base + y - 0.02, z - 0.3), 0.045, 0.045, ACERO, 10, M.CROMO_C)
			for x in [-0.3, 0.3]:
				M.t(s, Vector3(x, base - 0.08, z - 0.05), Vector3(x, base + 0.62, z), 0.045, 0.045, ACERO, 10, M.CROMO_C)
			M.t(s, Vector3(-0.3, base + 0.62, z), Vector3(0.3, base + 0.62, z), 0.045, 0.045, ACERO, 10, M.CROMO_C)
		"cabrestante", "gancho":
			var c := Vector3(0, base + 0.12, h + 0.12)
			if id == "cabrestante" and info.has("_gancho"):
				return
			if id == "gancho":
				info["_gancho"] = true
			var col := AMARILLO if id == "gancho" else HIERRO
			for lado in [-1.0, 1.0]:
				M.b(s, c + Vector3(lado * 0.36, 0, 0), Vector3(0.14, 0.32, 0.3), col)
			M.t(s, c + Vector3(-0.3, 0, 0), c + Vector3(0.3, 0, 0), 0.13, 0.13, ACERO, 14, M.BANDA_MIXTA)
			M.t(s, c + Vector3(0, 0, 0.1), c + Vector3(0, -0.02, 0.26), 0.05, 0.03, HIERRO, 8)
			M.t(s, c + Vector3(0, -0.02, 0.26), c + Vector3(0, -0.14, 0.32), 0.028, 0.026, ROJO, 6)
			M.t(s, c + Vector3(0, -0.14, 0.32), c + Vector3(0, -0.16, 0.22), 0.026, 0.01, ROJO, 6)
		"ventilador":
			var c := Vector3(0, te * 0.62, h + 0.32)
			for k in 18:
				var a := k * TAU / 18.0
				var a2 := (k + 1) * TAU / 18.0
				M.t(s, c + Vector3(cos(a) * 0.56, sin(a) * 0.56, 0), c + Vector3(cos(a2) * 0.56, sin(a2) * 0.56, 0), 0.022, 0.022, BLANCO, 5)
			for k in 8:
				var a := k * TAU / 8.0
				M.t(s, c + Vector3(0, 0, 0.09), c + Vector3(cos(a) * 0.56, sin(a) * 0.56, 0.02), 0.009, 0.009, BLANCO, 5)
			_aspas(s, c, 0.5, 4, Color(0.4, 0.75, 0.9), M.LISA)
			M.t(s, c + Vector3(0, 0, -0.2), c + Vector3(0, 0, 0.1), 0.11, 0.09, BLANCO, 12)
			M.t(s, c + Vector3(0, -0.1, -0.12), Vector3(0, base, h - 0.05), 0.04, 0.05, BLANCO, 8)
		"cuernos":
			var c := Vector3(0, cap - 0.05, h + 0.1)
			M.bola(s, c, Vector3(0.24, 0.17, 0.16), Color(0.45, 0.28, 0.17), 10)
			for lado in [-1.0, 1.0]:
				var p0 := c + Vector3(lado * 0.18, 0.02, 0.02)
				var p1 := c + Vector3(lado * 0.52, 0.02, 0.1)
				var p2 := c + Vector3(lado * 0.78, 0.2, 0.2)
				var p3 := c + Vector3(lado * 0.8, 0.5, 0.3)
				M.t(s, p0, p1, 0.085, 0.075, Color(0.94, 0.89, 0.76), 8)
				M.t(s, p1, p2, 0.075, 0.05, Color(0.94, 0.89, 0.76), 8)
				M.t(s, p2, p3, 0.05, 0.006, Color(0.35, 0.28, 0.2), 8)


static func _alas(s: RefCounted, id: String, info: Dictionary, base: float) -> void:
	var L: float = info["largo"]
	var A: float = info["ancho"]
	var te: float = info["techo"]
	var alu := Color(0.9, 0.91, 0.93)
	var env := 2.4 if id == "alas" else 3.2
	var y := te * 0.72 if id == "alas" else base + (te - base) * 0.45
	for lado in [-1.0, 1.0]:
		# perfil de ala de verdad: grueso delante, fino detrás y con flecha
		var filas := []
		for q in [[0.0, 1.3, 0.13], [1.0, 0.8, 0.05]]:
			var x: float = lado * (A * 0.5 - 0.05 + env * float(q[0]))
			var cu: float = q[1]
			var gr: float = q[2]
			var z0: float = 0.75 - 0.35 * float(q[0])
			filas.append([Vector3(x, y, z0), Vector3(x, y + gr, z0 - cu * 0.25), Vector3(x, y + gr * 0.7, z0 - cu * 0.6), Vector3(x, y, z0 - cu), Vector3(x, y - gr * 0.4, z0 - cu * 0.5), Vector3(x, y, z0)])
		var pp := PackedVector3Array()
		var tt := PackedVector2Array()
		for f in filas.size():
			for i in 6:
				pp.push_back(filas[f][i])
				tt.push_back(M.uv(M.PANEL, float(f), i / 5.0))
		var col := alu if id != "alas" else Color(0.93, 0.9, 0.82)
		var b0: int = s.v.size()
		s.piel(pp, tt, 6, 2, col, Vector3(0, 0, -1))      # (el punto del medio es el borde de atrás)
		for k in range(b0, s.v.size()):      # la panza mira abajo y el lomo arriba
			var i := (k - b0) % 6
			s.n[k] = Vector3(0, 1, 0.3 if i <= 1 else -0.12).normalized() if i in [1, 2] else (Vector3(0, 0.2, 1) if i in [0, 5] else (Vector3(0, 0.3, -1) if i == 3 else Vector3.DOWN)).normalized()
		var xp: float = lado * (A * 0.5 + env)
		M.co(s, Vector3(xp - lado * 0.7, y + 0.03, -0.42), Vector3(0.62, 0, 0), Vector3(0, 0.014, 0), Vector3(0, 0, 0.09), ROJO)
		M.b(s, Vector3(xp, y + 0.1, 0.05), Vector3(0.05, 0.3, 0.7), ROJO, 0.25, 0.0, 0.0)
		M.bola(s, Vector3(xp + lado * 0.03, y, 0.42), Vector3(0.05, 0.05, 0.05), Color(0.1, 0.95, 0.25, 0.75) if lado > 0.0 else Color(1.0, 0.12, 0.1, 0.75), 6)
		if id == "alas_propulsor":
			var c := Vector3(lado * (A * 0.5 + 1.35), y - 0.42, 0.1)
			M.t(s, c + Vector3(0, 0, 0.75), c + Vector3(0, 0, -0.85), 0.36, 0.28, alu, 18, M.METAL)
			M.t(s, c + Vector3(0, 0, 0.75), c + Vector3(0, 0, 0.9), 0.36, 0.31, M.C_CROMO, 18, M.CROMO_C, M.PANAL)
			M.t(s, c + Vector3(0, 0, -0.85), c + Vector3(0, 0, -1.15), 0.24, 0.17, Color(0.35, 0.3, 0.28), 14, M.METAL, M.FUEGO)
			M.b(s, c + Vector3(0, 0.38, 0), Vector3(0.09, 0.22, 0.7), alu, 0.2, 0.1, 0.0)
			if not info.has("reactores"):
				info["reactores"] = []
			(info["reactores"] as Array).append(c + Vector3(0, 0, -1.2))
	if id == "kit_avioneta":
		var c := Vector3(0, base + 0.42, L * 0.5 + 0.2)
		M.t(s, c + Vector3(0, 0, -0.3), c, 0.24, 0.22, Color(0.75, 0.12, 0.08), 14)
		M.t(s, c, c + Vector3(0, 0, 0.24), 0.2, 0.02, M.C_CROMO, 14)
		_aspas(s, c + Vector3(0, 0, 0.06), 1.0, 3, Color(0.3, 0.28, 0.26), M.PLASTICO)
		var z := -L * 0.5 - 0.6
		M.t(s, Vector3(0, te - 0.2, z + 1.2), Vector3(0, te - 0.12, z - 0.15), 0.16, 0.06, alu, 12, M.METAL)
		M.b(s, Vector3(0, te - 0.1, z), Vector3(2.1, 0.06, 0.6), alu, 0.2, 0.0, 0.0)
		M.b(s, Vector3(0, te + 0.38, z), Vector3(0.07, 0.95, 0.72), alu, 0.42, 0.0, 0.0)
		M.b(s, Vector3(0, te + 0.4, z - 0.38), Vector3(0.075, 0.86, 0.14), ROJO)


## Enganche de ferrocarril: travesaño con topes, garra de fundición, cadenas y compresor
static func _enganche_convoy(s: RefCounted, ze: float) -> void:
	M.b(s, Vector3(0, 0.56, ze - 0.03), Vector3(1.5, 0.34, 0.14), Color(0.72, 0.1, 0.08))
	for k in 5:
		M.co(s, Vector3(-0.6 + k * 0.3, 0.70, ze - 0.103), Vector3(0.05, 0, 0), Vector3(0.05, 0.035, 0), Vector3(0, 0, 0.003), Color(1, 0.95, 0.85))
	for x in [-0.56, 0.56]:
		M.t(s, Vector3(x, 0.52, ze - 0.1), Vector3(x, 0.52, ze - 0.28), 0.06, 0.055, HIERRO, 8, M.METAL)
		for k in 4:
			M.t(s, Vector3(x, 0.52, ze - 0.12 - k * 0.04), Vector3(x, 0.52, ze - 0.135 - k * 0.04), 0.085, 0.085, Color(0.85, 0.7, 0.15), 10, M.METAL)
		M.t(s, Vector3(x, 0.52, ze - 0.28), Vector3(x, 0.52, ze - 0.34), 0.16, 0.14, ACERO, 16, M.METAL, M.METAL)
		M.t(s, Vector3(x * 0.55, 0.42, ze - 0.1), Vector3(x * 0.4, 0.28, ze - 0.26), 0.026, 0.026, ACERO, 6, M.METAL)
		M.t(s, Vector3(x * 0.4, 0.28, ze - 0.26), Vector3(x * 0.2, 0.36, ze - 0.42), 0.026, 0.026, ACERO, 6, M.METAL)
	# la garra
	M.b(s, Vector3(0, 0.5, ze - 0.2), Vector3(0.24, 0.26, 0.3), HIERRO)
	M.b(s, Vector3(0.09, 0.5, ze - 0.42), Vector3(0.1, 0.24, 0.2), HIERRO)
	M.t(s, Vector3(-0.07, 0.36, ze - 0.42), Vector3(-0.07, 0.64, ze - 0.42), 0.075, 0.075, ACERO, 12, M.METAL, M.METAL)
	M.t(s, Vector3(0, 0.64, ze - 0.2), Vector3(0, 0.78, ze - 0.2), 0.035, 0.035, ACERO, 8, M.METAL)
	# mangueras de freno, roja y amarilla
	for q in [[-0.24, Color(0.85, 0.1, 0.08)], [0.24, Color(1.0, 0.8, 0.1)]]:
		var x: float = q[0]
		M.t(s, Vector3(x, 0.62, ze - 0.1), Vector3(x, 0.6, ze - 0.24), 0.028, 0.028, q[1], 6, M.PLASTICO)
		M.t(s, Vector3(x, 0.6, ze - 0.24), Vector3(x * 0.8, 0.36, ze - 0.36), 0.028, 0.028, q[1], 6, M.PLASTICO)


## parte: "todo" (taller), "coche" (solo lo que va montado en el coche) o "remolque" (lo que va detrás, articulado)
static func _remolque(s: RefCounted, id: String, info: Dictionary, base: float, parte := "todo") -> void:
	if parte != "remolque" and id == "pack_carbon":
		var tc: float = info["techo"]
		M.t(s, Vector3(0, tc - 0.05, -0.2), Vector3(0, tc + 1.3, -0.2), 0.2, 0.17, Color(0.16, 0.15, 0.15), 14)
		M.t(s, Vector3(0, tc + 1.3, -0.2), Vector3(0, tc + 1.52, -0.2), 0.2, 0.32, Color(0.12, 0.11, 0.11), 14)
		M.t(s, Vector3(0, tc + 0.4, -0.2), Vector3(0, tc + 0.5, -0.2), 0.21, 0.21, COBRE, 14, M.CROMO_C)
		info["escapes"] = [Vector3(0, tc + 1.6, -0.2)]
	if parte == "coche":
		# la bola del enganche
		M.t(s, Vector3(0, base * 0.85, -float(info["largo"]) * 0.5 + 0.2), Vector3(0, 0.45, -float(info["largo"]) * 0.5 - 0.1), 0.05, 0.05, HIERRO, 8)
		M.bola(s, Vector3(0, 0.47, -float(info["largo"]) * 0.5 - 0.1), Vector3(0.07, 0.07, 0.07), ACERO, 8)
		return
	var L: float = info["largo"]
	var A: float = info["ancho"]
	var zt := -L * 0.5
	if id == "remolque_cohete":
		# plataforma de lanzamiento con dos ejes y un cohete tumbado, listo para despegar
		var lr := 7.0
		var zc := zt - 0.8 - lr * 0.5
		var bl := Color(0.95, 0.95, 0.96)
		var nar := Color(0.95, 0.42, 0.1)
		M.t(s, Vector3(0, base * 0.9, zt + 0.1), Vector3(0, 0.62, zt - 1.0), 0.08, 0.08, HIERRO, 8)
		for x in [-0.46, 0.46]:
			M.b(s, Vector3(x, 0.66, zc - 0.2), Vector3(0.12, 0.18, lr * 0.92), NEGRO)
		for k in 8:
			M.b(s, Vector3(0, 0.66, zc + lr * (0.38 - k * 0.115)), Vector3(1.0, 0.09, 0.09), HIERRO)
		for lado in [-1.0, 1.0]:
			for z in [-0.9, -1.9]:
				M.rueda(s, Vector3(lado * 0.78, 0.42, zc + z), Vector3(lado, 0, 0), 0.42, 0.3, 9, M.BANDA_TACOS, 14)
			M.b(s, Vector3(lado * 0.78, 0.9, zc - 1.4), Vector3(0.38, 0.05, 2.0), Color(1.0, 0.8, 0.1), 0.15, 0.15)
			M.b(s, Vector3(lado * 0.62, 0.72, zc - lr * 0.47), Vector3(0.24, 0.14, 0.05), M.C_ROJO)
		# cunas que lo sujetan, con franjas de peligro
		for z in [1.9, -0.6]:
			M.b(s, Vector3(0, 0.88, zc + z), Vector3(1.2, 0.36, 0.22), Color(1.0, 0.8, 0.1), 0, 0, 0.06)
			for lado in [-1.0, 1.0]:
				M.t(s, Vector3(lado * 0.56, 0.8, zc + z), Vector3(lado * 0.66, 1.62, zc + z), 0.05, 0.05, Color(1.0, 0.8, 0.1), 8, M.METAL)
		var y := 1.5
		var c := Vector3(0, y, zc)
		M.t(s, c + Vector3(0, 0, 2.3), c + Vector3(0, 0, -3.1), 0.62, 0.62, bl, 24, M.PANEL)
		# morro en ojiva
		var o := [[2.3, 0.62], [2.75, 0.57], [3.2, 0.43], [3.6, 0.22], [3.82, 0.05]]
		for k in o.size() - 1:
			M.t(s, c + Vector3(0, 0, o[k][0]), c + Vector3(0, 0, o[k + 1][0]), o[k][1], o[k + 1][1], nar, 24, M.LISA)
		M.t(s, c + Vector3(0, 0, 3.8), c + Vector3(0, 0, 4.15), 0.03, 0.01, M.C_CROMO, 6)
		# franjas, ajedrezado, ventanilla y rótulos
		for q in [[1.75, 0.25, nar], [-0.2, 0.12, NEGRO], [-2.2, 0.4, nar]]:
			M.t(s, c + Vector3(0, 0, q[0]), c + Vector3(0, 0, float(q[0]) - float(q[1])), 0.628, 0.628, q[2], 24, M.LISA)
		for k in 12:
			if k % 2 == 0:
				var a := k * TAU / 12.0
				var a2 := (k + 1) * TAU / 12.0
				for f in 2:
					var z0 := 1.35 - f * 0.34
					var b0 := a + f * TAU / 12.0
					var b1 := a2 + f * TAU / 12.0
					s.cuad(c + Vector3(cos(b0) * 0.63, sin(b0) * 0.63, z0), c + Vector3(cos(b1) * 0.63, sin(b1) * 0.63, z0), c + Vector3(cos(b1) * 0.63, sin(b1) * 0.63, z0 - 0.34), c + Vector3(cos(b0) * 0.63, sin(b0) * 0.63, z0 - 0.34), NEGRO, M.LISA, Vector3(cos(b0), sin(b0), 0))
		for lado in [-1.0, 1.0]:
			M.t(s, c + Vector3(lado * 0.58, 0.18, 2.0), c + Vector3(lado * 0.68, 0.2, 2.0), 0.15, 0.13, M.C_CROMO, 14, M.CROMO_C, M.VIDRIO)
			s.cuad(c + Vector3(lado * 0.635, -0.2, -0.45 - 0.75 + 0.75 * lado), c + Vector3(lado * 0.635, -0.2, -0.45 - 0.75 - 0.75 * lado), c + Vector3(lado * 0.62, 0.18, -0.45 - 0.75 - 0.75 * lado), c + Vector3(lado * 0.62, 0.18, -0.45 - 0.75 + 0.75 * lado), Color.WHITE, M.pegatina(6), Vector3(lado, 0, 0))
		# cuatro aletas y la tobera
		for k in 4:
			var a := PI * 0.25 + k * PI * 0.5
			var d := Vector3(cos(a), sin(a), 0)
			var x := Vector3(-sin(a), cos(a), 0) * 0.035
			for l in [1.0, -1.0]:
				s.cuad(c + d * 0.6 + x * l + Vector3(0, 0, -1.7), c + d * 0.6 + x * l + Vector3(0, 0, -3.1), c + d * 1.25 + x * 0.4 * l + Vector3(0, 0, -3.5), c + d * 1.25 + x * 0.4 * l + Vector3(0, 0, -2.85), nar, M.LISA, x * l)
			s.cuad(c + d * 0.6 - x + Vector3(0, 0, -1.7), c + d * 0.6 + x + Vector3(0, 0, -1.7), c + d * 1.25 + x * 0.4 + Vector3(0, 0, -2.85), c + d * 1.25 - x * 0.4 + Vector3(0, 0, -2.85), bl, M.LISA, d + Vector3(0, 0, 1))
			s.cuad(c + d * 1.25 - x * 0.4 + Vector3(0, 0, -2.85), c + d * 1.25 + x * 0.4 + Vector3(0, 0, -2.85), c + d * 1.25 + x * 0.4 + Vector3(0, 0, -3.5), c + d * 1.25 - x * 0.4 + Vector3(0, 0, -3.5), bl, M.LISA, d)
		M.t(s, c + Vector3(0, 0, -3.1), c + Vector3(0, 0, -3.25), 0.5, 0.4, HIERRO, 20, M.METAL)
		for k in 4:
			var u := k / 4.0
			M.t(s, c + Vector3(0, 0, -3.2 - u * 0.95), c + Vector3(0, 0, -3.2 - (u + 0.25) * 0.95), 0.26 + 0.3 * sqrt(u), 0.26 + 0.3 * sqrt(u + 0.25), Color(0.5, 0.42, 0.36), 20, M.METAL, M.PLASTICO)
		M.t(s, c + Vector3(0, 0, -4.16), c + Vector3(0, 0, -4.165), 0.46, 0.46, Color(1.0, 0.55, 0.15, 0.75), 20, M.FUEGO, M.FUEGO)
		# mangueras de combustible hasta el coche
		M.t(s, Vector3(0.2, base * 1.1, zt + 0.1), Vector3(0.25, 0.95, zt - 0.9), 0.05, 0.05, NEGRO, 6)
		M.t(s, Vector3(0.25, 0.95, zt - 0.9), c + Vector3(0.3, -0.5, 1.6), 0.05, 0.05, NEGRO, 6)
		return
	if id == "remolque_gasolinera":
		load("res://scripts/Remolques2.gd").gasolinera(s, zt, base, bool(info.get("vivo", false)))
		return
	if id == "remolque_misiles":
		load("res://scripts/Remolques2.gd").misiles(s, zt, base, bool(info.get("vivo", false)))
		return
	if id == "remolque_barbacoa":          # esculpido en pruebas/real/barbacoa.py; lo monta Barbacoa.gd
		return
	if id == "remolque_tijera":          # esculpido en pruebas/real/tijera.py; lo que se mueve lo pone RemolqueVivo.gd
		if bool(info.get("vivo", false)):
			M.b(s, Vector3(0, 0.8, zt - 4.72), Vector3(0.02, 0.02, 0.02), NEGRO)
		else:
			load("res://scripts/Figuras.gd").mete(s, "r_tijera", Transform3D(Basis(), Vector3(0, 0, zt - 4.72)), M.LISA)
		return
	if id.begins_with("vagon_"):
		load("res://scripts/Vagones.gd").malla(s, id, zt, base, bool(info.get("vivo", false)))
		return
	if id == "remolque_trigo":
		load("res://scripts/Trigo.gd").volquete(s, zt, base)
		return
	if id == "remolque_50000":
		_cisterna_grande(s, zt, base)
		return
	if id == "remolque_10000":
		# semirremolque cisterna: tanque pulido larguísimo con aros, pasarela, patas y dos ejes dobles
		var lr := 9.5
		var zc := zt - 0.8 - lr * 0.5
		M.t(s, Vector3(0, base * 0.9, zt + 0.1), Vector3(0, base * 0.9, zt - 1.1), 0.1, 0.1, HIERRO, 8)
		for x in [-0.42, 0.42]:
			M.b(s, Vector3(x, 0.78, zc), Vector3(0.14, 0.22, lr), NEGRO)
		M.t(s, Vector3(0, 1.78, zc + lr * 0.46), Vector3(0, 1.78, zc - lr * 0.46), 1.1, 1.1, Color(0.96, 0.97, 0.99), 24, M.METAL)
		for f in [1.0, -1.0]:
			M.t(s, Vector3(0, 1.78, zc + f * lr * 0.46), Vector3(0, 1.78, zc + f * (lr * 0.46 + 0.2)), 1.1, 0.72, Color(0.9, 0.91, 0.93), 24, M.METAL)
		for k in 6:
			M.t(s, Vector3(0, 1.78, zc + lr * (0.4 - k * 0.16)), Vector3(0, 1.78, zc + lr * (0.4 - k * 0.16) - 0.1), 1.13, 1.13, M.C_CROMO, 24)
		M.t(s, Vector3(0, 1.78, zc + 0.9), Vector3(0, 1.78, zc - 0.9), 1.115, 1.115, ROJO, 24)
		for lado in [-1.0, 1.0]:
			s.cuad(Vector3(lado * 1.125, 1.5, zc + 1.6 * lado), Vector3(lado * 1.125, 1.5, zc - 1.6 * lado), Vector3(lado * 1.09, 2.15, zc - 1.6 * lado), Vector3(lado * 1.09, 2.15, zc + 1.6 * lado), Color.WHITE, M.pegatina(0), Vector3(lado, 0, 0))
			for z in [-lr * 0.3, -lr * 0.41]:
				M.rueda(s, Vector3(lado * 0.9, 0.5, zc + z), Vector3(lado, 0, 0), 0.5, 0.36, 9, M.BANDA_TACOS, 14)
			M.b(s, Vector3(lado * 0.9, 1.06, zc - lr * 0.355), Vector3(0.44, 0.05, 2.2), NEGRO, 0.2, 0.2)
			M.t(s, Vector3(lado * 0.5, 0.8, zc + lr * 0.3), Vector3(lado * 0.5, 0.2, zc + lr * 0.3), 0.05, 0.06, HIERRO, 8)
		M.b(s, Vector3(0, 2.92, zc), Vector3(0.6, 0.05, lr * 0.85), ACERO, 0, 0, 0, false, M.DIAMANTE)
		for k in 4:
			M.t(s, Vector3(0, 2.85, zc + lr * (0.3 - k * 0.2)), Vector3(0, 3.06, zc + lr * (0.3 - k * 0.2)), 0.25, 0.25, ROJO, 12)
		M.t(s, Vector3(0, 1.0, zt + 0.1), Vector3(0, 0.95, zt - 0.95), 0.045, 0.045, NEGRO, 6)
		M.b(s, Vector3(0, 0.62, zc - lr * 0.5 - 0.18), Vector3(0.16, 0.14, 0.5), HIERRO)
		return
	var lr := 3.0 if id == "pack_carbon" else 3.4
	var zc := zt - 0.6 - lr * 0.5
	M.t(s, Vector3(0, base * 0.8, zt + 0.15), Vector3(0, base * 0.8, zc + lr * 0.45), 0.05, 0.05, HIERRO, 8)
	for lado in [-1.0, 1.0]:
		M.rueda(s, Vector3(lado * A * 0.47, 0.37, zc), Vector3(lado, 0, 0), 0.37, 0.24, 0, M.BANDA_MIXTA, 14)
		M.b(s, Vector3(lado * A * 0.47, 0.84, zc), Vector3(0.3, 0.05, 1.0), NEGRO, 0.2, 0.2)
	if id == "pack_carbon":
		# vagoneta de madera con herrajes, montaña de carbón, el fogonero con su pala y la chimenea sobre el coche
		M.b(s, Vector3(0, 0.62, zc), Vector3(A * 0.82, 0.12, lr), HIERRO)
		for lado in [-1.0, 1.0]:
			M.b(s, Vector3(lado * A * 0.41, 0.92, zc), Vector3(0.07, 0.5, lr), MADERA, 0, 0, 0, false, M.MADERA)
			M.b(s, Vector3(0, 0.92, zc + lado * lr * 0.49), Vector3(A * 0.82, 0.5, 0.07), MADERA, 0, 0, 0, false, M.MADERA)
			for z in [-0.4, 0.0, 0.4]:
				M.b(s, Vector3(lado * (A * 0.41 + 0.045), 0.92, zc + z * lr), Vector3(0.03, 0.54, 0.08), HIERRO)
		for k in 12:
			M.bola(s, Vector3(((k * 7) % 5 - 2) * A * 0.15, 1.08 + (k % 3) * 0.08, zc - lr * 0.36 + (k % 6) * lr * 0.125), Vector3(0.26, 0.2, 0.28), Color(0.06, 0.06, 0.07), 6, M.PANEL)
		var f := Vector3(0, 1.1, zc + lr * 0.36)
		M.b(s, f + Vector3(0, 0.35, 0), Vector3(0.42, 0.6, 0.26), Color(0.2, 0.28, 0.5), 0.02, 0.02, 0.05)
		M.bola(s, f + Vector3(0, 0.82, 0), Vector3(0.14, 0.16, 0.15), Color(0.88, 0.65, 0.5), 10)
		M.t(s, f + Vector3(0, 0.9, 0), f + Vector3(0, 1.0, 0), 0.155, 0.14, NEGRO, 10)
		M.b(s, f + Vector3(0, 0.9, 0.15), Vector3(0.2, 0.02, 0.14), NEGRO)
		for lado in [-1.0, 1.0]:
			M.t(s, f + Vector3(lado * 0.23, 0.55, 0), f + Vector3(0.12 + lado * 0.05, 0.4, 0.4 + lado * 0.12), 0.06, 0.05, Color(0.2, 0.28, 0.5), 6)
		M.t(s, f + Vector3(0.12, 0.5, 0.1), f + Vector3(0.12, 0.3, 0.85), 0.022, 0.022, MADERA, 6, M.MADERA)
		M.co(s, f + Vector3(0.12, 0.27, 1.0), Vector3(0.13, 0, 0), Vector3(0, 0.012, 0), Vector3(0, -0.03, 0.17), ACERO, M.METAL)
	else:
		M.b(s, Vector3(0, 0.66, zc), Vector3(A * 0.7, 0.14, lr), NEGRO)
		M.t(s, Vector3(0, 1.3, zc + lr * 0.42), Vector3(0, 1.3, zc - lr * 0.42), 0.6, 0.6, Color(0.95, 0.96, 0.98), 20, M.METAL)
		for f in [1.0, -1.0]:
			M.bola(s, Vector3(0, 1.3, zc + f * lr * 0.42), Vector3(0.6, 0.6, 0.2), Color(0.9, 0.91, 0.93), 16, M.METAL)
		for z in [0.3, -0.3]:
			M.t(s, Vector3(0, 1.3, zc + z * lr), Vector3(0, 1.3, zc + z * lr + 0.08), 0.62, 0.62, M.C_CROMO, 20)
		M.t(s, Vector3(0, 1.3, zc + 0.35), Vector3(0, 1.3, zc - 0.35), 0.612, 0.612, ROJO, 20)
		M.t(s, Vector3(0, 1.86, zc), Vector3(0, 2.0, zc), 0.17, 0.17, HIERRO, 12)
		M.t(s, Vector3(0, 1.0, zt + 0.2), Vector3(0, 0.95, zc + lr * 0.4), 0.04, 0.04, NEGRO, 6)


## Letras de plantilla (a trazos gruesos) sobre un costado: u = hacia dónde se lee
static func letrero(s: RefCounted, txt: String, c: Vector3, u: Vector3, alto: float, fuera: Vector3, col: Color) -> void:
	const T := {"0": "abcdef", "1": "bc", "2": "abged", "3": "abgcd", "4": "fgbc", "5": "afgcd", "6": "afgedc", "7": "abc", "8": "abcdefg", "9": "abcdfg", "L": "fed", "S": "afgcd", "P": "abfge", "Q": "abcdefq", "R": "abfger"}
	var an := alto * 0.56
	var g := alto * 0.17
	var paso_l := an + g * 1.3
	var x := -paso_l * txt.length() * 0.5 + paso_l * 0.5
	var v := Vector3.UP
	for ch in txt:
		if T.has(ch):
			var o := c + u * x
			for tz in T[ch]:
				if tz == "q" or tz == "r":
					# el rabo de la Q y la pata de la R, en diagonal
					var pd := o + u * (an * 0.28) + v * (-alto * (0.42 if tz == "q" else 0.25))
					var dd := (u * an * (0.3 if tz == "q" else 0.4) - v * alto * (0.14 if tz == "q" else 0.25))
					M.co(s, pd, dd, dd.cross(fuera).normalized() * (g * 0.5), fuera * 0.014, col, M.LISA)
					continue
				var q: Array = {"a": [0.0, 0.5, true], "g": [0.0, 0.0, true], "d": [0.0, -0.5, true], "b": [0.5, 0.25, false], "c": [0.5, -0.25, false],
					"f": [-0.5, 0.25, false], "e": [-0.5, -0.25, false]}[tz]
				var p: Vector3 = o + u * float(q[0]) * (an - g) + v * float(q[1]) * (alto - g)
				if q[2]:
					M.co(s, p, u * (an * 0.5), v * (g * 0.5), fuera * 0.012, col, M.LISA)
				else:
					M.co(s, p, u * (g * 0.5), v * (alto * 0.25), fuera * 0.012, col, M.LISA)
		x += paso_l


## Cisterna de 50000 litros: 14 m, con eje delantero giratorio y tres ejes gemelos detrás
static func _cisterna_grande(s: RefCounted, zt: float, base: float) -> void:
	var y := 2.2
	var R := 1.32
	var z0 := zt - 1.35
	var z1 := zt - 13.95
	var zm := (z0 + z1) * 0.5
	var nar := Color(0.96, 0.45, 0.08)
	var cromo := Color(0.93, 0.95, 0.98)
	# lanza y eje delantero sobre su plato
	for x in [-0.34, 0.34]:
		M.t(s, Vector3(0, base * 0.9, zt + 0.1), Vector3(x, 0.62, zt - 2.3), 0.06, 0.07, HIERRO, 8)
	M.t(s, Vector3(0, 0.98, zt - 2.6), Vector3(0, 1.1, zt - 2.6), 0.62, 0.62, ACERO, 18, M.METAL)
	M.b(s, Vector3(0, 0.8, zt - 2.6), Vector3(1.0, 0.3, 1.2), NEGRO)
	# tanque: tres compartimentos con sus aros, fondos bombeados
	M.t(s, Vector3(0, y, z0), Vector3(0, y, z1), R, R, cromo, 28, M.METAL)
	for f in [[z0, 1.0], [z1, -1.0]]:
		var a := R
		for k in 3:
			var b1: float = R * [0.93, 0.7, 0.25][k]
			M.t(s, Vector3(0, y, float(f[0]) + float(f[1]) * [0.0, 0.14, 0.27][k]), Vector3(0, y, float(f[0]) + float(f[1]) * [0.14, 0.27, 0.33][k]), a, b1, cromo, 28, M.METAL)
			a = b1
	for k in 10:
		var z := lerpf(z0 - 0.15, z1 + 0.15, k / 9.0)
		M.t(s, Vector3(0, y, z + 0.05), Vector3(0, y, z - 0.05), R + 0.03, R + 0.03, M.C_CROMO, 28)
	# franja del color del coche y los litros bien grandes
	for lado in [-1.0, 1.0]:
		for j in 3:
			var a0 := -0.34 + j * 0.227
			var a1 := a0 + 0.227
			var p0 := Vector3(lado * cos(a0) * (R + 0.035), y + sin(a0) * (R + 0.035), z0 - 0.5)
			var p1 := Vector3(lado * cos(a1) * (R + 0.035), y + sin(a1) * (R + 0.035), z0 - 0.5)
			var dz := Vector3(0, 0, z1 - z0 + 1.0)
			s.cuad(p0, p0 + dz, p1 + dz, p1, M.PINTA, M.PANEL, Vector3(lado, 0, 0))
		letrero(s, "50000 L", Vector3(lado * (R + 0.06), y, zm), Vector3(0, 0, lado * -1.0), 0.74, Vector3(lado, 0, 0), Color(0.98, 0.98, 0.95))
		# rombo de inflamable
		for q in [[0.36, Color(0.97, 0.97, 0.95), 0.05], [0.31, Color(0.88, 0.12, 0.08), 0.06]]:
			var c := Vector3(lado * (R + float(q[2])), y, z1 + 1.2)
			var h: float = q[0]
			s.cuad(c + Vector3(0, h, 0), c + Vector3(0, 0, h), c - Vector3(0, h, 0), c - Vector3(0, 0, h), q[1], M.LISA, Vector3(lado, 0, 0))
		M.t(s, Vector3(lado * (R + 0.065), y - 0.12, z1 + 1.2), Vector3(lado * (R + 0.065), y + 0.17, z1 + 1.2), 0.1, 0.012, Color(1.0, 0.85, 0.3), 6, M.LISA)
		# larguero, cajones de mangueras, defensa lateral y ruedas gemelas
		M.b(s, Vector3(lado * 0.5, 0.92, zm - 0.4), Vector3(0.16, 0.26, 12.0), NEGRO)
		M.b(s, Vector3(lado * 1.12, 0.78, zt - 4.6), Vector3(0.36, 0.42, 1.9), ACERO, 0, 0, 0, false, M.LAMAS)
		M.b(s, Vector3(lado * 1.2, 0.66, zt - 7.7), Vector3(0.06, 0.34, 3.6), nar)
		for z in [zt - 2.6, zt - 10.7, zt - 12.0, zt - 13.3]:
			M.rueda(s, Vector3(lado * 0.98, 0.56, z), Vector3(lado, 0, 0), 0.56, 0.62, 9, M.BANDA_TACOS, 14)
		for z in [zt - 2.6, zt - 12.0]:
			M.b(s, Vector3(lado * 1.02, 1.2, z), Vector3(0.7, 0.06, 1.3 if z > zt - 5.0 else 3.9), NEGRO, 0.14, 0.14)
		for k in 7:
			M.b(s, Vector3(lado * 1.3, 1.06, lerpf(z0 - 0.6, z1 + 0.4, k / 6.0)), Vector3(0.05, 0.08, 0.14), Color(1.0, 0.62, 0.1))
		M.b(s, Vector3(lado * 0.95, 0.95, z1 - 0.12), Vector3(0.42, 0.2, 0.07), M.C_ROJO)
	M.b(s, Vector3(0, 0.95, z1 - 0.06), Vector3(2.5, 0.28, 0.08), nar)
	# pasarela con barandilla, bocas de llenado y escalera
	M.b(s, Vector3(0, y + R + 0.05, zm), Vector3(0.72, 0.05, 11.2), ACERO, 0, 0, 0, false, M.DIAMANTE)
	for k in 5:
		var zb := lerpf(z0 - 1.2, z1 + 1.2, k / 4.0)
		M.t(s, Vector3(0, y + R, zb), Vector3(0, y + R + 0.2, zb), 0.3, 0.28, nar, 14)
		M.t(s, Vector3(0, y + R + 0.2, zb), Vector3(0, y + R + 0.25, zb), 0.2, 0.18, M.C_CROMO, 12)
	for lado in [-1.0, 1.0]:
		M.t(s, Vector3(lado * 0.4, y + R + 0.42, zm + 5.5), Vector3(lado * 0.4, y + R + 0.42, zm - 5.5), 0.022, 0.022, AMARILLO, 5)
		for k in 6:
			var zp := zm + 5.5 - k * 2.2
			M.t(s, Vector3(lado * 0.4, y + R - 0.02, zp), Vector3(lado * 0.4, y + R + 0.42, zp), 0.02, 0.02, AMARILLO, 5)
		M.t(s, Vector3(lado * 0.22, 1.0, z1 - 0.42), Vector3(lado * 0.22, y + R + 0.3, z1 - 0.3), 0.028, 0.028, ACERO, 6, M.METAL)
	for k in 8:
		var yy := 1.15 + k * 0.33
		M.t(s, Vector3(-0.22, yy, z1 - 0.42 + 0.12 * (yy - 1.0) / 2.8), Vector3(0.22, yy, z1 - 0.42 + 0.12 * (yy - 1.0) / 2.8), 0.02, 0.02, ACERO, 5, M.METAL)
	# manguera de combustible hasta el coche y enganche para el siguiente
	M.t(s, Vector3(0.1, 1.0, zt + 0.1), Vector3(0.12, 0.9, zt - 1.2), 0.055, 0.055, NEGRO, 6)
	M.t(s, Vector3(0.12, 0.9, zt - 1.2), Vector3(0.1, y - R + 0.1, z0 - 0.3), 0.055, 0.055, NEGRO, 6)
	M.b(s, Vector3(0, 0.66, z1 - 0.25), Vector3(0.18, 0.16, 0.6), HIERRO)


static func _dinosaurio(s: RefCounted, p: Vector3) -> void:
	# T-Rex hinchable: barriga, cola, cuello y cabezón con dientes
	var v := Color(0.35, 0.72, 0.28)
	var cl := Color(0.85, 0.88, 0.5)
	M.bola(s, p + Vector3(0, 0.78, 0), Vector3(0.42, 0.52, 0.55), v, 12)
	M.bola(s, p + Vector3(0, 0.72, 0.14), Vector3(0.32, 0.42, 0.46), cl, 10)
	M.t(s, p + Vector3(0, 0.75, -0.4), p + Vector3(0, 0.6, -1.0), 0.3, 0.17, v, 10)
	M.t(s, p + Vector3(0, 0.6, -1.0), p + Vector3(0, 0.8, -1.5), 0.17, 0.02, v, 10)
	M.t(s, p + Vector3(0, 1.1, 0.2), p + Vector3(0, 1.65, 0.42), 0.26, 0.2, v, 10)
	M.bola(s, p + Vector3(0, 1.78, 0.45), Vector3(0.26, 0.25, 0.3), v, 10)
	M.b(s, p + Vector3(0, 1.78, 0.82), Vector3(0.36, 0.2, 0.5), v)
	M.b(s, p + Vector3(0, 1.56, 0.76), Vector3(0.32, 0.09, 0.48), v * 0.85)
	for lado in [-1.0, 1.0]:
		M.bola(s, p + Vector3(lado * 0.17, 1.96, 0.58), Vector3(0.09, 0.09, 0.09), Color.WHITE, 8)
		M.bola(s, p + Vector3(lado * 0.19, 1.97, 0.65), Vector3(0.045, 0.05, 0.04), NEGRO, 6)
		M.t(s, p + Vector3(lado * 0.3, 1.05, 0.42), p + Vector3(lado * 0.28, 0.98, 0.72), 0.07, 0.05, v, 6)
		M.bola(s, p + Vector3(lado * 0.32, 0.36, 0.02), Vector3(0.19, 0.3, 0.26), v, 8)
		M.b(s, p + Vector3(lado * 0.32, 0.07, 0.16), Vector3(0.24, 0.13, 0.46), v * 0.9)
		for k in 4:
			M.t(s, p + Vector3(lado * 0.15, 1.69, 0.62 + k * 0.12), p + Vector3(lado * 0.15, 1.61, 0.62 + k * 0.12), 0.028, 0.004, Color.WHITE, 5)
	for k in 5:
		M.t(s, p + Vector3(0, 1.28 - k * 0.1, -0.02 - k * 0.24), p + Vector3(0, 1.48 - k * 0.12, -0.1 - k * 0.25), 0.08, 0.01, NARANJA, 5)


# ------------------------------------------------------------------ cosas de casa

static func _casa(s: RefCounted, id: String, info: Dictionary, base: float, cap: float) -> void:
	var te: float = info["techo"]
	var L: float = info["largo"]
	var A: float = info["ancho"]
	var h := L * 0.5
	match id:
		"tostadora":
			tostadora(s, Vector3(0, cap + 0.24, h * 0.62))
		"olla":
			olla(s, Vector3(0, te, -0.35))
		"microondas":
			var c := Vector3(0, te + 0.27, -0.3)
			_electro(s, c, Vector3(0.9, 0.52, 0.6))
			M.b(s, c + Vector3(-0.12, 0.01, 0.302), Vector3(0.58, 0.36, 0.015), Color.WHITE, 0, 0, 0, false, M.VIDRIO)
			M.b(s, c + Vector3(0.31, 0.13, 0.302), Vector3(0.17, 0.08, 0.012), Color(0.1, 1.0, 0.3, 0.75), 0, 0, 0, false, M.LISA)
			for j in 3:
				for i in 3:
					M.b(s, c + Vector3(0.25 + i * 0.06, 0.02 - j * 0.07, 0.305), Vector3(0.045, 0.045, 0.012), Color(0.75, 0.77, 0.8))
			M.b(s, c + Vector3(0.18, 0.01, 0.32), Vector3(0.025, 0.34, 0.03), M.C_CROMO)
			# antena parabólica hecha con papel de plata
			M.t(s, c + Vector3(0, 0.26, -0.1), c + Vector3(0, 0.42, -0.1), 0.02, 0.02, HIERRO, 6)
			M.t(s, c + Vector3(0, 0.42, -0.1), c + Vector3(0, 0.52, 0.06), 0.08, 0.26, M.C_CROMO, 14, M.CROMO_C, M.METAL)
		"roomba":
			# rampa de lanzamiento en el capó con el robot puesto
			var c := Vector3(0, cap + 0.1, h * 0.62)
			M.co(s, c, Vector3(0.3, 0, 0), Vector3(0, 0.02, 0), Vector3(0, -0.07, 0.42), ACERO, M.DIAMANTE)
			for lado in [-1.0, 1.0]:
				M.co(s, c + Vector3(lado * 0.31, 0.05, 0), Vector3(0.015, 0, 0), Vector3(0, 0.05, 0), Vector3(0, -0.07, 0.42), AMARILLO)
			roomba(s, c + Vector3(0, 0.1, 0.02))
		"vater":
			vater(s, Vector3(0, base + 0.28, -h - 0.42))
		"tendedero":
			# dos postes con cuerdas y la colada de la abuela
			var y := te + 1.15
			var z := -h * 0.72
			for lado in [-1.0, 1.0]:
				M.t(s, Vector3(lado * A * 0.44, te - 0.5, z), Vector3(lado * A * 0.44, y + 0.05, z), 0.03, 0.03, ACERO, 8, M.METAL)
				M.t(s, Vector3(lado * A * 0.44, y, z - 0.3), Vector3(lado * A * 0.44, y, z + 0.3), 0.022, 0.022, ACERO, 6, M.METAL)
			for dz in [-0.25, 0.25]:
				M.t(s, Vector3(-A * 0.44, y, z + dz), Vector3(A * 0.44, y, z + dz), 0.008, 0.008, BLANCO, 5)
			bragas(s, Vector3(-A * 0.2, y, z - 0.25), 0.34, Color(1.0, 0.55, 0.7))
			calzoncillos(s, Vector3(A * 0.2, y, z - 0.25), 0.36)
			camiseta(s, Vector3(0, y, z + 0.25), 0.42, Color(0.35, 0.6, 0.95))
		"piano":
			piano(s, Vector3(0, te + 0.04, -0.35))
		"extintor":
			for x in [-0.3, 0.3]:
				extintor(s, Vector3(x, cap - 0.06, -h - 0.16))
		"batidora":
			# vaso de cristal con batido, cuchillas y base con botones, clavada en el capó
			var c := Vector3(-0.05, cap, h * 0.58)
			M.t(s, c, c + Vector3(0, 0.22, 0), 0.24, 0.2, Color(0.85, 0.15, 0.12), 14)
			M.t(s, c + Vector3(0, 0.22, 0), c + Vector3(0, 0.27, 0), 0.14, 0.14, M.C_CROMO, 12)
			M.t(s, c + Vector3(0, 0.27, 0), c + Vector3(0, 0.62, 0), 0.15, 0.21, Color(1.0, 0.55, 0.65), 14, M.LISA)
			M.t(s, c + Vector3(0, 0.62, 0), c + Vector3(0, 0.76, 0), 0.212, 0.23, Color(0.85, 0.92, 0.97), 14, M.VIDRIO)
			M.t(s, c + Vector3(0, 0.76, 0), c + Vector3(0, 0.82, 0), 0.24, 0.22, NEGRO, 14)
			M.t(s, c + Vector3(0.2, 0.36, 0), c + Vector3(0.32, 0.5, 0), 0.025, 0.025, Color(0.85, 0.92, 0.97), 6)
			M.t(s, c + Vector3(0.32, 0.5, 0), c + Vector3(0.22, 0.68, 0), 0.025, 0.025, Color(0.85, 0.92, 0.97), 6)
			for k in 3:
				M.t(s, c + Vector3(-0.09 + k * 0.09, 0.1, 0.2), c + Vector3(-0.09 + k * 0.09, 0.1, 0.24), 0.028, 0.028, BLANCO, 8)
		"colchon_casa":
			# colchón de matrimonio atado delante y otro detrás
			for f in [1.0, -1.0]:
				var z: float = f * (h + 0.22)
				M.redonda(s, Vector3(0, base + 0.42, z), Vector3(A * 1.04, 0.86, 0.3), 0.12, Color.WHITE, [M.RAYAS, M.RAYAS, M.RAYAS, M.RAYAS])
				for x in [-A * 0.28, A * 0.28]:
					M.b(s, Vector3(x, base + 0.42, z), Vector3(0.06, 0.88, 0.33), Color(0.9, 0.35, 0.1))
		"tabla_planchar":
			# tabla en el costado (forro de flores), la plancha encima del techo y las patas plegadas
			for lado in [-1.0, 1.0]:
				var x: float = lado * (A * 0.5 + 0.12)
				M.b(s, Vector3(x, base + 0.02, -0.15), Vector3(0.34, 0.05, L * 0.72), Color.WHITE, 0.0, 0.0, 0.0, false, M.FLORES)
				M.t(s, Vector3(x, base + 0.02, L * 0.2), Vector3(x, base + 0.05, L * 0.34), 0.17, 0.04, Color.WHITE, 10, M.FLORES)
				M.t(s, Vector3(x, base - 0.02, 0.6), Vector3(x * 0.8, base - 0.12, -0.7), 0.018, 0.018, ACERO, 5)
			plancha(s, Vector3(0, te + 0.02, -0.1))
		"despertador":
			despertador(s, Vector3(A * 0.24, cap + 0.02, h * 0.5), 0.24)
		"aspiradora":
			# aspirador de trineo en un lado, con la manguera hasta la boca de delante
			var c := Vector3(-A * 0.5 - 0.18, base + 0.18, 0.1)
			M.redonda(s, c, Vector3(0.36, 0.34, 0.66), 0.14, Color(0.2, 0.45, 0.85))
			M.t(s, c + Vector3(-0.05, 0.16, -0.1), c + Vector3(-0.05, 0.2, -0.1), 0.1, 0.1, NEGRO, 10)
			for z in [-0.2, 0.2]:
				M.t(s, c + Vector3(-0.2, -0.14, z), c + Vector3(-0.14, -0.14, z), 0.1, 0.1, NEGRO, 10)
			var prev := c + Vector3(0, 0.1, 0.32)
			for q in [Vector3(-A * 0.5 - 0.22, base + 0.42, h * 0.45), Vector3(-A * 0.5 - 0.12, base + 0.3, h * 0.8), Vector3(-A * 0.36, base + 0.05, h + 0.25)]:
				M.t(s, prev, q, 0.055, 0.055, Color(0.3, 0.3, 0.32), 8, M.BANDA_MIXTA)
				M.bola(s, q, Vector3(0.06, 0.06, 0.06), Color(0.3, 0.3, 0.32), 6)
				prev = q
			M.b(s, prev + Vector3(0.1, -0.08, 0.12), Vector3(0.62, 0.12, 0.2), Color(0.2, 0.45, 0.85), 0.08, 0.0, 0.06)
			M.b(s, prev + Vector3(0.1, -0.14, 0.14), Vector3(0.58, 0.03, 0.18), NEGRO)


# las sueltas también se usan como objeto volando o tirado en la pista (Armas.gd)

static func tostadora(s: RefCounted, c: Vector3) -> void:
	M.redonda(s, c, Vector3(0.62, 0.4, 0.36), 0.12, M.C_CROMO, [M.CROMO_C, M.CROMO_C, M.CROMO_C, M.METAL])
	M.b(s, c + Vector3(0, -0.19, 0), Vector3(0.64, 0.06, 0.38), NEGRO)
	for z in [-0.075, 0.075]:
		M.b(s, c + Vector3(0, 0.2, z), Vector3(0.44, 0.012, 0.055), Color(0.02, 0.02, 0.02))
		rebanada(s, c + Vector3(0, 0.26, z), Vector3(1, 0, 0), Vector3(0, 1, 0), 0.17)
	M.b(s, c + Vector3(0.33, 0.05, 0), Vector3(0.06, 0.05, 0.1), NEGRO)
	M.t(s, c + Vector3(0.31, -0.1, 0.09), c + Vector3(0.34, -0.1, 0.09), 0.03, 0.03, ROJO, 8)


static func rebanada(s: RefCounted, c: Vector3, x: Vector3, y: Vector3, r: float) -> void:
	var z := x.cross(y)
	M.co(s, c - y * r * 0.15, x * r, y * r * 0.85, z * r * 0.13, Color(0.72, 0.42, 0.16), M.LISA)
	M.co(s, c + y * r * 0.72, x * r * 0.82, y * r * 0.2, z * r * 0.13, Color(0.72, 0.42, 0.16), M.LISA)
	for f in [-1.0, 1.0]:
		M.co(s, c + z * r * 0.13 * f, x * r * 0.82, y * r * 0.74, z * r * 0.02, Color(0.95, 0.76, 0.42), M.LISA)


static func olla(s: RefCounted, c: Vector3) -> void:
	M.t(s, c + Vector3(0, 0.03, 0), c + Vector3(0, 0.48, 0), 0.4, 0.42, M.C_CROMO, 20, M.CROMO_C, M.METAL)
	M.t(s, c + Vector3(0, 0.48, 0), c + Vector3(0, 0.53, 0), 0.44, 0.44, HIERRO, 20)
	M.t(s, c + Vector3(0, 0.53, 0), c + Vector3(0, 0.62, 0), 0.42, 0.2, M.C_CROMO, 20, M.CROMO_C, M.METAL)
	M.b(s, c + Vector3(0, 0.68, 0), Vector3(0.6, 0.08, 0.12), NEGRO)
	M.t(s, c + Vector3(0.2, 0.6, 0.12), c + Vector3(0.2, 0.74, 0.12), 0.035, 0.05, ROJO, 8)
	for lado in [-1.0, 1.0]:
		M.b(s, c + Vector3(lado * 0.52, 0.42, 0), Vector3(0.2, 0.07, 0.13), NEGRO)
	# manómetro
	M.t(s, c + Vector3(0, 0.28, 0.4), c + Vector3(0, 0.28, 0.46), 0.1, 0.1, BLANCO, 12, M.METAL, M.FARO_R)
	M.b(s, c + Vector3(0.02, 0.3, 0.465), Vector3(0.015, 0.08, 0.01), ROJO)


static func roomba(s: RefCounted, c: Vector3) -> void:
	M.t(s, c + Vector3(0, -0.045, 0), c + Vector3(0, 0.05, 0), 0.25, 0.25, Color(0.14, 0.14, 0.16), 18)
	M.t(s, c + Vector3(0, 0.05, 0), c + Vector3(0, 0.065, 0), 0.22, 0.2, Color(0.8, 0.82, 0.85), 18, M.METAL, M.METAL)
	M.t(s, c + Vector3(0, 0.065, 0), c + Vector3(0, 0.085, 0), 0.06, 0.05, Color(0.1, 0.9, 1.0, 0.75), 10, M.LISA, M.LISA)
	for lado in [-1.0, 1.0]:
		# ojos cabreados y cuchillas
		M.bola(s, c + Vector3(lado * 0.085, 0.09, 0.15), Vector3(0.045, 0.045, 0.035), Color(1.0, 0.95, 0.9), 8)
		M.bola(s, c + Vector3(lado * 0.08, 0.09, 0.18), Vector3(0.02, 0.022, 0.015), ROJO, 6)
		M.co(s, c + Vector3(lado * 0.085, 0.135, 0.17), Vector3(0.045, -0.018 * lado, 0), Vector3(0, 0.01, 0), Vector3(0, 0, 0.02), NEGRO)
		M.t(s, c + Vector3(lado * 0.12, -0.02, 0.22), c + Vector3(lado * 0.2, -0.02, 0.42), 0.03, 0.004, M.C_CROMO, 5)


static func vater(s: RefCounted, c: Vector3) -> void:
	var p := Color(0.98, 0.98, 1.0)
	M.t(s, c + Vector3(0, -0.24, 0), c + Vector3(0, 0.0, -0.02), 0.13, 0.19, p, 14)
	M.t(s, c + Vector3(0, 0.0, -0.02), c + Vector3(0, 0.2, -0.05), 0.19, 0.27, p, 16, M.LISA, M.LISA)
	M.t(s, c + Vector3(0, 0.2, -0.05), c + Vector3(0, 0.24, -0.05), 0.3, 0.3, Color(0.85, 0.72, 0.5), 16, M.MADERA, M.MADERA)
	M.t(s, c + Vector3(0, 0.235, -0.05), c + Vector3(0, 0.245, -0.05), 0.19, 0.19, Color(0.25, 0.6, 0.9), 14, M.LISA, M.LISA)
	M.b(s, c + Vector3(0, 0.42, 0.26), Vector3(0.5, 0.42, 0.2), p, 0.02, 0.0, 0.02)
	M.b(s, c + Vector3(0, 0.65, 0.26), Vector3(0.54, 0.05, 0.24), p)
	M.t(s, c + Vector3(0, 0.67, 0.26), c + Vector3(0, 0.71, 0.26), 0.05, 0.045, M.C_CROMO, 10)
	M.co(s, c + Vector3(0, 0.44, 0.12), Vector3(0.26, 0, 0), Vector3(0, 0.22, 0.03), Vector3(0, 0, 0.018), Color(0.85, 0.72, 0.5), M.MADERA)
	# el rollo de papel
	M.t(s, c + Vector3(0.3, 0.32, 0.2), c + Vector3(0.44, 0.32, 0.2), 0.08, 0.08, Color.WHITE, 10)
	M.b(s, c + Vector3(0.37, 0.2, 0.12), Vector3(0.12, 0.22, 0.008), Color.WHITE)


## Las prendas cuelgan de la cuerda: c es el punto de la pinza
static func bragas(s: RefCounted, c: Vector3, r: float, col: Color) -> void:
	_tela(s, [c + Vector3(-r, 0, 0), c + Vector3(r, 0, 0), c + Vector3(r * 0.92, -r * 0.45, 0), c + Vector3(r * 0.3, -r * 1.05, 0), c + Vector3(-r * 0.3, -r * 1.05, 0), c + Vector3(-r * 0.92, -r * 0.45, 0)], col)
	M.b(s, c + Vector3(0, -0.02, 0), Vector3(r * 2.0, 0.04, 0.02), Color.WHITE)
	_pinzas(s, c, r)


static func calzoncillos(s: RefCounted, c: Vector3, r: float) -> void:
	var col := Color(0.97, 0.97, 0.95)
	_tela(s, [c + Vector3(-r, 0, 0), c + Vector3(r, 0, 0), c + Vector3(r * 1.1, -r * 1.2, 0), c + Vector3(r * 0.2, -r * 1.2, 0), c + Vector3(0, -r * 0.75, 0), c + Vector3(-r * 0.2, -r * 1.2, 0), c + Vector3(-r * 1.1, -r * 1.2, 0)], col)
	for k in 5:
		M.t(s, c + Vector3(-r * 0.7 + k * r * 0.34, -r * (0.35 + 0.3 * (k % 2)), -0.012), c + Vector3(-r * 0.7 + k * r * 0.34, -r * (0.35 + 0.3 * (k % 2)), 0.012), 0.035, 0.035, ROJO, 8)
	M.b(s, c + Vector3(0, -0.03, 0), Vector3(r * 2.0, 0.06, 0.02), Color(0.2, 0.35, 0.75))
	_pinzas(s, c, r)


static func camiseta(s: RefCounted, c: Vector3, r: float, col: Color) -> void:
	_tela(s, [c + Vector3(-r * 0.6, 0, 0), c + Vector3(r * 0.6, 0, 0), c + Vector3(r * 0.6, -r * 1.5, 0), c + Vector3(-r * 0.6, -r * 1.5, 0)], col)
	for lado in [-1.0, 1.0]:
		_tela(s, [c + Vector3(lado * r * 0.55, 0, 0), c + Vector3(lado * r * 1.1, -r * 0.4, 0), c + Vector3(lado * r * 0.95, -r * 0.65, 0), c + Vector3(lado * r * 0.55, -r * 0.4, 0)], col * 0.92)
	s.cuad(c + Vector3(-r * 0.35, -r * 0.95, 0.012), c + Vector3(r * 0.35, -r * 0.95, 0.012), c + Vector3(r * 0.35, -r * 0.45, 0.012), c + Vector3(-r * 0.35, -r * 0.45, 0.012), Color.WHITE, M.dorsal(0), Vector3(0, 0, 1))
	_pinzas(s, c, r * 0.6)


static func _tela(s: RefCounted, p: Array, col: Color) -> void:
	var cen := Vector3.ZERO
	for q in p:
		cen += q
	cen /= p.size()
	for i in p.size():
		for f in [1.0, -1.0]:
			s.trian(cen + Vector3(0, 0, 0.03 * f), p[i], p[(i + 1) % p.size()], col if f > 0.0 else col * 0.88, M.LISA, Vector3(0, 0, f))


static func _pinzas(s: RefCounted, c: Vector3, r: float) -> void:
	for lado in [-0.8, 0.8]:
		M.b(s, c + Vector3(lado * r, 0.01, 0), Vector3(0.025, 0.09, 0.035), Color(0.95, 0.75, 0.2))


static func piano(s: RefCounted, c: Vector3) -> void:
	var n := Color(0.05, 0.05, 0.055)
	M.b(s, c + Vector3(0, 0.55, -0.16), Vector3(1.35, 1.0, 0.42), n)
	M.b(s, c + Vector3(0, 1.07, -0.16), Vector3(1.42, 0.05, 0.48), n)
	M.b(s, c + Vector3(0, 0.45, 0.16), Vector3(1.35, 0.12, 0.34), n)
	M.b(s, c + Vector3(0, 0.525, 0.2), Vector3(1.22, 0.035, 0.24), Color(0.97, 0.96, 0.92))
	for k in 13:
		if k % 7 not in [2, 6]:
			M.b(s, c + Vector3(-0.54 + k * 0.09, 0.555, 0.15), Vector3(0.045, 0.04, 0.15), n)
	M.b(s, c + Vector3(0, 0.72, 0.06), Vector3(0.5, 0.26, 0.02), Color(0.97, 0.95, 0.88))
	for lado in [-1.0, 1.0]:
		M.b(s, c + Vector3(lado * 0.62, 0.22, 0.24), Vector3(0.09, 0.4, 0.09), n)
		M.t(s, c + Vector3(lado * 0.4, 0.85, 0.05), c + Vector3(lado * 0.4, 0.95, 0.13), 0.02, 0.03, Color(0.9, 0.7, 0.3), 6)
		for z in [-0.3, 0.24]:
			M.t(s, c + Vector3(lado * 0.62 - 0.02, 0.03, z), c + Vector3(lado * 0.62 + 0.02, 0.03, z), 0.05, 0.05, Color(0.8, 0.62, 0.25), 8)


static func extintor(s: RefCounted, c: Vector3) -> void:
	M.t(s, c + Vector3(0, -0.26, 0), c + Vector3(0, 0.22, 0), 0.12, 0.12, ROJO, 14)
	M.bola(s, c + Vector3(0, 0.22, 0), Vector3(0.12, 0.09, 0.12), ROJO, 12)
	M.t(s, c + Vector3(0, 0.29, 0), c + Vector3(0, 0.36, 0), 0.04, 0.04, HIERRO, 8)
	M.b(s, c + Vector3(0, 0.4, -0.05), Vector3(0.05, 0.05, 0.22), NEGRO)
	M.t(s, c + Vector3(0, 0.34, -0.05), c + Vector3(0.12, 0.05, -0.14), 0.022, 0.022, NEGRO, 6)
	M.t(s, c + Vector3(0.12, 0.05, -0.14), c + Vector3(0.12, -0.12, -0.28), 0.025, 0.06, NEGRO, 8)
	M.b(s, c + Vector3(0, 0, -0.118), Vector3(0.14, 0.18, 0.012), BLANCO)


static func plancha(s: RefCounted, c: Vector3) -> void:
	M.b(s, c + Vector3(0, 0.03, 0), Vector3(0.26, 0.05, 0.5), M.C_CROMO)
	M.t(s, c + Vector3(0, 0.03, 0.25), c + Vector3(0, 0.03, 0.42), 0.125, 0.015, M.C_CROMO, 8)
	M.b(s, c + Vector3(0, 0.13, -0.03), Vector3(0.24, 0.16, 0.44), Color(0.2, 0.7, 0.75), 0.18, 0.02, 0.05)
	M.t(s, c + Vector3(0, 0.2, -0.2), c + Vector3(0, 0.33, -0.2), 0.03, 0.03, NEGRO, 6)
	M.t(s, c + Vector3(0, 0.33, -0.22), c + Vector3(0, 0.33, 0.1), 0.035, 0.035, NEGRO, 8)
	M.t(s, c + Vector3(0, 0.2, 0.08), c + Vector3(0, 0.33, 0.1), 0.03, 0.03, NEGRO, 6)


static func despertador(s: RefCounted, c: Vector3, r: float) -> void:
	var y := c + Vector3(0, r * 1.25, 0)
	M.t(s, y + Vector3(0, 0, -r * 0.4), y + Vector3(0, 0, r * 0.4), r, r, ROJO, 18, M.LISA, M.LISA)
	M.t(s, y + Vector3(0, 0, r * 0.4), y + Vector3(0, 0, r * 0.44), r * 0.86, r * 0.86, BLANCO, 18, M.LISA, M.LISA)
	for k in 12:
		var a := k * TAU / 12.0
		M.co(s, y + Vector3(sin(a), cos(a), 0) * r * 0.72 + Vector3(0, 0, r * 0.45), Vector3(sin(a), cos(a), 0) * r * 0.08, Vector3(cos(a), -sin(a), 0) * r * 0.025, Vector3(0, 0, 0.004), NEGRO)
	M.co(s, y + Vector3(0, r * 0.22, r * 0.47), Vector3(r * 0.03, 0, 0), Vector3(0, r * 0.28, 0), Vector3(0, 0, 0.004), NEGRO)
	M.co(s, y + Vector3(r * 0.17, r * 0.1, r * 0.47), Vector3(r * 0.2, r * 0.12, 0), Vector3(-r * 0.02, r * 0.035, 0), Vector3(0, 0, 0.004), NEGRO)
	for lado in [-1.0, 1.0]:
		M.bola(s, y + Vector3(lado * r * 0.6, r * 1.02, 0), Vector3(r * 0.42, r * 0.32, r * 0.42), M.C_CROMO, 10)
		M.t(s, y + Vector3(lado * r * 0.55, -r * 0.75, 0), y + Vector3(lado * r * 0.8, -r * 1.25, 0), r * 0.08, r * 0.06, M.C_CROMO, 6)
	M.t(s, y + Vector3(0, r, 0), y + Vector3(0, r * 1.35, 0), r * 0.05, r * 0.05, HIERRO, 6)
	M.bola(s, y + Vector3(0, r * 1.35, 0), Vector3(r * 0.13, r * 0.13, r * 0.13), HIERRO, 6)
