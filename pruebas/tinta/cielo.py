#!/usr/bin/env python3
"""Cúmulos pintados: medio horizonte (180°) × 50° de alto, casa por los lados. RGB = nube, A = tapa.
Cada nube es un montón de esferas con esferas más chicas encima; se iluminan de lado y se pasan a tres tonos de aguada."""
from trazo import *
W,H=2048,560; R=np.random.default_rng(23); Z=np.full((H,W),-1e9,np.float32); NX=np.zeros((H,W),np.float32);NY=np.zeros((H,W),np.float32); ID=np.zeros((H,W),np.float32); BA=np.zeros((H,W),np.float32); cu=0
def esfera(x,y,z,r,b,id_):
    x0=int(x-r);x1=int(x+r)+2;y0=max(0,int(y-r));y1=min(H,int(y+r)+2)
    if y1<=y0: return
    X,Y_=np.meshgrid(np.arange(x0,x1),np.arange(y0,y1)); dx,dy=(X-x)/r,(Y_-y)/r; q=1-dx*dx-dy*dy; m=q>0; zz=np.where(m,z+r*np.sqrt(np.maximum(q,0)),-1e9); Xi=X%W; o=zz>Z[Y_,Xi]; Z[Y_[o],Xi[o]]=zz[o]; NX[Y_[o],Xi[o]]=dx[o]; NY[Y_[o],Xi[o]]=-dy[o]; ID[Y_[o],Xi[o]]=id_; BA[Y_[o],Xi[o]]=b
def cumulo(cx,base,w,h,sem):
    """cx, base (px desde arriba), ancho y alto"""
    R=np.random.default_rng(sem); lo=[]
    pico=[(R.uniform(-.75,.75),R.uniform(.45,1.)) for _ in range(max(2,int(w/110)))]; pico[0]=(R.uniform(-.2,.2),1.); al=lambda u:max(p[1]*math.exp(-((u-p[0])/.26)**2) for p in pico)*(1-abs(u)**4)+.10
    n=int(w/13)
    for i in range(n):
        u=-1+2*(i+R.random())/n; a=al(u)*h; r=R.uniform(.10,.17)*h+10; y=0
        while y<a: lo.append((cx+u*w/2+R.uniform(-.4,.4)*r,base-y*1.,R.uniform(-.4,.4)*r-y*.12,r*R.uniform(.75,1.15)*(1-.35*y/h))); y+=r*R.uniform(.5,.9)
    id_=R.uniform(0,1)
    for x,y,z,r in lo: esfera(x,y,z,r,base,id_)
    for x,y,z,r in lo:
        for _ in range(7): t=R.uniform(-.5,3.6); f=R.uniform(.0,.75); q=r*R.uniform(.22,.42); esfera(x+r*.86*math.cos(t)*(1-f*.4),y-r*.86*math.sin(t)*(1-f*.4),z+r*f*.75,q,base,id_)
    for x,y,z,r in lo[::2]:
        for _ in range(3): t=R.uniform(-.2,3.4); q=r*R.uniform(.14,.22); esfera(x+r*1.08*math.cos(t),y-r*1.08*math.sin(t),z+r*.35,q,base,id_)
for i,(cx,b,w,h) in enumerate(((180,508,420,190),(1000,512,520,270),(1650,505,460,215),(590,520,330,95),(1330,518,300,105),(1930,520,260,80),(380,250,170,40),(1240,205,220,46),(1790,235,190,38),(820,170,120,24))): cumulo(cx,b,w,h,40+i*3)
a=(Z>-1e8).astype(np.float32); Zs=np.where(a>0,Z,0)
sua=lambda q,k:cv2.GaussianBlur(np.pad(q*a,((0,0),(40,40)),mode='wrap'),(0,0),k)[:,40:-40]/np.maximum(cv2.GaussianBlur(np.pad(a,((0,0),(40,40)),mode='wrap'),(0,0),k)[:,40:-40],.05)
nx=.12*NX+.50*sua(NX,4.5)+.55*sua(NX,15);ny=.12*NY+.50*sua(NY,4.5)+.55*sua(NY,15); nz=np.sqrt(np.clip(1-nx**2-ny**2,0,1)); yy=np.arange(H)[:,None]*np.ones((1,W)); alt=np.clip((BA-yy)/170.,0,1); L=nx*-.52+ny*.62+nz*.42+alt*.30-.18; L+=(np.pad(fbt(2048,40,5,4),0)[:H]-.5)*.30
s=lambda a_,b_,x:(lambda t:t*t*(3-2*t))(np.clip((x-a_)/(b_-a_),0,1)); L=cv2.GaussianBlur(L.astype(np.float32),(0,0),1.6); t1=s(.12,.30,L)*.7+.3*s(-.2,.5,L); t2=s(.50,.68,L)*.7+.3*s(.35,.95,L); K=lambda *q:np.array(q,np.float32)/255
c=K(158,184,202)*(1-t1[...,None])+K(222,229,229)*t1[...,None]; c=c*(1-t2[...,None])+K(255,252,242)*t2[...,None]; pan=np.clip(1-alt*2.2,0,1)[...,None]*.35; c=c*(1-pan)+K(196,214,222)*pan
# contorno: donde una bola tapa a otra
d=np.maximum(np.abs(np.roll(Zs,1,1)-Zs),np.abs(np.roll(Zs,1,0)-Zs)); e=s(9,26,cv2.GaussianBlur(d,(0,0),.7))*a; e*=s(.40,.62,fbt(2048,56,9,3)[:H]); c=c*(1-.36*e[...,None])+K(110,112,124)*.30*e[...,None]
n=fbt(2048,300,8,2)[:H]; c=c*(1+(n-.5)[...,None]*.06)
al=cv2.GaussianBlur(a,(0,0),.8); bo=s(0,26,BA-yy); chi=cv2.GaussianBlur((BA<300).astype(np.float32),(0,0),3); al=al*np.where(a>0,np.maximum(.25+.75*bo,chi*(.72+.28*s(-6,16,BA-yy))),1); al*=np.clip((H-yy)/30.,0,1); so=a>.5; q,l=cv2.distanceTransformWithLabels((~so).astype(np.uint8),cv2.DIST_L2,5,labelType=cv2.DIST_LABEL_PIXEL); idx=np.zeros(l.max()+1,np.int64); idx[l[so]]=np.flatnonzero(so); c=c.reshape(-1,3)[idx[l]].reshape(c.shape)
im=np.clip(np.dstack([c,al]),0,1); guarda(im,'/tmp/tinta/c_cielo.png'); t=np.linspace(1,0,H)[:,None,None]; f=K(196,228,226)*(1-t**.55)+K(34,134,184)*t**.55; guarda(im[...,:3]*im[...,3:]+f*(1-im[...,3:]),'/tmp/tinta/ver.png',False)
