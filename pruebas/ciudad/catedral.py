"""Catedral gótica: exterior (fachada con tres portadas, rosetón, torre alta, cimborrio y arbotantes) e interior con la rampa"""
import math, numpy as np
from shapely.geometry import Polygon, Point, box, LineString
from shapely.ops import unary_union
from malla import *
import plano as pl
from plano import suelo
PI = (1.0, .95, .84); PI2 = (.90, .84, .73); Y = pl.Y_CAT; ZC = pl.ZC
H_N, H_C = 31.0, 43.0            # alto de los muros de la nave y de la cumbrera
H_L = 16.5                       # naves laterales


def pinaculo(m, p, e=1.0, h=5.0, col=PI):
    f0 = m.fino
    p = np.asarray(p, float); s = .5 * e; m.caja(p[0] - s, p[0] + s, p[1], p[1] + h * .42, p[2] - s, p[2] + s, 'sillar', col, 'a'); y = p[1] + h * .42
    for d in ((1, 0), (-1, 0), (0, 1), (0, -1)):        # gabletes
        d3 = V3(d[0], 0, d[1]); t = V3(-d[1], 0, d[0]) * s * 1.05; o = V3(p[0], y, p[2]) + d3 * s * 1.08; m.tris([[o + t, o - t, o + V3(0, s * 1.9, 0)]] if np.dot(np.cross(-2 * t, V3(0, 1, 0)), d3) > 0 else [[o - t, o + t, o + V3(0, s * 1.9, 0)]], 'sillar', np.array(col) * .95)
    q = [V3(p[0] + a * s * .9, y, p[2] + b * s * .9) for a, b in ((-1, -1), (-1, 1), (1, 1), (1, -1))]; ap = V3(p[0], p[1] + h, p[2])
    for i in range(4):
        m.tris([[q[i], q[(i + 1) % 4], ap]], 'sillar', col); m.fino = m.det
        for t in (.3, .65): c = q[i] + (ap - q[i]) * t; m.torno([(0, -.14 * e), (.15 * e, 0), (0, .16 * e)], c, 4, 'sillar', PI2, liso=False)
        m.fino = f0
    m.torno([(0, 0), (.2 * e, .2 * e), (0, .5 * e)], ap - V3(0, .1, 0), 5, 'sillar', col)


def ventana_g(m, o, ux, w, arr, y0, mat_v, uv, fondo=.55, agudo=1.0, col=PI, traza=True, parteluz=1, orla=.34, luzcol=(1, 1, 1)):
    """Vidriera apuntada con marco y tracería dentro de un hueco ya abierto (o = centro abajo, en el plano de la pared)"""
    ux = np.asarray(ux, float); n = np.cross(ux, [0, 1, 0]); h = arr + alto_ojiva(w, agudo) - y0; P = Polygon(mueve(ojiva(w, arr, 7, agudo, y0)))
    f = lambda v: np.stack([uv[0] + (v[..., 0] / w + .5) * (uv[2] - uv[0]), uv[3] + (v[..., 1] - y0) / h * (uv[1] - uv[3])], -1); m.panel(P, o - n * fondo, ux, V3(0, 1, 0), mat_v, luzcol, uv=f)
    if traza:
        g = .2; rs = [LineString([(w * ((i + 1) / (parteluz + 1) - .5), y0), (w * ((i + 1) / (parteluz + 1) - .5), arr + w * .1)]).buffer(g / 2, cap_style=2) for i in range(parteluz)]
        k = parteluz + 1; sw = w / k
        for i in range(k): q = LineString(mueve(ojiva(sw, arr - sw * .1, 4, 1.0, arr - sw * .1), (i + .5) * sw - w / 2)[1:]); rs.append(q.buffer(g / 2, cap_style=2, join_style=2))
        yc = arr + w * .42; rs.append(Point(0, yc).buffer(w * .21, 3).difference(Point(0, yc).buffer(w * .21 - g, 3))); T = unary_union(rs).intersection(P); m.panel(T, o - n * (fondo - .16), ux, V3(0, 1, 0), 'sillar', np.array(col) * .92, fondo=.0)


def portada(m, x, z, w, arr, prof, col=PI, gab=True):
    """Portada abocinada: arquivoltas apuntadas en degradado, columnillas, figuras y gablete"""
    n = 5; dw = 1.1; y = Y
    for i in range(n):
        w0 = w + 2 * dw * (n - i) / 2 * 1.0; w1 = w0 - dw; zz = z - prof + prof * i / n; z2 = z - prof + prof * (i + 1) / n; t = np.array(col) * (.98 if i % 2 == 0 else .88)
        a0, a1 = ojiva(w0, arr, 9, 1.0, -.5), ojiva(w1, arr, 9, 1.0, -.5); m.panel(Polygon(a0).difference(Polygon(a1)), V3(x, y, zz), V3(-1, 0, 0), V3(0, 1, 0), 'sillar', t, fondo=prof / n + .02, col_f=t * .92)
        for s in (-1, 1): m.torno([(.26, -.4), (.26, .2), (.16, .4), (.16, arr - .6), (.28, arr - .2), (.28, arr)], V3(x + s * (w1 / 2 + .22), y, zz - .12), 8, 'sillar', np.array(col) * .96)
        pa = mueve(ojiva(w1 + .42, arr, 13, 1.0, arr))[2:]; pa = [V3(x - a, y + b, zz - .1) for a, b in pa]
        for a, b in zip(pa[:-1], pa[1:]): m.barra(a, b, .26, .26, 'sillar', np.array(col) * .97)
        if i in (1, 3):
            for s in (-1, 1):
                from casas import estatua; m.fino = m.det; estatua(m, V3(x + s * (w1 / 2 + .30), y + 2.2, zz - .42), 1.25, np.array(col) * .93, 'sillar', math.pi, cap=i == 3); m.torno([(.12, 0), (.34, .5), (.34, .62)], V3(x + s * (w1 / 2 + .30), y + 1.55, zz - .42), 7, 'sillar', PI2, tapa=True); m.fino = None
    if gab:
        W = w + 2 * dw * n / 2 + 1.0; h0 = arr + alto_ojiva(W) * .55; hg = W * .98; tri = Polygon([(-W / 2, h0), (W / 2, h0), (0, h0 + hg)]).difference(Polygon(ojiva(w + dw * n, arr, 13, 1.0, -.5))).difference(Point(0, h0 + hg * .50).buffer(W * .10))
        m.panel(tri, V3(x, y, z - prof - .35), V3(-1, 0, 0), V3(0, 1, 0), 'sillar', PI, fondo=.4, exterior=True); m.torno([(W * .1, 0), (W * .06, .1)], V3(x, y + h0 + hg * .5, z - prof), 10, 'sillar', PI2)
        for s in (-1, 1):
            a, b = V3(x + s * W / 2, y + h0, z - prof - .5), V3(x, y + h0 + hg, z - prof - .5); m.barra(a, b, .5, .3, 'sillar', PI)
            m.fino = m.det
            for t in np.linspace(.12, .9, 6): m.torno([(0, -.1), (.24, .12), (.1, .4), (0, .45)], a + (b - a) * t + V3(0, .15, 0), 5, 'sillar', PI2)
            m.fino = None
            pinaculo(m, V3(x + s * (W / 2 + .35), y + h0 - 2.5, z - prof - .3), 1.3, 9.5)
        m.torno([(.12, 0), (.12, .8), (.5, 1.1), (.3, 1.5), (.5, 1.8), (0, 2.5)], V3(x, y + h0 + hg - .1, z - prof - .4), 6, 'sillar', PI)


def torre_g(m, x, z, s, h, flecha, pisos=5):
    """Torre campanario con contrafuertes, ventanales apuntados y chapitel calado"""
    m.caja(x - s, x + s, Y + 14.2, Y + h * .38, z - s, z + s, 'sillar', PI, 'ar'); m.quad(*[V3(x + math.copysign(s, x), yy, zz) for yy, zz in (((Y - 3, z + s), (Y - 3, z - s), (Y + 14.2, z - s), (Y + 14.2, z + s)) if x > 0 else ((Y - 3, z - s), (Y - 3, z + s), (Y + 14.2, z + s), (Y + 14.2, z - s)))], 'sillar', PI); y0 = Y + h * .38; hp = (h - h * .38) / (pisos - 2); y = y0
    for k in range(pisos - 2):
        g = s - .25 * k; w = (g * 2 - 2.2) / 2
        for d, ux in ((V3(0, 0, -1), V3(-1, 0, 0)), (V3(-1, 0, 0), V3(0, 0, 1)), (V3(0, 0, 1), V3(1, 0, 0)), (V3(1, 0, 0), V3(0, 0, -1))):
            hu = [Polygon(mueve(ojiva(w - .7, hp * .62, 7, 1.0, 1.4), q)) for q in (-w / 2, w / 2)]; o = V3(x, y, z) + d * g; m.panel(box(-g, 0, g, hp).difference(unary_union(hu)), o, ux, V3(0, 1, 0), 'sillar', PI, fondo=.7)
            for q in (-w / 2, w / 2): m.panel(Polygon(mueve(ojiva(w - .7, hp * .62, 7, 1.0, 1.4), q)), o - d * .7, ux, V3(0, 1, 0), 'liso', (.10, .09, .085)); m.barra(o + ux * q - d * .3 + V3(0, 1.4, 0), o + ux * q - d * .3 + V3(0, hp * .72, 0), .22, .22, 'sillar', PI)
            m.barra(o + ux * -g + V3(0, .1, 0) + d * .12, o + ux * g + V3(0, .1, 0) + d * .12, .5, .4, 'sillar', PI)
        y += hp
    g = s - .25 * (pisos - 3); m.caja(x - g - .5, x + g + .5, y, y + .8, z - g - .5, z + g + .5, 'sillar', PI)
    for a in (-1, 1):
        for b in (-1, 1):
            if b * 1 > 0 and a * x < 0: continue
            for k, (yy, gr) in enumerate(((Y + h * .20, 1.15), (Y + h * .38, 1.0), (Y + h * .70, .8))): ya = Y - 3 if k == 0 else (Y + h * .20 if k == 1 else Y + h * .38); m.caja(*sorted((x + a * (s - .3), x + a * (s + gr))), ya, yy, *sorted((z + b * (s - 1.6), z + b * (s + gr))), 'sillar', PI2, 'a')
            pinaculo(m, V3(x + a * (g + .1), y + .5, z + b * (g + .1)), 1.4, 9.0); pinaculo(m, V3(x + a * (s + .3), Y + h * .70, z + b * (s + .3)), 1.0, 7.0)
    for i in range(4): u = (i + .5) / 4 * 2 - 1; [m.caja(*q, 'sillar', PI, 'a') for q in ((x + u * g - .35, x + u * g + .35, y + .8, y + 2.0, z - g - .4, z - g), (x + u * g - .35, x + u * g + .35, y + .8, y + 2.0, z + g, z + g + .4))]
    r = g * .92; m.torno([(r, 0), (r * .5, flecha * .5), (.12, flecha)], V3(x, y + .8, z), 8, 'sillar', PI, liso=False, giro=math.pi / 8)
    for k in range(8):
        a = k * math.pi / 4 + math.pi / 8
        m.fino = m.det
        for t in np.linspace(.06, .92, 9): q = r * (1 - t) + .12 * t; m.torno([(0, -.12), (.26, .1), (0, .42)], V3(x + math.cos(a) * q * 1.02, y + .8 + flecha * t, z + math.sin(a) * q * 1.02), 4, 'sillar', PI2, liso=False)
        m.fino = None
        a2 = k * math.pi / 4; q = r * .82; d = V3(math.cos(a2), 0, math.sin(a2)); ux = np.cross([0, 1, 0], d); m.panel(Polygon(ojiva(1.1, 1.8, 5, 1.0, .2)), V3(x, y + 1.4, z) + d * r * .93, ux, V3(0, 1, 0) * 1.0 - d * .115, 'liso', (.10, .09, .085))
    m.torno([(.12, 0), (.4, .4), (.12, .9), (.08, 2.6), (0, 2.7)], V3(x, y + .7 + flecha, z), 6, 'oro'); m.barra(V3(x - .7, y + 2.4 + flecha, z), V3(x + .7, y + 2.4 + flecha, z), .16, .16, 'oro')


UV_ROS = (2 / 1024, 2 / 1024, 510 / 1024, 510 / 1024)
def uv_vent(k): k = k % 12; x, y = (512 + k * 128, 0) if k < 4 else ((k - 4) * 128, 512); return ((x + 3) / 1024, (y + 3) / 1024, (x + 125) / 1024, (y + 508) / 1024)


def rosa(m, o, ux, r, mat, col=(1, 1, 1), fondo=.5, piedra=PI, haz=True):
    ux = np.asarray(ux, float); n = np.cross(ux, [0, 1, 0]); uv = UV_ROS; f = lambda v: np.stack([uv[0] + (v[..., 0] / r * .5 + .5) * (uv[2] - uv[0]), uv[3] + (v[..., 1] / r * .5 + .5) * (uv[1] - uv[3])], -1); m.panel(Point(0, 0).buffer(r, 12), o - n * fondo, ux, V3(0, 1, 0), mat, col, uv=f)
    if haz:
        T = [Point(0, 0).buffer(r, 12).difference(Point(0, 0).buffer(r - .3, 12)), Point(0, 0).buffer(r * .30).difference(Point(0, 0).buffer(r * .30 - .18))] + [LineString([(math.cos(a) * r * .14, math.sin(a) * r * .14), (math.cos(a) * r, math.sin(a) * r)]).buffer(.10, cap_style=2) for a in np.arange(12) * math.tau / 12]
        T += [Point(math.cos(a) * r * .845, math.sin(a) * r * .845).buffer(r * .15, 3).difference(Point(math.cos(a) * r * .845, math.sin(a) * r * .845).buffer(r * .15 - .13, 3)) for a in (np.arange(12) + .5) * math.tau / 12]; m.panel(unary_union(T), o - n * (fondo - .22), ux, V3(0, 1, 0), 'sillar', np.array(piedra) * .95, fondo=.2, exterior=True)


def exterior(m):
    VO = (.32, .33, .40); z0 = ZC; gr = 4.0; A = 28.0; xs = 17.4
    # ---- fachada: paño central con tres portadas, galería de reyes, rosetón y gablete
    pw = 15.2; sw = 8.4; hc = [Polygon(ojiva(pw, 5.4, 13, 1.0, -2)), Polygon(mueve(ojiva(sw, 5.2, 11, 1.0, -2), xs)), Polygon(mueve(ojiva(sw, 5.2, 11, 1.0, -2), -xs))]; B = 12.6
    cen = Polygon([(-B, -2), (B, -2), (B, H_N + 2), (0, H_C + 5.5), (-B, H_N + 2)]).difference(hc[0]).difference(Point(0, 27.4).buffer(6.6, 16)); m.panel(cen, V3(0, Y, z0), V3(-1, 0, 0), V3(0, 1, 0), 'sillar', PI, fondo=1.6)
    rosa(m, V3(0, Y + 27.4, z0), V3(-1, 0, 0), 6.6, 'vidriera', VO, .9)
    for k in range(4): r = 6.6 + .35 + k * .42; q = [V3(-math.cos(a) * r, Y + 27.4 + math.sin(a) * r, z0 - .12 - .12 * k) for a in np.linspace(0, math.tau, 33)]; [m.barra(a, b, .30, .34, 'sillar', np.array(PI) * (.98 - .05 * (k % 2))) for a, b in zip(q[:-1], q[1:])] if k < 3 else None
    for s in (-1, 1):       # cuerpos laterales (uno es la base de la torre grande)
        x0, x1 = (B, A) if s > 0 else (-A, -B); lat = box(min(-x0, -x1), -2, max(-x0, -x1), H_N if s < 0 else H_N).difference(hc[1 if s < 0 else 2]); w2 = Polygon(mueve(ojiva(4.4, 22.2, 9, 1.0, 16.2), -s * 20.3)); m.panel(lat.difference(w2), V3(0, Y, z0), V3(-1, 0, 0), V3(0, 1, 0), 'sillar', PI, fondo=1.4); ventana_g(m, V3(s * 20.3, Y, z0), V3(-1, 0, 0), 4.4, 22.2, 16.2, 'vidriera', uv_vent(3 + s), 1.0, luzcol=VO)
    portada(m, 0, z0 + 2.2, 15.2 - 1.1 * 0, 5.4, 3.6); [portada(m, s * xs, z0 + 1.6, sw, 5.2, 2.6) for s in (-1, 1)]
    # galería de los reyes
    from casas import estatua
    m.fino = None
    m.caja(-A, A, Y + 15.0, Y + 15.4, z0 - .9, z0 + .1, 'sillar', PI); m.caja(-B, B, Y + 19.4, Y + 19.9, z0 - .9, z0 + .1, 'sillar', PI)
    for i in range(13):
        x = -B + 1.0 + i * (2 * B - 2) / 12; m.barra(V3(x + .93, Y + 15.4, z0 - .75), V3(x + .93, Y + 18.4, z0 - .75), .2, .2, 'sillar', PI) if i < 12 else None
        if i % 1 == 0 and abs(x) > 3.6 or True: m.fino = m.det; estatua(m, V3(x, Y + 15.4, z0 - .45), 1.45, np.array(PI) * .95, 'sillar', math.pi, espada=i % 3 == 0, cap=i % 3 == 1); m.fino = None
    for i in range(12): x = -B + 1.0 + (i + .5) * (2 * B - 2) / 12 ; q = [V3(x - a, Y + b, z0 - .75) for a, b in mueve(ojiva(1.75, 18.2, 5, 1.0, 18.2))[1:]]; [m.barra(a, b, .2, .2, 'sillar', PI) for a, b in zip(q[:-1], q[1:])]
    for s in (-1, 1):        # contrafuertes de la fachada
        for x, h in ((B, 40), (A + .4, 36 if s < 0 else 34)): m.caja(s * x - 1.1, s * x + 1.1, Y - 3, Y + h * .55, z0 - 3.0, z0 + 1, 'sillar', PI2, 'a'); m.caja(s * x - .95, s * x + .95, Y + h * .55, Y + h, z0 - 1.9, z0 + 1, 'sillar', PI2, 'a'); pinaculo(m, V3(s * x, Y + h * .55, z0 - 2.4), 1.2, 7); pinaculo(m, V3(s * x, Y + h, z0 - .9), 1.7, 10)
        a, b = V3(s * B, Y + H_N + 2, z0 - .4), V3(0, Y + H_C + 5.5, z0 - .4); m.barra(a, b, .9, .5, 'sillar', PI); [m.torno([(0, -.1), (.36, .2), (.12, .7), (0, .75)], a + (b - a) * t + V3(0, .25, 0), 5, 'sillar', PI2) for t in np.linspace(.08, .94, 9)]
    m.torno([(.3, 0), (.3, 1), (.9, 1.5), (.5, 2.1), (.9, 2.6), (0, 3.6)], V3(0, Y + H_C + 5.3, z0 - .2), 6, 'sillar', PI)
    # ---- torre grande (izquierda, como en el dibujo) y torrecilla
    torre_g(m, 21.0, z0 + 8.2, 7.6, 62.0, 27.0, 5); torre_g(m, -21.6, z0 + 7.2, 6.4, 37.0, 13.0, 3)
    # ---- cuerpo: nave central, laterales, crucero, ábside
    zb = z0 + 1.6; ze = 604.0; zc0, zc1 = 548.0, 574.0; n = int((ze - 470) / pl.VANO)
    for s in (-1, 1):
        ux = V3(0, 0, 1) if s < 0 else V3(0, 0, -1); xn, xl = s * (pl.COL + 1.4), s * (pl.NAVE + 1.6); zv = [476 + pl.VANO * (k + .5) for k in range(n)]
        for (xx, h0, h1, arr, y0, w) in ((xn, H_L + 1, H_N, 24.4, 19.6, 5.2), (xl, -4, H_L - 1.5, 9.4, 4.0, 4.4)):
            hu = [Polygon(mueve(ojiva(w, arr, 9, 1.0, y0), (z - 540) * (1 if s < 0 else -1))) for z in zv if not (zc0 - 3 < z < zc1 + 3)]; a, b = (zb - 540, ze - 540) if s < 0 else (540 - ze, 540 - zb); cr = box(zc0 - 540, h0 - 1, zc1 - 540, h1 + 1) if s < 0 else box(540 - zc1, h0 - 1, 540 - zc0, h1 + 1)          # el crucero queda libre
            m.panel(box(a, h0, b, h1).difference(unary_union(hu + [cr])), V3(xx, Y, 540), ux, V3(0, 1, 0), 'sillar', PI, fondo=.8)
            for k, z in enumerate(zv):
                if not (zc0 - 3 < z < zc1 + 3): ventana_g(m, V3(xx, Y, z), ux, w, arr, y0, 'vidriera', uv_vent(k * 5 + (s > 0) * 3), .6, luzcol=VO, traza=False)
            [m.barra(V3(xx + s * .2, Y + h1 - .2, u), V3(xx + s * .2, Y + h1 - .2, v), .8, .7, 'sillar', PI) for u, v in ((zb, zc0), (zc1, ze))]
        # tejados
        T = 'teja'; e = s; f = lambda *q: m.quad(*(q if s < 0 else q[::-1]), T, (.98, .93, .9)); f(V3(s * (pl.COL + 2.2), Y + H_N - .3, zb), V3(s * (pl.COL + 2.2), Y + H_N - .3, ze), V3(0, Y + H_C, ze), V3(0, Y + H_C, zb)); f(V3(xl + s * .8, Y + H_L - 1.8, zb + 12), V3(xl + s * .8, Y + H_L - 1.8, ze), V3(xn, Y + H_L + 3.6, ze), V3(xn, Y + H_L + 3.6, zb + 12))
        # arbotantes
        for z in [476 + pl.VANO * k for k in range(1, n + 1)]:
            if zc0 - 1 < z < zc1 + 1: continue
            xo = xl + s * 2.2; m.caja(*sorted((xl - s * .2, xo + s * .9)), Y - 4, Y + H_L + 1, z - .9, z + .9, 'sillar', PI2, 'a'); m.caja(*sorted((xl + s * .6, xo + s * .4)), Y + H_L + 1, Y + H_L + 5.5, z - .75, z + .75, 'sillar', PI2, 'a'); pinaculo(m, V3((xl + xo) / 2 + s * .5, Y + H_L + 5.5, z), 1.5, 8)
            q = [V3(xo - s * .8, Y + H_L + 1.5, z)] + [V3(xo - s * (.8 + (abs(xo) - abs(xn) - .8) * t), Y + H_L + 1.5 + 9.0 * math.sin(t * math.pi / 2), z) for t in (.25, .5, .75, 1)]
            for a, b in zip(q[:-1], q[1:]): m.barra(a, b, .8, .8, 'sillar', PI)
            m.barra(V3(xo, Y + H_L + 5.2, z), V3(xn, Y + H_N - 3.2, z), .8, .7, 'sillar', PI); pinaculo(m, V3(xn + s * .3, Y + H_N, z), .9, 5)
        # brazo del crucero
        xt = s * 34.0; hu = Point(0, 24.0).buffer(4.6, 12); g = Polygon([(-13, -4), (13, -4), (13, H_N), (0, H_C), (-13, H_N)]).difference(hu); m.panel(g, V3(xt, Y, (zc0 + zc1) / 2), ux, V3(0, 1, 0), 'sillar', PI, fondo=1); rosa(m, V3(xt, Y + 24, (zc0 + zc1) / 2), ux, 4.6, 'vidriera', VO, .7, haz=False)
        for z, d in ((zc0, -1), (zc1, 1)): q = (V3(xt, Y - 4, z), V3(xn, Y - 4, z), V3(xn, Y + H_N, z), V3(xt, Y + H_N, z)); m.quad(*(q if s * d < 0 else q[::-1]), 'sillar', PI); pinaculo(m, V3(xt - s * .6, Y + H_N, z), 1.6, 9)
        zm = (zc0 + zc1) / 2
        for d, z in ((-1, zc0), (1, zc1)): q = (V3(xt + s * .4, Y + H_N - .3, z + d * .8), V3(0, Y + H_N - .3, z + d * .8), V3(0, Y + H_C, zm), V3(xt + s * .4, Y + H_C, zm)); m.quad(*(q if s * d < 0 else q[::-1]), 'teja', (.98, .93, .9))
    # ábside poligonal
    k = 7; an = [math.pi * i / k for i in range(k + 1)]; R0, R1 = pl.COL + 1.4, pl.NAVE + 1.6
    for r, h0, h1, arr, y0, w in ((R0, H_L - 2, H_N, 24.4, 19.6, 3.4), (R1, -8, H_L - 1.5, 9.4, 4.0, 4.2)):
        for i in range(k): a, b = V3(math.cos(an[i]) * r, Y, ze + math.sin(an[i]) * r), V3(math.cos(an[i + 1]) * r, Y, ze + math.sin(an[i + 1]) * r); L = np.linalg.norm(b - a); ux = (a - b) / L; m.panel(box(-L / 2, h0, L / 2, h1).difference(Polygon(ojiva(w, arr, 7, 1.0, y0))), (a + b) / 2, ux, V3(0, 1, 0), 'sillar', PI, fondo=.7); ventana_g(m, (a + b) / 2, ux, w, arr, y0, 'vidriera', uv_vent(i), .5, luzcol=VO, traza=False); pinaculo(m, a + V3(0, h1, 0), 1.0, 5)
    m.torno([(R0 + .8, Y + H_N - .3), (0, Y + H_C)], V3(0, 0, ze), k * 2, 'teja', (.98, .93, .9), liso=False); m.torno([(R1 + .8, Y + H_L - 1.8), (R0 - .3, Y + H_L + 3.6)], V3(0, 0, ze), k * 2, 'teja', (.98, .93, .9), liso=False)
    # ---- cimborrio octogonal con cúpula
    c = V3(0, Y, (zc0 + zc1) / 2); r = 10.4; h = 11.0
    for i in range(8): a0, a1 = i * math.pi / 4 + math.pi / 8, (i + 1) * math.pi / 4 + math.pi / 8; a, b = c + V3(math.cos(a0) * r, H_N + 4, math.sin(a0) * r), c + V3(math.cos(a1) * r, H_N + 4, math.sin(a1) * r); L = np.linalg.norm(b - a); ux = (a - b) / L; m.panel(box(-L / 2, -4, L / 2, h + 3).difference(Polygon(ojiva(3.4, h - 1.2, 7, 1.0, 5))), (a + b) / 2, ux, V3(0, 1, 0), 'sillar', PI, fondo=.7); ventana_g(m, (a + b) / 2, ux, 3.4, h - 1.2, 5, 'vidriera', uv_vent(i), .5, luzcol=VO, traza=False); pinaculo(m, a + V3(0, h + 3, 0), 1.2, 6.5)
    y0 = H_N + 4 + h + 3; m.torno([(r + .5, y0 - .4), (r + .5, y0 + .3), (r - .4, y0 + .4)], c, 8, 'sillar', PI, liso=False, giro=math.pi / 8); m.torno([(r * .97 * math.cos(t), y0 + r * 1.12 * math.sin(t)) for t in np.linspace(0, 1.42, 9)], c, 16, 'teja', (.98, .93, .9)); 
    for i in range(8): a = i * math.pi / 4 + math.pi / 8; q = [c + V3(math.cos(a) * r * .985 * math.cos(t), y0 + .1 + r * 1.13 * math.sin(t), math.sin(a) * r * .985 * math.cos(t)) for t in np.linspace(0, 1.42, 8)]; [m.barra(u, v, .34, .34, 'sillar', PI) for u, v in zip(q[:-1], q[1:])]
    yl = y0 + r * 1.1; m.torno([(1.9, 0), (1.9, .5), (1.4, .6), (1.4, 4.0), (1.8, 4.2), (1.8, 4.6)], c + V3(0, yl, 0), 8, 'sillar', PI, liso=False); m.torno([(1.7, 4.6), (1.2, 6.0), (.2, 7.2), (0, 7.3)], c + V3(0, yl, 0), 8, 'teja'); m.torno([(0, 0), (.45, .4), (0, .9), (.07, .9), (.05, 3), (0, 3.1)], c + V3(0, yl + 7.1, 0), 8, 'oro'); [m.panel(Polygon(ojiva(.7, 2.6, 5, 1.0, 1.0)), c + V3(math.cos(a) * 1.32, yl, math.sin(a) * 1.32), V3(-math.sin(a), 0, math.cos(a)) * -1.0, V3(0, 1, 0), 'liso', (.1, .09, .085)) for a in np.arange(8) * math.pi / 4]


# ====================================================================== INTERIOR
OR = (1.0, .86, .52); RO = (.62, .07, .07); LUCES = []
def arco_v(t): return np.sqrt(np.maximum(0, 1 - ((np.abs(t) + .55) / 1.55) ** 2)) / math.sqrt(1 - (.55 / 1.55) ** 2)       # perfil apuntado: 1 en el centro, 0 en los apoyos


def boveda(m, x0, x1, z0, z1, ya, yc, n=12, mat='boveda', ner='oro', col=(1, 1, 1), g=.34, formeros=True):
    xm, zm, hx, hz = (x0 + x1) / 2, (z0 + z1) / 2, (x1 - x0) / 2, (z1 - z0) / 2; t = np.linspace(-1, 1, n + 1); A = arco_v(t)
    Yv = ya + (yc - ya) * np.maximum(A[None, :], A[:, None]) + .5 * (1 - np.maximum(np.abs(t)[None, :], np.abs(t)[:, None]) ** 2); P = np.stack([np.broadcast_to(xm + hx * t[None, :], (n + 1, n + 1)), Yv, np.broadcast_to(zm + hz * t[:, None], (n + 1, n + 1))], 2)
    tr = []
    for i in range(n):
        for j in range(n):
            a, b, c, d = P[i, j], P[i, j + 1], P[i + 1, j + 1], P[i + 1, j]; tr += ([(a, b, c), (a, c, d)] if (i - n / 2 + .5) * (j - n / 2 + .5) > 0 else [(a, b, d), (b, c, d)])
    m.tris(tr, mat, col, uv=[[(v[0] / 5, v[2] / 5) for v in q] for q in tr])
    f = lambda q: [m.barra(a, b, g, g * 1.1, ner, (1, 1, 1) if ner == 'oro' else PI) for a, b in zip(q[:-1], q[1:])]
    for s in (1, -1): k = np.arange(n + 1); f([P[i, i if s > 0 else n - i] - V3(0, .16, 0) for i in k[::1]])
    if formeros: f([P[0, j] - V3(0, .2, 0) for j in range(n + 1)])
    m.torno([(0, -.55), (.5, -.35), (.62, 0)], V3(xm, yc + .45, zm), 10, 'oro')


def pilar(m, x, z, y0, alto_c, alto_v, r=1.45, dentro=None):
    """Pilar fasciculado con basa, capitel dorado y fuste que sube hasta la bóveda"""
    P = V3(x, Y, z); b = y0 - Y; m.torno([(r * 1.32, b), (r * 1.32, b + .55), (r * 1.12, b + .8), (r * 1.18, b + 1.0), (r * .98, b + 1.2)], P, 16, 'sillar', PI, lobulos=8, hond=.05); m.torno([(r * .94, b + 1.2), (r * .94, alto_c - 1.1)], P, 24, 'sillar', (.98, .92, .80), lobulos=8, hond=.10)
    m.torno([(r * .95, alto_c - 1.1), (r * 1.02, alto_c - .95), (r * .98, alto_c - .8), (r * 1.3, alto_c - .1), (r * 1.42, alto_c), (r * 1.42, alto_c + .25)], P, 16, 'oro', (1, 1, 1), lobulos=8, hond=.06)
    if dentro is not None: Q = P + V3(dentro * r * .72, 0, 0); m.torno([(.52, alto_c), (.52, alto_v - .7)], Q, 10, 'sillar', PI, lobulos=5, hond=.12); m.torno([(.53, alto_v - .7), (.8, alto_v), (.8, alto_v + .2)], Q, 10, 'oro')


def llama_vela(m, p, e=1.0): m.torno([(0, 0), (.065 * e, .11 * e), (0, .32 * e)], p, 4, 'luz', (1.0, .80, .42))


def lampara(m, x, z, y, r=2.1, n=12, techo=30.0):
    P = V3(x, y, z); m.barra(P + V3(0, 1.8, 0), V3(x, Y + techo, z), .07, .07, 'hierro', (.25, .2, .12))
    for rr, yy, k in ((r, 0, n), (r * .58, .8, n // 2)):
        q = [P + V3(math.cos(a) * rr, yy, math.sin(a) * rr) for a in np.linspace(0, math.tau, 17)]; [m.barra(a, b, .16, .22, 'oro') for a, b in zip(q[:-1], q[1:])]
        for i in range(k): a = i * math.tau / k; v = P + V3(math.cos(a) * rr, yy + .12, math.sin(a) * rr); m.torno([(.09, 0), (.05, .42)], v, 4, 'liso', (.95, .90, .78)); llama_vela(m, v + V3(0, .42, 0), 1.25)
        for i in range(4): a = i * math.pi / 2 + .3; m.barra(P + V3(math.cos(a) * rr, yy, math.sin(a) * rr), P + V3(0, 1.9, 0), .05, .05, 'oro')
    LUCES.append((x, y + .9, z, 9.5, 6.2, 2.9, 30.0))


def candelabro(m, x, z, y, h=2.0):
    P = V3(x, y, z); m.torno([(.38, 0), (.30, .12), (.08, .22), (.07, h * .5), (.14, h * .55), (.07, h * .6), (.07, h)], P, 8, 'oro')
    for i in range(5): a = i * math.tau / 5; d = V3(math.cos(a), 0, math.sin(a)) * .42; m.barra(P + V3(0, h * .82, 0), P + d + V3(0, h, 0), .05, .05, 'oro'); m.torno([(.05, 0), (.05, .32)], P + d + V3(0, h, 0), 5, 'liso', (.95, .9, .78)); llama_vela(m, P + d + V3(0, h + .32, 0), 1.2)


def antorcha(m, p, d, k=1.0):
    p, d = np.asarray(p, float), np.asarray(d, float); m.barra(p, p + d * .55 + V3(0, .5, 0), .12, .12, 'hierro', (.2, .17, .15)); q = p + d * .6 + V3(0, .5, 0); m.torno([(.12, 0), (.34, .45), (.36, .5)], q, 7, 'hierro', (.22, .18, .15), liso=False)
    m.torno([(.0, .3), (.30, .5), (.32, .85), (.15, 1.35), (0, 1.9)], q, 7, 'luz', (1.0, .62, .18)); m.torno([(.0, .4), (.24, .55), (.22, .95), (0, 1.55)], q + d * .16, 6, 'luz', (1.0, .97, .74)); LUCES.append((q[0] + d[0] * .5, q[1] + 1.1, q[2] + d[2] * .5, 5.6 * k, 3.0 * k, 1.15 * k, 26.0))


def pendon(m, x, z, y, h, w, col, d):
    """Pendón colgado de cara a z- (y su revés)"""
    n = 5
    for i in range(n):
        v0, v1 = i / n, (i + 1) / n; o0, o1 = .12 * math.sin(v0 * 5), .12 * math.sin(v1 * 5); q = [V3(x + w / 2, y - h * v1, z + o1), V3(x - w / 2, y - h * v1, z + o1), V3(x - w / 2, y - h * v0, z + o0), V3(x + w / 2, y - h * v0, z + o0)]; m.quad(*q, 'tela', col); m.quad(*q[::-1], 'tela', np.array(col) * .7)
        for s in (-1, 1): e = V3(0, 0, -.03); a = x + s * w * .42; m.quad(*(V3(a + b, yy, zz) + e for b, yy, zz in ((.09, y - h * v1, z + o1), (-.09, y - h * v1, z + o1), (-.09, y - h * v0, z + o0), (.09, y - h * v0, z + o0))), 'liso', (.85, .62, .2))
    m.tris([[V3(x + w / 2, y - h, z), V3(x, y - h - w * .6, z), V3(x - w / 2, y - h, z)]], 'tela', col); m.barra(V3(x - w / 2 - .2, y, z), V3(x + w / 2 + .2, y, z), .12, .12, 'oro'); c = V3(x, y - h * .42, z - .08); m.barra(c - V3(0, .8, 0), c + V3(0, .8, 0), .22, .04, 'liso', (.85, .62, .2)); m.barra(c - V3(.5, -.25, 0), c + V3(.5, .25, 0), .04, .22, 'liso', (.85, .62, .2))


def pared_nave(m, s, z0, z1, xw, h0, h1, huecos, mat='sillar', col=PI, gr=.0, col_f=None):
    """Pared lateral interior en x = s·xw entre z0 y z1; mira hacia el eje. huecos: polígonos en (z − 540, y)"""
    ux = V3(0, 0, 1) if s > 0 else V3(0, 0, -1); f = (lambda P: P) if s > 0 else (lambda P: Polygon([(-a, b) for a, b in P.exterior.coords]))       # normal = ux × y → −x si s>0
    a, b = (z0 - 540, z1 - 540) if s > 0 else (540 - z1, 540 - z0); pol = box(a, h0, b, h1).difference(unary_union([f(P) for P in huecos])) if huecos else box(a, h0, b, h1); m.panel(pol, V3(s * xw, Y, 540), ux, V3(0, 1, 0), mat, col, fondo=gr, col_f=col_f); return ux


def balaustrada(m, a, b, n_p=1.0, h=1.25):
    a, b = np.asarray(a, float), np.asarray(b, float); L = np.linalg.norm(b - a); k = max(2, int(L / .62)); m.barra(a + V3(0, .12, 0), b + V3(0, .12, 0), .42, .24, 'sillar', PI); m.barra(a + V3(0, h, 0), b + V3(0, h, 0), .42, .22, 'sillar', PI)
    for i in range(k): m.torno([(.10, .22), (.15, .5), (.07, h - .1)], a + (b - a) * (i + .5) / k, 5, 'sillar', (1, .97, .9))


def retablo(m, z, y):
    """Retablo mayor dorado: banco, tres cuerpos de hornacinas con imágenes, columnas, frontón y gran resplandor"""
    from casas import estatua
    W, prof = 17.0, 1.4; P = lambda x, yy, d=0: V3(x, y + yy, z - d); cuerpos = [(0, 2.2), (2.2, 6.4), (8.6, 6.0), (14.6, 5.0)]; anch = [W, W, W * .92, W * .74]
    for k, ((y0, h), w) in enumerate(zip(cuerpos, anch)):
        n = 5 if k < 3 else 3; m.quad(P(w / 2, y0), P(-w / 2, y0), P(-w / 2, y0 + h), P(w / 2, y0 + h), 'oro', (.72, .55, .42)); m.caja(-w / 2 - .4, w / 2 + .4, y + y0 + h - .5, y + y0 + h, z - prof - .3, z, 'oro'); m.caja(-w / 2 - .2, w / 2 + .2, y + y0 + h - .85, y + y0 + h - .5, z - prof, z, 'oro', RO)
        if k == 0: [m.caja(-w / 2 + i * w / 5 + .2, -w / 2 + (i + 1) * w / 5 - .2, y + .4, y + 1.5, z - prof - .12, z - prof, 'oro', (.95, .8, .7)) for i in range(5)]; m.caja(-w / 2, w / 2, y, y + 1.7, z - prof, z, 'oro', RO); continue
        for i in range(n + 1): x = -w / 2 + i * w / n; m.torno([(.40, 0), (.40, .4), (.27, .5), (.30, h * .35), (.25, h - 1.7), (.42, h - 1.0), (.42, h - .85)], P(x, y0, prof * .55), 12, 'oro', lobulos=6, hond=.10)
        for i in range(n):
            x = -w / 2 + (i + .5) * w / n; ww = w / n - 1.1; q = Polygon(mueve(medio_punto(ww, h * .52, 9, .55), 0)); m.panel(box(-w / n / 2, 0, w / n / 2, h - .85).difference(q), P(x, y0, .75), V3(-1, 0, 0), V3(0, 1, 0), 'oro', (1, .95, .88), fondo=.75); m.panel(q, P(x, y0, .02), V3(-1, 0, 0), V3(0, 1, 0), 'liso', (.10, .16, .42) if (i + k) % 2 else (.46, .05, .06))
            e = 1.62 if k == 1 else 1.45; estatua(m, P(x, y0 + .55, .62), e * (1.22 if i == n // 2 else 1), [(1, .86, .55), (.95, .90, .82), (.55, .16, .15), (.18, .30, .58), (.9, .8, .6)][(i + k * 2) % 5], 'liso', math.pi, espada=i % 2 == 0, alas=i in (0, n - 1), cap=i == n // 2); a = [P(x + math.cos(t) * .42 * e, y0 + .55 + 1.72 * e + math.sin(t) * .42 * e, .52) for t in np.linspace(0, math.tau, 13)]; [m.barra(u, v, .07, .07, 'oro') for u, v in zip(a[:-1], a[1:])]
    yt = 19.6; w = anch[3]; m.panel(Polygon([(-w / 2 - .4, 0), (w / 2 + .4, 0), (0, 4.2)]), P(0, yt, prof * .7), V3(-1, 0, 0), V3(0, 1, 0), 'oro', fondo=.8, exterior=True); [estatua(m, P(s * (w / 2 + 1.1), yt - 4.6, .6), 1.7, (1, .9, .65), 'liso', math.pi, alas=True) for s in (-1, 1)]
    c = P(0, yt + 5.6, .5)          # resplandor
    for i in range(48): a = i * math.tau / 48; r1 = 5.4 if i % 4 == 0 else (4.2 if i % 2 == 0 else 3.4); d = V3(math.cos(a), math.sin(a), 0); t = V3(-d[1], d[0], 0) * .13; m.quad(c + d * 1.2 + t, c + d * 1.2 - t, c + d * r1 - t * .3, c + d * r1 + t * .3, 'oro')
    m.panel(Point(0, 0).buffer(1.35, 8), c - V3(0, 0, .1), V3(-1, 0, 0), V3(0, 1, 0), 'luz', (1.0, .90, .58)); m.barra(c + V3(0, -.95, -.2), c + V3(0, .95, -.2), .26, .1, 'oro'); m.barra(c + V3(-.6, .25, -.2), c + V3(.6, .25, -.2), .26, .26, 'oro'); LUCES.append((0, c[1], z - 3.5, 13, 10.5, 6, 40.0)); LUCES.append((-6, y + 5, z - 6, 6, 4.4, 2.2, 24.0)); LUCES.append((6, y + 5, z - 6, 6, 4.4, 2.2, 24.0))


def calavera(m, p, e, d):
    s = Malla(); h = (.86, .78, .62); s.torno([(.075, -.15), (.11, -.05), (.18, .03), (.185, .14), (.11, .26), (0, .29)], (0, 0, 0), 7, 'liso', h, az=1.15)
    for k in (-1, 1): s.torno([(0, -.045), (.05, 0), (0, .045)], (k * .07, .06, .165), 4, 'liso', (.05, .04, .03), az=.5)
    m.une(s, giro_y(math.atan2(d[0], d[2])) * e, p)


def interior_mallas():
    from casas import estatua
    m = Malla(); hz = Malla(); LUCES.clear(); N, C, V = pl.NAVE, pl.COL, pl.VANO; zi = ZC + 4.6; z_l = 516.0; ze = 604.0; zc0, zc1 = 548.0, 574.0; SV = 22.0; CV = 30.0; AC = 9.0
    # ---- suelo de mármol y alfombra; la rampa con peldaños marcados
    for i in range(16):
        for j in range(18): x0, x1 = -N + i * 3, -N + (i + 1) * 3; z0, z1 = ZC - .5 + j * 3.03, ZC - .5 + (j + 1) * 3.03; m.quad(*[V3(x, suelo(z) + .07, z) for x, z in ((x0, z0), (x0, z1), (x1, z1), (x1, z0))], 'marmol', (1, 1, 1), uv=[(x / 8, z / 8) for x, z in ((x0, z0), (x0, z1), (x1, z1), (x1, z0))])
    zr = np.arange(515.0, pl.ZT1 + 4, 3.0)
    for z0, z1 in zip(zr[:-1], zr[1:]):
        for x0, x1 in ((-11.2, -7), (-7, -3.4), (3.4, 7), (7, 11.2), (-3.4, 0), (0, 3.4)):
            q = [V3(x, suelo(z) + .08, z) for x, z in ((x0, z0), (x0, z1), (x1, z1), (x1, z0))]; dn = z0 > 590; m.quad(*q, 'marmol' if not dn else 'sillar', (1, 1, 1) if not dn else (.74, .66, .56), uv=[(v[0] / 8, v[2] / 8) for v in q] if not dn else None)
    zf = np.arange(ZC + 1, 690, 2.5)
    for z0, z1 in zip(zf[:-1], zf[1:]):
        dy = .11; q = lambda a, b, h=dy: [V3(x, suelo(z) + h, z) for x, z in ((a, z0), (a, z1), (b, z1), (b, z0))]; m.quad(*q(-3.1, 0), 'tela', RO); m.quad(*q(0, 3.1), 'tela', RO)
        for s in (-1, 1): a, b = sorted((s * 2.75, s * 2.5)); m.quad(*q(a, b, .125), 'liso', (.85, .62, .2)); a, b = sorted((s * 3.1, s * 3.25)); m.quad(*q(a, b, .115), 'liso', (.85, .62, .2))
    # ---- muro de los pies: portadas por dentro, rosetón y órgano
    hu = [Polygon(ojiva(15.2, 5.4, 13, 1.0, -2))] + [Polygon(mueve(ojiva(8.4, 5.2, 11, 1.0, -2), s * 17.4)) for s in (-1, 1)]; m.panel(box(-N, -2, N, CV + 2).difference(unary_union(hu)).difference(Point(0, 27.4).buffer(6.6, 12)).difference(box(-N, 18, -C, 40)).difference(box(C, 18, N, 40)), V3(0, Y, zi), V3(1, 0, 0), V3(0, 1, 0), 'sillar', PI, fondo=4.6, col_f=PI2); rosa(m, V3(0, Y + 27.4, zi), V3(1, 0, 0), 6.6, 'vidriera', (1, 1, 1), .6); LUCES.append((0, Y + 26, zi + 6, 9, 7, 9, 46.0)); LUCES.append((0, Y + 5, zi - 1, 10, 9.4, 8, 34.0)); [LUCES.append((s * 17.4, Y + 4, zi - 1, 5, 4.7, 4, 20.0)) for s in (-1, 1)]
    # ---- naves laterales y arquerías (468-516)
    zv = [476 + V * (k + .5) for k in range(-1, 3)]; zp = [464.0] + pl.Z_COLS
    for s in (-1, 1):
        w = [Polygon(mueve(ojiva(4.4, 9.4, 9, 1.0, 4.0), z - 540)) for z in zv[1:]]; ux = pared_nave(m, s, zi - .1, z_l, N, -1, 18.0, w, gr=.6)
        for k, z in enumerate(zv[1:]): ventana_g(m, V3(s * N, Y, z), ux, 4.4, 9.4, 4.0, 'vidriera', uv_vent(k * 5 + (s > 0) * 3), .45); LUCES.append((s * (N - 1.6), Y + 8.5, z, 4.2, 4.0, 7.0, 26.0) if k % 2 == 0 else (s * (N - 1.6), Y + 8.5, z, 7.5, 3.4, 3.2, 26.0))
        # zócalo de mármol y friso dorado bajo las ventanas
        a = V3(s * (N - .12), 0, 0); m.barra(V3(s * (N - .1), Y + 2.9, zi), V3(s * (N - .1), Y + 2.9, z_l), .22, .7, 'oro'); m.barra(V3(s * (N - .06), Y + 1.3, zi), V3(s * (N - .06), Y + 1.3, z_l), .12, 2.4, 'marmol', (.8, .74, .7))
        # cierre de la nave lateral: capilla con retablo pequeño tras un arco
        pa = Polygon(mueve(ojiva(8.6, 6.5, 9, 1.0, .4), s * 18.4)); m.panel(box(min(s * (C - .8), s * N), -1, max(s * (C - .8), s * N), 18.0).difference(pa), V3(0, Y, z_l), V3(-1, 0, 0), V3(0, 1, 0), 'sillar', PI, fondo=2.2) if False else m.panel(Polygon([(-x, y) for x, y in box(min(s * (C - .8), s * N), -1, max(s * (C - .8), s * N), 18.0).exterior.coords]).difference(Polygon([(-x, y) for x, y in pa.exterior.coords])), V3(0, Y, z_l), V3(-1, 0, 0), V3(0, 1, 0), 'sillar', PI, fondo=2.2); m.panel(Polygon([(-x, y) for x, y in pa.exterior.coords]), V3(0, Y, z_l + 2.2), V3(-1, 0, 0), V3(0, 1, 0), 'oro', (.85, .5, .42)); xx = s * 18.4
        m.caja(xx - 3.2, xx + 3.2, Y + .4, Y + 1.7, z_l + .5, z_l + 2.2, 'marmol', (.95, .9, .85)); estatua(m, V3(xx, Y + 1.9, z_l + 1.6), 2.4, (1, .88, .6), 'liso', math.pi, alas=True); [m.torno([(.25, 1.7), (.18, 2), (.2, 6.2), (.34, 6.8)], V3(xx + q, Y, z_l + 1.2), 9, 'oro') for q in (-2.6, 2.6)]; [candelabro(m, xx + q, z_l + .9, Y + 1.7, .9) for q in (-1.6, 1.6)]; LUCES.append((xx, Y + 4.5, z_l - 1.0, 5, 3.4, 1.6, 17.0))
        # reja dorada en diagonal: encauza de la nave lateral a la rampa
        for A, B in ((V3(s * (N - .4), Y, pl.ZRJ0 + .6), V3(s * 13.4, Y, pl.ZRJ1 + .8)), (V3(s * 11.3, Y, 501.6), V3(s * 11.3, Y, 510.4))):
            n = max(3, int(np.linalg.norm(B - A) / 1.5)); m.barra(A + V3(0, .25, 0), B + V3(0, .25, 0), .5, .5, 'marmol', (.95, .9, .85)); m.barra(A + V3(0, 1.0, 0), B + V3(0, 1.0, 0), .12, .16, 'oro'); m.barra(A + V3(0, 2.9, 0), B + V3(0, 2.9, 0), .16, .24, 'oro')
            for i in range(n * 3 + 1): q = A + (B - A) * i / (n * 3); m.barra(q + V3(0, .5, 0), q + V3(0, 3.35 if i % 3 else 3.7, 0), .05 if i % 3 else .1, .05 if i % 3 else .1, 'liso', (.92, .70, .28)); (i % 3 == 0) and m.torno([(0, 0), (.13, .18), (0, .5)], q + V3(0, 3.65, 0), 5, 'liso', (1, .82, .4))
        A, B = V3(s * (N - .4), Y, pl.ZRJ0 + .6), V3(s * 13.4, Y, pl.ZRJ1 + .8)
        for t in (.33, .66): q = A + (B - A) * t; candelabro(m, q[0] + s * .5, q[2] + 1.0, Y, 2.6)
        for k in range(4): z0 = zp[k] if k else zi - 8.0 + 0; boveda(m, *sorted((s * C, s * N)), 464 + V * k, 464 + V * (k + 1), Y + AC, Y + 17.3, 8, ner='sillar', g=.26)
        boveda(m, *sorted((s * C, s * N)), 512.0, 516.1, Y + AC, Y + 17.3, 4, ner='sillar', g=.26)
        # arcos formeros + muro alto + friso + claristorio, desde los pies hasta el crucero
        hu = []
        for k in range(4): zz = 470 + V * k; hu.append(Polygon(mueve(ojiva(V - 2.7, AC - .2, 9, .8, -3), zz - 540)))
        cl = [Polygon(mueve(ojiva(5.2, 24.4, 9, 1.0, 20.2), 470 + V * k - 540)) for k in range(6)]; pared_nave(m, s, zi - .1, z_l - .0, C - .55, -1, CV + 1.5, hu + cl[:4], gr=1.2, col_f=PI2); pared_nave(m, s, z_l, zc0, C - .55, 0, CV + 1.5, [q for q in cl[4:] if True] + [Polygon(mueve(ojiva(7.6, 7.4, 9, 1.0, 1.6), z - 540)) for z in (530.0, 542.0)], gr=1.0, col_f=PI2)
        for k in range(6): z = 470 + V * k; ventana_g(m, V3(s * (C - .55), Y, z), ux, 5.2, 24.4, 20.2, 'vidriera', uv_vent(k * 3 + (s > 0) * 5), 1.0, luzcol=(1, 1, 1)); LUCES.append((s * (C - 2.6), Y + 25, z, *((3.6, 4.6, 8.5) if (k + (s > 0)) % 2 else (8.4, 4.4, 3.4)), 34.0))
        m.barra(V3(s * (C - .5), Y + 18.6, zi), V3(s * (C - .5), Y + 18.6, zc0), .3, 1.3, 'oro'); m.barra(V3(s * (C - .62), Y + 19.5, zi), V3(s * (C - .62), Y + 19.5, zc0), .4, .28, 'sillar', PI); m.barra(V3(s * (C - .62), Y + 17.75, zi), V3(s * (C - .62), Y + 17.75, zc0), .4, .28, 'sillar', PI)
        # pared exterior de los pilares hacia la nave lateral (cara de atrás del muro alto)
        pared_nave(m, -s, zi - .1, z_l, -(C + .65), AC + 5, 18.0, None)
        for z in pl.Z_COLS: pilar(m, s * C, z, Y, AC, SV, dentro=-s)
        for z in (524.0, 536.0): pilar(m, s * C, z, Y, AC, SV, 1.2, dentro=-s)
        for z, c in ((476, RO), (488, (.10, .17, .42)), (500, RO), (512, (.10, .17, .42))): pendon(m, s * (C - 3.1), z, Y + 17.0, 5.4, 1.9, c, 1)
        for z in (530.0, 542.0):       # hornacinas sobre la rampa con ángeles dorados
            m.panel(Polygon(mueve(ojiva(7.6, 7.4, 9, 1.0, 1.6), 0)), V3(s * (C + .45), Y, z), ux, V3(0, 1, 0), 'boveda', (.9, .9, 1)); estatua(m, V3(s * (C - .3), Y + 1.6, z), 3.1, (1, .88, .6), 'liso', -s * math.pi / 2, alas=True, espada=True); LUCES.append((s * (C - 3.5), Y + 6, z, 4, 2.9, 1.5, 15.0)); [candelabro(m, s * (C - .4), z + q, Y + .1, 1.7) for q in (-4.6, 4.6)]
        # costado de la rampa: paño que baja con ella, arquería ciega y balaustrada arriba
        zz = np.arange(519.0, pl.ZALT + .1, 3.0)
        for z0, z1 in zip(zz[:-1], zz[1:]):
            q = [V3(s * 10.95, suelo(z0) - .3, z0), V3(s * 10.95, suelo(z1) - .3, z1), V3(s * 10.95, Y, z1), V3(s * 10.95, Y, z0)]; m.quad(*(q if s > 0 else q[::-1]), 'sillar', PI); a, b = sorted((s * 10.75, s * (C + 1.5))); m.quad(V3(a, Y + .02, z0), V3(a, Y + .02, z1), V3(b, Y + .02, z1), V3(b, Y + .02, z0), 'marmol', (.95, .9, .86), uv=[(v[0] / 8, v[1] / 8) for v in ((a, z0), (a, z1), (b, z1), (b, z0))])
        m.barra(V3(s * 10.85, Y - .55, 519), V3(s * 10.85, Y - .55, pl.ZALT), .3, .6, 'oro'); balaustrada(m, V3(s * 11.0, Y, 517.5), V3(s * 11.0, Y, pl.ZALT)); [(m.torno([(.5, 0), (.5, 1.5), (.62, 1.6), (.62, 1.8)], V3(s * 11.0, Y, z), 8, 'marmol', (.9, .85, .8), liso=False, tapa=True), estatua(m, V3(s * 11.0, Y + 1.8, z), 1.35, (1, .88, .6), 'liso', -s * math.pi / 2, alas=True)) for z in (518.0, 548.0, 574.0, 587.0)]
        for z in np.arange(545, 588, 12.0): antorcha(m, V3(s * 10.9, (suelo(z) + Y) / 2 + .6, z), V3(-s, 0, 0), .9)
        # ---- brazos del crucero con su rosetón
        xt = 33.0; hr = Point(0, 24.0).buffer(4.6, 12); zm = (zc0 + zc1) / 2; g = Polygon([(-13, -1), (13, -1), (13, CV), (0, CV + 6), (-13, CV)]).difference(hr); m.panel(g, V3(s * xt, Y, zm), ux, V3(0, 1, 0), 'sillar', PI, fondo=.8); rosa(m, V3(s * xt, Y + 24, zm), ux, 4.6, 'vidriera', (1, 1, 1), .5); LUCES.append((s * (xt - 4), Y + 23, zm, *((5, 5, 11) if s > 0 else (11, 5.5, 4)), 46.0))
        for z, d in ((zc0, 1), (zc1, -1)): q = [V3(s * xt, Y - 1, z), V3(s * (C - .55), Y - 1, z), V3(s * (C - .55), Y + CV, z), V3(s * xt, Y + CV, z)]; m.quad(*(q if s * d < 0 else q[::-1]), 'sillar', PI); m.barra(V3(s * xt, Y + 18.6, z + d * .1), V3(s * (C - .5), Y + 18.6, z + d * .1), .3, 1.3, 'oro')
        m.quad(*([V3(s * 11, Y + .02, zc0), V3(s * 11, Y + .02, zc1), V3(s * xt, Y + .02, zc1), V3(s * xt, Y + .02, zc0)] if s > 0 else [V3(s * xt, Y + .02, zc0), V3(s * xt, Y + .02, zc1), V3(s * 11, Y + .02, zc1), V3(s * 11, Y + .02, zc0)]), 'marmol', (.95, .92, .9), uv=[(1.4, 0), (1.4, 3.25), (4.1, 3.25), (4.1, 0)]); boveda(m, *sorted((s * C, s * xt)), zc0, zc1, Y + SV, Y + CV, 10, g=.4)
        estatua(m, V3(s * 24, Y, zm), 4.6, (1, .9, .7), 'sillar', -s * math.pi / 2, espada=True, cap=True); m.torno([(1.9, 0), (1.9, .4), (1.6, .5), (1.6, 1.2)], V3(s * 24, Y - .9, zm), 8, 'marmol', liso=False)
        for z in (zc0, zc1): pilar(m, s * C, z, Y, AC + 4, SV + 1.5, 1.9, dentro=-s)
        # ---- presbiterio y ábside
        cl2 = [Polygon(mueve(ojiva(5.2, 24.4, 9, 1.0, 20.2), z - 540)) for z in (581.0, 595.0)]; pared_nave(m, s, zc1, ze, C - .55, 0, CV + 1.5, cl2 + [Polygon(mueve(ojiva(6.4, 8, 9, 1.0, 1.6), 581.0 - 540))], gr=1.0, col_f=PI2); m.panel(Polygon(ojiva(6.4, 8, 9, 1.0, 1.6)), V3(s * (C + .45), Y, 581.0), ux, V3(0, 1, 0), 'boveda'); estatua(m, V3(s * (C - .3), Y + 1.6, 581), 3.1, (1, .88, .6), 'liso', -s * math.pi / 2, alas=True); m.barra(V3(s * (C - .5), Y + 18.6, zc1), V3(s * (C - .5), Y + 18.6, ze), .3, 1.3, 'oro')
        for k, z in enumerate((581.0, 595.0)): ventana_g(m, V3(s * (C - .55), Y, z), ux, 5.2, 24.4, 20.2, 'vidriera', uv_vent(k * 3 + 1 + (s > 0) * 4), 1.0); LUCES.append((s * (C - 2.6), Y + 25, z, *((3.6, 4.6, 8.5) if k else (8.4, 4.4, 3.4)), 30.0))
        pilar(m, s * C, ze - 1, Y, AC, SV, 1.2, dentro=-s)
    for k in range(7): z0 = 464 + V * k; boveda(m, -C, C, z0, z0 + V, Y + SV, Y + CV, 12)
    for z0, z1 in ((zc1, 589.0), (589.0, ze)): boveda(m, -C, C, z0, z1, Y + SV, Y + CV, 12)
    # tímpanos sobre los cuatro arcos del crucero
    for h, o, ux in ((C, V3(0, Y, zc0), V3(1, 0, 0)), (C, V3(0, Y, zc1), V3(-1, 0, 0)), (13.0, V3(-C, Y, (zc0 + zc1) / 2), V3(0, 0, -1)), (13.0, V3(C, Y, (zc0 + zc1) / 2), V3(0, 0, 1))):
        t = np.linspace(-1, 1, 25); m.panel(Polygon([(h, CV + 1.6), (-h, CV + 1.6)] + [(h * a, SV + (CV - SV) * float(arco_v(a)) - .3) for a in t]), o, ux, V3(0, 1, 0), 'sillar', PI)
    # cimborrio: pechinas, tambor con ventanas y cúpula estrellada
    c = V3(0, Y, (zc0 + zc1) / 2); r = 10.6; esq = [c + V3(a * C, CV + 1, b * 13) for a, b in ((1, 1), (-1, 1), (-1, -1), (1, -1))]; K = 32; ar = []
    borde = lambda a: (lambda ca, sa: V3(*(np.array([ca, 0, sa]) * min(C / max(abs(ca), 1e-6), 13 / max(abs(sa), 1e-6)))))(math.cos(a), math.sin(a))
    for i in range(K): a0, a1 = i * math.tau / K, (i + 1) * math.tau / K; p0, p1 = c + borde(a0) + V3(0, CV + .4, 0), c + borde(a1) + V3(0, CV + .4, 0); q0, q1 = c + V3(math.cos(a0) * r, CV + 5, math.sin(a0) * r), c + V3(math.cos(a1) * r, CV + 5, math.sin(a1) * r); m.quad(p0, p1, q1, q0, 'oro', (.95, .8, .62))
    for i in range(8):
        a0, a1 = i * math.pi / 4 - math.pi / 8, (i + 1) * math.pi / 4 - math.pi / 8; a, b = c + V3(math.cos(a0) * r / math.cos(math.pi / 8), CV + 5, math.sin(a0) * r / math.cos(math.pi / 8)), c + V3(math.cos(a1) * r / math.cos(math.pi / 8), CV + 5, math.sin(a1) * r / math.cos(math.pi / 8)); L = np.linalg.norm(b - a); ux = (b - a) / L; m.panel(box(-L / 2, -.5, L / 2, 13).difference(Polygon(ojiva(3.6, 8.6, 7, 1.0, 2.4))), (a + b) / 2, ux, V3(0, 1, 0), 'sillar', PI, fondo=.6); ventana_g(m, (a + b) / 2, ux, 3.6, 8.6, 2.4, 'vidriera', uv_vent(i), .5, luzcol=(1, 1, 1))
    m.barra(c, c + V3(0, .01, 0), .01, .01, 'oro'); q = [c + V3(math.cos(a) * r, CV + 5.2, math.sin(a) * r) for a in np.linspace(0, math.tau, 33)]; [m.barra(a, b, .5, .7, 'oro') for a, b in zip(q[:-1], q[1:])]; q = [c + V3(math.cos(a) * r, CV + 17.8, math.sin(a) * r) for a in np.linspace(0, math.tau, 33)]; [m.barra(a, b, .5, .8, 'oro') for a, b in zip(q[:-1], q[1:])]
    t = np.linspace(0, math.pi / 2 - .12, 9); X = np.array([[c + V3(math.cos(a) * r * 1.02 * math.cos(u), CV + 18 + r * math.sin(u), math.sin(a) * r * 1.02 * math.cos(u)) for a in np.linspace(0, math.tau, 33)] for u in t]); m.rejilla(X, None, np.stack([X[..., 0] / 5, X[..., 2] / 5], 2), (1, 1, 1), 'boveda', dentro=True)
    for i in range(16): a = i * math.tau / 16; q = [c + V3(math.cos(a) * r * math.cos(u), CV + 18 + r * .985 * math.sin(u), math.sin(a) * r * math.cos(u)) for u in t]; [m.barra(u, v, .24, .3, 'oro') for u, v in zip(q[:-1], q[1:])]
    m.panel(Point(0, 0).buffer(1.5, 6), c + V3(0, CV + 18 + r * .975, 0), V3(1, 0, 0), V3(0, 0, 1), 'luz', (1, .97, .86)); LUCES.append((0, c[1] + CV + 11, c[2], 24, 23, 20, 80.0)); lampara(m, 0, c[2], Y + 12.5, 3.4, 18, CV + 17)
    # ábside
    k = 7; an = [math.pi * i / k for i in range(k + 1)]; R0 = C - .55
    for i in range(k):
        a, b = V3(math.cos(an[i]) * R0, Y, ze + math.sin(an[i]) * R0), V3(math.cos(an[i + 1]) * R0, Y, ze + math.sin(an[i + 1]) * R0); L = np.linalg.norm(b - a); ux = (b - a) / L; ux = V3(*ux); m.panel(box(-L / 2, 0, L / 2, CV + 1).difference(unary_union([Polygon(ojiva(3.3, 24.4, 7, 1.0, 13.0)), Polygon(ojiva(3.3, 7.4, 7, 1.0, 3.0))])), (a + b) / 2, ux, V3(0, 1, 0), 'sillar', PI, fondo=.7)
        for ar, y0 in ((24.4, 13.0), (7.4, 3.0)): ventana_g(m, (a + b) / 2, ux, 3.3, ar, y0, 'vidriera', uv_vent(i * 2 + 1), .55)
        cc = (a + b) / 2; LUCES.append((cc[0] * .75, Y + 21, ze + (cc[2] - ze) * .75, *((4, 5, 10) if i % 2 else (10, 6, 4)), 30.0)); m.torno([(.3, 0), (.3, SV)], a, 7, 'sillar', PI)
    tt = np.linspace(0, 1, 9); X = np.array([[V3(math.cos(a) * R0 * (1 - u), Y + SV + (CV + .5 - SV) * arco_v(1 - u), ze + math.sin(a) * R0 * (1 - u)) for a in np.linspace(0, math.pi, 22)] for u in tt]); m.rejilla(X, None, np.stack([X[..., 0] / 5, X[..., 2] / 5], 2), (1, 1, 1), 'boveda', dentro=True)
    for a in an: q = [V3(math.cos(a) * R0 * (1 - u), Y + SV - .15 + (CV + .5 - SV) * arco_v(1 - u), ze + math.sin(a) * R0 * (1 - u)) for u in tt]; [m.barra(u, v, .3, .34, 'oro') for u, v in zip(q[:-1], q[1:])]
    # ---- plataforma del altar sobre la boca de la rampa
    za = pl.ZALT; ya = Y + 1.2; fl = suelo(za); w = 10.95; bo = Polygon([(-w, fl - Y - .5), (w, fl - Y - .5)] + [(x, y + fl - Y) for x, y in perfil(za, 13)[2:]]); m.panel(box(-w, fl - Y - .5, w, 1.2).difference(bo), V3(0, Y, za), V3(-1, 0, 0), V3(0, 1, 0), 'oro', (1, .9, .78)); q = [V3(-x, fl + y, za - .25) for x, y in perfil(za, 17, 2 * w - .5)[2:]]; [m.barra(a, b, .55, .6, 'sillar', PI) for a, b in zip(q[:-1], q[1:])]
    cl = fl + max(y for _, y in perfil(za, 13)); m.caja(-.62, .62, cl - .55, cl + 1.25, za - .82, za - .02, 'sillar', (1, .95, .86))          # clave del arco, por debajo de la cornisa
    m.barra(V3(-C + .2, ya - .28, za - .2), V3(C - .2, ya - .28, za - .2), .62, .56, 'sillar', (1.12, 1.05, .95)); m.barra(V3(-C + .2, ya - .74, za - .1), V3(C - .2, ya - .74, za - .1), .36, .34, 'oro')
    m.quad(V3(-C, ya, za), V3(-C, ya, ze + 1), V3(C, ya, ze + 1), V3(C, ya, za), 'marmol', uv=[(0, 0), (0, 2), (3, 2), (3, 0)]); m.tris([[V3(math.cos(a) * C, ya, ze + 1 + math.sin(a) * C), V3(0, ya, ze + 1), V3(math.cos(b) * C, ya, ze + 1 + math.sin(b) * C)][::1] for a, b in zip(np.linspace(0, math.pi, 13)[:-1], np.linspace(0, math.pi, 13)[1:])], 'marmol'); balaustrada(m, V3(-C + .6, ya, za + .3), V3(C - .6, ya, za + .3)); m.caja(-3.4, 3.4, ya, ya + 1.5, 600.2, 602.4, 'marmol', (1, .97, .94)); m.caja(-3.7, 3.7, ya + 1.5, ya + 1.75, 599.9, 602.7, 'oro'); [candelabro(m, x, 601.3, ya + 1.75, 1.1) for x in (-2.8, -1.8, 1.8, 2.8)]; retablo(m, 609.0, ya)
    for s in (-1, 1): candelabro(m, s * 6, za + 2, ya, 3.4); LUCES.append((s * 6, ya + 4.4, za + 1.4, 6, 4.2, 2, 22.0)); estatua(m, V3(s * 9.4, ya, za + 1.4), 2.3, (1, .88, .6), 'liso', math.pi, alas=True, espada=True)
    # ---- lámparas y haces de luz
    for z in (482.0, 494.0, 506.0, 530.0, 542.0): lampara(m, 0, z, Y + 15.5)
    for k in range(6):
        z = 470 + V * k; s = -1; a = V3(s * (C - 1.4), Y + 28, z - 1.9), V3(s * (C - 1.4), Y + 28, z + 1.9); yb = suelo(z + 3); x1 = 7.5; q = [V3(x1, yb + .3, z + 1.2), V3(x1, yb + .3, z + 6.6)]; hz.quad(a[0], a[1], q[1], q[0], 'haz', apaga([(.40, .46, .80), (.95, .72, .42)][k % 2]), uv=[(0, 0), (1, 0), (1, 1), (0, 1)]); hz.quad(a[0] - V3(0, 6, 0), a[1] - V3(0, 6, 0), q[1] - V3(6, 0, 0), q[0] - V3(6, 0, 0), 'haz', apaga([(.36, .42, .74), (.9, .62, .4)][k % 2]), uv=[(0, 0), (1, 0), (1, 1), (0, 1)])
    for i in range(6): a = i * math.pi / 3; d = V3(math.cos(a), 0, math.sin(a)); hz.quad(c + d * 2.2 + V3(0, CV + 17, 0), c - d * 2.2 + V3(0, CV + 17, 0), c - d * 7.5 + V3(0, -9, 0), c + d * 7.5 + V3(0, -9, 0), 'haz', apaga((.62, .60, .52)), uv=[(0, 0), (1, 0), (1, 1), (0, 1)])
    # ---- túnel bajo el altar
    tunel(m); return m, hz


def perfil(z, n, ancho=21.9):
    """Sección del túnel: en la boca es más baja, para caber debajo del altar, y coge altura según baja la rampa"""
    g = float(np.clip((z - pl.ZALT) / 22.0, 0, 1)); a = np.array(ojiva(ancho, 3.6, n, .2)); b = np.array(ojiva(ancho, 6.2, n, .62)); return [tuple(q) for q in a * (1 - g) + b * g]


def apaga(c):
    """Los haces de luz se deshacen antes de tocar el suelo: si no, su borde se marca en la alfombra"""
    c = np.array(c) * 1.25; return np.array([c, c, c * 0, c * 0])


def tunel(m):
    """Del altar a la caverna: bóveda apuntada de sillería con nervios, nichos con calaveras y antorchas; hacia el final se vuelve roca"""
    za, zb = pl.ZALT, pl.ZT1 + 2; zs = np.arange(za, zb + .1, 3.0); w = 10.95; rng = np.random.default_rng(3); sec = lambda z: [(w, -.4)] + perfil(z, 9)[2:] + [(-w, -.4)]; rough = lambda z: np.clip((z - 668) / 34, 0, 1)
    secs = {}
    def pt(k, z):
        if z not in secs: secs[z] = sec(z)
        ang = secs[z]; x, y = ang[k]; g = rough(z)
        if g > 0 and 0 < k < len(ang) - 1: h = math.sin(k * 12.9 + z * .7) * .9 + math.sin(k * 5.3 - z * .37) * .8; r = 1 + g * (.05 + .05 * h); x, y = x * r, y * r + g * .4
        elif g > 0: x *= 1 + .06 * g
        return V3(x, suelo(z) + y, z)
    for z0, z1 in zip(zs[:-1], zs[1:]):
        g = rough((z0 + z1) / 2); mat = 'sillar' if g < .3 else 'roca'; col = np.array((.80, .70, .58)) if g < .3 else np.array((.62, .48, .40))
        for k in range(len(sec(za)) - 1):
            a, b, c, d = pt(k, z0), pt(k, z1), pt(k + 1, z1), pt(k + 1, z0); y = [(q[1] - suelo(q[2])) for q in (a, b, c, d)]; m.quad(a, b, c, d, mat, col)
    for z in (681.0, 690.0, 699.0):             # donde la sillería ya es roca siguen las antorchas
        for s in (-1, 1): antorcha(m, V3(s * (w - .1), suelo(z) + 4.4, z), V3(-s, 0, 0), 1.35)
    for z in np.arange(za + 8, 676, 8.0):
        q = [V3(x * .985, suelo(z) + y - .1, z) for x, y in sec(z)]; [m.barra(a, b, .7, .55, 'sillar', PI) for a, b in zip(q[:-1], q[1:])]
        for s in (-1, 1):
            antorcha(m, V3(s * (w - .25), suelo(z) + 4.2, z), V3(-s, 0, 0), 1.0)
            for f in range(2):             # nichos con calaveras entre nervio y nervio
                zn = z + 4; y0 = suelo(zn) + 1.0 + f * 2.0; ux = V3(0, 0, 1) if s > 0 else V3(0, 0, -1); o = V3(s * (w - .04), y0, zn); m.panel(Polygon(medio_punto(4.6, .55, 7)) if False else box(-2.3, 0, 2.3, 1.25), o, ux, V3(0, 1, 0), 'liso', (.035, .028, .024)); m.barra(o - ux * 2.5 + V3(-s * .12, -.08, 0), o + ux * 2.5 + V3(-s * .12, -.08, 0), .34, .2, 'sillar', PI); m.barra(o - ux * 2.5 + V3(-s * .06, 1.34, 0), o + ux * 2.5 + V3(-s * .06, 1.34, 0), .2, .2, 'sillar', PI)
                if zn < 668: [calavera(m, o + ux * (-1.95 + i * .56 + rng.uniform(-.06, .06)) + V3(-s * .16, .18, 0), 1.35, V3(-s, 0, rng.uniform(-.4, .4))) for i in range(8) if rng.random() < .86]


ALB = dict(sillar=.62, marmol=.45, oro=.50, boveda=.16, liso=.8, tela=.8, hierro=.8, madera=.25, roca=.33, muralla=.5, casas=.4, lava=.5, estratos=.4)
def hornea(m, hz, luces, grupo, celda, lado, rap, ambiente, k_luz=1.0, ocl_extra=None, tono=1.0, lavas=None, desat=.18):
    import hornear as H
    p, n, u, c, mt, mats = m.junta(); lad = np.full(len(p), lado); emi_m = [mats.index(x) for x in ('luz', 'vidriera', 'lava') if x in mats]
    for x, v in (('liso', 30.), ('hierro', 30.), ('tela', 4.0), ('lava', 30.), ('luz', 30.), ('vidriera', 30.)):
        if x in mats: lad[mt == mats.index(x)] = v
    n0 = len(p); p, n, u, c, mt = subdivide(p, n, u, c, mt, lad); alb = H.lineal(c.mean(1)) * np.array([ALB.get(mats[i], .5) for i in range(len(mats))])[mt][:, None]; em = np.zeros((len(p), 3)); e = np.isin(mt, emi_m)
    if 'vidriera' in mats: em[mt == mats.index('vidriera')] = (.55, .42, .72)
    if 'luz' in mats: q = mt == mats.index('luz'); em[q] = H.lineal(c[q].mean(1)) * 3.0
    if 'lava' in mats: em[mt == mats.index('lava')] = np.array(lavas if lavas is not None else (3.2, 1.05, .16))
    oc = p if ocl_extra is None else np.concatenate([p, ocl_extra]); L = H.irradiancia(p, n, alb, em, luces, oc, 1 if rap else 3, 12 if rap else 48); L = L * k_luz + np.array(ambiente); col = H.lineal(c) * L; col = col * tono; mx = col.max(-1, keepdims=True); f = np.where(mx > .5, .5 + .5 * (1 - np.exp(-(mx - .5) / .5)), mx) / np.maximum(mx, 1e-6); col = col * f; b = np.clip((mx - .9) / 3.0, 0, desat); col = col * (1 - b) + (col.max(-1, keepdims=True)) * b; col = np.where(e[:, None, None], c, col); print(grupo, n0, '→', len(p), 'tri; luz media', np.round(L.mean((0, 1)), 2), 'pasados', round(float((col > 1).mean()), 3))
    gr = {grupo: (p, n, u, col, mt, ['i_' + ('liso' if x in H.LISOS else x) for x in mats], celda)}
    if hz is not None and hz.n_tri(): hp, hn, hu, hc, hm, hms = hz.junta(); gr[grupo + '_haz'] = (hp, hn, hu, H.lineal(hc), hm, hms, celda)
    H.exporta('/tmp/cd/' + grupo, gr)


def interior(rap=False):
    m, hz = interior_mallas(); hornea(m, hz, LUCES + [(0, pl.Y_SUB + 6, pl.ZT1 + 6, 12, 4.6, 1.2, 46.0)], 'cat', (400.0, 48.0), 3.9, rap, (.15, .135, .145), .44)


if __name__ == '__main__': m = Malla(); m.det = Malla(); exterior(m); print('catedral fuera', m.n_tri(), 'fino', m.det.n_tri()); m, h = interior_mallas(); print('dentro', m.n_tri(), 'luces', len(LUCES))
