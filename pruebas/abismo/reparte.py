#!/usr/bin/env python3
"""Lo que se repite: palmeras y sombrillas de la isla en la playa, y piezas propias (gigantes de lejos, helechos, matas) en el bosque."""
import pickle,sys,json,struct
from terreno import *
sys.path.insert(0,'/home/claude/cardakar/pruebas/costa')
R=np.random.default_rng(11); d=pickle.load(open('/tmp/abismo/fuera_crudo.pkl','rb')); info=json.load(open('/tmp/costa/piezas_info.json')); SI={}; SOM=[]; DUROS=list(d['duros']); SAL_=SAL
def pon(tab,nom,s,l,giro=0.,e=1.,tin=(1,1,1),dy=0.,duro=0.,ey=1.,col=(1,1,1),pos=None,som=None,az=None):
    q=np.array([*W(s,l)]) if pos is None else np.asarray(pos,float)
    if pos is None: q[1]=float(perfil(s,l))+dy
    t=fr(s)[1]; yaw=math.atan2(t[0],t[1])+giro if az is None else az; SI.setdefault((tab,int(s//TR),nom),[]).append((q[0],q[1],q[2],yaw,e,ey,*col,*tin,R.random()))
    if duro: DUROS.append((q[0],q[2],duro))
    if som: SOM.append((som,q[0],q[1],q[2],yaw,e,int(s//TR)))
COL=[(.93,.16,.12),(.98,.72,.08),(.06,.46,.80),(.05,.62,.56),(.95,.36,.10),(.90,.18,.46),(.40,.24,.70),(.98,.95,.90)]; col=lambda:COL[R.integers(8)]
libre=lambda s:abs(s-(SAL+36))>7
# ------------------------------------------------ playa (piezas de la isla)
def palm(s,l,e=None): k=int(s//TR)%3; pon('costa',f'palma{k}',s,l,R.uniform(0,6.28),e or R.uniform(.95,1.22),duro=.42,som=f'palma{k}')
s=6.; i=0
while s<965:
    if libre(s):
        palm(s,17.8); palm(s+7,-15.6)
        if i%2==0: pon('costa','farola',s+9,13.7,math.pi/2,duro=.3); pon('costa','farola',s+9,-13.5,math.pi/2,duro=.3)
        if i%3==1: pon('costa','banco',s+9,19.6,math.pi/2)
        if i%4==2: pon('costa','macetero',s+12,15,0,duro=.95)
    s+=18; i+=1
for s in np.arange(10,900,7.5):          # sombrillas, toallas y gente en la arena
    p=W(s,0); an=float(tierra(p[0],p[2])); 
    for l in np.arange(26,min(an-6,58),7.5):
        if R.random()<.50:
            a,b=s+R.uniform(-2.4,2.4),l+R.uniform(-1.6,1.6); c=col(); g=math.pi/2+R.uniform(-.25,.25); pon('costa','sombrilla',a,b,R.uniform(0,6),1.05,c,som='sombrilla'); 
            for q in(-1.1,1.1): pon('costa','tumbona' if R.random()<.55 else 'toalla',a+q,b+.6,g,1.,c)
            R.random()<.5 and pon('costa','gente',a+R.uniform(1.8,3),b+R.uniform(-2,3),R.uniform(0,6.28),1.,col())
        elif R.random()<.35: pon('costa','gente',s+R.uniform(-3,3),l,R.uniform(0,6.28),1.,col())
for s in(150,470,810): p=W(s,0); pon('costa','socorrista',s,float(tierra(p[0],p[2]))-15,math.pi/2,duro=1.6)
for s in(90,420,640,880): pon('costa','chiringuito',s,29,-math.pi/2,duro=4.6); pon('costa','tablas',s+13,28,math.pi/2,1.1)
for s in np.arange(30,960,46): 
    for _ in range(2): l=R.uniform(90,420); q=W(s,l); tierra(q[0],q[2])<-18 and pon('costa',f'velero{R.integers(2)}' if l>150 else 'barca',s,l,R.uniform(0,6.28),R.uniform(.9,1.6),pos=(q[0],0,q[2]),tin=col())
for s in np.arange(5,1000,4.2):          # duna del lado de tierra: matas, palmeras y rocas
    l=-R.uniform(19,30); k=int(s//TR); pon('costa',f'mata{[0,1,4][k%3]}',s,l,R.uniform(0,6.28),R.uniform(.9,1.9))
    if R.random()<.36: palm(s,-R.uniform(29,64),R.uniform(1.1,1.7))
    if R.random()<.22: pon('costa',f'roca{[0,2,4][k%3]}',s,-R.uniform(26.5,31),R.uniform(0,6.28),R.uniform(1.1,2.6))
    if R.random()<.5: pon('costa',f'arbol{k%3}',s,-R.uniform(55,108),R.uniform(0,6.28),R.uniform(1.2,2.2))
for s in np.arange(60,980,90): q=W(s,R.uniform(40,90),R.uniform(12,26)); pon('costa','gaviota',s,0,R.uniform(0,6.28),1.4,pos=q)
# ------------------------------------------------ bosque: luz del suelo en cada sitio, para que lo repetido case con lo cocido
import revela as RV
from scipy.spatial import cKDTree
P=[];C_=[]
for b,(l,s) in zip(RV.bl,RV.L2):
    if b[0][0]=='fuera' and b[1]=='tierra': P.append(b[2]);C_.append(l+s)
P=np.concatenate(P);C_=np.concatenate(C_); ku=cKDTree(P[:,[0,2]])
def luz(x,z,n=3): dd,j=ku.query([x,z],k=n); return C_[j].mean(0)
med=np.median(C_[(P[:,1]>20)&(P[:,1]<112)],0); print('luz media del bosque',med)
for x,y,z,e,h,g,k,s,l in d['lej']: 
    f=np.clip((1.0 if s>1090 else 1.35)*R.uniform(.8,1.15),.5,1.6); pon('propias',f'gigante{k}',min(s,4300),l,0,e,pos=(x,y,z),ey=h/e,col=(f**.5,)*3,az=g)
PIE=[]
for b in d['bl']:
    if b[1]=='corteza' and b[0][0]=='fuera': q=b[2]; q=q[(q[:,1]-np.interp(sl(q[:,0],q[:,2])[1],SS,YR))<4]; len(q) and PIE.append(q[:,[0,2]])
kp=cKDTree(np.concatenate(PIE)); np_=0
for s in np.arange(1010,3030,1.55):
    for sg in(1,-1):
        for _ in range(2):
            l=sg*(15.2+R.random()**.8*24); a=s+R.uniform(-.8,.8); q=W(a,l)
            if 1905<a<1985 or 2380<a<2486 or kp.query([q[0],q[2]])[0]<1.2 or R.random()<.35: continue
            c=np.sqrt(np.clip(luz(q[0],q[2])/.55,.02,2.2)); m=['helecho0','helecho1','mata0'][R.choice(3,p=[.42,.33,.25])]; e=R.uniform(.7,1.5)*(1.5 if abs(l)>27 else 1.); pon('propias',m,a,l,R.uniform(0,6.28),e,col=tuple(c),dy=-.05); np_+=1
print('helechos y matas',np_,'gigantes',len(d['lej']))
# ------------------------------------------------ hélices y volantes de la nave de máquinas
for nom,s,l,y,gi_,e,lu in pickle.load(open('/tmp/abismo/dentro.pkl','rb')).get('giran',[]): q=W(s,l,y); pon('propias',nom,s,l,gi_,e,pos=q,col=((lu*3.4)**.5,(lu*2.9)**.5,(lu*2.5)**.5) if nom=='helice' else (1.25,1.2,1.1))
# ------------------------------------------------ piezas propias
PIEZ=[]; K=2.
def guarda(nom,sup,ve,lej=None): PIEZ.append((nom,sup,ve))
def junta(q): o=0;I=[];
def sup_(mat,L):
    o=0;Z=[[],[],[],[],[],[]]
    for P,N_,c,U,U2,I in L: Z[0].append(P);Z[1].append(N_);Z[2].append(np.sqrt(np.clip(c/K,0,1)));Z[3].append(U);Z[4].append(U2);Z[5].append(I+o);o+=len(P)
    return (mat,*[np.concatenate(z) for z in Z])
CORT=C(158,98,68);MUSG=C(96,122,48)
def reja(P,h,c,U,U2):
    n,m=P.shape[:2]; d1=np.gradient(P,axis=0);d2=np.gradient(P,axis=1);N_=np.cross(d1,d2);N_/=np.maximum(np.linalg.norm(N_,axis=-1),1e-9)[...,None];N_*=np.where((N_*h).sum(-1)<0,-1,1)[...,None]; i=np.arange(n-1)[:,None]*m+np.arange(m-1); I=np.stack([i,i+1,i+m+1,i,i+m+1,i+m],-1).reshape(-1,3); P=P.reshape(-1,3);N_=N_.reshape(-1,3); t=P[I];fn=np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0]);mal=(fn*N_[I].mean(1)).sum(1)>0;I[mal]=I[mal][:,[0,2,1]]
    return P,N_,np.broadcast_to(c,(n,m,3)).reshape(-1,3),U.reshape(-1,2),np.broadcast_to(np.array(U2,float),(n*m,2)),I
for k in range(3):
    q=np.random.default_rng(k); ys=np.array([0,4,11,28,60,100.]); an=np.linspace(0,math.tau,9); AN,Y=np.meshgrid(an,ys); r=5.4*(1+.10*np.sin(3*AN+k)+.6*np.exp(-Y/5)-.3*Y/100); P=np.stack([r*np.sin(AN),Y,r*np.cos(AN)],-1); h=np.stack([np.sin(AN),0*AN,np.cos(AN)],-1); lz=(.05+.10*ss(8,70,Y))[...,None]*V(1,1.05,.85)*1.9+(ss(.3,1,np.cos(AN-.9))*.14)[...,None]*V(1.3,1.0,.6); T=[reja(P,h,CORT*lz,np.stack([AN*5,Y],-1),(0,0))]; B=[]
    for i in range(5):
        a,b=np.meshgrid(np.linspace(0,math.tau,8),np.linspace(-1.35,1.4,5),indexing='ij'); dd=np.stack([np.sin(a)*np.cos(b),np.sin(b),np.cos(a)*np.cos(b)],-1); g=q.uniform(0,99); kk=.62+.85*fbm(dd[...,0]*3+dd[...,1]*2+g,dd[...,2]*3+g,1.6,3,2);kk[-1]=kk[0]; rx=q.uniform(10,17)*(1.05-.08*i); th=q.uniform(0,6.28); P=dd*np.array([rx,rx*.5,rx])*kk[...,None]+V(math.sin(th)*q.uniform(3,11),58+i*11+q.uniform(-4,4),math.cos(th)*q.uniform(3,11)); vv=[C(104,136,60),C(84,122,60),C(130,152,66),C(72,108,66)][q.integers(4)]; lz=(.07+.50*ss(-.5,1,dd[...,1])*(.35+.65*i/4))[...,None]*V(1.0,1.0,.75)*1.15; B.append(reja(P,dd,vv*lz,np.stack([a*rx,b*rx],-1),(0,0)))
    guarda(f'gigante{k}',[sup_('corteza',T),sup_('copa',B)],470 if False else 520)
for k in range(2):          # helechos: frondes en arco
    q=np.random.default_rng(40+k); L=[]; nf=9+k*2
    for i in range(nf):
        a=i*math.tau/nf+q.uniform(-.2,.2); lg=q.uniform(1.5,2.2); al=q.uniform(1.0,1.6)*(1 if k==0 else .7); u=np.array([0,.3,.62,1.]); x=lg*u; y=al*np.sin(u*2.3)*1.05; w=np.array([.10,.34,.27,.02])*1.15; o=V(math.sin(a),0,math.cos(a));z=V(math.cos(a),0,-math.sin(a)); P=np.stack([np.stack([o*x_+V(0,y_-w_*.35*abs(e_),0)+z*w_*e_ for e_ in(-1,0,1)]) for x_,y_,w_ in zip(x,y,w)]); c=(C(96,140,60)*(.35+.9*u[:,None]))[:,None]*np.array([.8,1.15,.8])[None,:,None]*.55; L.append(reja(P,V(0,1,0)+o*.2,c,np.stack([np.stack([u*lg]*3,1),np.ones((4,1))*np.array([-1,0,1.])],-1),(0,0)))
    guarda(f'helecho{k}',[sup_('mata',L)],105)
L=[]
for i in range(3): q=np.random.default_rng(60+i); a,b=np.meshgrid(np.linspace(0,math.tau,7),np.linspace(-.5,1.45,4),indexing='ij'); dd=np.stack([np.sin(a)*np.cos(b),np.sin(b),np.cos(a)*np.cos(b)],-1); rx=q.uniform(.6,1.0); P=dd*np.array([rx,rx*.8,rx])*(.85+.3*ruido(a*3,b*3,1,i)[...,None])+V(math.sin(i*2.1)*.7,rx*.3,math.cos(i*2.1)*.7); P[-1]=P[0]; L.append(reja(P,dd,C(88,124,58)*(.25+.75*ss(-.4,1,dd[...,1])[...,None])*.6,np.stack([a,b],-1),(0,0)))
guarda('mata0',[sup_('mata',L)],105)
# hélice y volante (giran en el juego; U2.y = velocidad). Eje = X
def caj(x0,x1,y0,y1,z0,z1,c,ve,f=None):
    L=[]
    for h in([1,0,0],[-1,0,0],[0,1,0],[0,-1,0],[0,0,1],[0,0,-1]):
        i=[abs(k) for k in h].index(1); o=[k for k in range(3) if k!=i]; B0=[(x0,x1),(y0,y1),(z0,z1)]; P=np.zeros((2,2,3)); P[...,i]=B0[i][1 if h[i]>0 else 0]; P[:,:,o[0]]=np.array(B0[o[0]])[:,None]; P[:,:,o[1]]=np.array(B0[o[1]])[None]; q=reja(P,np.array(h,float),c,np.stack([P[...,o[0]],P[...,o[1]]],-1),(1,ve)); L.append(q if f is None else (f(q[0]),f(q[1]),*q[2:]))
    return L
ACE=C(70,74,80); L=[]; RT=8.75
for k in range(9):
    a=k*math.tau/9; rr=np.linspace(1.5,RT,6); w=np.linspace(-1,1,4); P=[]
    for r_ in rr: u_=(r_-1.5)/(RT-1.5); an=a+w*np.arcsin(np.clip((.62+.95*u_)/r_,0,.5))+.16*u_*u_; P.append(np.stack([w*(1.0-.45*u_)+.05*w*w,r_*np.cos(an),r_*np.sin(an)],-1))
    P=np.array(P); L.append(reja(P,V(1,0,0),ACE*(.50+.35*np.linspace(0,1,6))[:,None,None]*(1+.45*w)[None,:,None],np.stack([np.ones((6,1))*w*1.2,rr[:,None]*np.ones(4)],-1),(1,1)))
an=np.linspace(0,math.tau,17)
for (x0,r0),(x1,r1) in(((-1.5,.02),(-1.3,1.2)),((-1.3,1.2),(-.8,1.75)),((-.8,1.75),(.8,1.75)),((.8,1.75),(1.3,1.2)),((1.3,1.2),(1.5,.02))): P=np.stack([np.array([x0,x1])[:,None]*np.ones(17),np.array([r0,r1])[:,None]*np.cos(an),np.array([r0,r1])[:,None]*np.sin(an)],-1); L.append(reja(P,P*np.array([.4,1,1]),ACE*1.2,np.stack([an*1.7*np.ones((2,1)),np.array([[0.],[1.]])*np.ones(17)],-1),(1,1)))
guarda('helice',[sup_('gira',L)],560)
L=[]; ROV=C(176,46,30)
for r0,r1,x0,x1,A in((3.3,3.95,-.42,.42,ROV),(.01,.95,-.7,.7,C(120,124,128))):
    for (xa,ra),(xb,rb) in(((x0,r0),(x0,r1)),((x0,r1),(x1,r1)),((x1,r1),(x1,r0)),((x1,r0),(x0,r0))):
        if ra==rb==.01: continue
        P=np.stack([np.array([xa,xb])[:,None]*np.ones(29),np.array([ra,rb])[:,None]*np.cos(np.linspace(0,math.tau,29)),np.array([ra,rb])[:,None]*np.sin(np.linspace(0,math.tau,29))],-1); h=np.zeros(P.shape); 
        if ra==rb: h[...,1:]=P[...,1:]*(1 if ra==r1 else -1)
        else: h[...,0]=np.sign(xa)
        L.append(reja(P,h,A*(1. if ra!=rb else .8),np.stack([np.linspace(0,24,29)*np.ones((2,1)),np.array([[0.],[.8]])*np.ones(29)],-1),(1,2.2)))
for k in range(6): a=k*math.tau/6; f=lambda q,a=a:np.stack([q[:,0],q[:,1]*math.cos(a)-q[:,2]*math.sin(a),q[:,1]*math.sin(a)+q[:,2]*math.cos(a)],1); L+=caj(-.16,.16,.8,3.4,-.22,.22,ROV*.9,2.2,f)
guarda('volante',[sup_('gira',L)],420)
cab=[];pos=0;f=open('/tmp/abismo/piezas.bin','wb'); idp={}
for i,(nom,sup,ve) in enumerate(PIEZ):
    idp[nom]=(i,ve,max(float(s[1][:,1].max()) for s in sup),max(float(np.hypot(s[1][:,0],s[1][:,2]).max()) for s in sup))
    for (mat,P_,N_,c,U,U2,I) in sup:
        cab.append(dict(grupo='pieza',k=i,mat=f'{mat}|0|0|{ve}',nv=len(P_),ni=I.size,pos=pos))
        for a in(P_,N_,U,U2,np.concatenate([c,np.zeros((len(c),1))],1)): b=a.astype(np.float32).tobytes();f.write(b);pos+=len(b)
        b=I.astype(np.int32).tobytes();f.write(b);pos+=len(b)
f.close(); json.dump(cab,open('/tmp/abismo/piezas.json','w'))
# ------------------------------------------------ tabla de sitios
import piezas as Pz
tab=[];buf=[];pos=0
for (t,k,n),L in sorted(SI.items()):
    A=np.array(L); m=len(A); o=np.zeros((m,20),np.float32); c,s_=np.cos(A[:,3]),np.sin(A[:,3]); ex=A[:,4];ey=A[:,4]*A[:,5]; ce=np.r_[A[:,0].mean(),A[:,2].mean()].round(); o[:,0]=c*ex;o[:,2]=s_*ex;o[:,3]=A[:,0]-ce[0];o[:,5]=ey;o[:,7]=A[:,1];o[:,8]=-s_*ex;o[:,10]=c*ex;o[:,11]=A[:,2]-ce[1];o[:,12:15]=A[:,6:9];o[:,15]=1;o[:,16:20]=A[:,9:13]
    if t=='costa': p=Pz.PZ[n][0]; al=max(v[:,1].max() for v in p.v); ra=max(np.hypot(v[:,0],v[:,2]).max() for v in p.v); i0,ve=info[n]; i1,v1=info.get(n+'_l',(-1,0))
    else: i0,ve,al,ra=idp[n]; i1,v1=-1,0
    al*=ey.max();ra*=ex.max(); ab=[o[:,3].min()-ra,A[:,1].min()-6,o[:,11].min()-ra,np.ptp(o[:,3])+2*ra,np.ptp(A[:,1])+al+12,np.ptp(o[:,11])+2*ra]
    tab.append([i0,i1,m,pos,ve,v1,ce[0],ce[1],*[round(float(q),2) for q in ab],0 if t=='costa' else 1]); buf.append(o.tobytes()); pos+=m*20
json.dump(tab,open('/tmp/abismo/sitios.json','w')); open('/tmp/abismo/sitios.bin','wb').write(b''.join(buf)); print('sitios',len(tab),pos//20)
np.save('/tmp/abismo/duros_f.npy',np.array(DUROS,np.float32))
# ------------------------------------------------ sombras de palmeras y sombrillas en el suelo (mismo dibujo que en la isla)
EL=math.radians(44); AZ=0.9; DX,DZ=-math.sin(AZ)/math.tan(EL),-math.cos(AZ)/math.tan(EL); dirv=np.array([-math.sin(AZ),-math.cos(AZ)]); per=np.array([dirv[1],-dirv[0]]); tipos=['palma0','palma1','palma2','sombrilla']; caj={}
for k,t in enumerate(tipos): p=Pz.PZ[t][0]; v=np.vstack(p.v); q=np.stack([v[:,0]+v[:,1]*DX,v[:,2]+v[:,1]*DZ],1); a=q@dirv;b=q@per; caj[t]=(a.min()-.2,a.max()+.2,b.min()-.2,b.max()+.2,k)
G={}; cab=[];pos=0;f=open('/tmp/abismo/sombras.bin','wb')
for t,x,y,z,yaw,e,k in SOM: G.setdefault(k,[]).append((t,x,y,z,e))
for k,L in sorted(G.items()):
    P=[];u=[];ix=[]
    for t,x,y,z,e in L:
        a0,a1,b0,b1,c=caj[t]; b_=len(P)
        for i in range(6):
            for j in range(2): a=(a0+(a1-a0)*i/5)*e;b=(b0+(b1-b0)*j)*e;g=np.array([x,z])+dirv*a+per*b;P.append(g);u.append([((c%4)+.012+.976*j)/4,((c//4)+.012+.976*i/5)/2])
        for i in range(5): A=b_+i*2; ix+=[A,A+1,A+2,A+1,A+3,A+2]
    P=np.array(P); dd,ss_,ll=sl(P[:,0],P[:,1]); h=np.where(np.abs(ll)<12.4,np.interp(ss_,SS,YR),perfil(ss_,np.clip(ll,-109,109))); v=np.stack([P[:,0],np.maximum(h,.02)+.08,P[:,1]],1); ix=np.array(ix).reshape(-1,3); fn=np.cross(v[ix[:,1]]-v[ix[:,0]],v[ix[:,2]]-v[ix[:,0]]); ix[fn[:,1]>0]=ix[fn[:,1]>0][:,[0,2,1]]; o=np.r_[v.mean(0)[0],0,v.mean(0)[2]].round(); n=len(v)
    cab.append(dict(grupo='sombra',k=k,mat=f'sombra|{o[0]:.0f}|{o[2]:.0f}|330',nv=n,ni=ix.size,pos=pos))
    for a in(v-o,np.tile([[0,1.,0]],(n,1)),np.array(u),np.zeros((n,2)),np.ones((n,4))): b=a.astype(np.float32).tobytes();f.write(b);pos+=len(b)
    b=ix.astype(np.int32).tobytes();f.write(b);pos+=len(b)
f.close(); json.dump(cab,open('/tmp/abismo/sombras.json','w')); print('sombras',len(SOM))
