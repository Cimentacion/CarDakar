#!/usr/bin/env python3
"""Monolitos de arenisca roja (mesas, guantes, agujas, tótem, arco): cada uno con su ladera de derrubios.
→ texturas/m_*.png y /tmp/mo/mono.json + .bin (luego: godot --headless --path . --script res://pruebas/monolitos/importar.gd)"""
import sys, os, math, json, numpy as np
A_ = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [A_ + '/../ciudad', A_ + '/../gruta']
from malla import *; import hornear as H; from ruido import ruido3
ESCALA.update(m_roca=26.0, m_talud=22.0); R = np.random.default_rng(17); NT = 60; TAL = 1.42
sm = lambda a, b, t: np.clip((t - a) / (b - a), 0, 1) ** 2 * (3 - 2 * np.clip((t - a) / (b - a), 0, 1))
# cuerpos: (x, z, rx, rz, alto, exponente) · alto de la ladera
MODELOS = {
    'guante': ([(0, 0, 33, 20, 86, 2.8), (45, 2, 6.2, 7.5, 74, 2.2)], 33), 'mesa': ([(0, 0, 92, 44, 74, 3.4)], 31), 'cerro': ([(0, 0, 35, 29, 94, 3.0)], 38),
    'hermanas': ([(-8, 0, 24, 13, 66, 2.6), (27, 1, 4.6, 5.0, 80, 2.0), (38, -1, 3.6, 4.0, 72, 2.0), (47, 1, 2.8, 3.2, 58, 2.0)], 27), 'totem': ([(0, 0, 4.8, 4.2, 104, 2.2), (-11, 3, 3.4, 3.8, 74, 2.2), (12, -2, 7.5, 6, 46, 2.4)], 24),
    'castillo': ([(0, 0, 54, 33, 60, 3.0), (-12, 2, 30, 20, 92, 2.8), (24, -2, 9, 8, 80, 2.2)], 28), 'escalon': ([(0, 0, 78, 17, 13, 3.0), (-20, 3, 46, 10, 20, 2.6)], 5.5)}


def radio(c, th):
    x, z, rx, rz, h, e = c; return 1 / (np.abs(np.cos(th) / rx) ** e + np.abs(np.sin(th) / rz) ** e) ** (1 / e)


def alcance(cs, th):
    """Hasta dónde llega la pared en cada dirección desde el centro del modelo"""
    r = np.zeros_like(th)
    for c in cs:
        a = np.linspace(0, math.tau, 400); q = radio(c, a); px, pz = c[0] + np.cos(a) * q, c[1] + np.sin(a) * q; an, d = np.arctan2(pz, px) % math.tau, np.hypot(px, pz)
        for i, t in enumerate(th): k = np.abs((an - t + math.pi) % math.tau - math.pi) < .09; r[i] = max(r[i], d[k].max() if k.any() else 0)
    f = np.fft.rfft(r); f[13:] = 0; return np.maximum(np.fft.irfft(f, len(r)), r * .9)


def ladera(m, cs, Ht, sem, nt=NT):
    th = np.linspace(0, math.tau, nt + 1); r0 = alcance(cs, th[:-1]); r0 = np.append(r0, r0[0]); vs = np.concatenate([[1.12], np.linspace(1, 0, 15)]); X = np.zeros((len(vs), nt + 1, 3)); C = np.zeros_like(X)
    for i, v in enumerate(vs):
        y = Ht * max(0, 1 - v) ** 1.22 if v <= 1 else -7.0; r = r0 - 2.5 + v * Ht * TAL + 2.5 * v; x, z = np.cos(th) * r, np.sin(th) * r; P = np.stack([x, x * 0 + y, z], 1); g = (ruido3(P + sem, .055) - .5) * 9 + (ruido3(P + sem, .16) - .5) * 4; g = g * sm(0, .25, v) * sm(1.05, .8, v); es = .0
        X[i] = np.stack([x, np.full(nt + 1, y) + g * .55, z], 1); fr = (y / 3.4 + (ruido3(P + sem, .03) - .5) * 1.4) % 1; t = .80 + .26 * (fr > .45) + .28 * (ruido3(P + 5, .21) - .5); C[i] = np.outer(t, (1, .97, .94)) * (np.array((.92, .80, .78)) if (int(y / 7) % 3 == 1) else 1)
    X[:, -1] = X[:, 0]; C[:, -1] = C[:, 0]; u = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(X[len(vs) // 2], axis=0), axis=1))]); vv = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(X[:, 0], axis=0), axis=1))]); UV = np.stack([np.repeat(np.round(u / u[-1] * round(u[-1] / 22.0), 4)[None], len(vs), 0), np.repeat(-vv[:, None] / 22.0, nt + 1, 1)], 2); N = np.cross(np.gradient(X, axis=1), np.gradient(X, axis=0)); N /= np.maximum(np.linalg.norm(N, axis=2, keepdims=True), 1e-9); N = N if N[8, :, 1].mean() > 0 else -N; m.rejilla(X[:, ::1], N, UV, C, 'm_talud', dentro=False); return r0


def pared(m, c, y0, sem, alto_ref):
    """Pared vertical con juntas hondas, repisas y remate roto"""
    x, z, rx, rz, h, e = c; gr = min(rx, rz); nt = int(np.clip(28 + (rx + rz) * .55, 22, 84)); th = np.linspace(0, math.tau, nt + 1); q = radio(c, th); vs = np.concatenate([np.linspace(0, .80, 10), [.815, .90, .97, 1.0, 1.0, 1.0]]); K = len(vs); X = np.zeros((K, nt + 1, 3)); C = np.zeros_like(X); jx = R.uniform(0, 50)
    cx, cz = np.cos(th) * q, np.sin(th) * q; per = np.stack([cx, cx * 0, cz], 1); j1 = np.abs(ruido3(per + sem, .11 * (12 / min(12, gr + 4)) ** .5) - .5) * 2; j2 = np.abs(ruido3(per + sem + 20, .30) - .5) * 2; corte = -(1 - sm(0, .30, j1)) * gr * .20 - (1 - sm(0, .3, j2)) * min(gr * .10, 1.8); ond = (ruido3(per + sem, .045) - .5) * gr * .30; tope = 1 - .10 * ruido3(per + sem + 9, .07) - .10 * (ruido3(per + sem, .16) > .60)
    for i, v in enumerate(vs):
        y = y0 + (h - y0) * v; P = per + np.array([0, y, 0]); rep = 1.0 if v <= .80 else (.95 if v < .95 else .93); k = rep * (1 - .055 * v) + (.03 if v < .06 else 0); dr = corte * (1 - .25 * v) + ond + (ruido3(P + sem, .10) - .5) * min(3.0, gr * .22) + (ruido3(P * np.array([1, 2.4, 1]) + sem, .22) - .5) * min(1.4, gr * .12); r = q * k + dr
        if i >= K - 2: r = r * (.62 if i == K - 2 else 0)
        yy = np.full(nt + 1, y) if v < .97 else y0 + (h - y0) * np.minimum(v, tope) + (1.2 if i >= K - 2 else 0) + (ruido3(per * (.6 if i == K - 2 else 0) + sem, .2) - .5) * 2.4; yy = np.where(yy < y0 + (h - y0) * .90, y0 + (h - y0) * .90, yy) if v >= .97 else yy
        X[i] = np.stack([x + np.cos(th) * r, yy, z + np.sin(th) * r], 1); man = .90 + .34 * (ruido3(per * np.array([1, 0, 1]) + np.array([0, y * .06, 0]) + sem, .24) - .5) - .30 * (1 - sm(0, .25, j1)); C[i] = np.outer(man * (1.08 if v > .82 else 1) * (.93 if .80 < v < .82 else 1), (1.0, .98, .95))
    X[:, -1] = X[:, 0]; C[:, -1] = C[:, 0]; u = np.concatenate([[0], np.cumsum(np.hypot(np.diff(cx), np.diff(cz)))]); n_ = max(1, round(u[-1] / 26.0)); vv = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(X[:, 0], axis=0), axis=1))]); UV = np.stack([np.repeat((u / u[-1] * n_)[None], K, 0), np.repeat(-vv[:, None] / 26.0, nt + 1, 1)], 2); m.rejilla(X, None, UV, C, 'm_roca', dentro=False)


def arco(m):
    """Arco natural de lado a lado de la pista: hueco de 44 m de ancho y 30 de alto"""
    t = np.linspace(-.06, 1.06, 34); X = []; C = []
    for v in t:
        a = math.pi * (1 - np.clip(v, 0, 1)); pie = max(0, abs(v - .5) - .5); c = V3(math.cos(a) * 29.5 * (1 + pie * 1.6), math.sin(a) ** .8 * 35.0 - pie * 130, math.sin(v * 7) * 1.6); g = 7.2 + 8.5 * abs(v - .5) ** 2 * 4 + pie * 60; g2 = (4.6 + 8 * abs(v - .5) ** 2 * 4 + pie * 50); d = V3(math.cos(a), max(0, math.sin(a)), 0); d = unit(d); s = np.linspace(0, math.tau, 15); X.append([c + d * math.cos(b) * g2 + V3(0, 0, 1) * math.sin(b) * g for b in s])
    X = np.array(X); n = (ruido3(X, .10) - .5) * 5.5 + (ruido3(X, .27) - .5) * 2.4; ce = X[:, :-1].mean(1)[:, None]; q = X - ce; X = ce + q * (1 + n[..., None] / np.maximum(np.linalg.norm(q, axis=2, keepdims=True), .1)); X[:, -1] = X[:, 0]; est = .88 + .16 * np.sin(X[..., 1] * .9 + n) + .3 * (ruido3(X, .2) - .5); N = np.cross(np.gradient(X, axis=1), np.gradient(X, axis=0)); den = bool(np.einsum('ijk,ijk->ij', N, X - ce).mean() > 0); m.rejilla(X, None, None, est[..., None] * np.array((1, .98, .95)), 'm_roca', dentro=den)


def bloques(m, r0, Ht, n, sem):
    """Peñascos caídos en la ladera"""
    for k in range(n):
        a = R.uniform(0, math.tau); i = int(a / math.tau * NT) % NT; v = R.uniform(.35, 1.02); r = r0[i] + v * Ht * TAL; e = R.uniform(1.2, 4.2) * (Ht / 33) ** .5; q = Malla(); q.torno([(e * .7, -e * .5), (e * R.uniform(.9, 1.1), 0), (e * .85, e * .55), (0, e * .8)], (0, 0, 0), 6, 'm_roca', (.92, .9, .88), liso=False, lobulos=3, hond=.2, giro=R.uniform(0, 6)); b = R.uniform(-.5, .5); m.une(q, giro_y(R.uniform(0, 6)) @ np.array([[1, 0, 0], [0, math.cos(b), -math.sin(b)], [0, math.sin(b), math.cos(b)]]), V3(math.cos(a) * r, Ht * max(0, 1 - v) ** 1.22 + e * .1, math.sin(a) * r))


def texturas():
    sys.path.insert(0, A_ + '/../ciudad'); from texturas import ruido, foto, guarda, sombrea, gaussian_filter
    N = 1024; a = np.rot90(foto('pared', N, N, True)[..., 0]); a = (a - gaussian_filter(a, 70, mode='wrap')) / a.std(); b = foto('roca', N, N, True)[..., 0]; b = (b - gaussian_filter(b, 70, mode='wrap')) / b.std(); n = ruido(N, N, 3, 5, 4); y = np.arange(N) / N; ch = gaussian_filter(np.random.default_rng(3).random((8, N)).repeat(N // 8, 0), (60, 3), mode='wrap'); ch = (ch - ch.mean()) / ch.std(); v = .60 + .105 * a + .05 * b + .15 * (n - .5); os_ = np.clip(ch * .8 - .5 + (n - .5) * 2, 0, 1)[..., None]; c = np.stack([v * 1.16, v * .66, v * .45], -1); c = c * (1 - os_ * .42) + np.array((.20, .10, .09)) * os_ * .25; cl = np.clip((ruido(N, N, 5, 4, 14) - .6) * 5, 0, 1)[..., None]; c = c * (1 - cl * .3) + np.array((.86, .60, .44)) * cl * .3; guarda('m_roca', c)
    p = foto('pared', N, N, True)[..., 0]; p = (p - gaussian_filter(p, 60, mode='wrap')) / p.std(); s = np.sin(y * math.tau * 5)[:, None] * .5 + .5; v = .58 + .07 * p + .10 * b + .12 * (n - .5) + .05 * s; c = np.stack([v * 1.14, v * .67, v * .47], -1); gr = np.clip((ruido(N, N, 26, 3, 9) - .62) * 6, 0, 1)[..., None]; c = c * (1 - gr * .3) + np.array((.42, .24, .17)) * gr * .3; mt = np.clip((ruido(N, N, 40, 3, 29) - .70) * 9, 0, 1)[..., None] * np.clip((ruido(N, N, 4, 4, 39) - .45) * 5, 0, 1)[..., None]; c = c * (1 - mt * .6) + np.array((.33, .33, .19)) * mt * .6; guarda('m_talud', c)


if __name__ == '__main__':
    if 'texturas' in sys.argv: texturas()
    gr, meta = {}, {}
    for k, (nom, (cs, Ht)) in enumerate(MODELOS.items()):
        m = Malla(); r0 = ladera(m, cs, Ht, k * 13.0); [pared(m, c, (Ht - 4) if i == 0 or nom != 'castillo' else 40, k * 7.0 + i * 3, 0) for i, c in enumerate(cs)]; nom != 'escalon' and bloques(m, r0, Ht, 26, k); p, n, u, c, mt, mats = m.junta(); ao = H.oclusion(p, n, p, 40); gr[nom] = (p, n, u, H.lineal(c) * (.30 + .70 * ao ** 1.1)[..., None], mt, mats, (4000.0, 4000.0)); meta[nom] = dict(ht=Ht, bajo=min(c[4] for c in cs), alto=max(c[4] for c in cs), r=[round(float(x), 2) for x in alcance(cs, np.arange(64) * math.tau / 64)]); print(nom, len(p), 'tri', 'radio', round(max(meta[nom]['r'])))
    m = Malla(); arco(m); p, n, u, c, mt, mats = m.junta(); ao = H.oclusion(p, n, p, 40); gr['arco'] = (p, n, u, H.lineal(c) * (.35 + .65 * ao)[..., None], mt, mats, (4000.0, 4000.0)); print('arco', len(p)); gr = {k: (v[0] + np.array([0, 0, 2000.0]), *v[1:]) for k, v in gr.items()}; H.exporta('/tmp/mo/mono', gr); json.dump(meta, open('/tmp/mo/meta.json', 'w'))
