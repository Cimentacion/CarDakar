import numpy as np
_g = np.random.default_rng(5).random((64, 64, 64))
def ruido3(p, k):
    q = np.asarray(p, float) * k; i = np.floor(q).astype(int); f = q - i; f = f * f * (3 - 2 * f); r = 0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1): r = r + _g[(i[..., 0] + a) % 64, (i[..., 1] + b) % 64, (i[..., 2] + c) % 64] * np.where(a, f[..., 0], 1 - f[..., 0]) * np.where(b, f[..., 1], 1 - f[..., 1]) * np.where(c, f[..., 2], 1 - f[..., 2])
    return r
