extends RefCounted
## Carrocerías con curvas: a partir de una ficha (largo, ancho, línea de cintura, cabina, ejes…) saca los costados con
## los pasos de rueda recortados, capó y techo abombados, cristales con pilares, parachoques, faros y pegatinas.
## Todo mira a +Z y el suelo está en y = 0. Sin texturas propias: usa las casillas de Malla.gd.

const M := preload("res://scripts/Malla.gd")
const FILAS := [0.0, 0.2, 0.5, 0.8, 0.94, 1.0]
const FILAS_L := [0.0, 0.5, 1.0]
const NEGRO := Color(0.075, 0.078, 0.085)


# ------------------------------------------------------------------ la forma

static func _interp(l: Array, z: float) -> float:
	if z >= float(l[0][0]):
		return float(l[0][1])
	for i in l.size() - 1:
		var a: Array = l[i]
		var b: Array = l[i + 1]
		if z >= float(b[0]):
			return lerpf(float(b[1]), float(a[1]), (z - float(b[0])) / maxf(1e-4, float(a[0]) - float(b[0])))
	return float(l[-1][1])


## Medio ancho a lo largo del coche: las esquinas de delante y detrás van redondeadas en planta
static func _hw(F: Dictionary, z: float) -> float:
	var h: float = F["W"] * 0.5
	var rf: float = F.get("rf", 0.35)
	var rr: float = F.get("rr", 0.25)
	var df: float = F["L"] * 0.5 - z
	var dr: float = F["L"] * 0.5 + z
	if df < rf:
		var t := clampf(1.0 - df / rf, 0.0, 1.0)
		h -= float(F.get("cf", 0.2)) * (1.0 - sqrt(maxf(0.0, 1.0 - t * t)))
	if dr < rr:
		var t := clampf(1.0 - dr / rr, 0.0, 1.0)
		h -= float(F.get("cr", 0.14)) * (1.0 - sqrt(maxf(0.0, 1.0 - t * t)))
	return h


## Punto del costado a la altura y en la sección z (z teórica; el morro y la cola se inclinan)
static func _pos(F: Dictionary, z: float, y: float) -> Vector3:
	var yb: float = F["yb"]
	var yt := _interp(F["borde"], z)
	var t := clampf((y - yb) / maxf(0.05, yt - yb), 0.0, 1.0)
	var x := _hw(F, z)
	x -= float(F.get("bajo", 0.05)) * pow(maxf(0.0, (0.45 - t) / 0.45), 2.0)
	x -= float(F.get("cint", 0.07)) * pow(maxf(0.0, (t - 0.5) / 0.5), 2.2)
	var ens: float = F.get("ens", 0.0)
	if ens > 0.0:
		for ze in F["ejes"]:
			var rh := _alto_arco(F)
			var d := Vector2((z - float(ze)) * rh / _radio_arco(F), y - float(F["r"])).length() - rh
			var e := clampf(1.0 - maxf(0.0, d) / 0.28, 0.0, 1.0)
			x += ens * e * e * (3.0 - 2.0 * e)
	var df: float = F["L"] * 0.5 - z
	var dr: float = F["L"] * 0.5 + z
	var wf := clampf(1.0 - df / (float(F.get("rf", 0.35)) + 0.35), 0.0, 1.0)
	var wr := clampf(1.0 - dr / (float(F.get("rr", 0.25)) + 0.35), 0.0, 1.0)
	var zz := z - wf * wf * (float(F.get("incl_f", 0.12)) * pow(t, 1.8) + 0.06 * pow(1.0 - t, 2.0))
	zz += wr * wr * (float(F.get("incl_r", 0.06)) * pow(t, 1.8) + 0.05 * pow(1.0 - t, 2.0))
	return Vector3(x, y, zz)


## Medio largo del paso de rueda (el alto va aparte, en _alto_arco: con ruedas grandes es una elipse)
static func _radio_arco(F: Dictionary) -> float:
	return float(F.get("arco_z", float(F["r"]) + float(F.get("arco", 0.09))))


static func _alto_arco(F: Dictionary) -> float:
	return float(F["r"]) + float(F.get("arco", 0.09))


## Copia la ficha con los pasos de rueda a la medida de una rueda de radio rr y dice en "_sube" cuánto hay que
## levantar la carrocería para que la rueda quepa entera (antes las ruedas grandes atravesaban la chapa).
static func adapta(F: Dictionary, rr: float) -> Dictionary:
	var G := F.duplicate(false)
	var r: float = F["r"]
	var d := rr - r
	G["_sube"] = maxf(0.0, d)
	if d < 0.005:
		return G
	var gap := maxf(0.075, float(F.get("arco", 0.09)))
	var h: float = float(F["L"]) * 0.5
	var ej: Array = F["ejes"]
	var rz_max := 9.0
	for z in ej:
		rz_max = minf(rz_max, h - absf(z) - 0.05)
		for z2 in ej:
			if z2 != z:
				rz_max = minf(rz_max, absf(float(z2) - float(z)) * 0.5 - 0.02)
	var sub := d
	while true:
		var cy := rr - sub               # centro de la rueda visto desde la carrocería
		var ry := cy + rr + gap - r      # alto que necesita el arco
		var tope := 9.0
		var rz := 0.0
		for i in 13:
			var y := lerpf(float(F["yb"]), cy + rr * 0.985, i / 12.0)
			var f := sqrt(maxf(0.02, 1.0 - pow(clampf((y - r) / ry, 0.0, 1.0), 2.0)))
			if y > r:
				rz = maxf(rz, sqrt(maxf(0.0, rr * rr - (y - cy) * (y - cy))) / f + 0.03)
			else:
				rz = maxf(rz, sqrt(maxf(0.0, rr * rr - (y - cy) * (y - cy))) + 0.045)
		var rz2 := minf(rz, rz_max)
		for z in ej:
			for i in range(-6, 7):
				var u := i / 6.5
				tope = minf(tope, (_interp(F["borde"], float(z) + u * rz2) - 0.07 - r) / sqrt(1.0 - u * u))
		if (ry <= tope and rz <= rz_max + 0.005) or sub > d * 2.0 + 0.35:
			G["arco"] = minf(ry, tope) - r
			G["arco_z"] = rz2
			G["_sube"] = sub
			return G
		sub += 0.02
	return G


## Altura del borde de abajo del costado en z (sube por encima de la rueda)
static func _bajo(F: Dictionary, z: float) -> float:
	var y: float = F["yb"]
	var R := _radio_arco(F)
	for ze in F["ejes"]:
		var d := absf(z - float(ze))
		if d < R:
			y = maxf(y, float(F["r"]) + _alto_arco(F) * sqrt(1.0 - (d / R) * (d / R)))
	return minf(y, _interp(F["borde"], z) - 0.05)


## Secciones a lo largo del coche: puntas redondeadas, pasos de rueda, quiebros de la línea y juntas de puertas
static func _estaciones(F: Dictionary, det: bool) -> Array:
	var h: float = F["L"] * 0.5
	var zs: Array = []
	var rf: float = F.get("rf", 0.35)
	var rr: float = F.get("rr", 0.25)
	for a in ([0.0, 25.0, 50.0, 72.0, 90.0] if det else [0.0, 45.0, 90.0]):
		zs.append(h - rf * (1.0 - sin(deg_to_rad(a))))
		zs.append(-h + rr * (1.0 - sin(deg_to_rad(a))))
	var R := _radio_arco(F)
	var a0 := asin(clampf((float(F["yb"]) - float(F["r"])) / _alto_arco(F), -0.6, 0.95))
	var np := 8 if det else 4
	for ze in F["ejes"]:
		for i in np + 1:
			var a := lerpf(a0, PI - a0, float(i) / np)
			zs.append(float(ze) + R * cos(a))
		if det and float(F.get("ens", 0.0)) > 0.0:
			for d in [0.12, 0.28]:      # donde acaba el ensanche de la aleta (si no, la puerta sale abombada)
				zs.append(float(ze) + R + d)
				zs.append(float(ze) - R - d)
	for p in F["borde"]:
		zs.append(float(p[0]))
	for s in F["secc"]:
		zs.append(float(s[0]))
	if F.has("cab"):
		zs.append(float(F["cab"]["zb"]))
		zs.append(float(F["cab"]["zl"]))
	zs = zs.filter(func(z): return z <= h + 0.001 and z >= -h - 0.001)
	zs.sort_custom(func(a, b): return a > b)
	var r: Array = []
	for z in zs:
		if r.is_empty() or float(r[-1]) - z > 0.012:
			r.append(z)
	return r


static func coche(s: RefCounted, F: Dictionary, q: Array, det: bool) -> void:
	var zs := _estaciones(F, det)
	_costados(s, F, zs, det)
	if not F.get("sin_arcos", false):
		_arcos(s, F, det)
	_tapa(s, F, 1.0, det)
	_tapa(s, F, -1.0, det)
	_tapas_arriba(s, F, zs, q, det)
	if F.has("cab"):
		_cabina(s, F, q, det)
	# fondo oscuro (de lejos y volcado no se ve hueco)
	var W: float = F["W"]
	var L: float = F["L"]
	var yb: float = F["yb"]
	var an_h := W * 0.5 - 0.02
	var ej: Array = F["ejes"]
	var R := _radio_arco(F)
	if not ej.is_empty():
		var zmin: float = ej.min() + R
		var zmax: float = ej.max() - R
		M.co(s, Vector3(0, yb + 0.1, (zmin + zmax) * 0.5), Vector3(an_h - 0.03, 0, 0), Vector3(0, 0.08, 0), Vector3(0, 0, (zmax - zmin) * 0.5), NEGRO, M.PLASTICO)
	var f0 := L * 0.5 - 0.14 - float(F.get("incl_f", 0.12)) - float(F.get("cf", 0.2)) * 0.6
	var f1 := -L * 0.5 + 0.12 + float(F.get("incl_r", 0.06)) + float(F.get("cr", 0.14)) * 0.6
	M.co(s, Vector3(0, yb + 0.12, (f0 + f1) * 0.5), Vector3(W * 0.5 - float(F.get("hueco", 0.36)), 0, 0), Vector3(0, 0.1, 0), Vector3(0, 0, (f0 - f1) * 0.5), NEGRO, M.PLASTICO)


## solo: "" = todo · "puertas" = nada más que las puertas (para cuando salen volando); un_lado: 0 los dos
static func _costados(s: RefCounted, F: Dictionary, zs: Array, det: bool, solo := "", un_lado := 0.0) -> void:
	var sin_p: bool = F.get("_sin_puertas", false)
	var filas: Array = FILAS if det else FILAS_L
	var secc: Array = F["secc"]
	var yb: float = F["yb"]
	for lado in ([1.0, -1.0] if un_lado == 0.0 else [un_lado]):
		for k in secc.size():
			var es_p: bool = secc[k][1] == M.PUERTA
			if (solo == "puertas") != es_p and (solo == "puertas" or sin_p):
				continue
			var z0: float = secc[k][0]
			var z1: float = secc[k + 1][0] if k + 1 < secc.size() else -F["L"] * 0.5
			if es_p and sin_p and solo == "":
				# sin puerta: queda el estribo y el marco negro alrededor del hueco
				for zz in [z0, z1]:
					var pa := _pos(F, zz, yb + 0.02)
					var pb := _pos(F, zz, _interp(F["borde"], zz) - 0.01)
					var dz: float = -0.03 if zz == z0 else 0.03
					s.cuad(Vector3(pa.x * lado, pa.y, pa.z), Vector3(pb.x * lado, pb.y, pb.z), Vector3((pb.x - 0.12) * lado, pb.y, pb.z + dz), Vector3((pa.x - 0.12) * lado, pa.y, pa.z + dz), NEGRO, M.PLASTICO, Vector3(lado, 0, 0))
				var pe := _pos(F, (z0 + z1) * 0.5, yb)
				M.co(s, Vector3((pe.x - 0.07) * lado, yb + 0.07, (z0 + z1) * 0.5), Vector3(0.07, 0, 0), Vector3(0, 0.07, 0), Vector3(0, 0, (z0 - z1) * 0.5), M.PINTA, M.LISA)
				continue
			var usa: Array = zs.filter(func(z): return z <= z0 + 0.013 and z >= z1 - 0.013)
			var nu := usa.size()
			if nu < 2:
				continue
			var pp := PackedVector3Array()
			var tt := PackedVector2Array()
			for f in filas:
				for z in usa:
					var y0 := _bajo(F, z)
					var y1 := _interp(F["borde"], z)
					var y := lerpf(y0, y1, f)
					var P := _pos(F, z, y)
					P.x *= lado
					pp.push_back(P)
					tt.push_back(M.uv(secc[k][1], (z0 - z) / maxf(0.01, z0 - z1), 1.0 - (y - yb) / maxf(0.05, y1 - yb)))
			var base: int = s.piel(pp, tt, nu, filas.size(), M.PINTA, Vector3(lado, 0, 0))
			# el canto de arriba se funde con el capó y abajo se oscurece un poco
			for i in nu:
				var a: int = base + (filas.size() - 1) * nu + i
				s.n[a] = (s.n[a] + Vector3.UP * 0.9).normalized()
				if det:
					s.n[a - nu] = (s.n[a - nu] + Vector3.UP * 0.35).normalized()
				s.c[base + i] = Color(0.72, 0.72, 0.72, 0)


## Paso de rueda: labio por fuera, túnel oscuro y pared de dentro
static func _arcos(s: RefCounted, F: Dictionary, det: bool) -> void:
	var R := _radio_arco(F)
	var r: float = F["r"]
	var ry := _alto_arco(F)
	var a0 := asin(clampf((float(F["yb"]) - r) / ry, -0.6, 0.95))
	var np := 8 if det else 4
	var hueco: float = F.get("hueco", 0.36)
	var labio: float = F.get("labio", 0.035)
	var col_l: Color = F.get("labio_col", M.PINTA)
	for ze in F["ejes"]:
		for lado in [1.0, -1.0]:
			var fuera := PackedVector3Array()
			var ang: Array = []
			for i in np + 1:
				var a := lerpf(a0, PI - a0, float(i) / np)
				var z := float(ze) + R * cos(a)
				var y := maxf(float(F["yb"]), r + ry * sin(a))
				y = minf(y, _interp(F["borde"], z) - 0.05)
				var P := _pos(F, z, y)
				fuera.push_back(Vector3(P.x * lado, y, P.z))
				ang.append(a)
			var xi: float = lado * (float(F["W"]) * 0.5 - hueco)
			var tun := PackedVector3Array()
			var tt := PackedVector2Array()
			for j in 2:
				for i in np + 1:
					tun.push_back(fuera[i] if j == 0 else Vector3(xi, fuera[i].y, fuera[i].z))
					tt.push_back(M.uv(M.PLASTICO, 0.5, 0.5))
			s.piel(tun, tt, np + 1, 2, Color(0.035, 0.035, 0.04), Vector3(0, -1, 0))
			# pared interior
			for i in np:
				s.trian(Vector3(xi, float(F["yb"]) - 0.02, ze), Vector3(xi, tun[i].y, tun[i].z), Vector3(xi, tun[i + 1].y, tun[i + 1].z),
					Color(0.03, 0.03, 0.035), M.PLASTICO, Vector3(lado, 0, 0))
			if det and labio > 0.0:
				var lp := PackedVector3Array()
				var lt := PackedVector2Array()
				var sal: float = F.get("labio_sale", 0.02)
				for fl in [[0.0, 0.0], [0.15, 1.0], [0.85, 1.0], [1.0, 0.0]]:
					for i in np + 1:
						var d := Vector3(0, sin(ang[i]), cos(ang[i]))
						lp.push_back(fuera[i] + d * labio * float(fl[0]) + Vector3(lado * (sal * float(fl[1]) + 0.002), 0, 0))
						lt.push_back(M.uv(M.LISA if col_l.a < 0.5 else M.PLASTICO, float(i) / np, float(fl[0])))
				s.piel(lp, lt, np + 1, 4, col_l, Vector3(lado, 0, 0))


## z del morro (lado 1) o la cola (lado -1) en el punto (x, y): para poner encima faros, calandra…
static func cara_z(F: Dictionary, lado: float, x: float, y: float) -> float:
	var P := _pos(F, lado * float(F["L"]) * 0.5, y)
	var k := clampf(x / maxf(0.05, P.x), -1.0, 1.0)
	return P.z + lado * float(F.get("arqueo", 0.06)) * (1.0 - k * k)


static func _tapa(s: RefCounted, F: Dictionary, lado: float, det: bool) -> void:
	var filas: Array = FILAS if det else FILAS_L
	var ks := [-1.0, -0.66, -0.33, 0.0, 0.33, 0.66, 1.0] if det else [-1.0, 0.0, 1.0]
	var zt: float = lado * float(F["L"]) * 0.5
	var yb: float = F["yb"]
	var y1 := _interp(F["borde"], zt)
	var pp := PackedVector3Array()
	var tt := PackedVector2Array()
	var cel: Rect2 = F.get("cel_morro", M.LISA) if lado > 0.0 else F.get("cel_cola", M.PORTON)
	for f in filas:
		var y := lerpf(yb, y1, f)
		var P := _pos(F, zt, y)
		for k in ks:
			pp.push_back(Vector3(P.x * k, y, cara_z(F, lado, P.x * k, y)))
			tt.push_back(M.uv(cel, 0.5 + 0.5 * k * lado, 1.0 - f))
	var base: int = s.piel(pp, tt, ks.size(), filas.size(), M.PINTA, Vector3(0, 0, lado))
	var nu := ks.size()
	for i in nu:
		s.c[base + i] = Color(0.7, 0.7, 0.7, 0)
	# los lados comparten curva con el costado
	for j in filas.size():
		s.n[base + j * nu] = (s.n[base + j * nu] + Vector3(-0.8, 0, 0)).normalized()
		s.n[base + j * nu + nu - 1] = (s.n[base + j * nu + nu - 1] + Vector3(0.8, 0, 0)).normalized()


## Punto de la tapa de arriba (capó, maletero): k = -1..1 a lo ancho
static func arriba(F: Dictionary, z: float, k: float) -> Vector3:
	var P := _pos(F, z, _interp(F["borde"], z))
	var h: float = F["L"] * 0.5
	var df := h - z
	var dr := h + z
	var fin := clampf(minf(df, dr) / 0.35, 0.0, 1.0)
	var y := P.y + float(F.get("corona", 0.05)) * (1.0 - k * k) * fin
	var bu: float = F.get("capo_sube", 0.0)
	if bu > 0.0 and z > 0.0:
		var ac: float = F.get("capo_ancho", 0.62)
		y += bu * smoothstep(ac + 0.1, ac, absf(k)) * clampf(df / 0.12, 0.0, 1.0)
	var zz := P.z
	if df < 0.3:
		zz += float(F.get("arqueo", 0.06)) * (1.0 - k * k) * (1.0 - df / 0.3)
	if dr < 0.3:
		zz -= float(F.get("arqueo", 0.06)) * (1.0 - k * k) * (1.0 - dr / 0.3)
	return Vector3(P.x * k, y, zz)


static func _tapas_arriba(s: RefCounted, F: Dictionary, zs: Array, q: Array, det: bool) -> void:
	var h: float = F["L"] * 0.5
	var ks := [-1.0, -0.72, -0.6, -0.3, 0.0, 0.3, 0.6, 0.72, 1.0] if det else [-1.0, -0.5, 0.0, 0.5, 1.0]
	var tramos: Array = []       # [z0, z1, casilla, medio hueco del centro]
	if F.has("cab"):
		var zb: float = F["cab"]["zb"]
		var zl: float = F["cab"]["zl"]
		if not q.has("capo"):
			tramos.append([h, zb - 0.02, F.get("cel_capo", M.CAPO), 0.0])
		if zl > -h + 0.05 and not F.get("sin_maletero", false):
			tramos.append([zl + 0.02, -h, F.get("cel_male", M.LISA), 0.0])
		if float(F["cab"].get("ci", 0.03)) > 0.08:
			tramos.append([zb, zl, M.LISA, (float(F["W"]) * 0.5 - float(F["cab"]["ci"]) - 0.1) / (float(F["W"]) * 0.5)])
	for x in F.get("tramos", []):
		tramos.append(x)
	for tr in tramos:
		var z0: float = tr[0]
		var z1: float = tr[1]
		var usa: Array = zs.filter(func(z): return z <= z0 + 0.001 and z >= z1 - 0.001)
		if usa.is_empty() or absf(float(usa[0]) - z0) > 0.012:
			usa.push_front(z0)
		if absf(float(usa[-1]) - z1) > 0.012:
			usa.append(z1)
		# menos cortes a lo largo: con las puntas y tres o cuatro por medio basta
		var pocas: Array = []
		for z in usa:
			if pocas.is_empty() or float(pocas[-1]) - z > (0.09 if det else (0.5 if h - absf(z) > 0.4 else 0.06)) or z == usa[-1]:
				pocas.append(z)
		var hueco: float = tr[3]
		for lado in ([0.0] if hueco <= 0.0 else [-1.0, 1.0]):
			var kk: Array = ks if lado == 0.0 else [hueco * lado, lerpf(hueco, 1.0, 0.5) * lado, lado]
			if lado < 0.0:
				kk.reverse()
			var pp := PackedVector3Array()
			var tt := PackedVector2Array()
			for z in pocas:
				for k in kk:
					pp.push_back(arriba(F, z, k))
					tt.push_back(M.uv(tr[2], 0.5 - 0.5 * k, (z0 - z) / (z0 - z1) if z0 <= 0.0 else 1.0 - (z0 - z) / (z0 - z1)))
			var base: int = s.piel(pp, tt, kk.size(), pocas.size(), M.PINTA, Vector3.UP)
			for j in pocas.size():
				for e in [0, kk.size() - 1]:
					if absf(kk[e]) > 0.99:
						s.n[base + j * kk.size() + e] = (s.n[base + j * kk.size() + e] + Vector3(signf(kk[e]) * 0.7, 0, 0)).normalized()


# ------------------------------------------------------------------ cabina

static func _base_cab(F: Dictionary, z: float, lado: float) -> Vector3:
	var P := _pos(F, z, _interp(F["borde"], z))
	return Vector3(lado * (P.x - float(F["cab"].get("ci", 0.03))), P.y - 0.012, P.z)


static func _alto_cab(F: Dictionary, z: float, lado: float) -> Vector3:
	var C: Dictionary = F["cab"]
	return Vector3(lado * (float(F["W"]) * 0.5 - float(F.get("cint", 0.07)) - float(C.get("ci", 0.03)) - float(C.get("tum", 0.13))), float(C["y"]) - 0.055, z)


static func _cabina(s: RefCounted, F: Dictionary, q: Array, det: bool) -> void:
	var C: Dictionary = F["cab"]
	var zb: float = C["zb"]
	var zf: float = C["zf"]
	var zt: float = C["zt"]
	var zl: float = C["zl"]
	var sin_cristal := q.has("cristales")
	var sin_techo := q.has("techo")
	var vent: Array = C["vent"]
	var total := 0.0
	for w in vent:
		total += float(w[1])
	var nv := 3 if det else 2
	# costados: pilares y ventanillas
	for lado in [1.0, -1.0]:
		var acc := 0.0
		for w in vent:
			var u0 := acc / total
			acc += float(w[1])
			var u1 := acc / total
			if w[0] == "c" and (sin_cristal or _en_puerta(F, lerpf(zb, zl, (u0 + u1) * 0.5))):
				continue
			var cris: bool = w[0] == "c" or w[0] == "k"
			var v0 := 0.0
			var v1 := 0.92 if cris else 1.0
			if sin_techo and not cris:
				v1 = 0.55
			if sin_techo and cris:
				continue
			var pp := PackedVector3Array()
			var tt := PackedVector2Array()
			for j in nv:
				var vv := lerpf(v0, v1, float(j) / (nv - 1))
				for uu in [u0, u1]:
					var a := _base_cab(F, lerpf(zb, zl, uu), lado)
					var b := _alto_cab(F, lerpf(zf, zt, uu), lado)
					var P := a.lerp(b, vv) + Vector3(lado * float(C.get("abomba", 0.025)) * sin(PI * clampf(vv, 0.0, 1.0)), 0, 0)
					if cris:
						P.x += lado * 0.004
					pp.push_back(P)
					var c0: Rect2 = M.VENTANA if w[0] == "c" else M.CORTINA
					if not cris:
						c0 = w[2] if w.size() > 2 else M.LISA
					var au := 0.0 if uu == u0 else 1.0
					tt.push_back(M.uv(c0, au, 1.0 - float(j) / (nv - 1)))
			s.piel(pp, tt, 2, nv, Color.WHITE if cris else M.PINTA, Vector3(lado, 0, 0))
			if cris:
				# marco de arriba, pintado
				var m0 := _base_cab(F, lerpf(zb, zl, u0), lado).lerp(_alto_cab(F, lerpf(zf, zt, u0), lado), 0.92)
				var m1 := _base_cab(F, lerpf(zb, zl, u1), lado).lerp(_alto_cab(F, lerpf(zf, zt, u1), lado), 0.92)
				s.cuad(m0, m1, _alto_cab(F, lerpf(zf, zt, u1), lado), _alto_cab(F, lerpf(zf, zt, u0), lado), M.PINTA, M.LISA, Vector3(lado, 0.1, 0))
	# parabrisas y luneta (curvos en planta), con sus pilares a los lados
	for fr in [1.0, -1.0]:
		var zc: float = zb if fr > 0.0 else zl
		var zr: float = zf if fr > 0.0 else zt
		var A := _base_cab(F, zc, 1.0)
		var B := _alto_cab(F, zr, 1.0)
		var bom: float = C.get("curva", 0.09) if fr > 0.0 else C.get("curva_t", 0.05)
		var cel: Rect2 = C.get("cel_pb", M.PARABRISAS) if fr > 0.0 else C.get("cel_lun", M.LUNETA)
		var pt := func(k: float, vv: float) -> Vector3:
			var a := Vector3(A.x * k, A.y + float(F.get("corona", 0.05)) * (1.0 - k * k) * (1.0 if fr > 0.0 else 0.4), A.z + fr * bom * (1.0 - k * k))
			var b := Vector3(B.x * k, B.y + _abomba_techo(k) * 0.35, B.z + fr * bom * 0.5 * (1.0 - k * k))
			return a.lerp(b, vv) + Vector3(float(C.get("abomba", 0.025)) * sin(PI * vv) * k * k * k, 0.0, fr * 0.02 * sin(PI * vv) * (1.0 - k * k))
		if sin_techo and fr < 0.0:
			continue
		var tras_pint: bool = fr < 0.0 and C.get("trasera_chapa", false)
		if not sin_cristal and not tras_pint:
			var ks := [-0.94, -0.5, 0.0, 0.5, 0.94] if det else [-0.94, 0.0, 0.94]
			var pp := PackedVector3Array()
			var tt := PackedVector2Array()
			for j in nv:
				var vv := lerpf(0.02, 0.95, float(j) / (nv - 1))
				for k in ks:
					pp.push_back(pt.call(k, vv) + Vector3(0, 0, fr * 0.004))
					tt.push_back(M.uv(cel, 0.5 + 0.5 * k / 0.94 * fr, 1.0 - float(j) / (nv - 1)))
			s.piel(pp, tt, ks.size(), nv, Color.WHITE, Vector3(0, 0.2, fr))
		if tras_pint:
			var ks2 := [-0.94, 0.0, 0.94]
			var p2 := PackedVector3Array()
			var t2 := PackedVector2Array()
			for vv in [0.0, 1.0]:
				for k in ks2:
					p2.push_back(pt.call(k, vv))
					t2.push_back(M.uv(M.LISA, 0.5 + 0.5 * k, 1.0 - vv))
			s.piel(p2, t2, 3, 2, M.PINTA, Vector3(0, 0, fr))
		for lado in [1.0, -1.0]:
			var p3 := PackedVector3Array()
			var t3 := PackedVector2Array()
			for j in nv:
				for k in [0.92, 1.0]:
					p3.push_back(pt.call(k * lado, float(j) / (nv - 1)))
					t3.push_back(M.uv(M.LISA, k, 1.0 - float(j) / (nv - 1)))
			s.piel(p3, t3, 2, nv, M.PINTA, Vector3(lado * 0.4, 0.1, fr))
		s.cuad(pt.call(-0.94, 0.95), pt.call(0.94, 0.95), pt.call(0.94, 1.0), pt.call(-0.94, 1.0), M.PINTA, M.LISA, Vector3(0, 0.3, fr))
	if not sin_techo:
		var ks3 := [-1.0, -0.88, -0.5, 0.0, 0.5, 0.88, 1.0] if det else [-1.0, -0.6, 0.0, 0.6, 1.0]
		var zz3 := [zf, zf - 0.18, (zf + zt) * 0.5, zt + 0.15, zt] if det else [zf, (zf + zt) * 0.5, zt]
		var pp := PackedVector3Array()
		var tt := PackedVector2Array()
		for j in zz3.size():
			var z: float = zz3[j]
			var B := _alto_cab(F, z, 1.0)
			var canto := 0.35 if j == 0 or j == zz3.size() - 1 else 1.0
			for k in ks3:
				var bz := 0.0
				if j == 0:
					bz = float(C.get("curva", 0.09)) * 0.5 * (1.0 - k * k)
				elif j == zz3.size() - 1:
					bz = -float(C.get("curva_t", 0.05)) * 0.5 * (1.0 - k * k)
				pp.push_back(Vector3(B.x * k, B.y + _abomba_techo(k) * canto, z + bz))
				tt.push_back(M.uv(C.get("cel_techo", M.TECHO), 0.5 - 0.5 * k, (zf - z) / (zf - zt)))
		var base: int = s.piel(pp, tt, ks3.size(), zz3.size(), M.PINTA, Vector3.UP)
		for j in zz3.size():
			for e in [0, ks3.size() - 1]:
				s.n[base + j * ks3.size() + e] = (s.n[base + j * ks3.size() + e] + Vector3(signf(ks3[e]), 0, 0)).normalized()
	if sin_techo or sin_cristal or F.get("_sin_puertas", false):
		_interior(s, F, q)


## ¿Esta ventanilla va en una puerta que ya no está?
static func _en_puerta(F: Dictionary, z: float) -> bool:
	if not F.get("_sin_puertas", false):
		return false
	var secc: Array = F["secc"]
	for k in secc.size():
		if secc[k][1] == M.PUERTA and z < float(secc[k][0]) + 0.1 and z > (float(secc[k + 1][0]) if k + 1 < secc.size() else -9.0):
			return true
	return false


static func _abomba_techo(k: float) -> float:
	return 0.055 * (1.0 - pow(absf(k), 3.0))


## Asientos, volante, salpicadero y piloto: solo cuando se ven (sin techo o sin cristales)
static func _interior(s: RefCounted, F: Dictionary, q: Array) -> void:
	var C: Dictionary = F["cab"]
	var y0 := _interp(F["borde"], 0.0)
	var zb: float = C["zb"]
	var zl: float = C["zl"]
	var w: float = float(F["W"]) * 0.5 - 0.1
	M.co(s, Vector3(0, y0 - 0.42, (zb + zl) * 0.5), Vector3(w, 0, 0), Vector3(0, 0.03, 0), Vector3(0, 0, (zb - zl) * 0.5), Color(0.09, 0.08, 0.08), M.PLASTICO)
	M.b(s, Vector3(0, y0 - 0.06, zb - 0.2), Vector3(w * 1.95, 0.24, 0.3), Color(0.07, 0.07, 0.075))
	var zs := (C["zf"] as float) - 0.55
	for lado in [1.0, -1.0]:
		if lado < 0.0 and q.has("asiento"):
			continue
		asiento(s, Vector3(lado * w * 0.48, y0 - 0.36, zs))
	M.piloto(s, Vector3(w * 0.48, y0 - 0.26, zs + 0.06))
	if not q.has("traseros") and zs - zl > 1.3:
		M.b(s, Vector3(0, y0 - 0.25, zs - 0.85), Vector3(w * 1.6, 0.2, 0.45), Color(0.26, 0.2, 0.16), 0, 0, 0, false, M.CUERO)
		M.b(s, Vector3(0, y0 + 0.02, zs - 1.08), Vector3(w * 1.6, 0.5, 0.14), Color(0.26, 0.2, 0.16), 0, 0, 0, false, M.CUERO)


static func asiento(s: RefCounted, p: Vector3, col := Color(0.2, 0.16, 0.14)) -> void:
	M.b(s, p + Vector3(0, 0.08, 0.05), Vector3(0.46, 0.16, 0.46), col, 0, 0, 0, false, M.CUERO)
	M.co(s, p + Vector3(0, 0.4, -0.2), Vector3(0.23, 0, 0), Vector3(0, 0.3, -0.06), Vector3(0, 0.012, 0.06), col, M.CUERO)
	M.b(s, p + Vector3(0, 0.76, -0.27), Vector3(0.24, 0.15, 0.1), col * 0.8)


# ------------------------------------------------------------------ detalles

## Parachoques que abraza la esquina. y = altura, alto = grueso
static func parachoques(s: RefCounted, F: Dictionary, lado: float, y: float, alto: float, sale: float, col: Color, cel: Rect2, det: bool) -> void:
	var h: float = F["L"] * 0.5
	var rx: float = F.get("rf", 0.35) if lado > 0.0 else F.get("rr", 0.25)
	var medio := PackedVector3Array()
	var lim: float = h - 5.0
	for ze in F["ejes"]:
		if float(ze) * lado > 0.0:
			lim = maxf(lim, float(ze) * lado + _radio_arco(F) + 0.015)
	for a in ([-0.35, 0.0, 30.0, 60.0, 90.0] if det else [0.0, 90.0]):
		var z := h - rx * (1.0 - sin(deg_to_rad(maxf(0.0, a)))) - (0.14 if a < 0.0 else 0.0)
		if z < lim:
			if a >= 0.0 and medio.is_empty():
				z = lim
			elif a < 0.0:
				z = lim
			else:
				continue
		var P := _pos(F, z * lado, y)
		medio.push_back(Vector3(P.x, y, P.z))
	var cam := PackedVector3Array(medio)
	var xe: float = medio[medio.size() - 1].x
	for k in ([0.5, 0.0, -0.5] if det else [0.0]):
		cam.push_back(Vector3(xe * k, y, cara_z(F, lado, xe * k, y)))
	for i in range(medio.size() - 1, -1, -1):
		cam.push_back(Vector3(-medio[i].x, y, medio[i].z))
	var e := alto * 0.5
	M.tira(s, cam, [[0.0, e], [sale * 0.8, e], [sale, e * 0.55], [sale, -e * 0.55], [sale * 0.8, -e], [0.0, -e]], col, cel, Vector3(0, y, 0))


## Faro redondo o cuadrado pegado al morro
static func faro(s: RefCounted, F: Dictionary, x: float, y: float, redondo: bool, tam: Vector2) -> void:
	var z := cara_z(F, 1.0, x, y)
	if redondo:
		M.t(s, Vector3(x, y, z - 0.09), Vector3(x, y, z + 0.035), tam.x, tam.x * 0.95, M.C_FARO, 14)
	else:
		var sx := signf(x)
		var a := Vector3(x - tam.x * 0.5, y - tam.y * 0.5, 0)
		var b := Vector3(x + tam.x * 0.5, y - tam.y * 0.5, 0)
		var d := Vector3(x + tam.x * 0.5, y + tam.y * 0.5, 0)
		var e := Vector3(x - tam.x * 0.5, y + tam.y * 0.5, 0)
		for P in 1:
			a.z = cara_z(F, 1.0, a.x, a.y) + 0.018
			b.z = cara_z(F, 1.0, b.x, b.y) + 0.018
			d.z = cara_z(F, 1.0, d.x, d.y) + 0.018
			e.z = cara_z(F, 1.0, e.x, e.y) + 0.018
		# el intermitente (izquierda de la casilla) siempre hacia fuera
		if sx < 0.0:
			s.cuad(a, b, d, e, M.LUZ, M.FARO_C, Vector3(0, 0, 1))
		else:
			s.cuad(b, a, e, d, M.LUZ, M.FARO_C, Vector3(0, 0, 1))


## Pegado en el morro o la cola (calandra, piloto, matrícula): una rejilla que sigue la curva para que la chapa no asome
static func placa(s: RefCounted, F: Dictionary, lado: float, x: float, y: float, w: float, h: float, cel: Rect2, col := Color.WHITE, sale := 0.02, espejo := false) -> void:
	if w <= 0.0:
		return
	var nu := 2 if w < 0.2 else (3 if w < 0.5 else 5)
	var nv := 2 if h < 0.12 else 3
	var pp := PackedVector3Array()
	var tt := PackedVector2Array()
	for j in nv:
		for i in nu:
			var a := float(i) / (nu - 1)
			var b := float(j) / (nv - 1)
			var xx := x + w * (a - 0.5) * lado
			var yy := y + h * (b - 0.5)
			pp.push_back(Vector3(xx, yy, cara_z(F, lado, xx, yy) + lado * sale))
			tt.push_back(M.uv(cel, 1.0 - a if espejo else a, 1.0 - b))
	s.piel(pp, tt, nu, nv, col, Vector3(0, 0, lado))


## Pegatina o dorsal en el costado, siguiendo la chapa
static func pegatina(s: RefCounted, F: Dictionary, lado: float, z: float, y: float, w: float, h: float, cel: Rect2, col := Color.WHITE) -> void:
	var nv := 2 if h < 0.16 else 5
	var nu := 2 if w < 0.6 else 3
	var pp := PackedVector3Array()
	var tt := PackedVector2Array()
	for j in nv:
		for i in nu:
			var a := float(i) / (nu - 1)
			var b := float(j) / (nv - 1)
			var P := _pos(F, z - w * (a - 0.5) * lado, y + h * (b - 0.5))
			pp.push_back(Vector3((P.x + 0.008) * lado, P.y, P.z))
			tt.push_back(M.uv(cel, a, 1.0 - b))
	s.piel(pp, tt, nu, nv, col, Vector3(lado, 0, 0))


static func retrovisores(s: RefCounted, F: Dictionary, z: float, y: float, col := NEGRO) -> void:
	if F.get("_sin_puertas", false):
		return
	var P := _pos(F, z, _interp(F["borde"], z))
	for lado in [1.0, -1.0]:
		M.b(s, Vector3(lado * (P.x + 0.1), y, z), Vector3(0.17, 0.12, 0.09), col, 0.02, 0.0, 0.02, col.a < 0.5)
		M.co(s, Vector3(lado * (P.x + 0.1), y, z - 0.05), Vector3(0.07, 0, 0), Vector3(0, 0.045, 0), Vector3(0, 0, 0.004), M.C_CROMO)
		M.co(s, Vector3(lado * (P.x + 0.01), y - 0.03, z), Vector3(0.05, 0, 0), Vector3(0, 0.015, 0), Vector3(0, 0, 0.02), NEGRO)


## Escape: tubo con la punta cromada y la boca negra
static func escape(s: RefCounted, p: Vector3, dir: Vector3, r := 0.045, largo := 0.3) -> void:
	M.t(s, p - dir * largo, p, r, r * 1.05, M.C_CROMO, 8, M.CROMO_C, M.PLASTICO)
	M.t(s, p - dir * 0.01, p + dir * 0.004, r * 0.78, r * 0.78, Color(0.015, 0.015, 0.015), 8)


## Faldillas detrás de las ruedas
static func faldillas(s: RefCounted, F: Dictionary, zs: Array, col := Color(0.09, 0.09, 0.1)) -> void:
	var R := _radio_arco(F)
	for z in zs:
		for lado in [1.0, -1.0]:
			M.co(s, Vector3(lado * (float(F["W"]) * 0.5 - 0.15), float(F["yb"]) - 0.02, float(z) - R - 0.03), Vector3(0.14, 0, 0), Vector3(0, 0.16, 0), Vector3(0, 0, 0.008), col)
