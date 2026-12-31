"""El tío genérico (por piezas, para moverlo) y sus manos con guantes, esculpidos con campos de distancia"""
import os, sys, numpy as np
aqui = os.path.dirname(os.path.abspath(__file__))
exec(open(aqui + "/../senor.py").read().split("def tronco(p):")[0])
exec(open(aqui + "/../figuras.py").read().split("# ------------------------------------------------------------ caballo")[0].split("exec(src)")[1])
CAZ, CAZ2 = V(.36, .40, .30), V(.27, .30, .22)          # cazadora
PAN = V(.30, .34, .42); BOT = V(.33, .24, .16); PIEL = V(.80, .58, .44); PELO = V(.20, .14, .10); GUA = V(.66, .50, .30); GOR = V(.62, .22, .14); CAM = V(.80, .76, .66)


def pinta(v, base): return np.tile(np.asarray(base, float), (len(v), 1))


def pon(c, k, col): return c * (1 - k[:, None]) + V(*col) * k[:, None]


# --- tronco: cero en la cintura, mira a +z
def torso(p):
    d = elip(p, (0, .06, .005), (.175, .16, .115)); d = u(d, elip(p, (0, .24, .0), (.180, .20, .122)), .08); d = u(d, elip(p, (0, .355, -.01), (.170, .105, .105)), .07)
    for s in (-1, 1): d = u(d, elip(p, (s * .150, .372, -.005), (.074, .058, .074)), .06); d = u(d, caps(p, (s * .05, .435, -.02), (s * .15, .395, -.01), .040, .042), .04); d = u(d, elip(p, (s * .085, .30, .075), (.085, .075, .045)), .04)
    d = u(d, capas(p, [(0, .43, -.01, .075), (0, .49, .0, .066)], .03), .03)          # cuello vuelto
    d = np.minimum(d, caja(p, (0, -.045, 0), (.172, .030, .118), .025))
    arr = .006 * np.sin(p[..., 1] * 46 + 6 * np.sin(p[..., 0] * 9)) * ss_(p[..., 1], .02, .16) + .004 * np.sin(p[..., 0] * 40 + p[..., 1] * 22)
    d = d - arr * .8
    for s in (-1, 1): d = np.minimum(d, caja(p, (s * .090, .295, .118), (.050, .052, .014), .012))          # bolsillos
    return u(d, caps(p, (0, .02, .118), (0, .44, .098), .009, .009), .008)


def ss_(x, a, b): x = np.clip((x - a) / (b - a), 0, 1); return x * x * (3 - 2 * x)


def p_torso(v):
    c = pinta(v, CAZ); n = ruido(v, 30) * .5 + .5; c *= (.92 + .16 * n)[:, None]
    c = pon(c, ss(.425, .445, v[:, 1]), CAM * .8); c = pon(c, (v[:, 1] < -.012).astype(float), (.20, .15, .10)); c = pon(c, ((np.abs(v[:, 0]) < .022) & (v[:, 1] < -.012) & (v[:, 2] > .1)).astype(float), (.72, .62, .36))
    c = pon(c, ((np.abs(v[:, 0]) < .006) & (v[:, 2] > .05) & (v[:, 1] > 0)).astype(float), (.66, .60, .42)); m = (np.abs(np.abs(v[:, 0]) - .09) < .052) & (np.abs(v[:, 1] - .335) < .014) & (v[:, 2] > .09); return pon(c, m.astype(float), CAZ2)


def cadera(p):
    d = elip(p, (0, .0, -.005), (.172, .13, .125))
    for s in (-1, 1): d = u(d, elip(p, (s * .085, -.075, -.03), (.095, .10, .10)), .05); d = u(d, caps(p, (s * .095, -.04, 0), (s * .1, -.14, .005), .092, .088), .04)
    return d + .004 * np.sin(p[..., 1] * 50 + 5 * np.sin(p[..., 0] * 14))


# --- cabeza: cero en la base del cuello
def cabeza(p):
    d = capas(p, [(0, -.03, -.01, .056), (0, .09, .004, .055)], .02); d = u(d, elip(p, (0, .195, .005), (.076, .108, .096)), .03); d = u(d, elip(p, (0, .125, .045), (.056, .050, .052)), .035)          # cráneo y mandíbula
    d = u(d, elip(p, (0, .092, .078), (.022, .018, .018)), .016)          # barbilla
    d = u(d, capas(p, [(0, .200, .092, .010), (0, .165, .112, .0145)], .01), .012); d = u(d, elip(p, (0, .158, .104), (.021, .010, .013)), .008)          # nariz
    d = u(d, elip(p, (0, .216, .082), (.055, .010, .016)), .014)          # cejas
    for s in (-1, 1):
        d = res(d, elip(p, (s * .031, .197, .098), (.019, .012, .014)), .010); d = u(d, elip(p, (s * .0305, .197, .080), (.0145, .0125, .0125)), .003); d = u(d, elip(p, (s * .046, .163, .066), (.022, .018, .022)), .018); d = np.minimum(d, u(elip(p, (s * .080, .182, -.004), (.010, .030, .018)), elip(p, (s * .080, .160, .002), (.008, .014, .010)), .01))
    d = u(d, elip(p, (0, .126, .094), (.024, .0055, .010)), .005); d = u(d, elip(p, (0, .117, .092), (.020, .0055, .010)), .005); d = res(d, elip(p, (0, .1215, .104), (.024, .0014, .012)), .003)
    r = np.sqrt((p[..., 0] / .086) ** 2 + ((p[..., 1] - .20) / .110) ** 2 + ((p[..., 2] + .012) / .106) ** 2)          # pelo por debajo de la gorra
    pe = np.maximum((r - 1) * .09, np.maximum(p[..., 2] - .035 - .3 * (p[..., 1] - .2), .125 - p[..., 1])); return u(d, pe + .0015 * np.sin(p[..., 0] * 160) * np.sin(p[..., 1] * 120), .006)


def p_cabeza(v):
    c = pinta(v, PIEL); x, y, z = np.abs(v[:, 0]), v[:, 1], v[:, 2]; c = pon(c, .35 * ss(.028, .0, np.hypot(x - .048, y - .158)) * (z > .04), (.78, .42, .34)); c = pon(c, .5 * ss(.02, .0, np.hypot(v[:, 0], y - .165) ) * (z > .10), (.80, .46, .36))
    ba = ss(.150, .118, y + .35 * np.maximum(0, x - .03)) * ss(.0, .03, z) * (1 - ss(.0, .012, .012 - np.abs(y - .1215)) * (x < .022)) * ss(.040, .070, y); c = pon(c, .55 * ba, PELO * 1.4); c = pon(c, ((np.abs(y - .1215) < .0085) & (x < .023) & (z > .085)).astype(float), (.66, .36, .32))
    c = pon(c, ((np.abs(y - .222 - .10 * (x - .03) * -1) < .0055) & (x > .012) & (x < .052) & (z > .070)).astype(float), PELO); e = np.hypot((x - .0305) / .0135, (y - .197) / .0078); c = pon(c, ((e < 1) & (z > .082)).astype(float), (.93, .91, .87)); c = pon(c, ((np.hypot(x - .0305, y - .1965) < .0062) & (z > .082)).astype(float), (.22, .15, .09))
    r = np.sqrt((v[:, 0] / .086) ** 2 + ((y - .20) / .110) ** 2 + ((z + .012) / .106) ** 2); pe = (r > .985) & (z < .037 + .3 * (y - .2)) & (y > .123) & (x < .087); return pon(c, pe.astype(float), PELO)


def gorra(p):
    r = np.sqrt((p[..., 0] / .092) ** 2 + ((p[..., 1] - .222) / .092) ** 2 + ((p[..., 2] + .005) / .120) ** 2); d = np.maximum((r - 1) * .09, .222 - p[..., 1] - .10 * p[..., 2])
    y = p[..., 1] - (.236 - .35 * np.maximum(0, p[..., 2] - .09) - 4.2 * p[..., 0] ** 2); vi = np.maximum(np.abs(y) - .0045, np.maximum(np.hypot(p[..., 0] / .078, (p[..., 2] - .088) / .098) * .08 - .08, .075 - p[..., 2])); d = np.minimum(d, vi * .8); d = u(d, elip(p, (0, .314, -.002), (.010, .006, .010)), .004); return d


def p_gorra(v): c = pinta(v, GOR); f = np.abs(np.sin(np.arctan2(v[:, 0], v[:, 2] + .002) * 3)) < .05; c = pon(c, (f & (v[:, 2] < .09)).astype(float) * .5, GOR * .5); m = (np.hypot(v[:, 0], v[:, 1] - .268) < .024) & (v[:, 2] > .07); return pon(c, m.astype(float), (.92, .86, .70))


# --- extremidades: cero en la articulación de arriba, cuelgan hacia −y
def brazo(p): d = capas(p, [(0, .0, 0, .066), (0, -.14, 0, .058), (0, -.29, 0, .053)], .04); return d + .004 * np.sin(p[..., 1] * 60 + 3 * np.sin(p[..., 0] * 30))


def dedos(p, cierra, abre=0.0):
    """Mano desde la muñeca (0,0,0) hacia −y, palma a +z. cierra 0..1"""
    d = u(elip(p, (0, -.050, .0), (.044, .052, .021)), caps(p, (0, .015, 0), (0, -.03, 0), .034, .034), .02); d = u(d, elip(p, (.030, -.034, .014), (.019, .032, .019)), .015)
    for i, (x, l) in enumerate(((.031, .040), (.0105, .045), (-.010, .042), (-.030, .034))):
        a, q = np.array([x, -.092, .002]), []; an = cierra * .55
        for k, ll in enumerate((l, l * .72, l * .60)):
            b = a + np.array([x * abre * .5, -np.cos(an) * ll, np.sin(an) * ll]); q.append((a, b)); a = b; an += cierra * (1.35 if k == 0 else 1.05)
        for (a, b), r in zip(q, (.0118, .0112, .0102)): d = u(d, caps(p, tuple(a), tuple(b), r, r * .95), .007)
    a = np.array([.036, -.028, .012]); b = a + np.array([.026 - .010 * cierra, -.030, .018 + .012 * cierra]); c = b + np.array([-.004 - .030 * cierra, -.032 + .008 * cierra, .012 + .010 * cierra]); return u(d, u(caps(p, tuple(a), tuple(b), .0148, .0135), caps(p, tuple(b), tuple(c), .0132, .0115), .006), .012)


def ante(p, cierra=.95, abre=0.0):          # codo → muñeca (0,26) → mano
    d = capas(p, [(0, 0, 0, .053), (0, -.09, 0, .050), (0, -.205, 0, .041)], .03) + .003 * np.sin(p[..., 1] * 75 + 3 * np.sin(p[..., 0] * 40)); d = u(d, caps(p, (0, -.200, 0), (0, -.228, 0), .043, .043), .008); q = p - V(0, -.262, 0); m = dedos(q, cierra, abre); m = u(m, capas(p, [(0, -.236, 0, .036), (0, -.268, 0, .036)], .02), .012); return np.minimum(d, m)


def p_ante(v): c = pinta(v, CAZ); c *= (.94 + .12 * (ruido(v, 40) * .5 + .5))[:, None]; g = ss(-.226, -.234, v[:, 1]); c = pon(c, g, GUA); c = pon(c, ((np.abs(v[:, 1] + .245) < .006)).astype(float) * .8, GUA * .55); c = pon(c, ((v[:, 1] > -.232) & (v[:, 1] < -.196)).astype(float), CAZ2); return pon(c, ss(-.35, -.40, v[:, 1]) * .35, GUA * .6)


def muslo(p): return capas(p, [(0, 0, 0, .092), (0, -.18, .006, .080), (0, -.43, .0, .058)], .05) + .005 * np.sin(p[..., 1] * 44 + 4 * np.sin(p[..., 0] * 22))


def pierna(p):
    d = capas(p, [(0, .0, .0, .058), (0, -.14, -.008, .060), (0, -.31, 0, .055)], .03) + .005 * np.sin(p[..., 1] * 60 + 4 * np.sin(p[..., 0] * 25)); b = capas(p, [(0, -.30, 0, .052), (0, -.40, .0, .050)], .02); b = u(b, elip(p, (0, -.412, .035), (.048, .040, .085)), .03); b = u(b, elip(p, (0, -.418, .100), (.044, .032, .050)), .025); b = np.maximum(b, -(p[..., 1] + .452)); su = np.maximum(np.maximum(np.hypot(p[..., 0] / .052, (p[..., 2] - .040) / .118) * .08 - .08, p[..., 1] + .430), -(p[..., 1] + .460)); return np.minimum(np.minimum(d, b), su)


def p_pierna(v): c = pinta(v, PAN); c *= (.92 + .16 * (ruido(v, 34) * .5 + .5))[:, None]; c = pon(c, (v[:, 1] < -.318).astype(float), BOT); c = pon(c, (v[:, 1] < -.428).astype(float), (.10, .09, .08)); return pon(c, ((np.abs(v[:, 0]) < .020) & (v[:, 1] < -.33) & (v[:, 1] > -.405) & (v[:, 2] > .02) & (np.sin(v[:, 1] * 300) > .3)).astype(float), (.72, .66, .5))


def p_muslo(v): c = pinta(v, PAN); return c * (.90 + .20 * (ruido(v, 30) * .5 + .5))[:, None]


# nombre: (campo, color, caja, paso, caras)
PIEZAS = dict(torso=(torso, p_torso, (-.29, -.10, -.17), (.29, .60, .19), .009, 1500), cadera=(cadera, p_muslo, (-.24, -.26, -.18), (.24, .16, .18), .010, 700), cabeza=(cabeza, p_cabeza, (-.11, -.10, -.14), (.11, .33, .15), .0045, 3000), gorra=(gorra, p_gorra, (-.11, .18, -.14), (.11, .34, .21), .0045, 900),
              brazo=(brazo, lambda v: p_ante(v * [1, 0, 1]), (-.09, -.36, -.09), (.09, .09, .09), .008, 400), ante=(ante, p_ante, (-.08, -.44, -.08), (.09, .07, .10), .0036, 2200), mano=(lambda p: ante(p, .22, .5), p_ante, (-.10, -.50, -.08), (.12, .07, .10), .0036, 2200),
              muslo=(muslo, p_muslo, (-.11, -.51, -.11), (.11, .11, .11), .010, 500), pierna=(pierna, p_pierna, (-.08, -.47, -.10), (.08, .08, .18), .0065, 900))


def esculpe(k, n):
    """Deja la pieza n dentro del conjunto k"""
    f, c, lo, hi, h, ca = PIEZAS[n]; v, no, t = malla(f, lo, hi, h, ca); col = np.clip(c(v), 0, 1.0); k.pon(v, no, np.stack([v[:, 0] + v[:, 2], v[:, 1]], 1) / .4, t, "piel", col / .62, brillo=0.0)


if __name__ == "__main__":
    for n in PIEZAS: v, no, t = malla(*PIEZAS[n][:1], *PIEZAS[n][2:]); print(n, len(v), len(t))
