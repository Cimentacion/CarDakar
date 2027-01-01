"""Los sitios del camino. Cada función levanta uno alrededor de (0,0,0); +z mira a la carretera"""
import numpy as np
from kit import K, giro, B, PAPEL, NOM
pi = np.pi


def tinte(h): return tuple((int(h[i:i + 2], 16) / 255) ** 1.0 for i in (0, 2, 4))


def cuarto(k, x0, z0, x1, z1, h, gr=0.25, fuera="yeso", dentro=None, tin=B, tind=None, f=(), d=(), t=(), i=(), **q):
    """Cuatro paredes. f, d, t, i: huecos de la fachada (de izquierda a derecha), derecha (de delante atrás), trasera e izquierda"""
    g = gr / 2
    k.muro(x0, z1 - g, x1, z1 - g, h, gr, fuera, dentro, tin, tind, f, **q); k.muro(x1 - g, z1 - gr, x1 - g, z0 + gr, h, gr, fuera, dentro, tin, tind, d, **q)
    k.muro(x1, z0 + g, x0, z0 + g, h, gr, fuera, dentro, tin, tind, t, **q); k.muro(x0 + g, z0 + gr, x0 + g, z1 - gr, h, gr, fuera, dentro, tin, tind, i, **q)


def dos_aguas(k, x0, z0, x1, z1, y, alto, vuelo=0.4, capa="chapa_ox", tin=B, eje="z"):
    """Tejado a dos aguas con la cumbrera a lo largo de z (o de x)"""
    if eje == "x":
        with k.en((x0 + x1) / 2, 0, (z0 + z1) / 2, pi / 2): w, d = x1 - x0, z1 - z0; return dos_aguas(k, -d / 2, -w / 2, d / 2, w / 2, y, alto, vuelo, capa, tin)
    m = (x0 + x1) / 2; f = vuelo; ca = alto * f / (m - x0)
    k.chapa((x0 - f, y - ca, z1 + f), (x0 - f, y - ca, z0 - f), (m, y + alto, z0 - f), (m, y + alto, z1 + f), capa, tin); k.chapa((x1 + f, y - ca, z0 - f), (x1 + f, y - ca, z1 + f), (m, y + alto, z1 + f), (m, y + alto, z0 - f), capa, tin)
    k.cil((m, y + alto + 0.02, z0 - f), (m, y + alto + 0.02, z1 + f), 0.09, n=8, capa="metal", tin=(0.5, 0.45, 0.42)); k.choque(m, y + 0.1, (z0 + z1) / 2, x1 - x0, alto * 0.6, z1 - z0)


def hastial(k, x0, x1, z, y, alto, gr, capa, tin=B, dentro=None, tind=None):
    m = (x0 + x1) / 2
    for sg, c, t in ((1, capa, tin), (-1, dentro or capa, tind or tin)):
        zz = z + sg * gr / 2; P = [(x0, y, zz), (x1, y, zz), (m, y + alto, zz), ((x0 + m) / 2, y + alto / 2, zz), ((x1 + m) / 2, y + alto / 2, zz), (m, y, zz)]; e = 2.6 if capa != "chapa" else 1.5
        k.pon(P, np.tile([0, 0, sg], (6, 1)), [[a / e * sg, -b / e] for a, b, _ in P], [(0, 5, 3), (5, 2, 3), (5, 1, 4), (5, 4, 2)], c, t)


def poste(k, x, z, h, r=0.07, capa="metal", tin=(0.45, 0.42, 0.40), n=8): k.cil((x, 0, z), (x, h, z), r, n=n, capa=capa, tin=tin); k.choque(x, 0, z, r * 2, h, r * 2)


def escombros(k, x, z, R, n, capa="adobe", tin=B):
    for _ in range(n):
        a = k.r.uniform(0, 6.28); d = R * k.r.random() ** 0.6; s = k.r.uniform(0.12, 0.42); k.caja(x + d * np.cos(a), -0.05, z + d * np.sin(a), s * 1.3, s * 0.7, s, capa, [c * k.r.uniform(0.8, 1.05) for c in tin], a=k.r.uniform(0, 3), sol=False, paso=3)


def viga(k, a, b, l=0.14, capa="madera", tin=(1.0, 0.9, 0.8)):
    a, b = np.array(a, float), np.array(b, float); e = b - a; n = np.linalg.norm(e); z = e / n; x = np.cross([0, 1.0, 0] if abs(z[1]) < 0.95 else [1.0, 0, 0], z); x /= np.linalg.norm(x); y = np.cross(z, x)
    with k.en(*a, R=np.stack([x, y, z], 1)):
        for o, u, v in (((-l / 2, -l / 2, n), (l, 0, 0), (0, l, 0)), ((l / 2, -l / 2, 0), (-l, 0, 0), (0, l, 0)), ((l / 2, -l / 2, n), (0, 0, -n), (0, l, 0)), ((-l / 2, -l / 2, 0), (0, 0, n), (0, l, 0)), ((-l / 2, l / 2, n), (l, 0, 0), (0, 0, -n)), ((-l / 2, -l / 2, 0), (l, 0, 0), (0, 0, n))): k.rect(o, u, v, capa, tin, paso=2.0)


def palmera(k, x, z, h=6.5, a=0.0):
    p = [np.array([x + 0.10 * h * np.sin(a) * (t ** 1.7), h * t, z + 0.10 * h * np.cos(a) * (t ** 1.7)]) for t in np.linspace(0, 1, 9)]
    for i, (q, w) in enumerate(zip(p[:-1], p[1:])): k.cil(q, w + [0, 0.02, 0], 0.17 - i * 0.006, 0.20 - i * 0.006, 8, "madera", (0.9, 0.8, 0.68), tapas=(False, True))
    c = p[-1]; k.choque(x, 0, z, 0.4, 3, 0.4)
    for j in range(15):
        f = j * 2.399; el = 0.55 - 0.085 * j + k.r.uniform(-0.1, 0.1); L_ = k.r.uniform(2.1, 2.8); q = [c + np.array([np.sin(f) * L_ * t * np.cos(el * 0.6), L_ * (np.sin(el) * t - 0.62 * t * t), np.cos(f) * L_ * t * np.cos(el * 0.6)]) for t in np.linspace(0, 1, 6)]; la = np.array([np.cos(f), 0, -np.sin(f)])
        for i in range(5):
            w0, w1 = 0.42 * np.sin(pi * (0.12 + 0.88 * i / 5)) ** 0.7, 0.42 * np.sin(pi * (0.12 + 0.88 * (i + 1) / 5)) ** 0.7 if i < 4 else 0.02
            for sg in (-1, 1):
                a0, b0 = q[i], q[i + 1]; a1, b1 = a0 + la * w0 * sg - [0, w0 * 0.45, 0], b0 + la * w1 * sg - [0, w1 * 0.45, 0]; P = np.array([a0, b0, b1, a1]); n = np.cross(b0 - a0, a1 - a0) * sg; n /= max(1e-6, np.linalg.norm(n)); n = n if n[1] > 0 else -n
                for s_ in (1, -1): k.pon(P, np.tile(n * s_ * 0.6 + [0, 0.4 * 1, 0], (4, 1)), [[0, i * .4], [0, i * .4 + .4], [.4, i * .4 + .4], [.4, i * .4]], [(0, 1, 2), (0, 2, 3)] if False else ([(0, 1, 2), (0, 2, 3)]), "paja", (0.50, 0.66, 0.30) if j < 11 else (0.85, 0.70, 0.42))
    for j in range(5): k.bola(c + [np.sin(j * 1.25) * 0.24, -0.22, np.cos(j * 1.25) * 0.24], 0.11, "madera", (1.0, 0.55, 0.25), n=6, m=4)


def valla(k, x0, z0, x1, z1, h=1.9, cae=0.0):
    l = np.hypot(x1 - x0, z1 - z0); n = max(1, int(l / 2.6)); q = [(x0 + (x1 - x0) * i / n, z0 + (z1 - z0) * i / n) for i in range(n + 1)]
    for x, z in q: k.cil((x, 0, z), (x + k.r.uniform(-1, 1) * cae, h, z + k.r.uniform(-1, 1) * cae), 0.035, n=5, tin=(0.5, 0.48, 0.45), sol=True)
    for y in (0.35, 0.8, 1.25, 1.7):
        for a, b in zip(q[:-1], q[1:]): k.cil((a[0], y, a[1]), (b[0], y, b[1]), 0.008, n=4, tin=(0.35, 0.33, 0.32), tapas=(False, False))


# ------------------------------------------------------------------

def gasolinera():
    k = K(11); ro, cr = tinte("b8301f"), tinte("e9dfc6")
    k.losa(-11, -8, 11, 13, 0.06, 0.3, "cemento", (0.92, 0.88, 0.82), paso=1.0, sol=False)
    # la tienda
    cuarto(k, -7.5, -7.5, 3.0, -1.5, 3.5, 0.28, "yeso", "yeso", cr, (0.88, 0.93, 0.86), f=[(0.9, 4.6, 0.95, 2.45), (5.6, 6.7, 0.06, 2.3), (7.5, 9.7, 0.95, 2.45)], i=[(1.6, 3.2, 1.1, 2.2)], t=[(1.2, 2.3, 0.06, 2.2)])
    k.losa(-7.3, -7.3, 2.8, -1.7, 0.10, 0.05, "baldosa", paso=1.0, sol=False); k.losa(-7.9, -7.9, 3.4, -0.6, 3.62, 0.22, "hormigon", (0.95, 0.93, 0.9), paso=1.2)
    k.caja(-2.25, 3.4, -0.62, 11.3, 0.42, 0.06, "metal", ro, sol=False); k.caja(-2.25, 0.0, -1.47, 10.5, 0.5, 0.05, "metal", ro, sol=False) if False else None
    with k.en(-6.6, 0.95, -1.64): k.ventana(3.7, 1.5, 3, 1, (0.65, 0.16, 0.12))
    with k.en(0.0, 0.95, -1.64): k.ventana(2.2, 1.5, 2, 1, (0.65, 0.16, 0.12), roto=True)
    with k.en(-1.9, 0.06, -1.62): k.puerta(1.1, 2.22, ro, abre=1.9)
    k.letrero("GASOLINA", 6.4, 0.95, -2.25, 4.25, -0.9, emite=0.35)
    for x in (-5, 0.5): viga(k, (x, 3.6, -1.0), (x, 4.2, -1.0), 0.08, "metal", (0.4, 0.4, 0.4))
    k.caja(-4.6, 0.10, -4.2, 3.0, 1.0, 0.65, "madera", (1.4, 1.1, 0.9)); k.caja(-4.6, 1.10, -4.2, 3.1, 0.05, 0.75, "metal", (0.75, 0.74, 0.70), sol=False); k.servicio("tienda", -4.6, 1.2, -3.8)
    k.caja(-5.4, 1.15, -4.2, 0.42, 0.26, 0.4, "metal", (0.45, 0.5, 0.46), sol=False); k.papel("teclado", 0.32, 0.22, -5.4, 1.42, -4.12, 0) if False else None; k.papel("teclado", 0.34, 0.2, -5.4, 1.28, -3.99)
    k.estante(-4.8, -7.0, 3.6, 2.2, 0.42, 5, botin=1); k.estante(-0.6, -4.6, 2.2, 1.5, 0.5, 3, a=pi / 2, botin=1); k.estante(0.9, -7.0, 2.2, 2.0, 0.42, 4, botin=1); k.nevera(2.35, -5.2, -pi / 2)
    k.papel("calendario", 0.4, 0.8, -7.2, 1.75, -6.3, pi / 2); k.papel("cartel1", 0.6, 1.2, 2.70, 1.75, -2.7, -pi / 2); k.papel("mapa", 0.7, 1.4, -2.3, 1.7, -7.2); k.papel("reloj", 0.42, 0.42, -4.8, 2.75, -7.2)
    k.lampara(-4.6, 2.85, -3.6, 1.6); k.lampara(0.6, 2.85, -4.2, 1.6); k.silla(-3.6, -5.6, 2.6)
    # la marquesina, con dos surtidores
    for x in (-4.2, 4.2): k.caja(x, 0.06, 6.0, 0.32, 4.5, 0.32, "metal", cr)
    k.losa(-7.2, 2.6, 7.2, 9.4, 4.95, 0.42, "metal", (0.92, 0.88, 0.80), paso=1.3, capaA="metal", tinA=(0.85, 0.83, 0.78))
    for z, sg in ((9.42, 0), (2.58, pi)): k.caja(0, 4.50, z, 14.5, 0.48, 0.05, "metal", ro, sol=False)
    for x in (-7.22, 7.22): k.caja(x, 4.50, 6.0, 0.05, 0.48, 6.9, "metal", ro, sol=False)
    k.letrero("GASOLINA", 4.6, 0.46, 0, 4.74, 9.47, emite=0.3); k.caja(0, 0.06, 6.0, 10.4, 0.16, 1.1, "cemento", (1.0, 0.98, 0.92))
    k.surtidor(-2.0, 6.0); k.surtidor(2.0, 6.0); k.lampara(-3.0, 4.5, 6.0, 2.6, "tubo"); k.lampara(3.0, 4.5, 6.0, 2.6, "tubo"); k.barril(4.95, 6.0, 0.22, (0.24, 0.42, 0.30)); k.caja(-4.85, 0.22, 6.0, 0.4, 0.9, 0.4, "metal", (0.2, 0.35, 0.5))
    # el depósito, el palo de la carretera y trastos
    with k.en(7.4, 0, -4.4, pi / 2):
        for x in (-1.6, 1.6): k.caja(x, 0, 0, 0.35, 0.9, 1.9, "hormigon")
        k.cil((-2.9, 1.95, 0), (2.9, 1.95, 0), 1.15, n=20, capa="metal", tin=(0.86, 0.84, 0.78), partes=5); k.choque(0, 0.8, 0, 5.8, 2.3, 2.3)
        for x in (-2.0, 0, 2.0): k.cil((x - 0.05, 1.95, 0), (x + 0.05, 1.95, 0), 1.18, n=20, tin=(0.5, 0.2, 0.15), tapas=(False, False))
        k.letrero("PELIGRO", 1.5, 0.45, 0, 1.95, 1.19); k.tubo([(2.4, 0.85, 0.3), (2.4, 0.3, 0.3), (2.4, 0.3, 3.2)], 0.05, tin=(0.5, 0.45, 0.4))
    poste(k, 9.0, 11.6, 7.2, 0.11, tin=(0.8, 0.78, 0.72)); k.letrero("GASOLINA", 3.6, 0.85, 9.0, 6.7, 11.6, pi / 2, dos=True, gr=0.18, emite=0.4); k.letrero("ACEITE", 2.0, 0.5, 9.0, 5.9, 11.6, pi / 2, dos=True, gr=0.12)
    k.pila(4.4, -2.4, 5); k.pila(5.1, -2.9, 3); k.rueda(4.0, -1.6, 0.06, tumbada=True); k.barril(4.2, -6.3); k.barril(4.9, -6.6, tin=(0.2, 0.35, 0.5)); k.barril(4.5, -5.6, tumbado=True, a=0.6, capa="oxido", tin=(1, 1, 1))
    k.cajon(-9.4, -3.0, 0.06); k.cajon(-9.3, -3.1, 0.70, 0.6, 0.4); k.mete(-9.3, 1.18, -3.1); k.cajon(-9.5, -4.4, 0.06, 0.7, 0.2); k.mete(-8.9, 0.06, 2.0, 1)
    return k


def surtidor():
    k = K(12); k.losa(-6, -4.5, 6, 6.5, 0.05, 0.3, "cemento", (0.88, 0.80, 0.70), paso=1.1, sol=False); az = tinte("5d8a8c")
    cuarto(k, -4.6, -4, 0.2, 0.0, 2.8, 0.14, "tabla", "tabla", az, (0.8, 0.75, 0.68), f=[(0.7, 1.9, 1.0, 2.0), (3.0, 4.0, 0.05, 2.15)], i=[(1.2, 2.4, 1.0, 1.9)], canto="tabla")
    k.chapa((-5.0, 2.75, 1.7), (0.6, 2.75, 1.7), (0.6, 3.35, -4.4), (-5.0, 3.35, -4.4), "chapa_ox"); k.choque(-2.2, 2.9, -2, 5.6, 0.3, 4)
    for x in (-4.8, -2.2, 0.4): viga(k, (x, 0, 1.5), (x, 2.8, 1.5), 0.12, "tabla", (0.75, 0.62, 0.5)); k.choque(x, 0, 1.5, 0.12, 2.8, 0.12)
    k.losa(-4.5, -3.9, 0.1, 1.6, 0.18, 0.18, "tabla", (0.85, 0.75, 0.62)); k.letrero("ÚLTIMA GASOLINA", 4.4, 0.62, -2.2, 3.05, 1.75)
    with k.en(-3.9, 1.0, -0.06): k.ventana(1.2, 1.0, 2, 2, (0.8, 0.78, 0.7), roto=True)
    with k.en(-1.6, 0.18, -0.05): k.puerta(1.0, 2.0, (0.75, 0.35, 0.22), 1.7)
    k.surtidor(3.0, 1.2, 0, tinte("2f6f6a")); k.caja(3.0, 0, 1.2, 1.5, 0.10, 1.1, "cemento", sol=False)
    k.mesa(-3.2, -2.6, 1.6, 0.9, 0.6); k.servicio("tienda", -3.2, 1.0, -2.2); k.estante(-1.0, -3.6, 1.8, 1.9, 0.4, 4, botin=1); k.bote(-3.6, -2.6, 0.9); k.bote(-3.0, -2.5, 0.9); k.lampara(-2.2, 2.2, -1.8, 1.5); k.papel("cartel2", 0.55, 1.1, -4.43, 1.6, -2.9, pi / 2); k.papel("calendario", 0.35, 0.7, 0.02, 1.6, -1.2, -pi / 2)
    k.silla(-3.6, 1.0, 0.3); k.barril(1.2, -0.8); k.barril(1.9, -0.9, tin=(0.7, 0.55, 0.2)); k.pila(4.9, -1.6, 4); k.cajon(3.9, -3.2, 0.05, 0.7, 0.3); k.mete(3.9, 0.62, -3.2); k.mete(5.0, 0.05, 3.6, 1)
    with k.en(1.4, 0, -3.0, 0.2):
        for x in (-0.6, 0.6):
            for z in (-0.6, 0.6): viga(k, (x, 0, z), (x * 0.8, 2.6, z * 0.8), 0.09, "tabla")
        k.cil((0, 2.65, 0), (0, 3.95, 0), 0.75, n=16, capa="chapa", tin=(0.9, 0.9, 0.95)); k.cil((0, 3.95, 0), (0, 4.3, 0), 0.8, 0.05, 16, "chapa_ox", tapas=(False, False)); k.choque(0, 0, 0, 1.3, 4, 1.3); k.letrero("AGUA", 0.8, 0.34, 0, 3.3, 0.80); k.servicio("agua", 0, 1.0, 1.0)
    return k


def taller():
    k = K(13); gr = 0.10; W, D, H = 6.5, 5.5, 4.2; az = (0.82, 0.88, 0.92)
    k.losa(-8.5, -7, 8.5, 9.5, 0.05, 0.3, "cemento", (0.80, 0.78, 0.76), paso=1.0, sol=False)
    cuarto(k, -W, -D, W, D, H, gr, "chapa_ox", "chapa", B, (0.75, 0.76, 0.78), f=[(3.0, 10.0, 0.05, 3.7)], i=[(1.6, 4.0, 1.5, 2.6), (6.6, 9.0, 1.5, 2.6)], d=[(2.0, 4.4, 1.5, 2.6)], t=[(9.6, 10.7, 0.05, 2.2)], canto="metal")
    for z in (D - 0.05, -D + 0.05): hastial(k, -W, W, z, H, 1.9, gr, "chapa_ox", B, "chapa", (0.75, 0.76, 0.78))
    dos_aguas(k, -W, -D, W, D, H, 1.9, 0.5, "chapa_ox")
    for z in np.linspace(-D + 0.2, D - 0.3, 5):          # cerchas
        for sg in (-1, 1): viga(k, (sg * (W - 0.12), 0, z), (sg * (W - 0.12), H, z), 0.14, "metal", (0.35, 0.40, 0.42)); viga(k, (sg * W, H, z), (0, H + 1.8, z), 0.10, "metal", (0.35, 0.40, 0.42)); k.choque(sg * (W - 0.12), 0, z, 0.2, H, 0.2)
        viga(k, (-W, H, z), (W, H, z), 0.10, "metal", (0.35, 0.40, 0.42))
        for x in (-3.2, 0, 3.2): viga(k, (x, H, z), (x, H + 1.8 * (1 - abs(x) / W), z), 0.06, "metal", (0.35, 0.40, 0.42))
    for x in (-W - 0.0, -W): pass
    for z0, sx in ((-D + 1.6 + 0.1, -1), (-D + 6.7, -1), (D - 2.0 - 2.5, 1)):
        with k.en(sx * (W - 0.05), 1.5, z0 if sx < 0 else z0 + 2.4, pi / 2 * (1 if sx > 0 else 1)): k.ventana(2.4, 1.1, 4, 2, (0.3, 0.35, 0.36), roto=True)
    # el portón corredero, abierto a un lado
    k.caja(-W + 1.35, 0.06, D + 0.14, 3.2, 3.75, 0.06, "chapa", (0.35, 0.50, 0.66)); k.caja(0, 3.85, D + 0.16, 12.6, 0.10, 0.10, "metal", (0.3, 0.3, 0.3), sol=False)
    k.letrero("TALLER", 5.2, 1.0, 0, 4.9, D + 0.12, emite=0.25)
    # elevador de dos columnas en el centro: aquí se mete el coche
    for sx in (-1, 1): k.caja(sx * 1.75, 0.05, -0.6, 0.34, 3.0, 0.42, "metal", (0.80, 0.55, 0.12)); viga(k, (sx * 1.6, 0.22, -0.6), (sx * 0.75, 0.22, 0.7), 0.10, "metal", (0.80, 0.55, 0.12)); viga(k, (sx * 1.6, 0.22, -0.6), (sx * 0.75, 0.22, -1.9), 0.10, "metal", (0.80, 0.55, 0.12))
    k.caja(0, 3.05, -0.6, 3.84, 0.22, 0.36, "metal", (0.80, 0.55, 0.12), sol=False)
    k.banco(-2.6, -D + 0.6, 4.4, botin=2); k.servicio("taller", -2.6, 1.0, -D + 1.2); k.banco(-W + 0.65, 1.6, 2.4, pi / 2, botin=1)
    # grúa de motores con un motor colgado
    with k.en(4.3, 0.05, -1.2, -0.5):
        for sg in (-1, 1): viga(k, (sg * 0.45, 0.08, -0.7), (sg * 0.45, 0.08, 1.0), 0.08, "metal", (0.72, 0.16, 0.12))
        viga(k, (0, 0.05, -0.6), (0, 1.9, -0.6), 0.10, "metal", (0.72, 0.16, 0.12)); viga(k, (0, 1.75, -0.7), (0, 2.25, 0.9), 0.09, "metal", (0.72, 0.16, 0.12)); k.cil((0, 2.2, 0.85), (0, 1.35, 0.85), 0.012, n=4); k.caja(0, 0.85, 0.85, 0.42, 0.42, 0.6, "oxido", (0.7, 0.75, 0.8)); k.caja(0, 1.27, 0.85, 0.36, 0.12, 0.56, "metal", (0.5, 0.5, 0.52), sol=False); k.choque(0, 0, 0.2, 0.9, 1.6, 1.8)
    # rincón de la oficina
    k.mesa(4.9, -4.2, 1.8, 0.78, 0.8); k.servicio("tienda", 4.4, 0.9, -3.6); k.silla(5.0, -4.95, 0.2); k.papel("tele", 0.4, 0.4, 5.4, 1.0, -4.15, -0.3); k.caja(5.4, 0.78, -4.38, 0.46, 0.44, 0.4, "metal", (0.3, 0.3, 0.3), a=-0.3, sol=False); k.papel("calendario", 0.4, 0.8, 4.3, 1.8, -D + 0.12); k.papel("cartel2", 0.6, 1.2, W - 0.09, 1.9, 3.7, -pi / 2); k.papel("cartel1", 0.6, 1.2, W - 0.09, 1.9, 2.9, -pi / 2); k.papel("reloj", 0.45, 0.45, 1.2, 2.9, -D + 0.12)
    k.estante(1.4, -D + 0.45, 2.2, 2.2, 0.5, 5, botin=1); k.estante(W - 0.5, 0.6, 2.4, 2.2, 0.5, 5, a=-pi / 2, botin=1)
    for i, (x, z, n) in enumerate(((5.6, 4.6, 6), (4.9, 4.9, 5), (-5.7, 4.5, 6), (-7.4, 3.0, 5), (-7.5, 2.2, 3))): k.pila(x, z, n)
    k.barril(-5.9, -1.4, tin=(0.18, 0.35, 0.5)); k.barril(-5.8, -2.1); k.barril(7.2, -2.0); k.barril(7.3, -2.8, tin=(0.7, 0.55, 0.15)); k.barril(7.5, -1.2, tumbado=True, a=1.2, capa="oxido", tin=B); k.pale(7.3, 1.2); k.cajon(7.3, 1.2, 0.14, 0.7, 0.1); k.mete(7.3, 0.72, 1.2); k.mete(-7.3, 0.05, 6.4, 1)
    for x in (-3.4, 0, 3.4): k.lampara(x, 3.75, -1.0, 1.9)
    k.lampara(0, 3.5, D + 0.9, 1.6)
    with k.en(-7.7, 0, -3.0, 0.3):          # medio coche en los huesos
        k.caja(0, 0.45, 0, 1.6, 0.55, 3.4, "oxido", (1.0, 0.95, 0.9)); k.caja(0, 1.0, -0.3, 1.45, 0.5, 1.6, "oxido", (0.9, 0.85, 0.8), sol=False); k.rueda(0.3, 2.2, 0, a=0.4)
    poste(k, 7.8, 8.6, 6.0, 0.1); k.letrero("TALLER", 3.0, 0.7, 7.8, 5.5, 8.6, pi / 2, dos=True, gr=0.14, emite=0.3)
    return k


def casa():
    k = K(14); ti = (1.0, 0.97, 0.92)
    k.losa(-9, -6.5, 10, 7.5, 0.04, 0.3, "cemento", (0.95, 0.82, 0.66), paso=1.1, sol=False)
    cuarto(k, -8, -5.5, 1.5, 1.0, 3.1, 0.40, "yeso", "yeso", ti, (0.92, 0.95, 0.88), f=[(1.2, 2.5, 1.0, 2.1), (4.2, 5.3, 0.05, 2.2), (7.0, 8.3, 1.0, 2.1)], i=[(2.4, 3.8, 1.0, 2.1)], d=[(1.0, 2.1, 0.05, 2.15)], zocalo=(0.7, (0.45, 0.62, 0.70)))
    k.muro(-2.0, 0.6, -2.0, -5.1, 3.1, 0.2, "yeso", "yeso", (0.92, 0.95, 0.88), huecos=[(3.2, 4.2, 0.05, 2.1)]); k.losa(-7.7, -5.2, 1.2, 0.7, 0.10, 0.1, "baldosa", (1.0, 0.9, 0.8), paso=1.0)
    k.losa(-8.3, -5.8, 1.8, 1.3, 3.36, 0.28, "adobe", (0.95, 0.9, 0.85), capaA="tabla", tinA=(0.7, 0.58, 0.46))
    for x in np.arange(-7.4, 1.6, 0.9): viga(k, (x, 3.02, -5.3), (x, 3.02, 3.9), 0.13, "madera")
    k.chapa((-8.4, 2.95, 4.1), (1.9, 2.95, 4.1), (1.9, 3.12, 1.2), (-8.4, 3.12, 1.2), "chapa_ox"); k.choque(-3.2, 3.0, 2.6, 10, 0.2, 3)
    for x in (-8.0, -4.8, -1.6, 1.5): viga(k, (x, 0, 3.8), (x, 2.95, 3.8), 0.15, "madera"); k.choque(x, 0, 3.8, 0.16, 3, 0.16)
    for x, d in ((-6.8, 0), (-1.0, 0)):
        with k.en(x, 1.0, 0.82): k.ventana(1.3, 1.1, 2, 2, (0.40, 0.58, 0.68))
    with k.en(-7.82, 1.0, -2.7, -pi / 2 + pi): k.ventana(1.4, 1.1, 2, 2, (0.40, 0.58, 0.68))
    with k.en(-3.8, 0.05, 0.85): k.puerta(1.1, 2.15, (0.45, 0.66, 0.76), 1.5)
    # dormitorio y cocina
    k.cama(-6.9, -3.9, 0); k.papel("mapa", 0.8, 1.6, -4.6, 1.7, -5.08); k.mesa(-3.0, -4.6, 1.3, 0.76, 0.7, botin=1); k.silla(-3.2, -3.8, 2.9); k.estante(-7.3, -0.4, 1.6, 1.9, 0.4, 4, a=pi / 2, botin=1); k.papel("cartel2", 0.55, 1.1, -7.58, 1.7, -1.9, pi / 2) if False else None
    k.mesa(-0.6, -2.0, 1.5, 0.76, 0.9); k.nota(-0.6, 0.775, -1.9, 0) if False else None
    with k.en(-0.5, 0.768, -1.9, 0.3, R=np.array([[1, 0, 0], [0, 0, 1], [0, -1, 0]], float)): k.papel("nota", 0.22, 0.30, 0, 0, 0)
    k.notas.append([-0.5, 0.78, -1.9, 0.0]); k.silla(-0.6, -2.9, 0); k.silla(0.4, -1.8, -1.4); k.nevera(-1.4, -4.8); k.caja(0.3, 0.1, -4.8, 1.6, 0.85, 0.6, "metal", (0.80, 0.80, 0.76)); k.cil((0.0, 0.95, -4.8), (0.0, 0.96, -4.8), 0.13, n=10, tin=(0.15, 0.15, 0.15)); k.cil((0.0, 0.96, -4.8), (0.0, 1.14, -4.8), 0.12, 0.14, 10, tin=(0.75, 0.25, 0.15)); k.papel("calendario", 0.4, 0.8, 0.3, 1.8, -5.08); k.lampara(-0.5, 2.3, -2.2, 1.7); k.lampara(-5.0, 2.3, -2.2, 1.4); k.papel("tele", 0.5, 0.5, -2.35, 1.15, -0.4, pi) if False else None
    # cobertizo del coche
    k.chapa((2.4, 2.75, 4.6), (9.2, 2.75, 4.6), (9.2, 3.35, -4.6), (2.4, 3.35, -4.6), "chapa", (0.9, 0.86, 0.80)); k.choque(5.8, 3.0, 0, 6.8, 0.2, 9)
    for x in (2.6, 9.0):
        for z in (-4.4, 0, 4.4): viga(k, (x, 0, z), (x, 2.8 + (4.6 - z) * 0.065, z), 0.14, "madera"); k.choque(x, 0, z, 0.16, 3, 0.16)
    for x in (2.6, 9.0): viga(k, (x, 2.78, 4.4), (x, 3.32, -4.4), 0.12, "madera")
    k.muro(9.1, -4.5, 2.5, -4.5, 2.7, 0.12, "tabla", "tabla", (0.8, 0.7, 0.58)); k.banco(6.8, -4.0, 3.2, botin=2); k.lampara(5.8, 2.6, -1.8, 1.6); k.servicio("coche", 5.6, 0.1, 0.8)
    k.pila(3.1, -3.8, 4); k.barril(8.4, -2.6); k.barril(8.5, -1.9, tin=(0.2, 0.38, 0.5)); k.caja(3.2, 0.04, -2.4, 0.5, 0.62, 0.35, "metal", (0.7, 0.16, 0.12))
    with k.en(-9.6, 0, -2.5):
        k.caja(0, 0, 0, 1.6, 1.3, 1.6, "ladrillo"); k.cil((0, 1.3, 0), (0, 2.9, 0), 0.75, n=16, capa="metal", tin=(0.35, 0.42, 0.45)); k.letrero("AGUA", 0.8, 0.34, 0, 2.1, 0.8); k.servicio("agua", 0, 1.0, 1.2)
    k.silla(-6.0, 2.6, 0.2); k.silla(-5.0, 2.7, -0.3); k.caja(-5.5, 0, 2.5, 0.5, 0.45, 0.5, "tabla", (0.7, 0.6, 0.5)); k.bote(-5.5, 2.5, 0.45); k.mete(0.6, 0.05, 2.6, 1)
    palmera(k, -10.5, 4.8, 7.0, 0.6)
    return k


def torre_agua():
    k = K(15); k.losa(-5, -5, 5, 5.5, 0.04, 0.3, "cemento", (0.9, 0.82, 0.70), sol=False)
    H = 8.5
    for a in range(4):
        x, z = 2.6 * np.sign(np.cos(a * pi / 2 + 0.8)), 2.6 * np.sign(np.sin(a * pi / 2 + 0.8)); viga(k, (x, 0, z - 1.0), (x * 0.72, H, z * 0.72 - 1.0), 0.20, "oxido"); k.choque(x, 0, z - 1.0, 0.5, 3, 0.5); k.caja(x, 0, z - 1.0, 0.8, 0.3, 0.8, "hormigon")
        b = (a + 1) % 4; x1, z1 = 2.6 * np.sign(np.cos(b * pi / 2 + 0.8)), 2.6 * np.sign(np.sin(b * pi / 2 + 0.8))
        for y0, y1 in ((0.6, 3.2), (3.2, 5.8), (5.8, 8.2)):
            f0, f1 = 1 - 0.28 * y0 / H, 1 - 0.28 * y1 / H; viga(k, (x * f0, y0, z * f0 - 1), (x1 * f1, y1, z1 * f1 - 1), 0.07, "metal", (0.5, 0.42, 0.38)); viga(k, (x1 * f0, y0, z1 * f0 - 1), (x * f1, y1, z * f1 - 1), 0.07, "metal", (0.5, 0.42, 0.38)); viga(k, (x * f1, y1, z * f1 - 1), (x1 * f1, y1, z1 * f1 - 1), 0.09, "metal", (0.5, 0.42, 0.38))
    k.cil((0, H, -1), (0, H + 0.15, -1), 3.3, n=24, capa="tabla", tin=(0.8, 0.7, 0.6)); k.cil((0, H + 0.15, -1), (0, H + 3.6, -1), 2.6, n=26, capa="chapa", tin=(0.80, 0.82, 0.80), partes=4); k.cil((0, H + 3.6, -1), (0, H + 5.0, -1), 2.8, 0.15, 26, "chapa_ox", tapas=(True, True), partes=2)
    for y in (H + 0.5, H + 1.9, H + 3.3): k.cil((0, y - 0.05, -1), (0, y + 0.05, -1), 2.64, n=26, tin=(0.4, 0.3, 0.26), tapas=(False, False))
    k.letrero("AGUA", 3.0, 1.2, 0, H + 1.9, 1.75); k.cil((0, 0, -1), (0, H, -1), 0.14, n=10, tin=(0.55, 0.5, 0.45))
    for y in np.arange(0.4, H, 0.4): k.cil((2.0, y, 1.25), (2.45, y, 1.25), 0.018, n=5)
    for x in (2.0, 2.45): k.cil((x, 0, 1.25), (x, H + 1, 1.25), 0.025, n=5)
    k.caja(-0.5, 0.04, 1.3, 1.5, 0.75, 0.9, "hormigon"); k.tubo([(0, 0.6, -1), (0, 1.15, -1), (0, 1.15, 0.9), (0, 0.98, 0.9)], 0.05, tin=(0.5, 0.2, 0.15)); k.servicio("agua", 0, 1.0, 1.7); k.rect((-1.15, 0.72, 1.68), (1.3, 0, 0), (0, 0, -0.76), "cristal", (0.35, 0.6, 0.6), brillo=1.0)
    cuarto(k, -5.4, -4.6, -2.9, -1.4, 2.3, 0.12, "chapa_ox", "chapa", f=[(0.7, 1.7, 0.04, 2.0)]); k.chapa((-5.7, 2.25, -1.0), (-2.6, 2.25, -1.0), (-2.6, 2.6, -5.0), (-5.7, 2.6, -5.0), "chapa_ox"); k.estante(-4.2, -4.2, 1.8, 1.7, 0.4, 3, botin=2); k.caja(-5.0, 0, -2.6, 0.5, 0.8, 0.6, "metal", (0.25, 0.4, 0.32)); k.lampara(-4.1, 1.9, -2.8, 1.0); k.mete(-3.6, 0.04, 0.4, 1); k.barril(3.6, -3.4); k.barril(4.0, -2.6, tumbado=True, a=0.4, capa="oxido", tin=B); k.pila(4.2, 2.2, 3)
    return k


def _choza(k, w, d, h, sem, puerta=0.5, techo=0.3, capa="adobe"):
    r = np.random.default_rng(sem); f = [r.uniform(0.35, 1.0, 7) for _ in range(4)]
    def al(i, lo=0.9):
        def g(t): u = t * 6; j = min(5, int(u)); v = f[i][j] + (f[i][j + 1] - f[i][j]) * (u - j); return max(lo, h * min(1.0, v * 1.25))
        return g
    p = w * puerta; g = 0.45
    k.muro(-w / 2, d / 2 - g / 2, w / 2, d / 2 - g / 2, h, g, capa, capa, huecos=[(p - 0.55, p + 0.55, 0.0, 2.05)], alto=al(0, 2.3)); k.muro(w / 2 - g / 2, d / 2 - g, w / 2 - g / 2, -d / 2 + g, h, g, capa, capa, huecos=[(d * 0.35, d * 0.35 + 0.8, 1.1, 1.8)], alto=al(1))
    k.muro(w / 2, -d / 2 + g / 2, -w / 2, -d / 2 + g / 2, h, g, capa, capa, alto=al(2, 1.4)); k.muro(-w / 2 + g / 2, -d / 2 + g, -w / 2 + g / 2, d / 2 - g, h, g, capa, capa, huecos=[(d * 0.4, d * 0.4 + 0.7, 1.1, 1.8)], alto=al(3))
    k.losa(-w / 2 + g, -d / 2 + g, w / 2 - g, d / 2 - g, 0.05, 0.1, "cemento", (1.0, 0.84, 0.66), sol=False); viga(k, (p - w / 2 - 0.8, 2.1, d / 2 - g / 2), (p - w / 2 + 0.8, 2.1, d / 2 - g / 2), 0.16)
    if techo:
        for x in np.arange(-w / 2 + 0.6, w / 2, 0.75):
            if r.random() < 0.8: viga(k, (x, h - 0.12 - r.uniform(0, 0.1), -d / 2 + 0.1), (x + r.uniform(-0.1, 0.1), h - 0.12 if r.random() < 0.75 else 0.3, d / 2 - 0.1 if r.random() < 0.75 else 0), 0.13)
        k.rect((-w / 2 + 0.2, h + 0.03, 0.1), (w * techo * 1.4, 0, 0), (0, 0, -d / 2), "paja", (0.9, 0.85, 0.75), dos=True)
    escombros(k, 0, 0, w * 0.55, 9); escombros(k, w * 0.4, d * 0.4, 1.3, 5)


def ruina():
    k = K(16)
    with k.en(-5.5, 0, -3.0, 0.25): _choza(k, 6.4, 5.2, 3.0, 5); k.mete(-2.0, 0.05, -1.6, 0); k.cajon(1.9, -1.5, 0.05, 0.6, 0.3); k.mete(1.9, 0.54, -1.5)
    with k.en(4.8, 0, -4.6, -0.35): _choza(k, 5.6, 4.6, 2.9, 9, 0.35, 0.45); k.mesa(-1.0, -1.2, 1.2, 0.75, 0.6, botin=1); k.silla(0.9, -0.8, 1, tirada=True); k.barril(1.7, 1.0, 0.05, capa="oxido", tin=B)
    with k.en(5.4, 0, 3.6, 1.9): _choza(k, 5.0, 4.2, 2.7, 23, 0.6, 0.0); k.mete(0.6, 0.05, -1.2, 1)
    k.muro(-10, 3.5, -4.0, 5.0, 1.6, 0.4, "adobe", alto=lambda t: 0.5 + 1.1 * abs(np.sin(t * 5 + 1))); k.muro(-10.2, -6, -10.0, 3.4, 1.8, 0.4, "adobe", alto=lambda t: 0.6 + 1.1 * abs(np.sin(t * 7)))
    for x, h in ((-1.2, 3.3), (1.4, 2.2)): k.caja(x, 0, 1.4, 0.7, h, 0.7, "bloques", (1.0, 0.92, 0.82))
    k.cil((-0.1, 0, 6.0), (-0.1, 0.85, 6.0), 0.95, n=16, capa="bloques"); k.cil((-0.1, 0.85, 6.0), (-0.1, 0.86, 6.0), 0.72, n=16, capa="goma", tin=(0.15, 0.15, 0.15)); k.choque(-0.1, 0, 6.0, 1.8, 0.85, 1.8)
    escombros(k, 0, 0, 9, 26); palmera(k, -8.2, 6.6, 5.5, 2.0); k.nota(-3.7, 1.35, -5.0, 0.25) if False else None
    return k


def silo():
    k = K(17); k.losa(-10, -7, 9, 7, 0.04, 0.3, "cemento", (0.86, 0.80, 0.72), paso=1.2, sol=False)
    for i, x in enumerate((-6.4, -1.2, 4.0)):
        R, H = 2.35, 8.4
        with k.en(x, 0, -3.6):
            n = 28; ab = i == 1          # al de en medio se entra
            for j in range(n):
                a0, a1 = 2 * pi * j / n, 2 * pi * (j + 1) / n; am = (a0 + a1) / 2; p0, p1 = np.array([np.sin(a0), 0, np.cos(a0)]) * R, np.array([np.sin(a1), 0, np.cos(a1)]) * R; y0 = 2.25 if ab and (am < 0.24 or am > 2 * pi - 0.24) else 0.0
                k.rect(p0 + [0, y0, 0], p1 - p0, (0, H - y0, 0), "chapa" if i != 2 else "chapa_ox", (0.9, 0.9, 0.88), paso=2.1, dos=ab)
                if y0 == 0: k.en((p0[0] + p1[0]) / 2, 0, (p0[2] + p1[2]) / 2, am); k.choque(0, 0, 0, 0.55, H, 0.12); k.__exit__()
            k.cil((0, H, 0), (0, H + 1.7, 0), R + 0.12, 0.3, n, "chapa_ox", tapas=(False, True), partes=2)
            if ab: k.cil((0, H - 0.02, 0), (0, H + 1.6, 0), R, 0.28, n, "chapa", (0.5, 0.5, 0.5), tapas=(False, False)) if False else None
            for y in (2.1, 4.2, 6.3): k.cil((0, y - 0.04, 0), (0, y + 0.04, 0), R + 0.04, n=n, tin=(0.5, 0.48, 0.45), tapas=(False, False))
            for sg in (-1, 1): k.cil((sg * 0.2 + R * 0.72, 0, R * 0.75), (sg * 0.2 + R * 0.72, H + 0.5, R * 0.75), 0.02, n=4)
            for y in np.arange(0.4, H, 0.42): k.cil((R * 0.72 - 0.2, y, R * 0.75), (R * 0.72 + 0.2, y, R * 0.75), 0.014, n=4)
            if ab: k.bola((-0.5, -0.4, -0.9), (1.7, 1.5, 1.2), "paja", (1.0, 0.85, 0.5), n=14, m=7, corte=0.5); k.choque(-0.5, 0, -1.2, 2.0, 0.8, 1.2); k.mete(1.1, 0.04, -0.6, 1); k.mete(0.9, 0.04, 0.9, 0); k.luces.append([*k.w([0, 3.4, 0]), 1.6]); k.lampara(0, 3.4, 0, 0.6)
    viga(k, (-6.4, 10.4, -3.6), (6.6, 10.4, -3.6), 0.5, "metal", (0.55, 0.5, 0.46)); viga(k, (6.4, 0, -3.6), (6.4, 10.4, -3.6), 0.6, "metal", (0.6, 0.55, 0.5)); k.choque(6.4, 0, -3.6, 0.6, 10, 0.6)
    cuarto(k, 1.0, 0.8, 7.6, 5.4, 3.0, 0.2, "ladrillo", "yeso", (1, 1, 1), (0.8, 0.86, 0.8), i=[(1.6, 3.4, 0.04, 2.5)], f=[(1.0, 2.6, 1.2, 2.1), (4.0, 5.6, 1.2, 2.1)], d=[(1.4, 2.8, 1.2, 2.1)]); dos_aguas(k, 1.0, 0.8, 7.6, 5.4, 3.0, 1.3, 0.35, "chapa_ox", eje="x")
    for x in (1.1, 7.5):
        with k.en(x, 0, 3.1, pi / 2): hastial(k, -2.3, 2.3, 0, 3.0, 1.3, 0.2, "ladrillo", B, "yeso", (0.8, 0.86, 0.8))
    for x in (2.0, 5.0):
        with k.en(x, 1.2, 5.3): k.ventana(1.6, 0.9, 3, 1, (0.35, 0.4, 0.4), roto=True)
    k.estante(4.5, 1.25, 2.4, 2.0, 0.45, 4, botin=1); k.mesa(6.6, 3.8, 1.5, 0.78, 0.7, a=pi / 2, botin=1); k.papel("cartel1", 0.6, 1.2, 2.6, 1.7, 1.02); k.lampara(4.4, 2.4, 3.1, 1.6)
    for x, z in ((2.2, 1.6), (2.9, 1.5), (2.5, 2.1)): k.bola((x, 0.16, z), (0.36, 0.17, 0.25), "lona", (1.0, 0.9, 0.7), n=9, m=6)
    k.bola((2.5, 0.46, 1.7), (0.36, 0.17, 0.25), "lona", (1.0, 0.9, 0.7), n=9, m=6); k.pale(-4.0, 3.2, a=0.3); k.cajon(-4.0, 3.2, 0.14, 0.8, 0.3); k.mete(-4.0, 0.80, 3.2); k.barril(-7.6, 1.4); k.barril(-7.0, 1.2, capa="oxido", tin=B); k.pila(-8.6, 4.0, 4); valla(k, -9.6, 6.6, -1.5, 6.6)
    return k


def caravana():
    k = K(18); az, cr = tinte("6fa3a0"), tinte("efe6d0")
    with k.en(-1.6, 0, -1.8):
        W, H, D, y0 = 5.4, 2.0, 2.3, 0.55
        k.losa(-W / 2, -D / 2, W / 2, D / 2, y0, 0.12, "tabla", (0.7, 0.6, 0.5)); k.choque(0, 0.25, D / 2 + 0.22, 0.9, 0.12, 0.4); k.caja(0.35, 0.12, D / 2 + 0.25, 0.8, 0.16, 0.35, "metal", (0.5, 0.5, 0.5))
        with k.en(0, y0, 0):
            cuarto(k, -W / 2, -D / 2, W / 2, D / 2, H, 0.07, "metal", "tabla", cr, (0.95, 0.9, 0.78), f=[(0.7, 1.9, 0.85, 1.5), (2.65, 3.45, 0.0, 1.85), (4.0, 5.0, 0.85, 1.5)], t=[(1.2, 3.0, 0.85, 1.5)], canto="metal")
            for z, sg in ((D / 2 + 0.006, 1), (-D / 2 - 0.006, -1)):
                for a, b in ((-W / 2, -0.07), (0.77, W / 2)) if sg > 0 else ((-W / 2, W / 2),): k.rect((a if sg > 0 else b, 0.25, z), ((b - a) * sg, 0, 0), (0, 0.5, 0), "metal", az)
            n = 7
            for i in range(n):          # techo redondo
                a0, a1 = pi * i / n, pi * (i + 1) / n; p = lambda a: (-np.cos(a) * D / 2 * 1.0, H + np.sin(a) * 0.32)
                (za, ya), (zb, yb) = p(a0), p(a1); k.rect((W / 2, ya, za), (-W, 0, 0), (0, yb - ya, zb - za), "metal", cr, dos=True)
            for sx in (-1, 1):
                P = [(sx * W / 2, H, 0)] + [(sx * W / 2, H + np.sin(pi * i / n) * 0.32, -np.cos(pi * i / n) * D / 2) for i in range(n + 1)]
                for s_ in (1, -1): k.pon(P, np.tile([sx * s_, 0, 0], (n + 2, 1)), [[q[2] / 1.8, -q[1] / 1.8] for q in P], [(0, i + 1, i + 2) for i in range(n)], "metal", cr)
            k.choque(0, H, 0, W, 0.3, D)
            with k.en(-W / 2 + 0.7, 0.85, D / 2 - 0.05): k.ventana(1.2, 0.65, 2, 1, (0.7, 0.7, 0.7))
            with k.en(-W / 2 + 4.0, 0.85, D / 2 - 0.05): k.ventana(1.0, 0.65, 1, 1, (0.7, 0.7, 0.7), roto=True)
            with k.en(-W / 2 + 2.65, 0.0, D / 2): k.puerta(0.8, 1.83, cr, 2.5, "metal")
            k.caja(-W / 2 + 0.55, 0, -0.1, 0.9, 0.42, 1.9, "lona", (0.75, 0.35, 0.25)); k.caja(1.2, 0, -D / 2 + 0.32, 1.9, 0.82, 0.5, "madera", (1.5, 1.2, 1.0)); k.mete(0.8, 0.82, -D / 2 + 0.32); k.papel("cartel2", 0.4, 0.8, W / 2 - 0.05, 1.3, -0.2, -pi / 2); k.lampara(0.2, 1.75, -0.2, 0.9); k.mete(-W / 2 + 0.55, 0.42, -0.4); k.papel("calendario", 0.3, 0.6, -0.4, 1.3, -D / 2 + 0.05)
        for x in (-0.5, 0.5):
            k.rueda(x, D / 2 - 0.12, 0, 0.32, False)
        viga(k, (W / 2, 0.42, 0), (W / 2 + 1.3, 0.42, 0), 0.09, "metal", (0.3, 0.3, 0.3)); k.cil((W / 2 + 1.2, 0, 0), (W / 2 + 1.2, 0.42, 0), 0.04, n=6)
        # toldo a rayas
        for i in range(8): k.rect((-W / 2 + i * W / 8, 1.95, D / 2 + 2.5), (W / 8, 0, 0), (0, 0.6, -2.5), "lona", (1.15, 0.5, 0.35) if i % 2 else (1.3, 1.25, 1.1), dos=True)
        for x in (-W / 2 + 0.05, W / 2 - 0.05): k.cil((x, 0, D / 2 + 2.45), (x, 1.95, D / 2 + 2.45), 0.025, n=6, sol=True)
    k.silla(-3.0, 1.0, 2.6, (0.4, 0.55, 0.6)); k.silla(-1.0, 1.3, -2.6, (0.4, 0.55, 0.6)); k.mesa(-2.0, 0.3, 1.0, 0.6, 0.6, capa="tabla", tin=(0.8, 0.75, 0.7)); k.notas.append([-2.0, 0.62, 0.3, 0.0])
    with k.en(-2.0, 0.606, 0.35, 0.4, R=np.array([[1, 0, 0], [0, 0, 1], [0, -1, 0]], float)): k.papel("nota", 0.22, 0.30, 0, 0, 0)
    with k.en(3.4, 0, 3.0):          # la hoguera
        for i in range(9): a = i * 0.7; k.bola((np.sin(a) * 0.55, 0.06, np.cos(a) * 0.55), (0.16, 0.12, 0.13), "hormigon", (0.7, 0.68, 0.66), n=7, m=5)
        for i in range(4): a = i * 0.8; viga(k, (np.sin(a) * 0.4, 0.05, np.cos(a) * 0.4), (-np.sin(a) * 0.2, 0.30, -np.cos(a) * 0.2), 0.09, "madera", (0.4, 0.35, 0.3))
        k.serv.append(["fuego", *k.w([0, 0.2, 0]), 0.0])
    k.cil((3.9, 0, -3.6), (3.9, 2.1, -3.6), 0.05, n=6, capa="madera", sol=True); k.cil((7.6, 0, -2.4), (7.6, 2.1, -2.4), 0.05, n=6, capa="madera", sol=True); k.cil((3.9, 2.0, -3.6), (7.6, 2.0, -2.4), 0.008, n=4)
    for t, c in ((0.2, (1.2, 1.15, 1.05)), (0.42, (0.5, 0.7, 0.85)), (0.66, (1.0, 0.45, 0.35))): p = np.array([3.9, 0, -3.6]) + t * np.array([3.7, 0, 1.2]); d = np.array([3.7, 0, 1.2]) / 3.89 * 0.7; k.rect(p + [0, 1.15, 0], d, (0, 0.85, 0), "lona", c, dos=True)
    k.pila(-5.6, 0.8, 3); k.barril(4.6, -0.6, tin=(0.7, 0.5, 0.15)); k.cajon(5.6, 0.4, 0, 0.6, 0.5); k.mete(5.6, 0.49, 0.4); k.mete(-5.4, 0.04, 2.6, 1)
    return k


def vuelco():
    k = K(19); ro = tinte("3c6e8f")
    with k.en(-0.5, 0, -1.0, 0.5):          # caja del camión tumbada de lado: se entra por detrás
        W, H, D = 2.5, 2.4, 7.0          # tumbada: x = alto, y = ancho
        k.losa(-W / 2, -D / 2, W / 2, D / 2, 0.10, 0.1, "chapa", (0.7, 0.72, 0.72)); g = 0.07
        k.muro(W / 2 - g / 2, D / 2, W / 2 - g / 2, -D / 2, H, g, "chapa", "tabla", ro, (0.8, 0.7, 0.6)); k.muro(-W / 2 + g / 2, -D / 2, -W / 2 + g / 2, D / 2, H, g, "chapa", "tabla", ro, (0.8, 0.7, 0.6)); k.muro(W / 2, -D / 2 + g / 2, -W / 2, -D / 2 + g / 2, H, g, "chapa", "tabla", ro, (0.8, 0.7, 0.6)); k.losa(-W / 2, -D / 2, W / 2, D / 2, H + 0.05, 0.07, "chapa", ro)
        for z in np.linspace(-D / 2, D / 2, 8):
            for x in (-W / 2, W / 2): k.caja(x, 0.05, z, 0.12, H, 0.08, "metal", (0.6, 0.6, 0.6), sol=False, paso=3)
        with k.en(-W / 2, 0.1, D / 2, -1.9): k.caja(-0.0, 0, 1.2, 0.06, 2.3, 2.4, "chapa", ro)          # una puerta abierta
        with k.en(0, 0, 0): k.rect((-W / 2 + 0.0, 0.06, D / 2 + 2.2), (W, 0, 0), (0, 0.04, -2.2), "chapa", ro, dos=True)          # y la otra en el suelo
        for i, (x, z, l) in enumerate(((-0.6, -2.8, 0.8), (0.4, -2.6, 0.9), (-0.3, -1.6, 0.7), (0.7, -1.3, 0.6))): k.cajon(x, z, 0.10, l, i * 0.3)
        k.mete(0.4, 0.82, -2.6); k.mete(-0.3, 0.66, -1.6); k.mete(0.2, 0.10, 0.6, 1); k.luces.append([*k.w([0, 1.9, 0]), 0.9])
        # bajos y cabina
        for z in (-2.6, -1.4):
            for y in (0.45, 1.95): k.cil((-W / 2 - 0.75, y, z), (-W / 2 - 0.42, y, z), 0.48, n=16, capa="goma", tin=(0.7, 0.7, 0.7)); k.cil((-W / 2 - 0.78, y, z), (-W / 2 - 0.74, y, z), 0.24, n=12, tin=(0.7, 0.68, 0.65))
            k.cil((-W / 2 - 0.58, 0.3, z), (-W / 2 - 0.58, 2.1, z), 0.08, n=8, tin=(0.3, 0.28, 0.26))
        for y in (0.85, 1.55): viga(k, (-W / 2 - 0.25, y, D / 2 - 0.4), (-W / 2 - 0.25, y, -D / 2 - 2.4), 0.16, "metal", (0.28, 0.27, 0.26))
        with k.en(-0.2, 0, -D / 2 - 1.5):
            k.caja(0, 0.05, 0, 2.0, 2.3, 1.7, "metal", (0.85, 0.83, 0.78)); k.rect((1.0, 0.35, -0.5) if False else (0.7, 0.30, -0.856), (-0.9, 0, 0), (0, 1.8, 0), "cristal", B, brillo=1.0); k.rect((0.85, 0.3, 0.6), (0, 0, -1.0), (0, 0, 0.001), "cristal") if False else None
            k.rect((0.15, 2.356, 0.45), (0.75, 0, 0), (0, 0, -0.95), "cristal", B, brillo=1.0); k.cil((-0.7, 1.2, -0.7), (-1.05, 1.2, -0.7), 0.46, n=14, capa="goma", tin=(0.7, 0.7, 0.7)) if False else None
            for y in (0.45, 1.95): k.cil((-1.15, y, 0.2), (-0.85, y, 0.2), 0.46, n=16, capa="goma", tin=(0.7, 0.7, 0.7)); k.cil((-1.18, y, 0.2), (-1.14, y, 0.2), 0.22, n=12, tin=(0.7, 0.68, 0.65))
    for x, z, l, a in ((3.2, 3.6, 0.8, 0.3), (4.4, 2.4, 0.7, 1.0), (2.2, 5.0, 0.6, 0.6), (5.0, 4.4, 0.9, 0.1)): k.cajon(x, z, 0, l, a)
    k.mete(3.2, 0.65, 3.6); k.mete(5.0, 0.74, 4.4); k.mete(4.0, 0, 6.0, 1); k.carton(1.0, 5.6, a=0.4); k.carton(1.6, 6.2, a=1.0); k.rueda(-3.6, 4.6, 0, 0.46, a=0.3)
    with k.en(-4.6, 0.3, -3.2, 0.3): pass
    return k


def estacion():
    k = K(20); cr, ve = tinte("e8d9b8"), tinte("3f6a55")
    k.losa(-11, -2.4, 11, 4.0, 0.55, 0.55, "cemento", (0.9, 0.86, 0.80), paso=1.1); k.caja(0, 0.45, -2.42, 22, 0.12, 0.25, "bloques", (1.1, 1.05, 0.95), sol=False)
    for i in range(3): k.caja(-8.0, i * 0.18, 5.0 - i * 0.32, 3.0, 0.19, 0.34, "hormigon"); k.caja(6.0, i * 0.18, 5.0 - i * 0.32, 3.0, 0.19, 0.34, "hormigon")
    with k.en(0, 0.55, 0):
        cuarto(k, -5.0, -0.2, 3.2, 3.6, 3.3, 0.28, "ladrillo", "yeso", B, (0.88, 0.90, 0.80), f=[(0.8, 2.0, 1.0, 2.3), (6.2, 7.4, 1.0, 2.3)], t=[(1.0, 2.2, 1.0, 2.3), (3.6, 4.8, 0.0, 2.35), (6.0, 7.2, 1.0, 2.3)], d=[(1.2, 2.3, 0.0, 2.3)]); dos_aguas(k, -5.0, -0.2, 3.2, 3.6, 3.3, 1.5, 0.9, "teja", eje="x")
        for x in (-4.87, 3.07):
            with k.en(x, 0, 1.7, pi / 2): hastial(k, -1.9, 1.9, 0, 3.3, 1.5, 0.28, "ladrillo", B, "yeso", (0.88, 0.9, 0.8))
        k.losa(-4.7, 0.1, 2.9, 3.3, 0.05, 0.05, "baldosa", paso=1.0, sol=False)
        for x in (-4.2, 1.2):
            with k.en(x, 1.0, 3.5): k.ventana(1.2, 1.3, 2, 2, ve, roto=True)
        for x in (2.2, -2.8):
            with k.en(x, 1.0, -0.1, pi): k.ventana(1.2, 1.3, 2, 2, ve, roto=x < 0)
        k.letrero("APEADERO", 3.4, 0.8, -0.8, 3.0, -0.32, pi); k.letrero("APEADERO", 3.4, 0.8, -0.8, 2.85, 3.72); k.papel("reloj", 0.6, 0.6, -4.0, 2.75, -0.225, pi); k.papel("cartel2", 0.6, 1.2, -3.2, 1.6, 0.10); k.papel("mapa", 0.7, 1.4, 2.4, 1.6, 0.10)
        k.caja(-3.6, 0.05, 3.0, 1.8, 0.45, 0.45, "madera", (1.3, 1.1, 0.9)); k.mete(-3.6, 0.50, 3.0); k.mesa(1.6, 1.0, 1.4, 0.95, 0.6, botin=1); k.estante(-4.4, 1.4, 1.6, 1.9, 0.4, 4, a=pi / 2, botin=1); k.lampara(-2.6, 2.5, 1.7, 1.5); k.lampara(1.2, 2.5, 1.7, 1.5); k.lampara(-0.8, 2.75, -1.4, 1.4)
        for x in (-8.0, 7.6): poste(k, x, -1.0, 3.4, 0.06, tin=ve); k.lampara(x, 3.2, -1.0, 1.6)
        k.caja(6.2, 0, 1.4, 1.8, 0.45, 0.5, "madera", (1.3, 1.1, 0.9)); k.cajon(8.8, 2.4, 0, 0.8, 0.3); k.mete(8.8, 0.65, 2.4); k.barril(9.8, 1.2)
    # la vía, con un vagón de mercancías abierto
    for x in np.arange(-13, 13.1, 0.72): k.caja(x, 0.02, -4.4, 0.24, 0.13, 2.5, "madera", (0.8, 0.7, 0.62), sol=False, paso=3)
    for z in (-3.7, -5.1): viga(k, (-13.2, 0.22, z), (13.2, 0.22, z), 0.11, "oxido", (1.0, 0.95, 0.9))
    with k.en(5.6, 0, -4.4):
        W, D, y0 = 7.2, 2.7, 1.05; ma = tinte("8c3a26"); k.losa(-W / 2, -D / 2, W / 2, D / 2, y0, 0.2, "tabla", (0.7, 0.6, 0.5))
        with k.en(0, y0, 0): cuarto(k, -W / 2, -D / 2, W / 2, D / 2, 2.3, 0.09, "tabla", "tabla", ma, (0.8, 0.7, 0.58), f=[(2.6, 4.6, 0, 2.05)], canto="tabla"); k.cajon(-2.6, -0.6, 0, 0.9, 0.1); k.cajon(2.5, 0.4, 0, 0.8, 0.3); k.mete(-2.6, 0.73, -0.6); k.mete(2.5, 0.65, 0.4); k.mete(1.2, 0, -0.6, 1); k.caja(-0.9 - 0.8, 0.0, D / 2 + 0.07, 2.0, 2.1, 0.06, "tabla", [c * 0.85 for c in ma]); k.luces.append([*k.w([0, 1.9, 0]), 0.9])
        n = 6
        for i in range(n):
            a0, a1 = pi * i / n, pi * (i + 1) / n; p = lambda a: (-np.cos(a) * (D / 2 + 0.1), y0 + 2.3 + np.sin(a) * 0.4); (za, ya), (zb, yb) = p(a0), p(a1); k.rect((W / 2 + 0.1, ya, za), (-W - 0.2, 0, 0), (0, yb - ya, zb - za), "chapa_ox", dos=True)
        for x in (-2.4, 2.4):
            for z in (-0.72, 0.72): k.cil((x - 0.0, 0.62, z - 0.06), (x, 0.62, z + 0.06), 0.42, n=18, tin=(0.4, 0.34, 0.30))
            k.caja(x, 0.5, 0, 1.5, 0.35, 1.9, "metal", (0.28, 0.26, 0.25), sol=False)
        k.choque(0, 0, 0, W, y0, D)
    k.losa(1.6, -3.05, 3.4 + 2.6, -2.4, 0.58, 0.1, "tabla", (0.8, 0.7, 0.6)) if False else None
    k.losa(4.6, -3.1, 6.6, -2.35, 1.02, 0.08, "metal", (0.5, 0.5, 0.48)); k.caja(4.0, 0.55, -2.2, 0.9, 0.24, 0.5, "tabla", (0.8, 0.7, 0.6)); k.caja(4.9, 0.55, -2.1, 0.9, 0.45, 0.4, "tabla", (0.8, 0.7, 0.6))
    return k


def pozo():
    k = K(21)
    with k.en(0, 0, 1.0):
        n = 14
        for i in range(n): a = 2 * pi * i / n; k.caja(np.sin(a) * 1.15, 0, np.cos(a) * 1.15, 0.56, 0.85, 0.34, "bloques", [c * k.r.uniform(0.85, 1.05) for c in (1.05, 0.98, 0.88)], a=a, sol=False)
        k.choque(0, 0, 0, 2.6, 0.85, 2.6); k.cil((0, 0.30, 0), (0, 0.32, 0), 1.0, n=18, capa="cristal", tin=(0.25, 0.5, 0.5), brillo=1.0)
        for sg in (-1, 1): viga(k, (sg * 1.2, 0, 0), (sg * 1.05, 2.4, 0), 0.15)
        viga(k, (-1.3, 2.4, 0), (1.3, 2.4, 0), 0.14); k.cil((-0.14, 2.15, 0), (0.14, 2.15, 0), 0.17, n=12, capa="madera"); k.cil((0.16, 2.1, 0), (0.16, 1.05, 0), 0.012, n=4, capa="paja"); k.cil((0.16, 0.80, 0), (0.16, 1.05, 0), 0.12, 0.15, 10, tin=(0.6, 0.62, 0.62)); k.servicio("agua", 0, 1.0, 1.6)
        dos_aguas(k, -1.5, -0.9, 1.5, 0.9, 2.5, 0.6, 0.15, "paja", (0.9, 0.8, 0.6), eje="x")
    with k.en(-5.8, 0, -3.6, 0.5): _choza(k, 5.0, 4.2, 2.6, 41, 0.5, 0.6); k.mete(-1.4, 0.05, -1.0, 0); k.mesa(1.2, -1.1, 1.1, 0.7, 0.6, botin=1)
    # charca con sus palmeras
    k.cil((5.0, 0.03, -2.4), (5.0, 0.05, -2.4), 3.0, n=24, capa="cristal", tin=(0.22, 0.50, 0.48), brillo=1.0)
    for i in range(16): a = i * 0.41 + 0.1; k.bola((5.0 + np.sin(a) * 3.1, 0.02, -2.4 + np.cos(a) * 3.1), (k.r.uniform(0.2, 0.5), k.r.uniform(0.12, 0.3), k.r.uniform(0.2, 0.4)), "bloques", (0.95, 0.88, 0.78), n=7, m=5)
    for i in range(26):
        a = i * 2.4; q = 2.75 + 0.5 * k.r.random(); x, z = 5.0 + np.sin(a) * q, -2.4 + np.cos(a) * q
        for j in range(3): b = k.r.uniform(-0.25, 0.25, 2); k.rect((x + j * 0.06, 0, z), (0.05, 0, 0.02), (b[0], k.r.uniform(0.6, 1.2), b[1]), "paja", (0.55, 0.72, 0.32), dos=True, paso=3)
    for x, z, h, a in ((2.6, -5.0, 7.5, 0.3), (7.9, -4.6, 6.4, 1.6), (8.4, 0.2, 5.2, 2.4), (1.4, -3.4, 4.4, 5.0), (-2.6, -6.0, 6.8, 3.6)): palmera(k, x, z, h, a)
    k.barril(-2.6, 3.4, tin=(0.2, 0.4, 0.5)); k.mete(3.0, 0.04, 3.6, 1); k.cil((-1.9, 0, 2.2), (-1.9, 0.42, 2.2), 0.2, 0.13, 12, "adobe", (1.1, 0.75, 0.55)); k.cil((-2.3, 0, 1.6), (-2.3, 0.5, 1.6), 0.22, 0.12, 12, "adobe", (1.1, 0.75, 0.55))
    return k


def bunker():
    k = K(22); ho = (0.95, 0.94, 0.86); oc = tinte("6b6f4e")
    cuarto(k, -6.5, -5.5, 5.5, 2.0, 2.9, 0.6, "hormigon", "hormigon", ho, (0.85, 0.88, 0.82), f=[(1.0, 4.6, 1.3, 1.75), (6.0, 7.3, 0.0, 2.2), (8.4, 11.2, 1.3, 1.75)], i=[(1.6, 3.8, 1.3, 1.75)]); k.losa(-5.9, -4.9, 4.9, 1.4, 0.04, 0.1, "cemento", (0.8, 0.8, 0.78), sol=False)
    k.muro(0.4, 1.4, 0.4, -4.9, 2.9, 0.3, "hormigon", tin=(0.85, 0.88, 0.82), huecos=[(3.4, 4.5, 0, 2.1)]); k.losa(-7.0, -6.0, 6.0, 2.6, 3.45, 0.55, "hormigon", ho); k.bola((-0.5, 3.40, -1.8), (3.2, 0.9, 2.6), "hormigon", ho, n=20, m=6, corte=0.5); k.choque(-0.5, 3.4, -1.8, 4, 0.7, 3)
    with k.en(-0.5, 0, 1.75): k.puerta(1.3, 2.18, oc, 2.0, "metal")
    k.letrero("ZONA MILITAR", 2.4, 0.6, 0.1, 2.62, 2.04)
    for i in range(3):          # sacos
        for j in range(8 - i % 2): k.bola((2.0 + j * 0.52 + (i % 2) * 0.26, 0.14 + i * 0.24, 4.4), (0.31, 0.15, 0.2), "lona", (0.95, 0.86, 0.68), n=9, m=6)
        for j in range(6 - i % 2): k.bola((-6.4 + j * 0.52 + (i % 2) * 0.26, 0.14 + i * 0.24, 4.0), (0.31, 0.15, 0.2), "lona", (0.95, 0.86, 0.68), n=9, m=6)
    k.choque(3.8, 0, 4.4, 4.2, 0.75, 0.45); k.choque(-5.0, 0, 4.0, 3.2, 0.75, 0.45)
    for x in (-5.2, -3.4): k.cama(x, -3.7, 0, oc, 0.8)
    k.mesa(2.8, -4.3, 2.6, 0.8, 0.7, capa="metal", tin=oc, botin=1); k.caja(2.2, 0.8, -4.45, 0.7, 0.4, 0.35, "metal", (0.30, 0.34, 0.26), sol=False); k.papel("panel", 0.6, 0.34, 2.2, 1.0, -4.268, emite=0.5); k.papel("mapa", 0.8, 1.6, 3.9, 1.7, -4.88); k.silla(2.4, -3.3, 3.0)
    for x, z, y in ((4.3, -0.4, 0), (4.3, 0.5, 0), (4.3, 0.0, 0.52), (-1.2, -4.3, 0), (-0.4, -4.4, 0)): k.caja(x, y + 0.04, z, 0.95 if x < 3 else 0.6, 0.5, 0.6 if x < 3 else 0.8, "metal", oc); k.caja(x, y + 0.5, z, 0.97 if x < 3 else 0.62, 0.05, 0.62 if x < 3 else 0.82, "metal", [c * 0.8 for c in oc], sol=False, paso=3)
    k.mete(4.3, 1.08, 0.0); k.mete(-1.2, 0.58, -4.3); k.mete(-0.4, 0.58, -4.4); k.mete(1.4, 0.04, 0.6, 1); k.lampara(-3.6, 2.35, -1.6, 1.5); k.lampara(2.7, 2.35, -1.6, 1.5)
    # antena
    with k.en(8.6, 0, -3.0):
        k.caja(0, 0, 0, 1.4, 0.4, 1.4, "hormigon")
        for a in range(3):
            x, z = np.sin(a * 2.094) * 0.42, np.cos(a * 2.094) * 0.42; k.cil((x, 0.4, z), (x * 0.4, 13, z * 0.4), 0.035, n=5); b = a + 1; x1, z1 = np.sin(b * 2.094) * 0.42, np.cos(b * 2.094) * 0.42
            for i in range(11): y = 0.6 + i * 1.12; f0, f1 = 1 - 0.6 * y / 13, 1 - 0.6 * (y + 1.1) / 13; k.cil((x * f0, y, z * f0), (x1 * f1, y + 1.1, z1 * f1), 0.014, n=4, tapas=(False, False)); k.cil((x * f0, y, z * f0), (x1 * f0, y, z1 * f0), 0.014, n=4, tapas=(False, False))
        k.choque(0, 0, 0, 1.0, 6, 1.0); k.bola((0, 13.1, 0), 0.11, "metal", (1.8, 0.2, 0.15), n=8, m=6, emite=1.0)
        with k.en(0.2, 9.0, 0.2, 0.6): k.cil((0, 0, 0.1), (0, 0, 0.45), 0.12, 0.85, 16, "metal", (0.85, 0.85, 0.82), tapas=(True, False)); k.cil((0, 0, 0.12), (0, 0, 0.44), 0.10, 0.82, 16, "metal", (0.7, 0.7, 0.68), tapas=(False, False)) if False else None
    valla(k, -10, 6.6, -3.4, 6.6, cae=0.25); valla(k, 3.4, 6.6, 10, 6.6, cae=0.25); valla(k, 10, 6.6, 10, -5, cae=0.2); k.barril(-7.6, -1.4, tin=oc); k.barril(-7.7, -0.6, tin=oc); k.barril(-7.4, 0.6, tumbado=True, a=0.8, tin=oc); k.mete(6.6, 0.03, 1.0, 1)
    return k


def contenedores():
    k = K(23); cs = [tinte("a63a24"), tinte("2f5f86"), tinte("c98a1f"), tinte("4d7a52"), tinte("8a8f90")]
    def cont(x, z, a, c, abre=True, y=0.0, l=6.0):
        with k.en(x, y, z, a):
            W, H, g = 2.44, 2.6, 0.06; k.losa(-W / 2, -l / 2, W / 2, l / 2, 0.14, 0.14, "tabla", (0.7, 0.62, 0.52)); s = dict(fuera="chapa", dentro="chapa", tin=c, tind=[q * 0.75 for q in c])
            k.muro(W / 2 - g / 2, l / 2, W / 2 - g / 2, -l / 2, H, g, **s); k.muro(-W / 2 + g / 2, -l / 2, -W / 2 + g / 2, l / 2, H, g, **s); k.muro(W / 2, -l / 2 + g / 2, -W / 2, -l / 2 + g / 2, H, g, **s); k.losa(-W / 2, -l / 2, W / 2, l / 2, H + 0.05, 0.08, "chapa", c, paso=1.4)
            for sx in (-1, 1):
                for sz in (-1, 1): k.caja(sx * (W / 2 - 0.04), 0, sz * (l / 2 - 0.04), 0.12, H + 0.06, 0.12, "metal", [q * 0.85 for q in c], sol=False, paso=3)
                k.caja(sx * (W / 2 - 0.02), 0, 0, 0.12, 0.16, l, "metal", [q * 0.8 for q in c], sol=False); k.caja(sx * (W / 2 - 0.02), H - 0.08, 0, 0.12, 0.14, l, "metal", [q * 0.8 for q in c], sol=False)
            if abre:
                for sx in (-1, 1):
                    with k.en(sx * W / 2, 0.14, l / 2, sx * 2.2): k.caja(-sx * 0.61, 0, 0, 1.2, H - 0.16, 0.05, "chapa", c); [k.cil((-sx * q, 0.05, 0.05), (-sx * q, H - 0.25, 0.05), 0.018, n=5, tin=(0.7, 0.7, 0.7)) for q in (0.4, 0.8)]
                k.luces.append([*k.w([0, 2.2, 0.5]), 0.9])
            else: k.muro(-W / 2, l / 2 - g / 2, W / 2, l / 2 - g / 2, H, g, **s); [k.cil((q, 0.2, l / 2 + 0.05), (q, H - 0.1, l / 2 + 0.05), 0.018, n=5, tin=(0.7, 0.7, 0.7)) for q in (-0.8, -0.35, 0.35, 0.8)]
    cont(-5.4, -2.2, 0.12, cs[0]); cont(-2.2, -3.0, -0.05, cs[1], False); cont(1.6, -2.4, 0.02, cs[2]); cont(-3.8, -2.8, 0.06, cs[3], False, 2.66); cont(6.6, 0.2, -0.7, cs[4]); cont(2.6, -7.6, pi / 2, cs[1], False)
    with k.en(-5.4, 0.14, -2.2, 0.12): k.cajon(-0.6, -2.3, 0, 0.8); k.cajon(0.5, -2.1, 0, 0.9, 0.2); k.mete(-0.6, 0.65, -2.3); k.mete(0.5, 0.73, -2.1); k.mete(0.2, 0, 0.3, 1)
    with k.en(1.6, 0.14, -2.4, 0.02): k.cama(-0.6, -1.7, 0, w=0.8); k.mesa(0.75, -0.9, 0.8, 0.75, 0.55, a=-pi / 2, botin=1); k.papel("cartel1", 0.6, 1.2, -1.14, 1.5, 0.4, pi / 2); k.lampara(0, 2.1, -0.6, 1.2); k.estante(0.9, -2.5, 0.9, 1.9, 0.35, 4, botin=1); k.papel("nota", 0.2, 0.28, 1.14, 1.5, 0.2, -pi / 2); k.notas.append([*k.w([1.1, 1.5, 0.2]), k.yaw() - pi / 2])
    with k.en(6.6, 0.14, 0.2, -0.7): k.pila(-0.6, -2.2, 5); k.pila(0.4, -2.3, 4); k.barril(0.6, -1.2); k.mete(-0.4, 0, -0.6, 1); k.carton(0.5, 0.2)
    k.pale(-1.0, 3.4, a=0.4); k.pale(-1.0, 3.4, 0.14, a=0.5); k.pale(-0.95, 3.4, 0.28, a=0.35); k.barril(-7.6, 3.0); k.barril(-7.9, 2.2, tin=(0.2, 0.36, 0.5)); k.cajon(3.4, 4.0, 0, 0.8, 0.6); k.mete(3.4, 0.65, 4.0)
    poste(k, -8.6, 5.6, 6.5, 0.09); k.lampara(-8.0, 6.0, 5.6, 2.2); viga(k, (-8.6, 6.4, 5.6), (-7.8, 6.55, 5.6), 0.07, "metal", (0.4, 0.4, 0.4))
    return k


def mina():
    k = K(24); ma = (1.0, 0.88, 0.74)
    # castillete
    with k.en(-4.6, 0, -4.4):
        H = 10.5
        for sx in (-1, 1):
            viga(k, (sx * 1.5, 0, -1.4), (sx * 0.8, H, -0.6), 0.26, "madera", ma); viga(k, (sx * 1.5, 0, 1.4), (sx * 0.8, H, 0.6), 0.26, "madera", ma); viga(k, (sx * 1.6, 0, 6.2), (sx * 0.8, H - 0.4, 0.6), 0.26, "madera", ma); k.choque(sx * 1.45, 0, -1.3, 0.35, 3, 0.35); k.choque(sx * 1.45, 0, 1.3, 0.35, 3, 0.35); k.choque(sx * 1.6, 0, 6.0, 0.4, 3, 0.4)
            for y in (2.6, 5.2, 7.8): f = y / H; viga(k, (sx * (1.5 - 0.7 * f), y, -1.4 + 0.8 * f), (sx * (1.5 - 0.7 * f), y, 1.4 - 0.8 * f), 0.18, "madera", ma)
        for y in (2.6, 5.2, 7.8, 10.3): f = y / H; [viga(k, (-(1.5 - 0.7 * f), y, sz * (1.4 - 0.8 * f)), (1.5 - 0.7 * f, y, sz * (1.4 - 0.8 * f)), 0.18, "madera", ma) for sz in (-1, 1)]
        for y0, y1 in ((0.2, 2.6), (2.6, 5.2), (5.2, 7.8)):
            f0, f1 = y0 / H, y1 / H
            for sg in (-1, 1): viga(k, (sg * (1.5 - 0.7 * f0), y0, -1.4 + 0.8 * f0), (-sg * (1.5 - 0.7 * f1), y1, -1.4 + 0.8 * f1), 0.10, "madera", ma)
        for x in (-0.35, 0.35): k.aro((x, H + 0.55, 0), (1, 0, 0), 0.85, 0.06, 20, 6, "oxido"); [k.cil((x, H + 0.55, 0), (x, H + 0.55 + 0.82 * np.cos(a), 0.82 * np.sin(a)), 0.025, n=4, capa="oxido") for a in np.arange(0, 6.2, 1.05)]
        k.cil((-0.9, H + 0.55, 0), (0.9, H + 0.55, 0), 0.07, n=8); k.cil((0.35, H + 0.5, 0.8), (0.35, 1.4, 9.0), 0.015, n=4); k.cil((0, H, 0), (0, 0, 0), 0.015, n=4)
        k.caja(0, 0, 0, 2.2, 0.35, 2.2, "hormigon"); k.caja(0, 0.35, 0, 1.4, 2.0, 1.3, "metal", (0.55, 0.45, 0.35)); 
    # caseta del torno
    with k.en(4.6, 0, -2.6):
        cuarto(k, -3.6, -2.8, 3.4, 2.8, 3.0, 0.14, "tabla", "tabla", (0.85, 0.72, 0.60), (0.75, 0.66, 0.56), f=[(0.8, 2.0, 1.1, 2.1), (2.9, 4.3, 0, 2.3), (5.2, 6.4, 1.1, 2.1)], d=[(1.6, 3.4, 1.1, 2.1)], canto="tabla")
        for x in (-3.53, 3.33):
            with k.en(x, 0, 0, pi / 2): hastial(k, -2.8, 2.8, 0, 3.0, 1.4, 0.14, "tabla", (0.85, 0.72, 0.6))
        dos_aguas(k, -3.6, -2.8, 3.4, 2.8, 3.0, 1.4, 0.4, "chapa_ox", eje="x"); k.losa(-3.4, -2.6, 3.2, 2.6, 0.06, 0.1, "tabla", (0.75, 0.66, 0.55), sol=False); k.letrero("MINA 7", 2.4, 0.6, 0, 2.65, 2.9)
        with k.en(-2.8, 1.1, 2.7): k.ventana(1.2, 1.0, 2, 2, (0.7, 0.65, 0.55), roto=True)
        with k.en(1.6, 1.1, 2.7): k.ventana(1.2, 1.0, 2, 2, (0.7, 0.65, 0.55), roto=True)
        k.cil((-2.9, 0.75, -1.4), (-1.3, 0.75, -1.4), 0.5, n=18, capa="oxido"); [k.cil((x - 0.03, 0.75, -1.4), (x + 0.03, 0.75, -1.4), 0.72, n=20, tin=(0.35, 0.42, 0.38)) for x in (-2.9, -1.3)]; k.choque(-2.1, 0, -1.4, 1.8, 1.4, 1.4); k.caja(-0.6, 0.06, -1.7, 0.7, 0.8, 1.0, "metal", (0.35, 0.42, 0.38))
        k.banco(1.6, -2.35, 2.6, botin=2); k.estante(2.9, 0.8, 1.6, 1.9, 0.4, 4, a=-pi / 2, botin=1); k.lampara(0, 2.4, 0, 1.7)
    # vagonetas
    for z in (4.0, 4.9): viga(k, (-9.5, 0.10, z), (8.5, 0.10, z), 0.09, "oxido")
    for x in np.arange(-9.3, 8.6, 0.8): k.caja(x, 0, 4.45, 0.2, 0.07, 1.5, "madera", (0.8, 0.7, 0.6), sol=False, paso=3)
    for x, ll in ((-6.8, True), (-4.6, False), (2.2, True)):
        with k.en(x, 0, 4.45):
            for sz in (-1, 1): k.rect((-0.8 if sz > 0 else 0.8, 0.45, 0.35 * sz), (1.6 * sz, 0, 0), (0, 0.8, 0.22 * sz), "oxido", dos=True)
            for sx in (-1, 1): P = [(sx * 0.8, 0.45, -0.35), (sx * 0.8, 0.45, 0.35), (sx * 0.8, 1.25, 0.57), (sx * 0.8, 1.25, -0.57)]; [k.pon(P, np.tile([sx * q, 0, 0], (4, 1)), [[p[2] / 1.6, -p[1] / 1.6] for p in P], [(0, 1, 2), (0, 2, 3)], "oxido") for q in (1, -1)]
            k.rect((-0.8, 0.46, 0.35), (1.6, 0, 0), (0, 0, -0.7), "oxido"); k.caja(0, 0.3, 0, 1.3, 0.14, 0.6, "metal", (0.3, 0.28, 0.27), sol=False); [k.cil((sx * 0.45, 0.24, sz * 0.38), (sx * 0.45, 0.24, sz * 0.46), 0.18, n=12, tin=(0.4, 0.35, 0.32)) for sx in (-1, 1) for sz in (-1, 1)]; k.choque(0, 0, 0, 1.7, 1.25, 1.1)
            if ll: k.bola((0, 0.85, 0), (0.78, 0.55, 0.5), "bloques", (0.8, 0.62, 0.5), n=12, m=6, corte=0.5)
    k.mete(-4.6, 0.48, 4.45, 0) if False else None; k.cajon(8.2, 3.0, 0, 0.8, 0.2); k.mete(8.2, 0.65, 3.0); k.cajon(-8.6, 1.4, 0, 0.7, 0.4); k.mete(-8.6, 0.57, 1.4); k.barril(8.7, 1.4); k.barril(8.9, 0.6, capa="oxido", tin=B); k.mete(0.2, 0.03, 0.8, 1); k.bola((-8.5, -0.4, -5.5), (3.0, 2.0, 2.2), "bloques", (0.72, 0.58, 0.48), n=14, m=7, corte=0.5); k.choque(-8.5, 0, -5.5, 4.2, 1.3, 3.0)
    return k


def motel():
    k = K(25); cr, tu = tinte("eed9b4"), tinte("3f8c8c"); k.losa(-13, -8, 11, 3.6, 0.10, 0.3, "cemento", (0.92, 0.86, 0.78), paso=1.2, sol=False)
    n = 4; w = 5.0; x0 = -12.0
    for i in range(n):
        a = x0 + i * w; ab = i in (1, 3)
        k.muro(a, 0.0 - 0.12, a + w, 0.0 - 0.12, 3.0, 0.24, "yeso", "yeso", cr, (0.85, 0.80, 0.78) if i % 2 else (0.75, 0.86, 0.84), huecos=[(0.8, 2.4, 1.0, 2.1), (3.2, 4.2, 0.1, 2.25)], zocalo=(0.6, tu)); 
        with k.en(a + 0.8, 1.0, -0.12): k.ventana(1.6, 1.1, 2, 1, tu, roto=not ab)
        with k.en(a + 3.2, 0.1, -0.12): k.puerta(1.0, 2.13, (0.88, 0.42, 0.28), 1.8 if ab else 0.0)
        if not ab: k.choque(a + 3.7, 0.1, -0.12, 1.0, 2.1, 0.2)
        k.muro(a + w, -6.6, a + w, -0.24, 3.0, 0.2, "yeso", "yeso", cr if i == n - 1 else (0.85, 0.80, 0.78), (0.85, 0.82, 0.76)) if False else k.muro(a + w - 0.1, -0.24, a + w - 0.1, -6.6, 3.0, 0.2, "yeso", "yeso", cr if i == n - 1 else (0.75, 0.86, 0.84) if (i + 1) % 2 == 0 else (0.85, 0.8, 0.78), (0.85, 0.8, 0.78) if i % 2 else (0.75, 0.86, 0.84))
        k.lampara(a + 3.0, 2.65, 1.6, 1.0)
        if ab:
            with k.en(a, 0.1, -6.4): k.cama(1.4, 1.1, 0, (0.75, 0.35, 0.25), 1.4); k.mesa(3.9, 0.7, 1.1, 0.6, 0.5, botin=1); k.caja(3.9, 0.6, 0.6, 0.6, 0.46, 0.42, "madera", (1.4, 1.1, 0.9), sol=False); k.papel("tele", 0.44, 0.36, 3.85, 0.84, 0.815); k.papel("cartel2" if i == 1 else "cartel1", 0.6, 1.2, 1.4, 1.75, 0.02); k.silla(3.6, 3.8, 1.2, tirada=i == 3); k.lampara(2.4, 2.3, 3.0, 1.4); k.mete(4.2, 0, 2.4, 1) if i == 3 else k.mete(0.5, 0.0, 4.6, 0); k.caja(0.45, 0, 2.6, 0.45, 0.5, 0.4, "madera", (1.3, 1.1, 0.9)); k.mete(0.45, 0.5, 2.6)
    k.muro(x0 + 0.1, -6.6, x0 + 0.1, -0.24, 3.0, 0.2, "yeso", "yeso", cr, (0.75, 0.86, 0.84)); k.muro(x0 + n * w, -6.7, x0, -6.7, 3.0, 0.24, "yeso", "yeso", cr, (0.8, 0.82, 0.8)); k.losa(x0 - 0.4, -7.1, x0 + n * w + 0.4, 2.6, 3.22, 0.24, "hormigon", (0.95, 0.92, 0.86)); k.caja(-2.0, 2.95, 2.62, 20.9, 0.42, 0.06, "metal", tu, sol=False)
    for x in np.arange(x0 + 0.2, x0 + n * w + 0.3, 5.0 - 0.05): viga(k, (x, 0.1, 2.4), (x, 3.0, 2.4), 0.13, "metal", tu); k.choque(x, 0, 2.4, 0.14, 3, 0.14)
    # recepción
    with k.en(9.6, 0.1, -1.0): k.nevera(0, -1.0); k.caja(0, 0, 1.4, 0.6, 1.5, 0.6, "metal", (0.8, 0.8, 0.76)) if False else None
    # la piscina, seca
    with k.en(-3.0, 0, 9.0):
        P = [(-6.0, -2.6), (6.0, 2.6)]; k.losa(-6.8, -3.4, 6.8, -2.6, 0.12, 0.12, "cemento", (1.0, 0.96, 0.9)); k.losa(-6.8, 2.6, 6.8, 3.4, 0.12, 0.12, "cemento", (1.0, 0.96, 0.9)); k.losa(-6.8, -2.6, -6.0, 2.6, 0.12, 0.12, "cemento", (1.0, 0.96, 0.9)); k.losa(6.0, -2.6, 6.8, 2.6, 0.12, 0.12, "cemento", (1.0, 0.96, 0.9)); k.rect((-6, 0.02, 2.6), (12, 0, 0), (0, 0, -5.2), "baldosa", (0.55, 1.0, 1.15)); k.bola((3.0, -0.3, 0.3), (2.6, 0.75, 1.8), "paja", (1.1, 0.92, 0.65), n=14, m=6, corte=0.5)
        for x in (-5.3, -4.9): k.tubo([(x, 0.02, 2.2), (x, 0.9, 2.3), (x, 0.9, 2.9), (x, 0.12, 3.0)], 0.022, 6, tin=(0.8, 0.8, 0.8))
        for x in (-2.0, 0.4): k.caja(x, 0.32, 4.2, 0.62, 0.05, 1.8, "lona", (0.6, 0.95, 0.95), sol=False); k.choque(x, 0, 4.2, 0.6, 0.35, 1.8)
    poste(k, 9.6, 8.6, 8.4, 0.14, tin=tu); poste(k, 10.4, 8.6, 8.4, 0.14, tin=tu); k.letrero("MOTEL", 3.8, 1.5, 10.0, 7.4, 8.6, pi / 2, dos=True, gr=0.22, emite=0.7); k.letrero("CERRADO", 2.2, 0.55, 10.0, 6.2, 8.6, pi / 2, dos=True, gr=0.14)
    k.papel("nota", 0.22, 0.3, -5.35 - 0.0, 1.5, 0.02) if False else None; k.pila(9.4, -5.0, 3); k.barril(9.6, 1.2, 0.1); k.mete(9.2, 0.1, 2.4, 1); palmera(k, 6.4, 5.6, 7.4, 0.5); palmera(k, -11.6, 6.0, 6.0, 5.2)
    return k


def fuerte():
    k = K(26); g = 0.9; W, H = 11.0, 4.6; ti = (1.0, 0.95, 0.88)
    def lienzo(x0, z0, x1, z1, hu=()):
        k.muro(x0, z0, x1, z1, H, g, "adobe", "adobe", ti, huecos=hu); v = np.array([x1 - x0, z1 - z0]); l = np.hypot(*v); a = np.arctan2(-v[1], v[0])
        with k.en(x0, H, z0, a):
            for i in np.arange(0.5, l, 1.05): k.caja(i, 0, g / 2 - 0.16, 0.6, 0.75, 0.32, "adobe", ti, sol=False)
            k.choque(l / 2, 0, g / 2 - 0.16, l, 0.75, 0.32)
    lienzo(-W, 8.0, W, 8.0, [(W - 1.8, W + 1.8, 0, 3.5)]); lienzo(W, 7.5, W, -7.5); lienzo(W, -8.0, -W, -8.0); lienzo(-W, -7.5, -W, 7.5)
    for sx in (-1, 1): k.cil((sx * 1.8, 3.5, 8.46), (sx * 1.8, 3.5, 7.54), 0.001) if False else k.caja(sx * 2.3, 0, 8.0, 0.8, 5.4, 1.5, "adobe", ti)
    k.caja(0, 4.6, 8.0, 5.4, 0.9, 1.5, "adobe", ti)
    for sx in (-1, 1):
        for sz in (-1, 1):
            with k.en(sx * W, 0, sz * 8.0):
                k.cil((0, 0, 0), (0, 6.6, 0), 2.1, 1.7, 14, "adobe", ti, partes=6); k.choque(0, 0, 0, 3.6, 6.6, 3.6)
                for i in range(8): a = i * pi / 4; k.caja(np.sin(a) * 1.5, 6.6, np.cos(a) * 1.5, 0.62, 0.8, 0.34, "adobe", ti, a=a, sol=False)
                for i in range(4): a = i * pi / 2 + 0.4; k.caja(np.sin(a) * 1.9, 3.6, np.cos(a) * 1.9, 0.22, 0.7, 0.25, "goma", (0.12, 0.1, 0.1), a=a, sol=False)
    # adarve al fondo con su escalera
    k.losa(-W + 0.4, -7.6, W - 0.4, -5.9, H - 0.9, 0.3, "adobe", ti, capaA="tabla", tinA=(0.7, 0.58, 0.46))
    for i in range(12): k.caja(W - 1.4, 0, 2.2 - i * 0.62, 1.7, (i + 1) * 0.31, 0.62, "adobe", ti)
    for x in np.arange(-W + 1.5, W, 3.0): viga(k, (x, 0, -6.0), (x, H - 1.2, -6.0), 0.2); k.choque(x, 0, -6.0, 0.2, 3.4, 0.2)
    # cuartos
    cuarto(k, -W + 0.4, -5.6, -4.2, 1.4, 3.2, 0.35, "adobe", "yeso", ti, (0.95, 0.9, 0.82), d=[(1.2, 2.4, 0, 2.15), (4.4, 5.4, 1.1, 1.9)]); k.losa(-W + 0.3, -5.7, -4.0, 1.6, 3.4, 0.24, "adobe", ti, capaA="tabla", tinA=(0.7, 0.58, 0.46)); k.losa(-W + 0.75, -5.25, -4.55, 1.05, 0.05, 0.1, "baldosa", (0.9, 0.75, 0.6), sol=False)
    k.cama(-W + 1.4, -4.2); k.mesa(-6.4, -4.4, 1.8, 0.78, 0.8, botin=2); k.silla(-6.4, -3.6, 3.0); k.estante(-W + 1.0, 0.0, 1.8, 2.0, 0.45, 4, a=pi / 2, botin=1); k.lampara(-7.4, 2.5, -2.0, 1.7); k.papel("mapa", 0.8, 1.6, -7.8, 1.7, -5.22); k.nota(-5.6, 1.5, -5.22) 
    k.cajon(-2.6, -6.8, 0, 0.8, 0.2); k.cajon(-1.6, -6.9, 0, 0.7, 0.5); k.mete(-2.6, 0.65, -6.8); k.mete(-1.6, 0.57, -6.9); k.mete(1.0, 0.03, -6.7, 1); k.mete(3.0, H - 0.89, -6.8, 0)
    k.cil((2.4, 0, -0.6), (2.4, 0.8, -0.6), 1.0, n=16, capa="bloques"); k.cil((2.4, 0.8, -0.6), (2.4, 0.81, -0.6), 0.78, n=16, capa="cristal", tin=(0.25, 0.5, 0.5), brillo=1.0); k.choque(2.4, 0, -0.6, 2.0, 0.8, 2.0); k.servicio("agua", 2.4, 1.0, 0.7)
    poste(k, -2.6, 4.6, 7.5, 0.07, "madera"); k.rect((-2.55, 6.2, 4.6), (1.7, 0.0, 0.3), (0.1, 1.1, 0), "lona", (1.2, 0.45, 0.3), dos=True); palmera(k, 6.0, 3.4, 6.5, 1.0); k.barril(-3.4, 2.6); k.barril(-3.2, 3.4, capa="oxido", tin=B); escombros(k, 5.0, -3.4, 2.4, 9)
    return k


def avion():
    k = K(27); R = 1.75; bl, ro = (0.88, 0.88, 0.86), tinte("b5402a")
    def tubo(x, z, a, l, r0=R, r1=R, aro=True, incl=0.0, corta=0.62, suelo=True):
        """Fuselaje hueco a lo largo de z, algo enterrado"""
        with k.en(x, 0, z, a, None):
            n = 22; m = max(2, int(l / 0.9)); c0 = R * 0.62
            for j in range(m):
                t0, t1 = j / m, (j + 1) / m; ra, rb = r0 + (r1 - r0) * t0, r0 + (r1 - r0) * t1
                for i in range(n):
                    a0, a1 = 2 * pi * i / n, 2 * pi * (i + 1) / n; am = (a0 + a1) / 2; y = c0 + incl * t0
                    if y - np.cos(am) * ra < -0.4: continue
                    f = lambda a_, r, t: np.array([np.sin(a_) * r, c0 + incl * t - np.cos(a_) * r, l * t]); P = np.array([f(a0, ra, t0), f(a1, ra, t0), f(a1, rb, t1), f(a0, rb, t1)]); d = np.array([[np.sin(q), -np.cos(q), 0] for q in (a0, a1, a1, a0)])
                    roto = k.r.random() < 0.05
                    if roto and aro: continue
                    tin = ro if 1.15 < am < 1.5 or 4.78 < am < 5.13 else bl; uv = [[a0 * R / 1.8, l * t0 / 1.8], [a1 * R / 1.8, l * t0 / 1.8], [a1 * R / 1.8, l * t1 / 1.8], [a0 * R / 1.8, l * t1 / 1.8]]
                    ve = am > 0 and (abs(am - 1.85) < 0.13 or abs(am - 4.43) < 0.13) and j % 2 == 1 and ra > 1.5
                    k.pon(P, d, uv, [(0, 1, 2), (0, 2, 3)], "metal" if not ve else "cristal", tin if not ve else B, brillo=0.35 if not ve else 1.0); k.pon(P, -d, uv, [(0, 1, 2), (0, 2, 3)], "metal", (0.52, 0.58, 0.48))
                if aro and j < m: k.aro((0, c0 + incl * t0, l * t0), (0, 0, 1), ra - 0.06, 0.045, 22, 4, "metal", (0.42, 0.48, 0.40))
            if suelo: k.losa(-R * 0.80, 0, R * 0.80, l, 0.16, 0.1, "metal", (0.5, 0.52, 0.48), sol=False)
            for sg in (-1, 1): k.choque(sg * (R - 0.02), 0, l / 2, 0.2, 2.4, l)
            k.choque(0, c0 + R - 0.15, l / 2, R * 1.2, 0.2, l)
    tubo(-1.5, -7.5, 0.35, 9.5); tubo(4.3, 4.2, 1.2, 5.0, R, 1.35, True, 0.2)
    with k.en(-1.5, 0, -7.5, 0.35):          # morro
        n = 22; c0 = R * 0.62
        for j in range(5):
            r = lambda t: R * np.sqrt(max(0.0, 1 - t ** 2.2)); t0, t1 = j / 5, (j + 1) / 5; k.cil((0, c0 - 0.35 * t0 ** 2, -3.2 * t0), (0, c0 - 0.35 * t1 ** 2, -3.2 * t1), r(t0), max(0.02, r(t1)), n, "metal", bl if j != 2 else (0.25, 0.25, 0.25), tapas=(False, False), brillo=0.35)
        for a in (-0.5, 0, 0.5): k.rect((np.sin(a) * 1.35 - 0.3, c0 + 0.55, -1.15 - 0.55 * np.cos(a)) if False else (0, 0, 0), (0.001, 0, 0), (0, 0.001, 0), "cristal") if False else None
        k.choque(0, 0, -1.6, 2.6, 2.4, 3.0); k.cajon(-0.7, 1.4, 0.16, 0.9, 0.2); k.cajon(0.6, 2.4, 0.16, 0.8, 0.5); k.cajon(-0.6, 3.4, 0.16, 0.7, 0.1); k.mete(-0.7, 0.89, 1.4); k.mete(0.6, 0.81, 2.4); k.mete(-0.6, 0.73, 3.4); k.mete(0.5, 0.16, 5.4, 1); k.luces.append([*k.w([0, 2.3, 3.0]), 1.0]); k.luces.append([*k.w([0, 2.3, 7.0]), 0.8])
        for z in (0.8, 1.6, 2.4): k.caja(1.25, 0.16, z + 3.4, 0.45, 0.45, 0.6, "lona", (0.6, 0.5, 0.35))
        # el ala que queda, con su motor
        for sg in (-1,):
            pts = [(-R + 0.1, 0.9, 2.2), (-R + 0.1, 0.9, 5.4), (-9.5, 0.5, 4.6), (-9.5, 0.5, 3.0)]
            P = np.array(pts, float); [k.pon(P + [0, dy, 0], np.tile([0, s_, 0], (4, 1)), P[:, [0, 2]] / 1.8, [(0, 1, 2), (0, 2, 3)], "metal", bl, brillo=0.35) for dy, s_ in ((0.18, 1), (-0.18, -1))]
            for i in range(4): A, Q = P[i], P[(i + 1) % 4]; k.rect(A - [0, 0.18, 0], Q - A, (0, 0.36, 0), "metal", bl, dos=True)
            k.choque(-5.4, 0.2, 3.8, 7.6, 0.9, 2.0); k.cil((-4.8, 0.95, 1.4), (-4.8, 0.95, 4.4), 0.62, 0.5, 16, "metal", ro); k.bola((-4.8, 0.95, 1.3), (0.22, 0.22, 0.4), "metal", (0.3, 0.3, 0.3), n=10, m=6)
            for a in (0.4, 2.5, 4.6): viga(k, (-4.8, 0.95, 1.25), (-4.8 + 1.35 * np.sin(a), max(0.05, 0.95 + 1.35 * np.cos(a)), 1.15), 0.10, "metal", (0.25, 0.25, 0.25))
    with k.en(4.3, 0, 4.2, 1.2):          # la cola
        P = lambda *q: np.array(q, float)
        for pts, ej in ((P((0.0, 2.6, 2.6), (0.0, 2.5, 5.2), (0.0, 5.4, 5.8), (0.0, 5.4, 4.6)), 0), (P((-1.0, 1.7, 3.4), (-1.0, 1.7, 5.0), (-4.0, 1.9, 5.3), (-4.0, 1.9, 4.4)), 1), (P((1.0, 1.7, 3.4), (1.0, 1.7, 5.0), (4.0, 1.5, 5.3), (4.0, 1.5, 4.4)), 1)):
            for s_ in (1, -1): d = np.zeros(3); d[ej] = s_; k.pon(pts + d * 0.06, np.tile(d, (4, 1)), pts[:, [2, 1 - ej]] / 1.8, [(0, 1, 2), (0, 2, 3)], "metal", ro if ej == 0 else bl, brillo=0.35)
        k.mete(0.4, 0.16, 1.4, 0); k.mete(-0.5, 0.16, 2.6, 1); k.luces.append([*k.w([0, 2.2, 2]), 0.8])
    for _ in range(24):
        a = k.r.uniform(0, 6.28); d = k.r.uniform(5, 13); s = k.r.uniform(0.2, 0.7); k.caja(d * np.cos(a), 0.0, d * np.sin(a) * 0.8, s * 1.6, 0.05, s, "metal", bl if k.r.random() < 0.7 else ro, a=k.r.uniform(0, 3), sol=False, paso=3)
    k.cajon(-6.6, 4.4, 0, 0.8, 0.7); k.mete(-6.6, 0.65, 4.4); k.carton(-5.4, 5.2, a=0.5); k.rueda(6.8, -2.6, 0, 0.45)
    return k


def ermita():
    k = K(28); bl = (1.18, 1.17, 1.14)
    k.losa(-4.6, -6.5, 4.6, 6.0, 0.10, 0.3, "bloques", (0.95, 0.88, 0.78), paso=1.1, sol=False); cuarto(k, -3.2, -5.6, 3.2, 3.2, 3.8, 0.45, "yeso", "yeso", bl, (1.1, 1.08, 1.02), f=[(2.45, 3.95, 0.1, 2.5)], d=[(2.0, 2.7, 1.8, 2.9), (5.2, 5.9, 1.8, 2.9)], i=[(2.0, 2.7, 1.8, 2.9), (5.2, 5.9, 1.8, 2.9)]); dos_aguas(k, -3.2, -5.4, 3.2, 3.0, 3.8, 1.7, 0.3, "teja"); hastial(k, -3.2, 3.2, -5.4, 3.8, 1.7, 0.4, "yeso", bl)
    k.muro(-3.2, 2.98, 3.2, 2.98, 2.2, 0.45, "yeso", tin=bl, y=3.8); k.muro(-1.5, 2.98, 1.5, 2.98, 2.0, 0.45, "yeso", tin=bl, y=6.0, huecos=[(1.0, 2.0, 0.3, 1.5)]); 
    for x, y, w in ((0, 8.0, 3.3), (-2.35, 6.0, 1.9), (2.35, 6.0, 1.9)): k.caja(x, y, 2.98, w, 0.14, 0.6, "teja", sol=False)
    k.cil((0, 7.35, 2.98), (0, 6.8, 2.98), 0.10, 0.30, 14, "metal", (0.75, 0.58, 0.25), brillo=0.5); k.caja(0, 8.14, 2.98, 0.08, 0.9, 0.08, "oxido", sol=False); k.caja(0, 8.62, 2.98, 0.5, 0.08, 0.08, "oxido", sol=False)
    with k.en(-0.75, 0.1, 3.0): k.puerta(0.75, 2.38, (0.40, 0.55, 0.66), 1.9)
    with k.en(0.0, 0.1, 3.0): k.puerta(0.75, 2.38, (0.40, 0.55, 0.66), 1.9, mano=-1)
    k.losa(-2.75, -5.15, 2.75, 2.75, 0.13, 0.05, "baldosa", (1.0, 0.95, 0.85), paso=1.0, sol=False)
    for z in (-2.2, -0.8, 0.6):
        for sx in (-1, 1): k.caja(sx * 1.55, 0.13, z, 1.9, 0.42, 0.34, "madera", (1.1, 0.95, 0.8)); k.caja(sx * 1.55, 0.55, z + 0.16, 1.9, 0.45, 0.05, "madera", (1.1, 0.95, 0.8), sol=False)
    k.caja(0, 0.13, -4.3, 2.0, 0.95, 0.8, "bloques", (1.15, 1.08, 1.0)); k.caja(0, 1.08, -4.3, 2.2, 0.03, 0.9, "lona", (1.3, 1.25, 1.15), sol=False); k.caja(0, 1.7, -5.12, 0.10, 1.5, 0.08, "madera", sol=False); k.caja(0, 2.65, -5.12, 0.85, 0.10, 0.08, "madera", sol=False)
    for x in (-0.8, -0.65, 0.7): k.cil((x, 1.11, -4.3), (x, 1.11 + 0.16 + 0.1 * (x > 0), -4.3), 0.025, n=7, capa="lona", tin=(1.4, 1.35, 1.2)); k.bola((x, 1.32 + 0.1 * (x > 0), -4.3), (0.015, 0.035, 0.015), "metal", (1.9, 1.2, 0.4), n=6, m=5, emite=1.0)
    k.luces.append([0, 1.75, -4.1, 1.5]); k.luces.append([0, 2.6, -0.6, 0.6]); k.mete(0.2, 1.11, -4.3); k.mete(-1.8, 0.56, -0.8); k.mete(2.2, 0.13, -4.6, 1)
    with k.en(-0.35, 1.118, -4.15, 0.2, R=np.array([[1, 0, 0], [0, 0, 1], [0, -1, 0]], float)): k.papel("nota", 0.22, 0.30, 0, 0, 0)
    k.notas.append([-0.35, 1.13, -4.15, 0.0]); k.muro(-6.6, 6.2, -2.2, 6.2, 0.9, 0.4, "bloques", tin=(0.95, 0.88, 0.78), alto=lambda t: 0.6 + 0.35 * abs(np.sin(t * 9))); k.muro(2.2, 6.2, 6.6, 6.2, 0.9, 0.4, "bloques", tin=(0.95, 0.88, 0.78), alto=lambda t: 0.6 + 0.35 * abs(np.sin(t * 8 + 1)))
    for x, z in ((5.4, 1.0), (6.4, -1.4), (5.2, -3.6)): k.caja(x, 0, z, 0.6, 0.75, 0.12, "bloques", (1.0, 0.95, 0.88), a=0.1); k.bola((x, 0.0, z + 1.0), (0.45, 0.25, 0.95), "adobe", (0.95, 0.85, 0.75), n=10, m=5, corte=0.5)
    k.mete(4.0, 0.03, 4.4, 0)
    return k


def faro():
    k = K(29); bl, ro = (1.18, 1.17, 1.14), tinte("b5301f"); k.losa(-9, -8, 9, 8, 0.10, 0.3, "bloques", (0.95, 0.9, 0.82), paso=1.3, sol=False)
    H, R0, R1 = 20.0, 3.6, 2.5; gr = 0.45; n = 24
    # torre hueca con puerta, y escalera de caracol
    for j in range(10):
        y0, y1 = H * j / 10, H * (j + 1) / 10; ra, rb = R0 + (R1 - R0) * j / 10, R0 + (R1 - R0) * (j + 1) / 10
        for i in range(n):
            a0, a1 = 2 * pi * (i - 0.5) / n, 2 * pi * (i + 0.5) / n; am = 2 * pi * i / n
            if j == 0 and i in (0,): lo = 1.0
            else: lo = 0.0
            ven = j in (3, 6) and i in (6, 18)
            if lo or ven: continue
            f = lambda a_, r, y: np.array([np.sin(a_) * r, y, np.cos(a_) * r]); P = np.array([f(a0, ra, y0), f(a1, ra, y0), f(a1, rb, y1), f(a0, rb, y1)]); d = np.array([[np.sin(q), 0, np.cos(q)] for q in (a0, a1, a1, a0)]); uv = np.array([[a0 * R0 / 3.2, -y0 / 3.2], [a1 * R0 / 3.2, -y0 / 3.2], [a1 * R0 / 3.2, -y1 / 3.2], [a0 * R0 / 3.2, -y1 / 3.2]])
            k.pon(P, d, uv, [(0, 1, 2), (0, 2, 3)], "yeso", ro if j in (2, 3, 6, 7) else bl); Q = np.array([f(a0, ra - gr, y0), f(a1, ra - gr, y0), f(a1, rb - gr, y1), f(a0, rb - gr, y1)]); k.pon(Q, -d, uv, [(0, 1, 2), (0, 2, 3)], "yeso", (1.05, 1.0, 0.92))
            with k.en(np.sin(am) * (ra + rb) / 2, 0, np.cos(am) * (ra + rb) / 2, am): k.choque(0, y0, -gr / 2, 2 * ra * np.sin(pi / n) + 0.1, y1 - y0, gr)
    with k.en(0, 0, 0):          # jambas de la puerta
        for sg in (-1, 1): k.caja(sg * 0.52, 0.0, R0 - gr / 2 - 0.02, 0.10, 2.0, gr + 0.1, "bloques", bl)
        k.caja(0, 2.0, R0 - gr / 2 - 0.08, 1.2, 0.22, gr + 0.1, "bloques", bl, sol=False)
    ns = 76; pas = 0.255; ri, re = 0.35, 1.95
    for i in range(ns):
        a = -1.3 - i * (2 * pi / 17.0); y = 0.10 + i * pas
        with k.en(0, 0, 0, a): k.caja(0, y, (ri + re) / 2, 0.78, 0.09, re - ri, "metal", (0.35, 0.38, 0.40), sol=False, paso=3); k.choque(0, y - 0.05, (ri + re) / 2, 0.74, 0.14, re - ri); k.cil((0, y + 0.09, re - 0.05), (0, y + 0.95, re - 0.05), 0.013, n=4, tapas=(False, False))
    k.cil((0, 0, 0), (0, H, 0), 0.14, n=10, tin=(0.4, 0.42, 0.44), sol=True)
    yt = 0.10 + ns * pas; k.luces += [[0.5, 4, 0.5, 1.6], [0.5, 9, 0.5, 1.4], [0.5, 14, 0.5, 1.4]]
    # la linterna: plataforma con hueco para la escalera
    m = 24
    for i in range(m):
        a0, a1 = 2 * pi * i / m, 2 * pi * (i + 1) / m; am = (a0 + a1) / 2; ua = (am + 1.3 + ns * 2 * pi / 17) % (2 * pi)          # el último escalón sale por aquí
        rin = 0.14 if not (0.0 < ((-am - 1.3) % (2 * pi)) - ((ns - 9) * 2 * pi / 17) % (2 * pi) < 3.3 or -2 * pi < ((-am - 1.3) % (2 * pi)) - ((ns - 9) * 2 * pi / 17) % (2 * pi) < 3.3 - 2 * pi) else re + 0.05
        P = np.array([[np.sin(a) * r, yt, np.cos(a) * r] for a, r in ((a0, rin), (a0, 3.6), (a1, 3.6), (a1, rin))]); k.pon(P, np.tile([0, 1, 0], (4, 1)), P[:, [0, 2]] / 4.5, [(0, 1, 2), (0, 2, 3)], "cemento"); k.pon(P - [0, 0.3, 0], np.tile([0, -1, 0], (4, 1)), P[:, [0, 2]] / 4.5, [(0, 1, 2), (0, 2, 3)], "cemento")
        with k.en(0, 0, 0, am): k.choque(0, yt - 0.3, (rin + 3.6) / 2, 2 * 3.6 * np.tan(pi / m) if rin > 1 else 0.6, 0.3, 3.6 - rin); k.rect((-3.6 * np.tan(pi / m), yt - 0.3, 3.6), (7.2 * np.tan(pi / m), 0, 0), (0, 0.3, 0), "yeso", bl)
        x, z = np.sin(a0) * 3.5, np.cos(a0) * 3.5; k.cil((x, yt, z), (x, yt + 1.05, z), 0.022, n=5, tin=(0.3, 0.3, 0.3)); [k.cil((x, yt + h_, z), (np.sin(a1) * 3.5, yt + h_, np.cos(a1) * 3.5), 0.016, n=4, tin=(0.3, 0.3, 0.3)) for h_ in (0.55, 1.05)]
        with k.en(0, 0, 0, am): k.choque(0, yt, 3.5, 0.95, 1.05, 0.06)
    for i in range(10): a = 2 * pi * i / 10; x, z = np.sin(a) * 2.35, np.cos(a) * 2.35; k.cil((x, yt, z), (x, yt + 2.7, z), 0.045, n=6, tin=ro)
    k.cil((0, yt + 2.7, 0), (0, yt + 2.8, 0), 2.6, n=24, tin=ro); k.cil((0, yt + 2.8, 0), (0, yt + 4.2, 0), 2.6, 0.2, 24, "metal", ro, partes=2); k.bola((0, yt + 4.4, 0), 0.25, tin=ro, n=10, m=7)
    k.cil((0, yt, 0), (0, yt + 0.9, 0), 0.42, n=14, tin=(0.3, 0.34, 0.36), sol=True); k.bola((0, yt + 1.45, 0), (0.42, 0.56, 0.42), "cristal", (1.6, 1.8, 1.6), n=14, m=9, brillo=1.0, emite=0.15); k.serv.append(["faro", 0.0, yt + 1.2, 0.0, 0.0])
    # la casa del farero y el embarcadero (hacia atrás está el mar)
    with k.en(-8.6, 0, 2.6): cuarto(k, -3.4, -2.8, 3.4, 2.8, 2.9, 0.35, "yeso", "yeso", bl, (1.0, 0.98, 0.9), f=[(0.8, 2.0, 1.0, 2.0), (3.0, 4.1, 0.0, 2.15)], d=[(1.6, 2.8, 1.0, 2.0)], zocalo=(0.6, ro)); dos_aguas(k, -3.4, -2.8, 3.4, 2.8, 2.9, 1.4, 0.35, "teja", eje="x"); [(k.en(x, 0, 0, pi / 2), hastial(k, -2.8, 2.8, 0, 2.9, 1.4, 0.35, "yeso", bl), k.__exit__()) for x in (-3.2, 3.2)]; k.losa(-3, -2.4, 3, 2.4, 0.12, 0.05, "baldosa", sol=False); k.cama(-2.3, -1.2); k.mesa(1.6, -1.6, 1.4, 0.78, 0.8, botin=1); k.silla(1.6, -0.8, 3.0); k.estante(-1.0, -2.1, 1.4, 1.9, 0.4, 4, botin=1); k.lampara(0, 2.3, 0, 1.6); k.nota(2.0, 1.5, -2.42); k.letrero("EL FARO", 2.2, 0.55, 0, 2.55, 2.84); k.mete(2.4, 0.12, 1.6, 1)
    k.barril(6.4, 5.4); k.pila(7.2, 4.8, 3); k.cajon(7.4, 6.4, 0.1, 0.8, 0.3); k.mete(7.4, 0.75, 6.4)
    return k


def cruce():
    k = K(30)
    for x in (-0.95, 0.95): k.caja(x, 0, 0, 0.14, 3.0, 0.14, "madera", (1.1, 0.95, 0.8))
    k.caja(0, 1.75, -0.10, 3.4, 0.62, 0.06, "metal", (0.92, 0.88, 0.78), sol=False); k.caja(0, 1.0, -0.10, 3.4, 0.62, 0.06, "metal", (0.92, 0.88, 0.78), sol=False); k.caja(0, 2.48, -0.10, 2.4, 0.46, 0.06, "metal", (0.72, 0.22, 0.14), sol=False)
    for i in range(7): a = i * 0.9; k.bola((np.sin(a) * 0.8, 0.02, np.cos(a) * 0.4), (0.2, 0.16, 0.17), "bloques", (0.95, 0.88, 0.78), n=7, m=5)
    return k


TODAS = dict(cruce=cruce, gasolinera=gasolinera, surtidor=surtidor, taller=taller, casa=casa, torre_agua=torre_agua, ruina=ruina, silo=silo, caravana=caravana, vuelco=vuelco, estacion=estacion, pozo=pozo, bunker=bunker, contenedores=contenedores, mina=mina, motel=motel, fuerte=fuerte, avion=avion, ermita=ermita, faro=faro)

import casas2          # (al final: usa las ayudas de aquí)
TODAS.update(casas2.SITIOS2)
import casas3
TODAS.update(casas3.SITIOS3)
MUEVE = casas2.MUEVE
