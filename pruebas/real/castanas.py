#!/usr/bin/env python3
"""El Castañero (diseño propio): puesto de castañas con su bidón echando humo y el castañero corriendo detrás"""
from calle import *
BLA=C(240,236,226); MAR=C(108,44,26); CAS=C(120,46,24)
HX,Y0,Y1,Z0,Z1=.42,.42,.98,-.78,.86          # el cajón
RR=.33
def cajon(p,f=True):
    d=cascara(caja(p,(0,(Y0+Y1)/2,(Z0+Z1)/2),(HX,(Y1-Y0)/2,(Z1-Z0)/2),.012),.014); d=np.maximum(d,p[...,1]-Y1+.02); d=np.minimum(d,caja(p,(0,.88,(Z0+Z1)/2),(HX,.014,(Z1-Z0)/2),.004)); d=res(d,np.maximum(np.hypot(p[...,2]-.04,p[...,1]-RR)-.355,.20-np.abs(p[...,0])),.004)
    return np.minimum(d,np.maximum(np.maximum(np.abs(np.abs(p[...,0])-HX)-.022,np.abs(p[...,1]-Y1+.018)-.018),np.maximum(p[...,2]-Z1-.02,Z0-.02-p[...,2])))
def castana(a,b,r):
    """silueta de una castaña con su pico"""
    q=np.hypot(a,b*1.08); w=np.arctan2(a,b); return q-r*(1+.30*np.clip(1-np.abs(w)/.55,0,1)**1.6)
def monton(a,b,s=0,paso=.105):
    """castañas pintadas en montón: color y brillo por celda"""
    D=np.full(a.shape,9.,F); T=np.zeros(a.shape+(3,),F)
    for c in range(3):
        aa=a+c*paso*.37; bb=b+c*paso*.41; i=np.floor(aa/paso);j=np.floor(bb/paso); u_=aa-(i+.5)*paso; w_=bb-(j+.5)*paso; h=np.modf(np.abs(np.sin(i*12.9+j*78.2+c*37.7+s)*43758.5))[0]; an=h*6.28; ca,sa=np.cos(an),np.sin(an); x=u_*ca-w_*sa;y=u_*sa+w_*ca; d=castana(x,y,paso*.47); m=d<0; br=np.clip(1-np.hypot(x+.012,y-.012)/(paso*.5),0,1); col=(CAS*(.55+.6*h)[...,None]+V(.35,.20,.12)*(br**3)[...,None]); base_=y<-paso*.26; col=np.where((base_&m)[...,None],C(196,150,104)*.9,col); T=np.where(m[...,None],col,T); D=np.where(m,d,D)
    return np.where((D<0)[...,None],T,C(52,20,12))
def p_cajon(p,n):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; c,g=lleno(p,BLA,.34); c=c*(.86+.2*fbm(p,3,2))[...,None]; la=(x>HX-.03)&(np.abs(n[...,0])>.6); fr=(z>Z1-.03)&(n[...,2]>.6)|(z<Z0+.03)&(n[...,2]<-.6); a=np.where(la,np.where(p[...,0]>0,-z,z),np.where(z>0,p[...,0],-p[...,0])); on=.665+.030*np.sin(a*9.); m=(la|fr)&(y<on)&(y<Y1-.04); c=np.where(m[...,None],monton(a,y),c); g=np.where(m,.44,g)
    ce=np.where(la,np.where(p[...,0]>0,-.04,.04),0.); t='CASTAÑAS ASADAS'; h=np.where(la,.150,.082); 
    for hh,mm in((.150,la),(.080,fr)): c,g=mezcla(c,g,mm*rotulo(a,y,t,hh,0 if hh<.1 else float(0),.865),MAR,.4)
    # la mascota: una castaña con bigote y gafas de sol
    for s in(1,-1):
        cx=np.where(la,np.where(p[...,0]>0,-.58,.58),0.); u_=a-cx; w_=y-.625; k=(la|fr)&(np.where(fr,np.abs(p[...,0])<.3,True)); d=castana(u_,w_,.135); c,g=mezcla(c,g,k*ss(.010,.004,d),C(250,246,236),.4); c,g=mezcla(c,g,k*ss(.003,-.003,d),CAS*1.25,.46); c,g=mezcla(c,g,k*(d<0)*(w_<-.075),C(214,172,120),.4)
        gl=np.minimum(np.hypot((np.abs(u_)-.042)/1.25,w_-.022)-.030,np.maximum(np.abs(w_-.034)-.007,np.abs(u_)-.085)); c,g=mezcla(c,g,k*ss(.002,-.002,gl),C(18,18,20),.48); bi=np.hypot(u_,(w_+.030+.35*np.abs(u_)-.0)*2.2)-.050; c,g=mezcla(c,g,k*ss(.002,-.002,bi),C(46,24,14),.2); so=np.maximum(np.abs(np.hypot(u_,w_+.030)-.040)-.005,w_+.052); c,g=mezcla(c,g,k*ss(.002,-.002,so),C(250,240,230),.3)
        break
    c,g=mezcla(c,g,(np.abs(y-Y1+.018)<.024)|(x>HX-.03)&(np.abs(z-Z0)<.03)|(x>HX-.03)&(np.abs(z-Z1)<.03),C(196,198,196),.75); return mezcla(c,g,ss(.66,.80,fbm(p,6,8))*.5*ss(.7,.4,y),C(120,100,76),.1)
def castanas(p,f=True):
    x,y,z=p[...,0],p[...,1],p[...,2]; h=.895+.20*np.clip(1-(x/.38)**2,0,1)**.7*np.clip(1-((z+.30)/.42)**2,0,1)**.7; d=(y-h)*.7
    if f: q=p*F(1/.052); i=np.floor(q); r=np.sqrt(((q-i-.5)**2).sum(-1)); d=d-.018*np.clip(1-r*1.6,0,1)
    return np.maximum(np.maximum(d,.88-y),np.maximum(x*0+np.abs(x)-.385,np.abs(z+.30)-.44))
def p_cas(p,n):
    c=monton(p[...,0]+p[...,1]*.4,p[...,2]+.3*p[...,1],3,.060); return c*(.9+.3*fbm(p,9,2))[...,None],np.full(len(p),.45,F)
def bidon(p,f=True):
    x,y,z=p[...,0],p[...,1],p[...,2]; r=np.hypot(x,z-.50); d=np.maximum(r-.225,np.maximum(.90-y,y-1.62)); d=res(d,np.maximum(r-.200,1.50-y),.004); d=np.minimum(d,np.maximum(r-.26,np.abs(y-1.13)-.012)); d=u(d,np.maximum(np.abs(r-.226)-.010,np.minimum(np.abs(y-1.60),np.abs(y-1.36))-.012),.004); d=res(d,np.maximum(caja2(x,y-1.00,.09,.05,.01),.50-z),.004)
    d=np.minimum(d,np.maximum(caja(p,(0,.925,.50),(.36,.018,.30),.008),-caja(p,(0,.945,.50),(.34,.018,.28),.004))); return d
def p_bid(p,n):
    c,g=metal(p,n,(46,42,40),.40,3,.8); y=p[...,1]; r=np.hypot(p[...,0],p[...,2]-.5); c,g=mezcla(c,g,ss(1.35,1.05,y)*ss(.4,.6,fbm(p,6,3))*.7,C(140,72,40),.1); c,g=mezcla(c,g,(r<.205)&(y>1.44),np.where((ruido(p,34,2)>.5)[...,None],C(255,120,30),C(60,26,18)),.1); return mezcla(c,g,(p[...,2]>.68)&(np.abs(p[...,0])<.095)&(np.abs(y-1.0)<.055),C(255,150,40),.3)
if __name__=='__main__':
    E=1.42; v=Vehiculo('castanas',E,1280); T=lambda pts,r,c=(.82,.83,.84),g=.7,l=6,pa='caja':v.tubo(pa,pts,r,c,g,l)
    v.pon('caja',lambda p:cajon(p,False),(-.47,.38,Z0-.06),(.47,1.02,Z1+.06),.012,1500,p_cajon,cajon,1.5,ao=.12)
    v.pon('caja',lambda p:castanas(p,False),(-.41,.86,-.77),(.41,1.13,.17),.011,700,p_cas,castanas,1.2,ao=.05)
    v.pon('caja',bidon,(-.40,.86,.17),(.40,1.66,.84),.011,1200,p_bid,None,.8,ao=.12)
    # manillar de empujar, patas plegadas, bolsas y cucuruchos de papel
    for s in(1,-1): T([(s*.40,.90,Z0),(s*.40,1.02,-1.02),(s*.30,1.04,-1.10)],.018); T([(s*.38,.42,Z1-.06),(s*.38,.20,Z1+.10)],.018); T([(s*.38,.42,Z0+.06),(s*.38,.22,Z0-.02)],.018); T([(s*.30,RR,.04),(s*.44,RR,.04)],.020,(.4,.4,.42))
    T([(-.31,1.04,-1.10),(.31,1.04,-1.10)],.019,(.12,.12,.13),.3); T([(-.44,RR,.04),(.44,RR,.04)],.018,(.4,.4,.42))
    r=np.random.default_rng(5)
    for k in range(6): x,z=-.30+.12*k,.12+.05*(k%2); torno_malla(v,'caja',[(.002,.90),(.045,1.04),(.040,1.04)],(x,0,z),7,(.90,.88,.80),.1)
    T([(-.40,1.0,Z1-.06),(-.40,2.05,Z1-.06)],.014); T([(.40,1.0,Z1-.06),(.40,2.05,Z1-.06)],.014)
    ca=lambda p,f=True:caja(p,(0,1.92,Z1-.06),(.46,.15,.014),.008); v.pon('caja',ca,(-.49,1.74,Z1-.10),(.49,2.10,Z1-.02),.012,120,lambda p,n:(lambda a,cg:mezcla(*mezcla(*mezcla(*cg,rotulo(a,p[...,1],'¡CALENTITAS!',.115,0,1.965),C(250,236,190),.4),rotulo(a,p[...,1],'EL CUCURUCHO, 3 EUROS',.050,0,1.845),C(250,236,190),.4),(np.abs(a)>.44)|(np.abs(p[...,1]-1.92)>.135),C(236,176,60),.4))(np.where(n[...,2]>0,p[...,0],-p[...,0]),lleno(p,MAR,.35)),None,1.2)
    # ruedas grandes de radios, una a cada lado
    rueda_radios(v,'rueda',RR,.055,n=16,ancho=.07)
    # el castañero: medio cuerpo; las piernas van sueltas
    MU,BA=manos_manillar((0,1.04,-1.10),.019,(0,1,-.35),.22); J,cab=sentado(0,.94,-1.52,MU,[(.1,.5,-1.5),(-.1,.5,-1.5)],barra=BA,echado=-.20); civil(v,'caja','cabeza',J,cab,Cara(.6,(186,132,100),(34,28,24),barba=.85,sonrisa=.7,dientes=.4,cejas=1.3),C(104,84,74),C(52,56,70),mira=(0,-.05,1),mas=[(lambda q,f:gorra(q,f),lambda q,n:tela(q,n,C(70,66,60),4))],caras=1900,caras_c=1500,peso=.75,gordo=.55,delantal=C(224,216,200),piernas=False,hi=(.13,.17,.21))
    pierna_suelta(v,'p',C(52,56,70),(58,44,34))
    o=lambda c:(lambda q:q+np.array(c)*E)
    def pata(s,a,b): 
        def h(q,k=0): return q
        return h
    H=[(s*.095,.93,-1.50) for s in(1,-1)]
    v.guarda(lejos=2400,poses={'cabeza':o(cab),'rueda':[o((s*.49,RR,.04)) for s in(1,-1)],'p_muslo':[o(h) for h in H],'p_pierna':[o((h[0],h[1]-.43,h[2])) for h in H]}); print('cabeza',[round(float(a)*E,4) for a in cab],'caderas',[[round(a*E,4) for a in h] for h in H],'rueda',[round(a*E,4) for a in(.49,RR,.04)])
