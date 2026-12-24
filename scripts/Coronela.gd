extends RefCounted
## La Coronela: el galope del caballo y lo que hace ella encima. Lo esculpido, en pruebas/real/amazona.py

const Fig := preload("res://scripts/Figuras.gd")
const Huesos := preload("res://scripts/Huesos.gd")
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
const TORSO := Vector3(0, 1.72, -0.05)
const HOMBRO := Vector3(-0.160, 2.085, 0.110)
const LBR := 0.26
const LAN := 0.24
const NUCA := Vector3(0, 2.325, 0.225)
const MELENA := Vector3(0, 2.345, 0.115)
const CAPA := Vector3(0, 2.12, 0.02)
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


## apunta = 0 revólver en alto … 1 al frente; dir = hacia dónde (ejes del caballo); tiro = 1 → 0 el retroceso
static func postura(p: Dictionary, f: float, k: float, alza: float, apunta: float, dir: Vector3, tiro: float, giro: float, t: float) -> Dictionary:
	var c := TAU * f
	var tr: Transform3D = p["tronco"]
	var pel := tr * Transform3D(Basis(), Vector3.ZERO)
	# va de pie en los estribos: el tronco le quita el cabeceo al caballo y se echa hacia delante
	var gi := clampf(atan2(dir.x, dir.z), -1.7, 1.7) * apunta
	var bto := _x(0.10 * k * sin(c + 0.6) + 0.50 * alza + 0.10 * k + 0.02 * sin(t * 1.6)) * Basis(Vector3.UP, gi * 0.35 - giro * 0.2) * Basis(Vector3(0, 0, 1), -giro * 0.12)
	var to := tr * Transform3D(bto, TORSO - TRONCO + Vector3(0, 0.02 * k * sin(c + 2.0), 0))
	var hom := to * (HOMBRO - TORSO)
	var arr := Vector3(-0.10, 0.92, 0.30).normalized()
	var va := arr.slerp(dir.normalized(), smoothstep(0.0, 1.0, apunta))
	va = (va + Vector3(0, 0.55 * tiro * tiro, 0)).normalized()
	var fin := hom + va * lerpf(0.36, 0.485, apunta) * (1.0 - 0.13 * tiro) + Vector3(-0.07, 0, 0) * (1.0 - apunta)
	var br := Fig.brazo(hom, fin, LBR, LAN, Vector3(-0.8, -0.7, -0.25))
	var ante: Transform3D = br[1]
	var mun := ante.origin - ante.basis.y * LAN
	var x := Vector3.UP.cross(va)
	x = x.normalized() if x.length() > 0.05 else Vector3(1, 0, 0)
	var re := Transform3D(Fig.hueso(Vector3(1, 0, 0)), HOMBRO).affine_inverse()
	var re2 := Transform3D(Fig.hueso(Vector3(1, 0, 0)), HOMBRO + Vector3(-LBR, 0, 0)).affine_inverse()
	var r := {}
	r["huesos"] = [pel * Transform3D(Basis(), -TRONCO), to * Transform3D(Basis(), -TORSO), (br[0] as Transform3D) * re, ante * re2]
	r["mano"] = Transform3D(Basis(x, va.cross(x), va), mun)
	var ca := to * Transform3D(bto.inverse().slerp(Basis(), 0.45) * Basis(Vector3.UP, gi * 0.6 - giro * 0.2 + 0.10 * sin(t * 0.7) * (1.0 - apunta)) * _x(-0.06 - 0.05 * apunta), NUCA - TORSO)
	r["cabeza"] = ca
	r["melena"] = ca * Transform3D(Basis(Vector3.UP, -gi * 0.5) * _x(0.22 * (1.0 - k) * -1.0 + 0.10 * sin(c)), MELENA - NUCA)
	r["capa"] = to * Transform3D(_x(-0.55 * (1.0 - k) + 0.12 * sin(c + 1.0)), CAPA - TORSO)
	return r


static func partes(r: Array, mallas: Callable, base: ShaderMaterial, codigo: String) -> void:
	var p := caballo(0.62, 1.0, 0.0, 0.0, 0.0, 0.0)
	var j := postura(p, 0.62, 1.0, 0.0, 1.0, Vector3(-0.35, 0.05, 1.0), 0.0, 0.0, 0.0)
	var mc := Huesos.material(base, codigo, 17)
	var ms := Huesos.material(base, codigo, 17)
	var mj := Huesos.material(base, codigo, 4)
	var hc := huesos_caballo(p)
	Huesos.doblar(mc, hc, E)
	Huesos.doblar(ms, hc, E)
	Huesos.doblar(mj, j["huesos"], E)
	r.append({"id": "caballo_v", "m": mallas.call("caballo"), "mat": mc, "t": Transform3D()})
	r.append({"id": "silla_v", "m": mallas.call("silla"), "mat": ms, "t": Transform3D()})
	r.append({"id": "jinete_v", "m": mallas.call("jinete"), "mat": mj, "t": Transform3D()})
	var vi := {"crin": [Vector3(0, 1.40, 0.50), Vector3(0, 0.618, -0.786), 0.34, 0.075, 13.0], "cola": [Vector3(0, 1.34, -0.72), Vector3(0, -0.2, -1), 0.9, 0.12, 9.0],
		"melena": [Vector3.ZERO, Vector3(0, -0.1, -1), 0.95, 0.10, 10.0], "capa": [Vector3.ZERO, Vector3(0, -0.2, -1), 0.6, 0.075, 12.0]}
	var todo := _sueltas(p, j)
	for k: String in ["crin", "cola", "melena", "capa", "riendas", "cabeza", "mano"]:
		var t: Transform3D = todo[k]
		var m: Material = base
		if vi.has(k):
			m = Huesos.material_viento(base, codigo, (vi[k][0] as Vector3) * E, vi[k][1], float(vi[k][2]) * E, float(vi[k][3]) * E, vi[k][4])
		r.append({"id": k, "m": mallas.call(k), "mat": m, "t": Transform3D(t.basis, t.origin * E)})


## Las piezas que no se doblan, cada una colgada de lo suyo
static func _sueltas(p: Dictionary, j: Dictionary) -> Dictionary:
	var cu := (p["cuello"] as Transform3D) * Transform3D(Basis(), -CUELLO)
	return {"crin": cu, "riendas": cu.interpolate_with((p["cabeza"] as Transform3D) * Transform3D(Basis(), -CABEZA), 0.4), "cola": (p["tronco"] as Transform3D) * Transform3D(Basis(), -TRONCO),
		"melena": j["melena"], "capa": j["capa"], "cabeza": j["cabeza"], "mano": j["mano"]}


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
	var yaw: float = c.torre_yaw if c != null else 0.9 * sin(t * 0.7)
	var dir := Vector3(sin(yaw), -0.03, cos(yaw))
	var p := caballo(d._giro, d._k * (1.0 - float(st[0])), st[0], float(st[1]) * (1.0 - float(st[0])), t, d._incl)
	var j := postura(p, d._giro, d._k * (1.0 - float(st[0])), st[0], st[2], dir, st[3], d._incl, t)
	var hc := huesos_caballo(p)
	for k: String in ["caballo_v", "silla_v", "jinete_v"]:
		var mi: MeshInstance3D = d.p[k]
		if not mi.has_meta("listo"):
			mi.set_meta("listo", true)
			mi.custom_aabb = AABB(Vector3(-2.5, -0.8, -3.0), Vector3(5.0, 6.0, 6.0))
		Huesos.doblar(mi.material_override, hc if k != "jinete_v" else j["huesos"], E)
	var todo := _sueltas(p, j)
	for k: String in todo:
		var q: Transform3D = todo[k]
		(d.p[k] as Node3D).transform = Transform3D(q.basis, q.origin * E)
	for k: String in ["crin", "cola", "melena", "capa"]:
		((d.p[k] as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("brio", 0.35 + 0.65 * d._k)
