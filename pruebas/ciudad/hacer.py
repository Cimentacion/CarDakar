#!/usr/bin/env python3
"""Construye la ciudad entera → /tmp/cd/ciudad.json + .bin (luego: godot --headless --path . --script res://pruebas/ciudad/importar.gd)
Uso: python3 pruebas/ciudad/hacer.py [ext] [cat] [sub] [plano] [rapido]"""
import sys, os, time, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from malla import subdivide, Malla; import hornear as H, plano as pl
q = set(sys.argv[1:]); rap = 'rapido' in q; q.discard('rapido'); todo = not q
if todo or 'ext' in q:
    from casas import ciudad; from murallas import murallas
    m, luces = ciudad(); m2 = murallas(); m.une(m2); fin = m.det; m.det = Malla()
    try:
        from catedral import exterior; exterior(m)
    except ImportError: print('sin catedral')
    from submundo import lomo; lomo(m)
    p, n, u, c, mt, mats = m.junta(); lado = np.full(len(p), 7.5); lado[mt == mats.index('adoquin')] = 9.0; lado[mt == mats.index('teja')] = 30.0
    for x in ('sillar', 'muralla'): lado[(mt == mats.index(x)) & (p[..., 1].min(1) > 26)] = 14.0
    n0 = len(p); p, n, u, c, mt = subdivide(p, n, u, c, mt, lado); print('exterior', n0, '→', len(p), 'tri', {mats[k]: int((mt == k).sum()) for k in range(len(mats))}); gr = {}; todo_p = [p]; J = [(p, n, u, c, mt, mats, 'ext', (100.0, 96.0))]
    for nom, d, cel in (('det', fin, (60.0, 48.0)), ('catdet', m.det, (200.0, 80.0))): J.append(d.junta() + (nom, cel)); todo_p.append(J[-1][0])
    oc = np.concatenate(todo_p)
    for (p, n, u, c, mt, mats, nom, cel) in J:
        ao = H.oclusion(p, n, oc, 16 if rap else 48); emi = np.isin(mt, [mats.index(x) for x in ('luz',) if x in mats]); k = np.where(emi[:, None], 1.0, .20 + .80 * ao ** 1.15); gr[nom] = (p, n, u, H.lineal(c) * (k[..., None] ** np.array([.96, 1.0, 1.05])), mt, mats, cel); print(nom, len(p))
    H.exporta('/tmp/cd/ext', gr)
if todo or 'cat' in q:
    from catedral import interior; interior(rap)
if todo or 'sub' in q:
    from submundo import submundo; submundo(rap)
if todo or 'plano' in q:
    F = pl.libre(); d = pl.rejilla_sd(F); L = pl.carriles(); zz = np.arange(pl.RZ0, pl.RZ1 + 1)
    with open('/tmp/cd/plano.bin', 'wb') as f: f.write(np.clip(np.round(d * 10) + 128, 0, 255).astype(np.uint8).tobytes()); f.write(pl.suelo(np.arange(pl.RZ0, pl.RZ1 + 1.0)).astype('<f4').tobytes()); f.write(L.astype('<f4').tobytes()); from submundo import monte, eje; mt = monte(); f.write(mt[2].astype('<f4').tobytes()); f.write(eje(np.arange(pl.RZ0, pl.RZ1 + 1.0)).astype('<f4').tobytes())
    print('plano', d.shape, L.shape, 'monte', mt[2].shape)
