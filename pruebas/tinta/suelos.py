#!/usr/bin/env python3
"""Suelos, muro y tejado: casan por los cuatro bordes. Cada piedra lleva su semilla, así sus copias al otro lado son idénticas."""
from trazo import *
import sys
def mosaico(nom,n,ppm,sem,fn,**k):
    H_=Hoja(n,n,ppm,sem,casa=True); H_.celda(0,0,n,n); L=n/ppm; H_.pinta(R4(-1,-1,L+2,L+2),(200,190,170),0,pared=1.); fn(H_,L); im=H_.sale(**k); im[...,3]=1; guarda(im[...,:3],f'/tmp/tinta/{nom}.png',False); return im
def copias(H_,L,id_,P,fn):
    P=np.asarray(P,float); a,b=P.min(0),P.max(0)
    for dx in(-L,0,L):
        for dy in(-L,0,L):
            if b[0]+dx<-.1 or a[0]+dx>L+.1 or b[1]+dy<-.1 or a[1]+dy>L+.1: continue
            H_.R=np.random.default_rng(id_); H_._d=(dx,dy); fn(P+np.array([dx,dy]))
def adoquin(H_,L):
    """hiladas de adoquín algo onduladas"""
    R=np.random.default_rng(3); n=28; h=L/n; H_.pinta(R4(-1,-1,L+2,L+2),(128,116,98),0)
    for j in range(n):
        m=int(R.integers(17,21)); xs=(np.arange(m)+R.uniform(-.18,.18,m))*L/m+R.uniform(0,.3); on=lambda x:.035*np.sin(x/L*6.2832+j*.7)+.02*np.sin(x/L*12.566+j*1.9)
        for i in range(m):
            x0,x1=xs[i]+.012,(xs[i+1] if i<m-1 else xs[0]+L)-.012; y0,y1=j*h+.010,(j+1)*h-.010; b=.045; P=[(x0+b,y0),(x1-b,y0),(x1,y0+b),(x1,y1-b),(x1-b,y1),(x0+b,y1),(x0,y1-b),(x0,y0+b)]; P=[(a,q+on(a)) for a,q in P]; k=R.uniform(.80,1.12); t=R.uniform(-8,8); cc=[min(255,v*k) for v in(182+t,168,142-t)]
            def f(Q,cc=cc,k=k): H_.pinta(Q,cc,.7); H_.linea(Q,.020,.6,cerrar=True,al=.62); (H_.R.random()<.35) and H_.linea([Q[0]+(.05,.04),Q[1]+(-.12,.05)],.010,.5,al=.5); (H_.R.random()<.3) and H_.aguada([Q[2],Q[3],Q[4],(Q[4]+Q[1])/2,(Q[1]+Q[2])/2],.86,.6)
            copias(H_,L,j*100+i,P,f)
def losa(H_,L):
    """losas grandes irregulares (celdas de Voronoi redondeadas)"""
    from scipy.spatial import Voronoi
    R=np.random.default_rng(6); g=4; pt=np.array([[(i+.5*(j%2)+R.uniform(.12,.88)*.7)*L/g%L,(j+R.uniform(.15,.85))*L/g] for j in range(g) for i in range(g)]); al=np.concatenate([pt+np.array([dx,dy])*L for dx in(-1,0,1) for dy in(-1,0,1)]); V=Voronoi(al); H_.pinta(R4(-1,-1,L+2,L+2),(118,104,82),0); o=4*len(pt)
    for i in range(len(pt)):
        P=V.vertices[V.regions[V.point_region[o+i]]]; c=P.mean(0); a=np.argsort(np.arctan2(P[:,1]-c[1],P[:,0]-c[0])); P=P[a]; d=np.hypot(*(P-c).T); P=c+(P-c)*((d-.030)/d)[:,None]; Q=[]
        for k in range(len(P)): p,q,r=P[k-1],P[k],P[(k+1)%len(P)]; [Q.append(q+(z-q)*min(.25,.09/max(1e-3,np.hypot(*(z-q))))) for z in(p,r)]
        k=R.uniform(.86,1.10); t=R.uniform(-8,10); cc=[min(255,v*k) for v in(196+t,180,146-t)]
        def f(P,cc=cc):
            H_.pinta(P,cc,1.2); c=P.mean(0); H_.linea(P,.026,1.1,cerrar=True,al=.85); H_.aguada(np.r_[P[:4],[c]],.90,2.) if len(P)>5 else 0
            for _ in range(H_.R.integers(2,5)): a=c+H_.R.uniform(-.32,.32,2); H_.linea([a,a+H_.R.uniform(-.10,.16,2)],.011,.6,al=.55)
            if H_.R.random()<.3: a=c+H_.R.uniform(-.25,.25,2); H_.linea([a,a+(.12,.10),a+(.20,.28),a+(.34,.36)],.013,.8,al=.7)
        copias(H_,L,i,Q,f)
def muro(H_,L):
    """mampostería"""
    R=np.random.default_rng(9); H_.pinta(R4(-1,-1,L+2,L+2),(140,122,92),0); y=0; j=0; hs=R.uniform(.30,.52,16); hs=hs/hs.sum()*L
    for h in hs:
        m=int(R.integers(7,11)); w=R.uniform(.6,1.4,m); w=w/w.sum()*L; x=R.uniform(0,.8)
        for i in range(m):
            b=.05; P=np.array([(x+b,y+.015),(x+w[i]-b,y+.02),(x+w[i]-.015,y+b),(x+w[i]-.018,y+h-b),(x+w[i]-b,y+h-.015),(x+b,y+h-.02),(x+.015,y+h-b),(x+.015,y+b)])+R.uniform(-.018,.018,(8,2)); k=R.uniform(.80,1.12); t=R.uniform(-10,8); cc=[min(255,v*k) for v in(200+t,180,140-t)]
            def f(P,cc=cc): H_.pinta(P,cc,1.); H_.linea(P,.024,.9,cerrar=True,al=.8); H_.aguada([P[0],P[1],P[2],(P[2]+P[3])/2,(P[0]+P[7])/2],.86,1.); H_.R.random()<.4 and H_.linea([P[6]+(.08,-.04),P[5]+(.22,-.05)],.011,.5,al=.5)
            copias(H_,L,j*50+i,P,f); x+=w[i]
        y+=h; j+=1
def teja(H_,L):
    """teja curva: canales verticales y solapes"""
    R=np.random.default_rng(12); n=16; m=10; w=L/n; h=L/m; H_.pinta(R4(-1,-1,L+2,L+2),(150,84,58),0)
    for i in range(n):
        for j in range(m):
            x=i*w; y=j*h+(.012 if i%2 else 0); k=R.uniform(.80,1.14); t=R.uniform(-14,14); cc=[max(0,min(255,v*k)) for v in(204+t,122+t*.4,84)]
            P=[(x+w*.10,y+.05),(x+w*.30,y+.012),(x+w*.70,y+.012),(x+w*.90,y+.05),(x+w*.86,y+h+.03),(x+w*.14,y+h+.03)]
            def f(P,cc=cc): H_.pinta(P,cc,.6); H_.aguada([P[2],P[3],P[4],(P[4]*.7+P[5]*.3)],.78,.6); H_.linea([P[0],P[1],P[2],P[3]],.026,.6); H_.linea([P[3],P[4]],.018,.5,al=.8); H_.linea([P[0],P[5]],.014,.5,al=.6)
            copias(H_,L,i*40+j,P,f)
def firme(H_,L):
    """calzada vieja alisada: parches, grietas y chinas"""
    R=np.random.default_rng(15); H_.pinta(R4(-1,-1,L+2,L+2),(168,162,146),0)
    for i in range(6): c=R.uniform(0,L,2); a,b=R.uniform(.5,1.3),R.uniform(.35,.9); P=[c+(a*math.cos(t)*R.uniform(.7,1.2),b*math.sin(t)*R.uniform(.7,1.2)) for t in np.linspace(0,5.9,12)]; k=R.uniform(.93,.97); copias(H_,L,i,P,lambda P,k=k:H_.aguada(P,k,3.))
    for i in range(0): c=R.uniform(0,L,2); a,b=R.uniform(.5,1.1),R.uniform(.4,.8); copias(H_,L,40+i,[c+(-a,-b),c+(a,-b),c+(a,b),c+(-a,b)],lambda P:(H_.pinta(P,(160,148,126),1.),H_.linea(P,.020,1.,cerrar=True,al=.6)))
    for i in range(17):
        q=[R.uniform(0,L,2)]; d=R.uniform(0,6.28)
        for _ in range(R.integers(4,10)): d+=R.uniform(-.7,.7); q.append(q[-1]+.26*np.array([math.cos(d),math.sin(d)]))
        copias(H_,L,80+i,q,lambda P:H_.linea(P,.017,1.,al=.62))
    for i in range(70): c=R.uniform(0,L,2); copias(H_,L,200+i,[c,c+R.uniform(-.09,.09,2)],lambda P:H_.linea(P,.012,.4,al=.45))
im=[mosaico('c_adoquin',1024,1024/7,21,adoquin),mosaico('c_losa',512,512/5,22,losa),mosaico('c_muro',512,512/6.4,23,muro),mosaico('c_teja',512,512/4.,24,teja),mosaico('c_firme',512,512/8.,25,firme)]
v=np.concatenate([cv2.resize(im[0],(512,512),interpolation=cv2.INTER_AREA)]+[np.roll(q,(200,200),(0,1)) for q in im[1:4]],1); guarda(v[...,:3],'/tmp/tinta/ver2.png',False)
