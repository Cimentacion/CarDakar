#!/usr/bin/env python3
"""Ajusta la luz de fuera por zonas (sol y cielo de cada tramo) y la niebla del fondo del valle; luego exporta."""
import pickle, numpy as np
from terreno import *
from exporta import exporta
d=pickle.load(open('/tmp/abismo/fuera_crudo.pkl','rb')); bl=d['bl']; L=d['luz']; S0=SS[:NF]
#        metros   cielo (rgb)            sol (rgb)
MOD=[(0,(.56,.55,.52),(.56,.56,.56)),(900,(.56,.55,.52),(.56,.56,.56)),(1120,(2.15,1.86,1.10),(.84,.80,.62)),(2950,(2.15,1.86,1.10),(.84,.80,.62)),(3110,(.90,.70,.50),(.40,.43,.46)),(3650,(.90,.70,.50),(.40,.43,.46)),(4070,(1.10,.76,.55),(.42,.27,.19)),(4340,(1.10,.76,.56),(.40,.25,.17))]
ms=np.array([m[0] for m in MOD]); mc=np.array([m[1] for m in MOD],float); mo=np.array([m[2] for m in MOD],float); q=lambda A:np.stack([np.interp(S0,ms,A[:,k]) for k in range(3)],-1); KC=q(mc);KS=q(mo); NI=np.interp(S0,[0,3000,3130,4340],[0,0,1,1]); NIE=C(150,164,172)*.30
K_=np.arange(0,NF,8)
def campos(x,z):
    p=np.stack([x,z],1); dd,j=arf.query(p); r=[KC[j],KS[j],NI[j][:,None]]; f=ss(130,420,dd)[:,None]; o=[]
    w=1/(((p[:,None]-PT[K_][None])**2).sum(-1)+900.)**1.6; w/=w.sum(1)[:,None]
    return [a*(1-f)+(w@b[K_])*f for a,b in zip(r,(KC,KS,NI[:,None]))]
# lo de lejos que queda debajo de la franja sale negro: coge la luz de su vecino al aire
from scipy.spatial import cKDTree as KD
idx=[i for i,b in enumerate(bl) if b[0][0]=='lejos' and b[1]=='tierra']; PP=np.concatenate([bl[i][2] for i in idx]); LL=np.concatenate([L[i][0] for i in idx]); SO=np.concatenate([L[i][1] for i in idx]); dd,ss_,ll_=sl(PP[:,0],PP[:,2]); mal=((ss_<3180)|(ss_>4040))&(ss_<4420)&(np.abs(ll_)<112)&(dd<125)|(LL.mean(1)<.06); print('tapados',mal.sum(),'de',len(mal)); _,j=KD(PP[~mal][:,[0,2]]).query(PP[mal][:,[0,2]],k=4); LL[mal]=LL[~mal][j].mean(1); SO[mal]=SO[~mal][j].mean(1); o=0
for i in idx: n=len(bl[i][2]); L[i]=(LL[o:o+n],SO[o:o+n]); o+=n
L2=[]; BR=[]
for b,(l,s) in zip(bl,L):
    P=b[2]; a,c,n=campos(P[:,0],P[:,2]); l=l*a; s=s*c
    if b[1]=='cae': l=np.tile(np.array([[.42,.47,.50]]),(len(P),1)); s=s*0
    if b[1] not in('luz','haz','nube','vidrio'):
        k=(ss(104,20,P[:,1])[:,None]*.93)*n*(1-ss(900,2200,np.hypot(P[:,0]-pc[0],P[:,2]-pc[1]))[:,None]*.5)          # el fondo del valle se pierde en la bruma
        A=np.maximum(b[4],.02); l=l*(1-k)+(k*NIE)/(A if b[1] not in('firme','agua','cae','embalse') else 1.); s=s*(1-k)
    if b[0][0]=='lejos' and b[1]=='tierra': b[9][:,1]+=4; BR.append(k[:,0])
    else: BR.append(None)
    L2.append((l,s))
if __name__=='__main__':
    bl=[((('bos',b[0][1]),)+tuple(b[1:])) if b[0][0]=='fuera' and b[1] in('corteza','copa') and b[0][1]>=14 else b for b in bl]          # el bosque, de lejos, se lo come la niebla
    def junta(b):          # el monte de lejos, en trozos grandes: son pocas caras y cada trozo es un dibujo más para el móvil
        if b[0][0]!='lejos' or b[1]!='tierra': return b
        c=(b[2].min(0)+b[2].max(0))/2; return ((('lejos',int(c[0]//1700)*100+int(c[2]//1700)),)+tuple(b[1:]))
    bl=[junta(b) for b in bl]
    exporta(bl,L2,'fuera',{'fuera':1500,'bos':560,'lejos':9000,'haz':420,'nube':1800},br=BR)
