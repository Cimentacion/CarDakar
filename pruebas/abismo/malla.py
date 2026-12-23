#!/usr/bin/env python3
"""Constructor de la ruta al abismo: todo son rejillas de triángulos con normal, albedo, textura (en metros) y luz propia, repartidas en
trozos de 100 m. La luz la calcula luego cuece.c. y arriba, x a la izquierda de z, sentido horario visto de frente (Godot)."""
import numpy as np, math, json
B=np.load('/tmp/abismo/base.npz',allow_pickle=True); PT,TG,IZ,CU,YR,zi,SS=[B[k] for k in('PT','TG','IZ','CU','YR','zi','s')]; LAR=float(B['LAR']); N=len(SS); M={q[0]:(float(q[1]),float(q[2])) for q in B['marcas']}; zin=B['zin']; META=float(B['META']); SAL=float(B['SAL'])
PASO=5.0; TR=100.0
V=lambda *a:np.array(a,float)
lin=lambda c:np.where(np.asarray(c)<=.04045,np.asarray(c)/12.92,((np.maximum(c,0)+.055)/1.055)**2.4)
C=lambda *a:lin(np.array(a,float)/255)          # color sRGB 0-255 → lineal
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((np.asarray(x,float)-a)/(b-a),0,1))
def ruido(x,z,esc,sem):
    r=np.random.default_rng(sem); g=r.random((256,256)); u=np.asarray(x)/esc;v=np.asarray(z)/esc; i=np.floor(u).astype(int);j=np.floor(v).astype(int); f=u-i;h=v-j; f=f*f*(3-2*f);h=h*h*(3-2*h); G=lambda a,b:g[(i+a)%256,(j+b)%256]
    return (G(0,0)*(1-f)+G(1,0)*f)*(1-h)+(G(0,1)*(1-f)+G(1,1)*f)*h
def fbm(x,z,esc,sem,o=4):
    t=0;a=.5;q=0
    for k in range(o): t=t+a*ruido(x,z,esc/2**k,sem+k*7);q+=a;a*=.5
    return t/q
def cresta(x,z,esc,sem,o=4):
    t=0;a=.5;q=0
    for k in range(o): t=t+a*(1-np.abs(2*ruido(x,z,esc/2**k,sem+k*7)-1))**1.6;q+=a;a*=.5
    return t/q
# ------------------------------------------------ marco de la carretera
def fr(s):
    s=np.clip(np.asarray(s,float),0,LAR-1e-6); i=(s/PASO).astype(int); f=(s/PASO-i)[...,None]; j=np.minimum(i+1,N-1); p=PT[i]*(1-f)+PT[j]*f; t=TG[i]*(1-f)+TG[j]*f; t=t/np.linalg.norm(t,axis=-1)[...,None]; return p,t,np.stack([t[...,1],-t[...,0]],-1),YR[i]*(1-f[...,0])+YR[j]*f[...,0]
def W(s,l,y=0.,absy=False):
    """punto del mundo a s metros, l a la izquierda e y sobre la rasante (o y absoluta)"""
    s,l,y=np.broadcast_arrays(np.asarray(s,float),np.asarray(l,float),np.asarray(y,float)); p,t,z,yr=fr(s); q=p+z*l[...,None]; return np.stack([q[...,0],y if absy else yr+y,q[...,1]],-1)
# ------------------------------------------------ almacén
class Alm:
    def __init__(s): s.b=[]
    def mete(s,gr,mat,P,N_,A,U,I,E=None,cap=0,U2=None):
        """gr=(grupo,trozo) · cap: 0 normal · 1 solo se ve (no tapa luz) · 2 solo tapa luz (no se dibuja)"""
        P=np.asarray(P,float).reshape(-1,3); N_=np.asarray(N_,float).reshape(-1,3); I=np.asarray(I,int).reshape(-1,3); A=np.broadcast_to(np.asarray(A,float),P.shape); U=np.asarray(U,float).reshape(-1,2); E=np.broadcast_to(np.zeros(3) if E is None else np.asarray(E,float),P.shape); U2=np.zeros((len(P),2)) if U2 is None else np.broadcast_to(np.asarray(U2,float),(len(P),2))
        # orientación
        t=P[I]; fn=np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0]); ok=np.linalg.norm(fn,axis=1)>1e-7; I=I[ok]; fn=fn[ok]; mal=(fn*N_[I].mean(1)).sum(1)>0; I=I.copy(); I[mal]=I[mal][:,[0,2,1]]
        if len(I): s.b.append((gr,mat,P,N_,A.copy(),U,I,E.copy(),cap,U2.copy()))
AL=Alm()
def trozo(s): return int(np.clip(s,0,LAR-1)//TR)
def rejilla(gr,mat,P,A,U,hacia=None,E=None,cap=0,U2=None,liso=True,N_=None):
    """rejilla (n,m,3); normales por diferencias; hacia = punto/dirección (n,m,3) al que miran"""
    n,m=P.shape[:2]
    if N_ is None:
        d1=np.gradient(P,axis=0) if n>1 else 0*P; d2=np.gradient(P,axis=1); N_=np.cross(d1,d2); L=np.linalg.norm(N_,axis=-1)[...,None]; N_=N_/np.maximum(L,1e-9)
        if hacia is not None:
            sg=np.sign((N_*np.broadcast_to(hacia,P.shape)).sum(-1)); sg=np.where(sg==0,1,sg)[...,None]; N_=N_*sg
    i=np.arange(n-1)[:,None]*m+np.arange(m-1); I=np.stack([i,i+1,i+m+1,i,i+m+1,i+m],-1).reshape(-1,3)
    AL.mete(gr,mat,P.reshape(-1,3),N_.reshape(-1,3),np.broadcast_to(A,P.shape).reshape(-1,3),U.reshape(-1,2),I,None if E is None else np.broadcast_to(E,P.shape).reshape(-1,3),cap,None if U2 is None else np.broadcast_to(U2,(n,m,2)).reshape(-1,2))
def cortes(s0,s1,ds):
    """metros de s0 a s1 cada ds como mucho, pasando siempre por los múltiplos de 100"""
    q=[s0]+[k*TR for k in range(int(s0//TR)+1,int(np.ceil(s1/TR)))]+[s1]; r=[]
    for a,b in zip(q[:-1],q[1:]):
        if b-a<1e-6: continue
        n=max(1,int(np.ceil((b-a)/ds-1e-6))); r.append(np.linspace(a,b,n+1))
    return r
def f_(v): return v if callable(v) else (lambda s:np.full(np.shape(s),float(v)))
def tira(grupo,mat,s0,s1,l0,y0,l1,y1,A,ds=3.5,dl=3.5,hacia=(0,1),E=None,cap=0,uv0=0.,U2=None,n=None,absy=False,luz_fn=None,alb_fn=None):
    """superficie a lo largo de la carretera entre dos líneas (l,y) que pueden cambiar con s. hacia = (l,y) hacia donde mira"""
    l0,y0,l1,y1=map(f_,(l0,y0,l1,y1))
    for sg in cortes(s0,s1,ds):
        d=np.hypot(l1(sg)-l0(sg),y1(sg)-y0(sg)).max(); m=n or max(1,int(np.ceil(d/dl-1e-6))); u=np.linspace(0,1,m+1); S,Q=np.meshgrid(sg,u,indexing='ij'); L=l0(S)*(1-Q)+l1(S)*Q; Y=y0(S)*(1-Q)+y1(S)*Q; P=W(S,L,Y,absy); _,_,iz,_=fr(S); h=np.stack([iz[...,0]*hacia[0],np.full(S.shape,float(hacia[1])),iz[...,1]*hacia[0]],-1)
        dist=np.hypot(l1(S)-l0(S),y1(S)-y0(S))*Q+uv0; AA=A if alb_fn is None else alb_fn(S,L,Y); rejilla((grupo,trozo((sg[0]+sg[-1])/2)),mat,P,AA,np.stack([S,dist],-1),h,E,cap,U2)
def quad(gr,mat,a,b,c,d,A,hacia,t=3.5,E=None,cap=0,uv=None,U2=None,alb=None):
    """cuatro esquinas a→b→c→d (a-b = u, a-d = v)"""
    a,b,c,d=[np.asarray(q,float) for q in(a,b,c,d)]; lu=max(np.linalg.norm(b-a),np.linalg.norm(c-d)); lv=max(np.linalg.norm(d-a),np.linalg.norm(c-b)); n=max(1,int(np.ceil(lu/t-1e-6))); m=max(1,int(np.ceil(lv/t-1e-6))); u,v=np.meshgrid(np.linspace(0,1,n+1),np.linspace(0,1,m+1),indexing='ij'); u=u[...,None];v=v[...,None]
    P=(a*(1-u)+b*u)*(1-v)+(d*(1-u)+c*u)*v; o=(0,0) if uv is None else uv; rejilla(gr,mat,P,A,np.concatenate([u*lu+o[0],v*lv+o[1]],-1),np.asarray(hacia,float),E,cap,U2)
def caja(s,l,y,ts,tl,ty,A,mat='hormigon',grupo='in',giro=0.,sin='',t=3.5,E=None,U2=None,cap=0,absy=False,luz=''):
    """caja centrada en (s,l), apoyada en y; medidas a lo largo, a lo ancho y de alto. sin: caras que no hacen falta (r techo, a suelo, i d lados, f atrás, t delante)"""
    p,tg,iz,yr=fr(s); c=W(s,l,y,absy); T=V(tg[0],0,tg[1]); Z=V(iz[0],0,iz[1]); g=math.cos(giro),math.sin(giro); T,Z=T*g[0]+Z*g[1],Z*g[0]-T*g[1]; T=T*ts/2;Z=Z*tl/2; Y=V(0,ty,0); gr=(grupo,trozo(s)); uo=(s-ts/2,y)
    F=dict(i=(c+Z-T,c+Z+T,Z,ts),d=(c-Z+T,c-Z-T,-Z,ts),t=(c+T+Z,c+T-Z,T,tl),f=(c-T-Z,c-T+Z,-T,tl))
    for k,(a,b,n,_) in F.items():
        if k in sin: continue
        quad(gr,mat,a,b,b+Y,a+Y,A,n,t,E if (E is not None and (not luz or k in luz)) else None,cap,uv=(uo[0] if k in 'id' else l-tl/2,y),U2=U2)
    if 'r' not in sin: quad(gr,mat,c-T-Z+Y,c+T-Z+Y,c+T+Z+Y,c-T+Z+Y,A,(0,1,0),t,E if (E is not None and (not luz or 'r' in luz)) else None,cap,uv=(uo[0],l-tl/2),U2=U2)
    if 'a' not in sin: quad(gr,mat,c-T-Z,c+T-Z,c+T+Z,c-T+Z,A,(0,-1,0),t,E if (E is not None and (not luz or 'a' in luz)) else None,cap,uv=(uo[0],l-tl/2),U2=U2)
def torno(c,perf,lad,A,mat='hormigon',gr=('in',0),t=3.5,a0=0.,a1=math.tau,E=None,dentro=False,U2=None,cap=0,uo=0.,ru=None,al=None):
    """perfil [(r,y)] girado alrededor de la vertical que pasa por c (y absoluta = c.y + y)"""
    c=np.asarray(c,float); q=[np.asarray(perf[0],float)]
    for a,b in zip(perf[:-1],perf[1:]):
        a=np.asarray(a,float);b=np.asarray(b,float); n=max(1,int(np.ceil(np.linalg.norm(b-a)/t-1e-6))); q+= [a+(b-a)*k/n for k in range(1,n+1)]
    q=np.array(q); an=np.linspace(a0,a1,lad+1); R_=q[:,0][:,None]*np.ones(lad+1); AN=np.ones(len(q))[:,None]*an; Y=q[:,1][:,None]*np.ones(lad+1)
    if ru is not None: R_=R_*ru(AN,Y)
    P=np.stack([c[0]+R_*np.sin(AN),c[1]+Y,c[2]+R_*np.cos(AN)],-1); h=np.stack([np.sin(AN),0*AN,np.cos(AN)],-1); d=np.gradient(q,axis=0); plano=np.abs(d[:,1])<np.abs(d[:,0])*.05; dv=np.r_[0,np.cumsum(np.hypot(*np.diff(q,axis=0).T))]
    if ru is None:
        nn=np.stack([d[:,1],-d[:,0]],-1); nn/=np.maximum(np.linalg.norm(nn,axis=1),1e-9)[:,None]; sg=-1 if dentro else 1; N_=np.stack([nn[:,0][:,None]*np.sin(AN),nn[:,1][:,None]*np.ones_like(AN),nn[:,0][:,None]*np.cos(AN)],-1)*sg
    else: N_=None
    rejilla(gr,mat,P,A if al is None else al(AN,Y),np.stack([AN*np.maximum(q[:,0].max(),.1)+uo,dv[:,None]*np.ones(lad+1)],-1),h*(-1 if dentro else 1),E,cap,U2,N_=N_)
def disco(c,r0,r1,lad,A,mat,gr,arriba=True,t=3.5,E=None,U2=None,cap=0,a0=0.,a1=math.tau):
    n=max(1,int(np.ceil((r1-r0)/t))); r=np.linspace(r0,r1,n+1); an=np.linspace(a0,a1,lad+1); R_,AN=np.meshgrid(r,an,indexing='ij'); P=np.stack([c[0]+R_*np.sin(AN),np.full(R_.shape,float(c[1])),c[2]+R_*np.cos(AN)],-1); rejilla(gr,mat,P,A,np.stack([P[...,0],P[...,2]],-1),V(0,1 if arriba else -1,0),E,cap,U2)
def tubo(P,r,lad,A,mat,gr,U2=None,E=None,cap=0):
    P=np.asarray(P,float); m=len(P); r=np.broadcast_to(np.asarray(r,float),(m,)); T=np.gradient(P,axis=0); T/=np.linalg.norm(T,axis=1)[:,None]; u=np.cross(T[0],V(0,0,1) if abs(T[0][2])<.9 else V(1,0,0)); u/=np.linalg.norm(u); R_=[]
    for i in range(m):
        u=u-T[i]*(u@T[i]); u/=np.linalg.norm(u); w=np.cross(T[i],u); a=np.linspace(0,math.tau,lad+1); R_.append(u*np.cos(a)[:,None]+w*np.sin(a)[:,None])
    R_=np.array(R_); X=P[:,None]+R_*r[:,None,None]; dv=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]; rejilla(gr,mat,X,A,np.stack([dv[:,None]*np.ones(lad+1),np.linspace(0,math.tau*r.max(),lad+1)*np.ones((m,1))],-1),R_,E,cap,U2,N_=R_)
