#!/usr/bin/env python3
"""Los módulos de las casas: ventanas, balconeras, galerías, azulejos, tiendas y portales. 2048 × 2048, cada celda 3,2 × 4 m a 80 px/m."""
from trazo import *
H_=Hoja(2048,2048,80,5); R=np.random.default_rng(8)
PIE=(204,180,134); PIC=(222,202,160); PIO=(160,132,92); BLA=(240,236,224); VER=(58,122,80); AZU=(62,96,146); ROJ=(152,66,50); MAR=(112,76,50); VID=(46,54,60); NOC=(34,34,38); GRA=(188,176,150)
W,Hc=3.2,4.0
def pared(tono=(247,244,236),manch=True):
    H_.pinta(R4(-.1,-.1,W+.2,Hc+.2),tono,0,pared=1.)
    if manch:
        for _ in range(3): x=R.uniform(0,W);y=R.uniform(0,Hc);a=R.uniform(.3,.9);b=R.uniform(.2,.6); H_.aguada([(x+a*math.cos(t)*R.uniform(.7,1.2),y+b*math.sin(t)*R.uniform(.7,1.2)) for t in np.linspace(0,6.28,12)[:-1]],R.uniform(.90,.96),3,(1.,.95,.82))
        for _ in range(R.integers(1,4)): x=R.uniform(.1,W-.1);y=R.uniform(.3,Hc-.2); q=[(x,y)]; [q.append((q[-1][0]+R.uniform(-.09,.09),q[-1][1]-R.uniform(.05,.16))) for _ in range(R.integers(2,6))]; H_.linea(q,.014,.8,al=.55)
        for _ in range(R.integers(2,6)): x=R.uniform(.1,W-.1);y=R.uniform(.2,Hc-.2); H_.linea([(x,y),(x+R.uniform(.05,.22),y+R.uniform(-.02,.02))],.014,.6,al=.5)
def chorreo(x,y,w,l=.9,k=.86):
    for _ in range(3): a=x+R.uniform(0,w); b=R.uniform(.03,.10); H_.aguada([(a-b,y),(a+b,y),(a+b*.5,y-l*R.uniform(.4,1)),(a-b*.4,y-l*R.uniform(.4,1))],k,1.5,(1.,.95,.84))
def vidrio(x,y,w,h,nx,ny,marco=BLA,cort=True,luz=None,arr=None):
    """hueco oscuro con cortinas, reflejo y junquillos"""
    P=R4(x,y,w,h) if arr is None else [(x,y),(x+w,y)]+arco(x+w/2,y+h-w/2,w/2)
    H_.pinta(P,luz or VID,.6)
    if luz is None: H_.pinta([(x,y+h*.52),(x+w*.55,y+h),(x+w*.95,y+h),(x+w*.10,y),(x,y)],(74,88,96),.8,al=.75); H_.pinta([(x+w*.62,y+h*.0),(x+w*.78,y),(x+w,y+h*.30),(x+w,y+h*.52)],(92,108,114),.8,al=.6)
    if cort and luz is None:
        c=[(232,226,208),(222,206,176),(206,214,210)][R.integers(3)]; k=R.uniform(.18,.34)*w
        for sg in(0,1): a=x if sg==0 else x+w; f=1 if sg==0 else -1; H_.pinta([(a,y),(a,y+h*.97),(a+f*k*.6,y+h*.97),(a+f*k*1.05,y+h*.5),(a+f*k*.55,y+h*.12),(a+f*k*.9,y)],c,.8,al=.92); H_.linea([(a+f*k*.55,y+h*.95),(a+f*k*.6,y+h*.4),(a+f*k*.35,y+.03)],.012,.6,al=.6)
    H_.aguada([(x,y+h),(x+w,y+h),(x+w,y+h-.16),(x+.13,y+h-.16),(x+.13,y),(x,y)],.52,.8,(1.,1.,1.02))
    g=.045
    for i in range(1,nx): a=x+w*i/nx; H_.pinta(R4(a-g/2,y,g,h if arr is None else h-w*.12),marco,.4); H_.linea([(a+g/2,y),(a+g/2,y+h*.98)],.013,.4,al=.8); H_.linea([(a-g/2,y),(a-g/2,y+h*.98)],.013,.4,al=.8)
    for j in range(1,ny): b=y+(h if arr is None else h-w/2)*j/(ny if arr is None else ny-1 if ny>1 else 1); H_.pinta(R4(x,b-g/2,w,g),marco,.4); H_.linea([(x,b-g/2),(x+w,b-g/2)],.013,.4,al=.8); H_.linea([(x,b+g/2),(x+w,b+g/2)],.013,.4,al=.8)
    if arr is not None:
        for a in(45,90,135): H_.linea([(x+w/2,y+h-w/2),(x+w/2+w/2*math.cos(math.radians(a)),y+h-w/2+w/2*math.sin(math.radians(a)))],.032,.4,col=marco); 
    H_.linea(P,.036,.6,cerrar=True)
    H_.linea([(P[0][0]+.05,P[0][1]+.05),(P[1][0]-.05,P[1][1]+.05)],.014,.5,al=.7)
def marco(x,y,w,h,g=.17,col=PIE,arr=False,dintel=None,alf=True):
    """jambas de piedra, alféizar y frontón"""
    if not arr: P=[(x-g,y),(x-g,y+h+g),(x+w+g,y+h+g),(x+w+g,y)]
    else: P=[(x-g,y),(x-g,y+h-w/2)]+arco(x+w/2,y+h-w/2,w/2+g,180,0)+[(x+w+g,y)]
    H_.aguada([(a+.10,b-.07) for a,b in P],.74,1.); H_.forma(P,col,.044,.9); H_.aguada([(x+w+g*.15,y),(x+w+g,y),(x+w+g,y+h),(x+w+g*.15,y+h)],.84,.7)
    for k in range(4): b=y+h*(k+.6)/4.4; [H_.linea([(a,b+R.uniform(-.03,.03)),(a+g,b+R.uniform(-.03,.03))],.014,.5,al=.65) for a in(x-g,x+w)]
    if alf: H_.aguada(R4(x-g-.04,y-.27,w+2*g+.14,.16),.70,1.); H_.rec(x-g-.09,y-.15,w+2*g+.18,.16,PIC,w=.040); H_.linea([(x-g-.05,y-.09),(x+w+g+.05,y-.09)],.013,.5,al=.6); chorreo(x-g,y-.2,w+2*g)
    b=y+h+g
    if dintel=='tri':
        H_.aguada([(x-g-.12,b),(x+w+g+.2,b),(x+w+g+.2,b-.10),(x-g-.02,b-.10)],.70,1.); H_.rec(x-g-.12,b,w+2*g+.24,.13,PIC); H_.forma([(x-g-.16,b+.13),(x+w+g+.16,b+.13),(x+w/2,b+.13+.36)],PIE,.044); H_.linea([(x-g+.10,b+.18),(x+w+g-.10,b+.18),(x+w/2,b+.40),(x-g+.10,b+.18)],.015,.5,al=.7); H_.aguada([(x-g+.1,b+.18),(x+w/2,b+.40),(x+w/2+.3,b+.28),(x-g+.4,b+.18)],.86,.8)
    if dintel=='cur':
        H_.aguada([(x-g-.12,b),(x+w+g+.2,b),(x+w+g+.2,b-.10),(x-g-.02,b-.10)],.70,1.); H_.rec(x-g-.12,b,w+2*g+.24,.12,PIC); r=w/2+g+.14; H_.forma([(x+w/2-r,b+.12)]+arco(x+w/2,b+.10,r,175,5,12,.40)+[(x+w/2+r,b+.12)],PIE,.044); H_.linea(arco(x+w/2,b+.12,r-.12,170,10,10,.27),.015,.5,al=.7); H_.rec(x+w/2-.10,b+.02,.20,.30,PIC,w=.03)
    if dintel=='rec': H_.aguada(R4(x-g-.06,b-.10,w+2*g+.22,.10),.70,1.); H_.rec(x-g-.12,b,w+2*g+.24,.17,PIC); H_.linea([(x-g-.1,b+.11),(x+w+g+.1,b+.11)],.014,.5,al=.7)
def postigo(x,y,w,h,col,abierto=1,sg=1):
    H_.aguada(R4(x+.05,y-.06,w,h),.72,.8); H_.rec(x,y,w,h,col,w=.036); n=int(h/.115)
    for a,b in((y+.08,y+h*.48),(y+h*.53,y+h-.08)):
        H_.linea(R4(x+.05,a,w-.10,b-a),.014,.4,cerrar=True,al=.8); m=int((b-a)/.085)
        for j in range(1,m): q=a+(b-a)*j/m; H_.linea([(x+.06,q),(x+w-.06,q+.012)],.012,.4,al=.62)
    H_.aguada(R4(x+w*.55,y,w*.45,h),.88,.8)
def persiana(x,y,w,h,f,col=(214,206,184)):
    b=y+h*(1-f); H_.pinta(R4(x,b,w,h*f),col,.6); n=int(h*f/.075)
    for j in range(n): H_.linea([(x+.01,b+.075*j+.02),(x+w-.01,b+.075*j+.02)],.012,.35,al=.55)
    H_.linea([(x,b),(x+w,b)],.030,.5); H_.aguada(R4(x,b-.10,w,.10),.5,.6); H_.aguada(R4(x,y+h-.12,w,.12),.66,.6)
def maceta(x,y,w=.20,fl=((214,66,60),(236,150,60),(232,120,150))):
    H_.forma([(x-w*.38,y),(x+w*.38,y),(x+w*.5,y+w*.9),(x-w*.5,y+w*.9)],(190,96,60),w=.026)
    for _ in range(7): a=R.uniform(-1,1);b=R.uniform(.9,2.1); H_.pinta([(x+w*(a*.8+.30*math.cos(t)),y+w*(b+.26*math.sin(t))) for t in np.linspace(0,5.6,7)],[(76,128,62),(98,148,70),(60,106,58)][R.integers(3)],.8)
    for _ in range(5): a=R.uniform(-.9,.9);b=R.uniform(1.1,2.2); c=fl[R.integers(len(fl))]; H_.pinta([(x+w*(a*.8+.13*math.cos(t)),y+w*(b+.13*math.sin(t))) for t in np.linspace(0,5.2,6)],c,.5)
    H_.linea([(x+w*(.95*math.cos(t)),y+w*(1.5+.72*math.sin(t))) for t in np.linspace(-.3,3.5,12)],.016,1.6,al=.7)
def sillar(col=GRA,n=7):
    H_.pinta(R4(-.1,-.1,W+.2,Hc+.2),col,0,pared=.55); h=Hc/n
    for j in range(n):
        x=-R.uniform(0,.5); y=j*h
        while x<W: w=R.uniform(.55,1.05); k=R.uniform(.88,1.06); H_.pinta(R4(x+.01,y+.01,w-.02,h-.02),[min(255,v*k) for v in col],.8,pared=.55); H_.linea([(x+w,y+.02),(x+w,y+h-.02)],.020,.6,al=.75); H_.linea([(x+.04,y+.03),(x+w*.6,y+.03)],.011,.5,al=.4); x+=w
        H_.linea([(0,y),(W,y)],.022,.7,al=.8)
def azulejo(P,a=.20,c1=(86,134,184),c2=(238,240,238),tipo=0):
    x,y,w,h=P; n,m=max(1,round(w/a)),max(1,round(h/a)); a_,b_=w/n,h/m
    for i in range(n):
        for j in range(m):
            k=(i+j)%2; c=c1 if k else c2; f=R.uniform(.90,1.06); H_.pinta(R4(x+i*a_,y+j*b_,a_,b_),[min(255,v*f) for v in c],.35)
            if tipo and not k: cx,cy=x+(i+.5)*a_,y+(j+.5)*b_; H_.pinta([(cx+a_*.30*math.cos(t),cy+b_*.30*math.sin(t)) for t in np.linspace(0,4.71,4)],c1,.3)
    for i in range(n+1): H_.linea([(x+i*a_,y),(x+i*a_,y+h)],.010,.4,al=.45)
    for j in range(m+1): H_.linea([(x,y+j*b_),(x+w,y+j*b_)],.010,.4,al=.45)
    H_.linea(R4(x,y,w,h),.030,.6,cerrar=True)
def tejilla(x,y,w,h): 
    H_.pinta(R4(x,y,w,h),(196,120,84),.8); n=int(h/.13)
    for j in range(n):
        q=y+h*j/n; H_.linea([(x,q),(x+w,q)],.013,.6,al=.7); a=x+(.14 if j%2 else 0)
        while a<x+w: H_.linea([(a,q),(a,q+h/n)],.012,.4,al=.6); a+=.28
def ladrillos(cx,cy,rx,ry):
    P=[(cx+rx*math.cos(t)*R.uniform(.7,1.1),cy+ry*math.sin(t)*R.uniform(.7,1.1)) for t in np.linspace(0,6.28,15)[:-1]]; H_.pinta(P,(186,116,84),1.5)
    for q in(H_.i,): q.save(); H_._cam(q,H_._p(P)); q.clip()
    y=cy-ry; j=0
    while y<cy+ry: H_.linea([(cx-rx,y),(cx+rx,y)],.014,.6,al=.8); x=cx-rx+(.12 if j%2 else 0); [H_.linea([(x+.24*k,y),(x+.24*k,y+.11)],.014,.4,al=.8) for k in range(int(2*rx/.24)+1)]; y+=.11; j+=1
    H_.i.restore(); H_.linea(P,.026,1.4,cerrar=True)
c=lambda i,j,n=1:H_.celda(i*256,j*320,256*n,320)
# ------------------------------------------------ fila 0
c(0,0); pared(); marco(1.05,1.05,1.10,1.95,dintel='tri'); vidrio(1.05,1.05,1.10,1.95,2,3)
c(1,0); pared(); marco(1.05,1.05,1.10,1.95,dintel='cur'); vidrio(1.05,1.05,1.10,1.95,2,3,VER)
c(2,0); pared(); marco(.98,.12,1.24,2.95,alf=False,dintel='rec'); vidrio(.98,.12,1.24,2.95,2,4)
c(3,0); pared(); marco(1.00,.12,1.20,2.95,g=.10,alf=False); vidrio(1.00,.12,1.20,2.95,2,4,VER,cort=False); postigo(.36,.12,.56,2.95,VER); postigo(2.28,.12,.56,2.95,VER)
c(4,0); pared(); marco(1.00,1.05,1.20,1.95,dintel='rec'); vidrio(1.00,1.05,1.20,1.95,2,2); persiana(1.00,1.05,1.20,1.95,.58)
c(5,0); pared(); marco(1.00,1.05,1.20,1.95,g=.12); postigo(1.00,1.05,.60,1.95,AZU); postigo(1.60,1.05,.60,1.95,AZU); 
c(6,0); pared(); marco(1.00,1.05,1.20,1.95,dintel='rec'); vidrio(1.00,1.05,1.20,1.95,2,2,MAR,luz=(246,200,112)); H_.pinta([(1.12,1.07),(1.14,1.42),(1.28,1.60),(1.48,1.66),(1.72,1.66),(1.92,1.58),(2.04,1.40),(2.06,1.07)],(84,56,58),.8); H_.pinta([(1.60+.20*math.cos(t),1.92+.25*math.sin(t)) for t in np.linspace(0,6,14)],(84,56,58),.6); H_.pinta([(1.60+.24*math.cos(t),2.02+.22*math.sin(t)) for t in np.linspace(-.2,3.4,10)],(52,34,40),.8); H_.pinta([(1.02,1.07),(1.04,1.36),(1.08,1.46),(1.12,1.37),(1.18,1.37),(1.22,1.46),(1.26,1.35),(1.30,1.07)],(40,30,36),.4)
c(7,0); pared(); marco(1.00,1.15,1.20,1.85,g=.12,alf=False); vidrio(1.00,1.15,1.20,1.85,2,3,(150,60,48)); H_.rec(.86,.92,1.48,.24,(120,84,56)); [maceta(q,1.10,.20) for q in(1.02,1.32,1.62,1.92,2.18)]
# ------------------------------------------------ fila 1
for i,(m1,p) in enumerate(((VER,0),(BLA,.7))): c(i,1); pared(); [azulejo((q,.25,.80,3.55),.265,*(((92,142,112),(236,226,190)) if i==0 else ((66,104,160),(238,238,230))),1+0*i) for q in(.02,2.38)]; marco(1.02,.85,1.16,2.20,g=.14,dintel='cur' if i==0 else 'rec'); vidrio(1.02,.85,1.16,2.20,2,3,m1); p and persiana(1.02,.85,1.16,2.20,p)
for i in(2,3):
    c(i,1); H_.pinta(R4(-.1,-.1,3.4,4.2),(232,230,220),0,pared=.15); H_.rec(0,0,3.2,.86,(224,222,212)); [H_.linea(R4(.10+1.03*k,.14,.90,.58),.018,.5,cerrar=True,al=.8) for k in range(3)]; H_.rec(-.05,3.55,3.3,.5,(214,212,200)); H_.linea([(0,3.70),(3.2,3.70)],.018,.5)
    for k in range(3): x=.10+1.03*k; vidrio(x,.95,.92,2.52,3,6,(236,234,224),cort=(k+i)%2==0); (k+i)%4==1 and persiana(x,.95,.92,2.52,.4,(150,176,150))
    H_.aguada(R4(0,3.36,3.2,.18),.66,.8)
c(4,1); pared(); marco(1.00,.90,1.20,2.45,arr=True); vidrio(1.00,.90,1.20,2.45,2,3,arr=1)
c(5,1); pared(); marco(1.20,1.35,.80,1.15,g=.09); vidrio(1.20,1.35,.80,1.15,2,2)
c(6,1); pared(); ladrillos(1.0,2.6,.62,.42); ladrillos(2.5,.7,.42,.30)
c(7,1); pared(); H_.rec(.55,.2,.09,3.9,(150,140,120),w=.022); [H_.rec(.50,y,.19,.07,(120,110,96),w=.018) for y in(.6,1.9,3.2)]; q=[(2.3,0)]; [q.append((q[-1][0]+R.uniform(-.16,.14),q[-1][1]+R.uniform(.2,.4))) for _ in range(9)]; H_.linea(q,.022,1.2)
for a,b in q[1:]:
    for _ in range(5): x=a+R.uniform(-.34,.34);y=b+R.uniform(-.2,.2); r=R.uniform(.05,.11); H_.pinta([(x+r*math.cos(t),y+r*math.sin(t)) for t in np.linspace(0,5.4,7)],[(94,132,64),(120,152,72),(72,110,58)][R.integers(3)],.8); R.random()<.5 and H_.linea(arco(x,y,r,-40,160,6),.012,.5,al=.7)
# ------------------------------------------------ fila 2
c(0,2); sillar(); marco(1.05,1.05,1.10,1.95,col=PIC,dintel='rec'); vidrio(1.05,1.05,1.10,1.95,2,3,MAR)
c(1,2); sillar(); marco(1.00,.80,1.20,2.60,col=PIC,arr=True); vidrio(1.00,.80,1.20,2.60,2,3,MAR,arr=1)
c(2,2); H_.pinta(R4(-.1,-.1,3.4,4.2),(232,226,208),0,pared=.3); H_.rec(.05,0,3.1,.30,PIC); marco(.95,.45,1.30,2.15,dintel='tri',alf=False); vidrio(.95,.45,1.30,2.15,2,3); [H_.linea([(a,.3),(a,3.9)],.02,.7) for a in(.35,2.85)]
c(3,2); pared(); H_.aguada([(1.6+.62*math.cos(t),2.02+.62*math.sin(t)) for t in np.linspace(0,6.1,16)],.74); H_.forma([(1.6+.60*math.cos(t),2.1+.60*math.sin(t)) for t in np.linspace(0,6.1,18)],PIE,.04); H_.forma([(1.6+.42*math.cos(t),2.1+.42*math.sin(t)) for t in np.linspace(0,6.1,16)],VID,.034); H_.linea([(1.18,2.1),(2.02,2.1)],.03,.4,col=BLA); H_.linea([(1.6,1.68),(1.6,2.52)],.03,.4,col=BLA)
c(4,2); pared(); marco(1.05,1.2,.95,1.5,g=.10); vidrio(1.05,1.2,.95,1.5,2,2,VER); H_.linea([(.35,1.0),(2.85,.96)],.018,1.,al=.9)
for x,w,h,cc in((.45,.42,.55,(222,96,84)),(.92,.30,.75,(238,234,222)),(1.32,.55,.50,(120,170,190)),(1.95,.34,.72,(236,196,96)),(2.38,.40,.56,(238,234,222))): H_.aguada(R4(x+.07,.92-h,w,h),.76); H_.forma([(x,1.0),(x+w,.99),(x+w+.02,1.0-h),(x+w*.5,1.0-h-.04),(x-.02,1.0-h)],cc,w=.024); H_.linea([(x+w*.4,.9),(x+w*.45,1.0-h*.8)],.011,.6,al=.5)
c(5,2); pared(); H_.rec(2.45,1.5,.52,.44,(224,222,210),w=.028); H_.linea([(2.71+.15*math.cos(t),1.72+.15*math.sin(t)) for t in np.linspace(0,6.1,12)],.016,.4,cerrar=True); H_.aguada(R4(2.5,1.36,.52,.14),.7); H_.linea([(2.6,1.5),(2.55,.6),(2.62,0)],.022,1.); marco(.75,1.2,.95,1.4,g=.09); postigo(.75,1.2,.48,1.4,MAR); postigo(1.23,1.2,.47,1.4,MAR)
c(6,2,2); H_.cw=6.4; H_.pinta(R4(-.1,-.1,6.6,4.2),(247,244,236),0,pared=1.); H_.rec(.35,.45,5.7,3.1,(118,140,118)); H_.rec(.62,.70,5.16,2.6,(232,206,142)); [H_.pinta([(4.45,1.9),(4.45+4*math.cos(a),1.9+4*math.sin(a)),(4.45+4*math.cos(a+.2),1.9+4*math.sin(a+.2))],(240,224,176),.8) for a in []]
H_.pinta([(4.45+.98*math.cos(t),1.95+.98*math.sin(t)) for t in np.linspace(0,6.1,20)],(214,96,66),1.); H_.aguada([(4.3,.72),(4.95,.72),(4.9,.9),(4.3,.9)],.8); H_.forma([(4.12,.82),(4.78,.82),(4.80,1.72),(4.60,2.12),(4.57,2.72),(4.34,2.72),(4.31,2.12),(4.10,1.72)],(86,132,96),w=.034); H_.rec(4.32,2.70,.27,.16,(236,226,196),w=.026); H_.rec(4.13,1.14,.65,.48,(244,236,210),w=.024); H_.texto('BURP',4.455,1.28,.17,(60,50,44),'Anton',ancho=.55); [H_.linea([(a+r*math.cos(t),b+r*math.sin(t)) for t in np.linspace(0,6.2,9)],.018,.3,cerrar=True) for a,b,r in((4.28,2.0,.05),(4.5,1.86,.04),(4.95,2.55,.09),(5.15,2.2,.06),(3.85,2.5,.07),(5.0,2.95,.06))]
H_.texto('GASEOSA',2.25,2.32,.50,(150,52,44),'Anton',ancho=2.7); H_.texto('TINTALBA',2.25,1.58,.50,(54,84,92),'Anton',ancho=2.7); H_.texto('sabe a domingo',2.25,1.10,.19,(70,54,44),ancho=2.6)
[H_.aguada([(x,3.55),(x+.4,3.55),(x+.3,3.55-l),(x+.1,3.55-l*.8)],.86,2) for x,l in((.9,1.4),(2.6,.8),(4.7,1.9),(5.4,1.0))]; [H_.pinta([(x+r*math.cos(t)*R.uniform(.6,1.2),y+r*math.sin(t)*R.uniform(.6,1.2)) for t in np.linspace(0,5.8,9)],(247,244,236),1.,pared=1.) for x,y,r in((.5,.6,.30),(5.7,3.3,.36),(2.7,3.2,.2),(5.2,.7,.22))]
# ------------------------------------------------ filas 3 y 4: tiendas de 6,4 m
def genero(x,y,w,h,q):
    """escaparate"""
    H_.pinta(R4(x,y,w,h),(52,44,42),.5); H_.pinta([(x,y+h),(x+w*.4,y+h),(x+w*.15,y),(x,y)],(96,90,84),.8,al=.55)
    if q=='pan':
        for j in range(3):
            b=y+.12+j*h*.30; H_.pinta(R4(x+.05,b-.05,w-.1,.05),(150,104,66),.4); a=x+.12
            while a<x+w-.25: r=R.uniform(.08,.13); H_.forma([(a+r*1.5*math.cos(t),b+r*.75+r*.75*math.sin(t)) for t in np.linspace(0,6,10)],[(214,150,82),(196,128,62),(230,178,104)][R.integers(3)],w=.018); a+=r*3.2
    elif q=='escoba':
        for a in np.arange(x+.2,x+w-.1,.32): t=R.uniform(-.06,.06); H_.linea([(a,y+.1),(a+t,y+h*.92)],.045,.6,col=(178,132,80)); H_.forma([(a-.05,y+.62),(a+.05,y+.62),(a+.13,y+.08),(a-.13,y+.08)],[(214,176,96),(190,140,66),(150,96,140)][R.integers(3)],w=.02); [H_.linea([(a+q*.03,y+.6),(a+q*.09,y+.1)],.010,.4,al=.7) for q in(-1,0,1)]
    elif q=='libro':
        for j in range(4):
            b=y+.06+j*h*.24; H_.pinta(R4(x+.03,b-.04,w-.06,.04),(140,98,64),.3); a=x+.06
            while a<x+w-.12: w_=R.uniform(.05,.10);g=h*R.uniform(.13,.20); H_.rec(a,b,w_,g,[(180,60,50),(60,96,130),(208,166,80),(84,120,80),(224,214,190),(120,70,90)][R.integers(6)],w=.012,pasa=0); a+=w_+.008
    elif q=='sombrero':
        for a in np.arange(x+.35,x+w-.2,.62): b=y+R.uniform(.15,.9); cc=[(60,56,66),(170,70,56),(214,186,130),(84,110,96)][R.integers(4)]; H_.linea([(a,y),(a,b)],.03,.3,col=(150,110,70)); H_.forma([(a-.26,b),(a+.26,b),(a+.24,b+.05),(a+.13,b+.06),(a+.10,b+.30),(a-.10,b+.30),(a-.13,b+.06),(a-.24,b+.05)],cc,w=.02)
    elif q=='reloj':
        for _ in range(9): a=x+R.uniform(.2,w-.2);b=y+R.uniform(.2,h-.2);r=R.uniform(.11,.19); H_.forma([(a+r*math.cos(t),b+r*math.sin(t)) for t in np.linspace(0,6,12)],(238,226,190),w=.024); t=R.uniform(0,6); H_.linea([(a,b),(a+r*.7*math.cos(t),b+r*.7*math.sin(t))],.016,.2); H_.linea([(a,b),(a+r*.45*math.cos(t+2),b+r*.45*math.sin(t+2))],.018,.2)
    elif q=='bar': vidrio(x,y,w,h,2,2,MAR,luz=(230,170,92)); [H_.forma([(a-.06,y+.05),(a+.06,y+.05),(a+.05,y+.30),(a+.02,y+.36),(a+.02,y+.48),(a-.02,y+.48),(a-.02,y+.36),(a-.05,y+.30)],[(70,110,70),(120,60,40),(60,80,110)][R.integers(3)],w=.016) for a in np.arange(x+.15,x+w-.1,.2)]
    elif q=='fruta':
        for j in range(3):
            b=y+.05+j*.42; H_.rec(x+.05,b,w-.1,.16,(170,120,72),w=.022); cc=[(214,70,52),(240,160,50),(120,160,64),(228,204,80),(140,60,110)]; k=R.integers(5)
            for a in np.arange(x+.14,x+w-.1,.13): k=(k+1)%5 if R.random()<.15 else k; [H_.forma([(a+dx+.06*math.cos(t),b+.18+dy+.06*math.sin(t)) for t in np.linspace(0,5.6,8)],cc[k],w=.013) for dx,dy in((0,0),(.05,.09))]
    elif q=='ropa':
        for a in np.arange(x+.4,x+w-.2,.62): cc=[(60,70,96),(170,80,66),(210,190,140),(90,120,104),(230,226,214)][R.integers(5)]; H_.linea([(a,y),(a,y+.5)],.03,.3,col=(120,90,60)); H_.forma([(a-.20,y+.45),(a+.20,y+.45),(a+.15,y+.85),(a+.26,y+1.18),(a+.08,y+1.28),(a-.08,y+1.28),(a-.26,y+1.18),(a-.15,y+.85)],cc,w=.022); H_.linea([(a,y+.5),(a,y+1.2)],.012,.4,al=.7)
    H_.linea(R4(x,y,w,h),.034,.6,cerrar=True); H_.linea([(x+w*.72,y+h*.95),(x+w*.5,y+h*.25)],.02,.8,al=.35,col=(220,226,224)); H_.linea([(x+w*.80,y+h*.95),(x+w*.62,y+h*.42)],.014,.8,al=.35,col=(220,226,224)); H_.aguada(R4(x,y+h-.2,w,.2),.6,.8)
def puerta(x,w,h,col,vid=True,num=None,arr=False):
    P=R4(x,0,w,h) if not arr else [(x,0),(x+w,0)]+arco(x+w/2,h-w/2,w/2); H_.pinta(P,col,.5); H_.linea(P,.040,.6,cerrar=True); H_.linea([(x+w/2,0),(x+w/2,h-(w/2 if arr else 0))],.022,.4)
    for sg in(0,1):
        a=x+.07+sg*w/2; b=w/2-.14
        for y,q in((.18,.52),(.82,(h-(w/2 if arr else 0))-1.0)): 
            if vid and y>.5: vidrio(a,y,b,q,1,2,col,cort=False)
            else: H_.linea(R4(a,y,b,q),.020,.4,cerrar=True); H_.linea(R4(a+.05,y+.05,b-.10,q-.10),.012,.4,cerrar=True,al=.7); H_.aguada(R4(a,y+q-.06,b,.06),.72,.5)
    H_.pinta([(x+w/2+.08+.035*math.cos(t),1.02+.035*math.sin(t)) for t in np.linspace(0,5.5,7)],(226,190,96),.2)
def tienda(i,j,nom,col,cart,let,gen,fu='Comic Relief',col2=None,sub=None):
    c(i,j,2); H_.cw=6.4; H_.pinta(R4(-.1,-.1,6.6,4.2),(247,244,236),0,pared=1.); H_.forma(R4(.18,0,6.04,3.02),col,.046); H_.aguada(R4(.18,2.80,6.04,.22),.62,1.); H_.aguada(R4(6.05,0,.17,3.0),.82)
    for a in(.18,2.45,3.80,5.96): H_.rec(a,0,.26,2.92,col2 or tuple(min(255,int(v*1.12)) for v in col),w=.026); H_.linea(R4(a+.06,.28,.14,2.3),.012,.4,cerrar=True,al=.6); H_.rec(a-.03,0,.32,.20,tuple(int(v*.8) for v in col),w=.022)
    genero(.52,.62,1.86,2.10,gen); genero(4.14,.62,1.74,2.10,gen)
    for a,b in((.52,1.86),(4.14,1.74)): H_.rec(a,.10,b,.44,tuple(int(v*.92) for v in col),w=.026); H_.linea(R4(a+.08,.17,b-.16,.30),.013,.4,cerrar=True,al=.7)
    H_.pinta(R4(2.71,0,1.09,2.9),(40,36,36),.4); puerta(2.80,.92,2.35,tuple(int(v*.78) for v in col)); H_.rec(2.80,2.42,.92,.42,VID,w=.026)
    H_.aguada(R4(.16,2.86,6.2,.12),.6,1.); H_.forma(R4(.06,3.02,6.28,.78),cart,.050,pasa=.03); H_.linea(R4(.16,3.10,6.08,.62),.018,.7,cerrar=True,al=.8)
    H_.texto(nom,3.2,3.22 if not sub else 3.33,.40 if not sub else .32,let,fu,ancho=5.6)
    if sub: H_.texto(sub,3.2,3.15,.12,let,ancho=5.2,am=.4)
    [H_.aguada([(x,3.0),(x+.2,3.0),(x+.12,3.0-l),(x+.05,3.0-l)],.86,1.5) for x,l in((.4,.9),(2.5,1.3),(5.9,.8))]
tienda(0,3,'FRUTERÍA LA UVA',(118,132,78),(98,62,104),(246,220,150),'fruta',sub='fruta buena · fruta mala · fruta regular'); tienda(2,3,'ESCOBAS TINO',(104,88,116),(228,200,126),(74,44,84),'escoba','Anton',sub='VOLADO Y BARRIDO · ITV DE ESCOBAS'); tienda(4,3,'Pan de Ayer',(200,164,108),(120,62,42),(250,234,196),'pan','TeX Gyre Chorus'); tienda(6,3,'BAR EL ANCLA',(84,108,120),(226,222,204),(46,70,100),'bar','Anton')
tienda(0,4,'LIBROS VIEJOS',(70,104,84),(228,214,176),(60,60,50),'libro','TeX Gyre Bonum',sub='y alguno nuevo por error'); tienda(2,4,'SOMBREROS PÍO',(76,80,92),(200,72,58),(250,238,210),'sombrero','TeX Gyre Adventor'); tienda(4,4,'RELOJERÍA TARDE',(150,120,76),(66,78,84),(238,214,146),'reloj','TeX Gyre Bonum'); tienda(6,4,'SASTRE MUDO',(128,140,132),(238,232,214),(150,52,46),'ropa','Anton',sub='no pregunte')
# ------------------------------------------------ fila 5: portales
def losa(): [H_.forma(R4(-.05+k*.0,0,3.3,.34),PIO,w=.03) for k in(0,)]
c(0,5); pared(); H_.aguada(R4(1.0,0,1.5,3.2),.78); marco(.95,0,1.30,3.10,g=.24,alf=False,dintel='tri'); puerta(.95,1.30,2.55,AZU,False); vidrio(.95,2.60,1.30,.50,3,1,BLA,cort=False)
c(1,5); sillar(); marco(.80,0,1.60,3.30,g=.30,col=PIC,arr=True,alf=False); puerta(.80,1.60,3.30,MAR,False,arr=True)
c(2,5); pared(); marco(.30,0,2.60,2.95,g=.16,alf=False); H_.pinta(R4(.30,0,2.60,2.95),(150,164,160),.4); [H_.linea([(.32,y),(2.88,y)],.016,.5,al=.7) for y in np.arange(.12,2.9,.14)]; H_.aguada(R4(.30,2.6,2.6,.35),.55); H_.texto('NO APARCAR',1.6,1.35,.24,(170,56,46),'Anton',ancho=2.2); H_.texto('(ni volando)',1.6,1.02,.13,(170,56,46)); H_.linea([(.6,.5),(1.0,.75),(1.3,.45),(1.7,.8),(2.2,.5)],.05,1.5,col=(70,100,130),al=.8)
c(3,5); sillar(); marco(.55,0,2.10,3.50,g=.30,col=PIC,arr=True,alf=False); P=[(.55,0),(2.65,0)]+arco(1.6,2.45,1.05); H_.pinta(P,(38,34,36),.5); H_.pinta([(1.2,0),(2.0,0),(1.85,1.5),(1.6,1.9),(1.35,1.5)],(120,112,92),1.2); [H_.linea([(1.2+.1*k,.16*k),(2.0-.03*k,.16*k)],.018,.5) for k in range(8)]; H_.linea(P,.04,.6,cerrar=True)
c(4,5); pared(); marco(.45,0,1.05,2.60,g=.14,alf=False,dintel='rec'); puerta(.45,1.05,2.60,VER,True); marco(2.05,1.15,.72,1.20,g=.10); vidrio(2.05,1.15,.72,1.20,2,2,VER); maceta(1.80,.0,.34)
c(5,5); pared(); marco(1.0,0,1.20,2.75,g=.20,alf=False,dintel='cur'); puerta(1.0,1.20,2.75,ROJ,False); H_.rec(2.55,1.55,.28,.20,(60,90,140),w=.02); H_.texto('13',2.69,1.60,.11,(250,246,230),'Anton')
c(6,5); sillar(); marco(.75,.9,1.70,2.20,g=.26,col=PIC,alf=True); vidrio(.75,.9,1.70,2.20,3,3,MAR); [H_.linea([(.75+.21*k,.9),(.75+.21*k,3.1)],.030,.4) for k in range(1,8)]; [H_.linea([(.75,y),(2.45,y)],.026,.4) for y in(1.5,2.4)]
c(7,5); pared(); marco(.40,.55,2.40,2.30,g=.14,dintel='rec'); vidrio(.40,.55,2.40,2.30,3,2,ROJ); H_.texto('VINOS',1.6,1.55,.34,(250,236,200),'Anton',ancho=2.0); H_.texto('del bueno',1.6,1.18,.16,(250,236,200))
# ------------------------------------------------ tira de abajo: molduras (12,8 m de largo), esquinas de sillería
H_.celda(0,1920,1024,64); H_.pinta(R4(0,0,12.8,.8),PIE,0); H_.pinta(R4(0,.56,12.8,.24),PIC,.6); H_.aguada(R4(0,.38,12.8,.18),.62,1.); [H_.rec(.06+.4*k,.30,.20,.24,PIC,w=.020) for k in range(32)]; [H_.linea([(0,y),(12.8,y)],w,.8) for y,w in((.03,.045),(.28,.020),(.56,.034),(.66,.014),(.775,.045))]; H_.aguada(R4(0,0,12.8,.12),.8)
H_.celda(0,1984,1024,32); H_.pinta(R4(0,0,12.8,.4),PIC,0); H_.aguada(R4(0,0,12.8,.14),.70,.8); [H_.linea([(0,y),(12.8,y)],w,.6) for y,w in((.03,.036),(.15,.014),(.37,.036))]; [H_.linea([(x,.03),(x,.37)],.014,.4,al=.6) for x in np.arange(.8,12.8,1.6)]
H_.celda(0,2016,1024,32); H_.pinta(R4(0,0,12.8,.4),PIO,0); [H_.linea([(0,y),(12.8,y)],w,.6) for y,w in((.03,.036),(.28,.02),(.37,.036))]; H_.aguada(R4(0,0,12.8,.2),.8)
for i in(0,1):
    H_.celda(1024+320*i,1920,320,64); H_.pinta(R4(0,0,4,.8),PIE if i==0 else (247,244,236),0,pared=float(i)); H_.linea([(0,.77),(4,.77)],.050,.7); 
    if i==0: [H_.rec(.5*k+.01,.10 if k%2 else .34,.48,.44 if not k%2 else .68,PIC if k%2 else PIE,w=.024) for k in range(8)]
H_.celda(1664,1920,128,128); H_.pinta(R4(0,0,1.6,1.6),(247,244,236),0,pared=1.); H_.linea([(0,1.57),(1.6,1.57)],.05); H_.aguada(R4(0,0,1.6,.3),.85); [H_.linea([(x,y),(x+.2,y)],.014,al=.6) for x,y in((.2,.6),(.9,1.1),(.7,.4))]
H_.celda(1792,1920,256,128); H_.pinta(R4(0,0,3.2,1.6),PIE,0); H_.rec(.1,.1,3.0,1.4,PIC); H_.linea(R4(.25,.25,2.7,1.1),.018,cerrar=True); H_.linea([(1.6+.4*math.cos(t),.8+.4*math.sin(t)) for t in np.linspace(0,6,14)],.024,cerrar=True)
im=H_.sale(); guarda(im,'/tmp/tinta/c_fachadas.png'); v=im[...,:3]*(1-im[...,3:]*(1-np.array([.98,.93,.82]))); guarda(v,'/tmp/tinta/ver.png',False); cv2.imwrite('/tmp/z.jpg',cv2.cvtColor((v*255).astype(np.uint8),cv2.COLOR_RGB2BGR),[1,90])
