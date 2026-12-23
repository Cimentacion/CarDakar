"""La torre: un cilindro de 700 m en ruinas que se sube entero. Viaducto, boquete de entrada, dos vueltas de rampa pegada al muro por dentro
(tramos con bóveda, con ventanales, asomados al desierto por boquetes enormes…), la cima rota al aire y un acueducto que baja al desierto.
Sillares y azulejo blancos, piedra roja donde se ha caído la piel."""
import math, sys, os, numpy as np
A_ = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [A_, A_ + '/../ciudad', A_ + '/../gruta']
import shapely, shapely.affinity, mapbox_earcut as earcut
from shapely.geometry import Polygon, Point, box, MultiPolygon
from shapely.geometry.polygon import orient
from shapely.ops import unary_union
from malla import *
import planot as pl; from planot import suelo, ancho; from ruido import ruido3
ESCALA.update(azulejo=6.0, losa=6.6, ladrillo=8.0, sillar=9.0, sil_g=26.0, k_sil_g=34.0, k_losa=9.0, k_escombro=12.0, k_sillar=12.0, k_ladrillo=24.0, k_roja=20.0, roja=8.0, roja_g=19.0, cenefa=4.0, mosaico=1.0, tela=4.0, escombro=8.0, lad_g=19.0)
R = np.random.default_rng(31); U = lambda a, b: R.uniform(a, b); LUC = []; B = (1.0, .985, .95); RJ = (1.0, .97, .94); OSC = (.30, .24, .23); FON = -112.0

CX, CZ, RE, RI, NB = pl.CX, pl.CZ, 170.0, 156.0, 20     # eje de la torre, radio de fuera y de dentro, paños
WB = math.tau * RE / NB; A0 = 1.59007     # ángulo donde empieza la rampa (0 = hacia la salida de la carrera, crece hacia −x)
SOL = V3(CX + 1400, 1230, CZ - 330)     # de dónde viene el sol que se hornea por dentro
Y0 = 7.0                             # suelo de dentro


# ------------------------------------------------------------ piezas curvas
ALZA = [None]                        # si hay función, lo curvo sigue la cuesta: y += ALZA(s)
def en(r, s, y, Rf=RE, cz=CZ):
    s = np.asarray(s, float); a = s / Rf; y = np.asarray(y, float); y = y if ALZA[0] is None else y + ALZA[0](s); return np.stack(np.broadcast_arrays(CX - r * np.sin(a), y, cz - r * np.cos(a)), -1)
def partes(g): return [q for q in (g.geoms if hasattr(g, 'geoms') else [g]) if q.geom_type == 'Polygon' and q.area > .05]


def recorta(g, a, b, c, d):
    try: return shapely.clip_by_rect(g, a, b, c, d)
    except shapely.errors.GEOSException: return g.intersection(box(a, b, c, d))


def curvo(m, po, r, mat, col=B, fuera=True, paso=28.0, Rf=RE, cz=CZ):
    """Polígono (s, y) pegado al cilindro de radio r, mirando hacia fuera o hacia dentro"""
    e = ESCALA.get(mat, 4.0)
    for g in partes(po):
        x0, y0, x1, y1 = g.bounds
        for k in range(math.floor(x0 / paso + 1e-6), math.ceil(x1 / paso - 1e-6)):
            for h in partes(recorta(g, k * paso, y0 - 1, (k + 1) * paso, y1 + 1)):
                an = [np.array(h.exterior.coords)[:-1]] + [np.array(i.coords)[:-1] for i in h.interiors]; v = np.concatenate(an); t = earcut.triangulate_float64(v, np.cumsum([len(a) for a in an]).astype(np.uint32)).reshape(-1, 3); q = v[t]
                if len(q) == 0: continue
                ar = (q[:, 1, 0] - q[:, 0, 0]) * (q[:, 2, 1] - q[:, 0, 1]) - (q[:, 1, 1] - q[:, 0, 1]) * (q[:, 2, 0] - q[:, 0, 0]); mal = (ar < 0) == fuera; q[mal] = q[mal][:, ::-1]; a = q[..., 0] / Rf; n = np.stack([-np.sin(a), a * 0, -np.cos(a)], -1) * (1 if fuera else -1); m.tris(en(r, q[..., 0], q[..., 1], Rf, cz), mat, col, n, np.stack([q[..., 0] * r / Rf / e, -q[..., 1] / e], -1))


def canto(m, po, r0, r1, mat, col=B, hueco=False, paso=14.0, Rf=RE, cz=CZ, sin=None):
    """El grueso del muro en los bordes de un polígono (o en los de un hueco), entre los radios r0 y r1"""
    r0, r1 = max(r0, r1), min(r0, r1); col = np.asarray(col, float)
    for g in partes(po):
        g = orient(g, 1.0)
        for an in [g.exterior] + list(g.interiors):
            v = np.array(an.coords); v = v[::-1] if hueco else v
            for a, b in zip(v[:-1], v[1:]):
                if sin is not None and sin(a, b): continue
                n = max(1, math.ceil(abs(b[0] - a[0]) / paso))
                for k in range(n): p, q = a + (b - a) * k / n, a + (b - a) * (k + 1) / n; m.quad(en(r0, *q, Rf, cz), en(r0, *p, Rf, cz), en(r1, *p, Rf, cz), en(r1, *q, Rf, cz), mat, col * (1.0 if b[0] < a[0] else (.9 if abs(b[1] - a[1]) > .01 else .72)))


def arco(m, cx, ys, w, g, r, sal=.35, n=11, mat='roja', faltan=.0, y0=None, fuera=True, Rf=RE, cz=CZ, q=R, vale=None, blanco=False, tapas=True):
    """Dovelas rojas alrededor de un arco, con las que se han caído"""
    s = 1 if fuera else -1; f = lambda d, a, h: en(r + s * h, cx + d * math.cos(a), ys + d * math.sin(a), Rf, cz); Q = lambda c, *p: m.quad(*(p if fuera else p[::-1]), mt, c)
    for k in range(n):
        if q.random() < faltan or (vale is not None and not vale(cx + (w + g / 2) * math.cos(math.pi * (k + .5) / n), ys + (w + g / 2) * math.sin(math.pi * (k + .5) / n))): continue
        mt = 'sillar' if blanco and k % 2 else mat; a0, a1 = math.pi * k / n, math.pi * (k + 1) / n; G = g * q.uniform(.85, 1.15); c = np.array(RJ) * q.uniform(.78, 1.05); Q(c, f(w, a0, sal), f(w + G, a0, sal), f(w + G, a1, sal), f(w, a1, sal)); Q(c * .8, f(w + G, a0, sal), f(w + G, a0, 0), f(w + G, a1, 0), f(w + G, a1, sal)); Q(c * .75, f(w, a1, sal), f(w, a1, -.7), f(w, a0, -.7), f(w, a0, sal))
        for a, inv in ((a0, 0), (a1, 1)) if tapas else (): p = (f(w, a, sal), f(w, a, 0), f(w + G, a, 0), f(w + G, a, sal)); Q(c * .8, *(p if not inv else p[::-1]))
    if y0 is not None:
        mt = mat
        for l in (-1, 1):
            y = y0
            while y < ys - .5:
                h = min(q.uniform(1.6, 3.2), ys - y); G = g * q.uniform(.7, 1.25)
                if q.random() >= faltan and (vale is None or vale(cx + l * (w + g / 2), y + h / 2)):
                    P = lambda u, v, d: en(r + s * d, cx + l * u, v, Rf, cz); c = np.array(RJ) * q.uniform(.78, 1.05); J = lambda c_, *p: Q(c_, *(p if l > 0 else p[::-1])); J(c, P(w, y, sal), P(w + G, y, sal), P(w + G, y + h, sal), P(w, y + h, sal)); J(c * .8, P(w + G, y, sal), P(w + G, y, 0), P(w + G, y + h, 0), P(w + G, y + h, sal)); J(c * .75, P(w, y, -.7), P(w, y, sal), P(w, y + h, sal), P(w, y + h, -.7)); J(c * .9, P(w, y + h, sal), P(w + G, y + h, sal), P(w + G, y + h, 0), P(w, y + h, 0))
                y += h


# ------------------------------------------------------------ cómo se rompe la piedra
def mancha(cx, cy, rx, ry, q=R, amp=.20, n=44):
    a = np.linspace(0, math.tau, n, endpoint=False); f = q.uniform(0, 6.28, 5); k = 1 + amp * sum(np.sin((j + 2) * a + f[j]) / (1 + j * .35) for j in range(5)); return Polygon(np.stack([cx + rx * k * np.cos(a), cy + ry * k * np.sin(a)], 1)).buffer(0)


def dientes(po, h, w, q=R):
    """Pasa una mancha a hiladas: el borde queda en dientes, como un muro que se ha caído"""
    if po.is_empty: return po
    x0, y0, x1, y1 = po.bounds; shapely.prepare(po); L = []
    for j in range(math.floor(y0 / h), math.ceil(y1 / h)):
        d = (j % 2) * w / 2 + q.uniform(-.18, .18) * w; xs = np.arange(math.floor((x0 - d) / w), math.ceil((x1 - d) / w)) * w + d; ok = shapely.contains_xy(po, xs + w / 2, np.full(len(xs), (j + .5) * h)); i = 0
        while i < len(xs):
            if ok[i]: k = i; i = next((t for t in range(i, len(xs)) if not ok[t]), len(xs)); L.append(box(xs[k], j * h, xs[i - 1] + w, (j + 1) * h + 1e-4))
            else: i += 1
    return unary_union(L).buffer(0)


def escalones(f, s0, s1, y0, w, h, q=R):
    """Muro de y0 hasta un remate roto: columnas de sillares de alto desigual que siguen a f(s)"""
    P = [(s1, y0), (s0, y0)]; s = s0; P2 = []
    while s < s1 - .01: e = min(s + q.uniform(*w), s1); e = s1 if s1 - e < w[0] * .5 else e; y = max(y0 + h, round((float(f((s + e) / 2)) + q.uniform(-1, 1) * h) / h) * h); P2 += [(s, y), (e, y)]; s = e
    return Polygon(P + P2).buffer(0)


def vano(cx, w, y0, ys, n=12):
    """Hueco con arco de medio punto: media anchura w, de y0 al arranque ys"""
    return Polygon([(cx - w, y0), (cx + w, y0)] + [(cx + w * math.cos(a), ys + w * math.sin(a)) for a in np.linspace(0, math.pi, n + 1)])


def dovelas(m, o, ux, uy, cx, w, ys, g=1.4, sal=.3, n=11, mat='roja', y0=None):
    """Aro de piedra roja alrededor de un arco; con y0 baja también por las jambas"""
    o, ux, uy = np.asarray(o, float), np.asarray(ux, float), np.asarray(uy, float); nn = np.cross(ux, uy); f = lambda r, a, s: o + ux * (cx + r * math.cos(a)) + uy * (ys + r * math.sin(a)) + nn * s
    for k in range(n):
        a0, a1 = math.pi * k / n, math.pi * (k + 1) / n; e = .22 * g if k == n // 2 else 0; c = np.array(RJ) * (1.04 if k % 2 else .88); m.quad(f(w, a0, sal), f(w + g + e, a0, sal), f(w + g + e, a1, sal), f(w, a1, sal), mat, c); m.quad(f(w + g + e, a0, sal), f(w + g + e, a0, 0), f(w + g + e, a1, 0), f(w + g + e, a1, sal), mat, c * .8)
        m.quad(f(w, a1, sal), f(w, a1, -.6), f(w, a0, -.6), f(w, a0, sal), mat, c * .8)
    if y0 is not None:
        for s in (-1, 1):
            q = lambda u, y, d: o + ux * (cx + s * u) + uy * y + nn * d; a = [q(w, y0, sal), q(w + g, y0, sal), q(w + g, ys, sal), q(w, ys, sal)]; m.quad(*(a if s > 0 else a[::-1]), mat, RJ)
            for u, d0, d1 in ((w + g, sal, 0), (w, -.6, sal)): a = [q(u, y0, d0), q(u, y0, d1), q(u, ys, d1), q(u, ys, d0)]; m.quad(*(a if s > 0 else a[::-1]), mat, np.array(RJ) * .82)


def columna(m, x, z, r, h, y0=Y0, rota=False, lados=9, mat='sillar', q=R, basa=True, lejos=False):
    """Columna altísima de tambores; rota = tronchada"""
    if basa: m.caja(x - r * 1.7, x + r * 1.7, y0 - 3, y0 + r * .8, z - r * 1.7, z + r * 1.7, 'roja', RJ, 'a'); m.torno([(r * 1.5, r * .8), (r * 1.5, r * 1.15), (r * 1.08, r * 1.7)], (x, y0, z), lados, mat, B)
    b = r * 1.7 if basa else -4.0; t = h if rota else h - r * 2.4; n = 2 if lejos else max(2, int((t - b) / 7)); ys = np.linspace(b, t, n + 1); pf, c = [], []
    for k, y in enumerate(ys): f = 1.0 - .10 * k / n; c0 = np.array(B) * q.uniform(.86, 1.04); pf += [(r * f, y)]; c += [c0]
    m.torno(pf, (x, y0, z), lados, mat, np.array(c), giro=q.uniform(0, 1))
    if rota:
        a = np.linspace(0, math.tau, lados + 1); hh = q.uniform(-.5, 1.6, lados + 1) * r; hh[-1] = hh[0]; f = r * .91; P = [V3(x + f * math.cos(t_), y0 + t + d, z + f * math.sin(t_)) for t_, d in zip(a, hh)]; Q = [V3(x + f * math.cos(t_), y0 + t - .1, z + f * math.sin(t_)) for t_ in a]; c = V3(x, y0 + t + r * .15, z)
        for i in range(lados): m.quad(Q[i + 1], Q[i], P[i], P[i + 1], mat, B); m.tris([[P[i + 1], P[i], c]], 'roja', (.8, .75, .72))
    else: m.torno([(r * .92, t), (r * 1.1, t + r * .3), (r * .98, t + r * .5), (r * 1.6, h - r * .7)], (x, y0, z), lados, mat, B, liso=False); m.caja(x - r * 1.6, x + r * 1.6, y0 + h - r * .7, y0 + h, z - r * 1.6, z + r * 1.6, 'roja', RJ, 'r')
    for y in (h * .33, h * .66):
        if y < t - 2 and q.random() < .7 and not lejos: m.torno([(r * .9, y - .55), (r * 1.12, y - .4), (r * 1.12, y + .4), (r * .88, y + .55)], (x, y0, z), lados, 'roja', RJ, liso=False)


def tumbada(m, p, r, L, a, b=.05, mat='sillar'):
    """Trozo de columna caído"""
    s = Malla(); s.torno([(0, 0), (r, .1), (r, L / 2), (r * .97, L - .1), (0, L)], (0, 0, 0), 10, mat, B); c, d = math.cos(math.pi / 2 - b), math.sin(math.pi / 2 - b); m.une(s, giro_y(a) @ np.array([[1, 0, 0], [0, c, -d], [0, d, c]]), p)


def bloque(m, p, w, h, d, mat='ladrillo', giro=None):
    """Sillar suelto, desportillado y girado"""
    q = Malla(); X = [np.array([U(.8, 1.05) * sx * w / 2, U(.8, 1.05) * sy * h / 2, U(.8, 1.05) * sz * d / 2]) for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)]; I = lambda a, b, c: X[a * 4 + b * 2 + c]
    for f in ((I(1, 0, 1), I(1, 0, 0), I(1, 1, 0), I(1, 1, 1)), (I(0, 0, 0), I(0, 0, 1), I(0, 1, 1), I(0, 1, 0)), (I(0, 1, 1), I(1, 1, 1), I(1, 1, 0), I(0, 1, 0)), (I(0, 0, 0), I(1, 0, 0), I(1, 0, 1), I(0, 0, 1)), (I(0, 0, 1), I(1, 0, 1), I(1, 1, 1), I(0, 1, 1)), (I(1, 0, 0), I(0, 0, 0), I(0, 1, 0), I(1, 1, 0))): q.quad(*f, mat, np.array(B if mat != 'roja' else RJ) * U(.86, 1.04))
    a, b = (U(0, 6.3), U(-.5, .5)) if giro is None else giro; m.une(q, giro_y(a) @ np.array([[1, 0, 0], [0, math.cos(b), -math.sin(b)], [0, math.sin(b), math.cos(b)]]), p)


# ------------------------------------------------------------ fuera
def tablero(m, z0, z1, paso=6.0, borde=1.3):
    """Calzada de losas con bordillo rojo y pretil a trozos"""
    zs = cortes(z0, z1, 6.6)
    for a, b in zip(zs[:-1], zs[1:]):
        for u0, u1 in ((-1, -.5), (-.5, 0), (0, .5), (.5, 1)): q = [V3(ancho(a) * u0, suelo(a) + .08, a), V3(ancho(b) * u0, suelo(b) + .08, b), V3(ancho(b) * u1, suelo(b) + .08, b), V3(ancho(a) * u1, suelo(a) + .08, a)]; m.quad(*q, 'losa', np.array(B) * U(.84, .92), uv=uvl(q, (a + b) / 2))
        for s in (-1, 1): f = lambda z, d, y: V3(s * (ancho(z) + d), suelo(z) + y, z); q = [f(a, 0, .08), f(b, 0, .08), f(b, borde, .3), f(a, borde, .3)]; m.quad(*(q if s < 0 else q)[::(1 if s > 0 else -1)], 'roja', RJ)


def pretil(m, z0, z1, borde=1.3, sueltos=.70, largo=(2.2, 7)):
    for s in (-1, 1):
        z = z0
        while z < z1 - 3:
            L = min(U(*largo), z1 - z); f = R.random(); h = 1.5 if f < .42 else (U(.25, 1.35)); x = s * (ancho(z + L / 2) + borde * .55); y = suelo(z + L / 2)
            m.caja(*sorted((x - .35, x + .35)), y - .3, y + h, z, z + L, 'sillar', np.array(B) * U(.82, 1.03), 'a'); h > 1.4 and R.random() < .7 and m.caja(*sorted((x - .55, x + .55)), y + h, y + h + .35, z + .1, z + L - .1, 'roja', RJ)
            if f > sueltos: [bloque(m, V3(x + s * U(-.6, .5), y + .3, z + U(0, L)), U(.5, 1.5), U(.4, 1.1), U(.6, 1.8), 'roja' if R.random() < .3 else 'ladrillo') for _ in range(3)]
            z += L
            if R.random() < .16: columna(m, x, z, .8, U(3, 9), y, True, 8)


def viaducto(m, z0, z1, paso=25.0, borde=1.3):
    tablero(m, z0, z1); pretil(m, z0 + 4, z1 - 2); n = round((z1 - z0) / paso); p = (z1 - z0) / n; zs = np.linspace(z0, z1, 2 * n + 1); W = 14 + borde
    for s in (-1, 1):
        o, ux, uy = V3(s * W, 0, 0), V3(0, 0, -s), V3(0, 1, 0); tr = lambda z: -s * z; cont = [(tr(z0), FON), (tr(z1), FON)] + [(tr(z), float(suelo(z)) + .3) for z in zs[::-1]]; po = Polygon(cont).buffer(0); hu = []
        for k in range(n): c = tr(z0 + (k + .5) * p); w = p * .5 - 3.2; hu += [(c, w, FON - 1, -54.0), (c, w, -39.0, float(suelo(z0 + (k + .5) * p)) - 4.6 - w)]
        po = po.difference(unary_union([vano(*h) for h in hu])); m.panel(po, o, ux, uy, 'sillar', B, fondo=2 * W if s > 0 else 0, mat_f='ladrillo', col_f=(.80, .76, .74))
        for h in hu: dovelas(m, o, ux, uy, h[0], h[1], h[3], 1.5, .35, 11)
        for z in np.linspace(z0, z1, n + 1):       # contrafuertes con franja roja
            for y0, y1, g, sl in ((FON, -40, 2.5, 1.7), (-40, float(suelo(z)) - .4, 2.0, 1.0)): m.caja(*sorted((s * W, s * (W + sl))), y0, y1, z - g, z + g, 'ladrillo', B, 'a'); m.caja(*sorted((s * W, s * (W + sl + .5))), y1 - 1.0, y1 + .2, z - g - .5, z + g + .5, 'roja', RJ)
        q = [V3(s * (W + .4), -40.5, z0), V3(s * (W + .4), -40.5, z1), V3(s * (W + .4), -39.2, z1), V3(s * (W + .4), -39.2, z0)]; m.quad(*(q if s < 0 else q[::-1]), 'roja', RJ)


def ruina(m, x, z0, z1, alto, sem):
    """Acueducto roto en paralelo: arcos que se van quedando sin arco"""
    g = np.random.default_rng(sem); p = 21.0; n = int((z1 - z0) / p); s = 1 if x > 0 else -1; zz = np.linspace(z0, z1, n * 3 + 1); top = alto - np.abs(np.interp(zz, np.linspace(z0, z1, n + 1), g.uniform(0, 24, n + 1))) - g.uniform(0, 4, len(zz)); po = Polygon([(z0, FON), (z1, FON)] + list(zip(zz, top))[::-1]).buffer(0); hu = [vano(z0 + (k + .5) * p, p * .5 - 2.6, FON - 1, alto - 12 - p * .5, 8) for k in range(n)]; po = po.difference(unary_union(hu)); gr = 5.0
    for lado in (-1, 1): o = V3(x + lado * gr / 2, 0, 0); q = Polygon([(-lado * a, b) for a, b in po.exterior.coords]) if po.geom_type == 'Polygon' else unary_union([Polygon([(-lado * a, b) for a, b in h.exterior.coords]) for h in po.geoms]); m.panel(q, o, V3(0, 0, -lado), V3(0, 1, 0), 'sillar', np.array(B) * .97, fondo=gr if lado > 0 else 0, col_f=(.82, .77, .74), exterior=True)
    for k in range(n):
        c = z0 + (k + .5) * p
        if np.interp(c, zz, top) > alto - 8:
            for lado in (-1, 1): dovelas(m, V3(x + lado * gr / 2, 0, 0), V3(0, 0, -lado), V3(0, 1, 0), -lado * c, p * .5 - 2.6, alto - 12 - p * .5, 1.3, .3, 9)


# ------------------------------------------------------------ plano de la fachada (lo comparten la piel de fuera y el casco de dentro)
G = np.random.default_rng(77)
AE = math.asin(130 / 170.0) - .012; BAY0 = AE * RE          # por aquí entra la ruta (cruza el muro en diagonal)
AS = math.pi - AE                                            # y por aquí sale, arriba
S0, S1 = BAY0 - WB / 2, BAY0 - WB / 2 + math.tau * RE        # la fachada desenrollada: s = ángulo × radio de fuera
def rel(a): return (np.asarray(a, float) - A0) % math.tau
def zt_de(a, k=0): return pl.Z_GIRO + rel(a) * pl.RT + k * pl.LAZO / 2
def yk(a, k=0): return suelo(zt_de(a, k))                    # altura de la rampa en ese ángulo y esa vuelta
def cima(s):
    a = np.asarray(s, float) / RE; q = rel(a); n = 11 * np.sin(a * 11 + 1) + 9 * np.sin(a * 19 + 2.1) + 6 * np.sin(a * 37); alta = 628 + 66 * np.cos(a - 4.0) + n
    for c, w, d in ((3.15, .17, 120), (4.75, .15, 95), (5.35, .16, 150)): alta = alta - d * np.exp(-np.abs(((a - c + math.pi) % math.tau - math.pi) / w) ** 2.6)
    fin = yk(a, 1) + 26 + 1.7 * n; sal = 474 + n * .7        # la última media vuelta va casi al aire, y la salida, abierta
    m = np.clip((q - 3.7) / 1.0, 0, 1); m = m * m * (3 - 2 * m); r = alta * (1 - m) + fin * m; t = np.where(q < 3, np.clip((1.9 - q) / .55, 0, 1), np.clip((q - 5.85) / .3, 0, 1)); t = t * t * (3 - 2 * t); return r * (1 - t) + sal * t
def _s(a): return S0 + (a * RE - S0) % (math.tau * RE)
def _sz(s): return A0 + s / pl.RT                            # ángulo a "s" metros de rampa
GRANDES = [(_s(_sz(540)), float(suelo(pl.Z_GIRO + 540)) + 25, 92, 34), (_s(_sz(1170)), float(suelo(pl.Z_GIRO + 1170)) + 26, 84, 36)]      # aquí falta el muro entero: se corre asomado al desierto
BRECHAS = [dientes(mancha(s, y, rx, ry, G), 5.0, 8.0, G) for s, y, rx, ry in GRANDES + [(_s(a), y, rx, ry) for a, y, rx, ry in ((.30, 130, 17, 30), (.62, 330, 19, 40), (1.75, 210, 16, 27), (2.65, 96, 18, 26), (3.0, 420, 22, 44), (3.7, 120, 20, 34), (4.4, 505, 24, 40), (5.05, 300, 21, 46), (5.9, 420, 20, 36), (1.2, 118, 12, 18), (2.2, 372, 20, 30))]]
BG = unary_union(BRECHAS[:2]).buffer(0)
NIV0 = pl.PISO / 4
def fila(c, j): return float(yk(c / RE)) + 7 + NIV0 * j      # las filas de huecos suben en espiral con la rampa
def puerta(r, extra=0.0):
    """El boquete de entrada, visto en el radio r: la ruta cruza el muro en diagonal, así que el hueco se corre de sitio con el grueso"""
    g = np.random.default_rng(4); D = unary_union([vano(0, 17.4 + extra, Y0, 34.0, 16), dientes(mancha(9, 50, 14, 11, g), 2.6, 4.2, g), dientes(mancha(-17, 30, 5, 9, g), 2.6, 4.2, g)]).buffer(0); return D
def por_x(D, r): return np.array([[RE * math.asin(min(.9999, (CX - x) / r)), y] for x, y in np.array(D.exterior.coords)])
PU_F, PU_D = Polygon(por_x(puerta(0), RE)), Polygon(por_x(puerta(0), RI)); PORTAL = unary_union([vano(BAY0 + 1.5, 32, Y0, 54, 18), dientes(mancha(BAY0 + 24, 72, 9, 12, G), 3, 5, G)]).buffer(0)
REC = [[PORTAL, RE - 4.5, Polygon(por_x(puerta(0), RE - 4.5)), 'portal', BAY0 + 1.5, -9, None]]           # [hueco, radio del fondo, lo que atraviesa el muro (o None), clase, centro, fila, datos]
for i in range(NB):
    c = BAY0 + i * WB
    if i: la = unary_union([vano(c + d, 2.3, 17, 46 - abs(d) * .5, 6) for d in (-7.6, 0, 7.6)]) if i in (1, NB - 1, 2, NB - 2) else None; REC.append([vano(c, 14.0, -112, 44, 12), RE - 5.5, la, 'ciego', c, -9, None])
    for j in range(-4, 10):
        y = fila(c, j)
        if y < 66 or (i == 0 and y < 96) or (i in (0,) and j % 4 == 0 and y < 110): continue
        if y + 46 > cima(c) - 5: break
        t = G.random(); q = G.random(); pasa = G.random() < .30; gal = j % 4 == 0
        if gal:          # a la altura de la rampa: ventanales abiertos
            if t < .5: po = unary_union([vano(c + d, 2.9, y + 1, y + 29 - abs(d) * .45, 7) for d in (-9.4, 0, 9.4)]); REC.append([po, 162.0, po.buffer(-.25), 'rendijas', c, j, None])
            elif t < .78: po = vano(c, 11.0, y + 1, y + 21, 12); REC.append([po, 162.0, po.buffer(-.25), 'arco', c, j, y + 21])
            else: po = box(c - 16.5, y + 1, c + 16.5, y + 34); REC.append([po, 162.0, box(c - 14, y + 2, c + 14, y + 32), 'columnas', c, j, (16.5, y + 1, 33, 6)])
        elif t < .50: w, h = G.uniform(15, 18), G.uniform(33, 45); n = int(G.integers(5, 8)); po = box(c - w, y, c + w, y + h); REC.append([po, 162.0, box(c - w + 3, y + 1.5, c + w - 3, y + h - 3) if pasa else None, 'columnas', c, j, (w, y, h, n)])
        elif t < .72: n = int(G.integers(3, 6)); h = G.uniform(24, 40); po = unary_union([vano(c + (k - (n - 1) / 2) * 6.6, 1.5, y + 2 + G.uniform(0, 5), y + h, 6) for k in range(n)]); REC.append([po, 162.0, po.buffer(-.2) if q < .4 else None, 'rendijas', c, j, None])
        elif t < .88: po = unary_union([vano(c + (k - 1) * 12.2, 4.3, y + 2, y + 24, 9) for k in range(3)]); REC.append([po, 163.0, po.buffer(-.3) if pasa else None, 'arcos', c, j, y + 24])
TODO_REC = unary_union([r[0] for r in REC]); BR = unary_union(BRECHAS).buffer(0); PASOS = unary_union([r[2] for r in REC[1:] if r[2] is not None]).buffer(0)
NUCLEO = escalones(cima, S0, S1, -116, (5, 9), 4.0, G)
PIEL0 = escalones(lambda s: cima(s) - 8 - 16 * (.5 + .5 * math.sin(s * .071 + 1)) * (.5 + .5 * math.sin(s * .023)), S0, S1, -116, (4, 8), 4.0, G)
PARCHES = unary_union([dientes(mancha(G.uniform(S0 + 12, S1 - 12), y, G.uniform(8, 22), G.uniform(8, 27), G), 4.0, 7.0, G) for y in G.uniform(-20, 640, 96)] + [dientes(b.buffer(7), 4.0, 7.0, G) for b in BRECHAS]).buffer(0)


def piel(m):
    """Lo que se ve de la torre desde fuera"""
    H = unary_union([TODO_REC, BR]).buffer(0); A = PIEL0.difference(unary_union([H, PARCHES])); curvo(m, A, RE, 'sil_g'); base = lambda a, b: max(a[1], b[1]) < -115 or abs(a[0] - S0) + abs(b[0] - S0) < .02 or abs(a[0] - S1) + abs(b[0] - S1) < .02; SU = -115; RB = 161.0
    canto(m, PARCHES.intersection(PIEL0).difference(H), RE, RE - 2.2, 'sillar', (.84, .81, .77), hueco=True); canto(m, PIEL0, RE, RE - 2.2, 'sillar', sin=base)
    vis = unary_union([PARCHES.buffer(4, join_style=2).simplify(5.0).buffer(1), NUCLEO.difference(PIEL0.buffer(-1.5))]).buffer(0); curvo(m, NUCLEO.intersection(vis).difference(H), RE - 2.2, 'roja_g', (.86, .83, .80)); canto(m, NUCLEO, RE - 2.2, RB, 'roja', (.85, .80, .77), sin=base); canto(m, BR.intersection(NUCLEO), RE, RB, 'sil_g', (.92, .88, .84), hueco=True)
    for po, rb, pasa, cl, c, k, dt in REC:
        h = po.difference(BR).intersection(NUCLEO)
        if h.is_empty: continue
        canto(m, h, RE, rb, 'sillar', (.80, .76, .73) if cl in ('ciego', 'portal') else (.62, .57, .55), hueco=True, sin=lambda a, b: max(a[1], b[1]) < SU); fo = h if pasa is None else h.difference(pasa)
        curvo(m, fo, rb, 'sil_g' if cl in ('ciego', 'portal') else 'roja_g', (.86, .82, .78) if cl in ('ciego', 'portal') else OSC)
        if pasa is None and cl in ('columnas', 'arcos') and R.random() < .62 and not BR.intersects(po):          # hogueras y candiles que se ven de noche
            y0 = po.bounds[1]; [curvo(m, vano(c + d, 2.6, y0 + 1.2, y0 + U(7, 13), 5), rb + .3, 'ventana', (1, 1, 1)) for d in ((-8, 8) if R.random() < .5 else (0, -9))]
        if pasa is not None and cl != 'portal': canto(m, pasa.intersection(h), rb, RB, 'ladrillo', (.7, .65, .62), hueco=True)
        fuera_br = lambda s, y: not shapely.contains_xy(BR, s, y) and shapely.contains_xy(PIEL0, s, y)
        if cl == 'portal': arco(m, c, 54, 32, 3.6, RE, .8, 29, 'roja', .16, Y0, vale=lambda s, y, po=po: fuera_br(s, y) and not shapely.contains_xy(po, s, y), blanco=True); arco(m, c - .5, 34, 26.6, 2.8, rb, .5, 25, 'roja', .12, Y0, vale=lambda s, y, p=pasa: not shapely.contains_xy(p, s, y), blanco=True)
        elif cl == 'ciego': arco(m, c, 44, 14.0, 2.0, RE, .5, 13, 'roja', .28, None, vale=fuera_br, blanco=True, tapas=False)
        elif cl == 'arcos': [arco(m, c + (j - 1) * 12.2, dt, 4.3, 1.5, RE, .4, 7, 'roja', .25, vale=fuera_br, tapas=False) for j in range(3)]
        elif cl == 'arco': arco(m, c, dt, 11.0, 2.2, RE, .6, 13, 'roja', .2, None, vale=fuera_br, blanco=True, tapas=False)
        elif cl == 'columnas':
            w, y, a, n = dt; r = min(1.25, w / n * .42)
            for j in range(n):
                s = c - w + 2 * w * (j + .5) / n; rota = R.random() < .20
                if not fuera_br(s, y + a / 2): continue
                for y0, y1 in (((0, a),) if not rota else ((0, a * U(.15, .6)),) + (((a * U(.75, .92), a),) if R.random() < .5 else ())): m.torno([(r * (1.45 if y0 == 0 else .8), y0), (r, y0 + 1.6), (r * .94, y1 - 1.6), (r * (1.5 if y1 == a else .7), y1)], en(RE - 2.6, s, y), 6, 'sil_g', np.array(B) * U(.94, 1.04))
            for yy in (a * U(.28, .45), a * U(.6, .8))[:1 + (R.random() < .6)]:
                a0, a1 = sorted((U(-w, 0), U(0, w))) if R.random() < .45 else (-w, w); p = box(c + a0, y + yy, c + a1, y + yy + 1.5); curvo(m, p, RE - 2.2, 'roja_g'); canto(m, p, RE - 2.2, RE - 4.2, 'roja_g', (.75, .7, .68))
        if k % 4 == 0 and k > -9 or cl == 'columnas':          # repisa roja debajo de cada hueco
            y = po.bounds[1]; p = box(po.bounds[0] - 1.4, y - 2.2, po.bounds[2] + 1.4, y).difference(BR).intersection(PIEL0); curvo(m, p, RE + 1.6, 'roja_g'); canto(m, p, RE + 1.6, RE - .2, 'roja_g', (.8, .76, .74))
    # pilastras: anchas y lisas, cada una rota a su altura
    for i in range(NB):
        s = S0 + i * WB + (.02 if i == 0 else 0); t = min(float(cima(s - 6)), float(cima(s + 6))); f = R.random(); top = t - U(2, 40) if f > .25 else U(.5, .85) * t; w = U(5.2, 6.8); tr = [(-116, top)]
        if R.random() < .42: a = U(150, top - 60) if top > 230 else 160; b = a + U(14, 44); tr = [(-116, a), (b, top)] if b < top - 20 else tr
        P = unary_union([escalones(lambda q, b=b: b, s - w, s + w, a, (1.6, 3.4), 3.0) if a < 0 else Polygon([(s - w, a + U(0, 9)), (s - w * .3, a + U(-4, 5)), (s + w * .3, a + U(-2, 8)), (s + w, a + U(0, 9)), (s + w, b), (s - w, b)]).buffer(0) for a, b in tr]); aguanta = any(abs(((s - g[0]) + math.pi * RE) % (math.tau * RE) - math.pi * RE) < g[2] + 4 for g in GRANDES) and i % 2 == 0; P = P.difference(unary_union(BRECHAS[2:]) if aguanta else BR).difference(PORTAL); mord = unary_union([dientes(mancha(s + R.choice((-1, 1)) * w, U(20, max(60, top - 20)), U(2, 5), U(5, 14)), 2.6, 2.6) for _ in range(5)]); P = P.difference(mord).buffer(0); curvo(m, P, RE + 4.6, 'sil_g', np.array(B) * U(.96, 1.05)); canto(m, P, RE + 4.6, RE - 2.0, 'sil_g', (.86, .83, .80), sin=lambda a, b: max(a[1], b[1]) < SU)
        if aguanta: curvo(m, P.intersection(BG.buffer(4)), RE - 2.0, 'sil_g', (.8, .77, .74), False)          # la que cruza la brecha también se ve por detrás
        for y in [8, 60] + [fila(s, j) - 9 for j in range(-4, 10)]:
            if R.random() < .24 or y < 5 or 8 < y < 50: continue
            p = box(s - w - .8, y, s + w + .8, y + U(2.4, 4.0)).intersection(P.buffer(.9)); curvo(m, p, RE + 5.6, 'roja_g'); canto(m, p, RE + 5.6, RE + 4.4, 'roja_g', (.76, .72, .70))
    # cornisa roja que sube en espiral, escalón a escalón y con trozos caídos
    for i in range(NB):
        for j in range(-4, 10):
            y = fila(BAY0 + i * WB, j) - 10
            if R.random() < .34 or y < 62: continue
            a, b = sorted((U(-.5, -.1), U(.1, .5))) if R.random() < .4 else (-.5, .5); p = box(BAY0 + (i + a) * WB, y, BAY0 + (i + b) * WB, y + 2.6).difference(H).intersection(PIEL0); curvo(m, p, RE + 1.5, 'roja_g'); canto(m, p, RE + 1.5, RE - .2, 'roja_g', (.74, .70, .68))
    pf = [(222, -118), (206, -76), (192, -40), (181, -14), (171.0, 4.0)]; an = 90; X = np.array([[V3(CX - (r + 6 * (ruido3(V3(math.cos(t) * 9, math.sin(t) * 9, y * .05), 1.0) - .5)) * math.sin(t), y + (5 * (ruido3(V3(math.cos(t) * 14, 3, math.sin(t) * 14), 1.0) - .6) if 0 < k < 4 else 0), CZ - (r + 6 * (ruido3(V3(math.cos(t) * 9, math.sin(t) * 9, y * .05), 1.0) - .5)) * math.cos(t)) for t in np.linspace(0, math.tau, an + 1)] for k, (r, y) in enumerate(pf)]); m.rejilla(X, 'auto', None, B, 'sil_g', dentro=False)


def acueducto(m, z0, z1, tramo=61.0, borde=1.3):
    """Bajada: del borde de la torre rota al desierto, sobre arcos colosales de varios pisos (z = recorrido)"""
    tablero(m, z0, z1); pretil(m, z0 + 1, z1 - 2, sueltos=.93, largo=(5, 13)); W = 14 + borde; n = round((z1 - z0) / tramo); p = (z1 - z0) / n; zs = np.linspace(z0, z1, 3 * n + 1); g = np.random.default_rng(12); PI = 62.0
    def suelo_t(z): Z = z - pl.LAZO; d = abs(Z - CZ); d = math.hypot(CX, d); return FON - 4 if d < 262 else (-4.0 if d > 284 else FON * (284 - d) / 22 - 4)
    for s in (-1, 1):
        o, ux, uy = V3(s * W, 0, 0), V3(0, 0, -s), V3(0, 1, 0); tr = lambda z: -s * z; po = Polygon([(tr(z), suelo_t(z)) for z in zs] + [(tr(z), float(suelo(z)) + .3) for z in zs[::-1]]).buffer(0); hu, dv = [], []
        for k in range(n):
            a, b = z0 + k * p, z0 + (k + 1) * p; c = (a + b) / 2; y = min(float(suelo(a)), float(suelo(b))) - 4.5; w = p * .5 - 4.6; f = min(suelo_t(a), suelo_t(b)); hu.append((tr(c), w, max(f - 1, math.floor((y - w - 14) / PI) * PI + 3) if y - w - 14 > f + 20 else f - 1, y - w)); dv.append(hu[-1] + (1,)) if y - w > f + 6 else hu.pop(); t = math.floor((y - w - 14) / PI) * PI
            while t > f + 26 and y - w - 14 > f + 20: hu.append((tr(c), w, t - PI + 3 if t - PI > f + 26 else f - 1, t - w - 4)); dv.append(hu[-1] + (0,)); t -= PI
        rotos = unary_union([dientes(Polygon([(-s * a * q, b) for q in (1,) for a, b in np.array(mancha(z, y, 9, 13, np.random.default_rng(int(z))).exterior.coords)]), 4, 6, np.random.default_rng(3)) for z, y in ((z0 + 235, 270), (z0 + 520, 150), (z0 + 760, 60))])
        po = po.difference(unary_union([vano(*h) for h in hu] + [rotos])); m.panel(po, o, ux, uy, 'sil_g', B, fondo=2 * W if s > 0 else 0, mat_f='sil_g', col_f=(.78, .74, .71))
        for h in dv: h[4] and dovelas(m, o, ux, uy, h[0], h[1], h[3], 1.9, .4, 9)
        for k in range(n + 1):
            z = z0 + k * p; y1 = float(suelo(z)) - .4; y = suelo_t(z); m.caja(*sorted((s * W, s * (W + 2.2))), y, y1, z - 2.6, z + 2.6, 'sil_g', B, 'a'); t = PI * math.ceil((y + 8) / PI)
            while t < y1 - 8: m.caja(*sorted((s * W, s * (W + 2.9))), t - 1.4, t + 1.2, z - 3.3, z + 3.3, 'roja_g', RJ); t += PI
        for t in np.arange(-62, 500, PI):          # imposta roja de cada piso
            for a, b in zip(zs[:-1], zs[1:]):
                if min(suelo(a), suelo(b)) > t + 9 and max(suelo_t(a), suelo_t(b)) < t - 4 and g.random() < .8: q = [V3(s * (W + .5), t - .9, a), V3(s * (W + .5), t - .9, b), V3(s * (W + .5), t + .8, b), V3(s * (W + .5), t + .8, a)]; m.quad(*(q if s < 0 else q[::-1]), 'roja_g', RJ)


def fuera():
    v, m = Malla(), Malla(); viaducto(v, -8.0, pl.ZF + 26)
    v.marco = (np.eye(3), V3(0, 0, -pl.LAZO)); acueducto(v, pl.ZS - 6, pl.ZV + 5); v.marco = None
    for z, d in ((-12.0, 0.0), (pl.ZV + 11, -pl.LAZO)):       # restos de una columnata en cada orilla
        z += d
        for s, h, ro in ((-1, 26, False), (1, 13, True)): columna(v, s * 23, z, 1.8, h, .3, ro)
        for s, h in ((1, 21), (-1, 7)): columna(v, s * 32, z + 9 * (1 if z > 0 else -1), 1.8, h, .3, True)
        tumbada(v, V3(33, 2.0, z - 4), 2.1, 11, .4); tumbada(v, V3(-41, 2.0, z + 3), 2.1, 8, 2.0)
    for x, z0, z1, a, k in ((56, 4, 130, 4, 1), (-62, 20, 230, 15, 2), (-112, 64, 210, 27, 5)): ruina(v, x, z0, z1, a, k)
    piel(m); return v, m


def brumas():
    m = Malla()
    for y, k in ((-52, .6), (-80, .95)):
        for x in range(-6, 7):
            for z in range(-1, 6): q = [V3(CX + x * 60 - 30, y, z * 130 - 10), V3(CX + x * 60 - 30, y, z * 130 + 120), V3(CX + x * 60 + 30, y, z * 130 + 120), V3(CX + x * 60 + 30, y, z * 130 - 10)]; m.quad(*q, 'bruma', (k, k, k), uv=[(v[0] / 170 + y * .1, v[2] / 170) for v in q])
    for k in range(26):          # nubes enganchadas en la torre: a esa altura las atraviesas
        t = k * math.tau / 13 + U(-.15, .15); r_ = U(196, 260); x, z = CX + math.cos(t) * r_, CZ + math.sin(t) * r_; y = U(215, 330) if k < 13 else U(370, 520); w, h = U(80, 150), U(22, 44)
        if abs(x) < 60 and z > CZ and y > 330: continue
        q = [V3(x + w, y - h, z), V3(x - w, y - h, z), V3(x - w, y + h, z), V3(x + w, y + h, z)]; m.quad(*q, 'nube', (1, 1, 1), uv=[(0, 1), (1, 1), (1, 0), (0, 0)])
    return m


# ------------------------------------------------------------ dentro
_ofs = np.random.default_rng(8).random(900)
def uvl(q, z): d = _ofs[int(math.floor(z / 6.6)) % 900]; return [(v[0] / 6.6 + d, v[2] / 6.6) for v in q]          # cada fila de losas, corrida al azar: así no se ve el dibujo repetido
def cortes(z0, z1, p=2.2): k = [k * p for k in range(math.ceil(z0 / p + .15), math.floor(z1 / p - .15) + 1)]; return [z0] + k + [z1]


def suelo_losa(m, x0, x1, z0, z1, paso=3.0, dy=.08, mat='losa'):
    xs, zs = np.linspace(x0, x1, max(2, round((x1 - x0) / paso) + 1)), cortes(z0, z1)
    for a, b in zip(zs[:-1], zs[1:]):
        for c, d in zip(xs[:-1], xs[1:]): q = [V3(c, suelo(a) + dy, a), V3(c, suelo(b) + dy, b), V3(d, suelo(b) + dy, b), V3(d, suelo(a) + dy, a)]; m.quad(*q, mat, B, uv=uvl(q, (a + b) / 2))


SR0 = A0 * pl.RT; NG = 80; PB = pl.LAZO / NG; HC = 26.0; LI, LO = 19.3, -24.4           # 80 crujías; la fila de columnas de dentro y la del muro
SUBE = lambda s: suelo(pl.Z_GIRO + np.asarray(s, float) - SR0)
def GP(l, s, y=0.0): return en(pl.RT - np.asarray(l, float), SR0 + np.asarray(s, float), y, pl.RT)          # l = lateral (+ = hacia el vacío), s = metros de rampa, y sobre la calzada
TRAMOS = ((0, 60, 'patio'), (60, 215, 'boveda'), (215, 425, 'ventanas'), (425, 660, 'abierta'), (660, 860, 'boveda'), (860, 1060, 'arcos'), (1060, 1280, 'abierta'), (1280, 1420, 'boveda'), (1420, 1800, 'cima'))
def tramo(s): return next(t for a, b, t in TRAMOS if s < b)
def sube(d): return HC + 14.5 * np.sqrt(np.maximum(0, 1 - (1 - np.minimum(np.asarray(d, float) / 12.8, 1)) ** 2)) ** .9


def caja_g(m, l0, l1, s0, s1, y0, y1, mat, col):
    """Sillar que sigue la curva y la cuesta"""
    l0, l1 = sorted((l0, l1)); P = lambda l, s, y: GP(l, s, y); A, D, C, E = P(l1, s0, y0), P(l0, s0, y0), P(l0, s1, y0), P(l1, s1, y0); a, d, c, e = P(l1, s0, y1), P(l0, s0, y1), P(l0, s1, y1), P(l1, s1, y1); ct = (A + C + a + c) / 4
    for q in ((a, d, c, e), (A, D, d, a), (D, C, c, d), (C, E, e, c), (E, A, a, e)): n = np.cross(q[1] - q[0], q[2] - q[0]); m.quad(*(q if np.dot(n, sum(q) / 4 - ct) > 0 else q[::-1]), mat, col)


def nervio(m, f, L, g, t0=0.0, t1=1.0, ancho_=1.15, alto=2.7, tapa=False):
    """Arco de dovelas rojas y blancas; f(t) = clave inferior del arco"""
    n = max(5, int(L / 2.6)); up = V3(0, alto, 0)
    for k in range(n):
        a, b = k / n, (k + 1) / n
        if a < t0 - 1e-6 or b > t1 + 1e-6: continue
        x, y = f(a), f(b); dd = unit((y - x) * V3(1, 0, 1)); s = V3(-dd[2], 0, dd[0]) * ancho_; mt, c = ('roja', np.array(RJ) * g.uniform(.8, 1.05)) if k % 2 else ('sillar', np.array(B) * g.uniform(.86, 1.02)); q = (x + s, y + s, y - s, x - s); m.quad(*(q if np.cross(y - x, -2 * s)[1] < 0 else q[::-1]), mt, c * .9)
        for w in (s, -s): h = (x + w, y + w, y + w + up, x + w + up); m.quad(*(h if np.dot(np.cross(h[1] - h[0], h[2] - h[0]), w) > 0 else h[::-1]), mt, c)
        if tapa: h = (x + s + up, y + s + up, y - s + up, x - s + up); m.quad(*(h if np.cross(h[1] - h[0], h[2] - h[0])[1] > 0 else h[::-1]), mt, c)
        for hay, w, dr in ((t0 > 0 and a <= t0 + 1e-6, x, -dd), (t1 < 1 and b > t1 - 1 / n, y, dd)):
            if hay: h = (w + s, w - s, w - s + up, w + s + up); m.quad(*(h if np.dot(np.cross(h[1] - h[0], h[2] - h[0]), dr) > 0 else h[::-1]), 'roja', (.8, .76, .74))


def monton(l, s):
    """Cascote a los lados de la calzada: contra el muro, a montones; hacia el vacío, poca cosa"""
    p = GP(l, s); n = ruido3(p, 1 / 15.0); n2 = ruido3(p + 40, 1 / 5.5); k = np.clip((np.abs(l) - 16.7) / 3.4, 0, 1); k = k * k * (3 - 2 * k); ab = np.array([.35 if tramo(x) == 'abierta' else (.6 if tramo(x) == 'cima' else (.25 if x < 75 else 1.0)) for x in np.ravel(s)]).reshape(np.shape(s)); return k * np.where(np.asarray(l) < 0, .25 + (9.0 * np.clip(n - .36, 0, 1) ** 1.2 * 1.9 + n2 * .8) * ab, .12 + 2.6 * np.clip(n - .42, 0, 1) + n2 * .35)


def malla_xy(m, X, ok, mat, esc, arriba=True, col=B, N=None):
    """Rejilla (i, j, 3) con máscara de celdas, mirando arriba o abajo"""
    if N is None: N = np.cross(np.gradient(X, axis=0), np.gradient(X, axis=1)); N = N / np.maximum(np.linalg.norm(N, axis=2, keepdims=True), 1e-9); N = N * np.where((N[..., 1:2] < 0) == arriba, -1, 1)
    i, j = np.nonzero(ok); q = [(i, j), (i, j + 1), (i + 1, j + 1), (i + 1, j)]; t = np.array([[0, 1, 2], [0, 2, 3]]); T = np.stack([X[a, b] for a, b in q], 1)[:, t].reshape(-1, 3, 3); M_ = np.stack([N[a, b] for a, b in q], 1)[:, t].reshape(-1, 3, 3)
    if len(T) == 0: return
    mal = (np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0])[:, 1] < 0) == arriba; T[mal] = T[mal][:, ::-1]; M_[mal] = M_[mal][:, ::-1]; m.tris(T, mat, col, M_, T[..., [0, 2]] / esc)


def pebetero(m, p, g, l=0.0, hacia=V3(0, 0, 0)):
    m.torno([(.9, 0), (.35, .5), (.28, 2.6), (1.0, 3.2), (1.15, 3.9)], p, 8, 'roja', (.42, .38, .38), liso=False); [m.torno([(a, 3.6), (a * 1.15, 4.0 + h * .12), (a * .62, 4.0 + h * .5), (0, 4.0 + h)], (p[0] + dx, p[1], p[2] + dz), 6, 'luz', np.array([(1.0, .34, .08), (1.0, .60, .20), (1.0, .78, .40), (1.0, .88, .62)])) for a, h, dx, dz in ((.52, 3.4, 0, .1), (.40, 2.2, .45, -.2), (.42, 2.5, -.42, -.15), (.34, 1.6, .1, .55))]; q = p + hacia * 1.7; LUC.append((q[0], p[1] + 5.6, q[2], 7.0, 3.9, 1.7, 30.0))


def rampa(m, d, k, hz):
    """m = lo que se ve a media distancia (columnas, arcos, bóveda); d = detalle de cerca (suelo, cascotes); k = lo que se ve siempre"""
    g = np.random.default_rng(21); ALZA[0] = SUBE; entera = {}; probs = dict(patio=(1, 1), boveda=(.95, 1), ventanas=(1, 1), abierta=(.2, .12), arcos=(.9, .9), cima=(.12, .22)); L = pl.LAZO
    for i in range(NG + 1):
        s = i * PB; tp = tramo(s)
        for lado, l, r in ((0, LI, 1.45), (1, LO, 1.8)):
            e = g.random() < probs[tp][lado]; entera[(lado, i)] = e; p = GP(l, s)
            if lado and tp == 'abierta' and not e and g.random() < .55: continue
            columna(m, p[0], p[2], r, HC if e else g.choice((g.uniform(3, 9), g.uniform(8, 22))), float(p[1]), not e, 9, q=g)
    # bóveda de mampuesto
    ss, ll = np.linspace(0, L, int(L / 4.075) + 1), np.linspace(LI + 1.2, -26.4, 12); SS, LL = np.meshgrid(ss, ll, indexing='ij'); anc = np.array([(i * PB, l) for i in range(-1, NG + 2) for l in (LI, LO)]); dd = np.full(SS.shape, 1e9)
    for a, b in anc: dd = np.minimum(dd, np.hypot(SS - a, LL - b))
    P0 = GP(LL, SS); X = GP(LL, SS, sube(dd) + (ruido3(P0 + 7, 1 / 5.0) - .5) * 1.4); C = (X[:-1, :-1] + X[1:, 1:]) / 2; sc = (ss[:-1] + ss[1:]) / 2; um = np.array([dict(patio=-1, boveda=.60, ventanas=.70, abierta=-1, arcos=.40, cima=-1)[tramo(x)] for x in sc])[:, None]; borde = np.array([min(abs(x - a) for a, b, t in TRAMOS for a in (a, b)) for x in sc])[:, None]; rui = .62 * ruido3(C * V3(1, .3, 1), 1 / 17.0) + .38 * ruido3(C + 50, 1 / 6.0); hay = rui + np.clip((14 - borde) / 14, 0, 1) * .22 * (um < .65) < um; malla_xy(m, X, hay, 'ladrillo', 8.0, False)
    for i, j in zip(*np.nonzero(hay)):          # canto de los agujeros
        for di, dj, a, b in ((-1, 0, (i, j), (i, j + 1)), (1, 0, (i + 1, j), (i + 1, j + 1)), (0, -1, (i, j), (i + 1, j)), (0, 1, (i, j + 1), (i + 1, j + 1))):
            u, v = i + di, j + dj
            if 0 <= u < hay.shape[0] and 0 <= v < hay.shape[1] and hay[u, v] or v < 0 or v >= hay.shape[1]: continue
            p, q = X[a], X[b]; e = V3(0, g.uniform(1.8, 3.6), 0); f = (p, q, q + e, p + e); n = np.cross(f[1] - f[0], f[2] - f[0]); m.quad(*(f if np.dot(n, C[i, j] - p) < 0 else f[::-1]), 'roja' if g.random() < .3 else 'ladrillo', (.95, .91, .87))
    # arcos: de la columna al muro y de columna a columna
    for i in range(NG + 1):
        s = i * PB; tp = tramo(s)
        if tp in ('abierta', 'cima') and not (entera[(0, i)] and entera[(1, i)]): f = lambda t, s=s: GP(LI + (LO - LI) * t, s, float(sube(min(t, 1 - t) * (LI - LO))) - 1.2); entera[(0, i)] and nervio(m, f, LI - LO, g, 0, g.uniform(.12, .34), tapa=True); entera[(1, i)] and nervio(m, f, LI - LO, g, g.uniform(.66, .88), 1, tapa=True); continue
        if tp == 'patio' and i < 2: continue
        f = lambda t, s=s: GP(LI + (LO - LI) * t, s, float(sube(min(t, 1 - t) * (LI - LO))) - 1.2)
        if entera[(0, i)] and entera[(1, i)]: nervio(m, f, LI - LO, g, *((0, 1) if tp != 'arcos' or g.random() < .75 else (0, .4)), tapa=tp != 'ventanas')
    arr = [(t, float(sube(min(t, 1 - t) * PB)) - 1.2) for t in np.linspace(0, 1, 11)]
    for i in range(NG):
        if not (entera[(0, i)] and entera[(0, i + 1)]): continue
        s = i * PB; nervio(m, lambda t: GP(LI, s + PB * t, float(sube(min(t, 1 - t) * PB)) - 1.2), PB, g, tapa=False); po = escalones(lambda q: HC + 16.5 + 3.5 * math.sin(q * .13) + 2 * math.sin(q * .41), s, s + PB, HC - 1, (2.0, 4.0), 1.5, g).difference(Polygon([(s, HC - 2)] + [(s + PB * t, y + 1.3) for t, y in arr] + [(s + PB, HC - 2)])).buffer(0); po = shapely.affinity.translate(po, SR0, 0); r = pl.RT - LI
        for q, fu in ((r + 1.0, True), (r - 1.0, False)): curvo(k, po, q, 'k_sillar', B, fu, 30.0, pl.RT)
        canto(k, po, r + 1.0, r - 1.0, 'k_sillar', (.92, .88, .84), False, 30.0, pl.RT, sin=lambda a, b: min(a[1], b[1]) < HC + 15.2)
    # calzada
    Lc = np.linspace(-16.6, 16.6, 9); zs = cortes(0, L)
    for a, b in zip(zs[:-1], zs[1:]):
        u = _ofs[int((a + b) / 2 / 6.6) % 900]
        for c, e in zip(Lc[:-1], Lc[1:]): q = [GP(c, a, .06), GP(c, b, .06), GP(e, b, .06), GP(e, a, .06)]; d.quad(*q, 'losa', np.array(B) * .94, uv=[(-c / 6.6 + u, a / 6.6), (-c / 6.6 + u, b / 6.6), (-e / 6.6 + u, b / 6.6), (-e / 6.6 + u, a / 6.6)])
    for l0, l1 in ((-26.6, -16.6), (16.6, 21.2)):
        ls = np.linspace(l0, l1, max(3, int((l1 - l0) / 2.4) + 1)); S2, L2 = np.meshgrid(np.linspace(0, L, int(L / 3.0) + 1), ls, indexing='ij'); Y = .06 + monton(L2, S2); X2 = GP(L2, S2, Y); yc = (Y[:-1, :-1] + Y[1:, 1:]) / 2; ok = np.ones(yc.shape, bool); ok &= ~((np.abs((S2[:-1, :-1] + S2[1:, 1:]) / 2) < 26) & ((L2[:-1, :-1] + L2[1:, 1:]) / 2 < 0) & False); malla_xy(d, X2, ok & (yc < .7), 'losa', 6.6); malla_xy(d, X2, ok & (yc >= .7), 'escombro', 8.0)
    for l in (-1, 1):         # murete roto a los dos lados
        s = 3.0
        while s < L - 1:
            e = min(g.uniform(1.6, 5.0), L - s); f = g.random(); h = g.uniform(.35, 1.2) if f < .42 else g.uniform(1.1, 2.2)
            if f < .80: caja_g(d, l * 16.7, l * 17.7, s, s + e, -.2, h, 'sillar' if g.random() < .75 else 'roja', np.array(B) * g.uniform(.82, 1.02))
            elif f < .92: bloque(d, GP(l * 17.4, s + e / 2, .4), 1.3, 1.0, 1.7, 'sillar', (g.uniform(0, 6.3), g.uniform(-.4, .4)))
            s += e
    for _ in range(330):
        s, l = g.uniform(5, L - 5), g.uniform(-25.5, -18.6) if g.random() < .86 else g.uniform(18, 20.8); e = g.choice((g.uniform(.6, 1.5), g.uniform(1.1, 3.4) if l < 0 else 1.2)); bloque(d, GP(l, s, float(monton(np.array(l), np.array(s))) + e * .2), e * 1.3, e * .8, e, ('sillar', 'sillar', 'roja', 'ladrillo')[g.integers(4)], (g.uniform(0, 6.3), g.uniform(-.35, .35)))
    for s in np.arange(100, L - 20, 118): p = GP(-21.0, s + g.uniform(-20, 20), .0); tumbada(d, p + V3(0, 1.7 + float(monton(np.array(-21.0), np.array(s))) * .6, 0), 1.7, g.uniform(5, 12), g.uniform(0, 6.3), g.uniform(-.1, .2))
    for n, s in enumerate(np.arange(34, L - 30, 58)):
        l = -18.7 if n % 2 else 19.0
        if tramo(s) == 'abierta' and n % 2: continue
        p = GP(l, s + 5); pebetero(d, p, g, hacia=unit(GP(0, s + 5) - p))
    # canto, vuelo por debajo y suelo de lejos
    s = -SR0 * 0
    for a in np.arange(0, L, 30.0):
        b = min(a + 30, L); p = box(SR0 + a, -3.7, SR0 + b, .15); curvo(k, p, pl.RT - 21.2, 'k_sillar', B, False, 10.0, pl.RT)
        for q0, q1 in ((a, a + 15), (a + 15, b)):
            if g.random() < .8: p = box(SR0 + q0, -2.3, SR0 + min(q1, b), -.7); curvo(k, p, pl.RT - 21.8, 'k_roja', RJ, False, 10.0, pl.RT); canto(k, p, pl.RT - 21.8, pl.RT - 21.2, 'k_roja', (.8, .76, .74), False, 10.0, pl.RT)
    S3, L3 = np.meshgrid(np.linspace(0, L, 164), np.linspace(-26.6, 21.3, 5), indexing='ij'); malla_xy(k, GP(L3, S3, -.10), np.ones((163, 4), bool), 'k_losa', 9.0)
    T3 = np.linspace(0, 1, 7); S4, TT = np.meshgrid(np.linspace(0, L, 164), T3, indexing='ij'); X4 = GP(21.2 - 47.6 * TT, S4, -3.7 - 33 * TT ** 1.7); X4[..., 1] = np.maximum(X4[..., 1], 3.0); malla_xy(k, X4, np.ones((163, 6), bool), 'k_ladrillo', 24.0, False, (.92, .88, .84))
    for i in range(1, 23):          # el arranque se apoya en una arquería que baja hasta el patio
        s, c = i * PB, (i + .5) * PB; y0 = lambda q: 2.0 - float(SUBE(SR0 + q)); alto = -y0(c)
        if alto < 9: po = Polygon([(s, y0(s)), (s + PB, y0(s + PB)), (s + PB, -3.6), (s, -3.6)]).buffer(0); curvo(k, shapely.affinity.translate(po, SR0, 0), pl.RT - 20.9, 'k_sillar', B, False, 30.0, pl.RT); continue
        w = PB * .5 - 2.6; hu = [vano(c, w, y0(c) - 8, -3.7 - 3.2 - w, 9)] if alto > 22 else [vano(c, 5.0, y0(c) - 5, -3.7 - 2.5 - 5.0, 7)] if alto > 13 else []; t = -3.7 - 3.2 - w
        while t - 44 > y0(c) + 14: hu.append(box(c - w, t - 40, c + w, t - 37)); t -= 40
        ar = [h for h in hu if h.geom_type == 'Polygon' and len(h.exterior.coords) > 6]; tir = [h for h in hu if len(h.exterior.coords) <= 6]; H = unary_union(ar).difference(unary_union(tir)) if tir else unary_union(ar); po = Polygon([(s, y0(s)), (s + PB, y0(s + PB)), (s + PB, -3.6), (s, -3.6)]).buffer(0); H = shapely.affinity.translate(H.intersection(po), SR0, 0); po = shapely.affinity.translate(po, SR0, 0); r = pl.RT - 20.9; curvo(k, po.difference(H), r, 'k_sillar', B, False, 30.0, pl.RT); canto(k, H, r, r + 9, 'k_sillar', (.8, .76, .73), True, 30.0, pl.RT); curvo(k, H, r + 9, 'k_ladrillo', (.34, .30, .29), False, 30.0, pl.RT)
        if ar: ALZA[0] = SUBE; arco(k, SR0 + c, -3.7 - 3.2 - w if alto > 22 else -11.2, w if alto > 22 else 5.0, 1.6, r, .4, 9, 'k_roja', .15, None, False, pl.RT, q=g, tapas=False)
    ALZA[0] = None
    for po, rb, pasa, cl, c, j, dt in REC:          # el sol entra a chorros por los ventanales de la rampa
        if j % 4 or j < 0 or pasa is None or BR.intersects(po): continue
        for x in ((c - 9.4, c, c + 9.4) if cl == 'rendijas' else (c,)):
            p = en(RI, x, po.bounds[1] + 15); d3 = unit(p - SOL); den = unit(V3(CX, 0, CZ) - p * V3(1, 0, 1))
            if np.dot(d3, den) < .25: continue
            q = float(yk(x / RE, max(0, round((p[1] - 15 - 7 - float(yk(x / RE))) / pl.PISO)))); t = min(46.0, (p[1] - q) / -d3[1]); u = V3(-den[2], 0, den[0]) * (2.6 if cl == 'rendijas' else 9.0); v = V3(0, 11, 0); hz.quad(p - u + v, p + u + v, p + u + v + d3 * t, p - u + v + d3 * t, 'haz', np.array([[.30, .28, .235]] * 2 + [[.04, .04, .03]] * 2), uv=[(0, 0), (1, 0), (1, 1), (0, 1)]); hz.quad(p - u - v * .6, p + u - v * .6, p + u - v * .6 + d3 * t * .5, p - u - v * .6 + d3 * t * .5, 'haz', np.array([[.26, .245, .205]] * 2 + [[.04, .04, .03]] * 2), uv=[(0, 0), (1, 0), (1, 1), (0, 1)])


def vestibulo(m, d, k):
    """Del boquete al arranque de la rampa, y el patio del fondo con el pilar caído"""
    g = np.random.default_rng(33); suelo_losa(d, -16.6, 16.6, pl.ZF + 1.0, pl.Z_GIRO, 4.15); D = np.array(puerta(0).exterior.coords); D = D if puerta(0).exterior.is_ccw else D[::-1]; z = lambda r, x: CZ - math.sqrt(r * r - (CX - x) ** 2)
    for a, b in zip(D[:-1], D[1:]):          # grueso del muro en la entrada
        n = max(1, math.ceil(np.linalg.norm(b - a) / 6))
        for i in range(n):
            p, q = a + (b - a) * i / n, a + (b - a) * (i + 1) / n
            if max(p[1], q[1]) < Y0 + .05: continue
            f = [V3(p[0], p[1], z(RE - 4.6, p[0])), V3(q[0], q[1], z(RE - 4.6, q[0])), V3(q[0], q[1], z(RI - .1, q[0])), V3(p[0], p[1], z(RI - .1, p[0]))]; nn = np.cross(f[1] - f[0], f[2] - f[0]); m.quad(*(f if np.dot(nn, V3(0, 20, 0) - (f[0] + f[2]) / 2 * V3(1, 1, 0)) > 0 else f[::-1]), 'ladrillo', (.94, .90, .86))
    zc = (268.0, 291.0, 314.0, 336.0)
    for i, zz in enumerate(zc):
        for l in (-1, 1): columna(m, l * 19.6, zz, 1.9, 30.0 if i != 2 or l > 0 else 17.0, Y0, i == 2 and l < 0, 9, q=g)
        f = lambda t, zz=zz: V3(-19.6 + 39.2 * t, Y0 + 28.8 + 14.5 * math.sqrt(max(0, 1 - (1 - min(1, min(t, 1 - t) * 39.2 / 14)) ** 2)), zz); nervio(m, f, 39.2, g, *((0, 1) if i != 2 else (.7, 1)), tapa=True)
        if i < 3: [nervio(m, lambda t, l=l, zz=zz: V3(l * 19.6, Y0 + 28.8 + 11 * math.sqrt(max(0, 1 - (1 - min(1, min(t, 1 - t) * 2)) ** 2)), zz + (zc[i + 1] - zz) * t), 23, g, tapa=True) for l in (-1, 1) if not (l < 0 and i in (1, 2))]
    for l in (-1, 1):
        zz = 254.0
        while zz < 338:
            e = min(g.uniform(1.6, 5), 338.1 - zz); f = g.random(); f < .8 and d.caja(*sorted((l * 16.7, l * 17.7)), Y0 - .2, Y0 + (g.uniform(.35, 1.2) if f < .42 else g.uniform(1.1, 2.2)), zz, zz + e, 'sillar' if g.random() < .75 else 'roja', np.array(B) * g.uniform(.82, 1.02), 'a'); zz += e
        for zz in ((262, 303) if l < 0 else (281, 325)): pebetero(d, V3(l * 18.4, Y0, zz), g, hacia=V3(-l, 0, 0))
    # patio
    xs = np.arange(CX - 157, CX + 158, 5.6); X0, Z0 = np.meshgrid(xs, np.arange(CZ - 157, CZ + 158, 5.6), indexing='ij'); r = np.hypot(X0 - CX, Z0 - CZ); p = np.stack([X0, X0 * 0, Z0], -1); n = ruido3(p, 1 / 24.0); al = np.clip((np.minimum(np.abs(X0) - 17.2, 1e3 * (Z0 < 342) + 40 * (Z0 >= 342))) / 9, 0, 1); al = np.where(Z0 < 344, np.clip((np.abs(X0) - 17.4) / 9, 0, 1), 1.0); al = al * np.clip((r - 30) / 16, 0, 1); Y = 6.7 + al * (13 * np.clip(n - .40, 0, 1) ** 1.15 * 1.9 + ruido3(p + 40, 1 / 7.0) * 1.2); X = np.stack([X0, Y, Z0], -1); c = (X[:-1, :-1] + X[1:, 1:]) / 2; rc = np.hypot(c[..., 0] - CX, c[..., 2] - CZ); q = rel(np.arctan2(CX - c[..., 0], CZ - c[..., 2])); ok = (rc < 158) & ~((np.abs(c[..., 0]) < 17.3) & (c[..., 2] < 341)) & ~((rc > 113) & (q * pl.RT > 60)); malla_xy(k, X, ok & (c[..., 1] < 7.8), 'k_losa', 9.0); malla_xy(k, X, ok & (c[..., 1] >= 7.8), 'k_escombro', 12.0)
    an = np.linspace(0, math.tau, 33)
    for a, b in zip(an[:-1], an[1:]):
        for r0, r1 in ((0, 17), (17, 34)): f = lambda r, t: V3(CX + r * math.cos(t), 6.95, CZ + r * math.sin(t)); T = lambda v: (.5 + (v[0] - CX) / 68, .5 + (v[2] - CZ) / 68); q = [f(r0, a), f(r0, b), f(r1, b), f(r1, a)]; k.quad(*q, 'k_mosaico', B, uv=[T(v) for v in q]) if r0 else k.tris([[q[0], q[2], q[3]]], 'k_mosaico', B, uv=[[T(q[0]), T(q[2]), T(q[3])]])
    columna(k, CX, CZ, 9.5, 74, 6.8, True, 16, 'sillar', g); [k.torno([(9.2, y - 1.2), (10.6, y - .7), (10.6, y + .7), (9.2, y + 1.2)], (CX, 0, CZ), 16, 'roja', RJ, liso=False) for y in (32, 56)]
    for r, a, L, gi in ((58, 2.2, 34, 1.0), (72, 4.0, 26, 2.6), (64, 5.3, 20, .4), (84, 3.1, 17, 2.0)): tumbada(k, V3(CX + r * math.cos(a), 12.5, CZ + r * math.sin(a)), 8.4, L, gi, g.uniform(-.06, .1))
    for _ in range(60): a, r, e = g.uniform(0, 6.28), g.uniform(24, 104), g.uniform(1.6, 7.5); p = V3(CX + r * math.cos(a), 7 + e * .3, CZ + r * math.sin(a)); (abs(p[0]) > 24 or p[2] > 350) and bloque(k, p, e * 1.3, e * .8, e, ('sillar', 'sillar', 'roja')[g.integers(3)], (g.uniform(0, 6.3), g.uniform(-.4, .4)))


def salida(m, d, k):
    """Arriba del todo: el puente que va de la rampa al borde del muro"""
    g = np.random.default_rng(44); T = (np.eye(3), V3(0, 0, -pl.LAZO)); d.marco = m.marco = k.marco = T; z0, z1 = pl.Z_CIMA - .5, pl.ZS - 5; suelo_losa(d, -16.6, 16.6, z0, z1, 4.15); y = float(suelo(z0 + 40))
    for l in (-1, 1):
        z = z0 + 2
        while z < z1 - 1: e = min(g.uniform(1.6, 5), z1 - z); f = g.random(); f < .82 and d.caja(*sorted((l * 15.6, l * 16.7)), float(suelo(z)) - .3, float(suelo(z)) + (g.uniform(.35, 1.2) if f < .42 else g.uniform(1.1, 2.2)), z, z + e, 'sillar' if g.random() < .75 else 'roja', np.array(B) * g.uniform(.82, 1.02), 'a'); z += e
        for z in (z0 + 24, z0 + 66): columna(m, l * 17.8, z, 1.6, g.uniform(5, 15), y, True, 9, q=g)
        o, ux = V3(l * 16.8, 0, 0), V3(0, 0, -l); q = lambda z: -l * z; po = Polygon([(q(z0 - 6), y - 34), (q(z0 - 6), y + .1), (q(z1), y + .1), (q(z1), y - 34)]).buffer(0); c, w = (z0 + z1) / 2 + 2, (z1 - z0) / 2 - 6; cu = Polygon([(q(c + w * math.cos(t)), y - 35 + 30.5 * math.sin(t) ** .8) for t in np.linspace(0, math.pi, 21)] + [(q(c - w), y - 50), (q(c + w), y - 50)]).buffer(0); k.panel(po.difference(cu), o, ux, V3(0, 1, 0), 'k_sillar', B, fondo=33.6 if l > 0 else 0, mat_f='k_ladrillo', col_f=(.8, .76, .74))
    pebetero(d, V3(-15.0, float(suelo(z1 - 8)), z1 - 8), g); pebetero(d, V3(15.0, float(suelo(z1 - 8)), z1 - 8), g); d.marco = m.marco = k.marco = None
    for q in range(-2, 0): x = LUC[q]; LUC[q] = (x[0], x[1], x[2] - pl.LAZO) + tuple(x[3:])


def casco(m):
    """La torre hueca vista desde dentro: muro altísimo con arcos ciegos, huecos por donde entra el cielo y los boquetes"""
    g = np.random.default_rng(9); base = box(S0, -4, S1, 900); H = unary_union([BR, PASOS, PU_D]).buffer(0); ni = []; RB = 161.0
    for i in range(NB):
        for j in range(-3, 10):
            if j % 4 == 0: continue
            for d in (-13.2, 13.2):
                y = fila(BAY0 + i * WB + d, j)
                if g.random() < .84 and y > 52 and y + 26 < cima(BAY0 + i * WB + d) - 6: ni.append(vano(BAY0 + i * WB + d, 7.6, y + 1, y + 19, 5))
    NI = unary_union(ni).difference(H.buffer(.6)).buffer(0); N = NUCLEO.intersection(base); borde = lambda a, b: max(a[1], b[1]) < -3.5 or (abs(a[0] - b[0]) < .01 and (abs(a[0] - S0) < .05 or abs(a[0] - S1) < .05))
    curvo(m, N.difference(unary_union([H, NI])), RI, 'k_sil_g', B, False); canto(m, H.difference(PU_D).intersection(N), RI, RB, 'k_sil_g', (.90, .86, .82), True, sin=borde); canto(m, N, RI, RB, 'k_roja', (.95, .9, .87), False, sin=borde); canto(m, NI, RI, RB, 'k_sil_g', (.8, .76, .74), True); curvo(m, NI, RB, 'k_sil_g', (.50, .45, .43), False)
    for i in range(NB):          # imposta roja que sube con la rampa
        for j in range(-3, 10):
            c = BAY0 + i * WB; y = fila(c, j) - 4
            if j % 4 == 0 or g.random() < .25 or y < 40: continue
            a, b = sorted((g.uniform(-.5, -.1), g.uniform(.1, .5))) if g.random() < .4 else (-.5, .5); p = box(c + a * WB, y, c + b * WB, y + 2.4).difference(H).intersection(N); curvo(m, p, RI - 1.6, 'k_roja', RJ, False); canto(m, p, RI - 1.6, RI, 'k_roja', (.78, .74, .72), False)


def dentro():
    m, d, k, hz = Malla(), Malla(), Malla(), Malla(); LUC.clear(); vestibulo(m, d, k); rampa(m, d, k, hz); salida(m, d, k); casco(k); D = np.linalg.norm(SOL - V3(CX, 250, CZ)); LUC.append((*SOL, *(np.array((5.4, 4.95, 4.3)) * (1 + D * D * .045)), 1e6)); return m, d, k, hz


if __name__ == '__main__': import time; t = time.time(); a, a2 = fuera(); print('viaductos', a.n_tri(), 'piel', a2.n_tri(), round(time.time() - t, 1)); b, d, k, c = dentro(); print('dentro', b.n_tri(), 'detalle', d.n_tri(), 'casco', k.n_tri(), 'haz', c.n_tri(), 'luces', len(LUC), round(time.time() - t, 1))
