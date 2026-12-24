#!/usr/bin/env python3
"""La Carroza de los Mil Toldos (diseño propio): torre de madera tallada sobre cuatro ruedas de dos metros y medio, cinco toldos de colores que se mecen y la gente encima"""
from piezas_circo import *
MAD=C(74,46,34); RR=1.30; XR=1.62; ZR=(1.42,-1.42); YB=3.55
def ruedon(p,f=True):
    x,y,z=np.abs(p[...,0]),p[...,1],p[...,2]; r=np.hypot(y,z); a=np.arctan2(z,y); d=np.maximum(np.abs(p[...,0])-it(r,[0,.3,1.1,RR],[.17,.15,.135,.13]),r-RR+.0); d=np.maximum(d,r+x*.25-RR-.02); d=u(d,np.maximum(r-.26,x-.26),.03); d=np.minimum(d,np.maximum(r-.12,x-.34)); d=u(d,np.maximum(np.abs(r-RR+.05)-.055,x-.155),.02)
    if f:
        d=np.where(x>.08,surco(d,np.where((r>.3)&(r<RR-.11),ang(a,8)*r,9.),.014,.016),d); d=np.where((r>RR-.10)&(x>.08),bulto(d,np.hypot(ang(a,20)*r,r-RR+.05),.030,.018),d); d=np.where((r>.12)&(r<.26),bulto(d,np.hypot(ang(a,8)*r,r-.20),.026,.014),d)
    return d
def p_ruedon(p,n):
    x,y,z=p[...,0],p[...,1],p[...,2]; r=np.hypot(y,z); a=np.arctan2(z,y); k=np.floor((a+math.pi/8)/(math.pi/4)).astype(int)%2; W=C(232,222,200); O=C(196,72,30); c,g=lleno(p,O,.16); c=np.where((k==0)[...,None],W,O); s=ss(.45,.7,fbm(p,4,3)); c=c*(.80+.30*fbm(p*V(1,2,2),7,4))[...,None]; c,g=mezcla(c.astype(F),g,s*.35,C(140,104,72),.05); i=(r>.30)&(r<.52); c,g=mezcla(c,g,i,np.where((k==1)[...,None],W,O)*.95,.16); c,g=mezcla(c,g,np.abs(r-.53)<.018,C(40,52,110),.2); c,g=mezcla(c,g,np.abs(r-1.08)<.022,C(40,52,110),.2)
    fe=(r>RR-.11)|(r<.27)|(np.abs(x)>.18); m=metal(p,n,(92,84,80),.62,3,.7); c=np.where(fe[...,None],m[0],c); g=np.where(fe,m[1],g); c,g=mezcla(c,g,ss(RR-.02,RR,r)*.6,C(150,112,80),.1); return c.astype(F),g.astype(F)
# perfil de la talla: (altura, medio ancho): sube ensanchándose a escalones
PF=[(1.55,1.16),(1.72,1.16),(1.74,1.26),(1.86,1.28),(1.90,1.18),(2.22,1.20),(2.26,1.36),(2.40,1.38),(2.44,1.28),(2.82,1.32),(2.88,1.52),(3.02,1.56),(3.06,1.46),(3.28,1.52),(3.34,1.76),(3.55,1.80)]
def w_(y): return np.interp(y,[a for a,_ in PF],[b for _,b in PF]).astype(F)
def tall(p,f=True):
    x,y,z=np.abs(p[...,0]),p[...,1],np.abs(p[...,2]); w=w_(y); m=np.maximum(x,z*.93); ch=(x+z*.93)*.7071-w*1.27; d=np.maximum(np.maximum(m-w,ch)*.86,np.maximum(1.55-y,y-YB))
    d=np.minimum(d,caja(esp(p),(.86,1.36,0),(.13,.20,2.35),.03)); d=np.minimum(d,np.minimum(caja(np.stack([x,y,z],-1),(0,1.30,ZR[0]),(1.30,.13,.13),.03),cil(np.stack([x,y,z],-1),(0,RR,ZR[0]),(1.95,RR,ZR[0]),.10,.01)))
    if f:
        la=x>z*.93; t=np.where(la,p[...,2]*.93,p[...,0]); e=(m-w>-.25)
        def pil(y0,y1,paso,h): u_=rep(t,paso); return np.where((y>y0)&(y<y1)&e,h*(ss(paso*.30,paso*.24,np.abs(u_))*(1-.8*ss(.02,.06,np.abs(np.hypot(u_,(y-(y0+y1)/2)*.8)-paso*.13)*0+ (np.hypot(u_,(y-(y0+y1)/2)*.7)<paso*.16)*1.))),0.)
        d=d-pil(1.90,2.22,.30,.050)-pil(2.44,2.82,.36,.060)-pil(3.06,3.28,.26,.045)
        for yy in(1.80,2.33,2.95): d=np.where(e&(np.abs(y-yy)<.07),d-.030*np.sqrt(np.clip(1-(rep(t,.13)**2+(y-yy)**2)/.052**2,0,1)),d)
        d=np.where(e&(y>3.36),d-.028*np.abs(np.sin(t*math.pi/.20))*(y<3.50),d)
        d=d-.008*(fbm(p,16,3)-.5)
    return d
def p_tall(p,n):
    y=p[...,1]; x,z=np.abs(p[...,0]),np.abs(p[...,2]); q=p*V(1,3,1); a=fbm(q,6,3); c,g=lleno(p,MAD,.26); c=c*(.50+.62*a+.30*fbm(p,17,4))[...,None]; w=w_(y); d=np.maximum(x,z*.93)-w; c,g=mezcla(c,g,ss(.012,.045,d)*.55*(y>1.6),C(150,104,64),.30); 
    for yy,co in((1.80,C(206,150,48)),(2.33,C(206,150,48)),(2.95,C(206,150,48))): c,g=mezcla(c,g,(np.abs(y-yy)<.055)&(d>.012),co,.62)
    c,g=mezcla(c,g,(y>3.36)&(y<3.51),C(150,36,44),.2); t=np.where(x>z*.93,p[...,2]*.93,p[...,0]); c,g=mezcla(c,g,(y>3.36)&(y<3.51)&(np.hypot(rep(t+.05,.20),y-3.435)<.035),C(230,182,70),.62); c,g=mezcla(c,g,(y<1.6),C(92,60,40),.12); return mezcla(c,g,(n[...,1]>.8)&(y>3.5),C(128,88,58)*(.7+.5*fbm(p*V(1,1,7),3,6))[...,None],.10)
COL=[C(74,58,150),C(178,44,60),C(48,84,168),C(150,60,140),C(196,60,48)]
TO=[(5.55,1.92,.50),(6.35,1.60,.42),(7.02,1.28,.37),(7.60,.96,.32),(8.08,.66,.27)]          # (altura, medio ancho, faldón)
def toldo(i):
    _,W,H=TO[i]
    def f(p,fi=True):
        x,y,z=np.abs(p[...,0]),p[...,1],np.abs(p[...,2]); m=caja2(x,z,W,W*1.04,.12); t=np.where(x>z,p[...,2],p[...,0]); te=np.maximum(np.abs(y-.30*(1-np.maximum(x/W,z/W))*W/1.6)-.028,m); on=.012*np.sin(t*math.tau/.42) if fi else 0; bo=-H+.075*np.abs(np.sin(t*math.pi/.42)); fa=np.maximum(np.abs(m-on*np.clip(-y/H,0,1))-.024,np.maximum(y-.02,bo-y)); d=np.minimum(te,fa); return u(d,np.maximum(np.abs(m)-.045,np.abs(y)-.045),.02)*.92
    def pi(p,n):
        x,y,z=np.abs(p[...,0]),p[...,1],np.abs(p[...,2]); m=caja2(x,z,W,W*1.04,.12); t=np.where(x>z,p[...,2],p[...,0]); c,g=tela(p,n,COL[i],3+i); k=np.floor((t+.21)/.42).astype(int)%2; al=[C(236,226,206),C(230,176,54)][i%2]; ar=y>-.03
        fa=~ar; c,g=mezcla(c,g,fa&(k==0),tela(p,n,al,5)[0]); u_=rep(t,.42); r=np.hypot(u_,y+H*.50); fl=r-.060-.026*np.cos(np.arctan2(u_,y+H*.50)*6); c,g=mezcla(c,g,fa&(fl<0),np.where((k==0)[...,None],COL[i],al)); c,g=mezcla(c,g,fa&(r<.024),C(236,190,70)); bo=y+H-.075*np.abs(np.sin(t*math.pi/.42)); c,g=mezcla(c,g,fa&(bo<.062),C(228,172,56),.4); c,g=mezcla(c,g,(np.abs(y)<.050)&(m>-.06),C(228,172,56),.45)
        q=np.maximum(x,z)/W; c,g=mezcla(c,g,ar&(np.abs(((q*5)%1.)-.5)<.10)&(m<-.05),al); c,g=mezcla(c,g,ar&(np.hypot(rep(p[...,0],.36),rep(p[...,2],.36))<.052)&(m<-.08),al); return c,g
    return f,pi,W,H
def remate(p): 
    r=np.hypot(p[...,0],p[...,2]); y=p[...,1]; return (r-it(y,[-.02,.0,.06,.12,.30,.44,.50,.58,.66,.74,.86,1.20,1.34],[.30,.30,.24,.13,.30,.24,.08,.07,.15,.07,.045,.018,.002]))*.6
def postes(): return [(x,z) for x in(-1.42,-.55,.55,1.42) for z in(-1.50,1.50)]+[(x,z) for x in(-1.42,1.42) for z in(-.5,.5)]
if __name__=='__main__':
    v=Vehiculo('carroza',1.,1792); f0=lambda f:(lambda p:f(p,False)); T=lambda pa,pts,r,c=(.42,.26,.14),g=.35,l=6:v.tubo(pa,pts,r,c,g,l)
    v.pon('caja',f0(tall),(-2.0,1.10,-2.45),(2.0,3.62,2.45),.036,4600,p_tall,tall,.62,ao=.14)
    v.pon('ruedon',f0(ruedon),(-.38,-RR-.03,-RR-.03),(.38,RR+.03,RR+.03),.028,1500,p_ruedon,ruedon,.80,ao=.08)
    for i in range(5): f,pi,W,H=toldo(i); v.pon(f'toldo_{i}',lambda p,f=f:f(p,False),(-W-.12,-H-.03,-W*1.04-.12),(W+.12,.36,W*1.04+.12),.026,[2600,1900,1400,1000,700][i],pi,f,.55,ao=.05)
    v.pon('toldo_4',remate,(-.32,.10,-.32),(.32,1.62,.32),.018,700,lambda p,n:metal(p,n,(232,180,72),.93,3,.06),None,1.) if False else v.pon('remate',remate,(-.33,-.04,-.33),(.33,1.36,.33),.016,900,lambda p,n:(lambda c,g:(c,np.maximum(g,.80)))(*metal(p,n,(236,182,70),.95,3,.04)),None,1.,ao=.05)
    # postes forrados de tela de colores
    for k,(x,z) in enumerate(postes()):
        n=9
        for j in range(n): a=YB+(5.50-YB)*j/n; b=YB+(5.50-YB)*(j+1)/n; c=[(.80,.16,.20),(.94,.88,.78),(.20,.30,.62),(.92,.70,.20)][(j+k)%4]; T('caja',[(x,a,z),(x,b,z)],.062,c,.08,7)
    T('caja',[(0,YB,0),(0,8.05,0)],.09,(.36,.22,.14),.2,7)
    barandilla(v,'caja',[(1.70,YB,1.72),(1.70,YB,-1.72),(-1.70,YB,-1.72),(-1.70,YB,1.72),(1.70,YB,1.72)],.62,(.62,.40,.20),.030,.42,5)
    # guirnaldas de flores entre los postes
    P4=[(1.42,1.62),(1.42,-1.62),(-1.42,-1.62),(-1.42,1.62)]
    for i in range(4):
        a,b=np.array(P4[i]),np.array(P4[(i+1)%4])
        for j in range(3): q0=a+(b-a)*j/3; q1=a+(b-a)*(j+1)/3; m=(q0+q1)/2; flores(v,'caja',[(q0[0]*1.06,5.02,q0[1]*1.03),(m[0]*1.06,4.72,m[1]*1.03),(q1[0]*1.06,5.02,q1[1]*1.03)],.062,paso=2.0)
        flores(v,'caja',[(a[0]*1.06,5.02,a[1]*1.03),(a[0]*1.08,4.35,a[1]*1.04)],.066,cols=((.92,.18,.22),(.98,.80,.16)),paso=1.9)
    # maroma para tirar de ella, recogida delante, y la cuña de freno
    for s in(1,-1):
        T('caja',curva([(s*.86,1.36,2.30),(s*.80,1.02,2.62),(s*.60,.92,2.95),(s*.25,1.10,3.05),(0,1.25,2.75)],6),.055,(.72,.60,.40),.05,6); torno_dir(v,'caja',[(.0,-.02),(.20,.0),(.22,.05),(.10,.10),(.12,.20),(0,.24)],(s*.86,1.36,2.34),(0,0,1),10,(.82,.62,.24),.85)
    for y in(1.18,1.28): v.aro('caja',(0,y,2.62),(0,1,.1),.26,.05,(.72,.60,.40),.05,16,5)
    # la gente de arriba, de blanco con su fajín
    PI=[(146,98,68),(120,80,56),(168,118,84),(132,88,60),(154,104,74)]; FA=[C(226,120,30),C(190,40,50),C(230,180,50),C(60,110,170),C(150,60,140)]
    PO=[(.95,1.18,.25,[(.30,1.62,.34),(-.30,1.62,.34)]),(-.98,1.12,-.30,[(.34,1.90,.10),(-.28,1.10,.24)]),(1.05,-.75,1.45,[(.30,1.15,.30),(-.36,1.85,.12)]),(-1.08,-.60,-1.6,[(.28,1.12,.30),(-.28,1.12,.30)]),(0.,-1.10,3.0,[(.40,1.80,.10),(-.40,1.80,.10)])]
    for i,(x,z,ru,mu) in enumerate(PO):
        J,cab,mi=de_pie(x,YB,z,mu,ru,man=[((0,.6,.6),(0,-.4,1),.4,.12)]*2); 
        def dib(q,n,c,g,i=i): b=np.abs(q[...,0]*.75+q[...,1]*.65-.02)<.040; c,g=mezcla(c,g,b,FA[i],.06); return mezcla(c,g,b&(np.abs(np.abs(q[...,0]*.75+q[...,1]*.65-.02)-.032)<.005),C(232,190,80),.4)
        def turb(q,f=True): return u(elip(q,(0,.080,-.010),(.108,.072,.126)),elip(q,(0,.125,-.02),(.070,.045,.080)),.03)-(.006*np.sin((q[...,1]+.4*q[...,0])*150) if f else 0)
        civil(v,f'gente_{i}' if i<0 else 'caja','caja',J,cab,Cara(.3+.15*i,PI[i],(30,26,24) if i<3 else (190,186,180),barba=[.0,.8,.3,1.,.0][i],bigote=1. if i%2 else None,sonrisa=.8,dientes=.5),C(236,232,220),C(238,234,222),zap=(110,72,48),mira=mi,mas=[(turb,lambda q,n,i=i:tela(q,n,FA[i],3))] if i in(0,2,3) else None,manga=1.2,cuello=None,caras=1200,caras_c=600,peso=.78,gordo=.2,h=.0145,cab_h=.0085,centro=False,dibujo=dib,hi=(.13,.20,.17))
    bandera(v,(0,0,0),.80,.46,lambda a,b:(.95,.90,.80) if int(a*5)%2 else (.78,.16,.16),pico=.5)
    for x,z in((1.80,1.80),(-1.80,1.80),(1.80,-1.80),(-1.80,-1.80)): T('caja',[(x*.96,YB-.1,z*.96),(x*1.06,YB+2.0,z*1.06)],.028,(.70,.52,.24),.3,5)
    o=lambda *c:(lambda q:q+np.array(c)); PS={f'toldo_{i}':o(0,TO[i][0],0) for i in range(5)}; PS['remate']=o(0,8.20,0); PS['ruedon']=[(lambda q,s=s,z=z:(q*[s,1,1]+np.array([s*XR+s*.30,RR,z]),lambda n:n*[s,1,1])) for s in(1,-1) for z in ZR]; PS['bandera']=[o(x*1.06,YB+1.98,z*1.06) for x,z in((1.80,1.80),(-1.80,1.80),(1.80,-1.80),(-1.80,-1.80))]; v.guarda(lejos=4200,poses=PS)
