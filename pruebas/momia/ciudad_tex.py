#!/usr/bin/env python3
"""Texturas de la macrociudad (diseño propio): cuatro fachadas que se repiten, azulejo y escamas de cúpula"""
import os,sys; sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'../tumba')); sys.path=[p for p in sys.path if not p.rstrip('/').endswith('momia')]
import numpy as np, cv2, math
from texturas import C,rel,oc,fbm,ruido,guarda
F=np.float32; W=512; Y,X=np.mgrid[0:W,0:W].astype(F)
def ap(x,y0,y1,w,cx):          # vano de arco apuntado
    r=w*.62; u=np.abs(x-cx); c=w/2; t=np.clip((Y-y0)/(w*.8),0,1); an=c*np.sin(np.sqrt(t)*math.pi/2); return (u<an)&(Y>=y0)&(Y<y1)
gor=lambda m,g:cv2.dilate(m.astype(np.uint8),cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(2*g+1,2*g+1)))>0
def fachada(nom,muro,borde,vid,k,modo):          # 512 px = 9,4 m: tres pisos con cuatro ejes, cada hueco distinto
    r=np.random.default_rng(k); c=C(*muro)*(.84+.18*fbm(W,W,128,k)+.12*fbm(W,W,64,k+1)+.05*ruido(W,W,4,k+2))[...,None]; h=fbm(W,W,32,k+3)*5
    if modo in(2,3): a,b=(16,46) if modo==2 else (9,24); f=(Y//a).astype(int); x=(X+(f%2)*b/2)%b; d=np.minimum(np.minimum(x,b-x),np.minimum(Y%a,a-Y%a)); c=c*(.62+.38*np.clip(d/2,0,1))[...,None]*(.86+.24*np.random.default_rng(1).random((60,60))[f,((X+(f%2)*b/2)//b).astype(int)%(W//b)])[...,None]*(np.where((f%2==0)[...,None],1.,C(222,176,146)*1.0) if modo==2 else 1.); h=h+np.clip(d/2,0,1)*3
    if modo==1: m=np.clip((fbm(W,W,128,k+30)-.69)*16,0,1)[...,None]; f=(Y//10).astype(int); x=(X+(f%2)*13)%26; d=np.minimum(x,Y%10); c=c*(1-m)+C(176,112,72)*(.55+.45*np.clip(d/2,0,1))[...,None]*m; h=h-m[...,0]*6
    for i,(a,b) in enumerate([(14,150),(186,322),(358,494)]):
        ej_=r.permutation(4)
        for j in range(4):
            cx=64+128*j; t=[0,1,2,0,3,1][r.integers(6)] if not(ej_[j]==0 and i!=2) else 4; w=[40,30,0,0,0][t]
            def hueco(cx,w,y0,y1,celosia,luz_=.0):
                nonlocal_=0; m=ap(X,y0,y1,w,cx); g=gor(m,4)&~m; g2=gor(m,9)&~gor(m,6); d_=np.clip((Y-y0)/(y1-y0),0,1)[...,None]; cel=(((X+Y)%9<2.6)|((X-Y)%9<2.6)); v=C(*vid)*(.20+.50*d_)*(1-luz_)+C(255,176,88)*(.55+.45*d_)*luz_; v=np.where((cel if celosia else (np.abs(X-cx)<1.4)|(np.abs(Y-(y0*.4+y1*.6))<1.4))[...,None],C(104,62,34),v); return m,g,g2,v
            if t in(0,1,2):
                L_=[(cx,w,a+26,b-12)] if t==0 else [(cx-19,30,a+34,b-12),(cx+19,30,a+34,b-12)] if t==1 else [(cx-30,22,a+40,b-14),(cx,24,a+26,b-14),(cx+30,22,a+40,b-14)]; al=np.zeros((W,W),bool)
                fr=(np.abs(X-cx)<52)&(Y>a+8)&(Y<b-4); br=fr&~((np.abs(X-cx)<48)&(Y>a+12)&(Y<b-8)); c=np.where(br[...,None],C(*borde)*.92,c); h=h+br*4
                for q in L_: m,g,g2,v=hueco(*q,r.random()<.5,1. if r.random()<.22 else 0.); c=np.where(m[...,None],v,c); c=np.where((g|g2)[...,None],C(*borde),c); h=np.where(m,h-9,h)+g*5+g2*3
                re=(np.abs(X-cx)<50)&(Y>=b-11)&(Y<b-5); c=np.where(re[...,None],C(*borde),c); h+=re*6; so=(np.abs(X-cx)<50)&(Y>=b-5)&(Y<b+3); c=np.where(so[...,None],c*.6,c)
            elif t==4:          # mirador de celosía con su tejadillo
                m=(np.abs(X-cx)<42)&(Y>a+16)&(Y<b-8); cel=(((X+Y)%8<2.2)|((X-Y)%8<2.2)); c=np.where(m[...,None],C(150,92,48)*(.42+.62*cel)[...,None],c); fr=m&((np.abs(np.abs(X-cx)-40)<2.5)|(np.abs(np.abs(X-cx)-14)<2.2)|(np.abs(Y-b+11)<3)|(np.abs(Y-(a+b)/2)<2.4)); c=np.where(fr[...,None],C(186,122,66),c); h=np.where(m,16+cel*3+fr*5,h); lu=ap(X,a+30,(a+b)/2-4,18,cx-27)|ap(X,a+30,(a+b)/2-4,18,cx)|ap(X,a+30,(a+b)/2-4,18,cx+27); c=np.where((lu&~cel)[...,None],C(255,182,92),c); te=(np.abs(X-cx)<48-(a+16-Y)*.6)&(Y>a+2)&(Y<=a+16); c=np.where(te[...,None],C(46,112,116)*(.7+.4*((X%8)<4))[...,None],c); h=np.where(te,20,h); so=(np.abs(X-cx)<44)&(Y>=b-8)&(Y<b+12); c=np.where(so[...,None],c*.5,c)
        q=b+17; z=np.abs(Y-q)<8; ro=((np.abs((X%32)-16)+np.abs(Y-q))<7); c=np.where(z[...,None],np.where(ro[...,None],C(*vid)*1.3,C(*borde)*.96),c); h=h+z*6-(z&ro)*3; so=(Y>q+8)&(Y<q+14); c=np.where(so[...,None],c*.72,c)
    d=np.clip((fbm(W,W,64,k+20)-.70)*7,0,1)[...,None]; c=c*(1-d)+C(150,112,76)*d*(.8+.3*ruido(W,W,8,k+21))[...,None]
    guarda(nom,np.clip(c*(rel(h,.28)*oc(h,8)*1.34)[...,None],0,1))
fachada('mo_fa0.png',(214,168,118),(250,236,206),(52,92,108),11,0); fachada('mo_fa1.png',(250,232,200),(216,176,122),(44,88,112),33,1); fachada('mo_fa2.png',(236,206,160),(246,230,196),(64,72,72),52,2); fachada('mo_fa3.png',(196,126,84),(246,228,194),(40,100,108),74,3)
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
# paredes sin huecos pintados (los llevan las piezas): enlucido desconchado, sillería a dos colores y ladrillo con cintas de yeso
W2=1024; YY,XX=np.mgrid[0:W2,0:W2].astype(F)
def pared(nom,c,h): guarda(nom,np.clip(c*(rel(h,.24)*oc(h,9)*1.28)[...,None],0,1))
f2=lambda k,s:fbm(W2,W2,k,s)
def ladri(a,b,s): f=(YY//a).astype(int); x=(XX+(f%2)*b/2)%b; d=np.minimum(np.minimum(x,b-x),np.minimum(YY%a,a-YY%a)); t=np.random.default_rng(s).random((W2//a+2,W2//b+2))[f,(((XX+(f%2)*b/2)//b).astype(int))%(W2//b)]; return d,t
c=C(238,206,158)*(.80+.20*f2(256,1)+.12*f2(64,2)+.05*ruido(W2,W2,4,3))[...,None]; h=f2(128,4)*9+f2(32,5)*3; d,t=ladri(16,40,6); m=np.clip((f2(256,7)*.7+f2(64,8)*.3-.655)*22,0,1); c=c*(1-m[...,None])+C(200,138,92)*(.66+.42*t)[...,None]*(.55+.45*np.clip(d/3,0,1))[...,None]*m[...,None]; h=h-m*9+m*np.clip(d/3,0,1)*4; g=np.abs(f2(256,9)-.5)*2; k=np.clip(1-g*34,0,1)*(f2(256,10)>.5); c*=(1-.45*k)[...,None]; h-=k*4; ch=np.clip((cv2.blur(np.tile(np.random.default_rng(4).random((8,W2)).astype(F),(128,1)),(5,1))-.62)*3,0,1)*np.clip(1-((YY%512)/400),0,1); c*=(1-.28*ch)[...,None]; pared('mo_pared0.png',c,h)
d,t=ladri(32,86,16); f=(YY//32).astype(int); c=np.where((f%2==0)[...,None],C(240,214,170),C(206,132,92))*(.78+.26*t+.14*f2(128,17))[...,None]*(.60+.40*np.clip(d/3.5,0,1))[...,None]; h=np.clip(d/4,0,1)*6+f2(32,18)*5; q=np.clip((f2(256,19)-.62)*9,0,1)[...,None]; c=c*(1-q*.5)+C(196,160,116)*q*.5; pared('mo_pared1.png',c,h)
d,t=ladri(14,38,26); c=C(196,120,78)*(.70+.40*t+.14*f2(128,27))[...,None]*(.58+.42*np.clip(d/2.6,0,1))[...,None]; h=np.clip(d/3,0,1)*4+f2(64,28)*4; z=YY%256
for a,b in((14,20),(76,82)): m=(z>a)&(z<b); c[m]=C(250,236,206); h[m]+=6
e=np.abs((XX%64)-32)+np.abs(z-48)*1.1; m=(np.abs(e-25)<4)|(e<9); m&=(z>20)&(z<76); c[m]=C(250,236,206); h[m]+=6; m=(z>150)&(z<236)&((np.abs(((XX+z)%85)-42)<3.4)|(np.abs(((XX-z)%85)-42)<3.4)); c[m]=C(232,206,164); h[m]+=4; pared('mo_pared2.png',c,h)
# arena que vuela
a=np.clip(cv2.GaussianBlur(np.random.default_rng(13).random((W,W)).astype(F),(0,0),5)*14-6.6,0,1); a=cv2.blur(np.tile(a,(1,3)),(151,1))[:,W:2*W]; a=np.clip((a-a.min())/(a.max()-a.min())*1.5-.3,0,1)*np.sin(Y/W*math.pi)**1.4; im=np.dstack([np.full_like(a,.56),np.full_like(a,.76),np.full_like(a,1.),a]); cv2.imwrite(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../texturas/mo_soplo.png'),(im*255).astype(np.uint8))

# arenisca lisa para fachadas talladas, columnas de roca y huesos
v=fbm(W,W,128,51); c=C(250,226,190)*(.80+.16*v+.10*fbm(W,W,32,52)+.05*ruido(W,W,3,53))[...,None]*(1-.10*np.clip(np.sin(Y*.0368*2+v*7)*3-1.6,0,1))[...,None]; h=fbm(W,W,32,54)*6+fbm(W,W,64,55)*7+np.clip(np.abs(fbm(W,W,128,56)-.5)*26,0,1)*5; guarda('mo_piedra.png',np.clip(c*(rel(h,.24)*oc(h,8)*1.26)[...,None],0,1))
