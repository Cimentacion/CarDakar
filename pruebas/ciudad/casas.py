"""Casas de la ciudad: hileras continuas que siguen el borde de las calles, soportales de la plaza, casas de relleno y atrezo"""
import math, numpy as np
from shapely.geometry import LineString, Polygon, Point, box, MultiPolygon
from shapely.ops import unary_union
from shapely.strtree import STRtree
from malla import *
import plano as pl
from plano import suelo

R = np.random.default_rng(42)
MOD_W, MOD_H = 4.0, 3.2
ESTUCOS = [(.93, .78, .56), (.90, .68, .47), (.95, .86, .68), (.86, .60, .44), (.92, .82, .70), (.84, .72, .52), (.95, .74, .50), (.88, .80, .66), (.80, .58, .42), (.96, .90, .78)]


def uvmod(k, u0=0.0, u1=1.0, v0=0.0, v1=1.0):
    """UV de un módulo del atlas (v0 = abajo)"""
    c, f = k % 4, k // 4; px = 1.2 / 2048; W, H = 512 / 2048, 409 / 2048
    x0, x1 = c * W + px + u0 * (W - 2 * px), c * W + px + u1 * (W - 2 * px); y1, y0 = f * H + px + (1 - v1) * (H - 2 * px), f * H + px + (1 - v0) * (H - 2 * px)
    return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]


def fachada(m, a, b, y0, plantas, h, tipos, col, ancho=MOD_W):
    """Pared de a a b (2D x,z; se mira de frente con a a la izquierda) dividida en módulos"""
    a, b = np.asarray(a, float), np.asarray(b, float); L = np.linalg.norm(b - a); n = max(1, int(round(L / ancho)))
    for p in range(plantas):
        for i in range(n):
            q0, q1 = a + (b - a) * i / n, a + (b - a) * (i + 1) / n; k = tipos(p, i, n); fr = min(1.0, (L / n) / MOD_W * 1.12); u0 = .5 - fr / 2
            yb, yt = y0 + p * h, y0 + (p + 1) * h
            m.quad((q0[0], yb, q0[1]), (q1[0], yb, q1[1]), (q1[0], yt, q1[1]), (q0[0], yt, q0[1]), 'casas', col, uvmod(k, u0, u0 + fr))


def tejado_dos_aguas(m, q, y, cumb, alero=.55, gab=.18, col=(1, 1, 1), lados='', mat='teja', tim=None):
    """q = [f0, f1, b1, b0] (2D: frente izq., frente der., fondo der., fondo izq.). Cumbrera paralela a la fachada"""
    f0, f1, b1, b0 = [np.asarray(v, float) for v in q]; m0, m1 = (f0 + b0) / 2, (f1 + b1) / 2; e = unit(np.append(f1 - f0, 0)[:2]); 
    df0, df1 = unit(f0 - b0), unit(f1 - b1); pen = (cumb) / max(.5, np.linalg.norm(f0 - m0)); P = lambda v, yy: V3(v[0], yy, v[1])
    gi, gd = (0 if 'i' in lados else gab), (0 if 'd' in lados else gab)
    A, B = P(f0 + df0 * alero - e * gi, y - alero * pen), P(f1 + df1 * alero + e * gd, y - alero * pen); C, D = P(m1 + e * gd, y + cumb), P(m0 - e * gi, y + cumb)
    E, G = P(b1 - df1 * alero + e * gd, y - alero * pen), P(b0 - df0 * alero - e * gi, y - alero * pen); t = V3(0, .16, 0)
    m.quad(A + t, B + t, C + t, D + t, mat, col); m.quad(E + t, G + t, D + t, C + t, mat, col)
    m.quad(A, B, B + t, A + t, mat, np.array(col) * .72); m.quad(E, G, G + t, E + t, mat, np.array(col) * .72)
    m.quad(B, A, P(f0, y), P(f1, y), 'madera', (.34, .25, .19)); m.quad(G, E, P(b1, y), P(b0, y), 'madera', (.34, .25, .19))
    m.quad(B, C, C + t, B + t, mat, np.array(col) * .72); m.quad(C, E, E + t, C + t, mat, np.array(col) * .72); m.quad(D, A, A + t, D + t, mat, np.array(col) * .72); m.quad(G, D, D + t, G + t, mat, np.array(col) * .72)
    # cumbrera de tejas
    m.barra(D + V3(0, .2, 0), C + V3(0, .2, 0), .34, .2, mat, np.array(col) * .9)
    return P(m0, y + cumb), P(m1, y + cumb)


def casa(m, q, plantas, h, estilo, col, cumb, y0, detalle=True, medianera=(True, True), tejacol=(1, 1, 1), vuelo=0.0):
    f0, f1, b1, b0 = [np.asarray(v, float) for v in q]; fr = unit((f0 + f1) / 2 - (b0 + b1) / 2); L = np.linalg.norm(f1 - f0); e = unit(f1 - f0)
    y1 = y0 + plantas * h; pared = (1.0, .98, .94) if estilo in ('piedra', 'ladrillo') else col; liso = dict(piedra=13, ladrillo=18).get(estilo, 7)
    bajo = {'estuco': [0, 2, 0, 3, 1], 'madera': [0, 1, 3, 1, 2], 'piedra': [15, 3, 1, 15, 14], 'ladrillo': [3, 1, 15]}[estilo]; alto = {'estuco': [4, 5, 6, 4, 16, 4], 'madera': [8, 9, 10, 11, 9, 8], 'piedra': [12, 14, 12, 13], 'ladrillo': [17, 19, 17]}[estilo]
    sb, sa = R.integers(100, size=2); rep = R.random() < .6
    def tp(p, i, n):
        if p == 0: return bajo[(sb + i * 3) % len(bajo)]
        return alto[(sa + (0 if rep else i) + p * 2 * (not rep)) % len(alto)]
    d = fr * vuelo; g0, g1 = f0 + d, f1 + d
    # planta baja y plantas altas (que en las de entramado vuelan sobre la calle)
    colb = (1.0, .98, .94) if estilo == 'madera' else pared; bt = (lambda p, i, n: [1, 3, 15, 1][(sb + i) % 4]) if estilo == 'madera' else tp
    fachada(m, f0, f1, y0, 1, h, bt, colb); m2 = lambda p, i, n: tp(p + 1, i, n)
    if plantas > 1: fachada(m, g0, g1, y0 + h, plantas - 1, h, m2, pared)
    P = lambda v, yy: V3(v[0], yy, v[1])
    if vuelo:
        m.quad(P(g0, y0 + h), P(f0, y0 + h), P(f1, y0 + h), P(g1, y0 + h), 'madera', (.34, .25, .19))
        m.fino = m.det
        for k in range(int(L / 1.3) + 1):
            c = f0 + e * min(L - .15, .15 + k * 1.3); m.barra(P(c + fr * -.1, y0 + h - .75), P(c + fr * (vuelo + .12), y0 + h - .13), .2, .22, 'madera', (.5, .36, .26))
        m.fino = None
        m.barra(P(g0, y0 + h + .05), P(g1, y0 + h + .05), .2, .26, 'madera', (.5, .36, .26))
    G0, G1 = (g0, g1) if plantas > 1 else (f0, f1)
    # laterales y trasera
    for (a, b) in ((G1, b1), (b0, G0)):
        fachada(m, a, b, y0, plantas, h, lambda p, i, n: liso, np.array(pared) * .96, 5.0)
    fachada(m, b1, b0, y0, plantas, h, lambda p, i, n: liso if (i + p) % 3 else alto[0], np.array(pared) * .92)
    M0, M1 = (G0 + b0) / 2, (G1 + b1) / 2; uv = lambda s: [(uvmod(liso)[0][0] + .02, uvmod(liso)[0][1]), (uvmod(liso)[1][0] - .02, uvmod(liso)[1][1]), ((uvmod(liso)[0][0] + uvmod(liso)[1][0]) / 2, uvmod(liso)[2][1] + .05)]
    m.tris([[P(G1, y1), P(b1, y1), P(M1, y1 + cumb)]], 'casas', pared, uv=[uv(0)]); m.tris([[P(b0, y1), P(G0, y1), P(M0, y1 + cumb)]], 'casas', pared, uv=[uv(0)])
    tejado_dos_aguas(m, (G0, G1, b1, b0), y1, cumb, .55 if detalle else .4, .1, tejacol)
    if not detalle: return
    # chimenea
    if R.random() < .5:
        t = R.uniform(.2, .8); c = M0 + (M1 - M0) * t + fr * R.uniform(-1.6, .6); yy = y1 + cumb * .55; s = .42
        m.caja(c[0] - s, c[0] + s, yy - .6, y1 + cumb + 1.1, c[1] - s, c[1] + s, 'casas', np.array(pared) * .9, 'a'); m.caja(c[0] - s - .12, c[0] + s + .12, y1 + cumb + 1.1, y1 + cumb + 1.28, c[1] - s - .12, c[1] + s + .12, 'teja', tejacol)
    # balcones, toldos, macetas (solo de cerca)
    m.fino = m.det
    nb = max(1, int(round(L / MOD_W)))
    for i in range(nb):
        c0 = G0 + (G1 - G0) * (i + .5) / nb; k = alto[(sa + (0 if rep else i) + (0 if rep else 0)) % len(alto)]
        for p in range(1, plantas):
            yb = y0 + p * h; r = R.random()
            if r < .16 and not vuelo:
                bw = 1.25; o = c0 + fr * .75; A, B = c0 - e * bw, c0 + e * bw; m.barra(P(c0 + fr * .38, yb + .62), P(c0 + fr * .381 + e * .0, yb + .62), .01, .01, 'madera')
                q4 = [A, B, B + fr * .8, A + fr * .8]; m.quad(P(q4[3], yb + .7), P(q4[2], yb + .7), P(q4[1], yb + .7), P(q4[0], yb + .7), 'sillar', (.9, .84, .74)); m.quad(P(q4[0], yb + .5), P(q4[1], yb + .5), P(q4[2], yb + .5), P(q4[3], yb + .5), 'sillar', (.6, .55, .48))
                m.quad(P(q4[3], yb + .5), P(q4[2], yb + .5), P(q4[2], yb + .7), P(q4[3], yb + .7), 'sillar', (.9, .84, .74))
                for (s0, s1) in ((q4[3], q4[2]), (q4[0], q4[3]), (q4[2], q4[1])):
                    m.barra(P(s0, yb + 1.62), P(s1, yb + 1.62), .06, .06, 'hierro', (.13, .12, .12)); nn = max(2, int(np.linalg.norm(s1 - s0) / .3))
                    for j in range(nn + 1): v = s0 + (s1 - s0) * j / nn; m.quad(P(v - unit(s1 - s0) * .02, yb + .7), P(v + unit(s1 - s0) * .02, yb + .7), P(v + unit(s1 - s0) * .02, yb + 1.62), P(v - unit(s1 - s0) * .02, yb + 1.62), 'hierro', (.13, .12, .12))
            elif r < .42 and k in (4, 5, 6, 9, 16):
                w = .62; o = c0 + fr * .2; m2c = (.55, .30, .18); cc = o; yy = yb + .60
                A, B = cc - e * w, cc + e * w; m.barra(P(A, yy), P(B, yy), .3, .26, 'casas' if False else 'teja', (.9, .8, .75))
                for j in range(5):
                    v = A + (B - A) * (j + .5) / 5; g = (.28, .42, .16); fl = [(.85, .12, .14), (.95, .40, .55), (.95, .78, .22), (.80, .18, .40)][R.integers(4)]
                    m.torno([(.0, 0), (.17, .1), (.14, .26), (0, .36)], P(v, yy + .1), 5, 'hoja', g if j % 2 else fl)
    if estilo != 'estuco' or R.random() < .25:
        for i in range(nb):
            if bt(0, i, nb) == 1 and R.random() < .75:
                c0 = f0 + (f1 - f0) * (i + .5) / nb; w = 1.75; c1 = [(.70, .16, .13), (.18, .34, .50), (.82, .62, .22), (.20, .42, .26)][R.integers(4)]
                for s in range(7):
                    a, b = c0 - e * w + e * 2 * w * s / 7, c0 - e * w + e * 2 * w * (s + 1) / 7; cc = c1 if s % 2 == 0 else (.93, .89, .80); hi, lo = y0 + 3.0, y0 + 2.35
                    m.quad(P(a + fr * 1.6, lo), P(b + fr * 1.6, lo), P(b + fr * .05, hi), P(a + fr * .05, hi), 'tela', cc); m.quad(P(a + fr * .05, hi - .03), P(b + fr * .05, hi - .03), P(b + fr * 1.6, lo - .03), P(a + fr * 1.6, lo - .03), 'tela', np.array(cc) * .6)
                    m.quad(P(a + fr * 1.6, lo - .3), P(b + fr * 1.6, lo - .3), P(b + fr * 1.6, lo), P(a + fr * 1.6, lo), 'tela', np.array(cc) * .92)
                for s in (-1, 1): m.barra(P(c0 + e * w * s + fr * 1.55, y0), P(c0 + e * w * s + fr * 1.55, lo + .02), .08, .08, 'madera', (.5, .38, .28))
    m.fino = None


def faroles(m, p, fr, y):
    P = lambda v, yy: V3(v[0], yy, v[1]); m.barra(P(p, y), P(p + fr * .75, y + .12), .05, .05, 'hierro', (.12, .11, .11)); c = P(p + fr * .75, y - .42)
    m.torno([(.10, 0), (.17, .34), (.05, .5), (0, .54)], c, 6, 'hierro', (.16, .14, .12), liso=False); m.torno([(.095, .03), (.15, .31)], c + V3(0, 0, 0), 6, 'luz', (1.0, .78, .42), liso=False, ax=1.06, az=1.06)


def cortes_anillo(an, lmin, lmax):
    """Parte un borde (visto con el hueco de la calle a la derecha) en tramos de casa respetando las esquinas"""
    p = np.array(an); seg = np.linalg.norm(np.diff(p, axis=0), axis=1); s = np.concatenate([[0], np.cumsum(seg)]); tot = s[-1]
    d = np.diff(p, axis=0); a = np.arctan2(d[:, 1], d[:, 0]); g = np.abs((np.roll(a, -1) - a + math.pi) % math.tau - math.pi); esq = [s[i + 1] for i in range(len(g)) if g[i] > math.radians(33)]
    esq = sorted(set([0.0] + [e for e in esq if e < tot - .5])); cor = []
    for i, e in enumerate(esq):
        f = esq[i + 1] if i + 1 < len(esq) else tot; L = f - e; n = max(1, int(round(L / R.uniform(lmin, lmax)))); w = R.uniform(.8, 1.2, n); w = np.cumsum(w / w.sum()) * L; cor += [e] + [e + x for x in w[:-1]]
    pt = lambda t: np.array([np.interp(t % tot, s, p[:, 0]), np.interp(t % tot, s, p[:, 1])]); cor = np.array(cor); return [(pt(t), pt(cor[(i + 1) % len(cor)] if i + 1 < len(cor) else tot)) for i, t in enumerate(cor)]


def hileras(m, prop):
    calle = pl.calles().intersection(box(-pl.ANCHO, 2.5, pl.ANCHO, pl.ZC + 1)); ocup = []; frentes = []
    limite = box(-pl.ANCHO + 3, 4.5, pl.ANCHO - 3, pl.ZC + 4); octo = pl.octogono(pl.PLAZA[2] + .6)
    zona = limite.difference(calle); prohib = unary_union([box(-200, pl.ZM - 4.5, 200, pl.ZM + 4.5)])
    for g in ([calle] if calle.geom_type == 'Polygon' else calle.geoms):
        for k, an in enumerate([g.exterior] + list(g.interiors)):
            cs = list(an.simplify(.12).coords)
            # la calle a la izquierda del sentido de marcha → la casa mira hacia la calle con f0 → f1 de izquierda a derecha visto desde la calle
            ccw = an.is_ccw if hasattr(an, 'is_ccw') else True
            if ccw == (k == 0): cs = cs[::-1]
            for a, b in cortes_anillo(cs, 7.0, 10.5): frentes.append((a, b))
    frentes.sort(key=lambda q: (q[0][1] + q[1][1]))
    for a, b in frentes:
        c = (a + b) / 2; L = np.linalg.norm(b - a)
        if L < 1.2 or c[1] < 6.5 or c[1] > pl.ZC - 1.5 or abs(c[1] - pl.ZM) < 5.0: continue
        e = (b - a) / L; fr = np.array([-e[1], e[0]])           # hacia la calle
        if calle.distance(Point(c + fr * .6)) > .01: fr = -fr; a, b = b, a; e = -e
        ray = LineString([c - fr * .3, c - fr * 26]).difference(zona.buffer(-.02)); t = 26.0
        its = LineString([c - fr * .5, c - fr * 26]).intersection(zona); its = [its] if its.geom_type == 'LineString' else list(getattr(its, 'geoms', []))
        its = [i for i in its if i.length > 0 and i.distance(Point(c - fr * .5)) < .2]; t = its[0].length + .5 if its else .5
        if t < 1.5: continue
        D = min(R.uniform(8.0, 10.0), t * .485 if t < 25 else 10); plaza = octo.distance(Point(c)) < .8; parvis = c[1] > pl.ZP0 + 2 and abs(c[0]) > 36
        Lb = L
        if D < 3.0:         # casi sin fondo: tapia de piedra con albardilla
            P = lambda v, yy: V3(v[0], yy, v[1]); y = suelo(c[1]); h = 4.2; q = [a, b, b - fr * D, a - fr * D]
            for i in range(4): m.quad(P(q[i], y - .5), P(q[(i + 1) % 4], y - .5), P(q[(i + 1) % 4], y + h), P(q[i], y + h), 'muralla', (.95, .86, .72))
            m.quad(P(q[0], y + h), P(q[1], y + h), P(q[2], y + h), P(q[3], y + h), 'teja'); ocup.append(Polygon(q)); continue
        a2, b2 = a - fr * D, b - fr * D
        q = [a - fr * .12, b - fr * .12, b2, a2]; po = Polygon(q)
        if not po.is_valid or po.area < 4: continue
        for _ in range(5):           # que no pise otra calle ni otra casa
            inv = calle.buffer(-.05).intersection(po).area; 
            if inv < .3: break
            D *= .72; q = [q[0], q[1], b - fr * D, a - fr * D]; po = Polygon(q)
        y = float(suelo(c[1])) - .35
        if plaza: soportal(m, q, y + .35, fr, e); ocup.append(po); prop.append(('plaza', c, fr, e, L)); continue
        r = R.random(); est = 'estuco' if r < .52 else ('madera' if r < .76 else ('piedra' if r < .92 else 'ladrillo'))
        if parvis: est = 'piedra' if r < .6 else 'estuco'
        pls = int(R.choice([2, 3, 4, 5], p=[.10, .36, .38, .16])); 
        if parvis: pls = 4
        h = R.uniform(2.95, 3.3); cumb = min(D * .5 * R.uniform(.46, .58), 3.4); tj = np.array([1, 1, 1]) * R.uniform(.82, 1.08) * np.array([1, R.uniform(.94, 1.03), R.uniform(.9, 1.05)])
        casa(m, q, pls, h, est, np.array(ESTUCOS[R.integers(len(ESTUCOS))]) * R.uniform(.92, 1.05), cumb, y, True, tejacol=tj, vuelo=.65 if est == 'madera' and pls > 1 and L > 4 else 0.0)
        ocup.append(po); prop.append(('casa', c - fr * .1, fr, e, L))
    return ocup, zona


def soportal(m, q, y, fr, e):
    """Edificio de la plaza: arquería abajo (se ve el fondo en sombra), galería arriba y tejado"""
    a, b, b2, a2 = q; L = np.linalg.norm(b - a); n = max(1, int(round(L / 4.3))); w = L / n; P = lambda v, yy: V3(v[0], yy, v[1]); H1, H2 = 5.0, 4.2; pie = (.97, .90, .78)
    pol = Polygon([(0, -.4), (L, -.4), (L, H1), (0, H1)])
    for i in range(n): pol = pol.difference(Polygon(mueve(medio_punto(w - 1.15, 2.7, 9, -.5), (i + .5) * w)))
    m.panel(pol, P(a, y), V3(e[0], 0, e[1]), V3(0, 1, 0), 'sillar', pie, fondo=.7)
    g = 3.2; A, B = a - fr * g, b - fr * g
    fachada(m, A, B, y - .4, 1, H1 + .4, lambda p, i, k: [3, 1, 15, 1][(i + int(a[0])) % 4], (.80, .72, .62)); m.quad(P(A, y + .12), P(a - fr * .7, y + .12), P(b - fr * .7, y + .12), P(B, y + .12)[...], 'marmol', (.55, .5, .45)) if False else m.quad(P(a, y + .14), P(b, y + .14), P(B, y + .14), P(A, y + .14), 'sillar', (.62, .56, .48))
    m.quad(P(A, y + H1 - .3), P(B, y + H1 - .3), P(b, y + H1 - .3), P(a, y + H1 - .3), 'madera', (.45, .34, .26))
    for i in range(n + 1):
        c = a + e * min(max(i * w, .3), L - .3); m.caja(c[0] - .1, c[0] + .1, 0, .01, c[1] - .1, c[1] + .1, 'sillar') if False else None
        m.barra(P(c + fr * .08, y + 2.55), P(c + fr * .081, y + 2.9), .9, .9, 'sillar', pie) if False else None
    # cornisa y galería alta de arquillos
    for yy, s, h in ((y + H1, .28, .34), (y + H1 + H2 - .3, .34, .42)): m.barra(P(a + fr * s / 2, yy), P(b + fr * s / 2, yy), s, h, 'sillar', (1, .95, .84))
    pol = Polygon([(0, H1), (L, H1), (L, H1 + H2), (0, H1 + H2)]); k = n * 2
    for i in range(k): pol = pol.difference(Polygon(mueve(medio_punto(L / k - .62, H1 + 2.5, 7, H1 + .95), (i + .5) * L / k)))
    m.panel(pol, P(a, y), V3(e[0], 0, e[1]), V3(0, 1, 0), 'casas', (.95, .72, .50), fondo=.45, uv=lambda v: np.stack([uvmod(7)[0][0] + .01 + (v[..., 0] / 4.6 % 1.0) * .0 + np.clip((v[..., 0] / L), 0, 1) * .22, uvmod(7)[2][1] + .01 + np.clip(1 - (v[..., 1] - H1) / H2, 0, 1) * .17], -1), mat_f='sillar', col_f=pie)
    A, B = a - fr * 1.8, b - fr * 1.8; fachada(m, A, B, y + H1, 1, H2, lambda p, i, k: [5, 4, 16][i % 3], (.78, .60, .44)); m.quad(P(a, y + H1 + .2), P(b, y + H1 + .2), P(B, y + H1 + .2), P(A, y + H1 + .2), 'sillar', (.6, .54, .46))
    for s in (a, b): 
        d = a2 if s is a else b2; ff = (lambda x: x) if s is b else None; p0, p1 = (s, d) if s is b else (d, s); fachada(m, p0, p1, y - .4, 1, H1 + H2 + .4, lambda p, i, k: 7, (.9, .72, .52), 5.0)
    fachada(m, b2, a2, y - .4, 3, (H1 + H2 + .4) / 3, lambda p, i, k: [4, 7, 6][(i + p) % 3], (.9, .74, .55)); cumb = np.linalg.norm(a - a2) * .25
    tejado_dos_aguas(m, (a, b, b2, a2), y + H1 + H2, cumb, .8, .02, (1.02, 1, .97))


def casita(m, q, h, col, cumb, y):
    f0, f1, b1, b0 = [np.asarray(v, float) for v in q]; P = lambda v, yy: V3(v[0], yy, v[1]); p = max(1, int(round(h / 3.1))); al = (4, 5, 6, 7); a = R.integers(4); fachada(m, f0, f1, y, p, h / p, lambda i, j, n: al[(a + j) % 4], col, 5.0); fachada(m, b1, b0, y, p, h / p, lambda i, j, n: al[(a + j + 1) % 4], col, 5.0); M0, M1 = (f0 + b0) / 2, (f1 + b1) / 2; u = uvmod(7)
    for A, B, M in ((f1, b1, M1), (b0, f0, M0)): m.quad(P(A, y), P(B, y), P(B, y + h), P(A, y + h), 'casas', col, uvmod(7)); m.tris([[P(A, y + h), P(B, y + h), P(M, y + h + cumb)]], 'casas', col, uv=[[u[0], u[1], ((u[0][0] + u[1][0]) / 2, u[2][1] + .05)]])
    e = unit(f1 - f0) * .2; d = unit(f0 - b0) * .5; k = cumb / (np.linalg.norm(f0 - b0) / 2) * .5; tj = np.array([1, 1, 1]) * R.uniform(.8, 1.06); m.quad(P(f0 + d - e, y + h - k), P(f1 + d + e, y + h - k), P(M1 + e, y + h + cumb), P(M0 - e, y + h + cumb), 'teja', tj); m.quad(P(b1 - d + e, y + h - k), P(b0 - d - e, y + h - k), P(M0 - e, y + h + cumb), P(M1 + e, y + h + cumb), 'teja', tj)


def relleno(m, ocup, zona):
    """Manzanas por dentro: casas sencillas mirando hacia la calle más cercana"""
    t = STRtree(ocup); calle = pl.calles(); hechas = []; n = 0
    cand = R.uniform([-pl.ANCHO + 9, 12], [pl.ANCHO - 9, 630], (2600, 2)); muro = box(-200, pl.ZM - 6, 200, pl.ZM + 6); cat = box(-44, pl.ZC - 2, 44, pl.ZAB + 34)
    for c in cand:
        p = Point(c); d = calle.distance(p)
        if d < 9 or muro.distance(p) < 7 or cat.distance(p) < 9: continue
        W, D = R.uniform(8, 13), R.uniform(7.5, 9.5); a = R.choice([0, math.pi / 2]) + R.normal(0, .12); e = np.array([math.cos(a), math.sin(a)]); f = np.array([-e[1], e[0]])
        q = [c - e * W / 2 + f * D / 2, c + e * W / 2 + f * D / 2, c + e * W / 2 - f * D / 2, c - e * W / 2 - f * D / 2]; po = Polygon(q); g = po.buffer(.7)
        if any(ocup[i].intersects(g) for i in t.query(g)) or any(h.intersects(g) for h in hechas if h.distance(p) < 12): continue
        hechas.append(po); y = float(suelo(min(c[1], pl.ZR - 5))); pls = int(R.choice([2, 3, 3])); est = 'estuco' if R.random() < .8 else 'piedra'; tj = np.array([1, 1, 1]) * R.uniform(.8, 1.06)
        casita(m, q, pls * 3.1, np.array(ESTUCOS[R.integers(len(ESTUCOS))]) * R.uniform(.9, 1.04), D * .27, y - .4); n += 1
    return hechas


def atrezo(m, prop):
    """Faroles en las fachadas, guirnaldas y pendones que cruzan la calle, puestos del mercado, barriles y carros"""
    m.fino = m.det
    P = lambda v, yy: V3(v[0], yy, v[1]); luces = []; calle = pl.calles()
    for i, (t, c, fr, e, L) in enumerate(prop):
        y = float(suelo(c[1]))
        if t == 'casa' and i % 3 == 0 and L > 4: q = c - e * (L / 2 - .3) + fr * .05; faroles(m, q, fr, y + 3.6); luces.append(tuple(P(q + fr * .75, y + 3.3)))
        r = R.random()
        if t == 'casa' and r < .34 and L > 5:
            q = c + e * R.uniform(-L * .3, L * .3) + fr * .75
            for k in range(R.integers(1, 4)):
                v = q + e * k * .8; hh = R.uniform(.75, 1.0)
                if r < .17: m.torno([(.26, 0), (.34, hh * .5), (.27, hh), (0, hh)], P(v, y), 8, 'madera', (.72, .52, .36)); [m.torno([(.30 + .02, yy - .03), (.30 + .02, yy + .03)], P(v, y), 8, 'hierro', (.2, .19, .18)) for yy in (hh * .2, hh * .8)]
                else: s = R.uniform(.3, .42); m.caja(v[0] - s, v[0] + s, y, y + s * 1.7, v[1] - s, v[1] + s, 'madera', np.array((.85, .66, .46)) * R.uniform(.8, 1.1), 'a')
        if t == 'plaza' and i % 2 == 0:       # puesto del mercado, pegado a los arcos
            w = 1.9; q = c + fr * 1.7; col = [(.74, .17, .14), (.20, .36, .52), (.84, .64, .22), (.22, .44, .28)][i // 2 % 4]
            for sx in (-1, 1):
                for sz in (-1, 1): m.barra(P(q + e * w * sx + fr * sz, y), P(q + e * w * sx + fr * sz, y + 2.5), .1, .1, 'madera', (.6, .45, .33))
            for s in range(6):
                a, b = q - e * (w + .2) + e * 2 * (w + .2) * s / 6, q - e * (w + .2) + e * 2 * (w + .2) * (s + 1) / 6; cc = col if s % 2 == 0 else (.94, .90, .82)
                for sz in (1, -1):
                    A, B, C, D = P(a + fr * 1.35 * sz, y + 2.35), P(b + fr * 1.35 * sz, y + 2.35), P(b, y + 3.15), P(a, y + 3.15)
                    if sz < 0: A, B, C, D = B, A, D, C
                    m.quad(A, B, C, D, 'tela', cc); m.quad(D, C, B, A, 'tela', np.array(cc) * .55)
            m.barra(P(q - e * w, y + .95), P(q + e * w, y + .95), 1.3, .12, 'madera', (.75, .56, .4))
            for s in range(8):
                v = q + e * R.uniform(-w * .85, w * .85) + fr * R.uniform(-.45, .45); cc = [(.86, .30, .12), (.80, .10, .10), (.90, .75, .2), (.40, .58, .18), (.62, .40, .22)][R.integers(5)]; m.torno([(.0, 0), (.16, .08), (.15, .2), (0, .28)], P(v, y + 1.0), 6, 'hoja', cc)
    # guirnaldas de banderines de lado a lado y ropa tendida
    m.fino = None
    cen = LineString(pl.curva(pl.CENTRAL)); iz = LineString(pl.curva(pl.IZQ)); de = LineString(pl.curva(pl.DER)); av = LineString(pl.curva(pl.AV)); ai = LineString(pl.curva(pl.AV_I)); ad = LineString(pl.curva(pl.AV_D))
    cols = [(.78, .14, .13), (.93, .74, .20), (.16, .34, .60), (.20, .48, .28), (.94, .91, .84)]
    for ln, w, ds in ((cen, 10.4, (34, 58, 104, 126, 150)), (iz, 9.0, (40, 66, 110, 150)), (de, 9.0, (36, 60, 118, 152)), (av, 11.4, (24, 48, 70)), (ai, 8.0, (30, 62)), (ad, 8.0, (34, 60))):
        for k, d in enumerate(ds):
            if d > ln.length - 6: continue
            c = np.array(ln.interpolate(d).coords[0]); t = unit(np.array(ln.interpolate(d + 1).coords[0]) - c); s = np.array([-t[1], t[0]]); y = float(suelo(c[1])) + (12.4 if w > 10 else 11.6) - .9 * (k % 2)
            A, B = c - s * w, c + s * w; n = 16; q = [A + (B - A) * i / n for i in range(n + 1)]; yy = [y - 1.5 * (1 - (2 * i / n - 1) ** 2) for i in range(n + 1)]; te = k % 3 == 1
            for i in range(n):
                m.barra(P(q[i], yy[i]), P(q[i + 1], yy[i + 1]), .03, .03, 'hierro', (.25, .2, .15)); a, b = P(q[i], yy[i]), P(q[i + 1], yy[i + 1]); u = (b - a)
                if te:
                    if i % 2 == 0: h = V3(0, -1.0 - .3 * (i % 3), 0); cc = [(.93, .92, .88), (.55, .65, .80), (.85, .55, .45), (.93, .92, .88)][i // 2 % 4]; a1, b1 = a + u * .1, b + u * .3; [m.quad(*z, 'tela', cc) for z in ((a1 + h, b1 + h, b1, a1), (b1 + h, a1 + h, a1, b1))]
                else: a1, b1 = a + u * .12, a + u * .88; p3 = (a1 + b1) / 2 - V3(0, .95, 0); m.tris([[a1, p3, b1], [b1, p3, a1]], 'tela', cols[i % 5])
    return luces


def fuente(m):
    x, z, r = pl.FUENTE; y = float(suelo(z)); P = V3(x, y, z); s = (.95, .90, .80)
    m.torno([(6.3, 0), (6.3, .3), (5.9, .35), (5.9, .95), (6.1, 1.0), (6.1, 1.2), (5.5, 1.2), (5.45, .5)], P, 8, 'sillar', s, liso=False); m.torno([(5.6, .85), (0, .85)], P, 8, 'agua', (.30, .52, .58), liso=False)
    m.torno([(1.5, .4), (1.4, 1.3), (.7, 1.6), (.55, 3.0), (.8, 3.2), (2.7, 3.7), (2.9, 4.0), (2.6, 3.95), (.4, 3.8), (.36, 5.2), (.5, 5.3), (1.4, 5.7), (1.5, 5.9), (1.3, 5.85), (.3, 5.7), (.3, 6.4)], P, 14, 'sillar', s)
    m.torno([(2.5, 3.9), (0, 3.9)], P, 14, 'agua', (.34, .56, .62)); estatua(m, P + V3(0, 6.3, 0), 1.25, (.66, .62, .52), 'sillar', 0.0, espada=True)
    for k in range(6):
        a = k * math.pi / 3; d = V3(math.cos(a), 0, math.sin(a)); p = [P + d * (2.8 + .9 * t) + V3(0, 3.95 - 3.1 * t * t, 0) for t in np.linspace(0, 1, 5)]; w = np.cross(d, [0, 1, 0]) * .13
        for i in range(4): m.quad(p[i + 1] - w, p[i + 1] + w, p[i] + w, p[i] - w, 'agua', (.75, .88, .92)); m.quad(p[i] - w, p[i] + w, p[i + 1] + w, p[i + 1] - w, 'agua', (.75, .88, .92))


def estatua(m, p, e, col, mat='sillar', rumbo=0.0, espada=False, alas=False, cap=False):
    """Figura con túnica: e = escala (1 ≈ 1,9 m de alto)"""
    s = Malla(); c = col
    s.torno([(.42, 0), (.40, .1), (.33, .5), (.27, .95), (.29, 1.2), (.30, 1.38), (.20, 1.5), (.09, 1.56)], (0, 0, 0), 14, mat, c, az=.78, lobulos=7, hond=.07); s.torno([(.0, 1.5), (.10, 1.55), (.135, 1.68), (.12, 1.80), (.07, 1.87), (0, 1.89)], (0, 0, .02), 10, mat, c)
    if cap: s.torno([(.24, 1.36), (.21, 1.6), (.18, 1.82), (.08, 1.98), (0, 2.02)], (0, 0, -.035), 10, mat, np.array(c) * .8)
    for k in (-1, 1): s.barra((k * .27, 1.34, 0), (k * .30, .98, .14), .15, .15, mat, c); s.barra((k * .30, 1.0, .12), (k * .06, 1.06, .33), .12, .12, mat, c)
    if espada: s.barra((0, .1, .36), (0, 1.12, .36), .07, .03, mat, c); s.barra((-.18, 1.02, .36), (.18, 1.02, .36), .05, .05, mat, c)
    if alas:
        for k in (-1, 1):
            for f in range(5): a = .35 + f * .26; r = 1.15 - f * .1; q = V3(k * .1, 1.3, -.16); t = q + V3(k * math.sin(a) * r, math.cos(a) * r * .9, -.12); w = V3(k * math.cos(a), -math.sin(a), 0) * .13; s.quad(q - w * .4, q + w * .4, t + w, t - w, mat, c); s.quad(t - w, t + w, q + w * .4, q - w * .4, mat, c)
    m.une(s, giro_y(rumbo) * e, p)


def suelos(m):
    """Adoquinado de las calles y plazas (algo más ancho que lo transitable)"""
    calle = pl.calles().buffer(1.2, join_style=2).intersection(box(-pl.ANCHO, -14, pl.ANCHO, pl.ZC + 1.0)); calle = unary_union([calle] + [box(x - w - 1.5, -14, x + w + 1.5, 4) for x, w, _ in pl.PUERTAS1])
    paso = 6.0; zs = np.arange(-14, pl.ZC + 1.1, paso); fila = {}
    for z0 in zs:
        c = calle.intersection(box(-pl.ANCHO, z0, pl.ANCHO, min(z0 + paso, pl.ZC + 1.0)))
        for g in (c.geoms if hasattr(c, 'geoms') else [c]):
            if g.geom_type != 'Polygon' or g.area < .01: continue
            an = [np.array(g.exterior.coords)[:-1]] + [np.array(h.coords)[:-1] for h in g.interiors]; v = np.concatenate(an); t = earcut.triangulate_float64(v, np.cumsum([len(a) for a in an]).astype(np.uint32)).reshape(-1, 3); q = v[t]
            ar = (q[:, 1, 0] - q[:, 0, 0]) * (q[:, 2, 1] - q[:, 0, 1]) - (q[:, 1, 1] - q[:, 0, 1]) * (q[:, 2, 0] - q[:, 0, 0]); q[ar > 0] = q[ar > 0][:, ::-1]
            p = np.stack([q[..., 0], suelo(q[..., 1]) + .06, q[..., 1]], -1); cen = p.mean(1); plz = pl.octogono(pl.PLAZA[2] - 2).contains_properly if False else None
            m.tris(p, 'adoquin', (1.0, .97, .92))
    # losas claras en la plaza de la catedral y anillos en la plaza central
    for r0, r1 in ((14, 15), (26, 27.2), (38, 39.4)):
        X = []; 
        for k in range(17):
            a = k * math.tau / 16 + math.pi / 16; X.append([V3(math.cos(a) * r + pl.PLAZA[0], suelo(pl.PLAZA[1] + math.sin(a) * r) + .085, math.sin(a) * r + pl.PLAZA[1]) for r in (r0, r1)])
        for k in range(16): m.quad(X[k][0], X[k + 1][0], X[k + 1][1], X[k][1], 'sillar', (.86, .80, .70)); 
    for k in range(8):
        a = k * math.tau / 8 + math.pi / 8; d = np.array([math.cos(a), math.sin(a)]); s = np.array([-d[1], d[0]]) * .5; q = [d * 7 - s, d * 7 + s, d * 44 + s, d * 44 - s]; m.quad(*[V3(v[0] + pl.PLAZA[0], suelo(v[1] + pl.PLAZA[1]) + .08, v[1] + pl.PLAZA[1]) for v in q], 'sillar', (.86, .80, .70))
    for i in range(-7, 8): 
        for (x0, x1, z0, z1) in ((i * 5.6 - .3, i * 5.6 + .3, pl.ZP0 + 6, pl.ZC),):
            for z in np.arange(z0, z1, 8): m.quad(V3(x0, suelo(z) + .08, z), V3(x0, suelo(min(z + 8, z1)) + .08, min(z + 8, z1)), V3(x1, suelo(min(z + 8, z1)) + .08, min(z + 8, z1)), V3(x1, suelo(z) + .08, z), 'sillar', (.88, .83, .74))


def ciudad():
    m = Malla(); m.det = Malla(); prop = []; ocup, zona = hileras(m, prop); n1 = m.n_tri(); h = relleno(m, ocup, zona); n2 = m.n_tri(); l = atrezo(m, prop); fuente(m); suelos(m)
    print('hileras', len(prop), 'casas', n1, 'tri; relleno', len(h), n2 - n1, 'tri; atrezo y suelo', m.n_tri() - n2, 'tri; fino', m.det.n_tri()); return m, l


if __name__ == '__main__': ciudad()
