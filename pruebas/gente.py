# Esculpe a la gente de los vehículos nuevos (golfista, gasolinero, mafiosos, motorista) con campos de distancia.
# Deja /tmp/figuras.json; luego: godot --headless --path . --script res://pruebas/figuras.gd  →  modelos/fig_*.res
# El alfa del color del vértice es el brillo: 0 tela o piel · 0,5 cuero · 1 metal o charol
import numpy as np, json, sys
DIR = __file__.rsplit('/', 1)[0]
exec(open(DIR + '/figuras.py').read().split("# ------------------------------------------------------------ caballo")[0].replace("__file__.rsplit('/', 1)[0]", "DIR"))
PIEL = V(.93, .70, .56)

def cuadro(x, a, w): return np.abs((x / a + .5) % 1 - .5) * a < w          # rayas cada a metros, de medio grosor w
def pon(c, k, col):
    k = np.clip(k, 0, 1)[:, None] if k.dtype != bool else k[:, None].astype(float)
    return c * (1 - k) + V(*col) * k

# ------------------------------------------------------------ golfista (1,75 m; mira a +z; cada pieza con el cero en su articulación)
def g_torso(p):          # cero en la cintura (y = 1,00 del suelo)
    d = elip(p, (0, .05, .015), (.185, .17, .135))
    d = u(d, elip(p, (0, .095, .085), (.165, .15, .125)), .07)                      # barriguita
    d = u(d, elip(p, (0, .31, -.01), (.195, .19, .125)), .09)
    d = u(d, elip(p, (0, .40, -.045), (.17, .10, .09)), .07)                        # espalda cargada
    for s in (-1, 1): d = u(d, elip(p, (s*.185, .415, -.015), (.075, .065, .075)), .05); d = u(d, elip(p, (s*.085, .315, .085), (.08, .06, .045)), .05)
    d = u(d, caps(p, (0, .44, -.01), (0, .52, .02), .066, .058), .035)
    c = np.maximum(np.abs(np.hypot(p[..., 0], (p[..., 2] - .005) * 1.05) - .083) - .010, np.abs(p[..., 1] - .478 + .16 * p[..., 2]) - .026); d = u(d, c, .008)          # cuello del polo
    d = np.minimum(d, np.maximum(elip(p, (0, .0, .02), (.197, .30, .158)), np.abs(p[..., 1] + .055) - .019))          # cinturón
    d = np.minimum(d, caja(p, (0, -.055, .178), (.024, .02, .007), .004))
    return d
def g_cadera(p):         # cero en el centro de la cadera (0,92 del suelo)
    d = elip(p, (0, .02, .0), (.185, .13, .14)); d = u(d, elip(p, (0, .0, -.055), (.16, .11, .10)), .05)
    return u(d, caps(p, (-.09, -.05, 0), (.09, -.05, 0), .105, .105), .05)
def g_cabeza(p):         # cero en la base del cuello
    d = caps(p, (0, -.03, -.005), (0, .10, .02), .058, .056)
    d = u(d, elip(p, (0, .215, .010), (.082, .105, .102)), .03)                     # cráneo
    d = u(d, elip(p, (0, .135, .045), (.066, .062, .068)), .035)
    d = u(d, elip(p, (0, .088, .072), (.040, .028, .034)), .02)                     # mentón
    d = u(d, elip(p, (0, .065, .035), (.052, .035, .05)), .03)                      # papadita
    for s in (-1, 1):
        d = u(d, elip(p, (s*.046, .155, .083), (.028, .023, .022)), .015)           # pómulos
        d = u(d, elip(p, (s*.050, .108, .066), (.022, .026, .028)), .02)            # carrillos caídos
        d = res(d, elip(p, (s*.032, .189, .110), (.019, .013, .016)), .010)
        d = u(d, elip(p, (s*.032, .1885, .092), (.014, .012, .012)), .002)          # ojo
        d = u(d, elip(p, (s*.032, .200, .099), (.018, .0055, .010)), .004)          # párpado
        d = u(d, elip(p, (s*.032, .175, .098), (.017, .006, .009)), .006)           # bolsas
        d = u(d, elip(p, (s*.034, .215, .101), (.026, .009, .012)), .008)           # cejas de escoba
        d = u(d, elip(p, (s*.088, .175, .0), (.011, .034, .021)), .008); d = res(d, elip(p, (s*.098, .177, .006), (.008, .020, .011)), .005)
        d = res(d, caps(p, (s*.027, .150, .115), (s*.050, .112, .098), .002, .004), .010)          # surcos
        d = u(d, elip(p, (s*.078, .185, -.045), (.022, .045, .050)), .012)          # matas de pelo a los lados
        d = u(d, elip(p, (s*.082, .200, .012), (.012, .028, .014)), .008)
    d = u(d, elip(p, (0, .165, -.082), (.062, .045, .030)), .015)
    d = u(d, elip(p, (0, .172, .112), (.013, .034, .019)), .009)
    d = u(d, elip(p, (0, .150, .128), (.022, .019, .020)), .008)                    # napia
    d = u(d, elip(p, (0, .117, .100), (.030, .010, .014)), .006)                    # labios
    d = res(d, caps(p, (-.030, .1165, .117), (.030, .1165, .117), .0035, .0035), .004)
    return d
def g_brazo(p):          # hombro → codo (0,29), con la manga corta
    d = capas(p, [(0, 0, 0, .062), (0, -.16, .0, .046), (0, -.29, 0, .040)], .03)
    m = np.maximum(caps(p, (0, .01, 0), (0, -.17, 0), .078, .079), -.175 - p[..., 1]); m = np.maximum(m, -(caps(p, (0, -.10, 0), (0, -.30, 0), .067, .068)))
    return np.minimum(d, m)
def g_ante(p):           # codo → puño cerrado (0,27 a la muñeca)
    d = capas(p, [(0, 0, 0, .040), (0, -.08, .004, .042), (0, -.25, 0, .027)], .02)
    d = u(d, elip(p, (0, -.305, .004), (.034, .045, .040)), .015)
    for k in range(4): d = u(d, caps(p, (-.030, -.285 - .016*k, .030), (.022, -.285 - .016*k, .040), .0125, .0115), .005)
    return u(d, caps(p, (.022, -.27, .012), (.004, -.292, .050), .014, .011), .006)
def g_muslo(p):          # cadera → rodilla (0,43): pernera ancha y rodilla al aire
    d = capas(p, [(0, 0, 0, .070), (0, -.30, .004, .054), (0, -.43, 0, .047)], .03); d = u(d, elip(p, (0, -.425, .030), (.034, .040, .025)), .015)
    m = np.maximum(caps(p, (0, .02, 0), (0, -.36, .004), .100, .092), -.365 - p[..., 1]); m = m + .003 * np.sin(np.arctan2(p[..., 0], p[..., 2]) * 7) * ss(-.05, -.3, p[..., 1])
    m = np.maximum(m, -caps(p, (0, -.24, 0), (0, -.60, 0), .080, .080)); return np.minimum(d, m)
def g_pierna(p):         # rodilla → suelo (0,46): espinilla, calcetín y zapatilla
    d = capas(p, [(0, 0, 0, .047), (0, -.12, -.016, .050), (0, -.27, -.004, .034), (0, -.37, .0, .031)], .03)
    c = capas(p, [(0, -.235, -.005, .042), (0, -.33, .0, .040), (0, -.385, .004, .042)], .02); c = np.maximum(c, p[..., 1] + .215 + .004*np.cos(p[..., 0]*200)); d = np.minimum(d, c)
    z = elip(p, (0, -.415, .045), (.049, .048, .125)); z = u(z, elip(p, (0, -.385, -.035), (.044, .055, .055)), .025); z = u(z, elip(p, (0, -.40, .065), (.046, .045, .085)), .02)
    z = np.maximum(z, -.442 - p[..., 1]); s = caja(p, (0, -.447, .042), (.051, .014, .128), .012); s = np.maximum(s, np.hypot(p[..., 0] / .055, (p[..., 2] - .042) / .136) * .07 - .07)
    return np.minimum(d, u(z, s, .006))
ROSA, CANA = (1.0, .60, .76), (.93, .92, .90)
def pinta_g(v, que):
    x, y, z = v.T; ax = np.abs(x); g = np.zeros(len(v)); c = np.tile(PIEL, (len(v), 1)) * (1 + .03 * ruido(v, 60)[:, None])
    def man(c, cx, cy, cz, r, f, col=(.86, .42, .36)): return pon(c, np.exp(-((ax-cx)**2 + (y-cy)**2 + (z-cz)**2) / r**2) * f, col)
    if que == 'torso':
        c = np.tile(V(*ROSA), (len(v), 1)); c = pon(c, ss(.0035, .002, np.abs(ax - .017)) * (z > .05) * ss(.33, .34, y) * ss(.47, .46, y), (.80, .28, .48))
        for k in range(3): c = pon(c, np.hypot(x, y - .36 - .035*k) < .0065, (1, 1, 1))
        cuello = (np.hypot(x, z) < .098) & (y > .452 - .16*z); c = pon(c, cuello, (1.0, .60, .78)); c = pon(c, (y > .497 - .16*z) | ((np.hypot(x, z) < .070) & (y > .47)), PIEL)
        cint = np.abs(y + .055) < .020; c = pon(c, cint, (.96, .96, .94)); g[cint] = .4
        h = (np.abs(x) < .026) & (np.abs(y + .055) < .022) & (z > .172); c = pon(c, h, (.95, .75, .3)); g[h] = 1
        c = pon(c, (np.hypot(x - .10, y - .33) < .014) & (z > 0), (.12, .45, .22))
    elif que == 'cadera': c = np.tile(V(.93, .89, .78), (len(v), 1)); c = cuadros(c, v)
    elif que == 'cabeza':
        c = man(c, 0, .150, .135, .030, .65); c = man(c, .046, .150, .09, .032, .45); c = man(c, .09, .175, 0, .03, .35); c = man(c, 0, .31, .02, .07, .22)
        c = pon(c, .20 * ss(.10, .06, y) * (z > .0), (.80, .55, .45))
        for s in (-1, 1):
            q = np.linalg.norm((v - V(s*.032, .1885, .101)) / V(.013, .009, .010), axis=1); c = pon(c, ss(1.15, .9, q), (.97, .95, .92))
            q = np.hypot(x - s*.031, y - .1885); c = pon(c, (q < .0062) & (z > .097), (.24, .42, .60)); c = pon(c, (q < .003) & (z > .097), (.02, .02, .03))
        for a, b, r in ((.055, .27, .007), (.03, .29, .005), (-.05, .285, .006), (-.02, .305, .004), (.07, .25, .004)): c = pon(c, np.exp(-((x-a)**2 + (y-b)**2) / r**2) * (z > -.02) * .5, (.66, .44, .32))          # manchas de la edad
        ce = (np.abs(ax - .034) < .027) & (np.abs(y - .216) < .0085) & (z > .09); c = pon(c, ce, CANA)
        pelo = (ss(.232, .218, y + .25*np.clip(z, 0, 1)) * ss(.115, .13, y) * ss(.030, .018, z) * np.maximum(ss(.066, .074, ax), ss(-.055, -.065, z))); hebra = .86 + .14 * np.sin(y*520 + z*260)
        ore = (ax > .083) & (np.abs(z - .003) < .022) & (np.abs(y - .175) < .036); pelo = np.where(ore, 0, pelo); c = pon(c, pelo, CANA) * (1 - np.clip(pelo, 0, 1)[:, None] * (1 - hebra[:, None]))
        c = pon(c, ss(.013, .009, np.abs(y - .1165)) * (ax < .030) * (z > .095) * .55, (.76, .40, .38)); c = pon(c, (np.abs(y - .1165) < .0028) & (ax < .029) & (z > .09), (.35, .12, .12))
        c = pon(c, (ss(.112, .100, y) * ss(.055, .07, y) * (z > .02) + ss(.128, .134, y) * ss(.146, .140, y) * (ax < .03) * (z > .10)) * .22, (.75, .73, .72))
    elif que == 'brazo': k = (np.hypot(x, z) > .058) & (y > -.18) | (y > -.02); c = pon(c, k, ROSA); c = pon(c, k & (y < -.158), (1.0, .60, .78)); c = pon(c, ~k & (y < -.18), PIEL * .97)
    elif que in ('ante', 'anteg'):
        c = pon(c, np.clip(ruido(v, 55, 2) - .45, 0, 1) * .8, (.70, .47, .35))
        if que == 'anteg': k = y < -.245; c = pon(c, k, (.96, .96, .94)); g[k] = .35; c = pon(c, np.abs(y + .252) < .006, (.12, .45, .22))
        else: k = np.abs(y + .225) < .010; c = pon(c, k, (.95, .76, .3)); g[k] = 1
    elif que == 'muslo': k = (y > -.37) & ((np.hypot(x, z) > .072) | (y > -.2)); c2 = cuadros(np.tile(V(.93, .89, .78), (len(v), 1)), v); c = np.where(k[:, None], c2, c); c = pon(c, k & (y < -.345), (.86, .81, .69))
    elif que == 'pierna':
        c = pon(c, (np.abs(np.sin(x*150 + y*70 + np.sin(y*90)*1.4)) < .10) & (z < .0) & (y > -.2) & (y < -.03), (.62, .52, .66))          # varices
        cal = (y < -.214) & (y > -.392); c = pon(c, cal, (.97, .97, .96)); c = pon(c, cal & ((np.abs(y + .235) < .006) | (np.abs(y + .255) < .006)), (.12, .45, .22))
        zap = (y < -.372) & ~cal | (y < -.392) | ((y < -.355) & (z > .045)); c = pon(c, zap, (.95, .96, .97)); c = pon(c, zap & (y < -.434), (.80, .82, .84)); c = pon(c, zap & (y > -.43) & (np.abs(z + .035) < .030) & (y < -.375), (.15, .5, .28))
        c = pon(c, zap & (y > -.40) & (ax < .026) & cuadro(z, .022, .005) & (z > .04) & (z < .115), (.15, .5, .28)); g[zap] = .3
    return c, g
def cuadros(c, v):       # tela de cuadros, discreta
    x, y, z = v.T; a = np.arctan2(x, z) * .10
    c = pon(c, cuadro(a, .055, .0085) * .55, (.62, .74, .60)); return pon(c, cuadro(y, .055, .0085) * .55, (.62, .74, .60))


# ------------------------------------------------------------ cabeza de adulto (cero en la base del cuello), para los demás
def dos(f, lo, hi, yc, h1, n1, h2, n2):
    """Cuerpo por debajo de yc y cabeza por encima, cada uno con su detalle"""
    a = malla(lambda p: np.maximum(f(p), p[..., 1] - yc - .012), lo, (hi[0], yc + .05, hi[2]), h1, n1)
    b = malla(lambda p: np.maximum(f(p), yc - p[..., 1]), (max(lo[0], -.27), yc - .03, max(lo[2], -.20)), (min(hi[0], .27), hi[1], min(hi[2], .42)), h2, n2)
    v = np.concatenate([a[0], b[0]]); n = np.concatenate([a[1], b[1]]); t = np.concatenate([a[2], b[2] + len(a[0])]); return v, n, t
def cabeza_b(p, gordo=0.0, nariz=1.0):
    d = caps(p, (0, -.05, -.012), (0, .09, .012), .056 + gordo*.4, .054 + gordo*.3)
    d = u(d, elip(p, (0, .205, .005), (.078, .108, .098)), .03); d = u(d, elip(p, (0, .128, .040), (.062 + gordo, .060, .066)), .035)
    d = u(d, elip(p, (0, .082, .068), (.036, .026, .032)), .02)
    for s in (-1, 1):
        d = u(d, elip(p, (s*.045, .150, .080), (.026, .022, .022)), .015); d = res(d, elip(p, (s*.031, .183, .106), (.018, .012, .015)), .010)
        d = u(d, elip(p, (s*.031, .1825, .089), (.0135, .011, .012)), .002); d = u(d, elip(p, (s*.031, .193, .096), (.018, .005, .010)), .004); d = u(d, elip(p, (s*.033, .207, .097), (.024, .007, .010)), .008)
        d = u(d, elip(p, (s*.082, .168, -.002), (.010, .031, .019)), .008)
    d = u(d, elip(p, (0, .166, .108), (.012, .032, .016*nariz)), .009); d = u(d, elip(p, (0, .147, .120), (.018*nariz, .015, .017*nariz)), .008)
    d = u(d, elip(p, (0, .114, .098), (.027, .010, .013)), .006); return res(d, caps(p, (-.027, .1135, .114), (.027, .1135, .114), .003, .003), .004)
def cara_b(c, v, pelo, ojos=(.25, .16, .10), labio=(.72, .38, .35), mejilla=.35):
    x, y, z = v.T; ax = np.abs(x)
    def man(c, cx, cy, cz, r, f, col=(.86, .42, .36)): return pon(c, np.exp(-((ax-cx)**2 + (y-cy)**2 + (z-cz)**2) / r**2) * f, col)
    c = man(c, 0, .147, .13, .028, mejilla); c = man(c, .046, .145, .088, .030, mejilla)
    for s in (-1, 1):
        q = np.linalg.norm((v - V(s*.031, .1825, .098)) / V(.0125, .0085, .010), axis=1); c = pon(c, ss(1.15, .9, q), (.97, .96, .94))
        q = np.hypot(x - s*.030, y - .1825); c = pon(c, (q < .0060) & (z > .094), ojos); c = pon(c, (q < .0030) & (z > .094), (.02, .02, .03))
    c = pon(c, (np.abs(ax - .033) < .024) & (np.abs(y - .2085) < .0062) & (z > .085), pelo)
    c = pon(c, ss(.013, .009, np.abs(y - .1135)) * (ax < .027) * (z > .09) * .7, labio); return pon(c, (np.abs(y - .1135) < .0024) & (ax < .026) & (z > .088), (.30, .10, .10))

# ------------------------------------------------------------ gasolinero (de pie, suelo en 0): mono, gorra y bigote; los brazos van aparte
def s_cuerpo(p):
    d = elip(p, (0, 1.02, .01), (.175, .16, .135)); d = u(d, elip(p, (0, 1.09, .06), (.155, .13, .12)), .07); d = u(d, elip(p, (0, 1.30, -.01), (.19, .19, .12)), .09)
    for s in (-1, 1): d = u(d, elip(p, (s*.185, 1.41, -.01), (.075, .065, .075)), .05)
    d = u(d, elip(p, (0, .92, -.02), (.175, .11, .135)), .05)
    for s in (-1, 1):
        d = u(d, capas(p, [(s*.095, .88, 0, .098), (s*.12, .50, .015, .078), (s*.13, .13, -.005, .074)], .03), .03); b = elip(p, (s*.135, .045, .05), (.052, .05, .13)); d = np.minimum(d, np.maximum(u(b, elip(p, (s*.135, .09, -.03), (.05, .07, .055)), .02), -p[..., 1]))
    q = p - V(0, 1.455, 0); d = u(d, cabeza_b(q, .008, 1.25), .012)
    c = np.maximum(np.abs(np.hypot(p[..., 0], p[..., 2] * 1.05) - .080) - .010, np.abs(p[..., 1] - 1.475 + .16 * p[..., 2]) - .024) if False else np.maximum(np.abs(np.hypot(p[..., 0], p[..., 2] * 1.05) - .080) - .010, np.abs(p[..., 1] - 1.468 + .16 * p[..., 2]) - .020); d = u(d, c, .008)
    for s in (-1, 1): d = u(d, capas(q, [(s*.004, .128, .118, .010), (s*.028, .124, .110, .011), (s*.046, .112, .092, .005)], .008), .003)          # bigotazo
    g = np.maximum(elip(q, (0, .235, .0), (.094, .085, .110)), .222 - q[..., 1]); d = np.minimum(d, g)                                                   # gorra
    d = np.minimum(d, np.maximum(elip(q, (0, .226, .085), (.078, .012, .095)), -(q[..., 2] - .06))); return d
def s_brazo(p): return caps(p, (0, .01, 0), (0, -.29, 0), .070, .054)
def s_ante(p):
    d = capas(p, [(0, 0, 0, .054), (0, -.20, 0, .046)], .02); d = np.minimum(d, np.maximum(np.hypot(p[..., 0], p[..., 2]) - .052, np.abs(p[..., 1] + .215) - .018))
    d = u(d, elip(p, (0, -.305, .004), (.036, .047, .042)), .012); d = np.minimum(d, caps(p, (0, -.2, 0), (0, -.27, 0), .035, .034))
    for k in range(4): d = u(d, caps(p, (-.032, -.285 - .016*k, .032), (.024, -.285 - .016*k, .042), .0135, .0125), .005)
    return d
MONO, MONO2 = (.12, .46, .34), (.98, .92, .72)
def pinta_s(v, que):
    x, y, z = v.T; ax = np.abs(x); g = np.zeros(len(v)); c = np.tile(V(*MONO), (len(v), 1))
    if que == 'cuerpo':
        c = pon(c, (ax < .006) & (z > .05) & (y > .88) & (y < 1.46), (.92, .78, .32)); c = pon(c, (np.abs(ax - .10) < .045) & (np.abs(y - 1.31) < .030) & (z > .04) & (x > 0), MONO2); c = pon(c, (np.abs(ax - .10) < .032) & (np.abs(y - 1.31) < .008) & (z > .04) & (x > 0), (.12, .16, .4))
        ci = np.abs(y - .965) < .018; c = pon(c, ci, (.14, .11, .10)); g[ci] = .4; c = pon(c, (y > .30) & (y < .345) | (y > .62) & (y < .665), MONO2)
        bo = (y < .125) & (y > -.1); c = pon(c, bo, (.13, .11, .10)); g[bo] = .4
        q = v - V(0, 1.455, 0); cab = (np.hypot(x, z - .03) < .128) & (y > 1.482 - .16*z); c2 = cara_b(np.tile(PIEL * .97, (len(v), 1)), q, (.62, .60, .58)); c = np.where(cab[:, None], c2, c)
        c = pon(c, cab & (q[:, 1] < .134) & (q[:, 1] > .100) & (q[:, 2] > .096) & (np.abs(q[:, 1] - .122 + .22*np.maximum(0, ax - .02)) < .013), (.62, .60, .58))
        pel = cab & (q[:, 1] > .13) & ((q[:, 2] < .02) & (ax > .066) & (ax < .085) | (q[:, 2] < -.045)); c = pon(c, pel, (.62, .60, .58))
        go = (q[:, 1] > .2235) & (np.hypot(x, z) < .2); c = pon(c, go, MONO); c = pon(c, go & (q[:, 1] < .240) & (q[:, 2] < .1), MONO2); c = pon(c, go & (np.hypot(x, q[:, 1] - .272) < .026) & (z > .05), MONO2); c = pon(c, (q[:, 1] > .21) & (q[:, 1] < .2415) & (z > .098), MONO)
    elif que == 'ante': k = y < -.197; c = pon(c, k, MONO2); c = pon(c, y < -.236, (.16, .14, .13)); g[y < -.236] = .4
    return c, g

# ------------------------------------------------------------ mafioso asomado (cero en la cintura, mira a +z; los brazos ya van sujetando la metralleta)
M_MAN = [(-.075, .30, .27), (.055, .335, .50)]          # mano de atrás (gatillo) y de delante
def m_busto(p):
    d = elip(p, (0, .05, 0), (.175, .16, .125)); d = u(d, elip(p, (0, .28, -.01), (.205, .21, .13)), .09)
    for s in (-1, 1): d = u(d, elip(p, (s*.205, .405, -.01), (.085, .062, .08)), .05)
    d = u(d, caps(p, (0, .44, -.01), (0, .53, .01), .066, .058), .03)
    for s, cod, man in ((-1, (-.33, .16, .10), M_MAN[0]), (1, (.31, .20, .28), M_MAN[1])):
        d = u(d, caps(p, (s*.215, .39, .0), cod, .070, .058), .03); m = V(*man); c0 = V(*cod); d = u(d, caps(p, cod, tuple(c0 + (m - c0) * .80), .058, .046), .02)
        d = np.minimum(d, caps(p, tuple(c0 + (m - c0) * .74), tuple(c0 + (m - c0) * .88), .043, .043)); d = u(d, elip(p, man, (.040, .044, .044)), .012)
        for k in range(4): d = u(d, caps(p, tuple(m + V(s*.030, -.024 + .016*k, .012)), tuple(m + V(-s*.022, -.022 + .016*k, .036)), .0125, .011), .005)
    for s in (-1, 1): d = u(d, capas(p, [(s*.055, .46, .055, .016), (s*.070, .36, .112, .018), (s*.030, .20, .128, .012)], .01), .010)          # solapas
    d = u(d, capas(p, [(0, .43, .080, .014), (0, .30, .130, .018), (0, .18, .135, .012)], .01), .006)                                          # corbata
    q = p - V(0, .462, .01); d = np.minimum(d, cabeza_b(q, .006, 1.1))
    cop = np.maximum(elip(q, (0, .245, -.004), (.090, .100, .112)), .212 - q[..., 1]); cop = np.maximum(cop, q[..., 1] - .315); cop = res(cop, elip(q, (0, .335, -.01), (.022, .035, .09)), .02)
    r = np.hypot(q[..., 0] / 1.0, (q[..., 2] - .006) / 1.13); y0 = .213 + .55 * np.clip(r - .10, 0, 1) * np.clip(np.abs(q[..., 0]) * 7 - .25, 0, 1) - .22 * np.clip(q[..., 2] - .08, 0, 1)
    ala = np.maximum(np.abs(q[..., 1] - y0) - .0065, r - .160) * .8; d = np.minimum(d, np.minimum(cop, ala))
    return np.minimum(d, caps(q, (.018, .112, .112), (.040, .100, .185), .0085, .0095))                                                                  # puro
def pinta_m(v):
    x, y, z = v.T; ax = np.abs(x); g = np.zeros(len(v)); TR = V(.25, .26, .33); c = np.tile(TR, (len(v), 1)); c = c * (1 + .06 * np.sin(x * 160))[:, None]
    cam = (ax < .055 * ss(.12, .40, y) + .004) & (z > .06) & (y > .14) & (y < .47); c = pon(c, cam, (.95, .95, .93)); c = pon(c, (ax < .020) & (z > .085) & (y > .14) & (y < .452), (.72, .06, .08))
    c = pon(c, (np.hypot(x, z) < .080) & (y > .452) & (y < .49 - .10*z), (.95, .95, .93)); c = pon(c, (np.hypot(x - .115, y - .33) < .022) & (z > .05), (.85, .08, .10))          # clavel
    for s, cod, man in ((-1, (-.33, .16, .10), M_MAN[0]), (1, (.31, .20, .28), M_MAN[1])):
        c0, m = V(*cod), V(*man); t = ((v - c0) @ (m - c0)) / ((m - c0) @ (m - c0)); cerca = np.linalg.norm(v - (c0 + np.clip(t, 0, 1.3)[:, None] * (m - c0)), axis=1) < .075; c = pon(c, cerca & (t > .80), (.95, .95, .93)); c = pon(c, cerca & (t > .875), PIEL)
    q = v - V(0, .462, .01); cab = (np.hypot(x, z - .035) < .135) & (y > .488 - .10*z); c2 = cara_b(np.tile(PIEL, (len(v), 1)), q, (.09, .07, .06), mejilla=.2); bar = ss(.135, .115, q[:, 1]) * ss(.055, .075, q[:, 1]) * (q[:, 2] > .0) * .35; c2 = pon(c2, bar, (.45, .40, .42)); c = np.where(cab[:, None], c2, c)
    c = pon(c, cab & (q[:, 1] > .12) & (q[:, 1] < .22) & ((q[:, 2] < .018) & (ax > .064) & (ax < .083) | (q[:, 2] < -.045)), (.09, .07, .06))
    som = (q[:, 1] > .205 + .0*x) & (y > .60); som &= ~((q[:, 1] < .222) & (np.hypot(x, q[:, 2] - .02) < .110) & (q[:, 2] > .05) & (np.hypot(x, q[:, 2] - .07) < .062)); c = pon(c, som, (.21, .21, .27)); c = pon(c, (q[:, 1] > .218) & (q[:, 1] < .243) & (np.hypot(x, q[:, 2]) < .118), (.80, .78, .74))
    pu = (q[:, 2] > .124) & (q[:, 1] < .125) & (q[:, 1] > .08) & (ax < .06); c = pon(c, pu, (.36, .20, .11)); c = pon(c, pu & (q[:, 2] > .182), (1.0, .42, .12)); return c, g

# ------------------------------------------------------------ motorista (cero en el sillín, mira a +z, manos en el manillar)
def r_chica(p):
    d = elip(p, (0, .04, -.03), (.155, .11, .135)); d = u(d, elip(p, (0, .20, .035), (.122, .15, .095)), .07); d = u(d, elip(p, (0, .36, .13), (.150, .13, .10)), .07)
    for s in (-1, 1):
        d = u(d, elip(p, (s*.058, .345, .205), (.062, .055, .045)), .04); d = u(d, elip(p, (s*.150, .43, .15), (.058, .05, .058)), .04)
        d = u(d, capas(p, [(s*.165, .425, .155, .048), (s*.265, .28, .30, .036), (s*.285, .185, .52, .026)], .03), .02); d = u(d, elip(p, (s*.285, .175, .575), (.036, .038, .045)), .015)
        d = u(d, capas(p, [(s*.095, .02, .02, .100), (s*.235, -.06, .36, .078), (s*.255, -.09, .40, .072)], .04), .04); d = u(d, capas(p, [(s*.255, -.09, .40, .068), (s*.27, -.30, .30, .062), (s*.275, -.42, .24, .052)], .03), .02)
        d = u(d, caja(p, (s*.215, -.015, .22), (.055, .055, .05), .02), .02)                                                                       # bolsillos del pantalón
        b = capas(p, [(s*.275, -.34, .275, .066), (s*.28, -.50, .20, .060)], .02); b = u(b, elip(p, (s*.285, -.555, .275), (.052, .048, .125)), .03); d = np.minimum(d, np.maximum(b, -.600 - p[..., 1]))
    d = u(d, caps(p, (0, .44, .155), (0, .50, .18), .050, .044), .03)
    q = p - V(0, .460, .175); d = np.minimum(d, cabeza_b(q * V(1.05, 1, 1.03), -.006, .82))
    cas = np.maximum(elip(q, (0, .225, -.012), (.103, .112, .122)), .185 + .25*np.clip(q[..., 2], 0, 1) - q[..., 1]); d = np.minimum(d, cas); d = np.minimum(d, np.maximum(elip(q, (0, .245, .09), (.075, .012, .070)), -(q[..., 2] - .08)))
    for s in (-1, 1):
        d = np.minimum(d, elip(q, (s*.042, .262, .100), (.036, .029, .026))); d = np.minimum(d, elip(q, (s*.098, .165, .0), (.014, .050, .034)))      # gafas subidas y orejeras
        d = np.minimum(d, capas(q, [(s*.105, .150, -.03, .022), (s*.175, .165, -.05, .040), (s*.215, .09, -.055, .042), (s*.225, .0, -.05, .032), (s*.215, -.085, -.045, .008)], .03))          # coletas
    return d
def pinta_r(v):
    x, y, z = v.T; ax = np.abs(x); g = np.zeros(len(v)); PI = V(.96, .76, .64); CAQ, NEG = (.47, .47, .33), (.12, .12, .13); c = np.tile(PI, (len(v), 1))
    cam = (y > .10) & (y < .478 - .5*(ax < .055)*np.clip(z - .13, 0, 1)) & (ax < .165) & (z < .30) & (z > -.1); c = pon(c, cam, NEG)
    ch = cam & (ax > .040 + .25*np.clip(y - .2, 0, 1)) & (y > .14); c = pon(c, ch, (.42, .24, .14)); g[ch] = .45                                      # chaleco de cuero
    pan = (y < .125 - .10*np.clip(z, 0, .6)) & ~((ax > .24) & (y > .1)) & (y > -.61) & ~((z > .43) & (y > .03)); c = pon(c, pan, CAQ); c = pon(c, pan & (np.abs(y - .095 + .10*np.clip(z, 0, .6)) < .018) & (z < .2), (.20, .13, .09))
    ro = pan & (np.linalg.norm((v - V(0, -.075, .45)) * V(0, 1, 1), axis=1) < .060) & (z > .36); c = pon(c, ro, (.17, .17, .18))                                            # rodilleras
    bo = (y < -.325 + .3*(z - .28)) & (ax > .18); c = pon(c, bo, (.16, .11, .08)); g[bo] = .5; c = pon(c, bo & (np.abs((y + .42) % .07 - .035) < .010), (.55, .42, .20)); c = pon(c, bo & (y < -.585), (.05, .05, .05))
    man = (ax > .22) & (z > .485) & (y > .1); c = pon(c, man, (.18, .15, .13)); g[man] = .45
    q = v - V(0, .460, .175); cab = (y > .50) & (np.hypot(x, q[:, 2] - .03) < .125); c2 = cara_b(np.tile(PI, (len(v), 1)), q * V(1.05, 1, 1.03), (.52, .26, .10), (.16, .45, .30), (.85, .18, .22), .22); c = np.where(cab[:, None], c2, c)
    cas = (y > .49) & ((q[:, 1] > .188 + .25*np.clip(q[:, 2], 0, 1)) | (q[:, 2] < -.05)) & (np.hypot(x, q[:, 2]) < .17); c = pon(c, cas, (.60, .17, .12)); g[cas] = .5; c = pon(c, cas & (ax < .014), (.95, .92, .84))
    ore = (np.abs(ax - .100) < .017) & (np.abs(q[:, 1] - .165) < .052) & (np.abs(q[:, 2]) < .037); c = pon(c, ore, (.30, .17, .10)); g[ore] = .45
    co = (ax > .112) & (y > .36) & (q[:, 2] < .02) & (np.abs(ax - .17) < .10) & ~((ax < .195) & (y < .485)); heb = .85 + .15*np.sin(y*230 + ax*90); c = pon(c, co, (.90, .40, .14)); c[co] *= heb[co][:, None]; c = pon(c, co & (np.abs(ax - .128) < .012) & (q[:, 1] > .1), (.15, .45, .50))
    ga = (np.abs(ax - .042) < .038) & (np.abs(q[:, 1] - .262) < .031) & (q[:, 2] > .098); c = pon(c, ga, (.72, .56, .26)); g[ga] = 1; le = ga & (np.hypot((ax - .042) / .030, (q[:, 1] - .262) / .023) < 1) & (q[:, 2] > .112); c = pon(c, le, (.30, .62, .72)); g[le] = 1
    return c, g

P = {
 'golf_torso': (g_torso, (-.29, -.14, -.19), (.29, .58, .25), .0085, 2600, lambda v: pinta_g(v, 'torso')),
 'golf_cadera': (g_cadera, (-.23, -.20, -.2), (.23, .17, .18), .012, 420, lambda v: pinta_g(v, 'cadera')),
 'golf_cabeza': (g_cabeza, (-.115, -.10, -.13), (.115, .34, .16), .0045, 4200, lambda v: pinta_g(v, 'cabeza')),
 'golf_brazo': (g_brazo, (-.1, -.34, -.1), (.1, .1, .1), .0075, 420, lambda v: pinta_g(v, 'brazo')),
 'golf_ante': (g_ante, (-.07, -.37, -.07), (.07, .06, .08), .0055, 620, lambda v: pinta_g(v, 'ante')),
 'golf_anteg': (g_ante, (-.07, -.37, -.07), (.07, .06, .08), .0055, 620, lambda v: pinta_g(v, 'anteg')),
 'golf_muslo': (g_muslo, (-.13, -.49, -.13), (.13, .13, .13), .009, 620, lambda v: pinta_g(v, 'muslo')),
 'gas_cuerpo': (s_cuerpo, (-.30, -.02, -.2), (.30, 1.80, .24), (1.485, .0085, 2600, .0048, 2600), 0, lambda v: pinta_s(v, 'cuerpo')),
 'gas_brazo': (s_brazo, (-.1, -.37, -.1), (.1, .1, .1), .011, 180, lambda v: pinta_s(v, 'brazo')),
 'gas_ante': (s_ante, (-.08, -.37, -.08), (.08, .07, .08), .007, 480, lambda v: pinta_s(v, 'ante')),
 'maf_busto': (m_busto, (-.44, -.13, -.21), (.44, .82, .60), (.485, .0085, 2700, .0050, 2700), 0, pinta_m),
 'mot_chica': (r_chica, (-.38, -.62, -.24), (.38, .84, .66), (.488, .0080, 5200, .0050, 3600), 0, pinta_r),
 'golf_pierna': (g_pierna, (-.075, -.475, -.12), (.075, .06, .2), .0062, 1100, lambda v: pinta_g(v, 'pierna')),
}
solo = sys.argv[1:]
out = {}
for k, (f, lo, hi, h, n, pin) in P.items():
    if solo and not any(k.startswith(s) for s in solo): continue
    v, nn, t = malla(f, lo, hi, h, n) if not isinstance(h, tuple) else dos(f, lo, hi, *h); c, g = pin(v); print(k, len(v), len(t))
    out[k] = dict(v=np.round(v, 4).ravel().tolist(), n=np.round(nn, 3).ravel().tolist(), c=np.round(np.clip(c, 0, 1), 3).ravel().tolist(), g=np.round(g, 2).tolist(), t=t.ravel().tolist())
json.dump(out, open('/tmp/figuras.json', 'w'))
