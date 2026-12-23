#!/usr/bin/env python3
"""La ruta al abismo: trazado de ida (playa → bosque de gigantes → presa → fábrica → piscinas subterráneas), rasante y marcas.
Deja /tmp/abismo/base.npz y un mapa para verlo. Lateral + = a la izquierda."""
import numpy as np, math
from scipy.ndimage import gaussian_filter1d as gf
from scipy.interpolate import PchipInterpolator
PASO=5.0
ZONAS=['playa','bosque','presa','fabrica','piscinas']; Z={n:i for i,n in enumerate(ZONAS)}
# [metros, grados (+ = a la derecha), marca]
PLAN={
 'playa':[[330,0],[260,-20],[240,0],[190,28]],
 'bosque':[[170,0],[240,48],[170,-34],[220,-46,'raiz'],[250,0,'arbol'],[230,52],[190,-38],[240,-36],[290,34]],
 'presa':[[150,0],[880,-40,'presa'],[120,0]],
 'fabrica':[[170,0,'explanada'],[400,0,'turbinas'],[300,14,'silos'],[310,-22,'prensas'],[330,118,'pozo']],
 'piscinas':[[110,0],[400,0,'vestibulo'],[130,-38],[600,14,'hipostila'],[150,42],[540,-24,'marmol'],[130,0],[600,-140,'cisterna'],[120,0],[620,0,'canal'],[140,-30],[120,38,'muros'],[130,-76],[130,76],[130,-76],[120,38],[130,0],[560,0,'catedral'],[260,0,'fin']]}
tr=[];zt=[];marca={}
for z in ZONAS:
    for t in PLAN[z]:
        if len(t)>2: marca[t[2]]=len(tr)
        tr.append([float(t[0]),float(t[1])]);zt.append(Z[z])
tr=np.array(tr);zt=np.array(zt); LAR=tr[:,0].sum(); N=int(LAR//PASO)+1; LAR=(N-1)*PASO
ini=np.r_[0,np.cumsum(tr[:,0])]; M={k:(ini[v],ini[v+1]) for k,v in marca.items()}; M['muros']=(ini[marca['muros']],ini[marca['muros']+5]); zin=[ini[np.where(zt==k)[0][0]] for k in range(5)]
k=np.concatenate([np.full(int(l),g/l) for l,g in tr]); k=gf(k,24,mode='nearest'); r=-np.radians(np.cumsum(k)); r=np.r_[0,r]
P=np.r_[[[0,0]],np.cumsum(np.stack([np.sin(r[:-1]),np.cos(r[:-1])],1),0)]
s=np.arange(N)*PASO; q=s.astype(int); PT=P[q]; TG=np.stack([np.sin(r[q]),np.cos(r[q])],1); IZ=np.stack([TG[:,1],-TG[:,0]],1); an=r[q]; CU=np.gradient(an)/PASO
zi=np.zeros(N,int)
for j,a in enumerate(zin): zi[s>=a]=j
def en(z,f): a=zin[Z[z]]; b=(zin+[LAR])[Z[z]+1]; return a+(b-a)*f
mp=lambda k,f:M[k][0]+(M[k][1]-M[k][0])*f
K=[(0,4.6),(420,4.6),(600,6.2),(780,4.8),(980,8),(en('bosque',.08),14),(en('bosque',.22),30),(mp('raiz',.5),44),(mp('arbol',.0),58),(mp('arbol',1),60),(en('bosque',.66),78),(en('bosque',.80),98),(en('bosque',.95),116),
   (mp('presa',-.1),120),(mp('presa',.0),121),(mp('presa',1),121),(mp('explanada',.3),120.5),(mp('turbinas',0),120),(mp('turbinas',1),118),(mp('silos',.5),114.5),(mp('silos',1),113),(mp('prensas',.5),106),(mp('prensas',1),98),
   (mp('pozo',.08),95),(mp('pozo',.95),64),(mp('vestibulo',.0),60),(mp('vestibulo',1),58),(mp('hipostila',.0),53),(mp('hipostila',1),52.5),(mp('marmol',0),47.5),(mp('marmol',1),46.5),
   (mp('cisterna',.03),41.8),(mp('cisterna',.97),41.4),(mp('canal',0),34),(mp('canal',1),33),(mp('muros',0),29),(mp('muros',1),22),(mp('catedral',.02),17),(LAR,16)]
ks=np.array([a for a,_ in K]);ky=np.array([b for _,b in K]); assert np.all(np.diff(ks)>5),np.diff(ks); YR=gf(PchipInterpolator(ks,ky)(s),6,mode='nearest')
SAL=300.0; META=mp('catedral',.86)
np.savez('/tmp/abismo/base.npz',PT=PT,TG=TG,IZ=IZ,CU=CU,YR=YR,zi=zi,s=s,LAR=LAR,marcas=np.array([[k,*v] for k,v in M.items()],object),zin=np.array(zin),META=META,SAL=SAL)
if __name__=='__main__':
    from PIL import Image,ImageDraw
    print('largo',LAR,'N',N,'meta',META,{k:(round(a),round(b)) for k,(a,b) in M.items()},[round(q) for q in zin]); print('radio mín',1/np.abs(CU).max(),'pendiente máx %',np.abs(np.gradient(YR)/PASO).max()*100)
    from scipy.spatial import cKDTree
    A=cKDTree(PT); mal=[(int(s[i]),int(s[j]),round(float(np.hypot(*(PT[i]-PT[j]))))) for i,j in A.query_pairs(235) if abs(i-j)>70]; print('cruces cerca',len(mal),sorted(mal,key=lambda q:q[2])[:3])
    c=(PT.max(0)+PT.min(0))/2; esc=1000/(np.ptp(PT,axis=0).max()*1.12); im=Image.new('RGB',(1000,1000),(30,60,60)); d=ImageDraw.Draw(im); f=lambda p:(500-(p[0]-c[0])*esc,500-(p[1]-c[1])*esc); col=[(250,220,150),(40,150,60),(200,200,210),(200,80,60),(80,200,220)]
    for i in range(N-1): d.line([f(PT[i]),f(PT[i+1])],fill=col[zi[i]],width=6)
    for i in range(0,N,100): d.text(f(PT[i]+IZ[i]*110),f'{int(s[i])}',fill=(255,255,0))
    im.save('/tmp/abismo/mapa.png'); print('tamaño',np.ptp(PT,axis=0))
