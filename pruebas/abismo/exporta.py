#!/usr/bin/env python3
"""De lo cocido a mallas del juego: junta por (grupo, trozo, material) y escribe <nom>.json + .bin para importar.gd"""
import numpy as np, json, pickle, sys
from collections import defaultdict
K=2.0; K2=4.0          # la luz se guarda como raíz(c/K); las que pintan su color en el juego (firme, agua) guardan solo la luz, /K2
SOLA=('firme','pulido','agua','cae','embalse')
def exporta(bl,luz,nom,ver,br=None):
    br=br or [None]*len(bl)
    g=defaultdict(list)
    for b,(L,S),z in zip(bl,luz,br):
        if b[8]==2: continue
        g[(b[0],b[1])].append((b,L,S,z))
    cab=[];pos=0;tv=tt=0; f=open(f'/tmp/abismo/{nom}.bin','wb'); orden=sorted(g,key=lambda q:(q[0][0],q[0][1],q[1])); por={}
    for (gr,k),mat in orden:
        Q=g[((gr,k),mat)]; P=np.concatenate([q[0][2] for q in Q]); N=np.concatenate([q[0][3] for q in Q]); U=np.concatenate([q[0][5] for q in Q]).copy(); U2=np.concatenate([q[0][9] for q in Q]); E=np.concatenate([q[0][7] for q in Q]); A=np.concatenate([q[0][4] for q in Q]); L=np.concatenate([q[1] for q in Q]); S=np.concatenate([q[2] for q in Q]); o=0; I=[]
        for q in Q: I.append(q[0][6]+o); o+=len(q[0][2])
        I=np.concatenate(I); c=L+S
        if mat in('luz','haz','meta','nube','vidrio'): m=np.maximum(E.max(1,keepdims=True),1e-6); col=E/m; al=np.zeros(len(P)); U2=np.stack([m[:,0],U2[:,1]],1)
        else:
            ks=K2 if mat in SOLA else K; col=np.sqrt(np.clip((c if mat in SOLA else c*A)/ks,0,1)); al=np.clip(S.sum(1)/np.maximum(c.sum(1),1e-6),0,1)
        if Q[0][3] is not None: al=np.concatenate([q[3] for q in Q])          # bruma en vez de sol
        if mat not in('haz','nube','pulido'): U[:,0]-=np.floor(U[:,0].min()/20)*20 if len(U) else 0
        ce=por.setdefault((gr,k),np.round((P.min(0)+P.max(0))/2)); v=P-np.array([ce[0],0,ce[2]])
        cab.append(dict(grupo=gr,k=k,mat=f'{mat}|{ce[0]:.0f}|{ce[2]:.0f}|{ver.get(gr,600)}',nv=len(P),ni=I.size,pos=pos)); tv+=len(P);tt+=len(I)
        for a in(v,N,U,U2,np.concatenate([col,al[:,None]],1)): b=a.astype(np.float32).tobytes(); f.write(b); pos+=len(b)
        b=I.astype(np.int32).tobytes(); f.write(b); pos+=len(b)
    f.close(); json.dump(cab,open(f'/tmp/abismo/{nom}.json','w')); print(nom,len(cab),'superficies',tv,'vértices',tt,'triángulos')
if __name__=='__main__':
    for nom in sys.argv[1:]:
        d=pickle.load(open(f'/tmp/abismo/{nom}.pkl','rb')); exporta(d['bl'],d['luz'],nom,{'in':1000,'haz':420,'fuera':1500,'lejos':9000})
