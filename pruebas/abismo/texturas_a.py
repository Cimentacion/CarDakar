#!/usr/bin/env python3
"""texturas/a_piel.png: cuatro pieles en gris que se repiten cada 5 m: R hormigón encofrado · G travertino · B mármol · A corteza"""
import numpy as np, cv2, os
from PIL import Image
S=1024; r=np.random.default_rng(5); yy,xx=np.mgrid[0:S,0:S].astype(np.float32); fy=np.fft.fftfreq(S)[:,None]*S; fx=np.fft.fftfreq(S)[None]*S
def ru(ex,ey=None,sem=0,p=2.):
    """ruido que se repite: frecuencias alrededor de ex, ey vueltas por imagen"""
    ey=ex if ey is None else ey; q=np.random.default_rng(100+sem).standard_normal((S,S)); f=np.sqrt((fx/ex)**2+(fy/ey)**2); n=np.fft.ifft2(np.fft.fft2(q)/(1+f**p)).real; return (n-n.mean())/n.std()
pm=S/5.
def desp(c,dx,dy): return cv2.remap(c.astype(np.float32),((xx+dx)%S).astype(np.float32),((yy+dy)%S).astype(np.float32),cv2.INTER_LINEAR,borderMode=cv2.BORDER_WRAP)
def surco(d,w): return np.clip(1-np.abs(d)/w,0,1)
# --- hormigón: paneles de 2,5 × 1,25 con sus agujeros de latiguillo, tabla marcada, burbujas y chorretones
u=xx/pm; v=yy/pm; pu=(u/2.5)%1; pv=(v/1.25)%1; id_=(np.floor(u/2.5)%2+2*(np.floor(v/1.25)%4)).astype(int); to=r.normal(0,.045,8)[id_]
h=.5+to+ru(3,3,1)*.028+ru(14,14,2)*.016+ru(120,120,3,1.2)*.020; tab=np.floor(v/.1786); h+=np.random.default_rng(3).normal(0,.016,28)[tab.astype(int)%28]; dt=(v/.1786)%1; h-=.05*surco(np.minimum(dt,1-dt),.045)*(ru(9,40,4)>-.5)
h+=-.05*np.clip(ru(26,1.2,5)-.55,0,2)*.7
ju=np.minimum(pu,1-pu)*2.5; jv=np.minimum(pv,1-pv)*1.25; h-=.24*surco(ju,.022)+.24*surco(jv,.022); h+=.07*surco(ju-.034,.014)*(pu<.5)+.06*surco(jv-.034,.014)*(pv<.5)
for a in(.2,.8):
    for b in(.24,.76): d=np.hypot((pu-a)*2.5,(pv-b)*1.25); h-=.30*np.clip(1-np.maximum(d-.022,0)/.014,0,1); h+=.05*surco(d-.052,.012)
bu=np.zeros((S,S),np.float32)
for _ in range(900): cv2.circle(bu,(int(r.integers(S)),int(r.integers(S))),int(r.integers(1,3)),float(r.uniform(.05,.16)),-1,cv2.LINE_AA)
h-=cv2.GaussianBlur(bu,(0,0),.6)
# --- travertino: hiladas de 0,625 a matajunta, vetas tumbadas y poros
fi=np.floor(v/.625); uo=(u+(fi%2)*.625); sl=(np.floor(uo/1.25)%4+4*(fi%8)).astype(int); to=r.normal(0,.05,32)[sl]; n1=ru(3,26,11); n1=desp(n1,ru(5,5,12)*14,ru(4,4,13)*7+sl*97.); t=.5+to+.055*np.sin(n1*3.2)+.03*n1+ru(90,90,14,1.3)*.016
po=ru(10,60,15,1.6); po=desp(po,sl*53.,sl*31.); t-=.20*np.clip(po-1.45,0,1.2)**.7; ju=np.minimum((uo/1.25)%1,1-(uo/1.25)%1)*1.25; jv=np.minimum((v/.625)%1,1-(v/.625)%1)*.625; t-=.26*np.maximum(surco(ju,.012),surco(jv,.012)); t+=.05*surco(jv-.02,.012)
# --- mármol: placas de 2,5 × 1,667, fondo nublado y venas finas
fi=np.floor(v/(5/3)); sl=(np.floor(u/2.5)%2+2*(fi%3)).astype(int); m=.66+ru(3,3,21)*.022+ru(9,9,22)*.012
for k,(a,b,w,fu) in enumerate(((2.2,3.2,.055,.30),(4.5,6,.035,.17),(9,11,.03,.08))):
    q=ru(a,b,30+k,2.6); q=desp(q,ru(7,7,40+k,2.2)*16+sl*211.,ru(7,7,50+k,2.2)*16+sl*137.); an=.5+.5*np.clip(desp(ru(4,4,60+k),sl*99.,sl*57.)+.4,0,1.6); m-=fu*np.clip(1-np.abs(q)/(w*an),0,1)**1.4*an; m-=fu*.22*np.clip(1-np.abs(q)/(w*7),0,1)**2
ju=np.minimum((u/2.5)%1,1-(u/2.5)%1)*2.5; jv=np.minimum((v/(5/3))%1,1-(v/(5/3))%1)*(5/3); m-=.22*np.maximum(surco(ju,.009),surco(jv,.009)); m=m-.12
# --- corteza de gigante: placas verticales con grietas hondas
g=ru(11,2.0,71,2.2); g=desp(g,ru(4,3,72)*16,0*g); c=.5-.34*np.clip(1-np.abs(g)/.30,0,1)**1.2+.13*np.clip(g,-1,1)+ru(46,7,73)*.05+ru(140,60,74,1.4)*.03; q=desp(ru(5,18,75),0*g,g*30); c-=.12*np.clip(1-np.abs(q)/.10,0,1)*(g>.1)
O=np.stack([h,t,m,c],-1); O=O/np.array([h.mean(),t.mean(),1/1.,c.mean()])*np.array([.5,.5,1,.5]); im=Image.fromarray((np.clip(O,0,1)*255).astype(np.uint8),'RGBA')
sal=os.path.dirname(os.path.abspath(__file__))+'/../../texturas/a_piel.png'; im.save(sal); print(os.path.getsize(sal)//1024,'KB',[round(float(O[...,k].mean()),3) for k in range(4)])
w=Image.new('RGB',(2048,512)); [w.paste(im.getchannel(k).resize((512,512)).convert('RGB'),(k*512,0)) for k in range(4)]; w.save('/tmp/z.jpg')
