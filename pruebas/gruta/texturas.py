#!/usr/bin/env python3
"""Texturas de la gruta: roca húmeda, suelo, ágata, agua con cáusticas y cascada → texturas/g_*.png"""
import os, sys, math, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)) + '/../ciudad'); from texturas import ruido, foto, guarda, sombrea, gaussian_filter, cKDTree, T
r = np.random.default_rng(3)
def celdas(n, tam, pot=1.0):
    """Distancia a la frontera entre celdas de Voronoi, sin costura"""
    p = r.random((n, 2)) * tam; P = np.concatenate([p + (i * tam, j * tam) for i in (-1, 0, 1) for j in (-1, 0, 1)]); y, x = np.mgrid[0:tam, 0:tam]; d, i = cKDTree(P).query(np.stack([y.ravel(), x.ravel()], 1), k=2); return (d[:, 1] - d[:, 0]).reshape(tam, tam), (i[:, 0] % n).reshape(tam, tam)
def roca():
    N = 1024; a = foto('roca', N, N, True)[..., 0]; b = foto('pared', N, N, True)[..., 0]; b = np.roll(b, 300, 1); a = (a - gaussian_filter(a, 90, mode='wrap')) / a.std(); b = (b - gaussian_filter(b, 90, mode='wrap')) / b.std(); d, i = celdas(26, N); g = np.clip(d / 5, 0, 1); n = ruido(N, N, 3, 5, 4); n2 = ruido(N, N, 9, 4, 8)
    v = .56 + .10 * a + .075 * b + .16 * (n - .5); v = v * (.72 + .28 * g) + .05 * (n2 - .5); c = np.stack([v * (.93 + .16 * (n2 - .5)), v * (.94 - .05 * (n - .5)), v * (1.06 + .12 * (n - .5))], -1); br = np.clip((ruido(N, N, 6, 5, 21) - .64) * 6, 0, 1)[..., None]; c = c * (1 - br * .5) + np.array((.62, .74, .82)) * br * .5; guarda('g_roca', c)
def piso():
    N = 1024; a = foto('roca', N, N, True)[..., 0]; a = (a - gaussian_filter(a, 80, mode='wrap')) / a.std(); d, i = celdas(70, N); w = ruido(N, N, 12, 4, 2); g = np.clip((d + (w - .5) * 14) / 7, 0, 1); t = r.random(70)[i]; n = ruido(N, N, 4, 5, 9); h = gaussian_filter(g, 3, mode='wrap') * 6 + a * .35; s = sombrea(h, .55); v = (.40 + .10 * t + .22 * (n - .5) + .05 * a) * (.45 + .55 * g) * (.55 + .45 * s); ch = np.clip((ruido(N, N, 3, 4, 31) - .60) * 9, 0, 1)[..., None]; c = np.stack([v * .97, v * 1.0, v * 1.12], -1); c = c * (1 - ch * .55) + np.array((.20, .30, .42)) * ch * .55; guarda('g_piso', c * 1.25)
def agata():
    N = 1024; y, x = (np.mgrid[0:N, 0:N] + .5) / N - .5; an = np.arctan2(y, x); n = ruido(N, N, 3, 5, 5); n2 = ruido(N, N, 8, 4, 6); q = np.hypot(x, y) * 2; R_ = q * (1 + .16 * np.sin(an * 3 + 1) * .5 + .10 * np.sin(an * 5) * .5) + (n - .5) * .22 + (n2 - .5) * .05
    col = np.array([(.98, .90, .97), (.93, .55, .80), (.70, .25, .66), (.42, .16, .60), (.86, .74, .95), (.28, .12, .46), (.62, .34, .82), (.96, .86, .98), (.36, .16, .56), (.22, .11, .36), (.52, .30, .72), (.30, .20, .46)]); p = R_ * 17; k = np.floor(p).astype(int); f = p - k; h = lambda i: col[(i * 7 + (i * i) % 5) % len(col)]; e = np.clip(f / .16, 0, 1)[..., None]; c = h(k - 1) * (1 - e) + h(k) * e; fin = .5 + .5 * np.sin(R_ * 330 + n * 4); c = c * (.86 + .14 * fin[..., None]) * (.82 + .36 * (n2[..., None] - .5)); lin = np.exp(-((f - .08) / .05) ** 2)[..., None]; c = c + lin * .22; guarda('g_agata', c * .92)
def agua():
    N = 256; o = np.zeros((N, N))
    for n, k in ((22, 1.0), (40, .6)): d, _ = celdas(n, N); w = np.exp(-(d / 5.0) ** 1.2); o += gaussian_filter(w, 1.0, mode='wrap') * k
    o = np.clip(o, 0, 1.2) / 1.2; n = ruido(N, N, 3, 4, 7); guarda('g_agua', np.stack([o, n, ruido(N, N, 5, 4, 17)], -1))
def cae():
    N = 256; b = r.random((8, N)); b = gaussian_filter(np.repeat(b, N // 8, 0), (22, 1.1), mode='wrap'); b = (b - b.min()) / np.ptp(b); n = ruido(N, N, 4, 5, 12); f = gaussian_filter(r.random((N, N)), (14, .9), mode='wrap'); f = (f - f.min()) / np.ptp(f); v = np.clip((b * .5 + f * .75 + n * .35 - .52) * 2.1, 0, 1); guarda('g_cae', np.stack([.55 + .45 * v, .78 + .22 * v, .92 + .08 * v, np.clip(.22 + v * 1.0, 0, 1)], -1))
if __name__ == '__main__': [globals()[k]() for k in (sys.argv[1:] or ['roca', 'piso', 'agata', 'agua', 'cae'])]
