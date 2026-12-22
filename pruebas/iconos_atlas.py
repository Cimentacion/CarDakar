#!/usr/bin/env python3
"""Junta las fotos de pruebas/Iconos.tscn en texturas/iconos.png y escribe scripts/IconosAtlas.gd (id -> casilla).
Uso: python3 pruebas/iconos_atlas.py /tmp/ico"""
import glob, os, sys, math
from PIL import Image, ImageFilter, ImageEnhance
C, COLS = 104, 18
aqui = os.path.dirname(os.path.abspath(__file__))
f = sorted(glob.glob(sys.argv[1] + '/*.png'))
filas = math.ceil(len(f) / COLS)
A = Image.new('RGBA', (C * COLS, C * filas), (10, 12, 16, 0))
ids = []
for i, x in enumerate(f):
    im = Image.open(x).convert('RGBA').resize((C * 2 - 16, C * 2 - 16), Image.LANCZOS)
    g = Image.new('RGBA', (C * 2, C * 2), (10, 12, 16, 0)); g.paste(im, (8, 8))
    a = g.getchannel('A')
    borde = a.filter(ImageFilter.MaxFilter(7)).filter(ImageFilter.GaussianBlur(1.2))      # contorno oscuro para que recorte sobre cualquier fondo
    base = Image.new('RGBA', g.size, (10, 12, 16, 255)); base.putalpha(borde.point(lambda v: int(v * 0.85)))
    rgb = ImageEnhance.Color(ImageEnhance.Brightness(g.convert('RGB')).enhance(1.08)).enhance(1.12).convert('RGBA'); rgb.putalpha(a)
    base.alpha_composite(rgb)
    A.paste(base.resize((C, C), Image.LANCZOS), ((i % COLS) * C, (i // COLS) * C))
    ids.append(os.path.basename(x)[:-4].replace('+', ':'))
A.save(os.path.join(aqui, '../texturas/iconos.png'))
with open(os.path.join(aqui, '../scripts/IconosAtlas.gd'), 'w') as g:
    g.write('extends RefCounted\n## Hecho por pruebas/iconos_atlas.py: casilla de cada icono en texturas/iconos.png\n\n')
    g.write('const LADO := %d\nconst COLS := %d\nconst MAPA := {\n' % (C, COLS))
    for i in range(0, len(ids), 8):
        g.write('\t' + ', '.join('"%s": %d' % (n, i + k) for k, n in enumerate(ids[i:i + 8])) + ',\n')
    g.write('}\n')
print(len(ids), A.size)
