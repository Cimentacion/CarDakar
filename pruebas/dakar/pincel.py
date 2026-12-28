"""Texturas de DAKAR PURO: rojo y verde = hacia dónde se inclina el relieve, azul = claridad. Todas casan consigo mismas"""
import numpy as np, cv2, os, sys
from scipy.ndimage import gaussian_filter, map_coordinates
N = 512
sale = os.path.dirname(os.path.abspath(__file__)) + "/../../texturas/"
F = np.float32
yy, xx = np.mgrid[0:N, 0:N].astype(F) / N


def S(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


def ruido(sem, f0, f1, pend=1.0, ex=1.0, ey=1.0):
    """Ruido periódico con frecuencias entre f0 y f1 (ciclos por lado). ex, ey estiran"""
    r = np.random.default_rng(sem)
    k = np.fft.fft2(r.standard_normal((N, N)))
    fy = np.fft.fftfreq(N, 1 / N)[:, None] * ey; fx = np.fft.fftfreq(N, 1 / N)[None] * ex
    f = np.hypot(fx, fy)
    w = np.where(f > 0, np.maximum(f, 1e-6) ** -pend, 0) * S(f0 * 0.6, f0, f) * (1 - S(f1, f1 * 1.5, f))
    o = np.fft.ifft2(k * w).real
    return (o / o.std()).astype(F)


def celdas(sem, n, junto=0.9):
    """Voronoi periódico: distancia al primero, al segundo y qué celda"""
    r = np.random.default_rng(sem)
    px = (np.arange(n)[None] + 0.5 + r.uniform(-0.5, 0.5, (n, n)) * junto) / n
    py = (np.arange(n)[:, None] + 0.5 + r.uniform(-0.5, 0.5, (n, n)) * junto) / n
    d1 = np.full((N, N), 9.0, F); d2 = d1.copy(); q = np.zeros((N, N), np.int32)
    cx = (xx * n).astype(int); cy = (yy * n).astype(int)
    for oy in range(-2, 3):
        for ox in range(-2, 3):
            i, j = (cx + ox) % n, (cy + oy) % n
            dx = xx - px[j, i]; dy = yy - py[j, i]
            dx -= np.round(dx); dy -= np.round(dy)
            d = np.hypot(dx, dy) * n
            m = d < d1
            d2 = np.where(m, d1, np.minimum(d2, d)); q = np.where(m, j * n + i, q); d1 = np.where(m, d, d1)
    return d1, d2, q


def tuerce(a, wx, wy):
    return map_coordinates(a, [(yy * N + wy) % N, (xx * N + wx) % N], order=1, mode="grid-wrap")


def guarda(nom, h, c, metros, k=1.0):
    """h en metros, c = claridad alrededor de 0.5"""
    p = metros / N
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / (2 * p) * k; gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) / (2 * p) * k
    im = np.stack([np.clip(0.5 - gx * 0.5, 0, 1), np.clip(0.5 - gy * 0.5, 0, 1), np.clip(c, 0, 1)], -1)
    cv2.imwrite(sale + nom + ".png", (im[..., ::-1] * 255 + 0.5).astype(np.uint8))
    print(nom, "pend media %.2f" % np.hypot(gx, gy).mean(), "claridad %.2f ± %.2f" % (c.mean(), c.std()))


def arena():
    w = ruido(1, 1, 5, 1.6); w2 = ruido(2, 3, 12, 1.3)
    n = 15          # crestas por lado, a favor del viento (eje x)
    f = xx * n + yy * 2 + w * 0.62 + w2 * 0.10
    u = f - np.floor(f)
    p = np.where(u < 0.66, (u / 0.66) ** 1.25, ((1 - u) / 0.34) ** 1.1)          # barlovento tendido, sotavento corto
    a = np.clip(0.75 + 0.3 * ruido(3, 2, 8, 1.2), 0.25, 1.2)
    h = p * a * 0.085
    h = gaussian_filter(h, 1.0, mode="wrap")
    g = ruido(4, 90, 250, 0.2)
    h += g * 0.0016 + ruido(5, 20, 80, 0.8) * 0.003
    c = 0.5 + (gaussian_filter(p * a, 1.5, mode="wrap") - 0.42) * 0.22 + g * 0.030 + ruido(6, 1, 6, 1.2) * 0.02 + (g > 2.3) * 0.18
    guarda("dk_arena", h, c, 9.0, 1.15)


def grava():
    d1, d2, q = celdas(11, 9, 0.8)
    wx = ruido(12, 2, 20, 1.2) * 5; wy = ruido(13, 2, 20, 1.2) * 5
    e = tuerce(d2 - d1, wx, wy)
    grieta = 1 - S(0.0, 0.075, e)
    h = -0.03 * grieta + 0.010 * ruido(14, 4, 40, 1.0)
    c = 0.5 - 0.20 * grieta + 0.035 * ruido(15, 2, 60, 0.7) + (np.random.default_rng(3).random(81)[tuerce(q.astype(F), wx, wy).round().astype(int) % 81] - 0.5) * 0.06
    r = np.random.default_rng(16)          # cantos sueltos de varios tamaños
    for k in range(760):
        R = 1.6 + 8.5 * r.random() ** 5; x, y = r.random(2) * N
        i = np.arange(int(-R - 2), int(R + 3))
        X, Y = np.meshgrid(i, i)
        an = r.uniform(0, 3.14); el = r.uniform(0.62, 1)
        a = (X * np.cos(an) + Y * np.sin(an)) / R; b = (-X * np.sin(an) + Y * np.cos(an)) / (R * el)
        s = np.clip(1 - (np.abs(a) ** 2.4 + np.abs(b) ** 2.4), 0, 1)
        jx = (int(x) + X) % N; jy = (int(y) + Y) % N
        al = R * 0.0075 * np.sqrt(s)
        m = s > 0
        som = np.clip(1 - (((X - R * 0.30) / R) ** 2 + ((Y - R * 0.30) / R) ** 2), 0, 1) * (~m)
        c[jy, jx] -= som * 0.13
        h[jy[m], jx[m]] = np.maximum(h[jy[m], jx[m]], al[m])
        c[jy[m], jx[m]] = 0.5 + r.uniform(-0.16, 0.16) + (np.sqrt(s[m]) - 0.7) * 0.10
    guarda("dk_grava", gaussian_filter(h, 0.7, mode="wrap"), c, 6.0, 1.0)


def roca():
    w = ruido(21, 1, 8, 1.5); w2 = ruido(22, 6, 60, 1.1)
    v = yy * 11 + w * 0.42 + w2 * 0.05          # capas tumbadas (el eje y es la altura)
    k = np.floor(v); u = v - k
    gr = np.random.default_rng(23).random(64)
    alto = gr[(k.astype(int)) % 11 + 3]
    repisa = S(0.0, 0.16, u) * (1 - S(0.72, 1.0, u) * 0.8)
    d1, d2, q = celdas(24, 7, 1.0)
    e = tuerce(d2 - d1, ruido(25, 2, 30, 1.2) * 9, ruido(26, 2, 30, 1.2) * 9)
    grieta = (1 - S(0.0, 0.06, e))
    h = repisa * (0.35 + 0.5 * alto) - grieta * 0.30 + ruido(27, 3, 60, 1.5) * 0.10 + 0.25 * np.random.default_rng(28).random(49)[q % 49]
    h = gaussian_filter(h, 0.9, mode="wrap")
    c = 0.5 + (alto - 0.5) * 0.18 + (repisa - 0.7) * 0.20 - grieta * 0.18 + ruido(29, 2, 120, 0.7) * 0.05
    guarda("dk_roca", h, c, 14.0, 0.75)


def sal():
    d1, d2, q = celdas(31, 6, 0.62)
    wx = ruido(32, 2, 24, 1.3) * 4.5; wy = ruido(33, 2, 24, 1.3) * 4.5
    e = tuerce(d2 - d1, wx, wy)
    lomo = np.exp(-(e / 0.045) ** 2) + 0.35 * np.exp(-(e / 0.13) ** 2)          # bordes levantados
    rota = np.clip(0.75 + 0.35 * ruido(34, 6, 50, 0.7), 0.1, 1.5)
    f1, f2, _ = celdas(35, 26, 0.9)
    fino = np.exp(-((f2 - f1) / 0.10) ** 2) * 0.16
    h = lomo * rota * 0.055 + fino * 0.02 + ruido(36, 40, 220, 0.4) * 0.0022
    c = 0.5 + lomo * rota * 0.12 - fino * 0.12 + ruido(37, 60, 250, 0.2) * 0.022 + ruido(38, 2, 10, 1.0) * 0.022
    guarda("dk_sal", gaussian_filter(h, 0.6, mode="wrap"), c, 13.0, 1.2)


def lava():
    w = ruido(41, 1, 6, 1.5); w2 = ruido(42, 5, 40, 1.1)
    cu = np.abs(np.sin((xx * 9 + w * 0.8 + w2 * 0.06) * np.pi)) ** 0.6          # cuerdas
    d1, d2, q = celdas(43, 5, 0.95)
    e = tuerce(d2 - d1, w * 14, ruido(44, 1, 6, 1.5) * 14)
    g = 1 - S(0.0, 0.08, e)
    al = np.random.default_rng(45).random(25)[q % 25]
    h = cu * 0.09 * (0.4 + al) + ruido(46, 6, 120, 0.9) * 0.018 - g * 0.16
    c = 0.5 + (cu - 0.7) * 0.10 - g * 0.24 + ruido(47, 3, 160, 0.6) * 0.055 + (al - 0.5) * 0.08
    guarda("dk_lava", gaussian_filter(h, 0.7, mode="wrap"), c, 9.0, 1.0)


if __name__ == "__main__":
    for q in sys.argv[1:] or ["arena", "grava", "roca", "sal", "lava"]:
        globals()[q]()
    # muestra iluminada
    ims = []
    for q in ["arena", "grava", "roca", "sal", "lava"]:
        im = cv2.imread(sale + "dk_%s.png" % q)[..., ::-1] / 255.0
        n = np.stack([im[..., 0] * 2 - 1, np.ones((N, N)), im[..., 1] * 2 - 1], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
        l = np.array([-0.7, 0.5, -0.45]); l /= np.linalg.norm(l)
        v = np.clip(n @ l, 0, 1) * 1.3 + 0.25
        ims.append(np.clip(np.array([0.85, 0.62, 0.42]) * (im[..., 2:] * 2) * v[..., None] * 0.8, 0, 1))
    cv2.imwrite("/tmp/dk/tex.jpg", (np.hstack(ims)[..., ::-1] * 255).astype(np.uint8))
