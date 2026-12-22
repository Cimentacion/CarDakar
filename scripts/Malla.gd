extends RefCounted
## Montador de mallas para los coches: guarda vértices compartidos (con normales suaves) y saca todas las
## texturas de un solo atlas (texturas/coche.png), así cada coche es UNA llamada de dibujo.
## Se dibuja con pruebas/atlas_coche.py. Las casillas van en unidades de 1/16 del atlas.
## Alfa del color de vértice: 0 = chapa pintable · 0,75 = luz (brilla de noche) · 1 = color fijo.

const PANEL := Rect2(0, 0, 2, 2)
const LISA := Rect2(2, 0, 2, 2)
const VENTANA := Rect2(4, 0, 2, 2)
const PARABRISAS := Rect2(6, 0, 4, 2)
const LUNETA := Rect2(10, 0, 4, 2)
const VIDRIO := Rect2(14, 0, 2, 2)
const FARO_R := Rect2(0, 2, 2, 2)
const FARO_C := Rect2(2, 2, 3, 2)
const PILOTO_V := Rect2(5, 2, 1, 2)
const PILOTO_H := Rect2(6, 2, 3, 1)
const PILOTO_R := Rect2(6, 3, 1, 1)
const INTERMITENTE := Rect2(7, 3, 1, 1)
const LED := Rect2(8, 3, 1, 1)
const LAMAS := Rect2(9, 2, 3, 2)
const PANAL := Rect2(12, 2, 2, 2)
const RADIADOR := Rect2(14, 2, 2, 2)
const BANDA_MIXTA := Rect2(0, 4, 2, 2)
const BANDA_TACOS := Rect2(2, 4, 2, 2)
const BANDA_LISA := Rect2(4, 4, 2, 2)
const MADERA := Rect2(6, 4, 2, 2)
const CUERO := Rect2(8, 4, 2, 2)
const DIAMANTE := Rect2(10, 4, 2, 2)
const OXIDO := Rect2(12, 4, 2, 2)
const MOTOR := Rect2(14, 4, 2, 2)
const PUERTA := Rect2(0, 6, 2, 2)
const ALETA := Rect2(2, 6, 2, 2)
const CORREDERA := Rect2(4, 6, 2, 2)
const ACANALADO := Rect2(6, 6, 2, 2)
const CAPO := Rect2(8, 6, 2, 2)
const PORTON := Rect2(10, 6, 2, 2)
const TECHO := Rect2(12, 6, 2, 2)
const CAPO_NERVIOS := Rect2(14, 6, 2, 2)
const CROMO_C := Rect2(10, 8, 1, 1)
const METAL := Rect2(11, 8, 1, 1)
const CARBONO := Rect2(10, 9, 1, 1)
const CORTINA := Rect2(11, 9, 1, 1)
const FLORES := Rect2(12, 8, 2, 2)
const LONA := Rect2(14, 8, 2, 2)
const ESMALTE := Rect2(15, 10, 1, 1)
const PLASTICO := Rect2(15, 11, 1, 1)
const BARQUILLO := Rect2(15, 12, 1, 1)
const CARTON := Rect2(15, 13, 1, 1)
const RAYAS := Rect2(15, 14, 1, 1)
const FUEGO := Rect2(15, 15, 1, 1)
const PINTA := Color(1, 1, 1, 0)          # chapa pintable
const LUZ := Color(1, 1, 1, 0.75)         # luces

# colores con textura propia: al usarlos en un bloque o un tubo cogen su casilla solos
const C_CRISTAL := Color(0.1, 0.14, 0.19)
const C_FARO := Color(1, 0.95, 0.75)
const C_ROJO := Color(0.75, 0.1, 0.07)
const C_CROMO := Color(0.78, 0.79, 0.8)
const C_GRIS := Color(0.36, 0.36, 0.38)
const C_INTERIOR := Color(0.16, 0.13, 0.11)
const C_OSCURO := Color(0.09, 0.1, 0.12)

var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var u := PackedVector2Array()
var ix := PackedInt32Array()
var simple := false        # malla de lejos: sin piezas pequeñas, sin cantos y con menos lados


static func dorsal(i: int) -> Rect2:
	i = posmod(i, 8)
	return Rect2(i % 4, 8 + i / 4, 1, 1)


static func pegatina(i: int) -> Rect2:
	i = posmod(i, 8)
	return Rect2(4 + (i % 2) * 2, 8.0 + (i / 2) * 0.5, 2, 0.5)


static func matricula(i: int) -> Rect2:
	return Rect2(8, 8.0 + posmod(i, 4) * 0.5, 2, 0.5)


## Cara de rueda (goma y llanta): 0 acero, 1 rally, 2 beadlock, 3 récord, 4 tractor, 5 radios, 6 balón, 7 maciza, 8 aleación, 9 camión
static func cara_rueda(i: int) -> Rect2:
	return Rect2((i % 5) * 3, 10 + (i / 5) * 3, 3, 3)


static func uv(k: Rect2, a: float, b: float) -> Vector2:
	const M := 0.03
	return Vector2((k.position.x + M + a * (k.size.x - 2.0 * M)) / 16.0, (k.position.y + M + b * (k.size.y - 2.0 * M)) / 16.0)


func vacia() -> bool:
	return ix.is_empty()


func malla() -> ArrayMesh:
	var m := ArrayMesh.new()
	if not ix.is_empty():
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, matrices())
	return m


## Las matrices sueltas: se pueden preparar en otro hilo y subirlas luego a la gráfica
func matrices() -> Array:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV] = u
	a[Mesh.ARRAY_INDEX] = ix
	return a


## La deja centrada en su propio medio y devuelve dónde estaba ese medio (para que una pieza suelta gire sobre sí misma)
func centrar() -> Vector3:
	if v.is_empty():
		return Vector3.ZERO
	var caja := AABB(v[0], Vector3.ZERO)
	for p in v:
		caja = caja.expand(p)
	var m := caja.get_center()
	for i in v.size():
		v[i] -= m
	return m


## Amortiguador con su muelle entre a (chasis) y b1 (rueda). fino = con la espiral de verdad
static func amortiguador(s: RefCounted, a: Vector3, b1: Vector3, r := 0.075, fino := false) -> void:
	t(s, a, a.lerp(b1, 0.55), r * 0.62, r * 0.62, Color(0.18, 0.18, 0.2), 8, METAL)
	t(s, a.lerp(b1, 0.5), b1, r * 0.3, r * 0.3, C_CROMO, 6)
	var col := Color(0.95, 0.55, 0.08)
	if not fino:
		for k in 5:
			var p0 := a.lerp(b1, 0.1 + k * 0.17)
			t(s, p0, p0.lerp(b1, 0.07), r * 1.15, r * 1.15, col, 8, LISA)
		return
	var eje := (b1 - a)
	var l := eje.length()
	eje /= maxf(0.001, l)
	var x := eje.cross(Vector3(0, 0, 1)).normalized()
	var z := x.cross(eje)
	var n := 40
	var pp := PackedVector3Array()
	var tt := PackedVector2Array()
	for i in n + 1:
		var u := float(i) / n
		var an := u * TAU * 5.0
		var d := x * cos(an) + z * sin(an)
		var c0 := a + eje * l * (0.08 + 0.84 * u) + d * r * 1.35
		for q in 5:
			var g := TAU * q / 4.0
			pp.push_back(c0 + (d * cos(g) + eje * sin(g)) * r * 0.36)
			tt.push_back(uv(LISA, 0.5, 0.5))
	var am := float(n / 2) / n * TAU * 5.0
	var gm := TAU * 2.0 / 4.0
	s.piel(pp, tt, 5, n + 1, col, (x * cos(am) + z * sin(am)) * cos(gm) + eje * sin(gm))


## Copia otra malla aquí dentro, movida
func suma(o: RefCounted, t: Transform3D) -> void:
	var b := v.size()
	v.append_array(t * (o.v as PackedVector3Array))
	if t.basis == Basis():
		n.append_array(o.n)
	else:
		n.append_array(Transform3D(t.basis.orthonormalized(), Vector3.ZERO) * (o.n as PackedVector3Array))
	c.append_array(o.c)
	u.append_array(o.u)
	var oi: PackedInt32Array = o.ix
	var k := ix.size()
	ix.resize(k + oi.size())
	for i in oi.size():
		ix[k + i] = oi[i] + b


## Cuadrilátero plano. a = abajo izquierda, b = abajo derecha, d = arriba derecha, e = arriba izquierda (visto desde fuera)
func cuad(a: Vector3, b: Vector3, d: Vector3, e: Vector3, col: Color, k: Rect2, fuera: Vector3) -> void:
	var nn := (b - a).cross(e - a)
	if nn.length_squared() < 1e-12:
		nn = (d - a).cross(e - b)
	nn = nn.normalized()
	var gira := nn.dot(fuera) < 0.0
	if gira:
		nn = -nn
	var i := v.size()
	v.push_back(a); v.push_back(b); v.push_back(d); v.push_back(e)
	n.push_back(nn); n.push_back(nn); n.push_back(nn); n.push_back(nn)
	c.push_back(col); c.push_back(col); c.push_back(col); c.push_back(col)
	u.push_back(uv(k, 0, 1)); u.push_back(uv(k, 1, 1)); u.push_back(uv(k, 1, 0)); u.push_back(uv(k, 0, 0))
	# Godot: cara frontal en sentido horario vista desde fuera
	if gira:
		ix.push_back(i); ix.push_back(i + 1); ix.push_back(i + 2); ix.push_back(i); ix.push_back(i + 2); ix.push_back(i + 3)
	else:
		ix.push_back(i); ix.push_back(i + 2); ix.push_back(i + 1); ix.push_back(i); ix.push_back(i + 3); ix.push_back(i + 2)


func trian(a: Vector3, b: Vector3, d: Vector3, col: Color, k: Rect2, fuera: Vector3) -> void:
	var nn := (b - a).cross(d - a).normalized()
	var gira := nn.dot(fuera) < 0.0
	if gira:
		nn = -nn
	var i := v.size()
	v.push_back(a); v.push_back(b); v.push_back(d)
	n.push_back(nn); n.push_back(nn); n.push_back(nn)
	c.push_back(col); c.push_back(col); c.push_back(col)
	u.push_back(uv(k, 0, 1)); u.push_back(uv(k, 1, 1)); u.push_back(uv(k, 0.5, 0))
	if gira:
		ix.push_back(i); ix.push_back(i + 1); ix.push_back(i + 2)
	else:
		ix.push_back(i); ix.push_back(i + 2); ix.push_back(i + 1)


## Superficie curva: rejilla de nu x nv puntos (fila a fila) con normales suaves. fuera = hacia dónde mira por fuera
## (se comprueba en el centro). uvs ya calculadas. col = color igual para todos.
func piel(p: PackedVector3Array, t: PackedVector2Array, nu: int, nv: int, col: Color, fuera: Vector3) -> int:
	var base := v.size()
	var medio := (nv / 2) * nu + nu / 2
	var signo := 0.0
	var nm := PackedVector3Array()
	nm.resize(nu * nv)
	for j in nv:
		var j0 := maxi(0, j - 1) * nu
		var j1 := mini(nv - 1, j + 1) * nu
		for i in nu:
			var du := p[j * nu + mini(nu - 1, i + 1)] - p[j * nu + maxi(0, i - 1)]
			var dv := p[j1 + i] - p[j0 + i]
			var q := du.cross(dv)
			var l := q.length()
			nm[j * nu + i] = q / l if l > 1e-9 else Vector3.ZERO
	for k in [medio, 0, nu * nv - 1, nu - 1]:
		var d := nm[k].dot(fuera)
		if absf(d) > 0.05:
			signo = signf(d)
			break
	if signo == 0.0:
		signo = 1.0
	for k in nu * nv:
		nm[k] = nm[k] * signo if nm[k] != Vector3.ZERO else fuera.normalized()
	v.append_array(p)
	n.append_array(nm)
	u.append_array(t)
	var cc := PackedColorArray()
	cc.resize(nu * nv)
	cc.fill(col)
	c.append_array(cc)
	for j in nv - 1:
		for i in nu - 1:
			var a := base + j * nu + i
			var b := a + 1
			var d := a + nu + 1
			var e := a + nu
			if signo > 0.0:
				ix.push_back(a); ix.push_back(d); ix.push_back(b); ix.push_back(a); ix.push_back(e); ix.push_back(d)
			else:
				ix.push_back(a); ix.push_back(b); ix.push_back(d); ix.push_back(a); ix.push_back(d); ix.push_back(e)
	return base


# ------------------------------------------------------------------ piezas sueltas (mismas órdenes que las de siempre)

static func _parece(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) < 0.004 and absf(a.g - b.g) < 0.004 and absf(a.b - b.b) < 0.004


## Casilla y tinte que le tocan a un color: [casilla, color]
static func material_de(col: Color) -> Array:
	if col.a < 0.5:
		return [LISA, col]
	if _parece(col, C_CRISTAL):
		return [VIDRIO, Color.WHITE]
	if _parece(col, C_FARO):
		return [FARO_C, LUZ]
	if _parece(col, C_ROJO):
		return [PILOTO_H, LUZ]
	if _parece(col, C_CROMO):
		return [CROMO_C, Color.WHITE]
	if _parece(col, C_GRIS):
		return [METAL, Color(0.5, 0.5, 0.53)]
	if _parece(col, C_INTERIOR):
		return [CUERO, Color(0.26, 0.2, 0.16)]
	if _parece(col, C_OSCURO):
		return [PLASTICO, Color(0.1, 0.105, 0.115)]
	var luma := col.get_luminance()
	var sat := maxf(col.r, maxf(col.g, col.b)) - minf(col.r, minf(col.g, col.b))
	if luma < 0.13 and sat < 0.05:
		return [PLASTICO, col]
	if sat < 0.06 and luma > 0.3 and luma < 0.82:
		return [METAL, col * 1.1]
	return [LISA, col]


static func _tono(col: Color, k: float) -> Color:
	return Color(minf(1.0, col.r * k), minf(1.0, col.g * k), minf(1.0, col.b * k), col.a)


## Bloque con el techo encogido (sf delante, sb detrás, ss lados). Los que no son finos llevan los cantos redondeados.
static func b(s: RefCounted, c0: Vector3, t: Vector3, col: Color, sf := 0.0, sb := 0.0, ss := 0.0, pintar := false, casilla := Rect2()) -> void:
	var m := material_de(PINTA if pintar else col)
	var k: Rect2 = m[0]
	var cc: Color = m[1]
	if casilla.size.x > 0.0:
		k = casilla
		if not pintar:
			cc = col
	var mx := maxf(t.x, maxf(t.y, t.z))
	if s.simple and (mx < 0.22 or t.x * t.y + t.y * t.z + t.x * t.z < 0.03):
		return
	var hx := t.x * 0.5
	var hy := t.y * 0.5
	var hz := t.z * 0.5
	var b0 := c0 + Vector3(-hx, -hy, -hz)
	var b1 := c0 + Vector3(hx, -hy, -hz)
	var b2 := c0 + Vector3(hx, -hy, hz)
	var b3 := c0 + Vector3(-hx, -hy, hz)
	var t0 := c0 + Vector3(-hx + ss, hy, -hz + sb)
	var t1 := c0 + Vector3(hx - ss, hy, -hz + sb)
	var t2 := c0 + Vector3(hx - ss, hy, hz - sf)
	var t3 := c0 + Vector3(-hx + ss, hy, hz - sf)
	var mn := minf(t.x, minf(t.y, t.z))
	if s.simple or mn < 0.1 or casilla.size.x > 0.0 or k == VIDRIO or k == FARO_C or k == PILOTO_H:
		if k == LISA and mn > 0.05:
			k = PANEL
		s._caras([b0, b1, b2, b3, t0, t1, t2, t3], cc, k, c0)
	else:
		s._canto([b0, b1, b2, b3, t0, t1, t2, t3], clampf(mn * 0.14, 0.012, 0.09), cc, k, c0)


func _caras(p: Array, col: Color, k: Rect2, c0: Vector3) -> void:
	for f in [[3, 2, 6, 7, 0.96], [1, 0, 4, 5, 0.88], [2, 1, 5, 6, 0.98], [0, 3, 7, 4, 0.92], [7, 6, 5, 4, 1.0], [0, 1, 2, 3, 0.5]]:
		var a: Vector3 = p[f[0]]
		var b1: Vector3 = p[f[1]]
		var d: Vector3 = p[f[2]]
		var e: Vector3 = p[f[3]]
		cuad(a, b1, d, e, _tono(col, f[4]) if col.a != 0.75 else col, k, (a + b1 + d + e) * 0.25 - c0)


## Caja con los cantos matados: 24 vértices y 44 triángulos; las normales se funden en el canto y parece redonda
func _canto(p: Array, ch: float, col: Color, k: Rect2, c0: Vector3) -> void:
	var i0 := v.size()
	var caras := [[3, 2, 6, 7, 0.96], [1, 0, 4, 5, 0.88], [2, 1, 5, 6, 0.98], [0, 3, 7, 4, 0.92], [7, 6, 5, 4, 1.0], [0, 1, 2, 3, 0.55]]
	var de := []          # de[esquina] = {cara: índice de vértice}
	for q in 8:
		de.append({})
	var nor: Array = []
	for f in 6:
		var F: Array = caras[f]
		var a: Vector3 = p[F[0]]
		var b1: Vector3 = p[F[1]]
		var d: Vector3 = p[F[2]]
		var e: Vector3 = p[F[3]]
		var nn := (d - a).cross(e - b1).normalized()
		if nn.dot((a + b1 + d + e) * 0.25 - c0) < 0.0:
			nn = -nn
		nor.append(nn)
		var tc := _tono(col, F[4])
		var vs := [a, b1, d, e]
		var tt := [uv(k, 0, 1), uv(k, 1, 1), uv(k, 1, 0), uv(k, 0, 0)]
		for j in 4:
			var q: Vector3 = vs[j]
			var e1: Vector3 = vs[(j + 1) % 4] - q
			var e2: Vector3 = vs[(j + 3) % 4] - q
			var l1 := e1.length()
			var l2 := e2.length()
			if l1 > 1e-4:
				q += e1 / l1 * minf(ch, l1 * 0.3)
			if l2 > 1e-4:
				q += e2 / l2 * minf(ch, l2 * 0.3)
			de[F[j]][f] = v.size()
			v.push_back(q)
			n.push_back(nn)
			c.push_back(tc)
			u.push_back(tt[j])
		_tri_ix(i0 + f * 4, i0 + f * 4 + 1, i0 + f * 4 + 2, nn)
		_tri_ix(i0 + f * 4, i0 + f * 4 + 2, i0 + f * 4 + 3, nn)
	# cantos (12 aristas): cada una con sus dos caras
	for ar in [[0, 1, 1, 5], [1, 2, 2, 5], [2, 3, 0, 5], [3, 0, 3, 5], [4, 5, 1, 4], [5, 6, 2, 4], [6, 7, 0, 4], [7, 4, 3, 4], [0, 4, 1, 3], [1, 5, 1, 2], [2, 6, 0, 2], [3, 7, 0, 3]]:
		var f1: int = ar[2]
		var f2: int = ar[3]
		var va: int = de[ar[0]][f1]
		var vb: int = de[ar[1]][f1]
		var vc: int = de[ar[1]][f2]
		var vd: int = de[ar[0]][f2]
		var fu: Vector3 = nor[f1] + nor[f2]
		_tri_ix(va, vb, vc, fu)
		_tri_ix(va, vc, vd, fu)
	for q in 8:
		var fs: Array = de[q].values()
		_tri_ix(fs[0], fs[1], fs[2], (p[q] as Vector3) - c0)


func _tri_ix(a: int, b1: int, d: int, fuera: Vector3) -> void:
	if (v[b1] - v[a]).cross(v[d] - v[a]).dot(fuera) < 0.0:
		ix.push_back(a); ix.push_back(b1); ix.push_back(d)
	else:
		ix.push_back(a); ix.push_back(d); ix.push_back(b1)


## Bloque pintable (chapa del coche)
static func p(s: RefCounted, c0: Vector3, t: Vector3, sf := 0.0, sb := 0.0, ss := 0.0, casilla := Rect2()) -> void:
	b(s, c0, t, Color.WHITE, sf, sb, ss, true, casilla)


## Caja orientada: centro y medios ejes
static func co(s: RefCounted, c0: Vector3, ex: Vector3, ey: Vector3, ez: Vector3, col: Color, casilla := Rect2()) -> void:
	if s.simple and maxf(ex.length(), maxf(ey.length(), ez.length())) < 0.11:
		return
	var m := material_de(col)
	var k: Rect2 = m[0]
	var cc: Color = m[1]
	if casilla.size.x > 0.0:
		k = casilla
		cc = col
	elif k == LISA:
		k = PANEL
	s._caras([c0 - ex - ey - ez, c0 + ex - ey - ez, c0 + ex - ey + ez, c0 - ex - ey + ez, c0 - ex + ey - ez, c0 + ex + ey - ez, c0 + ex + ey + ez, c0 - ex + ey + ez], cc, k, c0)


## Tubo redondo entre a y b (radios ra y rb) con tapas. Los faros y pilotos cogen su cristal en la tapa.
static func t(s: RefCounted, a: Vector3, b1: Vector3, ra: float, rb: float, col: Color, lados := 0, casilla := Rect2(), tapa := Rect2()) -> void:
	var m := material_de(col)
	var k: Rect2 = m[0]
	var cc: Color = m[1]
	if casilla.size.x > 0.0:
		k = casilla
		cc = col
	var kt := k
	if tapa.size.x > 0.0:
		kt = tapa
	elif k == FARO_C:
		kt = FARO_R
	elif k == PILOTO_H:
		kt = PILOTO_R
	var ct := cc
	if kt == FARO_R or kt == PILOTO_R:
		k = METAL
		cc = Color(0.7, 0.7, 0.72)
	var rm := maxf(ra, rb)
	if lados <= 0:
		lados = 6 if rm < 0.07 else (10 if rm < 0.25 else (14 if rm < 0.7 else 18))
	if s.simple:
		if rm < 0.045:
			return
		lados = mini(lados, 6 if rm < 0.3 else 10)
	if tapa.size.x == 3.0:
		cc = _tono(col, 0.4)        # rueda de rodadura: el canto oscuro, la cara con su llanta
	s._cilindro(a, b1, ra, rb, lados, cc, k, ct, kt)


func _cilindro(a: Vector3, b1: Vector3, ra: float, rb: float, lados: int, col: Color, k: Rect2, ct: Color, kt: Rect2) -> void:
	var eje := (b1 - a)
	var l := eje.length()
	if l < 1e-5:
		return
	eje /= l
	var arr := Vector3.UP if absf(eje.y) < 0.9 else Vector3(0, 0, 1)
	var x := arr.cross(eje).normalized()          # derecha mirando de frente a la tapa b
	var y := eje.cross(x)
	var i0 := v.size()
	var inc := (ra - rb) / l
	for i in lados + 1:
		var an := TAU * i / lados
		var d := x * cos(an) + y * sin(an)
		var nn := (d + eje * inc).normalized()
		var som := 0.82 + 0.18 * nn.y if col.a > 0.5 else 0.88 + 0.12 * nn.y
		var cc := _tono(col, som)
		v.push_back(a + d * ra); v.push_back(b1 + d * rb)
		n.push_back(nn); n.push_back(nn)
		c.push_back(cc); c.push_back(cc)
		# la casilla da media vuelta y vuelve, para que no se note la costura
		var uu := absf(fposmod(float(i) / lados * 2.0, 2.0) - 1.0)
		if k == CROMO_C:
			# el cromo refleja cielo arriba y suelo abajo; en los tubos de pie, una banda clara a cada lado
			var cr := 0.5 - 0.48 * nn.y if absf(eje.y) < 0.7 else 0.21 + 0.21 * cos(an * 2.0)
			u.push_back(uv(k, 0.2, cr)); u.push_back(uv(k, 0.8, cr))
		else:
			u.push_back(uv(k, uu, 1)); u.push_back(uv(k, uu, 0))
	for i in lados:
		var q := i0 + i * 2
		ix.push_back(q); ix.push_back(q + 1); ix.push_back(q + 2)
		ix.push_back(q + 1); ix.push_back(q + 3); ix.push_back(q + 2)
	for fin in 2:
		var r := ra if fin == 0 else rb
		if r < 0.012:
			continue
		var cen := a if fin == 0 else b1
		var nn := -eje if fin == 0 else eje
		var tc := _tono(ct, 0.85) if ct.a > 0.9 else ct
		var j0 := v.size()
		v.push_back(cen); n.push_back(nn); c.push_back(tc); u.push_back(uv(kt, 0.5, 0.5))
		for i in lados:
			var an := TAU * i / lados
			var d := x * cos(an) + y * sin(an)
			v.push_back(cen + d * r); n.push_back(nn); c.push_back(tc)
			u.push_back(uv(kt, 0.5 + 0.5 * cos(an) * (1.0 if fin == 1 else -1.0), 0.5 - 0.5 * sin(an)))
		for i in lados:
			var p1 := j0 + 1 + i
			var p2 := j0 + 1 + (i + 1) % lados
			if fin == 1:
				ix.push_back(j0); ix.push_back(p2); ix.push_back(p1)
			else:
				ix.push_back(j0); ix.push_back(p1); ix.push_back(p2)


## Bola (casco, bombona, bola de demolición…), con escala por eje
static func bola(s: RefCounted, c0: Vector3, r: Vector3, col: Color, lados := 10, casilla := Rect2()) -> void:
	var m := material_de(col)
	var k: Rect2 = casilla if casilla.size.x > 0.0 else m[0]
	var cc: Color = col if casilla.size.x > 0.0 else m[1]
	if s.simple:
		lados = mini(lados, 6)
	var an := maxi(4, lados / 2 + 1)
	var pp := PackedVector3Array()
	var tt := PackedVector2Array()
	for j in an:
		var a := PI * j / (an - 1)
		for i in lados + 1:
			var g := TAU * i / lados
			pp.push_back(c0 + Vector3(sin(a) * cos(g) * r.x, cos(a) * r.y, sin(a) * sin(g) * r.z))
			tt.push_back(uv(k, absf(fposmod(float(i) / lados * 2.0, 2.0) - 1.0), float(j) / (an - 1)))
	var base: int = s.v.size()
	s.piel(pp, tt, lados + 1, an, cc, (pp[(an / 2) * (lados + 1) + (lados + 1) / 2] - c0).normalized())
	# normales exactas (los polos y la costura salían con marca)
	for i in pp.size():
		var d := (pp[i] - c0) / (r * r)
		s.n[base + i] = d.normalized()


## Caja redondeada: esquinas verticales en curva y techo con el canto redondo. Para autobuses, camiones, neveras…
## casillas: [lado, frente, atrás, techo]
static func redonda(s: RefCounted, c0: Vector3, t0: Vector3, rad: float, col: Color, casillas := [], sf := 0.0, sb := 0.0, seg := 2) -> void:
	var m := material_de(col)
	var k0: Rect2 = m[0]
	var cc: Color = m[1]
	if not casillas.is_empty() and col.a > 0.5:
		cc = col
	var kk: Array = casillas if not casillas.is_empty() else [k0, k0, k0, k0]
	var hx := t0.x * 0.5
	var hz := t0.z * 0.5
	var y0 := c0.y - t0.y * 0.5
	var y1 := c0.y + t0.y * 0.5
	rad = minf(rad, minf(hx, hz) * 0.95)
	var rt := minf(rad * 0.8, t0.y * 0.4)
	# filas de alto: [y, encogido]
	var filas := [[y0, 0.0], [y1 - rt, 0.0], [y1 - rt * 0.3, rt * 0.3], [y1, rt]]
	var punto := func(x: float, z: float, y: float, enc: float) -> Vector3:
		var ky := (y - y0) / maxf(0.01, y1 - y0)
		return Vector3(c0.x + signf(x) * maxf(0.0, absf(x) - enc), y, c0.z + signf(z) * maxf(0.0, absf(z) - enc) - (sf * ky * maxf(0.0, z / hz) - sb * ky * maxf(0.0, -z / hz)))
	var bordes := [[[], [], [], []], [[], [], [], []]]      # contorno de abajo y de arriba, cara a cara
	# cuatro caras, cada una de esquina a esquina con su parte de curva
	for f in 4:
		var dirn: Vector3 = [Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, 0, -1)][f]
		var der: Vector3 = [Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)][f]
		var hd := hx if f % 2 == 0 else hz          # distancia de la cara al centro
		var ha := hz if f % 2 == 0 else hx          # medio ancho de la cara
		var k: Rect2 = kk[0] if f % 2 == 0 else (kk[1] if f == 1 else kk[2])
		var col_pts: Array = []       # [desplazamiento lateral, distancia]
		for i in seg + 1:
			var a := PI * 0.25 * (1.0 - float(i) / seg)
			col_pts.append([-(ha - rad) - rad * sin(a), hd - rad + rad * cos(a)])
		for i in seg + 1:
			var a := PI * 0.25 * float(i) / seg
			col_pts.append([(ha - rad) + rad * sin(a), hd - rad + rad * cos(a)])
		var nu := col_pts.size()
		var pp := PackedVector3Array()
		var tt := PackedVector2Array()
		for fl in filas:
			for q in col_pts:
				var w: Vector3 = der * float(q[0]) + dirn * float(q[1])
				pp.push_back(punto.call(w.x, w.z, fl[0], fl[1]))
				tt.push_back(uv(k, float(q[0]) / (2.0 * ha) + 0.5, 1.0 - (float(fl[0]) - y0) / (y1 - y0)))
		var base: int = s.v.size()
		s.piel(pp, tt, nu, filas.size(), cc, dirn)
		for i in nu - 1:
			bordes[0][f].append(pp[i])
			bordes[1][f].append(pp[(filas.size() - 1) * nu + i])
		# las esquinas comparten la normal a 45° con la cara de al lado, y el borde de arriba mira al cielo
		for j in filas.size():
			for e in [0, nu - 1]:
				var d := (dirn + der * (-1.0 if e == 0 else 1.0)).normalized()
				s.n[base + j * nu + e] = d
		for i in nu:
			s.n[base + 3 * nu + i] = (s.n[base + 3 * nu + i] * 0.3 + Vector3.UP).normalized()
			s.n[base + 2 * nu + i] = (s.n[base + 2 * nu + i] + Vector3.UP * 0.8).normalized()
			s.c[base + i] = _tono(cc, 0.72)
	# techo y suelo
	for q in 2:
		var yy := y1 if q == 0 else y0
		var enc := rt if q == 0 else 0.0
		# el mismo contorno que los costados: ni asoman esquinas ni quedan huecos en la curva
		var n := Vector3.UP if q == 0 else Vector3.DOWN
		var cq := cc if q == 0 else _tono(cc, 0.4)
		var i0: int = s.v.size()
		var borde: Array = bordes[1 if q == 0 else 0]
		var tot := 0
		for f in [0, 3, 2, 1]:
			for p: Vector3 in borde[f]:
				s.v.push_back(p)
				s.n.push_back(n)
				s.c.push_back(cq)
				s.u.push_back(uv(kk[3], (p.x - c0.x) / (2.0 * hx) + 0.5, 0.5 - (p.z - c0.z) / (2.0 * hz)))
				tot += 1
		for i in tot - 2:
			s._tri_ix(i0, i0 + 1 + i, i0 + 2 + i, n)


## Tira doblada (parachoques, faldones): recorrido en planta y perfil [hacia fuera, alto]
static func tira(s: RefCounted, camino: PackedVector3Array, perfil: Array, col: Color, k: Rect2, centro: Vector3) -> void:
	var nu := camino.size()
	var pp := PackedVector3Array()
	var tt := PackedVector2Array()
	var fu: Array = []
	for i in nu:
		var d := camino[mini(nu - 1, i + 1)] - camino[maxi(0, i - 1)]
		var f := Vector3(d.z, 0, -d.x).normalized()
		if f.dot(camino[i] - centro) < 0.0:
			f = -f
		fu.append(f)
	for j in perfil.size():
		for i in nu:
			pp.push_back(camino[i] + (fu[i] as Vector3) * float(perfil[j][0]) + Vector3(0, float(perfil[j][1]), 0))
			tt.push_back(uv(k, float(i) / (nu - 1), float(j) / (perfil.size() - 1)))
	s.piel(pp, tt, nu, perfil.size(), col, camino[nu / 2] - centro)


## Rueda parada (repuestos, remolques): banda, hombros y las dos caras con su llanta
static func rueda(s: RefCounted, c0: Vector3, eje: Vector3, r: float, ancho: float, cara := 0, banda := BANDA_MIXTA, lados := 14) -> void:
	eje = eje.normalized()
	if s.simple:
		t(s, c0 - eje * ancho * 0.5, c0 + eje * ancho * 0.5, r, r, Color(0.35, 0.35, 0.35), 8, BANDA_LISA, cara_rueda(cara))
		return
	var arr := Vector3.UP if absf(eje.y) < 0.9 else Vector3(0, 0, 1)
	var x := arr.cross(eje).normalized()
	var y := eje.cross(x)
	var filas := [[-0.5, 0.86], [-0.42, 0.98], [0.42, 0.98], [0.5, 0.86]]
	var pp := PackedVector3Array()
	var tt := PackedVector2Array()
	for fl in filas:
		for i in lados + 1:
			var an := TAU * i / lados
			var d := x * cos(an) + y * sin(an)
			pp.push_back(c0 + eje * (float(fl[0]) * ancho) + d * r * float(fl[1]))
			tt.push_back(uv(banda, float(fl[0]) + 0.5, absf(fposmod(float(i) / lados * 4.0, 2.0) - 1.0)))
	# hacia dónde mira el punto del medio (con esto se decide el lado bueno: antes salían del revés)
	var am := TAU * float((lados + 1) / 2) / lados
	s.piel(pp, tt, lados + 1, 4, Color.WHITE, x * cos(am) + y * sin(am))
	var k := cara_rueda(cara)
	for lado in [-1.0, 1.0]:
		var nn = eje * lado
		var i0: int = s.v.size()
		for an_r in [[0.86, 0.5], [0.6, 0.46], [0.56, 0.3], [0.0, 0.3]]:
			for i in lados + 1:
				var an := TAU * i / lados
				var d := x * cos(an) + y * sin(an)
				s.v.push_back(c0 + nn * (float(an_r[1]) * ancho) + d * r * float(an_r[0]))
				s.n.push_back((nn + d * 0.25 * (1.0 if float(an_r[0]) > 0.58 else -0.4)).normalized())
				s.c.push_back(Color.WHITE)
				s.u.push_back(uv(k, 0.5 + 0.5 * cos(an) * float(an_r[0]) * lado, 0.5 - 0.5 * sin(an) * float(an_r[0])))
		for j in 3:
			for i in lados:
				var a: int = i0 + j * (lados + 1) + i
				var e := a + lados + 1
				if lado > 0.0:
					s.ix.append_array(PackedInt32Array([a, e, a + 1, a + 1, e, e + 1]))
				else:
					s.ix.append_array(PackedInt32Array([a, a + 1, e, a + 1, e + 1, e]))


## Oruga: cadena que rodea un perfil cerrado de puntos [z, y] (en orden), con zapatas y flancos
static func oruga(s: RefCounted, x: float, ancho: float, perfil: Array, zapata := 0.0) -> void:
	var cen := Vector3.ZERO
	for q in perfil:
		cen += Vector3(x, q[1], q[0])
	cen /= perfil.size()
	var h := ancho * 0.5
	for i in perfil.size():
		var a := Vector3(x, perfil[i][1], perfil[i][0])
		var b1 := Vector3(x, perfil[(i + 1) % perfil.size()][1], perfil[(i + 1) % perfil.size()][0])
		var l := a.distance_to(b1)
		var fu := (b1 - a).cross(Vector3.RIGHT).normalized()
		if fu.dot((a + b1) * 0.5 - cen) < 0.0:
			fu = -fu
		var n0 := maxi(1, int(round(l / 0.75)))
		for k in n0:
			var p0 := a.lerp(b1, float(k) / n0)
			var p1 := a.lerp(b1, float(k + 1) / n0)
			s.cuad(p0 - Vector3(h, 0, 0), p0 + Vector3(h, 0, 0), p1 + Vector3(h, 0, 0), p1 - Vector3(h, 0, 0), Color(1.0, 1.0, 1.0), BANDA_TACOS, fu)
		if zapata > 0.0 and not s.simple:
			var nz := maxi(1, int(l / 0.34))
			for k in nz:
				var pz := a.lerp(b1, (k + 0.5) / nz)
				co(s, pz + fu * zapata * 0.4, Vector3(h * 1.04, 0, 0), (b1 - a) / l * 0.05, fu * zapata * 0.5, Color(0.5, 0.5, 0.52), METAL)
		for lado in [-1.0, 1.0]:
			s.trian(cen + Vector3(h * lado, 0, 0), a + Vector3(h * lado, 0, 0), b1 + Vector3(h * lado, 0, 0), Color(0.13, 0.13, 0.13), PLASTICO, Vector3(lado, 0, 0))


## Perfil de oruga con las puntas redondas entre z0 y z1, de alto 2r
static func perfil_oruga(z0: float, z1: float, r: float, seg := 5) -> Array:
	var p := []
	for i in seg + 1:
		var a := PI * 0.5 + PI * i / seg
		p.append([z0 + r + cos(a) * r, r + sin(a) * r])
	for i in seg + 1:
		var a := -PI * 0.5 + PI * i / seg
		p.append([z1 - r + cos(a) * r, r + sin(a) * r])
	return p


## Piloto con casco: hombros, brazos al volante y cabeza. c0 = asiento
static func piloto(s: RefCounted, c0: Vector3, mono := Color(0.16, 0.2, 0.42), casco := Color(0.92, 0.92, 0.9)) -> void:
	b(s, c0 + Vector3(0, 0.28, 0), Vector3(0.46, 0.55, 0.26), mono, 0.03, 0.03, 0.05)
	for lado in [-1.0, 1.0]:
		t(s, c0 + Vector3(lado * 0.22, 0.45, 0.04), c0 + Vector3(lado * 0.17, 0.3, 0.42), 0.065, 0.05, mono)
	bola(s, c0 + Vector3(0, 0.7, 0), Vector3(0.155, 0.17, 0.17), casco, 10)
	b(s, c0 + Vector3(0, 0.71, 0.13), Vector3(0.22, 0.09, 0.08), Color(0.04, 0.05, 0.08))
	t(s, c0 + Vector3(0, 0.28, 0.44), c0 + Vector3(0, 0.3, 0.46), 0.17, 0.17, Color(0.05, 0.05, 0.05), 12)
