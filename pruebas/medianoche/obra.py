"""Piezas de la autopista de medianoche: losas, columnas, casas y farolas. Todo en metros; (x, y arriba, z)."""
import numpy as np

ARR = np.array([0.0, 1.0, 0.0])


class Obra:
    """Va juntando trozos de malla por material"""
    def __init__(s):
        s.t = {}

    def pon(s, mat, v, n, uv, tri, a=None):
        v, n, uv, tri = (np.asarray(q) for q in (v, n, uv, tri))
        s.t.setdefault(mat, []).append((v.astype(np.float32), n.astype(np.float32), uv.astype(np.float32), tri.astype(np.int64),
                                        np.full(len(v), 1.0, np.float32) if a is None else np.broadcast_to(np.asarray(a, np.float32), (len(v),)).copy()))

    def cara(s, mat, p, uv, a=None, n=None, div=(1, 1)):
        """Cuadrilátero p0..p3 (en orden contrario a las agujas visto desde fuera), partido en trozos para que coja bien la luz"""
        p, uv = np.asarray(p, float), np.asarray(uv, float)
        if n is None:
            n = np.cross(p[1] - p[0], p[3] - p[0])
            n = n / max(1e-9, np.linalg.norm(n))
        a_, b_ = np.meshgrid(np.linspace(0, 1, div[0] + 1), np.linspace(0, 1, div[1] + 1), indexing="ij")
        a_, b_ = a_.ravel()[:, None], b_.ravel()[:, None]
        w = lambda q: (q[0] * (1 - a_) + q[1] * a_) * (1 - b_) + (q[3] * (1 - a_) + q[2] * a_) * b_
        s.pon(mat, w(p), np.repeat(n[None], len(a_), 0), w(uv), rejilla(div[0] + 1, div[1] + 1), a)

    def caja(s, mat, M, c, t, esc=None, uv=None, a=None, caras="xXyYzZ", div=(1, 1, 1)):
        """Caja de centro c y tamaño t en los ejes de M (3 filas). esc: metros por vuelta de textura; uv: casilla fija del atlas"""
        c, t = np.asarray(c, float), np.asarray(t, float) / 2
        I = np.eye(3)
        for k, eje, sg, u, w in (("x", 0, -1, 2, 1), ("X", 0, 1, 2, 1), ("y", 1, -1, 0, 2), ("Y", 1, 1, 0, 2), ("z", 2, -1, 0, 1), ("Z", 2, 1, 0, 1)):
            if k not in caras:
                continue
            p = np.array([mundo(M, c + I[eje] * sg * t[eje] + I[u] * f * t[u] + I[w] * g * t[w]) for f, g in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
            if np.dot(np.cross(p[1] - p[0], p[3] - p[0]), mundo(M, I[eje] * sg) - M[0]) < 0:
                p = p[[1, 0, 3, 2]]
            if uv is not None:
                U = [(uv[0], uv[3]), (uv[2], uv[3]), (uv[2], uv[1]), (uv[0], uv[1])]
            else:
                U = np.array([(-t[u], t[w]), (t[u], t[w]), (t[u], -t[w]), (-t[u], -t[w])]) / esc + (c[u] / esc, -c[w] / esc)
            s.cara(mat, p, U, a, div=(div[u], div[w]))

    def junta(s):
        r = {}
        for m, l in s.t.items():
            o = np.cumsum([0] + [len(q[0]) for q in l])
            r[m] = [np.concatenate([q[i] for q in l]) for i in range(3)] + [np.concatenate([q[3] + k for q, k in zip(l, o)]), np.concatenate([q[4] for q in l])]
        return r


def rejilla(n, m):
    """Triángulos de una rejilla n × m (la primera manda en filas)"""
    i, j = np.meshgrid(np.arange(n - 1), np.arange(m - 1), indexing="ij")
    a = (i * m + j).ravel()
    return np.concatenate([np.stack([a, a + m, a + m + 1], 1), np.stack([a, a + m + 1, a + 1], 1)])


def marco(x, z, ang, y=0.0):
    """Ejes de una cosa puesta en (x, z) mirando hacia ang (0 = +z): [origen, X, Y, Z]"""
    f = np.array([np.sin(ang), 0, np.cos(ang)])
    r = np.array([np.cos(ang), 0, -np.sin(ang)])
    return [np.array([x, y, z], float), r, ARR, f]


def mundo(M, p):
    p = np.asarray(p, float)
    return M[0] + p[..., 0:1] * M[1] + p[..., 1:2] * M[2] + p[..., 2:3] * M[3]


# ------------------------------------------------------------------ losas

def losa(O, p, an, quita, trozo, rn, s0=0.0, suelo=1.9, calzada="asfalto", tapa=None, hueco=None):
    """Una calzada entera por la polilínea p (x, z, y). quita(lado) → por muestra, si ahí no va pretil; tapa: muestras cuya calzada sobra"""
    n = len(p)
    d = np.gradient(p[:, :2], axis=0)
    d /= np.linalg.norm(d, axis=1)[:, None]
    paso = np.hypot(np.diff(p[:, 0]), np.diff(p[:, 1]))
    s = np.concatenate([[0], np.cumsum(paso)]) + s0
    sl = np.gradient(p[:, 2], s)
    C = np.stack([p[:, 0], p[:, 2], p[:, 1]], 1)
    L = np.stack([d[:, 1], np.zeros(n), -d[:, 0]], 1)          # izquierda = +x cuando se va hacia +z
    F = np.stack([d[:, 0], sl, d[:, 1]], 1)
    F /= np.linalg.norm(F, axis=1)[:, None]
    U = np.cross(F, L)
    U *= np.sign(U[:, 1])[:, None]

    def tira(mat, per, nor, uv, val=None, uvert=None):
        """per: [(u, v)] o arrays por muestra; nor: por muestra (n, 3) o una por punto"""
        k = len(per)
        V = np.stack([C + L * np.reshape(u, (-1, 1)) + ARR * np.reshape(v, (-1, 1)) for u, v in per], 1)
        N = np.stack([nor[j] for j in range(k)], 1) if isinstance(nor, list) else np.repeat(nor[:, None], k, 1)
        W = np.stack([np.stack([np.broadcast_to(a, (n,)), np.broadcast_to(b, (n,))], 1) for a, b in uv], 1)
        T = rejilla(n, k)
        # que miren hacia donde dice la normal
        a, b, c = (V.reshape(-1, 3)[T[:, i]] for i in range(3))
        gira = np.einsum("ij,ij->i", np.cross(b - a, c - a), N.reshape(-1, 3)[T[:, 0]]) < 0
        T[gira] = T[gira][:, [0, 2, 1]]
        fi = np.minimum(T.min(1) // k, n - 2)
        if hueco is not None:
            T, fi = (q[(fi < hueco[0]) | (fi >= hueco[1])] for q in (T, fi))
        if val is not None:
            T = T[val[fi]]
        if not len(T):
            return
        usa = np.unique(T)
        re = np.full(n * k, -1)
        re[usa] = np.arange(len(usa))
        O.pon(mat, V.reshape(-1, 3)[usa], N.reshape(-1, 3)[usa], W.reshape(-1, 2)[usa], re[T])

    us = np.linspace(-an, an, 5)
    va = None if tapa is None else ~(tapa[:-1] & tapa[1:])
    baja = np.zeros(n) if tapa is None else np.where(tapa, -0.05, 0.0)
    tira(calzada, [(u, baja) for u in us], U, [((an - u) / (2 * an), -s / 28.0) for u in us], va)
    alto = p[:, 2] > suelo
    for sg in (1, -1):
        no = quita(sg)
        va = ~(no[:-1] & no[1:])
        h = 0.98 + 0.05 * rn.standard_normal(n).cumsum() / np.sqrt(np.arange(n) + 1.0)
        mella = rn.random(n) < 0.07
        h = np.clip(h, 0.86, 1.1) - mella * rn.uniform(0.08, 0.34, n)
        ie = L * -sg
        tira("hormigon", [(sg * an, 0 * h - 0.03), (sg * (an + 0.10), h)], ie * 0.96 + ARR * 0.26, [(s / 8, 0.13), (s / 8, 0.13 - h / 8)], va)
        tira("hormigon", [(sg * (an + 0.10), h), (sg * (an + 0.42), h - 0.02)], np.repeat(ARR[None], n, 0), [(s / 8, 0.0), (s / 8, 0.045)], va)
        fo = np.where(alto, -1.05, -np.minimum(p[:, 2] + 0.25, 1.05))
        tira("hormigon", [(sg * (an + 0.42), h - 0.02), (sg * (an + 0.50), fo)], -ie, [(s / 8, 0.0), (s / 8, (h - fo) / 8)], va)
        tp = np.zeros(n - 1, bool) if tapa is None else tapa[:-1] & tapa[1:]
        va2 = alto[1:] & (va | ~tp)          # en los empalmes no hay pretil, pero por debajo la losa sigue teniendo canto
        tira("hormigon", [(sg * an, np.full(n, -0.07)), (sg * (an + 0.50), fo)], -ie, [(s / 8, 0.12), (s / 8, 0.25)], ~va & alto[1:] & ~tp)
        tira("hormigon", [(sg * (an + 0.50), fo), (sg * (an - 1.5), fo - 0.62)], -ie * 0.42 - ARR * 0.9, [(s / 8, 0.25), (s / 8, 0.52)], va2)
        # las puntas de cada pretil, cerradas: si no, se ve por dentro
        vv = va.copy()
        if hueco is not None:
            vv[hueco[0]:hueco[1]] = False
        for i in range(n):
            for ini in (True, False):
                k, otro = (i, i - 1) if ini else (i - 1, i)
                if not (0 <= k < n - 1 and vv[k]) or 0 <= otro < n - 1 and vv[otro]:
                    continue
                q4 = [(sg * an, -0.05), (sg * (an + 0.10), h[i]), (sg * (an + 0.42), h[i] - 0.02), (sg * (an + 0.50), fo[i])]
                w4 = np.array([C[i] + L[i] * a + ARR * b for a, b in q4])
                nn = F[i] * (-1 if ini else 1)
                if np.dot(np.cross(w4[1] - w4[0], w4[3] - w4[0]), nn) < 0:
                    w4 = w4[::-1]
                O.cara("hormigon", w4, [(0, 0.12), (0.01, 0), (0.05, 0), (0.06, 0.2)], n=nn)
    q = an - 1.5
    for i, nn in ((0, -F[0]), (n - 1, F[-1])):          # y las de la losa entera
        if tapa is not None and tapa[i] or p[i, 2] < 0.3:
            continue
        y0 = fo[i] if alto[i] else -p[i, 2] - 0.2
        for q4 in ([(-an - 0.5, y0), (an + 0.5, y0), (an, 0), (-an, 0)], [(-q, y0 - 0.62), (q, y0 - 0.62), (an + 0.5, y0), (-an - 0.5, y0)]):
            w4 = np.array([C[i] + L[i] * a + ARR * b for a, b in q4])
            if np.dot(np.cross(w4[1] - w4[0], w4[3] - w4[0]), nn) < 0:
                w4 = w4[[1, 0, 3, 2]]
            O.cara("hormigon", w4, [(a / 8, -b / 8) for a, b in q4], n=nn, div=(3, 1))
    va = alto[1:] if tapa is None else alto[1:] & ~(tapa[:-1] & tapa[1:])
    tira("hormigon", [(u, fo - 0.62) for u in (-q, -q / 3, q / 3, q)], np.repeat(-ARR[None], n, 0), [(s / 8, u / 8) for u in (-q, -q / 3, q / 3, q)], va)


def rotura(O, p, i, an, sg, rn):
    """La punta de una losa partida: hormigón mordido y ferralla al aire. sg: hacia dónde cae el hueco"""
    d = np.gradient(p[:, :2], axis=0)[i]
    d /= np.linalg.norm(d)
    M = [np.array([p[i, 0], p[i, 2], p[i, 1]]), np.array([d[1], 0, -d[0]]), ARR, np.array([d[0], 0, d[1]]) * sg]
    n = 14
    for k in range(n):
        u0, u1 = -an - 0.4 + (2 * an + 0.8) * k / n, -an - 0.4 + (2 * an + 0.8) * (k + 1) / n
        sale = rn.uniform(0.05, 1.5)
        gr = 0.55 + rn.uniform(0, 0.5)
        O.caja("hormigon", M, ((u0 + u1) / 2, -gr / 2 - 0.02, sale / 2 - 0.1), (u1 - u0 + 0.02, gr, sale + 0.2), esc=8.0)
        O.caja("hormigon", M, ((u0 + u1) / 2, -gr - 0.55, sale * 0.2), (u1 - u0 + 0.02, 1.1, 0.5 + sale * 0.4), esc=8.0)
    for k in range(26):
        u = rn.uniform(-an, an)
        la = rn.uniform(0.8, 2.4)
        O.caja("carpinteria", M, (u, rn.uniform(-0.9, -0.25), 0.9 + la / 2), (0.06, 0.06, la), uv=(0.80, 0.80, 0.90, 0.90), a=2.0)


# ------------------------------------------------------------------ columnas

def columna(O, x, z, y1, r, tipo, y0=0.0, ang=0.0, lados=14):
    al = y1 - y0
    if tipo == "cuadrada":
        M = marco(x, z, ang, y0)
        nd = max(2, int(al / 5))
        O.caja("hormigon", M, (0, al / 2, 0), (r * 1.9, al, r * 1.9), esc=8.0, caras="xXzZ", div=(1, nd, 1))
        O.caja("hormigon", M, (0, al - 0.6, 0), (r * 2.5, 1.2, r * 2.5), esc=8.0, caras="xXyzZ")
        O.caja("hormigon", M, (0, 0.35, 0), (r * 2.6, 0.7, r * 2.6), esc=8.0, caras="xXYzZ")
        return
    ys = [0, 0.5, 0.5] + list(np.linspace(0.5, al - 3.0, max(2, int(al / 6)))[1:]) if al > 5 else [0, 0.3, 0.3, max(0.5, al - 1.5)]
    rs = [r * 1.25, r * 1.25, r] + [r] * (len(ys) - 3)
    if tipo == "copa":
        for u in (0.25, 0.5, 0.72, 0.88, 1.0):
            ys.append(ys[-1] * 0 + (al - 3.0 if al > 5 else al * 0.6) + (3.0 if al > 5 else al * 0.4) * u)
            rs.append(r * (1 + 1.05 * u ** 3.2))
    else:
        b = 0.7
        ys += [al - b, al - b, al]
        rs += [r, r * 1.16, r * 1.16]
    ys, rs = np.array(ys, float), np.array(rs, float)
    a = np.linspace(0, 2 * np.pi, lados + 1)
    ca, sa = np.cos(a), np.sin(a)
    dr = np.gradient(rs) / np.maximum(np.gradient(ys), 0.05)
    V, N, W = [], [], []
    for yy, rr, k in zip(ys, rs, dr):
        V.append(np.stack([x + ca * rr, np.full(lados + 1, y0 + yy), z + sa * rr], 1))
        nn = np.stack([ca, np.full(lados + 1, -np.clip(k, -2, 2) * 0.7), sa], 1)
        N.append(nn / np.linalg.norm(nn, axis=1)[:, None])
        W.append(np.stack([a / (2 * np.pi) * round(max(1, 2 * np.pi * r / 8)) * 1.0, np.full(lados + 1, -yy / 8)], 1))
    T = rejilla(len(ys), lados + 1)
    O.pon("hormigon", np.concatenate(V), np.concatenate(N), np.concatenate(W), T)


# ------------------------------------------------------------------ casas

def cas(i, j, x0=0.0, y0=0.0, x1=1.0, y1=1.0):
    m = 0.004
    return ((i + x0) / 4 + m, (j + y0) / 4 + m, (i + x1) / 4 - m, (j + y1) / 4 - m)


BLANCO, OSCURO, LAMPARA, NEGRO, PUERTA, COCHERA = cas(0, 3), cas(1, 3), cas(2, 3), cas(3, 3), cas(2, 2, 0.16, 0.10, 0.84, 1.0), cas(3, 2)


class Casa:
    def __init__(s, O, M, rn):
        s.O, s.M, s.rn = O, M, rn

    def muro(s, a, b, y0, y1, t0=1.0, t1=1.0, pisos=1):
        """Paño de tabla de a hasta b (x, z en planta, visto desde fuera de izquierda a derecha); t: cuánto encoge abajo y arriba"""
        a, b = np.array(a, float), np.array(b, float)
        la = np.linalg.norm(b - a)
        P = [np.r_[a[0] * t0, y0, a[1] * t0], np.r_[b[0] * t0, y0, b[1] * t0], np.r_[b[0] * t1, y1, b[1] * t1], np.r_[a[0] * t1, y1, a[1] * t1]]
        P = [mundo(s.M, q) for q in P]
        u0 = s.rn.uniform(0, 1)
        s.O.cara("tabla", P, [(u0, -y0 / 4), (u0 + la / 4, -y0 / 4), (u0 + la / 4, -y1 / 4), (u0, -y1 / 4)], div=(max(1, round(la / 5)), max(1, pisos)))

    def panel(s, c, d, w, h, uv, fuera=0.05, a=None, incl=0.0):
        """Ventana, puerta o tablero plano: c = centro (x, y, z), d = hacia dónde mira en planta"""
        d = np.array(d, float)
        d /= np.linalg.norm(d)
        r = np.array([d[1], -d[0]])
        c = np.array(c, float)
        q = [c + np.r_[r[0] * f * w / 2 * -1, g * h / 2, r[1] * f * w / 2 * -1] + np.r_[d[0], 0, d[1]] * (fuera + (incl * (0.5 - g / 2))) for f, g in ((1, -1), (-1, -1), (-1, 1), (1, 1))]
        q = [mundo(s.M, k) for k in q]
        n = mundo(s.M, np.r_[d[0], 0, d[1]]) - s.M[0]
        if np.dot(np.cross(q[1] - q[0], q[3] - q[0]), n) < 0:
            q = [q[1], q[0], q[3], q[2]]
        s.O.cara("carpinteria", q, [(uv[0], uv[3]), (uv[2], uv[3]), (uv[2], uv[1]), (uv[0], uv[1])], s.rn.random() if a is None else a, n)

    def ventana(s, c, d, w=1.9, h=2.35, contras=False, fronton=False, luz=0.16):
        r = s.rn.random()
        if contras:
            k = (3, 1) if r < luz * 0.5 and fronton else (1, 1) if r < luz else (2, 1) if fronton else (0, 1)
            uv, w = cas(*k, 0.0, 0.0, 1.0, 1.0), w * 1.62
            h *= 1.12
        else:
            k = (2, 0) if r < luz * 0.4 else (3, 0) if r < luz * 0.8 else (0, 2) if r < luz else (1, 2) if r > 0.95 else (1, 0) if r > 0.62 else (0, 0)
            uv = cas(*k, 0.16, 0.09, 0.84, 0.985)
        s.panel(c, d, w, h, uv)

    def liso(s, c, t, uv=BLANCO, caras="xXyYzZ"):
        s.O.caja("carpinteria", s.M, c, t, uv=uv, a=2.0, caras=caras)

    def tejado(s, w, f, y0, al, vuelo=0.7, cruz=False):
        """A dos aguas con el hastial hacia delante; cruz: otro igual cruzado"""
        for giro in ((0, 1) if cruz else (0,)):
            W, F = (w, f) if not giro else (f, w)
            e = lambda x, y, z: mundo(s.M, (x, y, z) if not giro else (z, y, -x))
            k = al / (W / 2)
            for sg in (1, -1):
                xe, ye = W / 2 + vuelo, y0 - vuelo * k
                P = [e(sg * xe, ye, F / 2 + vuelo), e(sg * xe, ye, -F / 2 - vuelo), e(0, y0 + al, -F / 2 - vuelo), e(0, y0 + al, F / 2 + vuelo)]
                la, lb = F + 2 * vuelo, np.hypot(xe, al + vuelo * k)
                if sg < 0:
                    P = [P[1], P[0], P[3], P[2]]
                s.O.cara("teja", P, [(0, lb / 3), (la / 3, lb / 3), (la / 3, 0), (0, 0)], div=(3, 2))
                Q = [q - np.array([0, 0.28, 0]) for q in P]
                s.O.cara("carpinteria", Q[::-1], [(BLANCO[0], BLANCO[1])] * 4, 2.0)
                for i in range(4):          # el canto del alero
                    a, b = P[i], P[(i + 1) % 4]
                    if i == 2:
                        continue
                    s.O.cara("carpinteria", [Q[i], Q[(i + 1) % 4], b, a], [(BLANCO[0], BLANCO[3]), (BLANCO[2], BLANCO[3]), (BLANCO[2], BLANCO[1]), (BLANCO[0], BLANCO[1])], 2.0)
            for sg in (1, -1):          # hastiales de tabla
                z = sg * F / 2
                P = [e(-sg * W / 2 * -1 * -1, y0, z), e(sg * W / 2, y0, z), e(0, y0 + al, z)]
                n = e(0, 0, sg) - e(0, 0, 0)
                if np.dot(np.cross(P[1] - P[0], P[2] - P[0]), n) < 0:
                    P = [P[1], P[0], P[2]]
                s.O.pon("tabla", np.array(P), np.repeat(n[None], 3, 0), [(0, -y0 / 4), (W / 4, -y0 / 4), (W / 8, -(y0 + al) / 4)], [[0, 1, 2]])

    def chimenea(s, x, z, y0, y1):
        s.O.caja("hormigon", s.M, (x, (y0 + y1) / 2, z), (1.1, y1 - y0, 1.1), esc=5.0, caras="xXzZ")
        s.O.caja("hormigon", s.M, (x, y1 + 0.12, z), (1.45, 0.3, 1.45), esc=5.0)

    def porche(s, x, z, w, f, al=3.1, pico=True):
        """Porche con tejadillo, dos postes y escalones, pegado a la fachada de delante (z)"""
        s.O.caja("hormigon", s.M, (x, 0.22, z + f / 2), (w, 0.44, f), esc=5.0, caras="xXYZ")
        s.O.caja("hormigon", s.M, (x, 0.11, z + f + 0.3), (w * 0.6, 0.22, 0.7), esc=5.0, caras="xXYZ")
        for q in (-1, 1):
            s.liso((x + q * (w / 2 - 0.2), (al + 0.44) / 2, z + f - 0.2), (0.2, al - 0.44, 0.2), caras="xXzZ")
            s.liso((x + q * (w / 2 - 0.2), 0.95, z + f / 2), (0.08, 0.9, f - 0.3))
        if pico:
            k = w / 2 + 0.35
            for sg in (1, -1):
                P = [(x + sg * k, al, z + f + 0.4), (x + sg * k, al, z), (x, al + w * 0.34, z), (x, al + w * 0.34, z + f + 0.4)]
                if sg < 0:
                    P = [P[1], P[0], P[3], P[2]]
                s.O.cara("teja", [mundo(s.M, np.array(q, float)) for q in P], [(0, 0.9), (f / 3, 0.9), (f / 3, 0), (0, 0)])
                s.O.cara("carpinteria", [mundo(s.M, np.array(q, float)) - ARR * 0.012 for q in P][::-1], [(BLANCO[0], BLANCO[1])] * 4, 2.0)
            P = [mundo(s.M, np.array(q, float)) for q in ((x - k, al, z + f + 0.3), (x + k, al, z + f + 0.3), (x, al + w * 0.33, z + f + 0.3))]
            s.O.pon("tabla", P, np.repeat(s.M[3][None], 3, 0), [(0, 0), (k / 2, 0), (k / 4, -0.3)], [[0, 1, 2]])
        s.liso((x, al - 0.05, z + f / 2 + 0.1), (w + 0.5, 0.25, f + 0.4))
        s.panel((x, 1.65, z), (0, 1), 1.55, 2.45, PUERTA, 0.05, 0.0)


def casa_estrecha(O, M, rn, pisos=8, w=8.6, f=9.0, tipo=0):
    """Una casa de pueblo a la que nadie dijo que parara de crecer"""
    c = Casa(O, M, rn)
    hp = 3.15
    H = pisos * hp + 0.6
    enc = {0: 0.82, 1: 1.0, 2: 1.0, 3: 1.0}[tipo]
    q = [(-w / 2, f / 2), (w / 2, f / 2), (w / 2, -f / 2), (-w / 2, -f / 2)]
    for i in range(4):
        c.muro(q[i], q[(i + 1) % 4], 0, H, 1.0, enc, pisos)
    t = lambda y: 1 + (enc - 1) * y / H
    for i in range(4):          # cantoneras
        x, z = q[i]
        P = 0.16
        for sx, sz in ((1, 0), (0, 1)):
            pass
        k = max(2, pisos // 3)
        for j in range(k):
            y0, y1 = H * j / k, H * (j + 1) / k
            m = t((y0 + y1) / 2)
            c.liso((x * m, (y0 + y1) / 2, z * m), (0.34, y1 - y0, 0.34), caras="xXzZ")
    contras = tipo in (1, 2)
    cols = 3 if w > 10 else 2
    for p in range(pisos):
        y = 0.6 + hp * p + 1.75
        m = t(y)
        if tipo != 3 or p == 0:
            for k in range(cols):
                x = (k - (cols - 1) / 2) * w / cols * 0.96
                if p == 0 and k == cols - 1:
                    continue
                c.ventana((x * m, y, f / 2 * m), (0, 1), contras=contras, fronton=tipo == 2)
        for sg in (1, -1):
            for k in range(2):
                if rn.random() < 0.86:
                    c.ventana((sg * w / 2 * m, y, (k - 0.5) * f * 0.5), (sg, 0), contras=False)
        if rn.random() < 0.9:
            for k in range(2):
                c.ventana(((k - 0.5) * w * 0.5 * m, y, -f / 2 * m), (0, -1))
        if tipo in (1, 3) and p:
            c.liso((0, 0.6 + hp * p - 0.05, 0), (w * m + 0.16, 0.16, f * m + 0.16), caras="xXyYzZ")
        if tipo == 3:          # miradores en fila por la fachada
            if p:
                mirador(c, w * 0.17, y - 0.1, f / 2, 3.0, 1.05, 2.5, p == pisos - 1)
                c.ventana((-w * 0.30, y, f / 2), (0, 1), w=1.5, h=1.9)
    W, F = w * enc, f * enc
    al = W * (0.92 if tipo != 3 else 0.62)
    c.tejado(W, F, H, al, 0.75, cruz=tipo in (2, 3))
    c.ventana((0, H + al * 0.32, F / 2), (0, 1), w=1.5, h=1.9, contras=False)
    c.chimenea(W * 0.27, -F * 0.2, H + al * 0.2, H + al * 1.12)
    c.porche(w * (0.27 if cols == 2 else 0.33), f / 2, 3.4, 2.3)
    return H + al


def mirador(c, x, y, z, w, f, h, ultimo=False):
    """Ventana de tres caras con su tejadillo"""
    q = [(x - w / 2, z), (x - w * 0.27, z + f), (x + w * 0.27, z + f), (x + w / 2, z)]
    for yy, sg in ((y - h / 2, -1), (y + h / 2, 1)):          # tapa por abajo y por arriba
        P = [mundo(c.M, np.array([k[0], yy, k[1]])) for k in q]
        if np.dot(np.cross(P[1] - P[0], P[3] - P[0]), ARR * sg) < 0:
            P = P[::-1]
        c.O.cara("carpinteria", P, [(BLANCO[0], BLANCO[1])] * 4, 2.0)
    for i in range(3):
        a, b = np.array(q[i]), np.array(q[i + 1])
        P = [mundo(c.M, np.r_[k[0], yy, k[1]]) for k, yy in ((a, y - h / 2), (b, y - h / 2), (b, y + h / 2), (a, y + h / 2))]
        uv = BLANCO
        c.O.cara("carpinteria", P, [(uv[0], uv[3]), (uv[2], uv[3]), (uv[2], uv[1]), (uv[0], uv[1])], 2.0)
        m = (a + b) / 2
        d = np.array([b[1] - a[1], -(b[0] - a[0])]) * -1
        c.ventana((m[0], y + 0.05, m[1]), d, w=np.linalg.norm(b - a) * 0.80, h=h * 0.80)
        T = [np.r_[a[0] + (a[0] - x) * 0.16, y + h / 2, a[1] + 0.25 * (i != 0)], np.r_[b[0] + (b[0] - x) * 0.16, y + h / 2, b[1] + 0.25 * (i != 2)], np.r_[x + (b[0] - x) * 0.5, y + h / 2 + 0.62, z], np.r_[x + (a[0] - x) * 0.5, y + h / 2 + 0.62, z]]
        c.O.cara("teja", [mundo(c.M, k) for k in T], [(0, 0.4), (0.4, 0.4), (0.3, 0), (0.1, 0)])
        c.O.cara("carpinteria", [mundo(c.M, k) - ARR * 0.012 for k in T][::-1], [(BLANCO[0], BLANCO[1])] * 4, 2.0)


def casa_faldones(O, M, rn, pisos=7, r=6.2):
    """La de los faldones: ocho caras y un tejadillo por piso, como si le hubieran puesto una casa encima de otra"""
    c = Casa(O, M, rn)
    hp = 3.6
    a = np.radians(np.arange(8) * 45 + 22.5)
    q = [(np.sin(k) * r, np.cos(k) * r) for k in a]
    for p in range(pisos):
        y0, y1 = hp * p, hp * (p + 1)
        for i in range(8):
            A, B = np.array(q[(i + 1) % 8]), np.array(q[i])
            A, B = (A, B) if np.cross(np.r_[B - A, 0], np.r_[A, 0])[2] > 0 else (B, A)
            c.muro(A, B, y0, y1 - 0.1)
            m = (A + B) / 2
            if p or i not in (0, 7):
                c.ventana((m[0], y0 + 1.85, m[1]), m, w=1.7, h=2.1, contras=False, luz=0.12)
            k0, k1 = 1.24 if p else 1.62, 1.0
            P = [np.r_[A * k0, y1 - 0.45], np.r_[B * k0, y1 - 0.45], np.r_[B * k1, y1 + 0.12], np.r_[A * k1, y1 + 0.12]]
            P = [mundo(M, np.array([t[0], t[2], t[1]])) for t in P]
            c.O.cara("teja", P, [(0, 0.7), (1.6, 0.7), (1.4, 0), (0.2, 0)])
            c.O.cara("carpinteria", [P[1] - ARR * 0.16, P[0] - ARR * 0.16, P[3] - ARR * 0.5, P[2] - ARR * 0.5], [(BLANCO[0], BLANCO[1])] * 4, 2.0)
            c.O.cara("carpinteria", [P[0] - ARR * 0.16, P[1] - ARR * 0.16, P[1], P[0]], [(BLANCO[0], BLANCO[1])] * 4, 2.0)
    H = hp * pisos
    w = r * 1.95
    for i in range(4):
        e = [(-w / 2, w / 2), (w / 2, w / 2), (w / 2, -w / 2), (-w / 2, -w / 2)]
        c.muro(e[i], e[(i + 1) % 4], H, H + 2.6)
    c.liso((0, H - 0.02, 0), (w + 0.1, 0.16, w + 0.1))          # el suelo de lo que sobresale: desde abajo se veía por dentro
    for s in ((0, 1), (1, 0), (-1, 0)):
        c.ventana((s[0] * w / 2, H + 2.2, s[1] * w / 2), s, w=2.2, h=2.3, fronton=False)
    c.tejado(w, w, H + 2.6, w * 0.62, 0.8, cruz=True)
    c.chimenea(w * 0.3, 0.5, H + 3, H + 2.6 + w * 0.80)
    c.porche(0, r * 0.93, 4.6, 3.0, pico=False)
    return H + 2.6 + w * 0.62


def balcon(c, x, y, z, r, baran=True):
    """Balcón de media luna con balaustrada"""
    n = 9
    a = np.linspace(-np.pi / 2, np.pi / 2, n)
    pt = [np.array([x + np.sin(k) * r, z + np.cos(k) * r * 0.8]) for k in a]
    m = lambda q, yy: mundo(c.M, np.array([q[0], yy, q[1]]))
    for i in range(n - 1):
        A, B = pt[i], pt[i + 1]
        for y0, y1 in ((y - 0.35, y + 0.05),):
            c.O.cara("carpinteria", [m(A, y0), m(B, y0), m(B, y1), m(A, y1)], [(BLANCO[0], BLANCO[3]), (BLANCO[2], BLANCO[3]), (BLANCO[2], BLANCO[1]), (BLANCO[0], BLANCO[1])], 2.0)
        C = np.array([x, z])
        c.O.pon("carpinteria", [m(C, y + 0.05), m(A, y + 0.05), m(B, y + 0.05)], np.repeat(ARR[None], 3, 0), [(BLANCO[0], BLANCO[1])] * 3, [[0, 1, 2]], 2.0)
        c.O.pon("carpinteria", [m(C, y - 0.35), m(B, y - 0.35), m(A, y - 0.35)], np.repeat(-ARR[None], 3, 0), [(BLANCO[0], BLANCO[1])] * 3, [[0, 1, 2]], 2.0)
        d = (A + B) / 2 - C
        d /= np.linalg.norm(d)
        M2 = [mundo(c.M, np.array([(A + B)[0] / 2, y, (A + B)[1] / 2])), None, ARR, None]
        t = (B - A) / np.linalg.norm(B - A)
        M2[1] = t[0] * c.M[1] + t[1] * c.M[3]
        M2[3] = np.cross(M2[1], ARR)
        la = np.linalg.norm(B - A)
        c.O.caja("carpinteria", M2, (0, 1.05, 0), (la + 0.05, 0.14, 0.22), uv=BLANCO, a=2.0)
        for k in (-0.33, 0.0, 0.33):
            c.O.caja("carpinteria", M2, (k * la, 0.52, 0), (0.13, 0.95, 0.13), uv=BLANCO, a=2.0, caras="xXzZ")


def casona(O, M, rn, hueco=7.75, alto=8.4):
    """El caserón: siete pisos de balcones y la autopista entrando por debajo. M mira hacia los que llegan; el suelo de M es la calzada"""
    c = Casa(O, M, rn)
    f = 24.0
    hp = 3.7
    H = alto + 1.2 + hp * 6
    cu = [(-23.0, -11.6, 0.0), (-11.6, -hueco, -1.4), (hueco, 11.6, -1.4), (11.6, 23.0, 0.0)]          # cuerpos a los lados
    ba = -11.0          # los cimientos, metidos en el cerro
    for x0, x1, re in cu:
        for z, sg in ((f / 2 + re, 1), (-f / 2 - re, -1)):
            A, B = ((x0, z), (x1, z)) if sg > 0 else ((x1, z), (x0, z))
            c.muro(A, B, ba, H, pisos=8)
        for z0, z1 in ((f / 2 + re, f / 2 + min(re, 0) - 1.5), ):
            pass
    for sg in (1, -1):
        c.muro((sg * 23, f / 2 * sg), (sg * 23, -f / 2 * sg), ba, H, pisos=8)
        c.muro((sg * 11.6, (f / 2 - 1.4) * sg), (sg * 11.6, (f / 2) * sg), ba, H, pisos=8) if False else None
        for z in (1, -1):          # los resaltos entre cuerpos
            a, b = (sg * 11.6, z * (f / 2 - 1.4)), (sg * 11.6, z * f / 2)
            P = [mundo(M, np.array([p[0], y, p[1]])) for p, y in ((a, ba), (b, ba), (b, H), (a, H))]
            n = -sg * M[1]
            if np.dot(np.cross(P[1] - P[0], P[3] - P[0]), n) < 0:
                P = [P[1], P[0], P[3], P[2]]
            O.cara("tabla", P, [(0, -ba / 4), (0.35, -ba / 4), (0.35, -H / 4), (0, -H / 4)], div=(1, 6))
    # el paño de encima del túnel
    for sg in (1, -1):
        z = sg * (f / 2 - 1.4)
        A, B = ((-hueco, z), (hueco, z)) if sg > 0 else ((hueco, z), (-hueco, z))
        c.muro(A, B, alto, H, pisos=6)
        c.liso((0, alto + 0.1, z + sg * 0.12), (2 * hueco + 1.4, 0.6, 0.5))
        for q in (-1, 1):
            c.liso((q * (hueco + 0.25), (alto - 1) / 2, z + sg * 0.12), (0.7, alto + 1, 0.6), caras="xXzZ")
    # por dentro: paredes, techo y las lámparas de un portal enorme
    zi = f / 2 - 1.4
    for sg in (1, -1):
        P = [mundo(M, np.array(q, float)) for q in ((sg * hueco, -0.4, -zi * sg), (sg * hueco, -0.4, zi * sg), (sg * hueco, alto, zi * sg), (sg * hueco, alto, -zi * sg))]
        if np.dot(np.cross(P[1] - P[0], P[3] - P[0]), -sg * M[1]) < 0:
            P = [P[1], P[0], P[3], P[2]]
        O.cara("tabla", P, [(0, 0.1), (5.3, 0.1), (5.3, -2.1), (0, -2.1)], div=(8, 3))
        for k in range(4):
            z = -zi + (k + 0.5) * 2 * zi / 4
            c.panel((sg * hueco, 1.9, z + 1.4), (-sg, 0), 1.9, 3.1, PUERTA, 0.06, 0.0)
            c.ventana((sg * hueco, 5.8, z + 1.4), (-sg, 0), w=1.9, h=2.4, luz=0.8)
            c.liso((sg * (hueco - 0.2), alto / 2, z - 1.4), (0.45, alto, 0.5), caras="xXzZ")
        c.liso((sg * (hueco - 0.12), 3.95, 0), (0.3, 0.28, 2 * zi))
        c.liso((sg * (hueco - 0.2), alto - 0.25, 0), (0.6, 0.5, 2 * zi))
    P = [mundo(M, np.array(q, float)) for q in ((-hueco, alto, -zi), (hueco, alto, -zi), (hueco, alto, zi), (-hueco, alto, zi))]
    if np.dot(np.cross(P[1] - P[0], P[3] - P[0]), -ARR) < 0:
        P = [P[1], P[0], P[3], P[2]]
    O.cara("tabla", P, [(0, 0), (3.9, 0), (3.9, 5.3), (0, 5.3)], div=(4, 6))
    for k in range(3):          # arañas
        z = -zi + (k + 0.5) * 2 * zi / 3
        c.liso((0, alto - 0.7, z), (0.08, 1.4, 0.08), NEGRO, "xXzZ")
        c.O.caja("carpinteria", M, (0, alto - 1.45, z), (1.5, 0.12, 1.5), uv=NEGRO, a=2.0)
        for i in range(8):
            a = i * np.pi / 4
            c.O.caja("carpinteria", M, (np.sin(a) * 0.72, alto - 1.28, z + np.cos(a) * 0.72), (0.12, 0.26, 0.12), uv=LAMPARA, a=0.0)
    # balcones, ventanas y columnas de balcones por piso
    for sg in (1, -1):
        zf, zc = f / 2, f / 2 - 1.4
        for p in range(-2, 6):
            y = alto + 1.2 + hp * p
            if y < -1.0:
                continue
            for x in (-17.3, 17.3):
                if sg > 0:
                    M3 = c
                    balcon(c, x, y, zf, 3.9)
                else:
                    c2 = Casa(O, [M[0], -M[1], M[2], -M[3]], rn)
                    balcon(c2, x, y, zf, 3.9)
                for q in (-1.5, 1.5):
                    c.ventana((x + q, y + 1.6, sg * zf), (0, sg), w=1.7, h=2.6, luz=0.22)
                for q in (-4.7, 4.7):
                    if abs(x + q) < 22.6 and abs(x + q) > 11.8:
                        c.ventana((x + q, y + 1.75, sg * zf), (0, sg), w=1.1, h=2.0, luz=0.12)
            for x in (-9.7, 9.7):
                c.ventana((x, y + 1.7, sg * zc), (0, sg), w=1.5, h=2.2, luz=0.25)
            if p >= 0:
                k = c if sg > 0 else Casa(O, [M[0], -M[1], M[2], -M[3]], rn)
                balcon(k, 0, y, zc, 5.6)
                for q in (-3, 0, 3):
                    c.ventana((q, y + 1.6, sg * zc), (0, sg), w=1.8, h=2.6, luz=0.35)
    for y in (alto + 1.0, H):
        c.liso((0, y - 0.2, 0), (48.5, 0.42, f + 2.5), caras="xXyYzZ") if y > alto + 2 else None
    for sg in (1, -1):
        for p in range(7):
            for z in (-7, 0, 7):
                c.ventana((sg * 23, 2.4 + hp * p, z), (sg, 0), w=1.7, h=2.3, luz=0.15)
    # tejado: el grande a lo largo y tres frontones
    al = 7.0
    for sg in (1, -1):
        P = [(-24.2, H, sg * (f / 2 + 1.2)), (24.2, H, sg * (f / 2 + 1.2)), (17.0, H + al, 0), (-17.0, H + al, 0)]
        if sg < 0:
            P = [P[1], P[0], P[3], P[2]]
        O.cara("teja", [mundo(M, np.array(q, float)) for q in P], [(0, 4.6), (16, 4.6), (13.6, 0), (2.4, 0)], div=(6, 2))
        P = [(sg * 24.2, H, sg * (f / 2 + 1.2)), (sg * 24.2, H, -sg * (f / 2 + 1.2)), (sg * 17.0, H + al, 0)]
        q = np.array([mundo(M, np.array(k, float)) for k in P])
        n = np.cross(q[1] - q[0], q[2] - q[0])
        n /= np.linalg.norm(n)
        if n[1] < 0:
            q, n = q[[1, 0, 2]], -n
        O.pon("teja", q, np.repeat(n[None], 3, 0), [(0, 3.4), (8.8, 3.4), (4.4, 0)], [[0, 1, 2]])
        for x, w, h, z in ((0, 21.0, 8.6, f / 2 + 0.7), (-17.3, 10.4, 5.0, f / 2 + 0.6), (17.3, 10.4, 5.0, f / 2 + 0.6)):          # frontones
            P = [mundo(M, np.array(k, float)) for k in ((x - w / 2, H, sg * z), (x + w / 2, H, sg * z), (x, H + h, sg * z))]
            n = sg * M[3]
            if np.dot(np.cross(P[1] - P[0], P[2] - P[0]), n) < 0:
                P = [P[1], P[0], P[2]]
            O.pon("tabla", P, np.repeat(n[None], 3, 0), [(0, 0), (w / 4, 0), (w / 8, -h / 4)], [[0, 1, 2]])
            c.ventana((x, H + h * 0.36, sg * z), (0, sg), w=min(2.6, h * 0.4), h=min(3.0, h * 0.42), luz=0.9 if x == 0 else 0.1)
            for q in (1, -1):
                T = [(x + q * (w / 2 + 0.7), H - 0.35, sg * (z + 0.8)), (x + q * (w / 2 + 0.7), H - 0.35, 0), (x, H + h + 0.45, 0), (x, H + h + 0.45, sg * (z + 0.8))]
                K = [mundo(M, np.array(k, float)) for k in T]
                n = np.cross(K[1] - K[0], K[3] - K[0])
                if n[1] < 0:
                    K = [K[1], K[0], K[3], K[2]]
                O.cara("teja", K, [(0, w / 5), (4, w / 5), (4, 0), (0, 0)], div=(2, 2))
                J = [K[i] - ARR * 0.45 for i in range(4)]
                O.cara("carpinteria", J[::-1], [(BLANCO[0], BLANCO[1])] * 4, 2.0)
                q4 = [J[0], J[1], K[1], K[0]]          # el canto de abajo del alero
                haz = q * M[1] - ARR * 0.2
                if np.dot(np.cross(q4[1] - q4[0], q4[3] - q4[0]), haz) < 0:
                    q4 = [q4[1], q4[0], q4[3], q4[2]]
                O.cara("carpinteria", q4, [(BLANCO[0], BLANCO[3]), (BLANCO[2], BLANCO[3]), (BLANCO[2], BLANCO[1]), (BLANCO[0], BLANCO[1])], 2.0)
                A = [mundo(M, np.array(k, float)) for k in (T[0], T[3])]
                B = [k - ARR * 0.55 for k in A]
                q4 = [B[0], B[1], A[1], A[0]]
                if np.dot(np.cross(q4[1] - q4[0], q4[3] - q4[0]), sg * M[3]) < 0:
                    q4 = [q4[1], q4[0], q4[3], q4[2]]
                O.cara("carpinteria", q4, [(BLANCO[0], BLANCO[3]), (BLANCO[2], BLANCO[3]), (BLANCO[2], BLANCO[1]), (BLANCO[0], BLANCO[1])], 2.0)
    for x in (-13.5, 13.5):
        c.chimenea(x, 0, H + 3, H + al + 3.4)
    return H + 9.0


# ------------------------------------------------------------------ farolas y pórticos

def farola(O, M, al=10.5, doble=False, brazo=2.6):
    """Báculo de autopista. Devuelve dónde alumbra"""
    r = []
    O.caja("carpinteria", M, (0, al / 2, 0), (0.17, al, 0.17), uv=OSCURO, a=2.0, caras="xXzZ")
    O.caja("hormigon", M, (0, 0.2, 0), (0.6, 0.5, 0.6), esc=5.0, caras="xXYzZ")
    for sg in ((1, -1) if doble else (1,)):
        n = 5
        for i in range(n):
            a, b = i / n, (i + 1) / n
            A = np.array([sg * brazo * a, al + 0.9 * np.sin(a * np.pi / 2), 0])
            B = np.array([sg * brazo * b, al + 0.9 * np.sin(b * np.pi / 2), 0])
            m = (A + B) / 2
            O.caja("carpinteria", M, m, (abs(B[0] - A[0]) + 0.05, 0.12 + abs(B[1] - A[1]), 0.12), uv=OSCURO, a=2.0, caras="xXyYzZ")
        c = np.array([sg * (brazo + 0.45), al + 0.88, 0])
        O.caja("carpinteria", M, c, (1.1, 0.2, 0.42), uv=OSCURO, a=2.0)
        O.caja("carpinteria", M, c - (0, 0.12, 0), (0.9, 0.06, 0.34), uv=LAMPARA, a=0.0)
        r.append(mundo(M, c - (0, 0.5, 0)))
    return r


def portico(O, M, an, carteles, al=6.4):
    """Pórtico de señales de lado a lado. carteles: [(x, ancho, alto, (u0, v0, u1, v1))]. M mira hacia los que llegan"""
    for sg in (1, -1):
        O.caja("carpinteria", M, (sg * (an + 1.0), (al + 1.4) / 2 - 1.2, 0), (0.42, al + 3.8, 0.42), uv=OSCURO, a=2.0, caras="xXzZ", div=(1, 3, 1))
        O.caja("hormigon", M, (sg * (an + 1.0), -0.9, 0), (1.5, 1.7, 1.5), esc=5.0)
    for y in (al + 0.4, al + 1.7):
        for z in (0.45, -0.45):
            O.caja("carpinteria", M, (0, y, z), (2 * an + 2.4, 0.16, 0.16), uv=OSCURO, a=2.0)
    n = int(an * 1.1)
    for i in range(n):
        x = (i + 0.5) / n * 2 * (an + 1) - an - 1
        O.caja("carpinteria", M, (x, al + 1.05, 0.45), (0.09, 1.3, 0.09), uv=OSCURO, a=2.0, caras="xXzZ")
        O.caja("carpinteria", M, (x, al + 1.05, -0.45), (0.09, 1.3, 0.09), uv=OSCURO, a=2.0, caras="xXzZ")
    for x, w, h, uv in carteles:
        q = [mundo(M, np.array(k, float)) for k in ((x + w / 2, al + 1.05 - h / 2, 0.62), (x - w / 2, al + 1.05 - h / 2, 0.62), (x - w / 2, al + 1.05 + h / 2, 0.62), (x + w / 2, al + 1.05 + h / 2, 0.62))]
        n = M[3]
        m = False
        if np.dot(np.cross(q[1] - q[0], q[3] - q[0]), n) < 0:
            q = [q[1], q[0], q[3], q[2]]
        # la izquierda del que mira es la +X del pórtico girada: se comprueba con la normal
        der = np.cross(ARR, n)
        izq = np.dot(q[0] - q[1], der) > 0
        U = [(uv[0], uv[3]), (uv[2], uv[3]), (uv[2], uv[1]), (uv[0], uv[1])]
        if izq:
            U = [U[1], U[0], U[3], U[2]]
        O.cara("carteles", q, U, 1.0, n)
        O.caja("carpinteria", M, (x, al + 1.05, 0.52), (w + 0.1, h + 0.1, 0.12), uv=OSCURO, a=2.0)
        for k in (-0.3, 0.3):          # focos de abajo
            O.caja("carpinteria", M, (x + k * w, al + 1.05 - h / 2 - 0.25, 1.5), (0.5, 0.14, 0.2), uv=OSCURO, a=2.0)
