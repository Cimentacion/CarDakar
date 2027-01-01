"""Más sitios donde buscar, y más bestias: un carguero varado, un pozo ardiendo, un parque de atracciones, un coloso, un cohete, una ballena, un radiotelescopio, un tren descarrilado y un desguace.
Hueco de botín: 0 pequeño, 1 grande, 2 premio (donde cuesta llegar), 3 bidón con gasolina"""
import numpy as np
from kit import K, giro, B, CAPA, ESC
from casas import cuarto, viga, poste, tinte, dos_aguas, escombros, palmera
pi = np.pi


# ------------------------------------------------------------------ ayudas

def tela(k, G, capa, tin=B, dos=False, inv=False, dentro=None, **q):
    """Una superficie de rejilla G[filas][columnas][3], con las normales suaves. dentro = color de la otra cara"""
    G = np.asarray(G, float); nf, nc = G.shape[:2]; du = np.gradient(G, axis=1); dv = np.gradient(G, axis=0); n = np.cross(du, dv); n /= np.maximum(np.linalg.norm(n, axis=2, keepdims=True), 1e-9); n = -n if inv else n
    lu = np.concatenate([np.zeros((nf, 1)), np.cumsum(np.linalg.norm(np.diff(G, axis=1), axis=2), 1)], 1); lv = np.concatenate([np.zeros((1, nc)), np.cumsum(np.linalg.norm(np.diff(G, axis=0), axis=2), 0)], 0); e = ESC[capa]
    i = np.arange(nf * nc).reshape(nf, nc); a, b, c, d = i[:-1, :-1].ravel(), i[:-1, 1:].ravel(), i[1:, :-1].ravel(), i[1:, 1:].ravel(); t = np.concatenate([np.stack([a, b, d], 1), np.stack([a, d, c], 1)]); P = G.reshape(-1, 3)
    ar = np.linalg.norm(np.cross(P[t[:, 1]] - P[t[:, 0]], P[t[:, 2]] - P[t[:, 0]]), axis=1); t = t[ar > 1e-7]; uv = np.stack([lu.ravel() / e, -lv.ravel() / e], 1)
    c0 = np.asarray(tin, float); c0 = c0.reshape(-1, 3) if c0.ndim == 3 else c0
    k.pon(P, n.reshape(-1, 3), uv, t, capa, c0, **q)
    if dos: k.pon(P, -n.reshape(-1, 3), uv, t, capa, dentro if dentro is not None else c0, **q)


def esculpe(k, f, lo, hi, res, capa, tin=B, tris=2600, cajas=1.0, **q):
    """Una piedra esculpida: f(p) = distancia. Se pinta por la cara que más mira a cada eje; con cajas > 0 pone también los choques"""
    from skimage.measure import marching_cubes
    import fast_simplification as fs
    lo, hi = np.array(lo, float), np.array(hi, float); n = np.ceil((hi - lo) / res).astype(int) + 1; g = [lo[i] + np.arange(n[i]) * res for i in range(3)]; X = np.stack(np.meshgrid(*g, indexing="ij"), -1); D = f(X.reshape(-1, 3)).reshape(n)
    V, F, _, _ = marching_cubes(D, 0.0, spacing=(res,) * 3); V += lo; r = 1 - min(0.98, tris / len(F))
    if r > 0.02: V, F = fs.simplify(V.astype(np.float32), F.astype(np.int64), r)
    V = V.astype(float); e = res * 0.6; N = np.stack([f(V + np.eye(3)[i] * e) - f(V - np.eye(3)[i] * e) for i in range(3)], 1); N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
    fn = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]); fn *= np.sign((fn * N[F].mean(1)).sum(1))[:, None]; ej = np.abs(fn / np.array([1, 1.15, 1])).argmax(1); s = ESC[capa]
    for a, (iu, iv) in enumerate(((2, 1), (0, 2), (0, 1))):
        m = ej == a
        if not m.any(): continue
        u, t = np.unique(F[m], return_inverse=True); k.pon(V[u], N[u], np.stack([V[u][:, iu], -V[u][:, iv]], 1) / s, t.reshape(-1, 3), capa, tin, **q)
    if cajas:
        p = cajas; xs = np.arange(lo[0] + p / 2, hi[0], p); zs = np.arange(lo[2] + p / 2, hi[2], p); ys = np.arange(max(lo[1], -0.2), hi[1] + 0.25, 0.25)
        for z in zs:
            abierto = None
            for x in list(xs) + [None]:
                iv = None
                if x is not None:
                    d = f(np.stack([np.full_like(ys, x), ys, np.full_like(ys, z)], 1)) < 0.05
                    if d.any(): iv = (ys[d][0], ys[d][-1] + 0.12)
                if abierto and (iv is None or abs(iv[0] - abierto[2]) > 0.45 or abs(iv[1] - abierto[3]) > 0.45 or False):
                    k.choque((abierto[0] + abierto[1]) / 2, abierto[2], z, abierto[1] - abierto[0], abierto[3] - abierto[2], p); abierto = None
                if iv: abierto = [x - p / 2, x + p / 2, *iv] if not abierto else [abierto[0], x + p / 2, min(abierto[2], iv[0]), max(abierto[3], iv[1])]


def u_(a, b, k): h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1); return b * (1 - h) + a * h - k * h * (1 - h)
def elip(p, c, r): q = (p - np.array(c)) / np.array(r); l = np.linalg.norm(q, axis=1); return (l - 1) * min(r) if np.ptp(r) < 1e-6 else l * (l - 1) / np.maximum(np.linalg.norm(q / np.array(r), axis=1), 1e-9)
def caps(p, a, b, r0, r1): a, b = np.array(a, float), np.array(b, float); ab = b - a; h = np.clip((p - a) @ ab / (ab @ ab), 0, 1); return np.linalg.norm(p - a - h[:, None] * ab, axis=1) - (r0 + (r1 - r0) * h)
def cubo(p, c, h, r=0.0, g=0.0):
    q = p - np.array(c)
    if g: co, se = np.cos(g), np.sin(g); q = np.stack([q[:, 0] * co - q[:, 2] * se, q[:, 1], q[:, 0] * se + q[:, 2] * co], 1)
    q = np.abs(q) - (np.array(h) - r); return np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(1), 0) - r


def tramo(k, x, z, y0, y1, an=1.0, a=0.0, capa="metal", tin=(0.42, 0.42, 0.42), baranda=(True, True), h=0.24, fondo=0.27, macizo=False):
    """Tramo de escalera desde (x, z) subiendo hacia +z de su giro. Devuelve lo que avanza"""
    n = max(1, int(np.ceil((y1 - y0) / h))); s = (y1 - y0) / n; L_ = n * fondo
    with k.en(x, 0, z, a):
        for i in range(n):
            y = y0 + (i + 1) * s
            if macizo: k.caja(0, max(0, y0) if y0 > 0.3 else 0, (i + 0.5) * fondo, an, y - (max(0, y0) if y0 > 0.3 else 0), fondo + 0.01, capa, tin, sol=False, paso=2, caras="xXYz")
            else: k.caja(0, y - 0.05, (i + 0.5) * fondo, an, 0.05, fondo + 0.02, capa, tin, sol=False, paso=3)
            k.choque(0, y - 0.25, (i + 0.5) * fondo, an, 0.25, fondo + 0.04)
        for sg, b in zip((-1, 1), baranda):
            if not macizo: viga(k, (sg * an / 2, y0 + 0.02, 0), (sg * an / 2, y1 - 0.06, L_), 0.09, capa, tin)
            if b:
                viga(k, (sg * an / 2, y0 + 0.95, 0), (sg * an / 2, y1 + 0.90, L_), 0.045, "metal", tin)
                for t in np.linspace(0.04, 0.98, max(2, int(L_ / 1.1) + 1)): k.cil((sg * an / 2, y0 + (y1 - y0) * t, L_ * t), (sg * an / 2, y0 + (y1 - y0) * t + 0.92, L_ * t), 0.018, n=4, tin=tin, tapas=(False, False))
    return L_


def zigzag(k, x, z, y0, pisos, alto=3.0, an=0.95, capa="metal", tin=(0.45, 0.43, 0.40)):
    """Escalera de torre: ida por un carril y vuelta por el otro. Ocupa 2*an de ancho; sale siempre por z−"""
    n = int(np.ceil(alto / 2 / 0.25)); L_ = n * 0.27
    for i in range(pisos):
        y = y0 + i * alto; tramo(k, x - an / 2, z, y, y + alto / 2, an - 0.04, 0, capa, tin, (True, False), h=alto / 2 / n + 1e-6)
        k.losa(x - an, z + L_, x + an, z + L_ + 1.0, y + alto / 2, 0.08, capa, tin); tramo(k, x + an / 2, z + L_, y + alto / 2, y + alto, an - 0.04, pi, capa, tin, (True, False), h=alto / 2 / n + 1e-6)
        k.losa(x - an, z - 1.0, x + an, z, y + alto, 0.08, capa, tin)
        for a, b in (((x - an, z + L_ + 1.0), (x + an, z + L_ + 1.0)),): valla(k, a, b, y + alto / 2, tin)
    return L_


def suelo(k, rx, rz, y, capa, tin, cx=0.0, cz=0.0, n=40, sem=0.0):
    """Suelo pisado de bordes irregulares, que se hunde en la arena"""
    f = np.linspace(0, 2 * pi, n + 1); bo = 1 + 0.05 * np.sin(f * 3 + sem) + 0.05 * np.sin(f * 7 + sem * 2) + 0.03 * np.sin(f * 13 + 1); sq = 1 / np.maximum(np.abs(np.cos(f)) ** 4 + np.abs(np.sin(f)) ** 4, 1e-6) ** 0.25          # entre círculo y cuadrado
    P, U = [], []; ra = [0.0, 0.25, 0.5, 0.72, 0.9, 1.0]
    for r in ra: P.append(np.stack([cx + np.sin(f) * r * rx * sq * bo, np.full(n + 1, y if r < 1 else y - 0.45), cz + np.cos(f) * r * rz * sq * bo], 1))
    P = np.array(P); i = np.arange(n); m = n + 1; T = np.concatenate([np.concatenate([np.stack([i + j * m, i + 1 + j * m, i + 1 + (j + 1) * m], 1), np.stack([i + j * m, i + 1 + (j + 1) * m, i + (j + 1) * m], 1)]) for j in range(len(ra) - 1)]); Q = P.reshape(-1, 3)
    co = np.tile(np.asarray(tin, float), (len(Q), 1)) * k.r.uniform(0.86, 1.08, (len(Q), 1)); k.pon(Q, np.tile([0, 1, 0], (len(Q), 1)), Q[:, [0, 2]] / ESC[capa], T, capa, co)


def valla(k, a, b, y, tin=(0.45, 0.43, 0.40), alto=1.0, sol=True):
    a, b = np.array(a, float), np.array(b, float); l = np.hypot(*(b - a)); n = max(1, int(round(l / 1.3)))
    for i in range(n + 1): p = a + (b - a) * i / n; k.cil((p[0], y, p[1]), (p[0], y + alto, p[1]), 0.022, n=5, tin=tin, tapas=(False, False))
    for h in (0.5, 1.0): k.cil((a[0], y + alto * h, a[1]), (b[0], y + alto * h, b[1]), 0.02, n=5, tin=tin, tapas=(False, False))
    if sol:
        with k.en((a[0] + b[0]) / 2, 0, (a[1] + b[1]) / 2, np.arctan2(-(b - a)[1], (b - a)[0])): k.choque(0, y, 0, l, alto, 0.06)


def carcasa(k, x, z, y=0.0, a=0.0, tin=(0.7, 0.3, 0.2), L_=3.9, alto=1.0, sol=True):
    """Un coche en los huesos: chapa, huecos negros en las ventanillas y sin ruedas. alto < 1 = aplastado"""
    r = k.r; capa = "oxido" if r.random() < 0.45 else "metal"; w = 0.80
    pf = np.array([(-1, .30), (-1, .72), (-.93, .80), (-.52, .84), (-.30, 1.26), (.18, 1.28), (.44, .86), (.93, .74), (1, .60), (1, .30)]); pf[:, 0] *= L_ / 2; pf[:, 1] = pf[:, 1] * alto
    with k.en(x, y, z, a):
        an = np.array([w, w, w, w, w * .84, w * .84, w, w, w, w]); pt = lambda i, s: np.array([s * an[i], pf[i, 1] + (r.uniform(-.05, .05) if alto < 1 else 0), pf[i, 0]])
        P = [[pt(i, -1), pt(i, 1)] for i in range(len(pf))]
        for i in range(len(pf) - 1):
            v = i in (3, 5); k.rect(P[i][0], P[i][1] - P[i][0], P[i + 1][0] - P[i][0], "goma" if v else capa, (0.25, 0.27, 0.3) if v else tin, paso=1.4, dos=True)
        for s in (-1, 1):
            b = [np.array([s * w, .30 * alto, pf[j, 0]]) for j in (0, 9)]; c = [P[j][(s + 1) // 2] for j in range(len(pf))]
            for q in ([b[0], b[1], c[8], c[7], c[6], c[3], c[2], c[1]],): m = np.mean(q, 0); k.pon([m] + q, np.tile([s, 0, 0], (len(q) + 1, 1)), [[p[2] / 1.7, -p[1] / 1.7] for p in [m] + q], [(0, i + 1, (i + 1) % len(q) + 1) for i in range(len(q))], capa, tin)
            q = [c[3], c[4], c[5], c[6]]; k.pon(q, np.tile([s, 0.2, 0], (4, 1)), [[p[2] / 1.7, -p[1] / 1.7] for p in q], [(0, 1, 2), (0, 2, 3)], "goma", (0.22, 0.24, 0.27))
            for zz in (-.62, .60): k.cil((s * w * .80, .34 * alto, zz * L_ / 2), (s * w * 1.015, .34 * alto, zz * L_ / 2), .30 * max(.6, alto), n=11, capa="goma", tin=(0.12, 0.12, 0.13))
        if sol: k.choque(0, 0, 0, w * 2.05, 1.26 * alto, L_)
    return 1.26 * alto


def mov(k, nom, x, y, z): k.serv.append([nom, *k.w([x, y, z]), k.yaw()])


# ------------------------------------------------------------------ el carguero varado

def barco():
    k = K(41); az, ro, bl = tinte("2f4a63"), tinte("8a3322"), (1.05, 1.02, 0.94)
    H = 6.0
    def medio(x, y):          # medio ancho del casco a lo largo (x) y alto (y)
        w = np.where(x < -17, 5.2 * np.sqrt(np.clip(1 - ((-17 - x) / 7.6) ** 2, 0, 1)), np.where(x > 7, 5.2 * np.clip(1 - np.abs((x - 7) / (12.5 + 0.35 * y)) ** 2.0, 0, 1), 5.2)); return np.maximum(w * (0.80 + 0.20 * np.clip(y / 3.0, 0, 1) ** 0.6), 0.02)
    eje = lambda x, y: x if x <= 7 else 7 + (x - 7) / 14.3 * (12.5 + 0.35 * y)          # la roda va inclinada: las columnas también
    ys = np.array([-0.5, 0.4, 1.3, 2.2, 2.21, 3.0, 3.9, 4.8, 5.5, H, H + 0.55, H + 0.56, H + 0.9])
    def trozo(xs, giro_, ox, oz, cierra):
        xs = np.unique(np.concatenate([xs, (xs[1:] + xs[:-1]) / 2]))
        with k.en(ox, 0, oz, giro_):
            for s in (-1, 1):
                G = np.array([[(eje(x, y), y, s * medio(np.array(eje(x, y)), np.array(y))) for x in xs] for y in ys]); t = np.zeros(G.shape); t[:4] = ro; t[4:11] = az; t[11:] = bl; t *= 0.80 + 0.34 * k.r.random((len(ys), len(xs), 1))
                ch = np.clip(np.cumsum(k.r.random((len(ys), len(xs)))[::-1] ** 5, 0)[::-1] * 0.55, 0, 1) * (0.25 + 0.75 * (k.r.random((1, len(xs))) > 0.45)); t = t * (1 - ch[..., None]) + np.array([0.50, 0.25, 0.14]) * ch[..., None]          # chorretones de óxido
                tela(k, G, "metal", t, dos=True, inv=s > 0 if False else False, dentro=(0.42, 0.33, 0.28)) if s > 0 else tela(k, G[:, ::-1], "metal", t[:, ::-1], dos=True, dentro=(0.42, 0.33, 0.28))
                for x0, x1 in zip(xs[:-1], xs[1:]):
                    a0, a1 = eje(x0, 4.0), eje(x1, 4.0); z0, z1 = s * float(medio(np.array(a0), np.array(4.0))), s * float(medio(np.array(a1), np.array(4.0))); l = np.hypot(a1 - a0, z1 - z0)
                    with k.en((a0 + a1) / 2, 0, (z0 + z1) / 2, np.arctan2(-(z1 - z0), a1 - a0)): k.choque(0, 0, 0, l + 0.1, H + 0.9, 0.22)
                for x in xs[2:-2:2]:          # cuadernas por dentro
                    x = min(x, 14); w = [float(medio(np.array(x), np.array(y))) - 0.22 for y in (0.0, 2.4, H)]
                    if -21 < x < 13: viga(k, (x, 0, s * w[0]), (x, 2.4, s * w[1]), 0.16, "oxido"); viga(k, (x, 2.4, s * w[1]), (x, H, s * w[2]), 0.16, "oxido")
                for x in np.arange(xs[0] + 3.4, min(xs[-1] - 2, 12), 2.1):          # ojos de buey y defensas de goma
                    w = float(medio(np.array(x), np.array(4.6))); k.cil((x, 4.6, s * (w - 0.05)), (x, 4.6, s * (w + 0.05)), 0.27, n=12, tin=(0.75, 0.62, 0.35)); k.cil((x, 4.6, s * (w - 0.05)), (x, 4.6, s * (w + 0.07)), 0.20, n=12, capa="cristal", tin=(0.3, 0.34, 0.36), brillo=1.0)
                for x in np.arange(xs[0] + 4.4, min(xs[-1] - 3, 11), 6.3): w = float(medio(np.array(x), np.array(5.0))); k.aro((x, 4.2, s * (w + 0.18)), (0, 0, 1), 0.42, 0.15, 14, 7); k.cil((x, 4.6, s * (w + 0.16)), (x, H + 0.9, s * w), 0.02, n=4, capa="goma")
            for x in cierra:          # donde se partió: chapa rota
                w = float(medio(np.array(x), np.array(3.0)))
                for i in range(9):
                    zz = -w + 2 * w * i / 8; k.chapa((x, H - k.r.uniform(0.5, 1.9), zz - 0.5), (x, H - k.r.uniform(0.5, 1.9), zz + 0.5), (x, H + 0.02, zz + 0.6), (x, H + 0.02, zz - 0.6), "chapa_ox", (0.8, 0.7, 0.65))
    popa = np.array([-24.6, -24.3, -23.6, -22.4, -20.5, -18, -15, -12, -9, -6, -3, 0]); proa = np.array([0, 3, 6, 8.5, 11, 13.5, 15.8, 17.6, 19.0, 20.3, 21.3])
    trozo(popa, 0.0, 1.0, -4.0, (0,)); trozo(proa, -0.13, 4.6, -4.4, (0,))
    with k.en(1.0, 0, -4.0):
        # cubierta de popa, con la escotilla por donde sube la escalera
        t = (0.62, 0.42, 0.34)
        for x0, z0, x1, z1 in ((-23.6, -3.6, -12, 3.6), (-12, -5.05, -9.6, 5.05), (-9.6, -5.05, -3.4, -0.6), (-9.6, 2.9, -3.4, 5.05), (-3.4, -5.05, 0, 5.05), (-20.5, 3.6, -12, 4.95), (-20.5, -4.95, -12, -3.6)): k.losa(x0, z0, x1, z1, H, 0.12, "chapa", t, paso=1.6)
        tramo(k, -9.4, 1.15, 0.0, H, 1.3, pi / 2, h=0.25, fondo=0.245); valla(k, (-9.6, -0.6), (-3.4, -0.6), H); valla(k, (-9.6, 2.9), (-3.4, 2.9), H); valla(k, (-9.6, -0.6), (-9.6, 2.9), H)
        # puente de mando: tres alturas en blanco
        with k.en(-16.0, H, 0):
            cuarto(k, -4.0, -3.6, 4.0, 3.6, 2.7, 0.14, "metal", "metal", bl, (0.80, 0.84, 0.76), d=[(2.9, 3.9, 0.0, 2.05)], f=[(1.0, 1.7, 1.1, 1.8), (3.6, 4.3, 1.1, 1.8), (6.2, 6.9, 1.1, 1.8)], t=[(1.0, 1.7, 1.1, 1.8), (6.2, 6.9, 1.1, 1.8)]); k.losa(-4.6, -4.4, 4.9, 4.4, 2.82, 0.14, "metal", (0.75, 0.42, 0.34), paso=1.6)
            k.cama(-3.2, -2.3, 0, (0.3, 0.4, 0.55), 0.8); k.cama(-1.8, -2.3, 0, (0.55, 0.4, 0.3), 0.8); k.mesa(1.6, -2.8, 1.6, 0.76, 0.7, botin=1); k.estante(-2.4, 3.2, 1.8, 1.9, 0.4, 4, pi, botin=1); k.silla(1.4, -1.9, 3.0, tirada=True); k.lampara(0, 2.3, 0, 1.4, "tubo"); k.papel("mapa", 0.8, 1.6, 2.9, 1.5, -3.44)
            tramo(k, 5.6, 4.0, 0.0, 2.82, 0.95, pi, h=0.24); k.losa(4.9, -0.4, 6.1, 0.85, 2.82, 0.1, "metal", (0.75, 0.42, 0.34)); valla(k, (6.1, -0.4), (6.1, 0.85), 2.82, bl); valla(k, (4.9, -0.4), (6.1, -0.4), 2.82, bl)
            with k.en(-0.4, 2.82, 0):
                cuarto(k, -3.2, -3.2, 3.0, 3.2, 2.5, 0.12, "metal", "metal", bl, (0.75, 0.80, 0.72), d=[(0.5, 1.4, 0.95, 2.1), (2.6, 3.6, 0.0, 2.05), (4.6, 5.7, 0.95, 2.1)], f=[(0.6, 5.6, 0.95, 2.1)], t=[(0.6, 5.6, 0.95, 2.1)]); k.losa(-3.9, -4.0, 3.8, 4.0, 2.62, 0.14, "metal", (0.75, 0.42, 0.34), paso=1.6)
                for z in (3.14, -3.14):
                    with k.en(-2.6 if z > 0 else 2.4, 0.95, z, 0 if z > 0 else pi): k.ventana(5.0, 1.15, 5, 1, (0.5, 0.5, 0.48), roto=True)
                for z in (-3.6, 3.6): valla(k, (-3.9, z + 0.7 * np.sign(z)), (3.8, z + 0.7 * np.sign(z)), 0.0, bl)
                k.caja(1.9, 0, -1.2, 0.7, 1.0, 2.6, "metal", (0.35, 0.42, 0.40)); k.papel("panel", 1.0, 0.45, 1.54, 0.78, -1.0, -pi / 2, emite=0.35); k.papel("teclado", 0.9, 0.3, 1.54, 0.4, -1.0, -pi / 2)
                for i in range(8): a = i * pi / 4; k.cil((1.45, 1.25, 1.2), (1.45, 1.25 + 0.42 * np.sin(a), 1.2 + 0.42 * np.cos(a)), 0.02, n=5, capa="madera", tin=(1.2, 0.8, 0.5))
                k.aro((1.45, 1.25, 1.2), (1, 0, 0), 0.36, 0.03, 16, 6, "madera", (1.2, 0.8, 0.5)); k.cil((1.45, 0, 1.2), (1.45, 1.25, 1.2), 0.09, n=8, tin=(0.7, 0.55, 0.25)); k.mete(1.9, 1.0, -2.1, 2); k.mete(-2.4, 0, -2.2, 1); k.lampara(0, 2.1, 0, 1.5, "tubo")
                k.cil((-1.8, 2.62, 0), (-1.8, 6.0, 0), 1.05, 0.95, 18, "metal", tinte("c9a23a")); k.cil((-1.8, 5.0, 0), (-1.8, 5.7, 0), 1.06, n=18, tin=(0.12, 0.12, 0.12)); poste(k, 1.6, 0, 7.4, 0.07, tin=bl); k.cil((1.6, 6.2, -1.4), (1.6, 6.2, 1.4), 0.04, n=5, tin=bl); k.caja(1.6, 5.0, 0, 0.12, 0.18, 2.2, "metal", bl, a=0.6, sol=False)
        # bodega: contenedores y cajas
        for x, z, c, a in ((-18.6, -2.2, "7a3b26", 0.0), (-14.4, 2.6, "3f6a55", 0.06), (-2.6, -3.4, "b07a28", 0.0)): k.caja(x, 0, z, 5.0 if x < -10 else 4.4, 2.4, 2.2, "chapa", tinte(c), a=a, paso=1.8)
        k.caja(-14.2, 2.4, 2.5, 4.8, 2.3, 2.1, "chapa", tinte("4a5f7c"), a=-0.12, paso=1.8)
        for x, z, l in ((-12.0, -3.6, 0.9), (-11.2, -3.3, 0.7), (-11.7, -2.6, 0.6), (-6.0, 4.0, 0.9)): k.cajon(x, z, 0, l, k.r.uniform(-0.3, 0.3))
        k.mete(-12.0, 0.73, -3.6); k.mete(-6.0, 0.73, 4.0); k.mete(-10.2, 0.05, -3.4, 1); k.mete(-20.2, 0.05, 1.6, 3); k.barril(-19.4, 2.4); k.barril(-20.0, 0.6, capa="oxido", tin=B); k.mete(-15.6, 0.05, -0.2, 1)
        for x in (-18, -12, -5): k.luces.append([*k.w([x, 5.2, 0]), 1.3]); k.lampara(x, 5.4, 0, 0.5, "tubo")
        # cabrestantes y tapa de escotilla en cubierta
        k.caja(-1.6, H, -2.6, 1.8, 0.7, 1.4, "metal", (0.6, 0.5, 0.2)); k.cil((-1.6, H + 0.7, -3.2), (-1.6, H + 0.7, -2.0), 0.4, n=12, capa="oxido"); k.mete(-1.4, H, 3.6, 1); viga(k, (-11.0, H, 4.2), (-11.0, H + 4.6, 4.2), 0.3, "metal", (0.75, 0.6, 0.25)); viga(k, (-11.0, H + 4.4, 4.2), (-4.6, H + 6.6, 1.0), 0.22, "metal", (0.75, 0.6, 0.25)); k.cil((-4.7, H + 6.5, 1.1), (-4.7, H + 2.2, 1.1), 0.02, n=4); k.choque(-11.0, H, 4.2, 0.4, 4, 0.4)
        # la hélice y el timón, al aire
        for i in range(4): a = i * pi / 2 + 0.4; k.bola((-24.9, 1.5 + 0.75 * np.sin(a), 0.75 * np.cos(a)), (0.09, 0.62 if abs(np.sin(a)) > 0.7 else 0.36, 0.36 if abs(np.sin(a)) > 0.7 else 0.62), "metal", (0.95, 0.70, 0.30), n=9, m=6, brillo=0.5)
        k.cil((-25.1, 1.5, 0), (-23.6, 1.5, 0), 0.2, n=9, tin=(0.8, 0.6, 0.3)); k.caja(-26.0, 0.0, 0, 1.3, 3.4, 0.18, "metal", ro)
    with k.en(4.6, 0, -4.4, -0.13):          # la proa, algo girada
        k.losa(0.0, -4.7, 9.0, 4.7, H, 0.12, "chapa", (0.62, 0.42, 0.34), paso=1.6); k.losa(9.0, -3.9, 13.5, 3.9, H, 0.12, "chapa", (0.62, 0.42, 0.34), paso=1.6); k.losa(13.5, -2.4, 17.2, 2.4, H, 0.12, "chapa", (0.62, 0.42, 0.34), paso=1.6)
        k.cajon(8.5, -2.6, 0, 1.0, 0.2); k.mete(8.5, 0.81, -2.6); k.mete(6.4, 0.05, 2.6, 1); k.mete(15.4, 0.05, 0.4, 1); k.luces.append([*k.w([8, 4.6, 0]), 1.2]); k.pale(10.6, 1.4, 0, 0.4); k.cajon(10.6, 1.4, 0.14, 0.7, 0.2); k.mete(10.6, 0.71, 1.4)
        for sg in (-1, 1): k.caja(14.0, H, sg * 1.2, 0.5, 0.45, 0.5, "metal", (0.3, 0.28, 0.26)); k.cil((14.4, H + 0.2, sg * 1.2), (18.2, H + 0.3, sg * 1.35), 0.09, n=6, capa="oxido")
        poste(k, 17.4, 0, H + 3.2, 0.06, tin=bl)
        for sg in (-1, 1): k.cil((17.0, 4.6, sg * 1.5), (17.1, 2.2, sg * 2.1), 0.09, n=6, capa="oxido"); viga(k, (16.4, 2.0, sg * 2.2), (17.9, 2.0, sg * 1.9), 0.16, "oxido"); viga(k, (17.1, 3.1, sg * 1.95), (17.1, 1.9, sg * 2.15), 0.16, "oxido")
    # tablones para pasar de una cubierta a la otra
    with k.en(3.2, H, -4.2, 0.0): k.losa(-2.6, -0.55, 2.8, 0.05, 0.06, 0.06, "tabla", (0.9, 0.78, 0.62), paso=1.4)
    # bote, boyas y arena amontonada
    with k.en(9.5, 0, 7.4, 0.5):
        xs = np.linspace(-1, 1, 9); G = np.array([[(x * 2.4, 0.05 + 0.62 * t, s_ * 0.85 * np.sqrt(max(0, 1 - x * x)) * (0.45 + 0.55 * t)) for x in xs] for s_, t in ((-1, 1), (-1, 0.5), (-1, 0), (1, 0), (1, 0.5), (1, 1))]); tela(k, G, "tabla", (0.85, 0.45, 0.25), dos=True, dentro=(0.8, 0.7, 0.55)); k.choque(0, 0, 0, 4.6, 0.6, 1.5)
        for x in (-0.9, 0.5): k.caja(x, 0.42, 0, 0.3, 0.05, 1.4, "tabla", (0.9, 0.8, 0.6), sol=False)
        k.mete(1.2, 0.2, 0.0)
    for x, z in ((13.0, 5.6), (14.2, 6.9)): k.bola((x, 0.42, z), (0.55, 0.6, 0.55), "metal", (0.85, 0.35, 0.15), n=12, m=8); k.cil((x, 0.9, z), (x, 1.8, z), 0.04, n=5); k.choque(x, 0, z, 0.9, 0.9, 0.9)
    escombros(k, 1.6, 2.6, 4.0, 12, "oxido"); k.notas.append([*k.w([0, 0, 0]), 0.0]) if False else None
    return k


# ------------------------------------------------------------------ el pozo ardiendo

def petroleo():
    k = K(42); am, gr = tinte("c79a2a"), (0.55, 0.5, 0.46)
    suelo(k, 14.5, 12.5, 0.12, "cemento", (0.50, 0.43, 0.37), 0, -2.0, sem=1.0)
    def charco(x, z, r): n = 16; f = np.linspace(0, 2 * pi, n + 1)[:-1]; rr = r * (0.75 + 0.3 * np.sin(f * 3 + x) * np.cos(f * 2)); k.pon(np.vstack([[x, 0.155, z], np.stack([x + np.sin(f) * rr, np.full(n, 0.155), z + np.cos(f) * rr], 1)]), np.tile([0, 1, 0], (n + 1, 1)), np.zeros((n + 1, 2)) + 0.3, [(0, i + 1, (i + 1) % n + 1) for i in range(n)], "goma", (0.05, 0.05, 0.055), brillo=0.35)
    for x, z, r in ((6.2, -3.6, 3.4), (2.6, -1.0, 1.7), (9.2, 0.4, 1.9), (-1.6, 3.4, 1.4), (-7.6, 1.8, 1.8)): charco(x, z, r)
    # la torre, con dos plataformas y su escalera
    X, Z, b, t, H = -5.0, -4.0, 3.2, 0.9, 25.0
    esq = lambda y, sx, sz: (X + sx * (b + (t - b) * y / H), y, Z + sz * (b + (t - b) * y / H))
    for sx in (-1, 1):
        for sz in (-1, 1): viga(k, esq(0, sx, sz), esq(H, sx, sz), 0.24, "metal", am); q = esq(0, sx, sz); k.choque(q[0], 0, q[2], 0.5, 4, 0.5); k.caja(q[0], 0, q[2], 0.9, 0.35, 0.9, "hormigon")
    for i in range(8):
        y0, y1 = 3.0 + i * 2.75, 3.0 + (i + 1) * 2.75; y1 = min(y1, H)
        for (a, c) in (((-1, -1), (1, -1)), ((1, -1), (1, 1)), ((1, 1), (-1, 1)), ((-1, 1), (-1, -1))): viga(k, esq(y1, *a), esq(y1, *c), 0.10, "metal", am); viga(k, esq(y0, *a), esq(y1, *c), 0.07, "metal", am); viga(k, esq(y0, *c), esq(y1, *a), 0.07, "metal", am)
    n = zigzag(k, X - 4.4, Z - 1.5, 0.05, 4, 3.0, tin=(0.5, 0.42, 0.22)); Y = 12.05
    k.losa(X - 5.35, Z - 3.3, X + 2.6, Z - 2.5, Y, 0.1, "metal", (0.5, 0.42, 0.22)); k.losa(X - 2.6, Z - 2.5, X + 2.6, Z + 2.6, Y, 0.1, "chapa", (0.75, 0.62, 0.4), paso=1.6)
    for a, c in (((X - 2.6, Z + 2.6), (X + 2.6, Z + 2.6)), ((X + 2.6, Z + 2.6), (X + 2.6, Z - 3.3)), ((X - 2.6, Z + 2.6), (X - 2.6, Z - 2.5)), ((X + 2.6, Z - 3.3), (X - 3.4, Z - 3.3))): valla(k, a, c, Y, am)
    k.caja(X + 1.2, Y, Z + 1.4, 1.6, 1.9, 1.4, "metal", (0.35, 0.42, 0.38)); k.mete(X - 1.6, Y, Z + 1.6, 2); k.mete(X + 1.6, Y, Z - 1.6, 1); k.lampara(X, Y + 2.6, Z, 1.2)
    k.cil((X, 0, Z), (X, 24.0, Z), 0.12, n=8, capa="oxido"); k.caja(X, 5.4, Z, 0.9, 1.6, 0.6, "metal", am, sol=False); k.caja(X, 0.05, Z, 1.6, 0.8, 1.6, "metal", (0.3, 0.3, 0.3)); k.caja(X, H, Z, 1.8, 0.3, 1.8, "metal", am, sol=False)
    # el que arde
    k.cil((6.2, 0, -3.6), (6.2, 0.9, -3.6), 0.35, n=12, capa="oxido", sol=True); k.aro((6.2, 0.7, -3.6), (0, 1, 0), 0.55, 0.08, 14, 6, "metal", (0.6, 0.15, 0.1)); k.serv.append(["arde", *k.w([6.2, 0.9, -3.6]), 5.2])
    for i in range(7): a = i * 0.9 + 0.3; viga(k, (6.2 + np.sin(a) * 1.4, 0.05, -3.6 + np.cos(a) * 1.4), (6.2 + np.sin(a + 0.5) * 3.0, k.r.uniform(0.1, 1.3), -3.6 + np.cos(a + 0.5) * 3.0), 0.14, "metal", (0.12, 0.11, 0.11))
    k.mete(10.6, 0.06, -5.6, 3); k.mete(3.6, 0.06, -7.6, 3); k.mete(6.4, 0.06, 2.4, 1); k.barril(11.2, -4.6, tin=(0.7, 0.2, 0.12)); k.barril(10.9, -6.6, tin=(0.7, 0.2, 0.12)); k.barril(2.9, -8.2, tin=(0.7, 0.2, 0.12)); k.barril(4.4, -8.4, tumbado=True, a=0.5, capa="oxido", tin=B)
    # depósitos
    for x, z, r, h, c in ((-10.6, -13.6, 3.4, 4.6, (0.85, 0.84, 0.80)), (-2.6, -14.6, 3.4, 4.6, (0.78, 0.76, 0.70))):
        k.cil((x, 0, z), (x, h, z), r, n=28, capa="chapa", tin=c, partes=3); k.cil((x, h, z), (x, h + 0.7, z), r, 0.4, 28, "metal", c)
        for i in range(8): a = i * pi / 8; k.en(x, 0, z, a); k.choque(0, 0, 0, 2 * r * np.sin(pi / 16) * 1.05 * 2, h, 2 * r * np.cos(pi / 16)); k.__exit__()
        k.letrero("PELIGRO", 2.0, 0.5, x, 2.9, z + r + 0.06)
    k.tubo([(-7.4, 0.4, -12.4), (-6.0, 0.4, -10.0), (-6.0, 0.4, -7.4)], 0.13, 9, "oxido"); k.tubo([(0.2, 0.4, -13.0), (3.0, 0.4, -11.0), (6.2, 0.4, -8.0), (6.2, 0.4, -5.6)], 0.13, 9, "oxido")
    # balancines
    for x, z, a in ((-9.6, 6.4, 0.2), (9.6, 7.6, -0.3)):
        with k.en(x, 0, z, a):
            k.caja(0, 0, 0, 1.6, 0.35, 6.0, "hormigon"); 
            for sx in (-1, 1): viga(k, (sx * 0.62, 0.35, -0.9), (sx * 0.16, 4.3, 0), 0.16, "metal", ro_ := tinte("9a3a26")); viga(k, (sx * 0.62, 0.35, 0.9), (sx * 0.16, 4.3, 0), 0.16, "metal", ro_)
            k.caja(0, 0.35, -2.2, 1.2, 1.1, 1.3, "metal", (0.35, 0.36, 0.34)); k.cil((0, 0.3, 2.75), (0, 1.5, 2.75), 0.09, n=8, capa="oxido"); mov(k, "mov_balancin", 0, 4.4, 0); k.choque(0, 0, 0, 1.3, 2.2, 2.0)
    # caseta de los obreros
    with k.en(11.0, 0, -12.6, -0.5): cuarto(k, -3.2, -1.8, 3.2, 1.8, 2.5, 0.12, "chapa", "tabla", (0.75, 0.70, 0.55), (0.85, 0.75, 0.6), f=[(0.6, 1.9, 1.0, 1.8), (3.2, 4.2, 0.04, 2.05)]); k.losa(-3.5, -2.1, 3.5, 2.1, 2.62, 0.12, "chapa_ox"); k.banco(-1.2, -1.35, 2.6, botin=1); k.estante(2.4, -1.4, 1.3, 1.9, 0.4, 4, botin=1); k.mete(2.4, 0.05, 0.8, 1); k.lampara(0, 2.2, 0, 1.4, "tubo"); k.silla(0.6, 0.2, 1.0); k.papel("cartel1", 0.5, 1.0, -3.05, 1.5, 0.2, pi / 2)
    k.pila(12.4, 3.0, 3); k.pale(-12.4, 1.2, 0, 0.3); k.barril(-12.6, 1.1, 0.14); k.barril(-12.0, 1.4, 0.14, tin=(0.2, 0.35, 0.5)); k.barril(-1.2, 7.4); escombros(k, 6, -2, 7, 14, "oxido")
    return k


def mov_balancin():
    k = K(1); c = tinte("9a3a26")
    viga(k, (0, 0, -2.6), (0, 0, 2.3), 0.34, "metal", c); k.caja(0, -0.6, -2.7, 0.7, 1.1, 0.8, "metal", (0.32, 0.30, 0.28), sol=False)
    for i in range(6): a0, a1 = -0.85 + i * 0.28, -0.85 + (i + 1) * 0.28; viga(k, (0, np.sin(a0) * 1.25, 1.55 + np.cos(a0) * 1.25), (0, np.sin(a1) * 1.25, 1.55 + np.cos(a1) * 1.25), 0.36, "metal", c)
    k.cil((-0.4, 0, 0), (0.4, 0, 0), 0.14, n=9); k.cil((0, -0.9, 2.62), (0, -3.0, 2.72), 0.025, n=5); return k


# ------------------------------------------------------------------ el parque de atracciones

COLS = ["c8432f", "e0a63a", "3f8f93", "e9dcc0", "7a4b8a", "4f8a4a"]

def feria():
    k = K(43); bl = (1.05, 1.0, 0.92)
    suelo(k, 17.5, 14.0, 0.12, "cemento", (0.82, 0.74, 0.64), 0, -0.5, sem=2.0)
    # noria: dos caballetes, con escalera hasta el eje por uno de ellos
    with k.en(-6.0, 0, -8.0):
        for z in (-1.5, 1.5):
            for sx in (-1, 1): viga(k, (sx * 5.2, 0, z * 1.25), (0, 13.0, z), 0.34, "metal", tinte("e9dcc0")); k.choque(sx * 5.2, 0, z * 1.25, 0.7, 3, 0.7); k.caja(sx * 5.2, 0, z * 1.25, 1.1, 0.4, 1.1, "hormigon"); viga(k, (sx * 3.3, 4.7, z * 1.17), (-sx * 3.3 * 0.0, 4.7, z * 1.17), 0.16, "metal", tinte("e9dcc0"))
        mov(k, "mov_noria", 0, 13.0, 0)
        n = zigzag(k, 7.4, 0.2, 0.05, 4, 3.0, tin=(0.62, 0.52, 0.36)); Y = 12.05
        k.losa(1.0, -3.4, 8.35, -2.3, Y, 0.1, "tabla", (0.8, 0.7, 0.55)); k.losa(6.45, -2.3, 8.35, -0.8, Y, 0.1, "tabla", (0.8, 0.7, 0.55)); k.losa(-1.6, -3.4, 1.0, -2.3, Y, 0.1, "tabla", (0.8, 0.7, 0.55)); valla(k, (-1.6, -3.4), (8.35, -3.4), Y); valla(k, (-1.6, -2.3), (6.45, -2.3), Y); valla(k, (-1.6, -3.4), (-1.6, -2.3), Y); valla(k, (8.35, -3.4), (8.35, -0.8), Y)
        k.mete(-1.0, Y, -2.85, 2); k.mete(4.0, Y, -2.85, 0)
        for x in (1.4, 4.6): viga(k, (x, 0, -3.3), (x, Y, -3.3), 0.2, "metal", tinte("e9dcc0")); k.choque(x, 0, -3.3, 0.3, 3, 0.3)
        k.caja(-1.6, 0, 3.4, 2.0, 2.3, 1.8, "chapa", tinte("c8432f")); k.letrero("PELIGRO", 1.6, 0.4, -1.6, 2.0, 4.34)
        for i in range(3): k.caja(1.4 + i * 0.0, 0.0 + i * 0.22, 3.2 - i * 0.5, 2.6, 0.22, 0.5, "tabla", (0.8, 0.7, 0.6))
    # tiovivo de tazas
    with k.en(9.0, 0, -4.4):
        R = 5.0; k.cil((0, 0, 0), (0, 0.34, 0), R, n=28, capa="tabla", tin=(0.85, 0.72, 0.58)); k.choque(0, 0, 0, R * 1.42, 0.34, R * 1.42); k.choque(0, 0, 0, R * 1.9, 0.34, R * 0.75); k.choque(0, 0, 0, R * 0.75, 0.34, R * 1.9)
        k.cil((0, 0.34, 0), (0, 5.6, 0), 0.75, n=14, tin=tinte("e9dcc0"), sol=True)
        for i in range(12): a = i * pi / 6; b = (i + 1) * pi / 6; c = tinte(COLS[0] if i % 2 else COLS[3]); p = lambda q, r, y: (np.sin(q) * r, y, np.cos(q) * r); k.chapa(p(a, R + 0.4, 4.3), p(b, R + 0.4, 4.3), p(b, 0.2, 6.6), p(a, 0.2, 6.6), "lona", c); k.chapa(p(a, R + 0.4, 3.7), p(b, R + 0.4, 3.7), p(b, R + 0.4, 4.3), p(a, R + 0.4, 4.3), "lona", tinte(COLS[1] if i % 2 else COLS[2]))
        k.cil((0, 6.5, 0), (0, 7.4, 0), 0.06, n=6); k.bola((0, 7.5, 0), 0.22, tin=tinte(COLS[1]))
        for i in range(6):
            a = i * pi / 3 + 0.2; x, z = np.sin(a) * 3.2, np.cos(a) * 3.2; c = tinte(COLS[i % 6]); k.cil((x, 0.36, z), (x, 1.15, z), 0.62, 0.95, 16, "metal", c, tapas=(True, False)); k.cil((x, 0.42, z), (x, 1.15, z), 0.60, 0.91, 16, "metal", (0.9, 0.86, 0.8), tapas=(True, False)); k.pon(*_anillo((x, 1.15, z), 0.91, 0.95, 16), "metal", (0.9, 0.86, 0.8))
            k.aro((x + np.sin(a) * 1.05, 0.78, z + np.cos(a) * 1.05), (np.cos(a), 0, -np.sin(a)), 0.24, 0.05, 12, 6, "metal", c); k.choque(x, 0.3, z, 1.5, 0.85, 1.5); k.cil((np.sin(a + 0.52) * 4.4, 0.34, np.cos(a + 0.52) * 4.4), (np.sin(a + 0.52) * 4.4, 4.3, np.cos(a + 0.52) * 4.4), 0.06, n=7, tin=tinte(COLS[1]))
        k.mete(1.2, 0.36, -1.0, 1); k.mete(-3.9, 0.36, 1.2, 0); k.lampara(0, 3.9, 1.6, 1.0)
    # montaña rusa: un trozo en pie por el que se puede subir andando
    with k.en(-15.0, 0, 3.0, 0.0):
        P = [(0, 0.3), (3, 1.0), (6, 2.6), (9, 4.6), (12, 6.4), (15, 7.4), (18, 7.6)]; ma = (0.95, 0.80, 0.62)
        for (x0, y0), (x1, y1) in zip(P[:-1], P[1:]):
            m = max(1, int(np.ceil((y1 - y0) / 0.22))); 
            for z in (-0.55, 0.55): viga(k, (x0, y0 + 0.12, z), (x1, y1 + 0.12, z), 0.09, "metal", tinte("c8432f"))
            for j in range(6): t = (j + 0.5) / 6; k.caja(x0 + 3 * t, y0 + (y1 - y0) * t - 0.04, 0, 0.30, 0.07, 1.6, "tabla", ma, sol=False, paso=3)
            for j in range(m): t = (j + 0.5) / m; ya = y0 + (y1 - y0) * (j + 1) / m; k.choque(x0 + 3 * t, ya - 0.3, 0, 3.0 / m + 0.03, 0.3, 1.7)
        for x, y in P:
            for z in (-0.8, 0.8): viga(k, (x, 0, z * (1 + 0.12 * y)), (x, y, z), 0.15, "madera", ma); k.choque(x, 0, z * (1 + 0.12 * y), 0.25, 2.2, 0.25)
            for h in np.arange(1.6, y, 1.9): f = 1 + 0.12 * (y - h); viga(k, (x, h, -0.8 * f), (x, h, 0.8 * f), 0.10, "madera", ma); viga(k, (x, max(0, h - 1.6), -0.8 * f), (x, h, 0.8 * f), 0.07, "madera", ma)
        # el vagón, parado arriba del todo y con el morro fuera
        with k.en(16.4, 7.55, 0): k.caja(0, 0.15, 0, 2.3, 0.12, 1.2, "metal", tinte("e0a63a")); k.caja(0, 0.27, 0.56, 2.3, 0.55, 0.08, "metal", tinte("e0a63a")); k.caja(0, 0.27, -0.56, 2.3, 0.55, 0.08, "metal", tinte("e0a63a")); k.caja(1.1, 0.27, 0, 0.08, 0.7, 1.2, "metal", tinte("c8432f")); k.caja(-0.3, 0.27, 0, 0.35, 0.35, 1.0, "lona", (0.6, 0.2, 0.15)); k.mete(0.5, 0.27, 0, 2)
        for x0, x1 in ((18.0, 19.6),):          # vías retorcidas al vacío
            for z in (-0.55, 0.55): k.tubo([(18, 7.72, z), (18.9, 7.6, z * 1.1), (19.6, 7.0, z * 1.3), (19.9, 6.2, z * 1.6)], 0.05, 6, tin=tinte("c8432f"))
    # casetas de tiro y taquilla
    for x, z, a, c, kk in ((2.6, 7.6, pi, "3f8f93", 1), (8.4, 7.8, pi + 0.05, "7a4b8a", 0)):
        with k.en(x, 0, z, a):
            cuarto(k, -2.3, -1.5, 2.3, 1.5, 2.6, 0.10, "tabla", "tabla", tinte(c), (0.9, 0.8, 0.65), f=[(0.25, 4.35, 0.95, 2.3)], i=[(0.9, 1.9, 0.0, 2.1)]); k.caja(0, 0.95, 1.5, 4.5, 0.08, 0.6, "tabla", (0.95, 0.85, 0.7), sol=False)
            for i, q in enumerate(("cartel1", "cartel2", "cartel1")): k.papel(q, 0.75, 1.5, -1.4 + i * 1.4, 1.45, -1.56, pi, tuerce=0.05 * (i - 1))
            for i in range(8): k.chapa((-2.5 + i * 0.625, 2.15, 2.7), (-1.875 + i * 0.625, 2.15, 2.7), (-1.875 + i * 0.625, 2.9, 1.2), (-2.5 + i * 0.625, 2.9, 1.2), "lona", tinte(COLS[0]) if i % 2 else tinte(COLS[3]))
            k.losa(-2.4, -1.6, 2.4, 1.3, 2.72, 0.1, "tabla", (0.6, 0.5, 0.4)); k.estante(0, -1.2, 3.8, 1.9, 0.35, 4, botin=2 if kk else 1); k.lampara(0, 2.35, 0, 1.4)
            if kk: k.mete(1.4, 0.05, 0.2, 1)
            for i in range(5): k.bola((-1.6 + i * 0.8, 2.2 - 0.12 * (i % 2), -0.9), (0.14, 0.2, 0.12), "piel", tinte(COLS[i % 6]), n=8, m=6)
    # arco de entrada con bombillas
    for x in (12.6, 15.8): k.caja(x, 0, 8.4, 0.6, 4.2, 0.6, "tabla", tinte(COLS[0]))
    k.caja(14.2, 4.2, 8.4, 4.4, 1.2, 0.4, "tabla", tinte(COLS[1]), sol=False); k.letrero("CERRADO", 3.2, 0.8, 14.2, 4.8, 8.64, dos=False)
    for i in range(11): k.bola((12.1 + i * 0.42, 5.5, 8.62), 0.07, "metal", (1.6, 1.3, 0.7), n=6, m=5, emite=0.35)
    # guirnaldas
    pt = [(12.6, 5.2, 8.4), (3.0, 4.6, 3.0), (-8.0, 5.0, 8.6)]
    for a, b in zip(pt[:-1], pt[1:]):
        a, b = np.array(a), np.array(b); q = [a + (b - a) * t - [0, 1.3 * 4 * t * (1 - t), 0] for t in np.linspace(0, 1, 9)]; k.tubo(q, 0.012, 4, "goma", (0.3, 0.3, 0.3), tapas=(False, False))
        for i, p in enumerate(q[1:-1]): k.bola(p - [0, 0.09, 0], 0.075, "metal", np.array(tinte(COLS[i % 6])) * 1.5, n=6, m=5, emite=0.3)
    poste(k, 3.0, 3.0, 4.7, 0.07, tin=bl); poste(k, -8.0, 8.6, 5.1, 0.07, tin=bl)
    carcasa(k, 4.6, 0.8, 0, 0.7, tinte(COLS[2]), 2.0); carcasa(k, 1.6, 1.8, 0, 2.2, tinte(COLS[1]), 2.0); k.mete(-13.4, 0.05, -1.4, 1); k.barril(-14.2, -2.2); k.cajon(-12.6, -2.6, 0, 0.8, 0.3); k.mete(-12.6, 0.65, -2.6); k.mete(-14.6, 0.12, -4.0, 3)
    escombros(k, 0, 0, 14, 16, "tabla")
    return k


def _anillo(c, r0, r1, n):
    f = np.linspace(0, 2 * pi, n + 1); a = np.stack([np.sin(f), 0 * f, np.cos(f)], 1); P = np.concatenate([np.array(c) + a * r0, np.array(c) + a * r1]); i = np.arange(n); return P, np.tile([0, 1, 0], (len(P), 1)), P[:, [0, 2]] * 0.5, np.concatenate([np.stack([i, i + 1, i + n + 2], 1), np.stack([i, i + n + 2, i + n + 1], 1)])


def mov_noria():
    k = K(2); R = 10.6; c = tinte("c8432f"); cr = tinte("e9dcc0"); n = 12
    for z in (-0.95, 0.95):
        for i in range(n):
            a, b = 2 * pi * i / n, 2 * pi * (i + 1) / n; p = lambda q, r: (np.sin(q) * r, np.cos(q) * r, z); viga(k, (0, 0, z * 0.7), p(a, R), 0.10, "metal", c if i % 2 else cr); viga(k, p(a, R), p(b, R), 0.12, "metal", c); viga(k, p(a, R * 0.62), p(b, R * 0.62), 0.07, "metal", cr); viga(k, p(a, R), p(b, R * 0.62), 0.05, "metal", cr)
    for i in range(n): a = 2 * pi * i / n; k.cil((np.sin(a) * R, np.cos(a) * R, -0.95), (np.sin(a) * R, np.cos(a) * R, 0.95), 0.05, n=6)
    k.cil((0, 0, -1.7), (0, 0, 1.7), 0.42, n=14, tin=(0.4, 0.38, 0.36)); k.cil((0, 0, -1.0), (0, 0, 1.0), 0.8, n=16, tin=c); return k


def mov_barca():
    k = K(3); c = (1.0, 1.0, 1.0); k.cil((0, -2.0, 0), (0, -1.25, 0), 0.55, 0.78, 12, "metal", c, tapas=(True, False)); k.cil((0, -1.95, 0), (0, -1.25, 0), 0.53, 0.75, 12, "metal", (0.8, 0.75, 0.68), tapas=(True, False))
    for i in range(4): a = i * pi / 2 + pi / 4; k.cil((np.sin(a) * 0.7, -1.3, np.cos(a) * 0.7), (np.sin(a) * 0.5, -0.35, np.cos(a) * 0.5), 0.022, n=5, tapas=(False, False))
    k.cil((0, -0.35, 0), (0, 0.05, 0), 0.92, 0.08, 12, "lona", (1.1, 1.05, 0.95)); return k


# ------------------------------------------------------------------ el coloso

def coloso():
    k = K(44); pi_ = (1.02, 0.90, 0.74)
    def cabeza(p):
        q = p - np.array([0, 0, 0]); d = elip(q, (0, 4.6, -.3), (2.35, 3.0, 2.55)); d = u_(d, elip(q, (0, 2.9, .55), (1.75, 1.75, 1.75)), .7); d = u_(d, caps(q, (0, -2, -.6), (0, 2.6, -.5), 1.9, 1.5), .5)          # cráneo, mandíbula y cuello
        ab = lambda x: np.stack([np.abs(q[:, 0]) - x, q[:, 1], q[:, 2]], 1)
        d = u_(d, caps(q, (0, 4.75, 2.05), (0, 3.55, 2.72), .26, .42), .25); d = u_(d, elip(ab(.38), (0, 3.50, 2.40), (.30, .25, .34)), .15)          # nariz
        m = ab(0); d = u_(d, caps(m, (.35, 5.05, 2.05), (1.55, 4.95, 1.45), .24, .20), .22); d = np.maximum(d, -(elip(m, (.92, 4.48, 2.28), (.66, .38, .52)))); d = u_(d, elip(m, (.92, 4.45, 1.62), (.52, .42, .46)), .06); pass
        d = u_(d, caps(m, (0, 2.98, 2.30), (.72, 2.92, 1.98), .20, .11), .10); d = u_(d, caps(m, (0, 2.68, 2.24), (.60, 2.72, 1.98), .22, .12), .10); d = np.maximum(d, -caps(m, (0, 2.84, 2.52), (.74, 2.83, 2.10), .05, .03))          # boca
        d = u_(d, elip(q, (0, 1.75, 1.75), (.75, .55, .6)), .35); d = u_(d, elip(m, (1.15, 3.5, 1.35), (.6, .7, .6)), .5)
        d = np.minimum(d, u_(elip(m, (2.40, 4.15, -.15), (.26, .85, .52)), caps(m, (2.42, 3.4, .0), (2.42, 2.6, .05), .2, .17), .15))          # orejas largas
        r = np.hypot(q[:, 0], q[:, 2] + .3); co = np.maximum(np.abs(r - 2.35 - .10 * (q[:, 1] - 5.6)) - .34, np.abs(q[:, 1] - 6.0) - .62); an = np.arctan2(q[:, 0], q[:, 2] + .3); co = co + .06 * np.cos(an * 18) * (np.abs(q[:, 1] - 6.0) < .42); d = np.minimum(d, co)          # corona
        d = np.minimum(d, np.maximum(elip(q, (0, 6.5, -.3), (2.1, 2.0, 2.1)), 0 * r - 1)); d = np.minimum(d, caps(m, (0, .9, 2.0), (0, -.8, 2.2), .55, .5))          # barba postiza
        gri = np.abs(np.sin(q[:, 0] * 1.9 + q[:, 1] * .8 + 1.0) + .7 * np.sin(q[:, 1] * 1.6 - q[:, 2] * 1.3)); d = d + .10 * np.clip(.06 - gri, 0, .06) / .06; return np.maximum(d, -(cubo(q, (2.2, 7.0, 2.0), (1.0, .8, 1.3), .1, .5)))          # grietas y un trozo que falta
    S_ = 1.5; ar = (1.18, 1.10, 0.98)
    with k.en(-10.2, -1.6, -2.6, 0.30, R=giro(0.30) @ np.array([[1, 0, 0], [0, np.cos(-.13), -np.sin(-.13)], [0, np.sin(-.13), np.cos(-.13)]])): esculpe(k, lambda p: cabeza(p / S_) * S_, (-4.8, -1.2, -5.4), (4.8, 13.2, 5.4), 0.17, "adobe", ar, 7000, 0)
    with k.en(-10.2, -1.6, -2.6, 0.30): k.choque(0, 0, 0, 6.6, 12.3, 6.6)
    def mano(p):          # sale de la arena con la palma arriba
        d = caps(p, (0, -1.2, -1.2), (0, 1.5, -.4), 1.05, .85); d = u_(d, cubo(p, (0, 2.1, .5), (1.35, .48, 1.35), .4), .4)
        for i, (x, l) in enumerate(((-1.05, 1.5), (-.36, 1.85), (.34, 1.75), (1.02, 1.3))): d = u_(d, caps(p, (x, 2.15, 1.6), (x * 1.08, 2.45, 1.7 + l * .55), .36, .33), .12); d = u_(d, caps(p, (x * 1.08, 2.45, 1.7 + l * .55), (x * 1.1, 3.25 + .1 * i, 1.75 + l), .33, .27), .08)
        d = u_(d, caps(p, (-1.3, 2.0, .2), (-2.15, 2.6, .9), .40, .36), .2); d = u_(d, caps(p, (-2.15, 2.6, .9), (-2.3, 3.4, 1.4), .36, .29), .08); return np.maximum(d, -elip(p, (0, 3.1, .5), (1.05, .62, 1.15)))
    with k.en(8.0, 0, 3.0, -0.5): esculpe(k, mano, (-3.0, -1.0, -2.6), (2.4, 4.4, 4.2), 0.11, "adobe", ar, 3200, 0.5); k.mete(0, 2.52, 0.4, 2)
    for x, z, h, w in ((5.2, 3.4, 0.55, 1.4), (4.6, 1.7, 1.1, 1.3), (5.4, 0.4, 1.65, 1.3), (6.7, 0.5, 2.1, 1.1)): k.caja(x, 0, z, w, h, w, "bloques", pi_, a=k.r.uniform(-0.3, 0.3))          # sillares para trepar
    # el templo de detrás: escalinata, columnas y cámara a oscuras
    with k.en(2.4, 0, -8.6):
        n = 5
        for i in range(n): k.caja(0, i * 0.24, 4.6 - i * 0.42, 6.4 - 0.0 * i, 0.24, 1.0, "bloques", pi_)
        k.losa(-7.5, -6.0, 7.5, 3.0, 1.2, 1.2, "bloques", pi_, paso=1.6)
        for x in (-6.2, -3.7, 3.7, 6.2):
            h = 4.3 if x != 6.2 else 2.1; k.cil((x, 1.2, 1.8), (x, 1.2 + h, 1.8), 0.62, 0.52, 14, "bloques", pi_, partes=3); k.choque(x, 1.2, 1.8, 1.05, h, 1.05); k.caja(x, 1.2, 1.8, 1.5, 0.3, 1.5, "bloques", pi_, sol=False)
            if h > 3: k.cil((x, 5.2, 1.8), (x, 5.75, 1.8), 0.52, 0.88, 14, "bloques", pi_)
        k.caja(-2.0, 5.75, 1.8, 11.6, 0.75, 1.5, "bloques", pi_); k.cil((4.6, 1.5, 4.3), (7.0, 1.2, 5.0), 0.5, n=12, capa="bloques", tin=pi_); k.choque(5.8, 0.0, 4.65, 2.6, 1.7, 1.1)
        with k.en(0, 1.2, 0):
            cuarto(k, -7.0, -5.8, 7.0, 0.8, 4.6, 0.7, "bloques", "bloques", pi_, (0.95, 0.78, 0.60), f=[(6.0, 8.0, 0.0, 3.1)]); k.losa(-7.3, -6.0, 7.3, 1.1, 5.1, 0.5, "bloques", pi_, paso=1.6)
            for x in (-3.4, 3.4): k.caja(x, 0, -2.6, 0.9, 4.6, 0.9, "bloques", (0.95, 0.78, 0.60))
            k.caja(0, 0, -4.4, 2.4, 0.9, 1.1, "bloques", (0.9, 0.72, 0.5)); k.mete(0, 0.9, -4.4, 2); k.caja(-5.0, 0, -4.2, 2.2, 0.85, 1.0, "bloques", (0.9, 0.74, 0.56)); k.caja(-4.6, 0.85, -4.1, 2.2, 0.16, 1.05, "bloques", (0.9, 0.74, 0.56), a=0.3, sol=False); k.mete(-5.4, 0.85, -4.2)
            for x, z, r, h in ((5.6, -4.6, 0.34, 0.8), (4.8, -4.9, 0.28, 0.65), (5.9, -3.7, 0.3, 0.7), (-6.0, -1.2, 0.32, 0.75)): k.cil((x, 0, z), (x, h * 0.6, z), r * 0.6, r, 12, "adobe", (1.1, 0.72, 0.5)); k.cil((x, h * 0.6, z), (x, h, z), r, r * 0.45, 12, "adobe", (1.1, 0.72, 0.5)); k.choque(x, 0, z, r * 1.8, h, r * 1.8)
            k.mete(4.9, 0.02, -3.6, 1); k.mete(-4.8, 0.02, -1.4, 1); k.mete(5.4, 0.02, -0.6, 3)
            for sx in (-1, 1): k.cil((sx * 1.9, 0, -4.4), (sx * 1.9, 1.3, -4.4), 0.10, 0.16, 9, "metal", (0.8, 0.6, 0.3)); k.cil((sx * 1.9, 1.3, -4.4), (sx * 1.9, 1.5, -4.4), 0.15, 0.32, 12, "metal", (0.8, 0.6, 0.3)); k.serv.append(["antorcha", *k.w([sx * 1.9, 1.35, -4.4]), 0.0]); k.luces.append([*k.w([sx * 1.9, 2.0, -4.2]), 1.6])
    for x, z, a, l in ((-1.6, 4.8, 0.4, 1.3), (-11.2, 1.6, 1.2, 1.6), (11.6, -2.6, 0.2, 1.4), (12.4, 6.2, 0.9, 1.1), (-3.4, 7.0, 2.0, 0.9)): k.caja(x, -0.15, z, l, l * 0.62, l * 0.75, "bloques", pi_, a=a)
    escombros(k, 0, 0, 13, 22, "bloques", pi_); k.mete(-1.6, 0.68, 4.8); k.mete(-10.6, 0.05, 3.4, 1); palmera(k, 13.0, -6.6, 6.0, 1.0)
    return k


# ------------------------------------------------------------------ el cohete

def cohete():
    k = K(45); bl, ro, gr = (1.08, 1.05, 0.98), tinte("b8452c"), (0.52, 0.48, 0.44)
    k.losa(-9, -9, 9, 7, 0.36, 0.5, "hormigon", (0.85, 0.80, 0.74), paso=1.5); k.losa(-9.6, -9.6, 9.6, 7.6, 0.18, 0.3, "hormigon", (0.8, 0.75, 0.7), paso=1.6)
    for i in range(14): a = 2 * pi * i / 14; k.caja(np.sin(a) * 4.2, 0.36, -1 + np.cos(a) * 4.2, 1.5, 0.02, 0.35, "metal", tinte("d8b030") if i % 2 else (0.12, 0.12, 0.12), a=a, sol=False)
    # el cohete
    X, Z = 0.0, -1.0; y = 2.6; r = 1.75
    for y0, y1, r0, r1, c, cp in ((2.6, 10.2, r, r, bl, "metal"), (10.2, 11.0, r, r, (0.14, 0.14, 0.15), "metal"), (11.0, 17.6, r, r, bl, "metal"), (17.6, 18.8, r, 1.35, ro, "metal"), (18.8, 23.6, 1.35, 1.35, bl, "metal"), (23.6, 24.4, 1.35, 1.35, ro, "metal")): k.cil((X, y0, Z), (X, y1, Z), r0, r1, 26, cp, c, partes=max(1, int((y1 - y0) / 1.8)), tapas=(True, True), brillo=0.25)
    ya = np.linspace(0, 1, 9); G = np.array([[(X + np.sin(f) * 1.35 * np.sqrt(1 - t ** 1.7), 24.4 + 4.6 * t, Z + np.cos(f) * 1.35 * np.sqrt(1 - t ** 1.7)) for f in np.linspace(0, 2 * pi, 25)] for t in ya]); tela(k, G, "metal", bl, brillo=0.25); k.cil((X, 28.9, Z), (X, 31.2, Z), 0.05, 0.02, 6, tin=ro)
    for sx in range(4):          # aletas y toberas
        a = sx * pi / 2 + pi / 4
        with k.en(X, 0, Z, a): P = [(0, 2.2, r - 0.05), (0, 2.2, r + 1.9), (0, 3.9, r + 1.7), (0, 6.6, r - 0.05)]; [k.pon([np.array(p) + [s * 0.08, 0, 0] for p in P], np.tile([s, 0, 0], (4, 1)), [[p[2] / 1.8, -p[1] / 1.8] for p in P], [(0, 1, 2), (0, 2, 3)], "metal", ro) for s in (-1, 1)]; k.rect((-0.08, 2.2, r + 1.9), (0.16, 0, 0), (0, 1.7, -0.2), "metal", ro); k.rect((-0.08, 3.9, r + 1.7), (0.16, 0, 0), (0, 2.7, -1.75), "metal", ro); k.cil((0, 2.6, 0.95), (0, 1.5, 0.95), 0.28, 0.58, 14, "metal", (0.35, 0.33, 0.32), tapas=(False, False)); k.cil((0, 2.6, 0.95), (0, 1.5, 0.95), 0.26, 0.55, 14, "goma", (0.1, 0.1, 0.1), tapas=(False, True)); viga(k, (0, 0.36, 3.0), (0, 2.7, r + 0.1), 0.26, "metal", gr)
    k.choque(X, 1.4, Z, r * 1.8, 17.4, r * 1.8)
    for a in (0, pi / 4):
        with k.en(X, 0, Z, a): k.choque(0, 18.8, 0, 2.05, 9.6, 2.05)
    k.choque(X, 0.3, Z, 1.4, 1.4, 1.4)
    for yb in (6.6, 14.6): k.cil((X, yb, Z), (X, yb + 0.35, Z), r + 0.012, n=26, tin=ro, tapas=(False, False))
    # torre de servicio: escalera hasta 24 m, con las barandillas a trozos
    tx, tz = 5.2, -4.2; L_ = zigzag(k, tx, tz, 0.36, 8, 2.95, 0.95, tin=(0.70, 0.30, 0.18)); Y = 0.36 + 8 * 2.95
    for x in (tx - 1.15, tx + 1.15):
        for z in (tz - 1.15, tz + L_ + 1.15): viga(k, (x, 0.3, z), (x, Y + 3.4, z), 0.20, "metal", (0.72, 0.28, 0.16)); k.choque(x, 0.3, z, 0.25, 3, 0.25)
    for i in range(9):
        yy = 0.4 + (i + 1) * 2.95 if i < 8 else Y + 3.3
        for a, b in (((tx - 1.15, tz - 1.15), (tx + 1.15, tz - 1.15)), ((tx + 1.15, tz - 1.15), (tx + 1.15, tz + L_ + 1.15)), ((tx + 1.15, tz + L_ + 1.15), (tx - 1.15, tz + L_ + 1.15)), ((tx - 1.15, tz + L_ + 1.15), (tx - 1.15, tz - 1.15))): viga(k, (a[0], yy, a[1]), (b[0], yy, b[1]), 0.10, "metal", (0.72, 0.28, 0.16)); viga(k, (a[0], yy - 2.95, a[1]), (b[0], yy, b[1]), 0.06, "metal", (0.72, 0.28, 0.16))
    # brazo hasta la cápsula y una plataforma alrededor de la punta
    k.losa(tx - 3.6, tz - 1.0, tx - 0.95, tz, Y, 0.1, "metal", (0.7, 0.3, 0.18)); valla(k, (tx - 3.6, tz - 1.0), (tx - 0.95, tz - 1.0), Y); viga(k, (tx - 1, Y - 0.1, tz - 0.5), (tx - 3.4, Y - 1.6, tz - 0.5), 0.1, "metal", (0.7, 0.3, 0.18))
    k.losa(0.4, -5.2, 2.2, -2.95, Y, 0.1, "metal", (0.7, 0.3, 0.18)); valla(k, (0.4, -5.2), (1.75, -5.2), Y); valla(k, (0.4, -5.2), (0.4, -3.75), Y)
    with k.en(X, 0, Z):
        for i in range(12):
            a = i * pi / 6
            with k.en(0, 0, 0, a): k.losa(-0.78, 1.42, 0.78, 2.75, Y, 0.1, "chapa", (0.75, 0.7, 0.62), paso=1.6)
            if i in (0, 1, 2, 6, 7, 8, 9, 10, 11): q = lambda f, r_: (np.sin(f) * r_, np.cos(f) * r_); valla(k, q(a - pi / 12, 2.72), q(a + pi / 12, 2.72), Y)
        k.rect((-0.45, Y + 0.05, 1.39), (0.9, 0, 0), (0, 1.75, 0), "metal", (0.25, 0.27, 0.3)); k.letrero("PELIGRO", 1.2, 0.3, 0, Y + 2.2, 1.40); k.mete(-1.9, Y, 0.9, 2); k.mete(1.0, Y, 1.9, 2); k.mete(0.3, Y, -2.1, 1)
    # tanques de combustible
    for x, z in ((-7.8, -14.0), (-1.6, -15.2)):
        k.bola((x, 3.5, z), 2.6, "metal", bl, n=26, m=16, brillo=0.3); k.choque(x, 0.6, z, 3.6, 5.6, 3.6)
        for i in range(6): a = i * pi / 3; viga(k, (x + np.sin(a) * 2.7, 0, z + np.cos(a) * 2.7), (x + np.sin(a) * 2.35, 3.6, z + np.cos(a) * 2.35), 0.2, "metal", gr)
        k.cil((x, 3.35, z), (x, 3.65, z), 2.63, n=26, tin=ro, tapas=(False, False))
    k.tubo([(-6.0, 1.2, -12.2), (-4.0, 1.2, -9.6), (-4.0, 1.2, -4.0), (-1.6, 2.9, -2.2)], 0.14, 9, "metal", (0.8, 0.8, 0.8)); k.tubo([(-1.4, 1.2, -12.8), (-1.4, 1.2, -9.0), (-1.0, 3.2, -2.6)], 0.10, 8, "metal", (0.8, 0.8, 0.8)); k.mete(-4.8, 0.05, -15.4, 3); k.mete(1.6, 0.05, -13.6, 3); k.barril(0.8, -13.0, tin=ro)
    # sala de control, medio enterrada
    with k.en(-10.6, 0, 6.4, 0.6):
        cuarto(k, -4.4, -3.0, 4.4, 3.0, 2.8, 0.45, "hormigon", "yeso", (0.92, 0.9, 0.85), (0.72, 0.80, 0.78), f=[(1.0, 4.6, 1.2, 1.9), (6.0, 7.2, 0.04, 2.15)]); k.losa(-4.8, -3.4, 4.8, 3.4, 3.2, 0.42, "hormigon", (0.9, 0.86, 0.8)); k.losa(-4.0, -2.6, 4.0, 2.6, 0.05, 0.06, "baldosa", (0.8, 0.85, 0.85), sol=False)
        for i in range(4): k.caja(-3.0 + i * 1.5, 0, -2.2, 1.4, 1.5, 0.6, "metal", (0.35, 0.45, 0.45)); k.papel("panel", 1.2, 0.55, -3.0 + i * 1.5, 1.12, -1.89, emite=0.45); k.papel("teclado", 1.1, 0.35, -3.0 + i * 1.5, 0.6, -1.89)
        k.mesa(-1.0, 0.4, 3.0, 0.78, 0.8, botin=2); k.papel("tele", 0.4, 0.4, -1.6, 1.05, 0.62); k.caja(-1.6, 0.78, 0.38, 0.5, 0.46, 0.4, "metal", (0.3, 0.3, 0.3), sol=False); k.silla(-1.2, 1.3, 3.1); k.silla(0.4, 1.4, 2.7); k.estante(3.5, -0.6, 1.8, 2.0, 0.45, 4, -pi / 2, botin=1); k.mete(3.2, 0.06, -1.9, 1); k.lampara(-1.4, 2.5, -0.4, 1.6, "tubo"); k.lampara(2.6, 2.5, 0, 1.3, "tubo"); k.papel("mapa", 0.8, 1.6, 2.6, 1.7, -2.53)
        poste(k, 4.0, -3.0, 6.4, 0.06); k.bola((4.0, 6.2, -2.8), (0.75, 0.75, 0.25), "metal", bl, n=14, m=8)
    k.caja(9.0, 0, 10.0, 1.2, 1.1, 5.6, "metal", tinte("d8b030")); k.caja(9.0, 1.1, 8.2, 1.2, 1.0, 1.6, "metal", tinte("d8b030")); k.rect((8.5, 1.35, 9.02), (1.0, 0, 0), (0, 0.6, 0), "cristal", B, brillo=1.0)
    for z in (8.0, 10.0, 12.0):
        for sx in (-1, 1): k.cil((9.0 + sx * 0.45, 0.42, z), (9.0 + sx * 0.75, 0.42, z), 0.42, n=14, capa="goma", tin=(0.6, 0.6, 0.6))
    k.mete(9.0, 1.1, 11.6, 0); k.mete(6.8, 0.05, 9.4, 1); k.letrero("ZONA MILITAR", 2.4, 0.6, 12.4, 2.2, 9.0); poste(k, 11.5, 8.95, 2.4, 0.05); poste(k, 13.3, 8.95, 2.4, 0.05)
    return k


# ------------------------------------------------------------------ el esqueleto de la ballena

def ballena():
    k = K(46); hu = (1.34, 1.46, 1.66); mu_ = lambda a: tuple(c * a for c in hu)
    n = 26; x = np.linspace(-13, 17, n); y = 3.6 + 1.3 * np.sin(np.linspace(0.3, 2.9, n)) - 3.9 * np.clip((x - 8) / 9, 0, 1) ** 1.6; z = -3.0 + 2.2 * np.sin(np.linspace(-0.4, 2.2, n)); P = np.stack([x, y, z], 1)
    for i in range(n):          # vértebras
        s = 0.62 * (1 - 0.72 * i / n) + 0.10; p = P[i]; d = P[min(i + 1, n - 1)] - P[max(i - 1, 0)]; d /= np.linalg.norm(d)
        if p[1] < -0.3: continue
        k.cil(p - d * s * 0.75, p + d * s * 0.75, s, s * 0.92, 11, "adobe", mu_(1.0)); viga(k, p + [0, s * 0.7, 0], p + [-0.25 * s, s * 2.5, 0], s * 0.34, "adobe", hu)
        for sg in (-1, 1): viga(k, p, p + [0, s * 0.1, sg * s * 2.0], s * 0.3, "adobe", hu)
        k.choque(*[p[0], p[1] - s, p[2]], s * 1.5, s * 2.0, s * 1.6)
    for i in range(1, 15):          # costillas
        p = P[i]; R = 4.6 * np.sin(pi * (i + 1.6) / 17.5) ** 0.6
        for sg in (-1, 1):
            rota = (i, sg) in ((5, 1), (9, 1), (12, -1)); q = [p + np.array([-0.08 * t * 6, 0, 0]) + [0, 0.5 * np.sin(t * pi) - p[1] * 1.04 * t ** 1.7, sg * R * np.sin(min(1.0, t * 1.25) * pi / 2) * (1 - 0.32 * max(0, t - 0.55))] for t in np.linspace(0, 1 if not rota else 0.5, 10 if not rota else 6)]
            for j, (a, b) in enumerate(zip(q[:-1], q[1:])): k.cil(a, b + (b - a) * 0.06, 0.24 - 0.012 * j, 0.228 - 0.012 * j, 7, "adobe", hu, tapas=(j == 0, True))
            if not rota: k.choque(q[-1][0], 0, q[-1][2], 0.5, 2.4, 0.6)
    # el cráneo, con la boca abierta: se entra
    def craneo(p):
        q = p.copy(); az = np.abs(q[:, 2]); m = np.stack([q[:, 0], q[:, 1], az], 1); d = elip(q, (1.6, 3.6, 0), (2.5, 1.9, 2.5)); d = u_(d, caps(m, (0.6, 3.4, 1.5), (-7.6, 1.15, .42), 1.05, .30), .8); d = u_(d, caps(q, (0, 3.9, 0), (-6.8, 1.6, 0), .95, .35), .5)
        d = np.maximum(d, -elip(m, (.6, 3.5, 2.5), (.95, .72, .9))); d = np.maximum(d, -elip(q, (-1.2, 1.9, 0), (4.6, 1.55, 1.75))); d = np.maximum(d, -elip(q, (2.4, 2.0, 0), (2.6, 1.5, 1.3)))
        d = np.minimum(d, u_(caps(m, (1.9, 1.7, 2.6), (-2.6, .15, 2.5), .42, .36), caps(m, (-2.6, .15, 2.5), (-8.4, .55, .55), .36, .22), .3)); return d + .03 * np.sin(q[:, 0] * 5 + 2 * np.sin(az * 4)) * np.sin(q[:, 1] * 6)
    with k.en(-15.0, 0, -3.6, -0.18):
        esculpe(k, craneo, (-9.0, -0.4, -3.6), (4.6, 6.0, 3.6), 0.13, "adobe", hu, 5200, 0)
        for sg in (-1, 1): k.choque(1.6, 0, sg * 2.35, 3.6, 3.0, 0.7); k.choque(-3.6, 0, sg * 1.9, 5.4, 0.7, 0.5)
        k.choque(1.4, 4.4, 0, 3.6, 1.0, 3.6); k.choque(-1.6, 3.6, 0, 3.2, 1.0, 2.6); k.choque(-4.4, 2.5, 0, 3.0, 0.7, 2.2)
        k.mete(1.2, 5.42, 0, 2); k.mete(2.6, 0.05, 0.3, 1); k.mete(0.4, 0.05, -0.7, 0)
    # tablones y cajas para trepar al cráneo
    for i, (x_, z_, h) in enumerate(((-10.6, 2.4, 0.5), (-11.6, 1.6, 1.0), (-12.4, 0.8, 1.5), (-13.2, 0.4, 2.0), (-14.2, 0.2, 2.5), (-15.0, -0.2, 3.0), (-15.6, -0.6, 3.5), (-15.2, -1.2, 4.0), (-14.6, -1.6, 4.5), (-14.4, -2.2, 5.0))): k.caja(x_, h - 0.10, z_, 1.0, 0.10, 0.9, "tabla", (0.9, 0.78, 0.62), a=0.1 * i, paso=2); [k.cil((x_ + sx * 0.4, 0, z_ + sz * 0.35), (x_ + sx * 0.4, h - 0.1, z_ + sz * 0.35), 0.05, n=6, capa="madera") for sx in (-1, 1) for sz in (-1, 1)]
    # campamento dentro de las costillas
    with k.en(-3.2, 0, -1.6, 0.15):
        for sg in (-1, 1): k.chapa((-2.2, 0.0, sg * 1.7), (2.2, 0.0, sg * 1.7), (2.2, 2.2, 0), (-2.2, 2.2, 0), "lona", (0.92, 0.76, 0.52) if sg > 0 else (0.86, 0.68, 0.46)); 
        with k.en(0, 0, 0): k.choque(0, 0, 1.25, 4.4, 1.2, 0.3); k.choque(0, 0, -1.25, 4.4, 1.2, 0.3)
        for sx in (-1, 1): k.cil((sx * 2.25, 0, 0), (sx * 2.25, 2.35, 0), 0.05, n=6, capa="madera")
        k.caja(-0.6, 0.02, -0.5, 1.9, 0.10, 0.75, "lona", (0.45, 0.35, 0.5), sol=False); k.mete(0.9, 0.05, 0.3, 0); k.mete(-1.4, 0.05, 0.5, 0); k.lampara(0, 1.8, 0, 0.8)
    with k.en(2.6, 0, 0.6):
        for i in range(8): a = i * pi / 4; k.bola((np.sin(a) * 0.55, 0.05, np.cos(a) * 0.55), (0.17, 0.13, 0.14), "adobe", (0.7, 0.68, 0.66), n=7, m=5)
        for i in range(4): a = i * 0.8; viga(k, (np.sin(a) * 0.4, 0.05, np.cos(a) * 0.4), (-np.sin(a) * 0.2, 0.30, -np.cos(a) * 0.2), 0.09, "madera", (0.4, 0.35, 0.3))
        k.serv.append(["fuego", *k.w([0, 0.2, 0]), 0.0]); k.luces.append([*k.w([0, 0.8, 0]), 1.2])
    k.cajon(5.0, -2.0, 0, 0.9, 0.3); k.mete(5.0, 0.73, -2.0); k.mete(5.8, 0.05, 0.8, 1); k.mete(-6.8, 0.05, -4.6, 3); k.barril(7.0, -3.4); k.barril(7.6, -2.6, tumbado=True, a=0.7); k.silla(3.8, 1.4, -2.0); k.silla(1.6, 1.8, 2.6)
    with k.en(11.6, 0, 5.0, -0.7):          # el que vino a cazarla: una barca
        xs = np.linspace(-1, 1, 11); G = np.array([[(x_ * 3.6, 0.0 + 1.1 * t, s_ * 1.25 * np.sqrt(max(0, 1 - abs(x_) ** 2.4)) * (0.4 + 0.6 * t)) for x_ in xs] for s_, t in ((-1, 1), (-1, 0.5), (-1, 0), (1, 0), (1, 0.5), (1, 1))]); tela(k, G, "tabla", tinte("3f7f86"), dos=True, dentro=(0.85, 0.75, 0.6)); k.choque(0, 0, 0, 6.8, 1.0, 2.0); k.cil((0.6, 0, 0), (0.9, 4.6, 0.2), 0.09, 0.06, 8, "madera"); k.cil((0.7, 3.4, 0.1), (2.8, 2.6, 0.6), 0.05, n=6, capa="madera"); k.mete(-1.2, 1.02, 0, 1)
    escombros(k, 0, 0, 12, 10, "adobe", hu)
    return k


# ------------------------------------------------------------------ el radiotelescopio

def radar():
    k = K(47); bl = (1.06, 1.05, 1.0); gr = (0.62, 0.62, 0.60)
    k.losa(-9, -10, 9, 7, 0.10, 0.3, "hormigon", (0.88, 0.84, 0.78), paso=1.6, sol=False)
    # torre redonda con puerta y escalera por fuera hasta la pasarela
    X, Z, R, H, n = 0.0, -3.5, 3.4, 9.0, 24
    for i in range(n):
        a0, a1 = 2 * pi * (i - .5) / n, 2 * pi * (i + .5) / n; am = 2 * pi * i / n; pu = i in (0,); f = lambda a, r, y: np.array([X + np.sin(a) * r, y, Z + np.cos(a) * r])
        for y0, y1 in (((2.3, 4.5), (4.5, 6.8), (6.8, H)) if pu else ((0, 2.3), (2.3, 4.5), (4.5, 6.8), (6.8, H))):
            for r_, s_ in ((R, 1), (R - .35, -1)): Q = np.array([f(a0, r_, y0), f(a1, r_, y0), f(a1, r_, y1), f(a0, r_, y1)]); N_ = np.array([[np.sin(q) * s_, 0, np.cos(q) * s_] for q in (a0, a1, a1, a0)]); k.pon(Q, N_, [[a0 * R / 4, -y0 / 4], [a1 * R / 4, -y0 / 4], [a1 * R / 4, -y1 / 4], [a0 * R / 4, -y1 / 4]], [(0, 1, 2), (0, 2, 3)], "hormigon", bl if s_ > 0 else (0.8, 0.85, 0.82))
            with k.en(X + np.sin(am) * (R - .17), 0, Z + np.cos(am) * (R - .17), am): k.choque(0, y0, 0, 2 * R * np.sin(pi / n) + .06, y1 - y0, .35)
    k.cil((X, 3.0, Z), (X, 3.02, Z), R - .3, n=24, capa="cemento", tin=(0.8, 0.8, 0.78)); k.cil((X, 0.10, Z), (X, 0.12, Z), R - .3, n=24, capa="baldosa")
    for i in range(3): k.caja(-1.6 + i * 1.6, 0.12, Z - 2.35, 1.5, 1.7, 0.7, "metal", (0.36, 0.42, 0.44)); k.papel("panel", 1.3, 0.6, -1.6 + i * 1.6, 1.3, Z - 1.99, emite=0.5); k.papel("teclado", 1.2, 0.35, -1.6 + i * 1.6, 0.75, Z - 1.99)
    k.mesa(1.5, Z + 0.6, 1.4, 0.78, 0.7, 0.4, botin=1); k.silla(0.2, Z - 0.8, 3.0); k.estante(-2.3, Z + 0.4, 1.5, 1.9, 0.4, 4, pi / 2, botin=1); k.mete(2.1, 0.13, Z - 1.0, 1); k.lampara(0, 2.75, Z, 1.8, "tubo")
    m = 40; rr = R + 0.62          # escalera pegada a la torre
    for i in range(m):
        a = 0.35 + i * 0.137; y = 0.1 + (i + 1) * H / m
        with k.en(X, 0, Z, a): k.caja(0, y - .05, rr, .62, .05, 1.1, "metal", gr, sol=False, paso=3); k.choque(0, y - .28, rr, .62, .28, 1.1); k.cil((0, y, rr + .5), (0, y + .95, rr + .5), .016, n=4, tapas=(False, False), tin=gr) if i % 3 == 0 else None
        if i: a0 = a - 0.137; q = lambda b, h: (X + np.sin(b) * (rr + .5), h, Z + np.cos(b) * (rr + .5)); k.cil(q(a0, y - H / m + .95), q(a, y + .95), .02, n=4, tin=gr, tapas=(False, False))
    a_f = 0.35 + m * 0.137
    for i in range(16):          # pasarela de arriba, con trozos sin barandilla
        a = 2 * pi * i / 16
        if i in (12, 13, 14): continue          # el hueco por donde sale la escalera
        with k.en(X, 0, Z, a): k.losa(-.95, 2.2, .95, R + 1.5, H + .1, .12, "chapa", (0.8, 0.8, 0.78), paso=1.8)
        if i not in (3, 11): q = lambda b: (X + np.sin(b) * (R + 1.45), Z + np.cos(b) * (R + 1.45)); valla(k, q(a - pi / 16), q(a + pi / 16), H + .1, gr, sol=True)
    k.cil((X, H, Z), (X, H + 2.2, Z), 2.1, 1.7, 20, "metal", gr); k.choque(X, H, Z, 3.4, 2.2, 3.4); mov(k, "mov_plato", X, H + 2.2, Z)
    k.mete(X - 2.9, H + .1, Z - 2.9, 2); k.mete(X + 1.0, H + .1, Z - 3.8, 2); k.mete(X + 3.7, H + .1, Z + .6, 0)
    # barracón y antenas pequeñas
    with k.en(-10.4, 0, 2.6, 0.5): cuarto(k, -3.6, -2.4, 3.6, 2.4, 2.7, 0.2, "yeso", "yeso", (0.95, 0.96, 0.92), (0.85, 0.9, 0.86), f=[(0.8, 2.2, 1.0, 2.0), (3.4, 4.5, 0.04, 2.15), (5.2, 6.4, 1.0, 2.0)]); k.losa(-3.9, -2.8, 3.9, 2.9, 2.86, 0.18, "chapa", (0.8, 0.8, 0.78)); k.cama(-2.9, -1.2, 0, (0.3, 0.42, 0.5)); k.mesa(0.2, -1.8, 1.8, 0.76, 0.7, botin=1); k.estante(2.9, -1.0, 1.5, 1.9, 0.4, 4, -pi / 2, botin=1); k.mete(1.6, 0.05, 1.2, 1); k.nevera(1.4, -1.9); k.lampara(0, 2.4, 0, 1.6, "tubo"); k.letrero("SIN COBERTURA", 2.0, 0.5, -2.2, 2.4, 2.46) if False else None
    k.letrero("SIN COBERTURA", 3.0, 0.75, 7.4, 2.6, 7.6); poste(k, 6.2, 7.55, 3.0, 0.06); poste(k, 8.6, 7.55, 3.0, 0.06)
    for x, z, a in ((9.6, -7.4, 0.4), (12.4, -2.6, 0.7), (11.6, 3.0, 0.2)):
        k.caja(x, 0, z, 1.2, 0.4, 1.2, "hormigon"); k.cil((x, 0.4, z), (x, 2.6, z), 0.16, n=9, tin=gr, sol=True); _plato(k, x, 2.9, z, 1.7, a, 0.9, bl)
    k.mete(10.4, 0.05, -4.6, 3); k.barril(10.6, -5.6, tin=(0.2, 0.36, 0.5)); k.cajon(8.0, 3.8, 0.1, 0.8, 0.4); k.mete(8.0, 0.75, 3.8); carcasa(k, -7.6, -8.6, 0.05, 0.5, (0.75, 0.72, 0.62), 4.4)
    return k


def _plato(k, x, y, z, R, gi, el, tin):          # parabólica que mira hacia su giro y sube «el»
    c, s = np.cos(el), np.sin(el); M = giro(gi) @ np.array([[1, 0, 0], [0, c, s], [0, -s, c]])
    with k.en(x, y, z, R=M):
        f = np.linspace(0, 2 * pi, 29); ra = np.linspace(0.02, 1, 7); G = np.array([[(np.cos(q) * r * R, np.sin(q) * r * R, (r * r) * R * 0.36) for q in f] for r in ra]); tela(k, G, "metal", tin, dos=True, dentro=tuple(q * 0.82 for q in tin)); k.pon(*[np.array(q) if j != 1 else np.array(q) for j, q in enumerate(_borde(R, 0.36 * R, 28))], "metal", tuple(q * 0.7 for q in tin))
        for i in range(3): a = i * 2 * pi / 3 + .5; k.cil((np.cos(a) * R * .72, np.sin(a) * R * .72, R * .19), (0, 0, R * .92), .022 * R / 1.7 + .012, n=5, tin=tuple(q * 0.7 for q in tin))
        k.cil((0, 0, R * .84), (0, 0, R * .98), .10 * R / 1.7 + .05, n=10, tin=(0.7, 0.25, 0.18))


def _borde(R, z, n):
    f = np.linspace(0, 2 * pi, n + 1); a = np.stack([np.cos(f), np.sin(f), 0 * f], 1); e = np.array([0, 0, z]); P = np.concatenate([a * R + e - [0, 0, .06], a * (R + .05) + e + [0, 0, .05]]); i = np.arange(n); return P, np.concatenate([a, a]), P[:, :2] * .4, np.concatenate([np.stack([i, i + 1, i + n + 2], 1), np.stack([i, i + n + 2, i + n + 1], 1)])


def mov_plato():
    k = K(4); bl = (1.08, 1.07, 1.02); gr = (0.62, 0.62, 0.60); R = 9.6
    k.cil((0, 0, 0), (0, 1.0, 0), 1.8, n=20, tin=gr)
    for sx in (-1, 1): viga(k, (sx * 1.5, 0.6, -0.4), (sx * 1.9, 5.2, 0.0), 0.5, "metal", gr); k.cil((sx * 1.6, 5.2, 0), (sx * 2.3, 5.2, 0), 0.6, n=14, tin=gr)
    viga(k, (-2.0, 5.2, 0), (2.0, 5.2, 0), 0.5, "metal", gr); k.caja(0, 3.6, -3.6, 2.6, 1.8, 1.4, "metal", (0.5, 0.45, 0.4), sol=False); viga(k, (-1.0, 5.2, 0), (-1.0, 4.4, -3.4), 0.3, "metal", gr); viga(k, (1.0, 5.2, 0), (1.0, 4.4, -3.4), 0.3, "metal", gr)
    el = 0.62; M = np.array([[1, 0, 0], [0, np.cos(el), np.sin(el)], [0, -np.sin(el), np.cos(el)]])
    with k.en(0, 5.2, 0, R=M):
        for i in range(12): a = i * pi / 6; ra = np.linspace(.1, 1, 5); q = [np.array([np.cos(a) * r * R, np.sin(a) * r * R, r * r * R * .30 - .5 + .35 * r]) for r in ra]; [viga(k, u, v, .14, "metal", gr) for u, v in zip(q[:-1], q[1:])]
    _plato(k, 0, 5.6, 0.45, R, 0.0, el, bl); return k


# ------------------------------------------------------------------ el tren descarrilado

def _ruedas_tren(k, x, y=0.62):
    for z in (-0.72, 0.72): k.cil((x, y, z - 0.06), (x, y, z + 0.06), 0.44, n=16, tin=(0.4, 0.34, 0.30))


def _vagon(k, tipo, tin):
    W, D, y0 = 9.0, 2.7, 1.05
    for x in (-3.0, -1.9, 1.9, 3.0): _ruedas_tren(k, x)
    for x in (-2.45, 2.45): k.caja(x, 0.45, 0, 2.2, 0.4, 1.9, "metal", (0.28, 0.26, 0.25), sol=False)
    if tipo == "cisterna":
        k.caja(0, y0 - 0.2, 0, W, 0.25, 2.2, "metal", (0.3, 0.28, 0.27)); k.cil((-W / 2 + 0.3, y0 + 1.45, 0), (W / 2 - 0.3, y0 + 1.45, 0), 1.35, n=24, capa="metal", tin=tin, partes=5)
        for sg in (-1, 1): k.bola((sg * (W / 2 - 0.3), y0 + 1.45, 0), (0.42, 1.35, 1.35), "metal", tin, n=20, m=10)
        for x in (-2.8, 0, 2.8): k.cil((x - 0.08, y0 + 1.45, 0), (x + 0.08, y0 + 1.45, 0), 1.38, n=24, tin=[c * 0.6 for c in tin], tapas=(False, False))
        k.cil((0, y0 + 2.7, 0), (0, y0 + 3.15, 0), 0.45, n=14, tin=[c * 0.8 for c in tin]); k.choque(0, 0, 0, W, y0 + 2.6, 2.5)
    elif tipo == "borde":
        k.losa(-W / 2, -D / 2, W / 2, D / 2, y0, 0.2, "tabla", (0.7, 0.6, 0.5)); k.choque(0, 0, 0, W, y0, D)
        for z in (-D / 2, D / 2): k.caja(0, y0, z, W, 1.0, 0.08, "tabla", tin)
        for x in (-W / 2, W / 2): k.caja(x, y0, 0, 0.08, 1.0, D, "tabla", tin)
    else:
        k.losa(-W / 2, -D / 2, W / 2, D / 2, y0, 0.2, "tabla", (0.7, 0.6, 0.5)); k.choque(0, 0, 0, W, y0, D)
        with k.en(0, y0, 0): cuarto(k, -W / 2, -D / 2, W / 2, D / 2, 2.4, 0.09, "tabla", "tabla", tin, (0.8, 0.7, 0.58), f=[(3.4, 5.6, 0, 2.1)], t=[(3.4, 5.6, 0, 2.1)], canto="tabla"); k.luces.append([*k.w([0, 2.0, 0]), 1.0])
        n = 6; p = lambda a: (-np.cos(a) * (D / 2 + 0.1), y0 + 2.4 + np.sin(a) * 0.4)
        for i in range(n): (za, ya), (zb, yb) = p(pi * i / n), p(pi * (i + 1) / n); k.rect((W / 2 + 0.1, ya, za), (-W - 0.2, 0, 0), (0, yb - ya, zb - za), "chapa_ox", dos=True)
        k.choque(0, y0 + 2.4, 0, W, 0.4, D)


def descarrilado():
    k = K(48); ma, ve, az = tinte("8c3a26"), tinte("3f5f4a"), tinte("b9bcb8")
    # la vía, que llega recta y se acaba retorcida
    for x in np.arange(-20, 4.0, 0.72): k.caja(x, 0.02, -7.0, 0.24, 0.13, 2.5, "madera", (0.8, 0.7, 0.62), sol=False, paso=3)
    for z in (-7.7, -6.3): viga(k, (-20.4, 0.22, z), (3.6, 0.22, z), 0.11, "oxido"); k.tubo([(3.6, 0.22, z), (6.0, 0.35, z + 0.5), (8.0, 1.2, z + 1.8), (9.2, 2.6, z + 3.8 + (z + 7))], 0.07, 6, "oxido")
    with k.en(-14.6, 0, -7.0): _vagon(k, "cerrado", ma); k.cajon(-3.6, -0.6, 1.05, 0.9, 0.1); k.mete(-3.6, 1.78, -0.6); k.cajon(3.4, 0.5, 1.05, 0.8, 0.3); k.mete(3.4, 1.70, 0.5); k.mete(-1.9, 1.05, 0.5, 1); k.mete(3.2, 1.05, -0.8, 1)
    k.caja(-14.6, 0, -5.1, 1.8, 0.35, 0.6, "tabla", (0.8, 0.7, 0.6)); k.caja(-14.6, 0, -5.45, 1.8, 0.70, 0.5, "tabla", (0.8, 0.7, 0.6))
    # la cisterna, aún en pie y con gasolina dentro
    with k.en(-3.8, 0, -5.4, -0.32): _vagon(k, "cisterna", az); k.letrero("GASOLINA", 3.2, 0.5, 0, 2.5, 1.40); k.tubo([(0.8, 1.25, 1.1), (0.8, 0.9, 1.45), (0.8, 0.55, 1.5)], 0.07, 8, tin=(0.7, 0.2, 0.15)); k.aro((0.8, 0.98, 1.62), (0, 0, 1), 0.17, 0.025, 12, 6, "metal", (0.8, 0.2, 0.15)); k.serv.append(["gasolina", *k.w([0.8, 1.0, 1.8]), k.yaw()]); tramo(k, -3.4, 2.1, 0, 3.95, 0.7, pi / 2, h=0.25, fondo=0.25) if False else None
    # otra tumbada de lado, reventada
    with k.en(3.4, 1.35, -0.6, -0.95, R=giro(-0.95) @ np.array([[1, 0, 0], [0, 0, -1], [0, 1, 0]], float)):
        k.cil((-4.2, 0, 0), (4.2, 0, 0), 1.35, n=24, tin=ve, partes=5, tapas=(False, True)); k.cil((-4.2, 0, 0), (4.0, 0, 0), 1.28, n=24, capa="oxido", tin=(0.5, 0.45, 0.42), partes=3, tapas=(False, True)); 
        for x in (-2.8, 0, 2.8): k.cil((x - 0.08, 0, 0), (x + 0.08, 0, 0), 1.38, n=24, tin=[c * 0.6 for c in ve], tapas=(False, False))
        k.caja(0, -1.75, 0, 8.6, 0.3, 2.2, "metal", (0.3, 0.28, 0.27), sol=False)
        for x in (-3.0, -1.9, 1.9, 3.0): _ruedas_tren(k, x, -2.1)
    with k.en(3.4, 0, -0.6, -0.95):
        for sg in (-1, 1): k.choque(0, 0, sg * 1.25, 8.4, 2.4, 0.3)
        k.choque(0, 2.5, 0, 8.4, 0.3, 2.6); k.choque(4.2, 0, 0, 0.3, 2.6, 2.6); k.choque(0, 0, 2.2, 8.6, 2.2, 1.0); k.choque(0, -0.2, 0, 8.4, 0.35, 1.6); k.mete(2.6, 0.16, 0, 3); k.mete(0.6, 0.16, 0, 1); k.luces.append([*k.w([-3.0, 1.6, 0]), 0.9])
        for x in (-5.4, -6.6): k.bola((x, 0.02, 0.4), (1.3, 0.03, 0.9), "goma", (0.05, 0.05, 0.06), n=14, m=4, brillo=1.0)
    # la locomotora, clavada de morro
    with k.en(11.0, 0, 3.4, -0.75, R=giro(-0.75) @ np.array([[np.cos(-.16), -np.sin(-.16), 0], [np.sin(-.16), np.cos(-.16), 0], [0, 0, 1]])):
        c = tinte("c98a2a"); k.caja(0, 0.75, 0, 11.0, 0.5, 2.7, "metal", (0.25, 0.24, 0.23), sol=False); k.caja(1.2, 1.25, 0, 8.2, 2.2, 1.9, "metal", c, sol=False, paso=1.6); k.caja(-4.0, 1.25, 0, 2.6, 3.1, 2.7, "metal", c, sol=False, paso=1.6); k.caja(1.2, 2.2, 0, 8.24, 0.5, 1.94, "metal", tinte("7a2a1c"), sol=False)
        for z in (-1.36, 1.36): k.rect((-4.7 if z > 0 else -3.3, 2.9, z), (1.4 * np.sign(z), 0, 0), (0, 0.9, 0), "cristal", B, brillo=1.0)
        for x in np.arange(-1.6, 4.6, 0.7): k.caja(x, 1.5, 0.96, 0.45, 1.2, 0.03, "metal", (0.2, 0.2, 0.2), sol=False, paso=3); k.caja(x, 1.5, -0.96, 0.45, 1.2, 0.03, "metal", (0.2, 0.2, 0.2), sol=False, paso=3)
        for x in (0.2, 3.0): k.cil((x, 3.4, 0), (x, 4.0, 0), 0.34, n=12, tin=(0.2, 0.2, 0.2))
        for x in (-4.2, -3.0, -1.8, 1.8, 3.0, 4.2): _ruedas_tren(k, x, 0.45)
        k.cil((5.3, 2.4, 0.5), (5.42, 2.4, 0.5), 0.2, n=12, tin=(1.4, 1.3, 1.0)); k.cil((5.3, 2.4, -0.5), (5.42, 2.4, -0.5), 0.2, n=12, tin=(1.4, 1.3, 1.0))
    with k.en(11.0, 0, 3.4, -0.75): k.choque(0, 0, 0, 10.4, 3.6, 2.6)
    k.bola((14.6, -0.3, 7.0), (3.6, 1.3, 2.8), "adobe", (1.0, 0.86, 0.68), n=20, m=8, corte=0.5); k.choque(15.0, 0, 7.4, 4.0, 0.7, 3.2)
    # vagón de bordes volcado, con la carga por el suelo
    with k.en(-6.6, 0, 4.4, 0.7):
        with k.en(0, 1.4, 0, R=np.array([[1, 0, 0], [0, 0.1, -1], [0, 1, 0.1]], float)): k.caja(0, -0.2, 0, 8.0, 0.2, 2.6, "tabla", (0.7, 0.6, 0.5), sol=False); [k.caja(0, 0, z, 8.0, 1.0, 0.08, "tabla", ma, sol=False) for z in (-1.3, 1.3)]; [k.caja(x, 0, 0, 0.08, 1.0, 2.6, "tabla", ma, sol=False) for x in (-4, 4)]; [_ruedas_tren(k, x, -0.75) for x in (-2.8, -1.8, 1.8, 2.8)]
        k.choque(0, 0, -0.1, 8.0, 2.7, 0.9)
    for i, (x, z, l) in enumerate(((-3.4, 6.6, 0.9), (-2.4, 7.6, 0.8), (-5.0, 8.2, 0.7), (-0.8, 6.2, 0.8), (-9.4, 7.8, 0.9))): k.cajon(x, z, 0, l, i * 0.7); (k.mete(x, l * 0.8 + 0.01, z) if i in (0, 3, 4) else None)
    k.mete(-1.6, 0.05, 8.6, 1); k.mete(-11.4, 0.05, 6.0, 1); k.barril(0.8, 7.6); k.barril(1.6, 8.4, tumbado=True, a=0.4); k.barril(-7.8, 9.6, tumbado=True, a=1.4, capa="oxido", tin=B); k.pale(-10.6, 9.0, 0, 0.6); escombros(k, 2, 3, 12, 20, "tabla"); escombros(k, 4, 0, 8, 12, "oxido")
    poste(k, -16.4, -3.4, 4.6, 0.08, tin=ve); k.caja(-16.4, 3.7, -3.3, 0.5, 1.0, 0.25, "metal", (0.15, 0.15, 0.15), sol=False); k.cil((-16.4, 4.45, -3.17), (-16.4, 4.45, -3.10), 0.15, n=10, tin=(1.6, 0.3, 0.2), emite=0.5)
    return k


# ------------------------------------------------------------------ el desguace

def desguace():
    k = K(49); co = [tinte(c) for c in ("a8432e", "3f6f8f", "c79a3a", "6f8a4a", "8a8f94", "e0d6b8", "5a3a5a", "b8683a", "2f3d4a")]
    r = k.r
    # pilas de coches aplastados, en calles
    pl = [(-12.4, -9.0, 0.0, 4), (-12.2, -4.4, 0.06, 3), (-12.6, 0.2, -0.05, 4), (-8.8, -11.6, pi / 2, 4), (-4.2, -11.8, pi / 2, 3), (0.4, -11.6, pi / 2, 5), (5.0, -11.8, pi / 2, 3), (-7.4, -6.2, 0.1, 3), (-7.2, -1.6, -0.08, 2), (-2.6, -6.6, 0.05, 4), (12.6, -7.6, 0.0, 4), (12.4, -3.0, 0.1, 3), (12.8, 1.6, 0.0, 2)]
    for x, z, a, n in pl:
        y = 0.0
        for i in range(n): y += carcasa(k, x + r.uniform(-.12, .12), z + r.uniform(-.15, .15), y - 0.02, a + r.uniform(-.07, .07) + (pi if r.random() < .5 else 0), co[r.integers(9)], r.uniform(3.7, 4.2), r.uniform(.52, .74), sol=False) - 0.05
        with k.en(x, 0, z, a): k.choque(0, 0, 0, 1.75, y, 4.1)
    for x, z, a in ((-8.6, 4.6, 0.6), (7.4, 6.6, 2.2), (-3.4, 8.2, 1.7), (3.0, 7.8, 0.4)): carcasa(k, x, z, 0, a, co[r.integers(9)], 4.0)
    # la grúa con el imán y un coche colgado
    with k.en(5.4, 0, -4.2):
        am = tinte("d0a02c"); k.caja(0, 0, 0, 3.0, 0.9, 3.4, "metal", (0.22, 0.21, 0.2)); k.cil((0, 0.9, 0), (0, 1.3, 0), 1.0, n=16, tin=(0.3, 0.3, 0.3))
        for sx in (-1, 1): k.caja(sx * 1.3, 0, 0, 0.6, 0.95, 4.2, "goma", (0.55, 0.55, 0.55))
        with k.en(0, 1.3, 0, -0.7):
            k.caja(0, 0, -0.4, 2.4, 1.5, 3.0, "metal", am); k.caja(-0.7, 0.0, 1.5, 0.95, 1.9, 1.3, "metal", am); k.rect((-1.12, 0.8, 2.16), (0.84, 0, 0), (0, 0.95, 0), "cristal", B, brillo=1.0); k.caja(0, 0.1, -2.2, 2.2, 1.1, 0.8, "metal", (0.25, 0.24, 0.23))
            for sx in (-0.35, 0.35): viga(k, (0.6 + sx, 0.7, 1.0), (0.6 + sx * 0.4, 7.4, 8.4), 0.14, "metal", am); viga(k, (0.6 + sx, 1.5, 0.9), (0.6 + sx * 0.4, 7.8, 8.2), 0.10, "metal", am)
            for i in range(9): t = i / 9; p = lambda t_, s_, h_: (0.6 + s_ * (0.35 - 0.21 * t_), 0.7 + h_ + (6.7 - 0.4 * (h_ > 0)) * t_, 1.0 + 7.4 * t_ - 0.1 * (h_ > 0)); viga(k, p(t, -1, 0), p(t + 1 / 9, 1, 0.75), 0.06, "metal", am); viga(k, p(t, 1, 0), p(t + 1 / 9, -1, 0.75), 0.06, "metal", am)
            k.cil((0.6, 7.6, 8.4), (0.6, 4.7, 8.4), 0.025, n=5); k.cil((0.6, 4.3, 8.4), (0.6, 4.75, 8.4), 0.95, n=18, tin=(0.3, 0.28, 0.27)); carcasa(k, 0.6, 8.4, 3.0, 0.5, co[0], 4.0, sol=False); k.cil((0.6, 7.6, 8.3), (0, 2.9, -1.6), 0.02, n=4)
    # prensa
    with k.en(-2.0, 0, 1.4, 0.15):
        k.caja(0, 0, -1.3, 5.6, 2.2, 0.35, "metal", tinte("8a8f94")); k.caja(0, 0, 1.3, 5.6, 1.1, 0.35, "metal", tinte("8a8f94")); k.caja(-2.7, 0, 0, 0.35, 2.2, 2.4, "metal", tinte("8a8f94")); k.losa(-2.6, -1.2, 2.8, 1.2, 0.3, 0.3, "chapa", (0.5, 0.48, 0.46))
        for x in (-1.6, 1.6): k.caja(x, 0, -1.7, 0.5, 4.2, 0.5, "metal", tinte("c0392b")); k.cil((x, 3.4, 0), (x, 2.2, 0), 0.2, n=10, tin=(0.75, 0.75, 0.75), brillo=0.6)
        k.caja(0, 3.7, -0.8, 4.0, 0.5, 2.2, "metal", tinte("c0392b"), sol=False); k.caja(0, 1.9, 0, 4.4, 0.35, 2.1, "metal", (0.35, 0.33, 0.32), sol=False); k.choque(0, 1.9, 0, 4.4, 0.4, 2.1); k.caja(0.4, 0.3, 0, 1.0, 0.8, 1.0, "oxido", (0.8, 0.6, 0.5)); k.mete(1.9, 0.3, 0.2, 1); k.mete(-1.5, 0.3, 0, 1)
    # escalera de coches hasta lo alto de la pila grande: ahí está lo bueno
    for i, (x, z, h) in enumerate(((3.6, -9.6, 0.45), (3.0, -9.9, 0.9), (2.5, -10.1, 1.35), (2.0, -10.3, 1.8), (1.4, -10.2, 2.25), (0.8, -9.9, 2.7), (0.0, -9.9, 3.15), (-0.9, -10.1, 3.5))): k.caja(x, 0, z, 0.9, h, 0.9, "oxido" if i % 2 else "metal", co[i % 9], a=0.2 * i)
    k.mete(0.4, 3.95, -11.6, 2)
    # oficina con porche de chapa
    with k.en(9.6, 0, 10.4, pi * 0.0 - 0.5):
        cuarto(k, -3.2, -2.2, 3.2, 2.2, 2.6, 0.14, "chapa_ox", "tabla", (0.95, 0.9, 0.85), (0.8, 0.7, 0.58), f=[(0.6, 2.0, 1.0, 1.9), (3.4, 4.5, 0.04, 2.1)], i=[(1.0, 2.4, 1.0, 1.9)]); k.chapa((-3.6, 2.5, 3.8), (3.6, 2.5, 3.8), (3.6, 3.0, -2.5), (-3.6, 3.0, -2.5), "chapa_ox"); k.choque(0, 2.65, 0, 6.6, 0.2, 4.6)
        for x in (-3.3, 3.3): poste(k, x, 3.6, 2.5, 0.06)
        k.banco(-1.4, -1.7, 2.6, botin=2); k.estante(2.2, -1.75, 1.6, 2.0, 0.45, 5, botin=1); k.mesa(-2.4, 0.9, 1.2, 0.76, 0.7, pi / 2, botin=1); k.silla(-1.5, 0.9, -1.4); k.mete(2.2, 0.05, 0.6, 1); k.lampara(0, 2.25, 0, 1.6); k.papel("calendario", 0.4, 0.8, 0.7, 1.7, -2.05); k.letrero("CERRADO", 1.6, 0.45, -1.9, 2.25, 2.24)
    for x, z, n in ((8.8, 3.4, 6), (9.5, 3.8, 5), (9.0, 4.3, 3), (-5.4, 5.6, 5), (-5.9, 6.3, 4), (2.4, 4.4, 4)): k.pila(x, z, n)
    for x, z in ((-9.8, -8.0), (-9.6, 1.2), (3.2, -7.6)): k.caja(x, 0, z, 0.5, 0.5, 0.75, "oxido", (0.8, 0.8, 0.85), a=x); k.caja(x + 0.1, 0.5, z, 0.35, 0.14, 0.6, "metal", (0.5, 0.5, 0.52), a=x, sol=False)
    k.mete(-9.6, 0.65, 1.2); k.mete(-10.0, 0.05, -5.6, 1); k.mete(-4.8, 0.05, -9.2, 1); k.mete(9.8, 0.05, -9.8, 1); k.mete(9.6, 0.05, -0.6, 3); k.mete(-9.4, 0.05, -2.8, 0); k.barril(9.2, 0.6); k.barril(10.0, 0.9, tin=(0.2, 0.36, 0.5))
    # cerca de chapa con la entrada delante
    ch = ["chapa", "chapa_ox"]
    def cerca(x0, z0, x1, z1):
        l = np.hypot(x1 - x0, z1 - z0); n = int(l / 1.7); a = np.arctan2(-(z1 - z0), x1 - x0)
        for i in range(n):
            t = (i + .5) / n
            if r.random() < .10: continue
            with k.en(x0 + (x1 - x0) * t, 0, z0 + (z1 - z0) * t, a + r.uniform(-.03, .03)): h = r.uniform(2.0, 2.5); k.chapa((-l / n / 2, 0, 0), (l / n / 2, 0, 0), (l / n / 2, h, .02), (-l / n / 2, h + r.uniform(-.1, .1), .02), ch[r.integers(2)], tuple(r.uniform(.75, 1.05) * np.array(B))); k.choque(0, 0, 0, l / n, h, .1)
    cerca(-15.2, 9.5, -15.2, -14.4); cerca(-15.2, -14.4, 15.4, -14.4); cerca(15.4, -14.4, 15.4, 6.0); cerca(-15.2, 9.5, -5.2, 11.4); 
    for x, z in ((-5.0, 11.5), (3.4, 12.4)): poste(k, x, z, 5.0, 0.12, "madera", (1.0, 0.85, 0.7))
    k.caja(-0.8, 4.3, 11.95, 8.6, 0.9, 0.12, "tabla", tinte("e0d6b8"), a=-0.107, sol=False); carcasa(k, -0.8, 11.95, 5.2, pi / 2 - 0.107, co[0], 3.8, sol=False)
    return k


SITIOS2 = dict(barco=barco, petroleo=petroleo, feria=feria, coloso=coloso, cohete=cohete, ballena=ballena, radar=radar, descarrilado=descarrilado, desguace=desguace)
MUEVE = dict(mov_balancin=mov_balancin, mov_noria=mov_noria, mov_barca=mov_barca, mov_plato=mov_plato)
