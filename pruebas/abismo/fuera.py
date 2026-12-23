#!/usr/bin/env python3
"""Lo que va al aire libre: playa del faro, bosque de los gigantes, presa y fachada de la fábrica. Cuece la luz → /tmp/abismo/fuera.pkl"""
import sys,pickle,time
from terreno import *
import cocina
R=np.random.default_rng(5)
HOR=C(176,172,164);HOS=C(128,126,122);HON=C(74,73,72);MET=C(92,96,100);OXI=C(140,84,54);AMA=C(230,172,30)
LAMB=V(1.0,.55,.16);LROJ=V(1.0,.10,.05)
CORT=C(158,98,68);CORO=C(96,62,46);MUSG=C(96,122,48);MADC=C(206,150,92)
DUROS=[];SITIOS=[];SOM=[]
def duro(s,l,r): p=W(s,l); DUROS.append((p[0],p[2],r))
f3=lambda P,m=3:fbm(P[...,0]+P[...,1]*.7,P[...,2]-P[...,1]*.4,18,77+m,3)
# ================================================================= calzada
def piso(s0,s1,est,w=12.05): tira('in','firme',s0,s1,-w,.0,w,.0,HOS,4.2,3.02,(0,1),uv0=-w,U2=(est,0))
# ================================================================= franja de terreno
ARE=C(238,216,170);ARM=C(196,166,120);HIE=C(104,124,66);HIO=C(66,90,50);SUE=C(120,92,62);SUM=C(84,100,54);ROC=C(148,136,122);ROO=C(118,104,92);PAV=C(214,200,178)
def color_t(P,N_,s,l,tr_):
    """albedo + (roca, verde) según altura, pendiente y zona"""
    y=P[...,1]; ny=np.clip(N_[...,1],0,1); a=np.abs(l); n=fbm(P[...,0],P[...,2],34,15,3); m=fbm(P[...,0],P[...,2],150,16,2); q=lambda k:k[...,None]
    ro=ss(.84,.70,ny+(n-.5)*.16); ar=ss(70,30,tr_)*ss(9,5,y); bo=ss(960,1120,s)*(1-ss(3020,3140,s)); fl=ss(3040,3150,s)
    c=HIE*(1-q(m))+HIO*q(m); sb=SUE*(1-q(ss(.42,.60,n)))+SUM*q(ss(.42,.60,n)); c=c*(1-q(bo))+sb*q(bo); ve=np.ones(y.shape)*(1-.45*bo)
    c=c*(1-q(ar))+(ARE*(1-q(ss(1.4,.2,y)))+ARM*q(ss(1.4,.2,y)))*q(ar); ve=ve*(1-ar)
    c=c*(1-q(fl)*.72)+C(74,84,62)*q(fl)*.72*(.75+.5*q(m)); rc=ROC*(1-q(n))+ROO*q(n); c=c*(1-q(ro))+rc*q(ro); ve=ve*(1-ro); return c,ro,ve
def franja():
    LL=np.r_[12.0,13.2,15,18,21.5,25.5,29.5,34,41,50,62,77,93,110]
    for sg in(1,-1):
        for a,b in((0,3150),(4070,4090)):
            for sg_ in cortes(a,b,6.):
                S_,L_=np.meshgrid(sg_,LL*sg,indexing='ij'); Y=perfil(S_,L_); Y[:,0]=fr(sg_)[3]-.02; 
                P=W(S_,L_,Y,True); e=1.5; dx=(perfil(S_+e,L_)-perfil(S_-e,L_))/(2*e); dl=(perfil(S_,L_+e)-perfil(S_,L_-e))/(2*e); p,t,iz,_=fr(S_); N_=np.stack([-dx*t[...,0]-dl*iz[...,0],np.ones(S_.shape),-dx*t[...,1]-dl*iz[...,1]],-1); N_/=np.linalg.norm(N_,axis=-1)[...,None]
                tr_=tierra(P[...,0],P[...,2]); c,ro,ve=color_t(P,N_,S_,L_,tr_)
                pas=(1-ss(970,1010,S_))*(ss(12.2,12.8,L_)*(1-ss(20.8,21.6,L_)) if sg>0 else ss(12.2,12.8,-L_)*(1-ss(16.8,18.2,-L_))); pas=np.maximum(pas,ss(3050,3080,S_)*(1-ss(15,18.5,np.abs(L_)))); c=c*(1-pas[...,None])+(PAV if a<3000 and sg_[0]<1500 else HOR)*pas[...,None]; ve=ve*(1-pas)
                rejilla(('fuera',trozo(sg_.mean())),'tierra',P,c,np.stack([S_,L_],-1),(0,1,0),U2=np.stack([ro,ve+2*(pas>.5)],-1),N_=N_)
def lejos():
    """el resto del mundo, en rejilla de 50 m"""
    e=50.; X=np.arange(-2600,4001,e);Z_=np.arange(-1500,8001,e); XX,ZZ=np.meshgrid(X,Z_); Y=alto(XX,ZZ); d,s,l=sl(XX,ZZ); a=np.abs(l)
    baja=((s<3150)&(d<108)); pq=np.zeros_like(Y); pq[baja]=perfil(s[baja],l[baja]); Y=np.where(baja,np.minimum(Y,pq)-9,Y)
    for q in(-1,1):          # junto al borde de la franja, un poco por debajo
        pass
    Y=np.where((s>=3150)&(s<4090)&(a<62),np.minimum(Y,np.where(l>0,999,96)),Y); Y=np.where((s>=3150)&(s<4100)&(a<48),Y-ss(48,20,a)*14,Y); Y=np.where((s>=4060)&(s<5045)&(a<108),np.minimum(Y,112),Y)
    gz,gx=np.gradient(alto(XX,ZZ),e); N_=np.stack([-gx,np.ones_like(gx),-gz],-1); N_/=np.linalg.norm(N_,axis=-1)[...,None]; P=np.stack([XX,Y,ZZ],-1); tr_=tierra(XX,ZZ); c,ro,ve=color_t(P,N_,np.where(s>4400,5000,s),l,tr_)
    n=8; fuera=(Y<-6)|(tr_<-120)
    for i in range(0,len(Z_)-1,n):
        for j in range(0,len(X)-1,n):
            u=slice(i,min(i+n,len(Z_)-1)+1);v=slice(j,min(j+n,len(X)-1)+1)
            if fuera[u,v].all(): continue
            q=P[u,v]; 
            rejilla(('lejos',i*40+j//n),'tierra',q,c[u,v],np.stack([XX[u,v],ZZ[u,v]],-1),(0,1,0),U2=np.stack([ro[u,v],ve[u,v]],-1),N_=N_[u,v])
            hu=((s[u,v]>4342)&(s[u,v]<5125)&(a[u,v]<82)).ravel()          # donde está la fábrica no hay monte
            if hu.any(): b=AL.b.pop(); I=b[6][~hu[b[6]].any(1)]; len(I) and AL.b.append(b[:6]+(I,)+b[7:])
def embalse():
    e=60.; X=np.arange(-1500,700,e);Z_=np.arange(2500,4700,e); XX,ZZ=np.meshgrid(X,Z_); Y=alto(XX,ZZ); d,s,l=sl(XX,ZZ)
    for i in range(len(Z_)-1):
        for j in range(len(X)-1):
            uu=(XX[i:i+2,j:j+2]-pc[0])*EJE[0]+(ZZ[i:i+2,j:j+2]-pc[1])*EJE[1]
            if Y[i:i+2,j:j+2].min()<LAGO+1 and uu.max()<130 and not (l[i:i+2,j:j+2].max()>-22 and d[i:i+2,j:j+2].min()<800): 
                P=np.stack([XX,np.full_like(Y,LAGO),ZZ],-1)[i:i+2,j:j+2]; u=(P[...,0]-pc[0])*EJE[0]+(P[...,2]-pc[1])*EJE[1]
                rejilla(('lejos',900+i//9*10+j//9),'embalse',P,C(70,130,128),P[...,[0,2]],(0,1,0),cap=1)
    # y la tira pegada a la presa, siguiendo su curva
    tira('fuera','embalse',P1-60,P2+60,-15.5,LAGO+.02,-96,LAGO+.02,C(70,130,128),20,30,(0,1),absy=True)
# ================================================================= árboles gigantes
def tronco(s,l,r,h,sem,lad=20,cerca_=True,hueco=None):
    q=np.random.default_rng(sem); y0=float(perfil(s,l))-1.5; c=W(s,l,y0,True); n=int(q.integers(5,8)); f=q.uniform(0,6.28); am=q.uniform(.55,.95); gi=q.uniform(-.004,.004)
    ru=lambda AN,Y: 1+.07*np.sin(n*2*AN+f)+.05*np.sin(5*AN+Y*.05+f*2)+(.45+am*np.maximum(0,np.sin(n*AN+f))**2)*np.exp(-Y/(r*.85))-.30*np.clip(Y/h,0,1)
    ys=[0,1.5,3.2,5.5,8.5,12.5,18,26,37,52,70,h] if cerca_ else [0,3,8,18,40,h]
    al=lambda AN,Y: (CORT*.82+CORO*.18)[None,None]*(1-.5*np.exp(-Y/3.)[...,None]*0)*(.80+.45*ruido(AN*3,Y*.12,1,sem)[...,None])*(1-ss(.35,.75,np.sin(AN+f)*.5+.5)[...,None]*(np.exp(-Y/16.)[...,None]))+MUSG*ss(.35,.75,np.sin(AN+f)*.5+.5)[...,None]*np.exp(-Y/16.)[...,None]
    torno(c,[(r,y) for y in ys],lad,CORT,'corteza',('fuera',trozo(s)),t=999,ru=ru,al=al); 
    if cerca_:          # raíces que salen a ras de suelo
        for k in range(n):
            a=(math.pi/2-f+k*math.tau)/n+q.uniform(-.15,.15); L=q.uniform(1.0,1.7)*r; pr=[(r*.95,3.2),(r*1.35,2.0),(r*1.9,1.2),(r*1.9+L,-.6)]; P=np.array([[c[0]+math.sin(a+i*.06)*rr,0,c[2]+math.cos(a+i*.06)*rr] for i,(rr,_) in enumerate(pr)]); 
            if np.abs(sl(P[:,0],P[:,2])[2]).min()<14.5: continue
            _,ss2,ll2=sl(P[:,0],P[:,2]); P[:,1]=perfil(ss2,ll2)+np.array([y for _,y in pr])*.8; tubo(P,[r*.30,r*.24,r*.17,r*.07],7,CORT*.62+MUSG*.35,'corteza',('fuera',trozo(s)))
    return c,h
def bola(c,rx,ry,gr,sem,A,n=9,m=6):
    q=np.random.default_rng(sem); a,b=np.meshgrid(np.linspace(0,math.tau,n+1),np.linspace(-1.35,1.45,m),indexing='ij'); d=np.stack([np.sin(a)*np.cos(b),np.sin(b),np.cos(a)*np.cos(b)],-1); g=q.uniform(0,99); k=.72+.62*fbm(d[...,0]*3+d[...,1]*2+g,d[...,2]*3-d[...,1]*1.5+g,1.6,3,2); k[-1]=k[0]; P=c+d*np.array([rx,ry,rx])*k[...,None]; N_=d/np.array([rx,ry,rx]); N_/=np.linalg.norm(N_,axis=-1)[...,None]
    rejilla(gr,'copa',P,A*(.8+.35*ss(-.6,1,d[...,1])[...,None]),np.stack([a*rx,b*ry],-1),d,N_=N_)
VER=[C(104,136,60),C(84,122,60),C(130,152,66),C(72,108,66)]
def copa(c,h,r,sem,k=6,amp=1.):
    q=np.random.default_rng(sem)
    for i in range(k):
        a=q.uniform(0,6.28); d=q.uniform(2,11)*amp; y=c[1]+h*(.50+.52*(i+q.uniform(0,.9))/k); R_=q.uniform(12,19)*amp*(1.12-.35*i/k); bola(np.array([c[0]+math.sin(a)*d,y,c[2]+math.cos(a)*d]),R_,R_*q.uniform(.42,.62),('fuera',trozo(sl(c[0],c[2])[1])),sem*7+i,VER[q.integers(4)])
        if i<2: tubo([c+V(0,y-c[1]-9,0),c+V(math.sin(a)*d*.8,y-c[1]-2,math.cos(a)*d*.8)],[1.1,.5],5,CORO,'corteza',('fuera',trozo(sl(c[0],c[2])[1])))
LEJ=[]          # troncos de lejos (van repetidos): x,y,z,escala,altura,giro
def bosque():
    s0=1040; OC=[]
    lib=lambda s,l: not(1905<s<1985) and not(2375<s<2490 and abs(l)<44)
    # primera fila, a los lados
    for sg in(1,-1):
        s=s0+(9 if sg>0 else 26)
        while s<3010:
            l=sg*R.uniform(39,49); r=R.uniform(4.6,8.2); h=R.uniform(84,118)
            if lib(s,l): c,h=tronco(s,l,r,h,int(s)*2+(sg>0)); copa(c,h,r,int(s)*3+(sg>0),6); OC.append((c[0],c[2],r*2.2))
            s+=R.uniform(27,40)
    # unos pocos dentro del claro, para esquivar
    for s,l in((1262,-22.5),(1395,23.5),(1508,-23),(2126,24),(2228,-23.5),(2322,23),(2602,-24),(2716,23.5),(2842,-23)):
        r=3.6; c,h=tronco(s,l,r,R.uniform(80,100),int(s)+9,16); copa(c,h,r,int(s)+5,3); duro(s,l,r*1.35); OC.append((c[0],c[2],8))
    # los de detrás: piezas repetidas
    for s in np.arange(930,3130,13.):
        for sg in(1,-1):
            for k in range(3):
                if R.random()<.62:
                    l=sg*(66+k*34+R.uniform(-13,13)); q=W(s+R.uniform(-9,9),l); 
                    if s<1020 and sg>0: continue
                    y=float(perfil(s,l)) if abs(l)<110 else float(alto(q[0],q[2]))
                    if y<2.5 or min((q[0]-o[0])**2+(q[2]-o[1])**2 for o in OC)<150: continue
                    OC.append((q[0],q[2],6)); LEJ.append((q[0],y-2,q[2],R.uniform(.8,1.25),R.uniform(.82,1.2),R.uniform(0,6.28),int(R.integers(3)),s,l))
    # raíces en arco por encima de la carretera
    a,b=M['raiz']
    for k,s in enumerate(np.linspace(a+24,b-26,6)):
        sg=1 if k%2 else -1; H=[19,15,22,16.5,20,17][k]; u=np.linspace(0,1,15); L=sg*(-33+66*u); Y=H*(1-np.abs(2*u-1)**2.3)-3*np.abs(2*u-1)+np.sin(u*9+k)*.7; S_=s+np.sin(u*3.1+k)*9; P=np.array([W(q,l_,0) for q,l_ in zip(S_,L)]); P[:,1]=fr(S_)[3]+Y; tubo(P,3.0-1.3*u+.25*np.sin(u*17+k),11,CORT*.75+MUSG*.22,'corteza',('fuera',trozo(s)))
        P2=P[2:12]+V(0,1.6,0)+np.stack([np.sin(u[2:12]*8)*2.2,np.cos(u[2:12]*10)*1.1,np.cos(u[2:12]*8)*2.2],-1); tubo(P2,np.linspace(1.1,.35,10),7,CORT*.6+MUSG*.4,'corteza',('fuera',trozo(s)))
    # el coloso: se pasa por dentro
    sc=1945.; p,t,iz,y0=fr(sc); T=V(t[0],0,t[1]);Z=V(iz[0],0,iz[1]); c0=V(p[0],float(y0)-1.5,p[1]); HH=18.6; hw=lambda y:15.6*np.sqrt(np.clip(1-(np.clip(y-1.5,0,None)/(HH-1.5))**2.4,0,1)); RR=lambda an,y:24*(1+.06*np.sin(9*an+1)+(.22+.30*np.maximum(0,np.sin(6*an+.4))**2)*np.exp(-y/11.)-.28*np.clip(y/150,0,1)+.04*np.sin(4*an+y*.06)); gr=('fuera',trozo(sc))
    ys=np.r_[0,2,4.5,7,9.5,12,14.2,16,17.4,HH]
    al=lambda AN,Y: CORT*(.78+.42*ruido(AN*5,Y*.09,1,8)[...,None])*(1-.6*np.exp(-Y/14.)[...,None]*ss(.3,.8,np.sin(3*AN)*.5+.5)[...,None])+MUSG*.6*np.exp(-Y/14.)[...,None]*ss(.3,.8,np.sin(3*AN)*.5+.5)[...,None]
    bor={1:[],-1:[]}
    for lado in(1,-1):          # an: 0 = delante (+T), pi/2 = izquierda
        AN=[]
        for y in ys: h_=float(hw(np.array(y))); r=26.; a_=math.asin(min(.99,h_/r)); AN.append(np.linspace(a_,math.pi-a_,17)*lado)
        AN=np.array(AN); Y=ys[:,None]*np.ones(17); Rr=RR(AN,Y); 
        for j in(0,-1): h_=hw(ys); Rr[:,j]=np.where(h_>.3,h_/np.maximum(np.abs(np.sin(AN[:,j])),1e-3),Rr[:,j])
        P=c0+Rr[...,None]*(np.cos(AN)[...,None]*T+np.sin(AN)[...,None]*Z)+Y[...,None]*V(0,1,0); rejilla(gr,'corteza',P,al(AN,Y),np.stack([np.abs(AN)*26,Y],-1),P-c0-Y[...,None]*V(0,1,0)); bor[lado]=(P[:,0],P[:,-1])
        n=9; u=np.linspace(0,1,n)[None,:,None]; Q=bor[lado][0][:,None]*(1-u)+bor[lado][1][:,None]*u; dv=np.linspace(0,1,n); Q=Q+Z*lado*(np.sin(dv*math.pi*3)*.7)[None,:,None]*np.clip((HH-ys)/HH,0,1)[:,None,None]; rejilla(gr,'corteza',Q,MADC*.62,np.stack([np.ones((len(ys),1))*np.linspace(0,46,n),ys[:,None]*np.ones(n)],-1)[...,::-1],-Z*lado+V(0,-.4,0),U2=(1,0))
    ya=np.r_[HH,22,27,34,44,58,76,98,124,150]; AN,Y=np.meshgrid(np.linspace(0,math.tau,33),ya); Rr=RR(AN,Y); P=c0+Rr[...,None]*(np.cos(AN)[...,None]*T+np.sin(AN)[...,None]*Z)+Y[...,None]*V(0,1,0); rejilla(gr,'corteza',P,al(AN,Y),np.stack([AN*26,Y],-1),P-c0-Y[...,None]*V(0,1,0))
    for i in range(9): a=i*.7; bola(c0+V(math.sin(a)*24,122+R.uniform(-12,24),math.cos(a)*24),19,10,gr,900+i,VER[i%4],10,6)
    for l in(-19.5,19.5): duro(sc-9,l,3.4);duro(sc,l,3.8);duro(sc+9,l,3.4)
    for d_ in(-15,-5,5,15):          # farolillos dentro
        for l in(-13.9,13.9): caja(sc+d_,l,4.6,.7,.7,1.0,V(.3,.3,.3),'luz','fuera',E=V(1,.62,.24)*16,sin='',t=9)
    LIM.append((sc-21,sc+21,14.2,-14.2))
    # el tronco caído: 90 m de túnel hueco, con agujeros por donde entra la luz
    a,b=2388,2478; yc=6.2; Ri=15.6; Ro=19.; NA=49; an=np.linspace(-.42,math.pi+.42,NA)
    for sg_ in cortes(a,b,5.):
        for i in range(len(sg_)-1):
            for (r_,hac,A,cod) in((Ri,-1,MADC*.55,1.),(Ro,1,CORT*.8+MUSG*.15,0.)):
                S_=np.array([sg_[i],sg_[i+1]]); ex=lambda q:np.where(q<=a+.01,q-3-2.2*np.sin(an*5)-1.3*np.sin(an*13)-1.6*np.abs(np.sin(an*21)),np.where(q>=b-.01,q+3+2.2*np.sin(an*4+1)+1.3*np.sin(an*13)+1.6*np.abs(np.sin(an*21)),q)); SS_=np.stack([ex(np.full(NA,q)) for q in S_]); rr=r_*(1+.035*np.sin(an*7+SS_*.05)+.03*np.sin(SS_*.21+an*3)); LL_=rr*np.cos(an); YY=yc+rr*np.sin(an); PP=W(SS_,LL_,YY); H_=np.stack([W(SS_,LL_*0,YY*0+yc)-PP],0)[0]*-hac
                ag=[]; sm=(sg_[i]+sg_[i+1])/2
                for (hs,ha,hr) in((2404,1.0,.36),(2421,2.15,.30),(2437,1.35,.42),(2456,2.0,.36),(2468,.8,.26)): ag.append((np.abs((an[:-1]+an[1:])/2-ha)<hr)&(abs(sm-hs)<6.2))
                ag=np.any(ag,0); blq=np.split(np.arange(NA-1),np.where(np.diff(ag.astype(int)))[0]+1)
                for q in blq:
                    if ag[q[0]]: continue
                    j=slice(q[0],q[-1]+2); rejilla(('fuera',trozo(sm)),'corteza',PP[:,j],A,np.stack([an[j][None]*r_*np.ones((2,1)),SS_[:,j]],-1),H_[:,j],U2=(cod,0))
    # bordes de los agujeros y de las bocas: anillos que unen por dentro y por fuera
    for q0,sgn in((a,-1),(b,1)):
        sx=(q0-3-2.2*np.sin(an*5)-1.3*np.sin(an*13)-1.6*np.abs(np.sin(an*21))) if sgn<0 else (q0+3+2.2*np.sin(an*4+1)+1.3*np.sin(an*13)+1.6*np.abs(np.sin(an*21))); PP=[]
        for r_ in(Ri,Ro): rr=r_*(1+.035*np.sin(an*7+sx*.05)+.03*np.sin(sx*.21+an*3)); PP.append(W(sx,rr*np.cos(an),yc+rr*np.sin(an)))
        _,t,_,_=fr(q0); rejilla(('fuera',trozo(q0)),'corteza',np.array(PP),MADC*.9,np.stack([np.stack([an*Ri,0*an],-1),np.stack([an*Ri,0*an+3.4],-1)],0),V(t[0],0,t[1])*sgn,U2=(1,0))
    for (hs,ha,hr) in((2404,1.0,.36),(2421,2.15,.30),(2437,1.35,.42),(2456,2.0,.36)):
        c=W(hs,17*math.cos(ha),yc+17*math.sin(ha)); dr=V(-math.sin(.9)*math.cos(.72),-math.sin(.72),-math.cos(.9)*math.cos(.72)); T_=V(*[fr(hs)[1][0],0,fr(hs)[1][1]]); q=np.cross(dr,T_); q/=np.linalg.norm(q)
        for k in range(3): w_=T_*math.cos(k*1.05)+q*math.sin(k*1.05); P=np.array([[c-w_*4,c+w_*4],[c+dr*24-w_*4.6,c+dr*24+w_*4.6]]); rejilla(('haz',trozo(hs)),'haz',P,V(0,0,0),np.array([[[0,0],[1,0]],[[0,1],[1,1]]],float),np.cross(w_,dr),E=V(1,.93,.70)*.10,cap=1)
    for s in np.arange(a+6,b,13.):
        for l in(-14.5,14.5): caja(s,l,5.2,.7,.7,1.0,V(.3,.3,.3),'luz','fuera',E=V(1,.62,.24)*14,sin='',t=9)
    LIM.append((a-8,b+8,13.6,-13.6))
    # rayos de sol entre las copas
    dr=V(-math.sin(.9)*math.cos(.72),-math.sin(.72),-math.cos(.9)*math.cos(.72))
    for s in np.arange(1090,3000,31.):
        if 1880<s<2010 or 2370<s<2495: continue
        l=R.uniform(-24,24); p=W(s,l,0); a_=p-dr*78; an_=R.uniform(0,3.14); w0=R.uniform(1.8,4.2)
        for k in range(2): w_=np.cross(dr,V(math.cos(an_+k*1.5),.2,math.sin(an_+k*1.5))); w_/=np.linalg.norm(w_); P=np.array([[a_-w_*w0,a_+w_*w0],[p-w_*w0*1.5,p+w_*w0*1.5]]); rejilla(('haz',trozo(s)),'haz',P,V(0,0,0),np.array([[[0,.25],[1,.25]],[[0,1.],[1,1.]]],float),np.cross(w_,dr),E=V(1,.95,.72)*.085,cap=1)
    # setas gigantes con las láminas encendidas
    for s in np.r_[np.arange(1130,3000,74.)]:
        sg=R.choice([-1,1]); l=sg*R.uniform(28.5,33)
        for k in range(R.integers(2,5)):
            e=R.uniform(.5,1.5); q0,q1=s+R.uniform(-4,4),l+R.uniform(-2.4,2.4); y=float(perfil(q0,q1)); c=W(q0,q1,y-.2,True); gr=('fuera',trozo(s)); torno(c,[(.42*e,0),(.30*e,1.4*e),(.36*e,3.0*e)],7,C(226,214,190),'corteza',gr,t=99,U2=(1,0)); torno(c,[(1.9*e,2.62*e),(1.75*e,3.15*e),(1.2*e,3.65*e),(.05,3.95*e)],11,C(196,84,60) if k%2 else C(214,160,92),'copa',gr,t=99); disco(c+V(0,2.66*e,0),.3*e,1.86*e,11,V(.5,.5,.5),'luz',gr,False,9,E=V(.25,.95,.78)*1.5)
    # puentes colgantes de tablas
    for s,h in((1335,21),(2300,24),(2765,22)):
        u=np.linspace(-1,1,25); L=u*41; Y=h+7*(u**2); P=np.stack([W(np.full(25,s+d_),L,Y) for d_ in(-1.3,1.3)],0); 
        for hac,A in((1,MADC*.8),(-1,MADC*.45)): rejilla(('fuera',trozo(s)),'corteza',P if hac>0 else P-V(0,.14,0),A,np.stack([np.stack([L,0*L],-1),np.stack([L,0*L+2.6],-1)],0),(0,hac,0),U2=(2,0))
        for d_ in(-1.35,1.35): tubo(W(np.full(25,s+d_),L,Y+1.25),.09,5,CORO,'corteza',('fuera',trozo(s)),U2=(1,0)); [tubo([W(s+d_,q,h+7*(q/41)**2),W(s+d_,q,h+7*(q/41)**2+1.3)],.05,3,CORO,'corteza',('fuera',trozo(s)),U2=(1,0)) for q in np.arange(-36,37,6.)]
LIM=[]
# ================================================================= la playa
def playa():
    # el faro, sobre su peñasco en el agua
    s=705; l=128; c=W(s,l,0,True); gr=('fuera',trozo(s)); rr=lambda AN,Y:1+.34*np.sin(3*AN+1)*np.exp(-Y/9)+.22*np.sin(7*AN+Y*.6)+.10*np.sin(13*AN-Y); torno(c+V(0,-5,0),[(38,0),(33,5),(27,9),(22,12.5),(16,14.6),(.1,15.2)],26,ROC,'tierra',gr,t=4,ru=rr,al=lambda AN,Y:ROO*(1-ss(10,14,Y)[...,None])+(ROC*.6+HIE*.4)*ss(10,14,Y)[...,None],U2=(1,0)); b=c+V(0,10,0)
    for k in range(6): r0,r1=4.4-k*.36,4.4-(k+1)*.36; torno(b,[(r0,k*5.),(r1,k*5.+5)],20,C(248,244,236) if k%2==0 else C(206,44,34),'liso',gr,t=9)
    torno(b,[(2.24,30),(3.7,30.6),(3.7,31.4),(2.3,31.4)],20,C(60,64,70),'liso',gr,t=9); torno(b,[(1.75,31.4),(1.75,34.2)],12,V(.5,.5,.5),'luz',gr,t=9,E=V(1,.88,.55)*5); torno(b,[(2.3,34.2),(2.2,35),(.2,37.4)],16,C(206,44,34),'liso',gr,t=9)
    c2=W(s+13,l-9,9.2,True); caja(s+12,l-10,9,7,5,3.6,C(246,242,232),'liso','fuera',absy=True); caja(s+12,l-10,12.6,8,6,1.1,C(196,92,60),'liso','fuera',absy=True)
    # bordillo del paseo y murete del lado de tierra
    for sg_ in cortes(0,985,10.): 
        tira('fuera','liso',sg_[0],sg_[-1],21.2,.55,21.2,-3.2,C(240,232,214),10,4,(1,0)); tira('fuera','liso',sg_[0],sg_[-1],20.6,.55,21.2,.55,C(250,244,228),10,4,(0,1)); tira('fuera','liso',sg_[0],sg_[-1],20.6,0,20.6,.55,C(240,232,214),10,4,(-1,0))
    # pórtico de salida
    s=SAL+36; 
    for l in(-15.4,15.4): caja(s,l,0,1.7,1.7,11.4,C(250,246,238),'liso','fuera',sin='a'); duro(s,l,1.35)
    caja(s,0,8.6,1.9,32.4,2.8,C(20,150,160),'liso','fuera'); 
    for d_ in(-1,1): caja(s+d_,0,8.45,.1,32.6,.3,C(250,196,60),'liso','fuera');caja(s+d_,0,11.25,.1,32.6,.3,C(250,196,60),'liso','fuera')
# ================================================================= la presa
def cara(y): return 15.2+np.maximum(0,-y-4)**1.32*.052          # paramento: a qué lateral está la pared a esa hondura
def presa():
    piso(3020,4340,2); a,b=P1-20,P2+20; pr=np.r_[-4,-9,-15,-22,-30,-39,-49,-60,-72,-85,-99,-114,-130.]
    # aceras y pretiles
    for sg in(1,-1):
        tira('fuera','hormigon',3105,4090,sg*12.0,.02,sg*13.6,.18,HOR,5,3,(0,1)); tira('fuera','hormigon',3105,4090,sg*13.6,.18,sg*13.6,1.35,HOR,5,3,(-sg,0)); tira('fuera','hormigon',3105,4090,sg*13.6,1.35,sg*14.7,1.35,HOR,5,3,(0,1)); tira('fuera','hormigon',3105,4090,sg*14.7,1.35,sg*14.7,-2.4,HOR,5,4,(sg,0))
        for s in np.arange(3130,4080,40.):          # farolas de hormigón
            caja(s,sg*14.1,1.3,1.1,1.0,7.6,HOR,grupo='fuera',sin='a',cap=3); caja(s,sg*12.6,8.2,1.0,4.0,.8,HOR,grupo='fuera',cap=3); caja(s,sg*11.6,8.12,.6,1.5,.1,V(.4,.4,.4),'luz','fuera',E=V(1,.86,.6)*9,sin='rifdt',cap=1)
    tira('fuera','hormigon',a,b,14.7,-2.4,16.6,-3.0,HOS,5,3,(0,-1)); tira('fuera','hormigon',a,b,16.6,-3.0,16.6,-4.2,HOR,5,3,(1,0)); tira('fuera','hormigon',a,b,16.6,-4.2,float(cara(-4)),-4.0,HOS,5,3,(0,-1))
    # paramento curvo
    ve=[(3462,3494),(3526,3558),(3594,3626),(3662,3694),(3726,3758)]          # vanos de los aliviaderos
    cs=sorted({a,b}|{q for v in ve for q in v}); 
    for u,v in zip(cs[:-1],cs[1:]):
        es=(u,v) in ve
        for sg_ in cortes(u,v,9.):
            for y0,y1 in zip(pr[:-1],pr[1:]):
                if es and -22<=y1 and y0<=-9: continue
                S_,Q=np.meshgrid(sg_,np.array([0,.5,1.]),indexing='ij'); Y=y0+(y1-y0)*Q; L=cara(Y); P=W(S_,L,Y); _,_,iz,_=fr(S_); rejilla(('fuera',trozo(sg_.mean())),'hormigon',P,HOR*(.86+.2*fbm(S_,Y*.4,60,4,2)[...,None]),np.stack([S_,Y],-1),np.stack([iz[...,0],0*Y+.35,iz[...,1]],-1),U2=(0,0))
        if es:          # boca, solera, y el chorro
            for q,h in((u,1),(v,-1)): _,t,_,_=fr(q); quad(('fuera',trozo(q+h)),'hormigon',W(q,cara(-9),-9),W(q,4,-9),W(q,4,-22),W(q,cara(-22),-22),HOS,V(t[0],0,t[1])*h,5)
            tira('fuera','hormigon',u,v,float(cara(-9)),-9,4,-9,HOS,6,5,(0,-1)); tira('fuera','hormigon',u,v,4,-9,4,-22,HON*.4,6,5,(1,0)); 
            Y=np.r_[-20.6,-20.8,-21.6,-24,np.linspace(-30,-126,12)]; L=np.r_[5,13,cara(-22)+.9,cara(Y[3:])+1.3+.012*(-Y[3:]-20)]; S_=np.linspace(u+1.2,v-1.2,7); SS_,I_=np.meshgrid(S_,np.arange(16),indexing='ij'); an_=1+np.clip(I_-3,0,None)*.022; P=W((SS_-(u+v)/2)*an_+(u+v)/2,L[I_]+.9*np.sin((SS_-u)/(v-u)*math.pi)**.5,Y[I_]); _,_,iz,_=fr(SS_); rejilla(('fuera',trozo((u+v)/2)),'cae',P,C(200,226,232),np.stack([SS_-u,-Y[I_]],-1),np.stack([iz[...,0],0*SS_+.4,iz[...,1]],-1),cap=1,U2=np.stack([1+0*SS_,np.minimum(1,np.minimum(SS_-u-1.2,v-1.2-SS_)/3.)],-1))
            for k in range(3):          # nube de agua abajo
                c=W((u+v)/2+R.uniform(-9,9),cara(-120)+R.uniform(6,26),-112+R.uniform(-6,8)); w_=V(iz[3,0,1],0,-iz[3,0,0]); h_=R.uniform(16,30); a_=R.uniform(18,32); PQ=np.array([[c-w_*a_+V(0,h_,0),c+w_*a_+V(0,h_,0)],[c-w_*a_-V(0,h_,0),c+w_*a_-V(0,h_,0)]]); rejilla(('nube',trozo((u+v)/2)),'nube',PQ,V(0,0,0),np.array([[[0,0],[1,0]],[[0,1],[1,1]]],float),V(iz[3,0,0],0,iz[3,0,1]),E=V(.34,.39,.42),cap=1)
    # contrafuertes
    for s in np.r_[np.arange(3196,3450,33.),np.arange(3774,4040,33.),[3510,3576,3644,3710]]:
        w=3.4; sal=5.5; Y=pr; L=cara(Y); T_=fr(s)[1]; Tv=V(T_[0],0,T_[1]); 
        for q in(-1,1): P=np.stack([W(np.full(len(Y),s+q*w/2),L-1,Y),W(np.full(len(Y),s+q*w/2),L+sal+(-Y)*.05,Y)],0); rejilla(('fuera',trozo(s)),'hormigon',P,HOR*.95,np.stack([np.stack([L,Y],-1),np.stack([L+sal,Y],-1)],0),Tv*q)
        P=np.stack([W(np.full(len(Y),s+q*w/2),L+sal+(-Y)*.05,Y) for q in(-1,1)],0); iz=fr(s)[2]; rejilla(('fuera',trozo(s)),'hormigon',P,HOR,np.stack([np.stack([0*Y,Y],-1),np.stack([0*Y+w,Y],-1)],0),V(iz[0],.3,iz[1])); quad(('fuera',trozo(s)),'hormigon',W(s-w/2,14,-4),W(s+w/2,14,-4),W(s+w/2,cara(-4)+sal+.2,-4),W(s-w/2,cara(-4)+sal+.2,-4),HOR,(0,1,0))
    # galerías con luz
    for y in(-34.,-55.,-78.):
        for s in np.arange(3180+(y%7)*3,4040,16.5):
            if abs(s-SC)<160 and y>-60: continue
            if (int(s*7+y)%5)<3: L=float(cara(y)); iz=fr(s)[2]; T_=fr(s)[1]; o=V(iz[0],.25,iz[1])*.25; quad(('fuera',trozo(s)),'luz',W(s-1,L,y)+o,W(s+1,L,y)+o,W(s+1,cara(y-3),y-3)+o,W(s-1,cara(y-3),y-3)+o,V(.3,.3,.3),V(iz[0],.3,iz[1]),9,E=LAMB*2.6)
    # portales: la carretera pasa entre dos torres con un edificio encima
    for s,h,lg in((3300,44,16),(SC,58,34),(3920,44,16)):
        for sg in(1,-1):
            y0=-30. if sg>0 else -8; caja(s,sg*20.4,y0,lg*.62,11.4,h-y0,HOR,grupo='fuera',sin='a',t=5); caja(s,sg*21,h,lg*.42,7,h*.22,HOR,grupo='fuera',sin='a',t=5); duro(s-lg*.31+1.4,sg*16.2,1.6);duro(s+lg*.31-1.4,sg*16.2,1.6)
            for k in range(3 if lg<20 else 5): 
                for d_ in(-1,1): caja(s+d_*(lg*.31+.05),sg*20.4,16+k*7,.2,5,1.6,V(.05,.05,.05),'luz','fuera',E=LAMB*(1.9 if (k+int(s))%3 else .05),sin='raid'+('f' if d_>0 else 't'),t=9)
        caja(s,0,17,lg,52,8.4,HOR,grupo='fuera',t=5); caja(s,0,25.4,lg*.8,60,5.2,HOS,grupo='fuera',t=5,sin='a'); 
        for l in np.arange(-22,23,5.5):
            for d_ in(-1,1): caja(s+d_*(lg/2+.05),l,19.4,.2,3.6,2.4,V(.05,.05,.05),'luz','fuera',E=LAMB*(1.7 if int(l*3+s)%4 else .1),sin='raid'+('f' if d_>0 else 't'),t=9)
        for d_ in(-1,1): caja(s+d_*lg*.3,0,16.9,.5,17,.12,V(.3,.3,.3),'luz','fuera',E=V(1,.9,.7)*5,sin='rifdt',t=9)
    # torres de toma en el embalse, con su pasarela
    for s in(3420,3800):
        c=W(s,-58,LAGO-14,True); torno(c,[(9,0),(9,42),(11.5,45),(11.5,52),(8.5,52),(8.5,58),(.1,58.6)],24,HOR,'hormigon',('fuera',trozo(s)),t=5,U2=(1,0)); torno(c,[(11.6,47),(11.6,50)],24,V(.05,.05,.05),'luz',('fuera',trozo(s)),t=9,E=LAMB*1.3); caja(s,-32,5.6,5,36,3.6,HOR,grupo='fuera',t=5)
        for l in(-24,-40): caja(s,l,LAGO-125-15,3,3,20+5.7,HOS,grupo='fuera',sin='ra',t=6)
    LIM.append((3110,4085,13.4,-13.4))
# ================================================================= la fábrica por fuera
def fabrica():
    s0,s1=4085.,4340.; w=64.
    for sg in(1,-1):
        tira('fuera','hormigon',s0-10,s1,sg*12.0,0,sg*w,.0,HOS,6,6,(0,1),uv0=12)
        # muro bajo del patio y contrafuertes
        tira('fuera','hormigon',s0,s1,sg*w,0,sg*w,13,HOR,6,5,(-sg,0)); tira('fuera','hormigon',s0,s1,sg*w,13,sg*(w+2),13,HOR,6,5,(0,1)); tira('fuera','hormigon',s0,s1,sg*(w+2),13,sg*(w+2),-90,HOR,6,12,(sg,0))
        for s in np.arange(s0+10,s1-10,20.): caja(s,sg*(w-1.2),0,2.4,2.4,15.5,HOR,grupo='fuera',sin='a',t=5)
        # testero hacia la presa
        _,t,_,_=fr(s0); quad(('fuera',trozo(s0-1)),'hormigon',W(s0,sg*30,-90),W(s0,sg*(w+2),-90),W(s0,sg*(w+2),13),W(s0,sg*30,13),HOR,V(-t[0],0,-t[1]),6); quad(('fuera',trozo(s0-1)),'hormigon',W(s0,sg*15,-90),W(s0,sg*30,-90),W(s0,sg*30,7),W(s0,sg*15,7),HOR,V(-t[0],0,-t[1]),6); quad(('fuera',trozo(s0+1)),'hormigon',W(s0+2,sg*15,0),W(s0+2,sg*(w+2),0),W(s0+2,sg*(w+2),13),W(s0+2,sg*15,13),HOR,V(t[0],0,t[1]),6)
        caja(s0+1,sg*17.5,0,6,5,17,HOR,grupo='fuera',sin='a',t=5); duro(s0+1,sg*16.4,2.4); caja(s0-2.1,sg*17.5,9,.2,1.6,5,V(.2,.2,.2),'luz','fuera',E=LROJ*3,sin='raidt',t=9)
        # tubería enorme por encima del muro
        tubo([W(q,sg*(w-8),19+2*math.sin(q*.05)) for q in np.arange(s0+14,s1+2,12.)],2.3,11,OXI,'metal',('fuera',trozo(s1-90)),U2=(1,0)); [caja(s,sg*(w-8),0,1.6,2,18,HOS,grupo='fuera',sin='a',t=5) for s in np.arange(s0+30,s1,40.)]
        for s in np.arange(s0+40,s1-20,45.): caja(s,sg*33,0,4,4,3.2,HOR,grupo='fuera',sin='a'); caja(s,sg*33,3.2,1.6,1.6,11,HOR,grupo='fuera',sin='a'); caja(s,sg*31.6,13.4,1.4,5,1,HOR,grupo='fuera'); caja(s,sg*30.4,13.3,.8,1.6,.12,V(.3,.3,.3),'luz','fuera',E=LAMB*9,sin='rifdt'); duro(s,sg*33,2.5)
    # fachada: hueco de 34 × 27, aletas, voladizo y ventanas encendidas
    _,t,iz,_=fr(s1); n=V(-t[0],0,-t[1]); gr=('fuera',trozo(s1-1)); H=66.; q=lambda a,b,ya,yb,s=s1,A=HOR,m='hormigon',E=None: quad(gr,m,W(s,a,ya),W(s,b,ya),W(s,b,yb),W(s,a,yb),A,n,5,E=E,uv=(a,ya))
    q(17,100,0,H);q(-100,-17,0,H);q(-17,17,27,H)
    for sg in(1,-1):
        for l in np.arange(23,98,7.5): caja(s1-1.6,sg*l,0,3.2,2.2,H-(7 if l<60 else 0),HOR,grupo='fuera',sin='at',t=5)
        for l in np.arange(26.7,96,7.5):
            for y in np.arange(12,56,7.): (int(l*3+y*5+sg)%3!=0) and caja(s1-.1,sg*l,y,.2,3.4,4.2,V(.03,.03,.03),'luz','fuera',E=LAMB*[.03,1.7,.9][int(l*7+y*3)%3],sin='raidt',t=9)
        caja(s1-6,sg*20.4,0,12,5.6,34,HOR,grupo='fuera',sin='at',t=5); duro(s1-9,sg*19.6,2.6); duro(s1-5,sg*19.6,2.6)
        # torres de los lados y chimeneas
        caja(s1+16,sg*76,0,34,30,112,HOR,grupo='fuera',sin='a',t=8); caja(s1+16,sg*76,112,24,20,14,HOS,grupo='fuera',sin='a',t=8); 
        for y in np.arange(72,108,9.): caja(s1-1.2,sg*76,y,.3,22,3.2,V(.05,.05,.05),'luz','fuera',E=LAMB*1.1 if int(y)%2 else LROJ*1.2,sin='raidt',t=12)
        for k,(ds,l,h) in enumerate(((95,56,176),(170,64,205))): c=W(s1+ds,sg*l,0); torno(c,[(10.5,0),(9,14),(7.6,60),(6.4,h-6),(7.1,h-6),(7.1,h),(5.6,h),(5.2,h-9)],22,HOR,'hormigon',('fuera',trozo(s1+ds)),t=14,U2=(1,0),al=lambda AN,Y,h=h:HOR*(1-ss(h-46,h-4,Y)[...,None]*.72)); [torno(c,[(r_+.25,y),(r_+.25,y+1)],22,OXI,'metal',('fuera',trozo(s1+ds)),t=9,U2=(1,0)) for y,r_ in((40,8.3),(90,7.2),(h-24,6.6))]; [caja(s1+ds-6.6*math.cos(a_),sg*l+6.8*math.sin(a_),h-20,.8,.8,1.1,V(.3,.3,.3),'luz','fuera',E=LROJ*12,t=9) for a_ in(-1,.4,2,3.6)]
        for a_ in np.arange(s1,4738,40.): tira('fuera','hormigon',a_,min(a_+40,4738),sg*43,-10,sg*43,54,HOR,12,9,(sg,0)); tira('fuera','hormigon',a_,min(a_+40,4738),0,54,sg*43,54,HOS,12,14,(0,1)); caja(a_+20,sg*44,-6,3,2.6,66,HOR,grupo='fuera',sin='a',t=9)
        for a_ in np.arange(4740,5040,40.): tira('fuera','hormigon',a_,min(a_+40,5040),sg*58,-12,sg*58,74,HOR,14,12,(sg,0))
        # cinta transportadora que sube hasta la torre
        P=[W(s1-150+q_*166,sg*(w+22-q_*18),4+q_*78) for q_ in np.linspace(0,1,9)]; tubo(P,3.1,4,OXI*.9,'metal',gr,U2=(1,0)); [caja(s1-150+q_*166,sg*(w+22-q_*18),-30,2.4,2.4,31+q_*76,HOS,grupo='fuera',sin='ra',t=9) for q_ in(.22,.48,.74)]
    caja(s1-7,0,27,14,46,9,HOR,grupo='fuera',sin='t',t=5); caja(s1-9,0,36,18,54,5,HOS,grupo='fuera',sin='t',t=5); 
    for l in np.arange(-19,20,4.2): caja(s1-14.1,l,29.4,.2,2.6,3.6,V(.05,.05,.05),'luz','fuera',E=LROJ*2.1,sin='raidt',t=9)
    for l in(-9,9): caja(s1-7,l,26.9,8,3,.12,V(.3,.3,.3),'luz','fuera',E=V(1,.8,.5)*6,sin='rifdt',t=9)
    caja(s1+8,0,41,16,60,34,HOR,grupo='fuera',sin='at',t=6); 
    for k in range(7): caja(s1-.2,-24+k*8,46,.3,4.4,22,V(.03,.03,.03),'luz','fuera',E=LAMB*(.55 if k%2 else 1.2),sin='raidt',t=9)
    # el rótulo va en el juego (Label3D)
    LIM.append((4085,4092,14.2,-14.2)); LIM.append((4092,4326,29.5,-29.5)); LIM.append((4326,4342,16.6,-16.6))
if __name__=='__main__':
    r,b=(int(sys.argv[1]),int(sys.argv[2])) if len(sys.argv)>2 else (128,3)
    piso(0,1000,0); piso(1000,3020,1); 
    for f in(franja,lejos,embalse,bosque,playa,presa,fabrica): n=sum(len(q[2]) for q in AL.b); f(); print(f.__name__,sum(len(q[2]) for q in AL.b)-n)
    print('total',sum(len(q[2]) for q in AL.b),'triángulos',sum(len(q[6]) for q in AL.b)); el,az=.72,.9; sol=V(math.sin(az)*math.cos(el),math.sin(el),math.cos(az)*math.cos(el))
    # los árboles de lejos tapan luz, pero van aparte
    for x,y,z,e,h,g,k,s,l in LEJ:
        if abs(l)<100: torno(V(x,y,z),[(5*e,0),(4*e,95*h)],6,CORT,'corteza',('fuera',0),t=999,cap=2); torno(V(x,y+66*h,z),[(.1,0),(12*e,8),(11*e,24),(.1,34)],7,VER[1],'copa',('fuera',0),t=999,cap=2)
    t=time.time(); L=cocina.cuece(AL.b,'fuera',(V(.36,.55,.95)*.92,V(.62,.74,.92)*.86,V(.10,.12,.10)),(sol,V(1.0,.88,.68)*3.1,.012),r,b); print('cocido',time.time()-t)
    pickle.dump(dict(bl=AL.b,luz=L,lim=LIM,duros=DUROS,lej=LEJ),open('/tmp/abismo/fuera_crudo.pkl','wb'),4)
