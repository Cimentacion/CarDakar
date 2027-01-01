"""Las veintidós texturas de los edificios (512×512; el alfa es el relieve). Van juntas en un solo juego de capas"""
import sys, os, numpy as np, cv2
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)) + "/../dakar")
from pincel import ruido, celdas, tuerce, S, N, xx, yy, F
from scipy.ndimage import gaussian_filter
from PIL import Image, ImageDraw, ImageFont
TX = os.path.dirname(os.path.abspath(__file__)) + "/../../texturas/"
SALE = "/tmp/hi/capas"; os.makedirs(SALE, exist_ok=True)
NOM = ["adobe", "yeso", "hormigon", "chapa", "chapa_ox", "metal", "tabla", "madera", "ladrillo", "teja", "cemento", "baldosa", "bloques", "letreros", "goma", "lona", "cristal", "carton", "papeles", "oxido", "paja", "piel", "relojes", "letreros2",
       "pisos_a", "pisos_b", "viejo", "oficina", "bajos", "bajos2", "asfalto", "acera", "pintadas", "seto", "medianera", "pared"]


def lee(n):
    a = cv2.imread(TX + n + ".png")[..., ::-1].astype(F) / 255
    return cv2.resize(a, (N, N), interpolation=cv2.INTER_AREA)


def gris(a):
    return a @ np.array([0.3, 0.6, 0.1], F)


def nivela(a, m=0.62):
    return np.clip(a * (m / a.mean()), 0, 1)


def mez(a, b, t):
    t = np.asarray(t); t = t[..., None] if t.ndim == 2 and np.ndim(a) == 3 else t
    return a * (1 - t) + b * t


def col(*c):
    return np.broadcast_to(np.array(c, F), (N, N, 3)).copy()


def relieve(a, k=1.0):
    g = gris(a) if a.ndim == 3 else a
    g = g - gaussian_filter(g, 24, mode="wrap")
    return np.clip(0.5 + g * k, 0, 1)


def oxida(c, h, m, sem):          # manchas de óxido donde diga m (0..1)
    n = ruido(sem, 3, 90, 0.8); n2 = ruido(sem + 1, 20, 200, 0.4)
    o = mez(col(0.42, 0.20, 0.09), col(0.62, 0.34, 0.15), np.clip(0.5 + n * 0.35, 0, 1)) * (1 + n2 * 0.10)[..., None]
    k = S(0.35, 0.65, m + n * 0.16)
    return np.clip(mez(c, o, k), 0, 1), h - k * 0.10 + n2 * 0.02 * k


def fuente(t, negra=True):
    import subprocess
    f = subprocess.run(["fc-match", "-f", "%{file}", "DejaVu Sans Condensed:bold"], capture_output=True, text=True).stdout
    return ImageFont.truetype(f, t)


# dónde cae cada letrero dentro de su capa: (x0, y0, x1, y1) en 0..1. Lo usa casas.py
LETRAS = {
    "GASOLINA": (0, 0, 1, .125), "TALLER": (0, .125, .625, .25), "AGUA": (.625, .125, 1, .25), "MOTEL": (0, .25, .5, .375), "ACEITE": (.5, .25, 1, .375),
    "MINA 7": (0, .375, .5, .5), "PELIGRO": (.5, .375, 1, .5), "ÚLTIMA GASOLINA": (0, .5, 1, .625), "SIN COBERTURA": (0, .625, .625, .75), "BAR": (.625, .625, 1, .75),
    "APEADERO": (0, .75, .5, .875), "CERRADO": (.5, .75, 1, .875), "EL FARO": (0, .875, .5, 1), "ZONA MILITAR": (.5, .875, 1, 1)}
PINTA = {"GASOLINA": ("b3271c", "f4ead2"), "TALLER": ("1f4f8a", "f4ead2"), "AGUA": ("2b7f9e", "ffffff"), "MOTEL": ("e0a526", "3a1a10"), "ACEITE": ("20603a", "f4e6a0"),
         "MINA 7": ("4a3a28", "e8d8b0"), "PELIGRO": ("e8b818", "1a1a1a"), "ÚLTIMA GASOLINA": ("e9dcc0", "a5281c"), "SIN COBERTURA": ("3a3f46", "d8d8d0"), "BAR": ("7a1f3a", "ffe9c8"),
         "APEADERO": ("1d3f66", "ffffff"), "CERRADO": ("a5281c", "ffffff"), "EL FARO": ("f0ece0", "1f4f8a"), "ZONA MILITAR": ("50583a", "e8e4cc")}
LETRAS2 = {
    "LAS ÁNIMAS": (0, 0, 1, .125), "CANTINA": (0, .125, .5, .25), "CUARTEL": (.5, .125, 1, .25), "ARMERÍA": (0, .25, .5, .375), "FARMACIA": (.5, .25, 1, .375),
    "NO ENTRÉIS": (0, .375, .625, .5), "VADO": (.625, .375, 1, .5), "POLVORÍN": (0, .5, .5, .625), "GARAJE": (.5, .5, 1, .625), "ULTRAMARINOS": (0, .625, 1, .75),
    "AGUA HONDA": (0, .75, .625, .875), "SALIDA": (.625, .75, 1, .875), "HOTEL ORIENTE": (0, .875, .625, 1), "HORNO": (.625, .875, 1, 1)}
PINTA2 = {"LAS ÁNIMAS": ("3b2a1c", "e9d8ae"), "CANTINA": ("7a1f1a", "f0d58a"), "CUARTEL": ("1f3a5a", "e8e4d4"), "ARMERÍA": ("2c2f2a", "d8b866"), "FARMACIA": ("1f6b45", "f2f0e4"), "NO ENTRÉIS": ("d9cfae", "7a130f"), "VADO": ("20508a", "ffffff"),
          "POLVORÍN": ("4a5236", "e6dfb8"), "GARAJE": ("c98a1f", "20140a"), "ULTRAMARINOS": ("e7dcc0", "1f4a6b"), "AGUA HONDA": ("e8b818", "141414"), "SALIDA": ("1f5a3a", "ffffff"), "HOTEL ORIENTE": ("1d4a52", "f0cf7a"), "HORNO": ("a5281c", "ffe08a")}
PAPEL = {"calendario": (0, 0, .25, .5), "cartel1": (.25, 0, .5, .5), "cartel2": (.5, 0, .75, .5), "mapa": (.75, 0, 1, .5), "nota": (0, .5, .25, 1), "reloj": (.25, .5, .5, .75), "nevera": (.5, .5, .75, 1), "tele": (.25, .75, .5, 1), "panel": (.75, .5, 1, .75), "teclado": (.75, .75, 1, 1)}


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def hace():
    o = {}
    a = nivela(lee("adobe"), 0.60); o["adobe"] = (a, relieve(a, 2.2))
    # yeso pintado que se cae y deja ver el adobe
    n = ruido(1, 2, 60, 1.2); n2 = ruido(2, 30, 200, 0.4)
    y = col(0.80, 0.77, 0.71) * (1 + 0.05 * ruido(3, 2, 20, 1.0) + 0.02 * n2)[..., None]
    chorro = np.clip(ruido(4, 2, 40, 0.8, ex=0.2, ey=0.03) * 0.5, 0, 1); y = mez(y, y * [0.72, 0.64, 0.54], chorro * 0.5)
    m = S(1.05, 1.25, n + 0.12 * n2); hb = 0.62 + n2 * 0.015
    b = o["adobe"][0] * [0.92, 0.80, 0.70]; borde = S(0.95, 1.05, n + 0.12 * n2) * (1 - m)
    d1, d2, _ = celdas(5, 5, 1.0); gr = (1 - S(0, 0.03, tuerce(d2 - d1, n * 9, ruido(6, 2, 40, 1.1) * 9))) * S(-0.2, 0.8, ruido(7, 1, 4, 1.0))
    c = mez(y, b, m); c = mez(c, c * 0.72, borde * 0.7); c = mez(c, c * 0.55, gr * 0.8)
    o["yeso"] = (np.clip(c, 0, 1), np.clip(hb * (1 - m) + (0.42 + (o["adobe"][1] - 0.5) * 0.7) * m - gr * 0.12, 0, 1))
    a = nivela(lee("me_hormigon"), 0.58); a = mez(a, gris(a)[..., None] * [1.03, 1.0, 0.95], np.full((N, N), 0.55)); o["hormigon"] = (np.clip(a, 0, 1), relieve(a, 1.0))
    # chapa ondulada: la onda es de verdad en el relieve
    on = 0.5 + 0.5 * np.cos(xx * 2 * np.pi * 16)
    n = ruido(11, 2, 90, 0.9); ch = col(0.70, 0.71, 0.72) * (0.86 + 0.20 * on + 0.03 * n)[..., None]
    ju = S(0.012, 0.0, np.abs((yy + 0.02) % 0.5 - 0.02)); ch = ch * (1 - 0.45 * ju)[..., None]
    c, h = oxida(ch, 0.18 + 0.62 * on, S(0.6, 1.7, ruido(12, 1, 10, 1.2)) * 0.8 + ju * 0.25, 13); o["chapa"] = (c, np.clip(h - ju * 0.2, 0, 1))
    c, h = oxida(ch * [0.92, 0.88, 0.82], 0.18 + 0.62 * on, 0.30 + S(-0.7, 1.0, ruido(14, 1, 10, 1.2)) * 0.6, 15); o["chapa_ox"] = (c, np.clip(h - ju * 0.2, 0, 1))
    m0 = col(0.78, 0.78, 0.77) * (1 + 0.03 * ruido(16, 1, 12, 1.0))[..., None]
    des = S(1.55, 1.75, ruido(17, 4, 120, 0.9)); ra = np.clip(ruido(18, 6, 160, 0.5, ex=0.08, ey=1.0) - 2.2, 0, 1)
    c, h = oxida(m0, np.full((N, N), 0.55, F), des * 0.95, 19); o["metal"] = (np.clip(c + ra[..., None] * 0.18, 0, 1), np.clip(h - ra * 0.05, 0, 1))
    a = nivela(lee("t_madera"), 0.60); o["tabla"] = (a, relieve(a, 1.6))
    a = nivela(lee("madera"), 0.42); o["madera"] = (a, relieve(a, 1.8))
    a = nivela(lee("ma_ladri"), 0.46); a = mez(a, a * [1.12, 0.98, 0.88], np.ones((N, N))); a = np.clip(0.30 + (a - a.mean((0, 1))) * 0.62 + (a.mean((0, 1)) - 0.30) * 1.0, 0, 1); o["ladrillo"] = (a, relieve(a, 1.8))
    a = nivela(lee("c_teja"), 0.48); a = mez(a, gris(a)[..., None] * [1.25, 0.95, 0.75], np.full((N, N), 0.45)); o["teja"] = (np.clip(a, 0, 1), relieve(a, 1.4))
    n = ruido(21, 1, 200, 1.0); a = col(0.60, 0.58, 0.55) * (1 + 0.06 * n)[..., None]
    man = S(0.7, 1.6, ruido(22, 1, 14, 1.1)); a = mez(a, a * [0.45, 0.42, 0.40], man * 0.75)
    d1, d2, _ = celdas(23, 4, 1.0); gr = (1 - S(0, 0.02, tuerce(d2 - d1, n * 8, ruido(24, 2, 30, 1.2) * 10))); a = a * (1 - 0.5 * gr)[..., None]
    ar = S(0.3, 1.3, ruido(25, 1, 30, 1.0)); a = mez(a, col(0.78, 0.62, 0.42), ar * 0.45); o["cemento"] = (np.clip(a, 0, 1), np.clip(0.55 - gr * 0.3 + n * 0.02, 0, 1))
    k = 8; ix = (xx * k).astype(int); iy = (yy * k).astype(int); fx = np.abs(xx * k - ix - 0.5) * 2; fy = np.abs(yy * k - iy - 0.5) * 2
    j = np.maximum(S(0.93, 0.97, fx), S(0.93, 0.97, fy)); q = ((ix + iy) % 2)[..., None]
    a = np.where(q, col(0.80, 0.76, 0.66), col(0.42, 0.17, 0.13)) * (0.93 + 0.14 * np.random.default_rng(5).random(64)[(iy * 8 + ix) % 64])[..., None]
    a = mez(a, col(0.34, 0.30, 0.26), j); sucio = S(0.0, 1.8, ruido(26, 1, 40, 1.0)); a = mez(a, col(0.72, 0.58, 0.40), sucio * 0.5); o["baldosa"] = (np.clip(a, 0, 1), np.clip(0.62 - j * 0.3 + ruido(27, 3, 60, 1) * 0.02, 0, 1))
    a = nivela(lee("mo_bloques"), 0.52); o["bloques"] = (a, relieve(a, 1.8))
    # letreros pintados a mano sobre chapa
    for cual, LE, PI, sm in (("letreros", LETRAS, PINTA, 0), ("letreros2", LETRAS2, PINTA2, 100)):
        im = Image.new("RGB", (1024, 1024)); d = ImageDraw.Draw(im)
        for t, (x0, y0, x1, y1) in LE.items():
            b = [int(v * 1024) for v in (x0, y0, x1, y1)]; f, l = PI[t]
            d.rectangle(b, fill=rgb(f)); g = 5; d.rectangle((b[0] + g, b[1] + g, b[2] - g - 1, b[3] - g - 1), outline=rgb(l), width=4)
            ta = 96
            while True:
                fu = fuente(ta); w = d.textlength(t, font=fu)
                if w < (b[2] - b[0]) - 44: break
                ta -= 3
            d.text(((b[0] + b[2]) / 2, (b[1] + b[3]) / 2), t, font=fu, fill=rgb(l), anchor="mm")
        a = np.asarray(im.resize((N, N), Image.LANCZOS)).astype(F) / 255
        c, h = oxida(a * (0.90 + 0.05 * ruido(31 + sm, 1, 30, 1.0))[..., None], np.full((N, N), 0.6, F), S(1.2, 2.2, ruido(32 + sm, 2, 60, 1.0)) * 0.8, 33); o[cual] = (np.clip(mez(c, col(0.80, 0.68, 0.50), S(0.4, 2.2, ruido(34 + sm, 1, 20, 1.0)) * 0.3), 0, 1), h)
    n = ruido(41, 20, 220, 0.3); o["goma"] = (np.clip(col(0.30, 0.30, 0.31) * (1 + 0.12 * n + 0.10 * ruido(42, 1, 10, 1))[..., None], 0, 1), np.clip(0.5 + n * 0.05, 0, 1))
    te = 0.5 + 0.25 * (np.sin(xx * 2 * np.pi * 128) * np.sin(yy * 2 * np.pi * 128)); pl = ruido(43, 1, 8, 1.6); o["lona"] = (np.clip(col(0.70, 0.68, 0.62) * (0.92 + 0.08 * pl + 0.06 * (te - 0.5))[..., None], 0, 1), np.clip(0.5 + pl * 0.10 + (te - 0.5) * 0.08, 0, 1))
    po = np.clip(0.42 + 0.22 * ruido(44, 1, 30, 1.1), 0.06, 0.95); g = cv2.resize(cv2.imread(TX + "r_grietas.png", 0), (N, N)).astype(F) / 255
    a = mez(col(0.10, 0.13, 0.14), col(0.72, 0.62, 0.48), po * 0.75); o["cristal"] = (np.clip(a + (g * 0.35 * S(0.2, 1.0, ruido(45, 1, 3, 1)))[..., None], 0, 1)[...], np.full((N, N), 0.5, F))
    a = col(0.62, 0.46, 0.29) * (1 + 0.03 * ruido(46, 1, 200, 0.6) + 0.02 * np.sin(xx * 2 * np.pi * 96))[..., None]; ci = (np.abs(xx - 0.5) < 0.05); a = np.where(ci[..., None], a * [1.12, 1.06, 0.92], a)
    im = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)); d = ImageDraw.Draw(im); d.text((130, 390), "FRÁGIL", font=fuente(44), fill=(96, 50, 30), anchor="mm"); d.text((390, 120), "PIEZAS", font=fuente(38), fill=(70, 50, 40), anchor="mm"); o["carton"] = (np.asarray(im).astype(F) / 255, np.full((N, N), 0.5, F))
    o["papeles"] = (papeles(), np.full((N, N), 0.5, F))
    c, h = oxida(col(0.5, 0.45, 0.4), np.full((N, N), 0.5, F), np.ones((N, N), F), 51); o["oxido"] = (c, np.clip(h + ruido(52, 5, 120, 0.8) * 0.06, 0, 1))
    a = nivela(lee("va_paja"), 0.55); o["paja"] = (a, relieve(a, 1.4))
    o["relojes"] = (relojes(), np.full((N, N), 0.5, F))
    n = ruido(53, 30, 220, 0.5); o["piel"] = (np.clip(col(0.62, 0.62, 0.62) * (1 + 0.05 * n + 0.05 * ruido(54, 1, 12, 1))[..., None], 0, 1), np.clip(0.5 + n * 0.06, 0, 1))
    return o


# el cuadro de mandos: (x0, y0, x1, y1) en 0..1
RELOJ = {"vel": (0, 0, .5, .5), "gas": (.5, 0, .75, .25), "temp": (.75, 0, 1, .25), "aceite": (.5, .25, .75, .5), "agua": (.75, .25, 1, .5), "radio": (0, .5, .5, .75), "cuenta": (.5, .5, 1, .625), "rejilla": (.5, .625, 1, .75), "llave": (0, .75, .25, 1), "cuero": (.25, .75, .5, 1), "guantera": (.5, .75, 1, 1)}


def relojes():
    im = Image.new("RGB", (1024, 1024), (30, 30, 30)); d = ImageDraw.Draw(im); r = np.random.default_rng(4)
    def caja(n): return [int(v * 1024) for v in RELOJ[n]]
    def esfera(n, a0, a1, marcas, textos, rojo=None, tit="", t1=30, t2=26):
        x0, y0, x1, y1 = caja(n); c = ((x0 + x1) / 2, (y0 + y1) / 2); R = (x1 - x0) / 2; d.rectangle((x0, y0, x1, y1), fill=(18, 18, 19)); d.ellipse((c[0] - R + 3, c[1] - R + 3, c[0] + R - 3, c[1] + R - 3), fill=(120, 118, 112)); d.ellipse((c[0] - R + 14, c[1] - R + 14, c[0] + R - 14, c[1] + R - 14), fill=(22, 24, 26))
        p = lambda a, q: (c[0] + np.sin(np.radians(a)) * R * q, c[1] - np.cos(np.radians(a)) * R * q)
        if rojo: d.arc((c[0] - R * .86, c[1] - R * .86, c[0] + R * .86, c[1] + R * .86), a0 + (a1 - a0) * rojo[0] - 90, a0 + (a1 - a0) * rojo[1] - 90, fill=(210, 50, 30), width=int(R * .07))
        for i in range(marcas + 1): a = a0 + (a1 - a0) * i / marcas; g = i % max(1, marcas // max(1, len(textos) - 1)) == 0; d.line((*p(a, .86), *p(a, .70 if g else .78)), fill=(238, 232, 214), width=7 if g else 4)
        for i, t in enumerate(textos): a = a0 + (a1 - a0) * i / (len(textos) - 1); d.text(p(a, .55), t, font=fuente(t1), fill=(238, 232, 214), anchor="mm")
        if tit: d.text(p(180, .42 if n != "vel" else .30), tit, font=fuente(t2), fill=(236, 168, 60), anchor="mm")
    esfera("vel", -130, 130, 40, [str(i * 20) for i in range(11)], None, "km/h", 38, 34); esfera("gas", -70, 70, 8, ["0", "½", "1"], (0, .16), "GASOLINA", 40, 26); esfera("temp", -70, 70, 8, ["C", "", "H"], (.80, 1), "MOTOR", 40, 26); esfera("aceite", -70, 70, 8, ["0", "", "1"], (0, .2), "ACEITE", 40, 28); esfera("agua", -70, 70, 8, ["0", "", "1"], (0, .2), "AGUA", 40, 30)
    x0, y0, x1, y1 = caja("radio"); d.rectangle((x0, y0, x1, y1), fill=(38, 36, 34)); d.rectangle((x0 + 110, y0 + 30, x1 - 110, y0 + 120), fill=(214, 190, 120)); [d.line((x0 + 120 + i * 14, y0 + 40, x0 + 120 + i * 14, y0 + (76 if i % 4 else 96)), fill=(70, 50, 30), width=3) for i in range(20)]; d.line((x0 + 262, y0 + 32, x0 + 262, y0 + 118), fill=(200, 40, 30), width=5)
    for x in (x0 + 56, x1 - 56): d.ellipse((x - 38, y0 + 42, x + 38, y0 + 118), fill=(150, 146, 138)); d.ellipse((x - 26, y0 + 54, x + 26, y0 + 106), fill=(80, 78, 74))
    for i in range(5): d.rectangle((x0 + 116 + i * 58, y0 + 150, x0 + 164 + i * 58, y0 + 190), fill=(196, 190, 176))
    d.text((x0 + 256, y0 + 222), "PASO LARGO", font=fuente(26), fill=(150, 146, 138), anchor="mm")
    x0, y0, x1, y1 = caja("cuenta"); d.rectangle((x0, y0, x1, y1), fill=(12, 12, 12)); x0, y0, x1, y1 = caja("rejilla"); d.rectangle((x0, y0, x1, y1), fill=(34, 34, 34)); [d.rectangle((x0 + 10, y0 + 12 + i * 23, x1 - 10, y0 + 24 + i * 23), fill=(12, 12, 12)) for i in range(5)]
    x0, y0, x1, y1 = caja("llave"); d.rectangle((x0, y0, x1, y1), fill=(40, 40, 40)); d.ellipse((x0 + 40, y0 + 40, x1 - 40, y1 - 40), fill=(170, 165, 155)); d.ellipse((x0 + 66, y0 + 66, x1 - 66, y1 - 66), fill=(70, 68, 64)); d.rectangle((x0 + 118, y0 + 80, x0 + 138, y1 - 80), fill=(20, 20, 20))
    a = np.asarray(im.resize((N, N), Image.LANCZOS)).astype(F) / 255; n = ruido(71, 8, 220, 0.5); q = np.s_[384:512, 128:256]; a = a.copy(); d1, d2, _ = celdas(72, 60, 1.0); cu = np.clip(0.62 + 0.10 * S(0, 0.3, d2 - d1) + 0.03 * n, 0, 1); a[q] = cu[q][..., None]; q = np.s_[384:512, 256:512]; a[q] = (0.55 * (1 + 0.04 * n[q]))[..., None]
    return np.clip(a, 0, 1)


def papeles():
    im = Image.new("RGB", (1024, 1024), (180, 170, 150)); d = ImageDraw.Draw(im)
    def caja(n):
        return [int(v * 1024) for v in PAPEL[n]]
    x0, y0, x1, y1 = caja("calendario"); d.rectangle((x0, y0, x1, y1), fill=(236, 228, 208)); d.rectangle((x0, y0, x1, y0 + 250), fill=(222, 140, 60)); d.ellipse((x0 + 130, y0 + 60, x0 + 230, y0 + 160), fill=(250, 220, 120))
    d.polygon([(x0, y0 + 250), (x0 + 90, y0 + 150), (x0 + 180, y0 + 220), (x1, y0 + 130), (x1, y0 + 250)], fill=(150, 70, 40)); d.text((x0 + 128, y0 + 280), "AGOSTO", font=fuente(34), fill=(170, 30, 20), anchor="mm")
    for i in range(31):
        cx, cy = x0 + 28 + (i % 7) * 34, y0 + 320 + (i // 7) * 36; d.text((cx, cy), str(i + 1), font=fuente(19), fill=(40, 40, 40), anchor="mm")
        if i < 17: d.line((cx - 10, cy - 10, cx + 10, cy + 10), fill=(180, 30, 20), width=3)
    x0, y0, x1, y1 = caja("cartel1"); d.rectangle((x0, y0, x1, y1), fill=(38, 74, 108)); d.ellipse((x0 + 36, y0 + 60, x0 + 220, y0 + 244), fill=(240, 180, 60)); d.rectangle((x0 + 30, y0 + 240, x1 - 30, y0 + 262), fill=(240, 232, 210))
    d.text((x0 + 128, y0 + 320), "ACEITES", font=fuente(46), fill=(240, 232, 210), anchor="mm"); d.text((x0 + 128, y0 + 372), "EL TUERTO", font=fuente(38), fill=(240, 180, 60), anchor="mm"); d.text((x0 + 128, y0 + 440), "no preguntes", font=fuente(24), fill=(200, 210, 220), anchor="mm")
    d.polygon([(x0 + 128, y0 + 90), (x0 + 168, y0 + 170), (x0 + 128, y0 + 214), (x0 + 88, y0 + 170)], fill=(120, 70, 20))
    x0, y0, x1, y1 = caja("cartel2"); d.rectangle((x0, y0, x1, y1), fill=(196, 60, 34)); d.text((x0 + 128, y0 + 70), "GRAN RALLY", font=fuente(38), fill=(255, 240, 210), anchor="mm"); d.text((x0 + 128, y0 + 116), "DEL ERG", font=fuente(52), fill=(255, 206, 90), anchor="mm")
    d.polygon([(x0, y0 + 400), (x0 + 120, y0 + 260), (x1, y0 + 380), (x1, y1), (x0, y1)], fill=(240, 180, 100)); d.rectangle((x0 + 70, y0 + 300, x0 + 180, y0 + 340), fill=(30, 40, 60)); d.rectangle((x0 + 90, y0 + 270, x0 + 150, y0 + 302), fill=(30, 40, 60))
    for q in (92, 158): d.ellipse((x0 + q - 20, y0 + 324, x0 + q + 20, y0 + 364), fill=(20, 20, 20))
    d.text((x0 + 128, y0 + 470), "1987 · ANULADO", font=fuente(26), fill=(120, 30, 20), anchor="mm")
    x0, y0, x1, y1 = caja("mapa"); d.rectangle((x0, y0, x1, y1), fill=(226, 206, 164))
    r = np.random.default_rng(3); p = [(x0 + 128 + 70 * np.sin(i * 0.7) + r.uniform(-10, 10), y1 - 20 - i * 30) for i in range(16)]; d.line(p, fill=(190, 40, 30), width=7); p2 = [(2 * (x0 + 128) - a, b) for a, b in p]; d.line(p2, fill=(60, 90, 140), width=4)
    for a, b in p[::3]: d.ellipse((a - 9, b - 9, a + 9, b + 9), fill=(40, 40, 40))
    d.text((x0 + 128, y0 + 28), "AL MAR", font=fuente(34), fill=(30, 80, 130), anchor="mm")
    x0, y0, x1, y1 = caja("nota"); d.rectangle((x0, y0, x1, y1), fill=(240, 232, 200))
    for i in range(15): d.line((x0 + 20, y0 + 50 + i * 29, x0 + 20 + r.uniform(120, 215), y0 + 50 + i * 29 + r.uniform(-3, 3)), fill=(50, 60, 110), width=4)
    x0, y0, x1, y1 = caja("reloj"); d.rectangle((x0, y0, x1, y1), fill=(200, 196, 186)); c = (x0 + 128, y0 + 128); d.ellipse((c[0] - 118, c[1] - 118, c[0] + 118, c[1] + 118), fill=(240, 236, 224), outline=(30, 30, 30), width=10)
    for i in range(12): a = i * np.pi / 6; d.line((c[0] + 90 * np.sin(a), c[1] - 90 * np.cos(a), c[0] + 104 * np.sin(a), c[1] - 104 * np.cos(a)), fill=(20, 20, 20), width=6)
    d.line((c[0], c[1], c[0] - 60, c[1] - 22), fill=(20, 20, 20), width=9); d.line((c[0], c[1], c[0] + 24, c[1] - 84), fill=(20, 20, 20), width=6)
    x0, y0, x1, y1 = caja("nevera"); d.rectangle((x0, y0, x1, y1), fill=(196, 34, 28)); d.text((x0 + 128, y0 + 60), "FRESCO", font=fuente(50), fill=(255, 255, 255), anchor="mm"); d.rectangle((x0 + 24, y0 + 110, x1 - 24, y1 - 30), fill=(16, 26, 34))
    for j in range(4):
        for i in range(6): d.rounded_rectangle((x0 + 36 + i * 31, y0 + 128 + j * 86, x0 + 60 + i * 31, y0 + 190 + j * 86), 5, fill=[(220, 60, 40), (60, 140, 90), (230, 170, 50), (70, 110, 190)][(i * 3 + j) % 4])
        d.line((x0 + 24, y0 + 196 + j * 86, x1 - 24, y0 + 196 + j * 86), fill=(150, 160, 165), width=4)
    x0, y0, x1, y1 = caja("tele"); d.rectangle((x0, y0, x1, y1), fill=(24, 30, 32)); d.rounded_rectangle((x0 + 16, y0 + 16, x1 - 16, y1 - 16), 30, fill=(46, 62, 66))
    x0, y0, x1, y1 = caja("panel"); d.rectangle((x0, y0, x1, y1), fill=(90, 96, 92))
    for i in range(4):
        c = (x0 + 38 + i * 60, y0 + 64); d.ellipse((c[0] - 26, c[1] - 26, c[0] + 26, c[1] + 26), fill=(230, 226, 210), outline=(20, 20, 20), width=4); a = -1 + i * 0.6; d.line((c[0], c[1], c[0] + 20 * np.sin(a), c[1] - 20 * np.cos(a)), fill=(190, 30, 20), width=4)
        for j in range(3): d.rectangle((x0 + 20 + i * 60, y0 + 120 + j * 42, x0 + 52 + i * 60, y0 + 146 + j * 42), fill=[(180, 40, 30), (220, 170, 40), (60, 130, 70)][(i + j) % 3])
    x0, y0, x1, y1 = caja("teclado"); d.rectangle((x0, y0, x1, y1), fill=(60, 58, 54))
    for j in range(5):
        for i in range(8): d.rectangle((x0 + 12 + i * 30, y0 + 20 + j * 46, x0 + 36 + i * 30, y0 + 56 + j * 46), fill=(206, 200, 184))
    a = np.asarray(im.resize((N, N), Image.LANCZOS)).astype(F) / 255
    return np.clip(a * (0.93 + 0.04 * ruido(61, 1, 40, 1.0))[..., None] * [1.0, 0.97, 0.90], 0, 1)


if __name__ == "__main__":
    import capas_ciudad; o = hace(); o.update(capas_ciudad.hace()); fs = []
    for i, n in enumerate(NOM):
        c, h = o[n]; a = np.dstack([np.clip(c, 0, 1), np.clip(h, 0, 1)]); a8 = (a * 255 + 0.5).astype(np.uint8)
        Image.fromarray(a8, "RGBA").save(SALE + "/%02d.webp" % i, quality=84, method=5)
        b = a8[::2, ::2, :3].copy(); cv2.putText(b, "%d %s" % (i, n), (4, 14), 0, .45, (255, 0, 0), 1); fs.append(b)
    while len(fs) % 6: fs.append(fs[0] * 0)
    cv2.imwrite("/tmp/hi/capas.jpg", np.vstack([np.hstack(fs[i:i + 6]) for i in range(0, len(fs), 6)])[..., ::-1])
    print(sum(os.path.getsize(SALE + "/%02d.webp" % i) for i in range(len(NOM))) / 1e6, "MB")
