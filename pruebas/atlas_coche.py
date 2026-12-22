"""Dibuja texturas/coche.png: el atlas de los coches (2048x2048, RGB = color, alfa = brillo).
Rejilla de 16x16 casillas de 128 px. Las casillas se citan igual en scripts/Malla.gd.
Uso: python3 pruebas/atlas_coche.py"""
import math, random
import cairocffi as cairo
import numpy as np, cv2

U = 128
N = 16 * U
random.seed(5)
rng = np.random.default_rng(5)
COL = np.zeros((N, N, 3), np.uint8)
BRI = np.zeros((N, N), np.uint8)


def lienzo(w, h, fondo):
    s = cairo.ImageSurface(cairo.FORMAT_RGB24, w, h)
    c = cairo.Context(s)
    c.set_source_rgb(*fondo)
    c.paint()
    return s, c


def arr(s):
    w, h = s.get_width(), s.get_height()
    a = np.frombuffer(s.get_data(), np.uint8).reshape(h, s.get_stride() // 4, 4)[:, :w, :3]
    return a[:, :, ::-1].copy()


def ruido(w, h, esc, amp):
    """ruido suave en 0 +- amp (float32)"""
    a = np.zeros((h, w), np.float32)
    k = 1.0
    for e in esc:
        r = rng.random((max(2, int(h / e) + 2), max(2, int(w / e) + 2))).astype(np.float32)
        a += cv2.resize(r, (w, h), interpolation=cv2.INTER_CUBIC) * k
        k *= 0.6
    a -= a.mean()
    return a / (np.abs(a).max() + 1e-6) * amp


def pon(x, y, w, h, dibujo, brillo=0.5, grano=0.03, sucio=0.0, rayas=0, tinte_sucio=(0.55, 0.43, 0.29)):
    """dibujo(ctx, w, h, gctx) pinta el color y, si quiere, el brillo en gctx"""
    W, H = int(w * U), int(h * U)
    s, c = lienzo(W, H, (0.5, 0.5, 0.5))
    g, gc = lienzo(W, H, (brillo, brillo, brillo))
    dibujo(c, W, H, gc)
    for _ in range(rayas):
        x0, y0 = random.random() * W, random.random() * H
        an = random.gauss(0, 0.35)
        l = random.uniform(8, W * 0.25)
        for q, v, a in ((c, 1.0, 0.18), (gc, 0.2, 0.3)):
            q.set_source_rgba(v, v, v, a)
            q.set_line_width(random.uniform(0.6, 1.3))
            q.move_to(x0, y0)
            q.line_to(x0 + math.cos(an) * l, y0 + math.sin(an) * l)
            q.stroke()
    a = arr(s).astype(np.float32)
    b = arr(g)[:, :, 0].astype(np.float32)
    if grano > 0:
        n = ruido(W, H, (40, 13, 4, 1.5), grano)
        a *= (1.0 + n)[:, :, None]
    if sucio > 0:
        m = np.clip(ruido(W, H, (60, 20, 7, 2), 1.0) * 0.8 + 0.25, 0, 1) * sucio
        a = a * (1 - m[:, :, None]) + np.array(tinte_sucio, np.float32) * 255 * m[:, :, None]
        b *= 1 - m * 0.8
    X, Y = int(x * U), int(y * U)
    COL[Y:Y + H, X:X + W] = np.clip(a, 0, 255).astype(np.uint8)
    BRI[Y:Y + H, X:X + W] = np.clip(b, 0, 255).astype(np.uint8)


def rect(c, x, y, w, h, col, a=1.0):
    c.set_source_rgba(*col, a)
    c.rectangle(x, y, w, h)
    c.fill()


def rr(c, x, y, w, h, r):
    c.new_sub_path()
    c.arc(x + w - r, y + r, r, -math.pi / 2, 0)
    c.arc(x + w - r, y + h - r, r, 0, math.pi / 2)
    c.arc(x + r, y + h - r, r, math.pi / 2, math.pi)
    c.arc(x + r, y + r, r, math.pi, 1.5 * math.pi)
    c.close_path()


def grad(c, x, y, w, h, paradas, vertical=True):
    g = cairo.LinearGradient(x, y, x if vertical else x + w, y + h if vertical else y)
    for p in paradas:
        g.add_color_stop_rgba(p[0], *p[1], p[2] if len(p) > 2 else 1.0)
    c.set_source(g)
    c.rectangle(x, y, w, h)
    c.fill()


def radial(c, cx, cy, r, paradas):
    g = cairo.RadialGradient(cx, cy, 0, cx, cy, r)
    for p in paradas:
        g.add_color_stop_rgba(p[0], *p[1], p[2] if len(p) > 2 else 1.0)
    c.set_source(g)
    c.arc(cx, cy, r, 0, 2 * math.pi)
    c.fill()


def disco(c, cx, cy, r, col, a=1.0):
    c.set_source_rgba(*col, a)
    c.arc(cx, cy, r, 0, 2 * math.pi)
    c.fill()


def linea(c, pts, col, g, a=1.0):
    c.set_source_rgba(*col, a)
    c.set_line_width(g)
    c.set_line_cap(cairo.LINE_CAP_ROUND)
    c.move_to(*pts[0])
    for p in pts[1:]:
        c.line_to(*p)
    c.stroke()


def texto(c, t, cx, cy, tam, col, fuente="DejaVu Sans Condensed", a=1.0, ancho=None):
    c.select_font_face(fuente, cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_BOLD)
    c.set_font_size(tam)
    e = c.text_extents(t)
    if ancho and e[2] > ancho:
        c.set_font_size(tam * ancho / e[2])
        e = c.text_extents(t)
    c.set_source_rgba(*col, a)
    c.move_to(cx - e[2] / 2 - e[0], cy - e[3] / 2 - e[1])
    c.show_text(t)


# junta entre chapas: raya oscura con el canto iluminado al lado
def junta(c, x0, y0, x1, y1, g=3.0):
    linea(c, [(x0, y0), (x1, y1)], (0.05, 0.05, 0.06), g)
    dx, dy = (1, 0) if abs(x1 - x0) < abs(y1 - y0) else (0, 1)
    linea(c, [(x0 + dx * g, y0 + dy * g), (x1 + dx * g, y1 + dy * g)], (1, 1, 1), g * 0.5, 0.7)


# ------------------------------------------------------------ chapa
def panel(c, w, h, g):
    rect(c, 0, 0, w, h, (0.9, 0.9, 0.9))
    m = w * 0.09
    for k in range(14):
        t = k / 14.0
        c.set_source_rgba(0, 0, 0, 0.035 * (1 - t))
        c.set_line_width(m / 14 + 0.6)
        c.rectangle(m * t, m * t, w - 2 * m * t, h - 2 * m * t)
        c.stroke()
    e = w * 0.022
    grad(c, 0, 0, w, e, [(0, (1, 1, 1)), (1, (0.97, 0.97, 0.97))])
    rect(c, 0, h - e, w, e, (0.55, 0.55, 0.55))
    rect(c, 0, 0, e, h, (1, 1, 1), 0.7)
    rect(c, w - e, 0, e, h, (0.6, 0.6, 0.6), 0.8)


pon(0, 0, 2, 2, panel, 0.55, 0.05, 0.06, 26)
pon(2, 0, 2, 2, lambda c, w, h, g: rect(c, 0, 0, w, h, (0.95, 0.95, 0.95)), 0.8, 0.02, 0.0, 14)


def reflejos(c, w, h, k=1.0):
    for x, an, a in ((0.12, 0.13, 0.16), (0.3, 0.05, 0.13), (0.66, 0.2, 0.10)):
        g = cairo.LinearGradient(0, 0, 0, h)
        g.add_color_stop_rgba(0, 0.85, 0.93, 1.0, a * k)
        g.add_color_stop_rgba(1, 0.85, 0.93, 1.0, 0.02)
        c.set_source(g)
        d = h * 0.55
        c.move_to(x * w + d, 0)
        c.line_to(x * w + an * w + d, 0)
        c.line_to(x * w + an * w, h)
        c.line_to(x * w, h)
        c.close_path()
        c.fill()


def goma(c, w, h, m):
    c.set_source_rgb(0.03, 0.03, 0.035)
    c.rectangle(0, 0, w, h)
    rr(c, m, m, w - 2 * m, h - 2 * m, m * 1.8)
    c.set_fill_rule(cairo.FILL_RULE_EVEN_ODD)
    c.fill()
    c.set_fill_rule(cairo.FILL_RULE_WINDING)


def fondo_cristal(c, w, h):
    grad(c, 0, 0, w, h, [(0, (0.42, 0.53, 0.62)), (0.35, (0.2, 0.26, 0.32)), (1, (0.07, 0.085, 0.1))])


def asiento(c, cx, h, k, col=(0.035, 0.035, 0.04)):
    c.set_source_rgb(*col)
    rr(c, cx - 26 * k, h * 0.52, 52 * k, h * 0.6, 14 * k)
    c.fill()
    rr(c, cx - 15 * k, h * 0.33, 30 * k, 30 * k, 9 * k)
    c.fill()
    rect(c, cx - 7 * k, h * 0.42, 3 * k, 26 * k, col)
    rect(c, cx + 4 * k, h * 0.42, 3 * k, 26 * k, col)


def piloto(c, cx, h, k):
    # casco con visera y hombros con arneses
    c.set_source_rgb(0.12, 0.13, 0.17)
    rr(c, cx - 34 * k, h * 0.6, 68 * k, h * 0.5, 20 * k)
    c.fill()
    rect(c, cx - 18 * k, h * 0.6, 7 * k, h * 0.4, (0.6, 0.1, 0.08))
    rect(c, cx + 11 * k, h * 0.6, 7 * k, h * 0.4, (0.6, 0.1, 0.08))
    disco(c, cx, h * 0.42, 23 * k, (0.75, 0.74, 0.7))
    c.set_source_rgb(0.05, 0.06, 0.09)
    rr(c, cx - 19 * k, h * 0.38, 38 * k, 15 * k, 6 * k)
    c.fill()
    rect(c, cx - 3 * k, h * 0.42 - 23 * k, 6 * k, 17 * k, (0.7, 0.1, 0.08))


def lateral(c, w, h, g):
    fondo_cristal(c, w, h)
    asiento(c, w * 0.62, h, 1.15)
    reflejos(c, w, h)
    goma(c, w, h, w * 0.035)


def parabrisas(c, w, h, g):
    fondo_cristal(c, w, h)
    asiento(c, w * 0.29, h, 1.05)
    asiento(c, w * 0.71, h, 1.05)
    piloto(c, w * 0.71, h, 1.0)
    rect(c, 0, h * 0.86, w, h * 0.14, (0.09, 0.085, 0.08))
    c.set_source_rgb(0.02, 0.02, 0.02)
    c.set_line_width(6)
    c.arc(w * 0.71, h * 0.93, 30, math.pi, 2 * math.pi)
    c.stroke()
    grad(c, 0, 0, w, h * 0.2, [(0, (0.1, 0.25, 0.3), 0.85), (1, (0.1, 0.25, 0.3), 0.0)])
    reflejos(c, w, h, 1.2)
    rect(c, w * 0.485, h * 0.06, w * 0.03, h * 0.1, (0.03, 0.03, 0.03))
    rr(c, w * 0.45, h * 0.1, w * 0.1, h * 0.09, 5)
    c.fill()
    goma(c, w, h, h * 0.035)
    for x in (0.2, 0.55):
        linea(c, [(w * x, h * 0.97), (w * (x + 0.27), h * 0.8)], (0.02, 0.02, 0.02), 4)


def luneta(c, w, h, g):
    fondo_cristal(c, w, h)
    for x in (0.25, 0.5, 0.75):
        asiento(c, w * x, h, 0.85)
    for k in range(9):
        y = h * (0.16 + k * 0.085)
        linea(c, [(w * 0.07, y), (w * 0.93, y)], (0.45, 0.25, 0.13), 1.6, 0.6)
    reflejos(c, w, h, 1.1)
    goma(c, w, h, h * 0.035)


def cristal(c, w, h, g):
    fondo_cristal(c, w, h)
    reflejos(c, w, h, 1.2)
    goma(c, w, h, w * 0.03)


pon(4, 0, 2, 2, lateral, 0.9, 0.02)
pon(6, 0, 4, 2, parabrisas, 0.9, 0.02)
pon(10, 0, 4, 2, luneta, 0.9, 0.02)
pon(14, 0, 2, 2, cristal, 0.9, 0.02)


# ------------------------------------------------------------ luces y rejillas
def faro_r(c, w, h, g):
    r = w * 0.5
    rect(c, 0, 0, w, h, (0.5, 0.5, 0.5))
    radial(c, r, r, r, [(0, (0.95, 0.95, 0.95)), (0.85, (0.85, 0.86, 0.88)), (0.93, (0.35, 0.36, 0.38)), (1, (0.75, 0.76, 0.78))])
    radial(c, r, r, r * 0.82, [(0, (1, 1, 0.95)), (0.22, (1, 0.97, 0.8)), (0.45, (0.75, 0.78, 0.8)), (0.75, (0.93, 0.95, 0.97)), (1, (0.45, 0.48, 0.52))])
    for k in range(-6, 7):
        x = r + k * r * 0.12
        d = math.sqrt(max(0, (r * 0.8) ** 2 - (x - r) ** 2))
        linea(c, [(x, r - d), (x, r + d)], (0.3, 0.33, 0.38), 1.4, 0.35)
    linea(c, [(r * 0.45, r * 0.62), (r * 0.85, r * 0.4)], (1, 1, 1), 9, 0.55)


def faro_rect(c, w, h, g):
    # el intermitente queda a la izquierda (el lado de fuera del coche)
    rect(c, 0, 0, w, h, (0.08, 0.08, 0.09))
    grad(c, w * 0.02, h * 0.04, w * 0.96, h * 0.92, [(0, (0.95, 0.96, 0.98)), (0.1, (0.4, 0.42, 0.45)), (0.92, (0.6, 0.62, 0.66)), (1, (0.95, 0.95, 0.97))])
    grad(c, w * 0.05, h * 0.1, w * 0.17, h * 0.8, [(0, (1, 0.72, 0.25)), (0.5, (1, 0.5, 0.08)), (1, (0.75, 0.3, 0.03))])
    for k in range(7):
        linea(c, [(w * 0.05, h * (0.18 + k * 0.105)), (w * 0.22, h * (0.18 + k * 0.105))], (0.6, 0.25, 0.02), 1.5, 0.6)
    grad(c, w * 0.25, h * 0.1, w * 0.7, h * 0.8, [(0, (0.55, 0.6, 0.66)), (0.5, (0.86, 0.9, 0.94)), (1, (0.4, 0.44, 0.5))])
    for x in (0.43, 0.76):
        radial(c, w * x, h * 0.5, w * 0.16, [(0, (1, 1, 0.94)), (0.3, (1, 0.97, 0.8)), (0.6, (0.7, 0.74, 0.8)), (1, (0.95, 0.97, 1))])
    for k in range(14):
        x = w * (0.27 + k * 0.05)
        linea(c, [(x, h * 0.1), (x, h * 0.9)], (0.35, 0.4, 0.46), 1.2, 0.35)
    linea(c, [(w * 0.3, h * 0.22), (w * 0.9, h * 0.22)], (1, 1, 1), 6, 0.6)


def rombos(c, x, y, w, h, p, col, a):
    c.save()
    c.rectangle(x, y, w, h)
    c.clip()
    k = -h
    while k < w + h:
        linea(c, [(x + k, y), (x + k + h, y + h)], col, 1.1, a)
        linea(c, [(x + k + h, y), (x + k, y + h)], col, 1.1, a)
        k += p
    c.restore()


def trasero(partes, vertical):
    def f(c, w, h, g):
        rect(c, 0, 0, w, h, (0.04, 0.04, 0.045))
        m = min(w, h) * 0.06
        t = 0.0
        for fr, col in partes:
            if vertical:
                x, y, ww, hh = m, m + (h - 2 * m) * t, w - 2 * m, (h - 2 * m) * fr - m * 0.5
            else:
                x, y, ww, hh = m + (w - 2 * m) * t, m, (w - 2 * m) * fr - m * 0.5, h - 2 * m
            o = tuple(v * 0.45 for v in col)
            cl = tuple(min(1, v * 0.8 + 0.35) for v in col)
            grad(c, x, y, ww, hh, [(0, cl), (0.25, col), (0.8, o), (1, col)])
            rombos(c, x, y, ww, hh, 9, (0, 0, 0), 0.22)
            t += fr
    return f


R, A, B = (0.86, 0.05, 0.04), (1.0, 0.5, 0.06), (0.9, 0.9, 0.9)
pon(0, 2, 2, 2, faro_r, 0.85, 0.0)
pon(2, 2, 3, 2, faro_rect, 0.85, 0.0)
pon(5, 2, 1, 2, trasero([(0.28, A), (0.5, R), (0.22, B)], True), 0.8, 0.0)
pon(6, 2, 3, 1, trasero([(0.3, A), (0.48, R), (0.22, B)], False), 0.8, 0.0)


def pil_red(c, w, h, g):
    r = w / 2
    rect(c, 0, 0, w, h, (0.6, 0.6, 0.62))
    radial(c, r, r, r, [(0, (1, 0.35, 0.25)), (0.3, (0.9, 0.06, 0.04)), (0.8, (0.55, 0.02, 0.02)), (0.86, (0.2, 0.2, 0.2)), (1, (0.85, 0.85, 0.87))])
    rombos(c, r * 0.4, r * 0.4, r * 1.2, r * 1.2, 7, (0, 0, 0), 0.25)


pon(6, 3, 1, 1, pil_red, 0.8, 0.0)
pon(7, 3, 1, 1, trasero([(1.0, A)], False), 0.8, 0.0)


def foco_led(c, w, h, g):
    rect(c, 0, 0, w, h, (0.05, 0.05, 0.06))
    for i in range(3):
        for j in range(3):
            radial(c, w * (0.2 + i * 0.3), h * (0.2 + j * 0.3), w * 0.13, [(0, (1, 1, 1)), (0.5, (1, 0.98, 0.88)), (1, (0.35, 0.36, 0.4))])


pon(8, 3, 1, 1, foco_led, 0.8, 0.0)


def lamas(c, w, h, g):
    rect(c, 0, 0, w, h, (0.02, 0.02, 0.025))
    n = 8
    for k in range(n):
        y = h * (0.06 + k * 0.9 / n)
        grad(c, w * 0.02, y, w * 0.96, h * 0.05, [(0, (0.92, 0.93, 0.95)), (0.5, (0.6, 0.61, 0.63)), (1, (0.2, 0.2, 0.22))])
    c.set_source_rgb(0.85, 0.86, 0.88)
    c.set_line_width(w * 0.018)
    c.rectangle(w * 0.01, h * 0.015, w * 0.98, h * 0.97)
    c.stroke()
    # insignia: una tuerca
    for r, col in ((0.2, (0.86, 0.87, 0.89)), (0.165, (0.7, 0.1, 0.07)), (0.08, (0.9, 0.9, 0.92))):
        for i in range(7):
            an = i * math.pi / 3
            p = (w / 2 + math.cos(an) * h * r * 1.15, h / 2 + math.sin(an) * h * r * 1.15)
            c.move_to(*p) if i == 0 else c.line_to(*p)
        c.set_source_rgb(*col)
        c.fill()
    for k in range(n):
        rect(g, w * 0.02, h * (0.06 + k * 0.9 / n), w * 0.96, h * 0.05, (1, 1, 1))


def panal(c, w, h, g):
    rect(c, 0, 0, w, h, (0.015, 0.015, 0.018))
    a = w / 12
    for j in range(-1, 15):
        for i in range(-1, 14):
            cx = i * a * 1.02 + (a * 0.51 if j % 2 else 0)
            cy = j * a * 0.88
            c.new_path()
            for k in range(7):
                an = math.pi / 6 + k * math.pi / 3
                p = (cx + math.cos(an) * a * 0.55, cy + math.sin(an) * a * 0.55)
                c.move_to(*p) if k == 0 else c.line_to(*p)
            c.set_source_rgb(0.23, 0.235, 0.25)
            c.set_line_width(3.2)
            c.stroke()
    c.set_source_rgb(0.1, 0.1, 0.11)
    c.set_line_width(w * 0.05)
    c.rectangle(0, 0, w, h)
    c.stroke()


def radiador(c, w, h, g):
    rect(c, 0, 0, w, h, (0.03, 0.03, 0.035))
    for k in range(9):
        x = w * (0.05 + k * 0.103)
        grad(c, x, h * 0.05, w * 0.055, h * 0.9, [(0, (0.16, 0.16, 0.17)), (0.4, (0.42, 0.43, 0.45)), (1, (0.12, 0.12, 0.13))], False)
    c.set_source_rgb(0.2, 0.2, 0.21)
    c.set_line_width(w * 0.05)
    c.rectangle(0, 0, w, h)
    c.stroke()


pon(9, 2, 3, 2, lamas, 0.4, 0.0)
pon(12, 2, 2, 2, panal, 0.35, 0.0, 0.12)
pon(14, 2, 2, 2, radiador, 0.4, 0.02, 0.12)


# ------------------------------------------------------------ goma y materiales
def banda_mixta(c, w, h, g):
    rect(c, 0, 0, w, h, (0.025, 0.025, 0.025))
    n = 8
    for j in range(n):
        y = j * h / n
        for x, ww, d in ((0.0, 0.17, 0), (0.21, 0.24, 0.35), (0.49, 0.24, 0.7), (0.77, 0.23, 0.2)):
            yy = y + d * h / n
            for q in (yy, yy - h):
                grad(c, x * w, q + 3, ww * w, h / n - 7, [(0, (0.2, 0.195, 0.19)), (0.25, (0.115, 0.11, 0.105)), (1, (0.085, 0.08, 0.08))])
    for k in range(3):
        rect(c, (0.18 + k * 0.28) * w, 0, w * 0.022, h, (0.02, 0.02, 0.02))


def banda_tacos(c, w, h, g):
    rect(c, 0, 0, w, h, (0.17, 0.135, 0.09))
    n = 4
    for j in range(n):
        y = j * h / n
        for x, ww, d, hh in ((0.0, 0.22, 0.0, 0.62), (0.27, 0.21, 0.42, 0.6), (0.52, 0.21, 0.0, 0.6), (0.78, 0.22, 0.42, 0.62)):
            for q in (y + d * h / n, y + d * h / n - h):
                grad(c, x * w, q, ww * w, hh * h / n, [(0, (0.27, 0.26, 0.25)), (0.18, (0.13, 0.125, 0.12)), (0.9, (0.09, 0.085, 0.085)), (1, (0.02, 0.02, 0.02))])


def banda_lisa(c, w, h, g):
    grad(c, 0, 0, w, h, [(0, (0.06, 0.06, 0.06)), (0.2, (0.1, 0.1, 0.1)), (0.5, (0.12, 0.118, 0.115)), (0.8, (0.1, 0.1, 0.1)), (1, (0.06, 0.06, 0.06))], False)
    rect(c, w * 0.12, 0, 3, h, (0.75, 0.15, 0.1), 0.5)


pon(0, 4, 2, 2, banda_mixta, 0.2, 0.1, 0.16)
pon(2, 4, 2, 2, banda_tacos, 0.15, 0.1, 0.18)
pon(4, 4, 2, 2, banda_lisa, 0.35, 0.05, 0.05)


def madera(c, w, h, g):
    n = 5
    for k in range(n):
        b = random.uniform(0.75, 1.05)
        rect(c, 0, k * h / n, w, h / n, (0.62 * b, 0.42 * b, 0.24 * b))
        for _ in range(18):
            y = (k + random.random()) * h / n
            linea(c, [(0, y), (w * 0.5, y + random.uniform(-3, 3)), (w, y + random.uniform(-3, 3))], (0.3, 0.18, 0.09), random.uniform(0.6, 2), 0.35)
        rect(c, 0, k * h / n, w, 3.5, (0.1, 0.06, 0.03))
        for x in (0.05, 0.95):
            disco(c, w * x, (k + 0.5) * h / n, 4, (0.25, 0.24, 0.23))


def cuero(c, w, h, g):
    rect(c, 0, 0, w, h, (0.92, 0.9, 0.88))
    n = 4
    for k in range(n):
        grad(c, k * w / n, 0, w / n, h, [(0, (0.45, 0.43, 0.42)), (0.2, (0.95, 0.93, 0.9)), (0.75, (0.88, 0.86, 0.84)), (1, (0.4, 0.38, 0.37))], False)
        c.set_dash([6, 5])
        linea(c, [((k + 0.08) * w / n, 0), ((k + 0.08) * w / n, h)], (1, 1, 1), 1.6, 0.5)
        c.set_dash([])
    rect(c, 0, 0, w, h * 0.05, (0.3, 0.3, 0.3), 0.6)


def diamante(c, w, h, g):
    rect(c, 0, 0, w, h, (0.62, 0.63, 0.65))
    a = w / 10
    for j in range(21):
        for i in range(21):
            cx, cy = i * a * 0.5, j * a * 0.5
            if (i + j) % 2:
                continue
            c.save()
            c.translate(cx, cy)
            c.rotate(math.pi / 4 if (i // 1 + j) % 4 == 0 else -math.pi / 4)
            c.scale(1, 0.32)
            for d, col in ((2.2, (0.32, 0.33, 0.35)), (0, (0.93, 0.94, 0.96))):
                c.arc(0, d, a * 0.33, 0, 2 * math.pi)
                c.set_source_rgb(*col)
                c.fill()
            c.restore()


def oxido(c, w, h, g):
    rect(c, 0, 0, w, h, (0.5, 0.29, 0.17))


def motor(c, w, h, g):
    rect(c, 0, 0, w, h, (0.17, 0.17, 0.18))
    for k in range(9):
        grad(c, w * 0.08, h * (0.42 + k * 0.055), w * 0.84, h * 0.036, [(0, (0.72, 0.73, 0.75)), (1, (0.2, 0.2, 0.21))])
    c.set_source_rgb(0.62, 0.1, 0.07)
    rr(c, w * 0.06, h * 0.08, w * 0.88, h * 0.28, 12)
    c.fill()
    for k in range(6):
        rect(c, w * (0.12 + k * 0.135), h * 0.11, w * 0.05, h * 0.22, (0.4, 0.05, 0.04))
    texto(c, "CHATARRA V8", w * 0.5, h * 0.22, 26, (0.95, 0.93, 0.88), ancho=w * 0.7)
    for x in (0.1, 0.9):
        for y in (0.12, 0.32, 0.46, 0.88):
            disco(c, w * x, h * y, 6, (0.8, 0.8, 0.82))
            disco(c, w * x, h * y, 2.6, (0.2, 0.2, 0.2))
    for k in range(4):
        linea(c, [(w * (0.2 + k * 0.2), h * 0.36), (w * (0.25 + k * 0.18), h * 0.42)], (0.85, 0.65, 0.1), 5)


pon(6, 4, 2, 2, madera, 0.196, 0.0)
pon(8, 4, 2, 2, cuero, 0.45, 0.06)
pon(10, 4, 2, 2, diamante, 0.8, 0.05, 0.1)
pon(12, 4, 2, 2, oxido, 0.1, 0.35, 0.6, 0, (0.22, 0.12, 0.07))
pon(14, 4, 2, 2, motor, 0.6, 0.05, 0.2, 0, (0.1, 0.08, 0.06))


# ------------------------------------------------------------ costados: izquierda = delante del coche, arriba = cintura
def flanco(c, w, h, moldura=True):
    grad(c, 0, 0, w, h, [(0, (0.99, 0.99, 0.99)), (0.1, (1, 1, 1)), (0.17, (0.8, 0.8, 0.8)), (0.2, (0.97, 0.97, 0.97)), (0.62, (0.9, 0.9, 0.9)), (0.86, (0.74, 0.74, 0.74)), (1, (0.5, 0.5, 0.5))])
    rect(c, 0, 0, w, h * 0.028, (0.05, 0.05, 0.055))
    if moldura:
        rect(c, 0, h * 0.5, w, h * 0.055, (0.07, 0.07, 0.075))
        rect(c, 0, h * 0.505, w, h * 0.012, (0.55, 0.55, 0.57))
        rect(c, 0, h * 0.557, w, h * 0.01, (0.55, 0.55, 0.55), 0.7)
    rect(c, 0, h * 0.93, w, h * 0.07, (0.08, 0.08, 0.085))


def tirador(c, g, x, y, w, h):
    c.set_source_rgb(0.25, 0.25, 0.26)
    rr(c, x, y, w, h, h * 0.4)
    c.fill()
    grad(c, x + w * 0.06, y + h * 0.12, w * 0.88, h * 0.45, [(0, (0.98, 0.98, 1)), (0.6, (0.7, 0.71, 0.73)), (1, (0.35, 0.35, 0.37))])
    rect(g, x + w * 0.06, y + h * 0.12, w * 0.88, h * 0.45, (1, 1, 1))


def puerta(c, w, h, g):
    flanco(c, w, h)
    junta(c, w * 0.018, 0, w * 0.018, h * 0.9, 4)
    junta(c, w * 0.972, 0, w * 0.972, h * 0.9, 4)
    junta(c, w * 0.018, h * 0.9, w * 0.972, h * 0.9, 4)
    tirador(c, g, w * 0.76, h * 0.23, w * 0.17, h * 0.075)
    disco(c, w * 0.88, h * 0.355, 4, (0.3, 0.3, 0.32))
    for y in (0.26, 0.74):
        rect(c, w * 0.022, h * y, w * 0.012, h * 0.06, (0.35, 0.35, 0.35))


def aleta(c, w, h, g):
    flanco(c, w, h)


def corredera(c, w, h, g):
    flanco(c, w, h, False)
    c.set_line_width(3)
    for d, v in ((0, 0.55), (3, 1.0)):
        c.set_source_rgb(v, v, v)
        rr(c, w * 0.09 + d, h * 0.1 + d, w * 0.82 - 2 * d, h * 0.72 - 2 * d, 14)
        c.stroke()
    rect(c, 0, h * 0.44, w, h * 0.03, (0.12, 0.12, 0.125))
    rect(c, 0, h * 0.445, w, h * 0.008, (0.6, 0.6, 0.62))
    junta(c, w * 0.018, 0, w * 0.018, h * 0.92, 4)
    junta(c, w * 0.972, 0, w * 0.972, h * 0.92, 4)


def acanalado(c, w, h, g):
    n = 7
    for k in range(n):
        grad(c, 0, k * h / n, w, h / n + 1, [(0, (1, 1, 1)), (0.3, (0.95, 0.95, 0.95)), (0.62, (0.78, 0.78, 0.78)), (0.78, (0.5, 0.5, 0.5)), (1, (0.92, 0.92, 0.92))])


def capo(c, w, h, g):
    # arriba = parabrisas, abajo = morro
    rect(c, 0, 0, w, h, (0.95, 0.95, 0.95))
    grad(c, 0, 0, w, h * 0.09, [(0, (0.03, 0.03, 0.035)), (0.8, (0.06, 0.06, 0.065)), (1, (0.3, 0.3, 0.3))])
    for k in range(16):
        rect(c, w * (0.1 + k * 0.05), h * 0.015, w * 0.028, h * 0.05, (0.13, 0.13, 0.14))
    for x in (0.045, 0.955):
        junta(c, w * x, h * 0.09, w * x, h, 3.5)
    for s in (-1, 1):
        g2 = cairo.LinearGradient(w * (0.5 + s * 0.2), 0, w * (0.5 + s * 0.27), 0)
        g2.add_color_stop_rgba(0, 1, 1, 1, 0)
        g2.add_color_stop_rgba(0.5, 0.6, 0.6, 0.6, 0.75)
        g2.add_color_stop_rgba(0.55, 1, 1, 1, 0.9)
        g2.add_color_stop_rgba(1, 1, 1, 1, 0)
        c.set_source(g2)
        c.move_to(w * (0.5 + s * 0.17), h * 0.1)
        c.line_to(w * (0.5 + s * 0.31), h * 0.1)
        c.line_to(w * (0.5 + s * 0.28), h)
        c.line_to(w * (0.5 + s * 0.13), h)
        c.fill()
        for k in range(5):
            c.set_source_rgb(0.06, 0.06, 0.065)
            rr(c, w * (0.5 + s * 0.1) - w * 0.045, h * (0.24 + k * 0.052), w * 0.09, h * 0.027, 3)
            c.fill()
        disco(c, w * (0.5 + s * 0.12), h * 0.14, 4.5, (0.08, 0.08, 0.08))
        # cierres de carreras
        disco(c, w * (0.5 + s * 0.38), h * 0.9, 7, (0.75, 0.76, 0.78))
        disco(c, w * (0.5 + s * 0.38), h * 0.9, 3, (0.1, 0.1, 0.1))


def porton(c, w, h, g):
    grad(c, 0, 0, w, h, [(0, (0.98, 0.98, 0.98)), (0.5, (0.94, 0.94, 0.94)), (0.58, (0.75, 0.75, 0.75)), (0.62, (0.95, 0.95, 0.95)), (1, (0.75, 0.75, 0.75))])
    for x in (0.05, 0.95):
        junta(c, w * x, 0, w * x, h * 0.95, 3.5)
    junta(c, w * 0.05, h * 0.95, w * 0.95, h * 0.95, 3.5)
    tirador(c, g, w * 0.42, h * 0.16, w * 0.16, h * 0.07)
    disco(c, w * 0.5, h * 0.33, 6, (0.3, 0.3, 0.32))
    texto(c, "CHATARRA", w * 0.36, h * 0.44, 13, (0.35, 0.35, 0.36))
    texto(c, "1100 TD", w * 0.64, h * 0.44, 13, (0.6, 0.08, 0.06))


def techo(c, w, h, g):
    rect(c, 0, 0, w, h, (0.95, 0.95, 0.95))
    for x in (0.2, 0.35, 0.5, 0.65, 0.8):
        grad(c, w * (x - 0.022), h * 0.1, w * 0.044, h * 0.8, [(0, (0.95, 0.95, 0.95)), (0.3, (0.72, 0.72, 0.72)), (0.55, (1, 1, 1)), (1, (0.95, 0.95, 0.95))], False)
    for x in (0.03, 0.97):
        junta(c, w * x, 0, w * x, h, 3.5)


def capo_nervios(c, w, h, g):
    rect(c, 0, 0, w, h, (0.95, 0.95, 0.95))
    grad(c, 0, 0, w, h * 0.07, [(0, (0.03, 0.03, 0.035)), (1, (0.25, 0.25, 0.25))])
    for k in range(9):
        x = 0.12 + k * 0.095
        grad(c, w * (x - 0.03), h * 0.12, w * 0.06, h * 0.83, [(0, (0.95, 0.95, 0.95)), (0.3, (0.62, 0.62, 0.62)), (0.55, (1, 1, 1)), (1, (0.9, 0.9, 0.9))], False)
    for x in (0.04, 0.96):
        junta(c, w * x, h * 0.07, w * x, h, 3.5)


for i, (f, b) in enumerate(((puerta, 0.8), (aleta, 0.8), (corredera, 0.7), (acanalado, 0.65), (capo, 0.8), (porton, 0.8), (techo, 0.8), (capo_nervios, 0.75))):
    pon(i * 2, 6, 2, 2, f, b, 0.02, 0.0, 10)


# ------------------------------------------------------------ dorsales, pegatinas, matrículas
def dorsal(t, col):
    def f(c, w, h, g):
        rect(c, 0, 0, w, h, (0.97, 0.97, 0.95))
        rect(c, 0, 0, w, h * 0.2, col)
        texto(c, "RALLY PYC", w / 2, h * 0.105, 17, (1, 1, 1), ancho=w * 0.85)
        texto(c, t, w / 2, h * 0.6, 82, (0.06, 0.06, 0.07), ancho=w * 0.84)
        c.set_source_rgb(0.1, 0.1, 0.1)
        c.set_line_width(4)
        c.rectangle(1, 1, w - 2, h - 2)
        c.stroke()
    return f


for i, t in enumerate(("07", "13", "21", "45", "66", "77", "101", "404")):
    pon(i % 4, 8 + i // 4, 1, 1, dorsal(t, [(0.8, 0.12, 0.08), (0.1, 0.3, 0.7), (0.1, 0.5, 0.25), (0.85, 0.5, 0.05)][i % 4]), 0.6, 0.02)


def pega(t, fondo, tinta):
    def f(c, w, h, g):
        rect(c, 0, 0, w, h, fondo)
        c.set_source_rgb(*tinta)
        c.set_line_width(3)
        c.rectangle(3, 3, w - 6, h - 6)
        c.stroke()
        texto(c, t, w / 2, h / 2, 40, tinta, ancho=w * 0.86)
    return f


PEGAS = [("ACEITES PACO", (0.95, 0.8, 0.1), (0.1, 0.1, 0.1)), ("TORNILLOS LOLI", (0.85, 0.12, 0.35), (1, 1, 1)),
         ("BAR ENRIQUE", (0.1, 0.35, 0.2), (0.98, 0.9, 0.6)), ("RUEDAS EL CLAVO", (0.1, 0.1, 0.12), (1, 0.75, 0.1)),
         ("GASÓLEOS B", (0.8, 0.12, 0.08), (1, 1, 1)), ("DESGUACES MANOLO", (0.1, 0.25, 0.6), (1, 1, 1)),
         ("TALLER CHISPA", (0.97, 0.97, 0.95), (0.8, 0.1, 0.07)), ("PIPAS EL SALAO", (0.95, 0.5, 0.08), (0.12, 0.06, 0.03))]
for i, (t, a, b) in enumerate(PEGAS):
    pon(4 + (i % 2) * 2, 8 + (i // 2) * 0.5, 2, 0.5, pega(t, a, b), 0.6, 0.02)


def matricula(t):
    def f(c, w, h, g):
        rect(c, 0, 0, w, h, (0.95, 0.95, 0.93))
        rect(c, 0, 0, w * 0.09, h, (0.08, 0.2, 0.6))
        c.set_source_rgb(0.05, 0.05, 0.05)
        c.set_line_width(4)
        c.rectangle(1, 1, w - 2, h - 2)
        c.stroke()
        texto(c, t, w * 0.545, h / 2, 46, (0.05, 0.05, 0.06), ancho=w * 0.82)
    return f


for i, t in enumerate(("A 1987 PC", "0742 BNM", "CH 4747 RRA", "1100 PYC")):
    pon(8, 8 + i * 0.5, 2, 0.5, matricula(t), 0.4, 0.03, 0.1)


def cromo(c, w, h, g):
    grad(c, 0, 0, w, h, [(0, (0.7, 0.8, 0.92)), (0.42, (0.97, 0.98, 1)), (0.5, (0.35, 0.3, 0.26)), (0.62, (0.62, 0.52, 0.42)), (1, (0.93, 0.9, 0.86))])


def metal(c, w, h, g):
    rect(c, 0, 0, w, h, (0.88, 0.88, 0.9))
    for _ in range(170):
        y = random.random() * h
        v = random.choice((0.6, 1.0))
        linea(c, [(0, y), (w, y)], (v, v, v), 1, 0.09)


def carbono(c, w, h, g):
    a = 8
    for j in range(int(h / a) + 1):
        for i in range(int(w / a) + 1):
            v = 0.09 if (i // 1 + j) % 4 < 2 else 0.2
            grad(c, i * a, j * a, a, a, [(0, (v, v, v * 1.05)), (1, (v * 0.6, v * 0.6, v * 0.65))], (i + j) % 4 < 2)


def cortina(c, w, h, g):
    fondo_cristal(c, w, h)
    for s in (0, 1):
        for k in range(5):
            x0 = (k * 0.062) * w
            x = x0 if s == 0 else w - x0 - w * 0.064
            grad(c, x, 0, w * 0.064, h * (0.94 - k * 0.09), [(0, (0.2, 0.05, 0.22)), (0.5, (0.5, 0.2, 0.52)), (1, (0.16, 0.04, 0.18))], False)
    grad(c, 0, 0, w, h * 0.14, [(0, (0.5, 0.2, 0.52)), (1, (0.25, 0.07, 0.27))])
    reflejos(c, w, h, 0.9)
    goma(c, w, h, w * 0.04)


pon(10, 8, 1, 1, cromo, 1.0, 0.0)
pon(11, 8, 1, 1, metal, 0.6, 0.03)
pon(10, 9, 1, 1, carbono, 0.8, 0.0)
pon(11, 9, 1, 1, cortina, 0.88, 0.0)


def flores(c, w, h, g):
    rect(c, 0, 0, w, h, (0.93, 0.88, 0.78))
    for _ in range(26):
        x, y, r = random.random() * w, random.random() * h, random.uniform(9, 17)
        col = random.choice(((0.75, 0.2, 0.25), (0.85, 0.5, 0.2), (0.35, 0.4, 0.65)))
        linea(c, [(x, y), (x + r * 1.6, y + r * 1.8)], (0.3, 0.45, 0.25), 3)
        for k in range(5):
            an = k * 2 * math.pi / 5
            disco(c, x + math.cos(an) * r * 0.6, y + math.sin(an) * r * 0.6, r * 0.5, col)
        disco(c, x, y, r * 0.35, (0.95, 0.85, 0.4))


def lona(c, w, h, g):
    rect(c, 0, 0, w, h, (0.93, 0.92, 0.88))
    for k in range(5):
        x = k * w / 5
        grad(c, x, 0, w / 5, h, [(0, (0.68, 0.67, 0.64)), (0.12, (1, 1, 0.98)), (0.6, (0.92, 0.91, 0.88)), (1, (0.78, 0.77, 0.74))], False)
    for y in (0.06, 0.94):
        linea(c, [(0, h * y), (w, h * y)], (0.45, 0.42, 0.36), 3)
        for k in range(10):
            disco(c, w * (0.05 + k * 0.1), h * y, 5.5, (0.72, 0.62, 0.35))
            disco(c, w * (0.05 + k * 0.1), h * y, 2.5, (0.12, 0.12, 0.12))


pon(12, 8, 2, 2, flores, 0.2, 0.05)
pon(14, 8, 2, 2, lona, 0.25, 0.05, 0.12)


# ------------------------------------------------------------ caras de rueda (3x3): goma hasta 0.64 y llanta dentro
def cara(llanta, letras="CHATARREX  4x4", col_letras=(0.36, 0.35, 0.34), goma_c=(0.1, 0.097, 0.095)):
    def f(c, w, h, g):
        r = w / 2
        rect(c, 0, 0, w, h, goma_c)
        radial(c, r, r, r * 1.42, [(0, goma_c), (0.45, tuple(v * 0.55 for v in goma_c)), (0.52, tuple(v * 1.5 for v in goma_c)), (0.62, goma_c), (0.7, tuple(v * 0.6 for v in goma_c)), (1, tuple(v * 0.5 for v in goma_c))])
        c.set_line_width(2)
        for q in (0.68, 0.92, 0.95):
            c.set_source_rgba(0.35, 0.34, 0.33, 0.5)
            c.arc(r, r, r * q, 0, 2 * math.pi)
            c.stroke()
        if letras:
            c.select_font_face("DejaVu Sans Condensed", cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_BOLD)
            c.set_font_size(r * 0.15)
            for ini in (0, math.pi):
                an = ini - 0.62
                for ch in letras:
                    e = c.text_extents(ch)
                    c.save()
                    c.translate(r, r)
                    c.rotate(an)
                    c.move_to(-e[2] / 2, -r * 0.74)
                    c.set_source_rgb(*col_letras)
                    c.show_text(ch)
                    c.restore()
                    an += (e[4] + 1.5) / (r * 0.79)
        rect(g, 0, 0, w, h, (0.25, 0.25, 0.25))
        disco(g, r, r, r * 0.64, (0.8, 0.8, 0.8))
        llanta(c, r, r * 0.64, g)
    return f


def fondo_llanta(c, r, R_, borde, dentro):
    radial(c, r, r, R_, [(0, dentro), (0.8, dentro), (0.86, tuple(v * 0.5 for v in borde)), (0.9, borde), (0.96, tuple(min(1, v * 1.15) for v in borde)), (1, tuple(v * 0.35 for v in borde))])


def tornillos(c, r, d, n, t, col=(0.8, 0.81, 0.83)):
    for k in range(n):
        an = k * 2 * math.pi / n
        x, y = r + math.cos(an) * d, r + math.sin(an) * d
        disco(c, x + 1, y + 1.5, t * 1.25, (0.05, 0.05, 0.05), 0.7)
        disco(c, x, y, t, col)
        disco(c, x - t * 0.25, y - t * 0.25, t * 0.4, (1, 1, 1), 0.8)


def acero(c, r, R_, g):
    fondo_llanta(c, r, R_, (0.62, 0.63, 0.65), (0.55, 0.56, 0.58))
    radial(c, r, r, R_ * 0.84, [(0, (0.66, 0.67, 0.69)), (0.5, (0.5, 0.51, 0.53)), (0.75, (0.72, 0.73, 0.75)), (1, (0.45, 0.46, 0.48))])
    for k in range(10):
        an = k * 2 * math.pi / 10
        x, y = r + math.cos(an) * R_ * 0.66, r + math.sin(an) * R_ * 0.66
        disco(c, x + 1.5, y + 2, R_ * 0.105, (0.9, 0.9, 0.92), 0.7)
        disco(c, x, y, R_ * 0.1, (0.03, 0.03, 0.03))
    radial(c, r, r, R_ * 0.24, [(0, (0.3, 0.3, 0.31)), (0.6, (0.25, 0.25, 0.26)), (0.75, (0.85, 0.85, 0.87)), (1, (0.4, 0.4, 0.42))])
    tornillos(c, r, R_ * 0.36, 4, R_ * 0.045)
    disco(g, r, r, R_, (0.5, 0.5, 0.5))


def radios(n, col, ancho, buje, tuercas=5, doble=0.0, fondo=(0.05, 0.05, 0.055)):
    def f(c, r, R_, g):
        fondo_llanta(c, r, R_, col, fondo)
        radial(c, r, r, R_ * 0.6, [(0, (0.3, 0.3, 0.31)), (0.85, (0.2, 0.2, 0.21)), (1, (0.12, 0.12, 0.12))])   # disco de freno
        for k in range(n):
            for d in ((-doble, doble) if doble else (0,)):
                an = k * 2 * math.pi / n - math.pi / 2
                c.save()
                c.translate(r, r)
                c.rotate(an)
                a0, a1 = ancho * 0.75, ancho
                for dx, cc in ((2.5, tuple(v * 0.35 for v in col)), (0, col)):
                    c.move_to(R_ * 0.12, -R_ * a0 + dx + d * R_ * 0.4)
                    c.line_to(R_ * 0.9, -R_ * a1 + dx + d * R_)
                    c.line_to(R_ * 0.9, R_ * a1 + dx + d * R_)
                    c.line_to(R_ * 0.12, R_ * a0 + dx + d * R_ * 0.4)
                    c.close_path()
                    c.set_source_rgb(*cc)
                    c.fill()
                linea(c, [(R_ * 0.2, -R_ * a0 * 0.4 + d * R_ * 0.45), (R_ * 0.86, -R_ * a1 * 0.5 + d * R_)], (1, 1, 1), 2.4, 0.55)
                c.restore()
        radial(c, r, r, R_ * buje, [(0, tuple(min(1, v * 1.1) for v in col)), (0.7, tuple(v * 0.85 for v in col)), (1, tuple(v * 0.4 for v in col))])
        tornillos(c, r, R_ * buje * 0.68, tuercas, R_ * 0.045)
        disco(c, r, r, R_ * buje * 0.33, (0.1, 0.1, 0.11))
    return f


def beadlock(c, r, R_, g):
    radios(8, (0.17, 0.17, 0.18), 0.09, 0.3, 6)(c, r, R_, g)
    c.set_line_width(R_ * 0.13)
    c.set_source_rgb(0.75, 0.12, 0.07)
    c.arc(r, r, R_ * 0.92, 0, 2 * math.pi)
    c.stroke()
    c.set_line_width(2)
    c.set_source_rgb(0.95, 0.5, 0.4)
    c.arc(r, r, R_ * 0.97, 0, 2 * math.pi)
    c.stroke()
    tornillos(c, r, R_ * 0.92, 20, R_ * 0.035)


def tractor(c, r, R_, g):
    fondo_llanta(c, r, R_, (0.93, 0.74, 0.12), (0.85, 0.66, 0.1))
    radial(c, r, r, R_ * 0.83, [(0, (0.95, 0.77, 0.15)), (0.4, (0.75, 0.57, 0.07)), (0.7, (0.97, 0.8, 0.2)), (1, (0.55, 0.4, 0.05))])
    for k in range(8):
        an = k * 2 * math.pi / 8
        disco(c, r + math.cos(an) * R_ * 0.63, r + math.sin(an) * R_ * 0.63, R_ * 0.07, (0.12, 0.09, 0.03))
    radial(c, r, r, R_ * 0.27, [(0, (0.4, 0.4, 0.42)), (0.7, (0.6, 0.6, 0.62)), (1, (0.2, 0.2, 0.2))])
    tornillos(c, r, R_ * 0.38, 8, R_ * 0.045)


def alambre(c, r, R_, g):
    fondo_llanta(c, r, R_, (0.9, 0.91, 0.93), (0.05, 0.05, 0.05))
    for k in range(40):
        an = k * 2 * math.pi / 40
        b = an + (0.35 if k % 2 else -0.35)
        linea(c, [(r + math.cos(b) * R_ * 0.18, r + math.sin(b) * R_ * 0.18), (r + math.cos(an) * R_ * 0.88, r + math.sin(an) * R_ * 0.88)], (0.86, 0.87, 0.89), 2.4)
    radial(c, r, r, R_ * 0.22, [(0, (1, 1, 1)), (0.5, (0.65, 0.66, 0.68)), (1, (0.3, 0.3, 0.32))])
    disco(g, r, r, R_ * 0.98, (0.95, 0.95, 0.95))


def balon(c, w, h, g):
    r = w / 2
    cols = ((0.92, 0.15, 0.12), (0.97, 0.97, 0.95), (0.98, 0.8, 0.1), (0.97, 0.97, 0.95), (0.1, 0.45, 0.85), (0.97, 0.97, 0.95))
    rect(c, 0, 0, w, h, (0.9, 0.9, 0.9))
    for k in range(6):
        c.set_source_rgb(*cols[k])
        c.move_to(r, r)
        c.arc(r, r, r * 1.5, k * math.pi / 3, (k + 1) * math.pi / 3)
        c.fill()
    disco(c, r, r, r * 0.17, (0.97, 0.97, 0.95))
    radial(c, r * 0.6, r * 0.55, r * 0.6, [(0, (1, 1, 1), 0.55), (1, (1, 1, 1), 0.0)])


def maciza(c, r, R_, g):
    fondo_llanta(c, r, R_ * 0.75, (0.8, 0.45, 0.1), (0.75, 0.4, 0.08))
    radial(c, r, r, R_ * 0.25, [(0, (0.5, 0.5, 0.52)), (1, (0.2, 0.2, 0.2))])
    tornillos(c, r, R_ * 0.45, 5, R_ * 0.055)


def camion(c, r, R_, g):
    fondo_llanta(c, r, R_, (0.75, 0.76, 0.78), (0.35, 0.35, 0.37))
    radial(c, r, r, R_ * 0.82, [(0, (0.6, 0.61, 0.63)), (0.55, (0.8, 0.81, 0.83)), (0.62, (0.5, 0.5, 0.52)), (1, (0.25, 0.25, 0.26))])
    for k in range(10):
        an = k * 2 * math.pi / 10
        x, y = r + math.cos(an) * R_ * 0.7, r + math.sin(an) * R_ * 0.7
        disco(c, x, y, R_ * 0.085, (0.03, 0.03, 0.03))
    tornillos(c, r, R_ * 0.46, 10, R_ * 0.05)
    radial(c, r, r, R_ * 0.3, [(0, (0.75, 0.1, 0.07)), (0.6, (0.6, 0.07, 0.05)), (0.7, (0.85, 0.85, 0.87)), (1, (0.35, 0.35, 0.37))])


CARAS = [cara(acero, "RECAUCHU  80/90"), cara(radios(8, (0.93, 0.93, 0.92), 0.075, 0.3), "DUNAS PRO  RALLY", (0.85, 0.7, 0.15)),
         cara(beadlock, "TODO TERRENO", (0.9, 0.9, 0.88)), cara(radios(10, (0.8, 0.62, 0.22), 0.04, 0.26, 5, 0.06), "RECORD  500", (0.8, 0.8, 0.8)),
         cara(tractor, "", ()),
         cara(alambre, "CLASICA", (0.8, 0.8, 0.78)), balon, cara(maciza, "", ()), cara(radios(5, (0.75, 0.76, 0.79), 0.13, 0.27), "CHATARREX  ALL"),
         cara(camion, "CAMIONERO")]
for i, f in enumerate(CARAS):
    pon((i % 5) * 3, 10 + (i // 5) * 3, 3, 3, f, 0.3, 0.04, 0.0 if i == 6 else 0.1)


# ------------------------------------------------------------ cosas de casa y sueltos (columna 15)
def esmalte(c, w, h, g):
    grad(c, 0, 0, w, h, [(0, (1, 1, 1)), (0.1, (0.95, 0.96, 0.97)), (0.9, (0.9, 0.91, 0.93)), (1, (0.72, 0.73, 0.76))])
    rect(c, 0, 0, 3, h, (1, 1, 1))
    rect(c, w - 3, 0, 3, h, (0.75, 0.76, 0.78))


def plastico(c, w, h, g):
    rect(c, 0, 0, w, h, (0.92, 0.92, 0.92))
    rect(c, 0, 0, w, 3, (1, 1, 1))
    rect(c, 0, h - 4, w, 4, (0.6, 0.6, 0.6))


def barquillo(c, w, h, g):
    rect(c, 0, 0, w, h, (0.88, 0.63, 0.33))
    rombos(c, 0, 0, w, h, 26, (0.55, 0.33, 0.13), 1.0)
    rombos(c, 1.5, 1.5, w, h, 26, (1, 0.82, 0.5), 0.7)


def carton(c, w, h, g):
    rect(c, 0, 0, w, h, (0.72, 0.54, 0.36))
    rect(c, 0, h * 0.42, w, h * 0.16, (0.85, 0.74, 0.5))
    texto(c, "FRÁGIL", w / 2, h * 0.75, 26, (0.6, 0.12, 0.08))


def rayas(c, w, h, g):
    n = 6
    for k in range(n):
        x = k * w / n
        rect(c, x, 0, w / n, h, (0.95, 0.95, 0.93))
        rect(c, x, 0, w / n * 0.42, h, (0.35, 0.5, 0.75))
        rect(c, x + w / n * 0.55, 0, 2, h, (0.35, 0.5, 0.75))
    for j in range(3):
        for i in range(3):
            disco(c, w * (0.18 + i * 0.32), h * (0.18 + j * 0.32), 4.5, (0.6, 0.62, 0.68))


def fuego(c, w, h, g):
    radial(c, w / 2, h / 2, w * 0.75, [(0, (1, 1, 0.85)), (0.3, (1, 0.85, 0.3)), (0.7, (1, 0.45, 0.08)), (1, (0.7, 0.15, 0.03))])


for i, (f, b, s) in enumerate(((esmalte, 0.85, 0.0), (plastico, 0.35, 0.04), (barquillo, 0.3, 0.0), (carton, 0.1, 0.05), (rayas, 0.15, 0.0), (fuego, 0.3, 0.0))):
    pon(15, 10 + i, 1, 1, f, b, 0.03, s)

out = np.dstack([COL[:, :, ::-1], BRI])
cv2.imwrite("texturas/coche.png", out, [cv2.IMWRITE_PNG_COMPRESSION, 7])
cv2.imwrite("/tmp/atlas_ver.jpg", COL[:, :, ::-1])
