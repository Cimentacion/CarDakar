#!/usr/bin/env python3
"""Construye la gruta → /tmp/gr/*.json + .bin (luego: godot --headless --path . --script res://pruebas/gruta/importar.gd)
Uso: python3 pruebas/gruta/hacer.py [ext] [in] [plano] [rapido]"""
import sys, time, numpy as np
sys.path.insert(0, __file__.rsplit('/', 1)[0] if '/' in __file__ else '.'); import gruta as G, planog as pl; from malla import *; import hornear as H
q = set(sys.argv[1:]); rap = 'rapido' in q; q.discard('rapido'); todo = not q; t0 = time.time(); SIN = ('cristal', 'luz', 'agua_g', 'cae')
def trocea(m, lad):
    p, n, u, c, mt, mats = m.junta(); l = np.full(len(p), lad)
    for x in SIN:
        if x in mats: l[mt == mats.index(x)] = 1e3
    return subdivide(p, n, u, c, mt, l) + (mats,)
if todo or 'ext' in q:
    m = G.fuera(); p, n, u, c, mt, mats = trocea(m, 11.0); s = np.isin(mt, [mats.index(x) for x in SIN if x in mats]); ao = H.oclusion(p, n, p, 16 if rap else 48); k = np.where(s[:, None], 1.0, .22 + .78 * ao ** 1.1); print('ext', len(p), 'tri'); H.exporta('/tmp/gr/ext', {'ext': (p, n, u, H.lineal(c) * k[..., None], mt, mats, (90.0, 120.0))})
if todo or 'in' in q:
    m, hz = G.dentro(); p, n, u, c, mt, mats = trocea(m, 5.6); ALB = dict(roca=.42, piso=.42, agata=.45); alb = H.lineal(c.mean(1)) * np.array([ALB.get(x, .3) for x in mats])[mt][:, None]; em = np.zeros((len(p), 3)); e = np.isin(mt, [mats.index(x) for x in SIN if x in mats])
    for x, f in (('luz', 1.6), ('cristal', 1.0)): s = mt == mats.index(x); em[s] = H.lineal(c[s].mean(1)) * f
    em[mt == mats.index('agua_g')] = (.02, .16, .19); L = H.irradiancia(p, n, alb, em, G.LUC, p, 1 if rap else 3, 12 if rap else 48); L = L * .80 + L.mean(-1, keepdims=True) * .20 + np.array((.06, .058, .08)); L = L * np.maximum(L.max(-1, keepdims=True), .02) ** -.36 * 1.30; col = H.lineal(c) * L; mx = col.max(-1, keepdims=True); f = np.where(mx > .5, .5 + .5 * (1 - np.exp(-(mx - .5) / .5)), mx) / np.maximum(mx, 1e-6); col = col * f; b = np.clip((mx - .9) / 3.0, 0, .16); col = col * (1 - b) + col.max(-1, keepdims=True) * b; col = np.where(e[:, None, None], H.lineal(c), col)
    print('in', len(p), 'tri', {mats[k]: int((mt == k).sum()) for k in range(len(mats))}, 'luces', len(G.LUC), 'luz media', np.round(L.mean((0, 1)), 2)); hp, hn, hu, hc, hm, hms = hz.junta(); mk = lambda M: ['i_' + x for x in M]
    H.exporta('/tmp/gr/in', {'in': (p, n, u, col, mt, mk(mats), (400.0, 60.0)), 'in_haz': (hp, hn, hu, H.lineal(hc), hm, mk(hms), (400.0, 60.0))})
if todo or 'plano' in q:
    F = pl.libre(); d = pl.rejilla_sd(F); L = pl.carriles(); zz = np.arange(pl.RZ0, pl.RZ1 + 1.0); xs, zs = np.arange(-240, 241, 8.0), np.arange(-40, 881, 8.0); X, Z = np.meshgrid(xs, zs); M = pl.monte(X, Z)
    with open('/tmp/gr/plano.bin', 'wb') as f:
        f.write(np.clip(np.round(d * 10) + 128, 0, 255).astype(np.uint8).tobytes()); [f.write(np.asarray(a).astype('<f4').tobytes()) for a in (pl.suelo(zz), L, M, pl.eje(zz), pl.ancho(zz), G.FO(zz), G.W(zz), G.H(zz))]
    print('plano', d.shape, 'monte', M.shape)
print('hecho', round(time.time() - t0, 1), 's')
