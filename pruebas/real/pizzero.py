#!/usr/bin/env python3
"""La Volante (diseño propio): motocarro-pizzería crema y granate, con su horno de leña y el pizzero asomado al techo lanzando la masa"""
from calle import *
from choque import estrella
CR=C(244,220,172); GR=C(116,26,30); RR=.235; ZD,ZT,VIA=1.20,-.98,.62; BX,Y0,Y1,Z0,Z1=.80,.46,1.98,-1.78,.26
def Wc(z,y): t=np.clip((z-.70)/.86,0,1); return .56*np.sqrt(np.clip(1-.62*t**2.2,0,1))-.05*np.clip((y-1.0)/.8,0,1)**2
def pc(z,y): return poli(z,y,[(.10,.36),(1.14,.36),(1.42,.52),(1.50,.80),(1.40,1.02),(1.10,1.58),(.92,1.72),(.10,1.74)],.05)
def cabina(p,f=True):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; o=y_((x-Wc(z,y))*.88,pc(z,y),.05); o=u(o,np.maximum(o-.022,np.abs(y-.98)-.014),.01); o=u(o,np.maximum(o-.05,np.maximum(np.abs(y-1.70)-.05,.80-z)),.03)          # visera
    de=np.maximum(np.maximum((x-Wc(z,y)+.035)*.88,pc(z,y)+.034),.42-y); d=res(o,de,.008)
    d=res(d,np.maximum(poli(z,y,[(1.12,1.04),(.90,1.58),(.36,1.60),(.36,1.04)],.05),.22-x),.01); d=res(d,np.maximum(np.maximum(caja2(p[...,0],y-1.32,.415,.245,.09),.80-z),-(pc(z,y)+.10)),.01); d=res(d,np.maximum(np.hypot(z-ZD,y-RR)-.30,x-.17),.012)
    if f: d=np.where((x>.3)&(z<1.16),surco(d,poli(z,y,[(1.14,.44),(1.16,1.0),(.92,1.62),(.32,1.64),(.32,.44)],.04),.007,.008),d); d=np.where((z>1.2)&(y<.94),d+.012*ss(.3,.8,np.abs(np.sin(y*math.pi/.045)))*(np.abs(p[...,0])<.20)*(np.abs(y-.66)<.07),d); d=np.where((x>.3)&(z<1.0)&(y<.9),bulto(d,caja2(z-.70,y-.68,.24,.13,.04),.02,.008),d)
    return d
def suc_(p,c,g): return mezcla(c,g,ss(.60,.76,fbm(p,6,9))*ss(.62,.38,p[...,1])*.6,C(120,98,72),.08)
def p_cab(p,n):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; c,g=chapa(p,n,CR,.25,.10,.46,3,.35,.9); gr=chapa(p,n,GR,.2,.05,.48,4,.3,1.); k=(y>1.61)|((z>1.02)&(y>1.0)&(y>1.0+0*z))|(y<.50+.10*np.clip(z-.9,0,1)); c=np.where(k[...,None],gr[0],c); g=np.where(k,gr[1],g); de=np.maximum(np.maximum((x-Wc(z,y)+.03)*.88,pc(z,y)+.03),.42-y)<0; c,g=mezcla(c,g,de,C(82,60,50)*(.7+.5*fbm(p,5,2))[...,None],.12); c,g=mezcla(c,g,np.abs(y-.98)<.018,C(210,212,214),.9)
    rx=np.where(p[...,0]>0,-z,z); sg=np.where(p[...,0]>0,-1,1); c,g=mezcla(c,g,(x>.4)*(np.abs(n[...,0])>.6)*rotulo(rx,y,'LA VOLANTE',.072,sg*.70,.68),GR,.4); m=(z>1.3)&(caja2(p[...,0],y-.50,.16,.040,.01)<0)&(n[...,2]>.2); c,g=mezcla(c,g,m,C(244,244,240),.4); return suc_(p,*mezcla(c,g,m*rotulo(p[...,0],y,'PIZ-ZA4',.050,0,.50),C(20,20,24),.3))
def cajon(p,f=True):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; zc,hz=(Z0+Z1)/2,(Z1-Z0)/2; o=caja(p,(0,(Y0+Y1)/2,zc),(BX,(Y1-Y0)/2,hz),.05); o=u(o,np.maximum(o-.022,np.abs(y-1.13)-.022),.006); o=u(o,np.maximum(o-.030,np.abs(y-Y1+.03)-.03),.006); d=res(o,caja(p,(0,(Y0+Y1)/2+.02,zc),(BX-.04,(Y1-Y0)/2-.05,hz-.04),.02),.006)
    d=res(d,np.maximum(caja2(z+.90,y-1.52,.66,.30,.03),.6-x),.008); d=res(d,np.maximum(caja2(p[...,0],z+.34,.36,.40,.05),1.8-y),.01); d=res(d,np.maximum(np.hypot(z-ZT,y-RR)-.32,.44-x),.01); d=u(d,np.maximum(np.abs(np.hypot(z-ZT,y-RR)-.33)-.014,np.maximum(np.abs(x-BX)-.03,.30-y)),.008)
    d=np.minimum(d,np.maximum(caja2(z+.90,y-1.165,.68,.016,.006),np.abs(x-.90)-.16))          # mostradores
    if f: d=np.where((z<Z0+.06),surco(d,np.minimum(caja2(p[...,0],y-1.50,.48,.27,.04),np.abs(p[...,0])+.0*y if False else 9.),.007,.009),d); d=np.where((y<1.08)&(x>.7),surco(d,rep(z+.10,.44),.007,.007),d)
    return d
def raya(a,paso=.20): return ((a/paso)%2)<1
def p_cajon(p,n):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; c,g=chapa(p,n,CR,.22,.08,.44,6,.4,1.); zc,hz=(Z0+Z1)/2,(Z1-Z0)/2; de=caja(p,(0,(Y0+Y1)/2,zc),(BX-.03,(Y1-Y0)/2-.03,hz-.03),.02)<0; gr=(np.abs(y-1.13)<.030)|(y>Y1-.065)|(y<.56); c,g=mezcla(c,g,gr&~de,GR*(.8+.3*fbm(p,4,3))[...,None],.46); c,g=mezcla(c,g,de,C(222,204,176)*(.75+.3*fbm(p,4,2))[...,None],.25)
    la=(x>BX-.03)&(np.abs(n[...,0])>.6)&~de; at=(z<Z0+.03)&(n[...,2]<-.6); rx=np.where(p[...,0]>0,-z,z); cx=np.where(p[...,0]>0,.76,-.76); c,g=mezcla(c,g,la*rotulo(rx,y,'PIZZA AL VUELO',.135,cx,.90),GR,.42); c,g=mezcla(c,g,la*rotulo(rx,y,'HORNO DE LEÑA',.070,cx,.76),C(170,96,40),.4)
    a=-p[...,0]; c,g=mezcla(c,g,at*rotulo(a,y,'LA VOLANTE',.150,0,1.84)*(y>1.70),C(250,232,190),.42) if False else mezcla(c,g,at*rotulo(a,y,'PIZZERÍA',.150,0,1.72),GR,.42); c,g=mezcla(c,g,at*rotulo(a,y,'LA VOLANTE',.105,0,.92),GR,.42)
    # pizza pintada en la puerta de atrás, con su porción saliendo
    r=np.hypot(a,y-1.36); t=np.arctan2(a,y-1.36); po=(np.abs(ang(t-.6,1))<.34); r2=np.where(po,np.hypot(a-.045,y-1.36-.055),r); R=.225; k=at&(r2<R); mas=C(214,150,76); q=fbm(p,16,4); to=np.where((q>.5)[...,None],C(246,206,96),C(206,56,28)); c,g=mezcla(c,g,k,np.where((r2>R-.035)[...,None],mas,to),.4)
    for i,(aa,bb) in enumerate(((.09,.06),(-.08,.09),(-.10,-.07),(.05,-.10),(.0,.0),(.13,-.03),(-.02,.15),(.12,.14))): c,g=mezcla(c,g,at&(np.hypot(a-aa,y-1.36-bb)<.032),C(150,24,20),.42); c,g=mezcla(c,g,at&(np.hypot((a-aa*.6-.05)*1.6,y-1.36-bb*.6+.04)<.016),C(60,130,50),.3)
    c,g=mezcla(c,g,at&(np.abs(np.abs(ang(t-.6,1))-.34)*r<.007)&(r<R+.05),CR,.4); s_=at&(np.abs(x-.66)<.045)&(np.abs(y-.80)<.10); c,g=mezcla(c,g,s_,np.where((y>.80)[...,None],C(206,24,22),C(246,150,30)),.48); return suc_(p,c,g)
def horno(p,f=True):
    """bóveda de ladrillo con la boca hacia los dos mostradores"""
    q=p-V(0,1.10,-1.32); x=np.abs(q[...,0]); d=elip(q,(0,.0,0),(.50,.46,.38)); d=np.maximum(d,-.06-q[...,1]); d=np.minimum(d,caja(q,(0,-.32,0),(.52,.28,.38),.02)); d=res(d,np.maximum(np.maximum(np.hypot(q[...,2],np.maximum(q[...,1]-.08,0))-.15,-.04-q[...,1]),.16-x*0-x*.0-1.)*0+np.maximum(np.hypot(q[...,2],np.maximum(q[...,1]-.06,0))-.15,-.05-q[...,1]),.006); return d
def p_horno(p,n):
    q=p-V(0,1.10,-1.32); a=np.where(np.abs(n[...,0])>np.abs(n[...,2]),q[...,2],q[...,0]); y=q[...,1]; fi=np.floor(y/.055); jx=rep(a+.06*(fi%2),.12); ju=(np.abs(jx)>.052)|(np.abs(rep(y+.0275,.055))>.022); v_=np.modf(np.abs(np.sin(fi*12.9+np.floor((a+.06*(fi%2))/.12+.5)*78.2)*43758.5))[0]; c,g=lleno(p,C(172,84,54),.12); c=c*(.65+.6*v_)[...,None]; c,g=mezcla(c,g,ju,C(206,190,168),.05); return mezcla(c,g,(np.hypot(q[...,2],np.maximum(y-.06,0))<.158)&(y>-.06)&(np.abs(q[...,0])<.46),np.where((ruido(p,22,2)>.45)[...,None],C(255,130,30),C(120,34,14)),.1)
def rollo(p):
    """toldo enrollado, a rayas, a lo largo del borde del techo"""
    e=esp(p); return np.maximum(np.hypot(e[...,0]-.70,e[...,1]-2.08)-.115,np.abs(p[...,2]+.76)-1.0)
if __name__=='__main__':
    E=1.46; v=Vehiculo('pizzero',E,1536); T=lambda pts,r,c=(.13,.13,.14),g=.4,l=6,pa='caja':v.tubo(pa,pts,r,c,g,l)
    v.pon('caja',lambda p:cabina(p,False),(-.62,.30,.06),(.62,1.82,1.58),.0145,3600,p_cab,cabina,1.05,ao=.11)
    v.pon('caja',lambda p:cajon(p,False),(-1.10,.28,Z0-.06),(1.10,2.06,Z1+.06),.0175,5200,p_cajon,cajon,1.,ao=.13)
    v.pon('caja',horno,(-.56,.48,-1.74),(.56,1.60,-.90),.017,900,p_horno,None,.8,ao=.12)
    v.pon('caja',rollo,(-.84,1.94,-1.80),(.84,2.22,.28),.019,520,lambda p,n:(lambda c,g:mezcla(c,g,raya(p[...,2],.17),GR,.12))(*tela(p,n,C(250,236,206),3)),None,.7)
    # aletas a rayas levantadas
    for s in(1,-1):
        for i in range(8):
            z0=-1.56+i*.165; z1=z0+.165; P=[(s*.82,1.84,z0),(s*.82,1.84,z1),(s*1.32,1.98,z1),(s*1.32,1.98,z0)]
            for w,dy in((1,.010),(-1,-.010)): Q=[(a,b+dy,c) for a,b,c in P]; v.malla('caja',Q,[(0,w,0)]*4,v._orienta(Q,[(0,w,0)]*4,[[0,1,2],[0,2,3]]),(.45,.10,.12) if i%2 else (.96,.88,.72),.2)
        for z in(-1.52,-.28): T([(s*.81,1.36,z),(s*1.28,1.96,z)],.010,(.75,.75,.77),.85)
        T([(s*.50,1.24,1.0),(s*.70,1.32,1.06)],.010); torno_eje(v,'caja',[(.001,.02),(.05,.014),(.066,-.01),(.001,-.012)],(s*.73,1.34,1.06),(0,0,-1),9,(.82,.83,.85),.92); foco(v,(s*.30,.85,1.495),.072,(s*.12,.05,1))
        for k in range(4): x=s*(.88+.05*(k%2)); torno_malla(v,'caja',[(.032,1.18),(.030,1.32),(.012,1.36),(.012,1.40),(.001,1.40)],(x,0,-1.45+.10*k),7,[(.75,.12,.08),(.36,.42,.12),(.86,.80,.66),(.12,.30,.10)][k],.5)
        # pizzas recién hechas en el mostrador
        for k,z in enumerate((-.62,-.86)): torno_malla(v,'caja',[(.10,1.185),(.115,1.20),(.105,1.212),(.095,1.205)],(s*.91,0,z),10,(.84,.60,.32),.2); torno_malla(v,'caja',[(.097,1.207),(.001,1.210)],(s*.91,0,z),10,(.90,.50,.20) if k else (.80,.26,.12),.35)
    # chimenea del horno con su sombrerete, bici de reparto de cajas en el techo y parachoques
    T([(0,1.50,-1.36),(0,2.62,-1.36)],.085,(.30,.28,.27),.5,10); torno_malla(v,'caja',[(.16,2.66),(.15,2.70),(.001,2.80)],(0,0,-1.36),10,(.26,.24,.23),.5); torno_malla(v,'caja',[(.12,1.98),(.09,2.06)],(0,0,-1.36),10,(.6,.6,.62),.8)
    for k in range(4): T([(.12*math.cos(k*1.57),2.60,-1.36+.0+.12*math.sin(k*1.57)*.7),(.12*math.cos(k*1.57),2.68,-1.36+.12*math.sin(k*1.57)*.7)],.008)
    for k in range(5): caja_malla(v,'caja',(.42+.012*(k%2)*(1-k%3),2.035+.052*k,-1.38+.01*k),(.17,.024,.17),(.93,.88,.78) if k%2 else (.86,.78,.64),.1)
    T([(-.40,.42,1.32),(-.28,.42,1.56),(.28,.42,1.56),(.40,.42,1.32)],.026,tuple(CR*.95),.45); T([(-.28,.62,1.50),(.28,.62,1.50)],.018,tuple(CR*.95),.45); [T([(s*.28,.42,1.56),(s*.28,.62,1.50),(s*.36,.68,1.38)],.018,tuple(CR*.95),.45) for s in(1,-1)]
    luna(v,[(-.40,1.09,1.36),(.40,1.09,1.36),(.38,1.55,1.11),(-.38,1.55,1.11)],(0,.45,.9)); T([(0,1.06,1.395),(.20,1.34,1.25)],.008)
    # delante: rueda, guardabarros y horquilla
    gb=lambda p:np.maximum(np.maximum(np.abs(np.hypot(p[...,1],p[...,2])-.275)-.010,np.abs(p[...,0])-.105),.04-p[...,1]); v.pon('delante',gb,(-.13,.0,-.31),(.13,.31,.31),.010,260,lambda p,n:chapa(p,n,GR,.4,.2,.44,3,0,.3),None,.7); [T([(s*.075,0,0),(s*.075,.30,-.06)],.018,pa='delante') for s in(1,-1)]; T([(-.075,.29,-.06),(.075,.29,-.06)],.018,pa='delante')
    pon_rueda(v,'rueda',RR,.115,.130,C(236,226,196),1500,1.05,agujeros=0,dibujo='raya'); T([(-VIA,RR,ZT),(VIA,RR,ZT)],.03)
    T([(-.25,1.02,.80),(-.10,1.06,.92),(.10,1.06,.92),(.25,1.02,.80)],.014,(.7,.7,.72),.85); T([(0,.5,1.1),(0,1.06,.92)],.03)
    MU,BA=manos_manillar((0,1.02,.80),.016,(0,1,-.2),.235); v.pon('caja',lambda p:caja(p,(0,.66,.38),(.26,.07,.18),.04),(-.29,.56,.17),(.29,.76,.59),.013,140,lambda p,n:cuero(p,n,(90,30,30),3),None,.5)
    J,c0=sentado(0,.79,.40,MU,[(.15,.52,.88),(-.15,.52,.88)],barra=BA,echado=.0,abre=.10); civil(v,'caja','cab_0',J,c0,Cara(.45,(222,164,136),(50,34,26),bigote=1.2,barba=.3,sonrisa=.7,cejas=1.3),C(236,232,222),C(60,56,64),mas=[(gorra,lambda q,n:pinta_gorra(C(120,30,34),q,n))],caras=1500,caras_c=1300,peso=.6,gordo=.6,hi=(.13,.17,.21))
    # el pizzero, de cintura para arriba por la trampilla
    J,c1,m1=de_pie(0,1.02,-.34,[(.26,1.62,.28),(-.26,1.62,.28)],math.pi,man=[((-.1,.6,.4),(-.1,1,.1),.5,.10),((.1,.6,.4),(.1,1,.1),.5,.10)],codo=(1,-.6,.2)); goc=lambda q,f:np.minimum(np.maximum(np.hypot(q[...,0]/1.0,q[...,2]+.006)-.094,np.abs(q[...,1]-.105)-.035),u(elip(q,(0,.19,-.006),(.118,.070,.128)),elip(q,(.03,.215,.02),(.09,.06,.09)),.03)-(.007*np.cos(np.arctan2(q[...,0],q[...,2])*9) if f else 0))
    civil(v,'caja','cab_1',J,c1,Cara(.55,(226,160,130),(36,26,22),bigote=1.7,barba=.15,sonrisa=1.1,dientes=.6,cejas=1.5),C(248,246,240),C(60,60,66),mira=m1,delantal=C(250,248,242),manga=1.35,caras=1900,caras_c=1700,peso=.8,gordo=1.15,ancho=1.08,piernas=False,mas=[(goc,lambda q,n:tela(q,n,C(250,250,246),4))],hi=(.15,.31,.17))
    ma=lambda p,f=True:(np.maximum(np.hypot(p[...,0],p[...,2])*(1)-.27,np.abs(p[...,1]+.05*np.clip(np.hypot(p[...,0],p[...,2])/.27,0,1)**2)-.012-.012*ss(.20,.26,np.hypot(p[...,0],p[...,2])))-(.006*(fbm(p,14,2)-.5) if f else 0)); v.pon('masa',lambda p:ma(p,False),(-.30,-.10,-.30),(.30,.04,.30),.0095,420,lambda p,n:(lambda c,g:(c*(.88+.2*fbm(p,10,3))[...,None],g))(*lleno(p,C(244,226,188),.12)),ma,1.2,ao=.03)
    o=lambda c:(lambda q:q+np.array(c)*E); v.guarda(lejos=2800,poses={'cab_0':o(c0),'cab_1':o(c1),'delante':o((0,RR,ZD)),'masa':o((0,2.86,-.62)),'rueda':[o((0,RR,ZD)),o((VIA,RR,ZT)),o((-VIA,RR,ZT))]}); print('cabezas',[[round(float(a)*E,4) for a in c] for c in(c0,c1)],'rueda',[round(a*E,4) for a in(VIA,RR,ZD,ZT)],'masa',[round(a*E,3) for a in(0,2.72,-.62)])
