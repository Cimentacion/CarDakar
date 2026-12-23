#!/usr/bin/env python3
"""Texturas del circuito de neón (todas hechas aquí): firme de paneles, casco, fachadas, letreros, cielo y calles."""
import numpy as np, cv2, os
from PIL import Image, ImageDraw, ImageFont, ImageFilter
D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../texturas/')
R=np.random.default_rng(7)
def ruido(n,oct=5,f=4):
    o=np.zeros((n,n),np.float32);a=1
    for k in range(oct):
        g=R.random((f*2**k,f*2**k)).astype(np.float32); g=np.tile(g,(3,3)); q=cv2.resize(g,(3*n,3*n),interpolation=cv2.INTER_CUBIC)[n:2*n,n:2*n]
        o+=q*a;a*=.5
    o-=o.min(); return o/o.max()
def guarda(nom,rgb,a=None):
    x=(np.clip(rgb,0,1)*255).astype(np.uint8)
    if a is not None: x=np.dstack([x,(np.clip(a,0,1)*255).astype(np.uint8)])
    Image.fromarray(x).save(D+nom+'.png'); print(nom,x.shape,os.path.getsize(D+nom+'.png')//1024,'KB')

# ---- firme: 12 × 12 m. RGB = panel, A = luz propia
n=1024; px=n/12
g=np.full((n,n),.5,np.float32); em=np.zeros((n,n),np.float32); tono=np.zeros((n,n),np.float32)
filas=[0,2.0,5.0,6.0,8.0,11.0,12]
for j in range(len(filas)-1):
    y0,y1=filas[j],filas[j+1]; des=[0,1.5,0,3,1.5,0][j]; anc=[3,3,6,3,4,2][j]
    x=-6+des
    while x<12:
        t=R.uniform(-.05,.05)
        a,b=int((x)*px),int((x+anc)*px); c,d=int(y0*px),int(y1*px)
        for q in (-n,0,n):
            aa,bb=max(0,a+q),min(n,b+q)
            if bb<=aa: continue
            tono[c:d,aa:bb]=t
            cv2.rectangle(g,(a+q+3,c+3),(b+q-4,d-4),.58,2)      # canto que brilla
            cv2.line(g,(a+q,c),(a+q,d),.16,4); cv2.line(g,(a+q,c),(b+q,c),.16,4)
        x+=anc
# rejilla de rombos en algunos paneles
yy,xx=np.mgrid[0:n,0:n].astype(np.float32)
rb=((np.abs(((xx+yy)/16)%2-1)<.22)|(np.abs(((xx-yy)/16)%2-1)<.22)).astype(np.float32)
for (x0,y0,x1,y1) in [(1.7,2.2,4.3,4.8),(7.7,2.2,10.3,4.8),(.2,8.2,2.8,10.8),(6.2,8.2,8.8,10.8)]:
    a,b,c,d=[int(v*px) for v in (x0,x1,y0,y1)]
    g[c:d,a:b]=g[c:d,a:b]*.8+rb[c:d,a:b]*.12
g+=tono+(ruido(n,6)-.5)*.09
ray=cv2.GaussianBlur(R.random((n,n)).astype(np.float32),(0,0),sigmaX=.6,sigmaY=22); g+=(ray-ray.mean())*1.3      # roces a lo largo
for _ in range(90):
    x,y=R.integers(0,n,2); l=int(R.uniform(30,190)); cv2.line(g,(int(x),int(y)),(int(x+R.integers(-3,4)),int(y+l)),float(R.uniform(.62,.8)),1)
for x in np.arange(.35,12,1.0):          # tornillos
    for y in (2.2,5.2,8.2,11.2):
        cv2.circle(g,(int(x*px),int(y*px)),3,.72,-1); cv2.circle(g,(int(x*px)+1,int(y*px)+1),3,.3,1)
# luces empotradas
for x in (3.0,9.0):
    cv2.rectangle(em,(int((x-.06)*px),int(.6*px)),(int((x+.06)*px),int(1.5*px)),1,-1)
cv2.rectangle(em,(0,int(5.42*px)),(n,int(5.56*px)),.55,-1)
em=np.maximum(em,cv2.GaussianBlur(em,(0,0),9)*.8)
rgb=np.dstack([g*.92,g*.94,g*1.12])
guarda('neon_firme',rgb*.9,em)

# ---- casco: 8 × 8 m de maquinaria
n=512; g=np.full((n,n),.42,np.float32); em=np.zeros((n,n),np.float32)
def caja(x0,y0,w,h,v):
    for ox in(-n,0,n):
        for oy in(-n,0,n):
            cv2.rectangle(g,(x0+ox,y0+oy),(x0+w+ox,y0+h+oy),v,-1); cv2.rectangle(g,(x0+ox,y0+oy),(x0+w+ox,y0+h+oy),v*.45,2); cv2.line(g,(x0+2+ox,y0+2+oy),(x0+w-2+ox,y0+2+oy),v*1.35,1)
for _ in range(46): caja(*[int(v) for v in(R.integers(0,n),R.integers(0,n),R.integers(24,150),R.integers(18,90))],float(R.uniform(.26,.6)))
for _ in range(9):
    y=int(R.integers(0,n)); r=int(R.integers(4,10)); 
    for k in range(-r,r): cv2.line(g,(0,(y+k)%n),(n,(y+k)%n),float(.3+.4*np.sqrt(max(0,1-(k/r)**2))),1)
for _ in range(26):
    x,y=[int(v) for v in R.integers(10,n-30,2)]; w=int(R.integers(4,24)); cv2.rectangle(em,(x,y),(x+w,y+3),1,-1)
em=np.maximum(em,cv2.GaussianBlur(em,(0,0),5)); g+=(ruido(n)-.5)*.12
guarda('neon_casco',np.dstack([g*.95,g*.95,g*1.1]),em)

# ---- fachadas: 64 × 96 m, 32 × 32 ventanas. A = ventanas encendidas
n=1024; g=np.full((n,n,3),0,np.float32); a=np.zeros((n,n),np.float32)
base=np.array([.10,.11,.19]); g[:]=base; g*= (.85+.3*ruido(n)[...,None])
pal=np.array([[1,.86,.6],[1,.78,.5],[.65,.9,1],[.55,.8,1],[1,.6,.85],[.9,.95,1],[1,.9,.75]])
c=n//32
bloq=R.random((8,8))
for j in range(32):
    enc=R.random()
    for i in range(32):
        x,y=i*c,j*c
        tira= (j%8==7)
        if tira: cv2.rectangle(g,(x,y+6),(x+c,y+c-6),(.05,.055,.1),-1); continue
        p=bloq[j//4,i//4]; lit=R.random()<(.12+.55*p*p)
        cv2.rectangle(g,(x+5,y+6),(x+c-6,y+c-8),(.03,.045,.09),-1)
        if lit:
            col=pal[R.integers(0,len(pal))] if R.random()<.35 else pal[int(p*6.9)]
            k=R.uniform(.45,1.0); h=c-14 if R.random()<.8 else (c-14)//2
            cv2.rectangle(g,(x+5,y+6),(x+c-6,y+6+h),tuple(float(v)*k for v in col),-1); a[y+6:y+6+h+1,x+5:x+c-5]=k
        if i%8==0: g[y:y+c,x:x+3]*=1.9
for k in range(0,32,4): g[k*c:k*c+2]*=1.8
# halo del color de cada ventana (sin esto, al filtrar, la esquina se comía)
wa=cv2.GaussianBlur(a,(0,0),5)+1e-4; wc=np.dstack([cv2.GaussianBlur(g[...,i]*(a>0),(0,0),5) for i in range(3)])/cv2.GaussianBlur((a>0).astype(np.float32),(0,0),5).clip(.004)[...,None]
h=np.clip((wa-.18)*.5,0,1)*(a==0); g=np.where((a>0)[...,None],g,g*(1-np.clip(h*6,0,1))[...,None]+wc*np.clip(h*6,0,1)[...,None]); a=np.maximum(a,h*.55)
guarda('neon_fachada',g,a)

# ---- calles vistas desde arriba: 400 × 400 m
n=512; e=np.zeros((n,n,3),np.float32)
for k in range(0,n,64):
    an=5 if k%128 else 9
    for q in range(-an,an+1):
        v=np.exp(-(q/ (an*.45))**2)
        e[(k+q)%n,:]+=v*np.array([1,.55,.22])*.8; e[:,(k+q)%n]+=v*np.array([.35,.6,1])*.7
for _ in range(1500):
    x,y=R.integers(0,n,2); e[y,x]+=np.array(pal[R.integers(0,7)])*R.uniform(.3,1.2)
e+=cv2.GaussianBlur(e,(0,0),7)*1.6
guarda('neon_calles',np.clip(e*.55+.015,0,1))

# ---- letreros: 4 × 4 casillas de 256 (marcas de mentira, las del juego)
F='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
def fuente(t): return ImageFont.truetype(F,t)
S=1024; L=Image.new('RGB',(S,S),(6,6,16)); d=ImageDraw.Draw(L)
tx=[('TUERCA','COLA',(255,60,160),(90,240,255)),('ACEITES','PACO',(255,220,60),(255,90,40)),('RUEDAS','EL CLAVO',(90,240,255),(255,255,255)),('DESGUACES','MANOLO',(255,140,40),(255,240,120)),
    ('CIUDAD','VOLTIO',(180,110,255),(90,240,255)),('POLVO Y','CHATARRA',(255,190,60),(255,90,60)),('GAZPACHO','GALÁCTICO',(255,70,70),(150,255,120)),('BOCATA','ORBITAL',(255,230,120),(255,90,170)),
    ('MOTEL','LUNA',(120,170,255),(255,120,220)),('CHURROS','24 H',(255,170,70),(255,250,220)),('HOY','CARRERA',(80,255,170),(255,255,255)),('TALLER','NEÓN',(255,60,160),(255,220,80))]
for i,(p,q,c1,c2) in enumerate(tx):
    x0,y0=(i%4)*256,(i//4)*256
    fondo=tuple(int(v*.13) for v in c1); d.rectangle([x0+6,y0+6,x0+249,y0+249],fill=fondo,outline=c1,width=6); d.rectangle([x0+16,y0+16,x0+239,y0+239],outline=tuple(int(v*.45) for v in c2),width=2)
    for t,y,c in((p,96,c1),(q,166,c2)):
        z=64
        while d.textlength(t,font=fuente(z))>206: z-=2
        d.text((x0+128,y0+y),t,font=fuente(z),fill=c,anchor='mm')
# fila de abajo: flechas », meta a cuadros, público, trama
x0,y0=0,768
for k in range(2):
    o=k*118+22; d.polygon([(x0+o,y0+30),(x0+o+44,y0+30),(x0+o+104,y0+128),(x0+o+44,y0+226),(x0+o,y0+226),(x0+o+60,y0+128)],fill=(255,255,255))
for j in range(8):
    for i in range(8): d.rectangle([256+i*32,768+j*32,256+i*32+31,768+j*32+31],fill=(245,245,255) if (i+j)%2 else (14,14,26))
for _ in range(900):
    x=512+R.integers(4,250); y=768+R.integers(4,250); c=tuple(int(v) for v in R.integers(60,255,3)); d.ellipse([x-5,y-5,x+5,y+5],fill=tuple(v//2 for v in c)); d.ellipse([x-3,y-10,x+3,y-4],fill=(230,180,150))
for j in range(16):
    for i in range(16): d.rectangle([768+i*16+2,768+j*16+2,768+i*16+13,768+j*16+13],outline=(255,255,255))
b=L.filter(ImageFilter.GaussianBlur(7)); L=np.asarray(L).astype(np.float32)/255; B=np.asarray(b).astype(np.float32)/255
m=np.ones((S,S,1),np.float32); m[768:]=0
guarda('neon_letreros',np.clip(L+B*.55*m,0,1))

# ---- cielo en 360°: 2048 × 1024 (mitad de arriba y un poco por debajo del horizonte)
W,H=2048,768; v=np.linspace(1,-.35,H)[:,None]; u=np.linspace(0,1,W,endpoint=False)[None]
alt=np.repeat(v,W,1); ang=np.repeat(u,H,0)*2*np.pi
def mez(a,b,k): return a*(1-k[...,None])+b*k[...,None]
c0=np.array([.012,.012,.055]);c1=np.array([.07,.035,.20]);c2=np.array([.33,.09,.42]);c3=np.array([.98,.36,.46]);c4=np.array([1.0,.62,.42])
s=lambda a,b,x:np.clip((x-a)/(b-a),0,1)**2*(3-2*np.clip((x-a)/(b-a),0,1))
im=mez(np.broadcast_to(c0,(H,W,3)),c1,1-s(.35,.95,alt)); im=mez(im,c2,1-s(.12,.55,alt)); lado=.5+.5*np.cos(ang-2.2)
im=mez(im,c3,(1-s(.0,.26,alt))*(.35+.65*lado)); im=mez(im,c4,(1-s(-.02,.10,alt))*(.25+.75*lado)**1.5)
# nebulosa
def fbm(esc):
    o=np.zeros((H,W),np.float32);a=1
    for k in range(6):
        gg=R.random((3*2**k*esc[1],4*2**k*esc[0])).astype(np.float32); gg=np.hstack([gg,gg[:,:2]]); q=cv2.resize(gg,(int(W*(1+2/(4*2**k*esc[0]))),H),interpolation=cv2.INTER_CUBIC)[:,:W]; o+=q*a;a*=.55
    # sin costura: junto al borde manda la misma nube corrida media vuelta
    w=np.abs(np.linspace(-1,1,W))**5; o=o*(1-w)+np.roll(o,W//2,1)*w
    o-=o.min();return o/o.max()
nb=fbm((1,1)); nb2=fbm((1,1)); band=np.exp(-((alt-.52-.22*np.sin(ang*1+.8))/.16)**2)
im+=(s(.5,.95,nb)*band)[...,None]*np.array([.30,.16,.62])*.9+(s(.55,.95,nb2)*band)[...,None]*np.array([.10,.40,.62])*.7
# nubes tendidas del horizonte
nu=fbm((1,6)); k=s(.5,.8,nu)*np.exp(-((alt-.13)/.09)**2); im=mez(im,np.array([.30,.10,.34]),k*.75)
# estrellas
est=np.zeros((H,W,3),np.float32)
for _ in range(2600):
    y=int(R.random()**1.2*H*.62);x=int(R.integers(0,W)); est[y,x]+=np.array([.8,.88,1])*R.random()**4*1.7
for _ in range(60):
    y=int(R.random()*H*.5);x=int(R.integers(4,W-4)); cv2.circle(est,(x,y),1,(1,1,1),-1)
im+=(est+cv2.GaussianBlur(est,(0,0),1.6)*1.5)*(s(.1,.5,alt))[...,None]
# planeta con anillo
def planeta(cx,cy,r,ca,cb,anillo):
    esc=1.0; yy,xx=np.mgrid[0:H,0:W].astype(np.float32); dx=(xx-cx); dy=(yy-cy); dx=(dx+W/2)%W-W/2; rr=np.sqrt(dx*dx+dy*dy)/r; m=np.clip((1-rr)*r/1.5,0,1)
    z=np.sqrt(np.clip(1-rr*rr,0,1)); l=np.clip((-dx/r*.72+dy/r*-.1*-1+z*.35),0,1); fr=np.sin((dy+dx*.32)/r*9+3*nb2)*.5+.5; col=mez(np.broadcast_to(np.array(ca),(H,W,3)),np.array(cb),fr*.8); at=(1-z)**3
    p=col*(l[...,None]*1.15+.03)+at[...,None]*np.array([.5,.3,.7])*l[...,None]*1.2
    global im; 
    if anillo:
        q=np.stack([dx*.95+dy*.31,-dx*.31+dy*.95]); q[1]*=4.6; e=np.sqrt(q[0]**2+q[1]**2)/r; an=((e>1.35)&(e<2.15)).astype(np.float32)*(.45+.4*np.sin(e*46)*np.sin(e*17)); an=cv2.GaussianBlur(an,(0,0),.8); det=(q[1]<0)
        im=im+ (an*det*(1-m))[...,None]*np.array([1,.72,.62])*.62
    im=im*(1-m[...,None])+p*m[...,None]+im*m[...,None]*.12
    if anillo: im=im+(an*(~det))[...,None]*np.array([1,.76,.66])*.66
    im+= (np.exp(-np.clip(rr-1,0,9)*3.4)*(1-m))[...,None]*np.array(cb)*.13
planeta(640,300,118,(.95,.52,.40),(.55,.24,.52),True); planeta(1500,170,34,(.62,.80,.95),(.35,.45,.75),False)
# ciudad a lo lejos: tres filas de siluetas con luces
hz=int(np.argmin(np.abs(v[:,0]-0.0)))
for fila,(hm,osc,den,des) in enumerate([(74,.55,1.0,14),(56,.36,1.0,4),(40,.20,1.2,-6)]):
    x=0
    while x<W:
        w=int(R.integers(9,34)); h=int(hm*(.25+R.random()**2.2)); cor=.6+.8*(.5+.5*np.sin(x/W*2*np.pi*3+fila*2)); h=int(h*cor); y1=hz+des*0; y0=y1-h
        base=np.array([.42,.16,.42])*osc+np.array([.05,.03,.12])*(1-osc); im[y0:hz+60,x:min(W,x+w)]=base*(1+.0*x)
        if R.random()<.3: im[y0-int(h*.35):y0,x+w//2:x+w//2+1]=base*1.5; im[max(0,y0-int(h*.35)),min(W-1,x+w//2)]=[1,.3,.3]
        nl=int(w*h/22*den)
        for _ in range(nl):
            a=int(R.integers(x+1,max(x+2,min(W,x+w)-1)));b=int(R.integers(y0+1,hz+1)); im[b,min(W-1,a)]=np.array(pal[R.integers(0,7)])*R.uniform(.35,1.0)
        x+=w+int(R.integers(-3,6))
bajo=s(0,-.12,alt); im=mez(im,np.array([.42,.15,.44]),np.clip(bajo,0,1)*.92)
im+=(np.exp(-((alt+.015)/.05)**2))[...,None]*np.array([.75,.28,.52])*.35
x=np.clip(im,0,1); Image.fromarray((x*255).astype(np.uint8)).save(D+'neon_cielo.jpg',quality=93); print('cielo',os.path.getsize(D+'neon_cielo.jpg')//1024,'KB')
