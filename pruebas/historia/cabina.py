"""Por dentro: la cabina de cada coche (a su medida), el volante con las manos, las agujas y el tío por piezas"""
import numpy as np
from kit import K, giro, B, RELOJ
import tipo
pi = np.pi
NEG, GR, CR = (0.24, 0.24, 0.25), (0.42, 0.40, 0.38), (0.72, 0.68, 0.60)


def barra(k, a, b, w, d, capa, tin, hacia=(0, 0, 1)):
    """Perfil de sección w×d de a a b; el lado d mira a `hacia`"""
    a, b = np.array(a, float), np.array(b, float); e = b - a; n = np.linalg.norm(e); y = e / n; z = np.array(hacia, float); z = z - y * (z @ y); z /= np.linalg.norm(z); x = np.cross(y, z)
    with k.en(*a, R=np.stack([x, y, z], 1)): k.caja(0, 0, 0, w, n, d, capa, tin, sol=False, paso=1.2, caras="xXzZ")


def cabina(zb, zt, yb, yt, ab, at, zr, piso=0.45, techo=True, tap=(0.50, 0.34, 0.24), asiento=(0.62, 0.40, 0.28), tras=True, zf=None, vol=0.36):
    """zb, zt: dónde empieza y acaba el parabrisas · yb: la línea de las ventanillas · yt: el techo · ab, at: medio ancho abajo y arriba · zr: el fondo"""
    k = K(40); k.paso = 0.5; zf = zf or zb + 0.18
    # salpicadero: un perfil que recorre todo el ancho
    P = [(zb + 0.02, yb - 0.02), (zb - 0.16, yb + 0.015), (zb - 0.30, yb + 0.0), (zb - 0.37, yb - 0.06), (zb - 0.33, yb - 0.26), (zb - 0.20, yb - 0.36), (zb + 0.02, yb - 0.42)]
    for (z0, y0), (z1, y1) in zip(P[:-1], P[1:]): k.rect((-ab, y1, z1), (2 * ab, 0, 0), (0, y0 - y1, z0 - z1), "relojes" if False else "goma", [c * 2.0 for c in ((0.30, 0.29, 0.29) if y1 > yb - 0.1 else (0.26, 0.25, 0.25))])
    xv = vol; ce = np.array([xv, yb + 0.02, zb - 0.335])
    # la visera de los relojes
    with k.en(xv, yb - 0.02, zb - 0.27):
        k.caja(0, -0.10, 0.0, 0.50, 0.20, 0.16, "goma", (0.50, 0.50, 0.50), sol=False, caras="xXYy", paso=1); k.rect((-0.25, -0.10, -0.075), (0.5, 0, 0), (0, 0.20, 0), "goma", (0.4, 0.4, 0.4)) if False else None
        with k.en(0, 0, 0, pi): k.rect((-0.24, -0.095, 0.070), (0.48, 0, 0), (0, 0.185, 0), "goma", (0.35, 0.35, 0.35))
        with k.en(0, 0, -0.075, pi): k.reloj("vel", 0.175, 0.175, 0, -0.003, 0.0, emite=0.22); k.reloj("gas", 0.085, 0.085, -0.140, 0.042, 0.0, emite=0.22); k.reloj("agua", 0.085, 0.085, -0.140, -0.050, 0.0, emite=0.22); k.reloj("temp", 0.085, 0.085, 0.140, 0.042, 0.0, emite=0.22); k.reloj("aceite", 0.085, 0.085, 0.140, -0.050, 0.0, emite=0.22)
        k.rect((-0.26, 0.10, 0.10), (0.52, 0, 0), (0, 0.004, -0.20), "goma", (0.5, 0.5, 0.5), dos=True)
    # radio, rejillas, guantera y llave
    n = np.array([0, 0.18, -1.0]); incl = giro(pi)
    with k.en(0.02, yb - 0.155, zb - 0.358, pi): k.reloj("radio", 0.25, 0.125, 0, 0.0, 0.006, emite=0.12); k.reloj("rejilla", 0.24, 0.06, 0, 0.105, -0.004, emite=0)
    with k.en(-ab * 0.62, yb - 0.17, zb - 0.352, pi): k.reloj("guantera", min(0.40, ab * 0.6), 0.16, 0, 0, 0.006, emite=0); k.caja(0, 0.045, 0.012, 0.09, 0.022, 0.018, "metal", (0.7, 0.7, 0.68), sol=False, paso=1)
    with k.en(xv - 0.20, yb - 0.20, zb - 0.345, pi): k.reloj("llave", 0.05, 0.05, 0, 0, 0.006)
    # columna de la dirección, palancas y pedales
    k.cil((xv, yb - 0.16, zb - 0.20), (xv, yb - 0.075, zb - 0.445), 0.035, n=10, capa="goma", tin=(0.5, 0.5, 0.5))
    for sx in (-1, 1): k.cil((xv, yb - 0.09, zb - 0.38), (xv + sx * 0.17, yb - 0.055, zb - 0.41), 0.008, n=6, capa="goma", tin=(0.4, 0.4, 0.4))
    for x in (xv + 0.12, xv, xv - 0.12): k.caja(x, piso + 0.06, zb - 0.10, 0.06, 0.09, 0.02, "goma", (0.4, 0.4, 0.4), sol=False, paso=1); k.cil((x, piso + 0.13, zb - 0.09), (x, piso + 0.30, zb - 0.02), 0.008, n=5)
    # palanca de cambios y túnel
    k.caja(0, piso, (zb - 0.3 + zr) / 2 + 0.2, 0.24, 0.16, zb - 0.3 - zr - 0.3, "goma", (0.55, 0.50, 0.46), sol=False); zg = zb - 0.62; k.cil((0.02, piso + 0.15, zg), (0.0, piso + 0.20, zg), 0.055, 0.03, 10, "goma", (0.4, 0.4, 0.4)); k.cil((0.0, piso + 0.18, zg), (0.02, piso + 0.44, zg - 0.04), 0.009, n=7, brillo=0.6); k.bola((0.02, piso + 0.465, zg - 0.045), 0.026, "goma", (0.5, 0.18, 0.12), n=10, m=7)
    k.cil((0.05, piso + 0.18, zg - 0.30), (0.05, piso + 0.30, zg - 0.10), 0.012, n=7, capa="goma", tin=(0.4, 0.4, 0.4))
    # suelo y mamparo
    k.rect((-ab, piso, zb), (2 * ab, 0, 0), (0, 0, zr - zb), "goma", (0.62, 0.55, 0.48), dos=False); k.rect((ab, piso, zf - 0.02), (-2 * ab, 0, 0), (0, yb - piso - 0.05, 0), "goma", (0.4, 0.4, 0.4))
    # asientos
    zs = zb - 1.02
    for x in ((vol, -vol) if ab > 0.6 else (vol,)):
        w = min(0.50, ab * 0.72)
        k.bola((x, piso + 0.27, zs), (w / 2, 0.075, 0.26), "relojes", asiento, n=14, m=8) if False else k.caja(x, piso + 0.14, zs, w, 0.15, 0.50, "lona", asiento, sol=False)
        with k.en(x, piso + 0.24, zs - 0.24, 0, R=np.array([[1, 0, 0], [0, 0.985, 0.17], [0, -0.17, 0.985]], float)): k.caja(0, 0, 0, w, 0.60, 0.12, "lona", asiento, sol=False); k.caja(0, 0.63, 0, w * 0.5, 0.15, 0.09, "lona", asiento, sol=False)
    if tras: k.caja(0, piso + 0.10, zr + 0.42, 2 * ab - 0.12, 0.22, 0.5, "lona", asiento, sol=False); k.caja(0, piso + 0.28, zr + 0.14, 2 * ab - 0.12, 0.52, 0.12, "lona", asiento, sol=False)
    # puertas
    for sx in (-1, 1):
        x = sx * (ab - 0.035); L = zb - 0.06 - zr
        k.rect((x, piso, zb - 0.06) if sx > 0 else (x, piso, zr), (0, 0, -L) if sx > 0 else (0, 0, L), (0, yb - piso, 0), "lona", tap) if False else k.rect((x, piso, zr) if sx > 0 else (x, piso, zb - 0.06), (0, 0, L) if sx > 0 else (0, 0, -L), (0, yb - piso, 0), "lona", tap, dos=True)
        k.rect((sx * ab, yb + 0.002, zb) if sx > 0 else (sx * (ab - 0.07), yb + 0.002, zb), (0.0, 0, 0) if False else (-0.07 if sx > 0 else 0.07, 0, 0), (0, 0, zr - zb), "goma", (0.6, 0.58, 0.55), dos=True) if False else k.caja(sx * (ab - 0.035), yb - 0.02, (zb + zr) / 2, 0.075, 0.024, zb - zr, "goma", (0.62, 0.58, 0.54), sol=False)
        k.caja(sx * (ab - 0.07), yb - 0.22, zs + 0.22, 0.07, 0.05, 0.40, "goma", (0.55, 0.52, 0.5), sol=False); k.cil((sx * (ab - 0.04), yb - 0.30, zs + 0.52), (sx * (ab - 0.085), yb - 0.30, zs + 0.52), 0.022, n=9, brillo=0.5); k.cil((sx * (ab - 0.085), yb - 0.30, zs + 0.52), (sx * (ab - 0.085), yb - 0.36, zs + 0.57), 0.007, n=5, brillo=0.5); k.caja(sx * (ab - 0.06), yb - 0.10, zs + 0.45, 0.03, 0.025, 0.12, "metal", (0.75, 0.75, 0.72), sol=False, brillo=0.6, paso=1)
        # montantes: el del parabrisas, el de detrás de la puerta y el del fondo
        if techo:
            p = lambda z, a: ((sx * (ab - 0.02), yb, z), (sx * (at - 0.02), yt, a)); barra(k, *p(zb, zt), 0.055, 0.075, "goma", (0.60, 0.57, 0.54), (sx * 0.3, 0, 1)); zm = zs - 0.24; barra(k, *p(zm, zm), 0.05, 0.11, "goma", (0.60, 0.57, 0.54), (0, 0, 1)); barra(k, *p(zr, zr + 0.06), 0.05, 0.10, "goma", (0.60, 0.57, 0.54), (0, 0, 1)); k.caja(sx * (at + 0.0), yt - 0.05, (zt + zr) / 2, 0.12, 0.10, zt - zr, "goma", (0.60, 0.57, 0.54), sol=False)
    if techo:
        k.rect((-at, yt - 0.012, zr), (2 * at, 0, 0), (0, 0, zt - zr), "lona", (0.72, 0.68, 0.60)); k.caja(0, yt - 0.055, zt + 0.02, 2 * at + 0.05, 0.10, 0.13, "goma", (0.60, 0.57, 0.54), sol=False); k.rect((-ab + 0.0, piso + 0.5, zr + 0.02) if False else (-at, yb - 0.02, zr + 0.01), (2 * at, 0, 0), (0, 0.06, 0), "goma", (0.5, 0.5, 0.5), dos=True)
        for x in (vol, -vol): k.caja(x, yt - 0.045, zt - 0.14, 0.32, 0.018, 0.13, "lona", (0.60, 0.56, 0.50), sol=False)
        k.cil((0, yt - 0.02, zt - 0.05), (0, yt - 0.075, zt - 0.075), 0.007, n=5); k.caja(0, yt - 0.125, zt - 0.085, 0.24, 0.062, 0.025, "goma", (0.45, 0.45, 0.45), sol=False); k.rect((0.112, yt - 0.119, zt - 0.099), (-0.224, 0, 0), (0, 0.05, 0), "cristal", (0.45, 0.52, 0.58), brillo=1.0)          # el espejo
        k.papel("cartel2", 0.04, 0.08, 0.0, yt - 0.20, zt - 0.09, pi); k.cil((0, yt - 0.13, zt - 0.088), (0, yt - 0.165, zt - 0.088), 0.0015, n=4)          # el ambientador
    k.agujas = [xv, yb - 0.02, zb - 0.347]; k.serv.append(["ojo", xv, min(yt - 0.17, yb + 0.28) if techo else yb + 0.30, zs + 0.07, 0.0]); k.serv.append(["volante", xv, yb - 0.066, zb - 0.462, 0.0]); k.serv.append(["relojes", xv, yb - 0.02, zb - 0.348, 0.0]); k.serv.append(["copiloto", -xv, min(yt - 0.17, yb + 0.28) if techo else yb + 0.30, zs + 0.07, 0.0]); return k


def puesto():
    """Para lo que no tiene cabina (una hamburguesa, un tanque…): asiento, tablero y volante al aire. Cero en el suelo del puesto"""
    k = K(41); k.paso = 0.5; yb = 0.78
    k.caja(0, 0.0, 0.62, 0.95, yb, 0.12, "metal", (0.36, 0.40, 0.42), sol=False); k.caja(0, yb - 0.02, 0.56, 1.0, 0.05, 0.30, "goma", (0.55, 0.55, 0.55), sol=False); k.caja(0, -0.05, 0.1, 1.05, 0.05, 1.3, "tabla", (0.7, 0.62, 0.52), sol=False)
    with k.en(0, yb + 0.10, 0.50):
        k.caja(0, -0.10, 0.04, 0.50, 0.21, 0.12, "goma", (0.5, 0.5, 0.5), sol=False, paso=1)
        with k.en(0, 0, -0.026, pi): k.reloj("vel", 0.175, 0.175, 0, 0.0, 0.0, emite=0.22); k.reloj("gas", 0.085, 0.085, -0.140, 0.045, 0.0, emite=0.22); k.reloj("agua", 0.085, 0.085, -0.140, -0.047, 0.0, emite=0.22); k.reloj("temp", 0.085, 0.085, 0.140, 0.045, 0.0, emite=0.22); k.reloj("aceite", 0.085, 0.085, 0.140, -0.047, 0.0, emite=0.22)
    k.cil((0, yb - 0.12, 0.55), (0, yb + 0.02, 0.36), 0.03, n=10, capa="goma", tin=(0.5, 0.5, 0.5)); k.caja(0, 0.0, -0.20, 0.5, 0.36, 0.46, "metal", (0.36, 0.40, 0.42), sol=False); k.caja(0, 0.36, -0.20, 0.52, 0.12, 0.48, "lona", (0.75, 0.30, 0.20), sol=False); k.caja(0, 0.44, -0.44, 0.52, 0.62, 0.10, "lona", (0.75, 0.30, 0.20), sol=False)
    for sx in (-1, 1): k.tubo([(sx * 0.50, 0, 0.62), (sx * 0.50, 1.15, 0.66), (sx * 0.50, 1.20, 0.40)], 0.016, 6, tin=(0.6, 0.6, 0.6), brillo=0.5)
    k.tubo([(-0.5, 1.15, 0.66), (0.5, 1.15, 0.66)], 0.016, 6, tin=(0.6, 0.6, 0.6), brillo=0.5); k.rect((-0.48, 0.90, 0.655), (0.96, 0, 0), (0, 0.24, 0.005), "cristal", (0.9, 0.95, 0.95), dos=True, brillo=1.0, vidrio=True)
    k.serv += [["ojo", 0.0, 1.32, -0.12, 0.0], ["volante", 0.0, yb + 0.035, 0.345, 0.0], ["relojes", 0.0, yb + 0.10, 0.474, 0.0], ["copiloto", -0.62, 1.32, -0.35, 0.0]]; return k


def volante():
    """Cero en el centro; el eje es z y se mira desde −z"""
    k = K(42); k.paso = 1; k.aro((0, 0, 0), (0, 0, 1), 0.182, 0.0145, 30, 8, "goma", (0.62, 0.58, 0.55)); k.cil((0, 0, 0.0), (0, 0, 0.045), 0.038, 0.05, 16, "goma", (0.55, 0.53, 0.5)); k.cil((0, 0, -0.008), (0, 0, 0.004), 0.030, n=16, capa="metal", tin=(0.75, 0.30, 0.18))
    for a in (pi / 2 + 0.12, -pi / 2 - 0.12, pi): d = np.array([np.sin(a), np.cos(a), 0]); barra(k, d * 0.03 + [0, 0, 0.022], d * 0.176, 0.030, 0.008, "metal", (0.62, 0.62, 0.62), (0, 0, 1))
    return k


def mano_volante():
    """Mano izquierda (en +x) agarrada al aro, con su antebrazo hacia el conductor. Cero en el centro del volante"""
    k = K(43); a = 1.18; p = np.array([np.sin(a) * 0.185, np.cos(a) * 0.185, 0.0]); el = np.array([0.20, -0.23, -0.31])          # el codo
    y = el - p; y /= np.linalg.norm(y); t = np.array([np.cos(a), -np.sin(a), 0]); x = -(t - y * (t @ y)); x /= np.linalg.norm(x); z = np.cross(x, y); R = np.stack([x, y, z], 1); o = p + y * 0.375 + z * -0.030          # el puño cae sobre el aro
    with k.en(*o, R=R): tipo.esculpe(k, "ante")
    return k


def suelta(*n):
    def f():
        k = K(44)
        for q in n: tipo.esculpe(k, q)
        return k
    return f


def aguja():
    k = K(45); k.paso = 1; k.caja(0, -0.012, 0, 0.0040, 0.074, 0.0015, "metal", (1.6, 0.45, 0.20), sol=False, emite=0.5); k.cil((0, 0, -0.002), (0, 0, 0.004), 0.008, n=10, capa="goma", tin=(0.3, 0.3, 0.3)); return k


def linterna():
    k = K(46); k.paso = 1; k.cil((0, 0, -0.08), (0, 0, 0.06), 0.017, n=10, capa="goma", tin=(0.5, 0.5, 0.5)); k.cil((0, 0, 0.06), (0, 0, 0.10), 0.018, 0.030, 12, "metal", (0.6, 0.6, 0.6)); k.cil((0, 0, 0.100), (0, 0, 0.101), 0.026, n=12, capa="metal", tin=(1.6, 1.5, 1.2), emite=1.0); return k


def taco():          # una hilada de los tacos de madera que calzan los coches sin ruedas: dos vigas
    k = K(47); k.paso = 1
    for q, l in ((-0.15, 0.46), (0.15, 0.43)): k.caja(0.01 * np.sign(q), 0, q, l, 0.118, 0.125, "madera", (1.15, 0.98, 0.80), a=0.05 * np.sign(q), sol=False)
    return k


# (en el coche se va en tercera persona: las cabinas de arriba no se sacan; quedan por si un día se quieren)
TODAS = dict(linterna=linterna, g_taco=taco, g_torso=suelta("torso"), g_cadera=suelta("cadera"), g_cabeza=suelta("cabeza", "gorra"), g_brazo=suelta("brazo"), g_ante=suelta("ante"), g_mano=suelta("mano"), g_muslo=suelta("muslo"), g_pierna=suelta("pierna"))
if __name__ == "__main__":
    for n, f in TODAS.items(): k = f().cierra(32); print(n, len(k.m[0]), len(k.m[5]))
