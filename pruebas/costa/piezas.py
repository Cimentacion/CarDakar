#!/usr/bin/env python3
"""Todo lo que se repite por la isla: palmeras, pinos, cactus, sombrillas, farolas, molinos… cada pieza con su versión de lejos."""
import numpy as np, math, json
from forma import *
R0=np.random.default_rng
C=lambda *a:np.array(a,float)
PZ={}          # nombre → (pieza, metros hasta los que se ve); los "_l" son la versión de lejos
def pieza(nom,ve=600,mat='pieza'):
    def d(f): p=Pieza(); p.mat=mat; f(p); PZ[nom]=(p,ve); return f
    return d
# ---------------------------------------------------------------- palmeras
def palma(p,sem,alto,curva,nh,lejos=False):
    r=R0(sem); m=4 if lejos else 9; t=np.linspace(0,1,m); X=curva*t**1.7; P=np.stack([X,alto*t,0*t],1); ra=.30-.13*t; ra[0]=.44
    c=[C(206,176,134)*(1.0 if k%2 else .84)*(.80+.25*t[k]) for k in range(m)]; p.tubo(P,ra,4 if lejos else 7,np.array(c),tapa=False,mece=.25*t**2)
    o=P[-1]+V(0,.1,0)
    if not lejos:
        p.bola(o+V(0,-.05,0),.34,(150,128,70),6,4)
        for k in range(5): a=k*1.26+r.random(); p.bola(o+V(math.sin(a)*.3,-.38,math.cos(a)*.3),.17,(116,78,44),5,4)
    for h in range(nh):
        a=h*math.tau/nh*1.0+r.uniform(-.16,.16)+(h%2)*.2; ni=h%3; L=alto*.0+[4.6,4.2,3.4][ni]*r.uniform(.92,1.1); sube=[.18,.62,1.15][ni]+r.uniform(-.08,.08); cae=[2.05,1.75,1.45][ni]
        ns=3 if lejos else 6; q=np.linspace(0,1,ns+1); an=sube-cae*q**1.25; dx=np.r_[0,np.cumsum(np.cos(an[:-1]))]*L/ns; dy=np.r_[0,np.cumsum(np.sin(an[:-1]))]*L/ns
        d=V(math.sin(a),0,math.cos(a)); lt=V(d[2],0,-d[0]); eje=o+np.outer(dx,d)+np.outer(dy,V(0,1,0)); an_=np.array([.10,.62,.80,.78,.66,.42,.06])*1.12 if not lejos else np.array([.18,.86,.74,.05]); vd=[C(118,182,62),C(140,204,74),C(168,220,92)][ni]; vd=vd*r.uniform(.93,1.07)
        for sg in(-1,1):
            for i in range(ns):
                w0,w1=an_[i],an_[i+1]; e0,e1=eje[i],eje[i+1]; ba=.42; b0=e0+lt*sg*w0-V(0,w0*ba,0); b1=e1+lt*sg*w1-V(0,w1*ba,0); up=V(0,1,0)*.75+lt*sg*.55+d*.15; up/=np.linalg.norm(up); c0=vd*(.74+.30*q[i]); c1=vd*(.74+.30*q[i+1]); bo=1.16
                m0,m1=.3+.7*q[i]**1.3,.3+.7*q[i+1]**1.3
                if lejos: p.cuad(e0,e1,b1,b0,[c0,c1,c1*bo,c0*bo],n=up,mece=np.array([m0,m1,m1,m0]),mat='hoja')
                else:
                    # foliolos: dos dientes por tramo, con hueco entre ellos
                    for k in(0,.5):
                        A=e0+(e1-e0)*k; Bb=e0+(e1-e0)*(k+.46); wa=w0+(w1-w0)*(k+.25); T=A+(e1-e0)*.85+lt*sg*wa-V(0,wa*ba,0); T2=T-(e1-e0)*.20; mm=m0+(m1-m0)*k; p.cuad(A,Bb,T,T2,[c0,c0,c1*bo,c1*bo],n=up,mece=np.array([mm,mm,mm+.1,mm+.1]),mat='hoja')
    if not lejos:
        for k in range(6):
            a=k*1.05+.4; d=V(math.sin(a),0,math.cos(a)); lt=V(d[2],0,-d[0]); A=o-V(0,.25,0); B=o+d*.75-V(0,1.5+.3*(k%2),0); p.cuad(A-lt*.1,A+lt*.1,B+lt*.32,B-lt*.32,C(178,146,88),n=d,mece=.2,mat='hoja')
for k,(al,cu,nh) in enumerate(((8.6,1.0,15),(10.4,2.1,16),(6.6,.5,14))):
    pieza(f"palma{k}",130)(lambda p:palma(p,k+3,al,cu,nh)); pieza(f'palma{k}_l',760)(lambda p:palma(p,k+3,al,cu,9,True))
# ---------------------------------------------------------------- pinos y árboles
def pino(p,sem,alto,ra,pisos,lad,lejos):
    r=R0(sem); p.torno([(.34,0,(104,74,50)),(.2,alto*.4,(120,88,60))],4 if lejos else 6,(110,80,55))
    for k in range(pisos):
        t=k/pisos; y0=alto*(.16+.80*t); y1=alto*(.16+.80*(t+1.55/pisos)); y1=min(y1,alto*1.0+ (k==pisos-1)*.4); rr=ra*(1-t)**.85+.25; X=[]; g=C(84,150,74)*(1-t)+C(140,196,92)*t
        for i in range(lad*2): a=i*math.pi/lad+k*.6; q=rr*(1.0 if i%2==0 else .66)*r.uniform(.93,1.06); X.append(V(math.sin(a)*q,y0-(.35 if i%2==0 else 0)*rr*.5,math.cos(a)*q))
        pu=V(0,y1,0)
        for i in range(lad*2):
            a,b=X[i],X[(i+1)%(lad*2)]; n=np.cross(b-a,pu-a); n/=np.linalg.norm(n); n=n if n[1]>0 else -n; na=V(a[0],rr*.8,a[2]);nb=V(b[0],rr*.8,b[2]); p.tris([a,b,pu],[na/np.linalg.norm(na)*.6+n*.4,nb/np.linalg.norm(nb)*.6+n*.4,n],[g*.82,g*.82,g*1.18],mece=[.15*t+.05,.15*t+.05,.2*t+.1])
            if not lejos: p.tris([a,b,V(0,y0+.5,0)],[V(0,-1,0)]*3,[g*.45,g*.45,g*.3])
for k,(al,ra) in enumerate(((13,3.3),(9.5,2.9),(17,3.7))):
    pieza(f'pino{k}',110)(lambda p:pino(p,k+20,al,ra,5,7,False)); pieza(f'pino{k}_l',620)(lambda p:pino(p,k+20,al,ra,3,4,True))
def arbol(p,sem,alto,ra,verde,lejos):
    r=R0(sem); p.tubo([(0,0,0),(.12,alto*.3,.05),(.0,alto*.62,0)],[.36,.26,.2],4 if lejos else 6,(122,92,66))
    v=C(*verde)
    for k in range(1 if lejos else 4):
        a=k*1.75+.3; d=0 if k==0 else ra*.52; y=alto*(.70 if k==0 else r.uniform(.56,.80)); q=ra*(1. if k==0 else r.uniform(.50,.64)); p.bola((math.sin(a)*d,y,math.cos(a)*d),q,v*r.uniform(1.0,1.14),6 if lejos else 7,4 if lejos else 5,ay=.82,ruido=.22,sem=sem+k,col2=v*.58,mece=.12)
for k,(al,ra,v) in enumerate(((7.2,2.9,(150,204,84)),(9.4,3.5,(126,184,78)),(5.6,2.3,(190,220,100)))):
    pieza(f'arbol{k}',100)(lambda p:arbol(p,k+40,al,ra,v,False)); pieza(f'arbol{k}_l',560)(lambda p:arbol(p,k+40,al,ra,v,True))
@pieza('cipres',420)
def _(p): p.torno([(.2,0,(110,80,60)),(.16,.8,(110,80,60))],5,(110,80,60)); p.torno([(.15,.5,(44,84,50)),(.85,1.7,(78,136,72)),(.95,3.4,(92,156,82)),(.7,6.2,(106,172,90)),(.28,8.6,(126,190,100)),(0,9.6,(140,200,110))],8,(70,120,66),mece=[0,.02,.05,.1,.2,.3])
def mata(p,sem,col,flor=None,n=3,ra=.75):
    r=R0(sem)
    for k in range(n): a=k*2.2; d=.0 if k==0 else ra*.8; c=(math.sin(a)*d,ra*(.62-.12*(k>0)),math.cos(a)*d); p.bola(c,ra*(1 if k==0 else .74),col,6,4,ay=.86,ruido=.2,sem=sem+k,mece=.06)
    if flor is not None:
        for k in range(26):
            a=r.uniform(0,6.28);t=r.uniform(.1,1.25);q=r.integers(n);ce=V(0,ra*.62,0) if q==0 else V(math.sin(q*2.2)*ra*.8,ra*.5,math.cos(q*2.2)*ra*.8); d=V(math.sin(t)*math.sin(a),math.cos(t)*.86,math.sin(t)*math.cos(a)); c=ce+d*ra*(1.04 if q==0 else .8); u=np.cross(d,V(0,1,.1)); u/=np.linalg.norm(u); w=np.cross(d,u); s=.10; f=C(*flor)*r.uniform(.85,1.12); p.cuad(c-u*s,c-w*s,c+u*s,c+w*s,f,n=d,mece=.06)
pieza('mata0',140)(lambda p:mata(p,1,(122,186,76))); pieza('mata1',140)(lambda p:mata(p,5,(112,176,76),(236,70,130))); pieza('mata2',140)(lambda p:mata(p,9,(126,188,80),(252,196,60))); pieza('mata3',150)(lambda p:mata(p,12,(222,206,120),None,3,.5)); pieza('mata4',140)(lambda p:mata(p,17,(96,156,78),(255,250,240),3,.7))
@pieza('helecho',90)
def _(p):
    for k in range(9):
        a=k*.7; d=V(math.sin(a),0,math.cos(a)); lt=V(d[2],0,-d[0]); l=.95+.2*(k%3); A=V(0,.05,0);M=d*l*.55+V(0,.55,0);B=d*l+V(0,.30,0); c=C(130,196,80); p.cuad(A,A+lt*.02,M+lt*.17,M-lt*.17,[c*.6,c*.6,c,c],n=V(0,1,0)+d*.2,mat='hoja',mece=.1); p.tris([M-lt*.17,M+lt*.17,B],[V(0,1,0)]*3,[c,c,c*1.25],mat='hoja',mece=.2)
def cactus(p,sem,al,br):
    v=C(132,190,106)
    def col(P,r): P=np.asarray(P,float); m=len(P); p.tubo(np.vstack([P,P[-1]+(P[-1]-P[-2])/np.linalg.norm(P[-1]-P[-2])*r*.55,P[-1]+(P[-1]-P[-2])/np.linalg.norm(P[-1]-P[-2])*r*.85]),np.r_[np.full(m,r),r*.78,r*.25],7,np.array([v*(.78+.32*k/(m+1)) for k in range(m+2)]))
    col([(0,0,0),(0,al*.5,0),(.05,al,0)],.42)
    for a,y,l,h in br: d=V(math.sin(a),0,math.cos(a)); o=V(0,y,0); col([o,o+d*l*.75+V(0,.05,0),o+d*l+V(0,.4,0),o+d*l*1.02+V(0,h,0)],.29)
pieza('cactus0',380)(lambda p:cactus(p,1,5.6,((0.4,2.2,1.25,2.2),(3.4,2.9,1.15,1.6)))); pieza('cactus1',380)(lambda p:cactus(p,2,4.2,((1.9,1.6,1.05,1.7),))); pieza('cactus2',380)(lambda p:cactus(p,3,6.6,((0,2.6,1.3,2.6),(2.2,3.4,1.2,1.5),(4.3,2.0,1.2,2.2))))
@pieza('chumbera',200)
def _(p):
    r=R0(5); v=C(146,200,108)
    for k in range(9): a=r.uniform(0,6.28); y=[.35,.35,.4,.85,.9,.8,1.25,1.3,.5][k]; q=V(math.sin(a)*.45*(1.2-y*.4),y,math.cos(a)*.45*(1.2-y*.4)); p.en(q,ry=a+1.2,rz=r.uniform(-.3,.3)); p.bola((0,0,0),.36,v*r.uniform(.9,1.1),7,5,az=.28,ay=1.2); p.pila.pop(); (k>4) and p.bola(q+V(0,.46,0),.09,(214,60,92),4,3)
def roca(p,sem,ra,col,ay=.8): p.bola((0,ra*.28,0),ra,col,7,5,ay=ay,ruido=.42,sem=sem,col2=C(*col)*.6,fac=True)
for k,(c,q) in enumerate((((206,196,184),2),((214,202,186),7),((236,152,106),3),((246,170,120),11),((178,178,182),13))): pieza(f'roca{k}',330)(lambda p:roca(p,q,1.0,c))
# ---------------------------------------------------------------- playa
@pieza('sombrilla',210)
def _(p):          # el color lo pone cada una (blanco = tinte)
    p.tubo([(0,0,0),(.05,2.3,0)],.035,5,(236,236,232)); n=8; o=V(.05,2.42,0)
    for k in range(n):
        a,b=k*math.tau/n,(k+1)*math.tau/n; A=o+V(math.sin(a)*1.45,-.62,math.cos(a)*1.45);B=o+V(math.sin(b)*1.45,-.62,math.cos(b)*1.45); m=(a+b)/2; nn=V(math.sin(m)*.42,.9,math.cos(m)*.42); c=C(255,255,255) if k%2==0 else C(255,254,250); ti=1. if k%2==0 else 0.
        p.tris([o,A,B],[nn]*3,c,uv2=[[ti,0]]*3); p.tris([o-V(0,.03,0),A,B],[-nn]*3,c*.62,uv2=[[ti,0]]*3); p.cuad(A,B,B-V(0,.16,0),A-V(0,.16,0),c*.94,n=V(math.sin(m),0,math.cos(m)),uv2=[[ti,0]]*4)
@pieza('tumbona',110)
def _(p):
    w=C(244,240,230); t=C(255,255,255)
    for x in(-.32,.32): p.caja(x-.03,x+.03,.28,.34,-.95,.55,w); p.caja(x-.03,x+.03,0,.3,-.85,-.78,w); p.caja(x-.03,x+.03,0,.3,.4,.47,w)
    p.cuad((-.34,.36,.5),(.34,.36,.5),(.34,.36,-.95),(-.34,.36,-.95),t,n=(0,1,0),uv2=[[1,0]]*4); p.cuad((-.34,.36,.5),(.34,.36,.5),(.34,.98,1.08),(-.34,.98,1.08),t,n=V(0,.7,-.7),uv2=[[1,0]]*4); p.cuad((-.34,.33,.52),(.34,.33,.52),(.34,.95,1.10),(-.34,.95,1.10),w*.8,n=V(0,-.7,.7))
@pieza('toalla',80)
def _(p):
    for k in range(5): z=-.95+k*.38; p.cuad((-.42,.04,z),(.42,.04,z),(.42,.04,z+.38),(-.42,.04,z+.38),C(255,255,255),n=(0,1,0),uv2=[[1. if k%2==0 else 0.,0]]*4)
    p.caja(.55,.80,0,.26,-.4,-.05,(240,190,80)); p.bola((-.75,.16,.3),.17,(255,120,90),7,5)
@pieza('gente',120)
def _(p):          # bañista de pie, muy sencillo
    s=C(232,180,138); b=C(255,255,255)
    for x in(-.09,.09): p.tubo([(x,0,0),(x,.84,0)],[.05,.085],4,s*.95,tapa=False)
    p.torno([(.15,.78,b*.96),(.172,.96,b)],6,b,az=.72); p.torno([(.168,.94,s),(.20,1.36,s),(.06,1.48,s)],6,s,az=.66); p.bola((0,1.62,.0),.125,s*1.02,6,4,ay=1.12); p.bola((0,1.67,-.03),.137,(92,62,40),6,4,corte=-.2)
    for x,q in((-.22,.10),(.22,-.05)): p.tubo([(x*.95,1.36,0),(x*1.15,.82,q*2.2)],[.05,.035],3,s,tapa=False)
    for a in range(len(p.w)):          # el bañador coge el tinte
        if np.all(np.abs(p.c[a]-b)<12): p.w[a][:]=[1,0]
@pieza('chiringuito',420)
def _(p):
    m=C(196,150,98); p.caja(-4.2,4.2,0,.35,-3,3,C(214,184,140)); r=R0(3)
    for x in(-3.8,3.8):
        for z in(-2.6,2.6): p.tubo([(x,.3,z),(x,3.0,z)],.11,6,m*.9)
    p.caja(-3.6,3.6,.35,1.35,1.2,1.6,C(84,176,186)); p.caja(-3.8,3.8,1.35,1.5,.95,1.75,C(240,214,160)); 
    for k in range(9): x=-3.3+k*.82; p.cuad((x,.42,1.605),(x+.6,.42,1.605),(x+.6,1.28,1.605),(x,1.28,1.605),C(250,246,236) if k%2 else C(236,96,84),n=(0,0,1))
    p.caja(-3.4,3.4,.35,2.7,-2.6,-2.4,C(236,222,190)); p.caja(-3.0,3.0,1.5,1.58,-2.4,-2.05,m); 
    for k in range(13): x=-2.8+k*.47; p.torno([(.07,1.58),(.07,1.86),(.03,1.95),(.03,2.05)],5,[C(70,150,90),C(230,170,60),C(200,70,60),C(240,236,220)][k%4],c=(x,0,-2.2))
    for k in range(4): x=-2.7+k*1.8; p.torno([(.04,.35),(.04,1.05)],5,(90,90,96),c=(x,0,2.3)); p.torno([(.24,1.05),(.24,1.14)],8,(232,92,76),c=(x,0,2.3),tapa='r')
    # techo de paja a cuatro aguas, con flecos
    B=[V(-5.0,2.75,-3.8),V(5.0,2.75,-3.8),V(5.0,2.75,3.8),V(-5.0,2.75,3.8)]; T=[V(-1.8,4.9,0),V(1.8,4.9,0)]; pj=C(222,186,112)
    for a,b,t0,t1,n in((B[3],B[2],T[1],T[0],V(0,.85,.5)),(B[1],B[0],T[0],T[1],V(0,.85,-.5)),(B[2],B[1],T[1],T[1],V(.55,.83,0)),(B[0],B[3],T[0],T[0],V(-.55,.83,0))):
        n_=14
        for k in range(n_):
            u0,u1=k/n_,(k+1)/n_; c=pj*r.uniform(.84,1.1); P0,P1=a+(b-a)*u0,a+(b-a)*u1; Q0,Q1=t0*(1)+(0)*t1,t1; q0=t1+(t0-t1)*(1-0)*(1-u0) if False else None
            top=lambda u:(t1*(1-u)+t0*u) if np.linalg.norm(t0-t1)>.1 and False else (t0 if u>.5 else t1)
            s0,s1=t0+(t1-t0)*(1-u0) if n[2]!=0 else t0,t0+(t1-t0)*(1-u1) if n[2]!=0 else t0
            if n[2]!=0:
                s0=T[0]+(T[1]-T[0])*((P0[0]+5)/10); s1=T[0]+(T[1]-T[0])*((P1[0]+5)/10)
            M0,M1=P0*.5+s0*.5,P1*.5+s1*.5; p.cuad(P0,P1,M1,M0,[c*.82,c*.82,c,c],n=n); p.cuad(M0-V(0,.0,0),M1,s1,s0,[c*.86,c*.86,c*1.08,c*1.08],n=n); pf=(P0+P1)/2-V(0,.42,0)+n*V(.15,0,.15); p.tris([P0,P1,pf],[n]*3,[c*.9,c*.9,c*.7])
            p.cuad(P0-V(0,.03,0),P1-V(0,.03,0),s1-V(0,.05,0),s0-V(0,.05,0),pj*.42,n=-n)
@pieza('socorrista',360)
def _(p):
    m=C(238,232,220); ro=C(226,64,52)
    for x in(-1,1):
        for z in(-1,1): p.tubo([(x*1.25,0,z*1.15),(x*.95,2.4,z*.9)],.09,5,m*.9)
    p.caja(-1.3,1.3,2.4,2.55,-1.3,1.6,C(210,180,136)); p.caja(-1.1,1.1,2.55,4.2,-1.1,.7,ro); p.cuad((-.75,3.1,.71),(.75,3.1,.71),(.75,3.95,.71),(-.75,3.95,.71),C(60,96,120),n=(0,0,1)); p.caja(-1.11,1.11,3.35,3.55,-1.11,.6,C(250,246,240))
    for x,s in((-1.35,-1),(1.35,1)): p.cuad((x,4.15,-1.4),(x,4.15,1.3),(0,4.9,1.3),(0,4.9,-1.4),C(250,246,240),n=V(s*.5,.85,0))
    p.tris([(-1.35,4.15,1.3),(1.35,4.15,1.3),(0,4.9,1.3)],[V(0,0,1)]*3,m); p.tubo([(1.0,4.3,-1.0),(1.0,6.6,-1.0)],.04,4,(230,230,230)); p.cuad((1.0,5.7,-1.0),(1.0,6.5,-1.0),(2.2,6.5,-1.0),(2.2,5.7,-1.0),C(250,200,50),n=(0,0,1),mece=np.array([0,0,1.,1.]),mat='hoja')
    p.cuad((-.4,.0,3.4),(.4,.0,3.4),(.4,2.5,1.6),(-.4,2.5,1.6),m*.86,n=V(0,.6,.8)); p.torno([(.32,2.9),(.40,2.98),(.32,3.06)],10,(252,250,244),c=(-1.15,0,.0)) 
@pieza('tablas',150)
def _(p):
    for k,c in enumerate(((255,196,60),(64,178,196),(240,100,120),(250,250,246))):
        p.en((k*.75-1.1,0,0),rx=-.16,rz=.05*(k-1.5)); q=[(.0,0),(.2,.25),(.27,.9),(.25,1.6),(.12,2.2),(0,2.42)]; pol=q+[(-x,y) for x,y in q[::-1][1:-1]]; p.extruye(pol,-.035,.035,C(*c),C(*c)*.8); p.cuad((-.03,.1,.04),(.03,.1,.04),(.03,2.2,.04),(-.03,2.2,.04),C(250,250,250) if k<3 else C(230,80,70),n=(0,0,1)); p.pila.pop()
    p.caja(-1.6,1.5,.55,.63,-.28,-.2,C(170,124,80)); p.caja(-1.6,1.5,1.3,1.38,-.40,-.32,C(170,124,80))
def casco(p,L,W,H,c1,c2,int_=C(214,176,124),n=10):
    zs=np.linspace(-L/2,L/2,n); 
    def sec(z): t=(z+L/2)/L; w=W/2*(1-max(0,(t-.45)/.55)**2.3)*(1. if t>.12 else .86+t); y=H*(.62+.38*t**2.2); return [V(0,-H*.25*(1-t**3),z),V(w*.72,-H*.02,z),V(w,y*.72,z),V(w*1.03,y,z)]
    S=[sec(z) for z in zs]
    for sg in(1,-1):
        for i in range(n-1):
            for j in range(3):
                a,b,c,d=[q*V(sg,1,1) for q in(S[i][j],S[i+1][j],S[i+1][j+1],S[i][j+1])]; nn=V(sg*(1 if j else .4),-.5 if j==0 else .05,.1); p.cuad(a,b,c,d,c2 if j<1 else (c1 if j<2 else c1*1.08),n=nn)
            a,b=S[i][3]*V(sg,1,1),S[i+1][3]*V(sg,1,1); p.cuad(a,b,b*V(0,.8,1),a*V(0,.8,1),int_,n=(0,1,0))
    t=S[0]; p.tris([t[3],t[3]*V(-1,1,1),t[0]],[V(0,0,-1)]*3,c1*.9); p.cuad(t[3],t[2],t[2]*V(-1,1,1),t[3]*V(-1,1,1),c1*.9,n=(0,0,-1))
@pieza('barca',380)
def _(p): casco(p,4.6,1.7,.85,C(255,255,255),C(60,90,130)); p.caja(-.75,.75,.5,.58,-.9,-.6,C(190,140,90)); p.caja(-.7,.7,.5,.58,.5,.8,C(190,140,90)); [q.__setitem__(slice(None),[1,0]) for a,w in enumerate(p.w) for q in [w] if np.all(p.c[a][:,0]>250)]
def velero(p,c1,c2):
    casco(p,9,2.7,1.5,C(248,248,250),C(*c1)); p.caja(-.8,.8,1.1,1.75,-1.6,1.4,C(250,250,250)); p.caja(-.82,.82,1.3,1.55,-1.4,1.2,C(60,90,120)); p.tubo([(0,1,.6),(0,12.5,.6)],.07,5,(220,220,226)); p.tubo([(0,2.1,.6),(0,2.1,-3.8)],.05,4,(220,220,226))
    N=6; A=V(0,12.2,.5);
    for k in range(N):
        t0,t1=k/N,(k+1)/N; f=lambda t,u:V(math.sin(u*3.14)*.55*(1-t*.7),2.3+t*9.8,.5-(1-t)*4.2*u); c=C(252,250,244) if k not in(2,3) else C(*c2)
        for j in range(3): u0,u1=j/3,(j+1)/3; p.cuad(f(t0,u0),f(t0,u1),f(t1,u1),f(t1,u0),c,n=V(1,.1,0),mat='hoja')
    for j in range(4): t0,t1=j/4,(j+1)/4; g=lambda t,u:V(math.sin(u*3.14)*.5*(1-t),1.6+t*9.0,(.7+(1-t)*3.4*u)+t*.0); p.cuad(g(t0,0),g(t0,1),g(t1,1),g(t1,0),C(252,250,244) if j else C(*c2),n=V(1,.1,0),mat='hoja')
pieza('velero0',2600)(lambda p:velero(p,(40,80,150),(230,70,60))); pieza('velero1',2600)(lambda p:velero(p,(180,50,50),(60,140,190)))
@pieza('boya',300)
def _(p): p.torno([(.1,-.3),(.55,-.05),(.6,.2),(.35,.5),(.16,1.2),(.0,1.35)],9,(236,84,50)); p.torno([(.36,.55),(.26,.85)],9,(250,250,246))
@pieza('helados',300)
def _(p):
    b=C(255,244,232); ro=C(248,130,160); p.caja(-1.5,1.5,.3,1.2,-1,1,ro); p.caja(-1.5,1.5,1.2,2.5,-1,-.9,b); 
    for x in(-1.42,1.42): p.caja(x-.05,x+.05,1.2,2.5,.86,.96,b)
    for k in range(10): x=-1.7+k*.34; c=C(255,255,255) if k%2 else C(250,110,140); p.cuad((x,2.5,1.7),(x+.34,2.5,1.7),(x+.34,2.95,-1.1),(x,2.95,-1.1),c,n=V(0,.98,.15)); p.cuad((x,2.5,1.7),(x+.34,2.5,1.7),(x+.34,2.28,1.72),(x,2.28,1.72),c*.92,n=(0,0,1))
    p.torno([(.0,3.0),(.42,3.95)],9,(226,170,96),c=(0,0,0)); p.bola((0,4.2,0),.46,(255,226,236),8,6); p.bola((0,4.62,0),.34,(250,150,176),8,6); p.bola((0,4.98,0),.10,(214,40,50),6,4)
    for x in(-1,1): p.torno([(.3,-.08),(.3,.08)],10,(60,60,66),c=(0,0,0)) if False else p.bola((x,.3,1.02),.3,(70,70,76),8,6,az=.25)
# ---------------------------------------------------------------- calle
@pieza('farola',330)
def _(p):
    g=C(236,240,240); p.torno([(.26,0),(.22,.5),(.10,.7),(.075,7.2)],7,g*.92)
    for s in(-1,1): p.tubo([(0,6.6,0),(s*.7,7.35,0),(s*1.9,7.6,0)],[.06,.05,.045],5,g); p.caja(s*1.9-.5,s*1.9+.5,7.5,7.66,-.17,.17,g); p.cuad((s*1.9-.42,7.49,-.13),(s*1.9+.42,7.49,-.13),(s*1.9+.42,7.49,.13),(s*1.9-.42,7.49,.13),C(255,244,206),n=(0,-1,0),luz=1.)
@pieza('banco',110)
def _(p):
    for k in range(4): p.caja(-.9,.9,.42,.47,-.24+k*.13,-.14+k*.13,C(206,150,96))
    for k in range(3): p.caja(-.9,.9,.58+k*.15,.68+k*.15,-.33-k*.03,-.28-k*.03,C(206,150,96))
    for x in(-.7,.7): p.caja(x-.05,x+.05,0,.9,-.34,-.24,(70,84,96)); p.caja(x-.05,x+.05,0,.42,.16,.24,(70,84,96))
@pieza('macetero',200)
def _(p): p.torno([(.75,0),(1.0,.75),(1.08,.75),(1.08,.92),(.9,.92)],8,(240,232,216)); p.torno([(.92,.86),(0,.95)],8,(110,80,56)); mata_=PZ['mata1'][0]; [ (p.v.append(v*V(1,1,1)+V(0,.75,0)),p.n.append(n),p.c.append(c),p.u.append(u),p.w.append(w)) for v,n,c,u,w in zip(mata_.v,mata_.n,mata_.c,mata_.u,mata_.w)]; p.m+=mata_.m
@pieza('cartel',700)
def _(p):          # valla publicitaria: la cara coge el dibujo de la textura (uv2)
    g=C(150,158,166)
    for x in(-3.6,3.6): p.caja(x-.18,x+.18,0,4.2,-.35,.0,g*.8)
    p.caja(-6.2,6.2,3.9,8.5,-.3,.0,g); p.caja(-6.3,6.3,3.75,3.95,-.1,.9,g*.9); p.cuad((-6,4.1,.03),(6,4.1,.03),(6,8.3,.03),(-6,8.3,.03),C(255,255,255),n=(0,0,1),uv2=[[0,1],[1,1],[1,0],[0,0]],mat='cartel')
    for x in(-4,0,4): p.tubo([(x,3.9,.8),(x,3.7,1.3),(x,4.0,1.6)],.04,4,g*.7)
def coche(p,c,tipo):
    w=C(255,255,255); v=C(70,96,116); ng=C(46,46,52); L,H,ca=[(4.0,1.42,(-1.5,.9)),(4.4,1.2,(-1.3,.55)),(4.5,1.75,(-2.1,1.0))][tipo]
    p.caja(-.85,.85,.32,.78,-L/2,L/2,w,uv2=[[1,0]]*4) if False else None
    perf=[(-L/2,.34),(L/2,.34),(L/2+.04,.6),(L/2-.15,.80),(ca[1],.92),(ca[1]-.55,H),(ca[0]+.45,H),(ca[0],.96),(-L/2,.90)]
    p.en((0,0,0)); m=len(perf)
    for i in range(m):
        a,b=perf[i],perf[(i+1)%m]; d=V(b[0]-a[0],b[1]-a[1]); n=V(0,-d[0],d[1])*-1; n=V(0,d[0]*-1,d[1]); n=V(0,-d[0],d[1]); n=n/np.linalg.norm(n); n=n if (n@V(0,(a[1]+b[1])/2-.7,(a[0]+b[0])/2))>0 else -n; cr=i in(4,6); xa=.84 if a[1]<.95 else .66; xb=.84 if b[1]<.95 else .66; p.cuad((-xa,a[1],a[0]),(xa,a[1],a[0]),(xb,b[1],b[0]),(-xb,b[1],b[0]),v if cr else w,n=n,uv2=[[0. if cr else 1.,0]]*4)
    import mapbox_earcut as ec
    q=np.array(perf); t=ec.triangulate_float64(q,np.array([m],np.uint32)).reshape(-1,3)
    for sg in(1,-1):
        P=[V(sg*(.84 if q[i][1]<.95 else .66),q[i][1],q[i][0]) for k in t for i in k]; p.tris(P,[V(sg,.15,0)]*len(P),w,uv2=[[1,0]]*len(P)); a=ca; p.cuad((sg*.80,.98,a[0]+.12),(sg*.80,.98,a[1]-.10),(sg*.69,H-.07,a[1]-.60),(sg*.69,H-.07,a[0]+.52),v,n=V(sg,.2,0))
        for z in(-L*.31,L*.31): p.en((sg*.80,.31,z),rz=0); p.bola((0,0,0),.32,ng,9,6,ax=.35); p.bola((sg*.07,0,0),.17,(200,204,210),7,4,ax=.4); p.pila.pop()
        p.cuad((sg*.45-.16,.62,L/2+.05),(sg*.45+.16,.62,L/2+.05),(sg*.45+.16,.76,L/2-.05),(sg*.45-.16,.76,L/2-.05),C(255,250,226),n=(0,0,1)); p.cuad((sg*.55-.14,.66,-L/2-.02),(sg*.55+.14,.66,-L/2-.02),(sg*.55+.14,.80,-L/2-.02),(sg*.55-.14,.80,-L/2-.02),C(206,40,40),n=(0,0,-1))
    p.pila.pop()
for k in range(3): pieza(f'coche{k}',260)(lambda p:coche(p,None,k))
# ---------------------------------------------------------------- campo
@pieza('molino',900)
def _(p):
    b=C(246,240,226); p.torno([(3.5,0,C(190,110,80)),(3.3,1.6,C(190,110,80)),(3.28,1.6,b*.95),(2.3,9.6,b)],10,b,fac=True); p.torno([(2.55,9.5),(2.75,9.75),(2.55,10.0)],10,(120,76,54)); p.torno([(2.5,10.0),(2.15,11.4),(1.0,12.6),(0,12.9)],10,(168,84,62),fac=True)
    p.caja(-.7,.7,0,2.4,3.1,3.45,(86,120,96)); p.torno([(4.3,3.4),(4.3,3.55)],10,(150,104,70),tapa='ar'); [p.caja(4.2*math.sin(a)-.05,4.2*math.sin(a)+.05,3.5,4.4,4.2*math.cos(a)-.05,4.2*math.cos(a)+.05,(150,104,70)) for a in np.arange(10)*.628+.31]; p.torno([(4.25,4.35),(4.25,4.45)],10,(150,104,70))
    for y,a in((5.6,.0),(7.6,.0),(5.8,2.1),(6.2,-2.1)): r=3.28-(y-1.6)*.1225+.03; p.en((0,0,0),ry=a); p.cuad((-.42,y-.55,r*.955),(.42,y-.55,r*.955),(.42,y+.55,r*.955-.13),(-.42,y+.55,r*.955-.13),C(76,104,126),n=(0,0,1)); p.pila.pop()
    p.tubo([(0,10.7,1.8),(0,10.7,3.2)],.22,6,(110,76,54))
@pieza('aspas',900)
def _(p):          # giran solas (material "gira"): el eje está en el origen
    m=C(150,108,74)
    for k in range(4):
        p.en((0,0,0),rz=k*math.pi/2); p.caja(-.10,.10,0,7.4,-.08,.08,m); 
        for i in range(9): y=1.7+i*.68; p.caja(.05,1.55,y-.03,y+.03,-.03,.03,m)
        p.caja(1.5,1.58,1.6,7.2,-.03,.03,m); p.cuad((.12,1.6,.02),(1.5,1.6,.02),(1.5,7.15,.02),(.12,7.15,.02),C(250,240,214),n=(0,0,1)); p.cuad((.12,1.6,-.02),(1.5,1.6,-.02),(1.5,7.15,-.02),(.12,7.15,-.02),C(230,220,196),n=(0,0,-1)); p.pila.pop()
    p.bola((0,0,.1),.34,(120,84,60),7,5)
for a in range(len(PZ['aspas'][0].m)): PZ['aspas'][0].m[a]='gira'
@pieza('granero',700)
def _(p):
    ro=C(190,62,50); bl=C(248,244,236); p.caja(-5,5,0,4.4,-7,7,ro,sin='r'); P=[(-5.4,4.2),(-3.4,7.0),(0,8.4),(3.4,7.0),(5.4,4.2)]
    for i in range(4): a,b=P[i],P[i+1]; n=V(-(b[1]-a[1]),b[0]-a[0],0); p.cuad((*a,-7.5),(*b,-7.5),(*b,7.5),(*a,7.5),C(120,124,134) if i in(1,2) else C(104,108,120),n=n/np.linalg.norm(n))
    for z,s in((7,1),(-7,-1)): p.extruye([(-5,4.3),(5,4.3),(3.4,6.9),(0,8.3),(-3.4,6.9)],z-.02,z+.02,ro)
    p.caja(-1.9,1.9,0,3.4,7.0,7.12,bl); p.caja(-1.7,1.7,.15,3.25,7.1,7.16,ro*1.06); 
    for a,b in(((-1.7,.15),(1.7,3.25)),((1.7,.15),(-1.7,3.25))): p.tubo([(a[0],a[1],7.2),(b[0],b[1],7.2)],.09,4,bl)
    p.caja(-.8,.8,5.0,6.3,7.0,7.12,bl); p.caja(-.62,.62,5.15,6.15,7.1,7.16,C(70,60,60)); [p.caja(x-.08,x+.08,0,4.4,7.0,7.08,bl) for x in(-4.95,4.95)]; p.torno([(1.6,0),(1.6,8.5)],10,(206,212,216),c=(7.4,0,-4)); p.torno([(1.6,8.5),(1.2,9.6),(0,10.2)],10,(176,186,194),c=(7.4,0,-4))
@pieza('balas',260)
def _(p):
    h=C(236,204,112)
    for x,y,z in((-1.3,.7,0),(1.3,.7,.1),(0,1.95,.05),(3.9,.7,.8)): p.en((x,y,z),rx=0,rz=0,ry=.1*x); [p.tris([(0,0,s*.75),(math.sin(a)*.7*1.0,math.cos(a)*.7,s*.75),(math.sin(a+.7854)*.7,math.cos(a+.7854)*.7,s*.75)],[V(0,0,s)]*3,[h*.9,h*1.05,h*1.05]) for s in(-1,1) for a in np.arange(8)*.7854]; [p.cuad((math.sin(a)*.7,math.cos(a)*.7,-.75),(math.sin(a+.7854)*.7,math.cos(a+.7854)*.7,-.75),(math.sin(a+.7854)*.7,math.cos(a+.7854)*.7,.75),(math.sin(a)*.7,math.cos(a)*.7,.75),h*(.82+.2*max(0,math.cos(a+.4))),n=V(math.sin(a+.39),math.cos(a+.39),0)) for a in np.arange(8)*.7854]; p.pila.pop()
@pieza('globo',3000)
def _(p):          # globo aerostático: gajos con tinte
    n=16; pr=[(.9,-9.2),(2.6,-7.0),(5.2,-3.6),(6.7,0),(6.6,2.6),(5.3,5.2),(2.9,7.0),(0,7.7)]
    for k in range(n):
        a,b=k*math.tau/n,(k+1)*math.tau/n; ti=1. if (k//2)%2==0 else 0.; c=C(255,255,255) if ti else C(255,236,150)
        for i in range(len(pr)-1):
            (r0,y0),(r1,y1)=pr[i],pr[i+1]; f=lambda r,y,q:V(math.sin(q)*r,y,math.cos(q)*r); d=V(y1-y0,-(r1-r0)); d/=np.linalg.norm(d); m=(a+b)/2; ba=.80+.22*(i/6); p.cuad(f(r0,y0,a),f(r0,y0,b),f(r1,y1,b),f(r1,y1,a),c*ba if i!=3 else C(250,250,250),n=np.array([V(math.sin(q)*d[0],d[1],math.cos(q)*d[0]) for q in(a,b,b,a)]),uv2=[[ti if i!=3 else 0.,0]]*4)
    p.caja(-.75,.75,-12.6,-11.5,-.75,.75,C(176,126,76)); [p.tubo([(x*.7,-11.5,z*.7),(x*.62,-9.2,z*.62)],.03,3,(90,80,70)) for x in(-1,1) for z in(-1,1)]
@pieza('gaviota',420)
def _(p):          # aletea el shader: mece = distancia al cuerpo
    w=C(250,250,252); g=C(176,186,200); p.bola((0,0,0),.16,w,6,5,az=3.0,ay=.8); p.tris([(0,.02,.45),(.05,0,.5),(0,-.03,.66)],[V(0,1,0)]*3,(250,170,60)); p.tris([(-.14,0,-.42),(.14,0,-.42),(0,.02,-.75)],[V(0,1,0)]*3,w,mat='ave'); 
    for s in(-1,1): p.cuad((s*.08,.03,.2),(s*.08,.03,-.2),(s*.75,.03,-.18),(s*.72,.03,.18),[w,w,g,g],n=(0,1,0),mece=np.array([0,0,.5,.5]),mat='ave'); p.tris([(s*.72,.03,.18),(s*.75,.03,-.18),(s*1.45,.03,-.22)],[V(0,1,0)]*3,[g,g,C(70,74,84)],mece=[.5,.5,1.],mat='ave')
if __name__=='__main__':
    import suelo as S
    S.MAL.clear(); info={}
    for k,(nom,(p,ve)) in enumerate(PZ.items()):
        info[nom]=[k,ve]
        for mt,v,n,u,w,c,i in p.malla(): S.mete('pieza',k,mt,v,n,u,w,c,i)
        print(f'{nom}:{p.ntri()}',end=' ')
    print(); S.guarda('piezas'); json.dump(info,open('/tmp/costa/piezas_info.json','w'))
