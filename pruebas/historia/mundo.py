"""MODO HISTORIA: un desierto de 53 km hecho con los trece de DAKAR PURO, uno detrás de otro y sin costuras.
Cada sector mide LZ metros de sur a norte; en cada extremo hay un cruce (nudo) y entre cruce y cruce uno o dos caminos."""
import sys, os, json, pickle, time
import numpy as np
aqui = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, aqui + "/../dakar")
import base
from base import *
import etapas
from etapas import dunas, estampa
import ciudad_plano

LZ = 4096.0
XM = 1472.0          # medio ancho de la rejilla fina
ZM = 640.0           # lo que se mete en los vecinos
XG = 4096.0
FUN = 320.0          # en cuántos metros a cada lado del cruce se funden dos desiertos
CACHE = "/tmp/hi"
SOLO = [3, 4, 5] if "ciudad" in sys.argv else []
os.makedirs(CACHE, exist_ok=True)

ORDEN = ["Camello", "Leones", "Rayos", "Laberinto", "Sierra", "Nubes", "Muralla", "Erg", "Salar", "Blanco", "Noche", "Volcan", "Bajada"]
# por sector: cuánto se abre cada camino (m a la izquierda + / derecha -). Uno o dos
ABRE = {0: [0], 1: [520, -560], 2: [560, -430], 3: [430, -520], 4: [0], 5: [160], 6: [600, -520], 7: [-560, 600], 8: [620, -620], 9: [-520, 560], 10: [480, -560], 11: [0, -820], 12: [260, -420]}

# sitios: (tipo, camino, por dónde (0..1), lado (+1 izquierda), radio de la explanada)
R_DE = {"casa": 34, "gasolinera": 34, "taller": 32, "silo": 32, "ruina": 28, "fuerte": 36, "avion": 34, "contenedores": 30, "estacion": 32, "mina": 30, "bunker": 30, "motel": 36, "vuelco": 20, "pozo": 24, "faro": 40, "torre_agua": 24, "caravana": 22, "surtidor": 22, "ermita": 26,
        "barco": 30, "petroleo": 27, "feria": 26, "coloso": 25, "cohete": 26, "ballena": 28, "radar": 24, "descarrilado": 27, "desguace": 25,
        "pueblo": 62, "polvorin": 32, "palacio": 32, "convoy": 27, "ciudad": 1024}
# (el orden no se toca: las partidas guardadas apuntan a cada sitio por su número; lo nuevo, al final)
# un quinto número = cuántos metros más lejos del camino está
SITIOS = {
    0: [("casa", 0, 0.0, 1), ("torre_agua", 0, 0.30, -1), ("ruina", 0, 0.52, 1), ("surtidor", 0, 0.76, -1), ("desguace", 0, 0.15, 1), ("ballena", 0, 0.64, -1, 70), ("convoy", 0, 0.42, -1, 980)],
    1: [("taller", 0, 0.0, 1), ("caravana", 0, 0.34, 1), ("feria", 0, 0.68, -1), ("descarrilado", 1, 0.28, -1), ("vuelco", 1, 0.50, 1), ("surtidor", 1, 0.74, -1), ("coloso", 0, 0.52, 1, 60), ("pueblo", 0, 0.43, 1, 640)],
    2: [("gasolinera", 0, 0.0, 1), ("estacion", 0, 0.40, -1), ("radar", 0, 0.74, 1), ("bunker", 1, 0.36, 1), ("petroleo", 1, 0.70, -1), ("polvorin", 1, 0.20, -1, 760)],
    3: [("taller", 0, 0.0, -1), ("mina", 0, 0.38, 1), ("coloso", 0, 0.70, -1), ("ermita", 1, 0.34, -1), ("surtidor", 1, 0.66, 1)],
    4: [("motel", 0, 0.0, 1), ("ciudad", 0, 0.5, 1), ("surtidor", 0, 0.085, 1), ("cohete", 0, 0.90, -1)],          # VALDESOL: todo el sector es la ciudad
    5: [("taller", 0, 0.0, -1), ("ermita", 0, 0.26, 1), ("radar", 0, 0.52, -1), ("pozo", 0, 0.78, 1)],
    6: [("gasolinera", 0, 0.0, 1), ("avion", 0, 0.40, 1), ("petroleo", 0, 0.72, -1), ("barco", 1, 0.32, -1), ("caravana", 1, 0.62, 1), ("contenedores", 1, 0.80, -1), ("convoy", 0, 0.62, 1, 640)],
    7: [("taller", 0, 0.0, 1), ("coloso", 0, 0.34, -1), ("pozo", 0, 0.70, 1), ("avion", 1, 0.46, -1), ("surtidor", 1, 0.76, 1), ("ballena", 0, 0.52, 1, 60), ("palacio", 1, 0.28, 1, 540)],
    8: [("gasolinera", 0, 0.0, -1), ("barco", 0, 0.45, 1), ("cohete", 0, 0.74, -1), ("ballena", 1, 0.36, -1), ("torre_agua", 1, 0.68, 1), ("vuelco", 0, 0.24, 1), ("silo", 1, 0.52, 1), ("polvorin", 1, 0.20, -1, 520)],
    9: [("taller", 0, 0.0, 1), ("fuerte", 0, 0.42, -1), ("descarrilado", 0, 0.72, 1), ("motel", 1, 0.36, 1), ("surtidor", 1, 0.70, -1), ("feria", 1, 0.54, 1), ("barco", 0, 0.58, -1, 80), ("pueblo", 1, 0.72, 1, 620)],
    10: [("gasolinera", 0, 0.0, 1), ("bunker", 0, 0.38, 1), ("feria", 0, 0.70, -1), ("petroleo", 1, 0.34, 1), ("contenedores", 1, 0.68, -1), ("radar", 1, 0.52, -1, 40), ("convoy", 0, 0.54, 1, 620)],
    11: [("taller", 0, 0.0, -1), ("mina", 0, 0.70, 1), ("surtidor", 0, 0.88, -1), ("coloso", 1, 0.40, -1), ("desguace", 1, 0.70, 1)],
    12: [("gasolinera", 0, 0.0, 1), ("torre_agua", 0, 0.62, -1), ("descarrilado", 1, 0.44, 1), ("barco", 1, 0.70, -1), ("faro", 0, 1.0, 1), ("caravana", 0, 0.34, -1), ("palacio", 0, 0.46, 1, 600)],
}


# ríos y charcas que cortan el paso: (centro z, medio ancho, hondo en el camino, a cuántos metros del camino está el vado, hacia qué lado)
RIOS = {0: [(3560.0, 20.0, 0.62, 95.0, 1)], 2: [(2240.0, 24.0, 0.95, 150.0, -1)], 8: [(3420.0, 130.0, 0.50, 0.0, 1)], 10: [(1905.0, 26.0, 1.15, 180.0, 1)], 12: [(3440.0, 46.0, 0.80, 120.0, -1)]}
# tramos donde aprieta el calor: (desde z, hasta z, grados que marca el termómetro)
CALOR = {1: [(1750.0, 2850.0, 51)], 3: [(1500.0, 2700.0, 54)], 7: [(900.0, 3150.0, 58)], 9: [(1000.0, 1900.0, 53)], 11: [(1100.0, 3500.0, 63)]}


def eje_rio(x, zc, k, i): x = np.asarray(x, float); return zc + 46 * np.sin(x / 210.0 + k * 1.7 + i) + 21 * np.sin(x / 83.0 + k * 2.9)


# ------------------------------------------------------------------ trazado

def largo(p):
    return np.concatenate([[0], np.cumsum(np.hypot(*np.diff(p, axis=0).T))])


def reparte(p, paso=PASO):
    s = largo(p); n = max(2, int(round(s[-1] / paso)))
    q = np.linspace(0, s[-1], n + 1)
    return np.stack([np.interp(q, s, p[:, i]) for i in (0, 1)], 1)


class Canones(etapas.Laberinto):          # el laberinto de la carrera da demasiadas vueltas para un viaje
    def plan(s, r):
        p, l = [(160, 0)], r.choice([-1, 1])
        while sum(q[0] for q in p) < 5200:
            l = -l if r.random() < 0.9 else l
            g = r.uniform(110, 135) if r.random() < 0.12 else r.uniform(48, 88)
            p += [(g * 0.72, g * l), (r.uniform(60, 190), 0)]
        return p


def camino(E, sem, abre, aro=False):
    """Un camino de (0,0) a (0,LZ) con el estilo de curvas de esa etapa"""
    e = E(); mejor = None
    for k in range(2600 if aro else 260):
        r = np.random.default_rng(sem * 1000 + k)
        pl = e.plan(r)
        if aro:
            i_aro = e.i_aro
            pl = pl[:i_aro + 3]; l = -1
            for _ in range(22):
                g = r.uniform(40, 95) * l; l = -l
                pl += [(abs(g) * 1.2, g), (r.uniform(110, 260), 0)]
        else:
            pl = pl + e.plan(r)[1:]          # que llegue de sobra
        p, *_ = traza(pl)
        p = p[40:]
        d = np.hypot(*p.T)
        q = np.nonzero(d >= LZ - 260)[0]          # los últimos metros, rectos hasta el cruce
        if len(q) == 0:
            continue
        i = q[0]; u = p[i] / d[i]
        lat = p[:i, 0] * u[1] - p[:i, 1] * u[0]
        la = np.abs(lat).max()
        s0 = aparta(p[:i + 1])
        nota = la + max(0, 170 - s0) * 20 + (i * PASO - LZ) * 0.12
        if aro:
            a1 = sum(x[0] for x in pl[:i_aro + 2])
            if a1 > i * PASO - 500:
                continue
        if mejor is None or nota < mejor[0]:
            mejor = (nota, p[:i + 1], pl, u, la, s0, k)
    nota, p, pl, u, la, s0, k = mejor
    R = np.array([[u[1], -u[0]], [u[0], u[1]]])
    p = p @ R.T
    p = np.vstack([p, [[0.0, LZ]]]) if False else np.vstack([p, np.stack([np.linspace(p[-1, 0], 0, 53)[1:], np.linspace(p[-1, 1], LZ, 53)[1:]], 1)])
    if abre:
        t = np.clip(p[:, 1] / LZ, 0, 1)
        p[:, 0] += abre * np.sin(np.pi * t) ** 0.9
    p = reparte(p)
    f = gaussian_filter1d(p, 2.2, axis=0, mode="nearest")
    w = np.minimum(np.arange(len(p)), np.arange(len(p))[::-1])[:, None] / 6.0
    p = mez(p, f, np.clip(w, 0, 1))
    p[0] = 0, 0; p[-1] = 0, LZ
    p = reparte(p)
    x = dict(p=p, largo=float(largo(p)[-1]), sep=float(s0), semilla=k)
    if aro:
        a0 = sum(q[0] for q in pl[:i_aro + 1]); x["aro"] = (a0, a0 + pl[i_aro + 1][0])
    print("    camino abre=%d largo=%.0f m, se acerca a sí mismo a %.0f, ancho %.0f" % (abre, x["largo"], s0, np.abs(p[:, 0]).max()))
    return x


def caminos():
    f = CACHE + "/caminos.pkl"
    if os.path.exists(f) and os.path.getmtime(f) > os.path.getmtime(__file__) - 1e9 and not os.environ.get("NUEVO"):
        o = pickle.load(open(f, "rb")); o[4] = ciudad_plano.ruta(); return o
    o = []
    for k, n in enumerate(ORDEN):
        print(k, n)
        E = getattr(etapas, n); l = []
        for j, a in enumerate(ABRE[k]):
            if n == "Laberinto":
                E = Canones
            if n == "Volcan" and j:
                E = etapas.Leones
            l.append(camino(E if not (n == "Bajada") else etapas.Muralla, 17 * k + 5 * j + 3, a, aro=(n == "Volcan" and j == 0)))
        if len(l) == 2:
            a, b = l[0]["p"][::4], l[1]["p"][::4]
            d = np.hypot(a[:, None, 0] - b[None, :, 0], a[:, None, 1] - b[None, :, 1])
            m = (a[:, 1] > 700) & (a[:, 1] < LZ - 700)
            print("    entre los dos: %.0f m como poco" % d[m].min())
        o.append(l)
    pickle.dump(o, open(f, "wb")); o[4] = ciudad_plano.ruta()
    return o



# ------------------------------------------------------------------ el suelo

class MallaV(Malla):
    """Como Malla, pero con varios caminos: para cada casilla, el que cae más cerca"""
    def __init__(s, x0, z0, nx, nz, g, lineas, hasta):
        s.x0, s.z0, s.nx, s.nz, s.g = x0, z0, nx, nz, g
        x = x0 + np.arange(nx, dtype=F) * g; z = z0 + np.arange(nz, dtype=F) * g
        s.X, s.Z = np.meshgrid(x, z); s.X = s.X.astype(F); s.Z = s.Z.astype(F)
        s.A = np.zeros((nz, nx), F); s.L = np.full((nz, nx), 9e3, F); s.C = np.zeros((nz, nx), np.int8)
        a = np.empty((nz, nx), F); l = np.empty((nz, nx), F)
        s.ds = []
        for i, (p, a0) in enumerate(lineas):
            rx = np.ascontiguousarray(p[:, 0], F); rz = np.ascontiguousarray(p[:, 1], F)
            C.cerca(fp(rx), fp(rz), len(rx), f_(PASO), nx, nz, f_(x0), f_(z0), f_(g), f_(hasta), fp(a), fp(l))
            m = np.abs(l) < np.abs(s.L)
            s.A = np.where(m, a + a0, s.A); s.L = np.where(m, l, s.L); s.C[m] = i
            s.ds.append((a + a0, np.abs(l).copy()))
        s.D = np.abs(s.L)
        s.A = s.A.astype(F); s.L = s.L.astype(F); s.D = s.D.astype(F)


def curvas_de(p):
    d = np.diff(p, axis=0); th = np.unwrap(np.arctan2(d[:, 0], d[:, 1])); k = gaussian_filter1d(np.diff(th), 2)
    o, i, n = [], 0, len(k)
    while i < n:
        if abs(k[i]) > np.radians(0.8):
            j = i; s = np.sign(k[i])
            while j < n and np.sign(k[j]) == s and abs(k[j]) > np.radians(0.5):
                j += 1
            g = np.degrees(k[i:j].sum())
            if abs(g) >= 16:
                o.append([i * PASO, 1 if g < 0 else -1, abs(g), (j - i) * PASO])
            i = j + 1
        else:
            i += 1
    return o, np.concatenate([[0], k, [0]])


def sitios_de(k, cams, antes=None):
    """[(tipo, x, z, giro, radio, camino, av)] del sector k, con la puerta mirando al camino"""
    o = []
    for t, c, f, la, *mas in SITIOS[k]:
        lej = mas[0] if mas else 0.0
        p = cams[c]["p"]; R = R_DE[t]; n = len(p) - 1
        if t == "ciudad": o.append([t, 0.0, 1825.0, 0.0, R, c, float(np.argmin(np.abs(p[:, 1] - 1120)) * PASO)]); continue
        if f in (0.0, 1.0):
            if f == 1.0:
                o.append([t, la * (R + 13.0), LZ + 26.0, None, R, c, n * PASO]); continue
            # junto al cruce pero sin pisar ningún camino, ni los que llegan ni los que salen
            ru = np.vstack([q["p"][:80] for q in cams] + ([q["p"][-80:] - [0, LZ] for q in antes] if antes else [])); me = None
            for sx in (la, -la):
                for dx in np.arange(R + 9, R + 90, 3.0):
                    for z in np.arange(8.0, 70.0, 4.0):
                        d = np.hypot(ru[:, 0] - sx * dx, ru[:, 1] - z).min(); no = np.hypot(dx, z) + max(0, R + 7 - d) * 30 + (12 if sx != la else 0)
                        if me is None or no < me[0]: me = (no, sx * dx, z)
            o.append([t, float(me[1]), float(me[2]), None, R, c, 0.0])
            continue
        # el tramo más recto de por ahí
        _, kk = curvas_de(p); kk = gaussian_filter1d(np.abs(kk), 6)
        i0 = int(f * n); r = np.arange(i0 - 26, i0 + 27); i = int(r[np.argmin(kk[r] + np.abs(r - i0) * 2e-5)])
        d = p[i + 2] - p[i - 2]; d /= np.hypot(*d)
        libre = lambda q: min(np.hypot(*(w["p"] - q).T).min() for w in cams) - R; q = p[i] + np.array([d[1], -d[0]]) * la * (R + 11.0 + lej)
        if libre(q) < 7.0 or lej:          # que no pise ningún camino, ni el suyo al volver ni el otro
            me = None
            for s_ in (la, -la):
                for di in range(-60, 61, 6):
                    for ex in ((0, 6, 12, 20) if not lej else (lej - 20, lej, lej + 20)):
                        m = int(np.clip(i + di, 30, n - 30)); e_ = p[m + 2] - p[m - 2]; e_ /= np.hypot(*e_); w = p[m] + np.array([e_[1], -e_[0]]) * s_ * (R + 11.0 + ex); l = libre(w); no = max(0, 9.0 + lej * 0.8 - l) * 8 + sum(max(0, R + r_[1] + 60 - abs(w[1] - eje_rio(w[0], r_[0], k, n_))) * 20 for n_, r_ in enumerate(RIOS.get(k, []))) + max(0, abs(w[0]) + R + 70 - XM) * 20 + abs(di) * 0.15 + abs(ex - lej) * 0.1 + (4 if s_ != la else 0)
                        if me is None or no < me[0]: me = (no, w, m)
            q, i = me[1], me[2]
        print("    %-12s camino %d a %4.0f m, queda a %.0f m de cualquier camino" % (t, c, i * PASO, libre(q)))
        o.append([t, float(q[0]), float(q[1]), float(np.arctan2(p[i, 0] - q[0], p[i, 1] - q[1])), R, c, i * PASO])
    for s in o:
        if s[3] is None:
            s[3] = float(np.arctan2(-s[1], 0.0))
    return o


class Bajada(etapas.Bajada):
    """La última: de lo alto de las dunas al mar, que queda al norte del último cruce"""
    BAJA = (1250.0, 2650.0)

    def costa(s, m):
        return (LZ + 95 + m.n(1 / 700, 3, 0.5, 14) * 34 * S(60, 400, np.abs(m.X)) - m.Z).astype(F)

    def cuesta(s, x, z, n):
        return s.ALTO * (1 - S(s.BAJA[0], s.BAJA[1], z + n * 70))

    def rasante(s, H):
        x, z = s.r[:, 0], s.r[:, 1]
        n = s.M.en(s.M.n(1 / 500, 3, 0.5, 15), x, z)
        y = gaussian_filter1d(s.cuesta(x, z, n), 9, mode="nearest")
        ab = gaussian_filter1d(s.M.en(H, x, z), 9, mode="nearest")
        y = np.where(z > s.BAJA[1] + 150, np.maximum(ab, 2.6), y)
        y = np.where(z > LZ - 330, 3.0, y)
        return gaussian_filter1d(y, 7, mode="nearest").astype(F)


class Volcan(etapas.Volcan):
    pass


class Ciudad(etapas.Sierra):
    """La sierra negra con VALDESOL metida en el puerto"""
    luz = dict(sol=sol(-52, 44), luz=lin(2.55, 2.02, 1.36), cielo=lin(0.27, 0.34, 0.45), rebote=lin(0.17, 0.135, 0.095), hor=lin(0.76, 0.66, 0.48), cen=lin(0.16, 0.29, 0.47), glow=lin(0.80, 0.58, 0.30), niebla=0.00072, baja=(0, 46, 0.0006))

    def grande(s, m):
        r = m.n(1 / 1500, 6, 0.5, s.sem, 1, wx=m.n(1 / 700, 2, 0.5, 9) * 130); h = 520 * np.clip(r - 0.16, 0, 1) ** 1.15 * (0.30 + 0.70 * S(20, 420, m.D)) + 70 * S(16, 150, m.D)
        return relaja(lluvia(h, m.g, 260000, 3, 0.35, 0.25, 2, S(20, 60, m.D)), m.g, 1.15, 12)

    def rasante(s, H): return np.zeros(len(s.r))

    def saltos(s, a): return 0.0 * a


CLASE = {"Laberinto": Canones, "Bajada": Bajada, "Volcan": Volcan, "Sierra": Ciudad}


MONTON = {"convoy": ((-3.6, 9.4, 3.6, 4.6, .95), (5.2, -.6, 3.4, 4.8, 1.05), (-2.8, -10.6, 4.4, 4.2, 1.25), (7.6, -19.6, 4.0, 4.0, 1.1), (1.6, 21.6, 3.2, 2.4, .6), (-9.6, 23.6, 3.0, 2.4, .8), (-12.0, -9.0, 4.0, 3.6, .9))}


def montones(t, h, N, x, z, g, ys):
    """La arena que se ha comido lo que hay en un sitio (en metros del propio sitio)"""
    if t not in MONTON: return h
    c, s = np.cos(g), np.sin(g); dx, dz = N.X - x, N.Z - z; a = dx * c - dz * s; b = dx * s + dz * c
    for mx, mz, rx, rz, al in MONTON[t]: q = np.sqrt(((a - mx) / rx) ** 2 + ((b - mz) / rz) ** 2); h = np.where(q < 1, np.maximum(h, ys - 0.25 + (al + 0.25) * np.cos(np.clip(q, 0, 1) * np.pi / 2) ** 2), h)
    return h.astype(F)


def crudo(k, cs):
    """El desierto k sin fundir con los vecinos: rejilla fina (4 m) y gorda (16 m)"""
    n = ORDEN[k]; e = CLASE.get(n, getattr(etapas, n))(); t0 = time.time()
    cams = cs[k]
    e.caminos = cams
    e.sitios = sitios_de(k, cams, cs[k - 1] if k else None)
    ps = [c["p"] for c in cams]
    # las dos rutas en un solo eje de metros: primero una y detrás la otra
    lead = np.stack([np.zeros(40), np.arange(-200, 0, 5.0)], 1) + ps[0][0]
    e.r = np.vstack([lead] + ps); ini = [0]
    for p in ps[:-1]:
        ini.append(ini[-1] + len(p) * PASO)
    e.ini = ini; e.meta = ini[-1] + (len(ps[-1]) - 1) * PASO
    e.av = np.arange(len(e.r)) * PASO - 200.0
    e.curvas = []; ks = [np.zeros(40)]
    for p, a in zip(ps, ini):
        c, kk = curvas_de(p); e.curvas += [[q[0] + a] + q[1:] for q in c]; ks.append(kk)
    e.k = np.concatenate(ks)
    li = [(p, a) for p, a in zip(ps, ini)]
    lejos = e.meta + 3000.0          # (las colas de los caminos vecinos, para que el cruce case)
    if k > 0:
        for c in cs[k - 1]:
            li.append((c["p"][-150:] - [0, LZ], lejos)); lejos += 1000
    else:
        li.append((np.stack([np.zeros(150), np.arange(-750, 0, 5.0)], 1), lejos)); lejos += 1000
    if k < 12:
        for c in cs[k + 1]:
            li.append((c["p"][:150] + [0, LZ], lejos)); lejos += 1000
    e.N = N = MallaV(-XM, -ZM, int(2 * XM / G4) + 1, int((LZ + 2 * ZM) / G4) + 1, G4, li, 560.0)
    zg0 = -4096.0; zg1 = LZ + 4096.0
    e.M = M = MallaV(-XG, zg0, int(2 * XG / G16) + 1, int((zg1 - zg0) / G16) + 1, G16, li, 2300.0)
    if n == "Volcan":
        e.pl = [(cams[0]["aro"][0], 0), (cams[0]["aro"][1] - cams[0]["aro"][0], 0)]; e.i_aro = 0
    H = e.grande(M).astype(F)
    if n not in ("Nubes", "Bajada", "Volcan"):
        H = np.maximum(H, -22 + M.n(1 / 200, 3, 0.5, 71) * 6)          # la lluvia cava pozos en los bordes: que no
    e.H0 = H
    # rasante de cada camino, a cero en los dos cruces
    yr = np.zeros(len(e.r))
    r_, av_, meta_ = e.r, e.av, e.meta
    aro = getattr(e, "aro", None)
    for j, (p, a) in enumerate(zip(ps, ini)):
        e.r = np.vstack([lead, p]); e.av = np.arange(len(e.r)) * PASO - 200.0; e.meta = (len(p) - 1) * PASO
        if n == "Volcan" and j == 1:
            y = gaussian_filter1d(M.en(H, e.r[:, 0], e.r[:, 1]), 18, mode="nearest") + e.dy
        else:
            y = np.asarray(e.rasante(H), float)
        y = y[40:]; b = np.arange(len(p)) * PASO; q = b[::-1]
        if n == "Bajada":
            y = mez(e.ALTO, y, S(60, 420, b))
        else:
            y = y * S(50, 420, b) * S(50, 420, q)
        for s in e.sitios:          # delante de cada sitio, llano
            if s[5] == j and 60 < s[6] < e.meta - 60:
                y = mez(y, y[int(s[6] / PASO)], 1 - S(s[4] + 6, s[4] + 80, np.abs(b - s[6])))
        i = 40 + int(a / PASO)
        yr[i:i + len(p)] = y
    e.vados = []
    for ri, (zc, w, pro, vado, lado) in enumerate(RIOS.get(k, [])):          # todos los caminos cruzan un río a la misma altura: la del agua
        cru = []
        for j, (p, a) in enumerate(zip(ps, ini)):
            dz = p[:, 1] - eje_rio(p[:, 0], zc, k, ri); m = int(np.argmin(np.abs(dz))); cru.append((j, m, float(yr[40 + int(a / PASO) + m])))
        ya = min(c[2] for c in cru) - 0.45
        for j, m, _ in cru:
            p, a = ps[j], ini[j]; i = 40 + int(a / PASO); b = np.abs(p[:, 1] - eje_rio(p[:, 0], zc, k, ri)); b = np.where(np.abs(np.arange(len(p)) - m) * PASO < w + 420, b, 9e3); yr[i:i + len(p)] = mez(yr[i:i + len(p)], ya + 0.25, 1 - S(w + 14, w + 150, b))
        e.vados.append(dict(y=ya, zc=zc, w=w, pro=pro, xc=[float(ps[j][m, 0]) for j, m, _ in cru], vado=vado, lado=lado, ri=ri))
    e.r, e.av, e.meta = r_, av_, meta_
    if aro:
        e.aro = aro
    cola = e.ALTO if n == "Bajada" else 0.0
    e.yr = yr.astype(F)
    yr[:40] = cola
    avx = np.concatenate([e.av, [e.meta + 2000, 1e6]]); yx = np.concatenate([yr, [cola, cola]])
    if n == "Bajada":
        yx[-2:] = e.ALTO

    def yde(m):          # la altura del camino más cercano; entre los dos, repartida
        w = 0; o = 0
        for a, d in m.ds:
            q = 1.0 / (d + 6.0) ** 3
            o = o + np.interp(a, avx, yx) * q; w = w + q
        return (o / w).astype(F)
    y = yde(M); H1 = mez(y, H, e.borde(M))
    h = N.de(H, M) + e.fino(N)
    y = yde(N)
    y = mez(y, gaussian_filter(y, 5), S(e.w0 + 1, e.w0 + 16, N.D))
    kb = e.borde(N); e.llano = 1 - kb
    h = mez(y + e.cama(N), h, kb)
    h = np.asarray(e.retoca(N, h, y), F)
    if n == "Sierra": h = ciudad_plano.relieve(N, h)
    # los ríos: el cauce, con su vado a un lado del camino
    e.hondo = np.full_like(h, -9.0)
    for r in e.vados:
        w = r["w"] * (1 + 0.20 * np.sin(N.X / 170 + k) + 0.10 * np.sin(N.X / 61 + 2 * k)); q = np.abs(N.Z - eje_rio(N.X, r["zc"], k, r["ri"])) + N.n(1 / 30, 2, 0.5, 91) * 3.0; pr = r["pro"] * (1 + 0.16 * N.n(1 / 70, 2, 0.5, 92)) * 1.12
        for xc in r["xc"]:
            pr = mez(pr, r["pro"], np.exp(-((N.X - xc) / 30) ** 2))
            if r["vado"]: pr = mez(pr, 0.24, np.exp(-((N.X - xc - r["lado"] * r["vado"]) / 15) ** 2))
        fo = r["y"] - pr * np.clip(1 - (q / w) ** 2, 0, 1) ** 0.6 + 0.10 * N.n(1 / 9, 2, 0.5, 93) * np.clip(1 - q / w, 0, 1); ori = r["y"] + 0.04 + 0.45 * S(w, w + 26, q)
        h = mez(np.where(q < w, fo, ori), h, S(w + 8, w + 74, q)).astype(F); e.hondo = np.maximum(e.hondo, np.where(q < w + 14, r["y"] - h, -9.0)).astype(F)
    # explanadas: una por sitio y otra, mayor, en cada cruce
    e.pad = np.zeros_like(h); e.sen = np.zeros_like(h); e.sendas = []
    for s in e.sitios:          # los que están lejos llevan una pista desde el camino, para no perderse
        t, x, z, g, R, c, av = s[:7]
        if float(N.en(N.D, np.array([x]), np.array([z]))[0]) < 200: continue
        p = ps[c]; i = int(np.clip(round(av / PASO) - 90, 46, len(p) - 60)); a = p[i];          # la pista sale medio kilómetro antes y va al bies
        b = np.array([x + np.sin(g) * (R - 6), z + np.cos(g) * (R - 6)]); L_ = np.hypot(*(b - a)); n_ = int(L_ / 2.5); u = np.linspace(0, 1, n_ + 1); v = (b - a) / L_; o = np.array([v[1], -v[0]])
        q = a + u[:, None] * (b - a) + o * (np.sin(u * np.pi * 2.3 + k) * np.sin(u * np.pi))[:, None] * L_ * 0.085; d = np.hypot(N.X - x, N.Z - z); ys = float(np.mean(h[d < R])); ya = float(yr[40 + int(ini[c] / PASO) + i]); y = N.en(h, q[:, 0], q[:, 1]).astype(float)
        y[0] = ya; y[-1] = ys; y = gaussian_filter1d(y, 16, mode="nearest"); y = mez(ya, y, S(0, 45, u * L_)); y = mez(y, ys, S(L_ - 70, L_ - 12, u * L_))
        for _ in range(3):          # ninguna cuesta de más del 20 %
            for w in (range(1, n_ + 1), range(n_ - 1, -1, -1)):
                for m in w: m0 = m - 1 if w.step > 0 else m + 1; y[m] = min(max(y[m], y[m0] - 0.5), y[m0] + 0.5)
        from scipy.spatial import cKDTree
        cj = (N.X > q[:, 0].min() - 70) & (N.X < q[:, 0].max() + 70) & (N.Z > q[:, 1].min() - 70) & (N.Z < q[:, 1].max() + 70); dd, ii = cKDTree(q).query(np.stack([N.X[cj], N.Z[cj]], 1)); W = (1 - S(4.0, 50.0, dd)) * S(5, 20, N.D[cj]); h[cj] = mez(h[cj], y[ii] + 0.06 * N.n(1 / 12, 2, 0.5, 95)[cj], W)
        e.sen[cj] = np.maximum(e.sen[cj], 1 - S(2.2, 5.5, dd + 0.8 * N.n(1 / 14, 2, 0.5, 96)[cj])); w = np.zeros_like(h); w[cj] = 1 - S(30, 60, dd); e.cerca_s = np.maximum(getattr(e, "cerca_s", 0), w); e.sendas.append([t, q, y, ys]); s.append(None); s[-1] = ("lejos", ys)
        print("    pista a %s: %.0f m, cuesta máxima %.0f %%" % (t, L_, np.abs(np.diff(y)).max() / 2.5 * 100))
    for s_ in e.sitios:
        t, x, z, g, R, c, av = s_[:7]; lej = len(s_) > 7
        if t == "ciudad": s_ += [0.03, False]; continue
        ys = s_.pop()[1] if lej else float(np.interp(ini[c] + av, e.av, yr)); d = np.hypot(N.X - x, N.Z - z) + N.n(1 / 26, 2, 0.5, 61) * 2.6
        q = 1 - S(R, R + (90 if lej else 30 if n not in ("Laberinto", "Nubes") else 15), d)
        h = mez(h, ys + N.n(1 / 30, 2, 0.5, 62) * 0.10 * S(R * 0.72, R, d), q); e.pad = np.maximum(e.pad, 1 - S(R - 2, R + 5, d))
        h = montones(t, h, N, x, z, g, ys)
        s_.append(ys); s_.append(lej)
    for z in (0.0, LZ):
        yn = (e.ALTO if z == 0 else 3.0) if n == "Bajada" else 0.0
        d = np.hypot(N.X, N.Z - z) + N.n(1 / 34, 2, 0.5, 63) * 5
        h = mez(h, yn + N.n(1 / 40, 2, 0.5, 64) * 0.25, 1 - S(40, 105, d))
    e.h = h.astype(F); e.H = H1.astype(F)
    e.colores()
    e.rgb = np.asarray(e.rgb, F); e.roca = np.asarray(e.roca, F); e.bla = np.asarray(e.bla, F); e.urbano = 0.0
    if n == "Sierra":          # en la ciudad, tierra pisada y cemento roto; arriba, en los chalets, césped seco
        e.urbano, te = ciudad_plano.mascara(N); w = e.urbano[..., None]; v = N.n(1 / 40, 4, .55, 141)[..., None]; g = N.n(1 / 9, 3, .5, 142)[..., None]; b = np.array([.40, .345, .27], F) * (1 + .22 * v + .12 * g); c = np.array([.40, .375, .34], F) * (1 + .10 * g); q = S(.15, .45, v); b = b * (1 - q) + c * q; ce = np.array([.33, .31, .14], F) * (1 + .30 * v + .15 * g); q = np.clip(te[..., None] * .8 + S(.35, .6, -v) * .35, 0, 1); b = b * (1 - q) + ce * q
        e.rgb = (e.rgb * (1 - w) + b * w).astype(F); e.roca = e.roca * (1 - e.urbano); e.bla = e.bla * (1 - e.urbano) + .05 * e.urbano
    # el suelo pisado de las explanadas
    p = e.pad[..., None]
    gris = e.rgb * np.array([0.80, 0.77, 0.74], F) * (0.92 + 0.10 * N.n(1 / 9, 3, 0.55, 66)[..., None])
    e.rgb = e.rgb * (1 - p * 0.75) + gris * p * 0.75; e.bla = np.where(e.pad > 0.05, e.bla * (1 - e.pad) + 0.05 * e.pad, e.bla); e.roca = e.roca * (1 - e.pad)
    # la pista se ve pisada; las orillas, oscuras y con verde; donde quema, la tierra va tostada
    e.rgb = e.rgb * (1 - 0.20 * e.sen[..., None]); e.bla = e.bla * (1 - e.sen) + 0.10 * e.sen; e.roca = e.roca * (1 - e.sen)
    mo = S(-0.55, 0.02, e.hondo)[..., None]; e.rgb = e.rgb * (1 - mo) + e.rgb * np.array([0.50, 0.47, 0.42], F) * mo; ve = (S(-0.75, -0.30, e.hondo) * (1 - S(-0.18, 0.0, e.hondo)) * np.clip(0.55 + N.n(1 / 16, 3, 0.55, 94), 0, 1))[..., None]; e.rgb = e.rgb * (1 - ve * 0.7) + np.array([0.15, 0.20, 0.06], F) * ve * 0.7; e.bla = np.where(e.hondo > -0.4, e.bla * 0.4 + 0.12, e.bla); e.roca = np.where(e.hondo > -0.3, 0, e.roca)
    e.calor = np.zeros(N.nz, F); zz = N.z0 + np.arange(N.nz) * N.g
    for z0, z1, _ in CALOR.get(k, []): e.calor = np.maximum(e.calor, S(z0 - 140, z0 + 140, zz) * (1 - S(z1 - 140, z1 + 140, zz)))
    ca = e.calor[:, None] * np.clip(0.75 + 0.45 * N.n(1 / 110, 3, 0.55, 97), 0, 1); lu = e.rgb.mean(-1, keepdims=True); e.rgb = e.rgb * (1 - ca[..., None] * 0.62) + lu * np.array([1.02, 0.56, 0.34], F) * 0.72 * ca[..., None] * 0.62
    e.rgb = np.asarray(e.rgb, F); e.bla = np.asarray(e.bla, F); e.roca = np.asarray(e.roca, F)
    if n == "Bajada":
        e.h -= e.ALTO; e.H -= e.ALTO; e.yr = e.yr - e.ALTO
        for s in e.sitios:
            s[-2] -= e.ALTO
        for r in e.vados: r["y"] -= e.ALTO
        for s in e.sendas: s[2] = s[2] - e.ALTO
    print("  %s: %.0f s" % (n, time.time() - t0), flush=True)
    return e


CAMPOS = ("h", "rgb", "roca", "bla")
CAMPOG = ("H", "RGB")


def funde(es):
    """Cose cada desierto con sus vecinos y le pone la luz"""
    hay = lambda j: 0 <= j < len(es) and es[j] is not None
    crudos = [{c: getattr(e, c) for c in CAMPOS + CAMPOG} if e is not None else None for e in es]
    for k, e in enumerate(es):
        if e is None: continue
        for j, dz in ((k - 1, LZ), (k + 1, -LZ)):
            if not hay(j):
                continue
            for m, cp in ((e.N, CAMPOS), (e.M, CAMPOG)):
                z = m.z0 + np.arange(m.nz) * m.g
                w = S(FUN, -FUN, z) if j < k else S(LZ - FUN, LZ + FUN, z)          # cuánto manda el vecino
                f = np.nonzero(w > 0)[0]
                g = ((z[f] + dz - m.z0) / m.g).round().astype(int); ok = (g >= 0) & (g < m.nz); f, g = f[ok], g[ok]
                for c in cp:
                    a = getattr(e, c) if getattr(e, c) is not crudos[k][c] else crudos[k][c].copy()
                    b = crudos[j][c]; q = w[f][:, None] if a.ndim == 2 else w[f][:, None, None]
                    a[f] = a[f] * (1 - q) + b[g] * q
                    setattr(e, c, a.astype(F))
        # las explanadas, otra vez y ya con lo de los dos lados: un sitio pegado al cruce pisa dos sectores
        N, M = e.N, e.M; e.pad = np.zeros_like(e.h); h = e.h.copy()
        for z, yn in ((0.0, 0.0), (LZ, 0.0 if k < 12 else 3.0 - e.ALTO)):
            d = np.hypot(N.X, N.Z - z) + N.n(1 / 34, 2, 0.5, 63, wz=k * LZ) * 5; h = mez(h, yn, 1 - S(40, 110, d))
        for j, dz in ((k - 1, -LZ), (k, 0.0), (k + 1, LZ)):
            for t, x, z, g, R, c, av, ys, lej in (es[j].sitios if hay(j) else []):
                z = z + dz
                if t == "ciudad": continue
                if z < -200 or z > LZ + 200: continue
                d = np.hypot(N.X - x, N.Z - z) + N.n(1 / 26, 2, 0.5, 61, wz=k * LZ) * 2.6
                if j != k or z < 100: ys = 0.0 if j != k and dz > 0 or (j == k and z < 100) else ys
                h = mez(h, ys, 1 - S(R, R + (90 if lej else 30 if ORDEN[j] not in ("Laberinto", "Nubes") else 15), d)); h = montones(t, h, N, x, z, g, ys); e.pad = np.maximum(e.pad, 1 - S(R - 2, R + 5, d))
        if np.ndim(e.urbano): e.pad = np.maximum(e.pad, e.urbano)
        e.h = h.astype(F); ro = e.roca * (1 - e.pad); e.roca = ro.astype(F)
        # la gorda lleva lo que ha quedado en la fina
        ix = ((M.X - N.x0) / G4).round().astype(int); iz = ((M.Z - N.z0) / G4).round().astype(int)
        de = (ix >= 2) & (iz >= 2) & (ix < N.nx - 2) & (iz < N.nz - 2)
        bl = gaussian_filter(e.h, 1.6); H = e.H.copy(); H[de] = bl[iz[de], ix[de]]
        w = S(XM - 40, XM - 260, np.abs(M.X)); e.H = np.where(de, mez(e.H, H, w), e.H).astype(F)
    for k, e in enumerate(es):
        if e is None: continue
        N, M = e.N, e.M; t0 = time.time()
        def luz(sol):
            SOM = sombra(e.H, G16, sol, 0.05, 4000.0)
            return SOM, np.minimum(sombra(e.h, G4, sol, 0.045, 420.0), np.clip(N.de(SOM, M), 0, 1) * 1.15).clip(0, 1)
        e.SOM, e.som = luz(e.luz["sol"])
        for j in (k - 1, k + 1):
            if hay(j):
                S2, s2 = luz(es[j].luz["sol"])
                for m, c, b in ((M, "SOM", S2), (N, "som", s2)):
                    z = m.z0 + np.arange(m.nz) * m.g; w = (S(FUN, -FUN, z) if j < k else S(LZ - FUN, LZ + FUN, z))[:, None]
                    setattr(e, c, (getattr(e, c) * (1 - w) + b * w).astype(F))
        e.AO = cielo(e.H, G16, 1500.0); a = cielo(e.h, G4, 160.0)
        e.ao = np.minimum(a, np.clip(N.de(e.AO, M), 0, 1) + 0.12).clip(0, 1)
        print("  luz %s: %.0f s" % (ORDEN[k], time.time() - t0), flush=True)
    return es


def todo():
    f = CACHE + "/mundo.pkl"
    cs = caminos()
    es = [crudo(k, cs) if not SOLO or k in SOLO else None for k in range(13)]
    funde(es)
    return es


def mapa(cs, sale):
    import cv2
    e = 0.12
    im = np.full((int(LZ * 13 * e / 4) + 40, int(4 * (2600 * e)) + 40, 3), 235, np.uint8)
    for k, l in enumerate(cs):
        col = k // 4; fila = k % 4
        for j, c in enumerate(l):
            q = np.stack([im.shape[1] // 8 + col * im.shape[1] / 4 - c["p"][:, 0] * e, im.shape[0] - 20 - (fila * LZ + c["p"][:, 1]) * e * 13 / 16.0 * 1.0], 1)
            cv2.polylines(im, [q.astype(np.int32)], False, [(40, 60, 200), (200, 90, 30)][j], 2, cv2.LINE_AA)
    cv2.imwrite(sale, im)


if __name__ == "__main__":
    cs = caminos()
    print("total por los primeros: %.1f km" % (sum(l[0]["largo"] for l in cs) / 1000))
    mapa(cs, CACHE + "/mapa.png")
