"""Piezas para levantar edificios: muros con huecos, chapas, tubos, muebles… Cada una deja su malla, sus choques y sus sitios.
+z es la fachada (mira al camino), +y arriba. Las unidades son metros"""
import numpy as np, ctypes as ct, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from capas import NOM, LETRAS, LETRAS2, PAPEL, RELOJ
F = np.float32
CAPA = {n: i for i, n in enumerate(NOM)}
ESC = {"adobe": 2.6, "yeso": 3.2, "hormigon": 4.0, "chapa": 1.5, "chapa_ox": 1.5, "metal": 1.8, "tabla": 1.1, "madera": 1.0, "ladrillo": 2.3, "teja": 3.0, "cemento": 4.5, "baldosa": 1.7, "bloques": 2.7,
       "goma": 0.7, "lona": 1.6, "cristal": 1.6, "carton": 0.6, "oxido": 1.6, "paja": 1.0, "piel": 0.4, "letreros": 1.0, "letreros2": 1.0, "papeles": 1.0, "relojes": 1.0, "pisos_a": 6.4, "pisos_b": 6.4, "viejo": 6.4, "oficina": 6.4, "bajos": 6.4, "bajos2": 6.4, "asfalto": 5.0, "acera": 2.4, "pintadas": 1.0, "seto": 1.6, "medianera": 3.2, "pared": 4.0}
L = ct.CDLL("/tmp/hi/rayos.so")
fp = lambda a: a.ctypes.data_as(ct.POINTER(ct.c_float))
B = (1.0, 1.0, 1.0)


def giro(a):
    c, s = np.cos(a), np.sin(a)
    return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])


class K:
    def __init__(s, sem=1):
        s.r = np.random.default_rng(sem)
        s.P, s.N, s.C, s.U, s.M, s.T = [], [], [], [], [], []
        s.n = 0
        s.R, s.o = np.eye(3), np.zeros(3); s._pl = []
        s.cajas, s.botin, s.serv, s.luces, s.notas, s.vidrio = [], [], [], [], [], []
        s.paso = 1.15; s.ampl = {}

    # --- dónde
    def en(s, x=0, y=0, z=0, a=0.0, R=None):
        s._pl.append((s.R, s.o)); s.o = s.o + s.R @ np.array([x, y, z], float); s.R = s.R @ (giro(a) if R is None else R); return s

    def __enter__(s): return s

    def __exit__(s, *a): s.R, s.o = s._pl.pop()

    def w(s, p): return np.asarray(p, float) @ s.R.T + s.o

    def yaw(s): return float(np.arctan2(s.R[0, 2], s.R[2, 2]))

    def pon(s, p, n, uv, t, capa, tin=B, brillo=0.0, emite=0.0, vidrio=False):
        p = s.w(p); n = np.asarray(n, float) @ s.R.T; t = np.asarray(t, int).reshape(-1, 3)
        g = np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]]); m = (n[t[:, 0]] + n[t[:, 1]] + n[t[:, 2]])
        f = (g * m).sum(1) > 0; t = t.copy(); t[f] = t[f][:, [0, 2, 1]]          # (Godot: caras a derechas)
        k = len(p); c = np.asarray(tin, float); c = np.tile(c, (k, 1)) if c.ndim == 1 else c
        s.P.append(p); s.N.append(n); s.C.append(c); s.U.append(np.asarray(uv, float)); s.M.append(np.tile([CAPA[capa], brillo, emite, 0.0], (k, 1))); s.T.append(t + s.n)
        if vidrio: s.vidrio.append((s.n, s.n + k))
        s.n += k

    def rect(s, o, u, v, capa, tin=B, paso=None, uv=None, dos=False, gira=False, **q):
        """Plano desde o con lados u (horizontal) y v; mira hacia u×v. uv = (x0,y0,x1,y1) dentro de la capa, o a escala real"""
        o, u, v = (np.asarray(a, float) for a in (o, u, v)); lu, lv = np.linalg.norm(u), np.linalg.norm(v)
        if lu < 1e-4 or lv < 1e-4: return
        p = paso or s.paso; nu, nv = max(1, int(np.ceil(lu / p - 0.15))), max(1, int(np.ceil(lv / p - 0.15)))
        a, b = np.meshgrid(np.linspace(0, 1, nu + 1), np.linspace(0, 1, nv + 1)); a, b = a.ravel(), b.ravel()
        P = o + a[:, None] * u + b[:, None] * v; n = np.cross(u, v); n = n / np.linalg.norm(n)
        if uv is None:
            e = ESC[capa] * s.ampl.get(capa, 1.0); d = s.r.random(2) if capa not in ("baldosa",) else np.zeros(2); x, y = a * lu / e + d[0], -b * lv / e + d[1]
            if gira: x, y = y, x
        else:
            x, y = uv[0] + (uv[2] - uv[0]) * a, uv[3] + (uv[1] - uv[3]) * b
        i = np.arange((nu + 1) * (nv + 1)).reshape(nv + 1, nu + 1); A, C_, D, E = i[:-1, :-1].ravel(), i[:-1, 1:].ravel(), i[1:, :-1].ravel(), i[1:, 1:].ravel()
        t = np.concatenate([np.stack([A, C_, E], 1), np.stack([A, E, D], 1)])
        s.pon(P, np.tile(n, (len(P), 1)), np.stack([x, y], 1), t, capa, tin, **q)
        if dos: s.pon(P, np.tile(-n, (len(P), 1)), np.stack([x, y], 1), t, capa, tin, **q)

    def choque(s, x, y0, z, w, h, d):
        p = s.w([x, y0 + h / 2, z]); s.cajas.append([*p, w / 2, h / 2, d / 2, s.yaw()])

    def caja(s, x, y, z, w, h, d, capa, tin=B, a=0.0, sol=True, caras="xXyYzZ", capaY=None, **q):
        """Caja apoyada en y, centrada en x, z"""
        with s.en(x, y, z, a):
            X, Z = w / 2, d / 2; g = q.pop("gira", False)
            if "Z" in caras: s.rect((-X, 0, Z), (w, 0, 0), (0, h, 0), capa, tin, gira=g, **q)
            if "z" in caras: s.rect((X, 0, -Z), (-w, 0, 0), (0, h, 0), capa, tin, gira=g, **q)
            if "X" in caras: s.rect((X, 0, Z), (0, 0, -d), (0, h, 0), capa, tin, gira=g, **q)
            if "x" in caras: s.rect((-X, 0, -Z), (0, 0, d), (0, h, 0), capa, tin, gira=g, **q)
            if "Y" in caras: s.rect((-X, h, Z), (w, 0, 0), (0, 0, -d), capaY or capa, tin, gira=g, **q)
            if "y" in caras and s.o[1] > 0.04: s.rect((-X, 0, -Z), (w, 0, 0), (0, 0, d), capaY or capa, tin, gira=g, **q)
            if sol: s.choque(0, 0, 0, w, h, d)

    def cil(s, a, b, r0, r1=None, n=12, capa="metal", tin=B, tapas=(True, True), sol=False, capaT=None, tinT=None, partes=1, **q):
        if s.ampl: q_ = max(r0, r1 or 0); n = 3 if q_ < .03 else min(n, 5) if q_ < .12 else min(n, 8) if q_ < .4 else min(n, 14) if q_ < 2 else n; tapas = tapas if q_ > .03 else (False, False)          # (la ciudad va ligera)
        a, b = np.asarray(a, float), np.asarray(b, float); r1 = r0 if r1 is None else r1; e = b - a; h = np.linalg.norm(e); e = e / h
        x = np.cross(e, [0, 0, 1.0] if abs(e[2]) < 0.9 else [1.0, 0, 0]); x /= np.linalg.norm(x); y = np.cross(e, x)
        f = np.linspace(0, 2 * np.pi, n + 1); d = np.cos(f)[:, None] * x + np.sin(f)[:, None] * y
        P, U, Nn = [], [], []; es = ESC[capa]; vu = max(1, round(2 * np.pi * max(r0, r1) / es)) if 2 * np.pi * max(r0, r1) > es * 0.6 else 2 * np.pi * max(r0, r1) / es
        for i in range(partes + 1):
            t = i / partes; P.append(a + e * h * t + d * (r0 + (r1 - r0) * t)); Nn.append(d + e * (r0 - r1) / h); U.append(np.stack([f / (2 * np.pi) * vu, np.full(n + 1, -h * t / es)], 1))
        i = np.arange((n + 1) * (partes + 1)).reshape(partes + 1, n + 1); A, C_, D, E = i[:-1, :-1].ravel(), i[:-1, 1:].ravel(), i[1:, :-1].ravel(), i[1:, 1:].ravel()
        Nn = np.concatenate(Nn); Nn /= np.linalg.norm(Nn, axis=1, keepdims=True)
        s.pon(np.concatenate(P), Nn, np.concatenate(U), np.concatenate([np.stack([A, C_, E], 1), np.stack([A, E, D], 1)]), capa, tin, **q)
        for k, (c, r, sg) in enumerate(((a, r0, -1), (b, r1, 1))):
            if tapas[k] and r > 0.004:
                P = np.vstack([c, c + d[:-1] * r]); t = np.stack([np.zeros(n, int), 1 + np.arange(n), 1 + (np.arange(n) + 1) % n], 1); es = ESC[capaT or capa]
                s.pon(P, np.tile(e * sg, (n + 1, 1)), np.vstack([[0, 0], np.stack([np.cos(f[:-1]), np.sin(f[:-1])], 1) * r]) / es, t, capaT or capa, tinT if tinT is not None else tin, **q)
        if sol:
            m = (a + b) / 2; R = max(r0, r1); g = np.abs(e) * h / 2 + R * np.sqrt(np.clip(1 - e * e, 0, 1)); s.choque(m[0], m[1] - g[1], m[2], 2 * g[0], 2 * g[1], 2 * g[2])

    def tubo(s, ps, r, n=8, capa="metal", tin=B, **q):
        for a, b in zip(ps[:-1], ps[1:]): s.cil(a, b, r, r, n, capa, tin, **q)

    def bola(s, c, r, capa="metal", tin=B, n=12, m=7, corte=1.0, **q):
        """Esfera (o casquete, corte<1) de radio r (o rx, ry, rz)"""
        if s.ampl: q_ = float(np.max(r)); n, m = (min(n, 5), min(m, 4)) if q_ < .12 else (min(n, 9), min(m, 6)) if q_ < .8 else (n, m)
        r = np.broadcast_to(np.asarray(r, float), (3,)); u, v = np.meshgrid(np.linspace(0, 2 * np.pi, n + 1), np.linspace(0, np.pi * corte, m + 1)); u, v = u.ravel(), v.ravel()
        d = np.stack([np.sin(v) * np.sin(u), np.cos(v), np.sin(v) * np.cos(u)], 1); nn = d / r; nn /= np.linalg.norm(nn, axis=1, keepdims=True)
        i = np.arange((n + 1) * (m + 1)).reshape(m + 1, n + 1); A, C_, D, E = i[:-1, :-1].ravel(), i[:-1, 1:].ravel(), i[1:, :-1].ravel(), i[1:, 1:].ravel(); t = np.concatenate([np.stack([A, C_, E], 1), np.stack([A, E, D], 1)])
        P = np.asarray(c) + d * r; a2 = np.linalg.norm(np.cross(P[t[:, 1]] - P[t[:, 0]], P[t[:, 2]] - P[t[:, 0]]), axis=1); s.pon(P, nn, np.stack([u / 6.283 * max(1, round(6.283 * r[0] / ESC[capa])), v * r[1] / ESC[capa]], 1), t[a2 > 1e-7], capa, tin, **q)

    def aro(s, c, eje, R, r, n=16, m=8, capa="goma", tin=B, ancho=1.0, **q):
        """Toro (neumático)"""
        if s.ampl: n, m = (min(n, 10), min(m, 5)) if R < 1 else (min(n, 16), min(m, 6)); m = 3 if r < .03 else m
        e = np.asarray(eje, float); e = e / np.linalg.norm(e); x = np.cross(e, [0, 0, 1.0] if abs(e[2]) < 0.9 else [1.0, 0, 0]); x /= np.linalg.norm(x); y = np.cross(e, x)
        u, v = np.meshgrid(np.linspace(0, 2 * np.pi, n + 1), np.linspace(0, 2 * np.pi, m + 1)); u, v = u.ravel()[:, None], v.ravel()[:, None]; d = np.cos(u) * x + np.sin(u) * y; nn = np.cos(v) * d + np.sin(v) * e
        P = np.asarray(c) + d * (R + r * np.cos(v)) + e * r * ancho * np.sin(v); i = np.arange((n + 1) * (m + 1)).reshape(m + 1, n + 1); A, C_, D, E = i[:-1, :-1].ravel(), i[:-1, 1:].ravel(), i[1:, :-1].ravel(), i[1:, 1:].ravel()
        s.pon(P, nn, np.hstack([u * R, v * r]) / ESC[capa], np.concatenate([np.stack([A, C_, E], 1), np.stack([A, E, D], 1)]), capa, tin, **q)

    # --- obra
    def muro(s, x0, z0, x1, z1, h, gr=0.25, fuera="yeso", dentro=None, tin=B, tind=None, huecos=(), y=0.0, alto=None, canto=None, tapa=True, zocalo=None):
        """Muro de (x0,z0) a (x1,z1): lo de fuera queda a la derecha según se va (z1>z0 → +x… con el orden de las agujas visto desde arriba).
        huecos = [(desde, hasta, abajo, arriba)]. alto = función de 0..1 con la altura (muros rotos)"""
        dentro = dentro or fuera; tind = tin if tind is None else tind; canto = canto or fuera
        v = np.array([x1 - x0, z1 - z0], float); l = np.linalg.norm(v); a = np.arctan2(-v[1], v[0])
        with s.en(x0, y, z0, a):          # ahora x va por el muro y fuera es +z
            if alto is not None: return s._roto(l, gr, fuera, dentro, tin, tind, huecos, alto)
            Z = gr / 2; cs = sorted({0.0, l, *[q for h_ in huecos for q in h_[:2]]})
            for a0, a1 in zip(cs[:-1], cs[1:]):
                hs = sorted([h_ for h_ in huecos if h_[0] < a1 - 1e-6 and h_[1] > a0 + 1e-6], key=lambda q: q[2]); yy = 0.0; tr = []
                for h_ in hs:
                    if h_[2] > yy: tr.append((yy, h_[2]))
                    yy = h_[3]
                if yy < h: tr.append((yy, h))
                w = a1 - a0
                for y0, y1 in tr:
                    s.rect((a0, y0, Z), (w, 0, 0), (0, y1 - y0, 0), fuera, tin); s.rect((a1, y0, -Z), (-w, 0, 0), (0, y1 - y0, 0), dentro, tind)
                    if y1 >= h - 1e-6 and tapa: s.rect((a0, y1, Z), (w, 0, 0), (0, 0, -gr), canto, tin)
                    s.choque((a0 + a1) / 2, y0, 0, w, y1 - y0, gr)
            for a0, a1, y0, y1 in huecos:
                s.rect((a0, y0, Z), (0, 0, -gr), (0, y1 - y0, 0), canto, tin); s.rect((a1, y0, -Z), (0, 0, gr), (0, y1 - y0, 0), canto, tin)
                if y1 < h: s.rect((a0, y1, -Z), (a1 - a0, 0, 0), (0, 0, gr), canto, tin)
                if y0 > 0.02: s.rect((a0, y0, Z), (a1 - a0, 0, 0), (0, 0, -gr), canto, tin)
            for x, sg in ((0, -1), (l, 1)): s.rect((x, 0, Z * sg * 1.0), (0, 0, -gr * sg), (0, h, 0), canto, tin)
            if zocalo:
                cs = [0.0] + [q for h_ in sorted(huecos) if h_[2] < 0.3 for q in h_[:2]] + [l]
                for a0, a1 in zip(cs[::2], cs[1::2]): s.rect((a0, 0, Z + 0.012), (a1 - a0, 0, 0), (0, zocalo[0], 0), fuera, zocalo[1]); s.rect((a0, zocalo[0], Z + 0.012), (a1 - a0, 0, 0), (0, 0, -0.012), fuera, zocalo[1], paso=9)

    def _roto(s, l, gr, fuera, dentro, tin, tind, huecos, alto):
        n = max(2, int(l / (0.42 if not s.ampl else 0.8))); x = np.linspace(0, l, n + 1); Z = gr / 2
        for h_ in huecos:
            for q in h_[:2]: x[np.argmin(np.abs(x - q))] = q
        t = np.array([alto(a / l) for a in x])
        for i in range(n):
            a0, a1 = x[i], x[i + 1]; m = (a0 + a1) / 2; h_ = next((q for q in huecos if q[0] <= m <= q[1]), None); tr = [(0.0, None)] if h_ is None else ([(0.0, h_[2])] if h_[2] > 0.05 else []) + ([(h_[3], None)] if min(t[i], t[i + 1]) > h_[3] + 0.1 else [])
            for y0, y1 in tr:
                ya, yb = (t[i], t[i + 1]) if y1 is None else (y1, y1)
                if min(ya, yb) <= y0 + 0.03: continue
                for z, sg, c, k in ((Z, 1, fuera, tin), (-Z, -1, dentro, tind)):
                    nv = max(1, int(np.ceil((max(ya, yb) - y0) / (0.9 if not s.ampl else 2.6)))); P = [(a, y0 + (b - y0) * j / nv, z) for j in range(nv + 1) for a, b in ((a0, ya), (a1, yb))]; e = ESC[c]; P = np.array(P, float)
                    P[:, 2] += sg * 0.03 * np.sin(P[:, 0] * 5.1 + P[:, 1] * 3.7 + sg); q = np.arange(nv)[:, None] * 2 + np.array([[0, 1, 3, 0, 3, 2]])
                    s.pon(P, np.tile([0, 0, sg], (len(P), 1)), np.stack([P[:, 0] / e * sg, -P[:, 1] / e], 1), q, c, k)
                s.rect((a0, ya, Z), (a1 - a0, yb - ya, 0), (0, 0, -gr), fuera, tin); s.choque(m, y0, 0, a1 - a0, min(ya, yb) - y0, gr)
        for h_ in huecos:
            for a, sg in ((h_[0], 1), (h_[1], -1)):
                y1 = min(h_[3], alto(a / l)); s.rect((a, h_[2], Z * sg), (0, 0, -gr * sg), (0, y1 - h_[2], 0), fuera, tin)
        for a, sg, h1 in ((0, -1, t[0]), (l, 1, t[-1])): s.rect((a, 0, Z * sg), (0, 0, -gr * sg), (0, h1, 0), fuera, tin)

    def losa(s, x0, z0, x1, z1, y, gr=0.12, capa="cemento", tin=B, paso=0.8, sol=True, capaA=None, tinA=None):
        """Suelo o techo. y = cara de arriba"""
        w, d = x1 - x0, z1 - z0; s.rect((x0, y, z1), (w, 0, 0), (0, 0, -d), capa, tin, paso=paso)
        if y - gr > 0.05: s.rect((x0, y - gr, z0), (w, 0, 0), (0, 0, d), capaA or capa, tinA or tin)
        s.caja((x0 + x1) / 2, max(0.0, y - gr) if y - gr > 0 else y - gr, (z0 + z1) / 2, w, gr, d, capa, tin, sol=False, caras="xXzZ")
        if sol: s.choque((x0 + x1) / 2, y - gr, (z0 + z1) / 2, w, gr, d)

    def chapa(s, a, b, c, d, capa="chapa", tin=B, ondas=0.0, sol=None):
        """Plancha de cuatro esquinas (a→b abajo, d→c arriba) vista por las dos caras; la onda baja de d hacia a"""
        a, b, c, d = (np.asarray(q, float) for q in (a, b, c, d)); s.rect(a, b - a, d - a, capa, tin, dos=True)

    def ventana(s, w, h, n=2, m=2, marco=(0.42, 0.52, 0.55), roto=False, prof=0.06, rejas=False):
        """En el plano xy, desde la esquina de abajo, mirando a +z"""
        g = 0.055
        for x in np.linspace(0, w, n + 1): s.caja(np.clip(x, g / 2, w - g / 2), 0, 0, g, h, prof, "metal", marco, sol=False, paso=3)
        for y in np.linspace(0, h, m + 1): s.caja(w / 2, np.clip(y - g / 2, 0, h - g), 0, w, g, prof, "metal", marco, sol=False, paso=3)
        for i in range(n):
            for j in range(m):
                if roto and s.r.random() < 0.45: continue
                s.rect((w * i / n, h * j / m, 0), (w / n, 0, 0), (0, h / m, 0), "cristal", B, dos=True, brillo=1.0, vidrio=True)
        if rejas:
            for x in np.arange(0.12, w, 0.14): s.cil((x, 0, 0.09), (x, h, 0.09), 0.012, n=5, tin=(0.2, 0.2, 0.2), tapas=(False, False))

    def puerta(s, w, h, tin=(0.45, 0.60, 0.62), abre=0.0, capa="tabla", mano=1):
        with s.en(0 if mano > 0 else w, 0, 0, -abre * mano):
            x = w / 2 * mano; s.caja(x, 0.02, 0, w, h - 0.03, 0.05, capa, tin, sol=False)
            for y in (0.25, h / 2, h - 0.35): s.caja(x, y, 0.035, w - 0.06, 0.12, 0.03, capa, [c * 0.85 for c in tin], sol=False, gira=True)
            for z in (0.06, -0.06): s.bola(((w - 0.1) * mano, h * 0.48, z), 0.03, tin=(0.7, 0.6, 0.35), n=8, m=5, brillo=0.6)
            if abre: s.choque(x, 0, 0, w, h, 0.06)

    def letrero(s, t, w, h, x=0, y=0, z=0, a=0.0, dos=False, emite=0.0, gr=0.05):
        """Centrado en x, y"""
        u = LETRAS[t] if t in LETRAS else LETRAS2[t]; ca = "letreros" if t in LETRAS else "letreros2"; e = 0.004; u = (u[0] + e, u[1] + e, u[2] - e, u[3] - e)
        with s.en(x, y - h / 2, z, a):
            s.rect((-w / 2, 0, gr / 2), (w, 0, 0), (0, h, 0), ca, B, uv=u, emite=emite, paso=2.5); s.caja(0, 0, 0, w, h, gr * 0.98, "metal", (0.35, 0.34, 0.32), sol=False, caras="xXyY" + ("" if dos else "z"), paso=3)
            if dos: s.rect((w / 2, 0, -gr / 2), (-w, 0, 0), (0, h, 0), ca, B, uv=u, emite=emite, paso=2.5)

    def reloj(s, t, w, h, x, y, z, a=0.0, emite=0.10):
        u = RELOJ[t]
        with s.en(x, y, z, a): s.rect((-w / 2, -h / 2, 0), (w, 0, 0), (0, h, 0), "relojes", B, uv=u, emite=emite, paso=3)

    def papel(s, t, w, h, x, y, z, a=0.0, tuerce=0.0, emite=0.0):
        u = PAPEL[t]; c, q = np.cos(tuerce), np.sin(tuerce)
        with s.en(x, y, z, a): s.rect((-w / 2 * c + h / 2 * q, -h / 2 * c - w / 2 * q, 0), (w * c, w * q, 0), (-h * q, h * c, 0), "papeles", B, uv=u, emite=emite, paso=3)

    # --- cosas
    def barril(s, x, z, y=0, tin=(0.55, 0.25, 0.16), tumbado=False, a=0.0, capa="metal"):
        with s.en(x, y, z, a):
            e = (lambda t: (0, t, 0)) if not tumbado else (lambda t: (t - 0.44, 0.29, 0)); s.cil(e(0), e(0.88), 0.285, n=14, capa=capa, tin=tin)
            for t in (0.02, 0.30, 0.58, 0.86): s.cil(e(t - 0.015), e(t + 0.015), 0.30, n=14, capa=capa, tin=[c * 0.9 for c in tin])
            s.choque(0, 0, 0, 0.58 if not tumbado else 0.9, 0.9 if not tumbado else 0.58, 0.58)

    def rueda(s, x, z, y=0, R=0.33, tumbada=True, a=0.0, llanta=True, incl=0.0):
        with s.en(x, y, z, a):
            if tumbada:
                s.aro((0, 0.11, 0), (0, 1, 0), R - 0.10, 0.10, ancho=1.05)
                if llanta: s.cil((0, 0.04, 0), (0, 0.17, 0), R - 0.13, n=14, capa="metal", tin=(0.62, 0.62, 0.62))
            else:
                e = np.array([np.sin(incl), 0, np.cos(incl)]) if False else np.array([0, np.sin(incl), np.cos(incl)]); s.aro((0, R * np.cos(incl) + 0.02, 0), e, R - 0.10, 0.10, ancho=1.05)

    def pila(s, x, z, n=4, y=0):
        for i in range(n): s.rueda(x + s.r.uniform(-0.03, 0.03), z + s.r.uniform(-0.03, 0.03), y + i * 0.215, a=s.r.uniform(0, 6), llanta=False)
        s.choque(x, y, z, 0.6, n * 0.215, 0.6)

    def pale(s, x, z, y=0, a=0.0):
        with s.en(x, y, z, a):
            for i in range(6): s.caja(-0.5 + i * 0.2, 0.11, 0, 0.13, 0.022, 0.8, "tabla", (0.9, 0.82, 0.72), sol=False, paso=2, gira=False)
            for k in (-0.35, 0, 0.35): s.caja(0, 0.0, k, 1.15, 0.11, 0.09, "tabla", (0.75, 0.68, 0.6), sol=False, paso=2, gira=True)
            s.choque(0, 0, 0, 1.15, 0.135, 0.8)

    def carton(s, x, z, y=0, w=0.5, h=0.36, d=0.4, a=0.0): s.caja(x, y, z, w, h, d, "carton", (1, 0.98, 0.95), a=a, uvs=None) if False else s.caja(x, y, z, w, h, d, "carton", (1, 0.98, 0.95), a=a)

    def cajon(s, x, z, y=0, l=0.8, a=0.0, tin=(0.80, 0.72, 0.58)):
        with s.en(x, y, z, a):
            s.caja(0, 0, 0, l, l * 0.8, l, "tabla", tin); g = 0.07; h = l * 0.8
            for sx in (-1, 1):
                for sz in (-1, 1): s.caja(sx * (l / 2 - g / 2 + 0.012), 0, sz * (l / 2 - g / 2 + 0.012), g, h + 0.012, g, "tabla", [c * 0.8 for c in tin], sol=False, paso=3)
            for y_ in (0.0, h - g):
                for sz in (-1, 1): s.caja(0, y_, sz * (l / 2 + 0.004), l, g, 0.03, "tabla", [c * 0.8 for c in tin], sol=False, paso=3, gira=True); s.caja(sz * (l / 2 + 0.004), y_, 0, 0.03, g, l, "tabla", [c * 0.8 for c in tin], sol=False, paso=3, gira=True)

    def estante(s, x, z, w=2.0, h=2.0, d=0.45, n=4, a=0.0, tin=(0.45, 0.50, 0.46), trastos=True, botin=1):
        with s.en(x, 0, z, a):
            for sx in (-1, 1):
                for sz in (-1, 1): s.caja(sx * (w / 2 - 0.02), 0, sz * (d / 2 - 0.02), 0.04, h, 0.04, "metal", tin, sol=False, paso=3)
            sitios = []
            for i in range(n):
                y = 0.12 + i * (h - 0.16) / (n - 1); s.caja(0, y, 0, w, 0.03, d, "metal", tin, sol=False, paso=2)
                for k in np.arange(-w / 2 + 0.28, w / 2 - 0.2, 0.48): sitios.append((k, y + 0.03))
            s.r.shuffle(sitios)
            for k, y in sitios[:botin]:
                if y < 1.55: s.mete(k, y, 0, 0)
            if trastos:
                for k, y in sitios[botin:]:
                    q = s.r.random()
                    if q < 0.28: s.carton(k, 0, y, 0.34, 0.24, 0.30, a=s.r.uniform(-0.3, 0.3))
                    elif q < 0.44: s.bote(k, 0, y)
                    elif q < 0.55: s.bote(k - 0.08, 0.05, y); s.bote(k + 0.09, -0.04, y)
                    elif q < 0.63 and i > 0: s.caja(k, y, 0, 0.36, 0.13, 0.26, "metal", (0.7, 0.2, 0.15), a=0.2, sol=False, paso=3)
            s.choque(0, 0, 0, w, h, d)

    def bote(s, x, z, y=0, r=0.07, h=0.2, tin=None):
        tin = tin or [(0.75, 0.25, 0.15), (0.2, 0.4, 0.6), (0.85, 0.7, 0.2), (0.25, 0.45, 0.28)][s.r.integers(4)]; s.cil((x, y, z), (x, y + h, z), r, n=9, tin=tin, capaT="metal", tinT=(0.7, 0.7, 0.7))

    def mesa(s, x, z, w=1.5, h=0.78, d=0.75, a=0.0, capa="madera", tin=(1.2, 1.1, 1.0), botin=0):
        with s.en(x, 0, z, a):
            s.caja(0, h - 0.05, 0, w, 0.05, d, capa, tin, sol=False)
            for sx in (-1, 1):
                for sz in (-1, 1): s.caja(sx * (w / 2 - 0.06), 0, sz * (d / 2 - 0.06), 0.06, h - 0.05, 0.06, capa, [c * 0.85 for c in tin], sol=False, paso=3)
            s.choque(0, 0, 0, w, h, d)
            for i in range(botin): s.mete(-w / 2 + w * (i + 0.5) / botin, h, 0, 0)

    def silla(s, x, z, a=0.0, tin=(0.6, 0.45, 0.3), tirada=False):
        R = None if not tirada else giro(a) @ np.array([[1, 0, 0], [0, 0.05, -1], [0, 1, 0.05]], float)
        with s.en(x, 0.23 if tirada else 0, z, a, R):
            s.caja(0, 0.43, 0, 0.42, 0.04, 0.42, "madera", tin, sol=False, paso=3)
            for sx in (-1, 1):
                for sz in (-1, 1): s.caja(sx * 0.18, 0, sz * 0.18, 0.04, 0.43 if sz > 0 else 0.92, 0.04, "madera", tin, sol=False, paso=3)
            for y in (0.62, 0.80): s.caja(0, y, -0.18, 0.4, 0.09, 0.025, "madera", tin, sol=False, paso=3, gira=True)
        if not tirada: s.choque(x, 0, z, 0.42, 0.9, 0.42)

    def cama(s, x, z, a=0.0, tin=(0.55, 0.42, 0.36), w=0.95):
        with s.en(x, 0, z, a):
            s.caja(0, 0.14, 0, w, 0.16, 1.95, "metal", (0.35, 0.34, 0.33), sol=False); s.caja(0, 0.30, 0, w - 0.04, 0.17, 1.88, "lona", (0.95, 0.90, 0.80), sol=False); s.caja(0, 0.31, 0.32, w + 0.02, 0.175, 1.25, "lona", tin, sol=False); s.bola((0, 0.50, -0.72), (0.30, 0.08, 0.17), "lona", (1.1, 1.05, 0.95))
            for z_ in (-0.98, 0.98): s.tubo([(-w / 2, 0, z_), (-w / 2, 0.8, z_), (w / 2, 0.8, z_), (w / 2, 0, z_)], 0.02, 6, tin=(0.35, 0.34, 0.33))
            s.choque(0, 0, 0, w, 0.5, 1.95)

    def nevera(s, x, z, a=0.0):
        with s.en(x, 0, z, a): s.caja(0, 0, 0, 0.8, 1.85, 0.7, "metal", (0.75, 0.18, 0.14)); s.papel("nevera", 0.72, 1.55, 0, 0.98, 0.353, emite=0.35)

    def banco(s, x, z, w=2.6, a=0.0, botin=1):
        """Banco de trabajo con panel de herramientas"""
        with s.en(x, 0, z, a):
            s.mesa(0, 0, w, 0.92, 0.75, capa="tabla", tin=(0.75, 0.62, 0.50)); s.caja(0, 0.25, 0, w - 0.1, 0.03, 0.6, "tabla", (0.7, 0.6, 0.5), sol=False)
            s.caja(0, 0.95, -0.34, w, 1.0, 0.03, "tabla", (0.55, 0.62, 0.60), sol=False)
            for i in range(int(w / 0.16)):          # llaves y martillos colgados
                k = -w / 2 + 0.12 + i * 0.16; q = s.r.random(); h = s.r.uniform(0.18, 0.38); y = 1.80
                if q < 0.6: s.caja(k, y - h, -0.31, 0.028, h, 0.012, "metal", (0.75, 0.75, 0.78), sol=False, paso=3, brillo=0.5); s.cil((k, y - h, -0.31), (k, y - h, -0.296), 0.034, n=7, tin=(0.75, 0.75, 0.78), brillo=0.5)
                elif q < 0.85: s.cil((k, y - h, -0.305), (k, y, -0.305), 0.013, n=6, capa="madera", tin=(1.6, 1.3, 1)); s.caja(k, y - 0.03, -0.305, 0.12, 0.045, 0.045, "metal", (0.4, 0.4, 0.42), sol=False, paso=3)
            s.caja(w / 2 - 0.3, 0.92, 0.12, 0.16, 0.16, 0.26, "metal", (0.25, 0.42, 0.6), sol=False, paso=3); s.caja(w / 2 - 0.3, 1.0, 0.31, 0.2, 0.09, 0.1, "metal", (0.25, 0.42, 0.6), sol=False, paso=3); s.cil((w / 2 - 0.42, 1.03, 0.40), (w / 2 - 0.18, 1.03, 0.40), 0.01, n=5)          # tornillo de banco
            for i in range(botin): s.mete(-w / 2 + 0.5 + i * 0.7, 0.92, 0.05, 0)

    def lampara(s, x, y, z, fuerza=1.0, tipo="globo"):
        if tipo == "globo": s.cil((x, y, z), (x, y + 0.5, z), 0.008, n=4, tin=(0.1, 0.1, 0.1), tapas=(False, False)); s.cil((x, y - 0.02, z), (x, y + 0.12, z), 0.17, 0.04, n=12, tin=(0.25, 0.4, 0.34), tapas=(False, True)); s.bola((x, y - 0.03, z), 0.055, "metal", (1.6, 1.4, 1.0), n=8, m=6, emite=1.0)
        elif tipo == "tubo": s.caja(x, y, z, 1.25, 0.05, 0.12, "metal", (0.8, 0.8, 0.8), sol=False, paso=3); s.cil((x - 0.58, y - 0.03, z), (x + 0.58, y - 0.03, z), 0.022, n=7, tin=(1.5, 1.6, 1.6), emite=1.0)
        s.luces.append([*s.w([x, y - 0.18, z]), fuerza])

    def surtidor(s, x, z, a=0.0, tin=(0.72, 0.18, 0.13)):
        with s.en(x, 0, z, a):
            s.caja(0, 0, 0, 0.62, 0.12, 0.5, "cemento", (0.9, 0.9, 0.9), sol=False); s.caja(0, 0.12, 0, 0.52, 1.05, 0.40, "metal", tin); s.caja(0, 1.17, 0, 0.54, 0.42, 0.42, "metal", (0.92, 0.90, 0.84)); s.cil((0, 1.59, -0.02), (0, 1.59, 0.02), 0.0001) if False else None
            s.cil((0, 1.79, -0.09), (0, 1.79, 0.09), 0.20, n=18, tin=(0.95, 0.92, 0.84), emite=0.35)
            for sg in (1, -1):
                with s.en(0, 0, 0, 0 if sg > 0 else np.pi):
                    s.papel("panel", 0.42, 0.26, 0, 1.38, 0.213); s.caja(0, 0.30, 0.205, 0.40, 0.66, 0.012, "metal", [min(1, c * 1.15) for c in tin], sol=False, paso=3)
            s.tubo([(0.27, 1.05, 0), (0.36, 0.95, 0), (0.40, 0.45, 0.04), (0.36, 0.25, 0.08), (0.32, 0.42, 0.10), (0.30, 0.86, 0.10)], 0.018, 7, "goma", (0.6, 0.6, 0.6)); s.caja(0.29, 0.84, 0.10, 0.05, 0.16, 0.09, "metal", (0.3, 0.3, 0.32), sol=False, paso=3)
            s.servicio("gasolina", 0, 1.0, 0.45)

    # --- sitios
    def mete(s, x, y, z, k=0): s.botin.append([*s.w([x, y, z]), s.yaw(), k])          # k: 0 cosa pequeña, 1 grande en el suelo

    def servicio(s, t, x, y, z): s.serv.append([t, *s.w([x, y, z]), s.yaw()])

    def nota(s, x, y, z, a=0.0):
        with s.en(x, y, z, a): s.papel("nota", 0.2, 0.28, 0, 0, 0); s.notas.append([*s.w([0, 0, 0]), s.yaw()])

    # --- luz
    def cierra(s, rayos=96):
        P, N_ = np.concatenate(s.P).astype(F), np.concatenate(s.N).astype(F); C_, U, M, T = np.concatenate(s.C), np.concatenate(s.U), np.concatenate(s.M), np.concatenate(s.T)
        v = np.zeros(len(P), bool)
        for a, b in s.vidrio: v[a:b] = True
        s.tri = np.ascontiguousarray(P[T[~v[T[:, 0]]]].reshape(-1, 9), F); L.prepara(fp(s.tri), len(s.tri)); ao = np.empty(len(P), F); L.cielo(fp(P), fp(N_), len(P), rayos, ct.c_float(26.0), ct.c_float(0.0), ct.c_float(0.45), fp(ao)); la = np.zeros(len(P), F)
        if s.luces: q = np.array(s.luces, F); L.lampara(fp(P), fp(N_), len(P), fp(q), len(q), fp(la))
        M[:, 3] = np.clip(la, 0, 1); s.m = (P, N_, C_, U, M, T, ao); return s

    def al_sol(s, sol):          # sol en coordenadas del edificio
        P, N_ = s.m[0], s.m[1]; o = np.empty(len(P), F); q = np.array(sol, F); L.prepara(fp(s.tri), len(s.tri)); L.sol(fp(P), fp(N_), len(P), fp(q), ct.c_float(0.02), 10, ct.c_float(80.0), fp(o)); return o
