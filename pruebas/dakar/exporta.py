"""Saca cada etapa a /tmp/dk/<clave>.json + .bin (tejas de suelo listas para la gráfica, cosas y controles)"""
import sys, json
from base import *
import etapas, obra

T = 17          # vértices por lado de cada teja
FUERA = 330.0


class Puestas:
    def __init__(s, e):
        s.e, s.l, s.duro = e, {}, []
        s.r = np.random.default_rng(e.sem * 7)

    def pon(s, t, x, z, giro=None, k=1.0, col=(1, 1, 1), hunde=0.0, radio=0.0, y=None, alto=3.0, plano=False, tumba=0.0):
        e, r = s.e, s.r
        x, z = np.atleast_1d(np.asarray(x, float)), np.atleast_1d(np.asarray(z, float)); n = len(x)
        if n == 0:
            return
        g = r.uniform(0, 6.283, n) if giro is None else np.broadcast_to(np.asarray(giro, float), (n,))
        k = np.broadcast_to(np.asarray(k, float), (n,)); col = np.broadcast_to(np.asarray(col, float), (n, 3)); hunde = np.broadcast_to(np.asarray(hunde, float), (n,))
        N = e.N
        h = N.en(e.h, x, z) if y is None else np.broadcast_to(np.asarray(y, float), (n,))
        c, q = np.cos(g), np.sin(g)
        B = np.zeros((n, 3, 3)); B[:, 0, 0] = c; B[:, 0, 2] = q; B[:, 1, 1] = 1; B[:, 2, 0] = -q; B[:, 2, 2] = c
        if tumba:          # se acuestan un poco con la ladera
            nx = N.en(e.nx, x, z); nz = N.en(e.nz, x, z); ny = N.en(e.ny, x, z)
            u = np.stack([nx * tumba, 1 - (1 - ny) * tumba, nz * tumba], 1); u /= np.linalg.norm(u, axis=1, keepdims=True)
            f = B[:, :, 2]; w = np.cross(u, f); w /= np.linalg.norm(w, axis=1, keepdims=True); f = np.cross(w, u)
            B = np.stack([w, u, f], 2)
        B = B * k[:, None, None]
        so = N.en(e.som, x, z) * 0.85 + 0.15 * 1
        M = np.zeros((n, 16), F)
        for i in range(3):
            M[:, i * 4:i * 4 + 3] = B[:, i]; M[:, i * 4 + 3] = [x, h - hunde * k, z][i]
        M[:, 12:15] = col; M[:, 15] = so
        s.l.setdefault(t, []).append(M)
        if radio:
            for i in range(n):
                s.duro.append([x[i], z[i], radio * k[i], h[i] + alto * k[i]])

    def ruta(s, a, l):
        e = s.e; i = np.clip((np.asarray(a) + 200) / PASO, 0, len(e.r) - 1.001); k = i.astype(int); u = (i - k)[..., None]
        p = e.r[k] * (1 - u) + e.r[k + 1] * u; t = e.r[k + 1] - e.r[k]; t = t / np.linalg.norm(t, axis=-1, keepdims=True)
        return p[..., 0] + t[..., 1] * l, p[..., 1] - t[..., 0] * l, np.arctan2(t[..., 0], t[..., 1])

    def esparce(s, celda, cuando, sem=0):
        """Puntos repartidos por la banda de la ruta donde diga la máscara (0..1)"""
        x, z, r = etapas.bultos(s.e.N, celda, s.e.sem * 31 + sem)
        p = s.e.N.en(np.asarray(cuando, F), x, z)
        q = r.random(len(x)) < p
        return x[q], z[q], r


def comun(p):
    e = p.e
    # controles: dos mástiles con bandera. Cada trescientos y pico metros
    r = np.random.default_rng(e.sem + 900); a = 330.0; e.controles = []
    an = e.puerta; hol = 0.0 if e.w0 < 11.5 and e.clave != "leones" else 11.0          # los primeros, más anchos: aún va todo el pelotón junto
    while a < e.meta - 170:
        e.controles.append([round(a, 1), round(an + max(0.0, hol - 4.0 * len(e.controles)), 1)]); a += r.uniform(290, 420)
    ca = np.array([c[0] for c in e.controles]); aw = np.array([c[1] for c in e.controles])
    for s_ in (-1, 1):
        x, z, g = p.ruta(ca, s_ * (aw + 0.6)); p.pon("baliza", x, z, g + (0 if s_ > 0 else np.pi), radio=0.35, alto=6.0)
    x, z, g = p.ruta(np.array([118.0]), 0.0); p.pon("salida", x, z, g)
    x, z, g = p.ruta(np.array([e.meta]), 0.0); p.pon("meta", x, z, g)
    for a in (118.0, e.meta):
        for l in (-13, 13):
            x, z, _ = p.ruta(np.array([a]), l); p.duro.append([float(x[0]), float(z[0]), 1.2, float(e.N.en(e.h, float(x[0]), float(z[0]))) + 6.0])
    # estacas de los lados
    w = e.estacas
    a = np.arange(150, e.meta + 60, 42.0)
    for s_ in (-1, 1):
        q = np.array([np.min(np.abs(ca - v)) > 9 for v in a + (21 if s_ > 0 else 0)])
        x, z, g = p.ruta(a[q] + (21 if s_ > 0 else 0), s_ * w); p.pon("estaca", x, z, g)


def piedras(p, celda, cuando, col, k0=0.35, k1=1.6, duras=1.1, sem=0, pot=2.2):
    x, z, r = p.esparce(celda, cuando, sem)
    n = len(x); k = k0 + (k1 - k0) * r.random(n) ** pot; t = r.integers(0, 3, n)
    c = np.asarray(col) * r.uniform(0.85, 1.12, (n, 1))
    for i in range(3):
        q = (t == i) & (k < duras); p.pon("canto%d" % (i + 1), x[q], z[q], None, k[q], c[q], 0.12, tumba=0.8)
        q = (t == i) & (k >= duras); p.pon("roca%d" % (i + 1), x[q], z[q], None, k[q], c[q], 0.16, radio=0.85, alto=1.1, tumba=0.8)


def campamento(p, a, l):
    x, z, g = p.ruta(np.array([a]), l); x, z, g = float(x[0]), float(z[0]), float(g[0])
    r = p.r; s_ = np.sign(l)
    p.pon("jaima", x, z, g + s_ * 1.2 + np.pi / 2, radio=2.6, alto=2.5); p.pon("jaima", x + 11, z + 7, g + 0.6, 0.85, radio=2.6, alto=2.5); p.pon("hoguera", x + 5.0, z - 3.0, radio=0.7, alto=0.6)
    for i in range(5):
        an = r.uniform(0, 6.28); d = r.uniform(9, 20)
        p.pon("camello%d" % (1 + i % 2), x + np.cos(an) * d, z + np.sin(an) * d, None, r.uniform(0.95, 1.12), np.array([1, 1, 1]) * r.uniform(0.8, 1.2), radio=0.9, alto=2.2)


def cosas(e):
    p = Puestas(e); N = e.N; e.nx, e.ny, e.nz = normales(e.h, G4)
    D, A = N.D, N.A; lib = (A > 130) & (A < e.meta + 250) & (D < 300); ll = S(0.86, 0.95, e.ny)
    e.puerta = {"laberinto": 8.0, "sierra": 11, "nubes": 11, "volcan": 11, "salar": 20, "muralla": 19, "camello": 18, "rayos": 19, "bajada": 17}.get(e.clave, 15.0)
    e.estacas = {"laberinto": 7.4, "sierra": 10.5, "nubes": 10.8, "volcan": 11, "salar": 19.5, "muralla": 19, "camello": 18, "rayos": 20, "bajada": 16}.get(e.clave, 13.0)
    comun(p); q = e.clave; r = p.r
    n_ = lambda f, s_: N.n(f, 3, 0.5, s_)
    if q == "erg":
        x, z, _ = p.esparce(46, lib * (D > 24) * 0.10); p.pon("mata", x, z, None, r.uniform(0.9, 1.8, len(x)))
        campamento(p, 900, 74); campamento(p, 3900, -80)
        x, z, g = p.ruta(np.array([1500.0, 4700.0]), np.array([27.0, -30.0])); p.pon("camion", x, z, g + 0.7, 1, (1, 1, 1), 0.55, radio=2.3, alto=2.5)
        x, z, _ = p.ruta(np.array([620.0, 2500.0, 5600.0]), np.array([-19.0, 21, -20])); p.pon("huesos", x, z, None, 1.2)
    elif q == "sierra":
        piedras(p, 14, lib * S(9, 16, D) * (D < 170) * S(0.62, 0.9, e.ny) * 0.55, (0.46, 0.38, 0.34), 0.3, 2.4)
        x, z, _ = p.esparce(24, lib * (D > 14) * (D < 90) * ll * 0.35, 3); p.pon("mata", x, z, None, r.uniform(0.9, 1.9, len(x)))
        x, z, _ = p.esparce(60, lib * (D > 17) * (D < 70) * ll * 0.3, 4); p.pon("acacia", x, z, None, r.uniform(0.75, 1.15, len(x)), radio=0.35)
        campamento(p, 1700, 30)
    elif q == "nubes":
        piedras(p, 13, lib * (D < 60) * S(9.5, 13, D) * S(0.6, 0.9, e.ny) * 0.4, (0.56, 0.44, 0.35), 0.3, 1.7)
        x, z, _ = p.esparce(20, lib * (D > 9) * (D < 22) * ll * 0.30, 3); p.pon("mata", x, z, None, r.uniform(0.7, 1.4, len(x)))
        x, z, _ = p.esparce(70, lib * (D > 11) * (D < 20) * ll * 0.25, 5); p.pon("acacia", x, z, None, r.uniform(0.7, 1.0, len(x)), radio=0.35)
    elif q == "muralla":
        piedras(p, 17, lib * (D < 150) * (D > 6) * np.clip(e.grava, 0, 1) * 0.40 * S(6, 22, D), (0.42, 0.30, 0.22), 0.22, 1.5)
        x, z, _ = p.esparce(26, lib * (D > 14) * ll * S(0, 0.4, n_(1 / 140, 40)) * 0.7, 3); p.pon("mata", x, z, None, r.uniform(0.9, 2.0, len(x)))
        x, z, _ = p.esparce(120, lib * (D > 30) * ll * 0.4, 5); p.pon("acacia", x, z, None, r.uniform(0.9, 1.4, len(x)), radio=0.35)
        campamento(p, 1250, -60); campamento(p, 4300, 64)
        a = np.arange(500, e.meta, 640.0); x, z, g = p.ruta(a, np.where(np.arange(len(a)) % 2, 24.0, -26.0)); p.pon("bidon", x, z, g, 1.05, radio=0.32, alto=0.9)
    elif q == "laberinto":
        piedras(p, 6, lib * S(6.8, 9.5, D) * (D < 24) * S(0.55, 0.85, e.ny) * 0.38, (0.74, 0.36, 0.22), 0.25, 1.5)
        x, z, _ = p.esparce(15, lib * (D > 6.5) * (D < 11) * ll * 0.35, 3); p.pon("mata", x, z, None, r.uniform(0.7, 1.4, len(x)))
        a = [v for v in np.arange(420, e.meta - 200, 60.0) if np.abs(e.k[int((v + 200) / PASO) - 4:int((v + 200) / PASO) + 5]).max() < 0.004]
        sel = []
        for v in a:
            if not sel or v - sel[-1] > 520:
                sel.append(v)
        for i, v in enumerate(sel):
            x, z, g = p.ruta(np.array([v]), 0.0); p.pon("arco", x, z, g, 1.0 + 0.25 * (i % 2), (0.80, 0.40, 0.24), y=np.interp(v, e.av, e.yr) + 9.5)
        for pt, qf, i, m in e.cal:          # al fondo de cada callejón, los restos de quien no giró
            v = (qf - pt) / np.hypot(*(qf - pt)); c = pt + v * (m - 3)
            p.pon(["camion", "huesos", "bidon"][i % 3], c[0], c[1], i * 1.3, 0.9 if i % 3 == 0 else 1.2, (1, 1, 1), 0.3 if i % 3 == 0 else 0, radio=1.8 if i % 3 == 0 else 0, alto=2)
    elif q == "salar":
        x, z, g = p.ruta(np.array([1300.0, 3300, 5200, 7200]), np.array([34.0, -36, 40, -33])); p.pon("camion", x, z, g + 0.9, 1, (1, 1, 1), 0.7, radio=2.3, alto=2.5)
        x, z, _ = p.ruta(np.array([800.0, 2300, 4100, 6000]), np.array([-26.0, 25, -28, 25])); p.pon("huesos", x, z, None, 1.25)
        x, z, _ = p.esparce(50, lib * (D > 24) * 0.12, 5); p.pon("bidon", x, z, None, 1.0, (1.1, 1, 1), radio=0.32, alto=0.9)
    elif q == "leones":
        piedras(p, 11, lib * S(8, 14, D) * ll * 0.22, (0.76, 0.58, 0.40), 0.25, 1.3)
        x, z, _ = p.esparce(70, lib * (D > 15) * ll * 0.35, 6); p.pon("aguja1", x, z, None, r.uniform(0.45, 0.95, len(x)), (0.80, 0.60, 0.42), 0.1, radio=1.9, alto=13)
        x, z, _ = p.esparce(26, lib * (D > 12) * ll * 0.2, 3); p.pon("mata", x, z, None, r.uniform(0.8, 1.6, len(x)))
        x, z, g = p.ruta(np.array([2200.0]), np.array([17.0])); p.pon("camion", x, z, g + 0.4, 1, (1, 1, 1), 0.6, radio=2.3, alto=2.5)
    elif q == "bajada":
        x, z, _ = p.esparce(40, lib * (D > 22) * (e.h > 2.5) * S(300, 60, np.asarray(e.h)) * 0.22, 3); p.pon("tufo", x, z, None, r.uniform(1.1, 2.0, len(x)), (0.95, 1.05, 0.8))
        a = np.array([2900.0, 5400.0]); x, z, g = p.ruta(a, 0.0)
        mar = N.en(e.mar4, x, z)
        for i in range(2):          # dos barcos varados en la orilla
            p.pon("pecio", x[i] + 6, z[i] + mar[i] - (6 if i == 0 else 22), 1.1 + i * 0.7, 1.0, (1, 1, 1), 0.4, radio=9.0, alto=12)
        x, z, _ = p.ruta(np.array([2350.0, 3800.0, 6100.0]), np.array([21.0, -20, 21])); p.pon("huesos", x, z, None, 1.7)
        a = np.arange(1900, e.meta, 410.0); x, z, _ = p.ruta(a, 23.0); p.pon("bidon", x, z, None, 1.0, radio=0.32, alto=0.9)
        piedras(p, 16, lib * (D > 20) * S(4, 1, np.asarray(e.h)) * (e.h > -1) * 0.30, (0.36, 0.33, 0.31), 0.3, 2.0)
    elif q == "rayos":
        piedras(p, 7.5, lib * S(3, 9, D) * (D < 60) * (1 - e.agua) * 0.30, (0.46, 0.40, 0.35), 0.28, 2.3, pot=2.8)
        x, z, _ = p.esparce(34, lib * (D > 20) * (D < 48) * ll * 0.35, 4); p.pon("acacia", x, z, None, r.uniform(0.7, 1.2, len(x)), (0.8, 0.9, 0.8), radio=0.35)
        x, z, _ = p.esparce(15, lib * (D > 12) * (D < 44) * ll * (1 - e.agua) * 0.3, 3); p.pon("mata", x, z, None, r.uniform(0.9, 1.7, len(x)), (0.7, 0.7, 0.75))
    elif q == "noche":
        ca = np.array([c[0] for c in e.controles])
        for s_ in (-1, 1):
            x, z, _ = p.ruta(ca, s_ * (np.array([c[1] for c in e.controles]) + 2.2)); p.pon("bengala", x, z, None, 1.2)
        for a, l in ((760, 40), (1900, -44), (3100, 42), (4400, -40), (5400, 44)):
            campamento(p, a, l)
        x, z, _ = p.esparce(40, lib * (D > 18) * 0.12, 3); p.pon("mata", x, z, None, r.uniform(0.9, 1.7, len(x)))
    elif q == "camello":
        x, z, t = e.matas(N); q_ = N.en(D, x, z) < 210
        x, z, t = x[q_], z[q_], t[q_]; r2 = np.random.default_rng(5); u = r2.random(len(x)) < 0.8
        p.pon("tufo", x[u], z[u], None, (0.8 + t * 0.62)[u], np.array([1.22, 1.12, 0.95]) * r2.uniform(0.85, 1.15, (u.sum(), 1)), 0.05)
        x, z, _ = p.esparce(130, lib * (D > 26) * 0.3, 5); p.pon("acacia", x, z, None, r.uniform(0.9, 1.4, len(x)), (1.0, 0.95, 0.8), radio=0.35)
        campamento(p, 1400, 50); campamento(p, 3600, -52); campamento(p, 5600, 55)
    elif q == "blanco":
        x, z, _ = p.esparce(29, lib * (D < 190) * S(5.5, 7, D) * ll * mez(0.10, 0.42, S(12, 30, D)), 8)
        d = np.abs(N.en(N.L, x, z)); ok = (N.en(e.con, x, z) < 0.6); x, z, d = x[ok], z[ok], d[ok]
        k = np.where(d < 13, r.uniform(0.42, 0.75, len(x)), r.uniform(0.55, 1.5, len(x))); t = r.integers(1, 4, len(x))
        for i in (1, 2, 3):
            p.pon("seta%d" % i, x[t == i], z[t == i], None, k[t == i], (0.93, 0.91, 0.88), 0.1, radio=1.75, alto=5)
        piedras(p, 12, lib * S(4, 9, D) * ll * 0.24, (0.90, 0.88, 0.85), 0.2, 1.0)
    elif q == "volcan":
        piedras(p, 14, lib * S(8, 13, D) * (D < 170) * S(0.6, 0.9, e.ny) * (1 - e.lav) * 0.40, (0.21, 0.18, 0.18), 0.3, 2.2)
        s2 = []          # bocas de vapor en mitad del camino y a los lados
        a = 380.0; r2 = np.random.default_rng(9)
        while a < e.meta - 100:
            if not (e.aro[0] - 40 < a < e.aro[1] + 40):
                s2.append((a, r2.uniform(-7.5, 7.5)))
            a += r2.uniform(95, 190)
        s2 = np.array(s2); x, z, _ = p.ruta(s2[:, 0], s2[:, 1]); e.vapor = [[round(float(i), 2), round(float(j), 2), round(float(N.en(e.h, float(i), float(j))), 2)] for i, j in zip(x, z)]
        x, z, _ = p.esparce(55, lib * (D > 16) * (D < 90) * ll * (1 - e.lav) * 0.35, 6); p.pon("humo", x, z, None, r.uniform(0.9, 1.7, len(x)), radio=1.3, alto=1.8)
        e.vapor2 = [[round(float(i), 2), round(float(j), 2), round(float(N.en(e.h, float(i), float(j))), 2)] for i, j in zip(x[:60], z[:60])]
    return p


def tejas(e):
    """Tejas de 17×17: a 4 m junto a la ruta, 8 m algo más allá, y 32 y 128 m hasta el horizonte (hundidas para no asomar)"""
    N, M = e.N, e.M
    e.nx, e.ny, e.nz = normales(e.h, G4); mx, my, mz = normales(e.H, G16)
    lista, datos = [], bytearray()
    q8 = lambda a: np.clip(np.round(a * 255), 0, 255).astype(np.uint8)

    def mete(x0, z0, paso, h, so, ao, rgb, ro, nx, nz, la, bl):
        u = np.clip(np.round((h + 450.0) * 50), 0, 65535).astype(np.uint16)
        c0 = np.stack([(u >> 8).astype(np.uint8), (u & 255).astype(np.uint8), q8(so), q8(ao)], -1)
        c1 = np.dstack([q8(rgb) & 0xFE, q8(ro)])
        c2 = np.stack([q8(nx * 0.5 + 0.5), q8(nz * 0.5 + 0.5), np.clip(np.round(la * 2 + 127.5), 0, 255).astype(np.uint8), q8(bl)], -1)
        lista.append([int(x0), int(z0), paso, len(datos)])
        for c in (c0, c1, c2):
            datos.extend(c.astype(np.uint8).tobytes())

    # qué se cubre: casillas de 128 m; las de cerca van en cuatro de 64
    n1x, n1z = (N.nx - 1) // 32, (N.nz - 1) // 32
    fina = np.zeros((n1z * 2, n1x * 2), int)          # 0 nada, 1 = 4 m, 2 = 8 m
    for j in range(n1z):
        for i in range(n1x):
            d = N.D[j * 32:j * 32 + 33, i * 32:i * 32 + 33].min()
            if d < 330:
                fina[j * 2:j * 2 + 2, i * 2:i * 2 + 2] = 1 if d < 62 else 2
    h = e.h
    for j in range(n1z * 2):
        for i in range(n1x * 2):
            if fina[j, i] == 1:
                a, b = j * 16, i * 16; s = np.s_[a:a + 17, b:b + 17]; hh = h[s].copy()
                for dj, di, borde in ((0, -1, np.s_[:, 0]), (0, 1, np.s_[:, 16]), (-1, 0, np.s_[0, :]), (1, 0, np.s_[16, :])):
                    jj, ii = j + dj, i + di
                    if 0 <= jj < fina.shape[0] and 0 <= ii < fina.shape[1] and fina[jj, ii] == 2:          # junto a una de 8 m: que no quede rendija
                        v = hh[borde]; v[1::2] = (v[:-1:2] + v[2::2]) / 2; hh[borde] = v
                mete(N.x0 + b * 4, N.z0 + a * 4, 4, hh, e.som[s], e.ao[s], e.rgb[s], e.roca[s], e.nx[s], e.nz[s], N.L[s].clip(-63, 63), e.bla[s])
            elif fina[j, i] == 2 and i % 2 == 0 and j % 2 == 0:
                a, b = j * 16, i * 16; s = np.s_[a:a + 33:2, b:b + 33:2]
                mete(N.x0 + b * 4, N.z0 + a * 4, 8, h[s], e.som[s], e.ao[s], e.rgb[s], e.roca[s], e.nx[s], e.nz[s], N.L[s].clip(-63, 63), e.bla[s])
    n4 = sum(1 for t in lista if t[2] == 4); n8 = len(lista) - n4
    # lejos: a 32 m y a 128 m
    for paso, ve in ((32, 2), (128, 8)):
        lado = paso * 16; k = paso // 16
        low = minimum_filter(e.H, 3 if k == 2 else 5)[::k, ::k] - (1.2 if k == 2 else 3.0)
        som = gaussian_filter(e.SOM, k * 0.5)[::k, ::k]; ao = gaussian_filter(e.AO, k * 0.5)[::k, ::k]
        col = np.dstack([gaussian_filter(e.RGB[..., c], k * 0.5)[::k, ::k] for c in range(3)])
        hs = gaussian_filter(e.H, k * 0.45); a_, b_, c_ = normales(hs, G16); nx, ny, nz = a_[::k, ::k], b_[::k, ::k], c_[::k, ::k]
        ro = S(0.93, 0.75, my)[::k, ::k] if e.con_roca else np.zeros_like(low)
        D = M.D[::k, ::k]
        for j in range(0, low.shape[0] - 16, 16):
            for i in range(0, low.shape[1] - 16, 16):
                s = np.s_[j:j + 17, i:i + 17]; d = D[s].min()
                if (paso == 32 and d > 1600) or (paso == 128 and D[s].max() < 1500):
                    continue
                # por debajo de lo que ya está cubierto con más detalle, bien hundida: que no asome por un cañón
                hun = 70.0 * (D[s] < 270) if paso == 32 else 45.0 * S(1500, 1250, D[s])
                mete(M.x0 + i * paso, M.z0 + j * paso, paso, low[s] - hun, som[s], ao[s], col[s], ro[s], nx[s], nz[s], np.full((17, 17), 63.0), np.full((17, 17), 0.3))
    print("  tejas: %d de 4 m, %d de 8 m, %d lejanas, %.2f MB" % (n4, n8, len(lista) - n4 - n8, len(datos) / 1e6))
    return lista, bytes(datos)


def fuegos(p):          # [x, y, z, 1 bengala / 0 hoguera]
    if p.e.clave != "noche":
        return []
    o = []
    for t, k, h in (("bengala", 1, 1.35), ("hoguera", 0, 0.9)):
        for A in p.l.get(t, []):
            o += [[round(float(m[3]), 2), round(float(m[7]) + h, 2), round(float(m[11]), 2), k] for m in A]
    return o


def saca(e):
    if e.clave == "bajada":
        e.mar4 = e.costa(e.N)
    p = cosas(e)
    tl, td = tejas(e)
    b = bytearray(td)
    cos = []
    for t, l in p.l.items():
        A = np.concatenate(l); A = np.hstack([A[:, :12], np.ones((len(A), 4), F), A[:, 12:]]); c = np.floor(A[:, [3, 11]] / 256).astype(int)
        for q in np.unique(c, axis=0):
            m = np.all(c == q, 1)
            cos.append([t, int(m.sum()), len(b), float(q[0] * 256 + 128), float(A[m, 7].mean()), float(q[1] * 256 + 128)]); b += A[m].astype("<f4").tobytes()
    i0 = 40
    L = e.luz
    d = dict(clave=e.clave, nom=e.nom, sub=e.sub, meta=round(float(e.meta), 1), coches=e.coches, tejas=tl, ndat=len(td), cosas=cos, duro=[[round(float(v), 2) for v in q] for q in p.duro],
             ruta=[round(float(v), 3) for v in e.r[i0:].ravel()], yr=[round(float(v), 2) for v in e.yr[i0:]], curva=[round(float(v), 5) for v in e.k[i0:]], curvas=e.curvas, controles=e.controles, puerta=e.puerta,
             polvo=[float(v) for v in e.rgb[(e.N.D < 14) & (e.N.A > 100) & (e.N.A < e.meta)].mean(0)], fuegos=fuegos(p),
             embudo=list(e.embudo), ancho=[float(e.w0), float(e.w1)], luz={k: ([float(x) for x in np.ravel(v)] if np.ndim(v) else float(v)) for k, v in L.items()}, **e.extra())
    json.dump(d, open("/tmp/dk/%s.json" % e.clave, "w"), default=lambda q: q.item()); open("/tmp/dk/%s.bin" % e.clave, "wb").write(b)
    print("  cosas: %d en %d grupos, %d duras; total %.2f MB" % (sum(c[1] for c in cos), len(cos), len(p.duro), len(b) / 1e6))


def saca_obra():
    b = bytearray(); d = {}
    for k, f in obra.TODO.items():
        p, n, c, u, t = f().malla(); assert obra.comprueba(k, (p, n, c, u, t)) == 0, k
        d[k] = [len(p), len(t) * 3, len(b)]
        for a in (p, n, c, u):
            b += a.astype("<f4").tobytes()
        b += t.astype("<i4").tobytes()
    json.dump(d, open("/tmp/dk/obra.json", "w")); open("/tmp/dk/obra.bin", "wb").write(b); print("obra: %d mallas, %.2f MB" % (len(d), len(b) / 1e6))


etapas.Etapa.con_roca = True
etapas.Etapa.extra = lambda e: {}
for E in (etapas.Erg, etapas.Noche, etapas.Bajada, etapas.Camello):
    E.con_roca = False
etapas.Volcan.extra = lambda e: dict(centro=[float(e.c[0]), float(e.c[1]), float(e.R), float(e.ALTO + e.dy)], aro=[float(e.aro[0]), float(e.aro[1])], vapor=e.vapor, vapor2=e.vapor2)

if __name__ == "__main__":
    q = sys.argv[1:]
    if not q or "obra" in q:
        saca_obra()
    for E in etapas.TODAS:
        if not q or E.clave in q:
            print(E.clave); saca(E().monta())
