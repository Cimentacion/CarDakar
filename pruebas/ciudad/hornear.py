"""Luz horneada por vértice con embree: oclusión fuera; focos, vidrieras, lava y rebotes dentro. Y paso a binario para Godot."""
import math, json, time, numpy as np
from malla import subdivide

LISOS = {'hierro', 'tela', 'hoja', 'liso'}       # van en un solo material sin textura


def escena(p):
    from embreex import rtcore_scene as rs; from embreex.mesh_construction import TriangleMesh
    s = rs.EmbreeScene(); TriangleMesh(s, p.astype(np.float32)); return s


def tapa(s, o, d, dist=None):
    """¿Hay algo entre o y o + d·dist? (d unitario)"""
    r = s.run(o.astype(np.float32), d.astype(np.float32), query='DISTANCE' if dist is not None else 'OCCLUDED')
    return r < dist if dist is not None else r >= 0


def hemis(n, k, rng):
    """k direcciones con peso coseno alrededor de cada normal (estratificadas)"""
    N = len(n); i = np.arange(k); u = (i[None] + rng.random((N, k))) / k; v = (i * .618034)[None] + rng.random((N, 1)); r = np.sqrt(u); a = v * math.tau
    x, y, z = r * np.cos(a), r * np.sin(a), np.sqrt(np.maximum(0, 1 - u)); t = np.where(np.abs(n[:, :1]) > .8, [[0, 1.0, 0]], [[1.0, 0, 0]]); b = np.cross(n, t); b /= np.linalg.norm(b, axis=1, keepdims=True); t = np.cross(b, n)
    return x[..., None] * t[:, None] + y[..., None] * b[:, None] + z[..., None] * n[:, None]


def unicos(p, n, extra=None):
    """Puntos distintos (posición + normal): se hornea una vez cada uno"""
    q = np.concatenate([np.round(p.reshape(-1, 3) * 50), np.round(n.reshape(-1, 3) * 12)], 1).astype(np.int32); _, i, inv = np.unique(q, axis=0, return_index=True, return_inverse=True); return i, inv.reshape(-1)


def oclusion(p, n, ocl, k=48, alcance=22.0, rng=np.random.default_rng(1)):
    i, inv = unicos(p, n); P, N = p.reshape(-1, 3)[i], n.reshape(-1, 3)[i]; cen = np.repeat(p.mean(1), 3, 0)[i]; s = escena(ocl); R = np.zeros(len(P)); t = time.time()
    P = P + (cen - P) * .03 + N * .06
    for a in range(0, len(P), 40000):
        q = P[a:a + 40000]; d = hemis(N[a:a + 40000], k, rng); o = np.repeat(q, k, 0); r = s.run(o.astype(np.float32), d.reshape(-1, 3).astype(np.float32), query='DISTANCE').reshape(-1, k); R[a:a + 40000] = np.clip(r / alcance, 0, 1).mean(1)
    print('oclusión', len(P), 'puntos', round(time.time() - t, 1), 's'); return R[inv].reshape(-1, 3)


def irradiancia(p, n, alb, emi, luces, ocl_p, rebotes=2, k=40, rng=np.random.default_rng(2), cielo=None):
    """luces: (N, 8) = x y z r g b radio dir_y(0 = todas). alb (T,3) y emi (T,3) por triángulo de p. cielo(d) = lo que llega de donde no hay nada. Devuelve luz (T, 3, 3)"""
    i, inv = unicos(p, n); P, N = p.reshape(-1, 3)[i], n.reshape(-1, 3)[i]; cen = np.repeat(p.mean(1), 3, 0)[i]; P = P + (cen - P) * .04 + N * .07; s = escena(ocl_p); L = np.zeros((len(P), 3)); t = time.time(); luces = np.asarray(luces, float)
    for l in luces:
        d = l[:3] - P; r = np.linalg.norm(d, axis=1); c = np.einsum('ij,ij->i', d, N) / np.maximum(r, .01); m = np.nonzero((r < l[6]) & (c > .01))[0]
        if len(m) == 0: continue
        u = d[m] / r[m, None]; v = s.run(P[m].astype(np.float32), u.astype(np.float32), query='DISTANCE') >= r[m] - .35; m, c2, r2 = m[v], c[m][v], r[m][v]; L[m] += (c2 / (1 + r2 * r2 * .045) * (1 - (r2 / l[6]) ** 2) ** 2)[:, None] * l[3:6]
    print('directa', len(P), 'puntos ×', len(luces), 'luces', round(time.time() - t, 1), 's'); D = L.copy(); T = p.shape[0]; ocl_n = len(ocl_p)
    acum = L
    for b in range(rebotes):
        rad = np.zeros((ocl_n, 3)); rad[:T] = emi + alb * acum[inv].reshape(-1, 3, 3).mean(1); I = np.zeros_like(L)
        for a in range(0, len(P), 40000):
            q = P[a:a + 40000]; d = hemis(N[a:a + 40000], k, rng); h = s.run(np.repeat(q, k, 0).astype(np.float32), d.reshape(-1, 3).astype(np.float32), query='INTERSECT'); I[a:a + 40000] = np.where((h >= 0)[:, None], rad[np.maximum(h, 0)], 0 if cielo is None else cielo(d.reshape(-1, 3))).reshape(-1, k, 3).mean(1)
        acum = D + I; print('rebote', b + 1, round(time.time() - t, 1), 's')
    return acum[inv].reshape(-1, 3, 3)


def exporta(ruta, grupos):
    """grupos: {nombre: (p, n, u, c, mat_idx, mats)} con c lineal 0..1. Trocea por celdas (metros en x y z, o la clave de cada triángulo ya hecha) y escribe cabecera JSON + binario"""
    cab, buf, pos = [], [], 0
    for g, (p, n, u, c, m, mats, celda) in grupos.items():
        cen = p.mean(1); kx, kz = (celda[:, 0], celda[:, 1]) if isinstance(celda, np.ndarray) else (np.clip(np.round(cen[:, 0] / celda[0]), -3, 3).astype(int), np.floor(cen[:, 2] / celda[1]).astype(int)); nom = np.array([('liso' if q in LISOS else q) for q in mats]); mm = nom[m]
        for key in sorted(set(zip(kx.tolist(), kz.tolist()))):
            sel = (kx == key[0]) & (kz == key[1]); sup = []
            for mt in sorted(set(mm[sel].tolist())):
                q = sel & (mm == mt); P, N, U, C = p[q].reshape(-1, 3), n[q].reshape(-1, 3), u[q].reshape(-1, 2), np.clip(c[q].reshape(-1, 3), 0, 1)
                w = np.concatenate([np.round(P * 200), np.round(N * 60), np.round(U * 2000), np.round(C * 255)], 1).astype(np.int32); _, i, inv = np.unique(w, axis=0, return_index=True, return_inverse=True); inv = inv.reshape(-1, 3)
                ok = (inv[:, 0] != inv[:, 1]) & (inv[:, 1] != inv[:, 2]) & (inv[:, 0] != inv[:, 2]); inv = inv[ok][:, ::-1]        # Godot: caras en sentido horario
                U = U[i]; U = U - np.floor(U.mean(0)) if mt.replace('i_', '') not in ('casas', 'vidriera', 'haz') else U
                a = [P[i].astype('<f4').tobytes(), N[i].astype('<f4').tobytes(), U.astype('<f4').tobytes(), np.concatenate([C[i], np.ones((len(i), 1))], 1).astype('<f4').tobytes(), inv.astype('<i4').tobytes()]
                sup.append(dict(mat=mt, nv=len(i), ni=int(inv.size), pos=pos)); [buf.append(x) for x in a]; pos += sum(len(x) for x in a)
            cab.append(dict(grupo=g, k=list(key), sup=sup))
    open(ruta + '.json', 'w').write(json.dumps(cab)); open(ruta + '.bin', 'wb').write(b''.join(buf)); print('exportado', len(cab), 'trozos', sum(len(c['sup']) for c in cab), 'superficies', sum(s['ni'] // 3 for c in cab for s in c['sup']), 'tri', sum(s['nv'] for c in cab for s in c['sup']), 'vértices', round(pos / 1e6, 1), 'MB')


def lineal(c): return np.clip(c, 0, 4) ** 2.2
