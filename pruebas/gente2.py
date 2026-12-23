# Más gente: el papa inventado, los mapaches del coche viejo y los viajeros de los vagones. Igual que gente.py:
# python3 pruebas/gente2.py [prefijo…]  →  /tmp/figuras.json  →  godot --headless --path . --script res://pruebas/figuras.gd
import sys
DIR2 = __file__.rsplit('/', 1)[0]
_a = sys.argv[1:]
exec(open(DIR2 + '/gente.py').read().split("P = {\n")[0])

# ------------------------------------------------------------ papa (cero en la cintura, mira a +z; brazos aparte). Barba blanca, no se parece a ninguno de verdad
def p_busto(p):
    d = elip(p, (0, .02, .01), (.20, .20, .165)); d = u(d, elip(p, (0, .10, .055), (.175, .15, .140)), .06); d = u(d, elip(p, (0, .30, -.005), (.195, .20, .13)), .09)
    d = u(d, capas(p, [(0, -.10, 0, .19), (0, -.34, 0, .215)], .05), .08)          # sotana
    for s in (-1, 1): d = u(d, elip(p, (s*.185, .40, -.01), (.080, .068, .080)), .05)
    # esclavina: capa corta con vuelo
    e = u(elip(p, (0, .37, -.005), (.262, .150, .172)), elip(p, (0, .29, .0), (.285, .10, .185)), .05); e = np.maximum(e, .235 + .03*np.cos(np.arctan2(p[..., 0], p[..., 2])*2) - p[..., 1])
    e = np.maximum(e, -elip(p, (0, .20, 0), (.262, .20, .162))); d = np.minimum(d, u(e, elip(p, (0, .42, -.005), (.15, .09, .11)), .04))
    d = u(d, caps(p, (0, .44, -.01), (0, .53, .01), .068, .060), .03)
    d = np.minimum(d, np.maximum(np.abs(p[..., 1] + .045 + .05*p[..., 2]) - .042, elip(p, (0, .0, .012), (.215, .30, .182))))          # fajín
    q = p - V(0, .462, .012); d = np.minimum(d, cabeza_b(q, .010, 1.15))
    for s in (-1, 1): d = u(d, elip(q, (s*.050, .143, .074), (.030, .028, .028)), .02)          # mofletes
    # barba corta y tupida, y bigote
    b = elip(q, (0, .070, .062), (.066, .066, .054)); b = u(b, elip(q, (0, .035, .070), (.046, .055, .042)), .03)
    for s in (-1, 1): b = u(b, capas(q, [(s*.070, .150, .010, .016), (s*.066, .105, .036, .024), (s*.030, .066, .072, .030)], .02), .02)
    b = b + .0022*np.sin(q[..., 0]*170 + np.sin(q[..., 1]*60)*2)*np.sin(q[..., 1]*70); b = np.maximum(b, -elip(q, (0, .1135, .118), (.028, .0105, .03))); d = np.minimum(d, b)
    for s in (-1, 1): d = u(d, capas(q, [(s*.004, .130, .116, .010), (s*.026, .126, .108, .0105), (s*.044, .112, .090, .006)], .008), .003)
    for s in (-1, 1): d = u(d, elip(q, (s*.033, .2095, .100), (.027, .010, .013)), .006)
    for s in (-1, 1): d = u(d, elip(q, (s*.074, .190, -.030), (.020, .055, .055)), .012)          # pelo a los lados
    d = u(d, elip(q, (0, .180, -.070), (.066, .070, .040)), .02)
    k = np.maximum(elip(q, (0, .226, -.012), (.086, .098, .104)), .262 + .10*q[..., 2]*-1 - q[..., 1]); d = np.minimum(d, k); d = u(d, elip(q, (0, .326, -.010), (.008, .010, .008)), .004)      # solideo
    c = np.maximum(np.abs(np.hypot(p[..., 0], (p[..., 2] - .004)*1.03) - .074) - .007, np.abs(p[..., 1] - .492 + .14*p[..., 2]) - .020); d = u(d, c, .006)                    # alzacuello
    return d
ORO = (.96, .76, .30)
def pinta_p(v):
    x, y, z = v.T; ax = np.abs(x); g = np.zeros(len(v)); B = V(.97, .965, .94); c = np.tile(B, (len(v), 1)) * (1 - .05*ss(.10, -.3, y))[:, None]
    c = pon(c, (ax < .006) & (z > .1) & (y < .24) & (y > -.36), (.80, .77, .70)); bt = (np.hypot(x, (y + .01) % .038 - .019) < .0075) & (z > .1) & (y < .23); c = pon(c, bt, (.93, .88, .74))
    fj = np.abs(y + .045 + .05*z) < .040; c = pon(c, fj & (np.hypot(x, z) > .15), (.93, .86, .66))
    ec = (y > .225) & (np.hypot(x / 1.45, z) > .10); c = pon(c, ec & (y < .272 + .03*np.cos(np.arctan2(x, z)*2)) & (y > .24), ORO)
    # cadena y cruz
    ca = (np.abs(y - .245 - 1.35*ax**1.15*.95) < .0055) & (z > .06) & (ax < .125) & (ax > .012); c = pon(c, ca, ORO); g[ca] = 1
    q = v - V(0, .462, .012); cab = (np.hypot(x, q[:, 2] - .03) < .135) & (y > .512 - .14*z); piel = PIEL * V(1.0, .97, .96)
    CAN = (.95, .945, .93); c2 = cara_b(np.tile(piel, (len(v), 1)), q, (.93, .92, .90), (.30, .22, .14), (.78, .42, .38), .5); c = np.where(cab[:, None], c2, c)
    be = lambda d, m: d < m
    bar = (q[:, 1] < .125) & (q[:, 2] > -.005) & ((q[:, 1] < .098 + .55*np.maximum(0, ax - .036)) | (ax > .054)) & (q[:, 1] > -.03) & (np.hypot(x, q[:, 2]) > .062) & (y > .478); boca = (np.hypot(x / .027, (q[:, 1] - .1135) / .0095) < 1) & (q[:, 2] > .085)
    big = (q[:, 2] > .088) & (np.abs(q[:, 1] - .127 + .30*np.maximum(0, ax - .018)) < .0125) & (ax < .05); pat = (ax > .058) & (q[:, 1] < .165) & (q[:, 1] > .09) & (q[:, 2] > -.01) & (q[:, 2] < .055)
    c = pon(c, (bar & ~boca) | big | pat, CAN); heb = .93 + .07*np.sin(q[:, 0]*210 + np.sin(q[:, 1]*80)*2); m = (bar & ~boca) | big | pat; c[m] *= heb[m][:, None]
    c = pon(c, boca, (.80, .42, .38)); c = pon(c, boca & (np.abs(q[:, 1] - .1135) < .0026), (.35, .12, .12))
    ore = (ax > .078) & (np.abs(q[:, 1] - .168) < .033) & (np.abs(q[:, 2] + .002) < .021)
    pe = (y > .56) & ((q[:, 2] < -.010) & (ax > .055) & ~ore | (q[:, 2] < -.055)); c = pon(c, pe, CAN)
    so = (q[:, 1] > .262 - .10*q[:, 2] - .002) & (np.hypot(x, q[:, 2]) < .12); c = pon(c, so, (.995, .99, .975)); c = pon(c, so & (q[:, 1] < .271 - .10*q[:, 2]), (.90, .87, .78))
    return c, g
def p_brazo(p): return capas(p, [(0, .01, 0, .078), (0, -.15, 0, .064), (0, -.29, 0, .056)], .03)
def p_ante(p):          # codo → mano abierta, la palma mira a +z
    d = capas(p, [(0, 0, 0, .056), (0, -.20, 0, .062)], .02); d = np.maximum(d, -.232 - p[..., 1]); d = np.maximum(d, -caps(p, (0, -.19, 0), (0, -.32, 0), .050, .054)); d = np.minimum(d, caps(p, (0, -.12, 0), (0, -.265, 0), .034, .027))
    m = elip(p, (0, -.312, .0), (.040, .048, .017))
    for k, (x0, l) in enumerate(((-.030, .062), (-.010, .076), (.010, .072), (.029, .056))): m = u(m, caps(p, (x0*.95, -.345, .002), (x0*1.35, -.352 - l, .008), .0112, .0088), .006)
    m = u(m, capas(p, [(.028, -.285, .004, .013), (.054, -.318, .014, .0115), (.062, -.348, .020, .009)], .01), .010); return u(d, m, .012)
def pinta_pb(v, que):
    x, y, z = v.T; g = np.zeros(len(v)); c = np.tile(V(.97, .965, .94), (len(v), 1))
    if que == 'ante':
        c = pon(c, (y < -.150) & (np.hypot(x, z) > .055) & (y > -.24) & (y < -.205), ORO); c = pon(c, (y < -.232) | ((np.hypot(x, z) < .046) & (y < -.15)), PIEL * V(1.0, .97, .96))
        an = (np.abs(y + .362) < .007) & (np.abs(x + .012) < .014); c = pon(c, an, ORO); g[an] = 1
    return c, g

# ------------------------------------------------------------ mapache asomado (cero en la cintura, mira a +z; los brazos van aparte)
def r_busto(p):
    d = elip(p, (0, .02, 0), (.155, .16, .135)); d = u(d, elip(p, (0, .17, .0), (.135, .15, .115)), .08)
    for s in (-1, 1): d = u(d, elip(p, (s*.125, .235, .0), (.055, .050, .055)), .04)
    q = p - V(0, .30, .03); d = u(d, caps(p, (0, .22, .0), (0, .32, .02), .080, .078), .04)
    h = elip(q, (0, .115, .0), (.150, .118, .122))
    for s in (-1, 1): h = u(h, elip(q, (s*.095, .075, .030), (.075, .062, .070)), .04)          # carrillos de pelo
    h = u(h, capas(q, [(0, .085, .085, .062), (0, .068, .165, .036), (0, .064, .200, .024)], .03), .035)
    h = u(h, elip(q, (0, .079, .222), (.022, .017, .016)), .006); h = u(h, elip(q, (0, .042, .145), (.030, .018, .045)), .015)
    for s in (-1, 1):
        o = elip(q, (s*.098, .222, -.010), (.048, .058, .024)); o = np.maximum(o, -elip(q, (s*.098, .222, .016), (.030, .040, .016))); h = u(h, o, .015)
        h = u(h, elip(q, (s*.052, .125, .100), (.024, .024, .020)), .004)          # ojos
        h = u(h, capas(q, [(s*.026, .150, .112, .010), (s*.082, .162, .088, .008)], .01), .008)          # cejas de malo
    h = h + .0028*np.sin(q[..., 0]*140)*np.sin(q[..., 1]*120 + q[..., 2]*60)*ss(.12, .05, q[..., 2])
    return u(d, h, .02)
GR, GRO, CLA, NEG = (.70, .67, .64), (.50, .48, .47), (.93, .91, .87), (.09, .085, .09)
def pinta_r2(v, que):
    x, y, z = v.T; ax = np.abs(x); g = np.zeros(len(v)); pel = .92 + .16*np.sin(x*150 + y*60)*np.sin(y*170 + z*90); c = np.tile(V(*GR), (len(v), 1)) * pel[:, None]
    if que == 'busto':
        q = v - V(0, .30, .03); cab = q[:, 1] > .012
        ry = ((y + .02) % .100) < .050; ca = ~cab & (y < .315); c = pon(c, ca, (.95, .94, .91)); c = pon(c, ca & ry, (.10, .10, .13))          # camiseta de rayas
        pa = (y > .245) & (y < .325) & (np.hypot(x, z - .015) > .06) & (y > .272 - .3*np.maximum(0, z - .02)); c = pon(c, pa, (.78, .10, .10)); c = pon(c, pa & (((x*28) % 1 - .5)**2 + ((y*28) % 1 - .5)**2 < .05), (.98, .96, .92))      # pañuelo
        fr = cab & (q[:, 1] > .15) & (q[:, 2] > -.02); c = pon(c, fr & (ax < .03), GRO)
        bl = cab & (q[:, 2] > .055) & (np.abs(q[:, 1] - .162 - .10*ax) < .017) & (ax > .02) & (ax < .125); c = pon(c, bl, CLA)
        ho = cab & (q[:, 2] > .03) & (q[:, 1] < .098) & (ax < .125); c = pon(c, ho, CLA); c = pon(c, cab & (ax > .10) & (q[:, 1] < .10) & (q[:, 2] > -.03), CLA)
        an = cab & (q[:, 2] > .015) & (np.abs(q[:, 1] - .122 + .10*np.maximum(0, ax - .05)) < .032 - .06*np.maximum(0, .025 - ax)) & (ax < .150); c = pon(c, an, NEG)                      # antifaz
        c = pon(c, cab & (ax < .011) & (q[:, 2] > .10) & (q[:, 1] > .075), GRO)
        for s in (-1, 1):
            r = np.linalg.norm((v - (V(0, .30, .03) + V(s*.052, .125, .112))) / V(.0205, .0205, .014), axis=1); oj = r < 1.0; c = pon(c, oj, (.98, .97, .92)); g[oj] = .6
            r = np.hypot(x - s*.048, q[:, 1] - .122); c = pon(c, (r < .0115) & (q[:, 2] > .105) & (q[:, 2] < .14), (.05, .04, .04)); c = pon(c, (np.hypot(x - s*.045, q[:, 1] - .1265) < .0036) & (q[:, 2] > .105) & (q[:, 2] < .14), (1, 1, 1))
        na = cab & (q[:, 2] > .206); c = pon(c, na, (.06, .05, .055)); g[na] = .7
        c = pon(c, cab & (np.abs(q[:, 1] - .053) < .0032) & (q[:, 2] > .11) & (ax < .034), (.12, .08, .08))
        ow = cab & (q[:, 1] > .185) & (np.hypot((ax - .098) / .030, (q[:, 1] - .222) / .040) < 1) & (q[:, 2] > -.02); c = pon(c, ow, (.85, .70, .66)); bo = cab & (q[:, 1] > .24) & ~ow; c = pon(c, bo, CLA)
    elif que == 'brazo':
        c = pon(c, y > -.075, (.95, .94, .91)); c = pon(c, y < -.285, NEG)
    elif que == 'cola': c = pon(c, np.sin(z*46) > .25, NEG); c = pon(c, z < -.50, NEG)
    return c, g
def r_brazo(p):          # hombro → garra abierta (a lo largo de −y)
    d = capas(p, [(0, 0, 0, .046), (0, -.17, .012, .040), (0, -.33, .0, .030)], .02); d = u(d, elip(p, (0, -.365, .004), (.034, .034, .020)), .012)
    for k in range(4): a = (k - 1.5) * .36; d = u(d, capas(p, [(.020*(k-1.5), -.385, .004, .011), (.020*(k-1.5) + np.sin(a)*.045, -.385 - np.cos(a)*.052, .018, .007)], .006), .006)
    return u(d, caps(p, (.026, -.350, .006), (.058, -.372, .020), .010, .007), .006)
def r_cola(p): return capas(p, [(0, 0, 0, .040), (0, .03, -.18, .075), (0, .08, -.38, .078), (0, .14, -.54, .040), (0, .165, -.60, .010)], .05) + .004*np.sin(p[..., 2]*90)*np.sin(np.arctan2(p[..., 0], p[..., 1])*7)

# ------------------------------------------------------------ viajeros (cero en el asiento): hombros y cabeza, sencillos
def v_base(p, an=.19):
    d = elip(p, (0, .16, -.01), (an - .02, .24, .12)); d = u(d, elip(p, (0, .34, -.01), (an, .11, .105)), .06); d = u(d, caps(p, (0, .40, -.01), (0, .50, .01), .060, .054), .03)
    q = p - V(0, .43, .01); h = elip(q, (0, .185, .005), (.080, .108, .097)); h = u(h, elip(q, (0, .115, .035), (.058, .052, .060)), .03); h = u(h, elip(q, (0, .155, .108), (.014, .024, .016)), .012); return u(d, h, .012), q
def v_0(p):          # chistera
    d, q = v_base(p, .20); r = np.hypot(q[..., 0], q[..., 2]); d = np.minimum(d, np.maximum(np.abs(q[..., 1] - .245 - .25*r*r*3) - .008, r - .142)); d = np.minimum(d, np.maximum(np.abs(q[..., 1] - .335) - .095, r - .086 - .05*np.clip(q[..., 1] - .30, 0, 1))); return d
def v_1(p):          # sombrero de señora y moño
    d, q = v_base(p, .165); d = u(d, elip(q, (0, .20, -.085), (.060, .060, .050)), .02); r = np.hypot(q[..., 0], q[..., 2] - .01)
    d = np.minimum(d, np.maximum(np.abs(q[..., 1] - .250 + .06*np.cos(np.arctan2(q[..., 0], q[..., 2])*2)*r*2) - .010, r - .165)); d = u(d, np.maximum(elip(q, (0, .245, 0), (.090, .085, .095)), .24 - q[..., 1]), .01); return np.minimum(d, elip(q, (.075, .285, .045), (.035, .030, .035)))
def v_2(p):          # hombre de hoy
    d, q = v_base(p, .20); return np.minimum(d, np.maximum(elip(q, (0, .200, -.012), (.090, .112, .104)), np.maximum(.155 - q[..., 1], .215 + .0*q[..., 1] - q[..., 1] + .8*np.clip(-q[..., 2] - .02, -.1, 1)*-1)))
def v_3(p):          # melena
    d, q = v_base(p, .165); m = u(elip(q, (0, .195, -.018), (.098, .112, .108)), elip(q, (0, .08, -.055), (.105, .13, .060)), .05); return np.minimum(d, np.maximum(m, -elip(q, (0, .14, .085), (.062, .095, .060))))
def pinta_v(v, k):
    x, y, z = v.T; ax = np.abs(x); g = np.zeros(len(v)); TR = [(.34, .33, .40), (.70, .34, .42), (.20, .42, .62), (.90, .66, .22)][k]; c = np.tile(V(*TR), (len(v), 1)); q = v - V(0, .43, .01)
    if k in (0, 2): c = pon(c, (ax < .05*ss(.10, .38, y)) & (z > .05) & (y < .44), (.96, .95, .92)); 
    else: c = pon(c, (y > .36) & (np.hypot(x, z) < .10), (.96, .93, .86))
    cab = (q[:, 1] > .035) & (np.hypot(x, q[:, 2]) < .135); c = pon(c, cab, PIEL * [1, 1.02, .82, .92][k]); 
    PEL = [(.28, .18, .11), (.45, .27, .14), (.12, .09, .08), (.40, .22, .10)][k]; c = pon(c, cab & (q[:, 1] > .10) & (q[:, 2] < -.02) , PEL)
    if k == 0: so = (q[:, 1] > .232); c = pon(c, so, (.09, .09, .10)); c = pon(c, so & (np.abs(q[:, 1] - .272) < .016) & (np.hypot(x, q[:, 2]) < .1), (.62, .12, .14)); 
    if k == 1: so = (q[:, 1] > .225) & ~((np.hypot(x, q[:, 2]) < .07) & (q[:, 1] < .24)); c = pon(c, so, (.95, .90, .78)); 
    if k == 2: c = pon(c, (q[:, 1] > .245) | (q[:, 1] > .15) & (q[:, 2] < -.01), PEL)
    if k == 3: c = pon(c, (q[:, 1] > -.06) & ((q[:, 1] > .245) | (q[:, 2] < .025) & (q[:, 1] > .03) | (ax > .062) & (q[:, 1] > .02) | (q[:, 2] < -.05)), PEL)
    return c, g

P = {
 'papa_busto': (p_busto, (-.32, -.42, -.24), (.32, .82, .26), (.488, .0085, 2600, .0046, 3600), 0, pinta_p),
 'papa_brazo': (p_brazo, (-.1, -.37, -.1), (.1, .11, .1), .011, 200, lambda v: pinta_pb(v, 'brazo')),
 'papa_ante': (p_ante, (-.09, -.45, -.08), (.09, .07, .08), .0052, 900, lambda v: pinta_pb(v, 'ante')),
 'map_busto': (r_busto, (-.22, -.15, -.18), (.22, .60, .28), (.315, .0080, 900, .0055, 2100), 0, lambda v: pinta_r2(v, 'busto')),
 'map_brazo': (r_brazo, (-.09, -.46, -.07), (.09, .06, .07), .0056, 380, lambda v: pinta_r2(v, 'brazo')),
 'map_cola': (r_cola, (-.11, -.12, -.63), (.11, .24, .06), .009, 640, lambda v: pinta_r2(v, 'cola')),
 'pas_0': (v_0, (-.25, -.06, -.18), (.25, .90, .18), .010, 620, lambda v: pinta_v(v, 0)),
 'pas_1': (v_1, (-.22, -.06, -.19), (.22, .82, .21), .010, 620, lambda v: pinta_v(v, 1)),
 'pas_2': (v_2, (-.25, -.06, -.16), (.25, .78, .16), .010, 460, lambda v: pinta_v(v, 2)),
 'pas_3': (v_3, (-.22, -.06, -.18), (.22, .78, .16), .010, 520, lambda v: pinta_v(v, 3)),
}
solo = _a
out = {}
for k, (f, lo, hi, h, n, pin) in P.items():
    if solo and not any(k.startswith(s) for s in solo): continue
    v, nn, t = malla(f, lo, hi, h, n) if not isinstance(h, tuple) else dos(f, lo, hi, *h); c, g = pin(v); print(k, len(v), len(t))
    out[k] = dict(v=np.round(v, 4).ravel().tolist(), n=np.round(nn, 3).ravel().tolist(), c=np.round(np.clip(c, 0, 1), 3).ravel().tolist(), g=np.round(g, 2).tolist(), t=t.ravel().tolist())
json.dump(out, open('/tmp/figuras.json', 'w'))
