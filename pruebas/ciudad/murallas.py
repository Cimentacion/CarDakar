"""Murallas, torres, puertas, ayuntamiento y el monte que hay detrás de la catedral"""
import math, numpy as np
from shapely.geometry import Polygon, LineString, box
from malla import *
import plano as pl
from plano import suelo
PI = (1.0, .92, .78)


def lienzo(m, a, b, h, gr, ya, yb, fuera, almenas=True, col=PI, paso=2.3, base=None):
    """Muro de a a b (2D x,z). "fuera" = +1 si lo de fuera queda a la derecha al ir de a a b visto desde arriba… se dan las dos caras"""
    a, b = np.asarray(a, float), np.asarray(b, float); L = np.linalg.norm(b - a); e = (b - a) / L; n = np.array([-e[1], e[0]]) * fuera; P = lambda v, y: V3(v[0], y, v[1]); k = max(1, int(L / 9))
    for i in range(k):
        t0, t1 = i / k, (i + 1) / k; p0, p1 = a + (b - a) * t0, a + (b - a) * t1; y0, y1 = ya + (yb - ya) * t0, ya + (yb - ya) * t1; o0, o1 = p0 + n * gr / 2, p1 + n * gr / 2; i0, i1 = p0 - n * gr / 2, p1 - n * gr / 2; f = lambda *q: m.quad(*(q if fuera < 0 else q[::-1]), 'muralla', col)
        d = (base if base is not None else 1.6); tal = n * .5
        # talud abajo, paño y corona
        f(P(o1 + tal, y1 - d), P(o0 + tal, y0 - d), P(o0, y0 + 2.4), P(o1, y1 + 2.4)); f(P(o1, y1 + 2.4), P(o0, y0 + 2.4), P(o0, y0 + h), P(o1, y1 + h)); f(P(i0, y0 - d), P(i1, y1 - d), P(i1, y1 + h - .9), P(i0, y0 + h - .9)); f(P(i0, y0 + h - .9), P(i1, y1 + h - .9), P(o1, y1 + h - .9), P(o0, y0 + h - .9))
        q0, q1 = o0 - n * .62, o1 - n * .62; f(P(q0, y0 + h - .9), P(q1, y1 + h - .9), P(q1, y1 + h), P(q0, y0 + h)); f(P(q0, y0 + h), P(q1, y1 + h), P(o1, y1 + h), P(o0, y0 + h)); m.barra(P(o0 + n * .08, y0 + h - 1.15), P(o1 + n * .08, y1 + h - 1.15), .34, .26, 'sillar', PI)
    if almenas:
        k = int(L / paso)
        for i in range(k):
            t = (i + .5) / k; p = a + (b - a) * t + n * (gr / 2 - .31); y = ya + (yb - ya) * t + h; u = e * .66; w = n * .31; q = [p - u - w, p + u - w, p + u + w, p - u + w]; c = P(p, y + 1.62)
            for j in range(4): A, B = q[j], q[(j + 1) % 4]; r = (P(A, y), P(B, y), P(B, y + 1.25), P(A, y + 1.25)); m.quad(*(r if fuera < 0 else r[::-1]), 'muralla', col); r = [P(A, y + 1.25), P(B, y + 1.25), c]; m.tris([r if fuera < 0 else r[::-1]], 'sillar', np.array(col) * .95)


def torre(m, c, r, y, h, lados=14, techo=False, col=PI, base=2.0, saeteras=4):
    P = V3(c[0], y, c[1]); m.torno([(r + .7, -base), (r, 3.0), (r, h - 1.6)], P, lados, 'muralla', col, liso=True); m.torno([(r, h - 1.6), (r + .55, h - .7), (r + .55, h + .1)], P, lados, 'sillar', PI, liso=False); m.torno([(r + .55, h + .1), (r - .1, h + .1), (r - .1, h - .8), (0, h - .8)], P, lados, 'muralla', np.array(col) * .8, liso=False)
    for i in range(lados):         # ménsulas y almenas
        a0, a1 = (i + .2) * math.tau / lados, (i + .8) * math.tau / lados; R0, R1 = r + .55, r - .1; q = [V3(math.cos(a) * R, 0, math.sin(a) * R) + P for a, R in ((a0, R0), (a1, R0), (a1, R1), (a0, R1))]
        for j in range(4): A, B = q[j], q[(j + 1) % 4]; m.quad(B + V3(0, h + .1, 0), A + V3(0, h + .1, 0), A + V3(0, h + 1.35, 0), B + V3(0, h + 1.35, 0), 'muralla', col)
        m.quad(q[3] + V3(0, h + 1.35, 0), q[2] + V3(0, h + 1.35, 0), q[1] + V3(0, h + 1.35, 0), q[0] + V3(0, h + 1.35, 0), 'sillar', PI)
    for i in range(saeteras):
        a = i * math.tau / saeteras + .4; d = V3(math.cos(a), 0, math.sin(a)); s = V3(-d[2], 0, d[0]) * .16; o = P + d * (r + .06); m.quad(o + s + V3(0, h * .52, 0), o - s + V3(0, h * .52, 0), o - s + V3(0, h * .52 + 1.7, 0), o + s + V3(0, h * .52 + 1.7, 0), 'liso', (.05, .045, .04))
    if techo: m.torno([(r + 1.1, h + .9), (r * .5, h + r * .9 + .9), (0, h + r * 1.9)], P, lados, 'teja', liso=False); m.torno([(.07, 0), (.05, 1.6), (0, 1.7)], P + V3(0, h + r * 1.85, 0), 5, 'hierro', (.2, .18, .17))


def puerta(m, x, z, w, arr, h, gr, y, torres, blason=0, pendon=(.70, .13, .12)):
    """Puerta de la muralla: arco apuntado con dovelas, rastrillo levantado, matacán y dos torres"""
    s = 1; A = Polygon(medio_punto(2 * w, arr, 16, -1.5)); W = w + 1.4; pol = box(-W, -1.6, W, h).difference(A); alto = arr + w
    for lado, zz in ((1, z - gr / 2), (-1, z + gr / 2)):
        ux = V3(-lado, 0, 0); m.panel(pol, V3(x, y, zz), ux, V3(0, 1, 0), 'muralla', PI, fondo=gr if lado > 0 else 0, mat_f='sillar', col_f=(.86, .78, .66))
        n = 17; pr = .34        # dovelas
        for k in range(n):
            a0, a1 = math.pi * k / n + .012, math.pi * (k + 1) / n - .012; cl = k == n // 2; r0, r1 = w - .02, w + 1.15 + (.45 if cl else 0); sal = pr + (.22 if cl else 0); q = [V3(x + ux[0] * math.cos(a) * r, y + arr + math.sin(a) * r, zz) for a, r in ((a0, r0), (a0, r1), (a1, r1), (a1, r0))]; f = V3(0, 0, -lado * sal); t = np.array(PI) * (.92 + .1 * (k % 3) / 2)
            Q = [v + f for v in q]; m.quad(*Q, 'sillar', t); [m.quad(q[(j + 1) % 4], Q[(j + 1) % 4], Q[j], q[j], 'sillar', t * .85) for j in range(4)]
        for sx in (-1, 1): m.caja(*sorted((x + sx * (w - .15), x + sx * (w + 1.25))), y + arr - .7, y + arr, *sorted((zz, zz - lado * .5)), 'sillar', PI); m.caja(*sorted((x + sx * (w - .1), x + sx * (w + 1.1))), y - 1, y + 1.3, *sorted((zz, zz - lado * .42)), 'sillar', PI)
    # cuerpo alto con matacán y almenas
    for sx in (-1, 1): m.quad(*[V3(x + sx * W, yy, zz) for yy, zz in (((y - 1, z + gr / 2 * sx), (y - 1, z - gr / 2 * sx), (y + h, z - gr / 2 * sx), (y + h, z + gr / 2 * sx)))], 'muralla', PI)
    m.caja(x - W - .3, x + W + .3, y + h, y + h + 1.0, z - gr / 2 - .7, z + gr / 2 + .3, 'sillar', PI); k = int((2 * W) / .95)
    for i in range(k + 1): xx = x - W + 2 * W * i / k; m.caja(xx - .17, xx + .17, y + h - .8, y + h, z - gr / 2 - .62, z - gr / 2, 'sillar', PI, 'rt')
    k = int(2 * W / 2.1)
    for i in range(k): xx = x - W + 2 * W * (i + .5) / k; [m.caja(xx - .6, xx + .6, y + h + 1.0, y + h + 2.3, zz, zz + .6, 'muralla', PI, 'a') for zz in (z - gr / 2 - .7, z + gr / 2 - .3)]
    # rastrillo levantado: rejas con pinchos asomando por arriba
    yr = y + alto - 2.6; zz = z - gr * .18
    for i in range(int(2 * w / .75) + 1):
        xx = x - w + .1 + i * .75; m.barra((xx, yr, zz), (xx, y + alto + .2, zz), .13, .13, 'hierro', (.20, .17, .15)); m.torno([(0, -.5), (.13, 0)], (xx, yr, zz), 4, 'hierro', (.24, .2, .18), liso=False)
    for yy in (yr + .5, yr + 1.3, yr + 2.1): m.barra((x - w, yy, zz), (x + w, yy, zz), .13, .13, 'hierro', (.20, .17, .15))
    # portones de madera abiertos, pegados al paso
    for sx in (-1, 1):
        x0 = x + sx * (w - .12); q = [V3(x0, y + .05, z + gr / 2 - .2), V3(x0, y + .05, z + gr / 2 + w * .9), V3(x0, y + arr + 2, z + gr / 2 + w * .9), V3(x0, y + arr + 2, z + gr / 2 - .2)]
    # escudo y pendones
    e = Polygon([(-.95, 1.15), (.95, 1.15), (.95, 0), (.62, -.8), (0, -1.3), (-.62, -.8), (-.95, 0)]); o = V3(x, y + alto + 2.0, z - gr / 2 - .34); m.panel(e, o, V3(-1, 0, 0), V3(0, 1, 0), 'liso', pendon, fondo=.3, exterior=True, mat_f='sillar', col_f=PI); [m.caja(o[0] - a, o[0] + a, o[1] + b0, o[1] + b1, o[2] - .06, o[2], 'oro', (1, 1, 1), 't') for a, b0, b1 in ((.13, -1.1, 1.15), (.95, .2, .46))]
    if torres:
        for sx in (-1, 1):
            c = (x + sx * (w + 4.2), z); torre(m, c, 4.2, y, h + 4.4, 16, True, base=2.4); d = V3(0, 0, -1); xx = c[0]; zf = z - 4.36; y1 = y + h + .5
            m.barra((xx - 1.0, y1, zf - .16), (xx + 1.0, y1, zf - .16), .09, .09, 'madera', (.5, .38, .28)); L = 5.6; n = 5
            for i in range(n):
                v0, v1 = i / n, (i + 1) / n; o0, o1 = -.18 - .10 * math.sin(v0 * 5), -.18 - .10 * math.sin(v1 * 5); c0 = np.array(pendon) * (1 - .1 * v0); m.quad((xx + .85, y1 - L * v1, zf + o1), (xx - .85, y1 - L * v1, zf + o1), (xx - .85, y1 - L * v0, zf + o0), (xx + .85, y1 - L * v0, zf + o0), 'tela', c0)
                if i in (1, 2): m.quad((xx + .2, y1 - L * v1, zf + o1 - .02), (xx - .2, y1 - L * v1, zf + o1 - .02), (xx - .2, y1 - L * v0, zf + o0 - .02), (xx + .2, y1 - L * v0, zf + o0 - .02), 'tela', (.92, .74, .26))
            m.quad((xx + .6, y1 - L * .36, zf - .34), (xx - .6, y1 - L * .36, zf - .34), (xx - .6, y1 - L * .27, zf - .34), (xx + .6, y1 - L * .27, zf - .34), 'tela', (.92, .74, .26))
            m.tris([[(xx + .85, y1 - L, zf - .1), (xx, y1 - L - 1.1, zf - .1), (xx - .85, y1 - L, zf - .1)]], 'tela', np.array(pendon) * .9)


def murallas():
    m = Malla(); A = pl.ANCHO; H1 = 11.5; g1 = [(x, w) for x, w, _ in pl.PUERTAS1]
    for i, (x, w, arr) in enumerate(pl.PUERTAS1): puerta(m, x, 0.0, w, arr, arr + w + (4.6 if x == 0 else 3.6), 5.2, .4, True, i, [(.70, .13, .12), (.14, .30, .56), (.16, .42, .26)][i])
    # muralla de delante: tramos entre puertas
    ps = sorted([(x - w - 8.0, x + w + 8.0) for x, w in g1]); cor = [-A] + [v for p in ps for v in p] + [A]
    for a, b in zip(cor[0::2], cor[1::2]):
        n = max(1, round((b - a) / 34)); q = np.linspace(a, b, n + 1); [lienzo(m, (q[i], 0), (q[i + 1], 0), H1, 3.4, .4, .4, -1) for i in range(n)]; [torre(m, (v, -.8), 3.6, .4, 15.5, 13) for v in q[1:-1]]
    for sx in (-1, 1): torre(m, (sx * A, 0), 5.4, .4, 18, 16, True)
    # costados y espalda
    zf = 640.0; zs = np.linspace(0, zf, 19)
    for sx in (-1, 1):
        for i in range(len(zs) - 1): lienzo(m, (sx * A, zs[i]), (sx * A, zs[i + 1]), H1, 3.2, float(suelo(min(zs[i], 520))), float(suelo(min(zs[i + 1], 520))), -sx, paso=3.0, base=8.0)
        for z in zs[1:-1]: torre(m, (sx * (A + .8), z), 3.7, float(suelo(min(z, 520))), 15.5, 10, base=8.0, saeteras=0)
    y = float(suelo(520)); q = np.linspace(-A, A, 9); [lienzo(m, (q[i], zf), (q[i + 1], zf), H1, 3.2, y, y, 1, base=8.0, paso=3.0) for i in range(8)]; [torre(m, (v, zf + .8), 3.7, y, 15.5, 10, base=8.0, saeteras=0) for v in q]
    # la que rodea el casco viejo
    H2 = 9.5; ps = sorted([(x - w - 5.6, x + w + 5.6) for x, w, _ in pl.PUERTAS2]); cor = [-A] + [v for p in ps for v in p] + [A]; y = float(suelo(pl.ZM))
    for i, (x, w, arr) in enumerate(pl.PUERTAS2):
        puerta(m, x, pl.ZM, w, arr, arr + w + 3.0, 4.4, y, False, i, [(.70, .13, .12), (.80, .58, .16), (.42, .16, .46)][i]); [torre(m, (x + s * (w + 3.4), pl.ZM), 3.0, y, arr + w + 5.2, 12, True) for s in (-1, 1)]
    for a, b in zip(cor[0::2], cor[1::2]):
        if b - a < 1: continue
        n = max(1, round((b - a) / 36)); q = np.linspace(a, b, n + 1); [lienzo(m, (q[i], pl.ZM), (q[i + 1], pl.ZM), H2, 3.0, y, y, -1) for i in range(n)]; [torre(m, (v, pl.ZM - .6), 3.2, y, 13, 12) for v in q[1:-1]]
    ayuntamiento(m); return m


def ayuntamiento(m):
    """Torre alta de ladrillo con reloj junto a la plaza (como la del dibujo)"""
    from casas import fachada, uvmod
    a = math.radians(0); x, z = pl.PLAZA[0] + 57.0, pl.PLAZA[1] - 22.0; y = float(suelo(z)) - .4; s = 4.2; P = V3(x, y, z); H = 39.0; bl = (1.0, .96, .9)
    q = [(x - s, z - s), (x + s, z - s), (x + s, z + s), (x - s, z + s)]
    for i in range(4): A, B = np.array(q[(i + 1) % 4]), np.array(q[i]); fachada(m, A, B, y, 12, H / 12, lambda p, k, n: (17 if p in (3, 5, 7, 9) and True else 18), bl, 8.4)
    for h, g, al in ((6.5, .25, .4), (H * .5, .2, .35), (H - .6, .35, .7), (H + .1, .75, .6)): m.caja(x - s - g, x + s + g, y + h, y + h + al, z - s - g, z + s + g, 'sillar', PI)
    for d, ux in ((V3(0, 0, -1), V3(-1, 0, 0)), (V3(-1, 0, 0), V3(0, 0, 1)), (V3(0, 0, 1), V3(1, 0, 0)), (V3(1, 0, 0), V3(0, 0, -1))):
        o = P + d * (s + .06) + V3(0, H - 4.6, 0); k = 24
        for r0, r1, c, e, mt in ((0, 1.9, (.95, .92, .84), .04, 'liso'), (1.9, 2.25, (.9, .8, .6), .16, 'oro')):
            for i in range(k):
                a0, a1 = i * math.tau / k, (i + 1) * math.tau / k; f = lambda a, r: o + d * e + ux * math.cos(a) * r + V3(0, math.sin(a) * r, 0); m.quad(f(a0, r0), f(a0, r1), f(a1, r1), f(a1, r0), mt, c)
        for i in range(12): aa = i * math.pi / 6; c0 = o + d * .07 + ux * math.cos(aa) * 1.55 + V3(0, math.sin(aa) * 1.55, 0); c1 = o + d * .07 + ux * math.cos(aa) * 1.8 + V3(0, math.sin(aa) * 1.8, 0); m.barra(c0, c1, .12, .03, 'liso', (.08, .07, .07))
        for aa, L, w in ((2.4, 1.0, .16), (1.1, 1.5, .11)): m.barra(o + d * .09, o + d * .09 + ux * math.cos(aa) * L + V3(0, math.sin(aa) * L, 0), w, .03, 'liso', (.08, .07, .07))
    # matacán, almenas y campanario
    yy = y + H + .7; S = s + .75
    for i in range(5):
        for sx, sz in ((1, 0), (0, 1)):
            for g in (-1, 1): u = -S + 2 * S * (i + .5) / 5; c = (x + (g * (S - .25) if sx else u), z + (g * (S - .25) if sz else u)); m.caja(c[0] - (.25 if sx else .5), c[0] + (.25 if sx else .5), yy, yy + 1.2, c[1] - (.5 if sx else .25), c[1] + (.5 if sx else .25), 'sillar', PI, 'a')
    t = 2.7; hb = 7.5
    for d, ux in ((V3(0, 0, -1), V3(-1, 0, 0)), (V3(-1, 0, 0), V3(0, 0, 1)), (V3(0, 0, 1), V3(1, 0, 0)), (V3(1, 0, 0), V3(0, 0, -1))): m.panel(Polygon([(-t, 0), (t, 0), (t, hb), (-t, hb)]).difference(Polygon(medio_punto(2.6, 4.2, 10, 1.2))), V3(x, yy, z) + d * t, ux, V3(0, 1, 0), 'sillar', PI, fondo=.7)
    m.caja(x - t - .4, x + t + .4, yy + hb, yy + hb + .5, z - t - .4, z + t + .4, 'sillar', PI); m.torno([(.3, 3.9), (.42, 3.5), (.62, 2.8), (.95, 2.2), (1.0, 2.0)][::-1], V3(x, yy, z), 14, 'oro', (.75, .62, .42)); m.barra((x - t, yy + 4.1, z), (x + t, yy + 4.1, z), .3, .3, 'madera', (.5, .38, .3))
    for k in range(4): a0, a1 = k * math.pi / 2 + math.pi / 4, (k + 1) * math.pi / 2 + math.pi / 4; r = (t + .5) * math.sqrt(2); m.tris([[V3(x + math.cos(a1) * r, yy + hb + .5, z + math.sin(a1) * r), V3(x + math.cos(a0) * r, yy + hb + .5, z + math.sin(a0) * r), V3(x, yy + hb + 6.0, z)]], 'teja')
    m.torno([(.08, 0), (.05, 2.4), (0, 2.5)], V3(x, yy + hb + 5.9, z), 5, 'hierro', (.25, .22, .2)); m.torno([(0, 0), (.3, .3), (0, .6)], V3(x, yy + hb + 6.4, z), 8, 'oro')


if __name__ == '__main__': m = murallas(); print('murallas', m.n_tri())
