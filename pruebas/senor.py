# Esculpe al señor del jacuzzi con campos de distancia (uniones suaves), lo simplifica y lo deja en /tmp/senor.json.
# Luego: godot --headless --path . --script res://pruebas/senor.gd  →  modelos/senor.res
import numpy as np, json, sys
from skimage import measure
import fast_simplification as fs

def V(*a): return np.array(a, float)
def elip(p, c, r):
    q = (p - V(*c)) / V(*r); k0 = np.linalg.norm(q, axis=-1)
    k1 = np.linalg.norm((p - V(*c)) / (V(*r) ** 2), axis=-1)
    return k0 * (k0 - 1.0) / np.maximum(k1, 1e-6)
def caps(p, a, b, ra, rb):
    a, b = V(*a), V(*b); pa = p - a; ba = b - a
    h = np.clip((pa @ ba) / (ba @ ba), 0, 1)
    return np.linalg.norm(pa - h[..., None] * ba, axis=-1) - (ra + (rb - ra) * h)
def u(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)
def res(a, b, k):   # a menos b
    h = np.clip(0.5 - 0.5 * (a + b) / k, 0, 1)
    return a + (-b - a) * h + k * h * (1 - h)

def tronco(p):
    d = elip(p, (0, .40, .12), (.84, .44, .74))
    d = u(d, elip(p, (0, .10, .04), (.88, .30, .76)), .05)
    d = u(d, elip(p, (0, .70, .06), (.74, .24, .58)), .045)
    for s in (-1, 1):
        d = u(d, elip(p, (s*.60, .52, -.10), (.24, .13, .42)), .04)
        d = u(d, elip(p, (s*.55, .74, -.12), (.22, .12, .36)), .04)
    d = u(d, elip(p, (0, 1.00, -.08), (.62, .25, .38)), .07)
    for s in (-1, 1):
        pe = u(elip(p, (s*.29, .86, .27), (.27, .16, .2)), elip(p, (s*.31, .78, .33), (.2, .12, .14)), .06)
        d = u(d, pe, .03)
        d = u(d, elip(p, (s*.315, .775, .47), (.032, .03, .022)), .02)
        d = u(d, elip(p, (s*.63, 1.03, -.07), (.25, .2, .24)), .08)
    d = u(d, elip(p, (0, 1.18, -.12), (.36, .2, .26)), .12)
    d = u(d, elip(p, (0, 1.12, -.36), (.34, .12, .12)), .05)
    d = res(d, elip(p, (0, .47, .88), (.05, .035, .1)), .03)
    d = res(d, caps(p, (0, 1.02, .33), (0, .84, .42), .02, .03), .06)
    return d
def brazo_quieto(p):      # el que apoya en el borde
    d = caps(p, (.68, 1.0, -.06), (.98, .74, .08), .2, .155)
    d = u(d, caps(p, (.98, .74, .08), (1.03, .60, .54), .15, .085), .05)
    d = u(d, elip(p, (1.03, .575, .63), (.095, .055, .1)), .04)
    for k in range(4):
        x = .955 + k * .05
        d = u(d, caps(p, (x, .575, .68), (x + .01*(k-1.5), .53, .80), .027, .023), .012)
    d = u(d, caps(p, (.945, .575, .60), (.89, .55, .69), .03, .024), .015)
    return d
def cabeza(p):
    d = elip(p, (0, 1.68, 0), (.225, .255, .26))
    d = u(d, elip(p, (0, 1.545, .06), (.235, .15, .215)), .06)
    for s in (-1, 1):
        d = u(d, elip(p, (s*.175, 1.485, .10), (.115, .11, .13)), .035)          # mofletes caídos
        d = u(d, elip(p, (s*.14, 1.605, .185), (.075, .05, .06)), .03)           # pómulos de la sonrisa
        d = u(d, elip(p, (s*.09, 1.735, .222), (.085, .022, .035)), .03)         # cejas
        d = u(d, elip(p, (s*.088, 1.638, .236), (.05, .02, .022)), .018)         # bolsas de los ojos
        d = u(d, elip(p, (s*.243, 1.635, -.01), (.028, .068, .046)), .012)
        d = res(d, elip(p, (s*.275, 1.64, .008), (.016, .04, .024)), .01)
        d = res(d, elip(p, (s*.09, 1.69, .275), (.046, .03, .04)), .02)
        d = u(d, elip(p, (s*.09, 1.708, .222), (.05, .017, .036)), .01)          # párpado caído
        d = res(d, caps(p, (s*.062, 1.605, .295), (s*.148, 1.505, .25), .004, .008), .022)
        d = u(d, elip(p, (s*.042, 1.592, .286), (.03, .024, .032)), .012)
    d = u(d, elip(p, (0, 1.66, .262), (.03, .08, .045)), .02)
    d = u(d, elip(p, (0, 1.6, .312), (.05, .043, .046)), .018)
    # barbilla y una sola papada, grande y blanda
    d = u(d, elip(p, (0, 1.44, .18), (.09, .055, .075)), .035)
    d = u(d, elip(p, (0, 1.31, .10), (.285, .135, .235)), .035)
    d = u(d, elip(p, (0, 1.18, -.1), (.3, .2, .22)), .05)
    # boca abierta riéndose
    m = np.maximum(elip(p, (0, 1.515, .27), (.115, .062, .10)), -elip(p, (0, 1.572, .30), (.16, .05, .16)))
    d = u(d, elip(p, (0, 1.448, .245), (.088, .02, .03)), .015)
    d = res(d, m, .012)
    return d
def brazo(p):             # hombro → codo, a lo largo de −y (0,46 m)
    return caps(p, (0, 0, 0), (0, -.46, 0), .19, .15)
def ante(p):              # codo → mano, a lo largo de −y (0,5 m), agarrando el asa
    d = caps(p, (0, 0, 0), (0, -.42, 0), .15, .085)
    d = u(d, elip(p, (0, -.5, .0), (.06, .1, .075)), .04)
    for k in range(4):
        z = -.055 + k * .037
        d = u(d, caps(p, (-.03, -.55 + .008*k, z), (-.085, -.57, z), .024, .022), .01)
        d = u(d, caps(p, (-.085, -.57, z), (-.095, -.51, z), .022, .02), .01)
    d = u(d, caps(p, (.0, -.46, .07), (-.06, -.5, .105), .026, .022), .012)
    return d

def malla(f, lo, hi, h, caras):
    ax = [np.arange(a, b, h) for a, b in zip(lo, hi)]
    G = np.stack(np.meshgrid(*ax, indexing='ij'), -1)
    F = np.concatenate([f(G[i:i+16]) for i in range(0, G.shape[0], 16)], 0)
    v, t, _, _ = measure.marching_cubes(F, 0.0, spacing=(h, h, h))
    v = v + V(*lo)
    r = 1.0 - caras / len(t)
    if r > 0:
        v, t = fs.simplify(v.astype(np.float32), t.astype(np.int32), r, agg=4)
    v = v.astype(float)
    e = h * .5
    n = np.stack([f(v + e*np.eye(3)[k]) - f(v - e*np.eye(3)[k]) for k in range(3)], -1)
    n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9
    # triángulos hacia fuera, en el sentido de Godot (horario)
    c = np.cross(v[t[:,1]] - v[t[:,0]], v[t[:,2]] - v[t[:,0]])
    mal = np.einsum('ij,ij->i', c, n[t].mean(1)) > 0
    t[mal] = t[mal][:, [0, 2, 1]]
    return v, n, t

def ss(a, b, x): x = np.clip((x - a) / (b - a), 0, 1); return x*x*(3-2*x)
PAL, MOR = V(.95, .86, .815), V(.895, .745, .675)          # pálido de camiseta y moreno de obra
def pinta(v, que):
    x, y, z = v.T; ax = np.abs(x)
    c = np.tile(PAL, (len(v), 1)); vello = np.zeros(len(v))
    if que == 'cuerpo':
        # camiseta de tirantes marcada a sol
        tir = ss(.02, -.02, np.maximum(ax - .44 - .1*np.clip(.95 - y, -1, 1), y - (1.10 - 1.1*np.clip(ax - .16, -1, .0)**2 - .35*np.clip(.2 - ax, 0, 1))))
        moreno = 1 - tir
        moreno = np.where(ax > .52, 1.0, moreno)
        c = c*(1-moreno)[:,None] + MOR*moreno[:,None]
        for s in (-1, 1):
            q = np.linalg.norm((v - V(s*.315, .775, .47)) / V(.062, .055, .07), axis=1)
            k = ss(1.15, .8, q)[:,None]; c = c*(1-k) + V(.78, .55, .50)*k
        pel = np.exp(-(x/.2)**2 - ((y-.93)/.2)**2) * (z > .12) + .7*np.exp(-(x/.07)**2 - ((y-.6)/.28)**2) * (z > .3)
        vello = np.maximum(vello, np.clip(pel, 0, 1)*0)
        vello = np.where((ax > .8) & (z > .1), 0, vello)
        k = ss(.35, .1, y)[:,None]*.25; c = c*(1-k) + V(.9,.68,.62)*k
    elif que == 'cabeza':
        c = np.tile(MOR*1.04, (len(v), 1))
        def roj(cx, cy, cz, r, f, col=V(.86, .53, .47)):
            global _; k = (np.exp(-((ax-cx)**2 + (y-cy)**2 + (z-cz)**2) / r**2) * f)[:,None]
            return c*(1-k) + col*k
        c = roj(0, 1.6, .33, .075, .75); c = roj(.15, 1.59, .2, .09, .6); c = roj(.25, 1.64, 0, .06, .45)
        c = roj(0, 1.86, .1, .16, .3)
        for yy in (1.425,):      # pliegue de la papada
            k = (np.exp(-((y-yy)/.012)**2) * (z > .1) * .2)[:,None]; c = c*(1-k) + V(.72,.5,.44)*k
        k = (ss(1.33, 1.2, y)*.7)[:,None]; c = c*(1-k) + MOR*k
        # barba de cuatro días y corona de pelo
        barba = ss(1.605, 1.56, y + .25*np.clip(.1-z, 0, 1)*0) * ss(1.30, 1.40, y) * ss(-.05, .06, z)
        barba = np.maximum(barba, ss(.028, .012, np.abs(y-1.568)) * (ax < .1) * (z > .22))
        vello = np.clip(barba, 0, 1)*.8
        cor = ss(.075, -.0, z) * ss(1.50, 1.54, y) * ss(1.79, 1.70, y + .0*z)
        pel = cor > .5
        vello = np.where(pel, 0, vello)      # calvo del todo
        # boca por dentro y labios
        m = np.maximum(elip(v, (0, 1.515, .27), (.115, .062, .10)), -elip(v, (0, 1.572, .30), (.16, .05, .16)))
        k = ss(.006, -.004, m)[:,None]; c = c*(1-k) + V(.22,.03,.04)*k; vello = np.where(m < .008, 0, vello)
        k = (ss(.02, .008, m) * ss(-.004, .006, m) * .7)[:,None]; c = c*(1-k) + V(.76,.45,.42)*k
    else:
        c = np.tile(MOR, (len(v), 1)); vello = np.full(len(v), 0)
        if que == 'ante': vello = np.where(y < -.46, 0, vello)
    return np.clip(c, 0, 1), vello

out = {}
for nom, f, lo, hi, h, car, q in [
    ('tronco', lambda p: u(tronco(p), brazo_quieto(p), .09), (-1.0, .15, -.8), (1.2, 1.42, .95), .024, 2000, 'cuerpo'),
    ('cabeza', cabeza, (-.42, 1.1, -.42), (.42, 1.98, .46), .0105, 2600, 'cabeza'),
    ('brazo', brazo, (-.25, -.7, -.25), (.25, .25, .25), .025, 300, 'brazo'),
    ('ante', ante, (-.2, -.68, -.2), (.2, .2, .2), .012, 460, 'ante')]:
    v, n, t = malla(f, lo, hi, h, car)
    c, ve = pinta(v, q)
    print(nom, len(v), len(t))
    out[nom] = {'v': np.round(v, 4).ravel().tolist(), 'n': np.round(n, 3).ravel().tolist(), 'c': np.round(c, 3).ravel().tolist(), 'h': np.round(ve, 3).tolist(), 't': t.ravel().tolist()}
json.dump(out, open('/tmp/senor.json', 'w'))
