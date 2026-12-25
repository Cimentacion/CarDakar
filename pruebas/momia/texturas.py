#!/usr/bin/env python3
"""Texturas del mapa de la momia (diseño propio): casas de adobe, bloques de la pirámide, risco y techo de estrellas"""
import sys,os; AQ=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,os.path.join(AQ,'../tumba'))
from texturas import ruido,fbm,rel,oc,guarda,C,F
import numpy as np, cv2, math
rg=np.random.default_rng(9); n=256
def base(k): return C(226,196,152)*(.80+.26*fbm(n,n,128,100+k))[...,None]*(.92+.14*ruido(n,n,8,k))[...,None],fbm(n,n,32,200+k)*4+(fbm(n,n,128,300+k)>.62)*-2.5
yy,xx=np.mgrid[0:n,0:n].astype(F)
def arco(cx,y0,y1,w): r=w/2; return np.where(yy<y0+r,np.hypot(xx-cx,yy-(y0+r))<r,np.abs(xx-cx)<r)&(yy<y1)
def fin(c,h): return c*(rel(h,.32)*oc(h,7)*1.28)[...,None]
def borde(m,g): return (cv2.dilate(m.astype(np.uint8),np.ones((g*2+1,)*2,np.uint8))>0)&~m
def puerta(k):
    c,h=base(k); a=arco(128,60,257,112); b=borde(a,13); c[b]=C(176,140,98)*(.85+.3*rg.random()); h[b]+=5+2*((yy[b]//22+xx[b]//30)%2); c[a]=C(96,58,32)*(.75+.35*ruido(n,n,16,k+7)[a])[:,None]; h[a]-=9; h+=a*(np.abs((xx%19)-9.5)<1.4)*-3; cl=a&(np.hypot((xx%19)-9.5,(yy%34)-17)<2.6); c[cl]=C(190,160,90); h[cl]+=3; c[yy>232]*=.8; return fin(c,h)
def tienda(k):
    c,h=base(k); a=arco(128,34,257,184); b=borde(a,12); c[b]=C(188,150,104); h[b]+=5; c[a]=C(40,26,20)*(1+1.2*np.clip((yy[a]-120)/136,0,1))[:,None]; h[a]-=10; es=a&(np.abs((yy%46)-40)<4)&(yy>100); c[es]=C(120,78,44); h[es]+=6
    for i in range(9):
        for y in(124,170,216): x=48+i*20; m=(np.hypot((xx-x)*1.1,yy-y)<9)&a; c[m]=[C(196,92,40),C(214,170,60),C(120,140,60),C(150,50,46),C(60,110,130)][(i*3+y)%5]; h[m]+=np.sqrt(np.clip(81-((xx-x)**2+(yy-y)**2),0,81))[m]*.8
    return fin(c,h)
def ventana(k,w,al,cx=128,cy=96,cel=False,azul=False,zoc=False):
    c,h=base(k)
    for X in cx if isinstance(cx,tuple) else (cx,):
        a=arco(X,cy,cy+al,w); b=borde(a,9); c[b]=C(200,166,120); h[b]+=4; c[a]=C(34,26,24); h[a]-=8
        if cel: g=a&((np.abs(((xx+yy)%16)-8)<2.4)|(np.abs(((xx-yy)%16)-8)<2.4)); c[g]=C(120,74,40); h[g]+=6
        if azul: g=a&(yy>cy+w*.4); c[g]=C(44,112,130)*(.8+.2*((xx[g]//13)%2))[:,None]; h[g]+=5+1.5*((yy[g]//9)%2)
    if zoc: z=yy>196; c[z]=c[z]*C(200,150,120)*1.2; h[z]+=2
    return fin(c,h)
def lisa(k,grieta=True):
    c,h=base(k); 
    if grieta: m=fbm(n,n,128,k+400); la=(m>.60); c[la]=C(176,124,82)*(.8+.3*((yy[la]//11+xx[la]//26)%2))[:,None]; h[la]-=3; h-=la*((yy%11<1.6)|(((xx+(yy//11%2)*13)%26)<1.6))*3
    for i in range(3): X=40+i*88; m=np.hypot(xx-X,yy-26)<6; c[m]=C(110,72,44); h[m]+=4
    return fin(c,h)
def losas(k,col,a,b,j=2.):
    f=(yy//a).astype(int); x=(xx+(f%2)*b/2)%b; d=np.minimum(np.minimum(x,b-x),np.minimum(yy%a,a-yy%a)); t=np.random.default_rng(k).random((n//a+2,n//b+3))[f,((xx+(f%2)*b/2)//b).astype(int)]; h=np.clip(d/j/2,0,1)*5+fbm(n,n,32,k)*5; return fin(C(*col)*(.74+.3*t+.16*fbm(n,n,64,k+3))[...,None]*(.5+.5*np.clip(d/j,0,1))[...,None],h)
def tablas(): f=(xx//32).astype(int); d=np.minimum(xx%32,32-xx%32); return fin(C(134,92,54)*(.7+.3*np.random.default_rng(3).random(9)[f]+.2*cv2.resize(ruido(n,n,8,3)[:32],(n,n)))[...,None],np.clip(d/3,0,1)*5+ruido(n,n,4,9))
def toldo(a,b): 
    m=((xx//32)%2==0)[...,None]; pl=np.sin(xx*.05+3*fbm(n,n,128,77))*4+fbm(n,n,64,78)*6; c=np.where(m,C(*a),C(*b))*(.82+.22*fbm(n,n,128,79))[...,None]; c=np.where(((yy<14)|(yy>242))[...,None],C(222,180,80),c); return fin(c,pl)
bl=losas(5,(206,172,122),64,128,2.6)
A=np.vstack([np.hstack([puerta(1),tienda(2),ventana(3,52,74,cy=80,cel=True,zoc=True),lisa(4)]),np.hstack([ventana(5,50,110,cx=(78,178),cy=74),ventana(6,120,130,cy=60,cel=True),ventana(7,62,100,cx=(78,178),cy=86,azul=True),lisa(8)]),np.hstack([losas(9,(218,188,146),128,128,1.),losas(10,(196,160,112),32,64),tablas(),toldo((36,104,120),(232,214,174))]),np.hstack([bl,losas(6,(206,172,122),64,128,2.6),toldo((176,48,36),(236,216,176)),toldo((206,130,36),(238,222,184))])])
guarda('mo_casa.png',A)
W=1024; Y,X=np.mgrid[0:W,0:W].astype(F); f=(Y//64).astype(int); b=128; x=(X+(f%2)*64+(f*37%50))%b; d=np.minimum(np.minimum(x,b-x),np.minimum(Y%64,64-Y%64))+(ruido(W,W,16,4)-.5)*6; t=np.random.default_rng(8).random((17,12))[f,((X+(f%2)*64)//b).astype(int)]; h=np.clip(d/6,0,1)*8+fbm(W,W,64,51)*9+t*3; r_=np.clip((fbm(W,W,128,52)-.62)*9,0,1); h-=r_*7
guarda('mo_bloques.png',C(222,184,128)*(.72+.26*t+.22*fbm(W,W,256,53))[...,None]*(.5+.5*np.clip(d/5,0,1))[...,None]*(rel(h,.28)*oc(h,8)*1.26)[...,None])
w=512; Y,X=np.mgrid[0:w,0:w].astype(F); q=Y+fbm(w,w,256,61)*70; e=np.sin(q*.0490874)*.5+.5; e2=np.sin(q*.1472622+1)*.5+.5; gr=np.abs(fbm(w,w,128,63)-.5)*2; ve=np.abs(fbm(w,w,64,66)-.5)*2; h=np.clip(e*3-1,0,1)*7+np.clip(e2*3-1,0,1)*4+fbm(w,w,64,62)*30+np.clip(gr*7,0,1)*14+np.clip(ve*8,0,1)*5; guarda('mo_risco.png',np.clip(C(232,184,128)*(.80+.10*e+.05*e2+.24*fbm(w,w,128,64))[...,None]*(rel(h,.26)*oc(h,9)*1.35)[...,None],0,1))
m=np.zeros((w,w),np.uint8)
for i in range(4):
    for j in range(4):
        x,y=64+128*i+(j%2)*64,64+128*j; q=[(x+math.sin(math.pi*k/5)*(34 if k%2==0 else 12),y-math.cos(math.pi*k/5)*(34 if k%2==0 else 12)) for k in range(10)]; [cv2.fillPoly(m,[np.round((np.array(q)-[o,0])*16).astype(np.int32)],255,cv2.LINE_AA,4) for o in(0,512)]
m=m.astype(F)/255*(fbm(w,w,64,70)>.36); h=cv2.GaussianBlur(m,(0,0),1.4)*5+fbm(w,w,64,71)*8; de=np.clip((fbm(w,w,128,72)-.55)*8,0,1)[...,None]; c=C(26,52,106)*(.7+.6*fbm(w,w,128,73))[...,None]; c=c*(1-m[...,None])+C(232,180,72)*m[...,None]; c=c*(1-de)+C(150,118,86)*de; guarda('mo_estrellas.png',c*(rel(h,.3)*oc(h,8)*1.25)[...,None])
w=512; Y,X=np.mgrid[0:w,0:w].astype(F); ri=np.sin((Y+X*.25)*.1227185*2+fbm(w,w,128,91)*11)*.5+.5; h=ri*3.2+fbm(w,w,64,92)*8+ruido(w,w,2,93)*1.2; ta_=lambda q:q/np.maximum(1,q.max(-1,keepdims=True)); guarda('mo_arena.png',ta_((C(250,246,238)*(.84+.18*ruido(w,w,2,94)+.10*fbm(w,w,64,95))[...,None])*(rel(h,.20)*1.46)[...,None]))
