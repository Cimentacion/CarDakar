#!/usr/bin/env python3
"""16 vecinos, cada uno de frente y de espaldas (1024 × 1024, celdas de 128 × 256 a 112 px/m)."""
from monigote import *
bolsa=lambda p:u(caja(p,(-.27,.70,.06),(.075,.10,.035),.02),toro(p,(-.27,.86,.06),(0,0,1),.05,.008),.01); baston=lambda p:np.minimum(caps(p,(-.30,.02,.16),(-.28,.90,.12),.011),caps(p,(-.28,.90,.12),(-.24,.95,.10),.014))
pan=lambda p:np.minimum.reduce([caps(p,(.17,1.0,.14),(.30,1.50,.06),.030),caps(p,(.22,1.0,.12),(.38,1.44,.10),.030)]); cesta=lambda p:np.minimum(np.maximum(elip(p,(-.27,.72,.08),(.14,.10,.10)),p[...,1]-.76),toro(p,(-.27,.76,.08),(0,0,1),.12,.010)); fruta=lambda p:np.minimum.reduce([bola(p,(-.27+a,.775+b,.08+c),.042) for a,b,c in((0,.02,0),(.07,0,.03),(-.07,0,.02),(.03,.01,-.05))])
escoba=lambda p:caps(p,(.30,.02,.10),(.30,1.62,.06),.014); ramas=lambda p:caps(p,(.30,.06,.10),(.30,.34,.095),.085,.030); period=lambda p:caja(p,(0,1.13,.26),(.20,.13,.006),.005); gato=lambda p:np.minimum(u(elip(p,(-.24,.12,.22),(.07,.09,.11)),bola(p,(-.24,.25,.30),.055),.02),caps(p,(-.24,.12,.12),(-.24,.34,.04),.014)); globo=lambda p:elip(p,(.26,1.72,.06),(.13,.155,.13)); hilo=lambda p:caps(p,(.26,1.57,.06),(.27,.95,.07),.004); perro=lambda p:np.minimum.reduce([caps(p,(-.36,.30,-.02),(-.36,.32,.28),.075,.08),elip(p,(-.36,.44,.38),(.06,.065,.10)),*[caps(p,(-.36+a,.26,b),(-.36+a,.03,b),.024) for a in(-.045,.045) for b in(0,.27)],caps(p,(-.36,.34,-.08),(-.36,.48,-.16),.014)])
K=C
G=[dict(mujer=1,falda=K(118,132,92),faldon=.62,torso=K(244,226,150),peinado='melena',pelo=K(120,72,44),som='paja',csom=K(232,204,140),extra=[(cesta,K(176,130,80)),(fruta,K(206,76,56))]),
 dict(gordo=1.3,torso=rayas(K(240,236,222),K(64,92,130),70),pant=K(88,84,80),pelo=K(150,144,138),peinado='calvo',barba=1,brazos=(((.24,1.12,-.10),(.13,1.00,.17)),((.24,1.12,-.10),(.13,1.00,.17)))),
 dict(mujer=1,falda=K(222,238,226),faldon=.55,torso=K(94,150,112),peinado='corto',pelo=K(40,34,40),extra=[(bolsa,K(200,150,84))]),
 dict(alto=1.76,abrigo=(K(110,84,66),.62),torso=K(236,230,214),pant=K(70,64,66),pelo=K(196,190,182),som='gorra',csom=K(92,84,74),barba=1,brazos=(.02,(.13,.10)),extra=[(baston,K(120,80,50))],incl=.10),
 dict(torso=K(206,92,70),pant=K(70,90,124),pelo=K(196,140,74),peinado='rizos',brazos=(((.22,1.16,.10),(.12,1.20,.24)),((.22,1.16,.10),(.12,1.20,.24))),extra=[(period,K(240,236,222))],gafas=1),
 dict(mujer=1,alto=1.58,gordo=1.25,falda=K(64,60,70),faldon=.70,torso=K(84,78,92),peinado='moño',pelo=K(214,208,202),piel=PIEL[1],extra=[(bolsa,K(150,70,60))],manga=1.,gafas=1),
 dict(alto=1.80,torso=K(238,236,228),pant=K(58,54,60),delantal=K(246,242,230),pelo=K(60,44,38),extra=[(pan,K(224,164,92))],brazos=(((.26,1.12,.06),(.22,1.05,.18)),.06),piel=PIEL[1],som='chistera',csom=K(246,242,232)),
 dict(mujer=1,falda=lunares(K(204,76,66),K(248,238,220)),faldon=.52,torso=K(204,76,66),peinado='coleta',pelo=K(82,46,36),brazos=(.20,(.03)),) if 0 else dict(mujer=1,falda=lunares(K(204,76,66),K(248,238,220)),faldon=.52,torso=K(204,76,66),peinado='coleta',pelo=K(82,46,36),piel=PIEL[2]),
 dict(alto=1.18,torso=rayas(K(238,206,110),K(206,96,62),60),pant=K(92,122,142),pelo=K(150,92,50),peinado='rizos',brazos=(((.25,1.16,.03),(.27,.97,.07)),.10),extra=[(globo,K(214,70,60)),(hilo,K(60,50,46))]),
 dict(mujer=1,falda=K(66,52,82),faldon=.86,torso=K(82,64,102),manga=1.,peinado='melena',pelo=K(206,110,62),som='bruja',csom=K(62,50,78),brazos=(((.27,1.16,.02),(.30,1.02,.08)),.08),extra=[(escoba,K(168,120,74)),(ramas,K(218,176,96)),(gato,K(48,42,48))]),
 dict(alto=1.74,torso=K(120,150,162),pant=K(196,176,138),pelo=K(48,38,36),piel=PIEL[3],som='bombin',csom=K(90,70,58),extra=[(perro,K(196,150,98))],brazos=(.04,(.18,.02))),
 dict(gordo=1.45,alto=1.68,abrigo=(K(72,96,112),.42),torso=K(240,232,210),pant=K(84,76,72),peinado='calvo',pelo=K(120,96,80),som='bombin',csom=K(60,58,64),manga=1.),
 dict(mujer=1,alto=1.62,falda=rayas(K(110,146,170),K(236,234,222),44),faldon=.60,torso=K(240,234,218),delantal=K(248,244,234),peinado='moño',pelo=K(120,84,60),som='pañuelo',csom=K(208,96,80),brazos=(((.27,1.13,-.04),(.15,1.02,.10)),((.27,1.13,-.04),(.15,1.02,.10)))),
 dict(alto=1.30,mujer=1,falda=K(92,120,166),faldon=.42,torso=K(246,240,226),peinado='coleta',pelo=K(224,180,100),extra=[(gato,K(210,144,84))]),
 dict(alto=1.78,torso=K(74,96,82),pant=K(74,96,82),pelo=K(90,60,44),som='gorra',csom=K(74,96,82),manga=1.,extra=[(bolsa,K(146,98,60))],barba=1),
 dict(mujer=1,alto=1.70,abrigo=(K(196,148,84),.55),falda=K(110,70,60),faldon=.55,torso=K(236,226,206),pelo=K(46,36,38),peinado='corto',som='paja',csom=K(150,60,56),piel=PIEL[4])]
if __name__=='__main__':
    O=np.zeros((1024,1024,4),np.float32); import time; t=time.time()
    for i,g in enumerate(G):
        L=persona_t(**g)
        for v,yw in enumerate((-.42,2.75)): O[(i//8)*256+v*512:(i//8)*256+v*512+256,(i%8)*128:(i%8)*128+128]=dibuja(L,yw,.06,128,256,124.,(0,.98,.03),sem=i*7+v,lin=.95)
    q=(O*255+.5).clip(0,255).astype(np.uint8); cv2.imwrite('/tmp/tinta/x_gente.png',q[...,[2,1,0,3]]); a=np.clip((O[...,3:]-.06)/.94,0,1); cv2.imwrite('/tmp/z.jpg',((O[...,:3]*a+np.array([.80,.80,.70])*(1-a))*255).astype(np.uint8)[...,::-1],[1,92]); print('gente',time.time()-t)
