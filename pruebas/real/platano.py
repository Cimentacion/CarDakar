#!/usr/bin/env python3
"""El Platanazo (diseño propio): un plátano de siete metros descapotable con la cuadrilla dentro"""
from calle import *
from choque import estrella
AM=C(248,196,30); PU=C(250,232,176); RR=.33; VIA,ZD,ZT=.70,1.42,-1.30
# (z, y, radio) de la punta al rabo: la proa apunta un poco arriba y el rabo se dobla hacia el cielo
EJ=[(2.62,1.06,.07),(2.48,1.02,.15),(2.25,.98,.29),(1.90,.95,.45),(1.40,.93,.585),(.80,.92,.655),(.10,.92,.68),(-.60,.94,.665),(-1.20,.985,.60),(-1.70,1.08,.49),(-2.08,1.24,.35),(-2.34,1.48,.225),(-2.49,1.74,.145),(-2.57,2.00,.115),(-2.62,2.24,.125)]
def tripa(p,e=0.,f=False):
    x=p[...,0]; q=np.stack([x*.94,p[...,1],p[...,2]],-1); d=np.full(x.shape,9.,F); yc=it(p[...,2],[a[0] for a in EJ[::-1]],[a[1] for a in EJ[::-1]])
    for a,b in zip(EJ[:-1],EJ[1:]): d=u(d,caps(q,(0,a[1],a[0]),(0,b[1],b[0]),max(a[2]-e,.01),max(b[2]-e,.01)),.055)
    t=np.arctan2(x,p[...,1]-yc); r=it(p[...,2],[-2.4,-1.7,-.6,1.4,2.2,2.6],[.15,.6,1,1,.7,.1]); d=d-.030*r*np.cos(5*t)*np.where(p[...,2]>-2.2,1,0)          # las cinco aristas
    return d
def boca(p):
    """el hueco de los asientos"""
    return np.maximum(np.maximum(np.abs(p[...,0])-.50*np.sqrt(np.clip(1-np.abs((p[...,2]+.22)/1.40)**3.2,0,1)),np.abs(p[...,2]+.22)-1.40),.52-p[...,1])
def cuerpo(p,f=True):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; o=tripa(p); d=res(o,boca(p),.03); de=np.maximum(tripa(p,.055),np.maximum(np.abs(z+.22)-1.46,.50-y)); d=res(d,np.maximum(de,y-1.6),.02)
    for zz in(ZD,ZT): d=res(d,np.maximum(np.hypot(z-zz,y-RR)-.40,.40-x),.03)
    if f: d=d-.004*(fbm(p*V(1,1,.35),9,2)-.5)
    return d
def p_cuerpo(p,n):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; c,g=lleno(p,AM,.45); a=fbm(p*V(1,1,.4),4,3); c=c*(.84+.24*a)[...,None]; yc=it(z,[q[0] for q in EJ[::-1]],[q[1] for q in EJ[::-1]]); t=np.arctan2(p[...,0],y-yc)
    ve=ss(-1.75,-2.45,z)*.85+ss(2.1,2.5,z)*.55; c,g=mezcla(c,g,ve,C(150,176,44)*(.8+.4*a)[...,None],.42); ar=np.abs(ang(t,5)); c,g=mezcla(c,g,ss(.10,.02,ar)*ss(.50,.62,fbm(p*V(1,1,.25),11,5))*.75,C(120,76,20),.3)
    m=ss(.725,.76,fbm(p*V(1,1,.55),16,8)); c,g=mezcla(c,g,m*.8,C(104,62,20),.25); c,g=mezcla(c,g,ss(.76,.84,ruido(p*V(1,1,.5),38,6))*.4,C(140,92,26),.3); c,g=mezcla(c,g,(z>2.52)+ss(2.44,2.54,z+.05*fbm(p,20,1)),C(44,32,20),.2); c,g=mezcla(c,g,(y>2.20)&(z<-2.4),C(96,82,40),.15)
    de=(tripa(p,.028)<0)&(np.abs(z+.22)<1.56); c,g=mezcla(c,g,de,PU*(.82+.25*fbm(p,7,4))[...,None],.25); c,g=mezcla(c,g,de&(y<.56),C(70,48,34),.1); bo=(tripa(p,-.01)<0)&(tripa(p,.05)>0)&(np.abs(boca(p))<.022); c,g=mezcla(c,g,bo&(y>.8),PU,.35)
    # pegatina ovalada de la casa
    rx=np.where(p[...,0]>0,-z,z); sg=np.where(p[...,0]>0,-1,1); k=(x>.3)&~de; ov=np.hypot((rx-0)/2.35,(y-.93)*1.0)-.235; c,g=mezcla(c,g,k&(ov<0),C(24,74,164),.48); c,g=mezcla(c,g,k&(np.abs(ov+.022)<.008),C(250,250,246),.48); c,g=mezcla(c,g,k*rotulo(rx,y,'EL PLATANAZO',.105,0,.945),C(252,236,60),.48); c,g=mezcla(c,g,k*rotulo(rx,y,'MADURO DESDE 1974',.042,0,.845),C(250,250,246),.48); return mezcla(c,g,k*(ov<0)*(estrella(rx,y-1.065,.036)<0),C(250,250,246),.48)
def asientos(p):
    d=9.
    for z in(.36,-.52): d=np.minimum(d,u(caja(p,(0,.70,z),(.46,.10,.21),.06),caja(gira(p,'x',-.16,(0,.8,z-.22)),(0,.98,z-.24),(.45,.25,.06),.06),.03)); d=surco(d,np.where(np.abs(p[...,2]-z)<.3,rep(p[...,0]+.075,.15),9.),.012,.012)
    return d
if __name__=='__main__':
    E=1.18; v=Vehiculo('platano',E,1408); T=lambda pts,r,c=(.10,.10,.11),g=.4,l=6,pa='caja':v.tubo(pa,pts,r,c,g,l)
    v.pon('caja',lambda p:cuerpo(p,False),(-.78,.18,-2.80),(.78,2.42,2.74),.021,6200,p_cuerpo,cuerpo,1.,ao=.16)
    v.pon('caja',asientos,(-.52,.50,-1.02),(.52,1.18,.62),.014,620,lambda p,n:cuero(p,n,(150,30,26),3),None,.5)
    # chasis de verdad, a la vista por debajo, como en los coches de carnaval
    for s in(1,-1): T([(s*.34,.33,2.02),(s*.36,.30,1.0),(s*.36,.30,-1.7),(s*.30,.42,-2.1)],.040,(.13,.13,.14),.35); T([(s*.36,.32,-.2),(s*.50,.25,-.5),(s*.52,.24,-1.75)],.034,(.72,.72,.74),.85,7)
    for z in(ZD,ZT): T([(-VIA,RR,z),(VIA,RR,z)],.045,(.16,.16,.17),.35)
    T([(-.44,.42,2.10),(-.30,.40,2.24),(.30,.40,2.24),(.44,.42,2.10)],.040,(.80,.81,.83),.9,7); T([(-.42,.50,-2.10),(.42,.50,-2.10)],.036,(.80,.81,.83),.9,7)
    for s in(1,-1):
        T([(s*.24,.42,2.18),(s*.27,.58,2.14)],.014,(.7,.7,.72),.9); foco(v,(s*.27,.62,2.16),.088); bola_malla(v,'caja',(s*.36,.55,-2.10),.045,(.85,.08,.05),6,4,.5)
    caja_malla(v,'caja',(0,.42,2.29),(.17,.045,.006),(.96,.96,.93),.4); 
    # parabrisas recto con su marco
    P=[(-.50,1.20,1.10),(.50,1.20,1.10),(.45,1.62,.92),(-.45,1.62,.92)]; v.malla('cristal_claro',P,[(0,.35,.93)]*4,v._orienta(P,[(0,.35,.93)]*4,[[0,1,2],[0,2,3]]),(.5,.6,.62),.4); T(P+[P[0]],.016,(.80,.81,.83),.9)
    VO=(.23,1.24,.84); VE=(0,.55,-.80); T([VO,(.23,.92,1.10)],.016); v.pon('caja',lambda p:volante(p,VO,VE,.155,.012),(.04,1.08,.70),(.42,1.40,.98),.0085,380,lambda p,n:lleno(p,C(24,24,26),.45),None,.8,ao=.02)
    pon_rueda(v,'rueda',RR,.17,.19,C(214,214,210),2200,1.1,agujeros=8)
    MU,BA=manos_volante(VO,VE,.155,.012,.15); cabs=[]
    def monta(k,x,z,man,ca,cam,pan=C(60,70,96),mas=None,barra=None,man_=None,cc=(0,0,1),**kw):
        J,c0=sentado(x,.87,z,man,[(x+.09,.58,z+.48),(x-.09,.58,z+.48)],barra=barra,man=man_,echado=.10,muslo=.42,pierna=.36,abre=.02); civil(v,'caja','cab_%d'%k,J,c0,ca,cam,pan,mas=mas,caras=1500,caras_c=1300,peso=.62,gordo=kw.pop('gordo',.4),**kw); cabs.append(c0)
    gs=lambda q,f:np.minimum(np.maximum(caja(q,(0,.040,.094),(.066,.020,.012),.012),-9.),np.maximum(elip(q,(0,.036,-.014),(.087,.103,.108)),np.abs(q[...,1]-.044)-.005)); pg=lambda q,n:lleno(q,C(18,18,20),.48); arr=[((.0,.95,.2),(0,0,1),.4,.13)]*2
    gorro=lambda q,f:np.minimum(np.maximum(elip(q,(0,.045,-.012),(.094,.104,.114)),.050-q[...,1]),np.maximum(np.hypot(q[...,0],q[...,2]-.03)-.135,np.maximum(np.abs(q[...,1]-.052)-.006,.05-q[...,2])))
    monta(0,.23,.36,MU,Cara(.4,(206,146,112),(40,28,20),barba=.7,sonrisa=1.1,dientes=.9),C(234,234,226),barra=BA,mas=[(gorro,lambda q,n:tela(q,n,C(30,90,180),3)),(gs,pg)],hi=(.15,.17,.20))
    monta(1,-.23,.36,[(-.02,1.76,.50),(-.62,1.50,.40)],Cara(.3,(230,172,144),(150,96,50),mujer=1.,melena=.8,sonrisa=1.3,dientes=1.,labios=(200,50,60)),C(226,60,120),man_=[((.1,.95,.2),(0,0,1),.4,.13),((-.5,.7,.4),(0,-.5,1),.4,.13)],mas=[(gs,pg)],manga=.7)
    monta(2,.24,-.54,[(.60,1.84,-.36),(.10,1.12,-.16)],Cara(.35,(150,100,70),(24,20,18),bigote=1.,sonrisa=1.3,dientes=1.),C(40,150,90),man_=[((.2,.95,.2),(0,0,1),.4,.13),((0,-.1,1),(0,-1,0),.6,.08)],manga=.8,dibujo=lambda q,n,c,g:mezcla(c,g,np.hypot(rep(q[...,0],.08),rep(q[...,1],.08))<.022,C(250,230,80),.05))
    monta(3,-.24,-.54,[(-.08,1.86,-.40),(-.56,1.82,-.36)],Cara(.7,(226,166,136),(200,196,188),calvo=.5,barba=.4,sonrisa=1.3,dientes=.8),C(240,140,30),man_=arr,manga=.8,gordo=1.0)
    o=lambda c:(lambda q:q+np.array(c)*E); v.guarda(lejos=2800,poses={**{'cab_%d'%k:o(c) for k,c in enumerate(cabs)},'rueda':[o((s*VIA,RR,z)) for z in(ZD,ZT) for s in(1,-1)]}); print('cabezas',[[round(float(a)*E,4) for a in c] for c in cabs],'rueda',[round(a*E,4) for a in(VIA,RR,ZD,ZT)])
