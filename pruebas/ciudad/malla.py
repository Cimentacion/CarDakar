"""Constructor de mallas para la ciudad (numpy). Ejes: x = lateral (+ izquierda), y = arriba, z = avance.
Las caras se dan en sentido antihorario vistas desde fuera."""
import math, numpy as np, mapbox_earcut as earcut
from shapely.geometry import Polygon, MultiPolygon

# material: (metros por repetición de la textura)
ESCALA = dict(teja=4.0, adoquin=5.0, muralla=5.2, sillar=4.4, marmol=8.0, oro=2.2, boveda=5.0, lava=24.0, hueso=9.0, madera=3.0, hierro=2.0, roca=14.0, tela=4.0, liso=4.0, hoja=3.0, estratos=30.0)
V3 = lambda *a: np.array(a, float)


def unit(v):
    n = np.linalg.norm(v); return v / n if n > 1e-9 else v


class Malla:
    def __init__(self):
        self.P, self.N, self.U, self.C, self.M = [], [], [], [], []       # trozos: (n,3,3) (n,3,3) (n,3,2) (n,3,3) [(material, n)]
        self.marco = None         # transformación (R 3x3, t) que se aplica a lo que se añada
        self.fino = None          # si se pone otra malla aquí, lo que se añada va a ella (adornos que solo se ven de cerca)

    def _pon(self, p, n, u, c, mat):
        if self.fino is not None: self.fino._pon(p, n, u, c, mat); return
        if self.marco is not None:
            R, t = self.marco; p = p @ R.T + t; n = n @ R.T
        self.P.append(p); self.N.append(n); self.U.append(u); self.C.append(c); self.M.append((mat, len(p)))

    def tris(self, p, mat, col=(1, 1, 1), n=None, uv=None):
        """p: (n,3,3)"""
        p = np.asarray(p, float).reshape(-1, 3, 3)
        if len(p) == 0: return
        fn = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]); L = np.linalg.norm(fn, axis=1, keepdims=True); ok = L[:, 0] > 1e-7
        p, fn = p[ok], fn[ok] / L[ok]
        if len(p) == 0: return
        N = np.repeat(fn[:, None], 3, 1) if n is None else np.asarray(n, float).reshape(-1, 3, 3)[ok]
        if uv is None: uv = self.uv_auto(p, fn, ESCALA.get(mat, 4.0))
        else: uv = np.asarray(uv, float).reshape(-1, 3, 2)[ok]
        c = np.asarray(col, float)
        c = np.broadcast_to(c, (len(ok), 3, 3))[ok] if c.ndim < 3 else c.reshape(-1, 3, 3)[ok]
        self._pon(p, N, uv, np.array(c), mat)

    @staticmethod
    def uv_auto(p, fn, s):
        """Plano por la cara: u en horizontal, v cuesta abajo"""
        t = np.stack([fn[:, 2], np.zeros(len(fn)), -fn[:, 0]], 1); L = np.linalg.norm(t, axis=1, keepdims=True)
        plano = L[:, 0] < .08; t = np.where(plano[:, None], [[1.0, 0, 0]], t / np.maximum(L, 1e-9))
        b = np.cross(fn, t); b = np.where((plano)[:, None], [[0, 0, 1.0]], b)
        return np.stack([np.einsum('nkj,nj->nk', p, t), -np.einsum('nkj,nj->nk', p, b)], 2) / s

    def quad(self, a, b, c, d, mat, col=(1, 1, 1), uv=None, n=None):
        a, b, c, d = [np.asarray(q, float) for q in (a, b, c, d)]
        if uv is not None: uv = np.asarray(uv, float); uv = [[uv[0], uv[1], uv[2]], [uv[0], uv[2], uv[3]]]
        col = np.asarray(col, float)
        if col.ndim == 2: col = np.array([[col[0], col[1], col[2]], [col[0], col[2], col[3]]])
        self.tris([[a, b, c], [a, c, d]], mat, col, None if n is None else [[n[0], n[1], n[2]], [n[0], n[2], n[3]]], uv)

    def caja(self, x0, x1, y0, y1, z0, z1, mat, col=(1, 1, 1), sin=''):
        """sin: caras que no se ponen (a=abajo, r=arriba, i=x+, d=x-, f=z-, t=z+)"""
        p = lambda x, y, z: V3(x, y, z)
        F = dict(d=(p(x0, y0, z0), p(x0, y0, z1), p(x0, y1, z1), p(x0, y1, z0)), i=(p(x1, y0, z1), p(x1, y0, z0), p(x1, y1, z0), p(x1, y1, z1)),
                 f=(p(x1, y0, z0), p(x0, y0, z0), p(x0, y1, z0), p(x1, y1, z0)), t=(p(x0, y0, z1), p(x1, y0, z1), p(x1, y1, z1), p(x0, y1, z1)),
                 r=(p(x0, y1, z1), p(x1, y1, z1), p(x1, y1, z0), p(x0, y1, z0)), a=(p(x0, y0, z0), p(x1, y0, z0), p(x1, y0, z1), p(x0, y0, z1)))
        for k, q in F.items():
            if k not in sin: self.quad(*q, mat, col)

    def barra(self, a, b, w, h, mat, col=(1, 1, 1)):
        """Viga de sección w × h de a hasta b"""
        a, b = np.asarray(a, float), np.asarray(b, float); d = unit(b - a); s = unit(np.cross([0, 1, 0], d)) if abs(d[1]) < .98 else V3(1, 0, 0); u = np.cross(d, s)
        q = [s * w / 2 * i + u * h / 2 * j for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        for k in range(4):
            o0, o1 = q[k], q[(k + 1) % 4]; self.quad(a + o0, b + o0, b + o1, a + o1, mat, col) if np.dot(np.cross(b - a, o1 - o0), o0 + o1) > 0 else self.quad(a + o1, b + o1, b + o0, a + o0, mat, col)
        self.quad(a + q[3], a + q[2], a + q[1], a + q[0], mat, col); self.quad(b + q[0], b + q[1], b + q[2], b + q[3], mat, col)

    def torno(self, perfil, c, lados, mat, col=(1, 1, 1), ax=1.0, az=1.0, liso=True, giro=0.0, lobulos=0, hond=0.0, a0=0.0, a1=None, tapa=False, esc_u=1.0):
        """perfil [(r, y)] de abajo arriba"""
        pr = np.array(perfil, float); m = len(pr); a1 = math.tau if a1 is None else a1
        an = np.linspace(a0, a1, lados + 1) + giro; k = 1 + hond * np.cos(lobulos * an) if lobulos else np.ones_like(an)
        X = np.stack([np.outer(pr[:, 0], np.cos(an) * k) * ax + c[0], np.repeat(pr[:, 1:2], lados + 1, 1) + c[1], np.outer(pr[:, 0], np.sin(an) * k) * az + c[2]], 2)
        dv = np.gradient(X, axis=0) if m > 2 else np.repeat((X[1] - X[0])[None], m, 0)
        cerr = abs(a1 - a0 - math.tau) < 1e-6; du = np.gradient(X, axis=1)
        if cerr: du[:, 0] = du[:, -1] = (X[:, 1] - X[:, -2])
        N = np.cross(dv, du); L = np.linalg.norm(N, axis=2, keepdims=True); N = np.where(L > 1e-9, N / np.maximum(L, 1e-9), [[[0, 1.0, 0]]])
        s = ESCALA.get(mat, 4.0) / esc_u; rm = max(pr[:, 0].max(), .05); lon = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pr, axis=0), axis=1))])
        U = np.stack([np.repeat((an * rm / s)[None], m, 0), np.repeat(-lon[:, None] / s, lados + 1, 1)], 2)
        col = np.asarray(col, float); C = np.broadcast_to(col if col.ndim == 1 else col[:, None], X.shape) if col.ndim < 3 else col
        self.rejilla(X, N if liso else None, U, C, mat, dentro=False)
        if tapa: self.tris([[X[-1, i], X[-1, (i + 1)], V3(c[0], pr[-1, 1] + c[1], c[2])][::-1] for i in range(lados)], mat, col if col.ndim == 1 else col[-1])

    def rejilla(self, X, N, U, C, mat, dentro=False):
        """X (m, n, 3): fila siguiente = arriba, columna siguiente = ángulo creciente (visto de fuera, hacia la derecha si dentro)"""
        if isinstance(N, str):         # normales suaves sacadas de la propia rejilla, hacia la cara que se ve
            N = np.cross(np.gradient(X, axis=1), np.gradient(X, axis=0)); N = N / np.maximum(np.linalg.norm(N, axis=2, keepdims=True), 1e-9); N = N if dentro else -N
        f = (lambda Q: np.stack([np.stack([Q[:-1, 1:], Q[:-1, :-1], Q[1:, :-1]], 2), np.stack([Q[:-1, 1:], Q[1:, :-1], Q[1:, 1:]], 2)], 2).reshape(-1, 3, Q.shape[2])) if not dentro else \
            (lambda Q: np.stack([np.stack([Q[:-1, :-1], Q[:-1, 1:], Q[1:, 1:]], 2), np.stack([Q[:-1, :-1], Q[1:, 1:], Q[1:, :-1]], 2)], 2).reshape(-1, 3, Q.shape[2]))
        p = f(X); C = np.broadcast_to(np.asarray(C, float), X.shape)
        self.tris(p, mat, f(C), None if N is None else f(N), None if U is None else f(U))

    def panel(self, pol, o, ux, uy, mat, col=(1, 1, 1), fondo=0.0, mat_f=None, col_f=None, uv=None, solo_bordes=False, exterior=False):
        """Polígono 2D (shapely, con huecos) puesto en el plano o + x·ux + y·uy (normal = ux × uy). fondo > 0: los huecos tienen grosor hacia dentro"""
        o, ux, uy = np.asarray(o, float), np.asarray(ux, float), np.asarray(uy, float); n = np.cross(ux, uy)
        for g in (pol.geoms if isinstance(pol, MultiPolygon) else [pol]):
            if g.is_empty or g.area < 1e-6: continue
            an = [np.array(g.exterior.coords)[:-1]] + [np.array(h.coords)[:-1] for h in g.interiors]; v = np.concatenate(an)
            if not solo_bordes:
                t = earcut.triangulate_float64(v, np.cumsum([len(a) for a in an]).astype(np.uint32)).reshape(-1, 3)
                q = v[t]; ar = (q[:, 1, 0] - q[:, 0, 0]) * (q[:, 2, 1] - q[:, 0, 1]) - (q[:, 1, 1] - q[:, 0, 1]) * (q[:, 2, 0] - q[:, 0, 0]); q[ar < 0] = q[ar < 0][:, ::-1]
                p = o + q[..., :1] * ux + q[..., 1:] * uy; self.tris(p, mat, col, None, None if uv is None else uv(q))
            if fondo:
                for k, a in enumerate(an):
                    if k == 0 and not exterior: continue
                    a = np.array(a); s = np.sum(a[:, 0] * np.roll(a[:, 1], -1) - np.roll(a[:, 0], -1) * a[:, 1])
                    if (s > 0) != (k == 0): a = a[::-1]
                    for i in range(len(a)):
                        p0 = o + a[i][0] * ux + a[i][1] * uy; p1 = o + a[(i + 1) % len(a)][0] * ux + a[(i + 1) % len(a)][1] * uy
                        self.quad(p1, p0, p0 - n * fondo, p1 - n * fondo, mat_f or mat, col if col_f is None else col_f)

    def une(self, m, R=None, t=(0, 0, 0), tinte=None):
        """Añade otra malla girada (R 3x3) y movida"""
        R = np.eye(3) if R is None else R; det = np.linalg.det(R); Ri = np.linalg.inv(R).T
        for p, n, u, c, (mat, k) in zip(m.P, m.N, m.U, m.C, m.M):
            p2 = p @ R.T + np.asarray(t, float); n2 = n @ Ri.T; n2 = n2 / np.linalg.norm(n2, axis=2, keepdims=True); c2 = c if tinte is None else c * np.asarray(tinte)
            if det < 0: p2, n2, u, c2 = p2[:, ::-1], n2[:, ::-1], u[:, ::-1], c2[:, ::-1]
            self._pon(p2, n2, u, c2, mat)

    def n_tri(self): return sum(k for _, k in self.M)

    def junta(self):
        mats = sorted({m for m, _ in self.M}); idm = {m: i for i, m in enumerate(mats)}
        return np.concatenate(self.P), np.concatenate(self.N), np.concatenate(self.U), np.concatenate(self.C), np.concatenate([np.full(k, idm[m]) for m, k in self.M]), mats


def giro_y(a):
    """Gira alrededor de y: el eje z local pasa a mirar a (sin a, 0, cos a)"""
    c, s = math.cos(a), math.sin(a); return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])


def ojiva(w, arr, n=7, agudo=1.0, y0=0.0):
    """Contorno (antihorario) de un hueco apuntado de ancho w centrado en 0, arranque del arco a "arr"; agudo 1 = equilátero"""
    r = w * (.5 + .5 * agudo); cx = r - w / 2; h = math.sqrt(max(1e-9, r * r - cx * cx)); a = math.asin(h / r)
    der = [(-cx + r * math.cos(t), arr + r * math.sin(t)) for t in np.linspace(0, a, n)]
    return [(-w / 2, y0), (w / 2, y0)] + der + [(-x, y) for x, y in der[::-1][1:]]


def medio_punto(w, arr, n=12, y0=0.0):
    return [(-w / 2, y0), (w / 2, y0)] + [(w / 2 * math.cos(t), arr + w / 2 * math.sin(t)) for t in np.linspace(0, math.pi, n)]


def alto_ojiva(w, agudo=1.0):
    r = w * (.5 + .5 * agudo); return math.sqrt(r * r - (r - w / 2) ** 2)


def mueve(ps, dx=0, dy=0, k=1.0): return [(x * k + dx, y * k + dy) for x, y in ps]


def subdivide(p, n, u, c, m, lado, tope=12):
    """Parte los triángulos con algún lado más largo que "lado" (para que la luz por vértice tenga detalle)"""
    lado = np.broadcast_to(np.asarray(lado, float), (len(p),)).copy()
    for _ in range(tope):
        e = np.linalg.norm(p - np.roll(p, -1, 1), axis=2); k = e.argmax(1); mal = e.max(1) > lado
        if not mal.any(): break
        i = np.nonzero(mal)[0]; k = k[i]; a, b, d = k, (k + 1) % 3, (k + 2) % 3
        def parte(q):
            A, B, D = q[i, a], q[i, b], q[i, d]; Mx = (A + B) / 2; return np.concatenate([q[~mal], np.stack([A, Mx, D], 1), np.stack([Mx, B, D], 1)])
        p, n, u, c = parte(p), parte(n), parte(u), parte(c); m = np.concatenate([m[~mal], m[i], m[i]]); lado = np.concatenate([lado[~mal], lado[i], lado[i]])
    n = n / np.maximum(np.linalg.norm(n, axis=2, keepdims=True), 1e-9)
    return p, n, u, c, m
