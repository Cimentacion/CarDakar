#!/usr/bin/env python3
"""Texturas de la macrociudad (diseño propio): cuatro fachadas que se repiten, azulejo y escamas de cúpula"""
import os,sys; sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'../tumba')); sys.path=[p for p in sys.path if not p.rstrip('/').endswith('momia')]
import numpy as np, cv2, math
from texturas import C,rel,oc,fbm,ruido,guarda
F=np.float32; W=512; Y,X=np.mgrid[0:W,0:W].astype(F)
def ap(x,y0,y1,w,cx):          # vano de arco apuntado
    r=w*.62; u=np.abs(x-cx); c=w/2; t=np.clip((Y-y0)/(w*.8),0,1); an=c*np.sin(np.sqrt(t)*math.pi/2); return (u<an)&(Y>=y0)&(Y<y1)
gor=lambda m,g:cv2.dilate(m.astype(np.uint8),cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(2*g+1,2*g+1)))>0
def fachada(nom,muro,borde,vid,k,modo):
    r=np.random.default_rng(k); c=C(*muro)*(.86+.18*fbm(W,W,128,k)+.10*fbm(W,W,64,k+1)+.05*ruido(W,W,4,k+2))[...,None]; h=fbm(W,W,32,k+3)*4
    if modo==3:          # ladrillo en espiga con cenefas
        f=(Y//12).astype(int); b=np.minimum((X+(f%2)*14)%28,Y%12); c=c*(.72+.28*np.clip(b/2.5,0,1))[...,None]*(.9+.2*np.random.default_rng(1).random((44,20))[f,((X+(f%2)*14)//28).astype(int)%18])[...,None]; h=h+np.clip(b/2,0,1)*3
    pisos=[(20,150),(192,322),(362,492)] if modo!=1 else [(16,240),(272,496)]
    for i,(a,b) in enumerate(pisos):
        cen=[64,192,320,448] if modo in(0,3) else [128,384]; w=54 if modo in(0,3) else 104
        for j,cx in enumerate(cen):
            t=r.integers(4)
            if t==0 and modo!=1 and len(cen)>2: continue
            y0,y1=a+(24 if t==1 else 8),b-14; m=ap(X,y0,y1,w,cx); g=gor(m,7)&~m; g2=gor(m,12)&~gor(m,9)
            dentro=np.clip((Y-y0)/(y1-y0),0,1)[...,None]; cel=(((X+Y)%16<4)|((X-Y)%16<4))
            if modo==1 or t==2:          # mirador de celosía de madera, en saliente
                m2=(np.abs(X-cx)<w*.62)&(Y>y0+6)&(Y<y1+6); c=np.where(m2[...,None],C(118,72,38)*(.75+.45*cel)[...,None],c); fr=m2&((np.abs(np.abs(X-cx)-w*.62)<5)|(np.abs(Y-y0-10)<5)|(np.abs(Y-y1-1)<5)|(np.abs(Y-(y0+y1)/2)<3)|(np.abs(X-cx)<2.5)); c=np.where(fr[...,None],C(156,102,56),c); h=np.where(m2,14+cel*3+fr*5,h); so=(np.abs(X-cx)<w*.66)&(Y>=y1+6)&(Y<y1+22); c=np.where(so[...,None],c*.55,c)
            else:
                v=np.where(cel[...,None],C(96,62,38),C(*vid)*(.35+.5*dentro)) if t==3 else C(*vid)*(.25+.55*dentro); mm=(np.abs(X-cx)<2)|(np.abs(Y-(y0*.45+y1*.55))<2); v=np.where(mm[...,None],C(196,150,92),v); c=np.where(m[...,None],v,c); c=np.where((g|g2)[...,None],C(*borde)*(.9+.12*ruido(W,W,8,k+9))[...,None],c); h=np.where(m,h-10,h)+g*5+g2*3
        # cenefa entre pisos
        q=b+18; z=np.abs(Y-q)<9; ro=((np.abs((X%32)-16)+np.abs(Y-q))<8); c=np.where(z[...,None],np.where(ro[...,None],C(*muro)*.72,C(*borde)*.96),c); h=h+z*4-(z&ro)*3
    d=np.clip((fbm(W,W,64,k+20)-.68)*7,0,1)[...,None]; c=c*(1-d)+C(150,112,76)*d*(.8+.3*ruido(W,W,8,k+21))[...,None]; c*=(.94+.10*np.clip(fbm(W,W,128,k+22)*1.4-.2,0,1))[...,None]
    guarda(nom,np.clip(c*(rel(h,.26)*oc(h,9)*1.30)[...,None],0,1))
fachada('mo_fa0.png',(206,158,108),(246,236,214),(58,92,104),11,0); fachada('mo_fa1.png',(250,230,196),(208,168,112),(44,84,110),31,1); fachada('mo_fa2.png',(224,182,128),(176,112,66),(70,60,52),51,1); fachada('mo_fa3.png',(190,122,82),(240,222,184),(40,96,104),71,3)
# azulejo: estrellas de ocho puntas en azules, con un arco ciego grande cada dos
def est(cx,cy,r): x,y=np.abs((X-cx+W/2)%W-W/2),np.abs((Y-cy+W/2)%W-W/2); return np.minimum(np.maximum(x,y),(x+y)/math.sqrt(2))/r
c=np.tile(C(28,84,128),(W,W,1)); h=np.zeros((W,W),F); 
for i in range(8):
    for j in range(8):
        e=est(32+i*64,32+j*64,27); c=np.where((e<1)[...,None],C(226,218,190) if (i+j)%2 else C(38,150,158),c); c=np.where((e<.72)[...,None],C(22,62,112) if (i+j)%2 else C(236,226,196),c); c=np.where((e<.36)[...,None],C(222,170,62),c); h+=(e<1)*2+(e<.36)*2
        e2=est(i*64,j*64,15); c=np.where((e2<1)[...,None],C(222,170,62),c); c=np.where((e2<.6)[...,None],C(30,120,132),c)
m=ap(X,60,512,300,256); g=gor(m,16)&~m; g2=gor(m,24)&~gor(m,18); f=np.abs(Y-22)<16
c=np.where(m[...,None],c*.0+C(24,74,118)*(.55+.55*np.clip((Y-60)/452,0,1))[...,None]*(1+.5*(((X+Y)%32<4)|((X-Y)%32<4)))[...,None],c); c=np.where(g[...,None],C(240,228,196),c); c=np.where(g2[...,None],C(222,170,62),c); c=np.where(f[...,None],np.where((np.abs((X%64)-32)+np.abs(Y-22)<14)[...,None],C(222,170,62),C(20,58,104)),c); h=np.where(m,-10,h)+g*8+f*4
guarda('mo_azulejo.png',np.clip(c*(.86+.2*fbm(W,W,128,90))[...,None]*(rel(h,.22)*oc(h,8)*1.2)[...,None],0,1))
# cúpula: gajos y rombos en claro (el color lo pone cada cúpula)
u=np.abs((X%64)-32)/32; ro=np.abs(((X/64+Y/64)%1)-.5)+0; r2=np.abs(((X/64-Y/64)%1)-.5); li=(np.minimum(ro,r2)<.07); c=np.tile(C(255,250,238),(W,W,1))*(.88+.20*np.sqrt(np.clip(1-u*u,0,1)))[...,None]; c=np.where(li[...,None],C(255,240,200),c*.93); z=(Y%256)<26; c=np.where(z[...,None],np.where((np.abs((X%32)-16)+np.abs(Y%256-13)<9)[...,None],C(255,236,180),C(170,166,160)),c); h=np.sqrt(np.clip(1-u*u,0,1))*8+li*3+z*4
guarda('mo_cupula.png',np.clip(c*(rel(h,.22)*oc(h,8)*1.18)[...,None],0,1))
# enlosado de las calles y agua de las cascadas
f=(Y//43).astype(int); de=np.random.default_rng(2).random(14)[f%12]*96; x=(X+de)%74; d=np.minimum(np.minimum(x,74-x),np.minimum(Y%42.67,42.67-Y%42.67))+(ruido(W,W,16,4)-.5)*5; t=np.random.default_rng(6).random((13,9))[f%12,((X+de)//74).astype(int)%7]; h=np.clip(d/4,0,1)*5+fbm(W,W,64,7)*7+ruido(W,W,4,8)*1.5; c=C(250,244,234)*(.74+.20*t+.18*fbm(W,W,128,9))[...,None]*(.58+.42*np.clip(d/3.5,0,1))[...,None]; q=np.clip((fbm(W,W,128,12)-.55)*6,0,1)[...,None]; c=c*(1-q*.6)+C(246,232,206)*q*.6; guarda('mo_losa.png',np.clip(c*(rel(h,.24)*oc(h,7)*1.42)[...,None],0,1))
a=np.clip(cv2.GaussianBlur(np.random.default_rng(3).random((W,W)).astype(F),(0,0),1.6)*9-3.9,0,1); a=cv2.blur(np.tile(a,(3,1)),(1,61))[W:2*W]; a=np.clip((a-a.min())/(a.max()-a.min())*1.3,0,1); im=np.dstack([np.clip(.62+.4*a,0,1),np.clip(.80+.22*a,0,1),np.clip(.88+.14*a,0,1),np.clip(.42+.55*a,0,1)*np.clip(np.minimum(X,W-X)/60,0,1)]); from texturas import guarda as _g; import inspect; cv2.imwrite(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../texturas/mo_agua.png'),(im[...,[2,1,0,3]]*255).astype(np.uint8))
# sello del sol: disco alado en oro sobre losa azul
S=512; yy,xx=np.mgrid[0:S,0:S].astype(F); u=(xx-256)/256; v=(yy-256)/256; im=np.zeros((S,S,4),F); d=np.hypot(u*1.57,v)
ma=(np.maximum(np.abs(u)/.96,np.abs(v)/.94)<1); im[ma]=[.08,.22,.42,.92]; bo=ma&~(np.maximum(np.abs(u)/.90,np.abs(v)/.86)<1); im[bo]=[1,.78,.30,1]
for k in range(7):          # plumas en flecha hacia delante
    a0=.30+k*.085; w=(np.abs(v-(-.42+.62*np.abs(u)*1.1+k*.13))<.045)&(np.abs(u)>.17)&(np.abs(u)<.86-k*.055); im[w]=[1,.80-.05*(k%2),.32+.12*(k%2),1]
di=(d<.36); im[di]=[1,.86,.42,1]; im[(d<.27)]=[1,.62,.16,1]; im[(d<.17)]=[1,.95,.70,1]; im=cv2.GaussianBlur(im,(0,0),.9); cv2.imwrite(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../texturas/mo_sello.png'),(np.clip(im,0,1)[...,[2,1,0,3]]*255).astype(np.uint8))
