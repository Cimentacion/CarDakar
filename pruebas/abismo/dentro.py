#!/usr/bin/env python3
"""Cuece todo lo de dentro → /tmp/abismo/dentro.pkl"""
import sys,pickle,time
import salas as S, cocina
from malla import *
r,b=(int(sys.argv[1]),int(sys.argv[2])) if len(sys.argv)>2 else (220,4)
for f in S.SALAS: f()
t=time.time(); g=V(.50,.53,.58)*.95; L=cocina.cuece(S.AL.b,'dentro',(g*1.1,g,V(0,0,0)),(V(0,1,0),V(0,0,0),0.),r,b); print('cocido en',time.time()-t)
# revelado por tramos: la vista se acostumbra a cada sala. Cuánto se sube la luz en cada metro, según lo que recibe la calzada
mt=np.zeros(N); 
fi=[(b,l+s) for b,(l,s) in zip(S.AL.b,L) if b[1] in('firme','pulido')]; ss_=np.concatenate([b[5][:,0]+(M['turbinas'][0] if b[1]=='pulido' else 0) for b,_ in fi]); lu=np.concatenate([q.mean(1)*b[4].mean(1) for b,q in fi]); lat=np.concatenate([b[5][:,1] for b,_ in fi])
val=np.array([np.median(lu[(np.abs(ss_-x)<26)&(np.abs(lat)<12)]) if ((np.abs(ss_-x)<26)).any() else np.nan for x in SS]); OB=.135
obj=np.full(N,OB); 
for k,v in (('turbinas',.105),('silos',.12),('prensas',.06),('pozo',.085),('vestibulo',.17),('hipostila',.15),('marmol',.42),('cisterna',.20),('canal',.20),('muros',.18),('catedral',.40)): obj[(SS>=M[k][0])&(SS<=M[k][1])]=v
from scipy.ndimage import gaussian_filter1d as gf
sube=np.clip(np.nan_to_num(obj/np.maximum(val,1e-4),nan=1.),.6,9.); sube=np.exp(gf(np.log(sube),9,mode='nearest')); print('sube',{k:round(float(np.median(sube[(SS>=M[k][0])&(SS<=M[k][1])])),2) for k in('turbinas','silos','prensas','pozo','vestibulo','hipostila','marmol','cisterna','canal','muros','catedral')})
from scipy.spatial import cKDTree
arb=cKDTree(PT); L2=[]
for b,(l,s) in zip(S.AL.b,L):
    j=arb.query(b[2][:,[0,2]])[1]; k=sube[j]; a,c=(M['pozo'][0]+28,M['pozo'][1]-24); m=(SS[j]>a)&(SS[j]<c); k[m]=np.median(sube[(SS>a+60)&(SS<c-60)]); a,c=(M['cisterna'][0]+34,M['cisterna'][1]-34); m=(SS[j]>a)&(SS[j]<c); k[m]=np.median(sube[(SS>a+60)&(SS<c-60)]); L2.append((l*k[:,None]+.006,s*k[:,None]))
L=L2
pickle.dump(dict(bl=S.AL.b,luz=L,lim=S.LIMI,duros=S.DUROS,aguas=S.AGUAS,pozo=S.POZO,cist=S.CIST,giran=S.GIRAN),open('/tmp/abismo/dentro.pkl','wb'),4)
