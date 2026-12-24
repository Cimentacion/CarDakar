#!/usr/bin/env python3
"""Lo que no son casas: calzada, aceras, arcos sobre la calle, plaza, viaducto, puerto, cables y ladera. Y lo junta todo."""
from ciudad import *
import sys,pickle
# ------------------------------------------------ calzada y aceras: UV en metros (s, lateral); color = (adoquín 0..1, rayas 0..1, paso de cebra 0..1, luz propia)
ADO=lisa([(0,0),(sC+40,0),(sC+90,.0),(sA-90,0),(sA-20,1),(sMi-10,1),(sMi+60,1),(sV,1),(sV+60,.0),(sB-60,0),(sB+30,1),(LAR-120,1),(LAR-60,0)])
RAY=lisa([(0,1),(sA-90,1),(sA-40,0),(sMi,0),(sV,0),(sV+60,1),(sB-60,1),(sB,0),(LAR-100,0),(LAR-50,1)])
CEB=[60,330,600,sC+30]+[float(q) for q in MES]+[sZ+20,sZ+200,sV+330,sB+140,LAR-260]
def tiras(mat,l0,l1,y0,y1,ds=5.,gr='suelo',m=1,col=None,n=None,hacia=(0,1),tira=0,uvm=1.,s0=0.,s1=LAR,uv_v=None,lat=None):
    """superficie a lo largo entre dos líneas laterales (funciones de s)"""
    F=lambda v:v if callable(v) else (lambda s:np.full(np.shape(s),float(v)))
    l0,l1,y0,y1=map(F,(l0,l1,y0,y1)); a=s0
    while a<s1-1e-6:
        b=min(s1,(math.floor(a/TR+1e-9)+1)*TR); k=max(1,int(math.ceil((b-a)/ds-1e-6))); sg=np.linspace(a,b,k+1); u=np.linspace(0,1,m+1); S,Q=np.meshgrid(sg,u,indexing='ij'); L=l0(S)*(1-Q)+l1(S)*Q; Y=y0(S)*(1-Q)+y1(S)*Q; Sm=np.minimum(S,LAR-1e-4) if b>=LAR-1e-6 else S; P=W(np.where(S>=LAR-1e-6,0.,S),L,Y); no=IZ[(np.mod(S,LAR)//PASO).astype(int)%N]; Nn=np.stack([no[...,0]*hacia[0],np.full(S.shape,float(hacia[1])),no[...,1]*hacia[0]],-1); Nn/=np.linalg.norm(Nn,axis=-1)[...,None]
        vv=L if uv_v is None else uv_v(S,L,Y,Q); U=np.stack([S*uvm,vv*uvm],-1); U2=sh(tira,S.ravel(),(L if tira==0 else Y).ravel() if lat is None else lat(S,L,Y).ravel(),(a+b)/2).reshape(*S.shape,2); C_=np.ones((*S.shape,4)) if col is None else col(S,L); i=np.arange(k)[:,None]*(m+1)+np.arange(m); I=np.stack([i,i+1,i+m+2,i,i+m+2,i+m+1],-1).reshape(-1,3); PP=P.reshape(-1,3); t=PP[I]; fn=np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0]); mal=(fn*Nn.reshape(-1,3)[I[:,0]]).sum(1)>0; I=I.copy(); I[mal]=I[mal][:,[0,2,1]]
        A.tri((gr,trozo((a+b)/2)),mat,PP,Nn.reshape(-1,3),U.reshape(-1,2),U2.reshape(-1,2),np.asarray(C_).reshape(-1,4),I); a=b
def colca(S,L):
    c=np.ones((*S.shape,4)); c[...,0]=ADO(S); c[...,1]=RAY(S); c[...,2]=0; return c
tiras('calle',-12.,12.,0.,0.,m=6,col=colca)
for q in CEB:          # pasos de cebra pintados encima
    q=float(q); U=[]; P=[]; n_=11
    for k in range(n_): l0=-11+22*k/n_+.35; l1=l0+22/n_-.7; A.quad(('suelo',trozo(q)),'pintura',[W(q-2,l0,.015),W(q+2,l0,.015),W(q+2,l1,.015),W(q-2,l1,.015)],[(q-2,l0),(q+2,l0),(q+2,l1),(q-2,l1)],[sh(0,[q+a],[b])[0] for a,b in((-2,l0),(2,l0),(2,l1),(-2,l1))],(1,1,1,1.),(0,1,0))
ace=lambda S,L:np.concatenate([np.ones((*S.shape,3))*[1.,.98,.93],np.ones((*S.shape,1))],-1)
pl_=lambda s:ss(sZ+4,sZ+10,np.mod(s,LAR))*(1-ss(sZ+204,sZ+210,np.mod(s,LAR)))
for sg,LL in((1,LI),(-1,LD)):
    tiras('losa',sg*12.35,lambda s,sg=sg,LL=LL:sg*(LL(s)+.6),.15,.17,m=2,col=ace,uvm=1/5.)
    tiras('bordillo',sg*12.,sg*12.35,.15,.15,col=ace,uvm=1.); tiras('bordillo',sg*12.,sg*12.,-.03,.15,col=lambda S,L:np.concatenate([np.ones((*S.shape,3))*.8,np.ones((*S.shape,1))],-1),hacia=(-sg,0),uv_v=lambda S,L,Y,Q:Y,lat=lambda S,L,Y:L)
# ------------------------------------------------ arcos: casas que cruzan la calle
def casa_arco(sm,largo,pis,L=None,est=None,ey=5.2,cl=10.2):
    """un cuerpo de casa sobre la calle con su bóveda"""
    s0,s1=sm-largo/2,sm+largo/2; G=('casas',trozo(sm)); Li,Ld=float(LI(sm))+.3,float(LD(sm))+.3; y=float(yr(sm)); tin=COL[R.integers(len(COL))]; fl=3.7; h0=cl+1.5; H=h0+fl*pis; ax=13.2; sm2=lambda k:sh(0,[sm+k],[0.])[0]
    for s_,f,sgn in((s0,-1,1),(s1,1,-1)):          # las dos caras que se ven al llegar
        t=TG[int(np.mod(s_,LAR)//PASO)%N]*f; a,b=(W(s_,-Ld),W(s_,Li)) if f>0 else (W(s_,Li),W(s_,-Ld)); c=Casa(a[[0,2]],b[[0,2]],y,t,1,s_-5*f*0,s_+.01,G,tin,(0,0)); w=c.w; ce=Li if f<0 else Ld; ce=(Ld if f>0 else Li); c.u2=lambda u,v,s_=s_,f=f:sh(1 if (SOL[[0,2]]@t>0) else 2,[s_+f*1.],[max(v,14.)])[0]
        cx=Ld if f>0 else Li; m=20; an=np.linspace(math.pi,0,m+1); ar=[(cx+ax*math.cos(q),ey+(cl-ey)*math.sin(q)) for q in an]; tm=np.array([1.,.96,.88])
        PL=[(0,-1.),(cx-ax,-1.)]; 
        for x0,x1 in((0,cx-ax),(cx+ax,w)): A.quad(G,'muro',[c.p(x0,-1.),c.p(x1,-1.),c.p(x1,h0),c.p(x0,h0)],[(x0/6.4,1/6.4),(x1/6.4,1/6.4),(x1/6.4,-h0/6.4),(x0/6.4,-h0/6.4)],c.u2(0,8),(*tm,1.),c.N)
        for (x0,v0),(x1,v1) in zip(ar[:-1],ar[1:]): A.quad(G,'muro',[c.p(x0,v0),c.p(x1,v1),c.p(x1,h0),c.p(x0,h0)],[(x0/6.4,-v0/6.4),(x1/6.4,-v1/6.4),(x1/6.4,-h0/6.4),(x0/6.4,-h0/6.4)],c.u2(0,12),(*tm,1.),c.N)
        q=tir('sillar'); o=0.; r2=[(cx+(ax+.95)*math.cos(z),ey+(cl-ey+.95)*math.sin(z)) for z in an]
        for k in range(m): d=math.hypot(ar[k+1][0]-ar[k][0],ar[k+1][1]-ar[k][1])/4.; o0=o%1.; o=o0+d; o0,o1=(o0,o) if o<=1 else (o0-(o-1),1.); A.quad(G,'casa',[c.p(*ar[k],.12),c.p(*ar[k+1],.12),c.p(*r2[k+1],.12),c.p(*r2[k],.12)],[(q[0]+(q[2]-q[0])*o0,q[3]),(q[0]+(q[2]-q[0])*o1,q[3]),(q[0]+(q[2]-q[0])*o1,q[1]),(q[0]+(q[2]-q[0])*o0,q[1])],c.u2(0,12),(1,1,1,1.),c.N)
        c.listel(-.1,w+.1,h0-.2,.45,.28,'imposta'); nb=int(round((w-1)/3.05)); bw=(w-1)/nb; vk=[VN[R.integers(len(VN))] for _ in range(nb)]
        for p in range(pis):
            v=h0+p*fl
            for x0,x1 in((0,.5),(w-.5,w)): qs=tir('sillar'); A.quad(G,'casa',[c.p(x0,v),c.p(x1,v),c.p(x1,v+fl),c.p(x0,v+fl)],[(qs[0],qs[1]),(qs[0],qs[3]),(qs[2],qs[3]),(qs[2],qs[1])],c.u2(x0,v),(*c.t,1.),c.N)
            for i in range(nb):
                k=BA[R.integers(2)] if p==0 and R.random()<.5 else vk[i]; b_=(fl-.62)/fl if p==pis-1 else 1.; u=.5+i*bw; c.cara(u,u+bw,v,v+fl*b_,cel(*k),t1=b_); b_<1 and c.cara(u,u+bw,v+fl*b_,v+fl,cel(*k),so=0.,t0=b_)
                if k in BA: c.balcon(u+bw/2-1.1,u+bw/2+1.1,v+.1,R.integers(3))
        c.listel(-.12,w+.12,H-.10,.78,.48,'cornisa')
        if f<0: tejado(c,H+.66,largo,'dos',G,al=3.4)
        if f<0: [c.canto('farol',cx+sg*(ax+.9),ey-.6,ey+.7,.05,1.35,espejo=sg<0) for sg in(-1,1)]
    m=20; an=np.linspace(0,math.pi,m+1)          # bóveda y pasillo
    for k in range(m):
        L0,L1=ax*math.cos(an[k]),ax*math.cos(an[k+1]); v0,v1=ey+(cl-ey)*math.sin(an[k]),ey+(cl-ey)*math.sin(an[k+1]); mid=(an[k]+an[k+1])/2; z=IZ[int(np.mod(sm,LAR)//PASO)%N]; no=-(V(z[0],0,z[1])*math.cos(mid)+V(0,1,0)*math.sin(mid)*.8); nn=4
        for j in range(nn): a,b=s0+(s1-s0)*j/nn,s0+(s1-s0)*(j+1)/nn; bo=min(j,nn-1-j)/2.; g=.95-.35*bo; o0,o1=k*1.0,(k+1)*1.0; P=[W(a,L0,y+v0,True),W(b,L0,y+v0,True),W(b,L1,y+v1,True),W(a,L1,y+v1,True)]; A.quad(G,'muro',P,[(a/6.4,o0/3.2),(b/6.4,o0/3.2),(b/6.4,o1/3.2),(a/6.4,o1/3.2)],sm2(0),(g,g*.95,g*.86,0.),no)
    for sg in(1,-1):
        z=IZ[int(np.mod(sm,LAR)//PASO)%N]*-sg; A.quad(G,'muro',[W(s0,sg*ax,y-1.4,True),W(s1,sg*ax,y-1.4,True),W(s1,sg*ax,y+ey,True),W(s0,sg*ax,y+ey,True)],[(0,1.4/6.4),(largo/6.4,1.4/6.4),(largo/6.4,-ey/6.4),(0,-ey/6.4)],sm2(0),(.72,.68,.62,0.),V(z[0],0,z[1])); LIM.append((s0-1.5,s1+1.5,13.0 if sg>0 else 999,-13.0 if sg<0 else -999))
        q=[W(s0,sg*ax)[[0,2]],W(s1,sg*ax)[[0,2]],W(s1,sg*(ax+14))[[0,2]],W(s0,sg*(ax+14))[[0,2]]]; bulto(q,y+H)
    q=[W(s0,-ax-1)[[0,2]],W(s1,-ax-1)[[0,2]],W(s1,ax+1)[[0,2]],W(s0,ax+1)[[0,2]]]; bulto(q,y+H+1.5,y+cl-1.); TECHO.append((s0-2,s1+2,cl-1.2))
TECHO=[]; ARC=[]
def arco(sm,largo,pis,**k): casa_arco(sm,largo,pis,**k); ARC.append((sm-largo/2-.1,sm+largo/2+.1))
def barrio(s0,s1,sg,L,**k):
    """hilera que se interrumpe donde hay un arco"""
    a=s0
    for p,q in sorted(ARC):
        if q<=a or p>=s1: continue
        if p-a>5: hilera(a,p,sg,L,**k)
        a=q
    if s1-a>5: hilera(a,s1,sg,L,**k)
FASE=sys.argv[1] if len(sys.argv)>1 else 'todo'
arco(sA+95,13,3); arco(sA+215,16,2); arco(sA+330,11,4); arco(sA+470,18,3); arco(sA+600,12,2); arco(sB+75,12,3); arco(sB+395,14,2); arco(sB+640,11,3); arco(sB+905,13,2); arco(sC+420,15,3,cl=11.4); arco(sMi+300,12,2)
# puerto: casas altas y estrechas a la derecha; a la izquierda, el muelle
barrio(LAR-60,LAR,-1,LD,com=.75,pis=(4,7),an=(6.5,10.5)); barrio(0,sC-20,-1,LD,com=.75,pis=(4,7),an=(6.5,10.5),hueco=.14)
barrio(sC-105,sC-20,1,LI,com=.8,pis=(3,5))
# cuesta del trole: edificios señoriales
for sg,L in((1,LI),(-1,LD)): barrio(sC-20,sA,sg,L,com=.92,pis=(4,7),an=(10,18),hueco=.10,est=['normal','balcones','azulejo','galeria','normal','sillar'],tipo=['mansarda','mansarda','dos','azotea'])
# los arcos
for sg,L in((1,LI),(-1,LD)): barrio(sA,sZ,sg,L,com=.45,pis=(4,7),an=(6.5,12),hueco=.18)
barrio(sZ,sMi,-1,LD,com=.6,pis=(3,6),an=(9,15)); barrio(sMi,sV-10,1,LI,com=.45,pis=(3,6),hueco=.18)
barrio(sMi,sMi+110,-1,LD,com=.4,pis=(2,4),abajo=16.); barrio(sMi+262,sMi+338,-1,LD,com=.4,pis=(2,4),abajo=16.)
# puente habitado del viaducto y bajada de las brujas
for sg,L in((1,LI),(-1,LD)): barrio(sV+300,sV+430,sg,L,com=.8,pis=(2,5),an=(6,9),hueco=0,fo=7.5,abajo=8.,tipo=['dos','dos','piñon']); barrio(sB,LAR-60,sg,L,com=.55,pis=(3,6),an=(6.5,12),hueco=.17,abajo=9.)
barrio(sV,sV+40,1,LI,pis=(3,5)); 
