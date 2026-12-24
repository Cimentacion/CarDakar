#!/usr/bin/env python3
"""Texturas de la tumba (diseño propio): friso de relieves, losas del suelo, artesones del techo y arena que cae. La luz va ya dentro."""
import numpy as np, cv2, os, math
RAIZ=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../texturas/'); F=np.float32; rg=np.random.default_rng(7)
def ruido(w,h,cel,s=0):
    """ruido que se repite por los bordes"""
    r=np.random.default_rng(s+cel*31); g=r.random((max(1,h//cel),max(1,w//cel))).astype(F); g=np.pad(g,2,mode='wrap'); k=cel; b=cv2.resize(g,((g.shape[1])*k,(g.shape[0])*k),interpolation=cv2.INTER_CUBIC); return cv2.resize(b[2*k:-2*k,2*k:-2*k],(w,h))
def fbm(w,h,c0,s=0,o=5): return sum(ruido(w,h,max(2,c0>>i),s+i)*.5**(i+1) for i in range(o))/(1-.5**o)
def rel(H,f=1.,k=(-.5,-.75)):
    """luz de relieve: antorchas de arriba a la izquierda"""
    gx=np.roll(H,-1,1)-np.roll(H,1,1); gy=np.roll(H,-1,0)-np.roll(H,1,0); n=1/np.sqrt(1+(gx*f)**2+(gy*f)**2); return np.clip((.62*n+(-(gx*k[0]+gy*k[1])*-1)*f*n*-.62),0.05,1.6)
def oc(H,r=9): return np.clip(1-(cv2.blur(np.pad(H,r,mode='wrap'),(2*r+1,2*r+1))[r:-r,r:-r]-H)*.16,.45,1.12)
def guarda(n,c): cv2.imwrite(RAIZ+n,np.clip(c[...,::-1]*255,0,255).astype(np.uint8)); print(n,c.shape)
C=lambda *a:np.array(a,F)/255

# ---------------------------------------------------------------- friso: 2048 x 1024 = 40 x 20 m
W,H_=2048,1024; S=4          # con cuatro bits de coma para que las curvas salgan finas
masc=np.zeros((H_,W),np.uint8); tin=np.zeros((H_,W,3),F); tk=np.zeros((H_,W),F)
OC,TE,RO,AZ,HU,NE=C(214,160,60),C(44,128,120),C(170,56,38),C(40,78,140),C(226,206,166),C(48,36,30)
def pon(dib,col,alt=1.,k=.8):
    m=np.zeros((H_,W*3),np.uint8); dib(m); m=np.maximum(np.maximum(m[:,:W],m[:,W:2*W]),m[:,2*W:]); a=m.astype(F)/255
    global masc,tin,tk; masc=np.maximum(masc,(m*alt).astype(np.uint8)); tin=tin*(1-a[...,None])+col*a[...,None]; tk=tk*(1-a)+k*a
P=lambda q,ox=0,oy=0:[np.round((np.array(q,float)+[W+ox,oy])*16).astype(np.int32)]
def poli(q,col,ox=0,oy=0,**k): pon(lambda m:cv2.fillPoly(m,P(q,ox,oy),255,cv2.LINE_AA,S),col,**k)
def lin(q,g,col,ox=0,oy=0,cierra=False,**k): pon(lambda m:cv2.polylines(m,P(q,ox,oy),cierra,255,g,cv2.LINE_AA,S),col,**k)
def cir(x,y,r,col,g=-1,**k): pon(lambda m:cv2.circle(m,(int((W+x)*16),int(y*16)),int(r*16),255,g,cv2.LINE_AA,S),col,**k)
def rueda(x,y,r,c1=RO,c2=OC):
    cir(x,y,r,c1); cir(x,y,r*.72,HU); 
    for i in range(6): a=i*math.pi/3; lin([(x,y),(x+math.cos(a)*r*.7,y+math.sin(a)*r*.7)],max(2,int(r*.13)),c1)
    cir(x,y,r*.22,c2)
# 1) arriba: ruedas aladas (cuatro)
for i in range(4):
    x,y=256+512*i,112
    for s in(1,-1):
        for f in range(3):
            for j in range(9-f*2):
                a=s*(40+j*19+0*f); b=y-14+f*20; poli([(x+a,b),(x+a+s*17,b),(x+a+s*17,b+30-j*1.6),(x+a+s*8,b+37-j*1.6),(x+a,b+30-j*1.6)],[TE,OC,RO][f])
    rueda(x,y,42)
for y in(24,196,214,560,578,836,856,1004): lin([(-W,y),(2*W,y)],7 if y in(196,578,836,1004) else 4,OC,alt=.8)
# 2) la procesión: carros de perfil con su piloto-dios (cabezas de animal inventadas), camellos y bidones de ofrenda
def carro(x,y,e,col,cab):
    q=lambda p:[(x+a*e,y+b*e) for a,b in p]
    poli(q([(-95,-8),(-100,-46),(-52,-54),(-30,-92),(22,-92),(44,-54),(96,-46),(104,-10)]),col); poli(q([(-42,-56),(-24,-84),(-4,-84),(-4,-56)]),HU); poli(q([(4,-84),(18,-84),(34,-56),(4,-56)]),HU)
    for a in(-58,62): cir(x+a*e,y-4*e,30*e,NE); rueda(x+a*e,y-4*e,25*e,OC,RO)
    lin(q([(-20,-92),(-20,-118)]),int(7*e),RO); poli(q([(-44,-118),(4,-118),(10,-150),(-6,-172),(-34,-172),(-48,-150)]),HU)      # busto que asoma
    lin(q([(-6,-140),(30,-128),(46,-150)]),int(11*e),RO)
    cir(x+52*e,y-158*e,13*e,OC,int(5*e))
    if cab==0: poli(q([(-38,-172),(-42,-214),(-24,-236),(2,-214),(34,-204),(30,-194),(-4,-186),(-8,-172)]),TE); poli(q([(-42,-214),(-52,-246),(-28,-230)]),TE)
    elif cab==1: poli(q([(-36,-172),(-40,-212),(-16,-228),(6,-218),(26,-198),(6,-194),(-8,-172)]),OC)
    else: poli(q([(-38,-172),(-40,-216),(-8,-226),(10,-206),(8,-188),(-8,-172)]),RO); poli(q([(-40,-210),(-74,-226),(-70,-250),(-58,-228),(-34,-222)]),HU); poli(q([(-8,-222),(22,-244),(30,-222),(22,-232),(0,-212)]),HU)
    cir(x-10*e,y-207*e,3.6*e,NE)
def camello(x,y,e):
    q=lambda p:[(x+a*e,y+b*e) for a,b in p]
    poli(q([(-70,-66),(-56,-104),(-36,-112),(-20,-88),(0,-118),(24,-112),(38,-80),(60,-76),(74,-120),(84,-152),(112,-150),(120,-138),(98,-132),(88,-84),(66,-52),(-60,-46)]),OC)
    for a in(-60,-44,40,54): lin(q([(a,-56),(a+4,-26),(a-2,0)]),int(9*e),OC)
    poli(q([(-34,-110),(18,-114),(22,-74),(-30,-70)]),RO)
def bidon(x,y,e):
    q=lambda p:[(x+a*e,y+b*e) for a,b in p]
    poli(q([(-30,0),(-30,-74),(-16,-90),(30,-90),(30,0)]),RO); lin(q([(-20,-12),(20,-68)]),int(6*e),HU); lin(q([(20,-12),(-20,-68)]),int(6*e),HU); lin(q([(-10,-90),(-10,-102),(20,-102),(20,-90)]),int(6*e),RO)
for i,(k,co,ca) in enumerate([('c',AZ,0),('m',0,0),('c',RO,1),('b',0,0),('c',TE,2),('m',0,0),('c',OC,1),('b',0,0)]):
    x=128+256*i; y=536
    if k=='c': carro(x,y,1.18,co,ca)
    elif k=='m': camello(x,y,1.35)
    else: bidon(x-38,y,1.2); bidon(x+44,y,1.2); bidon(x+3,y-112,1.1)
# 3) columnas de signos
def signo(x,y,k):
    q=lambda p:[(x+a,y+b) for a,b in p]
    if k==0: cir(x,y,19,OC,6); cir(x,y,6,RO)
    elif k==1: lin(q([(-26,8),(-13,-8),(0,8),(13,-8),(26,8)]),7,AZ); lin(q([(-26,22),(-13,6),(0,22),(13,6),(26,22)]),7,AZ)
    elif k==2: poli(q([(-24,0),(0,-15),(24,0),(0,13)]),HU); cir(x,y,8,NE); lin(q([(2,12),(6,27),(18,26)]),5,TE)
    elif k==3: poli(q([(-10,24),(-14,-6),(0,-26),(14,-6),(10,24)]),RO)
    elif k==4: cir(x,y+4,15,TE); 
    elif k==5: poli(q([(-24,18),(-8,-20),(4,2),(12,-10),(26,18)]),OC)
    elif k==6: rueda(x,y,21)
    elif k==7: poli(q([(-20,20),(-20,-12),(-6,-24),(20,-24),(20,20)]),RO); lin(q([(-10,12),(10,-14)]),5,HU)
    elif k==8: lin(q([(-20,-16),(20,-16),(20,16),(-10,16),(-10,-2),(6,-2)]),7,HU)
    if k==4:
        for s in(1,-1):
            for b in(-8,4,16): lin(q([(s*12,b),(s*25,b-5)]),4,TE)
        cir(x,y-14,8,TE)
for i in range(32):
    x=32+64*i; lin([(x-32,586),(x-32,828)],3,OC,alt=.5)
    for j in range(4): signo(x,620+j*58,int(rg.integers(0,9)))
# 4) abajo: greca
for i in range(32): x=64*i; lin([(x+4,990),(x+4,876),(x+52,876),(x+52,956),(x+26,956),(x+26,910)],9,TE if i%2 else RO)
g=cv2.GaussianBlur(np.pad(masc,((0,0),(16,16)),mode='wrap'),(0,0),1.3)[:,16:-16].astype(F)/255
yy,xx=np.mgrid[0:H_,0:W]; fil=yy//128; jx=np.abs(((xx+(fil%2)*128)%256)-128.); jy=np.abs((yy%128)-64.); ju=np.maximum(np.clip((jx-125)/3,0,1),np.clip((jy-61)/3,0,1))
n1=fbm(W,H_,256,3); n2=fbm(W,H_,64,9); gri=np.clip((np.abs(fbm(W,H_,256,21)-.5)<.012)*1.,0,1).astype(F); gri=cv2.GaussianBlur(gri,(0,0),1.)
roto=np.clip((fbm(W,H_,256,40)-.67)*12,0,1)                  # donde se ha caído el enlucido
Hm=g*9*(1-roto)-ju*7-gri*5+n2*9-roto*6
pie=C(178,142,100)*(.72+.5*n1)[...,None]*(.86+.28*ruido(W,H_,8,5))[...,None]; gas=np.clip((n2-.30)*3.2,0,1)
kk=(tk*(1-roto)*(.35+.6*gas)*(g>.3))[...,None]; col=pie*(1-kk)+(tin*(.75+.5*n2[...,None]))*kk; col=col*(1-.45*roto[...,None]*.6)
guarda('tu_muro.png',col*(rel(Hm,.34)*oc(Hm)*1.28)[...,None])

# ---------------------------------------------------------------- suelo: 1024 = 16 m, losas con arena encima
W=H_=1024; yy,xx=np.mgrid[0:H_,0:W].astype(F); f=(yy//128).astype(int); des=rg.integers(0,4,8)[f]*48; an=256
cx=((xx+des)//an).astype(int)%4; jx=an/2-np.abs(((xx+des)%an)-an/2); jy=64-np.abs((yy%128)-64); b=np.minimum(jx,jy)+(ruido(W,H_,16,2)-.5)*7
tono=rg.random((8,4)).astype(F)[f,cx]; ar=np.clip((fbm(W,H_,256,5)-.44)*5,0,1); riz=np.sin((yy+xx*.35)*.16+fbm(W,H_,128,8)*9)*.5+.5
Hs=np.clip(b/6,0,1)*7+fbm(W,H_,32,4)*6+tono*2; Ha=fbm(W,H_,128,12)*10+riz*2.6; hh=Hs*(1-ar)+(Ha+5)*ar
ps=C(168,136,100)*(.72+.42*tono)[...,None]*(.8+.4*fbm(W,H_,64,6))[...,None]; pa=C(206,164,108)*(.86+.24*ruido(W,H_,4,3))[...,None]; ps=ps*(.45+.55*np.clip(b/5,0,1))[...,None]
guarda('tu_suelo.png',(ps*(1-ar[...,None])+pa*ar[...,None])*(rel(hh,.30)*oc(hh,7)*1.25)[...,None])

# ---------------------------------------------------------------- techo: 4 artesones de 512 (azul de noche con estrellas de oro) y abajo a la derecha roca
def arteson(k):
    n=512; yy,xx=np.mgrid[0:n,0:n].astype(F); m=np.minimum(np.minimum(xx,n-xx),np.minimum(yy,n-yy)); c=np.broadcast_to(C(24,50,104),(n,n,3)).copy()*(.7+.7*fbm(n,n,128,60+k))[...,None]; h=np.zeros((n,n),F)
    M=np.zeros((n,n),np.uint8)
    def est(x,y,r,p=5):
        q=[(x+math.sin(math.pi*i/p)*(r if i%2==0 else r*.36),y-math.cos(math.pi*i/p)*(r if i%2==0 else r*.36)) for i in range(2*p)]; cv2.fillPoly(M,[np.round(np.array(q)*16).astype(np.int32)],255,cv2.LINE_AA,4)
    if k==0: [est(100+104*i+(j%2)*52,100+104*j,30) for i in range(-1,4) for j in range(4)]
    if k==1: est(256,256,138,8); [est(256+math.cos(a)*165,256+math.sin(a)*165,20) for a in np.arange(8)*math.pi/4+.39]
    if k==2:
        for r in(150,108,66): cv2.circle(M,(256,256),r,255,9,cv2.LINE_AA)
        [est(256+math.cos(a)*129,256+math.sin(a)*129,17) for a in np.arange(12)*math.pi/6]; est(256,256,46)
    mm=M.astype(F)/255*(m>58); c=c*(1-mm[...,None])+C(236,184,72)*mm[...,None]; h+=cv2.GaussianBlur(mm,(0,0),1.5)*7
    fr=(m<58); gre=((((np.where(np.minimum(xx,n-xx)<np.minimum(yy,n-yy),yy,xx))//32)%2)==0); c[fr]=np.where(gre[fr][:,None],C(160,54,38),C(214,164,78)); c[(m<18)]=C(150,118,84); c[np.abs(m-58)<5]=C(226,196,140); h+=np.clip((60-m)/8,0,1)*15-np.clip((12-m)/6,0,1)*10
    des=np.clip((fbm(n,n,128,80+k)-.56)*9,0,1); c=c*(1-des[...,None])+C(142,112,82)*(.7+.6*fbm(n,n,32,90+k))[...,None]*des[...,None]; h-=des*5; h+=fbm(n,n,32,70+k)*6
    return c*(rel(h,.32)*oc(h,8)*1.3)[...,None]
n=512; hr=fbm(n,n,128,33)*60+np.abs(fbm(n,n,64,35)-.5)*50; roca=C(128,96,68)*(.6+.7*fbm(n,n,64,37))[...,None]*(rel(hr,.16)*oc(hr,9)*1.15)[...,None]
guarda('tu_techo.png',np.vstack([np.hstack([arteson(0),arteson(1)]),np.hstack([arteson(2),roca])]))
n=512; hr=fbm(n,n,256,43)*70+np.abs(fbm(n,n,128,45)-.5)*110+fbm(n,n,32,46)*14; guarda('tu_roca.png',C(168,126,86)*(.62+.62*fbm(n,n,128,47))[...,None]*(rel(hr,.15)*oc(hr,9)*1.2)[...,None])
# arena que cae: 256 x 512, con transparencia por los lados
w,h=256,512; yy,xx=np.mgrid[0:h,0:w].astype(F); hil=cv2.resize(np.random.default_rng(3).random((16,64)).astype(F),(w,h),interpolation=cv2.INTER_CUBIC); hil=hil*.6+.4*np.roll(ruido(w,h,8,4),40,0); a=np.clip(1-np.abs(xx/w-.5)*2,0,1)**.7*np.clip(hil*1.5-.18,0,1)
cv2.imwrite(RAIZ+'tu_arena.png',np.dstack([np.full((h,w),120),np.full((h,w),172),np.full((h,w),216),a*255]).astype(np.uint8))
