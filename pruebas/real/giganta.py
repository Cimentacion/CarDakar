#!/usr/bin/env python3
"""La Giganta (diseño propio): excavadora de rodete de mina a cielo abierto, con su rueda de cangilones, contrapesos y cintas"""
from orugas import *
GR=C(186,190,184); AZ=C(34,82,120); AM=C(226,160,34); OX=C(122,72,46); FE=(.60,.61,.58); OS=(.26,.28,.30)
# en metros de juego: rodete delante (+z), contrapeso atrás. ~21 de largo, 11.5 de alto
TR=Tren([(1.55,.50,.40),(.95,.36,.27),(.32,.36,.27),(-.32,.36,.27),(-.95,.36,.27),(-1.55,.50,.40)],0.,.72,40)
def viga(v,pa,a,b,w,h,n,r=.035,col=FE,g=.42,diag=True,w2=None,h2=None):
    """viga de celosía de a a b: cuatro cordones y zigzag"""
    a=np.array(a,float);b=np.array(b,float); e=b-a; L=np.linalg.norm(e); e/=L; x=np.array([1.,0,0]); u_=np.cross(e,x); u_/=np.linalg.norm(u_); u_=u_ if u_[1]>0 or abs(u_[1])<.2 else -u_; w2=w if w2 is None else w2; h2=h if h2 is None else h2
    P=lambda t,i,j:a+e*L*t+x*i*(w+(w2-w)*t)/2+u_*j*(h+(h2-h)*t)/2
    for i in(1,-1):
        for j in(1,-1): v.tubo(pa,[P(0,i,j),P(1,i,j)],r,col,g,4,False)
    for k in range(n):
        t0,t1=k/n,(k+1)/n
        for i in(1,-1):
            v.tubo(pa,[P(t0,i,-1 if k%2 else 1),P(t1,i,1 if k%2 else -1)],r*.65,col,g,3,False); v.tubo(pa,[P(t1,i,-1),P(t1,i,1)],r*.6,col,g,3,False)
        v.tubo(pa,[P(t1,-1,1),P(t1,1,1)],r*.6,col,g,3,False); v.tubo(pa,[P(t0,-1 if k%2 else 1,-1),P(t1,1 if k%2 else -1,-1)],r*.6,col,g,3,False)
def base_(p,f=True):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; r=np.hypot(p[...,0],z); d=caja(p,(0,1.30,0),(2.30,.24,.55),.06); d=np.minimum(d,caja(esp(p),(1.95,1.16,0),(.30,.30,1.75),.08)); d=np.minimum(d,caja(p,(0,1.18,1.55),(.50,.26,1.0),.08)); d=np.minimum(d,cil(p,(0,1.45,0),(0,1.98,0),1.55,.03)); d=np.minimum(d,cil(p,(0,1.88,0),(0,2.02,0),1.78,.02)); d=np.minimum(d,cil(p,(0,1.0,0),(0,1.4,0),1.35,.03))
    if f: a=np.arctan2(p[...,0],z); d=np.where((y>1.86)&(r>1.6),d+.035*ss(.35,.65,np.abs(ang(a,64))*64/math.pi)*(np.abs(y-1.95)<.07),d); d=np.where((r>1.4)&(y>1.45)&(y<1.88),bulto(d,ang(a,16)*r,.045,.05),d); d=surco(d,np.where(x>1.6,rep(z,.7),9.),.012,.01)
    return d
def bast(p,f=True):
    q=p.copy(); q[...,0]=np.abs(np.abs(p[...,0])-XA)
    return np.minimum(TR.ruedas(q,f),np.minimum(caja(q,(0,.52,0),(.15,.17,1.30),.03),caja(q,(0,.80,0),(.11,.16,.62),.03)))
XA=1.92
def p_mina(col,s): 
    def h(p,n): c,g=vieja(p,n,col,s,.65,.55,.36,.2,8.); return mezcla(c,g,ss(.62,.72,fbm(p*V(3,.35,3),1.3,s+3))*.4,OX,.1)
    return h
def torre(p,f=True):
    """plataforma giratoria, casa de máquinas y cabina; eje en x=z=0"""
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; d=ext(poli(z,y,[(-3.6,2.06),(2.5,2.06),(2.5,2.42),(-3.6,2.42)],.02),p[...,0],1.72,.03)
    a=ext(poli(z,y,[(-3.4,2.42),(-.75,2.42),(-.75,4.30),(-1.0,4.42),(-3.2,4.42),(-3.4,4.30)],.03),p[...,0],1.45,.04); d=np.minimum(d,a); d=np.minimum(d,caja(p,(0,4.62,-2.1),(.55,.22,.8),.04)); b=ext(poli(z,y,[(-.70,2.42),(1.0,2.42),(1.0,3.5),(-.70,3.5)],.03),p[...,0]+.85,.60,.04); d=np.minimum(d,b)
    d=np.minimum(d,cil(p,(.95,2.42,.35),(.95,3.35,.35),.42,.03)); d=np.minimum(d,cil(p,(-1.0,4.4,-2.9),(-1.0,5.35,-2.9),.13,.01)); d=np.minimum(d,cil(p,(-.62,4.4,-2.9),(-.62,5.2,-2.9),.10,.01))
    if f:
        d=np.where((z<-.75)&(x>1.3),surco(d,rep(z,.52),.010,.012),d); d=np.where((x>1.35)&(z<-.9)&(z>-3.2),d+.03*ss(.012,-.012,caja2(rep(z+.26,.80),y-3.72,.27,.26,.03)),d); d=np.where((x>1.3)&(z<-1.)&(z>-3.2)&(y<3.0),d+.03*ss(.25,.8,np.abs(np.sin(y*math.pi/.09)))*(np.abs(y-2.76)<.20)*(np.abs(rep(z+.26,.80))<.27),d)
    return d
def p_torre(p,n):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; c,g=p_mina(GR,3)(p,n); A=p_mina(AZ,5)(p,n)[0]; c,g=mezcla(c,g,(y<2.44)|((y>4.30)&(z<-.7)),A,.36); la=np.abs(n[...,0])>.5; c,g=mezcla(c,g,la*(x>1.35)*(z<-.9)*(z>-3.2)*ss(.004,-.004,caja2(rep(z+.26,.80),y-3.72,.27,.26,.03)),C(36,52,62)*(.7+.8*fbm(p,2,2))[...,None],.5)
    rx=np.where(p[...,0]>0,-z,z); sg=np.where(p[...,0]>0,1,-1); c,g=mezcla(c,g,la*(x>1.35)*rotulo(rx,y,'LA GIGANTA',.36,sg*2.07,3.25),C(28,44,60),.38); c,g=mezcla(c,g,(np.hypot(p[...,0]-.95,z-.35)<.44)&(y>2.5)&(y<3.3)&(((np.arctan2(p[...,0]-.95,z-.35)*.42+y)%.36)<.18),AM,.36); at=(n[...,2]<-.6)&(z<-3.3); return mezcla(c,g,at*rotulo(-p[...,0],y,'MINAS DE CHATARRA',.20,0,3.7),AM,.38)
def cab_f(p,f=True):
    """cabina del maquinista, colgada a la derecha"""
    x=p[...,0];y=p[...,1];z=p[...,2]; q=ext(poli(z,y,[(2.05,2.75),(3.35,2.75),(3.72,3.45),(3.45,4.05),(2.05,4.05)],.03),x-1.75,.62,.04); de=ext(poli(z,y,[(2.12,2.85),(3.30,2.85),(3.64,3.45),(3.40,3.97),(2.12,3.97)],.02),x-1.75,.55,.02); d=res(q,de,.004); d=res(d,np.maximum(caja2(x-1.75,y-3.47,.49,.40,.05),2.7-z),.01); d=res(d,np.maximum(caja2(z-2.75,y-3.52,.52,.32,.05),1.9-x),.01); d=res(d,np.maximum(caja2(z-2.75,y-3.52,.52,.32,.05),x-1.6),.01); return np.minimum(d,caja(p,(1.75,4.10,2.75),(.70,.04,.92),.02))
YR,ZR,RO=1.98,11.2,1.72          # rodete: en ejes de la pluma en reposo
def rodete(p,f=True):
    """rueda de cangilones, eje x, centro en el cero"""
    x=p[...,0];y=p[...,1];z=p[...,2]; r=np.hypot(y,z); a=np.arctan2(z,y); d=np.maximum(np.abs(r-1.28)-.13,np.abs(x)-.34); d=np.minimum(d,np.maximum(r-1.25,np.abs(np.abs(x)-.22)-.035)); w=ang(a,9); s_=np.stack([np.abs(w*r),r],-1); d=res(d,np.maximum(np.hypot(w*r,(r-.80)*.9)-.20,-9.),.01); d=np.minimum(d,np.maximum(r-.34,np.abs(x)-.46)); d=np.minimum(d,np.maximum(r-.20,np.abs(x)-.60))
    w=ang(a+.10,9); t=w*r; bu=poli(t,r,[(-.26,1.30),(.30,1.30),(.36,1.58),(.30,1.74),(-.04,1.70),(-.28,1.50)],.03); b=ext(bu,x,.42,.03); hu=ext(poli(t,r,[(-.18,1.34),(.60,1.34),(.60,1.67),(-.02,1.63),(-.21,1.48)],.02),x,.36,.02); b=res(b,hu,.006); d=np.minimum(d,b)
    xx=rep(x-.0,.21); d=np.minimum(d,np.maximum(ext(poli(t,r,[(.28,1.66),(.50,1.72),(.27,1.76)],.004),xx,.045,.004),np.abs(x)-.42)); return d
def p_rod(p,n):
    x=p[...,0]; r=np.hypot(p[...,1],p[...,2]); a=np.arctan2(p[...,2],p[...,1]); c,g=p_mina(C(196,120,36),7)(p,n); t=ang(a+.10,9)*r; c,g=mezcla(c,g,(r>1.60)&(t>.20),C(176,172,166),.75); c,g=mezcla(c,g,ss(.45,.62,fbm(p,3,5))*(r>1.33)*.8,C(120,88,60),.05); return mezcla(c,g,r<.36,C(66,70,74),.5)
def contrap(p,f=True):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; d=ext(poli(z,y,[(-9.3,3.65),(-6.9,3.85),(-6.9,5.35),(-9.1,5.55),(-9.5,4.6)],.04),p[...,0],1.18,.05)
    if f: d=np.where(x>1.0,surco(d,rep(z+.1,.60),.012,.014),d); d=np.where(x>1.0,bulto(d,y-4.6,.05,.02),d)
    return d
def p_con(p,n):
    c,g=p_mina(AZ,9)(p,n); z=p[...,2];y=p[...,1]; c,g=mezcla(c,g,(z<-9.0)&(n[...,2]<-.5)&(((p[...,0]+y)%.5)<.25),AM,.36); rx=np.where(p[...,0]>0,-z,z); sg=np.where(p[...,0]>0,1,-1); return mezcla(c,g,(np.abs(n[...,0])>.5)*rotulo(rx,y,'340 T',.55,sg*8.1,4.95),C(236,234,222),.36)
def cinta(p,f=True):
    """la cinta de la pluma, con tierra encima"""
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; q=y-lin(z); d=np.maximum(np.maximum(np.abs(q+.03)-.05,x-.42),np.maximum(3.2-z,z-10.3)); d=np.minimum(d,np.maximum(np.maximum(np.abs(q-.02)-.14,np.abs(x-.46)-.035),np.maximum(3.2-z,z-10.3))); he=.17*np.clip(1-(x/.36)**2,0,1)*(.55+.9*fbm(p*V(1.4,0,1),1.7,4)); return np.minimum(d,np.maximum(np.maximum((q-he)*.7,-.02-q),np.maximum(x-.37,np.maximum(3.4-z,z-10.1))))
PA=np.array([0,3.35,1.9]); PB=np.array([0,2.35,10.6])
def lin(z): return PA[1]+.42+(PB[1]-PA[1])*(z-PA[2])/(PB[2]-PA[2])
if __name__=='__main__':
    v=Vehiculo('giganta',1.,1536); f0=lambda f:(lambda p:f(p,False)); T=lambda pa,pts,r,c=OS,g=.35,l=4:v.tubo(pa,pts,r,c,g,l,False)
    v.pon('caja',f0(base_),(-2.40,.80,-1.95),(2.40,2.06,2.65),.036,2600,p_mina(AZ,2),base_,.42,ao=.25)
    v.pon('caja',f0(bast),(-2.35,.05,-2.05),(2.35,1.0,2.05),.026,3000,pinta_acero,bast,.32,ao=.12)
    zapata_malla(v,TR)
    v.pon('torre',f0(torre),(-1.80,2.0,-3.72),(1.80,5.42,2.62),.036,2300,p_torre,torre,.40,ao=.25)
    v.pon('torre',f0(cab_f),(.98,2.66,1.95),(2.55,4.20,3.82),.022,1500,p_mina(C(226,196,60),6),cab_f,.55,ao=.15)
    v.pon('torre',f0(contrap),(-1.30,3.5,-9.65),(1.30,5.70,-6.78),.040,700,p_con,contrap,.36,ao=.2)
    v.pon('rodete',f0(rodete),(-.64,-1.86,-1.86),(.64,1.86,1.86),.026,4600,p_rod,rodete,.62,ao=.16)
    v.pon('torre',f0(cinta),(-.56,1.9,3.1),(.56,4.3,10.4),.030,1300,lambda p,n:mezcla(*mezcla(*lleno(p,C(40,40,42),.2),(np.abs(np.abs(p[...,0])-.46)<.05),GR*.8,.35),(np.abs(p[...,0])<.38)&(p[...,1]>lin(p[...,2])+.022),C(150,112,74)*(.65+.6*fbm(p,5,2))[...,None],.04),cinta,.42)
    # pluma delantera, contrapluma, mástil y tirantes
    viga(v,'torre',PA,PB,1.35,.80,11,.050,FE,w2=1.15,h2=.55); viga(v,'torre',(0,3.75,-3.3),(0,4.30,-7.0),1.9,1.05,6,.050)
    for s in(1,-1):
        T('torre',[(s*.95,2.4,.9),(s*.55,8.9,-.35)],.10,FE,.42,6); T('torre',[(s*.95,2.4,-2.2),(s*.55,8.9,-.35)],.075,FE,.42,5); T('torre',[(s*.55,8.9,-.35),(s*.48,10.4,-1.1)],.07,FE,.42,5)
        for z1,y0 in((10.1,2.95),(7.1,3.25)): T('torre',[(s*.50,8.85,-.33),(s*.60,y0,z1)],.026,OS)
        for z1,y0 in((-8.9,5.5),(-7.1,5.4)): T('torre',[(s*.50,8.85,-.35),(s*.85,y0,z1)],.030,OS)
        T('torre',[(s*.62,PB[1]-.25,10.5),(s*.60,YR,ZR)],.085,FE,.42,6); T('torre',[(s*.62,PB[1]+.27,10.45),(s*.60,YR,ZR)],.085,FE,.42,6)
    for k in range(6):
        t0,t1=k/6,(k+1)/6; Q=lambda t,s,b:(s*(.95-.40*t),2.4+6.5*t,(.9-1.25*t) if b else (-2.2+1.85*t))
        T('torre',[Q(t0,1,1),Q(t1,-1,1)],.035,FE,.4,3); T('torre',[Q(t1,1,1),Q(t1,-1,1)],.035,FE,.4,3)
        for s in(1,-1): T('torre',[Q(t0,s,k%2),Q(t1,s,1-k%2)],.032,FE,.4,3)
    T('torre',[(-.55,8.9,-.35),(.55,8.9,-.35)],.08,FE,.42,6); T('torre',[(-.48,10.4,-1.1),(.48,10.4,-1.1)],.06,FE,.42,5)
    for z1,y0 in((3.2,6.8),(-3.0,6.6)): 
        for s in(1,-1): T('torre',[(s*.46,10.35,-1.1),(s*.52,8.9,-.35)],.03,OS)
    # cinta de descarga: a un lado, hacia atrás
    viga(v,'torre',(-1.25,2.95,-1.6),(-3.35,4.30,-7.6),.70,.45,8,.035,FE); q0,q1=np.array([-1.25,3.24,-1.6]),np.array([-3.35,4.59,-7.6])
    P=[q0+[.32,0,0],q0-[.32,0,0],q1-[.32,0,0],q1+[.32,0,0]]; v.malla('torre',P,[(0,1,0)]*4,v._orienta(P,[(0,1,0)]*4,[[0,1,2],[0,2,3]]),(.42,.32,.22),.05); P=[a-[0,.03,0] for a in P]; v.malla('torre',P,[(0,-1,0)]*4,v._orienta(P,[(0,-1,0)]*4,[[0,1,2],[0,2,3]]),(.12,.12,.13),.2)
    T('torre',[(-.55,8.9,-.35),(-3.2,4.55,-6.9)],.026,OS); T('torre',[(.55,8.9,-.35),(-3.4,4.55,-6.9)],.022,OS)
    # pasarelas con barandilla
    AMA=(.84,.64,.16); barandilla(v,'torre',[(1.68,2.42,2.4),(1.68,2.42,-3.5),(-1.68,2.42,-3.5),(-1.68,2.42,2.4)],.52,AMA,.018,.8,3); barandilla(v,'torre',[(1.38,4.40,-.85),(1.38,4.40,-3.35),(-1.38,4.40,-3.35),(-1.38,4.40,-.85),(1.38,4.40,-.85)],.5,AMA,.017,.8,3)
    for s in(1,-1): pa=lambda z:PA[1]+(PB[1]-PA[1])*(z-PA[2])/(PB[2]-PA[2]); barandilla(v,'torre',[(s*.98,pa(2.6)+.10,2.6),(s*.92,pa(10.0)+.10,10.0)],.50,AMA,.016,.8,3); P=[(s*.62,pa(2.4)+.10,2.4),(s*1.0,pa(2.4)+.10,2.4),(s*.94,pa(10.1)+.10,10.1),(s*.60,pa(10.1)+.10,10.1)]; v.malla('torre',P,[(0,1,.1)]*4,v._orienta(P,[(0,1,.1)]*4,[[0,1,2],[0,2,3]]),(.36,.37,.36),.3)
    barandilla(v,'torre',[(1.15,5.45,-7.0),(1.15,5.52,-9.0),(-1.15,5.52,-9.0),(-1.15,5.45,-7.0)],.5,AMA,.017,.8,3)
    # escalera del mástil y foco
    for s in(-.12,.12): T('torre',[(s,2.45,.98),(s,8.7,-.22)],.018,AMA,.4,3)
    for k in range(20): t=k/20; T('torre',[(-.12,2.5+6.2*t,.97-1.19*t),(.12,2.5+6.2*t,.97-1.19*t)],.011,AMA,.4,3)
    caja_malla(v,'torre',(0,10.55,-1.1),(.34,.12,.08),(.95,.95,.86),.6); from choque import bola_malla; bola_malla(v,'luz_baliza',(0,0,0),.15,(1.,.30,.08),8,5,.6)
    # el maquinista
    from piezas import cilindro
    MU,BA=manos_volante((1.75,3.42,3.18),(1.75,3.8,2.6),.16,.014,.1); J,cab=sentado(1.75,3.14,2.52,MU,[(1.88,2.90,3.15),(1.62,2.90,3.15)],echado=.03,barra=BA,muslo=.42,pierna=.36); v.pon('torre',lambda p:np.minimum(caja(p,(1.75,2.99,2.48),(.23,.08,.22),.04),caja(p,(1.75,3.32,2.28),(.22,.28,.05),.04)),(1.45,2.86,2.18),(2.05,3.66,2.76),.016,180,lambda p,n:cuero(p,n,(50,46,42),3),None,.4)
    v.aro('torre',(1.75,3.42,3.18),np.array([0,.38,-.58]),.16,.014,(.12,.12,.12),.3,16,5); obrero(v,'torre','torre',J,cab,chal=C(236,96,22),caras=2000,peso=.45,cara=Cara(.6,(186,136,106),(60,50,44),barba=.8,sonrisa=.4))
    o=lambda *c:(lambda q:q+np.array(c)); H=TR.H; n_=len(H); L=[]
    def zap(k,s):
        i=k*n_/14.; a=H[int(i)%n_]; b=H[(int(i)+2)%n_]; t=(b-a)/np.linalg.norm(b-a)
        return lambda q:np.stack([q[:,0]+s*XA,a[1]+q[:,2]*t[1]+q[:,1]*(-t[0]) ,a[0]+q[:,2]*t[0]-q[:,1]*(-t[1])],1)
    v.guarda(lejos=5200,poses={'rodete':o(0,YR,ZR),'luz_baliza':o(0,10.85,-1.1),'zapata':[zap(k,s) for k in range(14) for s in(1,-1)]}); print('cab',cab)
