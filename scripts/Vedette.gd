extends RefCounted
## La Vedette: una bailarina de cabaret gigante (personaje inventado) que no conduce nada, baila. Aquí va cómo se mueve:
## anda contoneándose, cambia de brazos cada cuatro tiempos y de vez en cuando suelta una patada alta. Lo esculpido, en pruebas/real/vedette.py.

const Fig := preload("res://scripts/Figuras.gd")
const E := 3.0
const LB := 0.268
const LA := 0.245
const LM := 0.445
const LP := 0.430
const PIE := 0.128             # del tobillo al suelo, subida en sus tacones
const ABRE := 0.15             # lo abiertas que están las piernas en la malla (también en vedette.py y en el shader)
const CADERA_X := 0.088        # de la cadera a cada articulación del muslo
const NUCA := Vector3(0, 0.530, -0.016)          # sobre este punto del cuello gira la cabeza
const CABEZA := 1.22           # la cabeza, un pelo grande: es de dibujos
const TALLE := 0.0          # cuánto se alarga el tronco entre la cintura y el pecho (también en vedette.py)
const HOMBRO := Vector3(0.168, 0.378, -0.014)

## Los brazos y las rodillas no son piezas sueltas: la malla es una y se dobla aquí, repartiendo el giro a lo largo de la articulación
const DOBLA := """
uniform int modo = 0;                       // 1 cuerpo entero (brazos en cruz, piernas algo abiertas), 3 cabeza
uniform vec4 q_li = vec4(0.0, 0.0, 0.0, 1.0);          // muslos, desde la cadera
uniform vec4 q_ld = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 q_ri = vec4(0.0, 0.0, 0.0, 1.0);          // rodillas
uniform vec4 q_rd = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 q_hi = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 mano = vec4(0.0);               // muñecas: cuánto cierra cada una hacia la palma, y cuánto se ladea
uniform vec2 dedos = vec2(0.0);              // cuánto se recogen los dedos
uniform vec4 ola = vec4(0.0);                // los dedos, uno detrás de otro: fase y fuerza de cada mano
uniform float talle = 0.0;
uniform vec4 q_c = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 q_hd = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 q_ei = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 q_ed = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 gesto = vec4(0.0, 0.0, 0.5, 0.0);     // modo 3, la cara: párpado de cada ojo, sonrisa, boca abierta (−0.9 cerrada)
uniform float peinado = 0.0;
uniform float ceno = 0.0;                    // mala leche: ceño fruncido y dientes apretados
uniform vec3 iris_a = vec3(0.55, 0.96, 0.74);          // color de los ojos: abajo, en medio y arriba
uniform vec3 iris_b = vec3(0.07, 0.44, 0.40);
uniform vec3 iris_c = vec3(0.03, 0.17, 0.22);
uniform vec4 gesto2 = vec4(0.0);           // hacia dónde mira (x, y) y cuánto sube cada ceja
varying vec3 cara_p;                      // el punto de la cabeza, en reposo
uniform vec4 extra = vec4(0.0);             // giro de cada muñeca y cuánto sube cada hombro
mat3 trozo(vec4 q, float w) {
	q *= q.w < 0.0 ? -1.0 : 1.0;
	float l = length(q.xyz);
	if (l < 0.0001) { return mat3(1.0); }
	vec3 e = q.xyz / l;
	float a = 2.0 * atan(l, q.w) * w;
	float c = cos(a);
	float s = sin(a);
	float k = 1.0 - c;
	return mat3(vec3(c + e.x * e.x * k, e.y * e.x * k + e.z * s, e.z * e.x * k - e.y * s),
		vec3(e.x * e.y * k - e.z * s, c + e.y * e.y * k, e.z * e.y * k + e.x * s),
		vec3(e.x * e.z * k + e.y * s, e.y * e.z * k - e.x * s, c + e.z * e.z * k));
}
const float ABRE = 0.15;
mat3 dobla(inout vec3 v) {
	mat3 r = mat3(1.0);
	vec3 p = v / 3.0;
	if (modo == 1) {
		float y0 = p.y;
		float s = p.x < 0.0 ? -1.0 : 1.0;
		float x = abs(p.x);
		vec3 h = vec3(s * 0.168, 0.378, -0.014);
		vec3 c = vec3(s * 0.436, 0.378, -0.014);
		float alto = max(smoothstep(0.270, 0.345, p.y), smoothstep(0.180, 0.215, x) * step(0.20, p.y));          // solo a la altura del hombro: la cadera también es ancha
		if (x > 0.60) {
			// mano: los dedos se recogen de los nudillos a la punta, y la muñeca lleva el resto
			vec2 ol = s > 0.0 ? ola.xy : ola.zw;
			float a = (s > 0.0 ? dedos.x : dedos.y) + ol.y * sin(ol.x + (p.y - 0.378) * 62.0);
			float dedo = 1.0 - smoothstep(0.404, 0.420, p.y) * (1.0 - smoothstep(0.762, 0.778, x));          // el pulgar no
			vec3 n = vec3(s * 0.789, 0.378, -0.012);
			mat3 g = trozo(vec4(0.0, sin(-s * a * 0.55), 0.0, cos(a * 0.55)), smoothstep(0.778, 0.802, x) * dedo);
			p = n + g * (p - n);
			r = g;
			n = vec3(s * 0.758, 0.378, -0.014);
			g = trozo(vec4(0.0, sin(-s * a * 0.45), 0.0, cos(a * 0.45)), smoothstep(0.746, 0.772, x) * dedo);
			p = n + g * (p - n);
			r = g * r;
			n = vec3(s * 0.678, 0.378, -0.014);
			vec2 mu = s > 0.0 ? mano.xz : mano.yw;
			g = trozo(vec4(0.0, sin(-s * mu.x * 0.5), 0.0, cos(mu.x * 0.5)), smoothstep(0.658, 0.700, x));
			g = trozo(vec4(0.0, 0.0, sin(s * mu.y * 0.5), cos(mu.y * 0.5)), smoothstep(0.658, 0.700, x)) * g;
			p = n + g * (p - n);
			r = g * r;
		}
		float t = (s > 0.0 ? extra.x : extra.y) * smoothstep(0.43, 0.60, x);
		mat3 m = mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(t), sin(t)), vec3(0.0, -sin(t), cos(t)));
		p = c + m * (p - c);
		r = m * r;
		m = trozo(s > 0.0 ? q_ei : q_ed, smoothstep(0.384, 0.488, x));
		p = c + m * (p - c);
		r = m * r;
		m = trozo(s > 0.0 ? q_hi : q_hd, smoothstep(0.098, 0.243, x) * alto);
		// con el brazo en alto, la axila se recoge en vez de hacer bulto
		float sube = clamp((trozo(s > 0.0 ? q_hi : q_hd, 1.0) * vec3(s, 0.0, 0.0)).y, 0.0, 1.0);
		p.y += max(0.0, h.y - p.y) * 0.50 * sube * smoothstep(0.125, 0.175, x) * (1.0 - smoothstep(0.20, 0.30, x)) * alto;
		p = h + m * (p - h);
		r = m * r;
		p.y += (s > 0.0 ? extra.z : extra.w) * smoothstep(0.05, 0.16, x) * alto;
		// piernas: la rodilla, y luego la cadera, con el giro repartido por la ingle y el glúteo
		if (p.y < -0.02) {
			vec3 ph = vec3(s * 0.088, -0.125, 0.0);
			float ca = cos(s * ABRE);
			float sa = sin(s * ABRE);
			mat3 ab = mat3(vec3(ca, sa, 0.0), vec3(-sa, ca, 0.0), vec3(0.0, 0.0, 1.0));
			vec3 l = transpose(ab) * (p - ph);
			float baja = -l.y;
			mat3 g = trozo(s > 0.0 ? q_ri : q_rd, smoothstep(0.385, 0.505, baja));
			vec3 rod = vec3(0.0, -0.445, 0.0);
			l = rod + g * (l - rod);
			r = ab * g * transpose(ab) * r;
			p = ab * l;
			float w = smoothstep(-0.05, 0.13, baja) * max(smoothstep(0.0, 0.016, x), smoothstep(0.13, 0.17, baja));
			g = trozo(s > 0.0 ? q_li : q_ld, w);
			p = ph + g * p;
			r = g * r;
		}
		// el talle
		p.y += talle * smoothstep(-0.09, 0.18, y0);
		// cintura: de las costillas a la cadera
		m = trozo(q_c, 1.0 - smoothstep(-0.085, 0.140, y0));
		if (y0 < 0.140) { p = m * p; r = m * r; }
	}
	v = p * 3.0;
	return r;
}
void gesticula(inout vec3 v) {
	vec3 p = v / 3.0;
	// al abrir la boca baja un poco la barbilla
	float k = smoothstep(-0.050, -0.074, p.y) * smoothstep(-0.112, -0.090, p.y) * smoothstep(0.015, 0.060, p.z);
	p.y -= k * max(gesto.w, 0.0) * 0.0045;
	v = p * 3.0;
}
vec3 lin(vec3 c) { return pow(c, vec3(2.2)); }
float linea(float d, float g, float f) { return 1.0 - smoothstep(g - f, g + f, d); }
// Cara de anime, a tintas planas y con línea. p = punto de la cara mirada de frente (metros)
vec3 cara(vec2 p, vec3 a) {
	float s = p.x < 0.0 ? -1.0 : 1.0;
	float x = abs(p.x);
	float y = p.y;
	float f = clamp(length(fwidth(p)) * 0.6, 0.00012, 0.004);
	vec3 tinta = lin(vec3(0.13, 0.09, 0.16));
	vec3 rosa = lin(vec3(0.93, 0.50, 0.50));
	// colorete
	vec2 q = vec2((x - 0.0400) / 0.0125, (y + 0.0385) / 0.0062);
	a = mix(a, rosa, 0.38 * exp(-dot(q, q)));
	// sombra del flequillo y de los mechones, de borde limpio
	float sf = smoothstep(0.0055 - f, 0.0055 + f, y + 0.0022 * sin(p.x * 190.0 + 0.8));
	a = mix(a, a * vec3(0.76, 0.60, 0.62), sf * 0.60);
	// nariz: una sombrita y un brillo
	q = vec2((p.x - 0.0012) / 0.0030, (y + 0.0405) / 0.0012);
	a = mix(a, lin(vec3(0.74, 0.44, 0.40)), 0.75 * (1.0 - smoothstep(0.5, 1.1, length(q))));
	a = mix(a, vec3(1.0), 0.55 * linea(length(p - vec2(-0.0008, -0.0345)), 0.0010, f + 0.0003));

	// ---- ojo
	float cie = s > 0.0 ? gesto.x : gesto.y;
	float rie = smoothstep(0.75, 1.15, gesto.z);
	vec2 c = vec2(0.0312, -0.0135);
	float u = (x - c.x) / 0.0178;
	float uc = clamp(u, -1.0, 1.0);
	float w = 1.0 - uc * uc;
	float eje = 0.0030 * uc;                                        // rabillo hacia arriba
	float ar = eje + 0.0128 * pow(clamp(1.0 - pow(abs(uc + 0.12 * w), 2.6), 0.0, 1.0), 0.72);
	float ab = eje - 0.0112 * pow(clamp(1.0 - pow(abs(uc), 2.4), 0.0, 1.0), 0.80) * (1.0 - 0.16 * rie);
	float cerrado = eje + mix(-0.0062 * w, 0.0050 * w - 0.0030, rie);          // dormido hacia abajo, riendo hacia arriba
	ar = min(ar, mix(0.05, 0.0062 + 0.0066 * uc, step(0.001, ceno)) + (1.0 - ceno) * 0.012);          // el ceño baja el párpado por dentro
	ar = mix(ar, cerrado, cie);
	ab = mix(ab, cerrado, cie);
	float v = y - c.y;
	float dentro = (1.0 - smoothstep(ar - f, ar + f, v)) * smoothstep(ab - f, ab + f, v) * step(abs(u), 1.0);
	if (dentro > 0.0) {
		vec3 o = mix(lin(vec3(0.98, 0.97, 0.98)), lin(vec3(0.72, 0.74, 0.88)), smoothstep(ar - 0.0065, ar - 0.0030, v));
		vec2 i = vec2(x - c.x + 0.0008 + s * gesto2.x * 0.0052, v - 0.0008 - gesto2.y * 0.0040);
		i.x = (p.x - s * (c.x - 0.0006)) - gesto2.x * 0.0052;
		float ri = length(i / vec2(0.0092, 0.0118));
		float fi = f / 0.0092;
		vec3 ir = mix(lin(iris_a), lin(iris_b), smoothstep(-0.0090, 0.0040, i.y));
		ir = mix(ir, lin(iris_c), smoothstep(0.0010, 0.0100, i.y));
		ir = mix(ir, lin(vec3(0.03, 0.13, 0.18)), smoothstep(0.80 - fi, 0.92 + fi, ri));
		ir = mix(ir, lin(vec3(0.02, 0.07, 0.11)), 1.0 - smoothstep(0.92, 1.08, length(i / vec2(0.0036, 0.0052))));
		ir = mix(ir, lin(vec3(0.80, 1.0, 0.88)), 0.55 * (1.0 - smoothstep(0.7, 1.05, length((i + vec2(0.0, 0.0068)) / vec2(0.0048, 0.0024)))));
		o = mix(ir, o, smoothstep(1.0 - fi, 1.0 + fi, ri));
		o = mix(vec3(1.0), o, smoothstep(0.9, 1.1, length((i - vec2(-0.0030, 0.0052)) / vec2(0.0030, 0.0036))));
		o = mix(vec3(1.0), o, smoothstep(0.85, 1.15, length((i - vec2(0.0036, -0.0050)) / vec2(0.0015, 0.0017))));
		a = mix(a, o, dentro);
	}
	// pestañas de arriba: trazo que engorda hacia fuera y acaba en dos puntas
	float gr = mix(0.0007, 0.0021, smoothstep(-1.0, 0.55, u)) * mix(1.0, 0.75, cie);
	float t = linea(abs(v - ar - gr * 0.55), gr, f) * smoothstep(-1.03, -0.96, u) * (1.0 - smoothstep(1.0, 1.04, u));
	float xo = x - c.x - 0.0165;
	float lado = eje + 0.0004 + xo * mix(0.62, 0.10, cie);
	t = max(t, linea(abs(v - lado - 0.0006), 0.0021 * (1.0 - clamp(xo / 0.0072, 0.0, 1.0)), f) * step(0.0, xo) * step(xo, 0.0072));
	lado = eje - 0.0012 + xo * 0.05;
	t = max(t, linea(abs(v - lado), 0.0013 * (1.0 - clamp(xo / 0.0046, 0.0, 1.0)), f) * step(0.0, xo) * step(xo, 0.0046) * (1.0 - cie));
	a = mix(a, tinta, t);
	// raya fina de abajo, solo por fuera, y pliegue del párpado
	t = linea(abs(v - ab + 0.0002), 0.00045, f) * smoothstep(-0.25, 0.35, u) * step(abs(u), 1.0) * (1.0 - cie);
	a = mix(a, lin(vec3(0.42, 0.24, 0.28)), t * 0.85);
	t = linea(abs(v - ar - 0.0056 + 0.0012 * u * u), 0.00035, f) * smoothstep(-0.80, -0.45, u) * (1.0 - smoothstep(0.70, 0.95, u));
	a = mix(a, lin(vec3(0.62, 0.40, 0.38)), t * 0.65 * (1.0 - cie));
	// ---- cejas
	float ce = clamp((x - 0.0150) / 0.0330, 0.0, 1.0);
	float yc = 0.0112 + 0.0030 * sin(ce * 2.6) - 0.0016 * ce - ceno * (0.0085 - 0.0125 * ce) + 0.0050 * (s > 0.0 ? gesto2.z : gesto2.w);
	t = linea(abs(y - yc), 0.0012 * (1.0 + 0.5 * ceno) * (1.0 - 0.70 * ce), f) * smoothstep(0.0140, 0.0160, x) * (1.0 - smoothstep(0.0465, 0.0485, x));
	a = mix(a, lin(vec3(0.20, 0.16, 0.25)), t * 0.92);
	// ---- boca
	float son = clamp(gesto.z, 0.0, 1.2);
	float abre = clamp(gesto.w, 0.0, 1.1);
	float wm = 0.0092 + 0.0042 * son;
	float mx = p.x / wm;
	float m2 = clamp(1.0 - mx * mx, 0.0, 1.0);
	float bo = -0.0585 + (0.0014 + 0.0022 * son) * min(mx * mx, 1.3);
	float bajo = bo - abre * 0.0125 * pow(m2, 0.55);
	// un toque de color en los labios
	q = vec2(p.x / (wm * 0.62), (y - bajo + 0.0014) / 0.0015);
	a = mix(a, lin(vec3(0.90, 0.42, 0.45)), 0.55 * (1.0 - smoothstep(0.45, 1.1, length(q))));
	float bocaza = linea(y - bo, 0.0, f) * smoothstep(bajo - f, bajo + f, y) * step(abs(mx), 1.0) * smoothstep(0.02, 0.12, abre);
	vec3 bc = mix(lin(vec3(0.46, 0.10, 0.16)), lin(vec3(0.93, 0.45, 0.47)), 1.0 - smoothstep(0.85, 1.05, length((p - vec2(0.0, bajo - 0.0002)) / vec2(wm * 0.62, 0.0052 * abre))));
	bc = mix(bc, lin(vec3(0.99, 0.98, 0.97)), smoothstep(-0.0030 - f, -0.0030 + f, y - bo) * smoothstep(0.02, 0.10, m2));
	// con el ceño, dientes apretados y colmillo
	vec3 dd = lin(vec3(0.99, 0.98, 0.97)) * (1.0 - 0.45 * linea(abs(y - (bo + bajo) * 0.5), 0.0002, f));
	bc = mix(bc, dd, clamp(ceno * 1.4 - 0.2, 0.0, 1.0) * smoothstep(0.03, 0.12, m2));
	a = mix(a, bc, bocaza);
	t = max(linea(abs(y - bo), 0.00055 + 0.0003 * mx * mx, f) * step(abs(mx), 1.04), linea(abs(y - bajo), 0.00040, f) * step(abs(mx), 1.0) * smoothstep(0.02, 0.12, abre));
	a = mix(a, lin(vec3(0.42, 0.15, 0.18)), t * 0.92);
	return a;
}
varying float suave;          // cuánto de dibujo tiene la luz en este punto
void light() {
	float nl = dot(NORMAL, LIGHT);
	float d = mix(clamp(nl, 0.0, 1.0), smoothstep(-0.12, 0.38, nl) * 0.43, suave);
	float som = mix(ATTENUATION, mix(0.42, 1.0, ATTENUATION), step(0.95, suave) * float(LIGHT_IS_DIRECTIONAL));
	DIFFUSE_LIGHT += d * som * LIGHT_COLOR / PI;
	float br = 1.0 - ROUGHNESS;
	SPECULAR_LIGHT += pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), mix(8.0, 160.0, br * br)) * br * br * 0.55 * clamp(nl * 4.0, 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
}
"""
static var _sh: Shader


## Brazos: dónde va cada mano (desde el hombro, ya en su lado: x hacia fuera), hacia dónde sale el codo cuánto gira el antebrazo, y la mano: cierra hacia la palma, se ladea, recoge los dedos
const BRAZOS := [
	[Vector3(0.34, 0.36, 0.06), Vector3(1.0, -0.2, -0.3), 0.35, -0.35, 0.25, 0.35],            # en alto, abiertos
	[Vector3(0.022, -0.345, 0.035), Vector3(1.0, 0.0, -0.7), 1.45, -0.42, -0.15, 0.30],            # en la cadera
	[Vector3(0.48, 0.05, 0.10), Vector3(0.2, -1.0, -0.3), 0.30, -0.40, 0.12, 0.30],            # en cruz
	[Vector3(0.05, 0.47, 0.06), Vector3(1.0, 0.0, 0.1), 0.0, 0.12, 0.35, 0.14],              # arco por encima de la cabeza
	[Vector3(0.24, -0.10, 0.36), Vector3(0.7, -0.8, 0.0), 0.50, -0.30, -0.10, 0.20],            # hacia delante, saludando al público
]
## Coreografía: [brazo izquierdo, brazo derecho] cada cuatro tiempos
const BAILE := [[0, 0], [1, 0], [2, 2], [0, 1], [3, 3], [4, 2], [1, 1], [2, 4]]


## Postura completa. b = tiempo del baile (un paso por unidad), an = cuánto anda (0 en el sitio, 1 zancada), giro del volante
static func postura(b: float, an: float, giro: float, t: float) -> Dictionary:
	var r := {"d": {"extra": Vector4(), "mano": Vector4(), "dedos": Vector2(), "ola": Vector4()}}          # d = lo que dobla el torso
	var f := b * PI                              # cada paso, media vuelta
	var com := fposmod(b, 16.0)                  # frase de 16 tiempos
	var pat := 0.0                               # patada alta en el tiempo 15
	var pk := -1.0
	if com > 14.0:
		pk = (com - 14.0) / 2.0
		pat = sin(PI * clampf(pk, 0.0, 1.0))
		pat = pat * pat
	var pi_l := 1.0 if int(b / 16.0) % 2 == 0 else -1.0          # qué pierna sube
	# pies: suben y bajan por turnos; andando, además, van de delante atrás
	var pies := []
	for s: float in [1.0, -1.0]:
		var u := f + (0.0 if s > 0.0 else PI)
		var alza := maxf(0.0, sin(u))
		var p := Vector3(s * 0.072, PIE + alza * lerpf(0.10, 0.15, an), cos(u) * -lerpf(0.05, 0.30, an) + 0.02)
		if s != pi_l and com > 14.0:
			# el pie de apoyo no se levanta en toda la patada
			p = p.lerp(Vector3(s * 0.045, PIE, -0.01), smoothstep(14.0, 14.2, com) * (1.0 - smoothstep(15.88, 16.0, com)))
		pies.append(p)
	# la cadera carga sobre la pierna que apoya
	var car := cos(f + PI * 0.5)                 # +1 carga en la izquierda
	var car2 := lerpf(car, -pi_l, pat)
	var bajo := 0.010 + 0.005 * absf(cos(f)) + 0.05 * an * absf(cos(f)) - 0.002 * pat
	var ce := Vector3(car2 * 0.050, 1.024 - bajo, -0.02 - 0.05 * pat)
	var bc := Basis(Vector3.UP, 0.17 * sin(f) * (0.6 + 0.5 * an) - giro * 0.12) * Basis(Vector3(0, 0, 1), -car2 * 0.17) * Basis(Vector3.RIGHT, 0.10 * pat)
	r["cadera"] = Transform3D(bc, ce)
	# el tronco compensa al revés y ondula
	var ci := ce + bc * Vector3(0, 0.105, 0)
	var bt := Basis(Vector3.UP, -0.18 * sin(f) * (0.6 + 0.4 * an) - giro * 0.2) * Basis(Vector3(0, 0, 1), car2 * 0.14 + 0.03 * sin(t * 0.9)) * Basis(Vector3.RIGHT, -0.05 + 0.035 * sin(f * 2.0) - 0.10 * pat)
	r["torso"] = Transform3D(bt, ci)
	r["d"]["q_c"] = (bt.inverse() * bc).get_rotation_quaternion()
	_gestos(r, b, com, pat, car2, t)
	# la cabeza va con el cuello: gira sobre la nuca, a partir del torso y sin pasarse de lo que da una persona
	var bz := Basis(Vector3.UP, clampf(0.26 * sin(t * 0.63) - giro * 0.28, -0.5, 0.5)) * Basis(Vector3(0, 0, 1), clampf(-car2 * 0.13, -0.16, 0.16)) * Basis(Vector3.RIGHT, 0.05 + 0.03 * sin(f * 2.0 + 0.6) + 0.08 * pat)
	r["cabeza"] = Transform3D(bt * bz * Basis.from_scale(Vector3.ONE * CABEZA), ci + bt * (Vector3(0, TALLE, 0) + NUCA + bz * (Vector3(0, 0.630, 0.006) - NUCA)))
	# brazos: de una figura a la siguiente cada cuatro tiempos, con un rizo por el camino
	var fig := int(floor(b / 4.0))
	var q := smoothstep(0.0, 1.0, clampf(fposmod(b, 4.0) / 1.3, 0.0, 1.0))
	for k in 2:
		var s := 1.0 if k == 0 else -1.0
		var n := "i" if k == 0 else "d"
		var a: Array = BRAZOS[BAILE[posmod(fig - 1, BAILE.size())][k]]
		var z: Array = BRAZOS[BAILE[posmod(fig, BAILE.size())][k]]
		var m: Vector3 = (a[0] as Vector3).lerp(z[0], q)
		if m.length() < 0.30:
			m = m.normalized() * 0.30 if m.length() > 0.01 else Vector3(0.3, 0, 0)
		m += Vector3(0.030 * sin(f + k * 1.6), 0.035 * sin(f * 2.0 + k), 0.05 * sin(PI * q))
		var cod: Vector3 = (a[1] as Vector3).lerp(z[1], q)
		# el hombro sube cuando sube el brazo
		var alza := 0.034 * smoothstep(0.0, 0.42, m.y) - 0.008 * smoothstep(0.0, -0.3, m.y)
		var ho := Vector3(s * HOMBRO.x, HOMBRO.y + alza, HOMBRO.z)
		var x := Fig.brazo(ho, ho + Vector3(s * m.x, m.y, m.z), LB, LA, Vector3(s * cod.x, cod.y, cod.z))
		var codo: Vector3 = (x[1] as Transform3D).origin
		var cruz := Vector3(s, 0, 0)
		var qh := Quaternion(cruz, (codo - ho).normalized())
		var qe := Quaternion(cruz, (qh.inverse() * -(x[1] as Transform3D).basis.y).normalized())
		r["d"]["q_h" + n] = qh
		r["d"]["q_e" + n] = qe
		# Las manos bailan: la muñeca dibuja círculos (florea), el antebrazo la acompaña y los dedos se abren y se cierran en cadena,
		# siempre un poco por detrás del brazo. Apoyada en la cadera, solo tamborilea; hacia el público, saluda
		var qm := smoothstep(0.0, 1.0, clampf((fposmod(b, 4.0) - 0.35) / 1.5, 0.0, 1.0))
		var viaje := sin(PI * qm)
		var ant_f: int = BAILE[posmod(fig - 1, BAILE.size())][k]
		var act_f: int = BAILE[posmod(fig, BAILE.size())][k]
		var libre := lerpf(0.0 if ant_f == 1 else 1.0, 0.0 if act_f == 1 else 1.0, qm)
		var saluda := lerpf(1.0 if ant_f == 4 else 0.0, 1.0 if act_f == 4 else 0.0, qm)
		var florea := libre * (1.0 - saluda)
		var fm := f - 0.8 + k * 0.9
		r["d"]["extra"][k] = lerpf(a[2], z[2], q) + 0.55 * florea * sin(fm - 0.5)          # girar sobre el propio brazo es igual en los dos lados
		r["d"]["mano"][k] = lerpf(a[3], z[3], qm) + 0.62 * florea * sin(fm) + 0.30 * viaje
		r["d"]["mano"][k + 2] = lerpf(a[4], z[4], qm) + 0.34 * florea * cos(fm) + 0.50 * saluda * sin(f * 2.0)
		r["d"]["dedos"][k] = lerpf(a[5], z[5], qm) + 0.30 * florea * (0.5 + 0.5 * sin(fm - 1.0)) + 0.18 * viaje
		r["d"]["ola"][k * 2] = fposmod(-fm * (1.0 if libre > 0.5 else 2.0), TAU)
		r["d"]["ola"][k * 2 + 1] = 0.30 * florea + 0.16 * (1.0 - libre) + 0.10 * saluda
		r["d"]["extra"][k + 2] = alza
		var pie: Vector3 = pies[k]
		var ca := ce + bc * Vector3(s * CADERA_X, -0.020, 0.0)
		if s == pi_l and pat > 0.0:
			# patada: la pierna sube en arco desde la cadera, encogiendo la rodilla por el camino y estirándola arriba
			var an_p := pat * 1.72
			var arco := Vector3(s * 0.10 * pat, -cos(an_p), sin(an_p)).normalized() * (0.868 - 0.72 * pat * (1.0 - pat))
			pie = pie.lerp(ca + arco, smoothstep(0.0, 0.30, pat))
		var y := _pierna(ca, pie, Basis(Vector3.UP, s * 0.10) * bc.x)
		r["pierna_" + n] = y[0]
		r["rod_" + n] = y[1]
		# para la malla: el muslo visto desde la cadera, contando con que se esculpió abierto
		r["d"]["q_l" + n] = (bc.inverse() * (y[0] as Transform3D).basis * Basis(Vector3(0, 0, 1), -s * ABRE)).get_rotation_quaternion()
		r["d"]["q_r" + n] = y[1]
	return r


## Una pierna: la rodilla es una bisagra con el eje de lado a lado de la cadera, así que solo puede doblar hacia donde debe y nunca se retuerce.
## Devuelve [dónde va el muslo, cuánto dobla la rodilla]
static func _pierna(ca: Vector3, pie: Vector3, lado: Vector3) -> Array:
	var d := pie - ca
	var l := clampf(d.length(), 0.35, (LM + LP) * 0.998)
	d = d.normalized()
	var x := (lado - d * lado.dot(d)).normalized()
	var delante := x.cross(-d)
	var c := clampf((LM * LM + l * l - LP * LP) / (2.0 * LM * l), -1.0, 1.0)
	var m := d * c + delante * sqrt(1.0 - c * c)          # hacia dónde va el muslo
	var e := (d * l - m * LM).normalized()                # y la espinilla
	var muslo := Basis(x, -m, x.cross(-m))
	var espinilla := Basis(x, -e, x.cross(-e))
	return [Transform3D(muslo, ca), (muslo.inverse() * espinilla).get_rotation_quaternion()]


## Un número fijo entre 0 y 1 para cada entero
static func _azar(n: float) -> float:
	return fposmod(sin(n * 12.9898) * 43758.5453, 1.0)


## La cara: sonríe con el baile, abre la boca en lo gordo, sube las cejas, mira de un lado a otro, parpadea y guiña
static func _gestos(r: Dictionary, b: float, com: float, pat: float, car: float, t: float) -> void:
	# parpadeo: uno cada tres segundos y pico, y a veces dos seguidos
	var n := floorf(t / 3.3)
	var u := t - n * 3.3 - 0.4 - 1.9 * _azar(n)
	var cie := maxf(0.0, 1.0 - absf(u) / 0.09)
	if _azar(n + 50.0) > 0.65:
		cie = maxf(cie, 1.0 - absf(u - 0.27) / 0.09)
	cie = smoothstep(0.0, 1.0, cie)
	# la mirada salta de un sitio a otro, no se desliza
	var m := floorf(t / 1.4)
	var q := smoothstep(0.0, 0.07, (t - m * 1.4) / 1.4)
	var mi := Vector2(_azar(m - 1.0) - 0.5, _azar(m + 30.0) - 0.5).lerp(Vector2(_azar(m) - 0.5, _azar(m + 31.0) - 0.5), q) * Vector2(1.1, 0.6)
	mi *= 1.0 - pat
	# guiño en el tiempo 7 de la frase, con media sonrisa
	var gui := smoothstep(6.6, 6.9, com) * (1.0 - smoothstep(7.5, 7.9, com))
	var fiesta := maxf(pat, smoothstep(9.0, 10.0, com) * (1.0 - smoothstep(12.5, 13.5, com)) * 0.75)
	var pulso := 0.5 + 0.5 * cos(b * TAU)
	var sonr := 0.55 + 0.20 * sin(t * 0.8) + 0.45 * fiesta + 0.25 * gui
	var abre := -0.45 + 0.30 * sin(t * 0.55 + 1.0) + fiesta * (1.15 + 0.25 * pulso) - 0.25 * gui
	r["gesto"] = Vector4(maxf(cie, gui), cie, sonr, clampf(abre, -0.85, 1.1))
	var ce := 0.15 + 0.18 * pulso + 0.75 * fiesta
	r["gesto2"] = Vector4(mi.x, mi.y, ce - 0.7 * gui + 0.25 * car, ce + 0.8 * gui - 0.25 * car)


const PARTES := ["torso", "cabeza"]


## El material de los personajes que se doblan. modo: 1 cuerpo entero, 3 cabeza con cara de anime (también los usa la Coronela)
static func material_de(mat: ShaderMaterial, codigo: String, modo: int) -> ShaderMaterial:
	if _sh == null:
		_sh = Shader.new()
		_sh.code = codigo.replace("void vertex() {", DOBLA + "void vertex() {\n\tmat3 dob = dobla(VERTEX);\n\tNORMAL = dob * NORMAL;\n\tcara_p = VERTEX / 3.0;\n\tif (modo == 3) { gesticula(VERTEX); }") \
			.replace("* esc.z);", "* esc.z) * dob;") \
			.replace("	float me = smoothstep", "	suave = 0.80;
	if (modo == 1) { so = mix(so, 1.0, 0.85 * smoothstep(0.14, 0.24, a.r - a.b) * step(0.30, a.r)); }          // la piel, limpia
	if (modo == 3) {
		// la piel de la cabeza se distingue del pelo por el color
		float pi = smoothstep(0.12, 0.24, a.r - a.b) * smoothstep(0.20, 0.30, a.g) * (1.0 - smoothstep(0.045, 0.055, cara_p.y));
		if (pi > 0.0) {
			if (cara_p.z > 0.030 && cara_p.y > -0.085) { a = mix(a, cara(cara_p.xy, a), pi); }
			vec3 nb = normalize(vec3(cara_p.x * 0.75, (cara_p.y + 0.03) * 0.45, 0.075));
			NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(giro * nb, 0.0)).xyz, 0.80 * pi));
			so = mix(so, 1.0, 0.75 * pi);
			suave = mix(suave, 1.0, pi);
		}
		// los mechones esculpidos, con la misma luz blanda que el pelo suelto (si no, parecen de otro material)
		float pe = peinado * (1.0 - pi) * smoothstep(0.0, 0.03, a.b - a.r) * smoothstep(0.10, 0.20, a.r) * (1.0 - smoothstep(0.066, 0.072, cara_p.y));
		if (pe > 0.0) {
			vec3 nc = normalize(vec3(cara_p.x, 0.020, cara_p.z + 0.030));
			NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(giro * nc, 0.0)).xyz, 0.62 * pe));
			so = mix(so, 1.0, 0.7 * pe);
			suave = mix(suave, 1.0, pe);
			a = mix(a, a * vec3(0.84, 0.85, 0.90), pe);
		}
	}
	float me = smoothstep") \
			.replace("	AO = so;", "	AO = so;
	// satén, no espejo: que el suelo no se refleje como una mancha en la barriga
	if (modo == 1 && me < 0.5 && cara_p.y > -0.95) { ROUGHNESS = max(ROUGHNESS, 0.44); SPECULAR *= 0.35; }
")
	var suyo: ShaderMaterial = mat.duplicate()
	suyo.shader = _sh
	suyo.set_shader_parameter("modo", modo)
	return suyo


static func partes(r: Array, mallas: Callable, mat: ShaderMaterial, codigo: String) -> void:
	var p := postura(1.5, 0.0, 0.0, 0.0)
	for k: String in PARTES:
		var t: Transform3D = p[k]
		var m: ArrayMesh = mallas.call(k)
		# cada bailarina, con su material: lleva dentro la postura
		var suyo := material_de(mat, codigo, 1 if k == "torso" else 3)
		suyo.set_shader_parameter("talle", TALLE)
		m.custom_aabb = AABB(Vector3(-3.6, -4.2, -3.6), Vector3(7.2, 8.4, 7.2))
		r.append({"id": k, "m": m, "mat": suyo, "t": Transform3D(t.basis, t.origin * E)})
		_dobla(suyo, k, p)


static func _dobla(m: ShaderMaterial, k: String, p: Dictionary) -> void:
	if k == "torso":
		for u: String in p["d"]:
			m.set_shader_parameter(u, p["d"][u])
	elif k == "cabeza":
		m.set_shader_parameter("gesto", p["gesto"])
		m.set_shader_parameter("gesto2", p["gesto2"])


## Pone cada parte en su sitio (nodos: id → MeshInstance3D)
static func coloca(nodos: Dictionary, p: Dictionary) -> void:
	for k: String in PARTES:
		var t: Transform3D = p[k]
		var n: MeshInstance3D = nodos[k]
		n.transform = Transform3D(t.basis, t.origin * E)
		_dobla(n.material_override as ShaderMaterial, k, p)


static func mueve(d: RefCounted, v: float, giro: float, dt: float) -> void:
	var va := absf(v)
	# el compás se anima al correr, pero sin pasarse: sigue siendo un baile
	d._giro += dt * (1.9 + minf(va * 0.085, 2.1)) * (1.0 if v > -0.5 else -1.0)
	d._k = lerpf(d._k, clampf(va / 7.0, 0.0, 1.0), minf(1.0, dt * 3.0))
	d._incl = lerpf(d._incl, giro, minf(1.0, dt * 5.0))
	var p := postura(d._giro + 1000.0 * 16.0, d._k, d._incl, d._t)
	coloca(d.p, p)
