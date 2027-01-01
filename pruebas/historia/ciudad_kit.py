"""Herramientas de VALDESOL: letras de bulto, edificios de relleno, tapias, calles y trastos de calle"""
import numpy as np
from shapely.geometry import Polygon, box, LineString, Point
from shapely.ops import unary_union
from kit import *
from casas import tinte, cuarto, dos_aguas, hastial, viga, palmera, escombros, poste
from casas2 import tramo, zigzag, valla
from casas3 import pecio, tablones, CAL, ZOC, sacos, hoguera
import casas3
from capas_ciudad import PINTADAS
import mapbox_earcut as ear
from matplotlib.textpath import TextPath
from matplotlib.font_manager import FontProperties
pi = np.pi
_FP = FontProperties(family="DejaVu Sans", weight="bold")
_LE = {}


def _letra(c):
    """Contorno de una letra de un metro de alta, ya en triángulos"""
    if c not in _LE:
        ps = [Polygon(p) for p in TextPath((0, 0), c, size=1.0, prop=_FP).to_polygons() if len(p) > 3]; ps.sort(key=lambda p: -p.area); g = None
        for p in ps: p = p.buffer(0); g = p if g is None else (g.difference(p) if g.contains(p.representative_point()) else g.union(p))
        e = 1 / 0.73; L_ = []
        for p in (g.geoms if hasattr(g, "geoms") else [g]):
            p = p.simplify(0.008); an = [np.array(r.coords)[:-1] * e for r in [p.exterior, *p.interiors]]; v = np.vstack(an); t = ear.triangulate_float64(v, np.cumsum([len(a) for a in an]).astype(np.uint32)).reshape(-1, 3); L_.append((v, t, an))
        b = g.bounds; _LE[c] = (L_, b[2] * e)
    return _LE[c]


def letra(k, c, h, gr, capa="metal", tin=B, lado=None, emite=0.0):
    """Una letra de bulto de pie en el origen, centrada en x y mirando a +z"""
    L_, w = _letra(c); w *= h; lado = lado or [q * .55 for q in tin]
    for v, t, an in L_:
        p = v * h - [w / 2, 0]
        for sg in (1, -1): k.pon(np.column_stack([p, np.full(len(p), sg * gr / 2)]), np.tile([0, 0, sg], (len(p), 1)), p / ESC[capa], t, capa, tin, emite=emite if sg > 0 else 0)
        for ia, a in enumerate(an):
            a = a * h - [w / 2, 0]; b = np.roll(a, -1, 0); e = b - a; n = np.stack([e[:, 1], -e[:, 0]], 1) * (1 if Polygon(a).exterior.is_ccw else -1) * (1 if ia == 0 else -1); n /= np.maximum(1e-6, np.linalg.norm(n, axis=1, keepdims=True)); m = len(a)
            P = np.concatenate([np.column_stack([a, np.full(m, gr / 2)]), np.column_stack([b, np.full(m, gr / 2)]), np.column_stack([b, np.full(m, -gr / 2)]), np.column_stack([a, np.full(m, -gr / 2)])]); i = np.arange(m); q = np.tile(np.column_stack([n, np.zeros(m)]), (4, 1)); k.pon(P, q, P[:, [0, 1]] / ESC[capa], np.concatenate([np.stack([i, i + m, i + 2 * m], 1), np.stack([i, i + 2 * m, i + 3 * m], 1)]), capa, lado)
    return w


def suelo_c(k, x0, z0, x1, z1, *a):
    """El suelo de dentro; se apunta para que el pavimento de la calle no se meta"""
    if hasattr(k, "suelos"): k.suelos.append([tuple(k.w([x, 0, z])[[0, 2]]) for x, z in ((x0, z0), (x1, z0), (x1, z1), (x0, z1))])
    casas3.suelo_c(k, x0, z0, x1, z1, *a)


def rotulo(k, t, h, gr=0.25, sep=0.12, tin=B, capa="metal", falta=(), ladea={}, patas=0.0, emite=0.0, lado=None):
    """Palabra de letras de bulto centrada en x. falta: índices que no están. ladea: {índice: giro en el plano}. Devuelve el centro x y el ancho de cada letra"""
    an = [(_letra(c)[1] * h if c != " " else h * .45) for c in t]; W = sum(an) + sep * h * (len(t) - 1); x = -W / 2; o = []
    for i, (c, w) in enumerate(zip(t, an)):
        cx = x + w / 2; o.append((cx, w)); x += w + sep * h
        if c == " " : continue
        if patas:
            for s in (-.3, .3): k.cil((cx + s * w, -patas, 0), (cx + s * w, 0.05, 0), .05, n=5, tin=(.3, .28, .26)); k.cil((cx + s * w, -patas, -patas * .7 - .3), (cx + s * w, h * .6, 0), .035, n=5, tin=(.3, .28, .26))
        if i in falta: continue
        a = ladea.get(i, 0.0); c_, s_ = np.cos(a), np.sin(a)
        with k.en(cx, 0, 0, R=np.array([[c_, -s_, 0], [s_, c_, 0], [0, 0, 1.0]])): letra(k, c, h, gr, capa, tin, lado, emite)
    if patas: k.caja(0, -.04, 0, W, .06, .12, "metal", (.3, .28, .26), sol=False, paso=4)
    return o


def pinta(k, t, w, h, x, y, z, a=0.0, tuerce=0.0, emite=0.0):
    """Una pintada (o rótulo pintado) sobre una pared, centrada"""
    u = PINTADAS[t]; e = .003; u = (u[0] + e, u[1] + e, u[2] - e, u[3] - e); c, q = np.cos(tuerce), np.sin(tuerce)
    with k.en(x, y, z, a): k.rect((-w / 2 * c + h / 2 * q, -h / 2 * c - w / 2 * q, 0), (w * c, w * q, 0), (-h * q, h * c, 0), "pintadas", B, uv=u, emite=emite, paso=3)


# ------------------------------------------------------------------ edificios de relleno

TONO = {"viejo": ["f2e2c4", "e8b98a", "d98e6c", "c8d2bc", "f0d48c", "b9c6cc", "e6a890", "ddd0b8"], "bloques": ["ffffff", "e9e0cf", "d6dcdf", "e8cfae", "cfd6c6"], "norte": ["f4efe4", "d9d2c4", "c9d3da", "e6c9b0", "dfe2d2"]}


def fachada(k, lado, w, d, y0, nf, hf, capa, tin, nb=None, paso=None, du=None, dv=None):
    """Una cara entera con su textura de vanos. lado: 0 delante, 1 derecha (+x), 2 atrás, 3 izquierda"""
    L_ = w if lado % 2 == 0 else d; nb = nb or max(1, int(round(L_ / 3.3))); paso = paso or (L_ / nb * (1 if nb * nf < 20 else 2)); du = k.r.integers(2) * .5 if du is None else du; dv = k.r.integers(2) * .5 if dv is None else dv
    with k.en(0, y0, 0, [0, pi / 2, pi, -pi / 2][lado]): k.rect((-L_ / 2, 0, (d if lado % 2 == 0 else w) / 2), (L_, 0, 0), (0, nf * hf, 0), capa, tin, paso=max(paso, 2.5), uv=(du, dv - nf * .5, du + nb * .5, dv))


# lo que puede haber en cada vano de los bajos: (capa, columna, fila, cuántas veces)
VANOS = [("bajos", 0, 0, .06), ("bajos", 1, 0, .20), ("bajos", 1, 1, .24), ("bajos2", 0, 0, .18), ("bajos2", 1, 0, .07), ("bajos2", 0, 1, .06), ("bajos2", 1, 1, .19)]


def bajos(k, w, d, h, tin, nb=None):
    """La planta baja, vano a vano: así no sale la misma pintada tres veces seguidas. Un portal por casa"""
    nb = nb or max(1, int(round(w / 3.3))); a = w / nb; po = int(k.r.integers(nb)); ant = None
    for i in range(nb):
        q = ("bajos", 0, 1) if i == po else ant
        while q == ant and i != po: q = VANOS[int(k.r.choice(len(VANOS), p=[v[3] for v in VANOS]))][:3]
        ant = q; k.rect((-w / 2 + i * a, 0, d / 2), (a, 0, 0), (0, h, 0), q[0], tin, paso=6, uv=(q[1] * .5 + .002, q[2] * .5 + .002, q[1] * .5 + .498, q[2] * .5 + .498))


def lisa(k, lado, w, d, y0, h, capa, tin, paso=4.0):
    """Un paño ciego. La textura va al doble de tamaño y con manchas de tono, para que no se note que se repite"""
    L_ = w if lado % 2 == 0 else d; e = ESC[capa]; g = e * ({"yeso": 1.9, "adobe": 1.9, "chapa": 3.4, "chapa_ox": 4.2}.get(capa, 1) if h > 4 else 1); u0 = k.r.random()
    with k.en(0, y0, 0, [0, pi / 2, pi, -pi / 2][lado]):
        k.rect((-L_ / 2, 0, (d if lado % 2 == 0 else w) / 2), (L_, 0, 0), (0, h, 0), capa, tin, paso=paso, uv=(u0, 1 - h / g, u0 + L_ / g, 1))
        if h > 2: P = k.P[-1]; q = .90 + .10 * np.sin(P[:, 0] * .31 + P[:, 2] * .27 + u0 * 9) * np.sin(P[:, 1] * .23 + u0 * 5) + .05 * np.sin(P[:, 1] * 1.1 + P[:, 0] * .7); q = q * np.where(P[:, 1] - P[:, 1].min() < 1.5, .84, 1.0); k.C[-1] = k.C[-1] * q[:, None]


def azotea(k, w, d, H, tin, pre=.7, trastos=True, agujero=None, antenas=True):
    """Terrado con pretil, casetón, depósitos y antenas"""
    if agujero is None: k.rect((-w / 2, H, d / 2), (w, 0, 0), (0, 0, -d), "cemento", (.72, .68, .62), paso=4.5)
    for s in (0, 1, 2, 3):
        L_, q = (w, d) if s % 2 == 0 else (d, w)
        with k.en(0, H, 0, s * pi / 2):
            k.rect((-L_ / 2, 0, q / 2), (L_, 0, 0), (0, pre, 0), "yeso", tin, paso=7); k.rect((-L_ / 2, pre, q / 2), (L_, 0, 0), (0, 0, -.22), "yeso", tin, paso=12); k.rect((L_ / 2, 0, q / 2 - .22), (-L_, 0, 0), (0, pre, 0), "yeso", tin, paso=12)
            if agujero is not None: k.choque(0, 0, q / 2 - .11, L_, pre, .22)
    if not trastos: return
    r = k.r; x, z = r.uniform(-.25, .25) * w, r.uniform(-.3, .1) * d
    if agujero is None and w > 9: k.caja(x, H, z, 3.0, 2.3, 2.6, "yeso", [c * .92 for c in tin], sol=False, paso=3, caras="xXYzZ")
    for _ in range(r.integers(0, 3)):
        a, b = r.uniform(-.38, .38) * w, r.uniform(-.38, .38) * d; k.cil((a, H + .25, b), (a, H + 1.45, b), .55, n=9, capa="metal", tin=(.50, .55, .58), sol=agujero is not None)
    if antenas:
        for _ in range(r.integers(1, 4)):
            a, b = r.uniform(-.42, .42) * w, r.uniform(-.42, .42) * d; h = r.uniform(1.8, 3.6); k.cil((a, H, b), (a + r.uniform(-.3, .3), H + h, b), .025, n=3, tin=(.3, .3, .3), tapas=(False, False))
            for i in range(3): k.caja(a, H + h * (.7 + .1 * i), b, .9 - .2 * i, .02, .02, "metal", (.35, .35, .35), sol=False, paso=3, caras="zZY")


def balcones(k, w, d, y0, nf, hf, r, tin, capa="metal", p=.5, prof=.9):
    nb = max(1, int(round(w / 3.3))); cols = [c for c in range(nb) if r.random() < p]; an = w / nb
    for c in cols:
        for f in range(nf):
            if r.random() < .08: continue
            x = -w / 2 + (c + .5) * an; y = y0 + f * hf + .28; k.caja(x, y - .12, d / 2 + prof / 2, an * .84, .12, prof, "cemento", (.8, .76, .7), sol=False, paso=4, caras="xXYyZ"); k.rect((x - an * .42, y, d / 2 + prof), (an * .84, 0, 0), (0, .92, 0), capa, tin, paso=4, dos=True)
            for s in (-1, 1): k.rect((x + s * an * .42, y, d / 2 + prof), (0, 0, -prof), (0, .92, 0), capa, tin, paso=4, dos=True)
            if r.random() < .16: k.rect((x - an * .3, y + .3, d / 2 + prof + .03), (an * .5, 0, 0), (0, .9, 0), "lona", [(.9, .4, .3), (.5, .6, .8), (1.0, .95, .8)][r.integers(3)], paso=4, dos=True)


def falda(k, w, d, tin=(.55, .52, .48)):          # lo que se mete en el suelo cuando hace cuesta
    for s in range(4): lisa(k, s, w, d, -1.3, 1.3, "cemento", tin, 9)


def toldo(k, x, y, z, w, f, tin):
    k.chapa((x - w / 2, y - .45, z + f), (x + w / 2, y - .45, z + f), (x + w / 2, y, z), (x - w / 2, y, z), "lona", tin); k.rect((x - w / 2, y - .68, z + f), (w, 0, 0), (0, .23, 0), "lona", [c * .85 for c in tin], paso=4, dos=True)


def casa_vieja(k, b):
    r = k.r; w, d = b["w"], b["d"]; calle = b["lado"] != 0; nf = int(r.choice([1, 2, 2, 3])) if calle else int(r.choice([0, 1, 1, 2])); h0, hf = 3.5, 3.15; H = h0 + nf * hf; t = tinte(TONO["viejo"][r.integers(8)]); nb = max(2, int(round(w / 3.1)))
    bajos(k, w, d, h0, [c * 1.05 for c in t], nb) if calle else fachada(k, 0, w, d, 0, 1, h0, "viejo", t, nb=nb)
    if nf: fachada(k, 0, w, d, h0, nf, hf, "viejo", [c * 1.1 for c in t], nb=nb)
    fachada(k, 2, w, d, 0, nf + 1, H / (nf + 1), "viejo", [c * .95 for c in t])
    for s in (1, 3): lisa(k, s, w, d, 0, H, ["yeso", "yeso", "medianera", "adobe"][r.integers(4)], [c * .92 for c in t])
    k.choque(0, -1.3, 0, w, H + 1.3, d); falda(k, w, d)
    if r.random() < .55:
        al = 1.1 + d * .09; dos_aguas(k, -w / 2, -d / 2, w / 2, d / 2, H, al, .35, "teja", (1.0, .9, .82), eje="x"); k.cajas.pop()
        for s in (-1, 1):
            with k.en(s * (w / 2 - .05), 0, 0, pi / 2 * s):
                P = [(-d / 2, H, 0), (d / 2, H, 0), (0, H + al, 0)]; k.pon(P, np.tile([0, 0, 1], (3, 1)), [[q[0] / 3.2, -q[1] / 3.2] for q in P], [(0, 1, 2)], "yeso", [c * .92 for c in t])
        if r.random() < .5: k.caja(r.uniform(-.3, .3) * w, H, -d * .2, .6, al + .9, .6, "ladrillo", B, sol=False, paso=4, caras="xXYzZ")
    else: azotea(k, w, d, H, t, .8, trastos=r.random() < .6)
    if nf and calle:
        for c in range(nb):
            if r.random() < .4:
                x = -w / 2 + (c + .5) * w / nb; f = r.integers(nf); y = h0 + f * hf + .1; k.caja(x, y - .1, d / 2 + .3, 1.7, .1, .6, "cemento", (.85, .8, .72), sol=False, paso=4, caras="xXYyZ")
                for xx_ in np.linspace(-.82, .82, 7): k.rect((x + xx_ - .02, y, d / 2 + .58), (.04, 0, 0), (0, .95, 0), "metal", (.16, .16, .17), paso=4)
                k.caja(x, y + .93, d / 2 + .58, 1.7, .04, .04, "metal", (.16, .16, .17), sol=False, paso=4, caras="YzZ")
    if calle and r.random() < .35: toldo(k, r.uniform(-.2, .2) * w, 2.95, d / 2, min(w * .5, 3.4), 1.3, [(.85, .35, .25), (.3, .55, .5), (.95, .8, .45)][r.integers(3)])
    return H


def bloque(k, b, norte=False):
    r = k.r; w, d = b["w"], b["d"]; nf = int(r.integers(3, 7) if norte else r.integers(4, 9)); nf = max(2, nf - 2) if b["lado"] == 0 else nf; h0, hf = 3.8, 3.0; H = h0 + nf * hf; t = tinte(TONO["norte" if norte else "bloques"][r.integers(5)]); ca = ["pisos_a", "pisos_b"][int(r.random() < .42)]
    if norte and r.random() < .25: ca = "oficina"
    t2 = (1, 1, 1) if ca == "pisos_b" else t
    bajos(k, w, d, h0, t); fachada(k, 0, w, d, h0, nf, hf, ca, t2)
    lisa(k, 2, w, d, 0, h0, "yeso", [c * .9 for c in t], 6); fachada(k, 2, w, d, h0, nf, hf, ca, [c * .96 for c in t2])
    for s in (1, 3):
        if r.random() < .45: lisa(k, s, w, d, 0, h0, "yeso", [c * .9 for c in t], 6); fachada(k, s, w, d, h0, nf, hf, ca, [c * .97 for c in t2])
        else: lisa(k, s, w, d, 0, H, "medianera" if ca == "pisos_b" else "yeso", [c * .95 for c in t2], 5)
    k.choque(0, -1.3, 0, w, H + 1.3, d); falda(k, w, d); azotea(k, w, d, H, t)
    if r.random() < .75: balcones(k, w, d, h0, nf, hf, r, (.62, .60, .56) if ca == "pisos_a" else (.8, .78, .72), "metal" if r.random() < .6 else "yeso", p=r.uniform(.35, .7))
    k.caja(0, h0 - .25, d / 2 + .25, w, .18, .5, "cemento", (.75, .72, .66), sol=False, paso=5, caras="xXYyZ")
    if r.random() < .3: toldo(k, r.uniform(-.25, .25) * w, 3.1, d / 2, 3.6, 1.5, [(.85, .35, .25), (.3, .5, .6), (.9, .78, .5)][r.integers(3)])
    return H


def local(k, b):
    """Comercio de las afueras: caja de chapa con frente de cristal"""
    r = k.r; w, d = b["w"], b["d"]; H = r.uniform(5, 7.5); t = [(.95, .93, .88), (.75, .32, .25), (.35, .5, .6), (.9, .75, .4), (.5, .6, .5)][r.integers(5)]
    for s in (1, 2, 3): lisa(k, s, w, d, 0, H, "chapa", t, 5)
    bajos(k, w, d, 3.4, (1, 1, 1)); lisa(k, 0, w, d, 3.4, H - 3.4, "chapa", t, 5); k.caja(0, 3.35, d / 2 + .6, w, .2, 1.2, "metal", (.6, .6, .6), sol=False, paso=5, caras="xXYyZ"); k.choque(0, -1.3, 0, w, H + 1.3, d); falda(k, w, d)
    k.rect((-w / 2, H - .3, d / 2), (w, 0, 0), (0, 0, -d), "chapa_ox", (.7, .68, .64), paso=6)
    for _ in range(r.integers(1, 4)): k.caja(r.uniform(-.35, .35) * w, H - .3, r.uniform(-.35, .35) * d, 1.8, 1.2, 1.4, "metal", (.7, .7, .68), sol=False, paso=4, caras="xXYzZ")
    return H


def nave(k, b):
    r = k.r; w, d = b["w"], b["d"]; H = r.uniform(6, 10); ti = r.integers(3); ca = ["chapa", "medianera", "chapa_ox"][ti]; t = [[(.7, .74, .78), (.85, .8, .7), (.5, .6, .62)][r.integers(3)], (1, .95, .9), (.95, .9, .85)][ti]
    for s in range(4): lisa(k, s, w, d, 0, H, ca, t, 5)
    k.choque(0, -1.3, 0, w, H + 1.3, d); falda(k, w, d)
    with k.en(-w * .22, 0, d / 2 + .04): k.rect((-2.2, 0, 0), (4.4, 0, 0), (0, 4.6, 0), "chapa_ox", (.55, .5, .46), paso=4); k.caja(0, 4.6, 0, 4.9, .25, .2, "metal", (.4, .4, .4), sol=False, paso=5, caras="xXYyZ")
    for i in range(int(w / 4)): k.rect((-w / 2 + 1 + i * 4, H - 2.2, d / 2 + .03), (2.6, 0, 0), (0, 1.1, 0), "oficina", B, uv=(0, .28, .5, .74), paso=4)
    if r.random() < .45 and w > 16:          # dientes de sierra
        n = int(w / 6); a = w / n
        for i in range(n):
            x = -w / 2 + i * a; k.rect((x, H, d / 2), (0, 0, -d), (a, 2.6, 0), "chapa_ox", (.8, .76, .7), paso=6); k.rect((x + a, H, d / 2), (0, 0, -d), (0, 2.6, 0), "oficina", B, uv=(0, .28, d / 6.4, .74), paso=6)
            for s in (-1, 1): P = [(x, H, s * d / 2), (x + a, H, s * d / 2), (x + a, H + 2.6, s * d / 2)]; k.pon(P, np.tile([0, 0, s], (3, 1)), [[q[0] / 2.3, -q[1] / 2.3] for q in P], [(0, 1, 2)], ca, t)
    else:
        al = w * .11; dos_aguas(k, -w / 2, -d / 2, w / 2, d / 2, H, al, .3, "chapa_ox", (.82, .8, .76)); k.cajas.pop()
        for s in (-1, 1): P = [(-w / 2, H, s * d / 2), (w / 2, H, s * d / 2), (0, H + al, s * d / 2)]; k.pon(P, np.tile([0, 0, s], (3, 1)), [[q[0] / ESC[ca], -q[1] / ESC[ca]] for q in P], [(0, 1, 2)], ca, t)
    return H


def tapia(k, w, d, h=2.3, capa="bloques", tin=(.9, .86, .8), gr=.22, f=(), dr=(), t=(), i=(), coronado=True, rotos={}):
    """Muro alrededor de un solar w × d centrado. f, dr, t, i: huecos (desde, hasta) medidos sobre cada lado según se va (delante, derecha, atrás, izquierda). rotos: {lado: (centro, medio ancho, lo que queda)} un derrumbe"""
    X, Z = w / 2, d / 2; L4 = [((-X, Z), (X, Z), f), ((X, Z), (X, -Z), dr), ((X, -Z), (-X, -Z), t), ((-X, -Z), (-X, Z), i)]
    for s, (a, b, hu) in enumerate(L4):
        l = np.hypot(b[0] - a[0], b[1] - a[1]); at = [0.0] + [q for h_ in sorted(hu) for q in h_] + [l]; u = lambda q: (a[0] + (b[0] - a[0]) * q / l, a[1] + (b[1] - a[1]) * q / l)
        for p, q in zip(at[::2], at[1::2]):
            if q - p < .3: continue
            A, B_ = u(p), u(q); ro = rotos.get(s)
            if ro and p < ro[0] < q:
                c, m, qu = ro; fu = lambda v, L_=q - p, c0=c - p, m=m, qu=qu: h * float(np.clip((abs(v * L_ - c0) - m) / (m * .9) + .25 * np.sin(v * L_ * 5.3), 0, 1)) * (1 - qu / h) + qu
                k.muro(*A, *B_, h, gr, capa, None, tin, alto=fu, y=0.0)
            else:
                k.muro(*A, *B_, h, gr, capa, None, tin, y=0.0, paso_=0) if False else k.muro(*A, *B_, h, gr, capa, None, tin)
                if coronado: k.muro(*A, *B_, .08, gr + .1, "cemento", None, (.75, .72, .66), y=h); k.cajas.pop()
            with k.en((A[0] + B_[0]) / 2, 0, (A[1] + B_[1]) / 2, np.arctan2(-(B_[1] - A[1]), B_[0] - A[0])): k.rect((-(q - p) / 2, -1.2, gr / 2), (q - p, 0, 0), (0, 1.2, 0), capa, tin, paso=9); k.rect(((q - p) / 2, -1.2, -gr / 2), (-(q - p), 0, 0), (0, 1.2, 0), capa, tin, paso=9)


def seto(k, x0, z0, x1, z1, h=1.9, g=.7):
    l = np.hypot(x1 - x0, z1 - z0); n = max(1, int(l / 1.4))
    with k.en((x0 + x1) / 2, 0, (z0 + z1) / 2, np.arctan2(-(z1 - z0), x1 - x0)):
        for i in range(n):
            a = l / n; x = -l / 2 + (i + .5) * a; hh = h * k.r.uniform(.72, 1.12); gg = g * k.r.uniform(.85, 1.25); k.caja(x, -.2, k.r.uniform(-.06, .06), a * 1.06, hh + .2, gg, "seto", [c * k.r.uniform(.75, 1.1) for c in (1, 1, 1)], sol=False, paso=3, a=k.r.uniform(-.08, .08), caras="xXYzZ")
        k.choque(0, 0, 0, l, h, g * .8)


def arbol(k, x, z, h=6.0, seco=True):
    """Árbol de acera: seco, o con cuatro hojas"""
    r = k.r; k.choque(x, 0, z, .4, 3, .4); p = np.array([x, -.1, z]); q = np.array([x + r.uniform(-.3, .3), h * .42, z + r.uniform(-.3, .3)]); k.cil(p, q, .17, .12, 6, "madera", (.62, .54, .46), tapas=(False, False))
    for i in range(5):
        a = i * 1.256 + r.uniform(-.4, .4); e = q + [np.sin(a) * h * .22, h * r.uniform(.22, .38), np.cos(a) * h * .22]; k.cil(q - [0, r.uniform(0, .4), 0], e, .08, .045, 5, "madera", (.62, .54, .46), tapas=(False, False))
        for j in range(3): b = a + (j - 1) * .7; k.cil(e, e + [np.sin(b) * h * .13, h * r.uniform(.04, .2), np.cos(b) * h * .13], .04, .012, 3, "madera", (.6, .52, .44), tapas=(False, False))
        if not seco: k.bola(e + [0, h * .06, 0], (h * .17, h * .11, h * .17), "seto", [c * r.uniform(.7, 1.1) for c in (.95, .95, .7)], n=7, m=5)


def farola(k, x, z, a, h=7.0, caida=0.0):
    with k.en(x, 0, z, a):
        R = None
        with k.en(0, 0, 0, R=np.array([[1, 0, 0], [0, np.cos(caida), -np.sin(caida)], [0, np.sin(caida), np.cos(caida)]])):
            k.cil((0, -.1, 0), (0, h, 0), .09, .055, 6, tin=(.42, .44, .42), tapas=(False, False)); k.cil((0, 0, 0), (0, .8, 0), .14, n=6, tin=(.36, .38, .36), tapas=(False, True)); k.cil((0, h - .1, 0), (0, h + .25, 1.6), .04, n=5, tin=(.42, .44, .42), tapas=(False, False)); k.caja(0, h + .16, 1.85, .28, .12, .75, "metal", (.5, .52, .5), sol=False, paso=3)
        if not caida: k.choque(0, 0, 0, .26, h, .26)


def semaforo(k, x, z, a):
    with k.en(x, 0, z, a):
        k.cil((0, 0, 0), (0, 3.2, 0), .06, n=6, tin=(.25, .28, .26), tapas=(False, False)); k.caja(0, 2.5, .05, .34, 1.0, .26, "metal", (.14, .16, .15), sol=False, paso=3); k.choque(0, 0, 0, .2, 3, .2)
        for i, c in enumerate(((.8, .2, .1), (.8, .6, .1), (.1, .6, .2))): k.cil((0, 3.3 - i * .3, .17), (0, 3.3 - i * .3, .21), .11, n=8, tin=[q * .5 for q in c])


def contenedor(k, x, z, a, tin=(.22, .42, .28), vuelca=False):
    with k.en(x, .55 if vuelca else 0, z, a, None if not vuelca else giro(a) @ np.array([[1, 0, 0], [0, 0, -1], [0, 1, 0]], float)):
        k.caja(0, .18, 0, 1.7, 1.0, 1.05, "metal", tin, sol=False, paso=3); k.caja(0, 1.18, -.02, 1.76, .1, 1.12, "metal", [c * .8 for c in tin], sol=False, paso=3)
        for s in (-.7, .7): k.cil((s, .1, .4), (s + .06, .1, .4), .1, n=7, capa="goma", tin=(.5, .5, .5)); k.cil((s, .1, -.4), (s + .06, .1, -.4), .1, n=7, capa="goma", tin=(.5, .5, .5))
    k.cajas.append([*k.w([x, .65, z]), .88, .65, .56, k.yaw() + a])


def banco_calle(k, x, z, a):
    with k.en(x, 0, z, a):
        for y, zz, h in ((.42, 0, .05), (.62, -.22, .1), (.8, -.25, .1)): k.caja(0, y, zz, 1.7, h, .36 if y < .5 else .05, "tabla", (.7, .55, .4), sol=False, paso=3)
        for s in (-.7, .7): k.caja(s, 0, -.05, .06, .9, .4, "metal", (.2, .2, .2), sol=False, paso=3)
        k.choque(0, 0, 0, 1.7, .5, .5)


def kiosco(k, x, z, a):
    with k.en(x, 0, z, a):
        k.caja(0, 0, 0, 2.8, 2.5, 2.0, "metal", (.25, .38, .34), paso=3); k.caja(0, 2.5, 0, 3.5, .18, 2.8, "metal", (.2, .3, .27), sol=False, paso=3); k.rect((-1.2, .9, 1.02), (2.4, 0, 0), (0, 1.3, 0), "papeles", (1, 1, 1), uv=(.0, .0, .99, .99), paso=3)
        for i in range(6): k.papel("cartel1" if i % 2 else "cartel2", .5, .8, -1.43, 1.5, -.7 + .5 * (i % 3), -pi / 2) if i < 3 else k.papel("nota", .3, .4, 1.43, 1.4, -.7 + .6 * (i % 3), pi / 2)


def barrera(k, x, z, a, n=1):
    """Bloque de hormigón de carretera"""
    for i in range(n):
        with k.en(x, 0, z, a):
            with k.en(i * 2.1 - (n - 1) * 1.05, 0, 0):
                P = [(-.3, 0), (-.3, .12), (-.12, .45), (-.09, .85), (.09, .85), (.12, .45), (.3, .12), (.3, 0)]
                for (a0, b0), (a1, b1) in zip(P[:-1], P[1:]): k.rect((-1.0, b0, -a0), (2.0, 0, 0), (0, b1 - b0, a0 - a1), "hormigon", (.95, .92, .86), paso=3) if False else k.pon([(-1, b0, a0), (1, b0, a0), (1, b1, a1), (-1, b1, a1)], np.tile(np.array([0, a1 - a0 if abs(a1 - a0) > abs(b1 - b0) else .2, np.sign(a0 + a1) or 0]) if a0 != -a1 else np.array([0, 1.0, 0]), (4, 1)), [[0, 0], [.5, 0], [.5, .2], [0, .2]], [(0, 1, 2), (0, 2, 3)], "hormigon", (.95, .92, .86))
                for s in (-1, 1): k.pon([(s, b, a) for a, b in P], np.tile([s, 0, 0], (8, 1)), [[a, b] for a, b in P], [(0, 1, 7), (1, 6, 7), (1, 2, 6), (2, 5, 6), (2, 3, 5), (3, 4, 5)], "hormigon", (.95, .92, .86))
                k.choque(0, 0, 0, 2.0, .85, .5)


# ------------------------------------------------------------------ suelo de las calles

def alfombra(k, poli, Y, y, capa, tin, celda=4.0, tono=None, ancho=1.0):
    """Extiende una capa sobre el terreno: la corta en casillas para que siga las cuestas y coja las sombras"""
    poli = poli.simplify(.1); x0, z0, x1, z1 = poli.bounds; from shapely.prepared import prep; pr = prep(poli); P, T, n = [], [], 0; idx = {}
    def v(x, z):
        nonlocal n
        q = (round(x, 2), round(z, 2))
        if q not in idx: idx[q] = n; P.append(q); n += 1
        return idx[q]
    for i in range(int(x0 // celda), int(x1 // celda) + 1):
        for j in range(int(z0 // celda), int(z1 // celda) + 1):
            c = box(i * celda, j * celda, (i + 1) * celda, (j + 1) * celda)
            if pr.contains(c): a, b, d, e = v(i * celda, j * celda), v((i + 1) * celda, j * celda), v((i + 1) * celda, (j + 1) * celda), v(i * celda, (j + 1) * celda); T += [(a, b, e), (b, d, e)]
            elif pr.intersects(c):
                g = poli.intersection(c)
                for p in (g.geoms if hasattr(g, "geoms") else [g]):
                    if p.geom_type != "Polygon" or p.area < .02: continue
                    an = [np.array(r.coords)[:-1] for r in [p.exterior, *p.interiors]]; V_ = np.vstack(an); t = ear.triangulate_float64(V_, np.cumsum([len(a) for a in an]).astype(np.uint32)).reshape(-1, 3); m = [v(*q) for q in V_]; T += [(m[a], m[b], m[c_]) for a, b, c_ in t if len({m[a], m[b], m[c_]}) == 3]
    P = np.array(P); h = Y(P[:, 0], P[:, 1]) + y; co = np.tile(np.asarray(tin, float), (len(P), 1)) * (1 if tono is None else tono(P)[:, None])
    k.P_ = P; Q = np.column_stack([P[:, 0], h, P[:, 1]]); T = np.array(T); ce = np.floor(Q[T].mean(1)[:, [0, 2]] / 64).astype(int); cod = ce[:, 0] * 1000 + ce[:, 1]          # por trozos: cada uno con sus vértices
    for c in np.unique(cod):
        t = T[cod == c]; u, inv = np.unique(t, return_inverse=True); k.pon(Q[u], np.tile([0, 1.0, 0], (len(u), 1)), Q[u][:, [0, 2]] / (ESC[capa] * ancho), inv.reshape(-1, 3), capa, co[u])


def bordillo(k, poli, Y, y0, y1, tin=(.85, .82, .76), capa="hormigon"):
    for p in (poli.geoms if hasattr(poli, "geoms") else [poli]):
        for r in [p.exterior, *p.interiors]:
            r = r.simplify(.08); q = np.array(r.segmentize(9.0).coords); n = len(q) - 1; ccw = r.is_ccw; h = Y(q[:, 0], q[:, 1])
            for i in range(n):
                a, b = q[i], q[i + 1]; e = b - a; l = np.hypot(*e)
                if l < .01: continue
                nn = np.array([e[1], -e[0]]) / l * (1 if ccw else -1) * (1 if r is p.exterior else 1); k.pon([(a[0], h[i] + y0, a[1]), (b[0], h[i + 1] + y0, b[1]), (b[0], h[i + 1] + y1, b[1]), (a[0], h[i] + y1, a[1])], np.tile([nn[0], 0.3, nn[1]], (4, 1)), [[0, 0], [l / 4, 0], [l / 4, .05], [0, .05]], [(0, 1, 2), (0, 2, 3)], capa, tin)
