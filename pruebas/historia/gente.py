"""La gente de la historia: cuerpos enteros de una pieza (viajeros y bandidos), esculpidos con campos de distancia, con su textura
pintada punto a punto y pesos para el esqueleto.  python3 gente.py [nombre…]  →  /tmp/gente/*  →  gente.gd  →  modelos/hi_gente.res"""
import os, sys, time, json, numpy as np
aqui = os.path.dirname(os.path.abspath(__file__))
exec(open(aqui + "/../senor.py").read().split("def tronco(p):")[0])
exec(open(aqui + "/../figuras.py").read().split("# ------------------------------------------------------------ caballo")[0].split("exec(src)")[1])
import xatlas
A = np.radians(42.0); HOM = V(.176, 1.430, -.018); CUE = V(0, 1.478, -.020); KC = 1.07          # hombro, base del cuello, tamaño de la cabeza
def ss_(x, a, b): x = np.clip((x - a) / (b - a), 0, 1); return x * x * (3 - 2 * x)
def fbm(v, f, n=3, s=0): return sum(ruido(v + i * 3.7, f * 2.1 ** i, s + i) * .5 ** i for i in range(n))
def al_brazo(p, s):
    q = p * [s, 1, 1] - HOM; c, n = np.cos(A), np.sin(A); return np.stack([q[:, 0] * c + q[:, 1] * n, -q[:, 0] * n + q[:, 1] * c, q[:, 2]], 1)
def a_cabeza(p): return (p - CUE) / KC
def banda(d, g, *cortes):          # una tira pegada encima de otra pieza
    d = d - g
    for c in cortes: d = np.maximum(d, c)
    return d


# ------------------------------------------------------------------ cuerpo y ropa

def tronco(p, ancho=1.0):
    q = p / [ancho, 1, 1]; d = elip(q, (0, 1.300, -.010), (.166, .165, .116)); d = u(d, elip(q, (0, 1.115, .0), (.146, .17, .106)), .08); d = u(d, elip(q, (0, 1.000, -.004), (.160, .10, .118)), .05)
    for s in (-1, 1):
        d = u(d, caps(q, (s * .040, 1.478, -.030), (s * .160, 1.448, -.022), .040, .048), .05); d = u(d, elip(q, (s * .078, 1.335, .066), (.086, .070, .046)), .045); d = u(d, elip(q, (s * .095, 1.30, -.075), (.080, .12, .045)), .05)
    return d


def manga(q, gordo=1.0, hasta=.53, pliega=1.0):
    pts = [(0, .012, 0, .064 * gordo), (0, -.13, 0, .059 * gordo), (0, -.285, 0, .052 * gordo), (0, -.42, 0, .046 * gordo), (0, -.53, 0, .042 * gordo)]; k = [i for i in range(5) if -pts[i][1] <= hasta + 1e-6]; pts = [pts[i] for i in k]
    if -pts[-1][1] < hasta: r = np.interp(hasta, [0, .13, .285, .42, .53], [.064, .059, .052, .046, .042]) * gordo; pts.append((0, -hasta, 0, r))
    d = capas(q, pts, .03); y = q[:, 1]; an = np.arctan2(q[:, 2], q[:, 0])
    co = np.exp(-((y + .285) / .055) ** 2); mu = np.exp(-((y + hasta - .035) / .04) ** 2); d = d - pliega * (.0052 * co * np.sin(y * 150 + 1.6 * np.sin(an + 1)) + .0045 * mu * np.sin(y * 210 + 1.2 * np.sin(an * 2)) + .0024 * np.sin(y * 62 + 2.2 * np.sin(an + .6)) * ss_(-y, .02, .1)); return np.maximum(d, -y - hasta)


def arrugas(p, k=1.0):          # tela de tronco: pliegues que bajan de los hombros y se amontonan en la cintura
    x, y, z = p[:, 0], p[:, 1], p[:, 2]; c = np.exp(-((y - 1.05) / .075) ** 2)
    return k * (.0050 * c * np.sin(y * 118 + 2.4 * np.sin(x * 11 + z * 6)) + .0030 * np.sin((x * .8 + np.abs(y - 1.3) * .5) * 60 + 3 * np.sin(y * 9)) * ss_(y, 1.0, 1.2) + .0018 * fbm(p, 30, 2))


def pernera(p, s, gordo=1.0, baja=.125, bombacho=0.0):
    pts = [(s * .092, .925, -.002, .088 * gordo), (s * .098, .72, .008, .077 * gordo), (s * .100, .495, .004, .061 * gordo + bombacho), (s * .101, .30, -.008, .060 * gordo + bombacho), (s * .102, baja, .0, .062 * gordo)]; d = capas(p, pts, .035)
    y = p[:, 1]; an = np.arctan2(p[:, 2], p[:, 0] - s * .1); ro = np.exp(-((y - .50) / .06) ** 2); ba = np.exp(-((y - baja - .05) / .055) ** 2); d = d - (.0055 * ro * np.sin(y * 130 + 1.8 * np.sin(an + 2)) + .0075 * ba * np.sin(y * 150 + 1.6 * np.sin(an * 1.0 + s)) + .0030 * np.sin(y * 48 + 2.6 * np.sin(an + y * 5)) * ss_(y, .95, .80))
    return np.maximum(d, baja - y)


def pantalon(p, gordo=1.0, baja=.125, bombacho=0.0):
    d = elip(p, (0, .955, -.006), (.152, .085, .114))
    for s in (-1, 1): d = u(d, elip(p, (s * .076, .895, -.050), (.086, .095, .080)), .045)
    for s in (-1, 1): d = u(d, pernera(p, s, gordo, baja, bombacho), .028)
    return np.maximum(d, p[:, 1] - 1.012)


def cinturon(p): r = np.sqrt((p[:, 0] / .164) ** 2 + ((p[:, 2] + .004) / .122) ** 2); return np.maximum(np.abs((r - 1) * .13) - .0065, np.abs(p[:, 1] - .985) - .019)
def hebilla(p): d = caja(p, (0, .985, .122), (.024, .019, .006), .004); return np.maximum(d, -caja(p, (0, .985, .122), (.015, .011, .03), .003))


def botas(p, cana=.25):
    o = None
    for s in (-1, 1):
        q = p * [s, 1, 1] - [.102, 0, 0]; c, n = np.cos(.16), np.sin(.16); q = np.stack([q[:, 0] * c - q[:, 2] * n, q[:, 1], q[:, 0] * n + q[:, 2] * c], 1)
        d = capas(q, [(0, cana, -.006, .054), (0, .12, -.004, .050)], .02); d = u(d, elip(q, (0, .070, .018), (.047, .055, .085)), .03); d = u(d, elip(q, (0, .052, .098), (.047, .040, .060)), .03); d = u(d, elip(q, (0, .060, -.045), (.042, .055, .040)), .02)
        d = d - .0022 * np.sin(q[:, 1] * 160 + 3 * np.sin(q[:, 2] * 30)) * ss_(q[:, 1], .09, .15); d = np.maximum(d, .026 - q[:, 1])
        for k in range(5): y = .108 + k * .026; z = np.interp(y, [.10, .14, .26], [.075, .052, .050]); d = np.minimum(d, caps(q, (-.020, y, z - .004), (.020, y + .008, z - .004), .0042, .0042))
        o = d if o is None else np.minimum(o, d)
    return np.maximum(o, p[:, 1] - cana - .02)


def suelas(p):
    o = None
    for s in (-1, 1):
        q = p * [s, 1, 1] - [.102, 0, 0]; c, n = np.cos(.16), np.sin(.16); q = np.stack([q[:, 0] * c - q[:, 2] * n, q[:, 1], q[:, 0] * n + q[:, 2] * c], 1)
        w = np.interp(q[:, 2], [-.09, -.05, .03, .10, .16], [.030, .044, .043, .052, .030]); d = np.maximum(np.maximum(np.abs(q[:, 0]) - w, np.abs(q[:, 2] - .036) - .124), np.abs(q[:, 1] - .017) - .017); d = np.maximum(d, -(np.maximum(np.abs(q[:, 2] - .012) - .022, q[:, 1] - .012))); d = d - .002 * np.sign(np.sin(q[:, 2] * 260)) * (q[:, 1] < .02)
        o = d if o is None else np.minimum(o, d)
    return o * .8


def dedos(p, cierra, abre=0.0):
    d = u(elip(p, (0, -.050, .0), (.044, .052, .021)), caps(p, (0, .015, 0), (0, -.03, 0), .032, .033), .02); d = u(d, elip(p, (.030, -.034, .014), (.019, .032, .019)), .015)
    for i, (x, l) in enumerate(((.031, .040), (.0105, .045), (-.010, .042), (-.030, .034))):
        a, q = np.array([x, -.092, .002]), []; an = cierra * .55
        for k, ll in enumerate((l, l * .72, l * .60)): b = a + np.array([x * abre * .5, -np.cos(an) * ll, np.sin(an) * ll]); q.append((a, b)); a = b; an += cierra * (1.35 if k == 0 else 1.05)
        for (a, b), r in zip(q, (.0116, .0110, .0100)): d = u(d, caps(p, tuple(a), tuple(b), r, r * .95), .007)
    a = np.array([.036, -.028, .012]); b = a + np.array([.026 - .010 * cierra, -.030, .018 + .012 * cierra]); c = b + np.array([-.004 - .030 * cierra, -.032 + .008 * cierra, .012 + .010 * cierra]); return u(d, u(caps(p, tuple(a), tuple(b), .0145, .0133), caps(p, tuple(b), tuple(c), .0130, .0112), .006), .012)
def a_mano(q): return np.stack([q[:, 2], q[:, 1] + .545, -q[:, 0]], 1)


# ------------------------------------------------------------------ cabeza (cero en la base del cuello)

def cara(p, flaco=0.0, nariz=1.0):
    d = capas(p, [(0, -.045, -.004, .060), (0, .030, .002, .054), (0, .095, .006, .053)], .02); d = u(d, elip(p, (0, .198, -.002), (.0765, .104, .098)), .03); d = u(d, elip(p, (0, .130, .040), (.058 - .006 * flaco, .052, .056)), .035)
    d = u(d, elip(p, (0, .090, .076), (.023, .018, .019)), .018); d = u(d, elip(p, (0, .222, .078), (.058, .012, .020)), .016)          # barbilla y arco de las cejas
    d = u(d, capas(p, [(0, .206, .090, .0085), (0, .184, .102, .0105), (0, .166, .1125, .0135 * nariz)], .012), .010)
    for s in (-1, 1): d = u(d, elip(p, (s * .0125, .160, .103), (.0085, .0078, .0105)), .006); d = res(d, elip(p, (s * .0075, .1525, .108), (.0038, .0035, .0060)), .003)
    for s in (-1, 1):
        d = u(d, elip(p, (s * .050, .168, .062), (.022, .016, .024)), .020); d = u(d, elip(p, (s * .060, .125, .010), (.014, .030, .030)), .020)          # pómulo y quijada
        d = res(d, elip(p, (s * .0315, .199, .100), (.0200, .0125, .015)), .010); d = u(d, elip(p, (s * .0312, .1985, .0795), (.0145, .0135, .0135)), .0015)
        d = u(d, elip(p, (s * .0318, .2075, .0830), (.0175, .0062, .0125)), .004); d = u(d, elip(p, (s * .0312, .1885, .0830), (.0155, .0042, .0110)), .005)          # párpados
        o = u(elip(p, (s * .081, .186, -.006), (.0085, .030, .019)), elip(p, (s * .080, .163, .001), (.0070, .013, .010)), .010); o = res(o, elip(p, (s * .0895, .188, -.001), (.0060, .019, .0105)), .004); d = np.minimum(d, o)
        d = res(d, caps(p, (s * .021, .160, .104), (s * .030, .132, .088), .0015, .0020), .008)          # surco de la nariz a la boca
    d = u(d, elip(p, (0, .1285, .0915), (.0245, .0058, .0105)), .005); d = u(d, elip(p, (0, .1165, .0895), (.0215, .0066, .0110)), .005); return res(d, elip(p, (0, .1228, .1035), (.0255, .0013, .0120)), .003)


def pelo(p, largo=0.0):
    r = np.sqrt((p[:, 0] / .0855) ** 2 + ((p[:, 1] - .200) / .1125) ** 2 + ((p[:, 2] + .010) / .1075) ** 2); d = (r - 1) * .088; d = d + .0022 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 34 + p[:, 1] * 40) - .002
    f = np.maximum(p[:, 2] - .030 - .55 * np.maximum(0, p[:, 1] - .215), (.118 - largo) - p[:, 1]); o = -np.minimum(np.abs(np.hypot((p[:, 1] - .182) / .026, (p[:, 2] + .002) / .017) - 1) * 9, 1) * 0; return np.maximum(d, f) + o


def barba(p, d, tope=.148, larga=0.0):          # d = la cara
    q = d - .0042 - .0030 * ss_(p[:, 1], .15, .11) - larga * ss_(p[:, 1], .13, .08) + .0012 * fbm(p, 210, 2); y, x, z = p[:, 1], np.abs(p[:, 0]), p[:, 2]
    linea = np.interp(x, [0, .012, .030, .050, .068, .085], [.1455, .1445, .1330, .1300, .150, .185]); bajo = np.interp(z, [-.01, .02, .05, .09], [.128, .100, .082, .070]) - larga * 1.2
    bo = elip(p, (0, .1215, .098), (.0225, .0085, .03)); return np.maximum(np.maximum(np.maximum(q, (y - linea) * .8), (bajo - y) * .8), np.maximum(-.004 - z, -bo))
def bigote(p): d = None; return np.minimum(*[capas(p, [(s * .003, .1435, .1085, .0065), (s * .018, .1405, .1010, .0072), (s * .034, .1290, .0880, .0045), (s * .038, .118, .083, .0025)], .006) + .0012 * np.sin(p[:, 0] * 420) for s in (-1, 1)])


def gorra(p):
    r = np.sqrt((p[:, 0] / .093) ** 2 + ((p[:, 1] - .222) / .098) ** 2 + ((p[:, 2] + .008) / .118) ** 2); d = np.maximum((r - 1) * .092, .219 - p[:, 1] - .06 * p[:, 2]); d = d - .0010 * (np.abs(np.sin(np.arctan2(p[:, 0], p[:, 2]) * 3)) < .06)
    y = p[:, 1] - (.238 - .30 * np.maximum(0, p[:, 2] - .085) - 3.6 * p[:, 0] ** 2); vi = np.maximum(np.abs(y) - .0046, np.maximum(np.hypot(p[:, 0] / .080, (p[:, 2] - .082) / .108) * .085 - .085, .070 - p[:, 2])); d = np.minimum(d, vi * .8); return u(d, elip(p, (0, .320, -.006), (.010, .006, .010)), .004)
def sombrero(p):
    x, y, z = p[:, 0], p[:, 1], p[:, 2] + .004; r = np.hypot(x / 1.0, z / 1.06); ala = y - (.236 + 2.6 * x * x - .55 * np.maximum(0, np.abs(z) - .10) + .004 * np.sin(np.arctan2(x, z) * 5)); d = np.maximum(np.abs(ala) - .0042, np.maximum(r - .172, .080 - r)); a = np.sqrt((x / .0905) ** 2 + (z / .112) ** 2); h = np.clip((y - .23) / .115, 0, 1); co = np.maximum((a - (1 - .16 * h ** 2)) * .09, np.maximum(y - .345 + .028 * np.exp(-(x / .022) ** 2) * ss_(-z, -.10, .06) + 3.2 * x * x, .222 - y)); return np.minimum(d * .8, co * .85)
def cinta(p): z = p[:, 2] + .004; a = np.sqrt((p[:, 0] / .0905) ** 2 + (z / .112) ** 2); return np.maximum(np.abs((a - 1) * .095) - .0055, np.abs(p[:, 1] - .250) - .012)
def panuelo(p):          # atado a la cabeza, con el nudo detrás
    r = np.sqrt((p[:, 0] / .090) ** 2 + ((p[:, 1] - .212) / .108) ** 2 + ((p[:, 2] + .008) / .114) ** 2); d = (r - 1) * .092 - .0016 * np.sin(p[:, 1] * 150 + 3 * p[:, 2] * 40); d = np.maximum(d, .222 - .22 * (p[:, 2] + .05) * -1 - p[:, 1] - .03 * (p[:, 2] < 0)); d = u(d, elip(p, (0, .190, -.120), (.017, .014, .012)), .006)
    for s in (-1, 1): d = np.minimum(d, u(d, elip(p, (s * .022, .150, -.128 - .006 * s), (.012, .042, .0045)), .006))
    return d
def gafas(p, alto=.200):
    d = None
    for s in (-1, 1): q = p - V(s * .034, alto, .0935 + (.018 if alto > .23 else 0)); c, n = np.cos(.26 * s), np.sin(.26 * s); q = np.stack([q[:, 0] * c - q[:, 2] * n, q[:, 1], q[:, 0] * n + q[:, 2] * c], 1); a = np.maximum(np.abs(np.hypot(q[:, 0] / 1.05, q[:, 1]) - .0255) - .0050, np.abs(q[:, 2]) - .0125); d = a if d is None else np.minimum(d, a)
    d = np.minimum(d, caps(p, (-.010, alto, .100 + (.018 if alto > .23 else 0)), (.010, alto, .100 + (.018 if alto > .23 else 0)), .0045, .0045)); return d
def cristales(p, alto=.200):
    d = None
    for s in (-1, 1): q = p - V(s * .034, alto, .0945 + (.018 if alto > .23 else 0)); c, n = np.cos(.26 * s), np.sin(.26 * s); q = np.stack([q[:, 0] * c - q[:, 2] * n, q[:, 1], q[:, 0] * n + q[:, 2] * c], 1); a = np.maximum(np.hypot(q[:, 0] / 1.05, q[:, 1]) - .0225, np.abs(q[:, 2]) - .0060); d = a if d is None else np.minimum(d, a)
    return d
def goma(p, alto=.200, e=0.0): r = np.sqrt((p[:, 0] / (.0835 + e)) ** 2 + ((p[:, 2] + .006) / (.1055 + e)) ** 2); return np.maximum(np.maximum(np.abs((r - 1) * .09) - .0042, np.abs(p[:, 1] - alto) - .0125), p[:, 2] - .070)
def embozo(p, d):          # pañuelo de bandido: tapa nariz y boca y cuelga en pico
    x, y, z = p[:, 0], p[:, 1], p[:, 2]; q = d - .0075 - .010 * ss_(y, .14, .08) * ss_(z, .0, .06) + .0022 * np.sin(y * 170 + 60 * np.abs(x)); q = np.maximum(q, np.maximum(y - .181 - .10 * np.maximum(0, .05 - z), (.052 + .55 * np.abs(x) - .35 * np.maximum(0, .06 - z)) - y)); nu = np.minimum(elip(p, (0, .150, -.108), (.020, .015, .013)), np.minimum(elip(p, (.022, .115, -.112), (.012, .036, .005)), elip(p, (-.020, .110, -.114), (.011, .040, .005)))); return np.minimum(np.maximum(q, -.100 - z), nu)
def bufanda(p): a = np.arctan2(p[:, 0], p[:, 2]); r = np.hypot(p[:, 0] / 1.06, p[:, 2] + .002); y = p[:, 1] - .030 - .010 * np.cos(a); return (np.sqrt(((r - .068) / 1.15) ** 2 + (y / 1.25) ** 2) - .026 + .0050 * np.sin(y * 170 + a * 3 + 2 * np.sin(a * 2))) * .8
def casco(p):
    r = np.sqrt((p[:, 0] / .108) ** 2 + ((p[:, 1] - .205) / .128) ** 2 + ((p[:, 2] + .006) / .132) ** 2); d = np.maximum((r - 1) * .11, .150 + .25 * np.maximum(0, p[:, 2] + .02) - p[:, 1]); d = np.maximum(d, -np.maximum(np.maximum(np.abs(p[:, 0]) - .070, p[:, 1] - .232), .04 - p[:, 2])); vi = np.maximum(np.abs(p[:, 1] - (.252 - .25 * np.maximum(0, p[:, 2] - .10) - 2.2 * p[:, 0] ** 2)) - .005, np.maximum(np.hypot(p[:, 0] / .085, (p[:, 2] - .10) / .085) * .08 - .08, .09 - p[:, 2])); return np.minimum(d, vi * .8)


# ------------------------------------------------------------------ colores

def liso(col, f=26, k=.10, ta=0.0):
    col = np.asarray(col, float)
    def c(p, n): return np.clip(col[None] * (1 + k * fbm(p, f, 3)[:, None] + .5 * k * fbm(p, f * 5, 2)[:, None]), 0, 1), np.full(len(p), ta)
    return c
def pon(c, k, col): return c * (1 - k[:, None]) + np.asarray(col, float)[None] * k[:, None]
def tela(col, cos=None, ta=1.0, trama=0.0, sucio=(.52, .40, .26), suc=.45):
    """Tela con costuras (cos: función p→distancia a la costura), trama y polvo del camino"""
    col = np.asarray(col, float)
    def c(p, n):
        o = col[None] * (1 + .10 * fbm(p, 22, 3)[:, None]); o = o * (1 + .05 * fbm(p, 190, 2))[:, None] if trama == 0 else o * (1 + trama * np.sin((p[:, 0] + p[:, 2]) * 520 + p[:, 1] * 520))[:, None]; t = np.full(len(p), ta)
        if cos is not None: e = cos(p); o = pon(o, .55 * np.exp(-(e / .0016) ** 2), col * .45); o = pon(o, .55 * (np.abs(e - .0055) < .0011) * (np.sin((p[:, 0] + p[:, 1] + p[:, 2]) * 620) > -.2), np.minimum(1, col * 1.7 + .08))
        s = suc * np.clip(ss_(p[:, 1], .95, .05) * .9 + .35 * np.maximum(0, fbm(p, 7, 3, 4)), 0, 1); return pon(o, s, sucio), t * (1 - s * .7)
    return c
def cuero(col, ta=0.0, gasta=.5):
    col = np.asarray(col, float)
    def c(p, n): o = col[None] * (1 + .14 * fbm(p, 34, 3)[:, None] + .08 * np.abs(fbm(p, 120, 2))[:, None]); g = gasta * np.clip(fbm(p, 14, 3, 2) * 1.2 - .1, 0, 1); return np.clip(pon(o, g, np.minimum(1, col * 1.7 + .05)), 0, 1), np.full(len(p), ta) * (1 - g)
    return c
def piel_c(tono, canas=0.0, pelo_c=(.16, .11, .08), sucia=0.0, sombra=.45):
    T = np.asarray(tono, float)
    def c(p, n):
        q = a_cabeza(p); x, y, z = np.abs(q[:, 0]), q[:, 1], q[:, 2]; o = T[None] * (1 + .045 * fbm(p, 60, 3)[:, None]); ro = np.array([T[0] * 1.02, T[1] * .74, T[2] * .68])
        o = pon(o, .45 * np.exp(-(((x - .050) / .018) ** 2 + ((y - .160) / .016) ** 2)) * (z > .03), ro); o = pon(o, .50 * np.exp(-((q[:, 0] / .013) ** 2 + ((y - .165) / .012) ** 2)) * (z > .09), ro); o = pon(o, .45 * (x > .078) * (y > .14), ro); o = pon(o, .22 * np.exp(-((y - .24) / .02) ** 2) * (z > .05), ro)
        o = pon(o, .42 * np.exp(-(((x - .031) / .021) ** 2 + ((y - .1985) / .0145) ** 2)) * (z > .06), T * [.55, .42, .40])          # cuenca del ojo
        bb = ss_(y, .152, .120) * ss_(z, -.02, .03) * ss_(y, .035, .070); o = pon(o, sombra * bb * (.75 + .25 * np.sign(np.sin(x * 1500) * np.sin(y * 1500))), np.asarray(pelo_c) * 1.6 + .08)
        la = (np.abs(y - .1235) < .0095 - .006 * (x / .025) ** 2) & (x < .0245) & (z > .085); o = pon(o, la * .85, T * [.80, .50, .48]); o = pon(o, ((np.abs(y - .1230) < .0011) & (x < .0245) & (z > .083)).astype(float) * .85, T * .22)
        ce = (np.abs(y - (.2245 - .10 * np.maximum(0, x - .040) + .06 * np.minimum(0, x - .024))) < .0050 - .035 * np.maximum(0, x - .042)) & (x > .0105) & (x < .058) & (z > .055); o = pon(o, ce * (.75 + .25 * np.sin(x * 1100 + y * 500)), np.asarray(pelo_c) * (1 - canas) + .62 * canas)
        # los ojos: blanco, iris, pupila, brillo y la raya de las pestañas
        ex, ey = x - .0312, y - .1984; ab = (.0066 * np.sqrt(np.clip(1 - (ex / .0142) ** 2, 0, 1))); e = (np.abs(ey) < ab) & (z > .075) & (np.abs(ex) < .0142); o = pon(o, e.astype(float), (.90, .87, .82)); o = pon(o, (e & (np.hypot(ex, ey + .0002) < .0064)).astype(float), (.26, .17, .09)); o = pon(o, (e & (np.hypot(ex, ey) < .0030)).astype(float), (.03, .02, .02)); o = pon(o, (e & (np.hypot(q[:, 0] - np.sign(q[:, 0]) * .0312 - .0022, ey - .0024) < .0014)).astype(float), (1, 1, 1))
        pe = (np.abs(ey - ab) < .0011) & (np.abs(ex) < .0150) & (z > .072); o = pon(o, pe * .9, (.07, .05, .04))
        if sucia: o = pon(o, sucia * np.clip(fbm(p, 24, 3, 7) + .15, 0, 1), (.30, .21, .14))
        return np.clip(o, 0, 1), np.zeros(len(p))
    return c
def piel_z(tono=(.50, .53, .42), ojera=.8, sucia=.5, pelo_c_=(.10, .08, .06)):
    """Piel de los que no se han ido del pueblo: gris verdosa, con venas, los ojos blancos y la boca negra"""
    b = piel_c(tono, 0, pelo_c_, sucia, .15); T = np.asarray(tono, float)
    def c(p, n):
        o, t = b(p, n); q = a_cabeza(p); x, y, z = np.abs(q[:, 0]), q[:, 1], q[:, 2]; cab = p[:, 1] > 1.50
        v = np.abs(fbm(p, 34, 3, 11)); o = pon(o, .42 * np.exp(-(v / .05) ** 2), T * [.55, .58, .72]); m = np.clip(fbm(p, 15, 3, 21) * 1.5 - .35, 0, 1); o = pon(o, .55 * m, (.25, .17, .15)); o = pon(o, .30 * np.clip(fbm(p, 9, 2, 31), 0, 1), T * [.72, .80, .60])
        o = pon(o, cab * ojera * np.exp(-(((x - .032) / .024) ** 2 + ((y - .196) / .020) ** 2)) * (z > .05), (.10, .07, .07))
        ex, ey = x - .0312, y - .1984; ab = .0066 * np.sqrt(np.clip(1 - (ex / .0142) ** 2, 0, 1)); e = (np.abs(ey) < ab) & (z > .070) & (np.abs(ex) < .0142); o = pon(o, e * cab * 1.0, (.90, .90, .78)); o = pon(o, (e & (np.hypot(ex, ey) < .0042)) * cab * .55, (.55, .62, .60)); o = pon(o, (e & (np.hypot(ex, ey) < .0016)) * cab * .9, (.10, .10, .10))
        bo = cab * np.exp(-((x / .034) ** 2 + ((y - .116) / .026) ** 2)) * (z > .055); o = pon(o, .80 * bo * np.clip(.75 + .6 * fbm(p, 70, 2, 3), 0, 1), (.13, .05, .045)); return np.clip(o, 0, 1), t
    return c
def rotos(f, s, um=.42, fr=13):          # la misma prenda, con agujeros y los bajos comidos
    def g(p): return np.maximum(f(p), (fbm(p * [1, .8, 1], fr, 2, s) - um) * .045)
    return g
def mugre(c0, s, col=(.16, .09, .07), k=.6):
    def c(p, n): o, t = c0(p, n); m = np.clip(fbm(p, 9, 3, s) * 1.7 - .25, 0, 1); o = pon(o, k * m, col); return o, t * (1 - .5 * m)
    return c
def boca(p): return elip(p, (0, .114, .098), (.0200, .0165, .026))


def pelo_c(col): return lambda p, n: (np.clip(np.asarray(col, float)[None] * (1 + .16 * np.sin(np.arctan2(p[:, 0], p[:, 2] + .02) * 90 + p[:, 1] * 160 + 3 * fbm(p, 30, 2)) + .28 * fbm(p, 120, 2) + .15 * fbm(p, 25, 2))[:, None], 0, 1), np.zeros(len(p)))
def bota_c(col): 
    def c(p, n): o, t = cuero(col, 0, .4)(p, n); s = .6 * ss_(p[:, 1], .16, .03) + .25 * np.clip(fbm(p, 20, 2), 0, 1); la = (np.abs(np.abs(p[:, 0]) - .108) < .026) & (np.sin((p[:, 1] - .108) * 2 * np.pi / .026) > .72) & (p[:, 2] > .035) & (p[:, 1] > .1); return pon(pon(o, la * .8, (.70, .62, .46)), s, (.50, .38, .25)), t
    return c
def cuadros(a, b, ta=0.0):
    def c(p, n): x, y = p[:, 0] + .4 * p[:, 2], p[:, 1]; k = .5 * (np.sin(x * 150) > .1) + .5 * (np.sin(y * 150) > .1); o = pon(np.tile(np.asarray(a, float), (len(p), 1)), k, b); return np.clip(o * (1 + .08 * fbm(p, 60, 2))[:, None], 0, 1), np.full(len(p), ta)
    return c


# ------------------------------------------------------------------ figuras: listas de piezas (nombre, campo, color, hueso de grupo, brillo, caja)

T_ = (-.36, .86, -.36, .36, 1.62, .30); B_ = (-.80, .85, -.20, .80, 1.62, .20); P_ = (-.27, .0, -.20, .27, 1.06, .24); H_ = (-.24, 1.40, -.24, .24, 1.92, .24)


def figura(n):
    F = {}; s2 = (-1, 1)
    def mete(nom, f, col, gr, bri=0.0, ca=T_): F[nom] = (f, col, gr, bri, ca)
    cab = lambda f: (lambda p: f(a_cabeza(p)) * KC)
    def brazos(f): return lambda p: np.minimum(f(al_brazo(p, 1)), f(al_brazo(p, -1)))
    def chaqueta(col, ancho=1.0, largo=.925, abre=(.010, .080), manga_h=.53, gordo=1.0, cos=None, colf=None, solapa=True, k=1.0, mang=True):
        base = lambda p: tronco(p, ancho) - .006 - arrugas(p, k)
        def f(p):
            d = np.maximum(base(p), largo - p[:, 1])
            if mang:
                for s in s2: d = u(d, manga(al_brazo(p, s), gordo, manga_h), .035)
            else:
                for s in s2: d = np.maximum(d, -(al_brazo(p, s)[:, 1] * -1 - .035) * -1 if False else al_brazo(p, s)[:, 1] * -1 - .055)
            if abre: w = np.interp(p[:, 1], [largo, 1.15, 1.32, 1.46], [abre[0] * 1.6, abre[0], abre[1] * .55, abre[1]]); d = res(d, np.maximum(np.abs(p[:, 0]) - w, .03 - p[:, 2]), .006)
            d = np.maximum(d, -(np.sqrt((p[:, 0] / .072) ** 2 + ((p[:, 2] + .010) / .070) ** 2) * .07 - .07) - 9 * (p[:, 1] < 1.44)); return d
        cc = cos or (lambda p: np.minimum(np.abs(np.abs(p[:, 0]) - .012), np.minimum(np.abs(p[:, 1] - largo - .02), np.abs(np.abs(p[:, 0]) - .118 - .02 * np.sin(p[:, 1] * 9)) + (p[:, 1] < 1.0)))); mete("chaqueta", f, colf or tela(col, cc), "ropa", 0.0, B_)
        if solapa:
            def cu(p): r = np.sqrt((p[:, 0] / .080) ** 2 + ((p[:, 2] + .012) / .078) ** 2); h = p[:, 1] - 1.462 - .10 * np.maximum(0, -p[:, 2] - .0) ; d = np.maximum(np.abs((r - 1 - .35 * np.maximum(0, h)) * .079) - .0075, np.abs(h - .012) - .034); return np.maximum(d, -np.maximum(np.abs(p[:, 0]) - .020 - .8 * np.maximum(0, p[:, 1] - 1.46), .0 - p[:, 2]))
            mete("cuello", cu, colf or tela(np.asarray(col) * .92, None), "pecho")
        return base
    def camiseta(col, base, colf=None):
        def f(p): d = base(p) + .012; d = np.maximum(d, .955 - p[:, 1]); r = np.sqrt((p[:, 0] / .066) ** 2 + ((p[:, 2] + .004) / .072) ** 2) * .07 - .07; return np.maximum(d, -np.maximum(r, 1.448 - p[:, 1]))
        mete("camiseta", f, colf or tela(col, None, 0.0, suc=.3), "pecho")
    def pantalones(col, gordo=1.0, bolsas=True, bajo=.125, bomb=0.0, rod=None):
        def f(p):
            d = pantalon(p, gordo, bajo, bomb)
            if bolsas:
                for s in s2: b = caja(p, (s * (.170 * gordo), .665, .002), (.013, .072, .058), .010); b = np.minimum(b, caja(p, (s * (.174 * gordo), .728, .002), (.014, .018, .061), .006)); d = np.minimum(d, b)
            return d
        cc = lambda p: np.minimum(np.abs(np.abs(np.abs(p[:, 0]) - .100) * 0 + p[:, 2] - .002) + (np.abs(p[:, 0]) < .1), np.abs(p[:, 1] - bajo - .018)); mete("pantalon", f, tela(col, cc, 0.0, suc=.75), "ropa", 0.0, P_)
        if rod is not None:
            def r(p): o = None; 
            def r(p):
                o = None
                for s in s2: q = p - V(s * .100, .500, .002); d = np.maximum(np.abs(np.hypot(q[:, 0], q[:, 2]) - .070) - .0065, np.abs(q[:, 1]) - .058); d = u(d, elip(q, (0, 0, .066), (.040, .050, .014)), .006); d = np.maximum(d, -.045 - q[:, 2]); o = d if o is None else np.minimum(o, d)
                return o
            mete("rodillas", r, cuero(rod), "ropa", 0.0, P_)
        mete("cinto", cinturon, cuero((.20, .13, .08)), "ropa", .05); mete("hebilla", hebilla, liso((.72, .62, .38), 60, .1), "ropa", .5)
    def calza(col, cana=.25): mete("botas", lambda p: botas(p, cana), bota_c(col), "ropa", .06, P_); mete("suelas", suelas, liso((.10, .09, .08), 40, .2), "ropa", 0.0, P_)
    def manos(col, cierra, guante=True):
        c = cuero(col, 0, .3) if guante else piel_c(col, sucia=.35)
        def f(q): h = dedos(a_mano(q), cierra, .25); return u(h, capas(q, [(0, -.495, 0, .040 if guante else .031), (0, -.555, 0, .034 if guante else .030)], .02), .012)
        mete("manos", brazos(f), c, "ropa", 0.0, B_)
    def desnudos(tono): mete("brazos", brazos(lambda q: u(capas(q, [(0, 0, 0, .054), (0, -.10, .004, .052), (0, -.20, .003, .045), (0, -.285, 0, .040), (0, -.36, .003, .042), (0, -.50, 0, .029)], .035), elip(q, (0, -.11, .022), (.034, .070, .028)), .02)), piel_c(tono, sucia=.3), "ropa", 0.0, B_)
    def cabeza(tono, pc, flaco=0.0, nariz=1.0, sucia=0.0, canas=0.0, somb=.45): mete("cara", cab(lambda q: cara(q, flaco, nariz)), piel_c(tono, canas, pc, sucia, somb), "cabeza", .03, H_)
    def mochila(col, rollo, base):
        def f(p): d = caja(p, (0, 1.245, -.200), (.105, .135, .045), .040); d = u(d, caja(p, (0, 1.365, -.200), (.112, .035, .055), .030), .012); d = np.minimum(d, caja(p, (0, 1.180, -.262), (.072, .062, .022), .018)); return d - .0025 * fbm(p, 26, 2)
        mete("mochila", f, tela(col, lambda p: np.minimum(np.abs(p[:, 1] - 1.330), np.abs(np.abs(p[:, 0]) - .085)), 0.0, suc=.3), "pecho", 0.0)
        mete("rollo", lambda p: np.maximum(np.hypot(p[:, 1] - 1.448, p[:, 2] + .205) - .050 - .0025 * np.sin(np.arctan2(p[:, 1] - 1.448, p[:, 2] + .205) * 5 + 40 * np.hypot(p[:, 1] - 1.448, p[:, 2] + .205)), np.abs(p[:, 0]) - .165), tela(rollo, None, 0.0, suc=.3), "pecho")
        def c(p): o = None; 
        def c(p):
            o = None; b = base(p)
            for s in s2: d = banda(b, .0125, np.abs(np.abs(p[:, 0]) - .108) - .018, 1.15 - p[:, 1]); o = d if o is None else np.minimum(o, d)
            o = np.minimum(o, banda(b, .0115, np.abs(p[:, 1] - 1.165 - .10 * np.clip(-p[:, 2] - .02, -.12, .12)) - .013, .092 - np.abs(p[:, 0]), .02 - p[:, 1] * 0 - 1))
            for x in (-.09, .09): o = np.minimum(o, np.maximum(np.abs(np.hypot(p[:, 1] - 1.448, p[:, 2] + .205) - .052) - .003, np.abs(p[:, 0] - x) - .010))
            return o
        mete("correas", c, cuero((.27, .17, .10)), "pecho")
    PELO, CANO, RUB = (.13, .09, .065), (.52, .50, .47), (.46, .31, .16)
    if n == "viajero":          # el de siempre: cazadora de lona, gorra y barba de días
        b = chaqueta((.60, .57, .46), cos=None); camiseta((.72, .68, .58), b); pantalones((.27, .30, .36)); calza((.33, .22, .13)); manos((.55, .39, .20), .45); cabeza((.78, .56, .42), PELO); mochila((.42, .33, .20), (.50, .22, .15), b)
        mete("pelo", cab(pelo), pelo_c(PELO), "cabeza", 0, H_); mete("barba", cab(lambda q: barba(q, cara(q))), pelo_c(PELO), "cabeza", 0, H_); mete("gorra", cab(gorra), tela((.60, .20, .12), lambda p: np.abs(np.sin(np.arctan2(p[:, 0], p[:, 2] + .03) * 3)) * .03, 0.0, suc=.25), "cabeza", 0, H_)
    if n == "veterano":          # cuero, sombrero de ala y bigote
        b = chaqueta((.33, .20, .12), 1.03, .90, (.022, .085), colf=cuero((.44, .28, .17), 0.6, .35)); camiseta((.62, .60, .55), b, cuadros((.50, .12, .09), (.72, .64, .50))); pantalones((.42, .36, .26), 1.03, False, rod=(.24, .16, .10)); calza((.22, .14, .09), .30); manos((.70, .49, .36), .45, False); cabeza((.72, .50, .37), CANO, .3, 1.12, canas=1.0); mochila((.30, .34, .26), (.60, .50, .34), b)
        mete("pelo", cab(lambda q: pelo(q, .02)), pelo_c(CANO), "cabeza", 0, H_); mete("bigote", cab(bigote), pelo_c(CANO), "cabeza", 0, H_); mete("sombrero", cab(sombrero), cuero((.44, .32, .20), 0, .4), "cabeza", 0, H_); mete("cinta", cab(cinta), cuero((.16, .10, .07)), "cabeza", 0, H_)
    if n == "mecanico":          # chaleco, brazos al aire, pañuelo y gafas en la frente
        b = chaqueta((.40, .44, .46), 1.03, .935, (.030, .100), mang=False, solapa=False); camiseta((.80, .77, .70), b); desnudos((.60, .40, .27)); pantalones((.36, .33, .27), 1.02); calza((.27, .20, .14)); manos((.24, .20, .17), .45); cabeza((.60, .40, .27), (.06, .05, .045), -.3, 1.05); mochila((.26, .30, .36), (.30, .36, .30), b)
        mete("barba", cab(lambda q: barba(q, cara(q), .15, .012)), pelo_c((.06, .05, .045)), "cabeza", 0, H_); mete("panuelo", cab(panuelo), cuadros((.46, .10, .08), (.70, .62, .50)), "cabeza", 0, H_); mete("gafas", cab(lambda q: gafas(q, .248)), cuero((.16, .13, .11)), "cabeza", .1, H_); mete("cristales", cab(lambda q: cristales(q, .248)), liso((.20, .13, .05), 30, .2), "cabeza", .9, H_); mete("goma", cab(lambda q: goma(q, .248, .008)), cuero((.12, .10, .09)), "cabeza", 0, H_)
    if n == "bandido":          # el del tubo: chaleco roto, hombrera de neumático, embozo y gafas
        b = chaqueta((.30, .22, .15), 1.05, .90, (.030, .095), mang=False, solapa=False, colf=cuero((.34, .23, .15), 0, .6)); camiseta((.38, .33, .27), b); desnudos((.66, .45, .32)); pantalones((.26, .22, .18), 1.05, True, rod=(.16, .13, .11)); calza((.18, .13, .10), .28); manos((.20, .15, .11), .92); cabeza((.66, .45, .32), PELO, .2, 1.0, .5)
        F["chaqueta"] = (F["chaqueta"][0], F["chaqueta"][1], "ropa", 0.0, B_)
        mete("vendas", brazos(lambda q: np.maximum(capas(q, [(0, -.32, 0, .046), (0, -.50, 0, .036)], .02) - .0022 * np.sign(np.sin(q[:, 1] * 210 + np.arctan2(q[:, 2], q[:, 0]))), np.maximum(-.50 - q[:, 1], q[:, 1] + .33))), tela((.60, .54, .42), None, 0.0), "ropa", 0, B_)
        def hom(p): q = al_brazo(p, -1); w = np.hypot(q[:, 1] + .02, q[:, 2]); d = np.abs(np.sqrt((q[:, 0] / .092) ** 2 + (q[:, 1] + .015) ** 2 / .115 ** 2 + (q[:, 2] / .100) ** 2) - 1) * .09 - .013; d = d - .0045 * np.sign(np.sin(np.arctan2(q[:, 2], q[:, 0] + .02) * 14 + np.sign(np.sin(q[:, 1] * 120)) * .8)); return np.maximum(np.maximum(d, -.030 - q[:, 0] - .5 * (q[:, 1] + .02)), -.105 - q[:, 1])
        mete("hombrera", hom, liso((.12, .115, .11), 40, .25), "hombro", .05, B_); mete("bandolera", lambda p: banda(b(p), .012, np.abs(p[:, 0] * .72 + (p[:, 1] - 1.24) * .70) - .026, .95 - p[:, 1]), lambda p, n: (pon(cuero((.26, .17, .10))(p, n)[0], ((np.sin((p[:, 0] * -.70 + p[:, 1] * .72) * 230) > .0) & (np.abs(p[:, 0] * .72 + (p[:, 1] - 1.24) * .70) < .017) & (p[:, 2] > 0)).astype(float), (.70, .54, .26)), np.zeros(len(p))), "pecho", .1)
        mete("pelo", cab(lambda q: pelo(q, .0)), pelo_c(PELO), "cabeza", 0, H_); mete("embozo", cab(lambda q: embozo(q, cara(q, .2))), cuadros((.36, .08, .06), (.52, .43, .33)), "cabeza", 0, H_); mete("gafas", cab(gafas), cuero((.15, .12, .10)), "cabeza", .1, H_); mete("cristales", cab(cristales), liso((.42, .20, .05), 30, .2), "cabeza", .9, H_); mete("goma", cab(goma), cuero((.12, .10, .09)), "cabeza", 0, H_); mete("casco", cab(panuelo), tela((.22, .20, .17), None, 0.0, suc=.4), "cabeza", 0, H_)
    if n == "tirador":          # el del rifle: guardapolvo largo, bufanda y sombrero
        b = chaqueta((.52, .44, .33), 1.04, .92, (.020, .080), solapa=False, colf=tela((.55, .46, .34), lambda p: np.abs(np.abs(p[:, 0]) - .02), 0.0)); camiseta((.30, .26, .22), b); pantalones((.24, .22, .21), 1.02, False); calza((.20, .14, .10), .34); manos((.26, .18, .12), .80); cabeza((.62, .43, .31), PELO, .6, 1.1, .5)
        def fal(p):
            y = p[:, 1]; k = np.clip((1.0 - y) / .52, 0, 1); an = np.arctan2(p[:, 0], p[:, 2]); r = np.sqrt((p[:, 0] / (.168 + .075 * k)) ** 2 + ((p[:, 2] + .010 + .030 * k) / (.126 + .090 * k)) ** 2); d = (np.abs(r - 1 - .05 * k * np.sin(an * 9 + 1.5 * np.sin(an * 2))) * (.13 + .06 * k)) - .0058; bajo = .47 + .035 * np.sin(an * 11) * np.sin(an * 5 + 1) + .02 * np.sin(an * 23); return np.maximum(np.maximum(d, np.maximum(y - 1.01, bajo - y)), -np.maximum(np.abs(p[:, 0]) - .030 - .085 * k, -p[:, 2])) * .8
        mete("faldon", fal, tela((.55, .46, .34), None, 0.0, suc=.8), "faldon", 0, (-.32, .40, -.34, .32, 1.05, .30)); mete("pelo", cab(lambda q: pelo(q, .035)), pelo_c(PELO), "cabeza", 0, H_); mete("bufanda", cab(bufanda), tela((.46, .16, .11), None, 0.0, suc=.3), "pecho", 0, H_); mete("embozo", cab(lambda q: embozo(q, cara(q, .6, 1.1))), tela((.46, .16, .11), None, 0.0, suc=.3), "cabeza", 0, H_)
        mete("sombrero", cab(sombrero), cuero((.23, .17, .12), 0, .5), "cabeza", 0, H_); mete("cinta", cab(cinta), cuero((.50, .40, .24)), "cabeza", 0, H_); mete("canana", lambda p: np.maximum(np.abs((np.sqrt((p[:, 0] / .172) ** 2 + ((p[:, 2] + .004) / .130) ** 2) - 1) * .14) - .009, np.abs(p[:, 1] - .965 + .12 * p[:, 0]) - .022), lambda p, n: (pon(cuero((.24, .15, .09))(p, n)[0], (np.sin(np.arctan2(p[:, 0], p[:, 2]) * 34) > .1) * .9, (.68, .52, .25)), np.zeros(len(p))), "ropa", .15)
    # --- los del pueblo
    if n in ("zombi", "zombi_m", "zombi_p"):
        Z = {"zombi": (.50, .53, .42), "zombi_m": (.56, .55, .47), "zombi_p": (.46, .50, .44)}[n]; pz = piel_z(Z)
        mete("torso_z", lambda p: np.maximum(np.maximum(tronco(p, .95) + .004, .93 - p[:, 1]), p[:, 1] - 1.50), pz, "pecho"); mete("brazos", brazos(lambda q: u(capas(q, [(0, 0, 0, .050), (0, -.10, .004, .046), (0, -.20, .003, .040), (0, -.285, 0, .035), (0, -.36, .003, .037), (0, -.50, 0, .026)], .03), elip(q, (0, -.11, .020), (.030, .065, .024)), .02)), pz, "ropa", 0.0, B_)
        mete("manos", brazos(lambda q: u(dedos(a_mano(q), .34, .45), capas(q, [(0, -.495, 0, .028), (0, -.555, 0, .029)], .02), .012)), pz, "ropa", 0.0, B_)
        mete("cara", cab(lambda q: res(cara(q, 1.1 if n != "zombi_m" else .8, 1.0), boca(q), .006)), pz, "cabeza", .10, H_)
    if n == "zombi":          # un jornalero: camisa de cuadros hecha jirones, tirantes y cuatro pelos
        b = chaqueta((.5, .2, .15), 1.0, .955, (.006, .060), manga_h=.33, cos=None, colf=mugre(cuadros((.46, .17, .12), (.62, .52, .40), .8), 41), solapa=True); F["chaqueta"] = (rotos(F["chaqueta"][0], 5, .30), *F["chaqueta"][1:]); pantalones((.30, .27, .22), .98, False); F["pantalon"] = (rotos(F["pantalon"][0], 9, .46, 11), mugre(F["pantalon"][1], 17), *F["pantalon"][2:]); mete("piernas", lambda p: pantalon(p, .86, .10) + .006, pz, "ropa", 0.0, P_); calza((.24, .17, .11), .20)
        mete("tirantes", lambda p: np.minimum(*[banda(b(p), .009, np.abs(np.abs(p[:, 0] - s * .075) - .0) - .016, .99 - p[:, 1]) for s in s2]), cuero((.22, .15, .10)), "ropa", 0.0, T_); mete("pelo", cab(lambda q: np.maximum(pelo(q, .01), (np.abs(fbm(q, 60, 2, 8)) - .22) * .03 + .012 * (q[:, 1] > .27))), pelo_c((.20, .17, .14)), "cabeza", 0, H_)
    if n == "zombi_m":          # una vecina: vestido largo roto y melena
        b = chaqueta((.5, .5, .6), .93, .95, None, manga_h=.24, colf=mugre(tela((.52, .44, .58), lambda p: np.abs(p[:, 1] - 1.06), 1.0, suc=.35), 23), solapa=False); F["chaqueta"] = (rotos(F["chaqueta"][0], 15, .36), *F["chaqueta"][1:]); mete("piernas", lambda p: pantalon(p, .80, .04) + .004, pz, "ropa", 0.0, P_)
        def fal(p):
            y = p[:, 1]; k = np.clip((1.02 - y) / .62, 0, 1); an = np.arctan2(p[:, 0], p[:, 2]); r = np.sqrt((p[:, 0] / (.150 + .110 * k)) ** 2 + ((p[:, 2] + .006) / (.116 + .110 * k)) ** 2); d = np.abs(r - 1 - .07 * k * np.sin(an * 8 + 1.5 * np.sin(an * 3))) * (.12 + .08 * k) - .0062; bajo = .36 + .05 * np.sin(an * 9) * np.sin(an * 4 + 1) + .035 * np.sin(an * 21); return np.maximum(np.maximum(d, np.maximum(y - 1.03, bajo - y)), (fbm(p, 12, 2, 6) - .40) * .05) * .8
        mete("faldon", fal, mugre(tela((.52, .44, .58), None, 1.0, suc=.7), 29), "faldon", 0, (-.34, .28, -.34, .34, 1.06, .34)); mete("cinto", cinturon, cuero((.20, .13, .08)), "ropa", .05); calza((.20, .15, .12), .14)
        def mel(p):
            y = p[:, 1]; an = np.arctan2(p[:, 0], p[:, 2] + .012); r = np.sqrt((p[:, 0] / (.090 + .018 * np.clip((.2 - y) / .2, 0, 1))) ** 2 + ((p[:, 2] + .016) / .104) ** 2 + (np.maximum(0, y - .215) / .100) ** 2); d = (r - 1) * .09 - .004 + .0045 * np.sin(an * 26 + y * 30) + .003 * np.sin(an * 57); ca = np.maximum(p[:, 2] - .020 - .10 * np.maximum(0, y - .24) * 6 - .016 * np.sin(y * 40), 0); return np.maximum(np.maximum(d, -.055 + .05 * np.sin(an * 17) - y), ca * 1.0 - .002) * .8
        mete("melena", cab(mel), pelo_c((.13, .10, .08)), "cabeza", 0, (-.24, 1.38, -.26, .24, 1.92, .24))
    if n == "zombi_p":          # uno de los guardias: guerrera azul, correaje y gorra de plato
        b = chaqueta((.17, .22, .32), 1.05, .90, (.004, .045), manga_h=.50, colf=mugre(tela((.17, .23, .34), lambda p: np.minimum(np.abs(np.abs(p[:, 0]) - .012), np.abs(np.abs(p[:, 0]) - .10) + (np.abs(p[:, 1] - 1.28) > .05)), .5, suc=.4), 51)); F["chaqueta"] = (rotos(F["chaqueta"][0], 25, .52), *F["chaqueta"][1:]); pantalones((.20, .22, .28), 1.02, False); F["pantalon"] = (rotos(F["pantalon"][0], 33, .58, 10), mugre(F["pantalon"][1], 37), *F["pantalon"][2:]); mete("piernas", lambda p: pantalon(p, .86, .10) + .006, pz, "ropa", 0.0, P_); calza((.10, .09, .08), .32)
        mete("bandolera", lambda p: banda(b(p), .010, np.abs(p[:, 0] * .72 + (p[:, 1] - 1.24) * .70) - .017, .98 - p[:, 1]), cuero((.16, .10, .07)), "ropa", .1, T_); mete("botones", lambda p: np.min([np.linalg.norm(p - V(.012, y, .128 + .012 * np.sin((y - .9) * 4)), axis=1) - .0085 for y in (.98, 1.06, 1.14, 1.22)], 0), liso((.72, .60, .30), 60, .1), "pecho", .6, T_)
        def go(p): r = np.sqrt((p[:, 0] / .112) ** 2 + ((p[:, 2] + .006) / .128) ** 2); y = p[:, 1] - .262 - .18 * (p[:, 2] + .006); pl = np.maximum((r - 1) * .11, np.abs(y - .030) - .014) - .005; ba = np.maximum(np.maximum(np.sqrt((p[:, 0] / .0915) ** 2 + ((p[:, 2] + .006) / .110) ** 2) * .1 - .1, np.abs(y) - .026), -np.sqrt((p[:, 0] / .084) ** 2 + ((p[:, 2] + .006) / .102) ** 2) * .1 + .1 - .02); vi = np.maximum(np.abs(p[:, 1] - (.244 - .42 * np.maximum(0, p[:, 2] - .09) - 2.6 * p[:, 0] ** 2)) - .0040, np.maximum(np.hypot(p[:, 0] / .080, (p[:, 2] - .085) / .080) * .08 - .08, .075 - p[:, 2])); return u(np.minimum(pl, vi * .8), ba, .006)
        mete("gorra_p", cab(go), lambda p, n: (lambda o: (pon(o[0], ((a_cabeza(p)[:, 2] > .085) & (a_cabeza(p)[:, 1] < .256)).astype(float), (.05, .05, .06)), o[1]))(mugre(tela((.15, .20, .30), None, .5, suc=.2), 61)(p, n)), "cabeza", .15, H_); mete("pelo", cab(lambda q: pelo(q, .0)), pelo_c((.10, .08, .07)), "cabeza", 0, H_)
    return F


# ------------------------------------------------------------------ de campo a malla

def campo(F, p, quien=False, bs=200000):
    o = np.empty(len(p)); w = np.empty(len(p), int)
    for i in range(0, len(p), bs):
        q = p[i:i + bs]; m = np.full(len(q), 9.0); k = np.zeros(len(q), int)
        for j, (f, c, g, br, ca) in enumerate(F.values()):
            lo, hi = np.array(ca[:3]), np.array(ca[3:]); fu = np.linalg.norm(np.maximum(0, np.maximum(lo - q, q - hi)), axis=1); d = np.maximum(fu, .02); e = np.nonzero(fu < .02)[0]
            if len(e): d[e] = f(q[e])
            b = d < m; m[b] = d[b]; k[b] = j
        o[i:i + bs] = m; w[i:i + bs] = k
    return (o, w) if quien else o


def teje(F, lo, hi, h, caras, agg=4.0):
    lo, hi = np.array(lo, float), np.array(hi, float); H = h * 4; n = np.ceil((hi - lo) / H).astype(int) + 1; g = np.stack(np.meshgrid(*[lo[i] + np.arange(n[i]) * H for i in range(3)], indexing="ij"), -1); dc = campo(F, g.reshape(-1, 3)).reshape(n)
    from scipy.ndimage import zoom, map_coordinates
    m = (n - 1) * 4 + 1; ij = np.stack(np.meshgrid(*[np.arange(k) / 4 for k in m], indexing="ij"), 0); d = map_coordinates(dc, ij.reshape(3, -1), order=1).reshape(m); ce = np.abs(d) < H * 1.3; idx = np.argwhere(ce); d[ce] = campo(F, lo + idx * h)
    v, t, _, _ = measure.marching_cubes(d, 0.0); v = v * h + lo; t = t[:, ::-1]; c = (v.astype(np.float32), t.astype(np.int32))
    for a in ([agg] if agg >= 4 else [1, 1.5, 2, 2.5, 3, 3.5, 4, 5, 6]):          # poco a poco, las puntas finas aguantan
        c = fs.simplify(c[0], c[1], target_count=caras, agg=a)
        if len(c[1]) <= caras * 1.05: break
    return c[0].astype(float), c[1]


def normal(F, p, e=.0016):
    o = np.zeros((len(p), 3))
    for s in ((1, -1, -1), (-1, -1, 1), (-1, 1, -1), (1, 1, 1)): s = np.array(s, float); o += s[None] * campo(F, p + s * e)[:, None]
    return o / np.maximum(1e-9, np.linalg.norm(o, axis=1, keepdims=True))


HUESOS = ["cadera", "torso", "pecho", "cabeza", "brazo_i", "ante_i", "mano_i", "brazo_d", "ante_d", "mano_d", "muslo_i", "pierna_i", "pie_i", "muslo_d", "pierna_d", "pie_d"]; NH = {n: i for i, n in enumerate(HUESOS)}


def pesos(p, gr):
    """Peso de cada hueso en cada punto; gr = grupo de su pieza"""
    W = np.zeros((len(p), len(HUESOS))); y = p[:, 1]; a = ss_(y, .955, 1.10); b = ss_(y, 1.17, 1.33); ct = np.stack([1 - a, a * (1 - b), b], 1)
    for i in range(3): W[:, i] = ct[:, i]
    pi = (gr == "ropa") | (gr == "faldon")
    for s, l in ((1, "i"), (-1, "d")):          # piernas
        la = (p[:, 0] * s >= 0) & pi & (np.abs(p[:, 0]) < .30); k = ss_(y, 1.0, .84) * la
        if (gr == "faldon").any(): k = np.where(gr == "faldon", ss_(y, 1.0, .60) * .72 * ss_(p[:, 0] * s, -.06, .06), k); 
        W[:, :3] *= (1 - k)[:, None]; r = ss_(y, .555, .445) * (gr != "faldon"); f = ss_(y, .135, .075) * (gr != "faldon"); W[:, NH["muslo_" + l]] += k * (1 - r); W[:, NH["pierna_" + l]] += k * r * (1 - f); W[:, NH["pie_" + l]] += k * r * f
    for s, l in ((1, "i"), (-1, "d")):          # brazos
        q = al_brazo(p, s); r = np.hypot(q[:, 0], q[:, 2]); k = ss_(-q[:, 1], -.055, .060) * ss_(r, .135, .085) * ((gr == "ropa") | (gr == "hombro")); k = np.where(-q[:, 1] > .11, 1.0 * (r < .15) * (gr == "ropa"), k); k = np.where(gr == "hombro", .75 * (p[:, 0] * s > 0), k)
        W *= (1 - k)[:, None]; e = ss_(-q[:, 1], .240, .330); m = ss_(-q[:, 1], .515, .560); W[:, NH["brazo_" + l]] += k * (1 - e); W[:, NH["ante_" + l]] += k * e * (1 - m); W[:, NH["mano_" + l]] += k * e * m
    c = np.where(gr == "cabeza", ss_(y, 1.475, 1.535), 0.0); c = np.where((gr == "cabeza") & (y > 1.56), 1.0, c); W *= (1 - c)[:, None]; W[:, 3] += c; pe = gr == "pecho"; W[pe] = 0; W[pe, 0:3] = ct[pe]; return W


def hace(n, lado=1024, cu=6200, cc=3600):
    t0 = time.time(); F = figura(n); no = list(F); gru = np.array([F[k][2] for k in no]); bri = np.array([F[k][3] for k in no])
    cab = {k: v for k, v in F.items() if v[2] == "cabeza"}; cue = {k: v for k, v in F.items() if v[2] != "cabeza"}; hc = 1.40 if n != "x" else 0
    v1, t1 = teje(cue, (-.80, -.02, -.36), (.80, 1.60, .28), .0062, cu); v2, t2 = teje(cab, (-.23, 1.42, -.23), (.23, 1.92, .22), .0036, cc); v = np.vstack([v1, v2]); t = np.vstack([t1, t2 + len(v1)]); print(n, "malla", len(v), len(t), "%.0f s" % (time.time() - t0), flush=True)
    es = np.ones(len(v)); es[len(v1):] = 1.75          # la cara, con más textura
    at = xatlas.Atlas(); at.add_mesh((v * es[:, None]).astype(np.float32), t.astype(np.uint32)); co = xatlas.ChartOptions(); co.max_iterations = 2; pk = xatlas.PackOptions(); pk.resolution = lado; pk.padding = 3; at.generate(co, pk); ma, ti, uv = at[0]; W_, H_ = at.width, at.height; ok = at.atlas_count; P = v[ma]; N = normal(F, P); T = ti.astype(int); uv = uv.copy()
    print("  uv %dx%d atlas %d, vértices %d, %.0f s" % (W_, H_, ok, len(P), time.time() - t0), flush=True)
    # cada punto de la textura: dónde cae en el cuerpo
    pos = np.full((lado, lado, 3), np.nan); nn = np.zeros((lado, lado, 3)); px = uv * lado
    for tr in T:
        a = px[tr]; x0, y0 = np.floor(a.min(0) - 1).astype(int); x1, y1 = np.ceil(a.max(0) + 1).astype(int); x0, y0 = max(0, x0), max(0, y0); x1, y1 = min(lado - 1, x1), min(lado - 1, y1); X, Y = np.meshgrid(np.arange(x0, x1 + 1) + .5, np.arange(y0, y1 + 1) + .5); de = (a[1, 1] - a[2, 1]) * (a[0, 0] - a[2, 0]) + (a[2, 0] - a[1, 0]) * (a[0, 1] - a[2, 1])
        if abs(de) < 1e-9: continue
        l0 = ((a[1, 1] - a[2, 1]) * (X - a[2, 0]) + (a[2, 0] - a[1, 0]) * (Y - a[2, 1])) / de; l1 = ((a[2, 1] - a[0, 1]) * (X - a[2, 0]) + (a[0, 0] - a[2, 0]) * (Y - a[2, 1])) / de; l2 = 1 - l0 - l1; m = (l0 > -.02) & (l1 > -.02) & (l2 > -.02)
        if m.any(): L = np.stack([l0[m], l1[m], l2[m]], 1); r = (Y[m] - .5).astype(int), (X[m] - .5).astype(int); pos[r] = L @ P[tr]; nn[r] = L @ N[tr]
    ll = ~np.isnan(pos[..., 0]); p = pos[ll]; n0 = nn[ll]; n0 /= np.maximum(1e-9, np.linalg.norm(n0, axis=1, keepdims=True))
    d = campo(F, p); p = p - n0 * d[:, None]; d, w = campo(F, p + n0 * .0003, True); nd = normal(F, p); col = np.zeros((len(p), 3)); ta = np.zeros(len(p))
    for j, k in enumerate(no):
        m = w == j
        if m.any(): col[m], ta[m] = F[k][1](p[m], nd[m])
    ao = np.zeros(len(p))
    for h, q in ((.008, .30), (.022, .38), (.055, .32)): ao += q * np.clip(campo(F, p + nd * h) / h, 0, 1)
    ao = np.clip(ao, 0, 1); re = 1 + .42 * (nd[:, 1] - n0[:, 1]) + .16 * ((nd - n0) @ V(.5, 0, .85)); col = np.clip(col * (.34 + .66 * ao)[:, None] * np.clip(re, .6, 1.4)[:, None], 0, 1)
    import cv2
    im = np.zeros((lado, lado, 4)); im[ll, :3] = col; im[ll, 3] = ta; m = ll.copy()
    for _ in range(6):          # que el borde de cada trozo no pille negro
        b = cv2.blur(np.dstack([im * m[..., None], m.astype(float)])[..., :4], (3, 3)); c = cv2.blur(m.astype(float), (3, 3)); q = ~m & (c > 0); im[q] = b[q] / c[q][:, None]; m |= q
    im[~m] = [*col.mean(0), 0]; im[..., 3] = .063 + .937 * im[..., 3]; out = (np.clip(im, 0, 1) * 255).round().astype(np.uint8); cv2.imwrite("/tmp/gente/%s.png" % n, out[..., [2, 1, 0, 3]])
    d, w = campo(F, P - N * .0004, True); g = gru[w]; W = pesos(P, g); o4 = np.argsort(-W, 1)[:, :4]; w4 = np.take_along_axis(W, o4, 1); w4 /= w4.sum(1, keepdims=True); aov = np.zeros(len(P))
    for h, q in ((.05, .4), (.11, .6)): aov += q * np.clip(campo(F, P + N * h) / h, 0, 1)
    b = P.astype("<f4").tobytes() + N.astype("<f4").tobytes() + uv.astype("<f4").tobytes() + np.clip(.35 + .65 * aov, 0, 1).astype("<f4").tobytes() + bri[w].astype("<f4").tobytes() + o4.astype("<i4").tobytes() + w4.astype("<f4").tobytes() + T.astype("<i4").tobytes(); open("/tmp/gente/%s.bin" % n, "wb").write(b); json.dump(dict(nv=len(P), nt=len(T)), open("/tmp/gente/%s.json" % n, "w")); print("  hecho %s en %.0f s" % (n, time.time() - t0), flush=True)


TODOS = ["viajero", "veterano", "mecanico", "bandido", "tirador", "zombi", "zombi_m", "zombi_p"]
if __name__ == "__main__":
    for n in (sys.argv[1:] or TODOS): hace(n)
