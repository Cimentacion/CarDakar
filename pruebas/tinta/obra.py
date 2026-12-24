#!/usr/bin/env python3
"""Utensilios de obra: marco de la calle, almacén de mallas por trozos de 100 m, terreno y sombras."""
import numpy as np, math, json
B=np.load('/tmp/tinta/base.npz',allow_pickle=True); PT,TG,IZ,CU,YR,zi,SS=[B[k] for k in('PT','TG','IZ','CU','YR','zi','s')]; LAR=float(B['LAR']); N=len(SS); M={q[0]:float(q[1]) for q in B['marcas']}; zin=[float(q) for q in B['zin']]; MES=B['mes']; PASO=5.0; TR=100.0
V=lambda *a:np.array(a,float); lin=lambda c:np.where(np.asarray(c)<=.04045,np.asarray(c)/12.92,((np.maximum(c,0)+.055)/1.055)**2.4)
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((np.asarray(x,float)-a)/(b-a),0,1))
SOL=V(.60,.70,-.40); SOL/=np.linalg.norm(SOL)          # hacia dónde está el sol
def fr(s):
    s=np.mod(np.asarray(s,float),LAR); i=np.minimum((s/PASO).astype(int),N-1); f=(s/PASO-i)[...,None]; j=(i+1)%N; p=PT[i]*(1-f)+PT[j]*f; t=TG[i]*(1-f)+TG[j]*f; t=t/np.linalg.norm(t,axis=-1)[...,None]; return p,t,np.stack([t[...,1],-t[...,0]],-1),YR[i]*(1-f[...,0])+YR[j]*f[...,0]
def W(s,l,y=0.,absy=False):
    s,l,y=np.broadcast_arrays(np.asarray(s,float),np.asarray(l,float),np.asarray(y,float)); p,t,z,yr=fr(s); q=p+z*l[...,None]; return np.stack([q[...,0],y if absy else yr+y,q[...,1]],-1)
yr=lambda s:fr(s)[3]
def lisa(P):
    """función periódica a trozos: [(s,valor),…]"""
    P=sorted(P); a=np.array([p[0] for p in P]);b=np.array([p[1] for p in P],float); a=np.r_[a[-1]-LAR,a,a[0]+LAR]; b=np.r_[b[-1],b,b[0]]; return lambda s:np.interp(np.mod(s,LAR),a,b)
# ------------------------------------------------ mapa de sombras: 6 tiras de 1000 m (+12 por lado), cada una con calle, fachada izquierda y derecha
PX=.5; FO=1000.; NF=int(math.ceil(LAR/FO)); AL_=(60.,44.,44.); BA_=(-30.,-2.,-2.); HB=[int(a/PX) for a in AL_]; HF=sum(HB); TW=2048; TH=HF*NF
def sh(tira,s,v,f=None):
    """coordenada (0..1) en el mapa de sombras. f = tira de 1000 m a la que se pega"""
    s=np.asarray(s,float); v=np.asarray(v,float); f=np.floor(np.mod(s.mean() if f is None else f,LAR)/FO); d=np.mod(s,LAR)-f*FO; d=np.where(d<-LAR/2,d+LAR,np.where(d>LAR/2,d-LAR,d)); u=(d+12)/(TW*PX); y0=f*HF+sum(HB[:tira]); q=np.clip((v-BA_[tira])/PX,1.,HB[tira]-1.); return np.stack([np.clip(u,.0003,.9997),(y0+q)/TH],-1)
class Malla:
    def __init__(s): s.g={}
    def tri(s,gr,mat,P,Nn,U,U2,C_,I):
        s.g.setdefault((gr,mat),[]).append((np.asarray(P,np.float32),np.asarray(Nn,np.float32),np.asarray(U,np.float32),np.asarray(U2,np.float32),np.asarray(C_,np.float32),np.asarray(I,np.int32)))
    def quad(s,gr,mat,P,U,U2,C_,n):
        """P = 4 esquinas en orden; n = hacia dónde mira"""
        P=np.asarray(P,float); n=np.asarray(n,float); c=np.cross(P[1]-P[0],P[2]-P[0]); c=c if abs(c).sum()>1e-9 else np.cross(P[2]-P[0],P[3]-P[0]); I=[[0,1,2],[0,2,3]] if c@n<0 else [[0,2,1],[0,3,2]]; s.tri(gr,mat,P,np.broadcast_to(n,(4,3)),U,np.broadcast_to(U2,(4,2)),np.broadcast_to(C_,(4,4)),I)
    def exporta(s,nom,ver,un20=()):
        cab=[];pos=0;tv=tt=0; f=open(f'/tmp/tinta/{nom}.bin','wb'); por={}
        for (gr,mat) in sorted(s.g,key=lambda q:(q[0][0],q[0][1],q[1])):
            Q=s.g[gr,mat]; P=np.concatenate([q[0] for q in Q]);Nn=np.concatenate([q[1] for q in Q]);U=np.concatenate([q[2] for q in Q]);U2=np.concatenate([q[3] for q in Q]);C_=np.concatenate([q[4] for q in Q]); o=0;I=[]
            for q in Q: I.append(q[5]+o); o+=len(q[0])
            I=np.concatenate(I)
            if mat in un20: U=U.copy(); U[:,0]-=np.floor(U[:,0].min()/20)*20
            ce=por.setdefault(gr,np.round((P.min(0)+P.max(0))/2)); v=P-np.array([ce[0],0,ce[2]],np.float32); cab.append(dict(grupo=gr[0],k=int(gr[1]),mat=f'{mat}|{ce[0]:.0f}|{ce[2]:.0f}|{ver.get(gr[0],600)}',nv=len(P),ni=I.size,pos=pos)); tv+=len(P);tt+=len(I)
            for a in(v,Nn,U,U2,C_): b=a.astype(np.float32).tobytes(); f.write(b); pos+=len(b)
            b=I.astype(np.int32).tobytes(); f.write(b); pos+=len(b)
        f.close(); json.dump(cab,open(f'/tmp/tinta/{nom}.json','w')); print(nom,len(cab),'superficies',tv,'vértices',tt,'triángulos',{g:sum(len(q[5]) for (gr,m),Q in s.g.items() if gr[0]==g for q in Q) for g in {k[0][0] for k in s.g}})
trozo=lambda s:int(np.mod(s,LAR)//TR)
# ------------------------------------------------ terreno
from scipy.spatial import cKDTree
arb=cKDTree(PT); VIA=(M['viaducto']+40,M['brujas']-10)
_en=(SS<VIA[0])|(SS>VIA[1]); _K=np.flatnonzero(_en)[::5]; _ex=np.array([[-345,-200,58],[-612,-235,90],[-600,-320,88],[-560,-385,84],[-625,-150,96],[-560,-250,78],[-540,-160,80],[-520,-330,76],[-480,-300,68],[-480,-210,66],[-590,-60,92],[-345,-60,50],[-350,80,46],[-355,220,48],[-470,-120,74],[-470,60,72],[-470,240,66],[-420,-250,78],[-430,480,60],[-520,560,66],[-1000,700,120],[-1050,350,140],[-1100,0,150],[-1050,-350,140],[-900,-650,122],[-500,-760,90],[-150,-760,34],[-700,950,90],[-300,1000,46],[-1500,0,190],[-1400,800,165],[-1400,-900,165],[-1900,300,230],[-1900,-500,210]],float)
_P=np.r_[PT[_K],_ex[:,:2]]; _Y=np.r_[YR[_K]-.6,_ex[:,2]]
def costa_x(z): return 26+ss(560,900,z)*-190+ss(-330,-700,z)*-120+14*np.sin(np.asarray(z)/130.)*ss(520,700,np.abs(np.asarray(z)-100))          # x de la orilla
def tierra(x,z):
    x=np.asarray(x,float);z=np.asarray(z,float); q=np.stack([x.ravel(),z.ravel()],1); r=np.zeros(len(q))
    for a in range(0,len(q),20000): w=1/(((q[a:a+20000,None]-_P[None])**2).sum(-1)+160.)**1.9; r[a:a+20000]=(w@_Y)/w.sum(1)
    r=r.reshape(x.shape); m=costa_x(z)-x; return np.where(m<0,-6.,np.minimum(r,4.4+np.maximum(m-14,0)*.55))
def lateral(x,z):
    q=np.stack([np.ravel(x),np.ravel(z)],1); d,j=arb.query(q); r=q-PT[j]; l=(r*IZ[j]).sum(1); s=j*PASO+(r*TG[j]).sum(1)/np.maximum(.35,1-l*CU[j]); return d.reshape(np.shape(x)),np.mod(s,LAR).reshape(np.shape(x)),l.reshape(np.shape(x))
# ------------------------------------------------ lo que da sombra: planta en rejilla de 0,5 m con la altura de arriba (y otra capa para lo que vuela sobre la calle)
GX0,GZ0=-1000.,-700.; GN=(3400,2400); TOP=np.full(GN,-99.,np.float32); VU0=np.full(GN,999.,np.float32); VU1=np.full(GN,-99.,np.float32)
import cv2
def bulto(P,y,y0=None):
    """polígono (n,2) en planta con techo a y (y suelo y0 si vuela)"""
    q=((np.asarray(P,float)-[GX0,GZ0])/PX); a=np.floor(q.min(0)).astype(int)-1; b=np.ceil(q.max(0)).astype(int)+2; a=np.maximum(a,0); b=np.minimum(b,[GN[1],GN[0]]); 
    if (b<=a).any(): return
    m=np.zeros((b[1]-a[1],b[0]-a[0]),np.uint8); cv2.fillPoly(m,[np.round((q-a)*16).astype(np.int32)],1,shift=4); s_=(slice(a[1],b[1]),slice(a[0],b[0])); m=m>0
    if y0 is None: TOP[s_]=np.where(m,np.maximum(TOP[s_],y),TOP[s_])
    else: VU0[s_]=np.where(m,np.minimum(VU0[s_],y0),VU0[s_]); VU1[s_]=np.where(m,np.maximum(VU1[s_],y),VU1[s_])
def cae_sombra(P,alcance=110.):
    """1 = al sol, 0 = en sombra (con borde suave), para puntos (n,3)"""
    P=P.astype(np.float32); d=np.full(len(P),9.,np.float32); h=math.hypot(SOL[0],SOL[2]); ux,uz,uy=SOL[0]/h,SOL[2]/h,SOL[1]/h; t=.7
    while t<alcance:
        i=((P[:,2]+uz*t-GZ0)/PX).astype(int).clip(0,GN[0]-1); j=((P[:,0]+ux*t-GX0)/PX).astype(int).clip(0,GN[1]-1); y=P[:,1]+uy*t; e=y-TOP[i,j]; v=np.maximum(VU0[i,j]-y,y-VU1[i,j]); d=np.minimum(d,np.minimum(e,v)/(1.+t*.004)); t+=.5 if t<60 else .8
    return np.clip(d/.55+.5,0,1)
def hornea(LI,LD):
    """LI, LD: línea de fachada a cada lado"""
    global TOP; TOP=cv2.morphologyEx(TOP,cv2.MORPH_CLOSE,np.ones((7,7),np.uint8))          # las rendijas entre casas no dejan pasar rayitas de sol
    T=np.zeros((TH,TW),np.float32); u=np.arange(TW)*PX-12+PX/2
    for f in range(NF):
        s=u+f*FO; o=f*HF
        for k in range(3):
            v=(np.arange(HB[k])+.5)*PX+BA_[k]; S_,Q=np.meshgrid(s,v); P=W(S_,Q,.12) if k==0 else W(S_,(LI(S_)-.7) if k==1 else -(LD(S_)-.7),Q); T[o:o+HB[k]]=cae_sombra(P.reshape(-1,3)).reshape(S_.shape); o+=HB[k]
    T[-HF+40:-20,1200:]=1.          # trozo siempre al sol, para lo que no tiene sombra propia
    return T
ALSOL=np.array([.8,(TH-HF/2)/TH])
