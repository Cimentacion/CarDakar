"""Lo que queda lejos del camino y se paga en gasolina: el pueblo de Las Ánimas (con sus calles), un polvorín, un hotel en ruinas y un convoy perdido.
Hueco de botín: 0 pequeño, 1 grande, 2 premio, 3 bidón con gasolina, 4 arma, 5 munición"""
import numpy as np
from kit import K, giro, B
from casas import cuarto, viga, poste, tinte, dos_aguas, hastial, escombros, palmera, pi
from casas2 import tela, tramo, suelo, valla, carcasa

def pecio(k, x, z, a=0.0, y=0.0):
    with k.en(x, y, z, a): k.serv.append(["pecio", *k.w([0, 0, 0]), k.yaw()]); k.choque(0, 0, 0, 1.75, 1.4, 4.0)


CAL = [tinte(c) for c in ("e6d5b4", "d9b98a", "c98f6a", "b9c4b0", "d8c9a0", "c4a37e", "a9b7bd", "dba98c")]
ZOC = [tinte(c) for c in ("7a3b2a", "3f6f78", "5a4a3a", "8a5a2a", "44603f")]
MAD = (0.72, 0.56, 0.42); MADO = (0.46, 0.34, 0.25)


def tablones(k, w, h, n=3):
    """Una ventana o una puerta tapiada con tablas, en el plano xy desde la esquina"""
    k.rect((0, 0, -0.10), (w, 0, 0), (0, h, 0), "goma", (0.10, 0.09, 0.08), paso=3)
    for i in range(n):
        y = h * (i + 0.5) / n; a = k.r.uniform(-.12, .12); viga(k, (-0.12, y - a * w / 2, 0.02), (w + 0.12, y + a * w / 2, 0.02), 0.13, "tabla", [c * k.r.uniform(.75, 1.1) for c in (0.8, 0.66, 0.5)])


def soportal(k, w, f=2.2, h=2.7, tin=MAD, n=None, capa="chapa_ox"):
    """Porche de madera por delante de la fachada (la fachada está en z = 0)"""
    n = n or max(2, int(round(w / 3.0)) + 1)
    k.losa(-w / 2, 0, w / 2, f + 0.2, 0.12, 0.3, "tabla", (0.66, 0.54, 0.42), paso=1.6)
    for x in np.linspace(-w / 2 + 0.15, w / 2 - 0.15, n): viga(k, (x, 0.1, f), (x, h, f), 0.14, "madera", tin); k.choque(x, 0, f, 0.16, h, 0.16); viga(k, (x, h - 0.5, f), (x + (0.45 if x < w / 2 - 0.3 else -0.45), h, f), 0.08, "madera", tin)
    viga(k, (-w / 2, h, f), (w / 2, h, f), 0.15, "madera", tin); k.chapa((-w / 2 - 0.1, h + 0.02, f + 0.45), (w / 2 + 0.1, h + 0.02, f + 0.45), (w / 2 + 0.1, h + 0.62, -0.02), (-w / 2 - 0.1, h + 0.62, -0.02), capa, (0.95, 0.9, 0.85)); k.choque(0, h + 0.1, f / 2, w, 0.3, f + 0.5)


def casona(k, w, d, h, tin, zoc, abierta=True, porche=False, techo="plano", sem=0, atras=True, pisos=1):
    """Casa de pueblo: la fachada en z = 0 mirando a +z, el resto hacia atrás. Devuelve el alto del techo"""
    r = k.r; x0, x1 = -w / 2, w / 2; H = h * pisos; pu = r.uniform(-0.18, 0.18) * w; a0 = w / 2 + pu - 0.6; a1 = a0 + 1.2; fs = [(a0, a1, 0.0, 2.25)]
    for c in (a0 - 2.1, a1 + 0.9):
        if 0.5 < c and c + 1.2 < w - 0.5: fs.append((c, c + 1.2, 1.0, 2.15))
    f2 = [(q[0], q[1], q[2], q[3]) for q in fs]
    for p in range(1, pisos):
        for c in np.arange(1.0, w - 2.0, 2.6): f2.append((c, c + 1.1, p * h + 0.9, p * h + 2.1))
    tr = [(w / 2 - 0.6, w / 2 + 0.6, 0.0, 2.2)] if abierta and atras else []; la = [(d * 0.35, d * 0.35 + 1.1, 1.1, 2.1)]
    cuarto(k, x0, -d, x1, 0, H, 0.3, "yeso" if sem % 3 else "adobe", "yeso", tin, [c * 0.95 for c in tin], f=f2, t=tr, d=la if sem % 2 else (), zocalo=(0.75, zoc))
    for q in f2[1:] if abierta else f2[1:]:
        with k.en(x0 + q[0], q[2], -0.16):
            if abierta or q[2] > 2.5: k.ventana(q[1] - q[0], q[3] - q[2], 2, 1, zoc, roto=True)
            else: tablones(k, q[1] - q[0], q[3] - q[2])
        if not abierta or q[2] < 2.5: k.choque(x0 + (q[0] + q[1]) / 2, q[2], -0.15, q[1] - q[0], q[3] - q[2], 0.2)
    for q in (la if sem % 2 else []):
        with k.en(x1 - 0.16, q[2], -0.3 - q[0], pi / 2): k.ventana(q[1] - q[0], q[3] - q[2], 1, 1, zoc, roto=True) if False else None
    with k.en(x0 + a0, 0, -0.14):
        if abierta: k.puerta(1.2, 2.2, [c * 0.9 for c in zoc], r.uniform(1.5, 2.3))
        else:
            k.puerta(1.2, 2.2, [c * 0.8 for c in zoc], 0.0); k.choque(0.6, 0, 0, 1.2, 2.2, 0.2); viga(k, (-0.15, 0.7, 0.07), (1.35, 1.5, 0.07), 0.14, "tabla", (0.8, 0.66, 0.5)); viga(k, (-0.15, 1.6, 0.08), (1.35, 1.0, 0.08), 0.14, "tabla", (0.7, 0.56, 0.42))
    if abierta: suelo_c(k, x0 + 0.3, -d + 0.3, x1 - 0.3, -0.3)
    if techo == "plano":
        k.losa(x0 + 0.1, -d + 0.1, x1 - 0.1, -0.1, H, 0.22, "cemento", [c * 0.9 for c in tin], paso=2.0, capaA="tabla", tinA=(0.5, 0.40, 0.31))
        for a, b, c, e in ((x0, -0.15, x1, -0.15), (x1 - 0.15, -0.3, x1 - 0.15, -d + 0.3), (x1, -d + 0.15, x0, -d + 0.15), (x0 + 0.15, -d + 0.3, x0 + 0.15, -0.3)): k.muro(a, b, c, e, 0.5, 0.3, "yeso" if sem % 3 else "adobe", None, tin, y=H)
        for x in np.arange(x0 + 0.8, x1 - 0.4, 1.3): k.cil((x, H - 0.35, 0.02), (x, H - 0.35, 0.42), 0.075, n=7, capa="madera", tin=MAD)
    else:
        dos_aguas(k, x0, -d, x1, 0, H, 1.5 + w * 0.08, 0.35, "teja", (1.05, 0.95, 0.9), eje="x" if techo == "x" else "z")
        if techo == "z": [hastial(k, x0, x1, z, H, 1.5 + w * 0.08, 0.3, "yeso" if sem % 3 else "adobe", tin) for z in (-0.15, -d + 0.15)]
        else:
            for x in (x0 + 0.15, x1 - 0.15):
                with k.en(x, 0, -d / 2, pi / 2): hastial(k, -d / 2, d / 2, 0, H, 1.5 + w * 0.08, 0.3, "yeso" if sem % 3 else "adobe", tin)
        k.losa(x0 + 0.25, -d + 0.25, x1 - 0.25, -0.25, H, 0.12, "tabla", (0.55, 0.45, 0.35), paso=2.5)
    if porche: soportal(k, w - 0.3)
    return H


def suelo_c(k, x0, z0, x1, z1, capa="baldosa", tin=(0.85, 0.82, 0.78)): k.rect((x0, 0.035, z1), (x1 - x0, 0, 0), (0, 0, z0 - z1), capa, tin, paso=1.5)


def muebles(k, w, d, q, r):
    """Lo de dentro de una casa: q = variante"""
    x0, x1, z0 = -w / 2 + 0.3, w / 2 - 0.3, -d + 0.3
    if q == 0:
        k.cama(x0 + 0.7, z0 + 1.1, 0, (0.55, 0.30, 0.24)); k.mesa(x1 - 1.0, -2.0, 1.3, botin=1); k.silla(x1 - 1.9, -2.0, 1.4); k.estante(x1 - 1.0, z0 + 0.35, 1.7, 1.9, 0.42, 4, botin=1); k.mete(x0 + 0.5, 0.05, -1.6, 1)
    elif q == 1:
        k.mesa(0, -d / 2, 1.7, 0.78, 0.9, 0.3, botin=1); k.silla(-1.1, -d / 2, 1.5, tirada=True); k.silla(1.1, -d / 2 - 0.3, -1.4); k.nevera(x1 - 0.5, z0 + 0.45); k.estante(x0 + 0.95, z0 + 0.35, 1.6, 2.0, 0.42, 5, botin=1); k.cajon(x0 + 0.6, -1.0, 0.03, 0.7, 0.2); k.mete(x0 + 0.6, 0.6, -1.0)
    elif q == 2:
        k.cama(x1 - 0.7, z0 + 1.1, 0, (0.30, 0.42, 0.50)); k.cama(x0 + 0.7, z0 + 1.1, 0, (0.62, 0.52, 0.30)); k.mesa(0, z0 + 0.5, 0.7, 0.6, 0.5, botin=1); k.caja(x0 + 0.5, 0.03, -1.3, 0.9, 0.5, 0.55, "madera", MADO); k.mete(x0 + 0.5, 0.55, -1.3, 0); k.mete(x1 - 0.8, 0.05, -1.4, 1)
    elif q == 3:          # se defendieron aquí
        k.mesa(0.3, -1.1, 1.6, 0.8, 0.8, 0.2); k.cajon(-1.2, -0.9, 0.03, 0.8, 0.3); k.cajon(-1.1, -0.9, 0.67, 0.6, 0.7); k.estante(x1 - 1.0, z0 + 0.35, 1.7, 1.9, 0.42, 4, botin=1); k.mete(-1.1, 1.16, -0.9, 5); k.silla(1.6, -2.4, 0.7, tirada=True); k.nota(x1 - 0.06, 1.5, -d / 2, -pi / 2)
    k.lampara(0, 2.35, -d / 2, 1.1)


def cantina(k):
    w, d, h = 15.0, 11.0, 3.1; t, z = tinte("c98f6a"), tinte("5a2a20")
    fs = [(1.0, 2.6, 0.9, 2.2), (4.0, 5.6, 0.9, 2.2), (6.6, 8.4, 0.0, 2.4), (9.4, 11.0, 0.9, 2.2), (12.4, 14.0, 0.9, 2.2)]
    k_ = [(1.2, 2.4, h + 0.9, h + 2.1), (4.2, 5.4, h + 0.9, h + 2.1), (6.9, 8.1, h, h + 2.15), (9.6, 10.8, h + 0.9, h + 2.1), (12.6, 13.8, h + 0.9, h + 2.1)]
    cuarto(k, -w / 2, -d, w / 2, 0, 2 * h, 0.3, "tabla", "tabla", (0.86, 0.60, 0.44), (0.66, 0.50, 0.38), f=fs + k_, t=[(1.0, 2.2, 0, 2.2)], d=[(3.0, 4.4, 1.0, 2.1)])
    for q in fs[:2] + fs[3:] + k_[:2] + k_[3:]:
        with k.en(-w / 2 + q[0], q[2], -0.16): k.ventana(q[1] - q[0], q[3] - q[2], 2, 2, z, roto=True)
        k.choque(-w / 2 + (q[0] + q[1]) / 2, q[2], -0.15, q[1] - q[0], q[3] - q[2], 0.2)
    for s in (-1, 1):          # las hojas de vaivén
        with k.en(-w / 2 + 7.5 + s * 0.9, 0.55, -0.12, s * 0.5): [k.caja(-s * 0.42, y, 0, 0.78, 0.10, 0.035, "tabla", (0.75, 0.45, 0.30), sol=False, paso=3) for y in np.arange(0, 1.2, 0.14)]; viga(k, (0, 0, 0), (0, 1.25, 0), 0.06, "madera", MADO); viga(k, (-s * 0.82, 0, 0), (-s * 0.82, 1.25, 0), 0.06, "madera", MADO)
    suelo_c(k, -w / 2 + .3, -d + .3, w / 2 - .3, -.3, "tabla", (0.52, 0.42, 0.33))
    # planta de arriba con el hueco de la escalera al fondo a la izquierda
    k.losa(-w / 2 + .3, -d + 2.1, w / 2 - .3, -.3, h, 0.16, "tabla", (0.58, 0.46, 0.36), paso=1.8); k.losa(-w / 2 + 5.4, -d + .3, w / 2 - .3, -d + 2.1, h, 0.16, "tabla", (0.58, 0.46, 0.36), paso=1.8)
    L_ = tramo(k, -w / 2 + 5.5 - 13 * .33 - .05, -d + 1.15, 0.03, h, 1.35, pi / 2, "tabla", (0.62, 0.48, 0.36), (False, False), 0.24, 0.33); valla(k, (-w / 2 + .4, -d + 2.1), (-w / 2 + 5.3, -d + 2.1), h, (0.5, 0.38, 0.28))
    k.losa(-w / 2 + .1, -d + .1, w / 2 - .1, -.1, 2 * h, 0.2, "chapa_ox", (0.9, 0.85, 0.8), paso=2.5, capaA="tabla", tinA=(0.5, 0.4, 0.3))
    k.muro(-w / 2, -0.1, w / 2, -0.1, 1.5, 0.2, "tabla", "tabla", (0.86, 0.60, 0.44), y=2 * h, alto=lambda s: 1.15 + 0.75 * (abs(s - 0.5) < 0.2)); k.letrero("CANTINA", 4.6, 1.05, 0, 2 * h + 1.0, 0.06, gr=0.06)
    # balcón sobre el soportal
    soportal(k, w - 0.2, 2.6, h - 0.15, (0.62, 0.42, 0.30), 6); k.losa(-w / 2 + .1, 0, w / 2 - .1, 2.7, h + 0.02, 0.12, "tabla", (0.62, 0.5, 0.38), paso=1.8); valla(k, (-w / 2 + .1, 2.65), (w / 2 - .1, 2.65), h + 0.02, (0.55, 0.40, 0.28)); [valla(k, (s * (w / 2 - .1), 0.05), (s * (w / 2 - .1), 2.65), h + 0.02, (0.55, 0.40, 0.28)) for s in (-1, 1)]
    # barra y botellas
    k.caja(4.6, 0, -4.6, 0.7, 1.08, 6.0, "madera", (1.0, 0.72, 0.5)); k.caja(4.6, 1.08, -4.6, 0.9, 0.06, 6.2, "madera", (1.3, 1.0, 0.75), sol=False); k.caja(6.95, 0, -4.6, 0.4, 2.3, 5.6, "madera", (0.8, 0.58, 0.42))
    for i in range(20): k.bote(6.66, -7.2 + i * 0.27, 1.05 + 0.55 * (i % 2), 0.045, 0.28, [(0.2, 0.4, 0.22), (0.5, 0.3, 0.12), (0.7, 0.65, 0.5)][i % 3])
    k.mete(4.6, 1.15, -3.2); k.mete(4.6, 1.15, -6.0); k.mete(5.8, 0.05, -4.4, 1); k.caja(-6.6, 0, -2.0, 0.7, 1.35, 1.6, "madera", (0.7, 0.45, 0.3)); k.rect((-6.24, 0.78, -1.3), (0, 0, -1.4), (0, 0.1, 0), "yeso", (1.2, 1.2, 1.15), paso=3)
    for x, zz, a in ((-3.4, -3.0, 0.2), (0.6, -3.4, 0.9), (-3.0, -6.4, 0.5), (1.0, -7.6, 1.4)):
        k.cil((x, 0.72, zz), (x, 0.78, zz), 0.6, n=12, capa="madera", tin=(1.0, 0.75, 0.55)); k.cil((x, 0, zz), (x, 0.72, zz), 0.07, n=7, capa="madera", tin=MADO); k.choque(x, 0, zz, 0.9, 0.78, 0.9)
        for j in range(3): b = a + j * 2.1; k.silla(x + np.sin(b) * 1.0, zz + np.cos(b) * 1.0, b + pi, tirada=(j == 1))
    k.mete(-3.4, 0.8, -3.0); k.mete(1.0, 0.8, -7.6)
    for x in (-3.0, 2.0): k.lampara(x, 2.5, -4.5, 1.4)
    # arriba: dos cuartos y lo bueno
    k.muro(1.4, -0.3, 1.4, -7.4, h - 0.2, 0.14, "tabla", "tabla", (0.7, 0.54, 0.42), y=h, huecos=[(4.4, 5.5, 0, 2.1)])
    with k.en(0, h, 0): k.cama(5.6, -5.0, 0, (0.55, 0.20, 0.22), 1.4); k.cama(3.0, -7.4, pi / 2, (0.35, 0.45, 0.42)); k.caja(6.6, 0, -1.4, 0.9, 1.9, 0.6, "madera", MADO); k.mete(5.4, 0.55, -4.9, 2); k.mete(-5.6, 0.04, -1.6, 1); k.mesa(-3.2, -2.0, 1.4, botin=0); k.mete(-3.2, 0.8, -2.0, 5); k.silla(-3.0, -3.1, 0.2)
    k.lampara(-2, 2 * h - 0.6, -4, 1.0); k.lampara(4.6, 2 * h - 0.6, -4, 1.0)


def cuartel(k):
    w, d, h = 12.0, 10.0, 3.6; t, z = tinte("a9b7bd"), tinte("1f3a5a")
    cuarto(k, -w / 2, -d, w / 2, 0, h, 0.4, "hormigon", "yeso", t, (0.84, 0.86, 0.84), f=[(1.0, 2.4, 1.1, 2.3), (4.0, 5.4, 0, 2.3), (7.0, 8.4, 1.1, 2.3), (9.6, 11.0, 1.1, 2.3)], zocalo=(1.0, z)); suelo_c(k, -w / 2 + .4, -d + .4, w / 2 - .4, -.4)
    for a in (1.0, 7.0, 9.6):
        with k.en(-w / 2 + a, 1.1, -0.2): k.ventana(1.4, 1.2, 2, 1, z, roto=True, rejas=True)
        k.choque(-w / 2 + a + .7, 1.1, -0.2, 1.4, 1.2, 0.2)
    with k.en(-w / 2 + 4.0, 0, -0.2): k.puerta(1.4, 2.25, z, 1.9)
    k.losa(-w / 2 - .2, -d - .2, w / 2 + .2, .5, h + .25, .25, "hormigon", t, paso=2.5); k.letrero("CUARTEL", 3.4, 0.85, -0.6, h - 0.6, 0.06, gr=0.06)
    # la reja de la celda y la celda
    for x in np.arange(1.4, 5.5, 0.16):
        if not 2.6 < x < 3.6: k.cil((x, 0.03, -5.2), (x, 2.7, -5.2), 0.018, n=5, tin=(0.25, 0.25, 0.26), tapas=(False, False))
    for y in (0.15, 1.3, 2.6): k.caja(3.5, y, -5.2, 4.2, 0.05, 0.05, "metal", (0.25, 0.25, 0.26), sol=False, paso=3)
    k.choque(2.0, 0, -5.2, 1.3, 2.7, 0.1); k.choque(4.6, 0, -5.2, 2.0, 2.7, 0.1); k.muro(1.3, -5.0, 1.3, -d + .4, h, 0.2, "yeso", "yeso", (0.84, 0.86, 0.84)); k.muro(5.6, -5.2, 1.4, -5.2, h - 2.72, 0.2, "yeso", "yeso", (0.84, 0.86, 0.84), y=2.72)
    k.cama(4.8, -8.4, 0, (0.5, 0.5, 0.48)); k.mete(2.3, 0.05, -8.6, 1); k.mete(4.8, 0.52, -8.2, 0)
    # el armero
    k.caja(-3.2, 0.03, -d + .62, 2.6, 2.1, 0.42, "metal", (0.32, 0.38, 0.40)); k.rect((-4.4, 0.95, -d + .84), (2.4, 0, 0), (0, 1.0, 0), "goma", (0.15, 0.15, 0.16)); k.caja(-3.2, 0.86, -d + .95, 2.5, 0.05, 0.3, "metal", (0.4, 0.44, 0.46), sol=False)
    k.mete(-3.5, 0.93, -d + .96, 4); k.mete(-2.4, 0.93, -d + .96, 5)
    k.mesa(-3.4, -3.6, 1.8, 0.8, 0.9, 0.1, botin=1); k.silla(-3.4, -4.6, 0); k.mesa(0.0, -6.8, 1.5, 0.8, 0.8, pi / 2, botin=1); k.papel("mapa", 1.1, 0.8, -5.58, 1.8, -5.0, pi / 2); k.estante(0.3, -d + .7, 1.5, 2.0, .42, 5, botin=1); k.nota(-3.4 + .5, 0.86, -3.4) if False else None
    k.lampara(-3, 2.8, -4.5, 1.4); k.lampara(3.4, 2.8, -3, 1.0); k.cajon(3.6, -1.6, 0.03, 0.9, 0.2); k.cajon(4.6, -1.8, 0.03, 0.7, 0.7); k.mete(3.6, 0.78, -1.6, 0)


def tienda(k, letra, t, z, estantes, arma=False, alto=3.4):
    w, d = 11.0, 9.5; cuarto(k, -w / 2, -d, w / 2, 0, alto, 0.3, "yeso", "yeso", t, (0.88, 0.85, 0.78), f=[(0.8, 3.8, 0.8, 2.4), (4.7, 6.1, 0, 2.3), (7.0, 10.2, 0.8, 2.4)], t=[(1.0, 2.2, 0, 2.2)], zocalo=(0.7, z)); suelo_c(k, -w / 2 + .3, -d + .3, w / 2 - .3, -.3)
    for a, b in ((0.8, 3.8), (7.0, 10.2)):
        with k.en(-w / 2 + a, 0.8, -0.16): k.ventana(b - a, 1.6, 3, 1, z, roto=True)
        k.choque(-w / 2 + (a + b) / 2, .8, -.15, b - a, 1.6, .2)
    with k.en(-w / 2 + 4.7, 0, -0.14): k.puerta(1.4, 2.25, z, 2.0)
    k.losa(-w / 2 + .1, -d + .1, w / 2 - .1, -.1, alto, .2, "cemento", t, paso=2.5, capaA="tabla", tinA=(.5, .4, .3)); k.muro(-w / 2, -.15, w / 2, -.15, 1.2, .3, "yeso", "yeso", t, y=alto, alto=lambda s: .7 + .6 * (abs(s - .5) < .3)); k.letrero(letra, 5.0, .95, 0, alto + .55, .05, gr=.06); soportal(k, w - .2, 2.0, 2.65)
    k.caja(-1.0, 0, -6.2, 6.0, 1.0, .7, "madera", (1.0, .74, .52)); k.caja(-1.0, 1.0, -6.2, 6.2, .05, .85, "madera", (1.3, 1.0, .75), sol=False)
    for i in range(estantes): k.estante(-3.6 + i * 2.1, -d + .6, 1.9, 2.1, .44, 5, botin=1)
    k.estante(4.6, -3.2, 2.4, 2.0, .44, 5, -pi / 2, botin=1); k.estante(-4.8, -3.0, 2.4, 2.0, .44, 5, pi / 2, botin=1); k.lampara(0, 2.7, -3.6, 1.5)
    if arma:
        k.mete(-1.4, 1.06, -6.2, 4); k.mete(.6, 1.06, -6.2, 5); k.mete(-4.7, .05, -7.8, 5)
        for i in range(7): k.cil((-3.0 + i * .5, 1.1, -d + .36), (-3.0 + i * .5, 2.3, -d + .34), .02, n=5, tin=(.3, .3, .32)) if False else None
    else: k.mete(-2.0, 1.06, -6.2); k.mete(.8, 1.06, -6.2)
    k.mete(3.4, .05, -7.6, 1)


def iglesia(k):
    w, d, h = 11.0, 19.0, 7.0; t, z = tinte("ece2cc"), tinte("9a6a48"); g = .5
    cuarto(k, -w / 2, -d, w / 2, 0, h, g, "yeso", "yeso", t, (0.9, 0.86, 0.78), f=[(4.3, 6.7, 0, 3.4)], d=[(q, q + 1.0, 3.2, 5.4) for q in (2.6, 6.2, 9.8, 13.4)], i=[(q, q + 1.0, 3.2, 5.4) for q in (4.6, 8.2, 11.8, 15.4)], zocalo=(1.1, z)); suelo_c(k, -w / 2 + .5, -d + .5, w / 2 - .5, -.5, "baldosa", (.9, .82, .72))
    hastial(k, -w / 2, w / 2, -g / 2, h, 2.9, g, "yeso", t); hastial(k, -w / 2, w / 2, -d + g / 2, h, 2.9, g, "yeso", t); dos_aguas(k, -w / 2, -d + .2, w / 2, -.2, h, 2.9, .4, "teja", (1.05, .95, .9))
    for zz in np.arange(-d + 2.5, -1, 3.0): viga(k, (-w / 2 + .4, h - .1, zz), (w / 2 - .4, h - .1, zz), .26, "madera", MADO); viga(k, (-w / 2 + .4, h - .1, zz), (0, h + 2.5, zz), .18, "madera", MADO); viga(k, (w / 2 - .4, h - .1, zz), (0, h + 2.5, zz), .18, "madera", MADO)
    k.cil((0, 4.9, .02), (0, 4.9, .1), .95, n=20, capa="goma", tin=(.12, .11, .12)); k.aro((0, 4.9, .08), (0, 0, 1), 1.0, .14, 20, 6, "yeso", z)
    for s in (-1, 1): k.caja(s * 1.45, 0, .1, .5, 3.7, .5, "yeso", z);
    k.caja(0, 3.5, .1, 3.6, .45, .55, "yeso", z, sol=False)
    with k.en(-1.2, 0, -.2): k.puerta(1.18, 3.3, (.5, .36, .26), 1.9)
    with k.en(1.2, 0, -.2, pi): k.puerta(1.18, 3.3, (.5, .36, .26), 0.0, mano=1); k.choque(.6, 0, 0, 1.2, 3.3, .2)
    for i in range(6):          # los bancos, alguno volcado
        for s in (-1, 1):
            if i == 3 and s > 0: continue
            with k.en(s * 2.5, 0, -3.4 - i * 1.7, k.r.uniform(-.12, .12)): k.caja(0, .42, 0, 2.9, .06, .42, "madera", (.95, .7, .5), sol=False); k.caja(0, .5, -.2, 2.9, .5, .05, "madera", (.95, .7, .5), sol=False); [k.caja(q, 0, 0, .07, .92, .44, "madera", MADO, sol=False, paso=3) for q in (-1.38, 1.38)]; k.choque(0, 0, 0, 2.9, .5, .45); k.choque(0, .5, -.2, 2.9, .45, .08)
    k.losa(-w / 2 + .5, -d + .5, w / 2 - .5, -d + 4.2, .3, .3, "baldosa", (.95, .9, .8)); k.caja(0, .3, -d + 2.2, 2.6, 1.0, .9, "yeso", (1.05, 1.0, .9)); k.caja(0, 1.3, -d + 2.2, 2.8, .07, 1.1, "lona", (1.2, 1.15, 1.05), sol=False); k.caja(0, .3, -d + .75, 4.4, 4.6, .3, "madera", (1.1, .8, .45)); k.caja(0, 2.6, -d + .95, .16, 1.9, .1, "madera", MADO, sol=False); k.caja(0, 3.75, -d + .95, 1.1, .16, .1, "madera", MADO, sol=False)
    k.mete(0, 1.4, -d + 2.2, 2); k.mete(-3.6, .35, -d + 1.6, 1); k.mete(3.6, .35, -d + 1.6, 5); k.nota(.7, 1.385, -d + 2.0) if False else None
    for s in (-.9, .9): k.cil((s, 1.37, -d + 2.2), (s, 1.75, -d + 2.2), .03, n=6, capa="yeso", tin=(1.2, 1.15, 1.0))
    for zz in (-5, -12): k.lampara(0, 5.0, zz, 2.0)
    # la torre, pegada a la derecha, con su escalera hasta la campana
    W = 4.6; H = 13.5
    with k.en(w / 2 + W / 2 - .25, 0, -2.3):
        q = W / 2; cuarto(k, -q, -q, q, q, H, .4, "yeso", "yeso", t, (.85, .8, .72), i=[(1.4, 2.6, 0, 2.3)] if False else (), f=[(1.7, 2.9, 0, 2.3), (1.8, 2.8, 10.9, 13.0)], d=[(1.4, 2.4, 10.9, 13.0)], t=[(1.8, 2.8, 10.9, 13.0)], zocalo=(1.1, z))
        y = .03; m = W - .8; pz = .95; xa = m / 2 - pz / 2          # escalera cuadrada por dentro: cuatro tramos por vuelta
        esq = [(-xa, xa), (-xa, -xa), (xa, -xa), (xa, xa)]; lados = [((-xa, xa - pz / 2), pi), ((-xa + pz / 2, -xa), pi / 2), ((xa, -xa + pz / 2), 0.0), ((xa - pz / 2, xa), -pi / 2)]; sub = 1.3; n = 0
        while y < 10.0:
            (sx, sz), a = lados[n % 4]; L_ = m - 2 * pz; tramo(k, sx, sz, y, y + sub, pz, a, "tabla", (.60, .47, .36), (False, False), .26, L_ / 5); y += sub; cx, cz = esq[(n + 1) % 4]; k.losa(cx - pz / 2, cz - pz / 2, cx + pz / 2, cz + pz / 2, y, .1, "tabla", (.55, .43, .33)); n += 1
        k.fin_torre = (n, y)
        k.losa(-q + .4, -q + .4, q - .4, q - .4 - pz - .15, y + .0, .14, "tabla", (.58, .46, .35)) if False else None
        cx, cz = esq[n % 4]; k.losa(-m / 2 + (pz if cx > 0 else 0) * 0, -m / 2, m / 2, m / 2, y, .01, "tabla", B) if False else None
        # el piso de la campana: abierto sobre el último tramo, su rellano y el final del anterior (si no, se da uno en la cabeza)
        e = m / 2; u = xa - pz / 2; tq = dict(gr=.12, capa="tabla", tin=(.58, .46, .35)); k.losa(-e, -e, -u, e, y, **tq); k.losa(-u, -e, u, u, y, **tq); k.losa(u, -e, e, u - 1.15, y, **tq)
        valla(k, (-u, u), (u, u), y, (.5, .4, .3)); valla(k, (u, u), (u, u - 1.15), y, (.5, .4, .3))
        for yy in (y,): k.mete(0.2, yy + .03, 0.1, 2)
        k.cil((0, 13.15, 0), (0, 12.42, 0), .18, .42, 14, "metal", (.62, .5, .28), brillo=.4); viga(k, (-q + .3, 13.22, 0), (q - .3, 13.22, 0), .2, "madera", MADO)
        for a in range(4):
            with k.en(0, 0, 0, a * pi / 2):
                e_ = q + .35; no = np.array([0, e_, 2.9]) / np.hypot(e_, 2.9); P = [(-e_, H, e_), (e_, H, e_), (0, H + 2.9, 0), (-e_ / 2, H + 1.45, e_ / 2), (e_ / 2, H + 1.45, e_ / 2), (0, H, e_)]
                for s in (1, -1): k.pon(P, np.tile(no * s, (6, 1)), [[p[0] / 3, -p[1] / 2.2] for p in P], [(0, 5, 3), (5, 4, 3), (5, 1, 4), (3, 4, 2)], "teja", (1.05, .95, .9))
                k.caja(0, H - .22, e_ - .12, 2 * e_, .24, .24, "yeso", t, sol=False, paso=3)
        k.caja(0, H + 2.8, 0, .1, 1.3, .1, "metal", (.3, .3, .3), sol=False, paso=3); k.caja(0, H + 3.6, 0, .7, .1, .1, "metal", (.3, .3, .3), sol=False, paso=3); k.choque(0, H, 0, W, .3, W)


def garaje(k):
    w, d, h = 12.0, 9.0, 3.9; t, z = tinte("dba98c"), tinte("8a5a2a"); cuarto(k, -w / 2, -d, w / 2, 0, h, .25, "ladrillo", "ladrillo", (1.25, 1.1, 1.0), (1.1, 1.0, .9), f=[(.8, 4.6, 0, 3.2), (5.2, 9.0, 0, 3.2), (9.8, 11.0, 0, 2.2)]); suelo_c(k, -w / 2 + .25, -d + .25, w / 2 - .25, 0, "cemento", (.7, .7, .7))
    k.chapa((-w / 2 - .2, h + .1, .4), (w / 2 + .2, h + .1, .4), (w / 2 + .2, h + .8, -d - .3), (-w / 2 - .2, h + .8, -d - .3), "chapa_ox"); k.choque(0, h, -d / 2, w, .3, d); k.letrero("GARAJE", 3.6, .9, -1.1, h - .28, .18, gr=.06)
    with k.en(-w / 2 + 5.2, 2.0, -.12): k.rect((0, 0, 0), (3.8, 0, 0), (0, 1.2, 0), "chapa", (.7, .8, .75), dos=True)
    k.banco(-2.6, -d + .7, 3.0, botin=2); k.estante(2.0, -d + .6, 2.0, 2.1, .45, 5, botin=1); k.pila(4.8, -7.6, 5); k.pila(5.1, -6.8, 3); k.barril(-5.2, -7.9); k.barril(-5.2, -7.2, tin=(.2, .36, .5)); k.mete(4.4, .05, -3.4, 1); k.mete(-4.9, .05, -4.6, 3); k.mete(1.0, .05, -6.4, 1)
    for x in (.6, 2.6): k.caja(x, 0, -4.0, .5, .32, 2.4, "metal", tinte("c0392b"))
    pecio(k, 1.6, -4.0, 0, .45); k.lampara(-2, 3.2, -4.5, 1.6)


def fuente(k):
    k.cil((0, 0, 0), (0, .55, 0), 3.3, n=20, capa="bloques", tin=(1.0, .95, .88), tapas=(False, False)); k.cil((0, .55, 0), (0, .551, 0), 3.3, n=20, capa="bloques", tin=(1.05, 1.0, .92)); k.cil((0, .3, 0), (0, .552, 0), 2.85, n=20, capa="cemento", tin=(.55, .5, .42))
    for a in range(8):
        with k.en(0, 0, 0, a * pi / 4): k.choque(0, 0, 2.95, 2.5, .56, .7)
    k.cil((0, .5, 0), (0, 1.9, 0), .38, .28, 10, "bloques", (1.0, .95, .88)); k.cil((0, 1.9, 0), (0, 2.15, 0), .5, 1.25, 14, "bloques", (1.0, .95, .88)); k.cil((0, 2.15, 0), (0, 3.0, 0), .2, .14, 8, "bloques", (1.0, .95, .88)); k.bola((0, 3.15, 0), .26, "bloques", (1.0, .95, .88), 10, 7); k.choque(0, 0, 0, .9, 3, .9)


def poste_luz(k, x, z, a=0.0):
    k.cil((x, 0, z), (x, 7.2, z), .11, .08, 7, "madera", (.75, .6, .48)); k.choque(x, 0, z, .24, 5, .24)
    with k.en(x, 6.7, z, a): viga(k, (-.9, 0, 0), (.9, 0, 0), .11, "madera", (.7, .55, .44)); [k.cil((q, .05, 0), (q, .22, 0), .035, n=5, capa="yeso", tin=(.9, .95, .95)) for q in (-.8, 0, .8)]


def cable(k, a, b, cae=.9):
    a, b = np.array(a, float), np.array(b, float); p = [a + (b - a) * t - [0, 4 * cae * t * (1 - t), 0] for t in np.linspace(0, 1, 7)]
    for q, w in zip(p[:-1], p[1:]): k.cil(q, w, .014, n=3, capa="goma", tin=(.3, .3, .3), tapas=(False, False))


def sacos(k, x, z, n=5, filas=3, a=0.0):
    with k.en(x, 0, z, a):
        for f in range(filas):
            for i in range(n - f % 2):
                q = k.r.uniform(.82, 1.06); c = np.array([(i - (n - 1 - f % 2) / 2) * .60, .10 + f * .17, k.r.uniform(-.03, .03)]); u = np.linspace(0, 2 * pi, 9); R_ = [(0.02, .0), (.75, .62), (1, 1), (.75, .62), (.02, 0)]
                G = [[c + [lx, np.sin(t) * .105 * e, np.cos(t) * .22 * e ** .5] for t in u] for lx, e in ((-.335, .18), (-.29, .8), (-.12, 1.0), (.12, 1.0), (.29, .8), (.335, .18))]; tela(k, G, "lona", (.88 * q, .74 * q, .54 * q))
                for lx, s in ((-.335, -1), (.335, 1)): k.pon([c + [lx, np.sin(t) * .019, np.cos(t) * .093] for t in u[:-1]], np.tile([s, 0, 0], (8, 1)), np.zeros((8, 2)), [(0, i_, i_ + 1) for i_ in range(1, 7)], "lona", (.7 * q, .58 * q, .42 * q))
        k.choque(0, 0, 0, n * .60, filas * .17 + .06, .42)


def cruz(k, x, z, h=1.3, a=0.0, piedra=False):
    with k.en(x, 0, z, a, None):
        if piedra: k.caja(0, 0, 0, .7, h * .75, .16, "bloques", (.95, .93, .9)); k.cil((0, h * .75, -.08), (0, h * .75, .08), .35, n=10, capa="bloques", tin=(.95, .93, .9))
        else: viga(k, (0, 0, 0), (k.r.uniform(-.1, .1), h, 0), .09, "madera", (.7, .56, .44)); viga(k, (-.36, h * .68, 0), (.36, h * .68 + k.r.uniform(-.1, .1), 0), .08, "madera", (.7, .56, .44))
        k.bola((0, -.05, .9), (.42, .2, .95), "adobe", (.85, .75, .65), n=8, m=4, corte=.5)


def hoguera(k, x, z):          # un bidón con fuego: se ve de noche desde lejos
    k.barril(x, z, tin=(.35, .26, .2)); k.cil((x, .86, z), (x, .9, z), .25, n=10, capa="goma", tin=(.9, .35, .1), emite=1.0); k.serv.append(["antorcha", *k.w([x, .95, z]), 0.0])


def pueblo():
    k = K(71); k.paso = 2.0; r = k.r; E, O = -pi / 2, pi / 2
    # --- calle Mayor (x = 0), de la entrada a la plaza
    with k.en(-4.9, 0, 0.0, O): cantina_ = None
    with k.en(5.2, 0, 4.0, E): cantina(k)
    with k.en(-5.2, 0, 8.6, O): cuartel(k)
    with k.en(5.2, 0, 31.0, E): tienda(k, "ARMERÍA", tinte("c4a37e"), tinte("44603f"), 2, True)
    with k.en(-5.2, 0, 31.4, O): tienda(k, "ULTRAMARINOS", tinte("d8c9a0"), tinte("3f6f78"), 3)
    with k.en(-5.2, 0, -3.6, O): casona(k, 10.0, 8.5, 3.3, CAL[3], ZOC[1], True, True, "plano", 1); muebles(k, 10.0, 8.5, 1, r)
    with k.en(5.2, 0, 43.6, E): casona(k, 10.0, 8.5, 3.2, CAL[2], ZOC[0], False, True, "z", 2)
    with k.en(-5.2, 0, 43.8, O): casona(k, 10.4, 8.5, 3.2, CAL[1], ZOC[2], True, False, "plano", 3); muebles(k, 10.4, 8.5, 3, r)
    # --- la calle de atrás de cada lado (x = ±30): casas que miran a ella por las dos aceras
    for sx, l in ((1, ((39.0, 9.5, True, "plano", 0), (27.4, 9.0, False, "x", 1), (10.4, 10.0, True, "x", 2), (-1.6, 9.6, False, "plano", 3))), (-1, ((38.0, 10.0, False, "x", 4), (27.0, 9.0, True, "plano", 5), (9.6, 10.0, False, "plano", 6)))):
        for i, (z, w, ab, te, c) in enumerate(l):
            with k.en(sx * 26.6, 0, z, O if sx > 0 else E): casona(k, w, 7.6, 3.1, CAL[c % 8], ZOC[c % 5], ab, False, te, c + 1, atras=True); (muebles(k, w, 7.6, (i + (sx > 0)) % 3, r) if ab else None)
    for sx, l in ((1, ((33.0, 10.0, False, "x", 5), (11.0, 11.0, True, "plano", 7))), (-1, ((36.0, 10.0, True, "x", 1), (21.0, 9.0, False, "plano", 2), (-4.0, 10.0, True, "plano", 6)))):
        for i, (z, w, ab, te, c) in enumerate(l):
            with k.en(sx * 33.4, 0, z, E if sx > 0 else O): casona(k, w, 8.0, 3.2, CAL[c % 8], ZOC[(c + 2) % 5], ab, ab, te, c, atras=False); (muebles(k, w, 8.0, (i + 2) % 4, r) if ab else None)
    with k.en(-26.6, 0, -3.4, E): garaje(k)
    # --- la plaza: la fuente, la iglesia al fondo, farmacia y otra casa a los lados
    with k.en(0, 0, -22.0): fuente(k)
    with k.en(-1.6, 0, -35.5): iglesia(k)
    with k.en(-15.5, 0, -23.0, O): tienda(k, "FARMACIA", tinte("e6d5b4"), tinte("44603f"), 3)
    with k.en(15.5, 0, -24.0, E): casona(k, 11.0, 8.5, 3.1, CAL[7], ZOC[3], True, True, "plano", 4, pisos=1); muebles(k, 11.0, 8.5, 0, r)
    for x, z in ((-9.5, -15.5), (9.5, -15.5), (-9.0, -30.5), (9.6, -30.0)): palmera(k, x, z, r.uniform(5.5, 7.5), r.uniform(0, 6)); k.caja(x, 0, z, 1.5, .4, 1.5, "bloques", (1.0, .95, .88))
    for x, z, a in ((-5.4, -18.0, .6), (5.6, -18.2, -.6), (-5.6, -26.6, 2.4)):
        with k.en(x, 0, z, a): k.caja(0, .42, 0, 1.9, .07, .5, "madera", MAD, sol=False); [k.caja(s * .8, 0, 0, .1, .42, .45, "metal", (.3, .3, .3), sol=False, paso=3) for s in (-1, 1)]; k.choque(0, 0, 0, 1.9, .5, .5)
    # --- lo que quedó en las calles: barricadas, coches, carros
    with k.en(0, 0, 55.0):
        for s in (-1, 1): viga(k, (s * 5.2, 0, 0), (s * 5.2, 5.0, 0), .26, "madera", MAD); k.choque(s * 5.2, 0, 0, .3, 5, .3)
        viga(k, (-5.9, 4.9, 0), (5.9, 4.9, 0), .24, "madera", MAD); k.letrero("LAS ÁNIMAS", 6.4, 1.2, 0, 4.1, .08, gr=.06, dos=True); k.cil((-2.2, 4.8, .08), (-2.2, 4.6, .08), .012, n=3); k.letrero("NO ENTRÉIS", 2.6, .8, -3.6, 1.7, .22, .08, gr=.05)
    for x, z, a, c in ((2.6, 47.0, .5, "a8432e"), (-2.4, 24.6, 1.3, "8a8f94"), (-30.6, 16.0, .2, "6f8a4a"), (30.2, 20.6, 1.0, "c79a3a"), (11.0, 20.4, 1.7, "3f6f8f"), (-15.0, 19.4, 1.35, "e0d6b8"), (3.0, -12.4, 1.9, "5a3a5a"), (29.2, -12.0, .1, "b8683a")): pecio(k, x, z, a)
    for x, z, n, a in ((-2.8, 50.2, 5, .1), (.9, 13.6, 5, -.2), (-3.6, -12.8, 4, .3), (18.0, 17.6, 4, 1.4), (-20.0, 22.6, 4, 1.7)): sacos(k, x, z, n, 3, a)
    for x, z, a in ((3.4, 12.8, .3), (-3.6, 38.6, .8), (-9.4, 21.6, .2), (20.4, 22.0, .5), (-28.0, 32.2, 1.1), (32.4, 2.0, .7), (-12.4, -13.0, .4)): k.cajon(x, z, 0, r.uniform(.7, 1.0), a)
    for x, z in ((3.7, 36.9), (-3.8, 18.6), (-31.8, 6.0), (27.8, 33.4), (12.6, -16.0), (-12.0, -31.4)): k.barril(x, z, tin=[(.55, .25, .16), (.2, .36, .5), (.5, .42, .2)][r.integers(3)])
    for x, z in ((2.4, 20.6), (-6.6, -15.4), (7.2, -29.6), (-29.4, 23.4), (29.2, 8.4)): hoguera(k, x, z)
    for x, z in ((3.4, -28.8), (-20.6, 15.8), (15.6, 21.8), (-4.0, 28.0)):          # carros de madera
        with k.en(x, 0, z, r.uniform(0, 6)):
            k.caja(0, .7, 0, 1.3, .08, 2.4, "tabla", MAD, sol=False); [k.caja(s * .65, .78, 0, .05, .4, 2.4, "tabla", MADO, sol=False) for s in (-1, 1)]; viga(k, (-.4, .7, 1.2), (-.3, .05, 3.0), .07, "madera", MADO); viga(k, (.4, .7, 1.2), (.3, .05, 3.0), .07, "madera", MADO)
            for s in (-1, 1): k.aro((s * .78, .6, -.1), (1, 0, 0), .54, .06, 14, 5, "madera", MADO); [k.cil((s * .78, .6, -.1), (s * .78, .6 + .54 * np.cos(q), -.1 + .54 * np.sin(q)), .022, n=4, capa="madera", tin=MADO, tapas=(False, False)) for q in np.arange(0, 6.28, .785)]
            k.choque(0, 0, 0, 1.5, 1.15, 2.5)
    pz = [(4.4, 50.5), (4.4, 24.4), (4.4, -11.6), (-13.5, -15.0)]; [poste_luz(k, x, z) for x, z in pz]
    for (a, b), (c, d) in zip(pz[:-1], pz[1:]): [cable(k, (a + q, 6.9, b), (c + q, 6.9, d), 1.1) for q in (-.8, 0, .8)]
    for z, c0 in ((40.5, 0), (26.8, 2), (10.6, 1), (-9.0, 3), (-16.6, 0)):
        co = [(.75, .18, .22), (.95, .72, .20), (.18, .52, .55), (.55, .24, .52), (.90, .88, .80)]; a, b = np.array([-4.7, 3.9, z]), np.array([4.7, 4.0, z + 1.2]); p = [a + (b - a) * t - [0, 2.4 * t * (1 - t), 0] for t in np.linspace(0, 1, 15)]
        for i, (q, w) in enumerate(zip(p[:-1], p[1:])):
            k.cil(q, w, .008, n=3, capa="goma", tin=(.6, .5, .4), tapas=(False, False))
            if k.r.random() < .8: m = (w - q) * .86; d = np.array([k.r.uniform(-.05, .05), -.44, k.r.uniform(-.14, .14)]); k.rect(q + m * .08 + d, m, -d, "lona", co[(i + c0) % 5], dos=True, paso=3)
    # tapias que cierran los patios, con sus pasos
    for x0, z0, x1, z1 in ((14.4, 25.6, 18.9, 25.6), (14.6, 48.6, 19.0, 44.0), (-14.0, 48.8, -19.0, 43.2), (-14.8, 15.6, -19.0, 15.2), (16.4, 15.8, 19.0, 15.6)): k.muro(x0, z0, x1, z1, 1.9, .3, "adobe", "adobe", (1.0, .92, .84), alto=lambda s: 1.7 + .25 * np.sin(s * 17))
    for x, z, R_ in ((17.0, 33.0, 2.0), (-16.5, 2.5, 2.2), (16.6, -14.0, 2.0)): escombros(k, x, z, R_, 9)
    # molino de viento y depósito
    with k.en(-46.0, 0, 20.0):
        for s in (-1, 1):
            for t in (-1, 1): viga(k, (s * 1.5, 0, t * 1.5), (s * .25, 10.5, t * .25), .12, "metal", (.5, .48, .45)); k.choque(s * 1.45, 0, t * 1.45, .2, 3, .2)
        for y in (2.5, 5.0, 7.5): q = 1.5 - y * .119; [viga(k, (a * q, y, b * q), (c * q, y, d * q), .07, "metal", (.5, .48, .45)) for a, b, c, d in ((-1, -1, 1, -1), (1, -1, 1, 1), (1, 1, -1, 1), (-1, 1, -1, -1))]
        for i in range(14):
            a = i * pi / 7; u = np.array([np.sin(a), np.cos(a)]); v = np.array([np.cos(a), -np.sin(a)]); P = [(u[0] * .5 - v[0] * .12, 10.7 + u[1] * .5 - v[1] * .12, .55), (u[0] * .5 + v[0] * .12, 10.7 + u[1] * .5 + v[1] * .12, .65), (u[0] * 1.9 + v[0] * .3, 10.7 + u[1] * 1.9 + v[1] * .3, .72), (u[0] * 1.9 - v[0] * .3, 10.7 + u[1] * 1.9 - v[1] * .3, .5)]; k.chapa(*P, "chapa", (.8, .78, .74))
        k.chapa((-.03, 10.5, -.4), (-.03, 10.3, -2.6), (-.03, 11.5, -2.6), (-.03, 10.9, -.4), "chapa_ox"); k.cil((3.4, 0, 1.0), (3.4, 1.6, 1.0), 1.5, n=16, capa="chapa_ox", sol=True); k.mete(1.2, .05, 3.2, 1)
    # el cementerio
    with k.en(41.0, 0, -22.0):
        for i in range(5):
            for j in range(3): cruz(k, -5.0 + i * 2.5 + r.uniform(-.2, .2), -4.6 + j * 3.6, r.uniform(1.0, 1.5), r.uniform(-.15, .15), (i + j) % 3 == 0) if (i, j) != (2, 1) else None
        for a in ((-7.4, -7.4, 7.0, -7.4), (7.0, -7.4, 7.0, 6.6), (-7.4, 6.6, -2.0, 6.6), (1.6, 6.6, 7.0, 6.6)): k.muro(*a, 1.1, .3, "adobe", "adobe", (1.0, .92, .84), alto=lambda s: 1.0 + .18 * np.sin(s * 23))
        k.caja(0, -.02, -1.0, 1.1, .1, 2.1, "goma", (.12, .1, .09), sol=False); k.bola((1.3, 0, -1.0), (.7, .5, 1.1), "adobe", (.85, .75, .65), n=9, m=4, corte=.5); k.caja(0, .02, -.9, .75, .3, 1.8, "madera", (.8, .6, .42), a=.1); k.mete(0, .34, -.9, 2)
    for x, z in ((-12.0, 52.0), (13.0, 53.0), (-40.0, 5.0), (41.0, 23.0)): palmera(k, x, z, r.uniform(5, 7), r.uniform(0, 6))
    return k


# ------------------------------------------------------------------ polvorín

def hangar(k, L_, R=3.6, tin=(.62, .66, .55), abierto=True, n=14):
    """Nave de chapa de medio cilindro a lo largo de z; la boca en z = L/2"""
    a = np.linspace(0, pi, n + 1); G = [[(-np.cos(t) * R, np.sin(t) * R * .98, z) for t in a] for z in np.linspace(L_ / 2, -L_ / 2, 6)]; tela(k, G, "chapa", tin, dos=True, inv=True, dentro=[c * .8 for c in tin])
    for s in (-1, 1): k.choque(s * (R - .15), 0, 0, .4, 1.9, L_); k.choque(s * (R - .75), 1.8, 0, .9, .9, L_)
    k.choque(0, R - .5, 0, R * 1.2, .6, L_)
    for z, sg, ab in ((L_ / 2 - .1, 1, abierto), (-L_ / 2 + .1, -1, False)):
        for i in range(n):
            x0, x1 = -np.cos(a[i]) * R * .99, -np.cos(a[i + 1]) * R * .99; y0, y1 = np.sin(a[i]) * R * .96, np.sin(a[i + 1]) * R * .96; ba = 2.7 if ab and abs((x0 + x1) / 2) < 1.9 else 0.0
            if max(y0, y1) <= ba: continue
            P = np.array([(x0, min(ba, y0), z), (x1, min(ba, y1), z), (x1, y1, z), (x0, y0, z)]); [k.pon(P, np.tile([0, 0, q], (4, 1)), P[:, :2] / 1.5, [(0, 1, 2), (0, 2, 3)], "chapa_ox", tin) for q in (1, -1)]
        if ab: [k.choque(s * (R + 1.9) / 2, 0, z, R - 1.9, 2.6, .15) for s in (-1, 1)]; k.choque(0, 2.7, z, 3.8, .9, .15)
        else: k.choque(0, 0, z, 2 * R, 3.2, .15)
    suelo_c(k, -R + .1, -L_ / 2, R - .1, L_ / 2, "cemento", (.8, .8, .78))


def torreta(k, x, z, a=0.0, h=6.0):
    with k.en(x, 0, z, a):
        for s in (-1, 1):
            for t in (-1, 1): viga(k, (s * 1.3, 0, t * 1.3), (s * 1.3, h + 2.3, t * 1.3), .17, "madera", MAD); k.choque(s * 1.3, 0, t * 1.3, .2, h, .2)
        for s in (-1, 1): viga(k, (s * 1.3, .4, -1.3), (s * 1.3, h - .3, 1.3), .09, "madera", MAD); viga(k, (-1.3, .4, s * 1.3), (1.3, h - .3, s * 1.3), .09, "madera", MAD) if s < 0 else None
        L_ = tramo(k, 2.1, -3.2, 0, h / 2, .85, 0, "tabla", MAD, (True, True), .25, .26); k.losa(1.6, -3.2 + L_, 3.55, -3.2 + L_ + 1.0, h / 2, .1, "tabla", MAD); viga(k, (3.4, 0, -3.1 + L_), (3.4, h / 2, -3.1 + L_), .12, "madera", MAD); tramo(k, 3.1, -3.2 + L_, h / 2, h, .85, pi, "tabla", MAD, (True, True), .25, .26)
        k.losa(1.4, -4.1, 3.55, -3.2, h, .1, "tabla", MAD); viga(k, (3.45, 0, -4.0), (3.45, h, -4.0), .13, "madera", MAD); viga(k, (1.5, 0, -4.0), (1.5, h, -4.0), .13, "madera", MAD); k.losa(1.4, -3.2, 2.6, 0.2, h, .1, "tabla", MAD); valla(k, (2.6, -3.2), (2.6, .2), h, (.5, .4, .3)); valla(k, (1.4, -4.1), (3.5, -4.1), h, (.5, .4, .3)); valla(k, (1.4, -4.1), (1.4, -1.6), h, (.5, .4, .3)) if False else None
        k.losa(-1.5, -1.5, 1.5, 1.5, h, .14, "tabla", (.66, .54, .42))
        for s, e in (((-1.45, -1.45), (1.45, -1.45)), ((-1.45, -1.45), (-1.45, 1.45)), ((-1.45, 1.45), (1.45, 1.45))): k.muro(*s, *e, .95, .08, "tabla", "tabla", MAD, y=h)
        k.chapa((-1.9, h + 2.2, 1.9), (1.9, h + 2.2, 1.9), (1.9, h + 2.7, -1.9), (-1.9, h + 2.7, -1.9), "chapa_ox"); k.mete(-.6, h + .03, -.5, 2)


def camionazo(k, x, z, a=0.0, tin=(.5, .55, .4), hunde=0.0, incl=0.0, lona=True, botin=(1,), L_=5.2):
    """Camión militar: cabina chata, caja y toldo. hunde = metros bajo la arena"""
    c, s = np.cos(incl), np.sin(incl); R = giro(a) @ np.array([[1, 0, 0], [0, c, -s], [0, s, c]])
    with k.en(x, -hunde, z, R=R):
        k.caja(0, .75, -.2, .95, .22, L_ + 2.9, "metal", (.25, .24, .23), sol=False)
        with k.en(0, .95, L_ / 2 + .35):
            k.caja(0, 0, .15, 2.15, .95, 1.5, "metal", tin, sol=False); k.caja(0, .95, -.1, 2.1, .9, 1.0, "metal", tin, sol=False); k.caja(0, .0, 1.25, 1.35, .85, .8, "metal", tin, sol=False); k.rect((-.92, 1.05, .405), (1.84, 0, 0), (0, .68, 0), "cristal", B, brillo=1.0, paso=3)
            for q in (-1, 1): k.rect((q * 1.055, 1.05, .3 if q > 0 else -.5), (0, 0, -.8 * q), (0, .62, 0), "cristal", B, brillo=1.0, paso=3); k.caja(q * .92, -.25, 1.2, .42, .5, .9, "metal", tin, sol=False); k.cil((q * .5, .5, 1.64), (q * .5, .5, 1.70), .13, n=10, tin=(.9, .88, .8), brillo=.8)
            for i in range(5): k.caja(-.5 + i * .25, .08, 1.66, .06, .68, .03, "metal", (.2, .2, .2), sol=False, paso=3)
            k.caja(0, -.35, 1.72, 2.2, .22, .14, "metal", (.25, .24, .23), sol=False)
        zc = -.9; k.caja(0, 1.0, zc, 2.2, .1, L_, "tabla", (.62, .54, .42), sol=False)
        for q in (-1, 1): k.caja(q * 1.08, 1.1, zc, .06, .7, L_, "metal", tin, sol=False)
        k.caja(0, 1.1, zc + L_ / 2, 2.2, .7, .06, "metal", tin, sol=False)
        for zz in (L_ / 2 + 1.5, zc - L_ * .18, zc - L_ * .18 - 1.05):
            for q in (-1, 1): k.aro((q * .98, .5, zz), (1, 0, 0), .36, .15, 14, 7, "goma", (.5, .5, .5)); k.cil((q * .9, .5, zz), (q * 1.08, .5, zz), .24, n=10, tin=tin)
        if lona:
            t = np.linspace(0, pi, 9); G = [[(-np.cos(u) * 1.12, 1.75 + np.sin(u) ** .7 * .95 - .04 * np.sin(v * 3.1) ** 2, zc + L_ / 2 - v * L_ / 4) for u in t] for v in range(5)]; tela(k, G, "lona", [q * 1.1 for q in tin], dos=True, inv=True)
        for i, b in enumerate(botin): k.mete(-.4 + .7 * (i % 2), 1.12, zc + L_ / 2 - .9 - i * 1.3, b)
        k.cajon(.55, zc + .6, 1.1, .7, .2);
    with k.en(x, -hunde, z, a):
        k.choque(0, 0, L_ / 2 + .6, 2.15, 2.7, 2.6)
        if lona: k.choque(0, .3, zc, 2.2, .82, L_); k.choque(-1.1, 1.1, zc, .12, 1.3, L_); k.choque(1.1, 1.1, zc, .12, 1.3, L_); k.choque(0, 2.6, zc, 2.0, .2, L_)
        else: k.choque(0, .3, zc, 2.2, .82, L_)
        for i in range(4): k.choque(0, 0, zc - L_ / 2 - .15 - i * .28, 1.4, max(.05, .96 - hunde * .0 - i * .26), .3) if False else None
    with k.en(x, 0, z, a):          # cajas para subir a la caja
        y = 1.12 - hunde
        if y > .5: k.cajon(0.2, zc - L_ / 2 - .5, 0, .8, .1) if y < .95 else (k.cajon(0.2, zc - L_ / 2 - 1.25, 0, .5, .3), k.cajon(.2, zc - L_ / 2 - .5, 0, .95, .1))


def polvorin():
    k = K(72); r = k.r; ol = tinte("6d7550"); g = (.95, .95, .92)
    # muro de bloques con su entrada
    W, D = 23.0, 20.0
    for x0, z0, x1, z1 in ((-W, D, -4.2, D), (4.2, D, W, D), (W, D, W, -D), (W, -D, -W, -D), (-W, -D, -W, 6.0)): k.muro(x0, z0, x1, z1, 2.9, .35, "bloques", "bloques", g, paso=2) if False else k.muro(x0, z0, x1, z1, 2.9, .35, "hormigon", "hormigon", (.92, .93, .84))
    k.muro(-W, 9.5, -W, D, 2.9, .35, "hormigon", "hormigon", (.92, .93, .84)); escombros(k, -W + .5, 7.8, 2.2, 14, "hormigon")          # por aquí entraron
    for (x0, z0), (x1, z1) in (((-W, D), (-4.2, D)), ((4.2, D), (W, D)), ((W, D), (W, -D)), ((W, -D), (-W, -D))):
        n = int(np.hypot(x1 - x0, z1 - z0) / .6)
        for y in (3.05, 3.3): k.cil((x0, y, z0), (x1, y, z1), .012, n=3, tin=(.4, .38, .36), tapas=(False, False))
        for i in range(0, n, 5): t = (i + .5) / n; k.cil((x0 + (x1 - x0) * t, 2.9, z0 + (z1 - z0) * t), (x0 + (x1 - x0) * t, 3.45, z0 + (z1 - z0) * t), .025, n=4, tin=(.4, .38, .36))
    for s in (-1, 1): k.caja(s * 4.6, 0, D, 1.0, 3.6, 1.0, "hormigon", B)
    k.letrero("POLVORÍN", 4.2, 1.05, -8.2, 2.0, D + .2, gr=.05); k.letrero("ZONA MILITAR", 2.6, .65, 7.6, 1.9, D + .2, gr=.05); k.letrero("PELIGRO", 1.8, .45, 10.6, 1.9, D + .2, gr=.05)
    k.cil((-4.0, 1.0, D + .1), (2.6, 2.6, D + 1.0), .07, n=7, tin=(.8, .3, .2)); sacos(k, -7.0, D - 2.4, 6, 4, .4); sacos(k, 6.6, D - 2.8, 6, 4, -.5)
    with k.en(6.9, 0, D - 4.6, pi * .0): cuarto(k, -1.6, -1.4, 1.6, 1.4, 2.5, .2, "hormigon", "yeso", B, g, f=[(1.0, 2.2, 1.0, 1.9)], i=[(.8, 1.9, 0, 2.1)]); k.losa(-1.9, -1.7, 1.9, 1.7, 2.65, .18, "hormigon"); k.mesa(.4, -.7, 1.2, .78, .6, botin=1); k.mete(-.9, .05, .8, 5)
    # tres naves
    with k.en(-13.6, 0, -8.6):
        hangar(k, 15.0, 4.0, (.62, .68, .52)); k.estante(-2.9, -2.0, 3.0, 2.0, .5, 5, pi / 2, botin=2); k.estante(-2.9, 2.0, 3.0, 2.0, .5, 5, pi / 2, botin=1)
        for x, z, n in ((1.8, -5.2, 2), (2.6, -2.8, 1), (.4, -5.8, 1)): [k.cajon(x, z, i * .8, 1.0, .1 * i, (.5, .56, .38)) for i in range(n)]
        k.mete(2.6, .84, -2.8, 4); k.mete(.4, .84, -5.8, 5); k.mete(1.8, 1.64, -5.2, 2); k.mete(.4, .05, 2.6, 1); k.lampara(0, 3.3, -2, 1.5); k.lampara(0, 3.3, 3, 1.5)
    with k.en(-3.0, 0, -9.4):
        hangar(k, 13.0, 3.6, (.56, .60, .50)); [k.cama(s * 2.4, -4.6 + i * 2.6, 0, (.42, .46, .32)) for s in (-1, 1) for i in range(3)]; k.mesa(0, -5.2, 1.4, botin=1); k.mete(-2.4, .5, -2.0, 0); k.mete(2.4, .5, .6, 5); k.lampara(0, 2.9, 0, 1.4)
    with k.en(7.0, 0, -10.4): hangar(k, 12.0, 3.6, (.60, .62, .54), False); [k.cajon(-4.6, -3 + i * 1.3, 0, 1.0, .1 * i, (.5, .56, .38)) for i in range(3)]; k.cajon(-4.6, -1.7, .8, .9, .3, (.5, .56, .38)); k.mete(-4.6, 1.55, -1.7, 0)
    # búnker de la munición, bajo un montón de tierra
    with k.en(16.6, 0, -11.0):
        cuarto(k, -3.0, -3.4, 3.0, 3.4, 2.6, .5, "hormigon", "hormigon", B, (.85, .85, .82), f=[(2.3, 3.7, 0, 2.15)]); k.losa(-3.0, -3.4, 3.0, 3.4, 2.85, .3, "hormigon"); q = np.linspace(0, pi, 9); G = [[(-np.cos(u) * 5.4, np.sin(u) ** .8 * 3.7, z) for u in q] for z in (3.3, 1, -1.5, -3.6)]; G.append([(-np.cos(u) * 5.0, 0, -6.6) for u in q]); tela(k, G, "adobe", (.86, .74, .6), inv=True)
        for s in (-1, 1): k.choque(s * 4.0, 0, -.2, 2.0, 1.9, 7.0); k.muro(*((-5.4, 3.4, -2.9, 3.4) if s < 0 else (2.9, 3.4, 5.4, 3.4)), 2.2, .3, "hormigon", "hormigon", B)
        k.choque(0, 0, -4.8, 8.0, 1.6, 3.0)
        with k.en(-.7, 0, 3.1): k.puerta(1.4, 2.1, (.5, .5, .45), 1.9, "chapa_ox")
        for x in (-2.0, 2.0): [k.cajon(x, -2.4 + i * 1.1, 0, .9, 0, (.5, .56, .38)) for i in range(4)]
        k.mete(-2.0, .76, -1.3, 5); k.mete(2.0, .76, -2.4, 5); k.mete(2.0, .76, -.2, 2); k.mete(0, .05, -2.6, 1); k.lampara(0, 2.3, 0, 1.3); k.letrero("PELIGRO", 1.4, .35, 0, 2.4, 3.46)
    torreta(k, -19.4, 15.6, 0.0); torreta(k, 18.6, 14.6, pi)
    camionazo(k, -7.6, 8.0, 1.9, ol, 0, 0, True, (1, 5)); camionazo(k, 13.4, 3.2, .3, ol, 0, 0, False, (3,))
    # el helicóptero que no llegó a salir
    with k.en(1.6, .0, 4.6, .8):
        t = np.linspace(0, 2 * pi, 15); P = [(-3.1, .05), (-2.7, .8), (-1.6, 1.15), (.4, 1.2), (1.8, .95), (2.9, .32), (3.3, .16)]; G = [[(np.sin(u) * q * .86, 1.35 + np.cos(u) * q * .98 + (.3 if z > 1.5 else 0) * (z - 1.5), -z) for u in t] for z, q in P]
        gl = np.array([[((.16, .20, .24) if z < -1.3 and np.cos(u) > -.05 and z > -3.0 else (.10, .10, .09) if -.9 < z < .9 and abs(np.sin(u)) > .8 and np.cos(u) > -.4 else ol) for u in t] for z, q in P]); G = np.array([[G[i][j] for j in range(15)] for i in range(7)])
        # más filas para que los bordes del cristal salgan limpios
        fz = np.linspace(0, 6, 25); G2 = np.array([[[np.interp(f, range(7), G[:, j, c]) for c in range(3)] for j in range(15)] for f in fz]); z2 = -G2[:, 0, 2]; gl = np.array([[((.15, .19, .23) if -2.95 < z < -1.35 and np.cos(u) > -.05 else (.09, .09, .085) if -.8 < z < .7 and abs(np.sin(u)) > .8 and np.cos(u) > -.45 else ol) for u in t] for z in z2]); tela(k, G2, "metal", gl, brillo=.35)
        k.cil((0, 2.0, -3.2), (0, 2.5, -7.4), .22, .10, 8, "metal", ol); k.chapa((0, 2.3, -6.9), (0, 2.4, -7.8), (0, 3.8, -8.1), (0, 3.6, -7.5), "metal", ol); k.rect((-.62, 1.5, 2.36), (1.24, 0, 0), (0, .75, -.5), "cristal", B, brillo=1.0, paso=3)
        k.cil((0, 2.5, -.3), (0, 3.1, -.3), .16, n=8); viga(k, (-5.2, 3.1, -1.4), (0, 3.1, -.3), .1, "metal", (.3, .3, .3)); viga(k, (0, 3.1, -.3), (3.2, 2.5, .9), .1, "metal", (.3, .3, .3)); viga(k, (3.2, 2.5, .9), (4.4, .1, 1.3), .1, "metal", (.3, .3, .3)); viga(k, (0, 3.1, -.3), (-1.2, 3.1, 4.6), .1, "metal", (.3, .3, .3))
        for s in (-1, 1): k.tubo([(s * 1.1, .12, 2.2), (s * 1.1, .05, 1.6), (s * 1.1, .05, -2.0)], .06, 6, tin=(.3, .3, .3)); viga(k, (s * 1.1, .05, 1.0), (s * .6, .7, .9), .06); viga(k, (s * 1.1, .05, -1.2), (s * .6, .7, -1.1), .06)
        k.choque(0, 0, 0, 2.0, 2.5, 6.0); k.choque(0, 1.6, -5.4, .5, 1.0, 4.4); k.mete(1.7, .05, .2, 2)
    for x, z in ((-18.0, 2.0), (-17.4, 2.8), (9.4, 8.8), (20.6, 7.6), (-9.6, -17.6)): k.barril(x, z, tin=(.36, .40, .28))
    for x, z in ((3.4, 14.4), (-15.6, 4.6)): hoguera(k, x, z)
    k.pila(21.0, -2.4, 5); k.pila(20.6, -1.6, 4); k.mete(20.4, .05, .6, 1); k.mete(-20.6, .05, -18.0, 1); k.nota(-9.58, 1.5, -2.0, pi / 2) if False else k.nota(7.0, 1.5, D - 5.78)
    return k


# ------------------------------------------------------------------ hotel en ruinas

def arco(k, x, w=2.6, h=3.3, gr=.5, tin=B, capa="yeso", H=4.4):
    """Un vano de arcada centrado en x, en el plano xy"""
    n = 9; a = np.linspace(0, pi, n); r = w / 2; y0 = h - r
    for s in (-1, 1): k.caja(x + s * (r + .25), 0, 0, .5, H, gr, capa, tin, paso=1.5)
    for i in range(n - 1):
        xa, xb = -np.cos(a[i]) * r, -np.cos(a[i + 1]) * r; ya, yb = y0 + np.sin(a[i]) * r, y0 + np.sin(a[i + 1]) * r
        for sg in (1, -1): P = np.array([(x + xa, ya, sg * gr / 2), (x + xb, yb, sg * gr / 2), (x + xb, H, sg * gr / 2), (x + xa, H, sg * gr / 2)]); k.pon(P, np.tile([0, 0, sg], (4, 1)), P[:, :2] * [1, -1] / 3.2, [(0, 1, 2), (0, 2, 3)], capa, tin)
        k.rect((x + xa, ya, gr / 2), (xb - xa, yb - ya, 0), (0, 0, -gr), capa, [c * .9 for c in tin], paso=3)
    k.choque(x, h - .15, 0, w, H - h + .15, gr)


def palacio():
    k = K(73); r = k.r; t, z = tinte("dcc39a"), tinte("1d4a52"); D_ = (.95, .88, .76)
    # el cuerpo central: la sala de la cúpula
    q = 6.4; H = 6.0
    cuarto(k, -q, -q - 2, q, q - 2, H, .5, "yeso", "yeso", t, D_, f=[(5.2, 7.6, 0, 3.4), (1.4, 3.0, 1.2, 3.6), (9.8, 11.4, 1.2, 3.6)], d=[(5.2, 6.8, 0, 2.6)], i=[(5.2, 6.8, 0, 2.6)], t=[(5.4, 7.4, 0, 2.8)], zocalo=(1.0, z)); suelo_c(k, -q + .5, -q - 1.5, q - .5, q - 2.5, "baldosa", (1.0, .96, .9))
    with k.en(0, 0, -2):
        n = 16; a = np.linspace(0, 2 * pi, n + 1)
        for i in range(n):          # el tambor, y la cúpula a la que le falta un trozo
            u0, u1 = a[i], a[i + 1]; R_ = 5.0; p = lambda u, R1, y: (np.sin(u) * R1, y, np.cos(u) * R1); k.pon([p(u0, R_, H), p(u1, R_, H), p(u1, R_, H + 1.2), p(u0, R_, H + 1.2)], [(np.sin(u), 0, np.cos(u)) for u in (u0, u1, u1, u0)], [[u0 * 1.5, 0], [u1 * 1.5, 0], [u1 * 1.5, -.4], [u0 * 1.5, -.4]], [(0, 1, 2), (0, 2, 3)], "yeso", t)
            if i in (2, 3, 4): continue
            v = np.linspace(0, pi / 2, 7); m = 7 if i not in (1, 5) else 4; G = [[p(u, R_ * np.cos(w), H + 1.2 + R_ * .92 * np.sin(w)) for u in (u0, (u0 + u1) / 2, u1)] for w in v[:m]]; tela(k, G, "teja" if False else "metal", (.30, .50, .50), dos=True, dentro=(.55, .62, .60), inv=False)
        # el techo alrededor del tambor
        for i in range(n):
            u0, u1 = a[i], a[i + 1]; e0, e1 = [np.array([np.sin(u), np.cos(u)]) for u in (u0, u1)]; b0, b1 = e0 / np.abs(e0).max() * (q - .05), e1 / np.abs(e1).max() * (q - .05); P = [(b0[0], H + .02, b0[1]), (b1[0], H + .02, b1[1]), (e1[0] * 5, H + .02, e1[1] * 5), (e0[0] * 5, H + .02, e0[1] * 5)]; [k.pon(P, np.tile([0, s, 0], (4, 1)), np.array(P)[:, [0, 2]] / 4.5, [(0, 1, 2), (0, 2, 3)], "cemento", t) for s in (1, -1)]
        for i in range(n):          # el tambor, por dentro
            u0, u1 = a[i], a[i + 1]; R_ = 4.96; p = lambda u, R1, y: (np.sin(u) * R1, y, np.cos(u) * R1); k.pon([p(u0, R_, H - .1), p(u1, R_, H - .1), p(u1, R_, H + 1.25), p(u0, R_, H + 1.25)], [(-np.sin(u), 0, -np.cos(u)) for u in (u0, u1, u1, u0)], [[u0 * 1.5, 0], [u1 * 1.5, 0], [u1 * 1.5, -.4], [u0 * 1.5, -.4]], [(0, 1, 2), (0, 2, 3)], "yeso", D_)
        k.cil((0, 11.8, 0), (0, 13.4, 0), .1, .03, 6, tin=(.7, .58, .3)) if False else None
        escombros(k, 2.8, 2.0, 2.4, 22, "bloques", (1.0, .92, .8)); k.choque(3.0, 0, 2.2, 1.6, .4, 1.6)
        # escalera imperial que sube a la galería
        for s in (-1, 1): tramo(k, s * 4.8, -3.2 + .0, 0, 3.0, 1.7, 0, "bloques", (1.05, .98, .86), (False, False), .25, .34, True) if False else None
        L_ = tramo(k, -4.9, 4.9, 0, 3.2, 1.5, pi, "bloques", (1.05, .98, .86), (False, True), .25, .42, True); k.losa(-5.8, -5.9, 5.8, 4.9 - L_ + .05, 3.2, .2, "tabla", (.62, .5, .38)) if False else k.losa(-5.8, -5.9, -3.9, 4.9 - L_ + .05, 3.2, .2, "tabla", (.62, .5, .38)); k.losa(-3.9, -5.9, 5.8, -3.6, 3.2, .2, "tabla", (.62, .5, .38)); valla(k, (-3.9, 4.9 - L_), (-3.9, -3.6), 3.2, (.55, .45, .3)); valla(k, (-3.9, -3.6), (5.8, -3.6), 3.2, (.55, .45, .3))
        for x in (-1.2, 3.0): viga(k, (x, 0, -3.7), (x, 3.05, -3.7), .2, "madera", MADO); k.choque(x, 0, -3.7, .22, 3, .22)
        k.mete(4.6, 3.24, -4.8, 2); k.mete(-1.6, 3.24, -5.0, 5); k.caja(.6, 0, 1.0, 3.4, 1.1, .8, "madera", (1.1, .8, .5), a=.15); k.mete(.6, 1.14, 1.0, 2); k.lampara(0, 5.2, 0, 2.2); k.mete(3.8, .05, -5.0, 1)
    k.letrero("HOTEL ORIENTE", 5.2, 1.0, 0, H - .9, q - 1.94, gr=.06)
    # las alas con sus arcadas
    for s in (-1, 1):
        with k.en(s * (q + 7.0), 0, -4.0):
            cuarto(k, -7.0, -4.4, 7.0, 1.2, 3.9, .3, "yeso", "yeso", t, D_, f=[(1.4, 2.6, 0, 2.3), (4.2, 5.6, 1.0, 2.3), (7.2, 8.4, 0, 2.3), (10.6, 12.0, 1.0, 2.3)], **({"i": [(1.0, 2.6, 0, 2.5)]} if s > 0 else {"d": [(1.0, 2.6, 0, 2.5)]}), zocalo=(.8, z)); suelo_c(k, -6.7, -4.1, 6.7, .9, "baldosa", (.95, .9, .84))
            k.muro(-.2, .9, -.2, -4.1, 3.9, .2, "yeso", "yeso", D_, huecos=[(3.4, 4.6, 0, 2.2)])
            if s > 0: k.losa(-7.0, -4.4, 7.0, 1.2, 4.05, .2, "cemento", t, paso=2.2, capaA="tabla", tinA=(.5, .4, .3))
            else: k.losa(-1.0, -4.4, 7.0, 1.2, 4.05, .2, "cemento", t, paso=2.2, capaA="tabla", tinA=(.5, .4, .3)); escombros(k, -4.4, -1.6, 2.2, 18, "bloques", (1.0, .92, .8)); [viga(k, (-5.8 + i * 1.5, 3.8, 1.0), (-5.4 + i * 1.5, .3 + .9 * (i % 2), -2.8), .17, "madera", MADO) for i in range(3)]
            with k.en(0, 0, 3.6): [arco(k, -5.1 + i * 3.4, 2.7, 3.2, .45, t, H=4.1) for i in range(4)]
            k.losa(-7.0, 1.2, 7.0, 3.85, 4.12, .18, "cemento", t, paso=2.2, capaA="tabla", tinA=(.5, .4, .3)); suelo_c(k, -7.0, 1.2, 7.0, 3.8, "baldosa", (.85, .8, .72))
            k.cama(-5.4, -3.0, 0, (.5, .2, .2), 1.4); k.mesa(-2.4, -3.5, 1.2, botin=1); k.cama(5.2, -3.0, 0, (.25, .4, .45), 1.4); k.caja(2.0, 0, -3.8, 1.3, 2.0, .6, "madera", MADO); k.mete(5.2, .55, -2.6, 2 if s > 0 else 0); k.mete(1.0, .05, -1.4, 1); k.lampara(-3.4, 3.0, -1.6, 1.2); k.lampara(3.4, 3.0, -1.6, 1.2)
    # el jardín: la alberca seca, fuentes y palmeras
    with k.en(0, 0, 13.0):
        for x0, z0, x1, z1 in ((-3.2, -6.5, 3.2, -5.7), (-3.2, 5.7, 3.2, 6.5), (-3.2, -5.7, -2.4, 5.7), (2.4, -5.7, 3.2, 5.7)): k.losa(x0, z0, x1, z1, .42, .42, "bloques", (1.05, 1.0, .92))
        k.rect((-2.4, .05, 5.7), (4.8, 0, 0), (0, 0, -11.4), "baldosa", (.45, .85, .95), paso=1.6)
        for zz in (-3.0, 3.0): k.cil((0, 0, zz), (0, .9, zz), .5, .25, 10, "bloques", (1.05, 1.0, .92), sol=True); k.cil((0, .9, zz), (0, 1.05, zz), .3, .8, 12, "bloques", (1.05, 1.0, .92))
        k.mete(0, .08, 0, 2)
        for s in (-1, 1):
            for zz in (-5.0, 0.0, 5.0): palmera(k, s * 5.6, zz + r.uniform(-.5, .5), r.uniform(6, 8.5), r.uniform(0, 6))
    for s in (-1, 1):          # la tapia y su puerta
        k.muro(*((-20.4, 24.0, -3.0, 24.0) if s < 0 else (3.0, 24.0, 20.4, 24.0)), 2.2, .4, "adobe", "adobe", t, alto=lambda u: 1.9 + .35 * np.sin(u * 19 + s)); k.muro(*((-20.4, 0.0, -20.4, 24.0) if s < 0 else (20.4, 24.0, 20.4, 0.0)), 2.2, .4, "adobe", "adobe", t, alto=lambda u: 1.7 + .5 * np.sin(u * 11 + s)); k.caja(s * 3.2, 0, 24.0, 1.1, 4.0, 1.1, "yeso", t); k.bola((s * 3.2, 4.35, 24.0), .45, "yeso", t, 10, 7)
    for x, zz in ((-14.0, 15.0), (12.5, 9.0), (-10.5, 20.0), (15.5, 18.5)): k.cajon(x, zz, 0, .9, x); k.mete(x + 1.2, .05, zz, 1 if x < 0 else 0)
    hoguera(k, 2.6, 21.0); hoguera(k, -8.4, 5.4); pecio(k, 9.0, 19.4, .7); pecio(k, -15.4, 9.6, 2.0); k.nota(5.88, 1.6, 1.0, -pi / 2)
    return k


# ------------------------------------------------------------------ convoy perdido

def excavadora(k):
    """De orugas, con la plataforma girada y el brazo caído: cero en el suelo, el brazo hacia +z"""
    am, gr, ne = tinte("c8922a"), (.34, .33, .32), (.20, .20, .21)
    for s in (-1, 1):          # las orugas: dos ruedas grandes, rodillos y la cadena con sus tacos
        x = s * 1.08
        for z in (-1.45, 1.45): k.cil((x - .27, .50, z), (x + .27, .50, z), .40, n=14, capa="metal", tin=gr); k.cil((x + s * .28, .50, z), (x + s * .33, .50, z), .17, n=8, capa="metal", tin=am)
        for z in (-.85, -.28, .28, .85): k.cil((x - .25, .26, z), (x + .25, .26, z), .15, n=9, capa="metal", tin=gr)
        k.caja(x, .34, 0, .34, .34, 2.5, "metal", am, sol=False)
        q = [(z, .955) for z in np.linspace(-1.45, 1.45, 11)] + [(1.45 + .455 * np.sin(a), .50 + .455 * np.cos(a)) for a in np.linspace(.35, pi - .35, 7)] + [(z, .045) for z in np.linspace(1.45, -1.45, 11)] + [(-1.45 - .455 * np.sin(a), .50 - .455 * np.cos(a)) for a in np.linspace(.35, pi - .35, 7)]
        for (z0, y0), (z1, y1) in zip(q, q[1:] + q[:1]):
            e = np.array([0, y1 - y0, z1 - z0]); L_ = np.linalg.norm(e); e /= L_; X = np.array([1.0, 0, 0]); Y = np.cross(e, X)
            with k.en(x, (y0 + y1) / 2, (z0 + z1) / 2, R=np.stack([X, Y, e], 1)): k.caja(0, -.035, 0, .56, .06, L_ * 1.04, "goma", ne, sol=False); k.caja(0, .02, 0, .56, .05, .05, "metal", gr, sol=False, caras="xXYzZ")
        k.choque(x, 0, 0, .56, .96, 3.8)
    k.cil((0, .7, -.1), (0, 1.02, -.1), .62, n=16, capa="metal", tin=gr)
    with k.en(0, 1.0, -.1, .34):          # la plataforma
        k.caja(0, 0, -.25, 2.3, .22, 3.1, "metal", gr); k.caja(.45, .22, -1.15, 1.35, .85, 1.2, "metal", am); [k.caja(.45, .36 + .13 * i, -1.155, 1.37, .05, .9, "metal", ne, sol=False) for i in range(4)]
        k.cil((-1.12, .22, -1.55), (-1.12, 1.15, -1.55), .01, n=4, capa="metal", tin=am); k.cil((0, .24, -1.50), (0, 1.02, -1.50), 1.14, n=18, capa="metal", tin=am); k.choque(0, .22, -1.9, 2.2, .8, .9)          # contrapeso redondo
        k.cil((.85, 1.05, -.9), (.85, 1.75, -.9), .07, n=8, capa="metal", tin=ne); k.cil((.85, 1.75, -.9), (.95, 1.95, -.9), .07, n=8, capa="metal", tin=ne)          # escape
        with k.en(-.68, .22, .52):          # cabina con sus lunas
            [k.caja(a, 0, b, .09, 1.72, .09, "metal", am, sol=False) for a in (-.44, .44) for b in (-.62, .62)]; k.caja(0, 1.72, 0, 1.06, .10, 1.42, "metal", am); k.caja(0, 0, 0, .96, .55, 1.32, "metal", am, sol=False); k.choque(0, 0, 0, .98, 1.7, 1.34)
            k.rect((-.40, .58, .625), (.80, 0, 0), (0, 1.1, 0), "cristal", B, brillo=1.0, paso=3); k.rect((.445, .58, .58), (0, 0, -1.16), (0, 1.1, 0), "cristal", B, brillo=1.0, paso=3); k.rect((-.445, .58, -.58), (0, 0, 1.16), (0, 1.1, 0), "cristal", B, brillo=1.0, paso=3); k.caja(0, .55, -.15, .45, .5, .42, "goma", (.3, .26, .22), sol=False)
        def brazo(a, b, w, h0, h1, c=am):          # una viga de chapa que va a menos
            a, b = np.array(a, float), np.array(b, float); e = b - a; L_ = np.linalg.norm(e); z = e / L_; x = np.array([1.0, 0, 0]); y = np.cross(z, x)
            with k.en(*a, R=np.stack([x, y, z], 1)):
                q = w / 2; k.rect((q, -h0 / 2, 0), (0, 0, L_), (0, h1 / 2 + h0 / 2, 0), "metal", c, dos=True) if False else None
                for s in (-1, 1): k.chapa((s * q, -h0 / 2, 0), (s * q, -h1 / 2, L_), (s * q, h1 / 2, L_), (s * q, h0 / 2, 0), "metal", c)
                k.chapa((-q, h0 / 2, 0), (q, h0 / 2, 0), (q, h1 / 2, L_), (-q, h1 / 2, L_), "metal", c); k.chapa((-q, -h0 / 2, 0), (q, -h0 / 2, 0), (q, -h1 / 2, L_), (-q, -h1 / 2, L_), "metal", c)
        x = .22; p0, p1, p2, p3 = (x, .45, .75), (x, 2.55, 2.55), (x, 2.15, 4.35), (x, .25, 5.0); brazo(p0, p1, .34, .42, .62); brazo(p1, p2, .34, .62, .40); brazo((x, 2.45, 4.15), p3, .26, .48, .26)
        for a in (p0, p1, p2, p3): k.cil((x - .24, a[1], a[2]), (x + .24, a[1], a[2]), .10, n=9, capa="metal", tin=gr)
        for a, b, m in (((x - .26, .30, 1.15), (x - .26, 2.15, 2.75), .55), ((x + .26, .30, 1.15), (x + .26, 2.15, 2.75), .55), ((x, 2.95, 2.70), (x, 2.62, 4.30), .5), ((x, 2.35, 4.60), (x, .75, 5.25), .55)):          # los cilindros
            a, b = np.array(a), np.array(b); c = a + (b - a) * m; k.cil(a, c, .075, n=8, capa="metal", tin=am); k.cil(c, b, .038, n=7, capa="metal", tin=(.85, .85, .86), brillo=.7)
        # el cazo, clavado en la arena
        n = 8; an = np.linspace(-.5, 2.5, n); pe = [(.25 - .55 * np.sin(a) * .9 - .05, 4.95 + .62 * (1 - np.cos(a)) * .55 - .25) for a in an]
        pe = [(.35, 4.75), (.05, 4.55), (-.35, 4.50), (-.72, 4.68), (-.92, 5.02), (-.95, 5.40)]
        for (y0, z0), (y1, z1) in zip(pe, pe[1:]): k.chapa((x - .52, y0, z0), (x + .52, y0, z0), (x + .52, y1, z1), (x - .52, y1, z1), "metal", (.42, .38, .33))
        for s in (-1, 1):
            for (y0, z0), (y1, z1) in zip(pe[:-1], pe[1:]): k.chapa((x + s * .52, y0, z0), (x + s * .52, y1, z1), (x + s * .52, .15, 5.15), (x + s * .52, .15, 5.15), "metal", (.42, .38, .33))
        for i in range(5): u = x - .44 + .22 * i; viga(k, (u, -.93, 5.36), (u, -1.0, 5.58), .07, "metal", (.55, .52, .48))
        k.choque(x, -1.0, 5.0, 1.1, 1.4, 1.0); k.mete(-.35, .24, -.5, 0)
    k.caja(1.9, 0, -1.1, .7, .5, .7, "tabla", MAD); k.caja(1.75, 0, -.35, .7, .55, .7, "tabla", MAD); k.caja(1.75, .55, -.35, .6, .45, .6, "tabla", MAD)


def convoy():
    k = K(74); r = k.r; co = [tinte(c) for c in ("6d7550", "8a7a55", "5f6a5a")]
    for i, (x, z, a, h, inc, bo) in enumerate(((-2.0, 15.0, 2.9, .15, .02, (1, 5)), (3.4, 4.4, 2.75, .35, -.06, (1, 1)), (-1.4, -6.4, 3.3, .6, .10, (2, 4)), (5.2, -16.0, 2.9, .3, -.04, (1, 2)))): camionazo(k, x, z, a, co[i % 3], h, inc, i != 1, bo)
    # el que abría paso: una excavadora volcada; y las dunas que se los comen
    with k.en(-8.2, 0, 20.0, .5): excavadora(k)
    # el campamento de los que esperaron
    with k.en(-11.0, 0, -2.0, 1.1):
        for x, c in ((0, "a3a67c"), (4.6, "c9b283")):
            with k.en(x, 0, 0): tc = tinte(c); k.chapa((-1.9, 0, 1.6), (-1.9, 0, -1.8), (0, 2.1, -1.8), (0, 2.1, 1.6), "lona", tc); k.chapa((1.9, 0, -1.8), (1.9, 0, 1.6), (0, 2.1, 1.6), (0, 2.1, -1.8), "lona", tc); viga(k, (0, 0, 1.6), (0, 2.1, 1.6), .06); viga(k, (0, 0, -1.8), (0, 2.1, -1.8), .06); k.choque(-1.5, 0, 0, .7, .8, 3.4); k.choque(1.5, 0, 0, .7, .8, 3.4); k.caja(-.5, .02, -.2, .65, .1, 1.9, "lona", (.6, .5, .4), sol=False); k.mete(.5, .05, -.8, 5 if x else 0)
        for i in range(8): a = i * pi / 4; k.bola((2.3 + np.sin(a) * .55, .05, 3.6 + np.cos(a) * .55), (.17, .13, .15), "bloques", B, 6, 4)
        k.cil((2.3, .02, 3.6), (2.3, .04, 3.6), .5, n=10, capa="goma", tin=(.15, .13, .12)); k.caja(.6, 0, 4.2, .5, .35, .5, "tabla", MAD); k.caja(3.8, 0, 4.6, .5, .35, .5, "tabla", MAD); k.mete(3.8, .38, 4.6)
    with k.en(-15.0, 0, 6.6): [cruz(k, i * 1.7, 0, 1.1, .1 * i) for i in range(4)]
    for x, z, s in ((1.8, 19.0, .9), (2.6, 18.2, .7), (-6.0, -15.6, 1.0), (9.0, -9.0, .9), (10.0, -8.6, .7), (-3.8, 1.4, .8)): k.cajon(x, z, 0, s, x, (.5, .56, .38))
    k.mete(2.6, .6, 18.2); k.mete(-6.0, .84, -15.6, 2); k.mete(9.0, .05, -7.6, 1); k.mete(-9.4, .05, -12.6, 3); k.barril(-5.6, 3.6, tin=(.36, .40, .28)); k.barril(-5.0, 3.0, tin=(.36, .40, .28), tumbado=True); k.pila(10.6, 2.6, 3); k.nota(-11.0 + 1.0, .32, 0.6) if False else None
    return k


SITIOS3 = dict(pueblo=pueblo, polvorin=polvorin, palacio=palacio, convoy=convoy)
