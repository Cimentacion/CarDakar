#!/usr/bin/env python3
"""Tablas para la física de la ruta (mismo formato que la isla) → /tmp/abismo/datos.json + .bin. Se leen con Costa.gd (cual = 1)."""
import pickle
from terreno import *
fu=pickle.load(open('/tmp/abismo/fuera_crudo.pkl','rb')); de=pickle.load(open('/tmp/abismo/dentro.pkl','rb'))
LC=np.array(sorted({float(q) for q in np.r_[np.arange(-12,13,6),[-12.6,12.6,-13.7,13.7,-15,15,-16.5,16.5,-18.5,18.5,-20.6,20.6,-23,23,-26,26,-29.5,29.5,-33,33,-37,37,-42,42,-48,48,-55,55,-63,63,-72,72,-83,83,-96,96,-110,110]]})); NC=len(LC)
S_,L_=np.meshgrid(SS,LC,indexing='ij'); H=np.repeat(YR[:,None],NC,1).astype(float)
f=SS<3130; q=perfil(S_[f],L_[f]); q=np.where(np.abs(L_[f])<12.2,YR[f][:,None],q); H[f]=q
# piscinas: se entra y se sale por una rampa corta; el agua queda por encima
AG=[]
for s0,s1,a,b,h in de['aguas']:
    m=(SS>=s0-2)&(SS<=s1+2)
    if m.sum()<2: continue
    c=(LC>=a+.4)&(LC<=b-.4); H[np.ix_(m,c)]-=.45+min(h,.35); AG.append((s0,s1,a,b))
cx_,cz_,R_,yt,yb=de['pozo']
# límites
izq=np.full(N,999.);der=np.full(N,-999.)
bos=(SS>=930)&(SS<=3110); izq[bos]=28.5;der[bos]=-28.5; pl=SS<930; der[pl]=-25.5; izq[pl]=999.
for s0,s1,i,d in list(fu['lim'])+list(de['lim']):
    m=(SS>=s0-.1)&(SS<=s1+.1); izq[m]=np.minimum(izq[m],i); der[m]=np.maximum(der[m],d)
a,b=M['muros']; n_=int((b-a)//42)          # en cada muro redondo se pasa por el agujero
for k in range(1,n_): q=a+k*(b-a)/n_; m=np.abs(SS-q)<5.1; izq[m]=np.minimum(izq[m],13.7); der[m]=np.maximum(der[m],-13.7)
izq=np.where((SS>4085)&(izq>200),14.,izq); der=np.where((SS>4085)&(der<-200),-14.,der)
print('sin límite',[(int(a)) for a in SS[(SS>3110)&((izq>200)|(der<-200))]])
def emb(v):
    v=v.copy(); 
    for _ in range(60): a=np.r_[v[1:],v[-1]]; b=np.r_[v[0],v[:-1]]; v=np.minimum(v,np.minimum(a,b)+3.0)
    return v
izq=np.where(izq<200,izq,90.); izq=emb(izq); izq=np.where((izq>75)&(SS<900),999.,izq); der=-emb(-der)
TE=np.full(N,999.)          # hasta dónde se puede subir (techo), sobre la rasante
for a,b,h in((sF,M['turbinas'][1],33.),(M['prensas'][0],M['prensas'][1],10.6),(M['pozo'][1]-24,M['catedral'][0],8.8),(M['pozo'][0],M['pozo'][0]+28,8.8),(M['vestibulo'][0]+3,M['vestibulo'][1]-3,10.6),(M['hipostila'][0]+3,M['hipostila'][1]-3,20.),(M['marmol'][0]+3,M['marmol'][1]-3,13.),(M['cisterna'][0]+34,M['cisterna'][1]-34,22.),(M['canal'][0]+3,M['canal'][1]-3,15.),(M['muros'][0]+3,M['muros'][1]-3,20.),(M['catedral'][0]+3,LAR,66.),(1922,1968,14.),(2384,2482,15.)): TE[(SS>=a)&(SS<=b)]=h
m=(SS>M['pozo'][0]+28)&(SS<M['pozo'][1]-24); TE[m]=yt-YR[m]-6
p=W(SS,0); ti=tierra(p[:,0],p[:,2]); costa=np.where(SS<1000,ti,999.); agua=np.where(SS<900,costa+7,999.)
DU=np.concatenate([np.load('/tmp/abismo/duros_f.npy'),np.array(de['duros'],np.float32)]); print('duros',len(DU)); DU[:,2]=np.maximum(DU[:,2]-.05,.25)
# rejilla fina de "¿qué fila me toca?" cada 16 m, y la de alturas lejanas cada 20 m
mn=np.array([PT[:,0].min()-150,PT[:,1].min()-150]); mx=PT.max(0)+150; cel=16.; cx=int((mx[0]-mn[0])//cel)+1; cz=int((mx[1]-mn[1])//cel)+1; X,Z_=np.meshgrid(mn[0]+(np.arange(cx)+.5)*cel,mn[1]+(np.arange(cz)+.5)*cel); dd,jj=arb.query(np.stack([X.ravel(),Z_.ravel()],1)); cer=np.where(dd<128,jj,-1).astype(np.int32)
gx,gz=8,8; G=np.zeros((gz,gx),np.float32)+2.          # fuera de la franja no se conduce
# distancia a la orilla para pintar el mar (5 m por punto), la zona de la playa y la ría
ox0,oz0=-400.,-700.; ow,oh=700,1010; XX,ZZ=np.meshgrid(ox0+np.arange(ow)*5.,oz0+np.arange(oh)*5.); YY=alto(XX,ZZ); dq=sl(XX,ZZ); m=(dq[1]<3130)&(dq[0]<108); YY[m]=perfil(dq[1][m],dq[2][m])
from scipy.ndimage import distance_transform_edt as edt
D_=np.where(YY<0,edt(YY<0)*5,-edt(YY>=0)*5).clip(-20,128)
np.save('/tmp/abismo/orilla.npy',D_.astype(np.float16))
arr={};pos=0;fo=open('/tmp/abismo/datos.bin','wb')
def pon(k,a,t):
    global pos
    b=np.asarray(a,{'f':np.float32,'v2':np.float32,'i':np.int32,'b':np.uint8}[t]).tobytes(); fo.write(b); arr[k]=[pos,len(b),t]; pos+=len(b)
pon('PT',PT,'v2');pon('TG',TG,'v2');pon('YR',YR,'f');pon('OFF',np.zeros(N),'f');pon('CU',CU,'f');pon('H',H,'f');pon('LC',LC,'f');pon('G',G,'f');pon('zi',zi,'b');pon('cer',cer,'i');pon('izq',izq,'f');pon('der',der,'f');pon('costa',costa,'f');pon('agua',agua,'f');pon('duro',DU,'f')
pon('orilla',np.frombuffer(D_.astype(np.float16).tobytes(),np.uint8),'b'); pon('charcos',np.array(AG),'f'); pon('techo',TE,'f'); fo.close()
json.dump(dict(arr=arr,num=dict(ow=ow,oh=oh,omx=ox0,omz=oz0,N=N,NC=NC,PASO=5.0,mnx=float(mn[0]),mnz=float(mn[1]),PG=10.0,gx=gx,gz=gz,cx=cx,cz=cz,cel=16.0,Vx=0.,Vz=0.,marcas={k:list(v) for k,v in M.items()},zin=[float(q) for q in zin],LAR=LAR,META=META,SAL=SAL)),open('/tmp/abismo/datos.json','w')); print('datos',pos//1024,'KB','NC',NC)
