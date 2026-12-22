"""Ventanas encendidas: textura de emisión de las fachadas para las carreras de noche (sale del atlas de día)"""
import cv2, numpy as np
T = __file__.rsplit('/pruebas/', 1)[0] + '/texturas/'
a = cv2.imread(T + 'c_casas.png')[:, :, :3]; H, W = a.shape[:2]; f = a.astype(np.float32)
mx = f.max(2); vid = ((mx < 62) & (f[:, :, 0] >= f[:, :, 2] - 3)).astype(np.uint8)          # cristal: oscuro y azulado
vid = cv2.morphologyEx(vid, cv2.MORPH_OPEN, np.ones((9, 9), np.uint8)); vid = cv2.morphologyEx(vid, cv2.MORPH_CLOSE, np.ones((15, 15), np.uint8))
n, lab, st, _ = cv2.connectedComponentsWithStats(vid); out = np.zeros_like(f); fw = 2048 / 4; fh = 409.0
apaga = {(1, 2), (3, 2), (0, 2)}; k = 0
for i in range(1, n):
    x, y, w, h, s = st[i]
    if s < 2500 or w < 30 or h < 40: continue
    k += 1; m = lab == i; tienda = w > 250
    br = [1.0, .62, .9, .18, .8, 1.0, .5][k % 7] if not tienda else .8
    yy, xx = np.mgrid[0:H, 0:W]; g = 1.0 - .55 * np.clip(np.hypot((xx - x - w / 2) / (w * .75), (yy - y - h * .62) / (h * .7)), 0, 1)
    out[m] = (np.array([48., 142., 255.]) * br * g[..., None])[m]
    cru = m & (f[:, :, 2] > f[:, :, 0] + 6)          # los junquillos quedan a contraluz
    out[cru] *= .25
halo = cv2.GaussianBlur(cv2.resize(out, (512, 512), interpolation=cv2.INTER_AREA), (0, 0), 14); halo = cv2.resize(halo, (W, H)); lib = (out.max(2, keepdims=True) < 1)
out = out + lib * halo * 1.0 * (f / 255.0) + f * np.array([.085, .07, .065])
cv2.imwrite(T + 'c_casas_noche.png', cv2.resize(np.clip(out, 0, 255).astype(np.uint8), (1024, 1024), interpolation=cv2.INTER_AREA)); print(k, 'ventanas')
