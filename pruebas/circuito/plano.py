#!/usr/bin/env python3
"""Trazado del circuito de neón: tramos encadenados → punto, tangente y normal metro a metro. Cierra solo (ajusta las rectas).
x = izquierda, y = arriba, z = hacia delante, como en el juego. Deja /tmp/circ/plano.npz"""
import numpy as np
from scipy.optimize import least_squares
D = np.pi / 180

# nombre, largo, giro (° + = izquierda), sube (m), peralte (° + = tumbado a la izquierda), medio ancho, curva de la sección (1/m), tema
def plan(v):
    a, b, c, d, e = v
    return [
        ('salida',    580, 0, 0, 0, 17, 0, 0),
        ('curva1',    400, 90, 16, 30, 16, 1/70, 1),
        ('sube',      a, 0, 84, 0, 15, 0, 1),
        ('looping',   0, 0, 0, 0, 15, 0, 2),
        ('recta2',    140, 0, 0, 0, 15, 0, 2),
        ('curva2',    320, -66, 12, -28, 15, 1/80, 2),
        ('tirabuzon', 480, 0, 60, 0, 15, 0, 3),
        ('curva3',    640, 136, -10, 34, 16, 1/60, 3),
        ('salto',     b, 0, -46, 0, 16, 0, 4),
        ('canal',     430, -14, 0, 0, 34, 1/27, 4),
        ('tubo',      840, 0, -30, 0, 15, 1/23, 5),
        ('curva4',    360, 104, 16, 36, 15, 1/60, 6),
        ('picado',    600, 20, d, 5, 15, 0, 6),
        ('ese1',      300, -52, 0, -26, 14, 1/80, 7),
        ('ese2',      520, 104, 6, 30, 14, 1/80, 7),
        ('ese3',      300, -52, 0, -26, 14, 1/80, 7),
        ('canon',     c, 0, 0, 0, 14, 0, 7),
        ('curva5',    380, 90, 0, 40, 16, 1/55, 0),
        ('meta',      e, 0, 0, 0, 17, 0, 0),
    ]

def suave(t): return t*t*t*(t*(6*t-15)+10)

def monta(v, fino=1.0):
    P=[];T=[];N=[];W=[];K=[];TM=[];marc={}
    p=np.zeros(3); h=0.0
    L=plan(v); s=0.0
    for i,(nom,lar,giro,sube,per,w,k,tema) in enumerate(L):
        marc[nom]=len(np.concatenate(P)) if P else 0
        if nom=='looping':
            # rizo: entra abierto, se cierra arriba y sale 44 m a un lado
            R=92.0; n=int(round(660/fino)); u=(np.arange(n)+.5)/n
            kap=1.0+0.75*np.sin(np.pi*u)**2-0.35*np.cos(2*np.pi*u)*0
            fi=np.cumsum(kap); fi=fi/fi[-1]*2*np.pi
            fr=np.array([np.sin(h),0,np.cos(h)]); iz=np.array([np.cos(h),0,-np.sin(h)]); up=np.array([0,1,0.])
            ds=fino
            loc=np.cumsum(np.stack([np.cos(fi),np.sin(fi)],1),0)*ds
            # cerrar la altura
            loc[:,1]-=loc[-1,1]*suave(u)
            lat=48.0*suave(np.clip((u-.12)/.76,0,1))
            pts=p+fr*loc[:,:1]+up*loc[:,1:]+iz*lat[:,None]
            t=fr*np.cos(fi)[:,None]+up*np.sin(fi)[:,None]
            nn=-fr*np.sin(fi)[:,None]+up*np.cos(fi)[:,None]
            P.append(pts);T.append(t);N.append(nn);W+= [w]*n;K+=[k]*n;TM+=[tema]*n
            p=pts[-1]+fr*ds*0; s+=n*fino; continue
        n=max(2,int(round(lar/fino))); ds=lar/n; u=(np.arange(n)+.5)/n
        # el giro entra y sale suave (clotoide)
        if nom=='tubo':
            g=giro+0*u; hh=h+ (52*D)*np.sin(2*np.pi*u)*0.5*np.sin(np.pi*u)
            hf=h
        elif giro:
            e=.22; r=np.clip(np.minimum(u/e,(1-u)/e),0,1); r=r*r*(3-2*r); c=np.cumsum(r); hh=h+giro*D*(c-r/2)/c[-1]; hf=h+giro*D
        else: hh=np.full(n,h); hf=h
        dx=np.stack([np.sin(hh),np.zeros(n),np.cos(hh)],1)*ds
        pts=p+np.cumsum(dx,0)-dx/2
        y=p[1]+sube*suave(u)
        if nom=='salto': y=y
        pts[:,1]=y
        P.append(pts);
        r=np.clip(np.minimum(u/.26,(1-u)/.26),0,1); r=r*r*(3-2*r)
        roll=per*D*r
        if nom=='tirabuzon':
            q=np.clip((u-.08)/.84,0,1); roll=2*np.pi*(q*q*(3-2*q))
        TT=np.gradient(pts,axis=0); TT/=np.linalg.norm(TT,axis=1)[:,None]
        izq=np.cross(np.array([0,1.,0]),TT); izq/=np.linalg.norm(izq,axis=1)[:,None]; up=np.cross(TT,izq)
        # peralte + = el lado izquierdo baja
        nn=up*np.cos(roll)[:,None]+izq*np.sin(roll)[:,None]
        T.append(TT);N.append(nn)
        rk=np.clip(np.minimum(u/.24,(1-u)/.24),0,1); rk=rk*rk*(3-2*rk)
        W+=list(w+(np.pi*23*1.0-w)*rk) if nom=='tubo' else (list(16+(w-16)*rk) if nom=='canal' else [w]*n)
        K+=list(k*rk); TM+=[tema]*n
        p=pts[-1]+dx[-1]/2; p[1]=pts[-1,1] if not sube else L and (P[-1][0,1]*0+ (y[-1]))
        p=np.array([p[0], (pts[0,1]-sube*suave(u[0]))+sube, p[2]])
        h=hf; s+=n*ds
    return np.concatenate(P),np.concatenate(T),np.concatenate(N),np.array(W,float),np.array(K,float),np.array(TM),marc,p,h

def falta(v):
    *_,p,h=monta(v,5.0)
    return np.r_[p/10, (v-v0)/3000]
v0=np.array([270,520,420,-108,440.])
r=least_squares(falta,v0,diff_step=.05,bounds=([250,440,180,-160,380],[900,560,1500,-60,900])); v=r.x
print('rectas',v.round(1),'cierre',falta(v)[:3].round(3))
P,T,N,W,K,TM,marc,p,h=monta(v,1.0)
# repartir lo que falte y volver a muestrear a 1 m exacto
n=len(P); P-=p[None]*np.linspace(0,1,n)[:,None]
seg=np.linalg.norm(np.diff(np.vstack([P,P[:1]]),axis=0),axis=1); S=np.r_[0,np.cumsum(seg)]; L=S[-1]
Li=int(round(L)); q=np.arange(Li)*L/Li
def re(a):
    a=np.vstack([a,a[:1]]) if a.ndim>1 else np.r_[a,a[:1]]
    return np.stack([np.interp(q,S,a[:,j]) for j in range(a.shape[1])],1) if a.ndim>1 else np.interp(q,S,a)
from scipy.ndimage import gaussian_filter1d as gf
P=re(P); N=re(N); W=re(W); K=re(K); tema=TM[np.clip(np.searchsorted(S,q,side='right')-1,0,n-1)]
P=gf(P,7,axis=0,mode='wrap'); N=gf(N,7,axis=0,mode='wrap'); W=gf(W,10,mode='wrap'); K=gf(K,10,mode='wrap')
T=np.roll(P,-1,0)-np.roll(P,1,0); T/=np.linalg.norm(T,axis=1)[:,None]
N-=T*(N*T).sum(1)[:,None]; N/=np.linalg.norm(N,axis=1)[:,None]
W=np.minimum(W,np.pi/np.maximum(K,1e-6)*1.0)
marc={k:float(S[int(x)]) for k,x in marc.items()}
print('largo',Li,'alturas',P[:,1].min().round(),P[:,1].max().round()); print({k:round(x) for k,x in marc.items()})
# ¿se cruza consigo mismo demasiado cerca?
from scipy.spatial import cKDTree
b=P[::5]; kd=cKDTree(b); mal={}
for i,j in kd.query_pairs(62):
    d=abs(i-j)*5; d=min(d,Li-d)
    if d>260: mal.setdefault((i*5//100,j*5//100),[]).append(np.linalg.norm(b[i]-b[j]))
for k,x in sorted(mal.items()): print('cerca',k[0]*100,k[1]*100,round(min(x)))
# curvatura de lado (para el empujón hacia fuera) en el marco de la pista
X=np.cross(N,T); dT=(np.roll(T,-3,0)-np.roll(T,3,0))/6; cur=gf((dT*X).sum(1),6,mode='wrap')
print('curva máx 1/%.0f'%(1/np.abs(cur).max()))
np.savez('/tmp/circ/plano.npz',P=P,T=T,N=N,W=W,K=K,tema=tema,cur=cur,L=Li,marc=np.array(list(marc.items()),dtype=object))
import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
f,a=plt.subplots(1,2,figsize=(15,7)); sc=a[0].scatter(P[:,0],P[:,2],c=P[:,1],s=3,cmap='turbo'); plt.colorbar(sc); a[0].set_aspect('equal')
for k,x in marc.items(): i=int(x)%Li; a[0].text(P[i,0],P[i,2],k,fontsize=8)
a[1].plot(P[:,1]); a[1].plot(W); f.savefig('/tmp/circ/plano.png',dpi=70)
