#!/usr/bin/env python3
"""El valle de Aokawa: seis kilómetros y medio en línea recta. +z avance, +x izquierda. Escribe /tmp/valle/plano.{json,bin}"""
import numpy as np, json, math, random
from scipy.interpolate import PchipInterpolator as PC
from scipy.ndimage import gaussian_filter1d
UV=json.load(open('/tmp/valle/uv.json')); R=random.Random(4); META=6400.; FIN=6820.; TR=200.
# ------------------------------------------------------------ perfil de la carretera
YP=[(-140,100),(60,100),(180,95),(330,82),(480,74),(600,69),(650,64.5),(705,67.5),(765,59),(825,62.5),(890,52),(950,48.5),(1000,49.5),(1050,57),(1100,69),(1150,81),(1190,87.5),(1235,89.5),(1300,87),(1420,79),(1600,71),(1800,64),(1960,59),(2100,57),(2220,61),(2340,56),(2480,60),(2620,55),(2760,57),(2900,62),(3060,57),(3200,55),(3350,59),(3480,58),(3700,63),(3920,58),(4010,56),(4090,60),(4170,55),(4250,59.5),(4330,54.5),(4410,59),(4490,54),(4580,55),(4720,60),(4860,56),(5010,61),(5160,57),(5300,58),(5450,53),(5700,37),(5950,22),(6150,12),(6300,7),(6420,4.5),(6600,3.2),(7600,3.2)]
zz=np.arange(-140,7600,1.); YR=gaussian_filter1d(PC(*zip(*YP))(zz),13,mode='nearest'); yr=lambda z:np.interp(z,zz,YR)
LAGO=56.; RIO=-14.
# ------------------------------------------------------------ relieve a los lados: altura respecto a la carretera a 30, 80, 200, 480 y 900 m
D_=[13.5,30,80,200,480,900]
T_I=[(-140,0,4,12,34,80,150),(300,0,2,8,26,70,150),(560,0,2,9,30,80,160),(900,0,3,14,40,90,170),(1120,0,-1,4,26,80,160),(1220,0,-2,-10,-26,-40,-30),(1290,0,-4,-30,-44,-46,-46),(1700,0,-3,-18,-28,-34,-36),(1890,0,-3,-12,-16,-20,-20),(1975,0,-1,-1,0,1,3),(2150,0,-1.6,-2.4,-3,3,14),(2650,0,-1.2,-2,-1,10,34),(2780,0,0,1,8,40,110),(3340,0,0,2,14,50,120),(3470,0,1,6,22,60,130),(3960,0,1,8,26,70,140),(4060,0,1,6,24,70,150),(4560,0,1,6,24,70,150),(4700,0,1,4,18,60,140),(5300,0,0,3,14,50,120),(5480,0,-1,-2,-2,4,30),(6100,0,-1,-2,-2,-4,-6),(6330,0,-2,-6,-9,-12,-14),(7600,0,-3,-8,-10,-12,-14)]
T_D=[(-140,0,3,9,26,70,150),(300,0,1,3,20,70,160),(560,0,2,8,30,90,170),(900,0,4,16,44,100,180),(1120,0,0,6,30,90,170),(1220,0,2,10,30,90,180),(1320,0,1,14,62,190,330),(1500,0,1,12,60,215,360),(1700,0,1,10,36,130,240),(1950,0,1,7,22,80,170),(2150,0,.6,8,30,90,180),(2650,0,.6,8,30,90,180),(2780,0,0,3,16,60,140),(3080,0,0,7,26,70,150),(3340,0,0,2,14,60,140),(3470,0,0,2,14,60,130),(3960,0,0,3,18,70,140),(4560,0,0,3,20,80,160),(5300,0,0,2,14,60,140),(5480,0,-1,-2,-1,20,90),(6100,0,-1,-2,-2,-3,10),(6330,0,-2,-6,-9,-12,-14),(7600,0,-3,-8,-10,-12,-14)]
def tabla(T): a=np.array(T,float); return [PC(a[:,0],a[:,k]) for k in range(1,7)]
TI,TD=tabla(T_I),tabla(T_D)
rg=np.random.default_rng(8); NO=[gaussian_filter1d(gaussian_filter1d(rg.standard_normal((256,256)),s,0,mode='wrap'),s,1,mode='wrap')*s*2.2 for s in(1.6,3.2)]
def ruido(x,z,e,k=0): u=np.mod(x/e,256); v=np.mod(z/e,256); i=u.astype(int)%256; j=v.astype(int)%256; f=u-np.floor(u); g=v-np.floor(v); f=f*f*(3-2*f); g=g*g*(3-2*g); N=NO[k]; a=lambda p,q:N[(i+p)%256,(j+q)%256]; return (a(0,0)*(1-f)+a(1,0)*f)*(1-g)+(a(0,1)*(1-f)+a(1,1)*f)*g
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((np.asarray(x,float)-a)/(b-a),0,1))
def garganta(z): return ss(3500,3532,z)*(1-ss(3868,3900,z))
def H(x,z):
    x=np.asarray(x,float); z=np.asarray(z,float); x,z=np.broadcast_arrays(x,z); d=np.abs(x); V=np.where(x[...,None]>0,np.stack([f(z) for f in TI],-1),np.stack([f(z) for f in TD],-1))
    o=np.zeros(x.shape)
    for k in range(5): t=np.clip((d-D_[k])/(D_[k+1]-D_[k]),0,1); t=t*t*(3-2*t) if k==0 else t; o+=(V[...,k+1]-V[...,k])*t
    lj=ss(16,70,d); o+=(ruido(x,z,34)*2.4*lj+ruido(x+90,z,95,1)*7*ss(60,260,d))*(1-.75*ss(1990,2060,z)*(1-ss(2640,2720,z))*(1-ss(150,240,d)))*(1-.7*ss(5900,6300,z))
    # terrazas de arroz: escalones
    ar=ss(2010,2060,z)*(1-ss(2650,2700,z))*ss(16,20,d)*(1-ss(170,220,d)); p=3.0; e=np.floor(o/p)*p+p*ss(.82,1.,(o/p)%1.); o=o*(1-ar)+e*ar
    y=yr(z)+o
    g=garganta(z+ruido(x,z,30)*14*ss(11,40,d)); hondo=RIO-3+ss(20,120,np.abs(z-3700+20*np.sin(x*.012)))*16; y=y*(1-g)+hondo*g
    return y
# ------------------------------------------------------------ mallas
SOL=np.array([.58,.72,-.38]); SOL/=np.linalg.norm(SOL); ACU={}
def luz(n): k=float(ss(-.02,.22,np.dot(n,SOL))); return np.array([.56,.58,.76])*(1-k)+np.array([1.10,1.06,.97])*k+max(0,-n[1])*np.array([-.10,-.10,-.08])
TINT={'laca':(.90,.24,.13),'negro':(.15,.14,.19),'oro':(.95,.74,.28),'barro':(.68,.42,.29)}
def mete(mat,P,N,U,C,I,z=None):
    if mat in TINT: C=np.asarray(C,float)[:,:3]*np.array(TINT[mat]); mat='liso'
    P=np.asarray(P,float); k=int(math.floor((np.mean(P[:,2]) if z is None else z)/TR)); a=ACU.setdefault('%s@%d'%(mat,k),[[],[],[],[],[],0]); C=np.asarray(C,float); C=np.c_[C,np.ones(len(C))] if C.shape[1]==3 else C
    a[0].append(P); a[1].append(np.asarray(N,float)); a[2].append(np.asarray(U,float)); a[3].append(C); a[4].append(np.asarray(I)+a[5]); a[5]+=len(P)
class O:
    """obrador: origen y hacia dónde mira la fachada; x a la derecha de quien la mira, z hacia él"""
    def __init__(s,x,y,z,ang=0.,tono=1.): s.o=np.array([x,y,z],float); c,q=math.cos(ang),math.sin(ang); s.ez=np.array([q,0,-c]); s.ex=np.array([-c,0,-q]); s.ey=np.array([0,1.,0]); s.t=tono
    def w(s,p): return s.o+s.ex*p[0]+s.ey*p[1]+s.ez*p[2]
    def cara(s,mat,P,uv=None,col=(1,1,1),esc=.25,luzz=None,osc=None):
        """polígono convexo; se ve por el lado antihorario"""
        W=np.array([s.w(p) for p in P]); n=np.cross(W[1]-W[0],W[2]-W[0]); l=np.linalg.norm(n)
        if l<1e-9: 
            n=np.cross(W[2]-W[0],W[3]-W[0]); l=np.linalg.norm(n)+1e-9
        n/=l
        if uv is None:
            if abs(n[1])>.8: uv=[(q[0]*esc,q[2]*esc) for q in P]
            else: t=np.cross([0,1,0],n); t/=np.linalg.norm(t); b=np.cross(n,t); uv=[(np.dot(q,t)*esc,-np.dot(q,b)*esc) for q in W]
        L=(luz(n) if luzz is None else np.array(luzz))*np.array(col)*s.t; C=np.array([L*(1 if osc is None else osc[i]) for i in range(len(P))]); mete(mat,W,[n]*len(P),uv,C,[[0,i+1,i] for i in range(1,len(P)-1)],s.o[2])
    def caja(s,mat,x0,x1,y0,y1,z0,z1,col=(1,1,1),caras='fbldrt',esc=.25,uv=None,osc=None):
        F=dict(f=[(x0,y0,z1),(x1,y0,z1),(x1,y1,z1),(x0,y1,z1)],b=[(x1,y0,z0),(x0,y0,z0),(x0,y1,z0),(x1,y1,z0)],l=[(x0,y0,z0),(x0,y0,z1),(x0,y1,z1),(x0,y1,z0)],r=[(x1,y0,z1),(x1,y0,z0),(x1,y1,z0),(x1,y1,z1)],t=[(x0,y1,z1),(x1,y1,z1),(x1,y1,z0),(x0,y1,z0)],d=[(x0,y0,z0),(x1,y0,z0),(x1,y0,z1),(x0,y0,z1)])
        for k in caras: s.cara(mat,F[k],uv,col,esc,None,osc)
    def cel(s,nom,x0,x1,y0,y1,z,col=(1,1,1),luzz=None,rep=None,ex=None):
        """trozo del atlas de cara al que mira"""
        a,b,c,d=UV[nom]; s.cara('cosas',[(x0,y0,z),(x1,y0,z),(x1,y1,z),(x0,y1,z)],[(a,d),(c,d),(c,b),(a,b)],col,luzz=luzz)
    def cel4(s,nom,P,col=(1,1,1),luzz=None,mat='cosas'):
        a,b,c,d=UV[nom]; s.cara(mat,P,[(a,d),(c,d),(c,b),(a,b)],col,luzz=luzz)
    def tubo(s,mat,a,b,r0,r1=None,n=8,col=(1,1,1),tapa=False,esc=.25):
        r1=r0 if r1 is None else r1; A,B_=s.w(a),s.w(b); e=B_-A; l=np.linalg.norm(e); e/=l; u=np.cross(e,[0,0,1.] if abs(e[2])<.9 else [1.,0,0]); u/=np.linalg.norm(u); v=np.cross(e,u); P,N,U,C,I=[],[],[],[],[]
        for i in range(n+1):
            q=2*math.pi*i/n; m=u*math.cos(q)+v*math.sin(q); c=luz(m)*np.array(col)*s.t
            for k,(p,r) in enumerate(((A,r0),(B_,r1))): P.append(p+m*r); N.append(m); U.append((i/n*2*math.pi*r0*esc,k*l*esc)); C.append(c)
            if i<n: j=i*2; I+= [[j,j+2,j+1],[j+1,j+2,j+3]]
        mete(mat,P,N,U,C,I,s.o[2])
        if tapa: mete(mat,[B_]+[P[i*2+1] for i in range(n+1)],[e]*(n+2),[(0,0)]*(n+2),[luz(e)*np.array(col)]*(n+2),[[0,i+2,i+1] for i in range(n)],s.o[2])
    def tejado(s,x0,x1,z0,z1,y,al,mat='kawara',vuelo=.9,sube=.35,cum='x',col=(1,1,1),testero='yeso',grueso=.16):
        """dos aguas con caída curva; la cumbrera corre a lo largo de x"""
        zc=(z0+z1)/2; X0,X1=x0-vuelo*.6,x1+vuelo*.6; N=5
        for sg in(1,-1):
            ze=(z1 if sg>0 else z0)+sg*vuelo; f=lambda t:(zc+(ze-zc)*t,y+al*(1-t)**1.35-vuelo*.18*t)
            for i in range(N):
                a,b=f(i/N),f((i+1)/N); q=[(X0,b[1],b[0]),(X1,b[1],b[0]),(X1,a[1],a[0]),(X0,a[1],a[0])]; la=(X1-X0)*.28; h0,h1=[abs(ze-zc)*(t)*.36 for t in(i/N,(i+1)/N)]; uv=[(0,h1),(la,h1),(la,h0),(0,h0)]
                if sg<0: q=[q[1],q[0],q[3],q[2]]; uv=[uv[1],uv[0],uv[3],uv[2]]
                s.cara(mat,q,uv,col)
            e=f(1); q=[(X0,e[1]-grueso,e[0]),(X1,e[1]-grueso,e[0]),(X1,e[1],e[0]),(X0,e[1],e[0])]; s.cara('madera',q if sg>0 else [q[1],q[0],q[3],q[2]],None,(.75,.7,.7)); 
            u=[(X0,e[1]-grueso,e[0]),(X0,y+al*.04-grueso,zc+(ze-zc)*.55),(X1,y+al*.04-grueso,zc+(ze-zc)*.55),(X1,e[1]-grueso,e[0])]; s.cara('madera',u if sg>0 else u[::-1],None,(.6,.55,.6),luzz=(.5,.48,.6))
        for x,sg in((X0,-1),(X1,1)):          # canto y testero
            T=[f(i/N) for i in range(N+1)]
            for zz_ in(1,-1):
                for i in range(N): a,b=T[i],T[i+1]; A,B_=zc+(a[0]-zc)*zz_*1.,zc+(b[0]-zc)*zz_; q=[(x,b[1]-.24,B_),(x,a[1]-.24,A),(x,a[1]+.03,A),(x,b[1]+.03,B_)]; s.cara('madera',q if sg*zz_<0 else q[::-1],None,(1.1,1.0,.95))
            xi=x0 if sg<0 else x1; q=[(xi,y-.05,z1),(xi,y-.05,z0),(xi,y+al*.93,zc)]; s.cara(testero,q if sg>0 else [q[1],q[0],q[2]],None,(1,1,1))
        s.caja(mat,X0-.05,X1+.05,y+al-.08,y+al+.26,zc-.2,zc+.2,(.8,.8,.86),'fblrt'); [s.caja(mat,x-.18,x+.18,y+al-.1,y+al+.62,zc-.26,zc+.26,(.7,.7,.78),'fblrt') for x in(X0,X1)]
    def alero(s,x0,x1,z0,z1,y0,y1,mat='kawara',col=(1,1,1)):
        """tejadillo de una sola agua: baja de (z0,y0) a (z1,y1)"""
        s.cara(mat,[(x0,y1,z1),(x1,y1,z1),(x1,y0,z0),(x0,y0,z0)],[(0,.6),((x1-x0)*.28,.6),((x1-x0)*.28,0),(0,0)],col); s.cara('madera',[(x0,y1-.14,z1),(x1,y1-.14,z1),(x1,y1,z1),(x0,y1,z1)],None,(.8,.75,.75)); s.cara('madera',[(x0,y0-.14,z0),(x1,y0-.14,z0),(x1,y1-.14,z1),(x0,y1-.14,z1)],luzz=(.42,.40,.52))
        for x,q in((x0,1),(x1,-1)): p=[(x,y0-.14,z0),(x,y1-.14,z1),(x,y1,z1),(x,y0,z0)]; s.cara('madera',p if q>0 else p[::-1],None,(.9,.85,.85))
    def cuatro(s,x0,x1,z0,z1,y,al,vuelo,cum=.0,mat='kawara',punta=.9,col=(1,1,1)):
        """tejado de templo: cuatro aguas, faldón curvo y puntas que se levantan. cum = medio largo de la cumbrera"""
        xc,zc=(x0+x1)/2,(z0+z1)/2; ax,az=(x1-x0)/2+vuelo,(z1-z0)/2+vuelo; N,M=5,8
        def p(cara,u,t):
            e=y+al*(1-t)**1.7+punta*(abs(u)**4)*t**3; 
            if cara<2: sg=1 if cara==0 else -1; return (xc+sg*u*(cum+(ax-cum)*t),e,zc+sg*az*t+(0))
            sg=1 if cara==2 else -1; return (xc+sg*(cum+(ax-cum)*t),e,zc-sg*u*az*t)
        for c in range(4):
            la=(ax if c<2 else az)*.28
            for i in range(N):
                for j in range(M):
                    u0,u1=j/M*2-1,(j+1)/M*2-1; t0,t1=i/N,(i+1)/N; q=[p(c,u0,t1),p(c,u1,t1),p(c,u1,t0),p(c,u0,t0)]; s.cara(mat,q,[(u0*la,t1*az*.36),(u1*la,t1*az*.36),(u1*la,t0*az*.36),(u0*la,t0*az*.36)],col)
            for j in range(M):
                u0,u1=j/M*2-1,(j+1)/M*2-1; a,b=p(c,u0,1),p(c,u1,1); g=lambda q,dy,k=1.:(xc+(q[0]-xc)*k,q[1]+dy,zc+(q[2]-zc)*k); s.cara('laca',[g(a,-.28),g(b,-.28),b,a],None,(1,1,1)); s.cara('madera',[g(a,-.4,.62),g(b,-.4,.62),g(b,-.28),g(a,-.28)],luzz=(.55,.42,.46))
        if cum>0: s.caja(mat,xc-cum-.3,xc+cum+.3,y+al-.15,y+al+.5,zc-.3,zc+.3,(.8,.8,.86),'fblrt'); [s.caja(mat,xc+q*(cum+.2)-.3,xc+q*(cum+.2)+.3,y+al-.1,y+al+1.3,zc-.4,zc+.4,(.72,.72,.8),'fblrt') for q in(-1,1)]
BER=(1.,1.,1.)
def som(x0,x1,z0,z1,a=.42,dx=-3.,dz=2.):
    """sombra tumbada en el suelo"""
    for k in range(max(1,int((z1-z0)/6))):
        n=max(1,int((z1-z0)/6)); a0,a1=z0+(z1-z0)*k/n,z0+(z1-z0)*(k+1)/n; P=[(x0+dx,a0+dz),(x1,a0+dz),(x1,a1+dz),(x0+dx,a1+dz)]; mete('sombra',[(p[0],float(H(p[0],p[1]))+.06,p[1]) for p in P],[(0,1,0)]*4,[(0,0)]*4,[(.20,.18,.42,0 if i in(0,3) else a) for i in range(4)],[[0,1,2],[0,2,3]])
# ---------------- árboles y matas: láminas que miran a la cámara
CEL={'abeto0':('arboles',0,0,4,2),'abeto1':('arboles',1,0,4,2),'abeto2':('arboles',2,0,4,2),'abeto3':('arboles',3,0,4,2),'bambu0':('arboles',0,1,4,2),'bambu1':('arboles',1,1,4,2),'pino':('arboles',2,1,4,2),'abeto4':('arboles',3,1,4,2),'cerezo0':('copas',0,0,2,2),'cerezo1':('copas',1,0,2,2),'roble':('copas',0,1,2,2),'arce':('copas',1,1,2,2)}
for i,n in enumerate(('flores','hierba','arroz','girasol','susuki','hortensia','te','flores2')): CEL[n]=('matas',i%2,i//2,2,4)
def arbol(tipo,x,z,h,y=None,an=None,tono=(1,1,1),hunde=.03):
    m,i,j,a,b=CEL[tipo]; as_={'arboles':.5,'copas':1.,'matas':4.}[m]; w=h*as_ if an is None else an; y=float(H(x,z)) if y is None else y; e=.004; u0,u1,v0,v1=(i+e)/a,(i+1-e)/a,(j+e)/b,(j+1-e)/b
    if R.random()<.5: u0,u1=u1,u0
    b_=y-h*hunde; mete(m,[(x,b_,z)]*4,[(-w/2,0,0),(w/2,0,0),(w/2,h,0),(-w/2,h,0)],[(u0,v1),(u1,v1),(u1,v0),(u0,v0)],[tuple(tono)+(R.random(),)]*4,[[0,1,2],[0,2,3]])
def libre(x,z,r=0): return not any(a-r<x<b+r and c-r<z<d+r for a,b,c,d in OCU)
OCU=[]
# ============================================================ suelo y calzada
XS=[10,11.5,13.5,16,19,23,28,34,42,52,65,82,104,132,168,215,280,360,470,620,900]; XS=[-q for q in XS[::-1]]+XS
def suelo():
    Z=np.arange(-140,7601,10.); X=np.array(XS); GX,GZ=np.meshgrid(X,Z); Y=H(GX,GZ); e=2.; nx=(H(GX-e,GZ)-H(GX+e,GZ))/(2*e); nz=(H(GX,GZ-e)-H(GX,GZ+e))/(2*e); N=np.dstack([nx,np.ones_like(nx),nz]); N/=np.linalg.norm(N,axis=2)[...,None]
    k=ss(-.05,.55,(N*SOL).sum(2))[...,None]; C=np.array([.60,.66,.82])*(1-k)+np.array([1.08,1.05,.92])*k; t=ruido(GX,GZ,46)[...,None]; C=C*(1+t*np.array([.16,.08,-.05])); roca=ss(.80,.62,N[...,1]); roca=np.maximum(roca,ss(8,60,yr(GZ)-Y)*garganta(GZ))
    # arena de la playa
    ar=ss(6330,6450,GZ)*(ss(-9,-5,Y-yr(GZ))+.0); C=C*(1-ar[...,None])+np.array([1.9,1.35,1.75])*ar[...,None]
    C=np.dstack([C,roca]); n=len(X)
    for i in range(len(Z)-1):
        if abs(Z[i]%200)<1e-6 or i==0: i0=i; 
        if (Z[i+1])%200<1e-6 or i==len(Z)-2:
            i1=i+1; q=slice(i0,i1+1); P=np.dstack([GX[q],Y[q],GZ[q]]).reshape(-1,3); I=[]
            for a in range(i1-i0):
                for b in range(n-1):
                    if X[b]==-10: continue
                    o=a*n+b; I+=[[o,o+1,o+n+1],[o,o+n+1,o+n]]
            mete('suelo',P,N[q].reshape(-1,3),P[:,[0,2]],C[q].reshape(-1,4),I,(Z[i0]+Z[i1])/2)
def calzada():
    Z=np.arange(-120,FIN+1,5.); X=np.array([-10,-6,-2,2,6,10.])
    gris=lambda z:float(ss(1230,1330,z)*(1-ss(1900,2000,z))); som_=lambda z:float(max(ss(480,560,z)*(1-ss(1150,1190,z))*(1-.75*ss(640,690,z)*(1-ss(850,890,z))),.8*ss(4640,4700,z)*(1-ss(5280,5330,z)),.35*ss(150,220,z)*(1-ss(380,440,z)),.7*ss(3990,4020,z)*(1-ss(4560,4590,z))))
    for a in range(0,len(Z)-1,10):
        q=Z[a:a+11]; P,C=[],[]
        for z in q:
            y=float(yr(z)); dy=float(yr(z+3)-yr(z-3))/6; g=gris(z); lu=1.03-.9*dy if dy>0 else 1.03-.55*dy; q_=float(ss(1960,2060,z)); c=((np.array([1.06,1.04,1.10])*(1-q_)+np.array([1.05,1.04,1.04])*q_)*(1-g)+np.array([.80,.80,.84])*g)*min(1.18,max(.8,lu))
            if 3505<z<3895: c=c*np.array([.95,.93,.93])
            for x in X: P.append((x,y,z)); C.append(tuple(c*(1-.05*(abs(x)>9)))+(som_(z),))
        n=len(X); I=[[i*n+j,i*n+j+1,i*n+n+j+1] for i in range(len(q)-1) for j in range(n-1)]+[[i*n+j,i*n+n+j+1,i*n+n+j] for i in range(len(q)-1) for j in range(n-1)]; mete('calzada',P,[(0,1,0)]*len(P),[(p[0],p[2]) for p in P],C,I)
    def raya(x0,x1,z0,z1,c=(1.25,1.25,1.28)):
        m=max(1,int((z1-z0)/5)); v=np.linspace(z0,z1,m+1); P=[(x,float(yr(z))+.035,z) for z in v for x in(x0,x1)]; mete('liso',P,[(0,1,0)]*len(P),[(0,0)]*len(P),[c]*len(P),[[i*2,i*2+1,i*2+3] for i in range(m)]+[[i*2,i*2+3,i*2+2] for i in range(m)])
    for z in np.arange(40,META,50.): [raya(s*9.45-.12,s*9.45+.12,z,z+50,(1.1,1.1,1.16)) for s in(-1,1)]
    for z in np.arange(40,META,20.):
        if 520<z<1180: continue
        raya(-.16,.16,z,z+10); 
        if not 1230<z<1960: [raya(s*4.9-.08,s*4.9+.08,z+4,z+9,(1.0,1.0,1.08)) for s in(-1,1)]
    # cenefa de salida y de meta
    for zc in(16.,META):
        for i in range(20):
            for j in range(3): c=(1.2,1.2,1.2) if (i+j)%2 else (.16,.15,.22); raya(-10+i,-9+i,zc+j*1.2,zc+(j+1)*1.2,c)
# ============================================================ piezas sueltas
def valla(z0,z1,sg,x=13.4,tipo='metal'):
    for z in np.arange(z0,z1,20.):
        a=min(z+20,z1); n=5; v=np.linspace(z,a,n)
        def cinta(y0,y1,xx,mat,c,dos=True):
            P=[(sg*xx,float(yr(q))+y,q) for q in v for y in(y0,y1)]; nn=(-sg,0,0); L=luz(np.array([-sg,.1,-.5]))*np.array(c); I=[[i*2,i*2+1,i*2+3] for i in range(n-1)]+[[i*2,i*2+3,i*2+2] for i in range(n-1)]; I=I+[t[::-1] for t in I]; mete(mat,P,[nn]*len(P),[(p[2]*.25,p[1]*.25) for p in P],[L*(1.06 if i%2 else .82) for i in range(len(P))],I)
        if tipo=='metal':
            cinta(.42,.60,x,'liso',(.98,.98,1.0)); cinta(.60,.66,x+.05,'liso',(.58,.60,.72)); cinta(.66,.84,x,'liso',(1.,1.,1.02))
            for q in np.arange(z,a-.1,4.): O(sg*(x+.1),float(yr(q)),q).caja('liso',-.07,.07,-.3,.82,-.07,.07,(.86,.88,.94),'fblr')
        elif tipo=='madera':
            cinta(.40,.56,x,'madera',(1.5,1.35,1.2)); cinta(.86,1.02,x,'madera',(1.5,1.35,1.2))
            for q in np.arange(z,a-.1,3.4): O(sg*(x+.1),float(yr(q)),q).tubo('madera',(0,-.3,0),(0,1.15,0),.10,.10,6,(1.5,1.35,1.2),True)
        elif tipo=='rojo':
            cinta(.1,.22,x,'laca',(1,1,1)); cinta(.62,.74,x,'laca',(1,1,1)); cinta(1.12,1.3,x,'laca',(1.05,1.05,1.05))
            for q in np.arange(z,a-.1,2.5): o=O(sg*x,float(yr(q)),q); o.caja('laca',-.11,.11,0,1.42,-.11,.11,(1,1,1),'fblr'); o.caja('oro',-.15,.15,1.42,1.62,-.15,.15,(1,1,1),'fblrt')
        elif tipo=='piedra':
            o=O(0,0,0); 
            for i in range(n-1):
                q0,q1=v[i],v[i+1]; y0,y1=float(yr(q0)),float(yr(q1)); f=O(0,0,(q0+q1)/2); X=lambda d:-sg*0+d
                for (p,c) in(([(-(sg*x),y0-.3,-(q0-f.o[2])),(-(sg*x),y1-.3,-(q1-f.o[2])),(-(sg*x),y1+1.,-(q1-f.o[2])),(-(sg*x),y0+1.,-(q0-f.o[2]))],1),([(-(sg*x),y0+1.,-(q0-f.o[2])),(-(sg*x),y1+1.,-(q1-f.o[2])),(-(sg*(x+.7)),y1+1.,-(q1-f.o[2])),(-(sg*(x+.7)),y0+1.,-(q0-f.o[2]))],1.1)): f.cara('sillares',p if sg<0 else p[::-1],None,(c,c,c),.3)
def torii(z,an,al,x=0,g=.55,col='laca',placa=True,y=None):
    o=O(x,float(yr(z)) if y is None else y,z); s=al/9.
    for q in(-1,1):
        o.tubo(col,(q*an,-.5,0),(q*(an-.35*s),al*.93,0),g,g*.88,12); o.tubo('negro',(q*an,-.6,0),(q*an,al*.09,0),g*1.22,g*1.22,12,tapa=True)
    o.caja(col,-an-1.5*s,an+1.5*s,al*.70,al*.70+.62*s,-g*.55,g*.55)
    N=10; X=[(i/N*2-1)*(an+2.6*s) for i in range(N+1)]; f=lambda u:al*.93+.9*s*abs(u/(an+2.6*s))**2.6
    for i in range(N):
        a,b=X[i],X[i+1]; ya,yb=f(a),f(b)
        for (y0,y1,zz_,m) in((0,.62*s,g*.75,col),(.62*s,1.0*s,g*1.05,'negro')):
            o.cara(m,[(a,ya+y0,zz_),(b,yb+y0,zz_),(b,yb+y1,zz_),(a,ya+y1,zz_)]); o.cara(m,[(b,yb+y0,-zz_),(a,ya+y0,-zz_),(a,ya+y1,-zz_),(b,yb+y1,-zz_)]); o.cara(m,[(a,ya+y0,-zz_),(b,yb+y0,-zz_),(b,yb+y0,zz_),(a,ya+y0,zz_)]); o.cara(m,[(a,ya+y1,zz_),(b,yb+y1,zz_),(b,yb+y1,-zz_),(a,ya+y1,-zz_)])
    for q in(0,N): a=X[q]; o.caja(col,a-.05,a+.05,f(a),f(a)+1.*s,-g,g,(1,1,1),'lr')
    if placa: o.caja('negro',-1.*s,1.*s,al*.755,al*.93,g*.3,g*.62,(1.2,1,1),'fblrd'); o.cel('placa',-.92*s,.92*s,al*.76,al*.925,g*.64,luzz=(1.05,1.05,1.05))
def farola(x,z,sg,h=6.5):
    o=O(x,float(H(x,z)),z); o.tubo('liso',(0,-.3,0),(0,h,0),.11,.08,7,(.56,.62,.72)); o.tubo('liso',(0,h-.1,0),(sg*1.8,h+.35,0),.06,.05,6,(.56,.62,.72)); o.caja('liso',sg*1.8-.4,sg*1.8+.4,h+.25,h+.45,-.18,.18,(.9,.92,.96))
def poste(x,z,h=10.5):
    o=O(x,float(H(x,z)),z); o.tubo('liso',(0,-.5,0),(0,h,0),.19,.13,8,(.70,.68,.70),True)
    for y,w in((h-.5,1.3),(h-1.5,1.1)): o.caja('madera',-w,w,y-.07,y+.07,-.08,.08,(1.1,1,1)); [o.tubo('liso',(q*w*.85,y+.05,0),(q*w*.85,y+.32,0),.07,.05,6,(.96,.97,1.)) for q in(-1,-.4,.4,1)]
    o.tubo('liso',(.45,h-3.4,0),(.45,h-2.3,0),.32,.32,9,(.66,.70,.76),True); return [(x-q*w*.85,o.o[1]+y+.32,z) for y,w in((h-.5,1.3),(h-1.5,1.1)) for q in(-1,.4,1)]
def cable(a,b,cae=.9,g=.045,c=(.14,.14,.2)):
    n=7; P=[]
    for i in range(n+1): t=i/n; p=np.array(a)*(1-t)+np.array(b)*t; p[1]-=cae*4*t*(1-t); P+= [p+(0,g,0),p-(0,g,0)]
    I=[[i*2,i*2+1,i*2+3] for i in range(n)]+[[i*2,i*2+3,i*2+2] for i in range(n)]; mete('liso',P,[(0,1,0)]*len(P),[(0,0)]*len(P),[c]*len(P),I+[t[::-1] for t in I])
def tendido(x,z0,z1,p=46):
    a=None
    for z in np.arange(z0,z1,p):
        b=poste(x,z)
        if a: [cable(q,w) for q,w in zip(a,b)]
        a=b
def guirnalda(z,h=7.4,an=14.2,n=11,cel='farol'):
    y=float(yr(z)); cable((an,y+h,z),(-an,y+h,z),1.1)
    for i in range(n): t=(i+.5)/n; o=O(an*(1-2*t),y+h-1.1*4*t*(1-t)-.95,z); o.cel(cel,-.34,.34,0,.95,0,luzz=(1.15,1.1,1.05)); 
def nobori(x,z,k,h=3.6):
    y=float(H(x,z)); a,b,c,d=UV['nobori%d'%k]; P=[(x,y+.5,z),(x-.95*np.sign(x),y+.5,z-.12),(x-.95*np.sign(x),y+h,z-.12),(x,y+h,z)]; s_=1 if x<0 else -1; u=[(a,d),(c,d),(c,b),(a,b)]; u=u if x>0 else [(c,d),(a,d),(a,b),(c,b)]
    if x>0: pass
    I=[[0,1,2],[0,2,3]]; mete('tela',P,[(0,0,-1)]*4,u,[(1.06,1.05,1.04,q) for q in(0,1,1,0)],I+[t[::-1] for t in I]); O(x,y,z).tubo('liso',(0,0,0),(0,h+.2,0),.04,.03,5,(.9,.9,.95))
def roca(x,z,s,sem,y=None,ap=.75):
    r=np.random.default_rng(sem); n,m=9,6; y=float(H(x,z)) if y is None else y; V=[]
    for j in range(m+1):
        f=j/m*math.pi/2
        for i in range(n): a=i/n*2*math.pi; q=1+.34*(r.random()-.5)*(1 if j<m else 0); V.append(np.array([math.cos(a)*math.cos(f)*s*q,math.sin(f)*s*ap*q-s*.18,math.sin(a)*math.cos(f)*s*q*.85]))
    for j in range(m):
        for i in range(n):
            q=[V[j*n+i],V[j*n+(i+1)%n],V[(j+1)*n+(i+1)%n],V[(j+1)*n+i]]
            for t in((0,1,2),(0,2,3)):
                P=np.array([q[k] for k in t]); nn=np.cross(P[2]-P[0],P[1]-P[0]); l=np.linalg.norm(nn)
                if l<1e-6: continue
                nn/=l; c=luz(nn)*(1.0+.12*(r.random()-.5)); mete('roca',P+np.array([x,y,z]),[nn]*3,[(p[0]*.16+p[1]*.05,p[1]*.18+p[2]*.12) for p in P],[c]*3,[[0,2,1]],z)
    som(x-s,x+s*.3,z-s*.7,z+s*.6,.4,-s*.7,0)
# ============================================================ casas
def machiya(x,z,ang,w,d,sem,y=None):
    ang=-ang; r=random.Random(sem); y=float(H(x,z)) if y is None else y; o=O(x,y,z,ang,.96+.08*r.random()); pared=r.choice(('yeso','madera','yeso')); h1=3.0; h2=h1+r.uniform(2.5,3.1); cp=r.choice(((1,1,1),(1.0,.95,.86),(.92,.96,1.),(1,.88,.80))) if pared=='yeso' else r.choice(((1.1,1,1),(.8,.75,.8),(1.3,1.1,.95)))
    o.caja('sillares',-w/2,w/2,-2.5,.25,-d,0,(1,1,1),'flr'); o.caja(pared,-w/2,w/2,.25,h2,-d,-.12,cp,'lrb'); b=r.choice(('tienda0','tienda1','tienda2','tienda3','shoji','koshi'))
    o.cel(b,-w/2,w/2,.25,h1,-.12,luzz=(.98,.96,.98)); o.caja('madera',-w/2,w/2,h1,h2,-d,-.9,(1,1,1),''); a='alta1' if pared=='yeso' else 'alta0'; o.cel(a,-w/2,w/2,h1+.15,h2,-.55,luzz=(.95,.93,.98))
    for q in(-1,1): o.caja('madera',q*w/2-.12,q*w/2+.12,.1,h2,-.5,.02,(.9,.8,.8),'flr')
    o.alero(-w/2-.25,w/2+.25,-.6,1.35,h1+.62,h1-.02); o.tejado(-w/2,w/2,-d,-.5,h2,r.uniform(1.9,2.6),testero=pared if pared=='yeso' else 'yeso',col=r.choice(((1,1,1),(1,1,1),(.9,.95,1.1),(1.25,.86,.76))))
    for sg in(-1,1):
        X=sg*(w/2+.02); q=lambda z0,z1,y0,y1:([(X,y0,z1),(X,y0,z0),(X,y1,z0),(X,y1,z1)] if sg>0 else [(X,y0,z0),(X,y0,z1),(X,y1,z1),(X,y1,z0)])
        o.cel4('alta1' if pared=='yeso' else 'alta0',q(-d*.92,-d*.42,h1+.3,h2-.1),luzz=(.92,.90,.98)); o.cel4('koshi',q(-d*.40,-d*.12,.9,2.5),luzz=(.85,.82,.92)); o.cara('madera',q(-d+.05,-.1,h1-.05,h1+.2),None,(.8,.75,.75)); o.cara('madera',q(-d+.05,-.1,.2,.75),None,(.7,.65,.68))
    if b[0]!='k': o.cel('noren%d'%r.randrange(4),-w*.30,w*.30,h1-1.0,h1-.22,.32,luzz=(1,1,1))
    if r.random()<.75: o.caja('madera',-w*.34,w*.34,h1+.70,h1+1.72,.42,.5,(1,.9,.9),'lrtdb'); o.cel('cartel%d'%r.randrange(9),-w*.34,w*.34,h1+.70,h1+1.72,.52,luzz=(1.04,1.03,1.04))
    if r.random()<.6:
        k=r.randrange(8); q=r.choice((-1,1)); X=q*(w/2-.1); a_,b_,c_,d_=UV['vert%d'%k]
        for s1 in(1,-1): P=[(X,h1+.8,.1),(X,h1+.8,1.15),(X,h1+2.9,1.15),(X,h1+2.9,.1)]; u=[(a_,d_),(c_,d_),(c_,b_),(a_,b_)]; P=P if s1<0 else [P[1],P[0],P[3],P[2]]; o.cara('cosas',P,u,luzz=(1.05,1.03,1.03) if s1>0 else (.9,.88,.98))
    if r.random()<.5: [o.cel('farol' if r.random()<.6 else 'farol2',xx-.3,xx+.3,h1-1.05,h1-.2,.8,luzz=(1.15,1.1,1.05)) for xx in(-w*.42,w*.42)]
    if r.random()<.4: o.cel('maq%d'%r.randrange(2),w*.30,w*.30+1.05,.05,2.05,.55,luzz=(1.05,1.05,1.05)); o.caja('liso',w*.30,w*.30+1.05,.05,2.05,-.1,.54,(.9,.3,.3),'lrt')
    if r.random()<.5: n_=r.randrange(3,6); [o.tubo('barro',(xx,.0,.75),(xx,.36,.75),.16,.22,7) for xx in np.linspace(-w*.42,-w*.1,n_)]; 
    OCU.append((x-max(w,d)*.6-2,x+max(w,d)*.6+2,z-w/2,z+w/2))
def bloque(x,z,ang,w,d,sem,y=None):
    """casa de hormigón de los setenta, con escaparate, balcones y letrero en la azotea"""
    ang=-ang; r=random.Random(sem); y=float(H(x,z)) if y is None else y; o=O(x,y,z,ang); n=r.choice((2,3,3)); h=3.4+n*2.9; cp=r.choice(((.96,.92,.86),(.84,.92,.96),(1,.86,.76),(.90,.96,.84)))
    o.caja('yeso',-w/2,w/2,-2,h,-d,0,cp,'lrbt'); o.cel('tienda%d'%r.randrange(4),-w/2,w/2,.1,3.0,.0,luzz=(1,.98,1)); o.caja('yeso',-w/2,w/2,3.0,h,-d,0,cp,'f'); 
    for i,c in enumerate(((.92,.28,.24),(1,1,1))*6): a=w/12; o.cara('liso',[(-w/2+i*a,2.75,1.3),(-w/2+i*a+a,2.75,1.3),(-w/2+i*a+a,3.4,.02),(-w/2+i*a,3.4,.02)],None,c if sem%2 else (c[2]*.3+.1,c[1],c[0]) if i%2==0 else (1,1,1))
    for k in range(n):
        yy=3.7+k*2.9; o.caja('hormigon',-w/2+.2,w/2-.2,yy-.15,yy,0,1.05,(1.2,1.2,1.25)); 
        for q in np.arange(-w/2+.3,w/2-.2,.42): o.caja('liso',q-.03,q+.03,yy,yy+.95,.98,1.03,(.86,.9,.96),'fblr')
        o.caja('liso',-w/2+.2,w/2-.2,yy+.95,yy+1.03,.94,1.07,(.86,.9,.96)); 
        for q in range(3): xx=-w/2+w*(q+.5)/3; o.caja('liso',xx-w*.12,xx+w*.12,yy+.1,yy+2.1,0,.03,(.96,.98,1.),'lrt'); o.cara('liso',[(xx-w*.105,yy+.18,.04),(xx+w*.105,yy+.18,.04),(xx+w*.105,yy+2.,.04),(xx-w*.105,yy+2.,.04)],None,(1,1,1),luzz=(.26,.40,.58) if (q+k+sem)%3 else (1.05,.92,.66)); o.cara('liso',[(xx-w*.02,yy+.18,.045),(xx+w*.03,yy+.18,.045),(xx+w*.08,yy+2.,.045),(xx+w*.03,yy+2.,.045)],luzz=(.62,.80,.92))
        if r.random()<.7: P=-w/2+r.uniform(.6,w*.5); [o.cara('liso',[(P+j*.7,yy+.55,1.0),(P+j*.7+.55,yy+.55,1.0),(P+j*.7+.55,yy+1.45,1.0),(P+j*.7,yy+1.45,1.0)],None,r.choice(((1,1,1),(.95,.6,.6),(.6,.75,.98),(1,.92,.6)))) for j in range(4)]
    o.caja('hormigon',-w/2-.1,w/2+.1,h,h+.5,-d-.1,.1,(1.25,1.25,1.3)); 
    for sg in(-1,1):
        X=sg*(w/2+.03); q=lambda z0,z1,y0,y1:([(X,y0,z1),(X,y0,z0),(X,y1,z0),(X,y1,z1)] if sg>0 else [(X,y0,z0),(X,y0,z1),(X,y1,z1),(X,y1,z0)])
        for k in range(n-1):
            for z_ in(-d*.80,-d*.32): o.cara('liso',q(z_-.75,z_+.75,4.3+k*2.9,5.7+k*2.9),None,(1,1,1),luzz=(.95,.97,1.02)); o.cara('liso',[(p_[0]+sg*.02,p_[1],p_[2]) for p_ in q(z_-.65,z_+.65,4.4+k*2.9,5.6+k*2.9)],luzz=(.28,.42,.60) if (k+sem)%3 else (1.,.90,.66)); o.caja('hormigon',min(X,X+sg*.5),max(X,X+sg*.5),4.0+k*2.9,4.12+k*2.9,z_-.8,z_+.8,(1.2,1.2,1.25))
        o.cel4('cartel%d'%((sem+sg)%9),q(-d*.94,-d*.06,h-1.75,h-.25),luzz=(1.02,1.,1.02)); o.tubo('liso',(X+sg*.1,0,-d*.55),(X+sg*.1,h,-d*.55),.09,.09,6,(.7,.68,.72))
    if r.random()<.7:
        for q in(-w*.32,w*.32): o.tubo('liso',(q,h,-.6),(q,h+1.4,-.6),.06,.06,5,(.5,.5,.6))
        o.caja('liso',-w*.42,w*.42,h+1.0,h+3.1,-.75,-.55,(.5,.5,.6),'lrtdb'); o.cel('cartel%d'%r.randrange(9),-w*.42,w*.42,h+1.0,h+3.1,-.54,luzz=(1.05,1.04,1.05))
    else: o.tubo('liso',(w*.2,h+.9,-d*.5),(w*.2,h+2.6,-d*.5),1.,1.,12,(.72,.84,.92),True); [o.tubo('liso',(w*.2+a,h,-d*.5+b),(w*.2+a,h+.9,-d*.5+b),.07,.07,5,(.5,.5,.6)) for a in(-.7,.7) for b in(-.7,.7)]
    o.tubo('liso',(-w*.3,h,-d*.4),(-w*.3,h+3.4,-d*.4),.04,.03,5,(.4,.4,.5)); [o.caja('liso',-w*.3-.7+.1*k,-w*.3+.7-.1*k,h+2.4+.28*k,h+2.45+.28*k,-d*.4-.03,-d*.4+.03,(.4,.4,.5)) for k in range(4)]
    OCU.append((x-max(w,d)*.6-2,x+max(w,d)*.6+2,z-w/2,z+w/2))
def minka(x,z,ang,w,d,sem):
    """casa de labranza con techo de paja"""
    ang=-ang; r=random.Random(sem); y=float(H(x,z)); o=O(x,y,z,ang); o.caja('sillares',-w/2-.4,w/2+.4,-3,.5,-d-.4,.4,(1,1,1),'flrt'); o.caja('yeso',-w/2,w/2,.5,3.1,-d,0,(1,.98,.93)); 
    for q in np.linspace(-w/2,w/2,7): o.caja('madera',q-.1,q+.1,.5,3.1,-.02,.06,(.8,.7,.7),'flr')
    o.cel('shoji',-w*.33,w*.16,.6,2.8,.07,luzz=(1,1,1)); o.cel('koshi',w*.18,w*.48,.6,2.8,.07,luzz=(.95,.93,1)); o.caja('madera',-w/2,w*.2,.5,.72,.06,1.1,(1.2,1.1,1.),'flrt'); al=d*.86; X0,X1=-w/2-.9,w/2+.9; zc=-d/2; e=.75
    for sg in(1,-1):
        N=5; f=lambda t:(zc+sg*(d/2+1.2)*t,2.75+al*(1-t**1.15))
        for i in range(N): a,b=f(i/N),f((i+1)/N); q=[(X0,b[1],b[0]),(X1,b[1],b[0]),(X1,a[1],a[0]),(X0,a[1],a[0])]; q=q if sg>0 else [q[1],q[0],q[3],q[2]]; o.cara('paja',q,None,(1,1,1),.22)
        b=f(1); q=[(X0,b[1]-e,b[0]-sg*.3),(X1,b[1]-e,b[0]-sg*.3),(X1,b[1],b[0]),(X0,b[1],b[0])]; o.cara('paja',q if sg>0 else [q[1],q[0],q[3],q[2]],None,(.7,.62,.6),.3); q=[(X0,b[1]-e,b[0]-sg*.3),(X0,2.9,zc+sg*d*.4),(X1,2.9,zc+sg*d*.4),(X1,b[1]-e,b[0]-sg*.3)]; o.cara('paja',q if sg>0 else q[::-1],luzz=(.42,.38,.46))
    for X,sg in((X0,-1),(X1,1)): q=[(X,2.4,1.1),(X,2.4,-d-1.1),(X,2.75+al,zc)]; o.cara('paja',q if sg>0 else [q[1],q[0],q[2]],None,(.86,.8,.74),.3); q=[(X+sg*.03,3.6,.0-.9),(X+sg*.03,3.6,-d+.9),(X+sg*.03,2.75+al*.8,zc)]; o.cara('madera',q if sg>0 else [q[1],q[0],q[2]],None,(.8,.7,.7))
    o.caja('madera',X0-.3,X1+.3,2.75+al-.25,2.75+al+.2,zc-.45,zc+.45,(.9,.8,.8)); [o.caja('madera',q-.14,q+.14,2.75+al-.6,2.75+al+.65,zc-.75,zc+.75,(1.1,1,.95)) for q in np.linspace(X0+.4,X1-.4,7)]
    som(x-w*.5,x+w*.3,z-w*.5,z+w*.5,.45,-6,0); OCU.append((x-w*.75,x+w*.75,z-w*.75,z+w*.75))
def templo(x,z,ang,w,d,s=1.,y=None):
    ang=-ang; y=float(H(x,z))+.5 if y is None else y; o=O(x,y,z,ang); o.caja('sillares',-w*.66,w*.66,-7,1.4*s,-d*1.16,d*.16,(1,1,1),'flrt'); o.caja('yeso',-w/2,w/2,1.4*s,6.*s,-d,0,(1.05,1.03,1.)); 
    for k in range(6): o.caja('sillares',-w*.14,w*.14,-1.6+k*.0-.4,1.4*s-k*.28*s,d*.16+k*.42,d*.16+(k+1)*.42,(1.1,1.1,1.1),'flrt')
    for q in np.linspace(-w/2,w/2,8): o.tubo('laca',(q,1.4*s,.12),(q,6.*s,.12),.24*s,.24*s,9); o.tubo('laca',(q,1.4*s,-d-.12),(q,6*s,-d-.12),.24*s,.24*s,8)
    for q in np.linspace(-d,0,5): [o.tubo('laca',(k*w/2,1.4*s,q),(k*w/2,6.*s,q),.24*s,.24*s,8) for k in(-1,1)]
    for i in range(7): a=-w/2+w*i/7+.3; b=a+w/7-.6; o.cel('shoji' if i in(2,3,4) else 'koshi',a,b,1.6*s,4.7*s,.03,luzz=(1.02,1,1))
    o.caja('laca',-w/2-.3,w/2+.3,4.8*s,5.3*s,-d-.3,.3); o.caja('oro',-w/2-.35,w/2+.35,5.55*s,5.75*s,-d-.35,.35); o.caja('laca',-w/2-.9,w/2+.9,5.75*s,6.2*s,-d-.9,.9); o.caja('laca',-w*.6,w*.6,1.4*s,1.6*s,-d*1.1,d*.1,(1.1,1.1,1.1),'flrt')
    o.cuatro(-w/2,w/2,-d,0,6.1*s,5.6*s,2.9*s,w*.27,punta=1.5*s); OCU.append((x-w,x+w,z-w,z+w))
def pagoda(x,z,s=1.,n=5,y=None):
    y=float(H(x,z)) if y is None else y; o=O(x,y,z); w=4.6*s; o.caja('sillares',-w*1.5,w*1.5,-6,1.2*s,-w*1.5,w*1.5,(1,1,1),'flrt'); yy=1.2*s
    for k in range(n):
        q=w*(1-.105*k); h=3.7*s*(1-.05*k); o.caja('yeso',-q,q,yy,yy+h,-q,q,(1.05,1.03,1),'flrb'); 
        for a in np.linspace(-q,q,4):
            for b in(-1,1): o.tubo('laca',(a,yy,b*q),(a,yy+h,b*q),.16*s,.16*s,7); o.tubo('laca',(b*q,yy,a),(b*q,yy+h,a),.16*s,.16*s,7)
        o.cel('koshi',-q*.3,q*.3,yy+.3*s,yy+h*.72,q+.03,luzz=(1,1,1)); o.caja('laca',-q*1.22,q*1.22,yy,yy+.18*s,-q*1.22,q*1.22); [o.caja('laca',-q*1.2,q*1.2,yy+.7*s,yy+.8*s,b*q*1.2-.06,b*q*1.2+.06) for b in(-1,1)]; o.caja('oro',-q*1.04,q*1.04,yy+h*.80,yy+h*.86,-q*1.04,q*1.04); o.caja('laca',-q*1.12,q*1.12,yy+h*.86,yy+h,-q*1.12,q*1.12)
        o.cuatro(-q,q,-q,q,yy+h,1.7*s if k<n-1 else 3.*s,2.7*s*(1-.06*k),.0,punta=.8*s); yy+=h+.95*s
    yy+=1.9*s; o.tubo('oro',(0,yy-.8*s,0),(0,yy+7*s,0),.16*s,.05*s,7); [o.tubo('oro',(0,yy+(.6+.62*k)*s,0),(0,yy+(.74+.62*k)*s,0),(.75-.05*k)*s,(.75-.05*k)*s,12,tapa=True) for k in range(8)]
    som(x-w*1.4,x+w,z-w*1.4,z+w*1.4,.45,-9*s,0); OCU.append((x-w*2.2,x+w*2.2,z-w*2.2,z+w*2.2))
def linterna(x,z,s=1.):
    o=O(x,float(H(x,z)),z); c=(1.15,1.15,1.15); o.caja('hormigon',-.5*s,.5*s,-.3,.3*s,-.5*s,.5*s,c); o.tubo('hormigon',(0,.3*s,0),(0,1.5*s,0),.2*s,.16*s,8,c); o.caja('hormigon',-.42*s,.42*s,1.5*s,1.72*s,-.42*s,.42*s,c); o.caja('liso',-.28*s,.28*s,1.72*s,2.2*s,-.28*s,.28*s,(1.3,1.05,.6),'fblr'); o.cuatro(-.28*s,.28*s,-.28*s,.28*s,2.2*s,.5*s,.35*s,0,'hormigon',.12*s,c); o.tubo('hormigon',(0,2.65*s,0),(0,3.*s,0),.12*s,.03*s,6,c)
def camioneta(mat_c,o,cab):
    o.caja('liso',-.72,.72,.42,.62,-1.6,1.55,(.26,.26,.32)); o.caja('liso',-.74,.74,.62,1.02,-1.62,.42,cab,'flrbt'); o.caja('liso',-.66,.66,1.0,1.03,-1.55,.36,(.55,.58,.66),'t')
def carpas(x,z,h,n=3):
    y=float(H(x,z)); o=O(x,y,z); o.tubo('liso',(0,-.5,0),(0,h,0),.13,.07,7,(1.05,1.05,1.08)); [o.caja('oro',-.5,.5,h+.1,h+.14,-.05,.05) for _ in(0,)]; o.tubo('oro',(0,h,0),(0,h+.5,0),.22,.22,8,tapa=True)
    for k in range(n): koi(x,y+h-1.2-k*1.9,z,(5.6,4.6,3.7)[k%3],k%3)
def koi(x,y,z,l,k,dirx=-1.):
    a,b,c,d=UV['koi%d'%k]; n=8; P,U,C=[],[],[]; h=l*.25
    for i in range(n+1): t=i/n; [ (P.append((x+dirx*l*t,y+(h/2 if j else -h/2),z+.25*t)),U.append((a+(c-a)*t,b if j else d)),C.append((1.06,1.05,1.05,t))) for j in(0,1)]
    I=[[i*2,i*2+1,i*2+3] for i in range(n)]+[[i*2,i*2+3,i*2+2] for i in range(n)]; mete('tela',P,[(0,0,-1)]*len(P),U,C,I+[t[::-1] for t in I],z)
def bici(x,z,ang,c,y=100.):
    o=O(x,y,z,ang); r=.34
    for zc in(-.52,.52):
        for i in range(14): a,b=i/14*2*math.pi,(i+1)/14*2*math.pi; o.tubo('cochera',(0,r+math.cos(a)*r,zc+math.sin(a)*r),(0,r+math.cos(b)*r,zc+math.sin(b)*r),.024,.024,5,(.12,.12,.15)); 
        for i in range(8): a=i/8*2*math.pi; o.tubo('cochera',(0,r,zc),(0,r+math.cos(a)*r*.93,zc+math.sin(a)*r*.93),.005,.005,3,(.9,.95,1.))
    S=[((0,.34,-.52),(0,.84,-.20)),((0,.34,-.52),(0,.32,.04)),((0,.32,.04),(0,.84,-.20)),((0,.32,.04),(0,.80,.36)),((0,.80,-.18),(0,.84,.34)),((0,.86,.33),(0,.34,.52))]
    for a,b in S: o.tubo('cochera',a,b,.022,.022,6,c)
    o.tubo('cochera',(0,.8,-.2),(0,.98,-.24),.016,.016,5,(.2,.2,.25)); o.caja('cochera',-.09,.09,.97,1.03,-.40,-.10,(.16,.22,.34)); o.tubo('cochera',(-.30,1.02,.30),(.30,1.02,.30),.017,.017,5,(.14,.14,.18)); o.tubo('cochera',(0,.84,.34),(0,1.02,.30),.018,.018,5,(.7,.75,.8))
# ============================================================ la cochera
def cochera():
    y=100.; W=12.9; Z0,Z1=-104.,13.; h=8.2; m='cochera'; o=O(0,y,0)
    def p4(P,mat_uv,c,n): 
        P=np.array(P,float); mete(m+'|'+mat_uv[0],P,[n]*len(P),mat_uv[1],[c]*len(P),[[0,1,2],[0,2,3]],0.)
    for a in np.arange(Z0,Z1,13.):
        b=a+13
        for s in(-1,1):          # zócalo de hormigón y chapa acanalada
            q=[(s*W,y+1.5,a),(s*W,y+1.5,b),(s*W,y+h,b),(s*W,y+h,a)]; u=[(a*.23,0),(b*.23,0),(b*.23,-1.6),(a*.23,-1.6)]; q,u=(q,u) if s<0 else (q[::-1],u[::-1]); p4(q[::-1],('chapa',u[::-1]),(1,1,1),(-s,0,0))
            q=[(s*(W-.5),y,a),(s*(W-.5),y,b),(s*(W-.5),y+1.5,b),(s*(W-.5),y+1.5,a)]; u=[(a*.2,0),(b*.2,0),(b*.2,.3),(a*.2,.3)]; q,u=(q,u) if s<0 else (q[::-1],u[::-1]); p4(q[::-1],('hormigon',u[::-1]),(.95,.95,.80),(-s,0,0))
            q=[(s*(W-.5),y+1.5,a),(s*(W-.5),y+1.5,b),(s*W,y+1.5,b),(s*W,y+1.5,a)]; q=q if s<0 else q[::-1]; p4(q[::-1],('hormigon',[(0,0)]*4),(1.3,1.3,1.15),(0,1,0))
        for s in(-1,1):          # techo a dos aguas
            q=[(0,y+h+2.4,a),(0,y+h+2.4,b),(s*W,y+h,b),(s*W,y+h,a)]; u=[(0,a*.2),(0,b*.2),(2.4,b*.2),(2.4,a*.2)]; q,u=(q,u) if s>0 else (q[::-1],u[::-1]); p4(q,('chapa',[(v,t) for t,v in u]),(.55,.55,.55),(0,-1,0))
        # cercha
        for x0,y0,x1,y1,g in((-W,h-.1,W,h-.1,.16),(-W,h,0,h+2.3,.14),(0,h+2.3,W,h,.14),(0,h-.1,0,h+2.3,.10),(-W*.5,h-.1,-W*.25,h+1.7,.07),(-W*.5,h-.1,-W*.5,h+1.15,.07),(W*.5,h-.1,W*.25,h+1.7,.07),(W*.5,h-.1,W*.5,h+1.15,.07),(-W*.25,h+1.7,0,h-.1,.07),(W*.25,h+1.7,0,h-.1,.07)): O(0,y,b if b<Z1-1 else b-.6).tubo('cochera|liso',(-x0,y0,0),(-x1,y1,0),g,g,4,(.42,.44,.36))
        for s in(-1,1): O(s*(W-.15),y,b if b<Z1-1 else b-.6).caja('cochera|liso',-.16,.16,0,h,-.16,.16,(.5,.52,.42),'fblr')
        for s in(-1,1):          # lámparas de plato apagadas
            q=O(s*4.6,y,a+6.5); q.tubo('cochera|liso',(0,h-1.3,0),(0,h-.1,0),.03,.03,4,(.3,.3,.3)); q.tubo('cochera|liso',(0,h-1.7,0),(0,h-1.3,0),.55,.10,10,(.62,.66,.60)); q.tubo('cochera|liso',(0,h-1.86,0),(0,h-1.6,0),.16,.16,7,(1.2,1.2,1.1),True)
    # suelo, fondo y dintel
    for a in np.arange(Z0,Z1,9.): p4([(-W,y+.02,a),(-W,y+.02,a+9),(W,y+.02,a+9),(W,y+.02,a)],('hormigon',[(-W*.12,a*.12),(-W*.12,(a+9)*.12),(W*.12,(a+9)*.12),(W*.12,a*.12)]),(.86,.92,.72),(0,1,0))
    for q in(-8.,0.,8.): [p4([(q-.06,y+.04,a),(q-.06,y+.04,a+4),(q+.06,y+.04,a+4),(q+.06,y+.04,a)],('liso',[(0,0)]*4),(1.1,.95,.35),(0,1,0)) for a in np.arange(Z0+4,Z1-6,7.)]
    p4([(-W,y,Z0),(W,y,Z0),(W,y+h+2.4,Z0),(-W,y+h+2.4,Z0)],('chapa',[(-3,0),(3,0),(3,-2.4),(-3,-2.4)]),(.8,.8,.8),(0,0,1)); HP=7.3
    p4([(W,y+HP,Z1),(-W,y+HP,Z1),(-W,y+h+2.4,Z1),(W,y+h+2.4,Z1)],('chapa',[(-3,0),(3,0),(3,-.8),(-3,-.8)]),(.6,.6,.6),(0,0,-1))
    for s in(-1,1): p4([(s*W,y,Z1),(s*11.2,y,Z1),(s*11.2,y+HP,Z1),(s*W,y+HP,Z1)][::s],('chapa',[(0,0),(.4,0),(.4,-1.8),(0,-1.8)][::s]),(.7,.7,.7),(0,0,-1)); O(s*11.1,y,Z1-.2).caja('cochera|liso',-.18,.18,0,HP,-.2,.2,(.55,.56,.44),'fblr')
    # estanterías, bidones, ruedas, bicis y herramienta contra las paredes
    r=random.Random(2)
    for a in np.arange(Z0+6,Z1-9,8.2):
        for s in(-1,1):
            k=r.randrange(5); X=s*(W-1.35); q=O(X,y,a,math.pi/2*s)
            if k==0:
                for yy in(.1,1.1,2.1,3.0): q.caja('cochera|liso',-1.6,1.6,yy,yy+.07,-.4,.4,(.5,.36,.24))
                for xx in(-1.6,1.6): [q.caja('cochera|liso',xx-.05,xx+.05,0,3.2,zz_-.05,zz_+.05,(.4,.42,.5)) for zz_ in(-.38,.38)]
                for yy in(.17,1.17,2.17): xx=-1.4; 
                for yy in(.17,1.17,2.17):
                    xx=-1.45
                    while xx<1.2: w_=r.uniform(.25,.6); h_=r.uniform(.25,.7); q.caja('cochera|liso',xx,xx+w_,yy,yy+h_,-.3,.3,r.choice(((.7,.5,.3),(.75,.2,.16),(.2,.35,.6),(.8,.7,.3),(.3,.5,.36))),'flrt'); xx+=w_+.06
            elif k==1: [q.tubo('cochera|liso',(xx,0,zz_),(xx,.95,zz_),.32,.32,11,c_,True) for xx,zz_,c_ in((-.9,0,(.2,.36,.66)),(-.15,.1,(.72,.2,.16)),(.6,-.05,(.2,.36,.66)))]; q.tubo('cochera|liso',(-.5,.95,0),(-.5,1.9,0),.32,.32,11,(.8,.66,.22),True)
            elif k==2: [q.tubo('cochera|liso',(xx,.26*j,0),(xx,.26*j+.24,0),.42,.42,12,(.13,.13,.16),True) for xx in(-.9,.1) for j in range(4)]
            else: bici(X,a,.25*s,r.choice(((.86,.30,.28),(.82,.88,.92),(.24,.5,.8),(.9,.75,.25)))); bici(X-s*.1,a+1.6,.2*s,r.choice(((.86,.30,.28),(.82,.88,.92),(.3,.6,.4))))
    # la persiana, aparte: sube entera
    P,N,U,C,I=[],[],[],[],[]; n=26
    for i in range(n):
        y0,y1=HP*i/n,HP*(i+1)/n
        for (a,b,zz_,c) in((y0,y0+(y1-y0)*.62,0,1.),(y0+(y1-y0)*.62,y1,-.05,.5)):
            j=len(P); P+=[(11.2,a,zz_),(-11.2,a,zz_),(-11.2,b,zz_),(11.2,b,zz_)]; N+=[(0,0,-1)]*4; U+=[(0,0)]*4; c_=np.array([.62,.60,.40])*c; C+=[tuple(c_*.8),tuple(c_*.8),tuple(c_*1.1),tuple(c_*1.1)]; I+=[[j,j+1,j+2],[j,j+2,j+3]]; I+=[t[::-1] for t in I[-2:]]
    j=len(P); P+=[(11.2,0,.12),(-11.2,0,.12),(-11.2,HP,.12),(11.2,HP,.12)]; N+=[(0,0,-1)]*4; U+=[(0,0)]*4; C+=[(.2,.2,.14)]*4; I+=[[j,j+1,j+2],[j,j+2,j+3],[j,j+2,j+1],[j,j+3,j+2]]; SUEL['persiana']=(P,N,U,C,I); 
    # por fuera: nave con cubierta de chapa, letrero y farolillos
    f=O(0,y,Z1+.25,math.pi)          # la fachada mira a +z: se ve al mirar atrás
    f.caja('chapa',-W-.6,W+.6,HP,h+.4,-.3,0,(1.5,1.5,1.7),'flr'); f.cara('chapa',[(-W-.6,h+.4,0),(W+.6,h+.4,0),(0,h+3.1,0)],None,(1.5,1.5,1.7)); [f.caja('chapa',q*12.3-1.2,q*12.3+1.2,0,HP,-.3,0,(1.5,1.5,1.7),'flr') for q in(-1,1)]; f.cel('cartel2',-7,7,HP+.35,HP+2.2,.08,luzz=(1.05,1.05,1.05))
    for s in(-1,1):
        for a in np.arange(Z0,Z1,13.): P_=[(s*(W+.6),y-.4,a),(s*(W+.6),y-.4,a+13),(s*(W+.6),y+h,a+13),(s*(W+.6),y+h,a)]; c=luz(np.array([s,0,0]))*1.5; I_=[[0,1,2],[0,2,3]]; mete('chapa',P_,[(s,0,0)]*4,[(a*.23,0),((a+13)*.23,0),((a+13)*.23,1.8),(a*.23,1.8)],[c]*4,I_+[t[::-1] for t in I_]); P_=[(0,y+h+2.8,a),(0,y+h+2.8,a+13),(s*(W+1.6),y+h-.1,a+13),(s*(W+1.6),y+h-.1,a)]; c=luz(np.array([s*.2,1,0]))*np.array([.62,.9,1.0])*1.6; mete('chapa',P_,[(0,1,0)]*4,[(0,a*.2),(0,(a+13)*.2),(2.4,(a+13)*.2),(2.4,a*.2)],[c]*4,I_+[t[::-1] for t in I_])
SUEL={}
def monta():
    suelo(); calzada(); cochera()
    # ---- A: el alto de las cocheras (13–500)
    for z,s,k in((40,1,0),(40,-1,1),(66,1,2),(68,-1,0),(96,-1,2),(128,1,1),(158,-1,1),(188,1,0)):
        (machiya if k else bloque)(s*19.5,z,math.pi/2*s,11+k,9,int(z)*3+s)
    for z in np.arange(60,520,8.): [arbol(R.choice(('cerezo0','cerezo1','roble')),s*R.uniform(17,21),z+R.random()*4,R.uniform(8,11)) for s in(-1,1) if libre(s*19,z,3) and R.random()<.62]
    valla(24,540,1); valla(24,540,-1); tendido(-15.4,30,520); [farola(15,z,-1) for z in np.arange(60,520,60.)]
    o=O(-15.6,float(H(-15.6,250)),250); [o.tubo('liso',(q,-.5,0),(q,6.6,0),.12,.12,7,(.7,.72,.78)) for q in(-2.4,2.4)]; o.cel('ruta',-3.4,3.4,3.2,6.6,.14,luzz=(1.05,1.05,1.05)); o.caja('liso',-3.4,3.4,3.2,6.6,.0,.1,(.6,.62,.7),'blrtd')
    for z in(120,340,1330,5480): q=O(14.6,float(H(14.6,z)),z); q.tubo('liso',(0,-.3,0),(0,3.4,0),.06,.06,6,(.8,.8,.86)); q.cel('limite',-.62,.62,2.5,3.74,.08,luzz=(1.05,1.05,1.05))
    # ---- B: el bosque de abetos y el muro (540–1230), como en la captura
    for s in(-1,1):
        for z in np.arange(505,1235,4.2):
            for fila in range(7):
                if 684<z<862 and fila<2: continue
                if R.random()<(.20 if fila==0 else .30 if fila<3 else .42): continue
                x=16.8+fila*7.2+R.gauss(0,1.9)+(4 if 1010<z<1210 else 0); 
                if fila>4 and R.random()<.4: x+=R.uniform(10,60)
                t='abeto%d'%(R.choice((0,0,1,1,4)) if fila<2 and s>0 else R.choice((0,1,2,2,3,4)) if fila<3 else R.choice((2,3,3))); arbol(t,s*x,z+R.gauss(0,1.4),R.uniform(17,27)*(1+.04*fila),tono=(1,1,1) if fila<3 else (.86,.94,1.02))
    for z,s,k in((548,1,3.6),(553,1,2.4),(640,-1,2.2),(716,1,4.6),(722,1,3.0),(706,1,5.4),(745,-1,3.4),(812,1,3.6),(792,-1,2.8),(846,1,2.6),(968,-1,4.4),(1024,1,3.4),(1100,-1,3.6),(1168,1,4.2)): roca(s*(14.4+k*.75),z,k,int(z)); OCU.append((s*16-3,s*16+3,z-4,z+4))
    for x,z,h,t in((-15.6,935,30,'abeto2'),(-15.4,905,27,'abeto4'),(15.9,936,28,'abeto1'),(17,960,30,'abeto0'),(-15.8,980,29,'abeto1')): arbol(t,x,z,h)
    roca(17.2,908,5.2,908,ap=1.0); roca(15.0,914,2.2,914)
    for s in(-1,1): valla(1236,1960,s,tipo='metal')
    # ---- flores blancas en la orilla de toda la recta
    for z in np.arange(24,6400,1.9):
        if 3496<z<3904 or 2785<z<3340: continue
        for s in(-1,1):
            tipo='flores' if z<1300 or 4600<z else R.choice(('flores','hierba','hierba')); arbol(tipo,s*R.uniform(10.9,11.6),z+R.random(),R.uniform(.5,.8),an=R.uniform(1.8,2.6)); arbol(R.choice(('hierba','flores2','hierba')),s*R.uniform(12.1,15.6),z+R.random()*2,R.uniform(.7,1.15),an=R.uniform(2.,3.2))
            if R.random()<.33: arbol(R.choice(('hortensia','te','susuki','flores2') if not 540<z<1230 else ('te','flores2')),s*R.uniform(15.,18),z,R.uniform(1.3,2.),an=6.)
    # ---- C: el mirador del lago (1230–1980)
    for z,x,h,t in((1300,18,24,'abeto1'),(1303,22,28,'abeto0'),(1306,27,26,'abeto2'),(1310,19.5,18,'abeto0'),(1312,33,27,'abeto1'),(1318,25,24,'abeto2'),(1322,20,15,'abeto4'),(1330,30,24,'abeto3'),(1326,38,25,'abeto2'),(1340,18.5,14,'abeto4'),(1352,21,11,'abeto1')): arbol(t,x,z,h,y=float(yr(z))-1.5)
    for z in np.arange(1360,1980,9.):
        if R.random()<.38: arbol(R.choice(('abeto4','abeto2','pino','abeto0')),R.uniform(17,30),z,R.uniform(6,13))
        for q in range(4): arbol(R.choice(('abeto2','abeto3','abeto4','roble')),-R.uniform(20,150),z+R.random()*9,R.uniform(6,13),tono=(.92,.97,1.))
        for q in range(5): x=R.uniform(60,420); y=float(H(x,z)); (arbol('abeto%d'%R.choice((2,3)),x,z,R.uniform(9,15),tono=(.84,.93,1.05)) if y>LAGO+1 else None)
    for z,k in((1290,3.2),(1384,4.),(1520,5.),(1534,3.),(1690,4.4),(1840,3.6)): roca(-(16+k),z,k,int(z))
    # ---- D: los arrozales (1980–2760)
    for s in(-1,1): valla(1960,2770,s,tipo='madera')
    for z in np.arange(2015,2690,27.):
        for s in(-1,1):
            for a,b in((19.5,38),(40,61),(63.5,88),(91,122),(126,160)):
                if not libre(s*(a+b)/2,z+13,9): continue
                y=max(float(H(s*q,z+w)) for q in(a+1,(a+b)/2,b-1) for w in(3,13,23))+.16; za,zb=z+.8,z+26; seco=R.random()<.30
                P=[(s*a,y,za),(s*b,y,za),(s*b,y,zb),(s*a,y,zb)]; mete('arrozal' if not seco else 'verde',P,[(0,1,0)]*4,[(p[0]*.12,p[2]*.12) for p in P],[(1,1,1)]*4,[[0,1,2],[0,2,3]] if s<0 else [[0,2,1],[0,3,2]]); mete('arrozal' if not seco else 'verde',P,[(0,1,0)]*4,[(p[0]*.12,p[2]*.12) for p in P],[(1,1,1)]*4,[[0,2,1],[0,3,2]] if s<0 else [[0,1,2],[0,2,3]])
                c=O(0,0,0); 
                for x in np.linspace(a+.8,b-.8,2 if not seco else 2): pass
                for zz_ in np.arange(za+1.2,zb,2.1 if a<60 else 4.4): arbol('arroz',s*(a+b)/2,zz_,.85 if not seco else 1.15,y=y,an=b-a-1.,tono=(1,1,1) if not seco else (1.12,1.05,.72))
                for q,w in((a,1),(b,-1)):          # caballón de tierra
                    for xx in(s*q,): O(xx,y,(za+zb)/2).caja('verde',-.35,.35,-1.0,.30,-(zb-za)/2-.6,(zb-za)/2+.6,(1.0,1.02,.80),'lrt')
    for x,z,a,w in((48,2090,-.6,13),(-52,2170,.7,14),(66,2300,-.9,13),(-46,2400,.5,13),(52,2520,-.6,15),(-60,2600,.8,14)): 
        minka(x,z,(1.08+.2*a*a)*(1 if x>0 else -1),w,8.5,int(z)); [arbol(R.choice(('roble','cerezo1','pino','arce')),x+R.uniform(-13,13),z+R.uniform(10,16),R.uniform(8,13)) for _ in range(5)]
    for z,s in((2060,1),(2140,-1),(2215,1),(2330,-1),(2440,1),(2560,-1),(2655,1)): carpas(s*17.6,z,12.5)
    for zc in(2255,2480):          # la ristra de carpas que cruza por encima
        y=float(yr(zc))+15; [O(s*19,float(H(s*19,zc)),zc).tubo('liso',(0,-.5,0),(0,y+3-float(H(s*19,zc)),0),.2,.14,8,(1,1,1.05),True) for s in(-1,1)]; cable((19,y+3,zc),(-19,y+3,zc),2.4)
        for i in range(9): t=(i+.7)/9.6; koi(19-38*t+1.9,y+3-2.4*4*t*(1-t)-.6,zc+.1,3.9,i%3)
    tendido(-15.6,1990,2760); [arbol('susuki',s*R.uniform(16,18.4),z,R.uniform(1.6,2.3),an=6) for z in np.arange(1985,2760,7.) for s in(-1,1)]
    for z in np.arange(2000,2760,11.):
        for s in(-1,1): [arbol(R.choice(('abeto2','abeto3','roble','bambu0')),s*R.uniform(170,300),z+R.random()*9,R.uniform(11,19),tono=(.88,.95,1.02)) for _ in range(3)]
    # ---- E: el pueblo (2770–3340)
    torii(2778,12.6,15.5,g=.95); [linterna(s*15.,z,1.15) for z in(2770,2786) for s in(-1,1)]
    for s in(-1,1):
        z=2796.; i=0
        while z<3322:
            w=R.uniform(8.6,13.); 
            if not(3080<z+w/2<3112): (bloque if R.random()<.26 else machiya)(s*14.7,z+w/2,math.pi/2*s,w-.25,R.uniform(8,11),1000+i*7+(s>0)*500)
            z+=w+(.4 if R.random()<.8 else 3.); i+=1
        for z in np.arange(2800,3330,13.): [arbol(R.choice(('roble','cerezo0','pino','abeto2','arce')),s*R.uniform(30,110),z+R.random()*10,R.uniform(9,16)) for _ in range(3)]
    for z in np.arange(2810,3330,26.): guirnalda(z,cel='farol' if int(z/26)%3 else 'farol2')
    for z in np.arange(2800,3335,17.): [nobori(s*13.2,z+R.random()*4,R.randrange(4)) for s in(-1,1) if R.random()<.6]
    tendido(13.6,2792,3340,38); pagoda(-64,3150,1.25); templo(62,3110,-math.pi/2*.0+math.pi/2,22,14,1.15); [torii(3096,3.4,6.2,x=s*17,g=.3,placa=False) for s in(1,)]
    for k in range(3): machiya(-(40+k*13),3010+k*30,-.5-math.pi/2*.5,11,9,77+k); machiya(44+k*14,2930+k*26,.6,11,9,87+k)
    for z in np.arange(2790,3340,10.):
        y0,y1=float(yr(z)),float(yr(z+10))
        for s in(-1,1):
            for a,b,m,c in((10.05,10.4,'hormigon',1.5),(10.4,15.6,'sillares',1.28)): P=[(s*a,y0+.10,z),(s*b,y0+.10,z),(s*b,y1+.10,z+10),(s*a,y1+.10,z+10)]; I=[[0,1,2],[0,2,3]]; mete(m,P,[(0,1,0)]*4,[(p[0]*.42,p[2]*.42) for p in P],[(c,c*.98,c)]*4,I+[t[::-1] for t in I])
    # ---- F: el puente rojo (3480–3920)
    for s in(-1,1): valla(3340,3492,s,tipo='piedra'); valla(3492,3908,s,11.8,'rojo'); valla(3908,4000,s,tipo='piedra')
    for a in np.arange(3495,3905,10.):
        y0,y1=float(yr(a)),float(yr(a+10)); 
        for s in(-1,1): P=[(s*12.4,y0-1.5,a),(s*12.4,y1-1.5,a+10),(s*12.4,y1+.1,a+10),(s*12.4,y0+.1,a)]; I=[[0,1,2],[0,2,3]]; mete('laca',P,[(s,0,0)]*4,[(0,0)]*4,[luz(np.array([s,0,0]))]*4,I+[t[::-1] for t in I]); P=[(s*10,y0+.02,a),(s*10,y1+.02,a+10),(s*12.4,y1+.02,a+10),(s*12.4,y0+.02,a)]; mete('hormigon',P,[(0,1,0)]*4,[(p[0]*.2,p[2]*.2) for p in P],[(1.3,1.28,1.34)]*4,I+[t[::-1] for t in I])
        P=[(-12.4,y0-1.5,a),(12.4,y0-1.5,a),(12.4,y1-1.5,a+10),(-12.4,y1-1.5,a+10)]; I=[[0,1,2],[0,2,3]]; mete('laca',P,[(0,-1,0)]*4,[(0,0)]*4,[(.5,.45,.62)]*4,I+[t[::-1] for t in I])
    N=26; A0,A1=3508.,3892.; arco=lambda t:4*t*(1-t)*46-16
    for s in(-1,1):
        for i in range(N):
            t0,t1=i/N,(i+1)/N; z0,z1=A0+(A1-A0)*t0,A0+(A1-A0)*t1; o=O(s*13.4,0,z0); z_=z0; z0,z1=0.,z1-z0; y0,y1=float(yr(z_))+arco(t0),float(yr(z_+z1))+arco(t1); yb=float(yr(z_+z1))
            for dy in(0,3.4): o.tubo('laca',(0,y0+dy,-z0),(0,y1+dy,-z1),.62 if not dy else .5,.62 if not dy else .5,8)
            o.tubo('laca',(0,y0,-z0),(0,y1+3.4,-z1),.22,.22,6); o.tubo('laca',(0,y1,-z1),(0,y1+3.4,-z1),.24,.24,6)
            if y1>yb+2: o.tubo('laca',(0,yb,-z1),(0,y1,-z1),.13,.13,6)
            elif y1<yb-3: o.tubo('laca',(0,y1,-z1),(0,yb-1,-z1),.34,.34,7)
    for i in range(1,N):
        t=i/N; z=A0+(A1-A0)*t; y=float(yr(z))+arco(t)
        if arco(t)>9 and i%2==0: o=O(0,0,z); o.tubo('laca',(-13.4,y+1.7,0),(13.4,y+1.7,0),.34,.34,7); (o.tubo('laca',(-13.4,y+1.7,0),(13.4,float(yr(z+30))+arco(min(1,t+2/N))+1.7,-2*(A1-A0)/N),.16,.16,6) if arco(min(1,t+2/N))>9 else None)
    P=[(-900,RIO,3440),(900,RIO,3440),(900,RIO,3960),(-900,RIO,3960)]; mete('rio',P,[(0,1,0)]*4,[(p[0],p[2]) for p in P],[(1,1,1)]*4,[[0,1,2],[0,2,3]],3700)
    for x,zc,w,yt in((95,3893,15,66),(-120,3888,11,64),(150,3512,12,68)):          # cascadas
        n=6; P=[]; sg=-1 if zc>3700 else 1
        for i in range(n+1): t=i/n; y=yt+(RIO-yt)*t; zz_=zc+sg*(6+30*t**.6); P+=[(x-w/2*(1+.3*t),y,zz_),(x+w/2*(1+.3*t),y,zz_)]
        I=[[i*2,i*2+1,i*2+3] for i in range(n)]+[[i*2,i*2+3,i*2+2] for i in range(n)]; mete('cascada',P,[(0,0,-1)]*len(P),[(p[0]*.12,p[1]*.03) for p in P],[(1,1,1)]*len(P),I+[t[::-1] for t in I],zc)
    for z in list(np.arange(3350,3500,5.))+list(np.arange(3905,4000,5.)):
        for s in(-1,1): [arbol(R.choice(('arce','pino','abeto2','roble','arce')),s*(R.uniform(17,30) if q<2 else R.uniform(30,200)),z,R.uniform(9,15)) for q in range(5) if libre(s*22,z)]
    # ---- G: los mil toriis, entre bambú (4000–4570)
    for i,z in enumerate(np.arange(4004,4572,8.)): torii(z,11.7,9.4 if i%6 else 11.5,g=.46 if i%6 else .62,placa=i%6==0)
    for z in np.arange(3985,4600,3.4):
        for s in(-1,1): [arbol('bambu%d'%R.randrange(2),s*(16+f*5.5+R.random()*3),z+R.random()*3,R.uniform(13,19),tono=(1,1,1) if f<2 else (.80,.92,.95)) for f in range(5)]
    for z in np.arange(4012,4570,32.): [linterna(s*14.2,z,1.) for s in(-1,1)]
    # ---- H: el túnel de cerezos (4600–5320)
    for s in(-1,1):
        valla(4590,5330,s,tipo='madera')
        for z in np.arange(4606,5320,7.4): arbol('cerezo%d'%R.randrange(2),s*R.uniform(15.6,17.6),z+R.random()*2.5,R.uniform(12.5,16.5)); arbol('cerezo%d'%R.randrange(2),s*R.uniform(24,34),z+4,R.uniform(11,15),tono=(.95,.94,1.02)); (arbol(R.choice(('cerezo0','roble','abeto2')),s*R.uniform(38,120),z,R.uniform(9,15),tono=(.92,.95,1.03)) if R.random()<.8 else None)
    for z in np.arange(4640,5310,58.): guirnalda(z,7.6,14.2,9,'farol2' if int(z)%2 else 'farol')
    machiya(26,4760,math.pi/2,12,9,301); machiya(-27,4980,-math.pi/2,12,9,302); templo(70,5080,math.pi/2,20,12,1.)
    # ---- I: girasoles, volcán y mar (5320–6400)
    for s in(-1,1): valla(5330,6700,s,tipo='metal')
    for z in np.arange(5345,6290,3.3):
        for s in(-1,1): [arbol('girasol',s*(16.5+f*4.2+R.random()),z+R.random()*3,R.uniform(1.7,2.3),an=7.4) for f in range(5 if z<6100 else 2)]; [arbol('girasol',s*R.uniform(40,90),z,2.2,an=11) for _ in range(2 if z<6050 else 0)]
    for z in np.arange(5360,6250,46.): [arbol(R.choice(('pino','pino','roble')),s*R.uniform(26,150),z+R.random()*30,R.uniform(9,15)) for s in(-1,1) for _ in range(2)]
    for x,z,a in((44,5560,.9),(-40,5760,-.9),(50,5980,.8)): minka(x,z,1.15*(1 if x>0 else -1),13,8.5,int(z))
    for z in np.arange(6180,6400,9.): [nobori(s*12.6,z,(int(z/9)+(s>0))%4,4.2) for s in(-1,1)]
    for z in np.arange(6200,6400,33.): guirnalda(z,8.4)
    for z in np.arange(6410,6760,17.): [arbol('pino',s*R.uniform(19,34),z,R.uniform(9,14)) for s in(-1,1) if R.random()<.8]
    for s in(-1,1):          # arco de meta
        o=O(s*12.6,float(yr(META)),META); o.caja('liso',-.55,.55,-.5,10.4,-.55,.55,(.9,.16,.18)); [o.caja('liso',-.58,.58,k*1.6,k*1.6+.8,-.58,.58,(1.05,1.05,1.05),'fblr') for k in range(7)]
    o=O(0,float(yr(META)),META); o.caja('liso',-13.2,13.2,7.6,10.9,-.4,.4,(.5,.12,.16),'blrtd'); o.cel('meta',-13.2,13.2,7.6,10.9,.42,luzz=(1.08,1.06,1.06)); o.tejado(-13.6,13.6,-.9,.9,10.9,1.5,vuelo=1.)
    torii(6930,15.,24.,g=1.6,y=-3.5); [roca(x,z,k,int(z+x),y=-1.5) for x,z,k in((-24,6918,7),(27,6942,9),(60,6880,6),(-70,6900,8),(-36,6960,5))]
    P=[(-2600,0,6200),(2600,0,6200),(2600,0,9800),(-2600,0,9800)]; mete('mar',P,[(0,1,0)]*4,[(p[0],p[2]) for p in P],[(1,1,1)]*4,[[0,1,2],[0,2,3]],6500)
    P=[(12,LAGO,1180),(2600,LAGO,900),(2600,LAGO,3400),(12,LAGO,2030)]; mete('lago',P,[(0,1,0)]*4,[(p[0],p[2]) for p in P],[(1,1,1)]*4,[[0,2,1],[0,3,2]],1500)
    # ---- el viaducto del tren bala, a la derecha
    yv=lambda z:float(np.interp(z,VZ,VY)); VZ=np.arange(3300,6900,1.); VY=gaussian_filter1d(yr(VZ),140)+13
    for z in np.arange(3340,6680,20.):
        y0,y1=yv(z),yv(z+20); P=lambda x,a,b:[(x,y0+a,z),(x,y1+a,z+20),(x,y1+b,z+20),(x,y0+b,z)]
        for x,n_ in((-76.4,-1),(-65.6,1)): q=P(x,-1.8,1.1); I=[[0,1,2],[0,2,3]]; mete('hormigon',q,[(n_,0,0)]*4,[(p[2]*.12,p[1]*.12) for p in q],[luz(np.array([n_,0,-.2]))*1.35]*4,I+[t[::-1] for t in I])
        for dy,c in((-1.8,.55),(0,1.3)): q=[(-76.4,y0+dy,z),(-65.6,y0+dy,z),(-65.6,y1+dy,z+20),(-76.4,y1+dy,z+20)]; I=[[0,1,2],[0,2,3]]; mete('hormigon',q,[(0,1,0)]*4,[(p[0]*.12,p[2]*.12) for p in q],[(c,c,c*1.06)]*4,I+[t[::-1] for t in I])
        if int(z/20)%2==0:
            h0=float(H(-71,z)); o=O(-71,0,z); o.caja('hormigon',-1.7,1.7,min(h0,yv(z)-3)-2,yv(z)-3.4,-1.1,1.1,(1.3,1.3,1.38),'fblr'); o.cara('hormigon',[(-1.7,yv(z)-3.4,1.1),(1.7,yv(z)-3.4,1.1),(4.6,yv(z)-1.8,1.1),(-4.6,yv(z)-1.8,1.1)],None,(1.3,1.3,1.38)); o.tubo('liso',(5.1,yv(z),0),(5.1,yv(z)+7,0),.12,.10,6,(.5,.54,.62)); o.tubo('liso',(5.1,yv(z)+6.6,0),(1.6,yv(z)+6.8,0),.06,.06,5,(.5,.54,.62)); cable((-72.6,yv(z)+6.4,z),(-72.6,yv(z+40)+6.4,z+40),.5)
    S['via']=[[float(z),round(yv(z),2)] for z in np.arange(3340,6680,40.)]
    # ---- barcas del lago y del mar
    for x,z in((120,1500),(210,1640),(90,1720)): barca(x,LAGO,z)
    for x,z in((160,6700),(-190,6820),(240,7000),(-120,7050)): barca(x,0,z,2.2)
def barca(x,y,z,s=1.):
    o=O(x,y,z,.7); 
    for q in(-1,1): o.cara('madera',[(q*1.*s,.9*s,3.*s),(q*1.*s,.9*s,-3.*s),(q*.6*s,-.2,-2.4*s),(q*.6*s,-.2,2.4*s)][::q],None,(1.5,1.3,1.1))
    o.cara('madera',[(-1*s,.9*s,3*s),(1*s,.9*s,3*s),(0,.1,2.4*s)],None,(1.5,1.3,1.1)); o.tubo('liso',(0,0,0),(0,6*s,0),.07,.05,5,(.8,.7,.6)); I=[[0,1,2],[0,2,3]]; P=[o.w(p) for p in((-1.8*s,1.6*s,.1),(1.8*s,1.6*s,.1),(1.6*s,5.8*s,.1),(-1.6*s,5.8*s,.1))]; mete('liso',P,[(0,0,-1)]*4,[(0,0)]*4,[(1.1,1.08,1.02)]*4,I+[t[::-1] for t in I],z)
S={}
def sueltas():
    """tren y furgonetas: mallas con el origen en su sitio"""
    global ACU
    g=ACU; ACU={}
    def toma(nom): 
        global ACU
        for k,a in ACU.items(): SUEL[nom+'|'+k.split('@')[0]]=(np.vstack(a[0]),np.vstack(a[1]),np.vstack(a[2]),np.vstack(a[3]),np.vstack(a[4]))
        ACU={}
    L=25.; o=O(0,0,0)
    def lado(nom,L,h,w,mat='cosas'):
        a,b,c,d=UV[nom]
        for q in(-1,1): P=[(q*w,.5,L/2),(q*w,.5,-L/2),(q*w,h,-L/2),(q*w,h,L/2)]; o.cara(mat,P if q>0 else P[::-1],[(a,d),(c,d),(c,b),(a,b)] if q>0 else [(a,b),(c,b),(c,d),(a,d)],luzz=(1.05,1.04,1.04) if q<0 else (.84,.86,.98))
        o.cara('liso',[(-w,h,L/2),(w,h,L/2),(w*.7,h+.4,L/2),(-w*.7,h+.4,L/2)],None,(.9,.92,.98)); o.cara('liso',[(-w,h,-L/2),(-w*.7,h+.4,-L/2),(-w*.7,h+.4,L/2),(-w,h,L/2)],None,(.9,.92,.98)); o.cara('liso',[(w,h,L/2),(w*.7,h+.4,L/2),(w*.7,h+.4,-L/2),(w,h,-L/2)],None,(.9,.92,.98)); o.cara('liso',[(-w*.7,h+.4,L/2),(w*.7,h+.4,L/2),(w*.7,h+.4,-L/2),(-w*.7,h+.4,-L/2)],None,(1,1,1.05))
        for q in(-1,1): P=[(-w,.5,q*L/2),(w,.5,q*L/2),(w,h,q*L/2),(-w,h,q*L/2)]; o.cara('liso',P if q>0 else [P[1],P[0],P[3],P[2]],None,(.4,.42,.5))
    lado('tren',L,3.6,1.7); toma('vagon')
    # morro redondeado: anillos que se afilan hacia delante (−z local = avance)
    N=9; M=12; V=[]
    for i in range(N+1):
        t=i/N; k=math.sqrt(max(0,1-t**2.2)); w=1.7*max(.06,k**.8); h=.5+(3.5)*max(.06,(1-t**1.7)**.9); V.append([(math.copysign(abs(math.cos(a))**.6,math.cos(a))*w,.5+(h-.5)*abs(math.sin(a))**.6,-t*9.) for a in np.linspace(math.pi,0,M+1)])
    for i in range(N):
        for j in range(M):
            c=(.24,.34,.52) if i in(3,4,5) and 4<=j<=7 else (.15,.36,.75) if j in(0,M-1) else (.98,.98,1.02); o.cara('liso',[V[i][j],V[i][j+1],V[i+1][j+1],V[i+1][j]][::-1],None,c)
    toma('morro')
    for nom,cab,caj in(('kei0',(.97,.97,1.),None),('kei1',(.42,.62,.84),None),('kei2',(.97,.97,1.),(.36,.62,.40)),('bus',None,None)):
        o=O(0,0,0,math.pi*0)
        if nom=='bus':
            w,L,h=1.2,8.6,2.9; o.caja('liso',-w,w,.4,1.25,-L/2,L/2,(.86,.24,.20)); o.caja('liso',-w,w,1.25,1.45,-L/2,L/2,(1.0,.95,.80)); o.caja('liso',-w,w,1.45,2.3,-L/2,L/2,(.24,.34,.48)); o.caja('liso',-w,w,2.3,h,-L/2,L/2,(1.0,.95,.80)); [o.caja('liso',-w-.02,w+.02,1.42,2.32,q-.09,q+.09,(1.0,.95,.80),'lr') for q in np.linspace(-L/2+.1,L/2-.1,8)]; o.caja('liso',-.9,.9,2.4,2.8,L/2,L/2+.03,(.1,.1,.14)); R_=((-2.6,.42),(2.6,.42)); [o.caja('liso',q*.85-.16,q*.85+.16,.72,1.0,L/2,L/2+.04,(1.1,.3,.2)) for q in(-1,1)]
        else:
            w=.74; o.caja('liso',-w,w,.38,.6,-1.62,1.62,(.24,.24,.3)); o.caja('liso',-w,w,.6,1.12,-1.62,-.45,cab); o.cara('liso',[(-w,1.12,-.45),(w,1.12,-.45),(w*.92,1.82,-.55),(-w*.92,1.82,-.55)],None,(.3,.42,.56)); o.cara('liso',[(-w*.92,1.82,-.55),(w*.92,1.82,-.55),(w*.92,1.85,-1.35),(-w*.92,1.85,-1.35)],None,cab); [o.cara('liso',([(q*w,1.12,-.45),(q*w,1.12,-1.62),(q*w*.92,1.85,-1.35),(q*w*.92,1.82,-.55)])[::q],None,(.3,.42,.56)) for q in(-1,1)]; o.cara('liso',[(w,1.12,-1.62),(-w,1.12,-1.62),(-w*.92,1.85,-1.35),(w*.92,1.85,-1.35)],None,(.3,.42,.56))
            if caj: o.caja('liso',-w,w,.6,1.9,-.38,1.62,caj); o.cel('cartel5',-w*.8,w*.8,1.1,1.6,1.64,luzz=(1,1,1))
            else: [o.caja('liso',a,b,.6,.95,c,d,cab) for a,b,c,d in((-w,-w+.06,-.4,1.62),(w-.06,w,-.4,1.62),(-w,w,1.56,1.62))]; o.caja('liso',-w+.06,w-.06,.6,.66,-.4,1.56,(.6,.62,.7),'t'); [o.caja('barro',a,a+.55,.66,1.12,b,b+.55,(1.2,1.1,.8)) for a,b in((-.6,-.2),(.05,-.1),(-.55,.55),(.0,.7))]
            [o.caja('liso',q*.6-.1,q*.6+.1,.62,.8,1.62,1.66,(1.2,.2,.16)) for q in(-1,1)]; R_=((-1.05,.29),(1.0,.29))
        for zc,r_ in R_: [o.tubo('liso',(q*(w-.2),r_,zc),(q*(w+.02),r_,zc),r_,r_,10,(.13,.13,.17),True) for q in(-1,1)]
        toma(nom)
    ACU=g
if __name__=='__main__':
    monta(); sueltas(); b=bytearray(); cab={'mallas':{}}; tot=0; por={}
    def vuelca(nom,p,n,u,c,i):
        global tot
        p,n,u,c=[np.asarray(q,np.float32) for q in(p,n,u,c)]; c=np.c_[c,np.ones(len(c),np.float32)] if c.shape[1]==3 else c; i=np.asarray(i,np.int32); cab['mallas'][nom]=dict(nv=len(p),ni=int(i.size),pos=len(b)); b.extend(p.tobytes()+n.tobytes()+u.tobytes()+c.astype(np.float32).tobytes()+i.tobytes()); tot+=i.size//3; k=nom.split('@')[0]; por[k]=por.get(k,0)+i.size//3
    for k,a in ACU.items(): vuelca(k,np.vstack(a[0]),np.vstack(a[1]),np.vstack(a[2]),np.vstack(a[3]),np.vstack(a[4]))
    for k,a in SUEL.items(): vuelca('*'+k,*a)
    # alturas para las ruedas (la calzada y sus orillas) y para lo que salga volando
    XH=[-60,-30,-20,-14,0,14,20,30,60]; Z=np.arange(-140,7600,4.); cab['perfil']=[round(float(q),3) for q in yr(np.arange(-140,7600,2.))]; cab['lados']=[[round(float(q),2) for q in H(np.array(XH,float),z)] for z in Z]; cab['xh']=XH; S['meta']=META; cab['s']=S
    open('/tmp/valle/plano.bin','wb').write(b); json.dump(cab,open('/tmp/valle/plano.json','w')); print('triángulos',tot,'mallas',len(cab['mallas']),'MB',len(b)//2**20); print({k:v for k,v in sorted(por.items(),key=lambda q:-q[1])[:24]}); g=np.gradient(YR); print('cuesta máx %.2f mín %.2f'%(g.max(),g.min()))
