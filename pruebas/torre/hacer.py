#!/usr/bin/env python3
"""Construye la torre → /tmp/tr/*.json + .bin (luego: godot --headless --path . --script res://pruebas/torre/importar.gd)
Uso: python3 pruebas/torre/hacer.py [ext] [in] [plano] [rapido]"""
import sys, time, os, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); import planot as pl
import torre as G
from malla import *; import hornear as H; from ruido import ruido3
q = set(sys.argv[1:]); rap = 'rapido' in q; q.discard('rapido'); todo = not q; t0 = time.time(); SIN = ('cielo', 'luz', 'ventana', 'bruma', 'nube', 'sombra')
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
def suelo_crater():
    r, a = np.linspace(168, 560, 26), np.linspace(0, 2 * np.pi, 97); X = np.stack([G.CX + r[:, None] * np.cos(a), np.repeat(pl.perfil(r)[:, None] - .1, 97, 1), G.CZ + r[:, None] * np.sin(a)], -1); A, B, C, D = X[:-1, :-1], X[:-1, 1:], X[1:, 1:], X[1:, :-1]; return np.concatenate([np.stack([A, B, C], -2).reshape(-1, 3, 3), np.stack([A, C, D], -2).reshape(-1, 3, 3)])
def clave_ang(p, n, alto): c = p.mean(1); a = np.arctan2(G.CX - c[:, 0], G.CZ - c[:, 2]); return np.stack([np.floor(G.rel(a) / (np.pi * 2 / n)), np.floor((c[:, 1] + 120) / alto)], 1).astype(int)
def sala(p):
    """Tono y fuerza de la luz de cada sala, según la altura"""
    y = [pl.F1 - 9, pl.F2 - 9, pl.F2, pl.F3 - 8, pl.F3, pl.F4 - 8, pl.F4, pl.F5 - 8, pl.F5, pl.F6 - 60, pl.F6 - 5]; t = np.array([(1.40, 1.34, 1.24)] * 2 + [(1.72, 1.50, 1.20)] * 2 + [(1.28, 1.44, 1.62)] * 2 + [(1.78, 1.50, 1.08)] * 2 + [(1.66, 1.36, 1.22), (1.45, 1.42, 1.42), (1.10, 1.08, 1.06)]); return np.stack([np.interp(p[..., 1], y, t[:, k]) for k in range(3)], -1)
def recorrido(c):
    """Metro del recorrido de cada punto de la sala 1: en la recta de entrada, la recta; en la rampa, su ángulo"""
    a = np.arctan2(G.CX - c[:, 0], G.CZ - c[:, 2]); return np.where((np.abs(c[:, 0]) < 24) & (c[:, 2] < pl.Z_GIRO) & (c[:, 1] < pl.F1 + 75), c[:, 2], pl.Z_GIRO + G.rel(a) * pl.RT)
if todo or 'ext' in q:
    v, m = G.fuera(); p, n, u, c, mt, mats, gr = solape([trocea(v, 62.0, {'losa': 14.0, 'roja': 1e3, 'roja_g': 1e3, 'sillar': 60.0}), trocea(m, 60.0, {'roja': 1e3, 'roja_g': 1e3, 'sillar': 1e3, 'ladrillo': 1e3})]); ao = H.oclusion(p, n, np.concatenate([p, suelo_crater()]), 16 if rap else 48, 34.0); k = .16 + .84 * ao ** 1.1; print('ext', len(p), 'tri', {i: int((gr == i).sum()) for i in (0, 1)}, {mats[i]: int((mt == i).sum()) for i in range(len(mats))}); b = G.brumas(); bp, bn, bu, bc, bm, bms = b.junta(); col = H.lineal(c * patina(p, n)) * k[..., None]
    H.exporta('/tmp/tr/ext', {'ext': tuple(x[gr == 0] for x in (p, n, u, col, mt)) + (mats, (400.0, 156.0)), 'piel': tuple(x[gr == 1] for x in (p, n, u, col, mt)) + (mats, clave_ang(p[gr == 1], 10, 330.0)), 'bruma': (bp, bn, bu, H.lineal(bc), bm, bms, (400.0, 2000.0)), 'pie': (lambda j: (j[0], j[1], j[2], H.lineal(j[3]), j[4], j[5], (400.0, 400.0)))(G.SOMBRAS.junta())})
if todo or 'in' in q:
    M = G.dentro(); hz = {k: M.pop(k) for k in list(M) if k.endswith('_haz')}; nom = list(M); CAS = {'k_roja': 1e3, 'roja': 1e3, 'k_ladrillo': 40.0, 'k_sillar': 26.0, 'k_losa': 18.0, 'k_escombro': 14.0, 'k_mosaico': 14.0, 'k_azulejo': 20.0, 'sillar': 16.0}; fino = lambda k: (30.0, CAS) if k == 'casco' else ((6.0, {'roja': 1e3, 'escombro': 5.0, 'sillar': 30.0, 'ladrillo': 30.0, 'losa': 7.0}) if k.endswith('_det') or k == 'pad' else (16.0, {'ladrillo': 15.0, 'roja': 1e3, 'losa': 11.0, 'azulejo': 14.0, 'mosaico': 12.0, 'madera': 1e3, 'hierro': 1e3, 'bronce': 1e3, 'tela': 1e3}))
    p, n, u, c, mt, mats, gr = solape([trocea(M[k], *fino(k)) for k in nom]); ALB = dict(azulejo=.60, losa=.52, ladrillo=.52, sillar=.6, sil_g=.6, roja=.2, roja_g=.2, cenefa=.45, mosaico=.36, escombro=.45); alb = H.lineal(c.mean(1)) * np.array([ALB.get(x.replace('k_', ''), .3) for x in mats])[mt][:, None]; em = np.zeros((len(p), 3)); e = np.isin(mt, [mats.index(x) for x in SIN if x in mats])
    if 'luz' in mats: x = mt == mats.index('luz'); em[x] = H.lineal(c[x].mean(1)) * 1.8
    cielo = lambda d: np.where(d[:, 1:2] > -.05, np.array((.66, .76, .96)) * (1.2 - .35 * np.clip(d[:, 1:2], 0, 1)), np.array((.44, .29, .20)))
    L = H.irradiancia(p, n, alb, em, G.LUC, p, 1 if rap else 3, 20 if rap else 80, cielo=cielo); L = L + np.array((.20, .204, .222)); L = L * np.maximum(L.max(-1, keepdims=True), .02) ** -.30 * sala(p); col = H.lineal(c * patina(p, n, .8, .30)) * L; mx = col.max(-1, keepdims=True); f = np.where(mx > .5, .5 + .5 * (1 - np.exp(-(mx - .5) / .5)), mx) / np.maximum(mx, 1e-6); col = col * f; col = np.where(e[:, None, None], H.lineal(c), col); cen = p.mean(1)
    from scipy.spatial import cKDTree; from scipy.ndimage import gaussian_filter1d; fs = (mt == mats.index('losa')) & (n[:, 0, 1] > -.2); arb = cKDTree(cen[fs]); Lf = L[fs].mean(1); tabla = []; pt = pl.planta(np.arange(pl.ZF, pl.Z_SALTO + 10, 10))          # luz de los coches: la que hay en el suelo cada 10 m
    for z, q3 in zip(np.arange(pl.ZF, pl.Z_SALTO + 10, 10), pt):
        v = next((v for v in pl.vias if v['z0'] <= z < v['z0'] + v['L']), None); o = v['P'][int(z - v['z0'])] if v else np.array((q3[0], float(pl.suelo(z)), q3[1])); k = arb.query_ball_point(o, 13.0) or arb.query_ball_point(o, 45.0); tabla.append(Lf[k].mean(0) if k else tabla[-1])
    tabla = gaussian_filter1d(np.array(tabla), 1.0, axis=0); lm = tabla.mean(1, keepdims=True); tc = (1.2 - .75 * np.exp(-lm / 1.1)) * (tabla / lm) ** .6; np.concatenate([tc, np.ones((len(tc), 1))], 1).astype('<f4').tofile('/tmp/tr/luz.bin'); print('  luz del suelo cada 100 m', [round(float(x), 2) for x in lm[::10, 0]])
    print('in', len(p), 'tri', {k: int((gr == i).sum()) for i, k in enumerate(nom)}, {mats[k]: int((mt == k).sum()) for k in range(len(mats))}, 'luz media', {k: round(float(L[gr == i].mean()), 2) for i, k in enumerate(nom)}); mk = lambda M: ['i_' + x.replace('k_', '') for x in M]; uno = lambda c: np.zeros((len(c), 2), int); tr = lambda c: np.stack([np.floor(recorrido(c) / 61.0), np.zeros(len(c))], 1).astype(int); clave = lambda k, i: clave_ang(p[gr == i], 8, 200.0) if k == 'casco' else (tr if k[:2] == 's1' else uno)(cen[gr == i])
    D = {k: tuple(x[gr == i] for x in (p, n, u, col, mt)) + (mk(mats), clave(k, i)) for i, k in enumerate(nom)}
    D['pad'][0][..., 1] -= G.Y_PAD - pl.F2
    for k, h in hz.items():
        if h.n_tri(): hp, hn, hu, hc, hm, hms = h.junta(); D[k] = (hp, hn, hu, H.lineal(hc), hm, mk(hms), (tr if k[:2] == 's1' else uno)(hp.mean(1)))
    H.exporta('/tmp/tr/in', D)
pl.guarda()
print('hecho', round(time.time() - t0, 1), 's')
