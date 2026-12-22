"""Plano de la gruta de cristal. z = metros desde la boca, x = lateral (+ izquierda); la ruta va recta y el camino serpentea dentro."""
import math, numpy as np
from shapely.geometry import LineString, Point, Polygon, box, MultiPolygon
from shapely.ops import unary_union
from scipy.ndimage import gaussian_filter1d, distance_transform_edt
RX, RZ0, RZ1 = 80, -40, 940
ZF = 830.0                    # boca de salida
SALA0, SALA1 = 118.0, 352.0   # sala de los gigantes
PUENTE0, PUENTE1 = 366.0, 424.0
GEO = (0.0, 528.0, 66.0)      # la geoda: centro y radio
BOS0, BOS1 = 622.0, 752.0     # bosque de setas
CORAZON = 8.5                 # radio de la roca del cristal gigante, en medio de la geoda
PILAS = [(-13.0, 196.0, 4.4), (12.0, 292.0, 4.8)]          # columnas en medio de la sala
EJE = [(0, 0), (60, 0), (110, 5), (170, -9), (232, 10), (300, -8), (352, 0), (392, 0), (430, 0), (528, 0), (612, 0), (655, 6), (705, -7), (756, 0), (830, 0)]
ANCHO = [(-30, 28), (0, 21), (30, 17.5), (100, 17.5), (140, 25), (330, 25), (362, 17.5), (428, 17.5), (468, 31), (590, 31), (618, 19), (650, 22), (735, 22), (770, 17.5), (ZF - 12, 17.5), (ZF + 8, 22), (ZF + 30, 40)]
_zz = np.arange(-300, 1400.0)
def _suave(k, s): return gaussian_filter1d(np.interp(_zz, [a for a, _ in k], [b for _, b in k]), s)
_ey = _suave([(-300, 0)] + EJE + [(1400, 0)], 12.0); _an = _suave([(-300, 26)] + ANCHO + [(1400, 40)], 5.0)
_y = _suave([(-300, .3), (-12, .3), (140, -10.0), (330, -10.0), (386, -7.0), (404, -7.0), (450, -11.0), (606, -11.0), (690, -8.6), (ZF - 6, .3), (1400, .3)], 7.0)
eje = lambda z: np.interp(z, _zz, _ey)
ancho = lambda z: np.interp(z, _zz, _an)
suelo = lambda z: np.interp(z, _zz, _y)


def libre():
    zs = np.arange(-4, ZF + 5.0, 3.0); izq = [(eje(z) + ancho(z), z) for z in zs]; der = [(eje(z) - ancho(z), z) for z in zs]
    F = unary_union([Polygon(izq + der[::-1]).buffer(0), box(-400, -300, 400, -3), Polygon([(-30, -4), (30, -4), (19, 3), (-19, 3)]), Polygon([(-20, ZF), (20, ZF), (60, ZF + 26), (-60, ZF + 26)]), box(-400, ZF + 22, 400, 1500)])
    return F.difference(unary_union([Point(GEO[0], GEO[1]).buffer(CORAZON + 1.2)] + [Point(x, z).buffer(r) for x, z, r in PILAS]))


def rejilla_sd(F):
    import cairocffi as cairo
    e = 5; W, H = (2 * RX + 40) * e, (RZ1 - RZ0 + 40) * e; s = cairo.ImageSurface(cairo.FORMAT_A8, W, H); c = cairo.Context(s); c.scale(e, e); c.translate(RX + 20, 20 - RZ0); c.set_antialias(cairo.ANTIALIAS_NONE)
    for g in (F.geoms if isinstance(F, MultiPolygon) else [F]):
        for an in [g.exterior] + list(g.interiors): q = np.array(an.coords); c.move_to(*q[0]); [c.line_to(*p) for p in q[1:]]; c.close_path()
    c.set_fill_rule(cairo.FILL_RULE_EVEN_ODD); c.fill(); st = s.get_stride(); a = np.ndarray((H, st), np.uint8, s.get_data())[:, :W] > 127
    d = np.where(a, -distance_transform_edt(a), distance_transform_edt(~a)) / e; ix = ((np.arange(-RX, RX + 1) + RX + 20) * e).astype(int); iz = ((np.arange(RZ0, RZ1 + 1) - RZ0 + 20) * e).astype(int); return d[np.ix_(iz, ix)]


def carriles():
    z = np.arange(RZ0, RZ1 + 1.0); e, w = eje(z), ancho(z); r = []; gx, gz, _ = GEO
    for k in (1, 0, -1):
        x = e + k * np.minimum(w * .5, 9.0)
        for px, pz, pr in PILAS:          # cada carril rodea las columnas por el lado que le pilla mejor
            t = np.exp(-((z - pz) / 24.0) ** 4); lado = 1 if (np.interp(pz, z, x) >= px) else -1; ob = px + lado * (pr + 5.5); x = np.where(t > .02, x * (1 - t) + (np.maximum(x, ob) if lado > 0 else np.minimum(x, ob)) * t, x)
        t = np.exp(-((z - gz) / 36.0) ** 4); s = k if k else 1; x = x * (1 - t) + (s * (17.5 if k else 15.0)) * t; r.append(gaussian_filter1d(x, 5.0))
    return np.stack(r)


# ------------------------------------------------------------------ la montaña
def monte(X, Z):
    """Altura de la montaña que tapa la gruta (el juego la usa como terreno a los lados; encima va su piel modelada)"""
    from ruido import ruido3
    P = np.stack([X, X * 0, Z], -1); f = lambda a, b, t: np.clip((t - a) / (b - a), 0, 1) ** 2 * (3 - 2 * np.clip((t - a) / (b - a), 0, 1))
    n = (ruido3(P, .012) - .5) * 26 + (ruido3(P, .034) - .5) * 14 + (ruido3(P, .09) - .5) * 5; H = 52 + 9 * np.sin(Z * .011 + 1.0) + n
    b = f(-6 + 26 * np.clip((np.abs(X) - 80) / 120, 0, 1), 34 + 40 * np.clip((np.abs(X) - 80) / 120, 0, 1), Z) * f(ZF + 6 - 26 * np.clip((np.abs(X) - 80) / 120, 0, 1), ZF - 34 - 40 * np.clip((np.abs(X) - 80) / 120, 0, 1), Z)
    b = .62 * b ** .5 + .38 * b; lat = f(238, 128, np.abs(X) + (ruido3(P, .02) - .5) * 40); return .3 + (H - .3) * b * lat


if __name__ == '__main__':
    F = libre(); d = rejilla_sd(F); L = carriles(); zz = np.arange(RZ0, RZ1 + 1); print('sd', d.shape, 'carriles máx', [round(float(max(d[i, int(round(l[i])) + RX] for i in range(len(zz)))), 2) for l in L])
    im = np.clip((-d + 2) * 10, 0, 255).astype(np.uint8); im = np.dstack([im] * 3)
    for l, c in zip(L, ((255, 60, 60), (60, 255, 60), (80, 120, 255))):
        for i in range(len(l)): im[i, int(round(l[i])) + RX] = c
    from PIL import Image; I = Image.fromarray(np.rot90(im, 1)); I.resize((I.width * 2, I.height * 2), 0).save('/tmp/z.png')
