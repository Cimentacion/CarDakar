#!/usr/bin/env python3
"""Mallas del circuito de neón a partir de /tmp/circ/plano.npz: pista, casco, barreras, impulsos, arcos, gradas, pilares y ciudad.
Deja /tmp/circ/mallas.json + .bin (los pasa a .res importar.gd)."""
import numpy as np, json
from scipy.spatial import cKDTree
Z=np.load('/tmp/circ/plano.npz',allow_pickle=True)
P,T,N,W,K,tema,L=Z['P'],Z['T'],Z['N'],Z['W'],Z['K'],Z['tema'],int(Z['L']); X=np.cross(N,T); X/=np.linalg.norm(X,axis=1)[:,None]
marc={k:float(v) for k,v in Z['marc']}
R=np.random.default_rng(5)
NEON=np.array([[.20,.90,1.0],[1.0,.22,.80],[1.0,.50,.12],[.55,1.0,.20],[1.0,.80,.16],[.12,1.0,.70],[1.0,.20,.34],[.26,.46,1.0]])
from scipy.ndimage import gaussian_filter1d as gf
COL=gf(NEON[tema],34,axis=0,mode='wrap')
# rampas: [desde, sube, hasta, alto]; hueco (puente de luz) detrás
RAMPAS=[[marc['salto']+70,marc['salto']+128,5.2]]
HUECOS=[[marc['salto']+129,marc['salto']+318]]
def rampa(s):
    s=s%L
    for a,b,h in RAMPAS:
        if a<=s<=b: u=(s-a)/(b-a); return h*u*u*(1.6-.6*u)
    return 0.
def hueco(s):
    s=s%L; return any(a<=s<b for a,b in HUECOS)
def en(s):
    s=s%L; i=int(s)%L; j=(i+1)%L; u=s-int(s)
    f=lambda A:A[i]*(1-u)+A[j]*u
    return f(P),f(T),f(N),f(X),f(W),f(K),f(COL)
def pt(s,x,y,m=None):
    p,t,n,xx,w,k,c=m or en(s)
    if k>1e-5:
        th=x*k; r=1/k; return p+xx*(np.sin(th)*(r-y))+n*(r-(r-y)*np.cos(th)), -xx*np.sin(th)+n*np.cos(th), xx*np.cos(th)+n*np.sin(th)
    return p+xx*x+n*y,n,xx

class Malla:
    def __init__(s): s.v=[];s.n=[];s.u=[];s.u2=[];s.c=[];s.i=[]
    def add(s,v,n,u,c,i,u2=None):
        b=len(s.v); s.v+=[list(map(float,q)) for q in v]; s.n+=[list(map(float,q)) for q in n]; s.u+=[list(map(float,q)) for q in u]; s.c+=[list(map(float,q)) for q in c]; s.u2+=[list(map(float,q)) for q in (u2 if u2 is not None else [[0,0]]*len(v))]; s.i+=[int(b+q) for q in i]
    def quad(s,a,b,c,d,n,uv,col,u2=None): s.add([a,b,c,d],[n]*4,uv,[col]*4 if np.ndim(col)==1 else col,[0,1,2,0,2,3],u2)
    def tira(s,fA,fB=None): pass
G={}      # (grupo, trozo) -> {mat: Malla}
def m(grupo,k,mat): return G.setdefault((grupo,k),{}).setdefault(mat,Malla())
def rejilla(M,filas,ncol,gira=False):
    """filas = lista de listas de (p,n,uv,col,uv2)"""
    b=len(M.v)
    for f in filas:
        for (p,n,u,c,u2) in f: M.v.append([float(q) for q in p]);M.n.append([float(q) for q in n]);M.u.append([float(q) for q in u]);M.c.append([float(q) for q in c]);M.u2.append([float(q) for q in u2])
    for j in range(len(filas)-1):
        for i in range(ncol-1):
            a=b+j*ncol+i; e=a+ncol
            M.i+= [a,e,a+1,a+1,e,e+1] if gira else [a,a+1,e,a+1,e+1,e]
def caja(M,o,ex,ey,ez,t,col,esc=8.,em=1.,caras='xXyYzZ'):
    """caja con ejes propios; t = medios lados"""
    for nom,a,b,c,ta,tb,tc in(('x',ex,ey,ez,t[0],t[1],t[2]),('y',ey,ez,ex,t[1],t[2],t[0]),('z',ez,ex,ey,t[2],t[0],t[1])):
        for sg in(1,-1):
            if (nom if sg>0 else nom.upper()) not in caras: continue
            n=a*sg; q=[o+n*ta-b*tb*sg-c*tc,o+n*ta+b*tb*sg-c*tc,o+n*ta+b*tb*sg+c*tc,o+n*ta-b*tb*sg+c*tc]
            M.quad(q[0],q[1],q[2],q[3],n,[(0,0),(2*tb/esc,0),(2*tb/esc,2*tc/esc),(0,2*tc/esc)],[col[0],col[1],col[2],em])

TROZO=176.0; nT=int(round(L/TROZO)); TR=L/nT
print('trozos',nT)
AM=np.array([.50,.44,.66])      # luz de la noche sobre el casco
def paso(s):
    k=en(s)[5]; i=int(s)%L; g=np.degrees(np.arccos(np.clip(T[i]@T[(i+8)%L],-1,1))); r=np.degrees(np.arccos(np.clip(N[i]@N[(i+8)%L],-1,1)))
    return 4.0 if max(g,r)>2.2 or k>.004 else 8.0
def cortes(a,b):
    q=[a]; 
    while q[-1]<b-.01: q.append(min(b,q[-1]+paso(q[-1])))
    if len(q)>2 and q[-1]-q[-2]<1.5: q.pop(-2)
    for r in RAMPAS+HUECOS:
        for e in r[:2]:
            if a<e<b: q.append(e)
    for r in RAMPAS:
        q+= [e for e in np.linspace(r[0],r[1],12) if a<e<b]
    q=sorted(set(round(e,3) for e in q)); return q
for k in range(nT):
    a,b=k*TR,(k+1)*TR; S=cortes(a,b); kmax=max(en(s)[5] for s in S); nx=33 if kmax>.03 else (21 if kmax>.004 else 13)
    F=m('pista',k,'firme'); PU=m('pista',k,'puente'); C=m('pista',k,'casco'); B=m('pista',k,'muro')
    fi=[];hu=[];bajo=[];lado={1:[],-1:[]};muro={1:[],-1:[]}
    def cierra():
        if len(fi)>1: rejilla(F,fi,nx,True)
        if len(bajo)>1: rejilla(C,bajo,(nx+1)//2,False)
        for q in(1,-1):
            if len(lado[q])>1: rejilla(C,lado[q],len(lado[q][0]),q<0)
        fi.clear();bajo.clear();lado[1].clear();lado[-1].clear()
    for z,s in enumerate(S):
        M=en(s); p,t,n,x,w,kk,c=M; h=rampa(s); cerr=np.clip((w*kk-2.45)/.5,0,1)      # el tubo: sin bordillos
        col=np.r_[c,1]
        def fila(y,sup):
            r=[]
            for i in range(nx):
                u=-1+2*i/(nx-1); q,nn,_=pt(s,u*w,y,M); r.append((q,nn,(u*w,s),col,(u,1-cerr)))
            return r
        def anade():
            fi.append(fila(h,True))
            r=[]
            for i in range(0,nx,2):
                u=-1+2*i/(nx-1); q,nn,_=pt(s,u*(w+.6),-2.6 if kk<.001 else -1.6,M); lz=np.clip(-nn[1]*.5+.5,0,1); luz=AM*(.45+.5*lz)+c*.18
                r.append((q,-nn,(u*w/8,s/8),(luz[0],luz[1],luz[2],1),(0,0)))
            bajo.append(r)
            for sg in(1,-1):
                g=1-cerr; perf=[(0,h,0),(0,h+.42*g,.2),(.30*g,h+.62*g,1),(.85*g,h+.62*g,1),(1.15*g,h+.25*g,0),(2.7*g+.2,-.35*g,0),(2.9*g+.2,-1.1,.0),(1.2*g+.3,-2.2 if kk<.001 else -1.5,0),(.6,-2.6 if kk<.001 else -1.6,0)]
                # vértices dobles para que los cantos se vean vivos
                r=[]
                for i in range(len(perf)-1):
                    A,Bb=perf[i],perf[i+1]; dx,dy=Bb[0]-A[0],Bb[1]-A[1]; ll=np.hypot(dx,dy)+1e-6; ne=(-dy/ll,dx/ll) if True else 0
                    for e,qq in enumerate((A,Bb)):
                        q,nn,xx=pt(s,sg*(w+qq[0]),qq[1],M); no=(xx*sg)*(-ne[0]*-1 if False else 0)+0
                        no=xx*sg*(dy/ll*-1*-1 if False else -dy/ll*-1*-1)*0+0
                        no=nn*(dx/ll)-xx*sg*(dy/ll); no=no if np.linalg.norm(no)>.1 else nn
                        if i==1 or i==2: lum=np.r_[c*1.0,0.0]            # alfa 0 = canto encendido
                        else:
                            lz=np.clip(no[1]*.5+.5,0,1); v=AM*(.35+.65*lz)+c*(.5 if i in(0,3,4) else .12); lum=np.r_[v,1]
                        r.append((q,no,((i+e)*.17,s/8),lum,(0,0)))
                lado[sg].append(r)
        if hueco(s):
            cierra(); hu.append(fila(0,True)); 
        else:
            if hu: hu.append(fila(0,True)); rejilla(PU,hu,nx,True); hu=[]
            if z+1<len(S) and hueco(S[z+1]): anade(); cierra(); hu.append(fila(0,True))
            else: anade()
        for sg in(1,-1):
            r=[]
            for e,y in enumerate((h+.6,h+2.5)):
                q,nn,xx=pt(s,sg*(w+.58),y,M); r.append((q,xx*sg,(s/4,e),np.r_[c,1-cerr],(0,0)))
            muro[sg].append(r)
    cierra()
    if len(hu)>1: rejilla(PU,hu,nx,True)
    if max(en(s)[4]*en(s)[5] for s in S)<2.95 or min(en(s)[4]*en(s)[5] for s in S)<2.6:
        for sg in(1,-1): rejilla(B,muro[sg],2,False)

# ---------------- impulsos (flechas) y recarga
PADS=[]; REC=[]
def pad(s,x,w=3.0,l=11.0): PADS.append([float(s%L),float(x),w,l])
M_=marc
for x in(-10,10): pad(110,x)
for x in(-9,0,9): pad(M_['sube']+30,x); pad(M_['sube']+150,x)
pad(500,0); pad(M_['curva1']+210,10); pad(M_['recta2']+60,-7); pad(M_['recta2']+60,7)
pad(M_['curva2']+190,-8); pad(M_['tirabuzon']+110,0); pad(M_['tirabuzon']+260,-9); pad(M_['tirabuzon']+260,9); pad(M_['tirabuzon']+400,0)
pad(M_['curva3']+300,10); pad(M_['curva3']+430,8)
for x in(-9,0,9): pad(M_['salto']+20,x)
for x in(-22,0,22): pad(M_['canal']+150,x); pad(M_['canal']+290,x+(-11 if x>0 else 11))
for q,x in((210,0),(210,36),(210,-36),(330,72),(330,18),(330,-18),(450,54),(450,-54),(450,0),(580,30),(580,-30)): pad(M_['tubo']+q,x)
pad(M_['curva4']+200,9); pad(M_['picado']+90,-7); pad(M_['picado']+230,7); pad(M_['picado']+370,-7); pad(M_['picado']+510,0)
pad(M_['ese1']+170,-9); pad(M_['ese2']+260,9); pad(M_['ese3']+170,-9)
for q in(120,240,360,480): pad(M_['canon']+q,0 if q%240 else (8 if q==240 else -8))
pad(M_['curva5']+210,11); pad(M_['meta']+90,-10); pad(M_['meta']+90,10)
REC+=[[170.,-12.0,3.6,250.],[M_['ese2']+30,-9.5,3.0,150.],[M_['picado']+400,9.5,3.0,150.]]
def calco(s0,x,w,l,mat,col,y=.06):
    n=max(2,int(l/4)+1); k=int(((s0+l/2)%L)//TR); M=m('pista',k,mat); f=[]
    nc=2 if en(s0)[5]<.001 else 5
    for j in range(n):
        s=s0+l*j/(n-1); q=[]
        for i in range(nc):
            u=-1+2*i/(nc-1); p,nn,_=pt(s,x+u*w,y+rampa(s)); q.append((p,nn,(u*.5+.5,l*j/(n-1)/4),np.r_[col,1],(0,j/(n-1))))
        f.append(q)
    rejilla(M,f,nc,True)
for s,x,w,l in PADS: calco(s-l/2,x,w,l,'impulso',(1.0,.62,.10))
for s,x,w,l in REC: calco(s,x,w,l,'recarga',(.25,1.0,.55))
# meta a cuadros
f=[]
for j in range(2):
    q=[]
    for i in range(9):
        u=-1+2*i/8; p,nn,_=pt(j*5.0,u*17,.05); q.append((p,nn,(.25+.25*0+ (i%2)*.2499*1.0, .75+.2499*j*.625),(1,1,1,1),(0,0)))
    f.append(q)
rejilla(m('pista',0,'letrero'),f,9,True)

# ---------------- arcos sobre la pista
kdP=cKDTree(P)
def libre(p,s,d):
    for i in kdP.query_ball_point(p,d):
        e=abs(i-s%L); e=min(e,L-e)
        if e>90: return False
    return True
def neon(M,ptos,g,col,cierre=False):
    """tubo de luz cuadrado por una lista de puntos con marco (p, a, b)"""
    f=[]
    for (p,a,b) in ptos: f.append([(p+a*g*c+b*g*d,(a*c+b*d)/np.hypot(c,d),(0,0),np.r_[col,0],(0,0)) for c,d in((1,1),(-1,1),(-1,-1),(1,-1),(1,1))])
    rejilla(M,f,5,False)
def arco(s,tipo,letra=None):
    p,t,n,x,w,k,c=en(s); tr=int((s%L)//TR); M=m('pista',tr,'casco')
    if k>.004 or hueco(s): return
    if tipo=='aro':
        a,b=w+4.2,10.5; q=[]
        ptos=[(-1,-.42),(-1,.45),(-.62,1),(.62,1),(1,.45),(1,-.42)]
        pp=[p+x*a*u+n*(b*v if v>0 else v*6) for u,v in ptos]
        for i in range(5):
            A,B=pp[i],pp[i+1]; e=(B-A); l=np.linalg.norm(e); e/=l; f=np.cross(t,e); caja(M,(A+B)/2,e,f,t,(l/2+.25,.42,.8),(AM*.8+c*.12),caras='yYzZ')
            neon(M,[(A+f*-.52*np.sign(f@(p+n*4-(A+B)/2))*-1-t*.0,f,t),(B+f*-.52*np.sign(f@(p+n*4-(A+B)/2))*-1,f,t)],.13,c)
            neon(M,[(A-t*.86,f,t),(B-t*.86,f,t)],.13,c)
    else:
        a,b=w+4.6,14.0
        for sg in(1,-1):
            caja(M,p+x*sg*a+n*(b/2-1),x,n,t,(1.1,b/2+1,1.6),AM*.85+c*.1); caja(M,p+x*sg*(a-1.14)+n*(b/2),x,n,t,(.05,b/2,.35),c,em=0)
        caja(M,p+n*(b+1.8),x,n,t,(a+2.2,4.1,1.5),AM*.9+c*.1); neon(M,[(p-x*(a+2.3)+n*(b-2.35)-t*1.55,n,t),(p+x*(a+2.3)+n*(b-2.35)-t*1.55,n,t)],.2,c); neon(M,[(p-x*(a+2.3)+n*(b+5.95)-t*1.55,n,t),(p+x*(a+2.3)+n*(b+5.95)-t*1.55,n,t)],.2,c)
        LM=m('pista',tr,'letrero'); nl=letra if letra else [0]; an=6.6
        for i,q in enumerate(nl):
            cx=(i-(len(nl)-1)/2)*(an*2+.6); u0,v0=(q%4)/4,(q//4)/4; o=p+n*(b+1.2)-t*1.62+x*(-cx)*-1*1
            # se lee viniendo: izquierda de la pantalla = x positiva
            A=[p+x*(-cx+an*sx)+n*(b+1.8+3.75*sy)-t*1.66 for sx,sy in((1,1),(-1,1),(-1,-1),(1,-1))]
            LM.quad(A[0],A[3],A[2],A[1],-t,[(u0+.012,v0+.05),(u0+.012,v0+.2),(u0+.238,v0+.2),(u0+.238,v0+.05)],(1.25,1.25,1.25,1))
import itertools
arco(0,'portico',[5,10,5]); arco(M_['meta']+60,'portico',[0,4,0]); arco(M_['sube']+8,'portico',[2,3,2]); arco(M_['curva3']-14,'portico',[8,11,9]); arco(M_['canon']+300,'portico',[1,6,7])
s=60
while s<L-60:
    d=130 if en(s)[5]<.001 else 60
    nom=[k for k,v in sorted(marc.items(),key=lambda e:e[1]) if v<=s][-1]
    if nom in('looping','tirabuzon'): d=72
    if not any(abs(s-q)<36 for q in(0,M_['meta']+60,M_['sube']+8,M_['curva3']-14,M_['canon']+300)) and not(marc['salto']+40<s<marc['salto']+330): arco(s,'aro')
    s+=d
# aros de luz alrededor del tubo por dentro
s=M_['tubo']+150
while s<M_['curva4']-120:
    p,t,n,x,w,k,c=en(s); r=1/k-.12; q=[]
    for i in range(33):
        th=2*np.pi*i/32; a=x*np.sin(th)-n*np.cos(th); q.append((p+n/k+a*r,a,t))
    neon(m('pista',int((s%L)//TR),'casco'),q,.16,c); s+=44
# flechas grandes por fuera de las curvas
cur=Z['cur']
s=0
while s<L:
    i=int(s)%L; 
    if abs(cur[i])>1/420 and abs(T[i][1])<.6 and W[i]*K[i]<1.4 and N[i][1]>.3 and libre(P[i],s,45):
        sg=-np.sign(cur[i]); p,t,n,x,w,k,c=en(s); q,nn,xx=pt(s,sg*(w+5.5),4.4); M=m('pista',int((s%L)//TR),'letrero')
        A=[q+xx*(3.6*sx)+nn*(2.2*sy) for sx,sy in((1,1),(-1,1),(-1,-1),(1,-1))]; u=[(.012,.79),(.012,.96),(.238,.96),(.238,.79)] if sg>0 else [(.238,.79),(.238,.96),(.012,.96),(.012,.79)]
        # la curva va hacia el otro lado: la flecha apunta hacia allí
        u=[(.012,.79),(.012,.96),(.238,.96),(.238,.79)] if cur[i]<0 else [(.238,.79),(.238,.96),(.012,.96),(.012,.79)]
        M.quad(A[0],A[3],A[2],A[1],-t,u,(c[0]*1.6,c[1]*1.6,c[2]*1.6,1)); caja(m('pista',int((s%L)//TR),'casco'),q-nn*3.6+t*.3,xx,nn,t,(.2,1.6,.2),AM*.7)
    s+=34
# ---------------- gradas de la salida
for sg in(1,-1):
    for tr0 in range(3):
        a,b=20+tr0*92,20+tr0*92+84; s=(a+b)/2; p,t,n,x,w,k,c=en(s); k0=int(s//TR); M=m('pista',k0,'casco'); LM=m('pista',k0,'letrero'); o=p+x*sg*(w+9)
        for f in range(9):
            y=1.0+f*1.9; d=f*2.6
            caja(M,o+x*sg*(d+1.3)+n*(y-2.2),x,n,t,(1.3,2.2,42),AM*(.35+.05*f),caras='yYxXzZ')
            A=[o+x*sg*(d+.9)+n*(y+1.9)-t*42,o+x*sg*(d+.9)+n*(y+1.9)+t*42,o+x*sg*(d+.25)+n*y+t*42,o+x*sg*(d+.25)+n*y-t*42]
            for e in range(12):
                f0,f1=e/12,(e+1)/12; B=[A[0]+(A[1]-A[0])*f0,A[0]+(A[1]-A[0])*f1,A[3]+(A[2]-A[3])*f1,A[3]+(A[2]-A[3])*f0]; v=.752+.06*((f*5+e)%4); g=.55+.35*R.random()
                q=[(.505,v),(.745,v),(.745,v+.058),(.505,v+.058)]; ix=(0,1,2,3) if sg<0 else (1,0,3,2); LM.quad(B[ix[0]],B[ix[1]],B[ix[2]],B[ix[3]],-x*sg,[q[e2] for e2 in(0,1,2,3)],(g,g,g*1.1,1))
        neon(M,[(o+n*.9-t*42,n,x),(o+n*.9+t*42,n,x)],.18,c)
        # techo y pantalla
        caja(M,o+x*sg*13+n*24.5,x,n,t,(14,.5,43),AM*.9); neon(M,[(o-x*sg*1.2+n*24.5-t*43,n,x),(o-x*sg*1.2+n*24.5+t*43,n,x)],.22,c)
        for e in(-40,0,40): caja(M,o+x*sg*25+n*11+t*e,x,n,t,(.7,13.5,.7),AM*.7)
        q=[5,4,0,1,2,3][tr0+(3 if sg<0 else 0)]; u0,v0=(q%4)/4,(q//4)/4; cc=o+x*sg*2+n*31.5; A=[cc+t*13*sx+n*6.2*sy for sx,sy in((-1,1),(1,1),(1,-1),(-1,-1))]
        q=[(u0+.004,v0+.03),(u0+.246,v0+.03),(u0+.246,v0+.22),(u0+.004,v0+.22)]; ix=(0,1,2,3) if sg<0 else (1,0,3,2); LM.quad(A[ix[1]],A[ix[0]],A[ix[3]],A[ix[2]],-x*sg,q,(1.2,1.2,1.2,1)); caja(M,cc+x*sg*.8,x,n,t,(.6,6.8,13.8),AM*.6)
# ---------------- pilares
SUELO=-330.0
s=40
while s<L:
    p,t,n,x,w,k,c=en(s)
    if n[1]>.72 and not hueco(s):
        f=np.array([p[0],0,p[2]]); d=np.hypot(P[:,0]-p[0],P[:,2]-p[2]); q=np.abs(np.arange(L)-s); q=np.minimum(q,L-q)
        if not ((d<26)&(q>60)&(P[:,1]<p[1]-8)).any():
            M=m('pista',int((s%L)//TR),'casco'); yt=p[1]-3.2-w*.45; tz=np.array([t[0],0,t[2]]); tz/=np.linalg.norm(tz); tx=np.cross([0,1.,0],tz); up=np.array([0,1.,0])
            caja(M,np.array([p[0],(yt+SUELO)/2,p[2]]),tx,up,tz,(3.2,(yt-SUELO)/2,2.2),AM*.55,esc=9,caras='xXzZ')
            for sg in(1,-1):
                a_=p-n*2.6+x*sg*(w-1.5); b_=np.array([p[0],yt-7,p[2]])+tx*sg*2; e=b_-a_; l=np.linalg.norm(e); e/=l; g=np.cross(tz,e); caja(M,(a_+b_)/2,e,g,tz,(l/2,.9,1.3),AM*.6,caras='yYzZ')
                caja(M,np.array([p[0],yt-45,p[2]])+tx*sg*3.3,tx,up,tz,(.08,38,.3),c*.9,em=0,caras='x' if sg>0 else 'X')
    s+=132
# ---------------- ciudad: siete torres distintas (1 × 1 × 1) y dónde va cada una
def torre_tipo(q):
    M=Malla()
    def prisma(pl0,pl1,y0,y1,em=1.,tono=1.,tapa=True):
        n=len(pl0); cu=np.r_[0,np.cumsum([np.hypot(*(np.array(pl0[(i+1)%n])-pl0[i])) for i in range(n)])]
        for i in range(n):
            a,b=pl0[i],pl0[(i+1)%n]; c,d=pl1[(i+1)%n],pl1[i]; e=np.array([b[0]-a[0],b[1]-a[1]]); no=np.array([e[1],0,-e[0]])/ (np.hypot(*e)+1e-6)
            if no[0]*(a[0]+b[0])+no[2]*(a[1]+b[1])<0: no=-no
            V=[(a[0],y0,a[1]),(b[0],y0,b[1]),(c[0],y1,c[1]),(d[0],y1,d[1])]; I=[0,1,2,0,2,3]
            nn=np.cross(np.array(V[1])-V[0],np.array(V[2])-V[0]); I=I if nn@no<0 else [0,2,1,0,3,2]          # Godot: la cara buena en el sentido de las agujas
            M.add(V,[no]*4,[(cu[i],y0),(cu[i+1],y0),(cu[i+1],y1),(cu[i],y1)],[[tono]*3+[em]]*4,I)
        if tapa:
            c0=np.mean(pl1,0); V=[(c0[0],y1,c0[1])]+[(a[0],y1,a[1]) for a in pl1]; I=[]
            for i in range(n):
                t3=[0,1+i,1+(i+1)%n]; nn=np.cross(np.array(V[t3[1]])-V[0],np.array(V[t3[2]])-V[0]); I+= t3 if nn[1]<0 else [t3[0],t3[2],t3[1]]
            M.add(V,[(0,1,0)]*len(V),[(-9,-9)]*len(V),[[.5*tono]*3+[.5]]*len(V),I)
    rec=lambda a,b=None:[(-a,-(b or a)),(a,-(b or a)),(a,(b or a)),(-a,(b or a))]
    oc=lambda r,n=8,g=0:[(r*np.cos(2*np.pi*i/n+g),r*np.sin(2*np.pi*i/n+g)) for i in range(n)]
    ch=lambda a,c:[(-a+c,-a),(a-c,-a),(a,-a+c),(a,a-c),(a-c,a),(-a+c,a),(-a,a-c),(-a,-a+c)]
    luz=lambda pl,y,g=.004:prisma(pl,pl,y,y+g,em=0.,tapa=False)
    esc=lambda pl,k:[(a*k,b*k) for a,b in pl]
    if q==0: prisma(ch(.5,.1),ch(.5,.1),0,.93); luz(esc(ch(.5,.1),1.02),.90); prisma(ch(.36,.08),ch(.3,.08),.93,1)
    if q==1: 
        for a,y0,y1 in((.5,0,.45),(.38,.45,.74),(.26,.74,.93)): prisma(rec(a),rec(a),y0,y1); luz(rec(a*1.02),y1-.008)
        prisma(rec(.03),rec(.01),.93,1.12)
    if q==2:
        prisma(oc(.44,12),oc(.44,12),0,.88)
        for y in(.2,.4,.6,.8,.875): luz(oc(.47,12),y)
        prisma(oc(.44,12),oc(.12,12),.88,1.0)
    if q==3:
        for sg in(-1,1): prisma([(a+sg*.29,b) for a,b in rec(.2,.4)],[(a+sg*.29,b) for a,b in rec(.2,.4)],0,.97 if sg>0 else .84); luz([(a*1.0+sg*.29,b) for a,b in rec(.21,.42)],.96 if sg>0 else .83)
        prisma(rec(.12,.22),rec(.12,.22),.58,.63); luz(rec(.125,.23),.60)
    if q==4: prisma(rec(.5),rec(.34),0,.8); prisma(rec(.34),rec(.02),.8,1.05); luz(rec(.36),.795); luz(rec(.44),.42)
    if q==5:
        prisma(rec(.5,.24),rec(.5,.24),0,.95); 
        for x_ in(-.5,-.17,.17,.5): prisma([(a+x_,b) for a,b in rec(.02,.3)],[(a+x_,b) for a,b in rec(.02,.3)],0,1.0,tono=1.5)
        luz(rec(.51,.25),.94)
    if q==6: prisma(oc(.2,8),oc(.15,8),0,.8); prisma(oc(.18,12),oc(.5,12),.8,.86); prisma(oc(.5,12),oc(.5,12),.86,.90); luz(oc(.51,12),.875); prisma(oc(.5,12),oc(.12,12),.90,.96); prisma(oc(.03,4),oc(.01,4),.96,1.2)
    return M
for q in range(7): G[('torre%d'%q,0)]={'fachada':torre_tipo(q)}
cen=(P.min(0)+P.max(0))/2; inst=[[] for _ in range(7)]; puestos=[]
def intenta(x,z,lado,alto,q,lejos=0):
    d=np.hypot(P[:,0]-x,P[:,2]-z); r=lado*.75
    cerca=(d<r+W.clip(0,24)+9)
    if (cerca&(P[:,1]-30<SUELO+alto)).any():
        # cabe debajo
        libre_=(P[cerca][:,1].min()-30)-SUELO
        if libre_<90: return False
        alto=libre_*R.uniform(.6,.98)
    for (a,b,c) in puestos:
        if abs(a-x)<(c+lado)*.55 and abs(b-z)<(c+lado)*.55: return False
    puestos.append((x,z,lado)); inst[q].append([x,SUELO,z,R.integers(0,4)*np.pi/2+R.normal(0,.05),lado,alto,lado*R.uniform(.8,1.2),R.random(),R.random()]); return True
n=0
for _ in range(9000):           # las que hacen pasillo con la pista
    i=int(R.integers(0,L)); sg=R.choice([-1,1]); lado=R.uniform(34,66); d=W[i].clip(0,24)+12+lado*.75+R.exponential(38); 
    if T[i][1]>.6 or N[i][1]<.2: continue
    h=np.array([X[i][0],X[i][2]]); 
    if np.linalg.norm(h)<.3: continue
    h/=np.linalg.norm(h); alto=(P[i][1]-SUELO)+R.choice([R.uniform(-60,20),R.uniform(20,200)],p=[.45,.55]); n+=intenta(P[i][0]+h[0]*sg*d,P[i][2]+h[1]*sg*d,lado,alto,int(R.choice(7,p=[.2,.18,.14,.13,.12,.15,.08])))
    if n>230: break
for _ in range(5000):
    a=R.random()*2*np.pi; r=np.sqrt(R.random())*2100; x,z=cen[0]+np.cos(a)*r*1.05,cen[2]+np.sin(a)*r; lado=R.uniform(50,105)
    n+=intenta(x,z,lado,R.uniform(170,420)+ (R.random()<.12)*200,int(R.choice(7,p=[.2,.2,.13,.12,.14,.15,.06])))
    if n>520: break
print('torres',[len(q) for q in inst])
# carteles gigantes en fachadas que miran a la pista
nb=0
for q in range(7):
    if q in(2,6,4): continue
    for t in inst[q]:
        d=np.hypot(P[:,0]-t[0],P[:,2]-t[2]); i=int(d.argmin())
        if d[i]>125 or nb>46 or SUELO+t[5]<P[i][1]+8 or R.random()<.25: continue
        v=np.array([P[i][0]-t[0],P[i][2]-t[2]]); c,s_=np.cos(t[3]),np.sin(t[3]); ejes=[(np.array([c,0,-s_]),t[4]*(.5 if q!=3 else .5)),(np.array([s_,0,c]),t[6]*(.5 if q not in(3,5) else (.4 if q==3 else .3)))]
        e=max([(a*g,h) for a,h in ejes for g in(1,-1)],key=lambda e:e[0][0]*v[0]+e[0][2]*v[1]); no,h=e; an=min(t[4],t[6])*.36; y=np.clip(P[i][1]+R.uniform(6,26),SUELO+40,SUELO+t[5]*(.88 if q!=1 else .42)-an)
        la=np.cross([0,1.,0],no); o=np.array([t[0],y,t[2]])+no*(h+.8); b=int(R.integers(0,12)); u0,v0=(b%4)/4,(b//4)/4
        A=[o-la*an+np.array([0,an,0]),o+la*an+np.array([0,an,0]),o+la*an-np.array([0,an,0]),o-la*an-np.array([0,an,0])]
        # de frente, la izquierda del cartel es −la vista desde fuera… (la = arriba × normal)
        m('carteles',0,'letrero').quad(A[0],A[1],A[2],A[3],no,[(u0+.004,v0+.004),(u0+.246,v0+.004),(u0+.246,v0+.246),(u0+.004,v0+.246)],(1.1,1.1,1.1,1)); nb+=1
print('carteles',nb)
# tráfico: carriles rectos por el aire
CAR=[]
for _ in range(400):
    a=R.random()*np.pi*2; o=np.array([cen[0]+R.uniform(-1700,1700),R.uniform(-150,170),cen[2]+R.uniform(-1500,1500)]); d=np.array([np.sin(a),0,np.cos(a)]); q=o+d*np.linspace(-700,700,71)[:,None]
    if cKDTree(P).query(q)[0].min()<42: continue
    if any((np.abs(q[:,None,0]-np.array([p[0] for p in puestos]))<np.array([p[2] for p in puestos])*.62).__and__(np.abs(q[:,None,2]-np.array([p[1] for p in puestos]))<np.array([p[2] for p in puestos])*.62).any(1)) and o[1]<120: continue
    CAR.append([*o.tolist(),float(a),1400.0,float(R.uniform(35,70)*R.choice([-1,1]))])
    if len(CAR)>=16: break
print('carriles de tráfico',len(CAR))
# ---------------- a disco
F=open('/tmp/circ/mallas.bin','wb'); cab=[]; tri=0
for (g,k),mats in sorted(G.items(),key=lambda e:(e[0][0],e[0][1])):
    sup=[]
    for mat,M in mats.items():
        if not M.i: continue
        pos=F.tell(); V=np.array(M.v,np.float32); I=np.array(M.i,np.int32).reshape(-1,3)
        # sentido de las caras: que miren hacia donde dice la normal (en Godot, la buena va como las agujas del reloj)
        Nn=np.array(M.n,np.float32); g_=np.cross(V[I[:,1]]-V[I[:,0]],V[I[:,2]]-V[I[:,0]]); mal=(g_*Nn[I].mean(1)).sum(1)>0; I[mal]=I[mal][:,::-1]
        for a in(V,Nn,np.array(M.u,np.float32),np.array(M.u2,np.float32),np.array(M.c,np.float32)): F.write(a.astype(np.float32).tobytes())
        F.write(I.tobytes()); sup.append({'mat':mat,'pos':pos,'nv':len(V),'ni':I.size}); tri+=len(I)
    if sup: cab.append({'grupo':g,'k':int(k),'sup':sup})
json.dump(cab,open('/tmp/circ/mallas.json','w')); print('triángulos',tri)
rh=[float(rampa(s)) for s in range(L)]
json.dump({'L':L,'P':P.round(4).tolist(),'T':T.round(5).tolist(),'N':N.round(5).tolist(),'W':W.round(3).tolist(),'K':K.round(6).tolist(),'cur':Z['cur'].round(6).tolist(),'h':rh,'col':COL[::8].round(3).tolist(),'pads':PADS,'rec':REC,
    'huecos':HUECOS,'marc':marc,'torres':[[list(map(float,t)) for t in q] for q in inst],'trafico':CAR,'trozo':TR},open('/tmp/circ/plano.json','w'))
