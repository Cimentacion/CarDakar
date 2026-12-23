#!/usr/bin/env python3
"""Texturas de la torre en ruinas: sillares y mampostería blancos y gastados, piedra roja, enlosado roto, azulejo desconchado, cenefa y mosaico → texturas/t_*.png"""
import os, sys, math, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)) + '/../ciudad'); from texturas import ruido, foto, guarda, sombrea, gaussian_filter, hiladas, T
import cairocffi as cairo
r = np.random.default_rng(6)
def mugre(c, k=.3, seed=3):
    N = c.shape[0]; n = ruido(N, N, 3, 5, seed); m = np.clip((n - .50) * 3, 0, 1)[..., None]; ch = np.clip((ruido(N, N, 5, 5, seed + 4) - .60) * 5, 0, 1)[..., None]; return c * (1 - m * k * .5) * (1 - ch * k * np.array((.5, .62, .8)))
def lienzo(N, f):
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, N, N); c = cairo.Context(s); c.scale(N, N); f(c); return np.ndarray((N, N, 4), np.uint8, s.get_data())[:, :, 2::-1].astype(np.float32) / 255
def baldosas(N, n, junta, seed, rot=.03):
    """Rejilla de baldosas: relieve con canto redondeado, tono de cada una y máscara de las que faltan"""
    q = np.random.default_rng(seed); y, x = (np.mgrid[0:N, 0:N] + .5) / N * n; i, j = y.astype(int) % n, x.astype(int) % n; d = np.minimum(np.minimum(x % 1, 1 - x % 1), np.minimum(y % 1, 1 - y % 1)) * N / n; b = np.clip((d - junta) / 3.0, 0, 1); t = q.random((n, n))[i, j]; f = (q.random((n, n)) < rot)[i, j]; inc = (q.random((n, n)) - .5)[i, j] * (x % 1 - .5) + (q.random((n, n)) - .5)[i, j] * (y % 1 - .5); return b, t, f, inc
def azulejo():
    N = 1024; n = 8; b, t, f, inc = baldosas(N, n, 2.2, 11, .10); g = ruido(N, N, 6, 5, 3); f = f | (ruido(N, N, 4, 4, 91) > .635) & (ruido(N, N, 16, 3, 92) > .36)
    def dib(c):
        for i in range(n):
            for j in range(n):
                if (i % 4 == 1 and j % 4 == 1) or (i % 4 == 3 and j % 4 == 3):
                    c.save(); c.translate((j + .5) / n, (i + .5) / n); c.scale(.5 / n, .5 / n); c.set_source_rgb(.66, .13, .10)
                    for k in range(8): a = k * math.pi / 4; c.move_to(0, 0); c.line_to(.34 * math.cos(a - .39), .34 * math.sin(a - .39)); c.line_to(.82 * math.cos(a), .82 * math.sin(a)); c.line_to(.34 * math.cos(a + .39), .34 * math.sin(a + .39)); c.close_path(); c.fill()
                    c.set_source_rgb(.95, .93, .88); c.arc(0, 0, .20, 0, 7); c.fill(); c.set_source_rgb(.66, .13, .10); c.arc(0, 0, .10, 0, 7); c.fill(); c.set_line_width(.06); c.arc(0, 0, .90, 0, 7); c.stroke(); c.restore()
    c0 = np.ones((N, N, 3)) * np.array((.93, .92, .885)); im = lienzo(N, lambda c: (c.set_source_rgb(.93, .92, .885), c.paint(), dib(c))); c = im * (.90 + .13 * t)[..., None] * (1 + .12 * inc)[..., None] * (.93 + .12 * g)[..., None]
    gr = np.clip(1 - np.abs(ruido(N, N, 14, 3, 8) - .5) * 60, 0, 1) * (t > .55); c = c * (1 - .16 * gr[..., None]); al = b * 5 + inc * 10; s = sombrea(gaussian_filter(al, .8, mode='wrap'), .5); c = c * (.55 + .45 * s)[..., None]; mor = np.array((.56, .50, .44)) * (.7 + .5 * ruido(N, N, 30, 3, 5))[..., None]; c = np.where(((b < .35) | f)[..., None], mor, c); br = np.clip((np.roll(np.roll(b, 5, 0), 5, 1) - b) * .5, 0, 1); guarda('t_azulejo', mugre(c + br[..., None] * .07 * ~f[..., None], .5) * .98)
def piedras(N, filas, ancho, irreg, junta, seed):
    """Hiladas de piedras desiguales: distancia al canto, tono y otro azar de cada una (y tapiz entero: se repite)"""
    q = np.random.default_rng(seed); E, T1, T2 = (np.zeros((N, N), np.float32) for _ in range(3)); hs = q.uniform(1 - irreg, 1 + irreg, filas); hs = (hs / hs.sum() * N).round().astype(int); hs[-1] += N - hs.sum(); wy = (ruido(N, N, 9, 4, seed) - .5) * junta * 5; wx = (ruido(N, N, 9, 4, seed + 1) - .5) * junta * 6; yy, xx = np.mgrid[0:N, 0:N].astype(np.float32); Y = (yy + wy) % N; X = xx + wx; y0 = 0
    for f in range(filas):
        fila = (Y >= y0) & (Y < y0 + hs[f]); nb = max(2, int(round(N / (hs[f] * ancho)))); ws = q.uniform(1 - irreg * 1.3, 1 + irreg * 1.3, nb); ws = ws / ws.sum() * N; x0 = q.random() * N
        for b in range(nb): dx = (X - x0) % N; m = fila & (dx < ws[b]); E[m] = np.minimum(np.minimum(dx, ws[b] - dx), np.minimum(Y - y0, y0 + hs[f] - Y))[m]; T1[m] = q.random(); T2[m] = q.random(); x0 = (x0 + ws[b]) % N
        y0 += hs[f]
    return E, T1, T2
def obra(N, filas, ancho, irreg, junta, seed, base, var, rojas=.0, faltan=.05, ocre=.12, fuerza=4.6):
    """Muro de piedra viejo: cantos comidos, piedras que faltan, alguna roja y churretes"""
    E, a, b = piedras(N, filas, ancho, irreg, junta, seed); n = ruido(N, N, 6, 6, seed + 2); n2 = ruido(N, N, 44, 3, seed + 3); e = E - (n2 - .35) * junta * 2.6; al = np.clip(e / (junta * 2.6), 0, 1); al = al * al * (3 - 2 * al); no = b < faltan; alt = gaussian_filter(np.where(no, al * .12 + n2 * .3, al * (.86 + .14 * a)), 1.2, mode='wrap') + n * .42 + n2 * .16
    c = np.ones((N, N, 3)) * np.array(base) * (1 - var / 2 + var * a)[..., None]; oc = (b > 1 - ocre)[..., None]; c = np.where(oc, c * np.array((1.0, .925, .81)), c); gr = ((b > .80 - ocre) & (b < .90 - ocre))[..., None]; c = np.where(gr, c * np.array((.86, .87, .885)), c)
    if rojas: c = np.where(((b > .5) & (b < .5 + rojas))[..., None], np.array((.50, .25, .19)) * (.8 + .4 * a)[..., None], c)
    c = c * (.80 + .34 * n)[..., None]; c = np.where(no[..., None], np.array((.30, .235, .20)) * (.7 + .7 * n2)[..., None], c); j = np.clip(1 - al * 1.25, 0, 1)[..., None]; c = c * (1 - j * .62) + np.array((.34, .28, .235)) * j * .45; s = sombrea(alt, fuerza); c = c * (.42 + .62 * s)[..., None]
    ch = ruido(N, N, 22, 3, seed + 5); ch = np.repeat(ch.reshape(N, -1)[:max(1, N // 8)], 8, 0)[:N] if 0 else gaussian_filter(ch, (46, 1.5), mode='wrap'); ch = np.clip((ch - ch.mean()) / (ch.std() * 2.2), 0, 1)[..., None]; return c * (1 - ch * np.array((.20, .22, .26)))
def sillar(): guarda('t_sillar', mugre(obra(1024, 10, 1.75, .30, 3.6, 71, [.92, .89, .82], .22, rojas=.03, faltan=.045), .38, 72) * 1.08)
def ladrillo(): guarda('t_ladrillo', mugre(obra(1024, 19, 1.8, .34, 2.2, 31, [.95, .90, .81], .24, rojas=.05, faltan=.03, ocre=.14, fuerza=3.4), .34, 17) * 1.12)
def roja(): guarda('t_roja', mugre(obra(1024, 9, 1.7, .28, 3.6, 41, [.50, .205, .155], .40, faltan=.03, ocre=.0), .34, 27) * 1.05)
def losa():
    N = 1024; E, a, b = piedras(N, 5, 1.22, .24, 3.4, 23); n = ruido(N, N, 5, 6, 13); n2 = ruido(N, N, 40, 3, 14); e = E - (n2 - .3) * 8; al = np.clip(e / 9, 0, 1); al = al * al * (3 - 2 * al); gr = np.clip(1 - np.abs(ruido(N, N, 3, 6, 33) - .5) * 80, 0, 1) * (a > .72); no = b < .07
    c = np.array((.86, .83, .77)) * (.84 + .22 * a)[..., None]; c = np.where((b > .93)[..., None], np.array((.47, .23, .175)) * (.85 + .3 * a)[..., None], c) * (.82 + .32 * n)[..., None]; alt = gaussian_filter(np.where(no, n2 * .5, al * (.9 + .1 * a) - gr * .5), 1.1, mode='wrap') + n * .5 + n2 * .10; tie = np.array((.66, .50, .36)) * (.62 + .55 * n2)[..., None]; c = np.where(no[..., None], tie, c); j = np.clip(1 - al, 0, 1)[..., None]; c = c * (1 - j * .75) + np.array((.42, .33, .25)) * j * .6; c = c * (1 - .4 * gr[..., None]); c = c * (.46 + .58 * sombrea(alt, 4.6))[..., None]
    ar = np.clip((ruido(N, N, 3, 5, 77) - .52) * 5, 0, 1)[..., None] * (.55 + .45 * (1 - al))[..., None]; c = c * (1 - ar * .7) + tie * 1.12 * ar * .7; guarda('t_losa', mugre(c, .34, 9) * 1.06)
def escombro():
    """Montón de cascotes: piedras blancas de mil tamaños, algún trozo rojo y tierra entre medias"""
    from scipy.spatial import cKDTree
    N = 1024; q = np.random.default_rng(66); yy, xx = np.mgrid[0:N, 0:N].astype(np.float32); n = ruido(N, N, 5, 5, 61); n2 = ruido(N, N, 46, 3, 62); w = (ruido(N, N, 12, 4, 63) - .5) * 26; alt = n2 * .10; c = np.array((.50, .40, .31)) * (.55 + .6 * n2)[..., None]
    for num, r0, h in ((2200, 13, .30), (620, 26, .5), (150, 52, .8)):
        P = q.random((num, 2)) * N; k = cKDTree(P, boxsize=N); d, i = k.query(np.stack([(yy + w) % N, (xx - w) % N], -1).reshape(-1, 2), 2, workers=-1); d1, d2, i = d[:, 0].reshape(N, N), d[:, 1].reshape(N, N), i[:, 0].reshape(N, N); a, b, g = q.random(num)[i], q.random(num)[i], q.random((num, 2))[i] - .5; e = np.minimum((d2 - d1) / 2, r0 * (.7 + .5 * a) - d1); m = (e > 0) & (b < .74); al = np.clip(e / (r0 * .22), 0, 1); y0, x0 = P[i][..., 0], P[i][..., 1]; inc = (((yy - y0 + N / 2) % N - N / 2) * g[..., 0] + ((xx - x0 + N / 2) % N - N / 2) * g[..., 1]) / r0; t = h * (.55 + .45 * al + inc * .5); m &= t > alt - .06
        col = np.where((b < .11)[..., None], np.array((.50, .22, .165)), np.where((b > .60)[..., None], np.array((.80, .70, .57)), np.array((.86, .83, .765)))) * (.70 + .36 * a)[..., None] * (.5 + .5 * al)[..., None]; c = np.where(m[..., None], col, c * .93); alt = np.where(m, t, alt)
    c = c * (.80 + .36 * n)[..., None] * (.40 + .64 * sombrea(gaussian_filter(alt, 1.0, mode='wrap') + n2 * .05, 9.0))[..., None]; guarda('t_escombro', mugre(c, .3, 64) * 1.12)
def cenefa():
    """Franja: abajo y arriba piedra roja, en medio azulejo con estrellas entrelazadas (1 repetición = 4 m × 2 m útiles)"""
    N = 512
    def d(c):
        c.set_source_rgb(.93, .915, .87); c.paint(); R = (.63, .14, .10)
        for y0, h in ((0, .10), (.90, .10)): c.set_source_rgb(*R); c.rectangle(0, y0, 1, h); c.fill()
        c.set_source_rgb(.20, .16, .16)
        for y0 in (.12, .865): c.rectangle(0, y0, 1, .015); c.fill()
        for k in range(-1, 5):
            c.save(); c.translate(k / 4 + .125, .5); c.set_source_rgb(*R); c.set_line_width(.022)
            for g in (0, math.pi / 4): c.save(); c.rotate(g); c.rectangle(-.095, -.095, .19, .19); c.stroke(); c.restore()
            c.arc(0, 0, .035, 0, 7); c.fill(); c.restore(); c.set_source_rgb(.22, .17, .17); c.set_line_width(.014)
            for s in (-1, 1): c.move_to(k / 4 + .125, .5 + s * .30); c.curve_to(k / 4 + .19, .5 + s * .34, k / 4 + .19, .5 + s * .10, k / 4 + .25, .5 + s * .02); c.curve_to(k / 4 + .31, .5 + s * .10, k / 4 + .31, .5 + s * .34, k / 4 + .375, .5 + s * .30); c.stroke()
    im = lienzo(N, d); b, t, f, inc = baldosas(N, 8, 1.2, 51, 0); im = im * (.90 + .12 * t)[..., None] * (.62 + .38 * b)[..., None]; fa = ruido(N, N, 5, 5, 95) > .60; im = np.where(fa[..., None], np.array((.60, .53, .46)) * (.6 + .6 * ruido(N, N, 30, 3, 96))[..., None], im); guarda('t_cenefa', mugre(im, .5, 37))
def mosaico():
    N = 2048; R = (.62, .14, .10); W = (.93, .91, .86); K = (.17, .14, .15)
    def d(c):
        c.set_source_rgb(*W); c.paint(); c.translate(.5, .5)
        def anillo(r0, r1, col): c.set_source_rgb(*col); c.set_line_width(r1 - r0); c.arc(0, 0, (r0 + r1) / 2, 0, 7); c.stroke()
        def puntas(n, r0, r1, a, col, g=0):
            c.set_source_rgb(*col)
            for k in range(n): t = k * math.tau / n + g; c.move_to(r0 * math.cos(t - a), r0 * math.sin(t - a)); c.line_to(r1 * math.cos(t), r1 * math.sin(t)); c.line_to(r0 * math.cos(t + a), r0 * math.sin(t + a)); c.line_to(r0 * .8 * math.cos(t), r0 * .8 * math.sin(t)); c.close_path(); c.fill()
        anillo(.468, .50, R); anillo(.452, .460, K); puntas(48, .395, .445, .055, R); anillo(.380, .390, K); puntas(16, .20, .375, .15, R); puntas(16, .20, .36, .13, K, math.pi / 16); puntas(16, .20, .30, .10, W, math.pi / 16); anillo(.185, .205, R); puntas(12, .10, .18, .20, K); anillo(.0, .10, R)
    im = lienzo(N, d); y, x = (np.mgrid[0:N, 0:N] + .5) / N - .5; q = np.hypot(x, y); an = np.arctan2(y, x); fr = q * 64; k = np.floor(fr); m = np.maximum(6, np.round(k * 6.283)); w = (an / math.tau + .5) * m; dd = np.minimum(np.minimum(fr % 1, 1 - fr % 1), np.minimum(w % 1, 1 - w % 1)); t = np.random.default_rng(5).random((80, 512))[np.clip(k, 0, 79).astype(int), np.floor(w).astype(int) % 512]; im = im * (.84 + .2 * t)[..., None] * np.clip(.45 + dd * 6, .45, 1)[..., None]; im = im * .72 + im.mean(-1, keepdims=True) * .20; fa = np.clip((ruido(N, N, 9, 6, 98) - .53) * 22, 0, 1)[..., None]; mo = np.array((.60, .49, .39)) * (.62 + .55 * ruido(N, N, 90, 3, 97))[..., None]; im = im * (1 - fa) + mo * fa; guarda('t_mosaico', mugre(im, .55, 47))
def bronce():
    """Bronce viejo (sirve también para el hierro, que va teñido): martillado, con churretes y algo de verdín"""
    N = 512; r = np.random.default_rng(8); f = lambda e, sx=1.0: (lambda a: (a - a.min()) / (a.max() - a.min()))(gaussian_filter(r.random((N, N)), (e, e * sx), mode='wrap')); a, b, d = f(26), f(5), f(18, .16); gy, gx = np.gradient(gaussian_filter(r.random((N, N)), 6, mode='wrap')); luz = np.clip((-gx - gy) * 60, -1, 1); k = .80 + .22 * (a - .5) + .16 * (b - .5) + .16 * luz - .35 * np.clip(d - .55, 0, 1); c = k[..., None] * np.array((1.0, .93, .84)); v = np.clip((a * .6 + b * .4) - .56, 0, 1)[..., None] * 3.2; v = np.clip(v, 0, .6); guarda('t_bronce', c * (1 - v) + np.array((.55, .82, .70)) * k[..., None] * v)
def madera():
    """Tablones viejos, grises y tostados, con veta, nudos y clavos"""
    N = 512; r = np.random.default_rng(12); y, x = (np.mgrid[0:N, 0:N] + .5) / N; n = 4; t = y * n; k = t.astype(int) % n; f = lambda sy, sx, s: (lambda a: (a - a.min()) / (a.max() - a.min()))(gaussian_filter(np.random.default_rng(s).random((N, N)), (sy, sx), mode='wrap')); veta = f(1.1, 34, 1); gr = f(4, 60, 2); man = f(22, 22, 3); d = np.minimum(t % 1, 1 - t % 1) * N / n; b = np.clip((d - 1.6) / 2.2, 0, 1); tono = r.uniform(.82, 1.08, n)[k]; c = np.array((.66, .575, .475)) * (1 - man[..., None] * .4) + np.array((.58, .56, .53)) * man[..., None] * .4; v = tono * (.74 + .30 * veta + .22 * gr) * (.42 + .58 * b)
    for _ in range(9): cy, cx = (int(r.integers(n)) + r.uniform(.3, .7)) / n, r.random(); q = np.hypot((y - cy) * 2.6, (np.abs(x - cx) + .5) % 1 - .5) if False else np.hypot((y - cy) * 2.4, np.minimum(np.abs(x - cx), 1 - np.abs(x - cx))); v = v * (1 - .45 * np.exp(-(q / .012) ** 2)) * (1 - .10 * np.cos(q * 420) * np.exp(-(q / .035) ** 2))
    guarda('t_madera', np.ascontiguousarray(np.clip(c * v[..., None] * 1.12, 0, 1).transpose(1, 0, 2)))
def nube():
    h, w = 256, 512; y, x = (np.mgrid[0:h, 0:w] + .5) / np.array([h, w])[:, None, None]; q = np.random.default_rng(12); d = np.zeros((h, w)); al = np.zeros((h, w)); lu = np.zeros((h, w))
    for k in range(90): cx = q.normal(.5, .19); r_ = q.uniform(.03, .11) * (1.25 - 1.3 * abs(cx - .5)); cy = .70 - abs(q.normal(0, .17)) * (1 - 1.5 * abs(cx - .5)); u = np.hypot((x - cx) * 2, y - cy) / (r_ * 1.9); b = np.clip(1 - u, 0, 1) ** .8; lu = np.maximum(lu * (b < .5) + 0, np.where(b > .0, .80 + .28 * np.clip((cy - y) / r_ * .5 + .5, 0, 1), lu)) if 0 else np.where(b > .25, .78 + .24 * np.clip((cy - y) / r_ * .45 + .5, 0, 1), lu); al = 1 - (1 - al) * (1 - np.clip(b * 1.5, 0, 1))
    n = ruido(h, w, 6, 5, 9); al = np.clip(al * 1.3 - .25 + (n - .5) * .5, 0, 1) * np.clip((.86 - y) / .16, 0, 1) * np.clip(np.minimum(x, 1 - x) / .08, 0, 1); lu = gaussian_filter(np.where(lu > 0, lu, .86), 3); c = np.stack([lu, lu * .985, lu * .98], -1); guarda('t_nube', np.dstack([c, al]))
if __name__ == '__main__': [globals()[k]() for k in (sys.argv[1:] or ['azulejo', 'losa', 'sillar', 'ladrillo', 'roja', 'escombro', 'cenefa', 'mosaico', 'nube'])]
