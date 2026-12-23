#!/usr/bin/env python3
"""Añade (o cambia) iconos en texturas/iconos.png sin rehacer los demás. Uso: python3 pruebas/iconos_suma.py /tmp/icon"""
import glob, os, sys, math, re
from PIL import Image, ImageFilter, ImageEnhance
C, COLS = 104, 18
aqui = os.path.dirname(os.path.abspath(__file__))
gd = os.path.join(aqui, '../scripts/IconosAtlas.gd'); png = os.path.join(aqui, '../texturas/iconos.png')
ids = {a: int(b) for a, b in re.findall(r'"([^"]+)": (\d+)', open(gd).read())}
f = sorted(glob.glob(sys.argv[1] + '/*.png'))
n = max(ids.values()) + 1
for x in f:
    k = os.path.basename(x)[:-4].replace('+', ':')
    if k not in ids: ids[k] = n; n += 1
V = Image.open(png).convert('RGBA'); A = Image.new('RGBA', (C * COLS, C * math.ceil(n / COLS)), (10, 12, 16, 0)); A.paste(V, (0, 0))
for x in f:
    k = os.path.basename(x)[:-4].replace('+', ':'); i = ids[k]
    im = Image.open(x).convert('RGBA').resize((C * 2 - 16, C * 2 - 16), Image.LANCZOS)
    g = Image.new('RGBA', (C * 2, C * 2), (10, 12, 16, 0)); g.paste(im, (8, 8)); a = g.getchannel('A')
    borde = a.filter(ImageFilter.MaxFilter(7)).filter(ImageFilter.GaussianBlur(1.2))
    base = Image.new('RGBA', g.size, (10, 12, 16, 255)); base.putalpha(borde.point(lambda v: int(v * 0.85)))
    rgb = ImageEnhance.Color(ImageEnhance.Brightness(g.convert('RGB')).enhance(1.08)).enhance(1.12).convert('RGBA'); rgb.putalpha(a); base.alpha_composite(rgb)
    A.paste(base.resize((C, C), Image.LANCZOS), ((i % COLS) * C, (i // COLS) * C))
A.save(png)
L = sorted(ids.items(), key=lambda q: q[1])
with open(gd, 'w') as g:
    g.write('extends RefCounted\n## Hecho por pruebas/iconos_atlas.py: casilla de cada icono en texturas/iconos.png\n\n')
    g.write('const LADO := %d\nconst COLS := %d\nconst MAPA := {\n' % (C, COLS))
    for i in range(0, len(L), 8): g.write('\t' + ', '.join('"%s": %d' % q for q in L[i:i + 8]) + ',\n')
    g.write('}\n')
print(len(ids), A.size)
