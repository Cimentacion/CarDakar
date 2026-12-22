# Esculpe con campos de distancia los caballos, el cochero y los legionarios. Deja /tmp/figuras.json;
# luego: godot --headless --path . --script res://pruebas/figuras.gd  →  modelos/fig_*.res
# El alfa del color del vértice es el brillo: 0 tela o piel mate · 0,5 pelo de caballo o cuero · 1 metal
import numpy as np, json, sys
sys.path.insert(0, __file__.rsplit('/', 1)[0])
import importlib.util
src = open(__file__.rsplit('/', 1)[0] + '/senor.py').read().split('def tronco(p):')[0]; exec(src)
from skimage import measure
import fast_simplification as fs

def capas(p, pts, k=.05):
    """Cadena de cápsulas por puntos [(x,y,z,r)…] fundidas"""
    d = None
    for a, b in zip(pts[:-1], pts[1:]):
        q = caps(p, a[:3], b[:3], a[3], b[3]); d = q if d is None else u(d, q, k)
    return d
def caja(p, c, h, r):
    q = np.abs(p - V(*c)) - (V(*h) - r); return np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - r
def malla(f, lo, hi, h, caras):
    ax = [np.arange(a, b, h) for a, b in zip(lo, hi)]; G = np.stack(np.meshgrid(*ax, indexing='ij'), -1)
    F = np.concatenate([f(G[i:i+16]) for i in range(0, G.shape[0], 16)], 0); v, t, _, _ = measure.marching_cubes(F, 0.0, spacing=(h, h, h)); v = v + V(*lo)
    r = 1.0 - caras / len(t)
    if r > 0: v, t = fs.simplify(v.astype(np.float32), t.astype(np.int32), r, agg=4)
    v = v.astype(float); e = h * .5
    n = np.stack([f(v + e*np.eye(3)[k]) - f(v - e*np.eye(3)[k]) for k in range(3)], -1); n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9
    c = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); mal = np.einsum('ij,ij->i', c, n[t].mean(1)) > 0; t[mal] = t[mal][:, [0, 2, 1]]
    return v, n, t
def ss(a, b, x): x = np.clip((x - a) / (b - a), 0, 1); return x*x*(3-2*x)
def mix(a, b, k): return a * (1 - k[:, None]) + V(*b) * k[:, None]
def ruido(v, f, s=0): return np.sin(v[:, 0]*f*1.3 + s) * np.sin(v[:, 1]*f + 1.7*s) * np.sin(v[:, 2]*f*1.1 + .6*s)

# ------------------------------------------------------------ caballo (mira a +z, suelo en y = 0)
CUELLO = V(0, 1.42, .62)
def cuerpo_c(p):
    d = elip(p, (0, 1.22, .02), (.325, .355, .82))
    d = u(d, elip(p, (0, 1.24, .52), (.29, .37, .36)), .10)                      # pecho y cruz
    d = u(d, elip(p, (0, 1.16, .74), (.215, .24, .20)), .08)
    d = u(d, elip(p, (0, 1.50, .36), (.09, .12, .28)), .10)
    d = u(d, elip(p, (0, 1.30, -.60), (.31, .33, .36)), .10)                     # grupa
    for s in (-1, 1):
        d = u(d, elip(p, (s*.17, 1.18, -.72), (.17, .32, .25)), .07)
        d = u(d, elip(p, (s*.17, 1.10, .58), (.13, .30, .19)), .06)
        d = u(d, elip(p, (s*.12, 1.05, .82), (.10, .14, .08)), .05)
    d = u(d, elip(p, (0, 1.10, -.18), (.27, .24, .42)), .10)
    d = u(d, caps(p, (0, 1.40, .50), (0, 1.62, .78), .22, .185), .12)            # arranque del cuello
    return d
def cabeza_c(p):         # origen en CUELLO; el cuello sube arqueado y la cabeza cae
    d = capas(p, [(0, -.02, -.02, .235), (0, .22, .16, .195), (0, .44, .30, .155), (0, .62, .38, .125)], .10)
    d = u(d, elip(p, (0, .28, .02), (.06, .26, .16)), .08)
    d = u(d, elip(p, (0, .66, .46), (.105, .125, .15)), .06)                     # nuca y frente
    for s in (-1, 1): d = u(d, elip(p, (s*.045, .57, .50), (.06, .12, .115)), .04)      # quijada
    d = u(d, capas(p, [(0, .63, .55, .098), (0, .50, .73, .072), (0, .39, .86, .066)], .05), .05)
    d = u(d, elip(p, (0, .365, .885), (.072, .062, .066)), .035)
    d = u(d, elip(p, (0, .325, .865), (.045, .035, .045)), .02)                  # belfo de abajo
    for s in (-1, 1):
        d = u(d, elip(p, (s*.088, .665, .545), (.03, .032, .045)), .025)         # arco del ojo
        d = res(d, elip(p, (s*.066, .385, .93), (.018, .022, .02)), .015)        # ollares
        d = u(d, caps(p, (s*.055, .76, .42), (s*.075, .90, .43), .038, .010), .03)       # orejas
    return d
def crin(p):
    d = capas(p, [(0, .06, -.20, .05), (0, .30, -.05, .066), (0, .52, .10, .066), (0, .72, .27, .058), (0, .80, .42, .035)], .05)
    for k in range(7):
        t = k / 6; y = .16 + .56 * t; z = -.12 + .36 * t
        d = u(d, caps(p, (.02, y + .04, z), (.135 - .02*t, y - .20 + .03*(k % 2), z + .03), .05, .018), .03)
    d = u(d, caps(p, (0, .80, .46), (.015, .66, .60), .035, .015), .03)          # flequillo
    return d
def cola_c(p):           # origen en la penca
    d = capas(p, [(0, 0, .04, .05), (0, .02, -.08, .055), (0, -.16, -.20, .085), (0, -.48, -.25, .095), (0, -.82, -.24, .055), (0, -.98, -.22, .012)], .06)
    for s in (-1, 1): d = u(d, capas(p, [(s*.03, -.1, -.17, .05), (s*.07, -.45, -.22, .05), (s*.05, -.84, -.27, .010)], .04), .02)
    return d
# patas: el origen es la articulación; cuelgan hacia −y. Delante: codo a 1,06 y rodilla a 0,55. Detrás: cadera a 1,08 y corvejón a 0,58
def brazo_c(p): return u(capas(p, [(0, .06, 0, .125), (0, -.14, 0, .098), (0, -.36, .01, .062), (0, -.50, .012, .058)], .05), elip(p, (0, -.51, .016), (.055, .06, .058)), .03)
def cana_c(p):           # rodilla → casco
    d = capas(p, [(0, .02, 0, .054), (0, -.10, -.005, .038), (0, -.32, -.008, .036), (0, -.40, -.004, .048), (0, -.47, .035, .042)], .03)
    d = u(d, elip(p, (0, -.40, -.035), (.036, .04, .035)), .02); return u(d, casco_c(p, -.55, .05), .012)
def casco_c(p, y, z):
    r = np.hypot(p[..., 0], (p[..., 2] - z) * .92); yy = p[..., 1] - y; return np.maximum(r - (.078 - .22 * (yy - .04)), np.maximum(yy - .075, -yy)) * .9
def muslo_c(p): return u(capas(p, [(0, .04, 0, .17), (0, -.14, .05, .15), (0, -.32, .02, .092), (0, -.48, -.075, .055)], .06), elip(p, (0, -.50, -.09), (.045, .07, .06)), .03)
def cana_t(p):           # corvejón → casco
    d = capas(p, [(0, .03, -.01, .052), (0, -.12, .005, .042), (0, -.36, .012, .038), (0, -.44, .018, .050), (0, -.51, .058, .043)], .03)
    d = u(d, elip(p, (0, -.44, -.018), (.037, .042, .036)), .02); return u(d, casco_c(p, -.58, .072), .012)

ALAZAN, OSCURO, CASCO_, CLARO = V(.54, .31, .185), V(.10, .078, .072), V(.13, .11, .10), V(.86, .82, .76)
def pinta_c(v, que):
    c = np.tile(ALAZAN, (len(v), 1)) * (1 + .10 * ruido(v, 5)[:, None] + .05 * ruido(v, 17, 2)[:, None]); g = np.full(len(v), .5)
    x, y, z = v.T
    if que == 'cuerpo': c = mix(c, ALAZAN * .62, ss(1.06, .86, y)); c = mix(c, ALAZAN * 1.25, ss(1.36, 1.56, y) * .35)
    if que == 'cabeza':
        c = mix(c, OSCURO, ss(.70, .92, z) * .85); c = mix(c, CLARO, ss(.036, .022, np.abs(x)) * ss(.40, .46, z + .2*y) * ss(.47, .52, y) * ss(.47, .54, z) * ss(-.03, .0, (y - .63) + .72 * (z - .55) + .06))
        for s in (-1, 1): q = np.linalg.norm((v - V(s*.108, .665, .555)) / V(.022, .022, .026), axis=1); k = ss(1.15, .9, q); c = mix(c, (.015, .01, .01), k); g = np.where(k > .5, 1.0, g)
        c = mix(c, OSCURO, ss(.86, .90, y))
    if que in ('crin', 'cola'): c = np.tile(OSCURO, (len(v), 1)) * (1 + .5 * np.sin(x*90 + z*60)[:, None] * .5)
    if que in ('brazo', 'muslo'): c = mix(c, OSCURO, ss(-.28, -.50, y))
    if que == 'cana': c = np.tile(OSCURO, (len(v), 1)); c = mix(c, CLARO, ss(-.33, -.39, y)); c = mix(c, CASCO_, ss(-.485, -.50, y)); g = np.where(y < -.49, .8, .5)
    if que == 'canat': c = np.tile(OSCURO, (len(v), 1)); c = mix(c, CLARO, ss(-.34, -.42, y)); c = mix(c, CASCO_, ss(-.515, -.53, y)); g = np.where(y < -.52, .8, .5)
    return c, g

# ------------------------------------------------------------ cochero sentado (origen en el asiento, mira a +z)
def busto(p):
    p = p.copy(); p[..., 1] = p[..., 1] + .05 * ss(.585, .68, p[..., 1])          # cuello corto
    p = p * V(1, 1, 1)
    d = elip(p, (0, .14, .02), (.22, .16, .19)); d = u(d, elip(p, (0, .34, .02), (.205, .22, .155)), .08); d = u(d, elip(p, (0, .52, -.01), (.225, .13, .135)), .07)
    for s in (-1, 1): d = u(d, elip(p, (s*.215, .565, -.01), (.09, .08, .09)), .05)
    d = u(d, caps(p, (0, .60, -.01), (0, .74, .015), .072, .062), .04)
    d = u(d, elip(p, (0, .85, .022), (.102, .135, .118)), .025); d = u(d, elip(p, (0, .77, .062), (.078, .055, .074)), .03)
    for s in (-1, 1): d = res(d, elip(p, (s*.04, .868, .142), (.026, .016, .02)), .014); d = u(d, elip(p, (s*.052, .815, .10), (.035, .03, .03)), .02)
    d = u(d, elip(p, (0, .845, .143), (.021, .036, .03)), .014)
    for s in (-1, 1): d = u(d, elip(p, (s*.104, .84, .012), (.015, .036, .026)), .01)       # orejas
    return d
def piernas(p):
    d = None
    for s in (-1, 1):
        q = capas(p, [(s*.10, .09, .02, .115), (s*.14, .10, .40, .088), (s*.145, .08, .46, .082), (s*.14, -.36, .54, .058)], .05); q = u(q, elip(p, (s*.14, -.435, .62), (.052, .05, .13)), .025); d = q if d is None else u(d, q, .02)
    return d
def brazo_h(p): return caps(p, (0, 0, 0), (0, -.29, 0), .072, .055)
def ante_h(p): return u(capas(p, [(0, 0, 0, .056), (0, -.24, 0, .036)], .02), elip(p, (0, -.30, .008), (.036, .052, .042)), .02)
PIEL = V(.93, .72, .59)
def pinta_h(v, que):
    v = v.copy(); v[:, 1] += (.05 * ss(.585, .68, v[:, 1] + .02)) if que == 'busto' else 0; x, y, z = v.T; g = np.zeros(len(v)); BL, GR = V(.95, .95, .93), V(.33, .34, .38)
    if que == 'busto':
        c = np.tile(BL, (len(v), 1)); c = mix(c, PIEL, ss(.655, .67, y)); c = mix(c, (.93, .93, .90), ss(.045, .03, np.abs(y - .655)) * (np.abs(x) < .2) * ss(.12, .1, np.hypot(x, z)))
        c = mix(c, (.14, .12, .12), ss(.17, .15, y) * 1.0)                      # fajín
        c = mix(c, (.72, .1, .1), ss(.05, .04, np.abs(y - .20)))
        ch = ss(.05, .07, np.abs(x) + .10*np.clip(.5 - y, 0, 1)) * ss(.24, .26, y) * ss(.60, .58, y) * (np.hypot(x / 1.05, 0) < .19); c = mix(c, (.16, .17, .2), ch)          # chalequillo
        pel = np.maximum(ss(.845, .87, y - .62*z) * (y > .76), ss(.088, .096, np.abs(x)) * ss(-.02, .0, z) * ss(.05, .03, z) * (y > .80)); c = mix(c, (.16, .12, .10), pel)
        c = mix(c, (.85, .45, .38), np.exp(-((np.abs(x) - .05)**2 + (y - .815)**2 + (z - .11)**2) / .022**2) * .5)
    elif que == 'piernas': c = np.tile(GR, (len(v), 1)); c = mix(c, (.10, .07, .05), ss(-.12, -.16, y)); g = np.where(y < -.14, .55, 0)
    elif que == 'brazo': c = np.tile(BL, (len(v), 1))
    else: c = np.tile(BL, (len(v), 1)); c = mix(c, PIEL, ss(-.215, -.235, y))
    return c, g

# ------------------------------------------------------------ legionario (de pie, suelo en 0, mira a +z)
CADERA_L = .86
def legio(p):            # torso con lórica, faldellín, cabeza y casco; los brazos van arriba sujetando el escudo
    d = elip(p, (0, 1.20, 0), (.215, .27, .155)); d = u(d, elip(p, (0, 1.36, -.005), (.24, .15, .15)), .06)
    f = np.maximum(np.hypot(p[..., 0] / 1.12, p[..., 2]) - (.165 + .30 * (1.02 - p[..., 1])), np.maximum(p[..., 1] - 1.04, .66 - p[..., 1])) * .8          # faldellín
    pli = .012 * np.sin(np.arctan2(p[..., 0], p[..., 2]) * 14); d = u(d, f + pli, .03)
    for k in range(5):
        y = 1.10 + k * .062; d = np.minimum(d, np.maximum(elip(p, (0, y - .02, 0), (.236, .10, .176)), np.maximum(p[..., 1] - y - .012, y - .038 - p[..., 1])))
    for s in (-1, 1):
        for k in range(3): d = np.minimum(d, elip(p, (s*(.20 + .028*k), 1.47 - .04*k, 0), (.075, .036, .125 - .012*k)))
        d = u(d, capas(p, [(s*.27, 1.42, .0, .06), (s*.34, 1.30, .14, .048), (s*.24, 1.46, .28, .038)], .03), .03)
    d = u(d, caps(p, (0, 1.48, 0), (0, 1.60, .01), .066, .06), .03); d = u(d, elip(p, (0, 1.69, .02), (.088, .115, .105)), .02)
    d = u(d, elip(p, (0, 1.685, .128), (.018, .032, .022)), .012)
    h = np.maximum(elip(p, (0, 1.74, .005), (.122, .125, .135)), 1.70 - p[..., 1] + .0); d = np.minimum(d, h)
    d = np.minimum(d, np.maximum(elip(p, (0, 1.665, -.10), (.15, .05, .15)), p[..., 2] + .02))                                  # cubrenucas
    d = np.minimum(d, caja(p, (0, 1.735, .135), (.118, .012, .035), .008))
    for s in (-1, 1): d = np.minimum(d, elip(p, (s*.093, 1.645, .045), (.022, .075, .055)))                                 # carrilleras
    d = np.minimum(d, elip(p, (0, 1.87, .005), (.02, .03, .02)))
    return d
def muslo_l(p): return capas(p, [(0, .0, 0, .092), (0, -.20, .01, .078), (0, -.40, .0, .056)], .04)
def pierna_l(p):
    d = capas(p, [(0, .0, 0, .056), (0, -.13, -.018, .060), (0, -.33, .0, .036)], .04); return u(d, elip(p, (0, -.415, .05), (.045, .035, .115)), .03)
ROJO, HIERRO, CUERO, LATON = V(.72, .10, .08), V(.66, .69, .74), V(.36, .20, .11), V(.86, .64, .24)
def pinta_l(v, que):
    x, y, z = v.T; g = np.zeros(len(v)); r = np.hypot(x, z)
    if que == 'torso':
        c = np.tile(ROJO, (len(v), 1)); met = ((y > 1.035) & (y < 1.50) & (np.abs(x) < .275) & ~((np.abs(x) > .25) & (y < 1.36))) ; c[met] = HIERRO; g[met] = 1
        banda = met & (np.abs(((y - 1.10) / .062 + .5) % 1 - .5) < .10) & (y < 1.40); c[banda] = HIERRO * .45
        cint = (y > 1.0) & (y < 1.05) & (np.abs(x) < .24); c[cint] = CUERO; g[cint] = .5
        tir = (y < 1.0) & (y > .74) & (z > .02) & (np.abs(x) < .12) & (np.abs((x / .06 + .5) % 1 - .5) > .18); c[tir] = CUERO; g[tir] = .4
        cara = (y > 1.52) & (y < 1.76); c[cara] = PIEL; g[cara] = 0
        cas = (y > 1.705) | ((y > 1.60) & (z < -.035)) | ((np.abs(x) > .078) & (y > 1.56)); c[cas] = HIERRO * 1.05; g[cas] = 1
        v2 = (np.abs(y - 1.735) < .02) & (z > .10); c[v2] = LATON; g[v2] = 1
        bz = (np.abs(x) > .25) & (y < 1.52) & (y > 1.2) & (z > .03); c[bz] = PIEL; g[bz] = 0
        for s in (-1, 1): c = mix(c, (.04, .03, .03), ss(.017, .009, np.linalg.norm(v - V(s*.034, 1.705, .118), axis=1)))
        pn = (y > 1.845); c[pn] = LATON
        pa = (y > 1.47) & (y < 1.56) & (r < .13); c[pa] = ROJO; g[pa] = 0
    elif que == 'muslo': c = np.tile(PIEL, (len(v), 1)); c = mix(c, ROJO, ss(-.10, -.07, y))
    else:
        c = np.tile(PIEL, (len(v), 1)); tir = (y < -.17) & ((np.abs((y / .075 + .5 * np.sign(x) * z * 8 + .5) % 1 - .5) < .17) | (y < -.415)); c[tir] = CUERO; g[tir] = .4
        esp = (y > -.30) & (z > .025) & (y < .03); c[esp] = LATON; g[esp] = 1
    return c, g

# ------------------------------------------------------------ corazón de dragón (centro en 0)
VENAS = [[(-.27, .13, .15), (-.17, .02, .25), (-.11, -.10, .24), (-.03, -.24, .15), (.02, -.33, .09)], [(.27, .15, .13), (.18, .03, .235), (.10, -.08, .235), (.06, -.22, .15)], [(-.02, .20, .22), (.03, .06, .26), (-.01, -.05, .265), (.05, -.16, .19)],
         [(-.17, .02, .25), (-.25, -.08, .16)], [(.18, .03, .235), (.25, -.06, .12)], [(-.11, -.10, .24), (-.18, -.18, .12)], [(-.29, .05, -.05), (-.2, -.1, -.17), (-.05, -.24, -.12)], [(.3, .08, -.04), (.18, -.08, -.18), (.04, -.2, -.15)]]
def vena(p):
    d = None
    for q in VENAS:
        for a, b in zip(q[:-1], q[1:]): e = caps(p, a, b, .019, .017); d = e if d is None else np.minimum(d, e)
    return d
def corazon(p):
    d = elip(p, (-.09, .0, .0), (.255, .27, .23)); d = u(d, elip(p, (.12, .02, .01), (.205, .24, .21)), .06); d = u(d, caps(p, (-.02, -.05, .01), (.045, -.33, .04), .215, .05), .10)
    d = res(d, caps(p, (.045, .22, .24), (.02, -.30, .17), .012, .010), .05)
    for c, r in (((-.17, .20, .02), (.13, .11, .13)), ((.17, .21, .03), (.12, .10, .12))): d = u(d, elip(p, c, r), .05)
    for q in ([(-.05, .20, .0, .095), (-.09, .34, .0, .085), (-.20, .43, .0, .078), (-.36, .41, .0, .070), (-.46, .37, .0, .072)], [(.06, .21, .05, .085), (.10, .36, .06, .078), (.20, .45, .06, .070), (.42, .43, .05, .068)], [(.0, .22, -.08, .085), (.0, .40, -.10, .075), (.03, .52, -.18, .068), (.05, .55, -.31, .068)]): d = u(d, capas(p, q, .04), .045)
    return u(d, vena(p) - .004, .018)
def pinta_x(v):
    c = np.tile(V(.62, .07, .08), (len(v), 1)) * (1 + .22 * ruido(v, 14)[:, None] + .12 * ruido(v, 41, 1)[:, None]); g = np.ones(len(v)); x, y, z = v.T
    c = mix(c, (.40, .03, .06), ss(-.12, -.30, y) * .7); c = mix(c, (.80, .20, .16), ss(.22, .32, y) * .7); c = mix(c, (.80, .58, .42), np.exp(-((np.abs(ruido(v, 9, 3))) / .10)**2) * ss(.02, .16, y) * ss(.30, .22, y) * .45)
    k = vena(v) < .009; c[k] = (1.0, .52, .10); g[k] = .75
    b = (np.abs(x + .455) < .012) | (np.abs(x - .415) < .012) | (z < -.30); return c, g

P = {
 'corazon': (corazon, (-.58, -.45, -.42), (.52, .66, .34), .0125, 3200, pinta_x),
 'cab_cuerpo': (cuerpo_c, (-.5, .6, -1.15), (.5, 1.95, 1.1), .024, 1500, lambda v: pinta_c(v, 'cuerpo')),
 'cab_cabeza': (cabeza_c, (-.35, -.35, -.35), (.35, .98, 1.02), .015, 1700, lambda v: pinta_c(v, 'cabeza')),
 'cab_crin': (crin, (-.2, -.15, -.32), (.24, .92, .68), .018, 700, lambda v: pinta_c(v, 'crin')),
 'cab_cola': (cola_c, (-.25, -1.05, -.45), (.25, .12, .14), .018, 420, lambda v: pinta_c(v, 'cola')),
 'cab_brazo': (brazo_c, (-.2, -.62, -.2), (.2, .24, .2), .014, 340, lambda v: pinta_c(v, 'brazo')),
 'cab_cana': (cana_c, (-.14, -.6, -.14), (.14, .12, .2), .0095, 420, lambda v: pinta_c(v, 'cana')),
 'cab_muslo': (muslo_c, (-.25, -.65, -.25), (.25, .28, .3), .016, 380, lambda v: pinta_c(v, 'muslo')),
 'cab_canat': (cana_t, (-.14, -.63, -.14), (.14, .12, .22), .0095, 420, lambda v: pinta_c(v, 'canat')),
 'coch_busto': (busto, (-.38, -.08, -.28), (.38, 1.04, .28), .011, 2600, lambda v: pinta_h(v, 'busto')),
 'coch_piernas': (piernas, (-.35, -.54, -.2), (.35, .3, .85), .015, 700, lambda v: pinta_h(v, 'piernas')),
 'coch_brazo': (brazo_h, (-.12, -.4, -.12), (.12, .12, .12), .012, 180, lambda v: pinta_h(v, 'brazo')),
 'coch_ante': (ante_h, (-.1, -.4, -.1), (.1, .1, .1), .009, 260, lambda v: pinta_h(v, 'ante')),
 'leg_torso': (legio, (-.45, .6, -.32), (.45, 1.95, .42), .0125, 3000, lambda v: pinta_l(v, 'torso')),
 'leg_muslo': (muslo_l, (-.16, -.5, -.16), (.16, .14, .16), .014, 160, lambda v: pinta_l(v, 'muslo')),
 'leg_pierna': (pierna_l, (-.12, -.5, -.14), (.12, .1, .22), .010, 300, lambda v: pinta_l(v, 'pierna')),
}
solo = sys.argv[1:]
out = {}
for k, (f, lo, hi, h, n, pin) in P.items():
    if solo and not any(k.startswith(s) for s in solo): continue
    v, nn, t = malla(f, lo, hi, h, n); c, g = pin(v); print(k, len(v), len(t))
    out[k] = dict(v=np.round(v, 4).ravel().tolist(), n=np.round(nn, 3).ravel().tolist(), c=np.round(np.clip(c, 0, 1), 3).ravel().tolist(), g=np.round(g, 2).tolist(), t=t.ravel().tolist())
json.dump(out, open('/tmp/figuras.json', 'w'))
