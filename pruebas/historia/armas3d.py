"""Las armas que se llevan en la mano y las manos que las cogen, esculpidas y pintadas como la gente (gente.py).
+z hacia donde apunta, +y arriba, cero en el puño derecho.  python3 armas3d.py [nombre…]  →  /tmp/gente/fp_*  →  armas.gd → modelos/hi_armas.res"""
import sys, json, time, numpy as np
from gente import *


def cilz(p, c, r, l, k=.0006): q = p - V(*c); d = np.stack([np.hypot(q[:, 0], q[:, 1]) - r + k, np.abs(q[:, 2]) - l + k], 1); return np.linalg.norm(np.maximum(d, 0), axis=1) + np.minimum(d.max(1), 0) - k
def cily(p, c, r, l, k=.0006): return cilz(p[:, [0, 2, 1]], (c[0], c[2], c[1]), r, l, k)
def cilx(p, c, r, l, k=.0006): return cilz(p[:, [2, 1, 0]], (c[2], c[1], c[0]), r, l, k)
def gira_x(p, c, a): q = p - V(*c); co, s = np.cos(a), np.sin(a); return np.stack([q[:, 0], q[:, 1] * co - q[:, 2] * s, q[:, 1] * s + q[:, 2] * co], 1)
def chata(f, k): return lambda p: f(p / [k, 1, 1]) * min(1, k)          # más estrecha de lado a lado


# ------------------------------------------------------------------ colores

def acero(col, grano=.10, gasta=.55, raya=.06):
    col = np.asarray(col, float)
    def c(p, n, f=None):
        o = col[None] * (1 + grano * fbm(p, 120, 3)[:, None] + raya * fbm(p * [6, 6, .7], 300, 2)[:, None]); m = np.clip(fbm(p, 45, 3, 5) - .25, 0, 1)[:, None]; o = o * (1 - .30 * m) + np.array([.26, .15, .08]) * .30 * m
        if f is not None:          # en los cantos el pavón se ha ido
            e = np.clip(1 + f(p - n * .0016) / .0016, 0, 1); k = (ss_(e, .18, .50) * gasta * np.clip(.65 + .6 * fbm(p, 80, 2, 9), 0, 1))[:, None]; o = o * (1 - k) + np.array([.62, .61, .58]) * k
        return np.clip(o, 0, 1), np.zeros(len(p))
    return c
def nogal(col, eje=2):
    col = np.asarray(col, float)
    def c(p, n, f=None):
        q = p.copy(); q[:, eje] *= .12; a = fbm(q, 90, 3); v = np.sin(p[:, 1] * 520 + 9 * fbm(q, 40, 2) + p[:, 0] * 300); o = col[None] * (1 + .30 * a[:, None] + .14 * v[:, None]); g = np.clip(fbm(p, 30, 3, 3), 0, 1)[:, None]; o = o * (1 - .35 * g)
        if f is not None: e = np.clip(1 + f(p - n * .002) / .002, 0, 1); k = (ss_(e, .25, .6) * .4)[:, None]; o = o * (1 - k) + np.minimum(1, col * 1.9 + .06) * k
        return np.clip(o, 0, 1), np.zeros(len(p))
    return c
def laton(p, n, f=None): return np.clip(np.array([.80, .60, .26])[None] * (1 + .14 * fbm(p, 160, 3)[:, None]), 0, 1), np.zeros(len(p))
def plano(col):
    def c(p, n, f=None): return np.clip(np.asarray(col, float)[None] * (1 + .10 * fbm(p, 200, 3)[:, None]), 0, 1), np.zeros(len(p))
    return c
PAVON, GRIS_, NOG = acero((.155, .165, .20)), acero((.44, .44, .45)), nogal((.40, .20, .10))


# ------------------------------------------------------------------ armas: {parte: {pieza: (campo, color, brillo)}}

def revolver():
    C_ = {}; yb = .070
    def marco(p):
        d = caja(p, (0, .056, .036), (.0135, .0275, .040), .005); d = res(d, caja(p, (0, .0545, .0455), (.03, .0215, .0235), .002), .001); d = u(d, caja(p, (0, .030, .030), (.0115, .010, .036), .005), .004)          # puente, hueco del tambor y base
        d = u(d, caja(p, (0, .058, .0155), (.0165, .024, .0065), .006), .003); d = u(d, caps(p, (0, .045, .002), (0, .030, -.010), .012, .012), .008)          # escudo de atrás y arranque de la culata
        d = u(d, caja(p, (0, .078, .038), (.0075, .0060, .040), .002), .002); return res(d, caja(p, (0, .0850, .030), (.0016, .003, .06), .0005), .0005)          # puente de arriba con su ranura de mira
    def guarda(p): q = p - V(0, .0135, .0335); r = np.hypot(q[:, 1] / 1.0, q[:, 2] / 1.25); return np.sqrt((r - .0185) ** 2 + (q[:, 0] / 1.9) ** 2) - .0023
    def gatillo(p): return np.minimum(caps(p, (0, .024, .034), (0, .012, .0375), .0026, .0022), caps(p, (0, .012, .0375), (0, .004, .0345), .0022, .0017))
    def canon(p): d = cilz(p, (0, yb, .150), .0092, .073, .001); d = u(d, cilz(p, (0, yb, .081), .0120, .009, .002), .003); d = u(d, cilz(p, (0, .0535, .121), .0062, .050, .002), .003); d = u(d, caja(p, (0, .0615, .121), (.0035, .006, .049), .001), .002); return res(d, cilz(p, (0, yb, .225), .0056, .03, .0003), .0004)
    def mira(p): q = p - V(0, .0835, .214); return np.maximum(np.maximum(np.hypot(q[:, 1] + .006, q[:, 2] + .004) - .0125, np.abs(q[:, 0]) - .0015), -.012 - q[:, 1])
    def varilla(p): return u(cilz(p, (0, .0535, .171), .0032, .009, .0008), cilz(p, (0, .0535, .179), .0052, .003, .001), .001)
    cu = chata(lambda p: capas(p, [(0, .040, -.006, .0165), (0, .008, -.011, .0165), (0, -.022, -.020, .0180), (0, -.052, -.034, .0205)], .012), .80)
    def cacha(p): d = cu(p); d = np.maximum(d, -(p[:, 1] + .064 + .30 * (p[:, 2] + .034))); return np.maximum(d, -(np.abs(p[:, 0]) - .0042))
    def espina(p): d = cu(p) - .0004; d = np.maximum(d, -(p[:, 1] + .066 + .30 * (p[:, 2] + .034))); return np.maximum(d, np.abs(p[:, 0]) - .0040)
    def medalla(p): return np.minimum(cilx(p, (.0135, .012, -.0105), .0055, .0016, .0004), cilx(p, (-.0135, .012, -.0105), .0055, .0016, .0004))
    def tornillos(p): d = None; 
    def tornillos(p):
        d = None
        for z, y in ((.008, .034), (.030, .032), (.056, .032)):
            for s in (-1, 1): a = res(cilx(p, (s * .0117, y, z), .0030, .0010, .0003), caja(p, (s * .0130, y, z), (.0008, .0005, .004), .0001), .0002); d = a if d is None else np.minimum(d, a)
        return d
    C_["cuerpo"] = dict(marco=(marco, PAVON, .75), guarda=(guarda, PAVON, .7), gatillo=(gatillo, GRIS_, .8), canon=(canon, PAVON, .8), mira=(mira, GRIS_, .6), varilla=(varilla, GRIS_, .8), cacha=(cacha, nogal((.42, .20, .09), 1), .35), espina=(espina, PAVON, .7), medalla=(medalla, laton, .8), tornillos=(tornillos, GRIS_, .8))
    def tambor(p):          # cero en su eje
        d = cilz(p, (0, 0, 0), .0213, .0205, .0016)
        for i in range(6):
            a = i * np.pi / 3; x, y = np.sin(a), np.cos(a); d = res(d, cilz(p, (x * .0135, y * .0135, -.001), .0058, .03, .0003), .0004); b = a + np.pi / 6; d = res(d, elip(p, (np.sin(b) * .0243, np.cos(b) * .0243, .009), (.0052, .0052, .017)), .001)
        return res(u(d, cilz(p, (0, 0, .0215), .0055, .003, .0008), .001), cilz(p, (0, 0, -.023), .0035, .006, .0003), .0004)
    def vainas(p):
        d = None
        for i in range(6): a = i * np.pi / 3; q = cilz(p, (np.sin(a) * .0135, np.cos(a) * .0135, -.0205), .0066, .0010, .0003); q = res(q, cilz(p, (np.sin(a) * .0135, np.cos(a) * .0135, -.0217), .0022, .0006, .0001), .0001); d = q if d is None else np.minimum(d, q)
        return d
    C_["tambor"] = dict(tambor=(tambor, PAVON, .8))
    C_["percutor"] = dict(perc=(lambda p: np.maximum(u(caps(p, (0, 0, 0), (0, .022, -.004), .0050, .0045), capas(p, [(0, .020, -.003, .0042), (0, .030, -.013, .0034), (0, .031, -.022, .0036)], .003), .003), np.abs(p[:, 0]) - .0038), GRIS_, .8))          # cero en su eje
    return C_


def culata(p, alto=.016):          # cola, cuello y culata: un solo bulto que va ensanchando, sin nudos
    z = p[:, 2]; zs = [-.345, -.300, -.250, -.190, -.130, -.075, -.030, .010, .060]; cy = np.interp(z, zs, [-.050, -.047, -.0425, -.0345, -.0245, -.0135, -.0035, .006, .018]); ry = np.interp(z, zs, [.060, .0585, .0545, .0455, .0345, .0250, .0205, .0195, .0215]); rx = np.interp(z, zs, [.0230, .0230, .0225, .0210, .0190, .0172, .0160, .0160, .0185])
    f = lambda w, k: w; r = ((np.abs(p[:, 0]) / rx) ** 2.3 + (np.abs(p[:, 1] - cy) / ry) ** 2.3) ** (1 / 2.3); return (r - 1) * np.minimum(rx, ry) * .8


def escopeta():
    C_ = {}; yb = .034; zb = .105
    def madera(p): d = culata(p); return np.maximum(np.maximum(d, -.318 - p[:, 2] + .05 * (p[:, 1] + .04)), p[:, 2] - .058)
    def cantonera(p): d = culata(p) + .0008; return np.maximum(np.maximum(d, p[:, 2] + .318 - .05 * (p[:, 1] + .04)), -.330 - p[:, 2] + .05 * (p[:, 1] + .04))
    def bascula(p): d = caja(p, (0, .026, .080), (.0215, .0235, .030), .006); d = u(d, caja(p, (0, .006, .100), (.017, .010, .026), .004), .004); return res(d, caja(p, (0, .050, .128), (.05, .034, .030), .001), .0006) if False else d
    def guarda(p): q = p - V(0, -.018, .078); r = np.hypot(q[:, 1] / 1.0, q[:, 2] / 1.55); return np.sqrt((r - .0185) ** 2 + (q[:, 0] / 2.0) ** 2) - .0024
    def gatillos(p): return np.minimum(caps(p, (0, .002, .070), (0, -.018, .074), .0026, .0022), caps(p, (0, .002, .086), (0, -.017, .090), .0026, .0022))
    def palanca(p): return u(caja(p, (0, .0515, .062), (.0040, .0022, .016), .0015), elip(p, (0, .0525, .044), (.0065, .0030, .0065)), .002)
    def perros(p):
        d = None
        for s in (-1, 1): a = capas(p, [(s * .0225, .034, .060, .0045), (s * .0225, .050, .052, .0042), (s * .0200, .060, .040, .0040), (s * .0195, .061, .031, .0035)], .003); d = a if d is None else np.minimum(d, a)
        return d
    C_["cuerpo"] = dict(madera=(madera, NOG, .35), cantonera=(cantonera, plano((.10, .08, .07)), .1), bascula=(bascula, GRIS_, .8), guarda=(guarda, PAVON, .7), gatillos=(gatillos, GRIS_, .8), palanca=(palanca, PAVON, .7), perros=(perros, PAVON, .7))
    # los cañones: cero en la bisagra (0, .006, .118)
    o = V(0, .006, .118)
    def canones(p):
        q = p + o; d = np.minimum(cilz(q, (-.0118, yb, .335), .0108, .223, .0012), cilz(q, (.0118, yb, .335), .0108, .223, .0012)); k = np.clip((.20 - (q[:, 2])) / .09, 0, 1); d = d - .0018 * k; d = u(d, caja(q, (0, yb, .335), (.006, .0045, .222), .001), .004); d = u(d, caja(q, (0, yb - .004, .124), (.019, .012, .012), .004), .004)
        for s in (-1, 1): d = res(d, cilz(q, (s * .0118, yb, .335), .0086, .30, .0003), .0004)
        return d
    def banda_(p): q = p + o; return u(caja(q, (0, yb + .0118, .33), (.0030, .0020, .215), .0008), caja(q, (0, yb + .0118, .33), (.0048, .0008, .215), .0004), .001)
    def punto(p): q = p + o; return elip(q, (0, yb + .0155, .545), (.0022, .0022, .0022))
    def guardamano(p): q = p + o; d = chata(lambda w: capas(w, [(0, yb - .014, .150, .0175), (0, yb - .016, .230, .0200), (0, yb - .014, .310, .0165), (0, yb - .010, .345, .0100)], .012), 1.12)(q); return np.maximum(np.maximum(d, .136 - q[:, 2]), q[:, 1] - yb + .002)
    C_["canones"] = dict(canones=(canones, PAVON, .8), banda=(banda_, PAVON, .7), punto=(punto, laton, .9), guardamano=(guardamano, NOG, .35)); return C_


def rifle():
    C_ = {}; yb = .048
    def madera(p): d = culata(p); return np.maximum(np.maximum(d, -.318 - p[:, 2] + .05 * (p[:, 1] + .04)), p[:, 2] - .050)
    def cantonera(p): d = culata(p) + .0006; return np.maximum(np.maximum(d, p[:, 2] + .318 - .05 * (p[:, 1] + .04)), -.326 - p[:, 2] + .05 * (p[:, 1] + .04))
    def cajon(p): d = caja(p, (0, .030, .110), (.0150, .0300, .065), .004); d = u(d, caja(p, (0, .018, .052), (.0135, .018, .012), .006), .006); d = res(d, caja(p, (-.016, .040, .118), (.004, .0085, .020), .002), .0006); return res(d, caja(p, (0, .066, .108), (.0070, .010, .030), .002), .0008)          # ventanas de carga y de expulsión
    def cerrojo(p): return caja(p, (0, .052, .110), (.0062, .0062, .045), .002)
    def canon(p): d = u(cilz(p, (0, yb, .420), .0098, .250, .001), cilz(p, (0, yb - .0215, .395), .0088, .222, .001), .002); return res(d, cilz(p, (0, yb, .68), .0050, .03, .0003), .0004)
    def abraz(p): d = None; 
    def abraz(p):
        a = caja(p, (0, yb - .010, .330), (.0195, .0245, .006), .008); b = caja(p, (0, yb - .010, .585), (.0125, .0235, .006), .008); return np.minimum(a, b)
    def guardamano(p): d = chata(lambda w: capas(w, [(0, yb - .019, .180, .0205), (0, yb - .020, .260, .0215), (0, yb - .018, .328, .0190)], .015), 1.0)(p); return np.maximum(np.maximum(d, .174 - p[:, 2]), np.maximum(p[:, 2] - .328, p[:, 1] - yb + .002))
    def miras(p): return np.minimum(caja(p, (0, yb + .0140, .655), (.0012, .0055, .007), .0006), res(caja(p, (0, yb + .0125, .215), (.0075, .0050, .004), .001), caja(p, (0, yb + .0175, .215), (.0018, .0035, .01), .0003), .0004))
    C_["cuerpo"] = dict(madera=(madera, NOG, .35), cantonera=(cantonera, laton, .7), cajon=(cajon, acero((.50, .40, .22), .08, .5), .8), cerrojo=(cerrojo, GRIS_, .9), canon=(canon, PAVON, .8), abraz=(abraz, GRIS_, .7), guardamano=(guardamano, NOG, .35), miras=(miras, PAVON, .6))
    def palanca(p):          # cero en su eje (0, .004, .120)
        q = p + V(0, .004, .120); a = q - V(0, -.030, .050); r = np.sqrt((a[:, 1] / .024) ** 2 + (a[:, 2] / .046) ** 2); d = np.sqrt(((r - 1) * .028) ** 2 + (a[:, 0] / 1.7) ** 2) - .0030; d = u(d, caps(q, (0, -.006, .060), (0, .004, .120), .0050, .0055), .004); return np.minimum(d, np.maximum(caps(q, (0, .004, .078), (0, -.017, .084), .0026, .0022), -1))
    C_["palanca"] = dict(palanca=(palanca, PAVON, .75)); return C_


def llave():          # la llave de cruz: se coge por un brazo, que sube por +y
    def f(p):
        c = (0, .175, 0); d = caps(p, (0, -.085, 0), (0, .395, 0), .0078, .0078); d = u(d, caps(p, (0, .175, -.185), (0, .175, .185), .0078, .0078), .006); d = u(d, elip(p, c, (.013, .016, .016)), .005)
        for e, w in (((0, .395, 0), 1), ((0, -.085, 0), 1)): d = u(d, cily(p, e, .0155, .018, .002), .004)
        for z in (-.185, .185): d = u(d, cilz(p, (0, .175, z), .0155, .018, .002), .004)
        d = res(d, cily(p, (0, .410, 0), .0095, .012, .0005), .0006); 
        for z in (-.2, .2): d = res(d, cilz(p, (0, .175, z), .0095, .012, .0005), .0006)
        return d
    return dict(cuerpo=dict(llave=(f, acero((.40, .22, .15), .16, .8, .1), .55)))


def bala(): return dict(cuerpo=dict(vaina=(lambda p: np.minimum(cilz(p, (0, 0, -.004), .0056, .0125, .0006), cilz(p, (0, 0, -.0160), .0064, .0008, .0003)), laton, .9), plomo=(lambda p: np.maximum(elip(p, (0, 0, .0085), (.0054, .0054, .0095)), .006 - p[:, 2]), plano((.36, .35, .36)), .5)))
def cartucho(): return dict(cuerpo=dict(carton=(lambda p: res(cilz(p, (0, 0, .004), .0088, .0300, .0012), cilz(p, (0, 0, .036), .0066, .003, .001), .001), plano((.62, .10, .07)), .25), culote=(lambda p: np.minimum(cilz(p, (0, 0, -.022), .0091, .0090, .0008), cilz(p, (0, 0, -.0305), .0101, .0009, .0003)), laton, .9)))


# ------------------------------------------------------------------ manos con guante y manga

GUA, MAN = (.50, .34, .17), (.56, .54, .45)

def cadena(p, pts, k=.0035):
    d = None
    for a, b in zip(pts[:-1], pts[1:]): q = caps(p, a[:3], b[:3], a[3], b[3]); d = q if d is None else u(d, q, k)
    return d


def mano(dedos_, pulgar, palma, muneca, codo):
    """dedos_ = cuatro cadenas de (x, y, z); palma = puntos gordos; muneca y codo = (x, y, z)"""
    R_ = (.0102, .0098, .0090); mu, co = V(*muneca), V(*codo); ej = (co - mu) / np.linalg.norm(co - mu); L_ = np.linalg.norm(co - mu)
    dd = [[(*q, [.0104, .0102, .0096, .0088, .0080][min(i, 4)]) for i, q in enumerate(d)] for d in dedos_]; pu = [(*q, [.0150, .0125, .0112, .0096][min(i, 3)]) for i, q in enumerate(pulgar)]
    def carne(p):
        d = None
        for c in dd: q = cadena(p, c); d = q if d is None else np.minimum(d, q)          # los dedos, sin pegarse unos a otros
        pa = capas(p, palma, .020); d = u(d, pa, .007); d = u(d, cadena(p, pu, .005), .008); d = u(d, capas(p, [palma[-1], (*mu, .0255), (*(mu + ej * .05), .0270)], .016), .012)
        t = (p - mu) @ ej; return np.maximum(d, t - .045)
    def puno(p): t = (p - mu) @ ej; r = np.linalg.norm(p - mu - t[:, None] * ej, axis=1); return np.maximum(np.abs(r - .0305 - .0006 * np.sin(t * 900)) - .0032, np.abs(t - .018) - .013)
    def manga_(p):
        t = (p - mu) @ ej; w = p - mu - t[:, None] * ej; r = np.linalg.norm(w, axis=1); a = np.arctan2(w @ np.cross(ej, [0, 1, 0]), w[:, 1]); R0 = .0365 + .020 * np.clip(t / .30, 0, 1); f = .0042 * np.sin(t * 95 + 1.7 * np.sin(a)) * np.exp(-((t - .065) / .05) ** 2) + .0028 * np.sin(t * 46 + 2.3 * np.sin(a + .7)) + .0016 * np.sin(a * 3 + t * 30)
        return np.maximum(np.maximum(r - R0 - f, .028 - t), np.maximum(t - L_, -(np.maximum(.0315 - r, 0) + np.maximum(t - .05, 0) * 9 + .001) if False else t - L_)) * .8
    def c_gua(p, n, f=None):
        o, t = cuero(GUA, 0, .35)(p, n); q = p; j = np.full(len(p), 9.0)
        for c in dd:          # costuras de los nudillos y de las puntas
            for i in (1, 2): a = V(*c[i][:3]); b = V(*c[i - 1][:3]); e = (b - a) / max(1e-6, np.linalg.norm(b - a)); j = np.minimum(j, np.abs((p - a) @ e) + 9 * (np.linalg.norm(p - a, axis=1) > .0135))
        o = pon(o, .40 * np.exp(-(j / .0012) ** 2), np.asarray(GUA) * .4); s = .30 * np.clip(fbm(p, 60, 3, 4), 0, 1); return pon(o, s, (.22, .14, .08)), t
    cm = lambda p, n, f=None: tela(MAN, lambda q: np.abs(((q - mu) @ ej) - .040), 0.0, suc=.0)(p + [0, 2.0, 0], n)
    return dict(cuerpo=dict(carne=(carne, c_gua, .10), puno=(puno, lambda p, n, f=None: cuero(np.asarray(GUA) * .7, 0, .3)(p, n), .1), manga=(manga_, cm, .0)))


def d_rev(): return mano([[(-.030, .031, -.010), (-.0285, .031, .024), (-.0125, .0265, .0385), (.0035, .0215, .0375)]] + [[(-.0300, y, -.020), (-.0275, y - .001, .012), (-.0100, y - .002, .0265), (.0120, y - .003, .0215), (.0205, y - .004, .004)] for y in (.0090, -.0120, -.0325)],
                         [(-.006, .018, -.038), (.0165, .026, -.030), (.0220, .034, -.006), (.0200, .035, .016)], [(-.0245, .020, -.022, .0165), (-.0235, -.004, -.027, .0175), (-.0200, -.026, -.033, .0165), (-.0130, -.006, -.042, .0190), (-.0160, -.014, -.058, .0225)], (-.022, -.024, -.082), (-.115, -.165, -.400))
def d_largo(): return mano([[(-.0290, .020, .034), (-.0265, .012, .064), (-.0140, -.002, .0800), (.0010, -.009, .0780)]] + [[(-.0300, .012 - .25 * (.02 - z) * 1.0, z), (-.0270, -.013 - .25 * (.02 - z), z + .006), (-.0060, -.0290 - .25 * (.02 - z), z + .008), (.0180, -.0190 - .25 * (.02 - z), z + .006), (.0235, .0000 - .25 * (.02 - z), z + .002)] for z in (.020, -.002, -.024)],
                           [(-.014, .024, -.030), (.0030, .0330, -.014), (.0200, .0265, .006), (.0235, .0150, .026)], [(-.0300, .018, .026, .0140), (-.0310, .008, .000, .0165), (-.0290, .000, -.026, .0175), (-.0230, .004, -.044, .0200), (-.0270, -.006, -.064, .0225)], (-.033, -.018, -.090), (-.130, -.160, -.400))
def i_apoyo(y=.0): return mano([[(.0160, -.0240 + y, z), (-.0100, -.0285 + y, z + .001), (-.0290, -.0120 + y, z + .001), (-.0285, .0080 + y, z), (-.0230, .0200 + y, z - .002)] for z in (.392, .370, .348, .327)],
                                [(.0270, -.022 + y, .318), (.0330, -.002 + y, .338), (.0310, .014 + y, .362), (.0265, .020 + y, .378)], [(.0150, -.030 + y, .388, .0140), (.0170, -.032 + y, .362, .0160), (.0200, -.033 + y, .336, .0165), (.0270, -.032 + y, .314, .0195), (.0330, -.037 + y, .296, .0225)], (.042, -.045 + y, .274), (.175, -.210 + y, -.010))
def i_pone(): return mano([[(.0400, .010, -.046), (.0340, .0200, -.022), (.0160, .0150, -.004)], [(.0440, -.002, -.044), (.0370, .0060, -.018), (.0160, .0010, -.008)], [(.0450, -.016, -.044), (.0360, -.0140, -.020), (.0220, -.0160, -.024), (.0270, -.0170, -.040)], [(.0440, -.029, -.046), (.0360, -.0290, -.026), (.0250, -.0280, -.032), (.0290, -.0280, -.046)]],
                          [(.0290, -.030, -.060), (.0160, -.0290, -.034), (.0020, -.0150, -.008)], [(.0460, .004, -.058, .0150), (.0480, -.012, -.060, .0165), (.0460, -.028, -.062, .0155), (.0440, -.020, -.082, .0220)], (.050, -.032, -.108), (.165, -.185, -.390))
def d_puno(): return mano([[(-.0290, y, -.016), (-.0240, y - .001, .013), (-.0040, y - .002, .0210), (.0140, y - .003, .0120), (.0135, y - .004, -.006)] for y in (.031, .010, -.011, -.031)], [(-.004, .024, -.032), (.0170, .026, -.018), (.0200, .020, .004), (.0080, .016, .022)], [(-.0240, .026, -.020, .0160), (-.0230, .002, -.024, .0175), (-.0200, -.024, -.028, .0165), (-.0120, -.002, -.036, .0190), (-.0160, -.008, -.054, .0225)], (-.022, -.018, -.080), (-.115, -.150, -.400))


TODO_ = dict(revolver=(revolver, .0011, dict(cuerpo=3400, tambor=900, percutor=260), 1024, 1), escopeta=(escopeta, .0019, dict(cuerpo=2600, canones=1500), 1024, 1), rifle=(rifle, .0019, dict(cuerpo=3400, palanca=420), 1024, 1), llave=(llave, .0022, dict(cuerpo=900), 256, 1), bala=(bala, .0007, dict(cuerpo=260), 128, 1), cartucho=(cartucho, .0011, dict(cuerpo=260), 128, 1),
             d_rev=(d_rev, .0017, dict(cuerpo=5200), 512, 0), d_largo=(d_largo, .0017, dict(cuerpo=5200), 512, 0), i_apoyo=(i_apoyo, .0017, dict(cuerpo=5200), 512, 0), i_pone=(i_pone, .0017, dict(cuerpo=5200), 512, 0), d_puno=(d_puno, .0017, dict(cuerpo=5200), 512, 0))


def hornea(n):
    import xatlas, cv2
    f, h, caras, lado, arma = TODO_[n]; t0 = time.time(); D = f(); Vs, Ts, pt = [], [], []; o = 0
    for i, (pa, q) in enumerate(D.items()):
        F = {k: (v[0], v[1], pa, v[2], (-9, -9, -9, 9, 9, 9)) for k, v in q.items()}; D[pa] = F
        g = np.stack(np.meshgrid(*[np.linspace(*r, 90) for r in ((-.25, .25), (-.35, .45), (-.45, .72))], indexing="ij"), -1).reshape(-1, 3); g = g if n not in ("bala", "cartucho") else g * .1; m = g[campo(F, g) < .010 * (1 if n not in ("bala", "cartucho") else .2)]; lo, hi = m.min(0) - .012, m.max(0) + .012
        v, t = teje(F, lo, hi, h, caras[pa], 4.0 if arma else 1.0); Vs.append(v); Ts.append(t + o); pt += [i] * len(t); o += len(v)
    v, t = np.vstack(Vs), np.vstack(Ts); pt = np.array(pt); at = xatlas.Atlas(); at.add_mesh((v * 10).astype(np.float32), t.astype(np.uint32)); co = xatlas.ChartOptions(); co.max_iterations = 2; pk = xatlas.PackOptions(); pk.resolution = lado; pk.padding = 2; at.generate(co, pk); ma, ti, uv = at[0]; P = v[ma]; T = ti.astype(int); ve = np.zeros(len(P), int); ve[T.ravel()] = np.repeat(pt, 3); pn = list(D)
    if at.atlas_count != 1: print("  ¡no cabe!", at.atlas_count)
    eps = .0005 if arma else .0012; N = np.zeros_like(P)
    for i, pa in enumerate(pn): m = ve == i; N[m] = normal(D[pa], P[m], eps)
    pos = np.full((lado, lado, 3), np.nan); nn = np.zeros((lado, lado, 3)); qu = np.zeros((lado, lado), int); px = uv * lado
    for j, tr in enumerate(T):
        a = px[tr]; x0, y0 = np.floor(a.min(0) - 1).astype(int); x1, y1 = np.ceil(a.max(0) + 1).astype(int); x0, y0 = max(0, x0), max(0, y0); x1, y1 = min(lado - 1, x1), min(lado - 1, y1); X, Y = np.meshgrid(np.arange(x0, x1 + 1) + .5, np.arange(y0, y1 + 1) + .5); de = (a[1, 1] - a[2, 1]) * (a[0, 0] - a[2, 0]) + (a[2, 0] - a[1, 0]) * (a[0, 1] - a[2, 1])
        if abs(de) < 1e-9: continue
        l0 = ((a[1, 1] - a[2, 1]) * (X - a[2, 0]) + (a[2, 0] - a[1, 0]) * (Y - a[2, 1])) / de; l1 = ((a[2, 1] - a[0, 1]) * (X - a[2, 0]) + (a[0, 0] - a[2, 0]) * (Y - a[2, 1])) / de; l2 = 1 - l0 - l1; m = (l0 > -.02) & (l1 > -.02) & (l2 > -.02)
        if m.any(): W = np.stack([l0[m], l1[m], l2[m]], 1); r = (Y[m] - .5).astype(int), (X[m] - .5).astype(int); pos[r] = W @ P[tr]; nn[r] = W @ N[tr]; qu[r] = ve[tr[0]]
    ll = ~np.isnan(pos[..., 0]); im = np.zeros((lado, lado, 4)); p = pos[ll]; n0 = nn[ll]; n0 /= np.maximum(1e-9, np.linalg.norm(n0, axis=1, keepdims=True)); qq = qu[ll]; col = np.zeros((len(p), 3)); br = np.zeros(len(P)); aov = np.zeros(len(P))
    for i, pa in enumerate(pn):
        F = D[pa]; m = qq == i; q = p[m]; n1 = n0[m]; q = q - n1 * campo(F, q)[:, None]; _, w = campo(F, q + n1 * .0002, True); nd = normal(F, q, eps); c = np.zeros((len(q), 3))
        for j, k in enumerate(F):
            s = w == j
            if s.any(): c[s] = (F[k][1](q[s], nd[s], F[k][0]) if arma else F[k][1](q[s], nd[s]))[0]
        ao = np.zeros(len(q)); es = .25 if arma else .6
        for hh, a in ((.008, .30), (.022, .38), (.055, .32)): ao += a * np.clip(campo(F, q + nd * hh * es) / (hh * es), 0, 1)
        re = 1 + .30 * (nd[:, 1] - n1[:, 1]) + .25 * ((nd - n1) @ V(.5, 0, .85)); col[m] = np.clip(c * (.30 + .70 * np.clip(ao, 0, 1))[:, None] * np.clip(re, .55, 1.5)[:, None], 0, 1)
        m = ve == i; _, w = campo(F, P[m] - N[m] * .0002, True); br[m] = np.array([F[k][3] for k in F])[w]; a = np.zeros(m.sum())
        for hh, k_ in ((.05, .4), (.11, .6)): a += k_ * np.clip(campo(F, P[m] + N[m] * hh * .4) / (hh * .4), 0, 1)
        aov[m] = a
    im[ll, :3] = col; m = ll.copy()
    for _ in range(6): b = cv2.blur(np.dstack([im * m[..., None], m.astype(float)])[..., :4], (3, 3)); c = cv2.blur(m.astype(float), (3, 3)); q = ~m & (c > 0); im[q] = b[q] / c[q][:, None]; m |= q
    im[~m] = [*col.mean(0), 0]; im[..., 3] = .063; cv2.imwrite("/tmp/gente/fp_%s.png" % n, (np.clip(im, 0, 1) * 255).round().astype(np.uint8)[..., [2, 1, 0, 3]])
    b = P.astype("<f4").tobytes() + N.astype("<f4").tobytes() + uv.astype("<f4").tobytes() + np.clip(.35 + .65 * aov, 0, 1).astype("<f4").tobytes() + br.astype("<f4").tobytes(); tr = []; oo = len(b)
    for i in range(len(pn)): q = T[pt == i]; tr.append([pn[i], len(b), len(q)]); b += q.astype("<i4").tobytes()
    open("/tmp/gente/fp_%s.bin" % n, "wb").write(b); json.dump(dict(nv=len(P), partes=tr), open("/tmp/gente/fp_%s.json" % n, "w")); print("%s: %d vértices, %d triángulos, %.0f s" % (n, len(P), len(T), time.time() - t0), flush=True)


if __name__ == "__main__":
    for n in (sys.argv[1:] or TODO_): hornea(n)
