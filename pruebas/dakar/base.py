"""DAKAR PURO: lo común a todas las etapas (trazado, mallas de alturas, luz cocida y vista previa)."""
import ctypes as ct, numpy as np, subprocess, os
from scipy.ndimage import gaussian_filter1d, gaussian_filter, minimum_filter, map_coordinates, zoom
aqui = os.path.dirname(os.path.abspath(__file__))
os.makedirs("/tmp/dk", exist_ok=True)
SO = "/tmp/dk/suelo.so"
if not os.path.exists(SO) or os.path.getmtime(SO) < os.path.getmtime(aqui + "/suelo.c"):
    subprocess.check_call(["gcc", "-O3", "-march=native", "-ffast-math", "-fopenmp", "-shared", "-fPIC", aqui + "/suelo.c", "-o", SO, "-lm"])
C = ct.CDLL(SO)
F = np.float32
fp = lambda a: a.ctypes.data_as(ct.POINTER(ct.c_float))
f_ = ct.c_float
G4, G16 = 4.0, 16.0
PASO = 5.0


def S(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def mez(a, b, t):
    return a + (b - a) * t


def ruido(X, Z, f, oc=4, ga=0.5, sem=1, modo=0):
    X = np.ascontiguousarray(X, F); Z = np.ascontiguousarray(Z, F)
    o = np.empty(X.shape, F)
    C.ruido(fp(X), fp(Z), fp(o), ct.c_long(X.size), f_(f), oc, f_(ga), ct.c_uint(sem), modo)
    return o


def relaja(h, g, tg, n, mas=None):
    h = np.ascontiguousarray(h, F).copy()
    m = None if mas is None else fp(np.ascontiguousarray(mas, F))
    if mas is not None:
        mas = np.ascontiguousarray(mas, F); m = fp(mas)
    C.relaja(fp(h), h.shape[1], h.shape[0], f_(g), f_(tg), n, m)
    return h


def lluvia(h, g, gotas, sem=1, arranca=0.3, suelta=0.3, radio=3, mas=None):
    h = np.ascontiguousarray(h, F).copy()
    m = None
    if mas is not None:
        mas = np.ascontiguousarray(mas, F); m = fp(mas)
    h0 = h.copy()
    C.lluvia(fp(h), h.shape[1], h.shape[0], f_(g), ct.c_long(int(gotas)), ct.c_uint(sem), f_(arranca), f_(suelta), radio, m)
    tope = 1.6 * g          # que ninguna gota monte una torre donde no la había
    return relaja(np.clip(h, h0 - 9 * tope, h0 + tope), g, 1.5, 8, mas)


def sombra(h, g, sol, blando=0.05, largo=900.0):
    h = np.ascontiguousarray(h, F); o = np.empty(h.shape, F)
    C.sombra(fp(h), h.shape[1], h.shape[0], f_(g), f_(sol[0]), f_(sol[1]), f_(sol[2]), f_(blando), f_(largo), fp(o))
    return o


def cielo(h, g, largo):
    h = np.ascontiguousarray(h, F); o = np.empty(h.shape, F)
    C.cielo(fp(h), h.shape[1], h.shape[0], f_(g), f_(largo), fp(o))
    return o


class Malla:
    """Una rejilla del mundo con lo que hay que saber de cada casilla"""
    def __init__(s, x0, z0, nx, nz, g, r, hasta):
        s.x0, s.z0, s.nx, s.nz, s.g = x0, z0, nx, nz, g
        x = x0 + np.arange(nx, dtype=F) * g; z = z0 + np.arange(nz, dtype=F) * g
        s.X, s.Z = np.meshgrid(x, z)
        s.X = s.X.astype(F); s.Z = s.Z.astype(F)
        s.A = np.empty((nz, nx), F); s.L = np.empty((nz, nx), F)
        rx = np.ascontiguousarray(r[:, 0], F); rz = np.ascontiguousarray(r[:, 1], F)
        C.cerca(fp(rx), fp(rz), len(rx), f_(PASO), nx, nz, f_(x0), f_(z0), f_(g), f_(hasta), fp(s.A), fp(s.L))
        s.A -= 200.0          # la ruta empieza 200 m antes de la salida
        s.D = np.abs(s.L)

    def n(s, f, oc=4, ga=0.5, sem=1, modo=0, wx=0.0, wz=0.0, ex=1.0, ez=1.0, giro=0.0):
        c, q = np.cos(giro), np.sin(giro)
        return ruido(((s.X + wx) * c - (s.Z + wz) * q) * ex, ((s.X + wx) * q + (s.Z + wz) * c) * ez, f, oc, ga, sem, modo)

    def de(s, V, m):          # valores de otra malla m llevados a esta
        fx = (s.X - m.x0) / m.g; fz = (s.Z - m.z0) / m.g
        return map_coordinates(V, [fz, fx], order=3 if V.dtype == F and s.g < m.g else 1, mode="nearest", output=F)

    def en(s, V, x, z):
        q = map_coordinates(V, [np.atleast_1d((np.asarray(z) - s.z0) / s.g), np.atleast_1d((np.asarray(x) - s.x0) / s.g)], order=1, mode="nearest")
        return q if np.ndim(x) else float(q[0])


def traza(plan):
    """plan = [(metros, grados a la derecha)]. Devuelve puntos cada 5 m (desde 200 m antes de la salida), rumbos, curvatura y curvas para el roadbook"""
    k, cur, av = [], [], 0.0
    for q in plan:
        m = max(1, int(round(q[0] / PASO)))
        if abs(q[1]) >= 16:
            cur.append([round(av, 1), 1 if q[1] > 0 else -1, abs(q[1]), m * PASO])
        k += [-np.radians(q[1]) / m] * m
        av += m * PASO
    k = np.array(k)
    k = gaussian_filter1d(k, 1.7, mode="constant")
    k[:14] = 0
    k = np.concatenate([np.zeros(40), k, np.zeros(60)])          # 200 m antes y 300 después de la meta
    th = np.cumsum(k) - k * 0.5
    p = np.zeros((len(k) + 1, 2))
    p[1:, 0] = np.cumsum(np.sin(th)) * PASO; p[1:, 1] = np.cumsum(np.cos(th)) * PASO
    p -= p[40]
    return p, th, k / PASO, cur, av


def aparta(p, lejos=70):          # lo más cerca que pasa la ruta de sí misma (en trozos que no son seguidos)
    q = p[::4]
    d = np.hypot(q[:, None, 0] - q[None, :, 0], q[:, None, 1] - q[None, :, 1])
    i = np.arange(len(q))
    d[np.abs(i[:, None] - i[None, :]) < lejos // 4] = 1e9
    return d.min()


def busca(planes, sep, intentos=4000, lejos=70):
    mejor = (-1, None)
    for s in range(intentos):
        pl = planes(np.random.default_rng(s))
        p, *_ = traza(pl)
        a = aparta(p, lejos)
        if a > mejor[0]:
            mejor = (a, pl, s)
        if a >= sep:
            break
    print("  trazado: semilla", mejor[2], "se acerca a sí mismo a", round(float(mejor[0])), "m")
    return mejor[1]


def lin(*c):
    return np.array(c, F)


def pinta(*capas):
    """capas = [(color, peso)...] una encima de otra"""
    o = None
    for c, w in capas:
        c = np.asarray(c, F)
        if o is None:
            o = c if w is None else np.broadcast_to(c, np.shape(w) + (3,)).copy()
        else:
            w = np.clip(w, 0, 1)[..., None]
            o = o * (1 - w) + c * w
    return o.astype(F)


def tono(img, exp=1.0):
    x = np.clip(img * exp, 0, None)
    x = x / (1 + np.maximum(0, x - 0.72) * 0.9) if False else x
    return np.where(x < 0.0031308, x * 12.92, 1.055 * np.clip(x, 1e-6, 1) ** (1 / 2.4) - 0.055)


def normales(h, g):
    gx = np.zeros_like(h); gz = np.zeros_like(h)
    gx[:, 1:-1] = (h[:, 2:] - h[:, :-2]) / (2 * g); gz[1:-1] = (h[2:] - h[:-2]) / (2 * g)
    m = 1 / np.sqrt(1 + gx * gx + gz * gz)
    return -gx * m, m, -gz * m


def parametros(luz):
    P = np.zeros(25, F)
    P[0:3] = luz["sol"]; P[3:6] = luz["hor"]; P[6:9] = luz["cen"]; P[9:12] = luz["glow"]
    P[12:15] = luz["luz"]; P[15:18] = luz["cielo"]; P[18:21] = luz["rebote"]
    P[21] = luz["niebla"]; P[22:25] = luz.get("baja", (0, 30, 0))
    return P


def vista(e, av, la=0.0, alto=3.2, atras=0.0, yaw=0.0, pit=-0.06, fov=70, W=640, A=360, abs_y=None):
    i = int(np.clip((av + 200) / PASO, 0, len(e.r) - 2)); t = e.r[i + 1] - e.r[i]; t = t / np.hypot(*t)
    x = e.r[i, 0] + t[1] * la; z = e.r[i, 1] - t[0] * la
    y = float(e.N.en(e.h, x, z)) + alto if abs_y is None else abs_y
    cam = np.array([x, y, z], F); img = np.empty((A, W, 3), F); P = parametros(e.luz)
    N, M = e.N, e.M
    q = [np.ascontiguousarray(a, F) for a in (e.h, e.rgb, e.som, e.ao, e.H, e.RGB, e.SOM, e.AO)]
    C.vista(*[fp(a) for a in q[:4]], N.nx, N.nz, f_(N.x0), f_(N.z0), f_(N.g), *[fp(a) for a in q[4:]], M.nx, M.nz, f_(M.x0), f_(M.z0), f_(M.g),
            fp(cam), f_(np.arctan2(t[0], t[1]) + yaw), f_(pit), f_(np.radians(fov)), W, A, fp(P), fp(img))
    return (tono(img) * 255).clip(0, 255).astype(np.uint8)


def sol(az, el):
    """az en grados respecto al arranque (0 = de frente, + = a la izquierda)"""
    a, b = np.radians(az), np.radians(el)
    return (float(np.sin(a) * np.cos(b)), float(np.sin(b)), float(np.cos(a) * np.cos(b)))


class Etapa:
    nom = sub = ""
    clave = ""
    sem = 1
    margen = 3000.0
    coches = 100          # con cuántos se corre
    blando_ruta = 0.12
    sep = 260.0
    embudo = (110.0, 420.0)          # entre qué metros se estrecha la salida
    salida = 60.0          # medio ancho llano en la parrilla
    suave = 26          # muestras de 5 m con las que se alisa la rasante
    pend = 0.16          # pendiente máxima de la ruta
    mesas = 0.0
    planes = None

    def plan(s, rng):
        raise NotImplementedError

    def monta(s, rapido=False):
        import time
        t0 = time.time()
        s.pl = busca(s.plan, s.sep)
        s.r, s.th, s.k, s.curvas, s.meta = traza(s.pl)
        s.av = np.arange(len(s.r)) * PASO - 200.0
        a, b = s.r.min(0), s.r.max(0)
        x0, z0 = np.floor((a - 420) / 64) * 64
        x1, z1 = np.ceil((b + 420) / 64) * 64
        s.N = N = Malla(x0, z0, int((x1 - x0) / G4) + 1, int((z1 - z0) / G4) + 1, G4, s.r, 560.0)
        X0, Z0 = np.floor((a - s.margen) / 512) * 512
        X1, Z1 = np.ceil((b + s.margen) / 512) * 512
        s.M = M = Malla(X0, Z0, int((X1 - X0) / G16) + 1, int((Z1 - Z0) / G16) + 1, G16, s.r, 2300.0)
        H = s.grande(M).astype(F)
        s.H0 = H
        s.yr = s.rasante(H)
        y = np.interp(M.A, s.av, s.yr).astype(F)
        H1 = mez(y, H, s.borde(M))
        h = N.de(H, M) + s.fino(N)
        y = np.interp(N.A, s.av, s.yr).astype(F)
        # donde dos tramos pasan cerca a distinta altura, el talud de en medio se reparte en vez de quedar un tajo
        y = mez(y, gaussian_filter(y, 5), S(s.w0 + 1, s.w0 + 16, N.D))
        k = s.borde(N)
        s.llano = 1 - k
        h = mez(y + s.cama(N), h, k)
        h = s.retoca(N, h, y)
        # la rejilla grande lleva lo que ha quedado en la fina
        s.h = h.astype(F)
        ix = ((M.X - N.x0) / G4).round().astype(int); iz = ((M.Z - N.z0) / G4).round().astype(int)
        de = (ix >= 2) & (iz >= 2) & (ix < N.nx - 2) & (iz < N.nz - 2)
        s.H = H1.astype(F)
        bl = gaussian_filter(s.h, 1.6)
        s.H[de] = bl[iz[de], ix[de]]
        s.luces()
        s.colores()
        print("  %s: %d m, rejilla %dx%d, %.0f s" % (s.nom, s.meta, N.nx, N.nz, time.time() - t0))
        return s

    def rasante(s, H):
        y = s.M.en(H, s.r[:, 0], s.r[:, 1])
        y = gaussian_filter1d(y, s.suave, mode="nearest")
        i0 = int(200 / PASO)
        y -= y[i0]
        y *= S(40, 260, s.av)
        d = np.clip(np.diff(y) / PASO, -s.pend, s.pend)
        d = gaussian_filter1d(d, 4, mode="nearest")
        y = np.concatenate([[0], np.cumsum(d) * PASO]); y -= y[i0]
        s.H0 += 0
        s.base_y = 0.0
        return y + s.saltos(s.av)

    def saltos(s, a):
        return np.zeros_like(a)

    w0, w1 = 16.0, 70.0

    def anchos(s, m):
        a = S(s.embudo[1], s.embudo[0], m.A)          # la parrilla necesita sitio, y el pelotón, metros para estirarse
        return mez(s.w0, s.salida, a), mez(s.w1, s.salida + 60, a)

    def borde(s, m):
        a, b = s.anchos(m)
        return S(a, b, m.D)

    def fino(s, m):
        return 0.0

    def cama(s, m):
        return 0.0

    def retoca(s, m, h, y):
        return h

    amb = 1.0

    def luces(s):
        so = s.luz["sol"]
        s.SOM = sombra(s.H, G16, so, 0.05, 4000.0)
        s.som = np.minimum(sombra(s.h, G4, so, 0.045, 420.0), np.clip(s.N.de(s.SOM, s.M), 0, 1) * 1.15).clip(0, 1)
        s.AO = cielo(s.H, G16, 1500.0)
        a = cielo(s.h, G4, 160.0)
        s.ao = np.minimum(a, np.clip(s.N.de(s.AO, s.M), 0, 1) + 0.12).clip(0, 1)


def hoja(e, tomas, sale, cols=2, W=640, A=360):
    import cv2
    fs = [vista(e, *t[:2], **(t[2] if len(t) > 2 else {}), W=W, A=A) for t in tomas]
    while len(fs) % cols:
        fs.append(np.zeros_like(fs[0]))
    im = np.vstack([np.hstack(fs[i:i + cols]) for i in range(0, len(fs), cols)])
    cv2.imwrite(sale, im[..., ::-1], [cv2.IMWRITE_JPEG_QUALITY, 88])
