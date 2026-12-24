#!/usr/bin/env python3
"""Refrescos La Gota (diseño y marca propios): camión de bebidas verde oliva con el costado abierto, el mostrador lleno y su vendedor"""
from persona import *
from choque import volante
from reparto import INT
OLI=C(158,166,120); OL2=C(140,148,104); NAR=C(206,78,34); BLA=C(238,234,222); NEG=C(26,26,27); ROJ=C(196,30,30)
RR=.335; ZR=(1.18,-1.32); ZT=-2.10; ZF=1.98
HZ0,HZ1,HY0,HY1=-1.92,.42,1.27,2.23          # el hueco de vender, en el lado +x
def frente(y): return it(y,[.35,.55,.95,1.12,1.95,2.10],[1.94,1.98,1.93,1.86,1.28,1.20])
def anc(y,z): return .92-.05*ss(1.1,2.1,y)*ss(.6,1.3,z)-.06*ss(1.2,2.0,z)-.03*ss(.60,.40,y)
def bulto_(p):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; zf=np.where(y<2.06,frente(y),1.20-.35*(y-2.06)); d=y_(x-anc(y,z),(z-zf+.06*(x/.9)**4)*.82,.07); d=y_(d,y-2.50+.04*(x/.9)**2,.06); return y_(y_(d,.40-y,.04),ZT-z,.04)
def pb(x,y): return poli(np.abs(x),y,[(0,1.17),(.76,1.17),(.715,1.93),(0,1.93)],.03)
def vl(z,y): return poli(z,y,[(.72,1.17),(1.62,1.17),(1.19,1.88),(.72,1.88)],.03)
def pu(z,y): return poli(z,y,[(.62,.55),(.80,.55),(1.02,.80),(1.58,.86),(1.74,1.10),(1.20,1.97),(.62,1.97)],.015)
def hueco(z,y): return caja2(z-(HZ0+HZ1)/2,y-(HY0+HY1)/2,(HZ1-HZ0)/2,(HY1-HY0)/2,.02)
def arcos(p): return np.minimum(*[np.sqrt((p[...,2]-z)**2+(p[...,1]-RR)**2)-.415 for z in ZR])
def sala(p): x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; return y_(y_(caja2(x,y-1.40,.80,1.00,.03),np.abs(z+.78)-1.24),.55-y)
def cabi(p): x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; return y_(y_(caja2(z-1.22,y-1.30,.66,.66,.06),x-.82),bulto_(p)+.045,.01)
def carro(p,f=True):
    X=p[...,0];x=np.abs(X);y=p[...,1];z=p[...,2]; d=bulto_(p); la=(x>.7); hu=hueco(z,y)
    if f:
        d=np.where(la,surco(d,pu(z,y),.009,.012),d); d=np.where(la&(z<.55)&(X<0),surco(d,hu,.010,.012),d); d=np.where(la&(z<.5),bulto(d,y-1.235,.018,.010),d); d=np.where(la,d-.008*ss(.03,.018,np.abs(vl(z,y)-.018)),d); d=np.where((z>.9)&(x<.80),d-.010*ss(.032,.020,np.abs(pb(x,y)-.016)),d); d=np.where((y>2.0),surco(d,z-.60,.012,.012),d)
        gr=caja2(x,y-.875,.46,.075,.02); d=np.where((z>1.7),d+.016*ss(.004,-.006,gr)*(.5+.5*ss(.35,.75,np.abs(np.sin(y*math.pi/.030)))),d); d=np.where((z>1.5)&(y>.95),surco(d,poli(x,y,[(0,1.0),(.66,1.0),(.70,1.12),(0,1.12)],.01),.006,.008),d)
        d=np.where(la&(z<.5)&(z>-2.0),surco(d,caja2(z+.55,y-.90,.30,.20,.02)+9*(X>0),.008,.009),d); d=np.where(la,bulto(d,arcos(p)-.018,.022,.010),d); d=np.where(z<-1.9,surco(d,caja2(x,y-1.35,.62,.72,.03),.009,.012),d)
    d=np.maximum(d,-np.minimum(sala(p),cabi(p))); d=np.maximum(d,-np.maximum(hu,.3-X)); d=np.maximum(d,-np.maximum(vl(z,y),.6-x)); d=np.maximum(d,-np.maximum(pb(x,y),1.0-z)); return res(d,np.maximum(arcos(p),.55-x),.012)
def pinta(p,n):
    X=p[...,0];x=np.abs(X);y=p[...,1];z=p[...,2]; c,g=chapa(p,n,OLI,.42,.10,.40,3,.35,1.1); la=(x>.7)&(np.abs(n[...,0])>.5); rx=np.where(X>0,-z,z); sg=np.where(X>0,-1,1); hu=hueco(z,y)
    de=(np.minimum(sala(p),cabi(p))<.014)&(bulto_(p)<-.015); pared=BLA*V(.98,.96,.90)*np.ones_like(p); az=(np.abs(rep(y,.15))<.004)|(np.abs(rep(z+x,.15))<.004); pared=np.where((az&(y<1.75))[...,None],pared*.72,pared); pared=np.where((z>.48)[...,None],C(92,92,86),pared); c=np.where(de[...,None],pared,c); g=np.where(de,.34,g)
    for yy in(.70,.775): c,g=mezcla(c,g,(~de)*(la|(z>1.6))*ss(.024,.020,np.abs(y-yy+0*z)),NAR,.42)
    # el cartel
    ca=caja2(z+.75,y-1.005,1.10,.170,.015); k=la*(z<.5)*(~de); c,g=mezcla(c,g,k*ss(.003,-.003,ca),BLA,.42); c,g=mezcla(c,g,k*ss(.006,.002,np.abs(ca+.018)),ROJ,.42); c,g=mezcla(c,g,k*(ca<0)*rotulo(rx,y,'REFRESCOS',.150,sg*-.62,1.030),ROJ,.42); c,g=mezcla(c,g,k*(ca<0)*rotulo(rx,y,'LA GOTA · BIEN FRÍOS',.050,sg*-.62,.895),C(40,70,130),.42)
    for s_ in(-1,1): a=(rx-sg*-1.55) if s_<0 else (rx-sg*.12); gota=np.minimum(np.hypot(a,y-.975)-.052,poli(a,y,[(-.046,.99),(.046,.99),(0,1.110)],.004)); c,g=mezcla(c,g,k*ss(.003,-.003,gota),C(70,160,214),.46); c,g=mezcla(c,g,k*ss(.003,-.003,np.hypot(a+.017,y-.985)-.013),C(250,252,255),.46)
    c,g=mezcla(c,g,(z>.7)*(y>2.08)*(n[...,2]>.35)*(~de)*rotulo(X,y,'LA GOTA',.185,0,2.275),ROJ,.44); c,g=mezcla(c,g,la*(z>.50)*(y>2.06)*(~de)*rotulo(rx,y,'BIEN FRÍO',.070,sg*.90,2.27),C(40,70,130),.42)
    c,g=mezcla(c,g,(z<-1.9)*(n[...,2]<-.5)*(~de)*rotulo(-X,y,'¡QUÉ SED!',.19,0,1.52),ROJ,.42); c,g=mezcla(c,g,(z<-1.9)*(n[...,2]<-.5)*(~de)*rotulo(-X,y,'TE SIGO Y TE SIRVO',.062,0,1.30),C(40,70,130),.42)
    c,g=mezcla(c,g,(~de)*la*ss(.034,.026,np.abs(vl(z,y)-.010)),NEG,.25); c,g=mezcla(c,g,(~de)*(z>.9)*(x<.82)*ss(.034,.026,np.abs(pb(x,y)-.012)),NEG,.25); gr=caja2(x,y-.875,.46,.075,.02); c,g=mezcla(c,g,(z>1.7)*ss(.002,-.004,gr),C(24,24,24),.25); c,g=mezcla(c,g,la*(~de)*ss(.007,.003,np.abs(pu(z,y))),C(50,54,40),.1); return mezcla(c,g,(X>.7)*(~de)*ss(.022,.014,np.abs(hu)),C(178,180,182),.8)
def morro(p):
    e=esp(p);x=e[...,0];y=p[...,1];z=p[...,2]; d=y_(caja(p,(0,.50,1.99),(.90,.095,.075),.04),x-.90); d=np.minimum(d,caja(e,(.64,.875,1.945),(.125,.070,.030),.015)); d=np.minimum(d,caja(e,(.70,.60,2.055),(.085,.030,.015),.008)); d=np.minimum(d,caja(p,(0,.60,2.07),(.24,.058,.010),.005)); d=np.minimum(d,caja(p,(0,.46,ZT-.04),(.86,.07,.05),.02)); return np.minimum(d,caja(e,(.80,.86,ZT-.012),(.045,.15,.022),.012))
def p_morro(p,n):
    e=esp(p);x=e[...,0];y=p[...,1];z=p[...,2]; c,g=lleno(p,C(38,38,38),.24); a=fbm(p,9,3); c,g=mezcla(c,g,ss(.5,.7,a)*.4,C(110,100,86),.05); fa=(np.abs(x-.64)<.13)&(np.abs(y-.875)<.075)&(z>1.8); c,g=mezcla(c,g,fa,C(228,232,228)*1.,.48); c,g=mezcla(c,g,fa*(np.abs(np.sin(x*math.tau/.022))*.4),C(170,176,176),.48); c,g=mezcla(c,g,fa&((np.abs(x-.64)>.112)|(np.abs(y-.875)>.058)),C(22,22,22),.3); c,g=mezcla(c,g,(np.abs(x-.70)<.088)&(np.abs(y-.60)<.033)&(z>2.03),C(236,120,24),.47); ma=(x<.245)&(np.abs(y-.60)<.06)&(z>2.06); c,g=mezcla(c,g,ma,C(236,236,228),.3); c,g=mezcla(c,g,ma*rotulo(p[...,0],y,'GOTA 77',.075,0,.60),NEG,.2); t=(z<ZT)&(x>.74)&(y>.70); return mezcla(c,g,t,np.where((y>.90)[...,None],C(190,24,18),C(232,124,28)),.46)
def mostrador(p,f=True):
    """encimera de acero, nevera de atrás, baldas y las dos máquinas de granizado"""
    X=p[...,0];y=p[...,1];z=p[...,2]; d=caja(p,(.93,1.262,-.75),(.20,.020,1.18),.012); d=np.minimum(d,caja(p,(.62,.92,-.75),(.16,.33,1.12),.02)); d=np.minimum(d,caja(p,(-.60,.98,-.95),(.17,.42,.95),.02))
    for yy in(1.62,1.93): d=np.minimum(d,caja(p,(-.68,yy,-.85),(.11,.013,1.05),.005))
    for zz in(-1.62,-1.32): d=np.minimum(d,caja(p,(.86,1.325,zz),(.115,.045,.115),.015)); d=np.minimum(d,caja(p,(.86,1.700,zz),(.105,.022,.105),.012)); d=np.minimum(d,caja(p,(.985,1.355,zz),(.016,.025,.02),.006))
    if f: d=np.where((X<-.42)&(y<1.4)&(y>.6),surco(d,rep(z+.95,.475),.007,.008),d)
    return d
def p_most(p,n):
    X=p[...,0];y=p[...,1];z=p[...,2]; c,g=metal(p,n,(196,200,202),.84,3,.12); k=(X<-.40)&(y<1.42); c,g=mezcla(c,g,k,BLA,.42); c,g=mezcla(c,g,k&(np.abs(rep(z+.95,.475))<.004),C(70,70,70),.2); c,g=mezcla(c,g,(X>.40)&(X<.80)&(y<1.24),C(150,46,38),.3); m=(X>.7)&(y>1.29); c,g=mezcla(c,g,m&(y<1.36),C(40,42,46),.3); return mezcla(c,g,m&(y>1.65),ROJ,.44)
def toldo(p,f=True):
    """el costado levantado: pivota en el origen y sale hacia +x; debajo, la tela de rayas"""
    X=p[...,0];y=p[...,1];z=p[...,2]; d=caja(p,(.48,0,0),(.49,.016,1.21),.01); 
    if f: d=np.where(y>0,surco(d,caja2(X-.48,z,.42,1.12,.03),.008,.007),d)
    on=.020*np.abs(np.sin(z*math.pi/.20)); fa=np.maximum(np.maximum(np.abs(X-.965-.02*np.sin(z*math.pi/.10)*ss(0,-.2,y))-.008,np.abs(z)-1.20),np.maximum(y,-.17+on*-1.6-y)); return np.minimum(d,fa)
def p_toldo(p,n): X=p[...,0];y=p[...,1];z=p[...,2]; c,g=chapa(p,n,OLI,.2,.05,.4,5,-9,-8); c,g=mezcla(c,g,(n[...,1]<-.3),BLA*.95,.3); k=(X>.945); r=(np.floor(z/.10+50)%2)>0; t=tela(p,n,ROJ,3); w=tela(p,n,BLA,4); q=np.where(r[...,None],t[0],w[0]); return np.where(k[...,None],q,c),np.where(k,.1,g)
BOT=[(.0,0),(.030,.0),(.034,.02),(.034,.13),(.022,.175),(.012,.205),(.012,.245),(.015,.246),(.015,.262),(0,.262)]
LAT=[(0,0),(.028,0),(.033,.008),(.033,.112),(.027,.122),(0,.122)]
if __name__=='__main__':
    E=1.30; v=Vehiculo('bebidas',E,1536); f0=lambda f:(lambda p:f(p,False)); T=lambda pts,r,c=(.07,.07,.07),g=.3,l=6,pa='caja':v.tubo(pa,pts,r,c,g,l)
    v.pon('caja',f0(carro),(-.98,.34,ZT-.05),(.98,2.56,2.04),.0185,8200,pinta,carro,1.2,dentro=lambda p:(np.minimum(sala(p),cabi(p))<.02)&(bulto_(p)<-.015),ao=.12,pd=.5)
    v.pon('caja',morro,(-.93,.36,ZT-.12),(.93,1.04,2.12),.0125,900,p_morro,None,.85,ao=.04)
    v.pon('puesto',f0(mostrador),(-.86,.52,-2.0),(1.16,2.0,.46),.0165,1400,p_most,mostrador,.75,ao=.08)
    v.pon('caja',lambda p:np.minimum.reduce([caja(esp(p),(.40,.40,-.10),(.045,.07,1.95),.01),cil(p,(-.80,RR,ZR[0]),(.80,RR,ZR[0]),.04),cil(p,(-.80,RR,ZR[1]),(.80,RR,ZR[1]),.05),caja(p,(-.3,.36,-.3),(.22,.12,.35),.04)]),(-.84,.22,-2.1),(.84,.50,1.9),.018,500,lambda p,n:chapa(p,n,C(44,42,40),.7,.5,.2,3,.1,.5),None,.3)
    # cristales
    N_=9; xs=np.linspace(-.75,.75,N_+1); P=[];t=[]
    for y in(1.17,1.36,1.55,1.74,1.93):
        for x in xs: P.append((x*(1-.05*(y-1.17)/.76),y,float(frente(np.array([y],F))[0])-.06*(abs(x)/.9)**4-.025))
    for i in range(4):
        for j in range(N_): a=i*(N_+1)+j; t+=[[a,a+1,a+N_+1],[a+1,a+N_+2,a+N_+1]]
    Nn=[(0,.6,.8)]*len(P); v.malla('cristal',P,Nn,v._orienta(P,Nn,t),(.55,.62,.62),.3)
    for s in(1,-1): cristal(v,'cristal',bulto_,'x',(.70,1.66),(1.15,1.90),vl,7,desde=1.2,sentido=s,hunde=.014); T([(s*.90,1.26,1.60),(s*1.08,1.34,1.66),(s*1.08,1.62,1.62),(s*.88,1.74,1.32)],.010)
    for s in(1,-1): v.pon('caja',lambda p,s=s:caja(p,(s*1.09,1.47,1.665),(.075,.14,.022),.025),(s*1.09-.1,1.30,1.61),(s*1.09+.1,1.64,1.72),.012,160,lambda p,n:mezcla(*lleno(p,NEG,.3),p[...,2]<1.655,C(204,212,216),.96),None,.55,ao=.02)
    for a in(-.38,.30): T([(a,1.13,1.90),(a+.16,1.60,1.565)],[.010,.006])
    # el toldo y sus brazos
    v.pon('toldo',f0(toldo),(-.03,-.22,-1.24),(1.02,.05,1.24),.0125,900,p_toldo,toldo,.8,ao=.05)
    for zz in(-1.86,.36): T([(.90,1.62,zz),(1.72,2.47,zz)],[.014,.010],(.7,.72,.74),.88,6); T([(.90,1.62,zz),(1.30,2.03,zz)],.019,(.12,.12,.12),.3,6)
    v.tubo('luz_tubo',[(.10,2.385,-1.7),(.10,2.385,.2)],.020,(1.,.97,.86),.4,6); v.tubo('luz_tubo',[(.55,2.385,-1.7),(.55,2.385,.2)],.020,(1.,.97,.86),.4,6)
    # las botellas y las latas
    R=np.random.default_rng(5); CO=[(.80,.22,.08),(.10,.42,.16),(.94,.62,.06),(.36,.10,.05),(.10,.28,.66),(.86,.30,.52),(.92,.90,.80)]
    for yy in(1.402,1.635,1.945):
        for i in range(15 if yy>1.5 else 13): z=-1.78+i*.135; k=(i//3+int(yy*7))%7; torno_malla(v,'puesto',BOT,(-.655+.02*R.uniform(-1,1),yy,z),6,CO[k],.47,giro=R.random(),col2=(.94,.92,.86),y2=(.05,.11) if i%3 else (.246,.262))
    for i in range(13):
        k=i%5
        if i<6: torno_malla(v,'puesto',LAT,(1.05-.07*(i%2),1.284,-.96+i*.052),7,CO[(i//2)%5],.47,col2=(.80,.80,.82),y2=(.115,.13))
    for i in range(3): torno_malla(v,'puesto',LAT,(1.02,1.284+.123,-.93+i*.075),7,CO[(i+2)%5],.47,col2=(.80,.80,.82),y2=(.115,.13))
    for i in range(5): torno_malla(v,'puesto',BOT,(1.02-.05*(i%2),1.284,.02+i*.078),7,CO[i],.47,giro=i,col2=(.94,.92,.86),y2=(.05,.11))
    for zz,q in((-1.62,(.92,.14,.16)),(-1.32,(.20,.55,.86))): torno_malla(v,'puesto',[(.0,0),(.088,0),(.088,.24),(.080,.25),(0,.25)],(.86,1.37,zz),10,q,.47); torno_malla(v,'cristal_claro',[(.098,0),(.098,.31)],(.86,1.37,zz),12,(.6,.7,.7),.3)
    for i,(a,b,q) in enumerate(((.98,-1.02,(.93,.50,.06)),(1.05,-1.06,(.93,.50,.06)),(1.01,-1.10,(.94,.80,.12)),(1.015,-1.055,(.90,.46,.05)))): torno_malla(v,'puesto',[(0,-.036),(.026,-.026),(.037,0),(.026,.026),(0,.036)],(a,1.322+(.055 if i==3 else 0),b),7,q,.3)
    # el que vende: gorro de papel, camisa de rayas y delantal
    def gorro(q,f): d=np.maximum(np.maximum(np.abs(q[...,0])/1.-.022-.32*np.clip(.165-q[...,1],0,1),np.abs(q[...,2]+.005)-.125+.25*np.clip(q[...,1]-.07,0,1)),np.maximum(q[...,1]-.165,.070-q[...,1])); return d*.8
    def p_gorro(q,n): c,g=lleno(q,BLA,.1); return mezcla(c,g,np.abs(q[...,1]-.088)<.010,ROJ,.1)
    def rayas(q,n,c,g): return mezcla(c,g,(np.floor(q[...,0]/.022+100)%2)>0,ROJ*V(.95,.9,.9),.03)
    J,cab,mi=de_pie(.22,.56,-.42,[(.33,1.62,.30),(-.27,.985,.40)],math.pi/2,man=[((.0,1,.15),(0,.1,1),.15,.16),((.0,-.1,1),(0,-1,0),.5,.10)])
    ca=Cara(.50,(212,160,126),(44,32,26),barba=.3,sonrisa=1.,dientes=.9,corte=.15)
    civil(v,'vendedor','cabeza',J,cab,ca,BLA,C(46,48,58),mira=mi,mas=[(gorro,p_gorro)],manga=.75,delantal=C(222,224,216),dibujo=rayas,caras=3600,peso=.6,gordo=.7,ancho=1.05,hi=(.13,.20,.17))
    VO=(-.40,1.20,1.36); VE=(0,.86,-.50); v.pon('caja',lambda p:np.minimum.reduce([volante(p,VO,VE,.20,.014),caps(p,VO,(-.40,.72,1.62),.024),caja(p,(0,1.10,1.62),(.80,.09,.14),.05),u(caja(p,(-.40,.90,.92),(.24,.08,.23),.05),caja(gira(p,'x',.12,(0,.95,.70)),(-.40,1.20,.70),(.23,.30,.06),.05),.04),caja(p,(0,.62,1.25),(.80,.03,.62),.01)]),(-.84,.56,.60),(.84,1.56,1.90),.0135,1100,lambda p,n:mezcla(*lleno(p,C(50,50,50),.25),(p[...,2]<1.2)&(p[...,1]>.7),C(92,70,48),.2),None,.4)
    MU,BA=manos_volante(VO,VE,.20,.014,.15); J2,cab2=sentado(-.40,1.03,.86,MU,[(-.28,.72,1.42),(-.52,.72,1.42)],echado=.06,barra=BA,muslo=.42,pierna=.36,abre=.03)
    civil(v,'chofer','cabeza2',J2,cab2,Cara(.70,(198,146,116),(120,116,112),barba=.6,corte=.1),C(110,130,150),C(60,56,50),mas=[(gorra,lambda q,n:pinta_gorra(C(70,84,60),q,n))],manga=1.0,caras=2200,caras_c=1800,peso=.42,gordo=.8,ancho=1.06)
    pon_rueda(v,'rueda',RR,.185,.205,C(196,198,196),2600,1.1,agujeros=8,h=.0095)
    o=lambda c:(lambda q:q+np.array(c)*E); HT=(.90,2.265,-.75); s_,c_=math.sin(.24),math.cos(.24); v.guarda(lejos=2600,poses={'cabeza':o(cab),'cabeza2':o(cab2),'toldo':lambda q:q@np.array([[c_,s_,0],[-s_,c_,0],[0,0,1]])+np.array(HT)*E,'rueda':[o((s*.80,RR,z)) for s in(1,-1) for z in ZR]}); print('cabeza',[round(a*E,4) for a in cab],'cabeza2',[round(a*E,4) for a in cab2],'toldo',[round(a*E,4) for a in HT])
