extends RefCounted
## MODO HISTORIA: los ríos que cortan el camino y los tramos donde aprieta el calor.
## Un río es una lámina de agua a una altura; lo hondo que está sale de lo que baja el suelo debajo.

const SHADER := "
uniform sampler2D ta : filter_linear_mipmap, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 turbia = vec3(0.060, 0.052, 0.026);
uniform vec3 clara = vec3(0.115, 0.125, 0.060);
uniform float corre = 1.0;
varying float hon;
varying vec2 fl;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	hon = UV2.x;
	fl = UV;
	w.y += sin(fl.x * 0.35 - reloj * 1.3 * corre + w.z * 0.2) * 0.012;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
	mun = w;
	bru = aire_hasta(CAMERA_POSITION_WORLD, mun);
}
void fragment() {
	vec3 v = normalize(mun - CAMERA_POSITION_WORLD);
	float d = distance(mun, CAMERA_POSITION_WORLD);
	vec2 a = texture(ta, fl / vec2(13.0, 6.0) - vec2(reloj * 0.085 * corre, 0.0)).xy - 0.5;
	vec2 b = texture(ta, fl.yx / vec2(9.0, 17.0) + vec2(0.0, -reloj * 0.060 * corre)).yx - 0.5;
	float ll = smoothstep(260.0, 20.0, d);
	vec3 n = normalize(vec3((a.x + b.x) * 0.55 * ll, 1.0, (a.y - b.y) * 0.55 * ll));
	float fr = 0.03 + 0.97 * pow(1.0 - max(dot(-v, n), 0.0), 4.0);
	vec3 r = reflect(v, n);
	vec3 o = mix(mix(clara, turbia, smoothstep(0.1, 0.75, hon)) * (luz * 0.5 + cielo), aire(normalize(vec3(r.x, abs(r.y), r.z))), clamp(fr, 0.0, 0.82));
	o += luz * pow(max(dot(r, sol), 0.0), 140.0) * 1.2;
	float f = texture(ruido, fl / vec2(19.0, 7.0) - vec2(reloj * 0.10 * corre, 0.0)).r;
	float es = smoothstep(0.20, 0.02, hon) * smoothstep(0.42, 0.62, f) + smoothstep(0.74, 0.90, mix(f, texture(ruido, fl / vec2(5.3, 2.9) - vec2(reloj * 0.17 * corre, 0.0)).r, 0.55) + length(a) * 0.25) * 0.22 * corre;
	o = mix(o, (luz * 0.55 + cielo) * 0.72, clamp(es, 0.0, 0.75) * ll);
	ALBEDO = sale(o * bru.a + bru.rgb);
	ALPHA = clamp(0.30 + hon * 1.5 + fr * 0.5, 0.0, 0.96) * smoothstep(-0.10, 0.03, hon);
}
"
const FONDO := -1e9


static func material(mu) -> ShaderMaterial:
	if not mu._mats.has("rio"):
		var m := ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = mu.COMUN % "cull_disabled, depth_draw_never" + SHADER
		m.shader = Datos.cache_shader(sh)
		m.set_shader_parameter("ruido", mu._tex("res://texturas/i_ruido.png"))
		m.set_shader_parameter("ta", mu._tex("res://texturas/dk_arena.png"))
		mu._mats["rio"] = m
		mu._todos.append(m)
		mu._luz_k = -1.0
	return mu._mats["rio"]


## Monta las láminas de agua de un sector
static func monta(mu, d: Dictionary) -> void:
	for r: Dictionary in d["s"].get("agua", []):
		var m: Dictionary = r["m"]
		var n := int(m["n"])
		var v := PackedVector3Array()
		var u := PackedVector2Array()
		var h := PackedVector2Array()
		var t := PackedInt32Array()
		const T := [-1.0, -0.8, -0.5, 0.0, 0.5, 0.8, 1.0]
		for i in n:
			var x := float(m["x0"]) + i * 16.0
			for j in 7:
				var an := float(m["w"][i]) * float(T[j])
				v.append(Vector3(x, 0.0, float(m["z"][i]) + an))
				u.append(Vector2(x, an))
				h.append(Vector2(float(m["d"][i * 7 + j]), 0))
				if i < n - 1 and j < 6:
					var a := i * 7 + j
					t.append_array([a, a + 7, a + 8, a, a + 8, a + 1])
		var a2 := []
		a2.resize(Mesh.ARRAY_MAX)
		a2[Mesh.ARRAY_VERTEX] = v
		a2[Mesh.ARRAY_TEX_UV] = u
		a2[Mesh.ARRAY_TEX_UV2] = h
		a2[Mesh.ARRAY_INDEX] = t
		var me := ArrayMesh.new()
		me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a2)
		var mi := MeshInstance3D.new()
		mi.mesh = me
		mi.material_override = material(mu)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position.y = float(r["y"])
		(d["nodo"] as Node3D).add_child(mi)


## Altura del agua en un punto (o FONDO si ahí no la hay)
static func nivel(mu, x: float, z: float) -> float:
	var d: Dictionary = mu._de(z)
	if d.is_empty():
		return FONDO
	var l: Array = d["s"].get("agua", [])
	if l.is_empty():
		return FONDO
	z -= (int(d["k"]) - int(mu.base)) * float(mu.LZ)
	for r: Dictionary in l:
		var m: Dictionary = r["m"]
		var q := (x - float(m["x0"])) / 16.0
		var i := floori(q)
		if i < 0 or i >= int(m["n"]) - 1:
			continue
		q -= i
		if absf(z - lerpf(float(m["z"][i]), float(m["z"][i + 1]), q)) < lerpf(float(m["w"][i]), float(m["w"][i + 1]), q):
			return float(r["y"])
	return FONDO


## Cuánto cubre el agua en un punto (0 = en seco)
static func cubre(mu, p: Vector3) -> float:
	var y := nivel(mu, p.x, p.z)
	return maxf(0.0, y - p.y) if y > FONDO else 0.0


## [0..1, grados, grados en lo peor]: lo que aprieta el calor en un punto
static func calor(mu, p: Vector3) -> Array:
	var d: Dictionary = mu._de(p.z)
	if d.is_empty():
		return [0.0, 30.0, 30.0]
	var z: float = p.z - (int(d["k"]) - int(mu.base)) * float(mu.LZ)
	var o := 0.0
	var g := 34.0
	for q: Array in d["s"].get("calor", []):
		var k := smoothstep(float(q[0]) - 140.0, float(q[0]) + 140.0, z) * (1.0 - smoothstep(float(q[1]) - 140.0, float(q[1]) + 140.0, z))
		if k > o:
			o = k
			g = float(q[2])
	return [o, lerpf(34.0, g, o), g]


# ------------------------------------------------------------------ hasta dónde puede meterse un coche

const AIRE := ["admision", "filtro", "filtro_esponja", "turbo", "turbo_g", "biturbo", "turbo_moto", "microturbo", "turbo_camion", "compresor", "intercooler", "colector", "escape", "carburador"]

## Metros de agua que aguanta el motor sin tragar. Cada pieza de aire sube un poco la toma; la suspensión y las ruedas grandes, también
static func vadeo(cfg: Dictionary, st: Dictionary) -> float:
	var v := clampf(0.43 + float(Datos.carroceria(str(cfg["carroceria"]))["peso"]) * 0.000031, 0.43, 0.95)
	var n := 0
	for q in cfg.get("slots", []):
		if str(q) in AIRE:
			n += 1
	v += 0.13 * n
	v += 0.035 * float(st.get("susp", 0.0)) + 0.02 * float(st.get("bajos", 0.0))
	v += float(st.get("vado", 0.0))
	return v
