"""Plano de la torre. z = metros de recorrido desde el arranque del viaducto; la ruta entra recta, da dos vueltas enteras subiendo por
dentro del cilindro y sale recta por arriba, bajando por el acueducto. En planta: x = lateral de la recta (+ izquierda), Z = avance de la recta."""
import math, numpy as np
from scipy.ndimage import gaussian_filter1d
RZ0, RZ1 = -40, 3440                      # tabla del recorrido, metro a metro
RT, LAZO, VUELTAS = 1630 / (4 * math.pi), 1630.0, 2      # radio de la calzada y largo de las dos vueltas
Z_GIRO = 339.0                            # aquí la recta es tangente al círculo y empieza la espiral
CX, CZ = RT, Z_GIRO - 2.5                 # eje de la torre en planta (la ruta es un polígono: el centro cae 2,5 m antes)
ZF = 230.0                                # fachada (por donde cruza la recta)
Z_CIMA = Z_GIRO + LAZO                    # fin de la espiral
ZS = Z_CIMA + 112.0                       # sale de la torre
ZV = 3330.0                               # el acueducto toca el desierto
PEND = .30
_zz = np.arange(-400.0, 4000.0)
def _suave(k, s): return gaussian_filter1d(np.interp(_zz, [a for a, _ in k], [b for _, b in k]), s)
ANCHO = [(-400, 40), (-40, 40), (-4, 20), (10, 14), (ZF - 16, 14), (ZF + 26, 14.5), (Z_GIRO - 20, 16), (Z_CIMA + 30, 16), (Z_CIMA + 70, 14.5), (ZV - 10, 14), (ZV + 6, 20), (ZV + 34, 40), (4000, 40)]
_an = _suave(ANCHO, 3.0)
ARRIBA = Y0 = 7.0
ARRIBA = 7.0 + PEND * (Z_CIMA + 20 - (Z_GIRO + 14))
_L = ZV - (Z_CIMA + 130)
def _tobogan(z):
    t = np.clip((z - (Z_CIMA + 130)) / _L, 0, 1); a, b = .16, .34           # arranca suave, cae a plomo y se va tumbando
    # pendiente: sube de 0 a 1 en a, se mantiene y baja a 0 en los últimos b
    g = np.where(t < a, t / a, np.where(t > 1 - b, (1 - t) / b, 1.0)); return g
_y = np.interp(_zz, [-400, -26, ZF - 20, Z_GIRO + 14, Z_CIMA + 20, Z_CIMA + 130, 4000], [.3, .3, 7.0, 7.0, ARRIBA, ARRIBA, ARRIBA]); _g = _tobogan(_zz); _g = np.cumsum(_g) / _g.sum(); _y = np.where(_zz > Z_CIMA + 130, ARRIBA + (.3 - ARRIBA) * _g, _y); _y = gaussian_filter1d(_y, 9.0); _y = np.where(_zz > ZV + 40, .3, _y)
ancho = lambda z: np.interp(z, _zz, _an)
suelo = lambda z: np.interp(z, _zz, _y)
PISO = float(suelo(1500.0) - suelo(1500.0 - LAZO / 2))     # lo que sube cada vuelta
if __name__ == '__main__': print('cima', round(ARRIBA, 1), 'vuelta', round(PISO, 1), 'radio', round(RT, 2), 'bajada máx', round(float(np.max(-np.diff(_y))), 3), 'ancho dentro', float(ancho(1000)))
