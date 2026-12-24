extends RefCounted
## Pelo de verdad: unas pocas hebras guía con su peso, su inercia y el aire en contra, y mechones con transparencia que las siguen.
## Las guías se simulan sin estirarse («sigue al de delante»: cada nudo va detrás del anterior), en un marco que viaja con el vehículo pero no gira con él:
## así, al torcer, saltar o encabritarse, el pelo se queda atrás y luego llega.

const MAX := 63
static var _sh: Shader

var g := 3                          # guías
var n := 9                          # nudos por guía
var tramo := 0.1                    # metros entre nudos
var rigido := 0.5                   # cuánto manda la raíz sobre los primeros nudos
var peso := 9.8
var aire := 2.6                     # cuánto agarra el viento
var fijos := 1                      # nudos que van peinados sobre la cabeza (vienen dados); el resto, sueltos
var junta := 0.0                    # cuánto se buscan unas guías a otras para no deshacerse en cuerdas
var separa := 0.03                  # metros entre guías vecinas cuando van juntas
var x := PackedVector3Array()
var v := PackedVector3Array()
var _t := 0.0
var _vel := Vector3.ZERO
var _hay := false


func _init(guias: int, nudos: int, largo: float, rig: float, ai := 2.6, fijos_ := 1, junta_ := 0.0) -> void:
	g = guias
	n = nudos
	fijos = fijos_
	junta = junta_
	tramo = largo / (nudos - fijos_)
	rigido = rig
	aire = ai
	x.resize(g * n)
	v.resize(g * n)


## raices (fijos por guía, de arriba abajo) y dirs (hacia dónde sale lo suelto, una por guía) y bolas [[centro, radio]…] en ejes del mundo con el origen en el vehículo; vel = velocidad del vehículo;
## espalda y tras = plano que el pelo no cruza (un punto y hacia dónde queda lo de atrás): en un frenazo se pega al cuerpo, pero no lo atraviesa
func paso(raices: PackedVector3Array, dirs: PackedVector3Array, vel: Vector3, bolas: Array, suelo: float, dt: float, espalda := Vector3.ZERO, tras := Vector3.ZERO, de_lado := Vector3.ZERO) -> void:
	dt = clampf(dt, 0.0, 0.05)
	if not _hay or x[0].distance_to(raices[0]) > 2.5:
		_hay = true
		_vel = vel
		for a in g:
			for i in n:
				x[a * n + i] = raices[a * fijos + mini(i, fijos - 1)] + dirs[a] * tramo * maxi(0, i - fijos + 1)
				v[a * n + i] = Vector3.ZERO
	if dt <= 0.0:
		return
	# el tirón de arrancar, frenar o chocar
	var tiron := ((_vel - vel) / dt).limit_length(45.0) * 0.55
	_vel = vel
	var pasos := 1 if dt < 0.021 else 2
	var h := dt / pasos
	var w := (-vel).limit_length(17.0)
	var lw := w.length()
	var fr := w / lw if lw > 0.5 else Vector3(0, -1, 0)
	var la := fr.cross(Vector3.UP)
	la = la.normalized() if la.length() > 0.1 else Vector3(1, 0, 0)
	var ar := la.cross(fr)
	for _p in pasos:
		_t += h
		var rafaga := 0.75 + 0.25 * sin(_t * 2.3) + 0.18 * sin(_t * 5.1 + 1.0)
		var om := 5.0 + lw * 0.75
		var fu := 0.30 + lw * 0.26
		var medio := PackedVector3Array()
		if junta > 0.0:
			medio.resize(n)
			for i in range(fijos, n):
				for a in g:
					medio[i] += x[a * n + i] / g
		for a in g:
			var b := a * n
			var ant := raices[a * fijos + fijos - 1]
			var dir := dirs[a]
			for i in fijos:
				x[b + i] = raices[a * fijos + i]
				v[b + i] = Vector3.ZERO
			var corr := PackedVector3Array()
			corr.resize(n + 1)
			var ya := x.slice(b, b + n)
			for i in range(fijos, n):
				var q := b + i
				var s := float(i - fijos + 1) / (n - fijos)
				# remolinos que recorren el pelo de la raíz a la punta, como en una bandera
				var f := _t * om - i * 0.95 + a * 0.55
				var viento := w * rafaga + (la * sin(f) + ar * 0.8 * sin(f * 0.83 + 1.7) + la * 0.5 * sin(f * 1.9 + a)) * fu * (0.35 + s)
				v[q] += (Vector3(0, -peso, 0) + tiron) * h
				v[q] += (viento - v[q]) * minf(0.9, aire * (0.6 + 0.4 * s) * h)
				var p := x[q] + v[q] * h
				# nervio: la raíz marca el arranque, y luego cada tramo tiende a seguir al anterior
				p = p.lerp(ant + dir * tramo, 1.0 - pow(1.0 - minf(0.97, rigido * pow(maxf(0.0, 1.0 - (i - fijos) * 0.42), 2.0) + 0.004), h * 60.0))
				if junta > 0.0:
					p = p.lerp(medio[i] + de_lado * separa * (a - (g - 1) * 0.5), minf(0.5, junta * s * h * 60.0))
				for bo: Array in bolas:
					var c: Vector3 = p - (bo[0] as Vector3)
					var r: float = bo[1]
					if c.length_squared() < r * r:
						p = (bo[0] as Vector3) + c.normalized() * r
				if tras != Vector3.ZERO:
					p += tras * maxf(0.0, -(p - espalda).dot(tras))
				p.y = maxf(p.y, suelo)
				var d := p - ant
				var l := d.length()
				d = d / l if l > 0.0001 else dir
				# un mechón no se dobla en seco: cada tramo, como mucho, unos 35° respecto al anterior (al nacer, más)
				var co := d.dot(dir)
				var tope := 0.30 if i == fijos else 0.82
				if co < tope:
					var pe := d - dir * co
					if pe.length_squared() < 0.000001:
						pe = dir.cross(Vector3(0.31, 0.2, 0.93))
					d = dir * tope + pe.normalized() * sqrt(1.0 - tope * tope)
				var fin := ant + d * tramo
				corr[i] = fin - p
				x[q] = fin
				ant = fin
				dir = d
			for i in range(fijos, n):
				# el nudo de detrás frena al de delante: sin esto, el pelo parece no pesar
				v[b + i] = ((x[b + i] - ya[i]) - corr[i + 1] * 0.82) / h
				v[b + i] = v[b + i].limit_length(22.0)


func pinta(m: ShaderMaterial, a_local: Basis, lado: Vector3) -> void:
	var o := PackedVector3Array()
	o.resize(MAX)
	for i in x.size():
		o[i] = a_local * x[i]
	m.set_shader_parameter("nudo", o)
	m.set_shader_parameter("lado", lado)


static func material(guias: int, nudos: int, claro: Color, oscuro: Color, puntas: Color) -> ShaderMaterial:
	if _sh == null:
		var s := Shader.new()
		s.code = """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 nudo[63];
uniform vec3 lado = vec3(1.0, 0.0, 0.0);          // de lado a lado del nacimiento
uniform int gs = 3;
uniform float arco = 0.0;          // 1 = los mechones se tumban sobre la curva que forman las guías (la cabeza), no sobre un plano
uniform int ns = 9;
uniform vec3 claro : source_color;
uniform vec3 oscuro : source_color;
uniform vec3 puntas : source_color;
varying float s_;
vec3 en(int g, float s) {
	float t = clamp(s, 0.0, 0.9999) * float(ns - 1);
	int i = int(t);
	float f = t - float(i);
	int b = g * ns;
	vec3 p1 = nudo[b + i];
	vec3 p2 = nudo[b + i + 1];
	vec3 p0 = i > 0 ? nudo[b + i - 1] : p1 * 2.0 - p2;
	vec3 p3 = i + 2 < ns ? nudo[b + i + 2] : p2 * 2.0 - p1;
	return 0.5 * (2.0 * p1 + (p2 - p0) * f + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * f * f + (3.0 * p1 - p0 - 3.0 * p2 + p3) * f * f * f);
}
vec3 sitio(float u, float s) {
	int a = int(u);
	int b = min(a + 1, gs - 1);
	return mix(en(a, s), en(b, s), u - float(a));
}
void vertex() {
	// UV2 = (guía, avance); VERTEX = lo que se separa de la guía (de lado, hacia fuera); COLOR = (fase, tono)
	float s = UV2.y;
	s_ = s;
	vec3 c = sitio(UV2.x, s);
	vec3 t = normalize(sitio(UV2.x, min(s + 0.07, 1.0)) - sitio(UV2.x, max(s - 0.07, 0.0)) + vec3(0.0, -0.0001, 0.0));
	vec3 la = lado;
	if (arco > 0.0) {
		vec3 d = sitio(min(UV2.x + 0.5, float(gs - 1)), s) - sitio(max(UV2.x - 0.5, 0.0), s);
		la = normalize(d + lado * 0.025);
	}
	vec3 l = normalize(la - t * dot(la, t) + vec3(0.0001, 0.0, 0.0));
	vec3 n = arco > 0.0 ? cross(l, t) : cross(t, l);          // hacia fuera de la cabeza
	float f = COLOR.r * 6.283;
	float suelto = s * s * 0.035;                  // cada mechón, un poco a su aire
	VERTEX = c + l * (VERTEX.x + suelto * sin(TIME * (5.0 + 3.0 * COLOR.r) + f - s * 4.0)) + n * (VERTEX.y + suelto * cos(TIME * (4.3 + 2.0 * COLOR.g) + f * 1.7 - s * 3.5));
	NORMAL = normalize(l * NORMAL.x + n * NORMAL.y + t * 0.05);
}
void fragment() {
	vec4 h = texture(tex, UV);
	ALPHA = h.a;
	ALPHA_SCISSOR_THRESHOLD = 0.34;
	float k = clamp(h.r * 1.25 - 0.12 + (COLOR.g - 0.5) * 0.35, 0.0, 1.0);
	vec3 a = mix(oscuro, claro, k);
	ALBEDO = mix(a, puntas * (0.6 + 0.6 * k), smoothstep(0.45, 1.0, s_) * 0.55) * mix(0.62, 1.0, smoothstep(0.0, 0.22, s_));
	ROUGHNESS = 0.62;
	SPECULAR = 0.35;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}
void light() {
	float nl = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += mix(clamp(nl, 0.0, 1.0), smoothstep(-0.45, 0.65, nl) * 0.62, 0.85) * mix(0.35, 1.0, ATTENUATION) * LIGHT_COLOR / PI;
	SPECULAR_LIGHT += pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), 26.0) * 0.10 * ATTENUATION * LIGHT_COLOR / PI;
}
"""
		_sh = Datos.cache_shader(s)
	var m := ShaderMaterial.new()
	m.shader = _sh
	m.set_shader_parameter("tex", load("res://texturas/cabello.png"))
	m.set_shader_parameter("gs", guias)
	m.set_shader_parameter("ns", nudos)
	m.set_shader_parameter("claro", claro)
	m.set_shader_parameter("oscuro", oscuro)
	m.set_shader_parameter("puntas", puntas)
	return m


## Los mechones. Cada uno: [guía 0..guias-1, de lado, hacia fuera, ancho, largo 0..1, ángulo de la lámina, abre (cuánto se separa hacia la punta)]
static func malla(mechones: Array, tramos: int) -> ArrayMesh:
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var uv := PackedVector2Array()
	var u2 := PackedVector2Array()
	var co := PackedColorArray()
	var ix := PackedInt32Array()
	for k in mechones.size():
		var q: Array = mechones[k]
		var fuera := Vector2(q[1], q[2])
		var nor := fuera.normalized() if fuera.length() > 0.002 else Vector2(0, 1)
		var la := Vector2(cos(float(q[5])), sin(float(q[5])))
		var fa := fposmod(k * 0.618, 1.0)
		var tono := fposmod(k * 0.379 + 0.2, 1.0)
		for i in tramos + 1:
			var s := float(i) / tramos
			var c := fuera * (1.0 + (float(q[6]) - 1.0) * s * s)
			for j in 3:
				var w := (j - 1) * 0.5
				var p := c + la * w * float(q[3]) * (0.75 + 0.45 * sin(PI * minf(s * 1.15, 1.0))) + nor * (0.0 if j != 1 else float(q[3]) * 0.16)
				vs.push_back(Vector3(p.x, p.y, 0))
				ns.push_back(Vector3(nor.x + la.x * w * 0.9, nor.y + la.y * w * 0.9, 0).normalized())
				uv.push_back(Vector2(((k * 7) % 4 + 0.5 + w * 0.97) / 4.0, 0.995 - 0.985 * s))
				u2.push_back(Vector2(q[0], s * float(q[4])))
				co.push_back(Color(fa, tono, 0, 1))
		var b := k * (tramos + 1) * 3
		for i in tramos:
			for j in 2:
				var a := b + i * 3 + j
				ix.append_array(PackedInt32Array([a, a + 3, a + 1, a + 1, a + 3, a + 4]))
	var ar := []
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX] = vs
	ar[Mesh.ARRAY_NORMAL] = ns
	ar[Mesh.ARRAY_TEX_UV] = uv
	ar[Mesh.ARRAY_TEX_UV2] = u2
	ar[Mesh.ARRAY_COLOR] = co
	ar[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
	m.custom_aabb = AABB(Vector3(-3.0, -1.0, -4.0), Vector3(6.0, 6.5, 8.0))
	return m
