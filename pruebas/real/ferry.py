#!/usr/bin/env python3
"""El Correo de las Dunas (diseño propio): ferry enorme con garaje, tres cubiertas, chimenea y la proa que se abre"""
from orugas import *
BL=C(236,238,238); AZ=C(18,62,128); TU=C(28,160,176); NA=C(238,112,28); RJ=C(140,34,30); VE=C(58,104,78)
# en metros de juego: 15.5 de largo, 4.9 de ancho, 7.6 de alto
ZP,ZB=-7.4,7.9
def wz(z,y=2.): f=np.clip((y-.2)/2.6,0,1); return it(z,[-7.6,-6.2,-3.,2.,4.4,6.2,7.4,8.1],[2.18,2.36,2.42,2.42,2.28,1.62,.82,.16])*(1-(1-f)*(.10+.25*ss(3.,7.,z)))
def gz(z): return 3.02+.62*ss(4.6,7.6,z)
def casco(p,f=True):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; d=(x-wz(z,y))*.9; pr=z-(7.35+.30*(y-.6)*.9); d=np.maximum(d,pr*.8); d=np.maximum(d,np.maximum(ZP-z,np.maximum(y-gz(z),.16+.5*ss(6.,8.,z)-y))); d=u(d,np.maximum(np.abs(x-wz(z,2.35)-.0)-.05,np.maximum(np.abs(y-2.34)-.055,np.maximum(z-6.6,ZP+.05-z))),.02)
    # amurada hueca en proa y garaje abierto a popa
    d=res(d,np.maximum(np.maximum(x-wz(z,y)+.09,2.98-y),np.maximum(3.9-z,pr+.12)),.01); d=res(d,caja(p,(0,1.42,-6.2),(1.72,.86,2.4),.05),.01)
    if f:
        d=surco(d,np.where(y<3,rep(z,1.55),9.),.012,.008); d=surco(d,np.where((y>.5)&(y<2.9),rep(y-.15,.62),9.),.010,.006)
        d=np.where((x>1.),res(d,np.maximum(np.hypot(rep(z,.62)*1.,y-1.86)-.115,np.abs(z-.4)-4.6),.004),d); d=np.where((x>1.),bulto(d,np.where(np.abs(z-.4)<4.7,np.hypot(rep(z,.62),y-1.86)-.135,9.),.028,.012),d)
        d=res(d,elip(esp(p),(1.35,2.05,6.55),(.35,.20,.22)),.01)
    return d
def p_casco(p,n):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; c,g=chapa(p,n,BL,.45,.30,.42,3,.2,3.2); lat=np.abs(n[...,1])<.75
    def cp(col,s): q=chapa(p,n,col,.5,.35,.42,s,.2,3.2); return q[0]
    on=1.18+.34*np.sin(z*.42+.9)+.20*ss(2.,7.,z); c,g=mezcla(c,g,lat*ss(.012,-.012,y-on),cp(AZ,4)); c,g=mezcla(c,g,lat*ss(.012,-.012,np.abs(y-on-.10)-.045),cp(TU,5)); c,g=mezcla(c,g,lat*ss(.012,-.012,np.abs(y-on-.22)-.025),cp(NA,6)); c,g=mezcla(c,g,(y<.46)&lat,cp(RJ,7)); c,g=mezcla(c,g,lat*(np.abs(y-.47)<.016),C(236,236,230),.3)
    c,g=mezcla(c,g,(n[...,1]>.6)&(y>2.85),VE*(.8+.35*fbm(p,4,3))[...,None],.10); de=(x<1.78)&(y>.5)&(y<2.33)&(z<-3.75)&(n[...,2]>-.3); c,g=mezcla(c,g,de,C(84,88,92)*(.6+.5*fbm(p,2,2))[...,None],.15); c,g=mezcla(c,g,de*(y<.62)*(np.abs(rep(p[...,0]-.82,1.64))<.04),C(236,200,40),.2)
    rx=np.where(p[...,0]>0,-z,z); sg=np.where(p[...,0]>0,-1,1); c,g=mezcla(c,g,lat*(x>1.)*rotulo(rx,y,'DUNAS FERRY',.52,sg*.30,2.62),AZ,.42); c,g=mezcla(c,g,lat*(x>1.)*rotulo(rx,y,'CORREO DE LAS DUNAS',.17,sg*5.35,3.12-.0),AZ,.42)*1 if False else (c,g)
    ve=lat*(x>1.)*(np.abs(z-.4)<4.7)*(np.hypot(rep(z,.62),y-1.86)<.112); c,g=mezcla(c,g,ve,C(26,40,54),.52); c,g=mezcla(c,g,lat*(x>1.)*(np.abs(z-.4)<4.75)*(np.abs(np.hypot(rep(z,.62),y-1.86)-.135)<.022),C(196,178,120),.75)
    c,g=mezcla(c,g,(elip(esp(p),(1.35,2.05,6.55),(.38,.23,.25))<.02),C(30,30,34),.2); at=(n[...,2]<-.6)&(z<-7.3); c,g=mezcla(c,g,at*rotulo(-p[...,0],y,'EL CORREO DE LAS DUNAS',.20,0,2.72),AZ,.42); c,g=mezcla(c,g,at*rotulo(-p[...,0],y,'PUERTO POLVO',.12,0,2.50),AZ,.42); return c,g
def ventanas(a,b,y0,h,paso,w): return caja2(rep(a,paso),b-y0,w,h,.05)
CU=[(3.00,1.22,2.20,-6.5,4.5,.62,1.05),(4.22,1.12,2.02,-5.6,3.9,.56,.95)]          # (suelo, alto, medio ancho, z0, z1)
def super_(p,f=True):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; d=9.
    for y0,h,w,a,b,_,_ in CU:
        q=ext(poli(z,y,[(a,y0),(b,y0),(b-.28,y0+h),(a+.05,y0+h)],.03),p[...,0],w,.05); d=np.minimum(d,q); d=np.minimum(d,caja(p,(0,y0+h+.02,(a+b)/2-.18),(w+.16,.045,(b-a)/2+.10),.02))
        if f: d=np.where((x>w-.1)&(np.abs(z-(a+b)/2)<(b-a)/2-.45)&(np.abs(y-y0-h/2)<h*.45),d+.03*ss(.012,-.012,ventanas(z,y,y0+h*.56,h*.24,.70,.25)),d); d=np.where((z>b-.6)&(x<w-.12),d+.03*ss(.012,-.012,ventanas(p[...,0],y,y0+h*.58,h*.22,.58,.21)),d)
    # puente de mando con sus alerones
    q=ext(poli(z,y,[(.6,5.34),(3.55,5.34),(3.95,5.75),(3.62,6.32),(.7,6.32)],.04),p[...,0],1.66,.06); d=np.minimum(d,q); d=np.minimum(d,ext(poli(z,y,[(2.2,5.36),(3.3,5.36),(3.45,5.75),(3.30,6.10),(2.2,6.10)],.04),p[...,0],2.46,.05)); d=np.minimum(d,caja(p,(0,6.36,2.2),(1.80,.05,1.62),.03))
    if f: d=np.where((z>3.3)&(y>5.6)&(y<6.28),d+.03*ss(.012,-.012,caja2(rep(p[...,0]+.24,.48),y-5.99,.20,.20,.03)),d); d=np.where((x>1.6)&(z<3.2)&(z>.9)&(y>5.6),d+.03*ss(.012,-.012,caja2(rep(z,.62),y-5.95,.24,.18,.03)),d)
    d=np.minimum(d,caja(p,(0,5.62,-1.9),(1.2,.30,2.1),.05)); return d
def p_super(p,n):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; c,g=chapa(p,n,BL*1.02,.35,.22,.42,8,3.,6.5); cr=C(24,46,66); ve=0.
    for y0,h,w,a,b,_,_ in CU:
        ve=np.maximum(ve,(np.abs(n[...,0])>.5)*(x>w-.12)*(np.abs(z-(a+b)/2)<(b-a)/2-.45)*ss(.004,-.004,ventanas(z,y,y0+h*.56,h*.24,.70,.25))*(np.abs(y-y0-h/2)<h*.45)); ve=np.maximum(ve,(n[...,2]>.5)*(z>b-.6)*(x<w-.12)*ss(.004,-.004,ventanas(p[...,0],y,y0+h*.58,h*.22,.58,.21))*(np.abs(y-y0-h/2)<h*.45)); c,g=mezcla(c,g,(np.abs(y-y0-h*.14)<.05)&(np.abs(n[...,1])<.5),TU,.4)
        c,g=mezcla(c,g,(n[...,1]>.7)&(np.abs(y-y0-h-.06)<.05),VE*(.8+.35*fbm(p,4,3))[...,None],.10)
    ve=np.maximum(ve,(n[...,2]>.3)*(z>3.3)*(y>5.6)*(y<6.28)*ss(.004,-.004,caja2(rep(p[...,0]+.24,.48),y-5.99,.20,.20,.03))); ve=np.maximum(ve,(np.abs(n[...,0])>.5)*(x>1.6)*(z<3.2)*(z>.9)*(y>5.6)*ss(.004,-.004,caja2(rep(z,.62),y-5.95,.24,.18,.03)))
    lu=ve*(ruido(np.stack([np.round(p[...,0]/.58)*3.1,np.round(y/1.1)*2.3,np.round(z/.70)*1.7],-1),1.,4)>.62); c,g=mezcla(c,g,ve,cr*(.8+.7*fbm(p,1.2,3))[...,None],.56); c,g=mezcla(c,g,lu*.75,C(250,206,120),.5); return mezcla(c,g,(np.abs(y-5.47)<.045)&(np.abs(n[...,1])<.5)&(z>.5),NA,.42)
def chimenea(p,f=True):
    y=p[...,1]; q=p-V(0,0,-2.3); pr=ext(poli(q[...,2],y,[(-1.05,5.85),(1.0,5.85),(.62,7.45),(-1.20,7.62)],.10),p[...,0],.66,.22); d=pr
    for s in(1,-1): d=np.minimum(d,cil(p,(s*.24,7.3,-2.55),(s*.24,7.86,-2.68),.13,.01))
    if f: d=np.where((q[...,2]<-.7)&(y<7.),d+.02*ss(.3,.8,np.abs(np.sin(y*math.pi/.13)))*(np.abs(p[...,0])<.4),d)
    return d
def p_chim(p,n):
    y=p[...,1]; c,g=chapa(p,n,AZ,.3,.15,.42,5,5.8,7.6); c,g=mezcla(c,g,np.abs(y-7.08)<.10,NA,.42); c,g=mezcla(c,g,y>7.42,C(24,24,26),.2); z=np.where(p[...,0]>0,-(p[...,2]+2.35),p[...,2]+2.35); la=np.abs(n[...,0])>.6
    s=np.hypot(z,y-6.62); c,g=mezcla(c,g,la*(s<.34),C(248,206,70),.42); c,g=mezcla(c,g,la*(s<.36)*(y<6.58+.06*np.sin(z*11.)),C(240,240,238),.42); return mezcla(c,g,la*(s<.38)*(y<6.46+.06*np.sin(z*11.+1.)),TU,.42)
def botes(p):
    e=esp(p); d=9.
    for z0 in(-3.6,-1.2,1.2): q=e-V(2.20,4.78,z0); k=elip(q,(0,.0,0),(.24,.24,.86)); k=np.maximum(k,-q[...,1]*-1.-.10); d=np.minimum(d,k); d=np.minimum(d,np.maximum(elip(q,(0,.08,0),(.20,.17,.78)),.05-q[...,1]))
    return d
AB=[(-.80,.57,-6.25,C(196,40,34),0),(.80,.57,-6.40,C(232,226,206),1),(-.80,.57,-4.70,C(48,104,170),1),(.80,.57,-4.85,C(238,186,52),0)]
def coche1(q,tipo,f=True):
    """utilitario pequeño (0) o furgonetilla (1): largo 1.36"""
    x=np.abs(q[...,0]);y=q[...,1];z=q[...,2]; pf=[(-.68,.12),(-.68,.42),(-.60,.50),(.22,.46),(.60,.40),(.68,.30),(.68,.12)]; te=[(-.60,.46),(-.46,.74),(.02,.76),(.30,.44)] if tipo==0 else [(-.64,.46),(-.62,.82),(.10,.83),(.36,.43)]
    d=ext(poli(z,y,pf,.04),q[...,0],.41,.06); d=u(d,ext(poli(z,y,te,.03),q[...,0],.385-.16*np.clip(y-.46,0,1),.05),.02)
    for zz in(-.42,.42): d=res(d,np.maximum(np.hypot(z-zz,y-.13)-.155,.26-x),.008); d=np.minimum(d,np.maximum(np.hypot(z-zz,y-.13)-.130,np.abs(x-.335)-.055))
    d=np.minimum(d,caja(esp(q),(0,.19,-.70),(.38,.045,.03),.015))
    if f: d=np.where((y<.45)&(x>.3),surco(d,np.minimum(np.abs(z-.18),np.abs(z+.24)),.005,.006),d); d=np.where(z<-.45,surco(d,caja2(x,y-.42,.30,.30,.05),.006,.006),d)
    return d
def _loc(p,i): x,y,z,_,t=AB[i]; return p-V(x,y,z),t
def coches(p,f=True): return np.minimum.reduce([coche1(*_loc(p,i),f) for i in range(4)])
def p_coche(q,n,k,t):
    x=np.abs(q[...,0]);y=q[...,1];z=q[...,2]; a,b=chapa(q,n,AB[k][3],.4,.15,.50,k,.0,.7); vi=(y>.49)&(y<(.70 if t==0 else .77))&(np.abs(n[...,1])<.75); ma=(np.abs(z+.24)<.022)&(x>.2)|((x>.30)&(np.abs(n[...,2])>.55)); a,b=mezcla(a,b,vi&~ma,C(26,40,52),.55); a,b=mezcla(a,b,(z<-.6)&(np.abs(y-.34)<.045)&(x>.26),C(210,30,24),.5); a,b=mezcla(a,b,(z>.6)&(np.hypot(x-.30,y-.32)<.055),C(250,244,214),.5); a,b=mezcla(a,b,(z<-.67)&(np.abs(y-.30)<.035)&(x<.13),C(240,240,232),.4); a,b=mezcla(a,b,(np.abs(y-.19)<.047)&(np.abs(z)>.64),C(60,62,66),.35); r=np.minimum(np.hypot(z-.42,y-.13),np.hypot(z+.42,y-.13)); a,b=mezcla(a,b,(r<.136)&(x>.27),C(24,24,25),.15); return mezcla(a,b,(r<.075)&(x>.3),C(186,188,190),.7)
def p_coches(p,n):
    i=np.argmin(np.stack([coche1(*_loc(p,k),False) for k in range(4)]),0); c,g=lleno(p,C(200,200,200),.5)
    for k in range(4):
        m=i==k; q,t=_loc(p,k); a,b=p_coche(q,n,k,t); c[m]=a[m]; g[m]=b[m]
    return c,g
def gente(v):
    """pasajeros de bulto, en las barandillas"""
    r=np.random.default_rng(7); CO=[(.86,.24,.20),(.20,.42,.74),(.95,.80,.24),(.92,.92,.90),(.24,.58,.36),(.80,.44,.68),(.30,.30,.36),(.94,.52,.20)]; PI=[(.86,.66,.52),(.72,.50,.36),(.93,.76,.64),(.46,.30,.21)]
    S=[(s*(CU[0][2]-.10+.13),4.27,z,s*math.pi/2) for s in(1,-1) for z in(-5.9,-5.45,-4.9,3.0,3.45)]+[(x,5.41,-5.35,math.pi) for x in(-1.6,-1.15,-.5,.1,.75,1.4)]+[(x,4.27,-6.42,math.pi) for x in(-1.7,-.9,.3,1.5)]+[(x,3.0,5.5+.25*(x>0),0) for x in(-1.1,-.5,.1,.8)]
    from choque import bola_malla
    for i,(x,y,z,a) in enumerate(S):
        co=CO[int(r.integers(8))];pi=PI[int(r.integers(4))];h=r.uniform(.92,1.06)*1.0; pt=(np.array(CO[int(r.integers(8))])*.5).tolist(); s_,c_=math.sin(a),math.cos(a)
        torno_malla(v,'caja',[(.085,0),(.105,.42*h),(.12,.46*h)],(x,y,z),6,pt,.1); torno_malla(v,'caja',[(.125,.44*h),(.145,.70*h),(.13,.80*h),(.045,.86*h)],(x,y,z),6,co,.1); bola_malla(v,'caja',(x,y+.96*h,z),.105,pi,6,4)
        bola_malla(v,'caja',(x-.025*s_,y+.99*h,z-.025*c_),.108,[(.16,.11,.08),(.42,.28,.14),(.10,.09,.09),(.80,.66,.38)][int(r.integers(4))],6,3,.1,1) if i%4 else torno_malla(v,'caja',[(.20,.98*h),(.10,1.0*h),(.09,1.09*h),(.0,1.10*h)],(x,y,z),7,(.90,.80,.54),.1)
        if i%5==2: v.tubo('caja',[(x+.12*c_,y+.72*h,z-.12*s_),(x+.20*c_,y+.92*h,z-.20*s_),(x+.16*c_,y+1.16*h,z-.16*s_)],.028,pi,.1,4)
if __name__=='__main__':
    v=Vehiculo('ferry',1.,2048); f0=lambda f:(lambda p:f(p,False)); T=lambda pts,r,c=(.92,.92,.92),g=.4,l=5,pa='caja':v.tubo(pa,pts,r,c,g,l)
    # el morro se parte: de z=5.35 para delante sube
    ZC=5.30; ab=lambda p:np.maximum(casco(p,False),p[...,2]-ZC); abf=lambda p:np.maximum(casco(p),p[...,2]-ZC); mo=lambda p:np.maximum(casco(p,False),ZC+.02-p[...,2]); mof=lambda p:np.maximum(casco(p),ZC+.02-p[...,2])
    hueco=lambda p:np.maximum(caja(p,(0,1.42,5.0),(1.30,.90,1.9),.05),(np.abs(p[...,0])-wz(p[...,2],p[...,1])+.13)*.9)
    v.pon('caja',lambda p:res(ab(p),hueco(p),.01),(-2.62,.10,-7.55),(2.62,3.75,5.42),.042,4600,lambda p,n:mezcla(*p_casco(p,n),(np.abs(p[...,0])<1.34)&(p[...,1]>.5)&(p[...,1]<2.34)&(p[...,2]>3.05),C(84,88,92)*(.55+.5*fbm(p,2,2))[...,None],.15),lambda p:res(abf(p),hueco(p),.01),.30,ao=.30)
    v.pon('morro',lambda p:res(mo(p),hueco(p),.01),(-2.62,.10,5.22),(2.62,3.80,8.55),.034,1900,lambda p,n:mezcla(*p_casco(p,n),(np.abs(p[...,0])<1.34)&(p[...,1]>.5)&(p[...,1]<2.34)&(p[...,2]<6.92)&((n[...,2]<.3)|(p[...,2]<6.6))&(np.abs(p[...,0])<wz(p[...,2],p[...,1])-.08),C(96,100,104)*(.55+.5*fbm(p,2,2))[...,None],.15),lambda p:res(mof(p),hueco(p),.01),.34,ao=.30)
    v.pon('caja',f0(super_),(-2.62,2.94,-6.75),(2.62,6.46,4.75),.036,5200,p_super,super_,.36,ao=.25)
    v.pon('caja',f0(chimenea),(-.95,5.75,-3.75),(.95,7.95,-1.0),.028,900,p_chim,chimenea,.50,ao=.15)
    v.pon('caja',botes,(-2.50,4.50,-4.6),(2.50,5.06,2.2),.022,1100,lambda p,n:mezcla(*lleno(p,C(238,96,24),.35),p[...,1]>4.80,C(240,238,230),.3),None,.42)
    v.pon('rampa',lambda p:caja(p,(0,0,.95),(1.24,.045,.95),.02),(-1.32,-.10,-.06),(1.32,.10,1.98),.02,220,lambda p,n:mezcla(*vieja(p,n,C(92,96,100),4,.5,.5,.4,-1,1),(np.abs(p[...,0])>1.08)&(((p[...,0]+p[...,2])%.30)<.15),C(240,200,30),.3),None,.36)
    v.pon('caja',lambda p:np.minimum(caja(p,(0,.60,-7.95),(1.55,.05,.62),.02),caja(p,(0,.60,-7.4),(1.66,.08,.10),.02)),(-1.8,.45,-8.65),(1.8,.75,-7.2),.024,260,lambda p,n:mezcla(*vieja(p,n,C(92,96,100),4,.5,.5,.4,-1,1),(p[...,2]<-8.40)&(((p[...,0]+p[...,2])%.30)<.15),C(240,200,30),.3),None,.36)
    # barandillas
    W=(.94,.95,.95); B=lambda pts,h=.55,paso=.75:barandilla(v,'caja',pts,h,W,.017,paso,4)
    w0,w1=CU[0][2]+.12,CU[1][2]+.12; B([(w0,4.26,4.05),(w0,4.26,-6.45),(-w0,4.26,-6.45),(-w0,4.26,4.05),(w0,4.26,4.05)]); B([(w1,5.40,.5),(w1,5.40,-5.6),(-w1,5.40,-5.6),(-w1,5.40,.5)]); B([(2.24,3.04,-6.5),(2.10,3.04,-7.30),(-2.10,3.04,-7.30),(-2.24,3.04,-6.5)])
    for s in(1,-1):
        for z0 in(-3.6,-1.2,1.2):
            for q in(-.6,.6): T([(s*2.02,5.36,z0+q),(s*2.10,5.62,z0+q),(s*2.26,5.62,z0+q),(s*2.26,5.0,z0+q)],.030,(.90,.90,.90))
    T([(0,6.38,1.5),(0,8.15,1.35)],[.06,.03]); T([(-.7,7.35,1.41),(.7,7.35,1.41)],.022); T([(-.45,7.75,1.38),(.45,7.75,1.38)],.018); torno_malla(v,'caja',[(.0,0),(.26,.02),(.26,.18),(.12,.32),(0,.34)],(.95,6.42,1.2),10,(.95,.95,.95),.4); T([(0,3.6,6.2),(0,4.6,6.15)],.03,pa='morro'); T([(0,8.1,1.35),(0,6.2,-1.25)],.008,(.2,.2,.2)); T([(0,8.1,1.35),(0,3.62,7.2)],.008,(.2,.2,.2)) if False else None
    v.malla('caja',[(0,3.62,-7.35),(0,4.75,-7.75)],[(1,0,0)]*2,[[0,1,1]],(.9,.9,.9),.3) if False else T([(0,3.04,-7.28),(0,4.55,-7.62)],.022)
    gente(v)
    # coches en el garaje, mirando hacia proa
    v.pon('caja',lambda p:coches(p,False),(-1.40,.52,-7.10),(1.40,1.42,-3.95),.020,2300,p_coches,coches,.62,ao=.10)
    v.pon('coche',lambda q:coche1(q,0,False),(-.50,-.06,-.80),(.50,.86,.74),.018,900,lambda q,n:p_coche(q,n,2,0),lambda q:coche1(q,0),.85,ao=.08)
    # radar y hélices
    caja_malla(v,'radar',(0,0,0),(.62,.05,.06),(.94,.94,.94),.4); v.tubo('radar',[(0,-.18,0),(0,0,0)],.04,(.8,.8,.8),.4,5)
    o=lambda *c:(lambda q:q+np.array(c)); v.guarda(lejos=4200,poses={'coche':[],'morro':o(0,0,0),'rampa':lambda q:np.stack([q[:,0],.62+q[:,2],5.15-q[:,1]],1),'radar':o(0,7.0,1.43)})
