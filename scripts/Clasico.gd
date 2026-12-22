extends RefCounted
## Berlina de los años 30: capó largo y estrecho, radiador en arco, cabina alta y redonda por detrás, aletas
## separadas con estribo, repuestos metidos en las aletas, baúl con correas y ruedas de radios.
## Z hacia delante, y = 0 el suelo.

const M := preload("res://scripts/Malla.gd")
const PINTA := Color(1, 1, 1, 0)
const NEGRO := Color(0.1, 0.1, 0.12)
const GOMA := Color(0.13, 0.13, 0.13)
const CREMA := Color(0.95, 0.86, 0.62)
const ACERO := Color(0.8, 0.81, 0.83)
const R := 0.43
const ZD := 1.42            # eje delantero
const ZT := -1.4            # eje trasero
const TALLE := 1.17         # altura de la moldura


## Superficie de revolución alrededor de un eje: perfil = [[avance, radio, normal hacia fuera?]...]
static func _torno(s: RefCounted, c: Vector3, eje: Vector3, perfil: Array, lados: int, col: Color, k: Rect2, vueltas := 6.0) -> void:
	eje = eje.normalized()
	var arr := Vector3.UP if absf(eje.y) < 0.9 else Vector3(0, 0, 1)
	var x := arr.cross(eje).normalized()
	var y := eje.cross(x)
	var pp := PackedVector3Array()
	var tt := PackedVector2Array()
	for j in perfil.size():
		for i in lados + 1:
			var a := TAU * i / lados
			pp.push_back(c + eje * float(perfil[j][0]) + (x * cos(a) + y * sin(a)) * float(perfil[j][1]))
			tt.push_back(M.uv(k, float(j) / (perfil.size() - 1), absf(fposmod(float(i) / lados * vueltas, 2.0) - 1.0)))
	var a_m := TAU * float((lados + 1) / 2) / lados
	s.piel(pp, tt, lados + 1, perfil.size(), col, x * cos(a_m) + y * sin(a_m))


## Rueda de radios de alambre cruzados, llanta y tambor crema y tapacubos cromado
## fuera = 1 o -1: solo se ve por ese lado (repuestos); 0: por los dos
static func rueda(s: RefCounted, c: Vector3, eje: Vector3, r: float, ancho: float, lados := 20, fuera := 0.0) -> void:
	eje = eje.normalized()
	if s.simple:
		M.t(s, c - eje * ancho * 0.5, c + eje * ancho * 0.5, r, r, Color(0.35, 0.35, 0.35), 10, M.BANDA_LISA, M.cara_rueda(5))
		return
	var h := ancho * 0.5
	# neumático: banda y hombros redondos, y el flanco de cada lado hasta la llanta
	_torno(s, c, eje, [[-h, r * 0.86], [-h * 0.86, r * 0.96], [-h * 0.55, r], [h * 0.55, r], [h * 0.86, r * 0.96], [h, r * 0.86]], lados, Color.WHITE, M.BANDA_MIXTA, 8.0)
	var arr := Vector3.UP if absf(eje.y) < 0.9 else Vector3(0, 0, 1)
	var x := arr.cross(eje).normalized()
	var y := eje.cross(x)
	for lado in ([-1.0, 1.0] if fuera == 0.0 else [fuera]):
		var n: Vector3 = eje * lado
		for q in [[0.86, 1.0, 0.7, 0.86, GOMA], [0.7, 0.86, 0.6, 0.62, CREMA]]:
			for i in lados:
				var a := TAU * i / lados
				var b := TAU * (i + 1) / lados
				var da := x * cos(a) + y * sin(a)
				var db := x * cos(b) + y * sin(b)
				s.cuad(c + n * h * float(q[1]) + da * r * float(q[0]), c + n * h * float(q[1]) + db * r * float(q[0]),
					c + n * h * float(q[3]) + db * r * float(q[2]), c + n * h * float(q[3]) + da * r * float(q[2]), q[4], M.LISA, n + da * (0.2 if q[4] == GOMA else -0.4))
		# el aro por dentro: se ve entre los radios
		for i in lados:
			var a := TAU * i / lados
			var b := TAU * (i + 1) / lados
			var da := (x * cos(a) + y * sin(a)) * r * 0.6
			var db := (x * cos(b) + y * sin(b)) * r * 0.6
			s.cuad(c + n * h * 0.62 + da, c + n * h * 0.62 + db, c + db, c + da, CREMA.darkened(0.25), M.LISA, -(da + db))
		# radios: van del tambor a la llanta cruzándose de dos en dos
		var nr := 10 if lados > 16 else 8
		for i in nr:
			for sg in [-1.0, 1.0]:
				var a := TAU * i / nr
				var b = a + sg * 0.42
				_radio(s, c + n * h * 0.72 + (x * cos(a) + y * sin(a)) * r * 0.22, c + n * h * 0.3 + (x * cos(b) + y * sin(b)) * r * 0.64, r * 0.019, n)
		M.t(s, c, c + n * h * 0.8, r * 0.33, r * 0.25, CREMA, 12, M.LISA)
		M.t(s, c + n * h * 0.8, c + n * h * 1.05, r * 0.17, r * 0.14, M.C_CROMO, 12)
		M.t(s, c + n * h * 1.05, c + n * h * 1.07, r * 0.085, r * 0.085, NEGRO, 8)


## Un radio: alambre de tres caras sin tapas (6 triángulos)
static func _radio(s: RefCounted, a: Vector3, b: Vector3, g: float, n: Vector3) -> void:
	var d := (b - a).normalized()
	var u := d.cross(n).normalized()
	var v := u.cross(d)
	var p := []
	for k in 3:
		var an := PI * 0.5 + TAU * k / 3.0
		p.append(u * cos(an) * g + v * sin(an) * g)
	for k in 3:
		var q0: Vector3 = p[k]
		var q1: Vector3 = p[(k + 1) % 3]
		s.cuad(a + q0, a + q1, b + q1, b + q0, CREMA, M.LISA, q0 + q1)


## Placa con esquinas redondas (ventanillas): e1 y e2 son medio ancho y medio alto
static func _placa(s: RefCounted, c: Vector3, e1: Vector3, e2: Vector3, rad: float, col: Color, k: Rect2, fuera: Vector3, seg := 3) -> void:
	var l1 := e1.length()
	var l2 := e2.length()
	var u1 := e1 / l1
	var u2 := e2 / l2
	var borde := PackedVector2Array()
	for q in [[1.0, 1.0, 0.0], [-1.0, 1.0, PI * 0.5], [-1.0, -1.0, PI], [1.0, -1.0, PI * 1.5]]:
		var rr := minf(rad, minf(l1, l2))
		for i in seg + 1:
			var a := float(q[2]) + PI * 0.5 * i / seg
			borde.push_back(Vector2(float(q[0]) * (l1 - rr) + cos(a) * rr, float(q[1]) * (l2 - rr) + sin(a) * rr))
	var i0: int = s.v.size()
	var n := fuera.normalized()
	for p in PackedVector2Array([Vector2.ZERO]) + borde:
		s.v.push_back(c + u1 * p.x + u2 * p.y)
		s.n.push_back(n)
		s.c.push_back(col)
		s.u.push_back(M.uv(k, 0.5 + 0.5 * p.x / l1, 0.5 - 0.5 * p.y / l2))
	for i in borde.size():
		s._tri_ix(i0, i0 + 1 + i, i0 + 1 + (i + 1) % borde.size(), n)


## Contorno de la cabina visto desde arriba, empezando por la esquina delantera derecha y dando la vuelta
static func _planta(w: float, zf: float, zt: float, rf: float, rt: float, det: bool) -> PackedVector2Array:
	var p := PackedVector2Array()
	var nf := 2 if det else 1
	var nt := 6 if det else 3
	p.push_back(Vector2(0.0, zf))
	for i in nf + 1:
		var a := PI * 0.5 - PI * 0.5 * i / nf
		p.push_back(Vector2(w - rf + cos(a) * rf, zf - rf + sin(a) * rf))
	for i in nt + 1:
		var a := -PI * 0.5 * i / nt
		p.push_back(Vector2(w - rt + cos(a) * rt, zt + rt + sin(a) * rt))
	var m := p.duplicate()
	p.push_back(Vector2(0.0, zt))
	for i in range(m.size() - 1, 0, -1):
		p.push_back(Vector2(-m[i].x, m[i].y))
	p.push_back(p[0])
	return p


## Aleta: camino = [[z, y]...] de delante a atrás; va de xi (contra el coche) a xo (fuera), con el borde vuelto
static func _aleta(s: RefCounted, camino: Array, lado: float, xi: float, xo: float, col: Color, det: bool) -> void:
	var an := xo - xi
	var corte := [[0.0, -0.02], [0.18, 0.02], [0.45, 0.045], [0.72, 0.035], [0.9, -0.005], [0.985, -0.055], [1.0, -0.12]] if det else [[0.0, 0.0], [0.5, 0.045], [0.95, -0.01], [1.0, -0.1]]
	var nu := corte.size()
	var nv := camino.size()
	var pp := PackedVector3Array()
	var tt := PackedVector2Array()
	for j in nv:
		# la aleta se combea hacia fuera del camino (no siempre hacia arriba)
		var a: Array = camino[maxi(0, j - 1)]
		var b: Array = camino[mini(nv - 1, j + 1)]
		var tg := Vector2(float(b[0]) - float(a[0]), float(b[1]) - float(a[1])).normalized()
		var no := Vector2(tg.y, -tg.x)
		if no.dot(Vector2(float(camino[j][0]), float(camino[j][1])) - Vector2(float(camino[nv / 2][0]), 0.3)) < 0.0:
			no = -no
		for q in corte:
			var z := float(camino[j][0]) + no.x * float(q[1])
			var y := float(camino[j][1]) + no.y * float(q[1])
			pp.push_back(Vector3(lado * (xi + an * float(q[0])), y, z))
			tt.push_back(M.uv(M.LISA, float(q[0]), float(j) / (nv - 1)))
	s.piel(pp, tt, nu, nv, col, Vector3(0, 1, 0))
	if det:
		# la misma por debajo, en negro mate
		var i0: int = s.v.size()
		for i in pp.size():
			var nn: Vector3 = s.n[i0 - pp.size() + i]
			s.v.push_back(pp[i] - nn * 0.012)
			s.n.push_back(-nn)
			s.c.push_back(Color(0.05, 0.05, 0.055))
			s.u.push_back(M.uv(M.PLASTICO, 0.5, 0.5))
		for j in nv - 1:
			for i in nu - 1:
				var a2 := i0 + j * nu + i
				s._tri_ix(a2, a2 + 1, a2 + nu, s.n[a2])
				s._tri_ix(a2 + 1, a2 + nu + 1, a2 + nu, s.n[a2])


static func cuerpo(s: RefCounted, q: Array, det: bool) -> Dictionary:
	# ---- bastidor y suelo
	M.b(s, Vector3(0, 0.46, 0.0), Vector3(1.16, 0.12, 3.9), NEGRO)
	for z in [ZD, ZT]:
		M.t(s, Vector3(-0.66, R, z), Vector3(0.66, R, z), 0.05, 0.05, NEGRO, 8)
		if det:
			for x in [-0.42, 0.42]:
				M.b(s, Vector3(x, R - 0.02, z), Vector3(0.07, 0.09, 0.9), Color(0.2, 0.2, 0.21))      # ballestas

	# ---- cabina: rebanadas desde el estribo hasta el techo
	var reb := [[0.5, 0.63, 0.62, -1.7, 0.3], [0.8, 0.665, 0.62, -1.74, 0.34], [1.08, 0.685, 0.62, -1.76, 0.36], [TALLE, 0.69, 0.62, -1.76, 0.37],
		[1.24, 0.68, 0.6, -1.73, 0.38], [1.5, 0.665, 0.53, -1.69, 0.38], [1.7, 0.645, 0.48, -1.63, 0.38], [1.79, 0.6, 0.42, -1.56, 0.38], [1.845, 0.5, 0.3, -1.42, 0.38], [1.875, 0.3, 0.08, -1.12, 0.28], [1.882, 0.02, -0.4, -0.6, 0.02]]
	if not det:
		reb = [reb[0], reb[3], reb[5], reb[7], reb[9], reb[10]]
	var pp := PackedVector3Array()
	var tt := PackedVector2Array()
	var nu := 0
	for i in reb.size():
		var b: Array = reb[i]
		var pl := _planta(b[1], b[2], b[3], minf(0.07, float(b[1]) * 0.5), minf(float(b[4]), float(b[1]) * 0.98), det)
		nu = pl.size()
		for k in nu:
			pp.push_back(Vector3(pl[k].x, b[0], pl[k].y))
			tt.push_back(M.uv(M.LISA, absf(fposmod(k * 4.0 / nu, 2.0) - 1.0), float(i) / (reb.size() - 1)))
	s.piel(pp, tt, nu, reb.size(), PINTA, Vector3(0, 0, -1))
	# moldura cromada por la cintura
	if det:
		var mo := _planta(0.7, 0.63, -1.77, 0.07, 0.38, true)
		pp = PackedVector3Array()
		tt = PackedVector2Array()
		for f in [[-0.018, 0.0], [0.0, 0.012], [0.018, 0.0]]:
			for k in mo.size():
				var d := (mo[k] - Vector2(0, -0.55)).normalized() * float(f[1])
				pp.push_back(Vector3(mo[k].x + d.x, TALLE + float(f[0]), mo[k].y + d.y))
				tt.push_back(M.uv(M.CROMO_C, 0.5, 0.5))
		s.piel(pp, tt, mo.size(), 3, ACERO, Vector3(0, 0, -1))
	# ventanillas laterales, luneta ovalada y parabrisas
	if not q.has("cristales"):
		for lado in [-1.0, 1.0]:
			for v in [[0.14, 0.24], [-0.42, 0.25], [-1.0, 0.24]]:
				var n := Vector3(lado, 0.06, 0)
				var c := Vector3(lado * 0.682, 1.455, v[0])
				var e2 := Vector3(-lado * 0.012, 0.185, 0)
				if det:
					_placa(s, c, Vector3(0, 0, -float(v[1]) - 0.022), e2 * 1.12, 0.07, NEGRO, M.LISA, n)
				_placa(s, c + Vector3(lado * 0.008, 0, 0), Vector3(0, 0, -float(v[1]) * lado), e2, 0.055, Color.WHITE, M.VENTANA, n)
		var dt := Vector3(0, 0.12, -1.0)
		if det:
			_placa(s, Vector3(0, 1.47, -1.715), Vector3(0.33, 0, 0), Vector3(0, 0.155, 0.02), 0.2, ACERO, M.CROMO_C, dt, 6)
		_placa(s, Vector3(0, 1.47, -1.726), Vector3(-0.3, 0, 0), Vector3(0, 0.128, 0.017), 0.2, Color.WHITE, M.LUNETA, dt, 6)
		var df := Vector3(0, 0.25, 1.0)
		if det:
			_placa(s, Vector3(0, 1.455, 0.556), Vector3(0.6, 0, 0), Vector3(0, 0.2, -0.05), 0.05, NEGRO, M.LISA, df)
		_placa(s, Vector3(0, 1.455, 0.568), Vector3(0.56, 0, 0), Vector3(0, 0.17, -0.042), 0.04, Color.WHITE, M.PARABRISAS, df)
	# visera del parabrisas
	M.co(s, Vector3(0, 1.7, 0.545), Vector3(0.575, 0, 0), Vector3(0, 0.01, 0.006), Vector3(0, -0.05, 0.075), PINTA)
	if det:
		# puertas: rendijas, bisagras y manillas
		for lado in [-1.0, 1.0]:
			for z in [0.42, -0.14, -0.7]:
				M.co(s, Vector3(lado * 0.683, 0.88, z), Vector3(0.012, 0, 0), Vector3(lado * 0.018, 0.3, 0), Vector3(0, 0, 0.007), Color(0.03, 0.03, 0.035), M.LISA)
			for z in [-0.06, -0.22]:
				M.b(s, Vector3(lado * 0.715, 1.09, z), Vector3(0.03, 0.022, 0.12), M.C_CROMO)
				M.t(s, Vector3(lado * 0.69, 1.09, z), Vector3(lado * 0.72, 1.09, z), 0.018, 0.018, M.C_CROMO, 8)
			for y in [0.72, 1.04]:
				for z in [0.43, -0.69]:
					M.t(s, Vector3(lado * 0.695, y - 0.03, z), Vector3(lado * 0.695, y + 0.03, z), 0.016, 0.016, NEGRO, 6)

	# ---- capó: sección en arco, más estrecho hacia el radiador
	var zc := [0.62, 1.0, 1.4, 1.78]
	var sec := [[1.0, 0.0], [1.0, 0.5], [0.99, 0.78], [0.9, 0.92], [0.68, 0.985], [0.36, 1.0], [0.0, 1.012], [-0.36, 1.0], [-0.68, 0.985], [-0.9, 0.92], [-0.99, 0.78], [-1.0, 0.5], [-1.0, 0.0]]
	if not q.has("capo"):
		pp = PackedVector3Array()
		tt = PackedVector2Array()
		for i in zc.size():
			var t: float = i / 3.0
			var w := lerpf(0.55, 0.345, t)
			var y1 := lerpf(1.2, 1.14, t)
			for k in sec:
				pp.push_back(Vector3(w * float(k[0]), lerpf(0.56, y1, float(k[1])), zc[i]))
				tt.push_back(M.uv(M.LISA, float(k[0]) * 0.5 + 0.5, t))
		s.piel(pp, tt, sec.size(), zc.size(), PINTA, Vector3(0, 1, 0))
		if det:
			M.t(s, Vector3(0, 1.217, 0.62), Vector3(0, 1.155, 1.78), 0.011, 0.011, M.C_CROMO, 6)      # bisagra central
			for lado in [-1.0, 1.0]:
				# rejillas de lamas del costado
				var c := Vector3(lado * 0.45, 0.86, 1.2)
				M.co(s, c + Vector3(lado * 0.012, 0, 0), Vector3(0.008, 0, 0), Vector3(0, 0.13, 0), Vector3(-lado * 0.072, 0, 0.4), PINTA)
				for k in 13:
					var z := -0.36 + k * 0.06
					M.co(s, c + Vector3(lado * 0.024 - lado * 0.18 * z, 0, z), Vector3(0.012, 0, 0), Vector3(0, 0.105, 0), Vector3(-lado * 0.006, 0, 0.012), Color(0.04, 0.04, 0.05), M.LISA)
	# torpedo: del capó al parabrisas
	M.co(s, Vector3(0, 1.19, 0.6), Vector3(0.56, 0, 0), Vector3(0, 0.03, 0), Vector3(0, -0.005, 0.07), PINTA)

	# ---- radiador: marco cromado en arco y rejilla de lamas verticales
	var arco := PackedVector3Array()
	arco.push_back(Vector3(0.3, 0.5, 0))
	arco.push_back(Vector3(0.33, 0.75, 0))
	for i in 9:
		var a := PI * i / 8.0
		arco.push_back(Vector3(cos(a) * 0.335, 0.99 + sin(a) * 0.19, 0))
	arco.push_back(Vector3(-0.33, 0.75, 0))
	arco.push_back(Vector3(-0.3, 0.5, 0))
	var zr := 1.84
	var ic: int = s.v.size()
	s.v.push_back(Vector3(0, 0.8, zr))
	for p in arco:
		s.v.push_back(p + Vector3(0, 0, zr))
	for i in arco.size() + 1:
		var p: Vector3 = s.v[ic + i]
		s.n.push_back(Vector3(0, 0, 1))
		s.c.push_back(Color(0.3, 0.3, 0.33))
		s.u.push_back(M.uv(M.RADIADOR, 0.5 + p.x / 0.68, clampf(1.0 - (p.y - 0.5) / 0.7, 0.0, 1.0)))
	for i in arco.size() - 1:
		s._tri_ix(ic, ic + 1 + i, ic + 2 + i, Vector3(0, 0, 1))
	for i in arco.size() - 1:
		M.t(s, arco[i] + Vector3(0, 0, zr - 0.02), arco[i + 1] + Vector3(0, 0, zr - 0.02), 0.042, 0.042, M.C_CROMO, 8 if det else 5)
	if det:
		for k in 13:
			var x := -0.27 + k * 0.045
			var yt := 0.99 + sqrt(maxf(0.0, 1.0 - pow(x / 0.335, 2.0))) * 0.17
			M.b(s, Vector3(x, (0.5 + yt) * 0.5, zr + 0.008), Vector3(0.012, yt - 0.5, 0.016), Color(0.13, 0.13, 0.15))
		# tapón con sus alitas
		M.t(s, Vector3(0, 1.2, zr - 0.03), Vector3(0, 1.25, zr - 0.03), 0.045, 0.04, M.C_CROMO, 10)
		M.bola(s, Vector3(0, 1.28, zr - 0.01), Vector3(0.025, 0.03, 0.07), M.C_CROMO, 8)
		for lado in [-1.0, 1.0]:
			M.co(s, Vector3(lado * 0.045, 1.3, zr - 0.05), Vector3(lado * 0.045, 0.03, -0.02), Vector3(0, 0.005, 0), Vector3(0, 0, 0.03), M.C_CROMO)

	# ---- aletas y estribos
	var fd := [[2.02, 0.5], [2.03, 0.64], [1.97, 0.8], [1.84, 0.92], [1.64, 0.995], [1.42, 1.01], [1.2, 0.975], [0.98, 0.88], [0.78, 0.74], [0.6, 0.58], [0.46, 0.46], [0.32, 0.41]]
	var ft := [[-0.7, 0.41], [-0.8, 0.56], [-0.9, 0.74], [-1.06, 0.9], [-1.24, 0.985], [-1.42, 1.0], [-1.62, 0.965], [-1.8, 0.86], [-1.93, 0.7], [-2.0, 0.54], [-2.02, 0.42]]
	if not det:
		fd = [fd[0], fd[2], fd[5], fd[8], fd[11]]
		ft = [ft[0], ft[2], ft[5], ft[8], ft[10]]
	for lado in [-1.0, 1.0]:
		_aleta(s, fd, lado, 0.42, 0.9, NEGRO, det)
		_aleta(s, ft, lado, 0.56, 0.9, NEGRO, det)
		# faldón que tapa el hueco entre el capó y la aleta
		if det:
			M.co(s, Vector3(lado * 0.47, 0.72, 1.4), Vector3(0.008, 0, 0), Vector3(0, 0.24, 0), Vector3(0, 0, 0.52), Color(0.05, 0.05, 0.055), M.LISA)
		M.b(s, Vector3(lado * 0.755, 0.395, -0.19), Vector3(0.29, 0.045, 1.08), Color(0.2, 0.2, 0.21), 0, 0, 0, false, M.CUERO)
		M.b(s, Vector3(lado * 0.903, 0.395, -0.19), Vector3(0.016, 0.055, 1.08), ACERO)
		M.co(s, Vector3(lado * 0.625, 0.45, -0.19), Vector3(0.01, 0, 0), Vector3(0, 0.07, 0), Vector3(0, 0, 0.54), NEGRO)
		# repuesto dentro de la aleta, con su espejo encima
		if not q.has("paragolpes") or det:
			rueda(s, Vector3(lado * 0.79, 0.86, 0.62), Vector3(1, 0, 0), 0.39, 0.17, 16, lado)
		if det:
			M.t(s, Vector3(lado * 0.79, 1.24, 0.62), Vector3(lado * 0.8, 1.36, 0.64), 0.012, 0.012, M.C_CROMO, 6)
			M.t(s, Vector3(lado * 0.8, 1.4, 0.655), Vector3(lado * 0.8, 1.4, 0.62), 0.075, 0.07, M.C_CROMO, 14)

	# ---- faros grandes sobre su barra, antinieblas y lamparitas de aleta
	for lado in [-1.0, 1.0]:
		var c := Vector3(lado * 0.44, 1.0, 1.86)
		M.t(s, c - Vector3(0, 0, 0.2), c - Vector3(0, 0, 0.06), 0.06, 0.15, M.C_CROMO, 16 if det else 8)
		M.t(s, c - Vector3(0, 0, 0.06), c + Vector3(0, 0, 0.02), 0.155, 0.155, M.C_CROMO, 18 if det else 8)
		M.t(s, c + Vector3(0, 0, 0.02), c + Vector3(0, 0, 0.035), 0.138, 0.125, Color(1, 0.97, 0.85, 0.75), 18 if det else 8, M.LISA, M.FARO_R)
		if det:
			var a := Vector3(lado * 0.36, 0.62, 1.98)
			M.t(s, a - Vector3(0, 0, 0.09), a, 0.05, 0.095, NEGRO, 14)
			M.t(s, a, a + Vector3(0, 0, 0.015), 0.085, 0.08, Color(1, 0.95, 0.78, 0.75), 14, M.LISA, M.FARO_R)
			var l := Vector3(lado * 0.72, 1.06, 1.5)
			M.t(s, l - Vector3(0, 0, 0.08), l + Vector3(0, 0, 0.03), 0.02, 0.045, M.C_CROMO, 10)
			M.t(s, l + Vector3(0, 0, 0.03), l + Vector3(0, 0, 0.036), 0.038, 0.035, Color(1, 0.95, 0.78, 0.75), 10, M.LISA, M.LISA)
			M.t(s, Vector3(lado * 0.44, 0.86, 1.82), Vector3(lado * 0.44, 0.62, 1.7), 0.02, 0.025, NEGRO, 6)
	if det:
		for k in 6:
			var x0 := -0.44 + k * 0.1467
			var x1 := x0 + 0.1467
			M.t(s, Vector3(x0, 0.9 - 0.05 * (1.0 - pow(x0 / 0.44, 2.0)), 1.9), Vector3(x1, 0.9 - 0.05 * (1.0 - pow(x1 / 0.44, 2.0)), 1.9), 0.013, 0.013, M.C_CROMO, 6)

	# ---- parachoques: una banda cromada curvada delante y otra detrás
	if not q.has("paragolpes"):
		for d in [[2.2, 1.0, 0.92], [-2.42, -1.0, 0.86]]:
			var n := 8 if det else 4
			for k in n:
				var a := -1.0 + 2.0 * k / n
				var b := -1.0 + 2.0 * (k + 1) / n
				var pa := Vector3(a * float(d[2]), 0.5, float(d[0]) - 0.13 * a * a * float(d[1]))
				var pb := Vector3(b * float(d[2]), 0.5, float(d[0]) - 0.13 * b * b * float(d[1]))
				M.co(s, (pa + pb) * 0.5, (pb - pa) * 0.505, Vector3(0, 0.05, 0), Vector3(0, 0, 0.014), ACERO, M.CROMO_C)
			for x in [-0.36, 0.36]:
				M.b(s, Vector3(x, 0.48, float(d[0]) - 0.16 * float(d[1])), Vector3(0.05, 0.05, 0.3), NEGRO)

	# ---- baúl con correas, piloto redondo y matrícula
	M.b(s, Vector3(0, 0.6, -2.02), Vector3(1.0, 0.05, 0.5), NEGRO)
	M.b(s, Vector3(0, 0.86, -2.03), Vector3(0.98, 0.46, 0.46), NEGRO)
	M.b(s, Vector3(0, 1.12, -2.03), Vector3(1.02, 0.08, 0.5), NEGRO, 0.02, 0.02, 0.02)
	if det:
		for x in [-0.3, 0.3]:
			M.b(s, Vector3(x, 0.87, -2.268), Vector3(0.045, 0.5, 0.012), ACERO)
			M.b(s, Vector3(x, 1.163, -2.03), Vector3(0.045, 0.012, 0.5), ACERO)
			M.b(s, Vector3(x, 1.06, -2.28), Vector3(0.08, 0.07, 0.03), M.C_CROMO)
		for y in [0.66, 1.075]:
			M.b(s, Vector3(0, y, -2.264), Vector3(0.96, 0.02, 0.01), Color(0.22, 0.22, 0.24))
	for lado in ([-1.0, 1.0] if det else [1.0]):
		var c := Vector3(lado * 0.66, 0.78, -2.02)
		M.t(s, c + Vector3(0, 0, 0.12), c, 0.035, 0.06, M.C_CROMO, 12)
		M.t(s, c, c - Vector3(0, 0, 0.012), 0.05, 0.045, Color(1.0, 0.1, 0.06, 0.75), 12, M.LISA, M.PILOTO_R)
	if det:
		M.co(s, Vector3(0.66, 0.6, -2.1), Vector3(-0.17, 0.02, 0), Vector3(0.01, 0.085, 0.01), Vector3(0, 0, 0.008), Color(0.55, 0.95, 0.65), M.matricula(1))
	M.t(s, Vector3(-0.4, 0.36, -1.2), Vector3(-0.4, 0.34, -2.3), 0.03, 0.035, M.C_CROMO, 8)
	return {"ruedas": [Vector3(0.76, R, ZD), Vector3(-0.76, R, ZD), Vector3(0.76, R, ZT), Vector3(-0.76, R, ZT)], "radio": R, "ancho_rueda": 0.24,
		"techo": 1.88, "escapes": [Vector3(-0.4, 0.34, -2.34)], "largo": 4.5, "ancho": 1.72, "capo": 1.2}
