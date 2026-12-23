# Esculpe a los de los vehículos nuevos: cerdos, luchadores de sumo, la Virgen del paso, nazarenos y costaleros.
# Deja /tmp/figuras.json; luego: godot --headless --path . --script res://pruebas/figuras.gd  →  modelos/fig_*.res
# El alfa del color del vértice es el brillo: 0 tela o piel · 0,5 cuero · 1 metal
import numpy as np, json, sys
TAU = 2*np.pi
DIR = __file__.rsplit('/', 1)[0]
exec(open(DIR + '/figuras.py').read().split("# ------------------------------------------------------------ caballo")[0].replace("__file__.rsplit('/', 1)[0]", "DIR"))
def pon(c, k, col):
    k = np.clip(k, 0, 1)[:, None] if k.dtype != bool else k[:, None].astype(float)
    return c * (1 - k) + V(*col) * k
def cerca(v, c, r0, r1): return ss(r0, r1, np.linalg.norm(v - V(*c), axis=1))
def rot(p, a, c=(0, 0, 0)):          # gira en x alrededor de c
    q = p - V(*c); s, k = np.sin(a), np.cos(a); return np.stack([q[..., 0], q[..., 1]*k + q[..., 2]*s, -q[..., 1]*s + q[..., 2]*k], -1) + V(*c)

def dos(f, lo, hi, yc, h1, n1, h2, n2):
    """Cuerpo por debajo de yc y cabeza por encima, cada uno con su detalle"""
    a = malla(lambda p: np.maximum(f(p), p[..., 1] - yc - .012), lo, (hi[0], yc + .05, hi[2]), h1, n1)
    b = malla(lambda p: np.maximum(f(p), yc - p[..., 1]), (max(lo[0], -.27), yc - .03, max(lo[2], -.20)), (min(hi[0], .27), hi[1], min(hi[2], .42)), h2, n2)
    v = np.concatenate([a[0], b[0]]); n = np.concatenate([a[1], b[1]]); t = np.concatenate([a[2], b[2] + len(a[0])]); return v, n, t

# ------------------------------------------------------------ cerdo (mira a +z, suelo en y = 0; 1,35 m de largo)
def cerdo_cuerpo(p):
    d = elip(p, (0, .50, -.06), (.265, .275, .50)); d = u(d, elip(p, (0, .53, -.36), (.255, .275, .27)), .09)          # jamones
    d = u(d, elip(p, (0, .54, .27), (.24, .255, .26)), .09); d = u(d, elip(p, (0, .40, -.05), (.235, .19, .38)), .08)          # lomo y panza
    for s in (-1, 1):
        d = u(d, elip(p, (s*.15, .40, -.42), (.115, .20, .15)), .06); d = u(d, elip(p, (s*.145, .40, .30), (.105, .19, .125)), .06)
        d = u(d, capas(p, [(s*.155, .34, -.45, .085), (s*.16, .19, -.49, .052), (s*.16, .07, -.465, .046)], .04), .04)
        d = u(d, capas(p, [(s*.15, .33, .31, .080), (s*.155, .18, .32, .052), (s*.155, .07, .325, .047)], .04), .04)
        for z in (-.455, .335):
            for q in (-1, 1): d = u(d, caps(p, (s*.157 + q*.020, .055, z), (s*.157 + q*.021, .018, z + .035), .024, .020), .008)          # pezuñas
    n = 26; ant = None                                                                          # rabo de sacacorchos
    for i in range(n):
        t = i / (n - 1); a = t * TAU * 1.9; r = .050 * min(1, t*4); q = (np.cos(a)*r, .67 + np.sin(a)*r + .02*t, -.615 - .15*t)
        if ant is not None: d = u(d, caps(p, ant, q, .020 - .008*t, .020 - .008*t), .006)
        ant = q
    return d
def cerdo_cabeza(p):          # cero en la nuca; la cabeza sale hacia +z
    d = elip(p, (0, .01, .06), (.175, .185, .19)); d = u(d, elip(p, (0, -.045, .15), (.135, .125, .14)), .06)
    d = u(d, caps(p, (0, -.045, .20), (0, -.055, .325), .098, .078), .05)                       # morro
    disco = np.maximum(np.hypot(p[..., 0] / 1.08, p[..., 1] + .052) - .083, np.abs(p[..., 2] - .352) - .022); d = u(d, disco, .018)
    for s in (-1, 1):
        d = res(d, elip(p, (s*.031, -.048, .385), (.017, .025, .026)), .008)                     # agujeros
        d = u(d, elip(p, (s*.115, -.075, .12), (.075, .080, .085)), .04)                         # papos
        d = res(d, elip(p, (s*.082, .058, .208), (.026, .021, .022)), .012); d = u(d, elip(p, (s*.078, .056, .185), (.021, .020, .018)), .003)
        d = u(d, elip(p, (s*.082, .083, .192), (.034, .010, .018)), .010)                        # párpado
        # orejas caídas hacia delante
        q = p - V(s*.115, .135, .02); q = np.stack([q[..., 0]*s*.85 - q[..., 1]*.5, q[..., 0]*s*.5 + q[..., 1]*.85, q[..., 2]], -1); q = rot(q, -.55)
        o = np.maximum(elip(q, (.0, .075, .0), (.075, .125, .024)), -elip(q, (.0, .080, .026), (.050, .095, .022))); d = u(d, o, .018)
    d = res(d, elip(p, (0, -.122, .285), (.075, .010, .075)), .010)                              # boca
    d = u(d, elip(p, (0, -.145, .235), (.062, .035, .085)), .02)
    return d
ROSA = V(.95, .73, .69)
def pinta_cerdo(v, que):
    c = np.tile(ROSA, (len(v), 1)) * (1 + .05*ruido(v, 9)[:, None] + .04*ruido(v, 27, 2)[:, None]); x, y, z = v.T; g = np.full(len(v), .22)
    if que == 'cuerpo':
        c = pon(c, ss(.40, .22, y)*.5, (.80, .45, .42)); c = pon(c, ss(.62, .80, y)*.35, (.98, .78, .72)); b = ss(.30, .05, y + .06*ruido(v, 13)); c = pon(c, b*.85, (.40, .28, .19))
        c = pon(c, (ruido(v, 6, 4) > .45) & (y < .55), (.55, .38, .28)); c = pon(c, y < .052, (.22, .17, .15)); g = np.where(y < .052, .6, g)
    else:
        c = pon(c, ss(.325, .345, z)*.75, (.90, .47, .47)); c = pon(c, (np.hypot((np.abs(x) - .031)/.017, (y + .048)/.025) < 1.0) & (z > .345), (.30, .10, .11))
        for s in (-1, 1):
            q = np.linalg.norm((v - V(s*.080, .056, .199))/V(1, 1, 1), axis=1); c = pon(c, q < .0175, (.03, .02, .02)); g = np.where(q < .0175, 1.0, g); c = pon(c, np.linalg.norm(v - V(s*.074, .063, .2045), axis=1) < .006, (1, 1, 1))
        c = pon(c, ss(.12, .17, y)*ss(-.02, .03, z)*.6, (.85, .42, .42)); c = pon(c, np.exp(-((np.abs(x) - .12)**2 + (y + .06)**2 + (z - .17)**2)/.05**2)*.45, (.92, .40, .40)); c = pon(c, (np.abs(y + .122) < .011) & (z > .22) & (z < .345), (.45, .16, .16))
    return c, g

# ------------------------------------------------------------ luchador de sumo (1,85 m y 250 kg; cada pieza con el cero en su articulación)
def su_torso(p):          # cero en la cintura (0,92 del suelo)
    d = elip(p, (0, .13, .10), (.44, .30, .38))                                                   # la barriga
    d = u(d, elip(p, (0, .02, .02), (.42, .22, .33)), .10); d = u(d, elip(p, (0, .40, -.02), (.37, .24, .25)), .12)
    for s in (-1, 1):
        d = u(d, elip(p, (s*.165, .37, .185), (.165, .125, .115)), .045)                          # pechos caídos
        d = u(d, elip(p, (s*.33, .12, .0), (.14, .16, .20)), .08); d = u(d, elip(p, (s*.345, .53, -.03), (.145, .125, .145)), .07)          # michelines y hombros
        d = u(d, elip(p, (s*.17, .57, -.06), (.16, .095, .13)), .06)                              # trapecio
        d = u(d, elip(p, (s*.16, -.10, -.18), (.185, .175, .165)), .05)                           # culo
    d = res(d, elip(p, (0, .09, .492), (.017, .020, .03)), .018)                                  # ombligo
    d = u(d, elip(p, (0, .255, .20), (.33, .035, .23)), .05)
    return d
def su_faja(p):           # el mawashi: faja ancha, tira de delante, nudo atrás
    f = np.maximum(np.maximum(elip(p, (0, .02, .055), (.462, .40, .405)), -elip(p, (0, .02, .055), (.40, .37, .34))), np.abs(p[..., 1] + .070 + .13*np.clip(p[..., 2], -.3, .45)) - .092)
    d = f - .012; d = np.minimum(d, caja(rot(p, .40, (0, -.20, .30)), (0, -.27, .30), (.10, .15, .030), .02)); d = np.minimum(d, caja(p, (0, -.10, -.36), (.075, .15, .06), .03)); d = np.minimum(d, caja(p, (0, .045, -.385), (.14, .045, .05), .03))
    for k in (-1, 0, 1): d = np.minimum(d, caps(p, (k*.11, -.17, .44), (k*.13, -.40, .40), .012, .012))
    return d
def su_cabeza(p):         # cero en la base del cuello
    d = caps(p, (0, -.06, -.02), (0, .08, .0), .150, .130); d = u(d, elip(p, (0, .185, .010), (.114, .125, .125)), .04)
    d = u(d, elip(p, (0, .115, .055), (.118, .080, .090)), .04); d = u(d, elip(p, (0, .045, .07), (.125, .065, .075)), .035)          # carrillos y papada
    for s in (-1, 1):
        d = u(d, elip(p, (s*.072, .118, .090), (.052, .055, .045)), .025)
        d = res(d, elip(p, (s*.040, .178, .137), (.026, .010, .014)), .008); d = u(d, elip(p, (s*.040, .177, .117), (.018, .010, .012)), .002)          # ojos achinados de apretar
        d = u(d, elip(p, (s*.040, .190, .128), (.027, .007, .010)), .005); d = u(d, caps(p, (s*.018, .204, .137), (s*.064, .222, .118), .008, .006), .006)          # cejas enfadadas
        d = u(d, elip(p, (s*.118, .165, .0), (.013, .036, .024)), .008)
    d = u(d, elip(p, (0, .160, .142), (.013, .028, .018)), .009); d = u(d, elip(p, (0, .142, .150), (.028, .017, .017)), .008)
    d = u(d, elip(p, (0, .100, .138), (.034, .012, .014)), .006); d = res(d, elip(p, (0, .099, .152), (.028, .0045, .012)), .003)
    return d
def su_pelo(p):
    d = np.maximum(elip(p, (0, .200, -.010), (.128, .132, .142)), -(p[..., 1] - .142 - .62*np.clip(p[..., 2] + .02, -.03, .2) + .35*np.clip(np.abs(p[..., 0]) - .07, 0, .1)))
    d = u(d, elip(p, (0, .165, -.115), (.085, .065, .050)), .02); return u(d, capas(p, [(0, .27, -.125, .036), (0, .335, -.085, .027), (0, .350, .0, .030), (0, .338, .062, .036)], .015), .012)
def su_brazo(p): return u(capas(p, [(0, 0, 0, .125), (0, -.12, -.005, .115), (0, -.29, 0, .082)], .05), elip(p, (0, -.13, -.055), (.095, .13, .075)), .04)
def su_ante(p):
    d = capas(p, [(0, 0, 0, .084), (0, -.10, .005, .080), (0, -.24, 0, .054)], .04); d = u(d, elip(p, (0, -.315, .006), (.052, .062, .032)), .02)
    for k in range(4): d = u(d, caps(p, (-.036 + .024*k, -.345, .008), (-.040 + .027*k, -.405, .022), .015, .0125), .006)
    return u(d, caps(p, (.045, -.29, .015), (.068, -.345, .035), .017, .014), .01)
def su_muslo(p): return u(capas(p, [(0, .02, 0, .205), (0, -.18, .01, .170), (0, -.40, .01, .108)], .07), elip(p, (0, -.10, -.06), (.175, .22, .16)), .06)
def su_pierna(p):
    d = capas(p, [(0, 0, .0, .110), (0, -.14, -.018, .108), (0, -.35, 0, .062)], .04); d = u(d, elip(p, (0, -.13, -.055), (.090, .13, .07)), .04)
    d = u(d, elip(p, (0, -.405, .055), (.062, .045, .135)), .03)
    for k in range(5): d = u(d, elip(p, (-.045 + .0225*k, -.425, .185 - .010*abs(k - 1)), (.0135 if k else .019, .017, .026)), .006)
    return np.maximum(d, -(p[..., 1] + .452))
PIEL_S = V(.93, .75, .62)
def pinta_su(v, que):
    c = np.tile(PIEL_S, (len(v), 1)) * (1 + .035*ruido(v, 11)[:, None]); x, y, z = v.T; g = np.full(len(v), .18); N = V(.06, .05, .055)
    if que == 'torso':
        c = pon(c, np.exp(-((np.abs(x) - .165)**2 + (y - .345)**2)/.032**2)*(z > .2)*.9, (.66, .36, .30)); c = pon(c, ss(.27, .24, y)*ss(.20, .24, y)*ss(.1, .3, z)*.45, (.70, .44, .32)); c = pon(c, np.exp(-(x**2 + (y - .09)**2)/.022**2)*(z > .4)*.8, (.50, .28, .20))
        for s in (-1, 1): c = pon(c, np.exp(-((x - s*.34)**2/.10**2 + (y - .5)**2/.10**2))*.25, (.95, .55, .45))
    elif que == 'cabeza':
        for s in (-1, 1):
            c = pon(c, np.exp(-((x - s*.078)**2 + (y - .125)**2)/.030**2)*(z > .05)*.55, (.93, .42, .36))
        c = pon(c, np.exp(-(x**2/.030**2 + (y - .100)**2/.009**2))*(z > .12)*.8, (.74, .33, .30))
    elif que == 'faja': c = np.tile(V(1, 1, 1), (len(v), 1)); g[:] = .1
    elif que == 'pelo': c = np.tile(N, (len(v), 1)); g[:] = .55; c = pon(c, (np.abs(z + .105) < .014) & (y > .25), (.95, .95, .95))
    elif que == 'ante': c = pon(c, ss(-.24, -.36, y)*.22, (.95, .55, .45))
    return c, g

# ------------------------------------------------------------ la Virgen del paso (peana en y = 0, mira a +z; 1,95 m con el manto que cae por detrás)
def vi_manto_r(p):          # manto: campana abierta por delante que cae y se alarga por detrás
    y = np.clip(p[..., 1], 0, 1.75); t = 1 - y/1.75; a = np.arctan2(p[..., 0], p[..., 2]); atras = ss(.2, 1.0, (1 - np.cos(a))/2)
    r = .115 + .30*t**.75 + .16*t**2 + atras*(.10*t + .62*np.clip(t - .25, 0, 1)**1.35); r = r + .018*np.sin(a*11 + 2*t)*ss(.12, .6, t)*(.5 + .5*atras)
    return np.hypot(p[..., 0], p[..., 2] + .02) - r
def vi_cuerpo(p):
    # saya de campana, talle y pechera
    y = p[..., 1]; t = np.clip(1 - y/1.12, 0, 1); a = np.arctan2(p[..., 0], p[..., 2])
    saya = np.hypot(p[..., 0], p[..., 2]*1.12) - (.118 + .30*t**.8 + .008*np.sin(a*16)*t); saya = np.maximum(saya*.8, np.maximum(y - 1.14, -y))
    d = u(saya, elip(p, (0, 1.24, .005), (.150, .185, .115)), .05); d = u(d, caps(p, (0, 1.36, .0), (0, 1.50, .015), .062, .050), .03)
    for s in (-1, 1):
        d = u(d, elip(p, (s*.135, 1.345, -.01), (.070, .065, .070)), .04); d = u(d, capas(p, [(s*.175, 1.31, .0, .062), (s*.205, 1.12, .075, .066), (s*.105, 1.12, .235, .058)], .03), .03)          # mangas
        d = u(d, capas(p, [(s*.105, 1.12, .235, .040), (s*.075, 1.135, .285, .024)], .01), .008)          # bocamangas
    # cabeza inclinada
    q = rot(p, .16, (0, 1.50, .01)); d = u(d, elip(q, (0, 1.605, .018), (.070, .093, .082)), .025); d = u(d, elip(q, (0, 1.555, .050), (.050, .045, .048)), .025); d = u(d, elip(q, (0, 1.520, .066), (.022, .016, .020)), .014)
    for s in (-1, 1):
        d = res(d, elip(q, (s*.027, 1.603, .102), (.018, .011, .014)), .010); d = u(d, elip(q, (s*.027, 1.602, .084), (.0135, .0095, .011)), .002); d = u(d, elip(q, (s*.027, 1.610, .090), (.016, .0045, .009)), .004); d = u(d, elip(q, (s*.036, 1.570, .072), (.022, .022, .020)), .018)
    d = u(d, capas(q, [(0, 1.612, .098, .0065), (0, 1.580, .114, .0095)], .006), .007); d = u(d, elip(q, (0, 1.552, .100), (.0175, .0075, .010)), .005)
    d = u(d, elip(p, (0, 1.150, .30), (.052, .030, .035)), .012)                                 # manos juntas
    for s in (-1, 1):
        for k in range(4): d = u(d, caps(p, (s*(.035 - .006*k), 1.150 + .012*k, .315), (-s*.015, 1.158 + .013*k, .345), .0095, .008), .005)
    pa = np.maximum(np.abs(p[..., 0] + .02 + .02*np.sin(p[..., 1]*30)) - .045 - .10*np.clip(1.13 - p[..., 1], 0, .3), np.maximum(np.abs(p[..., 2] - .345 - .015*np.sin(p[..., 0]*70)) - .007, np.maximum(p[..., 1] - 1.14, .90 - p[..., 1]))); d = np.minimum(d, pa*.8)          # pañuelo
    return d
def vi_manto(p):
    r = vi_manto_r(p); a = np.arctan2(p[..., 0], p[..., 2]); y = p[..., 1]; t = 1 - np.clip(y, 0, 1.75)/1.75
    cas = np.maximum(np.abs(r + .012)*.62 - .012, np.maximum(y - 1.60, .012 - y)); abre = (.62 + .30*t) - np.abs(a); cas = np.maximum(cas, abre*np.hypot(p[..., 0], p[..., 2])*.8)
    q = rot(p, .16, (0, 1.50, .01)); cap = np.maximum(np.abs(elip(q, (0, 1.605, -.004), (.094, .118, .102))) - .010, np.maximum((q[..., 2] - .055 - .10*(1.66 - q[..., 1])*0), 1.47 - q[..., 1])); hom = np.maximum(np.abs(elip(p, (0, 1.37, -.035), (.205, .165, .150))) - .010, np.maximum(p[..., 2] - .035, 1.30 - p[..., 1]))
    return u(u(cas, cap, .03), hom, .04)
def oro_bordado(v, a, t):          # hojarasca: ondas que se enroscan
    w = np.sin(a*9 + 3.2*np.sin(t*17)) * np.sin(t*23 + 2.6*np.sin(a*8)); return np.abs(w) < .20
def pinta_vi(v, que):
    x, y, z = v.T; a = np.arctan2(x, z); OR = (.93, .70, .26); g = np.zeros(len(v)); P_ = V(.93, .74, .64)
    if que == 'manto':
        c = np.tile(V(.075, .16, .13), (len(v), 1)) * (1 + .15*ruido(v, 8)[:, None]); r = vi_manto_r(v); fuera = r > -.014; t = 1 - np.clip(y, 0, 1.75)/1.75
        abre = np.abs(a) - (.62 + .30*t); o = fuera & ((y < .085) | (abre*np.hypot(x, z) < .045) & (y < 1.5)); b = fuera & (y < .62) & (y > .11) & oro_bordado(v, a, t*1.6); s_ = fuera & (y > .62) & (y < 1.5) & (np.hypot(((a*7) % 1 - .5)*.5, ((y*8 + np.floor(a*7)*.5) % 1 - .5)*.5) < .075)
        c = pon(c, o | b | s_, OR); g = np.where(o | b | s_, .9, .12); c = pon(c, ~fuera & (y < 1.45), (.86, .84, .78)); g = np.where(~fuera, .1, g)
        q = rot(v, .16, (0, 1.50, .01)); bo = (np.abs(q[:, 2] - .055) < .014) & (y > 1.48); c = pon(c, bo, OR); g = np.where(bo, .9, g)
    else:
        c = np.tile(V(.93, .90, .82), (len(v), 1)); t = 1 - y/1.12; s_ = (y < 1.02) & oro_bordado(v, a*.8, t*1.3) & (np.abs(x) < .33); c = pon(c, s_ | (y < .05), OR); g = np.where(s_ | (y < .05), .9, 0.05)
        c = pon(c, (np.abs(y - 1.125) < .022) & (np.hypot(x, z) < .16), (.55, .08, .12)); en = (y > 1.17) & (y < 1.46) & (np.abs(x) < .13) & (np.abs(np.sin(x*150)*np.sin(y*150)) < .25); c = pon(c, en, (.80, .74, .60))
        q = rot(v, .16, (0, 1.50, .01)); cara = (q[:, 1] > 1.475) & (q[:, 2] > -.02); c = pon(c, cara, P_); g = np.where(cara, .25, g)
        ma = np.linalg.norm((v - V(0, 1.155, .315))/V(1.2, 1, 1), axis=1) < .062; ma &= z > .275; c = pon(c, ma, P_)
        for s in (-1, 1):
            e = np.hypot((q[:, 0] - s*.027)/.0135, (q[:, 1] - 1.602)/.0085); de = q[:, 2] > .075; c = pon(c, (e < 1) & de, (.95, .93, .90)); c = pon(c, (np.hypot(q[:, 0] - s*.027, q[:, 1] - 1.600) < .0066) & de, (.14, .08, .05))
            ce = np.abs(q[:, 1] - 1.628 + .45*np.abs(np.abs(q[:, 0]) - .022)) < .0035; c = pon(c, ce & (np.abs(q[:, 0] - s*.029) < .019) & de, (.24, .15, .10)); c = pon(c, np.exp(-((q[:, 0] - s*.037)**2 + (q[:, 1] - 1.571)**2)/.014**2)*de*.55, (.88, .45, .40))
            for (lx, ly) in ((.030, 1.585), (.036, 1.565)): b_ = np.linalg.norm(np.stack([q[:, 0] - s*lx, (q[:, 1] - ly)*.6], -1), axis=1) < .0036; c = pon(c, b_ & de, (.97, .99, 1.0)); g = np.where(b_ & de, 1.0, g)          # lágrimas
        c = pon(c, np.exp(-(q[:, 0]**2/.015**2 + (q[:, 1] - 1.552)**2/.0058**2))*(q[:, 2] > .085)*.9, (.74, .25, .24))
        c = pon(c, (z > .325) & (y < 1.135) & (y > .88) & (np.abs(x + .02) < .12), (.98, .97, .94))
    return c, g

# ------------------------------------------------------------ nazareno (2,2 m con el capirote; suelo en 0) y pierna de costalero (rodilla → alpargata)
def naz(p):
    y = p[..., 1]; t = np.clip(1 - y/1.42, 0, 1); a = np.arctan2(p[..., 0], p[..., 2])
    d = np.maximum((np.hypot(p[..., 0], p[..., 2]*1.2) - (.15 + .135*t**1.1 + .012*np.sin(a*9)*t))*.85, np.maximum(y - 1.40, .02 - y)); d = u(d, elip(p, (0, 1.36, 0), (.205, .10, .125)), .06)
    d = u(d, capas(p, [(-.20, 1.33, .0, .062), (-.25, 1.10, .06, .064), (-.13, 1.06, .20, .055)], .03), .03); d = u(d, elip(p, (-.105, 1.07, .235), (.036, .040, .040)), .01); d = u(d, capas(p, [(.20, 1.33, .0, .062), (.25, 1.08, .0, .062), (.17, .98, .15, .052)], .03), .03); d = u(d, elip(p, (.145, .98, .185), (.034, .036, .038)), .01)
    d = u(d, np.maximum(np.abs(np.hypot(p[..., 0], p[..., 2]*1.2) - .212) - .012, np.abs(y - .985) - .045), .006); d = u(d, capas(p, [(.06, .97, .185, .017), (.075, .62, .225, .015), (.07, .40, .255, .022)], .01), .006)
    return d
def naz_ca(p):
    y = p[..., 1]; a = np.arctan2(p[..., 0], p[..., 2])
    d = np.maximum((np.hypot(p[..., 0], p[..., 2] - .01) - (.128 - .124*np.clip((y - 1.56)/.88, 0, 1)))*.9, np.maximum(y - 2.44, 1.50 - y))
    an = np.maximum(np.hypot(p[..., 0]*.92, p[..., 2] - .01) - (.136 + .20*np.clip(1.56 - y, 0, .6)), np.maximum(y - 1.57, 1.10 - y - .14*(1 - np.cos(a))*1.0)); return u(d, an*.85, .02)
def pinta_naz(v, que=''):
    if que == 'ca': return np.tile(V(1, 1, 1), (len(v), 1)), np.full(len(v), .1)
    x, y, z = v.T; c = np.tile(V(.97, .95, .90), (len(v), 1)); g = np.zeros(len(v)); r = np.hypot(x, z*1.2)
    c = pon(c, ((np.abs(y - .985) < .055) & (r > .202) & (r < .24)) | ((np.hypot(x - .068, (y - .68)*.05) < .03) & (z > .17) & (y < .98) & (y > .36)), (.86, .70, .38)); c = pon(c, (np.linalg.norm(v - V(-.105, 1.07, .235), axis=1) < .05) | (np.linalg.norm(v - V(.145, .98, .185), axis=1) < .05), (1, 1, 1))
    return c, g
def cost(p):
    d = capas(p, [(0, .02, 0, .078), (0, -.14, -.012, .072), (0, -.36, 0, .052)], .03); d = u(d, elip(p, (0, -.405, .045), (.048, .040, .125)), .02); return np.maximum(d, -(p[..., 1] + .442))
def pinta_cost(v):
    x, y, z = v.T; c = np.tile(V(.95, .95, .93), (len(v), 1)); c = pon(c, (y > -.36) & (y < -.33), (.90, .70, .58)); c = pon(c, y < -.425, (.72, .58, .36)); return c, np.zeros(len(v))

P = {
 'cerdo_cuerpo': (cerdo_cuerpo, (-.40, -.02, -.90), (.40, .90, .62), .0165, 1100, lambda v: pinta_cerdo(v, 'cuerpo')),
 'cerdo_cabeza': (cerdo_cabeza, (-.32, -.24, -.18), (.32, .36, .42), .0095, 760, lambda v: pinta_cerdo(v, 'cabeza')),
 'cerdo_lejos': (cerdo_cuerpo, (-.40, -.02, -.90), (.40, .90, .62), .0220, 420, lambda v: pinta_cerdo(v, 'cuerpo')),
 'cerdo_morro': (cerdo_cabeza, (-.32, -.24, -.18), (.32, .36, .42), .0150, 220, lambda v: pinta_cerdo(v, 'cabeza')),
 'sumo_torso': (su_torso, (-.62, -.50, -.52), (.62, .76, .60), .0175, 2600, lambda v: pinta_su(v, 'torso')),
 'sumo_cabeza': (su_cabeza, (-.20, -.20, -.22), (.20, .34, .22), .0075, 1700, lambda v: pinta_su(v, 'cabeza')),
 'sumo_faja': (su_faja, (-.54, -.54, -.50), (.54, .14, .56), .0165, 1100, lambda v: pinta_su(v, 'faja')),
 'sumo_pelo': (su_pelo, (-.18, .02, -.22), (.18, .42, .20), .0095, 520, lambda v: pinta_su(v, 'pelo')),
 'sumo_brazo': (su_brazo, (-.18, -.42, -.20), (.18, .16, .16), .0135, 260, lambda v: pinta_su(v, 'brazo')),
 'sumo_ante': (su_ante, (-.14, -.46, -.12), (.14, .12, .12), .0085, 420, lambda v: pinta_su(v, 'ante')),
 'sumo_muslo': (su_muslo, (-.26, -.56, -.28), (.26, .26, .26), .0185, 320, lambda v: pinta_su(v, 'muslo')),
 'sumo_pierna': (su_pierna, (-.16, -.48, -.18), (.16, .14, .26), .0105, 460, lambda v: pinta_su(v, 'pierna')),
 'virgen': (vi_cuerpo, (-.50, -.02, -.46), (.50, 1.78, .46), (1.455, .0095, 1900, .0045, 2100), 0, lambda v: pinta_vi(v, 'cuerpo')),
 'virgen_manto': (vi_manto, (-.90, -.02, -1.45), (.90, 1.80, .62), .0150, 2600, lambda v: pinta_vi(v, 'manto')),
 'nazareno': (naz, (-.36, -.02, -.32), (.36, 1.54, .34), .0140, 620, pinta_naz),
 'capirote': (naz_ca, (-.32, 1.04, -.32), (.32, 2.50, .34), .0140, 260, lambda v: pinta_naz(v, 'ca')),
 'costalero': (cost, (-.12, -.47, -.14), (.12, .14, .20), .0105, 100, pinta_cost),
}
solo = sys.argv[1:]
out = {}
for k, (f, lo, hi, h, n, pin) in P.items():
    if solo and not any(k.startswith(s) for s in solo): continue
    v, nn, t = malla(f, lo, hi, h, n) if not isinstance(h, tuple) else dos(f, lo, hi, *h); c, g = pin(v); print(k, len(v), len(t))
    out[k] = dict(v=np.round(v, 4).ravel().tolist(), n=np.round(nn, 3).ravel().tolist(), c=np.round(np.clip(c, 0, 1), 3).ravel().tolist(), g=np.round(g, 2).tolist(), t=t.ravel().tolist())
json.dump(out, open('/tmp/figuras.json', 'w'))
