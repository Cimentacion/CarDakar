"""Las cosas que hay por el desierto. Cada vértice: posición, normal, color (rgb claro, a = hueco) y uv = (de qué es, cuánto se menea)
   0 liso · 1 piedra (con la textura de roca encima) · 2 alumbra solo · 3 tela al viento"""
import numpy as np
F = np.float64
rng = np.random.default_rng


def v3(*a):
    return np.array(a, F)


class Cosa:
    def __init__(s):
        s.p, s.n, s.c, s.u, s.t = [], [], [], [], []
        s.k = 0

    def pon(s, p, n, c, t, mat=0.0, men=0.0):
        p = np.asarray(p, F); m = len(p)
        c = np.asarray(c, F)
        if c.ndim == 1:
            c = np.tile(c, (m, 1))
        if c.shape[1] == 3:
            c = np.hstack([c, np.ones((m, 1))])
        s.p.append(p); s.n.append(np.asarray(n, F)); s.c.append(c)
        s.u.append(np.stack([np.full(m, mat), np.broadcast_to(np.asarray(men, F), (m,))], 1))
        s.t.append(np.asarray(t, int).reshape(-1, 3) + s.k); s.k += m

    def malla(s):
        return tuple(np.concatenate(a) for a in (s.p, s.n, s.c, s.u, s.t))


def ico(n):
    t = (1 + 5 ** 0.5) / 2
    v = [(-1, t, 0), (1, t, 0), (-1, -t, 0), (1, -t, 0), (0, -1, t), (0, 1, t), (0, -1, -t), (0, 1, -t), (t, 0, -1), (t, 0, 1), (-t, 0, -1), (-t, 0, 1)]
    f = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
    v = [np.array(a, F) / np.hypot(1, t) for a in v]
    for _ in range(n):
        m, g = {}, []
        def med(a, b):
            k = (min(a, b), max(a, b))
            if k not in m:
                q = v[a] + v[b]; v.append(q / np.linalg.norm(q)); m[k] = len(v) - 1
            return m[k]
        for a, b, c in f:
            d, e, h = med(a, b), med(b, c), med(c, a)
            g += [(a, d, h), (b, e, d), (c, h, e), (d, e, h)]
        f = g
    return np.array(v), np.array(f)[:, ::-1]          # (Godot: caras a derechas)


def normales(p, t):
    n = np.zeros_like(p)
    a = np.cross(p[t[:, 2]] - p[t[:, 0]], p[t[:, 1]] - p[t[:, 0]])
    for k in range(3):
        np.add.at(n, t[:, k], a)
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)


def onda(p, r, f):          # ruido barato en 3D: suma de senos con direcciones al azar
    o = 0
    for k in range(5):
        d = r.standard_normal(3); d /= np.linalg.norm(d)
        o = o + np.sin((p @ d) * f * (1 + 0.5 * k) + r.uniform(0, 6)) / (1 + 0.7 * k)
    return o / 2.2


def pedrusco(sem, n=2, plano=5, chato=0.75):
    r = rng(sem); v, t = ico(n)
    p = v.copy()
    for _ in range(plano + 4):          # se le rebanan caras: queda anguloso
        d = r.standard_normal(3); d /= np.linalg.norm(d); h = r.uniform(0.55, 0.85)
        e = p @ d - h
        p -= np.outer(np.maximum(e, 0) * 0.92, d)
    p *= 1 + 0.07 * onda(v, r, 5)[:, None]
    p *= np.array([1.0, chato, r.uniform(0.7, 1)])
    p[:, 1] += 0.35 * chato
    c = Cosa(); nn = normales(p, t)
    ao = np.clip(0.45 + p[:, 1] * 0.7, 0.35, 1)
    c.pon(p, nn, np.hstack([np.full((len(p), 3), 1.0) * (0.92 + 0.12 * onda(v, r, 3))[:, None], ao[:, None]]), t, 1)
    return c


def torno(c, perf, seg, col, mat=1, sem=1, bulto=0.0, frec=1.0, tapa=True):
    """perf = [(radio, y)] de abajo arriba"""
    r = rng(sem); m = len(perf)
    a = np.linspace(0, 2 * np.pi, seg + 1)[:-1]
    P = np.array([[q[0] * np.cos(x), q[1], q[0] * np.sin(x)] for q in perf for x in a])
    d = np.column_stack([np.cos(np.tile(a, m)), np.zeros(m * seg), np.sin(np.tile(a, m))])
    P += d * (onda(P * frec, r, 1.0) * bulto)[:, None]
    t = []
    for i in range(m - 1):
        for j in range(seg):
            k = (j + 1) % seg
            A, B, C, D = i * seg + j, i * seg + k, (i + 1) * seg + k, (i + 1) * seg + j
            t += [(A, C, B), (A, D, C)] if False else [(A, B, C), (A, C, D)]
    if tapa:
        P = np.vstack([P, [[0, perf[-1][1] + 0.02, 0]]]); z = len(P) - 1; b = (m - 1) * seg
        t += [(b + j, b + (j + 1) % seg, z) for j in range(seg)]
    t = np.array(t); n = normales(P, t)
    if np.mean(np.sum(n[:m * seg] * d, 1)) < 0:
        t = t[:, ::-1]; n = normales(P, t)
    cc = np.asarray(col(P) if callable(col) else np.tile(col, (len(P), 1)), F)
    c.pon(P, n, cc, t, mat)
    return P


def seta(sem, al=5.0):
    r = rng(sem); c = Cosa()
    cu, so = r.uniform(0.9, 1.4), r.uniform(2.3, 3.4)
    h = al
    pf = [(cu * 2.3, -0.6), (cu * 1.7, h * 0.06), (cu * 1.05, h * 0.2), (cu * 0.82, h * 0.36), (cu * 0.95, h * 0.48), (so * 0.78, h * 0.58), (so * 1.0, h * 0.66), (so * 1.02, h * 0.76), (so * 0.84, h * 0.89), (so * 0.45, h * 0.98)]
    col = lambda P: np.column_stack([np.ones((len(P), 3)), np.clip(0.5 + 0.6 * np.abs(P[:, 1] / h - 0.5), 0.4, 1)])
    torno(c, pf, 14, col, 1, sem, 0.34, 0.9)
    return c


def chimenea(sem, al=14.0):          # columna de roca con sombrero
    r = rng(sem); c = Cosa(); pf = []; y = -1.0; k = 0
    ra = r.uniform(1.6, 2.2)
    while y < al:
        q = ra * (1.35 - 0.5 * y / al) * (1.18 if k % 2 else 0.86) * r.uniform(0.92, 1.1)
        pf += [(q, y), (q * 1.02, y + al * 0.055)]
        y += al * r.uniform(0.07, 0.11); k += 1
    pf += [(ra * 1.45, al), (ra * 1.55, al * 1.07), (ra * 0.9, al * 1.13)]
    torno(c, pf, 12, lambda P: np.column_stack([np.ones((len(P), 3)) * (0.9 + 0.12 * np.sin(P[:, 1:2] * 2.1)), np.full(len(P), 0.9)]), 1, sem, 0.30, 0.8)
    return c


def arco_roca(sem=5, luz=23.0, alto=15.0):
    c = Cosa(); r = rng(sem); m, sg = 22, 10
    P = []
    for i in range(m):
        u = i / (m - 1); a = np.pi * u
        q = v3(-np.cos(a) * luz * 0.5, np.sin(a) ** 0.62 * alto - 2.0 * (1 - np.sin(a)), 0)
        t = v3(np.sin(a), np.cos(a) * alto / luz * 1.6, 0); t /= np.linalg.norm(t)
        b = v3(0, 0, 1); n = np.cross(b, t)
        g = 2.3 + 2.6 * abs(u - 0.5) ** 1.3 * 2 + 0.5 * np.sin(u * 17)
        for j in range(sg):
            w = 2 * np.pi * j / sg
            P.append(q + n * np.cos(w) * g * 0.95 + b * np.sin(w) * g * 1.25)
    P = np.array(P); P += onda(P * 0.55, r, 1.0)[:, None] * 0.55 * normal_tubo(P, m, sg)
    t = []
    for i in range(m - 1):
        for j in range(sg):
            k = (j + 1) % sg
            t += [(i * sg + j, i * sg + k, (i + 1) * sg + k), (i * sg + j, (i + 1) * sg + k, (i + 1) * sg + j)]
    t = np.array(t); n = normales(P, t)
    if np.mean(np.sum(n * normal_tubo(P, m, sg), 1)) < 0:
        t = t[:, ::-1]; n = normales(P, t)
    c.pon(P, n, np.column_stack([np.ones((len(P), 3)) * (0.88 + 0.16 * np.sin(P[:, 1:2] * 1.3)), np.clip(0.75 + 0.3 * n[:, 1], 0.4, 1)]), t, 1)
    return c


def normal_tubo(P, m, sg):
    q = P.reshape(m, sg, 3); d = q - q.mean(1, keepdims=True)
    return (d / np.linalg.norm(d, axis=2, keepdims=True)).reshape(-1, 3)


def caja(c, o, d, col, mat=0, giro=0.0, inc=0.0, men=0.0):
    x, y, z = np.asarray(d, F) / 2
    q = [((0, 0, 1), [(-x, -y, z), (x, -y, z), (x, y, z), (-x, y, z)]), ((0, 0, -1), [(x, -y, -z), (-x, -y, -z), (-x, y, -z), (x, y, -z)]), ((1, 0, 0), [(x, -y, z), (x, -y, -z), (x, y, -z), (x, y, z)]),
         ((-1, 0, 0), [(-x, -y, -z), (-x, -y, z), (-x, y, z), (-x, y, -z)]), ((0, 1, 0), [(-x, y, z), (x, y, z), (x, y, -z), (-x, y, -z)]), ((0, -1, 0), [(-x, -y, -z), (x, -y, -z), (x, -y, z), (-x, -y, z)])]
    a, b = np.cos(giro), np.sin(giro); e, f = np.cos(inc), np.sin(inc)
    R = np.array([[a, 0, b], [0, 1, 0], [-b, 0, a]]) @ np.array([[1, 0, 0], [0, e, -f], [0, f, e]])
    for n, p in q:
        p = np.array(p) @ R.T + np.asarray(o, F)
        c.pon(p, np.tile(R @ np.array(n, F), (4, 1)), col, [(0, 2, 1), (0, 3, 2)], mat, men)


def palo(c, a, b, r0, r1, col, seg=6, mat=0, men0=0.0, men1=0.0, tapas=True):
    a, b = np.asarray(a, F), np.asarray(b, F); d = b - a; d /= np.linalg.norm(d)
    u = np.cross(d, v3(0, 1, 0) if abs(d[1]) < 0.9 else v3(1, 0, 0)); u /= np.linalg.norm(u); w = np.cross(d, u)
    an = np.arange(seg) * 2 * np.pi / seg
    N = np.outer(np.cos(an), u) + np.outer(np.sin(an), w)
    P = np.vstack([a + N * r0, b + N * r1]); t = []
    for j in range(seg):
        k = (j + 1) % seg
        t += [(j, k, seg + k), (j, seg + k, seg + j)]
    t = np.array(t); n = np.vstack([N, N]); m = np.r_[np.full(seg, men0), np.full(seg, men1)]
    g = np.cross(P[t[0, 2]] - P[t[0, 0]], P[t[0, 1]] - P[t[0, 0]])
    if g @ n[0] < 0:
        t = t[:, ::-1]
    c.pon(P, n, col, t, mat, m)
    if tapas:
        for q, dd, base in ((a, -d, 0), (b, d, seg)):
            if (r0 if base == 0 else r1) < 0.012:
                continue
            T = np.array([(0, 1 + j, 1 + (j + 1) % seg) for j in range(seg)]); PP = np.vstack([q, P[base:base + seg]])
            g = np.cross(PP[T[0, 2]] - PP[0], PP[T[0, 1]] - PP[0])
            c.pon(PP, np.tile(dd, (seg + 1, 1)), col, T if g @ dd > 0 else T[:, ::-1], mat, men0 if base == 0 else men1)


def lamina(c, p, col, mat=0, men=None):
    """Tira de cuadros con dos caras: p = (n, 2, 3)"""
    p = np.asarray(p, F); n = len(p); P = p.reshape(-1, 3); t = []
    for i in range(n - 1):
        a = i * 2; t += [(a, a + 1, a + 3), (a, a + 3, a + 2)]
    t = np.array(t); N = normales(P, t); m = 0.0 if men is None else np.asarray(men, F)
    c.pon(P, N, col, t, mat, m); c.pon(P, -N, col, t[:, ::-1], mat, m)


def tufo(sem=1, n=30, al=0.95):
    r = rng(sem); c = Cosa()
    for i in range(n):
        a = r.uniform(0, 6.283); ra = 0.55 * r.random() ** 0.7; h = al * r.uniform(0.55, 1.1); ab = r.uniform(0.25, 0.8) * (0.4 + ra)
        o = v3(np.cos(a) * ra, -0.08, np.sin(a) * ra); d = v3(np.cos(a), 0, np.sin(a)); w = v3(-np.sin(a), 0, np.cos(a)) * 0.035
        q = [o, o + d * ab * 0.25 + v3(0, h * 0.62, 0), o + d * ab * 0.8 + v3(0, h, 0)]
        g = [1.0, 0.8, 0.12]
        k = r.uniform(0.8, 1.15); co = [np.r_[v3(0.50, 0.42, 0.22) * k, 0.45], np.r_[v3(0.66, 0.57, 0.31) * k, 0.8], np.r_[v3(0.86, 0.76, 0.48) * k, 1.0]]
        lamina(c, [[x - w * gg, x + w * gg] for x, gg in zip(q, g)], np.repeat(co, 2, 0), 0, np.repeat([0, 0.4, 1.0], 2) * 0.6)
    return c


def mata(sem=1):
    r = rng(sem); c = Cosa()
    def rama(o, d, l, g, k):
        e = o + d * l
        palo(c, o, e, g, g * 0.55, v3(0.42, 0.34, 0.25) * r.uniform(0.8, 1.2), 3, 0, 0, 0.2, False)
        if k:
            for _ in range(3):
                q = d + r.standard_normal(3) * 0.55; q[1] = abs(q[1]) * 0.8 + 0.12; rama(e - d * l * r.uniform(0, 0.4), q / np.linalg.norm(q), l * r.uniform(0.5, 0.8), g * 0.55, k - 1)
    for i in range(6):
        a = i * 1.05 + r.uniform(0, 0.6); d = v3(np.cos(a) * 0.8, r.uniform(0.5, 1.0), np.sin(a) * 0.8)
        rama(v3(0, -0.05, 0), d / np.linalg.norm(d), r.uniform(0.35, 0.55), 0.024, 2)
    return c


def acacia(sem=1):
    r = rng(sem); c = Cosa(); m = v3(0.36, 0.28, 0.21)
    palo(c, (0, -0.4, 0), (0.25, 1.7, 0.1), 0.24, 0.17, m, 7)
    for i in range(6):
        a = i * 1.047 + 0.3; ra = r.uniform(1.3, 2.4); y = r.uniform(3.6, 4.5)
        e = v3(np.cos(a) * ra + 0.25, y, np.sin(a) * ra + 0.1); md = v3(0.25, 1.7, 0.1) * 0.45 + e * 0.55 + v3(0, -0.35, 0)
        palo(c, (0.25, 1.65, 0.1), md, 0.12, 0.08, m, 5, tapas=False); palo(c, md, e, 0.08, 0.04, m, 4, tapas=False)
        v, t = ico(1); p = v * v3(r.uniform(1.3, 1.9), r.uniform(0.32, 0.5), r.uniform(1.2, 1.8)); p *= (1 + 0.16 * onda(v, r, 6))[:, None]; p += e + v3(0, 0.2, 0)
        c.pon(p, normales(p, t), np.column_stack([np.tile(v3(0.40, 0.42, 0.20) * r.uniform(0.85, 1.15), (len(p), 1)) * (0.8 + 0.3 * v[:, 1:2]), np.clip(0.7 + 0.4 * v[:, 1], 0.35, 1)]), t, 0, 0.12)
    return c


def baliza():          # mástil de control: 7 m, banda naranja al viento y base con lastre
    c = Cosa()
    palo(c, (0, -0.6, 0), (0, 7.2, 0), 0.075, 0.045, v3(0.92, 0.92, 0.90), 7)
    n = 9; p = []
    for i in range(n):
        u = i / (n - 1); p.append([(0.06 + u * 1.35, 3.0 + u * 0.35, 0), (0.06 + u * 1.35, 7.0 - u * 0.25, 0)])
    col = np.array([[v3(0.98, 0.36, 0.05), v3(0.98, 0.36, 0.05)] if i % 9 < 7 else [v3(0.10, 0.10, 0.11)] * 2 for i in range(n)]).reshape(-1, 3)
    lamina(c, p, col, 3, np.repeat(np.linspace(0, 1, n), 2))
    for a in range(4):
        w = a * 1.571; caja(c, (np.cos(w) * 0.42, 0.10, np.sin(w) * 0.42), (0.55, 0.3, 0.34), v3(0.12, 0.12, 0.13), giro=-w)
    return c


def estaca():
    c = Cosa(); palo(c, (0, -0.4, 0), (0, 1.35, 0), 0.032, 0.028, v3(0.80, 0.74, 0.62), 5)
    palo(c, (0, 1.0, 0), (0, 1.36, 0), 0.040, 0.040, v3(0.90, 0.13, 0.06), 5); palo(c, (0, 0.84, 0), (0, 0.96, 0), 0.040, 0.040, v3(1.0, 0.95, 0.80), 5, 2)
    return c


def portico(col, col2):          # arco hinchable de salida o meta: 26 m de luz
    c = Cosa(); L, H, g = 13.0, 7.4, 1.05
    ej = [(-L, -0.4), (-L, H - 2.2), (-L + 1.9, H), (L - 1.9, H), (L, H - 2.2), (L, -0.4)]
    pts = []
    for i in range(len(ej) - 1):
        a, b = np.array(ej[i], F), np.array(ej[i + 1], F); k = max(1, int(np.hypot(*(b - a)) / 1.9))
        pts += [a + (b - a) * j / k for j in range(k)]
    pts.append(np.array(ej[-1], F)); pts = np.array(pts); m, sg = len(pts), 10; P, C = [], []
    for i in range(m):
        t = pts[min(i + 1, m - 1)] - pts[max(i - 1, 0)]; t /= np.hypot(*t); n = v3(-t[1], t[0], 0)
        for j in range(sg):
            w = 2 * np.pi * j / sg; P.append(v3(pts[i][0], pts[i][1], 0) + n * np.cos(w) * g + v3(0, 0, np.sin(w) * g)); C.append(np.r_[col if (i // 2) % 2 else col2, 1.0])
    P = np.array(P); t = []
    for i in range(m - 1):
        for j in range(sg):
            k = (j + 1) % sg; t += [(i * sg + j, i * sg + k, (i + 1) * sg + k), (i * sg + j, (i + 1) * sg + k, (i + 1) * sg + j)]
    t = np.array(t); q = normal_tubo(P, m, sg); n = normales(P, t)
    if np.mean(np.sum(n * q, 1)) < 0:
        t = t[:, ::-1]
    c.pon(P, q, C, t)
    caja(c, (0, H - 0.05, 0), (15.0, 1.75, 2.24), v3(0.06, 0.06, 0.07))
    return c


def huesos():
    c = Cosa(); b = v3(0.93, 0.88, 0.76)
    palo(c, (0, 0.35, -1.3), (0, 0.62, 0.9), 0.07, 0.06, b, 5)
    for i in range(8):
        z = -1.1 + i * 0.26; g = 0.55 + 0.18 * np.sin(i / 7 * 3.14)
        for s in (-1, 1):
            q = [v3(0, 0.45 + i * 0.03, z), v3(s * g * 0.75, 0.50 + i * 0.02, z + 0.05), v3(s * g, 0.18, z + 0.08), v3(s * g * 0.85, -0.15, z + 0.1)]
            for a, d in zip(q, q[1:]):
                palo(c, a, d, 0.035, 0.03, b, 4, tapas=False)
    v, t = ico(1); p = v * v3(0.19, 0.17, 0.42) + v3(0.15, 0.2, 1.55); c.pon(p, normales(p, t), b, t)
    palo(c, (0, 0.6, 0.9), (0.12, 0.3, 1.25), 0.06, 0.05, b, 5)
    return c


def bidon(col=v3(0.62, 0.20, 0.10)):
    c = Cosa(); torno(c, [(0.29, -0.1), (0.29, 0.28), (0.31, 0.30), (0.31, 0.33), (0.29, 0.35), (0.29, 0.58), (0.31, 0.60), (0.31, 0.63), (0.29, 0.65), (0.29, 0.92), (0.26, 0.92)], 10, np.r_[col, 1.0], 0, 1, 0)
    return c


def camion_roto():          # un camión de carreras que se quedó aquí hace años, medio enterrado
    c = Cosa(); o = v3(0.50, 0.24, 0.13); q = v3(0.38, 0.19, 0.12); n = v3(0.10, 0.09, 0.09); inc = 0.13
    caja(c, (0, 0.95, -0.4), (2.0, 0.35, 5.6), q, inc=inc)
    caja(c, (0, 2.0, 1.75), (2.25, 1.75, 1.6), o, inc=inc); caja(c, (0, 2.42, 2.52), (1.9, 0.75, 0.12), n, inc=inc)
    caja(c, (1.13, 2.4, 1.85), (0.05, 0.7, 0.9), n, inc=inc); caja(c, (-1.13, 2.4, 1.85), (0.05, 0.7, 0.9), n, inc=inc)
    for z in (-2.6, -1.6, -0.6, 0.4):          # costillas de la caja, sin lona
        y = 1.3 + z * -0.13
        for s in (-1, 1):
            palo(c, (s * 1.1, y, z), (s * 1.05, y + 1.7, z), 0.05, 0.05, q, 4)
        palo(c, (-1.05, y + 1.7, z), (1.05, y + 1.7, z), 0.05, 0.05, q, 4)
    caja(c, (0, 1.42, -1.1), (2.2, 0.12, 4.0), o, inc=inc); caja(c, (1.12, 1.75, -1.1), (0.06, 0.6, 4.0), o, inc=inc)
    for x, y, z in ((1.05, 0.45, 1.8), (-1.05, 0.45, 1.8), (1.05, 0.95, -2.2), (-1.05, 0.95, -2.2)):
        palo(c, (x - 0.2, y, z), (x + 0.2, y, z), 0.58, 0.58, n, 12); palo(c, (x - 0.22, y, z), (x + 0.22, y, z), 0.28, 0.28, q, 8)
    return c


def pecio():          # carguero varado: medio casco comido por el óxido
    c = Cosa(); r = rng(4); L, m, h = 64.0, 17, 7
    def sec(u):
        ma = 6.2 * np.clip(1.15 - abs(u - 0.42) * 1.5, 0.0, 1) ** 0.6 * (1 - S1(0.80, 1.0, u)); return ma, 10.5 + 3.4 * S1(0.72, 1.0, u) + 1.5 * S1(0.2, 0.0, u)
    P = np.zeros((m, h, 2, 3)); C = np.zeros((m, h, 2, 4))
    for i in range(m):
        u = i / (m - 1); ma, al = sec(u)
        for j in range(h):
            v = j / (h - 1); x = ma * (0.35 + 0.65 * v ** 0.45) + 0.1; z = (u - 0.5) * L + 3.5 * v * S1(0.75, 1, u)
            for s in range(2):
                P[i, j, s] = ((1 if s else -1) * x, v * al - 2.0, z)
                k = 0.75 + 0.35 * r.random(); C[i, j, s] = np.r_[(v3(0.46, 0.20, 0.10) if v < 0.72 + 0.1 * np.sin(u * 40) else v3(0.36, 0.30, 0.27)) * k, 0.85]
    ro = {(i, j, s) for s in range(2) for i in range(m - 1) for j in range(h - 1) if r.random() < 0.11 and 0 < j < h - 1}
    for s in range(2):
        for i in range(m - 1):
            for j in range(h - 1):
                if (i, j, s) in ro:
                    continue
                q = np.array([P[i, j, s], P[i + 1, j, s], P[i + 1, j + 1, s], P[i, j + 1, s]]); cc = np.array([C[i, j, s], C[i + 1, j, s], C[i + 1, j + 1, s], C[i, j + 1, s]])
                t = np.array([(0, 1, 2), (0, 2, 3)]); n = normales(q, t)
                if n[0][0] * (1 if s else -1) < 0:
                    t = t[:, ::-1]; n = -n
                c.pon(q, n, cc, t, 1); cc = cc * [0.45, 0.42, 0.42, 1]; c.pon(q, -n, cc, t[:, ::-1], 1)
    for i in range(1, m - 1, 2):          # cuadernas
        for s in range(2):
            for j in range(h - 1):
                palo(c, P[i, j, s] * [0.96, 1, 1], P[i, j + 1, s] * [0.96, 1, 1], 0.14, 0.14, v3(0.30, 0.15, 0.09), 4, tapas=False)
    for i in range(1, m - 3):          # cubierta con agujeros
        if r.random() < 0.72:
            a, b, d, e = P[i, h - 1, 0], P[i, h - 1, 1], P[i + 1, h - 1, 1], P[i + 1, h - 1, 0]; q = np.array([a, b, d, e]) - [0, 0.5, 0]
            t = np.array([(0, 1, 2), (0, 2, 3)]); n = normales(q, t)
            if n[0][1] < 0:
                t = t[:, ::-1]; n = -n
            c.pon(q, n, v3(0.40, 0.21, 0.13), t, 1); c.pon(q, -n, v3(0.2, 0.11, 0.08), t[:, ::-1], 1)
    caja(c, (0, 11.2, -17), (8.4, 5.6, 8.0), v3(0.52, 0.40, 0.33), 1); caja(c, (0, 15.2, -16.4), (6.8, 2.6, 5.4), v3(0.47, 0.33, 0.26), 1)
    for x in (-2.4, -0.8, 0.8, 2.4):
        caja(c, (x, 15.4, -13.68), (1.1, 1.0, 0.1), v3(0.07, 0.07, 0.08))
    palo(c, (0, 14.0, -20), (0.3, 20.0, -20.6), 1.35, 1.25, v3(0.42, 0.20, 0.13), 10, 1); palo(c, (0, 8, 12), (1.2, 22.0, 11.0), 0.30, 0.18, v3(0.38, 0.19, 0.12), 6, 1); palo(c, (0.7, 15.0, 11.5), (6.0, 11.5, 17.0), 0.16, 0.12, v3(0.38, 0.19, 0.12), 5, 1)
    return c


def S1(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


def hoguera():
    c = Cosa(); r = rng(3)
    for i in range(7):
        a = i * 0.898; palo(c, (np.cos(a) * 0.6, 0.0, np.sin(a) * 0.6), (-np.cos(a) * 0.08, 0.75, -np.sin(a) * 0.08), 0.07, 0.05, v3(0.13, 0.09, 0.07), 5)
    for i in range(5):
        a = i * 0.628; d = v3(np.cos(a), 0, np.sin(a)); w = 0.42; h = 1.7 - 0.12 * i
        lamina(c, [[-d * w + v3(0, 0.1, 0), d * w + v3(0, 0.1, 0)], [-d * w * 0.75 + v3(0, h * 0.45, 0), d * w * 0.75 + v3(0, h * 0.45, 0)], [v3(0, h, 0) - d * 0.03, v3(0, h, 0) + d * 0.03]],
               np.repeat([v3(1.0, 0.80, 0.30), v3(1.0, 0.46, 0.08), v3(0.85, 0.16, 0.02)], 2, 0), 2, np.repeat([0, 0.5, 1.6], 2))
    for i in range(10):
        a = i * 0.628; v, t = ico(0); p = v * 0.17 + v3(np.cos(a) * 0.85, 0.05, np.sin(a) * 0.85); c.pon(p, normales(p, t), v3(0.35, 0.31, 0.28), t, 1)
    return c


def bengala():
    c = Cosa(); palo(c, (0, -0.2, 0), (0, 1.1, 0), 0.05, 0.05, v3(0.7, 0.10, 0.06), 6); v, t = ico(1); p = v * 0.17 + v3(0, 1.2, 0); c.pon(p, v, v3(1.0, 0.42, 0.30), t, 2)
    return c


def jaima():
    c = Cosa(); te = v3(0.17, 0.12, 0.10); n = 7
    al = lambda u, v: 0.9 + 1.9 * (1 - (2 * v - 1) ** 2) ** 0.7 * (0.75 + 0.25 * np.cos((u * 3 % 1 - 0.5) * 6.283))
    g = [[v3((u / (n - 1) - 0.5) * 8.5, al(u / (n - 1), v / 4) if 0 < v < 4 else 0.15 if v == 0 else 0.7, (v / 4 - 0.5) * 5.2) for v in range(5)] for u in range(n)]
    for v in range(4):
        lamina(c, [[g[u][v], g[u][v + 1]] for u in range(n)], np.array([[te * (1.0 if u % 2 else 1.5)] * 2 for u in range(n)]).reshape(-1, 3), 0, 0.04)
    for u in (0, 3, 6):
        palo(c, (g[u][2][0], -0.2, 0), (g[u][2][0], g[u][2][1] + 0.35, 0), 0.05, 0.04, v3(0.5, 0.38, 0.25), 5)
    caja(c, (-1.6, 0.1, 0.4), (2.4, 0.1, 1.6), v3(0.62, 0.16, 0.12)); caja(c, (1.5, 0.12, 0.2), (1.9, 0.14, 1.5), v3(0.75, 0.55, 0.20)); caja(c, (3.0, 0.3, 1.0), (0.7, 0.6, 0.5), v3(0.35, 0.22, 0.12))
    return c


def camello(sem=1, sentado=False):
    c = Cosa(); p0 = v3(0.70, 0.52, 0.34); p1 = p0 * 0.72
    def bola(o, d, col=p0, n=1):
        v, t = ico(n); p = v * np.asarray(d) + np.asarray(o); nn = v / np.asarray(d); nn /= np.linalg.norm(nn, axis=1, keepdims=True)
        c.pon(p, nn, np.column_stack([np.tile(col, (len(p), 1)), np.clip(0.75 + 0.3 * v[:, 1], 0.45, 1)]), t)
    b = -1.05 if sentado else 0.0
    bola((0, 1.55 + b, 0), (0.42, 0.46, 0.95)); bola((0, 2.0 + b, -0.12), (0.26, 0.40, 0.36), p1); bola((0, 1.5 + b, 0.75), (0.30, 0.36, 0.36)); bola((0, 1.55 + b, -0.72), (0.36, 0.40, 0.36))
    q = [v3(0, 1.45 + b, 0.95), v3(0, 1.35 + b, 1.35), v3(0, 1.75 + b, 1.72), v3(0, 2.25 + b, 1.85)]
    for a, d, g in zip(q, q[1:], (0.22, 0.17, 0.13)):
        palo(c, a, d, g, g * 0.85, p0, 7)
    bola((0, 2.33 + b, 2.05), (0.13, 0.14, 0.30)); palo(c, (0.07, 2.42 + b, 1.9), (0.10, 2.54 + b, 1.86), 0.03, 0.01, p1, 4); palo(c, (-0.07, 2.42 + b, 1.9), (-0.10, 2.54 + b, 1.86), 0.03, 0.01, p1, 4)
    if not sentado:
        for x, z, k in ((0.2, 0.72, 0.1), (-0.2, 0.66, -0.12), (0.22, -0.72, -0.08), (-0.22, -0.68, 0.14)):
            palo(c, (x, 1.35, z), (x, 0.72, z + k), 0.14, 0.075, p0, 6, tapas=False); palo(c, (x, 0.72, z + k), (x, 0.05, z + k * 0.4), 0.07, 0.05, p1, 5); bola((x, 0.05, z + k * 0.4 + 0.03), (0.10, 0.06, 0.13), p1, 0)
    else:
        bola((0.35, 0.2, 0.55), (0.16, 0.16, 0.42), p1); bola((-0.35, 0.2, 0.55), (0.16, 0.16, 0.42), p1); bola((0.36, 0.2, -0.55), (0.16, 0.18, 0.45), p1); bola((-0.36, 0.2, -0.55), (0.16, 0.18, 0.45), p1)
    palo(c, (0, 1.6 + b, -1.05), (0.05, 0.95 + b * 0.5, -1.15), 0.04, 0.03, p1, 4)
    bola((0, 1.95 + b, 0.22), (0.40, 0.14, 0.30), v3(0.62, 0.12, 0.10), 1)
    return c


def boca_humo():          # chimenea de azufre
    c = Cosa(); az, ne = v3(0.80, 0.68, 0.18), v3(0.26, 0.20, 0.17)
    torno(c, [(1.9, -0.5), (1.5, 0.2), (1.05, 0.75), (0.75, 1.3), (0.55, 1.7), (0.38, 1.75), (0.30, 1.2)], 11, lambda P: np.column_stack([np.where(P[:, 1:2] > 0.9 + 0.3 * np.sin(P[:, :1] * 4), az, ne), np.full(len(P), 0.9)]), 1, 7, 0.16, 1.6, False)
    return c


def helicoptero():          # el de la organización: sigue al que va primero
    c = Cosa(); a, b, n, o = v3(0.93, 0.93, 0.92), v3(0.05, 0.10, 0.22), v3(0.07, 0.08, 0.10), v3(0.96, 0.40, 0.06)
    def ovo(ob, d, col, k=2):
        v, t = ico(k); p = v * np.asarray(d) + np.asarray(ob); q = v / np.asarray(d); q /= np.linalg.norm(q, axis=1, keepdims=True); cc = np.tile(col, (len(p), 1)); c.pon(p, q, cc, t); return p
    v, t = ico(2); p = v * [1.05, 1.1, 2.3]; q = v / [1.05, 1.1, 2.3]; q /= np.linalg.norm(q, axis=1, keepdims=True)
    cc = np.where((v[:, 2:] > 0.42) & (v[:, 1:2] > -0.22), n, np.where(v[:, 1:2] < -0.45, b, np.where(np.abs(v[:, 1:2] + 0.33) < 0.12, o, a))); c.pon(p, q, cc, t)
    palo(c, (0, 0.45, -1.4), (0, 0.75, -6.2), 0.42, 0.16, a, 9); palo(c, (0, 0.62, -3.6), (0, 0.68, -4.3), 0.31, 0.27, o, 9)
    caja(c, (0, 1.45, -6.2), (0.12, 1.6, 0.8), b, inc=-0.35); caja(c, (0, 0.75, -5.6), (2.0, 0.08, 0.5), a)
    caja(c, (0, 1.2, -0.5), (0.8, 0.5, 1.7), a); palo(c, (0, 1.4, -0.4), (0, 1.95, -0.4), 0.10, 0.08, n, 6)
    for s in (-1, 1):
        palo(c, (s * 0.95, -1.55, -1.7), (s * 0.95, -1.55, 1.7), 0.06, 0.06, n, 5); palo(c, (s * 0.95, -1.55, 1.7), (s * 0.95, -1.3, 2.05), 0.06, 0.05, n, 5)
        for z in (-0.8, 0.8):
            palo(c, (s * 0.5, -0.8, z), (s * 0.95, -1.55, z), 0.05, 0.05, n, 5)
    ovo((0, -1.15, 1.6), (0.24, 0.24, 0.24), n, 1)
    return c


def rotor():
    c = Cosa(); n = v3(0.10, 0.10, 0.11)
    for i in range(4):
        a = i * 1.571; d = v3(np.cos(a), 0, np.sin(a)); w = v3(-np.sin(a), 0, np.cos(a)) * 0.16
        lamina(c, [[d * 0.2 - w, d * 0.2 + w], [d * 4.9 - w, d * 4.9 + w]], n)
    return c


TODO = {"roca1": lambda: pedrusco(1), "roca2": lambda: pedrusco(7, 2, 4, 0.95), "roca3": lambda: pedrusco(13, 1, 6, 0.6), "canto1": lambda: pedrusco(21, 1, 4, 0.7), "canto2": lambda: pedrusco(27, 1, 5, 0.85), "canto3": lambda: pedrusco(33, 1, 6, 0.55), "seta1": lambda: seta(1, 5.2), "seta2": lambda: seta(5, 4.0), "seta3": lambda: seta(9, 6.8),
        "aguja1": lambda: chimenea(3, 13), "aguja2": lambda: chimenea(8, 19), "arco": arco_roca, "tufo": tufo, "mata": mata, "acacia": acacia, "baliza": baliza, "estaca": estaca,
        "salida": lambda: portico(v3(0.96, 0.40, 0.06), v3(0.97, 0.96, 0.94)), "meta": lambda: portico(v3(0.10, 0.10, 0.11), v3(0.97, 0.96, 0.94)), "huesos": huesos, "bidon": bidon, "camion": camion_roto, "pecio": pecio, "hoguera": hoguera,
        "bengala": bengala, "jaima": jaima, "camello1": camello, "camello2": lambda: camello(2, True), "humo": boca_humo, "heli": helicoptero, "rotor": rotor}


def comprueba(nom, m):
    p, n, c, u, t = m
    g = np.cross(p[t[:, 2]] - p[t[:, 0]], p[t[:, 1]] - p[t[:, 0]]); q = n[t].mean(1)
    malas = (np.sum(g * q, 1) < -1e-9).sum()
    return malas


if __name__ == "__main__":
    for k, f in TODO.items():
        m = f().malla(); print("%-10s %5d vértices %5d triángulos  caras del revés: %d" % (k, len(m[0]), len(m[4]), comprueba(k, m)))
