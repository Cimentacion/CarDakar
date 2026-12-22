#!/usr/bin/env python3
"""Texturas de la ciudad amurallada: fachadas (atlas), teja, adoquín, muralla, sillar fino, mármol, vidrieras, oro y lava.
Uso: python3 pruebas/ciudad/texturas.py [nombre…]  → texturas/c_*.png"""
import os, sys, math, numpy as np, cairocffi as cairo
from PIL import Image, ImageFilter
from scipy.ndimage import gaussian_filter, zoom, distance_transform_edt
from scipy.spatial import cKDTree
RAIZ = os.path.abspath(os.path.dirname(__file__) + '/../..')
T = RAIZ + '/texturas/'
rng = np.random.default_rng(7)


def ruido(h, w, k, oct=4, seed=0):
    """Ruido suave que se repite sin costura, 0..1"""
    r = np.random.default_rng(seed + k); s = np.zeros((h, w)); a = 1.0; t = 0
    for o in range(oct):
        n = k * 2 ** o; mx = max(1, int(n * w / h)); b = r.random((n, mx)); b = np.pad(b, 2, mode='wrap')
        z = zoom(b, (h / n, w / mx), order=3, grid_mode=True, mode='grid-constant')
        oy, ox = int(2 * h / n), int(2 * w / mx); z = z[oy:oy + h, ox:ox + w]; s += z * a; t += a; a *= .5
    return np.clip(s / t, 0, 1)


def foto(nom, h, w, gris=False):
    im = np.asarray(Image.open(T + nom + '.png').convert('RGB').resize((w, h), Image.LANCZOS)).astype(np.float32) / 255
    if gris:
        im = im.mean(2, keepdims=True)
    return im


def guarda(nom, a):
    a = np.clip(a, 0, 1)
    Image.fromarray((a * 255).astype(np.uint8), 'RGBA' if a.shape[2] == 4 else 'RGB').save(T + nom + '.png'); print(nom, a.shape)


def sombrea(alt, fuerza, luz=(-.5, -.65, .57)):
    """Luz rasante a partir de un relieve (repite por los bordes)"""
    gx = (np.roll(alt, -1, 1) - np.roll(alt, 1, 1)) * fuerza; gy = (np.roll(alt, -1, 0) - np.roll(alt, 1, 0)) * fuerza
    n = 1 / np.sqrt(gx * gx + gy * gy + 1)
    return np.clip((-gx * luz[0] - gy * luz[1] + luz[2]) * n / luz[2], 0, 2)


# ------------------------------------------------------------------ teja árabe: 4 × 4 m, 18 canales × 12 hiladas
def teja():
    N = 1024; nc, nf = 18, 12
    y, x = np.mgrid[0:N, 0:N] / N
    r = np.random.default_rng(3)
    jx = r.normal(0, .035, (nf, nc)); jy = r.normal(0, .05, (nf, nc)); to = r.random((nf, nc)); vi = r.random((nf, nc))
    alt = np.zeros((N, N)); col = np.zeros((N, N, 3)); 
    paleta = np.array([[.60, .29, .17], [.68, .35, .20], [.54, .26, .16], [.72, .41, .25], [.47, .23, .15], [.65, .33, .21]])
    for pasada in (0, 1):                       # primero las canales (cóncavas), encima las cobijas
        for f in range(nf - 1, -1, -1):         # las de arriba montan sobre las de abajo: se pinta de abajo arriba
            for c in range(nc):
                cx = (c + .5 + (.5 if pasada == 0 else 0) + jx[f, c]) / nc; y0 = (f + jy[f, c]) / nf - .02; y1 = y0 + 1.32 / nf
                dx = (x - cx + .5) % 1 - .5; dy = (y - y0 + .5) % 1 - .5; dy = np.where(dy < -.2, dy + 1, dy)
                an = (.36 if pasada else .30) / nc * (1.0 + .16 * np.clip(dy / (1.32 / nf), 0, 1)) * 1.25
                m = (np.abs(dx) < an) & (dy >= 0) & (dy < y1 - y0)
                if not m.any(): continue
                u = dx[m] / an[m]; v = dy[m] / (y1 - y0)
                h = np.sqrt(1 - u * u)
                a = (.55 + .45 * h + .25 * v) if pasada else (.35 - .30 * h + .2 * v)
                alt[m] = a
                p = paleta[int(to[f, c] * 5.99)] * (.86 + .28 * vi[f, c])
                k = (.62 + .42 * h) if pasada else (.62 - .3 * h)
                borde = np.clip((1 - v) * 9, .45, 1)       # filo de abajo en sombra
                col[m] = p * (k * borde)[:, None]
    luz = sombrea(gaussian_filter(alt, 1.2, mode='wrap'), 7.0)
    n = ruido(N, N, 5, 5, 2); n2 = ruido(N, N, 24, 3, 9)
    c = col * (.55 + .5 * luz)[..., None] * (.82 + .36 * n)[..., None]
    liq = np.clip((n2 - .62) * 6, 0, 1) * np.clip((n - .35) * 3, 0, 1)
    c = c * (1 - .5 * liq[..., None]) + np.array([.42, .42, .30]) * (.5 * liq * (.5 + .5 * luz))[..., None]
    guarda('c_teja', c * 1.18)


# ------------------------------------------------------------------ adoquín: 5 × 5 m
def adoquin():
    N = 1024; r = np.random.default_rng(11); g = 26; pts = []
    for i in range(g):
        for j in range(g):
            pts.append(((j + .5 + (.5 if i % 2 else 0) + r.normal(0, .13)) / g, (i + .5 + r.normal(0, .11)) / g))
    p = np.array(pts) % 1; pp = np.concatenate([p + [a, b] for a in (-1, 0, 1) for b in (-1, 0, 1)])
    y, x = np.mgrid[0:N, 0:N] / N
    d, i = cKDTree(pp).query(np.dstack([x, y]).reshape(-1, 2), k=2)
    borde = (d[:, 1] - d[:, 0]).reshape(N, N) * g; id_ = (i[:, 0] % len(p)).reshape(N, N)
    alt = np.clip(borde / .42, 0, 1) ** .5; tono = r.random(len(p))[id_]; mat = r.random(len(p))[id_]
    n = ruido(N, N, 6, 6, 4); alt2 = gaussian_filter(alt, 1.6, mode='wrap') + n * .12
    luz = sombrea(alt2, 9.0)
    c = np.array([.47, .43, .38]) * (.72 + .5 * tono)[..., None]
    c = np.where((mat > .72)[..., None], c * [1.08, .96, .84], c); c = np.where((mat < .2)[..., None], c * [.88, .94, 1.02], c)
    c = c * (.45 + .6 * luz)[..., None] * (.8 + .4 * n)[..., None]
    junta = np.clip(1 - borde / .16, 0, 1)[..., None]
    guarda('c_adoquin', c * (1 - junta * .75) + np.array([.17, .14, .11]) * junta * .75)


# ------------------------------------------------------------------ hiladas de piedra (muralla tosca y sillar fino)
def hiladas(N, filas, ancho, irreg, junta, seed, base, var):
    r = np.random.default_rng(seed); alt = np.zeros((N, N)); tono = np.zeros((N, N)); mat = np.zeros((N, N)); y0 = 0
    hs = r.uniform(1 - irreg, 1 + irreg, filas); hs = (hs / hs.sum() * N).round().astype(int); hs[-1] += N - hs.sum()
    yy, xx = np.mgrid[0:N, 0:N]
    wob = (ruido(N, N, 12, 3, seed) - .5) * junta * 2.2 * (1 + irreg * 4)
    for f in range(filas):
        nb = max(2, int(round(N / (hs[f] * ancho)))); ws = r.uniform(1 - irreg * 1.3, 1 + irreg * 1.3, nb); ws = ws / ws.sum() * N; x0 = r.random() * N
        for b in range(nb):
            dx = (xx[y0:y0 + hs[f]] + wob[y0:y0 + hs[f]] - x0) % N; dy = yy[y0:y0 + hs[f]] - y0 + wob[y0:y0 + hs[f]] * .5
            m = dx < ws[b]; e = np.minimum(np.minimum(dx, ws[b] - dx), np.minimum(dy, hs[f] - dy))
            a = np.clip(e / (junta * 2.4), 0, 1)
            alt[y0:y0 + hs[f]][m] = a[m]; tono[y0:y0 + hs[f]][m] = r.random(); mat[y0:y0 + hs[f]][m] = r.random(); x0 = (x0 + ws[b]) % N
        y0 += hs[f]
    n = ruido(N, N, 5, 6, seed + 1); n2 = ruido(N, N, 40, 3, seed + 2)
    luz = sombrea(gaussian_filter(alt, 1.3, mode='wrap') * .9 + n * .5 * (.4 + irreg) + n2 * .12, 7.0)
    c = np.array(base) * (1 - var + 2 * var * tono)[..., None]
    c = np.where((mat > .8)[..., None], c * [1.05, .95, .84], c); c = np.where((mat < .15)[..., None], c * [.9, .92, .95], c)
    c = c * (.5 + .52 * luz)[..., None] * (.82 + .36 * n)[..., None]
    j = np.clip(1 - alt * 1.9, 0, 1)[..., None]
    return c * (1 - j * .55) + np.array(base) * .42 * j * .55


def muralla(): guarda('c_muralla', hiladas(1024, 13, 1.55, .34, 5.0, 21, [.80, .71, .55], .17))
def sillar(): guarda('c_sillar', hiladas(1024, 8, 2.0, .05, 3.0, 5, [.83, .79, .71], .07))
def ladrillo(): return hiladas(512, 26, 3.0, .04, 1.6, 8, [.62, .36, .25], .16)


# ------------------------------------------------------------------ mármol taraceado: 8 × 8 m
def marmol():
    N = 1024; s = cairo.ImageSurface(cairo.FORMAT_ARGB32, N, N); c = cairo.Context(s); c.scale(N / 8, N / 8)
    bl, ro, ve, ne, oc = (.86, .82, .74), (.52, .17, .14), (.16, .30, .24), (.13, .12, .13), (.80, .60, .28)
    def caja(x, y, w, h, col): c.rectangle(x, y, w, h); c.set_source_rgb(*col); c.fill()
    def rombo(x, y, r, col):
        c.move_to(x, y - r); c.line_to(x + r, y); c.line_to(x, y + r); c.line_to(x - r, y); c.close_path(); c.set_source_rgb(*col); c.fill()
    def disco(x, y, r, col): c.arc(x, y, r, 0, 7); c.set_source_rgb(*col); c.fill()
    caja(0, 0, 8, 8, bl)
    for i in range(16):
        for j in range(16):
            if (i + j) % 2: caja(i * .5, j * .5, .5, .5, ne if (i // 2 + j // 2) % 2 else ro)
    for cx in (2, 6):
        for cy in (2, 6):
            caja(cx - 1.75, cy - 1.75, 3.5, 3.5, oc); caja(cx - 1.65, cy - 1.65, 3.3, 3.3, bl)
            f = (cx + cy) // 2 % 2
            disco(cx, cy, 1.55, ne); disco(cx, cy, 1.48, oc); disco(cx, cy, 1.38, ve if f else ro)
            for k in range(12):
                a = k * math.pi / 6; c.move_to(cx, cy); c.line_to(cx + math.cos(a - .13) * .8, cy + math.sin(a - .13) * .8); c.line_to(cx + math.cos(a) * 1.32, cy + math.sin(a) * 1.32)
                c.line_to(cx + math.cos(a + .13) * .8, cy + math.sin(a + .13) * .8); c.close_path(); c.set_source_rgb(*(bl if k % 2 else oc)); c.fill()
            disco(cx, cy, .5, ne); disco(cx, cy, .43, bl); rombo(cx, cy, .36, ro if f else ve); disco(cx, cy, .12, oc)
            for ex in (-1, 1):
                for ey in (-1, 1): rombo(cx + ex * 1.36, cy + ey * 1.36, .2, ve if f else ro)
    a = np.ndarray((N, N, 4), np.uint8, s.get_data())[..., 2::-1].astype(np.float32) / 255
    n = ruido(N, N, 7, 6, 3); v = np.abs(ruido(N, N, 4, 6, 14) - .5); veta = np.clip(1 - v * 26, 0, 1)
    a = a * (.86 + .26 * n)[..., None] + veta[..., None] * .07
    lum = a.mean(2); b = np.abs(lum - np.roll(lum, 1, 0)) + np.abs(lum - np.roll(lum, 1, 1)); a *= (1 - np.clip(gaussian_filter(b, .8) * 1.5, 0, .35))[..., None]
    guarda('c_marmol', a)


# ------------------------------------------------------------------ vidrieras: rosetón (arriba izq.) y ventanales
def vidriera():
    N = 1024; s = cairo.ImageSurface(cairo.FORMAT_ARGB32, N, N); c = cairo.Context(s); c.set_source_rgb(.02, .02, .03); c.paint()
    r = np.random.default_rng(12)
    joya = [(.05, .16, .75), (.80, .05, .08), (.98, .70, .10), (.05, .50, .28), (.40, .08, .60), (.10, .45, .90), (.95, .92, .80), (.90, .35, .05)]
    def pol(ps, col, lw=3.0):
        c.move_to(*ps[0]); [c.line_to(*p) for p in ps[1:]]; c.close_path(); c.set_source_rgb(*[min(1, v * r.uniform(.8, 1.25)) for v in col]); c.fill_preserve(); c.set_source_rgb(.02, .02, .025); c.set_line_width(lw); c.stroke()
    def sector(cx, cy, r0, r1, a0, a1, col, lw=3.0):
        n = 5; ps = [(cx + math.cos(a0 + (a1 - a0) * k / n) * r1, cy + math.sin(a0 + (a1 - a0) * k / n) * r1) for k in range(n + 1)] + [(cx + math.cos(a1 - (a1 - a0) * k / n) * r0, cy + math.sin(a1 - (a1 - a0) * k / n) * r0) for k in range(n + 1)]
        pol(ps, col, lw)
    def disco(x, y, q, col, lw=3.0):
        c.arc(x, y, q, 0, 7); c.set_source_rgb(*col); c.fill_preserve(); c.set_source_rgb(.02, .02, .025); c.set_line_width(lw); c.stroke()
    # rosetón 512 × 512
    cx = cy = 256
    for k in range(48): sector(cx, cy, 196, 250, k * math.tau / 48, (k + 1) * math.tau / 48, joya[[0, 1, 5, 4][k % 4]])
    for k in range(24):
        a = (k + .5) * math.tau / 24; disco(cx + math.cos(a) * 222, cy + math.sin(a) * 222, 20, joya[2 if k % 2 else 1]); disco(cx + math.cos(a) * 222, cy + math.sin(a) * 222, 8, joya[6], 2)
    for k in range(12):
        a0, a1 = k * math.tau / 12, (k + 1) * math.tau / 12; am = (a0 + a1) / 2
        for q in range(4): sector(cx, cy, 76 + q * 29, 105 + q * 29, a0 + .04, am, joya[[0, 5, 1, 0][(q + k) % 4]]); sector(cx, cy, 76 + q * 29, 105 + q * 29, am, a1 - .04, joya[[5, 0, 4, 1][(q + k) % 4]])
        disco(cx + math.cos(am) * 165, cy + math.sin(am) * 165, 24, joya[2]); disco(cx + math.cos(am) * 165, cy + math.sin(am) * 165, 13, joya[1])
        disco(cx + math.cos(am) * 116, cy + math.sin(am) * 116, 13, joya[3])
    for k in range(12): sector(cx, cy, 30, 72, k * math.tau / 12, (k + 1) * math.tau / 12, joya[1 if k % 2 else 2])
    disco(cx, cy, 34, joya[0]); disco(cx, cy, 20, joya[6]); disco(cx, cy, 9, joya[1])
    c.set_source_rgb(.02, .02, .025); c.set_line_width(9)
    for k in range(12): c.move_to(cx + math.cos(k * math.tau / 12) * 34, cy + math.sin(k * math.tau / 12) * 34); c.line_to(cx + math.cos(k * math.tau / 12) * 252, cy + math.sin(k * math.tau / 12) * 252)
    c.stroke(); [(c.arc(cx, cy, q, 0, 7), c.stroke()) for q in (74, 194, 252)]
    # cuatro ventanales de 128 × 512 (derecha) y cuatro (abajo): figura con aureola, cenefa y dosel
    def ventanal(x0, y0, w, h, base, manto):
        for j in range(int(h / 32)):
            for i in range(4):
                x, y = x0 + i * w / 4, y0 + j * 32
                if i in (0, 3):
                    pol([(x, y), (x + w / 4, y), (x + w / 4, y + 16), (x, y + 16)], joya[(j * 2 + i) % 3]); pol([(x, y + 16), (x + w / 4, y + 16), (x + w / 4, y + 32), (x, y + 32)], joya[[5, 1, 2, 0][(j + i) % 4]])
                else:
                    pol([(x, y), (x + w / 4, y), (x, y + 32)], base); pol([(x + w / 4, y), (x + w / 4, y + 32), (x, y + 32)], [v * .75 for v in base])
        mx = x0 + w / 2
        for k in range(3):
            yb = y0 + h * (.30 + .32 * k); e = 1.0
            disco(mx, yb - 34, 25, joya[2]); pol([(mx - 13, yb - 18), (mx + 13, yb - 18), (mx + 30, yb + 62), (mx - 30, yb + 62)], manto if k % 2 == 0 else joya[(k * 3 + 1) % 8])
            pol([(mx - 6, yb - 18), (mx + 6, yb - 18), (mx + 11, yb + 62), (mx - 11, yb + 62)], joya[6]); disco(mx, yb - 32, 13, (.93, .76, .60)); disco(mx - 24, yb + 14, 7, (.93, .76, .6)); disco(mx + 24, yb + 14, 7, joya[2])
        c.set_source_rgb(.02, .02, .025); c.set_line_width(7); c.rectangle(x0, y0, w, h); c.stroke()
        for f in (.2, .52, .84): c.move_to(x0, y0 + h * f); c.line_to(x0 + w, y0 + h * f); c.stroke()
    for k in range(4): ventanal(512 + k * 128, 0, 128, 512, joya[[0, 1, 5, 4][k]], joya[[1, 0, 3, 2][k]])
    for k in range(8): ventanal(k * 128, 512, 128, 512, joya[[5, 0, 4, 0, 1, 5, 3, 0][k]], joya[[1, 3, 2, 1, 0, 7, 1, 2][k]])
    a = np.ndarray((N, N, 4), np.uint8, s.get_data())[..., 2::-1].astype(np.float32) / 255
    n = ruido(N, N, 24, 4, 5)[..., None]
    guarda('c_vidriera', a * (.7 + .6 * n) + gaussian_filter(a, (5, 5, 0)) * .12)


# ------------------------------------------------------------------ oro labrado: 4 × 4 m (roleos)
def oro():
    N = 512; y, x = np.mgrid[0:N, 0:N] / N; alt = np.zeros((N, N))
    for sx in (0, 1):
        for cx, cy, g in ((.25, .25, 1), (.75, .75, 1), (.75, .25, -1), (.25, .75, -1)):
            dx = (x - cx + .5) % 1 - .5; dy = (y - cy + .5) % 1 - .5; r = np.hypot(dx, dy); a = np.arctan2(dy, dx) * g
            esp = np.abs(((r / .042 - a / math.tau) % 1) - .5) * 2
            alt = np.maximum(alt, np.where(r < .2, np.clip(1 - esp * 1.7, 0, 1) ** .6, 0)); alt = np.maximum(alt, np.clip(1 - (r / .035) ** 2, 0, 1))
            pet = np.clip(1 - np.abs(np.hypot(dx, dy) - .215) / .02, 0, 1) * (.5 + .5 * np.cos(a * 12)); alt = np.maximum(alt, pet)
    for ax in (x, y): alt = np.maximum(alt, np.clip(1 - np.abs((ax * 2 + .5) % 1 - .5) / .025, 0, 1))
    luz = sombrea(gaussian_filter(alt, 1.4, mode='wrap'), 5.0); n = ruido(N, N, 6, 5, 2)
    c = np.array([.86, .62, .22]) * (.42 + .62 * luz)[..., None] * (.78 + .4 * n)[..., None]
    guarda('c_oro', c + np.clip(luz - 1.25, 0, 1)[..., None] * np.array([1, .9, .6]) * .9)


# ------------------------------------------------------------------ cielo pintado de las bóvedas: azul noche con estrellas de oro, 4 × 4 m
def boveda():
    N = 512; s = cairo.ImageSurface(cairo.FORMAT_ARGB32, N, N); c = cairo.Context(s); c.set_source_rgb(.10, .17, .42); c.paint()
    for i in range(6):
        for j in range(6):
            x, y = (i + .5 + (.5 if j % 2 else 0)) * N / 6, (j + .5) * N / 6
            for ox in (0, -N):
                for k in range(16):
                    a = k * math.pi / 8; q = 17 if k % 2 == 0 else 6; (c.move_to if k == 0 else c.line_to)(x + ox + math.sin(a) * q, y - math.cos(a) * q)
                c.close_path(); c.set_source_rgb(.95, .74, .30); c.fill()
    a = np.ndarray((N, N, 4), np.uint8, s.get_data())[..., 2::-1].astype(np.float32) / 255
    guarda('c_boveda', a * (.72 + .5 * ruido(N, N, 5, 5, 6))[..., None])


# ------------------------------------------------------------------ lava: costras oscuras y grietas al rojo, 24 × 24 m
def lava():
    N = 512; r = np.random.default_rng(5); p = r.random((60, 2)); pp = np.concatenate([p + [a, b] for a in (-1, 0, 1) for b in (-1, 0, 1)])
    y, x = np.mgrid[0:N, 0:N] / N; wx = (ruido(N, N, 6, 4, 1) - .5) * .13; wy = (ruido(N, N, 6, 4, 31) - .5) * .13
    d, i = cKDTree(pp).query(np.dstack([(x + wx), (y + wy)]).reshape(-1, 2), k=2); b = (d[:, 1] - d[:, 0]).reshape(N, N) * 8
    g = np.clip(1 - b / .55, 0, 1) ** 1.6; n = ruido(N, N, 9, 5, 8); cal = np.clip(g + np.clip(n - .55, 0, 1) * 1.3, 0, 1)
    c = np.stack([np.clip(cal * 2.4, 0, 1), np.clip(cal * 1.55 - .22, 0, 1) ** 1.2, np.clip(cal * 1.2 - .75, 0, 1)], 2)
    guarda('c_lava', c + np.array([.13, .035, .02]) * (.5 + n)[..., None])


# ------------------------------------------------------------------ fachadas: atlas de 4 × 5 módulos (cada uno 4 × 3,2 m)
def casas():
    W, H = 512, 409; A = np.zeros((2048, 2048, 3), np.float32)
    enl = foto('enlucido', 1024, 1024, True); enl = enl / gaussian_filter(enl, (60, 60, 0), mode='wrap'); enl = 1 + (gaussian_filter(enl, (1.2, 1.2, 0), mode='wrap') - 1) * .42
    mad = foto('madera', 1024, 1024); mad = mad / mad.mean() ; lad = ladrillo()
    pied = hiladas(1024, 9, 1.7, .22, 4.0, 33, [.78, .72, .60], .14); pmur = hiladas(1024, 21, 1.75, .2, 3.2, 44, [.80, .74, .62], .15); r = np.random.default_rng(9)
    def lienzo(): s = cairo.ImageSurface(cairo.FORMAT_ARGB32, W, H); return s, cairo.Context(s)
    def masc(f):
        s, c = lienzo(); c.set_source_rgba(1, 1, 1, 1); f(c); c.fill(); return np.ndarray((H, W, 4), np.uint8, s.get_data())[..., 3].astype(np.float32) / 255
    def arco(c, x, y0, w, y1, tipo):           # hueco de x..x+w, de y0 (arriba) a y1 (abajo)
        if tipo == 'r': c.rectangle(x, y0, w, y1 - y0)
        elif tipo == 'm': c.move_to(x, y1); c.line_to(x, y0 + w / 2); c.arc(x + w / 2, y0 + w / 2, w / 2, math.pi, 0); c.line_to(x + w, y1); c.close_path()
        else:
            q = w * 1.0; ys = y0 + w * .87; c.move_to(x, y1); c.line_to(x, ys); c.arc(x + q, ys, q, math.pi, math.pi * 4 / 3); c.arc(x, ys, q, -math.pi / 3, 0); c.line_to(x + w, y1); c.close_path()
    def pone(im, m, tex, esq=(0, 0), k=1.0):
        tex = np.asarray(tex, np.float32); t = np.roll(tex, esq, (0, 1))[:H, :W] if tex.ndim == 3 else np.broadcast_to(np.array(tex), (H, W, 3)); return im * (1 - m[..., None]) + t * k * m[..., None]
    def relieve(im, m, prof, saca=False):      # sombra interior (hueco) o exterior (saliente)
        if saca:
            s = np.clip(gaussian_filter(np.roll(m, (7, 5), (0, 1)), 4) - m, 0, 1); return im * (1 - .55 * s[..., None])
        s = np.clip(m - gaussian_filter(np.roll(m, (prof, prof // 2), (0, 1)), prof * .35), 0, 1); return im * (1 - .72 * s[..., None])
    def marco(im, x, y0, w, y1, tipo, g=15, col=(.80, .74, .63)):
        f = masc(lambda c: arco(c, x - g, y0 - g, w + 2 * g, y1 + (g if y1 < H - 5 else 0), tipo)); im = relieve(im, f, 0, True)
        return pone(im, f, pied * np.array(col) / .7, (r.integers(900), r.integers(900)), .98)
    def ventana(im, x, y0, w, y1, tipo='r', hojas='abiertas', col=(.34, .42, .33), alf=True):
        im = marco(im, x, y0, w, y1, tipo); m = masc(lambda c: arco(c, x, y0, w, y1, tipo)); im = pone(im, m, (.085, .075, .07))
        # cristales emplomados con algo de cielo
        g = np.clip((np.mgrid[0:H, 0:W][0] - y0) / max(1, y1 - y0), 0, 1); cie = np.stack([.20 - .1 * g, .22 - .1 * g, .25 - .1 * g], 2); im = pone(im, m * .8, cie)
        def rejas(c):
            c.set_line_width(4)
            c.move_to(x + w / 2, y0); c.line_to(x + w / 2, y1); c.stroke(); c.set_line_width(2.4)
            for q in range(1, 4): c.move_to(x, y0 + (y1 - y0) * q / 4); c.line_to(x + w, y0 + (y1 - y0) * q / 4); c.stroke()
        im = pone(im, masc(rejas) * m, (.22, .15, .10)); im = relieve(im, m, 15)
        if hojas == 'abiertas':
            for lx in (x - w * .52 - 5, x + w + 5):
                h = masc(lambda c: c.rectangle(lx, y0 - 2, w * .52, y1 - y0 + 4)); im = relieve(im, h, 0, True); im = pone(im, h, mad * np.array(col), (r.integers(900), r.integers(900)))
                def lamas(c):
                    c.set_line_width(2.2)
                    for q in np.arange(y0 + 10, y1 - 4, 9): c.move_to(lx + 7, q); c.line_to(lx + w * .52 - 7, q); c.stroke()
                im = im * (1 - .45 * masc(lamas)[..., None])
        elif hojas == 'cerradas':
            im = pone(im, m, mad * np.array(col), (r.integers(900), r.integers(900))); im = im * (1 - .7 * masc(lambda c: c.rectangle(x + w / 2 - 2, y0, 4, y1 - y0))[..., None]); im = relieve(im, m, 7)
            im = im * (1 - .35 * masc(lambda c: [c.rectangle(x + 5, q, w - 10, 2.2) for q in np.arange(y0 + 10, y1, 10)] and c.fill())[..., None])
        if alf:
            a = masc(lambda c: c.rectangle(x - 22, y1 + 6, w + 44, 15)); im = relieve(im, a, 0, True); im = pone(im, a, pied * np.array([.86, .8, .68]) / .7, (5, 60))
        return im
    def puerta(im, x, y0, w, tipo='m', col=(.42, .27, .16)):
        im = marco(im, x, y0, w, H, tipo, 24); m = masc(lambda c: arco(c, x, y0, w, H, tipo)); im = pone(im, m, np.rot90(mad)[:1024, :1024] * np.array(col), (r.integers(900), r.integers(900)))
        def tablas(c):
            c.set_line_width(2.5); [(c.move_to(q, y0), c.line_to(q, H), c.stroke()) for q in np.arange(x + 14, x + w, 17)]
        im = im * (1 - .5 * (masc(tablas) * m)[..., None]); im = im * (1 - .85 * (masc(lambda c: c.rectangle(x + w / 2 - 2.2, y0, 4.4, H)) * m)[..., None])
        h = masc(lambda c: [c.rectangle(x + 4, q, w - 8, 10) for q in (y0 + w * .55, H - 62)] and c.fill()) * m; im = pone(im, h, (.10, .09, .09))
        def clavos(c): [(c.arc(a, b, 3.2, 0, 7), c.fill()) for a in np.arange(x + 14, x + w - 6, 22) for b in (y0 + w * .55 + 5, H - 57)]
        im = pone(im, masc(clavos) * m, (.42, .38, .32)); return relieve(im, m, 17)
    def estuco(seed, zocalo=0):
        n = ruido(H, W, 3, 6, seed); g = ruido(H, W, 10, 4, seed + 3); q = r.integers(500); b = np.repeat(enl[q:q + H, q:q + W], 3, 2) * .82
        im = b * (.80 + .36 * n)[..., None]; y = np.mgrid[0:H, 0:W][0] / H
        ch = ruido(H, W, 5, 3, seed + 8) ; des = np.clip((ch - .745) * 16, 0, 1); im = relieve(im, des, 6); im = pone(im, des, pmur * [.95, .86, .74], (30 * seed % 700, 50 * seed % 700))     # desconchones con la piedra a la vista
        if zocalo: im *= (1 - .38 * np.clip((y - .72) * 3.2 + (g - .5) * .6, 0, 1))[..., None]
        ver = zoom(np.random.default_rng(seed).random((1, 40)), (H, W / 40), order=1)[:H, :W]; im *= (1 - .16 * np.clip(ver - .5, 0, 1) * 2 * (1 - y))[..., None]
        return im
    def piedra(seed): q = r.integers(600, size=2); return np.roll(pmur, tuple(q), (0, 1))[:H, :W].copy()
    def tapial(seed, tipo):
        im = estuco(seed) * [1.06, 1.02, .93]; g = 26
        def vigas(c):
            c.rectangle(0, 0, W, g); c.rectangle(0, H - g, W, g); c.rectangle(0, 0, g * .7, H); c.rectangle(W - g * .7, 0, g * .7, H); c.fill(); c.set_line_width(g * .8)
            if tipo == 'x': [(c.move_to(a, H - g), c.line_to(b, g), c.stroke()) for a, b in ((8, 128), (128, 8), (W - 8, W - 128), (W - 128, W - 8))]; c.rectangle(130, 0, g * .8, H); c.rectangle(W - 130 - g * .8, 0, g * .8, H); c.fill()
            if tipo == 'd': c.move_to(10, H - g); c.line_to(150, g); c.move_to(W - 10, H - g); c.line_to(W - 150, g); c.stroke()
            if tipo == 'p': [c.rectangle(a, 0, g * .8, H) for a in (118, 246, 374)]; c.rectangle(0, H * .48, W, g * .8); c.fill()
            if tipo == '2': c.rectangle(W / 2 - 10, 0, 21, H); c.fill()
        m = masc(vigas); im = relieve(im, m, 0, True); return pone(im, m, mad * np.array([.36, .25, .17]), (r.integers(900), r.integers(900)))
    mods = []
    b = estuco(1, 1); b = puerta(b, 86, 128, 148); mods.append(ventana(b, 352, 170, 84, 280, 'r', 'cerradas', (.36, .24, .15), True))
    b = piedra(2); m = masc(lambda c: arco(c, 62, 70, 388, H, 'm')); b = marco(b, 62, 70, 388, H, 'm', 30, (.86, .79, .66)); b = pone(b, m, (.05, .042, .038))
    con = masc(lambda c: c.rectangle(62, 296, 388, 113)) * m; b = pone(b, con, mad * [.44, .30, .19], (40, 80)); b = im = relieve(b, m, 26)
    tol = masc(lambda c: c.rectangle(92, 240, 328, 20)) * m; mods.append(pone(b, tol, mad * [.38, .25, .16], (300, 10)))
    b = estuco(3, 1); b = ventana(b, 74, 190, 78, 292, 'r', 'no'); b = ventana(b, 214, 170, 86, 300, 'm', 'no'); mods.append(ventana(b, 366, 190, 78, 292, 'r', 'cerradas', (.25, .33, .36)))
    b = piedra(4); mods.append(puerta(b, 116, 66, 280, 'm', (.36, .23, .14)))
    b = estuco(5); mods.append(ventana(b, 206, 104, 100, 300, 'r', 'abiertas', (.24, .36, .30)))
    b = estuco(6); b = ventana(b, 150, 96, 86, 300, 'm', 'no', alf=False); b = ventana(b, 276, 96, 86, 300, 'm', 'no', alf=False); a = masc(lambda c: c.rectangle(118, 306, 276, 17)); b = relieve(b, a, 0, True); mods.append(pone(b, a, pied * .98, (9, 9)))
    b = estuco(7); b = ventana(b, 196, 130, 120, 286, 'r', 'cerradas', (.45, .29, .18)); mods.append(b)
    mods.append(estuco(8))
    mods.append(ventana(tapial(9, 'x'), 204, 112, 104, 272, 'r', 'no', alf=False)); mods.append(ventana(tapial(10, 'd'), 196, 108, 120, 290, 'r', 'abiertas', (.38, .20, .15), False))
    mods.append(tapial(11, 'p')); b = tapial(12, '2'); b = ventana(b, 84, 112, 104, 280, 'r', 'no', alf=False); mods.append(ventana(b, 324, 112, 104, 280, 'r', 'no', alf=False))
    b = piedra(13); mods.append(ventana(b, 200, 76, 112, 306, 'o', 'no')); mods.append(piedra(14)); b = piedra(15); mods.append(ventana(b, 232, 140, 48, 270, 'm', 'no', alf=False)); b = piedra(16); mods.append(puerta(b, 156, 90, 200, 'o', (.34, .20, .13)))
    b = estuco(17); b = ventana(b, 100, 96, 92, 310, 'm', 'no'); b = ventana(b, 320, 96, 92, 310, 'm', 'no'); e = masc(lambda c: (c.move_to(226, 120), c.line_to(286, 120), c.line_to(286, 170), c.curve_to(286, 205, 262, 214, 256, 220), c.curve_to(250, 214, 226, 205, 226, 170), c.close_path())); b = relieve(b, e, 0, True); b = pone(b, e, (.62, .16, .12)); mods.append(pone(b, masc(lambda c: (c.rectangle(251, 120, 10, 92), c.rectangle(226, 150, 60, 10))) * e, (.86, .68, .28)))
    lb = np.tile(lad, (1, 1, 1)); L = np.tile(lad, (2, 2, 1))[:H, :W].copy(); mods.append(ventana(L, 196, 80, 120, 300, 'o', 'no')); mods.append(np.tile(lad, (2, 2, 1))[:H, :W].copy())
    b = np.tile(lad, (2, 2, 1))[:H, :W].copy(); b = ventana(b, 60, 110, 84, 290, 'm', 'no'); b = ventana(b, 214, 110, 84, 290, 'm', 'no'); mods.append(ventana(b, 368, 110, 84, 290, 'm', 'no'))
    for i, m in enumerate(mods[:20]):
        y, x = (i // 4) * 409, (i % 4) * 512; A[y:y + H, x:x + W] = m
    guarda('c_casas', A)


TODAS = dict(teja=teja, adoquin=adoquin, muralla=muralla, sillar=sillar, marmol=marmol, vidriera=vidriera, oro=oro, boveda=boveda, lava=lava, casas=casas)
if __name__ == '__main__':
    for n in (sys.argv[1:] or TODAS): TODAS[n]()
