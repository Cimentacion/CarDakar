"""Piezas que comparten los vehículos realistas: ruedas, cristales, faros, volantes"""
from taller import *
from scipy.interpolate import PchipInterpolator
_TB={}
def it(x,xs,ys):
    """curva suave por puntos (x → y)"""
    k=(tuple(xs),tuple(ys))
    if k not in _TB: g=np.linspace(xs[0],xs[-1],400); _TB[k]=(g,PchipInterpolator(xs,ys)(g))
    g,v=_TB[k]; return np.interp(x,g,v).astype(F)
def ang(a,n): """ángulo plegado en n gajos (−π/n..π/n)"""; w=math.tau/n; return (a+w/2)%w-w/2
def rep(x,p): return (x+p/2)%p-p/2
def tornillos(d,p,pts,r=.009,h=.005):
    for c in pts: d=u(d,elip(p,c,(r,r,r)),.002)
    return d
def llanta_chapa(p,R,w,rl,fino=True,agujeros=10,dibujo='taco'):
    """rueda de chapa estampada con su goma; eje x, cara buena hacia ±x"""
    x=np.abs(p[...,0]); y,z=p[...,1],p[...,2]; r=np.sqrt(y*y+z*z); a=np.arctan2(z,y); hw=w/2
    fl=it(r,[0,rl,rl+.02,(R+rl)/2,R-.02,R],[.92,.92,.98,1.,.90,.72])*hw
    q=np.maximum(np.abs(r-(R+rl)/2)-(R-rl)/2,x-fl); g=np.minimum(q,0)+0.; dg=q+0.
    # hombro redondo
    k=.028*R/.3; dg=-u(-(np.abs(r-(R+rl)/2)-(R-rl)/2),-(x-fl),k)
    if fino:
        if dibujo=='taco':
            s=ang(a+np.sign(p[...,0])*.06,26); su=np.minimum(np.abs(s)*r-.004,np.abs(np.abs(p[...,0])-hw*.38)-.003); dg=np.maximum(dg,-np.maximum(su,(R-.016)-r))
        else: su=np.minimum(np.abs(rep(p[...,0]+.006*np.sin(a*46),hw*.42))-.0028,1.); dg=np.maximum(dg,-np.maximum(su,(R-.010)-r))
        dg=bulto(dg,r-(rl+(R-rl)*.35),.003,.002); dg=bulto(dg,r-(rl+(R-rl)*.62),.0035,.002)
    # llanta: garganta, disco hundido, cubo
    aro=toro(p*V(1,1,1),(0,0,0),(1,0,0),rl-.004,.010); aro=np.minimum(aro,np.sqrt((x-hw*.86)**2+(r-rl+.004)**2)-.009)
    prof=it(r,[0,rl*.30,rl*.36,rl*.62,rl*.80,rl*.93,rl],[.70,.70,.50,.56,.62,.30,.30])*hw
    di=np.maximum(np.abs(x-prof)-.006,r-rl+.004)
    if agujeros: di=res(di,np.sqrt((ang(a,agujeros)*r)**2+((r-rl*.76)*1.5)**2)-rl*.075,.006)
    for k in range(5): c=math.tau*k/5; di=np.minimum(di,np.maximum(np.abs(x-prof-.006)-.007,np.sqrt((y-math.cos(c)*rl*.42)**2+(z-math.sin(c)*rl*.42)**2)-.011))
    di=u(di,elip(np.stack([x,y,z],-1),(hw*.62,0,0),(hw*.32,rl*.20,rl*.20)),.004)
    caja_=np.maximum(np.abs(r-rl+.018)-.006,x-hw*.86)
    return dg,np.minimum(np.minimum(aro,di),caja_)
def pon_rueda(v,parte,R,w,rl,col,caras=2600,peso=.8,agujeros=10,dibujo='taco',s=0,h=.009,tapa=None):
    f=lambda p:np.minimum(*llanta_chapa(p,R,w,rl,False,agujeros)); g=lambda p:np.minimum(*llanta_chapa(p,R,w,rl,True,agujeros,dibujo))
    def pinta(p,n):
        a,b=llanta_chapa(p,R,w,rl,True,agujeros,dibujo); c,br=goma(p,n,s); r=np.sqrt(p[...,1]**2+p[...,2]**2); c,br=mezcla(c,br,ss(R-.012,R-.003,r)*.4,C(108,94,76),.05); d,e=chapa(p*V(1.6,1.6,1.6),n,col,.25,.12,.40,s,-9,-8); d,e=mezcla(d,e,ss(rl*.24,rl*.20,r),C(150,152,155),.75); d,e=mezcla(d,e,ss(rl*.80,rl*.98,r)*.5,C(96,80,62),.12); k=(b<a)[...,None]; return np.where(k,d,c),np.where(k[...,0],e,br)
    m=R+.02; v.pon(parte,f,(-w*.62,-m,-m),(w*.62,m,m),h,caras,pinta,g,peso,ao=.05)
def cristal(v,parte,f,eje,cx,cy,d2,n=10,hunde=.006,desde=1.2,sentido=1,col=(.55,.62,.62),br=.3):
    """cristal pegado a la superficie f=0 mirando por el eje ('x' o 'z'): cx,cy = límites del recuadro (de lado: z,y; de frente: x,y); d2(a,b) < 0 es el hueco"""
    A,B=np.meshgrid(np.linspace(*cx,n+1),np.linspace(*cy,n+1),indexing='ij'); a,b=A.ravel(),B.ravel(); D=np.zeros(3); D[0 if eje=='x' else 2]=sentido
    P=np.stack([np.full_like(a,desde*sentido),b,a],1) if eje=='x' else np.stack([a,b,np.full_like(a,desde*sentido)],1)
    for _ in range(60): q=f(P.astype(F)).astype(float); P-=D*np.clip(q,-.05,.12)[:,None]*.8
    q=np.abs(f(P.astype(F)))>.01; P[q]+=(np.median(P[~q]@np.abs(D))-P[q]@np.abs(D))[:,None]*np.abs(D) if q.any() else 0
    for _ in range(8): N=grad(f,P.astype(F),.004).astype(float); N/=np.maximum(lon(N),1e-9)[:,None]; P-=N*f(P.astype(F))[:,None]*q[:,None]*.9
    P-=D*hunde; N=grad(f,P.astype(F),.004).astype(float); N/=np.maximum(lon(N),1e-9)[:,None]; q=d2(a,b)<.012; t=[]
    for i in range(n):
        for j in range(n): k=i*(n+1)+j; t+=[[k,k+1,k+n+1],[k+1,k+n+2,k+n+1]]
    t=np.array(t); t=t[q[t].any(1)]; us=np.unique(t); m=np.zeros(len(P),int); m[us]=np.arange(len(us)); v.malla(parte,P[us],N[us],v._orienta(P[us],N[us],m[t]),col,br)
def faro(p,c,d,r,l):
    """foco redondo: c = centro del cristal, d = hacia dónde mira; devuelve (carcasa, aro, cristal)"""
    d=V(*d)/np.linalg.norm(d); q=p-V(*c); h=q@d; x=lon(q-h[...,None]*d); casco=np.maximum(elip(np.stack([x,h,0*x],-1),(0,-.01,0),(r*1.04,l,9)),h-.004); aro=np.sqrt((x-r)**2+(h-.004)**2)-r*.10; cris=np.maximum(elip(np.stack([x,h,0*x],-1),(0,-.02,0),(r*1.05,.02+r*.34,9)),-h-.01); return casco,aro,cris
def pinta_faro(p,c,d,r):
    """cristal con estrías y el reflector detrás"""
    d=V(*d)/np.linalg.norm(d); q=p-V(*c); h=q@d; w=q-h[...,None]*d; x=lon(w); ex=np.cross(V(0,1,0),d); ex/=np.linalg.norm(ex); a=w@ex; b=w[...,1]; k=.5+.5*np.sin(a*math.tau/(r*.11)); m=.62+.30*np.exp(-(x/(r*.45))**2)+.10*k*ss(r*.95,.0,x)-.16*ss(r*.55,r*.95,x)+.10*ss(0,r,b); return np.stack([m,m*.99,m*.94],-1).astype(F),np.full(x.shape,.49,F)
