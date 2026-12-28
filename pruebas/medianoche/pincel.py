"""Las texturas de la autopista de medianoche, pintadas a mano (con ruido, brocha y paciencia) → texturas/me_*.png"""
import os
import numpy as np, cv2, cairocffi as cairo

SAL = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "texturas")
rn = np.random.default_rng(12)


def ruido(h, w, celda, oct=5, cae=0.5, sem=None):
    """Ruido que encaja al repetirse, de 0 a 1. `celda` en píxeles (o par alto, ancho)"""
    r = np.random.default_rng(sem) if sem is not None else rn
    cy, cx = celda if isinstance(celda, tuple) else (celda, celda)
    s, a, t = np.zeros((h, w), np.float32), 1.0, 0.0
    for _ in range(oct):
        ny, nx = max(1, round(h / cy)), max(1, round(w / cx))
        g = r.random((ny, nx), np.float32)
        g = np.pad(g, 2, "wrap")
        e = cv2.resize(g, ((nx + 4) * max(1, w // nx + 1), (ny + 4) * max(1, h // ny + 1)), interpolation=cv2.INTER_CUBIC)
        y0, x0 = 2 * e.shape[0] / (ny + 4), 2 * e.shape[1] / (nx + 4)
        m = np.float32([[ny and e.shape[1] / (nx + 4) * nx / w, 0, x0], [0, e.shape[0] / (ny + 4) * ny / h, y0]])
        s += a * cv2.warpAffine(e, m, (w, h), flags=cv2.INTER_LINEAR | cv2.WARP_INVERSE_MAP)
        t += a
        a *= cae
        cy, cx = max(1.0, cy / 2), max(1.0, cx / 2)
        if cy < 1.5 and cx < 1.5:
            break
    s /= t
    return np.clip((s - 0.5) * 1.7 + 0.5, 0, 1)


def lienzo(w, h):
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h)
    return s, cairo.Context(s)


def capa(s):
    b = np.frombuffer(s.get_data(), np.uint8).reshape(s.get_height(), s.get_width(), 4)
    return b.astype(np.float32) / 255.0          # BGRA premultiplicado


def grietas(w, h, n, largo, gordo, sem, ramas=0.25):
    """Grietas que encajan al repetirse: alfa de 0 a 1"""
    r = np.random.default_rng(sem)
    s, c = lienzo(w, h)
    c.set_line_cap(cairo.LINE_CAP_ROUND)

    def una(x, y, a, L, g):
        p = [(x, y)]
        for _ in range(int(L / 7)):
            a += r.normal(0, 0.34)
            x, y = x + np.cos(a) * 7, y + np.sin(a) * 7
            p.append((x, y))
            if g > 0.7 and r.random() < ramas * 0.12:
                una(x, y, a + r.choice([-1, 1]) * r.uniform(0.6, 1.4), L * r.uniform(0.2, 0.5), g * 0.6)
        for dx in (-w, 0, w):
            for dy in (-h, 0, h):
                for i in range(len(p) - 1):
                    c.set_line_width(max(0.5, g * (1 - 0.8 * i / len(p)) * r.uniform(0.6, 1.3)))
                    c.move_to(p[i][0] + dx, p[i][1] + dy)
                    c.line_to(p[i + 1][0] + dx, p[i + 1][1] + dy)
                    c.stroke()
    c.set_source_rgba(1, 1, 1, 1)
    for _ in range(n):
        una(r.uniform(0, w), r.uniform(0, h), r.uniform(0, 2 * np.pi), largo * r.uniform(0.4, 1.4), gordo * r.uniform(0.5, 1.2))
    return capa(s)[:, :, 3].copy()


def guarda(nom, im, a=None):
    im = np.clip(im, 0, 1)
    if im.ndim == 2:
        im = np.repeat(im[:, :, None], 3, 2)
    o = np.uint8(im[:, :, ::-1] * 255 + 0.5)
    if a is not None:
        o = np.dstack([o, np.uint8(np.clip(a, 0, 1) * 255 + 0.5)])
    cv2.imwrite(os.path.join(SAL, "me_%s.png" % nom), o)
    print(nom, o.shape)


def hormigon():
    """Hormigón viejo, 8 × 8 m: junta de encofrado, chorretones hacia abajo, desconchones. La v crece hacia abajo"""
    n = 1024
    g = 0.56 + 0.20 * (ruido(n, n, 300, 6, 0.55, 1) - 0.5) + 0.10 * (ruido(n, n, 40, 4, 0.6, 2) - 0.5)
    ch = ruido(n, n, (700, 26), 4, 0.6, 3)          # chorretones
    man = ruido(n, n, (320, 210), 3, 0.5, 4)
    g -= 0.20 * np.clip((ch - 0.52) * 3.0, 0, 1) * np.clip(man * 1.7 - 0.35, 0, 1)
    g += 0.13 * np.clip((ruido(n, n, (500, 18), 3, 0.5, 5) - 0.62) * 4, 0, 1)          # cal que ha llorado
    y, x = np.mgrid[0:n, 0:n]
    for p, k in ((256, 0.10), ):          # tablas del encofrado
        d = np.abs(((y + 3 * np.sin(x * 2 * np.pi / n * 2)) % p) - p / 2)
        g -= k * np.clip(1.6 - np.abs(d - p / 2 + 1), 0, 1)
        g += 0.03 * np.repeat(np.random.default_rng(9).normal(0, 1, (n // p, 1)), p, 0)
    d = np.abs((x % 512) - 256)
    g -= 0.11 * np.clip(1.8 - np.abs(d - 255), 0, 1)
    for i in range(4):          # agujeros de los tirantes
        for j in range(4):
            cv2.circle(g, (int(128 + 256 * i + 2), int(64 + 256 * j)), 5, float(0.30), -1, cv2.LINE_AA)
            cv2.circle(g, (int(128 + 256 * i + 2), int(66 + 256 * j)), 6, float(0.46), 1, cv2.LINE_AA)
    por = ruido(n, n, 5, 2, 0.6, 6)
    g -= 0.16 * np.clip((por - 0.86) * 7, 0, 1)
    gr = grietas(n, n, 12, 420, 2.0, 7)
    g = g * (1 - 0.55 * gr)
    g += 0.05 * np.roll(gr, 2, 0)
    c = np.dstack([g * 1.0, g * 1.005, g * 0.985])
    ox = np.clip((ruido(n, n, (420, 60), 4, 0.6, 8) - 0.66) * 4, 0, 1)[:, :, None]
    c = c * (1 - 0.5 * ox) + ox * 0.5 * np.array([0.44, 0.33, 0.22])
    mu = np.clip((ruido(n, n, 170, 5, 0.6, 10) - 0.60) * 3.0, 0, 1)[:, :, None]
    c = c * (1 - 0.30 * mu) + 0.30 * mu * np.array([0.33, 0.38, 0.30])
    guarda("hormigon", c)


def asfalto():
    """La calzada entera de ancho (la u va de pretil a pretil, 14 m) y 28 m de largo: rodadas, parches, brea, grietas y pintura gastada"""
    w, h = 1024, 2048
    pm = w / 14.0
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    m = x / pm
    g = 0.25 + 0.09 * (ruido(h, w, 380, 6, 0.55, 21) - 0.5) + 0.05 * (ruido(h, w, 60, 3, 0.6, 22) - 0.5)
    g += 0.085 * (rn.random((h, w), np.float32) - 0.5) + 0.05 * np.clip((ruido(h, w, 4, 1, 0.5, 23) - 0.72) * 5, 0, 1)
    for c in (1.75, 3.55, 5.2, 8.8, 10.45, 12.25):          # rodadas pulidas
        g += 0.045 * np.exp(-((m - c - 0.12 * np.sin(y / h * 2 * np.pi)) / 0.34) ** 2) * (0.6 + 0.8 * ruido(h, w, (500, 60), 3, 0.5, 24 + int(c)))
    for c in (2.65, 11.35, 6.9):          # aceite por el medio del carril
        g -= 0.075 * np.exp(-((m - c) / 0.42) ** 2) * np.clip(ruido(h, w, (420, 90), 4, 0.6, 31 + int(c)) * 1.8 - 0.3, 0, 1)
    or_ = np.clip(1 - np.minimum(m, 14 - m) / 1.0, 0, 1)          # tierra y cal en las orillas
    g += 0.16 * or_ ** 1.6 * ruido(h, w, (160, 60), 4, 0.6, 41)
    s, c = lienzo(w, h)          # parches
    r = np.random.default_rng(5)
    for _ in range(7):
        px, py, pw, ph = r.uniform(0, w), r.uniform(0, h), r.uniform(1.0, 3.6) * pm, r.uniform(1.5, 6.0) * pm
        for dy in (-h, 0, h):
            c.set_source_rgba(1, 1, 1, r.uniform(0.35, 0.9))
            c.rectangle(px, py + dy, pw, ph)
            c.fill()
    pa = cv2.GaussianBlur(capa(s)[:, :, 3], (5, 5), 0)
    g -= 0.055 * pa
    bo = np.abs(cv2.Laplacian(cv2.GaussianBlur(pa, (9, 9), 0), cv2.CV_32F))
    g -= 0.10 * np.clip(bo * 14, 0, 1)
    br = grietas(w, h, 9, 700, 5.0, 51, 0.1)          # brea sobre las grietas viejas
    g = g * (1 - 0.55 * br)
    gr = grietas(w, h, 46, 520, 2.6, 52, 0.7)
    fi = grietas(w, h, 150, 150, 1.1, 53, 0.9)
    g = g * (1 - 0.72 * np.clip(gr + 0.6 * fi, 0, 1))
    g += 0.10 * np.clip(np.roll(np.roll(gr, 2, 0), 1, 1) - gr, 0, 1)
    im = np.dstack([g * 1.0, g * 1.0, g * 1.01])
    s, c = lienzo(w, h)          # pintura
    def raya(xm, ym, an, la, col):
        c.set_source_rgba(*col)
        c.rectangle((xm - an / 2) * pm, ym * pm, an * pm, la * pm)
        c.fill()
    for i in range(4):
        raya(4.4, i * 7.0 + 1.0, 0.13, 3.0, (0.86, 0.87, 0.84, 1))
        raya(9.6, i * 7.0 + 1.0, 0.13, 3.0, (0.86, 0.87, 0.84, 1))
    for q in (6.88, 7.12):
        raya(q, 0, 0.11, 28.0, (0.80, 0.60, 0.16, 1))
    for q in (0.62, 13.38):
        raya(q, 0, 0.12, 28.0, (0.78, 0.62, 0.22, 0.9))
    p = capa(s)
    ga = np.clip((ruido(h, w, (90, 34), 5, 0.75, 61) - 0.42) * 5.5, 0, 1) * np.clip(1.15 - 1.1 * np.clip(gr + br, 0, 1), 0, 1) * 0.80
    ga *= 0.55 + 0.6 * ruido(h, w, (900, 300), 3, 0.5, 62)
    a = (p[:, :, 3] * ga)[:, :, None]
    im = im * (1 - a) + p[:, :, 2::-1] * ga[:, :, None]
    ho = np.clip((ruido(h, w, 7, 2, 0.6, 63) - 0.83) * 9, 0, 1) * np.clip(or_ * 1.6 + 0.1, 0, 1)          # hojarasca y basurilla
    im = im * (1 - 0.7 * ho[:, :, None]) + 0.7 * ho[:, :, None] * np.array([0.42, 0.34, 0.20])
    hu = np.clip((ruido(h, w, (420, 200), 5, 0.6, 64) - 0.60) * 5, 0, 1)          # lo mojado brilla: va en la alfa
    im *= (1 - 0.38 * hu)[:, :, None]
    guarda("asfalto", im, 1.0 - 0.9 * hu)


def tabla():
    """Tabla solapada pintada de blanco hace mucho: 4 × 4 m, 18 tablas"""
    n = 512
    y, x = np.mgrid[0:n, 0:n].astype(np.float32)
    k = 20
    t = (y / n * k) % 1.0
    f = np.floor(y / n * k).astype(int) % k
    r = np.random.default_rng(3)
    g = 0.72 + r.normal(0, 0.025, k)[f] + 0.05 * (0.5 - t)
    g -= 0.42 * np.clip(1 - t / 0.13, 0, 1) ** 1.3          # la sombra de la de arriba
    g += 0.10 * np.clip((t - 0.90) / 0.1, 0, 1)
    ju = r.integers(0, n, k)
    d = np.minimum(np.abs(x - ju[f]), n - np.abs(x - ju[f]))
    g -= 0.25 * np.clip(1.4 - d, 0, 1)
    ve = ruido(n, n, (9, 240), 4, 0.6, 71)
    g += 0.08 * (ve - 0.5)
    pe = np.clip((ruido(n, n, (26, 80), 5, 0.65, 72) - 0.64) * 5, 0, 1)          # pintura saltada
    g -= 0.17 * pe
    g -= 0.13 * np.clip((ruido(n, n, (420, 22), 3, 0.6, 73) - 0.55) * 3, 0, 1)
    c = np.dstack([g * 0.985, g * 1.0, g * 1.0])
    c = c * (1 - 0.3 * pe[:, :, None]) + 0.3 * pe[:, :, None] * np.array([0.42, 0.38, 0.33])
    guarda("tabla", c)


def teja():
    n = 512
    y, x = np.mgrid[0:n, 0:n].astype(np.float32)
    k, kx = 16, 14
    f = np.floor(y / n * k).astype(int) % k
    t = (y / n * k) % 1.0
    r = np.random.default_rng(8)
    u = (x / n * kx + 0.5 * (f % 2)) % kx
    i = np.floor(u).astype(int) % kx
    g = 0.30 + r.normal(0, 0.045, (k, kx))[f, i] - 0.18 * np.clip(1 - t / 0.16, 0, 1) - 0.12 * np.clip(1 - np.abs((u % 1.0) - 0.5) * -2 - 1.94 + 1, 0, 1) * 0
    g -= 0.16 * np.clip(1 - np.minimum(u % 1.0, 1 - u % 1.0) / 0.05, 0, 1)
    g += 0.10 * (ruido(n, n, 90, 5, 0.6, 81) - 0.5) + 0.05 * (rn.random((n, n), np.float32) - 0.5)
    mu = np.clip((ruido(n, n, 120, 5, 0.6, 82) - 0.6) * 4, 0, 1)[:, :, None]
    c = np.dstack([g * 1.0, g * 1.0, g * 1.06])
    guarda("teja", c * (1 - 0.4 * mu) + 0.4 * mu * np.array([0.24, 0.29, 0.19]))


def tierra():
    n = 512
    g = 0.21 + 0.16 * (ruido(n, n, 130, 6, 0.6, 91) - 0.5) + 0.12 * np.clip((ruido(n, n, 7, 2, 0.6, 92) - 0.66) * 4, 0, 1)
    c = np.dstack([g * 1.03, g * 0.98, g * 0.88])
    hi = np.clip((ruido(n, n, (16, 9), 3, 0.7, 93) * 0.6 + ruido(n, n, 150, 4, 0.5, 94) * 0.7 - 0.62) * 5, 0, 1)[:, :, None]
    guarda("tierra", c * (1 - 0.8 * hi) + 0.8 * hi * np.dstack([g * 0.75, g * 1.05, g * 0.55]))


# ------------------------------------------------------------------ carpintería: 4 × 4 casillas de 256 px (la alfa dice cuánto alumbra desde dentro)

def carpinteria():
    n = 256
    im = np.zeros((1024, 1024, 3), np.float32)
    lu = np.zeros((1024, 1024), np.float32)
    r = np.random.default_rng(4)

    def casilla(i, j, rgb, luz):
        im[j * n:j * n + n, i * n:i * n + n] = rgb
        lu[j * n:j * n + n, i * n:i * n + n] = luz

    def ventana(tipo, encendida, contras=False, fronton=False, roto=False):
        s, c = lienzo(n, n)
        l, lc = lienzo(n, n)
        blanco = (0.80, 0.82, 0.82)
        c.set_source_rgb(0.70, 0.725, 0.725)          # tabla de alrededor
        c.paint()
        for q in range(0, n, 25):
            c.set_source_rgba(0.12, 0.14, 0.15, 0.5)
            c.rectangle(0, q, n, 3)
            c.fill()
        x0, x1, y0, y1 = 62, 194, 40, 232
        if contras:
            for a in (6, 200):
                c.set_source_rgb(0.20, 0.235, 0.22)
                c.rectangle(a, y0, 50, y1 - y0)
                c.fill()
                for q in range(y0 + 8, y1 - 6, 9):
                    c.set_source_rgba(0.42, 0.47, 0.45, 0.55)
                    c.rectangle(a + 6, q, 38, 2.4)
                    c.fill()
                    c.set_source_rgba(0.02, 0.03, 0.03, 0.7)
                    c.rectangle(a + 6, q + 3, 38, 3)
                    c.fill()
                c.set_source_rgb(0.23, 0.265, 0.25)
                c.rectangle(a + 2, (y0 + y1) / 2 - 5, 46, 10)
                c.fill()
        c.set_source_rgba(0, 0, 0, 0.45)          # sombra del marco
        c.rectangle(x0 - 6, y0 - 2, x1 - x0 + 18, y1 - y0 + 16)
        c.fill()
        c.set_source_rgb(*blanco)
        c.rectangle(x0 - 10, y0 - 12, x1 - x0 + 20, y1 - y0 + 22)
        c.fill()
        c.rectangle(x0 - 16, y1 + 6, x1 - x0 + 32, 9)
        c.fill()
        if fronton:
            c.move_to(x0 - 20, y0 - 10)
            c.line_to(n / 2, 4)
            c.line_to(x1 + 20, y0 - 10)
            c.close_path()
            c.fill()
            c.set_source_rgba(0.1, 0.12, 0.12, 0.55)
            c.move_to(x0 - 4, y0 - 14)
            c.line_to(n / 2, 13)
            c.line_to(x1 + 4, y0 - 14)
            c.close_path()
            c.fill()
        hojas = [(x0, y0, x1, (y0 + y1) / 2 - 3), (x0, (y0 + y1) / 2 + 3, x1, y1)]
        for hx0, hy0, hx1, hy1 in hojas:
            c.set_source_rgb(0.025, 0.035, 0.045)
            c.rectangle(hx0, hy0, hx1 - hx0, hy1 - hy0)
            c.fill()
            if encendida:
                g = cairo.LinearGradient(0, y0, 0, y1)
                g.add_color_stop_rgb(0, 1.0, 0.62, 0.22)
                g.add_color_stop_rgb(1, 0.70, 0.30, 0.08)
                c.set_source(g)
                c.rectangle(hx0, hy0, hx1 - hx0, hy1 - hy0)
                c.fill()
                lc.set_source_rgba(1, 1, 1, 1)
                lc.rectangle(hx0, hy0, hx1 - hx0, hy1 - hy0)
                lc.fill()
            else:
                c.set_source_rgba(0.35, 0.45, 0.52, 0.10)          # reflejo
                c.move_to(hx0, hy1)
                c.line_to(hx0 + 60, hy0)
                c.line_to(hx0 + 90, hy0)
                c.line_to(hx0 + 30, hy1)
                c.close_path()
                c.fill()
        if tipo in ("cortina", "persiana"):
            for a, b in ((x0, x0 + 46), (x1 - 46, x1)) if tipo == "cortina" else ((x0, x1),):
                h1 = y1 if tipo == "cortina" else y0 + r.uniform(50, 110)
                q = a
                while q < b:
                    v = r.uniform(0.42, 0.62)
                    c.set_source_rgba(*((v, v * 0.62, v * 0.30) if encendida else (v * 0.8, v * 0.83, v * 0.8)), 0.92)
                    c.rectangle(q, y0, 7, h1 - y0)
                    c.fill()
                    lc.set_source_rgba(0, 0, 0, 0.4)
                    lc.rectangle(q, y0, 7, h1 - y0)
                    lc.fill()
                    q += 7
        if tipo == "alguien":          # alguien mira desde arriba
            for k in (c, lc):
                k.set_source_rgba(0.01, 0.01, 0.012, 1)
                k.arc(n / 2 + 8, 148, 19, 0, 7)
                k.fill()
                k.move_to(n / 2 - 34, y1)
                k.curve_to(n / 2 - 34, 178, n / 2 - 6, 170, n / 2 + 8, 168)
                k.curve_to(n / 2 + 24, 170, n / 2 + 50, 178, n / 2 + 50, y1)
                k.close_path()
                k.fill()
        for k, al in ((c, 1.0), (lc, 1.0)):          # listones
            k.set_source_rgba(*((0.74, 0.76, 0.76, al) if k is c else (0, 0, 0, al)))
            for q in (x0 + (x1 - x0) / 3, x0 + 2 * (x1 - x0) / 3):
                k.rectangle(q - 2, y0, 4, y1 - y0)
                k.fill()
            for hx0, hy0, hx1, hy1 in hojas:
                k.rectangle(hx0, (hy0 + hy1) / 2 - 2, hx1 - hx0, 4)
                k.fill()
            k.rectangle(x0, (y0 + y1) / 2 - 5, x1 - x0, 10)
            k.fill()
        if roto:
            c.set_source_rgb(0.32, 0.29, 0.25)
            for a, y in ((0.10, 90), (-0.13, 150), (0.05, 205)):
                c.save()
                c.translate(n / 2, y)
                c.rotate(a)
                c.rectangle(-86, -10, 172, 20)
                c.fill()
                c.restore()
            lc.set_source_rgba(0, 0, 0, 1)
            lc.rectangle(0, 80, n, 22)
            lc.rectangle(0, 140, n, 20)
            lc.fill()
        a, b = capa(s)[:, :, 2::-1].copy(), capa(l)
        su = ruido(n, n, (120, 24), 4, 0.6)[:, :, None]
        a *= 0.80 + 0.32 * su
        return a, b[:, :, 0] * (0.55 + 0.6 * ruido(n, n, 90, 3, 0.5)) if encendida else np.zeros((n, n), np.float32)

    casilla(0, 0, *ventana("", False))
    casilla(1, 0, *ventana("cortina", False))
    casilla(2, 0, *ventana("cortina", True))
    casilla(3, 0, *ventana("persiana", True))
    casilla(0, 1, *ventana("", False, contras=True))
    casilla(1, 1, *ventana("cortina", True, contras=True))
    casilla(2, 1, *ventana("persiana", False, contras=True, fronton=True))
    casilla(3, 1, *ventana("cortina", True, contras=True, fronton=True))
    casilla(0, 2, *ventana("alguien", True))
    casilla(1, 2, *ventana("", False, roto=True))
    # puerta con montante, puerta de cochera, barandilla, celosía y tablero liso
    s, c = lienzo(n, n)
    l, lc = lienzo(n, n)
    c.set_source_rgb(0.74, 0.76, 0.76)
    c.paint()
    c.set_source_rgb(0.12, 0.13, 0.12)
    c.rectangle(56, 40, 144, 216)
    c.fill()
    c.set_source_rgb(0.21, 0.12, 0.09)
    c.rectangle(64, 84, 128, 172)
    c.fill()
    for a, b, q, h in ((78, 100, 42, 60), (136, 100, 42, 60), (78, 176, 42, 64), (136, 176, 42, 64)):
        c.set_source_rgb(0.12, 0.06, 0.045)
        c.rectangle(a, b, q, h)
        c.fill()
        c.set_source_rgb(0.26, 0.155, 0.115)
        c.rectangle(a + 5, b + 5, q - 10, h - 10)
        c.fill()
    for k in (c, lc):
        k.set_source_rgba(1.0, 0.66, 0.26, 1) if k is c else k.set_source_rgba(1, 1, 1, 1)
        for i in range(4):
            k.rectangle(66 + i * 32, 48, 28, 28)
            k.fill()
    c.set_source_rgb(0.75, 0.62, 0.25)
    c.arc(182, 176, 5, 0, 7)
    c.fill()
    casilla(2, 2, capa(s)[:, :, 2::-1] * (0.8 + 0.3 * ruido(n, n, 60, 4)[:, :, None]), capa(l)[:, :, 0].copy())
    s, c = lienzo(n, n)
    c.set_source_rgb(0.62, 0.64, 0.64)
    c.paint()
    for q in range(4):
        for p in range(4):
            c.set_source_rgb(0.40, 0.42, 0.43)
            c.rectangle(p * 64 + 6, q * 64 + 8, 52, 48)
            c.fill()
            c.set_source_rgb(0.67, 0.69, 0.69)
            c.rectangle(p * 64 + 9, q * 64 + 12, 48, 44)
            c.fill()
    casilla(3, 2, capa(s)[:, :, 2::-1] * (0.7 + 0.45 * ruido(n, n, (200, 30), 4)[:, :, None]), 0)
    for i, (a, b, d) in enumerate((((0.86, 0.88, 0.88), 0.06, (900, 40)), ((0.30, 0.32, 0.33), 0.1, 60), ((0.95, 0.97, 1.0), 0.0, 50), ((0.10, 0.10, 0.11), 0.05, 60))):
        g = 1 - 0.32 * ruido(n, n, d, 4, 0.6)[:, :, None]
        casilla(i, 3, np.array(a)[None, None] * g, 1.0 if i == 2 else 0)
    guarda("carpinteria", im, lu)


def carteles():
    """Señales de autopista: 4 de 512 × 256 y la meta"""
    w, h = 1024, 1024
    s, c = lienzo(w, h)
    c.set_source_rgb(0.02, 0.02, 0.02)
    c.paint()
    def cartel(x, y, ww, hh, lineas, salida=None, fondo=(0.03, 0.26, 0.17)):
        c.set_source_rgb(*fondo)
        c.rectangle(x + 4, y + 4, ww - 8, hh - 8)
        c.fill()
        c.set_source_rgb(0.86, 0.90, 0.88)
        c.set_line_width(6)
        c.rectangle(x + 13, y + 13, ww - 26, hh - 26)
        c.stroke()
        for tx, px, py, tam, fl in lineas:
            c.select_font_face("DejaVu Sans Condensed", cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_BOLD)
            c.set_font_size(tam)
            an = c.text_extents(tx)[4]
            c.move_to(x + (ww - an) / 2 if px is None else x + px, y + py)
            c.show_text(tx)
            if fl is not None:
                c.save()
                c.translate(x + fl[0], y + fl[1])
                c.rotate(np.radians(fl[2]))
                c.move_to(-9, 40); c.line_to(-9, -6); c.line_to(-30, -6); c.line_to(0, -44); c.line_to(30, -6); c.line_to(9, -6); c.line_to(9, 40)
                c.close_path()
                c.fill()
                c.restore()
    cartel(0, 0, 512, 256, [("NINGUNA PARTE", None, 100, 54, None), ("3 km", None, 180, 60, None)])
    cartel(512, 0, 512, 256, [("CASA", 150, 110, 76, (90, 84, -35)), ("SIN SALIDA", None, 206, 58, None)])
    cartel(0, 256, 512, 256, [("OTRA VEZ", 44, 100, 60, None), ("AQUÍ", 44, 196, 68, (420, 150, 35))])
    cartel(512, 256, 512, 256, [("MEDIANOCHE", None, 104, 60, None), ("00:00", None, 206, 84, None)], fondo=(0.05, 0.14, 0.32))
    cartel(0, 512, 1024, 256, [("ÚLTIMA SALIDA", None, 172, 108, None)], fondo=(0.42, 0.05, 0.04))
    cartel(0, 768, 512, 256, [("EL ATAJO", 40, 104, 58, None), ("ES PEOR", 40, 196, 58, (430, 150, -35))])
    cartel(512, 768, 512, 256, [("DESPACIO", None, 104, 66, None), ("LE OYEN", None, 200, 66, None)], fondo=(0.55, 0.42, 0.05))
    a = capa(s)[:, :, 2::-1].copy()
    ma = np.clip((ruido(h, w, (240, 40), 5, 0.6) - 0.5) * 2.4, 0, 1)[:, :, None]
    ox = np.clip((ruido(h, w, 90, 5, 0.65) - 0.68) * 5, 0, 1)[:, :, None]
    a = a * (0.92 - 0.35 * ma)
    a = a * (1 - 0.7 * ox) + 0.7 * ox * np.array([0.24, 0.13, 0.07])
    guarda("carteles", a)


if __name__ == "__main__":
    for f in (hormigon, asfalto, tabla, teja, tierra, carpinteria, carteles):
        f()
