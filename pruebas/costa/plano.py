#!/usr/bin/env python3
"""La isla: trazado cerrado de la carretera (el mar siempre a la izquierda), zonas, rasante, perfil lateral y relieve.
Deja /tmp/costa/plano.npz y un mapa para verlo."""
import numpy as np, math
from scipy.ndimage import gaussian_filter1d as gf, gaussian_filter as gf2, distance_transform_edt as edt, map_coordinates, zoom
from scipy.spatial import cKDTree
from scipy.interpolate import PchipInterpolator, CubicSpline
from scipy.optimize import lsq_linear
PASO=5.0
ZONAS=['playa','ciudad','puente','desierto','montana','bosque','flores','pueblo']
Z={n:i for i,n in enumerate(ZONAS)}
# [metros, grados (+ = a la derecha)] y a veces una marca
PLAN={
 'playa':[[330,0,'salida'],[330,0],[300,30],[240,0],[250,-22],[200,0],[300,37]],
 'ciudad':[[520,0,'avenida'],[190,40],[380,0],[170,-20],[180,0]],
 'puente':[[90,0],[1040,20,'puente'],[90,0]],
 'desierto':[[160,0],[270,55],[260,0],[300,-40],[140,0],[430,8,'horca1'],[330,58],[320,0,'arco']],
 'montana':[[220,48],[230,-55],[290,70],[270,0,'tunel1'],[200,-40],[250,58],[330,-6,'tunel2'],[210,-32],[220,42]],
 'bosque':[[200,0],[280,-30],[320,50],[430,-6,'horca2'],[270,33],[250,-32],[260,0]],
 'flores':[[560,0,'molinos'],[350,45],[430,0]],
 'pueblo':[[210,-32],[260,57],[240,0,'plaza'],[180,-22],[280,52],[330,0,'puerto']]}
tr=[];zt=[];marca={}
for z in ZONAS:
    for t in PLAN[z]:
        tr.append([float(t[0]),float(t[1])]);zt.append(Z[z])
        if len(t)>2: marca[t[2]]=len(tr)-1
tr=np.array(tr);zt=np.array(zt); gi=360-tr[:,1].sum(); print('giro que falta',gi); cur=np.abs(tr[:,1])>9; tr[cur,1]+=gi*np.abs(tr[cur,1])/np.abs(tr[cur,1]).sum()
def recorre(l):
    """rumbo con entradas y salidas suaves"""
    n=[max(1,int(round(q/1.0))) for q in l]; k=np.concatenate([np.full(a,g/a) for a,g in zip(n,tr[:,1])])      # grados por metro (derecha +)
    ds=np.concatenate([np.full(a,q/a) for a,q in zip(n,l)])
    k=gf(k,26,mode='wrap'); r=-np.radians(np.cumsum(k*1)); r=r-r[0]
    return np.stack([np.sin(r),np.cos(r)],1),ds,r
# cierra el circuito estirando o encogiendo lo menos posible
l=tr[:,0].copy(); rec=np.abs(tr[:,1])<9
for it in range(12):
    T,ds,r=recorre(l); f=(T*ds[:,None]).sum(0)
    idx=np.repeat(np.arange(len(l)),[max(1,int(round(q))) for q in l]); J=np.stack([np.bincount(idx,T[:,k],len(l))/np.bincount(idx,minlength=len(l)) for k in(0,1)])
    W=np.where(rec,1.0,.22)*l; A=J*W; d=-A.T@np.linalg.solve(A@A.T,-(-f)); d=A.T@np.linalg.solve(A@A.T,-f); l=np.maximum(l+d*W,60)
T,ds,r=recorre(l); P=np.cumsum(T*ds[:,None],0); print('error de cierre',np.hypot(*(T*ds[:,None]).sum(0)),'largo',ds.sum()); print(np.c_[tr[:,0],l.round()].astype(int).tolist())
S=np.r_[0,np.cumsum(ds)]; L0=S[-1]; N=int(round(L0/PASO)); LAR=N*PASO; e=(T*ds[:,None]).sum(0); P=np.vstack([[0,0],P])-np.outer(S/L0,e)
s=np.arange(N)*L0/N; PT=np.stack([CubicSpline(S,np.vstack([P[:-1],P[:1]])[:,k],bc_type='periodic')(s) for k in(0,1)],1)
TG=np.roll(PT,-1,0)-np.roll(PT,1,0); TG/=np.linalg.norm(TG,axis=1)[:,None]; IZ=np.stack([TG[:,1],-TG[:,0]],1)
an=np.unwrap(np.arctan2(TG[:,0],TG[:,1])); CU=np.gradient(gf(an,1.5,mode='nearest'))/PASO          # + = izquierda
CU[:3]=CU[3];CU[-3:]=CU[-4]
ini=np.r_[0,np.cumsum(l)]*LAR/L0; M={k:(ini[v],ini[v+1]) for k,v in marca.items()}; zin={z:ini[np.where(zt==Z[z])[0][0]] for z in ZONAS}; print({k:round(v) for k,v in zin.items()},{k:(round(a),round(b)) for k,(a,b) in M.items()})
s=np.arange(N)*PASO; print('N',N,'radio mínimo',1/np.abs(CU).max())
# pesos de zona
zi=np.zeros(N,int)
for z in ZONAS: zi[s>=zin[z]]=Z[z]
ZW=np.stack([gf((zi==k).astype(float),9,mode='wrap') for k in range(8)],1)          # transición ~100 m
# --------------------------------------------- rasante
def en(z,f): a=zin[z]; b=[zin[q] for q in ZONAS if zin[q]>a]+[LAR]; return a+(min(b)-a)*f
mp=lambda k,f: M[k][0]+(M[k][1]-M[k][0])*f
K=[(0,4.2),(120,4.2),(330,4.2),(470,6.8),(620,4.0),(800,7.4),(990,4.4),(1180,8.2),(1370,4.6),(en('ciudad',.0),4.6),(en('ciudad',.2),5.2),(en('ciudad',.45),5.2),(en('ciudad',.7),6.5),(en('ciudad',.95),5.5),
   (mp('puente',.04),7.5),(mp('puente',.25),17.5),(mp('puente',.5),25),(mp('puente',.75),19),(mp('puente',.98),11.5),
   (en('desierto',.06),12),(en('desierto',.17),17),(en('desierto',.27),11.5),(en('desierto',.38),18.5),(mp('horca1',0),14),(mp('horca1',.5),14.5),(mp('horca1',1),15),(en('desierto',.80),21),(mp('arco',.15),14.5),(mp('arco',.6),16),(en('desierto',.99),16),
   (en('montana',.10),25),(en('montana',.21),40),(en('montana',.32),57),(mp('tunel1',0),66),(mp('tunel1',1),70),(en('montana',.58),58),(en('montana',.70),66),(mp('tunel2',0),74),(mp('tunel2',1),68),(en('montana',.93),50),(en('montana',1),38),
   (en('bosque',.12),26),(en('bosque',.23),29),(en('bosque',.33),20),(mp('horca2',0),17),(mp('horca2',.5),17),(mp('horca2',1),16.5),(en('bosque',.74),21),(en('bosque',.86),12.5),(en('bosque',.98),13),
   (en('flores',.13),16.5),(en('flores',.26),10),(en('flores',.40),15),(en('flores',.55),9.5),(en('flores',.70),14),(en('flores',.85),9),(en('flores',1),12),
   (en('pueblo',.14),18),(en('pueblo',.32),25),(mp('plaza',.1),27),(mp('plaza',.9),26),(en('pueblo',.62),19),(en('pueblo',.78),11),(mp('puerto',.0),6.2),(mp('puerto',.6),4.2)]
K=sorted(K); ks=np.array([k[0] for k in K]); ky=np.array([k[1] for k in K]); print('orden ok',np.all(np.diff(ks)>5)); cs=CubicSpline(np.r_[ks,LAR],np.r_[ky,ky[0]],bc_type='periodic')
YR=PchipInterpolator(np.r_[ks[-2:]-LAR,ks,LAR+ks[:3]],np.r_[ky[-2:],ky,ky[:3]])(s); YR=gf(YR,7,mode='wrap'); cv=np.gradient(np.gradient(YR))/PASO**2; print('radio vertical mín en cambios',1/np.abs(cv).max(),'pendiente máx %',np.abs(np.gradient(YR)/PASO).max()*100)
# --------------------------------------------- horquillas: separación de las dos calzadas
OFF=np.zeros(N)
for h,am in(('horca1',30.),('horca2',29.)):
    a,b=M[h]; u=np.clip((s-a)/150,0,1); w=np.clip((b-s)/150,0,1); q=np.minimum(u,w); OFF=np.maximum(OFF,am*q*q*(3-2*q)*((s>a)&(s<b)))
OFF=gf(OFF,2.5)
ANCHO=12.0        # media calzada con el piano
np.savez('/tmp/costa/base.npz',PT=PT,TG=TG,IZ=IZ,CU=CU,YR=YR,OFF=OFF,ZW=ZW,zi=zi,s=s,LAR=LAR,marcas=np.array([[k,*v] for k,v in M.items()],object),zin=np.array([zin[z] for z in ZONAS]))
if __name__=='__main__':
    from PIL import Image,ImageDraw
    c=(PT.max(0)+PT.min(0))/2; esc=1000/(np.ptp(PT,axis=0).max()*1.15); im=Image.new('RGB',(1000,1000),(30,90,150)); d=ImageDraw.Draw(im); f=lambda p:(500-(p[0]-c[0])*esc,500-(p[1]-c[1])*esc)
    col=[(250,220,150),(200,200,210),(255,255,255),(220,110,60),(150,150,160),(40,130,50),(240,90,160),(240,240,255)]
    for i in range(N): d.line([f(PT[i]),f(PT[(i+1)%N])],fill=col[zi[i]],width=6)
    for i in range(0,N,200): d.text(f(PT[i]+IZ[i]*90),f'{int(s[i])}',fill=(255,255,0))
    im.save('/tmp/costa/mapa.png'); print('tamaño',np.ptp(PT,axis=0),c)
