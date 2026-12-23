#!/usr/bin/env python3
"""Constructor de piezas con color por vértice. y arriba, z hacia delante, x a la izquierda. Colores sRGB 0-255.
uv.x = cuánto mece el viento · uv.y = brillo propio · alfa libre."""
import numpy as np, math
V=lambda *a:np.array(a,float)
lin=lambda c:np.where(c<=.04045,c/12.92,((np.maximum(c,0)+.055)/1.055)**2.4)
def rot(ax,g):
    c,s=math.cos(g),math.sin(g); return {'x':np.array([[1,0,0],[0,c,-s],[0,s,c]]),'y':np.array([[c,0,s],[0,1,0],[-s,0,c]]),'z':np.array([[c,-s,0],[s,c,0],[0,0,1]])}[ax]
class Pieza:
    def __init__(s): s.v=[];s.n=[];s.c=[];s.u=[];s.w=[];s.g=[]; s.pila=[(np.eye(3),np.zeros(3))]; s.mat='pieza'; s.m=[]
    # marco
    def en(s,t=(0,0,0),ry=0,rx=0,rz=0,e=1.):
        R,o=s.pila[-1]; Q=rot('y',ry)@rot('x',rx)@rot('z',rz)*e; s.pila.append((R@Q,R@np.asarray(t,float)+o)); return s
    def __enter__(s): return s
    def __exit__(s,*a): s.pila.pop()
    def tris(s,p,n,c,mece=0.,luz=0.,uv2=None,mat=None):
        p=np.asarray(p,float).reshape(-1,3); n=np.asarray(n,float).reshape(-1,3); R,o=s.pila[-1]; k=np.cbrt(abs(np.linalg.det(R))); 
        c=np.asarray(c,float); c=np.broadcast_to(c,(len(p),3)) if c.ndim==1 else c.reshape(-1,3)
        q=p@R.T+o; nn=n@(R/k).T; nn/=np.maximum(np.linalg.norm(nn,axis=1),1e-9)[:,None]
        # sentido horario visto de frente (Godot)
        t=q.reshape(-1,3,3); fn=np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0]); mal=(fn*nn.reshape(-1,3,3).mean(1)).sum(1)>0; ix=np.arange(len(p)).reshape(-1,3); ix[mal]=ix[mal][:,[0,2,1]]; ix=ix.ravel()
        m=np.broadcast_to(np.asarray(mece,float),(len(p),)); l=np.broadcast_to(np.asarray(luz,float),(len(p),)); u2=np.zeros((len(p),2)) if uv2 is None else np.asarray(uv2,float).reshape(-1,2)
        s.v.append(q[ix]);s.n.append(nn[ix]);s.c.append(np.array(c)[ix]);s.u.append(np.stack([m,l],1)[ix]);s.w.append(u2[ix]);s.m+= [mat or s.mat]*(len(p)//3)
        return s
    def cuad(s,a,b,c,d,col,n=None,**k):
        a,b,c,d=[np.asarray(q,float) for q in(a,b,c,d)]
        if n is None: n=np.cross(b-a,c-a); n=n/max(np.linalg.norm(n),1e-9)
        n=np.asarray(n,float); nn=[n]*6 if n.ndim==1 else [n[0],n[1],n[2],n[0],n[2],n[3]]
        col=np.asarray(col,float); cc=[col]*6 if col.ndim==1 else [col[0],col[1],col[2],col[0],col[2],col[3]]
        for q in('uv2','mece'):
            if q in k and np.ndim(k[q])>0: u=np.asarray(k[q]); k[q]=u[[0,1,2,0,2,3]]
        return s.tris([a,b,c,a,c,d],nn,cc,**k)
    def caja(s,x0,x1,y0,y1,z0,z1,col,sin='',ar=1.08,ab=.82,**k):
        """caras con luz de siempre: arriba clara, abajo oscura. sin: a r i d f t"""
        col=np.asarray(col,float); P=lambda x,y,z:(x,y,z)
        F=dict(d=((x0,y0,z0),(x0,y0,z1),(x0,y1,z1),(x0,y1,z0),(-1,0,0)),i=((x1,y0,z1),(x1,y0,z0),(x1,y1,z0),(x1,y1,z1),(1,0,0)),f=((x1,y0,z0),(x0,y0,z0),(x0,y1,z0),(x1,y1,z0),(0,0,-1)),t=((x0,y0,z1),(x1,y0,z1),(x1,y1,z1),(x0,y1,z1),(0,0,1)),r=((x0,y1,z1),(x1,y1,z1),(x1,y1,z0),(x0,y1,z0),(0,1,0)),a=((x0,y0,z0),(x1,y0,z0),(x1,y0,z1),(x0,y0,z1),(0,-1,0)))
        for q,f in F.items():
            if q in sin: continue
            c=col*ar if q=='r' else (col*ab if q=='a' else np.array([col*ab,col*ab,col,col])); s.cuad(*f[:4],c,n=np.array(f[4],float),**k)
        return s
    def torno(s,perf,lad,col,c=(0,0,0),liso=True,tapa='',fac=False,ax=1,az=1,a0=0.,a1=None,mece=0.,luz=0.):
        """perf [(r,y)] o [(r,y,color)] de abajo arriba"""
        pr=[(q[0],q[1]) for q in perf]; cs=[np.asarray(q[2] if len(q)>2 else col,float) for q in perf]; a1=math.tau if a1 is None else a1; an=np.linspace(a0,a1,lad+1); c=np.asarray(c,float)
        X=np.array([[[r*math.sin(a)*ax,y,r*math.cos(a)*az] for a in an] for r,y in pr])+c
        ns=[]
        for i in range(len(pr)):
            t=[]
            if i>0: d=V(pr[i][0]-pr[i-1][0],pr[i][1]-pr[i-1][1]); t.append((d[1],-d[0]))
            if i<len(pr)-1: d=V(pr[i+1][0]-pr[i][0],pr[i+1][1]-pr[i][1]); t.append((d[1],-d[0]))
            ns.append(t)
        for i in range(len(pr)-1):
            d=V(pr[i+1][1]-pr[i][1],-(pr[i+1][0]-pr[i][0])); d/=max(np.linalg.norm(d),1e-9)
            def nn(j,a):
                if not liso: q=d
                else: q=np.sum([V(*u)/max(np.linalg.norm(u),1e-9) for u in ns[j]],0); q=q/max(np.linalg.norm(q),1e-9); q=d if q@d<.6 else q
                return V(q[0]*math.sin(a),q[1],q[0]*math.cos(a))
            for k in range(lad):
                am=(an[k]+an[k+1])/2; A,B_=(am,am) if fac else (an[k],an[k+1])
                s.cuad(X[i,k],X[i,k+1],X[i+1,k+1],X[i+1,k],[cs[i],cs[i],cs[i+1],cs[i+1]],n=np.array([nn(i,A),nn(i,B_),nn(i+1,B_),nn(i+1,A)]),luz=luz,mece=np.array([0 if np.ndim(mece)==0 else mece[i]]*2+[0 if np.ndim(mece)==0 else mece[i+1]]*2)+(mece if np.ndim(mece)==0 else 0))
        for q,i,n in(('a',0,-1),('r',-1,1)):
            if q in tapa:
                o=c+V(0,pr[i][1],0)
                for k in range(lad): s.tris([o,X[i,k],X[i,k+1]],[V(0,n,0)]*3,cs[i],luz=luz)
        return s
    def tubo(s,P,r,lad,col,tapa=True,mece=None,luz=0.):
        """tubo por una lista de puntos; r número o lista"""
        P=np.asarray(P,float); m=len(P); r=np.broadcast_to(np.asarray(r,float),(m,)); col=np.asarray(col,float); col=np.broadcast_to(col,(m,3)) if col.ndim==1 else col
        T=np.gradient(P,axis=0); T/=np.linalg.norm(T,axis=1)[:,None]; u=np.cross(T[0],V(0,0,1) if abs(T[0][2])<.9 else V(1,0,0)); u/=np.linalg.norm(u); R=[]
        for i in range(m):
            u=u-T[i]*(u@T[i]); u/=np.linalg.norm(u); w=np.cross(T[i],u); R.append([(u*math.cos(a)+w*math.sin(a)) for a in np.linspace(0,math.tau,lad+1)])
        R=np.array(R); X=P[:,None]+R*r[:,None,None]; mc=np.zeros(m) if mece is None else np.asarray(mece,float)
        for i in range(m-1):
            for k in range(lad): s.cuad(X[i,k],X[i,k+1],X[i+1,k+1],X[i+1,k],[col[i],col[i],col[i+1],col[i+1]],n=np.array([R[i,k],R[i,k+1],R[i+1,k+1],R[i+1,k]]),mece=np.array([mc[i],mc[i],mc[i+1],mc[i+1]]),luz=luz)
        if tapa:
            for i,sg in((0,-1),(m-1,1)):
                for k in range(lad): s.tris([P[i],X[i,k],X[i,k+1]],[T[i]*sg]*3,col[i],mece=mc[i],luz=luz)
        return s
    def bola(s,c,r,col,lad=8,an=6,ax=1.,ay=1.,az=1.,ruido=0.,sem=1,col2=None,mece=0.,corte=-1.,fac=False):
        """bola (o mata) deformada con ruido; col2 = color de abajo"""
        rg=np.random.default_rng(abs(int(sem))); f=[rg.normal(0,1,3) for _ in range(5)]; ph=rg.uniform(0,6,5); th=np.linspace(math.pi,0,an+1); X=np.zeros((an+1,lad+1,3)); 
        for i,t in enumerate(th):
            y=max(math.cos(t),corte)
            for k in range(lad+1):
                a=k*math.tau/lad; d=V(math.sin(t)*math.sin(a),y,math.sin(t)*math.cos(a)); q=1+ruido*sum(math.sin(3.1*(f[j]@d)+ph[j]) for j in range(5))/2.4; X[i,k]=d*q
        X[:,-1]=X[:,0]; E=V(ax,ay,az)*r; Xp=X*E+np.asarray(c,float); du=np.roll(Xp[:,:-1],-1,1)-np.roll(Xp[:,:-1],1,1); du=np.concatenate([du,du[:,:1]],1); dv=np.gradient(Xp,axis=0); N=np.cross(dv,du); L=np.linalg.norm(N,axis=2)[...,None]; rad=(X/np.linalg.norm(X,axis=2)[...,None]); N=np.where(L>1e-6,N/np.maximum(L,1e-9),rad); N*=np.sign((N*rad).sum(2))[...,None]; N[0]=rad[0];N[-1]=rad[-1]
        c1=np.asarray(col,float); c2=c1*.62 if col2 is None else np.asarray(col2,float)
        for i in range(an):
            for k in range(lad):
                h=[(X[j,0,1]+1)/2 for j in(i,i+1)]; cc=[c2+(c1-c2)*np.clip(q*1.25-.05,0,1.0) for q in h]
                P=[Xp[i,k],Xp[i,k+1],Xp[i+1,k+1],Xp[i+1,k]]; n=np.array([N[i,k],N[i,k+1],N[i+1,k+1],N[i+1,k]])
                if fac: q=n.mean(0); n=np.array([q]*4)/np.linalg.norm(q)
                if i==0: s.tris([P[0],P[2],P[3]],[n[0],n[2],n[3]],[cc[0],cc[1],cc[1]],mece=mece)
                elif i==an-1: s.tris([P[0],P[1],P[2]],[n[0],n[1],n[2]],[cc[0],cc[0],cc[1]],mece=mece)
                else: s.cuad(*P,[cc[0],cc[0],cc[1],cc[1]],n=n,mece=mece)
        return s
    def extruye(s,pol,z0,z1,col,cl=None,eje='z',tapas=True):
        """polígono [(x,y)] antihorario extruido en z"""
        import mapbox_earcut as ec
        pol=np.asarray(pol,float); m=len(pol); ar=(pol[:,0]*np.roll(pol[:,1],-1)-np.roll(pol[:,0],-1)*pol[:,1]).sum(); pol=pol if ar>0 else pol[::-1]; f=(lambda x,y,z:(x,y,z)) if eje=='z' else ((lambda x,y,z:(z,y,-x)) if eje=='x' else (lambda x,y,z:(x,z,-y)))
        for i in range(m):
            a,b=pol[i],pol[(i+1)%m]; d=b-a; n=V(*f(d[1],-d[0],0)); s.cuad(f(*a,z0),f(*b,z0),f(*b,z1),f(*a,z1),cl if cl is not None else np.asarray(col,float)*.9,n=n/max(np.linalg.norm(n),1e-9))
        if tapas:
            t=ec.triangulate_float64(pol,np.array([m],np.uint32)).reshape(-1,3)
            for z,sg in((z0,-1),(z1,1)):
                n=V(*f(0,0,sg)); s.tris([f(*pol[i],z) for q in t for i in q],[n]*(3*len(t)),col)
        return s
    def une(s,o,t=(0,0,0),ry=0,e=1.,tinte=None):
        """mete otra pieza dentro"""
        for v,n,c,u,w,a,b in [(*q,) for q in s._bl(o)]:
            pass
        return s
    # salida
    def malla(s):
        """[(material,v,n,uv,uv2,c,i)] con los vértices repetidos juntados"""
        v=np.vstack(s.v);n=np.vstack(s.n);c=np.vstack(s.c);u=np.vstack(s.u);w=np.vstack(s.w); mt=np.array(s.m); r=[]
        for mm in dict.fromkeys(s.m):
            q=np.repeat(mt==mm,3); A=np.hstack([v[q].round(4),n[q].round(2),c[q].round(1),u[q].round(3),w[q].round(4)]); _,ia,inv=np.unique(A,axis=0,return_index=True,return_inverse=True); B=[k[q][ia] for k in(v,n,u,w,c)]
            r.append((mm,B[0],B[1],B[2],B[3],np.hstack([lin(np.clip(B[4]/255,0,1)),np.ones((len(ia),1))]),inv.ravel()))
        return r
    def ntri(s): return len(s.m)
