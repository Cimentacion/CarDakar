#!/usr/bin/env python3
"""Tintalba: circuito cerrado por una ciudad en ladera. Puerto → cuesta del trole → los arcos → plaza → mirador → viaducto → bajada de las brujas.
Deja /tmp/tinta/base.npz. Lateral + = a la izquierda (como en la isla)."""
import numpy as np, math
from scipy.ndimage import gaussian_filter1d as gf
from scipy.interpolate import CubicSpline, PchipInterpolator
PASO=5.0
#     x,    z,    alto, marca
Q=[(0,-250,5),(4,-60,4.6,'puerto'),(0,150,4.6),(-2,370,4.6),(-22,560,5.5,'cuesta'),(-120,690,13),(-280,735,31),(-440,725,52),(-590,690,68),(-705,600,78,'arcos'),(-700,480,84),(-600,410,89),(-575,300,94),(-665,215,99),(-730,110,104),(-690,-15,110,'plaza'),(-665,-140,112),(-690,-260,113,'mirador'),(-650,-390,112),(-520,-440,109),(-400,-385,104,'viaducto'),(-345,-260,99),(-335,-100,94),(-345,60,89),(-350,220,82),(-330,370,76,'brujas'),(-245,455,69),(-150,410,62),(-140,300,54),(-190,205,46),(-175,95,38),(-110,10,31),(-135,-105,24),(-205,-205,17),(-190,-330,11),(-100,-400,7)]
P=np.array([q[:2] for q in Q],float); Y=np.array([q[2] for q in Q],float); Pc=np.vstack([P,P[:1]]); t=np.r_[0,np.cumsum(np.hypot(*np.diff(Pc,axis=0).T)**.62)]; cs=CubicSpline(t,Pc,bc_type='periodic')
u=np.linspace(0,t[-1],40001); X=cs(u); d=np.r_[0,np.cumsum(np.hypot(*np.diff(X,axis=0).T))]; N=int(round(d[-1]/PASO)); LAR=N*PASO; esc=d[-1]/LAR; s=np.arange(N)*PASO
PT=np.stack([np.interp(s*esc,d,X[:,k]) for k in(0,1)],1); PT=np.stack([gf(PT[:,k],2.0,mode='wrap') for k in(0,1)],1)
# el suavizado encoge algo: se vuelve a repartir a 5 m
C_=np.vstack([PT,PT[:1]]); dd=np.r_[0,np.cumsum(np.hypot(*np.diff(C_,axis=0).T))]; N=int(round(dd[-1]/PASO)); LAR=N*PASO; s=np.arange(N)*PASO; PT=np.stack([np.interp(s*dd[-1]/LAR,dd,C_[:,k]) for k in(0,1)],1)
TG=np.roll(PT,-1,0)-np.roll(PT,1,0); TG/=np.linalg.norm(TG,axis=1)[:,None]; IZ=np.stack([TG[:,1],-TG[:,0]],1); an=np.unwrap(np.arctan2(TG[:,0],TG[:,1])); CU=np.r_[an[1:]-an[:-1],an[0]+round((an[-1]-an[0])/6.2832)*6.2832-an[-1]]/PASO; CU=gf((CU+np.roll(CU,1))/2,1.,mode='wrap')
sq=np.array([np.hypot(*(PT-p).T).argmin()*PASO for p in P]); o=np.argsort(sq); o0=int(np.flatnonzero(o==0)[0]); assert (np.diff(sq)>0).all(),sq
M_={q[3]:sq[i] for i,q in enumerate(Q) if len(q)>3}; ZONAS=['puerto','cuesta','arcos','plaza','mirador','viaducto','brujas']; zin=[M_[z] for z in ZONAS]; zin[0]=0.
YR=PchipInterpolator(np.r_[sq[-3:]-LAR,sq,sq[:3]+LAR],np.r_[Y[-3:],Y,Y[:3]])(s)
# la cuesta va a escalones: llano en cada bocacalle y rampa fuerte entre medias (se salta)
a,b=M_['cuesta']+95,M_['arcos']-90; n=5; m=(s>=a)&(s<=b); ya,yb=np.interp(a,s,YR),np.interp(b,s,YR); q=(s[m]-a)/(b-a)*n; f=np.floor(q); r=q-f; r=np.clip((r-.34)/.66,0,1); YR[m]=ya+(yb-ya)*(f+r)/n; MES=[a+(b-a)*(k+.17)/n for k in range(n+1)]
a2,b2=sq[-7],sq[-2]; m=(s>=a2)&(s<=b2); ya,yb=np.interp(a2,s,YR),np.interp(b2,s,YR); q=(s[m]-a2)/(b2-a2)*6; f=np.floor(q); r=np.clip((q-f-.30)/.70,0,1); YR[m]=ya+(yb-ya)*(f+r)/6
YR=gf(YR,1.7,mode='wrap'); zi=np.zeros(N,int)
for k,q in enumerate(zin): zi[s>=q]=k
np.savez('/tmp/tinta/base.npz',PT=PT,TG=TG,IZ=IZ,CU=CU,YR=YR,zi=zi,s=s,LAR=LAR,zin=np.array(zin),marcas=np.array(list(M_.items()),object),mes=np.array(MES),sq=sq)
if __name__=='__main__':
    from PIL import Image,ImageDraw
    from scipy.spatial import cKDTree
    print('largo',LAR,'N',N,{k:round(float(v)) for k,v in M_.items()}); print('radio mín',1/np.abs(CU).max(),'en',s[np.abs(CU).argmax()],'pendiente máx %',np.abs(np.gradient(YR)/PASO).max()*100)
    A=cKDTree(PT); mal=[(int(s[i]),int(s[j]),round(float(np.hypot(*(PT[i]-PT[j])))),round(abs(YR[i]-YR[j]))) for i,j in A.query_pairs(110) if min(abs(i-j),N-abs(i-j))>45]; mal.sort(key=lambda q:q[2]); print('cerca',len(mal),mal[:3],[q for q in mal if q[3]<8][:4])
    c=(PT.max(0)+PT.min(0))/2; e=900/np.ptp(PT,axis=0).max()/1.1; im=Image.new('RGB',(1000,1000),(40,70,80)); d_=ImageDraw.Draw(im); f=lambda p:(500-(p[0]-c[0])*e,500-(p[1]-c[1])*e); col=[(250,220,150),(230,120,60),(200,170,120),(240,240,230),(120,190,220),(200,200,210),(170,110,200)]
    for i in range(N): d_.line([f(PT[i]),f(PT[(i+1)%N])],fill=col[zi[i]],width=9)
    for i in range(0,N,50): d_.text(f(PT[i]+IZ[i]*40),f'{int(s[i])}·{YR[i]:.0f}',fill=(255,255,0))
    im.save('/tmp/z.jpg')
