#!/usr/bin/env python3
"""Construye la torre → /tmp/tr/*.json + .bin (luego: godot --headless --path . --script res://pruebas/torre/importar.gd)
Uso: python3 pruebas/torre/hacer.py [ext] [in] [plano] [rapido]"""
import sys, time, os, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); import torre as G, planot as pl; from malla import *; import hornear as H
q = set(sys.argv[1:]); rap = 'rapido' in q; q.discard('rapido'); todo = not q; t0 = time.time(); SIN = ('cielo', 'luz', 'ventana', 'bruma', 'nube')
def trocea(m, lad, fino={}):
    p, n, u, c, mt, mats = m.junta(); l = np.full(len(p), float(lad))
    for x in mats: l[mt == mats.index(x)] = 1e3 if x in SIN else fino.get(x, lad)
    return subdivide(p, n, u, c, mt, l) + (mats,)
if todo or 'ext' in q:
    m = G.fuera(); p, n, u, c, mt, mats = trocea(m, 30.0, {'losa': 9.0, 'ladrillo': 30.0, 'lad_g': 64.0, 'roja_g': 1e3, 'roja': 1e3, 'cenefa': 1e3}); s = np.isin(mt, [mats.index(x) for x in SIN if x in mats]); ao = H.oclusion(p, n, p, 16 if rap else 48); k = np.where(s[:, None], 1.0, .20 + .80 * ao ** 1.15); print('ext', len(p), 'tri'); b = G.brumas(); bp, bn, bu, bc, bm, bms = b.junta()
    H.exporta('/tmp/tr/ext', {'ext': (p, n, u, H.lineal(c) * k[..., None], mt, mats, (90.0, 130.0)), 'bruma': (bp, bn, bu, H.lineal(bc), bm, bms, (400.0, 2000.0))})
if todo or 'in' in q:
    m, hz = G.dentro(); p, n, u, c, mt, mats = trocea(m, 7.5, {'losa': 1.75, 'mosaico': 3.4, 'cenefa': 14.0, 'liso_b': 40.0, 'tela': 9.0, 'roja': 18.0, 'azulejo': 9.0, 'ladrillo': 9.0}); ALB = dict(azulejo=.62, losa=.55, ladrillo=.60, roja=.24, cenefa=.5, mosaico=.4, liso_b=.62, tela=.7); alb = H.lineal(c.mean(1)) * np.array([ALB.get(x, .3) for x in mats])[mt][:, None]; em = np.zeros((len(p), 3)); e = np.isin(mt, [mats.index(x) for x in SIN if x in mats])
    for x, f in (('luz', 1.8),): s = mt == mats.index(x); em[s] = H.lineal(c[s].mean(1)) * f
    oc = p.copy(); s = mt == mats.index('cielo'); oc[s] = oc[s][:, :1]; L = H.irradiancia(p, n, alb, em, G.LUC, oc, 1 if rap else 3, 14 if rap else 56); L = L + np.array((.10, .104, .12)); L = L * np.maximum(L.max(-1, keepdims=True), .02) ** -.30 * 1.2; col = H.lineal(c) * L; mx = col.max(-1, keepdims=True); f = np.where(mx > .5, .5 + .5 * (1 - np.exp(-(mx - .5) / .5)), mx) / np.maximum(mx, 1e-6); col = col * f; col = np.where(e[:, None, None], H.lineal(c), col)
    print('in', len(p), 'tri', {mats[k]: int((mt == k).sum()) for k in range(len(mats))}, 'luz media', np.round(L.mean((0, 1)), 2)); hp, hn, hu, hc, hm, hms = hz.junta(); mk = lambda M: ['i_' + x for x in M]
    H.exporta('/tmp/tr/in', {'in': (p, n, u, col, mt, mk(mats), (400.0, 58.0)), 'in_haz': (hp, hn, hu, H.lineal(hc), hm, mk(hms), (400.0, 60.0))})
if todo or 'plano' in q:
    F = pl.libre(); d = pl.rejilla_sd(F); L = pl.carriles(); zz = np.arange(pl.RZ0, pl.RZ1 + 1.0)
    with open('/tmp/tr/plano.bin', 'wb') as f: f.write(np.clip(np.round(d * 10) + 128, 0, 255).astype(np.uint8).tobytes()); [f.write(np.asarray(a).astype('<f4').tobytes()) for a in (pl.suelo(zz), L, pl.ancho(zz))]
    print('plano', d.shape)
print('hecho', round(time.time() - t0, 1), 's')
