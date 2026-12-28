"""Las etapas de DAKAR PURO: cada una su desierto, su luz y su mala leche"""
from base import *


def dunas(m, lam, giro, sem, alto, curva=0.32, fil=0.72, sinu=1.0):
    """Cordones de dunas: barlovento tendido, cresta afilada y sinuosa, y cara de avalancha. 0..alto"""
    c, q = np.cos(giro), np.sin(giro)
    f = 1.0 / lam
    wx = m.n(f * 0.42, 2, 0.5, sem + 1) * lam * curva * sinu + m.n(f * 1.3, 2, 0.5, sem + 2) * lam * 0.09 * sinu
    u = (m.X * c - m.Z * q + wx) * f + m.n(f * 0.22, 1, 0.5, sem + 3) * 1.1
    v = u - np.floor(u)
    p = np.where(v < fil, (v / fil), 1 - (v - fil) / (1 - fil))
    p = np.where(v < fil, p ** 1.45, p)          # la cresta queda afilada y el valle, redondo
    p = p * p * (1.6 - 0.6 * p)
    a = np.clip(m.n(f * 0.55, 2, 0.5, sem + 4) * 0.85 + 0.62, 0.05, 1.15)
    return p * a * alto


class Erg(Etapa):
    nom, sub, clave = "MAR DE DUNAS", "Cordones ciegos: no sabes qué hay detrás", "erg"
    sem = 11
    w0, w1 = 12.0, 64.0
    suave = 20
    pend = 0.2
    luz = dict(sol=sol(72, 19), luz=lin(2.35, 1.62, 0.92), cielo=lin(0.20, 0.29, 0.52), rebote=lin(0.20, 0.12, 0.06),
               hor=lin(0.86, 0.66, 0.45), cen=lin(0.13, 0.30, 0.62), glow=lin(0.95, 0.55, 0.22), niebla=0.00034, baja=(20, 45, 0.00035))

    def plan(s, r):
        p = [(230, 0)]
        while sum(q[0] for q in p) < 7400:
            g = r.uniform(24, 78) * r.choice([-1, 1])
            p += [(r.uniform(90, 190), g), (r.uniform(110, 330), r.uniform(-8, 8))]
        return p

    def grande(s, m):
        b = dunas(m, 330, 0.5, s.sem, 62, fil=0.70)
        e = np.clip(m.n(1 / 900, 2, 0.5, 71) * 1.5 + 0.55, 0, 1)
        st = dunas(m, 420, 0.5 + 1.15, s.sem + 40, 66, fil=0.66)
        h = np.maximum(b, st * 0.96) * (0.45 + 0.75 * e)          # donde se cruzan, dunas en estrella
        h = h + m.n(1 / 1700, 2, 0.5, 5) * 26
        return relaja(h, m.g, 0.60, 30)

    def saltos(s, a):
        y = np.zeros_like(a)
        r = np.random.default_rng(s.sem + 5)
        x = 420.0
        while x < s.meta - 150:
            al = r.uniform(5.5, 11.5)
            su, ba = al * r.uniform(10, 14), al * r.uniform(2.6, 3.3)
            d = a - x
            y += np.where(d < 0, al * np.clip(1 + d / su, 0, 1) ** 1.7, al * (1 - S(0, ba, d)))
            x += r.uniform(230, 480)
        return y

    def fino(s, m):
        z = dunas(m, 92, 0.95, s.sem + 9, 7.5)
        w = dunas(m, 31, 0.3, s.sem + 19, 1.5)
        return z + w

    def cama(s, m):
        return dunas(m, 46, 0.7, s.sem + 29, 0.9) * S(3, 12, m.D) + m.n(1 / 26, 2, 0.5, 3) * 0.16

    def retoca(s, m, h, y):
        return relaja(h, m.g, 0.62, 45, S(5, 22, m.D) * (m.A > 60) + 0.0)

    def colores(s):
        for m, h, g, sal in ((s.N, s.h, G4, "n"), (s.M, s.H, G16, "m")):
            nx, ny, nz = normales(h, g)
            v = m.n(1 / 420, 3, 0.55, 21); w = m.n(1 / 60, 2, 0.5, 22)
            c = pinta((lin(0.90, 0.66, 0.42), np.ones_like(h)), (lin(0.86, 0.54, 0.30), S(-0.15, 0.5, v)), (lin(0.95, 0.77, 0.54), S(0.1, 0.6, -v) * 0.8),
                      (lin(0.80, 0.50, 0.29), S(0.90, 0.80, ny) * 0.55), (lin(0.97, 0.80, 0.58), S(0.15, 0.7, w) * 0.35))
            hueco = S(0.6, -0.4, h - gaussian_filter(h, 60 / g))
            if sal == "n":
                s.rgb = c; s.roca = np.zeros_like(h); s.bla = np.clip(mez(0.20, 0.84, S(12, 34, m.D)) + S(0.88, 0.8, ny) * 0.1, 0, 1)
                s.bla = np.where(m.A < 90, 0.05, s.bla)
            else:
                s.RGB = c



def bultos(m, celda, sem, cuando=None, junto=0.42):
    """Puntos repartidos sin orden pero sin amontonarse: (x, z) de cada uno"""
    r = np.random.default_rng(sem)
    x0, x1, z0, z1 = m.X.min(), m.X.max(), m.Z.min(), m.Z.max()
    gx, gz = np.meshgrid(np.arange(x0, x1, celda), np.arange(z0, z1, celda))
    x = gx.ravel() + r.uniform(-junto, junto, gx.size) * celda; z = gz.ravel() + r.uniform(-junto, junto, gx.size) * celda
    return x.astype(F), z.astype(F), r


def estampa(m, x, z, alto, radio, forma):
    """Suma a una rejilla vacía el bulto de cada punto (se queda el más alto)"""
    h = np.zeros((m.nz, m.nx), F)
    for i in range(len(x)):
        R = radio[i]
        i0, i1 = int(max(0, (x[i] - R - m.x0) // m.g)), int(min(m.nx - 1, (x[i] + R - m.x0) // m.g + 1))
        j0, j1 = int(max(0, (z[i] - R - m.z0) // m.g)), int(min(m.nz - 1, (z[i] + R - m.z0) // m.g + 1))
        if i1 <= i0 or j1 <= j0:
            continue
        q = h[j0:j1 + 1, i0:i1 + 1]
        d = np.hypot(m.X[j0:j1 + 1, i0:i1 + 1] - x[i], m.Z[j0:j1 + 1, i0:i1 + 1] - z[i]) / R
        np.maximum(q, alto[i] * forma(d), out=q)
    return h


class Sierra(Etapa):
    nom, sub, clave = "LA SIERRA NEGRA", "Montañas de 400 metros: aquí no vuela nadie", "sierra"
    embudo = (60.0, 230.0)
    sem = 23
    coches = 70
    w0, w1 = 10.0, 58.0
    suave = 24
    pend = 0.15
    sep = 330.0
    luz = dict(sol=sol(-58, 46), luz=lin(2.15, 1.80, 1.36), cielo=lin(0.22, 0.30, 0.46), rebote=lin(0.13, 0.10, 0.08),
               hor=lin(0.62, 0.66, 0.70), cen=lin(0.10, 0.24, 0.52), glow=lin(0.60, 0.46, 0.30), niebla=0.00046, baja=(0, 60, 0.0002))

    def plan(s, r):
        p, l = [(210, 0)], 1
        while sum(q[0] for q in p) < 5900:
            l = -l
            if r.random() < 0.38:          # horquilla
                g = r.uniform(100, 150)
                p += [(g * r.uniform(1.0, 1.25), g * l), (r.uniform(70, 170), 0)]
            else:
                p += [(r.uniform(60, 120), r.uniform(34, 80) * l), (r.uniform(40, 200), r.uniform(-8, 8))]
        return p

    def grande(s, m):
        r = m.n(1 / 1500, 6, 0.5, s.sem, 1, wx=m.n(1 / 700, 2, 0.5, 9) * 130)
        h = 520 * np.clip(r - 0.16, 0, 1) ** 1.15
        h *= 0.30 + 0.70 * S(20, 420, m.D)
        h += 70 * S(16, 150, m.D)
        h = lluvia(h, m.g, 260000, 3, 0.35, 0.25, 2, S(20, 60, m.D))
        su = 78 * np.sin(np.pi * np.clip(m.A / s.meta, 0, 1)) ** 2 * (m.D < 1400)          # el valle entero sube hasta el puerto y baja
        return relaja(h + gaussian_filter(su, 9), m.g, 1.15, 12)

    def saltos(s, a):
        return 2.2 * np.sin(a / 47.0) * S(100, 260, a)

    def fino(s, m):
        c = m.n(1 / 120, 5, 0.55, 31, 1)
        return (c - 0.45) * 26 * S(14, 60, m.D)

    def cama(s, m):
        return m.n(1 / 19, 3, 0.55, 3) * 0.34

    def retoca(s, m, h, y):
        k = S(12, 34, m.D) * (1 - s.llano)
        h = lluvia(h, m.g, 420000, 7, 0.30, 0.3, 2, k)
        # peldaños de roca en lo empinado
        p = 7.0
        q = (h + m.n(1 / 90, 2, 0.5, 8) * 5) / p
        e = (np.floor(q) + S(0.25, 0.85, q - np.floor(q))) * p - m.n(1 / 90, 2, 0.5, 8) * 5
        return mez(h, e, k * 0.55)

    def colores(s):
        for m, h, g, n in ((s.N, s.h, G4, 1), (s.M, s.H, G16, 0)):
            nx, ny, nz = normales(h, g)
            v = m.n(1 / 300, 3, 0.55, 21); w = m.n(1 / 40, 3, 0.55, 22)
            ve = np.sin(h * 0.16 + m.n(1 / 260, 2, 0.5, 12) * 5)
            roca = S(0.90, 0.72, ny)
            c = pinta((lin(0.62, 0.50, 0.40), np.ones_like(h)), (lin(0.54, 0.42, 0.34), S(-0.2, 0.5, v)), (lin(0.72, 0.60, 0.47), S(0.1, 0.6, w) * 0.5),
                      (lin(0.36, 0.29, 0.27), roca), (lin(0.50, 0.37, 0.29), roca * S(0.35, 0.95, ve) * 0.75), (lin(0.24, 0.21, 0.23), roca * S(0.1, 0.6, w) * 0.6))
            if n:
                s.rgb, s.roca = c, roca
                s.bla = np.where(m.D < 14, 0.05, 0.16)
            else:
                s.RGB = c


class Nubes(Etapa):
    nom, sub, clave = "EL PUERTO DE LAS NUBES", "Bancos de nubes y un barranco a cada lado", "nubes"
    embudo = (60.0, 240.0)
    sem = 37
    coches = 60
    w0, w1 = 11.0, 60.0
    sep = 240.0
    BASE = 150.0
    NIVEL = -34.0          # el mar de nubes, bajo la ruta
    luz = dict(sol=sol(-118, 27), luz=lin(1.95, 1.62, 1.28), cielo=lin(0.40, 0.46, 0.60), rebote=lin(0.24, 0.22, 0.22),
               hor=lin(0.86, 0.85, 0.86), cen=lin(0.24, 0.42, 0.72), glow=lin(0.7, 0.5, 0.3), niebla=0.00050, baja=(-30, 9, 0.02))

    def plan(s, r):
        p, l = [(200, 0)], r.choice([-1, 1])
        while sum(q[0] for q in p) < 5400:
            l = -l if r.random() < 0.8 else l
            g = r.choice([r.uniform(28, 55), r.uniform(70, 118)])
            p += [(max(50, g * r.uniform(0.85, 1.3)), g * l), (r.uniform(50, 210), r.uniform(-6, 6))]
        return p

    def grande(s, m):
        a = m.n(1 / 700, 5, 0.52, 3, 1)
        picos = 420 * np.clip(a - 0.40, 0, 1) ** 1.3 * S(150, 420, m.D)
        h = -150 + picos * 1.7 + m.n(1 / 240, 3, 0.5, 4) * 16
        y = np.interp(m.A, s.av, s.lomo())
        cae = y - 170 * S(14, 120, m.D) ** 0.85
        return np.maximum(h, np.where(m.D < 1400, cae, -400)).astype(F)

    def lomo(s):
        a = s.av
        return (13 * np.sin(a / 260.0) + 7 * np.sin(a / 107.0 + 1.3)) * S(60, 400, a)

    def rasante(s, H):
        return s.lomo().astype(F)

    def borde(s, m):
        a, b = s.anchos(m)
        f = m.n(1 / 55, 2, 0.5, 91) * 3.2
        return S(a + f, a + f + 26, m.D)

    def fino(s, m):
        c = m.n(1 / 85, 5, 0.55, 31, 1)
        return (c - 0.45) * 34 * S(18, 60, m.D)

    def cama(s, m):
        return m.n(1 / 22, 3, 0.55, 3) * 0.3

    def retoca(s, m, h, y):
        k = S(12, 26, m.D) * (1 - s.llano)
        h = lluvia(h, m.g, 260000, 7, 0.3, 0.3, 2, k)
        p = 6.0
        q = (h + m.n(1 / 60, 2, 0.5, 8) * 4) / p
        e = (np.floor(q) + S(0.2, 0.8, q - np.floor(q))) * p - m.n(1 / 60, 2, 0.5, 8) * 4
        return mez(h, e, k * 0.6)

    def colores(s):
        for m, h, g, n in ((s.N, s.h, G4, 1), (s.M, s.H, G16, 0)):
            nx, ny, nz = normales(h, g)
            v = m.n(1 / 200, 3, 0.55, 21); w = m.n(1 / 36, 3, 0.55, 22)
            roca = S(0.92, 0.74, ny)
            c = pinta((lin(0.70, 0.55, 0.41), np.ones_like(h)), (lin(0.60, 0.44, 0.33), S(-0.2, 0.5, v)), (lin(0.76, 0.64, 0.50), S(0.1, 0.6, w) * 0.5),
                      (lin(0.50, 0.38, 0.31), roca), (lin(0.66, 0.48, 0.36), roca * S(0.3, 0.9, np.sin(h * 0.21 + v * 6)) * 0.7), (lin(0.34, 0.28, 0.27), roca * S(0.1, 0.6, w) * 0.5))
            if n:
                s.rgb, s.roca = c, roca
                s.bla = np.where(m.D < 14, 0.05, 0.12)
            else:
                s.RGB = c


class Muralla(Etapa):
    nom, sub, clave = "LA MURALLA DE POLVO", "La tormenta te persigue: que no te alcance", "muralla"
    sem = 41
    w0, w1 = 20.0, 90.0
    suave = 14
    pend = 0.17
    luz = dict(sol=sol(58, 30), luz=lin(1.85, 1.38, 0.86), cielo=lin(0.30, 0.28, 0.28), rebote=lin(0.20, 0.13, 0.08),
               hor=lin(0.74, 0.55, 0.36), cen=lin(0.33, 0.38, 0.46), glow=lin(0.6, 0.38, 0.16), niebla=0.00062, baja=(10, 50, 0.0004))

    def plan(s, r):          # siempre más o menos hacia delante: la tormenta tiene que venir de cara
        p, h = [(300, 0)], 0.0
        while sum(q[0] for q in p) < 7800:
            g = r.uniform(22, 62) * (r.choice([-1, 1]) if abs(h) < 12 else -np.sign(h))
            h += g
            p += [(r.uniform(80, 170), g), (r.uniform(160, 360), r.uniform(-5, 5))]
        return p

    def grande(s, m):
        z = S(-0.05, 0.25, m.n(1 / 800, 2, 0.5, 61))
        b = dunas(m, 240, 1.1, s.sem, 30, fil=0.72)
        t = S(0.12, 0.2, m.n(1 / 1300, 3, 0.5, 62)) * 60 * S(250, 420, m.D)          # mesetas al fondo
        t = np.maximum(t * (0.8 + 0.2 * m.n(1 / 90, 3, 0.5, 63)), 0)
        return relaja(np.maximum(b * z + m.n(1 / 500, 3, 0.5, 5) * 9, t), m.g, 0.7, 10)

    def saltos(s, a):
        y = np.zeros_like(a)
        r = np.random.default_rng(8)
        x = 380.0
        while x < s.meta - 120:
            al = r.uniform(2.0, 5.0)
            d = a - x
            y += np.where(d < 0, al * np.clip(1 + d / (al * 9), 0, 1) ** 1.5, al * (1 - S(0, al * 3.4, d)))
            x += r.uniform(150, 420)
        return y

    def fino(s, m):
        return dunas(m, 38, 1.0, 77, 1.6) * S(-0.05, 0.25, m.n(1 / 800, 2, 0.5, 61)) + m.n(1 / 30, 3, 0.5, 78) * 0.5

    def cama(s, m):
        return m.n(1 / 24, 3, 0.55, 3) * 0.3

    def colores(s):
        for m, h, g, n in ((s.N, s.h, G4, 1), (s.M, s.H, G16, 0)):
            nx, ny, nz = normales(h, g)
            z = S(-0.05, 0.25, m.n(1 / 800, 2, 0.5, 61) + m.n(1 / 70, 3, 0.5, 64) * 0.12)
            v = m.n(1 / 260, 3, 0.55, 21); w = m.n(1 / 40, 3, 0.55, 22)
            roca = S(0.88, 0.70, ny) * S(260, 330, m.D)
            c = pinta((lin(0.60, 0.44, 0.31), np.ones_like(h)), (lin(0.50, 0.35, 0.25), S(-0.1, 0.5, w)), (lin(0.84, 0.60, 0.36), z), (lin(0.80, 0.50, 0.28), z * S(-0.1, 0.5, v)),
                      (lin(0.46, 0.30, 0.21), roca))
            if n:
                s.rgb, s.roca = c, roca
                s.bla = np.where(m.A < 90, 0.05, mez(0.10, 0.62, z) * mez(0.6, 1.0, S(16, 40, m.D)))
                s.grava = 1 - z
            else:
                s.RGB = c


class Laberinto(Etapa):
    nom, sub, clave = "EL LABERINTO ROJO", "Horquillas entre paredes y callejones sin salida", "laberinto"
    embudo = (40.0, 160.0)
    sem = 53
    coches = 50
    w0, w1 = 9.0, 17.0
    suave = 30
    pend = 0.07
    sep = 105.0
    luz = dict(sol=sol(35, 58), luz=lin(2.45, 1.90, 1.32), cielo=lin(0.24, 0.27, 0.38), rebote=lin(0.40, 0.17, 0.08),
               hor=lin(0.80, 0.62, 0.50), cen=lin(0.10, 0.28, 0.64), glow=lin(0.5, 0.35, 0.2), niebla=0.0006, baja=(0, 40, 0.0004))

    def plan(s, r):
        p, l = [(190, 0)], 1
        while sum(q[0] for q in p) < 4700:
            l = -l if r.random() < 0.85 else l
            u = r.random()
            if u < 0.30:
                g = r.uniform(120, 165); p += [(g * 0.62, g * l), (r.uniform(60, 150), 0)]
            elif u < 0.75:
                g = r.uniform(62, 95); p += [(g * 0.62, g * l), (r.uniform(40, 150), 0)]
            else:
                p += [(60, 34 * l), (45, -40 * l), (r.uniform(40, 120), 0)]
        return p

    def callejones(s):
        """Donde la curva es cerrada, el cañón también sigue recto… y no lleva a ninguna parte"""
        o = []
        for a, si, g, l in s.curvas:
            if g > 58:
                i = int((a + 200) / PASO) + 2
                t = s.r[i] - s.r[i - 2]; t = t / np.hypot(*t)
                m = 40 + (int(a) * 7) % 34
                o.append((s.r[i] - t * 6, s.r[i] + t * m, i, m))
        return o

    def lejos(s, m):
        d = np.full(m.X.shape, 999.0, F); y = np.zeros(m.X.shape, F)
        for p, q, i, l in s.cal:
            v = q - p; L = np.hypot(*v); v = v / L
            u = np.clip((m.X - p[0]) * v[0] + (m.Z - p[1]) * v[1], 0, L)
            e = np.hypot(m.X - p[0] - u * v[0], m.Z - p[1] - u * v[1])
            w = e < d
            d = np.where(w, e, d); y = np.where(w, i * PASO - 200.0, y)
        return d, y

    def grande(s, m):
        s.cal = s.callejones()
        t = m.n(1 / 420, 4, 0.5, 5)
        h = 58 + 34 * t + 26 * S(0.05, 0.12, m.n(1 / 800, 3, 0.5, 6))
        return h

    def rasante(s, H):
        a = s.av
        return ((5 * np.sin(a / 190.0) + 2.5 * np.sin(a / 71.0 + 2)) * S(60, 300, a)).astype(F)

    def borde(s, m):
        a, b = s.anchos(m)
        f = m.n(1 / 34, 3, 0.55, 91) * 4.6 + m.n(1 / 120, 2, 0.5, 92) * 3.4
        w = np.maximum(a + f * (m.A > 90), 6.6)
        d, _ = s.lejos(m)
        k = np.minimum(m.D - w, d - 7.5 - f * 0.7)
        return S(0, mez(7.5, 60, S(150, 40, m.A)), k)

    def fino(s, m):
        return m.n(1 / 60, 4, 0.5, 31) * 7

    def cama(s, m):
        return m.n(1 / 17, 3, 0.55, 3) * 0.3

    def retoca(s, m, h, y):
        # estratos: escalones cada pocos metros con salientes y entrantes
        p = 9.5
        n = m.n(1 / 80, 2, 0.5, 8) * 3
        q = (h - y + n) / p
        e = (np.floor(q) + S(0.05, 0.42, q - np.floor(q))) * p + y - n
        return np.where(s.llano > 0.995, h, mez(h, e, 0.62)).astype(F)

    def colores(s):
        for m, h, g, n in ((s.N, s.h, G4, 1), (s.M, s.H, G16, 0)):
            nx, ny, nz = normales(h, g)
            v = m.n(1 / 200, 3, 0.55, 21); w = m.n(1 / 30, 3, 0.55, 22)
            b = np.sin(h * 0.36 + v * 3); b2 = np.sin(h * 0.93 + 1 + v * 5)
            roca = S(0.93, 0.76, ny)
            c = pinta((lin(0.80, 0.50, 0.33), np.ones_like(h)), (lin(0.70, 0.38, 0.24), S(-0.2, 0.5, v)), (lin(0.86, 0.60, 0.42), S(0.1, 0.6, w) * 0.5),
                      (lin(0.72, 0.31, 0.18), roca), (lin(0.86, 0.52, 0.33), roca * S(0.3, 0.8, b) * 0.85), (lin(0.52, 0.19, 0.13), roca * S(0.35, 0.8, b2) * 0.6), (lin(0.93, 0.74, 0.56), roca * S(0.86, 0.97, np.sin(h * 0.21 + 2)) * 0.8))
            if n:
                s.rgb, s.roca = c, roca
                s.bla = np.full(h.shape, 0.10, F)
            else:
                s.RGB = c


class Salar(Etapa):
    nom, sub, clave = "EL SALAR", "A fondo sobre la sal; fuera de la costra, barro", "salar"
    sem = 67
    w0, w1 = 40.0, 120.0
    sep = 300.0
    luz = dict(sol=sol(20, 14), luz=lin(1.42, 1.12, 0.84), cielo=lin(0.34, 0.42, 0.60), rebote=lin(0.16, 0.15, 0.16),
               hor=lin(0.93, 0.80, 0.72), cen=lin(0.16, 0.36, 0.74), glow=lin(1.0, 0.55, 0.22), niebla=0.00020, baja=(0, 20, 0.0002))

    def plan(s, r):
        p, l = [(360, 0)], r.choice([-1, 1])
        while sum(q[0] for q in p) < 8600:
            l = -l if r.random() < 0.7 else l
            g = r.choice([r.uniform(80, 100), r.uniform(80, 100), r.uniform(120, 140), 45])
            p += [(g * r.uniform(1.0, 1.35), g * l), (r.uniform(300, 620), 0)]
        return p

    def grande(s, m):
        r = m.n(1 / 1700, 6, 0.5, 5, 1)
        h = 420 * np.clip(r - 0.22, 0, 1) * S(700, 1450, m.D)
        return lluvia(h, m.g, 200000, 3, 0.35, 0.25, 2, (h > 2).astype(F))

    def rasante(s, H):
        return np.zeros(len(s.av), F)

    def costra(s, m):          # 1 = se ha roto y hay salmuera
        w = 21 + m.n(1 / 130, 2, 0.5, 91) * 9 + m.n(1 / 26, 3, 0.55, 92) * 5
        a = S(120, 60, m.A) * 50
        return S(0, 7, m.D - w - a) * S(-0.42, -0.1, m.n(1 / 150, 3, 0.5, 93))

    def fino(s, m):
        return 0.0

    def cama(s, m):
        return m.n(1 / 60, 2, 0.5, 3) * 0.05

    def retoca(s, m, h, y):
        return h - 0.32 * s.costra(m)

    def colores(s):
        for m, h, g, n in ((s.N, s.h, G4, 1), (s.M, s.H, G16, 0)):
            nx, ny, nz = normales(h, g)
            k = s.costra(m)
            v = m.n(1 / 240, 3, 0.55, 21); w = m.n(1 / 40, 3, 0.55, 22)
            monte = S(1.5, 9, h)
            c = pinta((lin(0.93, 0.92, 0.91), np.ones_like(h)), (lin(0.86, 0.84, 0.84), S(-0.1, 0.5, v)), (lin(0.96, 0.92, 0.88), S(0.1, 0.6, w) * 0.5), (lin(0.62, 0.60, 0.58), k * 0.85),
                      (lin(0.55, 0.40, 0.36), monte), (lin(0.42, 0.30, 0.31), monte * S(0.95, 0.8, ny)))
            if n:
                s.rgb, s.roca = c, monte * S(0.95, 0.8, ny)
                s.bla = np.clip(0.02 + k * 0.96, 0, 1)
            else:
                s.RGB = c


class Leones(Etapa):
    nom, sub, clave = "LOS LEONES DE BARRO", "Talco hasta los ejes y rocas talladas por el viento", "leones"
    sem = 71
    w0, w1 = 11.0, 26.0
    sep = 260.0
    luz = dict(sol=sol(-70, 26), luz=lin(2.10, 1.62, 1.06), cielo=lin(0.26, 0.31, 0.42), rebote=lin(0.24, 0.18, 0.11),
               hor=lin(0.86, 0.72, 0.52), cen=lin(0.20, 0.34, 0.54), glow=lin(0.7, 0.45, 0.2), niebla=0.00075, baja=(4, 14, 0.0012))
    EJE = 0.32

    def plan(s, r):
        p, l = [(260, 12)], r.choice([-1, 1])
        while sum(q[0] for q in p) < 6700:
            l = -l
            g = r.uniform(26, 72)
            p += [(max(60, g * r.uniform(1.2, 1.9)), g * l), (r.uniform(90, 300), r.uniform(-6, 6))]
        return p

    def yardas(s, m, sem, f, um):
        a = m.n(f, 3, 0.45, sem, ez=0.24, giro=s.EJE)          # alargadas a favor del viento
        return S(um, um + 0.16, a) * (0.72 + 0.5 * np.clip(a, 0, 1)), a

    def grande(s, m):
        return m.n(1 / 900, 2, 0.5, 5) * 12

    def fino(s, m):
        y1, a1 = s.yardas(m, 11, 1 / 62, 0.10)
        y2, a2 = s.yardas(m, 27, 1 / 34, 0.16)
        lib = S(11, 22, m.D) * (1 - S(170, 90, m.A) * S(90, 60, m.D))
        s.yar = np.maximum(y1, y2 * 0.55) * lib
        return s.yar * 17 + m.n(1 / 24, 3, 0.5, 78) * 0.5

    def borde(s, m):
        a, b = s.anchos(m)
        return S(a, b, m.D)

    def cama(s, m):
        ro = np.abs(np.abs(m.L + m.n(1 / 90, 2, 0.5, 80) * 5) - 2.6)
        return m.n(1 / 15, 3, 0.55, 3) * 0.42 - 0.35 * S(2.2, 0.4, ro)

    def retoca(s, m, h, y):
        p = 4.2
        n = m.n(1 / 70, 2, 0.5, 8) * 1.5
        q = (h + n) / p
        e = (np.floor(q) + S(0.15, 0.7, q - np.floor(q))) * p - n
        return mez(h, e, S(1.5, 5, h - y) * 0.55).astype(F)

    def colores(s):
        for m, h, g, n in ((s.N, s.h, G4, 1), (s.M, s.H, G16, 0)):
            nx, ny, nz = normales(h, g)
            v = m.n(1 / 220, 3, 0.55, 21); w = m.n(1 / 30, 3, 0.55, 22)
            c = pinta((lin(0.86, 0.73, 0.54), np.ones_like(h)), (lin(0.78, 0.61, 0.43), S(-0.2, 0.5, v)), (lin(0.93, 0.83, 0.66), S(0.0, 0.6, w) * 0.6))
            if n:
                y = np.interp(m.A, s.av, s.yr)
                r = np.clip(S(1.0, 4.0, h - y) * S(0.985, 0.88, ny) + S(0.93, 0.8, ny), 0, 1)
                ca = np.sin((h - y) * 1.5 + v * 4)
                c = pinta((c, None), (lin(0.72, 0.52, 0.36), r), (lin(0.86, 0.68, 0.48), r * S(0.1, 0.8, ca) * 0.8), (lin(0.58, 0.40, 0.29), r * S(0.2, 0.8, -ca) * 0.5))
                s.rgb, s.roca = c, r
                s.bla = np.where(m.A < 90, 0.08, np.clip(mez(0.36, 0.80, S(6, 18, m.D)) + 0.2 * w, 0.2, 0.92)) * (1 - 0.8 * r)
            else:
                s.RGB = c


class Bajada(Etapa):
    nom, sub, clave = "LA GRAN BAJADA", "Trescientos metros de arena cuesta abajo hasta el mar", "bajada"
    sem = 83
    w0, w1 = 16.0, 80.0
    sep = 200.0
    ALTO = 300.0
    luz = dict(sol=sol(-38, 24), luz=lin(2.05, 1.62, 1.12), cielo=lin(0.28, 0.36, 0.52), rebote=lin(0.18, 0.14, 0.10),
               hor=lin(0.80, 0.78, 0.76), cen=lin(0.16, 0.36, 0.66), glow=lin(0.85, 0.58, 0.32), niebla=0.00030, baja=(6, 26, 0.0007))

    def plan(s, r):
        p = [(430, 0), (110, 24), (150, -48), (170, 50), (170, -52), (150, 46), (120, -20), (240, 0), (190, r.choice([-1, 1]) * 96)]
        while sum(q[0] for q in p) < 7300:
            g = r.uniform(24, 62)
            p += [(g * r.uniform(1.5, 2.4), g), (r.uniform(90, 260), 0), (g * r.uniform(1.5, 2.4), -g), (r.uniform(120, 300), 0)]
        return p

    def costa(s, m):          # metros de tierra que quedan hasta el agua
        q = s.r[s.av > 1650]
        o = np.argsort(q[:, 0])
        xs = np.arange(q[:, 0].min(), q[:, 0].max(), 20.0)
        zc = np.array([q[np.abs(q[:, 0] - x) < 90, 1].max() for x in xs])
        zc = gaussian_filter1d(zc, 9, mode="nearest")
        return (np.interp(m.X, xs, zc) + 95 + m.n(1 / 700, 3, 0.5, 14) * 45 - m.Z).astype(F)

    def cuesta(s, x, z, n):
        return s.ALTO * (1 - S(400, 1560, z + n * 70))

    def grande(s, m):
        n = m.n(1 / 500, 3, 0.5, 15)
        c = s.cuesta(m.X, m.Z, n)
        pie = S(0.0, 40.0, c)
        lomos = np.abs(m.n(1 / 260, 3, 0.5, 16, ez=0.3)) * 34 * pie * S(s.ALTO, s.ALTO * 0.8, c)          # aristas que bajan
        arr = dunas(m, 300, 1.3, 17, 26) * S(s.ALTO * 0.93, s.ALTO, c)
        ab = dunas(m, 210, 0.9, 18, 15) * (1 - pie) * S(20, 140, s.costa(m))
        h = c + lomos + arr + ab
        s.mar = s.costa(m)
        return mez(-14, h, S(-160, 26, s.mar)).astype(F)

    def rasante(s, H):
        x, z = s.r[:, 0], s.r[:, 1]
        n = s.M.en(s.M.n(1 / 500, 3, 0.5, 15), x, z)
        y = gaussian_filter1d(s.cuesta(x, z, n), 9, mode="nearest")
        y0 = y[40]
        ab = gaussian_filter1d(s.M.en(H, x, z), 9, mode="nearest")
        y = np.where(s.av > 1900, np.maximum(ab, 1.6), y)
        y = gaussian_filter1d(y, 6, mode="nearest")
        return (y + s.saltos(s.av)).astype(F)

    def saltos(s, a):
        y = np.zeros_like(a)
        r = np.random.default_rng(8)
        for x in list(np.arange(620, 1500, 165)) + list(np.arange(2150, s.meta - 150, 330)):
            al = r.uniform(3.0, 6.0) if x > 1800 else r.uniform(2.5, 4.5)
            d = a - x
            y += np.where(d < 0, al * np.clip(1 + d / (al * 9), 0, 1) ** 1.6, al * (1 - S(0, al * 3.2, d)))
        return y

    def fino(s, m):
        return dunas(m, 60, 1.0, 77, 3.0) * S(30, 90, s.costa(m)) + m.n(1 / 30, 3, 0.5, 78) * 0.4

    def cama(s, m):
        return m.n(1 / 26, 3, 0.55, 3) * 0.28

    def retoca(s, m, h, y):
        return relaja(h, m.g, 0.64, 25, S(8, 26, m.D) * (m.A > 60))

    def colores(s):
        for m, h, g, n in ((s.N, s.h, G4, 1), (s.M, s.H, G16, 0)):
            nx, ny, nz = normales(h, g)
            v = m.n(1 / 300, 3, 0.55, 21); w = m.n(1 / 40, 3, 0.55, 22)
            moj = S(1.6, 0.1, h)
            c = pinta((lin(0.84, 0.70, 0.53), np.ones_like(h)), (lin(0.76, 0.58, 0.42), S(-0.2, 0.5, v)), (lin(0.92, 0.81, 0.65), S(0.0, 0.6, w) * 0.5), (lin(0.70, 0.52, 0.38), S(0.92, 0.82, ny) * 0.5),
                      (lin(0.46, 0.36, 0.28), moj))
            if n:
                s.rgb, s.roca = c, np.zeros_like(h)
                s.bla = np.where(m.A < 90, 0.08, mez(0.20, 0.74, S(12, 40, m.D)) * (1 - 0.7 * moj))
            else:
                s.RGB = c


class Rayos(Etapa):
    nom, sub, clave = "EL WADI DE LOS RAYOS", "Lluvia, barro, pedruscos… y el rayo busca al que vuela", "rayos"
    sem = 97
    coches = 80
    w0, w1 = 26.0, 58.0
    sep = 300.0
    luz = dict(sol=sol(150, 40), luz=lin(0.42, 0.46, 0.55), cielo=lin(0.34, 0.39, 0.48), rebote=lin(0.09, 0.08, 0.08),
               hor=lin(0.30, 0.33, 0.38), cen=lin(0.10, 0.12, 0.16), glow=lin(0.03, 0.04, 0.05), niebla=0.00130, baja=(4, 16, 0.0012))

    def plan(s, r):
        p, l = [(230, 0)], r.choice([-1, 1])
        while sum(q[0] for q in p) < 6000:
            l = -l
            g = r.uniform(38, 98)
            p += [(g * r.uniform(1.2, 1.8), g * l), (r.uniform(60, 210), r.uniform(-6, 6))]
        return p

    def grande(s, m):
        r = m.n(1 / 1100, 5, 0.5, 5, 1)
        h = 26 + 230 * np.clip(r - 0.2, 0, 1) * S(60, 500, m.D)
        return np.maximum(lluvia(h, m.g, 220000, 3, 0.35, 0.25, 2, S(40, 90, m.D)), 15 + 8 * m.n(1 / 300, 3, 0.5, 6))

    def rasante(s, H):
        a = s.av
        return ((3 * np.sin(a / 210.0) + 1.2 * np.sin(a / 83.0)) * S(80, 260, a)).astype(F)

    def borde(s, m):
        a, b = s.anchos(m)
        f = m.n(1 / 60, 3, 0.55, 91) * 9
        return S(a + f, a + f + 15, m.D)

    def cauces(s, m):          # brazos del río: van y vienen de una orilla a otra
        q = m.n(1 / 500, 1, 0.5, 95) * 2
        l1 = 17 * np.sin(m.A / 74.0 + q); l2 = 15 * np.sin(m.A / 47.0 + 2.4 - q)
        w = 3.4 + 1.8 * m.n(1 / 70, 2, 0.5, 96)
        return np.maximum(S(w + 2.4, w, np.abs(m.L - l1)), S(w + 1.2, w - 0.8, np.abs(m.L - l2)) * 0.9) * S(100, 160, m.A) * S(36, 28, m.D)

    def fino(s, m):
        return (m.n(1 / 80, 5, 0.55, 31, 1) - 0.4) * 15

    def cama(s, m):
        s.agua = s.cauces(m)
        return m.n(1 / 12, 3, 0.6, 3) * 0.46 * (1 - s.agua) + m.n(1 / 60, 2, 0.5, 4) * 0.5 - 0.75 * s.agua

    def retoca(s, m, h, y):
        k = S(28, 46, m.D) * (1 - s.llano)
        h = np.maximum(lluvia(h, m.g, 260000, 7, 0.3, 0.3, 2, k), y - 1.0 + 9.0 * S(34, 70, m.D))
        p = 3.6
        q = (h - y + m.n(1 / 60, 2, 0.5, 8) * 2) / p
        e = (np.floor(q) + S(0.2, 0.75, q - np.floor(q))) * p + y - m.n(1 / 60, 2, 0.5, 8) * 2
        return mez(h, e, k * 0.6)

    def colores(s):
        for m, h, g, n in ((s.N, s.h, G4, 1), (s.M, s.H, G16, 0)):
            nx, ny, nz = normales(h, g)
            v = m.n(1 / 200, 3, 0.55, 21); w = m.n(1 / 24, 3, 0.55, 22)
            roca = S(0.94, 0.78, ny)
            c = pinta((lin(0.52, 0.45, 0.38), np.ones_like(h)), (lin(0.42, 0.36, 0.31), S(-0.2, 0.5, v)), (lin(0.62, 0.56, 0.49), S(0.0, 0.6, w) * 0.6), (lin(0.40, 0.31, 0.26), roca), (lin(0.52, 0.38, 0.29), roca * S(0.2, 0.9, np.sin(h * 0.5 + v * 5)) * 0.6))
            if n:
                c = pinta((c, None), (lin(0.30, 0.22, 0.16), s.agua))
                s.rgb, s.roca = c, roca
                s.bla = np.clip(0.10 + 0.84 * s.agua, 0, 1)
            else:
                s.RGB = c


class Noche(Etapa):
    nom, sub, clave = "LA NOCHE DEL ERG", "Sin luz: sigue las bengalas", "noche"
    sem = 101
    coches = 80
    w0, w1 = 12.0, 62.0
    suave = 20
    pend = 0.18
    luz = dict(sol=sol(125, 38), luz=lin(0.150, 0.235, 0.420), cielo=lin(0.010, 0.019, 0.050), rebote=lin(0.004, 0.006, 0.012),
               hor=lin(0.030, 0.050, 0.095), cen=lin(0.004, 0.008, 0.024), glow=lin(0.02, 0.03, 0.05), niebla=0.00080, baja=(6, 20, 0.0006))

    def plan(s, r):
        p, l = [(220, 0)], r.choice([-1, 1])
        while sum(q[0] for q in p) < 6000:
            l = -l if r.random() < 0.8 else l
            g = r.choice([r.uniform(30, 60), r.uniform(75, 115)])
            p += [(max(70, g * r.uniform(1.1, 1.5)), g * l), (r.uniform(80, 260), r.uniform(-6, 6))]
        return p

    def grande(s, m):
        return relaja(np.maximum(dunas(m, 280, -0.6, s.sem, 48, fil=0.7), dunas(m, 340, 0.7, s.sem + 40, 44)) + m.n(1 / 1500, 2, 0.5, 5) * 18, m.g, 0.6, 30)

    def saltos(s, a):
        y = np.zeros_like(a)
        r = np.random.default_rng(12)
        x = 400.0
        while x < s.meta - 120:
            al = r.uniform(3.5, 7.5)
            d = a - x
            y += np.where(d < 0, al * np.clip(1 + d / (al * 9), 0, 1) ** 1.6, al * (1 - S(0, al * 3.0, d)))
            x += r.uniform(260, 520)
        return y

    fino = lambda s, m: dunas(m, 84, 0.1, s.sem + 9, 6.0) + dunas(m, 30, -0.4, s.sem + 19, 1.3)
    cama = Erg.cama
    retoca = Erg.retoca

    def colores(s):
        for m, h, g, n in ((s.N, s.h, G4, 1), (s.M, s.H, G16, 0)):
            nx, ny, nz = normales(h, g)
            v = m.n(1 / 420, 3, 0.55, 21); w = m.n(1 / 60, 2, 0.5, 22)
            c = pinta((lin(0.86, 0.66, 0.46), np.ones_like(h)), (lin(0.80, 0.55, 0.36), S(-0.15, 0.5, v)), (lin(0.93, 0.78, 0.58), S(0.1, 0.6, w) * 0.5))
            if n:
                s.rgb, s.roca = c, np.zeros_like(h)
                s.bla = np.where(m.A < 90, 0.05, mez(0.20, 0.82, S(12, 34, m.D)))
            else:
                s.RGB = c


class Camello(Etapa):
    nom, sub, clave = "HIERBA DE CAMELLO", "Miles de montículos: el que corre, rebota", "camello"
    sem = 113
    w0, w1 = 60.0, 160.0
    sep = 260.0
    luz = dict(sol=sol(-24, 9), luz=lin(2.0, 1.20, 0.62), cielo=lin(0.30, 0.34, 0.50), rebote=lin(0.12, 0.08, 0.06),
               hor=lin(0.95, 0.66, 0.46), cen=lin(0.20, 0.30, 0.56), glow=lin(1.3, 0.62, 0.22), niebla=0.00050, baja=(1, 7, 0.0022))

    def plan(s, r):
        p, l = [(240, 0)], r.choice([-1, 1])
        while sum(q[0] for q in p) < 6900:
            l = -l if r.random() < 0.7 else l
            g = r.uniform(24, 84)
            p += [(g * r.uniform(1.4, 2.0), g * l), (r.uniform(120, 340), r.uniform(-6, 6))]
        return p

    def grande(s, m):
        return m.n(1 / 700, 3, 0.5, 5) * 13 + dunas(m, 420, 0.8, 6, 26) * S(200, 420, m.D)

    def saltos(s, a):
        return 1.3 * np.sin(a / 41.0) * S(100, 220, a) * np.sin(a / 173.0)

    def matas(s, m):
        if not hasattr(s, "_ma"):
            x, z, r = bultos(m, 10.5, 7)
            d = np.abs(m.en(m.L, x, z)); a = m.en(m.A, x, z)
            den = m.en(m.n(1 / 170, 2, 0.5, 9), x, z)
            q = (d < 330) & (a > 105) & (a < s.meta + 250) & (r.random(len(x)) < np.clip(0.62 + den * 1.0, 0.12, 0.95) * np.where(d < 3.0, 0.10, np.where(d < 7, 0.5, 1.0)))
            x, z = x[q], z[q]
            t = r.uniform(0.75, 1.75, len(x)) * np.where(d[q] < 9, 0.7, 1.0)
            s._ma = (x, z, t)
        return s._ma

    def fino(s, m):
        return 0.0

    def cama(s, m):
        return m.n(1 / 22, 3, 0.55, 3) * 0.24

    def retoca(s, m, h, y):
        x, z, t = s.matas(m)
        s.bul = estampa(m, x, z, t, 2.6 + t * 2.4, lambda d: np.clip(1 - d * d, 0, 1) ** 1.5)
        return (h + s.bul).astype(F)

    def colores(s):
        for m, h, g, n in ((s.N, s.h, G4, 1), (s.M, s.H, G16, 0)):
            nx, ny, nz = normales(h, g)
            v = m.n(1 / 260, 3, 0.55, 21); w = m.n(1 / 40, 3, 0.55, 22)
            c = pinta((lin(0.80, 0.65, 0.47), np.ones_like(h)), (lin(0.72, 0.54, 0.38), S(-0.2, 0.5, v)), (lin(0.88, 0.76, 0.58), S(0.0, 0.6, w) * 0.5), (lin(0.62, 0.55, 0.36), S(160, 360, m.D) * 0.5 * S(-0.3, 0.3, w)))
            if n:
                c = pinta((c, None), (lin(0.60, 0.50, 0.32), S(0.25, 1.1, s.bul) * 0.75))
                s.rgb, s.roca = c, np.zeros_like(h)
                s.bla = np.where(m.A < 90, 0.06, 0.24 + 0.3 * S(0.2, 1.0, s.bul))
            else:
                s.RGB = c


class Blanco(Etapa):
    nom, sub, clave = "EL DESIERTO BLANCO", "Setas de tiza: eslalon o parachoques", "blanco"
    sem = 127
    coches = 80
    w0, w1 = 15.0, 70.0
    sep = 260.0
    luz = dict(sol=sol(-66, 12), luz=lin(1.75, 1.02, 0.66), cielo=lin(0.36, 0.38, 0.62), rebote=lin(0.16, 0.12, 0.12),
               hor=lin(0.96, 0.64, 0.52), cen=lin(0.22, 0.28, 0.60), glow=lin(1.1, 0.45, 0.22), niebla=0.00038, baja=(2, 12, 0.0008))

    def plan(s, r):
        p, l = [(230, 0)], r.choice([-1, 1])
        while sum(q[0] for q in p) < 6200:
            l = -l
            g = r.uniform(40, 86)
            p += [(g * r.uniform(1.0, 1.5), g * l), (r.uniform(50, 230), r.uniform(-6, 6))]
        return p

    def grande(s, m):
        t = S(0.16, 0.24, m.n(1 / 900, 3, 0.5, 6)) * 46 * S(220, 330, m.D)
        return m.n(1 / 600, 3, 0.5, 5) * 9 + t

    def saltos(s, a):
        return 2.4 * np.sin(a / 58.0) * S(100, 240, a) * np.sin(a / 211.0 + 1)

    def conos(s, m):
        if not hasattr(s, "_co"):
            x, z, r = bultos(m, 62, 17)
            d = np.abs(m.en(m.L, x, z)); a = m.en(m.A, x, z)
            R = r.uniform(9, 26, len(x))
            q = (d > 17 + R) & (d < 380) & (a > 60) & (a < s.meta + 280) & (r.random(len(x)) < 0.62)
            s._co = (x[q], z[q], R[q] * r.uniform(0.42, 0.85, q.sum()), R[q])
        return s._co

    def fino(s, m):
        x, z, al, R = s.conos(m)
        c = estampa(m, x, z, al, R, lambda d: np.where(d < 0.42, 1 - 0.35 * (d / 0.42) ** 2, 0.65 * np.clip((1 - d) / 0.58, 0, 1) ** 1.6))
        s.con = c
        return c * (0.92 + 0.3 * m.n(1 / 14, 3, 0.55, 18)) + m.n(1 / 26, 3, 0.5, 78) * 0.7

    def cama(s, m):
        return m.n(1 / 20, 3, 0.55, 3) * 0.3

    def colores(s):
        for m, h, g, n in ((s.N, s.h, G4, 1), (s.M, s.H, G16, 0)):
            nx, ny, nz = normales(h, g)
            v = m.n(1 / 180, 3, 0.55, 21); w = m.n(1 / 34, 4, 0.55, 22)
            ar = S(-0.05, 0.22, m.n(1 / 110, 4, 0.55, 23)) * S(0.93, 0.98, ny)          # lenguas de arena ocre sobre la tiza
            c = pinta((lin(0.92, 0.90, 0.86), np.ones_like(h)), (lin(0.84, 0.81, 0.77), S(-0.1, 0.5, v)), (lin(0.86, 0.68, 0.44), ar * 0.92), (lin(0.80, 0.58, 0.36), ar * S(0, 0.5, w) * 0.7), (lin(0.97, 0.95, 0.92), S(0.95, 0.85, ny)))
            if n:
                s.rgb, s.roca = c, S(0.95, 0.82, ny)
                s.bla = np.where(m.A < 90, 0.05, 0.05 + 0.34 * ar)
            else:
                s.RGB = c


class Volcan(Etapa):
    nom, sub, clave = "EL VOLCÁN", "Por el borde del cráter, con la lava esperando abajo", "volcan"
    embudo = (60.0, 240.0)
    sem = 131
    coches = 60
    w0, w1 = 11.0, 40.0
    sep = 170.0
    RC = 300.0
    ALTO = 210.0
    luz = dict(sol=sol(100, 16), luz=lin(1.10, 0.62, 0.38), cielo=lin(0.24, 0.23, 0.28), rebote=lin(0.13, 0.05, 0.03),
               hor=lin(0.46, 0.25, 0.17), cen=lin(0.10, 0.09, 0.12), glow=lin(0.7, 0.24, 0.08), niebla=0.00072, baja=(0, 60, 0.0003))

    def plan(s, r):
        q = 1
        p = [(200, 0)]
        for g in (r.uniform(40, 70), -r.uniform(80, 130), r.uniform(90, 140), -r.uniform(60, 100), r.uniform(20, 60)):
            p += [(max(70, abs(g) * 1.15), g), (r.uniform(130, 260), 0)]
        s.i_aro = len(p)
        p += [(80, -62), (np.radians(238) * s.RC, 238), (70, -70)]
        l = 1
        while sum(k[0] for k in p) < 5600:
            g = r.uniform(50, 120) * l; l = -l
            p += [(abs(g) * 1.1, g), (r.uniform(120, 260), 0)]
        return p

    def grande(s, m):
        # el aro es un arco de radio RC: su centro es el cráter
        a0 = sum(q[0] for q in s.pl[:s.i_aro + 1]); a1 = a0 + s.pl[s.i_aro + 1][0]
        s.aro = (a0, a1)
        i0, i1 = int((a0 + 200) / PASO), int((a1 + 200) / PASO)
        p1, p2, p3 = s.r[i0 + 6], s.r[(i0 + i1) // 2], s.r[i1 - 6]
        A = np.array([[2 * (p2[0] - p1[0]), 2 * (p2[1] - p1[1])], [2 * (p3[0] - p1[0]), 2 * (p3[1] - p1[1])]])
        b = np.array([p2 @ p2 - p1 @ p1, p3 @ p3 - p1 @ p1])
        s.c = np.linalg.solve(A, b)
        d = np.hypot(m.X - s.c[0], m.Z - s.c[1])
        R = np.hypot(*(p2 - s.c))
        s.R = R
        an = np.arctan2(m.X - s.c[0], m.Z - s.c[1])
        fuera = s.ALTO * np.exp(-np.clip(d - R, 0, None) / 560.0)
        costillas = np.abs(m.n(1 / 240, 4, 0.5, 5)) * 46 * S(R + 30, R + 260, d) * S(3000, 900, d)
        dentro = s.ALTO - 62 * S(R - 12, R - 62, d)
        h = np.where(d > R, fuera + costillas, dentro)
        otros = 260 * np.clip(m.n(1 / 1300, 5, 0.5, 8, 1) - 0.3, 0, 1) * S(1500, 2600, d)
        h = lluvia(h + otros, m.g, 160000, 3, 0.35, 0.25, 2, S(R + 40, R + 120, d))
        return h

    def rasante(s, H):
        y = s.M.en(H, s.r[:, 0], s.r[:, 1])
        d = np.hypot(s.r[:, 0] - s.c[0], s.r[:, 1] - s.c[1])
        y = np.where((s.av > s.aro[0] - 60) & (s.av < s.aro[1] + 60), s.ALTO, y)
        y = gaussian_filter1d(y, 18, mode="nearest")
        y -= y[40]
        s.dy = float(y[(s.av > s.aro[0] + 100) & (s.av < s.aro[1] - 100)].mean() - s.ALTO)
        s.H0 += s.dy
        return (y * S(30, 200, s.av) + 1.2 * np.sin(s.av / 39.0) * S(100, 260, s.av)).astype(F)

    def borde(s, m):
        a, b = s.anchos(m)
        f = m.n(1 / 45, 3, 0.5, 91) * 2.6
        d = np.hypot(m.X - s.c[0], m.Z - s.c[1])
        den = S(s.R + 4, s.R - 4, d) * S(s.aro[0] - 20, s.aro[0] + 60, m.A) * S(s.aro[1] + 20, s.aro[1] - 60, m.A)
        return S(a + f, a + f + mez(b - a, 7.0, den), m.D)

    def rios(s, m):          # coladas encendidas ladera abajo
        d = np.hypot(m.X - s.c[0], m.Z - s.c[1]); an = np.arctan2(m.X - s.c[0], m.Z - s.c[1])
        q = np.zeros(m.X.shape, F)
        for k in range(9):
            a = k * 0.698 + 0.3 + 0.35 * np.sin(k * 2.1)
            e = np.angle(np.exp(1j * (an - a))) * d + m.n(1 / 170, 2, 0.5, 60 + k) * 40
            w = 5 + 5 * S(400, 1100, d)
            q = np.maximum(q, S(w, w * 0.45, np.abs(e)) * S(s.R + 45, s.R + 80, d) * S(1700, 1300, d))
        # y charcas de lava a los lados del camino: salirse sale caro
        ch = S(0.20, 0.30, m.n(1 / 95, 3, 0.5, 71)) * S(18, 25, m.D) * S(140, 90, m.D) * S(300, 420, m.A)
        q = np.maximum(q, ch * np.where((d > s.R - 60) & (d < s.R + 60), 0, 1))
        return q * S(17, 24, m.D)

    def fino(s, m):
        s.lav = s.rios(m)
        return (m.n(1 / 60, 5, 0.55, 31, 1) - 0.4) * 11 * S(14, 40, m.D) - 2.2 * s.lav

    def cama(s, m):
        return m.n(1 / 15, 3, 0.55, 3) * 0.36

    def colores(s):
        for m, h, g, n in ((s.N, s.h, G4, 1), (s.M, s.H, G16, 0)):
            nx, ny, nz = normales(h, g)
            v = m.n(1 / 200, 3, 0.55, 21); w = m.n(1 / 30, 3, 0.55, 22)
            roca = S(0.95, 0.80, ny)
            az = S(0.18, 0.42, m.n(1 / 150, 3, 0.5, 25)) * S(0.9, 0.97, ny)          # azufre y óxido
            c = pinta((lin(0.33, 0.29, 0.28), np.ones_like(h)), (lin(0.24, 0.21, 0.22), S(-0.2, 0.5, v)), (lin(0.44, 0.38, 0.35), S(0.0, 0.6, w) * 0.6), (lin(0.46, 0.23, 0.15), az * 0.8), (lin(0.62, 0.52, 0.20), az * S(0.05, 0.4, w) * 0.7),
                      (lin(0.17, 0.14, 0.15), roca), (lin(0.30, 0.17, 0.14), roca * S(0.3, 0.9, np.sin(h * 0.3 + v * 5)) * 0.6))
            if n:
                s.rgb, s.roca = pinta((c, None), (lin(0.10, 0.07, 0.07), s.lav)), roca * (1 - s.lav)
                s.bla = np.where(m.A < 90, 0.05, 0.14 + 0.2 * S(14, 30, m.D)) * (1 - s.lav) + s.lav
            else:
                s.RGB = c


TODAS = [Erg, Laberinto, Salar, Nubes, Camello, Bajada, Rayos, Sierra, Leones, Noche, Blanco, Muralla, Volcan]

if __name__ == "__main__":
    import sys
    for q in sys.argv[1:]:
        e = [E for E in TODAS if E.clave == q][0]().monta()
        n = e.meta
        ex = [(sum(e.aro) / 2, 0), (sum(e.aro) / 2 + 300, 0, dict(alto=9, yaw=-0.7 * np.sign(e.k[60:].sum()) * 0 + 0.6)), (e.aro[0] - 200, 0), (sum(e.aro) / 2, 0, dict(alto=9, yaw=-0.6))] if q == "volcan" else []
        hoja(e, ex + [(-30, 0), (260, 3), (700, 0), (1500, 0), (n * 0.4, 2), (n * 0.6, 0), (n * 0.75, 0, dict(alto=16, pit=-0.2, yaw=0.3)), (n * 0.5, 0, dict(alto=130, pit=-0.45))], "/tmp/dk/v_%s.jpg" % q)
