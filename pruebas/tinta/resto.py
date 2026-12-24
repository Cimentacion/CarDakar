#!/usr/bin/env python3
"""Mar, muelle, ladera, viaducto, plaza, cables, carteles y trastos. Lo junta con calles.py y lo exporta todo."""
from calles import *
UN=lambda *q:lin(np.array(q,float)/255.); LUZ=ALSOL
def T3(v): return V(v[0],0,v[1])
def q3(gr,mat,P,uv,col,n,u2=None,so=1.): A.quad(gr,mat,P,uv,LUZ if u2 is None else u2,(*col,so),n)
def nz(s): return IZ[int(np.mod(s,LAR)//PASO)%N]
def tg(s): return TG[int(np.mod(s,LAR)//PASO)%N]
# ------------------------------------------------ carteles de cartón: lámina de pie en un sitio
XC=dict(trole=(0,0,768,240),trolef=(768,0,200,240),coche=(0,248,272,120),cochef=(280,248,120,120),barca=(0,376,512,130))
def lam(nom,p,d,w=None,h=None,gr=None,mat='reja',u2=None,col=(1,1,1),so=1.,espejo=False):
    """lámina con base en p (centro), a lo largo de la dirección horizontal d"""
    x,y,a,b,w0,h0=RJ[nom]; w=w or w0; h=h or h0; d=V(d[0],0,d[1]); a0,a1=(x,x+a) if not espejo else (x+a,x); q3(gr,mat,[p-d*w/2,p+d*w/2,p+d*w/2+V(0,h,0),p-d*w/2+V(0,h,0)],[(a0,y+b),(a1,y+b),(a1,y),(a0,y)],col,V(-d[2],0,d[0]),u2,so)
def cruz(nom,p,gr,u2=None,an=None,e=1.,col=(1,1,1)): an=R.uniform(0,3.14) if an is None else an; [lam(nom,p,(math.cos(an+k),math.sin(an+k)),RJ[nom][4]*e,RJ[nom][5]*e,gr,u2=u2,col=col) for k in(0,math.pi/2)]
def caja(p,t,z,L,an,al,uvs,cols,gr,mat='casa',u2=None,so=1.,tapa=True,mt=None):
    """caja de pie: p centro de la base, t eje largo, z ancho. uvs = (costado, frente, techo)"""
    t=T3(t);z=T3(z); a,b=t*L/2,z*an/2; Y=V(0,al,0); F=[(-a+b,a+b,z,0),(a-b,-a-b,-z,0),(a+b,a-b,t,1),(-a-b,-a+b,-t,1)]
    for q,r,n,k in F: u=uvs[k]; q3(gr,mat,[p+q,p+r,p+r+Y,p+q+Y],[(u[0],u[3]),(u[2],u[3]),(u[2],u[1]),(u[0],u[1])],cols[k],n,u2,so)
    if tapa: u=uvs[2]; q3(gr,mt or mat,[p-a+b+Y,p+a+b+Y,p+a-b+Y,p-a-b+Y],[(u[0],u[3]),(u[2],u[3]),(u[2],u[1]),(u[0],u[1])],cols[2],(0,1,0),u2,so)
def xuv(n): x,y,a,b=XC[n]; return ((x+1)/1024,(y+1)/512,(x+a-1)/1024,(y+b-1)/512)
def torno(p,perf,n,col,gr,mat='casa',uv=None,u2=None,al=None,so=1.):
    uv=uv or tir('pared')
    for k in range(n):
        a0,a1=math.tau*k/n,math.tau*(k+1)/n; d0,d1=V(math.sin(a0),0,math.cos(a0)),V(math.sin(a1),0,math.cos(a1))
        for i in range(len(perf)-1):
            (r0,y0),(r1,y1)=perf[i][:2],perf[i+1][:2]; c=perf[i][2] if len(perf[i])>2 else col; n_=(d0+d1)*(y1-y0)+V(0,1,0)*2*(r0-r1); n_/=np.linalg.norm(n_)+1e-9; u=[uv[0]+(uv[2]-uv[0])*(k%4)/4,uv[0]+(uv[2]-uv[0])*(k%4+1)/4] if mat=='casa' else [k*r0*math.tau/n/6.4,(k+1)*r0*math.tau/n/6.4]; v=(uv[3],uv[1]) if mat=='casa' else (-y0/6.4,-y1/6.4); q3(gr,mat,[p+d0*r0+V(0,y0,0),p+d1*r0+V(0,y0,0),p+d1*r1+V(0,y1,0),p+d0*r1+V(0,y1,0)],[(u[0],v[0]),(u[1],v[0]),(u[1],v[1]),(u[0],v[1])],c,n_,u2,so)
def cable(p,q,cae=.6,w=.011,n=8,gr=None,s=0.):
    t=np.linspace(0,1,n+1); P=np.asarray(p)*(1-t)[:,None]+np.asarray(q)*t[:,None]; P[:,1]-=cae*4*t*(1-t); T=np.gradient(P,axis=0); T/=np.linalg.norm(T,axis=1)[:,None]; PP=np.repeat(P,2,0); NN=np.repeat(T,2,0); U=np.tile([[-1.,w],[1.,w]],(n+1,1)); I=[]
    for i in range(n): a=2*i; I+=[[a,a+1,a+3],[a,a+3,a+2]]
    A.tri(gr or ('cable',trozo(s)),'cable',PP,NN,U,np.tile(LUZ,(len(PP),1)),np.ones((len(PP),4)),I)
# ------------------------------------------------ el muelle
qx=lambda s:np.where((np.mod(s,LAR)>LAR-55)|(np.mod(s,LAR)<sC-112),1.,0.); MU=lisa([(LAR-70,20.),(LAR-40,26.),(0,26.),(sC-190,26.),(sC-150,22.),(sC-112,20.)])
for a,b in((LAR-60,LAR),(0,sC-108)):
    tiras('losa',lambda s:LI(s)+.55,MU,.17,.12,col=ace,uvm=1/5.,s0=a,s1=b,m=2); tiras('muro',MU,MU,lambda s:-yr(s)-3.,.12,hacia=(1,0),s0=a,s1=b,uvm=1/6.4,uv_v=lambda S,L,Y,Q:-Y,col=lambda S,L:np.concatenate([np.ones((*S.shape,3))*[.92,.90,.84],np.ones((*S.shape,1))],-1),m=1,tira=1); tiras('bordillo',lambda s:MU(s)-.5,MU,.34,.34,s0=a,s1=b,col=ace); tiras('bordillo',lambda s:MU(s)-.5,lambda s:MU(s)-.5,.10,.34,s0=a,s1=b,col=ace,hacia=(-1,0),uv_v=lambda S,L,Y,Q:Y)
def ribera(s): s=np.mod(s,LAR); return s<sC-120 or s>LAR-55
def pared_u2(s,l,y=1.): return sh(0,[s],[l])[0] if abs(l)<29 else LUZ
s=LAR-50; k=0
while s<LAR+sC-125:
    l=float(MU(s)); G=('trastos',trozo(s)); p=W(s,l-.9,.14); d=tg(s); cruz('bolardo',p,G,pared_u2(s,l-1)); k+=1
    if k%3==1: q=W(s+4.3,l-2.1,.14); lam(['redes','nasas','barriles','cajas'][R.integers(4)],q,d,gr=G,u2=pared_u2(s,l-2)); 
    if k%5==2: cruz('farola',W(s+2,l-1.6,.14),G,pared_u2(s,l-2),an=math.atan2(d[1],d[0]))
    if R.random()<.62:          # barcas amarradas
        c_=[(210,92,74),(96,140,150),(236,206,130),(110,150,112),(240,232,212),(82,102,132)][R.integers(6)]; col=UN(*c_); b=W(s+R.uniform(-2,2),l+R.uniform(3.2,4.4)); b[1]=-.25; t=T3(d); z=T3(nz(s)); u=xuv('barca'); LL,an=6.4,1.7; e=R.uniform(.9,1.35)
        for sg in(1,-1): q3(('barcas',trozo(s)),'cosas',[b-t*LL/2*e*.93,b+t*LL/2*e,b+t*LL/2*e+V(0,2.0*e,0)-z*sg*0,b-t*LL/2*e+V(0,2.0*e,0)] if 0 else [b-t*LL/2*e+z*sg*an*.18*e,b+t*LL/2*e+z*sg*an*.05*e,b+t*LL/2*e+z*sg*an*.12*e+V(0,1.62*e,0),b-t*LL/2*e+z*sg*an*.55*e+V(0,1.62*e,0)],[(u[0],u[3]),(u[2],u[3]),(u[2],u[1]),(u[0],u[1])],col,z*sg)
        q3(('barcas',trozo(s)),'casa',[b-t*2.6*e+z*.62*e+V(0,1.0*e,0),b+t*2.3*e+z*.2*e+V(0,1.05*e,0),b+t*2.3*e-z*.2*e+V(0,1.05*e,0),b-t*2.6*e-z*.62*e+V(0,1.0*e,0)],[(tir('zocalo')[0],tir('zocalo')[1]),(tir('zocalo')[2]*.4,tir('zocalo')[1]),(tir('zocalo')[2]*.4,tir('zocalo')[3]),(tir('zocalo')[0],tir('zocalo')[3])],UN(200,170,130),(0,1,0)); cable(b+t*.4*e+V(0,.9*e,0),b+t*.4*e+V(0,(3.4 if k%2 else 5.6)*e,0),0,.06,1,('barcas',trozo(s)))
    s+=8.6
# faro al final de la escollera
fp=V(150.,-1.,330.); qv=[W(300,26),W(318,26)]
for i in range(9): f=(i+.5)/9; p=W(309,26)*(1-f)+fp*f; torno(V(p[0],-2.5,p[2]),[(9.5,0),(8.5,5.2),(0,5.4)],7,UN(214,198,162),('faro',0),'muro')
torno(V(fp[0],0,fp[2]),[(13,-2),(12,4.2),(0,4.3)],12,UN(214,198,162),('faro',0),'muro'); BL,RO=UN(244,238,222),UN(204,84,66)
torno(V(fp[0],4.2,fp[2]),[(4.2,0,BL),(3.9,5,RO),(3.6,10,BL),(3.3,15,RO),(3.0,20,BL),(2.75,24,BL),(4.0,24.6,BL),(4.0,25.2,UN(90,96,92)),(2.0,25.3,UN(250,226,150)),(2.0,28.2,RO),(2.8,28.3,RO),(0,31)],12,BL,('faro',0))
# ------------------------------------------------ el viaducto: petos, arcos y pilas hasta el suelo
def tramo_sin_casas(L,sg):
    r=[]; 
    return r
va,vb=sV+38,sB-14; TM=UN(236,222,190)
for sg,LL in((1,LI),(-1,LD)):
    z0=lambda s:sg*(LL(s)+.55); z1=lambda s:sg*(LL(s)+1.05)
    casas_=(sV+300,sV+430); huecos=[(va,casas_[0]),(casas_[1],vb)]
    for a,b in huecos:
        tiras('losa',z0,z1,1.06,1.06,s0=a,s1=b,col=ace,uvm=1/5.); tiras('muro',z0,z0,.1,1.06,s0=a,s1=b,hacia=(-sg,0),uvm=1/6.4,uv_v=lambda S,L,Y,Q:-Y,col=ace,tira=0,lat=lambda S,L,Y:L)
        for q in np.arange(a+6,b-4,24.): cruz('farola',W(q,sg*(LL(q)+.2),.15),('trastos',trozo(q)),pared_u2(q,sg*16),an=math.atan2(*tg(q)[::-1]))
    paso=26.; n=int(round((vb-va)/paso)); an_=(vb-va)/n; pi_=4.4; ra=(an_-pi_)/2; G0=lambda q:('viaducto',trozo(q)); lz=lambda q:sg*(float(LL(q))+1.05)
    zz=lambda q,y:(lambda p:V(p[0],y,p[2]))(W(q,lz(q)))
    for k in range(n):
        q0=va+k*an_; q1=q0+an_; yd=float(yr((q0+q1)/2)); G=G0((q0+q1)/2); no=T3(nz((q0+q1)/2))*sg; m=12; cx=(q0+q1)/2; ar=[(cx-ra*math.cos(math.pi*i/m),-3.2-ra+ra*math.sin(math.pi*i/m)) for i in range(m+1)]; yt=lambda q:float(yr(q))+1.06
        for (a,y0),(b,y1) in zip(ar[:-1],ar[1:]): q3(G,'muro',[zz(a,yd+y0),zz(b,yd+y1),zz(b,yt(b)),zz(a,yt(a))],[(a/6.4,-y0/6.4),(b/6.4,-y1/6.4),(b/6.4,-1/6.4),(a/6.4,-1/6.4)],TM,no)
        gy=float(tierra(*zz(q0,0)[[0,2]]))-3
        for a,b in((q0-pi_/2,q0+pi_/2),): q3(G,'muro',[zz(a,gy),zz(b,gy),zz(b,yt(b)),zz(a,yt(a))],[(a/6.4,-(gy-yd)/6.4),(b/6.4,-(gy-yd)/6.4),(b/6.4,-1/6.4),(a/6.4,-1/6.4)],TM,no)
        if sg>0:
            zi_=lambda q,l,y:(lambda p:V(p[0],y,p[2]))(W(q,l)); La,Lb=lz(q0),-(float(LD(q0))+1.05)
            for (a,y0),(b,y1),i in zip(ar[:-1],ar[1:],range(m)): th=math.pi*(i+.5)/m; nn=T3(tg(cx))*math.cos(th)-V(0,math.sin(th),0); q3(G,'muro',[zi_(a,La,yd+y0),zi_(b,La,yd+y1),zi_(b,Lb,yd+y1),zi_(a,Lb,yd+y0)],[(0,i*.35),(0,i*.35+.35),(5,i*.35+.35),(5,i*.35)],TM*.8,nn,so=0.)
            for a,f in((q0-pi_/2,-1),(q0+pi_/2,1)): q3(G,'muro',[zi_(a,La,gy),zi_(a,Lb,gy),zi_(a,Lb,yd-3.2-ra),zi_(a,La,yd-3.2-ra)],[(0,-gy/6.4),(5,-gy/6.4),(5,-(yd-3.2-ra)/6.4),(0,-(yd-3.2-ra)/6.4)],TM*.9,T3(tg(cx))*f)
# muros de contención donde la calle da al vacío (y el pretil con balaustres)
def pretil(s0,s1,sg,LL,hondo=30.):
    a=s0; n=max(1,int(round((s1-s0)/3.2))); w=(s1-s0)/n
    for k in range(n):
        q0,q1=s0+k*w,s0+(k+1)*w; l0,l1=sg*(float(LL(q0))+.5),sg*(float(LL(q1))+.5); G=('trastos',trozo(q0)); x,y,aa,bb,_,_=RJ['balaustre']; P=[W(q0,l0,.12),W(q1,l1,.12)]; q3(G,'reja',[P[0],P[1],P[1]+V(0,1.18,0),P[0]+V(0,1.18,0)],[(x,y+bb),(x+aa,y+bb),(x+aa,y),(x,y)],(1,1,1),-T3(nz(q0))*sg,sh(0,[q0],[l0])[0])
    tiras('muro',lambda s:sg*(LL(s)+.62),lambda s:sg*(LL(s)+.62),-hondo,.14,s0=s0,s1=s1,hacia=(sg,0),uvm=1/6.4,uv_v=lambda S,L,Y,Q:-Y,col=lambda S,L:np.concatenate([np.ones((*S.shape,3))*[.95,.92,.85],np.ones((*S.shape,1))],-1),tira=0,lat=lambda S,L,Y:L)
pretil(sMi+110,sMi+262,-1,LD); pretil(sMi+338,sV+38,-1,LD); pretil(sV-10,sV,1,LI)
# ------------------------------------------------ la plaza del reloj (a la izquierda)
z0,z1=sZ+2.,sZ+212.; FN=58.
tiras('losa',lambda s:LI(s)+.55,FN+8,.17,.17,m=8,s0=z0-6,s1=z1+6,col=ace,uvm=1/5.)
def fila_plaza(a,b,l0,l1,n,mira,com=.8):
    """casas a lo largo de cualquier línea recta entre dos puntos (s,l)"""
    p,q=W(a,l0),W(b,l1); d=(q-p)[[0,2]]; d/=np.hypot(*d); no=np.array([-d[1],d[0]]); no*=np.sign(no@mira)
    if d@np.array([no[1],-no[0]])<0: p,q=q,p          # de izquierda a derecha, visto de frente
    for i in range(n): casa(sZ+100,sZ+101,1,LI,(-99.,-99.),pts=(p+(q-p)*i/n,p+(q-p)*(i+1)/n,no,float(yr(sZ+100))+.1),luz=LUZ,pis=int(R.integers(3,6)),com=com,fo=10.)
z_=nz(sZ+100); t_=tg(sZ+100)
fila_plaza(z0-1,z0-1,FN,float(LI(z0))+1.,4,mira=t_); fila_plaza(z1+1,z1+1,float(LI(z1))+1.,FN,4,mira=-t_); fila_plaza(z0+2,z0+76,FN,FN,6,mira=-z_); fila_plaza(z0+134,z1-2,FN,FN,6,mira=-z_)
# iglesia con torre
yp=float(yr(sZ+107))+.17; ct=W(sZ+107,FN-3.); ct[1]=yp; tt,zz_=T3(tg(sZ+107)),T3(nz(sZ+107)); GP=('plaza',0); PI_=UN(250,236,206)
def paño(u0,u1,v0,v1,d,uv,col=(1,1,1),mat='casa',n=None,so=1.,e=(0,0)): a=ct+tt*u0+zz_*d;b=ct+tt*u1+zz_*d; q3(GP,mat,[a+V(0,v0,0),b+V(0,v0,0),b+V(0,v1,0),a+V(0,v1,0)],[(uv[0],uv[3]),(uv[2],uv[3]),(uv[2],uv[1]),(uv[0],uv[1])],col,-zz_ if n is None else n,LUZ,so)
def cubo(u0,u1,d0,d1,v0,v1,uvf,uvl=None,col=(1,1,1),mat='casa',top=True):
    paño(u0,u1,v0,v1,d0,uvf,col,mat); uvl=uvl or uvf
    for u,f in((u0,-1),(u1,1)): a=ct+tt*u+zz_*d0;b=ct+tt*u+zz_*d1; q3(GP,mat,[a+V(0,v0,0),b+V(0,v0,0),b+V(0,v1,0),a+V(0,v1,0)],[(uvl[0],uvl[3]),(uvl[2],uvl[3]),(uvl[2],uvl[1]),(uvl[0],uvl[1])],col,tt*f)
    paño(u0,u1,v0,v1,d1,uvl,col,mat,zz_)
    if top: a=[ct+tt*u+zz_*d+V(0,v1,0) for u,d in((u0,d0),(u1,d0),(u1,d1),(u0,d1))]; q3(GP,'losa',a,[(0,0),(1,0),(1,1),(0,1)],(1,1,1),(0,1,0))
mu=lambda w,h:(0,-h/6.4,w/6.4,0)
cubo(-15,15,0,34,-3,17,mu(30,20),mu(34,20),PI_,'muro',False)
for i in range(9):          # módulos de sillería con ventanales en la fachada
    if i in(3,4,5): continue
    u=-15+30*i/9; paño(u,u+30/9,6,15,-.05,cel(1,2),PI_)
paño(-4.2,4.2,0,10.5,-.35,cel(1,5),PI_); paño(-4.,4.,10.2,17.8,-.30,cel(3,2),PI_)
for v,h,vu in((16.6,1.2,.9),(5.2,.7,.5),(10.0,.6,.45)): cubo(-15-vu*.6,15+vu*.6,-vu,.2,v,v+h,(tir('cornisa')[0],tir('cornisa')[1],tir('cornisa')[2]*.95,tir('cornisa')[3]))
a,b,c_=[ct+tt*u+zz_*-.2+V(0,v,0) for u,v in((-15.6,17.8),(15.6,17.8),(0,25.5))]; f=tir('pared'); 
A.tri(GP,'muro',[a,b,c_],[-zz_]*3,[(0,0),(31/6.4,0),(15.5/6.4,-7.7/6.4)],[LUZ]*3,[(*PI_,1.)]*3,[[0,1,2]] if np.cross(b-a,c_-a)@(-zz_)<0 else [[0,2,1]])
for sg in(1,-1): P=[ct+tt*sg*16.4+zz_*-.9+V(0,17.4,0),ct+tt*sg*16.4+zz_*35+V(0,17.4,0),ct+zz_*35+V(0,25.7,0),ct+zz_*-.9+V(0,25.7,0)]; q3(GP,'teja',P,[(0,0),(9,0),(9,-4.6),(0,-4.6)],(1,.96,.92),tt*sg*.5+V(0,1,0))
u0,u1,d0,d1=15.,25.,-1.5,8.5          # torre
cubo(u0,u1,d0,d1,-3,30,mu(10,33),None,PI_,'muro',False)
for v,h,vu in((8,.8,.5),(18,.8,.5),(29.2,1.3,.9),(40,1.4,1.)): cubo(u0-vu,u1+vu,d0-vu,d1+vu,v,v+h,(tir('cornisa')[0],tir('cornisa')[1],tir('cornisa')[2]*.36,tir('cornisa')[3]))
cubo(u0+.6,u1-.6,d0+.6,d1-.6,30.4,40.2,mu(9,10),None,PI_,'muro',False)
def cara_torre(nom,ancho,alto,v,ds,mat='reja',cols=(1,1,1)):
    x,y,w,h,_,_=RJ[nom]; cu,cd=(u0+u1)/2,(d0+d1)/2; r=(u1-u0)/2+ds
    for o,l in((-zz_,tt),(zz_,-tt),(tt,zz_),(-tt,-zz_)): p=ct+tt*cu+zz_*cd+o*r+V(0,v,0); q3(GP,mat,[p-l*ancho/2,p+l*ancho/2,p+l*ancho/2+V(0,alto,0),p-l*ancho/2+V(0,alto,0)],[(x,y+h),(x+w,y+h),(x+w,y),(x,y)],cols,o)
cara_torre('reloj',7.2,7.2,20.6,.16)
for k in(-2.1,2.1):
    x,y,w,h,_,_=RJ['campana']; cu,cd=(u0+u1)/2,(d0+d1)/2; r=4.55
    for o,l in((-zz_,tt),(zz_,-tt),(tt,zz_),(-tt,-zz_)): p=ct+tt*cu+zz_*cd+o*r+l*k+V(0,31.4,0); q3(GP,'reja',[p-l*1.5,p+l*1.5,p+l*1.5+V(0,6.8,0),p-l*1.5+V(0,6.8,0)],[(x,y+h),(x+w,y+h),(x+w,y),(x,y)],(1,1,1),o)
top=ct+tt*(u0+u1)/2+zz_*(d0+d1)/2+V(0,56,0); cs_=[ct+tt*u+zz_*d+V(0,41.2,0) for u,d in((u0-.6,d0-.6),(u1+.6,d0-.6),(u1+.6,d1+.6),(u0-.6,d1+.6))]
for k,o in enumerate((-zz_,tt,zz_,-tt)): a,b=cs_[k],cs_[(k+1)%4]; A.tri(GP,'teja',[a,b,top],[(lambda q:q/np.linalg.norm(q))(o+V(0,.4,0))]*3,[(0,0),(2.8,0),(1.4,-4)],[LUZ]*3,[(1,.95,.9,1.)]*3,[[0,1,2]] if np.cross(b-a,top-a)@o<0 else [[0,2,1]])
cable(top-V(0,.5,0),top+V(0,4,0),0,.12,1,GP); ex=lambda u,d:(ct+tt*u+zz_*d)[[0,2]]
bulto([ex(-15,0),ex(15,0),ex(15,34),ex(-15,34)],yp+18); bulto([ex(-7,0),ex(7,0),ex(7,34),ex(-7,34)],yp+22); bulto([ex(u0,d0),ex(u1,d0),ex(u1,d1),ex(u0,d1)],yp+42); bulto([ex(u0+3,d0+3),ex(u1-3,d0+3),ex(u1-3,d1-3),ex(u0+3,d1-3)],yp+50)
def puesto(s,l,k):
    """tenderete de mercado"""
    p=W(s,l,.17); t=T3(tg(s)); z=T3(nz(s)); G=('trastos',trozo(s)); u2=sh(0,[s],[l])[0] if l<29 else LUZ; x,y,w,h,_,_=RJ[f'toldo{k%4}']; L=1.9
    for sg in(1,-1): q3(G,'reja',[p-t*L+z*sg*1.7+V(0,2.15,0),p+t*L+z*sg*1.7+V(0,2.15,0),p+t*L+V(0,3.05,0),p-t*L+V(0,3.05,0)],[(x,y+h),(x+w,y+h),(x+w,y),(x,y)],(1,1,1),z*sg*.5+V(0,.8,0),u2)
    for a in(-1,1):
        for b in(-1,1): cable(p+t*a*(L-.1)+z*b*1.4,p+t*a*(L-.1)+z*b*1.4+V(0,2.35,0),0,.05,1,G)
    [lam(['cajas','barriles','cajas'][R.integers(3)],p+z*b*.55+t*a,tg(s),gr=G,u2=u2) for a,b in((-.95,-1),(.95,-1),(-.95,1),(.95,1))]
k=0
for s in np.arange(z0+16,z1-14,13.):
    if abs(s-(sZ+107))<13: continue
    puesto(s,24.5+1.5*(k%2),k); k+=1
    if k%2: cruz('arbol',W(s+6.5,33+R.uniform(-1,1),.1),('trastos',trozo(s)),sh(0,[s],[28])[0],e=1.9)
    cruz('mesa',W(s+R.uniform(-2,2),44+R.uniform(-3,3),.17),('trastos',trozo(s)),LUZ,e=1.15)
# columna con el gato
pc=W(sZ+107,30,.17); torno(pc,[(3.2,0),(3.2,.4),(2.5,.45),(2.5,.9),(1.2,1.0),(1.2,2.6),(1.5,2.8),(.62,2.9),(.52,9.6),(.95,9.9),(.95,10.4),(0,10.4)],10,PI_,('trastos',trozo(sZ+107)),'muro',u2=sh(0,[sZ+107],[29])[0]); cruz('gato',pc+V(0,10.3,0),('trastos',trozo(sZ+107)),LUZ,an=math.atan2(*tg(sZ+107)[::-1]),e=4.4)
# ------------------------------------------------ cables: los del trole y los de teléfono
def tendido(a,b):
    s=a
    while s<b-1:
        e=min(b,s+20.)
        for l in(-5.6,-5.0,5.0,5.6): cable(W(s,l,6.7),W(e,l,6.7),.05,.010,2,s=s)
        cable(W(s,float(LI(s)),8.6) if float(LI(s))<19.5 else W(s,14.,8.),W(s,-float(LD(s)),8.6),1.5,.010,6,s=s); s=e
tendido(LAR-50,LAR+sA-70); 
def cruces(a,b,paso,h=(9,15)):
    s=a
    while s<b: 
        for _ in range(R.integers(1,4)): cable(W(s+R.uniform(-4,4),float(LI(s)),R.uniform(*h)),W(s+R.uniform(-14,14),-float(LD(s)),R.uniform(*h)),R.uniform(.5,1.6),.010,8,s=s)
        s+=paso
cruces(sC-90,sZ-10,26); cruces(sB+10,LAR-80,24)
def guirnalda(nom,s,y0,y1,cae,n=5):
    a,b=W(s-1.5,float(LI(s)),y0),W(s+1.5,-float(LD(s)),y1); G=('trastos',trozo(s)); x,y,w,h,_,H=RJ[nom]; f=lambda t:a*(1-t)+b*t-V(0,cae*4*t*(1-t),0)
    for i in range(n):
        p,q=f(i/n),f((i+1)/n); u=sh(1 if i<n/2 else 2,[s],[min(y0,30.)])[0]; hh=H*np.linalg.norm(q-p)/6.4; q3(G,'reja',[p-V(0,hh,0),q-V(0,hh,0),q,p],[(x,y+h),(x+w,y+h),(x+w,y),(x,y)],(1,1,1),T3(tg(s)),u)
def libre(s): return not any(p-3<s<q+3 for p,q in ARC)
for s in np.arange(sA+22,sZ-20,31.): libre(s) and guirnalda('ropa' if R.random()<.7 else 'banderin',s,*R.uniform(9.5,14,2),R.uniform(1.,2.))
for s in np.arange(sB+30,LAR-90,37.): libre(s) and guirnalda('ropa' if R.random()<.6 else 'banderin',s,*R.uniform(9.5,14,2),R.uniform(1.,2.))
for s in np.arange(z0+8,z1,24.): a=W(s,-float(LD(s)),11.); b=W(s+3,24,5.); x,y,w,h,_,_=RJ['banderin']; [q3(('trastos',trozo(s)),'reja',[p-V(0,1.2,0),q-V(0,1.2,0),q,p],[(x,y+h),(x+w,y+h),(x+w,y),(x,y)],(1,1,1),T3(tg(s)),LUZ) for p,q in((a+(b-a)*i/4-V(0,1.6*4*(i/4)*(1-i/4),0),a+(b-a)*(i+1)/4-V(0,1.6*4*((i+1)/4)*(1-(i+1)/4),0)) for i in range(4))]
# ------------------------------------------------ trastos de la acera, pegados a la fachada (los coches no llegan)
GEN={0:'cajas',3:'mesa',2:'mesa',1:'barriles',4:'cajas',5:'maceton',6:'maceton',7:'bici'}
for _,k,s,sg in PONE:
    if s<10 or z0<s<z1 and sg>0 or sV<s<sB: continue
    L=LI if sg>0 else LD; l=float(L(s)); G=('trastos',trozo(s)); hueco_=l-12.4; u2=sh(0,[s],[sg*(l-1)])[0]; d=tg(s)
    if k in(0,4): [lam('cajas',W(s+q,sg*(l-.9),.16),d,gr=G,u2=u2) for q in(-2.1,2.1)]
    elif k in(2,3) and hueco_>3: [cruz('mesa',W(s+q,sg*(l-1.6),.16),G,u2) for q in(-1.8,1.8)]
    elif k in(2,3): lam('mesa',W(s+1.8,sg*(l-.8),.16),d,gr=G,u2=u2)
    else: lam(GEN[k],W(s+R.choice([-2.2,2.2]),sg*(l-.7),.16),d,gr=G,u2=u2)
for s in np.arange(4,LAR,15.5):
    for sg,L in((1,LI),(-1,LD)):
        if (sg>0 and (ribera(s) or z0-2<s<z1+2)) or (sV+36<s<sV+296) or (sV+434<s<sB) or not libre(s): continue
        s_=s+R.uniform(-5,5); l=float(L(s_)); r=R.random(); G=('trastos',trozo(s_)); u2=sh(0,[s_],[sg*(l-1)])[0]; d=tg(s_)
        if r<.30: cruz('farola',W(s_,sg*(l-1.7),.15),G,u2,an=math.atan2(d[1],d[0]))
        elif r<.42: lam('maceton',W(s_,sg*(l-.6),.15),d,gr=G,u2=u2)
        elif r<.50: lam('bici',W(s_,sg*(l-.5),.15),d,gr=G,u2=u2)
        elif r<.56: lam('buzon',W(s_,sg*(l-1.),.15),d,gr=G,u2=u2)
        elif r<.62: lam('gato' if R.random()<.5 else 'gato2',W(s_,sg*(l-1.),.15),d,gr=G,u2=u2)
        elif r<.66: lam('parada',W(s_,sg*(l-1.6),.15),nz(s_),gr=G,u2=u2)
        elif r<.70: lam('barriles',W(s_,sg*(l-.7),.15),d,gr=G,u2=u2)
for s in(sB+18,sB+300,sB+560,LAR-200): lam('cartelb',W(s,-(float(LD(s))-1.2),.15),nz(s),gr=('trastos',trozo(s)),u2=sh(0,[s],[-14])[0],e=1) if 0 else lam('cartelb',W(s,-(float(LD(s))-1.2),.15),nz(s),gr=('trastos',trozo(s)),u2=sh(0,[s],[-14])[0],espejo=False)
# trolebuses aparcados y utilitarios
def trole(s,sg):
    l=sg*(float((LI if sg>0 else LD)(s))-3.2); p=W(s,l,.02 if abs(l)<12 else .16); a,b=W(s-4.8,l,.16),W(s+4.8,l,.16); t=(b-a)/np.linalg.norm(b-a); z=T3(nz(s)); G=('trastos',trozo(s)); u2=sh(0,[s],[l])[0]; so=1.
    for f in(1,-1): u=xuv('trole'); e=[a,b] if f>0 else [b,a]; q3(G,'cosas',[e[0]+z*f*1.25,e[1]+z*f*1.25,e[1]+z*f*1.12+V(0,3,0),e[0]+z*f*1.12+V(0,3,0)],[(u[0],u[3]),(u[2],u[3]),(u[2],u[1]),(u[0],u[1])],(1,1,1),z*f,u2)
    for q,f in((b,1),(a,-1)): u=xuv('trolef'); g=t*f*.0; q3(G,'cosas',[q+z*1.25+g,q-z*1.25+g,q-z*1.12+V(0,3,0)-t*f*.18,q+z*1.12+V(0,3,0)-t*f*.18],[(u[0],u[3]),(u[2],u[3]),(u[2],u[1]),(u[0],u[1])],(1,1,1),t*f,u2)
    x=tir('pared'); q3(G,'casa',[a+z*1.0+V(0,2.86,0)+t*.3,b+z*1.0+V(0,2.86,0)-t*.3,b-z*1.0+V(0,2.86,0)-t*.3,a-z*1.0+V(0,2.86,0)+t*.3],[(x[0],x[3]),(x[2],x[3]),(x[2],x[1]),(x[0],x[1])],UN(236,226,198),(0,1,0),u2)
    for f in(-.3,.3): cable(p+z*f+V(0,2.9,0),p-t*4.6+z*f*1.2+V(0,6.7,0),0,.05,1,G)
    LIM.append((s-6.5,s+6.5,abs(l)-1.9 if sg>0 else 999,-(abs(l)-1.9) if sg<0 else -999))
def coche(s,sg,col):
    l=sg*(float((LI if sg>0 else LD)(s))-1.5); p=W(s,l,.16); t=T3(tg(s)); z=T3(nz(s)); G=('trastos',trozo(s)); u2=sh(0,[s],[l])[0]; u=xuv('coche'); x0,y0_,x1,y1_=u
    for f in(1,-1): q3(G,'cosas',[p-t*1.7+z*f*.74,p+t*1.7+z*f*.74,p+t*1.7+z*f*.70+V(0,1.5,0),p-t*1.7+z*f*.70+V(0,1.5,0)],[(x0,y1_),(x1,y1_),(x1,y0_),(x0,y0_)],col,z*f,u2)
    pf=[(-1.62,.55),(-1.56,.80),(-1.08,.88),(-.65,1.36),(.40,1.32),(.85,.84),(1.40,.80),(1.62,.72),(1.62,.34)]; w=tir('pared')          # de atrás adelante (el dibujo mira a la derecha)
    for i in range(len(pf)-1): (a,b),(c,d)=pf[i],pf[i+1]; vi=i in(2,4); cc=UN(60,72,80) if vi else np.asarray(col)*.95; q3(G,'casa',[p+t*a+z*.70+V(0,b,0),p+t*a-z*.70+V(0,b,0),p+t*c-z*.70+V(0,d,0),p+t*c+z*.70+V(0,d,0)],[(w[0],w[3]),(w[2],w[3]),(w[2],w[1]),(w[0],w[1])],cc,(lambda n:n if n[1]>-.01 else -n)(T3(tg(s))*-(d-b)+V(0,1,0)*(c-a)),u2)
    LIM.append((s-3,s+3,abs(l)-1.1 if sg>0 else 999,-(abs(l)-1.1) if sg<0 else -999))
for s,sg in((120,-1),(430,-1),(690,-1),(sC+150,1),(sC+300,-1),(sC+560,1),(sC+700,-1)): trole(s,sg)
CC=[(206,92,76),(112,150,160),(232,200,120),(150,176,132),(238,232,216),(98,112,136)]
for s in np.arange(sC-60,sA-70,23.):
    for sg in(1,-1): (R.random()<.55 and libre(s) and all(abs(s-q)>12 for q in(sC+150,sC+300,sC+560,sC+700))) and coche(s+R.uniform(-4,4),sg,UN(*CC[R.integers(6)]))
for s in(60,210,300,520,760): coche(s,-1,UN(*CC[R.integers(6)]))
# ------------------------------------------------ la ladera: casas y más casas hasta el fondo
rp=R; pt=[]; g=13.5; nl=0
xs,zs=np.meshgrid(np.arange(-1120,90,g),np.arange(-860,1080,g)); xs=(xs+rp.uniform(-4.2,4.2,xs.shape)).ravel(); zs=(zs+rp.uniform(-4.2,4.2,zs.shape)).ravel(); dd,sd,ld=lateral(xs,zs); Tt=tierra(xs,zs); viad=(sd>va-20)&(sd<vb+20)
ok=(Tt>3.2)&(xs<costa_x(zs)-24)&((dd>31)&(dd<430))&~((sd>z0-14)&(sd<z1+14)&(ld>0)&(ld<112)); ok|=(viad&(dd<=31)&(np.abs(ld)>6)&(Tt>3.2)); ok&=rp.random(len(xs))<np.where(dd<150,.92,.92-.0024*(dd-150)); yv=np.interp(sd,SS,YR)
idx=np.flatnonzero(ok); hl=rp.uniform(8,17,len(xs))
for i in idx:
    x,z,y=xs[i],zs[i],Tt[i]; h=hl[i]
    if viad[i] and abs(ld[i])<34: h=min(h,yv[i]-y-9.); 
    if sMi+60<sd[i]<sV+30 and ld[i]<0 and dd[i]<330: h=min(h,yv[i]-y-3.+max(0,dd[i]-190)*.05)          # que el mirador mire
    if h<5: continue
    if dd[i]<48 and not viad[i]: h=min(h,max(6.,yv[i]+14-y))
    an=math.atan2(-1,0)*0+rp.uniform(-.35,.35)+(math.pi/2 if rp.random()<.18 else 0); e=np.array([math.sin(an),math.cos(an)]); w,f_=rp.uniform(8.5,12.5),rp.uniform(8,11); n=np.array([e[1],-e[0]]); c0=V(x,y-7,z); t=T3(e);o=T3(n); G=('ladera',int((x+1200)//200)*20+int((z+900)//200)); col=lin(np.array(COL[rp.integers(len(COL))])/255.); q=rp.integers(12); uv=((q%4)*.25+.002,(q//4)*340/1024+.002,(q%4+1)*.25-.002,((q//4)+1)*340/1024-.002); H=h+7; nl+=1; k0=uv[1]+(uv[3]-uv[1])*min(1.,h/19.); vb_=uv[3] if h>12 else k0+(uv[3]-uv[1])*0
    for a,b,nn in((-t*w/2+o*f_/2,t*w/2+o*f_/2,o),(t*w/2-o*f_/2,-t*w/2-o*f_/2,-o),(t*w/2+o*f_/2,t*w/2-o*f_/2,t),(-t*w/2-o*f_/2,-t*w/2+o*f_/2,-t)): vv=uv[1]+(uv[3]-uv[1])*min(1.,H/21.); q3(G,'lejos',[c0+a,c0+b,c0+b+V(0,H,0),c0+a+V(0,H,0)],[(uv[0],vv),(uv[2],vv),(uv[2],uv[1]),(uv[0],uv[1])],col,nn)
    al=rp.uniform(2.2,3.6); ty=c0+V(0,H,0); tc=lin(np.array([(255,246,236),(236,214,196),(255,232,206)][rp.integers(3)])/255.); v_=.6
    if rp.random()<.86:
        for sg in(1,-1): q3(G,'teja',[ty-t*(w/2+v_)+o*sg*(f_/2+v_)-V(0,.3,0),ty+t*(w/2+v_)+o*sg*(f_/2+v_)-V(0,.3,0),ty+t*(w/2+v_)+V(0,al,0),ty-t*(w/2+v_)+V(0,al,0)],[(0,0),(w/4,0),(w/4,-1.4),(0,-1.4)],tc,o*sg*al/(f_/2)+V(0,1,0))
        for sg in(1,-1): P=[ty+t*sg*w/2+o*f_/2,ty+t*sg*w/2-o*f_/2,ty+t*sg*w/2+V(0,al,0)]; p_=tir('pared'); A.tri(G,'casa',P,[t*sg]*3,[(p_[0],p_[3]),(p_[2],p_[3]),((p_[0]+p_[2])/2,p_[1])],[LUZ]*3,[(*col,1.)]*3,[[0,1,2]] if np.cross(P[1]-P[0],P[2]-P[0])@(t*sg)<0 else [[0,2,1]])
    else: q3(G,'losa',[ty-t*w/2+o*f_/2,ty+t*w/2+o*f_/2,ty+t*w/2-o*f_/2,ty-t*w/2-o*f_/2],[(0,0),(2,0),(2,2),(0,2)],(1,1,1),(0,1,0))
    if dd[i]<60: bulto([(c0+a)[[0,2]] for a in(-t*w/2+o*f_/2,t*w/2+o*f_/2,t*w/2-o*f_/2,-t*w/2-o*f_/2)],y+h+al*.6)
print('casas de la ladera',nl)
# el suelo entre ellas
g=20.; X,Z=np.meshgrid(np.arange(-2200,121,g),np.arange(-1500,1701,g),indexing='ij'); d_,s_,l_=lateral(X,Z); Y=tierra(X,Z)-.7; yv=np.interp(s_,SS,YR); vi_=(s_>va-10)&(s_<vb+10); Y=np.where((d_<40)&~vi_,np.minimum(Y,yv-2.6),Y); pz=(s_>z0-16)&(s_<z1+16)&(l_>0)&(l_<110); Y=np.where(pz,np.minimum(Y,yv-1.5),Y); Y=np.where(Y<0,-8.,Y); far=ss(700,1500,np.hypot(X+400,Z-150)); mo=sum(a*np.sin((X*math.cos(q)+Z*math.sin(q))/w+f) for a,q,w,f in((38,.4,190,0),(24,1.7,110,1),(15,2.6,63,2),(9,.9,37,3),(7,2.1,23,4))); Y=Y+far*(mo+22)*(Y>8)+ss(420,700,d_)*(1-far)*mo*.35*(Y>8)
gx,gz=np.gradient(Y,g); NN=np.stack([-gx,np.ones_like(Y),-gz],-1); NN/=np.linalg.norm(NN,axis=-1)[...,None]; ve=.5+.5*np.sin(X/63.+1.3*np.sin(Z/47.)); hi=np.array([.40,.50,.24]); oc=np.array([.74,.62,.40]); C_=(hi*ve[...,None]+oc*(1-ve[...,None])); C_=C_*(1-far[...,None])+np.array([.36,.50,.40])*far[...,None]; 
for a in range(0,X.shape[0]-1,16):
    for b in range(0,X.shape[1]-1,16):
        sl=(slice(a,min(a+17,X.shape[0])),slice(b,min(b+17,X.shape[1]))); y=Y[sl]
        if y.max()<=-1: continue
        n,m=y.shape; P=np.stack([X[sl],y,Z[sl]],-1).reshape(-1,3); i=np.arange(n-1)[:,None]*m+np.arange(m-1); I=np.stack([i,i+1,i+m+1,i,i+m+1,i+m],-1).reshape(-1,3); t=P[I]; ok=t[...,1].max(1)>-1; I=I[ok]; t=t[ok]; fn=np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0]); mal=fn[:,1]>0; I[mal]=I[mal][:,[0,2,1]]
        A.tri(('tierra',a*10+b//16),'hierba',P,NN[sl].reshape(-1,3),P[:,[0,2]]/14.,np.tile(LUZ,(len(P),1)),np.concatenate([C_[sl].reshape(-1,3),np.ones((len(P),1))],1),I)
if __name__=='__main__':
    A.exporta('ciudad',{'casas':560,'suelo':1400,'trastos':230,'cable':190,'barcas':420,'viaducto':1500,'plaza':1600,'ladera':1700,'tierra':5000,'faro':3000}); T=hornea(LI,LD); cv2.imwrite('/tmp/tinta/sombra.png',(T*255).astype(np.uint8)); pickle.dump(dict(LIM=LIM,TECHO=TECHO,ARC=ARC,PONE=PONE),open('/tmp/tinta/ciudad.pkl','wb'))
    print('sombra',T.shape,T.mean())
