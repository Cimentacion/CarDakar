"""Plano de la ciudad: calles, puertas, plaza, catedral, rampa, submundo y salida. z = 0 en la muralla exterior."""
import math, numpy as np
from shapely.geometry import LineString, Polygon, Point, box, MultiPolygon
from shapely.ops import unary_union
from scipy.ndimage import gaussian_filter1d, distance_transform_edt

ANCHO = 150.0                          # media anchura dentro de la muralla
ZM = 190.0                             # segunda muralla
PLAZA = (0.0, 262.0, 46.0)             # x, z, apotema
ZP0, ZC = 398.0, 462.0                 # plaza de la catedral y fachada
NAVE, COL, VANO = 24.0, 12.0, 12.0     # media nave, fila de pilares, distancia entre pilares
Z_COLS = [ZC + 14 + k * VANO for k in range(4)]       # pilares sueltos (476, 488, 500, 512)
ZRJ0, ZRJ1 = 482.0, 497.0             # rejas doradas en diagonal que llevan de las naves laterales a la rampa
ZR = 520.0                             # empieza la rampa
ZALT = 588.0                           # plataforma del altar (la rampa pasa por debajo)
ZAB = 632.0                            # fondo del ábside
ZT1 = 706.0                            # el túnel desemboca en la caverna
ZV1 = 1046.0                           # acaba la caverna
ZS = 1204.0                            # boca de salida
Y_CAT, Y_SUB, Y_SUB1 = 11.6, -34.0, -26.0
A_ANTES, A_FIN = 112.0, 1272.0         # lo que hay antes de la muralla y dónde acaba el bioma

CENTRAL = [(0, -8), (0, 14), (4, 50), (-8, 96), (-4, 132), (3, 160), (0, 184), (0, 226)]
IZQ = [(58, -8), (58, 14), (62, 46), (50, 92), (57, 138), (45, 184), (43, 198), (32, 236)]
DER = [(-58, -8), (-58, 14), (-54, 44), (-65, 88), (-52, 138), (-44, 184), (-43, 198), (-32, 236)]
CRUCE1 = [(56, 70), (28, 82), (-2, 76), (-32, 86), (-62, 80)]
CRUCE2 = [(56, 134), (30, 128), (-4, 136)]
CRUCE3 = [(-4, 118), (-30, 112), (-56, 120)]
AV = [(0, 296), (-7, 335), (4, 370), (0, 410)]
AV_I = [(32, 288), (47, 318), (45, 362), (28, 404)]
AV_D = [(-32, 288), (-43, 324), (-48, 360), (-28, 404)]
SUB = [(0, 700), (0, 716), (10, 770), (-11, 850), (9, 935), (0, 1010), (0, 1052)]
CALLES = [(CENTRAL, 10.0), (IZQ, 8.6), (DER, 8.6), (CRUCE1, 6.2), (CRUCE2, 5.6), (CRUCE3, 5.6), (AV, 11.0), (AV_I, 7.6), (AV_D, 7.6)]
PUERTAS1 = [(0.0, 9.0, 9.5), (58.0, 7.6, 8.0), (-58.0, 7.6, 8.0)]       # x, media anchura, arranque del arco
PUERTAS2 = [(0.0, 9.0, 9.0), (44.0, 7.6, 7.5), (-44.0, 7.6, 7.5)]
FUENTE = (0.0, 262.0, 6.4)
PILARES_SUB = [(9.0, 776.0, 4.6), (-10.0, 858.0, 5.2), (8.0, 940.0, 4.8)]


def curva(ps, paso=2.0):
    """Suaviza una calle (Chaikin) para que las esquinas sean curvas"""
    p = np.array(ps, float)
    for _ in range(3):
        q = np.empty((2 * len(p), 2)); q[0::2] = p * [1, 1]; q[0:-1:2] = p; a, b = p[:-1], p[1:]
        q = np.empty((2 * len(a) + 2, 2)); q[0], q[-1] = p[0], p[-1]; q[1:-1:2] = a * .75 + b * .25; q[2:-1:2] = a * .25 + b * .75; p = q
    return p


def octogono(r_ap, x=PLAZA[0], z=PLAZA[1]):
    R = r_ap / math.cos(math.pi / 8); return Polygon([(x + R * math.cos((k + .5) * math.pi / 4), z + R * math.sin((k + .5) * math.pi / 4)) for k in range(8)])


def calles():
    """Lo transitable dentro de la muralla (sin obstáculos)"""
    fs = [LineString(curva(c)).buffer(w, quad_segs=6, cap_style='flat') for c, w in CALLES]
    fs += [octogono(PLAZA[2]), box(-40, ZP0, 40, ZC + .5)]
    return unary_union(fs)


def libre():
    c = calles().intersection(box(-ANCHO, 3.0, ANCHO, ZC + 1))
    muro2 = box(-ANCHO, ZM - 3, ANCHO, ZM + 3).difference(unary_union([box(x - w, ZM - 4, x + w, ZM + 4) for x, w, _ in PUERTAS2])); c = c.difference(muro2)
    fs = [c, box(-400, -300, 400, -3.0)] + [box(x - w, -4, x + w, 4) for x, w, _ in PUERTAS1]
    # torres que flanquean cada puerta por fuera
    fuera = [Point(x + s * (w + 4.2), -3.0).buffer(4.6) for x, w, _ in PUERTAS1 for s in (-1, 1)]
    cat = unary_union([box(-7.6, ZC - 1, 7.6, ZC + 8), box(13.2, ZC - 1, 21.6, ZC + 8), box(-21.6, ZC - 1, -13.2, ZC + 8), Polygon([(-NAVE + .8, ZC + 6), (NAVE - .8, ZC + 6), (NAVE - .8, ZRJ0), (13.0, ZRJ1), (10.6, ZRJ1 + 3), (10.6, 524), (-10.6, 524), (-10.6, ZRJ1 + 3), (-13.0, ZRJ1), (-NAVE + .8, ZRJ0)]), box(-10.6, 520, 10.6, ZT1 + 6)])
    sub = LineString(curva(SUB)).buffer(20.0, quad_segs=8, cap_style='flat'); sub = unary_union([sub, Polygon([(-10.6, ZT1 - 2), (10.6, ZT1 - 2), (20, ZT1 + 16), (-20, ZT1 + 16)])])
    sub = sub.difference(box(-60, ZV1 - 14, 60, 1100)); sub = unary_union([sub, Polygon([(-20, ZV1 - 16), (20, ZV1 - 16), (11, ZV1 + 4), (-11, ZV1 + 4)]), box(-11, ZV1, 11, ZS + 3)])
    sal = unary_union([Polygon([(-11, ZS), (11, ZS), (60, ZS + 30), (-60, ZS + 30)]), box(-400, ZS + 24, 400, 1600)])
    F = unary_union(fs + [cat, sub, sal])
    ob = fuera + [Point(FUENTE[:2]).buffer(FUENTE[2])] + [Point(s * COL, z).buffer(1.7) for z in Z_COLS for s in (-1, 1)] + [Point(x, z).buffer(r) for x, z, r in PILARES_SUB]
    return F.difference(unary_union(ob))


# ------------------------------------------------------------------ alturas
_z = np.arange(-300, 1700.0)
def _perfil():
    k = [(-300, .3), (-20, .3), (4, .45), (186, 3.3), (216, 4.2), (310, 4.2), (ZP0 + 2, 10.4), (ZC - 4, 10.8), (ZC + 5, Y_CAT), (ZR + 2, Y_CAT), (ZR + 2 + (Y_CAT - Y_SUB) / .268, Y_SUB), (ZT1 + 20, Y_SUB), (ZV1 - 4, Y_SUB1),
         (ZS - 6, .3), (1700, .3)]
    return gaussian_filter1d(np.interp(_z, [a for a, _ in k], [b for _, b in k]), 4.0)
_y = _perfil()
def suelo(z): return np.interp(z, _z, _y)


# ------------------------------------------------------------------ rejilla para el juego
RX, RZ0, RZ1 = 80, -40, 1300           # x en [-80, 80], z en [RZ0, RZ1], 1 m
def rejilla_sd(F):
    """Distancia con signo (+ = dentro de la pared), en metros, muestreada a 1 m"""
    import cairocffi as cairo
    e = 5; W, H = (2 * RX + 40) * e, (RZ1 - RZ0 + 40) * e; s = cairo.ImageSurface(cairo.FORMAT_A8, W, H); c = cairo.Context(s); c.scale(e, e); c.translate(RX + 20, 20 - RZ0); c.set_antialias(cairo.ANTIALIAS_NONE)
    for g in (F.geoms if isinstance(F, MultiPolygon) else [F]):
        for an in [g.exterior] + list(g.interiors):
            q = np.array(an.coords); c.move_to(*q[0]); [c.line_to(*p) for p in q[1:]]; c.close_path()
    c.set_fill_rule(cairo.FILL_RULE_EVEN_ODD); c.fill(); st = s.get_stride(); a = np.ndarray((H, st), np.uint8, s.get_data())[:, :W] > 127
    d = np.where(a, -distance_transform_edt(a), distance_transform_edt(~a)) / e
    ix = ((np.arange(-RX, RX + 1) + RX + 20) * e).astype(int); iz = ((np.arange(RZ0, RZ1 + 1) - RZ0 + 20) * e).astype(int)
    return d[np.ix_(iz, ix)]


def carriles():
    """x del eje de cada camino según z (1 m): izquierda, centro, derecha"""
    z = np.arange(RZ0, RZ1 + 1.0); r = []
    fin_c = [(0, 470), (0, 700)]
    for k, (ent, av) in enumerate([(IZQ, AV_I), (CENTRAL, None), (DER, AV_D)]):
        if k == 1: ps = CENTRAL[1:-1] + [(0, 226), (9.5, 245), (12.5, 262), (9.5, 279), (0, 300)] + AV[1:] + [(0, 440)] + fin_c
        else:
            s = 1 if k == 0 else -1; ps = ent[1:-1] + [(s * 31, 236), (s * 27, 262), (s * 31, 286)] + av[1:-1] + [(s * 26, 408), (s * 17.5, 440), (s * 17.4, 468), (s * 15.0, 478), (s * 8.4, 490), (s * 6.4, 510), (s * 6.0, 560), (s * 5.4, 700)]
        ps = ps + ([(2, 716), (0.5, 758), (-1.8, 790), (0.6, 840), (2.2, 874), (0, 920), (-2.4, 956), (0, 1010), (0, 1300)] if k != 2 else [(-3, 716), (18.6, 762), (18.6, 790), (0, 820), (-21.0, 846), (-21.0, 872), (-4, 905), (18, 930), (18, 952), (2, 1010), (-2, 1300)])
        q = curva([(ps[0][0], RZ0)] + ps); q = q[np.argsort(q[:, 1], kind='stable')]; r.append(gaussian_filter1d(np.interp(z, q[:, 1], q[:, 0]), 2.0))
    return np.stack(r)


if __name__ == '__main__':
    import cairocffi as cairo
    F = libre(); L = carriles(); d = rejilla_sd(F); print('sd', d.shape, d.min(), d.max())
    zz = np.arange(RZ0, RZ1 + 1); print('sd en los carriles (máx):', [round(float(max(d[i, int(round(l[i])) + RX] for i in range(len(zz)))), 2) for l in L])
    im = np.clip((-d + 2) * 12, 0, 255).astype(np.uint8); im = np.dstack([im] * 3); im[d > 0] = (np.clip(90 - d[d > 0] * 3, 20, 90)[:, None]).astype(np.uint8)
    for l, c in zip(L, ((255, 60, 60), (60, 255, 60), (80, 120, 255))):
        for i in range(len(l)): im[i, int(round(l[i])) + RX] = c
    from PIL import Image; I = Image.fromarray(np.rot90(im, 1)); I = I.resize((I.width * 1, I.height * 1)); w = I.width // 2
    S = Image.new('RGB', (w * 2 + 4, I.height * 4 + 10)); S.paste(I.crop((0, 0, w, I.height)).resize((w * 2, I.height * 2), 0), (0, 0)); S.paste(I.crop((w, 0, w * 2, I.height)).resize((w * 2, I.height * 2), 0), (0, I.height * 2 + 8)); S.save('/tmp/z.jpg')
    print('alturas', [(z, round(float(suelo(z)), 1)) for z in (0, 100, 190, 262, 400, 470, 520, 540, 588, 632, 690, 706, 900, 1046, 1120, 1204)])
