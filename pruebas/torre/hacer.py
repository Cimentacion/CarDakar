#!/usr/bin/env python3
"""Construye la torre → /tmp/tr/*.json + .bin (luego: godot --headless --path . --script res://pruebas/torre/importar.gd)
Uso: python3 pruebas/torre/hacer.py [ext] [in] [plano] [rapido]"""
import sys, time, os, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); import planot as pl
import torre as G
from malla import *; import hornear as H; from ruido import ruido3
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
    a = ruido3(p + 200, 1 / 62.0); b = ruido3(p + 31, 1 / 19.0); s = np.arctan2(p[..., 0] - G.CX, p[..., 2] - G.CZ) * 170; ch = ruido3(np.stack([s, p[..., 1] * .07, s * 0 + 3], -1), 1 / 5.5); k = 1 - fuerza * (.34 * np.clip(.62 - a, 0, 1) + .26 * np.clip(.60 - b, 0, 1) + .34 * np.clip(ch - .55, 0, 1)); c = np.stack([k, k * (1 - .05 * (1 - k)), k * (1 - .16 * (1 - k))], -1); m = verde * np.clip(ruido3(p + 77, 1 / 11.0) - .54, 0, 1) * 2.0 * np.clip(.35 + n[..., 1], 0, 1); m = np.clip(m, 0, .5)[..., None]; return c * (1 - m) + np.array((.52, .60, .34)) * c * m
def clave_ang(p, n, alto): c = p.mean(1); a = np.arctan2(G.CX - c[:, 0], G.CZ - c[:, 2]); return np.stack([np.floor(G.rel(a) / (np.pi * 2 / n)), np.floor((c[:, 1] + 120) / alto)], 1).astype(int)
def recorrido(c):
    """Metro del recorrido de cada punto de dentro: en las rectas, la recta; en la rampa, la vuelta que le pilla más cerca"""
    a = np.arctan2(G.CX - c[:, 0], G.CZ - c[:, 2]); z0, z1 = G.zt_de(a, 0), G.zt_de(a, 1); z = np.where(np.abs(c[:, 1] - 10 - pl.suelo(z0)) < np.abs(c[:, 1] - 10 - pl.suelo(z1)), z0, z1); z = np.where((np.abs(c[:, 0]) < 22) & (c[:, 2] < pl.Z_GIRO) & (c[:, 1] < 70), c[:, 2], z); return np.where((np.abs(c[:, 0]) < 22) & (c[:, 2] > pl.Z_GIRO + 3) & (c[:, 1] > pl.ARRIBA - 40), c[:, 2] + pl.LAZO, z)
if todo or 'ext' in q:
    v, m = G.fuera(); p, n, u, c, mt, mats, gr = solape([trocea(v, 62.0, {'losa': 14.0, 'roja': 1e3, 'roja_g': 1e3, 'sillar': 60.0}), trocea(m, 60.0, {'roja': 1e3, 'roja_g': 1e3, 'sillar': 1e3, 'ladrillo': 1e3})]); ao = H.oclusion(p, n, p, 16 if rap else 48, 34.0); k = .16 + .84 * ao ** 1.1; print('ext', len(p), 'tri', {i: int((gr == i).sum()) for i in (0, 1)}, {mats[i]: int((mt == i).sum()) for i in range(len(mats))}); b = G.brumas(); bp, bn, bu, bc, bm, bms = b.junta(); col = H.lineal(c * patina(p, n)) * k[..., None]
    H.exporta('/tmp/tr/ext', {'ext': tuple(x[gr == 0] for x in (p, n, u, col, mt)) + (mats, (400.0, 156.0)), 'piel': tuple(x[gr == 1] for x in (p, n, u, col, mt)) + (mats, clave_ang(p[gr == 1], 10, 330.0)), 'bruma': (bp, bn, bu, H.lineal(bc), bm, bms, (400.0, 2000.0))})
if todo or 'in' in q:
    m, d, kc, hz = G.dentro(); p, n, u, c, mt, mats, gr = solape([trocea(m, 15.0, {'ladrillo': 13.0, 'roja': 1e3}), trocea(d, 6.0, {'roja': 1e3, 'escombro': 5.0, 'sillar': 30.0, 'ladrillo': 30.0}), trocea(kc, 30.0, {'k_roja': 1e3, 'roja': 1e3, 'k_ladrillo': 34.0, 'k_sillar': 22.0, 'k_losa': 16.0, 'k_escombro': 12.0, 'k_mosaico': 12.0, 'sillar': 14.0})]); ALB = dict(azulejo=.60, losa=.52, ladrillo=.52, sillar=.6, sil_g=.6, roja=.2, roja_g=.2, cenefa=.45, mosaico=.36, escombro=.45); alb = H.lineal(c.mean(1)) * np.array([ALB.get(x.replace('k_', ''), .3) for x in mats])[mt][:, None]; em = np.zeros((len(p), 3)); e = np.isin(mt, [mats.index(x) for x in SIN if x in mats])
    for x, f in (('luz', 1.8),): s = mt == mats.index(x); em[s] = H.lineal(c[s].mean(1)) * f
    cielo = lambda d: np.where(d[:, 1:2] > -.05, np.array((.66, .76, .96)) * (1.2 - .35 * np.clip(d[:, 1:2], 0, 1)), np.array((.44, .29, .20)))
    L = H.irradiancia(p, n, alb, em, G.LUC, p, 1 if rap else 3, 20 if rap else 80, cielo=cielo); L = L + np.array((.15, .153, .168)); L = L * np.maximum(L.max(-1, keepdims=True), .02) ** -.30 * 1.16; col = H.lineal(c * patina(p, n, .8, .8)) * L; mx = col.max(-1, keepdims=True); f = np.where(mx > .5, .5 + .5 * (1 - np.exp(-(mx - .5) / .5)), mx) / np.maximum(mx, 1e-6); col = col * f; col = np.where(e[:, None, None], H.lineal(c), col); cen = p.mean(1); zt = recorrido(cen)
    fs = (mt == mats.index('losa')) & (gr == 1); lt = np.where((zt > pl.Z_GIRO) & (zt < pl.Z_CIMA), np.abs(np.hypot(cen[:, 0] - G.CX, cen[:, 2] - G.CZ) - pl.RT), np.abs(cen[:, 0])); fs &= lt < 11; tabla = []          # luz de los coches: la que hay en el suelo cada 10 m
    for z in np.arange(pl.ZF, pl.ZS + 10, 10): k = fs & (np.abs(zt - z) < 12); tabla.append(L[k].mean((0, 1)) if k.any() else tabla[-1])
    from scipy.ndimage import gaussian_filter1d; tabla = gaussian_filter1d(np.array(tabla), 1.0, axis=0); lm = tabla.mean(1, keepdims=True); tc = (1.2 - .75 * np.exp(-lm / 1.1)) * (tabla / lm) ** .6; np.concatenate([tc, np.ones((len(tc), 1))], 1).astype('<f4').tofile('/tmp/tr/luz.bin'); print('  luz del suelo cada 100 m', [round(float(x), 2) for x in lm[::10, 0]])
    print('in', len(p), 'tri', {i: int((gr == i).sum()) for i in (0, 1, 2)}, {mats[k]: int((mt == k).sum()) for k in range(len(mats))}, 'luz media', np.round(L.mean((0, 1)), 2)); hp, hn, hu, hc, hm, hms = hz.junta(); mk = lambda M: ['i_' + x.replace('k_', '') for x in M]; mg = lambda g: tuple(x[gr == g] for x in (p, n, u, col, mt)) + (mk(mats),); kz = lambda g: np.stack([np.floor(zt[gr == g] / 61.0), np.zeros((gr == g).sum())], 1).astype(int)
    H.exporta('/tmp/tr/in', {'in': mg(0) + (kz(0),), 'det': mg(1) + (kz(1),), 'casco': mg(2) + (clave_ang(p[gr == 2], 8, 190.0),), 'in_haz': (hp, hn, hu, H.lineal(hc), hm, mk(hms), np.stack([np.floor(recorrido(hp.mean(1)) / 61), np.zeros(len(hp))], 1).astype(int))})
if todo or 'plano' in q or 'in' in q:
    zz = np.arange(pl.RZ0, pl.RZ1 + 1.0)
    with open('/tmp/tr/plano.bin', 'wb') as f: [f.write(np.asarray(a).astype('<f4').tobytes()) for a in (pl.suelo(zz), pl.ancho(zz))]
print('hecho', round(time.time() - t0, 1), 's')
