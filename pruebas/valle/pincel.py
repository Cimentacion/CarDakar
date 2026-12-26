"""Pinceladas de gouache para el valle: todo se pinta aquí, con números."""
import numpy as np, cv2, math, random
import cairocffi as cairo
class Lienzo:
    def __init__(s,w,h,fondo=None):
        s.w,s.h=w,h; s.b=bytearray(w*h*4); s.sf=cairo.ImageSurface(cairo.FORMAT_ARGB32,w,h,s.b); s.c=cairo.Context(s.sf)
        if fondo: s.c.set_source_rgb(*[q/255 for q in fondo]); s.c.paint()
    def col(s,c,a=1.): s.c.set_source_rgba(c[0]/255,c[1]/255,c[2]/255,a)
    def pol(s,p,c,a=1.):
        s.col(c,a); s.c.move_to(*p[0]); [s.c.line_to(*q) for q in p[1:]]; s.c.close_path(); s.c.fill()
    def lin(s,p,g,c,a=1.):
        s.col(c,a); s.c.set_line_width(g); s.c.set_line_cap(cairo.LINE_CAP_ROUND); s.c.set_line_join(cairo.LINE_JOIN_ROUND); s.c.move_to(*p[0]); [s.c.line_to(*q) for q in p[1:]]; s.c.stroke()
    def hoja(s,x,y,l,g,an,c,a=1.):
        """pincelada: gota afilada"""
        ca,sa=math.cos(an),math.sin(an); T=lambda u,v:(x+u*ca-v*sa,y+u*sa+v*ca); s.col(c,a); k=s.c
        k.move_to(*T(0,0)); k.curve_to(*T(l*.25,-g),*T(l*.7,-g*.7),*T(l,0)); k.curve_to(*T(l*.6,g*.55),*T(l*.2,g*.8),*T(0,0)); k.fill()
    def rgba(s):
        a=np.frombuffer(bytes(s.b),np.uint8).reshape(s.h,s.w,4).astype(np.float32); al=a[...,3:4]; r=np.where(al>0,a[...,:3]*255/np.maximum(al,1),0)[...,::-1]; return np.dstack([np.clip(r,0,255),al[...,0]]).astype(np.uint8)
def mez(a,b,t): t=max(0,min(1,t)); return tuple(a[i]+(b[i]-a[i])*t for i in range(3))
def tinte(c,r,k=8): d=r.gauss(0,k); return tuple(max(0,min(255,q+d+r.gauss(0,k*.4))) for q in c)
def sangra(im,n=24):
    """extiende el color bajo lo transparente (que no salgan bordes blancos al reducir)"""
    rgb=im[...,:3].astype(np.float32); a=(im[...,3]>40).astype(np.float32); R=rgb*a[...,None]; A=a.copy(); o=rgb.copy(); ok=a>0
    for k in (3,7,15,31,63,127):
        q=cv2.blur(R,(k,k)); w=cv2.blur(A,(k,k)); m=(~ok)&(w>1e-3); o[m]=(q/np.maximum(w,1e-6)[...,None])[m]; ok|=m
    return np.dstack([np.clip(o,0,255).astype(np.uint8),im[...,3]])
# ---------------- abetos
SOL=[(196,214,74),(146,190,62),(92,154,62)]; MED=[(52,120,66),(38,102,70)]; SOM=[(26,78,76),(18,58,66)]; NEG=(8,28,36)
def abeto(w,h,sem,ancho=.42,claro=1.,azul=0.,ralo=.0):
    r=random.Random(sem); L=Lienzo(w,h); cx=w*.5; H=h*.985; top=h*.02
    T=lambda c:mez(c,(40,120,150),azul)
    L.pol([(cx-w*.004,top),(cx+w*.004,top),(cx+w*.022,H),(cx-w*.022,H)],(38,34,38))
    n=int(14+r.random()*4); ramas=[]
    y=top+h*.015; 
    for i in range(n):
        u=i/(n-1); y=top+h*(.02+.90*u**1.12); an=w*ancho*(.06+.94*u**.86)*(1+.16*r.gauss(0,1))
        for sg in (-1,1):
            if r.random()<ralo and u>.25: continue
            a=an*(1+.22*r.gauss(0,1)); ramas.append((y+h*.012*r.gauss(0,1),sg,min(a,w*.485),u))
        ramas.append((y+h*.02,0,an*.5,u))
    capas=[]
    for (y,sg,a,u) in ramas:
        gr=h*(.018+.028*u)*(1+.2*r.gauss(0,1))          # grueso de la rama
        capas.append((y,sg,a,gr,u))
    # de atrás a delante: cada rama es un manojo de pinceladas que cuelgan
    for (y,sg,a,gr,u) in capas:
        caida=.20+.16*u; sube=.10*r.random()
        m=max(6,int(a/w*60)); lado=sg if sg else r.choice((-1,1))
        P=[]
        for k in range(m+1):
            t=k/m; x=cx+(sg*a*t if sg else (t-.5)*2*a); d=abs(x-cx)/max(a,1); yy=y+a*(caida*d-sube*d*d*1.6)+gr*.25*r.gauss(0,1); P.append((x,yy,d,t))
        # masa oscura por debajo
        for (x,yy,d,t) in P:
            g=gr*(1-.62*d)
            for q in range(4): L.hoja(x+r.gauss(0,g*.5),yy+g*r.uniform(.0,.7),g*r.uniform(1.0,1.9),g*r.uniform(.20,.34),math.pi/2+lado*(-.9*d-.2)+r.gauss(0,.35),T(tinte(NEG if q<2 else SOM[1],r,5)))
        # medios
        for (x,yy,d,t) in P:
            g=gr*(1-.6*d); lu=.5-.62*(x-cx)/(w*ancho)+r.gauss(0,.12)          # el sol viene de la izquierda
            for q in range(7):
                c=(MED[0] if lu>.42 else SOM[0]) if q%2 else (MED[1] if lu>.25 else SOM[1]); L.hoja(x+r.gauss(0,g*.55),yy-g*r.uniform(-.35,.45),g*r.uniform(.5,1.05),g*r.uniform(.12,.22),math.pi/2+lado*(-1.05*d-.25)+r.gauss(0,.4),T(tinte(c,r,7)))
        # luces: solo por arriba de cada manojo y del lado del sol
        for (x,yy,d,t) in P:
            g=gr*(1-.55*d); lu=.62-.80*(x-cx)/(w*ancho)+r.gauss(0,.22)
            if lu<.52: 
                if r.random()<.5: L.hoja(x+r.gauss(0,g*.4),yy-g*r.uniform(.2,.6),g*r.uniform(.6,1.1),g*.13,math.pi/2+lado*(-1.1*d-.2)+r.gauss(0,.4),T(tinte((44,122,112),r,8)))
                continue
            for q in range(int(3+lu*8)):
                c=SOL[2] if q<2 else SOL[1] if q<4 else SOL[0]; c=mez(MED[0],c,claro); L.hoja(x+r.gauss(0,g*.5),yy-g*r.uniform(.15,.75),g*r.uniform(.30,.72),g*r.uniform(.09,.17),math.pi/2+lado*(-1.15*d-.2)+r.gauss(0,.45),T(tinte(c,r,9)))
    for q in range(8): L.hoja(cx+r.gauss(0,w*.006),top+h*.03+q*h*.006,h*.03,w*.006,-math.pi/2+r.gauss(0,.35),T(MED[0]))
    return L.rgba()
# ---------------- árboles de copa: cerezo, arce, roble
CEREZO=dict(neg=(120,64,112),som=[(170,98,150),(196,120,166)],med=[(232,150,186),(240,168,198)],sol=[(252,204,220),(255,226,234),(255,242,244)])
ROBLE=dict(neg=(10,40,40),som=[(20,72,66),(26,88,72)],med=[(52,126,58),(72,146,58)],sol=[(126,184,62),(164,206,70),(204,226,96)])
ARCE=dict(neg=(84,20,30),som=[(130,34,44),(158,44,44)],med=[(206,70,44),(224,90,46)],sol=[(244,140,60),(250,176,84),(255,208,120)])
def copa(w,h,sem,P,bolas=26,tronco=(52,34,40),plano=.62,tam=1.,hueco=.0):
    r=random.Random(sem); L=Lienzo(w,h); cx=w*.5; base=h*.985
    B=[]
    for i in range(bolas):
        an=r.uniform(0,2*math.pi); q=math.sqrt(r.random()); B.append((cx+math.cos(an)*q*w*.36,h*.40+math.sin(an)*q*h*.27*plano/.62-abs(math.cos(an))*q*-h*.03,w*(.085+.06*r.random())))
    # tronco y ramas hacia las bolas
    J=(cx+r.gauss(0,w*.02),h*.70); L.pol([(cx-w*.045,base),(J[0]-w*.022,J[1]),(J[0]+w*.022,J[1]),(cx+w*.05,base)],tronco); L.pol([(cx-w*.045,base),(J[0]-w*.022,J[1]),(J[0]-w*.006,J[1]),(cx-w*.015,base)],mez(tronco,(190,150,130),.45))
    for (x,y,g) in B[::2]:
        m=((J[0]+x)/2+r.gauss(0,w*.02),(J[1]+y)/2+h*.03); L.lin([J,m,(x,y)],w*.012,tronco); L.lin([(J[0]-2,J[1]),(m[0]-2,m[1]),(x-2,y)],w*.004,mez(tronco,(190,150,130),.5))
    B.sort(key=lambda q:q[1]+r.gauss(0,h*.05)); B.sort(key=lambda q:-q[2]*0)
    def bola(x,y,g,fase):
        n=int(150*tam)
        for q in range(n):
            a=r.uniform(0,2*math.pi); d=math.sqrt(r.random())*g*(1.0+.25*r.gauss(0,1)*.6); px,py=x+math.cos(a)*d,y+math.sin(a)*d*.82
            lu=-(math.cos(a)*.62+math.sin(a)*.78)*d/g-(x-cx)/(w*.5)*.35-(y-h*.40)/(h*.4)*.35+r.gauss(0,.22); t=g*r.uniform(.10,.20)
            if fase==0: c=P['neg'] if lu<-.1 else P['som'][0]
            elif fase==1:
                if lu<-.45: continue
                c=P['som'][1] if lu<-.05 else P['med'][0] if lu<.35 else P['med'][1]
            else:
                if lu<.22: continue
                c=P['sol'][0] if lu<.55 else P['sol'][1] if lu<.9 else P['sol'][2]; t*=.8
            L.hoja(px,py,t*1.7,t*.75,r.uniform(0,6.28),tinte(c,r,6))
    for (x,y,g) in B: bola(x,y+g*.25,g*1.12,0)
    for (x,y,g) in B: bola(x,y,g,1); bola(x,y,g*.96,2)
    return L.rgba()
def bambu(w,h,sem):
    r=random.Random(sem); L=Lienzo(w,h); C=[]
    for i in range(15):
        x=w*(.06+.88*r.random()); d=r.random(); C.append((d,x))
    for d,x in sorted(C):
        g=w*(.012+.012*d); c=mez((40,92,70),(150,186,84),d); lx=r.gauss(0,w*.05); y=h; k=0; top=h*(.10+.16*r.random())
        X=lambda y:x+lx*((h-y)/h)**2
        while y>top:
            y2=max(top,y-h*(.052+.01*r.random())); L.pol([(X(y)-g,y),(X(y2)-g*.94,y2),(X(y2)+g*.94,y2),(X(y)+g,y)],tinte(c,r,4)); L.pol([(X(y)-g,y),(X(y2)-g*.94,y2),(X(y2)-g*.45,y2),(X(y)-g*.45,y)],mez(c,(232,240,170),.55)); L.pol([(X(y)+g*.3,y),(X(y2)+g*.3,y2),(X(y2)+g*.94,y2),(X(y)+g,y)],mez(c,(20,60,60),.5)); L.lin([(X(y2)-g*1.1,y2),(X(y2)+g*1.1,y2)],g*.32,mez(c,(20,50,50),.6)); y=y2
        for q in range(230):
            u=r.random()**1.5; yy=top-h*.05+u*h*.62; xx=X(yy)+r.gauss(0,w*(.05+.05*(1-u))); lu=r.random()-.5*(xx-x)/(w*.1)*.4; cc=(18,66,62) if lu<.35 else (56,128,62) if lu<.62 else (138,188,70) if lu<.86 else (206,226,110); cc=mez((26,80,76),cc,.45+.55*d); L.hoja(xx,yy,w*r.uniform(.035,.075),w*.007,r.choice((.55,2.6))+r.gauss(0,.35),tinte(cc,r,7))
    return L.rgba()
def pino(w,h,sem):
    """pino rojo japonés, de copas planas y tronco torcido"""
    r=random.Random(sem); L=Lienzo(w,h); P=[(w*.46,h*.99),(w*.52,h*.78),(w*.44,h*.55),(w*.55,h*.32),(w*.50,h*.14)]
    L.lin(P,w*.052,(92,48,44)); L.lin([(x-w*.012,y) for x,y in P],w*.016,(206,128,92))
    N=[(.50,.12,.20),(.68,.22,.22),(.30,.27,.24),(.76,.38,.20),(.20,.44,.19),(.66,.52,.22),(.36,.60,.15)]
    for x,y,a in N: L.lin([(w*.5,h*(y+.08)),(w*x,h*(y+.02))],w*.018,(80,44,42))
    for x,y,a in N:
        for fase in range(3):
            for q in range(300):
                u=r.gauss(0,.45); v=-abs(r.gauss(0,.5)); 
                if abs(u)>1: continue
                px=w*(x+u*a); py=h*(y+v*.045*(1-u*u)*1.4+.02*(r.random() if fase==0 else 0)); lu=-v*.6-u*.4+r.gauss(0,.2); c=(8,40,42) if fase==0 else ((26,86,68) if lu<.2 else (54,122,62)) if fase==1 else ((134,180,70) if lu<.7 else (190,212,96))
                if fase==2 and lu<.35: continue
                L.hoja(px,py,w*r.uniform(.02,.045),w*.0045,-math.pi/2+u*1.0+r.gauss(0,.45),tinte(c,r,6))
    return L.rgba()
# ---------------- matas y flores (tiras que se repiten a lo ancho)
def tira(w,h,sem,tipo):
    r=random.Random(sem); L=Lienzo(w,h)
    def pon(f,x,*a):
        for d in((-w,0,w) if x<w*.12 or x>w*.88 else (0,)): f(x+d,*a)
    def brizna(x,y,l,g,an,c): L.hoja(x,y,l,g,an,c)
    G=[(16,58,52),(38,100,56),(84,144,54),(140,184,64),(190,214,92)]
    n={'hierba':900,'flores':800,'arroz':1000,'girasol':500,'susuki':700,'hortensia':200,'te':200}[tipo]
    if tipo in('hierba','flores','susuki','arroz','girasol'):
        for i in range(n):
            u=i/n; x=r.uniform(0,w); al=h*(.35+.35*r.random())*(1-.25*u)*(1.25 if tipo in('arroz','susuki') else 1); k=min(4,int(u*5)); c=tinte(G[k],r,7)
            if tipo=='arroz': c=tinte([(24,84,58),(60,136,60),(110,176,62),(158,204,74),(208,226,104)][k],r,7)
            pon(brizna,x,h*1.02,al,w*.0038*(1.1 if tipo=='arroz' else 1),-math.pi/2+r.gauss(0,.22 if tipo=='arroz' else .34),c)
    if tipo=='flores':
        for i in range(330):
            x=r.uniform(0,w); y=h*(.98-.66*r.random()**1.1); g=h*r.uniform(.018,.036); c=r.choice([(255,255,255)]*4+[(236,240,255),(214,222,250),(255,236,180)])
            def f(x):
                for q in range(5): a=q*1.257+i; L.hoja(x,y,g,g*.5,a,c)
                L.hoja(x-g*.2,y,g*.4,g*.3,0,(246,206,80))
            pon(f,x)
    if tipo=='susuki':
        for i in range(70):
            x=r.uniform(0,w); a=-math.pi/2+r.gauss(.22,.12); l=h*r.uniform(.62,.9)
            def f(x):
                X,Y=x+math.cos(a)*l,h+math.sin(a)*l; L.lin([(x,h),(X,Y)],w*.0022,(150,150,90))
                for q in range(34): t=r.random(); L.hoja(X-math.cos(a)*l*.28*t,Y-math.sin(a)*l*.28*t,h*.075,h*.009,a+r.gauss(.35,.3),tinte(mez((214,190,150),(255,246,226),r.random()),r,5))
            pon(f,x)
    if tipo=='girasol':
        F=sorted([(h*r.uniform(.14,.62),r.uniform(0,w)) for i in range(46)])
        for y,x in F:
            g=h*(.050+.055*(y/h)); 
            def f(x):
                L.lin([(x,y),(x+g*.3,h)],g*.16,(52,110,48))
                for q in range(3): L.hoja(x,y+g*(1.6+q*1.5),g*1.7,g*.5,r.choice((.5,2.7))+r.gauss(0,.2),tinte((84,150,56) if q else (120,178,62),r,8))
                for q in range(18): a=q*.349; L.hoja(x+math.cos(a)*g*.35,y+math.sin(a)*g*.35,g*.80,g*.17,a,(236,150,20) if (math.sin(a)>.2) else (255,206,40))
                for q in range(12): a=q*.52+.2; L.hoja(x+math.cos(a)*g*.3,y+math.sin(a)*g*.3,g*.55,g*.14,a,(255,228,84))
                L.c.arc(x,y,g*.42,0,6.3); L.col((84,46,30)); L.c.fill(); L.c.arc(x-g*.08,y-g*.08,g*.26,0,6.3); L.col((128,74,38)); L.c.fill()
            pon(f,x)
    if tipo in('hortensia','te'):
        B=sorted([(h*r.uniform(.42,.80),r.uniform(0,w),h*r.uniform(.17,.26)) for i in range(17)])
        for y,x,g in B:
            def f(x):
                for fase in range(3):
                    for q in range(170):
                        a=r.uniform(0,6.28); d=math.sqrt(r.random())*g; lu=-(math.cos(a)*.6+math.sin(a)*.8)*d/g+r.gauss(0,.2)
                        if fase==2 and lu<.25: continue
                        c=G[0] if fase==0 else (G[1] if lu<0 else G[2]) if fase==1 else (G[3] if lu<.7 else G[4]); L.hoja(x+math.cos(a)*d,y+math.sin(a)*d,g*.22,g*.075,r.uniform(0,6.28),tinte(c,r,6))
                if tipo=='hortensia':
                    for q in range(5):
                        fx,fy=x+r.gauss(0,g*.42),y+r.gauss(-g*.2,g*.35); k=r.choice([((92,108,206),(148,168,240),(206,220,255)),((150,96,196),(196,150,232),(236,210,252)),((214,110,160),(244,164,200),(255,218,232))])
                        for z in range(60): a=r.uniform(0,6.28); d=math.sqrt(r.random())*g*.27; lu=-(math.cos(a)*.6+math.sin(a)*.8)*d/(g*.27)+r.gauss(0,.2); L.hoja(fx+math.cos(a)*d,fy+math.sin(a)*d,g*.075,g*.045,r.uniform(0,6.28),k[0 if lu<-.2 else 1 if lu<.4 else 2])
            pon(f,x)
        L.c.rectangle(0,h*.9,w,h*.1); L.col(G[0]); L.c.fill()
    return L.rgba()
# ---------------- lejanías
def ruido1(n,sem,per,oct=5):
    r=np.random.default_rng(sem); y=np.zeros(n); a=1.
    for o in range(oct):
        k=per*2**o; v=r.standard_normal(k); x=np.arange(n)/n*k; i=x.astype(int); f=x-i; f=f*f*(3-2*f); y+=a*(v[i%k]*(1-f)+v[(i+1)%k]*f); a*=.5
    return y/1.6
def cumulo(w,h,sem,n=60):
    r=random.Random(sem); L=Lienzo(w,h); B=[]
    for i in range(n):
        x=r.gauss(.5,.17); al=max(0,1-abs(x-.5)*2.6); y=1-.12-al*.72*r.random()**.8; B.append((x*w,y*h,h*(.07+.13*al*r.random()+.03)))
    for c,dx,dy,k in(((150,186,226),0,.10,1.08),((186,212,240),0,.02,1.02),((224,236,250),-.05,-.10,.93),((248,251,255),-.12,-.24,.78),((255,255,255),-.2,-.36,.55)):
        for x,y,g in B:
            if y>h*.80 and k<.95: continue
            for q in range(9): a=r.uniform(0,6.28); L.c.arc(x+dx*g+math.cos(a)*g*.45,min(y+dy*g+math.sin(a)*g*.4,h*.93),g*k*r.uniform(.45,.72),0,6.3); L.col(c); L.c.fill()
    o=L.rgba().astype(np.float32); a=o[...,3]*np.clip((h*.93-np.arange(h))/(h*.16),0,1)[:,None]; o[...,3]=a; return o.astype(np.uint8)
def sierra(w,h,sem,alto,cs,cl,niebla,dien=1.,per=5):
    """cresta azulada con aristas pintadas: cs sombra, cl luz"""
    y=h*(1-alto*(.62+.30*ruido1(w,sem,per)+.05*dien*ruido1(w,sem+9,per*9))); r=random.Random(sem); L=Lienzo(w,h); L.pol([(0,h)]+[(x,y[x]) for x in range(0,w,2)]+[(w,y[0]),(w,h)],cs)
    for i in range(int(w*.32)):
        x=r.randrange(w); d=(y[(x+14)%w]-y[(x-14)%w])/28.; yy=y[x]+r.random()**1.5*(h-y[x])*.8; lu=d<0
        c=mez(cs,cl,(.75 if lu else .12)*r.uniform(.4,1)); l=h*r.uniform(.05,.16)
        for D in((-w,0,w) if x<w*.1 or x>w*.9 else (0,)): L.hoja(x+D,yy,l,l*.16,(2.2 if lu else .95)+r.gauss(0,.16),c,.8)
    o=L.rgba().astype(np.float32); X=np.arange(h)[:,None]; k=np.clip((X-y[None])/(h*alto*.95),0,1)**1.3*.85; al=(X>=y[None]-.5)[...,None]; o[...,:3]=(o[...,:3]*(1-k[...,None])+np.array(niebla)*k[...,None])
    o[...,3]=np.clip(X-y[None]+1,0,1)*255; return o.astype(np.uint8)
def volcan(w,h,sem=5):
    r=random.Random(sem); L=Lienzo(w,h); cx=w*.5; pr=lambda u:h*(.10+.86*(1-math.exp(-abs(u)*2.35))/(1-math.exp(-2.35)))
    P=[(cx-w*.5+w*i/200,pr((i/200-.5)*2)) for i in range(201)]; P=[(x,max(y,h*.165+3*math.sin(x*.17)+2*math.sin(x*.41))) for x,y in P]; L.pol(P+[(w,h),(0,h)],(86,124,186))
    for i in range(1500):
        u=r.uniform(-1,1); y0=pr(u); y=y0+r.random()*(h-y0)*.9; c=mez((70,106,170),(150,186,222),(.85 if u<0 else .15)*r.random()); L.hoja(cx+u*w*.5,y,h*r.uniform(.05,.14),h*.010,math.pi/2+(-1 if u>0 else 1)*.55*(1-abs(u))+r.gauss(0,.07),c,.7)
    for i in range(1500):          # nieve en lenguas
        u=r.gauss(0,.10); y0=pr(u); 
        if y0>h*.44: continue
        l=h*r.uniform(.05,.17)*(1-abs(u)*2.2); y=y0+r.random()**1.4*h*.22*(1-abs(u)*2); c=(255,255,255) if u<.02+r.gauss(0,.05) else (188,210,240); L.hoja(cx+u*w*.5,y,l,h*.0095,math.pi/2+(-1 if u>0 else 1)*.75*min(1,abs(u)*7)+r.gauss(0,.05),c)
    o=L.rgba().astype(np.float32); X=np.arange(h)[:,None]; k=np.clip((X/h-.45)/.5,0,1)[...,None]**1.2; o[...,:3]=o[...,:3]*(1-k)+np.array((176,208,236))*k; o[...,3]*=1; return o.astype(np.uint8)
def lomas(w,h,sem,alto=.8,claro=1.):
    """monte cercano cubierto de bosque"""
    y=h*(1-alto*(.66+.26*ruido1(w,sem,4,4))); r=random.Random(sem); L=Lienzo(w,h); L.pol([(0,h)]+[(x,y[x]) for x in range(0,w,2)]+[(w,h)],(30,92,88)); N=[]
    for i in range(int(w*1.5)): x=r.randrange(w); N.append((y[x]+(h-y[x])*r.random()**1.25-2,x))
    for yy,x in sorted(N):
        q=(yy-y[x])/(h-y[x]); d=(y[(x+30)%w]-y[(x-30)%w])/60.; g=h*(.030+.022*q)*r.uniform(.8,1.3); lu=.5-d*1.2+r.gauss(0,.15)
        for D in((-w,0,w) if x<w*.05 or x>w*.95 else (0,)):
            X=x+D; L.pol([(X-g*.42,yy+g*.9),(X,yy-g),(X+g*.42,yy+g*.9)],tinte((22,76,80),r,5)); L.pol([(X-g*.40,yy+g*.7),(X-g*.02,yy-g),(X+g*.03,yy+g*.4)],tinte(mez((44,118,86),(134,178,84),lu*claro),r,6))
    o=L.rgba().astype(np.float32); k=np.clip(1-(np.arange(h)[:,None]-y[None])/(h*alto),0,1)[...,None]*.42; o[...,:3]=o[...,:3]*(1-k)+np.array((150,196,226))*k; return o.astype(np.uint8)
# ---------------- superficies que se repiten
def losa(n,base): return Lienzo(n,n,base)
def rep(L,f,x,y,m):
    n=L.w
    for dx in(-n,0,n):
        for dy in(-n,0,n):
            if -m<x+dx<n+m and -m<y+dy<n+m: f(x+dx,y+dy)
def sup(tipo,n=512,sem=1):
    r=random.Random(sem); b={'hierba':(104,150,44),'asfalto':(206,204,222),'roca':(96,92,104),'chapa':(92,88,58),'madera':(110,80,62),'yeso':(236,230,214),'kawara':(86,100,124),'paja':(178,150,96),'sillares':(150,150,150),'agua':(84,152,206),'tierra':(168,132,96),'hormigon':(150,152,120)}[tipo]; L=losa(n,b)
    if tipo=='hierba':
        for i in range(5200):
            u=i/5200; c=tinte(r.choice([(66,116,42),(88,136,44),(120,164,48),(150,186,56)] if u<.8 else [(174,204,70),(196,216,90),(140,150,50)]),r,6); a=r.gauss(-1.4,.5); l=n*r.uniform(.012,.034); rep(L,lambda x,y:L.hoja(x,y,l,l*.17,a,c),r.uniform(0,n),r.uniform(0,n),30)
    if tipo=='asfalto':
        for i in range(260):
            c=mez(b,(176,172,204) if i%2 else (232,230,240),r.random()*.55); l=n*r.uniform(.05,.26); rep(L,lambda x,y:L.hoja(x,y,l,l*.03,math.pi/2+r.gauss(0,.03),c,.6),r.uniform(0,n),r.uniform(0,n),150)
    if tipo in('roca',):
        for i in range(620):
            u=i/620; c=tinte([(52,48,64),(76,72,88),(118,114,122),(158,154,156),(204,200,198)][min(4,int(u*5))],r,8); l=n*r.uniform(.04,.15)*(1.2-u*.7); a=r.choice((.5,.9,2.3))+r.gauss(0,.2)
            def f(x,y):
                ca,sa=math.cos(a),math.sin(a); P=[(0,-.12),(.45,-.3),(1,-.05),(.75,.22),(.2,.26)]; L.pol([(x+l*(p*ca-q*sa),y+l*(p*sa+q*ca)) for p,q in P],c)
            rep(L,f,r.uniform(0,n),r.uniform(0,n),90)
    if tipo=='chapa':          # chapa acanalada: ocho ondas por losa
        k=8; q=n/k
        for i in range(k):
            for u,c in((0,(34,32,24)),(.10,(62,58,40)),(.22,(104,98,62)),(.45,(126,120,76)),(.62,(112,106,66)),(.82,(78,74,48))): L.c.rectangle((i+u)*q,0,q*(1.01-u),n); L.col(c); L.c.fill()
        for i in range(90): c=(150,140,92) if i%2 else (58,50,34); x,y=r.uniform(0,n),r.uniform(0,n); rep(L,lambda x,y:L.hoja(x,y,n*r.uniform(.05,.3),n*.004,math.pi/2,c,.35),x,y,160)
    if tipo=='madera':
        for i in range(8):
            c=tinte(b,r,12); L.c.rectangle(i*n/8,0,n/8,n); L.col(c); L.c.fill(); L.c.rectangle(i*n/8,0,n*.006,n); L.col((44,28,30)); L.c.fill()
        for i in range(420): c=tinte(r.choice([(70,46,42),(140,106,80),(90,62,52)]),r,6); l=n*r.uniform(.05,.3); rep(L,lambda x,y:L.hoja(x,y,l,n*.0022,math.pi/2,c,.6),r.uniform(0,n),r.uniform(0,n),160)
    if tipo in('yeso','hormigon','tierra'):
        for i in range(240): c=mez(b,(b[0]*.8,b[1]*.8,b[2]*.86) if i%3 else (255,252,240),r.random()*.4); l=n*r.uniform(.05,.22); a=r.gauss(1.4,.5); rep(L,lambda x,y:L.hoja(x,y,l,l*.16,a,c,.5),r.uniform(0,n),r.uniform(0,n),130)
    if tipo=='kawara':          # teja curva: columnas redondas y hileras
        k=8; q=n/k
        for i in range(k):
            for u,w_,c in((0,1,(38,46,66)),(.08,.84,(74,88,112)),(.16,.5,(112,130,156)),(.22,.24,(164,182,204))): L.c.rectangle((i+u)*q,0,q*w_,n); L.col(c); L.c.fill()
            for j in range(k):
                y=j*q; L.c.rectangle(i*q,y,q,q*.10); L.col((30,36,54)); L.c.fill(); L.c.rectangle((i+.12)*q,y+q*.10,q*.7,q*.07); L.col(tinte((178,194,214),r,10)); L.c.fill()
                if r.random()<.3: L.c.rectangle((i+.08)*q,y+q*.17,q*.84,q*.83); L.col(r.choice([(60,72,98),(128,140,160)]),.3); L.c.fill()
    if tipo=='paja':
        for i in range(3600): c=tinte([(96,76,54),(140,114,72),(182,154,98),(216,192,134)][min(3,int(i/900))],r,8); l=n*r.uniform(.04,.12); rep(L,lambda x,y:L.hoja(x,y,l,l*.05,math.pi/2+r.gauss(0,.1),c),r.uniform(0,n),r.uniform(0,n),80)
    if tipo=='sillares':          # muro de castillo, piedras encajadas
        L=losa(n,(48,50,62)); pts=[]; k=7
        for j in range(k):
            for i in range(k): pts.append(((i+.5+.5*(j%2)+r.gauss(0,.13))*n/k%n,(j+.5+r.gauss(0,.12))*n/k%n))
        P=np.array(pts); Y,X=np.mgrid[0:n,0:n].astype(np.float32); D=[]; 
        for x,y in P: dx=np.abs(X-x); dx=np.minimum(dx,n-dx); dy=np.abs(Y-y); dy=np.minimum(dy,n-dy); D.append(np.maximum(dx*1.0,dy*1.12)*.55+np.hypot(dx,dy)*.5)
        D=np.array(D); o=np.argsort(D,0)[:2]; d1=np.take_along_axis(D,o[:1],0)[0]; d2=np.take_along_axis(D,o[1:2],0)[0]; g=np.random.default_rng(sem); C=np.array([tinte(q,r,9) for q in [(168,166,160),(150,152,156),(186,180,168),(134,138,148)]*13])[:len(P)][o[0]]
        i0=o[0]; dx=((X-P[i0,0]+n/2)%n-n/2); dy=((Y-P[i0,1]+n/2)%n-n/2); lu=np.clip(1.02-(dx*.6+dy*.8)/(n/k)*.55,.6,1.4); e=np.clip((d2-d1)/7,0,1)[...,None]; im=C*lu[...,None]*e+np.array((44,46,58))*(1-e); return np.dstack([np.clip(im,0,255),np.full((n,n),255)]).astype(np.uint8)
    if tipo=='agua':
        for i in range(520): c=r.choice([(54,116,184),(70,136,198),(120,184,224),(170,214,238),(226,242,250)] if i>260 else [(54,116,184),(66,130,194)]); l=n*r.uniform(.05,.2); rep(L,lambda x,y:L.hoja(x,y,l,l*.045,r.gauss(0,.04),c,.8),r.uniform(0,n),r.uniform(0,n),120)
    return L.rgba()
def sombras(w=512,h=1024,sem=3):
    """sombra de abetos tumbada sobre la calzada (blanco = sol)"""
    r=random.Random(sem); L=Lienzo(w,h,(255,255,255))
    for y,l in((90,1.),(250,.62),(400,.9),(610,.5),(720,1.),(900,.7)):
        for q in range(420):
            t=r.random()**.9; x=w*l*t; g=h*.085*(1-t)+4; 
            for D in(-h,0,h): L.hoja(x,y+D+r.gauss(0,g*.42),w*.045,g*.10,r.gauss(0,.9),(0,0,0))
    return cv2.GaussianBlur(L.rgba()[...,0],(5,5),1.2)
D_='/home/claude/cardakar/texturas/'
def g(nom,im):
    if im.ndim==3 and im.shape[2]==4 and im[...,3].min()<255: im=sangra(im)
    elif im.ndim==3: im=im[...,:3]
    cv2.imwrite(D_+'va_%s.png'%nom,im if im.ndim==2 else im[...,[2,1,0]+([3] if im.shape[2]==4 else [])]); print(nom,im.shape)
if __name__=='__main__':
    ab=[abeto(512,1024,1,.36),abeto(512,1024,2,.40,.9),abeto(512,1024,5,.31,.5,.12),abeto(512,1024,4,.38,.25,.22,.12)]
    g('arboles',np.vstack([np.hstack(ab),np.hstack([bambu(512,1024,1),bambu(512,1024,8),pino(512,1024,3),abeto(512,1024,9,.24,.3,.10)])]))
    g('copas',np.vstack([np.hstack([copa(1024,1024,3,CEREZO,30),copa(1024,1024,8,CEREZO,34,plano=.7)]),np.hstack([copa(1024,1024,5,ROBLE,30,(70,54,50)),copa(1024,1024,6,ARCE,26,(60,40,44))])]))
    g('matas',np.vstack([np.hstack([tira(1024,256,i*2+1,a),tira(1024,256,i*2+2,b)]) for i,(a,b) in enumerate((('flores','hierba'),('arroz','girasol'),('susuki','hortensia'),('te','flores')))]))
    g('sierra',np.vstack([sierra(2048,512,4,.78,(84,128,196),(150,186,226),(178,210,238)),lomas(2048,512,7)])); g('volcan',volcan(1024,512)); g('nubes',np.vstack([np.hstack([cumulo(1024,512,1,70),cumulo(1024,512,5,46)]),np.hstack([cumulo(1024,512,9,90),cumulo(1024,512,14,34)])]))
    for t in('hierba','asfalto','roca','chapa','madera','yeso','kawara','paja','sillares','agua','tierra','hormigon'): g(t,sup(t))
    g('sombras',sombras())
