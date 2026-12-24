#!/usr/bin/env python3
"""El Tuk (diseño propio): moto-taxi verde y amarilla de tres ruedas con su capota, el conductor y dos clientes"""
from calle import *
VE=C(24,112,62); AM=C(238,176,40); RR=.215; ZD,ZT,VIA=.98,-.86,.52
def W(z,y=.7): t=np.clip((z-.38)/.70,0,1); return np.where(z>.38,.60*np.sqrt(np.clip(1-t**2.3,0,1)),.60)-.03*np.clip(y-1.0,0,1)
def pf(z,y): return poli(z,y,[(.86,.34),(1.02,.46),(1.07,.70),(1.00,.96),(.92,1.03),(.60,1.64),(.50,1.72),(-1.16,1.70),(-1.27,1.55),(-1.31,.92),(-1.28,.46),(-1.16,.36)],.03)
def cuerpo(p,f=True):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; o=np.maximum((x-W(z,y))*.85,pf(z,y)); o=u(o,np.maximum(o-.02,np.abs(y-1.0)-.018),.01); de=np.maximum(np.maximum((x-W(z,y)+.038)*.85,pf(z,y)+.036),.40-y); d=res(o,de,.008)
    d=res(d,np.maximum(poli(z,y,[(.44,.41),(.44,.80),(.50,1.58),(-.36,1.60),(-.40,.92),(-.40,.41)],.02),.30-x),.01)          # costados abiertos
    d=res(d,np.maximum(poli(z,y,[(-.50,1.10),(-.50,1.56),(-1.0,1.56),(-1.02,1.10)],.03),.30-x),.01)
    d=res(d,np.maximum(np.maximum(caja2(p[...,0],y-1.31,.44,.215,.06),.44-z),-(pf(z,y)+.10)),.01)          # parabrisas
    d=res(d,np.maximum(caja2(p[...,0],y-1.36,.30,.11,.03),z+1.10),.01)          # ventanilla de atrás
    d=res(d,np.maximum(np.hypot(z-ZT,y-RR)-.29,.36-x),.012); d=res(d,np.maximum(np.hypot(z-ZD,y-RR)-.27,x-.13),.01)
    if f:
        d=np.where((z<-.42)&(y<.95)&(x>.5),surco(d,caja2(z+.86,y-.72,.36,.15,.03),.007,.008),d); d=np.where((z<-1.2)&(y<.95),surco(d,caja2(p[...,0],y-.70,.42,.16,.03),.007,.008),d); d=np.where((z<-1.2)&(y<.86),d+.014*ss(.3,.8,np.abs(np.sin(y*math.pi/.045)))*(x<.36)*(np.abs(y-.70)<.11),d); d=np.where(y>1.62,bulto(d,rep(z+.05,.42),.022,.012),d); d=np.where((z>.5)&(y<.98),bulto(d,np.abs(p[...,0])-.0,.055,.022*ss(1.0,.5,y)),d)
    return d
def p_cuerpo(p,n):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; c,g=chapa(p,n,VE,.6,.30,.44,3,.35,1.2); a=chapa(p,n,AM,.5,.25,.44,5,.8,1.8); k=(y>.80)&(y<1.01)|((z>.43)&(y>.80)); c=np.where(k[...,None],a[0],c); g=np.where(k,a[1],g); ca=(y>1.015)&(z<.43); t=capota(p,n); c=np.where(ca[...,None],t[0],c); g=np.where(ca,t[1],g); c,g=mezcla(c,g,(np.abs(y-.80)<.010)&(z>-1.4),C(24,26,26),.3)
    de=np.maximum((x-W(z,y)+.036)*.85,pf(z,y)+.034)<0; c,g=mezcla(c,g,de&(y<.44),C(66,64,60)*(.6+.6*fbm(p,5,3))[...,None],.12); c,g=mezcla(c,g,de&(y>.44),np.where((y>1.01)[...,None],C(44,42,42),C(30,88,54)),.2)
    at=(z<-1.22)&(n[...,2]<-.5)&~de; c,g=mezcla(c,g,at*rotulo(-p[...,0],y,'PITE POR FAVOR',.085,0,.905),C(24,26,26),.3); c,g=mezcla(c,g,at*(np.abs(x-.50)<.045)*(np.abs(y-.72)<.075),np.where((y>.72)[...,None],C(220,30,24),C(246,150,30)),.5); c,g=mezcla(c,g,at*caja2(p[...,0],y-.52,.17,.045,.01).__lt__(0),C(240,206,60),.4); c,g=mezcla(c,g,at*rotulo(-p[...,0],y,'TUK 3',.055,0,.52),C(24,26,26),.3)
    rx=np.where(p[...,0]>0,-z,z); sg=np.where(p[...,0]>0,-1,1); c,g=mezcla(c,g,(x>.5)*(np.abs(n[...,0])>.6)*rotulo(rx,y,'TAXI',.10,sg*-.86,.73),C(244,240,226),.4); return mezcla(c,g,(z>.9)*caja2(p[...,0],y-.915,.13,.040,.01).__lt__(0)*(n[...,2]>.2),C(244,196,40),.4)
def bancos(p):
    d=caja(p,(0,.60,-.72),(.52,.075,.25),.05); d=np.minimum(d,caja(gira(p,'x',-.12,(0,.7,-.98)),(0,.90,-1.0),(.52,.22,.055),.05)); d=np.minimum(d,caja(p,(0,.58,.10),(.24,.055,.17),.04)); d=np.minimum(d,caja(p,(0,.47,-.72),(.52,.08,.22),.01)); return np.minimum(d,caja(p,(0,.47,.10),(.16,.09,.13),.02))
def guarda_f(p):
    """guardabarros, horquilla y faro: giran con la rueda (centro en el eje)"""
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; r=np.hypot(y,z); d=np.maximum(np.maximum(np.abs(r-.262)-.010,x-.105),np.maximum(-.02-y-.4*z*0,-9.)); d=u(d,np.maximum(np.maximum(np.abs(x-.10)-.010,np.abs(r-.235)-.035),-.02-y),.01); return d
if __name__=='__main__':
    E=1.36; v=Vehiculo('mototaxi',E,1280); T=lambda pts,r,c=(.12,.12,.13),g=.4,l=5,pa='caja':v.tubo(pa,pts,r,c,g,l)
    v.pon('caja',lambda p:cuerpo(p,False),(-.68,.30,-1.36),(.68,1.80,1.14),.0135,5200,p_cuerpo,cuerpo,.95,ao=.12)
    v.pon('caja',bancos,(-.56,.36,-1.12),(.56,1.18,.30),.012,700,lambda p,n:cuero(p,n,(120,88,60),3),None,.6)
    v.pon('delante',guarda_f,(-.13,-.06,-.29),(.13,.29,.29),.009,420,lambda p,n:chapa(p,n,VE,.6,.3,.44,3,0,.3),None,.8)
    v.pon('delante',lambda p:np.minimum(cil(p,(0,.27,.20),(0,.27,.33),.075,.02),cil(p,(0,.2,.1),(0,.27,.24),.03)),(-.10,.16,.06),(.10,.37,.36),.008,260,lambda p,n:mezcla(*lleno(p,C(30,30,32),.4),(p[...,2]>.322),C(250,244,214),.5),None,.9)
    for s in(1,-1): T([(s*.055,0,0),(s*.055,.24,-.05)],.016,pa='delante')
    T([(0,.24,-.06),(0,.72,-.40)],.022,pa='delante'); MA=(0,1.03,.49); T([(-.27,1.0,.40),(-.12,1.05,.50),(.12,1.05,.50),(.27,1.0,.40)],.014,(.7,.7,.72),.85); T([(0,.60,.62),(0,1.05,.50)],.03)
    MU,BA=manos_manillar((0,1.0,.40),.016,(0,1,-.2),.255)
    J,cab=sentado(0,.72,.03,MU,[(.15,.46,.50),(-.15,.46,.50)],barra=BA,echado=.03,muslo=.43,pierna=.41,abre=.12); civil(v,'caja','cabeza',J,cab,Cara(.6,(150,104,72),(26,22,20),bigote=1.,barba=.35,sonrisa=.6,cejas=1.3),C(168,146,96),C(92,84,66),(70,50,36),mas=[(lambda q,f:np.maximum(elip(q,(0,.045,-.012),(.089,.098,.110)),.066-q[...,1]),lambda q,n:tela(q,n,C(232,226,210),3))],caras=1900,caras_c=1300,peso=.62,gordo=.35,hi=(.13,.18,.17))
    J,c1=sentado(.26,.735,-.74,[(.34,.86,-.36),(.10,.84,-.34)],[(.32,.46,-.34),(.18,.46,-.34)],muslo=.42,pierna=.36,abre=.02); civil(v,'caja','cab_1',J,c1,Cara(.95,(172,122,86),(214,210,204),mujer=1.,sonrisa=.6),C(230,92,30),C(236,108,34),(120,84,50),mas=[(panuelo_cab,lambda q,n:mezcla(*tela(q,n,C(236,104,30),3),np.abs(rep(q[...,1]+.4*q[...,2],.05))<.006,C(250,206,70),.4))],caras=1500,caras_c=1200,peso=.55,gordo=.7,hi=(.14,.17,.17),manga=1.5)
    J,c2=sentado(-.26,.735,-.74,[(-.12,.98,-.42),(-.46,1.18,-.44)],[(-.18,.46,-.34),(-.34,.46,-.34)],muslo=.42,pierna=.36,abre=.02,man=[((-.2,.2,1),(0,-1,0),.9,.08),((-.5,.8,.2),(0,0,1),.6,.12)]); civil(v,'caja','cab_2',J,c2,Cara(.5,(226,166,140),(176,116,60),barba=.5,sonrisa=1.2,dientes=.9),C(60,150,196),C(196,182,150),(90,70,50),mas=[(sombrero,lambda q,n:mezcla(*tela(q,n,C(222,196,140),3),np.abs(q[...,1]-.075)<.010,C(150,40,34),.1))],caras=1500,caras_c=1200,peso=.55,manga=.9,hi=(.19,.18,.19),dibujo=lambda q,n,c,g:mezcla(c,g,np.hypot(rep(q[...,0],.07),rep(q[...,1],.07))<.020,C(250,240,120),.05))
    # parabrisas, limpia, retrovisores, parachoques, guirnalda de flores y borlas
    P=[(-.43,1.10,.885),(.43,1.10,.885),(.41,1.52,.665),(-.41,1.52,.665)]; v.malla('cristal_claro',P,[(0,.4,.9)]*4,v._orienta(P,[(0,.4,.9)]*4,[[0,1,2],[0,2,3]]),(.5,.6,.62),.4); T([(0,1.08,.915),(0,1.55,.665)],.012); T([(.05,1.09,.925),(.24,1.36,.79)],.007)
    for s in(1,-1): T([(s*.50,1.30,.68),(s*.66,1.36,.74)],.010); bola_malla(v,'caja',(s*.68,1.40,.74),.055,(.14,.14,.15),7,5,.4); T([(s*.30,.42,-1.33),(s*.50,.44,-1.27),(s*.56,.44,-1.10)],.018,(.2,.2,.2)); T([(s*.575,1.02,.44),(s*.575,1.62,.44)],.016); T([(s*.575,.92,-.40),(s*.575,1.62,-.40)],.014)
    FL=[(.96,.62,.10),(.95,.36,.08),(.98,.86,.70)]
    for k in range(17): t=k/16*2-1; bola_malla(v,'caja',(t*.46,1.075-.09*(1-t*t),.905+.06*(1-t*t)),.030,FL[k%3],5,4,.1)
    for k in range(9): T([(-.42+k*.105,1.60,.60),(-.42+k*.105,1.50,.62)],.010,FL[k%2],.1,4)
    T([(-.40,.37,1.03),(0,.36,1.12),(.40,.37,1.03)],.016,(.75,.75,.77),.85); T([(.25,.30,-1.0),(.25,.28,-1.42)],.022,(.4,.38,.36),.6)
    pon_rueda(v,'rueda',RR,.115,.120,C(178,182,180),1700,1.1,agujeros=0,dibujo='taco')
    o=lambda c:(lambda q:q+np.array(c)*E); v.guarda(lejos=2600,poses={'cabeza':o(cab),'cab_1':o(c1),'cab_2':o(c2),'delante':o((0,RR,ZD)),'rueda':[o((0,RR,ZD)),o((VIA,RR,ZT)),o((-VIA,RR,ZT))]}); print('cabezas',[[round(float(a)*E,4) for a in c] for c in(cab,c1,c2)])
