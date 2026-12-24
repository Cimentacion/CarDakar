extends RefCounted
## Vagones de tren de cinco épocas para llevar de remolque: 1830 (diligencia), 1880 (oeste), 1930 (gran lujo), 1960 (acero con
## mirador) y hoy (alta velocidad). Las ventanillas son huecos de verdad y dentro va la gente.
## zt = la zaga del coche; todo hacia −z. vivo = las ruedas y los viajeros los pone RemolqueVivo.gd

const M := preload("res://scripts/Malla.gd")
const Fig := preload("res://scripts/Figuras.gd")
const IDS := ["vagon_1830", "vagon_1880", "vagon_1930", "vagon_1960", "vagon_bala", "vagon_india"]
const HIE := Color(0.2, 0.2, 0.22)
const NEGRO := Color(0.07, 0.07, 0.08)
const ORO := Color(0.98, 0.78, 0.3)
const LATON := Color(0.95, 0.72, 0.28)
const CREMA := Color(0.97, 0.92, 0.78)
const CALIDA := Color(1.0, 0.85, 0.5, 0.75)
const VIA := 0.72             # medio ancho de vía
# ejes: [z desde la zaga, radio] · radios = rueda antigua de palos
const EJES := {
	"vagon_1830": [[-2.1, 0.56], [-5.3, 0.56]],
	"vagon_1880": [[-2.55, 0.43], [-3.75, 0.43], [-8.35, 0.43], [-9.55, 0.43]],
	"vagon_1930": [[-2.5, 0.46], [-3.9, 0.46], [-9.0, 0.46], [-10.4, 0.46]],
	"vagon_1960": [[-2.6, 0.46], [-4.0, 0.46], [-9.4, 0.46], [-10.8, 0.46]],
	"vagon_bala": [[-2.6, 0.45], [-4.0, 0.45], [-9.6, 0.45], [-11.0, 0.45]]}


static func es(k: String) -> bool:
	return k.begins_with("vagon_")


static func de_radios(k: String) -> bool:
	return k in ["vagon_1830", "vagon_1880"]


# ------------------------------------------------------------------ gente

## Asientos con viajero: [sitio desde la zaga, hacia dónde mira, figura, tinte]
static func asientos(k: String) -> Array:
	var r: Array = []
	var ropa := [Color(1, 1, 1), Color(0.86, 0.8, 0.76), Color(1.0, 0.9, 0.82), Color(0.94, 0.94, 1.0), Color(1.0, 0.86, 0.84), Color(0.74, 0.64, 0.56)]
	var pon := func(x: float, y: float, z: float, g: float, f: int) -> void:
		r.append([Vector3(x, y, z), g, f, ropa[(r.size() * 5 + f) % ropa.size()]])
	match k:
		"vagon_1830":
			for j in 3:
				for l in [1.0, -1.0]:
					pon.call(l * 0.44, 1.34, -2.05 - j * 1.65, l * 0.5, (j + (0 if l > 0.0 else 1)) % 2)
					pon.call(l * 0.44, 1.34, -2.72 - j * 1.65, l * (PI - 0.5), (j + (1 if l > 0.0 else 0)) % 2)
			pon.call(0.0, 2.84, -5.95, PI, 0)
		"vagon_1880":
			for j in 7:
				for l in [1.0, -1.0]:
					if (j * 3 + (1 if l > 0.0 else 0)) % 7 != 5:
						pon.call(l * 0.72, 1.55, -2.85 - j * 1.05, l * (0.35 + 0.5 * float((j * 7) % 3)), (j + (0 if l > 0.0 else 1)) % 2)
		"vagon_1930":
			for j in 6:
				for l in [1.0, -1.0]:
					pon.call(l * 0.76, 1.6, -2.55 - j * 1.52 + (0.42 if j % 2 == 0 else -0.42), (0.0 if j % 2 == 1 else PI) + l * (0.3 if j % 2 == 1 else -0.3), (j / 2 + (0 if l > 0.0 else 1)) % 2)
		"vagon_1960":
			for j in 7:
				for l in [1.0, -1.0]:
					if j < 2 or j > 4 or l * (j % 2 - 0.5) > 0.0:
						pon.call(l * 0.76, 1.52, -2.7 - j * 1.24, l * 0.5, 2 + (j + (0 if l > 0.0 else 1)) % 2)
			for j in 3:
				for l in [1.0, -1.0]:
					pon.call(l * 0.42, 2.98, -5.35 - j * 0.95, l * 0.3, 2 + (j + (1 if l > 0.0 else 0)) % 2)
		"vagon_bala":
			for j in 8:
				for l in [1.0, -1.0]:
					if (j * 5 + (2 if l > 0.0 else 0)) % 8 != 6:
						pon.call(l * 0.78, 1.36, -2.3 - j * 1.04, l * (0.2 + 0.4 * float(j % 3)), 2 + (j / 2 + (0 if l > 0.0 else 1)) % 2)
	return r


static func postura(a: Array, zt := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, float(a[1])), (a[0] as Vector3) + Vector3(0, 0, zt))


# ------------------------------------------------------------------ piezas comunes

## Un eje entero con sus dos ruedas de radio 1 y pestaña (el eje a lo largo de x)
static func eje_radios(s: RefCounted) -> void:
	_eje(s, true)


static func eje_disco(s: RefCounted) -> void:
	_eje(s, false)


static func _eje(s: RefCounted, radios: bool, r := 1.0, c := Vector3.ZERO, k := 2.1) -> void:
	# k = metros de verdad que caben en un radio (la rueda se escala después)
	var g := VIA * (k if r == 1.0 else 1.0)
	var u := r * 0.2
	var col := Color(0.88, 0.62, 0.16) if radios else Color(0.42, 0.43, 0.45)
	M.t(s, c + Vector3(-g, 0, 0), c + Vector3(g, 0, 0), r * 0.13, r * 0.13, HIE, 8, M.METAL)
	for l in [-1.0, 1.0]:
		var x := c + Vector3(l * g, 0, 0)
		var e := Vector3(l, 0, 0)
		if radios:
			# llanta (aro) y diez palos
			var n := 20
			for i in n:
				var a := TAU * i / n
				var b := TAU * (i + 1) / n
				var p := Vector3(0, cos(a), sin(a))
				var q := Vector3(0, cos(b), sin(b))
				s.cuad(x + p * r - e * u * 0.5, x + q * r - e * u * 0.5, x + q * r + e * u * 0.5, x + p * r + e * u * 0.5, Color(0.62, 0.62, 0.64), M.METAL, p + q)
				s.cuad(x + p * r * 0.84 - e * u * 0.5, x + q * r * 0.84 - e * u * 0.5, x + q * r * 0.84 + e * u * 0.5, x + p * r * 0.84 + e * u * 0.5, col * 0.7, M.PLASTICO, -p - q)
				for f in [-1.0, 1.0]:
					var h = e * u * 0.5 * f
					var ex := 1.09 if f < 0.0 else 1.0          # la pestaña, por dentro
					s.cuad(x + p * r * ex + h, x + q * r * ex + h, x + q * r * 0.84 + h, x + p * r * 0.84 + h, Color(0.5, 0.5, 0.52) if f < 0.0 else col, M.METAL if f < 0.0 else M.ESMALTE, h)
			for i in 10:
				var a := TAU * i / 10.0
				var p := Vector3(0, cos(a), sin(a))
				M.t(s, x + p * r * 0.16, x + p * r * 0.86, r * 0.055, r * 0.04, col, 5, M.ESMALTE)
			M.t(s, x - e * u * 0.8, x + e * u * 1.1, r * 0.2, r * 0.17, col, 10, M.ESMALTE, M.ESMALTE)
			M.t(s, x + e * u * 1.1, x + e * u * 1.3, r * 0.1, r * 0.08, LATON, 8, M.CROMO_C, M.CROMO_C)
		else:
			M.t(s, x - e * u * 0.75, x - e * u * 0.4, r * 1.09, r * 1.09, Color(0.5, 0.5, 0.52), 20, M.METAL, M.METAL)
			M.t(s, x - e * u * 0.4, x + e * u * 0.5, r, r * 0.985, Color(0.72, 0.72, 0.74), 20, M.METAL, M.METAL)
			M.t(s, x + e * u * 0.5, x + e * u * 0.56, r * 0.84, r * 0.8, Color(0.3, 0.31, 0.33), 20, M.PLASTICO, M.PLASTICO)
			M.t(s, x + e * u * 0.56, x + e * u * 0.9, r * 0.3, r * 0.24, HIE, 10, M.METAL, M.METAL)
			for i in 6:
				var a := TAU * i / 6.0
				var p := Vector3(0, cos(a), sin(a)) * r * 0.55
				M.t(s, x + p + e * u * 0.5, x + p + e * u * 0.68, r * 0.09, r * 0.09, Color(0.55, 0.55, 0.57), 6, M.METAL, M.METAL)


## Bogie de dos ejes: largueros, muelles, cajas de grasa. y = alto de la bancada
static func _bogie(s: RefCounted, z: float, sep: float, r: float, y: float, viejo: bool) -> void:
	var col := HIE if viejo else Color(0.3, 0.31, 0.34)
	for l in [-1.0, 1.0]:
		var x: float = l * (VIA + 0.2)
		M.b(s, Vector3(x, r + 0.14, z), Vector3(0.1, 0.13, sep + 0.75), col)
		M.b(s, Vector3(x, r - 0.12, z), Vector3(0.07, 0.07, sep * 0.62), col)
		for f in [-1.0, 1.0]:
			M.b(s, Vector3(x + l * 0.05, r, z + f * sep * 0.5), Vector3(0.14, 0.24, 0.26), Color(0.34, 0.34, 0.36))
			M.t(s, Vector3(x + l * 0.12, r, z + f * sep * 0.5), Vector3(x + l * 0.15, r, z + f * sep * 0.5), 0.085, 0.07, LATON if viejo else Color(0.95, 0.75, 0.1), 8, M.CROMO_C, M.CROMO_C)
			for k in 3:
				M.t(s, Vector3(x, r + 0.22 + k * 0.045, z + f * 0.16), Vector3(x, r + 0.245 + k * 0.045, z + f * 0.16), 0.075, 0.075, Color(0.6, 0.12, 0.08) if viejo else Color(0.75, 0.76, 0.78), 8, M.METAL)
	M.b(s, Vector3(0, r + 0.2, z), Vector3(VIA * 2.0 + 0.5, 0.16, 0.34), col)
	M.t(s, Vector3(0, r + 0.2, z), Vector3(0, y, z), 0.24, 0.24, HIE, 10, M.METAL)


## Gancho, topes y mangueras de la punta z (f = +1 delante, −1 detrás)
static func _topes(s: RefCounted, z: float, y: float, f: float, hierro := HIE) -> void:
	for x in [-0.62, 0.62]:
		M.t(s, Vector3(x, y, z), Vector3(x, y, z + f * 0.26), 0.055, 0.05, hierro, 8, M.METAL)
		M.t(s, Vector3(x, y, z + f * 0.26), Vector3(x, y, z + f * 0.31), 0.15, 0.13, Color(0.55, 0.55, 0.57), 14, M.METAL, M.METAL)
	M.t(s, Vector3(0.2, y - 0.02, z), Vector3(0.24, y - 0.24, z + f * 0.2), 0.026, 0.026, NEGRO, 5)


static func _enganche(s: RefCounted, zt: float, base: float, z: float, y: float) -> void:
	for x in [-0.34, 0.34]:
		M.t(s, Vector3(0, base * 0.9, zt + 0.1), Vector3(x, y, z), 0.06, 0.065, HIE, 8, M.METAL)
	M.t(s, Vector3(0, base * 0.9 - 0.06, zt + 0.1), Vector3(0, base * 0.9 + 0.1, zt + 0.1), 0.09, 0.09, Color(0.55, 0.55, 0.57), 8, M.METAL, M.METAL)


## Extruye un perfil [(x, y)…] de z0 a z1 en `n` trozos (cada trozo repite la casilla)
static func _tira(s: RefCounted, per: PackedVector2Array, z0: float, z1: float, col: Color, k: Rect2, fuera: Vector3, n := 1) -> void:
	for j in n:
		var a := lerpf(z0, z1, float(j) / n)
		var b := lerpf(z0, z1, float(j + 1) / n)
		var pp := PackedVector3Array()
		var tt := PackedVector2Array()
		for f in 2:
			for i in per.size():
				pp.push_back(Vector3(per[i].x, per[i].y, a if f == 0 else b))
				tt.push_back(M.uv(k, float(f), float(i) / (per.size() - 1)))
		s.piel(pp, tt, per.size(), 2, col, fuera)


## Tapa plana de un perfil cerrado por abajo a la altura y0
static func _tapa(s: RefCounted, per: PackedVector2Array, z: float, y0: float, col: Color, k: Rect2, f: float) -> void:
	for i in per.size() - 1:
		s.cuad(Vector3(per[i].x, y0, z), Vector3(per[i + 1].x, y0, z), Vector3(per[i + 1].x, per[i + 1].y, z), Vector3(per[i].x, per[i].y, z), col, k, Vector3(0, 0, f))


static func _arco(hw: float, y: float, alto: float, n := 10, e := 2.0) -> PackedVector2Array:
	var r := PackedVector2Array()
	for i in n + 1:
		var u := float(i) / n * 2.0 - 1.0
		r.push_back(Vector2(u * hw, y + alto * pow(1.0 - pow(absf(u), e), 1.0 / e if e > 2.0 else 1.0)))
	return r


## Costado con ventanillas de verdad (huecos): zócalo, friso y pilares. v = [z del centro…], av = ancho del hueco
static func _costado(s: RefCounted, l: float, hw: float, z0: float, z1: float, y0: float, ya: float, yb: float, y1: float, v: Array, av: float, cz: Color, cf: Color, kz: Rect2, kf: Rect2, g := 0.05) -> void:
	var x := l * (hw - g * 0.5)
	var lar := absf(z1 - z0)
	var zm := (z0 + z1) * 0.5
	var n := maxi(1, int(round(lar / 1.6)))
	for j in n:
		var zz := lerpf(z0, z1, (j + 0.5) / n)
		M.b(s, Vector3(x, (y0 + ya) * 0.5, zz), Vector3(g, ya - y0, lar / n), cz, 0, 0, 0, false, kz)
	M.b(s, Vector3(x, (yb + y1) * 0.5, zm), Vector3(g, y1 - yb, lar), cf, 0, 0, 0, false, kf)
	var orden := v.duplicate()
	orden.sort()
	orden.reverse()
	var ini := maxf(z0, z1)
	for q: float in orden:
		var fin := q + av * 0.5
		if ini - fin > 0.01:
			M.b(s, Vector3(x, (ya + yb) * 0.5, (ini + fin) * 0.5), Vector3(g, yb - ya, ini - fin), cf, 0, 0, 0, false, kf)
		ini = q - av * 0.5
	var ult := minf(z0, z1)
	if ini - ult > 0.01:
		M.b(s, Vector3(x, (ya + yb) * 0.5, (ini + ult) * 0.5), Vector3(g, yb - ya, ini - ult), cf, 0, 0, 0, false, kf)


## Marco de ventanilla
static func _marco(s: RefCounted, l: float, hw: float, z: float, ya: float, yb: float, av: float, col: Color, r := 0.018, k := M.ESMALTE) -> void:
	var x := l * (hw + 0.004)
	var p := [Vector3(x, ya, z - av * 0.5), Vector3(x, ya, z + av * 0.5), Vector3(x, yb, z + av * 0.5), Vector3(x, yb, z - av * 0.5)]
	for i in 4:
		var a: Vector3 = p[i]
		var b: Vector3 = p[(i + 1) % 4]
		var d := (b - a) * 0.5
		var lat := Vector3(0, r, 0) if absf(d.y) < 0.01 else Vector3(0, 0, r)
		M.co(s, (a + b) * 0.5, Vector3(r * 0.9, 0, 0), lat, d + d.normalized() * r, col, k)


static func _linea(s: RefCounted, l: float, hw: float, y: float, z0: float, z1: float, col: Color, g := 0.012, k := M.CROMO_C) -> void:
	M.co(s, Vector3(l * (hw + 0.004), y, (z0 + z1) * 0.5), Vector3(0.008, 0, 0), Vector3(0, g, 0), Vector3(0, 0, absf(z1 - z0) * 0.5), col, k)


static func _numero(s: RefCounted, t: String, l: float, hw: float, y: float, z: float, alto: float, col: Color) -> void:
	load("res://scripts/Piezas.gd").letrero(s, t, Vector3(l * (hw + 0.012), y, z), Vector3(0, 0, -l), alto, Vector3(l, 0, 0), col)


static func _asientos(s: RefCounted, k: String, zt: float, col: Color, alto := 0.55, ancho := 0.62) -> void:
	for a: Array in asientos(k):
		var p: Vector3 = a[0]
		if p.y > 2.6:
			continue
		var g := float(a[1])
		var at := -1.0 if cos(g) > 0.0 else 1.0
		M.b(s, Vector3(p.x, p.y - 0.12, zt + p.z), Vector3(ancho, 0.14, 0.5), col, 0, 0, 0, false, M.CUERO)
		M.b(s, Vector3(p.x, p.y + alto * 0.4, zt + p.z + at * 0.24), Vector3(ancho, alto, 0.1), col, 0, 0, 0, false, M.CUERO)


static func malla(s: RefCounted, id: String, zt: float, base: float, vivo := false) -> void:
	match id:
		"vagon_1830":
			_diligencia(s, zt, base)
		"vagon_1880":
			_oeste(s, zt, base)
		"vagon_1930":
			_lujo(s, zt, base)
		"vagon_1960":
			_plata(s, zt, base)
		"vagon_bala":
			_bala(s, zt, base)
		"vagon_india":
			if not vivo:
				Fig.mete(s, "r_vagon_india", Transform3D(Basis(), Vector3(0, 0, zt)), M.CARTON)
			return
	if vivo:
		return
	for e: Array in EJES[id]:
		_eje(s, de_radios(id), e[1], Vector3(0, e[1], zt + float(e[0])), 1.0)
	for a: Array in asientos(id):
		Fig.mete(s, "pas_%d" % int(a[2]), postura(a, zt), M.CARTON)


# ------------------------------------------------------------------ 1830: tres cajas de diligencia sobre un bastidor

static func _diligencia(s: RefCounted, zt: float, base: float) -> void:
	var z0 := zt - 1.2
	var z1 := zt - 6.35
	var hw := 0.86
	var AM := Color(0.96, 0.68, 0.13)
	_enganche(s, zt, base, z0, 0.9)
	# bastidor de roble con sus herrajes y las ballestas
	for x in [-0.62, 0.62]:
		M.b(s, Vector3(x, 0.98, (z0 + z1) * 0.5), Vector3(0.13, 0.2, z0 - z1), Color(0.45, 0.27, 0.15), 0, 0, 0, false, M.MADERA)
	for z in [z0, z1, zt - 2.9, zt - 4.55]:
		M.b(s, Vector3(0, 0.98, z), Vector3(1.5, 0.2, 0.13), Color(0.45, 0.27, 0.15), 0, 0, 0, false, M.MADERA)
	_topes(s, z0 + 0.06, 0.96, 1.0)
	_topes(s, z1 - 0.06, 0.96, -1.0)
	for e: Array in EJES["vagon_1830"]:
		var ze := zt + float(e[0])
		for l in [-1.0, 1.0]:
			M.b(s, Vector3(l * 0.93, 0.62, ze), Vector3(0.1, 0.34, 0.16), HIE)
			for k in 3:
				# ballesta: tres hojas en arco
				var ha := 0.52 - k * 0.12
				var ant := Vector3.ZERO
				for q in 5:
					var u := q / 4.0 * 2.0 - 1.0
					var p := Vector3(l * 0.93, 0.80 + 0.10 * u * u - k * 0.026, ze + u * ha)
					if q > 0:
						M.co(s, (ant + p) * 0.5, Vector3(0.045, 0, 0), Vector3(0, 0.012, 0), (p - ant) * 0.5, Color(0.3, 0.3, 0.33), M.METAL)
					ant = p
	# estribos
	for l in [-1.0, 1.0]:
		for j in 3:
			M.b(s, Vector3(l * 1.0, 0.72, zt - 2.38 - j * 1.65), Vector3(0.2, 0.035, 0.42), HIE)
			M.t(s, Vector3(l * 0.98, 0.72, zt - 2.38 - j * 1.65), Vector3(l * 0.7, 0.92, zt - 2.38 - j * 1.65), 0.018, 0.018, HIE, 5)
	for j in 3:
		var zc := zt - 2.38 - j * 1.65
		var la := 0.80
		# suelo y tabiques
		M.b(s, Vector3(0, 1.16, zc), Vector3(hw * 1.7, 0.08, la * 1.7), Color(0.3, 0.18, 0.1), 0, 0, 0, false, M.MADERA)
		for f in [-1.0, 1.0]:
			M.co(s, Vector3(0, 1.72, zc + f * (la - 0.02)), Vector3(hw - 0.02, 0, 0), Vector3(0, 0.56, 0), Vector3(0, 0, 0.022), AM, M.ESMALTE)
			M.co(s, Vector3(0, 1.62, zc + f * (la - 0.075)), Vector3(hw - 0.05, 0, 0), Vector3(0, 0.44, 0), Vector3(0, 0, 0.034), Color(0.62, 0.14, 0.12), M.CUERO)
			M.b(s, Vector3(0, 1.24, zc + f * (la - 0.28)), Vector3(hw * 1.8, 0.12, 0.44), Color(0.62, 0.14, 0.12), 0, 0, 0, false, M.CUERO)
		for l in [-1.0, 1.0]:
			# panza de carruaje: el bajo hace barca
			var n := 10
			var yb := func(u: float) -> float: return 1.0 + 0.24 * u * u * u * u + 0.06 * u * u
			for i in n:
				var u0 := float(i) / n * 2.0 - 1.0
				var u1 := float(i + 1) / n * 2.0 - 1.0
				var a := Vector3(l * hw, yb.call(u0), zc + u0 * la)
				var b := Vector3(l * hw, yb.call(u1), zc + u1 * la)
				s.cuad(a, b, Vector3(l * hw, 1.30, b.z), Vector3(l * hw, 1.30, a.z), NEGRO, M.ESMALTE, Vector3(l, 0, 0))
				s.cuad(Vector3(l * hw, 1.30, a.z), Vector3(l * hw, 1.30, b.z), Vector3(l * hw, 1.72, b.z), Vector3(l * hw, 1.72, a.z), AM, M.ESMALTE, Vector3(l, 0, 0))
				s.cuad(Vector3(l * (hw - 0.03), 1.2, a.z), Vector3(l * (hw - 0.03), 1.2, b.z), Vector3(l * (hw - 0.03), 1.72, b.z), Vector3(l * (hw - 0.03), 1.72, a.z), Color(0.5, 0.16, 0.12), M.CUERO, Vector3(-l, 0, 0))
				M.co(s, (a + b) * 0.5, Vector3(0.02, 0, 0), Vector3(0, 0.02, 0), (b - a) * 0.5, ORO, M.CROMO_C)
			_linea(s, l, hw, 1.30, zc - la, zc + la, ORO, 0.013)
			_linea(s, l, hw, 1.72, zc - la, zc + la, NEGRO, 0.026, M.ESMALTE)
			_linea(s, l, hw, 2.24, zc - la, zc + la, AM, 0.05, M.ESMALTE)
			_linea(s, l, hw, 2.185, zc - la, zc + la, NEGRO, 0.012, M.ESMALTE)
			# pilares y la puerta del medio con su tirador
			for z in [-la + 0.03, -0.27, 0.27, la - 0.03]:
				M.b(s, Vector3(l * (hw - 0.012), 1.97, zc + z), Vector3(0.045, 0.54, 0.06), AM, 0, 0, 0, false, M.ESMALTE)
			for z in [-0.27, 0.27]:
				M.co(s, Vector3(l * (hw + 0.003), 1.40, zc + z), Vector3(0.006, 0, 0), Vector3(0, 0.32, 0), Vector3(0, 0, 0.009), NEGRO, M.PLASTICO)
			M.t(s, Vector3(l * (hw + 0.03), 1.62, zc + 0.14), Vector3(l * (hw + 0.03), 1.62, zc + 0.23), 0.016, 0.016, LATON, 6, M.CROMO_C)
			# escudo dorado en la puerta
			M.t(s, Vector3(l * hw, 1.50, zc), Vector3(l * (hw + 0.012), 1.50, zc), 0.115, 0.11, ORO, 16, M.CROMO_C, M.CROMO_C)
			M.t(s, Vector3(l * (hw + 0.012), 1.50, zc), Vector3(l * (hw + 0.018), 1.50, zc), 0.085, 0.085, Color(0.7, 0.08, 0.08), 16, M.ESMALTE, M.ESMALTE)
			# cortinillas recogidas
			for z in [-0.68, 0.68]:
				M.co(s, Vector3(l * (hw - 0.05), 2.04, zc + z), Vector3(0.012, 0, 0), Vector3(0, 0.17, 0), Vector3(0, 0, 0.055), Color(0.7, 0.12, 0.14), M.CORTINA)
		# techo combado
		var ar := _arco(hw + 0.07, 2.28, 0.17, 8)
		_tira(s, ar, zc - la - 0.03, zc + la + 0.03, Color(0.2, 0.15, 0.12), M.CUERO, Vector3.UP)
		_tira(s, _arco(hw + 0.05, 2.255, 0.17, 6), zc - la, zc + la, Color(0.85, 0.72, 0.5), M.LISA, Vector3.DOWN)
		for f in [-1.0, 1.0]:
			_tapa(s, ar, zc + f * (la + 0.03), 2.22, AM, M.ESMALTE, f)
	# baranda de latón con los baúles
	for l in [-1.0, 1.0]:
		M.t(s, Vector3(l * 0.68, 2.62, zt - 1.7), Vector3(l * 0.68, 2.62, zt - 5.1), 0.016, 0.016, LATON, 6, M.CROMO_C)
		for k in 6:
			M.t(s, Vector3(l * 0.68, 2.34, zt - 1.7 - k * 0.68), Vector3(l * 0.68, 2.62, zt - 1.7 - k * 0.68), 0.012, 0.012, LATON, 5, M.CROMO_C)
	for q in [[0.22, -2.0, 0.62, 0.34, 0.42, Color(0.5, 0.28, 0.14)], [-0.32, -2.15, 0.44, 0.26, 0.6, Color(0.32, 0.18, 0.12)], [0.05, -2.75, 0.8, 0.3, 0.44, Color(0.62, 0.4, 0.2)], [-0.2, -3.45, 0.62, 0.4, 0.48, Color(0.28, 0.16, 0.12)],
		[0.38, -3.5, 0.36, 0.26, 0.54, Color(0.55, 0.12, 0.1)], [0.0, -4.2, 0.9, 0.3, 0.46, Color(0.5, 0.28, 0.14)], [0.1, -4.22, 0.5, 0.22, 0.34, Color(0.75, 0.55, 0.32)]]:
		var y := 2.43 + float(q[3]) * 0.5 + (0.29 if float(q[4]) < 0.35 else 0.0)
		M.redonda(s, Vector3(q[0], y, zt + float(q[1])), Vector3(q[2], q[3], q[4]), 0.05, q[5], [M.CUERO, M.CUERO, M.CUERO, M.CUERO])
		for z in [-0.28, 0.28]:
			M.b(s, Vector3(q[0], y, zt + float(q[1]) + z * float(q[4])), Vector3(float(q[2]) + 0.014, float(q[3]) + 0.014, 0.035), LATON, 0, 0, 0, false, M.METAL)
	# pescante de atrás con el guarda, y farol
	M.b(s, Vector3(0, 2.76, zt - 5.95), Vector3(0.9, 0.09, 0.4), Color(0.62, 0.14, 0.12), 0, 0, 0, false, M.CUERO)
	for x in [-0.4, 0.4]:
		M.t(s, Vector3(x, 2.35, zt - 5.95), Vector3(x, 2.74, zt - 5.95), 0.025, 0.025, HIE, 6)
		# piernas del guarda, con sus botas, y el reposapiés
		var sg := signf(x)
		M.co(s, Vector3(sg * 0.1, 2.86, zt - 6.12), Vector3(0.075, 0, 0), Vector3(0, 0.07, 0), Vector3(0, 0, 0.21), Color(0.3, 0.28, 0.3), M.LONA)
		M.co(s, Vector3(sg * 0.1, 2.66, zt - 6.36), Vector3(0.062, 0, 0), Vector3(0, 0.2, 0.02), Vector3(0, 0, 0.065), Color(0.3, 0.28, 0.3), M.LONA)
		M.co(s, Vector3(sg * 0.1, 2.47, zt - 6.42), Vector3(0.06, 0, 0), Vector3(0, 0.05, 0), Vector3(0, 0, 0.12), NEGRO, M.CUERO)
	M.b(s, Vector3(0, 2.40, zt - 6.42), Vector3(0.7, 0.04, 0.3), Color(0.45, 0.27, 0.15), 0, 0, 0, false, M.MADERA)
	for l in [-1.0, 1.0]:
		_farol(s, Vector3(l * 0.98, 2.05, zt - 6.24), M.C_ROJO)
	_numero(s, "1", 1.0, hw, 1.51, zt - 2.38, 0.1, ORO)


static func _farol(s: RefCounted, p: Vector3, luz: Color) -> void:
	M.b(s, p, Vector3(0.13, 0.19, 0.13), LATON, 0, 0, 0, false, M.CROMO_C)
	M.b(s, p, Vector3(0.137, 0.12, 0.09), Color(1.0, 0.8, 0.35, 0.75))
	M.b(s, p - Vector3(0, 0, 0.004), Vector3(0.09, 0.12, 0.137), Color(luz.r, luz.g, luz.b, 0.75))
	M.t(s, p + Vector3(0, 0.095, 0), p + Vector3(0, 0.17, 0), 0.085, 0.03, LATON, 8, M.CROMO_C)


# ------------------------------------------------------------------ 1880: madera, claraboya y balconcillos

static func _oeste(s: RefCounted, zt: float, base: float) -> void:
	var z0 := zt - 1.3
	var z1 := zt - 10.8
	var c0 := z0 - 1.0
	var c1 := z1 + 1.0
	var hw := 1.18
	var ROJO := Color(0.56, 0.13, 0.1)
	var VER := Color(0.08, 0.26, 0.2)
	_enganche(s, zt, base, z0, 0.95)
	_bogie(s, zt - 3.15, 1.2, 0.43, 1.05, true)
	_bogie(s, zt - 8.95, 1.2, 0.43, 1.05, true)
	M.b(s, Vector3(0, 1.1, (z0 + z1) * 0.5), Vector3(hw * 2.0, 0.16, z0 - z1), Color(0.34, 0.2, 0.12), 0, 0, 0, false, M.MADERA)
	for x in [-0.5, 0.5]:
		# tirantes por debajo
		M.t(s, Vector3(x, 1.0, zt - 4.3), Vector3(x, 0.62, zt - 5.4), 0.02, 0.02, HIE, 5)
		M.t(s, Vector3(x, 0.62, zt - 5.4), Vector3(x, 0.62, zt - 6.7), 0.02, 0.02, HIE, 5)
		M.t(s, Vector3(x, 0.62, zt - 6.7), Vector3(x, 1.0, zt - 7.8), 0.02, 0.02, HIE, 5)
	var ven: Array = []
	for j in 7:
		ven.append(zt - 2.85 - j * 1.05)
	for l in [-1.0, 1.0]:
		_costado(s, l, hw, c0, c1, 1.18, 1.84, 2.52, 2.86, ven, 0.66, ROJO, ROJO, M.ACANALADO, M.MADERA)
		for z: float in ven:
			_marco(s, l, hw, z, 1.84, 2.52, 0.66, CREMA, 0.026)
			# medio punto pintado encima, con su cristalera ámbar
			M.co(s, Vector3(l * (hw + 0.004), 2.60, z), Vector3(0.007, 0, 0), Vector3(0, 0.05, 0), Vector3(0, 0, 0.26), Color(1.0, 0.72, 0.3, 0.75), M.LISA)
			M.co(s, Vector3(l * (hw - 0.03), 2.41, z), Vector3(0.008, 0, 0), Vector3(0, 0.1, 0), Vector3(0, 0, 0.31), Color(0.93, 0.86, 0.66), M.CORTINA)
		_linea(s, l, hw, 1.78, c0, c1, ORO, 0.011)
		_linea(s, l, hw, 1.26, c0, c1, ORO, 0.011)
		_linea(s, l, hw, 2.755, c0, c1, VER, 0.085, M.ESMALTE)
		_linea(s, l, hw + 0.006, 2.665, c0, c1, ORO, 0.01)
		_linea(s, l, hw + 0.006, 2.845, c0, c1, ORO, 0.01)
		_numero(s, "1880", l, hw + 0.01, 2.755, zt - 6.0, 0.11, ORO)
		_numero(s, "33", l, hw, 1.5, zt - 6.0, 0.24, ORO)
	# testeros con su puerta
	for q in [[c0, 1.0], [c1, -1.0]]:
		var z: float = q[0]
		var f: float = q[1]
		for x in [-0.8, 0.8]:
			M.b(s, Vector3(x, 2.02, z - f * 0.03), Vector3(0.76, 1.68, 0.06), ROJO, 0, 0, 0, false, M.ACANALADO)
			M.b(s, Vector3(x, 2.2, z + f * 0.003), Vector3(0.36, 0.52, 0.02), Color(1.0, 0.8, 0.45, 0.75))
		M.b(s, Vector3(0, 1.98, z - f * 0.05), Vector3(0.84, 1.6, 0.04), VER, 0, 0, 0, false, M.MADERA)
		M.b(s, Vector3(0, 2.3, z - f * 0.024), Vector3(0.5, 0.6, 0.02), Color(1.0, 0.8, 0.45, 0.75))
		M.t(s, Vector3(0.3, 1.9, z), Vector3(0.3, 1.9, z + f * 0.05), 0.03, 0.035, LATON, 8, M.CROMO_C, M.CROMO_C)
	# balconcillos: barandas, manivela del freno y escalerillas
	for q in [[z0, 1.0], [z1, -1.0]]:
		var z: float = q[0]
		var f: float = q[1]
		for x in [-1.1, -0.42, 0.42, 1.1]:
			M.t(s, Vector3(x, 1.18, z - f * 0.06), Vector3(x, 2.05, z - f * 0.06), 0.022, 0.022, LATON if absf(x) > 1.0 else HIE, 6, M.CROMO_C if absf(x) > 1.0 else M.METAL)
		for l in [-1.0, 1.0]:
			for y in [1.45, 1.75, 2.03]:
				M.t(s, Vector3(l * 0.42, y, z - f * 0.06), Vector3(l * 1.1, y, z - f * 0.06), 0.016, 0.016, HIE, 5)
			for k in 3:
				M.t(s, Vector3(l * (0.56 + k * 0.18), 1.45, z - f * 0.06), Vector3(l * (0.56 + k * 0.18), 2.03, z - f * 0.06), 0.01, 0.01, HIE, 4)
			for y in [[0.98, 0.0], [0.72, 0.07]]:
				M.b(s, Vector3(l * (hw - 0.02 + float(y[1])), y[0], z - f * 0.5), Vector3(0.26, 0.04, 0.6), Color(0.3, 0.18, 0.1), 0, 0, 0, false, M.MADERA)
			for g in [-0.3, 0.3]:
				M.b(s, Vector3(l * (hw - 0.02), 0.88, z - f * 0.5 + g), Vector3(0.24, 0.4, 0.025), HIE)
			M.t(s, Vector3(l * 1.1, 1.18, z - f * 0.06), Vector3(l * 1.1, 2.9, z - f * 0.06), 0.02, 0.02, LATON, 6, M.CROMO_C)
		M.t(s, Vector3(0.78, 1.18, z - f * 0.16), Vector3(0.78, 2.25, z - f * 0.16), 0.018, 0.018, HIE, 5)
		for k in 8:
			var a := TAU * k / 8.0
			var b := TAU * (k + 1) / 8.0
			M.t(s, Vector3(0.78 + cos(a) * 0.17, 2.25, z - f * 0.16 + sin(a) * 0.17), Vector3(0.78 + cos(b) * 0.17, 2.25, z - f * 0.16 + sin(b) * 0.17), 0.016, 0.016, LATON, 5, M.CROMO_C)
			if k % 2 == 0:
				M.t(s, Vector3(0.78, 2.25, z - f * 0.16), Vector3(0.78 + cos(a) * 0.17, 2.25, z - f * 0.16 + sin(a) * 0.17), 0.01, 0.01, LATON, 4, M.CROMO_C)
		_topes(s, z, 1.06, f)
	for l in [-1.0, 1.0]:
		_farol(s, Vector3(l * 1.02, 2.55, z1 + 0.86), M.C_ROJO)
	# techo: dos faldones y el cuerpo de en medio con sus ventanitas encendidas
	var g0 := z0 + 0.12
	var g1 := z1 - 0.12
	var GR := Color(0.36, 0.34, 0.33)
	for l in [-1.0, 1.0]:
		var fa := PackedVector2Array([Vector2(l * (hw + 0.1), 2.83), Vector2(l * (hw + 0.02), 2.94), Vector2(l * 0.95, 3.02), Vector2(l * 0.62, 3.09)])
		_tira(s, fa, g0, g1, GR, M.LONA, Vector3(l * 0.3, 1, 0), 5)
		for z in [[g0, 1.0], [g1, -1.0]]:
			_tapa(s, fa, z[0], 2.83, ROJO, M.MADERA, z[1])
		s.cuad(Vector3(l * (hw + 0.1), 2.83, g0), Vector3(l * (hw + 0.1), 2.83, g1), Vector3(l * hw, 2.85, g1), Vector3(l * hw, 2.85, g0), CREMA, M.MADERA, Vector3(0, -1, 0))
		M.b(s, Vector3(l * 0.61, 3.18, (g0 + g1) * 0.5), Vector3(0.05, 0.22, g0 - g1 - 0.5), ROJO, 0, 0, 0, false, M.MADERA)
		for k in 14:
			M.b(s, Vector3(l * 0.638, 3.18, lerpf(g0 - 0.6, g1 + 0.6, k / 13.0)), Vector3(0.012, 0.12, 0.42), CALIDA)
	var ce := _arco(0.72, 3.29, 0.12, 6)
	_tira(s, ce, g0 - 0.2, g1 + 0.2, GR, M.LONA, Vector3.UP, 5)
	for z in [[g0 - 0.2, 1.0], [g1 + 0.2, -1.0]]:
		_tapa(s, ce, z[0], 3.05, ROJO, M.MADERA, z[1])
	_tira(s, PackedVector2Array([Vector2(-hw, 2.85), Vector2(hw, 2.85)]), c0, c1, Color(0.9, 0.78, 0.55), M.MADERA, Vector3.DOWN)
	# chimenea de la estufa y respiraderos
	M.t(s, Vector3(0.5, 3.1, c1 + 0.8), Vector3(0.5, 3.75, c1 + 0.8), 0.07, 0.07, HIE, 8, M.METAL)
	M.t(s, Vector3(0.5, 3.75, c1 + 0.8), Vector3(0.5, 3.88, c1 + 0.8), 0.14, 0.03, HIE, 8, M.METAL)
	for k in 3:
		M.t(s, Vector3(0, 3.39, zt - 3.4 - k * 2.4), Vector3(0, 3.52, zt - 3.4 - k * 2.4), 0.11, 0.09, LATON, 10, M.METAL, M.METAL)
	_asientos(s, "vagon_1880", zt, Color(0.2, 0.36, 0.24))


# ------------------------------------------------------------------ 1930: azul noche y crema, lamparitas en cada mesa

static func _lujo(s: RefCounted, zt: float, base: float) -> void:
	var z0 := zt - 1.15
	var z1 := zt - 11.75
	var hw := 1.24
	var AZ := Color(0.07, 0.12, 0.34)
	_enganche(s, zt, base, z0, 0.95)
	_bogie(s, zt - 3.2, 1.4, 0.46, 1.05, false)
	_bogie(s, zt - 9.7, 1.4, 0.46, 1.05, false)
	M.b(s, Vector3(0, 1.08, (z0 + z1) * 0.5), Vector3(hw * 1.9, 0.2, z0 - z1), NEGRO)
	for l in [-1.0, 1.0]:
		M.b(s, Vector3(l * 0.95, 0.8, zt - 6.45), Vector3(0.5, 0.42, 3.4), Color(0.14, 0.15, 0.18))
	M.b(s, Vector3(0, 1.2, (z0 + z1) * 0.5), Vector3(hw * 1.94, 0.05, z0 - z1 - 0.1), Color(0.5, 0.1, 0.12), 0, 0, 0, false, M.CORTINA)
	var ven: Array = []
	for j in 6:
		ven.append(zt - 2.55 - j * 1.52)
	for l in [-1.0, 1.0]:
		_costado(s, l, hw, z0, z1, 1.05, 1.86, 2.62, 2.95, ven, 1.06, AZ, CREMA, M.ESMALTE, M.ESMALTE)
		for z: float in ven:
			_marco(s, l, hw, z, 1.86, 2.62, 1.06, LATON, 0.02, M.CROMO_C)
			for f in [-1.0, 1.0]:
				M.co(s, Vector3(l * (hw - 0.06), 2.26, z + f * 0.46), Vector3(0.014, 0, 0), Vector3(0, 0.36, 0), Vector3(0, 0, 0.075), Color(0.72, 0.1, 0.14), M.CORTINA)
			M.co(s, Vector3(l * (hw - 0.06), 2.56, z), Vector3(0.014, 0, 0), Vector3(0, 0.06, 0), Vector3(0, 0, 0.53), Color(0.72, 0.1, 0.14), M.CORTINA)
			# mesa con mantel y lámpara encendida
			M.b(s, Vector3(l * (hw - 0.4), 1.83, z), Vector3(0.62, 0.04, 0.44), Color(0.98, 0.97, 0.94), 0, 0, 0, false, M.LISA)
			M.t(s, Vector3(l * (hw - 0.17), 1.85, z), Vector3(l * (hw - 0.17), 2.02, z), 0.016, 0.012, LATON, 6, M.CROMO_C)
			M.t(s, Vector3(l * (hw - 0.17), 2.0, z), Vector3(l * (hw - 0.17), 2.14, z), 0.1, 0.05, Color(1.0, 0.68, 0.5, 0.75), 10, M.LISA, M.LISA)
		for y in [1.14, 1.76, 2.72, 2.88]:
			_linea(s, l, hw, y, z0, z1, ORO, 0.01)
		# greca entre ventanillas, medallón en el centro y número
		for j in 7:
			var z := zt - 1.79 - j * 1.52
			M.co(s, Vector3(l * (hw + 0.004), 2.24, z), Vector3(0.006, 0, 0), Vector3(0, 0.27, 0), Vector3(0, 0, 0.012), ORO, M.CROMO_C)
			M.co(s, Vector3(l * (hw + 0.004), 2.24, z), Vector3(0.007, 0, 0), Vector3(0, 0.055, 0.055), Vector3(0, -0.055, 0.055), ORO, M.CROMO_C)
		M.t(s, Vector3(l * hw, 1.46, zt - 6.35), Vector3(l * (hw + 0.018), 1.46, zt - 6.35), 0.23, 0.22, ORO, 20, M.CROMO_C, M.CROMO_C)
		M.t(s, Vector3(l * (hw + 0.018), 1.46, zt - 6.35), Vector3(l * (hw + 0.024), 1.46, zt - 6.35), 0.185, 0.185, AZ, 20, M.ESMALTE, M.ESMALTE)
		for k in 6:
			var a := TAU * k / 6.0
			M.co(s, Vector3(l * (hw + 0.026), 1.46, zt - 6.35) + Vector3(0, cos(a), sin(a)) * 0.075, Vector3(0.004, 0, 0), Vector3(0, cos(a), sin(a)) * 0.075, Vector3(0, -sin(a), cos(a)) * 0.014, ORO, M.CROMO_C)
		_numero(s, "1930", l, hw, 1.46, zt - 3.6, 0.2, ORO)
		_numero(s, "1930", l, hw, 1.46, zt - 9.1, 0.2, ORO)
	# testeros, fuelle y puertas
	var ar := _arco(hw + 0.03, 2.95, 0.36, 12, 2.6)
	for q in [[z0, 1.0], [z1, -1.0]]:
		var z: float = q[0]
		var f: float = q[1]
		_tapa(s, ar, z, 1.86, CREMA, M.ESMALTE, f)
		M.b(s, Vector3(0, 1.45, z - f * 0.03), Vector3(hw * 2.0, 0.82, 0.06), AZ, 0, 0, 0, false, M.ESMALTE)
		M.b(s, Vector3(0, 2.02, z + f * 0.09), Vector3(0.98, 1.78, 0.18), NEGRO)
		for k in 3:
			M.b(s, Vector3(0, 2.02, z + f * (0.03 + k * 0.06)), Vector3(1.06, 1.86, 0.025), Color(0.17, 0.16, 0.16))
		M.b(s, Vector3(0, 2.0, z + f * 0.185), Vector3(0.72, 1.56, 0.02), AZ, 0, 0, 0, false, M.ESMALTE)
		M.b(s, Vector3(0, 2.35, z + f * 0.197), Vector3(0.44, 0.56, 0.012), CALIDA)
		for x in [-0.9, 0.9]:
			M.t(s, Vector3(x, 1.4, z + f * 0.05), Vector3(x, 2.3, z + f * 0.05), 0.018, 0.018, LATON, 6, M.CROMO_C)
			M.t(s, Vector3(x, 2.75, z), Vector3(x, 2.75, z + f * 0.05), 0.075, 0.065, M.C_ROJO if f < 0.0 else M.C_FARO, 10, M.METAL, M.PILOTO_R if f < 0.0 else M.FARO_R)
		_topes(s, z, 1.06, f)
	# techo redondo con sus ventiladores
	_tira(s, ar, z0 + 0.03, z1 - 0.03, Color(0.86, 0.85, 0.8), M.ESMALTE, Vector3.UP, 6)
	_tira(s, PackedVector2Array([Vector2(-hw, 2.94), Vector2(hw, 2.94)]), z0, z1, Color(0.95, 0.9, 0.78), M.LISA, Vector3.DOWN)
	for k in 6:
		for l in [-1.0, 1.0]:
			M.b(s, Vector3(l * 0.55, 3.27, ven[k]), Vector3(0.2, 0.14, 0.42), Color(0.72, 0.71, 0.68))
	_asientos(s, "vagon_1930", zt, Color(0.16, 0.24, 0.5), 0.75, 0.7)


# ------------------------------------------------------------------ cajas redondas (1960 y hoy)

static func _sup(a: float, yc: float, hx: float, hy: float, e: float) -> Vector2:
	var c := cos(a)
	var q := sin(a)
	return Vector2(signf(c) * pow(absf(c), 2.0 / e) * hx, yc + signf(q) * pow(absf(q), 2.0 / e) * hy)


static func _ang(y: float, yc: float, hy: float, e: float) -> float:
	return asin(clampf(pow(absf(y - yc) / hy, e * 0.5), 0.0, 1.0)) * signf(y - yc)


## Casco con la banda de ventanillas abierta: por debajo de ya y por encima de yb
static func _casco(s: RefCounted, z0: float, z1: float, yc: float, hx: float, hy: float, e: float, ya: float, yb: float, c_abajo: Color, c_arriba: Color, k: Rect2, n := 6, fondo := 0.0) -> void:
	var a0 := _ang(ya, yc, hy, e)
	var a1 := _ang(yb, yc, hy, e)
	for l in [-1.0, 1.0]:
		var ab := PackedVector2Array()
		for i in 9:
			var p := _sup(lerpf(a0, -PI * 0.5, i / 8.0), yc, hx, hy, e)
			ab.push_back(Vector2(p.x * l, maxf(p.y, fondo)))
		_tira(s, ab, z0, z1, c_abajo, k, Vector3(l, -0.2, 0), n)
		var ce := _sup(a0, yc, hx, hy, e)
		var de := _sup(a1, yc, hx, hy, e)
		# canto de la ventana por dentro
		s.cuad(Vector3(l * ce.x, ya, z0), Vector3(l * ce.x, ya, z1), Vector3(l * (ce.x - 0.07), ya, z1), Vector3(l * (ce.x - 0.07), ya, z0), Color(0.3, 0.3, 0.32), M.PLASTICO, Vector3.UP)
		s.cuad(Vector3(l * de.x, yb, z0), Vector3(l * de.x, yb, z1), Vector3(l * (de.x - 0.07), yb, z1), Vector3(l * (de.x - 0.07), yb, z0), Color(0.3, 0.3, 0.32), M.PLASTICO, Vector3.DOWN)
		s.cuad(Vector3(l * (ce.x - 0.07), ya, z0), Vector3(l * (ce.x - 0.07), ya, z1), Vector3(l * (ce.x - 0.1), 1.05, z1), Vector3(l * (ce.x - 0.1), 1.05, z0), Color(0.62, 0.6, 0.58), M.LISA, Vector3(-l, 0, 0))
	var te := PackedVector2Array()
	for i in 17:
		te.push_back(_sup(lerpf(a1, PI - a1, i / 16.0), yc, hx, hy, e))
	_tira(s, te, z0, z1, c_arriba, k, Vector3.UP, n)
	var ci := PackedVector2Array()
	for i in 5:
		var p := _sup(lerpf(a1, PI - a1, i / 4.0), yc, hx - 0.07, hy - 0.05, e)
		ci.push_back(p)
	_tira(s, ci, z0, z1, Color(0.9, 0.89, 0.86), M.LISA, Vector3.DOWN)


## Pilar de la banda de ventanillas
static func _pilar(s: RefCounted, l: float, z: float, an: float, yc: float, hx: float, hy: float, e: float, ya: float, yb: float, col: Color, k: Rect2, sale := 0.0) -> void:
	var ant := Vector3.ZERO
	for i in 4:
		var y := lerpf(ya, yb, i / 3.0)
		var p := Vector3(l * (_sup(_ang(y, yc, hy, e), yc, hx, hy, e).x + sale - 0.02), y, z)
		if i > 0:
			M.co(s, (ant + p) * 0.5, Vector3(0.02, 0, 0), (p - ant) * 0.5, Vector3(0, 0, an * 0.5), col, k)
		ant = p


static func _plata(s: RefCounted, zt: float, base: float) -> void:
	var z0 := zt - 1.15
	var z1 := zt - 12.25
	var yc := 2.02
	var hx := 1.28
	var hy := 1.12
	var e := 3.4
	var AC := Color(0.93, 0.94, 0.96)
	_enganche(s, zt, base, z0, 0.95)
	_bogie(s, zt - 3.3, 1.4, 0.46, 1.0, false)
	_bogie(s, zt - 10.1, 1.4, 0.46, 1.0, false)
	_casco(s, z0, z1, yc, hx, hy, e, 1.78, 2.42, AC, AC, M.METAL, 6, 0.95)
	M.b(s, Vector3(0, 1.0, (z0 + z1) * 0.5), Vector3(hx * 1.86, 0.12, z0 - z1), Color(0.35, 0.36, 0.38))
	for l in [-1.0, 1.0]:
		M.b(s, Vector3(l * 0.9, 0.76, zt - 6.7), Vector3(0.55, 0.4, 3.6), Color(0.5, 0.51, 0.53), 0, 0, 0, false, M.RADIADOR)
		# acanalado de acero por debajo y por arriba, y la franja del color del coche
		for y in [1.08, 1.17, 1.26, 1.35, 1.44]:
			var x := _sup(_ang(y, yc, hy, e), yc, hx, hy, e).x
			M.co(s, Vector3(l * (x + 0.006), y, (z0 + z1) * 0.5), Vector3(0.016, 0, 0), Vector3(0, 0.024, 0), Vector3(0, 0, (z0 - z1) * 0.5), Color(0.98, 0.99, 1.0), M.CROMO_C)
		for y in [2.74, 2.83, 2.92]:
			var x := _sup(_ang(y, yc, hy, e), yc, hx, hy, e).x
			M.co(s, Vector3(l * (x + 0.004), y, (z0 + z1) * 0.5), Vector3(0.014, 0, 0), Vector3(0, 0.022, 0), Vector3(0, 0, (z0 - z1) * 0.5), Color(0.98, 0.99, 1.0), M.CROMO_C)
		var xf := _sup(_ang(1.61, yc, hy, e), yc, hx, hy, e).x
		M.co(s, Vector3(l * (xf + 0.002), 1.61, (z0 + z1) * 0.5), Vector3(0.012, 0, 0), Vector3(0, 0.085, 0), Vector3(0, 0, (z0 - z1) * 0.5), M.PINTA, M.PANEL)
		M.co(s, Vector3(l * (_sup(_ang(2.57, yc, hy, e), yc, hx, hy, e).x + 0.002), 2.57, (z0 + z1) * 0.5), Vector3(0.012, 0, 0), Vector3(0, 0.06, 0), Vector3(0, 0, (z0 - z1) * 0.5), M.PINTA, M.PANEL)
		_pilar(s, l, (z0 + zt - 2.18) * 0.5, z0 - (zt - 2.18), yc, hx, hy, e, 1.78, 2.42, AC, M.METAL)
		_pilar(s, l, (z1 + zt - 10.66) * 0.5, (zt - 10.66) - z1, yc, hx, hy, e, 1.78, 2.42, AC, M.METAL)
		for j in 6:
			_pilar(s, l, zt - 3.32 - j * 1.24, 0.2, yc, hx, hy, e, 1.78, 2.42, AC, M.METAL)
		for j in 7:
			for f in [-1.0, 1.0]:
				_pilar(s, l, zt - 2.7 - j * 1.24 + f * 0.51, 0.03, yc, hx, hy, e, 1.78, 2.42, NEGRO, M.PLASTICO, 0.012)
		_numero(s, "60", l, xf + 0.008, 1.61, zt - 1.75, 0.12, Color(1, 1, 1))
		_numero(s, "60", l, xf + 0.008, 1.61, zt - 11.6, 0.12, Color(1, 1, 1))
	var per := PackedVector2Array()
	for i in 17:
		var p := _sup(PI * i / 16.0, yc, hx, hy, e)
		per.push_back(p)
	for q in [[z0, 1.0], [z1, -1.0]]:
		var z: float = q[0]
		var f: float = q[1]
		_tapa(s, per, z, 1.0, AC, M.ACANALADO, f)
		M.b(s, Vector3(0, 1.95, z + f * 0.08), Vector3(0.96, 1.8, 0.16), NEGRO)
		M.b(s, Vector3(0, 1.92, z + f * 0.17), Vector3(0.74, 1.6, 0.02), AC, 0, 0, 0, false, M.METAL)
		M.b(s, Vector3(0, 2.3, z + f * 0.183), Vector3(0.44, 0.6, 0.012), CALIDA)
		for x in [-0.88, 0.88]:
			for y in [2.62, 2.42]:
				M.t(s, Vector3(x, y, z), Vector3(x, y, z + f * 0.05), 0.08, 0.07, M.C_ROJO if f < 0.0 else M.C_FARO, 12, M.CROMO_C, M.PILOTO_R if f < 0.0 else M.FARO_R)
		_topes(s, z, 1.02, f)
	# mirador: cúpula de cristal con su esqueleto de acero, abierta para ver a los de arriba
	var d0 := zt - 4.75
	var d1 := zt - 8.0
	M.b(s, Vector3(0, 2.9, (d0 + d1) * 0.5), Vector3(1.7, 0.06, d0 - d1 - 0.1), Color(0.3, 0.12, 0.14), 0, 0, 0, false, M.CORTINA)
	for l in [-1.0, 1.0]:
		M.co(s, Vector3(l * 0.98, 3.12, (d0 + d1) * 0.5), Vector3(0.03, 0, 0), Vector3(0, 0.13, 0), Vector3(0, 0, (d0 - d1) * 0.5), AC, M.METAL)
		M.co(s, Vector3(l * 1.01, 3.14, (d0 + d1) * 0.5), Vector3(0.012, 0, 0), Vector3(0, 0.045, 0), Vector3(0, 0, (d0 - d1) * 0.5), M.PINTA, M.PANEL)
	var cup := [Vector2(0.98, 3.24), Vector2(0.95, 3.52), Vector2(0.84, 3.74), Vector2(0.62, 3.88), Vector2(0.0, 3.93)]
	for j in 5:
		var z := lerpf(d0, d1, j / 4.0)
		for l in [-1.0, 1.0]:
			for i in 4:
				var a: Vector2 = cup[i]
				var b: Vector2 = cup[i + 1]
				M.t(s, Vector3(l * a.x, a.y, z), Vector3(l * b.x, b.y, z), 0.032, 0.032, AC, 6, M.CROMO_C)
	for l in [-1.0, 1.0]:
		for i in 4:
			var a: Vector2 = cup[i]
			M.t(s, Vector3(l * a.x, a.y, d0), Vector3(l * a.x, a.y, d1), 0.026, 0.026, AC, 6, M.CROMO_C)
	# techo de la cúpula (chapa en el centro) y testeros inclinados con cristal
	M.co(s, Vector3(0, 3.92, (d0 + d1) * 0.5), Vector3(0.6, 0, 0), Vector3(0, 0.02, 0), Vector3(0, 0, (d0 - d1) * 0.5), AC, M.METAL)
	for q in [[d0, 1.0], [d1, -1.0]]:
		var z: float = q[0]
		var f: float = q[1]
		for i in 4:
			var a: Vector2 = cup[i]
			var b: Vector2 = cup[i + 1]
			for l in [-1.0, 1.0]:
				s.cuad(Vector3(l * a.x, 3.05, z + f * 0.34), Vector3(l * b.x, 3.05, z + f * 0.34), Vector3(l * b.x, b.y, z), Vector3(l * a.x, a.y, z), Color(0.25, 0.42, 0.52), M.VIDRIO, Vector3(0, 0.3, f))
		M.t(s, Vector3(0, 3.05, z + f * 0.35), Vector3(0, 3.93, z), 0.03, 0.03, AC, 6, M.CROMO_C)
	for k in 5:
		M.b(s, Vector3(0, 3.17, zt - 2.0 - k * 0.42), Vector3(1.1, 0.07, 0.3), Color(0.7, 0.71, 0.73), 0, 0, 0, false, M.RADIADOR)
	_asientos(s, "vagon_1960", zt, Color(0.75, 0.3, 0.16), 0.7, 0.6)


# ------------------------------------------------------------------ hoy: blanco, banda negra, tiras de luz y el morro de cola

static func _bala(s: RefCounted, zt: float, base: float) -> void:
	var z0 := zt - 1.1
	var z1 := zt - 10.7
	var yc := 1.78
	var hx := 1.36
	var hy := 1.22
	var e := 3.0
	var BL := Color(0.98, 0.98, 0.99)
	_enganche(s, zt, base, z0, 0.85)
	_bogie(s, zt - 3.3, 1.4, 0.45, 0.95, false)
	_bogie(s, zt - 10.3, 1.4, 0.45, 0.9, false)
	_casco(s, z0, z1, yc, hx, hy, e, 1.72, 2.26, BL, BL, M.ESMALTE, 5, 0.78)
	M.b(s, Vector3(0, 0.95, (z0 + z1) * 0.5), Vector3(hx * 1.86, 0.1, z0 - z1), Color(0.3, 0.31, 0.34))
	for l in [-1.0, 1.0]:
		# faldón entre los bogies y tiras del color del coche, de luz y grises
		M.b(s, Vector3(l * 1.13, 0.62, zt - 6.8), Vector3(0.1, 0.44, 4.6), Color(0.55, 0.57, 0.6), 0, 0, 0, false, M.ESMALTE)
		for q in [[1.45, 0.075, M.PINTA, M.PANEL], [1.31, 0.022, M.PINTA, M.PANEL], [1.575, 0.014, Color(0.5, 0.9, 1.0, 0.75), M.LISA], [2.42, 0.03, Color(0.32, 0.34, 0.38), M.ESMALTE]]:
			var x := _sup(_ang(q[0], yc, hy, e), yc, hx, hy, e).x
			M.co(s, Vector3(l * (x + 0.001), q[0], (z0 + z1) * 0.5), Vector3(0.012, 0, 0), Vector3(0, q[1], 0), Vector3(0, 0, (z0 - z1) * 0.5), q[2], q[3])
		_pilar(s, l, (z0 + zt - 1.86) * 0.5, z0 - (zt - 1.86), yc, hx, hy, e, 1.72, 2.26, NEGRO, M.ESMALTE)
		_pilar(s, l, (z1 + zt - 10.02) * 0.5, (zt - 10.02) - z1, yc, hx, hy, e, 1.72, 2.26, NEGRO, M.ESMALTE)
		for j in 7:
			_pilar(s, l, zt - 2.82 - j * 1.04, 0.13, yc, hx, hy, e, 1.72, 2.26, NEGRO, M.ESMALTE)
		_numero(s, "300", l, _sup(_ang(1.45, yc, hy, e), yc, hx, hy, e).x + 0.012, 1.45, zt - 1.75, 0.1, Color.WHITE)
	var per := PackedVector2Array()
	for i in 17:
		per.push_back(_sup(PI * i / 16.0, yc, hx, hy, e))
	_tapa(s, per, z0, 0.85, BL, M.ESMALTE, 1.0)
	M.b(s, Vector3(0, 1.8, z0 + 0.09), Vector3(1.0, 1.72, 0.18), NEGRO)
	M.b(s, Vector3(0, 1.8, z0 + 0.19), Vector3(0.76, 1.5, 0.02), Color(0.5, 0.52, 0.56), 0, 0, 0, false, M.METAL)
	# mampara de dentro
	_tapa(s, per, z1 + 0.05, 1.0, Color(0.85, 0.85, 0.86), M.LISA, 1.0)
	# morro: baja y se afila hacia atrás
	var sec := [[z1, yc, hx, hy, e], [z1 - 0.7, yc - 0.02, hx * 0.985, hy * 0.975, e], [z1 - 1.4, yc - 0.1, hx * 0.93, hy * 0.88, 2.9], [z1 - 2.05, yc - 0.24, hx * 0.83, hy * 0.72, 2.7], [z1 - 2.6, yc - 0.40, hx * 0.68, hy * 0.53, 2.5], [z1 - 3.0, yc - 0.54, hx * 0.48, hy * 0.34, 2.3], [z1 - 3.2, yc - 0.62, hx * 0.24, hy * 0.17, 2.1], [z1 - 3.26, yc - 0.64, 0.02, 0.02, 2.0]]
	var pp := PackedVector3Array()
	var tt := PackedVector2Array()
	var nu := 25
	for j in sec.size():
		var q: Array = sec[j]
		for i in nu:
			var p := _sup(TAU * i / (nu - 1) - PI * 0.5, q[1], q[2], q[3], q[4])
			pp.push_back(Vector3(p.x, maxf(p.y, 0.78 if j < 4 else 0.0), q[0]))
			tt.push_back(M.uv(M.ESMALTE, absf(fposmod(float(i) / (nu - 1) * 2.0, 2.0) - 1.0), float(j) / (sec.size() - 1)))
	s.piel(pp, tt, nu, sec.size(), BL, Vector3(-0.3, 1, 0))
	# luna del maquinista, faros finos y franja que se cierra en el morro
	var pt := func(u: float, a: float, sale := 0.012) -> Vector3:
		# u: 0..1 a lo largo del morro
		var t := clampf(u, 0.0, 0.999) * (sec.size() - 1)
		var i := int(t)
		var w := t - i
		var A: Array = sec[i]
		var B: Array = sec[i + 1]
		var p := _sup(a, lerpf(A[1], B[1], w), lerpf(A[2], B[2], w) + sale, lerpf(A[3], B[3], w) + sale, lerpf(A[4], B[4], w))
		return Vector3(p.x, p.y, lerpf(A[0], B[0], w) - sale * u)
	var luna := func(u0: float, u1: float, a0: float, a1: float, col: Color, k: Rect2, nn: int, mm: int, sale: float, b0 := INF, b1 := INF) -> void:
		var qp := PackedVector3Array()
		var qt := PackedVector2Array()
		for j in nn + 1:
			for i in mm + 1:
				var w := float(j) / nn
				var x0 := a0 if b0 == INF else lerpf(a0, b0, w)
				var x1 := a1 if b1 == INF else lerpf(a1, b1, w)
				qp.push_back(pt.call(lerpf(u0, u1, w), lerpf(x0, x1, float(i) / mm), sale))
				qt.push_back(M.uv(k, float(i) / mm, float(j) / nn))
		s.piel(qp, qt, mm + 1, nn + 1, col, qp[(nn / 2) * (mm + 1) + mm / 2] - Vector3(0, yc - 0.5, z1))
	luna.call(0.2, 0.46, PI * 0.27, PI * 0.73, Color(0.08, 0.1, 0.13), M.PARABRISAS, 4, 8, 0.014)
	for l in [0.0, 1.0]:
		var a := func(x: float) -> float: return x if l == 0.0 else PI - x
		luna.call(0.50, 0.66, a.call(PI * 0.06), a.call(PI * 0.15), Color(1.0, 0.25, 0.2, 0.75), M.LISA, 3, 3, 0.016)
		luna.call(0.52, 0.64, a.call(-PI * 0.02), a.call(PI * 0.045), Color(1.0, 0.97, 0.85, 0.75), M.LISA, 3, 3, 0.016)
		luna.call(0.0, 0.8, a.call(-PI * 0.17), a.call(-PI * 0.09), M.PINTA, M.PANEL, 8, 2, 0.012)
		luna.call(0.0, 0.3, a.call(_ang(1.72, yc, hy, e)), a.call(_ang(2.26, yc, hy, e)), NEGRO, M.ESMALTE, 5, 5, 0.012, a.call(PI * 0.17), a.call(PI * 0.29))
	# aire acondicionado y antena
	for z in [-3.2, -6.0, -8.8]:
		M.redonda(s, Vector3(0, yc + hy + 0.03, zt + z), Vector3(1.5, 0.16, 1.5), 0.06, Color(0.75, 0.77, 0.8), [M.RADIADOR, M.ESMALTE, M.ESMALTE, M.ESMALTE])
	_asientos(s, "vagon_bala", zt, Color(0.16, 0.3, 0.62), 0.8, 0.6)
