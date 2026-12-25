#!/usr/bin/env python3
"""La isla de la gran ola: puerto, pueblo apilado en la ladera, catedral en ruinas, viaducto, páramo, castillo, naufragio y faro, con siete
desvíos (altos y bajos) que se separan y se juntan. Alturas, paredes, luz, mallas y lo que se puede caer → /tmp/marea/plano.{json,bin}
+ texturas/ma_luz.png y ma_masc.png; luego importa.gd. Las figuras salen de piezas.py y las texturas de texturas.py"""
import numpy as np, json, math, os, cv2
from scipy.interpolate import CubicSpline, PchipInterpolator
from scipy.ndimage import distance_transform_edt, gaussian_filter, map_coordinates
from scipy.spatial import cKDTree
F=np.float32; TAU=math.tau; rg=np.random.default_rng(5); os.makedirs('/tmp/marea',exist_ok=True); RAIZ=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../')
X0,X1,Z0,Z1,CE=-440,440,-420,2880,2; NX,NZ=(X1-X0)//CE+1,(Z1-Z0)//CE+1
gx=X0+np.arange(NX)*CE; gz=Z0+np.arange(NZ)*CE; GZ,GX=np.meshgrid(gz,gx,indexing='ij')          # [z,x]
ss=lambda a,b,x:(lambda u:u*u*(3-2*u))(np.clip((np.asarray(x,float)-a)/(b-a),0,1)); c2=lambda a,b:float(a[0]*b[1]-a[1]*b[0])
def rejilla(nx,ny): a=(np.arange(nx-1)[:,None]*ny+np.arange(ny-1)[None]).ravel(); return np.concatenate([np.stack([a,a+1,a+ny],1),np.stack([a+1,a+ny+1,a+ny],1)])
class Camino:
    def __init__(s,pts,an=6.):
        P=np.array(pts,float); t=np.r_[0,np.cumsum(np.hypot(*np.diff(P[:,:2],axis=0).T)**.5)]; u=np.linspace(0,t[-1],40000); s.q=CubicSpline(t,P[:,:2])(u); s.L=np.r_[0,np.cumsum(np.hypot(*np.diff(s.q,axis=0).T))]; s.k=np.interp(t,u,s.L); s.fy=PchipInterpolator(s.k,P[:,2]); s.fin=s.L[-1]; s.cero=0.; s.an=an
    def en(s,a): a=np.asarray(a,float)+s.cero; return np.stack([np.interp(a,s.L,s.q[:,0]),np.interp(a,s.L,s.q[:,1])],-1)
    def tg(s,a): a=np.clip(np.asarray(a,float),.7-s.cero,s.fin-s.cero-.7); d=s.en(np.asarray(a)+.6)-s.en(np.asarray(a)-.6); return d/np.linalg.norm(d,axis=-1,keepdims=True)
    def sl(s,a,l): d=s.tg(a); return s.en(a)+np.stack([d[...,1],-d[...,0]],-1)*np.asarray(l)[...,None]
    def y(s,a): return s.fy(np.clip(np.asarray(a,float)+s.cero,0,s.fin))
    def sd(s,x,z): return float(s.L[np.argmin((s.q[:,0]-x)**2+(s.q[:,1]-z)**2)])-s.cero
    def rejilla(s,a,b,gxz=None):
        G_=(GX,GZ) if gxz is None else gxz; sm=np.arange(a,b+.1,2.); d,i=cKDTree(s.en(sm)).query(np.stack([G_[0].ravel(),G_[1].ravel()],1)); return d.reshape(G_[0].shape),sm[i].reshape(G_[0].shape)
    def yaw(s,a): return float(math.atan2(*s.tg(a)))
# ================================================================ caminos: el principal y los siete desvíos (x, z, altura)
M=Camino([(0,-400,3.2),(0,-250,3.2),(0,-100,3.2),(0,0,3.2),(0,60,3.2),(0,100,3.4),(-1.5,112,3.6),(-8,125,4.),(-19,138,4.6),(-27,156,5.6),(-34,200,7.6),(-33,250,9.4),(-28,290,11),(-28,307,11),(-34,320,10.5),(-40,335,9.8),(-43,353,9.4),(-37,390,10.4),(-12,432,13),(22,482,16),(50,545,17.6),(60,590,18),(60,620,18.4),(60,640,19.4),(60,652,20.6),(60,700,33),(59,752,46),(57,785,46.5),(50,815,46.5),(36,843,46.5),(34,868,46.5),(34,900,46.5),(34,955,46),(42,990,43.5),(56,1022,38),(72,1056,32),(88,1092,29.4),(90,1106,29.2),(86,1160,31),(58,1240,35),(20,1320,38),(0,1400,39),(-6,1465,39),(-6,1530,39),(-6,1600,39),(0,1660,38.5),(10,1730,37),(8,1790,36.5),(60,1850,35),(150,1900,33),(222,1960,31.5),(226,2030,33),(160,2085,37),(60,2130,41),(-20,2190,44),(-30,2250,47),(0,2330,52),(44,2400,57),(60,2465,59),(60,2530,59),(60,2595,59),(60,2640,59),(60,2676,59),(60,2720,59),(60,2790,59)],5.)
M.cero=M.sd(0,0); N1,N0,NA,N2,N4,N4a,N5,N6=(0,108,3.5),(0,58,3.2),(-28,305,11),(60,598,18),(*M.en(M.sd(89,1126)),float(M.y(M.sd(89,1126)))),(*M.en(M.sd(78,1068)),float(M.y(M.sd(78,1068)))),(8,1790,36.5),(-30,2250,47)
R7=[('L1',N0,[(-30,74,3.2),(-78,112,3.),(-128,168,3.),(-168,232,3.),(-196,290,3.),(-207,345,3.),(-196,396,3.4),(-168,448,6),(-120,500,11),(-62,548,15.5),(10,584,17.6)],N2,3.8),
 ('H1',N1,[(3.9,123,4.6),(5.7,138,6.8),(8.8,153,9.4),(22,176,13),(58,206,19),(112,250,26),(150,310,31.5),(158,372,34),(146,432,33),(122,490,28),(96,545,22),(80,580,18.6)],N2,2.6),
 ('H3',NA,[(-20,318,12.4),(-12.5,333,15),(-4,351,18.2),(14,386,23.5),(40,430,27),(60,480,26),(74,530,22.5),(72,570,18.8)],N2,3.),
 ('H2',N2,[(28,604,18.6),(-14,622,22),(-66,664,30),(-118,716,37),(-134,776,43),(-120,840,49),(-84,900,53),(-36,950,50),(10,980,45.5)],(42,990,43.5),3.2),
 ('L2',N2,[(88,603,16.6),(122,614,13.6),(176,664,10.6),(216,744,10),(214,826,12),(196,900,16),(168,966,21),(128,1018,26)],N4a,3.4),
 ('L4',N4,[(150,1152,22),(222,1206,12),(262,1290,4),(258,1400,2.8),(240,1500,2.8),(214,1590,4),(160,1660,14),(90,1725,27)],N5,5.2),
 ('H4',N4,[(34,1142,36),(-60,1168,48),(-150,1230,58),(-200,1320,63),(-216,1420,64),(-196,1520,60),(-150,1610,52),(-84,1700,43)],N5,5.),
 ('L5',N5,[(-54,1788,34),(-130,1840,22),(-210,1900,10),(-250,1980,3.6),(-246,2070,3.2),(-204,2154,12),(-124,2236,31)],N6,5.2),
 ('H5',N5,[(-8,1842,41.5),(-42,1896,52),(-72,1960,61),(-76,2060,63),(-82,2130,57),(-66,2196,49.5)],N6,5.),
 ('L6',N6,[(-56,2300,43),(-84,2390,20),(-54,2470,8),(-16,2540,4.6),(-28,2610,8),(-38,2680,22),(-6,2742,36),(56,2768,47),(110,2740,55),(118,2696,59),(98,2664,59)],(74,2648,59),4.6)]
DESV=[(n,Camino([a]+p+[b],w)) for n,a,p,b,w in R7]; D_=dict(DESV); AV=[(M.sd(*a[:2]),M.sd(*b[:2])) for n,a,p,b,w in R7]; TODOS=[M]+[c for _,c in DESV]
S_=lambda z:M.sd(60,z); META=S_(2648); S_FIN=M.fin-M.cero
ESC=(M.sd(60,653),M.sd(59,752)); NAVE=(M.sd(34,850),M.sd(34,952)); VIA=(M.sd(-5,1464),M.sd(-6,1598)); PTE=(M.sd(60,2472),M.sd(60,2606)); PLZ=np.array([60,602.]); CAT=np.array([56,802.])
print('meta',META,'escalera',ESC,'nave',NAVE,'viaducto',VIA,'puente',PTE,[(n,round(c.fin),round(b-a)) for (n,c),(a,b) in zip(DESV,AV)])
# ================================================================ la isla
def ruido(cel,s): g=np.random.default_rng(s).random((NZ*CE//cel+4,NX*CE//cel+4)); return map_coordinates(g,[(GZ-Z0)/cel+1,(GX-X0)/cel+1],order=3)
COSTA=np.array([(-20,30),(-70,60),(-106,98),(-148,158),(-188,226),(-216,290),(-224,322),(-226,350),(-218,405),(-214,470),(-226,560),(-222,760),(-214,940),(-262,1100),(-318,1300),(-314,1480),(-252,1640),(-190,1740),(-240,1830),(-292,1930),(-304,2060),(-262,2180),(-170,2290),(-140,2400),(-104,2492),(-60,2520),(30,2500),(96,2486),(140,2390),(160,2250),(250,2150),(300,2030),(290,1880),(205,1770),(262,1650),(304,1500),(312,1300),(282,1160),(238,1060),(262,930),(280,760),(262,650),(228,570),(256,430),(258,280),(196,170),(96,60),(20,30)],float)
def dentro_pol(p): im=np.zeros((NZ,NX),np.uint8); cv2.fillPoly(im,[np.round((np.asarray(p)-[X0,Z0])/CE).astype(np.int32)],1); return (distance_transform_edt(im)-distance_transform_edt(im==0))*CE
DCO=dentro_pol(COSTA)+(ruido(40,3)-.5)*22; FC=np.array([60,2684.]); rf=np.hypot(GX-FC[0],GZ-FC[1])
libres=[(M,-M.cero+0,VIA[0]),(M,VIA[1],PTE[0]),(M,PTE[1]+4,S_(2712))]+[(c,0,c.fin) for _,c in DESV]; ds=[]; num=0; den=0
for c,a,b in libres: d,sv=c.rejilla(a,b); y=c.y(sv); w=1/(np.maximum(d,0)+5.)**2.6; num=num+w*y; den=den+w; ds.append((d,y,c.an))
DM=np.min([d for d,_,_ in ds],0); IDW=num/den; far=ss(26,110,DM); B=IDW+far*(ruido(90,5)-.42)*26+ss(12,60,DM)*(ruido(34,6)-.5)*5
fa=rf<150; acan=ss(-6,10,DCO)          # el borde: cae a plomo si está alto; si está bajo, playa y muelles
MAR_=-7.; H=MAR_+(B-MAR_)*acan; H=np.where(DCO>10,B,H)
roc=59+(ruido(20,8)-.5)*4; dSE=((GX-FC[0])*.55-(GZ-FC[1])*.83)/np.maximum(rf,1); rx=ss(-.1,.75,dSE); q_=ss(128-56*rx+(ruido(30,9)-.5)*26*(1-.5*rx),40-19*rx,rf); peña=MAR_+(roc-MAR_)*q_**.8; H=np.where(fa,peña,H); H=np.where(rf<30-7*rx,59.+(ruido(9,14)-.4)*1.2*ss(12,30,rf),H)
for px_,pz_,al_,ra_,s_ in((-30,2806,150,125,15),(122,2752,146,74,16),(60,2826,128,100,17),(150,2790,112,60,18)): q8=np.hypot((GX-px_)/1.,(GZ-pz_)/.72)+(ruido(26,s_)-.5)*34+(ruido(11,s_+4)-.5)*12; H=np.maximum(H,MAR_+(al_-MAR_)*np.clip(1-q8/ra_,0,1)**.82*(1+.10*(ruido(16,s_+8)-.5)))
zg=np.abs(GZ-1531-.10*(GX+6)+(ruido(50,11)-.5)*20); gar=(1-ss(44,63,zg))*ss(-168,-128,GX+(ruido(40,12)-.5)*20)*(1-ss(196,232,GX)); H=H*(1-gar)+(2.2+ (1-ss(-130,-60,GX))*16)*gar
dm_=np.abs(GX)*1.; malec=(GZ<64)&(dm_<17.5); H=np.where(malec&(GZ<56),3.2,H); H=np.where((GZ<40)&(dm_>=17.5)&(DCO<4),MAR_,H)
pl=np.hypot(GX-PLZ[0],GZ-PLZ[1]); H=np.where(pl<28,H*ss(16,28,pl)+18*(1-ss(16,28,pl)),H); pl2=np.hypot(GX-CAT[0],GZ-CAT[1]); H=np.where((pl2<40)&(GZ>772),H*ss(26,40,pl2)+46.5*(1-ss(26,40,pl2)),H)
mu=(GZ>50)&(GZ<108)&(np.abs(GX)<90); H=np.where(mu,H*(1-(1-ss(24,52,np.hypot(GX,GZ-76))))+3.3*(1-ss(24,52,np.hypot(GX,GZ-76))),H)
for (d,y,an) in ds[::-1]: w=1-ss(an+1.,an+7.5,d); H=H*(1-w)+y*w          # los firmes, asentados; manda el principal
d_=np.abs(GX-34); H=np.where((GZ>846)&(GZ<956)&(d_<17),np.where(d_<13,46.5,H*ss(13,17,d_)+46.5*(1-ss(13,17,d_))),H)
q2=ss(3.5,0,np.maximum(np.maximum(-12.5-GX,GX-.4),np.maximum(127-GZ,GZ-142))); H=H*(1-q2)+q2*np.interp(GZ,[124,142],[4.1,4.7]); H=np.where((GX>-9)&(GX<9)&(GZ>108)&(GZ<118),H,H)
L1b=D_['L1']; dl,sl9=L1b.rejilla(0,L1b.fin); tl=L1b.tg(sl9); la9=((GX-L1b.en(sl9)[...,0])*tl[...,1]-(GZ-L1b.en(sl9)[...,1])*tl[...,0]); mz=ss(L1b.sd(-145,196),L1b.sd(-160,220),sl9)*(1-ss(L1b.sd(-207,338),L1b.sd(-206,356),sl9))*(la9<0)*ss(5.6,8.4,dl)*(1-ss(80,100,dl)); H=H*(1-mz)+(-3.0+6.4*(ruido(8,77)-.38)*(1-ss(14,34,dl)))*mz          # al otro lado del pretil, la mar
FA=np.array([112.,2612.]); q9=np.hypot(GX-FA[0],GZ-FA[1])+(ruido(12,78)-.5)*16; H=np.maximum(H,-7+17.5*(1-ss(15,38,q9)))          # la roca del faro
SUELO=H.astype(float); TIERRA=SUELO>-2
def sB(Q,p): p=np.asarray(p,float); r=map_coordinates(Q,[np.atleast_1d((p[...,1]-Z0)/CE),np.atleast_1d((p[...,0]-X0)/CE)],order=1,mode='nearest'); return r if p.ndim>1 else float(r[0])
g_=lambda p:float(sB(SUELO,np.asarray(p,float)))
# ================================================================ lo macizo, pintado a medio metro: SOL pared, TT altura de arriba, TG grueso de lo que hay encima del paso
E=2; w_,h_=(X1-X0)*E+1,(Z1-Z0)*E+1; SOL=np.zeros((h_,w_),np.uint8); TT=np.full((h_,w_),-999.,F); TG=np.zeros((h_,w_),np.uint8)
px=lambda p:np.round((np.asarray(p,float)-[X0,Z0])*E*16).astype(np.int32)
def macizo(pol,top,paso=0.):          # paso > 0: se puede pasar por debajo y tiene ese grueso
    p=np.asarray(pol,float); a=np.clip(np.floor((p.min(0)-[X0,Z0])*E).astype(int)-1,0,[w_-2,h_-2]); b=np.clip(np.ceil((p.max(0)-[X0,Z0])*E).astype(int)+2,1,[w_,h_]); m=np.zeros((b[1]-a[1],b[0]-a[0]),np.uint8); cv2.fillPoly(m,[px(p)-a*16],1,cv2.LINE_8,4); m=m>0; k=(slice(a[1],b[1]),slice(a[0],b[0]))
    if not paso: SOL[k][m]=1
    else: TG[k][m]=np.maximum(TG[k][m],int(min(255,paso*4)))
    TT[k][m]=np.maximum(TT[k][m],top)
def redondo(x,z,r,top): a=np.arange(14)*TAU/14; macizo(np.stack([x+np.cos(a)*r,z+np.sin(a)*r],1),top)
# ================================================================ mallas. PRE != '' → esa geometría se cae: va en su propia malla
PZ={}; PRE=''; CELDA=120
def orienta(v,n,t): k=np.cross(v[t[:,1]]-v[t[:,0]],v[t[:,2]]-v[t[:,0]]); m=(k*n[t].mean(1)).sum(1)>0; t=t.copy(); t[m]=t[m][:,[0,2,1]]; return t
def mete(nom,v,n,u,c,t,suelto=False):
    v,n,u,c=[np.asarray(k,float) for k in(v,n,u,c)]; t=orienta(v,n,np.asarray(t,int)); c=np.concatenate([np.broadcast_to(c[...,:3],(len(v),3)),np.ones((len(v),1))],1)
    if not suelto: m=v.mean(0); nom=f'{PRE}|{nom}' if PRE else nom+'@%d_%d'%((m[0]-X0)//CELDA,(m[2]-Z0)//CELDA)
    PZ.setdefault(nom,[]).append((v,n/(np.linalg.norm(n,axis=1,keepdims=True)+1e-9),u,c,t))
UM=dict(sillar=4.6,mampo=3.4,ladri=3.4,yeso=8.,teja=4.,pizarra=5.,madera=4.,losa=5.,adoquin=5.,roca=24.,liso=1.)
AD={}
def ad(k,p,y,yaw=0.,e=1.,pit=0.): AD.setdefault(k,[]).append([float(p[0]),float(y),float(p[1]),float(yaw),float(e),float(pit)])
class Obra:
    """Marco local de un edificio: x a lo largo de la calle, z hacia ella, y arriba; se vence un poco, que aquí no hay nada a plomo"""
    def __init__(s,c,ez,y=0.,lean=(0,0)): s.c=np.array(c,float); ez=np.array(ez,float); s.ez=ez/np.hypot(*ez); s.ex=np.array([s.ez[1],-s.ez[0]]); s.y=y; s.l=lean; s.yaw=math.atan2(*s.ez)
    def P(s,x,y,z): h=max(0,y); q=s.c+s.ex*(x+s.l[0]*h)+s.ez*(z+s.l[1]*h); return (q[0],s.y+y,q[1])
    def p2(s,x,z,y=0): q=s.P(x,y,z); return np.array([q[0],q[2]])
    def N(s,n): return np.array([s.ex[0]*n[0]+s.ez[0]*n[2],n[1],s.ex[1]*n[0]+s.ez[1]*n[2]])
    def pol(s,nom,L,no,tin=(1,1,1),um=None,uv=None,o=(0,0),dob=False):          # polígono convexo; el dibujo se proyecta en su plano
        L=np.asarray(L,float); no=np.asarray(no,float); no=no/np.linalg.norm(no); um=um or UM[nom]; t=np.array([no[2],0,-no[0]]); t=t/np.linalg.norm(t) if np.linalg.norm(t)>.05 else np.array([1.,0,0]); b=np.cross(no,t); b=b if b[1]>=0 else -b
        if abs(no[1])>.95: b=np.array([0,0,1.])
        U=np.stack([L@t/um+o[0],-(L@b)/um+o[1]],1) if uv is None else uv; v=[s.P(*q) for q in L]
        for sg in((1,-1) if dob else (1,)): mete(nom,v,np.tile(s.N(no*sg),(len(v),1)),U,np.tile(np.array(tin)*(1 if sg>0 else .5),(len(v),1)),[[0,i,i+1] for i in range(1,len(v)-1)])
    def caja(s,nom,x0,x1,y0,y1,z0,z1,tin=(1,1,1),caras='lrfbt',um=None):
        o=(x0*.07,0)
        for k,L,no in(('f',[(x0,y0,z1),(x1,y0,z1),(x1,y1,z1),(x0,y1,z1)],(0,0,1)),('b',[(x0,y0,z0),(x1,y0,z0),(x1,y1,z0),(x0,y1,z0)],(0,0,-1)),('r',[(x1,y0,z0),(x1,y0,z1),(x1,y1,z1),(x1,y1,z0)],(1,0,0)),('l',[(x0,y0,z0),(x0,y0,z1),(x0,y1,z1),(x0,y1,z0)],(-1,0,0)),('t',[(x0,y1,z0),(x1,y1,z0),(x1,y1,z1),(x0,y1,z1)],(0,1,0)),('d',[(x0,y0,z0),(x1,y0,z0),(x1,y0,z1),(x0,y0,z1)],(0,-1,0))):
            if k in caras: s.pol(nom,L,no,tin,um,o=o)
    def hueco(s,x,y,z,w,h,cel,no=(0,0,1),an=1):          # ventana o puerta pintada (de lejos basta con esto)
        i,j=cel; e=.012; u0,u1,v0,v1=i/4+.03*an,(i+an)/4-.03*an if an==1 else (i+an)/4-e,j/4+.02,(j+1)/4-.02
        if an==2: u0=i/4+e
        t=np.array([no[2],0,-no[0]]); c_=np.array([x,y,z])+np.array(no)*.05; q=[c_-t*w/2,c_+t*w/2,c_+t*w/2+[0,h,0],c_-t*w/2+[0,h,0]]; s.pol('hueco',q,no,uv=np.array([(u0,v1),(u1,v1),(u1,v0),(u0,v0)]),um=1)
    def pone(s,k,x,y,z,giro=0.,e=1.):
        if not PRE: q=s.P(x,y,z); ad(k,(q[0],q[2]),q[1],s.yaw+giro,e)
    def base(s,x0,x1,z0,z1,y=0): return [s.p2(a,b,y) for a,b in((x0,z0),(x1,z0),(x1,z1),(x0,z1))]
OCU=np.zeros((Z1-Z0,X1-X0),np.uint8)          # planta ocupada, a metro
def marca(pol,v=1): cv2.fillPoly(OCU,[np.round(np.asarray(pol,float)-[X0,Z0]).astype(np.int32)],v)
def libre(pol):
    p=np.round(np.asarray(pol,float)-[X0,Z0]).astype(np.int32); a=p.min(0); b=p.max(0)+1
    if (a<0).any() or b[0]>=X1-X0 or b[1]>=Z1-Z0: return False
    m=np.zeros((b[1]-a[1],b[0]-a[0]),np.uint8); cv2.fillPoly(m,[p-a],1); return not (OCU[a[1]:b[1],a[0]:b[0]]&m).any()
up=lambda Q:cv2.resize(np.asarray(Q,F),(X1-X0,Z1-Z0),interpolation=cv2.INTER_LINEAR)
for (d,_,an) in ds: OCU[up(d)<an+.9]=1
for a,b in(VIA,PTE): dv,_=M.rejilla(a-6,b+6); OCU[up(dv)<13]=1
OCU[(up(pl)<13)|((up(pl2)<21)&(up(GZ)>782)&(up(GZ)<830))]=1; OCU[(up(np.abs(GX-34))<22)&(up(GZ)>840)&(up(GZ)<965)]=1; OCU[(up(np.abs(GX))<19)&(up(GZ)<62)]=1; OCU[up(rf)<150]=1; OCU[(up(np.hypot(GX,GZ-76))<21)]=1
OCU[(up(np.hypot(GX-41,GZ-573))<6)]=1          # sitio para la cruz y para la torre del reloj
SOLM=np.array([-.80,.51,.33]); FAR=[]          # farolas encendidas
def farola(p,y,yaw=0.,e=1.): ad('farola',p,y,yaw,e); FAR.append((float(p[0]),y+3.7*e,float(p[1])))
# ================================================================ casas
PIEDRA=[(1.0,.98,.94),(.86,.85,.84),(1.06,1.0,.90),(.74,.74,.75)]; CAL=[(1.12,1.10,1.04),(.92,.92,.90),(1.06,.98,.86),(.80,.84,.86),(.98,.88,.82)]; CASAS=[0]; ROT=[0]
def tejado(o,x0,x1,ya,yc,z0,z1,mat,tin,eje,r,ruina=0.,al=.38):
    """Dos aguas con la cumbrera hundida, alero, y si está en ruina, agujeros con los cabios al aire. eje 'z': el hastial da a la calle"""
    n=4; ho=[r.random()<ruina for _ in range(n*2)]; hu=[-.30*math.sin(k/n*math.pi)*r.uniform(.4,1.3) for k in range(n+1)]
    Q=(lambda a,b,y:(a,y,b)) if eje=='z' else (lambda a,b,y:(b,y,a)); a0,a1,b0,b1=(x0,x1,z0,z1) if eje=='z' else (z0,z1,x0,x1); m=(a0+a1)/2; sl_=(yc-ya)/(m-a0)
    for sg,ae in((-1,a0),(1,a1)):
        lx=ae+sg*al; ly=ya-al*sl_
        for k in range(n):
            u0,u1=b0+(b1-b0)*k/n,b0+(b1-b0)*(k+1)/n; u0-=al*(k==0); u1+=al*(k==n-1); c0,c1=yc+hu[k],yc+hu[k+1]; no=np.array(Q(sg*sl_,0,1.)); 
            if ho[k+(sg>0)*n]:
                mm=.42; L=[Q(lx,u0,ly),Q(lx,u1,ly),Q(ae+(m-ae)*mm,u1,ya+(c1-ya)*mm),Q(ae+(m-ae)*mm,u0,ya+(c0-ya)*mm)]; o.pol(mat,L,no,tin,dob=True)
                for q in(.2,.5,.8): u=u0+(u1-u0)*q; w=.07; L=[Q(ae,u-w,ya),Q(ae,u+w,ya),Q(m,u+w,yc-.1),Q(m,u-w,yc-.1)]; o.pol('madera',L,no,(.6,.55,.5),dob=True)
            else: o.pol(mat,[Q(lx,u0,ly),Q(lx,u1,ly),Q(m,u1,c1),Q(m,u0,c0)],no,tin); o.pol('madera',[Q(lx,u0,ly-.02),Q(lx,u1,ly-.02),Q(m,u1,c1-.16),Q(m,u0,c0-.16)],-no,(.34,.32,.30))
        for ub,s2 in((b0-al,-1),(b1+al,1)): o.pol('madera',[Q(lx,ub,ly-.22),Q(m,ub,yc-.24),Q(m,ub,yc+.02),Q(lx,ub,ly+.02)],Q(0,s2,0),(.9,.88,.84))          # tabla de remate del hastial
        o.pol('madera',[Q(lx,b0-al,ly-.16),Q(lx,b1+al,ly-.16),Q(lx,b1+al,ly+.01),Q(lx,b0-al,ly+.01)],Q(sg,0,0),(.5,.48,.46))
def casa(c,ez,w,d,pisos,est=None,sem=None,cae=None,tosca=False,rot=None):
    if 2<c[0]<26 and 80<c[1]<136: print('CASA en la posada',np.round(c,1),w,d,est,cae)
    """est: 'hastial' (el piñón a la calle, con pisos que vuelan), 'alero' (cumbrera paralela, buhardillas), 'torre' (vivienda alta de piedra con piñón escalonado) o 'ruina' (cáscara sin techo)"""
    global PRE; r=np.random.default_rng((CASAS[0] if sem is None else sem)+300); CASAS[0]+=1; est=est or ['hastial','hastial','alero','alero','ruina'][r.integers(5)]; hw=w/2; f=d/2
    o=Obra(c,ez,0.,(r.normal(0,.012),r.normal(.004,.010)) if est!='ruina' else (0,0)); gs=[g_(o.p2(x,f+1.2)) for x in(-hw,0,hw)]; tr=[g_(q) for q in o.base(-hw,hw,-f,f)]; yb=max(gs); llano=yb-min(gs)<1.7; o.y=yb; y0=min(min(gs),min(tr))-yb-1.5; marca(o.base(-hw-.2,hw+.2,-f,f))
    u=r.random(); mu,tin=(('sillar',PIEDRA[r.integers(4)]) if u<.30 else ('mampo',PIEDRA[r.integers(4)]) if u<.45 else ('ladri',(1.,1.,1.)) if u<.62 else ('yeso',CAL[r.integers(5)])); mu='sillar' if est=='torre' and u>.4 else 'mampo' if est=='ruina' and u<.7 else mu; tin=np.array(tin)*r.uniform(.86,1.10); bajo=('sillar' if mu!='mampo' else 'mampo') if r.random()<.6 else mu; tb=np.array(PIEDRA[r.integers(4)])*.9
    te,tt=('pizarra',(1.,1.,1.)) if r.random()<.6 else ('teja',(1.,.96,.94)); tt=np.array(tt)*r.uniform(.8,1.15); H1=3.5; hp=r.uniform(2.75,3.1); ys_=[H1+hp*k for k in range(pisos)]; ya=ys_[-1]; vu=.32 if est=='hastial' and mu in('yeso','madera') else 0.
    o.caja(bajo,-hw,hw,y0,H1,-f,f,tb,'lrfb' if cae is None else 'lrfbt'); o.caja('sillar',-hw-.08,hw+.08,y0,.35,-f,f+.08,(.7,.7,.7),'lrft'); macizo(o.base(-hw,hw,-f,f),yb+(H1 if cae is not None else ya)+(0 if est=='ruina' else 1.2))
    pal=PRE
    if cae is not None: PRE=cae
    fr=[f+vu*k for k in range(pisos)]
    for k in range(1,pisos):
        a,b,z1=ys_[k-1],ys_[k],fr[k]
        if est=='ruina' and k==pisos-1: 
            n=6; cor=[r.uniform(.05,1.)*(b-a) for _ in range(n+1)]
            for i in range(n):
                q0,q1=-hw+w*i/n,-hw+w*(i+1)/n; o.pol(mu,[(q0,a,z1),(q1,a,z1),(q1,a+cor[i+1],z1),(q0,a+cor[i],z1)],(0,0,1),tin,dob=True); e0,e1=-f+d*i/n,-f+d*(i+1)/n; co2=cor[::-1]
                for sx in(-1,1): o.pol(mu,[(sx*hw,a,e0),(sx*hw,a,e1),(sx*hw,a+co2[i+1],e1),(sx*hw,a+co2[i],e0)],(sx,0,0),tin,dob=True)
                o.pol(mu,[(q0,a,-f),(q1,a,-f),(q1,a+cor[n-i-1],-f),(q0,a+cor[n-i],-f)],(0,0,-1),tin,dob=True)
        else: o.caja(mu,-hw,hw,a,b,-f,z1,tin,'lrfb')
        if vu: o.pol('madera',[(-hw,a,fr[k-1]),(hw,a,fr[k-1]),(hw,a,z1),(-hw,a,z1)],(0,-1,0),(.4,.4,.4)); o.caja('madera',-hw-.03,hw+.03,a-.12,a+.14,z1-.05,z1+.06,(.8,.78,.74),'lrft')
        else: o.caja('sillar',-hw-.08,hw+.08,a-.10,a+.10,z1-.1,z1+.10,(.95,.95,.92),'lrftd',8.)
    ft=fr[-1]
    # huecos: cada piso con los suyos; de cerca los tapa la pieza esculpida
    nx_=max(1,round(w/2.9)); xs=[-hw+w*(i+.5)/nx_ for i in range(nx_)]; lz=r.random()
    def vent(x,y,z,no=(0,0,1),g=0.,e=1.):
        t=r.random(); k,cel=('c',(2,0)) if t<.10 else ('b',(0,1)) if t<.30 else ('d',(1,0)) if t<.62 else ('a',[(0,0),(3,0)][r.integers(2)]); o.hueco(x,y,z,1.34*e,2.05*e,cel,no); 
        if not tosca: o.pone('ventana_'+k,x+no[0]*.05,y+.10,z+no[2]*.05,g,e)
    if cae is not None: PRE=pal
    if llano and est!='ruina':          # la planta baja: tienda o portal y ventanas
        if w>7.4 and r.random()<.62:
            k='ab'[int(r.random()<.4)]; x=r.uniform(-1,1)*(hw-3.5); o.hueco(x,.0,f,6.4,3.2,(0 if k=='a' else 2,3),an=2); 
            if not tosca: o.pone('tienda_'+k,x,0,f+.06)
            if w-6.6>2.6: vent(-math.copysign(hw-1.35,x),.95,f)
        else:
            ip=r.integers(nx_)
            for i,x in enumerate(xs):
                if i==ip:
                    k='ab'[int(r.random()<.35)]; o.hueco(x,0,f,1.5,2.75,([(0,2),(2,2),(3,2)][r.integers(3)] if k=='a' else (1,2))); 
                    if not tosca: o.pone('puerta_'+k,x,.18,f+.05)
                else: vent(x,.95,f,e=.95)
    elif est!='ruina': [vent(x,1.0,f,e=.8) for x in xs[::2]]
    if cae is not None: PRE=cae
    for k in range(1,pisos-(est=='ruina')*1):
        a=ys_[k-1]; mi=r.integers(nx_) if est!='ruina' and r.random()<.42 and w>5.5 and not tosca and cae is None else -1
        for i,x in enumerate(xs):
            if i==mi: q='ab'[int(r.random()<.35)]; o.pone('mirador_'+q,x,a+.35,fr[k],0,.92); o.hueco(x,a+.5,fr[k],1.5,2.0,(3,0)); continue
            if r.random()<.93: vent(x,a+.55,fr[k])
        for sx in(-1,1):
            if r.random()<.6: vent(sx*hw,a+.6,f*.25,(sx,0,0),sx*math.pi/2,.85)
    if est=='ruina': PRE=pal; return o,ya
    ru=[0,.0,.12,.4][r.integers(4)]
    if est=='torre':          # piñón escalonado a los lados, tejado empinado paralelo a la calle
        al=min(d*.62,7.5); tejado(o,-hw+.35,hw-.35,ya,ya+al,-f,ft,te,tt,'x',r,ru,.12)
        for sx in(-1,1):
            n=5; e=.5
            for k in range(n): zz=(ft+f)/2*(1-k/n); m=(ft-f)/2; o.caja(mu,sx*hw-(e if sx>0 else 0),sx*hw+(e if sx<0 else 0),ya+al*k/n-.01,ya+al*(k+1)/n+.45,m-zz,m+zz,tin,'lrfbt')
            if cae is None: o.pone('chimenea',sx*(hw-.25),ya+al+.1,(ft-f)/2,math.pi/2,.95)
        for i,x in enumerate(xs[::2]): o.pone('buharda',x,ya+al*.16,ft-(ft+f)/2*.16-.3,0,.95)
        ytop=ya+al
    elif est=='hastial':
        al=min(w*r.uniform(.62,.85),7.); tejado(o,-hw,hw,ya,ya+al,-f,ft,te,tt,'z',r,ru)
        for z,no in((ft,(0,0,1)),(-f,(0,0,-1))): o.pol(mu,[(-hw,ya,z),(hw,ya,z),(0,ya+al-.12,z)],no,tin)
        if w>4.5: vent(0,ya+.35,ft,e=.82)
        if cae is None: o.pone('chimenea',(hw-.6)*(1 if r.random()<.5 else -1),ya+al*.35,-f*.25,math.pi/2 if r.random()<.5 else 0,.95)
        ytop=ya+al
    else:
        al=min(d*r.uniform(.45,.6),5.5); tejado(o,-hw,hw,ya,ya+al,-f,ft,te,tt,'x',r,ru); m=(ft-f)/2
        for sx in(-1,1):
            o.pol(mu,[(sx*hw,ya,-f),(sx*hw,ya,ft),(sx*hw,ya+al-.12,m)],(sx,0,0),tin)
            if cae is None and r.random()<.8: o.pone('chimenea',sx*(hw-.7),ya+al-1.,m,math.pi/2,1.)
        if not tosca and w>6 and cae is None:
            for x in xs[::2]: o.pone('buharda',x,ya+al*.22,ft-(ft+f)/2*.22-.2,0,.95)
        ytop=ya+al
    if rot is not None and cae is None:          # rótulo pintado en la fachada o tablilla sobre los bajos
        a_=min(w*.86,8.); y=H1-.12 if pisos<3 else ys_[1]+.2; o.pol('rotulo',[(-a_/2,y,fr[1 if pisos<3 else 2]+.10),(a_/2,y,fr[1 if pisos<3 else 2]+.10),(a_/2,y+a_/8,fr[1 if pisos<3 else 2]+.10),(-a_/2,y+a_/8,fr[1 if pisos<3 else 2]+.10)],(0,0,1),um=1,uv=np.array([(0,(rot+1)/8),(1,(rot+1)/8),(1,rot/8),(0,rot/8)]))
    PRE=pal; return o,ytop
# ---- lo que se cae
CAE=[]
def cae_(tipo,piv,dir_,cam,s,esc,**k):          # dir_: hacia dónde vuelca; esc: [x, z, giro, largo, alto, ancho] del montón que deja
    CAE.append(dict(tipo=tipo,piv=[float(q) for q in piv],dir=[float(q) for q in dir_],cam=cam,s=float(s),esc=[float(q) for q in esc],**k)); return f'cae{len(CAE)-1}'
CAEN_NO=[]
def casa_cae(ci,s,lado,w=8.5,d=8.5,pisos=4,est='torre',sem=1):          # vivienda alta a pie de calle que se desploma sobre ella
    c=TODOS[ci]; ez=np.array([c.tg(s)[1],-c.tg(s)[0]])*-lado; p=c.sl(s,lado*(c.an+.9+d/2));
    if not libre(Obra(p,ez).base(-w/2+.2,w/2-.2,-d/2,d/2-.4)): CAEN_NO.append((ci,s)); return
    fb=p+ez*d/2; n=len(CAE); m=c.sl(s,lado*1.5); o,yt=casa(p,ez,w,d,pisos,est,sem,cae=f'cae{n}'); cae_('casa',(fb[0],o.y+3.5,fb[1]),ez,ci,s,[m[0],m[1],c.yaw(s),w*.75+1.5,7.,c.an+2.],alto=float(yt-3.5))
# ---- pasadizos: un arco sobre la calleja con vivienda encima
def arco(o,x0,x1,y0,y1,z0,z1,nom,tin,n=9,cl=None):          # muro con un arco de medio punto rebajado entre x0 y x1, con su intradós
    R_=(x1-x0)/2; m=(x0+x1)/2; k=[(m-R_*math.cos(q),y0+(y1-y0)*math.sin(q)) for q in np.linspace(0,math.pi,n)]; top=cl
    for z,no in((z1,(0,0,1)),(z0,(0,0,-1))):
        for (a,b),(c,d) in zip(k[:-1],k[1:]): o.pol(nom,[(a,b,z),(c,d,z),(c,top,z),(a,top,z)],no,tin)
    for (a,b),(c,d) in zip(k[:-1],k[1:]): e=np.array([-(d-b),c-a]); e=-e/np.hypot(*e); o.pol(nom,[(a,b,z0),(c,d,z0),(c,d,z1),(a,b,z1)],(e[0],e[1],0),np.array(tin)*.55)
def pasadizo(ci,s,fondo=8.,sem=0):
    c=TODOS[ci]; o=Obra(c.en(s),c.tg(s)*-1); an=c.an+.6; ys=[g_(o.p2(0,z)) for z in(-fondo/2,fondo/2)]; o.y=max(ys); y0=min(ys)-o.y-1.5; f=fondo/2; t='sillar'; ti=(.92,.9,.86); W_=an+3.4
    for sx in(-1,1): a,b=sorted((sx*an,sx*W_)); o.caja(t,a,b,y0,4.2,-f,f,ti,'lrfb'); macizo(o.base(a,b,-f,f),o.y+15)
    arco(o,-an,an,3.4,6.3,-f,f,t,ti,cl=7.4); 
    for sx in(-1,1): a,b=sorted((sx*an,sx*W_)); o.caja(t,a,b,4.2,7.4,-f,f,ti,'lrfb'); o.caja(t,a,b,3.2,3.6,-f-.1,f+.1,(1.1,1.08,1.),'lrfbt') if False else None
    macizo(o.base(-an,an,-f,f),o.y+14.5,8.2); marca(o.base(-W_,W_,-f,f)); r=np.random.default_rng(sem+50); mu,tin=[('yeso',(1.1,1.06,.98)),('ladri',(1,1,1)),('yeso',(.86,.9,.92))][sem%3]
    o.caja('madera',-W_-.25,W_+.25,7.4,7.75,-f-.35,f+.35,(.8,.78,.74),'lrfbd'); o.caja(mu,-W_,W_,7.75,11.4,-f-.3,f+.3,tin,'lrfb'); al=4.4; tejado(o,-W_,W_,11.4,11.4+al,-f-.3,f+.3,'pizarra',(1,1,1),'x',r,.15)
    for sx in(-1,1): o.pol(mu,[(sx*W_,11.4,-f-.3),(sx*W_,11.4,f+.3),(sx*W_,11.3+al,0)],(sx,0,0),tin); o.pone('chimenea',sx*(W_-.7),11.4+al-1,0,math.pi/2)
    for z,no,g in((f+.3,(0,0,1),0),(-f-.3,(0,0,-1),math.pi)):
        for x in(-W_*.62,-W_*.2,W_*.2,W_*.62): q=r.random(); k,cel=('c',(2,0)) if q<.3 else ('d',(1,0)) if q<.6 else ('a',(0,0)); o.hueco(x,8.4,z,1.34,2.05,cel,no); o.pone('ventana_'+k,x,8.5,z+no[2]*.05,g)
    q=o.p2(0,f+.6); FAR.append((q[0],o.y+5.5,q[1])); ad('farola',o.p2(an-.6,f+1.2),g_(o.p2(an-.6,f+1.2)),0,.95)
for i,(ci,s) in enumerate(((0,M.sd(-28,305)),(5,235),(5,450),(4,262),(1,500),(2,452))): pasadizo(ci,s,[5.,8.,7.,7.,7.,6.][i],i)
# ================================================================ los ocho sitios de las fotos, hechos a mano. En cada Obra: x = a la derecha de quien mira, z = hacia él
def V(o,x,y,z,w=1.1,h=1.75,t='a',no=(0,0,1),esc=True):          # ventana de guillotina: pintada y, encima, la pieza esculpida
    cel={'a':(0,0),'b':(0,1),'c':(2,0),'d':(1,0),'v':(3,0),'p':(3,1)}[t]; o.hueco(x,y,z,w*1.25,h*1.16,cel,no)
    if esc and t!='p' and t!='v': e=h/1.86; g={(0,0,1):0.,(1,0,0):math.pi/2,(-1,0,0):-math.pi/2,(0,0,-1):math.pi}[tuple(no)]; o.pone('ventana_'+t,x+no[0]*.05,y+.12*e,z+no[2]*.05,g,e)
def cuart(o,x,y,z,w,h,lit=False,no=(0,0,1),mol=(.62,.60,.55)):          # escaparate de cuarterones: cajón que sale, con su repisa y su visera
    t=np.array([no[2],0,-no[0]]); n=np.array(no,float); c=np.array([x,y,z],float); u0,u1=((536,712) if lit else (24,200)); q=[c-t*w/2+n*.28,c+t*w/2+n*.28,c+t*w/2+n*.28+[0,h,0],c-t*w/2+n*.28+[0,h,0]]; o.pol('hueco',q,no,uv=np.array([(u0/1024,.953),(u1/1024,.953),(u1/1024,.809),(u0/1024,.809)]),um=1)
    def cj(a0,a1,b0,b1,p,k): P=[c+t*a0+n*0+[0,b0,0],c+t*a1+[0,b1,0]+n*p]; o.caja('madera',min(P[0][0],P[1][0]),max(P[0][0],P[1][0]),P[0][1],P[1][1],min(P[0][2],P[1][2]),max(P[0][2],P[1][2]),np.array(mol)*k,'lrfbtd')
    cj(-w/2-.12,w/2+.12,h,h+.20,.46,1.); cj(-w/2-.12,w/2+.12,-.18,0,.42,.9); cj(-w/2-.10,-w/2,0,h,.34,.8); cj(w/2,w/2+.10,0,h,.34,.8); cj(-w/2,w/2,-.75,-.18,.25,.55)
def P_(o,x,z,w=1.2,h=2.3,cel=(0,2),no=(0,0,1),y=0.): o.hueco(x,y,z,w*1.35,h*1.06,cel,no)
def tubo_(o,x,z,y0,y1,r,mat,tin,r1=None,n=10,tapa=True):
    r1=r if r1 is None else r1; a=np.linspace(0,TAU,n+1)
    for i in range(n): m=(a[i]+a[i+1])/2; o.pol(mat,[(x+math.cos(a[i])*r,y0,z+math.sin(a[i])*r),(x+math.cos(a[i+1])*r,y0,z+math.sin(a[i+1])*r),(x+math.cos(a[i+1])*r1,y1,z+math.sin(a[i+1])*r1),(x+math.cos(a[i])*r1,y1,z+math.sin(a[i])*r1)][:4 if r1>.05 else 3],(math.cos(m),.0,math.sin(m)),tin,o=(i*.5,0))
    if tapa and r1>.05: o.pol(mat,[(x+math.cos(q)*r1,y1,z+math.sin(q)*r1) for q in a[:-1]],(0,1,0),np.array(tin)*.8)
def chim(o,x,z,y0,y1,w=2.2,d=1.0,n=4,mat='ladri',tin=(.72,.68,.66)):          # chimenea gorda con su vuelo y sus bocas de barro
    o.caja(mat,x-w/2,x+w/2,y0,y1,z-d/2,z+d/2,tin,'lrfbt'); o.caja(mat,x-w/2-.12,x+w/2+.12,y1-.55,y1-.30,z-d/2-.12,z+d/2+.12,np.array(tin)*.9,'lrfbtd'); o.caja(mat,x-w/2-.08,x+w/2+.08,y1-.12,y1+.08,z-d/2-.08,z+d/2+.08,np.array(tin)*1.1,'lrfbtd')
    for i in range(n): xx=x-w/2+w*(i+.5)/n; h=.95+.25*((i*7)%3)/2; tubo_(o,xx,z,y1+.05,y1+h,.24,'teja',(.80,.72,.66),.19,7); tubo_(o,xx,z,y1+h-.12,y1+h+.05,.25,'teja',(.6,.55,.5),.25,7)
def cuerpo(o,x0,x1,z0,z1,y0,ya,al,eje,mat,tin,te='pizarra',tt=(.8,.8,.8),vu=(),alero=.35,sem=0,ru=0.,sol=True,caras='lrfb'):          # volumen con tejado a dos aguas; vu = [(altura, lo que vuela)]
    z=z1; y=y0
    for yk,dz in list(vu)+[(ya,0.)]:
        o.caja(mat,x0,x1,y,yk,z0,z,tin,caras)
        if dz: o.pol('madera',[(x0,yk,z),(x1,yk,z),(x1,yk,z+dz),(x0,yk,z+dz)],(0,-1,0),(.35,.34,.33)); o.caja('madera',x0-.05,x1+.05,yk-.14,yk+.14,z+dz-.06,z+dz+.07,(.55,.52,.48),'lrft'); z+=dz
        y=yk
    tejado(o,x0,x1,ya,ya+al,z0,z,te,tt,eje,np.random.default_rng(sem+70),ru,alero)
    if eje=='z': [o.pol(mat,[(x0,ya,q),(x1,ya,q),((x0+x1)/2,ya+al-.1,q)],(0,0,s),tin) for q,s in((z,1),(z0,-1))]
    else: [o.pol(mat,[(q,ya,z0),(q,ya,z),(q,ya+al-.1,(z0+z)/2)],(s,0,0),tin) for q,s in((x0,-1),(x1,1))]
    if sol: macizo(o.base(x0,x1,z0,z1),o.y+ya+al*.5); marca(o.base(x0-.4,x1+.4,z0-.2,z1+.3))
    return z
def prisma(o,pts,y0,y1,mat,tin,tapa=None,sol=True,um=None):          # muro de planta cualquiera (en orden, el interior a la izquierda o a la derecha: se orienta solo)
    pts=np.array(pts,float); ce=pts.mean(0); u_=0.; um=um or UM[mat]
    for i in range(len(pts)):
        a,b=pts[i],pts[(i+1)%len(pts)]; d=b-a; L=np.hypot(*d); no=np.array([d[1],-d[0]]); no=no if no@((a+b)/2-ce)>0 else -no; q=[(a[0],y0,a[1]),(b[0],y0,b[1]),(b[0],y1,b[1]),(a[0],y1,a[1])]; o.pol(mat,q,(no[0],0,no[1]),tin,uv=np.array([(u_/um,-y0/um),((u_+L)/um,-y0/um),((u_+L)/um,-y1/um),(u_/um,-y1/um)])); u_+=L
    if tapa: o.pol(tapa,[(p[0],y1,p[1]) for p in pts],(0,1,0),np.array(tin)*.9)
    if sol: w=[o.p2(*p) for p in pts]; macizo(w,o.y+y1); marca(w)
def tapia(pts,al=1.,g=.55,mat='mampo',tin=(.95,.95,.92),sol=True,copa=(1.25,1.24,1.18)):          # pretil que sigue unos puntos del mundo (x, z) pegado al suelo
    for a,b in zip(pts[:-1],pts[1:]):
        a,b=np.array(a,float),np.array(b,float); n=max(1,int(np.hypot(*(b-a))/4))
        for i in range(n):
            p,q=a+(b-a)*i/n,a+(b-a)*(i+1)/n; e=q-p; o=Obra((p+q)/2,(e[1],-e[0])); L=np.hypot(*e)/2+.03; ya,yb=g_(p),g_(q); ya,yb=(yb,ya) if (o.p2(1,0)-o.p2(0,0))@e<0 else (ya,yb)
            for z,no in((g/2,(0,0,1)),(-g/2,(0,0,-1))): o.pol(mat,[(-L,ya-1.5,z),(L,yb-1.5,z),(L,yb+al,z),(-L,ya+al,z)],no,tin)
            for z0,z1,y9,no in((-g/2-.07,g/2+.07,.22,(0,1,0)),): o.pol('losa',[(-L,ya+al+y9,z0),(L,yb+al+y9,z0),(L,yb+al+y9,z1),(-L,ya+al+y9,z1)],no,copa); [o.pol('losa',[(-L,ya+al-.02,z),(L,yb+al-.02,z),(L,yb+al+y9,z),(-L,ya+al+y9,z)],(0,0,s),np.array(copa)*.8) for z,s in((z1,1),(z0,-1))]
            sol and macizo(o.base(-L,L,-g/2-.1,g/2+.1),max(ya,yb)+al)
def cartel(o,x,y,z,w,k,no=(0,0,1),al=None): al=al or w/8; t=np.array([no[2],0,-no[0]]); c=np.array([x,y,z])+np.array(no)*.07; o.pol('rotulo',[c-t*w/2,c+t*w/2,c+t*w/2+[0,al,0],c-t*w/2+[0,al,0]],no,um=1,uv=np.array([(0,(k+1)/8),(1,(k+1)/8),(1,k/8),(0,k/8)]))
def zocalo(o,x0,x1,z,y,al=.18,sa=.14,tin=(.9,.88,.84),mat='sillar'): o.caja(mat,x0-sa,x1+sa,y,y+al,z-.1,z+sa,tin,'lrftd')
GRI,OSC,BLA,LAD_=(.74,.72,.69),(.52,.51,.50),(1.08,1.05,.98),(.70,.66,.64)
# ---- foto 2: la posada en la horquilla, la cuesta de guijarros que sube a la izquierda y la escalera de fuera
[marca(q) for q in([(4,82),(24,82),(24,113),(4,113)],[(-26,82),(-4.5,82),(-4.5,107),(-26,107)])]
o=Obra((0,140),(0,-1),4.9); pub=cuerpo(o,-1.2,5.6,-10,0,-4,7.2,4.0,'z','sillar',(.80,.78,.75),sem=2,alero=.22)
chim(o,2.1,-.75,9.6,13.2,2.3,1.1,3,'sillar',(.55,.54,.53)); zocalo(o,-1.2,5.6,0,6.9,.16,.08); o.caja('madera',5.5,5.7,-3,7.2,-.1,.12,(.35,.35,.36),'lrf')
cartel(o,2.2,4.5,0,6.0,0,al=1.05); cartel(o,2.4,3.75,0,3.4,1,al=.46)
o.caja('yeso',.9,3.9,-2,1.5,0,2.5,(1.3,1.28,1.22),'lrf'); o.pol('yeso',[(.9,1.5,2.5),(3.9,1.5,2.5),(3.9,1.7,2.5),(.9,3.2,2.5)],(0,0,1),(1.3,1.28,1.22)); o.pol('losa',[(.8,3.35,-.05),(4.0,1.75,-.05),(4.0,1.75,2.65),(.8,3.35,2.65)],(.45,1,0),(.7,.7,.7)); o.pol('yeso',[(.9,1.4,0),(.9,1.4,2.5),(.9,3.3,2.5),(.9,3.3,0)],(-1,0,0),(.7,.68,.65)); P_(o,3.25,2.5,.8,1.65,(0,2),y=-.6); macizo(o.base(.9,3.9,0,2.5),o.y+2.4)
for i in range(13): y=-.9+i*.40; z=5.2-i*.62; o.caja('losa',-3.1,-1.35,y-2.6,y+.40,z-.62,z,(1.35,1.32,1.24),'rlft')          # la escalera
for i in range(13): y=-.9+i*.40; z=5.2-i*.62; o.caja('mampo',-1.38,-1.0,y-2,y+1.35,z-.64,z+.02,(1.05,1.03,.98),'lrft')
macizo(o.base(-3.1,-1.0,-3.0,5.2),o.y+3.2); marca(o.base(-3.3,6,-3,5.4))
o2=Obra((0,140),(0,-1),4.9); cuerpo(o2,5.6,13.2,-13,-1.6,-4,6.6,5.2,'z','yeso',(1.12,1.10,1.04),sem=4,alero=.2); zocalo(o2,5.7,13.1,-1.6,6.5,.18,.10,(.6,.6,.58)); V(o2,7.0,4.9,-1.6,.72,1.05,'a'); V(o2,11.4,.5,-1.6,1.5,1.7,'a'); o2.caja('yeso',5.7,13.2,-3,.0,-1.65,-1.50,(.55,.54,.52),'lrft'); cartel(o2,8.6,2.9,-1.6,4.3,2,al=1.15)
for x,z,y in((9.0,-7.5,14.6),(11.4,-9.,13.2),(6.6,-11.5,14.0)): chim(o2,x,z,6,y,1.7,1.2,3,'ladri',LAD_)
o3=Obra((0,140),(0,-1),3.7); pA=[(-19,30),(-8.5,30),(-8.4,22),(-8.5,15),(-9.1,11.5),(-10.6,9.0),(-13,7.6),(-19,7.2)]; prisma(o3,pA,-2,9.0,'sillar',(.78,.75,.70)); prisma(o3,[(-19.3,30.3),(-8.2,30.3),(-8.1,22),(-8.2,15),(-8.8,11.3),(-10.4,8.7),(-12.9,7.2),(-19.3,6.8)],9.0,9.35,'sillar',(.5,.5,.48),'pizarra',sol=False)          # la casa de la esquina redonda
for z,y,h in((23.5,6.0,2.2),(23.5,2.6,2.3),(18.2,6.0,2.1)): V(o3,-8.43,y,z,1.35,h,'v' if h<2.25 else 'a',(1,0,0)); o3.caja('sillar',-8.5,-8.2,y-.35,y-.05,z-1.2,z+1.2,(.62,.6,.58),'lrfbtd')
cuart(o3,-8.46,.7,24.2,2.6,1.35,False,(1,0,0),(.3,.3,.3)); P_(o3,-8.42,18.6,1.4,2.35,(3,2),(1,0,0)); o3.caja('sillar',-8.55,-8.15,2.28,2.55,14.5,29.5,(.60,.58,.55),'lrfbtd'); [o3.caja('losa',-8.4,-7.7+.3*i,-1,.42-.2*i,16,29,(.9,.88,.84),'rfbt') for i in range(2)]
chim(o3,-15,14,9,12.5,2.4,1.2,4,'sillar',(.55,.54,.53)); cuerpo(Obra((13.8,121),(-1,0),3.7),-7,8,-14,-4,-2,9.3,4.6,'x','sillar',GRI,sem=9)
farola((9.4,131.6),g_((9.4,131.6)),0,.85)
o4=Obra((-15.0,116),(1,0),3.7); cuerpo(o4,-6.5,4.5,-9,0,-2,5.4,3.6,'x','yeso',(.92,.88,.82),'teja',(.8,.78,.76),sem=6,alero=.45); V(o4,1.2,2.6,0,.9,1.3,'a'); cuart(o4,-1.6,.75,0,2.8,1.7); P_(o4,1.3,0,1.1,2.3,(2,2)); o4.pone('mirador_a',-3.9,2.7,.0,0,.95); cuart(o4,-4.9,.75,0,2.0,1.7); cartel(o4,4.5,4.3,-4.5,5.4,3,(1,0,0),al=.95); cartel(o4,4.5,3.2,-3.4,3.4,4,(1,0,0),al=.6); chim(o4,3.3,-4.5,6.6,10.6,1.7,1.1,3)
# ---- foto 5: por debajo del arco, la casa en cuña con la rampa que sube a la izquierda y el callejón que baja a la derecha
YA=float(M.y(M.sd(-28,307))); oc=Obra((-24,330),(.05,-1),YA+.4)
def anillo(o,pts,y0,y1,mat,tin,sol=False): prisma(o,pts,y0,y1,mat,tin,None,sol)
bA=[(-6.5,7.4),(4.6,8.4),(7.8,3.0),(10.4,-13),(-10.6,-13),(-8.0,-2)]; bB=[(-7.3,7.9),(4.9,8.7),(8.3,3.0),(10.9,-13),(-11.6,-13),(-8.9,-2)]
bA=[(-1.6,7.6),(4.0,8.2),(9.2,-1.0),(12.6,-14),(-8.8,-14),(-5.2,-2.)]; bB=[(-2.9,8.0),(4.3,8.5),(9.7,-1.0),(13.0,-14),(-10.2,-14),(-6.6,-2.)]
prisma(oc,bA,-3,2.3,'mampo',(.78,.77,.74)); anillo(oc,bA,2.3,4.7,'yeso',(.86,.84,.80)); anillo(oc,bB,4.7,11.0,'yeso',(.92,.90,.85)); macizo([oc.p2(*p) for p in bA],oc.y+12)
oc.pol('madera',[(p[0],4.7,p[1]) for p in bB],(0,-1,0),(.30,.29,.28))
for i in range(6):          # vigas vistas y soleras
    a,b=np.array(bB[i]),np.array(bB[(i+1)%6]); d=b-a; n9=np.array([d[1],-d[0]]); n9=n9/np.hypot(*n9); ce=np.mean(bB,0); n9=n9 if n9@((a+b)/2-ce)>0 else -n9
    for y in(4.7,8.4,10.8): q=[(*(a+n9*.09),),(*(b+n9*.09),)]; oc.pol('madera',[(q[0][0],y-.16,q[0][1]),(q[1][0],y-.16,q[1][1]),(q[1][0],y+.16,q[1][1]),(q[0][0],y+.16,q[0][1])],(n9[0],0,n9[1]),(.55,.50,.45))
    L=np.hypot(*d); m=max(2,int(L/2.6))
    for k in range(m+1): c=a+d*(k/m)*.995+n9*.07; e=d/L*.10; oc.pol('madera',[(c[0]-e[0],4.7,c[1]-e[1]),(c[0]+e[0],4.7,c[1]+e[1]),(c[0]+e[0],10.8,c[1]+e[1]),(c[0]-e[0],10.8,c[1]-e[1])],(n9[0],0,n9[1]),(.48,.44,.40))
rT=[(.6,11.2,6.6),(1.6,12.4,-14.6)]          # la cumbrera, de la punta hacia atrás, y dos faldones con mucho alero
for lado,no in((((-4.0,8.9),(-8.0,-2.2),(-11.9,-14.6)),(-.7,1,0)),(((5.4,9.4),(10.9,-1.2),(14.2,-14.6)),(.7,1,0))):
    pt=[(p[0],10.5-.1*k,p[1]) for k,p in enumerate(lado)]; cm=[(.7,14.4,7.9),(1.1,14.2,-2),(1.6,14.8,-14.6)]
    for (a,b),(c,d) in zip(zip(pt[:-1],pt[1:]),zip(cm[:-1],cm[1:])): oc.pol('teja',[a,b,d,c],no,(.85,.82,.80)); oc.pol('madera',[(q[0],q[1]-.14,q[2]) for q in(a,b,d,c)],(-no[0],-1,0),(.25,.24,.23)); oc.pol('madera',[a,b,(b[0],b[1]-.2,b[2]),(a[0],a[1]-.2,a[2])],(no[0],0,.1),(.5,.47,.44))
oc.pol('yeso',[(-2.9,11.,8.0),(4.3,11.,8.5),(.7,14.2,8.2)],(0,0,1),(.92,.90,.85)); oc.pol('yeso',[(-10.2,11.,-14),(13,11.,-14),(1.6,14.6,-14)],(0,0,-1),(.8,.78,.74))
oc.hueco(1.9,8.9,8.28,.62,.72,(0,0),(0,0,1)); oc.hueco(-1.9,2.6,7.65,.7,1.3,(1,1),(0,0,1)); [oc.hueco(q[0],y,q[1],.95,1.3,c9,(-.95,0,.32)) for q,y,c9 in(((-5.0,3.2),5.7,(1,1)),((-8.4,-7.6),5.8,(0,1)))]; [oc.hueco(q[0],y,q[1],1.0,1.4,c9,(.87,0,.5)) for q,y,c9 in(((6.9,3.95),5.8,(1,0)),((6.55,3.7),2.7,(3,0)))]
tapia([(-22.6,317.2),(-23.6,321.4)],1.0,.7); tapia([(-22.6,317.2),(-20.0,321.8),(-18.4,326.0)],.55,.6)
farola((-28.9,320.6),g_((-28.9,320.6)),0,.9)
for (ob,l) in((Obra((-12.0,310.4),(-.72,-.35)),14.),):          # el paredón de la izquierda
    ob.y=g_(ob.c); prisma(ob,[(-7,0),(9,0),(9,-5),(-7,-5)],-3,8.2,'mampo',(.70,.70,.67),'losa'); ob.pol('madera',[(-7.4,8.6,.9),(9.4,8.6,.9),(9.4,10.6,-5.2),(-7.4,10.6,-5.2)],(0,1,.4),(.5,.48,.46)); ob.pol('madera',[(-7.4,8.45,.9),(9.4,8.45,.9),(9.4,10.4,-5.2),(-7.4,10.4,-5.2)],(0,-1,0),(.22,.22,.22))
o6=Obra((-47.5,318),(1,-.22)); o6.y=g_((-41,318)); cuerpo(o6,-9,9,-8,0,-3,7.4,3.6,'x','yeso',(.86,.82,.76),'teja',(.8,.78,.76),((2.7,.45),(5.1,.45)),.8,sem=12)
for x,y in((-6,3.4),(-1.5,3.4),(4.,3.4),(-4,5.7),(2.,5.7),(6.5,5.7)): V(o6,x,y,.45 if y<5 else .9,.95,1.35,'d')
[o6.caja('madera',x-.09,x+.09,2.7,7.4,.86,.98,(.45,.42,.38),'lrf') for x in(-8.9,-5,-1,3,7,8.9)]; P_(o6,-3,0,1.2,2.2,(3,2)); P_(o6,5,0,1.2,2.2,(0,2))
# ---- foto 3: la casa de la esquina entre dos cuestas, con la tiendecilla en la punta y la farola delante
q3=np.array([74.,616.]); ez3=np.array([-.65,-.76]); o=Obra(q3,ez3); o.y=g_(q3)+.1
prisma(o,[(-2.3,0),(2.6,.5),(3.6,-1.2),(3.8,-6),(-4.4,-6),(-3.6,-1.4)],-3,3.5,'yeso',(.80,.77,.71)); ap=(.1,6.3,-3.4); pr=[(-2.8,.6),(3.0,1.1),(4.3,-1.2),(4.5,-6),(-5.0,-6),(-4.2,-1.4)]
for i in range(5):
    if i==3: continue
    a,b=pr[i],pr[i+1] if i<5 else pr[0]; m=((a[0]+b[0])/2-ap[0],(a[1]+b[1])/2-ap[2]); o.pol('teja',[(a[0],3.25,a[1]),(b[0],3.25,b[1]),ap],(m[0],2.4,m[1]),(.95,.92,.90))
o.pol('teja',[(pr[5][0],3.25,pr[5][1]),(pr[0][0],3.25,pr[0][1]),ap],(-2,2.4,.8),(.95,.92,.90)); [o.pol('madera',[(a[0],3.0,a[1]),(b[0],3.0,b[1]),(b[0],3.3,b[1]),(a[0],3.3,a[1])],(((a[0]+b[0])/2),0,((a[1]+b[1])/2+3)),(.42,.40,.38)) for a,b in zip(pr,pr[1:]+pr[:1])]
V(o,.3,1.15,.28,1.35,1.55,'d'); o.caja('madera',-.9,1.7,3.3,3.95,1.05,1.12,(.3,.3,.3),'lrfbtd'); cartel(o,.4,3.32,1.06,2.5,5,al=.62); o.caja('madera',1.6,2.7,.75,.85,.6,1.4,(.6,.56,.5),'lrfbtd')
B3=[(-1.2,7.4,-16,-5.6,11.8,5.4,'z','yeso',(.52,.50,.47),()),(-10.5,-1.2,-15,-6.2,10.4,5.6,'x','yeso',(.56,.54,.51),((3.4,.45),(6.8,.5)))]
for k,(x0,x1,z0,z1,ya,al,ej,ma,ti,vu) in enumerate(B3): cuerpo(o,x0,x1,z0,z1,-5,ya,al,ej,ma,ti,'teja',(.72,.68,.66),vu,.4,sem=20+k)
chim(o,-5.6,-10.6,13.5,18.6,4.6,1.5,5,'ladri',(.50,.48,.46)); chim(o,7.0,-13,9,17.2,1.7,1.4,3,'ladri',(.5,.48,.46)); zocalo(o,-1.2,7.4,-5.6,11.6,.2,.12,(.4,.4,.4),'madera')
V(o,3.1,12.6,-5.6,1.15,1.45,'v'); V(o,3.2,8.2,-5.6,1.2,1.7,'d'); V(o,.4,5.6,-5.6,.9,1.3,'b')
o.pone('mirador_a',-6.6,7.3,-5.2,0,1.0); V(o,-3.2,7.6,-5.25,1.2,1.6,'a'); V(o,-9.2,7.6,-5.25,1.0,1.6,'d'); o.pone('mirador_a',-3.5,3.9,-5.75,0,.95); V(o,-7.4,4.1,-5.75,1.3,1.75,'a'); cuart(o,-7.6,.9,-6.2,2.2,1.5,False,(0,0,1),(.35,.34,.33)); P_(o,-4.6,-6.2,1.1,2.2,(0,2)); o.caja('madera',-10.7,-1.2,2.9,3.15,-6.3,-5.5,(.36,.35,.34),'lrfbtd')
cuerpo(o,-19.5,-10.5,-15,-7.4,-7,7.6,4.2,'x','yeso',(.60,.58,.55),'teja',(.72,.68,.66),((1.6,.4),(4.8,.4)),.4,sem=23); [V(o,x,y,-7.0 if y<4 else -6.6,1.2,1.6,t) for x,y,t in((-17.5,2.2,'a'),(-13,2.2,'d'),(-17.5,5.3,'b'),(-13,5.3,'a'))]
farola(o.p2(1.9,3.6),g_(o.p2(1.9,3.6)),0,1.05); tapia([o.p2(-1.0,2.0),o.p2(1.2,2.6),o.p2(3.0,2.0),o.p2(4.6,.0)],.75,.5)
# ---- foto 6: la escalera estrecha entre dos casas altas
def alta(o,x0,x1,z0,z1,h,n,tin,xs,puerta=None,sem=0,lat=()):
    o.caja('yeso',x0,x1,-4,h,z0,z1,tin,'lrfb'); hp=(h-3.6)/(n-1); ti2=np.array(tin)*.92; macizo(o.base(x0,x1,z0,z1),o.y+h); marca(o.base(x0-.3,x1+.3,z0,z1+.3)); r=np.random.default_rng(sem)
    for k in range(n): y=3.6+hp*k; o.caja('sillar',x0-.22,x1+.22,y-.32,y,z0-.2,z1+.22,ti2*1.15,'lrfbtd'); o.caja('sillar',x0-.12,x1+.12,y-.52,y-.32,z0-.1,z1+.12,ti2*.8,'lrfbtd')
    for x in(x0+.35,x1-.35): o.caja('yeso',x-.35,x+.35,0,h-.4,z1,z1+.14,ti2*1.1,'lrf')
    for k in range(n-1):
        y=3.6+hp*k+.35
        for x in xs: V(o,x,y,z1,1.15,hp*.66,['a','d','v'][r.integers(3)]); o.caja('madera',x-.75,x+.75,y+.02,y+.62,z1+.10,z1+.16,(.16,.16,.17),'lrft') if k else None; o.caja('sillar',x-.85,x+.85,y+hp*.66+.05,y+hp*.66+.28,z1,z1+.20,ti2*1.2,'lrfbtd')
        for sx,zz in lat: V(o,x1 if sx>0 else x0,y,zz,1.0,hp*.62,['a','b','d'][r.integers(3)],(sx,0,0))
    if puerta is not None: P_(o,puerta,z1,1.9,2.9,(0,2)); o.caja('sillar',puerta-1.3,puerta+1.3,3.0,3.25,z1,z1+.25,ti2*1.2,'lrfbtd')
    o.caja('pizarra',x0+.2,x1-.2,h,h+1.7,z0+.3,z1-.5,(.6,.6,.62),'lrfbt',5.); chim(o,(x0+x1)/2+1.2,z0+1.6,h,h+3.2,2.6,.9,5,'ladri',LAD_)
y6=float(M.y(M.sd(60,650))); o=Obra((60,651.5),(0,-1),y6-.4); alta(o,-14.1,-3.55,-12,0,13.8,4,(.62,.60,.56),(-9.0,-12.6) if False else (-6.6,-11.6),-6.6,1,((1,-4.),)); alta(o,3.55,13.4,-12,0,12.2,4,(.70,.68,.63),(6.4,11.2),7.0,2,((-1,-4.),)); alta(o,13.4,22,-9,4.5,13.0,4,(.60,.58,.55),(15.8,19.6),None,4,((-1,2.6),)); alta(o,-24.5,-14.6,-9,3.5,15.2,4,(.58,.56,.53),(-17,-21.8),None,3,((1,1.4),)); 
# ---- foto 4: la plaza de la cruz, con la casa del piñón escalonado y sus cajones volados, y la torrecilla redonda
ez4=np.array([-.86,-.51]); q4=np.array([76.,811.5]); o=Obra(q4,ez4); o.y=46.5
ad('cruz',(67.2,799.6),46.45,.4,.70); redondo(67.2,799.6,2.5,50); marca([(62,796),(71,796),(71,805),(62,805)])
al4=11.4; o.caja('sillar',-4,7.4,-4,al4,-11,0,(.78,.76,.72),'lrfb'); macizo(o.base(-4,7.4,-11,0),46.5+al4); marca(o.base(-4.5,16,-12,2)); tejado(o,-3.6,7.0,al4,al4+6.6,-11,-.45,'pizarra',(.75,.75,.76),'z',np.random.default_rng(3),0,.05); n=7; mx=1.7
for k in range(n):
    hw9=5.7*(1-k/n); o.caja('sillar',mx-hw9,mx+hw9,al4+6.6*k/n-.02,al4+6.6*(k+1)/n+.35,-.6,0,(.78,.76,.72),'lrfbt'); o.caja('sillar',mx-hw9-.05,mx+hw9+.05,al4+6.6*(k+1)/n+.35,al4+6.6*(k+1)/n+.47,-.68,.08,(1.,.98,.92),'lrfbtd')
chim(o,-3.0,-1.6,al4,al4+8.6,1.9,1.5,3,'mampo',(.7,.68,.66)); V(o,1.0,11.0,0,1.5,1.8,'d'); V(o,-2.6,8.4,0,.8,1.2,'a'); V(o,-2.4,4.2,0,.7,1.1,'a'); [V(o,x,y,0,.62,.95,'d') for x,y in((-.2,15.),(3.4,15.),(6.6,12.0),(6.7,8.6))]
o.caja('yeso',.6,6.2,4.2,8.4,0,1.5,(1.02,1.0,.94),'lrfd'); o.pol('pizarra',[(.3,8.3,1.95),(6.5,8.3,1.95),(5.9,10.2,.02),(.9,10.2,.02)],(0,1,1),(.8,.8,.82)); [o.pol('pizarra',[(a,8.3,1.95),(a,8.3,0),(b,10.2,.02)],(s9,.6,0),(.7,.7,.72)) for a,b,s9 in((.3,.9,-1),(6.5,5.9,1))]; o.caja('madera',.55,6.25,6.15,6.35,0,1.56,(.5,.48,.45),'lrf'); [V(o,x,y,1.5,1.0,1.35,t) for x,y,t in((3.0,6.6,'a'),(5.4,6.7,'d'),(2.9,4.5,'a'),(5.4,4.6,'v'))]
[o.pol('madera',[(x-.1,3.2,.05),(x+.1,3.2,.05),(x+.1,4.2,1.4),(x-.1,4.2,1.4)],(0,-1,1),(.4,.38,.36)) for x in(1.,3.4,5.8)]
o.caja('mampo',7.4,14.5,-4,8.6,-9,-1.2,(.70,.68,.64),'lrfb'); macizo(o.base(7.4,14.5,-9,-1.2),46.5+8.6); tejado(o,7.4,14.5,8.6,12.4,-9,-1.2,'teja',(.7,.68,.66),'z',np.random.default_rng(5),0,.3); o.pol('yeso',[(7.4,8.6,-1.15),(14.5,8.6,-1.15),(10.9,12.3,-1.15)],(0,0,1),(.9,.88,.82)); o.caja('yeso',10.2,14.6,4.6,8.6,-1.2,.1,(1.0,.98,.92),'lrfd'); V(o,12.4,5.6,.1,1.1,1.5,'d'); V(o,8.8,5.0,-1.2,.8,1.4,'a'); o.pol('madera',[(8.0,3.0,1.3),(14.6,3.0,1.3),(14.6,4.3,-1.1),(8.0,4.3,-1.1)],(0,1,1),(.8,.76,.7)); o.pol('madera',[(8.0,2.9,1.3),(14.6,2.9,1.3),(14.6,4.2,-1.1),(8.0,4.2,-1.1)],(0,-1,-1),(.3,.3,.3)); cuart(o,12.6,.8,-1.2,2.6,1.6); P_(o,9.6,-1.2,1.1,2.3,(3,2)); cartel(o,-1.2,6.6,.25,2.6,2,al=.9)
for i in range(5): o.caja('losa',-3.4+.5*i,-1.2,-1,.24*(i+1),.2,1.7,(.9,.88,.84),'lrft')
o.caja('sillar',-1.2,-.7,-1,1.9,0,2.0,(.9,.88,.84),'lrft'); tubo_(o,-8.4,-3.2,-3,9.6,2.9,'yeso',(.92,.90,.85),2.7,12); tubo_(o,-8.4,-3.2,9.5,9.9,3.05,'sillar',(.6,.6,.58),3.05,12); tubo_(o,-8.4,-3.2,9.8,14.6,3.2,'pizarra',(.78,.78,.8),.05,12); c9=o.p2(-8.4,-3.2); redondo(c9[0],c9[1],3.,56); marca(o.base(-12,-4,-7,1)); [o.hueco(-8.4+2.95*math.sin(a),y,-3.2+2.95*math.cos(a),.8,1.2,(0,0),(math.sin(a),0,math.cos(a))) for a,y in((.35,6.2),(-.4,3.0),(.5,1.2))]
o.caja('mampo',-17,-10.9,-4,8.4,-6,1.2,(.74,.72,.68),'lrfb'); macizo(o.base(-17,-10.9,-6,1.2),46.5+8); marca(o.base(-17,-10,-7,1.5)); tejado(o,-17,-10.9,8.4,12,-6,1.2,'pizarra',(.7,.7,.72),'x',np.random.default_rng(8),0,.3); [o.pol('mampo',[(q,8.4,-6),(q,8.4,1.2),(q,11.9,-2.4)],(s9,0,0),(.74,.72,.68)) for q,s9 in((-17,-1),(-10.9,1))]; cuart(o,-13.6,.9,1.2,3.0,1.8); V(o,-13.6,5.0,1.2,1.1,1.8,'a'); zocalo(o,-17,-10.9,1.2,3.6)
# ---- foto 1: la fila de hastiales que va a dar a la puerta de los dos ojos
sF=M.sd(36,970); FR=[]          # (ancho, fondo, retranqueo)
def casa_f(a,w,d=8.,re=0.):
    c=M.sl(a+w/2,M.an+.7+re+d/2); t=M.tg(a+w/2); ez=np.array([-t[1],t[0]]); ez=ez if ez@(M.en(a+w/2)-c)>0 else -ez; o=Obra(c,ez); gs=[g_(o.p2(x,d/2+1)) for x in(-w/2,w/2)]; o.y=max(gs)-.1; return o,d/2
a=sF
o,f=casa_f(a,8.6); cuerpo(o,-4.3,4.3,-f,f,-5,6.4,4.4,'x','ladri',(.80,.77,.74),'pizarra',(.66,.64,.62),sem=31); V(o,-1.2,3.7,f,1.5,2.1,'a'); cuart(o,-.9,.8,f,3.4,2.0); P_(o,-3.3,f,1.1,2.3,(3,2)); P_(o,3.2,f,1.1,2.4,(0,2)); zocalo(o,-4.3,4.3,f,3.0,.3,.16,(.5,.48,.46),'madera'); chim(o,3.2,-.8,8,14.5,2.6,1.4,4); a+=8.7
o,f=casa_f(a,5.0); z=cuerpo(o,-2.5,2.5,-f,f,-5,8.6,4.6,'z','yeso',(1.02,1.,.94),'pizarra',(.66,.64,.62),((2.7,.5),(5.6,.25)),.3,sem=32); V(o,.2,3.5,f+.5,1.3,1.75,'d'); V(o,.2,6.5,z,1.15,1.5,'d'); cuart(o,-.3,.7,f,2.9,1.55); P_(o,1.9,f,.8,2.1,(0,2)); a+=5.0
o,f=casa_f(a,3.8,8.,.1); z=cuerpo(o,-1.9,1.9,-f,f,-5,6.6,3.8,'z','yeso',(1.05,1.02,.96),'pizarra',(.62,.60,.58),((2.6,.45),),.28,sem=33); V(o,.1,5.0,z,.8,1.2,'a'); V(o,.2,3.0,z,.9,1.4,'d'); cuart(o,-.2,.75,f,2.3,1.5); q9=o.P(-1.2,3.4,z); o.pol('madera',[(-1.25,3.3,z),(-1.05,3.3,z),(2.9,7.0,z+3.4),(2.75,7.1,z+3.4)],(0,1,0),(.3,.28,.26),dob=True); chim(o,1.3,-2.6,7,13.6,2.2,1.6,2); a+=3.8
o,f=casa_f(a,5.4,8.,.0); cuerpo(o,-2.7,2.7,-f,f,-5,5.2,4.0,'x','yeso',(.98,.95,.90),'teja',(.8,.76,.74),((2.6,.3),),.4,sem=34); o.hueco(-.2,3.1,f+.3,1.9,1.5,(0,1)); P_(o,-1.9,f,1.,2.1,(0,2)); cuart(o,.9,.8,f,2.1,1.4); a+=5.4
o,f=casa_f(a,6.0,9.,-.3); z9=f          # el portalón apuntado
k9=[(-q,y) for q,y in [(2.05*(1-(k/6)**1.7),2.6+3.8*math.sin(k/6*math.pi/2)) for k in range(7)]]; k9=k9+[(-x,y) for x,y in k9[::-1][1:]]; cuerpo(o,-3.,3.,-f,f-1.2,-5,9.4,5.0,'z','sillar',(.70,.68,.64),'teja',(.82,.78,.76),(),.45,sem=35)
for (x0,y0),(x1,y1) in zip(k9[:-1],k9[1:]): o.pol('sillar',[(x0,y0,f),(x1,y1,f),(x1,9.4,f),(x0,9.4,f)],(0,0,1),(.72,.70,.66)); e9=((x0+x1)/2,(y0+y1)/2-2.6); o.pol('sillar',[(x0,y0,f-1.2),(x1,y1,f-1.2),(x1,y1,f),(x0,y0,f)],(-e9[0],-max(.1,e9[1]),0),(.38,.37,.35)); [o.pol('sillar',[(x0*k1,y0+.0*k1,f+.05+j*.05),(x1*k1,y1,f+.05+j*.05),(x1*(k1+.09),y1+.2,f+.05+j*.05),(x0*(k1+.09),y0+.2,f+.05+j*.05)],(0,0,1),np.array((1.,.97,.9))*(1-.12*j)) for j,k1 in enumerate((1.02,1.14,1.26))]
for s9 in(-1,1): o.caja('sillar',*sorted((s9*2.05,s9*3.)),-5,9.4,f-1.25,f,(.72,.70,.66),'lrf'); tubo_(o,s9*2.25,f+.05,-.5,2.7,.18,'sillar',(1.,.97,.9),.18,6)
o.pol('madera',[(-2.05,-.5,f-1.18),(2.05,-.5,f-1.18),(2.05,2.6,f-1.18),(0,6.4,f-1.18),(-2.05,2.6,f-1.18)],(0,0,1),(.24,.23,.22)); o.pol('madera',[(-3.3,9.4,f),(3.3,9.4,f),(0,14.3,f)],(0,0,1),(.55,.52,.48)); V(o,0,9.6,f,1.5,1.9,'v'); cartel(o,.2,7.4,f,4.4,2,al=1.2); tejado(o,-3.,3.,9.4,14.4,f-1.6,f+.1,'teja',(.82,.78,.76),'z',np.random.default_rng(4),0,.45); macizo(o.base(-3,3,-f,f),o.y+11); a+=6.1
o,f=casa_f(a,11.,8.,.1); cuerpo(o,-5.5,5.5,-f,f,-5,5.6,3.8,'x','yeso',(1.02,1.0,.94),'teja',(.76,.73,.70),((2.7,.28),),.5,sem=36); [o.pone('mirador_a',x,3.0,f+.26,0,.82) for x in(-3.4,.3,3.9)]; [cuart(o,x,.75,f,2.2,1.55) for x in(-4.,.2,4.2)]; [P_(o,x,f,1.,2.1,(0,2)) for x in(-1.9,2.2)]; chim(o,-4.7,-1.,6.6,12.4,1.6,1.4,3); a+=11.
o,f=casa_f(a,9.,8.5,.3); cuerpo(o,-4.5,4.5,-f,f,-5,9.6,3.0,'x','ladri',(.66,.63,.60),'pizarra',(.62,.60,.58),sem=37); [V(o,x,y,f,1.1,1.8,t) for x in(-2.9,0,2.9) for y,t in((3.8,'a'),(6.9,'d'))]; cuart(o,-2.6,.8,f,2.6,1.8); P_(o,.6,f,1.1,2.3,(2,2)); chim(o,1.5,-.5,10,17.4,4.2,1.6,5); zocalo(o,-4.5,4.5,f,9.3,.3,.2,(.6,.58,.55)); a+=9.
FILA1=(sF-1,a+1)
# ---- foto 8: las casas metidas en el mar, el pretil con líquenes y la barca colgada
o=Obra((-222,334),(.20,-1),.0); 
cuerpo(o,-1.6,8.2,-14,0,-8,6.6,4.3,'z','mampo',(.66,.65,.60),'pizarra',(.62,.62,.64),sem=41,alero=.15); cuerpo(o,-1.6,13.5,-14.2,-5.,-8,7.8,4.6,'x','mampo',(.62,.60,.56),'pizarra',(.60,.60,.62),sem=42,alero=.2)
V(o,3.0,4.0,0,1.25,1.7,'v'); [V(o,x,y,-5.,1.2,1.6,t) for x,y,t in((9.4,5.2,'v'),(12.2,5.2,'v'),(9.6,2.2,'a'))]; P_(o,11.8,-5.,1.5,2.4,(0,2),y=.6)
[chim(o,x,-9.6,10.5,14.6,2.0,1.4,2,'mampo',(.70,.68,.62)) for x in(-.4,12.6)]; chim(o,5.,-13,9,14.2,1.8,1.2,4,'mampo',(.6,.58,.54))
prisma(o,[(13.5,-3.6),(23.5,-3.0),(23.5,-13),(13.5,-13)],-8,4.6,'mampo',(.58,.57,.53),'losa'); cuerpo(o,23.5,32,-13,1.0,-8,5.4,4.4,'z','mampo',(.62,.61,.57),'pizarra',(.60,.60,.62),sem=43,alero=.15); [o.hueco(x,2.6,1.0,.9,2.3,(0,1)) for x in(26.4,29.2)]; P_(o,21.4,-3.05,1.8,2.7,(3,2),y=-.4)
o.caja('mampo',16.5,17.6,-8,3.2,-3.4,6.5,(.55,.55,.52),'lrft'); [o.caja('losa',8.6,16.4,-8,1.9-.35*i,-4.9+1.5*i,-3.3+1.5*i,(.62,.62,.60),'lrft') for i in range(7)]; q9=o.p2(14.6,-1.8); ad('barca',q9,1.6,o.yaw,.62)
[o.pol('liso',[(6.0+math.cos(b)*r9_,1.9+math.sin(b)*r9_,.09) for b,r9_ in((k*TAU/12,.62),((k+1)*TAU/12,.62),((k+1)*TAU/12,.36),(k*TAU/12,.36))],(0,0,1),(1.3,1.25,1.2) if k%3 else (.85,.16,.12)) for k in range(12)]

L1_=D_['L1']; sm=L1_.sd(-122,163); tapia([L1_.sl(s,-(L1_.an+.9)) for s in np.arange(sm,L1_.sd(-207,359),4.)],1.05,.8,'mampo',(.72,.72,.66),True,(1.05,1.04,.94)); tapia([L1_.sl(s,-(L1_.an+.9)) for s in np.arange(L1_.sd(-204.5,370),L1_.sd(-176,434),4.)],1.05,.8,'mampo',(.72,.72,.66),True,(1.05,1.04,.94))
# la casa que cierra el muelle por la izquierda (en la foto, la última al fondo)
o=Obra(L1_.sl(L1_.sd(-205,365),9.5),(-1,.0)); o.y=g_(L1_.en(L1_.sd(-205,365))); cuerpo(o,-6,6,-5,4.,-3,5.6,4.,'x','yeso',(1.05,1.03,.97),'pizarra',(.62,.62,.64),sem=44); [V(o,x,3.4,4.,1.1,1.5,'a') for x in(-3.5,0,3.5)]; [chim(o,x,-.5,8.4,11.6,1.5,1.,2,'mampo',(.7,.68,.62)) for x in(-5.2,5.2)]

for a in((0,212,1,7.5,8,4,'torre',11),(0,440,-1,7.5,8,4,'torre',12),(0,540,1,7.5,8,4,'alero',13),(1,150,1,7.5,8,3,'alero',14),(1,440,1,7.5,8,4,'hastial',15),(2,150,-1,7,8,3,'hastial',16),(2,360,1,7,8,4,'torre',17),(4,150,-1,7,8,3,'hastial',18),(4,340,1,7.5,8,4,'alero',19),(5,150,1,7.5,8,4,'torre',20),(5,380,-1,7.5,8,4,'alero',21),(3,90,1,7,7.5,3,'hastial',22),(3,200,-1,7,7.5,4,'torre',23)): casa_cae(*a)
print('no caben',CAEN_NO)
# ================================================================ el pueblo: casas a los dos lados de cada calle y barrios apilados detrás
def fila(ci,s0,s1,lados=(1,-1),alto=(3,5),sep=.0,est=None,sem=0,an=None,prof=(8,11)):
    c=TODOS[ci]; an=an or c.an
    for lado in lados:
        s=s0+rg.uniform(0,3)
        while s<s1:
            w=rg.uniform(4.2,8.8); d=rg.uniform(*prof); p=c.sl(s+w/2,lado*(an+.75+rg.uniform(0,.9)+d/2)); ez=c.tg(s+w/2); a9=rg.normal(0,.05); ez=np.array([ez[0]*math.cos(a9)-ez[1]*math.sin(a9),ez[0]*math.sin(a9)+ez[1]*math.cos(a9)]); ez=np.array([ez[1],-ez[0]])*-lado; po=Obra(p,ez).base(-w/2,w/2,-d/2+.3,d/2-.3)
            if libre(po) and sB(SUELO,np.array(po)).min()>1.: 
                n=int(rg.integers(alto[0],alto[1]+1)); e=est or ('torre' if n>=4 and rg.random()<.62 else None); ro=None
                if rg.random()<.20: ro=ROT[0]%8; ROT[0]+=1
                casa(p,ez,w,d,n,e,rot=ro); s+=w+sep+(rg.uniform(.0,.5) if rg.random()<.8 else rg.uniform(1.5,3.))
            else: s+=2.
fila(0,60,ESC[0]-14,alto=(2,4)); fila(0,ESC[0]+13,ESC[1],alto=(4,5),an=3.6,est='torre'); fila(0,ESC[1]+4,NAVE[0]-14,alto=(3,4)); fila(0,NAVE[1]+10,M.sd(88,1086),(1,),alto=(2,4)); fila(0,sF+46,M.sd(88,1086),(-1,),alto=(2,3)); tapia([M.sl(s,-(M.an+1.2)) for s in np.arange(sF+26,sF+44,4.)],1.1,.6)
for k,(c0,c1,h) in {2:(12,16,(2,4)),3:(12,14,(2,4)),4:(14,20,(2,4))}.items(): fila(k,c0,TODOS[k].fin-c1,alto=h)
fila(5,16,TODOS[5].fin-16,(1,)); fila(5,46,TODOS[5].fin-16,(-1,),alto=(2,4)); fila(1,30,sm-30,alto=(2,3)); fila(1,sm-20,TODOS[1].fin-20,(1,),alto=(2,3)); fila(1,L1_.sd(-196,400),TODOS[1].fin-20,(-1,),alto=(2,3))
fila(6,285,560,alto=(2,2),sep=5.,est='alero',prof=(6,7)); fila(7,330,520,(1,),alto=(2,2),sep=30.,est='ruina',prof=(6,7)); fila(0,M.sd(60,1850),M.sd(160,2085),alto=(2,2),sep=34.,est='ruina',prof=(7,8)); fila(8,60,250,alto=(2,2),sep=40.,est='alero',prof=(6,7))
CIU=np.minimum.reduce([ds[0][0]*1.]+[TODOS[k].rejilla(0,TODOS[k].fin)[0] for k in(1,2,3,4,5)]); CIU=np.where((GZ>120)&(GZ<1095),CIU,999)
0; marca([(20,962),(30,962),(52,1010),(30,1010)])
nb=0
for k in range(5200):          # los de detrás, apilados ladera arriba
    x,z=rg.uniform(-250,262),rg.uniform(140,1080); q=float(sB(CIU,(x,z)))
    if not 10<q<74 or float(sB(DCO,(x,z)))<14: continue
    b=min(((np.hypot(*(TODOS[i].en(np.arange(0,TODOS[i].fin-10,6.))-[x,z]).T).min(),i) for i in range(6)))[1]; c=TODOS[b]; sg=c.sd(x,z); t=c.tg(sg); nn=np.array([t[1],-t[0]]); ez=nn*-np.sign((np.array([x,z])-c.en(sg))@nn); w,d=rg.uniform(4.6,8.6),rg.uniform(5.5,8.5); po=Obra((x,z),ez).base(-w/2-.4,w/2+.4,-d/2-.4,d/2+.4)
    if libre(po) and sB(SUELO,np.array(po)).min()>2: casa((x,z),ez,w,d,int(rg.integers(2,5)),['hastial','alero'][int(rg.integers(2))],tosca=True); nb+=1
print('casas',CASAS[0],'detrás',nb)
# ---- escalinata grande: peldaños de verdad, pretiles y farolas
o0=None; n=int((M.y(ESC[1])-M.y(ESC[0]))/.42); sv=np.linspace(ESC[0],ESC[1],n+1); W_=3.2
for a,b in zip(sv[:-1],sv[1:]):
    p,q=M.sl(a,W_),M.sl(a,-W_); p1,q1=M.sl(b,W_),M.sl(b,-W_); y0,y1=float(M.y(a)),float(M.y(b)); t=M.tg(a); k=.80+.2*((a*7.3)%1)
    mete('losa',[(p[0],y0-.05,p[1]),(q[0],y0-.05,q[1]),(q[0],y1,q[1]),(p[0],y1,p[1])],np.tile([-t[0],.5,-t[1]],(4,1)),[(0,.1),(3.5,.1),(3.5,0),(0,0)],[1.5*k]*3,[[0,1,2],[0,2,3]]); mete('losa',[(p[0],y1,p[1]),(q[0],y1,q[1]),(q1[0],y1,q1[1]),(p1[0],y1,p1[1])],np.tile([0,1.,0],(4,1)),[(0,a/5),(3.5,a/5),(3.5,b/5),(0,b/5)],[2.6*k]*3,[[0,1,2],[0,2,3]])
def murete(c,s0,s1,l,al=1.1,g=.5,nom='mampo',tin=(1,1,1),paso=5.,sol=True,yf=None,tapa=(1.2,1.18,1.1),ru=0.):          # pretil o muro que sigue el camino
    sv=np.linspace(s0,s1,max(2,int((s1-s0)/paso)+1)); r=np.random.default_rng(int(abs(s0)*7+abs(l)*13)%9999)
    for a,b in zip(sv[:-1],sv[1:]):
        if ru and r.random()<ru: continue
        p,q=c.sl(a,l),c.sl(b,l); e=q-p; o=Obra((p+q)/2,(e[1],-e[0])); L=np.hypot(*e)/2+.02; ya,yb=(g_(p),g_(q)) if yf is None else (yf(a),yf(b)); o.y=0; ya,yb=(yb,ya) if (o.p2(1,0)-o.p2(0,0))@e<0 else (ya,yb)
        for z,no in((g/2,(0,0,1)),(-g/2,(0,0,-1))): o.pol(nom,[(-L,ya-1.2,z),(L,yb-1.2,z),(L,yb+al,z),(-L,ya+al,z)],no,tin)
        o.pol(nom,[(-L,ya+al,-g/2-.04),(L,yb+al,-g/2-.04),(L,yb+al,g/2+.04),(-L,ya+al,g/2+.04)],(0,1,0),tapa)
        if sol: macizo(o.base(-L,L,-g/2-.1,g/2+.1),max(ya,yb)+al)
for l in(3.35,-3.35): murete(M,ESC[0]+11.5,ESC[1],l,.9,.35,'sillar')
for s in np.arange(ESC[0]+4,ESC[1]+4,19.):
    for l in((3.0,) if int(s/19)%2 else (-3.0,)): farola(M.sl(s,l),float(M.y(s)),0,1.)
for c,a,b,w9 in((D_['H3'],2,D_['H3'].fin-6,.75),(M,M.sd(-29,309),M.sd(-12,432),.7),(D_['H1'],8,D_['H1'].fin-6,.65),(D_['H2'],14,D_['H2'].fin-10,.7)):
    sv=np.arange(a,b,1.6)
    for i,(s0,s1) in enumerate(zip(sv[:-1],sv[1:])):
        q=[c.sl(s0+.05,w9),c.sl(s0+.05,-w9),c.sl(s1-.05,-w9),c.sl(s1-.05,w9)]; k=.72+.3*((i*7.31)%1); mete('losa',[(p[0],g_(p)+.07,p[1]) for p in q],np.tile([0,1.,0],(4,1)),[(0,i*.32),(.3,i*.32),(.3,i*.32+.3),(0,i*.32+.3)],[k]*3,[[0,1,2],[0,2,3]])
        if c is D_['H3'] and i%4==0: q=[c.sl(s0-.12,3.3),c.sl(s0-.12,-3.3),c.sl(s0+.16,-3.3),c.sl(s0+.16,3.3)]; mete('losa',[(p[0],g_(p)+.10,p[1]) for p in q],np.tile([0,1.,0],(4,1)),[(0,0),(1.3,0),(1.3,.06),(0,.06)],[.55]*3,[[0,1,2],[0,2,3]])
# ---- plaza de la cruz y torre del reloj que se viene abajo
def torre_c(c,ez,w,al,nom,sem=0,cae=None,cruz=False,almenas=True):          # torre cuadrada con contrafuertes, huecos de campanas y remate
    global PRE; o=Obra(c,ez); f=w/2; o.y=min(g_(q) for q in o.base(-f,f,-f,f)); b0=5.; marca(o.base(-f-1,f+1,-f-1,f+1)); o.caja(nom,-f,f,-2,b0,-f,f,(.95,.93,.9),'lrfbt'); [o.caja(nom,sx*f-.7,sx*f+.7,-2,b0,sz*f-.7,sz*f+.7,(.85,.84,.82),'lrfbt') for sx in(-1,1) for sz in(-1,1)]; macizo(o.base(-f,f,-f,f),o.y+(b0 if cae else al)); PRE=cae or ''
    o.caja(nom,-f,f,b0,al,-f,f,(.95,.93,.9),'lrfb'); [o.caja(nom,sx*f-.6,sx*f+.6,b0,al*.8,sz*f-.6,sz*f+.6,(.85,.84,.82),'lrfbt') for sx in(-1,1) for sz in(-1,1)]
    for y in(b0,al*.45,al*.72,al): o.caja('sillar',-f-.22,f+.22,y-.2,y+.2,-f-.22,f+.22,(1.05,1.03,.98),'lrfbtd')
    for no in((0,0,1),(0,0,-1),(1,0,0),(-1,0,0)):
        t=np.array([no[2],0,-no[0]])
        for q in(-.24,.24): c_=t*q*w+np.array(no)*(f+.04); k=[(c_+t*(w*.09*math.cos(a))+[0,al*.80+al*.10+w*.12*math.sin(a),0]) for a in np.linspace(0,math.pi,7)]; o.pol('liso',[c_-t*w*.09+[0,al*.76,0],c_+t*w*.09+[0,al*.76,0]]+k,no,(.03,.03,.035))
        if not cruz: a=np.linspace(0,TAU,17)[:-1]; o.pol('liso',[t*math.cos(q)*w*.25+[0,al*.58+math.sin(q)*w*.25,0]+np.array(no)*(f+.10) for q in a],no,(.60,.58,.50)); o.pol('liso',[t*q[0]+[0,al*.58+q[1],0]+np.array(no)*(f+.13) for q in((-.10,0),(.10,0),(.05,w*.20),(-.05,w*.20))],no,(.03,.03,.03)); o.pol('liso',[t*q[0]+[0,al*.58+q[1],0]+np.array(no)*(f+.13) for q in((0,-.10),(0,.10),(w*.15,.0),(w*.15,-.06))],no,(.03,.03,.03))
    if almenas:
        for i in range(5):
            for sg in(-1,1): x=-f+w*(i+.5)/5; o.caja('sillar',x-w*.062,x+w*.062,al,al+1.3,*sorted((sg*f,sg*(f-.6))),(1,1,1),'lrfbt'); o.caja('sillar',*sorted((sg*f,sg*(f-.6))),al,al+1.3,x-w*.062,x+w*.062,(1,1,1),'lrfbt')
        o.pol('losa',[(-f,al,-f),(f,al,-f),(f,al,f),(-f,al,f)],(0,1,0),(.6,.6,.6))
    else:
        for no in((0,0,1),(0,0,-1),(1,0,0),(-1,0,0)): t=np.array([no[2],0,-no[0]]); o.pol('pizarra',[t*-f*1.06+np.array(no)*f*1.06+[0,al,0],t*f*1.06+np.array(no)*f*1.06+[0,al,0],[0,al+w*1.7,0]],np.array(no)+[0,.55,0],(1,1,1))
    PRE=''; return o
n=len(CAE); T1=np.array([41.,573.]); torre_c(T1,(1,-.05),7.,25.,'sillar',cae=f'cae{n}',almenas=False); e=np.array([1.,0.]); cae_('torre',(T1[0]+e[0]*3.5,18+5,T1[1]+e[1]*3.5),e,0,M.sd(*PLZ),[54,573,math.atan2(*e)+math.pi/2,13.,7.5,8.],alto=30.)
# ---- la catedral sin techo: se corre por la nave
def ojiva(w,h0,h1,n=6): return [(w*(1-(k/n)**1.7),h0+(h1-h0)*math.sin(k/n*math.pi/2)) for k in range(n+1)]
def muro_ojivas(o,x0,x1,n,al,z,g,nom,ho,rota=None,tin=(1,1,1),sol=True,tr=False):          # lienzo con arcos apuntados abiertos. ho = (medio ancho, arranque, clave, base)
    p=(x1-x0)/n; w,h0,h1,yb=ho
    for i in range(n):
        c=x0+p*(i+.5); a0=al if rota is None else rota(i/n); a1=al if rota is None else rota((i+1)/n); k=[(c-q,y) for q,y in ojiva(w,h0,h1)]; k=k+[(2*c-x,y) for x,y in k[::-1][1:]]
        for s_ in(1,-1):
            zz=z+s_*g/2; no=(0,0,s_)
            for a,b in((c-p/2,c-w),(c+w,c+p/2)): o.pol(nom,[(a,-1.5,zz),(b,-1.5,zz),(b,h0,zz),(a,h0,zz)],no,tin)
            if yb>-1: o.pol(nom,[(c-w,-1.5,zz),(c+w,-1.5,zz),(c+w,yb,zz),(c-w,yb,zz)],no,tin)
            pt=[(c-p/2,h0)]+k+[(c+p/2,h0)]
            for (a,b),(e,f_) in zip(pt[:-1],pt[1:]):
                t0,t1=a0+(a1-a0)*(a-c+p/2)/p,a0+(a1-a0)*(e-c+p/2)/p
                if e-a>.01: o.pol(nom,[(a,b,zz),(e,f_,zz),(e,max(t1,f_+.1),zz),(a,max(t0,b+.1),zz)],no,tin)
            for (a,b),(e,f_) in zip(k[:-1],k[1:]):          # moldura
                o.pol('sillar',[(a,b,zz+s_*.18),(e,f_,zz+s_*.18),(e+(e-c)*.10,f_+.35,zz+s_*.18),(a+(a-c)*.10,b+.35,zz+s_*.18)],no,np.array(tin)*1.25)
        ks=[(c-w,max(-1.5,yb))]+k+[(c+w,max(-1.5,yb))]
        for (a,b),(e,f_) in zip(ks[:-1],ks[1:]): m=np.array([c-(a+e)/2,h0-(b+f_)/2 if b>h0+.1 or f_>h0+.1 else 0.]); o.pol(nom,[(a,b,z-g/2),(e,f_,z-g/2),(e,f_,z+g/2),(a,b,z+g/2)],(m[0],m[1],0) if np.hypot(*m)>.01 else (0,-1,0),np.array(tin)*.62)
        if tr and yb>-1:          # tracería
            o.caja('sillar',c-.10,c+.10,yb,h0+(h1-h0)*.55,z-.12,z+.12,(1.1,1.08,1.),'lrfb'); 
        o.pol(nom,[(c-p/2,a0,z-g/2),(c+p/2,a1,z-g/2),(c+p/2,a1,z+g/2),(c-p/2,a0,z+g/2)],(0,1,0),np.array(tin)*1.1)
        if sol:
            for a,b in(((c-p/2,c-w),(c+w,c+p/2)) if yb<-1 else ((c-p/2,c+p/2),)): macizo(o.base(a,b,z-g/2,z+g/2),o.y+min(a0,a1))
CATe=Obra((34,900),(1,0),46.5); rz=np.random.default_rng(3); rota=lambda b,s:(lambda t:b-5.*abs(math.sin(t*7.1+s))-6.*ss(.55,1.,t)*(s>0))
# (x local = -z del mundo si ez=+x) lienzos a lo largo de la nave: arquería y, por fuera, el muro con ventanales
for lado in(1,-1):
    o=Obra((34,900),(lado,0),46.5); muro_ojivas(o,-48,48,6,17,11.6,1.5,'sillar',(5.6,6.4,12.2,-9),lambda t,l=lado:17-3.5*abs(math.sin(t*9+l))-(7*ss(.45,.8,t) if l>0 else 5*ss(.3,.0,t)),(1.02,1.,.95)); muro_ojivas(o,-48,48,8,15,17.6,1.1,'sillar',(2.4,6.5,11.,2.6),lambda t,l=lado:14.5-4*abs(math.sin(t*6+l*2)),(.88,.87,.84),tr=True)
    for i in range(7): x=-48+16*i; o.caja('sillar',x-.6,x+.6,-1.5,8.5,17.8,21.,(.9,.88,.85),'lrft'); o.pol('sillar',[(x-.6,8.5,21),(x+.6,8.5,21),(x+.6,13.5,17.8),(x-.6,13.5,17.8)],(0,.7,1),(1.1,1.08,1.)); macizo(o.base(x-.6,x+.6,17.8,21.),46.5+9); q=o.p2(x,10.4); 
    marca(o.base(-50,50,8,22))
for z,ez in((851,(0,-1)),(949,(0,1))):          # fachadas: portada ancha y rosetón
    o=Obra((34,z),ez,46.5); R0=8.8; k=[(-q,y) for q,y in ojiva(R0,5.,12.6,8)]; k=k+[(-x,y) for x,y in k[::-1][1:]]; perf=lambda x:22.-abs(x)*.42-(3.*abs(math.sin(x*.9)) if z>900 else 0)
    for sz in(1,-1):
        zz=sz*.9; pt=[(-18.6,5.)]+k+[(18.6,5.)]; [o.pol('sillar',[(a,-1.5,zz),(b,-1.5,zz),(b,5,zz),(a,5,zz)],(0,0,sz),(1,.98,.94)) for a,b in((-18.6,-R0),(R0,18.6))]
        for (a,b),(c,d) in zip(pt[:-1],pt[1:]):
            n_=max(1,int((c-a)/3)); 
            for q in range(n_): a_,c_=a+(c-a)*q/n_,a+(c-a)*(q+1)/n_; b_,d2=b+(d-b)*q/n_,b+(d-b)*(q+1)/n_; o.pol('sillar',[(a_,b_,zz),(c_,d2,zz),(c_,perf(c_),zz),(a_,perf(a_),zz)],(0,0,sz),(1,.98,.94))
        a=np.linspace(0,TAU,21)[:-1]; o.pol('liso',[(math.cos(q)*2.9,16.6+math.sin(q)*2.9,zz+sz*.05) for q in a],(0,0,sz),(.42,.45,.48))
        for q in range(8): e=q*TAU/8; d_=np.array([math.cos(e),math.sin(e)]); m=np.array([-d_[1],d_[0]])*.16; o.pol('sillar',[(d_[0]*.6-m[0],16.6+d_[1]*.6-m[1],zz+sz*.10),(d_[0]*2.9-m[0],16.6+d_[1]*2.9-m[1],zz+sz*.10),(d_[0]*2.9+m[0],16.6+d_[1]*2.9+m[1],zz+sz*.10),(d_[0]*.6+m[0],16.6+d_[1]*.6+m[1],zz+sz*.10)],(0,0,sz),(1.1,1.08,1.))
        for q in range(20): e,e2=a[q],a[q]+TAU/20; o.pol('sillar',[(math.cos(e)*2.8,16.6+math.sin(e)*2.8,zz+sz*.18),(math.cos(e2)*2.8,16.6+math.sin(e2)*2.8,zz+sz*.18),(math.cos(e2)*3.5,16.6+math.sin(e2)*3.5,zz+sz*.18),(math.cos(e)*3.5,16.6+math.sin(e)*3.5,zz+sz*.18)],(0,0,sz),(1.2,1.17,1.1))
        for j in(1,2,3):          # arquivoltas
            for (a_,b_),(c_,d2) in zip(k[:-1],k[1:]): f1,f2=1+.05*j,1+.05*j+.025; o.pol('sillar',[(a_*f1,b_+.25*j,zz+sz*(.1+.12*j)),(c_*f1,d2+.25*j,zz+sz*(.1+.12*j)),(c_*f2,d2+.25*j+.25,zz+sz*(.1+.12*j)),(a_*f2,b_+.25*j+.25,zz+sz*(.1+.12*j))],(0,0,sz),(1.2,1.17,1.1))
    ks=[(-R0,-1.5)]+k+[(R0,-1.5)]
    for (a,b),(c,d) in zip(ks[:-1],ks[1:]): o.pol('sillar',[(a,b,-.9),(c,d,-.9),(c,d,.9),(a,b,.9)],(-(a+c)/2,-(max(0,(b+d)/2-5)),0),(.6,.59,.56))
    xs_=np.linspace(-18.6,18.6,14); [o.pol('sillar',[(a,perf(a),-.9),(b,perf(b),-.9),(b,perf(b),.9),(a,perf(a),.9)],(0,1,0),(1.1,1.1,1.05)) for a,b in zip(xs_[:-1],xs_[1:])]
    for a,b in((-18.6,-R0),(R0,18.6)): macizo(o.base(a,b,-.9,.9),46.5+15)
    macizo(o.base(-R0,R0,-.9,.9),46.5+21,9.)
torre_c((9.5,846),(0,-1),9.,27.,'sillar',almenas=True); n=len(CAE); c=np.array([60.5,846.]); torre_c(c,(-.55,-1),9.,33.,'sillar',cae=f'cae{n}',almenas=False,cruz=True); e=np.array([-.55,-1])/np.hypot(.55,1); cae_('torre',(c[0]+e[0]*4.5,g_(c)+5,c[1]+e[1]*4.5),e,0,M.sd(*(c+e*22)),[c[0]+e[0]*24,c[1]+e[1]*24,math.atan2(*e)+math.pi/2,16.,8.,8.5],alto=42.)
for z in(866,898,930):
    for q in(1,-1): farola((34+q*9.6,z),46.5,0,.95)
# ---- la puerta del pueblo: dos ojos, torreones y almenas
s=M.sd(90,1098); o=Obra(M.en(s),M.tg(s)*-1,g_(M.en(s))); an,g=9.4,4.2
for a,b in((-15,-an),(-1.1,1.1),(an,15)): o.caja('sillar',a,b,-2,4.5,-g,g,(.95,.93,.9),'lrfb'); macizo(o.base(a,b,-g,g),o.y+17)
for a,b in((-an,-1.1),(1.1,an)): arco(o,a,b,4.5,8.2,-g,g,'sillar',(.95,.93,.9),cl=9.6); macizo(o.base(a,b,-g,g),o.y+17,8.)
for a,b in((-15,-an),(-1.1,1.1),(an,15)): o.caja('sillar',a,b,4.5,9.6,-g,g,(.95,.93,.9),'lrfb')
o.caja('sillar',-15.3,15.3,9.4,9.9,-g-.3,g+.3,(1.1,1.08,1.),'lrfbd'); o.caja('sillar',-15,15,9.9,16,-g,g,(.95,.93,.9),'lrfbt'); marca(o.base(-17,17,-6,6))
for i in range(12): x=-15+30*(i+.5)/12; [o.caja('sillar',x-.72,x+.72,16,17.5,*sorted((sg*g,sg*(g-.6))),(1,1,1),'lrfbt') for sg in(-1,1)]
for x in(-15,15):
    for z in(-g,g): p=o.p2(x,z); a=np.linspace(0,TAU,9); ro=[(1.9,8.5),(2.7,10.),(2.7,18.),(3.,18.),(3.,19.4)]; [mete('sillar',[(p[0]+math.cos(q)*r0,o.y+y0,p[1]+math.sin(q)*r0),(p[0]+math.cos(q2)*r0,o.y+y0,p[1]+math.sin(q2)*r0),(p[0]+math.cos(q2)*r1,o.y+y1,p[1]+math.sin(q2)*r1),(p[0]+math.cos(q)*r1,o.y+y1,p[1]+math.sin(q)*r1)],[(math.cos(k_),0,math.sin(k_)) for k_ in(q,q2,q2,q)],[(i/2.4,-y0/6),((i+1)/2.4,-y0/6),((i+1)/2.4,-y1/6),(i/2.4,-y1/6)],[1,.98,.94],[[0,1,2],[0,2,3]]) for i,(q,q2) in enumerate(zip(a[:-1],a[1:])) for (r0,y0),(r1,y1) in zip(ro[:-1],ro[1:])]; mete('sillar',[(p[0]+math.cos(q)*3,o.y+19.4,p[1]+math.sin(q)*3) for q in a[:-1]],np.tile([0,1.,0],(8,1)),[(math.cos(q),math.sin(q)) for q in a[:-1]],[.8]*3,[[0,i,i+1] for i in range(1,7)])
    for z,no,gi in((g,(0,0,1),0),(-g,(0,0,-1),math.pi)):
        for x2 in(-9,-3,3,9): o.hueco(x2,11.4,z,1.2,1.9,(1,1) if x2%2 else (1,0),no) if x>0 else None
for q in(-1,1): farola(o.p2(q*7.8,g+2.4),g_(o.p2(q*7.8,g+2.4)))
# ---- viaducto y puente del faro: vanos con arcos; unos cuantos se pueden caer
def puente(a,b,n,y_,fondo,caen,hw=9.2,g=2.4,tip='vano'):
    pas=(b-a)/n
    for i in range(n):
        global PRE; s=a+pas*(i+.5); o=Obra(M.en(s),(M.tg(s)[1],-M.tg(s)[0]),y_); L=pas/2; hu=0
        k=len(CAE); sg=1 if (o.p2(1,0)-o.p2(0,0))@M.tg(s)>0 else -1
        if i in caen: PRE=f'cae{k}'
        w=L-g/2; R_=min(w,9.5); pf=[(-w*math.cos(q),-2.2-R_+R_*math.sin(q)) for q in np.linspace(0,math.pi,11)]
        for z,no in((hw,(0,0,1)),(-hw,(0,0,-1))):
            pt=[(-L,-2.2-R_)]+pf+[(L,-2.2-R_)]
            for (p,q),(r,t) in zip(pt[:-1],pt[1:]):
                if r-p>.01: o.pol('sillar',[(p,q,z),(r,t,z),(r,-.2,z),(p,-.2,z)],no,(.95,.93,.9))
            o.caja('sillar',-L,L,-.3,.1,*sorted((z,z+no[2]*.45)),(1.1,1.08,1.),'lrfbtd'); o.caja('sillar',-L,L,.1,1.15,*sorted((z-no[2]*.05,z+no[2]*.40)),(.95,.93,.9),'lrfbt')
        for (p,q),(r,t) in zip(pf[:-1],pf[1:]): m=((p+r)/2,(q+t)/2+2.2+R_); o.pol('sillar',[(p,q,-hw),(r,t,-hw),(r,t,hw),(p,q,hw)],(-m[0],-m[1],0),(.5,.5,.48))
        o.pol('adoquin',[(-L-.06,0,-hw),(L+.06,0,-hw),(L+.06,0,hw),(-L-.06,0,hw)],(0,1,0),(.95,.95,.97)); PRE=''
        if i in caen: c=M.en(s); cae_(tip,(c[0],y_,c[1]),M.tg(s),0,s,[c[0],c[1],0,0,0,0],a=float(s-L),b=float(s+L),alto=20.)
    for i in range(n+1):          # pilas
        s=a+pas*i; c=M.en(s); o=Obra(c,(M.tg(s)[1],-M.tg(s)[0]),y_); f0=max(fondo,g_(c))-y_-3; y1=-2.2-R_
        o.caja('sillar',-g/2,g/2,y1-.1,y1+.35,-hw-.3,hw+.3,(1.1,1.08,1.),'lrfbtd'); Z=6
        for j in range(Z): u0,u1=f0+(y1-f0)*j/Z,f0+(y1-f0)*(j+1)/Z; e0,e1=1.2*(1-j/Z),1.2*(1-(j+1)/Z); [o.pol('sillar',q,no,(.9,.88,.86)) for q,no in(([(-g/2-e0,u0,z0),(g/2+e0,u0,z0),(g/2+e1,u1,z1),(-g/2-e1,u1,z1)],(0,0,sg)) for z0,z1,sg in((hw+e0,hw+e1,1),(-hw-e0,-hw-e1,-1)))]; [o.pol('sillar',[(sg*(g/2+e0),u0,-hw-e0),(sg*(g/2+e0),u0,hw+e0),(sg*(g/2+e1),u1,hw+e1),(sg*(g/2+e1),u1,-hw-e1)],(sg,0,0),(.9,.88,.86)) for sg in(-1,1)]
        if i in(0,n): o.caja('sillar',-1.6,1.6,-14,1.3,-hw-.5,-hw+.6,(1,1,1)); o.caja('sillar',-1.6,1.6,-14,1.3,hw-.6,hw+.5,(1,1,1))
    macizo([M.sl(a-3,hw),M.sl((a+b)/2,hw),M.sl(b+3,hw),M.sl(b+3,-hw),M.sl((a+b)/2,-hw),M.sl(a-3,-hw)],y_,3.)
puente(VIA[0],VIA[1],7,39.,1.,(1,2,4,5)); puente(PTE[0],PTE[1],7,59.,-8.,(1,3,5))
for s in np.arange(VIA[0]+4,VIA[1],38): farola(M.sl(s,8.4),39.); 
for s in np.arange(PTE[0]+10,PTE[1],38): farola(M.sl(s,-8.4),59.)
# ---- páramo: cercas de piedra seca, cementerio, piedras hincadas, casa de la mina, castillo y naufragio
def lejos(p,ci,m): return min(float(np.hypot(*(TODOS[k].en(np.arange(0,TODOS[k].fin-(M.cero if k==0 else 0),5.))-p).T).min())-TODOS[k].an for k in range(len(TODOS)) if k!=ci)>m
CERCAS=[]          # tramos de piedra seca que se rompen al embestirlos: centro, vector a lo largo y luz
def tramo(a,b):
    h0,h1=g_(a),g_(b); m=(a+b)/2; CERCAS.append([float(q) for q in(m[0],(h0+h1)/2,m[1],b[0]-a[0],h1-h0,b[1]-a[1],rg.uniform(.75,1.05))])
for z,no in((.32,(0,0,1.)),(-.32,(0,0,-1.))): mete('cerca',[(-.5,-.8,z),(.5,-.8,z),(.5,1.12,z),(-.5,1.12,z)],np.tile(no,(4,1)),[(0,.39),(1,.39),(1,0),(0,0)],[.62 if z>0 else .5]*3,[[0,1,2],[0,2,3]],suelto=True)
mete('cerca',[(-.5,1.12,-.38),(.5,1.12,-.38),(.5,1.12,.38),(-.5,1.12,.38)],np.tile((0,1.,0),(4,1)),[(0,0),(1,0),(1,.15),(0,.15)],[1.,1.,.98],[[0,1,2],[0,2,3]],suelto=True)
def cercas(ci,s0,s1,l,ru=.16):
    c=TODOS[ci]
    for a in np.arange(s0,s1-5,5.):
        for sg in(1,-1):
            p=c.sl(a+2.5,sg*l)
            if lejos(p,ci,5) and rg.random()>ru and g_(p)>2: tramo(c.sl(a,sg*l),c.sl(a+5,sg*l))
cercas(0,M.sd(90,1120),VIA[0]-14,12.5); cercas(0,VIA[1]+14,M.sd(8,1760),12.5); cercas(0,M.sd(60,1850),M.sd(-20,2190),12.5,.3); cercas(0,M.sd(-20,2270),PTE[0]-12,12.); cercas(7,40,190,10.5,.3); cercas(9,190,300,10.5,.5)
# el campo británico: un mosaico de cercas que sube y baja por las lomas, peñascos, corrales y casas de turba sin techo
def cerca_libre(p0,p1,ru=.10):
    n=max(1,int(np.hypot(*(p1-p0))/5)); 
    for i in range(n):
        a,b=p0+(p1-p0)*i/n,p0+(p1-p0)*(i+1)/n; m=(a+b)/2; h0,h1=g_(a),g_(b)
        if rg.random()<ru or float(sB(DM,m))<16 or float(sB(DCO,m))<10 or min(h0,h1)<8 or abs(h1-h0)>4.5 or sB(gar,m)>.02: continue
        tramo(a,b); continue
        o=Obra(m,((b-a)[1],-(b-a)[0])); L=np.hypot(*(b-a))/2+.02; o.y=0; ya,yb=(h1,h0) if (o.p2(1,0)-o.p2(0,0))@(b-a)<0 else (h0,h1); q=rg.uniform(.75,1.05)
        for z,no in((.3,(0,0,1)),(-.3,(0,0,-1))): o.pol('mampo',[(-L,ya-.8,z),(L,yb-.8,z),(L,yb+1.15,z),(-L,ya+1.15,z)],no,(q,q,q))
        o.pol('mampo',[(-L,ya+1.15,-.34),(L,yb+1.15,-.34),(L,yb+1.15,.34),(-L,ya+1.15,.34)],(0,1,0),(1.25,1.25,1.2)); macizo(o.base(-L,L,-.35,.35),max(ya,yb)+1.1)
for i,z in enumerate(np.arange(1150,2400,58.)): xs9=np.arange(-300,301,50.); P9=[np.array([x+rg.uniform(-9,9),z+18*math.sin(x*.013+i)+rg.uniform(-8,8)]) for x in xs9]; [cerca_libre(a,b,.12 if rg.random()<.8 else 1.) for a,b in zip(P9[:-1],P9[1:])]; [cerca_libre(a,a+np.array([rg.uniform(-8,8),58.])) for a in P9 if rg.random()<.62]
for i in range(900):
    p=np.array([rg.uniform(-300,300),rg.uniform(1110,2440)]); q=float(sB(DM,p))
    if q<9 or g_(p)<5 or sB(gar,p)>.05 or float(sB(DCO,p))<8: continue
    e=rg.uniform(.35,.8)*(1.6 if rg.random()<.12 else 1.); ad('penasco',p,g_(p)-.35*e,rg.uniform(0,6),e,rg.normal(0,.25))
for i in range(60):
    p=np.array([rg.uniform(-270,270),rg.uniform(1130,2420)]); q=float(sB(DM,p)); a=rg.uniform(0,6.28); ez=np.array([math.sin(a),math.cos(a)]); po=Obra(p,ez).base(-5.5,5.5,-4.5,4.5)
    if q<17 or q>85 or g_(p)<8 or sB(gar,p)>.02 or float(sB(DCO,p))<18 or not libre(po) or np.ptp(sB(SUELO,np.array(po)))>4: continue
    casa(p,ez,rg.uniform(6,10),rg.uniform(5.5,7.5),2,['ruina','alero','ruina'][i%3])
H4=D_['H4']; H5=D_['H5']; L5=D_['L5']; L4=D_['L4']
for i in range(150):
    s=rg.uniform(H4.sd(-60,1160),H4.sd(-190,1300)); l=rg.choice([-1,1])*rg.uniform(9.5,34); l=round(l/4.2)*4.2+rg.uniform(-.5,.5); s=round(s/3.4)*3.4; p=H4.sl(s,l)
    if lejos(p,7,2) and abs(l)>8.6: ad(['lapida_a','lapida_b','lapida_a','cruz_c'][int(rg.integers(4))],p,g_(p)-.1,H4.yaw(s)+math.pi/2*np.sign(l)+math.pi+rg.normal(0,.16),rg.uniform(.85,1.35),rg.normal(0,.08))
AN_=np.array([-250.,1405.])
for i in range(14): a=i*TAU/14; p=np.array([-216,1412.])+np.array([math.cos(a),math.sin(a)])*24; (abs((p-H4.en(H4.sd(*p)))@np.array([1,1]))>0) and np.hypot(*(p-H4.en(H4.sd(*p))))>9.5 and (ad('menhir',p,g_(p)-.4,a,rg.uniform(1.1,1.5)),redondo(p[0],p[1],1.5,g_(p)+6))
def mina(c,ez,sem=0):          # casa de máquinas en ruina con su chimenea redonda, que cae sobre el camino
    global PRE; o,yt=casa(c,ez,9,7,4,'ruina',sem); e=o.ez; q=o.p2(9.5,1.5); y=g_(q); n=len(CAE); h=26.; a=np.linspace(0,TAU,11); marca(np.stack([q[0]+np.cos(a)*3,q[1]+np.sin(a)*3],1)); redondo(q[0],q[1],2.6,y+5)
    for nom,pr,cu in(('ladri',[(2.9,-1.5),(2.6,5.)],''),('ladri',[(2.6,5.),(2.1,14),(1.75,h-2.2),(2.15,h-1.8),(2.15,h-.6),(1.8,h)],f'cae{n}')):
        PRE=cu
        for (r0,y0),(r1,y1) in zip(pr[:-1],pr[1:]):
            for i in range(10): c_=[(math.cos(k),0,math.sin(k)) for k in(a[i],a[i+1],a[i+1],a[i])]; mete(nom,[(q[0]+k[0]*r_,y+yy,q[1]+k[2]*r_) for k,r_,yy in zip(c_,(r0,r0,r1,r1),(y0,y0,y1,y1))],c_,[(i*.42,-y0/4),(i*.42+.42,-y0/4),(i*.42+.42,-y1/4),(i*.42,-y1/4)],[1,1,1],[[0,1,2],[0,2,3]])
        PRE=''
    return q,y,e,h
q,y,e,h=mina(H4.sl(H4.sd(-206,1500),-21),H4.sl(H4.sd(-206,1500),0)-H4.sl(H4.sd(-206,1500),-21),7); s=H4.sd(*(q+e*14)); m=H4.en(s); cae_('torre',(q[0],y+5,q[1]),e,7,s,[m[0],m[1],math.atan2(*e)+math.pi/2,10.,7.,7.],alto=21.)
s=H5.sd(-76,2010); p=H5.sl(s,20.); n=len(CAE); y=g_(p); e=H5.en(s)-p; e/=np.hypot(*e); ad('castillo_x',p,y-.5,math.atan2(*e),1.); redondo(p[0],p[1],7.,y+4); cae_('pieza',(p[0]+e[0]*6,y+1,p[1]+e[1]*6),e,9,s,[H5.en(s)[0],H5.en(s)[1],H5.yaw(s),11.,9.,8.5],alto=25.,pieza=['grandes','castillo',10.,float(p[0]),float(y-.5),float(p[1]),math.atan2(*e)])
s=H5.sd(-76,2064); o=Obra(H5.en(s),H5.tg(s)*-1,g_(H5.en(s)))          # la puerta del castillo y los lienzos caídos
for a,b,t in((-26,-7.,8.),(7.,24,9.)): 
    n_=5; hs=[t*rg.uniform(.35,1.) for _ in range(n_+1)]; hs[-1 if a<0 else 0]=9.
    for i in range(n_):
        x0,x1=a+(b-a)*i/n_,a+(b-a)*(i+1)/n_; yy=min(g_(o.p2(x0,0)),g_(o.p2(x1,0)))-o.y; [o.pol('mampo',[(x0,yy-1.5,z),(x1,yy-1.5,z),(x1,hs[i+1],z),(x0,hs[i],z)],(0,0,sg),(.95,.95,.9)) for z,sg in((1.1,1),(-1.1,-1))]; o.pol('mampo',[(x0,hs[i],-1.1),(x1,hs[i+1],-1.1),(x1,hs[i+1],1.1),(x0,hs[i],1.1)],(0,1,0),(1.1,1.1,1.05)); macizo(o.base(x0,x1,-1.1,1.1),o.y+min(hs[i],hs[i+1]))
arco(o,-7,7,3.,7.,-1.1,1.1,'mampo',(.95,.95,.9),cl=9.); [o.caja('mampo',*sorted((sx*7,sx*7.6)),-1.5,9,-1.1,1.1,(.95,.95,.9),'lr') for sx in(-1,1)]; [o.pol('mampo',[(-7,3,z),(-7,9,z),(-7,9,z),(-7,3,z)],(0,0,1),(1,1,1)) for z in()]; macizo(o.base(-7,7,-1.1,1.1),o.y+9,4.)
def naufragio():          # casco de madera abierto por las dos puntas, con las cuadernas al aire: se cruza por dentro
    s0=L5.sd(-250,1985); s1=L5.sd(-247,2062); sv=np.linspace(s0,s1,15); r=np.random.default_rng(8); per=[(-7.6,0.),(-8.9,2.2),(-9.6,5.),(-9.4,8.),(-8.6,10.6)]
    for sg in(1,-1):
        for i in range(14):
            for j in range(4):
                if r.random()<.10+.34*(j>=2)+.3*(i in(0,13)): continue
                f_=lambda k,q:(lambda t:(lambda p:(p[0],float(L5.y(sv[k]))+per[q][1]*(1.0+.12*t)-.3,p[1]))(L5.sl(sv[k],-sg*per[q][0]*(1-.18*t*t))))(abs(k-7)/7.); Q=[f_(i,j),f_(i+1,j),f_(i+1,j+1),f_(i,j+1)]; no=np.cross(np.array(Q[1])-Q[0],np.array(Q[3])-Q[0]); c=.7+.4*r.random()
                for k in(1,-1): mete('madera',Q,np.tile(no*k,(4,1)),[(0,i*1.4),(0,i*1.4+1.4),(.9,i*1.4+1.4),(.9,i*1.4)],np.array([.92,.80,.70])*c*(1 if (no@np.array([L5.sl(sv[i],sg)[0]-L5.en(sv[i])[0],0,L5.sl(sv[i],sg)[1]-L5.en(sv[i])[1]]))*k>0 else .5),[[0,1,2],[0,2,3]])
        for i in range(15):
            t=abs(i-7)/7.; pts=[(lambda p:np.array([p[0],float(L5.y(sv[i]))+y*(1+.12*t)-.3,p[1]]))(L5.sl(sv[i],-sg*(x+.35)*(1-.18*t*t))) for x,y in per+[(-8.0,12.4+2*r.random())]]; tt=L5.tg(sv[i])*.22
            for a,b in zip(pts[:-1],pts[1:]):
                d_=np.array([tt[0],0,tt[1]]); w=(L5.sl(sv[i],sg)-L5.en(sv[i]))*.5; w=np.array([w[0],0,w[1]]); 
                for o0_,no in((-w,-w),(d_,d_),(-d_,-d_)): e_=d_ if no is o0_ and o0_ is -w else None; 
                Q=[a-d_-w*.6,a+d_-w*.6,b+d_-w*.6,b-d_-w*.6]; mete('madera',Q,np.tile(-w,(4,1)),[(0,0),(.1,0),(.1,.6),(0,.6)],[.8,.72,.66],[[0,1,2],[0,2,3]])
                for k in(1,-1): Q=[a+d_*k-w*.6,a+d_*k+w*.3,b+d_*k+w*.3,b+d_*k-w*.6]; mete('madera',Q,np.tile(d_*k,(4,1)),[(0,0),(.2,0),(.2,.6),(0,.6)],[.6,.54,.5],[[0,1,2],[0,2,3]])
        for i in range(14): macizo([L5.sl(sv[i],sg*8.),L5.sl(sv[i+1],sg*8.),L5.sl(sv[i+1],sg*9.4),L5.sl(sv[i],sg*9.4)],float(L5.y(sv[i]))+10)
naufragio()
# ---- atrezo: barcas en el puerto, nasas, árboles, farolas
for x,z,a in((34,20,.3),(48,64,1.2),(-32,10,-.4),(-46,48,2.),(72,92,.8),(30,-60,.1),(-34,-90,3.),(36,-160,.4),(-30,-190,2.8)): ad('barca',(x,z),-.35,a,1.+.15*(x%3))
for p,y,a in(((-22,96),None,.6),((40,142),None,2.1),((232,1392),None,.5),((236,1470),None,-.7),((-226,1960),None,1.1),((-272,2050),None,.2)): ad('barca',p,g_(p)-.1,a,1.1,0.)
for i in range(46):
    ci=[0,1,6,1,0][i%5]; c=TODOS[ci]; s=[rg.uniform(-60,52),rg.uniform(60,340),rg.uniform(270,520),rg.uniform(60,340),rg.uniform(-200,100)][i%5]; p=c.sl(s,rg.choice([-1,1])*(c.an+(9. if ci==0 and s<60 else .7))); ad('nasas',p,g_(p),rg.uniform(0,6),rg.uniform(.8,1.1))
for i in range(520):
    x,z=rg.uniform(-300,300),rg.uniform(1110,2400); p=np.array([x,z]); 
    if 8<float(sB(DM,p))<70 and g_(p)>12 and sB(gar,p)<.02 and rg.random()<.4: ad('arbol',p,g_(p)-.3,rg.normal(.9,.4),rg.uniform(.7,1.35))
for ci,s0,s1,paso in((0,-170,58,30),(0,170,ESC[0]-24,40),(0,ESC[1]+8,NAVE[0]-8,26),(0,NAVE[1]+58,M.sd(88,1080),36),(1,40,TODOS[1].fin-20,42),(2,50,TODOS[2].fin-20,42),(3,50,TODOS[3].fin-20,42),(4,30,TODOS[4].fin-20,42),(5,46,TODOS[5].fin-20,42),(6,300,560,60),(0,M.sd(-20,2270),PTE[0]-8,48),(0,PTE[1]+8,META-6,24),(0,M.sd(90,1130),VIA[0]-10,62),(0,VIA[1]+10,M.sd(-30,2230),74),(10,60,TODOS[10].fin-20,60)):
    for i,s in enumerate(np.arange(s0,s1,paso)):
        c=TODOS[ci]; sg=1 if i%2 else -1; p=c.sl(s,sg*(c.an-.1 if not(ci==0 and s<60) else 14.5)); farola(p,g_(p),c.yaw(s))
for k_ in range(15):          # la mata de brezo y carrizo: hojas sueltas
    a=k_*2.4+.3; d9=np.array([math.cos(a),math.sin(a)]); o9=np.array([-d9[1],d9[0]]); q9=.55+.22*(k_%4); v9=[(d9[0]*.10-o9[0]*.035,-.1,d9[1]*.10-o9[1]*.035),(d9[0]*.10+o9[0]*.035,-.1,d9[1]*.10+o9[1]*.035),(d9[0]*.50*q9+.16,.62*q9,d9[1]*.50*q9)]
    for sg in(1,-1): mete('mata',v9,np.tile([0,sg*1.,0],(3,1)),np.zeros((3,2)),np.array([[.16,.15,.11],[.16,.15,.11],[.52,.48,.36]])*(1 if sg>0 else .7),[[0,1,2]],suelto=True)
for i in range(11000):
    p=np.array([rg.uniform(-300,300),rg.uniform(1105,2450)]); q=float(sB(DM,p))
    if 7.5<q<60 and g_(p)>4 and sB(gar,p)<.05 and rg.random()<1.2-q/50: ad('mata',p,g_(p),rg.uniform(0,6),rg.uniform(.7,1.7))
r9=np.random.default_rng(12)          # el montón de cascotes: sillares, vigas y tejas revueltos. 1 = 10 m; en planta, 1 x 0,72 (como la altura que le pone Marea.gd)
for i in range(74):
    a,rr=r9.uniform(0,TAU),r9.uniform(0,1)**.6*.98; c9=np.array([math.cos(a)*rr,0,math.sin(a)*rr*.72]); c9[1]=.26*(1-rr*rr)-.035; vi=i%7==0; dm=np.array([.30,.018,.022]) if vi else r9.uniform(.035,.115,3)*np.array([1.25,.75,1.]); R9_=cv2.Rodrigues(r9.normal(0,1,3)*(.35 if vi else .9))[0]@cv2.Rodrigues(np.array([0,r9.uniform(0,6.28),0]))[0]; q=r9.uniform(.5,1.05); tn=np.array([.62,.55,.48]) if vi else [np.array([.95,.93,.88]),np.array([.80,.56,.46]),np.array([.70,.70,.72])][i%3]
    for ax in range(3):
        for sg in(1,-1):
            n=np.zeros(3); n[ax]=sg; u9,w9=[np.eye(3)[(ax+k)%3] for k in(1,2)]; v=[c9+R9_@(n*dm+u9*x*dm+w9*y*dm) for x,y in((-1,-1),(1,-1),(1,1),(-1,1))]; no=R9_@n
            if no[1]<-.55: continue
            mete('monton_madera' if vi else 'monton_sillar',v,np.tile(no,(4,1)),[(0,0),(dm@u9*3.2,0),(dm@u9*3.2,dm@w9*3.2),(0,dm@w9*3.2)],tn*q*(.62+.55*max(0,no[1])+.36*max(0,float(no@SOLM))),[[0,1,2],[0,2,3]],suelto=True)
nt9=18; v=[(0,.21,0)]+[(math.cos(a)*r_,.235*(1-r_*r_)-.02,math.sin(a)*r_*.72) for r_ in(.5,1.02) for a in np.arange(nt9)*TAU/nt9]; mete('monton_sillar',v,np.tile([0,1.,0],(len(v),1)),[(p[0]*1.6,p[2]*1.6) for p in v],[.34,.32,.30],[[0,1+i,1+(i+1)%nt9] for i in range(nt9)]+[[1+i,1+nt9+i,1+(i+1)%nt9] for i in range(nt9)]+[[1+(i+1)%nt9,1+nt9+i,1+nt9+(i+1)%nt9] for i in range(nt9)],suelto=True)
murete(M,-250,60,17.2,1.0,1.,'sillar',yf=lambda a:3.2); murete(M,-250,60,-17.2,1.0,1.,'sillar',yf=lambda a:3.2)          # pretil del espigón
murete(D_['L6'],D_['L6'].sd(-30,2600),D_['L6'].fin-34,7.6,.9,.7,'mampo',ru=.15)
ad('faro',FA,9.2,.4,1.5); redondo(FA[0],FA[1],13.,60); casa((60,2703),(0,-1),13,8,2,'ruina',77); 0
# ================================================================ rejillas
np.save('/tmp/marea/sol.npy',SOL); de=distance_transform_edt(SOL==0)/E; dd=distance_transform_edt(SOL>0)/E; Df=np.where(SOL>0,-dd,de)[::CE*E,::CE*E]; T4=TT[::CE*E,::CE*E].astype(float); G4=TG[::CE*E,::CE*E].astype(float)/4; S4=SOL[::CE*E,::CE*E]>0
de_,(iz,ix)=distance_transform_edt(T4<-990,return_indices=True); TTc=np.where((de_*CE<=3.)&(Df<1.4),T4[iz,ix],SUELO); ro2=(T4>-990)|S4; TTc=np.maximum(TTc,SUELO); G4=np.where(ro2&~S4,G4,0)
for a,b,y_ in((VIA[0]-3,VIA[1]+3,39.),(PTE[0]-3,PTE[1]+3,59.)): dv,sv=M.rejilla(a,b); m=dv<10.5; TTc=np.where(m&(SUELO<y_-1.5),y_,TTc); ro2|=m&(SUELO<y_-1.5); G4=np.where(m&(SUELO<y_-1.5),3.,G4)
for (nm,c) in [('M',M)]+DESV:          # ¿alguna ruta tapada, con un escalón o con un bache?
    a0,a1=(0,META) if c is M else (0,c.fin); sv=np.arange(a0,a1,2.); mal=[]
    for l in(-(c.an-2.2),0,c.an-2.2):
        q=c.sl(sv,l); dd9=map_coordinates(Df,[(q[:,1]-Z0)/CE,(q[:,0]-X0)/CE],order=1); yy=sB(SUELO,q); pu=np.zeros(len(sv),bool)
        for a,b in((VIA,PTE) if c is M else ()): pu|=(sv>a-4)&(sv<b+4)
        mal+=[(int(s),int(l),'pared %.1f'%d) for s,d in zip(sv,dd9) if d<1.4]+[(int(s),int(l),'altura %.1f'%(y-e)) for s,y,e,p in zip(sv,yy,c.y(sv),pu) if abs(y-e)>1.3 and not p]
    if mal: print('OJO ruta',nm,len(mal),mal[::max(1,len(mal)//9)])
# ================================================================ luz del suelo (un metro por punto): cielo cubierto con un claro bajo por poniente
SOLD=np.array([-.72,.46,.30]); SOLD/=np.linalg.norm(SOLD); SC,AMB=np.array([.30,.30,.29]),np.array([.88,.88,.86]); LAM=np.array([.22,.17,.10])
hl,wl=Z1-Z0,X1-X0; cz_,cx_=np.mgrid[0:hl,0:wl].astype(F); hz=np.hypot(SOLD[0],SOLD[2]); pS=np.array([SOLD[0],SOLD[2]])/hz; sube=SOLD[1]/hz; ba=up(SUELO); TT1=np.maximum(TT[:-1:E,:-1:E],TT[1::E,1::E]); cm1=np.where(TT1>-900,np.maximum(TT1,ba),ba)
def vis(P_,nn=120):
    P_=np.asarray(P_,F); so=np.zeros(P_.shape[:-1],F)
    for i in range(1,nn): a=i*1.0*(1+i*.010); hh=cv2.remap(cm1,(P_[...,0]-X0+pS[0]*a).astype(F),(P_[...,2]-Z0+pS[1]*a).astype(F),cv2.INTER_LINEAR,borderMode=cv2.BORDER_CONSTANT,borderValue=-50); so=np.maximum(so,np.clip((hh-(P_[...,1]+.35+a*sube))/(.8+a*.09),0,1))
    return 1-so
so=cv2.GaussianBlur(1-vis(np.stack([cx_+X0,ba,cz_+Z0],-1)),(0,0),1.2); gz_,gx_=np.gradient(ba); nn=1/np.sqrt(1+gx_**2+gz_**2); lam=np.clip((-gx_*SOLD[0]+SOLD[1]-gz_*SOLD[2])*nn,0,1)/SOLD[1]
rn=lambda c,s:cv2.resize(np.random.default_rng(s).random((hl//c+2,wl//c+2)).astype(F),(wl,hl),interpolation=cv2.INTER_CUBIC); mzc=lambda a,b,m:a*(1-m[...,None])+b*m[...,None]; Cc=lambda *a:np.array(a,F)/255
DMu=np.full((hl,wl),999.,F); MASC=np.zeros((hl,wl),F)          # R de la máscara: adoquín
for i,(d,_,an) in enumerate(ds):
    c=libres[i][0]; du=up(d); k=(1-ss(an+2.2,an+3.6,du+1.6*(rn(5,60+i)-.5))).astype(F); zz=cz_+Z0; urb=(ss(1130,1100,zz) if i else ss(1150,1120,zz)).astype(F) if i<2 or c in(D_['H1'],D_['H2'],D_['H3'],D_['L1'],D_['L2']) else np.zeros((hl,wl),F); rot=ss(.36,.56,rn(9,70+i)*.6+rn(26,80+i)*.4).astype(F); k=k*np.maximum(urb,rot*.9)
    if c in(D_['H1'],D_['H2'],D_['H3']): k=k*np.maximum(ss(1.0,1.5,du),0).astype(F)          # las callejas llevan su cinta de losas en medio
    MASC=np.maximum(MASC,k); DMu=np.minimum(DMu,du-an)
urbS=((up(CIU)<74)&(cz_+Z0<1108)|(cz_+Z0<118)).astype(F); urbS=cv2.GaussianBlur(urbS,(0,0),2.)
alb=np.ones((hl,wl,3),F)*Cc(118,122,112)*(.50+.62*rn(44,1)+.30*rn(9,2))[...,None]; alb=mzc(alb,Cc(112,88,72)*(.6+.6*rn(8,7))[...,None],ss(.52,.72,rn(30,8)).astype(F)*.8); tie=((1-ss(-1.,2.6,DMu+2.4*(rn(6,3)-.5)))*(1-urbS)).astype(F); alb=mzc(alb,Cc(128,118,106)*(.8+.4*rn(4,4))[...,None],tie*.75); alb=mzc(alb,Cc(214,208,196)*(.7+.5*rn(4,5))[...,None],np.clip((5.2-ba)/2.4,0,1)*(1-urbS)); alb=mzc(alb,Cc(222,222,224)*(.72+.36*rn(6,6))[...,None],urbS)
surc=(1-ss(.0,.5,np.abs(DMu+2.6)))*(1-urbS)*.0; aoS=np.clip(up(np.where(S4,0,Df))/7,0,1)*.52+.48; li=(np.clip(lam*(1-so),0,1.5)*.80)[...,None]*SC.astype(F)+(aoS*(.66+.20*nn))[...,None]*AMB.astype(F); lz=np.zeros((hl,wl),F)
for a in FAR:
    x_,z_=int(a[0]-X0),int(a[2]-Z0); R9=13; a0,b0,a1,b1=max(0,x_-R9),max(0,z_-R9),min(wl,x_+R9+1),min(hl,z_+R9+1); gz9,gx9=np.mgrid[b0:b1,a0:a1]; lz[b0:b1,a0:a1]+=np.clip(1-np.hypot(gx9-x_,gz9-z_)/R9,0,1)**1.7*np.clip(1-abs(a[1]-3-ba[min(hl-1,max(0,z_)),min(wl-1,max(0,x_))])/9,0,1)
li=li+np.minimum(lz,1.2)[...,None]*LAM.astype(F)*.95; im=alb*li; im=im/np.maximum(1,im.max(-1,keepdims=True)); cv2.imwrite(RAIZ+'texturas/ma_luz.png',(np.clip(im[...,::-1],0,1)*255).astype(np.uint8)); mo=np.clip(rn(18,90)*1.6-.55,0,1)*np.maximum(MASC,urbS); cv2.imwrite(RAIZ+'texturas/ma_masc.png',(np.stack([np.zeros_like(MASC),mo,MASC],-1)*255).astype(np.uint8)); print('luz',im.shape,im.mean((0,1)))
# ---- malla del suelo en baldosas; donde es empinado, roca o muro de contención
VISU=SUELO.copy(); dE,sE=M.rejilla(ESC[0]-1,ESC[1]+1); VISU=np.where((dE<3.6)&(sE>ESC[0]-.5)&(sE<ESC[1]+.5),VISU-.9,VISU); TA=120
for iz_ in range(-(-(Z1-Z0)//TA)):
    for ix_ in range(-(-(X1-X0)//TA)):
        a,b=X0+ix_*TA,Z0+iz_*TA; ve=(GX>=a)&(GX<=a+TA)&(GZ>=b)&(GZ<=b+TA)
        if not ve.any() or SUELO[ve].max()<-5.5: continue
        st=4 if DM[ve].min()<45 else 8; xs_=np.arange(a,min(a+TA,X1)+.1,st); zs_=np.arange(b,min(b+TA,Z1)+.1,st); XX,ZZ=np.meshgrid(xs_,zs_,indexing='ij'); Y=map_coordinates(VISU,[(ZZ-Z0)/CE,(XX-X0)/CE],order=1,mode='nearest'); t_=rejilla(len(xs_),len(zs_)); v=np.stack([XX.ravel(),Y.ravel(),ZZ.ravel()],1); t_=t_[v[t_][:,:,1].max(1)>-5.5]
        w=map_coordinates(np.where(S4,Df,9.),[(v[:,2]-Z0)/CE,(v[:,0]-X0)/CE],order=1); t_=t_[~(w[t_].max(1)<-1.2)]
        if not len(t_): continue
        nt=np.cross(v[t_[:,1]]-v[t_[:,0]],v[t_[:,2]]-v[t_[:,0]]); nt/=np.linalg.norm(nt,axis=1,keepdims=True); nt*=np.sign(nt[:,1:2]); c=v[t_].mean(1); urb=urbS[np.clip((c[:,2]-Z0).astype(int),0,hl-1),np.clip((c[:,0]-X0).astype(int),0,wl-1)]>.5; emp=nt[:,1]<np.where(urb,.80,.76)
        for nom,m in((f'suelo_c_{iz_}_{ix_}',~emp&urb),(f'suelo_h_{iz_}_{ix_}',~emp&~urb)):
            if m.any(): us,inv=np.unique(t_[m],return_inverse=True); q=v[us]; mete(nom,q,np.tile([0,1.,0],(len(q),1)),np.stack([q[:,0],q[:,2]],1),[1,1,1],inv.reshape(-1,3),suelto=True)
        for nom,m in(('roca',emp&~urb),('mampo',emp&urb)):
            if not m.any(): continue
            q=v[t_[m]].reshape(-1,3); n3=np.repeat(nt[m],3,0); h=np.abs(n3[:,0])>np.abs(n3[:,2]); mete(nom,q,n3,np.stack([np.where(h,q[:,2],q[:,0])/UM[nom],-q[:,1]/UM[nom]],1),np.tile((1.,1.,1.),(len(q),1)),np.arange(len(q)).reshape(-1,3))
# ================================================================ luz de todo lo construido, punto a punto
LUZP=np.array(FAR,float); LUCES=cKDTree(LUZP)
def faroles(P_,N_=None,al=13.):
    q,ix=LUCES.query(P_,k=4); c=np.zeros(len(P_))
    for j in range(4): d=LUZP[ix[:,j]]-P_; r_=q[:,j]+.3; c+=np.clip(1-r_/al,0,1)**1.7*(1. if N_ is None else .3+.7*np.clip((d*N_).sum(1)/r_,0,1))
    return np.minimum(c,1.2)
SOBRE={'hueco':.55}          # las ventanas encendidas brillan solas
for nom in list(PZ):
    if nom.startswith(('suelo_','mata','cerca','monton')): continue
    V=np.concatenate([k[0] for k in PZ[nom]]); N=np.concatenate([k[1] for k in PZ[nom]]); ce=np.concatenate([np.tile(k[0].mean(0),(len(k[0]),1)) for k in PZ[nom]]); pr=V+N*1.3+(ce-V)*.06; vv=vis(pr[None])[0]; al=V[:,1]-map_coordinates(SUELO,[(pr[:,2]-Z0)/CE,(pr[:,0]-X0)/CE],order=1,mode='nearest'); ao=.55+.45*ss(-1,7,al); ao=np.where(N[:,1]<-.5,ao*.6,ao)
    li=SC*(np.clip(N@SOLD,0,1)*vv*1.15)[:,None]+AMB*((.66+.30*N[:,1]+.14*N[:,0]-.16*N[:,2])*ao*1.05)[:,None]+LAM*(.85*faroles(V,N))[:,None]; 
    if nom.split('@')[0].split('|')[-1]=='hueco': li=.35+li*.65
    o=0
    for i,k in enumerate(PZ[nom]): n=len(k[0]); c=k[3].copy(); c[:,:3]*=li[o:o+n]; c[:,:3]/=np.maximum(1,c[:,:3].max(1,keepdims=True)); PZ[nom][i]=(k[0],k[1],k[2],c,k[4]); o+=n
for k,l in AD.items():
    a=np.array(l); fr=np.stack([np.sin(a[:,3]),0*a[:,3],np.cos(a[:,3])],1); pared_=k.startswith(('ventana','puerta','tienda','mirador')); pt=a[:,:3]+(fr*1.6+[0,1.6,0] if pared_ else np.array([-1.5,2.5,.6])*a[:,4:5]); vv=vis(pt[None])[0]; fp=faroles(a[:,:3]+[0,1.8,0],fr if pared_ else None); co=np.clip(fr@SOLD,0,1)*1.1 if pared_ else (.35 if k=='penasco' else .55)
    for i,q in enumerate(l): q.extend([float(x) for x in np.clip(np.array([.62,.66,.72])+SC*(vv[i]*(co[i] if pared_ else co))*.85+LAM*fp[i]*.62,0,1.9)])
# ================================================================ guardar
cab={'mallas':{},'grid':dict(x0=X0,z0=Z0,ce=CE,nx=NX,nz=NZ)}; pos=0; fo=open('/tmp/marea/plano.bin','wb'); tot=0; por={}
for nom,Ls in sorted(PZ.items()):
    o=0;I=[]
    for k in Ls: I.append(k[4]+o); o+=len(k[0])
    A_=[np.concatenate([k[i] for k in Ls]).astype(F) for i in range(4)]; I=np.concatenate(I).astype(np.int32)
    if nom.startswith('cae'): A_[0]=A_[0]-np.array(CAE[int(nom.split('|')[0][3:])]['piv'],F)
    cab['mallas'][nom]=dict(nv=o,ni=int(I.size),pos=pos); tot+=I.size//3; k_=nom.split('@')[0].split('|')[-1]; k_='suelo' if k_.startswith('suelo') else k_; por[k_]=por.get(k_,0)+I.size//3
    for q in A_+[I]: b=q.tobytes(); fo.write(b); pos+=len(b)
def gu(k,a): global pos; b=a.tobytes(); fo.write(b); cab[k]=[pos,len(b)]; pos+=len(b)
gu('H',SUELO.astype(F)); gu('S',TTc.astype(F)); gu('D',np.clip(Df*8+80,0,255).astype(np.uint8)); gu('R',ro2.astype(np.uint8)); gu('G',np.clip(G4*4,0,255).astype(np.uint8)); gu('V',np.clip(cv2.resize(so,(NX,NZ))*255,0,255).astype(np.uint8)); fo.close()
def lin(c,a,b): sv=np.arange(a,b,5.); p=c.en(sv); t=np.unwrap(np.arctan2(*c.tg(sv).T)); return [[float(q[0]),float(q[1]),float(y)] for q,y in zip(p,c.y(sv))],[float(k) for k in np.gradient(t)/5.]
r0,k0=lin(M,0,S_FIN); cab['rutas']=[dict(nom='M',pts=r0,curva=k0,av0=0.,av1=float(len(r0)*5-5),an=M.an)]
for (n,c),(a,b) in zip(DESV,AV): p,k=lin(c,0,c.fin+4.9); cab['rutas'].append(dict(nom=n,pts=p,curva=k,av0=a,av1=b,an=c.an))
cab['sitios']=AD; cab['cae']=CAE; cab['cercas']=CERCAS; cab['luces']=[list(map(float,q)) for q in FAR]; cab['costa']=[[float(a),float(b)] for a,b in COSTA]; cab['s']=dict(meta=META,esc=ESC,nave=NAVE,puentes=[[*VIA,39.],[*PTE,59.]],faro=[112.,9.2,2612.])
json.dump(cab,open('/tmp/marea/plano.json','w')); print('triángulos',tot,dict(sorted(por.items(),key=lambda q:-q[1]))); print('piezas',{k:len(v) for k,v in AD.items()},'caen',len(CAE))
