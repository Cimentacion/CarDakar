extends RefCounted
## La ruta al abismo: playa, bosque de árboles gigantes, presa, fábrica siniestra y piscinas subterráneas. Todo va con la luz ya cocida en
## cada vértice (pruebas/abismo/): el dibujo solo pone la piel (hormigón, travertino, mármol, corteza, agua) y la sombra de los coches.
## Las tablas (alturas, límites) las lleva Costa.gd, igual que en la isla.

const AVISOS := ["PLAYA DEL FARO", "BOSQUE DE LOS GIGANTES", "PRESA NEGRA", "LA FÁBRICA", "LAS PISCINAS"]
const DUR := 190.0
## Luz de cada tramo: [metro, niebla, densidad, luz ambiente, energía, sol, energía del sol, faros (0..1), nubes del cielo (0 azul, 1 cubierto)]
const LUCES := [
	[0.0, Color(0.68, 0.84, 0.95), 0.00026, Color(0.68, 0.79, 1.0), 0.78, Color(1.0, 0.955, 0.87), 1.3, 0.0, 0.0],
	[900.0, Color(0.66, 0.82, 0.90), 0.00034, Color(0.68, 0.79, 1.0), 0.76, Color(1.0, 0.955, 0.87), 1.25, 0.0, 0.0],
	[1130.0, Color(0.50, 0.62, 0.48), 0.0036, Color(0.66, 0.82, 0.62), 0.60, Color(1.0, 0.90, 0.64), 0.72, 0.15, 0.35],
	[2900.0, Color(0.50, 0.62, 0.50), 0.0036, Color(0.66, 0.82, 0.64), 0.60, Color(1.0, 0.90, 0.66), 0.72, 0.15, 0.6],
	[3110.0, Color(0.50, 0.57, 0.61), 0.00080, Color(0.64, 0.70, 0.78), 0.60, Color(0.90, 0.94, 1.0), 0.66, 0.15, 1.0],
	[3680.0, Color(0.50, 0.57, 0.61), 0.00080, Color(0.64, 0.70, 0.78), 0.60, Color(0.90, 0.94, 1.0), 0.66, 0.15, 1.0],
	[4080.0, Color(0.30, 0.235, 0.22), 0.00100, Color(0.70, 0.66, 0.72), 0.52, Color(1.0, 0.62, 0.42), 0.34, 0.6, 2.0],
	[4315.0, Color(0.25, 0.185, 0.165), 0.0012, Color(0.74, 0.66, 0.68), 0.50, Color(1.0, 0.58, 0.36), 0.32, 0.8, 2.0],
	[4370.0, Color(0.075, 0.085, 0.100), 0.0021, Color(0.74, 0.74, 0.78), 0.54, Color(0.90, 0.94, 1.0), 0.44, 0.75, 1.0],
	[4730.0, Color(0.075, 0.085, 0.100), 0.0021, Color(0.74, 0.74, 0.78), 0.54, Color(0.90, 0.94, 1.0), 0.44, 0.75, 1.0],
	[4770.0, Color(0.27, 0.255, 0.265), 0.0012, Color(0.66, 0.72, 0.80), 0.50, Color(0.88, 0.93, 1.0), 0.46, 0.5, 1.7],
	[5025.0, Color(0.27, 0.255, 0.265), 0.0012, Color(0.66, 0.72, 0.80), 0.50, Color(0.88, 0.93, 1.0), 0.46, 0.5, 1.7],
	[5060.0, Color(0.105, 0.028, 0.016), 0.0042, Color(1.0, 0.44, 0.28), 0.50, Color(1.0, 0.52, 0.30), 0.40, 1.0, 1.0],
	[5340.0, Color(0.105, 0.028, 0.016), 0.0042, Color(1.0, 0.44, 0.28), 0.50, Color(1.0, 0.52, 0.30), 0.40, 1.0, 1.0],
	[5385.0, Color(0.07, 0.09, 0.105), 0.0013, Color(0.72, 0.76, 0.82), 0.48, Color(0.92, 0.95, 1.0), 0.42, 0.8, 1.0],
	[5655.0, Color(0.07, 0.09, 0.105), 0.0013, Color(0.72, 0.76, 0.82), 0.48, Color(0.92, 0.95, 1.0), 0.42, 0.8, 1.0],
	[5700.0, Color(0.20, 0.15, 0.08), 0.0022, Color(1.0, 0.84, 0.60), 0.55, Color(1.0, 0.86, 0.62), 0.45, 0.7, 1.0],
	[6180.0, Color(0.24, 0.185, 0.105), 0.0022, Color(1.0, 0.86, 0.64), 0.62, Color(1.0, 0.88, 0.66), 0.55, 0.4, 1.0],
	[6335.0, Color(0.022, 0.068, 0.076), 0.0034, Color(0.56, 0.84, 0.88), 0.50, Color(0.72, 1.0, 1.0), 0.42, 0.9, 1.0],
	[6905.0, Color(0.022, 0.068, 0.076), 0.0034, Color(0.56, 0.84, 0.88), 0.50, Color(0.72, 1.0, 1.0), 0.42, 0.9, 1.0],
	[7080.0, Color(0.70, 0.68, 0.60), 0.0017, Color(1.0, 0.97, 0.90), 0.78, Color(1.0, 0.96, 0.88), 0.80, 0.0, 1.0],
	[7600.0, Color(0.70, 0.68, 0.60), 0.0017, Color(1.0, 0.97, 0.90), 0.78, Color(1.0, 0.96, 0.88), 0.80, 0.0, 1.0],
	[7780.0, Color(0.10, 0.19, 0.155), 0.0012, Color(0.86, 0.96, 0.80), 0.60, Color(1.0, 0.98, 0.86), 0.62, 0.3, 1.0],
	[8310.0, Color(0.10, 0.19, 0.155), 0.0012, Color(0.86, 0.96, 0.80), 0.60, Color(1.0, 0.98, 0.86), 0.62, 0.3, 1.0],
	[8470.0, Color(0.045, 0.092, 0.105), 0.0021, Color(0.66, 0.84, 0.90), 0.54, Color(0.80, 0.96, 1.0), 0.50, 0.6, 1.0],
	[9070.0, Color(0.045, 0.092, 0.105), 0.0021, Color(0.66, 0.84, 0.90), 0.54, Color(0.80, 0.96, 1.0), 0.50, 0.6, 1.0],
	[9230.0, Color(0.060, 0.052, 0.072), 0.0017, Color(0.90, 0.78, 0.84), 0.52, Color(1.0, 0.86, 0.84), 0.46, 0.7, 1.0],
	[9840.0, Color(0.060, 0.062, 0.078), 0.0017, Color(0.80, 0.82, 0.88), 0.52, Color(0.94, 0.90, 0.92), 0.46, 0.7, 1.0],
	[9990.0, Color(0.52, 0.53, 0.51), 0.0011, Color(1.0, 1.0, 0.98), 0.80, Color(1.0, 0.99, 0.95), 0.82, 0.0, 1.0],
	[10800.0, Color(0.60, 0.60, 0.56), 0.0011, Color(1.0, 1.0, 0.98), 0.80, Color(1.0, 0.99, 0.95), 0.82, 0.0, 1.0]]
const AZUL := {"cenit": Color(0.05, 0.30, 0.80), "medio": Color(0.25, 0.60, 0.96), "horizonte": Color(0.76, 0.91, 0.98), "bruma": Color(1.0, 0.96, 0.86), "col_nubes": Color(1.0, 0.99, 0.96), "sombra_nubes": Color(0.60, 0.74, 0.92)}
const GRIS := {"cenit": Color(0.27, 0.33, 0.38), "medio": Color(0.40, 0.46, 0.51), "horizonte": Color(0.58, 0.63, 0.66), "bruma": Color(0.66, 0.69, 0.70), "col_nubes": Color(0.60, 0.65, 0.69), "sombra_nubes": Color(0.30, 0.35, 0.40)}
const OCASO := {"cenit": Color(0.10, 0.125, 0.17), "medio": Color(0.215, 0.215, 0.255), "horizonte": Color(0.56, 0.335, 0.235), "bruma": Color(0.70, 0.40, 0.24), "col_nubes": Color(0.40, 0.31, 0.30), "sombra_nubes": Color(0.125, 0.135, 0.175)}
static var _mats := {}
static var _tex := {}

const CABEZA := """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_back;
uniform sampler2D piel : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
varying vec3 wp;
varying vec3 luzv;
varying vec3 wnor;
varying float solv;
vec3 tono(vec3 c) {          // revelado: que lo oscuro se lea y lo claro no se queme
	c *= 1.55;
	return clamp((c * (2.51 * c + 0.03)) / (c * (2.43 * c + 0.59) + 0.14), 0.0, 1.0);
}
float raya(float x, float c, float w) {
	float f = fwidth(x) + 0.004;
	return 1.0 - smoothstep(w * 0.5 - f * 0.5, w * 0.5 + f, abs(x - c));
}
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	luzv = COLOR.rgb * COLOR.rgb * ESCALA;
	solv = COLOR.a;
	wnor = NORMAL;
	EXTRA
}
"""
const PIE := """
	ALBEDO = tono(c);
	AO = 0.0;
	ROUGHNESS = 1.0;
}
void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += vec3(mix(1.0 - 0.34 - 0.42 * solv, 1.0, ATTENUATION));
	}
}
"""
## Hormigón: paneles encofrados (0) o liso y curvo (1); manchas grandes y chorretones
const HORMIGON := """
void fragment() {
	vec3 c = luzv;
	float cod = UV2.x;
	float g = texture(ruido, wp.xz * 0.011 + vec2(wp.y * 0.007, wp.y * 0.013)).r;
	float t = texture(piel, UV * 0.2).r * 2.0;
	float ch = texture(ruido, vec2(UV.x * 0.23, UV.y * 0.012)).r;
	c *= mix(1.0, t, 0.92) * (0.78 + 0.44 * g) * (1.0 - 0.34 * smoothstep(0.56, 0.78, ch) * step(abs(NORMAL_V), 0.5));
"""
## Hormigón de los grandes volúmenes de la fábrica: placas de 10 × 5 m con su tono, junta honda y churretes que nacen de cada junta
const BRUTO := """
void fragment() {
	vec3 c = luzv;
	vec2 p = UV / vec2(10.0, 5.0);
	vec2 id = floor(p);
	vec2 f = fract(p);
	vec2 q = (abs(f - 0.5)) * vec2(10.0, 5.0);
	vec2 fw = fwidth(UV) + 0.001;
	vec2 j2 = smoothstep(vec2(4.95, 2.45) - fw, vec2(4.99, 2.49), q) * (0.10 / (0.10 + fw));
	float ju = max(j2.x, j2.y);
	float ton = fract(sin(dot(id, vec2(12.98, 78.23))) * 437.58);
	float g = texture(ruido, wp.xz * 0.0060 + vec2(wp.y * 0.0043, wp.y * 0.0071)).r;
	float g2 = texture(ruido, wp.xz * 0.031 + vec2(wp.y * 0.023, -wp.y * 0.027)).r;
	float t = texture(piel, UV * 0.2).r * 2.0;
	float ho = texture(ruido, vec2(UV.x * 0.043 + id.y * 0.37, UV.y * 0.006 + id.y * 0.21)).r;
	float pared = step(abs(wnor.y), 0.6);
	float ch = smoothstep(0.48, 0.80, ho) * smoothstep(0.0, 0.85, f.y) * pared;
	c *= mix(1.0, t, 0.72) * (0.90 + 0.15 * ton) * (0.66 + 0.68 * g) * (0.86 + 0.28 * g2);
	c *= (1.0 - 0.42 * ch) * (1.0 - 0.62 * ju);
	c += luzv * 0.10 * smoothstep(0.14 + fw.y, 0.05, abs(q.y - 2.36)) * step(f.y, 0.5) * pared;          // canto que pilla luz bajo la junta
	c *= mix(vec3(1.0), vec3(1.06, 0.98, 0.88), ch);
"""
## Suelo mojado que refleja de verdad las luces del sitio (se calcula dónde pega el rayo). U = metros, lateral · UV2 = (6 patio de la fábrica, 7 nave), rumbo
const PULIDO := """
void fragment() {
	float s = UV.x;
	float l = UV.y;
	float al = abs(l);
	float nm = texture(ruido, wp.xz * 0.0091).r;
	float n1 = texture(ruido, wp.xz * 0.043 + 0.3).r;
	float n2 = texture(ruido, wp.xz * 0.21).r;
	float fa = fwidth(al) + 0.002;
	float fs = fwidth(s) + 0.002;
	float t = texture(piel, vec2(s, l) * 0.2).r * 2.0;
	// firme: hormigón oscuro en losas de 10 × 5,5 con las rayas gastadas; fuera, losa clara de 5 × 5
	vec3 b = vec3(0.105, 0.110, 0.118) * mix(1.0, t, 0.55) * (0.72 + 0.56 * nm) * (0.80 + 0.40 * n1);
	float ju = max(smoothstep(4.96 - fs, 4.99, abs(fract(s / 10.0) - 0.5) * 10.0) * 0.08 / (0.08 + fs), 0.0);
	b *= 1.0 - 0.5 * ju;
	float roto = 0.35 + 0.65 * smoothstep(0.30, 0.52, n2 * 0.6 + n1 * 0.4);
	float pint = raya(al, 10.75, 0.30) + (raya(al, 0.0, 0.22) + raya(al, 5.4, 0.18)) * step(fract(s / 10.0), 0.42);
	b = mix(b, vec3(0.80, 0.46, 0.03), clamp(pint, 0.0, 1.0) * roto);
	vec2 q = abs(fract(vec2(s, l) / 5.0) - 0.5) * 5.0;
	float j2 = max(smoothstep(2.46 - fs, 2.49, q.x) * 0.08 / (0.08 + fs), smoothstep(2.46 - fa, 2.49, q.y) * 0.08 / (0.08 + fa));
	vec3 lo = vec3(0.205, 0.198, 0.188) * mix(1.0, t, 0.6) * (0.70 + 0.6 * nm) * (1.0 - 0.5 * j2);
	lo *= 1.0 - 0.45 * smoothstep(0.52, 0.68, n1);
	float fuera = smoothstep(12.0 - fa * 0.5, 12.0 + fa * 0.5, al);
	b = mix(b, lo, fuera);
	float ch = step(0.5, fract((s + al) / 2.5));
	b = mix(b, mix(vec3(0.030), vec3(0.62, 0.36, 0.025), ch) * roto, smoothstep(11.25 - fa, 11.25, al) * (1.0 - fuera));
	vec3 c = luzv * b;
	// reflejo
	vec3 v = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	float moja = smoothstep(0.36, 0.60, n1 * 0.7 + nm * 0.3);
	float ro = mix(0.055, 0.012, moja) * smoothstep(0.75, 0.10, v.y);
	vec3 n = normalize(vec3((n2 - 0.5) * ro * 2.0, 1.0, (texture(ruido, wp.zx * 0.19 + 0.6).r - 0.5) * ro * 2.0));
	vec3 r = reflect(-v, n);
	float sa = sin(UV2.y);
	float ca = cos(UV2.y);
	float rs = r.x * sa + r.z * ca;
	float rl = r.x * ca - r.z * sa;
	float ry = max(r.y, 0.015);
	float fr = 0.045 + 0.955 * pow(1.0 - clamp(v.y, 0.0, 1.0), 5.0);
	vec3 re = vec3(0.0);
	float bl = 0.6 + 5.0 * (1.0 - moja);          // lo seco emborrona
	if (UV2.x > 6.5) {
		float k = 45.0 / ry;
		float lc = l + rl * k;
		float sc = s + rs * k;
		float x = abs(fract(sc / 25.0 + 0.5) - 0.5) * 25.0;
		re += vec3(0.80, 0.95, 1.10) * 1.5 * smoothstep(5.0 + bl, 5.0 - bl, abs(lc)) * smoothstep(1.5 - bl * 0.3, 1.5 + bl * 0.6, x) * step(0.0, sc) * step(sc, 400.0);
		float la = rl > 0.0 ? 1.0 : -1.0;
		float kw = (27.0 * la - l) / (abs(rl) < 0.001 ? 0.001 * la : rl);
		float yw = ry * kw;
		float sw = s + rs * kw;
		float jb = floor(sw / 25.0);
		float par = mod(jb + (la > 0.0 ? 1.0 : 0.0), 2.0);
		vec2 dd = vec2((fract(sw / 25.0) - 0.5) * 25.0, yw - 12.4);
		float en = step(0.0, sw) * step(sw, 400.0) * step(yw, 24.0);
		re += vec3(1.0, 0.46, 0.13) * 2.2 * smoothstep(9.3 + bl, 6.0 - bl, length(dd)) * (1.0 - par) * en;
		re += vec3(0.75, 0.70, 0.55) * 0.30 * smoothstep(10.6 + bl, 9.5 - bl, abs(dd.x)) * smoothstep(18.0 + bl, 17.0 - bl, yw) * par * en;
		float xw = 12.5 - abs(dd.x);
		re += vec3(1.0, 0.55, 0.16) * 3.0 * smoothstep(0.5 + bl * 0.25, 0.1, xw) * smoothstep(21.0, 18.0, yw) * smoothstep(1.5, 4.0, yw) * en / (1.0 + bl * 0.6);
		re += luzv * 0.05;
	} else {
		float k = (255.0 - s) / max(rs, 0.02);
		float lc = abs(l + rl * k);
		float yc = ry * k;
		float d = max((lc - 17.0) / 3.2, (yc - 27.0) / 3.4);
		float an = 0.05 + bl * 0.05;
		float li = smoothstep(0.10 + an, 0.02, abs(fract(d + 0.5) - 0.5)) / (1.0 + bl * 0.3) * smoothstep(0.30, 0.10, r.y);
		float ad = step(0.0, rs);
		re += mix(vec3(1.0, 0.62, 0.26), vec3(1.0, 0.13, 0.05), clamp(d / 5.0, 0.0, 1.0)) * 3.0 * li * step(-0.3, d) * step(d, 5.4) * ad;
		re += mix(vec3(0.30, 0.27, 0.24), vec3(0.62, 0.66, 0.68), smoothstep(12.0, 25.0, yc) * smoothstep(9.0, 3.0, lc)) * smoothstep(0.02, -0.10 - bl * 0.05, d) * ad * smoothstep(0.36, 0.12, r.y);
		re += vec3(0.30, 0.17, 0.11) * smoothstep(14.0, 19.0, d) * exp(-r.y * 3.0);
	}
	c += re * fr * mix(0.35, 1.0, moja) * (1.0 - 0.35 * fuera);
"""
## Ventanas: cada unidad de UV es un cristal. Unos encendidos y otros no, con su techo iluminado, su persiana y sus trastos. UV2 = (brillo, semilla + cuántos encendidos)
const VIDRIO := """
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_back;
float az(vec2 p) { return fract(sin(dot(p, vec2(41.31, 289.17))) * 4375.85); }
void fragment() {
	vec2 id = floor(UV);
	vec2 f = fract(UV);
	float se = floor(UV2.y + 0.001);
	float cu = fract(UV2.y + 0.001);
	vec2 fw = fwidth(UV) + 0.001;
	float sala = az(vec2(floor(id.x / 3.0), id.y) + se * 7.3);          // las luces van por habitaciones de tres cristales
	float en = step(sala, cu);
	float h = az(id + se * 3.1);
	float per = step(0.72, h) * step(1.0 - fract(h * 7.0) * 0.8, f.y);
	vec3 cal = mix(vec3(1.0, 0.50, 0.15), vec3(1.0, 0.80, 0.48), az(vec2(floor(id.x / 3.0), id.y + 9.0)));
	float gr = mix(0.30, 1.15, f.y * f.y) + 1.8 * smoothstep(0.80, 0.84, f.y) * smoothstep(0.92, 0.88, f.y);
	float tra = step(f.y, 0.10 + 0.34 * az(vec2(floor(UV.x * 4.0), id.y + se)));
	gr *= 1.0 - 0.72 * tra;
	gr *= 1.0 - 0.55 * per;
	float le = clamp(max(fw.x, fw.y) * 1.6, 0.0, 1.0);
	gr = mix(gr, 0.72, le);
	vec3 c = COLOR.rgb * cal * UV2.x * gr * mix(0.05, 1.0, en) * (0.7 + 0.6 * h) + vec3(0.012, 0.016, 0.022);
	vec2 m = smoothstep(vec2(0.44) - fw * 0.5, vec2(0.46) + fw * 0.5, abs(f - 0.5));
	c *= 1.0 - 0.93 * max(m.x, m.y);
	c *= 1.55;
	ALBEDO = clamp((c * (2.51 * c + 0.03)) / (c * (2.43 * c + 0.59) + 0.14), 0.0, 1.0);
}
"""
const PIEDRA := """
void fragment() {
	vec3 c = luzv;
	float g = texture(ruido, wp.xz * 0.013 + vec2(wp.y * 0.009)).r;
	float t = texture(piel, UV * 0.2).g * 2.0;
	c *= mix(1.0, t, 0.95) * (0.84 + 0.32 * g);
	float fr = pow(1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 4.0);
	c += luzv * fr * 0.35;
"""
const MARMOL := """
void fragment() {
	vec3 c = luzv;
	float t = texture(piel, UV * 0.2).b;
	float g = texture(ruido, wp.xz * 0.017 + vec2(wp.y * 0.011)).r;
	if (UV2.x > 0.5) {          // verde: las vetas son claras
		c = mix(c * 0.85, c * 3.4 + luzv * 0.4, clamp((0.50 - t) * 3.2, 0.0, 1.0)) * (0.8 + 0.4 * g);
	} else {
		c *= mix(vec3(0.62, 0.66, 0.70), vec3(1.0), clamp(t * 1.9, 0.0, 1.0)) * (0.92 + 0.16 * g);
	}
	float fr = pow(1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 4.0);
	c += luzv * fr * 0.8;
"""
const METAL := """
void fragment() {
	vec3 c = luzv;
	vec2 q = abs(fract(UV * vec2(0.4, 0.5)) - 0.5);
	float ju = smoothstep(0.5, 0.485, max(q.x, q.y));
	float g = texture(ruido, UV * 0.09 + wp.xz * 0.02).r;
	float ox = smoothstep(0.52, 0.72, texture(ruido, UV * 0.31 + vec2(0.3, 0.7)).r);
	c *= (0.55 + 0.45 * ju) * (0.7 + 0.6 * g);
	c = mix(c, c * vec3(1.35, 0.72, 0.42), ox * 0.7);
	vec3 n = normalize(NORMAL);
	c += luzv * pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 3.0) * 0.9;
	if (UV2.x > 1.5) {
		c *= mix(0.12, 1.0, step(0.5, fract((UV.x + UV.y) * 0.45)));
	}
"""
## La calzada: U = metros, V = lateral; UV2.x = estilo (0 playa, 1 bosque, 2 presa, 3 fábrica, 4 losas de piedra, 5 mármol)
const FIRME := """
void fragment() {
	float s = UV.x;
	float l = UV.y;
	float al = abs(l);
	float es = UV2.x;
	float nm = texture(ruido, wp.xz * 0.0091).r;
	float n2 = texture(ruido, wp.xz * 0.19).r;
	vec3 b;
	float fa = fwidth(al) + 0.002;
	if (es < 3.5) {
		vec3 tas = texture(asfalto, wp.xz / 5.0).rgb;
		b = vec3(0.150, 0.154, 0.170) * clamp(dot(tas, vec3(0.333)) / 0.42, 0.65, 1.45) * (0.78 + 0.44 * nm);
		if (es > 2.5) { b *= vec3(0.92, 0.88, 0.84); }
		b *= 1.0 - 0.16 * smoothstep(0.9, 0.0, abs(abs(abs(al - 5.5) - 2.75) - 0.85));
		vec3 cr = es > 1.5 ? vec3(0.80, 0.50, 0.03) : vec3(0.74, 0.74, 0.70);
		float pint = raya(al, 10.55, 0.22) + (raya(al, 0.0, 0.2) + raya(al, 5.5, 0.17)) * step(fract(s / 10.0), 0.45);
		b = mix(b, cr, clamp(pint, 0.0, 1.0) * (0.55 + 0.45 * smoothstep(0.2, 0.5, n2)));
		vec3 ka = es < 0.5 ? vec3(0.78, 0.035, 0.03) : (es < 1.5 ? vec3(0.03, 0.26, 0.09) : vec3(0.02, 0.02, 0.022));
		vec3 kb = es < 1.5 ? vec3(0.84, 0.83, 0.78) : vec3(0.85, 0.53, 0.03);
		float x = es > 2.5 ? (s + al * 1.2) / 3.3333 : s / 5.0;
		float fk = fwidth(x) * 0.7;
		vec3 pk = mix(ka, kb, smoothstep(0.5 - fk, 0.5 + fk, abs(fract(x) - 0.5) * 2.0));
		b = mix(b, pk * (0.75 + 0.35 * n2), smoothstep(10.9 - fa, 10.9 + fa * 0.5, al));
	} else {
		// losas grandes con junta, línea de bronce a los lados y una cenefa en el centro
		float t = texture(piel, vec2(s, l) * 0.1).b;
		float t2 = texture(piel, vec2(s, l) * 0.2).r * 2.0;
		vec2 q = abs(fract(vec2(s, l + 1.6667) / vec2(5.0, 3.3333)) - 0.5) * vec2(5.0, 3.3333);
		float ju = max(smoothstep(2.5 - 0.03 - fwidth(s), 2.5, q.x), smoothstep(1.6667 - 0.03 - fa, 1.6667, q.y));
		float di = mod(floor(s / 5.0) + floor((l + 1.6667) / 3.3333), 2.0);
		vec3 cl = es < 4.5 ? vec3(0.42, 0.37, 0.30) : vec3(0.74, 0.72, 0.68);
		vec3 os = es < 4.5 ? vec3(0.34, 0.30, 0.245) : vec3(0.66, 0.65, 0.625);
		b = mix(cl, os, di) * mix(vec3(0.62, 0.65, 0.68), vec3(1.0), clamp(t * 1.9, 0.0, 1.0)) * mix(1.0, t2, 0.25);
		b *= 1.0 - 0.55 * ju * (1.0 - smoothstep(0.15, 0.6, fa));
		float oro = raya(al, 10.4, 0.28) + raya(al, 11.2, 0.10);
		float di2 = abs(fract(s / 10.0) - 0.5) * 10.0;
		float rom = smoothstep(0.06 + fa, 0.0, abs(al + di2 * 0.28 - 0.62) - 0.05);
		b = mix(b, vec3(0.50, 0.30, 0.085), clamp(oro + rom, 0.0, 1.0));
		vec3 osc = es < 4.5 ? vec3(0.055, 0.058, 0.066) : vec3(0.045, 0.11, 0.085);
		b = mix(b, osc * (0.7 + 0.6 * t), smoothstep(11.5 - fa, 11.5, al));
	}
	vec3 c = luzv * b;
	// el suelo pulido refleja algo de la luz que tiene encima
	float fr = pow(1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 5.0);
	c += luzv * fr * (es > 3.5 ? 0.42 : 0.10) * (0.6 + 0.8 * n2);
"""
## Agua de piscina: el fondo se ve a través (azulejo con paralaje), cáusticas que se mueven y reflejo rasante. UV2.x: 0 somera, 1 honda, 2 mármol, 3 espejo
const AGUA := """
void fragment() {
	float cod = UV2.x;
	vec3 v = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	float t = TIME;
	vec2 o = vec2(texture(ruido, wp.xz * 0.055 + vec2(t * 0.016, t * 0.009)).r, texture(ruido, wp.xz * 0.055 - vec2(t * 0.011, t * 0.017) + 0.37).r) - 0.5;
	vec2 o2 = vec2(texture(ruido, wp.xz * 0.21 + vec2(t * 0.05, -t * 0.03)).r, texture(ruido, wp.xz * 0.19 - vec2(t * 0.04, t * 0.05)).r) - 0.5;
	vec2 on = o * 0.8 + o2 * 0.45;
	float hondo = cod < 0.5 ? 1.3 : (cod < 1.5 ? 3.6 : (cod < 2.5 ? 1.8 : 4.5));
	vec2 q = wp.xz - v.xz / max(v.y, 0.18) * hondo * 0.62 + on * 0.9;
	float dc = length(VERTEX);
	vec2 az = abs(fract(q / 0.8) - 0.5);
	float ju = smoothstep(0.5, 0.44, max(az.x, az.y));
	ju = mix(ju, 0.9, smoothstep(10.0, 45.0, dc));
	float ca = 1.0 - abs(texture(ruido, q * 0.13 + vec2(t * 0.022, t * 0.013)).r + texture(ruido, q * 0.16 - vec2(t * 0.017, t * 0.021)).r - 1.0) * 5.0;
	ca = pow(clamp(ca, 0.0, 1.0), 2.0);
	vec3 fondo = cod < 0.5 ? vec3(0.16, 0.52, 0.50) : (cod < 1.5 ? vec3(0.022, 0.150, 0.165) : (cod < 2.5 ? vec3(0.20, 0.66, 0.62) : vec3(0.018, 0.085, 0.110)));
	vec3 c = luzv * fondo * (0.62 + 0.38 * ju) * (0.75 + 1.25 * ca);
	c += min(luzv, vec3(0.35)) * fondo * 0.25;
	vec3 n = normalize(vec3(on.x * 0.55, 1.0, on.y * 0.55));
	float fr = 0.03 + 0.97 * pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 5.0);
	vec3 r = reflect(-v, n);
	float raja = smoothstep(0.62, 0.9, texture(ruido, wp.xz * 0.006 + r.xz * 0.35).r);
	vec3 refl = mix(luzv * 0.32, luzv * 0.75 + vec3(0.02, 0.05, 0.055), raja);
	c = mix(c, refl, clamp(fr, 0.0, 0.85));
	c += vec3(0.9, 1.0, 1.0) * smoothstep(0.965, 0.995, n.y * 0.02 + texture(ruido, wp.xz * 0.33 + on + t * 0.01).r * 1.25) * min(luzv.g, 0.8) * 0.5;
"""
## Terreno: arena, hierba, mantillo del bosque y roca en tres planos. UV2 = (roca, verde; +2 = pavimento)
const TIERRA := """
void fragment() {
	vec3 c = luzv;
	float roca = clamp(UV2.x, 0.0, 1.0);
	float mundo = step(3.5, UV2.y);          // lo de lejos: el alfa es la bruma del valle, no el sol
	float uy = UV2.y - 4.0 * mundo;
	float pav = step(1.5, uy);
	float verde = clamp(uy - 2.0 * pav, 0.0, 1.0);
	float dc = length(VERTEX);
	float n = texture(ruido, wp.xz * 0.0137).r;
	float n2 = texture(ruido, wp.xz * 0.087 + vec2(0.37, 0.11)).r;
	float ar = (1.0 - roca) * (1.0 - verde) * (1.0 - pav);
	c *= mix(1.0, clamp(dot(texture(arena, wp.xz / 7.0).rgb, vec3(0.333)) / 0.42, 0.72, 1.28), ar * 0.6);
	float mata = mix(texture(ruido, wp.xz * 0.43 + vec2(0.4, 0.8)).r, n2, smoothstep(15.0, 110.0, dc) * 0.75);
	mata = mix(mata, texture(ruido, vec2(wp.x * 0.8 + wp.z * 0.6, wp.z * 0.8 - wp.x * 0.6 + wp.y) * 0.0083).r * 0.6 + texture(ruido, vec2(wp.x * 0.3 - wp.z * 0.95, wp.x * 0.95 + wp.z * 0.3) * 0.0031).r * 0.4, smoothstep(140.0, 420.0, dc));
	c *= mix(1.0, 0.45 + 1.1 * mata, (1.0 - roca) * (1.0 - pav) * (1.0 - ar));
	c = mix(c, c * vec3(1.18, 1.06, 0.70), verde * smoothstep(0.52, 0.74, n) * 0.6);
	if (roca > 0.01) {
		vec3 w = pow(abs(wnor), vec3(4.0));
		w /= (w.x + w.y + w.z);
		float tp = dot(texture(pared, vec2(wp.z, -wp.y) / 15.0).rgb * w.x + texture(pared, vec2(wp.x, -wp.y) / 15.0).rgb * w.z + texture(pared, wp.xz / 15.0).rgb * w.y, vec3(0.333));
		float tl = dot(texture(pared, vec2(wp.x + wp.z, -wp.y) / 95.0).rgb, vec3(0.333));
		float capa = texture(ruido, vec2(wp.y * 0.05 + n * 0.3, 0.3)).r;
		c = mix(c, c * clamp(tp / 0.40, 0.5, 1.7) * clamp(tl / 0.40, 0.6, 1.5) * (0.80 + 0.45 * capa), roca);
	}
	if (pav > 0.5) {
		vec2 q = abs(fract(UV * 0.4) - 0.5);
		float lj = clamp(fwidth(UV.y) * 0.8, 0.0, 1.0);
		c *= mix(mix(0.72, 1.0, smoothstep(0.5, 0.465, max(q.x, q.y))) * (0.86 + 0.28 * n2), 0.95, lj);
	}
	c = mix(c, luzv, mundo * solv);
"""
## Corteza (UV2.x 0), madera por dentro (1) o tablas (2)
const CORTEZA := """
void fragment() {
	vec3 c = luzv;
	float g = texture(ruido, wp.xz * 0.031 + vec2(wp.y * 0.017, wp.y * 0.009)).r;
	if (UV2.x < 0.5) {
		float t = texture(piel, vec2(UV.x * 0.17, UV.y * 0.075)).a;
		float t2 = texture(piel, vec2(UV.x * 0.06 + 0.3, UV.y * 0.021)).a;
		c *= (0.30 + 1.45 * t) * (0.62 + 0.80 * t2) * (0.82 + 0.36 * g);
	} else if (UV2.x < 1.5) {
		float t = texture(piel, vec2(UV.x * 0.05, UV.y * 0.55)).g;
		c *= (0.45 + 1.15 * t) * (0.7 + 0.6 * g);
	} else {
		float x = UV.x / 0.42;
		c *= (0.35 + 0.65 * smoothstep(0.5, 0.40, abs(fract(x) - 0.5))) * (0.75 + 0.5 * fract(sin(floor(x) * 12.98) * 437.5));
	}
	float fr = pow(1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 3.0);
	c += luzv * fr * 0.35;
"""
## Lo mismo para el móvil, con la mitad de lecturas: a la velocidad que se pasa no se distingue
const CORTEZA_L := """
void fragment() {
	vec3 c = luzv;
	if (UV2.x < 0.5) {
		float t = texture(piel, vec2(UV.x * 0.17, UV.y * 0.075)).a;
		float t2 = texture(piel, vec2(UV.x * 0.06 + 0.3, UV.y * 0.021)).a;
		c *= (0.30 + 1.45 * t) * (0.62 + 0.80 * t2);
	} else if (UV2.x < 1.5) {
		c *= 0.62 + 0.92 * texture(piel, vec2(UV.x * 0.05, UV.y * 0.55)).g;
	} else {
		float x = UV.x / 0.42;
		c *= (0.35 + 0.65 * smoothstep(0.5, 0.40, abs(fract(x) - 0.5))) * (0.75 + 0.5 * fract(sin(floor(x) * 12.98) * 437.5));
	}
	float f1 = 1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	c += luzv * f1 * f1 * f1 * 0.35;
"""
const COPA_L := """
void fragment() {
	float a = texture(ruido, vec2(wp.x + wp.y * 0.63, wp.z - wp.y * 0.71) * 0.028).r;
	float b = texture(ruido, vec2(wp.y - wp.z * 0.45, wp.x * 0.8 + wp.z * 0.6) * 0.067 + 0.31).r;
	float h = 0.14 + (a + b) * 0.36;
	CORTE
	vec3 c = luzv * (0.22 + 1.75 * smoothstep(0.38, 0.60, h));
	c += c * vec3(1.0, 1.0, 0.15) * smoothstep(0.52, 0.66, b) * 0.9;
"""
## El monte de lejos: relieve ya sombreado, dos manchas de vegetación y la bruma en el alfa
const LEJANA := """
void fragment() {
	float roca = clamp(UV2.x, 0.0, 1.0);
	float mata = texture(ruido, vec2(wp.x * 0.8 + wp.z * 0.6, wp.z * 0.8 - wp.x * 0.6 + wp.y) * 0.0083).r * 0.6 + texture(ruido, vec2(wp.x * 0.3 - wp.z * 0.95, wp.x * 0.95 + wp.z * 0.3) * 0.0031).r * 0.4;
	vec3 c = luzv * mix(0.45 + 1.1 * mata, 1.0, roca);
	if (roca > 0.05) {
		float tl = dot(texture(pared, vec2(wp.x + wp.z, -wp.y) / 95.0).rgb, vec3(0.333));
		c = mix(c, c * clamp(tl / 0.40, 0.6, 1.5) * (0.80 + 0.45 * texture(ruido, vec2(wp.y * 0.05, 0.3)).r), roca);
	}
	c = mix(c, luzv, solv);
"""
## Copas: bola de hojas con el borde mordido y manchas de luz
const COPA := """
void fragment() {
	vec3 c = luzv;
	vec2 q = vec2(wp.x + wp.y * 0.63, wp.z - wp.y * 0.71);
	vec2 q2 = vec2(wp.y - wp.z * 0.45, wp.x * 0.8 + wp.z * 0.6);
	float a = texture(ruido, q * 0.026).r * 0.5 + texture(ruido, q2 * 0.031 + 0.17).r * 0.5;
	float b = texture(ruido, q2 * 0.067 + 0.31).r * 0.5 + texture(ruido, q * 0.083 + 0.6).r * 0.5;
	float h = a * 0.5 + b * 0.5;
	float n = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	if (h < 0.62 - n * 1.3) { discard; }
	c *= 0.22 + 1.75 * smoothstep(0.38, 0.60, h);
	c += c * vec3(1.0, 1.0, 0.15) * smoothstep(0.52, 0.62, b) * 0.9;
"""
## Helechos y matas: la luz va en el color de cada uno; se mecen un poco
const MATA := """
void fragment() {
	vec3 c = luzv * vec3(0.95, 1.0, 0.80);
	float fr = pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), 2.0);
	c *= 0.85 + 0.5 * fr;
"""
const LISO := """
void fragment() {
	vec3 c = luzv * (0.90 + 0.2 * texture(ruido, wp.xz * 0.05 + vec2(wp.y * 0.05)).r);
"""
## El embalse: agua grande y quieta que refleja el cielo nublado
const EMBALSE := """
void fragment() {
	vec3 v = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	vec2 t = vec2(TIME * 0.013, TIME * 0.008);
	float n1 = texture(ruido, wp.xz * 0.021 + t).r;
	float n2 = texture(ruido, wp.xz * 0.063 - t * 1.6).r;
	float n3 = texture(ruido, wp.xz * 0.0033).r;
	vec3 n = normalize(vec3((n1 - 0.5) * 0.35, 1.0, (n2 - 0.5) * 0.35));
	float fr = 0.04 + 0.96 * pow(1.0 - clamp(dot(v, n), 0.0, 1.0), 4.0);
	vec3 c = mix(luzv * mix(vec3(0.020, 0.105, 0.105), vec3(0.030, 0.150, 0.135), n3), cielo * (0.86 + 0.3 * n1), clamp(fr, 0.0, 0.9));
	c += cielo * smoothstep(0.62, 0.76, n1 * 0.5 + n2 * 0.5) * 0.25;
"""
const CAE := """
void fragment() {
	vec2 q = vec2(UV.x * 0.13, UV.y * 0.035 - TIME * 0.42);
	float a = texture(ruido, q).r * 0.6 + texture(ruido, q * vec2(2.7, 1.7)).r * 0.4;
	if (UV2.x > 0.5) {          // aliviadero: espuma blanca con los bordes rotos
		vec2 w = vec2(UV.x * 0.055, UV.y * 0.013 - TIME * 0.20);
		a = texture(ruido, w).r * 0.5 + texture(ruido, w * vec2(3.1, 2.3) + 0.4).r * 0.5;
		if (a * 0.8 + UV2.y * 1.6 < 0.62) { discard; }
	}
	vec3 c = UV2.x > 0.5 ? luzv * mix(vec3(0.42, 0.62, 0.66), vec3(1.12), smoothstep(0.36, 0.60, a)) : (luzv + 0.05) * mix(vec3(0.16, 0.44, 0.48), vec3(0.95, 1.05, 1.05), smoothstep(0.36, 0.64, a + 0.02 * abs(UV.x)));
"""
const LUZ := """
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_back;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float k = UV2.x;
	vec3 c = COLOR.rgb * k;
	c *= 0.86 + 0.28 * texture(ruido, wp.xz * 0.02 + wp.yy * 0.03).r;
	c = c * 1.1;
	ALBEDO = clamp(mix(c / (1.0 + c * 0.55), vec3(1.0), smoothstep(5.0, 22.0, k) * 0.75), 0.0, 1.0);
}
"""
const HAZ := """
shader_type spatial;
render_mode unshaded, shadows_disabled, blend_add, depth_draw_never, cull_disabled, fog_disabled;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = abs(dot(normalize(NORMAL), VIEW));
	float dc = length(VERTEX);
	float a = pow(1.0 - UV.y, 1.3) * smoothstep(0.0, 0.55, n) * smoothstep(2.0, 16.0, dc);
	a *= 0.72 + 0.56 * texture(ruido, vec2(UV.x * 0.7 + TIME * 0.006, UV.y * 0.12 + wp.x * 0.004)).r;
	ALBEDO = COLOR.rgb * UV2.x * a;
}
"""


## Nube de agua pulverizada al pie de la presa
const NUBE := """
shader_type spatial;
render_mode unshaded, shadows_disabled, blend_mix, depth_draw_never, cull_disabled;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = 1.0 - smoothstep(0.15, 1.0, length(q));
	float a = texture(ruido, UV * vec2(0.5, 0.35) + vec2(TIME * 0.008, TIME * 0.03)).r;
	ALBEDO = COLOR.rgb * UV2.x * (0.9 + 0.5 * a);
	ALPHA = r * smoothstep(0.25, 0.75, a + r * 0.3) * 0.85;
}
"""


static func _t(nom: String) -> Texture2D:
	if not _tex.has(nom):
		_tex[nom] = Datos.tex("res://texturas/" + nom)
	return _tex[nom]


static func _nuevo(cod: String) -> ShaderMaterial:
	var s := Shader.new()
	s.code = cod
	var m := ShaderMaterial.new()
	m.shader = Datos.cache_shader(s)
	m.set_shader_parameter("ruido", _t("i_ruido.png"))
	return m


## La pasada del sol se suma ya con el color de pantalla y aclara lo que está entre la niebla: aquí se hace esa misma cuenta de una vez
const PIE_L := """
	c = tono(c);
	ALBEDO = min(sqrt(c * (c + 2.0 * bruma.rgb * sqrt(exp(min(length(VERTEX) * bruma.a, 5.0)) - 1.0))), vec3(1.0));
}
"""
static var _bruma := Vector4(-1, 0, 0, 0)


static func bruma(c: Color, densidad: float, con_sombra: bool) -> void:
	var l := c.srgb_to_linear()
	var v := Vector4(sqrt(l.r), sqrt(l.g), sqrt(l.b), densidad) if con_sombra else Vector4.ZERO
	if v.distance_squared_to(_bruma) < 1e-9:
		return
	_bruma = v
	for k: String in _mats:
		if not k in PISABLE and _mats[k] is ShaderMaterial:
			(_mats[k] as ShaderMaterial).set_shader_parameter("bruma", v)
	load("res://scripts/Costa.gd").bruma_piezas(v)


## Lo que pisa el coche recibe su sombra; el resto lleva la luz cocida y no tiene por qué pintarse otra vez para el sol
const PISABLE := ["firme", "tierra", "pulido", "hormigon", "travertino", "marmol", "agua"]
## Quién se pinta antes: lo que suele tapar, primero, y así lo de detrás no cuesta (0 = coches)
const TURNO := {"mata": 2, "corteza": 1, "copa": 4, "corteza_l": 3, "copa_l": 5, "firme": 1, "liso": 2, "metal": 2, "bruto": 3, "hormigon": 3, "tierra": 6, "lejana": 9, "cae": 8, "embalse": 10}
static var ligero := false
const CORTE_L := 190.0


static func material(nom: String) -> Material:
	if _mats.has(nom):
		return _mats[nom]
	var m := _hace(nom)
	if TURNO.has(nom):
		m.render_priority = TURNO[nom]
	_mats[nom] = m
	return m


static func _hace(nom: String) -> Material:
	var m: Material
	if Datos.compatible:
		m = _sencillo(nom)
	elif nom == "luz" or nom == "meta":
		m = _nuevo(LUZ)
	elif nom == "haz":
		m = _nuevo(HAZ)
	elif nom == "vidrio":
		m = _nuevo(VIDRIO)
	elif nom == "nube":
		m = _nuevo(NUBE)
	else:
		var cuerpo: String = {"hormigon": HORMIGON, "bruto": BRUTO, "pulido": PULIDO, "gira": METAL, "travertino": PIEDRA, "marmol": MARMOL, "metal": METAL, "firme": FIRME, "agua": AGUA, "cae": CAE, "tierra": TIERRA, "corteza": CORTEZA, "copa": COPA, "corteza_l": CORTEZA_L, "copa_l": COPA_L.replace("CORTE", ""), "lejana": LEJANA, "liso": LISO, "mata": MATA, "embalse": EMBALSE}.get(nom, HORMIGON)
		var cab := CABEZA.replace("ESCALA", "4.0" if nom in ["firme", "pulido", "agua", "cae", "embalse"] else "2.0").replace("EXTRA", "nv = abs(NORMAL.y);" if nom == "hormigon" else ("VERTEX.xz += sin(TIME * 1.3 + wp.xz * 0.4) * 0.05 * max(0.0, VERTEX.y);" if nom == "mata" else ""))
		if nom == "hormigon":
			cab = cab.replace("varying float solv;", "varying float solv;\nvarying float nv;")
			cuerpo = cuerpo.replace("abs(NORMAL_V)", "nv")
		if nom == "gira":          # hélices y volantes: dan vueltas sobre su eje X, cada uno a su aire
			cab = cab.replace("cull_back", "cull_disabled").replace("void vertex() {", "void vertex() {\n\tfloat az = INSTANCE_CUSTOM.a;\n\tfloat an = TIME * (0.55 + 0.7 * fract(az * 7.0)) * (az > 0.5 ? 1.0 : -1.0) * UV2.y + az * 6.28;\n\tmat2 gi = mat2(vec2(cos(an), sin(an)), vec2(-sin(an), cos(an)));\n\tVERTEX.yz = gi * VERTEX.yz;\n\tNORMAL.yz = gi * NORMAL.yz;")
		if nom == "firme":
			cab = cab.replace("varying vec3 wp;", "uniform sampler2D asfalto : source_color, repeat_enable, filter_linear_mipmap;\nvarying vec3 wp;")
		if ligero and nom == "corteza":
			cuerpo = CORTEZA_L
		if ligero and nom == "copa":
			cuerpo = COPA_L.replace("CORTE", "if (h < 0.62 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0) * 1.3) { discard; }")
		if ligero:
			cab = cab.replace("filter_linear_mipmap_anisotropic", "filter_linear_mipmap")
		if nom == "tierra" or nom == "lejana":
			cab = cab.replace("varying vec3 wp;", "uniform sampler2D arena : source_color, repeat_enable, filter_linear_mipmap;\nuniform sampler2D pared : source_color, repeat_enable, filter_linear_mipmap;\nvarying vec3 wp;")
		if nom == "embalse":
			cab = cab.replace("varying vec3 wp;", "uniform vec3 cielo = vec3(0.150, 0.190, 0.215);\nvarying vec3 wp;")
		if nom in ["cae", "copa", "mata"]:
			cab = cab.replace("cull_back", "cull_disabled")
		var pie := PIE
		if not nom in PISABLE:
			cab = cab.replace("diffuse_lambert, specular_disabled", "unshaded, shadows_disabled")
			pie = PIE_L
			cab = cab.replace("varying vec3 wp;", "uniform vec4 bruma = vec4(0.0);\nvarying vec3 wp;")
		m = _nuevo(cab + cuerpo + pie)
		(m as ShaderMaterial).set_shader_parameter("piel", _t("a_piel.png"))
		if nom == "firme":
			(m as ShaderMaterial).set_shader_parameter("asfalto", _t("asfalto.png"))
		if nom == "tierra" or nom == "lejana":
			(m as ShaderMaterial).set_shader_parameter("arena", _t("arena.png"))
			(m as ShaderMaterial).set_shader_parameter("pared", _t("pared.png"))
	return m


## Gráficos compatibles: el color del vértice y nada más
static func _sencillo(nom: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	match nom:
		"agua":
			m.albedo_color = Color(0.25, 0.62, 0.66)
		"firme":
			m.albedo_color = Color(0.42, 0.42, 0.45)
		"copa":          # sin las manchas de luz de las hojas se quedaban negras
			m.albedo_color = Color(3.4, 3.5, 2.6)
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"corteza", "mata":
			m.albedo_color = Color(2.0, 2.0, 1.8)
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"tierra", "lejana":
			m.albedo_color = Color(1.5, 1.5, 1.4)
		"pulido":
			m.albedo_color = Color(0.30, 0.30, 0.32)
		"haz", "nube":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color = Color(1, 1, 1, 0.0)
	return m


static func montar(raiz: Node3D, baja := false) -> void:
	if ligero != baja:          # han cambiado los gráficos: los materiales se hacen de nuevo
		_mats.clear()
	ligero = baja
	_bruma.x = -1.0
	for nom in ["dentro", "fuera"]:
		await Datos.respira("abismo")
		var ruta := "res://modelos/abismo_%s.res" % nom
		if not ResourceLoader.exists(ruta):
			continue
		for q: Array in (load(ruta) as Resource).get_meta("mallas"):
			await Datos.respira("abismo")
			if q[0] in ["haz", "nube"] and (baja or Datos.compatible):
				continue
			var m: ArrayMesh = q[2]
			for i in m.get_surface_count():
				var sn := m.surface_get_name(i)
				m.surface_set_material(i, material("lejana" if q[0] == "lejos" and sn == "tierra" else sn))
			var mi := MeshInstance3D.new()
			mi.mesh = m
			mi.position = q[3]
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = float(q[4]) * (0.7 if baja and float(q[4]) < 2000.0 else 1.0)
			raiz.add_child(mi)
			if baja and q[0] == "bos" and not Datos.compatible:          # de lejos, el mismo bosque con copas macizas: la gráfica se salta lo tapado
				var lj := mi.duplicate() as MeshInstance3D
				for i in m.get_surface_count():
					lj.set_surface_override_material(i, material(m.surface_get_name(i) + "_l"))
				mi.visibility_range_end = CORTE_L
				lj.visibility_range_begin = CORTE_L
				raiz.add_child(lj)
	var K = load("res://scripts/Costa.gd")
	var me := float(K._res.get_meta("META"))
	_rotulo(raiz, K, me - 2.45, 0.0, 18.25, "META", 620, Color(0.02, 0.07, 0.055))
	_rotulo(raiz, K, 335.0, 0.0, 10.0, "RUTA AL ABISMO", 330, Color(1.0, 0.97, 0.88))
	_rotulo(raiz, K, 3610.0 - 17.15, 0.0, 23.6, "PRESA NEGRA", 300, Color(0.86, 0.88, 0.86))
	_rotulo(raiz, K, 4308.2, 0.0, 51.9, "FÁBRICA Nº 9", 780, Color(1.0, 0.36, 0.18))


static func _rotulo(raiz: Node3D, K, s: float, l: float, y: float, texto: String, tam: int, color: Color) -> void:
	var i := clampi(int(s / 5.0), 0, K.N - 2)
	var t: Vector2 = K.TG[i]
	var p: Vector2 = K.PT[i] + t * (s - i * 5.0) + Vector2(t.y, -t.x) * l
	var r := Label3D.new()
	r.text = texto
	r.font_size = 128
	r.pixel_size = tam / 128.0 * 0.008
	r.outline_size = 22 if tam > 700 else 0          # el rótulo grande, en gordo
	r.outline_modulate = color
	r.modulate = color
	r.shaded = false
	r.double_sided = false
	r.position = Vector3(p.x, K.YR[i] + y, p.y)
	r.rotation.y = atan2(-t.x, -t.y)
	r.visibility_range_end = 900.0
	raiz.add_child(r)


# ------------------------------------------------------------------ ambiente: cada cámara lleva el suyo

static func luz(s: float) -> Array:
	var i := 0
	while i < LUCES.size() - 2 and float(LUCES[i + 1][0]) <= s:
		i += 1
	var a: Array = LUCES[i]
	var b: Array = LUCES[i + 1]
	var f := clampf((s - float(a[0])) / (float(b[0]) - float(a[0])), 0.0, 1.0)
	var r: Array = [s]
	for k in range(1, a.size()):
		r.append((a[k] as Color).lerp(b[k], f) if a[k] is Color else lerpf(float(a[k]), float(b[k]), f))
	return r


static func entorno() -> Environment:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR if Datos.compatible else Environment.BG_SKY
	e.background_color = Color(0.45, 0.66, 0.86)
	if not Datos.compatible:
		var sky := Sky.new()
		var m: ShaderMaterial = load("res://scripts/Costa.gd").cielo().duplicate()
		sky.sky_material = m
		sky.radiance_size = Sky.RADIANCE_SIZE_32
		sky.process_mode = Sky.PROCESS_MODE_QUALITY
		e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	e.fog_enabled = not Datos.compatible
	e.fog_sky_affect = 0.0
	e.fog_sun_scatter = 0.0
	return e


## Que la cámara no se salga por el techo ni por la pared: manda lo más bajo que haya entre ella y el coche
static func corrige_camara(p: Vector3, fila: int) -> Vector3:
	var K = load("res://scripts/Costa.gd")
	if not K.donde(p.x, p.z):
		return p
	var i: int = K.u_i
	var te := 999.0
	for k in range(mini(i, fila), mini(maxi(i, fila), mini(i, fila) + 8) + 1):
		te = minf(te, K.techo[k])
	if te > 900.0:
		return p
	p.y = minf(p.y, K.YR[i] + te - 0.2)
	var l: float = K.u_l
	var li: float = clampf(l, K.der[i] - 0.4, K.izq[i] + 0.4)
	if li != l:
		p.x += K.TG[i].y * (li - l)
		p.z -= K.TG[i].x * (li - l)
	return p


## La vista se acostumbra a cada sala en un momento
static func tinte(e: Environment, s: float, dt: float, v: Dictionary) -> void:
	if e == null:
		return
	var a: float = v.get("ab_s", -1.0)
	if a < 0.0 or absf(a - s) > 220.0:
		a = s
	a = lerpf(a, s, 1.0 - exp(-5.0 * dt))
	v["ab_s"] = a
	var l := luz(a)
	e.fog_light_color = l[1]
	e.fog_density = l[2]
	e.ambient_light_color = l[3]
	e.ambient_light_energy = l[4]
	e.fog_sky_affect = clampf(smoothstep(950.0, 1250.0, a) - 0.78 * smoothstep(2850.0, 3150.0, a), 0.0, 1.0) * 0.86
	if Datos.compatible:
		e.background_color = Color(0.45, 0.66, 0.86).lerp(l[1], clampf(float(l[8]) * 2.0, 0.0, 1.0))
		return
	var bajo := a > 5055.0 or a > 4362.0 and a < 4728.0          # bajo tierra no hay cielo que pintar
	if bajo != (e.background_mode == Environment.BG_COLOR):
		e.background_mode = Environment.BG_COLOR if bajo else Environment.BG_SKY
	if bajo:
		e.background_color = l[1]
		return
	var k: float = l[8]
	if absf(k - float(v.get("ab_k", -1.0))) < 0.015:
		return
	v["ab_k"] = k
	var m: ShaderMaterial = e.sky.sky_material
	for c: String in AZUL:
		m.set_shader_parameter(c, (AZUL[c] as Color).lerp(GRIS[c], k) if k <= 1.0 else (GRIS[c] as Color).lerp(OCASO[c], k - 1.0))
	m.set_shader_parameter("brasa", clampf(k - 1.0, 0.0, 1.0))
	m.set_shader_parameter("disco", 1.0 - 0.82 * clampf(k - 1.0, 0.0, 1.0))
	m.set_shader_parameter("suelo", l[1])
	m.set_shader_parameter("nubes", 1.0)


## El sol es uno para todos: la media de por dónde van los jugadores de este aparato. Bajo techo, la luz cae a plomo
static func luz_coches(carrera, dt: float) -> void:
	var K = load("res://scripts/Costa.gd")
	var s := 0.0
	var n := 0
	for c in carrera.jugadores_coches:
		if not c.remoto:
			s += K.fila(carrera.terreno.ruta, c.avance) * 5.0
			n += 1
	if n == 0:
		return
	var l := luz(s / n)
	var cl: Clima = carrera.clima
	cl._energia_sol = lerpf(cl._energia_sol, l[6], 1.0 - exp(-4.0 * dt))
	cl.sol.light_color = cl.sol.light_color.lerp(l[5], 1.0 - exp(-4.0 * dt))
	var dentro := smoothstep(4320.0, 4400.0, s / n)
	cl.sol.rotation = Vector3(lerpf(-0.72, -1.38, dentro), 0.9, 0.0)
	K.sol_piezas(cl.sol)
	bruma(l[1], l[2], cl.sol.shadow_enabled and not Datos.compatible)
	var mar: ShaderMaterial = K._mats.get("mar") as ShaderMaterial
	if mar != null:          # el mar del fondo del valle se ve gris, no de postal
		var g: float = l[8]
		mar.set_shader_parameter("luz", Vector3(1, 1, 1).lerp(Vector3(0.42, 0.46, 0.48), g))
		mar.set_shader_parameter("cielo", Vector3(0.24, 0.52, 0.86).lerp(Vector3(0.34, 0.40, 0.44), g))
	var nk: float = l[7]
	if absf(nk - carrera._noche_puesta) > 0.04:
		carrera._noche_puesta = nk
		ModeloCoche.ambiente(nk, carrera._polvo_coches)


## Vector4(altura, blandura, agarre, rugosidad) según la zona
static func muestra(h: float, l: float, zona: int, agua: bool) -> Vector4:
	var a := absf(l)
	if agua:
		return Vector4(h, 0.30, 0.86, 0.10)
	if a < 12.4:
		return Vector4(h, 0.0, 1.28, 0.02)
	match zona:
		0:
			if h < 0.05:
				return Vector4(h, 0.46, 0.8, 0.2)
			return Vector4(h, 0.4, 0.95, 0.12) if l > 21.5 else Vector4(h, 0.05 if a < 18.0 else 0.25, 1.05, 0.1)
		1:
			return Vector4(h, 0.14, 0.96, 0.22)
	return Vector4(h, 0.0, 1.22, 0.03)
