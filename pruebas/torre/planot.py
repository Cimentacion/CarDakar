"""Plano de la torre: el recorrido entero, por piezas. zt = metros de recorrido desde el borde de fuera del cráter.
En planta: X = lateral (+ izquierda), Z = hacia delante. Unas piezas son calzada normal (recta o arco) y otras "vías": tramos en el
aire o por la pared (montacargas, muro, sacacorchos y cañón) por los que el coche va agarrado. Este plano lo usan el modelo, la ruta y la física."""
import math, numpy as np
from scipy.ndimage import gaussian_filter1d
V = lambda *a: np.array(a, float)
YB = -70.0                                # el fondo del cráter
Z_GIRO = 680.0                            # la recta de entrada toca el círculo de la rampa
RT = 815.0 / math.tau; CX, CZ = RT, Z_GIRO         # radio de la rampa y eje de la torre
RE, RI = 170.0, 156.0
ZF = CZ - math.sqrt(RE ** 2 - CX ** 2)    # fachada, por donde cruza la recta
R_CRATER, R_FONDO, BORDE = 520.0, 262.0, 27.0       # radio del borde, del fondo y alto del labio
PISOS = [YB, YB + 250, YB + 400, YB + 555, YB + 675, YB + 960]       # suelos de las salas: rampa, montacargas, muro, sacacorchos, cañón y cima
F1, F2, F3, F4, F5, F6 = PISOS
def _dir(h): return V(math.sin(h), math.cos(h))            # rumbo h: 0 = +Z, crece a la izquierda
piezas, vias = [], []; _p, _h, _z = V(0, 0), 0.0, 0.0
def recta(L, nom=''):
    global _p, _z; piezas.append(dict(t='recta', z0=_z, L=L, p=_p.copy(), h=_h, nom=nom)); _p = _p + _dir(_h) * L; _z += L
def arco(R, ang, nom=''):
    """Curva a la izquierda"""
    global _p, _h, _z; c = _p + _dir(_h + math.pi / 2) * R; L = R * ang; piezas.append(dict(t='arco', z0=_z, L=L, p=_p.copy(), h=_h, c=c, R=R, ang=ang, nom=nom)); _h += ang; _p = c - _dir(_h + math.pi / 2) * R; _z += L
def via(nom, P, T, N, h1):
    """Vía por puntos cada metro en (X, y, Z)"""
    global _p, _h, _z; L = float(len(P) - 1); piezas.append(dict(t='via', z0=_z, L=L, p=_p.copy(), h=_h, h1=h1, nom=nom, i=len(vias))); vias.append(dict(nom=nom, z0=_z, L=L, P=P, T=T, N=N)); _p = V(P[-1][0], P[-1][2]); _h = h1; _z += L
UP = V(0, 1, 0); D3 = lambda h: V(math.sin(h), 0, math.cos(h)); P3 = lambda y: V(_p[0], y, _p[1])
def _remuestrea(P, T, N):
    d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]); n = round(d[-1]); q = np.linspace(0, d[-1], n + 1); f = lambda A: np.stack([np.interp(q, d, A[:, k]) for k in range(3)], 1); P, T, N = f(P), f(T), f(N); T = np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True); N = N - T * (N * T).sum(1, keepdims=True); N /= np.linalg.norm(N, axis=1, keepdims=True); return P, T, N
recta(Z_GIRO, 'cráter'); arco(RT, math.tau, 'rampa'); arco(60, math.pi / 2, 'sala2'); recta(58, 'sala2')
LARGO_PAD = 22.0; _s = np.linspace(0, 1, 151)[:, None]; via('montacargas', P3(F2) + D3(_h) * LARGO_PAD * _s + UP * (F3 - F2) * _s, np.repeat(D3(_h)[None], 151, 0), np.repeat(UP[None], 151, 0), _h)
recta(48, 'sala3'); arco(55, math.pi, 'sala3'); recta(36, 'sala3')
def _muro():
    h = D3(_h); p = P3(F3); Ra, Rb = 28.0, 24.0; alto = F4 - F3 - Ra - Rb; P, T, N = [], [], []
    for a in np.linspace(0, math.pi / 2, 60): P.append(p + h * Ra * math.sin(a) + UP * Ra * (1 - math.cos(a))); T.append(h * math.cos(a) + UP * math.sin(a)); N.append(UP * math.cos(a) - h * math.sin(a))
    q = P[-1]; [(P.append(q + UP * v), T.append(UP), N.append(-h)) for v in np.arange(1, alto, 1.0)]; q = q + UP * alto
    for a in np.linspace(0, math.pi / 2, 50): P.append(q + UP * Rb * math.sin(a) + h * Rb * (1 - math.cos(a))); T.append(UP * math.cos(a) + h * math.sin(a)); N.append(UP * math.sin(a) - h * math.cos(a))
    return _remuestrea(np.array(P), np.array(T), np.array(N))
via('muro', *_muro(), _h); recta(30, 'sala4')
RS, VS = 36.0, 1.75; SAC = _p + _dir(_h + math.pi / 2) * RS            # eje del sacacorchos
def _saca():
    n = 900; P, T, N = [], [], []; f = lambda t: np.clip(t, 0, 1) ** 2 * (3 - 2 * np.clip(t, 0, 1)); sub = np.array([1 - math.exp(-min(t, 1 - t) * 14) for t in np.linspace(0, 1, n)]); sub = np.cumsum(sub) / sub.sum()
    for k, t in enumerate(np.linspace(0, 1, n)): h = _h + VS * math.tau * t; q = SAC - _dir(h + math.pi / 2) * RS; P.append(V(q[0], F4 + (F5 - F4) * sub[k], q[1])); T.append(D3(h)); b = .72 * f(min(t, 1 - t) / .12); L = D3(h + math.pi / 2); N.append(UP * math.cos(b) + L * math.sin(b))
    return _remuestrea(np.array(P), np.array(T), np.array(N))
via('sacacorchos', *_saca(), _h + VS * math.tau - math.tau); recta(28, 'sala5')
X_CIMA = _p[0]; A_TUBO = math.radians(78); R_TUBO, L_TUBO = 30.0, 46.0
def _canon():
    h = D3(_h); p = P3(F5); P = [p + h * R_TUBO * math.sin(a) + UP * R_TUBO * (1 - math.cos(a)) for a in np.linspace(0, A_TUBO, 60)]; d = h * math.cos(A_TUBO) + UP * math.sin(A_TUBO); q = P[-1]; P += [q + d * v for v in np.arange(1, L_TUBO + 1)]; n0 = len(P); a, b = P[-1], V(X_CIMA, F6, CZ - 58); ma, mb = d * 430, (-h * .95 - UP * .42) * 190
    for t in np.linspace(0, 1, 400)[1:]: P.append(a * (2 * t ** 3 - 3 * t * t + 1) + ma * (t ** 3 - 2 * t * t + t) + b * (3 * t * t - 2 * t ** 3) + mb * (t ** 3 - t * t))
    P = np.array(P); d_ = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]); q = np.linspace(0, d_[-1], round(d_[-1]) + 1); P = np.stack([np.interp(q, d_, P[:, k]) for k in range(3)], 1); T = np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True); N = [UP - T[0] * (UP @ T[0])]
    for k in range(1, len(P)): v = N[-1] - T[k] * (N[-1] @ T[k]); N.append(v / np.linalg.norm(v))
    N = np.array(N); s0 = R_TUBO * A_TUBO + L_TUBO; fin = N[-1]; obj = UP - T[-1] * (UP @ T[-1]); obj /= np.linalg.norm(obj); L = np.cross(N[-1], T[-1]); g = math.atan2(obj @ L, obj @ fin); g = g % math.tau + math.tau          # tornillo: lo que falte para caer de pie y una vuelta más
    t = np.clip((np.arange(len(P)) - s0) / (len(P) - s0 - 26), 0, 1); r = g * t * t * (3 - 2 * t); L = np.cross(N, T); return P, T, N * np.cos(r)[:, None] + L * np.sin(r)[:, None]
via('cañón', *_canon(), 0.0)
Z_ARRIBA = _z; W_CIMA = _p[1]; recta(CZ + 226 - _p[1], 'cima'); Z_SALTO = _z; ZP_SALTO = _p[1]; recta(1500, 'caída'); LARGO = _z
piezas[-3 if piezas[-3]['t'] != 'via' else -2]
Z_RAMPA = (Z_GIRO + 12, Z_GIRO + 815 - 6)
_zz = np.arange(-400.0, LARGO + 400)
def _alturas():
    y = np.zeros(len(_zz)); r = CZ - _zz          # por el eje de la recta se baja al cráter
    y = perfil(np.hypot(CX, r)); k = _zz > ZF - 60; y[k] = F1
    a, b = Z_RAMPA; y = np.where(_zz > a, F1 + (F2 - F1) * np.clip((_zz - a) / (b - a), 0, 1), y); y = np.where((_zz > CZ - 340) & (_zz < b + 60), gaussian_filter1d(y, 7.0), gaussian_filter1d(y, 4.0))
    for p in piezas[2:]:
        k = (_zz >= p['z0']) & (_zz < p['z0'] + p['L'])
        if p['t'] == 'via': v = vias[p['i']]; y[k] = np.interp(_zz[k] - p['z0'], np.arange(len(v['P'])), v['P'][:, 1])
        else: y[k] = {'sala2': F2, 'sala3': F3, 'sala4': F4, 'sala5': F5, 'cima': F6, 'caída': 0.0}[p['nom']]
    k = (_zz > Z_ARRIBA + 211) & (_zz < Z_SALTO); t = (_zz[k] - Z_ARRIBA - 211) / (Z_SALTO - Z_ARRIBA - 211); y[k] = F6 - 1.6 * np.sin(np.pi * np.clip(t * 1.3, 0, 1)) ** 2 + 8.0 * np.clip((t - .45) / .55, 0, 1) ** 2          # el puente roto: cede en medio y acaba en trampolín
    y[_zz > LARGO] = 0; return y
def perfil(r):
    """Altura del cráter a r metros del centro"""
    r = np.asarray(r, float); t = np.clip((r - R_FONDO) / (R_CRATER - R_FONDO), 0, 1); d = YB + (BORDE - YB) * (t * .55 + .45 * t * t * (3 - 2 * t)); f = BORDE * (1 - np.clip((r - R_CRATER) / 150, 0, 1)) ** 2; k = np.clip((r - R_CRATER + 22) / 44, 0, 1); return np.where(r < R_CRATER - 22, d, np.where(r > R_CRATER + 22, f, d * (1 - k) + f * k - 0))
_y = _alturas()
_w = [(-400, 60), (ZF - 70, 60), (ZF - 22, 20), (ZF - 4, 14), (ZF + 30, 14.5), (Z_GIRO - 20, 16), (Z_GIRO + 800, 16)]
for p in piezas[2:]:
    w = {'sala2': 14, 'montacargas': 11, 'sala3': 13, 'muro': 10.5, 'sala4': 10.5, 'sacacorchos': 7.6, 'sala5': 7, 'cañón': 2.2, 'cima': 13, 'caída': 60}[p['nom']]; _w += [(p['z0'] + min(8, p['L'] * .2), w), (p['z0'] + p['L'] - min(12, p['L'] * .3), w)]
_an = np.interp(_zz, [a for a, _ in _w], [b for _, b in _w]); _an = gaussian_filter1d(_an, 3.0); _an[_zz >= Z_SALTO - 2] = 60; _an[(_zz > Z_SALTO - 30) & (_zz < Z_SALTO - 2)] = 11.5
suelo = lambda z: np.interp(z, _zz, _y)
ancho = lambda z: np.interp(z, _zz, _an)
def planta(z):
    """(X, Z, dx, dz) de cada metro del recorrido"""
    R = []
    for q in np.atleast_1d(z):
        p = next((p for p in piezas if q < p['z0'] + p['L']), piezas[-1]); d = q - p['z0']
        if p['t'] == 'recta': a = p['p'] + _dir(p['h']) * d; h = p['h']
        elif p['t'] == 'arco': h = p['h'] + d / p['R']; a = p['c'] - _dir(h + math.pi / 2) * p['R']
        else: v = vias[p['i']]; k = min(int(d), len(v['P']) - 1); a = V(v['P'][k][0], v['P'][k][2]); h = p['h'] if d < p['L'] * .5 or v['nom'] != 'sacacorchos' and d < p['L'] - 30 else p['h1']; h = p['h'] + VS * math.tau * d / p['L'] if v['nom'] == 'sacacorchos' else h
        R.append((a[0], a[1], math.sin(h), math.cos(h)))
    return np.array(R)
def guarda(ruta='/tmp/tr/plano.json'):
    import json; zz = np.arange(-40.0, LARGO + 60); r3 = lambda A, n=3: np.round(np.asarray(A, float), n).tolist(); T = dict(recta=0, arco=1, via=2); pz = []
    for p in piezas:
        ys = suelo(np.linspace(p['z0'], p['z0'] + p['L'] - .01, 60)); d = dict(t=T[p['t']], z0=p['z0'], L=p['L'], p=r3(p['p'], 4), h=p['h'], nom=p['nom'], y0=float(ys.min()), y1=float(ys.max()))
        if p['t'] == 'arco': d.update(c=r3(p['c'], 4), R=p['R'])
        pz.append(d)
    json.dump(dict(suelo=r3(suelo(zz)), ancho=r3(ancho(zz)), planta=r3(planta(np.arange(0, LARGO, 5.0)), 4), piezas=pz, vias=[dict(nom=v['nom'], z0=v['z0'], L=v['L'], P=r3(v['P']), T=r3(v['T'], 4), N=r3(v['N'], 4)) for v in vias]), open(ruta, 'w'))
if __name__ == '__main__':
    for p in piezas: print(p['nom'], p['t'], 'z0=%.1f L=%.1f' % (p['z0'], p['L']), 'rel', np.round(p['p'] - V(CX, CZ), 1), 'rumbo', round(math.degrees(p['h'])) % 360)
    print('salto en', round(Z_SALTO, 1), 'a', round(float(suelo(Z_SALTO - 1)), 1), 'm; largo', round(LARGO, 1), 'fachada', round(ZF, 1), 'pend máx cráter', round(float(np.max(np.abs(np.diff(suelo(np.arange(0, ZF)))))), 2))
    guarda()
