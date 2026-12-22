"""La gruta de cristal: vestíbulo con luciérnagas, sala de los gigantes con lagos turquesa, puente de piedra entre cascadas, geoda de
amatista con el cristal madre, bosque de setas que brillan y salida por detrás de una cortina de agua."""
import math, sys, os, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.path.insert(1, os.path.dirname(os.path.abspath(__file__)) + '/../ciudad')
from shapely.geometry import Polygon, Point, box
import malla as MM; from malla import *
import planog as pl; from planog import suelo, eje, ancho; from ruido import ruido3
ESCALA.update(roca=13.0, piso=11.0, monte=30.0, agata=1.0, cristal=1.0, agua_g=1.0, cae=1.0)
R = np.random.default_rng(23); LUC = []
ROC = np.array((.78, .76, .86)); U = lambda a, b: R.uniform(a, b)
_z = np.arange(-60, 900.0)
def _s(k, s=6.0): from scipy.ndimage import gaussian_filter1d; return gaussian_filter1d(np.interp(_z, [a for a, _ in k], [b for _, b in k]), s)
_W = _s([(-60, 25), (0, 25), (24, 22), (100, 21.5), (130, 46), (160, 60), (320, 60), (345, 44), (368, 38), (424, 38), (446, 34), (612, 26), (634, 40), (735, 42), (766, 22), (808, 20.5), (pl.ZF, 24), (900, 22)], 5.0)
_H = _s([(-60, 27), (0, 27), (30, 21), (100, 17), (130, 34), (165, 45), (315, 44), (350, 34), (420, 34), (446, 30), (612, 24), (640, 27), (730, 26), (768, 16), (808, 15.5), (pl.ZF, 21), (900, 20)], 5.0)
_gz = np.clip(1 - ((_z - pl.GEO[1]) / pl.GEO[2]) ** 2, 0, 1); _W = np.maximum(_W, pl.GEO[2] * np.sqrt(_gz)); _H = np.maximum(_H, 55 * np.sqrt(_gz))
_F = _s([(-60, .6), (104, .6), (128, 7), (345, 7), (362, 26), (428, 26), (448, 6), (610, 5), (636, 4.5), (738, 4.5), (758, .6), (900, .6)], 3.0)      # cuánto baja el suelo a los lados del camino
W, H, FO = (lambda z: np.interp(z, _z, _W)), (lambda z: np.interp(z, _z, _H)), (lambda z: np.interp(z, _z, _F))
TIP = {'azul': ((.16, .52, 1.0), (.70, .95, 1.0)), 'violeta': ((.42, .16, .92), (.86, .70, 1.0)), 'rosa': ((.95, .18, .62), (1.0, .78, .94)), 'verde': ((.08, .85, .60), (.75, 1.0, .85)), 'selenita': ((.62, .80, 1.0), (.97, 1.0, 1.0)), 'oro': ((1.0, .55, .10), (1.0, .93, .62))}


def base3(d):
    d = unit(np.asarray(d, float)); u = unit(np.cross(d, [0, 0, 1.0]) if abs(d[2]) < .9 else np.cross(d, [1.0, 0, 0])); return np.stack([u, d, np.cross(u, d)], 1)


def cristal(m, p, d, L, r, tip='azul', n=6, luz=1.0, punta=.22):
    """Prisma con punta: caras de distinto tono, base oscura y punta casi blanca"""
    c0, c1 = np.array(TIP[tip][0]), np.array(TIP[tip][1]); B = base3(d); a = np.arange(n) * math.tau / n + U(0, 1); k = np.array([U(.8, 1.15) for _ in range(n)]); ap = V3(U(-.35, .35) * r, L, U(-.35, .35) * r)
    A = [V3(math.cos(t) * r * q, 0, math.sin(t) * r * q) for t, q in zip(a, k)]; M_ = [V3(v[0] * .93, L * (1 - punta * U(.7, 1.3)), v[2] * .93) for v in A]; P = np.asarray(p, float); f = lambda v: B @ v + P
    for i in range(n):
        j = (i + 1) % n; s = [.62, 1.0, .74, 1.12, .84, .95, .70, 1.05][(i + int(L * 7)) % 8] * luz; s = .90 * luz + .10 * s if tip == 'selenita' else s
        cb, cm, cp = (c0 * (.80 if tip == 'selenita' else .50) + c1 * .02) * s, (c0 * .80 + c1 * .30) * s, (c0 * .25 + c1 * .85) * min(1.15, s * 1.15)
        m.quad(f(A[j]), f(A[i]), f(M_[i]), f(M_[j]), 'cristal', np.array([cb, cb, cm, cm]).clip(0, 1), uv=[(0, 0)] * 4); q = np.array([[f(M_[j]), f(M_[i]), f(ap)]]); m.tris(q, 'cristal', np.array([[cm * 1.15, cm * 1.15, cp]]).clip(0, 1), uv=np.zeros((1, 3, 2)))


HALOS = []
def racimo(m, p, d, e, tip, n=7, abre=.55, luz=1.0, foco=None):
    d = unit(np.asarray(d, float))
    for j in range(n):
        q = unit(d + np.array([U(-1, 1), U(-1, 1), U(-1, 1)]) * (abre if j else .12)); L = e * (U(.9, 1.15) if j == 0 else U(.35, .85)); cristal(m, np.asarray(p) + (q - d) * e * .22 - d * e * .05, q, L, L * U(.11, .17), tip, 6 if e > 1.5 else 5, luz * U(.85, 1.1))
    if foco: c = np.array(TIP[tip][0]) * .75 + np.array(TIP[tip][1]) * .25; LUC.append((*(np.asarray(p) + d * e * .75), *(c * foco), 9 + e * 6.5)); HALOS.append((*(np.asarray(p) + d * e * .55), e * 1.9, *(np.array(TIP[tip][0]) * .75)))


# ------------------------------------------------------------ roca
def seccion(z, t):
    w, h, b = W(z), H(z), FO(z) + 1.0; a = math.pi * t; c, s = np.cos(a), np.sin(a); ex = 2.5; k = 1 / (np.abs(c) ** ex + np.abs(s) ** ex) ** (1 / ex); cen = eje(z) * np.clip((62 - w) / 30, 0, 1) if w > 32 else eje(z)
    return cen + c * k * w, suelo(z) - b + s * k * (h + b)


def casco():
    zs = np.unique(np.concatenate([np.arange(-6, 126, 4.0), np.arange(126, 450, 5.5), np.arange(450, 610, 4.6), np.arange(610, pl.ZF + 6.1, 4.4)])); t = np.linspace(0, 1, 40); X = np.zeros((len(zs), 40, 3))
    for i, z in enumerate(zs): x, y = seccion(z, t); X[i] = np.stack([x, y, np.full(40, z)], 1)
    cen = np.stack([eje(zs), suelo(zs) + H(zs) * .35, zs], 1)[:, None]; d = X - cen; d[..., 2] = 0; d /= np.linalg.norm(d, axis=2, keepdims=True); am = np.interp(W(zs), [18, 24, 60], [2.6, 4.2, 12.0])[:, None]; n1, n2, n3 = ruido3(X, .05) - .5, ruido3(X, .13) - .5, ruido3(X, .33) - .5
    borde = np.clip((zs + 6) / 14, 0, 1) * np.clip((pl.ZF + 6 - zs) / 14, 0, 1); f = (n1 * am + n2 * am * .55 + n3 * am * .16) * borde[:, None]; pie = np.clip(np.minimum(t, 1 - t) / .06, .25, 1)[None]; f = np.maximum(f * pie, -am * .42); X = X + d * f[..., None]; X[..., 2] += n2 * am * .5 * borde[:, None]
    est = .88 + .11 * np.sin(X[..., 1] * .75 + n1 * 7 + X[..., 2] * .03) + .34 * n3 + .20 * n2; C = ROC * est[..., None]; hu = np.clip((X[..., 1] - (suelo(X[..., 2]) + 2)) / 14, 0, 1)[..., None]; C = C * (.82 + .18 * hu); return zs, X, C


def camino(m):
    zs = np.arange(-6, pl.ZF + 8.1, 3.4); us = np.array([-1.0, -.72, -.36, 0, .36, .72, 1.0])
    def F(z, u, dy=0.0, ex=0.0): e, a = eje(z), ancho(z); x = e + u * a + np.sign(u) * ex; return V3(x + (ruido3((z, u * 9, 0), .3) - .5) * (2.0 if ex else 0), suelo(z) + .09 - dy + (0 if ex == 0 else (ruido3((z, u * 5, 4), .4) - .5) * 1.0), z)
    for z0, z1 in zip(zs[:-1], zs[1:]):
        ge = pl.GEO[1] - 62 < (z0 + z1) / 2 < pl.GEO[1] + 62; mat = 'agata' if ge else 'piso'; uv = lambda q: [((v[0] - pl.GEO[0]) / 104 + .5, (v[2] - pl.GEO[1]) / 104 + .5) for v in q]
        for a, b in zip(us[:-1], us[1:]):
            q = [F(z0, a), F(z1, a), F(z1, b), F(z0, b)]; m.quad(*q, mat, (1, 1, 1) if ge else ROC * (.98 + .14 * (ruido3((z0, a * 8, 2), .2) - .5)), uv=uv(q) if ge else None)
        fo = FO((z0 + z1) / 2)
        if fo > 1.5 and not (360 < z0 < 428) and not (450 < z0 < 606):
            for s in (-1, 1):
                for (e0, d0), (e1, d1) in (((0, 0), (1.6, .5)), ((1.6, .5), (3.4, 2.6)), ((3.4, 2.6), (6.0, fo + 1.0))):
                    q = [F(z0, s, d0, e0), F(z1, s, d0, e0), F(z1, s, d1, e1), F(z0, s, d1, e1)]; m.quad(*(q if s > 0 else q[::-1]), 'roca', ROC * (1.0 - d0 * .05))
    # puente natural: el arco de piedra por debajo del camino
    zs = np.linspace(356, 432, 27); yb = lambda z: suelo(z) - 2.4 - 21 * (abs(z - 394) / 38) ** 2.4
    for z0, z1 in zip(zs[:-1], zs[1:]):
        for s in (-1, 1):
            for k in range(3):
                f = lambda z, t: V3(eje(z) + s * (ancho(z) + .3 - 3.4 * t ** 1.5 + (ruido3((z, t * 6, s), .28) - .5) * 2.4), suelo(z) + .09 + (yb(z) - suelo(z)) * t, z); q = [f(z0, k / 3), f(z1, k / 3), f(z1, (k + 1) / 3), f(z0, (k + 1) / 3)]; m.quad(*(q if s > 0 else q[::-1]), 'roca', ROC * (.98 - .12 * k))
        q = [V3(eje(z0) - ancho(z0) + 3, yb(z0), z0), V3(eje(z1) - ancho(z1) + 3, yb(z1), z1), V3(eje(z1) + ancho(z1) - 3, yb(z1), z1), V3(eje(z0) + ancho(z0) - 3, yb(z0), z0)]; m.quad(*q[::-1], 'roca', ROC * .8)
    # cama de la geoda: del borde del camino sube hasta la pared
    zs = np.arange(438, 622, 4.0); tt = np.linspace(0, 1, 6)
    def G(z, t, s): a, w = ancho(z) - .2, W(z) + 3; x = eje(z) + s * (a + (w - a) * t); return V3(x, suelo(z) + .02 + 5.5 * t ** 1.7 + (ruido3((x, 0, z), .22) - .5) * 3.4 * min(1, t * 3), z)
    for z0, z1 in zip(zs[:-1], zs[1:]):
        for a, b in zip(tt[:-1], tt[1:]):
            for s in (-1, 1): q = [G(z0, a, s), G(z1, a, s), G(z1, b, s), G(z0, b, s)]; m.quad(*(q if s > 0 else q[::-1]), 'roca', ROC * .9)
    # bordillo de rocas para que se vea dónde acaba el camino
    for s in (-1, 1):
        z = 120.0
        while z < 752:
            if 446 < z < 612: z += 4; continue
            e = U(.5, 1.5) * (1.25 if 358 < z < 430 else 1.0); piedra(m, V3(eje(z) + s * (ancho(z) + .9), suelo(z) + e * .15, z), e); z += U(1.4, 4.6)


def piedra(m, p, e, col=None, mat='roca'):
    q = Malla(); n = 7; pr = [(.55, -.5), (1.0, -.1), (.92, .35), (.5, .72), (0, .82)]; q.torno([(r * e * U(.85, 1.1), y * e) for r, y in pr], (0, 0, 0), n, mat, (ROC if col is None else np.array(col)) * U(.85, 1.1), liso=False, giro=U(0, 6), lobulos=3, hond=.16, ax=U(.8, 1.3), az=U(.8, 1.3)); a = U(-.3, .3); m.une(q, np.array([[1, 0, 0], [0, math.cos(a), -math.sin(a)], [0, math.sin(a), math.cos(a)]]) @ giro_y(U(0, 6)), p)


def pincho(m, p, L, r, sube, col=ROC):
    k = 1 if sube else -1; s = Malla(); s.torno([(r * 1.5, -r * .8), (r, L * .06), (r * .70, L * .25), (r * .48, L * .5), (r * .22, L * .8), (0, L)], (0, 0, 0), 8, 'roca', np.array(col) * U(.85, 1.1), lobulos=3, hond=.14, giro=U(0, 6)); m.une(s, np.diag([1, k, 1.0]), np.asarray(p, float))


def columna(m, x, z, r):
    y = suelo(z); h = H(z) + 4; s = Malla(); ys = np.linspace(-1.5, h, 15); pr = [(r * (.62 + .75 * (2 * abs(v / h - .46)) ** 2.4) * (1 + .10 * math.sin(v * 1.3)), v) for v in ys]; s.torno(pr, (x, y, z), 18, 'roca', ROC, lobulos=5, hond=.09, giro=U(0, 6)); m.une(s)
    for k in range(9): a = k * math.tau / 9 + U(-.2, .2); racimo(m, V3(x + math.cos(a) * r * .95, y + U(0, .5), z + math.sin(a) * r * .95), (math.cos(a) * .8, 1, math.sin(a) * .8), U(1.4, 3.0), 'azul', 4, luz=1.0, foco=2.4 if k % 3 == 0 else None)


def arco(m, z, e, g):
    """Nervio natural de roca que cruza de pared a pared"""
    t = np.linspace(-.02, 1.02, 27); c = np.array([np.array(seccion(z + 3 * math.sin(3 * v), np.clip(v, 0, 1))) for v in t]); X = []
    for i, v in enumerate(t):
        q = V3(*c[i], z + 3.5 * math.sin(3 * v)); cen = V3(eje(z), suelo(z) + H(z) * .3, z); d = unit(q - cen); d[2] = 0; d = unit(d); gr = g * (1 + 1.2 * abs(v - .5) ** 2 * 4) * (.8 + .6 * ruido3(q, .16)); q = q - d * e; X.append([q + d * math.cos(a) * gr * -1 + V3(0, 0, 1) * math.sin(a) * gr * 1.25 for a in np.linspace(0, math.tau, 11)])
    X = np.array(X); X = X + ((ruido3(X, .3) - .5) * g * .7)[..., None]; m.rejilla(X, 'auto', None, ROC * .95, 'roca', dentro=_dentro(X)); return X


def _dentro(X):
    """Orientación de una rejilla tubular: que las normales miren hacia fuera de su eje"""
    N = np.cross(np.gradient(X, axis=1), np.gradient(X, axis=0)); c = X[:, :-1].mean(1)[:, None]; return bool(np.einsum('ijk,ijk->ij', N, X - c).mean() > 0)


# ------------------------------------------------------------ agua, setas, luciérnagas
def lago(m, z0, z1, y, ex=6.0):
    zs = np.linspace(z0, z1, max(2, int((z1 - z0) / 12) + 1))
    for a, b in zip(zs[:-1], zs[1:]): w0, w1 = W(a) + ex, W(b) + ex; m.quad(V3(-w0, y, a), V3(-w1, y, b), V3(w1, y, b), V3(w0, y, a), 'agua_g', (1, 1, 1), uv=[(-w0 / 20, a / 20), (-w1 / 20, b / 20), (w1 / 20, b / 20), (w0 / 20, a / 20)])


def cascada(m, x, z, y0, y1, w, s, sale=5.0, rumbo=0.0):
    """Cae pegada a la pared del lado s (o de frente si s = 0) y se abre abajo"""
    n = 9; g = []
    for k in range(n + 1): t = k / n; g.append((x - s * (sale * (1 - (1 - t) ** 2)), y0 + (y1 - y0) * t ** 1.35, w * (1 + .45 * t), t))
    for (xa, ya, wa, ta), (xb, yb, wb, tb) in zip(g[:-1], g[1:]):
        if s: q = [V3(xb, yb, z - wb), V3(xb, yb, z + wb), V3(xa, ya, z + wa), V3(xa, ya, z - wa)]
        else: q = [V3(x + wb, yb, z), V3(x - wb, yb, z), V3(x - wa, ya, z), V3(x + wa, ya, z)]
        al = lambda t: np.array((.62, .90, 1.0)) * (.95 - .25 * t); m.quad(*q, 'cae', np.array([al(tb), al(tb), al(ta), al(ta)]), uv=[(0, tb * (y0 - y1) / 14), (w / 5, tb * (y0 - y1) / 14), (w / 5, ta * (y0 - y1) / 14), (0, ta * (y0 - y1) / 14)])


def seta(m, x, z, h, r, tono, y=None):
    y = suelo(z) - .3 if y is None else y; c = np.array(tono); inc = V3(U(-.12, .12), 1, U(-.12, .12)); B = base3(inc); q = Malla(); pie = np.array((.62, .72, .86)); b = r * .16
    q.torno([(b * 1.7, 0), (b * 1.1, h * .12), (b * .8, h * .5), (b * .95, h * .93)], (0, 0, 0), 9, 'luz', np.array([pie * .30, pie * .32 + c * .08, pie * .30 + c * .15, pie * .4 + c * .5])); pr = [(r, h * .90), (r * 1.02, h * .93), (r * .86, h * 1.0 + r * .10), (r * .58, h + r * .28), (r * .28, h + r * .40), (0, h + r * .44)]
    q.torno(pr, (0, 0, 0), 14, 'luz', np.array([c * 1.15 + .05, c * .95, c * .66, c * .55, c * .66, c * .8 + .05]).clip(0, 1), lobulos=7, hond=.03); an = np.linspace(0, math.tau, 15)
    for i in range(14):           # laminillas de abajo, encendidas
        v = [V3(math.cos(a) * R_, yy, math.sin(a) * R_) for a, R_, yy in ((an[i + 1], b * .9, h * .95), (an[i], b * .9, h * .95), (an[i], r * .99, h * .905), (an[i + 1], r * .99, h * .905))]; k = 1.0 if i % 2 else .72; q.quad(*v, 'luz', np.array([c * .5 * k, c * .5 * k, np.minimum(1, c * 1.1 + .12) * k, np.minimum(1, c * 1.1 + .12) * k]))
    for k in range(7): a, t = U(0, 6.28), U(.25, .8); v = V3(math.cos(a) * r * t, h + r * (.42 - .40 * t ** 2) + .04 * r, math.sin(a) * r * t); q.torno([(0, -.05 * r), (.09 * r, 0), (.06 * r, .035 * r), (0, .045 * r)], v, 6, 'luz', np.minimum(1, c * .6 + .45))
    m.une(q, B, V3(x, y, z)); r > 1.2 and LUC.append((x, y + h * .86, z, *(c * (2.2 + r * .9)), 10 + r * 5.5))


def luciernagas(m, X, zs, sel, n, col):
    """Puntitos de luz pegados al techo y colgando de hilos, como en las cuevas de Nueva Zelanda"""
    ix = np.nonzero(sel)[0]
    for _ in range(n):
        i, j = R.choice(ix), R.integers(9, 31); p = X[i, j] + (X[min(i + 1, len(X) - 1), j] - X[i, j]) * U(0, 1); L = U(.6, 4.5) * (R.random() < .55); e = U(.05, .13); c = np.array(col) * U(.6, 1.0); q = p - V3(0, .5 + L, 0)
        if L: a = U(0, 3.14); d = V3(math.cos(a), 0, math.sin(a)) * .018; m.quad(p - d, p + d, q + d, q - d, 'luz', np.array([c * .05, c * .05, c * .45, c * .45])); m.quad(p + d, p - d, q - d, q + d, 'luz', np.array([c * .05, c * .05, c * .45, c * .45]))
        m.torno([(0, -e * 1.3), (e, 0), (0, e * 1.3)], q, 4, 'luz', np.minimum(1, c + .2), liso=False)


def haz_luz(hz, a, b, r0, r1, col, n=5):
    a, b = np.asarray(a, float), np.asarray(b, float); B = base3(b - a); c = np.array(col)
    for k in range(n): t = k * math.pi / n; d = B[:, 0] * math.cos(t) + B[:, 2] * math.sin(t); hz.quad(a + d * r0, a - d * r0, b - d * r1, b + d * r1, 'haz', np.array([c, c, c * 0, c * 0]), uv=[(0, 0), (1, 0), (1, 1), (0, 1)])


def libre_de_paso(p, d, L, r, alto=12.0):
    for t in np.linspace(0, 1, 40):
        q = p + d * L * t
        if abs(q[0] - eje(q[2])) < ancho(q[2]) + 3 + r and q[1] - r < suelo(q[2]) + alto: return False
    return True


# ------------------------------------------------------------ todo junto
def dentro():
    m, hz = Malla(), Malla(); LUC.clear(); HALOS.clear(); zs, X, C = casco(); m.rejilla(X.transpose(1, 0, 2), 'auto', None, C.transpose(1, 0, 2), 'roca', dentro=True); camino(m); N = np.cross(np.gradient(X, axis=1), np.gradient(X, axis=0)); N /= np.maximum(np.linalg.norm(N, axis=2, keepdims=True), 1e-9); cen = np.stack([eje(zs), suelo(zs) + 8, zs], 1)[:, None]; N = np.where((np.einsum('ijk,ijk->ij', N, cen - X) > 0)[..., None], N, -N)
    # --- vestíbulo
    LUC.append((0, 14, 4, 9, 8, 6.6, 80.0)); LUC.append((0, 10, 26, 3, 2.8, 2.6, 50.0)); [arco(m, z, 1.5, g) for z, g in ((44, 1.9), (84, 2.3))]
    luciernagas(m, X, zs, (zs > 36) & (zs < 128), 420, (.35, .95, 1.0)); [LUC.append((eje(z), suelo(z) + H(z) - 4, z, .7, 2.6, 3.2, 34.0)) for z in (58, 82, 106)]
    for k in range(13): z = 30 + k * 7.4; s = 1 if k % 2 else -1; racimo(m, V3(eje(z) + s * (ancho(z) + 1.6), suelo(z), z), (-s * .45, 1, U(-.3, .3)), U(1.2, 3.2), 'azul' if k % 3 else 'verde', 7, foco=3.2)
    # --- sala de los gigantes
    [arco(m, z, 3.0, g) for z, g in ((150, 3.4), (338, 3.2))]; [columna(m, *p) for p in pl.PILAS]; lago(m, 112, 362, float(suelo(240)) - 3.4)
    fijas = [((-52, -12, 170), (26, 25, 200), 2.6), ((50, -14, 186), (-24, 28, 214), 2.9), ((-46, -15, 236), (34, 20, 224), 2.3), ((48, -13, 262), (-34, 27, 246), 3.1), ((-54, -8, 282), (20, 30, 306), 2.7), ((40, -15, 318), (-28, 22, 298), 2.4), ((-30, -16, 150), (-10, 26, 176), 2.0), ((34, -16, 236), (18, 30, 262), 2.2), ((-38, -16, 312), (-22, 26, 332), 2.0)]
    hechas = 0
    for a, b, r in fijas:
        a, b = np.array(a, float), np.array(b, float); d = unit(b - a); L = np.linalg.norm(b - a) * 1.06
        for _ in range(30):
            if libre_de_paso(a, d, L, r): break
            b[1] += 1.6; a[1] += .8; d = unit(b - a); L = np.linalg.norm(b - a) * 1.06
        racimo(m, a + d * 5, d, U(6, 10), 'selenita', 6, .8); a = a - d * 24; L += 40; cristal(m, a, d, L, r, 'selenita', 6, .92, .06); hechas += 1; [LUC.append((*(a + d * L * t + V3(0, -r - 1.6, 0)), 1.9, 2.1, 3.4, 30.0)) for t in (.25, .5, .75)]; HALOS.append((*(a + d * L * .5), 15.0, .16, .19, .30))
    for k in range(34):
        z = 126 + 224 * (k + .5) / 34; s = 1 if k % 2 else -1; tip = ['azul', 'azul', 'violeta', 'azul', 'verde'][k % 5]; cerca = k % 3 == 0
        x = eje(z) + s * (ancho(z) + (2.6 if cerca else U(12, 26))); x = np.clip(x, -W(z) + 5, W(z) - 5); racimo(m, V3(x, suelo(z) - (.6 if cerca else 4.6), z), (-s * U(0, .4), 1, U(-.3, .3)), U(1.8, 3.4) if cerca else U(6, 14), tip, 9, foco=3.6 if cerca else 5.0)
    for k, z in enumerate(np.arange(124, 352, 9.5)):          # hitos de luz en los bordes
        for s in (-1, 1): racimo(m, V3(eje(z + s * 2) + s * (ancho(z + s * 2) + 1.3), suelo(z) - .1, z + s * 2), (-s * .2, 1, 0), U(1.0, 1.7), ('azul', 'violeta', 'azul', 'verde')[(k + (s > 0) * 2) % 4], 4, foco=3.0)
    for k in range(46):
        i, j = R.choice(np.nonzero((zs > 128) & (zs < 350))[0]), R.integers(5, 35); racimo(m, X[i, j], N[i, j] + V3(0, -.1, 0), U(2.5, 7), ['azul', 'violeta', 'selenita'][k % 3], 7, foco=4.2 if k % 2 else None)
    # --- puente entre cascadas
    y = float(suelo(394)); lago(m, 350, 440, y - 23.0, 4.0)
    for z, s, w in ((378, -1, 5.5), (384, 1, 7.0), (410, -1, 7.5), (414, 1, 4.6)): cascada(m, s * (W(z) - 1.5), z, y + 27, y - 23.5, w, s, 9.0)
    for z, s in ((372, 1), (396, -1), (404, 1), (420, -1)): racimo(m, V3(s * (W(z) - 4), y - 13, z), (-s, .5, 0), 7.5, 'verde', 9, foco=9.0); racimo(m, V3(s * (W(z) - 3), y + 11, z + 5), (-s, -.2, 0), 5.5, 'azul', 8, foco=6.0)
    for z in (372, 416): [racimo(m, V3(eje(z) + s * (ancho(z) + 1.0), suelo(z) - .3, z), (-s * .3, 1, 0), 2.8, 'verde', 8, foco=3.4) for s in (-1, 1)]
    LUC.append((0, y - 14, 394, 1.0, 9.0, 8.0, 60.0)); luciernagas(m, X, zs, (zs > 352) & (zs < 440), 160, (.45, 1.0, .85))
    # --- geoda: miles de puntas de amatista mirando al centro
    gx, gz, gr = pl.GEO; sel = np.nonzero(np.abs(zs - gz) < gr - 5)[0]; cg = V3(gx, suelo(gz) + 14, gz)
    for k in range(980):
        i, j = R.choice(sel), R.integers(1, 38); u, v = U(0, 1), U(0, 1); i2 = min(i + 1, len(zs) - 1); p = (X[i, j] * (1 - u) + X[i2, j] * u) * (1 - v) + (X[i, j + 1] * (1 - u) + X[i2, j + 1] * u) * v
        if abs(p[0] - eje(p[2])) < ancho(p[2]) + 5 and p[1] < suelo(p[2]) + 14: continue
        d = unit(unit(cg - p) + R.normal(0, .26, 3)); e = U(2.2, 6.5) * (1.3 if p[1] > suelo(gz) + 26 else 1); alto = np.clip((p[1] - suelo(gz)) / 50, 0, 1); cristal(m, p - d * .8, d, e, e * U(.17, .27), 'violeta' if R.random() < .84 - .2 * alto else ('rosa' if R.random() < .7 else 'selenita'), 6, U(.55, 1.0), .38)
    for k in range(210):          # amatistas en la cama, junto al camino
        z = U(450, 606); s = 1 if k % 2 else -1; t = U(.03, .75) ** 1.5; a, w = ancho(z), W(z); x = eje(z) + s * (a + 1.2 + (w - a) * t); e = U(1.0, 2.6) + 5.5 * t; racimo(m, V3(x, suelo(z) + 5.0 * t ** 1.7, z), (-s * .5, 1, U(-.4, .4)), e, 'violeta' if k % 4 else 'rosa', 4 if e > 2 else 3, .5, U(.7, 1.0), foco=4.0 if k % 9 == 0 else None)
    y = float(suelo(gz)); m.torno([(pl.CORAZON + 1.6, -1), (pl.CORAZON + .6, .9), (pl.CORAZON - .8, 2.2), (pl.CORAZON - 3.2, 3.6), (0, 4.4)], (gx, y, gz), 20, 'roca', ROC, lobulos=6, hond=.07, liso=False)
    cristal(m, (gx, y + 1.5, gz), (.04, 1, .02), 33, 4.3, 'rosa', 6, 1.0, .20); LUC.append((gx, y + 24, gz, 21, 6.5, 16, 95.0))
    for k in range(12): a = k * math.tau / 12 + U(-.15, .15); d = V3(math.cos(a) * U(.45, .95), 1, math.sin(a) * U(.45, .95)); L = U(6, 17); cristal(m, V3(gx + math.cos(a) * 3.6, y + 1.6, gz + math.sin(a) * 3.6), d, L, L * .13, 'rosa' if k % 3 else 'violeta', 6, U(.8, 1.05), .24)
    for k in range(8): a = k * math.tau / 8; LUC.append((gx + math.cos(a) * 13, y + 5, gz + math.sin(a) * 13, 3.2, 1.2, 3.4, 36.0))
    for k in range(10): a = k * math.tau / 10 + .3; LUC.append((gx + math.cos(a) * 44, y + 24, gz + math.sin(a) * 40, 4.2, 2.0, 8.6, 46.0))
    cristal(m, (gx, y + 54, gz), (0, -1, 0), 15, 3.0, 'selenita', 6, 1.0, .4); [cristal(m, (gx + math.cos(a) * 4, y + 54, gz + math.sin(a) * 4), (math.cos(a) * .45, -1, math.sin(a) * .45), U(7, 12), 1.5, 'rosa', 6, .9, .4) for a in np.arange(8) * math.tau / 8]; haz_luz(hz, (gx, y + 39, gz), (gx, y + 33, gz), 1.6, .8, (1.0, .55, .85), 4)
    for k in range(26): a = k * math.tau / 26; r = 12.5 + 1.5 * math.sin(k * 2.4); cristal(m, (gx + math.cos(a) * r, y + 21 + 2.2 * math.sin(a * 3), gz + math.sin(a) * r), (math.cos(a) * .3, 1, math.sin(a) * .3), U(1.2, 3.0), U(.25, .5), 'rosa' if k % 2 else 'selenita', 5, 1.1, .5)          # corona de astillas flotando
    haz_luz(hz, (gx, y + 52, gz), (gx, y + 2, gz), 5, 17, (.42, .14, .34), 6)
    # --- bosque de setas
    lago(m, 650, 758, float(suelo(700)) - 2.6); TON = [(.10, .95, .85), (.20, .65, 1.0), (.60, .35, 1.0), (.10, .90, .50), (1.0, .55, .15)]
    for k in range(64):
        z = U(626, 750); s = 1 if k % 2 else -1; w = W(z); t = U(0, 1) ** 1.3; x = eje(z) + s * (ancho(z) + 2.2 + t * max(1, w - ancho(z) - 8)); h = U(1.2, 3.2) if k % 3 == 0 else U(4, 13) * (.6 + .5 * t); seta(m, x, z, h, h * U(.36, .55) + .3, TON[[0, 1, 0, 3, 2, 0, 1, 4][k % 8]], suelo(z) - (.6 if t < .12 else 3.4))
    luciernagas(m, X, zs, (zs > 618) & (zs < 760), 330, (.55, 1.0, .55)); yt = float(suelo(690) + H(690)); m.torno([(0, 0), (5.2, 0)], (eje(690) + 3, yt - 3.0, 690), 12, 'luz', (1.0, .97, .86)); haz_luz(hz, (eje(690) + 3, yt - 3, 690), (eje(690) - 3, suelo(690) + .5, 686), 4.6, 8.5, (.50, .47, .36), 7); LUC.append((eje(690) + 2, yt - 7, 690, 20, 19, 15, 60.0)); LUC.append((eje(690) - 2, suelo(688) + 6, 688, 6, 6, 4.8, 34.0))
    for k in range(300): z = U(40, 760); x = eje(z) + U(-1, 1) * W(z) * .8; yy = suelo(z) + U(2, 13); e = U(.03, .075); m.torno([(0, -e), (e, 0), (0, e)], (x, yy, z), 4, 'luz', (.85, 1.0, .8) if z > 600 else ((1.0, .8, 1.0) if z > 450 else (.7, .95, 1.0)), liso=False)
    # --- estalactitas y estalagmitas por todas partes menos la geoda
    for k in range(210):
        z = U(20, 815); w = W(z)
        if abs(z - gz) < 70: continue
        if k % 3: i = int(np.argmin(np.abs(zs - z))); j = R.integers(8, 32); p = X[i, j]; L = U(1.5, 5.5) if w < 26 else U(4, 14); (p[1] - L > suelo(z) + 10.5 or abs(p[0] - eje(z)) > ancho(z) + 3) and pincho(m, p + V3(0, .8, 0), L, L * U(.10, .16), False)
        else: s = R.choice([-1, 1]); g = w - ancho(z); x = eje(z) + s * (ancho(z) + U(1.6, max(2.0, g - 2))); L = U(1.2, 4) if g < 8 else U(3, 13); pincho(m, V3(x, suelo(z) - min(FO(z), 6) * min(1, max(0, (abs(x - eje(z)) - ancho(z)) / 6)) - .3, z), L, L * U(.13, .2), True)
    HALOS.extend([(gx, y + 19, gz, 32, .80, .20, .55), (gx, y + 5, gz, 18, .70, .22, .66)])
    for x, yy, z, r, cr, cg, cb in HALOS: zz = z - min(6.0, r * .34); q = [V3(x + r, yy - r, zz), V3(x - r, yy - r, zz), V3(x - r, yy + r, zz), V3(x + r, yy + r, zz)]; hz.quad(*q, 'halo', (cr, cg, cb), uv=[(0, 1), (1, 1), (1, 0), (0, 0)])
    # --- salida: galería, cortina de agua y luz de fuera
    [arco(m, z, 1.0, 1.5) for z in (778, 802)]; LUC.append((0, 8, pl.ZF - 2, 10, 9.6, 8.6, 70.0)); LUC.append((0, 6, pl.ZF - 26, 3.4, 3.4, 3.4, 40.0)); [racimo(m, V3(eje(z) + s * (ancho(z) + 1.2), suelo(z), z), (-s * .4, 1, 0), U(1.4, 2.6), 'azul', 7, foco=3.0) for z, s in ((766, 1), (776, -1), (788, 1), (799, -1))]; cascada(m, 0, pl.ZF - 5, 20.5, .1, 21.0, 0)
    return m, hz


def fuera():
    """La montaña por fuera, con las dos bocas y cristales asomando"""
    m = Malla(); COL = np.array((.96, .88, .82)); gx = np.linspace(-118, 118, 43); gz = np.arange(12, pl.ZF - 11, 8.0); A, B = np.meshgrid(gx, gz); P = np.stack([A, A * 0, B], -1); Y = pl.monte(A, B) + (ruido3(P, .12) - .5) * 5 + 1.6 - 4.2 * np.clip((np.abs(A) - 100) / 14, 0, 1); Y = np.maximum(Y, suelo(B) + H(B) + 5 - 60 * np.clip((np.abs(A - eje(B)) - W(B)) / 12, 0, 1)); X = np.stack([A, Y, B], -1); est = lambda q: (.84 + .20 * np.sin(q[..., 1] * .62 + ruido3(q, .03) * 9) + .3 * (ruido3(q, .25) - .5))[..., None]; m.rejilla(X, 'auto', None, COL * est(X), 'monte', dentro=False)
    for z0, s in ((0.0, 1), (pl.ZF, -1)):
        n = 49; th = np.linspace(0, math.pi, n); w, h = float(W(z0)) - .4, float(H(z0)) - .4; k = 1 / (np.abs(np.cos(th)) ** 2.5 + np.abs(np.sin(th)) ** 2.5) ** .4; M_ = np.stack([np.cos(th) * k * w, suelo(z0) - .8 + np.sin(th) * k * (h + .8)], 1)
        fila = X[0] if s > 0 else X[-1]; top = lambda x: np.interp(x, gx, fila[:, 1]); O = []
        for t in th:
            c, q = math.cos(t), math.sin(t); rs = np.linspace(1, min(160.0, 118 / max(abs(c), 1e-3)), 900); mal = np.nonzero(q * rs > top(c * rs) + .4)[0]; r = rs[mal[0]] if len(mal) else rs[-1]
            O.append((c * r, max(-1.5, q * r - (1.5 if not len(mal) and q < .1 else 0))))
        O = np.array(O); K = 13; G = np.zeros((K, n, 3))
        for a in range(K):
            v = (a / (K - 1)); xy = M_ * (1 - v ** 1.25) + O * v ** 1.25; yy = xy[:, 1]; tt = np.clip(yy / np.maximum(top(xy[:, 0]), 1), 0, 1); q = np.stack([xy[:, 0], yy, xy[:, 0] * 0 + z0], 1); f = (ruido3(q, .05) - .5) * 13 + (ruido3(q, .15) - .5) * 6; G[a] = np.stack([xy[:, 0] + (ruido3(q + 9, .12) - .5) * 4 * min(1, a / 2), yy, z0 + s * (-3 * (a == 0) + 12.5 * tt ** 1.7 + f * min(1, a / 3) * (1 - tt) - 2.5 * min(1, a / 2) * (1 - tt))], 1)
        m.rejilla(G, 'auto', None, COL * est(G), 'monte', dentro=(s > 0))
        for k2 in range(34):            # rocas y racimos a los lados de la boca
            sd = 1 if k2 % 2 else -1; x = sd * (w + U(1, 9) + (k2 / 34) * 52); z = z0 - s * U(1, 12); piedra(m, V3(x, .3, z), U(1.2, 4.6), COL * .95, 'monte')
        for x, y, e in ((-w - 2, 1, 9), (w + 3, 1, 11), (-w - 8, .5, 6), (w + 11, .5, 7), (-w * .75, h * .86, 6.5), (w * .55, h * .98, 8), (-w * .2, h + 2.4, 6), (w + 5, 15, 8), (-w - 6, 19, 9), (-w - 26, .5, 7), (w + 30, .5, 8)):
            racimo(m, V3(x, y, z0 - s * 2.0), (np.sign(x) * -.25 * (y < 12) + np.sign(x) * .3 * (y >= 12), 1 if y < 12 else .35, -s * (.35 if y < 12 else 1.0)), e, 'violeta' if (int(abs(x)) + int(y)) % 3 else 'azul', 9)
    for k in range(26):             # agujas de cristal rompiendo la montaña por arriba
        x, z = U(-80, 80), U(40, pl.ZF - 40); racimo(m, V3(x, float(pl.monte(np.array([[x]]), np.array([[z]]))[0, 0]) - .5, z), (U(-.3, .3), 1, U(-.3, .3)), U(6, 17), ['violeta', 'azul', 'violeta', 'rosa'][k % 4], 7)
    return m
