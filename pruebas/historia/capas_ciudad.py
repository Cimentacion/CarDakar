"""Las texturas de la ciudad: fachadas por casillas (2×2 vanos de 3,2 m por capa), bajos comerciales, asfalto, acera, pintadas y seto"""
import numpy as np, cv2
from PIL import Image, ImageDraw, ImageFilter
from pincel import ruido, celdas, tuerce, S, N, xx, yy, F
from scipy.ndimage import gaussian_filter

NUEVAS = ["pisos_a", "pisos_b", "viejo", "oficina", "bajos", "bajos2", "asfalto", "acera", "pintadas", "seto", "medianera", "pared"]
Q = 1024          # se pinta al doble y se reduce
C = Q // 2
# pintadas y rótulos pintados sobre pared: (x0, y0, x1, y1) en 0..1
PINTADAS = {"VIVOS DENTRO": (0, 0, .5, .125), "NO ABRIR": (.5, 0, 1, .125), "DIOS NOS MIRA": (0, .125, .5, .25), "ZONA SEGURA": (.5, .125, 1, .25), "HILATURAS": (0, .25, .125, 1), "VALDESOL": (.125, .25, 1, .4375),
            "flecha": (.125, .4375, .3125, .5625), "calavera": (.3125, .4375, .5, .5625), "TRIAJE": (.5, .4375, .75, .5625), "SALIDA": (.75, .4375, 1, .5625), "AUTOVIA": (.125, .5625, 1, .71875), "BIENVENIDOS": (.125, .71875, 1, .875),
            "AMBULANCIA": (.125, .875, .5625, 1), "7": (.5625, .875, .67, 1), "9": (.67, .875, .78, 1), "12": (.78, .875, .89, 1), "H": (.89, .875, 1, 1)}


def _fu(t, b=True):
    from capas import fuente
    return fuente(t)


def _base(d, im, x, y, col): d.rectangle((x, y, x + C, y + C), fill=col)


def _ventana(d, r, x, y, w, h, tipo, marco=(206, 200, 186), vid=(38, 48, 54)):
    """Un hueco con su ventana: persiana, rota, tapiada, con cortina…"""
    d.rectangle((x - 9, y - 9, x + w + 9, y + h + 12), fill=tuple(int(c * .62) for c in marco)); d.rectangle((x - 16, y + h + 8, x + w + 16, y + h + 22), fill=tuple(int(c * .9) for c in marco)); d.rectangle((x - 16, y + h + 20, x + w + 16, y + h + 25), fill=(60, 55, 50))
    d.rectangle((x, y, x + w, y + h), fill=vid)
    if tipo == "rota":
        d.rectangle((x, y, x + w, y + h), fill=(12, 13, 15))
        for _ in range(9):
            a = r.integers(4); u = r.uniform(0, 1); L = r.uniform(.15, .5) * min(w, h); p = [(x + u * w, y), (x + w, y + u * h), (x + u * w, y + h), (x, y + u * h)][a]; n = [(0, 1), (-1, 0), (0, -1), (1, 0)][a]; t = (n[1], n[0]); b = r.uniform(18, 46)
            d.polygon([(p[0] - t[0] * b, p[1] - t[1] * b), (p[0] + t[0] * b, p[1] + t[1] * b), (p[0] + n[0] * L + t[0] * r.uniform(-20, 20), p[1] + n[1] * L + t[1] * r.uniform(-20, 20))], fill=(86, 104, 110))
    else:
        for i in range(4): u = x + w * (.22 + i / 5); d.polygon([(u, y), (u + w * .09, y), (u - w * .18 + w * .09, y + h), (u - w * .18, y + h)], fill=tuple(min(255, c + 10 + 7 * (i % 3)) for c in vid))
        if tipo == "cortina":
            for s in (0, 1):
                for i in range(6): u = x + (i * w * .07 if s == 0 else w - (i + 1) * w * .07); d.rectangle((u, y, u + w * .07, y + h), fill=(150 - 16 * (i % 2), 128 - 16 * (i % 2), 104 - 14 * (i % 2)))
        m = tuple(marco); d.rectangle((x + w / 2 - 5, y, x + w / 2 + 5, y + h), fill=m)
        for q in ((x, y, x + w, y + 9), (x, y + h - 9, x + w, y + h), (x, y, x + 9, y + h), (x + w - 9, y, x + w, y + h)): d.rectangle(q, fill=m)
    if tipo in ("persiana", "persiana2"):
        k = .58 if tipo == "persiana" else .93
        for i in range(int(h * k / 13)): yy_ = y + i * 13; d.rectangle((x, yy_, x + w, yy_ + 12), fill=(188 - (i % 2) * 6, 178 - (i % 2) * 6, 152 - (i % 2) * 6)); d.line((x, yy_ + 12, x + w, yy_ + 12), fill=(112, 104, 88), width=2)
    if tipo == "tablas":
        for i in range(5):
            yc = y + h * (i + .5) / 5; a = r.uniform(-.10, .10); c = r.uniform(.7, 1.1); d.polygon([(x - 26, yc - 27 - a * w), (x + w + 26, yc - 27 + a * w), (x + w + 26, yc + 27 + a * w), (x - 26, yc + 27 - a * w)], fill=(int(150 * c), int(112 * c), int(74 * c)), outline=(56, 40, 28))
            for s in (x - 14, x + w + 14): d.ellipse((s - 4, yc - 4, s + 4, yc + 4), fill=(40, 36, 34))


def _mugre(a, sem, k=.5, hollin=None):
    """Chorretones por debajo de los huecos, polvo abajo y desconchones"""
    ch = np.clip(ruido(sem, 2, 60, .8, ex=.05, ey=.6) * .55, 0, 1); a = a * (1 - ch[..., None] * np.array([.30, .36, .42], F) * k * 2); n = ruido(sem + 1, 2, 60, 1.1); m = S(1.40, 1.60, n); a = a * (1 - m[..., None]) + np.array([.52, .42, .33], F) * m[..., None] * (1 + .1 * ruido(sem + 2, 20, 120, .5))[..., None]
    if hollin is not None: a = a * (1 - hollin[..., None] * .8)
    return np.clip(a * (1 + .035 * ruido(sem + 3, 8, 200, .5))[..., None], 0, 1), m


def _junta(im, sem, k=.5, hollin=None):
    a = np.asarray(im.resize((N, N), Image.LANCZOS)).astype(F) / 255; g = a.mean(-1); a, m = _mugre(a, sem, k, hollin); h = .55 + (gaussian_filter(g, 1) - gaussian_filter(g, 18)) * .5 - m * .12; return a, np.clip(h, 0, 1)


def _humo(cel, fu=1.0):
    """Hollín que sale de la ventana de una casilla (c, f)"""
    x0, y0 = (cel[0] + .5) * .5, (cel[1] + .45) * .5; d = np.hypot((xx - x0) / .17, np.minimum((yy - y0) / .09, 0) + np.maximum((yy - y0) / .30, 0) * -1 * 0 + np.where(yy < y0, (y0 - yy) / .22, (yy - y0) / .14)); return fu * np.exp(-d ** 2) * np.clip(.8 + .3 * ruido(77, 2, 30, 1.0), 0, 1)


def hace():
    o = {}; r = np.random.default_rng(11)
    # bloques de pisos: enfoscado y ladrillo visto
    for nom, fondo, sem, marco in (("pisos_a", (206, 196, 176), 301, (222, 218, 208)), ("pisos_b", None, 321, (196, 190, 178))):
        im = Image.new("RGB", (Q, Q), fondo or (150, 84, 60)); d = ImageDraw.Draw(im)
        if fondo is None:
            for j in range(Q // 16):
                for i in range(-1, Q // 42 + 1): c = r.uniform(.84, 1.12); x = i * 42 + (21 if j % 2 else 0); d.rectangle((x, j * 16, x + 39, j * 16 + 13), fill=(int(158 * c), int(88 * c), int(62 * c)))
        for f in (0, 1): d.rectangle((0, f * C + C - 34, Q, f * C + C), fill=(184, 176, 160) if fondo else (176, 168, 154)); d.line((0, f * C + C - 35, Q, f * C + C - 35), fill=(90, 84, 76), width=4)
        ti = (("persiana", "rota"), ("cortina", "persiana2")) if nom == "pisos_a" else (("persiana2", "cortina"), ("tablas", "persiana"))
        for f in (0, 1):
            for c in (0, 1): _ventana(d, r, c * C + 126, f * C + 120, 260, 236, ti[f][c], marco)
        o[nom] = _junta(im, sem, .5, _humo((1, 0)) if nom == "pisos_a" else None)
    # casco viejo: balcones altos con contraventanas
    im = Image.new("RGB", (Q, Q), (214, 190, 150)); d = ImageDraw.Draw(im)
    for f in (0, 1): d.rectangle((0, f * C + C - 46, Q, f * C + C - 8), fill=(232, 220, 196)); d.line((0, f * C + C - 48, Q, f * C + C - 48), fill=(120, 104, 84), width=5)
    for f in (0, 1):
        for c in (0, 1):
            x, y, w, h = c * C + 156, f * C + 70, 200, 386; t = (("cortina", "persiana2"), ("rota", "tablas"))[f][c]; d.rectangle((x - 26, y - 30, x + w + 26, y + h), fill=(236, 226, 204)); d.rectangle((x - 34, y - 44, x + w + 34, y - 26), fill=(222, 210, 188)); _ventana(d, r, x, y, w, h, t, (122, 92, 64), (40, 46, 48))
            if t != "tablas":
                for s in (-1, 1):
                    if (f, c, s) == (1, 0, 1): continue
                    a = x - 104 if s < 0 else x + w + 4; d.rectangle((a, y, a + 100, y + h), fill=(62, 96, 92)); [d.line((a + 10, y + 16 + i * 15, a + 90, y + 16 + i * 15), fill=(40, 66, 64), width=5) for i in range(24)]
    o["viejo"] = _junta(im, 341, .6)
    # nave y oficina: bandas de ventana, y un paño ciego
    im = Image.new("RGB", (Q, Q), (168, 166, 160)); d = ImageDraw.Draw(im)
    for f in (0, 1):
        for c in (0, 1):
            x, y = c * C, f * C; d.line((x, y, x, y + C), fill=(110, 108, 104), width=7)
            if (c, f) == (1, 1): [d.line((x, y + i * 128, x + C, y + i * 128), fill=(120, 118, 114), width=5) for i in range(4)]; continue
            d.rectangle((x + 8, y + 150, x + C - 8, y + 372), fill=(44, 52, 56))
            for i in range(4):
                a = x + 16 + i * 122; v = r.random(); d.rectangle((a, y + 158, a + 112, y + 364), fill=(14, 15, 17) if v < .35 else (74, 88, 92) if v < .8 else (150, 138, 112)); d.rectangle((a, y + 250, a + 112, y + 258), fill=(150, 148, 140))
                if v < .35: d.polygon([(a, y + 364), (a + r.uniform(20, 90), y + 364), (a, y + 364 - r.uniform(40, 120))], fill=(84, 100, 106)); d.polygon([(a + 112, y + 158), (a + 112, y + 158 + r.uniform(40, 120)), (a + r.uniform(20, 80), y + 158)], fill=(84, 100, 106))
    o["oficina"] = _junta(im, 361, .7)
    # los bajos: persianas metálicas pintadas, escaparates, portales
    def persiana(d, x, y, w, h, col):
        d.rectangle((x - 14, y - 30, x + w + 14, y + h), fill=(70, 68, 66)); [d.rectangle((x, y + i * 15, x + w, y + i * 15 + 13), fill=tuple(int(c * (1 - .10 * (i % 2))) for c in col)) for i in range(int(h / 15))]
    def garabato(im, x, y, w, h, t, col, tam):
        q = Image.new("RGBA", im.size, (0, 0, 0, 0)); e = ImageDraw.Draw(q); f = _fu(tam); e.text((x + w / 2, y + h / 2), t, font=f, fill=col + (255,), anchor="mm", stroke_width=5, stroke_fill=(20, 20, 24, 255)); q = q.rotate(r.uniform(-9, 9), center=(x + w / 2, y + h / 2), resample=Image.BICUBIC); im.paste(q, (0, 0), q)
    im = Image.new("RGB", (Q, Q), (176, 168, 152)); d = ImageDraw.Draw(im); persiana(d, 50, 110, C - 100, C - 122, (150, 156, 158)); garabato(im, 50, 180, C - 100, 200, "RATAS", (214, 70, 150), 120); d = ImageDraw.Draw(im)
    x, y = C, 0; d.rectangle((x + 40, 90, x + C - 40, C - 90), fill=(16, 17, 19)); d.rectangle((x + 40, C - 92, x + C - 40, C - 8), fill=(110, 76, 58))          # escaparate roto
    for i in range(8): a = x + 40 + r.uniform(0, C - 120); d.polygon([(a, C - 90), (a + r.uniform(30, 90), C - 90), (a + r.uniform(0, 60), C - 90 - r.uniform(30, 150))], fill=(92, 110, 116))
    d.rectangle((x + C // 2 - 6, 90, x + C // 2 + 6, C - 90), fill=(150, 146, 138)); d.rectangle((x + 30, 78, x + C - 30, 94), fill=(150, 146, 138))
    x, y = 0, C; d.rectangle((x + 150, y + 70, x + 362, y + C), fill=(226, 216, 196)); d.rectangle((x + 176, y + 96, x + 336, y + C), fill=(62, 44, 34)); [d.rectangle((x + 186 + i * 76, y + 190, x + 250 + i * 76, y + 400), fill=(28, 34, 36)) for i in (0, 1)]; d.rectangle((x + 186, y + 110, x + 326, y + 170), fill=(40, 48, 50)); [d.line((x + 190 + i * 12, y + 190, x + 190 + i * 12, y + 400), fill=(96, 84, 70), width=3) for i in range(11)]; d.rectangle((x + 384, y + 230, x + 430, y + 320), fill=(170, 164, 150)); [d.ellipse((x + 394 + 18 * (i % 2), y + 240 + 16 * (i // 2), x + 404 + 18 * (i % 2), y + 250 + 16 * (i // 2)), fill=(60, 60, 60)) for i in range(8)]
    x = C; persiana(d, x + 30, y + 90, C - 60, C - 98, (120, 66, 46)); [d.ellipse((x + 60 + r.uniform(0, 380), y + 140 + r.uniform(0, 300), x + 74 + r.uniform(0, 380), y + 154 + r.uniform(0, 300)), fill=(70, 34, 20)) for _ in range(0)]; o["bajos"] = _junta(im, 381, .8)
    im = Image.new("RGB", (Q, Q), (190, 176, 150)); d = ImageDraw.Draw(im); d.rectangle((40, 90, C - 40, C - 70), fill=(54, 66, 70))          # escaparate con periódicos
    for _ in range(26): a, b = r.uniform(46, C - 130), r.uniform(96, C - 190); c = r.uniform(.8, 1.05); d.rectangle((a, b, a + 78, b + 104), fill=(int(206 * c), int(194 * c), int(164 * c))); [d.line((a + 8, b + 14 + i * 11, a + 70, b + 14 + i * 11), fill=(110, 104, 92), width=3) for i in range(8)]
    d.rectangle((30, 78, C - 30, 94), fill=(90, 60, 44)); d.rectangle((30, C - 74, C - 30, C), fill=(96, 60, 44))
    x = C; d.rectangle((x + 40, 90, x + C - 40, C - 20), fill=(20, 21, 23))
    for i in range(6): yc = 120 + i * 62; a = r.uniform(-18, 18); c = r.uniform(.7, 1.1); d.polygon([(x + 22, yc - a - 24), (x + C - 22, yc + a - 24), (x + C - 22, yc + a + 24), (x + 22, yc - a + 24)], fill=(int(150 * c), int(112 * c), int(74 * c)), outline=(50, 36, 26))
    garabato(im, x + 40, 160, C - 80, 180, "VACÍO", (230, 60, 40), 110); d = ImageDraw.Draw(im)
    persiana(d, 40, C + 90, C - 80, C - 98, (72, 104, 122)); garabato(im, 40, C + 170, C - 80, 200, "¿Y TÚ?", (240, 224, 90), 118); d = ImageDraw.Draw(im)
    x, y = C, C; [[d.rectangle((x + i * 42 + (21 if j % 2 else 0), y + 60 + j * 20, x + i * 42 + 39 + (21 if j % 2 else 0), y + 76 + j * 20), fill=tuple(int(v * r.uniform(.85, 1.1)) for v in (150, 92, 68))) for i in range(-1, 13)] for j in range(23)]; o["bajos2"] = _junta(im, 401, .8)
    # asfalto cuarteado con arena en las grietas, y acera de losetas
    n = ruido(421, 30, 240, .3); a = np.full((N, N, 3), .30, F) * np.array([1.0, .99, .97], F) * (1 + .16 * n + .06 * ruido(422, 1, 12, 1.0))[..., None]; d1, d2, _ = celdas(423, 7, 1.0); g = (1 - S(0, .018, tuerce(d2 - d1, ruido(424, 2, 30, 1.1) * 11, ruido(425, 2, 30, 1.1) * 11))) * S(-.1, .7, ruido(426, 1, 5, 1.0)); ar = S(.5, 1.7, ruido(427, 1, 24, 1.1)); pa = S(.95, 1.0, ruido(428, 1, 5, 1.0))
    a = a * (1 - .25 * pa)[..., None]; a = a * (1 - g[..., None] * .55); a = a * (1 - ar[..., None] * .5) + np.array([.62, .50, .36], F) * ar[..., None] * .5; o["asfalto"] = (np.clip(a, 0, 1), np.clip(.55 - g * .35 + n * .05, 0, 1))
    k = 6; fx = np.abs(xx * k % 1 - .5) * 2; fy = np.abs(yy * k % 1 - .5) * 2; j = np.maximum(S(.94, .98, fx), S(.94, .98, fy)); ce = np.random.default_rng(6).random(64)[((yy * k).astype(int) * k + (xx * k).astype(int)) % 64]; a = np.array([.66, .62, .56], F) * (.84 + .22 * ce + .05 * ruido(431, 10, 200, .4))[..., None]; a = a * (1 - .5 * j)[..., None]; ar = S(.3, 1.6, ruido(432, 1, 24, 1.1)); a = a * (1 - ar[..., None] * .5) + np.array([.68, .55, .40], F) * ar[..., None] * .5; o["acera"] = (np.clip(a, 0, 1), np.clip(.6 - j * .3 + ce * .05, 0, 1))
    # pintadas
    im = Image.new("RGB", (Q, Q), (150, 146, 138)); d = ImageDraw.Draw(im)
    FON = {"HILATURAS": (146, 78, 56), "VALDESOL": (196, 198, 196), "TRIAJE": (176, 168, 150), "SALIDA": (30, 84, 150), "AUTOVIA": (28, 82, 150), "BIENVENIDOS": (28, 110, 84), "AMBULANCIA": (222, 220, 212), "7": (206, 196, 176), "9": (206, 196, 176), "12": (206, 196, 176), "H": (76, 78, 80)}
    for t, (x0, y0, x1, y1) in PINTADAS.items():
        b = [int(v * Q) for v in (x0, y0, x1, y1)]; w, h = b[2] - b[0], b[3] - b[1]; d.rectangle(b, fill=FON.get(t, (150, 146, 138))); cx, cy = (b[0] + b[2]) / 2, (b[1] + b[3]) / 2
        def tex(s, tam, col, x=cx, y=cy, tw=w - 26, **q):
            while tam > 10 and d.textlength(s, font=_fu(tam)) > tw: tam -= 3
            d.text((x, y), s, font=_fu(tam), fill=col, anchor="mm", **q)
        if t == "HILATURAS": [tex(c, 92, (238, 226, 200), y=b[1] + h * (i + .5) / 9) for i, c in enumerate("HILATURAS")]
        elif t == "VALDESOL": tex("VALDESOL", 190, (38, 66, 96), y=cy - 4)
        elif t == "AUTOVIA":
            d.rounded_rectangle((b[0] + 8, b[1] + 8, b[2] - 8, b[3] - 8), 16, outline=(240, 240, 240), width=6); tex("Valdesol  Centro", 62, (244, 244, 244), x=b[0] + w * .30, y=b[1] + h * .33, tw=w * .5); tex("Polígono Sur", 62, (244, 244, 244), x=b[0] + w * .30, y=b[1] + h * .70, tw=w * .5)
            d.line((b[0] + w * .62, b[1] + 20, b[0] + w * .62, b[3] - 20), fill=(240, 240, 240), width=5); tex("El Faro", 62, (244, 244, 244), x=b[0] + w * .80, y=b[1] + h * .33, tw=w * .3); d.polygon([(b[0] + w * .80, b[1] + h * .55), (b[0] + w * .83, b[1] + h * .70), (b[0] + w * .77, b[1] + h * .70)], fill=(244, 244, 244)); d.rectangle((b[0] + w * .79, b[1] + h * .68, b[0] + w * .81, b[1] + h * .88), fill=(244, 244, 244))
            d.line((b[0] + 30, b[3] - 20, b[0] + w * .60, b[1] + 24), fill=(200, 40, 26), width=20); d.line((b[0] + 30, b[1] + 24, b[0] + w * .60, b[3] - 20), fill=(200, 40, 26), width=20)
        elif t == "BIENVENIDOS":
            d.rounded_rectangle((b[0] + 8, b[1] + 8, b[2] - 8, b[3] - 8), 16, outline=(240, 236, 220), width=5); tex("Bienvenidos a VALDESOL", 74, (248, 244, 230), y=b[1] + h * .30); tex("84.216 habitantes", 50, (230, 226, 210), x=b[0] + w * .27, y=b[1] + h * .72, tw=w * .42); d.line((b[0] + w * .07, b[1] + h * .74, b[0] + w * .32, b[1] + h * .70), fill=(206, 40, 26), width=12)
            for i, s in enumerate(("2.140", "311", "0")):
                x = b[0] + w * (.58 + .14 * i); tex(s, 66, (206, 40, 26), x=x, y=b[1] + h * .72, tw=w * .13)
                if i < 2: d.line((x - 46, b[1] + h * .76, x + 46, b[1] + h * .66), fill=(206, 40, 26), width=9)
        elif t == "flecha": d.line((b[0] + 24, cy + 12, b[2] - 50, cy - 6), fill=(200, 44, 30), width=24); d.polygon([(b[2] - 74, cy - 46), (b[2] - 12, cy - 10), (b[2] - 66, cy + 40)], fill=(200, 44, 30))
        elif t == "calavera": d.ellipse((cx - 50, cy - 56, cx + 50, cy + 30), fill=(20, 20, 22)); d.rectangle((cx - 28, cy + 16, cx + 28, cy + 52), fill=(20, 20, 22)); [d.ellipse((cx + s * 24 - 14, cy - 24, cx + s * 24 + 14, cy + 6), fill=(150, 146, 138)) for s in (-1, 1)]; [d.line((cx + i * 14, cy + 26, cx + i * 14, cy + 52), fill=(150, 146, 138), width=4) for i in (-1, 0, 1)]
        else: tex(t, int(h * .78), {"SALIDA": (244, 244, 244), "AMBULANCIA": (190, 36, 28), "TRIAJE": (190, 36, 28), "H": (236, 226, 120)}.get(t, (196, 42, 30) if len(t) > 3 else (110, 66, 46)))
    a = np.asarray(im.resize((N, N), Image.LANCZOS)).astype(F) / 255; go = np.clip(ruido(441, 3, 80, .8, ex=.05, ey=.6) * .4, 0, 1); des = S(1.2, 1.45, ruido(442, 3, 90, .9)); a = a * (1 - go[..., None] * .35); a = a * (1 - des[..., None] * .55) + np.array([.55, .50, .44], F) * des[..., None] * .55; o["pintadas"] = (np.clip(a * (1 + .04 * ruido(443, 10, 200, .5))[..., None], 0, 1), np.full((N, N), .55, F))
    n = ruido(451, 8, 160, .45); n2 = ruido(452, 2, 30, 1.0); a = np.array([.27, .28, .13], F) * (1 + .36 * n + .20 * n2)[..., None]; se = S(-.2, 1.2, ruido(453, 2, 40, 1.0)); a = a * (1 - se[..., None] * .7) + np.array([.52, .40, .20], F) * (1 + .3 * n)[..., None] * se[..., None] * .7; o["seto"] = (np.clip(a, .02, 1), np.clip(.5 + n * .16, 0, 1))
    im = Image.new("RGB", (Q, Q), (168, 150, 134)); d = ImageDraw.Draw(im)          # medianera: ladrillo basto con su llaga, sin ventanas
    for j in range(40):
        for i in range(-1, 17): c = r.uniform(.84, 1.14); w = 1024 / 16; x = i * w + (w / 2 if j % 2 else 0); y = j * 25.6; d.rectangle((x + 2, y + 2, x + w - 3, y + 22), fill=(int(134 * c), int(80 * c), int(60 * c)))
    o["medianera"] = _junta(im, 461, .7)
    n = ruido(471, 1, 12, 1.1); n2 = ruido(472, 12, 220, .4); a = np.array([.80, .78, .73], F) * (1 + .05 * n + .025 * n2)[..., None]; su = np.clip(ruido(473, 1, 40, 1.0, ex=.3, ey=1.0) * .35, 0, 1); a = a * (1 - su[..., None] * np.array([.22, .26, .32], F))          # pared de dentro: pintura sobada, alguna grieta y roces
    d1, d2, _ = celdas(474, 3, 1.0); gr = (1 - S(0, .008, tuerce(d2 - d1, n * 14, ruido(475, 2, 40, 1.1) * 12))) * S(.1, .9, ruido(476, 1, 4, 1.0)); ro = S(1.7, 1.95, ruido(477, 6, 130, .8)); gr = gr * 0; a = a * (1 - ro[..., None] * .5) + np.array([.58, .52, .45], F) * ro[..., None] * .5; o["pared"] = (np.clip(a, 0, 1), np.clip(.55 - gr * .25 - ro * .08, 0, 1)); return o
