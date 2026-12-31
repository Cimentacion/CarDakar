"""Lo que llevan los bandidos en la mano: un tubo con un engranaje soldado y un rifle hecho con piezas. Cero en el puño; el tubo sube por +y, el rifle apunta a +z"""
import json, numpy as np
from kit import *
def tubo():
    k = K(61); k.paso = 1; k.cil((0, -.14, 0), (0, .62, 0), .0165, n=10, capa="metal", tin=(.55, .52, .50), brillo=.35); k.cil((0, -.15, 0), (0, .05, 0), .0205, n=10, capa="lona", tin=(.50, .30, .20)); k.cil((0, .55, -.022), (0, .55, .022), .062, n=12, capa="metal", tin=(.50, .32, .20))
    for i in range(10): a = i * np.pi / 5; k.caja(np.sin(a) * .070, .55 + np.cos(a) * .070 - .011, 0, .020, .022, .040, "metal", (.52, .34, .22), sol=False)
    k.cil((0, .60, 0), (0, .66, 0), .024, .010, 8, "metal", (.6, .6, .6)); return k
def rifle():
    k = K(62); k.paso = 1; k.cil((0, .040, .10), (0, .040, .78), .0125, n=10, capa="metal", tin=(.35, .35, .37), brillo=.4); k.cil((0, .012, .12), (0, .012, .60), .0095, n=8, capa="metal", tin=(.42, .40, .38), brillo=.3); k.caja(0, -.006, .055, .040, .075, .24, "metal", (.40, .38, .36), sol=False)
    k.caja(0, -.020, .30, .044, .044, .22, "madera", (1.05, .70, .45), sol=False); k.caja(0, -.050, -.20, .040, .085, .34, "madera", (1.05, .70, .45), sol=False); k.caja(0, -.075, -.375, .042, .125, .035, "goma", (.4, .4, .4), sol=False); k.caja(0, -.075, .0, .034, .075, .042, "madera", (.95, .62, .40), sol=False)
    k.cil((0, .085, -.02), (0, .085, .17), .017, n=10, capa="metal", tin=(.30, .30, .32), brillo=.5); k.caja(0, .045, .02, .014, .030, .02, "metal", (.4, .4, .4), sol=False); k.caja(0, .045, .13, .014, .030, .02, "metal", (.4, .4, .4), sol=False); k.caja(0, .046, .77, .006, .024, .010, "metal", (.4, .4, .4), sol=False)
    for z in (.24, .36): k.cil((0, .014, z - .02), (0, .014, z + .02), .034, n=8, capa="lona", tin=(.55, .48, .36))
    return k
if __name__ == "__main__":
    d = {}; b = bytearray(); u8 = lambda a: np.clip(np.round(np.asarray(a) * 255), 0, 255).astype(np.uint8)
    for n, f in (("tubo", tubo), ("rifle", rifle)):
        P, N, C_, U, M, T, ao = f().cierra(96).m; o = len(b); m = np.stack([M[:, 0], M[:, 1] * 255, M[:, 2] * 255, M[:, 3] * 255], 1)
        b += P.astype("<f4").tobytes() + N.astype("<f4").tobytes() + U.astype("<f4").tobytes() + u8(np.hstack([C_ * .5, ao[:, None]])).tobytes() + np.clip(np.round(m), 0, 255).astype(np.uint8).tobytes() + T.astype("<i4").tobytes(); d[n] = dict(nv=len(P), nt=len(T), o=o)
    open("/tmp/gente/armas.bin", "wb").write(b); json.dump(d, open("/tmp/gente/armas.json", "w")); print(d)
