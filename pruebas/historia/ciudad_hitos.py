"""Los sitios de VALDESOL que se visitan. Cada uno: f(k, w, d) con el solar centrado y la calle hacia +z. Ninguno lleva el cartel en la puerta: se sabe lo que es por lo que es"""
from ciudad_kit import *
from contextlib import contextmanager
ROJO, AZUL, CREMA, GRIS = (.78, .24, .18), (.26, .40, .58), (.95, .90, .78), (.72, .70, .66)


@contextmanager
def paso(k, p): a = k.paso; k.paso = p; yield; k.paso = a


def zona(k, x, z, r, n): w = k.w([x, 0, z]); k.zonas.append([round(float(v), 2) for v in (w[0], w[1], w[2], r, n)])
def ob(k, t, x, z, a, dx, dz, da=0.0, como="mano", y=0.0):
    """Algo que se puede apartar: dónde está y dónde acaba (en metros del sitio)"""
    p, q = k.w([x, y, z]), k.w([x + dx, y, z + dz]); k.obst.append([t, *[round(float(v), 3) for v in (*p, k.yaw() + a, *q, k.yaw() + a + da)], como])
def forjado(k, x0, z0, x1, z1, y, h=None, gr=.2, capa="baldosa", tin=(.85, .82, .78), capaA="pared", tinA=(.85, .83, .78)):
    """Suelo de un piso, con el hueco de la escalera h = (x0, z0, x1, z1)"""
    for a, b, c, e in ([(x0, z0, x1, z1)] if h is None else [(x0, z0, h[0], z1), (h[2], z0, x1, z1), (h[0], z0, h[2], h[1]), (h[0], h[3], h[2], z1)]):
        if c - a > .05 and e - b > .05: k.losa(a, b, c, e, y, gr, capa, tin, paso=2.4, capaA=capaA, tinA=tinA)
def gondola(k, x, z, l, a=0.0, llena=.3, botin=1, alto=1.9):
    with k.en(x, 0, z, a):
        k.caja(0, 0, 0, l, alto, .06, "metal", (.75, .76, .74), sol=False, paso=3)
        for s in (-1, 1):
            for y in (.12, .62, 1.12, 1.6):
                if k.r.random() < .12: continue
                k.caja(0, y, s * .28, l, .04, .5, "metal", (.82, .82, .78), sol=False, paso=3)
                for q in np.arange(-l / 2 + .3, l / 2 - .2, .42):
                    if k.r.random() < llena * .5: h = k.r.uniform(.14, .34); k.caja(q, y + .04, s * .3, k.r.uniform(.2, .38), h, .26, ["carton", "metal", "metal", "papeles"][k.r.integers(4)], [(1, 1, .95), (.8, .3, .2), (.3, .5, .7), (.9, .8, .5)][k.r.integers(4)], sol=False, paso=3, a=k.r.uniform(-.3, .3), caras="xXYzZ")
        for i in range(botin): k.mete(k.r.uniform(-.4, .4) * l, .66, k.r.choice([-.3, .3]), 0)
        k.choque(0, 0, 0, l, alto, 1.0)
def trastos(k, x0, z0, x1, z1, n, y=0.0):
    """Lo que queda tirado por el suelo: papeles, cajas, sillas volcadas, botes, cascotes. No estorba"""
    r = k.r
    for _ in range(n):
        x, z = r.uniform(x0, x1), r.uniform(z0, z1); q = r.random(); a = r.uniform(0, 6.28)
        with k.en(x, y, z, a):
            if q < .46: l = r.uniform(.12, .26); u = [(0, .5, .25, 1), (.0, 0, .25, .5), (.25, 0, .5, .5)][r.integers(3)]; k.rect((-l, .05 + .01 * r.random(), l * 1.3), (2 * l, 0, 0), (0, 0, -2.6 * l), "papeles", (1, .97, .9), uv=u, paso=4)
            elif q < .68: [k.caja(r.uniform(-.4, .4), .035, r.uniform(-.3, .3), r.uniform(.3, .6), r.uniform(.15, .45), r.uniform(.3, .5), "carton", (1, .96, .9), a=r.uniform(0, 3), sol=False, paso=4, caras="xXYzZ") for _ in range(r.integers(1, 4))]
            elif q < .78: k.silla(0, 0, tirada=True)
            elif q < .88: [k.cil((r.uniform(-.3, .3), .07, r.uniform(-.3, .3)), (r.uniform(-.3, .3), .07, r.uniform(-.3, .3)), .06, n=6, tin=[(.75, .25, .15), (.2, .4, .6), (.85, .7, .2)][r.integers(3)]) for _ in range(3)]
            else: escombros(k, 0, 0, .7, 5, "cemento", (.85, .82, .76))


def ambulancia(k, x, z, a, tumba=False):
    with k.en(x, 0, z, a):
        k.caja(0, .5, -.7, 2.1, 2.0, 3.7, "metal", (.95, .94, .90), paso=2.5); k.caja(0, .5, 1.9, 2.0, 1.1, 1.6, "metal", (.95, .94, .90), paso=2.5); k.rect((-.9, 1.55, 1.75), (1.8, 0, 0), (0, .75, -.55), "cristal", B, brillo=1, paso=3); k.caja(0, 2.5, .7, 1.5, .18, .3, "metal", (.25, .4, .8), sol=False, paso=3)
        for s in (-1, 1):
            pinta(k, "AMBULANCIA", 2.6, .75, s * 1.065, 1.7, -.8, s * pi / 2); k.rect((s * 1.06, 1.05, -.7 + 1.8 * s), (0, 0, -3.6 * s), (0, .18, 0), "metal", ROJO, paso=4)
            for zz in (-1.6, 1.7): k.aro((s * .95, .36, zz), (1, 0, 0), .26, .11, n=10, m=5)
        k.rect((-.95, .6, -2.56), (1.9, 0, 0), (0, 1.8, 0), "goma", (.1, .1, .1), paso=3) if False else None
def autobus(k, x, z, a, tin=(.9, .7, .25), hueco=False, l=10.5):
    """Autobús urbano. hueco: se pasa por dentro, de la puerta de atrás a la de delante"""
    with k.en(x, 0, z, a):
        if not hueco: k.caja(0, .45, 0, 2.5, 2.55, l, "metal", tin, paso=3); k.choque(0, 0, 0, 2.5, .6, l)
        else:
            k.losa(-1.25, -l / 2, 1.25, l / 2, .42, .12, "goma", (.8, .8, .8), paso=3); k.losa(-1.25, -l / 2, 1.25, l / 2, 3.0, .1, "metal", tin, paso=3)
            k.muro(1.22, l / 2, 1.22, -l / 2, 3.0, .08, "metal", None, tin, huecos=[(l - 2.4, l - 1.0, .42, 2.7)] + [(1.6 + i * 1.5, 2.9 + i * 1.5, 1.35, 2.45) for i in range(int((l - 5) / 1.5))]); k.muro(-1.22, -l / 2, -1.22, l / 2, 3.0, .08, "metal", None, tin, huecos=[(l - 2.4, l - 1.0, .42, 2.7)] + [(1.6 + i * 1.5, 2.9 + i * 1.5, 1.35, 2.45) for i in range(int((l - 5) / 1.5))]); k.muro(-1.25, l / 2, 1.25, l / 2, 3.0, .08, "metal", None, tin); k.muro(1.25, -l / 2, -1.25, -l / 2, 3.0, .08, "metal", None, tin)
            for i in range(5): k.caja(-.75, .42, -2.6 + i * 1.1, .8, .45, .5, "lona", (.35, .5, .6), paso=3); k.caja(-.75, .87, -2.85 + i * 1.1, .8, .55, .1, "lona", (.35, .5, .6), sol=False, paso=3)
            k.mete(.7, .46, -3.2, 0); k.mete(-.7, .9, 1.9, 0)
        if not hueco:
            for s in (-1, 1): k.rect((s * 1.262, 1.5, s * (l / 2 - .6)), (0, 0, -s * (l - 1.4)), (0, 1.0, 0), "oficina", B, uv=(0, .29, 1.0, .73), paso=4)
        k.rect((-1.1, 1.3, l / 2 + .02), (2.2, 0, 0), (0, 1.3, 0), "cristal", B, brillo=1, paso=3); k.rect((1.1, 1.3, -l / 2 - .02), (-2.2, 0, 0), (0, 1.2, 0), "cristal", B, brillo=1, paso=3)
        for s in (-1, 1):
            for zz in (-l * .28, l * .30): k.aro((s * 1.12, .46, zz), (1, 0, 0), .33, .14, n=11, m=5)
def taquilla(k, x, z, n, a=0.0, tin=(.35, .5, .58), botin=1):
    with k.en(x, 0, z, a):
        for i in range(n): k.caja(-(n - 1) * .2 + i * .4, 0, 0, .39, 1.85, .45, "metal", [c * k.r.uniform(.85, 1.05) for c in tin], sol=False, paso=3)
        k.choque(0, 0, 0, n * .4, 1.85, .45)
        for i in range(botin): k.mete(-.3 + .5 * i, 1.86, 0, 0) if False else k.mete((i - .5 * (botin - 1)) * .9, .03, .6, 0)
def tienda_campana(k, x, z, a, w=5.0, l=8.0, tin=(.62, .66, .5), cruz=False):
    with k.en(x, 0, z, a):
        for s in (-1, 1): k.chapa((s * w / 2, 1.5, l / 2), (s * w / 2, 1.5, -l / 2), (0, 2.9, -l / 2), (0, 2.9, l / 2), "lona", tin); k.rect((s * w / 2, 0, s * l / 2), (0, 0, -s * l), (0, 1.5, 0), "lona", tin, paso=3, dos=True); k.choque(s * w / 2, 0, 0, .12, 1.6, l)
        for zz in (-l / 2, 0, l / 2): k.cil((0, 0, zz), (0, 2.9, zz), .04, n=5, tin=(.5, .5, .48))
        if cruz: k.rect((w * .25 - .5, 2.0, l * .1), (1.0, 0, 0), (0, .01, 0), "metal", ROJO) if False else pinta(k, "TRIAJE", 1.8, .9, 0, 2.05, l / 2 + .03)
        for i in range(3): k.cama(-w / 2 + .75, -l / 2 + 1.4 + i * 2.3, 0, (.7, .74, .7), .8)


# ------------------------------------------------------------------ los sitios

def hilaturas(k, w, d):
    """La fábrica de hilos: letras en el tejado. La H se cayó y abrió la tapia"""
    LA = (1.0, .96, .9); tapia(k, w, d, 3.2, "medianera", LA, .35, f=[(7, 13)], rotos={0: (w / 2 + 11.5, 1.7, .05)})
    k.caja(-w / 2 + 10, 0, d / 2, 6.2, 3.0, .12, "chapa_ox", (.55, .6, .56), paso=3)          # el portón, soldado
    with k.en(-w / 2 + 10, 1.7, d / 2 + .08): pinta(k, "NO ABRIR", 4.0, 1.0, 0, 0, 0, tuerce=.05)
    x0, x1, z0, z1, H = -w / 2 + 8, w / 2 - 8, -d / 2 + 8, d / 2 - 20, 7.4
    with paso(k, 2.6):
        vv = lambda l: [(a, a + 2.0, 1.4, 5.2) for a in np.arange(3, l - 3, 5.6)]; L_ = x1 - x0; cuarto(k, x0, z0, x1, z1, H, .5, "medianera", "pared", LA, (.85, .84, .8), f=[q for q in vv(L_) if not (L_ / 2 - 3.5 < q[0] + 1 < L_ / 2 + 3.5)] + [(L_ / 2 - 1.7, L_ / 2 + 1.7, 0, 3.8)], d=vv(z1 - z0), t=vv(L_), i=vv(z1 - z0)[:-1] + [(z1 - z0 - 3.4, z1 - z0 - 2.0, 0, 2.3)])
        for lado, l in ((0, L_), (1, z1 - z0), (2, L_), (3, z1 - z0)):
            for q in vv(l):
                if lado == 0 and L_ / 2 - 3.5 < q[0] + 1 < L_ / 2 + 3.5 or lado == 3 and q[0] > l - 5: continue
                with k.en((x0 + x1) / 2, 0, (z0 + z1) / 2, [0, pi / 2, pi, -pi / 2][lado]): k.rect((-l / 2 + q[0], 1.4, (z1 - z0 if lado % 2 == 0 else L_) / 2 - .25), (2, 0, 0), (0, 3.8, 0), "cristal", B, dos=True, paso=4); k.choque(-l / 2 + q[0] + 1, 1.4, (z1 - z0 if lado % 2 == 0 else L_) / 2 - .25, 2, 3.8, .2)
        suelo_c(k, x0 + .4, z0 + .4, x1 - .4, z1 - .4, "cemento", (.8, .76, .7)); n = 6; a = L_ / n
        for i in range(n):
            x = x0 + i * a; k.rect((x, H, z1), (0, 0, -(z1 - z0)), (a, 3.2, 0), "chapa_ox", (.8, .76, .7), dos=True); k.rect((x + a, H, z1), (0, 0, -(z1 - z0)), (0, 3.2, 0), "oficina", B, uv=(0, .28, (z1 - z0) / 6.4, .74), dos=True)
            for zz, s in ((z1, 1), (z0, -1)): P = [(x, H, zz), (x + a, H, zz), (x + a, H + 3.2, zz)]; [k.pon(P, np.tile([0, 0, s * q], (3, 1)), [[v[0] / 2.3, -v[1] / 2.3] for v in P], [(0, 1, 2)], "medianera", LA) for q in (1, -1)]
            if i: [poste(k, x, zz, H, .13, tin=(.4, .45, .42)) for zz in np.linspace(z0 + 5, z1 - 5, 3)]
        k.choque((x0 + x1) / 2, H + 2.6, (z0 + z1) / 2, L_, .5, z1 - z0)
    with k.en(0, H + .9, z1 + .1):
        o = rotulo(k, "HILATURAS", 3.6, .4, tin=(.86, .28, .20), falta=(7,), ladea={4: -.16}, patas=.9); k.rect((-L_ / 2, -.95, 0), (L_, 0, 0), (0, .5, 0), "metal", (.3, .3, .3), paso=5)
    lx = w / 2 - w + w / 2 + 11.5; a = .5          # la letra que falta está tumbada sobre los escombros de la tapia: hace de pasarela
    with k.en(lx - .1, .55, d / 2 + 1.2, R=giro(.35) @ np.array([[1, 0, 0], [0, .17, .985], [0, -.985, .17]]).T): letra(k, "A", 3.6, .4, "metal", (.86, .28, .20))
    escombros(k, lx - 2.6, d / 2 + .6, 1.6, 14, "medianera", LA); escombros(k, lx + 3.2, d / 2 - .6, 1.6, 14, "medianera", LA)
    with k.en(x0 - 3.5, 0, z0 + 6): k.cil((0, -.5, 0), (0, 24, 0), 1.75, 1.05, 12, "medianera", LA, partes=4, sol=False); k.choque(0, 0, 0, 3, 24, 3); k.caja(0, 0, 0, 4.4, 2.6, 4.4, "medianera", LA); [pinta(k, "HILATURAS", 1.5, 9.5, 1.47 * np.sin(q), 14.5, 1.47 * np.cos(q), q) for q in (0.3, pi + .3)]
    for i in range(3):          # telares con su tela puesta
        for j in range(3):
            x, z = x0 + 7 + i * 13, z0 + 9 + j * 11
            with k.en(x, 0, z, k.r.normal(0, .05)):
                for s in (-1, 1): k.caja(s * 1.6, 0, 0, .18, 1.7, 2.2, "metal", (.26, .38, .34), paso=3)
                k.caja(0, .7, 0, 3.0, .12, 1.8, "metal", (.3, .42, .38), paso=3); k.cil((-1.5, .5, 1.0), (1.5, .5, 1.0), .28, n=9, capa="lona", tin=[(.85, .35, .3), (.35, .5, .7), (.9, .8, .5)][k.r.integers(3)]); k.cil((-1.5, 1.5, -.7), (1.5, 1.5, -.7), .2, n=8, capa="lona", tin=(1, 1, .95)); k.rect((-1.45, 1.5, -.5), (2.9, 0, 0), (0, -.7, 1.3), "lona", (1, 1, .95), dos=True, paso=3)
    for i in range(6): a, b = x1 - 3.0, z0 + 4 + i * 1.5; k.cil((a, 0, b), (a, 1.1, b), .55, n=10, capa="lona", tin=[(.8, .3, .25), (.3, .45, .65), (.9, .75, .4), (.95, .93, .88)][i % 4], sol=True)
    k.banco(x1 - 2.2, z1 - 6, 3, -pi / 2, 3); k.mete(x0 + 2.5, .05, z0 + 3, 1); k.mete(x1 - 5, .05, z0 + 3, 1); k.mete(0, .85, z0 + 20, 0); k.mete(13, .85, z0 + 9, 5); taquilla(k, x0 + 4, z1 - 1.0, 6, pi, botin=2); k.nota(x0 + .3 + .02, 1.5, z1 - 6, pi / 2); pecio(k, x1 - 4, d / 2 - 8, 1.2); k.pale(x0 + 6, d / 2 - 9); k.pale(x0 + 6.1, d / 2 - 9, .14); trastos(k, x0 + 1, z0 + 1, x1 - 1, z1 - 1, 55); zona(k, 0, (z0 + z1) / 2, 17, 7); zona(k, 8, d / 2 - 9, 9, 3)


def hiper(k, w, d):
    """El hipermercado: el tótem de la entrada se vino abajo. Por delante está tapiado; se entra por el muelle de atrás"""
    H = 9.0; x0, x1, z0, z1 = -w / 2 + 2, w / 2 - 2, -d / 2 + 9, d / 2 - 3; L_ = x1 - x0; D = z1 - z0
    with paso(k, 3.0):
        cuarto(k, x0, z0, x1, z1, H, .4, "chapa", "pared", (.93, .91, .85), (.9, .9, .86), f=[(L_ / 2 - 8, L_ / 2 + 8, 0, 3.6)], t=[(8, 12, 1.1, 4.6), (22, 23.3, 0, 2.3)]); k.losa(x0, z0, x1, z1, H + .3, .3, "cemento", (.7, .66, .6), paso=6, capaA="chapa", tinA=(.7, .72, .72)); suelo_c(k, x0 + .3, z0 + .3, x1 - .3, z1 - .3, "acera", (1.3, 1.3, 1.26))
        for lado, l in ((0, L_), (1, D), (3, D)):
            with k.en((x0 + x1) / 2, H - 1.6, (z0 + z1) / 2, [0, pi / 2, 0, -pi / 2][lado]): k.rect((-l / 2, 0, (D if lado % 2 == 0 else L_) / 2 + .03), (l, 0, 0), (0, 1.3, 0), "metal", ROJO, paso=5)
        k.caja(0, 3.6, z1 + 2.2, 20, .5, 4.6, "metal", (.85, .85, .82), paso=4); [poste(k, s * 9, z1 + 4, 3.6, .16) for s in (-1, 1)]
    for i in range(8):          # el frente, tapiado con carros y palés
        k.caja(-7 + i * 2, 0, z1 - .2, 2.02, k.r.uniform(2.9, 3.6), .18, "tabla" if i % 3 else "chapa_ox", [c * k.r.uniform(.8, 1.05) for c in (.8, .68, .54)], paso=3)
    pinta(k, "VACÍO" if "VACÍO" in PINTADAS else "NO ABRIR", 6, 1.4, 0, 2.0, z1 - .08, tuerce=.04)
    with k.en(0, H + .3, z1 - .3): rotulo(k, "HIPER", 3.2, .5, tin=(.95, .78, .25), ladea={3: .22}, patas=.5)
    with k.en(w / 2 - 10, 0, d / 2 + 15, .5):          # tótem caído en el aparcamiento
        with k.en(0, .7, 0, R=np.array([[0, -1, 0], [.99, 0, .12], [-.12, 0, .99]]).T):
            k.caja(0, 0, 0, .5, 11, .5, "metal", (.7, .7, .7), sol=False, paso=4); k.caja(0, 8.5, 0, 4.2, 4.2, .6, "metal", (.95, .78, .25), sol=False, paso=3)
            with k.en(0, 9.1, .34): letra(k, "H", 2.9, .15, "metal", ROJO)
        k.choque(-5, 0, 0, 11, 1.1, 1.0); k.choque(-10.5, 0, 0, 4.4, 1.0, 4.4)
    for i in range(7): gondola(k, x0 + 9 + i * 6.3, z0 + 15, 15, pi / 2 + (0 if i not in (2, 5) else .09), .62 if i % 2 else .34, 2)
    for i in (1, 4): gondola(k, x0 + 11 + i * 6.3, z1 - 8.4, 5.5, k.r.uniform(-.6, .6), .3, 1)
    for i in range(6):
        with k.en(x0 + 14 + i * 4.6, 0, z1 - 4.6): k.caja(0, 0, 0, .9, .85, 2.6, "metal", (.8, .8, .76), paso=3); k.caja(-.1, .85, .7, .4, .35, .4, "metal", (.2, .2, .22), sol=False, paso=3); k.caja(0, .86, -.5, .6, .02, 1.4, "goma", (.5, .5, .5), sol=False, paso=3)
    for i in range(9): k.nevera(x1 - .8, z0 + 4 + i * 1.3, -pi / 2) if i % 4 != 2 else None
    for i in range(3): k.lampara(x0 + 12 + i * 17, H - 2, (z0 + z1) / 2, 1.3, "tubo")
    for x in (-12, 8):
        for z in (z0 + 8, z1 - 12): poste(k, x, z, H, .2, tin=(.8, .8, .78))
    # el muelle de carga: plataforma con rampa de cajas y la tapia de atrás con una tabla suelta
    tapia(k, w, 16, 2.6, "bloques", (.86, .82, .76), f=[(0, w)], dr=[(0, .2)], t=[(w * .30, w * .30 + 1.3)]) if False else None
    with k.en(0, 0, -d / 2 + 4): k.muro(w / 2, -4, -w / 2, -4, 2.7, .25, "bloques", None, (.86, .82, .76), huecos=[(w * .22, w * .22 + 1.2, 0, 1.7), (w * .7, w * .7 + 5, 0, 2.7)]); k.muro(w / 2 - .1, 5, w / 2 - .1, -4, 2.7, .25, "bloques", None, (.86, .82, .76)); k.muro(-w / 2 + .1, -4, -w / 2 + .1, 5, 2.7, .25, "bloques", None, (.86, .82, .76)); k.caja(w / 2 - w * .7 - 2.5, 0, -4, 5, 2.4, .12, "chapa_ox", (.6, .58, .54), paso=3)
    k.caja(x1 - 10, 0, z0 - 1.5, 7, 1.1, 3, "cemento", (.8, .78, .72), paso=3); k.caja(x1 - 15, 0, z0 - 1.5, 1.6, .55, 1.6, "tabla", (.8, .68, .54), paso=3); k.rect((x1 - 12, 1.1, z0 - .02), (4, 0, 0), (0, 3.5, 0), "chapa", (.7, .7, .7)) if False else None; k.caja(x1 - 10.6, 0, z0 + 1.4, 3.6, .55, 1.3, "tabla", (.8, .68, .54), paso=3)
    k.mete(x1 - 8, 1.12, z0 - 1, 1); k.mete(x0 + 4, .05, z0 + 3, 2); k.mete(x0 + 3, .05, z1 - 3, 1); k.mete(x1 - 4, .05, z1 - 3, 1); k.nota(x0 + 22 + 1.4, 1.5, z0 + .23, 0) if False else None; trastos(k, x0 + 2, z0 + 2, x1 - 2, z1 - 2, 90); zona(k, 0, z0 + 15, 18, 9); zona(k, 0, d / 2 + 14, 16, 4)


def aparcamiento(k, w, d):
    for i in range(3):
        for j in range(12):
            if k.r.random() < .34: pecio(k, -w / 2 + 5 + j * (w - 10) / 11, -d / 2 + 8 + i * 15, k.r.choice([0, pi]) + k.r.normal(0, .12))
    for i in range(3):
        for j in range(13): k.rect((-w / 2 + 2 + j * (w - 10) / 11, .05, -d / 2 + 11 + i * 15), (.12, 0, 0), (0, 0, -5.5), "yeso", (1.2, 1.2, 1.15), paso=7)
    for x, z in ((-20, 0), (20, 0), (0, -16)): farola(k, x, z, 0, 9); farola(k, x, z + .01, pi, 9)
    for _ in range(7): carrito(k, k.r.uniform(-.4, .4) * w, k.r.uniform(-.4, .4) * d, k.r.uniform(0, 6), k.r.random() < .5)
    with k.en(-w / 2 + 6, 0, -d / 2 + 4): [k.tubo([(s * 1.2, 0, -2), (s * 1.2, 1, -2), (s * 1.2, 1, 2), (s * 1.2, 0, 2)], .03, 5) for s in (-1, 1)]


def carrito(k, x, z, a, tumba=False):
    with k.en(x, .28 if tumba else 0, z, a, giro(a) @ np.array([[0, -1, 0], [1, 0, 0], [0, 0, 1.0]]) if tumba else None):
        for y in (.45, .7, .95): k.tubo([(-.28, y, -.4), (.28, y, -.4), (.25, y, .45), (-.25, y, .45), (-.28, y, -.4)], .012, 3, tin=(.7, .7, .72))
        for p in ((-.28, -.4), (.28, -.4), (.25, .45), (-.25, .45), (0, .45), (0, -.4)): k.cil((p[0], .45, p[1]), (p[0], .95, p[1]), .01, n=3, tin=(.7, .7, .72), tapas=(False, False))
        k.rect((-.28, .45, .45), (.56, 0, 0), (0, 0, -.85), "metal", (.6, .6, .62), dos=True, paso=3); k.cil((-.3, 1.02, -.5), (.3, 1.02, -.5), .02, n=5, tin=ROJO)
        for p in ((-.22, -.35), (.22, -.35), (.2, .4), (-.2, .4)): k.cil((p[0], .1, p[1]), (p[0], .45, p[1]), .012, n=3, tin=(.5, .5, .5), tapas=(False, False)); k.cil((p[0] - .02, .07, p[1]), (p[0] + .02, .07, p[1]), .07, n=6, capa="goma")


def gasolinera(k, w, d):
    """La gasolinera: la marquesina cedió por un lado. El poste de los precios, lo único que sigue en pie"""
    for x, z, s in ((-7, 2, 1), (7, 2, 0), (-7, -4, 1), (7, -4, 0)): poste(k, x, z, 5.0 if s else 2.0, .2, tin=(.8, .8, .78))
    a = np.arctan2(3.0, 14.0)
    with k.en(0, 3.55, -1, R=np.array([[np.cos(a), np.sin(a), 0], [-np.sin(a), np.cos(a), 0], [0, 0, 1.0]])): k.caja(0, 0, 0, 20, .9, 11, "metal", (.92, .91, .86), sol=False, paso=3); [k.rect((-10 * s, .15, 5.52 * s), (20 * s, 0, 0), (0, .6, 0), "metal", (.2, .55, .5), paso=5) for s in (-1, 1)]
    for i in range(5): k.choque(-8 + i * 4, 4.9 - i * .86 - .6, -1, 4, 1.1, 11)
    k.caja(-4, 0, -1, 1.4, .18, 6, "cemento", (.85, .84, .8), paso=3); k.surtidor(-4, .9, pi / 2, (.2, .5, .46)); k.surtidor(-4, -2.9, pi / 2, (.2, .5, .46))
    with k.en(0, 0, -d / 2 + 5): cuarto(k, -8, -4, 8, 4, 3.4, .25, "yeso", "pared", (.9, .9, .85), None, f=[(2, 7, .5, 2.7), (8.2, 9.5, 0, 2.3), (10.5, 15, .5, 2.7)], t=[(2, 3.1, 0, 2.2)]); k.losa(-8.3, -4.3, 8.3, 4.5, 3.6, .2, "cemento", (.75, .72, .66), paso=3); suelo_c(k, -7.8, -3.8, 7.8, 3.8); gondola(k, -3.5, -.2, 4, .2, .4, 2); gondola(k, 3, -.6, 4, -.1, .2, 1); k.mesa(5.6, 2.2, 2.4, 1.0, .7, botin=1); k.nevera(-7.3, -2, pi / 2); k.nevera(-7.3, -1, pi / 2); k.mete(6.8, .05, -3, 1)
    with k.en(w / 2 - 4, 0, d / 2 - 4, .2):          # los precios, con un cero de más en todo
        for s in (-1, 1): poste(k, s * 1.1, 0, 8.4, .11, tin=(.7, .7, .7))
        k.caja(0, 4.2, 0, 2.9, 4.2, .35, "metal", (.2, .55, .5), sol=False, paso=3)
        for i, t in enumerate(("999", "999", "---")):
            for s in (1, -1):
                with k.en(0, 7.2 - i * 1.25, .2 * s, 0 if s > 0 else pi): rotulo(k, t, .75, .06, tin=(1.3, 1.2, .9) if i < 2 else ROJO)
    for i in range(3): k.barril(-w / 2 + 3 + i * .7, -d / 2 + 4 + (i % 2) * .6)
    k.mete(-w / 2 + 4, .05, -d / 2 + 6, 3); pecio(k, 4, 1.5, 2.6); zona(k, 0, 0, 12, 4)


def neumaticos(k, w, d):
    """Taller de ruedas: una rueda de tres metros en el tejado, y otra que se bajó"""
    cuarto(k, -9, -8, 9, 3, 5, .25, "chapa", "pared", (.9, .7, .3), (.8, .8, .76), f=[(1.5, 5.5, 0, 3.6), (7, 11, 0, 3.6), (12.5, 16.5, 0, 3.6)]); k.losa(-9.2, -8.2, 9.2, 3.2, 5.2, .2, "chapa_ox", (.7, .68, .64), paso=3); suelo_c(k, -8.8, -7.8, 8.8, 2.8, "cemento", (.75, .72, .68)); k.caja(-5.5, 1.3, 2.9, 4, 2.3, .08, "chapa", (.8, .8, .78), paso=3); k.caja(5.5, 0, 2.9, 4, 3.6, .08, "chapa", (.8, .8, .78), paso=3)
    k.aro((3, 7.2, 1), (.3, 0, 1), 1.5, .55, 18, 8, ancho=1.3); k.cil((3, 7.2, .7), (3, 7.2, 1.3), 1.0, n=14, tin=(.8, .8, .78)); k.caja(3, 5.2, 1, .5, .6, .5, "metal", (.4, .4, .4), sol=False)
    with k.en(-5, 0, d / 2 - 3, .7): k.aro((0, .55, 0), (0, 1, .12), 1.5, .5, 18, 8, ancho=1.2); k.choque(0, 0, 0, 3.6, .9, 3.6)
    for i in range(7): k.pila(-8 + i * 1.1 + (i > 3) * 6, -7 + (i % 2) * .8, int(k.r.integers(3, 7)))
    k.banco(7.5, -4, 3, -pi / 2, 3); k.mete(0, .05, -6, 1); k.mete(-3, .05, -5, 1); k.rueda(1, 0, a=1); k.rueda(2.4, -1, a=1); zona(k, 0, -2, 9, 3)


def cemento(k, w, d):
    """La cementera: cuatro silos, la torre y la cinta. Se ve desde media ciudad"""
    G = (.86, .84, .80); tapia(k, w, d, 2.6, "bloques", (.88, .85, .8), f=[(w / 2 - 6, w / 2 + 6)], i=[(20, 21.4)], rotos={1: (26, 1.5, .1)}); k.caja(0, 0, d / 2, 11.6, 2.5, .15, "chapa_ox", (.5, .5, .48), paso=3); [k.caja(s * 6.4, 0, d / 2, .8, 3.4, .8, "cemento", G) for s in (-1, 1)]; autobus(k, 3, d / 2 - 3.5, pi / 2 + .12, (.45, .5, .55))
    with paso(k, 3):
        for i in range(4):
            x, z = -18 + (i % 2) * 11, -24 + (i // 2) * 11; k.cil((x, 4, z), (x, 25, z), 5.0, n=16, capa="hormigon", tin=G, partes=4); k.cil((x, .8, z), (x, 4, z), 1.0, 5.0, 16, "hormigon", [c * .8 for c in G], tapas=(False, False)); [k.cil((x + 4.4 * np.sin(q), 0, z + 4.4 * np.cos(q)), (x + 4.4 * np.sin(q), 5, z + 4.4 * np.cos(q)), .35, n=6, capa="hormigon", tin=G, sol=True) for q in np.arange(.78, 6.3, 1.571)]; k.choque(x, 4, z, 8.6, 21, 8.6); k.choque(x, 0, z, 2, 4, 2)
        k.losa(-24, -30, -1, -7, 25.4, .4, "cemento", G, paso=5); k.choque(-12.5, 25, -18, 23, .4, 23); cuarto(k, -20, -26, -6, -12, 4, .25, "chapa", None, (.75, .78, .78), f=[(6, 8, 0, 2.3)], y=0) if False else k.caja(-13, 25.4, -20, 12, 5, 10, "chapa", (.75, .78, .78), paso=3)
    with k.en(3.2, 0, -12): zigzag(k, 0, 0, 0, 7, 3.63, .95); [poste(k, sx * 1.1, z, 25.4, .09, "metal", (.45, .43, .40), 5) for sx in (-1, 1) for z in (-1, 3.2)]; k.losa(-4.3, -1, -.95, .2, 25.41, .08, "metal", (.45, .43, .4)); valla(k, (-4.2, .2), (-.95, .2), 25.41)
    for s, (a, b) in enumerate((((-24, -7), (-1, -7)), ((-24, -30), (-24, -7)), ((-1, -30), (-1, -13)))): valla(k, a, b, 25.4)
    viga(k, (20, 1.2, 6), (-6, 24, -18), 1.3, "chapa_ox", (.8, .7, .5)); [viga(k, (x, 0, z), (x, y, z), .3, "metal", (.5, .46, .36)) for x, y, z in ((8, 11.5, -5), (14, 6.2, .5))]
    for x, z, r_, h in ((22, 8, 7, 3.6), (30, -6, 5, 2.6), (24, -16, 6, 3.0)): k.cil((x, -.3, z), (x, h, z), r_, .3, 14, "cemento", (1.0, .95, .85), tapas=(False, False), partes=2); k.choque(x, 0, z, r_, h * .5, r_)
    with k.en(-25, 0, 20, .4):          # el hormigón fraguó dentro
        k.caja(0, .6, 0, 2.4, .5, 8, "metal", (.3, .3, .3), paso=3); k.caja(0, .7, 3.2, 2.4, 2.2, 1.9, "metal", (.85, .5, .2), paso=3); k.cil((0, 2.0, 1.6), (0, 2.5, -2.0), .95, 1.25, 12, "metal", (.9, .88, .82)); k.cil((0, 2.5, -2.0), (0, 2.9, -3.8), 1.25, .6, 12, "metal", ROJO); k.choque(0, .6, -1, 2.4, 2.8, 5.5); [k.aro((s * 1.05, .5, z), (1, 0, 0), .35, .16, n=10, m=5) for s in (-1, 1) for z in (3, -1, -2.4)]
    with k.en(26, 0, 24, -pi / 2): cuarto(k, -6, -4, 6, 4, 3, .25, "bloques", "pared", (.95, .9, .84), (.8, .85, .8), f=[(2, 4, 1, 2.1), (5.4, 6.6, 0, 2.2), (8, 10, 1, 2.1)]); k.losa(-6.3, -4.3, 6.3, 4.5, 3.15, .15, "chapa_ox", (.8, .78, .7)); suelo_c(k, -5.8, -3.8, 5.8, 3.8); k.mesa(-3, 1, 1.6, botin=2); k.silla(-3, 0); taquilla(k, 3, -3.5, 6, 0, botin=2); k.cama(5, 1); k.mete(-5, .05, -3, 1); k.nota(-5.85, 1.5, 0, pi / 2)
    k.mete(-10, 25.45, -10, 2); k.mete(-20, 25.45, -9, 4); k.mete(20, .05, -28, 1); k.mete(33, .05, 30, 1); zona(k, 10, 12, 18, 5); zona(k, -14, 2, 9, 3)


def naves(k, w, d):
    """Tres naves con número. En la del medio, un camión dentro; se entra por el portón que no baja del todo"""
    for i in range(3):
        x = -w / 2 + w / 6 + i * w / 3; a = w / 3 - 1; ab = i != 2
        with k.en(x, 0, 0), paso(k, 3):
            h_ = [(a / 2 - 2.6, a / 2 + 2.6, 0, [1.25, 4.6, 4.6][i])] if ab else []; cuarto(k, -a / 2, -d / 2 + 2, a / 2, d / 2 - 16, 7, .3, "chapa" if i % 2 else "medianera", "bloques", [(1, .95, .9), (.55, .68, .72), (1, .95, .9)][i], (.85, .84, .8), f=h_, t=[(3, 4.2, 0, 2.2)] if i == 1 else ()); dos_aguas(k, -a / 2, -d / 2 + 2, a / 2, d / 2 - 16, 7, 2.2, .3, "chapa_ox", (.85, .82, .76)); [hastial(k, -a / 2, a / 2, z, 7, 2.2, .3, "chapa" if i % 2 else "medianera", [(1, .95, .9), (.55, .68, .72), (1, .95, .9)][i]) for z in (-d / 2 + 2.15, d / 2 - 16.15)]
            suelo_c(k, -a / 2 + .3, -d / 2 + 2.3, a / 2 - .3, d / 2 - 16.3, "cemento", (.75, .72, .68))
            if i == 0: k.caja(0, 1.25, d / 2 - 16.1, 5.2, 3.35, .08, "chapa_ox", (.7, .6, .5), paso=3)
            if i == 2: k.caja(0, 0, d / 2 - 15.9, 5.2, 4.6, .08, "chapa_ox", (.6, .62, .6), paso=3); pinta(k, "VIVOS DENTRO", 4.4, 1.1, 0, 2.4, d / 2 - 15.84, tuerce=-.05)
            with k.en(0, 5.2, d / 2 - 15.95): letra(k, "123"[i], 1.5, .12, "metal", (.15, .15, .16))
            for q in range(3):
                if not ab: break
                z = -d / 2 + 7 + q * 9; k.estante(-a / 2 + 1.0, z, 4.5, 3, .9, 4, pi / 2, trastos=q < 2, botin=2); k.pale(a / 2 - 2, z); k.cajon(a / 2 - 2, z, .14, 1.0, .1)
                if q != 1: k.mete(a / 2 - 3.4, .05, z + 1, 1)
    with k.en(0, 0, -2): camion(k, 0, 0, 0, (.75, .3, .2))
    camion(k, w / 2 - 6, d / 2 - 6, pi / 2 + .2, (.3, .45, .6)); k.pale(-10, d / 2 - 9, a=.4); k.mete(-w / 3, .05, -d / 2 + 5, 2); zona(k, 0, d / 2 - 8, 16, 4); zona(k, 0, -4, 8, 3); [trastos(k, -w / 2 + 1 + i * w / 3, -d / 2 + 4, -w / 2 + w / 3 - 1 + i * w / 3, d / 2 - 17, 18) for i in (0, 1)]; zona(k, -w / 3, -4, 8, 3)


def camion(k, x, z, a, tin=(.75, .3, .2), caja_=True, l=8.0):
    with k.en(x, 0, z, a):
        k.caja(0, .7, 0, 2.3, .25, l, "metal", (.22, .22, .22), sol=False, paso=3); k.caja(0, .75, l / 2 - .9, 2.4, 1.9, 1.9, "metal", tin, sol=False, paso=3); k.rect((-1.1, 1.75, l / 2 + .06), (2.2, 0, 0), (0, .8, 0), "cristal", B, brillo=1, paso=3); k.caja(0, .45, l / 2 + .05, 2.4, .35, .15, "metal", (.4, .4, .4), sol=False, paso=3)
        if caja_: k.caja(0, .95, -1.1, 2.45, 2.5, l - 2.4, "lona", (.75, .72, .62), sol=False, paso=3)
        for s in (-1, 1): [k.aro((s * 1.02, .48, zz), (1, 0, 0), .34, .15, n=10, m=5) for zz in (l / 2 - .9, -l / 2 + 1.2, -l / 2 + 2.4)]
        k.choque(0, 0, 0, 2.5, 3.3 if caja_ else 2.6, l + .2)


def desguace_c(k, w, d):
    """El desguace: su tapia son coches prensados. Se entra por dentro de un autobús encajado"""
    C_ = [(.7, .3, .22), (.3, .42, .55), (.75, .7, .6), (.35, .45, .36), (.8, .6, .25)]
    def cubo(x, z, y): k.caja(x, y, z, 2.1 + k.r.uniform(-.1, .1), .95, 1.5, ["oxido", "metal"][k.r.integers(2)], C_[k.r.integers(5)], a=k.r.uniform(-.09, .09), sol=False, paso=3, caras="xXYzZ")
    for s, l in ((0, w), (1, d), (2, w), (3, d)):
        with k.en(0, 0, 0, s * pi / 2):
            q = (d if s % 2 == 0 else w) / 2
            for x in np.arange(-l / 2 + 1, l / 2, 2.15):
                if s == 0 and abs(x - 4) < 6.4: continue
                for j in range(k.r.integers(2, 5)): cubo(x, q, j * .95)
            if s == 0: k.choque(-l / 4 - .9 - .2, 0, q, l / 2 - 2.6, 2.6, 1.5); k.choque(l / 4 + 5.1, 0, q, l / 2 - 10.2, 2.6, 1.5)
            else: k.choque(0, 0, q, l, 2.6, 1.5)
    autobus(k, 4, d / 2, pi / 2, (.5, .62, .55), True)
    for x, z in ((-12, -8), (-12, -2), (10, -10), (12, 2), (-4, -14)):
        n = k.r.integers(2, 5)
        for j in range(n): k.serv.append(["pecio", *k.w([x + k.r.uniform(-.2, .2), j * 1.15, z]), k.yaw() + k.r.uniform(-.12, .12)])
        k.choque(x, 0, z, 1.8, n * 1.15, 4)
    with k.en(0, 0, 2):          # grúa con el imán
        k.caja(0, 0, 0, 3, 1.2, 3.6, "metal", (.85, .65, .2), paso=3); k.caja(-.5, 1.2, .4, 1.6, 1.8, 1.8, "metal", (.85, .65, .2), paso=3); viga(k, (.6, 1.4, 0), (.6, 12, -9), .5, "metal", (.85, .65, .2)); k.cil((.6, 12, -9), (.6, 4.2, -9), .03, n=4); k.cil((.6, 3.8, -9), (.6, 4.2, -9), 1.1, n=14, tin=(.3, .3, .3)); k.serv.append(["pecio", *k.w([.6, 2.55, -9]), .8])
    with k.en(-w / 2 + 6, 0, d / 2 - 7): k.caja(0, 0, 0, 6, 2.6, 2.4, "chapa", (.3, .5, .6)) if False else (cuarto(k, -3, -1.3, 3, 1.3, 2.6, .1, "chapa", "tabla", (.35, .5, .58), (.9, .8, .66), t=[(1, 2.1, 0, 2.1)]), k.losa(-3, -1.3, 3, 1.3, 2.7, .1, "metal", (.6, .6, .6)), k.mesa(-1.6, .5, 1.4, botin=2), k.mete(2.3, .05, .4, 4))
    k.banco(w / 2 - 3, -2, 3, -pi / 2, 3); k.mete(-8, .05, -5, 1); k.mete(7, .05, -12, 1); k.mete(9, .05, -5, 1); k.mete(-9, .05, 6, 2); zona(k, 0, -3, 13, 5)


def torre(k, w, d, num="7", nf=8):
    """Bloque alto con el número pintado de arriba abajo. Portal, escalera hasta la azotea y dos pisos abiertos"""
    hf = 2.95; h0 = 3.2; H = h0 + nf * hf; t = {"7": (1, .98, .92), "9": (.95, .98, 1), "12": (1, .93, .84)}[num]; X, Z = w / 2, d / 2; hx = (-.9, -Z + .3, 1.2, -Z + 5.6)          # hueco de la escalera, al fondo
    fachada(k, 0, w, d, h0, nf, hf, "pisos_a", t)
    for s in (1, 3): lisa(k, s, w, d, h0, H - h0, "yeso", t, 3.5)
    abiertos = (1, 4)
    fachada(k, 2, w, d, h0, nf, hf, "pisos_a", t); k.cajas.extend([])
    cuarto(k, -X, -Z, X, Z, h0, .3, "yeso", "pared", [c * .9 for c in t], f=[(1.5, 4.5, .5, 2.4), (w / 2 - .9, w / 2 + .9, 0, 2.5), (w - 4.5, w - 1.5, .5, 2.4)], t=[(w - 2.6, w - 1.4, 0, 2.2)]); suelo_c(k, -X + .3, -Z + .3, X - .3, Z - .3, "acera", (.95, .90, .80))
    for a in (-X + .15, X - .15): k.choque(a, h0, 0, .3, H - h0, d)
    for a in (-Z + .15, Z - .15): k.choque(0, h0, a, w, H - h0, .3)
    for s in range(4):          # las paredes por dentro
        L_, q = (w, d) if s % 2 == 0 else (d, w)
        with k.en(0, h0, 0, s * pi / 2): k.rect((L_ / 2 - .3, 0, q / 2 - .3), (-L_ + .6, 0, 0), (0, H - h0, 0), "pared", (.86, .86, .78), paso=3.5)
    for f in range(nf + 1):
        y = h0 + f * hf; forjado(k, -X + .3, -Z + .3, X - .3, Z - .3, y, hx if f < nf else (hx[0], hx[1], hx[2], hx[1] + 4.6), .18, "baldosa" if f < nf else "cemento"); y0 = y - (hf if f else h0) ; h = y - y0
        m = y0 + h / 2; n_ = tramo(k, -.4, hx[1] + 1.1, y0, m, .95, 0, "cemento", (.78, .76, .72), (False, False), h=.21, macizo=False); k.losa(hx[0], hx[1] + 1.1 + n_, hx[2], hx[3], m, .1, "cemento", (.78, .76, .72)) if hx[1] + 1.1 + n_ < hx[3] else None; tramo(k, .68, hx[1] + 1.1 + n_, m, y, .95, pi, "cemento", (.78, .76, .72), (False, False), h=.21, macizo=False); k.losa(hx[0], hx[1], hx[2], hx[1] + 1.1, y, .1, "cemento", (.78, .76, .72))
        if 0 < f or True:          # rellano: tabiques con puertas; cerrados menos dos plantas
            if f < nf:
                ab = f in abiertos; k.muro(-X + .3, hx[3] + 1.4, X - .3, hx[3] + 1.4, hf - .18, .12, "pared", None, (.8, .84, .74), huecos=[(2.2, 3.2, 0, 2.1), (w - 3.8, w - 2.8, 0, 2.1)], y=y)
                for xx_, hay in ((-X + 2.5, not ab), (X - 3.5, True)):
                    with k.en(xx_, y, hx[3] + 1.4): k.puerta(1.0, 2.1, (.55, .36, .24), 0 if hay else 1.9); k.choque(.5, 0, 0, 1, 2.1, .15) if hay else None
                for s in (-1, 1): k.muro(hx[1] and (-1.0 if s < 0 else 1.3), hx[1], (-1.0 if s < 0 else 1.3), hx[3], hf - .18, .1, "pared", None, (.8, .84, .74), y=y) if s < 0 else k.muro(1.3, hx[3], 1.3, hx[1], hf - .18, .1, "pared", None, (.8, .84, .74), y=y)
                if ab:          # un piso con sus cosas
                    k.muro(.1, hx[3] + 1.5, .1, Z - .3, hf - .18, .1, "pared", None, (.9, .8, .66), y=y)
                    with k.en(0, y, 0): k.cama(-X + 1.0, Z - 1.7, 0, (.6, .3, .3), 1.3); k.mesa(-2.4, Z - 2.2, 1.3, botin=2); k.silla(-2.4, Z - 3.2, tirada=True); k.estante(-X + 1.0, hx[3] + 2.8, 1.4, 1.9, .4, 4, pi / 2, botin=2); k.papel("tele", .7, .5, -1.0, .8, Z - .5, pi) if False else None; k.mete(-1.0, .05, Z - .9, 1 if f == 1 else 5)
                    zona(k, -3, Z - 3, 4, 2)
    with k.en(0, 0, 0): azotea(k, w, d, H, t, .9, trastos=False, agujero=True)
    k.caja(.15, H + 2.5, hx[1] + 2.3, 2.9, .2, 5.4, "cemento", (.75, .72, .66), paso=3); k.muro(1.6, hx[1] + 4.7, 1.6, hx[1] - .1, 2.5, .15, "pared", None, t, y=H); k.muro(-1.2, hx[1] - .1, -1.2, hx[1] + 4.7, 2.5, .15, "pared", None, t, y=H, huecos=[(.2, 1.2, 0, 2.1)])
    k.cil((X - 2.5, H + .3, Z - 3), (X - 2.5, H + 2.4, Z - 3), 1.0, n=10, tin=(.5, .55, .58), sol=True); k.mete(-X + 1.5, H + .05, Z - 1.5, 2); k.mete(X - 1.5, H + .05, -Z + 2, 0); sacos(k, -X + 3, Z - .8, 2.2) if False else None; k.cama(-X + 1.6, 0, 0) if False else None
    u = PINTADAS[num]
    for s in (1, 3):
        with k.en(0, 0, 0, pi / 2 * (1 if s == 1 else -1)): k.rect((-4.2, H - 13.5, X + .03), (8.4, 0, 0), (0, 10.5, 0), "pintadas", t, uv=(u[0] + .004, u[1] + .004, u[2] - .004, u[3] - .004), paso=3.5)
    balcones(k, w, d, h0, nf, hf, k.r, (.62, .60, .56), p=.6); k.rect((-1.6, 3.0, Z + .9), (3.2, 0, 0), (0, 0, -.9), "cemento", GRIS, dos=True); falda(k, w, d); trastos(k, -X + 1, hx[3] + 1, X - 1, Z - 1, 16); [trastos(k, -X + 1, hx[3] + 1.6, X - 1, Z - 1, 9, h0 + f * hf) for f in abiertos]; k.caja(-X + .6, .9, 3, .3, 1.0, 3.0, "metal", (.6, .62, .62), sol=False); zona(k, 0, Z + 5, 7, 2)


def obra(k, w, d):
    """Un edificio a medio hacer: se sube por dentro y desde arriba se ve toda la ciudad. La grúa lleva años parada"""
    for s in range(4):
        L_, q = (w, d) if s % 2 == 0 else (d, w)
        with k.en(0, 0, 0, s * pi / 2):
            for x in np.arange(-L_ / 2, L_ / 2 - .1, 2.5):
                if (s, int((x + L_ / 2) / 2.5)) in ((1, 3), (3, 8)): continue
                k.caja(x + 1.25, 0, q / 2, 2.48, 2.0, .06, "chapa", [(.9, .55, .2), (.9, .88, .82)][int((x + 99) / 2.5) % 2], a=k.r.uniform(-.03, .03), paso=3)
    X, Z = 11, 8.5
    for f in range(5):
        y = .1 + f * 3.3; hx = (-X + 1, -2.2, -X + 2.4, 2.6)
        if f: forjado(k, -X, -Z, X, Z, y, hx, .3, "cemento", GRIS, "cemento", (.6, .58, .54)); tramo(k, -X + 1.7, -2.0, y - 3.3, y, 1.1, 0, "cemento", GRIS, (True, False), h=.24, fondo=.31)
        else: k.losa(-X, -Z, X, Z, .1, .3, "cemento", GRIS, paso=2.5)
        if f < 4 or True:
            for x in np.linspace(-X + .4, X - .4, 4):
                for z in (-Z + .4, 0 if x > -X + 3 else 99, Z - .4):
                    if z > 50: continue
                    h = 3.0 if f < 4 else k.r.uniform(.6, 1.4); k.caja(x, y, z, .45, h, .45, "hormigon", GRIS, paso=3)
                    if f == 4: [k.cil((x + a, y + h, z + b), (x + a * 1.2, y + h + .9, z + b * 1.2), .014, n=3, capa="oxido", tapas=(False, False)) for a in (-.15, .15) for b in (-.15, .15)]
        if f in (1, 2, 3): k.muro(-2, Z - .2, 7, Z - .2, 1.1 if f == 3 else 2.9, .2, "medianera", None, B, huecos=[(3, 5, .9, 2.2)] if f < 3 else (), y=y); k.muro(X - .2, Z - 1, X - .2, -2, 2.9 if f < 3 else .9, .2, "medianera", None, B, y=y)
        if f: valla(k, (-X, -Z + .1), (X, -Z + .1), y, (.8, .6, .2)); valla(k, (-X + .1, -Z), (-X + .1, Z), y, (.8, .6, .2))
    with k.en(X + 4, 0, -Z + 1):          # grúa torre
        A = (.9, .7, .2)
        for a in (-.8, .8):
            for b in (-.8, .8): viga(k, (a, 0, b), (a, 34, b), .13, "metal", A)
        for i in range(17):
            y = i * 2; s = 1 if i % 2 else -1
            for q in range(4):
                with k.en(0, 0, 0, q * pi / 2): viga(k, (-.8 * s, y, .8), (.8 * s, y + 2, .8), .07, "metal", A)
        k.choque(0, 0, 0, 1.8, 34, 1.8); k.caja(0, 34, 0, 2, 2.2, 2, "metal", A, sol=False)
        with k.en(0, 35.6, 0, 2.5):
            for y, z in ((0, -.6), (0, .6), (1.3, 0)): viga(k, (-12, y, z), (34, y, z), .12, "metal", A)
            for i in range(23): x = -12 + i * 2; viga(k, (x, 0, -.6), (x + 1, 1.3, 0), .06, "metal", A); viga(k, (x + 2, 0, .6), (x + 1, 1.3, 0), .06, "metal", A)
            k.caja(-10, -1.6, 0, 3, 1.8, 1.4, "hormigon", GRIS, sol=False); k.cil((22, 0, 0), (22, -16, 0), .03, n=4); k.caja(22, -17.2, 0, 3.4, 1.2, 1.4, "hormigon", GRIS, sol=False)
    k.mete(8, 13.35, 5, 2); k.mete(-4, 6.75, -5, 1); k.mete(5, 3.45, -5, 0); k.mete(3, .15, -4, 1); k.mete(-6, 10.05, 5, 5); k.pale(4, 3, .1); k.pale(4, 3, .24); k.nota(6.5, 1.5, .25, 0) if False else None
    k.cil((-X - 4, .6, 6), (-X - 3, 1.6, 6), .7, .35, 10, "metal", (.9, .5, .2)); k.caja(-X - 3.6, 0, 6, .8, .7, .6, "metal", (.3, .3, .3)); zona(k, 0, 0, 9, 4); zona(k, 0, d / 2 + 5, 8, 2)


def colegio(k, w, d):
    """El colegio: la verja son lápices. Un autobús escolar la reventó por un lado, y por ahí se pasa"""
    C_ = [ROJO, (.95, .75, .2), (.3, .6, .4), (.25, .45, .7)]
    for s in range(4):
        L_, q = (w, d) if s % 2 == 0 else (d, w)
        with k.en(0, 0, 0, s * pi / 2):
            for i, x in enumerate(np.arange(-L_ / 2, L_ / 2 - .3, .62)):
                if s == 0 and -19 < x < -13.5: continue
                h = 1.9 + .12 * np.sin(i * 1.7); k.cil((x, -.2, q / 2), (x, h, q / 2), .13, n=6, capa="madera", tin=C_[i % 4], tapas=(False, False)); k.cil((x, h, q / 2), (x, h + .32, q / 2), .13, .02, 6, "madera", (1.1, .95, .75), tapas=(False, False))
            if s == 0: k.choque(-L_ / 4 - 9.5, 0, q / 2, L_ / 2 - 19, 2.1, .3); k.choque(L_ / 4 - 6.7, 0, q / 2, L_ / 2 + 13.4, 2.1, .3)
            else: k.choque(0, 0, q / 2, L_, 2.1, .3)
    autobus(k, -15.6, d / 2 - .5, .28, (.95, .72, .18), True); x0, x1, z0, z1 = -w / 2 + 6, w / 2 - 6, -d / 2 + 5, -d / 2 + 22; h = 3.3; L_ = x1 - x0
    with paso(k, 2.2):
        ve = lambda y: [(a, a + 2.4, y + 1.0, y + 2.5) for a in np.arange(1.2, L_ - 3, 3.4)]; f0 = [q for q in ve(0) if not L_ / 2 - 3.6 < q[0] + 1.2 < L_ / 2 + 3.6] + [(L_ / 2 - 1.2, L_ / 2 + 1.2, 0, 2.5)]; cuarto(k, x0, z0, x1, z1, 2 * h, .3, "medianera", "pared", B, (.86, .9, .8), f=f0 + ve(h), t=ve(h)[::2] + [(4, 5.2, 0, 2.2)], i=[(7, 8.3, 0, 2.3)])
        for q in f0[:-1] + ve(h):
            if k.r.random() < .8 or q[2] > h: k.rect((x0 + q[0], q[2], z1 - .15), (2.4, 0, 0), (0, 1.5, 0), "cristal", B, dos=True, paso=3); k.choque(x0 + q[0] + 1.2, q[2], z1 - .15, 2.4, 1.5, .1)
        suelo_c(k, x0 + .3, z0 + .3, x1 - .3, z1 - .3, "acera", (1.05, .98, .82)); hx = (x1 - 5.2, z1 - 4.2, x1 - .4, z1 - 2.9); forjado(k, x0 + .3, z0 + .3, x1 - .3, z1 - .3, h, hx, .2); tramo(k, hx[0] + .1, z1 - 3.55, 0, h, 1.2, pi / 2, "cemento", GRIS, (False, True), h=.235, fondo=.3); k.losa(x0 - .3, z0 - .3, x1 + .3, z1 + .3, 2 * h + .2, .2, "teja", B, paso=5)
        for y in (0, h):
            k.muro(x0 + .3, z1 - 5, x1 - 6.5, z1 - 5, h - .2, .15, "pared", None, (.86, .9, .8), y=y, huecos=[(a, a + 1.1, 0, 2.2) for a in (2, 11.5, 21, 30) if a < x1 - x0 - 9])
            for a in (x0 + 9.5, x0 + 19, x0 + 28.5): k.muro(a, z1 - 5.1, a, z0 + .3, h - .2, .15, "pared", None, (.9, .84, .7), y=y)
    for y in (0, h):
        for i in range(4):
            x = x0 + 4.9 + i * 9.5
            if x > x1 - 4: continue
            with k.en(x, y, z0 + 5.5):
                k.rect((2.6, 1.0, -5.16), (-5.2, 0, 0), (0, 1.3, 0), "metal", (.16, .32, .25), dos=True, paso=3) if False else k.rect((-2.6, 1.0, -5.16), (5.2, 0, 0), (0, 1.3, 0), "metal", (.16, .32, .25), paso=3)
                for a in range(3):
                    for b in range(3):
                        if k.r.random() < .7: k.mesa(-2.6 + a * 2.5 + k.r.uniform(-.2, .2), -2.4 + b * 1.9, 1.1, .7, .55, k.r.normal(0, .2)); k.silla(-2.6 + a * 2.5, -1.7 + b * 1.9, pi, tirada=k.r.random() < .4)
                k.mete(k.r.uniform(-3, 3), .05, 3.2, 0); k.mete(-3.8, .05, -4.4, [0, 1, 0, 5][i]) if y or i % 2 else None
    k.mete(x1 - 2, h + .05, z0 + 2, 2)
    for i in range(8): u = .7 * (i % 2 - .5) if i not in (0, 3, 6) else 0; k.rect((6 + u - .33, .06, 6 + i * .72), (.66, 0, 0), (0, 0, -.66), "yeso", [c * 1.3 for c in C_[i % 4]], paso=3)
    for s in (-1, 1):
        with k.en(w / 2 - 13 + s * 7.0, 0, 8, pi / 2 * -s): k.cil((0, 0, 0), (0, 3.1, 0), .08, n=6, sol=True); k.rect((-.9, 2.7, .3), (1.8, 0, 0), (0, 1.1, 0), "tabla", (1.1, 1.05, .95), dos=True); k.aro((0, 3.0, .6), (0, 1, 0), .24, .015, 10, 4, "metal", ROJO)
    with k.en(0, 2 * h + .2, z1): k.caja(0, 0, -1, 4.4, 2.6, 2, "medianera", B, sol=False, paso=3); k.papel("reloj", 1.9, 1.9, 0, 1.3, .03)
    k.nota(x1 - 5.8, 1.5, z1 - .33, pi); trastos(k, x0 + 1, z0 + 1, x1 - 1, z1 - 1, 42); trastos(k, x0 + 1, z0 + 1, x1 - 7, z1 - 1, 36, h); zona(k, 0, 3, 14, 6); zona(k, -4, -d / 2 + 13, 12, 5)


def cine(k, w, d):
    """El cine: marquesina con la película a medias y dos bobinas en la fachada"""
    X, Z = w / 2 - .3, d / 2 - 3; H = 11; T = (.72, .24, .22)
    with paso(k, 2.6): cuarto(k, -X, -d / 2 + .5, X, Z, H, .35, "yeso", "pared", (.95, .86, .7), (.42, .16, .16), f=[(X - 6.5, X - 4.5, 0, 2.4), (X - 1.1, X + 1.1, 0, 2.5), (X + 4.5, X + 6.5, 0, 2.4)], i=[(3, 4.2, 0, 2.2)]); k.losa(-X, -d / 2 + .5, X, Z, H + .2, .2, "cemento", GRIS, paso=5); suelo_c(k, -X + .3, -d / 2 + .8, X - .3, Z - .3, "lona", (.6, .2, .2))
    k.caja(0, 3.0, Z + 1.7, w - 4, 1.9, 3.4, "metal", (.92, .9, .82), sol=True, paso=2.6)
    for i in range(22): k.bola((-w / 2 + 2.6 + i * (w - 5.2) / 21, 2.98, Z + 3.3), .07, "metal", (1.2, .9, .4), 5, 4)
    with k.en(0, 4.0, Z + 3.45): rotulo(k, "HOY", .55, .05, tin=(.12, .12, .12), falta=())
    with k.en(0, 3.2, Z + 3.45): rotulo(k, "EL FIN DEL MUNDO", .68, .05, tin=(.75, .12, .1), falta=(4, 9, 12), ladea={14: .5})
    for s in (-1, 1):
        with k.en(s * 5.8, 7.9, Z + .25):
            k.cil((0, 0, -.1), (0, 0, .15), 2.2, n=20, tin=(.3, .3, .32)); k.cil((0, 0, .15), (0, 0, .2), .3, n=10, tin=(.8, .8, .8)); [k.cil((1.3 * np.sin(q), 1.3 * np.cos(q), .15), (1.3 * np.sin(q), 1.3 * np.cos(q), .17), .5, n=10, capa="goma", tin=(.15, .15, .15)) for q in np.arange(0, 6.2, 1.2566)]
    for i in range(7): a = -3.6 + i * 1.2; k.caja(a, 6.3 + .5 * np.sin(i * .9), Z + .22, 1.1, .8, .05, "goma", (.3, .3, .3), sol=False, a=0)
    k.muro(-X + .3, Z - 6, X - .3, Z - 6, H - .2, .2, "pared", None, (.5, .18, .18), huecos=[(3, 4.6, 0, 2.3), (w - 5.6, w - 4, 0, 2.3)]); k.caja(0, 0, Z - 2.6, 5, 1.05, .8, "madera", (.8, .5, .35)); k.mete(-1, 1.06, Z - 2.6, 0); k.mete(1.2, 1.06, Z - 2.6, 0); k.papel("cartel1", 1.0, 2, -5, 1.6, Z - 5.88); k.papel("cartel2", 1.0, 2, 5, 1.6, Z - 5.88)
    zp = -d / 2 + .9; k.rect((-7, 2.0, zp + .1), (14, 0, 0), (0, 6, 0), "lona", (1.5, 1.5, 1.45), paso=3); k.caja(0, 0, zp + 1.2, 16, .8, 2.4, "tabla", (.6, .4, .3)); k.caja(-9, 0, zp + 1.2, 1.2, .4, 1.2, "tabla", (.6, .4, .3))
    for i in range(7):
        z = zp + 6 + i * 1.75
        for s in (-1, 1): k.caja(s * 4.6, 0, z, 6.6, .45, .5, "lona", T, paso=3); k.caja(s * 4.6, .45, z + .3, 6.6, .6, .12, "lona", T, paso=3)
    k.mete(3, .05, zp + 7, 0); k.mete(-4, .05, zp + 11, 5); k.mete(5, .85, zp + 1.5, 2); k.mete(-6, .85, zp + 1.5, 1); trastos(k, -X + 1, zp + 3, X - 1, Z - 1, 40); zona(k, 0, zp + 11, 9, 7); zona(k, 0, Z + 7, 8, 3)


def comisaria(k, w, d):
    """Sacos, coches patrulla y dos faroles azules"""
    X, Z = w / 2 - 1, d / 2 - 7; h = 3.3; P = (.86, .88, .9)
    with paso(k, 2.0):
        ve = lambda y, l: [(a, a + 1.2, y + 1.2, y + 2.3) for a in np.arange(1.5, l - 2, 3.0)]; L_ = 2 * X; cuarto(k, -X, -d / 2 + 1, X, Z, 2 * h, .35, "yeso", "pared", P, (.8, .84, .84), f=[q for q in ve(0, L_) if abs(q[0] + .6 - X) > 2.4] + [(X - 1, X + 1, 0, 2.5)] + ve(h, L_), zocalo=(1.1, AZUL)); k.losa(-X, -d / 2 + 1, X, Z, 2 * h + .2, .2, "cemento", GRIS, paso=4); suelo_c(k, -X + .3, -d / 2 + 1.3, X - .3, Z - .3, "acera", (.80, .84, .88))
        hx = (X - 2, -d / 2 + 2.0, X - .7, -d / 2 + 6.6); forjado(k, -X + .35, -d / 2 + 1.35, X - .35, Z - .35, h, hx); tramo(k, X - 1.35, -d / 2 + 2.2, 0, h, 1.2, 0, "cemento", GRIS, (True, False), h=.235, fondo=.3)
        k.muro(-X + .35, -2, X - 3.2, -2, h - .2, .15, "pared", None, P, huecos=[(8.5, 9.7, 0, 2.2)])
    for s in (-1, 1):
        with k.en(s * 2.0, 2.9, Z + .5): k.cil((0, 0, -.5), (0, 0, 0), .04, n=5, tin=(.2, .2, .2)); k.bola((0, -.25, 0), .28, "cristal", (.3, .7, 2.4), 9, 7, emite=.55); k.caja(0, .0, 0, .3, .08, .3, "metal", (.15, .15, .15), sol=False)
    for s in (-1, 1): sacos(k, s * 3.4, Z + 3.2, 5)
    for i in range(3):          # calabozos
        x = -X + 1.9 + i * 2.9; k.muro(x + 1.4, -2.1, x + 1.4, -d / 2 + 1.3, h - .2, .15, "cemento", None, GRIS); k.cama(x - .7, -d / 2 + 2.6)
        for q in np.arange(-1.3, 1.35, .16):
            if i == 1 and .2 < q < 1.2: continue
            k.cil((x + q, 0, -5.2), (x + q, h - .2, -5.2), .018, n=4, tin=(.2, .2, .22), tapas=(False, False))
        k.choque(x - (.55 if i == 1 else 0), 0, -5.2, 1.6 if i == 1 else 2.8, h, .1)
    k.caja(0, 0, 2.2, 6, 1.1, .8, "madera", (.7, .5, .36)); k.mete(-1.5, 1.12, 2.2, 0); k.papel("mapa", 1.4, 2.0, -6, 1.7, -1.9); k.nota(4, 1.6, -1.88)
    with k.en(0, h, 0):          # arriba, la armería detrás de su reja
        k.muro(-X + .35, -1, -1, -1, h - .2, .15, "cemento", None, GRIS, huecos=[(6.5, 7.6, 0, 2.1)]); taquilla(k, -X + 4, -d / 2 + 1.8, 9, 0, (.3, .36, .34), 0); k.mesa(-X + 3, -4, 2, botin=0); k.mete(-X + 2.6, .8, -4, 4); k.mete(-X + 3.5, .8, -4, 5); k.mete(-X + 8, .05, -d / 2 + 2.6, 5); k.mesa(3, 2, 1.6, botin=1); k.mesa(-3, 3, 1.6, botin=1); k.silla(3, 1)
    pecio(k, -7, d / 2 - 2.5, 1.9); pecio(k, 6.5, d / 2 - 2, 1.2); k.mete(X - 3, .05, -6, 1); trastos(k, -X + 1, -1.5, X - 1, Z - 1, 22); trastos(k, -X + 1, -1, X - 3, Z - 1, 20, h); k.mesa(-5.5, 3.5, 1.6); k.mesa(6.5, 4, 1.6); k.estante(-X + 1, 3, 2.4, botin=0, a=pi / 2); zona(k, 0, 0, 9, 5); zona(k, 0, h and -5, 7, 2)


def mercado(k, w, d):
    """Mercado de hierro: un pez enorme en el tejado y los puestos como los dejaron"""
    V_ = (.30, .44, .38); X, Z = w / 2 - .5, d / 2 - .5
    for x in np.linspace(-X, X, 7):
        for z in (-Z, 0, Z): poste(k, x, z, 5.2, .12, tin=V_)
    with paso(k, 2.6):
        for s in range(4):
            L_, q = (2 * X, 2 * Z) if s % 2 == 0 else (2 * Z, 2 * X)
            with k.en(0, 0, 0, s * pi / 2):
                k.muro(-L_ / 2, q / 2, L_ / 2, q / 2, 1.3, .25, "medianera", None, B, huecos=[(L_ / 2 - 1.6, L_ / 2 + 1.6, 0, 1.3)] if s in (0, 2) else []); k.rect((-L_ / 2, 3.4, q / 2), (L_, 0, 0), (0, 1.8, 0), "cristal", (.9, 1.1, 1), dos=True)
                for x in np.arange(-L_ / 2 + .5, L_ / 2, .5): abs(x) > 1.7 and k.cil((x, 1.3, q / 2), (x, 3.4, q / 2), .02, n=3, tin=V_, tapas=(False, False))
                if s in (0, 2): k.choque(-L_ / 4 - .8, 1.3, q / 2, L_ / 2 - 1.6, 2.1, .1); k.choque(L_ / 4 + .8, 1.3, q / 2, L_ / 2 - 1.6, 2.1, .1)
                else: k.choque(0, 1.3, q / 2, L_, 2.1, .1)
    dos_aguas(k, -X, -Z, X, Z, 5.2, 3.4, .8, "chapa_ox", (.8, .84, .78), eje="x"); k.caja(0, 8.2, 0, 2 * X - 4, 1.4, 3, "oficina", B, sol=False, paso=5)
    with k.en(-X + 5, 9.3, 0, .5):          # el pez
        A = (.45, .68, .85); k.bola((0, 1.3, 0), (2.9, 1.25, .8), "metal", A, 14, 9, brillo=.4); k.bola((2.0, 1.7, .55), .22, "metal", (1, 1, 1), 8, 6); k.bola((2.0, 1.7, -.55), .22, "metal", (1, 1, 1), 8, 6); k.bola((2.1, 1.72, .73), .09, "goma", (.1, .1, .1), 6, 5); k.cil((-.8, -1, 0), (-.8, .5, 0), .14, n=6); k.cil((.9, -1, 0), (.9, .5, 0), .14, n=6)
        for s in (-1, 1): P = [(-2.5, 1.3, 0), (-4.3, 1.3 + s * 1.5, .0), (-3.7, 1.3, 0)]; [k.pon(P, np.tile([0, 0, q], (3, 1)), [[v[0], v[1]] for v in P], [(0, 1, 2)], "metal", A) for q in (1, -1)]
        P = [(-.9, 2.4, 0), (-.5, 3.5, 0), (1.1, 2.3, 0)]; [k.pon(P, np.tile([0, 0, q], (3, 1)), [[v[0], v[1]] for v in P], [(0, 1, 2)], "metal", [c * .8 for c in A]) for q in (1, -1)]
    for i in range(5):
        for j in (-1, 1):
            x, z = -X + 4.5 + i * 6, j * 5.6
            with k.en(x, 0, z, 0 if j < 0 else pi):
                k.caja(0, 0, .6, 3.8, .95, 1.1, "baldosa" if i % 2 else "tabla", (1.1, 1.15, 1.15) if i % 2 else (.8, .6, .45), paso=3); toldo(k, 0, 2.7, .3, 4.0, 1.5, [(.9, .35, .3), (.35, .6, .5), (.95, .8, .45), (.4, .5, .7)][(i + j) % 4])
                for q in range(3): k.caja(-1.2 + q * 1.2, .95, .6, .9, .18, .6, "tabla", (.95, .8, .6), sol=False, paso=3)
                if k.r.random() < .7: k.mete(k.r.uniform(-1.4, 1.4), 1.0, .95, 0)
    k.mete(X - 2, .05, 0, 1); k.mete(-X + 2, .05, -3, 1); k.mete(X - 1.6, .05, Z - 1.5, 5); trastos(k, -X + 1, -Z + 1, X - 1, Z - 1, 50); zona(k, 0, 0, 12, 6)


def torre_reloj(k, w, d):
    """La torre del reloj, en lo alto del casco viejo: se ve desde todas partes. Parado a las diez y diez"""
    a = 3.0; H = 21; P = (.95, .88, .74)
    with paso(k, 2.4): cuarto(k, -a, -a, a, a, H, .5, "bloques", "pared", P, (.85, .8, .7), f=[(2.3, 3.7, 0, 2.5)] + [(2.6, 3.4, y, y + 1.3) for y in (6, 11, 15)], d=[(2.6, 3.4, 8, 9.3)], i=[(2.6, 3.4, 13, 14.3)])
    suelo_c(k, -a + .5, -a + .5, a - .5, a - .5); zigzag(k, 0, -.95, 0, 7, 3.0, 1.0, "madera", (.7, .5, .36)); k.losa(-a, .95, a, a, H, .25, "tabla", (.7, .55, .4)); k.losa(-a, -a, -1.02, .95, H, .25, "tabla", (.7, .55, .4)); k.losa(1.02, -a, a, .95, H, .25, "tabla", (.7, .55, .4)); k.losa(-1.02, -a, 1.02, -1.95, H, .25, "tabla", (.7, .55, .4))
    for s in range(4):
        with k.en(0, 0, 0, s * pi / 2): k.papel("reloj", 3.9, 3.9, 0, 18.3, a + .03); k.rect((-a - .25, H - .2, a + .25), (2 * a + .5, 0, 0), (0, .5, 0), "bloques", P); k.rect((-a - .25, H + .3, a + .25), (2 * a + .5, 0, 0), (0, 0, -.5), "bloques", P); k.rect((a - .25, H, a - .25), (-2 * a + .5, 0, 0), (0, .9, 0), "bloques", P); k.rect((-a - .25, H + .3, a + .05), (2 * a + .5, 0, 0), (0, .6, 0), "bloques", P); k.choque(0, H, a, 2 * a, .9, .5); k.caja(a - .2, H + .8, a - .2, .6, 3.2, .6, "bloques", P, paso=3); P4 = [(-a - .5, H + 4, a + .5), (a + .5, H + 4, a + .5), (0, H + 8.5, 0)]; k.pon(P4, np.tile([0, .6, .8], (3, 1)), [[0, 0], [2.4, 0], [1.2, -2]], [(0, 1, 2)], "teja", B); k.rect((a + .5, H + 4, a + .5), (-2 * a - 1, 0, 0), (0, 0, -a - .5), "tabla", (.5, .4, .3)) if s == 0 else None
    k.cil((0, H + 2.4, 1.6), (0, H + 3.4, 1.6), .6, .25, 12, "metal", (.7, .55, .25), brillo=.4); k.mete(-2, H + .05, 2, 2); k.mete(2, H + .05, 2, 5); k.mete(1.8, .05, 1.9, 0); k.nota(2.45, H + 1.0, 1.0, -pi / 2) if False else None; falda(k, 6, 6); zona(k, 0, a + 7, 9, 4)


def hotel(k, w, d):
    """El hotel: las letras bajan por la esquina, y una cuelga de un cable"""
    X, Z = w / 2 - .5, d / 2 - 2; nf, hf, h0 = 5, 3.0, 3.8; H = h0 + nf * hf; T = (.92, .74, .56)
    fachada(k, 0, 2 * X, 2 * Z, h0, nf, hf, "viejo", T); [fachada(k, s, 2 * X, 2 * Z, h0, nf, hf, "viejo", [c * .95 for c in T]) for s in (1, 3)]; fachada(k, 2, 2 * X, 2 * Z, h0, nf, hf, "pisos_a", T)
    with paso(k, 2.2): cuarto(k, -X, -Z, X, Z, h0, .35, "yeso", "pared", T, (.9, .8, .62), f=[(1.5, 5, .6, 2.9), (X - 1.2, X + 1.2, 0, 2.7), (2 * X - 5, 2 * X - 1.5, .6, 2.9)], t=[(3, 4.2, 0, 2.2)], zocalo=(.6, (.5, .2, .18))); suelo_c(k, -X + .3, -Z + .3, X - .3, Z - .3)
    for a in (-X + .15, X - .15): k.choque(a, h0, 0, .3, H - h0, 2 * Z)
    for a in (-Z + .15, Z - .15): k.choque(0, h0, a, 2 * X, H - h0, .3)
    hx = (X - 1.7, -Z + 1.6, X - .4, -Z + 6.6); forjado(k, -X + .3, -Z + .3, X - .3, Z - .3, h0, hx); tramo(k, X - 1.05, -Z + 1.8, 0, h0, 1.2, 0, "madera", (.6, .35, .25), (True, False), h=.24, fondo=.29); forjado(k, -X + .3, -Z + .3, X - .3, Z - .3, h0 + hf, None, .2)
    for s in range(4):
        L_, q = (2 * X, 2 * Z) if s % 2 == 0 else (2 * Z, 2 * X)
        with k.en(0, h0, 0, s * pi / 2): k.rect((L_ / 2 - .3, 0, q / 2 - .3), (-L_ + .6, 0, 0), (0, hf, 0), "pared", (.9, .8, .62), paso=2.5)
    k.muro(-X + .3, -Z + 7.2, X - .3, -Z + 7.2, hf - .2, .12, "pared", None, (.8, .6, .45), y=h0, huecos=[(a, a + 1, 0, 2.1) for a in (1.6, 7.4, 13.2, 18.6)])
    for i in range(3): k.muro(-X + 5.9 + i * 5.7, -Z + 7.3, -X + 5.9 + i * 5.7, Z - .3, hf - .2, .12, "pared", None, (.8, .6, .45), y=h0)
    with k.en(0, h0, 0):
        for i in range(4):
            x = -X + 3 + i * 5.7; k.cama(x - 1.4, Z - 1.6, 0, (.6, .2, .2), 1.3); k.mesa(x + 1.4, Z - 1, .8, botin=1 if i % 2 else 0); i == 2 and k.mete(x + 1, .05, Z - 2.5, 1); i == 0 and k.mete(x + 1, .05, Z - 2.5, 5)
    k.caja(-4, 0, -2, 4.5, 1.1, .8, "madera", (.6, .36, .26)); k.mete(-3, 1.12, -2, 0); [k.caja(-5.4 + i * .5, 1.5, -2.9, .3, .3, .1, "tabla", (.8, .6, .4), sol=False, paso=3) for i in range(6)]; k.muro(-X + .3, -3, -1, -3, h0 - .2, .12, "pared", None, (.8, .6, .45)); k.mete(6, .05, 5, 1); k.caja(6, 0, 4, 2.4, .45, .9, "lona", (.5, .2, .2)); k.caja(6, .45, 3.65, 2.4, .5, .2, "lona", (.5, .2, .2))
    azotea(k, 2 * X, 2 * Z, H, T)
    with k.en(X + .9, 0, Z - .2):          # las cinco letras, de arriba abajo
        k.cil((-.9, H - 1, 0), (.9, H - 1, 0), .06, n=5); viga(k, (-.95, h0 + 1.5, 0), (-.95, H + .5, 0), .12, "metal", (.3, .3, .3))
        for i, c in enumerate("HOTEL"):
            y = H - 3.2 - i * 2.9
            if i == 3:
                k.cil((-.6, y + 2.6, 0), (.15, y + .9, .2), .02, n=3)
                with k.en(.5, y - 1.6, .2, R=giro(.5) @ np.array([[np.cos(.9), -np.sin(.9), 0], [np.sin(.9), np.cos(.9), 0], [0, 0, 1.0]])): letra(k, c, 2.3, .3, "metal", (.95, .35, .25))
                continue
            with k.en(.1, y, 0): letra(k, c, 2.3, .3, "metal", (.95, .35, .25))
    toldo(k, 0, 3.5, Z, 5, 2.6, (.6, .2, .2)); [palmera_seca(k, s * 4.5, Z + 1.5) for s in (-1, 1)]; trastos(k, -X + 1, -Z + 1, X - 1, Z - 1, 24); trastos(k, -X + 1, -Z + 7.5, X - 1, Z - 1, 24, h0); k.caja(-7, 0, 4, 2.2, .45, .9, "lona", (.5, .2, .2)); k.caja(-7, .45, 3.65, 2.2, .5, .2, "lona", (.5, .2, .2)); k.mesa(-7, 5.4, 1.1, h=.45); zona(k, 0, 2, 8, 4); zona(k, 0, h0 and -3, 6, 2)


def palmera_seca(k, x, z): k.cil((x, 0, z), (x, .7, z), .45, .55, 9, "medianera", B, sol=True); k.cil((x, .6, z), (x + .1, 2.3, z), .07, .05, 5, "madera", (.7, .6, .45)); [k.cil((x + .1, 2.3, z), (x + .1 + np.sin(q) * .8, 1.7, z + np.cos(q) * .8), .03, .01, 3, "paja", (.8, .65, .4), tapas=(False, False)) for q in np.arange(0, 6.2, .8)]


def estacion_t(k, w, d):
    """La estación: un tren parado en el andén que nunca salió. Se entra por las vías"""
    with k.en(0, 0, d / 2 - 9):          # edificio
        X = 15; cuarto(k, -X, -5, X, 5, 6, .35, "medianera", "pared", (1, .92, .84), (.9, .86, .74), f=[(3 + i * 4.2, 5 + i * 4.2, .9, 3.6) for i in range(6) if i not in (2, 3)] + [(X - 1.5, X + 1.5, 0, 3.4)], t=[(X - 6, X - 4, 0, 2.6), (X + 4, X + 6, 0, 2.6)]); dos_aguas(k, -X, -5, X, 5, 6, 3, .8, "teja", B, eje="x")
        for s in (-1, 1):
            with k.en(s * X, 0, 0, s * pi / 2): hastial(k, -5, 5, -.18, 6, 3, .35, "medianera", (1, .92, .84))
        suelo_c(k, -X + .3, -4.7, X - .3, 4.7); k.caja(0, 0, 4.9, 3.0, 3.4, .1, "tabla", (.75, .6, .45)); pinta(k, "DIOS NOS MIRA", 2.7, .8, 0, 1.9, 5.25 - .28, tuerce=-.06) if False else None
        with k.en(0, 9.2, 3.5): k.caja(0, -2, 0, 3, 3.4, 1, "medianera", (1, .92, .84), sol=False); k.papel("reloj", 2.4, 2.4, 0, -.2, .52)
        for i in range(4): banco_calle(k, -10 + i * 6.5, 1.5, k.r.choice([0, pi]))
        k.mesa(-12, -3, 2, botin=2); k.mete(12, .05, 3, 1); k.estante(13, -3.5, 2.4, botin=2, a=0); k.papel("mapa", 1.4, 2.2, 8, 1.8, -4.78)
    z = -4.5; k.caja(0, 0, z + 5.2, w - 6, .8, 5.4, "cemento", (.85, .82, .76), paso=4); [k.caja(s * (w / 2 - 4.2), 0, z + 5.2, 2.2, .4, 5.4, "cemento", (.85, .82, .76), paso=4) for s in (-1, 1)]
    for x in np.linspace(-w / 2 + 8, w / 2 - 8, 7): poste(k, x, z + 5, 4.6, .1, tin=(.3, .44, .38))
    k.chapa((-w / 2 + 5, 4.5, z + 8), (w / 2 - 5, 4.5, z + 8), (w / 2 - 5, 5.0, z + 2.3), (-w / 2 + 5, 5.0, z + 2.3), "chapa_ox", (.85, .84, .78))
    for zz in (z, z - 7):
        for s in (-.75, .75): k.caja(0, .12, zz + s, w, .14, .08, "oxido", B, sol=False, paso=8)
        for x in np.arange(-w / 2 + .5, w / 2, 1.2): k.caja(x, 0, zz, .24, .12, 2.5, "madera", (.6, .5, .42), sol=False, paso=4, caras="YzZxX")
    for i in range(4):          # los vagones: el segundo está abierto de lado a lado
        x = -w / 2 + 12 + i * 17.5 + (3.5 if i == 3 else 0); ab = i == 1
        with k.en(x, .3, z - (.0 if i < 3 else 1.2), 0 if i < 3 else .12):
            T = [(.3, .46, .62), (.72, .26, .2)][i % 2]; L_ = 16.5
            if not ab: k.caja(0, .5, 0, L_, 2.9, 2.7, "metal", T, paso=3); [k.rect((-L_ / 2 * s, 1.7, 1.37 * s), (L_ * s, 0, 0), (0, 1.1, 0), "oficina", B, uv=(0, .29, 2, .73), paso=4) for s in (-1, 1)]; k.choque(0, 0, 0, L_, .6, 2.6)
            else:
                k.losa(-L_ / 2, -1.35, L_ / 2, 1.35, .62, .15, "goma", (.8, .8, .8), paso=3); k.losa(-L_ / 2, -1.35, L_ / 2, 1.35, 3.4, .12, "metal", T, paso=3); hu = [(1, 2.4, .6, 2.8), (L_ - 2.4, L_ - 1, .6, 2.8)] + [(3.2 + q * 1.7, 4.6 + q * 1.7, 1.5, 2.6) for q in range(6)]; k.muro(-L_ / 2, 1.3, L_ / 2, 1.3, 3.4, .1, "metal", None, T, huecos=hu); k.muro(L_ / 2, -1.3, -L_ / 2, -1.3, 3.4, .1, "metal", None, T, huecos=hu); k.muro(L_ / 2, 1.3, L_ / 2, -1.3, 3.4, .1, "metal", None, T); k.muro(-L_ / 2, -1.3, -L_ / 2, 1.3, 3.4, .1, "metal", None, T)
                for q in range(5): k.caja(-4.4 + q * 2.1, .62, -.8, .5, .45, 1.0, "lona", (.3, .42, .36), paso=3); k.caja(-4.65 + q * 2.1, 1.07, -.8, .1, .6, 1.0, "lona", (.3, .42, .36), paso=3)
                k.mete(3, .66, .5, 0); k.mete(-3, .66, .6, 1); k.mete(5.5, .66, -.6, 0)
            for q in (-5.5, 5.5): k.caja(q, .1, 0, 2.8, .5, 2.0, "metal", (.2, .2, .2), sol=False, paso=3); [k.cil((q + e, .15, -.85), (q + e, .15, .85), .38, n=10, tin=(.35, .33, .3)) for e in (-.8, .8)]
    k.muro(w / 2 - 1, -d / 2 + 1, -w / 2 + 1, -d / 2 + 1, 2.4, .25, "bloques", None, GRIS, huecos=[(30, 31.3, 0, 1.6)]); k.mete(w / 2 - 6, .85, z + 5, 1); k.mete(-w / 2 + 8, .85, z + 6, 1); zona(k, 0, z + 5, 16, 6); trastos(k, -14, d / 2 - 13.5, 14, d / 2 - 4.5, 26); zona(k, 0, d / 2 - 9, 9, 4)


def bomberos(k, w, d):
    """El parque de bomberos: tres portones rojos, la torre de secar mangueras y el camión con la escalera desplegada"""
    X = w / 2 - 1; Z = d / 2 - 9; h = 5.2
    with paso(k, 2.4): cuarto(k, -X, -d / 2 + 2, X, Z, h, .35, "medianera", "pared", (1, .9, .82), (.88, .88, .84), f=[(2, 6.6, 0, 4.2), (8.4, 13, 0, 4.2), (14.8, 19.4, 0, 4.2), (24, 25.2, 0, 2.3)], t=[(4, 5.2, 0, 2.2)]); k.losa(-X, -d / 2 + 2, X, Z, h + .25, .25, "cemento", GRIS, paso=4); suelo_c(k, -X + .3, -d / 2 + 2.3, X - .3, Z - .3, "cemento", (.85, .83, .8))
    k.caja(-X + 4.3, 0, Z - .1, 4.6, 4.2, .1, "metal", ROJO, paso=3); k.caja(-X + 10.7, 2.6, Z - .1, 4.6, 1.6, .1, "metal", ROJO, paso=3)
    with k.en(X - 2.6, 0, -d / 2 + 4.8): cuarto(k, -2.4, -2.6, 2.4, 2.6, 15, .3, "medianera", None, (1, .9, .82), None, f=[(1.8, 3.0, 0, 2.2)]); zigzag(k, 0, -.95, 0, 4, 3.5, .95, "metal", (.5, .2, .16)); k.losa(-2.4, 1.3, 2.4, 2.6, 14, .2, "cemento", GRIS); k.losa(-2.7, -2.9, 2.7, 2.9, 17, .25, "teja", B); [k.caja(a, 15, b, .3, 2, .3, "medianera", B, sol=False) for a in (-2.2, 2.2) for b in (-2.4, 2.4)]; k.mete(1.5, 14.05, 2, 4)
    with k.en(-X + 17.2, 0, Z + 1.5, .12):          # el camión
        camion(k, 0, 0, 0, (.82, .18, .14), False, 8.6); k.caja(0, .95, -1.3, 2.4, 1.6, 5.6, "metal", (.82, .18, .14), sol=False, paso=3); k.caja(0, 2.65, 3.4, 1.4, .18, .3, "metal", (.3, .5, 1.2), sol=False, emite=.3)
        viga(k, (-.4, 2.8, -3.2), (-.4, 11.5, 9), .1, "metal", (.85, .85, .85)); viga(k, (.4, 2.8, -3.2), (.4, 11.5, 9), .1, "metal", (.85, .85, .85)); [k.cil((-.4, 2.8 + 8.7 * t, -3.2 + 12.2 * t), (.4, 2.8 + 8.7 * t, -3.2 + 12.2 * t), .03, n=4, tin=(.85, .85, .85), tapas=(False, False)) for t in np.linspace(.03, .97, 24)]
    taquilla(k, -4, -d / 2 + 2.8, 10, 0, ROJO, 3); k.banco(-X + 1.2, -4, 3, pi / 2, 2); k.cil((5, 0, 0), (5, h, 0), .06, n=8, tin=(.9, .75, .3), brillo=.7); k.mete(-8, .05, -3, 1); k.mete(6, .05, -5, 1); k.mete(3, .05, -7, 3); k.caja(-1, 0, -5, 2.6, .8, 1, "tabla", (.8, .65, .5)); k.mete(-1, .82, -5, 0); trastos(k, -X + 1, -d / 2 + 3, X - 6, Z - 1, 26); k.estante(-9, -d / 2 + 3, 3, botin=0); [k.cil((2 + i * .9, .2, -7.2), (2 + i * .9, .2, -6.2), .28, n=10, capa="lona", tin=(.85, .75, .5)) for i in range(4)]; zona(k, 0, -3, 10, 4)


def centro_salud(k, w, d):
    """El hospital: una H en el tejado, ambulancias y las tiendas de triaje en la puerta"""
    X = w / 2 - 6; z0, z1 = -d / 2 + 3, d / 2 - 20; h = 3.6; nf = 3; T = (.96, .97, .95); L_ = 2 * X; D = z1 - z0
    for s in range(4): fachada(k, s, L_, D, 0, 0, 1, "pisos_a", T) if False else None
    with k.en(0, 0, (z0 + z1) / 2): [fachada(k, s, L_, D, h, nf, 3.3, "oficina", T) for s in range(4)]; azotea(k, L_, D, h + nf * 3.3, T, .9, trastos=False, antenas=False); k.choque(0, h, 0, L_, nf * 3.3 + .2, D); H = h + nf * 3.3; u = PINTADAS["H"]; k.cil((-10, H + .02, 0), (-10, H + .9, 0), 7.5, n=20, capa="cemento", tin=(.55, .56, .56)); k.rect((-13.5, H + .93, 3.5), (7, 0, 0), (0, 0, -7), "pintadas", B, uv=(u[0] + .01, u[1] + .01, u[2] - .01, u[3] - .01), paso=3)
    with k.en(8, h + nf * 3.3 + .9, z1 - 1):          # la cruz, con un brazo de menos
        k.caja(0, 0, 0, 1.3, 4.2, .5, "metal", ROJO, sol=False); k.caja(-1.4, 1.5, 0, 1.5, 1.3, .5, "metal", ROJO, sol=False)
    with paso(k, 2.4): cuarto(k, -X, z0, X, z1, h, .35, "yeso", "pared", T, (.84, .92, .88), f=[(a, a + 2.6, 1, 2.6) for a in np.arange(2, L_ - 4, 4.4) if abs(a + 1.3 - X) > 4] + [(X - 2.6, X + 2.6, 0, 2.9)], t=[(6, 7.2, 0, 2.2)], i=[(D / 2, D / 2 + 1.6, 0, 2.3)]); suelo_c(k, -X + .3, z0 + .3, X - .3, z1 - .3, "acera", (1.1, 1.18, 1.14)); k.rect((-X + .3, h - .02, z0 + .3), (L_ - .6, 0, 0), (0, 0, D - .6), "pared", (.9, .92, .9), paso=3)
    zc = z1 - 8
    with paso(k, 2.0):
        k.muro(-X + .35, zc, X - .35, zc, h - .1, .15, "pared", None, (.84, .92, .88), huecos=[(4 + i * 7.2, 5.4 + i * 7.2, 0, 2.2) for i in range(7)]); k.muro(-X + .35, zc - 2.6, X - .35, zc - 2.6, h - .1, .15, "pared", None, (.84, .92, .88), huecos=[(4 + i * 7.2, 5.4 + i * 7.2, 0, 2.2) for i in (0, 1, 3, 5, 6)])
        for i in range(6): a = -X + 7.9 + i * 7.2; k.muro(a, zc - 2.7, a, z0 + .35, h - .1, .15, "pared", None, (.9, .94, .92))
    for i in range(7):
        x = -X + 4.3 + i * 7.2
        if i in (2, 4): continue
        for s in (-1, 1): k.cama(x + s * 2.2, z0 + 2.0, 0, (.75, .85, .85), .9); k.rect((x + s * .9, .3, z0 + 3.2), (0, 0, -2.4), (0, 1.8, 0), "lona", (.7, .9, .85), dos=True, paso=3)
        k.mete(x + k.r.uniform(-1, 1), .05, z0 + 5, 0)
    for i in range(4): k.estante(-X + 1.2 + i * 2.6 + 26, zc + 1.0, 2.2, 2.0, .45, 4, 0, (.85, .88, .88), True, 2)
    k.caja(0, 0, z1 - 4, 7, 1.1, 1, "metal", (.85, .9, .88)); k.mete(2, 1.12, z1 - 4, 0); k.mete(-X + 2, .05, z1 - 2, 1); k.mete(X - 2, .05, z0 + 2, 2); k.nota(-3, 1.6, zc + .09)
    for x in (-X + 8, 0, X - 8): k.lampara(x, h - .5, zc - 1.3, 1.1, "tubo")
    k.caja(0, 3.0, z1 + 3, 11, .4, 6, "cemento", T, paso=3); [poste(k, s * 5, z1 + 5.6, 3.0, .15) for s in (-1, 1)]
    ambulancia(k, -2, z1 + 4, pi / 2 + .1); ambulancia(k, 13, z1 + 8, 2.6); tienda_campana(k, -17, d / 2 - 7, .2, cruz=True); tienda_campana(k, -25, d / 2 - 6.5, .05); [barrera(k, 4 + i * 2.4, d / 2 - 2, k.r.normal(0, .15)) for i in range(5)]
    k.mete(-17, .05, d / 2 - 8, 0); k.mete(-25, .05, d / 2 - 5, 1); trastos(k, -X + 1, z0 + 1, X - 1, z1 - 1, 75); zona(k, 0, zc - 1, 17, 8); zona(k, -14, d / 2 - 8, 12, 5)


def cocheras_b(k, w, d):
    """Cocheras de autobuses: cinco en fila y uno a medio reparar en el foso"""
    tapia(k, w, d, 2.5, "bloques", GRIS, f=[(4, 13)], rotos={2: (18, 1.4, .1)}); k.caja(-w / 2 + 8.5, 0, d / 2, 8.8, 2.3, .1, "chapa_ox", (.5, .6, .56), paso=3) if False else autobus(k, -w / 2 + 8.6, d / 2, pi / 2 - .06, (.3, .55, .5), True)
    with paso(k, 3): k.muro(w / 2 - 3, -d / 2 + 3, -w / 2 + 3, -d / 2 + 3, 6, .3, "chapa", None, (.7, .76, .76)); k.muro(w / 2 - 3, 2, w / 2 - 3, -d / 2 + 3, 6, .3, "chapa", None, (.7, .76, .76)); k.muro(-w / 2 + 3, -d / 2 + 3, -w / 2 + 3, 2, 6, .3, "chapa", None, (.7, .76, .76)); k.chapa((-w / 2 + 2, 6.0, 4), (w / 2 - 2, 6.0, 4), (w / 2 - 2, 7.6, -d / 2 + 2), (-w / 2 + 2, 7.6, -d / 2 + 2), "chapa_ox", (.85, .84, .8)); [poste(k, x, 2, 6.3, .16) for x in np.linspace(-w / 2 + 3, w / 2 - 3, 5)]
    for i in range(5): autobus(k, -w / 2 + 8 + i * 6.3, -d / 2 + 12 + (i == 2) * 3, [0, 0, .08, 0, 0][i], [(.3, .55, .5), (.85, .8, .7)][i % 2], i == 3)
    autobus(k, w / 2 - 9, 15, .7, (.85, .8, .7)); k.banco(w / 2 - 4, -4, 3, -pi / 2, 3); k.mete(w / 2 - 6, .05, 0, 1); k.mete(-w / 2 + 5, .05, -d / 2 + 5, 1); k.mete(4, .05, 6, 3); k.mete(-4, .05, -d / 2 + 4.5, 2); k.barril(w / 2 - 5, 4); k.barril(w / 2 - 5.7, 4.3); zona(k, 0, 10, 14, 5); zona(k, 0, -10, 12, 3)


def deposito(k, w, d):
    """El depósito de agua de los chalets: la ciudad lleva su nombre puesto"""
    for q in np.arange(.4, 6.6, 1.0472): k.cil((6.0 * np.sin(q), -.4, 6.0 * np.cos(q)), (4.4 * np.sin(q), 15, 4.4 * np.cos(q)), .28, n=7, tin=(.75, .78, .76)); k.choque(5.6 * np.sin(q), 0, 5.6 * np.cos(q), .7, 6, .7)
    for y, r_ in ((5, 5.5), (10, 4.95)): k.aro((0, y, 0), (0, 1, 0), r_, .1, 18, 4, "metal", (.75, .78, .76))
    k.cil((0, 15, 0), (0, 21, 0), 6.0, n=20, tin=(.86, .88, .86), partes=2); k.cil((0, 21, 0), (0, 23, 0), 6.0, .4, 20, "metal", (.7, .74, .74)); k.cil((0, 13.4, 0), (0, 15, 0), 3, 6.0, 20, "metal", (.7, .74, .74)); k.choque(0, 14, 0, 11, 8, 11); k.cil((0, 0, 0), (0, 13.5, 0), .5, n=10, tin=(.6, .64, .64), sol=True)
    u = PINTADAS["VALDESOL"]
    for s in (0, 1):
        f = np.linspace(-.95, .95, 13) + s * pi; P, U, T = [], [], []
        for i, q in enumerate(f):
            for y, v in ((16.6, u[3] - .004), (19.6, u[1] + .004)): P.append((6.04 * np.sin(q), y, 6.04 * np.cos(q))); U.append((u[0] + .004 + (u[2] - u[0] - .008) * i / 12, v))
        for i in range(12): a = i * 2; T += [(a, a + 2, a + 3), (a, a + 3, a + 1)]
        k.pon(P, [[p[0] / 6, 0, p[2] / 6] for p in P], U, T, "pintadas")
    valla(k, (-9, 9), (-2, 9), 0); valla(k, (1, 9), (9, 9), 0); k.mete(0, .05, 3, 1); k.mete(-2, .05, -2, 0); k.caja(3, 0, -2, 2, 2.2, 2, "bloques", GRIS); zona(k, 0, 8, 8, 2)


def chalet(k, w, d, sem=0, abierto=True):
    """Casa con jardín, seto y piscina. Por delante está cerrada; siempre hay otra manera de entrar"""
    r = k.r; T = tinte(["f6efdd", "efd9b4", "e7c3a2", "dfe4da"][r.integers(4)]); h = 2.9; hw, hd = min(11.5, w - 7), min(9.0, d - 11); cz = -1.0; es = sem % 3; ent = r.integers(3) if abierto else 9
    X, Z = w / 2, d / 2; G = (.94, .9, .82)
    if es == 0: tapia(k, w, d, 2.1, "yeso", T, .22, f=[(w - 6.5, w - 3.0), (2.2, 3.3)], rotos={1: (d * .55, 1.0, .08)} if ent == 0 else {3: (d * .4, 1.1, .1)} if ent == 1 else {}, t=[(w * .4, w * .4 + 1.0)] if ent == 2 else ())
    elif es == 1:
        for s in range(4):
            L_, q = (w, d) if s % 2 == 0 else (d, w)
            with k.en(0, 0, 0, s * pi / 2):
                cs = [-L_ / 2, L_ / 2]; cs = [-L_ / 2, -L_ / 2 + 2.2, -L_ / 2 + 3.3, L_ / 2 - 6.5, L_ / 2 - 3.0, L_ / 2] if s == 0 else [-L_ / 2, .8 + ent - 1, 2.0 + ent - 1, L_ / 2] if s == 1 + ent else cs; [seto(k, a, q / 2, b, q / 2, 2.1) for a, b in zip(cs[::2], cs[1::2])]
    else:
        k.muro(-X, Z, X, Z, .9, .25, "medianera", None, B, huecos=[(w - 6.5, w - 3.0, 0, .9), (2.2, 3.3, 0, .9)]); seto(k, X, Z, X, -Z, 2.0); seto(k, -X, -Z, -X, Z * (.2 if ent == 1 else 1), 2.0)
        if ent == 1: seto(k, -X, Z * .32, -X, Z, 2.0)
        k.muro(X, -Z, -X, -Z, 2.1, .22, "yeso", None, T, huecos=[(w * .5, w * .5 + 1.1, 0, 2.1)] if ent != 1 else [])
        for a, b in ((-X, -X + 2.2), (-X + 3.3, X - 6.5), (X - 3, X)): [k.cil((x, .9, Z), (x, 1.9, Z), .018, n=3, tin=(.15, .15, .16), tapas=(False, False)) for x in np.arange(a + .15, b, .17)]; k.choque((a + b) / 2, .9, Z, b - a, 1.0, .1)
    k.caja(X - 4.75, 0, Z, 3.5, 1.95, .08, "chapa", [(.3, .45, .38), (.5, .3, .24), (.85, .84, .8)][r.integers(3)], paso=3); k.caja(-X + 2.75, 0, Z, 1.1, 1.95, .07, "metal", (.2, .26, .24), paso=3); [k.caja(a, 0, Z, .4, 2.4, .4, "medianera" if es == 2 else "yeso", T, paso=3) for a in (X - 6.7, X - 2.8, -X + 2.0, -X + 3.5)]
    x0, x1, z0, z1 = -hw / 2, hw / 2, cz - hd / 2, cz + hd / 2; n2 = r.random() < .6; H = h * (2 if n2 else 1)
    with paso(k, 1.9):
        ven = [(1.2, 2.8, .9, 2.1), (hw - 3.4, hw - 1.0, .9, 2.1)]; cuarto(k, x0, z0, x1, z1, H, .28, "yeso", "pared", T, (.92, .88, .8), f=ven + [(hw / 2 - 1.0, hw / 2 + .1, 0, 2.2)] + ([(q[0], q[1], h + .9, h + 2.1) for q in ven] if n2 else []), t=[(hw * .3, hw * .3 + 2.0, 0, 2.2)] if abierto else [(2, 3.4, 1, 2.1)], d=[(3, 4.2, 1, 2.1)], zocalo=(.5, ZOC[r.integers(5)])); suelo_c(k, x0 + .28, z0 + .28, x1 - .28, z1 - .28, "baldosa")
        for q in ven + ([(a, b, h + .9, h + 2.1) for a, b, _, _ in ven] if n2 else []):
            with k.en(x0 + q[0], q[2], z1 - .18): (tablones(k, q[1] - q[0], 1.2) if q[2] < 2 else k.rect((0, 0, 0), (q[1] - q[0], 0, 0), (0, 1.2, 0), "cristal", B, dos=True)); k.choque((q[1] - q[0]) / 2, 0, 0, q[1] - q[0], 1.2, .15)
        with k.en(x1 - .18, 1, z1 - 3, pi / 2): tablones(k, 1.2, 1.1); k.choque(.6, 0, 0, 1.2, 1.1, .15)
        with k.en(-1.0, 0, z1 - .15): k.puerta(1.1, 2.2, (.5, .32, .22), 0); k.choque(.55, 0, 0, 1.1, 2.2, .15)
        if n2: k.losa(x0 + .28, z0 + .28, x1 - .28, z1 - .28, h, .2, "tabla", (.7, .55, .4), paso=2.6)
        dos_aguas(k, x0, z0, x1, z1, H, 1.9, .55, "teja", (1.05, .9, .8), eje="x")
        for s in (-1, 1):
            with k.en(s * hw / 2, 0, cz, s * pi / 2): hastial(k, -hd / 2, hd / 2, -.14, H, 1.9, .28, "yeso", T)
        k.muro(.4, z1 - .3, .4, z0 + .3, h - .2, .12, "pared", None, (.9, .84, .7), huecos=[(2.5, 3.6, 0, 2.1)])
    if abierto:
        k.mesa(-2.6, cz + 1, 1.6, botin=2); k.silla(-2.6, cz, tirada=True); k.estante(-hw / 2 + .6, cz - 1.5, 1.8, 1.9, .4, 4, pi / 2, botin=1); k.cama(hw / 2 - 1.2, cz - 2.4, 0, (.4, .5, .6), 1.4); k.caja(2.0, 0, z1 - .7, 2.2, .9, .6, "metal", (.85, .85, .82)); k.mete(2.3, .92, z1 - .7, 0); k.mete(hw / 2 - 1, .05, cz + 1.4, int(r.choice([1, 1, 5, 1]))); trastos(k, x0 + .7, z0 + .7, x1 - .7, z1 - .7, 12); zona(k, 0, cz, 5, int(r.integers(1, 3)))
    if d > 22 and r.random() < .75:          # piscina seca
        px, pz = X - 5.2, -Z + 4.2; [k.caja(px + a, -.05, pz + b, c, .32, e, "baldosa", (1.3, 1.6, 2.0), paso=3) for a, b, c, e in ((-3, 0, .5, 5), (3, 0, .5, 5), (0, 2.5, 6.5, .5), (0, -2.5, 6.5, .5))]; k.rect((px - 2.8, .06, pz + 2.3), (5.6, 0, 0), (0, 0, -4.6), "baldosa", (.5, .95, 1.1), paso=3)
    for _ in range(2): arbol(k, r.uniform(-X + 1.5, -X + 4), r.uniform(-Z + 2, Z - 2), r.uniform(4, 7), r.random() < .5)
    if r.random() < .5: pecio(k, X - 4.7, Z - 4.5, r.normal(0, .1))


def villa(k, w, d):
    """La casa del alcalde: tapia alta y portón. Alguien cavó por detrás del seto"""
    tapia(k, w, d, 3.2, "yeso", (.95, .9, .78), .35, f=[(w / 2 - 3, w / 2 + 3)], t=[(w * .25, w * .25 + 1.1)]); k.caja(0, 0, d / 2, 6, 3.4, .15, "metal", (.16, .18, .17), paso=3)
    for s in (-1, 1): k.caja(s * 3.5, 0, d / 2, 1, 4, 1, "bloques", (.95, .9, .8)); k.bola((s * 3.5, 4.4, d / 2), .45, "cemento", (.95, .92, .85), 10, 7)
    with k.en(w * .25 - .55, 0, -d / 2 - 1.2) if False else k.en(w / 2 - w * .25 - .55, 0, -d / 2 - 1.5): seto(k, -3, 0, 1.2, 0, 2.2)
    X, h = 11, 3.6; T = (.98, .95, .88)
    with paso(k, 2.2): cuarto(k, -X, -9, X, 4, 2 * h, .35, "yeso", "pared", T, (.95, .9, .8), f=[(a, a + 1.6, y + .9, y + 2.7) for y in (0, h) for a in (1.5, 5, 15.4, 18.9)] + [(X - 1.3, X + 1.3, 0, 2.9), (X - 1.3, X + 1.3, h + .1, h + 2.7)], t=[(5, 7.4, 0, 2.5)]); suelo_c(k, -X + .3, -8.7, X - .3, 3.7, "baldosa", (1.2, 1.15, 1.05)); hx = (-X + .5, -8.0, -X + 1.9, -3.0); forjado(k, -X + .3, -8.7, X - .3, 3.7, h, hx, .2, "tabla", (.7, .5, .36)); tramo(k, -X + 1.2, -7.8, 0, h, 1.3, 0, "madera", (.6, .4, .28), (True, False), h=.24, fondo=.3); k.losa(-X - .6, -9.6, X + .6, 4.6, 2 * h + .25, .25, "teja", B, paso=3)
    for x in (-4.5, -1.8, 1.8, 4.5): k.cil((x, 0, 6.4), (x, 2 * h - .2, 6.4), .32, .27, 12, "yeso", T, sol=True)
    k.losa(-5.4, 4, 5.4, 7, 2 * h, .3, "cemento", T); k.losa(-5.4, 4, 5.4, 6.9, h + .05, .2, "cemento", T); valla(k, (-5, 6.7), (5, 6.7), h + .05)
    for a, b, y in ((-X + 2.4, 1.6, 0), (6, 1.6, h)): k.mesa(a + 2, b, 2.2, y=0) if False else None
    k.mesa(5, -2, 2.6, d=1.2, botin=3); [k.silla(4 + i, -3.2, 0) for i in range(3)]; k.caja(-4, 0, -2, 2.8, .45, 1, "lona", (.4, .2, .18)); k.caja(-4, .45, -2.5, 2.8, .5, .2, "lona", (.4, .2, .18)); k.estante(X - 1, -6, 3, 2.4, .5, 5, -pi / 2, (.5, .36, .26), True, 2)
    with k.en(0, h, 0): k.cama(6, -6, 0, (.5, .2, .24), 1.9); k.mesa(-3, 2, 2, botin=1); k.mete(8, .05, -2, 2); k.mete(3, .05, 1, 4); k.mete(-3, .05, -5, 5)
    k.cil((0, 0, d / 2 - 7), (0, .7, d / 2 - 7), 2.2, n=14, capa="cemento", tin=T, sol=True); k.cil((0, .7, d / 2 - 7), (0, 2, d / 2 - 7), .3, n=8, capa="cemento", tin=T); pecio(k, 8, d / 2 - 7, 2.3); zona(k, 0, d / 2 - 8, 10, 4); zona(k, 0, -3, 8, 3)


def campo(k, w, d):
    """El campo de fútbol, lleno de tiendas: aquí se juntaron los que no cabían en ningún sitio"""
    k.rect((-w / 2 + 4, .05, d / 2 - 4), (w - 8, 0, 0), (0, 0, -d + 8), "seto", (1.0, 1.0, .8), paso=4)
    for a, b, c, e in ((-w / 2 + 5, d / 2 - 5, w - 10, .14), (-w / 2 + 5, -d / 2 + 5.14, w - 10, .14), (-w / 2 + 5, 0, w - 10, .14), (-w / 2 + 5, d / 2 - 5, .14, d - 10), (w / 2 - 5.14, d / 2 - 5, .14, d - 10)): k.rect((a, .07, b), (c, 0, 0), (0, 0, -e), "yeso", (1.3, 1.3, 1.25), paso=4)
    for s in (-1, 1): k.tubo([(-3.6, 0, s * (d / 2 - 5)), (-3.6, 2.4, s * (d / 2 - 5)), (3.6, 2.4, s * (d / 2 - 5)), (3.6, 0, s * (d / 2 - 5))], .06, 6, tin=(1.2, 1.2, 1.2))
    for i in range(5): k.caja(-w / 2 + 2.2 - i * .0 - .3 * i, 0, 0, .8 + 0 * i, .4 * (i + 1), d - 16, "cemento", GRIS, paso=4) if False else k.caja(-w / 2 + 3.2 - i * .75, 0, 0, .76, .4 * (i + 1), d - 18, "cemento", GRIS, paso=4)
    for s1 in (-1, 1):
        for s2 in (-1, 1): k.cil((s1 * (w / 2 - 1), 0, s2 * (d / 2 - 1)), (s1 * (w / 2 - 1), 15, s2 * (d / 2 - 1)), .2, .12, 7, sol=True); k.caja(s1 * (w / 2 - 1), 15, s2 * (d / 2 - 1), 3, 1.6, .3, "metal", (.9, .9, .85), a=pi / 4 * s1 * s2, sol=False)
    for i, (x, z, a) in enumerate(((-6, 12, .3), (4, 14, -.4), (10, 3, 1.4), (-7, -2, 1.9), (2, -12, .2), (11, -14, 2.4))): tienda_campana(k, x, z, a, 4.2, 6.5, [(.62, .66, .5), (.8, .5, .3), (.4, .55, .65)][i % 3]); k.mete(x, .05, z, 0 if i % 2 else 1)
    hoguera(k, 1, 2) if hoguera.__code__.co_argcount >= 3 else None; zona(k, 0, 0, 17, 9)


def aduana(k, w, d):
    """El control de entrada: garitas, sacos y la escalera al adarve del muro"""
    with k.en(-4, 0, 6): cuarto(k, -6, -5, 6, 5, 3.2, .3, "hormigon", "pared", GRIS, (.78, .82, .76), f=[(2, 4.5, 1.1, 2.2), (5.5, 6.7, 0, 2.2), (8, 10.5, 1.1, 2.2)]); k.losa(-6.3, -5.3, 6.3, 5.3, 3.4, .2, "cemento", GRIS, paso=3); suelo_c(k, -5.7, -4.7, 5.7, 4.7, "cemento", (.8, .78, .72)); k.mesa(-3, 1, 2, botin=2); k.silla(-3, 0); taquilla(k, 3, -4.3, 7, 0, (.36, .42, .34), 2); k.cama(5, 2); k.mete(-5, .05, -3.6, 5); k.papel("mapa", 1.4, 2, 0, 1.7, -4.67); k.nota(1.6, 1.5, -4.68)
    for i in range(4): sacos(k, 6 + (i % 2) * 2.6, -12 + (i // 2) * 7, 4)
    camion(k, -8, -12, .5, (.36, .42, .3)); k.mete(-4, .05, -14, 1); k.mete(9, .05, 20, 1); tienda_campana(k, 6, 20, .4); zona(k, 0, 4, 11, 4)


def campamento(k, w, d):
    """La cuarentena: filas de tiendas dentro de una alambrada. Hay un trozo cortado"""
    from casas import valla as alambrada
    for s in range(4):
        L_, q = (w, d) if s % 2 == 0 else (d, w)
        with k.en(0, 0, 0, s * pi / 2):
            cs = [-L_ / 2, 9, 10.6, L_ / 2] if s == 0 else [-L_ / 2, -12, -10.4, L_ / 2] if s == 2 else [-L_ / 2, L_ / 2]
            for a, b in zip(cs[::2], cs[1::2]): alambrada(k, a, q / 2, b, q / 2, 2.4, .05); k.choque((a + b) / 2, 0, q / 2, b - a, 2.4, .15)
    for i in range(3):
        for j in range(3): (i, j) != (1, 1) and (tienda_campana(k, -19 + i * 15, -19 + j * 17, k.r.normal(0, .06), 5.4, 9, (.62, .66, .5), j == 2), k.mete(-19 + i * 15, .05, -19 + j * 17, [0, 1, 0, 0, 0, 5, 0, 0, 1][i * 3 + j]))
    for i in range(4): k.caja(-5 + i * 2.2, 0, 2, 1.0, .9, 1.9, "tabla", (.8, .66, .5), a=k.r.normal(0, .1))
    k.cil((6, 0, -4), (6, 9, -4), .12, n=6, sol=True); [k.cil((6, 8.6, -4), (6 + np.sin(q) * 1.1, 8.3, -4 + np.cos(q) * 1.1), .28, .5, 8, "metal", (.8, .8, .76)) for q in (0, 2.1, 4.2)]; zona(k, 0, 0, 20, 10)


# ------------------------------------------------------------------ tiendas a pie de calle: lo que venden, en grande, en la fachada

def zapato(k): T = (.62, .30, .2); k.bola((.55, .35, 0), (.95, .42, .42), "goma", T, 12, 8, .55 * 1.8); k.caja(-.45, .1, 0, .8, 1.7, .72, "goma", T, sol=False); k.caja(.25, -.12, 0, 2.3, .2, .85, "goma", (.25, .2, .18), sol=False); [k.cil((-.06, .7 + i * .25, -.3), (-.06, .7 + i * .25, .3), .04, n=5, tin=(1.2, 1.1, .8)) for i in range(4)]
def gafas(k): [(k.aro((s * .85, .6, 0), (0, 0, 1), .62, .08, 20, 6, "metal", (.15, .15, .16)), k.cil((s * .85, .6, -.02), (s * .85, .6, .02), .6, n=16, capa="cristal", tin=(.7, .9, 1.2), brillo=.8)) for s in (-1, 1)]; k.cil((-.25, .75, 0), (.25, .75, 0), .07, n=6, tin=(.15, .15, .16)); [k.cil((s * 1.5, .8, 0), (s * 1.6, .7, -.9), .06, n=5, tin=(.15, .15, .16)) for s in (-1, 1)]
def pan(k): k.bola((0, .5, 0), (1.5, .42, .5), "madera", (1.5, .95, .5), 14, 8); [k.caja(-.9 + i * .45, .82, 0, .09, .08, .7, "madera", (1.9, 1.5, 1.0), a=.6, sol=False) for i in range(5)]
def diente(k): C_ = (1.25, 1.25, 1.2); k.bola((0, 1.2, 0), (.8, .62, .6), "yeso", C_, 12, 8); [k.cil((s * .38, 1.0, 0), (s * .52, .0, 0), .34, .1, 9, "yeso", C_) for s in (-1, 1)]; [k.bola((s * .4, 1.65, 0), (.4, .25, .45), "yeso", C_, 9, 6) for s in (-1, 1)]
def guitarra(k): M_ = (1.1, .55, .28); k.cil((0, .5, -.12), (0, .5, .12), .72, n=16, capa="madera", tin=M_); k.cil((0, 1.3, -.12), (0, 1.3, .12), .52, n=16, capa="madera", tin=M_); k.cil((0, 1.05, .12), (0, 1.05, .13), .22, n=12, capa="goma", tin=(.1, .1, .1)); k.caja(0, 1.5, .1, .2, 1.8, .08, "madera", (.4, .26, .18), sol=False); k.caja(0, 3.3, .1, .34, .45, .07, "madera", (.4, .26, .18), sol=False)
def tijeras(k): [(k.aro((s * .5, .35, 0), (0, 0, 1), .32, .07, 14, 5, "metal", ROJO), viga(k, (s * .3, .6, .03 * s), (-s * .35, 2.5, .03 * s), .13, "metal", (1.1, 1.1, 1.15))) for s in (-1, 1)]; k.cil((0, 1.3, -.12), (0, 1.3, .12), .09, n=8, tin=(.5, .5, .5))
def helado(k): k.cil((0, 0, 0), (0, 1.4, 0), .05, .55, 12, "tabla", (1.3, .95, .55)); [k.bola((x, y, z), .5, "yeso", c, 10, 7) for x, y, z, c in ((-.3, 1.6, .1, (1.3, .75, .8)), (.32, 1.65, -.1, (1.2, 1.15, .95)), (0, 2.1, 0, (.55, .36, .26)))]; k.bola((0, 2.65, 0), .12, "metal", ROJO, 7, 5)
def llave(k): k.aro((0, 1.9, 0), (0, 0, 1), .42, .12, 16, 6, "metal", (1.0, .8, .35)); k.caja(0, 0, 0, .2, 1.5, .16, "metal", (1.0, .8, .35), sol=False); k.caja(.25, .1, 0, .4, .2, .16, "metal", (1.0, .8, .35), sol=False); k.caja(.2, .5, 0, .3, .18, .16, "metal", (1.0, .8, .35), sol=False)
def farmacia(k): k.caja(0, .6, 0, .6, 1.8, .22, "metal", (.25, .9, .45), sol=False, emite=.25); [k.caja(s * .6, 1.2, 0, .6, .6, .22, "metal", (.25, .9, .45), sol=False, emite=.25) for s in (-1, 1)]
def barbero(k): k.cil((0, .2, 0), (0, 2.2, 0), .26, n=12, tin=(1.2, 1.2, 1.2)); [k.cil((np.sin(q) * .27, .3 + q * .13, np.cos(q) * .27), (np.sin(q + .5) * .27, .3 + (q + .5) * .13, np.cos(q + .5) * .27), .045, n=4, tin=ROJO if int(q / 6.283) % 2 == 0 else AZUL, tapas=(False, False)) for q in np.arange(0, 13.5, .5)]; [k.bola((0, y, 0), .32, "metal", (.9, .9, .9), 9, 6) for y in (.1, 2.3)]
def oso(k): T = (.85, .55, .32); k.bola((0, .8, 0), (.75, .85, .65), "lona", T, 11, 8); k.bola((0, 1.95, .05), .55, "lona", T, 11, 8); [(k.bola((s * .42, 2.38, 0), .2, "lona", T, 8, 6), k.bola((s * .75, 1.1, .25), (.22, .5, .22), "lona", T, 8, 6), k.bola((s * .42, .15, .45), (.27, .25, .5), "lona", T, 8, 6), k.bola((s * .2, 2.05, .52), .07, "goma", (.1, .1, .1), 6, 5)) for s in (-1, 1)]; k.bola((0, 1.85, .5), (.22, .17, .16), "lona", (1.2, 1.0, .75), 8, 6)
def bici(k): [(k.aro((s * .75, .5, 0), (0, 0, 1), .46, .04, 18, 5), [k.cil((s * .75, .5, 0), (s * .75 + .44 * np.sin(q), .5 + .44 * np.cos(q), 0), .008, n=3, tapas=(False, False)) for q in np.arange(0, 6.2, .785)]) for s in (-1, 1)]; k.tubo([(-.75, .5, 0), (-.25, 1.15, 0), (.5, 1.15, 0), (.0, .45, 0), (-.25, 1.15, 0)], .035, 5, tin=ROJO); k.tubo([(.75, .5, 0), (.45, 1.35, 0), (.7, 1.4, .2)], .03, 5, tin=ROJO); k.tubo([(-.75, .5, 0), (0, .45, 0)], .03, 5, tin=ROJO); k.caja(-.28, 1.25, 0, .35, .07, .16, "goma", sol=False)
def martillo(k): k.cil((0, 0, 0), (0, 2.2, 0), .11, n=8, capa="madera", tin=(1.2, .9, .6)); k.caja(.1, 2.0, 0, 1.3, .42, .42, "metal", (.55, .56, .6), sol=False, brillo=.4)
def taza(k): k.cil((0, 0, 0), (0, 1.3, 0), .5, .7, 14, "yeso", (1.25, 1.2, 1.1), tapas=(True, False)); k.cil((0, 1.1, 0), (0, 1.12, 0), .64, n=14, capa="madera", tin=(.4, .24, .16)); k.aro((.75, .7, 0), (0, 0, 1), .32, .08, 12, 5, "yeso", (1.25, 1.2, 1.1)); k.cil((0, -.1, 0), (0, 0, 0), .95, 1.05, 14, "yeso", (1.25, 1.2, 1.1))
def libro(k): [k.caja(s * .72, .2, .1, 1.4, 1.9, .12, "papeles" if False else "yeso", (1.2, 1.15, 1.0), a=s * .35, sol=False) for s in (-1, 1)]; [k.caja(s * .74, .12, -.02, 1.5, 2.05, .06, "madera", (.7, .25, .2), a=s * .35, sol=False) for s in (-1, 1)]; [k.rect((s * .72 - .5, 1.7 - i * .25, .32), (1.0, 0, 0), (0, .05, 0), "goma", (.4, .4, .4), paso=3) for s in (-1, 1) for i in range(6)]
RECLAMO = [("zapatería", zapato, .8), ("óptica", gafas, 1.0), ("panadería", pan, 1.0), ("dentista", diente, .9), ("música", guitarra, .8), ("peluquería", tijeras, .9), ("heladería", helado, .9), ("cerrajería", llave, 1.0), ("farmacia", farmacia, 1.0), ("barbería", barbero, .9), ("juguetería", oso, 1.0), ("bicicletas", bici, 1.2), ("ferretería", martillo, 1.0), ("cafetería", taza, .9), ("librería", libro, .9)]


def tienda(k, b, que):
    """Casa de vecinos con la tienda abierta en los bajos. que: índice del reclamo"""
    r = k.r; w, d = b["w"], b["d"]; X, Z = w / 2, d / 2; nom, f, es = RECLAMO[que]; viejo = b["ba"] == "viejo"; h0, hf = 3.7, 3.1; nf = int(r.integers(1, 4)) if viejo else int(r.integers(4, 7)); H = h0 + nf * hf; t = tinte(TONO["viejo" if viejo else "bloques"][r.integers(5)]); ca = "viejo" if viejo else ["pisos_a", "pisos_b"][r.integers(2)]; t2 = (1, 1, 1) if ca == "pisos_b" else t
    fachada(k, 0, w, d, h0, nf, hf, ca, t2); fachada(k, 2, w, d, h0, nf, hf, ca, t2); [lisa(k, s, w, d, h0, H - h0, "medianera" if ca == "pisos_b" else "yeso", [c * .93 for c in t2], 4) for s in (1, 3)]; k.choque(0, h0, 0, w, H - h0, d); azotea(k, w, d, H, t, .8); falda(k, w, d)
    fr = tinte(["8a3b2c", "2f5d62", "b98a3a", "4f6b3f", "3d4f74"][r.integers(5)]); p = r.uniform(.28, .72) * w; p = float(np.clip(p, 2.0, w - 2.0)); vit = [(.7, p - 1.0, .5, 2.7)] * (p > 2.3) + [(p + 1.0, w - .7, .5, 2.7)] * (p < w - 2.3); atras = r.random() < .6
    with paso(k, 1.6): cuarto(k, -X, -Z, X, Z, h0, .3, "yeso", "pared", t, (.92, .88, .8), f=vit + [(p - .6, p + .6, 0, 2.5)], t=[(1.0, 2.1, 0, 2.2)] if atras else (), zocalo=(.5, fr)); suelo_c(k, -X + .3, -Z + .3, X - .3, Z - .3); k.rect((-X + .3, h0 - .03, -Z + .3), (w - .6, 0, 0), (0, 0, d - .6), "pared", (.85, .82, .76), paso=2.5)
    for q in vit:          # lo que queda del escaparate
        with k.en(-X + q[0], .5, Z - .15):
            l = q[1] - q[0]; k.caja(l / 2, 2.15, .1, l + .2, .12, .2, "madera", fr, sol=False)
            if r.random() < .45: tablones(k, l, 2.2, 4); k.choque(l / 2, 0, 0, l, 2.2, .15)
            else:
                for _ in range(5): a = r.uniform(.1, .8) * l; P = [(a, 0, 0), (a + r.uniform(.2, .6), 0, 0), (a + r.uniform(0, .4), r.uniform(.3, 1.1), 0)]; [k.pon(P, np.tile([0, 0, s], (3, 1)), [[v[0], v[1]] for v in P], [(0, 1, 2)], "cristal", B, brillo=1, vidrio=True) for s in (1, -1)]
    k.caja(0, 2.95, Z + .12, w - .5, .5, .22, "madera", fr, sol=False, paso=3); toldo(k, 0, 3.55, Z, w - 1, 1.2, [c * 1.25 for c in fr]) if r.random() < .4 else None
    zx = -X + .9 if p > w / 2 else X - .9; caido = r.random() < .22          # el reclamo: de canto sobre la acera, para verlo viniendo; alguno se ha caído
    if caido:
        with k.en(zx * .5, .35, Z + 1.3, r.uniform(-.6, .6), None), k.en(0, 0, 0, R=np.array([[np.cos(1.3), -np.sin(1.3), 0], [np.sin(1.3), np.cos(1.3), 0], [0, 0, 1.0]])): f(k)
    else:
        k.cil((zx, h0 + .25, Z), (zx, h0 + .25, Z + 1.5), .05, n=5, tin=(.2, .2, .2)); k.cil((zx, h0 + 1.8, Z), (zx, h0 + .3, Z + 1.4), .025, n=4, tin=(.2, .2, .2))
        with k.en(zx, h0 + .35, Z + .95, pi / 2):
            with k.en(0, 0, 0, R=np.eye(3) * es): f(k)
    k.caja(-X + 2.2, 0, -Z + 2.6, 2.6, 1.05, .7, "madera", fr); k.mete(-X + 1.6, 1.07, -Z + 2.6, 0); k.caja(-X + 2.9, 1.05, -Z + 2.6, .4, .3, .35, "metal", (.3, .3, .32), sol=False)
    n = max(1, int((w - 5) / 2.6)); [k.estante(X - .8, -Z + 2 + i * 2.5, 2.2, 2.1, .45, 4, -pi / 2, (.6, .48, .36), True, 1) for i in range(max(1, int((d - 4) / 2.7)))]; w > 8 and gondola(k, .2, 0, min(4, d * .35), pi / 2 + r.normal(0, .15), .3, 1)
    if w > 10: k.mesa(-X + 1.3, Z - 2, 1.2, botin=0, a=pi / 2)
    k.mete(-X + .8, .05, -Z + .9, int(r.choice([1, 1, 0, 5] if nom not in ("farmacia",) else [1]))); zona(k, 0, 0, min(w, d) * .4, int(r.integers(1, 3))) if r.random() < .75 else None
    trastos(k, -X + .8, -Z + .8, X - .8, Z - .8, 11)
    if nf and viejo: balcones(k, w, d, h0, nf, hf, r, (.2, .2, .2), p=.3, prof=.6)


HITO = {"hilaturas": hilaturas, "hiper": hiper, "aparcamiento": aparcamiento, "gasolinera": gasolinera, "neumaticos": neumaticos, "cemento": cemento, "naves": naves, "desguace_c": desguace_c, "torre7": lambda k, w, d: torre(k, w, d, "7", 8), "torre9": lambda k, w, d: torre(k, w, d, "9", 9), "torre12": lambda k, w, d: torre(k, w, d, "12", 7),
        "obra": obra, "colegio": colegio, "cine": cine, "comisaria": comisaria, "mercado": mercado, "torre_reloj": torre_reloj, "hotel": hotel, "estacion_t": estacion_t, "bomberos": bomberos, "centro_salud": centro_salud, "cocheras_b": cocheras_b, "deposito": deposito, "villa": villa, "campo": campo, "aduana": aduana, "campamento": campamento}


if __name__ == "__main__":          # comprueba uno a uno
    import sys, time, traceback
    from ciudad_plano import HITOS
    for n, f in HITO.items():
        if len(sys.argv) > 1 and n not in sys.argv[1:]: continue
        k = K(5); k.zonas, k.obst = [], []; t0 = time.time()
        try: f(k, *HITOS[n][3:5]); print("%-14s %6d tri %4d cajas %3d cosas %d zonas  %.1f s" % (n, sum(len(t) for t in k.T), len(k.cajas), len(k.botin), len(k.zonas), time.time() - t0))
        except Exception: print(n, "FALLA"); traceback.print_exc(limit=-2)
    for i in range(len(RECLAMO)):
        k = K(i); k.zonas, k.obst = [], []
        try: tienda(k, dict(w=10, d=12, ba="viejo", lado=1), i); i == 0 and print("tienda", sum(len(t) for t in k.T), len(k.cajas))
        except Exception: print(RECLAMO[i][0], "FALLA"); traceback.print_exc(limit=-2)
    for s in range(3):
        k = K(s); k.zonas, k.obst = [], []; chalet(k, 22, 24, s); print("chalet", sum(len(t) for t in k.T), len(k.cajas))
