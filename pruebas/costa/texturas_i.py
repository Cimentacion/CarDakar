#!/usr/bin/env python3
"""Texturas de la isla: ruido que casa y panorama de cúmulos (L = luz, A = nube)."""
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter as gf, zoom
T='/home/claude/cardakar/texturas/'
def ruido(n,oct,sem,f0=4):
    r=np.random.default_rng(sem); s=np.zeros((n,n)); a=1.
    for k in range(oct):
        m=f0*2**k
        if m>n: break
        g=r.random((m,m)); u=np.arange(n)*m/n; i=np.floor(u).astype(int); f=u-i; f=f*f*(3-2*f); g=np.concatenate([g,g[:1]],0); g=np.concatenate([g,g[:,:1]],1); a0=g[i][:,i]*(1-f)+g[i][:,i+1]*f; a1=g[i+1][:,i]*(1-f)+g[i+1][:,i+1]*f; s+=a*(a0*(1-f[:,None])+a1*f[:,None]); a*=.55
    s-=s.min(); s/=s.max(); o=np.argsort(np.argsort(s.ravel())).reshape(n,n)/(n*n); return .5*s+.5*o
def main():
    Image.fromarray((ruido(256,6,4)*255).astype(np.uint8)).save(T+'i_ruido.png')
    W,H=4096,512; r=np.random.default_rng(12); Zb=np.full((H,W),-1e9); luz=np.zeros((H,W)); alfa=np.zeros((H,W))
    yy,xx=np.mgrid[0:H,0:W].astype(np.float32); L=np.array([-.45,.78,.44]); L/=np.linalg.norm(L)
    nub=[]
    for k in range(64):
        cerca=r.random()<.72; v=r.uniform(.70,.985) if cerca else r.uniform(.2,.66); an=r.uniform(120,420)*(1.15 if v>.8 else .55); al=an*r.uniform(.22,.52)*(1.0 if v>.75 else .45); nub.append((r.uniform(0,W),v*H,an,al,v))
    for x0,g in((900,1.0),(2300,1.25),(3500,.9)): nub.append((x0,.955*H,430*g,300*g,.95))
    nub.sort(key=lambda q:q[1]) 
    det=np.tile(ruido(512,6,9,10),(1,8)); wa=np.tile(ruido(512,5,21,14)-.5,(1,8)); wb=np.tile(ruido(512,5,22,14)-.5,(1,8))
    for x0,yb,an,al,v in nub:
        P=[]
        nt=r.integers(2,5); to=[(r.uniform(-.32,.32)*an,r.uniform(.55,1)*al) for _ in range(nt)]
        for tx,th in to:
            for j in range(34):
                h=r.random()**.8*th; w=an*.26*(1-h/th*.72)+6; P.append((tx+r.normal(0,.5)*w,h,(.045+.17*r.random()**1.6)*an*(1-.40*h/th)*.68))
        for j in range(26): P.append((r.uniform(-.5,.5)*an,r.uniform(0,.12)*al,(.05+.07*r.random())*an))
        x1=int(-an*.8);x2=int(an*.8); xs=np.arange(x1,x2)+x0; ya=max(0,int(yb-al*1.5)); yc=min(H,int(yb+an*.12)); X,Y=np.meshgrid(xs,np.arange(ya,yc)); z=np.full(X.shape,-1e3); dn=np.zeros(X.shape)
        ix=np.mod(xs.astype(int),W); iy=np.arange(ya,yc); am=an*.10; X=X+wa[np.ix_(iy,ix)]*am*1.3; Y=Y+wb[np.ix_(iy,ix)]*am
        for px,ph,rad in P:
            d2=((X-x0-px)**2+(Y-(yb-ph))**2)/rad**2; q=np.sqrt(np.clip(1-d2,0,1))*rad; z=np.where(d2<1,np.maximum(z,q+rad*.15+ (1-abs(px)/an)*an*.10),z); dn=np.maximum(dn,np.clip(1.25-d2,0,1)*1.0)
        D=det[np.ix_(iy,ix)]; z=np.where(z<-500,0,z)+D*an*.035; l=0
        for sg,pe,kz in((an*.006+.8,.42,1.0),(an*.03+1,.33,.8),(an*.09+2,.25,.6)):
            zs=gf(z,sg); gy,gx=np.gradient(zs); n=np.stack([-gx,gy,np.full_like(gx,kz)],-1); n/=np.linalg.norm(n,axis=-1)[...,None]; l=l+pe*np.clip((n@L)*.8+.30,0,1)
        alt=np.clip((yb-Y)/max(al,1),0,1); l=np.clip((l-.30)*1.75,0,1); l=l*(.38+.80*alt**.6)
        base=1-np.clip((Y-(yb-3))/ (an*.045+2),0,1); a=np.clip((dn+(D-.5)*.8-.34)*3.0,0,1)*base; a=gf(a,.8); l=np.clip(gf(l,.7),0,1)
        A0=alfa[np.ix_(iy,ix)]; L0=luz[np.ix_(iy,ix)]; hz=np.clip((v-.80)/.2,0,1); l=l*(1-.12*hz)+.12*hz
        luz[np.ix_(iy,ix)]=L0*(1-a)+l*a; alfa[np.ix_(iy,ix)]=A0+(1-A0)*a
    # cirros finos arriba
    c=ruido(512,5,33,4); c=np.tile(zoom(c,(1,4),order=1),(1,2)); c=np.clip((c-.62)*2.2,0,1)*np.clip(1-np.abs(np.arange(H)/H-.28)/.26,0,1)[:,None]*.42; luz=np.where(alfa<.02,1.,luz/np.maximum(alfa,1e-3)*0+luz); luz=luz*(alfa>0)+(alfa<=0); luz=np.where(alfa>1e-3,np.clip(luz,0,1),1); k=np.clip(alfa/.35,0,1); luz=luz*k+(1-k); alfa=np.maximum(alfa,c); alfa*=np.clip(np.arange(H)/26,0,1)[:,None]; alfa[-6:]*=np.linspace(1,.55,6)[:,None]
    Image.merge('LA',[Image.fromarray((luz*255).astype(np.uint8)),Image.fromarray((np.clip(alfa,0,1)*255).astype(np.uint8))]).save(T+'i_nubes.png')
    F=np.array([70,140,240])*(1-np.linspace(0,1,H)[:,None,None])+np.array([200,232,250])*np.linspace(0,1,H)[:,None,None]; co=np.array([140,178,224])*(1-luz[...,None])+255*luz[...,None]; im=F*(1-alfa[...,None])+co*alfa[...,None]; Image.fromarray(np.clip(im,0,255).astype(np.uint8)).resize((2048,256)).save('/tmp/costa/nubes.png')
main()
