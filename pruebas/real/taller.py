#!/usr/bin/env python3
"""Taller de modelos realistas. Cada objeto es un campo de distancias (con todo el detalle que haga falta) y una función que lo pinta punto a
punto. De ahí sale una malla ligera, y lo fino (remaches, arrugas, juntas, caras) va en un mapa de color y otro de relieve de cada vehículo.
    v = Vehiculo('motocarro', E=1.35); v.pon('cuerpo', f, lo, hi, h, caras, pinta, fino=fd, peso=1.); v.tubo('cuerpo', pts, r, color, brillo); v.guarda()
Pintar: pinta(p, n) → (rgb sRGB 0..1, brillo 0..1); brillo < 0.5 no metálico (0 mate, 0.49 charol) · > 0.5 metal (0.5 mate, 1 cromo)
Deja /tmp/real/<v>.json/.bin y texturas/r_<v>_c.png (color + brillo) y _n.png (relieve + sombra). Luego importa.gd"""
import numpy as np, json, os, sys, time, math
from multiprocessing import Pool
from skimage import measure
import fast_simplification as fs, xatlas, cv2
F=np.float32
RAIZ=os.path.dirname(os.path.abspath(__file__))+'/../..'
def V(*a): return np.array(a,F)
def ss(a,b,x): x=np.clip((x-a)/(b-a),0,1); return x*x*(3-2*x)
def lon(q): return np.sqrt((q*q).sum(-1))
# ------------------------------------------------ operaciones
def u(a,b,k=0.):
    if k<=0: return np.minimum(a,b)
    h=np.clip(.5+.5*(b-a)/k,0,1); return b+(a-b)*h-k*h*(1-h)
def res(a,b,k=0.): return -u(-a,b,k)          # a menos b
def y_(a,b,k=0.): return -u(-a,-b,k)          # lo común
def U(*d,k=0.):
    r=d[0]
    for q in d[1:]: r=u(r,q,k)
    return r
def cascara(d,t): return np.abs(d)-t
def surco(d,g,w,h):
    """raya grabada donde g = 0: ancho w, hondo h"""
    return d+h*ss(w,w*.35,np.abs(g))
def bulto(d,g,w,h): return d-h*ss(w,w*.35,np.abs(g))
# ------------------------------------------------ formas
def bola(p,c,r): return lon(p-V(*c))-F(r)
def elip(p,c,r):
    q=p-V(*c); r=V(*r); k0=lon(q/r); k1=lon(q/(r*r)); return k0*(k0-1)/np.maximum(k1,1e-6)
def caps(p,a,b,ra,rb=None):
    rb=ra if rb is None else rb; a,b=V(*a),V(*b); pa=p-a; ba=b-a; h=np.clip((pa@ba)/max(float(ba@ba),1e-9),0,1); return lon(pa-h[...,None]*ba)-(F(ra)+F(rb-ra)*h)
def cadena(p,pts,k=.03):
    d=None
    for a,b in zip(pts[:-1],pts[1:]): q=caps(p,a[:3],b[:3],a[3],b[3]); d=q if d is None else u(d,q,k)
    return d
def tubo(p,pts,r):
    d=None
    for a,b in zip(pts[:-1],pts[1:]): q=caps(p,a,b,r); d=q if d is None else np.minimum(d,q)
    return d
def curva(pts,n=8):
    """puntos suaves (Catmull-Rom) por unos cuantos"""
    P=np.array(pts,float); P=np.vstack([2*P[0]-P[1],P,2*P[-1]-P[-2]]); r=[]
    for i in range(1,len(P)-2):
        for t in np.linspace(0,1,n,endpoint=False): a,b,c,d=P[i-1:i+3]; r.append(.5*((2*b)+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    r.append(P[-2]); return [tuple(q) for q in r]
def caja(p,c,h,r=.01):
    q=np.abs(p-V(*c))-(V(*h)-F(r)); return lon(np.maximum(q,0))+np.minimum(q.max(-1),0)-F(r)
def cil(p,a,b,r,rd=.004):
    """cilindro de a a b con el canto matado"""
    a,b=V(*a),V(*b); L=float(np.linalg.norm(b-a)); e=(b-a)/L; q=p-(a+b)/2; y=q@e; x=lon(q-y[...,None]*e); dx=x-(r-rd); dy=np.abs(y)-(L/2-rd); return np.minimum(np.maximum(dx,dy),0)+np.sqrt(np.maximum(dx,0)**2+np.maximum(dy,0)**2)-F(rd)
def toro(p,c,eje,R,r):
    q=p-V(*c); e=V(*eje); y=q@e; x=lon(q-y[...,None]*e)-R; return np.sqrt(x*x+y*y)-F(r)
def caja2(a,b,ha,hb,r):
    x=np.abs(a)-(ha-r);y=np.abs(b)-(hb-r); return np.sqrt(np.maximum(x,0)**2+np.maximum(y,0)**2)+np.minimum(np.maximum(x,y),0)-r
def poli(x,y,pts,r=0.):
    """polígono (x,y) con las esquinas redondeadas r"""
    P=np.array(pts,F); d=np.full(x.shape,1e9,F); s=np.ones(x.shape,F); j=len(P)-1
    for i in range(len(P)):
        e=P[j]-P[i]; wx=x-P[i][0]; wy=y-P[i][1]; t=np.clip((wx*e[0]+wy*e[1])/(e@e),0,1); bx=wx-e[0]*t;by=wy-e[1]*t; d=np.minimum(d,bx*bx+by*by); a=y>=P[i][1];b=y<P[j][1];c=e[0]*wy>e[1]*wx; s=np.where((a&b&c)|(~a&~b&~c),-s,s); j=i
    return s*np.sqrt(d)-F(r)
def ext(d2,z,h,r=.004):
    """lo plano d2 con grosor ±h"""
    w=np.abs(z)-(h-r); d=d2+r; return np.minimum(np.maximum(d,w),0)+np.sqrt(np.maximum(d,0)**2+np.maximum(w,0)**2)-F(r)
def gira(p,eje,a,c=(0,0,0)):
    """lleva p al sistema de algo que está girado a radianes alrededor de eje en c"""
    q=p-V(*c); s,k=F(math.sin(a)),F(math.cos(a)); x,y,z=q[...,0],q[...,1],q[...,2]
    if eje=='x': r=(x,y*k+z*s,-y*s+z*k)
    elif eje=='y': r=(x*k-z*s,y,x*s+z*k)
    else: r=(x*k+y*s,-x*s+y*k,z)
    return np.stack(r,-1)+V(*c)
def marco(p,o,ex,ey):
    """coordenadas de p en una base con origen o"""
    ex=V(*ex)/np.linalg.norm(ex); ey=V(*ey); ey=ey-ex*(ex@ey); ey/=np.linalg.norm(ey); ez=np.cross(ex,ey); q=p-V(*o); return np.stack([q@ex,q@ey,q@ez],-1)
def esp(p): r=p.copy(); r[...,0]=np.abs(r[...,0]); return r          # simétrico en x
# ------------------------------------------------ ruido
_T=np.random.default_rng(7).random((64,64,64)).astype(F)
def ruido(p,f=1.,s=0):
    q=p*F(f)+F(s*17.31+100); i=np.floor(q).astype(np.int32); t=q-i; t=t*t*(3-2*t); i&=63; j=(i+1)&63; a,b,c=i[...,0],i[...,1],i[...,2]; d,e,g=j[...,0],j[...,1],j[...,2]; x,y,z=t[...,0],t[...,1],t[...,2]
    return ((_T[a,b,c]*(1-x)+_T[d,b,c]*x)*(1-y)+(_T[a,e,c]*(1-x)+_T[d,e,c]*x)*y)*(1-z)+((_T[a,b,g]*(1-x)+_T[d,b,g]*x)*(1-y)+(_T[a,e,g]*(1-x)+_T[d,e,g]*x)*y)*z
def fbm(p,f=1.,s=0,o=4):
    r=0;a=.5;t=0
    for k in range(o): r=r+a*ruido(p,f*2**k,s+k); t+=a; a*=.5
    return r/t
# ------------------------------------------------ pintar
def C(*a): return np.array(a,F)/F(255)
def lleno(p,c,g): return np.broadcast_to(np.asarray(c,F),p.shape).copy(),np.full(p.shape[:-1],F(g))
def mezcla(c,g,k,col,br=None):
    k=np.clip(k,0,1); k=k.astype(F); c=c*(1-k[...,None])+np.asarray(col,F)*k[...,None]; g=g if br is None else g*(1-k)+F(br)*k; return c,g
def chapa(p,n,col,suc=.35,oxi=.25,br=.44,s=0,yb=.3,ya=1.4):
    """pintura vieja: tono desigual, polvo abajo, churretes y picaduras de óxido"""
    c,g=lleno(p,col,br); a=fbm(p,2.2,s); b=fbm(p,14,s+3); c=c*(.90+.2*a)[...,None]*(.96+.08*b)[...,None]; q=p*V(9,.7,9); ch=fbm(q,1.,s+5)
    c,g=mezcla(c,g,ss(.58,.78,ch)*suc*.55,C(96,84,68),.2); c,g=mezcla(c,g,ss(ya,yb,p[...,1]+(a-.5)*.5)*suc,C(128,108,82),.10); o=ss(.70,.76,fbm(p,7,s+9)*.6+fbm(p,31,s+2)*.4+.08*ss(ya,yb,p[...,1])); c,g=mezcla(c,g,o*min(1,oxi*3),C(98,56,34)*1.0,.05); return c,g
def oxido(p,s=0): c,g=lleno(p,C(120,70,42),.06); a=fbm(p,9,s); return c*(.6+.8*a)[...,None],g
def goma(p,n,s=0): c,g=lleno(p,C(34,33,33),.16); a=fbm(p,5,s); c,g=mezcla(c,g,ss(.45,.7,a)*.45,C(92,80,66),.04); return c,g
def metal(p,n,col=(178,180,184),br=.82,s=0,suc=.3): c,g=lleno(p,C(*col),br); a=fbm(p,6,s); c=c*(.8+.4*a)[...,None]; g=np.where(a>.55,np.maximum(.52,g-.12),g).astype(F); c,g=mezcla(c,g,ss(.6,.75,fbm(p,17,s+4))*suc,C(74,62,50),.3); return c,g
def cuero(p,n,col=(74,46,30),s=0): c,g=lleno(p,C(*col),.30); a=fbm(p,40,s); b=fbm(p,6,s+1); return c*(.75+.35*b+.15*a)[...,None],(g+.12*(b-.5)).astype(F)
def tela(p,n,col,s=0,tr=0.): c,g=lleno(p,col,.03); a=fbm(p,5,s); b=ruido(p,190,s+2); return c*(.86+.20*a+.10*b)[...,None],g
_FU={}
def texto(txt,alto_px=120,fuente='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'):
    if (txt,fuente) not in _FU:
        from PIL import Image,ImageDraw,ImageFont
        f=ImageFont.truetype(fuente,alto_px); b=f.getbbox(txt); im=Image.new('L',(b[2]-b[0]+16,b[3]-b[1]+16)); ImageDraw.Draw(im).text((8-b[0],8-b[1]),txt,255,f); _FU[(txt,fuente)]=np.asarray(im).astype(F)/255
    return _FU[(txt,fuente)]
def rotulo(x,y,txt,alto,cx=0.,cy=0.,**k):
    """0..1: letras de alto metros centradas; x crece hacia la derecha del que lee"""
    m=texto(txt,**k); e=m.shape[0]/alto; i=(m.shape[0]/2-(y-cy)*e); j=(m.shape[1]/2+(x-cx)*e); N=x.size; W=1024; H=(N+W-1)//W; a=np.full(W*H,-9.,F); b=a.copy(); a[:N]=j.ravel(); b[:N]=i.ravel(); return cv2.remap(m,a.reshape(H,W),b.reshape(H,W),cv2.INTER_LINEAR,borderValue=0).ravel()[:N].reshape(x.shape)
# ------------------------------------------------ malla
_G=None
def _lote(q): return _G(q)
def evalua(f,P,tr=60000):
    """f en muchos puntos, con los dos núcleos"""
    global _G
    P=P.astype(F)
    if len(P)<tr: return f(P).astype(F)
    _G=f; L=np.array_split(P,max(2,len(P)//tr))
    with Pool(2) as po: r=po.map(_lote,L)
    return np.concatenate(r).astype(F)
def campo(f,lo,hi,h):
    n=[int(np.ceil((b-a)/h))+1 for a,b in zip(lo,hi)]; B=12; F_=np.empty(n,F); nb=[int(np.ceil(k/B)) for k in n]; I=np.stack(np.meshgrid(*[np.arange(k) for k in nb],indexing='ij'),-1).reshape(-1,3); ce=(I*B+(B-1)/2)*h+np.array(lo); d=evalua(f,ce); ra=.5*math.sqrt(3)*B*h*1.35+.01; ve=np.abs(d)<ra
    for i,q in zip(I[~ve],d[~ve]): F_[tuple(slice(a*B,(a+1)*B) for a in i)]=q
    J=I[ve]; o=np.stack(np.meshgrid(*[np.arange(B)]*3,indexing='ij'),-1).reshape(-1,3); T=(J[:,None]*B+o[None]).reshape(-1,3); ok=(T<np.array(n)).all(1); T=T[ok]; F_[T[:,0],T[:,1],T[:,2]]=evalua(f,T*h+np.array(lo)); return F_
def grad(f,P,e): return np.stack([evalua(f,P+V(*(np.eye(3)[k]*e)))-evalua(f,P-V(*(np.eye(3)[k]*e))) for k in range(3)],-1)
def saca(f,lo,hi,h,caras):
    lo=[lo[0]-.137*h,lo[1]-.291*h,lo[2]-.413*h]          # que ningún plano caiga justo en la rejilla
    c=campo(f,lo,hi,h); v,t,_,_=measure.marching_cubes(c,0.,spacing=(h,)*3); v=v+np.array(lo); n0=len(t)
    if caras<len(t):
        v0,t0=v,t
        for es in (1.,.3,.1,.03):
            v,t=fs.simplify((v0*es).astype(F),t0.astype(np.int32),1-caras/len(t0),agg=3); v=v/es
            if len(t)<=caras*1.15: break
    v=v.astype(float); n=grad(f,v,h*.6); n/=np.maximum(lon(n),1e-9)[:,None]; k=np.cross(v[t[:,1]]-v[t[:,0]],v[t[:,2]]-v[t[:,0]]); mal=(k*n[t].mean(1)).sum(1)>0; t=t.astype(np.int64); t[mal]=t[mal][:,[0,2,1]]; ar=lon(k); t=t[ar>1e-10]; return v,n,t,n0
class Vehiculo:
    def __init__(s,nom,E=1.,tam=1024): s.nom=nom;s.E=E;s.tam=tam;s.ob=[];s.pr=[]
    def pon(s,parte,f,lo,hi,h,caras,pinta,fino=None,peso=1.,sombra=None,ao=.10,dentro=None,pd=.42): s.ob.append(dict(parte=parte,f=f,lo=lo,hi=hi,h=h,caras=caras,pinta=pinta,fino=fino or f,peso=peso,sombra=sombra or fino or f,ao=ao,dentro=dentro,pd=pd))
    # ---- primitivas de color liso (radios, cables, barras): sin textura
    def malla(s,parte,v,n,t,col,br,doble=False): s.pr.append((parte,np.asarray(v,float),np.asarray(n,float),np.asarray(t,int),np.broadcast_to(np.asarray(col,float),(len(v),3)).copy(),np.full(len(v),br)))
    def tubo(s,parte,pts,r,col,br=.1,lados=6,tapas=True):
        P=np.array(pts,float); m=len(P); r=np.broadcast_to(np.asarray(r,float),(m,)); T=np.gradient(P,axis=0); T/=np.linalg.norm(T,axis=1)[:,None]; x=np.cross(T[0],[0,0,1] if abs(T[0][2])<.9 else [1,0,0]); x/=np.linalg.norm(x); v=[];n=[];t=[]
        for i in range(m):
            x=x-T[i]*(x@T[i]); x/=np.linalg.norm(x); w=np.cross(T[i],x)
            for k in range(lados): a=math.tau*k/lados; d=x*math.cos(a)+w*math.sin(a); v.append(P[i]+d*r[i]);n.append(d)
        for i in range(m-1):
            for k in range(lados): a=i*lados+k;b=i*lados+(k+1)%lados; t+=[[a,a+lados,b],[b,a+lados,b+lados]]
        if tapas:
            for i,sg in((0,-1),(m-1,1)): j=len(v); v+=[P[i]+(np.array(v[i*lados+k])-P[i]) for k in range(lados)]; n+=[T[i]*sg]*lados; t+=[[j,j+k,j+k+1] if sg<0 else [j,j+k+1,j+k] for k in range(1,lados-1)]
        s.malla(parte,v,n,s._orienta(v,n,t),col,br)
    def aro(s,parte,c,eje,R,r,col,br=.1,n=32,m=6):
        e=np.array(eje,float);e/=np.linalg.norm(e); x=np.cross(e,[0,0,1] if abs(e[2])<.9 else [1,0,0]);x/=np.linalg.norm(x);w=np.cross(e,x); v=[];nn=[];t=[]
        for i in range(n):
            a=math.tau*i/n; d=x*math.cos(a)+w*math.sin(a)
            for k in range(m): b=math.tau*k/m; q=d*math.cos(b)+e*math.sin(b); v.append(np.array(c)+d*R+q*r); nn.append(q)
        for i in range(n):
            for k in range(m): a=i*m+k;b=i*m+(k+1)%m;c_=((i+1)%n)*m+k;d_=((i+1)%n)*m+(k+1)%m; t+=[[a,c_,b],[b,c_,d_]]
        s.malla(parte,v,nn,s._orienta(v,nn,t),col,br)
    @staticmethod
    def _orienta(v,n,t):
        v=np.array(v,float);n=np.array(n,float);t=np.array(t,int); k=np.cross(v[t[:,1]]-v[t[:,0]],v[t[:,2]]-v[t[:,0]]); mal=(k*n[t].mean(1)).sum(1)>0; t[mal]=t[mal][:,[0,2,1]]; return t
    def guarda(s,lejos=1600,solo=None,poses=None,huesos=None):
        """poses: parte → función que lleva sus puntos a donde está en reposo (para la malla de lejos)"""
        t0=time.time(); os.makedirs('/tmp/real',exist_ok=True); tam=s.tam; at=xatlas.Atlas(); O=[]
        ob=[]
        for o in s.ob:
            v,n,t,n0=saca(o['f'],o['lo'],o['hi'],o['h'],o['caras']); print('   ',o['parte'],n0,'→',len(t),'pedidas',o['caras']) if len(t)>o['caras']*1.15 else None; q=[(np.ones(len(t),bool),1.)]
            if o['dentro']: m=o['dentro'](v[t].mean(1).astype(F)-n[t].mean(1).astype(F)*F(.004)); q=[(~m,1.),(m,o['pd'])] if m.dtype==bool else [(m==e,float(e)) for e in np.unique(m)]          # o directamente el peso de cada cara
            for m,e in q:
                if m.any(): us,ix=np.unique(t[m],return_inverse=True); O.append([v[us],n[us],ix.reshape(-1,3)]); ob.append({**o,'peso':o['peso']*e})
        s.ob=ob
        for (v,n,t),o in zip(O,s.ob): at.add_mesh((v*o['peso']).astype(F),t.astype(np.uint32),n.astype(F))
        co=xatlas.ChartOptions(); co.max_iterations=2; co.normal_deviation_weight=1.4; po=xatlas.PackOptions(); po.resolution=tam; po.padding=3; po.bilinear=True; po.create_image=False; at.generate(co,po)
        den=0
        if at.atlas_count>1 or at.width>tam or at.height>tam:
            ar=sum((lon(np.cross(v[t[:,1]]-v[t[:,0]],v[t[:,2]]-v[t[:,0]]))*.5*o['peso']**2).sum() for (v,n,t),o in zip(O,s.ob)); den=math.sqrt(tam*tam*.72/ar)
            for _ in range(16):
                at=xatlas.Atlas(); [at.add_mesh((v*o['peso']).astype(F),t.astype(np.uint32),n.astype(F)) for (v,n,t),o in zip(O,s.ob)]; po=xatlas.PackOptions(); po.resolution=tam; po.padding=3; po.texels_per_unit=den; at.generate(co,po)
                if at.atlas_count==1 and max(at.width,at.height)<=tam: break
                den*=.94
        c_=np.zeros((tam,tam,4),F); n_=np.zeros((tam,tam,4),F); n_[...,:3]=.5; n_[...,3]=1; hay=np.zeros((tam,tam),bool); K=1/s.E; mal={}
        for k,(o,(v,n,t)) in enumerate(zip(s.ob,O)):
            vm,ix,uv=at[k]; vm=vm.astype(int); px=uv*np.array([at.width,at.height]); uv=px/tam; X,Y,Pp,Nn,Mw=[],[],[],[],[]
            for q in ix:
                a,b,c=px[q]; mi=np.floor(np.minimum(np.minimum(a,b),c)-1).astype(int); ma=np.ceil(np.maximum(np.maximum(a,b),c)+1).astype(int); mi=np.maximum(mi,0);ma=np.minimum(ma,tam); xx,yy=np.meshgrid(np.arange(mi[0],ma[0]),np.arange(mi[1],ma[1])); xx=xx.ravel();yy=yy.ravel(); d=(b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1])
                if abs(d)<1e-9: continue
                w1=((xx+.5-a[0])*(c[1]-a[1])-(c[0]-a[0])*(yy+.5-a[1]))/d; w2=((b[0]-a[0])*(yy+.5-a[1])-(xx+.5-a[0])*(b[1]-a[1]))/d; w0=1-w1-w2; L=max(np.linalg.norm(a-b),np.linalg.norm(b-c),np.linalg.norm(c-a)); m=min(.9,.75*L/abs(d)); ok=(w0>-m)&(w1>-m)&(w2>-m); Mw.append(np.minimum(np.minimum(w0,w1),w2)[ok]); W=np.clip(np.stack([w0,w1,w2],1)[ok],0,1); W/=W.sum(1)[:,None]; j=vm[q]; X.append(xx[ok]);Y.append(yy[ok]);Pp.append(W@v[j]);Nn.append(W@n[j])
            X=np.concatenate(X);Y=np.concatenate(Y);Pp=np.concatenate(Pp);Nn=np.concatenate(Nn); un=np.argsort(-np.concatenate(Mw),kind='stable'); _,j_=np.unique((Y*tam+X)[un],return_index=True); un=un[j_]; X,Y,Pp,Nn=X[un],Y[un],Pp[un].astype(F),Nn[un].astype(F); Nn/=np.maximum(lon(Nn),1e-6)[:,None]; f=o['fino']; e=max(o['h']*.35,.0006)
            for _ in range(3): d=evalua(f,Pp); Pp=Pp-Nn*np.clip(d,-o['h']*2,o['h']*2)[:,None]*.85
            G=grad(f,Pp,e); G/=np.maximum(lon(G),1e-9)[:,None]; malo=(G*Nn).sum(1)<.05; G[malo]=Nn[malo]; so=np.ones(len(Pp),F); fs_=o['sombra']; q=0.
            for i in range(1,6): d_=o['ao']*(i/5)**1.5; q=q+(d_-evalua(fs_,Pp+Nn*F(d_)))*F(.62**i)/F(d_)*F(1.15)
            so=np.clip(1-q,0.08,1); col,g=o['pinta'](Pp,G); c_[Y,X,:3]=np.clip(col,0,1); c_[Y,X,3]=np.clip(g,0,1); n_[Y,X,:3]=G*.5+.5; n_[Y,X,3]=so; hay[Y,X]=True; mal[k]=(vm,ix,uv)
            print(f"  {s.nom}/{o['parte']}: {len(ix)} caras, {len(Pp)//1000}k puntos, {time.time()-t0:.0f} s",flush=True)
        # rellena alrededor de las islas
        M=hay.astype(np.uint8)
        for _ in range(6):
            ke=np.ones((3,3),np.uint8); D=cv2.dilate(M,ke); nu=(D>0)&(M==0); w=cv2.blur(M.astype(F),(3,3))
            for A in(c_,n_): b=cv2.blur(A*M[...,None],(3,3)); A[nu]=(b/np.maximum(w,1e-6)[...,None])[nu]
            M=D
        for A,q in((c_,'c'),(n_,'n')): cv2.imwrite(f'{RAIZ}/texturas/r_{s.nom}_{q}.png',(np.clip(A,0,1)[...,[2,1,0,3]]*255+.5).astype(np.uint8))
        # junta por partes
        cab={};pos=0; fo=open(f'/tmp/real/{s.nom}.bin','wb'); LE=[[],[],[],[]]
        for pa in dict.fromkeys([o['parte'] for o in s.ob]+[q[0] for q in s.pr]):
            P=[];N=[];U_=[];CO=[];I=[];o_=0
            for k,o in enumerate(s.ob):
                if o['parte']!=pa: continue
                v,n,t=O[k]; vm,ix,uv=mal[k]; P.append(v[vm]*s.E);N.append(n[vm]);U_.append(uv);CO.append(np.tile([1.,1,1,0],(len(vm),1)));I.append(ix.astype(int)+o_);o_+=len(vm)
            for q in s.pr:
                if q[0]!=pa: continue
                P.append(q[1]*s.E);N.append(q[2]);U_.append(np.tile([.0,.0],(len(q[1]),1)));CO.append(np.concatenate([q[4],.02+.98*q[5][:,None]],1));I.append(q[3]+o_);o_+=len(q[1])
            P,N,U_,CO,I=[np.concatenate(q) for q in(P,N,U_,CO,I)]; cab[pa]=dict(nv=len(P),ni=I.size,pos=pos)
            if huesos and pa in huesos: i_,w_=huesos[pa](P/s.E); open(f'/tmp/real/{s.nom}_{pa}.hue','wb').write(i_.astype(np.uint8).tobytes()+np.round(w_*255).astype(np.uint8).tobytes())          # qué huesos tiran de cada punto
            for a in(P,N,U_,CO): b=a.astype(F).tobytes(); fo.write(b); pos+=len(b)
            b=I.astype(np.int32).tobytes(); fo.write(b); pos+=len(b)
            # lejos: color por vértice
            te=(np.clip(U_,0,.9999)*tam).astype(int); tx=c_[te[:,1],te[:,0]]*1.; ao=n_[te[:,1],te[:,0],3]; cc=np.where(CO[:,3:]>0,CO,np.concatenate([tx[:,:3]*(.45+.55*ao)[:,None],tx[:,3:]],1)); 
            po_=(poses or {}).get(pa,[None]); po_=po_ if isinstance(po_,list) else [po_]
            if pa=='cristal': continue
            for w in po_:          # w puede devolver también cómo giran las normales: (puntos, función)
                q=P if w is None else w(P); LE[0].append(q[0] if isinstance(q,tuple) else q);LE[1].append(q[1](N) if isinstance(q,tuple) else N);LE[2].append(cc);LE[3].append(I)
        o_=0;I=[]
        for q,i in zip(LE[0],LE[3]): I.append(i+o_);o_+=len(q)
        P=np.concatenate(LE[0]);N=np.concatenate(LE[1]);cc=np.concatenate(LE[2]);I=np.concatenate(I); _,a,b=np.unique(np.round(P/.004).astype(int),axis=0,return_index=True,return_inverse=True); I=b.ravel()[I]; I=I[(I[:,0]!=I[:,1])&(I[:,1]!=I[:,2])&(I[:,2]!=I[:,0])]; P,cc,N=P[a],cc[a],N[a]; v,t=fs.simplify(P.astype(F),I.astype(np.int32),max(0.,1-lejos/len(I)),agg=5); from scipy.spatial import cKDTree; j=cKDTree(P).query(v)[1]
        k=np.cross(v[t[:,1]]-v[t[:,0]],v[t[:,2]]-v[t[:,0]]); mm=(k*N[j][t].mean(1)).sum(1)>0; t[mm]=t[mm][:,[0,2,1]]; cab['_lejos']=dict(nv=len(v),ni=t.size,pos=pos)
        for a_ in(v,N[j],np.zeros((len(v),2)),cc[j]): b=a_.astype(F).tobytes(); fo.write(b); pos+=len(b)
        fo.write(t.astype(np.int32).tobytes()); fo.close(); json.dump(cab,open(f'/tmp/real/{s.nom}.json','w')); print(s.nom,'listo',{q:w['ni']//3 for q,w in cab.items()},'atlas',at.width,at.height,f'{time.time()-t0:.0f} s')
