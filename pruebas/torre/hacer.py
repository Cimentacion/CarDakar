#!/usr/bin/env python3
"""Construye la torre → /tmp/tr/*.json + .bin (luego: godot --headless --path . --script res://pruebas/torre/importar.gd)
Uso: python3 pruebas/torre/hacer.py [ext] [in] [plano] [rapido]"""
import sys, time, os, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); import torre as G, planot as pl; from malla import *; import hornear as H; from ruido import ruido3
q = set(sys.argv[1:]); rap = 'rapido' in q; q.discard('rapido'); todo = not q; t0 = time.time(); SIN = ('cielo', 'luz', 'ventana', 'bruma', 'nube')
def trocea(m, lad, fino={}):
    p, n, u, c, mt, mats = m.junta(); l = np.full(len(p), float(lad))
    for x in mats: l[mt == mats.index(x)] = 1e3 if x in SIN else fino.get(x, lad)
    return subdivide(p, n, u, c, mt, l) + (mats,)
def solape(L):
    """Junta varias mallas ya troceadas; devuelve también de cuál viene cada triángulo"""
    mats = sorted({x for l in L for x in l[5]}); return [np.concatenate([l[k] for l in L]) for k in range(4)] + [np.concatenate([np.array([mats.index(x) for x in l[5]])[l[4]] for l in L]), mats, np.concatenate([np.full(len(l[0]), i) for i, l in enumerate(L)])]
def patina(p, n, fuerza=1.0, verde=1.0):
    """Manchas grandes, churretes que bajan por el muro y musgo en lo que mira arriba: para que no parezca nueva ni se note que la textura se repite"""
    a = ruido3(p, 1 / 62.0); b = ruido3(p + 31, 1 / 19.0); s = np.arctan2(p[..., 0], p[..., 2] - G.CZ) * 214; ch = ruido3(np.stack([s, p[..., 1] * .07, s * 0 + 3], -1), 1 / 5.5); k = 1 - fuerza * (.34 * np.clip(.62 - a, 0, 1) + .26 * np.clip(.60 - b, 0, 1) + .34 * np.clip(ch - .55, 0, 1)); c = np.stack([k, k * (1 - .05 * (1 - k)), k * (1 - .16 * (1 - k))], -1); m = verde * np.clip(ruido3(p + 77, 1 / 11.0) - .54, 0, 1) * 2.0 * np.clip(.35 + n[..., 1], 0, 1); m = np.clip(m, 0, .5)[..., None]; return c * (1 - m) + np.array((.52, .60, .34)) * c * m
if todo or 'ext' in q:
    v, m = G.fuera(); p, n, u, c, mt, mats, gr = solape([trocea(v, 24.0, {'losa': 9.0, 'roja': 1e3}), trocea(m, 42.0, {'roja': 1e3, 'roja_g': 1e3, 'sillar': 1e3, 'ladrillo': 1e3})]); ao = H.oclusion(p, n, p, 16 if rap else 48, 34.0); k = .16 + .84 * ao ** 1.1; print('ext', len(p), 'tri', {i: int((gr == i).sum()) for i in (0, 1)}, {mats[i]: int((mt == i).sum()) for i in range(len(mats))}); b = G.brumas(); bp, bn, bu, bc, bm, bms = b.junta(); col = H.lineal(c * patina(p, n)) * k[..., None]
    H.exporta('/tmp/tr/ext', {'ext': tuple(x[gr == 0] for x in (p, n, u, col, mt)) + (mats, (90.0, 130.0)), 'piel': tuple(x[gr == 1] for x in (p, n, u, col, mt)) + (mats, (120.0, 150.0)), 'bruma': (bp, bn, bu, H.lineal(bc), bm, bms, (400.0, 2000.0))})
if todo or 'in' in q:
    m, kc, hz = G.dentro(); p, n, u, c, mt, mats, gr = solape([trocea(m, 12.5, {'losa': 3.4, 'mosaico': 4.0, 'escombro': 5.0, 'roja': 1e3, 'sillar': 14.0, 'azulejo': 14.0}), trocea(kc, 27.0, {'k_roja': 1e3, 'k_ladrillo': 60.0})]); ALB = dict(azulejo=.60, losa=.52, ladrillo=.52, sillar=.6, sil_g=.6, roja=.2, roja_g=.2, cenefa=.45, mosaico=.36, escombro=.45); alb = H.lineal(c.mean(1)) * np.array([ALB.get(x.replace('k_', ''), .3) for x in mats])[mt][:, None]; em = np.zeros((len(p), 3)); e = np.isin(mt, [mats.index(x) for x in SIN if x in mats])
    for x, f in (('luz', 1.8),): s = mt == mats.index(x); em[s] = H.lineal(c[s].mean(1)) * f
    cielo = lambda d: np.where(d[:, 1:2] > -.05, np.array((.62, .74, .98)) * (1.15 - .35 * np.clip(d[:, 1:2], 0, 1)), np.array((.42, .27, .19)))
    L = H.irradiancia(p, n, alb, em, G.LUC, p, 1 if rap else 3, 20 if rap else 96, cielo=cielo); L = L + np.array((.075, .078, .092)); L = L * np.maximum(L.max(-1, keepdims=True), .02) ** -.30 * 1.16; col = H.lineal(c * patina(p, n, .8, .8)) * L; mx = col.max(-1, keepdims=True); f = np.where(mx > .5, .5 + .5 * (1 - np.exp(-(mx - .5) / .5)), mx) / np.maximum(mx, 1e-6); col = col * f; col = np.where(e[:, None, None], H.lineal(c), col)
    fs = (mt == mats.index('losa')) & (np.abs(p[..., 0]).max(1) < 14)
    for z in range(230, 662, 24): k = fs & (np.abs(p[..., 2].mean(1) - z) < 9); print('  luz del suelo', z, np.round(L[k].mean((0, 1)), 2) if k.any() else '-')
    print('in', len(p), 'tri', {i: int((gr == i).sum()) for i in (0, 1)}, {mats[k]: int((mt == k).sum()) for k in range(len(mats))}, 'luz media', np.round(L.mean((0, 1)), 2)); hp, hn, hu, hc, hm, hms = hz.junta(); mk = lambda M: ['i_' + x.replace('k_', '') for x in M]; mg = lambda g: tuple(x[gr == g] for x in (p, n, u, col, mt)) + (mk(mats),)
    H.exporta('/tmp/tr/in', {'in': mg(0) + ((70.0, 58.0),), 'casco': mg(1) + ((120.0, 130.0),), 'in_haz': (hp, hn, hu, H.lineal(hc), hm, mk(hms), (400.0, 60.0))})
if todo or 'plano' in q:
    F = pl.libre(); d = pl.rejilla_sd(F); L = pl.carriles(); zz = np.arange(pl.RZ0, pl.RZ1 + 1.0)
    with open('/tmp/tr/plano.bin', 'wb') as f: f.write(np.clip(np.round(d * 10) + 128, 0, 255).astype(np.uint8).tobytes()); [f.write(np.asarray(a).astype('<f4').tobytes()) for a in (pl.suelo(zz), L, pl.ancho(zz))]
    print('plano', d.shape)
print('hecho', round(time.time() - t0, 1), 's')
