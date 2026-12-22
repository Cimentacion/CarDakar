"""La torre: viaducto sobre el abismo, fachada colosal, nave de columnas, pozo con el guardián, galería abierta y viaducto de salida.
Azulejo y ladrillo blancos con piedra roja."""
import math, sys, os, numpy as np
A_ = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [A_, A_ + '/../ciudad', A_ + '/../gruta']
from shapely.geometry import Polygon, Point, box
from shapely.ops import unary_union
from malla import *
import planot as pl; from planot import suelo, ancho; from ruido import ruido3
ESCALA.update(azulejo=4.0, losa=9.0, ladrillo=5.6, roja=6.5, cenefa=4.0, mosaico=1.0, tela=4.0, lad_g=17.0, roja_g=15.0)
R = np.random.default_rng(31); U = lambda a, b: R.uniform(a, b); LUC = []; B = (1.0, .985, .95); RJ = (1.0, .97, .94); OSC = (.62, .55, .54); FON = -74.0
SOL = V3(-560, 610, 330)             # de dónde viene el sol que entra por los huecos (se hornea)


def vano(cx, w, y0, ys, n=12):
    """Hueco con arco de medio punto: media anchura w, de y0 al arranque ys"""
    return Polygon([(cx - w, y0), (cx + w, y0)] + [(cx + w * math.cos(a), ys + w * math.sin(a)) for a in np.linspace(0, math.pi, n + 1)])


def dovelas(m, o, ux, uy, cx, w, ys, g=1.4, sal=.3, n=11, mat='roja', y0=None):
    """Aro de piedra roja alrededor de un arco; con y0 baja también por las jambas"""
    o, ux, uy = np.asarray(o, float), np.asarray(ux, float), np.asarray(uy, float); nn = np.cross(ux, uy); f = lambda r, a, s: o + ux * (cx + r * math.cos(a)) + uy * (ys + r * math.sin(a)) + nn * s
    for k in range(n):
        a0, a1 = math.pi * k / n, math.pi * (k + 1) / n; e = .22 * g if k == n // 2 else 0; c = np.array(RJ) * (1.04 if k % 2 else .88); m.quad(f(w, a0, sal), f(w + g + e, a0, sal), f(w + g + e, a1, sal), f(w, a1, sal), mat, c); m.quad(f(w + g + e, a0, sal), f(w + g + e, a0, 0), f(w + g + e, a1, 0), f(w + g + e, a1, sal), mat, c * .8)
        m.quad(f(w, a1, sal), f(w, a1, -.6), f(w, a0, -.6), f(w, a0, sal), mat, c * .8)
    if y0 is not None:
        for s in (-1, 1):
            q = lambda u, y, d: o + ux * (cx + s * u) + uy * y + nn * d; a = [q(w, y0, sal), q(w + g, y0, sal), q(w + g, ys, sal), q(w, ys, sal)]; m.quad(*(a if s > 0 else a[::-1]), mat, RJ)
            for u, d0, d1 in ((w + g, sal, 0), (w, -.6, sal)): a = [q(u, y0, d0), q(u, y0, d1), q(u, ys, d1), q(u, ys, d0)]; m.quad(*(a if s > 0 else a[::-1]), mat, np.array(RJ) * .82)


def columna(m, x, y0, z, r, h, lados=12, mat='azulejo', aros=0, base=True):
    if base: m.torno([(r * 1.65, 0), (r * 1.65, r * .9), (r * 1.35, r * 1.15), (r * 1.4, r * 1.6), (r * 1.02, r * 2.0)], (x, y0, z), 8, 'roja', RJ, liso=False)
    b = r * 2.0 if base else 0; t = h - (r * 2.6 if base else 0); m.torno([(r, b), (r * .96, (b + t) / 2), (r * .88, t)], (x, y0, z), lados, mat, B)
    if base: m.torno([(r * .9, t), (r * 1.05, t + r * .3), (r * .95, t + r * .5), (r * 1.7, h - r * .7), (r * 1.85, h - r * .6), (r * 1.85, h)], (x, y0, z), 8, 'roja', RJ, liso=False)
    for k in range(aros): y = b + (t - b) * (k + 1) / (aros + 1); m.torno([(r * .95, y - .5), (r * 1.13, y - .35), (r * 1.13, y + .35), (r * .92, y + .5)], (x, y0, z), lados, 'roja', RJ, liso=False)


def bloque(m, p, w, h, d, mat='ladrillo', giro=None):
    """Sillar suelto, desportillado y girado"""
    q = Malla(); X = [np.array([U(.8, 1.05) * sx * w / 2, U(.8, 1.05) * sy * h / 2, U(.8, 1.05) * sz * d / 2]) for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)]; I = lambda a, b, c: X[a * 4 + b * 2 + c]
    for f in ((I(1, 0, 1), I(1, 0, 0), I(1, 1, 0), I(1, 1, 1)), (I(0, 0, 0), I(0, 0, 1), I(0, 1, 1), I(0, 1, 0)), (I(0, 1, 1), I(1, 1, 1), I(1, 1, 0), I(0, 1, 0)), (I(0, 0, 0), I(1, 0, 0), I(1, 0, 1), I(0, 0, 1)), (I(0, 0, 1), I(1, 0, 1), I(1, 1, 1), I(0, 1, 1)), (I(1, 0, 0), I(0, 0, 0), I(0, 1, 0), I(1, 1, 0))): q.quad(*f, mat, np.array(B if mat != 'roja' else RJ) * U(.86, 1.04))
    a, b = (U(0, 6.3), U(-.5, .5)) if giro is None else giro; m.une(q, giro_y(a) @ np.array([[1, 0, 0], [0, math.cos(b), -math.sin(b)], [0, math.sin(b), math.cos(b)]]), p)


# ------------------------------------------------------------ fuera
def tablero(m, z0, z1, paso=6.0, borde=1.3):
    """Calzada de losas con bordillo rojo y pretil a trozos"""
    zs = np.linspace(z0, z1, int((z1 - z0) / paso) + 1)
    for a, b in zip(zs[:-1], zs[1:]):
        for u0, u1 in ((-1, -.5), (-.5, 0), (0, .5), (.5, 1)): q = [V3(ancho(a) * u0, suelo(a) + .08, a), V3(ancho(b) * u0, suelo(b) + .08, b), V3(ancho(b) * u1, suelo(b) + .08, b), V3(ancho(a) * u1, suelo(a) + .08, a)]; m.quad(*q, 'losa', np.array(B) * U(.84, .92), uv=[(v[0] / 9, v[2] / 9) for v in q])
        for s in (-1, 1): f = lambda z, d, y: V3(s * (ancho(z) + d), suelo(z) + y, z); q = [f(a, 0, .08), f(b, 0, .08), f(b, borde, .3), f(a, borde, .3)]; m.quad(*(q if s < 0 else q)[::(1 if s > 0 else -1)], 'roja', RJ)


def pretil(m, z0, z1, borde=1.3):
    for s in (-1, 1):
        z = z0
        while z < z1 - 3:
            L = min(U(5, 11), z1 - z); f = R.random(); h = 1.5 if f < .72 else (U(.3, 1.1)); x = s * (ancho(z + L / 2) + borde * .55); y = suelo(z + L / 2)
            m.caja(*sorted((x - .35, x + .35)), y - .3, y + h, z, z + L, 'ladrillo', np.array(B) * U(.9, 1.03), 'a'); h > 1.4 and m.caja(*sorted((x - .55, x + .55)), y + h, y + h + .35, z - .05, z + L + .05, 'roja', RJ)
            if f > .82: [bloque(m, V3(x + s * U(-.6, .5), y + .3, z + U(0, L)), U(.7, 1.5), U(.6, 1.1), U(.8, 1.8), 'roja' if R.random() < .3 else 'ladrillo') for _ in range(3)]
            z += L
            if R.random() < .5: m.caja(*sorted((x - .75, x + .75)), y - .3, y + 2.5, z - .7, z + .7, 'roja', RJ, 'a'); m.torno([(.9, 2.5), (.5, 3.0), (0, 3.9)], (x, y, z), 4, 'ladrillo', B, liso=False, giro=math.pi / 4)


def viaducto(m, z0, z1, paso=25.0, borde=1.3):
    tablero(m, z0, z1); pretil(m, z0 + 4, z1 - 2); n = round((z1 - z0) / paso); p = (z1 - z0) / n; zs = np.linspace(z0, z1, 2 * n + 1); W = 14 + borde
    for s in (-1, 1):
        o, ux, uy = V3(s * W, 0, 0), V3(0, 0, -s), V3(0, 1, 0); tr = lambda z: -s * z; cont = [(tr(z0), FON), (tr(z1), FON)] + [(tr(z), float(suelo(z)) + .3) for z in zs[::-1]]; po = Polygon(cont).buffer(0); hu = []
        for k in range(n): c = tr(z0 + (k + .5) * p); w = p * .5 - 3.2; hu += [(c, w, FON - 1, -48.0), (c, w, -33.0, float(suelo(z0 + (k + .5) * p)) - 4.6 - w)]
        po = po.difference(unary_union([vano(*h) for h in hu])); m.panel(po, o, ux, uy, 'ladrillo', B, fondo=2 * W if s > 0 else 0, mat_f='ladrillo', col_f=(.80, .76, .74))
        for h in hu: dovelas(m, o, ux, uy, h[0], h[1], h[3], 1.5, .35, 11)
        for z in np.linspace(z0, z1, n + 1):       # contrafuertes con franja roja
            for y0, y1, g, sl in ((FON, -34, 2.5, 1.7), (-34, float(suelo(z)) - .4, 2.0, 1.0)): m.caja(*sorted((s * W, s * (W + sl))), y0, y1, z - g, z + g, 'ladrillo', B, 'a'); m.caja(*sorted((s * W, s * (W + sl + .5))), y1 - 1.0, y1 + .2, z - g - .5, z + g + .5, 'roja', RJ)
        q = [V3(s * (W + .4), -34.5, z0), V3(s * (W + .4), -34.5, z1), V3(s * (W + .4), -33.2, z1), V3(s * (W + .4), -33.2, z0)]; m.quad(*(q if s < 0 else q[::-1]), 'roja', RJ)


def ruina(m, x, z0, z1, alto, sem):
    """Acueducto roto en paralelo: arcos que se van quedando sin arco"""
    g = np.random.default_rng(sem); p = 21.0; n = int((z1 - z0) / p); s = 1 if x > 0 else -1; zz = np.linspace(z0, z1, n * 3 + 1); top = alto - np.abs(np.interp(zz, np.linspace(z0, z1, n + 1), g.uniform(0, 24, n + 1))) - g.uniform(0, 4, len(zz)); po = Polygon([(z0, FON), (z1, FON)] + list(zip(zz, top))[::-1]).buffer(0); hu = [vano(z0 + (k + .5) * p, p * .5 - 2.6, FON - 1, alto - 12 - p * .5, 8) for k in range(n)]; po = po.difference(unary_union(hu)); gr = 5.0
    for lado in (-1, 1): o = V3(x + lado * gr / 2, 0, 0); q = Polygon([(-lado * a, b) for a, b in po.exterior.coords]) if po.geom_type == 'Polygon' else unary_union([Polygon([(-lado * a, b) for a, b in h.exterior.coords]) for h in po.geoms]); m.panel(q, o, V3(0, 0, -lado), V3(0, 1, 0), 'ladrillo', np.array(B) * .97, fondo=gr if lado > 0 else 0, col_f=(.82, .77, .74), exterior=True)
    for k in range(n):
        c = z0 + (k + .5) * p
        if np.interp(c, zz, top) > alto - 8:
            for lado in (-1, 1): dovelas(m, V3(x + lado * gr / 2, 0, 0), V3(0, 0, -lado), V3(0, 1, 0), -lado * c, p * .5 - 2.6, alto - 12 - p * .5, 1.3, .3, 9)


def fachada(m, o, ux, W, y0, y1, bahias, niveles, sem, roto=0.0, prof=6.0, col3=3, abre=lambda i, k: False):
    """Lienzo colosal: pilastras blancas con veta roja, huecos hondos con haces de columnas y cornisas"""
    g = np.random.default_rng(sem); o, ux, uy = np.asarray(o, float), np.asarray(ux, float), V3(0, 1, 0); n = np.cross(ux, uy); f = lambda u, v, d=0.0: o + ux * u + uy * v + n * d; bw = W / bahias; pi = bw * .22; nh = (y1 - y0) / niveles; tope = [y1 - (g.uniform(0, roto) if roto else 0) for _ in range(bahias + 1)]
    for i in range(bahias + 1):
        u = i * bw; t = tope[i]; h = pi * (1.25 if i in (0, bahias) else 1); a, b = max(0, u - h), min(W, u + h); m.quad(f(a, y0, 2.6), f(b, y0, 2.6), f(b, t, 2.6), f(a, t, 2.6), 'lad_g', B); m.quad(f(b, y0, 2.6), f(b, y0, 0), f(b, t, 0), f(b, t, 2.6), 'lad_g', (.9, .88, .86)); m.quad(f(a, y0, 0), f(a, y0, 2.6), f(a, t, 2.6), f(a, t, 0), 'lad_g', (.9, .88, .86)); v = h * .16; c = (a + b) / 2; m.quad(f(c - v, y0, 3.1), f(c + v, y0, 3.1), f(c + v, t - 3, 3.1), f(c - v, t - 3, 3.1), 'roja_g', RJ); m.quad(f(a, t, 0), f(a, t, 2.6), f(b, t, 2.6), f(b, t, 0), 'lad_g', B)
        for k in range(1, niveles + 1):
            yk = y0 + k * nh
            if yk < t - 2: m.caja_u = None; q = [f(a - .8, yk - 2.4, 3.9), f(b + .8, yk - 2.4, 3.9), f(b + .8, yk + .6, 3.9), f(a - .8, yk + .6, 3.9)]; m.quad(*q, 'roja_g', RJ); m.quad(q[3], q[2], f(b + .8, yk + .6, 0), f(a - .8, yk + .6, 0), 'roja_g', RJ); m.quad(f(a - .8, yk - 2.4, 0), f(b + .8, yk - 2.4, 0), q[1], q[0], 'roja_g', (.7, .66, .64))
    for i in range(bahias):
        a, b = i * bw + pi * .9, (i + 1) * bw - pi * .9; t = min(tope[i], tope[i + 1]) - (g.uniform(0, 14) if roto else 0)
        for k in range(niveles):
            v0, v1 = y0 + k * nh, min(y0 + (k + 1) * nh, t)
            if v1 - v0 < 6: continue
            if abre(i, k): m.quad(f(a, v1, 0), f(a, v1, -prof), f(b, v1, -prof), f(b, v1, 0), 'lad_g', (.6, .56, .55)); m.quad(f(a, v0, 0), f(b, v0, 0), f(b, v0, -prof), f(a, v0, -prof), 'lad_g', B); [m.quad(f(u - pi, v0, 0), f(u - pi, v1, 0), f(u + pi, v1, 0), f(u + pi, v0, 0), 'lad_g', B) for u in (a - pi, b + pi)]; continue
            vh = v1 - 5.5; m.quad(f(a, v0, -prof), f(b, v0, -prof), f(b, vh, -prof), f(a, vh, -prof), 'roja_g', OSC); m.quad(f(a, v0, 0), f(a, v0, -prof), f(a, vh, -prof), f(a, vh, 0), 'lad_g', (.72, .68, .66)); m.quad(f(b, v0, -prof), f(b, v0, 0), f(b, vh, 0), f(b, vh, -prof), 'lad_g', (.72, .68, .66)); m.quad(f(a, vh, -prof), f(b, vh, -prof), f(b, vh, 0), f(a, vh, 0), 'lad_g', (.5, .46, .45)); m.quad(f(a, v0, 0), f(b, v0, 0), f(b, v0, -prof), f(a, v0, -prof), 'lad_g', B)
            q = [f(a, vh, .0), f(b, vh, .0), f(b, v1, .0), f(a, v1, .0)]; m.quad(*q, 'cenefa', B, uv=[(a / 11, 1), (b / 11, 1), (b / 11, 0), (a / 11, 0)])
            for c in range(col3):
                u = a + (b - a) * (c + .5) / col3; r = (b - a) / col3 * .29; H_ = vh - v0; roto_c = roto and g.random() < .14; H_ = H_ * g.uniform(.3, .8) if roto_c else H_; e = f(u, v0, -prof * .42); m.torno([(r * 1.5, 0), (r * 1.5, r), (r, r * 1.6), (r * .9, H_ - (0 if roto_c else r * 1.5)), (r * (.6 if roto_c else 1.6), H_)], e, 7, 'lad_g', np.array(B) * g.uniform(.92, 1.03))
                if c < col3 - 1 and g.random() < .55: uu = a + (b - a) * (c + 1) / col3; yv = v0 + H_ * g.uniform(.2, .7); w = r * .5; m.quad(f(uu - w, yv, -prof + .25), f(uu + w, yv, -prof + .25), f(uu + w, yv + w * 7, -prof + .25), f(uu - w, yv + w * 7, -prof + .25), 'ventana', (1, 1, 1))


def portal(m, z, s, w=17.0, ys=27.0, W=27.0, top=130.0):
    """Cuerpo central con la puerta. s = −1 mira a z− (entrada), +1 a z+"""
    y = float(suelo(z)); o, ux, uy = V3(0, y, z), V3(-s, 0, 0) * -1.0, V3(0, 1, 0); ux = V3(s, 0, 0); o = V3(0, y, z)
    po = box(-W, FON - y, W, top - y).difference(vano(0, w, FON - y + 62, ys, 18)); po = unary_union([po, box(-W, FON - y, W, -.05)]); m.panel(po, o, ux, uy, 'lad_g', B, fondo=0)
    for g, sl, r in ((2.4, .5, 0), (2.4, 1.3, 2.4), (2.4, 2.1, 4.8)): dovelas(m, o, ux, uy, 0, w + r, ys, g, sl, 21 + int(r * 2), 'roja' if r != 2.4 else 'ladrillo', y0=0)
    R_ = 15.0; cy = ys + w + 8 + R_ + 6; n = np.cross(ux, uy); c = o + uy * cy + n * .9; an = np.linspace(0, math.tau, 41)
    for a0, a1 in zip(an[:-1], an[1:]):
        P = lambda r, a: c + ux * r * math.cos(a) + uy * r * math.sin(a); T = lambda r, a: (.5 + .5 * r / R_ * math.cos(a), .5 - .5 * r / R_ * math.sin(a)); m.tris([[P(0, 0), P(R_, a0), P(R_, a1)]], 'mosaico', B, uv=[[T(0, 0), T(R_, a0), T(R_, a1)]]); m.quad(P(R_, a0) + n * .9, P(R_ + 2.2, a0) + n * .9, P(R_ + 2.2, a1) + n * .9, P(R_, a1) + n * .9, 'roja', RJ); m.quad(P(R_ + 2.2, a0) + n * .9, P(R_ + 2.2, a0) - n, P(R_ + 2.2, a1) - n, P(R_ + 2.2, a1) + n * .9, 'roja', (.8, .76, .74))
    for yk in (ys + w + 7.5, cy + R_ + 7): q = [o + ux * a + uy * b + n * 1.6 for a, b in ((-W, yk - 1.6), (W, yk - 1.6), (W, yk + 1.6), (-W, yk + 1.6))]; m.quad(*q, 'roja', RJ); m.quad(o - ux * W + uy * (yk - 1.6), o + ux * W + uy * (yk - 1.6), q[1], q[0], 'roja', (.6, .56, .55)); m.quad(q[3], q[2], o + ux * W + uy * (yk + 1.6), o - ux * W + uy * (yk + 1.6), 'roja', RJ)
    for k in (-1, 1):       # torreones a los lados de la puerta
        x = k * (W - 3); m.torno([(6.0, FON - y), (5.2, 6), (5.0, cy + R_ + 12)], (x, y, z + s * 1.5), 12, 'lad_g', B); [m.torno([(5.0, h - 1), (6.1, h - .6), (6.1, h + .8), (4.9, h + 1.2)], (x, y, z + s * 1.5), 12, 'roja', RJ, liso=False) for h in (6, 30, 58, cy + R_ + 8)]; m.torno([(6.6, cy + R_ + 12), (6.6, cy + R_ + 14), (0, cy + R_ + 40)], (x, y, z + s * 1.5), 12, 'roja_g', RJ)


def fuera():
    m = Malla(); viaducto(m, -8.0, pl.ZF); viaducto(m, pl.ZS, pl.ZV + 6)
    for s in (-1, 1):       # hitos rojos de la entrada y de la salida
        for z in (-10.0, pl.ZV + 9): m.caja(s * 21 - 3, s * 21 + 3, -2, 3, z - 3, z + 3, 'ladrillo', B); m.torno([(3.0, 3), (1.9, 24), (0, 28)], (s * 21, 0, z), 4, 'roja', RJ, liso=False, giro=math.pi / 4); m.torno([(3.3, 9), (3.3, 10.5), (2.7, 11)], (s * 21, 0, z), 4, 'ladrillo', B, liso=False, giro=math.pi / 4)
    for x, z0, z1, a, k in ((58, 6, 200, 4, 1), (-64, 40, 215, 14, 2), (-60, 690, 850, 2, 3), (66, 676, 800, 10, 4), (112, 90, 215, 26, 5), (-120, 700, 840, 20, 6)): ruina(m, x, z0, z1, a, k)
    # zócalo: frente, espalda y costados; torre principal retranqueada
    W = 95.0; portal(m, pl.ZF, -1); portal(m, pl.ZS, 1); L = pl.ZS - pl.ZF
    for s, z in ((-1, pl.ZF), (1, pl.ZS)):
        for lado in (-1, 1): a, b = sorted((lado * 27.0, lado * W)); fachada(m, V3(a if s > 0 else b, 0, z), V3(s, 0, 0), W - 27, FON, 132, 3, 4, 7 + lado + s)
    for lado in (-1, 1): fachada(m, V3(lado * W, 0, pl.ZF if lado < 0 else pl.ZS), V3(0, 0, -lado), L, FON, 132, 17, 4, 20 + lado, col3=2, abre=lambda i, k, l=lado: l < 0 and i >= 12 and k in (1, 2))
    z0, z1, w = pl.ZF + 62, pl.ZS - 62, 78.0; fachada(m, V3(w, 0, z0), V3(-1, 0, 0), 2 * w, 124, 440, 7, 5, 41, roto=70); fachada(m, V3(-w, 0, z1), V3(1, 0, 0), 2 * w, 124, 440, 7, 5, 42, roto=70, col3=2); [fachada(m, V3(l * w, 0, z0 if l < 0 else z1), V3(0, 0, -l), z1 - z0, 124, 440, 11, 5, 43 + l, roto=70, col3=2) for l in (-1, 1)]
    m.quad(V3(-W, 130, pl.ZF), V3(-W, 130, pl.ZS), V3(W, 130, pl.ZS), V3(W, 130, pl.ZF), 'lad_g', B)
    for k in range(64):      # trozos de torre flotando
        t = U(0, 6.28); r = U(105, 165); z = (pl.ZF + pl.ZS) / 2 + math.sin(t) * U(230, 270); x = math.cos(t) * r; y = U(-10, 330); e = U(3, 13) * (1.3 if y > 150 else .8)
        if abs(x) < 34 and y < 60: continue
        bloque(m, V3(x, y, z), e, e * U(.6, 1.5), e * U(.7, 1.3), 'roja' if k % 4 == 0 else 'lad_g', (U(0, 6.3), U(-.6, .6)))
    return m


def brumas():
    m = Malla()
    for y, k in ((-34, .55), (-52, .9)):
        for x in range(-3, 3):
            for z in range(0, 7): q = [V3(x * 60, y, z * 130 - 10), V3(x * 60, y, z * 130 + 120), V3(x * 60 + 60, y, z * 130 + 120), V3(x * 60 + 60, y, z * 130 - 10)]; m.quad(*q, 'bruma', (k, k, k), uv=[(v[0] / 170 + y * .1, v[2] / 170) for v in q])
    for k in range(26):          # nubes enganchadas en la torre
        t = k * math.tau / 26 + U(-.1, .1); x, z = math.cos(t) * U(100, 128), 445 + math.sin(t) * U(165, 235); y = U(165, 300); w, h = U(55, 105), U(18, 34); q = [V3(x + w, y - h, z), V3(x - w, y - h, z), V3(x - w, y + h, z), V3(x + w, y + h, z)]; m.quad(*q, 'nube', (1, 1, 1), uv=[(0, 1), (1, 1), (1, 0), (0, 0)])
    return m


# ------------------------------------------------------------ dentro
def suelo_losa(m, x0, x1, z0, z1, paso=3.0, dy=.08, mat='losa'):
    xs, zs = np.linspace(x0, x1, max(2, round((x1 - x0) / paso) + 1)), np.linspace(z0, z1, max(2, round((z1 - z0) / paso) + 1))
    for a, b in zip(zs[:-1], zs[1:]):
        for c, d in zip(xs[:-1], xs[1:]): q = [V3(c, suelo(a) + dy, a), V3(c, suelo(b) + dy, b), V3(d, suelo(b) + dy, b), V3(d, suelo(a) + dy, a)]; m.quad(*q, mat, B, uv=[(v[0] / 9, v[2] / 9) for v in q])


def muro_puerta(m, z, s, W, top, w=17.0, ys=27.0, y0=0.0):
    """Pared de dentro con la puerta; s = hacia dónde mira"""
    y = float(suelo(z)); o = V3(0, y, z); ux = V3(s, 0, 0); po = box(-W, y0, W, top).difference(vano(0, w, y0 - 1 if y0 == 0 else 0, ys, 16)); m.panel(po, o, ux, V3(0, 1, 0), 'ladrillo', B); [dovelas(m, o, ux, V3(0, 1, 0), 0, w + r, ys, g, sl, 17, mt, y0=0) for r, g, sl, mt in ((0, 2.0, .4, 'roja'), (2.0, 1.6, .9, 'azulejo'), (3.6, 1.4, 1.3, 'roja'))]


def tunel_puerta(m, z0, z1, w=17.0, ys=27.0):
    """Paso abovedado de azulejo entre dos salas"""
    n = 18; y = float(suelo((z0 + z1) / 2)); pf = [(w, 0), (w, ys * .5), (w, ys)] + [(w * math.cos(a), ys + w * math.sin(a)) for a in np.linspace(0, math.pi, n + 1)][1:] + [(-w, ys * .5), (-w, 0)]; zs = np.linspace(z0, z1, max(2, round((z1 - z0) / 5) + 1)); X = np.array([[V3(a, y + b, z) for a, b in pf] for z in zs]); m.rejilla(X.transpose(1, 0, 2), 'auto', None, B, 'azulejo', dentro=True); suelo_losa(m, -w, w, z0, z1)


def guardian(m, p, e, rumbo, col=(.93, .92, .90)):
    """Coloso con armadura y espada clavada delante; escudo redondo rojo a la espalda"""
    s = Malla(); c = np.array(col); T = lambda pf, q, l, mt='liso_b', k=1.0, **a: s.torno(pf, q, l, mt, c * k if mt == 'liso_b' else RJ, **a)
    for k in (-1, 1): T([(.17, 0), (.19, .06), (.13, .16), (.115, .42), (.15, .50), (.13, .56), (.17, .86)], (k * .15, 0, .02), 9); s.barra((k * .15, .05, .0), (k * .17, .04, .24), .16, .10, 'liso_b', c); T([(.10, 1.42), (.24, 1.44), (.25, 1.55), (.14, 1.66), (0, 1.68)], (k * .33, 0, 0), 9); s.barra((k * .38, 1.46, .02), (k * .36, 1.12, .14), .15, .15, 'liso_b', c); s.barra((k * .36, 1.14, .12), (k * .05, 1.10, .38), .13, .13, 'liso_b', c); T([(0, -.07), (.075, 0), (0, .07)], (k * .05, 1.10, .40), 6)
    T([(.36, .60), (.30, .84), (.26, .98)], (0, 0, 0), 12, lobulos=6, hond=.10, az=.8); T([(.25, .96), (.27, 1.02), (.25, 1.08)], (0, 0, 0), 12, 'roja', az=.8); T([(.24, 1.06), (.33, 1.30), (.33, 1.46), (.20, 1.58), (.10, 1.62)], (0, 0, 0), 12, az=.72); T([(.0, 1.60), (.13, 1.61), (.15, 1.74), (.14, 1.86), (.08, 1.95), (0, 1.97)], (0, 0, .02), 10); s.barra((0, 1.76, .165), (0, 1.62, .165), .025, .02, 'roja', RJ); s.barra((-.10, 1.79, .15), (.10, 1.79, .15), .03, .03, 'roja', RJ); s.barra((0, 1.93, -.16), (0, 2.02, .10), .05, .12, 'roja', RJ)
    s.barra((0, .0, .42), (0, 1.14, .42), .10, .03, 'liso_b', c * 1.03); s.barra((-.24, 1.14, .42), (.24, 1.14, .42), .06, .06, 'roja', RJ); s.barra((0, 1.14, .42), (0, 1.36, .42), .05, .05, 'roja', RJ); T([(0, 1.35), (.05, 1.40), (0, 1.45)], (0, 0, .42), 6)
    X = np.array([[V3(sx * w, y, -.20 - d) for sx, d in ((-1, .0), (-.6, .10), (0, .14), (.6, .10), (1, .0))] for y, w in ((1.52, .30), (1.2, .38), (.8, .46), (.35, .54), (.06, .60))]); s.rejilla(X, 'auto', None, RJ, 'roja', dentro=False); s.rejilla(X[:, ::-1], 'auto', None, np.array(RJ) * .7, 'roja', dentro=False); m.une(s, giro_y(rumbo) * e, p)


def nave(m, hz):
    z0, z1, W, H, xc = pl.ZN0, pl.ZN1, 44.0, 96.0, 30.5; y = float(suelo(300)); n = 6; p = (z1 - z0) / n; suelo_losa(m, -W, W, z0, z1, 2.4); muro_puerta(m, z0, 1, W, H + 16); muro_puerta(m, z1, -1, W, H + 16)
    for s in (-1, 1):
        o, ux, uy = V3(s * W, y, 0), V3(0, 0, s), V3(0, 1, 0); q = lambda z: s * z; hu = [vano(q(z0 + (k + .5) * p) + d, 1.7, 15, 62, 6) for k in range(n) for d in (-3.9, 0, 3.9)]; po = box(*sorted((q(z0), q(z1))), H) if 0 else box(min(q(z0), q(z1)), 9.0, max(q(z0), q(z1)), H); m.panel(po.difference(unary_union(hu)), o, ux, uy, 'ladrillo', B, fondo=3.0, mat_f='roja', col_f=RJ)
        a, b = min(q(z0), q(z1)), max(q(z0), q(z1)); P = lambda u, v: o + ux * u + uy * v; m.quad(P(a, 0), P(b, 0), P(b, 7), P(a, 7), 'azulejo', B); m.quad(P(a, 7), P(b, 7), P(b, 9), P(a, 9), 'cenefa', B, uv=[(a / 4, 1), (b / 4, 1), (b / 4, 0), (a / 4, 0)])
        o2 = V3(s * (xc - 1.6), y, 0); pa = box(a, 66, b, H).difference(unary_union([vano(q(z0 + (k + .5) * p), p * .5 - 2.6, 60, 70, 10) for k in range(n)])); m.panel(pa, o2, ux, uy, 'ladrillo', B, fondo=3.2, mat_f='ladrillo'); m.panel(Polygon([(-u, v) for u, v in pa.exterior.coords]), V3(s * (xc + 1.6), y, 0), -ux, uy, 'ladrillo', B); [dovelas(m, o2, ux, uy, q(z0 + (k + .5) * p), p * .5 - 2.6, 70, 1.3, .3, 9) for k in range(n)]
        m.quad(o2 + ux * a + uy * 85 + V3(-s * .1, 0, 0), o2 + ux * b + uy * 85 + V3(-s * .1, 0, 0), o2 + ux * b + uy * 89 + V3(-s * .1, 0, 0), o2 + ux * a + uy * 89 + V3(-s * .1, 0, 0), 'cenefa', B, uv=[(a / 8, 1), (b / 8, 1), (b / 8, 0), (a / 8, 0)])
        for k in range(n + 1): columna(m, s * xc, y, min(max(z0 + k * p, z0 + 2.5), z1 - 2.5), 2.5, 70, 14, aros=3)
        for k in range(n):
            z = z0 + (k + .5) * p; m.torno([(4.6, 0), (4.6, 2.2), (4.0, 2.8), (4.0, 5.4), (4.4, 6.0)], (s * 38, y, z), 8, 'roja', RJ, liso=False, tapa=True); guardian(m, V3(s * 38, y + 6, z), 11.5, -s * math.pi / 2)
            # pendones rojos
            x = s * (xc - 2.3); X = np.array([[V3(x - s * .5 * math.sin(v * 3 + k), y + 62 - v * 25 + (2.6 * (1 - abs(u)) * -1 if v == 1 else 0), z + u * 2.7) for u in (-1, 0, 1)] for v in np.linspace(0, 1, 6)]); [m.rejilla(X[:, ::g], 'auto', None, (.62, .10, .09), 'tela', dentro=False) for g in (1, -1)]; w = [(x - s * .75, y + 50 + .0, z)]; c = V3(*w[0]); rr = 1.9
            for j in range(8): a0 = j * math.pi / 4; f = lambda r, t: c + V3(0, math.sin(t) * r, math.cos(t) * r); t3 = [f(.35 * rr, a0 - .39), f(rr, a0), f(.35 * rr, a0 + .39)]; m.tris([[c, t3[0], t3[1]], [c, t3[1], t3[2]]] if s > 0 else [[c, t3[1], t3[0]], [c, t3[2], t3[1]]], 'tela', (.95, .93, .88))
        for k in range(n):
            for d in (-3.9, 0, 3.9):
                z = z0 + (k + .5) * p + d; LUC.append((s * (W - 4), y + 38, z, 5.0, 5.0, 5.2, 46.0)) if d == 0 else None; w0 = V3(s * (W + 3.4), y, z); m.quad(*[w0 + V3(0, v, u) for u, v in (((-2.4, 14), (2.4, 14), (2.4, 66), (-2.4, 66)) if s > 0 else ((2.4, 14), (-2.4, 14), (-2.4, 66), (2.4, 66)))], 'cielo', (.93, .96, 1.0))
                if s < 0:       # el sol entra por la derecha: haces de luz hasta el suelo
                    d3 = unit(V3(0, 0, 0) - (SOL - V3(0, 0, z * 0 + 330 - 330))); d3 = unit(V3(0, y, z) - SOL)
                    for v in (22, 38, 54): a3 = w0 + V3(3.6, v, 0); t = (a3[1] - y) / -d3[1]; e3 = a3 + d3 * min(t, 62); u3 = V3(0, 0, 1.7); hz.quad(a3 - u3, a3 + u3, e3 + u3, e3 - u3, 'haz', np.array([[.34, .32, .27]] * 2 + [[.03, .03, .02]] * 2), uv=[(0, 0), (1, 0), (1, 1), (0, 1)])
    # bóveda de cañón de ladrillo con nervios rojos
    r = xc - 1.6; an = np.linspace(0, math.pi, 17); yy = lambda a: y + H - 6 + math.sin(a) * r * .62; zs = np.linspace(z0, z1, 13); X = np.array([[V3(math.cos(a) * r, yy(a), z) for a in an] for z in zs]); m.rejilla(X.transpose(1, 0, 2), 'auto', None, B, 'ladrillo', dentro=True)
    for k in range(n + 1):
        z = min(max(z0 + k * p, z0 + 1.2), z1 - 1.2)
        for a0, a1 in zip(an[:-1], an[1:]): f = lambda a, dr, dz: V3(math.cos(a) * (r - dr), y + H - 6 + math.sin(a) * (r * .62 - dr), z + dz); m.quad(f(a0, 1.2, 1.1), f(a0, 1.2, -1.1), f(a1, 1.2, -1.1), f(a1, 1.2, 1.1), 'roja', RJ); m.quad(f(a0, 1.2, -1.1), f(a0, 0, -1.1), f(a1, 0, -1.1), f(a1, 1.2, -1.1), 'roja', RJ); m.quad(f(a0, 0, 1.1), f(a0, 1.2, 1.1), f(a1, 1.2, 1.1), f(a1, 0, 1.1), 'roja', RJ)
    for s in (-1, 1): m.quad(*[V3(s * a, y + 80, b) for a, b in (((xc, z0), (xc, z1), (W, z1), (W, z0)) if s < 0 else ((W, z0), (W, z1), (xc, z1), (xc, z0)))], 'ladrillo', (.7, .66, .64))


def pozo(m, hz):
    gx, gz, RR = pl.POZO; y = float(suelo(gz)); N = 28; nv = 20.0; y0, n = -86.0, 14; an = np.arange(N + 1) * math.tau / N + math.pi / N; P = lambda a: V3(gx + RR * math.cos(a), 0, gz + RR * math.sin(a))
    for i in range(N):
        a, b = P(an[i + 1]), P(an[i]); ux = unit(b - a) * -1; ux = unit(a - b); ux = -ux; L = np.linalg.norm(b - a); o = a.copy(); d = unit(b - a); nn = np.cross(d, V3(0, 1, 0)); c = (a + b) / 2 - V3(gx, 0, gz)
        if np.dot(nn, c) > 0: o, d = b.copy(), unit(a - b); nn = np.cross(d, V3(0, 1, 0))
        puerta_ = abs((a[0] + b[0]) / 2) < 20
        for k in range(n):
            v0 = y0 + k * nv
            if puerta_ and v0 + nv > y - 1 and v0 < y + 48: continue
            oo = o + V3(0, v0, 0); w = L * .30; hu = vano(L / 2, w, 1.2, nv - 5.6 - w, 7); m.panel(box(0, 0, L, nv - 2.4).difference(hu), oo, d, V3(0, 1, 0), 'ladrillo' if k % 3 else 'azulejo', np.array(B) * (.97 if k % 2 else 1.0), fondo=5.0, mat_f='ladrillo', col_f=(.8, .77, .75)); m.quad(*[oo + d * u + V3(0, v, 0) - nn * 5.0 for u, v in ((L / 2 - w, 1.2), (L / 2 + w, 1.2), (L / 2 + w, nv - 4.8), (L / 2 - w, nv - 4.8))], 'roja', OSC)
            dovelas(m, oo, d, V3(0, 1, 0), L / 2, w, nv - 5.6 - w, 1.3, .35, 7 if 2 < k < 8 else 4); q = [oo + d * u + V3(0, v, 0) + nn * .5 for u, v in ((0, nv - 2.4), (L, nv - 2.4), (L, nv), (0, nv))]; m.quad(*q, 'cenefa', B, uv=[(0, 1), (L / 4.6, 1), (L / 4.6, 0), (0, 0)]); m.quad(oo + V3(0, nv - 2.4, 0), oo + d * L + V3(0, nv - 2.4, 0), q[1], q[0], 'roja', (.6, .56, .55)); m.quad(q[3], q[2], oo + d * L + V3(0, nv, 0), oo + V3(0, nv, 0), 'roja', RJ); 2 < k < 7 and m.barra(oo + d * (L / 2 - w) + V3(0, 2.7, 0), oo + d * (L / 2 + w) + V3(0, 2.7, 0), .35, .35, 'roja', RJ); [2 < k < 6 and m.barra(oo + d * (L / 2 - w + 2 * w * t) + V3(0, 1.2, 0), oo + d * (L / 2 - w + 2 * w * t) + V3(0, 2.6, 0), .22, .22, 'ladrillo', B) for t in (.2, .4, .6, .8)]
            if (i + 2 * k) % 5 == 0: LUC.append((*(oo + d * L / 2 + V3(0, 5, 0) - nn * 2.0), 7.5, 4.2, 1.8, 26.0)); c0 = oo + d * L / 2 + V3(0, 3.0, 0) - nn * 3.0; m.torno([(0, 0), (.7, .5), (.55, 1.6), (0, 3.0)], c0, 6, 'luz', (1.0, .72, .34))
        # pilastra roja en cada esquina
        e = P(an[i]); r_ = unit(V3(gx, 0, gz) - e); t_ = np.cross(V3(0, 1, 0), r_)
        for v0, v1 in (((y0, y - 1), (y + 48, y0 + n * nv)) if abs(e[0]) < 21 else ((y0, y0 + n * nv),)): q = lambda u, v, dd: e + t_ * u + V3(0, v, 0) + r_ * dd; m.quad(q(-1.1, v0, .95), q(1.1, v0, .95), q(1.1, v1, .95), q(-1.1, v1, .95), 'roja', RJ) if np.dot(np.cross(t_, V3(0, 1, 0)), r_) > 0 else m.quad(q(1.1, v0, .95), q(-1.1, v0, .95), q(-1.1, v1, .95), q(1.1, v1, .95), 'roja', RJ); [m.quad(*((q(u, v0, 0), q(u, v0, .95), q(u, v1, .95), q(u, v1, 0)) if (u < 0) == (np.dot(np.cross(t_, V3(0, 1, 0)), r_) > 0) else (q(u, v0, .95), q(u, v0, 0), q(u, v1, 0), q(u, v1, .95))), 'roja', (.8, .76, .75)) for u in (-1.1, 1.1)]
    # las dos puertas del pozo
    for s, z in ((-1, gz - pl.DP), (1, gz + pl.DP)): o = V3(0, y, z); ux = V3(-s, 0, 0); po = box(-RR * math.sin(3 * math.pi / N), y0 + 4 * nv - y, RR * math.sin(3 * math.pi / N), y0 + 8 * nv - y).difference(vano(0, 17, 0, 27, 16)); m.panel(po, o, ux, V3(0, 1, 0), 'azulejo', B); [dovelas(m, o, ux, V3(0, 1, 0), 0, 17 + r, 27, g, sl, 17, mt, y0=0) for r, g, sl, mt in ((0, 2.2, .5, 'roja'), (2.2, 2.0, 1.1, 'ladrillo'), (4.2, 1.6, 1.6, 'roja'))]
    # escalera que sube pegada a la pared, con tramos caídos
    for k in range(300):
        a = .5 + k * .0365; h = y + 22 + k * .62
        if (k // 23) % 5 == 3 or h > 185: continue
        c = V3(math.cos(a), 0, math.sin(a)); t = V3(-c[2], 0, c[0]); q = [V3(gx, h, gz) + c * r_ + t * u for r_, u in ((RR - 1, -1.6), (RR - 6.5, -1.6), (RR - 6.5, 1.6), (RR - 1, 1.6))]; m.quad(*q[::-1], 'losa', B) if np.cross(q[1] - q[0], q[2] - q[0])[1] < 0 else m.quad(*q, 'losa', B); b = [v - V3(0, 1.0, 0) for v in q]
        for i, j in ((0, 1), (1, 2), (2, 3)): f = (b[i], b[j], q[j], q[i]); nn = np.cross(f[1] - f[0], f[3] - f[0]); ctr = sum(q) / 4; m.quad(*(f if np.dot(nn, f[0] - ctr + (f[1] - f[0]) / 2) > 0 else f[::-1]), 'roja', RJ)
        m.quad(*(b if np.cross(b[1] - b[0], b[2] - b[0])[1] < 0 else b[::-1]), 'ladrillo', (.7, .66, .65))
    # puente y plataforma
    for z0, z1 in ((gz - pl.DP - .3, gz - pl.PLAT + 2.5), (gz + pl.PLAT - 2.5, gz + pl.DP + .3)):
        w = 16.4; suelo_losa(m, -w, w, z0, z1, 2.6)
        for s in (-1, 1):
            o, ux = V3(s * w, 0, 0), V3(0, 0, -s); q = lambda z: -s * z; c = (z0 + z1) / 2; L = z1 - z0; po = Polygon([(q(z0), y - 26), (q(z0), y + .1), (q(z1), y + .1), (q(z1), y - 26)]).difference(Point(q(c), y - 26).buffer(1.0)); cu = Polygon([(q(c) + L * .46 * math.cos(t), y - 27 + 23.5 * math.sin(t)) for t in np.linspace(0, math.pi, 15)] + [(q(c) - L * .46, y - 30), (q(c) + L * .46, y - 30)]); m.panel(po.difference(cu), o, ux, V3(0, 1, 0), 'ladrillo', B, fondo=2 * w if s > 0 else 0, mat_f='ladrillo', col_f=(.75, .72, .7)); m.caja(*sorted((s * (w - .2), s * (w + .7))), y - .9, y + .55, z0, z1, 'roja', RJ)
            for k in range(5): z = z0 + 3 + k * (L - 6) / 4; m.caja(*sorted((s * (w - .5), s * (w + .5))), y, y + 2.0, z - .5, z + .5, 'roja', RJ, 'a'); k < 4 and R.random() < .8 and m.caja(*sorted((s * w - .25, s * w + .25)), y + .4, y + 1.35, z + .5, z + (L - 6) / 4 - .5, 'ladrillo', B, 'a')
    rs, Na = [pl.PED - 1, 14, 19, 24, 29, 33.5, pl.PLAT], 48; T = lambda p: (.5 + (p[0] - gx) / (2 * pl.PLAT), .5 + (p[2] - gz) / (2 * pl.PLAT)); f = lambda r, k, dy=.1: V3(gx + r * math.cos(k * math.tau / Na), y + dy, gz + r * math.sin(k * math.tau / Na))
    for k in range(Na):
        for r0, r1 in zip(rs[:-1], rs[1:]): q = [f(r0, k), f(r0, k + 1), f(r1, k + 1), f(r1, k)]; m.quad(*q, 'mosaico', B, uv=[T(v) for v in q])
        if abs(f(pl.PLAT, k + .5)[0]) > 15.5: q = [f(pl.PLAT, k), f(pl.PLAT, k + 1), f(pl.PLAT + 1.1, k + 1, .5), f(pl.PLAT + 1.1, k, .5)]; m.quad(*q, 'roja', RJ); m.quad(f(pl.PLAT + 1.1, k, .5), f(pl.PLAT + 1.1, k + 1, .5), f(pl.PLAT + 1.1, k + 1, -2.4), f(pl.PLAT + 1.1, k, -2.4), 'roja', RJ); k % 3 == 0 and m.torno([(.7, .3), (.55, 2.3), (.8, 2.6), (0, 3.6)], f(pl.PLAT + .5, k, .1), 5, 'roja', RJ, liso=False)
    m.torno([(24, FON - 14 - y), (17, -52), (15, -30), (19, -17), (29, -7), (pl.PLAT + 1.0, -2.4)], (gx, y, gz), 24, 'ladrillo', B); [m.torno([(r_, h - 1), (r_ + 1.2, h - .6), (r_ + 1.2, h + .6), (r_, h + 1)], (gx, y, gz), 24, 'roja', RJ, liso=False) for r_, h in ((16.2, -46), (15.2, -30), (22, -13.5))]
    m.torno([(pl.PED, -.1), (pl.PED, 1.6), (pl.PED - 1, 2.2), (pl.PED - 1.4, 5.4), (pl.PED - .8, 6.2)], (gx, y, gz), 8, 'roja', RJ, liso=False, tapa=True, giro=math.pi / 8); guardian(m, V3(gx, y + 6.2, gz), 23.0, math.pi)
    for k in range(46):          # piedras que levitan
        a, r_, h = U(0, 6.28), U(26, 70), y + (U(18, 150) if k % 3 else U(-60, -14)); p = V3(gx + math.cos(a) * r_, h, gz + math.sin(a) * r_)
        if abs(p[0]) < 20 and h > y - 20 and h < y + 26: continue
        e = U(1.4, 6.5) * (.55 if k % 3 == 2 else 1); bloque(m, p, e, e * U(.6, 1.3), e * U(.7, 1.4), ('ladrillo', 'azulejo', 'roja')[k % 3], (U(0, 6.3), U(-.7, .7)))
    top = y0 + n * nv; m.torno([(30, 14), (56, 6), (RR + 1, 0)], (gx, top, gz), 28, 'ladrillo', (.8, .77, .75), liso=False); m.torno([(0, 14.2), (30, 14)], (gx, top, gz), 28, 'cielo', (1.0, .98, .93))
    for a, b in (((gx - 6, top + 8, gz), (gx - 3, y, gz + 3)), ((gx + 14, top + 8, gz - 10), (gx + 16, y - 60, gz - 14)), ((gx - 22, top + 8, gz + 14), (gx - 30, y - 60, gz + 22))):
        a, b = V3(*a), V3(*b)
        for t in range(3): u = V3(math.cos(t * math.pi / 3), 0, math.sin(t * math.pi / 3)); hz.quad(a - u * 9, a + u * 9, b + u * 15, b - u * 15, 'haz', np.array([[.20, .19, .16]] * 2 + [[.02, .02, .015]] * 2), uv=[(0, 0), (1, 0), (1, 1), (0, 1)])
    LUC.append((gx, top + 300, gz, 3.4 * 13500, 3.25 * 13500, 2.9 * 13500, 1e5)); LUC.append((gx, y + 48, gz - 62, 26, 25, 24, 120.0)); LUC.append((gx, y + 48, gz + 62, 18, 18, 19, 120.0)); LUC.append((gx, y - 40, gz, 3, 3.4, 4.6, 90.0)); [LUC.append((gx + s * 52, y + 30, gz, 5, 5, 5.4, 70.0)) for s in (-1, 1)]


def galeria(m, hz):
    z0, z1, W, H = pl.ZG0, pl.ZG1, 21.0, 26.0; y = float(suelo(600)); n = 7; p = (z1 - z0) / n; suelo_losa(m, -W, W, z0, z1, 2.4); an = np.linspace(0, math.pi, 13); r = W; muro_puerta(m, z0, 1, W, 48); muro_puerta(m, z1, -1, W, 48)
    for s in (-1, 1):
        o, ux, uy = V3(s * W, y, 0), V3(0, 0, s), V3(0, 1, 0); q = lambda z: s * z; a, b = min(q(z0), q(z1)), max(q(z0), q(z1)); hu = [vano(q(z0 + (k + .5) * p), 5.2, 1.4, 15.0, 10) for k in range(n)]; po = box(a, 0, b, H)
        if s < 0: m.panel(po.difference(unary_union(hu)), o, ux, uy, 'azulejo', B, fondo=3.0, mat_f='ladrillo', col_f=B)          # abierta al abismo
        else:
            m.panel(po.difference(unary_union(hu)), o, ux, uy, 'azulejo', B, fondo=2.4, mat_f='ladrillo', col_f=B)
            for k in range(n): zc = z0 + (k + .5) * p; m.quad(*[V3(s * (W + 2.4), y + v, zc + u) for u, v in ((5.4, 1), (-5.4, 1), (-5.4, 21), (5.4, 21))], 'ladrillo', (.8, .77, .75)); guardian(m, V3(s * (W + .9), y + 1.4, zc), 7.2, -math.pi / 2)
        [dovelas(m, o, ux, uy, q(z0 + (k + .5) * p), 5.2, 15.0, 1.2, .35, 9, y0=1.4) for k in range(n)]; P = lambda u, v, d=0.0: o + ux * u + uy * v + V3(-s * d, 0, 0); m.quad(P(a, 22, .1), P(b, 22, .1), P(b, 24.4, .1), P(a, 24.4, .1), 'cenefa', B, uv=[(a / 4.6, 1), (b / 4.6, 1), (b / 4.6, 0), (a / 4.6, 0)]); m.quad(P(a, 0, .35), P(b, 0, .35), P(b, 1.3, .35), P(a, 1.3, .35), 'roja', RJ); m.quad(P(a, 1.3, .35), P(b, 1.3, .35), P(b, 1.3), P(a, 1.3), 'roja', RJ)
    zs = np.linspace(z0, z1, 15); X = np.array([[V3(math.cos(t) * r, y + H + math.sin(t) * r, z) for t in an] for z in zs]); m.rejilla(X.transpose(1, 0, 2), 'auto', None, B, 'ladrillo', dentro=True)
    for k in range(n + 1):
        z = min(max(z0 + k * p, z0 + 1.0), z1 - 1.0); [m.caja(*sorted((s * (W - 1.1), s * W)), y, y + H, z - .9, z + .9, 'roja', RJ, 'ar') for s in (-1, 1)]
        for a0, a1 in zip(an[:-1], an[1:]): f = lambda t, dr, dz: V3(math.cos(t) * (r - dr), y + H + math.sin(t) * (r - dr), z + dz); m.quad(f(a0, 1.1, .9), f(a0, 1.1, -.9), f(a1, 1.1, -.9), f(a1, 1.1, .9), 'roja', RJ); m.quad(f(a0, 1.1, -.9), f(a0, 0, -.9), f(a1, 0, -.9), f(a1, 1.1, -.9), 'roja', RJ); m.quad(f(a0, 0, .9), f(a0, 1.1, .9), f(a1, 1.1, .9), f(a1, 0, .9), 'roja', RJ)
    for k in range(n):
        z = z0 + (k + .5) * p; LUC.append((-W + 4, y + 12, z, 5.5, 5.6, 6.0, 40.0)); d3 = unit(V3(0, y, z) - SOL); a3 = V3(-W - 1, y + 13, z); e3 = a3 + d3 * ((a3[1] - y) / -d3[1]); u3 = V3(0, 0, 4.6); hz.quad(a3 - u3 + V3(0, 6, 0), a3 + u3 + V3(0, 6, 0), e3 + u3, e3 - u3, 'haz', np.array([[.26, .245, .20]] * 2 + [[.03, .03, .02]] * 2), uv=[(0, 0), (1, 0), (1, 1), (0, 1)])


def dentro():
    m, hz = Malla(), Malla(); LUC.clear(); tunel_puerta(m, pl.ZF - .5, pl.ZN0); nave(m, hz); tunel_puerta(m, pl.ZN1, pl.POZO[1] - pl.DP); pozo(m, hz); tunel_puerta(m, pl.POZO[1] + pl.DP, pl.ZG0); galeria(m, hz); tunel_puerta(m, pl.ZG1, pl.ZS + .5)
    D = np.linalg.norm(SOL - V3(0, 7, 330)); LUC.append((*SOL, *(np.array((4.6, 4.2, 3.5)) * (1 + D * D * .045)), 1e6)); LUC.append((0, 16, pl.ZF + 2, 10, 10, 10, 60.0)); LUC.append((0, 16, pl.ZS - 2, 10, 10, 10, 60.0)); return m, hz


if __name__ == '__main__': a = fuera(); b, c = dentro(); print('fuera', a.n_tri(), 'dentro', b.n_tri(), 'haz', c.n_tri(), 'luces', len(LUC))
