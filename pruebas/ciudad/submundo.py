"""El submundo: caverna enorme con ríos de lava, ciudad colgada del techo boca abajo, colosos, y la salida por la boca de una calavera"""
import math, numpy as np
from shapely.geometry import Polygon, Point, box
from malla import *
import plano as pl, catedral as cat
from plano import suelo
from scipy.ndimage import gaussian_filter
R = np.random.default_rng(11); PIE = (.96, .88, .82); ROC = (.86, .70, .62); HUE = (.92, .86, .72); LUC = []
_c = pl.curva(pl.SUB); _o = np.argsort(_c[:, 1]); eje = lambda z: np.interp(z, _c[_o, 1], _c[_o, 0])
Z0, Z1 = pl.ZT1 - 1.0, pl.ZV1 + 2.0
_g = np.random.default_rng(5).random((64, 64, 64))
def ruido3(p, k):
    q = np.asarray(p) * k; i = np.floor(q).astype(int); f = q - i; f = f * f * (3 - 2 * f); r = 0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1): r = r + _g[(i[..., 0] + a) % 64, (i[..., 1] + b) % 64, (i[..., 2] + c) % 64] * np.where(a, f[..., 0], 1 - f[..., 0]) * np.where(b, f[..., 1], 1 - f[..., 1]) * np.where(c, f[..., 2], 1 - f[..., 2])
    return r


def seccion(z):
    """media anchura y altura de la caverna en z"""
    s = np.sqrt(np.clip(1 - np.clip((Z0 + 30 - z) / 30, 0, 1) ** 2, 0, 1)) * np.sqrt(np.clip(1 - np.clip((z - (Z1 - 16)) / 40, 0, 1) ** 2, 0, 1)); return 11.6 + 54 * s, 14.5 + (5.5 - suelo(z) - 14.5) * s * .98


def caverna(m):
    zs = np.concatenate([np.arange(Z0, Z0 + 30, 2.5), np.arange(Z0 + 30, Z1 - 12, 6.0), np.arange(Z1 - 12, Z1 + .1, 3.0)]); t = np.linspace(0, 1, 34); X = np.zeros((len(zs), len(t), 3))
    for i, z in enumerate(zs):
        w, h = seccion(z); a = math.pi * t; c, s = np.cos(a), np.sin(a); k = 1 / (np.abs(c) ** 2.6 + np.abs(s) ** 2.6) ** (1 / 2.6); x = eje(z) * min(1, (w - 11) / 20) + c * k * w; y = suelo(z) - 5.5 + s * k * (h + 5.5); X[i] = np.stack([x, y, np.full(len(t), z)], 1)
    n = ruido3(X, .055) - .5; n2 = ruido3(X, .17) - .5; g = np.clip((zs - Z0) / 14, 0, 1) * np.clip((Z1 - zs) / 10, 0, 1); cen = np.stack([eje(zs), suelo(zs) + 12, zs], 1)[:, None]; d = X - cen; d[..., 2] = 0; d /= np.linalg.norm(d, axis=2, keepdims=True)
    X = X + d * ((n * 13 + n2 * 4.5) * g[:, None])[..., None]; X[..., 2] += (n2 * 4 * g[:, None]); X[..., 1] = np.minimum(X[..., 1], 7.5); est = .86 + .24 * np.sin(X[..., 1] * .9 + n * 9); C = np.array(ROC) * est[..., None]
    m.rejilla(X.transpose(1, 0, 2), 'auto', None, C.transpose(1, 0, 2), 'roca', dentro=True); return X


def camino(m):
    zs = np.arange(Z0 - 1, Z1 + 1.1, 3.0); sec = [(-26, -4.2), (-23.6, -2.6), (-21.4, -.2), (-20.6, 0), (-14, 0), (-7, 0), (0, 0), (7, 0), (14, 0), (20.6, 0), (21.4, -.2), (23.6, -2.6), (26, -4.2)]
    F = lambda i, j: (lambda z, u, y: V3(eje(z) + u * f(z) + (ruido3((z, u, 0), .4) - .5) * (2.2 if abs(u) > 21 else 0), suelo(z) + y + .08, z))(zs[i], *sec[j]); f = lambda z: float(np.clip(.52 + (z - Z0) / 34, 0, 1) * np.clip(.52 + (Z1 - z) / 34, 0, 1)) if (z < Z0 + 20 or z > Z1 - 20) else 1.0
    for i in range(len(zs) - 1):
        for j in range(len(sec) - 1): lat = j < 3 or j > len(sec) - 5 + 1; m.quad(F(i, j), F(i + 1, j), F(i + 1, j + 1), F(i, j + 1), 'roca' if (j < 3 or j > 8) else 'sillar', (np.array(ROC) if (j < 3 or j > 8) else np.array(PIE)) * R.uniform(.9, 1.06))
    # pretil roto de bloques en los bordes
    for s in (-1, 1):
        z = Z0 + 14
        while z < Z1 - 16:
            L = R.uniform(1.6, 3.4); h = R.choice([.5, .9, 1.3, 1.9, 0], p=[.2, .3, .25, .1, .15]); a = eje(z + 1) - eje(z - 1)
            if h: b = Malla(); b.caja(-.55, .55, -.4, h, -L / 2, L / 2, 'sillar', np.array(PIE) * R.uniform(.85, 1.1), 'a'); m.une(b, giro_y(math.atan2(a, 2) + R.normal(0, .06)), V3(eje(z) + s * 20.7, suelo(z), z))
            z += L + R.uniform(.05, .8)


def lava(m):
    zs = np.arange(Z0 + 2, Z1 + .1, 12.0)
    for i in range(len(zs) - 1):
        for j in range(-6, 6): q = [V3(j * 13 + a * 13, suelo(z) - 3.1, z) for a, z in ((0, zs[i]), (0, zs[i + 1]), (1, zs[i + 1]), (1, zs[i]))]; m.quad(*q, 'lava', (1, 1, 1), uv=[(v[0] / 24, v[2] / 24) for v in q])
    for z, s, y in ((752, -1, 14), (822, 1, 20), (900, -1, 18), (985, 1, 13)):         # cascadas de lava
        w, h = seccion(z); x = eje(z) + s * (w - 5.5); b = suelo(z) - 3.0; n = 6
        for k in range(n):
            t0, t1 = k / n, (k + 1) / n; g = lambda t: (x + s * 3.5 * (1 - t) ** 2 - s * 2.0 * t, b + y + 8 - (y + 8) * t ** 1.5, 3.2 + 2.0 * t); (x0, y0, w0), (x1, y1, w1) = g(t0), g(t1); q = [V3(x1, y1, z - w1), V3(x1, y1, z + w1), V3(x0, y0, z + w0), V3(x0, y0, z - w0)]; q = q if s > 0 else [q[1], q[0], q[3], q[2]]; m.quad(*q, 'lava', (1, 1, 1), uv=[(0, t1 * 1.1), (.4, t1 * 1.1), (.4, t0 * 1.1), (0, t0 * 1.1)])
        LUC.append((x - s * 6, b + 8, z, 17, 6.2, 1.2, 60.0)); LUC.append((x - s * 7, b + 20, z, 9, 3.4, .7, 46.0))


def pincho(m, p, L, r, sube, col=ROC, mat='roca'):
    k = 1 if sube else -1; p = np.asarray(p, float); s = Malla(); a = R.uniform(0, 6); s.torno([(r * 1.35, -r * .6), (r, L * .06), (r * .72, L * .25), (r * .5, L * .5), (r * .24, L * .8), (0, L)], (0, 0, 0), 7, mat, np.array(col) * R.uniform(.85, 1.1), lobulos=3, hond=.12, giro=a); m.une(s, np.diag([1, k, 1.0]), p)


def ciudad_invertida(m, X):
    """Una ciudad entera colgando del techo, con ventanas encendidas"""
    from casas import casita, ESTUCOS; from murallas import torre
    t = Malla(); hechas = []; ry = lambda x, z: 5.0 - 2.4 * (abs(x) / 30) ** 2
    for c in R.uniform([-34, Z0 + 44], [34, Z1 - 40], (900, 2)):
        W, D = R.uniform(6, 9), R.uniform(5.5, 7.5); po = box(c[0] - W / 2, c[1] - D / 2, c[0] + W / 2, c[1] + D / 2).buffer(.35)
        if any(po.intersects(h) for h in hechas) or abs(c[0]) < 3: continue
        hechas.append(po); h = R.uniform(6, 13) * (1.15 - abs(c[0]) / 70); q = [(c[0] - W / 2, c[1] + D / 2), (c[0] + W / 2, c[1] + D / 2), (c[0] + W / 2, c[1] - D / 2), (c[0] - W / 2, c[1] - D / 2)]; casita(t, q, h, np.array(ESTUCOS[R.integers(10)]) * .85, D * .3, -ry(c[0], c[1]))
        for k in range(R.integers(1, 5)):
            f = R.integers(2); u, v = R.uniform(-.36, .36) * W, -ry(c[0], c[1]) + R.uniform(.35, .85) * h; zz = c[1] + (D / 2 + .05) * (1 if f else -1); a = .38; q = [V3(c[0] + u - a, v, zz), V3(c[0] + u + a, v, zz), V3(c[0] + u + a, v + 1.1, zz), V3(c[0] + u - a, v + 1.1, zz)]; t.quad(*(q if f else [q[1], q[0], q[3], q[2]]), 'luz', (1.0, .72, .30) if R.random() < .8 else (.45, .85, 1.0))
        if len(hechas) > 120: break
    for x, z, h in ((-17, 772, 19), (19, 812, 23), (-20, 884, 24), (15, 912, 20), (-12, 968, 17), (22, 990, 15)): torre(t, (x, z), 3.0, -4.2, h, 10, True, col=(.85, .78, .7), base=3)
    # la aguja de una catedral al revés, en medio de todo
    f = Malla(); f.det = Malla(); cat.torre_g(f, 0, 0, 4.6, 26, 20, 3); t.une(f, np.eye(3) * .48, V3(-3.0, -pl.Y_CAT * .48 - 4.6, 838)); m.une(t, np.diag([1, -1, 1.0]))


def coloso(m, x, z, e, rumbo):
    from casas import estatua
    P = V3(x, suelo(z) - 4, z); m.torno([(e * .62, 0), (e * .58, 3.0), (e * .5, 3.4), (e * .5, 4.6)], P, 8, 'sillar', PIE, liso=False, tapa=True); s = Malla(); estatua(s, V3(0, 0, 0), 1.0, (.66, .60, .58), 'sillar', 0.0, espada=True, cap=True)
    m.une(s, giro_y(rumbo) * e, P + V3(0, 4.6, 0)); d = giro_y(rumbo) @ V3(0, 0, 1); l = giro_y(rumbo) @ V3(1, 0, 0)
    for k in (-1, 1): c = P + V3(0, 4.6 + e * 1.735, 0) + d * e * .118 + l * e * .048 * k; m.torno([(0, -.32), (.36, 0), (0, .32)], c, 6, 'luz', (1.0, .30, .10))


def cadena(m, a, b, comba, r=.55):
    a, b = np.asarray(a, float), np.asarray(b, float); n = int(np.linalg.norm(b - a) / (r * 2.6)); q = [a + (b - a) * t - V3(0, comba * 4 * t * (1 - t), 0) for t in np.linspace(0, 1, n + 1)]
    for i in range(n):
        c, d = (q[i] + q[i + 1]) / 2, unit(q[i + 1] - q[i]); s = unit(np.cross(d, [0, 1, 0]) + 1e-6); u = np.cross(s, d) if i % 2 else s; g = r * .36; L = r * 1.7
        for k in (-1, 1): m.barra(c - d * L + u * r * k, c + d * L + u * r * k, g, g, 'hierro', (.34, .27, .24)); m.barra(c + d * L * k - u * r, c + d * L * k + u * r, g, g, 'hierro', (.34, .27, .24))


def brasero(m, x, z, h=2.0, k=1.0):
    P = V3(x, suelo(z), z); m.torno([(.8, 0), (.8, .3), (.35, .5), (.3, h - .5), (.55, h - .2), (1.15, h + .35), (1.2, h + .5), (.9, h + .45), (0, h + .2)], P, 8, 'sillar', PIE, liso=False); m.torno([(0, h + .2), (.85, h + .5), (.8, h + 1.3), (.35, h + 2.4), (0, h + 3.1)], P, 8, 'luz', (1.0, .52, .14)); m.torno([(0, h + .3), (.6, h + .7), (.52, h + 1.4), (0, h + 2.6)], P + V3(0, 0, -.5), 6, 'luz', (1.0, .97, .72)); LUC.append((x, P[1] + h + 2.2, z, 15 * k, 7.6 * k, 2.6 * k, 44.0))


def calavera_gigante(m):
    """La salida: una calavera de 34 m tallada en la roca; se sale por la boca"""
    zf = Z1 + 1.0; xs = np.concatenate([np.arange(-76, -34, 6.0), np.linspace(-34, 34, 69), np.arange(40, 77, 6.0)]); y0 = float(suelo(zf)); ys = np.linspace(-6, 37, 45); XX, YY = np.meshgrid(xs, ys); bola = lambda cx, cy, rx, ry, p: p * np.sqrt(np.maximum(0, 1 - ((XX - cx) / rx) ** 2 - ((YY - cy) / ry) ** 2)); hoyo = lambda cx, cy, rx, ry, p: -p * np.clip(1.25 - ((XX - cx) / rx) ** 2 - ((YY - cy) / ry) ** 2, 0, 1)
    D = np.maximum(bola(0, 24, 20.5, 15, 13), bola(0, 12, 15.5, 14, 10.5)); D = np.maximum(D, np.maximum(bola(12, 14.5, 6.5, 4.6, 11.5), bola(-12, 14.5, 6.5, 4.6, 11.5))); D = np.maximum(D, bola(0, 4, 14.5, 12, 9.5)); ceja = np.exp(-((YY - 25.4 - np.abs(XX) * .10) / 1.7) ** 2) * np.exp(-((np.abs(XX) - 8.5) / 6.5) ** 2) * 2.6; D = D + ceja
    for s in (-1, 1): D = D + hoyo(s * 8.2, 20.4, 5.3, 4.7, 9.5)
    D = D + hoyo(0, 14.2, 2.5 + (0), 3.6, 6.5) * (np.abs(XX) < (17.8 - YY) * .75 + .4); D = gaussian_filter(D, .8); D += (ruido3(np.stack([XX, YY, XX * 0], -1), .35) - .5) * 1.1; D = np.maximum(D, -2) + np.clip((np.abs(XX) - 30) / 30, 0, 1) * (6 + (ruido3(np.stack([XX, YY, XX * 0 + 4], -1), .12) - .5) * 12)
    pie = Polygon(ojiva(21.4, 5.6, 13, .5, -7)); Z = zf - D; P = np.stack([XX, y0 + YY, Z], 2); NN = np.cross(np.gradient(P, axis=0), np.gradient(P, axis=1)); NN /= np.linalg.norm(NN, axis=2, keepdims=True); NN *= -np.sign(NN[..., 2:3] + 1e-9); hue = np.clip(D / 5, 0, 1)[..., None]; C = np.array(ROC) * .8 * (1 - hue) + np.array(HUE) * hue; dx = np.gradient(Z, axis=1); C = C * (1 - .55 * np.clip(-(D - gaussian_filter(D, 3)) / 3, 0, 1))[..., None]; tr, cl, nr = [], [], []
    for i in range(len(ys) - 1):
        for j in range(len(xs) - 1):
            c = Point((xs[j] + xs[j + 1]) / 2, (ys[i] + ys[i + 1]) / 2)
            if pie.buffer(-.35).contains(c): continue
            for t in ((( i, j + 1), (i, j), (i + 1, j)), ((i, j + 1), (i + 1, j), (i + 1, j + 1))): tr.append([P[a] for a in t]); cl.append([C[a] for a in t]); nr.append([NN[a] for a in t])
    m.tris(tr, 'hueso', np.array(cl), np.array(nr))
    # dientes alrededor de la boca y brasas en los ojos
    ar = ojiva(21.4, 5.6, 13, .5, 5.6)[2:]; q = LineStringRes(ar, 13)
    for k, (x, y) in enumerate(q):
        L = 2.9 - .9 * (abs(k - 6) / 6); w = .78; j = int(np.argmin(np.abs(xs - x))); i = int(np.argmin(np.abs(ys - y - .6))); z = Z[i, j]; T = Malla(); T.torno([(w * .95, .9), (w, 0), (w * .85, -L * .6), (w * .45, -L), (0, -L * 1.03)][::-1], (0, 0, 0), 8, 'liso', (1.0, .95, .80), az=.8); m.une(T, None, V3(x, y0 + y + .5, z + .7))
    for s in (-1, 1): j = int(np.argmin(np.abs(xs - s * 8.2))); i = int(np.argmin(np.abs(ys - 20.4))); c = V3(s * 8.2, y0 + 20.4, Z[i, j] - 1.2); m.torno([(1.7 * math.cos(t), 1.7 * math.sin(t)) for t in np.linspace(-1.57, 1.57, 7)], c, 12, 'luz', (1.0, .42, .10)); LUC.append((c[0], c[1], c[2] - 3.5, 7, 2.3, .5, 34.0))
    # paladar: de la cara de la calavera a la boca del túnel
    pr = [(10.7, -.5)] + ojiva(21.4, 5.6, 13, .5)[2:] + [(-10.7, -.5)]
    for (x0, a), (x1, b) in zip(pr[:-1], pr[1:]): j0, j1 = int(np.argmin(np.abs(xs - x0))), int(np.argmin(np.abs(xs - x1))); i0, i1 = int(np.argmin(np.abs(ys - a))), int(np.argmin(np.abs(ys - b))); m.quad(V3(x0, y0 + a, min(zf, Z[i0, j0] - .3)), V3(x0, y0 + a, zf + 8), V3(x1, y0 + b, zf + 8), V3(x1, y0 + b, min(zf, Z[i1, j1] - .3)), 'roca', (.7, .42, .36))


def cuello(m):
    """Pared del fondo de la boca: tapa lo que sobra entre la mandíbula y la galería"""
    z = Z1 + 8.2; y = float(suelo(z)); hu = Polygon([(10.9, -1.5), (11.2, 3.0), (10.2, 6.9), (7.4, 10.4), (3.5, 12.5), (0, 13.2), (-3.7, 12.4), (-7.6, 10.2), (-10.4, 6.7), (-11.1, 3.0), (-10.9, -1.5)]); m.panel(box(-22, -5, 22, 24).difference(hu), V3(0, y, z), V3(-1, 0, 0), V3(0, 1, 0), 'roca', (.62, .36, .30), fondo=.0)


def LineStringRes(ps, n):
    from shapely.geometry import LineString
    l = LineString(ps); return [l.interpolate((i + .5) / n, normalized=True).coords[0] for i in range(n)]


def salida(m):
    """Galería que sube a la superficie y la boca de fuera"""
    zs = np.arange(Z1 + 7, pl.ZS + .1, 4.0); pf = [(10.95, -.5), (11.4, 3.0), (10.4, 7.0), (7.6, 10.6), (3.6, 12.8), (0, 13.6), (-3.8, 12.7), (-7.8, 10.4), (-10.6, 6.8), (-11.3, 3.0), (-10.95, -.5)]; X = np.array([[V3(x * (1 + .10 * (ruido3((z, k * 3.1, 1), .21) - .5) * (0 < k < 10)), suelo(z) + y + 2.4 * (ruido3((z, k * 2.3, 9), .17) - .5) * (1 < k < 9), z) for k, (x, y) in enumerate(pf)] for z in zs]); est = .86 + .22 * np.sin(X[..., 1] * 1.1)
    m.rejilla(X.transpose(1, 0, 2), 'auto', None, (np.array(ROC) * est[..., None]).transpose(1, 0, 2), 'roca', dentro=True); zf = np.arange(Z1 - 1, pl.ZS + 6, 4.0)
    for z0, z1 in zip(zf[:-1], zf[1:]):
        for x0, x1 in ((-11.4, -5.6), (-5.6, 0), (0, 5.6), (5.6, 11.4)): m.quad(V3(x0, suelo(z0) + .08, z0), V3(x0, suelo(z1) + .08, z1), V3(x1, suelo(z1) + .08, z1), V3(x1, suelo(z0) + .08, z0), 'sillar', np.array(PIE) * R.uniform(.9, 1.08))
    n0 = len(cat.LUCES)
    for k, z in enumerate(np.arange(Z1 + 11, pl.ZS - 26, 14.0)): s = 1 if k % 2 else -1; cat.antorcha(m, V3(s * 10.7, suelo(z) + 4.4, z), V3(-s, 0, 0), 1.3)
    LUC.extend(cat.LUCES[n0:]); LUC.append((0, 7.5, pl.ZS - 1, 15, 15, 14, 60.0)); LUC.append((0, 6, pl.ZS - 14, 7, 7, 6.6, 40.0))


def monte():
    """Altura del cerro que tapa el submundo, en rejilla de 8 m: x −240…240, z 620…1300"""
    xs, zs = np.arange(-240, 241, 8.0), np.arange(620, 1301, 8.0); X, Z = np.meshgrid(xs, zs); P = np.stack([X, X * 0, Z], -1); n = (ruido3(P, .021) - .5) * 15 + (ruido3(P, .06) - .5) * 6; f = lambda a, b, t: np.clip((t - a) / (b - a), 0, 1) ** 2 * (3 - 2 * np.clip((t - a) / (b - a), 0, 1))
    H = 11.6 + f(640, 700, Z) * (9 + n); H = np.maximum(H, 11.8 * (Z < 1180)); b = f(1216, 1188, Z + (ruido3(P, .05) - .5) * 14 * f(16, 40, np.abs(X))); lat = f(236, 150, np.abs(X)); lat2 = np.where(Z < 660, np.where(np.abs(X) < 156, 1, 0), 1); return xs, zs, .3 + (H - .3) * b * lat, X, Z


def lomo(m):
    """La piel del cerro (exterior): tapa la caverna y hace el cortado de la salida"""
    xs, zs, H, X, Z = monte(); from scipy.interpolate import RegularGridInterpolator as I; f = I((zs, xs), H, bounds_error=False, fill_value=None); gx, gz = np.arange(-116, 117, 6.445), np.arange(641, 1200.1, 7.0); A, B = np.meshgrid(gx, gz); Y = f(np.stack([B, A], -1)); Y = Y + (ruido3(np.stack([A, A * 0, B], -1), .13) - .5) * 2.4 + 1.2 - 2.6 * np.clip((np.abs(A) - 102) / 12, 0, 1); k = np.clip((B - 1180) / 20, 0, 1); Y = np.where(np.abs(A) < 26, np.maximum(Y, 17.5 + (ruido3(np.stack([A, A * 0, B], -1), .2) - .5) * 4) * k + Y * (1 - k), Y)
    P = np.stack([A, Y, B], -1); e = .9 + .16 * (ruido3(P, .3) - .5) * 2; C = np.array((.92, .72, .52)) * e[..., None]; m.rejilla(P, 'auto', None, C, 'roca', dentro=False)
    # cara del cortado con la boca, y arco de piedra
    zf = 1200.0; L = 26.0; n = 26; T = np.array([[V3(x + (ruido3((x, y, 3), .2) - .5) * 2, y, zf + 1.5 - y * .12 + (ruido3((x, y, 7), .16) - .5) * 5.0 * min(1, max(0, abs(x) - 13) / 6 + max(0, y - 17) / 5)) for x in np.linspace(L, -L, 27)] for y in np.linspace(-1, 19, 11)]); bo = Polygon(medio_punto(24.6, 3.2, 12, -2)); tr = []
    for i in range(10):
        for j in range(26):
            c = (T[i, j] + T[i + 1, j + 1]) / 2
            if bo.contains(Point(c[0], c[1])): continue
            tr += [(T[i, j + 1], T[i, j], T[i + 1, j]), (T[i, j + 1], T[i + 1, j], T[i + 1, j + 1])]
    m.tris(tr, 'roca', (.92, .72, .52)); y = float(suelo(pl.ZS)); w = 11.2; arr = 3.4
    for k in range(17):
        a0, a1 = math.pi * k / 17 + .012, math.pi * (k + 1) / 17 - .012; cl = k == 8; r0, r1 = w - .05, w + 2.0 + (.7 if cl else 0); z0, z1 = zf - 2.5, zf + 3.4 + (.4 if cl else 0); q = [V3(math.cos(a) * r, y + arr + math.sin(a) * r, z1) for a, r in ((a0, r0), (a0, r1), (a1, r1), (a1, r0))][::-1]; m.quad(*q[::-1], 'sillar', (1, .92, .78)); b = [v - V3(0, 0, z1 - z0) for v in q[::-1]]; f4 = q[::-1]
        for j in range(4): m.quad(b[j], b[(j + 1) % 4], f4[(j + 1) % 4], f4[j], 'sillar', np.array((1, .92, .78)) * .85)
    for s in (-1, 1): m.caja(*sorted((s * w, s * (w + 2.0))), y - 1, y + arr, zf - 2.5, zf + 3.4, 'muralla', (1, .92, .78)); m.caja(*sorted((s * (w - .25), s * (w + 2.4))), y + arr - .1, y + arr + .6, zf - 2.5, zf + 3.7, 'sillar', (1, .95, .84))


def submundo_mallas():
    m = Malla(); LUC.clear(); X = caverna(m); camino(m); lava(m); ciudad_invertida(m, X)
    for x, z, r in pl.PILARES_SUB:       # columnas colosales que parten el camino
        y = float(suelo(z)); H = 7.0 - y; m.torno([(r * 1.0, -.5), (r * 1.0, 1.4), (r * .88, 1.8), (r * .92, 2.4), (r * .72, 3.0)], V3(x, y, z), 12, 'sillar', PIE, liso=False); m.torno([(r * .70, 3.0), (r * .62, H * .5), (r * .66, H - 7.5)], V3(x, y, z), 24, 'sillar', PIE, lobulos=12, hond=.06); m.torno([(r * .66, H - 7.5), (r * .74, H - 7.1), (r * .7, H - 6.7), (r * 1.25, H - 3.0), (r * 1.5, H - 1.5), (r * 1.9, H + .5)], V3(x, y, z), 16, 'sillar', PIE, lobulos=8, hond=.06)
        for i in range(10): a = i * math.tau / 10; cat.calavera(m, V3(x + math.cos(a) * r * .84, y + 2.35, z + math.sin(a) * r * .84), 3.4, V3(math.cos(a), 0, math.sin(a)))
        for i in range(4): a = i * math.pi / 2 + math.pi / 4; d = V3(math.cos(a), 0, math.sin(a)); n0 = len(cat.LUCES); cat.antorcha(m, V3(x, y + 6.5, z) + d * r * .66, d, 1.6); LUC.extend(cat.LUCES[n0:])
    for i, (z, s, e) in enumerate(((742, 1, 13.5), (788, -1, 14.5), (846, 1, 15.5), (862, -1, 15.5), (932, 1, 14.5), (944, -1, 14.5), (1004, -1, 12.0), (1016, 1, 12.0))): x = eje(z) + s * 36; coloso(m, x, z, e, -s * math.pi / 2 - s * .35); (i % 2 == 0) and cadena(m, V3(x - s * 4, 2, z + 3), V3(eje(z + 22) - s * 30, -4, z + 22), 9.0)
    for z in np.arange(Z0 + 24, Z1 - 20, 21.0):
        for s in (-1, 1): brasero(m, eje(z + s * 5) + s * 21.6, z + s * 5, 1.9, 1.0)
    for k in range(90):
        z = R.uniform(Z0 + 12, Z1 - 12); s = R.choice([-1, 1]); w, h = seccion(z); x = eje(z) + s * R.uniform(30, w - 3); u = abs(x - eje(z)) / w
        if k % 2: pincho(m, V3(x, suelo(z) - 4.5, z), R.uniform(5, 15) * u, R.uniform(1.2, 3.0), True)
        else: pincho(m, V3(x, suelo(z) - 5.5 + (1 - u ** 2.6) ** (1 / 2.6) * (h + 5.5) + 1, z), R.uniform(5, 14), R.uniform(1.0, 2.6), False)
    for k in range(26):          # racimos de cristales azules: la única luz fría de aquí abajo
        z = Z0 + 20 + (Z1 - Z0 - 44) * (k + .5) / 26; s = 1 if k % 2 else -1; w, h = seccion(z); cerca = k % 4 < 2; x = eje(z) + s * (R.uniform(22.6, 24) if cerca else R.uniform(40, 52)); y = suelo(z) - (1.6 if cerca else 3.6); e = 1.0 if cerca else 2.1; g = k % 3 != 0; col = (.35, .80, 1.0) if g else (.72, .45, 1.0)
        for j in range(6): a = R.uniform(0, 6.28); d = unit(V3(math.cos(a) * .55, 1, math.sin(a) * .55)); L = R.uniform(2.2, 4.6) * e; q = Malla(); q.torno([(.32 * e, 0), (.36 * e, L * .72), (0, L)], (0, 0, 0), 6, 'luz', np.array(col) * R.uniform(.55, 1.0), liso=False); u = unit(np.cross(d, [0, 0, 1.0])); v = np.cross(u, d); m.une(q, np.stack([u, d, v], 1), V3(x + math.cos(a) * .5 * e, y, z + math.sin(a) * .5 * e))
        LUC.append((x, y + 3.4 * e, z, *((1.6 * e, 6.4 * e, 10.5 * e) if g else (6.2 * e, 2.6 * e, 10.5 * e)), 26.0 * e))
    for s in (-1, 1): brasero(m, eje(Z0 + 11) + s * 17.4, Z0 + 11, 1.7, .9)
    calavera_gigante(m); cuello(m); salida(m); return m


def submundo(rap=False):
    m = submundo_mallas(); tmp = pl.suelo; cat.ALB['hueso'] = .7; cat.hornea(m, None, LUC, 'sub', (400.0, 70.0), 6.0, rap, (.20, .13, .16), .86, lavas=(3.6, 1.35, .22), desat=.08)


if __name__ == '__main__': m = submundo_mallas(); print('submundo', m.n_tri(), 'luces', len(LUC))
