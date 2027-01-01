"""Levanta VALDESOL entera sobre el plano: calles, relleno, sitios que se visitan, muros, trastos y lo que se aparta"""
import numpy as np, time, sys, pickle, os
import ciudad_plano as cp
from ciudad_plano import *
from ciudad_kit import *
import ciudad_hitos as ch
from ciudad_hitos import zona, ob, paso
CX, CZ = 0.0, 1825.0          # el centro del sitio en su sector
RADIO = 1024.0


def frente(b, s=0.0, f=0.0):          # un punto de la fachada de un edificio (s = a lo ancho, f = hacia la calle)
    c, n = np.cos(b["a"]), np.sin(b["a"]); return np.array([b["x"] + s * c + (b["d"] / 2 + f) * n, b["z"] - s * n + (b["d"] / 2 + f) * c])


def en_calle(n, s, off=0.0):
    """Punto a s metros del principio de la calle y off hacia la izquierda, y el rumbo"""
    e = EJE[n]; p = 2.5; i = np.clip(s / p, 0, len(e) - 1.001); j = int(i); a = e[j] + (e[j + 1] - e[j]) * (i - j); t = e[min(j + 2, len(e) - 1)] - e[max(0, j - 1)]; t = t / np.hypot(*t); return a + np.array([t[1], -t[0]]) * off, np.arctan2(t[0], t[1]), t


def levanta():
    t0 = time.time(); r = np.random.default_rng(404); P, H = plano(); k = K(41); k.ampl = {"chapa": 3.4, "chapa_ox": 4.2, "hormigon": 1.9, "yeso": 1.5, "cemento": 1.5}; k.zonas, k.obst, k.suelos = [], [], []; Y = lambda x, z: cp.alto(x, z); RUTA = ruta()[0]["p"]; lr = LineString(RUTA)
    # qué edificios se abren
    libre = [b for b in P if b["lado"] and b["w"] >= 7.5 and b["d"] >= 8.5]; ti = []; nq = len(ch.RECLAMO)
    for b in sorted([b for b in libre if b["ba"] in ("viejo", "bloques", "norte")], key=lambda b: r.random()):
        p = frente(b); lim = 62 if b["ba"] == "viejo" else 80
        if len(ti) < nq + 7 and all(np.hypot(*(p - frente(o))) > lim for o in ti) and min(o.distance(Point(p)) for o in H.values()) > 12: ti.append(b)
    ch_ = [b for b in P if b["ba"] == "chalets"]; r.shuffle(ch_); ab = []
    for b in ch_:
        if len(ab) < 8 and b["w"] > 18 and b["d"] > 20 and all(np.hypot(b["x"] - o["x"], b["z"] - o["z"]) > 34 for o in ab): ab.append(b)
    print("  tiendas %d, chalets abiertos %d" % (len(ti), len(ab)))
    # a qué altura va cada cosa: los solares visitables se allanan
    pads = []; yh = {}
    for n, q in H.items(): x, z, a, w, d = HITOS[n]; f = np.array([x + np.sin(a) * d / 2, z + np.cos(a) * d / 2]); yh[n] = float(Y(*f)) if n != "aparcamiento" else None; n != "aparcamiento" and pads.append((q, yh[n]))
    yh["aparcamiento"] = yh["hiper"]; pads.append((H["aparcamiento"], yh["hiper"]))
    for b in ti + ch_: f = frente(b); b["y"] = float(Y(*f)) + .02; pads.append((b["q"], b["y"]))
    cp.allana(pads); N_ = None
    for n in yh: yh[n] += .01
    # relleno
    for b in P:
        if "y" not in b: b["y"] = float(Y(*frente(b, 0, .5)))
        k.r = np.random.default_rng(int(abs(b["x"] * 31 + b["z"] * 7)) % 99991); ix = next((i for i, o in enumerate(ti) if o is b), -1)
        with k.en(b["x"], b["y"], b["z"], b["a"]), paso(k, 1.6 if ix >= 0 or b["ba"] == "chalets" else 5.0):
            if ix >= 0: ch.tienda(k, b, ix % nq)
            elif b["ba"] == "chalets": ch.chalet(k, b["w"], b["d"], int(k.r.integers(9)), True) if any(o is b for o in ab) else chalet_r(k, b["w"], b["d"])
            elif b["ba"] == "viejo": casa_vieja(k, b) if b["lado"] or k.r.random() < .88 else ruina(k, b)
            elif b["ba"] in ("bloques", "norte"): bloque(k, b, b["ba"] == "norte")
            elif b["ba"] == "comercio": local(k, b)
            else: nave(k, b)
    print("  relleno: %d triángulos, %.0f s" % (sum(len(t) for t in k.T), time.time() - t0)); k.sitio = {}
    for n, (x, z, a, w, d) in HITOS.items():
        k.r = np.random.default_rng(len(n) * 77 + int(w))
        with k.en(x, yh[n], z, a), paso(k, 1.7): ch.HITO[n](k, w, d)
    print("  sitios: %d triángulos, %.0f s" % (sum(len(t) for t in k.T), time.time() - t0)); k.r = np.random.default_rng(9)
    # calles
    AS = ASFALTO.intersection(box(-900, 250, 900, 3700)); cer = [q.centroid for q in []]
    AC = VIARIO.difference(ASFALTO).buffer(-.02); mancha = lambda P: 1 + .10 * np.sin(P[:, 0] * .11 + 2 * np.sin(P[:, 1] * .05)) * np.sin(P[:, 1] * .09)
    alfombra(k, AS.difference(Point(*ROTONDAS[0][:2]).buffer(ROTONDAS[0][3])), Y, .035, "asfalto", (.95, .93, .9), 4.0, mancha); alfombra(k, AC, Y, .085, "acera", (.95, .93, .9), 4.0, mancha); bordillo(k, AC, Y, -.1, .085); marcas(k, Y)
    for x, z, R, isla in ROTONDAS:
        if isla: isleta(k, x, z, isla, float(Y(x, z)))
        else: plaza(k, x, z, R, float(Y(x, z)))
    patios(k, P, H, Y); ocup = unary_union([b["q"] for b in P] + list(H.values())); muros(k, P, H, Y, r); print("  calles y tapias: %.0f s" % (time.time() - t0))
    murallas(k, Y); via_rota(k, Y); calle(k, P, H, Y, lr, ocup, r); cortes(k, P, H, Y, lr, ocup, r)
    for n in ("ronda_o", "ronda_e", "sol", "fabricas", "comercio", "torres", "mayor", "olmo", "botica", "sastres", "hierro", "norte", "hospital", "cocheras", "cuesta", "adelfa", "estacion"):          # zombis por la calle
        L_ = (len(EJE[n]) - 1) * 2.5
        for s in np.arange(45, L_ - 25, 78 if CALLES[n][3] != "chalets" else 120): (x, z), a, t = en_calle(n, s + r.uniform(-15, 15), r.uniform(-4, 4)); k.zonas.append([round(x, 2), round(float(Y(x, z)), 2), round(z, 2), 15.0, int(r.integers(2, 5))])
    rellena_huecos(k, P, H, Y, lr, ocup, r)
    nz = sum(z[4] for z in k.zonas); print("  total: %d triángulos, %d vértices, %d cajas, %d cosas, %d zombis en %d corros, %d trastos que se apartan, %.0f s" % (sum(len(t) for t in k.T), k.n, len(k.cajas), len(k.botin), nz, len(k.zonas), len(k.obst), time.time() - t0))
    for l in (k.P,): [q.__isub__(np.array([CX, 0, CZ])) for q in l]          # todo respecto al centro
    for q in k.cajas + k.botin + k.notas: q[0] -= CX; q[2] -= CZ
    for q in k.serv: q[1] -= CX; q[3] -= CZ
    for q in k.luces + k.zonas: q[0] -= CX; q[2] -= CZ
    for q in k.obst: q[1] -= CX; q[3] -= CZ; q[5] -= CX; q[7] -= CZ
    k.ocupa = unary_union([ocup.buffer(.8), VIARIO.buffer(.1)]); return k


# ------------------------------------------------------------------ relleno barato

def chalet_r(k, w, d):
    r = k.r; T = tinte(["f6efdd", "efd9b4", "e7c3a2", "dfe4da"][r.integers(4)]); hw, hd = min(12, w - 6), min(9.5, d - 10); n2 = r.random() < .65; H = 5.8 if n2 else 3.1; X, Z = w / 2, d / 2; m = r.integers(3)
    with k.en(0, 0, -1): fachada(k, 0, hw, hd, 0, 1, 3.1, "pisos_a", T, dv=1.0); n2 and fachada(k, 0, hw, hd, 3.1, 1, 2.7, "pisos_a", T); fachada(k, 2, hw, hd, 0, 2 if n2 else 1, 2.9, "pisos_a", T); [lisa(k, s, hw, hd, 0, H, "yeso", T, 4) for s in (1, 3)]; k.choque(0, -1, 0, hw, H + 1, hd); dos_aguas(k, -hw / 2, -hd / 2, hw / 2, hd / 2, H, 1.9, .55, "teja", (1.05, .9, .8), eje="x"); k.cajas.pop(); [k.pon([(s * hw / 2, H, -hd / 2), (s * hw / 2, H, hd / 2), (s * hw / 2, H + 1.9, 0)], np.tile([s, 0, 0], (3, 1)), [[0, 0], [hd / 3.2, 0], [hd / 6.4, -.6]], [(0, 1, 2)], "yeso", T) for s in (-1, 1)]; r.random() < .5 and k.caja(hw * .3, H, -1.5, .7, 2.9, .7, "ladrillo", B, sol=False, paso=4, caras="xXYzZ")
    pu = (w - 6.4, w - 3.0)
    for s in range(4):
        L_, q = (w, d) if s % 2 == 0 else (d, w); cs = [0, pu[0], pu[1], L_] if s == 0 else [0, L_]
        with k.en(0, 0, 0, s * pi / 2):
            for a, b in zip(cs[::2], cs[1::2]): (k.caja(-L_ / 2 + (a + b) / 2, -.8, q / 2 - .12, b - a, 2.9, .22, ["yeso", "bloques", "ladrillo"][m], T if m != 2 else B, paso=5, caras="xXYzZ") if m < 3 and not (m == 1 and s) else seto(k, -L_ / 2 + a, q / 2 - .3, -L_ / 2 + b, q / 2 - .3, 2.0))
    k.caja(X - 4.7, 0, Z - .1, 3.4, 2.0, .08, "chapa", [(.3, .45, .38), (.5, .3, .24), (.85, .84, .8)][r.integers(3)], paso=4)
    if r.random() < .8: arbol(k, -X + 2.4, Z - 2.6, r.uniform(4, 7), r.random() < .5)


def ruina(k, b):
    """Una casa que se vino abajo: se cruza por en medio"""
    r = k.r; w, d = b["w"], b["d"]; T = tinte(TONO["viejo"][r.integers(8)]); f = lambda q: (lambda t: max(.1, 1.2 + 2.6 * abs(np.sin(t * 3 + q)) - 2.2 * (abs(t - .5) < .16)))
    for i, (a, b_, c, e) in enumerate(((-w / 2, d / 2, w / 2, d / 2), (w / 2, d / 2, w / 2, -d / 2), (w / 2, -d / 2, -w / 2, -d / 2), (-w / 2, -d / 2, -w / 2, d / 2))): k.muro(a, b_, c, e, 3, .3, "yeso", "adobe", T, alto=f(i * 1.7 + r.uniform(0, 3)))
    escombros(k, 0, 0, min(w, d) * .42, 16, "adobe", T); [viga(k, (r.uniform(-.3, .3) * w, .1, r.uniform(-.3, .3) * d), (r.uniform(-.4, .4) * w, r.uniform(.3, 2.2), r.uniform(-.4, .4) * d), .16) for _ in range(4)]; r.random() < .5 and k.mete(r.uniform(-.2, .2) * w, .05, r.uniform(-.2, .2) * d, int(r.choice([0, 1])))


# ------------------------------------------------------------------ la calle

PINT = (1.95, 1.9, 1.75)


def raya(k, Y, a, b, an, y=.055):
    a, b = np.array(a, float), np.array(b, float); t = (b - a) / np.hypot(*(b - a)); n = np.array([t[1], -t[0]]) * an / 2; Q = np.array([a - n, a + n, b + n, b - n]); h = Y(Q[:, 0], Q[:, 1]) + y; k.pon(np.column_stack([Q[:, 0], h, Q[:, 1]]), np.tile([0, 1, 0], (4, 1)), Q / 5.0, [(0, 1, 2), (0, 2, 3)], "asfalto", PINT)


def marcas(k, Y):
    """Rayas de la calzada: discontinuas, arcenes, pasos de cebra y flechas"""
    cruces = [(n, Point(EJE[n][0])) for n in CALLES] + [(n, Point(EJE[n][-1])) for n in CALLES]
    for n, (pts, an, ac, ba, ad) in CALLES.items():
        L_ = (len(EJE[n]) - 1) * 2.5
        if an < 6.9: continue
        otros = [LineString(EJE[m]).buffer(CALLES[m][1] / 2 + 1.5) for m in CALLES if m != n and CALLES[m][1] >= 3]; ob_ = unary_union(otros + REDONDA)
        car = [0.0] if an < 13 else [-an / 4, 0, an / 4] if an < 19 else [-5.2, 0, 5.2]
        for s in np.arange(6, L_ - 8, 8.0):
            for c in car:
                if k.r.random() < .12: continue
                a, _, _ = en_calle(n, s, c); b, _, _ = en_calle(n, s + 3.6, c)
                if not ob_.intersects(LineString([a, b])): raya(k, Y, a, b, .13)
        if an > 19:
            for s in np.arange(0, L_ - 5, 5.0):
                for c in (-an / 2 + .5, an / 2 - .5): a, _, _ = en_calle(n, s, c); b, _, _ = en_calle(n, s + 5, c); not ob_.intersects(LineString([a, b])) and raya(k, Y, a, b, .16)
        elif ba != "chalets" and an < 15:          # cebra antes de cada cruce
            g = ob_.intersection(LineString(EJE[n])); e = LineString(EJE[n])
            for q in (g.geoms if hasattr(g, "geoms") else [g]):
                if q.is_empty or q.geom_type != "LineString": continue
                for z in (q.coords[0], q.coords[-1]):
                    s0 = e.project(Point(z)); s = s0 - 4.5 if Point(z).equals(Point(q.coords[0])) else s0 + 1.5
                    if 3 < s < L_ - 6: [raya(k, Y, en_calle(n, s, c)[0], en_calle(n, s + 3.0, c)[0], .45) for c in np.arange(-an / 2 + .6, an / 2 - .3, .95)]


def patios(k, P, H, Y):
    """Lo que hay entre las casas: cemento, losas y asfalto viejo. La tierra solo asoma donde nadie echó nada"""
    for ba, capa, tin, m in ((("viejo",), "acera", (.80, .76, .70), 2.6), (("bloques", "norte"), "acera", (.74, .73, .70), 4.6), (("comercio", "fabricas"), "asfalto", (1.28, 1.22, 1.10), 7.0)):
        g = unary_union([b["q"].buffer(m, join_style="mitre") for b in P if b["ba"] in ba] + [q.buffer(3.0, join_style="mitre") for n, q in H.items() if (n in ("hiper", "aparcamiento", "gasolinera", "neumaticos", "naves", "cemento", "hilaturas", "desguace_c")) == (capa == "asfalto") and n not in ("deposito", "villa", "campo", "campamento", "obra") and (ba[0] != "viejo" or n in ("mercado", "torre_reloj", "comisaria", "cine", "hotel")) and (ba[0] != "bloques" or n in ("torre7", "torre9", "torre12", "colegio", "bomberos", "centro_salud", "cocheras_b", "estacion_t"))])
        g = g.buffer(2.5).buffer(-4.2).buffer(1.7).intersection(DENTRO.buffer(7)).difference(unary_union([b["q"].buffer(-.3) for b in P if b["ba"] in ba])).difference(VIARIO.buffer(-.05)).difference(TERRAZA.buffer(3)).difference(unary_union([Polygon(q) for q in k.suelos]).buffer(.15)); g = g.simplify(.35)
        for p in (g.geoms if hasattr(g, "geoms") else [g]):
            if p.area > 30: alfombra(k, p, Y, .03 if capa == "asfalto" else .034, capa, tin, 8.0, lambda P: 1 + .13 * np.sin(P[:, 0] * .17 + 2 * np.sin(P[:, 1] * .09)) * np.sin(P[:, 1] * .13), 2.3 if capa == "asfalto" else 1.0)


def isleta(k, x, z, R, y):
    """La rotonda de la entrada: lo que queda de la fuente, con las letras de la ciudad en corro"""
    with k.en(x, y, z):
        k.cil((0, -.3, 0), (0, .35, 0), R, n=26, capa="hormigon", tin=(.9, .88, .82), capaT="seto", tinT=(1.0, .9, .6)); k.choque(0, 0, 0, R * 1.5, .6, R * 1.5); k.choque(0, 0, 0, R * .8, .6, R * 1.92); k.choque(0, 0, 0, R * 1.92, .6, R * .8); k.cil((0, .3, 0), (0, .9, 0), 2.6, n=18, capa="cemento", tin=(.85, .85, .82)); k.cil((0, .9, 0), (0, 3.2, 0), .4, .25, 10, "cemento", (.85, .85, .82)); k.cil((0, 3.1, 0), (0, 3.5, 0), .4, 1.5, 14, "cemento", (.85, .85, .82)); k.choque(0, 0, 0, 3.6, 3.4, 3.6)
        for i, c in enumerate("VALDESOL"):
            a = pi + (i - 3.5) * .34          # se leen llegando del sur
            if i == 2: continue
            with k.en(np.sin(a) * (R - 1.1), .35, np.cos(a) * (R - 1.1), a): letra(k, c, 1.7, .3, "metal", (.95, .90, .82))
    pecio(k, x + 3.5, z + R + 1.4, 1.1, y)


def plaza(k, x, z, R, y):
    """Plaza con árboles, bancos y quiosco, sin estorbar el paso por el centro"""
    for i in range(10):
        a = i * .628 + .3; q = np.array([x + np.sin(a) * (R - 2.4), z + np.cos(a) * (R - 2.4)])
        if min(LineString(EJE[n]).distance(Point(q)) - CALLES[n][1] / 2 for n in CALLES) < 2.2 or LineString(ruta()[0]["p"]).distance(Point(q)) < 5: continue
        with k.en(q[0], y, q[1], a + pi): arbol(k, 0, 0, 6.5) if i % 3 else banco_calle(k, 0, .0, 0); i == 4 and kiosco(k, 2.6, 0, 0)


def muros(k, P, H, Y, r):
    """Entre edificio y edificio, a pie de calle: tapias, verjas y pasadizos. Lo de dentro de la manzana hay que buscarlo"""
    por = {}
    for b in P: b["lado"] and b["ba"] != "chalets" and por.setdefault((b["calle"], b["lado"]), []).append(b)
    todo = STRtree([b["q"] for b in P] + list(H.values())); geo = [b["q"] for b in P] + list(H.values()); n = [0, 0]; via = prep(VIARIO.buffer(-.3))
    for l in por.values():
        l.sort(key=lambda b: b["s"])
        for a, b in zip(l[:-1], l[1:]):
            if b["orden"] != a["orden"] + 1: continue
            me = min(((np.hypot(*(frente(a, s1 * a["w"] / 2, -.3) - frente(b, s2 * b["w"] / 2, -.3))), s1, s2) for s1 in (-1, 1) for s2 in (-1, 1))); L_ = me[0]
            if not 1.0 < L_ < 17: continue
            p, q = frente(a, me[1] * a["w"] / 2, -.3), frente(b, me[2] * b["w"] / 2, -.3); g = LineString([p, q])
            if via.intersects(g) or any(geo[i].buffer(-.45).intersects(g) for i in todo.query(g)) or r.random() < .16: continue
            fu = np.array([np.sin(a["a"]), np.cos(a["a"])]); nn = np.array([(q - p)[1], -(q - p)[0]])          # que la cara de fuera dé a la calle
            if nn @ fu > 0: p, q = q, p
            an = np.arctan2(-(q - p)[1], (q - p)[0]); m = (p + q) / 2; y = float(min(Y(*p), Y(*q))); t = r.random(); h = r.uniform(2.1, 2.9); capa, tin = [("bloques", (.9, .86, .8)), ("ladrillo", B), ("yeso", tinte(CALT[r.integers(4)])), ("hormigon", (.9, .88, .84))][r.integers(4)]; n[0] += 1
            with k.en(m[0], y, m[1], an), paso(k, 2.6):
                X = L_ / 2
                if t < .34: k.muro(-X, 0, X, 0, h, .22, capa, None, tin)
                elif t < .56 and L_ > 2.4: c = r.uniform(1.0, L_ - 1.4); k.muro(-X, 0, X, 0, h, .22, capa, None, tin, huecos=[(c - .55, c + .55, 0, 2.0)]); r.random() < .5 and (k.en(-X + c - .55, 0, 0), k.puerta(1.1, 2.0, (.3, .4, .38), r.uniform(1.3, 2.4)), k.__exit__()); n[1] += 1
                elif t < .76 and L_ > 2.6: c = r.uniform(.3, .7); k.muro(-X, 0, X, 0, h, .25, capa, None, tin, alto=lambda u, c=c, h=h, L_=L_: h * float(np.clip((abs(u - c) * L_ - .9) / 1.0 + .2 * np.sin(u * 31), .07, 1))); escombros(k, -X + c * L_, .7, 1.2, 9, capa, tin); n[1] += 1
                elif t < .9: k.caja(0, 0, 0, L_, .8, .25, capa, tin, paso=4); [k.cil((x, .8, 0), (x, h, 0), .018, n=3, tin=(.18, .19, .18), tapas=(False, False)) for x in np.arange(-X + .1, X, .2)]; k.caja(0, h - .15, 0, L_, .05, .05, "metal", (.18, .19, .18), sol=False, paso=5); k.choque(0, .8, 0, L_, h - .8, .1)
                else: k.caja(0, 0, 0, L_, 2.3, .07, "chapa_ox", (.8, .74, .66), paso=3)
                k.rect((-X, -1.2, .11), (L_, 0, 0), (0, 1.2, 0), capa if t < .9 else "chapa_ox", tin, paso=9)
                if t < .34 and L_ > 5.5 and r.random() < .5: pinta(k, ["VIVOS DENTRO", "DIOS NOS MIRA", "NO ABRIR", "flecha", "calavera"][r.integers(5)], min(4.0, L_ - 1), 1.05, 0, 1.3, .125, tuerce=r.normal(0, .05)) if capa != "ladrillo" else None
    print("  tapias: %d, con paso %d" % tuple(n))


CALT = ["f2e2c4", "e8b98a", "c8d2bc", "ddd0b8"]


# ------------------------------------------------------------------ el muro de la ciudad

def ancho_valle(z):
    g = V.intersection(LineString([(-900, z), (900, z)])); return g.bounds[0], g.bounds[2]


def lienzo(k, x0, x1, z, H, sur=True):
    """Un tramo del muro, de hormigón, con contrafuertes, adarve y alambre de espino"""
    L_ = x1 - x0; c = (x0 + x1) / 2
    with k.en(c, 0, z, pi if sur else 0), paso(k, 4.0):
        k.caja(0, -3, 0, L_, H + 3, 1.6, "hormigon", (.95, .92, .86)); k.losa(-L_ / 2, -3.2, L_ / 2, -.8, H - 1.3, .3, "cemento", (.8, .78, .72), paso=5)
        for x in np.arange(-L_ / 2 + 3, L_ / 2, 11.0): k.pon([(x - .6, -1, 1.9), (x + .6, -1, 1.9), (x + .6, H - 1, .8), (x - .6, H - 1, .8)], np.tile([0, .2, 1], (4, 1)), [[0, 0], [.3, 0], [.3, -2], [0, -2]], [(0, 1, 2), (0, 2, 3)], "hormigon", (.9, .87, .8)); [k.pon([(x + s * .6, -1, 1.9), (x + s * .6, H - 1, .8), (x + s * .6, -1, .8)], np.tile([s, 0, 0], (3, 1)), [[0, 0], [.2, -2], [.2, 0]], [(0, 1, 2)], "hormigon", (.9, .87, .8)) for s in (-1, 1)]; k.choque(x, 0, 1.2, 1.2, 3, .9)
        for x in np.arange(-L_ / 2 + .5, L_ / 2, 1.5): k.aro((x, H + .38, 0), (1, .25 * np.sin(x), .2), .38, .02, 7, 3, "metal", (.55, .54, .52))


def torreta(k, x, z, H, a):
    with k.en(x, 0, z, a), paso(k, 3.0):
        k.caja(0, -3, 0, 5, H + 5, 5, "hormigon", (.9, .88, .82)); k.losa(-3.4, -3.4, 3.4, 3.4, H + 2.4, .4, "cemento", (.8, .78, .72)); cuarto(k, -2.9, -2.9, 2.9, 2.9, 3.0, .2, "chapa", None, (.55, .6, .5), y=H + 2.4, f=[(.8, 5, 1.1, 2.3)], d=[(.8, 5, 1.1, 2.3)], i=[(.8, 5, 1.1, 2.3)]); k.losa(-3.5, -3.5, 3.5, 3.5, H + 5.7, .25, "chapa_ox", (.75, .72, .66)); k.cil((1.6, H + 5.7, 2.6), (1.6, H + 6.5, 3.0), .5, .6, 10, "metal", (.8, .8, .76))


def murallas(k, Y):
    H = 9.0
    for z, sur, ex in ((MURO_S, True, -21.4), (MURO_N, False, 2.0)):
        a, b = ancho_valle(z); A = 14.6; lienzo(k, a - 34, ex - A, z, H, sur); lienzo(k, ex + A, b + 34, z, H, sur); torreta(k, ex - A - 2.2, z, H, pi if sur else 0); torreta(k, ex + A + 2.2, z, H, pi if sur else 0)
        with k.en(ex, 0, z, pi if sur else 0), paso(k, 3.0):
            k.caja(0, 6.0, 0, 2 * A, 2.6, 5.4, "hormigon", (.95, .92, .86), paso=3); k.caja(0, 5.7, 2.75, 2 * A, .3, .3, "metal", (.85, .65, .2), sol=False)
            vanos = [-10.6, -5.3, 0, 5.3, 10.6] if sur else []
            for x in ([-13.9, -7.95, -2.65, 2.65, 7.95, 13.9] if sur else [-13.2, 13.2]): k.caja(x, -1, 0, .9 if abs(x) < 13 else 1.9, 7.2, 4.6, "hormigon", (.95, .92, .86), paso=3); [k.rect((x - .45 * s, .2 + j * .5, 2.32 * s), (.9 * s, 0, 0), (0, .25, 0), "metal", (.85, .65, .2), paso=3) for s in (-1, 1) for j in range(3)] if abs(x) < 13 else None
            if sur:
                with k.en(0, 8.6, 1.6): o = rotulo(k, "VALDESOL", 3.05, .6, .05, tin=(.96, .93, .86), falta=(5,), ladea={2: .10, 6: -.07}, patas=.0)
                sx = o[5][0]
                with k.en(sx + 1.2, .45, 9.0, R=giro(.5) @ np.array([[1, 0, 0], [0, .12, .993], [0, -.993, .12]]).T): letra(k, "S", 3.05, .6, "metal", (.96, .93, .86))
                k.choque(sx + 1.2, 0, 10.2, 3.2, .9, 4.2)
                # 1: persiana echada · 2: a mano · 3: autobús atravesado · 4: camión, con el cable · 5: se vino abajo
                k.caja(-10.6, 0, 0, 4.4, 6, .2, "chapa", (.66, .68, .68), paso=3); pinta(k, "NO ABRIR", 4.0, 1.1, -10.6, 2.4, .13, tuerce=.06); pinta(k, "calavera", 1.6, 1.6, -10.6, 4.2, .13)
                ob(k, "valla", -6.5, 1.4, .1, -2.1, -6.0, 1.45); ob(k, "valla", -4.3, 1.3, -.15, 2.3, -6.2, -1.35); ob(k, "contenedor", -5.3, -1.0, .3, 3.7, -6.6, 1.2); ob(k, "bidones", -5.9, 3.6, 0, -3.6, 2.2, .4, "golpe"); pinta(k, "SALIDA", 2.6, .8, -5.3, 6.9, 2.72)
                ch.autobus(k, .2, 1.0, 1.25, (.85, .84, .78)); k.choque(0, 0, 0, 4.3, 3, 2.5)
                ob(k, "camion", 5.3, .6, .06, 0, 15.5, .35, "cable")
                escombros(k, 10.6, 0, 2.8, 34, "hormigon", (.9, .87, .8)); k.caja(10.6, -.3, .6, 4.4, 2.0, 2.4, "hormigon", (.9, .87, .8), a=.1, paso=3); viga(k, (8.8, .2, -2), (12.2, 5.6, 1.4), .6, "hormigon", (.9, .87, .8)); k.choque(10.6, 0, 0, 4.4, 5.8, 3)
            else:          # la puerta del norte: una plancha que corre con una manivela
                ob(k, "porton", 0, -1.2, 0, 23.6, 0, 0, "manivela"); k.caja(12, 0, 0, 2.5, 5.9, 2.6, "hormigon", (.95, .92, .86)) if False else None; k.caja(12.2, -.05, -1.2, 50, .16, .5, "oxido", B, sol=False, paso=6); k.caja(0, 6.0, -1.2, 26, .4, .6, "oxido", B, sol=False, paso=6); pinta(k, "ZONA SEGURA", 7, 1.8, 0, 7.3, 2.72)
    # por dentro, junto a la puerta del norte, la caseta de la manivela
    x, z = 2.0 - 17.5, MURO_N - 6.5
    with k.en(x, 0, z, pi): cuarto(k, -2.4, -2.2, 2.4, 2.2, 3, .22, "bloques", "yeso", (.9, .88, .82), None, f=[(.8, 2.0, 0, 2.2), (2.8, 4.2, 1.1, 2.1)]); k.losa(-2.6, -2.4, 2.6, 2.4, 3.2, .2, "chapa_ox", (.8, .76, .7)); k.mesa(1.2, -1.5, 1.6, botin=2); k.cil((-1.6, 1.15, -1.9), (-1.6, 1.15, -1.7), .5, n=14, tin=(.8, .25, .18)); k.cil((-1.25, 1.35, -1.7), (-1.25, 1.35, -1.45), .04, n=6, tin=(.3, .3, .3)); k.serv.append(["manivela", *k.w([-1.6, 1.15, -1.5]), 0.0]); k.lampara(0, 2.5, 0, 1.0); pinta(k, "TRIAJE", .1, .1, 0, .5, -1.95) if False else None
    zona(k, 2, MURO_N - 45, 24, 7)


def via_rota(k, Y):
    """La autovía seguía por un puente: está en el suelo. Hay que coger la salida"""
    (x, z), a, t = en_calle("autovia", 1e9)
    G = (.92, .89, .83)
    with k.en(x, 0, z, a), paso(k, 3.5):
        for i, (px, pz, ri, rj, h) in enumerate(((0, -38, -.16, .05, .4), (-1.5, -14, .24, -.09, .6), (2.5, 12, -.1, .16, .8))):
            c, s_ = np.cos(ri), np.sin(ri)
            with k.en(px, h, pz, rj, giro(rj) @ np.array([[1, 0, 0], [0, c, -s_], [0, s_, c]])): k.caja(0, 0, 0, 21, 1.3, 23, "hormigon", G, sol=False, paso=3.5); [k.caja(q * 10.2, 1.3, 0, .3, .8, 23, "hormigon", G, sol=False, paso=4) for q in (-1, 1)]; k.rect((-.1, 1.32, 11), (.2, 0, 0), (0, 0, -22), "asfalto", PINT, paso=4); k.rect((-10, 1.31, 11.4), (20, 0, 0), (0, 0, -22.8), "asfalto", (.95, .93, .9), paso=4)
            k.choque(px, 0, pz, 21, 2.2, 21)
        for q in (26, 50):
            for s in (-1, 1): k.cil((s * 5.5, -.5, q), (s * 5.5, 9.5 if q > 30 else 6.0, q), 1.0, n=12, capa="hormigon", tin=G, sol=True)
        k.caja(0, 9.5, 62, 21, 1.4, 27, "hormigon", G, paso=3.5); escombros(k, 0, 24, 11, 30, "hormigon", G); escombros(k, 0, -50, 10, 22, "hormigon", G)
        for i in range(4): pecio(k, [-6, 5, -2, 7][i], [-4, -18, 30, 44][i], [.3, 2.2, 1.0, -.4][i], [2.1, 1.9, 0, 0][i])
    # los paneles de la autovía y el cartel de bienvenida con las cuentas tachadas
    for z, t_, w in ((470, "AUTOVIA", 11.5), (720, "AUTOVIA", 11.5)):
        (x, zz), a, _ = en_calle("autovia", z - 250)
        with k.en(x, 0, zz, a + pi), paso(k, 3):
            for s in (-1, 1): k.caja(s * 12.2, -1, 0, .5, 8.8, .5, "metal", (.6, .62, .62))
            k.caja(0, 7.6, 0, 25, .5, .5, "metal", (.6, .62, .62), sol=False); k.caja(-3, 5.0, .3, w + .2, 2.35, .1, "metal", (.5, .5, .5), sol=False); pinta(k, t_, w, 2.05, -3, 6.17, .37)
    with k.en(-15.5, 0, 585, pi - .12): [k.caja(s * 3.4, -1, 0, .2, 4.4, .2, "metal", (.6, .6, .6)) for s in (-1, 1)]; k.caja(0, 1.5, .06, 8.4, 1.75, .08, "metal", (.5, .5, .5), sol=False); pinta(k, "BIENVENIDOS", 8.2, 1.5, 0, 2.38, .12)


# ------------------------------------------------------------------ trastos de la calle

def calle(k, P, H, Y, lr, ocup, r):
    pr = prep(ocup.buffer(.5)); puestos = []; n = 0; occ = prep(ocup.buffer(.2))
    def cabe(x, z, ra, ruta_=2.6): return not pr.contains(Point(x, z)) and lr.distance(Point(x, z)) > ra + ruta_ and all((x - a) ** 2 + (z - b) ** 2 > (ra + c) ** 2 for a, b, c in puestos)
    def coche(x, z, a, ru=1.9):
        nonlocal n
        q = rect(x, z, a, 2.0, 4.6)
        if lr.distance(q) < ru or occ.intersects(q) or any(np.hypot(x - o[0], z - o[1]) < 3.2 + o[2] for o in puestos): return False
        pecio(k, x, z, a, float(Y(x, z))); puestos.append((x, z, 1.9)); n += 1; return True
    # el atasco de la autovía: seis carriles de coches vacíos, y entre ellos un paso que va y viene
    for s in np.arange(30, 600, 6.4):
        d_ = np.clip((s - 30) / 420, .12, 1)
        for c in (-8.2, -5.0, -1.8, 1.8, 5.0, 8.2):
            if r.random() < .62 * d_: (x, z), a, _ = en_calle("autovia", s + r.uniform(-1, 1), c + r.normal(0, .25)); 848 < z < 874 or abs(z - MURO_S) < 20 or coche(x, z, a + r.normal(0, .09) + (pi if r.random() < .08 else 0), 2.3)
    for s in np.arange(160, 900, 11): (x, z), a, _ = en_calle("autovia_n", s, r.choice([-7.5, -4, 4, 7.5]) + r.normal(0, .4)); r.random() < .22 and z > MURO_N + 25 and coche(x, z, a + r.normal(0, .3), 2.3)
    for nom, (pts, an, ac, ba, ad) in CALLES.items():
        if ba == "via" and nom != "salida" or an < 4: continue
        L_ = (len(EJE[nom]) - 1) * 2.5; otros = unary_union([LineString(EJE[m]).buffer(CALLES[m][1] / 2 + 1) for m in CALLES if m != nom] + [q.buffer(1) for q in REDONDA]); den = prep(otros)
        for s in np.arange(5, L_ - 5, 5.8):          # aparcados, y alguno atravesado
            for c in ((-1, 1) if an > 8 else (r.choice([-1, 1]),)):
                if r.random() > (.27 if ba != "viejo" else .10): continue
                (x, z), a, _ = en_calle(nom, s, c * (an / 2 - 1.15)); den.contains(Point(x, z)) or coche(x, z, a + (pi if c > 0 else 0) + r.normal(0, .07))
            if r.random() < .10 and an > 8: (x, z), a, _ = en_calle(nom, s, r.uniform(-.3, .3) * an); den.contains(Point(x, z)) or coche(x, z, r.uniform(0, 6), 2.6)
        cada = 27.0 if ba != "viejo" else 24.0
        for i, s in enumerate(np.arange(8, L_ - 4, cada)):
            c = 1 if i % 2 else -1; (x, z), a, _ = en_calle(nom, s, c * (an / 2 + .45))
            if den.contains(Point(x, z)) or occ.contains(Point(x, z)) or not cabe(x, z, .2, 1.4): continue
            with k.en(0, float(Y(x, z)) + .05, 0): farola(k, x, z, a - c * pi / 2, 8.5 if an > 9 else 5.5, 0 if r.random() < .9 else .35)
            puestos.append((x, z, .3))
        for s in np.arange(4, L_ - 4, 7.5):
            c = r.choice([-1, 1]); q = r.random(); (x, z), a, _ = en_calle(nom, s, c * (an / 2 + ac * .5))
            if den.contains(Point(x, z)) or not cabe(x, z, .9, 1.0) or ac < 1.2: continue
            with k.en(0, float(Y(x, z)) + .05, 0):
                if q < .16: contenedor(k, x, z, a + pi / 2 + r.normal(0, .15), [(.22, .42, .28), (.25, .36, .55), (.75, .65, .2)][r.integers(3)], r.random() < .25)
                elif q < .30 and ac > 2: arbol(k, x, z, r.uniform(5, 8), r.random() < .7)
                elif q < .37 and ac > 2: banco_calle(k, x, z, a - c * pi / 2)
                elif q < .42 and ac > 2.3: kiosco(k, x, z, a - c * pi / 2)
                elif q < .50: escombros(k, x, z, .9, 7, "hormigon", (.85, .82, .76))
                elif q < .56: [k.caja(x + r.normal(0, .5), 0, z + r.normal(0, .5), r.uniform(.3, .6), r.uniform(.2, .5), .4, "carton", B, a=r.uniform(0, 3), sol=False, paso=3) for _ in range(4)]
                elif q < .60: ch.carrito(k, x, z, r.uniform(0, 6), r.random() < .5)
                else: continue
            puestos.append((x, z, .9))
        for s in np.arange(3, L_ - 3, 3.0):          # papeles por el suelo
            if r.random() < .55: (x, z), a, _ = en_calle(nom, s, r.uniform(-.5, .5) * (an + 2 * ac)); q = r.uniform(.12, .24); f = r.uniform(0, 6); u = np.array([np.cos(f), np.sin(f)]) * q; v = np.array([-u[1], u[0]]); y = float(Y(x, z)) + .11; k.pon([(x - u[0], y, z - u[1]), (x + v[0], y + .02, z + v[1]), (x + u[0], y, z + u[1]), (x - v[0], y + .01, z - v[1])], np.tile([0, 1, 0], (4, 1)), np.array([[0, .5], [.25, .5], [.25, 1], [0, 1]]), [(0, 1, 2), (0, 2, 3)], "papeles", (1, 1, .95))
    for x, z, a in ((-62, 1182, 0), (-98, 1150, 1.5), (20, 1366, 3.1), (44, 1382, -1.6), (-42, 1604, 1.5), (8, 1380, 1.5)): occ.contains(Point(x, z)) or cabe(x, z, .2, 1.5) and (k.en(0, float(Y(x, z)), 0), semaforo(k, x, z, a), k.__exit__())
    print("  coches muertos: %d" % n); k.puestos = puestos


def rellena_huecos(k, P, H, Y, lr, ocup, r):
    """Los descampados y los patios: chatarra, árboles, casetas, muretes… que no haya un metro vacío porque sí"""
    libre = prep(DENTRO.difference(ocup.buffer(2.0)).difference(VIARIO.buffer(1.2)).difference(TERRAZA.boundary.buffer(4))); x0, z0, x1, z1 = DENTRO.bounds; p_ = list(k.puestos); n = 0; te = prep(TERRAZA); gr = {}
    for a, b, c in p_: gr.setdefault((int(a // 8), int(b // 8)), []).append((a, b, c))
    for it in range(5200):
        if n > 640: break
        x, z = r.uniform(x0, x1), r.uniform(z0, z1)
        if not libre.contains(Point(x, z)): continue
        q = r.random(); ra = 2.6 if q < .2 else 3.4 if q > .90 else 1.5; ce = [o for i in (-1, 0, 1) for j in (-1, 0, 1) for o in gr.get((int(x // 8) + i, int(z // 8) + j), [])]
        if any((x - a) ** 2 + (z - b) ** 2 < (ra + c + 1.5) ** 2 for a, b, c in ce): continue
        y = float(Y(x, z)); a = r.uniform(0, 6.28); verde = te.contains(Point(x, z)) or z > 2320
        with k.en(0, y, 0), paso(k, 3.0):
            if q < .15: pecio(k, x, z, a)
            elif q < .40: arbol(k, x, z, r.uniform(4, 8), r.random() < (.35 if verde else .8))
            elif q < .52: escombros(k, x, z, 2.0, 7, ["hormigon", "ladrillo", "adobe"][r.integers(3)], (.9, .86, .8))
            elif q < .60: k.pila(x, z, int(r.integers(2, 6))); k.rueda(x + .8, z + .3, a=a)
            elif q < .68: contenedor(k, x, z, a, [(.22, .42, .28), (.25, .36, .55), (.75, .65, .2)][r.integers(3)], r.random() < .35)
            elif q < .75: k.pale(x, z, 0, a); k.pale(x + .1, z, .14, a + .1); k.cajon(x, z, .28, .8, a)
            elif q < .82: [k.barril(x + i * .65, z + (i % 2) * .5, tin=[(.62, .22, .16), (.25, .38, .5), (.7, .6, .25)][i % 3], tumbado=r.random() < .3) for i in range(3)]
            elif q < .90:          # murete roto
                with k.en(x, 0, z, a): k.muro(-2.2, 0, 2.2, 0, 1.8, .22, "bloques", None, (.9, .86, .8), alto=lambda u, f=r.uniform(0, 6): .5 + 1.1 * abs(np.sin(u * 2.3 + f)))
            else:          # caseta
                with k.en(x, 0, z, a): k.caja(0, -.5, 0, 3.2, 3.0, 2.8, ["chapa", "chapa_ox", "bloques", "tabla"][r.integers(4)], [(.7, .74, .76), (.9, .85, .8), (.9, .86, .8), (.8, .66, .5)][r.integers(4)], caras="xXYzZ"); k.caja(0, 2.5, 0, 3.7, .12, 3.3, "chapa_ox", (.8, .78, .72), sol=False, paso=4); k.rect((-.5, 0, 1.42), (1.0, 0, 0), (0, 2, 0), "tabla", (.5, .42, .34), paso=4)
        gr.setdefault((int(x // 8), int(z // 8)), []).append((x, z, ra)); n += 1
    print("  descampados: %d cosas" % n)


def ancho_libre(p, t, ocup, mx=34.0):
    """Hasta dónde se puede pasar a cada lado de un punto de la calle"""
    o = []
    for s in (1, -1): n = np.array([t[1], -t[0]]) * s; g = LineString([p, p + n * mx]).intersection(ocup); o.append(mx if g.is_empty else Point(p).distance(g))
    return o


def cortes(k, P, H, Y, lr, ocup, r):
    """Los atascos del camino principal. De lado a lado de la calle no se pasa si no se aparta algo"""
    def tapa(calle, s, paso_=0.0, hueco=5.0, que=("coche",)):
        """Cierra la calle entre fachadas menos un hueco. Devuelve una función para colocar cosas en el hueco (en metros del eje)"""
        p, a, t = en_calle(calle, s); iz, de = ancho_libre(p, t, ocup); y = float(Y(*p))
        for c0, c1 in ((-de, paso_ - hueco / 2), (paso_ + hueco / 2, iz)):
            c = c0
            while c < c1 - .6:
                q = que[int(r.integers(len(que)))]; L_ = {"coche": 4.5, "barrera": 2.05, "bus": 10.6, "contenedor": 1.9, "sacos": 3.1, "saco": 3.1}[q]
                if c + L_ > c1 + .5: q, L_ = "barrera", 2.05
                f = (c + min(L_, max(1.6, c1 - c)) / 2); w = p + np.array([t[1], -t[0]]) * f + t * r.normal(0, .25)
                with k.en(w[0], float(Y(*w)), w[1], a + r.normal(0, .06)):
                    if q == "coche": k.serv.append(["pecio", *k.w([0, 0, 0]), k.yaw() + pi / 2]); k.choque(0, 0, 0, 4.4, 1.5, 1.8); r.random() < .5 and (k.serv.append(["pecio", *k.w([0, 1.1, .2]), k.yaw() + pi / 2 + .2]), k.choque(0, 1.5, 0, 4.2, 1.1, 1.8))
                    elif q == "bus": ch.autobus(k, 0, 0, pi / 2, [(.85, .7, .3), (.3, .55, .5), (.85, .84, .78)][r.integers(3)])
                    elif q == "contenedor": contenedor(k, 0, 0, r.normal(0, .1))
                    elif q[:4] == "saco": sacos(k, 0, 0, 5, 4)
                    else: barrera(k, 0, 0, 0)
                c += L_
        def pon(t_, off, av, g, dx, dz, da=0.0, como="mano"):          # off = a la izquierda, av = hacia delante
            w = p + np.array([t[1], -t[0]]) * off + t * av
            s_ = 1 if dx >= 0 else -1; dx = paso_ + s_ * (hueco / 2 + {"coche": 1.3, "furgon": 1.5, "ambulancia": 1.5, "farola": 1.0, "valla": .9, "muebles": 1.5, "palets": 1.4}.get(t_, 1.3)) - off; dz = dz if como == "cable" else max(dz, 3.8); da = da if abs(da) > 1 else s_ * 1.2          # acaba arrimado, fuera del paso
            with k.en(w[0], float(Y(*w)), w[1], a): ob(k, t_, 0, 0, g, dx, dz, da, como)
            i = len(k.obst) - 1; q = k.obst[i]; q[6] = round(float(Y(q[5], q[7])), 3)
        return pon
    # (calle, metros) → lo que hay que quitar
    f = tapa("salida", 120, 0, 5.2, ("coche", "barrera")); f("contenedor", 1.1, 0, 0, 3.2, 3.4, .8); f("valla", -1.5, .3, .1, -2.2, 2.6, 1.3)
    f = tapa("sol", 46, 2.5, 5.0, ("coche", "contenedor", "barrera")); f("coche", 2.5, 0, pi / 2, .6, 7.5, -1.35); f("muebles", 2.3, 2.8, 0, 2.5, 3.2, .5, "golpe")
    f = tapa("sol", 128, -3, 5.0, ("bus", "coche")); f("valla", -4.3, 0, .1, -.6, 3.6, 1.4); f("valla", -1.9, .1, -.1, 1.8, 3.4, -1.4); f("palets", -3, 1.9, 0, .2, 4.4, .6, "golpe")
    f = tapa("torres", 60, 0, 5.2, ("coche", "barrera", "contenedor")); f("camion", 0, 0, .12, 1.0, 13.0, .3, "cable") if False else f("coche", 0, 0, pi / 2 - .2, 3.6, 5.2, -1.2); f("bidones", -1.6, 2.0, 0, -1.8, 2.4, 0, "golpe")
    f = tapa("torres", 178, .6, 5.0, ("coche", "barrera")); f("farola", .6, 0, pi / 2, 4.2, 4.4, -1.25); f("contenedor", -.4, 1.5, .2, -3.0, 3.6, 1.0)
    f = tapa("sol", 560, 1.0, 5.2, ("bus", "coche", "barrera")); f("furgon", 1.0, 0, pi / 2, 3.4, -13, -1.45, "cable")
    f = tapa("mayor", 34, 0, 4.6, ("coche", "barrera")); f("muebles", 0, 0, 0, .3, 3.0, .4, "golpe"); f("muebles", .9, 1.4, .3, 1.5, 2.0, .4, "golpe"); f("contenedor", -1.2, .6, .1, -1.9, 3.8, 1.3)
    f = tapa("mayor", 205, .2, 4.4, ("barrera", "contenedor")); f("coche", .2, 0, pi / 2 + .1, .6, 6.2, -1.5)
    f = tapa("mayor", 372, 0, 4.6, ("coche", "barrera")); f("valla", -1.2, 0, 0, -1.3, 3, 1.35); f("valla", 1.2, 0, 0, 1.3, 3, -1.35); f("carros", 0, 1.8, 0, .4, 3.2, .5, "golpe")
    f = tapa("norte", 60, -2.5, 5.0, ("sacos", "barrera", "coche")); f("barrera", -3.6, 0, 0, -2.6, 3.4, 1.2); f("barrera", -1.5, 0, .05, 2.2, 3.4, -1.1)
    f = tapa("norte", 205, 2.5, 5.2, ("bus", "coche")); f("ambulancia", 2.5, 0, pi / 2, 3.0, -13, -1.4, "cable")
    f = tapa("norte", 372, 0, 5.0, ("barrera", "sacos")); f("contenedor", 1.1, 0, 0, 3.0, 3.4, .9); f("contenedor", -1.1, .2, 0, -3.0, 3.4, -.9)
    # las calles de al lado, más fáciles
    f = tapa("ronda_o", 46, 0, 4.6, ("coche", "contenedor")); f("carros", 0, 0, 0, .5, 4.0, .3, "golpe"); f("contenedor", 1.2, 1.3, .1, 2.2, 3.0, 1.0)
    f = tapa("ronda_e", 50, 0, 4.6, ("barrera", "coche")); f("palets", 0, 0, 0, .5, 4.0, .3, "golpe")
    f = tapa("fabricas", 190, 0, 5.0, ("coche", "barrera")); f("palets", 0, 0, 0, .4, 4, .5, "golpe"); f("palets", 1.2, 1.4, .3, 1.8, 2, .5, "golpe")
    f = tapa("fabricas", 520, 0, 5.0, ("barrera", "contenedor")); f("coche", 0, 0, pi / 2, .8, 7, -1.4)
    f = tapa("comercio", 300, 0, 5.2, ("coche",)); f("carros", 0, 0, 0, .5, 4.5, .3, "golpe"); f("valla", 1.3, 1.5, .2, 1.8, 2.2, 1.2)
    f = tapa("cuesta", 90, 0, 4.4, ("coche", "barrera")); f("farola", 0, 0, pi / 2, 3.6, 3.6, -1.3)
    f = tapa("sastres", 150, 0, 4.4, ("barrera",)); f("muebles", 0, 0, 0, .4, 3.2, .4, "golpe")
    f = tapa("hierro", 160, 0, 4.4, ("contenedor", "barrera")); f("contenedor", 0, 0, 0, 2.2, 3.4, 1.1)
    # el edificio que cortó la avenida: por encima se pasa a pie; el coche, por la calle de las torres
    (x, z), a, t = en_calle("sol", 300); iz, de = ancho_libre(np.array([x, z]), t, ocup); W = min(iz, 20) + min(de, 20); y = float(Y(x, z)); m = np.array([x, z]) + np.array([t[1], -t[0]]) * (min(iz, 20) - min(de, 20)) / 2
    with k.en(m[0], y, m[1], a):
        for i in range(26): u = r.uniform(-.5, .5) * W; v = r.normal(0, 5.5); al = 3.4 * np.exp(-(v / 6.5) ** 2); ta = r.uniform(1.4, 4.2); R_ = giro(r.uniform(0, 3)) @ np.array([[1, 0, 0], [0, np.cos(q := r.normal(0, .32)), -np.sin(q)], [0, np.sin(q), np.cos(q)]]); k.en(u, al - .5, v, R=R_); k.caja(0, -.6, 0, ta, r.uniform(.5, 1.3), ta * r.uniform(.5, 1), ["hormigon", "ladrillo", "yeso"][r.integers(3)], (.9, .86, .8), sol=False, paso=3); k.__exit__()
        for i in range(7):          # escalones para subir andando
            for s in (-1, 1): k.choque(0, 0, s * (7.6 - i * 1.05), W, .42 * (i + 1), 1.06)
        k.choque(0, 0, 0, W, 3.2, 2.4); [viga(k, (r.uniform(-.4, .4) * W, .5, r.uniform(-6, 6)), (r.uniform(-.4, .4) * W, r.uniform(2, 5.5), r.uniform(-6, 6)), .3, "hormigon", (.85, .82, .76)) for _ in range(6)]; k.mete(3, 3.25, 0, 1); k.mete(-4, 3.25, .5, 0)


# ------------------------------------------------------------------ lo que se aparta (modelos sueltos; lo ancho va en x, lo largo en z)

def s_valla():
    k = K(3); T = (.80, .80, .78); k.tubo([(-1.1, .12, 0), (-1.1, 1.1, 0), (1.1, 1.1, 0), (1.1, .12, 0), (-1.1, .12, 0)], .028, 6, tin=T); [k.cil((x, .12, 0), (x, 1.1, 0), .012, n=4, tin=T, tapas=(False, False)) for x in np.arange(-.95, 1.0, .135)]
    for s in (-.85, .85): k.tubo([(s, 0, -.34), (s, .12, 0), (s, 0, .34)], .025, 5, tin=T)
    k.rect((-.55, .55, .035), (1.1, 0, 0), (0, .38, 0), "metal", (.85, .25, .18), dos=True); k.choque(0, 0, 0, 2.3, 1.15, .4); return k
def s_contenedor(): k = K(4); contenedor(k, 0, 0, 0); return k
def s_bidones(): k = K(5); [k.barril(x, z, tin=c, tumbado=q) for x, z, c, q in ((-.75, 0, (.62, .22, .16), False), (-.1, .25, (.25, .38, .5), False), (.55, -.1, (.7, .6, .25), False), (.3, .75, (.55, .25, .16), True))]; k.cajas.clear(); k.choque(0, 0, .1, 2.0, .9, 1.1); return k
def s_barrera(): k = K(6); barrera(k, 0, 0, 0); return k
def s_palets():
    k = K(7)
    for i in range(6): k.pale(k.r.normal(-.6, .05), k.r.normal(0, .05), i * .145, k.r.normal(0, .06))
    for i in range(3): k.pale(k.r.normal(.75, .05), k.r.normal(.1, .05), i * .145, k.r.normal(0, .1))
    k.cajon(.75, .1, .45, .8, .2); k.cajas.clear(); k.choque(0, 0, 0, 2.7, 1.0, 1.0); return k
def s_muebles():
    k = K(8); k.caja(-.9, 0, 0, 1.5, .85, .8, "lona", (.55, .25, .22)); k.caja(-.9, .85, -.3, 1.5, .5, .22, "lona", (.55, .25, .22)); k.caja(.75, 0, .1, .95, 1.75, .5, "madera", (.85, .6, .42), a=.15)
    with k.en(-.4, .9, .1, .3, giro(.3) @ np.array([[1, 0, 0], [0, .2, -.98], [0, .98, .2]])): k.mesa(0, 0, 1.3)
    k.silla(1.45, .5, 1.2); k.silla(-1.5, .7, .4, tirada=True); viga(k, (-1.5, .2, .5), (1.4, 1.5, .4), .14, "tabla", (.8, .66, .5)); k.cajas.clear(); k.choque(0, 0, .05, 3.2, 1.5, 1.1); return k
def s_carros(): k = K(9); [ch.carrito(k, -.9 + i * .75, k.r.normal(0, .25), 1.3 + k.r.normal(0, .4), i == 2) for i in range(4)]; k.choque(0, 0, 0, 2.7, .95, 1.0); return k
def s_farola():
    k = K(10); T = (.42, .44, .42); k.cil((0, .14, -3.6), (0, .14, 3.0), .10, .065, 8, tin=T); k.cil((0, .14, 3.0), (.15, .5, 3.9), .045, n=6, tin=T); k.caja(.15, .45, 4.1, .28, .14, .7, "metal", (.5, .52, .5), sol=False); k.caja(0, 0, -3.7, .5, .5, .4, "hormigon", (.9, .87, .8), a=.2, sol=False); k.choque(0, 0, 0, .5, .6, 7.4); return k
def s_camion(): k = K(11); ch.camion(k, 0, 0, 0, (.62, .30, .22)); return k
def s_furgon():
    k = K(12); T = (.82, .80, .74); k.caja(0, .45, -.6, 2.0, 2.0, 3.9, "metal", T, sol=False, paso=1.6); k.caja(0, .45, 1.9, 1.95, .95, 1.4, "metal", T, sol=False, paso=1.6); k.rect((-.88, 1.4, 1.62), (1.76, 0, 0), (0, .95, -.35), "cristal", B, brillo=1); k.caja(0, .4, 2.6, 1.95, .3, .12, "metal", (.2, .2, .2), sol=False)
    for s in (-1, 1): k.rect((s * 1.01, .95, -.6 + 1.9 * s), (0, 0, -3.8 * s), (0, .5, 0), "metal", (.28, .45, .6)); [k.aro((s * .92, .35, z), (1, 0, 0), .25, .11, n=12, m=6) for z in (-1.7, 1.7)]
    k.choque(0, 0, 0, 2.05, 2.4, 5.2); return k
def s_ambulancia(): k = K(13); ch.ambulancia(k, 0, 0, 0); k.cajas.clear(); k.choque(0, 0, 0, 2.15, 2.6, 5.3); return k
def s_porton():
    k = K(14); k.caja(0, .05, 0, 25.4, 5.9, .3, "chapa", (.60, .64, .60), sol=False, paso=2.4); [k.caja(0, y, 0, 25.5, .28, .46, "metal", (.34, .38, .36), sol=False, paso=3) for y in (.05, 2.0, 4.0, 5.7)]; [k.caja(x, .05, 0, .28, 5.9, .44, "metal", (.34, .38, .36), sol=False, paso=3) for x in np.arange(-12.6, 12.8, 3.15)]
    for s in (1, -1):
        with k.en(0, 0, 0, 0 if s > 0 else pi): pinta(k, "NO ABRIR", 9, 2.3, -5.6, 2.9, .26, tuerce=.03); pinta(k, "calavera", 2.6, 2.6, 7.2, 2.9, .26)
    k.choque(0, 0, 0, 25.4, 6, .5); return k
SUELTOS = {"ob_" + n: f for n, f in (("valla", s_valla), ("contenedor", s_contenedor), ("bidones", s_bidones), ("barrera", s_barrera), ("palets", s_palets), ("muebles", s_muebles), ("carros", s_carros), ("farola", s_farola), ("camion", s_camion), ("furgon", s_furgon), ("ambulancia", s_ambulancia), ("porton", s_porton))}


if __name__ == "__main__":
    k = levanta()
