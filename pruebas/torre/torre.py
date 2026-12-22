"""La torre: un cilindro colosal en ruinas. Viaducto roto sobre el abismo, brecha de entrada, sala de columnas con bóveda medio hundida,
pozo redondo con el pilar de la escalera, segunda sala ya sin techo (se ve la torre hueca hasta arriba) y viaducto de salida.
Sillares y azulejo blancos, piedra roja donde se ha caído la piel."""
import math, sys, os, numpy as np
A_ = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [A_, A_ + '/../ciudad', A_ + '/../gruta']
import shapely, mapbox_earcut as earcut
from shapely.geometry import Polygon, Point, box, MultiPolygon
from shapely.geometry.polygon import orient
from shapely.ops import unary_union
from malla import *
import planot as pl; from planot import suelo, ancho; from ruido import ruido3
ESCALA.update(azulejo=6.0, losa=6.6, ladrillo=8.0, sillar=9.0, sil_g=26.0, k_sil_g=40.0, k_ladrillo=24.0, k_roja=20.0, roja=8.0, roja_g=19.0, cenefa=4.0, mosaico=1.0, tela=4.0, escombro=8.0, lad_g=19.0)
R = np.random.default_rng(31); U = lambda a, b: R.uniform(a, b); LUC = []; B = (1.0, .985, .95); RJ = (1.0, .97, .94); OSC = (.30, .24, .23); FON = -74.0
SOL = V3(-400, 900, 262)             # de dónde viene el sol que entra por la boca rota (se hornea)
CZ, RE, RI, NB = 445.0, 214.0, 200.0, 24     # centro de la torre, radio de fuera y de dentro, paños
WB = math.tau * RE / NB; S0, S1 = -WB / 2, math.tau * RE - WB / 2     # la fachada desenrollada: s = metros por fuera (0 = puerta, hacia −x), y = altura
Y0 = 7.0                             # suelo de dentro


# ------------------------------------------------------------ piezas curvas
def en(r, s, y, Rf=RE, cz=CZ): a = np.asarray(s, float) / Rf; return np.stack(np.broadcast_arrays(-r * np.sin(a), np.asarray(y, float), cz - r * np.cos(a)), -1)
def partes(g): return [q for q in (g.geoms if hasattr(g, 'geoms') else [g]) if q.geom_type == 'Polygon' and q.area > .05]


def curvo(m, po, r, mat, col=B, fuera=True, paso=28.0, Rf=RE, cz=CZ):
    """Polígono (s, y) pegado al cilindro de radio r, mirando hacia fuera o hacia dentro"""
    e = ESCALA.get(mat, 4.0)
    for g in partes(po):
        x0, y0, x1, y1 = g.bounds
        for k in range(math.floor(x0 / paso + 1e-6), math.ceil(x1 / paso - 1e-6)):
            for h in partes(shapely.clip_by_rect(g, k * paso, y0 - 1, (k + 1) * paso, y1 + 1)):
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
    zs = cortes(z0, z1)
    for a, b in zip(zs[:-1], zs[1:]):
        for u0, u1 in ((-1, -.5), (-.5, 0), (0, .5), (.5, 1)): q = [V3(ancho(a) * u0, suelo(a) + .08, a), V3(ancho(b) * u0, suelo(b) + .08, b), V3(ancho(b) * u1, suelo(b) + .08, b), V3(ancho(a) * u1, suelo(a) + .08, a)]; m.quad(*q, 'losa', np.array(B) * U(.84, .92), uv=uvl(q, (a + b) / 2))
        for s in (-1, 1): f = lambda z, d, y: V3(s * (ancho(z) + d), suelo(z) + y, z); q = [f(a, 0, .08), f(b, 0, .08), f(b, borde, .3), f(a, borde, .3)]; m.quad(*(q if s < 0 else q)[::(1 if s > 0 else -1)], 'roja', RJ)


def pretil(m, z0, z1, borde=1.3):
    for s in (-1, 1):
        z = z0
        while z < z1 - 3:
            L = min(U(2.2, 7), z1 - z); f = R.random(); h = 1.5 if f < .42 else (U(.25, 1.35)); x = s * (ancho(z + L / 2) + borde * .55); y = suelo(z + L / 2)
            m.caja(*sorted((x - .35, x + .35)), y - .3, y + h, z, z + L, 'sillar', np.array(B) * U(.82, 1.03), 'a'); h > 1.4 and R.random() < .7 and m.caja(*sorted((x - .55, x + .55)), y + h, y + h + .35, z + .1, z + L - .1, 'roja', RJ)
            if f > .70: [bloque(m, V3(x + s * U(-.6, .5), y + .3, z + U(0, L)), U(.5, 1.5), U(.4, 1.1), U(.6, 1.8), 'roja' if R.random() < .3 else 'ladrillo') for _ in range(3)]
            z += L
            if R.random() < .16: columna(m, x, z, .8, U(3, 9), y, True, 8)


def viaducto(m, z0, z1, paso=25.0, borde=1.3):
    tablero(m, z0, z1); pretil(m, z0 + 4, z1 - 2); n = round((z1 - z0) / paso); p = (z1 - z0) / n; zs = np.linspace(z0, z1, 2 * n + 1); W = 14 + borde
    for s in (-1, 1):
        o, ux, uy = V3(s * W, 0, 0), V3(0, 0, -s), V3(0, 1, 0); tr = lambda z: -s * z; cont = [(tr(z0), FON), (tr(z1), FON)] + [(tr(z), float(suelo(z)) + .3) for z in zs[::-1]]; po = Polygon(cont).buffer(0); hu = []
        for k in range(n): c = tr(z0 + (k + .5) * p); w = p * .5 - 3.2; hu += [(c, w, FON - 1, -48.0), (c, w, -33.0, float(suelo(z0 + (k + .5) * p)) - 4.6 - w)]
        po = po.difference(unary_union([vano(*h) for h in hu])); m.panel(po, o, ux, uy, 'sillar', B, fondo=2 * W if s > 0 else 0, mat_f='ladrillo', col_f=(.80, .76, .74))
        for h in hu: dovelas(m, o, ux, uy, h[0], h[1], h[3], 1.5, .35, 11)
        for z in np.linspace(z0, z1, n + 1):       # contrafuertes con franja roja
            for y0, y1, g, sl in ((FON, -34, 2.5, 1.7), (-34, float(suelo(z)) - .4, 2.0, 1.0)): m.caja(*sorted((s * W, s * (W + sl))), y0, y1, z - g, z + g, 'ladrillo', B, 'a'); m.caja(*sorted((s * W, s * (W + sl + .5))), y1 - 1.0, y1 + .2, z - g - .5, z + g + .5, 'roja', RJ)
        q = [V3(s * (W + .4), -34.5, z0), V3(s * (W + .4), -34.5, z1), V3(s * (W + .4), -33.2, z1), V3(s * (W + .4), -33.2, z0)]; m.quad(*(q if s < 0 else q[::-1]), 'roja', RJ)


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
MORDISCOS = ((-.62, .26, 165), (.78, .33, 205), (1.40, .46, 215), (3.30, .15, 335), (4.35, .40, 130), (2.55, .22, 90))      # (ángulo, media anchura, cuánto baja)
def cima(s):
    a = s / RE; b = 470 + 50 * np.cos(a - 2.7) + 9 * np.sin(a * 11 + 1) + 7 * np.sin(a * 19 + 2.1) + 5 * np.sin(a * 37)
    for c, w, d in MORDISCOS: da = (a - c + math.pi) % math.tau - math.pi; b = b - d * np.exp(-np.abs(da / w) ** 2.6)
    return b
def _s(a): s = (a % math.tau) * RE; return s if s < S1 else s - math.tau * RE
BRECHAS = [dientes(mancha(_s(a), y, rx, ry, G), 5.0, 8.0, G) for a, y, rx, ry in ((.40, 262, 15, 27), (.90, 128, 19, 25), (1.55, 196, 24, 40), (2.24, 52, 52, 56), (2.80, 205, 17, 40), (3.86, 150, 22, 34), (4.62, 236, 26, 42), (5.20, 118, 18, 26), (5.62, 158, 21, 38), (3.62, 48, 20, 34), (-.36, 120, 9, 15), (5.72, 44, 13, 26))]
def _puerta(s, k): return unary_union([vano(s, 17.3, Y0, 33.0, 16), dientes(mancha(s + k * 10, 49, 15, 11, G), 2.6, 4.2, G), dientes(mancha(s - k * 17, 30, 5, 9, G), 2.6, 4.2, G)]).buffer(0)
PUERTAS = [_puerta(0, 1), _puerta(12 * WB, -1)]
NIV = [78 + 60 * k for k in range(8)]
REC = []           # [hueco, radio del fondo, lo que atraviesa el muro (o None), clase, centro, nivel, datos]
for i in range(NB):
    c = i * WB; dp = i in (0, 12)
    if dp: po = unary_union([vano(c, 26, Y0, 50, 18), dientes(mancha(c + 20, 66, 9, 12, G), 3, 5, G)]); REC.append([po.buffer(0), 209.5, PUERTAS[i // 12], 'portal', c, -1, None])
    else: la = unary_union([vano(c + d, 2.3, 17, 50 - abs(d) * .5, 6) for d in (-7.6, 0, 7.6)]); REC.append([vano(c, 14.5, -80, 50, 12), 208.5, la, 'ciego', c, -1, None])
    for k, y in enumerate(NIV):
        if y + 46 > cima(c) - 6: break
        t = G.random(); q = G.random(); pasa = G.random() < .34
        if t < .50 or (dp and k < 2):
            w, h = G.uniform(15, 18.5), G.uniform(34, 47); n = int(G.integers(5, 8)); po = box(c - w, y, c + w, y + h); REC.append([po, 206.0, box(c - w + 3, y + 1.5, c + w - 3, y + h - 3) if pasa else None, 'columnas', c, k, (w, y, h, n)])
        elif t < .72: n = int(G.integers(3, 6)); h = G.uniform(24, 40); po = unary_union([vano(c + (j - (n - 1) / 2) * 6.6, 1.5, y + 2 + G.uniform(0, 5), y + h, 6) for j in range(n)]); REC.append([po, 206.0, po.buffer(-.2) if q < .5 else None, 'rendijas', c, k, None])
        elif t < .88: po = unary_union([vano(c + (j - 1) * 12.4, 4.3, y + 2, y + 24, 9) for j in range(3)]); REC.append([po, 207.0, po.buffer(-.3) if pasa else None, 'arcos', c, k, y + 24])
TODO_REC = unary_union([r[0] for r in REC]); BR = unary_union(BRECHAS).buffer(0); PASOS = unary_union([r[2] for r in REC if r[2] is not None]).buffer(0)
NUCLEO = escalones(cima, S0, S1, -80, (5, 9), 4.0, G)
PIEL0 = escalones(lambda s: cima(s) - 10 - 16 * (.5 + .5 * math.sin(s * .071 + 1)) * (.5 + .5 * math.sin(s * .023)), S0, S1, -80, (4, 8), 4.0, G)
PARCHES = unary_union([dientes(mancha(G.uniform(S0 + 12, S1 - 12), G.uniform(-10, 1) * 0 + y, G.uniform(8, 22), G.uniform(8, 27), G), 4.0, 7.0, G) for y in G.uniform(-20, 470, 84)] + [dientes(b.buffer(7), 4.0, 7.0, G) for b in BRECHAS]).buffer(0)


def piel(m):
    """Lo que se ve de la torre desde fuera"""
    H = unary_union([TODO_REC, BR]).buffer(0); A = PIEL0.difference(unary_union([H, PARCHES])); curvo(m, A, RE, 'sil_g'); base = lambda a, b: max(a[1], b[1]) < -79 or abs(a[0] - S0) + abs(b[0] - S0) < .02 or abs(a[0] - S1) + abs(b[0] - S1) < .02
    canto(m, PARCHES.intersection(PIEL0).difference(H), RE, RE - 2.2, 'sillar', (.84, .81, .77), hueco=True); canto(m, PIEL0, RE, RE - 2.2, 'sillar', sin=base)
    vis = unary_union([PARCHES.buffer(4, join_style=2).simplify(5.0).buffer(1), NUCLEO.difference(PIEL0.buffer(-1.5))]).buffer(0); curvo(m, NUCLEO.intersection(vis).difference(H), RE - 2.2, 'roja_g', (.86, .83, .80)); canto(m, NUCLEO, RE - 2.2, 205, 'roja', (.85, .80, .77), sin=base); canto(m, BR.intersection(NUCLEO), RE, 205, 'sil_g', (.92, .88, .84), hueco=True)
    for po, rb, pasa, cl, c, k, dt in REC:
        h = po.difference(BR).intersection(NUCLEO)
        if h.is_empty: continue
        canto(m, h, RE, rb, 'sillar', (.80, .76, .73) if cl in ('ciego', 'portal') else (.62, .57, .55), hueco=True, sin=lambda a, b: max(a[1], b[1]) < -79); fo = h if pasa is None else h.difference(pasa)
        curvo(m, fo, rb, 'sil_g' if cl in ('ciego', 'portal') else 'roja_g', (.86, .82, .78) if cl in ('ciego', 'portal') else OSC)
        if pasa is None and cl in ('columnas', 'arcos') and R.random() < .62 and not BR.intersects(po):          # hogueras y candiles que se ven de noche
            y0 = po.bounds[1]; [curvo(m, vano(c + d, 2.6, y0 + 1.2, y0 + U(7, 13), 5), rb + .3, 'ventana', (1, 1, 1)) for d in ((-8, 8) if R.random() < .5 else (0, -9))]
        if pasa is not None and cl != 'portal': canto(m, pasa.intersection(h), rb, 205, 'ladrillo', (.7, .65, .62), hueco=True)
        fuera_br = lambda s, y: not shapely.contains_xy(BR, s, y) and shapely.contains_xy(PIEL0, s, y)
        if cl == 'portal':
            arco(m, c, 50, 26, 3.4, RE, .8, 25, 'roja', .16, Y0, vale=lambda s, y, po=po: fuera_br(s, y) and not shapely.contains_xy(po, s, y), blanco=True); arco(m, c, 33, 17.3, 2.6, rb, .5, 21, 'roja', .12, Y0, vale=lambda s, y, p=pasa: not shapely.contains_xy(p, s, y), blanco=True)
        elif cl == 'ciego': arco(m, c, 50, 14.5, 2.0, RE, .5, 13, 'roja', .28, None, vale=fuera_br, blanco=True, tapas=False)
        elif cl == 'arcos': [arco(m, c + (j - 1) * 12.4, dt, 4.3, 1.5, RE, .4, 7, 'roja', .25, vale=fuera_br, tapas=False) for j in range(3)]
        elif cl == 'columnas':
            w, y, a, n = dt; r = min(1.25, w / n * .42)
            for j in range(n):
                s = c - w + 2 * w * (j + .5) / n; rota = R.random() < .20
                if not fuera_br(s, y + a / 2): continue
                for y0, y1 in (((0, a),) if not rota else ((0, a * U(.15, .6)),) + (((a * U(.75, .92), a),) if R.random() < .5 else ())): m.torno([(r * (1.45 if y0 == 0 else .8), y0), (r, y0 + 1.6), (r * .94, y1 - 1.6), (r * (1.5 if y1 == a else .7), y1)], en(RE - 2.6, s, y), 6, 'sil_g', np.array(B) * U(.94, 1.04))
            for yy in (a * U(.28, .45), a * U(.6, .8))[:1 + (R.random() < .6)]:
                a0, a1 = sorted((U(-w, 0), U(0, w))) if R.random() < .45 else (-w, w); p = box(c + a0, y + yy, c + a1, y + yy + 1.5); curvo(m, p, RE - 2.2, 'roja_g'); canto(m, p, RE - 2.2, RE - 4.2, 'roja_g', (.75, .7, .68))
            for s0, s1 in ((c - w - 1, c + w + 1),): p = box(s0, y - 2.0, s1, y).difference(BR).intersection(PIEL0); curvo(m, p, RE + 1.6, 'roja_g'); canto(m, p, RE + 1.6, RE - .2, 'roja_g', (.8, .76, .74)); p = box(s0, y + a, s1, y + a + 2.6).difference(BR).intersection(PIEL0); curvo(m, p, RE + 1.0, 'roja_g'); canto(m, p, RE + 1.0, RE - .2, 'roja_g', (.72, .68, .66))
    # pilastras: anchas y lisas, cada una rota a su altura
    for i in range(NB):
        s = (i + .5) * WB; t = float(cima(s)); f = R.random(); top = t - U(2, 40) if f > .3 else U(.45, .8) * t; w = U(5.4, 7.0); tr = [(-80, top)]
        if R.random() < .42: a = U(150, top - 50) if top > 220 else 200; b = a + U(14, 44); tr = [(-80, a), (b, top)] if b < top - 20 else tr
        P = unary_union([escalones(lambda q, b=b: b, s - w, s + w, a, (1.6, 3.4), 3.0) if a < 0 else Polygon([(s - w, a + U(0, 9)), (s - w * .3, a + U(-4, 5)), (s + w * .3, a + U(-2, 8)), (s + w, a + U(0, 9)), (s + w, b), (s - w, b)]).buffer(0) for a, b in tr]).difference(BR); mord = unary_union([dientes(mancha(s + R.choice((-1, 1)) * w, U(20, max(60, top - 20)), U(2, 5), U(5, 14)), 2.6, 2.6) for _ in range(4)]); P = P.difference(mord).buffer(0); curvo(m, P, RE + 4.6, 'sil_g', np.array(B) * U(.96, 1.05)); canto(m, P, RE + 4.6, RE - 2.0, 'sil_g', (.86, .83, .80), sin=lambda a, b: max(a[1], b[1]) < -79)
        for y in [8] + [n - 5 for n in NIV]:
            if R.random() < .24: continue
            p = box(s - w - .8, y, s + w + .8, y + U(2.4, 4.0)).intersection(P.buffer(.9)); curvo(m, p, RE + 5.6, 'roja_g'); canto(m, p, RE + 5.6, RE + 4.4, 'roja_g', (.76, .72, .70))
    # cornisas rojas entre pilastras, a trozos
    for i in range(NB):
        for y in [n - 9 for n in NIV]:
            if R.random() < .42: continue
            a, b = sorted((U(-.5, -.1), U(.1, .5))) if R.random() < .5 else (-.5, .5); p = box((i + a) * WB, y, (i + b) * WB, y + 2.4).difference(H).intersection(PIEL0); curvo(m, p, RE + 1.5, 'roja_g'); canto(m, p, RE + 1.5, RE - .2, 'roja_g', (.74, .70, .68))
    pf = [(252, -80), (240, -46), (229, -20), (220, -5), (215.0, 4.5)]; an = 96; X = np.array([[V3(-(r + 5 * (ruido3(V3(math.cos(t) * 9, math.sin(t) * 9, y * .05), 1.0) - .5)) * math.sin(t), y + (4 * (ruido3(V3(math.cos(t) * 14, 3, math.sin(t) * 14), 1.0) - .6) if 0 < k < 4 else 0), CZ - (r + 5 * (ruido3(V3(math.cos(t) * 9, math.sin(t) * 9, y * .05), 1.0) - .5)) * math.cos(t)) for t in np.linspace(0, math.tau, an + 1)] for k, (r, y) in enumerate(pf)]); m.rejilla(X, 'auto', None, B, 'sil_g', dentro=False)


def fuera():
    v, m = Malla(), Malla(); viaducto(v, -8.0, pl.ZF + 1); viaducto(v, pl.ZS - 1, pl.ZV + 6)
    for z in (-12.0, pl.ZV + 11):       # restos de una columnata en cada orilla
        for s, h, ro in ((-1, 26, False), (1, 13, True)): columna(v, s * 23, z, 1.8, h, .3, ro)
        for s, h in ((1, 21), (-1, 7)): columna(v, s * 32, z + 9 * (1 if z > 0 else -1), 1.8, h, .3, True)
        tumbada(v, V3(33, 2.0, z - 4), 2.1, 11, .4); tumbada(v, V3(-41, 2.0, z + 3), 2.1, 8, 2.0)
    for x, z0, z1, a, k in ((56, 4, 172, 4, 1), (-62, 30, 178, 15, 2), (-58, 706, 860, 2, 3), (64, 700, 832, 11, 4), (104, 64, 170, 27, 5), (-112, 716, 850, 21, 6)): ruina(v, x, z0, z1, a, k)
    piel(m); return v, m


def brumas():
    m = Malla()
    for y, k in ((-34, .55), (-52, .9)):
        for x in range(-5, 5):
            for z in range(0, 7): q = [V3(x * 60, y, z * 130 - 10), V3(x * 60, y, z * 130 + 120), V3(x * 60 + 60, y, z * 130 + 120), V3(x * 60 + 60, y, z * 130 - 10)]; m.quad(*q, 'bruma', (k, k, k), uv=[(v[0] / 170 + y * .1, v[2] / 170) for v in q])
    for k in range(17):          # nubes enganchadas en la torre
        t = k * math.tau / 17 + U(-.1, .1); r_ = U(236, 285); x, z = math.cos(t) * r_, 445 + math.sin(t) * r_; y = U(170, 340); w, h = U(80, 150), U(22, 44); q = [V3(x + w, y - h, z), V3(x - w, y - h, z), V3(x - w, y + h, z), V3(x + w, y + h, z)]; m.quad(*q, 'nube', (1, 1, 1), uv=[(0, 1), (1, 1), (1, 0), (0, 0)])
    return m


# ------------------------------------------------------------ dentro
_ofs = np.random.default_rng(8).random(400)
def uvl(q, z): d = _ofs[int(math.floor(z / 6.6)) % 400]; return [(v[0] / 6.6 + d, v[2] / 6.6) for v in q]          # cada fila de losas, corrida al azar: así no se ve el dibujo repetido
def cortes(z0, z1): k = [k * 2.2 for k in range(math.ceil(z0 / 2.2 + .15), math.floor(z1 / 2.2 - .15) + 1)]; return [z0] + k + [z1]


def suelo_losa(m, x0, x1, z0, z1, paso=3.0, dy=.08, mat='losa'):
    xs, zs = np.linspace(x0, x1, max(2, round((x1 - x0) / paso) + 1)), cortes(z0, z1)
    for a, b in zip(zs[:-1], zs[1:]):
        for c, d in zip(xs[:-1], xs[1:]): q = [V3(c, suelo(a) + dy, a), V3(c, suelo(b) + dy, b), V3(d, suelo(b) + dy, b), V3(d, suelo(a) + dy, a)]; m.quad(*q, mat, B, uv=uvl(q, (a + b) / 2))


def monton(x, z, sg):
    """Alto del cascote a los lados del paso"""
    al = np.abs(x); p = np.stack([x, x * 0 + 5 * sg, z], -1); n = ruido3(p, 1 / 17); n2 = ruido3(p + 40, 1 / 6.5); k = np.clip((al - 24.6) / 5.5, 0, 1); k = k * k * (3 - 2 * k); y = k * (.35 + 9.5 * np.clip(n - .36, 0, 1) ** 1.25 * 1.9 + n2 * .9); f = np.clip((al - 40) / 8, 0, 1) * np.clip((.30 - ruido3(p + 9, 1 / 26)) * 14, 0, 1); return y - f * 30


FILAS, HC = (118.0, 143.0, 168.0, 190.5), 50.0
def sala(m, hz, sg, g, agujeros, enteras):
    """Corona de columnas entre el pozo y el muro de fuera. sg −1 = entrada (con bóveda), +1 = salida (hundida)"""
    AM = 1.04; rin = 85.0 if sg < 0 else 99.0; of = 0 if sg < 0 else math.pi; E = lambda r, a, y: en(r, (np.asarray(a) + of) * RE, y); bien = lambda x, z: (abs(x) > 1)
    cols, anc = [], []
    for fi, r in enumerate(FILAS + (rin + 3.0, 199.0)):
        a0, da = 28.6 / r, 24.5 / r; L = [a0 + j * da for j in range(30) if a0 + j * da < AM + .1]
        for j, a in enumerate(L):
            for l in (-1, 1): anc.append(E(r, l * a, 0)); fi < 4 and abs(anc[-1][0]) < 104 and cols.append([fi, l * (j + 1), anc[-1], None])
    A = np.array(anc)[:, [0, 2]]; sube = lambda d: HC + 18.5 * np.sqrt(np.maximum(0, 1 - (1 - np.minimum(np.asarray(d, float) / 13.2, 1)) ** 2)) ** .9
    for c in cols:
        fi, j, p, _ = c; ent = enteras(fi, j, g); c[3] = ent; dentro_ag = any(math.hypot(p[0] - q[0], p[2] - q[1]) < q[2] * .8 for q in agujeros) if sg < 0 else False; c[3] = ent = ent and not dentro_ag; columna(m, p[0], p[2], 1.9, HC if ent else g.choice((g.uniform(7, 20), g.uniform(18, 42))), Y0, not ent, 7 if abs(p[0]) > 58 else 9, q=g, lejos=abs(p[0]) > 58)
    # bóveda de mampuesto: baja hasta cada columna y sube entre medias
    nr, na = int((201 - rin) / 3.6), int(2 * AM * 150 / 4.0); rr, aa = np.linspace(rin, 201, nr + 1), np.linspace(-AM, AM, na + 1); X = np.array([[E(r, a, 0) for a in aa] for r in rr]); d = np.sqrt(((X[:, :, None, [0, 2]] - A) ** 2).sum(-1)).min(-1); X[..., 1] = Y0 + sube(d) + (ruido3(X * [1, 0, 1] + 7, 1 / 5.0) - .5) * 1.5; C = (X[:-1, :-1] + X[1:, :-1] + X[:-1, 1:] + X[1:, 1:]) / 4; hay = np.ones(C.shape[:2], bool)
    for x, z, rad in agujeros: hay &= np.hypot(C[..., 0] - x, C[..., 2] - z) + (ruido3(C * [1, 0, 1] + 3, 1 / 7.0) - .5) * 15 > rad
    N = np.cross(np.gradient(X, axis=1), np.gradient(X, axis=0)); N /= np.linalg.norm(N, axis=2, keepdims=True); N *= np.where(N[..., 1:2] > 0, -1, 1); uv = np.stack([X[..., 0], X[..., 2]], -1) / 8.0
    ii, jj = np.nonzero(hay); q = [(ii, jj), (ii, jj + 1), (ii + 1, jj + 1), (ii + 1, jj)]; P = np.stack([X[a, b] for a, b in q], 1); Nq = np.stack([N[a, b] for a, b in q], 1); Uq = np.stack([uv[a, b] for a, b in q], 1); t = np.array([[0, 1, 2], [0, 2, 3]]); T = P[:, t].reshape(-1, 3, 3); fn = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); inv = fn[:, 1] > 0; NN, UU = Nq[:, t].reshape(-1, 3, 3), Uq[:, t].reshape(-1, 3, 2)
    for Q in (T, NN, UU): Q[inv] = Q[inv][:, ::-1]
    m.tris(T, 'ladrillo', B, NN, UU)
    for i, j in zip(ii, jj):          # canto de los agujeros
        for di, dj, (a, b) in ((-1, 0, ((i, j), (i, j + 1))), (1, 0, ((i + 1, j), (i + 1, j + 1))), (0, -1, ((i, j), (i + 1, j))), (0, 1, ((i, j + 1), (i + 1, j + 1)))):
            u, v = i + di, j + dj
            if not (0 <= u < hay.shape[0] and 0 <= v < hay.shape[1]) or hay[u, v]: continue
            p, q_ = X[a], X[b]; e = V3(0, g.uniform(2.2, 4.4), 0); f = (p, q_, q_ + e, p + e); n = np.cross(f[1] - f[0], f[2] - f[0]); m.quad(*(f if np.dot(n, C[i, j] - p) < 0 else f[::-1]), 'roja' if g.random() < .3 else 'ladrillo', (.95, .91, .87))
    # arcos entre columnas: dovelas rojas y blancas
    por = {(fi, j): p for fi, j, p, e in cols if e}
    def nervio(p, q_, t0=0.0, t1=1.0):
        L = math.hypot(*(q_ - p)[[0, 2]]); n = max(5, int(L / 2.5)); dd = unit((q_ - p) * V3(1, 0, 1)); s = V3(-dd[2], 0, dd[0]) * 1.15
        f = lambda t: p * V3(1, 0, 1) + (q_ - p) * V3(1, 0, 1) * t + V3(0, Y0 + float(sube(min(t, 1 - t) * L)) - 1.3, 0)
        for k in range(n):
            a, b = k / n, (k + 1) / n
            if a < t0 or b > t1: continue
            x, y = f(a), f(b); up = V3(0, 2.7, 0); mt, c = ('roja', np.array(RJ) * g.uniform(.8, 1.05)) if k % 2 else ('sillar', np.array(B) * g.uniform(.86, 1.02)); m.quad(x + s, y + s, y - s, x - s, mt, c * .9) if np.cross(y - x, -2 * s)[1] < 0 else m.quad(x - s, y - s, y + s, x + s, mt, c * .9)
            for w in (s, -s): h = (x + w, y + w, y + w + up, x + w + up); m.quad(*(h if np.dot(np.cross(h[1] - h[0], h[2] - h[0]), w) > 0 else h[::-1]), mt, c)
            if sg > 0: h = (x + s + up, y + s + up, y - s + up, x - s + up); m.quad(*(h if np.cross(h[1] - h[0], h[2] - h[0])[1] > 0 else h[::-1]), mt, c)
            if (a <= t0 + 1e-6 and t0 > 0) or (b >= t1 - 1.2 / n and t1 < 1): w = y if t1 < 1 else x; dr = dd if t1 < 1 else -dd; h = (w + s, w - s, w - s + up, w + s + up); m.quad(*(h if np.dot(np.cross(h[1] - h[0], h[2] - h[0]), dr) > 0 else h[::-1]), 'roja', (.8, .76, .74))
    for (fi, j), p in por.items():
        for k in ((fi + 1, j), (fi, j + (1 if j > 0 else -1))):
            if k in por and (sg < 0 or g.random() < .6): nervio(p, por[k], *((0, 1) if sg < 0 or g.random() < .6 else (0, g.uniform(.2, .4))))
        if j == 1 and (fi, -1) in por: nervio(p, por[(fi, -1)], *((0, 1) if (sg < 0 and fi != 2) or fi == 1 else (0, .34))); (sg > 0 and fi != 1 or sg < 0 and fi == 2) and nervio(p, por[(fi, -1)], .72, 1)
    # suelo: losas en el paso y cascote a los lados
    P3 = 2.6; xs = np.arange(24.6, 128, P3)
    for l in (-1, 1):
        z0, z1 = (240.0, 460.0) if sg < 0 else (440.0, 652.0); zs = np.arange(z0, z1, P3); XX, ZZ = np.meshgrid(l * xs, zs); Y = Y0 + .06 + monton(XX, ZZ, sg); X = np.stack([XX, Y, ZZ], -1); c = (X[:-1, :-1] + X[1:, 1:]) / 2; ra = np.hypot(c[..., 0], c[..., 2] - CZ); an_ = np.arctan2(np.abs(c[..., 0]), (CZ - c[..., 2]) * -sg); ok = (ra > rin - 1) & (ra < 201) & (an_ < AM + .02); N = np.cross(np.gradient(X, axis=0), np.gradient(X, axis=1)); N /= np.linalg.norm(N, axis=2, keepdims=True); N *= np.where(N[..., 1:2] < 0, -1, 1); i, j = np.nonzero(ok); q = [(i, j), (i, j + 1), (i + 1, j + 1), (i + 1, j)]; P = np.stack([X[a, b] for a, b in q], 1)[:, t]; NN = np.stack([N[a, b] for a, b in q], 1)[:, t]; liso = c[i, j, 1] - Y0 < .85
        for sel, mt, e in ((liso, 'losa', 6.6), (~liso, 'escombro', 8.0)):
            T, M_ = P[sel].reshape(-1, 3, 3).copy(), NN[sel].reshape(-1, 3, 3).copy()
            if len(T) == 0: continue
            inv = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0])[:, 1] < 0; T[inv] = T[inv][:, ::-1]; M_[inv] = M_[inv][:, ::-1]; m.tris(T, mt, B, M_, T[..., [0, 2]] / e)
    for _ in range(150):
        r, a = g.uniform(rin + 4, 196), g.uniform(-AM, AM) * g.random() ** .5; p = E(r, a, 0)
        if abs(p[0]) < 27.5: continue
        e = g.choice((g.uniform(.7, 1.6), g.uniform(1.2, 3.6))); y = float(monton(p[0], p[2], sg))
        if y > -3: bloque(m, V3(p[0], Y0 + y + e * .22, p[2]), e * 1.3, e * .8, e, ('sillar', 'sillar', 'roja', 'ladrillo')[g.integers(4)], (g.uniform(0, 6.3), g.uniform(-.35, .35)))
    zz = (pl.ZN0 + 2, pl.ZN1 - 4) if sg < 0 else (pl.ZG0 + 3, pl.ZG1 - 4)
    for l in (-1, 1):         # murete roto al borde del paso
        z = zz[0]
        while z < zz[1]:
            L = min(g.uniform(1.6, 5.0), zz[1] - z + .1); f = g.random(); h = g.uniform(.35, 1.2) if f < .45 else g.uniform(1.2, 2.4)
            if f < .78: m.caja(*sorted((l * 24.7, l * 25.8)), Y0 - .2, Y0 + h, z, z + L, 'sillar' if g.random() < .75 else 'roja', np.array(B) * g.uniform(.84, 1.02), 'a')
            elif f < .9: bloque(m, V3(l * 25.4, Y0 + .4, z + L / 2), 1.3, 1.0, 1.7, 'sillar', (g.uniform(0, 6.3), g.uniform(-.4, .4)))
            z += L
        for fi, r in enumerate(FILAS[:3]):       # pebeteros con fuego
            p = E(r, l * 26.8 / r, 0) + V3(0, 0, 4.6)
            if (fi + (l > 0) + (sg > 0)) % 2: continue
            m.torno([(.9, 0), (.35, .5), (.28, 2.6), (1.0, 3.2), (1.15, 3.9)], (p[0], Y0, p[2]), 8, 'roja', (.42, .38, .38), liso=False); [m.torno([(a, 3.6), (a * 1.15, 4.0 + h * .12), (a * .62, 4.0 + h * .5), (0, 4.0 + h)], (p[0] + dx, Y0, p[2] + dz), 6, 'luz', np.array([(1.0, .34, .08), (1.0, .60, .20), (1.0, .78, .40), (1.0, .88, .62)])) for a, h, dx, dz in ((.52, 3.4, 0, .1), (.40, 2.2, .45, -.2), (.42, 2.5, -.42, -.15), (.34, 1.6, .1, .55))]; LUC.append((p[0] - l * 1.6, Y0 + 5.6, p[2], 13, 6.6, 2.3, 34.0))
    for x, z, rad in (agujeros[:3] + agujeros[5:] if sg < 0 else ()):         # el sol cae por los agujeros de la bóveda
        a = V3(x, Y0 + 72, z); d3 = unit(a - SOL); b = a + d3 * (70 / -d3[1])
        for k in range(3): u = V3(math.cos(k * math.pi / 3), 0, math.sin(k * math.pi / 3)) * rad * .8; hz.quad(a - u, a + u, b + u, b - u, 'haz', np.array([[.30, .28, .235]] * 2 + [[.05, .05, .04]] * 2), uv=[(0, 0), (1, 0), (1, 1), (0, 1)])
    # tabiques que cierran la corona por los lados
    for l in (-1, 1):
        a = l * AM; o = E(rin, a, 0); q_ = E(200.5, a, 0); L = np.linalg.norm(q_ - o); u = unit(q_ - o); T = lambda s: 78 if sg < 0 else 52 + 26 * math.sin(s * .07 + 1) - 20 * math.exp(-((s - 40) / 14) ** 2); po = escalones(T, 0, L, -14, (4, 8), 3.0, g); hu = unary_union([vano(L * (k + .5) / 4, 8.0, 5, 36, 9) for k in range(4)]); n = np.cross(u, V3(0, 1, 0)); den = E(150, a * .9, 0) - E(150, a, 0)
        if np.dot(n, den) < 0: o, u = q_, -u; po = shapely.affinity.scale(po, -1, 1, origin=(L / 2, 0)); hu = shapely.affinity.scale(hu, -1, 1, origin=(L / 2, 0)); n = -n
        m.panel(po.difference(hu), o, u, V3(0, 1, 0), 'sillar', (.93, .90, .86), fondo=5.0, mat_f='roja', col_f=(.7, .66, .64)); m.panel(hu.intersection(po), o - n * 5, u, V3(0, 1, 0), 'ladrillo', (.34, .30, .29))
    return cols


RW, ZW = 82.0, 452.0
def pozo(m, hz):
    g = np.random.default_rng(5); W = dict(Rf=RW, cz=ZW); n = 20; wb = math.tau * RW / n; s0, s1 = -wb / 2, math.tau * RW - wb / 2; nv, yb = 22.0, -86.0
    def T(s): a = s / RW; b = 122 + 26 * math.sin(a * 2 + .6) + 9 * math.sin(a * 5) + 5 * math.sin(a * 11 + 2); return b - sum(d * math.exp(-abs(((a - c + math.pi) % math.tau - math.pi) / w) ** 2.4) for c, w, d in ((2.62, .30, 62), (3.75, .22, 34), (1.35, .28, 46), (5.2, .3, 50)))
    muro = escalones(T, s0, s1, yb, (2.2, 5.0), 2.0, g); PU = [unary_union([vano(c, 17.3, Y0, 30, 16), dientes(mancha(c + k * 11, 46, 10, 8, g), 2.0, 3.4, g)]).buffer(0) for c, k in ((0, -1), (10 * wb, 1))]
    osc, pas, L = [], [], []
    for i in range(n):
        for k in range(12):
            y = yb + k * nv; c = i * wb
            if (i in (0, 10) and -16 < y < 58) or (i in (1, 9, 11, 19) and False) or y + 17 > T(c) or g.random() < .10: continue
            fr = min(abs(c), abs(c - 10 * wb), abs(c - 20 * wb)) / RW; h = vano(c, 7.6, y + 2.4, y + 9.4, 9); (pas if (0 < y < 50 and fr < 1.0) or y > 62 else osc).append(h); L.append((c, y + 9.4, y))
    hund = [dientes(mancha(s, y, a, b, g), 2.4, 4.0, g) for s, y, a, b in ((118, 88, 15, 17), (205, 66, 19, 12), (330, 92, 14, 20), (420, 40, 13, 10), (75, 30, 9, 9), (300, -6, 14, 9), (160, -20, 12, 10))]; PAS = unary_union(pas + hund + PU).intersection(muro).buffer(0); O = unary_union(osc).difference(PAS).intersection(muro).buffer(0); P = muro.difference(unary_union([PAS, O])).buffer(0); borde = lambda a, b: max(a[1], b[1]) < yb + .5 or (abs(a[0] - b[0]) < .01 and (abs(a[0] - s0) < .05 or abs(a[0] - s1) < .05))
    des = unary_union([dientes(mancha(g.uniform(s0, s1), g.uniform(-60, 110), g.uniform(4, 11), g.uniform(4, 10), g), 1.6, 2.8, g) for _ in range(34)]); sano = unary_union([box(s0, yb + k * nv + 17.6, s1, yb + k * nv + nv - 1.0) for k in range(2, 9)])      # azulejo que aún aguanta en lo alto de cada piso
    curvo(m, P, RW, 'sillar', B, False, 13.0, **W); curvo(m, P.intersection(sano).difference(des), RW - .22, 'azulejo', B, False, 13.0, **W); canto(m, PAS, RW, 94, 'ladrillo', (.94, .90, .86), True, 7.0, sin=borde, **W); canto(m, O, RW, 90, 'ladrillo', (.80, .76, .73), True, 7.0, sin=borde, **W); canto(m, muro, RW, 94, 'roja', (.92, .87, .84), False, 7.0, sin=borde, **W); curvo(m, O.buffer(.3), 90, 'ladrillo', (.36, .31, .30), False, 13.0, **W)
    lados = unary_union([box(s0, -4, 1.25 * RW, 200), box(math.pi * RW - 1.25 * RW, -4, math.pi * RW + 1.25 * RW, 200), box(math.tau * RW - 1.25 * RW, -4, s1, 200)]); curvo(m, muro.difference(PAS).intersection(lados), 94, 'sillar', B, True, 13.0, **W)
    for c, ys, y in L: vv = lambda s, yy: shapely.contains_xy(P, s, yy); y > -50 and arco(m, c, ys, 7.6, 1.7, RW, .4, 7, 'roja', .22, None, False, q=g, vale=vv, tapas=False, **W)
    for c, k in ((0, 0), (10 * wb, 1)): arco(m, c, 30, 17.3, 2.6, RW, .7, 21, 'roja', .10, Y0, False, q=g, vale=lambda s, y, p=PU[k]: not shapely.contains_xy(p, s, y), blanco=True, **W); arco(m, c, 30, 17.3, 2.6, 94, .7, 21, 'roja', .14, Y0, True, q=g, vale=lambda s, y, p=PU[k]: not shapely.contains_xy(p, s, y), blanco=True, **W)
    for k in range(2, 10):          # imposta roja de cada piso, a trozos
        for i in range(n):
            if g.random() < .30: continue
            y = yb + k * nv - .4; a, b = (0, 1) if g.random() < .6 else sorted((g.uniform(0, .45), g.uniform(.55, 1))); p = box(s0 + (i + a) * wb, y, s0 + (i + b) * wb, y + 1.7).intersection(P); curvo(m, p, RW - 1.3, 'roja', RJ, False, 13.0, **W); canto(m, p, RW - 1.3, RW, 'roja', (.8, .76, .74), False, 7.0, **W)
    y = Y0; gx, gz = 0.0, ZW
    for z0, z1 in ((gz - pl.DP - .3, gz - pl.PLAT + 2.5), (gz + pl.PLAT - 2.5, gz + pl.DP + .3)):      # puentes de piedra hasta el centro
        w = 16.4; suelo_losa(m, -w, w, z0, z1, 2.6)
        for s in (-1, 1):
            o, ux = V3(s * w, 0, 0), V3(0, 0, -s); q = lambda z: -s * z; c = (z0 + z1) / 2; L_ = z1 - z0; po = Polygon([(q(z0), y - 26), (q(z0), y + .1), (q(z1), y + .1), (q(z1), y - 26)]).buffer(0); cu = Polygon([(q(c) + L_ * .46 * math.cos(t), y - 27 + 23.5 * math.sin(t)) for t in np.linspace(0, math.pi, 15)] + [(q(c) - L_ * .46, y - 30), (q(c) + L_ * .46, y - 30)]); m.panel(po.difference(cu), o, ux, V3(0, 1, 0), 'sillar', B, fondo=2 * w if s > 0 else 0, mat_f='ladrillo', col_f=(.75, .72, .7)); z = z0
            while z < z1 - .5: l = min(g.uniform(1.4, 4.0), z1 - z); f = g.random(); f < .8 and m.caja(*sorted((s * (w - .1), s * (w + .8))), y - .8, y + (g.uniform(.3, .9) if f < .4 else g.uniform(.9, 2.0)), z, z + l, 'roja' if g.random() < .3 else 'sillar', np.array(B) * g.uniform(.84, 1.02)); z += l
    rs, Na = [pl.PED - 1, 14, 19, 24.4, 28.5, 32.8, pl.PLAT], 48; T2 = lambda p: (.5 + (p[0] - gx) / 50.0, .5 + (p[2] - gz) / 50.0); f = lambda r, k, dy=.1: V3(gx + r * math.cos(k * math.tau / Na), y + dy, gz + r * math.sin(k * math.tau / Na))
    for k in range(Na):
        for r0, r1 in zip(rs[:-1], rs[1:]): q = [f(r0, k), f(r0, k + 1), f(r1, k + 1), f(r1, k)]; mo = r1 < 24.5; m.quad(*q, 'mosaico' if mo else 'losa', B, uv=[T2(v) if mo else (v[0] / 6.6, v[2] / 6.6) for v in q])
        if abs(f(pl.PLAT, k + .5)[0]) > 15.5: h = g.uniform(.3, .7) if g.random() < .6 else g.uniform(.9, 2.2); q = [f(pl.PLAT, k, 0), f(pl.PLAT, k + 1, 0), f(pl.PLAT, k + 1, h), f(pl.PLAT, k, h)]; c = np.array(B) * g.uniform(.82, 1.0); mt = 'roja' if g.random() < .35 else 'sillar'; m.quad(*q[::-1], mt, c); m.quad(f(pl.PLAT + 1.2, k, h), f(pl.PLAT + 1.2, k + 1, h), f(pl.PLAT, k + 1, h), f(pl.PLAT, k, h), mt, c)if np.cross(f(pl.PLAT + 1.2, k + 1, h) - f(pl.PLAT + 1.2, k, h), f(pl.PLAT, k + 1, h) - f(pl.PLAT + 1.2, k, h))[1] > 0 else m.quad(f(pl.PLAT, k, h), f(pl.PLAT, k + 1, h), f(pl.PLAT + 1.2, k + 1, h), f(pl.PLAT + 1.2, k, h), mt, c); m.quad(f(pl.PLAT + 1.2, k, h), f(pl.PLAT + 1.2, k, -2.4), f(pl.PLAT + 1.2, k + 1, -2.4), f(pl.PLAT + 1.2, k + 1, h), mt, c * .9)
    m.torno([(24, FON - 14 - y), (17, -52), (15, -30), (19, -17), (29, -7), (pl.PLAT + 1.1, -2.4)], (gx, y, gz), 24, 'ladrillo', B); [m.torno([(r_, h - 1), (r_ + 1.2, h - .6), (r_ + 1.2, h + .6), (r_, h + 1)], (gx, y, gz), 24, 'roja', RJ, liso=False) for r_, h in ((16.2, -46), (15.2, -30), (22, -13.5))]
    pilar(m, g)
    for a, b, k in (((-34, 360, gz - 16), (-9, y, gz + 6), 1), ((-52, 360, gz + 10), (-22, y - 60, gz + 26), .8), ((-26, 360, gz - 50), (14, y - 60, gz - 34), .7)):
        a, b = V3(*a), V3(*b)
        for t in range(3): u = V3(math.cos(t * math.pi / 3), 0, math.sin(t * math.pi / 3)); hz.quad(a - u * 12, a + u * 12, b + u * 15, b - u * 15, 'haz', np.array([[.16, .15, .125]] * 2 + [[.03, .03, .02]] * 2) * k, uv=[(0, 0), (1, 0), (1, 1), (0, 1)])


def pilar(m, g):
    """El eje de la torre: un pilar redondo con la escalera enroscada, tronchado arriba, y lo que queda de los puentes"""
    rp = 8.4; W = dict(Rf=rp, cz=ZW); L = math.tau * rp; s0, s1 = 0.0, L; T = lambda s: 158 + 13 * math.sin(s / rp + .5) + 7 * math.sin(3 * s / rp); mu = escalones(T, s0, s1, 1.0, (1.4, 3.0), 1.5, g); paso = 27.0; hu = [vano(((t / math.tau + .12) % 1) * L, 1.0, 11 + paso * t / math.tau + 4, 11 + paso * t / math.tau + 7, 5) for t in np.arange(.8, 33, 1.7)]; hu = unary_union([h for h in hu if h.bounds[0] > .3 and h.bounds[2] < L - .3]); br = unary_union([dientes(mancha(L * u, y, 5, 7, g), 1.4, 2.4, g) for u, y in ((.22, 72), (.7, 118), (.45, 40))]); H = unary_union([hu, br]).buffer(0); P = mu.difference(H); bo = lambda a, b: max(a[1], b[1]) < 1.5 or (abs(a[0] - b[0]) < .01 and (abs(a[0]) < .05 or abs(a[0] - L) < .05))
    curvo(m, P, rp, 'sillar', B, True, 4.4, **W); canto(m, H.intersection(mu), rp, rp - 2.6, 'roja', (.72, .67, .65), True, 4.4, **W); canto(m, mu, rp, rp - 3, 'roja', (.9, .85, .82), False, 4.4, sin=bo, **W); curvo(m, box(0, 1, L, 172).intersection(mu.buffer(-.1)), rp - 2.6, 'roja', (.42, .38, .37), True, 4.4, **W); cen = V3(0, 0, ZW)
    m.torno([(pl.PED + .4, -.1), (pl.PED + .4, 1.6), (pl.PED - .3, 2.2), (rp + .1, 4.6)], (0, Y0, ZW), 16, 'roja', RJ, liso=False)
    for y in (30, 58, 86, 112, 140): m.torno([(rp - .1, y - 1), (rp + .9, y - .6), (rp + .9, y + .6), (rp - .1, y + 1)], (0, 0, ZW), 16, 'roja', RJ, liso=False)
    for k in range(214):          # escalera de caracol por fuera, con tramos caídos
        t = k * .165; h = 13 + paso * t / math.tau
        if (k // 17) % 6 == 4 or h > 150 or g.random() < .03: continue
        a0, a1 = t, t + .15; q = [cen + V3(-r * math.sin(a), h, -r * math.cos(a)) for r, a in ((rp - .2, a0), (rp + 4.0, a0), (rp + 4.0, a1), (rp - .2, a1))]; b = [v - V3(0, 1.15, 0) for v in q]; ct = (sum(q) + sum(b)) / 8; mt = 'sillar' if k % 4 else 'roja'; c = np.array(B) * g.uniform(.84, 1.03)
        for F in ((q[0], q[1], q[2], q[3]), (b[0], b[1], b[2], b[3]), (q[0], q[1], b[1], b[0]), (q[1], q[2], b[2], b[1]), (q[2], q[3], b[3], b[2])): n = np.cross(F[1] - F[0], F[2] - F[0]); m.quad(*(F if np.dot(n, sum(F) / 4 - ct) > 0 else F[::-1]), mt, c)
    def puente(a, y, t0, t1, w=3.2, r0=rp - .5, r1=RW + .5):
        """Puente en arco de r0 (pilar) a r1 (muro); solo queda de t0 a t1"""
        d = V3(-math.sin(a), 0, -math.cos(a)); l = V3(-d[2], 0, d[0]); LL = r1 - r0; ts = np.linspace(t0, t1, max(3, int((t1 - t0) * LL / 3))); f = lambda t: 2.0 + 13 * abs(2 * t - 1) ** 2.3; Q = lambda t, v, u: cen + d * (r0 + LL * t) + l * u + V3(0, y + v, 0)
        for a_, b_ in zip(ts[:-1], ts[1:]):
            c = np.array(B) * g.uniform(.88, 1.02)
            for F, nn, mt in (((Q(a_, 0, -w), Q(b_, 0, -w), Q(b_, 0, w), Q(a_, 0, w)), V3(0, 1, 0), 'losa'), ((Q(a_, -f(a_), -w), Q(b_, -f(b_), -w), Q(b_, -f(b_), w), Q(a_, -f(a_), w)), V3(0, -1, 0), 'roja'), ((Q(a_, 0, w), Q(b_, 0, w), Q(b_, -f(b_), w), Q(a_, -f(a_), w)), l, 'sillar'), ((Q(a_, 0, -w), Q(b_, 0, -w), Q(b_, -f(b_), -w), Q(a_, -f(a_), -w)), -l, 'sillar')): n = np.cross(F[1] - F[0], F[2] - F[0]); m.quad(*(F if np.dot(n, nn) > 0 else F[::-1]), mt, c)
            for s in (-1, 1):
                if g.random() < .72: h = g.uniform(.6, 1.9); p, q = Q(a_, 0, s * (w - .3)), Q(b_, 0, s * (w - .3)); m.barra(p + V3(0, h / 2, 0), q + V3(0, h / 2, 0), .6, h, 'sillar', c)
        for t, s in ((t0, -1), (t1, 1)):
            if 0 < t < 1: F = (Q(t, 0, -w), Q(t, 0, w), Q(t, -f(t), w), Q(t, -f(t), -w)); n = np.cross(F[1] - F[0], F[2] - F[0]); m.quad(*(F if np.dot(n, d * s) > 0 else F[::-1]), 'roja', (.85, .8, .78))
    puente(math.pi / 2 + .12, 46, 0, 1); puente(-math.pi / 2 - .1, 68, 0, 1); puente(-math.pi / 2 + .55, 46, 0, .42); puente(-math.pi / 2 + .55, 46, .78, 1); puente(math.pi - .75, 90, 0, .36); puente(math.pi - .75, 90, .70, 1); puente(.62, 112, 0, .30); puente(math.pi + .6, 24, .72, 1); puente(math.pi / 2 - .5, 90, .62, 1)


def casco(m):
    """La torre hueca vista desde dentro: muro altísimo con arcos ciegos, huecos por donde entra el cielo y restos de los pisos"""
    g = np.random.default_rng(9); base = box(S0, -14, S1, 700); H = unary_union([BR, PASOS]).buffer(0); ni = []
    for i in range(NB):
        for y in NIV:
            for d in (-13.5, 13.5):
                if g.random() < .86 and y + 40 < cima(i * WB + d) - 8: ni.append((i * WB + d, y + 25))
    NI = unary_union([vano(s, 8.0, y - 22, y, 5) for s, y in ni]).difference(H.buffer(.6)).buffer(0); N = NUCLEO.intersection(base); borde = lambda a, b: max(a[1], b[1]) < -13 or (abs(a[0] - b[0]) < .01 and (abs(a[0] - S0) < .05 or abs(a[0] - S1) < .05))
    curvo(m, N.difference(unary_union([H, NI])), RI, 'k_sil_g', B, False); canto(m, H.intersection(N), RI, 206, 'k_sil_g', (.90, .86, .82), True, sin=borde); canto(m, N, RI, 206, 'k_roja', (.95, .9, .87), False, sin=borde); canto(m, NI, RI, 205, 'k_sil_g', (.8, .76, .74), True); curvo(m, NI, 205, 'k_sil_g', (.50, .45, .43), False)
    for k, p in enumerate(PUERTAS): canto(m, p, RI, RE - 4.5, 'ladrillo', B, True, 5.0)
    for y in [n - 6 for n in NIV[1:]]:          # lo que queda de cada piso
        s = S0
        while s < S1 - 6:
            w = min(g.uniform(14, 46), S1 - s); t = min(float(cima(s)), float(cima(s + w)))
            if g.random() < .60 and y < t - 14:
                n = max(2, int(w / 8)); ss = np.linspace(s, s + w, n + 1); d = g.uniform(4, 15) * (.55 + .6 * np.sin(np.linspace(.35, 2.7, n + 1))) + g.uniform(-1.5, 1.5, n + 1)
                for a, b, da, db in zip(ss[:-1], ss[1:], d[:-1], d[1:]):
                    q = [en(RI + .3, a, y), en(RI + .3, b, y), en(RI - db, b, y), en(RI - da, a, y)]; e = V3(0, 2.4, 0); c = np.array(B) * g.uniform(.86, 1.0)
                    for F, nn in ((q, V3(0, 1, 0)), ([v - e for v in q], V3(0, -1, 0)), ((q[3], q[2], q[2] - e, q[3] - e), V3(0, 0, CZ) - q[3])): n_ = np.cross(F[1] - F[0], F[2] - F[0]); m.quad(*(F if np.dot(n_, nn) > 0 else F[::-1]), 'k_roja' if nn[1] < .5 else 'k_sil_g', c)
            s += w


def dentro():
    m, k, hz = Malla(), Malla(), Malla(); LUC.clear(); suelo_losa(m, -26.0, 26.0, pl.ZF - 1.0, 362.0, 2.4); suelo_losa(m, -17.4, 17.4, 362.0, pl.POZO[1] - pl.DP, 2.4); suelo_losa(m, -17.4, 17.4, pl.POZO[1] + pl.DP, 543.0, 2.4); suelo_losa(m, -26.0, 26.0, 543.0, pl.ZS + 1.0, 2.4)
    sala(m, hz, -1, np.random.default_rng(21), ((-19, 309, 17), (-66, 284, 13), (62, 336, 14), (108, 366, 14), (-96, 350, 13), (44, 276, 9), (-52, 340, 10)), lambda fi, j, g: abs(j) == 1 or g.random() < .84)
    sala(m, hz, 1, np.random.default_rng(22), ((-40, 610, 78), (40, 640, 56), (0, 575, 30), (-90, 560, 60), (70, 610, 22)), lambda fi, j, g: (fi in (1, 3) and abs(j) == 1) or (j > 0 and g.random() < .55) or g.random() < .3)
    pozo(m, hz); casco(k); D = np.linalg.norm(SOL - V3(0, 7, 445)); [LUC.append((x, 44, z, 7.5, 7.6, 8.0, 80.0)) for x, z in ((0, 262), (0, 334), (56, 300), (-56, 300))]; LUC.append((*SOL, *(np.array((5.6, 5.15, 4.5)) * (1 + D * D * .045)), 1e6)); return m, k, hz


if __name__ == '__main__': import time; t = time.time(); a, a2 = fuera(); print('viaductos', a.n_tri(), 'piel', a2.n_tri(), round(time.time() - t, 1)); b, k, c = dentro(); print('dentro', b.n_tri(), 'casco', k.n_tri(), 'haz', c.n_tri(), 'luces', len(LUC), round(time.time() - t, 1))
