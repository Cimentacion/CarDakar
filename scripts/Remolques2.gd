extends RefCounted
## Dos remolques de los gordos: una gasolinera entera (tejado, caseta, surtidor y el tipo de la manguera) y el lanzamisiles.
## zt = la zaga del coche; todo va hacia −z. vivo = lo que se mueve va aparte (RemolqueVivo.gd)

const M := preload("res://scripts/Malla.gd")
const Fig := preload("res://scripts/Figuras.gd")
const HIE := Color(0.24, 0.24, 0.26)
const NEGRO := Color(0.08, 0.08, 0.09)
const BLANCO := Color(0.96, 0.96, 0.93)
const VERDE := Color(0.1, 0.5, 0.33)
const OLIVA := Color(0.33, 0.38, 0.2)
const OLIVA2 := Color(0.24, 0.28, 0.15)
const AMAR := Color(1.0, 0.78, 0.12)

# gasolinera: medidas desde la zaga
const PISO := 1.22
const HOMBRE := Vector3(-0.55, PISO + 0.04, -2.05)
const BOQ := Vector3(-0.30, 2.36, -1.28)             # punta de la manguera
const SURT := Vector3(0.15, PISO + 0.12, -3.75)
# lanzamisiles
const GIRO := Vector3(0, 1.42, -3.75)                # eje del que se levanta el cajón
const TUBOS := [Vector2(-0.63, 0.92), Vector2(-0.21, 0.92), Vector2(0.21, 0.92), Vector2(0.63, 0.92), Vector2(-0.63, 0.48), Vector2(-0.21, 0.48), Vector2(0.21, 0.48), Vector2(0.63, 0.48)]
const RADAR := Vector3(0.72, 2.35, -5.75)


static func _lanza(s: RefCounted, zt: float, base: float, hasta: float, y: float, col := HIE) -> void:
	for x in [-0.4, 0.4]:
		M.t(s, Vector3(0, base * 0.9, zt + 0.1), Vector3(x, y, hasta), 0.07, 0.08, col, 8, M.METAL)


static func gasolinera(s: RefCounted, zt: float, base: float, vivo := false) -> void:
	var z0 := zt - 1.45
	var z1 := zt - 14.0
	var zm := (z0 + z1) * 0.5
	var lar := z0 - z1
	var w := 1.55
	# plataforma: por debajo es el depósito de cien mil litros
	_lanza(s, zt, base, zt - 2.2, 0.68)
	M.t(s, Vector3(0, 0.9, zt - 3.0), Vector3(0, 1.0, zt - 3.0), 0.62, 0.62, HIE, 18, M.METAL)
	M.redonda(s, Vector3(0, 0.93, zm), Vector3(w * 2.0 - 0.12, 0.46, lar), 0.16, Color(0.9, 0.91, 0.92))
	M.b(s, Vector3(0, PISO - 0.03, zm), Vector3(w * 2.0, 0.1, lar + 0.1), Color(0.52, 0.52, 0.5), 0, 0, 0, false, M.PLASTICO)
	M.b(s, Vector3(0, PISO - 0.035, zm), Vector3(w * 2.0 + 0.05, 0.06, lar + 0.15), AMAR)
	for l in [-1.0, 1.0]:
		load("res://scripts/Piezas.gd").letrero(s, "100000 L", Vector3(l * (w - 0.02), 0.94, zt - 7.2), Vector3(0, 0, -l), 0.34, Vector3(l, 0, 0), VERDE)
		for z in [zt - 3.0, zt - 10.7, zt - 12.0, zt - 13.3]:
			M.rueda(s, Vector3(l * 1.08, 0.54, z), Vector3(l, 0, 0), 0.54, 0.58, 9, M.BANDA_TACOS, 14)
		for q in [[zt - 3.0, 1.2], [zt - 12.0, 3.9]]:
			M.b(s, Vector3(l * 1.2, 1.12, q[0]), Vector3(0.66, 0.04, q[1]), NEGRO)
		M.b(s, Vector3(l * 1.15, 0.95, z1 - 0.06), Vector3(0.42, 0.18, 0.06), M.C_ROJO, 0, 0, 0, false, M.PILOTO_H)
	s.cuad(Vector3(0.3, 0.78, z1 - 0.02), Vector3(-0.3, 0.78, z1 - 0.02), Vector3(-0.3, 0.93, z1 - 0.02), Vector3(0.3, 0.93, z1 - 0.02), Color.WHITE, M.matricula(6), Vector3(0, 0, -1))
	# rayas del suelo y mancha de aceite
	for k in 5:
		M.b(s, Vector3(-1.2 + k * 0.6, PISO + 0.023, zt - 1.75), Vector3(0.3, 0.008, 0.3), AMAR if k % 2 == 0 else NEGRO)
	M.t(s, Vector3(0.75, PISO + 0.021, zt - 6.2), Vector3(0.75, PISO + 0.026, zt - 6.2), 0.42, 0.42, Color(0.1, 0.1, 0.12), 14, M.ESMALTE, M.ESMALTE)
	# marquesina: dos postes, techo con su faldón del color del coche y los focos encendidos
	var yt := PISO + 2.95
	for z in [zt - 3.75, zt - 7.0]:
		M.b(s, Vector3(0.95, (PISO + yt) * 0.5, z), Vector3(0.24, yt - PISO, 0.24), BLANCO)
		M.b(s, Vector3(0.95, PISO + 0.35, z), Vector3(0.27, 0.7, 0.27), VERDE)
	M.b(s, Vector3(0, yt + 0.13, zt - 5.1), Vector3(3.5, 0.26, 7.4), BLANCO)
	for l in [-1.0, 1.0]:
		M.b(s, Vector3(l * 1.76, yt + 0.2, zt - 5.1), Vector3(0.07, 0.52, 7.5), M.PINTA, 0, 0, 0, true)
		M.b(s, Vector3(l * 1.785, yt + 0.02, zt - 5.1), Vector3(0.06, 0.09, 7.52), Color(1.0, 0.95, 0.7, 0.75))
		M.b(s, Vector3(0, yt + 0.2, zt - 5.1 + l * 3.72), Vector3(3.58, 0.52, 0.07), M.PINTA, 0, 0, 0, true)
		M.b(s, Vector3(0, yt + 0.02, zt - 5.1 + l * 3.745), Vector3(3.6, 0.09, 0.06), Color(1.0, 0.95, 0.7, 0.75))
		_gota(s, Vector3(l * 1.83, yt + 0.24, zt - 5.1), Vector3(l, 0, 0), 0.34)
		load("res://scripts/Piezas.gd").letrero(s, "95", Vector3(l * 1.8, yt + 0.24, zt - 3.2), Vector3(0, 0, -l), 0.32, Vector3(l, 0, 0), BLANCO)
		load("res://scripts/Piezas.gd").letrero(s, "98", Vector3(l * 1.8, yt + 0.24, zt - 7.0), Vector3(0, 0, -l), 0.32, Vector3(l, 0, 0), BLANCO)
		for z in [-2.4, -4.4, -6.6, -8.2]:
			M.b(s, Vector3(l * 0.95, yt - 0.02, zt + float(z)), Vector3(0.7, 0.05, 0.36), Color(1.0, 0.98, 0.85, 0.75))
	_gota(s, Vector3(0, yt + 0.24, zt - 1.31), Vector3(0, 0, 1), 0.34)
	# isleta con dos surtidores, sus pantallas, pistolas y mangueras
	M.b(s, Vector3(0.15, PISO + 0.07, zt - 5.0), Vector3(0.75, 0.14, 3.6), Color(0.8, 0.8, 0.77), 0, 0, 0.05)
	for z in [SURT.z, SURT.z - 2.4]:
		_surtidor(s, Vector3(SURT.x, SURT.y, zt + z))
	# papelera, extintor y cubo con limpiacristales
	M.t(s, Vector3(0.95, PISO, zt - 5.4), Vector3(0.95, PISO + 0.6, zt - 5.4), 0.17, 0.2, VERDE, 12, M.PLASTICO)
	M.t(s, Vector3(0.15, PISO + 0.14, zt - 4.95), Vector3(0.15, PISO + 0.6, zt - 4.95), 0.09, 0.09, Color(0.88, 0.1, 0.08), 10, M.ESMALTE)
	M.t(s, Vector3(0.15, PISO + 0.6, zt - 4.95), Vector3(0.15, PISO + 0.7, zt - 4.95), 0.03, 0.03, NEGRO, 6)
	M.t(s, Vector3(-0.1, PISO + 0.14, zt - 5.15), Vector3(-0.1, PISO + 0.4, zt - 5.15), 0.12, 0.14, Color(0.15, 0.35, 0.8), 10, M.PLASTICO)
	_caseta(s, zt)
	if not vivo:
		var t := Transform3D(Basis(Vector3.UP, 0.12), HOMBRE + Vector3(0, 0, zt))
		Fig.mete(s, "gas_cuerpo", t, M.CARTON)
		var q := brazos(t)
		for k in 4:
			Fig.mete(s, "gas_brazo" if k % 2 == 0 else "gas_ante", q[k], M.CARTON)
		var pun := pistola_en(t)
		_pistola(s, pun)
		var cu := curva(Vector3(SURT.x - 0.24, SURT.y + 0.95, zt + SURT.z), pun * Vector3(0, -0.02, -0.2))
		for k in cu.size() - 1:
			M.t(s, cu[k], cu[k + 1], 0.032, 0.032, NEGRO, 6)


## Gota de gasolina con su brillo: la marca de la casa
static func _gota(s: RefCounted, c: Vector3, n: Vector3, r: float) -> void:
	var x := Vector3.UP.cross(n).normalized()
	for q in [[1.0, BLANCO, 0.0], [0.78, Color(1.0, 0.72, 0.1), 0.012]]:
		var R: float = r * float(q[0])
		var o := c + n * float(q[2]) - Vector3(0, r * 0.14, 0)
		var ant := Vector3.ZERO
		for i in 25:
			var a := TAU * i / 24.0
			var rr := R * 0.72
			var p := Vector2(cos(a - PI * 0.5) * rr, sin(a - PI * 0.5) * rr)
			if p.y > 0.0:
				# de media altura hacia arriba se cierra en punta
				var u := p.y / rr
				p = Vector2(p.x * (1.0 - 0.35 * u), p.y + R * 0.62 * pow(u, 2.2))
			var v := o + x * p.x + Vector3.UP * p.y
			if i > 0:
				s.trian(o, ant, v, q[1], M.LISA, n)
			ant = v


static func _surtidor(s: RefCounted, c: Vector3) -> void:
	M.redonda(s, c + Vector3(0, 0.72, 0), Vector3(0.44, 1.44, 0.78), 0.06, BLANCO)
	M.b(s, c + Vector3(0, 1.52, 0), Vector3(0.48, 0.24, 0.82), M.PINTA, 0, 0, 0, true)
	M.b(s, c + Vector3(0, 0.1, 0), Vector3(0.47, 0.2, 0.81), NEGRO)
	for l in [-1.0, 1.0]:
		M.b(s, c + Vector3(l * 0.222, 1.17, 0), Vector3(0.02, 0.3, 0.56), Color(0.05, 0.12, 0.08))
		load("res://scripts/Piezas.gd").letrero(s, "8888" if l > 0.0 else "9999", c + Vector3(l * 0.238, 1.2, 0), Vector3(0, 0, -l), 0.12, Vector3(l, 0, 0), Color(0.4, 1.0, 0.5, 0.75))
		M.b(s, c + Vector3(l * 0.224, 0.78, 0), Vector3(0.02, 0.3, 0.6), VERDE)
		for z in [-0.18, 0.18]:
			# pistola colgada y su manguera
			M.b(s, c + Vector3(l * 0.25, 0.86, z), Vector3(0.08, 0.2, 0.1), NEGRO)
			M.t(s, c + Vector3(l * 0.27, 0.8, z), c + Vector3(l * 0.36, 0.66, z), 0.022, 0.018, M.C_CROMO, 6, M.CROMO_C)
			var a := c + Vector3(l * 0.29, 0.92, z)
			var ant := a
			for k in 7:
				var u := (k + 1) / 7.0
				var p := a.lerp(c + Vector3(l * 0.24, 0.42, z * 2.0), u) + Vector3(l * 0.16 * sin(u * PI), -0.42 * sin(u * PI), 0)
				M.t(s, ant, p, 0.022, 0.022, NEGRO, 5)
				ant = p
	M.b(s, c + Vector3(0, 1.67, 0), Vector3(0.4, 0.06, 0.7), Color(1.0, 0.95, 0.7, 0.75))


static func _caseta(s: RefCounted, zt: float) -> void:
	var zc := zt - 11.55
	var y0 := PISO
	var h := 2.4
	var a := 2.9
	var l3 := 4.4
	M.b(s, Vector3(0, y0 + h * 0.5, zc), Vector3(a, h, l3), BLANCO, 0, 0, 0, false, M.PLASTICO)
	M.b(s, Vector3(0, y0 + 0.2, zc), Vector3(a + 0.03, 0.4, l3 + 0.03), VERDE)
	M.b(s, Vector3(0, y0 + h + 0.06, zc), Vector3(a + 0.3, 0.16, l3 + 0.3), M.PINTA, 0, 0, 0, true)
	M.b(s, Vector3(0, y0 + h + 0.16, zc), Vector3(a + 0.1, 0.06, l3 + 0.1), Color(0.5, 0.5, 0.5))
	var zf := zc + l3 * 0.5
	# escaparate iluminado con sus estantes, puerta y toldo a rayas (mira hacia los surtidores)
	M.b(s, Vector3(-0.42, y0 + 1.32, zf + 0.01), Vector3(1.75, 1.35, 0.05), Color(0.3, 0.3, 0.32))
	s.cuad(Vector3(-1.23, y0 + 0.7, zf + 0.04), Vector3(0.39, y0 + 0.7, zf + 0.04), Vector3(0.39, y0 + 1.93, zf + 0.04), Vector3(-1.23, y0 + 1.93, zf + 0.04), Color(1.0, 0.9, 0.62, 0.75), M.LISA, Vector3(0, 0, 1))
	for f in 3:
		M.b(s, Vector3(-0.42, y0 + 0.86 + f * 0.36, zf + 0.055), Vector3(1.55, 0.03, 0.02), Color(0.4, 0.3, 0.2))
		for k in 9:
			var hh := 0.14 + 0.09 * ((k * 5 + f * 3) % 3)
			M.b(s, Vector3(-1.1 + k * 0.17, y0 + 0.88 + f * 0.36 + hh * 0.5, zf + 0.05), Vector3(0.11, hh, 0.02), [Color(0.85, 0.15, 0.12), Color(0.15, 0.45, 0.85), AMAR, Color(0.2, 0.65, 0.3), Color(0.9, 0.45, 0.1)][(k + f * 2) % 5])
	M.b(s, Vector3(0.93, y0 + 1.02, zf + 0.02), Vector3(0.82, 2.0, 0.06), Color(0.3, 0.3, 0.32))
	s.cuad(Vector3(0.58, y0 + 0.12, zf + 0.055), Vector3(1.28, y0 + 0.12, zf + 0.055), Vector3(1.28, y0 + 1.95, zf + 0.055), Vector3(0.58, y0 + 1.95, zf + 0.055), Color(0.55, 0.75, 0.85), M.VIDRIO, Vector3(0, 0, 1))
	M.t(s, Vector3(0.66, y0 + 0.85, zf + 0.09), Vector3(0.66, y0 + 1.25, zf + 0.09), 0.02, 0.02, M.C_CROMO, 6, M.CROMO_C)
	for k in 10:
		var x := -1.35 + k * 0.3
		M.co(s, Vector3(x, y0 + 2.12, zf + 0.26), Vector3(0.15, 0, 0), Vector3(0, -0.14, 0.27), Vector3(0, 0.012, 0.006), Color(0.88, 0.13, 0.1) if k % 2 == 0 else BLANCO, M.LONA)
	for l in [-1.0, 1.0]:
		# ventanas laterales con reja, y detrás carteles
		var x = l * (a * 0.5 + 0.012)
		for z in [zc + 0.95, zc - 0.95]:
			M.b(s, Vector3(x, y0 + 1.45, z), Vector3(0.04, 0.95, 1.15), Color(0.3, 0.3, 0.32))
			s.cuad(Vector3(x + l * 0.025, y0 + 1.03, z + 0.5 * l), Vector3(x + l * 0.025, y0 + 1.03, z - 0.5 * l), Vector3(x + l * 0.025, y0 + 1.87, z - 0.5 * l), Vector3(x + l * 0.025, y0 + 1.87, z + 0.5 * l), Color(1.0, 0.88, 0.6, 0.75), M.LISA, Vector3(l, 0, 0))
			for k in 4:
				M.t(s, Vector3(x + l * 0.05, y0 + 1.0, z - 0.36 + k * 0.24), Vector3(x + l * 0.05, y0 + 1.9, z - 0.36 + k * 0.24), 0.012, 0.012, NEGRO, 4)
		_gota(s, Vector3(x + l * 0.02, y0 + 1.35, zc), Vector3(l, 0, 0), 0.26)
	# detrás: aire acondicionado, bombonas y puerta del almacén
	var zd := zc - l3 * 0.5
	M.b(s, Vector3(0.75, y0 + 1.75, zd - 0.17), Vector3(0.85, 0.6, 0.32), Color(0.85, 0.85, 0.83))
	M.t(s, Vector3(0.62, y0 + 1.75, zd - 0.32), Vector3(0.62, y0 + 1.75, zd - 0.345), 0.23, 0.23, NEGRO, 14, M.PLASTICO, M.PANAL)
	M.b(s, Vector3(-0.7, y0 + 0.98, zd - 0.015), Vector3(0.85, 1.95, 0.05), VERDE, 0, 0, 0, false, M.CORREDERA)
	for k in 3:
		M.t(s, Vector3(0.35 + k * 0.33, y0, zd - 0.16), Vector3(0.35 + k * 0.33, y0 + 0.62, zd - 0.16), 0.14, 0.14, Color(1.0, 0.5, 0.1), 12, M.ESMALTE)
		M.t(s, Vector3(0.35 + k * 0.33, y0 + 0.62, zd - 0.16), Vector3(0.35 + k * 0.33, y0 + 0.74, zd - 0.16), 0.07, 0.07, HIE, 8, M.METAL)
	# tejado: depósito de agua, antena y un rótulo con la gota
	M.t(s, Vector3(0.8, y0 + h + 0.35, zc - 1.2), Vector3(-0.35, y0 + h + 0.35, zc - 1.2), 0.24, 0.24, Color(0.75, 0.78, 0.8), 14, M.METAL, M.METAL)
	M.t(s, Vector3(-1.1, y0 + h + 0.15, zc - 1.7), Vector3(-1.1, y0 + h + 1.3, zc - 1.7), 0.015, 0.01, HIE, 5)
	for k in 4:
		M.t(s, Vector3(-1.1 - 0.28 + 0.03 * k, y0 + h + 0.7 + k * 0.17, zc - 1.7), Vector3(-1.1 + 0.28 - 0.03 * k, y0 + h + 0.7 + k * 0.17, zc - 1.7), 0.008, 0.008, HIE, 4)
	M.b(s, Vector3(0, y0 + h + 0.62, zc + 1.9), Vector3(0.12, 0.9, 0.12), HIE)
	M.t(s, Vector3(0, y0 + h + 1.0, zc + 1.94), Vector3(0, y0 + h + 1.0, zc + 1.8), 0.56, 0.56, VERDE, 24, M.ESMALTE, M.ESMALTE)
	_gota(s, Vector3(0, y0 + h + 1.0, zc + 1.96), Vector3(0, 0, 1), 0.5)
	# máquina de refrescos y neveras de hielo a un lado de la puerta
	M.b(s, Vector3(1.1, y0 + 0.85, zf + 1.05), Vector3(0.62, 1.7, 0.6), Color(0.85, 0.12, 0.12), 0, 0, 0.03, false, M.ESMALTE)
	s.cuad(Vector3(0.78, y0 + 0.5, zf + 0.85), Vector3(0.78, y0 + 0.5, zf + 1.25), Vector3(0.78, y0 + 1.55, zf + 1.25), Vector3(0.78, y0 + 1.55, zf + 0.85), Color(1.0, 0.97, 0.88, 0.75), M.LISA, Vector3(-1, 0, 0))
	for k in 12:
		M.t(s, Vector3(0.765, y0 + 0.62 + (k / 4) * 0.32, zf + 0.92 + (k % 4) * 0.09), Vector3(0.765, y0 + 0.82 + (k / 4) * 0.32, zf + 0.92 + (k % 4) * 0.09), 0.03, 0.03, [Color(0.85, 0.15, 0.1), AMAR, Color(0.2, 0.6, 0.25)][k / 4], 6, M.ESMALTE)
	for k in 4:
		M.rueda(s, Vector3(-1.05, y0 + 0.12 + k * 0.21, zf + 0.5), Vector3(0, 1, 0), 0.32, 0.2, 0, M.BANDA_MIXTA, 12)


## Hombros y manos del de la manguera (en la malla del cuerpo). [brazo der, ante der, brazo izq, ante izq]
static func brazos(t: Transform3D, mueve := Vector3.ZERO) -> Array:
	var r: Array = []
	for q in [[-1.0, Vector3(-0.02, 1.16, 0.44)], [1.0, Vector3(0.13, 1.10, 0.36)]]:
		var l: float = q[0]
		var b := Fig.brazo(Vector3(l * 0.205, 1.42, 0.0), (q[1] as Vector3) + mueve, 0.29, 0.305, Vector3(l * 0.9, -0.8, -0.3))
		r.append(t * (b[0] as Transform3D))
		r.append(t * (b[1] as Transform3D))
	return r


static func pistola_en(t: Transform3D, mueve := Vector3.ZERO) -> Transform3D:
	return t * Transform3D(Basis(Vector3.RIGHT, -0.15), Vector3(0.02, 1.17, 0.5) + mueve)


static func _pistola(s: RefCounted, t: Transform3D) -> void:
	var p := M.new()
	M.b(p, Vector3(0, 0, 0), Vector3(0.07, 0.11, 0.26), Color(0.88, 0.12, 0.1), 0, 0, 0, false, M.PLASTICO)
	M.b(p, Vector3(0, -0.09, -0.02), Vector3(0.04, 0.03, 0.2), NEGRO)
	M.t(p, Vector3(0, 0.02, 0.12), Vector3(0, 0.04, 0.34), 0.026, 0.024, M.C_CROMO, 8, M.CROMO_C)
	M.t(p, Vector3(0, 0.04, 0.34), Vector3(0, 0.0, 0.48), 0.024, 0.022, M.C_CROMO, 8, M.CROMO_C)
	s.suma(p, t)


## Manguera colgando entre a y b
static func curva(a: Vector3, b: Vector3, n := 12) -> PackedVector3Array:
	var r := PackedVector3Array()
	for k in n + 1:
		var u := float(k) / n
		var p := a.lerp(b, u)
		p.y -= 0.55 * sin(u * PI) + 0.18 * sin(u * PI * 2.0)
		p.x -= 0.22 * sin(u * PI)
		p.y = maxf(p.y, PISO + 0.05)
		r.push_back(p)
	return r


# ------------------------------------------------------------------ lanzamisiles

static func misiles(s: RefCounted, zt: float, base: float, vivo := false) -> void:
	var z0 := zt - 1.3
	var z1 := zt - 7.0
	var zm := (z0 + z1) * 0.5
	_lanza(s, zt, base, zt - 1.9, 0.72, OLIVA2)
	M.b(s, Vector3(0, 0.86, zm), Vector3(1.7, 0.22, z0 - z1), OLIVA2)
	M.b(s, Vector3(0, 1.0, zm), Vector3(2.2, 0.07, z0 - z1 + 0.05), OLIVA, 0, 0, 0, false, M.DIAMANTE)
	for l in [-1.0, 1.0]:
		for z in [zt - 4.55, zt - 5.7]:
			M.rueda(s, Vector3(l * 0.98, 0.52, z), Vector3(l, 0, 0), 0.52, 0.42, 9, M.BANDA_TACOS, 16)
		M.b(s, Vector3(l * 1.02, 1.12, zt - 5.12), Vector3(0.56, 0.06, 2.6), OLIVA2, 0.16, 0.16)
		# patas de apoyo recogidas y luces
		M.t(s, Vector3(l * 1.0, 0.95, zt - 2.2), Vector3(l * 1.0, 0.35, zt - 2.2), 0.07, 0.06, HIE, 8, M.METAL)
		M.t(s, Vector3(l * 1.0, 0.35, zt - 2.2), Vector3(l * 1.0, 0.3, zt - 2.2), 0.17, 0.17, HIE, 10, M.METAL, M.METAL)
		M.b(s, Vector3(l * 0.9, 0.85, z1 - 0.04), Vector3(0.3, 0.14, 0.06), M.C_ROJO, 0, 0, 0, false, M.PILOTO_H)
		for k in 6:
			M.b(s, Vector3(l * 1.105, 1.0, z0 - 0.3 - k * 0.2), Vector3(0.012, 0.075, 0.1), AMAR if k % 2 == 0 else NEGRO)
	# plato giratorio y horquilla
	M.t(s, Vector3(0, 1.03, zt + GIRO.z), Vector3(0, 1.2, zt + GIRO.z), 0.82, 0.74, HIE, 22, M.METAL, M.METAL)
	for l in [-1.0, 1.0]:
		M.co(s, Vector3(l * 0.98, 1.38, zt + GIRO.z), Vector3(0.05, 0, 0), Vector3(0, 0.24, 0), Vector3(0, 0, 0.3), OLIVA2, M.PANEL)
		M.t(s, Vector3(l * 0.9, GIRO.y, zt + GIRO.z), Vector3(l * 1.06, GIRO.y, zt + GIRO.z), 0.13, 0.13, M.C_CROMO, 12, M.CROMO_C, M.METAL)
	# grupo electrógeno, armario de mando con sus pantallas y cajas de repuesto
	M.b(s, Vector3(-0.55, 1.36, zt - 6.35), Vector3(0.95, 0.66, 0.95), OLIVA, 0, 0, 0.04, false, M.PANEL)
	M.b(s, Vector3(-1.03, 1.38, zt - 6.35), Vector3(0.02, 0.4, 0.62), NEGRO, 0, 0, 0, false, M.LAMAS)
	M.t(s, Vector3(-0.8, 1.68, zt - 6.6), Vector3(-0.8, 2.0, zt - 6.6), 0.05, 0.05, HIE, 8, M.OXIDO, M.PLASTICO)
	M.b(s, Vector3(0.6, 1.5, zt - 6.3), Vector3(0.7, 0.95, 0.7), OLIVA2, 0, 0, 0.03)
	s.cuad(Vector3(0.96, 1.5, zt - 6.05), Vector3(0.96, 1.5, zt - 6.55), Vector3(0.96, 1.85, zt - 6.55), Vector3(0.96, 1.85, zt - 6.05), Color(0.2, 1.0, 0.4, 0.75), M.LISA, Vector3(1, 0, 0))
	for k in 3:
		M.bola(s, Vector3(0.96, 1.38, zt - 6.15 - k * 0.14), Vector3(0.025, 0.035, 0.035), [Color(1.0, 0.15, 0.1, 0.75), AMAR, Color(0.2, 0.9, 0.3, 0.75)][k], 7, M.LISA)
	M.t(s, Vector3(RADAR.x, 1.95, zt + RADAR.z), Vector3(RADAR.x, RADAR.y, zt + RADAR.z), 0.05, 0.045, HIE, 8, M.METAL)
	for k in 2:
		M.b(s, Vector3(-0.4 + k * 0.05, 1.2 + k * 0.3, zt - 1.85), Vector3(1.1, 0.28, 0.5), OLIVA if k == 0 else OLIVA2, 0, 0, 0.02, false, M.MADERA)
	# cables hasta el coche
	M.t(s, Vector3(0.3, base, zt + 0.1), Vector3(0.45, 0.85, zt - 1.5), 0.04, 0.04, NEGRO, 6)
	if not vivo:
		var t := Transform3D(Basis(Vector3.RIGHT, -0.42), GIRO + Vector3(0, 0, zt))
		var c := M.new()
		cajon(c)
		for k in 8:
			var m := M.new()
			misil(m)
			c.suma(m, tubo(k))
		s.suma(c, t)
		var r := M.new()
		radar(r)
		s.suma(r, Transform3D(Basis(Vector3.UP, 0.6), RADAR + Vector3(0, 0, zt)))


## Sitio de cada misil dentro del cajón (que mira a +z)
static func tubo(k: int) -> Transform3D:
	return Transform3D(Basis(), Vector3(TUBOS[k].x, TUBOS[k].y - 0.36, 0.72))


## Cajón de 4×2 tubos (origen en el eje de giro)
static func cajon(s: RefCounted) -> void:
	var y := 0.34
	M.b(s, Vector3(0, y, 0), Vector3(1.76, 0.98, 2.5), OLIVA, 0, 0, 0.03, false, M.PANEL)
	for z in [-1.0, -0.3, 0.45, 1.1]:
		M.b(s, Vector3(0, y, z), Vector3(1.82, 1.04, 0.08), OLIVA2)
	for l in [-1.0, 1.0]:
		load("res://scripts/Piezas.gd").letrero(s, "08", Vector3(l * 0.893, y + 0.12, 0.08), Vector3(0, 0, -l), 0.42, Vector3(l, 0, 0), BLANCO)
		for k in 5:
			M.b(s, Vector3(l * 0.893, y - 0.32, -0.7 + k * 0.3), Vector3(0.012, 0.12, 0.15), AMAR if k % 2 == 0 else NEGRO)
		M.t(s, Vector3(l * 0.6, y - 0.48, 0.7), Vector3(l * 0.6, y - 0.78, 0.2), 0.05, 0.05, M.C_CROMO, 8, M.CROMO_C)
	for q: Vector2 in TUBOS:
		var c := Vector3(q.x, q.y - 0.36, 1.25)
		M.t(s, c, c + Vector3(0, 0, 0.09), 0.185, 0.19, HIE, 16, M.METAL, M.METAL)
		M.t(s, c + Vector3(0, 0, 0.09), c + Vector3(0, 0, 0.093), 0.155, 0.155, Color(0.02, 0.02, 0.02), 16, M.PLASTICO, M.PLASTICO)
		# la trasera, por donde sale el fogonazo
		M.t(s, c + Vector3(0, 0, -2.5), c + Vector3(0, 0, -2.56), 0.17, 0.17, NEGRO, 14, M.PLASTICO, M.PANAL)


## Un misil (centro en su origen, la punta a +z): cabeza roja, banda amarilla y aletas
static func misil(s: RefCounted) -> void:
	M.t(s, Vector3(0, 0, -0.62), Vector3(0, 0, 0.42), 0.12, 0.12, BLANCO, 14, M.ESMALTE)
	for q in [[0.42, 0.12, 0.6, 0.09], [0.6, 0.09, 0.72, 0.05], [0.72, 0.05, 0.78, 0.004]]:
		M.t(s, Vector3(0, 0, q[0]), Vector3(0, 0, q[2]), q[1], q[3], Color(0.88, 0.1, 0.07), 14, M.ESMALTE)
	M.t(s, Vector3(0, 0, 0.3), Vector3(0, 0, 0.37), 0.124, 0.124, AMAR, 14, M.LISA)
	M.t(s, Vector3(0, 0, -0.3), Vector3(0, 0, -0.22), 0.124, 0.124, NEGRO, 14, M.LISA)
	M.t(s, Vector3(0, 0, -0.62), Vector3(0, 0, -0.72), 0.075, 0.1, HIE, 12, M.METAL, M.FUEGO)
	for k in 4:
		var a := PI * 0.25 + k * PI * 0.5
		var d := Vector3(cos(a), sin(a), 0)
		var x := Vector3(-sin(a), cos(a), 0)
		for l in [1.0, -1.0]:
			s.cuad(d * 0.1 + x * 0.008 * l + Vector3(0, 0, -0.38), d * 0.1 + x * 0.008 * l + Vector3(0, 0, -0.64), d * 0.27 + x * 0.004 * l + Vector3(0, 0, -0.7), d * 0.27 + x * 0.004 * l + Vector3(0, 0, -0.55), Color(0.88, 0.1, 0.07), M.LISA, x * l)


static func radar(s: RefCounted) -> void:
	M.t(s, Vector3(0, -0.05, 0), Vector3(0, 0.1, 0), 0.09, 0.07, HIE, 10, M.METAL)
	for i in 7:
		var a := (i - 3) * 0.24
		var b := (i - 2) * 0.24
		for l in [1.0, -1.0]:
			s.cuad(Vector3(sin(a) * 0.55, 0.02, cos(a) * 0.32 - 0.2), Vector3(sin(b) * 0.55, 0.02, cos(b) * 0.32 - 0.2), Vector3(sin(b) * 0.55, 0.42, cos(b) * 0.32 - 0.26), Vector3(sin(a) * 0.55, 0.42, cos(a) * 0.32 - 0.26), OLIVA if l > 0.0 else HIE, M.PANAL, Vector3(sin(a), 0, cos(a)) * -l)
	M.t(s, Vector3(0, 0.1, -0.02), Vector3(0, 0.24, 0.34), 0.018, 0.018, HIE, 6, M.METAL)
	M.bola(s, Vector3(0, 0.25, 0.36), Vector3(0.05, 0.05, 0.05), Color(1.0, 0.2, 0.1, 0.75), 8, M.LISA)
