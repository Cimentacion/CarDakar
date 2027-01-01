extends RefCounted
## MODO HISTORIA: edificios, cabina, manos y gente. Todo comparte un juego de texturas por capas y la misma luz que el suelo.

const DK := preload("res://scripts/Dakar.gd")
static var _obra: Resource
static var _capas: Texture2DArray
static var _capas_l := 0

const CASA := "
uniform sampler2DArray capas : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float bombilla = 0.35;
uniform vec3 bombilla_c = vec3(1.0, 0.76, 0.46);
uniform float dentro = 0.0;          // cabina y manos: la luz les llega por igual
uniform vec4 tinta = vec4(1.0);
varying vec3 nor;
varying vec4 tin;
varying float tapa;
varying vec3 luces;          // sol, hueco, bombilla
varying flat vec3 mate;          // capa, brillo, alumbra
void vertex() {
	mun = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nor = normalize(mat3(MODEL_MATRIX) * NORMAL);
	tin = vec4(pow(COLOR.rgb * 2.0, vec3(2.2)), 1.0);
	mate = vec3(floor(CUSTOM0.x * 255.0 + 0.5), CUSTOM0.y, CUSTOM0.z);
	tapa = COLOR.a;
#ifdef SUELTO
	luces = vec3(mix(1.0, 0.55, dentro), mix(COLOR.a, 0.25 + 0.55 * COLOR.a, dentro), 0.0);
#else
	luces = vec3(CUSTOM1.x, COLOR.a, CUSTOM0.w);
#endif
	bru = aire_hasta(CAMERA_POSITION_WORLD, mun);
#ifndef SUELTO
	if (mate.x > 29.5 && mate.x < 31.5) {          // asfalto y acera: van pegados al suelo; de lejos se acercan al ojo para que la tierra no asome
		VERTEX += transpose(mat3(MODEL_MATRIX)) * (CAMERA_POSITION_WORLD - mun) * (0.018 + 0.006 * step(0.7, COLOR.r));
	}
#endif
}
void fragment() {
	vec4 t = texture(capas, vec3(UV, mate.x));
	vec3 c = claro(t.rgb) * tin.rgb * tinta.rgb;
	vec3 n = normalize(nor);
#ifdef BUENO
	if (dentro < 0.01 && distance(mun, CAMERA_POSITION_WORLD) < 26.0) {          // el relieve de cerca
		vec3 px = dFdx(mun);
		vec3 py = dFdy(mun);
		vec3 r1 = cross(py, n);
		vec3 r2 = cross(n, px);
		float de = dot(px, r1);
		vec3 g = sign(de) * (dFdx(t.a) * r1 + dFdy(t.a) * r2);
		n = normalize(abs(de) * n - g * 0.012 * smoothstep(26.0, 8.0, distance(mun, CAMERA_POSITION_WORLD)));
	}
#endif
	vec3 v = normalize(mun - CAMERA_POSITION_WORLD);
	float hu = pow(luces.y, 0.8);
	vec3 l = da_luz(n, luces.x, hu) + (luz * 0.066 + cielo * 0.23 + rebote * 0.14) * (1.0 - hu * 0.7);
	l += bombilla_c * luces.z * bombilla * 1.7 + (cielo * 0.34 + luz * 0.10 + rebote * 0.16) * dentro * (0.45 + 0.55 * tapa);
	if (faros + fuegos > 0) {
		l += lampara(mun, n);
	}
	vec3 o = c * l;
	if (mate.y > 0.02) {
		vec3 r = reflect(v, n);
		float fr = 0.05 + 0.95 * pow(1.0 - max(dot(-v, n), 0.0), 4.0);
		o = mix(o, aire(normalize(vec3(r.x, abs(r.y) + 0.05, r.z))) * (0.25 + 0.75 * hu), clamp(fr * mate.y * 0.85, 0.0, 0.8));
		o += luz * luces.x * pow(max(dot(r, sol), 0.0), 60.0) * mate.y * 0.8;
	}
	o += c * mate.z * (0.35 + 1.5 * bombilla);
	ALBEDO = sale(o * bru.a + bru.rgb);
#ifdef CRISTAL
	ALPHA = 0.42 + 0.5 * dot(c, vec3(0.4)) + 0.3 * pow(1.0 - abs(dot(v, n)), 3.0);
#endif
}
"


## Los coches abandonados: el modelo de lejos de los de verdad, mate, con polvo encima, óxido y los cristales ciegos. Con la misma luz que las casas
const PECIO := "
uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;
uniform vec3 paleta[8];
varying vec3 nor;
varying vec3 lo;
varying flat vec3 pin;
varying flat float dasol;
float az(vec3 p) { return fract(sin(dot(floor(p), vec3(12.99, 78.23, 37.72))) * 43758.5); }
float man(vec3 p) { vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(mix(az(p), az(p + vec3(1, 0, 0)), f.x), mix(az(p + vec3(0, 1, 0)), az(p + vec3(1, 1, 0)), f.x), f.y), mix(mix(az(p + vec3(0, 0, 1)), az(p + vec3(1, 0, 1)), f.x), mix(az(p + vec3(0, 1, 1)), az(p + vec3(1, 1, 1)), f.x), f.y), f.z); }
void vertex() {
	mun = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nor = normalize(mat3(MODEL_MATRIX) * NORMAL);
	lo = VERTEX;
	int i = int(INSTANCE_CUSTOM.r + 0.5);
	pin = i == 0 ? paleta[0] : i == 1 ? paleta[1] : i == 2 ? paleta[2] : i == 3 ? paleta[3] : i == 4 ? paleta[4] : i == 5 ? paleta[5] : i == 6 ? paleta[6] : paleta[7];
	dasol = INSTANCE_CUSTOM.g;
	bru = aire_hasta(CAMERA_POSITION_WORLD, mun);
}
void fragment() {
	vec4 t = texture(atlas, UV);
	bool chapa = COLOR.a < 0.5;
	vec3 c = COLOR.rgb * t.rgb;
	float m = man(lo * 2.3 + pin * 40.0) * 0.65 + man(lo * 7.0) * 0.35;
	if (chapa) { c = pow(c * 0.5 + 0.5, vec3(1.2)) * pin * 1.25; }
	else { c = mix(c, vec3(0.30, 0.29, 0.27), 0.16); }
	float ox = smoothstep(0.64, 0.78, m + 0.16 * smoothstep(0.75, 0.2, lo.y)) * (chapa ? 0.9 : 0.25);
	c = mix(c, vec3(0.34, 0.17, 0.09) * (0.7 + 0.7 * t.g), ox);
	vec3 n = normalize(nor);
	if (!FRONT_FACING) { n = -n; c *= 0.35; }
	float pol = clamp(0.12 + 0.50 * smoothstep(0.35, 0.95, n.y) + 0.35 * smoothstep(0.7, 0.15, lo.y) + 0.35 * (m - 0.5), 0.0, 0.85);
	c = mix(c, vec3(0.62, 0.51, 0.38), pol);
	vec3 l = da_luz(n, dasol, 0.75 * mix(0.45, 1.0, smoothstep(-0.1, 0.9, lo.y))) + cielo * 0.14 + rebote * 0.12;
	if (faros + fuegos > 0) { l += lampara(mun, n); }
	ALBEDO = sale(claro(c) * l * bru.a + bru.rgb);
}
"

const PINTAS := ["b9b2a2", "8c3a2c", "5d7488", "c9a24e", "6f7f62", "a9abab", "4a4f58", "b77a4a"]
static func material_pecio() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = DK.COMUN % "cull_disabled" + PECIO
	m.shader = Datos.cache_shader(sh)
	m.set_shader_parameter("atlas", ModeloCoche.atlas())
	var v := PackedVector3Array()
	for q: String in PINTAS:
		var c := Color.html(q)
		v.append(Vector3(c.r, c.g, c.b))
	m.set_shader_parameter("paleta", v)
	return m


static func obra() -> Resource:
	if _obra == null:
		_obra = load("res://modelos/hi_obra.res")
	return _obra


static func suelta() -> void:
	_obra = null
	_capas = null


## Las texturas de los edificios, a medio tamaño con gráficos bajos
static func capas() -> Texture2DArray:
	var l := 256 if Datos.graficos_bajos or Datos.compatible else 512
	if _capas != null and _capas_l == l:
		return _capas
	_capas_l = l
	var im: Array[Image] = []
	for b: PackedByteArray in obra().get_meta("capas"):
		var i := Image.new()
		i.load_webp_from_buffer(b)
		if i.get_width() != l:
			i.resize(l, l, Image.INTERPOLATE_BILINEAR)
		if i.get_format() != Image.FORMAT_RGBA8:
			i.convert(Image.FORMAT_RGBA8)
		i.generate_mipmaps()
		im.append(i)
	_capas = Texture2DArray.new()
	_capas.create_from_images(im)
	return _capas


## que = "casa" (luz cocida), "cristal", "suelto" (cabina, manos, gente, cosas) o "suelto_cristal"
static func material(que: String, baja: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	var cr := que.ends_with("cristal")
	sh.code = DK.COMUN % ("cull_disabled, depth_draw_never, blend_mix" if cr else "cull_back") + ("#define SUELTO\n" if que.begins_with("suelto") else "") + ("#define CRISTAL\n" if cr else "") + ("" if baja else "#define BUENO\n") + CASA
	if baja or Datos.compatible:
		sh.code = sh.code.replace("filter_linear_mipmap_anisotropic", "filter_linear_mipmap")
	m.shader = Datos.cache_shader(sh)
	m.set_shader_parameter("capas", capas())
	return m


const CANAL := Mesh.ARRAY_CUSTOM_RGBA8_UNORM
const BAND1 := (CANAL << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
const BAND2 := BAND1 | (CANAL << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)

## La malla de un modelo de hi_obra. sol = luz cocida por vértice (4 bytes) o vacío. Superficie 0, lo opaco; 1, los cristales
static func malla(d: Dictionary, sol := PackedByteArray()) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = d["v"]
	a[Mesh.ARRAY_NORMAL] = d["n"]
	a[Mesh.ARRAY_TEX_UV] = d["u"]
	a[Mesh.ARRAY_COLOR] = d["c"]
	a[Mesh.ARRAY_CUSTOM0] = d["m"]
	if not sol.is_empty():
		a[Mesh.ARRAY_CUSTOM1] = sol
	var t: PackedInt32Array = d["t"]
	var no := int(d["no"]) * 3
	var m := ArrayMesh.new()
	a[Mesh.ARRAY_INDEX] = t.slice(0, no)
	# de lejos, sin los cacharros: la lista va de los triángulos grandes a los pequeños
	var l: Array = d.get("l", [])
	var lo := {}
	if l.size() == 2 and no > 6000:
		if int(l[1]) > 60 and int(l[1]) * 3 < no * 0.9:
			lo[0.14] = t.slice(0, int(l[1]) * 3)
		if int(l[0]) > 200:
			lo[0.50] = t.slice(0, int(l[0]) * 3)
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lo, BAND2 if not sol.is_empty() else BAND1)
	if t.size() > no:
		a[Mesh.ARRAY_INDEX] = t.slice(no)
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, BAND2 if not sol.is_empty() else BAND1)
	return m


## Un trozo de lo muy grande (el pueblo): [vértice, cuántos, triángulo, cuántos, opacos, grandes, medianos]
static func trozo(d: Dictionary, sol: PackedByteArray, i: int) -> ArrayMesh:
	var q: Array = d["tz"][i]
	var a := int(q[0])
	var b := a + int(q[1])
	var t: PackedInt32Array = (d["t"] as PackedInt32Array).slice(int(q[2]) * 3, (int(q[2]) + int(q[3])) * 3)
	for k in t.size():
		t[k] -= a
	return malla({"v": (d["v"] as PackedVector3Array).slice(a, b), "n": (d["n"] as PackedVector3Array).slice(a, b), "u": (d["u"] as PackedVector2Array).slice(a, b), "c": (d["c"] as PackedColorArray).slice(a, b), "m": (d["m"] as PackedByteArray).slice(a * 4, b * 4), "t": t, "no": q[4], "l": [q[5], q[6]]}, sol.slice(a * 4, b * 4))


static func nodo(m: ArrayMesh, opaco: Material, cristal: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.set_surface_override_material(0, opaco)
	if m.get_surface_count() > 1:
		mi.set_surface_override_material(1, cristal)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Una pieza suelta (cabina, mano, gente, cosa): con luz propia, o del revés para el otro lado
static var _sueltas := {}
static func suelta_de(nom: String, espejo := false) -> ArrayMesh:
	var k := nom + ("|" if espejo else "")
	if not _sueltas.has(k):
		var d: Dictionary = obra().get_meta("c_" + nom)
		if espejo:
			d = d.duplicate()
			var v: PackedVector3Array = (d["v"] as PackedVector3Array).duplicate()
			var n: PackedVector3Array = (d["n"] as PackedVector3Array).duplicate()
			for i in v.size():
				v[i].x = -v[i].x
				n[i].x = -n[i].x
			var t: PackedInt32Array = (d["t"] as PackedInt32Array).duplicate()
			for i in range(0, t.size(), 3):
				var q := t[i]
				t[i] = t[i + 1]
				t[i + 1] = q
			d["v"] = v
			d["n"] = n
			d["t"] = t
		_sueltas[k] = malla(d)
	return _sueltas[k]


## Los puntos de un modelo: ojo, volante, relojes…
static func puntos(nom: String) -> Dictionary:
	var o := {}
	for q: Array in obra().get_meta("c_" + nom)["serv"]:
		o[str(q[0])] = Vector3(q[1], q[2], q[3])
	return o


## El mismo material del coche pero sin dibujar la chapa por dentro: desde el asiento se ve la calle y no el revés de las lunas
static var _huecos := {}
static func hueco(s: Shader) -> Shader:
	if s.has_meta("hueco"):
		return s
	if not _huecos.has(s):
		var n := Shader.new()
		n.code = s.code.replace("cull_disabled", "cull_back") if s.code.contains("cull_disabled") else s.code.replace("shader_type spatial;", "shader_type spatial;\nrender_mode cull_back;")
		n.set_meta("hueco", s)
		_huecos[s] = n
	return _huecos[s]
