#!/usr/bin/env python3
"""Pinta texturas/arboles.png: 4 árboles sueltos (roble, fresno, haya, abeto) y 2 macizos de bosque.
Cada copa son cientos de matas de hojas con la luz arriba a la izquierda. Uso: python3 pruebas/arboles.py"""
import numpy as np, os
from PIL import Image, ImageFilter
rng = np.random.default_rng(7)
S = 3                                   # se pinta al triple y se reduce
W, H = 1024, 512


def disco(img, z, cx, cy, r, col, borde=0.35):
    x0, x1 = max(0, int(cx - r * 1.4)), min(img.shape[1], int(cx + r * 1.4) + 1)
    y0, y1 = max(0, int(cy - r * 1.4)), min(img.shape[0], int(cy + r * 1.4) + 1)
    if x1 <= x0 or y1 <= y0:
        return
    yy, xx = np.mgrid[y0:y1, x0:x1].astype(np.float32)
    dx, dy = (xx - cx) / r, (yy - cy) / r
    a = np.arctan2(dy, dx)
    lob = 1.0 + borde * 0.5 * np.sin(a * rng.integers(5, 9) + rng.random() * 6) + borde * 0.35 * np.sin(a * rng.integers(11, 17) + rng.random() * 6)
    d = np.sqrt(dx * dx + dy * dy)
    m = d < lob
    luz = np.clip(0.72 - 0.42 * dy - 0.22 * dx - 0.25 * d * d, 0.25, 1.25)
    for k in range(3):
        c = img[y0:y1, x0:x1, k]
        c[m] = (col[k] * luz)[m]
    img[y0:y1, x0:x1, 3][m] = 1.0


def copa(img, cx, base, ancho, alto, n, tono, tronco=True):
    if tronco:
        w = ancho * 0.045
        y0 = int(base - alto * 0.45)
        img[y0:int(base), int(cx - w):int(cx + w), :3] = np.array([0.2, 0.15, 0.11]) * 0.8
        img[y0:int(base), int(cx - w):int(cx + w), 3] = 1.0
    ms = []
    cyc = base - alto * 0.56
    # la copa son varias bolas de ramas juntas: así el contorno sale desigual
    bolas = [(0.0, 0.05, 0.62)] + [(np.cos(q) * rng.uniform(0.42, 0.6), np.sin(q) * rng.uniform(0.4, 0.58), rng.uniform(0.3, 0.44)) for q in np.linspace(0, 2 * np.pi, 8)[:-1] + rng.random()]
    for _ in range(n):
        bx, by, br = bolas[rng.integers(0, len(bolas))]
        q, w = rng.random() * 2 * np.pi, np.sqrt(rng.random()) * br
        u, v = bx + np.cos(q) * w, by + np.sin(q) * w
        forma = 1.0 - 0.2 * max(0.0, v)          # algo más estrecha por abajo
        prof = rng.random()
        ms.append((prof, u * forma, v))
    ms.sort()
    for prof, u, v in ms:
        x, y = cx + u * ancho * 0.44, cyc + v * alto * 0.4
        luz = 0.42 + 0.5 * prof - 0.34 * v - 0.1 * u
        col = np.array(tono) * np.clip(luz, 0.2, 1.25) * rng.uniform(0.86, 1.14)
        disco(img, 0, x, y, ancho * rng.uniform(0.03, 0.065), col)


def abeto(img, cx, base, ancho, alto, tono):
    w = ancho * 0.03
    img[int(base - alto * 0.2):int(base), int(cx - w):int(cx + w)] = [0.18, 0.13, 0.1, 1.0]
    pisos = 13
    for i in range(pisos):
        f = i / (pisos - 1)
        y = base - alto * (0.12 + 0.84 * f)
        r = ancho * 0.48 * (1.0 - f) ** 0.85 + ancho * 0.03
        for _ in range(int(14 + 40 * (1 - f))):
            u = rng.uniform(-1, 1)
            col = np.array(tono) * np.clip(0.55 + 0.35 * rng.random() - 0.22 * u + 0.15 * f, 0.25, 1.2)
            disco(img, 0, cx + u * r, y + abs(u) * alto * 0.045 + rng.uniform(-1, 1) * alto * 0.012, ancho * rng.uniform(0.026, 0.045), col, 0.6)


img = np.zeros((H * S, W * S, 4), np.float32)
c = 256 * S
verde = [(0.36, 0.47, 0.2), (0.42, 0.5, 0.22), (0.3, 0.44, 0.2)]
copa(img[:c, 0:c], c * 0.5, c * 0.99, c * 0.96, c * 0.93, 1300, verde[0])
copa(img[:c, c:2 * c], c * 0.5, c * 0.99, c * 0.84, c * 0.94, 1150, verde[1])
copa(img[:c, 2 * c:3 * c], c * 0.5, c * 0.99, c * 0.94, c * 0.86, 1200, verde[2])
abeto(img[:c, 3 * c:4 * c], c * 0.5, c * 0.99, c * 0.7, c * 0.98, (0.2, 0.33, 0.2))
for m in range(2):
    z = img[c:2 * c, m * 2 * c:(m * 2 + 2) * c]
    # hilera de atrás más oscura y la de delante encima
    for fila, k, al, y in [(0, 5, 0.74, 0.8), (1, 5, 0.74, 0.92), (2, 4, 0.62, 1.0)]:
        for i in range(k):
            x = c * 2 * ((i + 0.5 + rng.uniform(-0.18, 0.18)) / k)
            x = min(max(x, c * 0.26), c * 1.74)
            copa(z, x, c * y, c * rng.uniform(0.5, 0.62), c * al * rng.uniform(0.84, 0.98), 480, np.array(verde[rng.integers(0, 3)]) * (0.72 + 0.16 * fila), False)
rgb = img[..., :3]
a = img[..., 3]
# el color se extiende por fuera del recorte (si no, los bordes salen negros al reducir)
im = Image.fromarray((np.clip(np.concatenate([rgb, a[..., None]], 2), 0, 1) * 255).astype(np.uint8), 'RGBA')
pre = np.asarray(im).astype(np.float32) / 255
p = pre[..., :3] * pre[..., 3:4]
red = lambda q: np.asarray(Image.fromarray(q).resize((W, H), Image.BOX))
ar = red(pre[..., 3])
pr = np.stack([red(np.ascontiguousarray(p[..., k])) for k in range(3)], 2)
col = pr / np.maximum(ar, 1e-3)[..., None]
difu = lambda q: np.asarray(Image.fromarray((np.clip(q, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(9))).astype(np.float32) / 255
bl = np.stack([difu(pr[..., k]) for k in range(3)], 2)
ba = difu(ar)
rell = bl / np.maximum(ba, 1e-3)[..., None]
rell[ba < 0.01] = [0.2, 0.27, 0.12]
col = np.where(ar[..., None] > 0.05, col, rell)
out = np.concatenate([col, ar[..., None]], 2)
aqui = os.path.dirname(os.path.abspath(__file__))
Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8), 'RGBA').save(os.path.join(aqui, '../texturas/arboles.png'))
print('ok', out.shape)
