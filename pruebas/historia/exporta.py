"""Saca el mundo de la historia a /tmp/hi: hi_obra (edificios y texturas) y hi_00…hi_12 (suelo, cosas y sitios de cada sector)"""
import sys, json, importlib.util, os, time
import numpy as np
from mundo import *
import casas, cabina, ciudad
from kit import L, fp, giro
import ctypes as ct
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
sp = importlib.util.spec_from_file_location("exporta_dakar", aqui + "/../dakar/exporta.py"); xd = importlib.util.module_from_spec(sp); sp.loader.exec_module(xd)
u8 = lambda a: np.clip(np.round(np.asarray(a) * 255), 0, 255).astype(np.uint8)


# ------------------------------------------------------------------ edificios

def empaqueta(b, k, trozo=0, centro=75.0, R=6):
    """Mete un modelo en b y devuelve su ficha. trozo: de cuántos metros son los pedazos en que se parte (0: entero)"""
    P, N, C_, U, M, T, ao = k.m
    v = np.zeros(len(P), bool)
    for a, c in k.vidrio: v[a:c] = True
    cel = np.zeros(len(P), int)
    if trozo:          # lo muy grande va partido en trozos de 30 m: así no se dibuja entero cuando solo se ve una calle
        a = 0
        for q in k.P: me = q[:, [0, 2]].mean(0); cel[a:a + len(q)] = int(np.floor((me[0] + centro) / trozo)) * 100 + int(np.floor((me[1] + centro) / trozo)); a += len(q)
        pe = np.argsort(cel, kind="stable"); inv = np.empty(len(pe), int); inv[pe] = np.arange(len(pe)); P, N, C_, U, M, ao, v, cel = (q[pe] for q in (P, N, C_, U, M, ao, v, cel)); T = inv[T]; k.m = (P, N, C_, U, M, T, ao)
    ar = np.linalg.norm(np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]), axis=1) / 2
    _, w = np.unique(np.round(P * 500).astype(np.int64), axis=0, return_inverse=True); w = w.ravel(); W = w[T]; m_ = int(w.max()) + 1          # de lejos, los cacharros (trozos sueltos pequeños) ni se dibujan: van al final de la lista
    tr = connected_components(coo_matrix((np.ones(len(W) * 2), (np.r_[W[:, 0], W[:, 1]], np.r_[W[:, 1], W[:, 2]])), (m_, m_)), directed=False)[1][W[:, 0]]; at = np.bincount(tr, ar)[tr]
    nt_ = np.bincount(tr)[tr]; fino = (at / nt_ < .35) & (at < 40) if trozo == 64 else np.zeros(len(at), bool); cl = np.where(v[T[:, 0]], 3, np.where((at >= 3.0) & ~fino, 0, np.where((at >= 0.45) | fino & (at >= 1.5), 1, 2))); ct_ = cel[T[:, 0]]; od = np.lexsort((cl, ct_)); T, cl, ct_ = T[od], cl[od], ct_[od]; tz = []          # los cristales, al final: van en otra superficie
    for c in np.unique(ct_):
        i0, i1 = np.searchsorted(ct_, [c, c + 1]); v0, v1 = np.searchsorted(cel, [c, c + 1]); q = cl[i0:i1]; tz.append([int(v0), int(v1 - v0), int(i0), int(i1 - i0), int((q < 3).sum()), int((q < 1).sum()), int((q < 2).sum())])
    no, lo = (tz[0][4], tz[0][5:7]) if len(tz) == 1 else (len(T), [])
    o = len(b); b += P.astype("<f4").tobytes() + N.astype("<f4").tobytes() + u8(np.hstack([C_ * 0.5, ao[:, None]])).tobytes() + U.astype("<f4").tobytes()
    m = np.stack([M[:, 0], M[:, 1] * 255, M[:, 2] * 255, M[:, 3] * 255], 1); b += np.clip(np.round(m), 0, 255).astype(np.uint8).tobytes() + T.astype("<i4").tobytes()
    g = P.min(0), P.max(0)
    return dict(nv=len(P), nt=len(T), no=no, l=lo, tz=tz if len(tz) > 1 else [], o=o, cajas=[round(float(v), 3) for q in k.cajas for v in q], botin=[round(float(v), 3) for q in k.botin for v in q], serv=[[q[0]] + [round(float(v), 3) for v in q[1:]] for q in k.serv], notas=[[round(float(v), 3) for v in q] for q in k.notas], R=R)


def obra():
    b = bytearray(); d = {}; ks = {}
    for n, f in {**casas.TODAS, **casas.MUEVE, **cabina.TODAS, **ciudad.SUELTOS}.items():
        k = f().cierra(128); ks[n] = k; d[n] = empaqueta(b, k, 30 if R_DE.get(n, 0) > 40 else 0, R=R_DE.get(n, 6))
    ca = [open("/tmp/hi/capas/%02d.webp" % i, "rb").read() for i in range(len(casas.NOM))]
    d["_capas"] = []
    for c in ca:
        d["_capas"].append([len(b), len(c)]); b += c
    json.dump(d, open("/tmp/hi/obra.json", "w")); open("/tmp/hi/obra.bin", "wb").write(b); print("edificios: %d, %.2f MB" % (len(ks), len(b) / 1e6)); return ks


# ------------------------------------------------------------------ cosas del camino

def comun(p):
    e = p.e; r = np.random.default_rng(e.sem + 900); e.controles = []
    fin = [a - PASO for a in e.ini[1:]] + [e.meta]
    for a0, a1 in zip(e.ini, fin):
        a = a0 + 150.0
        while a < a1 - 120:
            e.controles.append([round(a, 1), e.puerta]); a += r.uniform(240, 330)
        for s_ in (-1, 1):
            q = np.arange(a0 + 95 + (21 if s_ > 0 else 0), a1 - 90, 42.0); x, z, g = p.ruta(q, s_ * e.estacas); p.pon("estaca", x, z, g)


class Puestas(xd.Puestas):
    def pon(s, t, x, z, giro=None, k=1.0, col=(1, 1, 1), hunde=0.0, radio=0.0, y=None, alto=3.0, plano=False, tumba=0.0):
        x, z = np.atleast_1d(np.asarray(x, float)), np.atleast_1d(np.asarray(z, float)); n = len(x)
        if n == 0: return
        m = (z >= 0) & (z < LZ) & (np.abs(x) < XM - 20)
        if np.ndim(s.e.urbano) and t != "hierba": m &= (s.e.N.en(s.e.urbano, x, z) < .02) & ((np.abs(x) > 15) | (z < 250) | (z > 3700))
        for t_, sx, sz, g, R, c, av, ys, _ in s.e.sitios:
            if t_ != 'ciudad': m &= np.hypot(x - sx, z - sz) > R + (3 if t not in ("camion", "pecio") else 14)
        if t not in ("estaca", "junco"): m &= (s.e.N.en(s.e.hondo, x, z) < -0.30) & (s.e.N.en(s.e.sen, x, z) < 0.05)
        t = "mata" if t in ("junco", "hierba") else t
        if t != "estaca":
            for zn in (0.0, LZ): m &= np.hypot(x, z - zn) > 62
        g = lambda v: v if v is None or np.ndim(v) == 0 or (np.ndim(v) == 1 and len(np.atleast_1d(v)) == 3 and n != 3) else np.broadcast_to(np.asarray(v, float), (n,) + np.shape(v)[1:])[m]
        co = np.asarray(col, float); co = co[m] if co.ndim == 2 else co
        super().pon(t, x[m], z[m], g(giro), g(k), co, g(hunde), radio, g(y), alto, plano, tumba)


xd.comun = comun; xd.Puestas = Puestas
for E_, q in ((Bajada, "bajada"), (Volcan, "volcan"), (Canones, "laberinto")): E_.clave = q


def hierbajos(p, ocupa):
    """En la ciudad, lo que ha crecido estos años: al pie de los muros, en los patios y en los descampados"""
    import shapely; e = p.e; r = np.random.default_rng(77); n = 90000; x, z = r.uniform(-400, 400, n), r.uniform(880, 2780, n); u = e.N.en(e.urbano, x, z); q = shapely.points(x, z); shapely.prepare(ocupa); m = (u > .9) & ~shapely.contains(ocupa, q); x, z, q = x[m], z[m], q[m]; d = shapely.distance(ocupa, q); c = .5 + .5 * np.sin(x * .07 + 2 * np.sin(z * .031)) * np.sin(z * .053); m = r.random(len(x)) < .16 * np.exp(-d / 1.3) + .15 * c ** 2; x, z = x[m], z[m]; k = len(x); print("  hierbajos", k)
    p.pon("hierba", x, z, r.uniform(0, 6.28, k), r.uniform(.45, 1.1, k), np.stack([r.uniform(.62, 1.0, k), r.uniform(.66, .95, k), r.uniform(.45, .65, k)], 1))


def orillas(p):
    """Juncos en las orillas y estacas a los lados de las pistas"""
    e = p.e; r = np.random.default_rng(e.sem + 950)
    for q in e.vados:
        x = r.uniform(-XM + 40, XM - 40, 1500); w = q["w"] * (1 + 0.20 * np.sin(x / 170 + ORDEN.index(e.ORD)) + 0.10 * np.sin(x / 61 + 2 * ORDEN.index(e.ORD))); z = eje_rio(x, q["zc"], ORDEN.index(e.ORD), q["ri"]) + r.choice([-1, 1], len(x)) * (w + r.uniform(-4, 5, len(x))); d = e.N.en(e.hondo, x, z); ca = np.min([np.abs(x - c) for c in q["xc"]], 0); m = (d > -0.55) & (d < 0.22) & (ca > 9) & (np.sin(x / 23) + r.uniform(-1, 1, len(x)) > -.2) & ((ca < 420) | (r.random(len(x)) < .35)); g = r.uniform(.75, 1.15, (m.sum(), 1)) * np.array([.42, .62, .22]); p.pon("junco", x[m], z[m], None, r.uniform(1.2, 2.6, m.sum()), g)
    for t, q, y, ys in e.sendas:
        for i in range(14, len(q) - 20, 20): v = q[i + 1] - q[i]; v /= np.hypot(*v); s = 1 if (i // 20) % 2 else -1; p.pon("estaca", q[i, 0] + v[1] * 5.2 * s, q[i, 1] - v[0] * 5.2 * s, np.arctan2(v[0], v[1]))


def sombras_de_casas(e, ks):
    """Lo que tapa cada edificio: su propia luz por vértice y la sombra que echa en el suelo"""
    N = e.N; o = []; so = np.array(e.luz["sol"], float)
    for t, x, z, g, R, c, av, ys, _ in e.sitios:
        k = ks[t]; loc = giro(g).T @ so; P = k.m[0]; W = P @ giro(g).T + [x, 0, z]; te = np.clip(N.en(e.som, W[:, 0], W[:, 2]), 0, 1); s = k.al_sol(loc) * te; o.append(u8(s))
        ra = max(60, R + 32); i0, i1 = int((x - ra - N.x0) / G4), int((x + ra - N.x0) / G4); j0, j1 = int((z - ra - N.z0) / G4), int((z + ra - N.z0) / G4); q = np.s_[max(0, j0):j1, max(0, i0):i1]
        Q = np.stack([N.X[q].ravel() - x, e.h[q].ravel() - ys + 0.03, N.Z[q].ravel() - z], 1) @ giro(g); Q = np.ascontiguousarray(Q, F); nn = np.ascontiguousarray(np.tile([0, 1, 0], (len(Q), 1)), F); f = np.empty(len(Q), F); w = np.array(loc, F)
        L.sol(fp(Q), fp(nn), len(Q), fp(w), ct.c_float(0.035), 16, ct.c_float(70.0), fp(f)); e.som[q] *= f.reshape(e.som[q].shape)
    return o


# ------------------------------------------------------------------ suelo

def tejas(e, k):
    N, M = e.N, e.M; e.nx, e.ny, e.nz = normales(e.h, G4); mx, my, mz = normales(e.H, G16); lista, datos = [], bytearray()

    def mete(x0, z0, paso, h, so, ao, rgb, ro, nx, nz, la, bl):
        u = np.clip(np.round((h + 450.0) * 50), 0, 65535).astype(np.uint16)
        c0 = np.stack([(u >> 8).astype(np.uint8), (u & 255).astype(np.uint8), u8(so), u8(ao)], -1); c1 = np.dstack([u8(rgb) & 0xFE, u8(ro)])
        c2 = np.stack([u8(nx * 0.5 + 0.5), u8(nz * 0.5 + 0.5), np.clip(np.round(la * 2 + 127.5), 0, 255).astype(np.uint8), u8(bl)], -1); lista.append([int(x0), int(z0), paso, len(datos)])
        for c in (c0, c1, c2): datos.extend(c.astype(np.uint8).tobytes())
    n1x, n1z = (N.nx - 1) // 32, (N.nz - 1) // 32; fina = np.zeros((n1z * 2, n1x * 2), int)
    for j in range(n1z):
        for i in range(n1x):
            s = np.s_[j * 32:j * 32 + 33, i * 32:i * 32 + 33]; d = N.D[s].min()
            if d < 290 or e.pad[s].max() > 0.05 or np.max(np.asarray(e.cerca_s)[s] if np.ndim(e.cerca_s) else 0) > 0.05 or (e.hondo[s].max() > -2 and d < 420): fina[j * 2:j * 2 + 2, i * 2:i * 2 + 2] = 1 if d < 46 or e.pad[s].max() > 0.05 or (e.hondo[s].max() > -1 and d < 260) else 2
    dentro = lambda z: 0 <= z < LZ + (192 if k == 12 else 0); h = e.h
    # donde acaba lo fino, sus bordes van rectos de 32 en 32 m: los mismos puntos que lo gordo, para que no quede escalón
    hay = lambda j, i: 0 <= i < fina.shape[1] and (not 0 <= j < fina.shape[0] or fina[j, i] > 0)

    def cose(hh, j, i, n, paso):          # n: casillas de 64 m que mide la teja
        cada = 32 // paso; f = np.arange(17) / cada; f0 = np.minimum(np.floor(f).astype(int), 16 // cada - 1); w = f - f0
        for bo, fu in ((np.s_[:, 0], [(j + q, i - 1) for q in range(n)]), (np.s_[:, 16], [(j + q, i + n) for q in range(n)]), (np.s_[0, :], [(j - 1, i + q) for q in range(n)]), (np.s_[16, :], [(j + n, i + q) for q in range(n)])):
            if not all(hay(*q) for q in fu): v = hh[bo].copy(); hh[bo] = v[f0 * cada] * (1 - w) + v[(f0 + 1) * cada] * w
        return hh
    for j in range(n1z * 2):
        for i in range(n1x * 2):
            z0 = N.z0 + j * 64
            if fina[j, i] == 1 and dentro(z0):
                a, b = j * 16, i * 16; s = np.s_[a:a + 17, b:b + 17]; hh = h[s].copy()
                for dj, di, bo in ((0, -1, np.s_[:, 0]), (0, 1, np.s_[:, 16]), (-1, 0, np.s_[0, :]), (1, 0, np.s_[16, :])):
                    jj, ii = j + dj, i + di
                    if 0 <= jj < fina.shape[0] and 0 <= ii < fina.shape[1] and fina[jj, ii] == 2: v = hh[bo]; v[1::2] = (v[:-1:2] + v[2::2]) / 2; hh[bo] = v
                mete(N.x0 + b * 4, z0, 4, cose(hh, j, i, 1, 4), e.som[s], e.ao[s], e.rgb[s], e.roca[s], e.nx[s], e.nz[s], N.L[s].clip(-63, 63), e.bla[s])
            elif fina[j, i] == 2 and i % 2 == 0 and j % 2 == 0 and dentro(z0):
                a, b = j * 16, i * 16; s = np.s_[a:a + 33:2, b:b + 33:2]; mete(N.x0 + b * 4, z0, 8, cose(h[s].copy(), j, i, 2, 8), e.som[s], e.ao[s], e.rgb[s], e.roca[s], e.nx[s], e.nz[s], N.L[s].clip(-63, 63), e.bla[s])
    n4 = sum(1 for t in lista if t[2] == 4); n8 = len(lista) - n4
    lejos = lambda z: dentro(z) or (k == 0 and z < 0) or (k == 12 and z >= LZ)
    for paso, ve in ((32, 2), (128, 8)):
        kk = paso // 16; low = minimum_filter(e.H, 3 if kk == 2 else 5)[::kk, ::kk] - (1.2 if kk == 2 else 3.0); som = gaussian_filter(e.SOM, kk * 0.5)[::kk, ::kk]; ao = gaussian_filter(e.AO, kk * 0.5)[::kk, ::kk]
        col = np.dstack([gaussian_filter(e.RGB[..., c], kk * 0.5)[::kk, ::kk] for c in range(3)]); hs = gaussian_filter(e.H, kk * 0.45); a_, b_, c_ = normales(hs, G16); nx, nz = a_[::kk, ::kk], c_[::kk, ::kk]; ro = S(0.93, 0.75, my)[::kk, ::kk] if e.con_roca else np.zeros_like(low); D = M.D[::kk, ::kk]
        bl = np.full_like(low, 0.3)
        if paso == 32:          # debajo de lo fino, hundido; en su borde, exacto a lo fino; fuera, el suelo de verdad
            vx = M.x0 + np.arange(low.shape[1]) * 32; vz = M.z0 + np.arange(low.shape[0]) * 32; toca = np.zeros(low.shape, int)
            for dz in (-1, 0):
                for dx in (-1, 0):
                    ci = np.floor((vx + dx * 0.5 - N.x0) / 64).astype(int); cj = np.floor((vz + dz * 0.5 - N.z0) / 64).astype(int); ok = ((ci >= 0) & (ci < n1x * 2))[None] & ((cj >= 0) & (cj < n1z * 2))[:, None]
                    toca += ok & (fina[cj.clip(0, n1z * 2 - 1)][:, ci.clip(0, n1x * 2 - 1)] > 0)
            ix = np.round((vx - N.x0) / G4).astype(int).clip(0, N.nx - 1); iz = np.round((vz - N.z0) / G4).astype(int).clip(0, N.nz - 1); q = np.ix_(iz, ix); bo = (toca > 0) & (toca < 4); den = toca == 4
            low = np.where(bo, h[q], np.where(den, low - 60.0, e.H[::kk, ::kk])); som = np.where(bo, e.som[q], som); ao = np.where(bo, e.ao[q], ao); ro = np.where(bo, e.roca[q], ro); nx = np.where(bo, e.nx[q], nx); nz = np.where(bo, e.nz[q], nz); bl = np.where(bo, e.bla[q], bl); col = np.where(bo[..., None], e.rgb[q], col)
        for j in range(0, low.shape[0] - 16, 16):
            for i in range(0, low.shape[1] - 16, 16):
                z0 = M.z0 + j * paso; s = np.s_[j:j + 17, i:i + 17]; d = D[s].min()
                if not lejos(z0) or (paso == 32 and (d > 1500 or z0 < -1000 or z0 > LZ + 1000 or den[s].all())) or (paso == 128 and D[s].max() < 1400): continue
                hun = 0.0 if paso == 32 else 45.0 * S(1400, 1150, D[s]); mete(M.x0 + i * paso, z0, paso, low[s] - hun, som[s], ao[s], col[s], ro[s], nx[s], nz[s], np.full((17, 17), 63.0), bl[s])
    print("  %s: tejas %d de 4 m, %d de 8 m, %d lejanas, %.2f MB" % (ORDEN[k], n4, n8, len(lista) - n4 - n8, len(datos) / 1e6), flush=True); return lista, bytes(datos)


def malla_rio(e, k, r):
    """La lámina de agua: filas cada 16 m de un lado a otro, con lo hondo que está cada punto"""
    N = e.N; x = np.arange(-XM + 16, XM - 15, 16.0); w = r["w"] * (1 + 0.20 * np.sin(x / 170 + k) + 0.10 * np.sin(x / 61 + 2 * k)) + 9; zc = eje_rio(x, r["zc"], k, r["ri"]); t = np.array([-1, -.8, -.5, 0, .5, .8, 1.0]); X = np.repeat(x[:, None], 7, 1); Z = zc[:, None] + w[:, None] * t
    d = r["y"] - N.en(e.h, X.ravel(), Z.ravel()); return dict(x0=float(x[0]), n=len(x), z=[round(float(v), 1) for v in zc], w=[round(float(v), 1) for v in w], d=[round(float(v), 2) for v in np.clip(d, -1, 2.5)])


def bocas(e, k):
    """Donde quema, chorros de vapor que salen del suelo, a los lados de los caminos"""
    o = []; r = np.random.default_rng(700 + k)
    for z0, z1, _ in CALOR.get(k, []):
        for _ in range(900):
            if len(o) >= 16: break
            x, z = r.uniform(-900, 900), r.uniform(z0 + 60, z1 - 60); d = float(e.N.en(e.N.D, np.array([x]), np.array([z]))[0])
            if 11 < d < 75 and float(e.N.en(e.pad, np.array([x]), np.array([z]))[0]) < .01 and all(np.hypot(x - q[0], z - q[2]) > 70 for q in o): o.append([round(x, 1), round(float(e.N.en(e.h, np.array([x]), np.array([z]))[0]), 2), round(z, 1)])
    return o


def ciudad_():
    """VALDESOL: su malla va aparte, ya partida en trozos de 64 m"""
    t0 = time.time(); k = ciudad.levanta(); a = 0          # las texturas que se repiten, cerca de cero: así caben en 16 bits
    for U, M in zip(k.U, k.M):
        if casas.NOM[int(M[0][0])] not in ("pintadas", "letreros", "letreros2", "papeles", "relojes"): U -= np.round(U.mean(0))
    k.cierra(40); b = bytearray(); d = empaqueta(b, k, 64, 1024.0, R_DE["ciudad"]); d["zonas"] = k.zonas; d["obst"] = k.obst; json.dump(d, open("/tmp/hi/ciudad.json", "w")); open("/tmp/hi/ciudad.bin", "wb").write(b); print("ciudad: %d trozos, %.1f MB en bruto, %.0f s" % (len(d["tz"]), len(b) / 1e6, time.time() - t0), flush=True); return k


def saca(e, k, ks):
    luz_casas = sombras_de_casas(e, ks)
    if e.clave == "bajada":
        e.mar4 = e.costa(e.N); e.h += e.ALTO
    e.ORD = ORDEN[k]; e.cerca_s = getattr(e, "cerca_s", 0); p = xd.cosas(e); orillas(p)
    if k == 4: hierbajos(p, ks["ciudad"].ocupa)
    if e.clave == "bajada":
        e.h -= e.ALTO
        for q in p.l.values():
            for A in q: A[:, 7] -= e.ALTO
        for q in p.duro: q[3] -= e.ALTO
    tl, td = tejas(e, k); b = bytearray(td); cos = []
    for t, l in p.l.items():
        A = np.concatenate(l); A = np.hstack([A[:, :12], np.ones((len(A), 4), F), A[:, 12:]]); c = np.floor(A[:, [3, 11]] / 256).astype(int)
        for q in np.unique(c, axis=0):
            m = np.all(c == q, 1); cos.append([t, int(m.sum()), len(b), float(q[0] * 256 + 128), float(A[m, 7].mean()), float(q[1] * 256 + 128)]); b += A[m].astype("<f4").tobytes()
    si = []
    for s, l in zip(e.sitios, luz_casas):
        if s[0] == "ciudad":
            open("/tmp/hi/ciudad_sol.bin", "wb").write(l.tobytes()); l = l[:0]; c = json.load(open("/tmp/hi/ciudad.json")); pe = [q for q in c["serv"] if q[0] == "pecio"]; so = np.array(e.luz["sol"], F); kc = ks["ciudad"]; f = np.zeros(len(pe), F)
            for dx, dz in ((-.9, -1.2), (.9, -1.2), (-.9, 1.2), (.9, 1.2)): Q = np.ascontiguousarray(np.array([[q[1] + dx, q[2] + 1.7, q[3] + dz] for q in pe]), F); nn = np.ascontiguousarray(np.tile(so / np.linalg.norm(so), (len(Q), 1)), F); o = np.empty(len(Q), F); L.prepara(fp(kc.tri), len(kc.tri)); L.sol(fp(Q), fp(nn), len(Q), fp(so), ct.c_float(.03), 6, ct.c_float(90.0), fp(o)); f += np.clip(o, 0, 1) / 4
            som = e.N.en(e.som, np.array([q[1] for q in pe]), np.array([q[3] + s[2] for q in pe]))
            for q, v, w in zip(pe, f, som): q[5:] = [round(float(v) * .95, 2)]
            json.dump(c, open("/tmp/hi/ciudad.json", "w"))
        si.append([s[0], round(s[1], 2), round(s[7] - 0.03, 2), round(s[2], 2), round(s[3], 4), s[5], round(s[6], 1), len(b), len(l)]); b += np.repeat(l, 4).tobytes()
    cam = []
    for c, a in zip(e.caminos, e.ini):
        i = 40 + int(a / PASO); n = len(c["p"]); y = e.N.en(e.h, c["p"][:, 0], c["p"][:, 1]); cam.append(dict(p=[round(float(v), 2) for v in c["p"].ravel()], y=[round(float(v), 2) for v in y]))
    m = (e.N.D < 14) & (e.N.Z > 100) & (e.N.Z < LZ - 100)
    d = dict(k=k, clave=e.clave, nom=e.nom, tejas=tl, ndat=len(td), cosas=cos, duro=[round(float(v), 2) for q in p.duro if 0 <= q[1] < LZ for v in q], sitios=si, caminos=cam, polvo=[float(v) for v in e.rgb[m].mean(0)],
             agua=[dict(y=round(r["y"], 3), vado=r["vado"], lado=r["lado"], xc=[round(v, 1) for v in r["xc"]], m=malla_rio(e, k, r)) for r in e.vados], calor=CALOR.get(k, []), bocas=bocas(e, k), sendas=[[t, [round(float(v), 1) for v in (q[0, 0], y[0], q[0, 1], q[8, 0], q[8, 1])], round(float(len(q) * 2.5))] for t, q, y, ys in e.sendas],
             luz={q: ([float(x) for x in np.ravel(v)] if np.ndim(v) else float(v)) for q, v in e.luz.items()}, fuegos=xd.fuegos(p), **e.extra())
    json.dump(d, open("/tmp/hi/%02d.json" % k, "w"), default=lambda q: q.item()); open("/tmp/hi/%02d.bin" % k, "wb").write(b)
    print("  cosas: %d en %d grupos, %d duras; total %.2f MB" % (sum(c[1] for c in cos), len(cos), len(p.duro), len(b) / 1e6), flush=True); return len(b)


if __name__ == "__main__":
    t0 = time.time()
    if "ciudad" in sys.argv: import pickle; ks = {t: f().cierra(128) for t, f in casas.TODAS.items() if t in [q[0] for k in SOLO for q in SITIOS[k]]}
    else: ks = obra()
    if "obra" not in sys.argv:
        ks["ciudad"] = ciudad_(); es = todo(); print("total %.1f MB en %.0f s" % (sum(saca(e, k, ks) for k, e in enumerate(es) if e is not None and (not SOLO or k == 4)) / 1e6, time.time() - t0))
