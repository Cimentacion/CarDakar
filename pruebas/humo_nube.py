#!/usr/bin/env python3
"""Hace texturas/humo_nube.png: cuatro bocanadas de humo con volumen (2x2) para las chimeneas y el cohete."""
import os, numpy as np
from scipy.ndimage import gaussian_filter, zoom
from PIL import Image
N = 128; rng = np.random.default_rng(4)
A = np.zeros((2*N, 2*N, 4), np.uint8)
yy, xx = np.mgrid[0:2*N, 0:2*N] / (N) - 1.0          # el doble de grande y se reduce
def ruido(n, k):
    r = np.zeros((n, n)); a = 1.0
    for o in range(4):
        m = k * 2**o; b = rng.random((m+3, m+3)); z = zoom(b, n/m + .5, order=3)[:n, :n]; r += z*a; a *= .5
    return r / 1.875
for v in range(4):
    h = np.full(xx.shape, -1.0)
    bolas = []
    for k in range(46):
        a = rng.random()*6.283; d = .6*rng.random()**.6; bolas.append((np.cos(a)*d, np.sin(a)*d, (.13 + .15*rng.random())*(1.15-.5*d)))
    dx = (ruido(2*N, 7)-.5)*.3; dy = (ruido(2*N, 7)-.5)*.3
    for x, y, r in bolas:
        q = r*r - (xx+dx-x)**2 - (yy+dy-y)**2
        z = np.where(q > 0, np.sqrt(np.maximum(q, 0)) + .5*(1-np.hypot(x, y)) - .2, -1)
        h = np.maximum(h, z)
    d = np.maximum(h, 0); ds = gaussian_filter(d, 2.0)
    gy, gx = np.gradient(ds, 1.0/N)
    nz = 1/np.sqrt(gx*gx+gy*gy+1); nx, ny = -gx*nz, -gy*nz
    luz = np.clip(-.35*nx - .72*ny + .55*nz, 0, 1)
    oc = np.clip((ds - gaussian_filter(d, 9))*3.2 + .55, .15, 1)          # surcos entre bocanadas
    c = np.clip(.34 + .62*luz*(.45+.55*oc) + .1*(ruido(2*N, 12)-.5), 0, 1)
    al = gaussian_filter(np.clip(d*3.4, 0, 1), 6.5)
    al *= np.clip((1.0 - np.hypot(xx, yy))*5, 0, 1)
    im = np.dstack([c*255]*3 + [np.clip(al, 0, 1)*255]).astype(np.uint8)
    im = np.asarray(Image.fromarray(im, 'RGBA').resize((N, N), Image.LANCZOS))
    A[(v//2)*N:(v//2+1)*N, (v%2)*N:(v%2+1)*N] = im
aqui = os.path.dirname(os.path.abspath(__file__))
Image.fromarray(A, 'RGBA').save(aqui + '/../texturas/humo_nube.png')
