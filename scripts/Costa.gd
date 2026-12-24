extends RefCounted
## La isla: carretera de costa cerrada de 13 km (el mar siempre a la izquierda) que pasa por playa, ciudad, puente, desierto,
## montaña, bosque, campos de flores y un pueblo blanco. Todo viene hecho de pruebas/costa/*.py: aquí se lee, se pinta y se pregunta el alto.

const ZONAS := ["PLAYA", "CIUDAD", "PUENTE", "DESIERTO", "MONTAÑA", "BOSQUE", "FLORES", "PUEBLO"]
const AVISOS := ["PLAYA SOLANA", "CIUDAD BRISA", "PUENTE DE LA BAHÍA", "DESIERTO ROJO", "CORNISA DEL VOLCÁN", "BOSQUE HONDO", "CAMPOS DE FLORES", "PUERTO CAL"]
const ANCHO := 12.0          # media calzada, con el piano
const DUR := 120.0
const CAMPO := 76.0          # donde no hay barrera, hasta aquí se puede uno apartar de la carretera
const FONDO := -0.8          # los coches no se hunden más que esto en el mar

## Tres recorridos con las mismas tablas: 0 = la isla (cerrada), 1 = la ruta al abismo (de ida, ver Abismo.gd), 2 = Tintalba (cerrada, ver Tinta.gd)
const Abismo := preload("res://scripts/Abismo.gd")
const Tinta := preload("res://scripts/Tinta.gd")
static var cual := 0
static var _cargado := -1
static var techo := PackedFloat32Array()          # en la ruta: hasta dónde se puede subir, sobre la rasante
static var charcos := {}                          # en la ruta: fila -> [desde, hasta, …] con agua de piscina

static var _res: Resource
static var N := 0
static var NC := 0
static var PT := PackedVector2Array()
static var TG := PackedVector2Array()
static var YR := PackedFloat32Array()
static var OFF := PackedFloat32Array()
static var CU := PackedFloat32Array()
static var H := PackedFloat32Array()
static var LC := PackedFloat32Array()
static var G := PackedFloat32Array()
static var zi := PackedByteArray()
static var izq := PackedFloat32Array()
static var der := PackedFloat32Array()
static var orilla := PackedFloat32Array()
static var agua := PackedFloat32Array()
static var _cer := PackedInt32Array()
static var _col := PackedInt32Array()          # metro lateral (+110) → columna de la tabla
static var _mn := Vector2.ZERO
static var _gx := 0
static var _gz := 0
static var _cx := 0
static var _cz := 0
static var marcas := {}
static var zin: Array = []
static var _mats := {}
static var _tex := {}


static func plano() -> void:
	if _cargado == cual:
		return
	_cargado = cual
	_mats.erase("mar")
	_res = load("res://modelos/%s_datos.res" % ["costa", "abismo", "tinta"][cual])
	N = int(_res.get_meta("N"))
	NC = int(_res.get_meta("NC"))
	PT = _res.get_meta("PT")
	TG = _res.get_meta("TG")
	YR = _res.get_meta("YR")
	OFF = _res.get_meta("OFF")
	CU = _res.get_meta("CU")
	H = _res.get_meta("H")
	LC = _res.get_meta("LC")
	G = _res.get_meta("G")
	zi = _res.get_meta("zi")
	izq = _res.get_meta("izq")
	der = _res.get_meta("der")
	orilla = _res.get_meta("costa")
	agua = _res.get_meta("agua")
	_cer = _res.get_meta("cer")
	_mn = Vector2(float(_res.get_meta("mnx")), float(_res.get_meta("mnz")))
	_gx = int(_res.get_meta("gx"))
	_gz = int(_res.get_meta("gz"))
	_cx = int(_res.get_meta("cx"))
	_cz = int(_res.get_meta("cz"))
	marcas = _res.get_meta("marcas")
	zin = _res.get_meta("zin")
	techo = PackedFloat32Array()
	charcos = {}
	if cual >= 1:
		techo = _res.get_meta("techo")
	if cual == 1:
		var ch: PackedFloat32Array = _res.get_meta("charcos")
		for q in ch.size() / 4:
			for f in range(ceili(ch[q * 4] * 0.2), floori(ch[q * 4 + 1] * 0.2) + 1):
				if not charcos.has(f):
					charcos[f] = PackedFloat32Array()
				charcos[f].append(ch[q * 4 + 2])
				charcos[f].append(ch[q * 4 + 3])
	_col.resize(221)
	var c := 0
	for i in 221:
		while c < NC - 2 and LC[c + 1] <= i - 110.0:
			c += 1
		_col[i] = c


## Dónde se sale: casi siempre en la playa; a veces, en otra recta de la isla
static func salida(semilla: int) -> int:
	plano()
	var e := OS.get_environment("PYC_COSTA_S")          # TODO-TESTEO
	if e != "":
		return int(float(e) / 5.0) % N
	if cual >= 1:
		return int(float(_res.get_meta("SAL")) / 5.0)
	var sitios := [60.0, 60.0, 60.0, float(marcas["arco"][0]) + 130.0, float(marcas["molinos"][0]) + 235.0]
	return int(float(sitios[posmod(semilla, sitios.size())]) / 5.0)


## Recorrido de la carrera: la isla desde la salida, y otra vez si hace falta
static func trazar(r: Ruta, semilla: int) -> void:
	var i0 := salida(semilla)
	if cual == 1:          # de ida: no hay vuelta que valga
		r.lazo0 = i0
		r.puntos = PT.slice(i0)
		r.dirs = TG.slice(i0)
		r._llenar_rejilla(r.puntos.size())
		_curvas(r, i0, r.puntos.size())
		return
	r.lazo = N
	r.lazo0 = i0
	var n := N * 2
	r.puntos.resize(n)
	r.dirs.resize(n)
	for i in n:
		var k := (i0 + i) % N
		r.puntos[i] = PT[k]
		r.dirs[i] = TG[k]
	r._llenar_rejilla(N)
	_curvas(r, i0, n)


## Las curvas para el libro de ruta
static func _curvas(r: Ruta, i0: int, n: int) -> void:
	var i := 0
	while i < n - 1:
		var c := CU[(i0 + i) % N]
		if absf(c) > 0.0012:
			var j := i
			var g := 0.0
			while j < n - 1 and signf(CU[(i0 + j) % N]) == signf(c) and absf(CU[(i0 + j) % N]) > 0.0008:
				g += CU[(i0 + j) % N] * 5.0
				j += 1
			if absf(g) > 0.12:
				r.curvas.append({"avance": i * 5.0, "signo": -signf(g), "grados": rad_to_deg(absf(g)), "largo": (j - i) * 5.0})
			i = maxi(j, i + 1)
		else:
			i += 1


## Fila de las tablas para un metro de la carrera
static func fila(r: Ruta, avance: float) -> int:
	if cual == 1:
		return clampi(r.lazo0 + int(floorf(avance * 0.2)), 0, N - 1)
	return posmod(r.lazo0 + int(floorf(avance * 0.2)), N)


static func avisos() -> Array:
	return [AVISOS, Abismo.AVISOS, Tinta.AVISOS][cual]


static func duracion() -> float:
	return [DUR, Abismo.DUR, Tinta.DUR][cual]


## Metros de carrera hasta la meta (solo la ruta de ida la tiene)
static func meta(r: Ruta) -> float:
	return float(_res.get_meta("META")) - r.lazo0 * 5.0 if cual == 1 else INF


## ¿Hay agua de piscina en este sitio? (el último preguntado con donde)
static func charco() -> bool:
	var c = charcos.get(u_i)
	if c == null:
		return false
	for q in c.size() / 2:
		if u_l > c[q * 2] and u_l < c[q * 2 + 1]:
			return true
	return false


## [x, z, radio] de lo que no se atraviesa
static func duros() -> Array:
	var d: PackedFloat32Array = _res.get_meta("duro")
	var l: Array = []
	for i in d.size() / 3:
		l.append(d.slice(i * 3, i * 3 + 3))
	return l


# ------------------------------------------------------------------ el suelo

static var u_i := 0          # último sitio preguntado: fila, resto y lateral
static var u_f := 0.0
static var u_l := 0.0

## Fila de la tabla y lateral de un punto. false = lejos de la carretera
static func donde(x: float, z: float) -> bool:
	var a := int((x - _mn.x) / 16.0)
	var b := int((z - _mn.y) / 16.0)
	if a < 0 or b < 0 or a >= _cx or b >= _cz:
		return false
	var i := _cer[b * _cx + a]
	if i < 0:
		return false
	var p := PT[i]
	var t := TG[i]
	var dx := x - p.x
	var dz := z - p.y
	var f := (dx * t.x + dz * t.y) * 0.2
	# en curva y lejos del eje la fila se desplaza: se corrige una vez
	var l := dx * t.y - dz * t.x
	f /= maxf(0.35, 1.0 - l * CU[i])
	if f < -0.5 or f > 0.5:
		i = clampi(i + roundi(f), 0, N - 1) if cual == 1 else posmod(i + roundi(f), N)
		p = PT[i]
		t = TG[i]
		dx = x - p.x
		dz = z - p.y
		l = dx * t.y - dz * t.x
		f = (dx * t.x + dz * t.y) * 0.2 / maxf(0.35, 1.0 - l * CU[i])
	if f < 0.0:
		i = i - 1 if i > 0 else (N - 1 if cual != 1 else 0)
		f += 1.0
	u_i = i
	u_f = clampf(f, 0.0, 1.0)
	u_l = l
	return l > -110.0 and l < 110.0


## ¿Se puede estar aquí? (dentro de las barreras, con un margen)
static func cabe(x: float, z: float, margen := 2.0) -> bool:
	if not donde(x, z):
		return false
	var lim := izq[u_i] if u_l > 0.0 else -der[u_i]
	return absf(u_l) < minf(lim, CAMPO) - margen and alto(x, z) > 0.1


static func alto(x: float, z: float) -> float:
	if donde(x, z):
		var c := _col[int(u_l + 110.0)]
		var t := (u_l - LC[c]) / (LC[c + 1] - LC[c])
		var a := u_i * NC + c
		var b := a + NC if u_i < N - 1 else (c if cual != 1 else a)
		var h0 := H[a] + (H[a + 1] - H[a]) * t
		return maxf(FONDO, h0 + (H[b] + (H[b + 1] - H[b]) * t - h0) * u_f)
	var gx := clampf((x - _mn.x) * 0.1, 0.0, _gx - 1.001)
	var gz := clampf((z - _mn.y) * 0.1, 0.0, _gz - 1.001)
	var i := int(gx)
	var j := int(gz)
	gx -= i
	gz -= j
	var k := j * _gx + i
	var h := G[k] + (G[k + 1] - G[k]) * gx
	return maxf(FONDO, h + (G[k + _gx] + (G[k + _gx + 1] - G[k + _gx]) * gx - h) * gz)


## Vector4(altura, blandura, agarre, rugosidad)
static func muestra(x: float, z: float) -> Vector4:
	var h := alto(x, z)
	if not donde(x, z):
		return Vector4(h, 0.2, 0.9, 0.3)
	var al := absf(absf(u_l) - OFF[u_i])
	if al < ANCHO + 0.4 or absf(u_l) < ANCHO + 0.4 and OFF[u_i] < ANCHO:
		return Vector4(h, 0.0, 1.28, 0.02)
	if cual == 1:
		return Abismo.muestra(h, u_l, zi[u_i], charco())
	if cual == 2:
		return Vector4(h, 0.0, 1.2, 0.05)
	if h < 0.05:
		return Vector4(h, 0.46, 0.8, 0.2)          # chapoteando
	match zi[u_i]:
		0:
			if u_l > 21.0:
				return Vector4(h, 0.4, 0.95, 0.12)
			return Vector4(h, 0.02, 1.15, 0.06)
		1:
			if u_l > 23.0:
				return Vector4(h, 0.4, 0.95, 0.12)
			return Vector4(h, 0.0, 1.2, 0.05)
		3:
			return Vector4(h, 0.3, 0.95, 0.25)
		4, 7:
			return Vector4(h, 0.05, 1.05, 0.2)
		5:
			return Vector4(h, 0.12, 0.95, 0.3)
	return Vector4(h, 0.1, 0.95, 0.2)


## Centro de la calzada que le toca a un coche con ese carril en ese metro de la isla
static func carril(i: int, c: float) -> float:
	var of := OFF[i]
	if of < 0.5:
		return clampf(c * 0.2, -8.4, 8.4)
	var l := 1.0 if c >= 0.0 else -1.0
	return l * of + clampf(c * 0.2, -8.4, 8.4) * clampf(1.0 - of / 14.0, 0.0, 1.0) + clampf(fposmod(c * 7.3, 13.0) - 6.5, -6.5, 6.5) * clampf(of / 14.0, 0.0, 1.0)


## Que la cámara no se meta en paredes ni techos (solo donde los hay)
static func corrige_camara(p: Vector3, f: int) -> Vector3:
	return Abismo.corrige_camara(p, f) if cual == 1 else Tinta.corrige_camara(p, f)


# ------------------------------------------------------------------ pintura

## Toda la luz se hace de una vez, en la pasada del sol (en Compatibility el sol con sombras se suma aparte y lo quemaba todo)
const LUZ := """
void light() {
	float at = ATTENUATION;
	if (LIGHT_IS_DIRECTIONAL) {
		float luz = smoothstep(-0.15, 0.75, dot(NORMAL, LIGHT));
		DIFFUSE_LIGHT += (LIGHT_COLOR / PI * luz + relleno) * at + relleno * vec3(0.40, 0.46, 0.62) * (1.0 - at);
	} else {
		DIFFUSE_LIGHT += LIGHT_COLOR * at * (0.3 + 0.7 * smoothstep(-0.05, 0.4, dot(NORMAL, LIGHT))) / PI;
	}
}
"""
const SUELO := """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform sampler2D tex_arena : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D tex_pared : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D tex_asfalto : source_color, repeat_enable, filter_linear_mipmap;
uniform bool baja = false;
uniform vec3 relleno = vec3(0.42, 0.49, 0.62);
varying vec3 wpos;
varying vec3 wnor;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnor = NORMAL;
}
float raya(float x, float c, float w) {
	float f = fwidth(x) + 0.004;
	return 1.0 - smoothstep(w * 0.5 - f * 0.5, w * 0.5 + f, abs(x - c));
}
float lum(vec3 c) { return dot(c, vec3(0.33, 0.34, 0.33)); }
void fragment() {
	float s = UV2.x;
	float l = UV2.y;
	float al = abs(l);
	float roca = clamp(UV.x, 0.0, 1.0);
	float verde = clamp(UV.y, 0.0, 1.0);
	float pav = 1.0 - COLOR.a;
	float dc = length(VERTEX);
	float n = texture(ruido, wpos.xz * 0.0137).r;
	float n2 = texture(ruido, wpos.xz * 0.087 + vec2(0.37, 0.11)).r;
	float nm = texture(ruido, wpos.xz * 0.0031 + vec2(0.5, 0.2)).r;
	vec3 c = COLOR.rgb * (0.86 + 0.28 * nm);
	// arena: rizos finos de la foto
	float ar = (1.0 - roca) * (1.0 - verde) * (1.0 - pav);
	vec3 ta = texture(tex_arena, wpos.xz / 7.0).rgb;
	c *= mix(1.0, clamp(lum(ta) / 0.42, 0.72, 1.28), ar * 0.55);
	// hierba: matas
	float mata = mix(texture(ruido, wpos.xz * 0.43 + vec2(0.4, 0.8)).r, n2, smoothstep(15.0, 110.0, dc) * 0.75);
	c *= mix(1.0, 0.66 + 0.68 * mata, verde * 0.8);
	c = mix(c, c * vec3(1.16, 1.08, 0.72), verde * smoothstep(0.52, 0.74, n) * 0.6);
	// roca: foto de pared en tres planos y capas
	if (roca > 0.01) {
		vec3 w = pow(abs(wnor), vec3(4.0));
		w /= (w.x + w.y + w.z);
		vec3 tp = texture(tex_pared, vec2(wpos.x + wpos.z, -wpos.y) / 15.0).rgb;
		if (!baja) {
			tp = texture(tex_pared, vec2(wpos.z, -wpos.y) / 15.0).rgb * w.x + texture(tex_pared, vec2(wpos.x, -wpos.y) / 15.0).rgb * w.z + texture(tex_pared, wpos.xz / 15.0).rgb * w.y;
		}
		float capa = texture(ruido, vec2(wpos.y * 0.09 + n * 0.3, 0.3)).r;
		c = mix(c, c * clamp(lum(tp) / 0.40, 0.62, 1.6) * (0.84 + 0.40 * capa), roca);
	}
	// campos de flores: hileras de color a lo largo de la carretera
	if (UV.y > 1.45) {
		float k = floor(al / 7.0) + (l < 0.0 ? 3.0 : 0.0);
		k = mod(k, 6.0);
		vec3 f = k < 0.5 ? vec3(0.83, 0.04, 0.05) : (k < 1.5 ? vec3(0.95, 0.60, 0.02) : (k < 2.5 ? vec3(0.80, 0.09, 0.40) : (k < 3.5 ? vec3(0.90, 0.84, 0.76) : (k < 4.5 ? vec3(0.36, 0.10, 0.55) : vec3(0.93, 0.26, 0.04)))));
		float hil = smoothstep(0.18, 0.42, abs(fract(al / 1.4) - 0.5) * 2.0);
		float lejos = clamp(fwidth(al) * 1.2, 0.0, 1.0);
		hil = mix(hil, 0.62, lejos);
		float puntos = mix(0.55 + 0.75 * texture(ruido, wpos.xz * 1.3).r, 1.0, lejos);
		float calle = smoothstep(0.0, 0.35, abs(fract(al / 7.0) - 0.5) * -1.0 + 0.47);
		vec3 cf = mix(vec3(0.13, 0.30, 0.05), f * puntos * 1.12, clamp(hil * 1.25, 0.0, 1.0) * calle);
		c = mix(c, cf, smoothstep(1.45, 1.75, UV.y));
	}
	// paseo: baldosa con olas de dos colores
	if (pav > 0.01) {
		float o = sin(l * 1.25 + sin(s * 0.628) * 1.15);
		float ola = smoothstep(-0.12 - fwidth(o), 0.12 + fwidth(o), o);
		float lejos = clamp(fwidth(l) * 0.7, 0.0, 1.0);
		vec2 q = abs(fract(vec2(s, l) * 0.5) - 0.5);
		float junta = smoothstep(0.5, 0.46, max(q.x, q.y));
		c = mix(c, c * mix(mix(vec3(0.62, 0.42, 0.36), vec3(1.06), ola), vec3(0.84), lejos * 0.8) * mix(0.8 + 0.2 * junta, 0.97, lejos), pav * step(0.0, l));
		c = mix(c, c * mix(0.78 + 0.22 * junta, 0.95, lejos) * (0.9 + 0.2 * n2), pav * step(l, 0.0));
	}
	// carretera
	if (al < 13.0 && l > -100.0) {
		float zona = floor(-UV.x * 10.0 - 0.5);
		float banda = step(0.5, fract(s / 20.0));
		vec3 tas = texture(tex_asfalto, wpos.xz / 5.0).rgb;
		vec3 as = vec3(0.225, 0.232, 0.262) * (1.0 + 0.12 * banda) * clamp(lum(tas) / 0.42, 0.72, 1.35) * (0.9 + 0.22 * nm);
		as *= 1.0 - 0.14 * smoothstep(0.9, 0.0, abs(abs(abs(al - 5.5) - 2.75) - 0.85));          // rodadas
		float pint = raya(al, 10.55, 0.22) + (raya(al, 0.0, 0.2) + raya(al, 5.5, 0.17)) * step(fract(s / 10.0), 0.45);
		as = mix(as, vec3(0.80, 0.80, 0.76), clamp(pint, 0.0, 1.0) * (0.78 + 0.22 * n2));
		// piano: rojo y blanco (y otros colores según la zona)
		vec3 kc = vec3(0.78, 0.035, 0.03);
		if (zona > 0.5) { kc = vec3(0.02, 0.17, 0.62); }
		if (zona > 2.5) { kc = vec3(0.86, 0.40, 0.02); }
		if (zona > 3.5) { kc = vec3(0.78, 0.035, 0.03); }
		if (zona > 4.5) { kc = vec3(0.03, 0.30, 0.10); }
		if (zona > 5.5) { kc = vec3(0.74, 0.05, 0.30); }
		if (zona > 6.5) { kc = vec3(0.02, 0.22, 0.62); }
		float fk = fwidth(s) * 0.5;
		float tr = abs(fract(s / 5.0) - 0.5) * 2.0;
		vec3 pk = mix(kc, vec3(0.86, 0.85, 0.80), smoothstep(0.5 - fk, 0.5 + fk, tr));
		float fa = fwidth(al);
		as = mix(as, pk, smoothstep(10.9 - fa, 10.9 + fa * 0.5, al));
		c = mix(as, c, smoothstep(12.0 - fa * 0.5, 12.0 + fa, al));
	}
	ALBEDO = c;
	AO = 0.0;
	ROUGHNESS = 1.0;
}
"""
const PIEZA := """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled%s;
uniform vec3 relleno = vec3(0.42, 0.49, 0.62);
uniform float encendido = 0.0;
varying vec3 tinte;
void vertex() {
	float f = INSTANCE_CUSTOM.w * 6.2832;
	vec3 w = MODEL_MATRIX[3].xyz;
	tinte = mix(vec3(1.0), INSTANCE_CUSTOM.rgb, UV2.x);
	MOVER
}
void fragment() {
	FONDO
	ALBEDO = c;
	AO = 0.0;
	EMISSION = c * UV.y * (0.35 + encendido);
	ROUGHNESS = 1.0;
}
"""
## En el móvil la luz de las piezas se hace por vértice y de una sola pasada: se ve igual y cuesta la cuarta parte
const PIEZA_L := """
shader_type spatial;
render_mode unshaded, shadows_disabled%s;
uniform vec3 relleno = vec3(0.42, 0.49, 0.62);
uniform vec3 sol_dir = vec3(0.4, 0.8, 0.4);
uniform vec3 sol_luz = vec3(1.0);
uniform vec4 bruma = vec4(0.0);          // ver Abismo.PIE_L
uniform float encendido = 0.0;
varying vec3 tinte;
varying vec3 lz;
void vertex() {
	float f = INSTANCE_CUSTOM.w * 6.2832;
	vec3 w = MODEL_MATRIX[3].xyz;
	tinte = mix(vec3(1.0), INSTANCE_CUSTOM.rgb, UV2.x);
	MOVER
	vec3 nw = normalize(mat3(MODEL_MATRIX) * NORMAL);
	lz = sol_luz * smoothstep(-0.15, 0.75, dot(nw, sol_dir)) + relleno + UV.y * (0.35 + encendido);
}
void fragment() {
	FONDO
	c *= lz;
	ALBEDO = sqrt(c * (c + 2.0 * bruma.rgb * sqrt(exp(min(length(VERTEX) * bruma.a, 5.0)) - 1.0)));
}
"""
const MECE := """
	float o = sin(TIME * 1.4 + f + w.x * 0.03) * 0.6 + sin(TIME * 2.9 + f * 2.0 + UV.x * 4.0) * 0.4;
	VERTEX.xz += UV.x * vec2(0.22, 0.14) * o;
	VERTEX.y += UV.x * 0.12 * sin(TIME * 2.2 + f + UV.x * 5.0);
"""
const GIRA := """
	float a = TIME * 0.55 + f;
	VERTEX.xy = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy;
	NORMAL.xy = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * NORMAL.xy;
"""
const ORBITA := """
	float a = -TIME * 0.16;
	mat2 g = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a)));
	VERTEX.xz = g * VERTEX.xz;
	NORMAL.xz = g * NORMAL.xz;
	VERTEX.y += sin(TIME * 0.5) * 3.0;
"""
const AVE := """
	float o = sin(TIME * (5.0 + INSTANCE_CUSTOM.w * 2.0) + f);
	o *= 0.35 + 0.65 * step(0.0, sin(TIME * 0.7 + f));
	VERTEX.y += UV.x * UV.x * 0.55 * o + UV.x * 0.12;
"""
## Fachadas: 0 ventanas sueltas, 1 terrazas corridas, 2 muro de cristal. UV2 en metros; UV.x = tipo
const TORRE := """
	vec2 q = UV2;
	float piso = 3.2;
	vec2 f = fwidth(q) + 0.001;
	float yy = fract(q.y / piso);
	vec3 pared = COLOR.rgb * tinte;
	vec3 vid = mix(vec3(0.045, 0.12, 0.19), vec3(0.20, 0.40, 0.58), clamp(yy * 0.8 + 0.15 * sin(floor(q.y / piso) * 2.3 + floor(q.x / 3.0) * 1.7), 0.0, 1.0));
	float ven = 0.0;
	float media = 0.4;
	if (UV.x < 0.5) {
		float xx = fract(q.x / 2.9);
		ven = smoothstep(0.0, f.x, (0.5 - abs(xx - 0.5)) * 2.9 - 0.72) * smoothstep(0.0, f.y, (0.5 - abs(yy - 0.52)) * piso - 0.72);
		media = 0.26;
	} else if (UV.x < 1.5) {
		float xx = fract(q.x / 5.8);
		ven = smoothstep(0.0, f.y, (0.5 - abs(yy - 0.45)) * piso - 0.42) * smoothstep(0.0, f.x, (0.5 - abs(xx - 0.5)) * 5.8 - 0.35);
		media = 0.55;
	} else {
		float xx = fract(q.x / 2.2);
		ven = smoothstep(0.0, f.x, (0.5 - abs(xx - 0.5)) * 2.2 - 0.07) * smoothstep(0.0, f.y, (0.5 - abs(yy - 0.5)) * piso - 0.20);
		media = 0.8;
		vid = mix(vec3(0.03, 0.20, 0.32), vec3(0.24, 0.52, 0.70), smoothstep(0.0, 70.0, q.y + 6.0 * sin(q.x * 0.3)));
	}
	ven = mix(ven, media, smoothstep(0.9, 2.2, max(f.x, f.y)));
	vec3 c = mix(pared, vid, ven);
	float luzv = ven * step(0.55, fract(sin(floor(q.x / 2.9) * 12.9 + floor(q.y / piso) * 78.2) * 437.5)) * 1.8;
"""
const SOMBRA := """
shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, cull_disabled;
uniform sampler2D tex : filter_linear_mipmap;
uniform vec3 color = vec3(0.012, 0.030, 0.105);
uniform float fuerza = 0.52;
void fragment() {
	ALBEDO = color;
	ALPHA = texture(tex, UV).r * fuerza;
}
"""
const CAE := """
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	FORMA
	ALBEDO = c;
}
"""
const MAR := """
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform sampler2D orilla : repeat_disable, filter_linear;
uniform vec2 mn;
uniform vec2 tam;
uniform vec3 luz = vec3(1.0);
uniform vec3 cielo = vec3(0.45, 0.68, 0.92);
uniform vec3 sol_dir = vec3(0.3, 0.6, 0.5);
uniform vec3 sol_col = vec3(1.0, 0.95, 0.8);
varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 q = (wp.xz - mn) / tam;
	float fuera = step(max(abs(q.x - 0.5), abs(q.y - 0.5)), 0.499);
	float d = mix(128.0, texture(orilla, q).r, fuera);
	vec2 t = vec2(TIME * 0.018, TIME * 0.011);
	float n1 = texture(ruido, wp.xz * 0.022 + t).r;
	float n2 = texture(ruido, wp.xz * 0.061 - t * 1.7).r;
	float n3 = texture(ruido, wp.xz * 0.0041 + t * 0.2).r;
	float d2 = d + (n1 - 0.5) * 5.0;
	vec3 c = mix(vec3(0.50, 0.62, 0.42), vec3(0.055, 0.56, 0.52), smoothstep(-1.0, 7.0, d2));
	c = mix(c, vec3(0.010, 0.30, 0.46), smoothstep(9.0, 46.0, d2 + (n3 - 0.5) * 26.0));
	c = mix(c, vec3(0.006, 0.115, 0.30), smoothstep(40.0, 118.0, d2 + (n3 - 0.5) * 40.0));
	c *= 0.84 + 0.34 * n2 * n1 * 2.0;
	// el cielo se refleja más cuanto más de lado se mira
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	float dist = length(CAMERA_POSITION_WORLD - wp);
	float dt = 1.0 / (1.0 + dist * 0.006);
	vec3 nor = normalize(vec3((n1 - 0.5) * 0.5 * dt, 1.0, (n2 - 0.5) * 0.5 * dt));
	float fr = pow(1.0 - clamp(dot(v, nor), 0.0, 1.0), 4.0);
	c = mix(c, cielo, fr * 0.62);
	// brillos del sol
	vec3 r = reflect(-v, normalize(vec3((n1 - 0.5) * 0.9, 1.0, (n2 - 0.5) * 0.9)));
	float sp = pow(max(dot(r, sol_dir), 0.0), 60.0);
	c += sol_col * smoothstep(0.3, 0.8, sp) * 0.55 * smoothstep(900.0, 60.0, dist);
	// espuma: la que rompe y las olas que vienen
	float borde = 1.0 - smoothstep(0.3, 1.5 + 0.7 * sin(TIME * 0.8 + n3 * 20.0) + n2 * 1.8, d + 0.4);
	float fase = d * 0.36 + TIME * 0.62 + (n3 - 0.5) * 9.0;
	float cr = smoothstep(0.80, 0.97, sin(fase)) * smoothstep(17.0, 4.0, d) * smoothstep(0.28, 0.5, n2);
	float es = clamp(borde + cr * 0.9, 0.0, 1.0) * fuera;
	c = mix(c, vec3(0.94, 0.97, 0.98), es);
	ALBEDO = c * luz;
}
"""
const CIELO := """
shader_type sky;
render_mode use_debanding;
uniform sampler2D tex : repeat_enable, filter_linear;          // L = luz de la nube, A = nube
uniform vec3 cenit : source_color = vec3(0.05, 0.27, 0.78);
uniform vec3 medio : source_color = vec3(0.22, 0.56, 0.95);
uniform vec3 horizonte : source_color = vec3(0.72, 0.89, 0.98);
uniform vec3 bruma : source_color = vec3(0.98, 0.95, 0.86);
uniform vec3 col_nubes : source_color = vec3(1.0);
uniform vec3 sombra_nubes : source_color = vec3(0.55, 0.70, 0.90);
uniform vec3 suelo : source_color = vec3(0.35, 0.6, 0.8);
uniform float nubes = 1.0;
uniform float brasa = 0.0;
uniform float disco = 1.0;
void sky() {
	vec3 d = EYEDIR;
	float y = max(d.y, 0.0);
	vec3 c = mix(horizonte, medio, smoothstep(0.0, 0.26, y));
	c = mix(c, cenit, smoothstep(0.2, 0.85, y));
	c = mix(c, bruma, exp(-y * 20.0) * 0.4);
	float s = max(dot(d, LIGHT0_DIRECTION), 0.0);
	vec2 q = vec2(atan(d.x, d.z) / 6.2832 + 0.5 + TIME * 0.00025, 1.0 - clamp(asin(clamp(d.y, -1.0, 1.0)) / 0.78, 0.0, 1.0));
	vec4 t = textureLod(tex, q, 0.0);
	float a = t.a * nubes * step(0.0, d.y);
	c += LIGHT0_COLOR * (pow(s, 1200.0) * 4.0 * disco + pow(s, 60.0) * 0.35 * disco + pow(s, 8.0) * 0.12) * (1.0 - a);
	vec3 cn = mix(sombra_nubes, col_nubes, t.r);
	cn += LIGHT0_COLOR * pow(s, 6.0) * 0.12;
	c = mix(c, cn, a);
	vec2 hd = normalize(d.xz + vec2(1e-5));
	float ha = max(0.0, dot(hd, normalize(LIGHT0_DIRECTION.xz + vec2(1e-5))));
	c += brasa * vec3(1.0, 0.42, 0.12) * pow(ha, 4.0) * exp(-y * 5.0) * 0.5;
	c = mix(c, suelo, smoothstep(0.0, -0.05, d.y));
	COLOR = c;
}
"""


static func _t(nom: String) -> Texture2D:
	if not _tex.has(nom):
		_tex[nom] = Datos.tex("res://texturas/%s" % nom)
	return _tex[nom]


static func _nuevo(cod: String) -> ShaderMaterial:
	var s := Shader.new()
	s.code = cod
	var m := ShaderMaterial.new()
	m.shader = Datos.cache_shader(s)
	m.set_shader_parameter("relleno", _relleno)
	return m


static var _relleno := Vector3(0.42, 0.49, 0.62)


static func ruido() -> Texture2D:
	return _t("i_ruido.png")


static func material(nom: String) -> Material:
	if _mats.has(nom):
		return _mats[nom]
	if Datos.compatible:
		_mats[nom] = _sencillo(nom)
		return _mats[nom]
	var m := _hace(nom)
	if TURNO.has(nom):
		m.render_priority = TURNO[nom]
	_mats[nom] = m
	return m


## Quién se pinta antes: lo que tapa, primero; el suelo, el monte y el mar, al final, y así lo escondido no cuesta
const TURNO := {"torre": 1, "letrero": 1, "cartel": 1, "suelo": 6, "cae": 7, "charca": 7, "mar": 12}
static var ligero := false
static var _sol_puesto := Vector3.ZERO


## Con las piezas ligeras el sol no llega solo: se les dice de dónde viene y de qué color
static func sol_piezas(sol: DirectionalLight3D) -> void:
	if not ligero:
		return
	var c := sol.light_color.srgb_to_linear() * sol.light_energy
	var v := Vector3(c.r, c.g, c.b)
	if v.distance_squared_to(_sol_puesto) < 0.00005:
		return
	_sol_puesto = v
	for k: String in _mats:
		if _mats[k] is ShaderMaterial:
			(_mats[k] as ShaderMaterial).set_shader_parameter("sol_luz", v)
			if k != "mar":
				(_mats[k] as ShaderMaterial).set_shader_parameter("sol_dir", sol.global_basis.z if sol.is_inside_tree() else sol.basis.z)


static func bruma_piezas(v: Vector4) -> void:
	for k in ["pieza", "hoja", "gira"]:
		if ligero and _mats.get(k) is ShaderMaterial:          # (en gráficos compatibles son materiales normales)
			(_mats[k] as ShaderMaterial).set_shader_parameter("bruma", v)


static func _hace(nom: String) -> ShaderMaterial:
	var m: ShaderMaterial
	if ligero and nom in ["pieza", "hoja", "gira"]:
		var dos := nom == "hoja"
		return _nuevo((PIEZA_L % (", cull_disabled" if dos else "")).replace("MOVER", GIRA if nom == "gira" else MECE).replace("FONDO", "vec3 c = COLOR.rgb * tinte;"))
	match nom:
		"suelo":
			m = _nuevo(SUELO + LUZ)
			m.set_shader_parameter("ruido", ruido())
			m.set_shader_parameter("tex_arena", _t("arena.png"))
			m.set_shader_parameter("tex_pared", _t("pared.png"))
			m.set_shader_parameter("tex_asfalto", _t("asfalto.png"))
			m.set_shader_parameter("baja", OS.has_feature("mobile") or Datos.graficos_bajos)
		"pieza":
			m = _nuevo((PIEZA % "").replace("MOVER", MECE).replace("FONDO", "vec3 c = COLOR.rgb * tinte;") + LUZ)
		"hoja":
			m = _nuevo((PIEZA % ", cull_disabled").replace("MOVER", MECE).replace("FONDO", "vec3 c = COLOR.rgb * tinte;\n	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;") + LUZ)
		"ave":
			m = _nuevo((PIEZA % ", cull_disabled").replace("MOVER", AVE).replace("FONDO", "vec3 c = COLOR.rgb;") + LUZ)
		"gira":
			m = _nuevo((PIEZA % "").replace("MOVER", GIRA).replace("FONDO", "vec3 c = COLOR.rgb * tinte;") + LUZ)
		"orbita", "pancarta":
			m = _nuevo((PIEZA % ", cull_disabled").replace("shader_type spatial;", "shader_type spatial;\nuniform sampler2D tex : source_color, filter_linear_mipmap;").replace("MOVER", ORBITA).replace("FONDO", "vec3 c = COLOR.rgb;" if nom == "orbita" else "vec3 c = texture(tex, UV2).rgb;") + LUZ)
			if nom == "pancarta":
				m.set_shader_parameter("tex", _t("i_pancarta.png"))
		"letrero":
			m = _nuevo((PIEZA % "").replace("shader_type spatial;", "shader_type spatial;\nuniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;").replace("MOVER", "").replace("FONDO", "vec3 c = texture(tex, UV2).rgb;") + LUZ)
			m.set_shader_parameter("tex", _t("i_letreros.png"))
		"sombra":
			m = _nuevo(SOMBRA)
			m.set_shader_parameter("tex", _t("i_sombras.png"))
		"torre":
			m = _nuevo((PIEZA % "").replace("MOVER", "tinte = INSTANCE_CUSTOM.rgb;").replace("UV.y *", "").replace("FONDO", TORRE).replace("(0.35 + encendido)", "luzv * encendido") + LUZ)
		"cae", "charca":
			m = _nuevo(CAE.replace("FORMA", "vec2 q = vec2(UV2.x * 0.16, UV2.y * 0.05 - TIME * 0.55);\n	float a = texture(ruido, q).r * 0.6 + texture(ruido, q * vec2(2.7, 1.6)).r * 0.4;\n	vec3 c = mix(vec3(0.18, 0.52, 0.62), vec3(0.94, 0.98, 1.0), smoothstep(0.32, 0.62, a + 0.12 * abs(UV2.x)));" if nom == "cae" else "vec2 q = wp.xz * 0.05;\n	float a = texture(ruido, q + vec2(TIME * 0.03, 0.0)).r * texture(ruido, q * 1.7 - vec2(0.0, TIME * 0.04)).r;\n	vec3 c = mix(vec3(0.05, 0.36, 0.38), vec3(0.75, 0.95, 0.95), smoothstep(0.34, 0.5, a));\n	c = mix(c, vec3(0.92, 0.98, 0.98), smoothstep(0.86, 1.0, UV2.x) * 0.6);"))
			m.set_shader_parameter("ruido", ruido())
		"cartel":
			m = _nuevo((PIEZA % "").replace("shader_type spatial;", "shader_type spatial;\nuniform sampler2D tex : source_color, filter_linear_mipmap;\nvarying float cual;").replace("MOVER", "cual = floor(INSTANCE_CUSTOM.w * 7.99);").replace("FONDO", "vec3 c = texture(tex, (UV2 + vec2(mod(cual, 2.0), floor(cual * 0.5))) * vec2(0.5, 0.25)).rgb;") + LUZ)
			m.set_shader_parameter("tex", _t("i_carteles.png"))
		"mar":
			m = _nuevo(MAR)
			m.set_shader_parameter("ruido", ruido())
			var im := Image.create_from_data(int(_res.get_meta("ow")), int(_res.get_meta("oh")), false, Image.FORMAT_RH, _res.get_meta("orilla"))
			m.set_shader_parameter("orilla", ImageTexture.create_from_image(im))
			m.set_shader_parameter("mn", _mn if cual == 0 else Vector2(float(_res.get_meta("omx")), float(_res.get_meta("omz"))))
			m.set_shader_parameter("tam", Vector2(im.get_width(), im.get_height()) * 5.0)
	return m


## Gráficos compatibles: nada de shaders propios, solo el color de cada vértice
static func _sencillo(nom: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = nom != "mar" and nom != "sombra"
	m.roughness = 1.0
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	match nom:
		"mar", "charca":
			m.albedo_color = Color(0.08, 0.42, 0.62)
		"cae":
			m.albedo_color = Color(0.8, 0.94, 1.0)
		"hoja", "ave", "orbita", "pancarta":
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"sombra":
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color = Color(0.05, 0.08, 0.2, 0.0)
	return m


## Y como el asfalto lo pinta el shader del suelo, aquí va una cinta gris con sus rayas
static func _firme_sencillo(raiz: Node3D) -> void:
	for tr in range(0, N, 40):
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(tr, mini(tr + 40, N)):
			var j := (i + 1) % N
			for q: Array in [[-12.0, -10.8, Color(0.8, 0.12, 0.1) if i % 2 else Color.WHITE], [-10.8, -0.15, Color(0.36, 0.37, 0.41)], [-0.15, 0.15, Color.WHITE if i % 2 else Color(0.36, 0.37, 0.41)], [0.15, 10.8, Color(0.36, 0.37, 0.41)], [10.8, 12.0, Color(0.8, 0.12, 0.1) if i % 2 else Color.WHITE]]:
				for lado in ([-1.0, 1.0] if OFF[i] > 1.0 else [1.0]):
					var v: Array = []
					for w: Array in [[i, q[0]], [i, q[1]], [j, q[1]], [j, q[0]]]:
						var l: float = OFF[w[0]] * lado + float(w[1])
						var p := PT[w[0]] + Vector2(TG[w[0]].y, -TG[w[0]].x) * l
						v.append(Vector3(p.x, alto(p.x, p.y) + 0.06, p.y))
					for k in [0, 1, 2, 0, 2, 3]:
						s.set_color(q[2])
						s.set_normal(Vector3.UP)
						s.add_vertex(v[k])
		var mi := MeshInstance3D.new()
		mi.mesh = s.commit()
		var m := _sencillo("firme")
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.material_override = m
		mi.visibility_range_end = 900.0
		raiz.add_child(mi)


static func cielo() -> ShaderMaterial:
	if not _mats.has("cielo"):
		var m := _nuevo(CIELO)
		m.set_shader_parameter("tex", _t("i_nubes.png"))
		_mats["cielo"] = m
	return _mats["cielo"]


# ------------------------------------------------------------------ montar

static func montar(raiz: Node3D, baja := false) -> void:
	plano()
	if ligero != baja:
		_mats.clear()
	ligero = baja
	_sol_puesto = Vector3.ZERO
	if cual == 2:
		await Tinta.montar(raiz, baja)
		_mar(raiz)
		return
	if cual == 1:
		await Abismo.montar(raiz, baja)
		await _piezas(raiz, baja)
		_mar(raiz)
		if Datos.compatible:
			_firme_sencillo(raiz)
		return
	var ms: Resource = load("res://modelos/costa_suelo.res")
	for q: Array in ms.get_meta("mallas"):
		await Datos.respira("isla")
		var mi := MeshInstance3D.new()
		mi.mesh = q[2]
		mi.position = q[3]
		mi.material_override = material("suelo")
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if q[0] == "suelo":
			mi.visibility_range_end = 1100.0 if baja else 1900.0
		raiz.add_child(mi)
	var ob: Resource = load("res://modelos/costa_obra.res")
	for q: Array in ob.get_meta("mallas"):
		await Datos.respira("isla")
		var m: ArrayMesh = q[2]
		for i in m.get_surface_count():
			m.surface_set_material(i, material(m.surface_get_name(i)))
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.position = q[3]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = float(q[4]) * (0.65 if baja and float(q[4]) < 1200.0 else 1.0)
		if q[0] == "avion":
			mi.custom_aabb = AABB(Vector3(-260, 0, -260), Vector3(520, 140, 520))
		raiz.add_child(mi)
	await _piezas(raiz, baja)
	if Datos.compatible:
		_firme_sencillo(raiz)
	_mar(raiz)


static func _mar(raiz: Node3D) -> void:
	var mar := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(16000, 16000)
	mar.mesh = pl
	mar.position = Vector3(_mn.x + _gx * 5.0, 0.0, _mn.y + _gz * 5.0) if cual == 0 else Vector3(1200, 0, 1500)
	mar.material_override = material("mar")
	mar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(mar)


static func _maciza(m: ArrayMesh) -> ArrayMesh:
	var k := "maciza_%d" % m.get_instance_id()
	if not _mats.has(k):
		var o := m.duplicate() as ArrayMesh
		for i in o.get_surface_count():
			o.surface_set_material(i, Abismo.material(o.surface_get_name(i) + "_l"))
		_mats[k] = o
	return _mats[k]


## Palmeras, sombrillas, torres, pinos…: un MultiMesh por clase y trozo de 100 m, con versión de lejos
static func _piezas(raiz: Node3D, baja: bool) -> void:
	var por := {}
	for q: Array in (load("res://modelos/costa_piezas.res") as Resource).get_meta("mallas"):
		await Datos.respira("piezas")
		var m: ArrayMesh = q[2]
		for i in m.get_surface_count():
			m.surface_set_material(i, material(m.surface_get_name(i)))
		por[int(q[1])] = m
	var pre: String = ["costa", "abismo"][cual]
	if cual == 1:          # las piezas propias de la ruta van detrás, con el número en negativo
		for q: Array in (load("res://modelos/abismo_piezas.res") as Resource).get_meta("mallas"):
			var m: ArrayMesh = q[2]
			for i in m.get_surface_count():
				m.surface_set_material(i, Abismo.material(m.surface_get_name(i)))
			por[-10 - int(q[1])] = m
	var st: Resource = load("res://modelos/%s_sitios.res" % pre)
	var buf: PackedFloat32Array = st.get_meta("buf")
	var k := 0.7 if baja else 1.0
	for q: Array in st.get_meta("tabla"):
		await Datos.respira("piezas")
		var n := int(q[2])
		var p0 := int(q[3])
		var b := buf.slice(p0, p0 + n * 20)
		var propia: bool = q.size() > 14 and int(q[14]) == 1
		if Datos.compatible and not propia:          # sin shader no hay tinte por pieza: va en el color
			for i in n:
				for j in 3:
					b[i * 20 + 12 + j] = lerpf(1.0, b[i * 20 + 16 + j], 0.7)
		var ab := AABB(Vector3(q[8], q[9], q[10]), Vector3(q[11], q[12], q[13]))
		var cerca := float(q[4]) * (k if float(q[4]) > 215.0 or not baja else 0.52)          # en el móvil lo menudo solo de cerca
		for v in 2:
			var macizo: bool = propia and ligero and not Datos.compatible and por[-10 - int(q[0])].surface_get_name(0) == "corteza"
			if v == 1 and int(q[1]) < 0 and not macizo:
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.use_custom_data = true
			mm.mesh = por[int(q[v]) if not propia else -10 - int(q[0])]
			mm.instance_count = n
			mm.buffer = b
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.custom_aabb = ab
			mi.position = Vector3(q[6], 0, q[7])
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if macizo:          # árboles gigantes: de lejos, con las copas macizas
				mi.visibility_range_end = cerca
				if v == 1:
					mi.visibility_range_begin = Abismo.CORTE_L * 0.8
					mm.mesh = _maciza(mm.mesh)
				else:
					mi.visibility_range_end = Abismo.CORTE_L * 0.8
			elif v == 0:
				mi.visibility_range_end = cerca
			else:
				mi.visibility_range_begin = cerca
				mi.visibility_range_end = float(q[5]) * k
			raiz.add_child(mi)
	for q: Array in (load("res://modelos/%s_sombras.res" % pre) as Resource).get_meta("mallas"):
		await Datos.respira("piezas")
		var mi := MeshInstance3D.new()
		mi.mesh = q[2]
		mi.position = q[3]
		mi.material_override = material("sombra")
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = float(q[4]) * k
		raiz.add_child(mi)


## Luz y cielo según la hora (0 mañana, 1 mediodía, 2 tarde, 3 atardecer): lo pide Clima
const HORAS := [
	{"cenit": Color(0.05, 0.30, 0.80), "medio": Color(0.25, 0.60, 0.96), "horizonte": Color(0.76, 0.91, 0.98), "bruma": Color(1.0, 0.96, 0.86), "nube": Color(1.0, 0.99, 0.96), "nsom": Color(0.60, 0.74, 0.92), "luz": Color(1.0, 0.965, 0.89), "e": 1.32, "amb": Color(0.68, 0.79, 1.0), "ae": 0.78, "niebla": Color(0.66, 0.83, 0.96), "alto": -46.0, "mar": Color(1.0, 1.0, 1.0)},
	{"cenit": Color(0.02, 0.22, 0.74), "medio": Color(0.14, 0.50, 0.95), "horizonte": Color(0.64, 0.86, 0.99), "bruma": Color(0.92, 0.96, 0.98), "nube": Color(1.0, 1.0, 1.0), "nsom": Color(0.56, 0.72, 0.94), "luz": Color(1.0, 0.98, 0.92), "e": 1.38, "amb": Color(0.66, 0.79, 1.0), "ae": 0.80, "niebla": Color(0.58, 0.80, 0.97), "alto": -58.0, "mar": Color(1.02, 1.02, 1.02)},
	{"cenit": Color(0.09, 0.26, 0.66), "medio": Color(0.42, 0.62, 0.88), "horizonte": Color(1.0, 0.86, 0.66), "bruma": Color(1.0, 0.80, 0.54), "nube": Color(1.0, 0.93, 0.80), "nsom": Color(0.66, 0.66, 0.82), "luz": Color(1.0, 0.82, 0.56), "e": 1.3, "amb": Color(0.70, 0.74, 0.98), "ae": 0.72, "niebla": Color(0.88, 0.80, 0.74), "alto": -30.0, "mar": Color(1.0, 0.93, 0.84)},
	{"cenit": Color(0.13, 0.12, 0.42), "medio": Color(0.62, 0.34, 0.58), "horizonte": Color(1.0, 0.55, 0.32), "bruma": Color(1.0, 0.62, 0.30), "nube": Color(1.0, 0.62, 0.46), "nsom": Color(0.46, 0.26, 0.50), "luz": Color(1.0, 0.62, 0.36), "e": 1.25, "amb": Color(0.72, 0.60, 0.92), "ae": 0.70, "niebla": Color(0.86, 0.52, 0.48), "alto": -15.0, "mar": Color(0.92, 0.66, 0.66)}]
const RUMBO_SOL := 0.9


static func ambiente(env: Environment, sol: DirectionalLight3D, hora: int) -> void:
	var h: Dictionary = HORAS[hora]
	var c := cielo()
	for k in [["cenit", "cenit"], ["medio", "medio"], ["horizonte", "horizonte"], ["bruma", "bruma"], ["col_nubes", "nube"], ["sombra_nubes", "nsom"], ["suelo", "niebla"]]:
		c.set_shader_parameter(k[0], h[k[1]])
	c.set_shader_parameter("brasa", 1.0 if hora == 3 else 0.0)
	sol.rotation = Vector3(deg_to_rad(float(h["alto"])), RUMBO_SOL, 0)
	sol.light_color = h["luz"]
	sol.light_energy = h["e"]
	_sol_puesto = Vector3.ZERO
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = h["amb"]
	env.ambient_light_energy = h["ae"]
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.tonemap_exposure = 1.0
	env.adjustment_enabled = false
	env.fog_enabled = true
	env.fog_light_color = h["niebla"]
	env.fog_density = 0.00026
	env.fog_sky_affect = 0.0
	env.fog_sun_scatter = 0.0
	var am := (h["amb"] as Color).srgb_to_linear() * float(h["ae"])
	_relleno = Vector3(am.r, am.g, am.b)
	for k: String in _mats:
		if _mats[k] is ShaderMaterial:
			(_mats[k] as ShaderMaterial).set_shader_parameter("relleno", _relleno)
			(_mats[k] as ShaderMaterial).set_shader_parameter("encendido", 1.0 if hora == 3 else 0.0)
	sol_piezas(sol)
	var nb := env.fog_light_color.srgb_to_linear()
	bruma_piezas(Vector4(sqrt(nb.r), sqrt(nb.g), sqrt(nb.b), env.fog_density) if sol.shadow_enabled else Vector4.ZERO)
	if Datos.compatible:
		return
	var mm: ShaderMaterial = material("mar")
	var lz: Color = h["mar"]
	mm.set_shader_parameter("luz", Vector3(lz.r, lz.g, lz.b))
	var ch := (h["medio"] as Color).lerp(h["horizonte"], 0.55).srgb_to_linear()
	mm.set_shader_parameter("cielo", Vector3(ch.r, ch.g, ch.b))
	mm.set_shader_parameter("sol_dir", sol.basis.z)
	var cs := (h["luz"] as Color).srgb_to_linear()
	mm.set_shader_parameter("sol_col", Vector3(cs.r, cs.g, cs.b))
