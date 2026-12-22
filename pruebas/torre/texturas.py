#!/usr/bin/env python3
"""Texturas de la torre: azulejo blanco, ladrillo claro, piedra roja, losas con taco rojo, cenefa y mosaico → texturas/t_*.png"""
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
    N = 1024; n = 8; b, t, f, inc = baldosas(N, n, 2.2, 11, .035); g = ruido(N, N, 6, 5, 3)
    def dib(c):
        for i in range(n):
            for j in range(n):
                if (i % 4 == 1 and j % 4 == 1) or (i % 4 == 3 and j % 4 == 3):
                    c.save(); c.translate((j + .5) / n, (i + .5) / n); c.scale(.5 / n, .5 / n); c.set_source_rgb(.66, .13, .10)
                    for k in range(8): a = k * math.pi / 4; c.move_to(0, 0); c.line_to(.34 * math.cos(a - .39), .34 * math.sin(a - .39)); c.line_to(.82 * math.cos(a), .82 * math.sin(a)); c.line_to(.34 * math.cos(a + .39), .34 * math.sin(a + .39)); c.close_path(); c.fill()
                    c.set_source_rgb(.95, .93, .88); c.arc(0, 0, .20, 0, 7); c.fill(); c.set_source_rgb(.66, .13, .10); c.arc(0, 0, .10, 0, 7); c.fill(); c.set_line_width(.06); c.arc(0, 0, .90, 0, 7); c.stroke(); c.restore()
    c0 = np.ones((N, N, 3)) * np.array((.93, .92, .885)); im = lienzo(N, lambda c: (c.set_source_rgb(.93, .92, .885), c.paint(), dib(c))); c = im * (.90 + .13 * t)[..., None] * (1 + .12 * inc)[..., None] * (.93 + .12 * g)[..., None]
    gr = np.clip(1 - np.abs(ruido(N, N, 14, 3, 8) - .5) * 60, 0, 1) * (t > .55); c = c * (1 - .16 * gr[..., None]); al = b * 5 + inc * 10; s = sombrea(gaussian_filter(al, .8, mode='wrap'), .5); c = c * (.55 + .45 * s)[..., None]; mor = np.array((.56, .50, .44)) * (.7 + .5 * ruido(N, N, 30, 3, 5))[..., None]; c = np.where(((b < .35) | f)[..., None], mor, c); br = np.clip((np.roll(np.roll(b, 5, 0), 5, 1) - b) * .5, 0, 1); guarda('t_azulejo', mugre(c + br[..., None] * .10, .22) * 1.02)
def losa():
    N = 1024; n = 4; b, t, f, inc = baldosas(N, n, 2.6, 21, 0); g = ruido(N, N, 4, 6, 13); v = np.clip(1 - np.abs(ruido(N, N, 4, 5, 33) - .5) * 34, 0, 1)
    def tacos(c):
        c.set_source_rgb(0, 0, 0); c.paint(); c.set_source_rgb(1, 1, 1)
        for i in range(n + 1):
            for j in range(n + 1): e = .055; c.move_to(j / n - e, i / n); c.line_to(j / n, i / n - e); c.line_to(j / n + e, i / n); c.line_to(j / n, i / n + e); c.close_path(); c.fill()
    k = lienzo(N, tacos)[..., 0]; bk = np.clip(np.abs(gaussian_filter(k, 2, mode='wrap') - .5) * 5, 0, 1); c = np.array((.90, .885, .85)) * (.84 + .16 * t)[..., None] * (.88 + .22 * g)[..., None] * (1 - .13 * v)[..., None]; ro = np.array((.60, .15, .11)) * (.8 + .4 * g)[..., None]; c = c * (1 - k[..., None]) + ro * k[..., None]; b2 = np.where(k > .5, 1, b) * bk; s = sombrea(gaussian_filter(b2 * 5 + inc * 6 * (1 - k), .9, mode='wrap'), .5); c = c * (.5 + .5 * s)[..., None] * (.5 + .5 * b2)[..., None]; guarda('t_losa', mugre(c, .42, 9))
def ladrillo(): guarda('t_ladrillo', mugre(hiladas(1024, 24, 2.7, .07, 2.4, 31, [.90, .87, .81], .13) * 1.06, .34, 17))
def roja(): guarda('t_roja', mugre(hiladas(1024, 9, 1.8, .16, 3.4, 41, [.56, .20, .15], .20), .3, 27))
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
    im = lienzo(N, d); b, t, f, inc = baldosas(N, 8, 1.2, 51, 0); im = im * (.90 + .12 * t)[..., None] * (.62 + .38 * b)[..., None]; guarda('t_cenefa', mugre(im, .25, 37))
def mosaico():
    N = 2048; R = (.62, .14, .10); W = (.93, .91, .86); K = (.17, .14, .15)
    def d(c):
        c.set_source_rgb(*W); c.paint(); c.translate(.5, .5)
        def anillo(r0, r1, col): c.set_source_rgb(*col); c.set_line_width(r1 - r0); c.arc(0, 0, (r0 + r1) / 2, 0, 7); c.stroke()
        def puntas(n, r0, r1, a, col, g=0):
            c.set_source_rgb(*col)
            for k in range(n): t = k * math.tau / n + g; c.move_to(r0 * math.cos(t - a), r0 * math.sin(t - a)); c.line_to(r1 * math.cos(t), r1 * math.sin(t)); c.line_to(r0 * math.cos(t + a), r0 * math.sin(t + a)); c.line_to(r0 * .8 * math.cos(t), r0 * .8 * math.sin(t)); c.close_path(); c.fill()
        anillo(.468, .50, R); anillo(.452, .460, K); puntas(48, .395, .445, .055, R); anillo(.380, .390, K); puntas(16, .20, .375, .15, R); puntas(16, .20, .36, .13, K, math.pi / 16); puntas(16, .20, .30, .10, W, math.pi / 16); anillo(.185, .205, R); puntas(12, .10, .18, .20, K); anillo(.0, .10, R)
    im = lienzo(N, d); y, x = (np.mgrid[0:N, 0:N] + .5) / N - .5; q = np.hypot(x, y); an = np.arctan2(y, x); fr = q * 64; k = np.floor(fr); m = np.maximum(6, np.round(k * 6.283)); w = (an / math.tau + .5) * m; dd = np.minimum(np.minimum(fr % 1, 1 - fr % 1), np.minimum(w % 1, 1 - w % 1)); t = np.random.default_rng(5).random((80, 512))[np.clip(k, 0, 79).astype(int), np.floor(w).astype(int) % 512]; im = im * (.84 + .2 * t)[..., None] * np.clip(.45 + dd * 6, .45, 1)[..., None]; guarda('t_mosaico', mugre(im, .3, 47))
def nube():
    h, w = 256, 512; y, x = (np.mgrid[0:h, 0:w] + .5) / np.array([h, w])[:, None, None]; q = np.random.default_rng(12); d = np.zeros((h, w)); al = np.zeros((h, w)); lu = np.zeros((h, w))
    for k in range(90): cx = q.normal(.5, .19); r_ = q.uniform(.03, .11) * (1.25 - 1.3 * abs(cx - .5)); cy = .70 - abs(q.normal(0, .17)) * (1 - 1.5 * abs(cx - .5)); u = np.hypot((x - cx) * 2, y - cy) / (r_ * 1.9); b = np.clip(1 - u, 0, 1) ** .8; lu = np.maximum(lu * (b < .5) + 0, np.where(b > .0, .80 + .28 * np.clip((cy - y) / r_ * .5 + .5, 0, 1), lu)) if 0 else np.where(b > .25, .78 + .24 * np.clip((cy - y) / r_ * .45 + .5, 0, 1), lu); al = 1 - (1 - al) * (1 - np.clip(b * 1.5, 0, 1))
    n = ruido(h, w, 6, 5, 9); al = np.clip(al * 1.3 - .25 + (n - .5) * .5, 0, 1) * np.clip((.86 - y) / .16, 0, 1) * np.clip(np.minimum(x, 1 - x) / .08, 0, 1); lu = gaussian_filter(np.where(lu > 0, lu, .86), 3); c = np.stack([lu, lu * .985, lu * .98], -1); guarda('t_nube', np.dstack([c, al]))
if __name__ == '__main__': [globals()[k]() for k in (sys.argv[1:] or ['azulejo', 'losa', 'ladrillo', 'roja', 'cenefa', 'mosaico', 'nube'])]
