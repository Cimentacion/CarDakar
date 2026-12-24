#!/usr/bin/env python3
"""Piezas de la tumba: suelo en escalones, muro, bóveda y las piezas sueltas que se caen (las coloca scripts/Tumba.gd). → /tmp/real/tumba.{json,bin}; luego importa.gd -- tumba"""
import numpy as np, json, math
F=np.float32; TAU=math.tau; rg=np.random.default_rng(11)
O=[245,205,167,131,97,40]; WK=[215,177,141,107,34]; Y=[0,-5,-10,-15,-20]          # borde de fuera, murete de dentro y altura de cada anillo (igual en Tumba.gd)
def alto(r):
    r=np.asarray(r,float); y=np.full(r.shape,0.)
    for k in range(4): a,b=WK[k]-.8,O[k+1]; t=np.clip((a-r)/(a-b),0,1); y=y-5*t*t*(3-2*t)
    t=np.clip((33-r)/19,0,1); return y+2.2*t*t*(3-2*t)
def techo(r): r=np.asarray(r,float); return 22+58*np.clip(1-(r/262)**2,0,1)**.8
FU=[]          # antorchas: braseros en los muretes y entre los colosos
for k in range(5): n=[24,20,16,12,8][k]; FU+=[(WK[k]*math.cos(a),alto(WK[k]-0.)+2.6 if False else Y[k]+2.6,WK[k]*math.sin(a)) for a in (np.arange(n)+.5)*TAU/n]
FU+=[(252*math.cos(a),7.,252*math.sin(a)) for a in (np.arange(24)+.5)*TAU/24]; FU=np.array(FU)
def luz(P,N,am=.56,fu=.95,al=16.):
    v=FU[None]-P[:,None]; d=np.linalg.norm(v,axis=2); c=np.clip((v*N[:,None]).sum(2)/np.maximum(d,.1),0,1)*.75+.25; k=(c*np.exp(-(d/al)**2)).sum(1)*fu; r=np.hypot(P[:,0],P[:,2])
    s=.10*np.exp(-(r/60)**2); L=np.array([1,.80,.56])*k[:,None]+np.array([1.06,.94,.80])*(am+s)[:,None]; return np.clip(L,0,1)
PZ={}
def orienta(v,n,t): k=np.cross(v[t[:,1]]-v[t[:,0]],v[t[:,2]]-v[t[:,0]]); m=(k*n[t].mean(1)).sum(1)>0; t=t.copy(); t[m]=t[m][:,[0,2,1]]; return t
def mete(nom,v,n,u,c,t,a=1.):
    v,n,u,c,t=[np.asarray(q,float) for q in(v,n,u,c,t)]; t=orienta(v,n,t.astype(int)); c=np.concatenate([np.broadcast_to(c[...,:3],(len(v),3)),c[...,3:4] if c.shape[-1]==4 else np.full((len(v),1),a)],1); PZ.setdefault(nom,[]).append((v,n,u,c,t))
def rejilla(nx,ny): a=(np.arange(nx-1)[:,None]*(ny+1)+np.arange(ny)[None]).ravel(); return np.concatenate([np.stack([a,a+1,a+ny+1],1),np.stack([a+1,a+ny+2,a+ny+1],1)])
# ---- suelo: 8 gajos, cada anillo con sus losas siguiendo la marcha
TR=[(259,245,215,3),(214.2,0,205,2),(205,0,177,3),(176.2,0,167,2),(167,0,141,3),(140.2,0,131,2),(131,0,107,3),(106.2,0,97,2),(97,0,34,6),(33.2,0,14,3),(14,0,.5,2)]
NA=192
for g in range(8):
    an=(np.arange(NA//8+1)+g*NA//8)*TAU/NA
    for r0,rm,r1,n in TR:
        rs=np.linspace(r0,r1,n*2+1 if n==2 else n+1); 
        if n==2: rs=np.linspace(r0,r1,6)
        A,R=np.meshgrid(an,rs,indexing='ij'); A=A.ravel();R=R.ravel(); v=np.stack([R*np.cos(A),alto(R),R*np.sin(A)],1); h=(alto(R+.5)-alto(R-.5)); m=np.stack([-h*np.cos(A),np.ones(len(A)),-h*np.sin(A)],1); m/=np.linalg.norm(m,axis=1)[:,None]
        re=max(3,round(TAU*(r0+r1)/2/12)); re=re if re%1==0 else re; u=np.stack([A/TAU*re,R/12],1); L=luz(v,m); cu=n==2 and r0>34; L=L*(.74 if cu else 1.)
        for w in WK: L=L*(1-.38*np.exp(-((R-w)/2.4)**2))[:,None]
        mete(f'suelo_{g}',v,m,u,L,rejilla(len(an),len(rs)-1))
# ---- muro de fuera
for g in range(8):
    an=(np.arange(13)+g*12)*TAU/96; ys=np.array([-.5,4,10,17,26.5]); A,Yy=np.meshgrid(an,ys,indexing='ij'); A=A.ravel();Yy=Yy.ravel(); v=np.stack([258*np.cos(A),Yy,258*np.sin(A)],1); m=np.stack([-np.cos(A),0*A,-np.sin(A)],1); mete(f'muro_{g}',v,m,np.stack([A/TAU*32,1-(Yy+.5)/27],1),luz(v,m,.46,.9,20),rejilla(13,4))
    for k in range(3):          # columnas adosadas
        a0=(g*3+k+.5)*TAU/24; pf=[(-.2,3.4),(1.6,3.4),(1.7,2.5),(20,2.1),(20.3,2.8),(23,4.0),(27,4.2)]; b=np.linspace(-1.75,1.75,8); B,I=np.meshgrid(b,np.arange(len(pf)),indexing='ij'); B=B.ravel(); I=I.ravel(); py=np.array([q[0] for q in pf])[I]; pr=np.array([q[1] for q in pf])[I]
        lx=np.sin(B)*pr; lz=-np.cos(B)*pr+257; ca,sa=math.cos(a0),math.sin(a0); v=np.stack([lz*ca-lx*sa,py,lz*sa+lx*ca],1); m=np.stack([-np.cos(B)*ca-np.sin(B)*sa,0*B,-np.cos(B)*sa+np.sin(B)*ca],1); mete(f'muro_{g}',v,m,np.stack([.02+(B+1.75)/3.5*.23+k*.25,1-py/27*.98],1),luz(v,m,.42,1.0,18),rejilla(8,len(pf)-1))
# ---- la roca que hay detrás del techo
an=np.arange(49)*TAU/48; rs=np.concatenate([np.linspace(262,24,11),[13.5]]); A,R=np.meshgrid(an,rs,indexing='ij'); A=A.ravel();R=R.ravel(); b=rg.normal(0,1.1,len(R))*(np.abs(A-TAU)>.01)*(A>.01)*(R>20); v=np.stack([R*np.cos(A),techo(R)+4.2+b,R*np.sin(A)],1); m=np.stack([-R*np.cos(A)/262,-np.ones(len(A)),-R*np.sin(A)/262],1); mete('boveda',v,m,np.stack([v[:,0]/26,v[:,2]/26],1),np.array([.42,.33,.27])*(1+.25*rg.random((len(R),1))),rejilla(49,11))
# ---- caja con su textura por caras. T: esquina (u0,v0,u1,v1) de la textura
def caja(nom,c,h,T,col,giro=None,s_=.8,tapa=None):
    for e in range(3):
        for s in(1,-1):
            i,j=[(1,2),(0,2),(0,1)][e]; q=np.zeros((4,3)); q[:,e]=s*h[e]; q[:,i]=np.array([-1,1,1,-1])*h[i]; q[:,j]=np.array([-1,-1,1,1])*h[j]; m=np.zeros((4,3)); m[:,e]=s
            if e==2: uu=(q[:,0]/h[0]*.5+.5,.5-q[:,1]/h[1]*.5)
            elif e==0: uu=(q[:,2]/h[2]*.5+.5,.5-q[:,1]/h[1]*.5)
            else: uu=(q[:,0]/h[0]*.5+.5,q[:,2]/h[2]*.5+.5)
            t=tapa if e==1 and tapa else T; u=np.stack([t[0]+(t[2]-t[0])*uu[0],t[1]+(t[3]-t[1])*uu[1]],1); l=[s_,1.,.6][0 if e!=1 else (1 if s>0 else 2)]
            if giro is not None: q=q@giro.T; m=m@giro.T; l=.62+.38*m[0,1]
            mete(nom,q+np.array(c),m,u,np.array(col)*l,[[0,1,2],[0,2,3]])
def rot(a,b,c):
    ca,sa,cb,sb,cc,sc=math.cos(a),math.sin(a),math.cos(b),math.sin(b),math.cos(c),math.sin(c); return np.array([[1,0,0],[0,ca,-sa],[0,sa,ca]])@np.array([[cb,0,sb],[0,1,0],[-sb,0,cb]])@np.array([[cc,-sc,0],[sc,cc,0],[0,0,1]])
RC=(.51,.51,.99,.99)          # el cuadro de roca
TI=[(.003,.003,.497,.497),(.503,.003,.997,.497),(.003,.503,.497,.997)]
# ---- losas del techo: cara pintada abajo, roca arriba
for k in range(3):
    b=np.array([(-.5,-.5),(.06,-.5),(.5,-.5),(.5,-.08),(.5,.5),(-.1,.5),(-.5,.5),(-.5,.1)]); ar=b*(1-.06*rg.random((8,1))); n=8; T=TI[k]
    pt=lambda q,y:np.stack([q[:,0],np.full(len(q),y),q[:,1]],1); uv=lambda q,T:np.stack([T[0]+(T[2]-T[0])*(q[:,0]+.5),T[1]+(T[3]-T[1])*(q[:,1]+.5)],1); ab=[[0,i,i+1] for i in range(1,n-1)]
    mete(f'losa_{k}',pt(b,0),np.tile([0,-1.,0],(n,1)),uv(b,T),[1.,1.,1.],ab); top=pt(ar*.93,1.); top[:,1]+=rg.normal(0,.12,n); mete(f'losa_{k}',top,np.tile([0,1.,0],(n,1)),uv(ar,RC),[.95,.86,.76],ab)
    for i in range(n): j=(i+1)%n; q=np.array([pt(b,0)[i],pt(b,0)[j],top[j],top[i]]); m=(b[i]+b[j]); m=np.array([m[0],0,m[1]]); m/=np.linalg.norm(m); mete(f'losa_{k}',q,np.tile(m,(4,1)),[[RC[0]+.48*i/n,.99],[RC[0]+.48*(i+1)/n,.99],[RC[0]+.48*(i+1)/n,.90],[RC[0]+.48*i/n,.90]],[.66,.58,.50],[[0,1,2],[0,2,3]])
# ---- murete (largo 1, alto 1.7) con su albardilla
G=(0.,.862,.25,.978); LI=(.0,.560,.12,.566); caja('murete',(0,.62,0),(.5,.78,.55),G,[1.,.95,.86],s_=.92,tapa=(.02,.29,.24,.33)); caja('murete',(0,1.52,0),(.505,.14,.72),(.02,.187,.26,.205),[1.,.93,.8],tapa=(.02,.190,.24,.20))
# ---- escombros: montón con losas rotas encima. Ancho y hondo 1, alto 1 (la punta de dentro es z = -.5)
for k in range(2):
    nx,nz=8,9; X,Z=np.meshgrid(np.linspace(-.62,.62,nx),np.linspace(-.5,.5,nz),indexing='ij'); X=X.ravel();Z=Z.ravel(); h=np.clip((Z+.5)*3.4,0,1)**.7*(1-.25*np.abs(X/.62)**2)*(.62+.45*rg.random(len(X)))*(1-.25*np.clip((Z-.1)*2,0,1))-.04; v=np.stack([X+rg.normal(0,.02,len(X)),h,Z+rg.normal(0,.015,len(X))],1)
    H=h.reshape(nx,nz); gx,gz=np.gradient(H,1.24/(nx-1),1/(nz-1)); m=np.stack([-gx.ravel()*.35,np.ones(len(X)),-gz.ravel()*.22],1); m/=np.linalg.norm(m,axis=1)[:,None]; l=.50+.55*np.clip(m@np.array([-.35,.75,-.55]),0,1); mete(f'escombro_{k}',v,m,np.stack([X*1.7,Z*3.2],1),np.array([1.,.90,.78])*l[:,None],rejilla(nx,nz-1))
    for i in range(6):
        z=rg.uniform(-.40,.25); x=rg.uniform(-.42,.42); y=np.interp(z,np.linspace(-.5,.5,nz),H.mean(0))+.06; g=rot(rg.uniform(-.8,.8),rg.uniform(0,6),rg.uniform(-.7,.7)); s=rg.uniform(.08,.17); caja(f'cascote_{k}',(x,y,z),(s*1.1,.10,s*.62),RC,[1.,.9,.78],giro=g,tapa=TI[i%3] if i%2 else None)
# ---- la torre: ocho columnas con su dintel y ocho gajos de tejado, para que salten por los aires
def marco(a): return np.array([math.cos(a),0,math.sin(a)]),np.array([-math.sin(a),0,math.cos(a)])
W8=TAU/16
def prisma(nom,Q,T,col):          # caja de ocho puntos: 4 abajo y 4 arriba
    Q=np.array(Q,float); cen=Q.mean(0)
    for f in((0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7),(4,5,6,7),(0,3,2,1)):
        q=Q[list(f)]; m=np.cross(q[1]-q[0],q[2]-q[0]); m/=np.linalg.norm(m)+1e-9; m=m if m@(q.mean(0)-cen)>0 else -m; mete(nom,q,np.tile(m,(4,1)),[[T[0],T[3]],[T[2],T[3]],[T[2],T[1]],[T[0],T[1]]],np.array(col)*(.66+.22*m[1]+.12*abs(m[2])),[[0,1,2],[0,2,3]])
def polar(r,a,y): return (r*math.cos(a),y,r*math.sin(a))
def pieza(nom,r0,r1,a,y0,y1,T,col,r2=None,r3=None): r2=r0 if r2 is None else r2; r3=r1 if r3 is None else r3; prisma(nom,[polar(r0,-a,y0),polar(r1,-a,y0),polar(r1,a,y0),polar(r0,a,y0),polar(r2,-a,y1),polar(r3,-a,y1),polar(r3,a,y1),polar(r2,a,y1)],T,col)
pieza('torre_col',9.0,12.2,.17,0,1.1,(.02,.29,.10,.33),[1,.95,.86]); pieza('torre_col',9.4,11.8,.115,1.1,10.2,(.13,.575,.25,.83),[1,.95,.86]); pieza('torre_col',9.1,12.2,.17,10.2,11.2,(.02,.187,.10,.205),[1,.95,.86]); pieza('torre_col',9.2,12.0,W8*2,11.2,13.6,(0,.03,.25,.185),[1,.95,.86])
for s in(1,-1): prisma('torre_col',[polar(9.4,s*.11,8.2),polar(11.8,s*.11,8.2),polar(11.8,s*.13,8.2),polar(9.4,s*.13,8.2),polar(9.4,s*.11,11.2),polar(11.8,s*.11,11.2),polar(11.8,s*W8*.98,11.2),polar(9.4,s*W8*.98,11.2)],(.02,.29,.10,.33),[.9,.84,.74])
pieza('torre_tejado',0.05,13.4,W8,13.6,14.6,(0,.862,.25,.978),[1.,.95,.86]); pieza('torre_tejado',.05,12.4,W8,14.6,17.6,(.0,.03,.25,.185),[1.,.9,.7],.05,8.2); pieza('torre_tejado',.05,8.6,W8,17.6,18.4,(0,.187,.2,.205),[1.,.9,.7]); pieza('torre_tejado',.04,7.6,W8,18.4,25.5,(.03,.575,.12,.83),[1.,.86,.6],.03,.35)
# ---- plato de lanzar (liso, por colores): anillos rojo y oro con una estrella
an=np.arange(41)*TAU/40
for r0,r1,c in((14.4,12.8,(.62,.48,.32)),(12.8,8.6,(.50,.38,.26)),(8.6,7.6,(.86,.62,.20)),(7.6,6.4,(.62,.14,.09)),(6.4,5.6,(.86,.62,.20)),(5.6,0,(.10,.18,.36))):
    A,R=np.meshgrid(an,[r0,r1],indexing='ij'); A=A.ravel();R=R.ravel(); mete('plato',np.stack([R*np.cos(A),np.full(len(A),.10),R*np.sin(A)],1),np.tile([0,1.,0],(len(A),1)),np.zeros((len(A),2)),c,rejilla(41,1))
q=[(0,.14,0)]+[((4.9 if i%2==0 else 1.9)*math.cos(i*TAU/16),.14,(4.9 if i%2==0 else 1.9)*math.sin(i*TAU/16)) for i in range(16)]; mete('plato',q,np.tile([0,1.,0],(17,1)),np.zeros((17,2)),(.95,.72,.24),[[0,1+i,1+(i+1)%16] for i in range(16)])
# ---- brasero (liso)
pf=[(0,.42),(.12,.42),(.20,.16),(.75,.13),(.85,.30),(1.05,.62),(1.12,.66),(1.10,.54),(1.0,.0)]; b=np.arange(9)*TAU/8; B,I=np.meshgrid(b,np.arange(len(pf)),indexing='ij'); B=B.ravel();I=I.ravel(); py=np.array([q[0] for q in pf])[I]; pr=np.array([q[1] for q in pf])[I]; mete('brasero',np.stack([np.cos(B)*pr,py,np.sin(B)*pr],1),np.stack([np.cos(B),(I>=6)*1.2+0.,np.sin(B)],1),np.zeros((len(B),2)),np.where((I>=7)[:,None],[1.,.62,.2],np.array([.52,.36,.16])*(.6+.5*py)[:,None]),rejilla(9,len(pf)-1))
# ---- montón de arena y chorro que cae
b=np.arange(15)*TAU/14; pr=np.array([5.2,3.6,1.9,.6,0]); ph=np.array([-.1,.55,1.6,2.5,2.65]); B,I=np.meshgrid(b,np.arange(5),indexing='ij'); B=B.ravel();I=I.ravel(); mete('arena',np.stack([np.cos(B)*pr[I],ph[I],np.sin(B)*pr[I]],1),np.stack([np.cos(B)*.6,np.ones(len(B)),np.sin(B)*.6],1),np.zeros((len(B),2)),np.array([.80,.60,.36])*(.62+.30*np.cos(B-2.2)*(pr[I]>0)+.12*ph[I]/2.6)[:,None],rejilla(15,4))
for a in(0,math.pi/2): ca,sa=math.cos(a),math.sin(a); mete('chorro',[(-1.7*ca,0,-1.7*sa),(1.7*ca,0,1.7*sa),(1.0*ca,1,1.0*sa),(-1.0*ca,1,-1.0*sa)],np.tile([sa,0,-ca],(4,1)),[(0,4),(1,4),(1,0),(0,0)],[1,.86,.66],[[0,1,2],[0,2,3]])
# ---- haz de luz (se suma): del agujero al suelo
b=np.arange(25)*TAU/24; hh=[(101.,11.5,.13),(62,12.6,.085),(25,14.,.04),(0,15.5,.0)]; B,I=np.meshgrid(b,np.arange(4),indexing='ij'); B=B.ravel();I=I.ravel(); hy=np.array([h[0] for h in hh])[I]; hr=np.array([h[1] for h in hh])[I]; ha=np.array([h[2] for h in hh])[I]; mete('haz',np.stack([np.cos(B)*hr,hy,np.sin(B)*hr],1),np.stack([np.cos(B),0*B,np.sin(B)],1),np.zeros((len(B),2)),np.concatenate([np.tile([1.,.9,.7],(len(B),1)),ha[:,None]],1),rejilla(25,3))
cab={};pos=0;fo=open('/tmp/real/tumba.bin','wb'); T_=0
for nom,L in PZ.items():
    o=0;I=[]; 
    for q in L: I.append(q[4]+o); o+=len(q[0])
    A=[np.concatenate([q[i] for q in L]).astype(F) for i in range(4)]; I=np.concatenate(I).astype(np.int32); cab[nom]=dict(nv=o,ni=int(I.size),pos=pos); T_+=I.size//3
    for a in A+[I]: b=a.tobytes(); fo.write(b); pos+=len(b)
fo.close(); json.dump(cab,open('/tmp/real/tumba.json','w')); print({k:v['ni']//3 for k,v in cab.items()},T_)
