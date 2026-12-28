"""El trazado de la autopista de medianoche: la principal, los desvíos y los ramales que no llevan a ninguna parte.
+z es hacia delante y +x, la izquierda. Cada ruta es una lista de puntos (x, z, y) cada 2,5 m."""
import numpy as np

P = 2.5
GAL = 7.6          # lo que tiene que haber entre dos calzadas que se cruzan


def tortuga(x, z, y, h, tramos):
    """tramos: ("r", largo, dy) recta · ("a", radio, grados, dy) curva; + a la izquierda. El desnivel entra suave"""
    pts, cur = [(x, z, y)], []
    for t in tramos:
        if t[0] == "r":
            L, k, dy = t[1], 0.0, t[2]
        else:
            a = np.radians(t[2])
            L, k, dy = t[1] * abs(a), np.sign(a) / t[1], t[3]
        n = max(1, round(L / 0.5))
        d = L / n
        for i in range(n):
            h += k * d
            x += np.sin(h) * d
            z += np.cos(h) * d
            u = (i + 1) / n
            pts.append((x, z, y + dy * u * u * (3 - 2 * u)))
        y += dy
    return np.array(pts), h


def alisa(p, m=14.0, my=9.0):
    """Curvatura y rasantes que entran poco a poco (como las de verdad)"""
    q = p.copy()
    for c, met in ((0, m), (1, m), (2, my)):
        n = int(met / 0.5)
        w = np.hanning(2 * n + 3)[1:-1]
        w /= w.sum()
        e = np.concatenate([2 * p[0, c] - p[n:0:-1, c], p[:, c], 2 * p[-1, c] - p[-2:-n - 2:-1, c]])
        q[:, c] = np.convolve(e, w, "valid")
    q[0], q[-1] = p[0], p[-1]
    return q


def cada(p, d=P):
    s = np.concatenate([[0], np.cumsum(np.hypot(np.diff(p[:, 0]), np.diff(p[:, 1])))])
    n = int(round(s[-1] / d))
    u = np.linspace(0, s[-1], n + 1)
    return np.stack([np.interp(u, s, p[:, i]) for i in range(3)], 1)


def spline(pts, d=0.5):
    """Curva suave por unos puntos (Catmull-Rom centrípeta)"""
    p = np.array(pts, float)
    p = np.concatenate([[2 * p[0] - p[1]], p, [2 * p[-1] - p[-2]]])
    r = []
    for i in range(1, len(p) - 2):
        a, b, c, e = p[i - 1:i + 3]
        t = [0]
        for u, v in ((a, b), (b, c), (c, e)):
            t.append(t[-1] + max(1e-6, np.linalg.norm(v[:2] - u[:2])) ** 0.5)
        n = max(2, int(np.linalg.norm(c[:2] - b[:2]) / d))
        for q in np.linspace(t[1], t[2], n, endpoint=False):
            f = lambda k, m, A, B: (t[m] - q) / (t[m] - t[k]) * A + (q - t[k]) / (t[m] - t[k]) * B
            A1, A2, A3 = f(0, 1, a, b), f(1, 2, b, c), f(2, 3, c, e)
            B1, B2 = f(0, 2, A1, A2), f(1, 3, A2, A3)
            r.append(f(1, 2, B1, B2))
    r.append(p[-2])
    return np.array(r)


def direc(p):
    d = np.gradient(p[:, :2], axis=0)
    return d / np.linalg.norm(d, axis=1)[:, None]


def largo(p):
    return np.hypot(np.diff(p[:, 0]), np.diff(p[:, 1])).sum()


def desvio(pr, a, b, an0, an1, via, lado0, lado1, y0=None):
    """Un desvío que sale de la principal en el metro a y vuelve en el b, pasando por los puntos `via`"""
    d = direc(pr)
    ia, ib = int(a / P), int(b / P)
    izq = lambda i, l: pr[i, :2] + np.array([d[i, 1], -d[i, 0]]) * l
    m = 7
    ini = [np.r_[izq(ia + k, lado0 * u), pr[ia + k, 2]] for k, u in ((0, 0.42), (m, 0.62), (2 * m, 1.12), )]
    fin = [np.r_[izq(ib - k, lado1 * u), pr[ib - k, 2]] for k, u in ((2 * m, 1.12), (m, 0.62), (0, 0.42))]
    q = spline(ini + [np.array(v, float) for v in via] + fin)
    return cada(alisa(q, 6.0, 9.0))


# ------------------------------------------------------------------ la principal

def principal():
    t = [
        ("r", 235, 0),                                                                       # LA CALLE
        ("r", 105, 25), ("r", 30, 0),                                                        # LA RAMPA
        ("a", 80, -100, -5), ("a", 95, 170, 6), ("r", 50, -8), ("a", 80, 120, -8), ("r", 60, 2),          # EL NUDO
        ("a", 85, -160, 19), ("r", 90, 9), ("a", 90, -115, -8),
        ("r", 90, -26), ("r", 150, 2), ("r", 90, 4), ("r", 60, 0),                           # LA CASONA
        ("a", 60, 60, 3), ("a", 36, 510, 26),                                                # EL CARACOL
    ]
    p, h = tortuga(0.0, -110.0, 0.0, 0.0, t)
    q = [tuple(p[-60]), tuple(p[-1])] + [
        (-221, 632, 44), (-196, 590, 50), (-181, 540, 50), (-168, 500, 42), (-155, 462, 25), (-143, 424, 13), (-128, 385, 21), (-112, 338, 32), (-100, 300, 25), (-89, 250, 6),          # LA MONTAÑA RUSA
        (-86, 205, 0), (-108, 150, 0), (-150, 105, 0), (-168, 50, 0), (-130, 5, 0), (-86, -40, 0), (-88, -96, 0), (-60, -150, 3),          # EL BARRIO
        (0, -186, 10), (66, -168, 20), (104, -112, 29), (116, -40, 35), (112, 40, 40), (98, 120, 45), (96, 200, 50), (112, 270, 54), (122, 330, 55), (124, 400, 55), (124, 440, 55), (120, 492, 55), (102, 545, 55), (72, 592, 55), (34, 628, 55)]          # LA ÚLTIMA SUBIDA
    p = np.concatenate([p[:-60], spline(q)])
    p = alisa(p)
    p[:, 2] = np.maximum(p[:, 2], 0.0)          # la curva suave se hunde un poco al llegar al llano
    return cada(p)


AN = 7.0          # media calzada de la principal, de pretil a pretil
AD = 5.6          # la de los desvíos
AR = 6.4          # la de los ramales


def choques(p, an, otras, y_libre=None):
    """Por dónde y a qué altura cruza a las demás: {i: [alturas]}"""
    r = [[] for _ in p]
    for q, aq in otras:
        for k in range(0, len(p), 400):
            d = np.hypot(p[k:k + 400, None, 0] - q[None, :, 0], p[k:k + 400, None, 1] - q[None, :, 1]) < an + aq + 1.6
            for i, j in zip(*np.nonzero(d)):
                r[k + i].append(q[j, 2])
    return [sorted(set(np.round(x, 1))) for x in r]


def alturas(p, an, otras, y0, y1, gusto, pend=0.13, libre=(0, 0), y_min=0.0, y_max=88.0, fuerza=0.0022):
    """Busca la rasante más suave que pasa por encima o por debajo de todo lo demás dejando sitio (programación dinámica)"""
    n = len(p)
    ch = choques(p, an, otras)
    ys = np.arange(y_min, y_max + 0.1, 0.5)
    malo = np.zeros((n, len(ys)), bool)
    for i in range(n):
        if i * P < libre[0] or (n - 1 - i) * P < libre[1]:
            continue
        for h in ch[i]:
            malo[i] |= np.abs(ys - h) < GAL
    sal = int(np.ceil(pend * P / 0.5)) + 1
    g = np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(gusto)), gusto)
    INF = 1e9
    # estado: altura y pendiente (en escalones de medio metro por paso), para que no haya quiebros
    ns = 2 * sal + 1
    C = np.full((len(ys), ns), INF)
    i0 = np.argmin(abs(ys - y0))
    C[i0, sal] = 0
    de = np.zeros((n, len(ys), ns), np.int8)
    for i in range(1, n):
        N = np.full_like(C, INF)
        for s in range(ns):
            m = C[:, max(0, s - 1):s + 2] + 0.9 * np.abs(np.arange(max(0, s - 1), min(ns, s + 2)) - s)
            b = m.argmin(1)
            v = m[np.arange(len(ys)), b]
            k = s - sal
            w = np.full(len(ys), INF)
            wb = np.zeros(len(ys), int)
            if k >= 0:
                w[k:] = v[:len(ys) - k]
                wb[k:] = b[:len(ys) - k]
            else:
                w[:k] = v[-k:]
                wb[:k] = b[-k:]
            N[:, s] = w + 0.05 * k * k + fuerza * np.abs(ys - g[i])
            de[i, :, s] = wb + max(0, s - 1)
        N[malo[i]] = INF
        C = N
    i1 = np.argmin(abs(ys - y1))
    s = C[i1].argmin()
    if C[i1, s] >= INF / 2:
        return None
    r = np.zeros(n)
    j = i1
    for i in range(n - 1, -1, -1):
        r[i] = ys[j]
        if i:
            k = s - sal
            s = de[i, j, s]
            j -= k
    return r


def radio_min(p):
    d = direc(p)
    k = np.linalg.norm(np.gradient(d, axis=0), axis=1) / P
    return 1 / max(1e-6, k[4:-4].max())


HUECO = {"roto": (206.0, 219.0)}          # metros del desvío en los que falta la losa
DESV = [  # nombre, sale, vuelve, lado por el que sale y por el que vuelve, puntos, altura que le gusta, cuesta máxima
    ("hoyo", 545, 885, 1, 1, [(-166, 398), (-154, 455), (-116, 494)], [13, 4, 6, 16], 0.27),
    ("roto", 1165, 1660, -1, -1, [(100, 338), (124, 400), (128, 470), (106, 524)], [26, 36, 38, 32], 0.2),
    ("ronda", 1960, 2436, -1, -1, [(-304, 574), (-352, 616), (-358, 672), (-316, 716), (-258, 724), (-212, 700), (-190, 658)], [12, 30, 44, 48], 0.2),
    ("cornisa", 2466, 2836, 1, 1, [(-201, 498), (-224, 448), (-226, 386), (-196, 324), (-142, 262)], [48, 40, 30, 8], 0.24),
    ("puente", 2826, 3212, -1, -1, [(-58, 150), (-38, 96), (-36, 30), (-54, -26)], [8, 17, 17, 6], 0.22),
]


def rutas():
    pr = principal()
    R = [dict(nom="principal", p=pr, an=AN, av0=0.0, av1=(len(pr) - 1) * P)]
    otras = [(pr, AN)]
    for nom, a, b, l0, l1, via, gusto, pend in DESV:
        q = desvio(pr, a, b, AN, AN, [(x, z, 0) for x, z in via], AN * l0, AN * l1)
        # en los empalmes, a la altura de la principal
        d = np.hypot(q[:, None, 0] - pr[None, :, 0], q[:, None, 1] - pr[None, :, 1])
        ia, ib = int(a / P), int(b / P)
        n = len(q)
        yy = np.full(n, np.nan)
        for i in range(n):
            if i * P < 60 or (n - 1 - i) * P < 60:
                c = ia if i * P < 60 else ib
                j = max(0, c - 40) + d[i, max(0, c - 40):c + 40].argmin()
                if d[i, j] < AN + AD + 0.6:
                    yy[i] = pr[j, 2]
        k0 = int(np.nonzero(np.isnan(yy))[0][0])
        k1 = int(np.nonzero(np.isnan(yy))[0][-1])
        r = alturas(q[k0 - 1:k1 + 2], AD, otras, yy[k0 - 1], yy[k1 + 1], gusto, pend, (26, 26), y_min=0.0, fuerza=0.02)
        if r is None:
            print("SIN PASO", nom)
            r = np.linspace(yy[k0 - 1], yy[k1 + 1], k1 - k0 + 3)
        q[:, 2] = yy
        q[k0 - 1:k1 + 2, 2] = r
        w = np.hanning(13)[1:-1]
        w /= w.sum()
        suave = np.convolve(np.pad(q[:, 2], 5, "edge"), w, "valid")
        m = np.clip(np.minimum(np.arange(n) - k0 + 2, k1 - np.arange(n) + 2) / 5.0, 0, 1)
        q[:, 2] = q[:, 2] * (1 - m) + suave * m
        q[:, 2] = np.maximum(q[:, 2], 0.0)
        R.append(dict(nom=nom, p=q, an=AD, av0=float(a), av1=float(b), k0=k0, k1=k1))
        otras.append((q, AD))
        g = np.gradient(q[:, 2], P)
        print(f"{nom:8s} largo {largo(q):.0f} por {b - a} · radio {radio_min(q):.0f} · cuesta {g.min():.2f}/{g.max():.2f} · alto {q[:, 2].min():.0f}-{q[:, 2].max():.0f}")
    return R, otras


def ramales(otras, cuantos=13, sem=5):
    """Autopistas que van y vienen sin llevar a ninguna parte: llenan el cielo de losas"""
    rn = np.random.default_rng(sem)
    L = []
    prueba = 0
    while len(L) < cuantos and prueba < 260:
        prueba += 1
        a = rn.uniform(0, 2 * np.pi)
        b = a + np.pi + rn.uniform(-1.1, 1.1)
        c = np.array([-50.0, 250.0])
        r = np.array([330.0, 520.0])
        ini, fin = c + r * [np.cos(a), np.sin(a)], c + r * [np.cos(b), np.sin(b)]
        v = fin - ini
        nn = np.array([v[1], -v[0]]) / np.linalg.norm(v)
        pts = [np.r_[ini, 0]] + [np.r_[ini + v * u + nn * rn.uniform(-120, 120), 0] for u in (0.25, 0.5, 0.75)] + [np.r_[fin, 0]]
        q = cada(alisa(spline(pts), 24.0, 9.0))
        if radio_min(q) < 62:
            continue
        g = rn.uniform(14, 74)
        y = alturas(q, AR, otras, g, g + rn.uniform(-14, 14), [g, g + rn.uniform(-25, 25), g], 0.13, y_min=8.0)
        if y is None:
            continue
        w = np.hanning(31)[1:-1]
        w /= w.sum()
        q[:, 2] = np.convolve(np.pad(y, 14, "edge"), w, "valid")
        L.append(q)
        otras.append((q, AR))
    print("ramales", len(L), "de", prueba, "intentos,", sum(largo(q) for q in L), "m")
    return L


def repasa(todas):
    """Que ninguna calzada pase demasiado pegada a otra"""
    peor = []
    for i in range(len(todas)):
        for j in range(i, len(todas)):
            p, ap = todas[i][:2]
            q, aq = todas[j][:2]
            for k in range(0, len(p), 400):
                D = np.hypot(p[k:k + 400, None, 0] - q[None, :, 0], p[k:k + 400, None, 1] - q[None, :, 1])
                dy = np.abs(p[k:k + 400, None, 2] - q[None, :, 2])
                m = (D < ap + aq + 0.5) & (dy < 6.8)
                if i == j:
                    m &= np.abs(np.arange(k, k + len(D))[:, None] - np.arange(len(q))[None]) * P > 45
                if i == 0 and 0 < j < 6 or 0 < i < 6 and j < 6 and i != j:          # empalmes
                    e = [(R0[1], R0[2]) for R0 in DESV]
                    for a0, b0 in e:
                        if i == 0:
                            sa = np.arange(k, k + len(D)) * P
                            m[(np.abs(sa - a0) < 95) | (np.abs(sa - b0) < 95)] = False
                for a, b in list(zip(*np.nonzero(m)))[::12]:
                    peor.append((i, j, (k + a) * P, b * P, round(float(D[a, b]), 1), round(float(dy[a, b]), 1)))
    return peor


def dibuja(R, L, ruta="/tmp/med/planta.png"):
    import cv2
    T = [(q, AR) for q in L] + [(r["p"], r["an"]) for r in R]
    todo = np.concatenate([q for q, _ in T])
    mn, mx = todo.min(0) - 20, todo.max(0) + 20
    e = 1.25
    im = np.zeros((int((mx[1] - mn[1]) * e), int((mx[0] - mn[0]) * e), 3), np.uint8)
    seg = [(q[i, 2], q[i], q[i + 1], a, n >= len(L)) for n, (q, a) in enumerate(T) for i in range(len(q) - 1)]
    seg.sort(key=lambda s: s[0])
    f = lambda q: (int((mx[0] - q[0]) * e), int((mx[1] - q[1]) * e))
    for h, a, b, an, buena in seg:
        c = cv2.applyColorMap(np.uint8([[min(255, h * 3.0)]]), cv2.COLORMAP_TURBO)[0, 0]
        c = (c if buena else c * 0.35 + 40).tolist()
        cv2.line(im, f(a), f(b), (0, 0, 0), int(2 * an * e) + 3)
        cv2.line(im, f(a), f(b), c, int(2 * an * e))
    for r in R:
        for i in range(0, len(r["p"]), 40):
            cv2.putText(im, "%d/%d" % (i * P, r["p"][i, 2]), f(r["p"][i]), 0, 0.42, (255, 255, 255), 1, cv2.LINE_AA)
    cv2.imwrite(ruta, im)


if __name__ == "__main__":
    R, otras = rutas()
    g = np.gradient(R[0]["p"][:, 2], P)
    print("principal", largo(R[0]["p"]), "radio", radio_min(R[0]["p"]), "cuesta", g.min(), g.max())
    L = ramales(otras)
    for c in repasa([(r["p"], r["an"]) for r in R] + [(q, AR) for q in L]):
        print("PEGADAS", c)
    dibuja(R, L)
