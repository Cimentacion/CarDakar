"""Moto oruga de 1938: una sola oruga ancha por el centro, dentro de un casco de chapa crema con rejillas; piloto de cazadora de cuero"""
from persona import *
CRE=C(182,170,140)
# ---- camino de la oruga (z,y): envolvente de las ruedas
RU=[(.80,.50,.40),(.40,.155,.125),(-.10,.155,.125),(-.62,.155,.125),(-.93,.375,.270)]
def camino(m=400,ex=0.):
    from scipy.spatial import ConvexHull
    P=np.array([(z+math.cos(a)*(r+ex),y+math.sin(a)*(r+ex)) for z,y,r in RU for a in np.linspace(0,math.tau,120,endpoint=False)]); H=P[ConvexHull(P).vertices]; H=np.vstack([H,H[:1]]); L=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(H,axis=0),axis=1))]); s=np.linspace(0,L[-1],m,endpoint=False); return np.stack([np.interp(s,L,H[:,0]),np.interp(s,L,H[:,1])],1),L[-1]
HU,LARGO=camino(90)
def dh(z,y): return poli(z,y,HU)
PER=curva([(1.02,.17),(1.20,.40),(1.265,.62),(1.20,.835),(1.02,.945),(.70,.985),(.12,1.035)],6)+[(-.10,1.03),(-.16,.80),(-.95,.80),(-1.24,.70),(-1.30,.52),(-1.16,.34),(-.78,.115),(.86,.115)]
def casco_d(p):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; w=.205-.018*ss(.80,1.02,y)-.03*ss(.95,1.25,z)-.015*ss(-1.0,-1.3,z); d2=poli(z,y,PER,.02); d=ext(d2,x,w,.035); to=elip(np.stack([x,y,z],-1),(0,.95,.42),(.150,.125,.62)); return u(d,to,.05)
def tapa1(z,y): return np.maximum(np.sqrt(((z-.02)/1.05)**2+(y-.52)**2)-.235,-9)
def tapa2(z,y): return poli(z,y,[(-.50,.70),(-1.02,.70),(-1.10,.52),(-.98,.38),(-.50,.36)],.02)
def boca(z,y): return poli(z,y,[(.46,.78),(.56,.80),(.60,.66),(.52,.42),(.38,.36),(.44,.56)],.02)
def pild(z,y,zs,yc,a,b):
    d=9.
    for zz in zs: t=np.clip(y-yc,-a,a); d=np.minimum(d,np.sqrt((z-zz)**2+(y-yc-t)**2)-b)
    return d
TOR=((.36,.68),(.62,.69),(.85,.70),(1.05,.70),(.20,.32),(-.30,.30),(-.55,.78),(-1.15,.60),(-1.0,.30),(.62,.24),(.95,.33),(-.18,.52),(.20,.52),(.02,.72),(.88,.50),(.30,.90),(-.05,.95))
def casco(p,fino=True):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; d=casco_d(p); t1=tapa1(z,y);t2=tapa2(z,y); la=x>.12
    if fino:
        bu=.012*ss(.004,-.012,t1)+.006*ss(.004,-.010,t2)+.011*ss(.006,-.012,pild(z,y,(-.03,.045,.12,.195),.52,.060,.024))+.011*ss(.006,-.012,pild(z,y,(-.92,-.84,-.76,-.68),.56,.036,.022)); ma=poli(z,y,[(-.02,.74),(.30,.74),(.30,.88),(-.02,.90)],.004); d=np.where(la,surco(d-bu,ma,.006,.006),d); pl=y-it(z,[-1.3,-.2,.3,1.3],[.90,.80,.755,.745]); d=np.where(la&(z>-.14),surco(d-.006*ss(-.004,.004,pl),pl,.007,.007),d)
    ca=ext(dh(z,y)-.052,p[...,0],.158,.02); d=res(d,ca,.004); d=res(d,np.maximum(np.where(la,boca(z,y),9.),.12-x),.012)
    d=res(d,np.maximum(np.maximum(np.where(y>.70,np.sqrt(x*x+((y-.70)*.80)**2),x)-.152,y-.893),.985-z),.014); d=np.where((z>.9)&(y>.5),bulto(d,np.abs(np.where(y>.70,np.sqrt(x*x+((y-.70)*.80)**2),x)-.162),.010,.006),d)
    if fino:
        e=esp(p)
        for zz,yy in TOR: d=u(d,elip(e,(.212-.018*float(ss(.80,1.02,np.array(yy)))-.03*float(ss(.95,1.25,np.array(zz)))+(.012 if (zz-.02)**2/1.1+(yy-.52)**2<.05 else 0),yy,zz),(.012,.015,.015)),.002)
        d=u(d,cil(e,(.19,.50,.88),(.245,.50,.88),.024,.006),.004)
    return d
def pinta_casco(p,n):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; c,g=chapa(p,n,CRE,.55,.34,.36,4,.15,.75); la=x>.12; t=np.minimum(np.abs(tapa1(z,y)),np.abs(tapa2(z,y))); c,g=mezcla(c,g,la*ss(.02,.0,t)*.45,C(86,74,58),.1); c,g=mezcla(c,g,la*ss(.05,.0,np.abs(boca(z,y)))*.6,C(58,46,36),.1); den=(dh(z,y)<.062)&(x<.165); c,g=mezcla(c,g,den,C(38,34,30),.08)
    rx=np.where(p[...,0]>0,-z,z); s=np.where(p[...,0]>0,-1,1); c,g=mezcla(c,g,la*rotulo(rx,y,'Rastrillo',.060,s*.80,.835,fuente='/usr/share/fonts/truetype/dejavu/DejaVuSerif-BoldItalic.ttf')*.9,C(30,28,30),.3); c,g=mezcla(c,g,la*ss(.004,.001,np.abs(y-.793-.02*(rx-s*.80)))*(np.abs(rx-s*.80)<.14)*.9,C(30,28,30),.3)
    # churretes de aceite
    e=esp(p); to=np.zeros(len(p),F)
    for zz,yy in TOR: to=np.maximum(to,ss(.015,.011,np.sqrt((z-zz)**2+(y-yy)**2)))
    c,g=mezcla(c,g,to*la,C(150,146,136),.72)
    q=ss(.62,.80,fbm(p*V(14,.8,14),1.,8))*ss(.5,.2,y); return mezcla(c,g,q*.7,C(60,48,36),.3)
def ruedas(p,fino=True):
    d=9.; x=np.abs(p[...,0])
    for i,(z0,y0,r) in enumerate(RU):
        y=p[...,1]-y0; z=p[...,2]-z0; q=np.sqrt(y*y+z*z); a=np.arctan2(z,y); w=np.maximum(np.maximum(np.abs(q-(r-.028))-.022,x-.125),-9); w=np.minimum(w,np.maximum(q-r*.24,x-.13))
        if r>.2:
            for k in range(6): t=k*math.tau/6; w=np.minimum(w,np.maximum(np.abs(-y*math.sin(t)+z*math.cos(t))-.022,np.maximum(np.maximum(x-.045,q-r+.03),-(y*math.cos(t)+z*math.sin(t)))))
        else: w=np.minimum(w,np.maximum(x-.05,q-r+.03))
        d=np.minimum(d,w)
    return d
# zapata: origen en el camino, +y hacia fuera, avanza por z
NZ=34
def zapata(p,fino=True):
    x,y,z=np.abs(p[...,0]),p[...,1],p[...,2]; h=LARGO/NZ/2; d=caja(p,(0,.010,0),(.140,.008,h*.93),.004); d=u(d,caja(p,(0,.026,0),(.132,.013,h*.42),.006),.004); d=np.minimum(d,caja(esp(p),(.062,-.006,0),(.014,.012,h*1.04),.005))
    if fino: d=u(d,np.sqrt((x-.105)**2+(z)**2+(y-.040)**2)-.009,.002); d=surco(d,np.where(y>.035,x-.045,9.),.005,.004)
    return d
def pinta_zapata(p,n): c,g=metal(p,n,(140,128,112),.62,3,.8); return mezcla(c,g,(p[...,1]<.02)*.5,C(66,48,34),.2)
def mecanica(p,fino=True):
    d=caja(p,(0,.60,.12),(.10,.22,.30),.03); e=esp(p); d=np.minimum(d,tubo(e,curva([(.165,.80,.50),(.215,.70,.535),(.232,.55,.50),(.228,.42,.40),(.236,.335,.22),(.238,.300,-.02),(.238,.285,-.50),(.232,.285,-1.02)],5),.035)); 
    if fino: d=surco(d,np.where(e[...,0]>.2,np.abs(p[...,2]-.10),9.),.010,.004)
    d=np.minimum(d,caja(e,(.235,.40,-.24),(.075,.012,.19),.008)); return d
def pinta_mec(p,n): c,g=metal(p,n,(176,164,146),.70,5,.6); a=fbm(p,7,3); c,g=mezcla(c,g,ss(.42,.62,a)*.55,C(132,92,58),.4); y=p[...,1]; k=(np.abs(p[...,0])<.135); c,g=mezcla(c,g,k,C(44,40,36),.2); return mezcla(c,g,(np.abs(y-.40)<.02)&(p[...,2]<0)&(p[...,2]>-.45)&(np.abs(p[...,0])>.15),C(60,56,52),.12)
def sillin(p,fino=True):
    d=u(elip(p,(0,.865,-.47),(.170,.052,.150)),elip(p,(0,.868,-.30),(.075,.040,.13)),.05); d=res(d,elip(p,(0,.93,-.42),(.12,.03,.20)),.03); return np.minimum(d,cil(p,(0,.78,-.47),(0,.85,-.47),.05))
def delanto(p,fino=True):
    """carenado de la dirección, con su tapón y el soporte del manillar"""
    d2=poli(p[...,2],p[...,1],[(.34,1.02),(.20,1.16),(-.02,1.17),(-.10,1.02)],.012); d=ext(d2,np.abs(p[...,0]),.150-.0,.02); d=np.minimum(d,cil(p,(0,1.02,.50),(0,1.085,.50),.045,.008)); d=np.minimum(d,cil(p,(0,1.16,.06),(0,1.225,.03),.028)); return d
MA=[(-.40,1.19,-.135),(-.37,1.205,-.06),(-.24,1.235,.03),(0,1.225,.045),(.24,1.235,.03),(.37,1.205,-.06),(.40,1.19,-.135)]
# ---- piloto
pil=Cara(.48,(198,150,122),(36,26,20),barba=.25,corte=.55,iris=(66,60,50))
GI,GD=(.385,1.198,-.098),(-.385,1.198,-.098)
J=dict(pel=(0,.985,-.46),pec=(0,1.345,-.44),cue=(0,1.560,-.395),mira=(0,-.03,1),ho=[(.190,1.490,-.415),(-.190,1.490,-.415)],co=[(.365,1.275,-.345),(-.365,1.275,-.345)],mu=[(.392,1.225,-.172),(-.392,1.225,-.172)],ca=[(.100,.975,-.40),(-.100,.975,-.40)],ro=[(.262,.880,-.03),(-.262,.880,-.03)],to=[(.290,.490,-.215),(-.290,.490,-.215)],pie=[(.10,-.04,1),(-.10,-.04,1)],bar=[(GI,(.36,-.15,-.9),(.15,.75,-.55),1),(GD,(-.36,-.15,-.9),(-.15,.75,-.55),1)],rb=.017)
h=Persona(J,pil,(0,1.745,-.340),(-.10,-.10,1.),(0,1,.05),1.02)
def caz(p,f):
    d=h.tronco(p,.022)
    for k in(0,1): d=u(d,h.manga(p,k,1.88,.024),.03); w=caps(p,tuple(V(*J['co'][k])*F(.22)+V(*J['mu'][k])*F(.78)),tuple(V(*J['co'][k])*F(.10)+V(*J['mu'][k])*F(.90)),.049); d=u(d,w,.004)
    d=y_(d,.985-p[...,1],.012); d=u(d,np.maximum(np.maximum(h.tronco(p,.030),1.005-p[...,1]),p[...,1]-1.055),.004); zz=np.where(p[...,2]>-.42,np.abs(p[...,0])-.018-.080*ss(1.30,1.56,p[...,1]),9.); d=res(d,np.maximum(zz,-(p[...,2]+.42)),.004) if True else d
    if f:
        d=d-caida(p,.007,24,3)-sum(arrugas(p,J['ho'][k],J['co'][k],(.1,.5,.95),.0065,.07,100,k)+arrugas(p,J['co'][k],J['mu'][k],(.05,.5,.85),.006,.07,110,k+2) for k in(0,1))-.005*np.sin(p[...,1]*80+ruido(p,8,3)*9)*ss(1.22,1.06,p[...,1]); q=esp(p); b=poli(q[...,0],q[...,1],[(.060,1.26),(.135,1.27),(.135,1.36),(.060,1.36)],.004); d=np.where(p[...,2]>-.4,surco(d-.003*ss(.004,-.004,b),b,.004,.003),d)
    return d
def pinta_caz(p,n):
    c,g=cuero(p,n,(64,38,24),3); a=fbm(p,9,6); c,g=mezcla(c,g,ss(.5,.75,a)*.35,C(112,72,46),.3); g=np.minimum(g+.02,.36); q=esp(p); return mezcla(c,g,(np.abs(q[...,0]-.022-.080*ss(1.30,1.56,p[...,1]))<.004)&(p[...,2]>-.40)&(p[...,1]<1.45),C(176,170,150),.75)
def solapa(p,f=True):
    q=esp(p); d=h.tronco(p,.030); m=poli(q[...,0],q[...,1],[(.022,1.33),(.110,1.45),(.128,1.505),(.112,1.61),(.050,1.61),(.030,1.46)],.004); d=np.maximum(np.maximum(d-.004,-(d+.010)),np.where(p[...,2]>-.42,m,9.)); r=loc(p,base((0,1.585,-.405),(0,-.25,1),(0,1,.25))); return u(d,np.maximum(cuello_camisa(r,f,.078,.026,.6),-(np.abs(r[...,0])-.03) if False else r[...,2]-.05),.006)
def camisa(p,f): return h.tronco(p,.004)
def pinta_cami(p,n): c,g=tela(p,n,C(226,220,204),3); k=(np.abs(p[...,0])<.022+.02*ss(1.5,1.2,p[...,1]))&(p[...,1]<1.525); c,g=mezcla(c,g,k,C(92,30,30),.1); return mezcla(c,g,k&(np.abs(rep(p[...,1]+p[...,0]*.6,.03))<.005),C(206,180,120),.1)
def cuel(p,f=True): return cuello_camisa(loc(p,base((0,1.580,-.385),(0,-.22,1),(0,1,.22))),f,.063,.020,.35)
def pant(p,f):
    d=h.cadera(p,.016)
    for k in(0,1): d=u(d,h.pernera(p,k,1.86,.022),.035)
    if f: d=d-caida(p,.007,24,5)-sum(arrugas(p,J['ca'][k],J['ro'][k],(.1,.95),.006,.09,80,k)+arrugas(p,J['ro'][k],J['to'][k],(.05,.8),.007,.09,75,k+2) for k in(0,1))
    return d
def calc(p,f): return np.minimum(*[caps(p,tuple(V(*J['ro'][k])*F(.4)+V(*J['to'][k])*F(.6)),J['to'][k],.040,.036) for k in(0,1)])
def zaps(p,f): return np.minimum.reduce([np.minimum(*h.zap(p,k,1.06)) for k in(0,1)])
def pinta_zap(p,n): c,g=cuero(p,n,(86,54,34),3); s=np.minimum(h.zap(p,0,1.06)[1],h.zap(p,1,1.06)[1])<.001; return mezcla(c,g+.1,s,C(34,26,22),.1)
def manos(p,f):
    d=9.
    for k in(0,1): d=np.minimum(d,u(h.mano(p,k),caps(p,tuple(V(*J['co'][k])*F(.25)+V(*J['mu'][k])*F(.75)),J['mu'][k],.030,.027),.014))
    return d
def gafas(q,f=True):
    """gafas de motorista subidas a la frente"""
    t=gira(q,'x',-.42,(0,.055,.02)); e=esp(t); l=cil(e,(.034,.052,.092),(.034,.052,.122),.030,.006); l=np.minimum(l,caja(e,(0,.054,.106),(.012,.007,.006),.004)); r=np.sqrt((t[...,0]/.93)**2+((t[...,2]+.012)/1.17)**2); return np.minimum(l,np.maximum(np.maximum(np.abs(r-.0945)-.003,np.abs(t[...,1]-.052)-.010),t[...,2]-.10))
def pinta_gaf(q,n): t=gira(q,'x',-.42,(0,.055,.02)); e=esp(t); c,g=cuero(q,n,(52,38,30),2); k=(t[...,2]>.118)&(np.sqrt((e[...,0]-.034)**2+(t[...,1]-.052)**2)<.024); return mezcla(c,g,k,C(70,92,96),.48)
def sitios(m=NZ):
    H,_=camino(4000); r=[]
    for k in range(m):
        i=int(4000*k/m); a,b=H[i],H[(i+40)%4000]; t=(b-a)/np.linalg.norm(b-a); r.append((a,t))
    return r
if __name__=='__main__':
    E=1.34; v=Vehiculo('oruga_1938',E,1280); f0=lambda f:(lambda p:f(p,False))
    v.pon('caja',f0(casco),(-.27,.05,-1.36),(.27,1.12,1.32),.0115,7500,pinta_casco,casco,1.1,sombra=f0(casco),ao=.07,dentro=lambda p:(dh(p[...,2],p[...,1])<.056)&(np.abs(p[...,0])<.162),pd=.3)
    v.pon('caja',f0(ruedas),(-.14,.01,-1.22),(.14,.92,1.22),.013,1800,lambda p,n:metal(p,n,(120,104,88),.62,4,.7),ruedas,.45)
    v.pon('caja',f0(mecanica),(-.33,.22,-1.08),(.33,.86,.60),.009,2200,pinta_mec,mecanica,.8)
    v.pon('caja',f0(sillin),(-.19,.77,-.64),(.19,.94,-.14),.008,700,lambda p,n:cuero(p,n,(44,32,28),4),sillin,.8)
    v.pon('caja',f0(delanto),(-.17,1.0,-.13),(.17,1.25,.56),.007,900,lambda p,n:chapa(p,n,CRE,.3,.3,.38,6,.1,.5),delanto,.9)
    v.tubo('caja',curva(MA,6),.0125,(.78,.78,.76),.86,8)
    for l in(1,-1):
        v.tubo('caja',[(l*.372,1.206,-.052),(l*.402,1.189,-.145)],.0175,(.10,.09,.08),.14,8); v.tubo('caja',curva([(l*.352,1.208,-.03),(l*.395,1.175,-.035),(l*.425,1.150,-.13)],4),.0055,(.75,.75,.73),.85,6)
        v.tubo('caja',curva([(l*.35,1.215,-.02),(l*.24,1.33,.13),(l*.12,1.30,.24),(l*.10,1.10,.30),(l*.19,.95,.31),(l*.225,.78,.34),(l*.226,.60,.36)],6),.0048,(.07,.06,.06),.2,5)
        v.tubo('caja',curva([(l*.30,1.225,.01),(l*.16,1.34,.15),(l*.02,1.27,.23),(0,1.08,.28)],6),.0045,(.07,.06,.06),.2,5)
    v.tubo('caja',[(-.235,.62,-.10),(-.255,.95,-.02)],[.011,.009],(.7,.7,.68),.85,7); v.tubo('caja',[(-.255,.95,-.02),(-.256,.99,-.01)],.024,(.08,.07,.07),.4,8)
    v.pon('zapata',f0(zapata),(-.16,-.03,-.08),(.16,.05,.08),.0062,420,pinta_zapata,zapata,1.2,ao=.02)
    A=Ropa(); [A.pon(f,q) for f,q in((caz,pinta_caz),(camisa,pinta_cami),(pant,lambda p,n:tela(p,n,C(52,50,54),4)),(calc,lambda p,n:tela(p,n,C(150,140,120),3)),(zaps,pinta_zap),(manos,h.piel))]
    v.pon('piloto',A.campo(False),(-.46,.37,-.66),(.46,1.66,.10),.0095,7500,A.pinta,A.campo(),1.0,ao=.07)
    v.pon('piloto',f0(solapa),(-.18,1.33,-.52),(.18,1.63,-.24),.0055,1100,pinta_caz,solapa,1.0,ao=.03); v.pon('piloto',f0(cuel),(-.10,1.53,-.49),(.10,1.65,-.28),.0045,600,pinta_cami,cuel,1.0,ao=.03)
    h.pon_cabeza(v,'cabeza',3700,2.,mas=[(gafas,pinta_gaf)])
    o=lambda c:(lambda q:q+np.array(c)*E)
    def zp(a,t):
        def f(q): z=np.array([0,a[1],a[0]])*E; T=np.array([0,t[1],t[0]]); n=np.array([0,-t[0],t[1]]); n=n if (a[0]-(-.05))*n[2]+(a[1]-.45)*n[1]>0 else -n; return z+q[:,:1]*np.array([1,0,0])+q[:,1:2]*n+q[:,2:3]*T
        return f
    v.guarda(lejos=2300,poses={'cabeza':o((0,1.745,-.340)),'zapata':[zp(a,t) for a,t in sitios()]}); print('largo de la oruga',LARGO)
