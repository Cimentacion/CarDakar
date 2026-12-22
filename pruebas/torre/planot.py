"""Plano de la torre. z = metros desde el arranque del viaducto, x = lateral (+ izquierda)."""
import math, sys, os, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)) + '/../gruta')
from shapely.geometry import LineString, Point, Polygon, box, MultiPolygon
from shapely.ops import unary_union
from scipy.ndimage import gaussian_filter1d
import planog as _g
RX, RZ0, RZ1 = 80, -40, 940
ZF, ZN0, ZN1 = 230.0, 250.0, 364.0       # fachada, nave
POZO = (0.0, 452.0, 82.0)                # centro y radio del pozo
ZG0, ZG1, ZS = 540.0, 648.0, 660.0       # galería y fachada de atrás
ZV = 868.0                               # fin del segundo viaducto
DP = 82.0 * math.cos(3 * math.pi / 28)      # de la puerta del pozo al centro
PLAT, PED = 37.0, 9.5                    # plataforma del centro y pedestal del guardián
ANCHO = [(-40, 40), (-4, 20), (10, 14), (ZF - 16, 14), (ZF - 4, 16), (ZF + 14, 16), (ZN0 + 12, 24), (ZN1 - 16, 24), (ZN1 - 2, 16), (ZN1 + 12, 15), (408, 15), (417, 16), (487, 16), (ZG0 - 6, 15), (ZG0 + 6, 16), (ZG0 + 16, 18), (ZG1 - 4, 18), (ZS + 4, 15), (ZV - 10, 14), (ZV + 6, 20), (ZV + 34, 40)]
_zz = np.arange(-300, 1400.0)
def _suave(k, s): return gaussian_filter1d(np.interp(_zz, [a for a, _ in k], [b for _, b in k]), s)
_an = _suave([(-300, 40)] + ANCHO + [(1400, 40)], 2.5); _y = _suave([(-300, .3), (-26, .3), (ZF - 20, 7.0), (ZS + 20, 7.0), (ZV + 4, .3), (1400, .3)], 6.0)
eje = lambda z: np.zeros_like(np.asarray(z, float)) + 0.0
ancho = lambda z: np.interp(z, _zz, _an)
suelo = lambda z: np.interp(z, _zz, _y)
def libre():
    zs = np.arange(-6, ZV + 7.0, 2.0); F = unary_union([Polygon([(ancho(z), z) for z in zs] + [(-ancho(z), z) for z in zs][::-1]).buffer(0), box(-400, -300, 400, -5), Point(POZO[0], POZO[1]).buffer(PLAT - .8), box(-400, ZV + 30, 400, 1500), Polygon([(-20, ZV), (20, ZV), (60, ZV + 32), (-60, ZV + 32)])])
    return F.difference(Point(POZO[0], POZO[1]).buffer(PED + 1.0))
def rejilla_sd(F): _g.RX, _g.RZ0, _g.RZ1 = RX, RZ0, RZ1; return _g.rejilla_sd(F)
def carriles():
    z = np.arange(RZ0, RZ1 + 1.0); w = ancho(z); r = []
    for k in (1, 0, -1): x = k * np.minimum(w * .5, 9.0); t = np.exp(-((z - POZO[1]) / 27.0) ** 4); s = k if k else 1; r.append(gaussian_filter1d(x * (1 - t) + s * (24.0 if k else 18.5) * t, 4.0))
    return np.stack(r)
if __name__ == '__main__':
    F = libre(); d = rejilla_sd(F); L = carriles(); zz = np.arange(RZ0, RZ1 + 1); print('sd', d.shape, 'carriles máx', [round(float(max(d[i, int(round(l[i])) + RX] for i in range(len(zz)))), 2) for l in L])
