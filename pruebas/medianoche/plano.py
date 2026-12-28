#!/usr/bin/env python3
"""La autopista de medianoche entera: calzadas, columnas, casas, luces cocidas y la tabla de suelos → /tmp/med/plano.{json,bin}
   Luego: importa.gd → modelos/medianoche.res"""
import json, sys, time
import numpy as np
import trazado as T
from obra import *
from embreex import rtcore_scene as rts
from embreex.mesh_construction import TriangleMesh

t0 = time.time()
rn = np.random.default_rng(2024)
R, otras = T.rutas()
PR = R[0]["p"]
P = T.P
Dp = T.direc(PR)
META = 3845.0          # la salida es el metro 110 del trazado: ahí está el cero de la carrera
S0 = 110.0
# el cerro del caserón no se pisa: se cuenta como una losa muy ancha
iC = int(1862 / P)
cerro = PR[int(1700 / P):int(1945 / P)].copy()
cerro[:, 2] = np.maximum(cerro[:, 2], 9.0)
ob = otras + [(cerro, 34.0)]
casona_c = PR[iC]
tejado = np.repeat(PR[iC - 5:iC + 6].copy(), 1, 0)
RA = T.ramales([(p, a) for p, a in ob] + [(np.c_[tejado[:, :2], np.full(len(tejado), h)], 30.0) for h in np.arange(12, 56, 6.0)], 12)
TODAS = [(r["p"], r["an"]) for r in R] + [(q, T.AR) for q in RA]
for c in T.repasa(TODAS):
    if c[4] > 0 and c[5] > 0.8:
        print("PEGADAS", c)
T.dibuja(R, RA)


# ------------------------------------------------------------------ tabla de suelos: por casilla de 2 m, qué calzadas hay, a qué altura y cuánto falta para su orilla

def cerca_de(p, an, x, z, margen):
    """Para cada punto (x, z): lista de pasadas de la calzada p. Devuelve índices de punto, y, dy/dx, dy/dz, d, dd/dx, dd/dz"""
    d = T.direc(p)
    sl = np.gradient(p[:, 2], T.P if len(p) < 2 else np.hypot(*(p[1, :2] - p[0, :2])))
    L = np.stack([d[:, 1], -d[:, 0]], 1)
    pts = np.stack([x, z], 1)
    from scipy.spatial import cKDTree
    ar = cKDTree(p[:, :2])
    li = ar.query_ball_point(pts, an + margen + 2.0)
    r = []
    for k, l in enumerate(li):
        if not l:
            continue
        l = np.sort(l)
        for g in np.split(l, np.nonzero(np.diff(l) > 12)[0] + 1):
            w = pts[k] - p[g, :2]
            i = g[np.argmin((w ** 2).sum(1))]
            w = pts[k] - p[i, :2]
            a, b = w @ d[i], w @ L[i]
            if abs(a) > 2.6:          # más allá de la punta
                e = an - abs(b)
                q = (2.6 - abs(a))
                if min(e, q) < -margen:
                    continue
                r.append((k, p[i, 2] + sl[i] * a, *(sl[i] * d[i]), min(e, q), *((-np.sign(b) * L[i]) if e < q else (-np.sign(a) * d[i]))))
                continue
            e = an - abs(b)
            if e < -margen:
                continue
            r.append((k, p[i, 2] + sl[i] * a, *(sl[i] * d[i]), e, *(-np.sign(b) * L[i])))
    return np.array(r) if r else np.zeros((0, 7))


todo = np.concatenate([q for q, _ in TODAS])
X0, Z0 = np.floor(todo[:, 0].min() / 2) * 2 - 12, np.floor(todo[:, 1].min() / 2) * 2 - 12
NX, NZ = int((todo[:, 0].max() + 12 - X0) / 2) + 1, int((todo[:, 1].max() + 12 - Z0) / 2) + 1
gx, gz = np.meshgrid(X0 + 1 + 2 * np.arange(NX), Z0 + 1 + 2 * np.arange(NZ))
ent = []
HU = {n: tuple(int(round(q / P)) for q in T.HUECO[r["nom"]]) for n, r in enumerate(R) if r["nom"] in T.HUECO}
for n, (p, an) in enumerate(TODAS):
    if n in HU:
        e = np.concatenate([cerca_de(q, an, gx.ravel(), gz.ravel(), 2.2) for q in (p[:HU[n][0] + 1], p[HU[n][1]:])])
    else:
        e = cerca_de(p, an, gx.ravel(), gz.ravel(), 2.2)
    ent.append(np.c_[e, np.full(len(e), n)])
ent = np.concatenate(ent)
ent = ent[np.lexsort((ent[:, 1], ent[:, 0]))]
sal = []
i = 0
while i < len(ent):          # las que van a la misma altura son la misma calzada (empalmes)
    j = i + 1
    while j < len(ent) and ent[j, 0] == ent[i, 0] and ent[j, 1] - ent[j - 1, 1] < 1.4:
        j += 1
    g = ent[i:j]
    m = g[np.argmin(np.where(g[:, 4] > -0.4, g[:, 7], 99))]          # la altura, de la que manda
    k = g[np.argmax(g[:, 4])]          # la orilla, de la que más lejos la tiene
    sal.append(np.r_[m[:4], k[4:7]])
    i = j
sal = np.array(sal)
ini = np.zeros(NX * NZ + 1, np.int64)
np.add.at(ini, sal[:, 0].astype(int) + 1, 1)
ini = np.cumsum(ini)
SUE = sal[:, 1:].astype(np.float32)
print("suelos", NX, NZ, len(sal), "de", len(ent), round(time.time() - t0, 1), "s")


def orilla(x, z, y, sal_=1.6):
    """Lo que falta hasta el borde de la calzada que haya aquí a esta altura (−9 si no hay)"""
    x, z, y = (np.atleast_1d(np.asarray(q, float)) for q in (x, z, y))
    r = np.full(len(x), -9.0)
    cx, cz = ((x - X0) / 2).astype(int), ((z - Z0) / 2).astype(int)
    for n in range(len(x)):
        c = cz[n] * NX + cx[n]
        if not (0 <= cx[n] < NX and 0 <= cz[n] < NZ):
            continue
        dx, dz = x[n] - (X0 + 1 + 2 * cx[n]), z[n] - (Z0 + 1 + 2 * cz[n])
        for e in SUE[ini[c]:ini[c + 1]]:
            if abs(e[0] + e[1] * dx + e[2] * dz - y[n]) < sal_:
                r[n] = max(r[n], e[3] + e[4] * dx + e[5] * dz)
    return r


# ------------------------------------------------------------------ calzadas

O = Obra()


def hay_otra(n, x, z, y):
    """¿Hay otra calzada a la misma altura en esos puntos? (para no poner pretil en los empalmes)"""
    r = np.full(len(x), -9.0)
    for m, (q, aq) in enumerate(TODAS[:len(R)]):
        if m == n:
            continue
        D = np.hypot(x[:, None] - q[None, :, 0], z[:, None] - q[None, :, 1])
        D[np.abs(y[:, None] - q[None, :, 2]) > 1.6] = 99
        k = D.argmin(1)
        d = T.direc(q)[k]
        w = np.stack([x - q[k, 0], z - q[k, 1]], 1)
        la = np.abs(w[:, 0] * d[:, 1] - w[:, 1] * d[:, 0])
        al = np.abs((w * d).sum(1))
        e = np.where((D[np.arange(len(x)), k] < 90) & (al < 3.0), aq - la, -9.0)
        r = np.maximum(r, e)
    return r


for n, (p, an) in enumerate(TODAS):
    d = T.direc(p)
    L = np.stack([d[:, 1], -d[:, 0]], 1)
    if n < len(R):
        def quita(sg, p=p, L=L, an=an, n=n):
            q = p[:, :2] + L * sg * (an + 0.30)
            return hay_otra(n, q[:, 0], q[:, 1], p[:, 2]) > 0.0
        tapa = None
        if n:
            e = np.min([ (lambda q: hay_otra(n, q[:, 0], q[:, 1], p[:, 2]))(p[:, :2] + L * u) for u in (-an, -an / 2, 0, an / 2, an)], 0)
            tapa = e > -0.1
        losa(O, p, an, quita, None, np.random.default_rng(50 + n), tapa=tapa, hueco=HU.get(n))
        if n in HU:
            rotura(O, p, HU[n][0], an, 1, np.random.default_rng(1))
            rotura(O, p, HU[n][1], an, -1, np.random.default_rng(2))
    else:
        losa(O, p, an, lambda sg, p=p: np.zeros(len(p), bool), None, np.random.default_rng(50 + n))
# el muro del fondo de la salida
M = marco(PR[2, 0], PR[2, 1], 0.0)
O.caja("hormigon", M, (0, 1.6, -4.4), (17.0, 4.2, 1.0), esc=8.0)
# y donde se acaba: bloques de hormigón de lado a lado y, detrás, nada
M = marco(PR[-3, 0], PR[-3, 1], np.arctan2(Dp[-3, 0], Dp[-3, 1]), PR[-3, 2])
for k in range(7):
    O.caja("hormigon", M, (-6.0 + 2.0 * k, 0.55, (k % 2) * 0.3), (1.9, 1.15, 1.1), esc=5.0)
    if k % 2:
        O.caja("hormigon", M, (-6.0 + 2.0 * k + 0.7, 1.65, 0.1), (1.9, 1.1, 1.0), esc=5.0)
print("calzadas", round(time.time() - t0, 1), "s")

# ------------------------------------------------------------------ casas

CASAS = []          # (x, z, radio, alto)


def libre(x, z, r, alto, y0=0.0, margen=1.6):
    for q, aq in TODAS:
        D = np.hypot(q[:, 0] - x, q[:, 1] - z) - aq - 0.6 - r
        if ((D < margen) & (q[:, 2] - 2.0 < alto)).any():
            return False
    for cx, cz, cr, _ in CASAS:
        if np.hypot(cx - x, cz - z) < cr + r + 7:
            return False
    d = np.hypot(cerro[:, 0] - x, cerro[:, 1] - z).min()
    return d > 38 + r


M = marco(casona_c[0], casona_c[1], np.arctan2(-Dp[iC, 0], -Dp[iC, 1]), casona_c[2])
casona(O, M, np.random.default_rng(1))
CASAS.append((casona_c[0], casona_c[1], 27.0, 50.0))
LUCES = []          # (pos, color, fuerza, radio)
for k in range(3):
    for u in (-3.2, 3.2):
        LUCES.append((mundo(M, np.array([u, 6.2, -10.6 + (k + 0.5) * 21.2 / 3])), (1.0, 0.62, 0.30), 0.85, 9.0))
for q in (-17.3, -9.0, 0, 9.0, 17.3):          # focos violetas a los pies de la fachada
    for sg in (1, -1):
        LUCES.append((mundo(M, np.array([q, 0.6 if abs(q) > 8 else 10.2, sg * 19.0])), (0.72, 0.62, 1.0), 1.5, 15.0))

n = 0
SITIOS = []          # cerca de la principal, donde se las vea venir
for s in np.arange(150, len(PR) * P - 20, 8.0):
    i = int(s / P)
    for ade, la in ((70, 0), (58, 16), (58, -16), (40, 24), (40, -24), (95, 8), (95, -10), (25, 20), (25, -20), (120, 0), (46, 19), (46, -19), (34, 17.5), (34, -17.5), (75, 14), (75, -14), (60, 32), (60, -32)):
        x = PR[i, 0] + Dp[i, 0] * ade + Dp[i, 1] * la
        z = PR[i, 1] + Dp[i, 1] * ade - Dp[i, 0] * la
        SITIOS.append((x, z, PR[i], ade + abs(la) * 0.4))
FIJAS = [(-20.5, -58, 0), (21.0, -20, 1), (-19.5, 22, 2), (22.5, 62, 3), (-26, 78, 4)]          # las de la calle de la salida
np.random.default_rng(77).shuffle(SITIOS)          # repartidas por todo el recorrido, no amontonadas al principio
orden = [(x, z, None, t) for x, z, t in FIJAS] + [(x, z, d, None) for x, z, d, _ in SITIOS]
for x, z, de, tipo in orden:
    if len(CASAS) > 80:
        break
    tp = [0, 1, 2, 3, 4][n % 5] if tipo is None else tipo
    r = {0: 6.4, 1: 6.8, 2: 8.2, 3: 7.6, 4: 8.6}[tp]
    q = np.random.default_rng(300 + n)
    alto = 20 + (de[2] * 0.9 if de is not None else 6) + q.uniform(0, 10)
    pisos = int(np.clip(alto / 3.3, 6, 15))
    alto = pisos * 3.3 + 9
    while pisos >= 6 and not libre(x, z, r, pisos * 3.3 + 9):
        pisos -= 1
    if pisos < 6 or de is not None and pisos * 3.3 + 6 < de[2] - 1:
        continue
    alto = pisos * 3.3 + 9
    if de is not None:
        ang = np.arctan2(de[0] - x, de[1] - z) + q.uniform(-0.35, 0.35)
    else:
        ang = np.arctan2(-x, 0.0)
    if tipo is None and len(CASAS) > 3 and min(np.hypot(c[0] - x, c[1] - z) for c in CASAS) < 27:
        continue
    M = marco(x, z, ang)
    if tp == 4:
        casa_faldones(O, M, q, int(np.clip(pisos, 5, 11)))
    else:
        casa_estrecha(O, M, q, pisos, *{0: (8.4, 8.8), 1: (9.0, 9.4), 2: (11.8, 11.0), 3: (10.2, 10.4)}[tp], tipo=tp)
    CASAS.append((x, z, r, alto))
    LUCES.append((mundo(M, np.array([2.0, 2.5, r + 1.0])), (1.0, 0.60, 0.28), 0.7, 7.0))
    n += 1
print("casas", len(CASAS), round(time.time() - t0, 1), "s")

# ------------------------------------------------------------------ columnas

ncol = 0
COL = []
for n, (p, an) in enumerate(TODAS):
    d = T.direc(p)
    paso = np.hypot(*(p[1, :2] - p[0, :2]))
    tipo = ["redonda", "copa", "redonda", "cuadrada", "copa", "redonda"][n % 6]
    i = int(12 / paso)
    q = np.random.default_rng(700 + n)
    while i < len(p) - int(8 / paso):
        if p[i, 2] < 4.2 or n in HU and HU[n][0] - 2 < i < HU[n][1] + 2:          # (donde falta la losa no se sujeta nada)
            i += max(1, int(6 / paso))
            continue
        if n == 0:
            tipo = "cuadrada" if 1000 < i * paso < 1620 else "copa" if 2450 < i * paso < 2830 or i * paso > 3500 else "redonda"
        r = 1.25 if n >= len(R) else 1.45
        puesto = False
        for di in (0, 2, -2, 4, -4, 6, 7):
            j = min(len(p) - 1, max(0, i + int(di * 2.5 / paso)))
            if n in HU and HU[n][0] - 2 < j < HU[n][1] + 2:
                continue
            for off in (0.0, an * 0.45, -an * 0.45):
                x, z = p[j, 0] + d[j, 1] * off, p[j, 1] - d[j, 0] * off
                ye = p[j, 2] - 1.66
                mal = False
                for m, (o, ao) in enumerate(TODAS):
                    D = np.hypot(o[:, 0] - x, o[:, 1] - z)
                    if ((D < ao + r + 1.0) & (o[:, 2] < ye - 1.0)).any():
                        mal = True
                        break
                if mal or any(np.hypot(c[0] - x, c[1] - z) < c[2] + r + 0.5 for c in CASAS) or any(np.hypot(c[0] - x, c[1] - z) < 4.5 for c in COL):
                    continue
                y0 = 0.0
                if np.hypot(cerro[:, 0] - x, cerro[:, 1] - z).min() < 55:
                    y0 = -1.0
                columna(O, x, z, ye + 0.3, r * (0.85 if tipo == "copa" else 1.0), tipo, y0, np.arctan2(d[j, 0], d[j, 1]), 12 if n >= len(R) else 16)
                COL.append((x, z, r))
                ncol += 1
                puesto = True
                break
            if puesto:
                break
        i += int((q.uniform(24, 31) if puesto else 9) / paso)
print("columnas", ncol, round(time.time() - t0, 1), "s")

# ------------------------------------------------------------------ farolas, pórticos y focos

FAR = []          # halos: (pos, color, tamaño)


def en_ruta(p, d, s, la, y=0.0, da=0.0):
    i = int(np.clip(s / P, 0, len(p) - 1))
    return marco(p[i, 0] + d[i, 1] * la, p[i, 1] - d[i, 0] * la, np.arctan2(d[i, 0], d[i, 1]) + da, p[i, 2] + y)


FRIA, VIOLA, VERDE, AGUA = (0.74, 0.88, 1.0), (0.78, 0.70, 1.0), (0.66, 1.0, 0.86), (0.62, 0.95, 1.0)


def alumbra(p, d, s, la, da, col, f=1.0, doble=False):
    M = en_ruta(p, d, s, la, 0.0, da)
    for q in farola(O, M, 9.5, doble):
        LUCES.append((q, col, 1.5 * f, 13.0))
        FAR.append((q + ARR * 0.32, col, 1.0))


for s in np.arange(1652, 1835, 34):          # la avenida del caserón
    alumbra(PR, Dp, s, T.AN + 1.0, np.pi, VIOLA)
    alumbra(PR, Dp, s, -T.AN - 1.0, 0.0, VIOLA)
for s in np.arange(128, 330, 52):
    alumbra(PR, Dp, s, (T.AN + 1.0) * (1 if int(s / 52) % 2 else -1), np.pi if int(s / 52) % 2 else 0.0, FRIA)
for s in list(np.arange(2880, 3260, 62)) + list(np.arange(3560, len(PR) * P - 40, 58)) + list(np.arange(470, 1600, 118)) + list(np.arange(2010, 2440, 74)):
    k = 1 if int(s / 31) % 2 else -1
    M = en_ruta(PR, Dp, s, k * (T.AN + 0.9))
    if hay_otra(0, np.array([M[0][0]]), np.array([M[0][2]]), np.array([M[0][1]]))[0] > -1.0:
        continue
    alumbra(PR, Dp, s, k * (T.AN + 0.9), np.pi if k > 0 else 0.0, FRIA if s < 1600 else AGUA if s < 2500 else VERDE if s < 3400 else FRIA, 0.9)
for n, (p, an) in enumerate(TODAS):          # focos que no se ven, apuntando a columnas y panzas: sin ellos todo sería negro
    d = T.direc(p)
    paso = np.hypot(*(p[1, :2] - p[0, :2]))
    q = np.random.default_rng(900 + n)
    s = q.uniform(10, 50)
    while s < len(p) * paso - 10:
        i = int(s / paso)
        if p[i, 2] > 7 and q.random() < 0.8:
            la = q.choice([-1, 1]) * q.uniform(an + 1, an + 7)
            col = [FRIA, VERDE, AGUA, FRIA, VIOLA][int(q.integers(0, 5))]
            c = np.array([p[i, 0] + d[i, 1] * la, max(1.0, p[i, 2] - q.uniform(6.0, 13.0)), p[i, 1] - d[i, 0] * la])
            LUCES.append((c, col, q.uniform(0.9, 1.9), q.uniform(8.0, 13.0)))
        s += q.uniform(34, 62)
CAR = {"nada": (0, 0, .5, .25), "casa": (.5, 0, 1, .25), "otra": (0, .25, .5, .5), "media": (.5, .25, 1, .5), "meta": (0, .5, 1, .75), "atajo": (0, .75, .5, 1), "oyen": (.5, .75, 1, 1)}
PORT = []
for s, l in ((222, [("media", 0, 5.6, 2.8)]), (492, [("nada", 3.4, 5.4, 2.7), ("atajo", -3.6, 5.4, 2.7)]), (1105, [("otra", 3.4, 5.4, 2.7), ("nada", -3.6, 5.4, 2.7)]), (1688, [("casa", 0, 6.4, 3.2)]),
             (2452, [("oyen", 0, 5.6, 2.8)]), (2795, [("atajo", 3.5, 5.4, 2.7), ("casa", -3.5, 5.4, 2.7)]), (3440, [("nada", 0, 6.0, 3.0)]), (META + S0, [("meta", 0, 11.2, 2.8)])):
    M = en_ruta(PR, Dp, s, 0.0, 0.0, np.pi)
    portico(O, M, T.AN, [(x, w, h, CAR[k]) for k, x, w, h in l], 7.4 if s > 3600 else 6.6)
    PORT.append(s - S0)
    for k, x, w, h in l:
        LUCES.append((mundo(M, np.array([x, 6.0, 2.6])), (1.0, 0.97, 0.90), 1.3, 5.0))
print("luces", len(LUCES), round(time.time() - t0, 1), "s")

# ------------------------------------------------------------------ suelo y cerro

paso = 12.0
gx = np.arange(X0 - 180, X0 + NX * 2 + 180, paso)
gz = np.arange(Z0 - 180, Z0 + NZ * 2 + 180, paso)
from scipy.spatial import cKDTree
V = np.stack(np.meshgrid(gx, gz, indexing="ij"), -1)
O.pon("tierra", np.stack([V[..., 0], np.full(V.shape[:2], -0.09), V[..., 1]], -1).reshape(-1, 3), np.repeat(ARR[None], V.shape[0] * V.shape[1], 0), V.reshape(-1, 2) / 9.0, rejilla(len(gx), len(gz))[:, [0, 2, 1]])
# el cerro: una falda de hierba a cada lado de la calzada
i0, i1 = int(1690 / P), int(1950 / P)
for sg in (1, -1):
    us = np.array([0.45, 4, 9, 16, 24, 34, 46])
    A, B, C = [], [], []
    for i in range(i0, i1 + 1, 2):
        cae = np.clip(min(i - i0, i1 - i) * P / 34.0, 0, 1)
        y = PR[i, 2] - 0.12
        for u in us:
            k = 0.5 + 0.5 * np.cos(np.pi * u / 46.0)
            r = np.random.default_rng(int(i * 100 + u * 10 + sg)).normal(0, 0.22)
            A.append((PR[i, 0] + Dp[i, 1] * sg * (T.AN + u), max(-0.4, y * k + r * (u > 1)), PR[i, 1] - Dp[i, 0] * sg * (T.AN + u)))
            B.append((i * P / 6.0, u / 6.0))
    A = np.array(A)
    n1, n2 = len(A) // len(us), len(us)
    G = A.reshape(n1, n2, 3)
    du, dv = np.gradient(G, axis=0), np.gradient(G, axis=1)
    N = np.cross(du, dv)
    N *= np.sign(N[..., 1:2])
    N /= np.linalg.norm(N, axis=2)[..., None]
    q = rejilla(n1, n2)
    a, b, c = (A[q[:, k]] for k in range(3))
    g = np.cross(b - a, c - a)[:, 1] < 0
    q[g] = q[g][:, [0, 2, 1]]
    O.pon("hierba", A, N.reshape(-1, 3), B, q)

# ------------------------------------------------------------------ luz cocida

D = O.junta()
nv = {k: len(v[0]) for k, v in D.items()}
print("vértices", nv, sum(nv.values()), "triángulos", sum(len(v[3]) for v in D.values()))
esc = rts.EmbreeScene()
VV = np.concatenate([v[0] for v in D.values()])
off = np.cumsum([0] + [len(v[0]) for v in D.values()])
TT = np.concatenate([v[3] + o for v, o in zip(D.values(), off)])
TriangleMesh(esc, VV.astype(np.float32), TT.astype(np.int32))
NN = np.concatenate([v[1] for v in D.values()])
OR = (VV + NN * 0.12).astype(np.float32)
LU = np.zeros((len(VV), 3), np.float32)
arb = cKDTree(VV)
for pos, col, f, r in LUCES:
    k = np.array(arb.query_ball_point(pos, r * 3.2))
    if not len(k):
        continue
    w = np.asarray(pos) - OR[k]
    dist = np.linalg.norm(w, axis=1)
    w /= dist[:, None]
    co = np.clip((np.einsum("ij,ij->i", w, NN[k]) + 0.12) / 1.12, 0, 1)
    I = f * co / (1 + (dist / (r * 0.5)) ** 2) * np.clip(1 - dist / (r * 3.2), 0, 1)
    m = I > 0.004
    k, w, dist, I = k[m], w[m], dist[m], I[m]
    if not len(k):
        continue
    oc = esc.run(OR[k], w.astype(np.float32), dists=np.maximum(0.01, dist - 0.55).astype(np.float32), query="OCCLUDED")
    v = (np.asarray(oc) == -1) if np.asarray(oc).min() < 0 else (np.asarray(oc) == 0)
    LU[k] += (I * v)[:, None] * np.array(col, np.float32)
print("lámparas", round(time.time() - t0, 1), "s", LU.max(), (LU.sum(1) > 0.05).mean())
AO = np.zeros(len(VV), np.float32)
nr = 28
q = np.random.default_rng(3)
for k in range(nr):
    v = q.normal(size=(len(VV), 3))
    v /= np.linalg.norm(v, axis=1)[:, None]
    w = NN + v * 0.97
    w /= np.linalg.norm(w, axis=1)[:, None]
    oc = np.asarray(esc.run(OR, w.astype(np.float32), dists=np.full(len(VV), 9.0, np.float32), query="OCCLUDED"))
    AO += ((oc == -1) if oc.min() < 0 else (oc == 0)) / nr
AO = np.clip(AO * 0.85 + 0.15, 0, 1)
print("rincones", round(time.time() - t0, 1), "s", AO.mean())

# ------------------------------------------------------------------ a trozos y al disco

TRO = 130.0
bi = bytearray()
cab = {}
for (mat, (v, n, uv, tri, a)), o in zip(D.items(), off):
    c = v[tri].mean(1)
    ce = np.floor(c[:, [0, 2]] / TRO).astype(int)
    for q in np.unique(ce, axis=0):
        t = tri[(ce == q).all(1)]
        u, inv = np.unique(t, return_inverse=True)
        t = inv.reshape(-1, 3)
        k = u + o
        co = np.c_[np.clip(LU[k] * 0.5, 0, 1), AO[k]]
        cab[f"{mat}@{q[0]}_{q[1]}"] = dict(nv=len(u), ni=t.size, pos=len(bi))
        # UV2: (cuándo se enciende la ventana, -)
        bi += v[u].astype("<f4").tobytes() + n[u].astype("<f4").tobytes() + uv[u].astype("<f4").tobytes() + co.astype("<f4").tobytes() + a[u].astype("<f4").tobytes() + t[:, [0, 2, 1]].astype("<i4").tobytes()
rutas = []
for r in R:
    p = r["p"]
    d = T.direc(p)
    cu = np.gradient(np.unwrap(np.arctan2(d[:, 0], d[:, 1])), P)
    q = p[::2] if len(p) % 2 else np.concatenate([p[::2], p[-1:]])
    # de 5 en 5 m exactos, contando desde la línea de salida
    rutas.append(dict(nom=r["nom"], an=r["an"], av0=r["av0"] - S0 if r["nom"] != "principal" else 0.0, av1=r["av1"] - S0,
                      pts=[round(float(x), 3) for x in p[::2].ravel()] if False else [round(float(x), 3) for i in range(int(S0 / P) if r["nom"] == "principal" else 0, len(p), 2) for x in p[i]],
                      curva=[round(float(cu[max(0, i - 4):i + 5].mean()), 5) for i in range(int(S0 / P) if r["nom"] == "principal" else 0, len(p), 2)]))
for r in rutas:
    if r['nom'] in T.HUECO:
        r['roto'] = list(T.HUECO[r['nom']])
atras = [[round(float(x), 3) for x in PR[i]] for i in range(0, int(S0 / P) + 1, 2)]
s = dict(meta=META, atras=atras, casas=[[round(float(k), 1) for k in c] for c in CASAS], halos=[[*(round(float(k), 2) for k in q), *c, t] for q, c, t in FAR], casona=[*(float(k) for k in casona_c)], porticos=PORT,
         ramales=[[round(float(x), 1) for x in q[i]] for q in RA for i in list(range(0, len(q), 8)) + [len(q) - 1]], corta=[len(range(0, len(q), 8)) + 1 for q in RA])
json.dump(dict(mallas=cab, rutas=rutas, s=s, grid=dict(x0=float(X0), z0=float(Z0), nx=NX, nz=NZ), ini=len(bi), nini=len(ini), sue=len(bi) + len(ini) * 4, nsue=int(SUE.size)), open("/tmp/med/plano.json", "w"))
bi += ini.astype("<i4").tobytes() + SUE.astype("<f4").tobytes()
open("/tmp/med/plano.bin", "wb").write(bi)
print("listo", len(cab), "trozos", len(bi) / 1e6, "MB · meta", META, round(time.time() - t0, 1), "s")
