#!/usr/bin/env python3
"""Texturas de la isla de la gran ola (diseño propio): piedra tiznada, ladrillo, revoco chorreado, tejas, pizarra, adoquín mojado,
páramo, acantilado, tablones, huecos (ventanas y puertas) y rótulos pintados. Poco color, mucho contraste; la luz va dentro."""
import os,sys; sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'../tumba')); sys.path=[p for p in sys.path if not p.rstrip('/').endswith('marea')]
import numpy as np, cv2, math
from texturas import C,rel,oc,fbm,ruido,guarda,RAIZ
from PIL import Image,ImageDraw,ImageFont
F=np.float32; W=1024; Y,X=np.mgrid[0:W,0:W].astype(F); f=lambda k,s,w=W:fbm(w,w,k,s); cl=np.clip; T3=lambda a:a[...,None]
def fin(nom,c,h,k=.26,g=1.30): guarda('ma_'+nom+'.png',cl(c*T3(rel(h,k)*oc(h,9)*g),0,1))
def chorro(s,u=.55,g=7,lon=181):          # churretones que bajan
    a=cl((ruido(W,W,16,s)-u)*g,0,1)*f(256,s+1); return cv2.blur(np.tile(a,(3,1)),(3,lon))[W:2*W]
def hiladas(al,an,s,jit=.35):
    """sillares en hiladas de alto variable: distancia a la junta y azar de cada piedra"""
    r=np.random.default_rng(s); n=round(W/al); hs=r.uniform(1-jit,1+jit,n); hs=np.r_[0,np.cumsum(hs/hs.sum()*W)]; fi=np.clip(np.searchsorted(hs,Y[:,0],'right')-1,0,n-1); d=np.zeros((W,W),F); t=np.zeros((W,W),F)
    for q in range(n):
        m=round(W/an); an_=r.uniform(.55,1.5,m); xs=np.r_[0,np.cumsum(an_/an_.sum()*W)]; o=r.uniform(0,W); x=(X[0]+o)%W; k=np.clip(np.searchsorted(xs,x,'right')-1,0,m-1); dx=np.minimum(x-xs[k],xs[k+1]-x); fil=np.where(fi==q)[0]
        y=Y[fil,0]; dy=np.minimum(y-hs[q],hs[q+1]-y); d[fil]=np.minimum(dx[None],dy[:,None]); t[fil]=r.random(m)[k][None]
    return d,t
def voro(n,s,ay=1.,mu=.5):          # piedra irregular: distancia al borde e índice
    r=np.random.default_rng(s); g=(np.stack(np.meshgrid(np.arange(n),np.arange(n)),-1).reshape(-1,2)+r.uniform(.12,.88,(n*n,2)))/n*W; P=np.concatenate([g+[a*W,b*W] for a in(-1,0,1) for b in(-1,0,1)]); from scipy.spatial import cKDTree
    q=np.stack([X.ravel(),Y.ravel()],1); wob=np.stack([f(64,s+5).ravel()-.5,f(64,s+6).ravel()-.5],1)*W/n*mu; d,i=cKDTree(P).query(q+wob,k=2); return ((d[:,1]-d[:,0])/2).reshape(W,W).astype(F),r.random(n*n)[i[:,0].reshape(W,W)%(n*n)].astype(F)
tizne=lambda c,s,k=.55:c*(1-T3(cl((f(256,s)-.42)*3.2,0,1)*k))
# --- sillería (6 m)
d,t=hiladas(62,150,3); c=C(150,144,132)*T3(.62+.62*t+.22*(f(32,4)-.5)); c=np.where(T3(t>.86),c*C(188,176,158)*1.05,c); c=tizne(c,7,.30); c=c*(1-T3(chorro(11))*1.3); c=c*(.35+.65*T3(cl(d/3.2,0,1))); fin('sillar',c,cl(d/5,0,1)*7+f(24,9)*6+f(64,2)*4)
# --- mampostería (5 m)
d,t=voro(15,21); c=C(140,138,131)*T3(.58+.66*t+.25*(f(24,22)-.5)); c=tizne(c,25,.18); m=cl((f(128,28)-.60)*8,0,1); c=c*(1-T3(m)*.35)+C(74,84,58)*T3(m*.30); c=c*(.22+.78*T3(cl(d/6,0,1))); fin('mampo',c,cl(d/11,0,1)**.6*14+f(32,29)*6,.24,1.36)
# --- ladrillo (4 m)
b,a=46,18.; W2=W; fi=(Y//(W/56)).astype(int); an=W/22; x=(X+(fi%2)*an/2)%W; k=(x//an).astype(int); d=np.minimum(np.minimum(x%an,an-x%an),np.minimum(Y%(W/56),W/56-Y%(W/56))); t=np.random.default_rng(31).random((56,22))[fi%56,k%22]
c=C(122,88,74)*T3(.55+.75*t+.2*(f(32,32)-.5)); c=np.where(T3(t<.12),c*.55,c); c=tizne(c,35,.36); s=cl(chorro(36,.52)*2.2,0,1); c=c*(1-T3(s)*.55); g=cl((f(128,37)-.62)*9,0,1); c=c*(1-T3(g)*.6)+C(160,154,142)*T3(g*.6); c=c*(.42+.58*T3(cl(d/2.2,0,1))); fin('ladri',c,cl(d/3,0,1)*5+f(24,38)*4,.26,1.38)
# --- revoco sucio (8 m): blanco roto, chorreado, con el ladrillo asomando
h=f(64,41)*7+f(24,42)*5; c=C(214,208,194)*T3(.66+.22*f(200,43)+.24*f(40,44)+.08*ruido(W,W,4,44)); c=tizne(c,45,.34); ch=cl((cv2.GaussianBlur(np.tile(chorro(46,.50,8,261),(3,3)),(0,0),9)[W:2*W,W:2*W])*3.2,0,1); c=c*(1-T3(ch)*.42); mo=cl((f(96,451)-.5)*5,0,1); c=c*(1-T3(mo)*.22); m=cl((f(256,47)*.72+f(48,48)*.28-.605)*20,0,1); fi=(Y//11).astype(int); x=(X+(fi%2)*13)%26; dl=np.minimum(np.minimum(x,26-x),np.minimum(Y%11,11-Y%11)); tl=np.random.default_rng(4).random((94,40))[fi%94,(X//26).astype(int)%40]
c=c*(1-T3(m))+C(112,84,72)*T3((.55+.6*tl)*(.35+.65*cl(dl/2,0,1))*m); h=h-m*10+m*cl(dl/2,0,1)*2; fin('yeso',c,h,.16,1.30)
# --- teja curva (4 m) y pizarra (5 m)
n=14; fi=(Y//(W/11)).astype(int); v=(Y%(W/11))/(W/11); t=np.random.default_rng(51).random((11,n))[fi%11,((X+3*np.sin(Y*.01))//(W/n)).astype(int)%n]; u=((X%(W/n))/(W/n)); pf=np.sin(u*math.tau)*.5+.5; h=pf*26+(1-v)*0+v*14; c=C(134,104,90)*T3((.50+.55*t)*(.45+.70*pf)*(.55+.55*v)); c=tizne(c,54,.6); m=cl((f(96,55)-.60)*8,0,1); c=c*(1-T3(m)*.7)+C(86,92,66)*T3(m*.55); c=np.where(T3(v<.07),c*.25,c); fin('teja',c,h,.13,1.5)
fi=(Y//(W/20)).astype(int); an=W/16; x=(X+(fi%2)*an/2+np.random.default_rng(6).random(20)[fi%20]*9)%W; k=(x//an).astype(int); v=(Y%(W/20))/(W/20); t=np.random.default_rng(61).random((20,16))[fi%20,k%16]; dx=np.minimum(x%an,an-x%an); c=C(112,114,120)*T3((.42+.85*t)*(.62+.45*v)); c=tizne(c,64,.45); m=cl((f(128,65)-.62)*8,0,1); c=c*(1-T3(m)*.6)+C(112,112,78)*T3(m*.55); q=(v<.10)|(dx<1.6); c=np.where(T3(q),c*.22,c); c=np.where(T3(t<.035),C(22,20,20),c); fin('pizarra',c,v*12+t*5+f(24,66)*3,.17,1.45)
# --- adoquín mojado (5 m) y losas de acera (5 m)
d,t=voro(23,71); br=cl((f(200,75)-.45)*3,0,1); c=C(122,122,124)*T3((.42+.60*t)*(.18+.82*cl(d/5,0,1))); h=cl(d/9,0,1)**.6*13+f(24,72)*3; r=rel(h,.26); es=cl(r-1.02,0,1)*(.5+1.5*br); c=c*T3(r*oc(h,8)*1.15)+T3(es)*C(210,216,226)*.9; guarda('ma_adoquin.png',cl(c,0,1))
d,t=hiladas(150,240,81,.3); c=C(134,132,128)*T3(.55+.5*t+.22*(f(48,82)-.5)); c=tizne(c,83,.22); ch=cl((f(160,84)-.55)*5,0,1); c=c*(1-T3(ch)*.26); c=c*(.18+.82*T3(cl(d/4,0,1))); h=cl(d/6,0,1)*6+f(48,85)*8; r=rel(h,.24); c=c*T3(r*oc(h,8)*1.22)+T3(cl(r-1.05,0,1)*ch)*.8; guarda('ma_losa.png',cl(c,0,1))
# --- páramo: hierba rala, brezo y barro (7 m); playa de guijarros
b=cv2.GaussianBlur(np.tile(np.random.default_rng(91).random((W,W)).astype(F),(3,3)),(3,17),0)[W:2*W,W:2*W]; b=(b-b.min())/(b.max()-b.min()); m=cl((f(128,92)-.42)*4,0,1); c=C(110,108,90)*T3(1-m)+C(84,76,78)*T3(m); c=c*T3(.30+1.35*b)*T3(.70+.6*f(48,93)); q=cl((f(200,94)-.66)*9,0,1); c=c*(1-T3(q)*.6)+C(66,60,54)*T3(q*.6); fin('hierba',c,b*12+f(64,95)*10,.22,1.35)
# --- acantilado (24 m): estratos y grietas
w=Y+f(256,101)*150; e=(w%73)/73; k=(w//73).astype(int); t=np.random.default_rng(10).random(40)[k%40]; h=np.where(e<.8,e*10,46*(1-e))+f(64,102)*30+f(16,103)*10; h=h-0-cl((f(96,105)-.6)*9,0,1)*22-(np.abs(((X+f(128,115)*260)%341)-170)<4)*cl((f(200,116)-.4)*5,0,1)*20; c=C(112,112,112)*T3(.55+.45*t+.5*(f(48,106)-.4)); c=c*(1-T3(chorro(107,.5,8,241))*.9); m=cl((f(128,108)-.60)*7,0,1); c=c*(1-T3(m)*.5)+C(84,92,62)*T3(m*.42); fin('roca',c,h,.085,1.5)
# --- tablones (4 m)
fi=(X//(W/14)).astype(int); dx=np.minimum(X%(W/14),W/14-X%(W/14)); t=np.random.default_rng(111).random(14)[fi%14]; ve=cv2.blur(np.tile(ruido(W,W,4,112),(3,1)),(1,91))[W:2*W]; c=C(104,92,80)*T3((.45+.75*t)*(.55+.9*ve)); c=np.where(T3(dx<2.4),c*.12,c); tz=(Y%512<5); c=np.where(T3(tz),c*.3,c); c=tizne(c,113,.5); fin('madera',c,cl(dx/4,0,1)*6+ve*12,.22,1.5)
# --- huecos: 4 x 4 celdas de 256. Fila 0: ventanas; 1: más ventanas; 2: puertas; 3: escaparates (dobles)
S=256; A=np.zeros((1024,1024,3),F); yy,xx=np.mgrid[0:S,0:S].astype(F)
def cel(i,j,c): A[j*S:(j+1)*S,i*S:i*S+c.shape[1]]=cl(c,0,1)
def ventana(k,modo,nx=4,ny=6):
    r=np.random.default_rng(k); g=fbm(S,S,64,k); c=C(150,146,134)*T3(.55+.4*g); u=(xx-34)/(S-68); v=(yy-26)/(S-50); d=(u>0)&(u<1)&(v>0)&(v<1); i=np.floor(u*nx).astype(int); j=np.floor(v*ny).astype(int); fx=np.abs(((u*nx)%1)-.5); fy=np.abs(((v*ny)%1)-.5); ba=(fx>.445)|(fy>.452)|(np.abs(v-.5)<.018)|(u<.03)|(u>.97)|(v<.02)|(v>.98)
    t=r.random((ny+1,nx+1))[np.clip(j,0,ny),np.clip(i,0,nx)]; refl=cl(1-v*1.3+.25*(u-.5),0,1); vid=C(150,160,168)*T3(.05+.55*refl**1.6*(.35+.9*t))
    if modo=='rota': vid=np.where(T3(t<.45),C(8,8,9),vid)
    if modo=='luz': vid=C(255,186,98)*T3((.50+.6*t)*(.55+.55*v))
    if modo=='visillo': co=(np.abs(u-.5)>.18+.20*v)&(v<.9); vid=np.where(T3(co),C(176,172,160)*T3(.42+.3*np.abs(np.sin(u*60))),vid)
    if modo=='tapiada': q=np.floor(v*7+u*.9); vid=C(104,92,78)*T3(.35+.65*r.random(12)[np.clip(q,0,11).astype(int)])*T3(np.where(np.abs(((v*7+u*.9)%1)-.5)>.45,.15,1.)); ba=ba&False
    mar=C(196,192,180)*T3(.45+.45*g+.2*r.random()); c=np.where(T3(d),np.where(T3(ba),mar,vid),c); so=(np.abs(xx-S/2)<S/2-24)&(yy>S-26)&(yy<S-12); c=np.where(T3(so),C(170,166,154)*.85,c); c=np.where(T3((np.abs(xx-S/2)<S/2-24)&(yy>=S-12)),c*.30,c); bo=d&((u<.06)|(v<.05)); return np.where(T3(bo),c*.45,c)
for i,m in enumerate(['','rota','luz','visillo']): cel(i,0,ventana(120+i,m))
for i,(m,a,b) in enumerate([('tapiada',4,6),('',3,4),('rota',3,4),('',2,3)]): cel(i,1,ventana(130+i,m,a,b))
def puerta(k,col,modo):
    r=np.random.default_rng(k); g=fbm(S,S,64,k); c=C(140,136,126)*T3(.5+.45*g); u=(xx-54)/(S-108); v=(yy-10)/(S-10); d=(u>0)&(u<1)&(v>0); pa=(np.abs(np.abs(u-.5)-.24)<.17)&(((v>.24)&(v<.54))|((v>.60)&(v<.94))); bo=pa&~((np.abs(np.abs(u-.5)-.24)<.14)&(((v>.265)&(v<.515))|((v>.625)&(v<.915)))); ho=C(*col)*T3(.40+.5*g+.15*ruido(S,S,8,k)); ho=np.where(T3(pa),ho*.72,ho); ho=np.where(T3(bo),ho*.30,ho); mt=(v<.17)&(v>.03); ho=np.where(T3(mt),C(255,190,110)*.85 if modo==1 else C(40,44,48),ho); ho=np.where(T3((np.abs(((u*4)%1)-.5)>.46)&mt),C(*col)*.5,ho); ho=np.where(T3(v>.95),ho*.35,ho)
    if modo==2: q=np.abs((u*.9+v*1.4)%.62-.1)<.055; ho=np.where(T3(q),C(110,98,84)*.7,ho)
    c=np.where(T3(d),ho,c); return np.where(T3(d&((u<.06)|(v<.03))),c*.4,c)
for i,(q,m) in enumerate([((52,66,60),0),((92,44,38),1),((46,54,72),0),((72,64,54),2)]): cel(i,2,puerta(140+i,q,m))
def tienda(k,luz,col):
    g=fbm(512,512,64,k)[:S]; r=np.random.default_rng(k); Yy,Xx=np.mgrid[0:S,0:512].astype(F); c=C(*col)*T3(.45+.5*g); 
    for a,b in((24,200),(312,488)):
        u=(Xx-a)/(b-a); v=(Yy-58)/(150); d=(u>0)&(u<1)&(v>0)&(v<1); i=np.floor(u*6).astype(int); j=np.floor(v*5).astype(int); t=r.random((6,7))[np.clip(j,0,5),np.clip(i,0,6)]; ba=(np.abs(((u*6)%1)-.5)>.45)|(np.abs(((v*5)%1)-.5)>.45); vid=C(255,184,96)*T3((.35+.55*t)*(.5+.5*v)) if luz else C(130,140,146)*T3((.06+.42*t*(1-v))); gen=(((Xx*.13+np.floor(v*5)*3)%1.7<.9)&(((v*5)%1)>.40)); vid=np.where(T3(gen&(t>.3)),vid*.35+C(90,84,74)*.12,vid); c=np.where(T3(d),np.where(T3(ba),C(*col)*1.25,vid),c)
    u=(Xx-216)/80; v=(Yy-52)/204; d=(u>0)&(u<1)&(v>0); c=np.where(T3(d),C(*col)*.42*T3(.6+.6*g),c); c=np.where(T3(d&(v<.5)&(np.abs(u-.5)<.34)&(v>.06)),C(255,180,96)*.5 if luz else C(26,28,30),c); c=np.where(T3((Yy>8)&(Yy<44)),C(*col)*.62,c); c=np.where(T3(np.abs(Yy-47)<3),C(*col)*1.5,c); return np.where(T3(np.abs(Yy-51)<2),c*.25,c)
cel(0,3,tienda(150,False,(74,82,78))); cel(2,3,tienda(151,True,(96,70,60)))
h=np.zeros((1024,1024),F)+cv2.GaussianBlur(A.mean(-1),(0,0),1.)*10; guarda('ma_hueco.png',cl(A*T3(.92+.16*(fbm(1024,1024,32,160)))*T3(.75+.25*rel(h,.5)),0,1))
# --- rótulos (nombres inventados): ocho tablillas de 1024 x 128
B=np.zeros((1024,1024,3),F); L=[('DROWNED BELL',(104,99,90),(40,38,35)),('MARGERY QUAIL.',(104,99,90),(44,42,39)),('DROWNED BELL INN.',(150,146,134),(36,34,32)),('NEWSAGENT.',(140,134,122),(52,48,44)),('E. TREW · DRAPER',(112,106,96),(196,190,172)),('J. TREMAYNE  MARINE STORES',(38,34,32),(186,178,156)),('KIPPERS  ·  COAL  ·  ROPE',(40,42,42),(180,174,156)),('LAST FERRY 6.15',(44,48,52),(186,182,168))]
fu='/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf'
for i,(tx,fo,le) in enumerate(L):
    im=Image.new('L',(1024,128),0); dr=ImageDraw.Draw(im); q=92
    while dr.textlength(tx,ImageFont.truetype(fu,q))>940: q-=2
    dr.text((512,64),tx,255,ImageFont.truetype(fu,q),anchor='mm'); a=np.asarray(im,F)/255; ga=cl((fbm(1024,1024,48,170+i)[:128]-.24)*6,.35,1); c=C(*fo)*(1-T3(a*ga))+C(*le)*T3(a*ga); yy1,xx1=np.mgrid[0:128,0:1024]; m=np.minimum(np.minimum(xx1,1023-xx1),np.minimum(yy1,127-yy1)); c=c if i in(0,1,3) else np.where(T3((m>6)&(m<10)),C(*le)*.7,c); B[i*128:(i+1)*128]=c*T3(.62+.55*fbm(1024,1024,96,180+i)[:128])
guarda('ma_rotulo.png',cl(B,0,1))
# --- espuma: fibras y pompas que se repiten (R = espuma gruesa, G = venillas, B = oleaje para el relieve)
d,t=voro(9,201,1.,3.2); d2,_=voro(25,202,1.,3.0); q1=cl((f(200,207)-.36)*4,0,1); q2=cl((f(90,208)-.38)*4,0,1); fi=cl((ruido(W,W,8,209)*.5+f(24,210)*.6-.45)*2.4,0,1); r=(cl(1-d/40,0,1)**1.3*q1*.75+cl(1-d2/14,0,1)**1.3*q2*.55)*(.5+1.35*fi); g=(cl(1-d2/8,0,1)*.7+cl(1-d/16,0,1)*.4)*q2*(.4+.8*fi); b=f(256,204)*.6+f(64,205)*.4; guarda('ma_espuma.png',np.stack([cl(r*(.55+.9*f(128,206)),0,1),cl(g,0,1),(b-b.min())/(b.max()-b.min())],-1))
