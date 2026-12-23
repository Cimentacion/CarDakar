#!/usr/bin/env python3
"""Torres y tiendas de la ciudad, casas del pueblo blanco. La fachada (ventanas y terrazas) la dibuja el material "torre": uv2 = metros, uv.x = tipo."""
import numpy as np, math
from forma import *
from piezas import pieza,PZ
C=lambda *a:np.array(a,float)
def muro(p,a,b,y0,y1,col,tipo,u0=0.):
    """pared de a hasta b (x,z), por fuera a la derecha de a→b"""
    a=np.asarray(a,float);b=np.asarray(b,float); L=np.hypot(*(b-a)); n=V((b-a)[1],0,-(b-a)[0])/L*-1; n=V(-(b-a)[1],0,(b-a)[0])/L; h=y1-y0; p.cuad((a[0],y0,a[1]),(b[0],y0,b[1]),(b[0],y1,b[1]),(a[0],y1,a[1]),np.array([np.asarray(col)*.9,np.asarray(col)*.9,col,col],float),n=n,uv2=[[u0,0],[u0+L,0],[u0+L,h],[u0,h]],mece=tipo,mat='torre'); return u0+L
def bloque(p,x0,x1,z0,z1,y0,y1,col,tipos=(1,0,1,0),techo=C(214,208,200),pret=.9):
    """torre rectangular; tipos: frente(+z), izquierda(+x), detrás, derecha"""
    P=[(x0,z1),(x1,z1),(x1,z0),(x0,z0)]; 
    for (a,b),t in zip(((P[0],P[1]),(P[1],P[2]),(P[2],P[3]),(P[3],P[0])),tipos):
        # hacia fuera
        n=V(b[1]-a[1],0,-(b[0]-a[0])); q=(a,b) ; m=V((a[0]+b[0])/2-(x0+x1)/2,0,(a[1]+b[1])/2-(z0+z1)/2); nn=V(-(b[1]-a[1]),0,b[0]-a[0]); 
        if nn@m<0: a,b=b,a
        muro(p,a,b,y0,y1,col,t)
    p.cuad((x0,y1,z1),(x1,y1,z1),(x1,y1,z0),(x0,y1,z0),techo,n=(0,1,0))
    if pret: 
        for a in((x0,x1,z1-.3,z1),(x0,x1,z0,z0+.3),(x0,x0+.3,z0+.3,z1-.3),(x1-.3,x1,z0+.3,z1-.3)): p.caja(a[0],a[1],y1,y1+pret,a[2],a[3],C(*col)*1.02,sin='a')
def terrazas(p,x0,x1,z,y0,y1,sal,col,sg=1,paso=3.2):
    """losas de terraza que sobresalen"""
    y=y0
    while y<y1-1: zz=z+sg*sal; p.caja(x0,x1,y-.14,y+.14,min(z,zz),max(z,zz),C(*col)*1.03,sin='f' if sg>0 else 't'); p.caja(x0,x1,y+.14,y+1.05,min(zz,zz-sg*.08),max(zz,zz-sg*.08),C(*col)*.98 if int(y/paso)%1==0 else col,sin='a'); y+=paso
W_=C(250,248,242)
@pieza('torre0',3500)
def _(p):          # hotel plancha con terrazas al mar y piscina
    p.caja(-19,19,0,4.6,-9,13,C(236,226,208)); p.cuad((-18,.4,13.05),(18,.4,13.05),(18,4.0,13.05),(-18,4.0,13.05),C(70,110,130),n=(0,0,1)); bloque(p,-15,15,-6,5,4.6,62,(255,255,255),(1,0,1,0)); terrazas(p,-15,15,5,8,61,1.5,(255,255,255)); p.caja(-15.6,-14.6,4.6,64,-6.2,6.8,C(255,255,255)); p.caja(14.6,15.6,4.6,64,-6.2,6.8,C(255,255,255)); p.caja(-5,5,62,66,-4,3,C(232,226,216)); p.caja(-7,7,4.6,4.7,7,11.6,C(80,200,214))
@pieza('torre1',3500)
def _(p):          # torre esbelta en escalones
    p.caja(-12,12,0,5,-10,10,C(226,216,200)); p.cuad((-11,.4,10.05),(11,.4,10.05),(11,4.2,10.05),(-11,4.2,10.05),C(64,98,120),n=(0,0,1)); bloque(p,-9,9,-7,7,5,54,(255,255,255),(0,1,0,1)); bloque(p,-7,7,-5.5,5.5,54,88,(255,255,255),(0,1,0,1)); bloque(p,-4.6,4.6,-3.6,3.6,88,104,(255,255,255),(2,2,2,2)); p.torno([(1.4,104),(.9,108),(.18,109),(.10,124)],6,C(240,240,244)); [p.caja(x-.5,x+.5,5,90,-7.4,7.4,C(255,255,255)*.97,sin='a') for x in(-9.1,9.1)] if False else None
@pieza('torre2',3500)
def _(p):          # torre redonda de cristal con anillos
    pr=[(11,5),(11,72)]; n=16
    for k in range(n):
        a,b=k*math.tau/n,(k+1)*math.tau/n; A,B=(math.sin(a)*11,math.cos(a)*11),(math.sin(b)*11,math.cos(b)*11); m=(a+b)/2; p.cuad((A[0],5,A[1]),(B[0],5,B[1]),(B[0],72,B[1]),(A[0],72,A[1]),C(255,255,255),n=np.array([V(math.sin(q),0,math.cos(q)) for q in(a,b,b,a)]),uv2=[[k*4.3,0],[k*4.3+4.3,0],[k*4.3+4.3,67],[k*4.3,67]],mece=2,mat='torre')
    p.torno([(13.5,0),(13.5,5),(0,5.2)],16,C(236,230,220)); p.torno([(13.55,.5),(13.55,4.2)],16,C(70,110,136)); [p.torno([(11.2,y),(11.9,y+.2),(11.9,y+.9),(11.2,y+1.1)],16,C(250,250,250)) for y in(18,31,44,57,70.5)]; p.torno([(11.6,72),(11.6,73.2),(7,73.4),(7,78),(0,79)],16,C(238,236,232))
@pieza('torre3',3500)
def _(p):          # dos torres unidas en arco
    for x in(-13,5): bloque(p,x,x+8,-6,6,4,96,(255,255,255),(0,1,0,1),pret=0)
    p.caja(-15,15,0,4,-9,9,C(230,222,208)); bloque(p,-13,13,-6,6,96,112,(255,255,255),(2,2,2,2)); n=8
    for i in range(n):
        a,b=math.pi*i/n,math.pi*(i+1)/n; f=lambda q:(-5*math.cos(q),96-9+9*math.sin(q)); (x0,y0),(x1,y1)=f(a),f(b)
        for z,s in((6,1),(-6,-1)): p.cuad((x0,y0,z),(x1,y1,z),(x1,96.2,z),(x0,96.2,z),C(244,240,232),n=(0,0,s))
        p.cuad((x0,y0,6),(x1,y1,6),(x1,y1,-6),(x0,y0,-6),C(200,196,190),n=(0,-1,0))
    p.torno([(.8,112),(.12,114),(.1,128)],6,C(240,240,244),c=(0,0,0))
@pieza('torre4',3500)
def _(p):          # hotel en terrazas, como una pirámide
    for i in range(9): w=21-i*1.7; bloque(p,-w,w,-8,8-i*1.35,i*4.2,(i+1)*4.2,(255,255,255),(1,0,0,0),pret=0); p.caja(-w,w,(i+1)*4.2,(i+1)*4.2+.9,8-i*1.35-.25,8-i*1.35,C(255,255,255),sin='a'); [p.bola((x,(i+1)*4.2+.6,8-i*1.35-.7),.62,C(120,180,80),5,4,ay=.8) for x in np.arange(-w+2,w-1,4.6)]
    p.caja(-4,4,37.8,43,-6,-1,C(240,236,228))
@pieza('torre5',3500)
def _(p):          # bloque de apartamentos con toldos
    bloque(p,-12,12,-7,7,0,40,(255,255,255),(1,0,1,0)); terrazas(p,-12,12,7,6.4,39,1.3,(255,255,255)); r=np.random.default_rng(4); p.caja(-12.3,-11.6,0,41,-7.2,8.4,C(255,255,255)*.98); p.caja(11.6,12.3,0,41,-7.2,8.4,C(255,255,255)*.98); p.caja(-.35,.35,0,41,7,8.4,C(255,255,255)*.98)
    for i in range(10):
        for x in(-9.6,-5.6,-1.9+3.9,6.0,9.8):
            if r.random()<.45: y=6.4+i*3.2+2.6; p.cuad((x-1.6,y,7.1),(x+1.6,y,7.1),(x+1.6,y-.9,8.6),(x-1.6,y-.9,8.6),C(255,255,255),n=(0,.8,.6),uv2=[[1,0]]*4)
    p.caja(-3,3,40,43.4,-4,2,C(230,224,214)); [p.torno([(1.1,40),(1.1,42.4),(0,42.8)],8,C(206,210,216),c=(x,0,-3)) for x in(-8,8)]
@pieza('tienda0',520)
def _(p):          # bajos con toldo y dos pisos
    w=C(255,255,255); p.caja(-7,7,0,11,-6,0,w,uv2=[[1,0]]*4,sin='a'); p.caja(-7.2,7.2,11,11.7,-6.2,.25,C(250,246,238)); p.cuad((-6.4,.2,.03),(6.4,.2,.03),(6.4,3.0,.03),(-6.4,3.0,.03),C(64,92,108),n=(0,0,1)); [p.caja(x-.2,x+.2,0,3.2,0,.14,C(250,246,238)) for x in(-6.6,-2.2,2.2,6.6)]
    for k in range(14): x=-7+k; c=C(250,250,248) if k%2 else C(226,66,58); p.cuad((x,3.6,.02),(x+1,3.6,.02),(x+1,2.9,2.0),(x,2.9,2.0),c,n=(0,.94,.34)); p.cuad((x,2.9,2.0),(x+1,2.9,2.0),(x+1,2.6,2.02),(x,2.6,2.02),c*.95,n=(0,0,1))
    for y in(4.6,7.9):
        for x in(-4.8,-1.6,1.6,4.8): p.caja(x-.62,x+.62,y,y+1.9,0,.08,C(250,248,244)); p.cuad((x-.48,y+.12,.1),(x+.48,y+.12,.1),(x+.48,y+1.78,.1),(x-.48,y+1.78,.1),C(76,112,130),n=(0,0,1)); [p.caja(x+s*.92-.28,x+s*.92+.28,y,y+1.9,0,.07,C(70,130,150)) for s in(-1,1)]
@pieza('tienda1',520)
def _(p):          # heladería de esquina redonda
    w=C(255,255,255); p.caja(-6,6,0,7.6,-7,-.6,w,uv2=[[1,0]]*4,sin='a'); p.caja(-6.3,6.3,7.6,8.2,-7.2,-.3,C(252,250,244)); p.caja(-6.2,6.2,3.4,3.7,-.7,1.4,C(252,250,244)); p.cuad((-5.4,.3,-.57),(5.4,.3,-.57),(5.4,3.0,-.57),(-5.4,3.0,-.57),C(66,100,116),n=(0,0,1)); [p.torno([(.12,0),(.12,3.4)],6,C(240,120,150),c=(x,0,1.1)) for x in(-5.6,-1.9,1.9,5.6)]; [p.cuad((x-.9,4.6,-.57),(x+.9,4.6,-.57),(x+.9,6.4,-.57),(x-.9,6.4,-.57),C(76,112,130),n=(0,0,1)) for x in(-3.8,0,3.8)]; p.caja(-2.6,2.6,8.2,9.8,-1.4,-1.1,C(236,80,130))
    for k in range(4): x=-4.4+k*2.9; p.torno([(.05,0),(.05,.75)],4,(90,90,96),c=(x,0,3)); p.torno([(.6,.75),(.6,.8)],8,C(250,250,250),c=(x,0,3),tapa='r'); [p.caja(x+s*.95-.2,x+s*.95+.2,0,.48,2.8,3.2,C(240,120,150)) for s in(-1,1)]
# ---------------------------------------------------------------- pueblo blanco
BL,AZ,TE=C(255,253,246),C(48,116,196),C(214,204,190)
def vent(p,x,y,z,w=.42,h=.62,c=AZ): p.caja(x-w-.1,x+w+.1,y-h-.1,y+h+.1,z,z+.05,BL*.96); p.cuad((x-w,y-h,z+.06),(x+w,y-h,z+.06),(x+w,y+h,z+.06),(x-w,y+h,z+.06),C(58,84,104),n=(0,0,1)); [p.caja(x+s*(w+.27)-.2,x+s*(w+.27)+.2,y-h,y+h,z,z+.06,c) for s in(-1,1)]
def puerta(p,x,z,c=AZ,h=2.2): p.caja(x-.72,x+.72,0,h+.18,z,z+.05,BL*.94); p.cuad((x-.55,0,z+.07),(x+.55,0,z+.07),(x+.55,h,z+.07),(x-.55,h,z+.07),c,n=(0,0,1)); p.cuad((x-.04,0,z+.08),(x+.04,0,z+.08),(x+.04,h,z+.08),(x-.04,h,z+.08),c*.7,n=(0,0,1))
def cubo(p,x0,x1,y0,y1,z0,z1): p.caja(x0,x1,y0,y1,z0,z1,BL,ar=.98,ab=.86,sin='a'); g=.22; [p.caja(*q,BL*1.0,sin='a') for q in((x0-.05,x1+.05,y1,y1+.45,z1-g,z1+.05),(x0-.05,x1+.05,y1,y1+.45,z0-.05,z0+g),(x0-.05,x0+g,y1,y1+.45,z0+g,z1-g),(x1-g,x1+.05,y1,y1+.45,z0+g,z1-g))]
def cupula(p,x,y,z,r,c=AZ): p.torno([(r*1.04,y),(r*1.04,y+r*.35)],12,BL,c=(x,0,z)); p.torno([(r,y+r*.35,c*.86),(r*.93,y+r*.75,c),(r*.70,y+r*1.12,c*1.08),(r*.36,y+r*1.32,c*1.14),(0,y+r*1.4,c*1.18)],12,c,c=(x,0,z)); p.torno([(.06,y+r*1.38),(.05,y+r*1.38+.7)],4,C(250,246,230),c=(x,0,z)); p.caja(x-.22,x+.22,y+r*1.38+.42,y+r*1.38+.52,z-.04,z+.04,C(250,246,230))
@pieza('casa0',760)
def _(p): cubo(p,-4,4,-3,3.6,-4,3); cubo(p,-4,.6,3.6,6.8,-4,0); puerta(p,-1.6,3); vent(p,1.8,1.9,3); vent(p,-1.8,5.2,0); p.caja(2.4,2.6,0,2.6,3,5.2,TE*.0+C(176,130,84)) if False else None; [p.caja(3.95,5.2,k*.6-.6,k*.6,3-k*.7-.7,3-k*.7,BL*.96) for k in range(1,7)]; [p.tubo([(x,3.6,2.6),(x,6.0,2.6)],.07,4,C(176,130,84)) for x in(1.2,3.6)]; [p.caja(.8,3.9,6.0,6.1,z,z+.09,C(176,130,84)) for z in np.arange(.2,2.9,.5)]; p.bola((1.6,6.1,1.6),.8,C(236,80,150),6,4,ay=.45,ruido=.3)
@pieza('casa1',760)
def _(p): cubo(p,-3.4,3.4,-3,4.0,-3.4,3.4); cupula(p,0,4.0,0,2.7); puerta(p,0,3.4,h=2.3); vent(p,-2.2,2.3,3.4,.3); vent(p,2.2,2.3,3.4,.3); cubo(p,3.4,6.4,-3,2.8,-3,2.2); vent(p,4.9,1.6,2.2)
@pieza('casa2',760)
def _(p): cubo(p,-5,2,-3,3.4,-3.6,3.2); cubo(p,-2,5,3.4,6.6,-3.6,1.4); cubo(p,2,5,-3,3.4,-3.6,1.4); puerta(p,-3.2,3.2,C(226,96,70)); vent(p,-.6,1.8,3.2,c=C(226,96,70)); vent(p,0,5.0,1.4,c=C(226,96,70)); vent(p,3.2,5.0,1.4,c=C(226,96,70)); vent(p,3.4,1.8,1.4,c=C(226,96,70)); p.torno([(.32,3.4),(.32,5.2)],8,BL,c=(-4.2,0,-2.6)); p.torno([(.42,5.2),(.1,5.8)],8,BL*.94,c=(-4.2,0,-2.6))
@pieza('casa3',760)
def _(p):
    p.caja(-4.4,4.4,-3,4.2,-3.2,3.2,BL,ab=.86,sin='ra'); n=8          # bóveda de cañón
    for i in range(n): a,b=math.pi*i/n,math.pi*(i+1)/n; f=lambda q:(-4.4*math.cos(q),4.2+1.9*math.sin(q)); (x0,y0),(x1,y1)=f(a),f(b); p.cuad((x0,y0,3.2),(x1,y1,3.2),(x1,y1,-3.2),(x0,y0,-3.2),BL*.98,n=np.array([V(-math.cos(q),math.sin(q),0) for q in(a,b,b,a)])); [p.tris([(x0,4.2,z),(x1,4.2,z),(x1,y1,z)],[V(0,0,s)]*3,BL) or p.tris([(x0,4.2,z),(x1,y1,z),(x0,y0,z)],[V(0,0,s)]*3,BL) for z,s in((3.2,1),(-3.2,-1))]
    puerta(p,0,3.2,C(70,150,150)); vent(p,-2.7,2.0,3.2,c=C(70,150,150)); vent(p,2.7,2.0,3.2,c=C(70,150,150)); p.torno([(.62,4.7),(.62,4.75)],10,C(58,84,104),c=(0,0,3.24)) if False else None
@pieza('iglesia',1800)
def _(p):
    cubo(p,-6,6,-3,9,-12,4); cupula(p,0,9,-6,4.6); p.extruye([(-6,9),(6,9),(3.6,11.4),(0,13.4),(-3.6,11.4)],3.4,4.0,BL,BL*.95); puerta(p,0,4,AZ,3.6); p.torno([(1.0,0)],3,BL) if False else None; vent(p,0,8.2,4,.5,.7); 
    for x in(-8.6,): 
        cubo(p,x-1.9,x+1.9,-3,13,-1,3); 
        for a in((-1.7,-1.0),(1.0,1.7)): [p.caja(x+a[0],x+a[1],13.4,17.4,1+b[0],1+b[1],BL) for b in((-1.7,-1.0),(1.0,1.7))]
        p.caja(x-1.9,x+1.9,17.2,18,-.9,2.9,BL); cupula(p,x,18,1,1.7); p.torno([(.65,14.4),(.5,15.4),(.2,15.9),(0,16)],8,C(196,150,60),c=(x,0,1))
@pieza('molino2',1500)
def _(p): p.torno([(3.6,-3,BL*.92),(3.4,0,BL*.95),(2.9,7.6,BL)],12,BL); p.torno([(3.2,7.5),(2.6,9.0),(0,10.6)],12,C(196,170,120)); puerta(p,0,3.25); p.tubo([(0,8.0,1.5),(0,8.0,3.9)],.16,5,C(150,110,76)); [vent(p,0,5.2,2.95,.3,.4)]
@pieza('pergola',400)
def _(p): [p.torno([(.2,0),(.2,2.8)],7,BL,c=(x,0,z)) for x in(-3,0,3) for z in(-1.6,1.6)]; [p.caja(-3.5,3.5,2.8,2.95,z-.08,z+.08,C(176,130,84)) for z in(-1.6,1.6)]; [p.caja(x-.05,x+.05,2.95,3.07,-2.1,2.1,C(176,130,84)) for x in np.arange(-3.3,3.4,.6)]; [p.bola((x,3.1,z),.8,c,6,4,ay=.5,ruido=.3,sem=int(x*3)) for x,z,c in((-2.4,.8,C(236,80,150)),(-.6,-.6,C(244,110,170)),(1.6,.7,C(226,70,140)))]; [p.caja(x-.35,x+.35,0,.75,-.35,.35,AZ) for x in(-1.5,1.5)]
