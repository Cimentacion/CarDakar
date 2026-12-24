#!/usr/bin/env python3
"""La Batidora (diseño propio): furgón de batidos de los cincuenta, turquesa y blanco con neón rosa y un batido gigante en el techo"""
from calle import *
from choque import estrella
TU=C(18,158,152); BL=C(246,242,234); RS=C(236,52,140); NE=(1.,.28,.66); RR=.30; VIA,ZA=.80,1.12; HX,HZ,RD=.92,1.85,.40
def pl(x,z,e=0.): return caja2(x,z,HX+e,HZ+e,RD+e)
def pilar(x,z):
    """montantes: tres por costado y dos en cada frente; las esquinas, de cristal curvo"""
    return np.minimum(np.where(x>.45,np.minimum.reduce([np.abs(z-q) for q in(1.36,.46,-.46,-1.36)])-.030,9.),np.where(np.abs(z)>1.4,np.abs(x-.50)-.028,9.))
def cuerpo(p,f=True):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; d2=pl(x,z); ba=.035*np.sin(np.clip((y-.25)/.75,0,1)*math.pi)
    o=y_(d2-ba,np.abs(y-1.32)-1.04,.05); o=u(o,y_(d2-.075,np.abs(y-2.10)-.29,.05),.02); o=u(o,np.maximum(d2-.095,np.abs(y-1.005)-.022),.008)
    d=res(o,np.maximum(np.maximum(d2+.045,.40-y),y-2.30),.01); d=res(d,np.maximum(np.maximum(np.abs(y-1.40)-.355,-pilar(x,z)),-(d2+.20)),.012)
    for s in(1,-1): d=res(d,np.maximum(np.hypot(z-s*ZA,y-RR)-.385,.50-x),.012); d=u(d,np.maximum(np.abs(np.hypot(z-s*ZA,y-RR)-.405)-.022,np.maximum(np.maximum(d2-.055,.60-x),.24-y)),.008)
    d=u(d,np.maximum(np.maximum(d2-.050,np.hypot(z-ZA,y-RR)*-1+.40),np.maximum(-np.hypot(z+ZA,y-RR)+.40,np.abs(y-.315)-.035)),.008)
    if f: d=np.where(y>1.86,surco(d,np.abs(y-2.10)-.215,.010,.008),d); d=np.where((z<-1.5)&(y<.96),surco(d,caja2(p[...,0],y-.66,.36,.22,.04),.007,.008),d); d=np.where((y<.96)&(x>.6),surco(d,np.abs(z-.0)-.44,.006,.007),d)
    return d
def borde(p):
    """a cuánto se está del ribete rosa que sube por los pasos de rueda"""
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; r=np.minimum(np.hypot(z-ZA,y-RR),np.hypot(z+ZA,y-RR)); return np.where((x>.55)&(r<.435)&(r>.375),-1.,y-.365)
def p_cuerpo(p,n):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; d2=pl(x,z); c,g=chapa(p,n,TU,.14,.05,.47,3,.2,.6); bl=chapa(p,n,BL,.10,.03,.46,5,.2,2.)
    on=.905+.0*z; k=(y>on); c=np.where(k[...,None],bl[0],c); g=np.where(k,bl[1],g); c,g=mezcla(c,g,borde(p)<0,RS,.47); c,g=mezcla(c,g,np.abs(y-1.005)<.030,C(206,208,210),.9); c,g=mezcla(c,g,(np.abs(y-.905)<.010),C(206,208,210),.9); c,g=mezcla(c,g,(np.abs(y-1.84)<.028)|(np.abs(y-2.36)<.028),RS,.47); c,g=mezcla(c,g,(np.abs(y-1.90)<.016)|(np.abs(y-2.30)<.016),TU,.47)
    de=(d2+.040<0)&(y<2.31)&(y>.38); c,g=mezcla(c,g,de,C(244,224,212)*(.8+.25*fbm(p,4,2))[...,None],.3); ce=((np.floor(p[...,0]/.16)+np.floor(z/.16))%2)>.5; c,g=mezcla(c,g,de&(y<.43),np.where(ce[...,None],C(30,30,34),C(240,238,232)),.42)
    la=(x>HX-.06)&(np.abs(n[...,0])>.6)&~de; fr=(np.abs(z)>HZ-.06)&(np.abs(n[...,2])>.6)&~de; a=np.where(la,np.where(p[...,0]>0,-z,z),np.where(z>0,p[...,0],-p[...,0]))
    for q,dx,co in((0,.012,C(150,20,84)),(1,0.,RS)): c,g=mezcla(c,g,la*rotulo(a-dx,y+dx,'LA BATIDORA',.265,0,2.10),co,.47); c,g=mezcla(c,g,fr*rotulo(a-dx,y+dx,'BATIDOS',.225,0,2.10),co,.47)
    for s in(1,-1): c,g=mezcla(c,g,la&(estrella(a-s*1.28,y-2.10,.075)<0),C(250,196,40),.47)
    c,g=mezcla(c,g,la*rotulo(a,y,'FRESA · CHOCOLATE · VAINILLA',.075,0,.70),BL,.47)
    c,g=mezcla(c,g,fr&(z<0)&(np.hypot(x-.66,y-.62)<.070),C(214,22,20),.5); c,g=mezcla(c,g,fr&(z<0)&(np.abs(np.hypot(x-.66,y-.62)-.078)<.010),C(214,216,218),.9); c,g=mezcla(c,g,fr&(z<0)&(np.hypot(x-.66,y-.78)<.034),C(246,150,30),.5); m=fr&(caja2(p[...,0],y-.50,.17,.045,.01)<0); c,g=mezcla(c,g,m,C(244,244,240),.4); c,g=mezcla(c,g,m*rotulo(a,y,'BAT-1955',.055,0,.50),C(20,20,24),.3); c,g=mezcla(c,g,fr*(z<0)*rotulo(a,y,'¡SÍGUEME Y TE MANCHO!',.058,0,.66),BL,.47); return c,g
def dentro(p):
    e=esp(p); d=caja(p,(0,.70,-1.10),(.70,.30,.40),.02); d=np.minimum(d,caja(e,(.70,.68,-.10),(.12,.29,.85),.015)); d=np.minimum(d,caja(p,(0,.62,1.36),(.62,.24,.22),.05)); d=np.minimum(d,caja(p,(.32,.72,.72),(.21,.06,.20),.04)); return np.minimum(d,caja(gira(p,'x',-.1,(0,.8,.52)),(.32,.98,.52),(.21,.24,.045),.04))
def batido(p,f=True):
    """copa alta con nata, guinda y barquillo"""
    x,y,z=p[...,0],p[...,1],p[...,2]; r=np.hypot(x,z); R=it(y,[2.40,2.44,2.50,2.56,2.70,3.20,3.24],[.26,.27,.09,.08,.19,.30,.31]); d=np.maximum((r-R)*.86,np.maximum(2.39-y,y-3.24))
    if f: a=np.arctan2(x,z); d=d-.012*np.cos(a*10)*ss(2.6,2.72,y)*ss(3.18,3.10,y)
    for k,(h,q,rr) in enumerate(((3.27,.20,.125),(3.38,.115,.115),(3.49,.0,.115))):
        a=ang(np.arctan2(x,z)+k*.5+y*2,5); d=u(d,np.sqrt((r*np.cos(a)-q)**2+(r*np.sin(a))**2+(y-h)**2)-rr if q>0 else elip(p,(0,h,0),(rr,rr*1.15,rr)),.035)
    d=u(d,elip(p,(0,3.33,0),(.22,.11,.22)),.03); return np.minimum(d,bola(p,(.02,3.66,.01),.075))
def p_bat(p,n):
    y=p[...,1]; r=np.hypot(p[...,0],p[...,2]); c,g=lleno(p,C(250,150,186),.47); c=c*(.86+.25*fbm(p,5,2))[...,None]; k=(y<2.60); c,g=mezcla(c,g,k,C(226,236,240),.5); c,g=mezcla(c,g,y>3.21,C(255,250,240),.3); c,g=mezcla(c,g,(y>3.585),C(200,16,30),.5); c,g=mezcla(c,g,(y>2.62)*(y<3.2)*ss(.62,.68,fbm(p*V(1,.35,1),7,9)),C(236,84,140),.47); return mezcla(c,g,(y>3.24)*(ruido(p,46,4)>.86)*(y<3.57),C(250,196,40),.3)
if __name__=='__main__':
    E=1.36; v=Vehiculo('batidos',E,1536); T=lambda pts,r,c=(.80,.81,.83),g=.9,l=6,pa='caja':v.tubo(pa,pts,r,c,g,l)
    v.pon('caja',lambda p:cuerpo(p,False),(-1.06,.20,-1.99),(1.06,2.46,1.99),.0215,8600,p_cuerpo,cuerpo,1.05,ao=.14)
    v.pon('caja',dentro,(-.84,.38,-1.54),(.84,1.26,1.62),.020,520,lambda p,n:mezcla(*lleno(p,C(226,214,204),.4),(p[...,1]>.96)&(p[...,2]<1.),C(210,212,214),.85),None,.4)
    v.pon('caja',lambda p:batido(p-V(0,0,-.55),False),(-.40,2.36,-.95),(.40,3.78,-.15),.017,1900,lambda p,n:p_bat(p-V(0,0,-.55),n),lambda p:batido(p-V(0,0,-.55)),.9,ao=.1)
    a,b=V(-.10,3.05,-.60),V(-.30,3.95,-.72)
    for k in range(9): T([tuple(a+(b-a)*(k/9)),tuple(a+(b-a)*((k+1)/9))],.038,(.94,.2,.5) if k%2 else (.98,.98,.96),.45,7)
    # neones alrededor de la cornisa (se encienden) y aletas levantadas a los dos lados
    def anillo(y,e): return [(sx*(HX+e-RD-.07)+(RD+e*0+.07)*math.sin(t)*1. if False else sx*(HX-RD)+(RD+e)*math.cos(t),y,sz*(HZ-RD)+(RD+e)*math.sin(t)) for sx,sz,t0 in((1,1,0),(-1,1,math.pi/2),(-1,-1,math.pi),(1,-1,1.5*math.pi)) for t in(t0,t0+math.pi/8,t0+math.pi/4,t0+3*math.pi/8,t0+math.pi/2)]
    for y,e in((1.79,.085),(2.385,.055)): q=anillo(y,e); T(q+[q[0]],.018,NE,.5,5,'luz_neon')
    for s in(1,-1):
        for i in range(9):
            z0=-.44+i*.20; z1=z0+.20; P=[(s*.97,1.80,z0),(s*.97,1.80,z1),(s*1.50,1.93,z1),(s*1.50,1.93,z0)]
            for w,dy in((1,.012),(-1,-.012)): Q=[(a,b+dy,c) for a,b,c in P]; v.malla('caja',Q,[(0,w,0)]*4,v._orienta(Q,[(0,w,0)]*4,[[0,1,2],[0,2,3]]),(.92,.20,.55) if i%2 else (.97,.95,.92),.3)
        T([(s*1.50,1.93,-.44),(s*1.50,1.93,1.36)],.014)
        for z in(-.40,1.32): T([(s*.96,1.30,z),(s*1.46,1.91,z)],.010)
        foco(v,(s*.60,.68,1.925),.095); T([(s*.86,1.35,1.62),(s*1.10,1.40,1.70)],.010); torno_eje(v,'caja',[(.001,.02),(.06,.015),(.075,-.01),(.001,-.012)],(s*1.13,1.42,1.70),(0,0,-1),9,(.82,.83,.85),.92)
        # copas y servilletero en el mostrador
        for k in range(5): z=.62+.15*k; torno_malla(v,'caja',[(.03,1.03),(.012,1.05),(.045,1.10),(.050,1.17),(.02,1.21),(.001,1.22)],(s*.80,0,z),7,[(.98,.60,.74),(.46,.28,.18),(.98,.92,.72)][k%3],.45)
    luna(v,[(-.48,1.05,1.845),(.48,1.05,1.845),(.48,1.75,1.845),(-.48,1.75,1.845)],(0,0,1)); T([(-.62,.40,1.93),(-.3,.38,1.99),(.3,.38,1.99),(.62,.40,1.93)],.034,l=7)
    VO=(.32,1.16,1.18); VE=(0,.75,-.62); T([VO,(.32,.86,1.36)],.018,(.9,.3,.6),.4); v.pon('caja',lambda p:volante(p,VO,VE,.19,.013),(.08,.98,1.0),(.56,1.34,1.36),.0095,380,lambda p,n:lleno(p,C(246,240,230),.45),None,.7,ao=.02)
    pon_rueda(v,'rueda',RR,.17,.150,C(236,60,146),1900,1.05,agujeros=0,dibujo='raya')
    gor=lambda q,f:np.maximum(np.maximum(np.abs(q[...,0]*.0+np.hypot(q[...,0]*1.05,q[...,2]+.01)-.088)-.006,np.abs(q[...,1]-.108)-.040-.02*ss(-.02,.08,q[...,2])),-9.)
    MU,BA=manos_volante(VO,VE,.19,.013,.15); J,c0=sentado(.32,.84,.74,MU,[(.42,.46,1.14),(.22,.46,1.14)],barra=BA,echado=.02,abre=.04); civil(v,'caja','cab_0',J,c0,Cara(.5,(206,146,114),(34,26,22),bigote=.9,sonrisa=.8,cejas=1.2),C(246,244,238),C(40,44,60),mas=[(gor,lambda q,n:mezcla(*tela(q,n,C(248,246,240),3),np.abs(q[...,1]-.095)<.012,RS,.2))],caras=1500,caras_c=1300,peso=.6,gordo=.5,hi=(.13,.18,.17))
    # la camarera, asomada con un batido en cada mano
    J,c1,m1=de_pie(.30,.08,.42,[(.20,1.18,.56),(-.22,1.24,.60)],math.pi/2,barra=[((.20,1.24,.62),(0,1,0),(0,0,1),-1),((-.22,1.30,.66),(0,1,0),(0,0,1),1)]); civil(v,'caja','cab_1',J,c1,Cara(.25,(236,178,152),(196,72,30),mujer=1.,melena=.75,sonrisa=1.2,dientes=1.,labios=(206,24,50),pomulos=1.2),C(250,196,214),C(236,60,140),mira=m1,delantal=C(250,250,248),manga=.6,caras=1800,caras_c=1700,peso=.75,gordo=.2,ancho=.92,pecho=.6,piernas=False,mas=[(gor,lambda q,n:tela(q,n,C(250,250,250),3))],hi=(.14,.18,.17))
    for a,h,z in((.92,1.32,.22),(.96,1.38,.64)): torno_malla(v,'caja',[(.035,h-.12),(.03,h-.06),(.050,h+.04),(.055,h+.09),(.03,h+.15),(.001,h+.17)],(a,0,z),8,(.98,.60,.74) if z<.4 else (.98,.92,.72),.45); T([(a,h+.08,z),(a+.03,h+.24,z+.02)],.008,(.9,.2,.3),.3,4)
    o=lambda c:(lambda q:q+np.array(c)*E); v.guarda(lejos=2800,poses={'cab_0':o(c0),'cab_1':o(c1),'rueda':[o((s*VIA,RR,z)) for z in(ZA,-ZA) for s in(1,-1)]}); print('cabezas',[[round(float(a)*E,4) for a in c] for c in(c0,c1)],'rueda',[round(a*E,4) for a in(VIA,RR,ZA)])
