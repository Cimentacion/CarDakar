class_name ModeloCoche
extends RefCounted
## Coches hechos a mano con bloques. Miran hacia +Z, origen en el suelo.
## Las piezas pintables llevan el alfa del color de vértice a 0: el shader las pinta con
## dos colores y un patrón (liso, degradado, franjas, dos tonos, rayo, cuadros, llamas, desierto) y les echa polvo.

const OSCURO := Color(0.09, 0.1, 0.12)
const CRISTAL := Color(0.1, 0.14, 0.19)
const GRIS := Color(0.36, 0.36, 0.38)
const CROMO := Color(0.78, 0.79, 0.8)
const ROJO := Color(0.75, 0.1, 0.07)
const FARO := Color(1, 0.95, 0.75)
const INTERIOR := Color(0.16, 0.13, 0.11)

static var _shader: Shader
static var _mat_ia: ShaderMaterial
static var _mallas_ia := {}
static var _malla_bidon: ArrayMesh
static var _malla_rueda: ArrayMesh
static var _mat_fijo: StandardMaterial3D


static func shader() -> Shader:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = """
shader_type spatial;
uniform bool usar_custom = false;
uniform vec3 c1 : source_color = vec3(0.8, 0.2, 0.1);
uniform vec3 c2 : source_color = vec3(0.95, 0.95, 0.9);
uniform float patron = 0.0;
uniform float suciedad = 0.35;
uniform vec3 paleta[16];
varying vec3 lp;
varying vec3 p1;
varying vec3 p2;
varying float pat;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
// color de la paleta con índices fijos: indexar un array uniforme con una variable rompe el shader en algunas gráficas
vec3 pal(float f) {
	int i = int(f + 0.5);
	if (i < 4) { if (i == 0) return paleta[0]; if (i == 1) return paleta[1]; if (i == 2) return paleta[2]; return paleta[3]; }
	if (i < 8) { if (i == 4) return paleta[4]; if (i == 5) return paleta[5]; if (i == 6) return paleta[6]; return paleta[7]; }
	if (i < 12) { if (i == 8) return paleta[8]; if (i == 9) return paleta[9]; if (i == 10) return paleta[10]; return paleta[11]; }
	if (i == 12) return paleta[12]; if (i == 13) return paleta[13]; if (i == 14) return paleta[14]; return paleta[15];
}
void vertex() {
	lp = VERTEX;
	if (usar_custom) {
		p1 = pal(INSTANCE_CUSTOM.r);
		p2 = pal(INSTANCE_CUSTOM.g);
		pat = INSTANCE_CUSTOM.b;
	} else {
		p1 = c1;
		p2 = c2;
		pat = patron;
	}
}
void fragment() {
	vec3 base = COLOR.rgb;
	if (COLOR.a < 0.5) {
		float t = 0.0;
		int pid = int(pat + 0.5);
		if (pid == 1) { t = smoothstep(0.35, 1.7, lp.y); }
		else if (pid == 2) { t = step(abs(lp.x), 0.2) * step(0.05, abs(abs(lp.x) - 0.1) + 0.06); }
		else if (pid == 3) { t = step(1.12, lp.y); }
		else if (pid == 4) { t = step(abs(lp.y - 0.78 + lp.z * 0.12 + sin(lp.z * 3.0) * 0.06), 0.07); }
		else if (pid == 5) { t = mod(floor(lp.x * 3.0) + floor(lp.z * 3.0) + floor(lp.y * 3.0), 2.0); }
		else if (pid == 6) { float fl = 0.55 + 0.22 * sin(lp.x * 7.0 + lp.z * 2.0) + 0.12 * sin(lp.x * 17.0); t = step(lp.y + (lp.z - 1.0) * 0.35, fl) * step(-0.2, lp.z); }
		else if (pid == 7) { t = smoothstep(-2.0, 2.2, lp.z + sin(lp.y * 5.0) * 0.4); }
		vec3 col = mix(p1, p2, clamp(t, 0.0, 1.0));
		float polvo = smoothstep(0.95, 0.15, lp.y) * suciedad * (0.65 + 0.35 * hash(floor(lp.xz * 9.0)));
		col = mix(col, vec3(0.6, 0.46, 0.3), polvo);
		base = col;
		METALLIC = 0.3;
		ROUGHNESS = 0.32 + polvo * 0.5;
	} else {
		ROUGHNESS = 0.75;
	}
	ALBEDO = base;
}
"""
	return _shader


static func material_pintura(c1: Color, c2: Color, patron: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader()
	m.set_shader_parameter("c1", c1)
	m.set_shader_parameter("c2", c2)
	m.set_shader_parameter("patron", float(patron))
	return m


static func material_ia() -> ShaderMaterial:
	if _mat_ia == null:
		_mat_ia = ShaderMaterial.new()
		_mat_ia.shader = shader()
		_mat_ia.set_shader_parameter("usar_custom", true)
		var pal := PackedVector3Array()
		for h in Datos.PALETA:
			var c := Color.html(h)
			pal.append(Vector3(c.r, c.g, c.b))
		_mat_ia.set_shader_parameter("paleta", pal)
		_mat_ia.set_shader_parameter("suciedad", 0.45)
	return _mat_ia


static var _ruedas_tipo := {}


## Rueda según su tipo: normal, carruaje (madera con radios), pinchos (cuchillas en el flanco), cadenas
static func malla_rueda_tipo(tipo: String) -> ArrayMesh:
	if tipo == "normal" or tipo == "":
		return malla_rueda()
	if _ruedas_tipo.has(tipo):
		return _ruedas_tipo[tipo]
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 12
	var banda := Color(0.08, 0.07, 0.07)
	var flanco := Color(0.1, 0.09, 0.09)
	if tipo == "carruaje":
		banda = Color(0.3, 0.3, 0.32)       # aro de hierro
		flanco = Color(0.42, 0.28, 0.15)
	if tipo == "engranaje":
		banda = Color(0.45, 0.46, 0.48)
		flanco = Color(0.3, 0.31, 0.33)
	if tipo == "tren":
		banda = Color(0.45, 0.45, 0.47)     # llanta de acero
		flanco = Color(0.12, 0.12, 0.13)
	for i in seg:
		var a0 := TAU * i / seg
		var a1 := TAU * (i + 1) / seg
		var p0 := Vector3(0, cos(a0), sin(a0))
		var p1 := Vector3(0, cos(a1), sin(a1))
		var ancho := 0.5 if tipo != "carruaje" else 0.18
		_quad(s, p0 + Vector3(-ancho, 0, 0), p1 + Vector3(-ancho, 0, 0), p1 + Vector3(ancho, 0, 0), p0 + Vector3(ancho, 0, 0), banda, Vector3.ZERO)
		if tipo == "carruaje":
			# solo la llanta de madera y los radios (se ve a través)
			for lado in [-ancho, ancho]:
				_quad(s, p0 * 0.86 + Vector3(lado, 0, 0), p1 * 0.86 + Vector3(lado, 0, 0), p1 + Vector3(lado, 0, 0), p0 + Vector3(lado, 0, 0), flanco, Vector3(lado * 4.0, 0, 0))
			if i % 2 == 0:
				_quad(s, Vector3(-0.08, 0, 0) + p0 * 0.12, Vector3(0.08, 0, 0) + p0 * 0.12, Vector3(0.08, 0, 0) + p0 * 0.88, Vector3(-0.08, 0, 0) + p0 * 0.88, flanco, Vector3(0, 0, 0) + p1 * 2.0)
				_quad(s, Vector3(-0.08, 0, 0) + p0 * 0.12, Vector3(0.08, 0, 0) + p0 * 0.12, Vector3(0.08, 0, 0) + p0 * 0.88, Vector3(-0.08, 0, 0) + p0 * 0.88, flanco, Vector3(0, 0, 0) - p1 * 2.0)
		else:
			for lado in [-0.5, 0.5]:
				var cx := Vector3(lado, 0, 0)
				_tri(s, cx, cx + p0, cx + p1, flanco, Vector3(lado * 2.0, 0, 0))
				_tri(s, cx * 1.02, cx * 1.02 + p0 * 0.58, cx * 1.02 + p1 * 0.58, Color(0.68, 0.68, 0.7), Vector3(lado * 2.0, 0, 0))
			if tipo == "cadenas" and i % 2 == 0:
				var pm := (p0 + p1) * 0.5 * 1.03
				_quad(s, pm + Vector3(-0.52, 0, 0) - p0.cross(Vector3.RIGHT) * 0.05, pm + Vector3(0.52, 0, 0) - p0.cross(Vector3.RIGHT) * 0.05,
					pm + Vector3(0.52, 0, 0) + p0.cross(Vector3.RIGHT) * 0.05, pm + Vector3(-0.52, 0, 0) + p0.cross(Vector3.RIGHT) * 0.05, Color(0.75, 0.76, 0.78), pm * 3.0)
	if tipo == "carruaje":
		bloque(s, Vector3.ZERO, Vector3(0.5, 0.28, 0.28), Color(0.35, 0.22, 0.12))
	if tipo == "tren":
		# pestaña: un disco algo mayor por dentro y contrapeso rojo
		for i in seg:
			var a0 := TAU * i / seg
			var a1 := TAU * (i + 1) / seg
			_tri(s, Vector3(-0.52, 0, 0), Vector3(-0.52, cos(a0) * 1.15, sin(a0) * 1.15), Vector3(-0.52, cos(a1) * 1.15, sin(a1) * 1.15), Color(0.4, 0.4, 0.42), Vector3(-2, 0, 0))
		bloque(s, Vector3(0.52, 0.45, 0), Vector3(0.04, 0.35, 0.6), Color(0.7, 0.1, 0.08))
	if tipo == "engranaje":
		# dientes de engranaje alrededor de la llanta y radios
		for i in 16:
			var a := TAU * i / 16.0
			var c := Vector3(0, cos(a), sin(a))
			var t := Vector3(0, -sin(a), cos(a))
			_caja_orientada(s, c * 1.06, Vector3(0.5, 0, 0), c * 0.12, t * 0.11, Color(0.55, 0.56, 0.58))
		for i in 5:
			var a := TAU * i / 5.0
			var c2 := Vector3(0, cos(a), sin(a))
			var t2 := Vector3(0, -sin(a), cos(a))
			_caja_orientada(s, Vector3(0.52, 0, 0) + c2 * 0.45, Vector3(0.04, 0, 0), c2 * 0.4, t2 * 0.08, Color(0.75, 0.55, 0.15))
		_tubo(s, Vector3(0.5, 0, 0), Vector3(0.62, 0, 0), 0.22, 0.22, Color(0.75, 0.55, 0.15))
	if tipo == "pinchos":
		# buje y cuchillas que sobresalen hacia fuera por los dos lados
		for lado in [-1.0, 1.0]:
			bloque(s, Vector3(lado * 0.7, 0, 0), Vector3(0.45, 0.42, 0.42), Color(0.3, 0.3, 0.32))
			bloque(s, Vector3(lado * 1.55, 0, 0), Vector3(1.4, 0.13, 0.13), Color(0.85, 0.86, 0.88))
			for k in 4:
				var a := k * TAU / 4.0 + PI / 4.0
				bloque(s, Vector3(lado * 1.2, cos(a) * 0.22, sin(a) * 0.22), Vector3(0.9, 0.1, 0.1), Color(0.85, 0.86, 0.88))
	var m := s.commit()
	var mat := mat_fijo().duplicate() as StandardMaterial3D
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.surface_set_material(0, mat)
	_ruedas_tipo[tipo] = m
	return m


static func malla_rueda() -> ArrayMesh:
	if _malla_rueda == null:
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		var seg := 12
		for i in seg:
			var a0 := TAU * i / seg
			var a1 := TAU * (i + 1) / seg
			var p0 := Vector3(0, cos(a0), sin(a0))
			var p1 := Vector3(0, cos(a1), sin(a1))
			# banda de rodadura
			_quad(s, p0 + Vector3(-0.5, 0, 0), p1 + Vector3(-0.5, 0, 0), p1 + Vector3(0.5, 0, 0), p0 + Vector3(0.5, 0, 0), Color(0.08, 0.07, 0.07, 1), Vector3.ZERO)
			# flancos y llanta
			for lado in [-0.5, 0.5]:
				var cx := Vector3(lado, 0, 0)
				_tri(s, cx, cx + p0, cx + p1, Color(0.1, 0.09, 0.09, 1), Vector3(-lado, 0, 0) * 0.0 + Vector3(lado * 2.0, 0, 0))
				_tri(s, cx * 1.02, cx * 1.02 + p0 * 0.58, cx * 1.02 + p1 * 0.58, Color(0.68, 0.68, 0.7, 1), Vector3(lado * 2.0, 0, 0))
		_malla_rueda = s.commit()
		_malla_rueda.surface_set_material(0, mat_fijo())
	return _malla_rueda


## Garrafa de gasolina (para el techo): cuerpo rojo, asa y tapón
static func malla_bidon() -> ArrayMesh:
	if _malla_bidon == null:
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		bloque(s, Vector3(0, 0, 0), Vector3(0.18, 0.4, 0.32), Color(0.78, 0.12, 0.08))
		bloque(s, Vector3(0.0, 0.0, 0.0), Vector3(0.19, 0.06, 0.2), Color(0.62, 0.08, 0.05))
		bloque(s, Vector3(0, 0.23, -0.05), Vector3(0.05, 0.06, 0.18), Color(0.12, 0.1, 0.1))
		bloque(s, Vector3(0, 0.23, 0.11), Vector3(0.07, 0.07, 0.07), Color(0.85, 0.75, 0.2))
		_malla_bidon = s.commit()
		_malla_bidon.surface_set_material(0, mat_fijo())
	return _malla_bidon


static func mat_fijo() -> StandardMaterial3D:
	if _mat_fijo == null:
		_mat_fijo = StandardMaterial3D.new()
		_mat_fijo.vertex_color_use_as_albedo = true
		_mat_fijo.roughness = 0.85
	return _mat_fijo


# ------------------------------------------------------------------ geometría

static func _tri(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color, fuera: Vector3) -> void:
	var n := (b - a).cross(c - a).normalized()
	if n.dot(fuera) < 0.0:
		var t := b
		b = c
		c = t
		n = -n
	# Godot: cara frontal en sentido horario visto desde fuera
	for p in [a, c, b]:
		s.set_normal(n)
		s.set_color(col)
		s.add_vertex(p)


## Caja orientada: centro c y medios ejes ex, ey, ez (vectores)
static func _caja_orientada(s: SurfaceTool, c: Vector3, ex: Vector3, ey: Vector3, ez: Vector3, col: Color) -> void:
	var p: Array = []
	for i in 8:
		p.append(c + ex * (1.0 if i & 1 else -1.0) + ey * (1.0 if i & 2 else -1.0) + ez * (1.0 if i & 4 else -1.0))
	for cara in [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]:
		_quad(s, p[cara[0]], p[cara[1]], p[cara[2]], p[cara[3]], col, c)


## Tubo de 12 lados entre a y b (radios ra y rb), con tapas
static func _tubo(s: SurfaceTool, a: Vector3, b: Vector3, ra: float, rb: float, col: Color) -> void:
	var eje := (b - a).normalized()
	var u := eje.cross(Vector3.UP if absf(eje.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := eje.cross(u)
	var n := 12
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		var d0 := u * cos(a0) + v * sin(a0)
		var d1 := u * cos(a1) + v * sin(a1)
		var sombra := 0.8 + 0.25 * maxf(0.0, (d0 + d1).normalized().dot(Vector3.UP))
		_quad(s, a + d0 * ra, a + d1 * ra, b + d1 * rb, b + d0 * rb, col * Color(sombra, sombra, sombra, 1.0), (a + b) * 0.5)
		_tri(s, a, a + d1 * ra, a + d0 * ra, col * 0.8, a - eje)
		_tri(s, b, b + d0 * rb, b + d1 * rb, col * 0.9, b + eje)


static func _quad(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, centro: Vector3) -> void:
	var fuera := (a + b + c + d) * 0.25 - centro
	_tri(s, a, b, c, col, fuera)
	_tri(s, a, c, d, col, fuera)


## Caja con el techo encogido: sf delante, sb detrás, ss a los lados (para parabrisas y lunetas)
static func bloque(s: SurfaceTool, c: Vector3, t: Vector3, col: Color, sf := 0.0, sb := 0.0, ss := 0.0, pintar := false) -> void:
	var hx := t.x * 0.5
	var hz := t.z * 0.5
	var y0 := c.y - t.y * 0.5
	var y1 := c.y + t.y * 0.5
	var k := Color(col.r, col.g, col.b, 0.0 if pintar else 1.0)
	var b0 := c + Vector3(-hx, -t.y * 0.5, -hz)
	var b1 := c + Vector3(hx, -t.y * 0.5, -hz)
	var b2 := c + Vector3(hx, -t.y * 0.5, hz)
	var b3 := c + Vector3(-hx, -t.y * 0.5, hz)
	var t0 := c + Vector3(-hx + ss, t.y * 0.5, -hz + sb)
	var t1 := c + Vector3(hx - ss, t.y * 0.5, -hz + sb)
	var t2 := c + Vector3(hx - ss, t.y * 0.5, hz - sf)
	var t3 := c + Vector3(-hx + ss, t.y * 0.5, hz - sf)
	_quad(s, b0, b1, b2, b3, k * Color(0.6, 0.6, 0.6, 1), c)
	_quad(s, t0, t1, t2, t3, k * Color(1.08, 1.08, 1.08, 1), c)
	_quad(s, b3, b2, t2, t3, k * Color(0.95, 0.95, 0.95, 1), c)
	_quad(s, b0, b1, t1, t0, k * Color(0.88, 0.88, 0.88, 1), c)
	_quad(s, b1, b2, t2, t1, k, c)
	_quad(s, b0, b3, t3, t0, k * Color(0.92, 0.92, 0.92, 1), c)


static func _pinta(s: SurfaceTool, c: Vector3, t: Vector3, sf := 0.0, sb := 0.0, ss := 0.0) -> void:
	bloque(s, c, t, Color.WHITE, sf, sb, ss, true)


## Cabina: chapa abajo, cristales en medio y techo (cada parte se puede quitar en el desguace)
static func _cabina(s: SurfaceTool, zc: float, largo: float, ancho: float, y0: float, alto: float, sf: float, sb: float, q: Array) -> float:
	var y_cr := y0 + alto * 0.28
	var alto_cr := alto * 0.55
	_pinta(s, Vector3(0, y0 + alto * 0.14, zc), Vector3(ancho, alto * 0.28, largo))
	var frac_f := sf * (alto_cr / alto)
	var frac_b := sb * (alto_cr / alto)
	if not q.has("cristales"):
		bloque(s, Vector3(0, y_cr + alto_cr * 0.5, zc), Vector3(ancho * 0.98, alto_cr, largo), CRISTAL, frac_f, frac_b, 0.06)
	else:
		for zz in [zc + largo * 0.5 - frac_f - 0.06, zc - largo * 0.5 + frac_b + 0.06]:
			for xx in [-ancho * 0.45, ancho * 0.45]:
				_pinta(s, Vector3(xx, y_cr + alto_cr * 0.5, zz), Vector3(0.08, alto_cr, 0.08))
	var y_t := y_cr + alto_cr
	if not q.has("techo"):
		_pinta(s, Vector3(0, y_t + alto * 0.08, zc - (sf - sb) * 0.5), Vector3(ancho * 0.94, alto * 0.16, largo - sf - sb), 0.05, 0.05, 0.04)
	if q.has("techo") or q.has("cristales"):
		# asientos a la vista
		bloque(s, Vector3(0.38, y0 + alto * 0.45, zc - 0.1), Vector3(0.5, 0.6, 0.5), INTERIOR)
		if not q.has("asiento"):
			bloque(s, Vector3(-0.38, y0 + alto * 0.45, zc - 0.1), Vector3(0.5, 0.6, 0.5), INTERIOR)
		if not q.has("traseros") and largo > 1.8:
			bloque(s, Vector3(0, y0 + alto * 0.4, zc - largo * 0.35), Vector3(ancho * 0.85, 0.5, 0.4), INTERIOR)
	return y_t + alto * 0.16


static func _puertas(s: SurfaceTool, zc: float, largo: float, ancho: float, y0: float, alto: float, q: Array) -> void:
	for lado in [-1.0, 1.0]:
		var x: float = lado * (ancho * 0.5 + 0.015)
		if q.has("puertas"):
			bloque(s, Vector3(x * 0.98, y0 + alto * 0.5, zc), Vector3(0.04, alto * 0.8, largo * 0.85), INTERIOR)
		else:
			_pinta(s, Vector3(x, y0 + alto * 0.5, zc), Vector3(0.03, alto * 0.86, largo * 0.88))
			bloque(s, Vector3(x * 1.006, y0 + alto * 0.5, zc), Vector3(0.02, alto * 0.86, 0.025), OSCURO)
			bloque(s, Vector3(x * 1.01, y0 + alto * 0.65, zc + largo * 0.18), Vector3(0.03, 0.05, 0.16), CROMO)


static func _morro(s: SurfaceTool, z_frente: float, ancho: float, y: float, q: Array) -> void:
	for xx in [-ancho * 0.33, ancho * 0.33]:
		bloque(s, Vector3(xx, y, z_frente + 0.01), Vector3(0.3, 0.16, 0.04), FARO)
	bloque(s, Vector3(0, y - 0.02, z_frente + 0.012), Vector3(ancho * 0.36, 0.16, 0.03), OSCURO)
	if not q.has("paragolpes"):
		bloque(s, Vector3(0, y - 0.22, z_frente + 0.08), Vector3(ancho * 1.02, 0.14, 0.16), GRIS)


static func _cola(s: SurfaceTool, z_cola: float, ancho: float, y: float, q: Array) -> void:
	for xx in [-ancho * 0.38, ancho * 0.38]:
		bloque(s, Vector3(xx, y, z_cola - 0.01), Vector3(0.26, 0.12, 0.04), ROJO)
	if not q.has("paragolpes"):
		bloque(s, Vector3(0, y - 0.2, z_cola - 0.08), Vector3(ancho * 1.02, 0.14, 0.16), GRIS)


static func _motor_visto(s: SurfaceTool, zc: float, y: float, cfg: Dictionary) -> void:
	bloque(s, Vector3(0, y + 0.18, zc), Vector3(0.7, 0.36, 0.6), Color(0.3, 0.3, 0.32))
	var i := 0
	for p in cfg.get("slots", []):
		if p == "":
			continue
		var x := -0.32 + (i % 4) * 0.21
		var col := Color(0.8, 0.8, 0.82) if str(p).contains("turbo") or p == "compresor" else (Color(0.7, 0.15, 0.1) if p == "nitro" else Color(0.55, 0.5, 0.42))
		bloque(s, Vector3(x, y + 0.42 + (i / 4) * 0.1, zc + 0.1), Vector3(0.16, 0.16, 0.16), col)
		i += 1


# ------------------------------------------------------------------ carrocerías

## Construye la carrocería y devuelve dónde van ruedas, escapes, torreta, techo...
static func _cuerpo(s: SurfaceTool, cfg: Dictionary, detalle: bool) -> Dictionary:
	# la carrocería se monta aparte para poder subirla entera (ruedas gigantes, monster truck)
	var sb := SurfaceTool.new()
	sb.begin(Mesh.PRIMITIVE_TRIANGLES)
	var info := _cuerpo_base(sb, cfg, detalle)
	var r0: float = info["radio_base"]
	var r: float = info["radio"]
	var niv: Dictionary = cfg.get("niv", {})
	var monster := int(niv.get("monster", 0)) > 0
	if monster:
		r *= 1.9
	var sube := maxf(0.0, r - r0) + (0.35 if monster else 0.0)
	s.append_from(sb.commit(), 0, Transform3D(Basis(), Vector3(0, sube, 0)))
	var ruedas: Array = []
	for p in info["ruedas"]:
		var x: float = p.x * (1.0 + (0.22 if monster else 0.0))
		ruedas.append(Vector3(x, r, p.z))
	info["ruedas"] = ruedas
	info["radio"] = r
	info["sube"] = sube
	if monster:
		info["ancho_rueda"] = float(info["ancho_rueda"]) * 1.9
	info["techo"] = float(info["techo"]) + sube
	var esc: Array = []
	for e in info["escapes"]:
		esc.append(e + Vector3(0, sube, 0))
	info["escapes"] = esc
	var rt: String = info.get("rueda_tipo", "normal")
	if info.get("orugas_propias", false) or info.get("camina", false):
		info["ruedas_visibles"] = false
		rt = "propias"
	if rt == "oruga" or rt == "oruga_g" or rt == "oruga_t" or rt == "ninguna" or rt == "falda":
		info["ruedas_visibles"] = false
		var zs: Array = []
		for p in ruedas:
			zs.append(p.z)
		var z0: float = zs.min() - r
		var z1: float = zs.max() + r
		for lado in [-1.0, 1.0]:
			var xo: float = absf(ruedas[0].x) * lado
			if rt == "falda":
				continue
			if rt == "oruga_t":
				# oruga en cuña: rueda motriz enorme detrás, rueda pequeña delante, tacos de acero
				var rg2 := r * 1.55
				var rp2 := r * 0.6
				var zt := z0 + rg2 * 0.5
				var zd := z1 - rp2 * 0.3
				ModeloCoche._tubo(s, Vector3(xo - lado * 0.3, rg2, zt), Vector3(xo + lado * 0.3, rg2, zt), rg2, rg2, Color(0.12, 0.12, 0.11))
				ModeloCoche._tubo(s, Vector3(xo - lado * 0.3, rp2, zd), Vector3(xo + lado * 0.3, rp2, zd), rp2, rp2, Color(0.12, 0.12, 0.11))
				ModeloCoche._tubo(s, Vector3(xo + lado * 0.31, rg2, zt), Vector3(xo + lado * 0.36, rg2, zt), rg2 * 0.55, rg2 * 0.55, Color(0.8, 0.55, 0.1))
				ModeloCoche._tubo(s, Vector3(xo + lado * 0.31, rp2, zd), Vector3(xo + lado * 0.36, rp2, zd), rp2 * 0.55, rp2 * 0.55, Color(0.8, 0.55, 0.1))
				# banda de arriba y de abajo uniendo las dos ruedas
				for yy in [[rg2 * 2.0 - 0.06, rp2 * 2.0 - 0.06], [0.06, 0.06]]:
					var pa := Vector3(xo, yy[0], zt)
					var pb := Vector3(xo, yy[1], zd)
					ModeloCoche._quad(s, pa + Vector3(-0.3, 0, 0), pa + Vector3(0.3, 0, 0), pb + Vector3(0.3, 0, 0), pb + Vector3(-0.3, 0, 0), Color(0.14, 0.14, 0.13), (pa + pb) * 0.5 + Vector3(0, -1 if yy[0] > 1.0 else 1, 0))
				var kz := zt
				while kz < zd:
					var kk := (kz - zt) / maxf(0.01, zd - zt)
					ModeloCoche.bloque(s, Vector3(xo, 0.05, kz), Vector3(0.64, 0.12, 0.14), Color(0.5, 0.5, 0.52))
					ModeloCoche.bloque(s, Vector3(xo, lerpf(rg2 * 2.0, rp2 * 2.0, kk), kz), Vector3(0.64, 0.12, 0.14), Color(0.5, 0.5, 0.52))
					kz += 0.38
				continue
			if rt == "oruga_g":
				# oruga de excavadora minera: ancha, alta y con zapatas enormes
				xo = (absf(ruedas[0].x) + 0.25) * lado
				bloque(s, Vector3(xo, r, (z0 + z1) * 0.5), Vector3(0.8, r * 2.0, z1 - z0), Color(0.1, 0.1, 0.09), 0.25, 0.25, 0.0)
				var zg := z0 + 0.2
				while zg < z1 - 0.1:
					bloque(s, Vector3(xo + lado * 0.41, r, zg), Vector3(0.04, r * 2.05, 0.2), Color(0.28, 0.27, 0.25))
					bloque(s, Vector3(xo, 0.04, zg), Vector3(0.84, 0.1, 0.24), Color(0.22, 0.21, 0.2))
					zg += 0.42
				for k in 5:
					var zr2 := lerpf(z0 + r * 0.7, z1 - r * 0.7, k / 4.0)
					bloque(s, Vector3(xo + lado * 0.43, r, zr2), Vector3(0.05, r * 1.1, r * 1.1), Color(0.85, 0.65, 0.1))
				continue
			if rt == "oruga":
				# cadena de la oruga con sus zapatas y las ruedas de dentro
				bloque(s, Vector3(xo, r, (z0 + z1) * 0.5), Vector3(0.42, r * 2.0, z1 - z0), Color(0.12, 0.11, 0.1), 0.0, 0.0, 0.0)
				var zz := z0 + 0.12
				while zz < z1 - 0.05:
					bloque(s, Vector3(xo + lado * 0.215, r, zz), Vector3(0.03, r * 2.04, 0.12), Color(0.25, 0.24, 0.23))
					bloque(s, Vector3(xo, 0.02, zz), Vector3(0.44, 0.06, 0.14), Color(0.2, 0.19, 0.18))
					zz += 0.26
				for k in 4:
					var zr := lerpf(z0 + r * 0.8, z1 - r * 0.8, k / 3.0)
					bloque(s, Vector3(xo + lado * 0.23, r, zr), Vector3(0.04, r * 1.2, r * 1.2), Color(0.35, 0.36, 0.33))
			else:
				# coche del futuro: toberas que escupen fuego en vez de ruedas
				for p in ruedas:
					if signf(p.x) == lado:
						bloque(s, Vector3(p.x * 0.85, r * 0.9, p.z), Vector3(0.45, 0.3, 0.6), Color(0.2, 0.2, 0.24), 0.08, 0.08, 0.08)
						bloque(s, Vector3(p.x * 0.85, r * 0.72, p.z), Vector3(0.32, 0.06, 0.45), Color(1.0, 0.55, 0.1))
		if rt == "falda":
			# aerodeslizador: faldón de goma negra alrededor y un ventilador enorme detrás
			var lf: float = float(info["largo"]) + 0.3
			var af: float = float(info["ancho"]) + 0.35
			bloque(s, Vector3(0, r * 0.55, 0), Vector3(af, r * 1.1, lf), Color(0.06, 0.06, 0.06), 0.3, 0.3, 0.12)
			bloque(s, Vector3(0, r * 1.15, 0), Vector3(af + 0.08, 0.12, lf + 0.08), Color(0.2, 0.2, 0.22))
			var zv := -lf * 0.5 + 0.25
			var yv: float = float(info["techo"]) * 0.75
			bloque(s, Vector3(0, yv, zv), Vector3(1.7, 1.7, 0.18), Color(0.3, 0.3, 0.33))
			bloque(s, Vector3(0, yv, zv), Vector3(1.45, 1.45, 0.2), Color(0.06, 0.06, 0.07))
			for k in 3:
				var a := k * TAU / 3.0
				bloque(s, Vector3(sin(a) * 0.35, yv + cos(a) * 0.35, zv - 0.02), Vector3(0.2, 0.7, 0.04), Color(0.75, 0.75, 0.78))
			bloque(s, Vector3(0, yv, zv), Vector3(0.22, 0.22, 0.3), Color(0.8, 0.2, 0.1))
			bloque(s, Vector3(0, yv * 0.5, zv + 0.2), Vector3(0.15, yv, 0.15), GRIS)
	else:
		info["ruedas_visibles"] = true
	if sube > 0.05:
		# amortiguadores y largueros a la vista entre la carrocería y las ruedas
		for p in ruedas:
			var arriba := r0 + 0.25 + sube
			bloque(s, Vector3(p.x * 0.8, (r + arriba) * 0.5, p.z), Vector3(0.14, maxf(0.1, arriba - r), 0.14), Color(0.85, 0.55, 0.1))
			bloque(s, Vector3(p.x * 0.45, r, p.z), Vector3(absf(p.x) * 0.9, 0.1, 0.1), GRIS)
	if detalle:
		_extras(s, cfg, info)
	return info


static func _cuerpo_base(s: SurfaceTool, cfg: Dictionary, detalle: bool) -> Dictionary:
	var tipo: String = cfg.get("carroceria", "utilitario")
	var q: Array = cfg.get("quitado", []) if detalle else []
	var niv: Dictionary = cfg.get("niv", {})
	var rd: String = cfg.get("ruedas", "serie")
	var su := float(niv.get("suspension", 0))
	var r := 0.4
	var info := {"ruedas": [], "radio": r, "ancho_rueda": 0.3, "techo": 1.5, "escapes": [], "largo": 3.8, "ancho": 1.7}
	var capo_visible := not q.has("capo")
	match tipo:
		"utilitario", "ranchera", "cajon":
			var largo := 3.6 if tipo == "utilitario" else (4.25 if tipo == "ranchera" else 3.3)
			var ancho := 1.66 if tipo != "cajon" else 1.56
			r = 0.38
			var y0 := r + 0.1 + 0.05 * su
			_pinta(s, Vector3(0, y0 + 0.28, 0), Vector3(ancho, 0.56, largo), 0.25 if tipo != "cajon" else 0.05, 0.1, 0.0)
			var zc := -0.35 if tipo == "utilitario" else (-0.45 if tipo == "ranchera" else -0.25)
			var lc := 1.9 if tipo == "utilitario" else (2.6 if tipo == "ranchera" else 1.9)
			var sf := 0.55 if tipo != "cajon" else 0.18
			var sb := 0.35 if tipo == "utilitario" else (0.06 if tipo == "ranchera" else 0.08)
			info["techo"] = _cabina(s, zc, lc, ancho * 0.94, y0 + 0.56, 0.72 if tipo != "cajon" else 0.82, sf, sb, q)
			_puertas(s, zc + 0.1, lc * 0.9, ancho, y0, 0.56, q)
			if capo_visible:
				_pinta(s, Vector3(0, y0 + 0.58, largo * 0.5 - (largo * 0.5 + zc - lc * 0.5) * 0.5), Vector3(ancho * 0.92, 0.04, largo * 0.5 + zc - lc * 0.5 + 0.1))
				if tipo == "cajon":
					for xx in [-0.4, -0.2, 0.0, 0.2, 0.4]:
						bloque(s, Vector3(xx, y0 + 0.61, largo * 0.32), Vector3(0.03, 0.02, 0.8), OSCURO)
			else:
				_motor_visto(s, largo * 0.32, y0 + 0.3, cfg)
			_morro(s, largo * 0.5, ancho, y0 + 0.32, q)
			_cola(s, -largo * 0.5, ancho, y0 + 0.36, q)
			var ej := largo * 0.33
			info["ruedas"] = [Vector3(ancho * 0.5, r, ej), Vector3(-ancho * 0.5, r, ej), Vector3(ancho * 0.5, r, -ej), Vector3(-ancho * 0.5, r, -ej)]
			info["escapes"] = [Vector3(-ancho * 0.3, y0 + 0.05, -largo * 0.5 - 0.05)]
			info["largo"] = largo
			info["ancho"] = ancho
		"todoterreno":
			# 4x4 clásico de caja: paneles planos, parabrisas casi vertical, aletas planas,
			# rueda de repuesto en el portón, snorkel, baca y defensa de tubo
			r = 0.5
			var y0 := r + 0.25 + 0.06 * su
			var an := 1.76
			# chasis de largueros
			bloque(s, Vector3(0, y0 - 0.12, -0.05), Vector3(1.3, 0.2, 3.7), OSCURO)
			# bañera inferior
			_pinta(s, Vector3(0, y0 + 0.31, -0.05), Vector3(an, 0.62, 3.95), 0.0, 0.0)
			# taloneras
			for lx in [-1.0, 1.0]:
				bloque(s, Vector3(lx * (an * 0.5 + 0.04), y0 + 0.02, -0.15), Vector3(0.1, 0.07, 2.0), OSCURO)
			# aletas planas a los lados del capó
			for lx in [-1.0, 1.0]:
				_pinta(s, Vector3(lx * 0.69, y0 + 0.66, 1.38), Vector3(0.38, 0.1, 1.2))
				bloque(s, Vector3(lx * 0.69, y0 + 0.715, 1.95), Vector3(0.36, 0.02, 0.06), OSCURO)
			# pasos de rueda negros (cantoneras)
			for wz in [1.35, -1.35]:
				for lx in [-1.0, 1.0]:
					bloque(s, Vector3(lx * 0.95, y0 + 0.1, wz), Vector3(0.2, 0.09, 1.12), OSCURO)
					bloque(s, Vector3(lx * 0.95, y0 - 0.08, wz + 0.58), Vector3(0.2, 0.3, 0.07), OSCURO)
					bloque(s, Vector3(lx * 0.95, y0 - 0.08, wz - 0.58), Vector3(0.2, 0.3, 0.07), OSCURO)
			# cabina alta y cuadrada hasta atrás
			info["techo"] = _cabina(s, -0.6, 2.75, an * 0.98, y0 + 0.62, 0.98, 0.12, 0.03, q)
			bloque(s, Vector3(0, y0 + 0.66, 0.77), Vector3(an * 0.97, 0.05, 0.06), OSCURO)   # marco del parabrisas
			_puertas(s, 0.2, 1.05, an, y0 + 0.05, 0.6, q)
			_puertas(s, -0.92, 0.95, an, y0 + 0.05, 0.6, q)
			# retrovisores
			for lx in [-1.0, 1.0]:
				bloque(s, Vector3(lx * 0.98, y0 + 0.86, 0.62), Vector3(0.08, 0.16, 0.12), OSCURO)
			# capó plano
			if capo_visible:
				_pinta(s, Vector3(0, y0 + 0.64, 1.38), Vector3(1.0, 0.05, 1.22))
				bloque(s, Vector3(0, y0 + 0.67, 1.2), Vector3(0.5, 0.02, 0.5), OSCURO)
			else:
				_motor_visto(s, 1.35, y0 + 0.3, cfg)
			# frontal: rejilla de lamas y faros redondos
			bloque(s, Vector3(0, y0 + 0.36, 2.0), Vector3(1.02, 0.36, 0.05), OSCURO)
			for k in 4:
				bloque(s, Vector3(0, y0 + 0.23 + k * 0.085, 2.025), Vector3(0.96, 0.025, 0.02), CROMO)
			for lx in [-1.0, 1.0]:
				bloque(s, Vector3(lx * 0.69, y0 + 0.4, 2.0), Vector3(0.3, 0.3, 0.05), OSCURO)
				bloque(s, Vector3(lx * 0.69, y0 + 0.4, 2.02), Vector3(0.22, 0.22, 0.04), FARO)
				bloque(s, Vector3(lx * 0.69, y0 + 0.2, 2.02), Vector3(0.14, 0.07, 0.03), Color(1.0, 0.55, 0.1))
			# trasera: pilotos verticales y repuesto en el portón
			for lx in [-1.0, 1.0]:
				bloque(s, Vector3(lx * 0.74, y0 + 0.36, -2.03), Vector3(0.14, 0.32, 0.04), ROJO)
			bloque(s, Vector3(0, y0 + 0.62, -2.16), Vector3(0.82, 0.58, 0.24), Color(0.08, 0.07, 0.07))
			bloque(s, Vector3(0, y0 + 0.62, -2.16), Vector3(0.58, 0.82, 0.24), Color(0.08, 0.07, 0.07))
			bloque(s, Vector3(0, y0 + 0.62, -2.29), Vector3(0.36, 0.36, 0.04), CROMO)
			bloque(s, Vector3(0, y0 + 0.62, -2.04), Vector3(0.2, 0.2, 0.1), GRIS)
			# snorkel en el pilar derecho
			bloque(s, Vector3(0.96, y0 + 0.8, 0.74), Vector3(0.11, 1.1, 0.11), OSCURO)
			bloque(s, Vector3(0.96, y0 + 0.26, 0.95), Vector3(0.11, 0.11, 0.5), OSCURO)
			bloque(s, Vector3(0.96, y0 + 1.4, 0.8), Vector3(0.15, 0.14, 0.28), OSCURO)
			# defensa de tubo
			if not q.has("paragolpes"):
				bloque(s, Vector3(0, y0 + 0.05, 2.12), Vector3(1.86, 0.17, 0.18), Color(0.2, 0.2, 0.22))
				for lx in [-0.42, 0.42]:
					bloque(s, Vector3(lx, y0 + 0.4, 2.2), Vector3(0.07, 0.62, 0.07), GRIS)
				bloque(s, Vector3(0, y0 + 0.72, 2.2), Vector3(0.92, 0.07, 0.07), GRIS)
				bloque(s, Vector3(0, y0 + 0.05, -2.08), Vector3(1.8, 0.15, 0.15), Color(0.2, 0.2, 0.22))
			# baca de largueros
			var tt: float = info["techo"]
			for lx in [-0.74, 0.74]:
				bloque(s, Vector3(lx, tt + 0.14, -0.6), Vector3(0.05, 0.05, 2.5), GRIS)
				for lz in [0.5, -0.6, -1.7]:
					bloque(s, Vector3(lx, tt + 0.06, lz), Vector3(0.05, 0.12, 0.05), GRIS)
			for lz in [0.55, 0.0, -0.6, -1.2, -1.8]:
				bloque(s, Vector3(0, tt + 0.14, lz), Vector3(1.48, 0.035, 0.05), GRIS)
			# tubo de escape bajo el paragolpes trasero, a la izquierda
			bloque(s, Vector3(-0.6, y0 - 0.06, -2.05), Vector3(0.1, 0.1, 0.32), Color(0.16, 0.15, 0.15))
			bloque(s, Vector3(-0.6, y0 - 0.06, -2.22), Vector3(0.12, 0.12, 0.04), Color(0.05, 0.05, 0.05))
			info["escapes"] = [Vector3(-0.6, y0 - 0.06, -2.26)]
			info["largo"] = 4.1
			info["ancho"] = an
			info["ruedas"] = [Vector3(0.92, r, 1.35), Vector3(-0.92, r, 1.35), Vector3(0.92, r, -1.35), Vector3(-0.92, r, -1.35)]
			info["largo"] = 4.0
			info["ancho"] = 1.8
		"buggy":
			r = 0.5
			var y0 := r + 0.05 + 0.06 * su
			bloque(s, Vector3(0, y0, 0), Vector3(1.4, 0.12, 3.4), GRIS)
			_pinta(s, Vector3(0, y0 + 0.25, 1.35), Vector3(1.2, 0.35, 0.8), 0.35, 0.0, 0.1)
			for xx in [-0.75, 0.75]:
				_pinta(s, Vector3(xx, y0 + 0.2, -0.1), Vector3(0.3, 0.3, 1.6), 0.2, 0.2)
			var tub := Color(0.2, 0.2, 0.22)
			for xx in [-0.6, 0.6]:
				bloque(s, Vector3(xx, y0 + 0.6, 0.55), Vector3(0.07, 1.0, 0.07), tub)
				bloque(s, Vector3(xx, y0 + 0.6, -0.65), Vector3(0.07, 1.0, 0.07), tub)
				bloque(s, Vector3(xx, y0 + 1.1, -0.05), Vector3(0.07, 0.07, 1.3), tub)
			bloque(s, Vector3(0, y0 + 1.1, 0.55), Vector3(1.27, 0.07, 0.07), tub)
			bloque(s, Vector3(0, y0 + 1.1, -0.65), Vector3(1.27, 0.07, 0.07), tub)
			bloque(s, Vector3(0, y0 + 0.4, 0.0), Vector3(0.5, 0.6, 0.5), INTERIOR)
			if not q.has("asiento"):
				bloque(s, Vector3(0.0, y0 + 0.4, 0.0), Vector3(0.9, 0.5, 0.45), INTERIOR)
			_motor_visto(s, -1.15, y0 + 0.05, cfg)
			info["techo"] = y0 + 1.15
			info["ruedas"] = [Vector3(0.95, r, 1.25), Vector3(-0.95, r, 1.25), Vector3(1.0, r, -1.2), Vector3(-1.0, r, -1.2)]
			info["escapes"] = [Vector3(0.3, y0 + 0.5, -1.75), Vector3(-0.3, y0 + 0.5, -1.75)]
			info["ancho_rueda"] = 0.42
			info["largo"] = 3.4
			info["ancho"] = 1.6
		"pickup":
			r = 0.46
			var y0 := r + 0.2 + 0.06 * su
			_pinta(s, Vector3(0, y0 + 0.32, 0.9), Vector3(1.9, 0.64, 2.6), 0.15)
			info["techo"] = _cabina(s, 0.55, 1.5, 1.82, y0 + 0.64, 0.85, 0.35, 0.05, q)
			_puertas(s, 0.55, 1.4, 1.9, y0, 0.64, q)
			if capo_visible:
				_pinta(s, Vector3(0, y0 + 0.66, 1.75), Vector3(1.8, 0.05, 1.0))
			else:
				_motor_visto(s, 1.75, y0 + 0.35, cfg)
			# caja de carga
			_pinta(s, Vector3(0, y0 + 0.12, -1.3), Vector3(1.9, 0.24, 2.0))
			for xx in [-0.92, 0.92]:
				_pinta(s, Vector3(xx, y0 + 0.5, -1.3), Vector3(0.06, 0.55, 2.0))
			_pinta(s, Vector3(0, y0 + 0.5, -2.28), Vector3(1.9, 0.55, 0.06))
			_morro(s, 2.2, 1.9, y0 + 0.38, q)
			_cola(s, -2.32, 1.9, y0 + 0.5, q)
			info["ruedas"] = [Vector3(0.96, r, 1.5), Vector3(-0.96, r, 1.5), Vector3(0.96, r, -1.4), Vector3(-0.96, r, -1.4)]
			info["escapes"] = [Vector3(-0.98, info["techo"] + 0.35, 0.0), Vector3(0.98, info["techo"] + 0.35, 0.0)]
			info["largo"] = 4.6
			info["ancho"] = 1.9
		"prototipo":
			r = 0.44
			var y0 := r + 0.05 + 0.04 * su
			_pinta(s, Vector3(0, y0 + 0.25, 0), Vector3(2.0, 0.5, 4.4), 1.4, 0.3, 0.15)
			bloque(s, Vector3(0, y0 + 0.78, -0.2), Vector3(1.1, 0.55, 1.6), CRISTAL if not q.has("cristales") else INTERIOR, 0.6, 0.3, 0.12)
			for xx in [-0.9, 0.9]:
				_pinta(s, Vector3(xx, y0 + 0.5, -1.2), Vector3(0.35, 0.35, 1.2), 0.5, 0.0, 0.08)
				bloque(s, Vector3(xx * 1.05, y0 + 0.55, -0.55), Vector3(0.1, 0.18, 0.3), OSCURO)
			_pinta(s, Vector3(0, y0 + 0.95, -2.05), Vector3(1.9, 0.06, 0.45))
			for xx in [-0.8, 0.8]:
				bloque(s, Vector3(xx, y0 + 0.75, -2.05), Vector3(0.05, 0.4, 0.3), GRIS)
			for xx in [-0.6, 0.6]:
				bloque(s, Vector3(xx, y0 + 0.28, 2.18), Vector3(0.35, 0.08, 0.04), FARO)
			info["techo"] = y0 + 1.06
			info["ruedas"] = [Vector3(1.0, r, 1.45), Vector3(-1.0, r, 1.45), Vector3(1.0, r, -1.45), Vector3(-1.0, r, -1.45)]
			info["escapes"] = [Vector3(0.25, y0 + 0.3, -2.25), Vector3(-0.25, y0 + 0.3, -2.25)]
			info["ancho_rueda"] = 0.38
			info["largo"] = 4.4
			info["ancho"] = 2.0
		"camion":
			r = 0.6
			var y0 := r + 0.35 + 0.05 * su
			_pinta(s, Vector3(0, y0 + 0.2, 0), Vector3(2.3, 0.4, 7.0))
			info["techo"] = _cabina(s, 2.4, 2.0, 2.3, y0 + 0.4, 1.6, 0.25, 0.0, q)
			_puertas(s, 2.4, 1.8, 2.3, y0 + 0.4, 0.5, q)
			_morro(s, 3.42, 2.3, y0 + 0.6, q)
			bloque(s, Vector3(0, y0 + 1.55, -1.1), Vector3(2.4, 2.1, 4.6), Color(0.85, 0.85, 0.82))
			_pinta(s, Vector3(0, y0 + 1.1, -1.1), Vector3(2.42, 0.5, 4.62))
			_cola(s, -3.42, 2.3, y0 + 0.5, q)
			info["ruedas"] = [Vector3(1.1, r, 2.5), Vector3(-1.1, r, 2.5), Vector3(1.1, r, -1.2), Vector3(-1.1, r, -1.2),
				Vector3(1.1, r, -2.6), Vector3(-1.1, r, -2.6)]
			info["escapes"] = [Vector3(-1.15, info["techo"] + 0.6, 1.5)]
			info["ancho_rueda"] = 0.45
			info["largo"] = 7.0
			info["ancho"] = 2.4
		"barchetta":
			r = 0.38
			var y0 := r + 0.06 + 0.04 * su
			_pinta(s, Vector3(0, y0 + 0.22, 0), Vector3(1.75, 0.44, 4.1), 0.9, 0.5, 0.18)
			bloque(s, Vector3(0, y0 + 0.55, 0.35), Vector3(1.3, 0.25, 0.08), CRISTAL if not q.has("cristales") else INTERIOR)
			bloque(s, Vector3(0.38, y0 + 0.4, -0.2), Vector3(0.45, 0.4, 0.45), INTERIOR)
			if not q.has("asiento"):
				bloque(s, Vector3(-0.38, y0 + 0.4, -0.2), Vector3(0.45, 0.4, 0.45), INTERIOR)
			_pinta(s, Vector3(0.38, y0 + 0.55, -0.6), Vector3(0.4, 0.3, 0.6), 0.0, 0.4, 0.08)
			_morro(s, 2.05, 1.6, y0 + 0.2, q)
			_cola(s, -2.05, 1.6, y0 + 0.25, q)
			info["techo"] = y0 + 0.7
			info["ruedas"] = [Vector3(0.85, r, 1.4), Vector3(-0.85, r, 1.4), Vector3(0.85, r, -1.35), Vector3(-0.85, r, -1.35)]
			info["escapes"] = [Vector3(0.4, y0 + 0.1, -2.1), Vector3(-0.4, y0 + 0.1, -2.1)]
			info["largo"] = 4.1
			info["ancho"] = 1.75
		"furgo":
			r = 0.42
			var y0 := r + 0.15 + 0.05 * su
			_pinta(s, Vector3(0, y0 + 0.95, -0.2), Vector3(1.9, 1.9, 4.3), 0.0, 0.0, 0.05)
			_pinta(s, Vector3(0, y0 + 0.35, 2.05), Vector3(1.9, 0.7, 0.6), 0.25)
			if not q.has("cristales"):
				bloque(s, Vector3(0, y0 + 1.35, 1.94), Vector3(1.7, 0.7, 0.06), CRISTAL)
			_puertas(s, 1.4, 1.0, 1.9, y0 + 0.3, 1.2, q)
			_morro(s, 2.36, 1.8, y0 + 0.35, q)
			_cola(s, -2.36, 1.8, y0 + 0.4, q)
			info["techo"] = y0 + 1.9
			info["ruedas"] = [Vector3(0.95, r, 1.6), Vector3(-0.95, r, 1.6), Vector3(0.95, r, -1.6), Vector3(-0.95, r, -1.6)]
			info["escapes"] = [Vector3(-0.6, y0 + 0.05, -2.4)]
			info["largo"] = 4.8
			info["ancho"] = 1.9
		"ocho_ruedas":
			# blindado 8x8: casco bajo en cuña, cabina pequeña y cuatro ejes
			r = 0.46
			var y0 := r + 0.15 + 0.05 * su
			_pinta(s, Vector3(0, y0 + 0.35, -0.1), Vector3(2.15, 0.7, 6.0), 0.9, 0.5, 0.25)
			bloque(s, Vector3(0, y0 - 0.05, 0), Vector3(1.9, 0.2, 6.2), Color(0.12, 0.12, 0.13))
			info["techo"] = _cabina(s, 0.6, 2.2, 1.9, y0 + 0.7, 0.62, 0.7, 0.4, q)
			_pinta(s, Vector3(0, y0 + 0.75, -1.8), Vector3(1.9, 0.12, 1.9))
			for xx in [-1.09, 1.09]:
				bloque(s, Vector3(xx, y0 + 0.4, -0.1), Vector3(0.06, 0.12, 5.6), Color(0.15, 0.15, 0.16))
			for xx in [-0.65, 0.65]:
				bloque(s, Vector3(xx, y0 + 0.42, 3.0), Vector3(0.4, 0.12, 0.05), FARO)
			info["ruedas"] = [Vector3(1.02, r, 2.15), Vector3(-1.02, r, 2.15), Vector3(1.02, r, 0.85), Vector3(-1.02, r, 0.85),
				Vector3(1.02, r, -0.85), Vector3(-1.02, r, -0.85), Vector3(1.02, r, -2.15), Vector3(-1.02, r, -2.15)]
			info["escapes"] = [Vector3(0.7, y0 + 0.3, -3.15), Vector3(-0.7, y0 + 0.3, -3.15)]
			info["ancho_rueda"] = 0.34
			info["largo"] = 6.3
			info["ancho"] = 2.2
		"locomotora":
			# locomotora de vapor: bastidor, caldera, chimenea, cúpula, cabina y quitapiedras
			r = 0.55
			var y0 := r + 0.2 + 0.04 * su
			var negro := Color(0.08, 0.08, 0.09)
			bloque(s, Vector3(0, y0, 0), Vector3(1.9, 0.3, 6.6), negro)
			_pinta(s, Vector3(0, y0 + 0.85, 1.0), Vector3(1.45, 1.3, 3.6), 0.0, 0.0, 0.35)
			for zf in [0.0, 1.0, 2.0]:
				bloque(s, Vector3(0, y0 + 0.86, zf), Vector3(1.47, 1.28, 0.08), Color(0.8, 0.62, 0.2), 0.0, 0.0, 0.34)
			bloque(s, Vector3(0, y0 + 0.86, 2.82), Vector3(1.3, 1.2, 0.12), negro, 0.0, 0.0, 0.3)
			bloque(s, Vector3(0, y0 + 0.86, 2.9), Vector3(0.3, 0.3, 0.05), FARO)
			bloque(s, Vector3(0, y0 + 1.9, 2.3), Vector3(0.45, 0.8, 0.45), negro)
			bloque(s, Vector3(0, y0 + 2.35, 2.3), Vector3(0.6, 0.12, 0.6), negro)
			bloque(s, Vector3(0, y0 + 1.6, 0.9), Vector3(0.55, 0.35, 0.55), Color(0.8, 0.62, 0.2), 0.12, 0.12, 0.12)
			bloque(s, Vector3(0, y0 + 1.55, 0.2), Vector3(0.3, 0.25, 0.3), Color(0.8, 0.62, 0.2))
			_pinta(s, Vector3(0, y0 + 1.15, -1.6), Vector3(1.95, 1.9, 1.7))
			bloque(s, Vector3(0, y0 + 2.15, -1.6), Vector3(2.15, 0.12, 1.95), negro)
			for xx in [-0.99, 0.99]:
				bloque(s, Vector3(xx, y0 + 1.5, -1.45), Vector3(0.04, 0.55, 0.7), CRISTAL)
			bloque(s, Vector3(0, y0 + 1.5, -0.74), Vector3(1.4, 0.5, 0.04), CRISTAL)
			_pinta(s, Vector3(0, y0 + 0.65, -2.95), Vector3(1.8, 1.0, 1.0))
			bloque(s, Vector3(0, y0 + 1.2, -2.95), Vector3(1.6, 0.15, 0.9), Color(0.05, 0.05, 0.06))
			bloque(s, Vector3(0, r * 0.75, 3.35), Vector3(1.8, r * 1.1, 0.6), ROJO, 0.55, 0.0, 0.0)
			for xx in [-1.0, 1.0]:
				bloque(s, Vector3(xx * 1.02, r, 0.2), Vector3(0.05, 0.09, 3.0), CROMO)
				bloque(s, Vector3(xx * 0.98, y0 + 0.35, 2.4), Vector3(0.25, 0.3, 0.7), negro)
			info["techo"] = y0 + 2.25
			info["ruedas"] = [Vector3(0.95, r, 2.0), Vector3(-0.95, r, 2.0), Vector3(0.95, r, 0.4), Vector3(-0.95, r, 0.4),
				Vector3(0.95, r, -1.2), Vector3(-0.95, r, -1.2), Vector3(0.95, r, -2.8), Vector3(-0.95, r, -2.8)]
			info["escapes"] = [Vector3(0, y0 + 2.45, 2.3)]
			info["ancho_rueda"] = 0.3
			info["largo"] = 6.8
			info["ancho"] = 2.1
		"tren_bala":
			# morro afilado blanco con franja pintable, faldones bajos y pantógrafo
			r = 0.42
			var y0 := r + 0.05 + 0.03 * su
			var blanco := Color(0.93, 0.94, 0.95)
			bloque(s, Vector3(0, y0 + 0.55, -0.6), Vector3(2.1, 1.1, 5.4), blanco, 0.0, 0.1, 0.12)
			bloque(s, Vector3(0, y0 + 0.4, 2.9), Vector3(2.1, 0.8, 1.7), blanco, 1.5, 0.0, 0.25)
			bloque(s, Vector3(0, y0 + 1.25, -0.6), Vector3(1.9, 0.3, 5.3), blanco, 0.0, 0.0, 0.3)
			_pinta(s, Vector3(0, y0 + 0.45, -0.6), Vector3(2.12, 0.18, 5.42))
			_pinta(s, Vector3(0, y0 + 0.36, 2.9), Vector3(2.12, 0.14, 1.6), 1.4, 0.0, 0.2)
			bloque(s, Vector3(0, y0 + 0.95, 1.95), Vector3(1.4, 0.35, 0.6), CRISTAL, 0.5, 0.0, 0.2)
			for xx in [-1.06, 1.06]:
				for zz in [-2.6, -1.6, -0.6, 0.4]:
					bloque(s, Vector3(xx, y0 + 0.95, zz), Vector3(0.03, 0.3, 0.7), CRISTAL)
			bloque(s, Vector3(0, y0 + 0.08, -0.4), Vector3(2.0, 0.16, 6.6), Color(0.25, 0.27, 0.3))
			bloque(s, Vector3(0, y0 + 0.3, 3.75), Vector3(0.6, 0.1, 0.05), FARO)
			info["techo"] = y0 + 1.4
			bloque(s, Vector3(0, y0 + 1.47, -1.5), Vector3(0.6, 0.12, 0.4), GRIS)
			bloque(s, Vector3(0, y0 + 1.8, -1.3), Vector3(0.05, 0.7, 0.05), GRIS)
			bloque(s, Vector3(0, y0 + 2.15, -1.1), Vector3(1.2, 0.05, 0.08), CROMO)
			info["ruedas"] = [Vector3(0.85, r, 2.0), Vector3(-0.85, r, 2.0), Vector3(0.85, r, 0.2), Vector3(-0.85, r, 0.2),
				Vector3(0.85, r, -1.6), Vector3(-0.85, r, -1.6), Vector3(0.85, r, -2.9), Vector3(-0.85, r, -2.9)]
			info["escapes"] = []
			info["ancho_rueda"] = 0.26
			info["largo"] = 7.2
			info["ancho"] = 2.1
		"cosechadora":
			# cosechadora: cabezal ancho con molinete, sinfín y dedos de corte, embocador inclinado, cabina con
			# escalera y plataforma, tolva de grano con alzas, sinfín de descarga plegado y motor detrás con criba giratoria
			r = 0.8
			var y0 := r + 0.3
			var verde2 := Color(0.15, 0.42, 0.17)
			var oscuro := Color(0.08, 0.08, 0.09)
			var acero := Color(0.55, 0.56, 0.58)
			var amarillo2 := Color(0.95, 0.78, 0.12)
			# cuerpo principal (pintable) con rejillas, puertas de servicio y franjas
			_pinta(s, Vector3(0, y0 + 1.2, -0.9), Vector3(3.0, 2.4, 4.6), 0.15, 0.25, 0.1)
			bloque(s, Vector3(0, y0 + 0.02, -0.9), Vector3(2.4, 0.3, 4.4), oscuro)
			for xx in [-1.51, 1.51]:
				for k in 7:
					bloque(s, Vector3(xx, y0 + 1.6, -2.7 + k * 0.17), Vector3(0.04, 0.9, 0.06), oscuro)      # rejilla del motor
				bloque(s, Vector3(xx, y0 + 0.9, -0.4), Vector3(0.035, 1.5, 0.03), oscuro * 2.0)            # puertas de servicio
				bloque(s, Vector3(xx, y0 + 0.9, 0.6), Vector3(0.035, 1.5, 0.03), oscuro * 2.0)
				bloque(s, Vector3(xx, y0 + 1.66, 0.1), Vector3(0.035, 0.03, 1.0), oscuro * 2.0)
				bloque(s, Vector3(xx, y0 + 0.3, -0.9), Vector3(0.04, 0.12, 4.4), amarillo2)               # franja
				bloque(s, Vector3(xx * 1.01, y0 + 1.2, 0.1), Vector3(0.03, 0.08, 0.22), acero)            # tirador
			# motor detrás: criba giratoria redonda, esparcidor de paja y pilotos
			_tubo(s, Vector3(1.52, y0 + 1.7, -2.3), Vector3(1.62, y0 + 1.7, -2.3), 0.5, 0.5, oscuro)
			for k in 6:
				var ang := k * TAU / 6.0
				bloque(s, Vector3(1.63, y0 + 1.7 + sin(ang) * 0.25, -2.3 + cos(ang) * 0.25), Vector3(0.02, 0.06, 0.06), acero)
			bloque(s, Vector3(0, y0 - 0.15, -3.45), Vector3(2.2, 0.35, 0.9), acero, 0.0, 0.5, 0.0)
			for k in 5:
				bloque(s, Vector3(-0.8 + k * 0.4, y0 - 0.32, -3.6), Vector3(0.05, 0.05, 0.7), oscuro)
			for xx in [-1.2, 1.2]:
				bloque(s, Vector3(xx, y0 + 1.9, -3.22), Vector3(0.25, 0.18, 0.05), Color(0.9, 0.08, 0.05))
				bloque(s, Vector3(xx, y0 + 1.6, -3.22), Vector3(0.25, 0.1, 0.05), Color(1.0, 0.55, 0.05))
			for k in 8:
				bloque(s, Vector3(-1.05 + k * 0.3, y0 + 0.75, -3.22), Vector3(0.15, 0.6, 0.04), Color(0.9, 0.1, 0.05) if k % 2 == 0 else Color(0.95, 0.95, 0.95))
			# tolva de grano con alzas inclinadas y el grano asomando
			bloque(s, Vector3(0, y0 + 2.75, -1.4), Vector3(2.7, 0.7, 2.6), verde2)
			for xx in [-1.0, 1.0]:
				bloque(s, Vector3(xx * 1.55, y0 + 3.4, -1.4), Vector3(0.08, 0.6, 2.6), verde2 * 1.1)
			bloque(s, Vector3(0, y0 + 3.4, -0.08), Vector3(3.1, 0.6, 0.08), verde2 * 1.1)
			bloque(s, Vector3(0, y0 + 3.4, -2.72), Vector3(3.1, 0.6, 0.08), verde2 * 1.1)
			bloque(s, Vector3(0, y0 + 3.3, -1.4), Vector3(2.9, 0.25, 2.5), Color(0.86, 0.7, 0.3), 0.0, 0.0, 0.6)
			# sinfín de descarga plegado por el lado izquierdo, con su codo y su boca
			_tubo(s, Vector3(-1.6, y0 + 2.3, -2.6), Vector3(-1.6, y0 + 3.2, -2.6), 0.2, 0.2, verde2)
			_tubo(s, Vector3(-1.6, y0 + 3.2, -2.6), Vector3(-1.75, y0 + 3.3, 1.9), 0.2, 0.2, verde2)
			_tubo(s, Vector3(-1.75, y0 + 3.3, 1.9), Vector3(-1.75, y0 + 2.9, 2.2), 0.2, 0.14, oscuro)
			for zz in [-1.4, 0.0, 1.2]:
				bloque(s, Vector3(-1.66, y0 + 2.9, zz), Vector3(0.12, 0.6, 0.12), acero)
			# escape con sombrerete
			_tubo(s, Vector3(1.0, y0 + 2.4, -2.5), Vector3(1.0, y0 + 3.8, -2.5), 0.11, 0.11, Color(0.2, 0.2, 0.2))
			bloque(s, Vector3(1.0, y0 + 3.85, -2.5), Vector3(0.28, 0.04, 0.28), Color(0.15, 0.15, 0.15))
			# cabina: cristal con montantes, techo volado, faros de trabajo, rotativo y retrovisores
			bloque(s, Vector3(0, y0 + 2.45, 1.25), Vector3(2.4, 0.15, 2.1), oscuro)                     # plataforma
			bloque(s, Vector3(0, y0 + 3.2, 1.2), Vector3(1.9, 1.35, 1.6), CRISTAL, 0.25, 0.0, 0.0)
			for xx in [-0.95, 0.95]:
				for zz in [0.42, 1.98]:
					bloque(s, Vector3(xx, y0 + 3.2, zz), Vector3(0.07, 1.4, 0.07), oscuro)
			bloque(s, Vector3(0, y0 + 2.6, 1.2), Vector3(1.95, 0.18, 1.65), verde2)
			bloque(s, Vector3(0, y0 + 3.95, 1.3), Vector3(2.2, 0.16, 2.0), Color(0.92, 0.92, 0.9))
			for xx in [-0.8, -0.3, 0.3, 0.8]:
				bloque(s, Vector3(xx, y0 + 3.92, 2.32), Vector3(0.28, 0.14, 0.06), FARO)
			bloque(s, Vector3(0.75, y0 + 4.12, 0.6), Vector3(0.2, 0.2, 0.2), Color(1.0, 0.55, 0.05))
			for xx in [-1.0, 1.0]:
				_tubo(s, Vector3(xx * 0.95, y0 + 3.6, 2.0), Vector3(xx * 1.45, y0 + 3.5, 2.2), 0.025, 0.025, oscuro)
				bloque(s, Vector3(xx * 1.5, y0 + 3.4, 2.2), Vector3(0.05, 0.4, 0.22), oscuro)
				bloque(s, Vector3(xx * 1.52, y0 + 3.4, 2.2), Vector3(0.02, 0.33, 0.17), CRISTAL)
			# escalera de subida a la cabina con pasamanos
			for k in 5:
				bloque(s, Vector3(-1.3, 0.55 + k * 0.42, 2.25), Vector3(0.5, 0.05, 0.22), acero)
			for zz in [2.13, 2.37]:
				bloque(s, Vector3(-1.56, 1.4, zz), Vector3(0.04, 2.3, 0.04), acero)
			_tubo(s, Vector3(-1.2, y0 + 2.55, 2.3), Vector3(-1.2, y0 + 3.4, 2.3), 0.025, 0.025, amarillo2)
			_tubo(s, Vector3(-1.2, y0 + 3.4, 2.3), Vector3(-1.2, y0 + 3.4, 0.5), 0.025, 0.025, amarillo2)
			# guardabarros de las ruedas motrices
			for xx in [-1.35, 1.35]:
				bloque(s, Vector3(xx, r * 2.0 + 0.12, 1.3), Vector3(0.65, 0.08, 1.9), verde2, 0.3, 0.3, 0.0)
			# embocador inclinado del cabezal al cuerpo
			var d_emb := Vector3(0, 1.0, -1.5).normalized()
			_caja_orientada(s, Vector3(0, y0 + 0.45, 2.15), Vector3(0.62, 0, 0), Vector3(0, d_emb.z, -d_emb.y) * -0.38, d_emb * 0.95, verde2 * 0.9)
			for k in 3:
				_caja_orientada(s, Vector3(0, y0 + 0.45, 2.15) + d_emb * (-0.6 + k * 0.6), Vector3(0.64, 0, 0), Vector3(0, d_emb.z, -d_emb.y) * -0.4, d_emb * 0.04, oscuro)
			# cabezal: pared trasera, bandeja, dedos de corte, puntas divisoras, sinfín con espiras
			bloque(s, Vector3(0, y0 + 0.25, 2.75), Vector3(6.0, 1.2, 0.12), verde2 * 0.95)
			bloque(s, Vector3(0, y0 - 0.38, 3.35), Vector3(6.0, 0.08, 1.25), acero * 0.8)
			for k in 40:
				bloque(s, Vector3(-2.92 + k * 0.15, y0 - 0.4, 4.06), Vector3(0.05, 0.05, 0.28), acero * 1.2)
			bloque(s, Vector3(0, y0 - 0.38, 3.96), Vector3(6.0, 0.06, 0.08), oscuro)
			for xx in [-3.05, 3.05]:
				bloque(s, Vector3(xx, y0 + 0.05, 3.3), Vector3(0.1, 0.95, 1.3), verde2)
				_tubo(s, Vector3(xx, y0 - 0.3, 3.9), Vector3(xx, y0 - 0.45, 4.7), 0.22, 0.02, amarillo2)
			_tubo(s, Vector3(-2.9, y0 - 0.05, 3.1), Vector3(2.9, y0 - 0.05, 3.1), 0.22, 0.22, acero)
			for k in 22:
				var xs := -2.7 + k * 0.26
				var ang2 := k * 1.1
				bloque(s, Vector3(xs, y0 - 0.05 + sin(ang2) * 0.2, 3.1 + cos(ang2) * 0.2), Vector3(0.04, 0.16, 0.16), acero * 1.2)
			# molinete: brazos, tubo central y seis palas con púas
			for xx in [-2.9, 2.9]:
				_tubo(s, Vector3(xx, y0 + 0.9, 2.8), Vector3(xx, y0 + 0.75, 3.55), 0.05, 0.05, verde2)
				_tubo(s, Vector3(xx, y0 + 0.75, 3.55), Vector3(xx * 1.01, y0 + 0.75, 3.55), 0.5, 0.5, Color(0.85, 0.2, 0.12))
			_tubo(s, Vector3(-2.9, y0 + 0.75, 3.55), Vector3(2.9, y0 + 0.75, 3.55), 0.07, 0.07, acero)
			for k in 6:
				var ang := k * TAU / 6.0
				var cy := y0 + 0.75 + cos(ang) * 0.5
				var cz := 3.55 + sin(ang) * 0.5
				bloque(s, Vector3(0, cy, cz), Vector3(5.8, 0.06, 0.06), Color(0.9, 0.2, 0.12))
				for m in 10:
					bloque(s, Vector3(-2.6 + m * 0.58, cy - 0.12, cz), Vector3(0.02, 0.24, 0.02), oscuro)
			info["techo"] = y0 + 4.0
			info["ruedas"] = [Vector3(1.35, r, 1.3), Vector3(-1.35, r, 1.3), Vector3(1.3, 0.55, -2.6), Vector3(-1.3, 0.55, -2.6)]
			info["escapes"] = [Vector3(1.0, y0 + 3.9, -2.5)]
			info["ancho_rueda"] = 0.55
			info["largo"] = 7.6
			info["ancho"] = 3.0
		"furgoneta_helados":
			# furgoneta de helados clásica: cabina con parabrisas y ventanillas, puertas marcadas, escaparate lateral abierto
			# con mostrador y toldo, portón trasero con cristales, pegatinas de helados, altavoz de la musiquilla y el cucurucho
			r = 0.38
			var y0 := r + 0.18 + 0.04 * su
			var crema := Color(0.97, 0.95, 0.9)
			var rosa := Color(1.0, 0.45, 0.65)
			var oscuro2 := Color(0.07, 0.07, 0.08)
			# caja de venta (pintable) y cabina
			_pinta(s, Vector3(0, y0 + 1.05, -0.55), Vector3(1.95, 2.1, 3.4), 0.12, 0.08, 0.08)
			_pinta(s, Vector3(0, y0 + 0.5, 1.55), Vector3(1.9, 1.0, 1.4), 0.5, 0.0, 0.06)              # morro y puertas
			bloque(s, Vector3(0, y0 + 1.32, 1.25), Vector3(1.86, 0.65, 0.9), crema, 0.3, 0.0, 0.08)     # techo de la cabina
			var d_pb := Vector3(0, 0.56, -0.3).normalized()
			_caja_orientada(s, Vector3(0, y0 + 1.3, 1.62), Vector3(0.8, 0, 0), d_pb * 0.29, Vector3(0, d_pb.z, -d_pb.y) * -0.025, CRISTAL)   # parabrisas inclinado
			for xx in [-0.94, 0.94]:
				bloque(s, Vector3(xx * 1.005, y0 + 1.3, 1.2), Vector3(0.03, 0.45, 0.55), CRISTAL) # ventanillas
				bloque(s, Vector3(xx * 1.01, y0 + 0.62, 1.6), Vector3(0.02, 0.9, 0.02), oscuro2)           # junta de la puerta
				bloque(s, Vector3(xx * 1.01, y0 + 0.62, 0.88), Vector3(0.02, 1.3, 0.02), oscuro2)
				bloque(s, Vector3(xx * 1.015, y0 + 0.95, 1.05), Vector3(0.03, 0.04, 0.14), CROMO)        # tirador
				bloque(s, Vector3(xx * 1.12, y0 + 1.25, 1.65), Vector3(0.06, 0.22, 0.15), oscuro2)        # retrovisor
				bloque(s, Vector3(xx * 1.05, y0 + 1.25, 1.62), Vector3(0.14, 0.03, 0.03), oscuro2)
			# frontal: calandra, faros redondos, intermitentes, parachoques cromados y matrícula
			bloque(s, Vector3(0, y0 + 0.42, 2.26), Vector3(0.9, 0.32, 0.04), oscuro2)
			for k in 4:
				bloque(s, Vector3(0, y0 + 0.31 + k * 0.075, 2.28), Vector3(0.86, 0.02, 0.02), CROMO)
			for xx in [-0.68, 0.68]:
				_tubo(s, Vector3(xx, y0 + 0.45, 2.24), Vector3(xx, y0 + 0.45, 2.3), 0.13, 0.13, FARO)
				bloque(s, Vector3(xx * 1.2, y0 + 0.22, 2.25), Vector3(0.14, 0.07, 0.05), Color(1.0, 0.6, 0.1))
			bloque(s, Vector3(0, y0 + 0.08, 2.32), Vector3(2.0, 0.16, 0.14), CROMO)
			bloque(s, Vector3(0, y0 + 0.1, 2.4), Vector3(0.5, 0.11, 0.02), crema)
			bloque(s, Vector3(0, y0 + 0.08, -2.3), Vector3(2.0, 0.16, 0.14), CROMO)
			# pasos de rueda oscuros y faldón con la banda de colores
			for xx in [-0.99, 0.99]:
				for zz in [1.45, -1.6]:
					bloque(s, Vector3(xx, r + 0.15, zz), Vector3(0.03, 0.35, 0.95), oscuro2)
				for k in 12:
					bloque(s, Vector3(xx * 1.005, y0 + 0.22, -2.1 + k * 0.29), Vector3(0.02, 0.18, 0.27), rosa if k % 2 == 0 else crema)
			# escaparate de la derecha: hueco oscuro, mostrador, vitrina de helados, toldo a rayas y portón levantado
			bloque(s, Vector3(0.98, y0 + 1.25, -0.55), Vector3(0.04, 0.85, 2.0), oscuro2)
			bloque(s, Vector3(1.08, y0 + 0.82, -0.55), Vector3(0.22, 0.06, 2.1), CROMO)
			for k in 6:
				bloque(s, Vector3(0.88, y0 + 0.9, -1.35 + k * 0.32), Vector3(0.16, 0.1, 0.26),
					[Color(1.0, 0.75, 0.85), Color(0.95, 0.9, 0.6), Color(0.55, 0.35, 0.2), Color(0.7, 0.95, 0.75), Color(1.0, 0.95, 0.95), Color(0.75, 0.55, 0.95)][k])
			bloque(s, Vector3(0.75, y0 + 1.25, -0.55), Vector3(0.03, 0.7, 1.9), CRISTAL)
			for k in 7:
				bloque(s, Vector3(1.32, y0 + 1.78, -1.45 + k * 0.3), Vector3(0.62, 0.05, 0.3), rosa if k % 2 == 0 else crema)
				bloque(s, Vector3(1.62, y0 + 1.68, -1.45 + k * 0.3), Vector3(0.05, 0.18, 0.3), rosa if k % 2 == 0 else crema)
			for zz in [-1.55, 0.45]:
				_tubo(s, Vector3(0.99, y0 + 1.7, zz), Vector3(1.6, y0 + 1.75, zz), 0.02, 0.02, CROMO)
			# ventanita de la izquierda y pegatinas con helados y polos
			bloque(s, Vector3(-0.99, y0 + 1.3, -0.3), Vector3(0.03, 0.55, 0.9), CRISTAL)
			for k in 3:
				var zp := -1.6 + k * 0.45
				_tubo(s, Vector3(-0.99, y0 + 0.75, zp), Vector3(-1.0, y0 + 0.75, zp), 0.14, 0.14, [rosa, Color(0.6, 0.85, 1.0), Color(1.0, 0.85, 0.3)][k])
				bloque(s, Vector3(-0.995, y0 + 0.52, zp), Vector3(0.02, 0.22, 0.05), Color(0.85, 0.65, 0.4))
			bloque(s, Vector3(-0.995, y0 + 1.75, -0.55), Vector3(0.02, 0.16, 2.6), rosa)
			# portón trasero de dos hojas con cristales y pilotos
			bloque(s, Vector3(0, y0 + 1.05, -2.27), Vector3(0.02, 1.8, 0.03), oscuro2)
			for xx in [-0.45, 0.45]:
				bloque(s, Vector3(xx, y0 + 1.45, -2.27), Vector3(0.6, 0.5, 0.03), CRISTAL)
				bloque(s, Vector3(xx * 1.95, y0 + 0.55, -2.27), Vector3(0.12, 0.4, 0.04), Color(0.9, 0.08, 0.06))
			bloque(s, Vector3(0.22, y0 + 1.0, -2.29), Vector3(0.1, 0.04, 0.03), CROMO)
			# techo: baca, altavoz de la musiquilla y el cucurucho gigante
			info["techo"] = y0 + 2.12
			for xx in [-0.8, 0.8]:
				bloque(s, Vector3(xx, y0 + 2.16, -0.55), Vector3(0.05, 0.06, 3.0), CROMO)
			bloque(s, Vector3(0, y0 + 2.2, 0.75), Vector3(0.4, 0.25, 0.3), oscuro2)
			_tubo(s, Vector3(0, y0 + 2.3, 0.85), Vector3(0, y0 + 2.4, 1.35), 0.1, 0.3, Color(0.9, 0.9, 0.92))
			_tubo(s, Vector3(0, y0 + 2.1, -0.8), Vector3(0, y0 + 3.2, -0.8), 0.08, 0.55, Color(0.85, 0.6, 0.3))
			for k in 4:
				_tubo(s, Vector3(0, y0 + 2.35 + k * 0.22, -0.8), Vector3(0, y0 + 2.37 + k * 0.22, -0.8), 0.15 + k * 0.1, 0.16 + k * 0.1, Color(0.7, 0.45, 0.2))
			_tubo(s, Vector3(0, y0 + 3.2, -0.8), Vector3(0, y0 + 3.75, -0.8), 0.6, 0.35, Color(1.0, 0.75, 0.85))
			_tubo(s, Vector3(0, y0 + 3.75, -0.8), Vector3(0, y0 + 4.05, -0.8), 0.35, 0.05, crema)
			bloque(s, Vector3(0.12, y0 + 4.1, -0.8), Vector3(0.12, 0.12, 0.12), Color(0.85, 0.05, 0.1))
			info["ruedas"] = [Vector3(0.85, r, 1.45), Vector3(-0.85, r, 1.45), Vector3(0.85, r, -1.6), Vector3(-0.85, r, -1.6)]
			info["escapes"] = [Vector3(-0.6, y0 + 0.05, -2.3)]
			info["ancho_rueda"] = 0.24
			info["largo"] = 4.7
			info["ancho"] = 1.95
		"camion_minero":
			# dumper de mina: ruedas de 3 m, caja basculante enorme y cabina subida a un lado con escalera
			r = 1.5
			var y0 := r * 2.0 + 0.2
			var amarillo := Color(0.92, 0.72, 0.1)
			bloque(s, Vector3(0, r + 0.2, 0), Vector3(2.6, 1.0, 8.0), Color(0.15, 0.15, 0.16))
			_pinta(s, Vector3(0, y0 + 1.5, -1.0), Vector3(5.6, 2.6, 7.0), 0.0, 0.0, 0.1)        # caja
			bloque(s, Vector3(0, y0 + 2.9, 3.6), Vector3(5.6, 0.25, 1.6), amarillo)                # visera de la caja
			bloque(s, Vector3(0, y0 + 0.2, 3.4), Vector3(5.0, 1.0, 1.6), amarillo)                 # morro
			bloque(s, Vector3(0, y0 + 0.2, 4.22), Vector3(3.0, 0.8, 0.05), CROMO)
			bloque(s, Vector3(-1.6, y0 + 1.6, 3.6), Vector3(1.6, 1.5, 1.4), amarillo)              # cabina a la izquierda
			bloque(s, Vector3(-1.6, y0 + 1.75, 4.31), Vector3(1.3, 0.8, 0.04), CRISTAL)
			for k in 5:
				bloque(s, Vector3(2.0, 0.6 + k * 0.6, 4.25), Vector3(0.8, 0.06, 0.25), Color(0.2, 0.2, 0.2))   # escalera
			for xx in [-1.9, 1.9]:
				bloque(s, Vector3(xx, y0 + 0.4, 4.25), Vector3(0.4, 0.25, 0.04), FARO)
			info["techo"] = y0 + 3.0
			info["ruedas"] = [Vector3(2.0, r, 2.9), Vector3(-2.0, r, 2.9), Vector3(2.0, r, -2.6), Vector3(-2.0, r, -2.6)]
			info["escapes"] = [Vector3(1.0, y0 + 2.6, 2.4)]
			info["ancho_rueda"] = 1.1
			info["largo"] = 9.0
			info["ancho"] = 5.8
		"cisterna":
			# cabeza tractora y cisterna de 3000 L
			r = 0.5
			var y0 := r + 0.2 + 0.04 * su
			bloque(s, Vector3(0, y0, -0.2), Vector3(1.6, 0.25, 7.4), Color(0.1, 0.1, 0.11))
			_pinta(s, Vector3(0, y0 + 0.95, 2.6), Vector3(2.2, 1.7, 1.9), 0.0, 0.25, 0.15)
			info["techo"] = y0 + 1.8
			bloque(s, Vector3(0, y0 + 1.4, 3.56), Vector3(1.9, 0.7, 0.04), CRISTAL)
			for xx in [-1.11, 1.11]:
				bloque(s, Vector3(xx, y0 + 1.35, 2.7), Vector3(0.04, 0.6, 0.9), CRISTAL)
			bloque(s, Vector3(0, y0 + 0.5, 3.62), Vector3(1.6, 0.55, 0.06), CROMO)
			for xx in [-0.75, 0.75]:
				bloque(s, Vector3(xx, y0 + 0.5, 3.64), Vector3(0.3, 0.2, 0.04), FARO)
			bloque(s, Vector3(0.9, y0 + 2.1, 1.75), Vector3(0.16, 1.6, 0.16), CROMO)
			_tubo(s, Vector3(0, y0 + 1.3, 1.4), Vector3(0, y0 + 1.3, -3.7), 1.05, 1.05, Color(0.82, 0.84, 0.86))
			for zz in [1.0, -0.6, -2.2, -3.5]:
				_tubo(s, Vector3(0, y0 + 1.3, zz), Vector3(0, y0 + 1.3, zz - 0.12), 1.09, 1.09, Color(0.5, 0.52, 0.54))
			_pinta(s, Vector3(0, y0 + 1.3, -1.15), Vector3(2.16, 0.22, 4.6))
			bloque(s, Vector3(0, y0 + 2.42, -1.2), Vector3(0.6, 0.06, 4.4), GRIS)
			bloque(s, Vector3(-1.0, y0 + 1.6, -3.0), Vector3(0.5, 0.5, 0.03), Color(0.95, 0.55, 0.1))
			info["ruedas"] = [Vector3(1.0, r, 2.6), Vector3(-1.0, r, 2.6), Vector3(1.0, r, -1.9), Vector3(-1.0, r, -1.9), Vector3(1.0, r, -3.0), Vector3(-1.0, r, -3.0)]
			info["escapes"] = [Vector3(0.9, y0 + 2.95, 1.75)]
			info["ancho_rueda"] = 0.36
			info["largo"] = 7.6
			info["ancho"] = 2.2
		"autobus":
			# autobús urbano de 12 m: caja larga, ventanillas en fila, puertas y letrero
			r = 0.5
			var y0 := r + 0.1 + 0.03 * su
			_pinta(s, Vector3(0, y0 + 1.45, 0), Vector3(2.5, 2.7, 11.6), 0.15, 0.1, 0.12)
			info["techo"] = y0 + 2.8
			for xx in [-1.26, 1.26]:
				bloque(s, Vector3(xx, y0 + 1.95, -0.2), Vector3(0.03, 1.0, 10.4), CRISTAL)
				for k in 8:
					bloque(s, Vector3(xx * 1.005, y0 + 1.95, -4.8 + k * 1.3), Vector3(0.03, 1.02, 0.12), Color(0.15, 0.15, 0.16))
			for zd in [4.2, -0.5]:
				bloque(s, Vector3(1.27, y0 + 1.2, zd), Vector3(0.03, 2.2, 1.1), Color(0.2, 0.25, 0.27))
			bloque(s, Vector3(0, y0 + 1.75, 5.81), Vector3(2.3, 1.5, 0.03), CRISTAL)
			bloque(s, Vector3(0, y0 + 2.65, 5.82), Vector3(1.6, 0.3, 0.03), Color(0.95, 0.6, 0.1))
			for xx in [-0.9, 0.9]:
				bloque(s, Vector3(xx, y0 + 0.55, 5.82), Vector3(0.35, 0.18, 0.03), FARO)
			bloque(s, Vector3(0, y0 + 3.0, -1.0), Vector3(1.6, 0.35, 2.4), GRIS)
			bloque(s, Vector3(0, y0 + 0.3, -5.82), Vector3(2.3, 0.3, 0.03), Color(0.6, 0.1, 0.08))
			info["ruedas"] = [Vector3(1.08, r, 3.9), Vector3(-1.08, r, 3.9), Vector3(1.08, r, -3.0), Vector3(-1.08, r, -3.0)]
			info["escapes"] = [Vector3(-0.9, y0 + 0.1, -5.9)]
			info["ancho_rueda"] = 0.36
			info["largo"] = 11.8
			info["ancho"] = 2.5
		"tanque_ligero", "tanque_medio", "tanque_pesado":
			# tanques: casco con glacis inclinado, orugas con ruedas de rodadura, torreta y cañón
			var k: float = {"tanque_ligero": 1.0, "tanque_medio": 1.25, "tanque_pesado": 1.5}[tipo]
			r = 0.38 * k
			var verde := Color(0.32, 0.36, 0.22)
			var y0 := r * 2.0 + 0.05
			var L := 4.8 * k
			var A := 2.5 * k
			_pinta(s, Vector3(0, y0 + 0.35 * k, 0), Vector3(A * 0.82, 0.7 * k, L), 0.9 * k, 0.4 * k, 0.15)
			bloque(s, Vector3(0, y0 - 0.05, 0), Vector3(A * 0.7, 0.3 * k, L * 0.9), verde * 0.8)
			for lado in [-1.0, 1.0]:
				var xo: float = lado * A * 0.42
				bloque(s, Vector3(xo, r, 0), Vector3(0.55 * k, r * 2.05, L * 0.95), Color(0.12, 0.12, 0.11), 0.35 * k, 0.35 * k, 0.0)
				for j in 5:
					var zr := lerpf(-L * 0.36, L * 0.36, j / 4.0)
					_tubo(s, Vector3(xo + lado * 0.29 * k, r * 0.9, zr), Vector3(xo + lado * 0.31 * k, r * 0.9, zr), r * 0.75, r * 0.75, Color(0.25, 0.27, 0.2))
				var zz := -L * 0.45
				while zz < L * 0.45:
					bloque(s, Vector3(xo, 0.04, zz), Vector3(0.58 * k, 0.08, 0.16 * k), Color(0.3, 0.3, 0.3))
					zz += 0.35 * k
				bloque(s, Vector3(xo, r * 2.1 + 0.02, 0), Vector3(0.62 * k, 0.06, L * 0.97), verde)       # guardabarros
			var yt := y0 + 0.7 * k
			_pinta(s, Vector3(0, yt + 0.35 * k, -0.2 * k), Vector3(1.7 * k, 0.7 * k, 2.1 * k), 0.35 * k, 0.25 * k, 0.3 * k)
			bloque(s, Vector3(0.35 * k, yt + 0.82 * k, -0.6 * k), Vector3(0.4 * k, 0.25 * k, 0.4 * k), verde * 0.85)      # escotilla
			_tubo(s, Vector3(0, yt + 0.35 * k, 0.8 * k), Vector3(0, yt + 0.4 * k, 0.8 * k + 2.6 * k), 0.14 * k, 0.11 * k, verde * 0.7)
			_tubo(s, Vector3(0, yt + 0.4 * k, 0.8 * k + 2.4 * k), Vector3(0, yt + 0.4 * k, 0.8 * k + 2.65 * k), 0.19 * k, 0.19 * k, verde * 0.6)
			info["techo"] = yt + 0.95 * k
			info["ruedas"] = [Vector3(A * 0.42, r, L * 0.35), Vector3(-A * 0.42, r, L * 0.35), Vector3(A * 0.42, r, -L * 0.35), Vector3(-A * 0.42, r, -L * 0.35)]
			info["escapes"] = [Vector3(A * 0.3, y0 + 0.4 * k, -L * 0.5), Vector3(-A * 0.3, y0 + 0.4 * k, -L * 0.5)]
			info["ancho_rueda"] = 0.55 * k
			info["largo"] = L
			info["ancho"] = A
			info["ruedas_visibles"] = false
			info["orugas_propias"] = true
		"moto_engranaje":
			# dos ruedas enormes en línea, horquillas y la cabina arriba del todo
			r = 0.85
			var y0 := r
			bloque(s, Vector3(0, y0, 0), Vector3(0.35, 0.3, 2.6), Color(0.15, 0.15, 0.16))
			for zz in [1.45, -1.45]:
				for xx in [-0.32, 0.32]:
					bloque(s, Vector3(xx, y0 + 0.75, zz * 0.75), Vector3(0.08, 1.9, 0.08), CROMO)
			_pinta(s, Vector3(0, y0 + 1.95, 0), Vector3(1.15, 1.05, 1.6), 0.35, 0.25, 0.25)
			bloque(s, Vector3(0, y0 + 2.15, 0.76), Vector3(0.9, 0.5, 0.04), CRISTAL)
			for xx in [-0.585, 0.585]:
				bloque(s, Vector3(xx, y0 + 2.15, 0.0), Vector3(0.03, 0.45, 0.9), CRISTAL)
			bloque(s, Vector3(0, y0 + 1.55, 0.85), Vector3(0.25, 0.18, 0.05), FARO)
			info["techo"] = y0 + 2.5
			info["ruedas"] = [Vector3(0, r, 1.45), Vector3(0, r, -1.45)]
			info["escapes"] = [Vector3(0.25, y0 + 0.2, -0.9)]
			info["ancho_rueda"] = 0.36
			info["largo"] = 3.2
			info["ancho"] = 1.2
		"transformer":
			# robot de 10 m hecho de piezas de coche: piernas, cadera, pecho con calandra, brazos y cabeza
			r = 0.6
			var gris := Color(0.45, 0.47, 0.5)
			var oscuro := Color(0.18, 0.19, 0.21)
			for lado in [-1.0, 1.0]:
				var xl: float = lado * 0.95
				bloque(s, Vector3(xl, 0.25, 0.25), Vector3(1.1, 0.5, 1.7), oscuro)                     # pie
				_pinta(s, Vector3(xl, 1.9, 0), Vector3(0.95, 2.8, 1.0), 0.1, 0.1, 0.1)                   # espinilla
				_tubo(s, Vector3(xl - 0.55 * lado, 2.0, 0), Vector3(xl - 0.75 * lado, 2.0, 0), 0.55, 0.55, Color(0.08, 0.08, 0.08))   # rueda en la pierna
				_tubo(s, Vector3(xl, 3.4, 0), Vector3(xl, 3.75, 0), 0.5, 0.5, gris)                      # rodilla
				bloque(s, Vector3(xl, 4.65, 0), Vector3(0.85, 1.8, 0.85), gris)                          # muslo
			bloque(s, Vector3(0, 5.75, 0), Vector3(2.6, 0.7, 1.2), oscuro)                                # cadera
			_pinta(s, Vector3(0, 7.15, 0), Vector3(3.0, 2.2, 1.6), 0.25, 0.2, 0.2)                       # pecho
			bloque(s, Vector3(0, 7.0, 0.82), Vector3(1.8, 0.9, 0.05), CROMO)                             # calandra
			for k2 in 5:
				bloque(s, Vector3(0, 6.65 + k2 * 0.18, 0.85), Vector3(1.7, 0.05, 0.03), oscuro)
			for xx in [-1.15, 1.15]:
				bloque(s, Vector3(xx, 7.05, 0.83), Vector3(0.4, 0.25, 0.04), FARO)
			bloque(s, Vector3(0, 7.9, 0.7), Vector3(2.4, 0.6, 0.3), CRISTAL)                            # parabrisas en el pecho
			for lado in [-1.0, 1.0]:
				var xb: float = lado * 1.9
				_tubo(s, Vector3(xb - lado * 0.2, 7.8, 0), Vector3(xb + lado * 0.5, 7.8, 0), 0.6, 0.6, Color(0.08, 0.08, 0.08))   # rueda en el hombro
				bloque(s, Vector3(xb, 6.9, 0), Vector3(0.7, 1.6, 0.7), gris)                             # brazo
				_pinta(s, Vector3(xb, 5.5, 0.15), Vector3(0.75, 1.5, 0.8))                               # antebrazo
				bloque(s, Vector3(xb, 4.55, 0.2), Vector3(0.6, 0.5, 0.6), oscuro)                        # mano
			bloque(s, Vector3(0, 8.5, 0), Vector3(0.6, 0.3, 0.6), oscuro)                                 # cuello
			_pinta(s, Vector3(0, 9.15, 0), Vector3(0.95, 0.95, 0.9), 0.15, 0.15, 0.15)                  # cabeza
			bloque(s, Vector3(0, 9.2, 0.46), Vector3(0.7, 0.18, 0.04), Color(0.2, 0.75, 1.0))           # visor
			for lado in [-1.0, 1.0]:
				bloque(s, Vector3(lado * 0.42, 9.85, 0), Vector3(0.1, 0.6, 0.18), gris)                   # antenas
			info["techo"] = 9.7
			info["ruedas"] = [Vector3(0.95, r, 0.7), Vector3(-0.95, r, 0.7), Vector3(0.95, r, -0.4), Vector3(-0.95, r, -0.4)]
			info["escapes"] = [Vector3(1.1, 8.2, -0.8), Vector3(-1.1, 8.2, -0.8)]
			info["ancho_rueda"] = 0.3
			info["largo"] = 1.8
			info["ancho"] = 4.2
			info["ruedas_visibles"] = false
			info["camina"] = true
		_:  # funebre
			r = 0.4
			var y0 := r + 0.12 + 0.05 * su
			_pinta(s, Vector3(0, y0 + 0.3, 0), Vector3(1.85, 0.6, 5.6), 0.4, 0.1)
			info["techo"] = _cabina(s, -0.6, 3.6, 1.8, y0 + 0.6, 0.8, 0.4, 0.05, q)
			_puertas(s, 0.5, 1.6, 1.85, y0, 0.6, q)
			for xx in [-0.92, 0.92]:
				bloque(s, Vector3(xx, y0 + 1.05, -1.4), Vector3(0.03, 0.3, 0.9), CROMO)
			if capo_visible:
				_pinta(s, Vector3(0, y0 + 0.62, 2.0), Vector3(1.75, 0.04, 1.4))
			else:
				_motor_visto(s, 2.0, y0 + 0.35, cfg)
			_morro(s, 2.8, 1.85, y0 + 0.35, q)
			_cola(s, -2.8, 1.85, y0 + 0.4, q)
			info["ruedas"] = [Vector3(0.93, r, 1.95), Vector3(-0.93, r, 1.95), Vector3(0.93, r, -1.85), Vector3(-0.93, r, -1.85)]
			info["escapes"] = [Vector3(-0.6, y0 + 0.05, -2.85)]
			info["largo"] = 5.6
			info["ancho"] = 1.85
	# ruedas según el tipo de neumático
	var fac := 1.0
	if rd == "balonas":
		fac = 1.18
	elif rd == "macizas":
		fac = 0.9
	elif rd == "avion":
		fac = 1.1
	elif rd == "carretilla":
		fac = 0.55
	elif rd == "carruaje":
		fac = 1.7
	elif rd == "oruga":
		fac = 1.05
	elif rd == "oruga_gigante":
		fac = 1.6
	elif rd == "tren":
		fac = 1.1
	elif rd == "tractor":
		fac = 1.5
	info["radio_base"] = r
	info["rueda_tipo"] = str(Datos.ruedas(rd).get("visual", "normal"))
	info["radio"] = r * fac
	return info


## Piezas que se ven: alerón, carenado, jaula, lastre, garrafas, repuestos, toma del turbo, escape, arma
static func _extras(s: SurfaceTool, cfg: Dictionary, info: Dictionary) -> void:
	var niv: Dictionary = cfg.get("niv", {})
	var techo: float = info["techo"]
	var largo: float = info["largo"]
	var ancho: float = info["ancho"]
	var al := int(niv.get("aleron", 0))
	if al > 0:
		var yy := techo - 0.2 + 0.1 * al
		var zz := -largo * 0.47
		var cuerda := 0.4 + 0.08 * al
		bloque(s, Vector3(0, yy, zz), Vector3(ancho * 0.95, 0.06, cuerda), OSCURO, 0.0, 0.12, 0.0)
		for xx in [-ancho * 0.475, ancho * 0.475]:
			bloque(s, Vector3(xx, yy + 0.06, zz), Vector3(0.04, 0.26, cuerda + 0.1), Color(0.75, 0.12, 0.08))   # placas
		for xx in [-ancho * 0.3, ancho * 0.3]:
			bloque(s, Vector3(xx, yy - 0.2, zz + 0.05), Vector3(0.07, 0.4, 0.12), GRIS)                       # patas
	if int(niv.get("carenado", 0)) > 0:
		bloque(s, Vector3(0, 0.3, largo * 0.5 + 0.12), Vector3(ancho, 0.05, 0.3), OSCURO)
		for xx in [-ancho * 0.51, ancho * 0.51]:
			bloque(s, Vector3(xx, 0.32, 0), Vector3(0.05, 0.12, largo * 0.6), OSCURO)
	var av := int(niv.get("antivuelco", 0))
	if av >= 2 and cfg.get("carroceria", "") != "buggy":
		# jaula de tubos: arcos delante y detrás unidos por arriba, con cruz trasera
		var tubo := Color(0.85, 0.83, 0.78)
		var zf := 0.35
		var zt := -1.05
		for zz in [zf, zt]:
			for xx in [-ancho * 0.42, ancho * 0.42]:
				bloque(s, Vector3(xx, techo + 0.12, zz), Vector3(0.07, 0.3, 0.07), tubo)
			bloque(s, Vector3(0, techo + 0.28, zz), Vector3(ancho * 0.84 + 0.07, 0.07, 0.07), tubo)
		for xx in [-ancho * 0.42, ancho * 0.42]:
			bloque(s, Vector3(xx, techo + 0.28, (zf + zt) * 0.5), Vector3(0.07, 0.07, zf - zt), tubo)
		bloque(s, Vector3(0, techo + 0.28, (zf + zt) * 0.5), Vector3(0.07, 0.07, zf - zt), tubo)
	for i in int(niv.get("lastre", 0)):
		bloque(s, Vector3(-0.5 + (i % 3) * 0.5, techo + 0.15 + (i / 3) * 0.25, -0.9), Vector3(0.45, 0.25, 0.4), Color(0.6, 0.5, 0.33))
	# si hay algo encima del techo, las garrafas van colgadas a los lados y los repuestos detrás
	var techo_ocupado := false
	for x in Datos.TECHO:
		if int(niv.get(x, 0)) > 0:
			techo_ocupado = true
	var huecos := [Vector3(-0.42, techo + 0.24, 0.1), Vector3(0.42, techo + 0.24, 0.1), Vector3(-0.42, techo + 0.24, 0.45), Vector3(0.42, techo + 0.24, 0.45)]
	if techo_ocupado:
		var xl := ancho * 0.5 + 0.11
		huecos = [Vector3(-xl, techo * 0.55, -largo * 0.22), Vector3(xl, techo * 0.55, -largo * 0.22),
			Vector3(-xl, techo * 0.55, -largo * 0.06), Vector3(xl, techo * 0.55, -largo * 0.06)]
	var garr: Array = cfg.get("garrafas", [])
	for i in mini(garr.size(), 4):
		var tam_g := Vector3(0.18, 0.42, 0.32) if techo_ocupado else Vector3(0.32, 0.42, 0.18)
		bloque(s, huecos[i], tam_g, Color(0.78, 0.12, 0.08))
	for i in mini(int(cfg.get("repuestos", 0)), 2):
		if techo_ocupado:
			bloque(s, Vector3(-0.25 + i * 0.5, techo * 0.5, -largo * 0.5 - 0.13), Vector3(0.5, 0.5, 0.22), Color(0.08, 0.07, 0.07))
		else:
			bloque(s, Vector3(0, techo + 0.12 + i * 0.25, -0.7 - 0.0), Vector3(0.9, 0.22, 0.9), Color(0.08, 0.07, 0.07))
	var slots: Array = cfg.get("slots", [])
	var turbos := 0
	for p in slots:
		if str(p).contains("turbo") or p == "compresor":
			turbos += 1
	if turbos > 0 and not (cfg.get("quitado", []) as Array).has("capo") and cfg.get("carroceria", "") in ["utilitario", "ranchera", "cajon", "todoterreno", "pickup", "funebre"]:
		bloque(s, Vector3(0, techo * 0.55, largo * 0.3), Vector3(0.45 + 0.08 * turbos, 0.12 + 0.04 * turbos, 0.6), OSCURO, 0.2, 0.0, 0.05)
	if slots.has("escape"):
		for e in info["escapes"]:
			bloque(s, e + Vector3(0, 0, -0.1), Vector3(0.16, 0.16, 0.35), CROMO)
	_locuras(s, cfg, info)
	var arma_id: String = cfg.get("arma", "")
	if arma_id == "clavos" or arma_id == "perfora":
		bloque(s, Vector3(0, techo + 0.2, -0.2), Vector3(0.5, 0.25, 0.5), OSCURO)
		bloque(s, Vector3(0, techo + 0.3, 0.3), Vector3(0.12, 0.12, 0.8), GRIS)
	elif arma_id == "minas":
		bloque(s, Vector3(0, 0.6, -largo * 0.5 - 0.15), Vector3(0.8, 0.3, 0.3), Color(0.25, 0.3, 0.2))
	elif arma_id == "bombas":
		bloque(s, Vector3(0, techo + 0.2, -0.6), Vector3(0.6, 0.35, 0.5), Color(0.25, 0.3, 0.2))


# ------------------------------------------------------------------ montaje

## Coche de jugador: nodo con malla pintada, ruedas que giran y marcadores de escape
static func construir(cfg: Dictionary, col_jugador := Color(-1, 0, 0)) -> Node3D:
	var raiz := Node3D.new()
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var info := _cuerpo(s, cfg, true)
	var mi := MeshInstance3D.new()
	mi.mesh = s.commit()
	var c1 := Color.html(str(cfg.get("c1", "c83a24")))
	if col_jugador.r >= 0.0:
		c1 = col_jugador
	mi.material_override = material_pintura(c1, Color.html(str(cfg.get("c2", "e8e2d0"))), int(cfg.get("patron", 0)))
	mi.name = "Cuerpo"
	raiz.add_child(mi)
	var r: float = info["radio"]
	var ruedas: Array = []
	for p in (info["ruedas"] if info.get("ruedas_visibles", true) else []):
		var pivote := Node3D.new()
		pivote.position = p
		raiz.add_child(pivote)
		var rueda := MeshInstance3D.new()
		rueda.mesh = malla_rueda_tipo(str(info.get("rueda_tipo", "normal")))
		rueda.scale = Vector3(float(info["ancho_rueda"]), r, r)
		pivote.add_child(rueda)
		ruedas.append(pivote)
	raiz.set_meta("ruedas", ruedas)
	raiz.set_meta("radio", r)
	var puntas: Array = []
	for p in info["escapes"]:
		var m := Marker3D.new()
		m.position = p
		raiz.add_child(m)
		puntas.append(m)
	raiz.set_meta("puntas", puntas)
	if info.has("boca_canon"):
		raiz.set_meta("boca_canon", info["boca_canon"])
	if info.has("reactores"):
		raiz.set_meta("reactores", info["reactores"])
	raiz.set_meta("techo", info["techo"])
	return raiz


## Lo que se ve de las mejoras de un rival (para agrupar en MultiMesh los que se ven igual)
static func firma_ia(cfg: Dictionary) -> String:
	var niv: Dictionary = cfg.get("niv", {})
	var turbos := 0
	for p in cfg.get("slots", []):
		if str(p).contains("turbo") or p == "compresor":
			turbos += 1
	return "%s|%s|a%d|c%d|j%d|l%d|g%d|r%d|t%d|e%d" % [cfg.get("carroceria", "utilitario"), cfg.get("ruedas", "serie"),
		mini(int(niv.get("aleron", 0)), 6), mini(int(niv.get("carenado", 0)), 1), 1 if int(niv.get("antivuelco", 0)) >= 2 else 0,
		mini(int(niv.get("lastre", 0)), 3), mini((cfg.get("garrafas", []) as Array).size(), 4), mini(int(cfg.get("repuestos", 0)), 2),
		mini(turbos, 3), 1 if (cfg.get("slots", []) as Array).has("escape") else 0] + _firma_locuras(niv)


static func _firma_locuras(niv: Dictionary) -> String:
	var f := "|"
	for k in LOCURAS_VISIBLES:
		f += "1" if int(niv.get(k, 0)) > 0 else "0"
	return f


const LOCURAS_VISIBLES := ["pala_excavadora", "placa_dinamo", "cabrestante", "alas_propulsor", "canon_propulsor", "gancho", "alas_avion", "kit_avioneta", "pack_electrico", "monster", "chimenea", "turbo_gigante", "cohete_feria", "helice", "butano", "pala", "alas", "sofa", "nitro_lejia", "cuernos",
	"vela", "altavoces", "jacuzzi", "reaccion", "pinchos", "trampolin", "cabra", "lavadora", "muelle_gigante", "defensa", "faros_rally", "blindado",
	"pack_carbon", "pack_vapor", "remolque_gasolina", "remolcador", "bola_demolicion", "ventilador", "ancla", "globo", "antena", "gatito",
	"organo", "rodillo", "dinosaurio", "confeti", "rueda_gigante", "nevera", "escoba", "radar_rally"]


## Malla de un rival con sus mejoras a la vista (alerón, carenado, jaula, lastre, garrafas, repuestos, toma del turbo, escape)
static func malla_ia_cfg(cfg: Dictionary) -> ArrayMesh:
	var f := firma_ia(cfg)
	if not _mallas_ia.has(f):
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		var c := Datos.coche_nuevo(str(cfg.get("carroceria", "utilitario")))
		c["ruedas"] = cfg.get("ruedas", "serie")
		for k in ["aleron", "carenado", "antivuelco", "lastre", "suspension"] + LOCURAS_VISIBLES:
			c["niv"][k] = int(cfg.get("niv", {}).get(k, 0))
		c["garrafas"] = (cfg.get("garrafas", []) as Array).duplicate()
		c["repuestos"] = int(cfg.get("repuestos", 0))
		c["slots"] = (cfg.get("slots", []) as Array).duplicate()
		c["arma"] = ""
		c["quitado"] = []
		var info := _cuerpo(s, c, true)
		var m := s.commit()
		m.surface_set_material(0, material_ia())
		m.set_meta("info", info)
		_mallas_ia[f] = m
	return _mallas_ia[f]


## Malla de carrocería para los rivales (MultiMesh, colores por instancia), una por tipo
static func malla_ia(tipo: String) -> ArrayMesh:
	if not _mallas_ia.has(tipo):
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		var cfg := Datos.coche_nuevo(tipo)
		var info := _cuerpo(s, cfg, false)
		var m := s.commit()
		m.surface_set_material(0, material_ia())
		m.set_meta("info", info)
		_mallas_ia[tipo] = m
	return _mallas_ia[tipo]


## Las mejoras absurdas, bien a la vista
static func _locuras(s: SurfaceTool, cfg: Dictionary, info: Dictionary) -> void:
	var niv: Dictionary = cfg.get("niv", {})
	var techo: float = info["techo"]
	var largo: float = info["largo"]
	var ancho: float = info["ancho"]
	var base: float = float(info.get("sube", 0.0)) + float(info.get("radio_base", 0.4)) + 0.1
	var negro := Color(0.07, 0.07, 0.07)
	var oxido := Color(0.45, 0.25, 0.14)
	if int(niv.get("chimenea", 0)) > 0:
		info["escapes"] = [Vector3(-ancho * 0.36, techo + 1.4, -largo * 0.18), Vector3(ancho * 0.36, techo + 1.4, -largo * 0.18)]
		for xx in [-ancho * 0.36, ancho * 0.36]:
			bloque(s, Vector3(xx, techo + 0.45, -largo * 0.18), Vector3(0.16, 1.7, 0.16), CROMO)
			bloque(s, Vector3(xx, techo + 1.32, -largo * 0.18), Vector3(0.24, 0.08, 0.24), negro)
	if int(niv.get("turbo_gigante", 0)) > 0:
		var zt := largo * 0.32
		bloque(s, Vector3(0.25, techo * 0.62 + 0.35, zt), Vector3(0.75, 0.75, 0.6), Color(0.62, 0.62, 0.64), 0.12, 0.12, 0.12)
		bloque(s, Vector3(0.25, techo * 0.62 + 0.35, zt + 0.33), Vector3(0.45, 0.45, 0.1), negro)
		bloque(s, Vector3(-0.25, techo * 0.62 + 0.3, zt), Vector3(0.35, 0.22, 0.22), CROMO)
	if int(niv.get("cohete_feria", 0)) > 0:
		var yc := techo + 0.55
		bloque(s, Vector3(0, yc, -0.3), Vector3(0.5, 0.5, 2.6), Color(0.92, 0.9, 0.86), 0.15, 0.0, 0.15)
		bloque(s, Vector3(0, yc, 1.15), Vector3(0.3, 0.3, 0.35), Color(0.85, 0.12, 0.1))
		bloque(s, Vector3(0, yc, -1.65), Vector3(0.36, 0.36, 0.15), negro)
		for k in 3:
			var a := k * TAU / 3.0
			bloque(s, Vector3(cos(a) * 0.35, yc + sin(a) * 0.35, -1.35), Vector3(0.06 + 0.24 * absf(cos(a)), 0.06 + 0.24 * absf(sin(a)), 0.4), Color(0.85, 0.12, 0.1))
		bloque(s, Vector3(0, techo + 0.15, -0.3), Vector3(0.12, 0.3, 1.2), GRIS)
	if int(niv.get("helice", 0)) > 0:
		var zh := -largo * 0.5 - 0.35
		var yh := techo * 0.6 + 0.3
		bloque(s, Vector3(0, yh, zh + 0.2), Vector3(0.25, 0.25, 0.4), GRIS)
		bloque(s, Vector3(0, yh, zh), Vector3(0.18, 2.1, 0.06), Color(0.35, 0.22, 0.12))
		bloque(s, Vector3(0, yh, zh), Vector3(2.1, 0.18, 0.06), Color(0.35, 0.22, 0.12))
		bloque(s, Vector3(0, yh, zh - 0.06), Vector3(0.22, 0.22, 0.12), Color(0.85, 0.12, 0.1))
	if int(niv.get("butano", 0)) > 0:
		bloque(s, Vector3(0, techo + 0.42, -0.1), Vector3(1.2, 0.7, 2.2), Color(0.95, 0.45, 0.08), 0.15, 0.15, 0.15)
		bloque(s, Vector3(0, techo + 0.82, 0.6), Vector3(0.2, 0.15, 0.2), GRIS)
	if int(niv.get("pala", 0)) > 0:
		var zp := largo * 0.5 + 0.45
		bloque(s, Vector3(0, base + 0.25, zp), Vector3(ancho + 0.9, 0.9, 0.12), Color(0.95, 0.72, 0.1), 0.0, 0.25, 0.0)
		bloque(s, Vector3(0, base, zp - 0.3), Vector3(0.9, 0.12, 0.5), negro)
		for xx in [-0.5, 0.0, 0.5]:
			bloque(s, Vector3(xx * (ancho + 0.6), base + 0.25, zp + 0.07), Vector3(0.25, 0.85, 0.03), negro)
	if int(niv.get("alas", 0)) > 0:
		var ya := techo * 0.7
		for lado in [-1.0, 1.0]:
			bloque(s, Vector3(lado * (ancho * 0.5 + 1.25), ya, -0.1), Vector3(2.5, 0.08, 1.1), Color(0.88, 0.86, 0.8), 0.25, 0.0)
			bloque(s, Vector3(lado * (ancho * 0.5 + 2.4), ya + 0.05, -0.1), Vector3(0.2, 0.1, 1.05), Color(0.85, 0.12, 0.1))
	if int(niv.get("sofa", 0)) > 0:
		var sofa := Color(0.55, 0.2, 0.45)
		bloque(s, Vector3(0, techo + 0.2, -0.4), Vector3(1.5, 0.3, 0.75), sofa)
		bloque(s, Vector3(0, techo + 0.55, -0.75), Vector3(1.5, 0.55, 0.18), sofa)
		for xx in [-0.72, 0.72]:
			bloque(s, Vector3(xx, techo + 0.42, -0.4), Vector3(0.16, 0.3, 0.75), sofa.darkened(0.15))
	if int(niv.get("nitro_lejia", 0)) > 0:
		for xx in [-0.35, 0.35]:
			bloque(s, Vector3(xx, techo + 0.3, -largo * 0.3), Vector3(0.3, 0.55, 0.3), Color(0.95, 0.95, 0.98))
			bloque(s, Vector3(xx, techo + 0.62, -largo * 0.3), Vector3(0.14, 0.1, 0.14), Color(0.2, 0.4, 0.9))
	if int(niv.get("cuernos", 0)) > 0:
		var zc := largo * 0.5 + 0.15
		for lado in [-1.0, 1.0]:
			bloque(s, Vector3(lado * 0.45, techo * 0.55, zc), Vector3(0.55, 0.12, 0.12), Color(0.92, 0.88, 0.75))
			bloque(s, Vector3(lado * 0.78, techo * 0.55 + 0.2, zc + 0.08), Vector3(0.1, 0.45, 0.1), Color(0.92, 0.88, 0.75))
		bloque(s, Vector3(0, techo * 0.55, zc), Vector3(0.4, 0.25, 0.2), oxido)
	_locuras2(s, cfg, info)


static func _locuras2(s: SurfaceTool, cfg: Dictionary, info: Dictionary) -> void:
	var niv: Dictionary = cfg.get("niv", {})
	var techo: float = info["techo"]
	var largo: float = info["largo"]
	var ancho: float = info["ancho"]
	var base: float = float(info.get("sube", 0.0)) + float(info.get("radio_base", 0.4)) + 0.1
	var negro := Color(0.07, 0.07, 0.07)
	var blanco := Color(0.92, 0.9, 0.85)
	if int(niv.get("vela", 0)) > 0:
		bloque(s, Vector3(0, techo + 1.6, 0.2), Vector3(0.1, 3.2, 0.1), Color(0.45, 0.3, 0.18))
		for k in 5:
			var yy := techo + 0.5 + k * 0.55
			var w := 1.9 - k * 0.32
			bloque(s, Vector3(0.0, yy, 0.2 - w * 0.5 - 0.05), Vector3(0.04, 0.55, w), blanco if k % 2 == 0 else Color(0.85, 0.15, 0.1))
	if int(niv.get("altavoces", 0)) > 0:
		for xx in [-0.45, 0.45]:
			bloque(s, Vector3(xx, techo + 0.4, -0.3), Vector3(0.7, 0.75, 0.6), negro)
			bloque(s, Vector3(xx, techo + 0.4, 0.01), Vector3(0.48, 0.48, 0.04), Color(0.3, 0.3, 0.32))
	if int(niv.get("jacuzzi", 0)) > 0:
		bloque(s, Vector3(0, techo * 0.55 + 0.25, -largo * 0.32), Vector3(ancho * 0.9, 0.55, 1.2), blanco)
		bloque(s, Vector3(0, techo * 0.55 + 0.53, -largo * 0.32), Vector3(ancho * 0.78, 0.04, 1.05), Color(0.25, 0.65, 0.85))
	if int(niv.get("reaccion", 0)) > 0:
		var yr := techo + 0.1
		bloque(s, Vector3(0, yr, -largo * 0.3), Vector3(0.8, 0.8, 2.6), Color(0.5, 0.52, 0.55), 0.15, 0.0, 0.15)
		bloque(s, Vector3(0, yr, -largo * 0.3 + 1.35), Vector3(0.6, 0.6, 0.1), negro)
		bloque(s, Vector3(0, yr, -largo * 0.3 - 1.35), Vector3(0.62, 0.62, 0.15), Color(0.95, 0.45, 0.1))
		info["escapes"] = (info["escapes"] as Array) + [Vector3(0, yr, -largo * 0.3 - 1.45)]
	if int(niv.get("pinchos", 0)) > 0:
		for p in info["ruedas"]:
			var lado := signf(p.x)
			bloque(s, Vector3(p.x + lado * (float(info["ancho_rueda"]) * 0.5 + 0.25), p.y, p.z), Vector3(0.5, 0.1, 0.1), CROMO)
			bloque(s, Vector3(p.x + lado * (float(info["ancho_rueda"]) * 0.5 + 0.55), p.y, p.z), Vector3(0.12, 0.06, 0.06), Color(0.95, 0.95, 0.95))
	if int(niv.get("trampolin", 0)) > 0:
		bloque(s, Vector3(0, base + 0.15, largo * 0.5 + 0.55), Vector3(ancho * 0.85, 0.08, 0.9), Color(0.2, 0.45, 0.85), 0.0, 0.0, 0.0)
		bloque(s, Vector3(0, base - 0.05, largo * 0.5 + 0.2), Vector3(0.3, 0.3, 0.3), Color(0.85, 0.55, 0.1))
	if int(niv.get("cabra", 0)) > 0:
		var cb := Color(0.95, 0.93, 0.88)
		bloque(s, Vector3(0.3, techo + 0.45, -0.3), Vector3(0.4, 0.4, 0.8), cb)
		bloque(s, Vector3(0.3, techo + 0.72, 0.15), Vector3(0.25, 0.28, 0.35), cb)
		for xx in [0.2, 0.4]:
			bloque(s, Vector3(xx, techo + 0.95, 0.1), Vector3(0.05, 0.22, 0.05), Color(0.4, 0.35, 0.3))
			for zz in [-0.6, 0.0]:
				bloque(s, Vector3(xx, techo + 0.15, zz), Vector3(0.07, 0.3, 0.07), cb.darkened(0.2))
	if int(niv.get("lavadora", 0)) > 0:
		bloque(s, Vector3(-0.3, techo + 0.4, -0.5), Vector3(0.75, 0.8, 0.75), blanco)
		bloque(s, Vector3(-0.3, techo + 0.4, -0.12), Vector3(0.45, 0.45, 0.04), Color(0.35, 0.55, 0.75))
	if int(niv.get("muelle_gigante", 0)) > 0:
		for k in 5:
			bloque(s, Vector3(0, base - 0.05 - k * 0.06, 0), Vector3(1.0 - (k % 2) * 0.15, 0.05, 1.0 - (k % 2) * 0.15), CROMO)
	if int(niv.get("defensa", 0)) > 0:
		var zd := largo * 0.5 + 0.2
		bloque(s, Vector3(0, base + 0.15, zd), Vector3(ancho * 0.95, 0.12, 0.12), GRIS)
		bloque(s, Vector3(0, base + 0.55, zd), Vector3(ancho * 0.6, 0.1, 0.1), GRIS)
		for xx in [-0.35, 0.35]:
			bloque(s, Vector3(xx * ancho, base + 0.35, zd), Vector3(0.1, 0.5, 0.1), GRIS)
	if int(niv.get("faros_rally", 0)) > 0:
		bloque(s, Vector3(0, techo + 0.12, 0.45), Vector3(ancho * 0.8, 0.06, 0.08), negro)
		for k in 4:
			var xx := (-1.5 + k) * ancho * 0.2
			bloque(s, Vector3(xx, techo + 0.25, 0.5), Vector3(0.22, 0.22, 0.12), Color(1.0, 0.95, 0.7))
	if int(niv.get("blindado", 0)) > 0:
		var gris_b := Color(0.3, 0.32, 0.3)
		for lado in [-1.0, 1.0]:
			bloque(s, Vector3(lado * (ancho * 0.5 + 0.04), base + 0.45, 0), Vector3(0.06, 0.6, largo * 0.75), gris_b)
		bloque(s, Vector3(0, base + 0.5, largo * 0.5 + 0.05), Vector3(ancho * 0.9, 0.5, 0.06), gris_b)
	_locuras3(s, cfg, info)
	_locuras4(s, cfg, info)


## Energías alternativas, remolques y rarezas del chatarrero
static func _locuras4(s: SurfaceTool, cfg: Dictionary, info: Dictionary) -> void:
	var niv: Dictionary = cfg.get("niv", {})
	var techo: float = info["techo"]
	var largo: float = info["largo"]
	var ancho: float = info["ancho"]
	var base: float = float(info.get("sube", 0.0)) + float(info.get("radio_base", 0.4)) + 0.1
	var alu := Color(0.78, 0.8, 0.82)
	var avioneta := int(niv.get("kit_avioneta", 0)) > 0
	var reactores := int(niv.get("alas_propulsor", 0)) > 0
	if int(niv.get("alas_avion", 0)) > 0 or avioneta or reactores:
		# alas largas a media altura con alerones y luces de punta
		var ya := base + (techo - base) * 0.45
		for lado in [-1.0, 1.0]:
			var xa: float = lado * (ancho * 0.5 + 1.6)
			bloque(s, Vector3(xa, ya, 0.1), Vector3(3.2, 0.1, 1.3), alu, 0.35, 0.0, 0.0)
			bloque(s, Vector3(xa + lado * 0.5, ya, -0.6), Vector3(1.6, 0.06, 0.25), Color(0.7, 0.15, 0.1))
			bloque(s, Vector3(lado * (ancho * 0.5 + 3.2), ya, 0.2), Vector3(0.08, 0.12, 0.25), Color(0.1, 0.9, 0.2) if lado > 0 else Color(0.95, 0.1, 0.1))
			if reactores:
				# reactor colgado bajo cada ala
				var xr: float = lado * (ancho * 0.5 + 1.3)
				_tubo(s, Vector3(xr, ya - 0.45, 0.9), Vector3(xr, ya - 0.45, -1.0), 0.38, 0.3, Color(0.55, 0.57, 0.6))
				_tubo(s, Vector3(xr, ya - 0.45, 0.92), Vector3(xr, ya - 0.45, 0.9), 0.3, 0.3, Color(0.08, 0.08, 0.1))
				_tubo(s, Vector3(xr, ya - 0.45, -1.0), Vector3(xr, ya - 0.45, -1.15), 0.26, 0.22, Color(0.25, 0.25, 0.27))
				bloque(s, Vector3(xr, ya - 0.2, 0.0), Vector3(0.12, 0.3, 0.9), Color(0.55, 0.57, 0.6))
				if not info.has("reactores"):
					info["reactores"] = []
				(info["reactores"] as Array).append(Vector3(xr, ya - 0.45, -1.2))
	if avioneta:
		# hélice delante, cola con timón detrás
		var zp := largo * 0.5 + 0.25
		var yp := base + 0.45
		bloque(s, Vector3(0, yp, zp - 0.15), Vector3(0.5, 0.5, 0.35), Color(0.75, 0.12, 0.08), 0.15, 0.0, 0.1)
		bloque(s, Vector3(0, yp, zp + 0.05), Vector3(0.1, 1.9, 0.06), Color(0.15, 0.12, 0.1))
		bloque(s, Vector3(0, yp, zp + 0.05), Vector3(1.9, 0.1, 0.06), Color(0.15, 0.12, 0.1))
		var zc := -largo * 0.5 - 0.6
		bloque(s, Vector3(0, techo - 0.2, zc + 0.5), Vector3(0.25, 0.25, 1.4), alu)
		bloque(s, Vector3(0, techo - 0.15, zc), Vector3(2.2, 0.08, 0.7), alu, 0.25, 0.0, 0.0)
		bloque(s, Vector3(0, techo + 0.4, zc), Vector3(0.08, 1.1, 0.8), alu, 0.45, 0.0, 0.0)
		bloque(s, Vector3(0, techo + 0.4, zc - 0.25), Vector3(0.1, 0.9, 0.2), Color(0.7, 0.15, 0.1))
	if int(niv.get("pala_excavadora", 0)) > 0:
		# cazo de excavadora con dientes, sobre dos brazos
		var zp2 := largo * 0.5 + 0.9
		var amar := Color(0.92, 0.7, 0.1)
		bloque(s, Vector3(0, base + 0.25, zp2), Vector3(ancho + 0.5, 0.9, 0.5), amar, 0.0, 0.35, 0.0)
		bloque(s, Vector3(0, base - 0.15, zp2 + 0.25), Vector3(ancho + 0.5, 0.12, 0.5), amar * 0.8)
		for k in 7:
			bloque(s, Vector3(-ancho * 0.5 + k * (ancho / 6.0), base - 0.18, zp2 + 0.6), Vector3(0.14, 0.1, 0.3), Color(0.35, 0.35, 0.37))
		for lado in [-1.0, 1.0]:
			_tubo(s, Vector3(lado * ancho * 0.35, base + 0.5, largo * 0.3), Vector3(lado * ancho * 0.35, base + 0.3, zp2 - 0.2), 0.12, 0.12, amar * 0.9)
	if int(niv.get("placa_dinamo", 0)) > 0:
		# placas solares sobre el techo (si no hay nada arriba) y dinamo en una rueda
		bloque(s, Vector3(0, techo + 0.12, -0.1), Vector3(ancho * 0.85, 0.05, largo * 0.35), Color(0.1, 0.15, 0.35))
		for k in 3:
			bloque(s, Vector3(-ancho * 0.28 + k * ancho * 0.28, techo + 0.15, -0.1), Vector3(0.02, 0.02, largo * 0.35), Color(0.7, 0.7, 0.72))
	if int(niv.get("cabrestante", 0)) > 0 and int(niv.get("gancho", 0)) == 0:
		var zg2 := largo * 0.5 + 0.1
		bloque(s, Vector3(0, base + 0.15, zg2), Vector3(0.7, 0.35, 0.35), Color(0.2, 0.2, 0.22))
		_tubo(s, Vector3(-0.3, base + 0.15, zg2 + 0.1), Vector3(0.3, base + 0.15, zg2 + 0.1), 0.16, 0.16, Color(0.6, 0.6, 0.62))
	if int(niv.get("canon_propulsor", 0)) > 0:
		# cañón de bronce montado detrás, apuntando hacia atrás, sobre una cureña
		var yc := base + 0.75
		var zc0 := -largo * 0.5 + 0.9
		var largo_c := 2.6
		_tubo(s, Vector3(0, yc, zc0), Vector3(0, yc, zc0 - largo_c), 0.42, 0.34, Color(0.55, 0.4, 0.18))
		_tubo(s, Vector3(0, yc, zc0 + 0.15), Vector3(0, yc, zc0 - 0.25), 0.5, 0.5, Color(0.35, 0.25, 0.12))      # culata
		_tubo(s, Vector3(0, yc, zc0 - largo_c + 0.25), Vector3(0, yc, zc0 - largo_c - 0.05), 0.46, 0.46, Color(0.62, 0.47, 0.22))   # boca
		for k in 3:
			_tubo(s, Vector3(0, yc, zc0 - 0.6 - k * 0.6), Vector3(0, yc, zc0 - 0.72 - k * 0.6), 0.44, 0.44, Color(0.3, 0.22, 0.1))
		_tubo(s, Vector3(0, yc, zc0 - largo_c - 0.04), Vector3(0, yc, zc0 - largo_c - 0.06), 0.3, 0.3, Color(0.03, 0.03, 0.03))   # ánima negra
		bloque(s, Vector3(0, base + 0.35, zc0 - 0.4), Vector3(1.1, 0.35, 1.2), Color(0.32, 0.2, 0.1))         # cureña
		for lado in [-1.0, 1.0]:
			bloque(s, Vector3(lado * 0.5, yc, zc0 - 0.35), Vector3(0.12, 0.25, 0.25), Color(0.2, 0.2, 0.2))
		info["boca_canon"] = Vector3(0, yc, zc0 - largo_c - 0.1)
		(info["escapes"] as Array).append(Vector3(0, yc, zc0 - largo_c - 0.1))
	if int(niv.get("gancho", 0)) > 0:
		# cabrestante con la cadena recogida en el parachoques delantero
		var zg := largo * 0.5 + 0.1
		bloque(s, Vector3(0, base + 0.15, zg), Vector3(0.7, 0.35, 0.35), Color(0.75, 0.6, 0.1))
		bloque(s, Vector3(0, base + 0.15, zg + 0.2), Vector3(0.35, 0.35, 0.15), Color(0.5, 0.5, 0.52))
		bloque(s, Vector3(0, base + 0.15, zg + 0.36), Vector3(0.12, 0.3, 0.2), Color(0.25, 0.25, 0.27))
	if float(Datos.locuras_fx(cfg)["electrico"]) > 0.0:
		# baterías en los laterales con cables naranjas y rayo
		for lado in [-1.0, 1.0]:
			var xb: float = lado * (ancho * 0.5 + 0.12)
			bloque(s, Vector3(xb, base + 0.25, -0.2), Vector3(0.22, 0.45, 1.6), Color(0.15, 0.3, 0.6))
			bloque(s, Vector3(xb + lado * 0.12, base + 0.25, -0.2), Vector3(0.02, 0.2, 0.35), Color(1.0, 0.85, 0.1))
			bloque(s, Vector3(xb, base + 0.52, 0.0), Vector3(0.06, 0.06, 1.2), Color(1.0, 0.45, 0.05))


static func _locuras3(s: SurfaceTool, cfg: Dictionary, info: Dictionary) -> void:
	var niv: Dictionary = cfg.get("niv", {})
	var techo: float = info["techo"]
	var largo: float = info["largo"]
	var ancho: float = info["ancho"]
	var base: float = float(info.get("sube", 0.0)) + float(info.get("radio_base", 0.4)) + 0.1
	var negro := Color(0.07, 0.07, 0.07)
	var zt := -largo * 0.5        # trasera
	# ---- remolques (van fijos detrás, enganchados)
	var remolque := ""
	if int(niv.get("pack_carbon", 0)) > 0:
		remolque = "carbon"
	elif int(niv.get("remolque_gasolina", 0)) > 0:
		remolque = "cisterna"
	if int(niv.get("remolque_10000", 0)) > 0:
		# semirremolque cisterna de 10000 L: larguísimo, dos ejes dobles y la quinta rueda
		var lr2 := 9.5
		var zc2 := zt - 0.8 - lr2 * 0.5
		bloque(s, Vector3(0, base * 0.9, zt - 0.5), Vector3(0.2, 0.2, 1.2), GRIS)
		bloque(s, Vector3(0, 0.75, zc2), Vector3(1.4, 0.25, lr2), negro)
		_tubo(s, Vector3(0, 1.75, zc2 + lr2 * 0.48), Vector3(0, 1.75, zc2 - lr2 * 0.48), 1.15, 1.15, Color(0.85, 0.86, 0.88))
		for zz2 in [0.4, 0.15, -0.1, -0.35]:
			_tubo(s, Vector3(0, 1.75, zc2 + lr2 * zz2), Vector3(0, 1.75, zc2 + lr2 * zz2 - 0.15), 1.19, 1.19, Color(0.55, 0.57, 0.6))
		_tubo(s, Vector3(0, 1.75, zc2 - lr2 * 0.1), Vector3(0, 1.75, zc2 - lr2 * 0.1 - 2.0), 1.17, 1.17, Color(0.85, 0.15, 0.1))
		bloque(s, Vector3(0, 2.95, zc2), Vector3(0.6, 0.06, lr2 * 0.85), GRIS)
		for zz3 in [-lr2 * 0.32, -lr2 * 0.42]:
			for lado in [-1.0, 1.0]:
				bloque(s, Vector3(lado * 0.95, 0.5, zc2 + zz3), Vector3(0.36, 1.0, 1.0), negro)
		bloque(s, Vector3(0, 1.0, zt - 0.5), Vector3(0.1, 0.1, 0.9), negro)
	if remolque != "":
		var lr := 3.0 if remolque == "carbon" else 3.6
		var zc := zt - 0.6 - lr * 0.5
		bloque(s, Vector3(0, base * 0.8, zt - 0.35), Vector3(0.12, 0.12, 0.9), GRIS)     # lanza
		for lado in [-1.0, 1.0]:
			bloque(s, Vector3(lado * ancho * 0.48, 0.36, zc), Vector3(0.28, 0.72, 0.72), negro)
		if remolque == "carbon":
			bloque(s, Vector3(0, 0.75, zc), Vector3(ancho * 0.95, 0.55, lr), Color(0.32, 0.22, 0.14))
			for k in 6:
				bloque(s, Vector3((k % 3 - 1) * 0.42, 1.08 + (k / 3) * 0.12, zc - 0.6 + (k % 2) * 1.0), Vector3(0.5, 0.25, 0.6), Color(0.06, 0.06, 0.07), 0.1, 0.1, 0.1)
			# el fogonero: cuerpo, cabeza con gorra y la pala
			var zf := zc + lr * 0.5 - 0.35
			bloque(s, Vector3(0, 1.35, zf), Vector3(0.42, 0.62, 0.28), Color(0.25, 0.3, 0.45))
			bloque(s, Vector3(0, 1.8, zf), Vector3(0.26, 0.26, 0.26), Color(0.85, 0.65, 0.5))
			bloque(s, Vector3(0, 1.96, zf + 0.04), Vector3(0.3, 0.07, 0.34), negro)
			bloque(s, Vector3(0.28, 1.45, zf + 0.25), Vector3(0.08, 0.08, 0.7), Color(0.4, 0.28, 0.16))
			bloque(s, Vector3(0.28, 1.45, zf + 0.65), Vector3(0.26, 0.04, 0.24), GRIS)
			# chimenea gorda sobre el coche
			bloque(s, Vector3(0, techo + 0.7, -0.2), Vector3(0.4, 1.4, 0.4), Color(0.15, 0.14, 0.14))
			bloque(s, Vector3(0, techo + 1.45, -0.2), Vector3(0.6, 0.18, 0.6), negro)
			info["escapes"] = [Vector3(0, techo + 1.6, -0.2)]
		else:
			bloque(s, Vector3(0, 1.2, zc), Vector3(ancho * 0.9, 1.25, lr), Color(0.8, 0.82, 0.85), 0.25, 0.25, 0.25)
			bloque(s, Vector3(0, 1.2, zc), Vector3(ancho * 0.92, 0.12, lr * 1.01), Color(0.85, 0.15, 0.1))
			bloque(s, Vector3(0, 1.88, zc), Vector3(0.4, 0.12, 0.4), GRIS)
			bloque(s, Vector3(0, 1.0, zt - 0.4), Vector3(0.1, 0.1, 0.7), negro)     # manguera al motor
	# ---- vapor: caldera detrás de la cabina y tuberías por todo el coche
	if int(niv.get("pack_vapor", 0)) > 0:
		var cobre := Color(0.72, 0.42, 0.2)
		bloque(s, Vector3(0, techo + 0.35, -largo * 0.25), Vector3(1.0, 0.75, 1.3), Color(0.3, 0.3, 0.32), 0.2, 0.2, 0.2)
		for k in 3:
			bloque(s, Vector3(0, techo + 0.35, -largo * 0.25 - 0.5 + k * 0.5), Vector3(1.04, 0.79, 0.06), cobre)
		var puntas: Array = []
		for lado in [-1.0, 1.0]:
			var xo: float = lado * (ancho * 0.5 + 0.06)
			bloque(s, Vector3(xo, base + 0.45, 0), Vector3(0.09, 0.09, largo * 0.85), cobre)
			bloque(s, Vector3(xo, base + 0.15, 0.2), Vector3(0.07, 0.07, largo * 0.6), cobre)
			for zz in [largo * 0.3, -largo * 0.15]:
				bloque(s, Vector3(xo, base + 0.3 + techo * 0.25, zz), Vector3(0.08, techo * 0.5 + 0.3, 0.08), cobre)
				bloque(s, Vector3(xo, techo + 0.15, zz), Vector3(0.14, 0.12, 0.14), Color(0.8, 0.75, 0.35))
				puntas.append(Vector3(xo, techo + 0.22, zz))
		info["escapes"] = puntas
	# ---- parachoques remolcador: cuña con franjas
	if int(niv.get("remolcador", 0)) > 0:
		var zr := largo * 0.5 + 0.45
		for k in 5:
			var col := Color(0.95, 0.75, 0.1) if k % 2 == 0 else negro
			bloque(s, Vector3((k - 2) * ancho * 0.19, base - 0.15, zr), Vector3(ancho * 0.19, 0.16, 0.9), col, 0.75, 0.0, 0.0)
	# ---- rarezas
	if int(niv.get("bola_demolicion", 0)) > 0:
		bloque(s, Vector3(0, techo + 0.4, -0.6), Vector3(0.18, 0.8, 0.18), Color(0.9, 0.65, 0.1))
		bloque(s, Vector3(0, techo + 0.8, -1.3), Vector3(0.15, 0.15, 1.5), Color(0.9, 0.65, 0.1))
		bloque(s, Vector3(0, techo + 0.2, -2.0), Vector3(0.04, 1.2, 0.04), GRIS)
		bloque(s, Vector3(0, techo - 0.55, -2.0), Vector3(0.7, 0.7, 0.7), Color(0.15, 0.15, 0.17), 0.2, 0.2, 0.2)
	if int(niv.get("ventilador", 0)) > 0:
		bloque(s, Vector3(0, techo * 0.6, largo * 0.5 + 0.3), Vector3(1.1, 1.1, 0.08), GRIS)
		bloque(s, Vector3(0, techo * 0.6, largo * 0.5 + 0.36), Vector3(0.9, 0.16, 0.04), Color(0.9, 0.9, 0.92))
		bloque(s, Vector3(0, techo * 0.6, largo * 0.5 + 0.36), Vector3(0.16, 0.9, 0.04), Color(0.9, 0.9, 0.92))
	if int(niv.get("ancla", 0)) > 0:
		var za := zt - 0.4
		bloque(s, Vector3(0, base + 0.3, za), Vector3(0.1, 0.9, 0.1), negro)
		bloque(s, Vector3(0, base - 0.1, za), Vector3(0.9, 0.1, 0.1), negro)
		for lado in [-1.0, 1.0]:
			bloque(s, Vector3(lado * 0.42, base + 0.02, za), Vector3(0.1, 0.25, 0.1), negro)
	if int(niv.get("globo", 0)) > 0:
		for k in 4:
			bloque(s, Vector3((k % 2 - 0.5) * 0.9, techo + 1.1, (k / 2 - 0.5) * 0.9), Vector3(0.03, 2.2, 0.03), Color(0.4, 0.3, 0.2))
		var cols := [Color(0.9, 0.2, 0.15), Color(0.95, 0.8, 0.2), Color(0.2, 0.5, 0.85)]
		for k in 5:
			var w: float = [1.6, 2.4, 2.7, 2.4, 1.4][k]
			bloque(s, Vector3(0, techo + 2.6 + k * 0.55, 0), Vector3(w, 0.56, w), cols[k % 3])
	if int(niv.get("antena", 0)) > 0:
		bloque(s, Vector3(ancho * 0.4, techo + 1.4, -0.8), Vector3(0.04, 2.8, 0.04), GRIS)
		bloque(s, Vector3(ancho * 0.4, techo + 2.8, -0.8), Vector3(0.12, 0.12, 0.12), Color(0.9, 0.15, 0.1))
	if int(niv.get("gatito", 0)) > 0:
		bloque(s, Vector3(0.3, techo * 0.72, 0.7), Vector3(0.22, 0.14, 0.3), Color(0.95, 0.6, 0.25))
		bloque(s, Vector3(0.3, techo * 0.72 + 0.12, 0.85), Vector3(0.16, 0.14, 0.12), Color(0.95, 0.6, 0.25))
	if int(niv.get("organo", 0)) > 0:
		for k in 8:
			var h := 0.6 + 0.12 * absf(3.5 - k) * -1.0 + 0.9
			bloque(s, Vector3((k - 3.5) * 0.16, techo + h * 0.5, -largo * 0.4), Vector3(0.12, h, 0.12), Color(0.85, 0.75, 0.4))
		info["escapes"] = (info["escapes"] as Array) + [Vector3(0, techo + 1.6, -largo * 0.4)]
	if int(niv.get("rodillo", 0)) > 0:
		var zr2 := largo * 0.5 + 0.9
		bloque(s, Vector3(0, 0.55, zr2), Vector3(ancho + 0.4, 1.1, 1.1), Color(0.4, 0.4, 0.42), 0.3, 0.3, 0.0)
		for lado in [-1.0, 1.0]:
			bloque(s, Vector3(lado * (ancho * 0.5 + 0.25), 0.8, zr2 - 0.5), Vector3(0.1, 0.12, 1.0), Color(0.9, 0.65, 0.1))
	if int(niv.get("dinosaurio", 0)) > 0:
		var verde := Color(0.3, 0.7, 0.25)
		bloque(s, Vector3(0, techo + 0.7, -0.3), Vector3(0.7, 0.9, 1.4), verde)
		bloque(s, Vector3(0, techo + 1.55, 0.35), Vector3(0.45, 0.9, 0.45), verde)
		bloque(s, Vector3(0, techo + 2.05, 0.6), Vector3(0.5, 0.4, 0.8), verde)
		bloque(s, Vector3(0, techo + 0.55, -1.3), Vector3(0.3, 0.3, 1.0), verde)
		for xx in [-0.2, 0.2]:
			bloque(s, Vector3(xx, techo + 2.15, 0.85), Vector3(0.07, 0.07, 0.07), Color.WHITE)
	if int(niv.get("confeti", 0)) > 0:
		bloque(s, Vector3(-ancho * 0.35, techo + 0.35, 0.2), Vector3(0.3, 0.3, 0.9), Color(0.85, 0.2, 0.6), 0.0, 0.1, 0.05)
	if int(niv.get("rueda_gigante", 0)) > 0:
		bloque(s, Vector3(0, base + 0.6, zt - 0.3), Vector3(1.4, 1.4, 0.45), Color(0.08, 0.07, 0.07), 0.2, 0.2, 0.2)
		bloque(s, Vector3(0, base + 0.6, zt - 0.54), Vector3(0.7, 0.7, 0.04), Color(0.6, 0.6, 0.62))
	if int(niv.get("nevera", 0)) > 0:
		bloque(s, Vector3(-0.4, techo + 0.3, -0.9), Vector3(0.5, 0.6, 0.5), Color(0.92, 0.92, 0.95))
		bloque(s, Vector3(-0.4, techo + 0.3, -0.64), Vector3(0.06, 0.4, 0.02), GRIS)
	if int(niv.get("escoba", 0)) > 0:
		bloque(s, Vector3(ancho * 0.55, techo * 0.55, -0.2), Vector3(0.06, 0.06, 2.2), Color(0.45, 0.3, 0.15))
		bloque(s, Vector3(ancho * 0.55, techo * 0.55, -1.45), Vector3(0.3, 0.3, 0.5), Color(0.8, 0.65, 0.3), 0.0, 0.2, 0.0)
	if int(niv.get("radar_rally", 0)) > 0:
		bloque(s, Vector3(0, techo + 0.12, 0.55), Vector3(0.5, 0.08, 0.3), negro)
		bloque(s, Vector3(0, techo + 0.3, 0.55), Vector3(0.6, 0.3, 0.06), Color(0.3, 0.3, 0.32))
