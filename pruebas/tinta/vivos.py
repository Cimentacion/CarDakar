#!/usr/bin/env python3
"""Dónde está cada vecino y por dónde vuela cada bruja → sitios.json + .bin. Y las tablas de la física (mismo formato que la isla) → datos.json + .bin"""
from obra import *
import pickle,ast,re
src=open('ciudad.py').read(); R=np.random.default_rng(5); sP,sC,sA,sZ,sMi,sV,sB=[M[k] for k in('puerto','cuesta','arcos','plaza','mirador','viaducto','brujas')]
LD=eval(re.search(r'^LD=(lisa\(.*\))$',src,re.M).group(1)); LI=eval(re.search(r'^LI=(lisa\(.*\))$',src,re.M).group(1)); MU=eval(re.search(r'MU=(lisa\(\[.*?\]\))',open('resto.py').read()).group(1)); D=pickle.load(open('/tmp/tinta/ciudad.pkl','rb')); T=cv2.imread('/tmp/tinta/sombra.png',0)
z0,z1=sZ+2.,sZ+212.; SI={}
def sol(s,l):
    if abs(l)>29: return 1.
    u=sh(0,[s],[l])[0]; return float(T[min(TH-1,int(u[1]*TH)),min(TW-1,int(u[0]*TW))]>127)
def pon(nom,k,p,az,c,e=1.,ey=None): cy,sy=math.cos(az)*e,math.sin(az)*e; SI.setdefault((nom,k),[]).append([cy,0,sy,p[0],0,ey or e,0,p[1],-sy,0,cy,p[2],*c])
def vecino(s,l,y=.15,mira=None,q=None):
    s=s%LAR; t=fr(s)[1]; at=math.atan2(t[0],t[1]); az=at+(R.choice([0,math.pi])+R.uniform(-.5,.5) if mira is None else mira+R.uniform(-.4,.4)); pon('gente',trozo(s),W(s,l,y),az,((R.integers(16) if q is None else q)/16.+.01,sol(s,l),R.random(),R.random()),R.uniform(.94,1.06))
def corro(s,l,y=.15,n=3):
    for i in range(n): a=6.28*i/n+R.uniform(-.3,.3); vecino(s+.62*math.cos(a),l+.62*math.sin(a),y,mira=math.atan2(-math.sin(a),-math.cos(a)))
libre=lambda s:not any(p-2<s%LAR<q+2 for p,q in D['ARC']); mut=lambda s:(s%LAR)<sC-118 or (s%LAR)>LAR-48
s=0.
while s<LAR:
    for sg,L in((1,LI),(-1,LD)):
        l=float(L(s)); pz=sg>0 and z0-3<s<z1+3; via=(sV+38<s<sV+298) or (sV+432<s<sB-14)
        if not libre(s): continue
        if sg>0 and mut(s):
            r=R.random()
            if r<.5: vecino(s,float(MU(s))-R.uniform(.55,1.1),.14,mira=math.pi/2 if R.random()<.6 else None)
            elif r<.62: corro(s,float(MU(s))-1.3,.14)
            continue
        if pz: continue
        if via:
            if R.random()<.5: vecino(s,sg*(l+.1),mira=(math.pi/2*sg if R.random()<.5 else None))
            continue
        r=R.random(); d=R.uniform(.55,1.7)
        if sg<0 and (sMi+110<s<sMi+262 or sMi+338<s<sV+38): r<.75 and vecino(s,-(l-.1-R.uniform(0,.5)),mira=-math.pi/2); continue
        if r<.62: vecino(s+R.uniform(-2,2),sg*(l-d))
        elif r<.72: corro(s,sg*(l-1.35))
    s+=R.uniform(3.6,8.5) if not(sB<s<LAR-60) else R.uniform(4.5,10)
for _ in range(120):          # la plaza, llena
    s=R.uniform(z0+4,z1-4); l=22+34*R.random()**.8
    if abs(s-(sZ+107))<4 and l<34: continue
    vecino(s,l,.17) if R.random()<.7 else corro(s,l,.17,int(R.integers(3,5)))
for s in(sB+18,sB+19.3,sB+300,sB+301.5,sB+560,LAR-200): vecino(s,-(float(LD(s))-1.6),q=9,mira=math.pi/2)
# brujas: MODEL = centro de la vuelta; CUSTOM = (cuál/4, radio/200, velocidad, fase) y el achatado va en la escala
def bruja(s,l,y,r,v,q=None,ac=.7): p=W(s,l,y); pon('bruja',0,p,R.uniform(0,6.28),((R.integers(3) if q is None else q)/4.+.01,r/200.,v,R.random()),ac,1.)
for s,l,y,r,v in((sZ+107,40,40,34,.42),(sZ+107,40,40,34,-.36),(sZ+107,20,24,52,.30),(sZ+60,10,30,70,.26),(sC+200,0,17,60,.30),(sC+430,0,24,80,.24),(sC+640,0,20,55,-.32),(sA+150,0,26,60,.30),(sA+400,0,24,65,-.28),(sMi+190,-60,8,46,.36),(sMi+190,-90,2,60,-.30),(sV+120,30,6,40,.36),(sV+200,-40,10,55,.30),(sV+520,20,8,46,-.34),(sV+600,-20,14,60,.28),(sB+60,0,17,40,.36),(sB+190,0,20,46,-.34),(sB+300,0,15,38,.40),(sB+470,0,18,50,.32),(sB+610,0,16,40,-.38),(sB+760,0,20,52,.30),(sB+980,0,18,44,.34),(200,20,20,60,.28),(480,10,26,70,-.24),(700,20,18,50,.30)): bruja(s,l,y,r,v); R.random()<.4 and bruja(s,l,y+3,r*.9,v)
tab=[];buf=[];o=0
for (nom,k),L in sorted(SI.items()):
    a=np.array(L,np.float32); c=np.round(a[:,[3,11]].mean(0)); a[:,3]-=c[0]; a[:,11]-=c[1]; g=3. if nom=='gente' else 110.; lo=a[:,[3,7,11]].min(0)-g; hi=a[:,[3,7,11]].max(0)+g; tab.append([nom,k,len(a),o,170 if nom=='gente' else 900,0,float(c[0]),float(c[1]),*map(float,lo),*map(float,hi-lo)]); buf.append(a.ravel()); o+=a.size
np.concatenate(buf).astype(np.float32).tofile('/tmp/tinta/sitios.bin'); json.dump(tab,open('/tmp/tinta/sitios.json','w')); print('gente',sum(len(v) for (n,_),v in SI.items() if n=='gente'),'brujas',sum(len(v) for (n,_),v in SI.items() if n=='bruja'),'trozos',len(tab))
# ================================================ tablas
LC=np.array(sorted({float(q) for q in np.r_[np.arange(-12,13,6),[-12.3,12.3,-12.45,12.45,-14.5,14.5,-17,17,-20,20,-24,24,-30,30,-40,40,-55,55,-80,80,-110,110]]})); NC=len(LC); H=np.repeat(YR[:,None],NC,1).astype(float); H[:,np.abs(LC)>12.4]+=.15
izq=np.array([float(LI(s)) for s in SS]); der=np.array([-float(LD(s)) for s in SS]); via=((SS>sV+36)&(SS<sV+298))|((SS>sV+432)&(SS<sB-12)); iz=np.where(via,izq-.35,izq-2.2); de=np.where(via,der+.35,der+2.2); m=(SS<sC-120)|(SS>LAR-48); iz[m]=np.array([float(MU(s)) for s in SS])[m]-1.9; m=(SS>z0+6)&(SS<z1-6); iz[m]=21.2
for a,b,i,d in D['LIM']:
    for k in(-LAR,0,LAR): m=(SS+k>=a-.1)&(SS+k<=b+.1); iz[m]=np.minimum(iz[m],i); de[m]=np.maximum(de[m],d)
def emb(v):
    v=v.copy()
    for _ in range(60): v=np.minimum(v,np.minimum(np.roll(v,1),np.roll(v,-1))+1.5)
    return v
iz=emb(iz); de=-emb(-de); TE=np.full(N,999.)
for a,b,h in D['TECHO']: TE[(SS>=a-2)&(SS<=b+2)]=h
print('límites',iz.min(),iz.max(),de.min(),de.max(),'techos',int((TE<900).sum()))
mn=np.array([PT[:,0].min()-150,PT[:,1].min()-150]); mx=PT.max(0)+150; cel=16.; cx=int((mx[0]-mn[0])//cel)+1; cz=int((mx[1]-mn[1])//cel)+1; X,Z=np.meshgrid(mn[0]+(np.arange(cx)+.5)*cel,mn[1]+(np.arange(cz)+.5)*cel); dd,jj=arb.query(np.stack([X.ravel(),Z.ravel()],1)); cer=np.where(dd<128,jj,-1).astype(np.int32); G=np.zeros((8,8),np.float32)+2.
ox0,oz0=-300.,-900.; ow,oh=240,460; XX,ZZ=np.meshgrid(ox0+np.arange(ow)*5.,oz0+np.arange(oh)*5.); YY=tierra(XX,ZZ); dq,sq,lq=lateral(XX,ZZ); mu=np.array([float(MU(s)) for s in SS]); en=((sq<sC-112)|(sq>LAR-60))&(np.abs(lq)<90); ag=(YY<=0); ag=np.where(en&(lq>0),lq>np.interp(sq,SS,mu),ag)
from scipy.ndimage import distance_transform_edt as edt
D_=np.where(ag,edt(ag)*5,-edt(~ag)*5).clip(-20,128)
arr={};pos=0;fo=open('/tmp/tinta/datos.bin','wb')
def pn(k,a,t):
    global pos
    b=np.asarray(a,{'f':np.float32,'v2':np.float32,'i':np.int32,'b':np.uint8}[t]).tobytes(); fo.write(b); arr[k]=[pos,len(b),t]; pos+=len(b)
DU=np.zeros((0,3),np.float32)
for k,a,t in(('PT',PT,'v2'),('TG',TG,'v2'),('YR',YR,'f'),('OFF',np.zeros(N),'f'),('CU',CU,'f'),('H',H,'f'),('LC',LC,'f'),('G',G,'f'),('zi',zi,'b'),('cer',cer,'i'),('izq',iz,'f'),('der',de,'f'),('costa',np.full(N,999.),'f'),('agua',np.full(N,999.),'f'),('duro',DU,'f'),('orilla',np.frombuffer(D_.astype(np.float16).tobytes(),np.uint8),'b'),('techo',TE,'f')): pn(k,a,t)
fo.close(); json.dump(dict(arr=arr,num=dict(ow=ow,oh=oh,omx=ox0,omz=oz0,N=N,NC=NC,PASO=5.0,mnx=float(mn[0]),mnz=float(mn[1]),PG=10.0,gx=8,gz=8,cx=cx,cz=cz,cel=16.0,Vx=0.,Vz=0.,marcas={k:[float(v),float(v)+100] for k,v in M.items()},zin=zin,LAR=LAR,SAL=275.0)),open('/tmp/tinta/datos.json','w')); print('datos',pos//1024,'KB')
