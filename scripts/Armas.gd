class_name Armas
extends Node3D
## Torretas, minas y bombas. Quien tiene la autoridad (juego local o anfitrión online) calcula los impactos;
## los demás solo ven los efectos. Los coches de otros jugadores reciben el golpe por la red (señal "golpe").

signal evento(d: Dictionary)          # para mandar a los clientes: crear / boom
signal golpe(coche_id: int, efecto: String, extra: Vector3)

const M := preload("res://scripts/Malla.gd")
const Piezas := preload("res://scripts/Piezas.gd")
const Locas := preload("res://scripts/Locas.gd")
const SORPRESAS := ["guante", "tarta", "mina", "encoge", "gallina", "guante", "disco"]          # lo que puede llevar un paquete
const PORTAS := [1.75, 0.65, -0.45, -1.55]          # los cañones del barco pirata
var _log := OS.get_environment("PYC_USA") != ""   # TODO-TESTEO
var carrera
var autoridad := true
var objetos := {}                     # oid -> {"tipo", "pos", "vel", "dueno", "nodo", "t"}
var _cd := {}
var _oid := 0
static var _mat_luz: StandardMaterial3D


## Mira si el coche quiere y puede disparar. Devuelve el disparo a crear o {}.
const Son := preload("res://scripts/Audio.gd")
const Calle := preload("res://scripts/Calle.gd")
const SON_CREA := {"piel": "clic", "batido": "clic", "pizza": "clic", "farolillo": "clic", "cubito": "clic", "loncha": "clic", "campanazo": "campana", "bocinazo": "claxon", "vendaval": "vapor", "pulso": "encoge", "castana": "clic", "garrafa": "aterriza", "chapa": "herramienta", "clavos": "disparo", "perfora": "disparo", "escopeta": "disparo", "arpon": "gancho", "mina": "herramienta", "aceite": "salpica", "pinchos": "herramienta", "cohete": "misil", "misil": "misil", "proyectil": "canon", "obus": "canon", "bolaza": "canon", "bala": "canon",
	"bomba": "clic", "vaca": "vaca", "cerdo": "cerdo", "noria": "yunque", "gallina": "gallina", "clueca": "gallina", "botella": "vapor", "sandia": "clic", "harina": "clic", "tarta": "clic", "col": "clic", "te": "vapor", "meteoro": "meteoro", "agujero": "agujero", "charco": "salpica", "pilum": "clic", "caja": "clic", "fardo": "aterriza", "cochecito": "claxon", "flecha": "clic", "jabalina": "clic", "bocata": "clic", "musicazo": "yunque"}


func intentar(c: CocheSim, dt: float) -> Dictionary:
	var cd: float = _cd.get(c.id, 0.0) - dt
	_cd[c.id] = cd
	if not c.disparar or c.arma == "" or c.municion <= 0 or cd > 0.0 or c.volcado_t > 0.0:
		return {}
	var fwd := c.adelante()
	var techo := c.pos + Vector3(0, 1.9, 0)
	match c.arma:
		"clavos", "perfora", "escopeta", "arpon":
			var obj: CocheSim = _objetivo(c)
			if obj == null:
				if c.aviso_t <= 0.0:
					c.avisar("Nadie a tiro delante", 0.5)
				return {}
			_cd[c.id] = 0.35
			c.municion -= 1
			var destino := obj.pos + Vector3(0, 0.8, 0) + obj.vel * (obj.pos.distance_to(c.pos) / 140.0)
			return {"tipo": c.arma, "pos": techo, "vel": (destino - techo).normalized() * 140.0, "dueno": c.id}
		"minas":
			_cd[c.id] = 0.8
			c.municion -= 1
			var p := c.pos - fwd * 3.2
			return {"tipo": "mina", "pos": p, "vel": Vector3.ZERO, "dueno": c.id}
		"paquetes":
			_cd[c.id] = 0.7
			c.municion -= 1
			return {"tipo": "paquete", "pos": c.pos - fwd * (c.semi + c.radio_c + 0.8), "vel": Vector3.ZERO, "dueno": c.id}
		"aceite":
			_cd[c.id] = 0.8
			c.municion -= 1
			return {"tipo": "aceite", "pos": c.pos - fwd * 3.5, "vel": Vector3.ZERO, "dueno": c.id}
		"alfombra_pinchos":
			_cd[c.id] = 0.9
			c.municion -= 1
			return {"tipo": "pinchos", "pos": c.pos - fwd * 3.5, "vel": fwd, "dueno": c.id}
		"cortina_humo":
			_cd[c.id] = 1.5
			c.municion -= 1
			return {"tipo": "humo", "pos": c.pos - fwd * 4.0, "vel": Vector3.ZERO, "dueno": c.id}
		"cohetes":
			_cd[c.id] = 1.0
			c.municion -= 1
			return {"tipo": "cohete", "pos": techo + fwd * 1.5, "vel": fwd * (maxf(c.vf, 0.0) + 55.0), "dueno": c.id}
		"bombas":
			_cd[c.id] = 1.2
			c.municion -= 1
			return {"tipo": "bomba", "pos": techo, "vel": fwd * (maxf(c.vf, 0.0) + 16.0) + Vector3(0, 9.0, 0), "dueno": c.id}
	return _intentar_loca(c, fwd)


## Las absurdas y las que traen de serie los tanques
func _intentar_loca(c: CocheSim, fwd: Vector3) -> Dictionary:
	var v0 := maxf(c.vf, 0.0)
	var boca := c.pos + Vector3(0, minf(c.alto_total, 4.0) + 0.4 + c.elev, 0)
	var morro := c.semi + c.radio_c
	var d := {}
	var espera := 1.0
	match c.arma:
		"vacas":
			espera = 1.1
			d = {"tipo": "vaca", "pos": boca + fwd * 1.5, "vel": fwd * (v0 + 24.0) + Vector3(0, 8.0, 0)}
			for k in 5:
				c._son(300.0 - 22.0 * k, 0.11, k * 0.08)
		"gallinas":
			espera = 1.6
			d = {"tipo": "gallinas", "pos": c.pos + fwd * (morro + 0.8), "vel": fwd * (v0 + 9.0)}
			for k in 4:
				c._son(randf_range(900.0, 1500.0), 0.05, k * 0.07)
		"cerdos":
			espera = 3.0
			d = {"tipo": "cerdos", "pos": c.pos - fwd * (morro + 0.9), "vel": fwd * maxf(v0, 6.0)}
			c.suena("cerdo", 1.0)
		"noria":
			if c.noria_t > 0.0:
				return {}
			espera = 6.4
			d = {"tipo": "noria", "pos": c.pos + fwd * (morro + 3.4) + Vector3(0, 2.8, 0), "vel": fwd * (v0 + 24.0)}
			for k in 6:
				c._son([523.0, 659.0, 784.0, 1047.0, 784.0, 1047.0][k], 0.09, k * 0.08)
		"tartas":
			espera = 0.55
			var o := _objetivo(c)
			d = {"tipo": "tarta", "pos": boca, "vel": fwd * (v0 + 34.0) + Vector3(0, 5.0, 0), "obj": o.id if o else -1}
			c._son(420.0, 0.06, 0.0)
		"guante":
			espera = 0.9
			d = {"tipo": "guante", "pos": c.pos + fwd * morro + Vector3(0, 0.9, 0), "vel": fwd}
			c._son(700.0, 0.05, 0.0)
			c._son(1000.0, 0.06, 0.05)
		"yunque", "encoge":
			var o := _objetivo(c)
			if o == null:
				if c.aviso_t <= 0.0:
					c.avisar("Nadie a tiro delante", 0.5)
				return {}
			espera = 1.3
			if c.arma == "yunque":
				d = {"tipo": "yunque", "pos": o.pos + Vector3(0, 42.0, 0), "vel": Vector3.ZERO, "obj": o.id}
				for k in 9:
					c._son(1500.0 - 90.0 * k, 0.09, k * 0.13)
			else:
				d = {"tipo": "encoge", "pos": boca, "vel": Vector3.ZERO, "obj": o.id}
				for k in 6:
					c._son(1800.0 - 220.0 * k, 0.05, k * 0.04)
		"agujero":
			espera = 2.0
			d = {"tipo": "agujero", "pos": boca, "vel": fwd * (v0 + 30.0) + Vector3(0, 7.0, 0)}
			c._son(160.0, 0.2, 0.0)
		"disco":
			espera = 1.6
			d = {"tipo": "disco", "pos": boca, "vel": fwd * (v0 + 26.0) + Vector3(0, 10.0, 0)}
			for k in 8:
				c._son([523.0, 0.0, 659.0, 0.0, 784.0, 659.0, 784.0, 1047.0][k] + 1.0, 0.06, k * 0.09)
		"rayo":
			var cerca := _los_de_cerca(c, 34.0, 3)
			if cerca.is_empty():
				if c.aviso_t <= 0.0:
					c.avisar("Nadie lo bastante cerca", 0.5)
				return {}
			espera = 1.1
			d = {"tipo": "rayo", "pos": boca, "vel": Vector3.ZERO, "objs": cerca}
			for k in 7:
				c._son(randf_range(1200.0, 3200.0), 0.025, k * 0.03)
		"te":
			espera = 0.16
			d = {"tipo": "te", "pos": c.pos + fwd * (morro + 0.4) + Vector3(0, 3.0, 0), "vel": fwd * (v0 + 21.0) + Vector3(0, 1.5, 0)}
			c._son(2600.0 + randf() * 300.0, 0.03, 0.0)
		"coles":
			espera = 0.5
			d = {"tipo": "col", "pos": c.pos + fwd * (morro + 1.4) + Vector3(0, 1.5, 0), "vel": fwd * (v0 + 52.0) + Vector3(0, 2.5, 0)}
			c._son(130.0, 0.09, 0.0)
		"bombardas":
			# los doce cañones a la vez: el retroceso se anula solo, pero tiembla todo
			espera = 2.6
			d = {"tipo": "andanada", "pos": c.pos, "vel": Vector3(c.vel.x, 0, c.vel.z), "yaw": c.yaw}
			c.golpe = maxf(c.golpe, 0.8)
			c.golpe_dir = Vector3.ZERO
			for k in 6:
				c._son(58.0 + 9.0 * (k % 3), 0.22, k * 0.035)
		"andanada":
			# cuatro cañones por banda, casi a la vez
			espera = 1.7
			d = {"tipo": "banda", "pos": c.pos, "vel": Vector3(c.vel.x, 0, c.vel.z), "yaw": c.yaw}
			c.golpe = maxf(c.golpe, 0.6)
			c.golpe_dir = Vector3.ZERO
			for k in 6:
				c._son(64.0 + 11.0 * (k % 3), 0.2, k * 0.03)
		"pilum":
			# una lanza detrás de otra, cada una desde un soldado; si hay alguien delante, va hacia él
			espera = 0.2
			var lado := randf_range(-1.1, 1.1)
			var ini := c.pos + fwd * (morro * 0.6) + c.izquierda() * lado + Vector3(0, 2.4, 0)
			var o := _objetivo(c, 55.0)
			var hacia := fwd * (v0 + 42.0) + Vector3(0, 4.6, 0)
			if o != null:
				var tq := clampf(o.pos.distance_to(ini) / maxf(20.0, v0 + 42.0 - o.vel.dot(fwd)), 0.1, 1.6)
				hacia = (o.pos + o.vel * tq + Vector3(0, 0.6, 0) - ini) / tq + Vector3(0, 9.8 * tq * 0.5, 0)
			d = {"tipo": "pilum", "pos": ini, "vel": hacia}
			c._son(1500.0 + randf() * 500.0, 0.02, 0.0)
			c._son(700.0, 0.03, 0.02)
		"flechas":
			# desde lo alto del elefante: los dos arqueros por turnos, hacia cualquiera que no esté detrás
			espera = 0.42
			var of := _a_la_redonda(c, 70.0, -0.35)
			var li := 0.45 if c.municion % 2 == 0 else -0.45
			var inf := c.pos + fwd * 0.7 + c.izquierda() * li + Vector3(0, 4.95, 0)
			var hf := fwd * (v0 + 46.0) - Vector3(0, 1.0, 0)
			if of != null:
				var tq := clampf(of.pos.distance_to(inf) / 60.0, 0.08, 1.3)
				hf = (of.pos + of.vel * tq + Vector3(0, 0.6 + of.elev, 0) - inf) / tq + Vector3(0, 9.8 * tq * 0.5, 0)
				c.torre_yaw = wrapf(atan2(hf.x, hf.z) - c.yaw, -PI, PI)
			d = {"tipo": "flecha", "pos": inf, "vel": hf}
			c._son(1800.0 + randf() * 400.0, 0.02, 0.0)
		"jabalinas":
			espera = 0.62
			var oj := _objetivo(c, 60.0)
			var inj := c.pos + fwd * 0.9 - c.izquierda() * 0.35 + Vector3(0, 2.8, 0)
			var hj := fwd * (v0 + 44.0) + Vector3(0, 1.8, 0)
			if oj != null:
				var tq := clampf(oj.pos.distance_to(inj) / maxf(20.0, v0 + 44.0 - oj.vel.dot(fwd)), 0.1, 1.5)
				hj = (oj.pos + oj.vel * tq + Vector3(0, 0.6, 0) - inj) / tq + Vector3(0, 9.8 * tq * 0.5, 0)
			d = {"tipo": "jabalina", "pos": inj, "vel": hj}
			c._son(900.0, 0.03, 0.0)
		"torretas":
			# las tres torretas miran a cualquier lado: una andanada corta y a esperar
			espera = 0.24 if c.municion % 3 != 1 else 1.8
			var ob2 := _a_la_redonda(c, 85.0, -2.0)
			var hq := fwd
			var inq := c.pos + Vector3(0, 1.5, 0)
			if ob2 != null:
				hq = (ob2.pos + ob2.vel * (ob2.pos.distance_to(c.pos) / 95.0) + Vector3(0, 0.7 + ob2.elev, 0) - inq).normalized()
			c.torre_yaw = wrapf(atan2(hq.x, hq.z) - c.yaw, -PI, PI)
			d = {"tipo": "proyectil", "pos": inq + hq * 3.6, "vel": hq * 95.0}
			_retroceso(c, Vector3(hq.x, 0, hq.z).normalized(), 0.5)
		"bocatas":
			espera = 0.8
			var om := _objetivo(c, 60.0)
			var im := c.pos + fwd * (morro + 0.8) + Vector3(0, 2.0, 0)
			var hm := fwd * (v0 + 28.0) + Vector3(0, 4.6, 0)
			if om != null:
				var tq := clampf(om.pos.distance_to(im) / maxf(18.0, v0 + 30.0 - om.vel.dot(fwd)), 0.15, 1.7)
				hm = (om.pos + om.vel * tq + Vector3(0, 0.6, 0) - im) / tq + Vector3(0, 15.0 * tq * 0.5, 0)
			d = {"tipo": "bocata", "pos": im, "vel": hm}
		"musicazo":
			espera = 3.2
			d = {"tipo": "musicazo", "pos": c.pos + Vector3(0, 0.5, 0), "vel": Vector3.ZERO}
			c.golpe = maxf(c.golpe, 0.35)
			c.golpe_dir = Vector3.ZERO
			for k in 5:
				c._son([55.0, 55.0, 82.0, 55.0, 110.0][k], 0.16, k * 0.11)
		"canon_75":
			espera = 1.0
			d = {"tipo": "proyectil", "pos": c.pos + fwd * (morro + 2.8) + Vector3(0, 1.5, 0), "vel": fwd * (v0 + 95.0)}
			if str(c.st.get("carroceria", "")) == "escarabajo":          # por la boca del cuerno, un poco picado
				d["pos"] = c.pos + fwd * 4.4 + Vector3(0, 2.6, 0)
				d["vel"] = fwd * (v0 + 95.0) - Vector3(0, 3.5, 0)
			_retroceso(c, fwd, 1.6)
		"canon_torre":
			# la torre gira: vale cualquiera que no esté justo detrás
			espera = 1.35
			var mejor: CocheSim = null
			var dm := 80.0
			for q: CocheSim in carrera.coches:
				if q == c or q.volcado_t > 0.0:
					continue
				var dq := q.pos - c.pos
				var l := dq.length()
				if l > 5.0 and l * (1.35 - 0.35 * fwd.dot(dq / l)) < dm and fwd.dot(dq / l) > -0.35:
					dm = l * (1.35 - 0.35 * fwd.dot(dq / l))
					mejor = q
			var hacia := fwd
			var torre := str(c.st.get("carroceria", "")) == "torre_andante"
			var ini := c.pos + Vector3(0, 5.25 if torre else 2.5, 0)
			if mejor != null:
				var tq := mejor.pos.distance_to(c.pos) / 95.0
				hacia = (mejor.pos + mejor.vel * tq + Vector3(0, 0.7 + mejor.elev, 0) - ini).normalized()
			c.torre_yaw = wrapf(atan2(hacia.x, hacia.z) - c.yaw, -PI, PI)
			d = {"tipo": "proyectil", "pos": ini + hacia * (3.0 if torre else 4.4), "vel": hacia * 95.0}
			_retroceso(c, Vector3(hacia.x, 0, hacia.z).normalized(), 2.2)
		"revolver":
			# seis tiros seguidos y a recargar. Vale cualquiera que no esté justo detrás
			espera = 0.26 if c.municion % 6 != 1 else 1.9
			var ot: CocheSim = null
			var dt2 := 60.0
			for q: CocheSim in carrera.coches:
				if q == c or q.volcado_t > 0.0:
					continue
				var dq := q.pos - c.pos
				var l := dq.length()
				var co := fwd.dot(dq / maxf(l, 0.01))
				if l > 2.0 and co > -0.45 and l * (1.5 - 0.5 * co) < dt2:
					dt2 = l * (1.5 - 0.5 * co)
					ot = q
			var hr := fwd
			var or2 := c.pos + Vector3(0, 2.6, 0)
			if ot != null:
				hr = (ot.pos + ot.vel * (ot.pos.distance_to(c.pos) / 150.0) + Vector3(0, 0.8 + ot.elev, 0) - or2).normalized()
			c.torre_yaw = wrapf(atan2(hr.x, hr.z) - c.yaw, -PI, PI)
			d = {"tipo": "perfora", "pos": or2 + hr * 1.3, "vel": hr * 150.0}
			c._son(1900.0, 0.03, 0.0)
			c._son(140.0, 0.09, 0.0)
			if espera > 1.0:
				for k in 6:
					c._son(2600.0 + 80.0 * k, 0.02, 0.5 + k * 0.17)
		"sandias":
			espera = 0.75
			d = {"tipo": "sandia", "pos": c.pos - fwd * (morro + 0.7) + Vector3(0, 1.1, 0), "vel": fwd * (v0 * 0.62 - 5.0) + c.izquierda() * randf_range(-2.0, 2.0) + Vector3(0, 3.2, 0)}
		"harina":
			espera = 1.3
			d = {"tipo": "harina", "pos": c.pos - fwd * (morro + 1.0) + Vector3(0, 0.9, 0), "vel": fwd * (v0 * 0.55 - 3.0) + Vector3(0, 2.6, 0)}
		"fumiga":
			espera = 0.34
			d = {"tipo": "verdin", "pos": c.pos - fwd * (morro + 1.6) + c.izquierda() * randf_range(-2.2, 2.2) + Vector3(0, 1.6, 0), "vel": fwd * (v0 * 0.45 - 6.0)}
			if c.municion % 6 == 0:
				c.suena("vapor", 0.7)
		"botellas":
			espera = 0.8
			var ob3: CocheSim = _objetivo(c, 95.0)
			d = {"tipo": "botella", "pos": c.pos + c.izquierda() * 1.6 + fwd * 0.8 + Vector3(0, 2.3, 0), "vel": fwd * (v0 + 34.0) + c.izquierda() * 3.0 + Vector3(0, 4.0, 0), "obj": ob3.id if ob3 != null else -1}
		"cluecas":
			espera = 1.3
			d = {"tipo": "cluecas", "pos": c.pos - fwd * (morro + 0.6), "vel": fwd * maxf(v0 * 0.7, 6.0)}
		"bocinazo", "campanazo", "pulso", "vendaval":
			espera = {"bocinazo": 1.6, "campanazo": 3.2, "pulso": 2.8, "vendaval": 1.9}[c.arma]
			d = {"tipo": c.arma, "pos": c.pos + (Vector3(0, 1.2, 0) if c.arma == "campanazo" else fwd * morro + Vector3(0, 1.1, 0)), "vel": fwd}
			if c.arma == "campanazo":
				for k in 10:
					c._son(520.0 + 70.0 * ((k * 5) % 7), 0.16, k * 0.07)
		"pieles":
			espera = 0.7
			d = {"tipo": "piel", "pos": c.pos - fwd * (morro + 0.7) + Vector3(0, 1.5, 0), "vel": fwd * (v0 * 0.45) + c.izquierda() * randf_range(-3.5, 3.5) + Vector3(0, 3.0, 0)}
		"brinco":
			if not c.en_suelo:
				return {}
			c.vel += Vector3(0, 8.6, 0) + fwd * 3.0
			c.en_suelo = false
			c.avisar("¡HOP!", 0.6)
			c.suena("muelle", 0.9, 1.35)
			_cd[c.id] = 1.3
			c.municion -= 1
			return {}
		"batidos":
			espera = 1.0
			var ob := _objetivo(c)
			d = {"tipo": "batido", "pos": c.pos + fwd * 1.5 + Vector3(0, 2.9, 0), "vel": fwd * (v0 + 34.0) + Vector3(0, 5.0, 0), "obj": ob.id if ob else -1}
		"pizzas":
			espera = 1.1
			d = {"tipo": "pizza", "pos": c.pos + fwd * (morro * 0.3) + Vector3(0, 3.6, 0), "vel": fwd * (v0 + 36.0)}
		"farolillos":
			espera = 1.6
			var ol := _objetivo(c, 90.0)
			d = {"tipo": "farolillo", "pos": c.pos + Vector3(0, 3.4, 0), "vel": fwd * (v0 + 8.0) + Vector3(0, 4.0, 0), "obj": ol.id if ol else -1}
		"cubitos":
			espera = 1.8
			var oh := _objetivo(c, 70.0)
			var ih := c.pos + fwd * (morro + 0.4) + Vector3(0, 1.7, 0)
			var vh := fwd * (v0 + 34.0) + Vector3(0, 4.0, 0)
			if oh != null:
				var th := clampf(oh.pos.distance_to(ih) / maxf(24.0, v0 + 36.0 - oh.vel.dot(fwd)), 0.1, 1.8)
				vh = (oh.pos + oh.vel * th + Vector3(0, 0.7, 0) - ih) / th + Vector3(0, 14.0 * th * 0.5, 0)
			d = {"tipo": "cubito", "pos": ih, "vel": vh}
		"piernas", "valvula":
			if c.nitro_t > 0.0:
				return {}
			c.nitro_t = 2.4 if c.arma == "piernas" else 1.9
			c.vel += fwd * 5.0
			c.avisar("¡DALE, DALE, DALE!" if c.arma == "piernas" else "¡PRRRRRRR!", 1.0)
			c.suena("nitro" if c.arma == "piernas" else "vapor", 0.8, 1.3)
			_cd[c.id] = 3.2
			c.municion -= 1
			return {}
		"castanazos":
			espera = 0.13
			var oq := _objetivo(c, 55.0)
			var iq := c.pos + fwd * (morro + 0.3) + Vector3(randf_range(-0.3, 0.3), 1.5, 0)
			var vq := fwd * (v0 + 42.0) + Vector3(0, 2.4, 0)
			if oq != null:
				var tq := clampf(oq.pos.distance_to(iq) / maxf(24.0, v0 + 44.0 - oq.vel.dot(fwd)), 0.08, 1.4)
				vq = (oq.pos + oq.vel * tq + Vector3(0, 0.8, 0) - iq) / tq + Vector3(0, 14.0 * tq * 0.5, 0)
			d = {"tipo": "castana", "pos": iq, "vel": vq + Vector3(randf_range(-1.6, 1.6), randf_range(-0.8, 0.8), randf_range(-1.6, 1.6))}
		"garrafas":
			espera = 0.6
			d = {"tipo": "garrafa", "pos": c.pos - fwd * (morro + 0.9) + Vector3(0, 1.6, 0), "vel": fwd * (v0 * 0.55) + c.izquierda() * randf_range(-3.0, 3.0) + Vector3(0, 2.5, 0)}
		"chapas":
			espera = 0.9
			d = {"tipo": "chapa", "pos": c.pos + fwd * (morro + 0.8) + Vector3(0, 0.9, 0), "vel": fwd * (v0 + 34.0)}
		"cajas":
			# al que lleves delante, y si no, a donde caiga
			espera = 0.85
			var oc := _objetivo(c, 60.0)
			var ic := c.pos + fwd * (morro + 1.2) + Vector3(0, 2.3, 0)
			var vc0 := fwd * (v0 + 30.0) + Vector3(0, 4.2, 0)
			if oc != null:
				var tc := clampf(oc.pos.distance_to(ic) / maxf(18.0, v0 + 32.0 - oc.vel.dot(fwd)), 0.15, 1.7)
				vc0 = (oc.pos + oc.vel * tc + Vector3(0, 0.6, 0) - ic) / tc + Vector3(0, 15.0 * tc * 0.5, 0)
			d = {"tipo": "caja", "pos": ic, "vel": vc0}
		"fardos":
			espera = 0.55
			d = {"tipo": "fardo", "pos": c.pos - fwd * (morro + 1.3) + Vector3(0, 1.3, 0), "vel": fwd * (v0 * 0.55) + c.izquierda() * randf_range(-3.5, 3.5) + Vector3(0, 3.0, 0)}
		"embarque":
			espera = 2.0
			d = {"tipo": "cochecito", "pos": c.pos + fwd * (morro + 1.6) + Vector3(0, 0.6, 0), "vel": fwd * maxf(v0 + 17.0, 24.0)}
			c.golpe = maxf(c.golpe, 0.25)
		"latas":
			# el cañón asoma por la fachada: apunta solo, pero nada más que hacia delante
			espera = 0.42 if c.municion % 3 != 1 else 1.7
			var ob: CocheSim = null
			var db := 78.0
			for q: CocheSim in carrera.coches:
				if q == c or q.volcado_t > 0.0:
					continue
				var dq := q.pos - c.pos
				var l := dq.length()
				if l > 6.0 and l < db and fwd.dot(dq / l) > 0.83:
					db = l
					ob = q
			var hac := fwd
			var ori2 := c.pos + Vector3(0, 2.45, 0) + fwd * 2.3
			if ob != null:
				hac = (ob.pos + ob.vel * (db / 100.0) + Vector3(0, 0.7 + ob.elev, 0) - ori2).normalized()
			c.torre_yaw = wrapf(atan2(hac.x, hac.z) - c.yaw, -PI, PI)
			d = {"tipo": "proyectil", "pos": ori2 + hac * 3.4, "vel": hac * 100.0, "prenda": 77}
			_retroceso(c, Vector3(hac.x, 0, hac.z).normalized(), 0.9)
		"canon_155":
			espera = 2.0
			# por elevación: calcula dónde va a estar el de delante cuando caiga
			var o := _objetivo(c, 160.0)
			var t := 2.3
			var ori := c.pos + fwd * (morro + 1.0) + Vector3(0, 3.6, 0)
			var fin := (o.pos + o.vel * t * 0.95) if o != null else c.pos + fwd * (90.0 + v0 * t)
			fin.y = carrera.terreno.altura(fin.x, fin.z, fin.y)
			var vel := (fin - ori) / t
			vel.y = (fin.y - ori.y) / t + 9.8 * t * 0.5
			d = {"tipo": "obus", "pos": ori, "vel": vel}
			_retroceso(c, fwd, 3.2)
	if d.is_empty():
		return {}
	_cd[c.id] = espera
	c.municion -= 1
	d["dueno"] = c.id
	return d


func _retroceso(c: CocheSim, fwd: Vector3, k: float) -> void:
	c.vel -= fwd * k
	c.golpe = maxf(c.golpe, clampf(k * 0.3, 0.4, 0.9))
	c.golpe_dir = Vector3.ZERO
	c._son(62.0, 0.2, 0.0)
	c._son(44.0, 0.28, 0.04)


## El que tenga más a mano, dando preferencia a los de delante. coseno = hasta dónde puede girar (−2 = todo alrededor)
func _a_la_redonda(c: CocheSim, alcance: float, coseno: float) -> CocheSim:
	var fwd := c.adelante()
	var mejor: CocheSim = null
	var dm := alcance
	for q: CocheSim in carrera.coches:
		if q == c or q.volcado_t > 0.0:
			continue
		var dq := q.pos - c.pos
		var l := dq.length()
		var co := fwd.dot(dq / maxf(l, 0.01))
		if l > 3.0 and co > coseno and l * (1.4 - 0.4 * co) < dm:
			dm = l * (1.4 - 0.4 * co)
			mejor = q
	return mejor


## Los n coches más cercanos a menos de r metros
func _los_de_cerca(c: CocheSim, r: float, n: int) -> Array:
	var l: Array = []
	for o: CocheSim in carrera.coches:
		if o != c and o.volcado_t <= 0.0:
			var d := o.pos.distance_squared_to(c.pos)
			if d < r * r:
				l.append([d, o.id])
	l.sort_custom(func(a, b): return a[0] < b[0])
	return l.slice(0, n).map(func(q): return q[1])


## Lo que suelta en la pista un cacharro de casa (0, 1 o 2 cosas). `obj` = a quién persigue
func soltar(c: CocheSim) -> Array:
	var id := c.suelta
	c.suelta = ""
	var fwd := c.adelante()
	var lat := c.izquierda()
	match id:
		"tostadora":
			var o := _objetivo(c)
			var r: Array = []
			for k in [-0.35, 0.35]:
				var p: Vector3 = c.pos + Vector3(0, 1.4, 0) + fwd * 1.4 + lat * float(k)
				r.append({"tipo": "tostada", "pos": p, "vel": fwd * (maxf(c.vf, 0.0) + 30.0) + Vector3(0, 6.0, 0) + lat * float(k) * 5.0, "dueno": c.id, "obj": o.id if o else -1})
			return r
		"roomba":
			var o := _objetivo(c)
			return [{"tipo": "roomba", "pos": c.pos + fwd * 3.0, "vel": fwd * (maxf(c.vf, 0.0) + 10.0), "dueno": c.id, "obj": o.id if o else -1}]
		"microondas":
			return [{"tipo": "ding", "pos": c.pos + Vector3(0, 1.0, 0), "vel": Vector3.ZERO, "dueno": c.id}]
		"vater":
			return [{"tipo": "charco", "pos": c.pos - fwd * 4.5, "vel": Vector3.ZERO, "dueno": c.id}, {"tipo": "charco", "pos": c.pos - fwd * 9.0 + lat * randf_range(-1.5, 1.5), "vel": Vector3.ZERO, "dueno": c.id}]
		"tendedero":
			return [{"tipo": "ropa", "pos": c.pos - fwd * 2.5 + Vector3(0, 2.6, 0), "vel": Vector3(c.vel.x, 0, c.vel.z) * 0.35 - fwd * 3.0 + Vector3(0, 3.0, 0), "dueno": c.id, "prenda": randi() % 3}]
		"piano":
			return [{"tipo": "piano", "pos": c.pos - fwd * 3.8 + Vector3(0, 1.6, 0), "vel": Vector3(c.vel.x, 0, c.vel.z) * 0.55 + Vector3(0, 3.0, 0), "dueno": c.id}]
		"levadura", "sabana", "cambiazo", "martillo", "frio":
			return [{"tipo": "poder", "que": id, "pos": c.pos, "vel": Vector3.ZERO, "dueno": c.id}]
		"meteorito":
			# le cae al primero; si el primero eres tú, al segundo
			var o: CocheSim = null
			for q: CocheSim in carrera.clasificacion:
				if q != c:
					o = q
					break
			if o == null:
				return []
			return [{"tipo": "meteoro", "pos": o.pos + Vector3(-40.0, 120.0, -30.0), "vel": Vector3.ZERO, "dueno": c.id, "obj": o.id}]
		"extintor":
			return [{"tipo": "nube", "pos": c.pos - fwd * 4.0, "vel": Vector3.ZERO, "dueno": c.id}]
	return []


func _coche(id: int) -> CocheSim:
	return carrera.coches[id] if id >= 0 and id < carrera.coches.size() else null


## Los cacharros que se mueven o esperan en la pista
func _paso_cacharro(oid: int, o: Dictionary, dt: float, t: Terreno) -> void:
	var nodo: Node3D = o["nodo"]
	var p: Vector3 = o["pos"]
	var v: Vector3 = o["vel"]
	match o["tipo"]:
		"tostada":
			# vuela en arco y se va hacia el coche al que apuntaba
			v.y -= 9.8 * dt
			var c := _coche(int(o.get("obj", -1)))
			if c != null:
				var d := c.pos + Vector3(0, 1.0, 0) - p
				var dist := maxf(1.0, d.length())
				v = v.lerp(d / dist * (c.vel.length() + 34.0) + Vector3(0, 2.5, 0) * minf(1.0, dist / 20.0), minf(1.0, dt * 4.5))
			p += v * dt
			nodo.rotate(Vector3(1, 0.4, 0).normalized(), dt * 11.0)
			var suelo := t.altura(p.x, p.z, p.y)
			var g := _coche_cerca(p, 2.3, o["dueno"])
			if g != null:
				if autoridad:
					_aplicar(g, "tostada", Vector3.ZERO, o["dueno"])
					_quitar(oid)
					return
			elif p.y < suelo or o["t"] > 4.0:
				if autoridad:
					_quitar(oid)
					return
		"roomba":
			# corre pegado al suelo detrás de su presa; si no tiene, tira recto y muerde al primero que pilla
			var c := _coche(int(o.get("obj", -1)))
			var vh := Vector2(v.x, v.z)
			if c != null and c.volcado_t <= 0.0:
				var d2 := Vector2(c.pos.x - p.x, c.pos.z - p.z)
				var vmax := maxf(24.0, Vector2(c.vel.x, c.vel.z).length() + 11.0)
				vh = vh.lerp(d2.normalized() * vmax, minf(1.0, dt * 3.5))
			v = Vector3(vh.x, 0, vh.y)
			p += v * dt
			p.y = t.altura(p.x, p.z, p.y) + 0.1
			nodo.rotation.y = atan2(v.x, v.z) + sin(o["t"] * 14.0) * 0.25
			var g := _coche_cerca(p, 2.1, o["dueno"])
			if g != null and o["t"] > 0.25:
				if autoridad:
					_aplicar(g, "mordisco", Vector3(randi() % 4, 0, 0), o["dueno"])
					_quitar(oid, true)
					return
			elif o["t"] > 10.0 and autoridad:
				_quitar(oid)
				return
		"charco":
			p.y = t.altura(p.x, p.z, p.y) + 0.05
			if autoridad and o["t"] > 0.7:
				for c: CocheSim in carrera.coches:
					if c.id != o["dueno"] and c.resbala_t <= 0.0 and c.pos.distance_squared_to(p) < 12.0:
						_aplicar(c, "charco", Vector3.ZERO, o["dueno"])
						c.resbala_t = 2.0
			if o["t"] > 22.0:
				_quitar(oid)
				return
		"ropa":
			# cae planeando como una hoja y se queda en el suelo un rato
			var suelo := t.altura(p.x, p.z, p.y) + 0.12
			if p.y > suelo + 0.02:
				v.x *= 1.0 - 0.9 * dt
				v.z *= 1.0 - 0.9 * dt
				v.y = maxf(v.y - 7.0 * dt, -1.5)
				p += v * dt
				p.y = maxf(p.y, suelo)
				nodo.rotation = Vector3(sin(o["t"] * 5.0) * 0.6, o["t"] * 1.7, cos(o["t"] * 4.0) * 0.5)
			else:
				nodo.rotation = Vector3(-PI * 0.5, nodo.rotation.y, 0)
			var g := _coche_cerca(p, 3.0, o["dueno"])
			if g != null and o["t"] > 0.2:
				if autoridad:
					_aplicar(g, "ropa", Vector3(int(o.get("prenda", 0)), 0, 0), o["dueno"])
					_quitar(oid)
					return
			elif o["t"] > 9.0:
				_quitar(oid)
				return
		"piano":
			var suelo := t.altura(p.x, p.z, p.y)
			v.y -= 14.0 * dt
			p += v * dt
			if p.y <= suelo:
				p.y = suelo
				v.y = absf(v.y) * 0.32 if v.y < -3.0 else 0.0
				v.x *= 1.0 - minf(1.0, 1.4 * dt)
				v.z *= 1.0 - minf(1.0, 1.4 * dt)
			nodo.rotation.y += dt * Vector2(v.x, v.z).length() * 0.12
			nodo.rotation.z = sin(o["t"] * 9.0) * 0.05 * minf(1.0, Vector2(v.x, v.z).length() * 0.2)
			if autoridad and o["t"] > 0.5:
				var g := _coche_cerca(p + Vector3(0, 0.8, 0), 2.5, o["dueno"])
				if g != null:
					var d := g.pos - p
					_aplicar(g, "piano", Vector3(d.x, 0, d.z).normalized() * 5.0, o["dueno"])
					_quitar(oid, true)
					return
			if o["t"] > 45.0:
				_quitar(oid)
				return
		"ding":
			# la onda crece 30 m en medio segundo
			var k := clampf(float(o["t"]) / 0.5, 0.0, 1.0)
			nodo.scale = Vector3.ONE * maxf(0.05, 30.0 * k)
			var mat: StandardMaterial3D = nodo.get_child(0).material_override
			mat.albedo_color.a = 0.45 * (1.0 - k)
			if o["t"] > 0.55:
				_quitar(oid)
				return
	o["pos"] = p
	o["vel"] = v
	nodo.global_position = p


## Quita un objeto; con autoridad avisa a los demás (con = con explosión pequeña)
func _quitar(oid: int, con := false) -> void:
	if not objetos.has(oid):
		return
	var p: Vector3 = objetos[oid]["pos"]
	if autoridad:
		evento.emit({"t": "arma_fx", "op": "boom" if con else "quita", "oid": oid, "p": p, "g": false})
	if con:
		boom_visual(oid, p, false)
	else:
		quita_visual(oid)


## La estela de humo se queda flotando cuando el misil ya no está
func _suelta_estela(o: Dictionary) -> void:
	if o.has("estela") and o.has("oid_e"):
		carrera.poderes.corta_humo(int(o["oid_e"]))


func quita_visual(oid: int) -> void:
	if objetos.has(oid):
		_suelta_estela(objetos[oid])
		if objetos[oid]["tipo"] in ["gallina", "tarta", "col", "clueca", "sandia", "caja", "fardo", "castana", "garrafa", "chapa", "bocata", "batido", "pizza", "cubito", "loncha", "piel"]:
			Locas.reventar(self, objetos[oid]["tipo"], carrera.M(objetos[oid]["pos"]))
		objetos[oid]["nodo"].queue_free()
		objetos.erase(oid)


func _objetivo(c: CocheSim, alcance := 75.0) -> CocheSim:
	var mejor: CocheSim = null
	var dmin := alcance
	var fwd := c.adelante()
	for o: CocheSim in carrera.coches:
		if o == c or o.volcado_t > 0.0:
			continue
		var d := o.pos - c.pos
		var dist := d.length()
		if dist < dmin and dist > 2.0 and fwd.dot(d / dist) > 0.82:
			dmin = dist
			mejor = o
	return mejor


## El que tenga delante algo que rueda solo
func _objetivo_de(p: Vector3, v: Vector3, alcance: float, excepto: int) -> CocheSim:
	var f := Vector3(v.x, 0, v.z).normalized()
	var mejor: CocheSim = null
	var dm := alcance
	for q: CocheSim in carrera.coches:
		if q.id == excepto or q.volcado_t > 0.0:
			continue
		var d := q.pos - p
		var l := d.length()
		if l < dm and l > 0.5 and f.dot(d / l) > 0.72:
			dm = l
			mejor = q
	return mejor


## Crea el objeto (proyectil, mina o bomba). Si hay autoridad avisa a los demás.
func crear(d: Dictionary) -> void:
	if d["tipo"] == "andanada":
		# una bola de piedra por cañón, a la redonda
		if not autoridad:
			return
		var giro := Basis(Vector3.UP, float(d["yaw"]))
		for k in Locas.Bombarda.CANONES:
			var a: float = Locas.Bombarda.angulo(k)
			var f: Vector3 = giro * Locas.Bombarda._fuera(a)
			crear({"tipo": "bolaza", "pos": (d["pos"] as Vector3) + giro * Vector3(sin(a) * Locas.Bombarda.RX, Locas.Bombarda.Y_CAN, cos(a) * Locas.Bombarda.RZ) + f * 1.2,
				"vel": (d["vel"] as Vector3) * 0.9 + f * randf_range(23.0, 29.0) + Vector3(0, randf_range(2.6, 4.4), 0), "dueno": d["dueno"], "prenda": k})
		return
	if d["tipo"] == "banda":
		if not autoridad:
			return
		var giro := Basis(Vector3.UP, float(d["yaw"]))
		for l in [1.0, -1.0]:
			for k in 4:
				var f: Vector3 = giro * Vector3(l, 0, randf_range(-0.08, 0.08)).normalized()
				crear({"tipo": "bala", "pos": (d["pos"] as Vector3) + giro * Vector3(l * 2.7, 1.55, float(PORTAS[k])), "vel": (d["vel"] as Vector3) * 0.95 + f * randf_range(40.0, 48.0) + Vector3(0, randf_range(1.8, 3.2), 0),
					"dueno": d["dueno"], "prenda": k})
		return
	if d["tipo"] == "cerdos":
		# cuatro cerdos por la rampa: cada uno a por el que tenga más cerca, esté delante o detrás
		if not autoridad:
			return
		var duc := _coche(int(d["dueno"]))
		var cerca: Array = []
		if duc != null:
			for o: CocheSim in carrera.coches:
				if o != duc and o.volcado_t <= 0.0 and o.pos.distance_squared_to(duc.pos) < 6400.0:
					cerca.append([o.pos.distance_squared_to(duc.pos) * (0.5 if (o.pos - duc.pos).dot(duc.adelante()) > 0.0 else 1.0), o.id])
			cerca.sort_custom(func(a, b): return a[0] < b[0])
		var fc: Vector3 = (d["vel"] as Vector3).normalized()
		var la := Vector3(fc.z, 0, -fc.x)
		for k in 4:
			crear({"tipo": "cerdo", "pos": (d["pos"] as Vector3) + la * (k - 1.5) * 1.3 - fc * (k % 2) * 1.2, "vel": (d["vel"] as Vector3) * 0.8 + la * (k - 1.5) * 5.0, "dueno": d["dueno"], "prenda": k,
				"obj": int(cerca[mini(k, cerca.size() - 1)][1]) if not cerca.is_empty() else -1})
		return
	if d["tipo"] == "cluecas":
		# dos, a por los que tenga más cerca, vengan por donde vengan
		if not autoridad:
			return
		var duq := _coche(int(d["dueno"]))
		var l2: Array = _los_de_cerca(duq, 70.0, 2) if duq != null else []
		var fq: Vector3 = (d["vel"] as Vector3).normalized()
		var lq := Vector3(fq.z, 0, -fq.x)
		for k in 2:
			crear({"tipo": "clueca", "pos": (d["pos"] as Vector3) + lq * (k * 2 - 1) * 0.8, "vel": (d["vel"] as Vector3) + lq * (k * 2 - 1) * 6.0, "dueno": d["dueno"], "prenda": k + int(d["dueno"]),
				"obj": int(l2[mini(k, l2.size() - 1)]) if not l2.is_empty() else -1})
		return
	if d["tipo"] == "gallinas":
		# tres gallinas, cada una a por uno distinto de los de delante
		if not autoridad:
			return
		var due := _coche(int(d["dueno"]))
		var fw: Vector3 = (d["vel"] as Vector3).normalized()
		var lista: Array = []
		if due != null:
			for o: CocheSim in carrera.coches:
				if o != due and o.volcado_t <= 0.0 and (o.pos - due.pos).dot(fw) > 2.0 and o.pos.distance_squared_to(due.pos) < 8100.0:
					lista.append([o.pos.distance_squared_to(due.pos), o.id])
			lista.sort_custom(func(a, b): return a[0] < b[0])
		var lat := Vector3(fw.z, 0, -fw.x)
		for k in 3:
			crear({"tipo": "gallina", "pos": (d["pos"] as Vector3) + lat * (k - 1) * 1.4, "vel": (d["vel"] as Vector3) + lat * (k - 1) * 4.0, "dueno": d["dueno"],
				"obj": int(lista[mini(k, lista.size() - 1)][1]) if not lista.is_empty() else -1})
		return
	var oid: int = d.get("oid", -1)
	if oid < 0:
		_oid += 1
		oid = _oid * 8 + (1 if autoridad else 0)
		d["oid"] = oid
	if d["tipo"] in ["para", "escobazo", "cohete_rem", "trigo", "rebobina", "golf", "poder", "pajaro", "furgo"]:
		# no es un objeto: es algo que hace un coche (abrir o soltar el paracaídas, encender el cohete, viajar en el tiempo…)
		var cp := _coche(int(d["dueno"]))
		if cp != null:
			match d["tipo"]:
				"para":
					if bool(d.get("fin", false)):
						carrera.soltar_paracaidas(cp)
					else:
						carrera.abrir_paracaidas(cp)
				"escobazo":
					var a := _coche(int(d.get("obj", -1)))
					carrera.ver_escobazo(cp, d["pos"])
					if autoridad and a != null:
						_aplicar(a, "escobazo", d["vel"], cp.id)
				"cohete_rem":
					if cp.remoto:
						cp.cohete_on = bool(d.get("on", false))
				"trigo":
					if cp.remoto:
						cp.trigo_t = 7.0
				"poder":
					carrera.poderes.usar(cp, d)
				"golf":
					if cp.remoto and cp.golf != null:
						cp.golf.desde_red(d, carrera.terreno)
				"pajaro":
					carrera.revienta_pajaro(cp)
				"furgo":
					if cp.trio != null:
						cp.trio.aplica(carrera, cp, d)
				"rebobina":
					if cp.remoto:
						cp.rebobina_t = 1.5
					carrera.ver_rebobina(cp)
		if autoridad:
			evento.emit({"t": "arma_fx", "op": "crear", "d": d})
		return
	if d["tipo"] == "clueca":
		d["prenda"] = int(d.get("prenda", 0))
	var nodo = _visual_casa(d["tipo"], int(d.get("prenda", 0))) if d["tipo"] in DE_CASA else (Locas.visual(d["tipo"]) if d["tipo"] in Locas.TIPOS else _visual(d["tipo"], int(d.get("prenda", 0))))
	add_child(nodo)
	nodo.global_position = d["pos"]
	if SON_CREA.has(d["tipo"]):
		Son.en(SON_CREA[d["tipo"]], carrera.M(d["pos"]), 0.75 if d["tipo"] != "misil" else 0.4, 1.0, 120.0)
	if d["tipo"] == "pinchos":
		nodo.rotation.y = atan2(d["vel"].x, d["vel"].z)
	objetos[oid] = {"tipo": d["tipo"], "pos": d["pos"], "vel": d["vel"], "dueno": d["dueno"], "nodo": nodo, "t": 0.0,
		"obj": int(d.get("obj", -1)), "prenda": int(d.get("prenda", 0)), "objs": d.get("objs", []), "n": 0, "fase": 0}
	if d["tipo"] in ["encoge", "rayo"]:
		_al_instante(d)
	if d["tipo"] == "noria":
		var dn := _coche(int(d["dueno"]))
		if dn != null:
			dn.noria_t = 6.0
			dn.noria_fin = dn.t_vivo + 6.0
	if d["tipo"] in ["misil", "meteoro"]:
		objetos[oid]["estela"] = true
		_fogonazo(d["pos"], (d["vel"] as Vector3).normalized())
		if d["tipo"] == "misil":
			carrera.sale_misil(int(d["dueno"]), int(d.get("prenda", 0)))
	if d["tipo"] in ["proyectil", "obus"] or (d["tipo"] in ["bolaza", "bala"] and int(d.get("prenda", 0)) % (2 if not Datos.graficos_bajos else 4) == 0):
		_fogonazo(d["pos"], (d["vel"] as Vector3).normalized())
	if d["tipo"] == "ding" and autoridad:
		for c: CocheSim in carrera.coches:
			if c.id != int(d["dueno"]) and c.pos.distance_squared_to(d["pos"]) < 900.0:
				_aplicar(c, "apagon", Vector3.ZERO, int(d["dueno"]))
	if autoridad:
		evento.emit({"t": "arma_fx", "op": "crear", "d": d})


func boom_visual(oid: int, p: Vector3, grande: bool) -> void:
	if objetos.has(oid) and objetos[oid]["tipo"] == "botella":          # espuma, no fuego
		Son.en("salpica", carrera.M(p), 1.0, 0.8, 140.0)
		Locas.reventar(self, "refresco", carrera.M(p))
		Locas.reventar(self, "espuma", carrera.M(p + Vector3(0, 0.6, 0)))
		quita_visual(oid)
		return
	if objetos.has(oid):
		_suelta_estela(objetos[oid])
		objetos[oid]["nodo"].queue_free()
		objetos.erase(oid)
	for jc: CocheSim in carrera.jugadores_coches:
		if jc.trio != null:
			jc.trio.boom(p, grande, jc)
	var fx := Efectos.explosion(grande)
	add_child(fx)
	fx.global_position = carrera.M(p)
	Son.en("explosion%d" % (1 + randi() % 2) if grande else "explosion3", fx.global_position, 1.0 if grande else 0.6, 1.0, 260.0 if grande else 120.0)
	fx.emitting = true
	var luz := OmniLight3D.new()
	luz.light_color = Color(1, 0.6, 0.25)
	luz.light_energy = 6.0 if grande else 2.0
	luz.omni_range = 18.0 if grande else 6.0
	fx.add_child(luz)
	get_tree().create_timer(1.6).timeout.connect(fx.queue_free)
	get_tree().create_timer(0.15).timeout.connect(luz.queue_free)


func _physics_process(dt: float) -> void:
	if carrera != null and not carrera.terreno.neon:          # en el circuito de neón lo llama la carrera, en llano
		paso(dt)


## En el circuito los objetos se mueven en llano y se dibujan doblados sobre la pista
func a_plano() -> void:
	for o: Dictionary in objetos.values():
		if o.has("ll") and is_instance_valid(o["nodo"]):
			(o["nodo"] as Node3D).transform = o["ll"]


func a_mundo() -> void:
	for o: Dictionary in objetos.values():
		if is_instance_valid(o["nodo"]) and not (o["nodo"] as Node).is_queued_for_deletion():
			var n: Node3D = o["nodo"]
			o["ll"] = n.transform
			n.transform = carrera.Neon.dobla(n.transform)


func paso(dt: float) -> void:
	var t: Terreno = carrera.terreno
	for oid in objetos.keys():
		var o: Dictionary = objetos[oid]
		o["t"] += dt
		if o["tipo"] in DE_CASA:
			_paso_cacharro(oid, o, dt, t)
			continue
		if o["tipo"] in Locas.TIPOS:
			_paso_loca(oid, o, dt, t)
			continue
		match o["tipo"]:
			"clavos", "perfora", "escopeta", "arpon":
				o["pos"] += o["vel"] * dt
				o["nodo"].global_position = o["pos"]
				o["nodo"].look_at(o["pos"] + o["vel"], Vector3.UP)
				var c := _coche_cerca(o["pos"], 2.2, o["dueno"])
				if c != null:
					if autoridad:
						_aplicar(c, o["tipo"], Vector3.ZERO)
					o["nodo"].queue_free()
					objetos.erase(oid)
				elif o["t"] > 1.2:
					o["nodo"].queue_free()
					objetos.erase(oid)
			"mina":
				o["pos"].y = t.altura(o["pos"].x, o["pos"].z, o["pos"].y) + 0.08
				o["nodo"].global_position = o["pos"]
				var luz: Node3D = o["nodo"].get_child(0)
				luz.visible = fmod(o["t"], 0.8) < 0.15
				if o["t"] > 1.0 and autoridad:
					var c2 := _coche_cerca(o["pos"], 2.6, -1)
					if c2 != null:
						_explotar(oid, o["pos"], 3.0, "mina")
			"paquete":
				o["pos"].y = t.altura(o["pos"].x, o["pos"].z, o["pos"].y) + 0.42
				o["nodo"].global_position = o["pos"] + Vector3(0, maxf(0.0, 0.5 - o["t"]) * 1.6 + 0.05 * absf(sin(o["t"] * 5.0)), 0)
				o["nodo"].rotation.y = float(oid) * 1.7
				if autoridad and (o["t"] > 28.0 or (o["t"] > 0.7 and _coche_cerca(o["pos"], 2.7, -1) != null)):
					_explotar(oid, o["pos"], 3.4, SORPRESAS[absi(int(oid)) % SORPRESAS.size()])
			"aceite":
				o["pos"].y = t.altura(o["pos"].x, o["pos"].z, o["pos"].y) + 0.04
				o["nodo"].global_position = o["pos"]
				if o["t"] > 0.8 and autoridad:
					var c3 := _coche_cerca(o["pos"], 3.0, -1)
					if c3 != null:
						_aplicar(c3, "aceite", Vector3.ZERO)
				if o["t"] > 25.0:
					o["nodo"].queue_free()
					objetos.erase(oid)
			"pinchos":
				o["pos"].y = t.altura(o["pos"].x, o["pos"].z, o["pos"].y) + 0.05
				o["nodo"].global_position = o["pos"]
				if o["t"] > 0.6 and autoridad:
					var c4 := _coche_cerca(o["pos"], 2.6, -1)
					if c4 != null:
						_aplicar(c4, "pinchos", Vector3.ZERO)
						o["nodo"].queue_free()
						objetos.erase(oid)
						continue
				if o["t"] > 30.0:
					o["nodo"].queue_free()
					objetos.erase(oid)
			"humo", "nube":
				o["pos"].y = t.altura(o["pos"].x, o["pos"].z, o["pos"].y) + 1.5
				o["nodo"].global_position = o["pos"]
				if o["t"] > 0.4 and autoridad and int(o["t"] * 4.0) != int((o["t"] - dt) * 4.0):
					for c5: CocheSim in carrera.coches:
						if c5.id != o["dueno"] and c5.pos.distance_squared_to(o["pos"]) < 81.0:
							_aplicar(c5, "humo", Vector3.ZERO)
				if o["t"] > 9.0:
					(o["nodo"].get_child(0) as GPUParticles3D).emitting = false
				if o["t"] > 12.0:
					o["nodo"].queue_free()
					objetos.erase(oid)
			"cohete":
				o["pos"] += o["vel"] * dt
				o["nodo"].global_position = o["pos"]
				o["nodo"].look_at(o["pos"] + o["vel"], Vector3.UP)
				var suelo := t.altura(o["pos"].x, o["pos"].z, o["pos"].y)
				if o["pos"].y < suelo + 1.0:
					o["pos"].y = suelo + 1.0
				if autoridad and (_coche_cerca(o["pos"], 2.6, o["dueno"]) != null or o["t"] > 3.0):
					_explotar(oid, o["pos"], 7.0, "bomba")
			"proyectil":
				# en trozos cortos: a esta velocidad se saltaba los coches
				var tocado := false
				for k in 3:
					o["pos"] += o["vel"] * dt / 3.0
					var suelo := t.altura(o["pos"].x, o["pos"].z, o["pos"].y)
					if o["pos"].y < suelo + 1.1:
						o["pos"].y = lerpf(o["pos"].y, suelo + 1.1, 0.5) if o["pos"].y > suelo - 1.5 else o["pos"].y
					tocado = tocado or o["pos"].y < suelo - 1.5 or _coche_cerca(o["pos"], 2.5, o["dueno"]) != null
					if tocado:
						break
				o["nodo"].global_position = o["pos"]
				o["nodo"].look_at(o["pos"] + o["vel"], Vector3.UP)
				if autoridad and (tocado or o["t"] > 2.2):
					_explotar(oid, o["pos"], 7.5, "bomba", int(o["dueno"]))
			"obus":
				o["vel"].y -= 9.8 * dt
				o["pos"] += o["vel"] * dt
				o["nodo"].global_position = o["pos"]
				o["nodo"].look_at(o["pos"] + o["vel"], Vector3.UP if absf((o["vel"] as Vector3).normalized().y) < 0.98 else Vector3.RIGHT)
				if o["pos"].y <= t.altura(o["pos"].x, o["pos"].z, o["pos"].y) + 0.3:
					if autoridad:
						_explotar(oid, o["pos"], 14.0, "bomba", int(o["dueno"]))
				elif o["t"] > 8.0:
					quita_visual(oid)
			"bomba":
				o["vel"].y -= 9.8 * dt
				o["pos"] += o["vel"] * dt
				o["nodo"].global_position = o["pos"]
				if o["pos"].y <= t.altura(o["pos"].x, o["pos"].z, o["pos"].y) + 0.2 and autoridad:
					_explotar(oid, o["pos"], 8.0, "bomba")
				elif o["t"] > 8.0:
					o["nodo"].queue_free()
					objetos.erase(oid)


func _explotar(oid: int, p: Vector3, radio: float, efecto: String, salvo := -1) -> void:
	for c: CocheSim in carrera.coches:
		if c.id == salvo:
			continue          # los tanques no se vuelan a sí mismos con su cañón
		var d := c.pos - p
		var dist := d.length()
		if dist < radio:
			var k := 1.0 - dist / radio
			var hacia := Vector3(d.x, 0, d.z).normalized() * 6.0 * k
			_aplicar(c, efecto, hacia)
	evento.emit({"t": "arma_fx", "op": "boom", "oid": oid, "p": p, "g": efecto == "bomba"})
	boom_visual(oid, p, efecto == "bomba")


## dueno = quién lo ha hecho. A un jugador los rivales de la máquina solo le alcanzan con un cacharro cada 9 segundos
func _aplicar(c: CocheSim, efecto: String, extra: Vector3, dueno := -1) -> void:
	if c.es_jugador and dueno >= 0 and efecto != "chupa":
		var de := _coche(dueno)
		if de != null and not de.es_jugador:
			if Time.get_ticks_msec() < c.inmune_ms:
				return
			c.inmune_ms = Time.get_ticks_msec() + 9000
	if _log:
		printerr("EFECTO %s en %d (%s) v=%.1f" % [efecto, c.id, "humano" if c.es_jugador else "rival", c.vf])
	if c.remoto and c.es_jugador:
		golpe.emit(c.id, efecto, extra)
	elif not c.remoto:
		c.recibir(efecto, extra)


func _coche_cerca(p: Vector3, radio: float, excepto: int) -> CocheSim:
	for c: CocheSim in carrera.coches:
		if c.id == excepto:
			continue
		var d := p + Vector3(0, -0.8 - c.elev, 0) - c.pos
		if c.semi > 2.2:
			# los largos (barco, tren, autobús) se pueden dar en cualquier punto de su eje
			d -= c.base.z * clampf(d.dot(c.base.z), -c.semi, c.semi)
			d *= radio / (radio + c.radio_c - 0.9)
		if d.length_squared() < radio * radio:
			return c
	return null


## Rayos: el efecto es inmediato (el tamaño lo cambia cada aparato en su copia; el frenazo, quien manda)
func _al_instante(d: Dictionary) -> void:
	var lista: Array = d["objs"] if d["tipo"] == "rayo" else [int(d.get("obj", -1))]
	for id in lista:
		var c := _coche(int(id))
		if c == null:
			continue
		if d["tipo"] == "encoge" and not bool(c.st.get("barco", false)):
			c.encoge_t = 8.0
		if autoridad:
			_aplicar(c, "encoge" if d["tipo"] == "encoge" else "calambre", Vector3.ZERO, int(d["dueno"]))


func _fogonazo(p: Vector3, dir: Vector3) -> void:
	var f := Efectos.fogonazo()
	f.amount = 26
	f.lifetime = 0.6
	add_child(f)
	f.global_position = carrera.M(p)
	dir = carrera.M_dir(p, dir)
	if absf(dir.y) < 0.99:
		f.global_basis = Basis.looking_at(dir, Vector3.UP)
	f.restart()
	f.emitting = true
	get_tree().create_timer(1.6).timeout.connect(f.queue_free)


func _camara() -> Vector3:
	var cam := get_viewport().get_camera_3d()
	if carrera != null and not carrera._focos_cam.is_empty():
		return carrera._focos_cam[0]
	return cam.global_position if cam != null else Vector3.ZERO


## Las armas absurdas, paso a paso. Lo que se ve lo mueve cada aparato; los golpes, solo quien tiene la autoridad
func _paso_loca(oid: int, o: Dictionary, dt: float, t: Terreno) -> void:
	var nodo: Node3D = o["nodo"]
	var p: Vector3 = o["pos"]
	var v: Vector3 = o["vel"]
	var ti: float = o["t"]
	var due := int(o["dueno"])
	var tipo: String = o["tipo"]
	match tipo:
		"vaca":
			v.y -= 15.0 * dt
			p += v * dt
			var suelo := t.altura(p.x, p.z, p.y) + 1.0
			if p.y < suelo:
				p.y = suelo
				if v.y < -2.0:
					o["n"] = int(o["n"]) + 1
					Locas.reventar(self, "vaca", carrera.M(p - Vector3(0, 0.8, 0)))
				v = Vector3(v.x * 0.9, absf(v.y) * 0.72 + 2.5, v.z * 0.9)
			nodo.basis = Basis(Vector3.UP, atan2(v.x, v.z)) * Basis(Vector3.RIGHT, ti * 5.0)
			if autoridad:
				var g := _coche_cerca(p - Vector3(0, 0.5, 0), 3.0, due)
				if g != null and ti > float(o.get("t_g", 0.0)):
					var d := Vector3(v.x, 0, v.z).normalized()
					_aplicar(g, "vaca", d * 7.0, due)
					o["t_g"] = ti + 0.5
					v = Vector3(v.x * 0.8, 9.0, v.z * 0.8)
				if ti > 7.0 or int(o["n"]) > 6:
					_quitar(oid)
					return
			elif ti > 9.0:
				quita_visual(oid)
				return
		"sandia":
			# bota, rueda cuesta abajo y revienta contra el primero que pase
			v.y -= 14.0 * dt
			p += v * dt
			var su := t.altura(p.x, p.z, p.y) + 0.44
			if p.y < su:
				p.y = su
				v = Vector3(v.x * (1.0 - 0.35 * dt), absf(v.y) * 0.42 if v.y < -1.5 else 0.0, v.z * (1.0 - 0.35 * dt))
				var nr := t.normal(p.x, p.z, p.y)
				v += Vector3(nr.x, 0, nr.z) * 9.0 * dt
			var rod := Vector3(v.z, 0, -v.x)
			if rod.length_squared() > 0.01:
				nodo.basis = (Basis(rod.normalized(), rod.length() * dt / 0.44) * nodo.basis).orthonormalized()
			if autoridad:
				var g := _coche_cerca(p, 2.2, due if ti < 1.2 else -1)
				if g != null:
					_aplicar(g, "sandia", Vector3.ZERO, due)
					_quitar(oid)
					return
				if ti > 16.0:
					_quitar(oid)
					return
			elif ti > 18.0:
				quita_visual(oid)
				return
		"caja", "bocata":
			# da tumbos y revienta contra el primero; si no, al segundo bote
			v.y -= 15.0 * dt
			p += v * dt
			var sj := t.altura(p.x, p.z, p.y) + 0.4
			if p.y < sj:
				p.y = sj
				o["n"] = int(o["n"]) + 1
				v = Vector3(v.x * 0.72, absf(v.y) * 0.45, v.z * 0.72)
				Son.en("golpe1", carrera.M(p), 0.5, 1.3, 70.0)
			nodo.basis = Basis(Vector3.UP, atan2(v.x, v.z)) * Basis(Vector3(1, 0.2, 0.1).normalized(), ti * 6.5)
			if autoridad:
				var g := _coche_cerca(p, 2.3, due)
				if g != null:
					_aplicar(g, str(o["tipo"]), Vector3(v.x, 0, v.z).normalized() * 6.0, due)
					_quitar(oid)
					return
				if int(o["n"]) > 2 or ti > 7.0:
					_quitar(oid)
					return
			elif ti > 9.0:
				quita_visual(oid)
				return
		"campanazo", "bocinazo", "pulso", "vendaval":
			var on: Dictionary = Calle.ONDAS[tipo]
			var dir := Vector3(v.x, 0, v.z).normalized()
			if nodo.get_meta("puesta", false) == false:
				nodo.set_meta("puesta", true)
				nodo.basis = Basis(Vector3.UP, atan2(dir.x, dir.z))
			Calle.anima_aros(nodo.get_child(0) as Node3D, tipo, ti)
			if autoridad:
				if not o.has("hechos"):
					o["hechos"] = {}
				for g: CocheSim in Calle.pilla(carrera, tipo, p, dir, maxf(0.0, ti - dt) * float(on["vel"]), ti * float(on["vel"]), due, o["hechos"]):
					var fu := Vector3(g.pos.x - p.x, 0, g.pos.z - p.z).normalized()
					var la := Vector3(dir.z, 0, -dir.x)
					la *= signf(la.dot(g.pos - p)) if absf(la.dot(g.pos - p)) > 0.05 else 1.0
					match tipo:
						"bocinazo":
							_aplicar(g, tipo, la * 11.0 + fu * 3.0 + Vector3(0, 2.6, 0), due)
						"vendaval":
							_aplicar(g, tipo, la * 6.0 + fu * 11.0 + Vector3(0, 8.0, 0), due)
						_:
							_aplicar(g, tipo, Vector3.ZERO, due)
			if ti * float(on["vel"]) > float(on["radio"]) + 6.0:
				if autoridad:
					_quitar(oid, true)
				else:
					quita_visual(oid)
				return
		"pizza":
			# como un disco: busca al más cercano, le da y sale rebotada hacia otro
			if not o.has("hechos"):
				o["hechos"] = {}
			var ez: CocheSim = null
			var dz := 55.0
			for g: CocheSim in carrera.coches:
				if g.id == due or g.volcado_t > 0.0 or g.fantasma_t > 0.0 or o["hechos"].has(g.id):
					continue
				var qz := g.pos + Vector3(0, 0.9, 0) - p
				var lz := qz.length() * (1.0 if qz.dot(v) > 0.0 or int(o["n"]) > 0 else 3.0)
				if lz < dz:
					dz = lz
					ez = g
			if ez != null:
				var hz := (ez.pos + Vector3(0, 0.9, 0) - p).normalized()
				v = v.lerp(hz * maxf(34.0, ez.vel.length() + 24.0), minf(1.0, dt * 5.0))
			else:
				v.y -= 5.0 * dt
			p += v * dt
			p.y = maxf(p.y, t.altura(p.x, p.z, p.y) + 0.5)
			nodo.basis = Basis(Vector3(0, 0, 1), 0.18 * sin(ti * 7.0)) * Basis(Vector3.UP, ti * 15.0)
			if ez != null and p.distance_to(ez.pos + Vector3(0, 0.9, 0)) < 2.4 + ez.radio_c * 0.5:
				o["hechos"][ez.id] = true
				o["n"] = int(o["n"]) + 1
				v = v * 0.5 + Vector3(0, 7.0, 0)
				if autoridad:
					_aplicar(ez, "pizza", Vector3.ZERO, due)
				Locas.reventar(self, "sandia", carrera.M(p))
			if autoridad:
				if int(o["n"]) > 3 or ti > 5.0:
					_quitar(oid)
					return
			elif ti > 6.0:
				quita_visual(oid)
				return
		"farolillo":
			# flota despacito, sube, y baja encima de su objetivo
			var cf := _coche(int(o["obj"]))
			if cf != null and cf.volcado_t <= 0.0:
				var qf := cf.pos + Vector3(0, 1.4, 0) - p
				var lf := maxf(0.1, Vector2(qf.x, qf.z).length())
				var alto := 3.5 * smoothstep(5.0, 22.0, lf)
				v = v.lerp(Vector3(qf.x, qf.y + alto, qf.z).normalized() * (cf.vel.length() + 15.0), minf(1.0, dt * 2.6))
			else:
				v = v.lerp(Vector3(v.x * 0.9, -1.5, v.z * 0.9), minf(1.0, dt * 1.2))
			p += v * dt
			nodo.basis = Basis(Vector3(0, 0, 1), 0.16 * sin(ti * 3.1)) * Basis(Vector3.RIGHT, 0.12 * sin(ti * 2.3)) * Basis(Vector3.UP, ti * 1.2)
			if autoridad:
				var g := _coche_cerca(p, 2.3, due)
				if g != null or p.y < t.altura(p.x, p.z, p.y) + 0.2 or ti > 9.0:
					for w: CocheSim in carrera.coches:
						if w.id != due and w.volcado_t <= 0.0 and w.pos.distance_to(p) < 5.0:
							_aplicar(w, "farolillo", (Vector3(w.pos.x - p.x, 0, w.pos.z - p.z)).normalized() * 4.0, due)
					_explotar(oid, p, 0.1, "bomba")
					return
			elif ti > 10.0:
				quita_visual(oid)
				return
		"cubito":
			v.y -= 14.0 * dt
			p += v * dt
			nodo.basis = Basis(Vector3(1, 0.4, 0.2).normalized(), ti * 9.0)
			var sh := t.altura(p.x, p.z, p.y) + 0.3
			if p.y < sh:
				p.y = sh
				o["n"] = int(o["n"]) + 1
				v = Vector3(v.x * 0.9, absf(v.y) * 0.35, v.z * 0.9)
			if autoridad:
				var g := _coche_cerca(p, 2.1, due)
				if g != null:
					_aplicar(g, "hielo", Vector3.ZERO, due)
					_quitar(oid)
					return
				if int(o["n"]) > 5 or ti > 4.0:
					_quitar(oid)
					return
			elif ti > 5.0:
				quita_visual(oid)
				return
		"castana":
			v.y -= 14.0 * dt
			p += v * dt
			nodo.basis = Basis(Vector3(1, 0.3, 0).normalized(), ti * 21.0)
			var sq := t.altura(p.x, p.z, p.y) + 0.1
			if p.y < sq:
				p.y = sq
				o["n"] = int(o["n"]) + 1
				v = Vector3(v.x * 0.6, absf(v.y) * 0.4, v.z * 0.6)
			if autoridad:
				var g := _coche_cerca(p, 1.7, due)
				if g != null:
					_aplicar(g, "castana", Vector3.ZERO, due)
					_quitar(oid)
					return
				if int(o["n"]) > 1 or ti > 2.5:
					_quitar(oid, true)
					return
			elif ti > 3.5:
				quita_visual(oid)
				return
		"chapa":
			# a ras de suelo, girando como un disco y buscando un poco al de delante
			var ex := _objetivo_de(p, v, 45.0, due)
			var hv := Vector3(v.x, 0, v.z)
			if ex != null:
				hv = hv.normalized().slerp(Vector3(ex.pos.x - p.x, 0, ex.pos.z - p.z).normalized(), minf(1.0, dt * 2.6)) * hv.length()
			p += hv * dt
			v = hv
			p.y = lerpf(p.y, t.altura(p.x, p.z, p.y) + 0.8, minf(1.0, dt * 9.0))
			nodo.basis = Basis(Vector3(0, 0, 1), 0.16 * sin(ti * 9.0)) * Basis(Vector3.UP, ti * 17.0)
			if autoridad:
				var g := _coche_cerca(p, 2.2, due)
				if g != null and ti > float(o.get("t_g", 0.0)):
					_aplicar(g, "chapa", hv.normalized() * 5.0, due)
					o["t_g"] = ti + 0.4
					o["n"] = int(o["n"]) + 1
				if int(o["n"]) > 1 or ti > 3.2:
					_quitar(oid)
					return
			elif ti > 4.0:
				quita_visual(oid)
				return
		"fardo", "garrafa", "piel":
			# cae, resbala un poco y ahí se queda estorbando
			if int(o["fase"]) == 0:
				v.y -= 15.0 * dt
				p += v * dt
				var sf := t.altura(p.x, p.z, p.y) + 0.17
				nodo.basis = Basis(Vector3.UP, ti * 2.0) * Basis(Vector3.RIGHT, 0.35 * sin(ti * 9.0) if tipo == "piel" else minf(ti, 0.7) * 5.0)
				if p.y < sf:
					p.y = sf
					v = Vector3(v.x * (1.0 - minf(1.0, 3.0 * dt)), absf(v.y) * 0.3 if v.y < -3.0 else 0.0, v.z * (1.0 - minf(1.0, 3.0 * dt)))
					nodo.basis = Basis(Vector3.UP, oid * 1.3 + minf(ti, 3.0))
					if Vector2(v.x, v.z).length() < 1.0:
						o["fase"] = 1
			if autoridad:
				var g := _coche_cerca(p + Vector3(0, 0.5, 0), 1.9, due if ti < 1.6 else -1)
				if g != null:
					_aplicar(g, tipo, Vector3.ZERO, due)
					_quitar(oid)
					return
				if ti > 25.0:
					_quitar(oid)
					return
			elif ti > 27.0:
				quita_visual(oid)
				return
		"cochecito":
			# sin conductor y cuesta abajo: se lleva a tres por delante y se para
			v.y -= 16.0 * dt
			p += v * dt
			var sc := t.altura(p.x, p.z, p.y)
			var nc := Vector3.UP
			if p.y < sc + 0.05:
				p.y = sc
				nc = t.normal(p.x, p.z, p.y)
				v.y = (v.y * -0.25) if v.y < -6.0 else 0.0
				v += Vector3(nc.x, 0, nc.z) * 8.0 * dt
				v -= Vector3(v.x, 0, v.z) * 0.09 * dt
			var ec := _objetivo_de(p, v, 26.0, due)
			var hv := Vector3(v.x, 0, v.z)
			if ec != null and hv.length() > 4.0:
				var qh := Vector3(ec.pos.x - p.x, 0, ec.pos.z - p.z).normalized()
				hv = hv.normalized().slerp(qh, minf(1.0, dt * 1.6)) * hv.length()
				v = Vector3(hv.x, v.y, hv.z)
			if hv.length() > 0.5:
				var xc := nc.cross(hv).normalized()
				var bc := Basis(xc, nc, xc.cross(nc))
				nodo.basis = nodo.basis.orthonormalized().slerp(bc, minf(1.0, dt * 10.0)) if ti > dt * 1.5 else bc
			if autoridad:
				var g := _coche_cerca(p + Vector3(0, 0.8, 0), 2.7, due)
				if g != null and ti > float(o.get("t_g", 0.0)):
					_aplicar(g, "atropello", hv.normalized() * 8.0, due)
					o["t_g"] = ti + 0.6
					o["n"] = int(o["n"]) + 1
					v *= 0.8
				if int(o["n"]) > 2 or ti > 8.0 or (ti > 1.0 and hv.length() < 3.0):
					_quitar(oid, true)
					return
			elif ti > 10.0:
				quita_visual(oid)
				return
		"harina":
			# el saco cae, revienta y deja una nube blanca unos segundos
			if int(o["fase"]) == 0:
				v.y -= 13.0 * dt
				p += v * dt
				nodo.basis = Basis(Vector3(1, 0.3, 0).normalized(), ti * 3.0)
				if p.y < t.altura(p.x, p.z, p.y) + 0.2:
					p.y = t.altura(p.x, p.z, p.y)
					o["fase"] = 1
					nodo.basis = Basis()
					(nodo.get_child(0) as Node3D).visible = false
					(nodo.get_child(1) as GPUParticles3D).emitting = true
					Son.en("splat", carrera.M(p), 0.7, 0.7, 90.0)
					o["t"] = 0.0
			else:
				if autoridad and int(ti * 4.0) != int((ti - dt) * 4.0) and ti < 7.0:
					for g: CocheSim in carrera.coches:
						if g.id != due and g.pos.distance_squared_to(p) < 56.0:
							_aplicar(g, "harina", Vector3.ZERO, due)
				if ti > 6.0:
					(nodo.get_child(1) as GPUParticles3D).emitting = false
				if ti > 9.0:
					quita_visual(oid)
					return
		"verdin":
			v *= 1.0 - minf(1.0, 1.6 * dt)
			p += v * dt
			p.y = lerpf(p.y, t.altura(p.x, p.z, p.y) + 1.5, minf(1.0, dt * 2.0))
			if autoridad and int(ti * 3.0) != int((ti - dt) * 3.0) and ti < 3.4:
				for g: CocheSim in carrera.coches:
					if g.id != due and g.pos.distance_squared_to(p) < 30.0:
						_aplicar(g, "fumigado", Vector3.ZERO, due)
			if ti > 2.2:
				(nodo.get_child(0) as GPUParticles3D).emitting = false
			if ti > 5.0:
				quita_visual(oid)
				return
		"botella":
			# sale dando tumbos, empujada por su propia espuma
			var cb := _coche(int(o["obj"]))
			var ve := v.length()
			if cb != null and cb.volcado_t <= 0.0 and ti > 0.12:
				var hacia := (cb.pos + cb.vel * 0.12 + Vector3(0, 0.8 + cb.elev, 0) - p).normalized()
				v = v.normalized().slerp(hacia, minf(1.0, dt * 5.5)) * minf(ve + 40.0 * dt, 95.0)
			else:
				v.y -= 7.0 * dt
			v += Vector3(sin(ti * 21.0 + oid), 0.5 * cos(ti * 17.0), cos(ti * 19.0 + oid)) * 14.0 * dt
			p += v * dt
			var sb := t.altura(p.x, p.z, p.y)
			if p.y < sb + 0.5 and ti < 0.6:
				p.y = sb + 0.5
				v.y = absf(v.y)
			if v.length_squared() > 0.1:
				nodo.basis = Basis.looking_at(-v.normalized(), Vector3.UP) * Basis(Vector3(0, 0, 1), ti * 14.0)
			if autoridad and (_coche_cerca(p, 2.4, due) != null or p.y < sb or ti > 3.0):
				_explotar(oid, p, 5.0, "refresco", due)
				return
			elif ti > 4.0:
				quita_visual(oid)
				return
		"gallina", "clueca":
			var c := _coche(int(o["obj"]))
			var vh := Vector2(v.x, v.z)
			if c != null and c.volcado_t <= 0.0:
				var d2 := Vector2(c.pos.x - p.x, c.pos.z - p.z)
				vh = vh.lerp(d2.normalized() * maxf(20.0, Vector2(c.vel.x, c.vel.z).length() + 10.0), minf(1.0, dt * 3.0))
			v = Vector3(vh.x, 0, vh.y)
			p += v * dt
			p.y = t.altura(p.x, p.z, p.y) + absf(sin(ti * 13.0 + oid)) * 0.55
			nodo.basis = Basis(Vector3.UP, atan2(v.x, v.z) + sin(ti * 11.0) * 0.3) * Basis(Vector3(0, 0, 1), sin(ti * 26.0) * 0.25)
			if autoridad:
				var g := _coche_cerca(p, 2.3, due)
				if g != null and ti > 0.2:
					_aplicar(g, "gallina", Vector3.ZERO, due)
					_quitar(oid)
					return
				if ti > 9.0:
					_quitar(oid)
					return
			elif ti > 11.0:
				quita_visual(oid)
				return
		"cerdo":
			# galopa pegado al suelo, a saltos, detrás del suyo
			var cc := _coche(int(o["obj"]))
			var vc := Vector2(v.x, v.z)
			if cc != null and cc.volcado_t <= 0.0 and ti > 0.35:
				var dc := Vector2(cc.pos.x - p.x, cc.pos.z - p.z)
				vc = vc.lerp(dc.normalized() * maxf(19.0, Vector2(cc.vel.x, cc.vel.z).length() + 9.0), minf(1.0, dt * 2.6))
			v = Vector3(vc.x, 0, vc.y)
			p += v * dt
			var tr := ti * 11.0 + oid
			p.y = t.altura(p.x, p.z, p.y) + absf(sin(tr)) * 0.42
			nodo.basis = Basis(Vector3.UP, atan2(v.x, v.z)) * Basis(Vector3.RIGHT, 0.30 * cos(tr)) * Basis(Vector3(0, 0, 1), 0.08 * sin(tr * 0.5))
			if autoridad:
				var g := _coche_cerca(p, 2.4, due)
				if g != null and ti > 0.2:
					_aplicar(g, "cerdo", v.normalized() * 6.5, due)
					_quitar(oid)
					return
				if ti > 9.0:
					_quitar(oid)
					return
			elif ti > 11.0:
				quita_visual(oid)
				return
		"noria":
			# rueda por la carretera, bota en los baches y se lleva por delante a todos los que pilla
			v.y -= 16.0 * dt
			p += v * dt
			var sn = t.altura(p.x, p.z, p.y) + Locas.Feria.RN + 0.1
			if p.y < sn:
				if v.y < -5.0:
					Locas.reventar(self, "vaca", carrera.M(p - Vector3(0, Locas.Feria.RN, 0)))
				p.y = sn
				v.y = maxf(0.0, -v.y * 0.35)
			if carrera.terreno.costa or carrera.terreno.neon or carrera.terreno.tumba != null:
				# por la carretera de la isla sigue la curva
				var rn = carrera.terreno.ruta.proyectar(p.x, p.z, -1)
				var dn = carrera.terreno.ruta.direccion(rn.x + 14.0)
				var vh := Vector2(v.x, v.z)
				vh = vh.lerp((dn - Vector2(dn.y, -dn.x) * clampf(rn.y * 0.04, -0.4, 0.4)).normalized() * vh.length(), minf(1.0, dt * 3.0))
				v.x = vh.x
				v.z = vh.y
			var gv := Vector2(v.x, v.z).length()
			nodo.basis = Basis(Vector3.UP, atan2(v.x, v.z)) * Basis(Vector3(0, 0, 1), 0.05 * sin(ti * 5.0)) * Basis(Vector3.RIGHT, fposmod(ti * gv / Locas.Feria.RN, TAU))
			if autoridad:
				for g: CocheSim in carrera.coches:
					if g.id == due or g.volcado_t > 0.0 or (o["objs"] as Array).has(g.id):
						continue
					var dg := g.pos - p
					if Vector2(dg.x, dg.z).length_squared() < 9.5 and absf(g.pos.y + g.elev - (p.y - Locas.Feria.RN)) < 4.5:
						(o["objs"] as Array).append(g.id)
						_aplicar(g, "noria", Vector3(v.x, 0, v.z) * 0.30 + Vector3(dg.x, 0, dg.z).normalized() * 3.0, due)
				if ti > 5.4:
					_explotar(oid, p, 6.0, "metralla", due)
					return
			elif ti > 6.2:
				quita_visual(oid)
				return
		"tarta", "batido", "loncha":
			v.y -= 9.8 * dt
			var c := _coche(int(o["obj"]))
			if c != null:
				var d := c.pos + Vector3(0, 1.0 + c.elev, 0) - p
				var dist := maxf(1.0, d.length())
				v = v.lerp(d / dist * (c.vel.length() + 36.0) + Vector3(0, 3.0, 0) * minf(1.0, dist / 20.0), minf(1.0, dt * 5.0))
			p += v * dt
			nodo.basis = Basis(Vector3.UP, atan2(v.x, v.z)) * Basis(Vector3.RIGHT, minf(1.4, ti * 3.0)) * Basis(Vector3.UP, ti * 9.0)
			if autoridad:
				var g := _coche_cerca(p, 2.5, due)
				if g != null:
					_aplicar(g, tipo, Vector3.ZERO, due)
					_quitar(oid)
					return
				if p.y < t.altura(p.x, p.z, p.y) or ti > 4.0:
					_quitar(oid)
					return
			elif ti > 5.0:
				quita_visual(oid)
				return
		"guante":
			var c := _coche(due)
			var u := ti / 0.5
			if c == null or u >= 1.0:
				quita_visual(oid)
				return
			var tr := c.transformacion()
			var z := tr.basis.z.normalized()
			var largo := 9.0 * sin(minf(1.0, u * 1.0) * PI)
			var ini := tr * Vector3(0, 0.95, c.semi + c.radio_c + 0.1)
			p = ini + z * largo
			var b := Basis(tr.basis.x.normalized(), tr.basis.y.normalized(), z)
			nodo.basis = b
			(nodo.get_child(1) as Node3D).position = Vector3(0, 0, -largo)
			(nodo.get_child(1) as Node3D).scale = Vector3(1, 1, maxf(0.1, largo - 0.5))
			if autoridad and int(o["n"]) == 0 and u < 0.65:
				var g := _coche_cerca(p, 2.7, due)
				if g != null:
					o["n"] = 1
					_aplicar(g, "guante", z * 15.0, due)
		"yunque":
			var c := _coche(int(o["obj"]))
			var sombra: MeshInstance3D = nodo.get_child(1)
			var suelo := t.altura(p.x, p.z, p.y)
			if int(o["fase"]) == 0:
				v.y -= 34.0 * dt
				p.y += v.y * dt
				if c != null and p.y - suelo > 4.0:
					# lo sigue mientras cae, un pelo por delante
					var q := c.pos + c.vel * 0.08
					p.x = lerpf(p.x, q.x, minf(1.0, dt * 14.0))
					p.z = lerpf(p.z, q.z, minf(1.0, dt * 14.0))
				nodo.rotation = Vector3(0.12 * sin(ti * 9.0), ti * 0.8, 0.1 * cos(ti * 7.0))
				var alto := clampf(1.0 - (p.y - suelo) / 42.0, 0.05, 1.0)
				sombra.global_transform = Transform3D(Basis.from_scale(Vector3(2.4 * alto, 1, 2.4 * alto)), Vector3(p.x, suelo + 0.12, p.z))
				if p.y <= suelo + 0.6:
					p.y = suelo
					o["fase"] = 1
					o["t"] = 0.0
					sombra.visible = false
					nodo.rotation = Vector3(0, nodo.rotation.y, 0)
					Locas.reventar(self, "vaca", carrera.M(p))
					Locas.reventar(self, "vaca", carrera.M(p + Vector3(0, 0.6, 0)))
					for g: CocheSim in carrera.coches:
						if g.id != due and g.pos.distance_squared_to(p) < 14.0 and not bool(g.st.get("barco", false)):
							g.aplasta_t = 5.0
							if autoridad:
								_aplicar(g, "yunque", Vector3.ZERO, due)
						elif g.pos.distance_squared_to(p) < 600.0 and g.es_jugador and not g.remoto:
							g.golpe = maxf(g.golpe, 0.5)
			else:
				p.y = suelo - smoothstep(2.0, 3.0, ti) * 2.0
				if ti > 3.0:
					quita_visual(oid)
					return
		"encoge", "rayo":
			var im: ImmediateMesh = (nodo.get_child(0) as MeshInstance3D).mesh
			im.clear_surfaces()
			(nodo.get_child(0) as Node3D).global_transform = Transform3D()
			var c := _coche(due)
			if ti > (0.45 if o["tipo"] == "encoge" else 0.4) or c == null:
				quita_visual(oid)
				return
			var ini := c.pos + Vector3(0, minf(c.alto_total, 4.0) + 0.6 + c.elev, 0)
			p = ini
			im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
			var cam := _camara()
			var lista: Array = o["objs"] if o["tipo"] == "rayo" else [int(o["obj"])]
			var hay := false
			for id in lista:
				var g := _coche(int(id))
				if g == null:
					continue
				hay = true
				var fin := g.pos + Vector3(0, 0.8 + g.elev, 0)
				if o["tipo"] == "rayo":
					for k in 2:
						Locas.chispazo(im, ini, fin, cam, Color(0.45, 0.75, 1.0), 0.22, maxf(0.6, ini.distance_to(fin) * 0.06))
				else:
					Locas.chispazo(im, ini, fin, cam, Color(1.0, 0.3, 0.85), 0.5, 0.05)
					Locas.chispazo(im, ini, fin, cam, Color(0.4, 1.0, 0.9), 0.14, 0.55)
			if not hay:
				im.surface_set_color(Color(0, 0, 0, 0))
				for k in 3:
					im.surface_add_vertex(ini)
			im.surface_end()
		"agujero":
			var ab: Node3D = nodo.get_child(1)
			if int(o["fase"]) == 0:
				v.y -= 12.0 * dt
				p += v * dt
				nodo.rotate(Vector3(1, 0.3, 0).normalized(), dt * 7.0)
				if p.y < t.altura(p.x, p.z, p.y) + 1.0 or ti > 1.6:
					o["fase"] = 1
					o["t"] = 0.0
					p.y = t.altura(p.x, p.z, p.y) + 2.6
					v = Vector3.ZERO
					nodo.basis = Basis()
					(nodo.get_child(0) as Node3D).visible = false
					ab.visible = true
			else:
				var abre := minf(1.0, ti / 0.5) * (1.0 - smoothstep(3.7, 4.0, ti))
				ab.scale = Vector3.ONE * maxf(0.02, 1.5 * abre * (1.0 + 0.05 * sin(ti * 20.0)))
				ab.rotation = Vector3(0.25 * sin(ti * 1.3), ti * 5.0, 0.15)
				if autoridad and int(ti * 10.0) != int((ti - dt) * 10.0):
					for g: CocheSim in carrera.coches:
						if g.id == due:
							continue
						var d := p - g.pos
						d.y = 0.0
						var dist := d.length()
						if ti > 3.9:
							if dist < 9.0:
								_aplicar(g, "escupe", -d.normalized() * 7.0, due)
								g_marca(o, g.id)
						elif dist < 22.0 and dist > 0.5:
							_aplicar(g, "succion", d / dist * (5.0 * (1.0 - dist / 26.0)) - g.vel * Vector3(0.09, 0, 0.09), due)
				if ti > 4.0:
					quita_visual(oid)
					boom_visual(-1, p, false)
					return
		"disco":
			var alt := t.altura(p.x, p.z, p.y)
			if int(o["fase"]) == 0:
				v.y -= 9.0 * dt
				p += v * dt
				if ti > 0.9 or p.y < alt + 3.0:
					o["fase"] = 1
					o["t"] = 0.0
			else:
				# frena y se queda flotando a 8 metros
				v = v.lerp(Vector3.ZERO, minf(1.0, dt * 3.0))
				p += v * dt
				p.y = lerpf(p.y, alt + 8.0 + sin(ti * 2.0) * 0.4, minf(1.0, dt * 4.0))
				if autoridad and int(ti * 3.0) != int((ti - dt) * 3.0):
					for g: CocheSim in carrera.coches:
						if g.id != due and Vector2(g.pos.x - p.x, g.pos.z - p.z).length_squared() < 484.0:
							_aplicar(g, "disco", Vector3.ZERO, due)
				if ti > 5.5:
					quita_visual(oid)
					return
			(nodo.get_child(0) as Node3D).rotation.y = ti * 2.2
			(nodo.get_child(1) as Node3D).rotation.y = -ti * 1.7
			(nodo.get_child(1) as Node3D).visible = int(o["fase"]) == 1
			(nodo.get_child(2) as OmniLight3D).light_color = Color.from_hsv(fmod(ti * 0.7, 1.0), 0.8, 1.0)
		"te":
			v.y -= 9.8 * dt
			p += v * dt
			nodo.basis = Basis.looking_at(-v.normalized(), Vector3.UP) * Basis.from_scale(Vector3.ONE * (1.0 + ti * 1.6))
			var g := _coche_cerca(p, 2.6, due)
			if g != null or p.y < t.altura(p.x, p.z, p.y) or ti > 1.5:
				if autoridad and g != null:
					_aplicar(g, "te", Vector3.ZERO, due)
				quita_visual(oid)
				return
		"musicazo":
			# la onda sale de los altavoces y se lleva a los de alrededor
			if int(o["fase"]) == 0:
				o["fase"] = 1
				for k in 3:
					carrera.poderes._onda(p + Vector3(0, 0.5 * k, 0), 27.0 - 5.0 * k, 0.6 + 0.12 * k, [Color(1.0, 0.45, 0.2, 0.9), Color(1.0, 0.85, 0.3, 0.8), Color(0.3, 0.9, 0.85, 0.8)][k])
				if autoridad:
					for q: CocheSim in carrera.coches:
						var dq := q.pos - p
						var l := Vector2(dq.x, dq.z).length()
						if q.id == due or q.volcado_t > 0.0 or q.atraviesa() or l > 27.0 or l < 0.1 or absf(dq.y) > 6.0:
							continue
						_aplicar(q, "musicazo", Vector3(dq.x, 0, dq.z) / l * lerpf(15.0, 6.0, l / 27.0) + Vector3(0, lerpf(8.0, 3.5, l / 27.0), 0), due)
			if ti > 0.8:
				quita_visual(oid)
				return
		"pilum", "flecha", "jabalina":
			v.y -= 9.8 * dt
			p += v * dt
			nodo.basis = Basis.looking_at(-v.normalized(), Vector3.UP)
			if autoridad:
				var g := _coche_cerca(p, 2.0, due)
				if g != null:
					_aplicar(g, "clavos", Vector3.ZERO, due)
					_quitar(oid)
					return
				if p.y < t.altura(p.x, p.z, p.y) or ti > 3.0:
					_quitar(oid)
					return
			elif ti > 3.4:
				quita_visual(oid)
				return
		"misil":
			var c := _coche(int(o["obj"]))
			var vel := v.length()
			if ti < 0.4 or c == null:
				vel = minf(95.0, vel + 60.0 * dt)
				v = v.normalized() * vel
				if c == null and ti > 0.4:
					v.y -= 14.0 * dt
			else:
				# se va girando hacia su presa, un poco por delante, y haciendo eses
				var d := c.pos + Vector3(0, 0.9 + c.elev, 0) - p
				var dist := maxf(1.0, d.length())
				d += c.vel * minf(1.2, dist / maxf(30.0, vel))
				d += Vector3(sin(ti * 7.0 + oid), cos(ti * 6.0 + oid * 2.0), cos(ti * 8.0 + oid)) * minf(9.0, dist * 0.16)
				vel = lerpf(vel, maxf(78.0, c.vel.length() + 48.0), minf(1.0, dt * 2.5))
				v = (v.normalized().slerp(d.normalized(), minf(1.0, dt * (3.2 + 60.0 / dist))) if v.normalized().dot(d.normalized()) > -0.98 else d.normalized()) * vel
			p += v * dt
			var alto := t.altura(p.x, p.z, p.y)
			if c != null and p.y < alto + 1.4 and Vector2(c.pos.x - p.x, c.pos.z - p.z).length() > 7.0:
				p.y = alto + 1.4
				v.y = maxf(v.y, 4.0)
			nodo.basis = Basis.looking_at(-v.normalized(), Vector3.UP if absf(v.normalized().y) < 0.97 else Vector3.RIGHT)
			o["oid_e"] = oid
			carrera.poderes.humo(oid, p - v.normalized() * 1.2)
			if autoridad:
				var g := _coche_cerca(p, 3.0, due)
				if g != null and (c == null or g == c or ti > 0.6):
					_aplicar(g, "misil", Vector3(v.x, 0, v.z).normalized() * 6.0, due)
					evento.emit({"t": "arma_fx", "op": "boom", "oid": oid, "p": p, "g": true})
					boom_visual(oid, p, true)
					return
				if ti > 8.0 or (p.y < alto and ti > 0.5):
					evento.emit({"t": "arma_fx", "op": "boom", "oid": oid, "p": p, "g": true})
					boom_visual(oid, p, true)
					return
			elif ti > 8.6:
				quita_visual(oid)
				return
		"meteoro":
			# baja en diagonal hacia donde va a estar el primero
			var c := _coche(int(o["obj"]))
			var falta := maxf(0.05, 2.7 - ti)
			var fin := (c.pos + c.vel * minf(falta, 0.35)) if c != null else Vector3(p.x, t.altura(p.x, p.z, p.y), p.z)
			v = (fin - p) / falta
			p += v * dt
			nodo.basis = Basis(Vector3(0.6, 0.3, 0.7).normalized(), ti * 3.0)
			o["oid_e"] = oid
			carrera.poderes.humo(oid, p, 3.6, 3.5, Color(0.42, 0.34, 0.3))
			if ti >= 2.68:
				if autoridad:
					for g: CocheSim in carrera.coches:
						if g.id == due:
							continue
						var d := g.pos - p
						d.y = 0.0
						var l := d.length()
						if l < 26.0:
							_aplicar(g, "temblor", (d / maxf(0.5, l)) * lerpf(12.0, 4.0, l / 26.0) + Vector3(0, lerpf(15.0, 5.0, l / 26.0), 0), due)
					evento.emit({"t": "arma_fx", "op": "boom", "oid": oid, "p": p, "g": true})
				if autoridad or ti > 3.0:
					carrera.poderes._onda(p + Vector3(0, 0.4, 0), 30.0, 0.8, Color(1.0, 0.6, 0.25, 0.95))
					for k in 3:
						boom_visual(-1, p + Vector3(cos(k * 2.1) * 3.0, 1.0, sin(k * 2.1) * 3.0), true)
					boom_visual(oid, p, true)
					return
		"bala":
			v.y -= 9.8 * dt
			p += v * dt
			nodo.rotate(Vector3(1, 0.2, 0).normalized(), dt * 9.0)
			if autoridad:
				var g := _coche_cerca(p, 2.4, due)
				if g != null:
					_aplicar(g, "bolazo", Vector3(v.x, 0, v.z).normalized() * 11.0, due)
					_explotar(oid, p, 3.5, "metralla", due)
					return
				if p.y < t.altura(p.x, p.z, p.y) or ti > 3.0:
					_explotar(oid, p, 5.0, "metralla", due)
					return
			elif ti > 3.4:
				quita_visual(oid)
				return
		"bolaza":
			# vuela, bota y sigue rodando hasta que se para
			v.y -= 14.0 * dt
			p += v * dt
			var sb := t.altura(p.x, p.z, p.y) + 0.72
			if p.y < sb:
				p.y = sb
				if v.y < -2.5:
					v.y = -v.y * 0.42
					v.x *= 0.88
					v.z *= 0.88
				else:
					v.y = 0.0
				var roz := exp(-0.55 * dt)
				v.x *= roz
				v.z *= roz
			var vh := Vector2(v.x, v.z).length()
			if vh > 0.3:
				nodo.rotate(Vector3(v.z, 0, -v.x).normalized(), vh * dt / 0.72)
			if autoridad:
				var g := _coche_cerca(p, 2.5, due)
				if g != null and vh > 5.0 and int(o["n"]) != g.id + 1:
					_aplicar(g, "bolazo", Vector3(v.x, 0, v.z) * 0.34, due)
					g_marca(o, g.id + 1)
					o["fase"] = int(o["fase"]) + 1
					v.x *= 0.62
					v.z *= 0.62
					v.y = maxf(v.y, 3.5)
				if ti > 5.0 or vh < 1.2 or int(o["fase"]) > 3:
					_quitar(oid)
					return
			elif ti > 5.4:
				quita_visual(oid)
				return
		"col":
			v.y -= 7.0 * dt
			p += v * dt
			nodo.rotate(Vector3(1, 0.2, 0).normalized(), dt * 9.0)
			if autoridad:
				var g := _coche_cerca(p, 2.5, due)
				if g != null:
					_aplicar(g, "col", Vector3(v.x, 0, v.z).normalized() * 9.0, due)
					_quitar(oid)
					return
				if p.y < t.altura(p.x, p.z, p.y) or ti > 2.5:
					_quitar(oid)
					return
			elif ti > 3.0:
				quita_visual(oid)
				return
	o["pos"] = p
	o["vel"] = v
	nodo.global_position = p


func g_marca(o: Dictionary, id: int) -> void:
	o["n"] = id


const DE_CASA := ["tostada", "roomba", "charco", "ropa", "piano", "ding"]
static var _mallas_casa := {}


## Los objetos de casa, con el mismo atlas que los coches
func _visual_casa(tipo: String, prenda: int) -> Node3D:
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	if tipo == "ding":
		var sm := SphereMesh.new()
		sm.radius = 1.0
		sm.height = 2.0
		sm.radial_segments = 24
		sm.rings = 12
		mi.mesh = sm
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.albedo_color = Color(0.4, 1.0, 0.65, 0.45)
		mi.material_override = mat
	else:
		var clave := "%s%d" % [tipo, prenda if tipo == "ropa" else 0]
		if not _mallas_casa.has(clave):
			var s := M.new()
			match tipo:
				"tostada":
					Piezas.rebanada(s, Vector3.ZERO, Vector3(1, 0, 0), Vector3(0, 1, 0), 0.55)
				"roomba":
					Piezas.roomba(s, Vector3(0, 0.08, 0))
					var g := M.new()
					g.suma(s, Transform3D(Basis().scaled(Vector3.ONE * 2.2), Vector3.ZERO))
					s = g
				"piano":
					Piezas.piano(s, Vector3.ZERO)
				"ropa":
					# mucho más grandes que en el tendedero: son las de la abuela
					if prenda == 0:
						Piezas.bragas(s, Vector3(0, 0.6, 0), 1.0, Color(1.0, 0.55, 0.7))
					elif prenda == 1:
						Piezas.calzoncillos(s, Vector3(0, 0.6, 0), 1.0)
					else:
						Piezas.camiseta(s, Vector3(0, 0.8, 0), 1.1, Color(0.35, 0.6, 0.95))
				"charco":
					# manchas de agua azul solapadas, con papel higiénico flotando
					for q in [[0.0, 0.0, 2.3], [1.4, 0.8, 1.3], [-1.3, 0.9, 1.2], [0.6, -1.5, 1.4], [-1.0, -1.1, 1.3]]:
						M.t(s, Vector3(q[0], 0, q[1]), Vector3(q[0], 0.03, q[1]), q[2], float(q[2]) * 0.96, Color(0.25, 0.62, 0.95), 14, M.VIDRIO, M.LISA)
					M.b(s, Vector3(0.7, 0.05, 0.3), Vector3(0.9, 0.015, 0.16), Color.WHITE)
					M.b(s, Vector3(-0.8, 0.05, -0.6), Vector3(0.16, 0.015, 0.7), Color.WHITE)
			_mallas_casa[clave] = s.malla()
		mi.mesh = _mallas_casa[clave]
		mi.material_override = ModeloCoche.material_rueda()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	return n


func _visual(tipo: String, prenda := 0) -> Node3D:
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	match tipo:
		"clavos", "perfora", "escopeta", "arpon":
			var b := BoxMesh.new()
			b.size = Vector3(0.08, 0.08, 0.7) if tipo != "arpon" else Vector3(0.1, 0.1, 1.6)
			mi.mesh = b
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.albedo_color = {"clavos": Color(1, 0.85, 0.3), "perfora": Color(0.4, 1, 0.5), "escopeta": Color(1, 1, 1), "arpon": Color(0.7, 0.7, 0.75)}[tipo]
		"pinchos":
			# tira de clavos sobre una alfombra
			var b3 := BoxMesh.new()
			b3.size = Vector3(4.5, 0.06, 0.8)
			mi.mesh = b3
			mat.albedo_color = Color(0.2, 0.18, 0.16)
			for k in 12:
				var pin := MeshInstance3D.new()
				var pc := CylinderMesh.new()
				pc.top_radius = 0.0
				pc.bottom_radius = 0.07
				pc.height = 0.25
				pin.mesh = pc
				var mp := StandardMaterial3D.new()
				mp.albedo_color = Color(0.8, 0.8, 0.82)
				mp.metallic = 0.8
				pc.material = mp
				pin.position = Vector3(-2.1 + k * 0.38, 0.15, -0.2 + (k % 2) * 0.4)
				n.add_child(pin)
		"humo", "nube":
			var hm := Efectos.humo(90)
			var pm: ParticleProcessMaterial = hm.process_material.duplicate()
			pm.scale_min = 5.0
			pm.scale_max = 9.0
			pm.initial_velocity_min = 0.5
			pm.initial_velocity_max = 2.5
			pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
			pm.emission_sphere_radius = 4.0
			pm.color_ramp = Efectos._rampa(Color(0.12, 0.12, 0.12, 0.85), Color(0.25, 0.25, 0.25, 0.0)) if tipo == "humo" else Efectos._rampa(Color(0.95, 0.97, 1.0, 0.8), Color(1, 1, 1, 0.0))
			hm.process_material = pm
			hm.lifetime = 3.0
			hm.emitting = true
			n.add_child(hm)
			return n
		"aceite":
			var cm2 := CylinderMesh.new()
			cm2.top_radius = 2.6
			cm2.bottom_radius = 2.6
			cm2.height = 0.03
			mi.mesh = cm2
			mat.albedo_color = Color(0.04, 0.03, 0.03)
			mat.roughness = 0.05
			mat.metallic_specular = 1.0
		"proyectil", "obus":
			# proyectil con su trazadora
			var cp := CapsuleMesh.new()
			cp.radius = 0.11 if tipo == "proyectil" else 0.2
			cp.height = 0.7 if tipo == "proyectil" else 1.1
			mi.mesh = cp
			mi.rotation = Vector3(PI * 0.5, 0, 0)
			mat.albedo_color = Color(0.3, 0.3, 0.26)
			if prenda == 77:          # la lata de tomate
				var la := CylinderMesh.new()
				la.top_radius = 0.24
				la.bottom_radius = 0.24
				la.height = 0.55
				la.radial_segments = 14
				mi.mesh = la
				mat.albedo_color = Color(0.82, 0.14, 0.1)
				mat.metallic = 0.3
				mat.roughness = 0.35
				var ar := MeshInstance3D.new()
				var ca := CylinderMesh.new()
				ca.top_radius = 0.25
				ca.bottom_radius = 0.25
				ca.height = 0.60
				ca.radial_segments = 14
				ar.mesh = ca
				ar.scale = Vector3(0.97, 1.0, 0.97)
				var ma := StandardMaterial3D.new()
				ma.albedo_color = Color(0.8, 0.8, 0.82)
				ma.metallic = 0.8
				ma.roughness = 0.3
				ar.material_override = ma
				ar.rotation = mi.rotation
				n.add_child(ar)
			var tz = Locas.Andante.llama(0.16 if tipo == "proyectil" else 0.24, 4.5 if tipo == "proyectil" else 3.0)
			tz.rotation = Vector3(-PI * 0.5, 0, 0)
			n.add_child(tz)
		"paquete":
			var caja := BoxMesh.new()
			caja.size = Vector3(0.95, 0.78, 0.85)
			mi.mesh = caja
			mat.albedo_color = Color(0.72, 0.53, 0.33)
			mat.roughness = 0.95
			for q in [Vector3(0.18, 0.79, 0.86), Vector3(0.96, 0.79, 0.10)]:
				var cinta := MeshInstance3D.new()
				var bc := BoxMesh.new()
				bc.size = q
				cinta.mesh = bc
				var mc := StandardMaterial3D.new()
				mc.albedo_color = Color(0.86, 0.28, 0.2)
				cinta.material_override = mc
				n.add_child(cinta)
			for l in [1.0, -1.0]:
				var le := Label3D.new()
				le.text = "?"
				le.font_size = 96
				le.pixel_size = 0.0062
				le.modulate = Color(0.16, 0.1, 0.06)
				le.outline_size = 0
				le.position = Vector3(0.24, 0, l * 0.432)
				le.rotation.y = 0.0 if l > 0.0 else PI
				n.add_child(le)
		"cohete":
			var b2 := BoxMesh.new()
			b2.size = Vector3(0.25, 0.25, 1.1)
			mi.mesh = b2
			mat.albedo_color = Color(0.85, 0.15, 0.1)
		"mina":
			var luz := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.12
			sm.height = 0.24
			luz.mesh = sm
			if _mat_luz == null:
				_mat_luz = StandardMaterial3D.new()
				_mat_luz.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				_mat_luz.albedo_color = Color(1, 0.1, 0.05)
			luz.material_override = _mat_luz
			luz.position = Vector3(0, 0.15, 0)
			n.add_child(luz)
			var cm := CylinderMesh.new()
			cm.top_radius = 0.45
			cm.bottom_radius = 0.55
			cm.height = 0.16
			mi.mesh = cm
			mat.albedo_color = Color(0.2, 0.22, 0.18)
		_:
			var sm2 := SphereMesh.new()
			sm2.radius = 0.35
			sm2.height = 0.7
			mi.mesh = sm2
			mat.albedo_color = Color(0.12, 0.12, 0.12)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	return n
