"""VALDESOL: el plano de la ciudad. Todo a mano salvo el relleno: calles que se retuercen, barrios, solares y edificios que miran cada uno a su calle.
x = a la izquierda yendo al norte, z = al norte, en metros desde el principio del sector.  python3 ciudad_plano.py → /tmp/hi/plano.png"""
import numpy as np, sys
from shapely.geometry import Polygon, LineString, Point, box, MultiPolygon
from shapely.affinity import rotate, translate
from shapely.ops import unary_union
from shapely.prepared import prep
from shapely.strtree import STRtree

pi = np.pi
# nombre: (puntos, ancho de calzada, acera, barrio, adelanto de la fachada)
CALLES = {
    "autovia": ([(0, 250), (0, 430), (4, 560), (-8, 700), (-20, 800), (-22, 880), (-14, 960), (14, 1040), (34, 1092)], 20.0, 0.0, "via", 0),
    "salida": ([(-19, 935), (-34, 985), (-58, 1040), (-76, 1100), (-80, 1142)], 8.0, 1.6, "via", 0),
    "ronda_o": ([(-60, 1046), (-112, 1018), (-172, 990), (-222, 1012), (-246, 1082), (-238, 1166)], 8.0, 2.0, "comercio", 3.0),
    "ronda_e": ([(92, 1167), (112, 1106), (106, 1040), (142, 984), (196, 968), (232, 1010), (238, 1076)], 8.5, 2.0, "fabricas", 4.0),
    "sol": ([(-62, 1186), (-44, 1232), (-4, 1292), (30, 1368), (26, 1452), (-14, 1530), (-58, 1612), (-62, 1690), (-34, 1762), (-4, 1812)], 14.0, 3.6, "bloques", 1.5),
    "fabricas": ([(-54, 1160), (14, 1156), (88, 1166), (160, 1202), (216, 1280), (236, 1376), (216, 1480), (168, 1570), (150, 1660), (122, 1742), (64, 1806), (22, 1832)], 11.0, 2.4, "fabricas", 7.0),
    "comercio": ([(-106, 1160), (-168, 1146), (-236, 1168), (-282, 1228), (-286, 1306), (-240, 1372), (-164, 1404), (-84, 1396), (-20, 1376), (28, 1378)], 11.0, 2.6, "comercio", 5.0),
    "cuesta": ([(-284, 1318), (-306, 1372), (-312, 1440), (-286, 1510), (-296, 1586), (-274, 1664), (-226, 1716)], 7.5, 1.8, "chalets", 4.0),
    "jazmin": ([(-288, 1522), (-238, 1532), (-196, 1508), (-172, 1524)], 6.5, 1.6, "chalets", 4.0),
    "mimosa": ([(-294, 1590), (-340, 1612), (-358, 1660), (-340, 1712)], 6.5, 1.6, "chalets", 4.0),
    "adelfa": ([(-226, 1716), (-262, 1772), (-250, 1832), (-206, 1858)], 6.5, 1.6, "chalets", 4.0),
    "torres": ([(30, 1390), (78, 1398), (116, 1440), (114, 1508), (72, 1562), (20, 1588), (-40, 1596)], 8.5, 2.6, "bloques", 5.0),
    "pinar": ([(114, 1500), (152, 1486), (196, 1504)], 7.0, 2.0, "bloques", 4.0),
    "mayor": ([(8, 1862), (-6, 1912), (18, 1968), (22, 2024), (-10, 2078), (-34, 2130), (-20, 2186), (16, 2232), (26, 2268)], 7.0, 1.7, "viejo", 0.0),
    "olmo": ([(-4, 1916), (-54, 1930), (-104, 1966), (-122, 2026), (-96, 2082), (-36, 2120)], 5.5, 1.3, "viejo", 0.0),
    "botica": ([(20, 1976), (66, 1982), (104, 2022), (102, 2086), (58, 2136), (-18, 2176)], 5.5, 1.3, "viejo", 0.0),
    "sastres": ([(-118, 2012), (-176, 2002), (-236, 2034), (-256, 2096), (-222, 2158), (-156, 2194), (-84, 2208), (-14, 2198)], 6.5, 1.6, "viejo", 0.0),
    "hierro": ([(104, 2034), (168, 2030), (226, 2070), (242, 2140), (206, 2206), (140, 2246), (52, 2286)], 6.5, 1.6, "viejo", 0.0),
    "gato": ([(-96, 2068), (-58, 2046), (-22, 2056), (6, 2050)], 3.2, 0.0, "viejo", 0.0),
    "norte": ([(28, 2330), (22, 2396), (-14, 2468), (-38, 2552), (-22, 2640), (0, 2716), (2, 2776)], 16.0, 4.0, "norte", 2.0),
    "hospital": ([(18, 2402), (84, 2404), (156, 2436), (192, 2504), (170, 2588), (100, 2640), (40, 2658), (-16, 2650)], 9.0, 2.6, "norte", 4.0),
    "cocheras": ([(-16, 2472), (-88, 2452), (-166, 2470), (-212, 2532), (-188, 2610), (-118, 2660), (-20, 2660)], 9.0, 2.6, "norte", 4.0),
    "estacion": ([(30, 2290), (-30, 2302), (-104, 2290), (-172, 2266), (-220, 2170)], 7.5, 2.0, "viejo", 0.0),
    "autovia_n": ([(2, 2776), (2, 2860), (-6, 3000), (6, 3160), (0, 3420), (0, 3700)], 20.0, 0.0, "via", 0),
}
ROTONDAS = [(-80, 1164, 21.0, 7.5), (4, 1838, 20.0, 0.0), (30, 2300, 25.0, 0.0)]          # x, z, radio, isleta (0 = plaza)
MURO_S, MURO_N = 862.0, 2788.0
# el valle donde cabe la ciudad: por fuera, la sierra
VALLE = [(150, 700), (212, 800), (262, 900), (280, 1060), (322, 1180), (346, 1340), (336, 1500), (292, 1620), (262, 1760), (246, 1900), (292, 2010), (316, 2130), (292, 2260), (252, 2350), (276, 2460), (258, 2600), (190, 2720), (128, 2830), (104, 2960),
         (-104, 2960), (-140, 2830), (-226, 2740), (-286, 2620), (-292, 2480), (-274, 2330), (-318, 2200), (-340, 2060), (-324, 1930), (-360, 1840), (-412, 1720), (-412, 1590), (-376, 1460), (-372, 1320), (-356, 1180), (-322, 1060), (-278, 940), (-236, 820), (-170, 700)]
ALTO_CHALETS = 7.0


def curva(p, paso=2.5):
    p = np.array(p, float); P = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]]); o = []
    for i in range(1, len(P) - 2):
        a, b, c, d = P[i - 1:i + 3]; n = max(2, int(np.hypot(*(c - b)) / 1.0)); t = np.linspace(0, 1, n, endpoint=False)[:, None]
        o.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    o = np.vstack(o + [p[-1:]]); s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(o, axis=0).T))]); n = max(2, int(round(s[-1] / paso))); q = np.linspace(0, s[-1], n + 1)
    return np.stack([np.interp(q, s, o[:, j]) for j in (0, 1)], 1)


EJE = {n: curva(c[0]) for n, c in CALLES.items()}
CALZADA = {n: LineString(EJE[n]).buffer(CALLES[n][1] / 2, cap_style="flat", join_style="round") for n in CALLES}
REDONDA = [Point(x, z).buffer(r, 24) for x, z, r, _ in ROTONDAS]; GIRA = [q for q, o in zip(REDONDA, ROTONDAS) if o[3]]
ASFALTO = unary_union([(c.difference(unary_union(REDONDA[1:])) if n != "x" else c) for n, c in CALZADA.items()] + GIRA).buffer(3).buffer(-3)
VIARIO = unary_union([LineString(EJE[n]).buffer(c[1] / 2 + c[2], cap_style="round" if c[2] else "flat") for n, c in CALLES.items()] + [q.buffer(3.6) for q in REDONDA]).buffer(2).buffer(-2)
V = Polygon(VALLE); V = V.buffer(40).buffer(-40).buffer(-30).buffer(30)
DENTRO = V.intersection(box(-900, MURO_S + 5, 900, MURO_N - 5)).buffer(-9)
# la ladera de los chalets: una terraza siete metros más alta
TERRAZA = Polygon([(-420, 1420), (-352, 1426), (-262, 1440), (-196, 1468), (-142, 1494), (-136, 1560), (-150, 1640), (-166, 1700), (-166, 1780), (-176, 1880), (-240, 1912), (-420, 1900)]).buffer(12).buffer(-12)


def rect(x, z, a, w, d, hacia=0.0):
    """Rectángulo w (de lado) × d (de fondo) centrado en (x, z) y con la fachada mirando a «a». hacia = lo que se echa atrás desde el punto"""
    c, s = np.cos(a), np.sin(a); q = [(-w / 2, d / 2), (w / 2, d / 2), (w / 2, -d / 2), (-w / 2, -d / 2)]; return Polygon([(x + u * c + (v - hacia) * s, z - u * s + (v - hacia) * c) for u, v in q])


# lo importante, puesto a mano: nombre: (x, z, giro de la fachada, ancho del solar, fondo)
HITOS = {
    "hiper": (-186, 1268, 2.72, 66, 50), "aparcamiento": (-208, 1210, 2.72, 76, 50), "gasolinera": (-136, 1104, 0.30, 36, 34), "neumaticos": (52, 1206, 2.96, 26, 22),
    "cemento": (292, 1336, -1.42, 84, 86), "hilaturas": (132, 1318, 1.05, 62, 76), "naves": (284, 1500, -1.90, 62, 64), "desguace_c": (184, 1096, 0.9, 46, 44),
    "torre7": (72, 1480, 1.45, 17, 15), "torre9": (40, 1524, 2.3, 17, 15), "torre12": (162, 1534, -0.5, 17, 15), "obra": (76, 1640, 0.35, 40, 34), "colegio": (-118, 1470, 0.55, 62, 52),
    "cine": (48, 1874, -2.75, 26, 34), "comisaria": (-50, 1852, 1.45, 28, 30), "mercado": (66, 2060, -1.9, 34, 26), "torre_reloj": (-58, 2000, 0.5, 9, 9), "hotel": (78, 2338, -1.75, 24, 20), "estacion_t": (-112, 2352, 0.12, 92, 42), "bomberos": (-92, 2540, 2.5, 34, 30), "centro_salud": (106, 2524, 2.75, 70, 48),
    "cocheras_b": (-236, 2470, 1.1, 46, 52), "deposito": (-322, 1508, 1.2, 20, 20), "villa": (-198, 1790, -2.4, 40, 42), "campo": (-180, 2100, 0.9, 42, 56), "aduana": (-64, 905, 1.57, 34, 60), "campamento": (60, 930, -1.57, 62, 60),
}


def plano():
    """Reparte los edificios. Devuelve dicts con x, z, a, w, d, barrio, calle, orden"""
    r = np.random.default_rng(77); puestos = []; ps = []; via = prep(VIARIO.buffer(0.35)); den = prep(DENTRO)
    hit = {n: rect(x, z, a, w, d) for n, (x, z, a, w, d) in HITOS.items()}
    for n, q in hit.items(): ps.append(q)
    te_b = TERRAZA.boundary.buffer(3.0); cuesta = LineString(EJE["cuesta"][:60])

    def cabe(q, h=0.25):
        if not den.contains(q) or via.intersects(q) or q.intersects(te_b): return False
        b = q.buffer(h); return not any(b.intersects(o) for o in ps if abs(o.centroid.x - q.centroid.x) < 90 and abs(o.centroid.y - q.centroid.y) < 90)
    MED = {"viejo": ((7.5, 12.5), (10, 13.5)), "bloques": ((15, 27), (11, 14)), "comercio": ((14, 26), (14, 22)), "fabricas": ((22, 40), (18, 30)), "chalets": ((19, 25), (20, 27)), "norte": ((15, 26), (12, 16))}
    HUE = {"viejo": (0.0, 0.25), "bloques": (1.4, 7), "comercio": (2, 8), "fabricas": (3, 9), "chalets": (0.3, 1.2), "norte": (1.2, 6.5)}
    for n in ("mayor", "olmo", "botica", "sastres", "hierro", "gato", "estacion", "norte", "sol", "torres", "comercio", "fabricas", "hospital", "cocheras", "pinar", "ronda_o", "ronda_e", "cuesta", "jazmin", "mimosa", "adelfa", "salida"):
        pts, an, ac, ba, ad = CALLES[n]; e = EJE[n]; s_ = np.arange(len(e)) * np.hypot(*(e[1] - e[0])); L_ = s_[-1]
        if ba == "via": continue
        pos = lambda s: np.array([np.interp(s, s_, e[:, 0]), np.interp(s, s_, e[:, 1])])
        for lado in (1, -1):
            s = 1.0; orden = 0
            while s < L_ - 4:
                (w0, w1), (d0, d1) = MED[ba]; w = r.uniform(w0, w1); d = r.uniform(d0, d1); ok = False
                for esc in (1.0, 0.8, 0.62):
                    W, D = max(6.5, w * esc), max(8.0, d * (esc if esc < .7 else 1)); mm = min(s + W / 2, L_ - 2.5); m = pos(mm); t = pos(mm + 2) - pos(mm - 2); t /= np.hypot(*t); no = np.array([t[1], -t[0]]) * lado; j = r.normal(0, {"viejo": .012, "chalets": .05, "fabricas": .05}.get(ba, .07)); a = np.arctan2(-no[0], -no[1]) + j
                    dist = an / 2 + ac + ad * r.uniform(.6, 1.5) + .4; c = m + no * (dist + D / 2); q = rect(c[0], c[1], a, W, D)
                    if s + W < L_ + 3 and cabe(q, .05 if ba == "viejo" else .6):
                        puestos.append(dict(x=c[0], z=c[1], a=a, w=W, d=D, ba=ba, calle=n, lado=lado, orden=orden, s=s, q=q)); ps.append(q); orden += 1; s += W + r.uniform(*HUE[ba]); ok = True; break
                if not ok: s += 1.5
    # por dentro de las manzanas, a espaldas de la calle
    ejes = [(n, LineString(EJE[n])) for n in CALLES if CALLES[n][3] != "via"]
    x0, z0, x1, z1 = DENTRO.bounds
    for it in range(9000):
        x, z = r.uniform(x0, x1), r.uniform(z0, z1); p = Point(x, z)
        if not den.contains(p) or via.contains(p): continue
        n, l = min(ejes, key=lambda u: u[1].distance(p)); ba = CALLES[n][3]; di = l.distance(p)
        if ba == "chalets" or di < CALLES[n][1] / 2 + 14 or di > {"viejo": 62, "norte": 74, "comercio": 80}.get(ba, 110) or r.random() < .35: continue
        u = l.project(p); t = l.interpolate(u + 2), l.interpolate(u - 2); t = np.array([t[0].x - t[1].x, t[0].y - t[1].y]); b = l.interpolate(u); a = np.arctan2(b.x - x, b.y - z) + r.choice([0, 0, pi / 2, -pi / 2, pi]) + r.normal(0, .16)
        w, d = {"viejo": (r.uniform(9, 16), r.uniform(8, 12)), "fabricas": (r.uniform(14, 34), r.uniform(12, 24)), "comercio": (r.uniform(10, 20), r.uniform(10, 16)), "norte": (r.uniform(12, 24), r.uniform(10, 14)), "bloques": (r.uniform(14, 30), r.uniform(11, 13.5))}[ba]; q = rect(x, z, a, w, d)
        if cabe(q, {"viejo": 2.4, "bloques": 4.5, "fabricas": 4.0}.get(ba, 3.4)): puestos.append(dict(x=x, z=z, a=a, w=w, d=d, ba=ba, calle=n, lado=0, orden=-1, s=u, q=q)); ps.append(q)
    return puestos, hit



# ------------------------------------------------------------------ la ruta principal y el terreno
LZ = 4096.0


# los atascos del camino principal: (calle, metros, a cuánto del eje queda el paso). La ruta se arrima a cada paso
CORTES = [("salida", 120, 0), ("sol", 46, 2.5), ("sol", 128, -3), ("torres", 60, 0), ("torres", 178, .6), ("sol", 560, 1.0), ("mayor", 34, 0), ("mayor", 205, .2), ("mayor", 372, 0), ("norte", 60, -2.5), ("norte", 205, 2.5), ("norte", 372, 0)]


def ruta():
    """Por dónde va el camino de la historia al cruzar la ciudad"""
    def cacho(n, a=None, b=None):
        e = EJE[n]; f = lambda p: int(np.argmin(np.hypot(*(e - p).T))); i, j = 0 if a is None else f(a), len(e) - 1 if b is None else f(b); return e[i:j + 1]
    cx, cz, R, _ = ROTONDAS[0]; q = np.linspace(-pi * .5, .62, 9); arco = np.stack([cx + np.cos(q) * 14.2, cz + np.sin(q) * 14.2], 1)          # la rotonda, por la derecha
    P = [np.array([[0, z] for z in np.arange(0, 245, 5.0)]), cacho("autovia", None, (-19, 925)), cacho("salida", (-34, 985), (-79, 1138)), arco, cacho("sol", (-58, 1196), (30, 1372)), cacho("torres", (40, 1392), (-26, 1594)), cacho("sol", (-54, 1606), None), np.array([[4, 1838.0]]), cacho("mayor"), np.array([[30, 2300.0]]), cacho("norte"), cacho("autovia_n"), np.array([[0, z] for z in np.arange(3705, LZ + 1, 5.0)])]
    p = np.vstack(P); ok = np.r_[True, np.hypot(*np.diff(p, axis=0).T) > .05]; p = p[ok]; from scipy.ndimage import gaussian_filter1d
    def rep(p): s = np.r_[0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]; n = int(round(s[-1] / 5.0)); u = np.linspace(0, s[-1], n + 1); return np.stack([np.interp(u, s, p[:, i]) for i in (0, 1)], 1)
    p = rep(p); w = np.exp(-((p[:, 1] - MURO_S) / 20.0) ** 4); w = np.maximum(w, np.exp(-((p[:, 1] - MURO_S) / 34.0) ** 2)); p[:, 0] += w * (-21.4 + 5.3 - np.interp(MURO_S, p[:180, 1], p[:180, 0])); 
    for n, s, off in CORTES:
        if off: e = EJE[n]; i = int(s / 2.5); t = e[i + 1] - e[i - 1]; t = t / np.hypot(*t); d2 = np.hypot(*(p - e[i]).T); p = p + np.array([t[1], -t[0]]) * off * np.minimum(1, 1.6 * np.exp(-(d2 / 15.0) ** 2))[:, None]
    g = gaussian_filter1d(p, 1.1, axis=0, mode="nearest"); g[0] = 0, 0; g[-1] = 0, LZ; p = rep(g); s = np.hypot(*np.diff(p, axis=0).T).sum(); return [dict(p=p, largo=float(s), sep=200.0, semilla=0)]


G4, X0, Z0 = 4.0, -1472.0, -640.0          # la rejilla fina del sector
NX, NZ = int(2944 / 4) + 1, int((LZ + 1280) / 4) + 1
VALLE_T = None


def _dist(poli, x0, z0, nx, nz, g):
    """Distancia con signo a un polígono en una rejilla (dentro, positiva)"""
    import cv2; ss = 2; m = np.zeros((nz * ss, nx * ss), np.uint8); f = lambda c: np.round(((np.asarray(c) - [x0, z0]) / g + .5) * ss - .5).astype(np.int32)
    for p in (poli.geoms if hasattr(poli, "geoms") else [poli]): cv2.fillPoly(m, [f(p.exterior.coords)], 1)
    d = cv2.distanceTransform(m, cv2.DIST_L2, 5) - cv2.distanceTransform(1 - m, cv2.DIST_L2, 5); return d[ss // 2::ss, ss // 2::ss] * g / ss


SS = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((np.asarray(x, float) - a) / (b - a), 0, 1))
CORR = unary_union([V, Polygon([(-182, 720), (162, 720), (330, 520), (760, 330), (1100, 200), (1100, -900), (-1100, -900), (-1100, 200), (-760, 330), (-330, 520)]), Polygon([(-116, 2940), (116, 2940), (210, 3240), (420, 3480), (900, 3680), (1500, 3760), (1500, 5000), (-1500, 5000), (-1500, 3760), (-900, 3680), (-420, 3480), (-210, 3240)])]).buffer(15).buffer(-15)


def colina(x, z): return 7.0 * np.exp(-((x - 0) / 200.0) ** 2 - ((z - 2050) / 175.0) ** 2) + 3.4 * np.exp(-((x - 180) / 120.0) ** 2 - ((z - 2520) / 130.0) ** 2) - 1.6 * np.exp(-((x - 190) / 130.0) ** 2 - ((z - 1330) / 190.0) ** 2)


def suelo_base():
    """Altura de la ciudad en la rejilla de 4 m, con los solares allanados, y a cuánto queda el monte"""
    global _SB
    try: return _SB
    except NameError: pass
    from scipy.ndimage import gaussian_filter
    X, Z = np.meshgrid(X0 + np.arange(NX) * G4, Z0 + np.arange(NZ) * G4); dv = _dist(CORR, X0, Z0, NX, NZ, G4); dt = _dist(TERRAZA, X0, Z0, NX, NZ, G4); h = colina(X, Z)
    t = SS(-3.2, 3.2, dt); e = EJE["cuesta"]; from scipy.spatial import cKDTree; d, i = cKDTree(e).query(np.stack([X.ravel(), Z.ravel()], 1)); d, i = d.reshape(X.shape), i.reshape(X.shape); s = i * 2.5; w = (1 - SS(7.5, 14, d)) * (s < 170) * (s > 2); t = t * (1 - w) + SS(14, 128, s) * w; h = h + ALTO_CHALETS * t
    _SB = [h, dv, dt, X, Z]; return _SB


def allana(polis):
    """Cada solar que se visita queda a la altura de su puerta. polis = [(polígono, y)]"""
    h, dv, dt, X, Z = suelo_base()
    for q, y in polis:
        a, b, c, d = q.buffer(14).bounds; i0, i1, j0, j1 = int((a - X0) / 4), int((c - X0) / 4) + 2, int((b - Z0) / 4), int((d - Z0) / 4) + 2; m = np.s_[j0:j1, i0:i1]; D = _dist(q, X0 + i0 * 4, Z0 + j0 * 4, i1 - i0, j1 - j0, 4.0); w = SS(-10.5, -4.3, D); h[m] = h[m] * (1 - w) + y * w


def alto(x, z):
    """El suelo tal y como lo dibuja y lo pisa el juego: dos triángulos por casilla"""
    h = suelo_base()[0]; x, z = np.asarray(x, float), np.asarray(z, float); u, v = (x - X0) / 4, (z - Z0) / 4; i, j = np.clip(np.floor(u).astype(int), 0, NX - 2), np.clip(np.floor(v).astype(int), 0, NZ - 2); a, b = u - i, v - j; h0, h1, h2, h3 = h[j, i], h[j, i + 1], h[j + 1, i], h[j + 1, i + 1]
    return np.where(a + b <= 1, h0 + (h1 - h0) * a + (h2 - h0) * b, h3 + (h2 - h3) * (1 - a) + (h1 - h3) * (1 - b))


def relieve(N, h):
    """Mete la ciudad en la sierra: el valle, y alrededor un monte que no se sube"""
    c, dv, dt, X, Z = suelo_base(); ru = N.n(1 / 60, 4, .55, 131); gr = N.n(1 / 16, 3, .5, 132); d = -dv + ru * 7 * SS(4, 30, -dv); acan = 46 * SS(0, 30, d) + 58 * SS(38, 95, d) + 60 * SS(110, 300, d) + (ru * 16 + gr * 4) * SS(6, 40, d)
    fuera = acan + np.maximum(h, 0) * SS(40, 260, d); z_ = SS(330, 620, Z) * (1 - SS(3330, 3640, Z)); en = SS(560, 720, Z) * (1 - SS(2960, 3100, Z))          # en los extremos manda el desierto de siempre
    den = c * en + gr * .10 * (1 - en) * SS(13, 24, N.D) + ru * .5 * (1 - en) * SS(14, 60, N.D); r = np.where(d <= 0, den, np.maximum(den, 0) + fuera); m = np.maximum(z_, 1 - SS(0, 260, -dv)); return np.where(z_ > 0, r * z_ + h * (1 - z_), h).astype(np.float32)


def mascara(N):
    """1 dentro de la ciudad: suelo fino y urbano"""
    c, dv, dt, X, Z = suelo_base(); return (SS(-8, 6, dv) * SS(690, 740, Z) * (1 - SS(2850, 2910, Z))).astype(np.float32), SS(-2, 4, dt).astype(np.float32)


if __name__ == "__main__":
    import cv2
    P, H = plano(); E = 0.75; ox, oz = 440, 660; W, A = int(880 * E), int(2240 * E); im = np.full((A, W, 3), (70, 84, 96), np.uint8)
    px = lambda g: np.stack([(ox - np.asarray(g)[:, 0]) * E, A - (np.asarray(g)[:, 1] - oz) * E], 1).round().astype(np.int32)
    def pinta(g, c):
        for q in (g.geoms if hasattr(g, "geoms") else [g]): cv2.fillPoly(im, [px(q.exterior.coords)] + [px(i.coords) for i in q.interiors], c, cv2.LINE_AA)
    pinta(V, (150, 180, 200)); pinta(TERRAZA, (150, 200, 190)); pinta(VIARIO, (190, 190, 190)); pinta(ASFALTO, (90, 90, 90))
    COL = {"viejo": (60, 110, 200), "bloques": (150, 120, 60), "comercio": (60, 160, 220), "fabricas": (110, 110, 140), "chalets": (80, 170, 90), "norte": (170, 90, 150)}
    for b in P: pinta(b["q"], COL[b["ba"]])
    for n, q in H.items(): pinta(q, (40, 40, 220)); cv2.putText(im, n, tuple(int(v) for v in px([(q.centroid.x + 20, q.centroid.y)])[0]), 0, .36, (255, 255, 255), 1, cv2.LINE_AA)
    for z in (MURO_S, MURO_N): cv2.line(im, tuple(int(v) for v in px([(430, z)])[0]), tuple(int(v) for v in px([(-430, z)])[0]), (0, 0, 0), 3)
    malos = [(a, b) for i, a in enumerate(H) for b in list(H)[i + 1:] if H[a].intersects(H[b])] + [(a, "calle") for a in H if H[a].intersection(VIARIO).area > 1] + [(a, "fuera") for a in H if not DENTRO.contains(H[a])]
    print(len(P), {b: sum(p["ba"] == b for p in P) for b in COL}, "choques:", malos); cv2.imwrite("/tmp/hi/plano.png", np.hstack([im[:A // 2], im[A // 2:]]))
