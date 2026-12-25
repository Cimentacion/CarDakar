#!/usr/bin/env python3
"""El mapa de la momia: macrociudad en una colina, dunas gigantes, cañón con oasis, ruinas, templo excavado en el acantilado y la gran
pirámide con su pozo. Recorrido, alturas, paredes, luz y todas las mallas → /tmp/momia/plano.{json,bin} + texturas/mo_luz.png; luego
importa.gd. Las figuras esculpidas salen de piezas.py y las texturas de texturas.py y ciudad_tex.py"""
import numpy as np, json, math, os, cv2
from scipy.interpolate import CubicSpline, PchipInterpolator
from scipy.ndimage import distance_transform_edt, gaussian_filter, map_coordinates
from scipy.spatial import cKDTree
F=np.float32; TAU=math.tau; rg=np.random.default_rng(5); os.makedirs('/tmp/momia',exist_ok=True); RAIZ=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../')
X0,X1,Z0,Z1,CE=-560,560,-340,3080,2; NX,NZ=(X1-X0)//CE+1,(Z1-Z0)//CE+1
gx=X0+np.arange(NX)*CE; gz=Z0+np.arange(NZ)*CE; GZ,GX=np.meshgrid(gz,gx,indexing='ij')          # [z,x]
ss=lambda a,b,x:(lambda u:u*u*(3-2*u))(np.clip((np.asarray(x,float)-a)/(b-a),0,1)); c2=lambda a,b:float(a[0]*b[1]-a[1]*b[0])
def rejilla(nx,ny): a=(np.arange(nx-1)[:,None]*ny+np.arange(ny-1)[None]).ravel(); return np.concatenate([np.stack([a,a+1,a+ny],1),np.stack([a+1,a+ny+1,a+ny],1)])
# ================================================================ caminos (x, z, altura)
class Camino:
    def __init__(s,pts,recto=0):
        P=np.array(pts,float); t=np.r_[0,np.cumsum(np.hypot(*np.diff(P[:,:2],axis=0).T)**.5)]; u=np.linspace(0,t[-1],60000); s.q=CubicSpline(t,P[:,:2])(u); s.L=np.r_[0,np.cumsum(np.hypot(*np.diff(s.q,axis=0).T))]; k=np.interp(t,u,s.L); s.k=k; s.fy=PchipInterpolator(k,P[:,2]); s.fin=s.L[-1]; s.cero=0.
    def en(s,a): return np.stack([np.interp(a,s.L,s.q[:,0]),np.interp(a,s.L,s.q[:,1])],-1)
    def tg(s,a): d=s.en(np.asarray(a)+.5)-s.en(np.asarray(a)-.5); return d/np.linalg.norm(d,axis=-1,keepdims=True)
    def sl(s,a,l): d=s.tg(a); return s.en(a)+np.stack([d[...,1],-d[...,0]],-1)*np.asarray(l)[...,None]          # l + = izquierda
    def y(s,a): return s.fy(np.clip(a,0,s.fin))
    def sd(s,x,z): return float(s.L[np.argmin((s.q[:,0]-x)**2+(s.q[:,1]-z)**2)])
    def rejilla(s,a,b,paso=2.):          # distancia, metro y lado de cada casilla al tramo [a, b]
        sm=np.arange(a,b+.1,paso); d,i=cKDTree(s.en(sm)).query(np.stack([GX.ravel(),GZ.ravel()],1)); S=sm[i].reshape(GX.shape); t=s.tg(S); v=np.stack([GX,GZ],-1)-s.en(S); return d.reshape(GX.shape),S-s.cero,v[...,0]*t[...,1]-v[...,1]*t[...,0]
PC=(40,2705); BYY=40.; PB,PH=165.,205.; PR=52.; PW=61.; PF=-14.          # pirámide: centro, media base, altura; pozo: radio de la rampa, de la pared y fondo
med=lambda y:PB*(1-np.asarray(y,float)/PH)
cor=[]          # la cornisa: sube por la cara oeste y dobla a la norte
for z_,y_ in((PC[1]-104,6),(PC[1]-45,14),(PC[1]+14,23),(PC[1]+68,31.5)): cor.append((PC[0]-med(y_)-1,z_,y_))
r_=float(med(36)); cor+=[(PC[0]-r_-1,PC[1]+100,34.5),(PC[0]-r_+5,PC[1]+r_-14,36),(PC[0]-r_+23,PC[1]+r_-2,37),(PC[0]-r_*.60,PC[1]+med(38.5)+1,38.5),(PC[0]-58,PC[1]+med(BYY)+1,BYY)]
hel=[]          # la rampa del pozo: de la boca norte, girando por el oeste y el sur, hasta el este
for k in range(1,10): a=math.pi/2+k*(1.5*math.pi)/10; hel.append((PC[0]+math.cos(a)*PR,PC[1]+math.sin(a)*PR,BYY+(PF-BYY)*(k-.4)/9.2))
P=[(0,-340,0),(0,-200,0),(0,-100,0),(0,0,0),(0,90,0),(2,200,3),(8,320,12),(8,440,24),(-6,560,35),(-34,680,40),(-84,785,39.5),(-128,885,33),(-138,960,26),(-130,1000,21),(-108,1085,3),
   (-74,1190,7),(-20,1310,14),(8,1420,6),(0,1520,9),(-4,1605,2.5),(8,1680,1.4),(16,1745,1.2),(10,1840,1.5),(2,1930,1),(14,2060,2),(34,2180,2.4),(40,2270,3),(40,2340,4),(40,2412,4),(26,2470,2),(-52,2504,1),(-134,2545,2.)]+cor+[(PC[0]-32,PC[1]+med(BYY)-1,BYY),(PC[0]-14,PC[1]+med(BYY)-12,BYY),(PC[0]-7,PC[1]+med(BYY)-28,BYY),(PC[0]-6,PC[1]+80,BYY),(PC[0]-6,PC[1]+63,BYY-.5)]+hel+[(PC[0]+PR-1,PC[1]-3,PF),(PC[0]+72,PC[1]+6,PF),(168,PC[1]+7,-17),(236,PC[1]-2,-24),(300,PC[1]-34,-31),(346,PC[1]-88,-37),(370,PC[1]-160,-42),(374,PC[1]-235,-44),(374,PC[1]-275,-44),(374,PC[1]-315,-44)]
R=Camino(P); of=R.sd(0,0); R.cero=of; en=lambda s:R.en(np.asarray(s,float)+of); tg=lambda s:R.tg(np.asarray(s,float)+of); sl=lambda s,l:R.sl(np.asarray(s,float)+of,l); ys=lambda s:R.y(np.asarray(s,float)+of); sd=lambda x,z:R.sd(x,z)-of
A=Camino([(2,170,2.),(-50,270,1.6),(-104,390,0),(-124,510,0),(-104,630,0),(-52,735,0),(2,830,0),(12,920,0),(-10,1010,0),(-46,1090,1.),(-72,1185,6.8)])          # el zoco de abajo: la otra ruta
S_CIU=(60,sd(-130,1000)); S_VIA=(sd(-28,660),sd(-108,838)); S_DUN=(sd(-108,1085),sd(-4,1600)); S_CAN=(sd(-4,1605),sd(10,1840)); S_RUI=(sd(4,1900),sd(34,2190)); S_TEM=(sd(40,2268),sd(40,2414)); S_COR=(sd(PC[0]-float(med(5)),PC[1]-112),sd(PC[0]-34,PC[1]+float(med(BYY)))); S_BOCA=sd(PC[0]-14,PC[1]+float(med(BYY))-12); S_POZ=(sd(PC[0]-6,PC[1]+60),sd(PC[0]+PR,PC[1]-3)); S_FIN=R.fin-of; META=sd(374,PC[1]-226)
i_=np.searchsorted(R.L,0); SP=S_POZ
TPL=[(S_DUN[0]+165,92,26),(S_DUN[0]+300,-112,30),(S_DUN[0]+455,96,24),(S_RUI[0]+60,-104,26),(S_RUI[0]+120,122,30),(S_RUI[0]+215,-92,24),(S_RUI[0]+235,96,22),(S_TEM[1]+95,104,24)]          # templos menores: metro, lado y tamaño
AV0,AV1=sd(2,170),sd(-74,1190); print('tramos ciudad',S_CIU,'viaducto',S_VIA,'dunas',S_DUN,'cañón',S_CAN,'ruinas',S_RUI,'templo',S_TEM,'cornisa',S_COR,'boca',S_BOCA,'pozo',S_POZ,'meta',META,'fin',S_FIN,'zoco',A.fin,AV0,AV1)
DR,SR,LR=R.rejilla(of-300,S_BOCA+of); DA,SA,LA=A.rejilla(0,A.fin); YR=ys(SR)
# ================================================================ terreno
def ruido(cel,s): g=np.random.default_rng(s).random((NZ*CE//cel+4,NX*CE//cel+4)); return map_coordinates(g,[(GZ-Z0)/cel+1,(GX-X0)/cel+1],order=3)
def crestas(cel,s,ax):          # duna: sube despacio y cae deprisa, con la cresta afilada
    w=GX*math.cos(ax)+GZ*math.sin(ax)+ruido(170,s)*cel*1.4; u=(w/cel)%1; h=np.where(u<.66,(u/.66)**1.35,((1-u)/.34)**1.1); return h*(.35+.95*ruido(230,s+1))
# --- la ciudad: una colina con la mezquita arriba, otra con el alcázar, y barrios bajos entre medias
MZ=(172,540); MY=60.; dm=np.hypot(GX-MZ[0],GZ-MZ[1]); DM,SM,_=R.rejilla(of-300,S_VIA[0]+of); DP,SPa,_=R.rejilla(S_VIA[1]+of,S_DUN[0]+of+40)
ym=ys(SM); yp=ys(SPa); rr=np.hypot(*(en(SM)-np.array(MZ)).transpose(2,0,1)); dentro=(dm<rr)
colina=MY*(1-ss(112,300,dm)); hm=np.where(LR>0,np.maximum(colina,ym*(1-ss(60,240,DM)))*ss(10,52,DM)+ym*(1-ss(10,52,DM)),ym*(1-ss(14,95,DM))); hp=yp*(1-ss(16,64,DP)); HC=np.maximum(hm,hp); HC=np.where(DA<9,np.interp(SA,np.linspace(0,A.fin,200),A.y(np.linspace(0,A.fin,200))),HC*(ss(7,15,DA)))
HC=np.where(dm<108,MY,HC); qt=np.round(HC/6.5)*6.5; lib=np.minimum(DM,DP); mez=ss(12,20,lib)*ss(9,14,DA)*(dm>112); HC=HC*(1-mez)+qt*mez; HC=np.where(DM<12,ym,HC); HC=np.where((DP<12)&(DM>12),yp,HC)
DV_,SV_,_=R.rejilla(S_VIA[0]+of,S_VIA[1]+of); HC=np.where((DV_<19)&(SV_>S_VIA[0]+2)&(SV_<S_VIA[1]-2),np.minimum(HC,ys(SV_)-1.4),HC)
MUR=np.array([(-330,66),(372,66),(432,300),(424,640),(330,800),(110,850),(64,930),(48,1010),(-330,1010),(-392,760),(-366,380)],float)
def dentro_pol(p,m=0.):
    im=np.zeros((NZ,NX),np.uint8); cv2.fillPoly(im,[np.round((np.asarray(p)-[X0,Z0])/CE).astype(np.int32)],1); return distance_transform_edt(im)*CE-distance_transform_edt(im==0)*CE
DC=dentro_pol(MUR); ciu=ss(-4,6,DC)
# --- dunas gigantes
du=np.maximum(crestas(210,3,1.25)*66,crestas(150,9,1.9)*44)+crestas(54,17,1.5)*3.5; du=gaussian_filter(du,1.6)
zd=ss(1030,1130,GZ)*(1-ss(1520,1620,GZ)); B=du*(zd*(.10+.90*ss(18,120,np.minimum(DR,np.where(GZ<1230,DA,999))))+(1-zd)*.75*ss(120,330,np.where(DC>-60,0,DR)))
B+=ss(300,480,np.abs(GX-20))*26*(1-ciu)
B=B*ss(6,120,-DC)
# --- cañón: paredes de roca en escalones, con el oasis en medio
OC=(14,1745); an=ruido(60,31)*26+ruido(24,32)*9; anc=30+46*np.exp(-((GZ-OC[1])/58.)**2)+an*.6; zc=ss(1590,1640,GZ+an)*(1-ss(1850,1910,GZ-an)); pc=np.clip((DR-anc)/34,0,1); esc=np.floor(pc*5)/5+np.clip((pc*5%1-.72)/.28,0,1)/5; roca=(50+22*ruido(90,33)+8*ruido(20,34))*esc*zc*(1-ss(230,330,np.abs(GX-20))); B=B*(1-zc*ss(20,60,DR))+0; B=np.maximum(B*(1-.9*zc),roca)
AGUA=.2; ch=np.clip((DR-9.5)/7,0,1)*(1-ss(anc-16,anc-6,DR)*1.)*np.exp(-(np.abs(GZ-OC[1])/58.)**4); 
# --- el acantilado del templo
TX=40.; TZ=(2270.,2412.); hc=(84+26*ruido(110,41)+10*ruido(30,42))*(1-ss(180,300,np.abs(GX-TX)+ruido(70,43)*50)); acan=hc*((GZ>=TZ[0]+2)&(GZ<=TZ[1]-2)); zt=ss(TZ[0]-110,TZ[0]-20,GZ)*(1-ss(TZ[1]+20,TZ[1]+110,GZ)); B=B*(1-zt*(1-ss(180,330,np.abs(GX-TX))))
# --- la meseta de las pirámides
dp=np.maximum(np.abs(GX-PC[0]),np.abs(GZ-PC[1])); PEQ=[((-330,2900),92.,112.),((345,2920),108.,134.)]; B*=ss(PB+16,PB+130,dp)
B*=1-(1-ss(40,140,DR))*ss(2190,2250,GZ)
for c_,b_,h_ in PEQ: q_=np.maximum(np.abs(GX-c_[0]),np.abs(GZ-c_[1])); B=B*ss(b_,b_+60,q_)
B=np.where(GZ<60,du*.3*ss(130,300,np.abs(GX))+ss(300,480,np.abs(GX))*20,B)
# afloramientos de roca entre las dunas y mesetas al fondo: dan planos de profundidad
ROC=np.zeros_like(B); rq=np.random.default_rng(77)
def estratos(k,n=5): return np.floor(k*n)/n+np.clip((k*n%1-.62)/.38,0,1)/n
AFL=[]
for i in range(700):
    if len(AFL)>=30: break
    s_=rq.uniform(S_DUN[0]-10,S_TEM[0]-60); l_=rq.choice([-1,1])*rq.uniform(74,235); p_=sl(s_,l_)
    if S_CAN[0]-60<s_<S_CAN[1]+40 or any(np.hypot(*(p_-q_))<62 for q_ in AFL) or any(np.hypot(*(p_-sl(a_,b_)))<w_+34 for a_,b_,w_ in TPL): continue
    AFL.append(p_)
mes=ss(.50,.56,ruido(210,61)+.05*ruido(40,62))*ss(240,300,np.abs(GX-10))*ss(1080,1160,GZ); ROC=np.maximum(ROC,estratos(mes*.98,4)*(52+34*ruido(120,63))); B=np.maximum(B,ROC*(.6+.4*ss(0,30,B))+B*.35*(ROC>0))
B+=ss(24,70,DR)*(1-ss(150,220,DR))*(8*(ruido(46,71)-.35))*ss(S_RUI[0]-10,S_RUI[0]+30,SR)*(1-ss(S_RUI[1]-10,S_RUI[1]+30,SR))
for a_,b_,w_ in TPL:          # cada resto con su suelo y la arena amontonada a sotavento
    p_=sl(a_,b_); d_=np.hypot(GX-p_[0],GZ-p_[1]); h_=float(map_coordinates(gaussian_filter(B,6),[[(p_[1]-Z0)/CE],[(p_[0]-X0)/CE]],order=1)[0]); k_=1-ss(w_*.75,w_*1.5,d_); B=B*(1-k_)+h_*k_; q_=p_+np.array([.8,.5])*w_*.62; B+=5.5*np.exp(-((GX-q_[0])**2+(GZ-q_[1])**2)/(2*(w_*.34)**2))
# la carretera, asentada
lad=ss(8.5,24,DR); rec=(GZ>1010)|(GZ<66); B=np.where(rec,B*lad+YR*(1-lad),B); la2=ss(6,18,DA); B=np.where(rec&(GZ<1230)&(GZ>1000),np.minimum(1,la2)*B+(1-la2)*A.y(SA),B)
B=B-ch*zc*3.2; B=np.where((zc>.02)&(ch<.03)&(DR>9),np.maximum(B,.55),B)
SUELO=np.where(DC>0,HC,B); SUELO=np.where(acan>0,np.maximum(SUELO,acan),SUELO)
# pirámides: superficie con la cornisa tallada
pir=dp<PB; sup=PH*(1-dp/PB); DCo,SCo,LCo=R.rejilla(S_COR[0]+of-75,S_BOCA+of+1); yco=ys(SCo); sup=np.where((DCo<9.5)&(np.abs(sup-yco)<26),yco,sup); SUELO=np.where(pir&(sup>SUELO),sup,SUELO)
for c_,b_,h_ in PEQ: q_=np.maximum(np.abs(GX-c_[0]),np.abs(GZ-c_[1])); SUELO=np.maximum(SUELO,h_*(1-q_/b_))
SUELO=SUELO.astype(float); H=SUELO.copy()
def sB(M,p): p=np.asarray(p,float); r=map_coordinates(M,[np.atleast_1d((p[...,1]-Z0)/CE),np.atleast_1d((p[...,0]-X0)/CE)],order=1,mode='nearest'); return r if p.ndim>1 else float(r[0])
# ================================================================ lo macizo, pintado a medio metro
E=2; w_,h_=(X1-X0)*E+1,(Z1-Z0)*E+1; SOL=np.zeros((h_,w_),np.uint8); TT=np.full((h_,w_),-999.,F)
px=lambda p:np.round((np.asarray(p,float)-[X0,Z0])*E*16).astype(np.int32)
def macizo(pol,top,hueco=False):
    p=np.asarray(pol,float); a=np.clip(np.floor((p.min(0)-[X0,Z0])*E).astype(int)-1,0,[w_-2,h_-2]); b=np.clip(np.ceil((p.max(0)-[X0,Z0])*E).astype(int)+2,1,[w_,h_]); m=np.zeros((b[1]-a[1],b[0]-a[0]),np.uint8); cv2.fillPoly(m,[px(p)-a*16],1,cv2.LINE_8,4); m=m>0; vS,vT=SOL[a[1]:b[1],a[0]:b[0]],TT[a[1]:b[1],a[0]:b[0]]
    if not hueco: vS[m]=1
    vT[m]=np.maximum(vT[m],top)
def hueco(pol): cv2.fillPoly(SOL,[px(pol)],0,cv2.LINE_8,4)
def redondo(x,z,r,top): a=np.arange(16)*TAU/16; macizo(np.stack([x+np.cos(a)*r,z+np.sin(a)*r],1),top)
# ================================================================ mallas
PZ={}; FUERA=('ta','lfa','pa0','pa1','pa2','fa','azu','cup','casas','piedra','sil','roca','pir','mamp','friso_f','oro')
def orienta(v,n,t): k=np.cross(v[t[:,1]]-v[t[:,0]],v[t[:,2]]-v[t[:,0]]); m=(k*n[t].mean(1)).sum(1)>0; t=t.copy(); t[m]=t[m][:,[0,2,1]]; return t
def mete(nom,v,n,u,c,t,u2=None,tam=300):
    v,n,u,c=[np.asarray(k,float) for k in(v,n,u,c)]; t=orienta(v,n,np.asarray(t,int)); c=np.concatenate([np.broadcast_to(c[...,:3],(len(v),3)),np.ones((len(v),1))],1)
    if nom.startswith(FUERA) and '@' not in nom: m=v.mean(0); nom+='@%d_%d'%((m[0]-X0)//tam,(m[2]-Z0)//tam)
    PZ.setdefault(nom,[]).append((v,n,u,c,t,np.zeros((len(v),2)) if u2 is None else np.asarray(u2,float)))
SOLD=np.array([-.86,.30,-.42]); SOLD/=np.linalg.norm(SOLD)
def quad(nom,Q,T,no,tin=(1,1,1)):          # cuatro esquinas (abajo-izq, abajo-der, arriba-der, arriba-izq) y hacia dónde mira
    Q=np.asarray(Q,float); n=np.cross(Q[1]-Q[0],Q[3]-Q[0]); n/=np.linalg.norm(n)+1e-9; n=n if n@np.asarray(no,float)>0 else -n; mete(nom,Q,np.tile(n,(4,1)),[(T[0],T[3]),(T[2],T[3]),(T[2],T[1]),(T[0],T[1])],np.tile(tin,(4,1)),[[0,1,2],[0,2,3]])
ej=lambda i,j,w=1,h=1:(i/4+.003,j/4+.003,(i+w)/4-.003,(j+h)/4-.003)          # cuadro de mo_casa.png (4 x 4)
def esq(cx,cz,w,d,yaw): c,s=math.cos(yaw),math.sin(yaw); return np.array([(cx+a*c+b*s,cz-a*s+b*c) for a,b in((-w/2,-d/2),(w/2,-d/2),(w/2,d/2),(-w/2,d/2))])
def caja(nom,pol,y0,y1,um=10.,tin=(1,1,1),tapa='sil',corte=None,uo=0.):
    """prisma de planta `pol`; um = metros que ocupa la textura, que se repite. corte: altura de la planta baja con puertas y tiendas"""
    pol=np.asarray(pol,float); ce=pol.mean(0); n=len(pol)
    for i in range(n):
        a,b=pol[i],pol[(i+1)%n]; m=(a+b)/2-ce; no=(m[0],0,m[1]); la=np.hypot(*(b-a)); k=max(1,round(la/um)); 
        if c2(b-a,m)>0: a,b=b,a
        yb=y0
        if corte: yb=corte
        quad(nom,[(a[0],yb,a[1]),(b[0],yb,b[1]),(b[0],y1,b[1]),(a[0],y1,a[1])],(uo,-(y1-yb)/um,uo+k if la>um*.55 else uo+.5,0.),no,tin)
    if tapa:
        v=[(p[0],y1,p[1]) for p in pol]; mete(tapa,v,np.tile([0,1.,0],(n,1)),pol/9.,np.array(tin)*.96,[[0,i,i+1] for i in range(1,n-1)])
def torno(nom,x,z,prof,n=14,tin=(1,1,1),nu=6,vm=10.,fase=0.,dy=0.):          # superficie de revolución: prof = [(radio, altura)…]
    p=np.array(prof,float); la=np.r_[0,np.cumsum(np.hypot(*np.diff(p,axis=0).T))]; v=[];m=[];u=[]
    d=np.gradient(p,axis=0); nr=np.stack([d[:,1],-d[:,0]],1); nr/=np.linalg.norm(nr,axis=1,keepdims=True)+1e-9
    for i in range(len(p)):
        for j in range(n+1): a=fase+j*TAU/n; c,s=math.cos(a),math.sin(a); v.append((x+c*p[i,0],p[i,1]+dy,z+s*p[i,0])); m.append((c*nr[i,0],nr[i,1],s*nr[i,0])); u.append((j/n*nu,-la[i]/vm))
    mete(nom,v,m,u,np.tile(tin,(len(v),1)),rejilla(len(p),n+1))
AZU,ORO,VER,BLA=(.24,.66,.72),(1.,.74,.30),(.36,.62,.46),(1.,.94,.84)
def cupula(x,z,y,r,tin=AZU,n=16,tambor=.35,bul=1.06,suf=''):          # suf='_p': de las que solo se dibujan cerca
    h=r*tambor; gr=r>5.5
    if h>.4: torno('azu'+suf,x,z,[(r*.98,y),(r*.98,y+h)],n,(1,1,1),max(4,round(r*TAU/7)),max(h,3.)); torno('sil'+suf,x,z,[(r*1.05,y+h-.05),(r*1.07,y+h+r*.05),(r*.98,y+h+r*.07)],n,(1.1,1.0,.85),8,8)
    f=np.array([0,.14,.30,.48,.66,.82,.93,1.]) if gr else np.array([0,.25,.5,.78,1.]); a=f*math.pi/2; pr=[(r*(np.cos(t)**.92 if t<1.56 else 0)*(1+(bul-1)*math.sin(t*2)),y+h+r*.05+r*1.08*math.sin(t)+r*.10*k**6) for t,k in zip(a,f)]; torno('cup'+suf,x,z,pr,n,tin,max(1,round(n/8)),r*1.7)
    t=y+h+r*1.23; torno('oro'+suf,x,z,[(r*.035+.05,t-.2),(r*.075+.1,t+r*.05),(r*.03+.05,t+r*.11),(r*.06+.08,t+r*.16),(.03,t+r*.34)] if gr else [(r*.08+.1,t),(.03,t+r*.34)],6 if gr else 4,(1,1,1),1,4)
def alminar(x,z,y,h,r,tin=AZU,n=10,nom='azu'):
    b=h*.24; caja('fa2' if nom!='azu' else 'azu',esq(x,z,r*2.5,r*2.5,0),y-3,y+b,r*2.5,(1,.97,.92)); torno('sil',x,z,[(r*1.55,y+b),(r*1.15,y+b+r)],8,(1,.95,.86),4,8,math.pi/8)
    q=y+b+r*.5; h1=h*.34; cu=lambda y_,r_:torno('sil',x,z,[(r_,y_-r_*1.1),(r_*1.18,y_-r_*.6),(r_*1.55,y_-r_*.2),(r_*1.62,y_),(r_*1.62,y_+1.1),(r_*1.5,y_+1.1),(r_*1.5,y_+.1),(r_*.9,y_+.1)],n,(1.12,1.02,.86),6,6)
    torno(nom,x,z,[(r,q),(r*.93,q+h1)],n,(1,1,1) if nom=='azu' else (1,.95,.86),4,h1/2); cu(q+h1,r*.95); q2=q+h1; h2=h*.22; torno(nom,x,z,[(r*.74,q2),(r*.70,q2+h2)],n,(1,1,1) if nom=='azu' else (1,.95,.86),3,h2/1.5); cu(q2+h2,r*.72)
    q3=q2+h2; torno('sil',x,z,[(r*.42,q3),(r*.42,q3+h*.07)],8,(1.1,1.,.86),3,6); cupula(x,z,q3+h*.07,r*.55,tin,10,0.,1.12); redondo(x,z,r*1.3,y+h*.92)
def ojiva(w,h0,n=6):          # medio perfil de arco apuntado: [(x, y)…] desde el arranque hasta la clave
    t=np.linspace(0,1,n+1); return [(w*math.cos(k*math.pi/2)**.85 if k<1 else 0.,h0+w*1.18*math.sin(k*math.pi/2)) for k in t]
def arcada(nom,a,b,yb,yt,paso,pil,g,y0=None,um=10.,tin=(1,1,1),clave=None,solido=True,intr='sil'):
    """pared de grueso g con arcos apuntados de verdad entre a y b. yb(p) = suelo; yt = altura de arriba (número o función del tramo 0..1)"""
    a,b=np.array(a,float),np.array(b,float); la=np.hypot(*(b-a)); d=(b-a)/la; no=np.array([d[1],-d[0]]); n=max(1,round(la/paso)); p=la/n;  w=(p-pil)/2; top=yt if callable(yt) else (lambda f:yt)
    P3=lambda l,y,s:(a[0]+d[0]*l+no[0]*g/2*s,y,a[1]+d[1]*l+no[1]*g/2*s)
    for i in range(n):
        c=(i+.5)*p; ya=top((i+.5)/n); ar=(clave if clave else ya-2.2)-w*1.18; ar=max(ar,1.); pf=ojiva(w,ar); suelo=min(yb(a+d*(c-w)),yb(a+d*(c+w)))-1.5; per=[(c-x_,y_) for x_,y_ in pf]+[(c+x_,y_) for x_,y_ in pf[::-1][1:]]
        for s in(1,-1):
            nn=(no[0]*s,0,no[1]*s)
            for l0,l1 in((c-p/2,c-w),(c+w,c+p/2)): quad(nom,[P3(l0,suelo,s),P3(l1,suelo,s),P3(l1,ar,s),P3(l0,ar,s)],(l0/um,-(ar-suelo)/um,l1/um,0.),nn,tin)
            q=[(c-p/2,ar)]+per+[(c+p/2,ar)]; v=[];u=[]
            for l,y_ in q: y1=top((l/la)); v+=[P3(l,y_,s),P3(l,y1,s)]; u+=[(l/um,-(y_-ar)/um),(l/um,-(y1-ar)/um)]
            mete(nom,v,np.tile(nn,(len(v),1)),u,np.tile(tin,(len(v),1)),rejilla(len(q),2))
        q=[(c-w,suelo)]+per+[(c+w,suelo)]; v=[];m=[];u=[]
        for k,(l,y_) in enumerate(q): v+=[P3(l,y_,1),P3(l,y_,-1)]; e=np.array([c-l,(ar-y_) if y_>ar else 0.]); e=e/(np.hypot(*e)+1e-6); m+=[(d[0]*e[0],e[1],d[1]*e[0])]*2; u+=[(0,k*.35),(g/8,k*.35)]
        mete(intr,v,m,u,np.tile(np.array(tin)*.8,(len(v),1)),rejilla(len(q),2))
        q=[(c-p/2,top(i/n)),(c+p/2,top((i+1)/n))]; quad(intr,[P3(q[0][0],q[0][1],1),P3(q[1][0],q[1][1],1),P3(q[1][0],q[1][1],-1),P3(q[0][0],q[0][1],-1)],(0,0,p/8,g/8),(0,1,0),tin)
        if solido:
            for l0,l1 in((c-p/2,c-w),(c+w,c+p/2)): macizo([(P3(l0,0,1)[0],P3(l0,0,1)[2]),(P3(l1,0,1)[0],P3(l1,0,1)[2]),(P3(l1,0,-1)[0],P3(l1,0,-1)[2]),(P3(l0,0,-1)[0],P3(l0,0,-1)[2])],min(top(i/n),top((i+1)/n)))
        macizo([(P3(c-p/2,0,1)[0],P3(c-p/2,0,1)[2]),(P3(c+p/2,0,1)[0],P3(c+p/2,0,1)[2]),(P3(c+p/2,0,-1)[0],P3(c+p/2,0,-1)[2]),(P3(c-p/2,0,-1)[0],P3(c-p/2,0,-1)[2])],min(top(i/n),top((i+1)/n)),True)
def merlones(nom,a,b,y,paso=3.,al=1.7,g=.8,tin=(1,1,1)):
    a,b=np.array(a,float),np.array(b,float); la=np.hypot(*(b-a)); n=max(1,int(la/paso)); yaw=math.atan2(-(b-a)[1],(b-a)[0])
    for i in range(n): c=a+(b-a)*(i+.5)/n; caja(nom,esq(c[0],c[1],paso*.55,g,yaw),y-.1,y+al,8.,tin,nom)
AD={k:[] for k in('puesto_a','puesto_b','puesto_c','anfora','palmera','columna','columna_g','columna_d','columna_rota','obelisco','esfinge','esfinge_p','faraon','chacal','camello','ballesta','mirador','portal','tienda','ventana','balcon','azotea','viento','farol','acacia','penasco','yardang','craneo','bloque','mata','sarcofago','tesoro','mano_g')}
def ad(k,p,y,yaw=0.,e=1.,pit=0.): AD[k].append([float(p[0]),float(y),float(p[1]),float(yaw),float(e),float(pit)])
yaw_=lambda s:float(math.atan2(*tg(s))); yawA=lambda s:float(math.atan2(*A.tg(s))); AN=[]; g_=lambda p:float(sB(SUELO,np.asarray(p,float)))
# ================================================================ la macrociudad
OCU=np.zeros((Z1-Z0,X1-X0),np.uint8)          # planta ocupada, a metro
def marca(pol,v=1): cv2.fillPoly(OCU,[np.round(np.asarray(pol,float)-[X0,Z0]).astype(np.int32)],v)
def libre(pol):
    p=np.round(np.asarray(pol,float)-[X0,Z0]).astype(np.int32); a=p.min(0); b=p.max(0)+1
    if (a<0).any() or b[0]>=X1-X0 or b[1]>=Z1-Z0: return False
    m=np.zeros((b[1]-a[1],b[0]-a[0]),np.uint8); cv2.fillPoly(m,[p-a],1); return not (OCU[a[1]:b[1],a[0]:b[0]]&m).any()
up=lambda M:cv2.resize(M.astype(F),(X1-X0,Z1-Z0),interpolation=cv2.INTER_LINEAR)
DMu,DPu,DAu,DCu,dmu=up(DM),up(DP),up(DA),up(DC),up(dm); DV,SV,_=R.rejilla(S_VIA[0]+of,S_VIA[1]+of); DVu=up(DV)
OCU[(DMu<13.5)|(DPu<13.5)|(DAu<7.5)|(DCu<9)|(dmu<106)]=1; OCU[(DVu<11)]=1; PLA=(up(np.where((LR>0)&(SM>400)&(SM<640)&(DM>12)&(GX<MZ[0]-60),1.,0.))>.5); OCU[PLA]=1          # la plaza abierta al pie de la mezquita
TIN=[(1.18,1.12,1.04),(1.26,1.12,.94),(1.16,1.02,.96),(1.28,1.04,.84),(1.02,1.12,1.18),(1.24,1.20,1.10),(1.24,.98,.88),(1.22,1.20,1.16),(1.12,1.18,1.20)]; CASAS=[0]
KIT=[]; TC=lambda c,k:np.array(c)*k
def pieza(k,p,y,yaw,e=1.): ad(k,(p[0],p[1]),y,yaw,e)
def rico(cx,cz,w,d,yaw,h,cara):
    """Casa a pie de calle: zócalo, bajos con portal y tiendas, cuerpos que vuelan o se retranquean, impostas, pilastras, almenas y azotea vivida"""
    r=np.random.default_rng(CASAS[0]+900); CASAS[0]+=1; tin=np.array(TIN[r.integers(9)])*r.uniform(.90,1.0); mk=[0,0,1,2,0,2][r.integers(6)]; mt=f'pa{mk}'; mf=f'fa{[r.integers(2),2,3][mk]}'; cl=np.array([1.12,1.05,.90])*r.uniform(.95,1.05)
    ez=np.array(cara,float); ez/=np.hypot(*ez); ex=np.array([ez[1],-ez[0]]); c0=np.array([cx,cz]); L3=lambda x,z:c0+ex*x+ez*z; yf=math.atan2(ez[0],ez[1]); pol=[L3(-w/2,-d/2),L3(w/2,-d/2),L3(w/2,d/2),L3(-w/2,d/2)]; marca(pol)
    gs=[g_(L3(x,d/2+2.)) for x in(-w/2,0,w/2)]; lo=min(gs); hi=max(max(gs),float(sB(SUELO,np.array(pol)).max())); y0=min(lo,float(sB(SUELO,np.array(pol)).min()))-2.; plano_=max(gs)-lo<1.5; yb=max(gs) if plano_ else hi; H1=5.4
    def muro(x0,x1,z0,z1,a,b,frente=True):          # cuerpo por pisos: así la sombra corta donde debe
        n=max(1,round((b-a)/3.7)); ys_=np.linspace(a,b,n+1)
        for i in range(n):
            for A_,B_,no in((L3(x0,z1),L3(x1,z1),ez),(L3(x1,z1),L3(x1,z0),ex),(L3(x0,z0),L3(x0,z1),-ex)): quad(mt if no is ez or a<yb+1 else mf,[(A_[0],ys_[i],A_[1]),(B_[0],ys_[i],B_[1]),(B_[0],ys_[i+1],B_[1]),(A_[0],ys_[i+1],A_[1])],(0,-(ys_[i+1]-a)*0-(ys_[i+1]-ys_[0])/10.+0,np.hypot(*(B_-A_))/10.,-(ys_[i]-ys_[0])/10.)[::1] if False else (0,1-(ys_[i+1]-ys_[0])/10.,np.hypot(*(B_-A_))/10.,1-(ys_[i]-ys_[0])/10.),(no[0],0,no[1]),tin)
        if a>yb+1:          # de lejos, cuando las piezas ya no se dibujan, la fachada pintada
            A_,B_=L3(x0+.5,z1+.05),L3(x1-.5,z1+.05); q0=L3((x0+x1)/2,z1); quad('l'+mf+'@%d_%d'%((q0[0]-X0)//60,(q0[1]-Z0)//60),[(A_[0],a,A_[1]),(B_[0],a,B_[1]),(B_[0],b-.5,B_[1]),(A_[0],b-.5,A_[1])],(0,-(b-a)/9.4,max(1,round((x1-x0)/9.4)),0),(ez[0],0,ez[1]),tin)
        A_,B_=L3(x0,z0),L3(x1,z0); quad(mf,[(A_[0],a,A_[1]),(B_[0],a,B_[1]),(B_[0],b,B_[1]),(A_[0],b,A_[1])],(0,-(b-a)/10,(x1-x0)/10,0),(-ez[0],0,-ez[1]),tin); return ys_
    def franja(x0,x1,z0,z1,y,sa,al,col):          # imposta: sale `sa` por el frente y los costados
        v=[(x0-sa,z1+sa),(x1+sa,z1+sa),(x1+sa,z0),(x0-sa,z0)]
        for a,b,no in((v[0],v[1],ez),(v[1],v[2],ex),(v[3],v[0],-ex)): A_,B_=L3(*a),L3(*b); quad('sil_d',[(A_[0],y,A_[1]),(B_[0],y,B_[1]),(B_[0],y+al,B_[1]),(A_[0],y+al,A_[1])],(0,.02,np.hypot(*(B_-A_))/16,.02+al/16),(no[0],0,no[1]),col)
        for yy,no in((y+al,1),(y,-1)): quad('sil_d',[(L3(*q)[0],yy,L3(*q)[1]) for q in v],(0,0,w/16,.06),(0,no,0),col*(1.05 if no>0 else .6))
    def pilar(x,z1,a,b,an=.8,sa=.28):
        for A_,B_,no in((L3(x-an/2,z1+sa),L3(x+an/2,z1+sa),ez),(L3(x+an/2,z1+sa),L3(x+an/2,z1),ex),(L3(x-an/2,z1),L3(x-an/2,z1+sa),-ex)): quad('sil_d',[(A_[0],a,A_[1]),(B_[0],a,B_[1]),(B_[0],b,B_[1]),(A_[0],b,A_[1])],(0,-(b-a)/8,.1,0),(no[0],0,no[1]),cl)
    def almena(x0,x1,z,y,tipo):          # remate recortado: escalonado o de punta
        n=max(2,int((x1-x0)/1.55)); a=(x1-x0)/n; f=[(-.42,0),(.42,0),(.42,.55),(.24,.55),(.24,1.0),(0,1.45),(-.24,1.0),(-.24,.55),(-.42,.55)] if tipo else [(-.40,0),(.40,0),(.46,.6),(.30,1.0),(0,1.5),(-.30,1.0),(-.46,.6)]
        for i in range(n):
            xc=x0+a*(i+.5); 
            for zz,sg in((z,1),(z-.42,-1)): v=[(L3(xc+u_*a,zz)[0],y+q_,L3(xc+u_*a,zz)[1]) for u_,q_ in f]; mete('sil_d',v,np.tile([ez[0]*sg,0,ez[1]*sg],(len(v),1)),[(u_/16+.5,.03-q_/22) for u_,q_ in f],np.tile(cl,(len(v),1)),[[0,k,k+1] for k in range(1,len(f)-1)])
    def tejado(x0,x1,z0,z1,y): quad('sil',[(L3(a,b)[0],y,L3(a,b)[1]) for a,b in((x0,z0),(x1,z0),(x1,z1),(x0,z1))],(0,0,w/16,d/16),(0,1,0),tin*np.array([1.02,.98,.92]))
    hw_=w/2; top1=yb+H1+3.7*r.integers(1,3) if h>13 else yb+max(h,8.8); alto=yb+h; modo=r.integers(3) if h>13 else 0
    muro(-hw_,hw_,-d/2,d/2,y0,yb+H1) if not plano_ else muro(-hw_,hw_,-d/2,d/2,y0,yb+H1); muro(-hw_,hw_,-d/2,d/2,yb+H1,top1); macizo(pol,top1)
    franja(-hw_,hw_,-d/2,d/2,yb-.1 if plano_ else lo,.14,.75,cl*.9); franja(-hw_,hw_,-d/2,d/2,yb+H1-.35,.30,.42,cl); franja(-hw_,hw_,-d/2,d/2,top1-.5,.42,.5,cl)
    for x in(-hw_+.4,hw_-.4): pilar(x,d/2,y0+1,top1-.5)
    nb=max(2,round(w/4.9)); xs=[(-hw_+.7)+(w-1.4)*(i+.5)/nb for i in range(nb)]; ip=r.integers(nb)
    if plano_:
        for i,x in enumerate(xs):
            yy=g_(L3(x,d/2+1.)); yy=min(yy,yb)
            if i==ip: pieza('portal',L3(x,d/2),yy,yf,.92); 
            else: pieza('tienda',L3(x,d/2),yy,yf,min(1.,(w-1.4)/nb/5.2)*1.02)
        for x in((xs[0]+xs[-1])/2-w*.36,(xs[0]+xs[-1])/2+w*.36):
            if r.random()<.5: q=L3(x,d/2+1.3); pieza('farol',L3(x,d/2+.3),yb+3.4,yf,.85); FAR.append((q[0],yb+3.9,q[1]))
    def piso(x0,x1,z,a,b,pm):
        n=max(1,round((b-a)/3.7)); nn=max(1,round((x1-x0)/4.9)); cen=[x0+(x1-x0)*(i+.5)/nn for i in range(nn)]; mi=r.integers(nn); bi=r.integers(nn)
        for k in range(n):
            y=a+(b-a)*k/n
            for i,x in enumerate(cen):
                u=r.random()
                if i==mi and k<n and u<pm: pieza('mirador',L3(x,z),y+.05,yf,.80)
                elif i==bi and u<.5: pieza('balcon',L3(x,z),y+.12,yf,.78)
                elif u<.93:
                    if (x1-x0)/nn>4.4 and r.random()<.55: [pieza('ventana',L3(x+q*1.12,z),y+.45,yf,.74) for q in(-1,1)]
                    else: pieza('ventana',L3(x,z),y+.35,yf,.86)
        for sg in(1,-1):          # los costados que asoman
            if r.random()<.7:
                for k in range(n): q=L3(sg*(x1 if sg>0 else -x0),z-2.6); pieza('ventana',q,a+(b-a)*k/n+.4,yf+sg*math.pi/2,.78)
    piso(-hw_+.7,hw_-.7,d/2,yb+H1,top1-.3,.55); x0,x1,z0,z1=-hw_,hw_,-d/2,d/2; yt=top1
    if modo and alto-top1>4.5:          # segundo cuerpo: vuela sobre ménsulas o se retira dejando terraza
        if modo==1: x0,x1,z1=-hw_+.0,hw_-.0,d/2+.85
        else: q=r.choice([-1,1]); x0,x1,z1=(-hw_+(w*.30 if q>0 else 0),hw_-(w*.30 if q<0 else 0),d/2-3.)
        if modo==2: tejado(-hw_,hw_,-d/2,d/2,top1-.02); almena(-hw_,hw_,d/2,top1,r.integers(2)); xq=(-hw_+x0)/2 if x0>-hw_ else (hw_+x1)/2; pieza('azotea',L3(xq*.98,-.5),top1,yf+math.pi/2,min(1.,w*.30/4.6)*.8)
        else:
            quad('sil_d',[(L3(a,b)[0],top1,L3(a,b)[1]) for a,b in((x0,d/2),(x1,d/2),(x1,z1),(x0,z1))],(0,0,1,.05),(0,-1,0),cl*.5)
            for i in range(max(3,int(w/1.5))): xm=x0+.4+(w-.8)*i/(max(3,int(w/1.5))-1); A_=[(xm-.14,d/2,top1-1.0),(xm-.14,z1-.1,top1-.05),(xm-.14,d/2,top1)]; [quad('sil_d',[(L3(xm-.14+q_,d/2)[0],top1-1.,L3(xm-.14+q_,d/2)[1]),(L3(xm+.14,d/2)[0],top1-1.,L3(xm+.14,d/2)[1]),(L3(xm+.14,z1-.1)[0],top1-.05,L3(xm+.14,z1-.1)[1]),(L3(xm-.14+q_,z1-.1)[0],top1-.05,L3(xm-.14+q_,z1-.1)[1])],(0,0,.05,.1),(ez[0],-1,ez[1]),(.62,.40,.24)) for q_ in(0,)]
        muro(x0,x1,z0,z1,top1,alto); macizo([L3(x0,z0),L3(x1,z0),L3(x1,z1),L3(x0,z1)],alto); franja(x0,x1,z0,z1,alto-.5,.40,.5,cl); [pilar(x,z1,top1,alto-.5,.6,.2) for x in(x0+.3,x1-.3)]; piso(x0+.5,x1-.5,z1,top1+(.0),alto-.3,.75); yt=alto
    tejado(x0,x1,z0,z1,yt-.9+.88); almena(x0,x1,z1,yt,r.integers(2)); ww=x1-x0; xm=(x0+x1)/2; u=r.random()
    if u<.34: rr=min(ww*.30,d*.32); q=L3(xm,-1.); cupula(q[0],q[1],yt,rr,[AZU,ORO,VER,BLA,AZU][r.integers(5)],14,.42); macizo(esq(q[0],q[1],rr*1.5,rr*1.5,0),yt+rr*1.3)
    elif u<.72: pieza('azotea',L3(xm-ww*.16,.6),yt,yf,.92); pieza('viento',L3(xm+ww*.30,-d*.22),yt-.4,yf,r.uniform(.7,1.05))
    else: a_,b_=xm-ww*.32,xm+ww*.10; z2=d*.12; muro(a_,b_,-d*.35,z2,yt,yt+4.); franja(a_,b_,-d*.35,z2,yt+3.6,.25,.4,cl); tejado(a_,b_,-d*.35,z2,yt+4.); macizo([L3(a_,-d*.35),L3(b_,-d*.35),L3(b_,z2),L3(a_,z2)],yt+4.); pieza('ventana',L3((a_+b_)/2,z2),yt+.35,yf,.86); cupula(*L3((a_+b_)/2,-d*.12),yt+4.,min(b_-a_,d*.4)*.34,[AZU,ORO,VER][r.integers(3)],10,.25,suf='_p'); pieza('azotea',L3(xm+ww*.30,.2),yt,yf,.7)
FAR=[]          # faroles encendidos: dan luz a su trozo de calle
def edificio(cx,cz,w,d,yaw,h,det=1,k=None):
    pol=esq(cx,cz,w,d,yaw); hs=sB(SUELO,pol); y0=float(hs.min())-1.; yb=float(hs.max()); y1=yb+h; r=np.random.default_rng(CASAS[0]+77); CASAS[0]+=1; f=f'fa{[0,1,1,2,3,1,0][r.integers(7)] if k is None else k}'; tin=np.array(TIN[r.integers(9)])*r.uniform(.92,1.06); marca(pol); macizo(pol,y1); um=9.4
    if det>1:          # planta baja con puertas y tiendas en la cara de la calle, y las demás lisas
        ce=pol.mean(0); bj=yb+4.7
        for i in range(4):
            a,b=pol[i],pol[(i+1)%4]; m=(a+b)/2-ce
            if c2(b-a,m)>0: a,b=b,a
            hh=[float(sB(SUELO,p+m/np.hypot(*m)*2.)) for p in(a,(a+b)/2,b)]; la=np.hypot(*(b-a)); n=max(1,round(la/4.8)); lo=min(hh); q0=lo-.4; k_=max(1,round(la/um)); no=(m[0],0,m[1])
            if max(hh)-lo>1.6: q1=max(hh)+.6; quad('sil',[(a[0],lo-2,a[1]),(b[0],lo-2,b[1]),(b[0],q1,b[1]),(a[0],q1,a[1])],(0,-(q1-lo+2)/16,la/16,0),no,tin)
            else:
                q1=lo+4.6
                for j in range(n): p,q=a+(b-a)*j/n,a+(b-a)*(j+1)/n; T=[ej(0,0),ej(1,0),ej(1,0),ej(2,0),ej(3,0),ej(1,0)][r.integers(6)]; quad('casas',[(p[0],q0,p[1]),(q[0],q0,q[1]),(q[0],q1,q[1]),(p[0],q1,p[1])],T,no,tin*1.1)
            quad(f,[(a[0],q1,a[1]),(b[0],q1,b[1]),(b[0],y1,b[1]),(a[0],y1,a[1])],(0,-(y1-q1)/um,k_,0),no,tin)
        for i in range(4):          # miradores de madera en voladizo
            if r.random()<.5:
                a,b=pol[i],pol[(i+1)%4]; m=(a+b)/2-ce; m/=np.hypot(*m); c=a+(b-a)*r.uniform(.3,.7)+m*.7; yy=bj+r.uniform(.6,max(.7,h-10)); 
                if yy+4<y1: caja('casas_m',esq(c[0],c[1],3.2,1.6,math.atan2(-(b-a)[1],(b-a)[0])),yy,yy+3.6,3.4,(1,1,1),'sil'); po_=esq(c[0],c[1],3.2,1.6,math.atan2(-(b-a)[1],(b-a)[0])); quad('sil',[(q_[0],yy,q_[1]) for q_ in po_],(0,0,.2,.1),(0,-1,0),(.5,.4,.3))
    else:
        caja(f,pol,y0,y1,um,tin,None); ce=pol.mean(0)
        if det:
            for yy,sa,al in((y1-.55,.35,.55),)+(((yb+5.,.22,.4),) if h>9 else ()): P2=ce+(pol-ce)*(1+sa/np.hypot(*(pol-ce).T))[:,None]*1.; caja('sil_d',P2,yy,yy+al,16.,tin*1.05,None); quad('sil_d',[(q[0],yy,q[1]) for q in P2],(0,0,1,.05),(0,-1,0),tin*.55)
            if h>11 and r.random()<.6: a_=esq(cx+math.cos(yaw)*w*r.choice([-.2,.2]),cz-math.sin(yaw)*w*r.choice([-.2,.2]),w*.56,d*.72,yaw); hh=r.uniform(4,9); caja(f,a_,y1,y1+hh,um,tin,'sil'); macizo(a_,y1+hh); P2=a_.mean(0)+(a_-a_.mean(0))*1.05; caja('sil_d',P2,y1+hh-.5,y1+hh,16.,tin*1.05,None)
    # pretil y azotea hundida
    ce=pol.mean(0); inn=ce+(pol-ce)*(1-1.1/np.hypot(*(pol-ce).T))[:,None]; ya=y1-1.1
    for i in range(4):
        a,b,c,e=pol[i],pol[(i+1)%4],inn[(i+1)%4],inn[i]; quad('sil_p',[(a[0],y1,a[1]),(b[0],y1,b[1]),(c[0],y1,c[1]),(e[0],y1,e[1])],(0,0,w/16,.05),(0,1,0),tin*1.08)
        if det: m=(ce-(a+b)/2); quad('sil_p',[(e[0],ya,e[1]),(c[0],ya,c[1]),(c[0],y1,c[1]),(e[0],y1,e[1])],(0,0,w/16,.07),(m[0],0,m[1]),tin*.9)
    quad('sil',[(p[0],ya if det else y1-.02,p[1]) for p in (inn if det else pol)],(0,0,w/16,d/16),(0,1,0),tin*np.array([1.06,1.,.92])); u=r.random()
    if u<.30 and min(w,d)>9: rr=min(w,d)*r.uniform(.24,.36); cupula(cx,cz,ya,rr,[AZU,ORO,VER,BLA,BLA,AZU][r.integers(6)],10 if det else 8,.3 if det else 0.,suf='' if rr>5 else '_p'); macizo(esq(cx,cz,rr*1.5,rr*1.5,yaw),y1+rr*1.1)
    elif u<.62: w2,d2=w*r.uniform(.35,.6),d*r.uniform(.4,.7); o=np.array([math.cos(yaw),-math.sin(yaw)])*(w-w2)*.35*r.choice([-1,1]); h2=r.uniform(3.4,8); p2=esq(cx+o[0],cz+o[1],w2,d2,yaw); caja(f,p2,ya,ya+h2,um,tin,'sil'); macizo(p2,ya+h2)
    elif u<.74: o=np.array([math.cos(yaw),-math.sin(yaw)])*w*.28; p2=esq(cx+o[0],cz+o[1],3.,3.,yaw); caja('fa3',p2,ya,ya+r.uniform(7,11),9.,tin,'sil')          # torre de viento
    return y1
# --- la gran mezquita, en lo alto
cx,cz=MZ; y=MY; K=1.45; caja('sil',esq(cx,cz,132*K,132*K,0),y-14,y+4,16.,(1.08,1.,.88),'sil'); macizo(esq(cx,cz,132*K,132*K,0),y+4); y+=4
caja('azu',esq(cx,cz+8,84*K,84*K,0),y,y+30,15.,(1,1,1),'sil'); macizo(esq(cx,cz+8,84*K,84*K,0),y+30); caja('sil',esq(cx,cz+8,86*K,86*K,0),y+29.5,y+32,16.,(1.2,1.1,.92),'sil'); caja('azu',esq(cx,cz+8,60*K,60*K,0),y+32,y+48,16.,(1,1,1),'sil'); caja('sil',esq(cx,cz+8,61.5*K,61.5*K,0),y+47.5,y+49.5,16.,(1.2,1.1,.92),'sil'); macizo(esq(cx,cz+8,60*K,60*K,0),y+49)
cupula(cx,cz+8,y+49,27*K,AZU,32,.42,1.08); macizo(esq(cx,cz+8,40*K,40*K,0),y+94); redondo(cx,cz+8,16,y+106)
for a,b in((0,-1),(1,0),(0,1),(-1,0)): cupula(cx+a*31*K,cz+8+b*31*K,y+32,13.5*K,ORO,20,.25)
for a in(-1,1):
    for b in(-1,1): cupula(cx+a*34*K,cz+8+b*34*K,y+32,7.5*K,VER,14,.3); alminar(cx+a*57*K,cz+b*57*K,y,148.,6.4,ORO,12)
for a in(-1,1): alminar(cx+a*46*K,cz+8,y+2,112.,4.8,AZU,12)
for b in(-1,1): caja('azu',esq(cx,cz+8+b*43*K,26*K,7*K,0),y,y+46,24.,(1,1,1),'sil'); caja('sil',esq(cx,cz+8+b*43*K,27.4*K,8*K,0),y+45.5,y+48,16,(1.2,1.1,.92),'sil'); macizo(esq(cx,cz+8+b*43*K,26*K,7*K,0),y+48); [alminar(cx+s_*15*K,cz+8+b*44*K,y,66.,2.8,ORO,8) for s_ in(-1,1)]
for a in(-1,1): arcada('azu',(cx+a*63*K,cz-60*K),(cx+a*63*K,cz+60*K),lambda p:y+1.,y+16.,11.,2.2,4.,um=15.,solido=False)
arcada('azu',(cx-60*K,cz-63*K),(cx+60*K,cz-63*K),lambda p:y+1.,y+16.,11.,2.2,4.,um=15.,solido=False)
for k in range(7):
    for a in(-1,1): cupula(cx+a*63*K,cz-54*K+k*18*K,y+16.,4.6,BLA,12,.2)
# --- el alcázar, sobre la otra colina: la carretera pasa por debajo de sus torres
def puerta_m(s,w,h,grue,nom='azu',tr=9.,ht=None,tin=(1,1,1)):          # puerta monumental: arco apuntado entre dos torres con cúpula
    a,b=sl(s,w/2+4),sl(s,-w/2-4); arcada(nom,a,b,lambda p:float(ys(s)),float(ys(s))+h,w+8,8.,grue,um=13.,tin=tin,clave=float(ys(s))+h*.72); t=tg(s); yb=float(ys(s)); ht=ht or h*1.12
    for q in(1,-1):
        c=sl(s,q*(w/2+4+tr*.8)); y0=min(g_(c),yb)-3; torno('sil',c[0],c[1],[(tr*1.12,y0),(tr*1.05,yb+6),(tr,yb+6.2)],16,(1,.95,.86),8,8); torno(nom,c[0],c[1],[(tr,yb+6),(tr*.96,yb+ht)],16,tin,6,ht*.5); torno('sil',c[0],c[1],[(tr*.96,yb+ht-2),(tr*1.2,yb+ht),(tr*1.2,yb+ht+2.2),(tr*1.08,yb+ht+2.2),(tr*1.08,yb+ht+.2),(tr*.6,yb+ht+.2)],16,(1.1,1.,.86),10,8); cupula(c[0],c[1],yb+ht,tr*.86,ORO if q>0 else AZU,16,.35); redondo(c[0],c[1],tr,yb+ht+tr); marca(esq(c[0],c[1],tr*2.4,tr*2.4,0))
    n=sl(s,0); merlones('sil',sl(s-grue*.4*0,w/2),sl(s,-w/2),yb+h,2.6,2.2,1.,(1.1,1,.86))
puerta_m(66.,24,38,8.,'azu',11.)
sa_=sd(-134,925); puerta_m(sa_,22,34,9.,'fa3',9.,tin=(1.05,.98,.9))
for dx,dz,w,h in((-58,-34,34,40),(-66,14,40,54),(-54,58,28,34),(50,22,26,34)):
    c=np.array([-134+dx,925+dz]); y1=edificio(c[0],c[1],w,w*.9,.1,h,1,3); cupula(c[0],c[1],y1-1,w*.36,ORO,18,.4); [alminar(c[0]+a*w*.5,c[1]+b*w*.45,g_(c)-2,h*1.35,2.2,ORO,8,'fa3') for a,b in((-1,-1),(1,1))]
# --- viaducto sobre los barrios bajos
kq=np.argmin(cKDTree(en(np.arange(S_VIA[0],S_VIA[1],1.))).query(A.en(np.arange(0,A.fin,1.)))[0]); SX_=sd(*A.en(float(kq))); print('cruce',A.en(float(kq)),SX_)
def viaducto(s0,s1,paso,pil,g,sx):          # sx: donde pasa el zoco por debajo, que caiga en mitad de un ojo
    co=np.arange(sx-paso*30.5,s1+paso,paso); co=np.r_[s0,co[(co>s0+paso*.45)&(co<s1-paso*.45)],s1]
    for a,b in zip(co[:-1],co[1:]):
        arcada('sil',en(a),en(b),g_,lambda f,a=a,b=b:float(ys(a+(b-a)*np.clip(f,0,1)))-.05,(b-a),pil,g,um=16.,tin=(1.05,.96,.84)); pol=np.concatenate([sl(np.array([a,b]),np.full(2,g/2)),sl(np.array([b,a]),np.full(2,-g/2))]); 
        for k in range(8): a_,b_=a+(b-a)*k/8,a+(b-a)*(k+1)/8; macizo(np.concatenate([sl(np.array([a_,b_]),np.full(2,g/2)),sl(np.array([b_,a_]),np.full(2,-g/2))]),float(ys((a_+b_)/2)),True)
        TT_=0
        for q in(1,-1): p0,p1=sl(a,q*(g/2-.4)),sl(b,q*(g/2-.4)); ya,yb=float(ys(a)),float(ys(b)); no=tg((a+b)/2); [quad('sil',[(p0[0],ya-.4,p0[1]),(p1[0],yb-.4,p1[1]),(p1[0],yb+1.1,p1[1]),(p0[0],ya+1.1,p0[1])],(0,0,1.4,.08),(no[1]*k,0,-no[0]*k),(1.1,1,.86)) for k in(1,-1)]
viaducto(S_VIA[0]-6,S_VIA[1]+6,33.,5.,23.,SX_)
# acueducto que cruza la avenida y se pierde entre los tejados
arcada('sil',(-260.5,226),(264.5,214),lambda p:g_(p),33.,25.,4.,4.2,um=16.,tin=(1.08,.98,.84),clave=29.)
# --- murallas
for i in range(len(MUR)):
    a,b=MUR[i],MUR[(i+1)%len(MUR)]; la=np.hypot(*(b-a)); n=max(1,round(la/62)); 
    for k in range(n):
        p,q=a+(b-a)*k/n,a+(b-a)*(k+1)/n; hu=[]          # huecos: las puertas
        for f0,f1 in((0.,1.),):
            m=(p+q)/2; cerca=min(np.min(np.hypot(*(en(np.array([66.,S_CIU[1]]))-c_).T)) for c_ in(p+(q-p)*.25,m,p+(q-p)*.75)); cz_=min(np.hypot(*(A.en(A.sd(-10,1010))-c_)) for c_ in(p+(q-p)*.25,m,p+(q-p)*.75))
            if cerca<36 or cz_<24: continue
            ce=np.array([0,600.]); y0=min(g_(p),g_(q))-4; yaw=math.atan2(-(q-p)[1],(q-p)[0]); caja('sil',esq(m[0],m[1],np.hypot(*(q-p)),7.,yaw),y0,25.,16.,(1.,.90,.74),'sil'); macizo(esq(m[0],m[1],np.hypot(*(q-p)),7.,yaw),25.)
            if m[1]<100 or m[1]>985: merlones('sil',p,q,25.,4.4,2.4,1.4,(1.,.90,.74))
        torno('sil',p[0],p[1],[(8.4,g_(p)-5),(7.2,29),(8.4,31),(8.4,34),(7.4,34),(7.4,31.6),(0,31.6)],12,(1.,.90,.74),4,16) if min(np.hypot(*(en(66.)-p)),np.hypot(*(en(S_CIU[1])-p)),np.hypot(*(A.en(A.sd(-10,1010))-p)))>24 else None; redondo(p[0],p[1],7.5,33) if min(np.hypot(*(en(66.)-p)),np.hypot(*(en(S_CIU[1])-p)),np.hypot(*(A.en(A.sd(-10,1010))-p)))>24 else None
for sg in(1,-1): c=sl(S_CIU[1],sg*17); torno('fa3',c[0],c[1],[(7.,g_(c)-22),(6.4,44)],14,(1.05,.98,.9),4,9.4); torno('sil',c[0],c[1],[(6.4,42),(8,44),(8,46.4),(7,46.4),(7,44.2),(3,44.2)],14,(1.1,1,.86),8,8); cupula(c[0],c[1],44.2,5.6,AZU,14,.3); redondo(c[0],c[1],6.8,50)
c0=A.sd(-10,1010); arcada('sil',A.sl(c0,20),A.sl(c0,-20),lambda p:0.,25.,40.,24.,8.,um=16.,tin=(1.,.92,.78),clave=15.)
# --- mezquitas de barrio y torres altas: puntos de referencia en cada curva
for x,z,r,h in((-150,214,11,62),(96,190,12,70),(330,330,13,78),(-215,480,12,72),(330,640,12,74),(-60,520,9,58),(90,760,11,60),(-190,660,10,64),(-300,620,13,70),(-40,900,9,52),(120,300,10,60),(-250,330,12,66),(-280,900,11,64),(-60,340,8,50)):
    p=esq(x,z,r*3.0,r*2.6,.12); 
    for dx,dz in((0,0),(10,0),(-10,0),(0,10),(0,-10),(16,8),(-16,-8),(20,-14),(-20,14)):
        p=esq(x+dx,z+dz,r*3.0,r*2.6,.12)
        if libre(p): break
    else: continue
    x+=dx; z+=dz; marca(p); y0=float(sB(SUELO,p).max()); caja('azu',p,float(sB(SUELO,p).min())-1,y0+r*1.0,r*.9,(1,1,1),'sil'); caja('sil',esq(x,z,r*3.1,r*2.7,.12),y0+r*.98,y0+r*1.12,16.,(1.1,1.,.86),'sil'); macizo(p,y0+r*1.1); cupula(x,z,y0+r*1.1,r*.95,[AZU,VER,ORO][int(x)%3],18,.35); macizo(esq(x,z,r*1.3,r*1.3,.1),y0+r*2.2); alminar(x-r*1.35,z-r*1.15,y0,h,r*.21+.6,[ORO,AZU,VER][int(z)%3],10)
# --- calles: primero las fachadas que dan a la avenida y al zoco, luego se rellena todo
def frente(sl_,yw,s0,s1,off,hmin,hmax,sg,paso=(12,19)):
    s=s0
    while s<s1:
        w=rg.uniform(*paso); d=rg.uniform(12,17); c=sl_(s+w/2,sg*(off+d/2)); yaw=yw(s+w/2)-math.pi/2
        for q in(0,1.6,3.2):
            c=sl_(s+w/2,sg*(off+q+d/2)); p=esq(c[0],c[1],w-.5,d,yaw)
            if off>25 and libre(p): edificio(c[0],c[1],w-.5,d,yaw,rg.uniform(hmin,hmax)*(1.55 if rg.random()<.18 else 1),1); break
            if libre(p): h=rg.uniform(hmin,hmax)*(1.55 if rg.random()<.18 else 1); rico(c[0],c[1],w-.5,d,yaw,h,sl_(s+w/2,0.)-c); break
        s+=w+(rg.uniform(2,5) if rg.random()<.14 else 0)
for sg in(1,-1):
    frente(sl,yaw_,84,S_VIA[0]-4,14.2,11,24,sg); frente(sl,yaw_,S_VIA[1]+10,S_CIU[1]-24,14.2,9,20,sg); frente(A.sl,yawA,6,A.fin-190,8.2,8,19,sg,(9,14))
    for l0 in(33.,52.): frente(sl,yaw_,84,S_VIA[0]-4,l0,12,30,sg)
nb=CASAS[0]
for vu in range(3):
    for gz_ in np.arange(74,1010,19. if vu==0 else 13.):
        for gx_ in np.arange(-390,432,19. if vu==0 else 13.):
            x,z=gx_+rg.uniform(-4,4),gz_+rg.uniform(-4,4); w,d=(rg.uniform(13,20),rg.uniform(13,20)) if vu==0 else (rg.uniform(8.5,13),rg.uniform(8.5,13)); p=esq(x,z,w+1.6,d+1.6,.1*math.sin(x*.02)+.1)
            if libre(p): lej=min(float(sB(DM,np.array([x,z]))),float(sB(DP,np.array([x,z]))),float(sB(DA,np.array([x,z]))),float(sB(DV,np.array([x,z])))); edificio(x,z,w,d,.1*math.sin(x*.02)+.1,(rg.uniform(8,19) if float(sB(dm,np.array([x,z])))>175 else rg.uniform(7,12))*(1.6 if rg.random()<.09 else 1),1 if lej<90 else 0)
print('piezas de fachada',sum(len(AD[k]) for k in('mirador','portal','tienda','ventana','balcon')),'edificios',CASAS[0],'de ellos a la calle',nb)
# --- puentes de casa a casa por encima de la avenida y del zoco, toldos, puestos y farolas
for s in(130.,300.,):
    yb=float(ys(s)); a,b=sl(s,15.2),sl(s,-15.2); arcada('fa2',a,b,lambda p:yb+3,yb+19.,30.4,3.,6.,um=9.4,clave=yb+12.5,solido=False); cupula(*en(s),yb+19.,2.6,AZU,12,.3)
for s in np.arange(60,A.fin-200,78.): 
    yb=float(A.y(s))
    if float(sB(DV,A.en(s)))<30 or float(sB(DR,A.en(s)))<26: continue
    arcada('fa0',A.sl(s,9.),A.sl(s,-9.),lambda p:yb+2,yb+15.,18.,2.6,7.,um=9.4,clave=yb+7.8,solido=False)
def toldos(sl_,y_,s0,s1,an,paso,alt):
    s=s0
    while s<s1:
        lar=rg.uniform(3.5,6.5); y0=float(y_(s))+alt+rg.uniform(-.6,1.6); T=ej(*[(2,3),(3,3),(3,2)][rg.integers(3)]); nn=6; v=[];u=[]
        for i in range(nn+1):
            f=i/nn
            for sg in(0,1): c=sl_(s+sg*lar,an-2*an*f); v.append((c[0],y0-1.5*math.sin(math.pi*f)+(.5 if sg else 0),c[1])); u.append((T[0]+(T[2]-T[0])*f,T[1]+(T[3]-T[1])*sg))
        mete('toldos',v,np.tile([0,1,0],(len(v),1)),u,np.tile([1.,.97,.9],(len(v),1)),rejilla(nn+1,2)); s+=paso*rg.uniform(.7,1.3)
toldos(sl,ys,96,S_VIA[0]-20,14.2,19,8.5); toldos(A.sl,A.y,10,A.fin-195,8.,13,6.4); toldos(sl,ys,S_VIA[1]+20,S_CIU[1]-30,14.2,22,8.5)
for sg in(1,-1):
    s=88.+(7 if sg>0 else 0)
    while s<S_CIU[1]-20:
        if not S_VIA[0]-12<s<S_VIA[1]+12 and abs(s-66)>14 and abs(s-sa_)>18:
            y=float(ys(s)); ad('puesto_'+'abc'[rg.integers(3)],sl(s,sg*11.6),y,yaw_(s)-sg*math.pi/2,1.)
            if rg.random()<.6: ad('anfora',sl(s+5.4,sg*12.2),float(ys(s+5.4)),rg.uniform(0,6),rg.uniform(.8,1.3))
            if rg.random()<.12: ad('camello',sl(s+9,sg*11),float(ys(s+9)),yaw_(s)+rg.uniform(-.5,.5),1.)
        s+=rg.uniform(17,27)
    s=14.
    while s<A.fin-195:
        ad('puesto_'+'abc'[rg.integers(3)],A.sl(s,sg*6.4),float(A.y(s)),yawA(s)-sg*math.pi/2,.86)
        if rg.random()<.6: ad('anfora',A.sl(s+5,sg*6.8),float(A.y(s+5)),rg.uniform(0,6),rg.uniform(.8,1.2))
        s+=rg.uniform(14,23)
for s in np.arange(90,S_CIU[1]-10,26.):
    for sg in(1,-1):
        if not S_VIA[0]<s<S_VIA[1]: p=sl(s,sg*13.6); AN.append((p[0],float(ys(s))+5.4,p[1]))
for s in np.arange(20,A.fin-195,20.): p=A.sl(s,7.6*(1 if int(s/20)%2 else -1)); AN.append((p[0],float(A.y(s))+4.6,p[1]))
for i in range(90):
    x,z=rg.uniform(-380,420),rg.uniform(80,1000); q=esq(x,z,3,3,0)
    if libre(q): ad('palmera',(x,z),g_((x,z)),rg.uniform(0,6),rg.uniform(1.,1.7))
for i in range(46):
    s=rg.uniform(400,640); l=rg.uniform(18,100); p=sl(s,l); q=np.round(p-[X0,Z0]).astype(int)
    if PLA[q[1],q[0]]: ad('palmera',p,g_(p)-.2,rg.uniform(0,6),rg.uniform(1.2,1.9)); redondo(p[0],p[1],.6,g_(p)+9)
for i in range(14): s=rg.uniform(-60,40); l=rg.choice([-1,1])*rg.uniform(24,70); p=sl(s,l); ad('palmera',p,g_(p),rg.uniform(0,6),rg.uniform(1.1,1.7)); redondo(p[0],p[1],.6,9)
# ================================================================ dunas: el costillar de la bestia, el coloso hundido y la caravana
def tubo3(nom,pts,rs,n,tin,vm=8.):
    pts=np.array(pts,float); b=np.arange(n+1)*TAU/n; v=[];m=[];u=[]; la=np.r_[0,np.cumsum(np.linalg.norm(np.diff(pts,axis=0),axis=1))]
    for i,q_ in enumerate(pts):
        d=pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)]; d/=np.linalg.norm(d); e=np.cross(d,[.3,.1,1.]); e/=np.linalg.norm(e); f=np.cross(d,e)
        for x in b: w=e*math.cos(x)+f*math.sin(x); v.append(q_+w*rs[i]); m.append(w); u.append((x/TAU*2,la[i]/vm))
    mete(nom,v,m,u,np.tile(tin,(len(v),1)),rejilla(len(pts),n+1))
HUE=(1.12,1.08,.98); s0=S_DUN[0]+120
for i in range(15):          # costillas que saltan por encima de la carretera
    s=s0+i*13.; e=math.sin(math.pi*(i+1.5)/17)**.6; w=26*e+5; al=30*e+6; c=en(s); d=tg(s); no=np.array([d[1],-d[0]]); yb=float(ys(s)); rota=i in(3,9)
    for sg in(1,-1):
        t=np.linspace(0,1 if not(rota and sg>0) else .55,8); pts=[]
        for k in t: a=-.28+k*1.76; p=c+no*sg*w*math.cos(a); pts.append((p[0],yb+al*math.sin(a),p[1]))
        base=c+no*sg*w*math.cos(-.1); tubo3('sil_h',pts,[1.5*e*(1-.55*k)+.5 for k in t],7,HUE); redondo(base[0],base[1],1.7,yb+al*.5)
    if i<14: q=en(s+13.); tubo3('sil_h',[(c[0],yb+al+1.2,c[1]),((c[0]+q[0])/2,yb+al+2.8,(c[1]+q[1])/2),(q[0],float(ys(s+13))+30*math.sin(math.pi*(i+2.5)/17)**.6+7.2,q[1])],[2.1*e,2.9*e,2.*e],7,HUE)
s=s0+15*13+34; p=sl(s,25); ad('craneo',p,g_(p)-.8,yaw_(s)-.35,2.); redondo(p[0],p[1],9.,g_(p)+16); p=sl(s+16,21); redondo(p[0],p[1],5.,g_(p)+9)
for s,l,h,gi,e in((S_DUN[0]+70,46,17.,.4,2.4),(S_DUN[0]+400,50,26.,.5,2.8)): p=sl(s,l); y=g_(p); ad('faraon',p,y-h,yaw_(s)+math.pi+gi,e); redondo(p[0],p[1],5.4*e,y+22*e-h)
p=sl(S_DUN[0]+375,-34); ad('mano_g',p,g_(p)-5,yaw_(S_DUN[0]+375)+math.pi*.5,3.); redondo(p[0],p[1],8,g_(p)+24)
for i in range(7): p=sl(S_DUN[0]+20+i*6,26+2.5*math.sin(i)); ad('camello',p,g_(p),yaw_(S_DUN[0]+20)+.1,1.05); redondo(p[0],p[1],1.1,2.6+g_(p))
for s,l,k,e,h in((S_DUN[0]+60,-24,'columna_g',1.,9.),(S_DUN[0]+95,24,'columna_rota',2.,3.),(S_DUN[0]+392,-22,'obelisco',2.,9.),(S_DUN[0]+440,24,'columna_g',1.,14.),(S_DUN[0]+470,-24,'columna_rota',2.2,2.)): p=sl(s,l); y=g_(p)-h; ad(k,p,y,1.,e); redondo(p[0],p[1],3.4,y+26)
# ================================================================ cañón y oasis
for i in range(260):
    a=rg.uniform(0,TAU); r=rg.uniform(14,84); p=np.array([OC[0]+math.cos(a)*r,OC[1]+math.sin(a)*r*1.25]); y=g_(p); d=float(sB(DR,p))
    if 11<d<84 and -.4<y<14: ad('palmera',p,y-.2,rg.uniform(0,6),rg.uniform(1.,1.9)); redondo(p[0],p[1],.6,y+9)
CAS=[]
for s,l in((S_CAN[0]+95,1),(S_CAN[0]+140,-1),(S_CAN[0]+175,1)):          # cascadas: bajan por la pared hasta la charca
    ks=np.arange(12,130,2.); ys_=np.array([g_(sl(s,l*k)) for k in ks]); j=int(np.argmax(ys_>36)) or len(ks)-1; i0=max(0,int(np.argmax(ys_>1.))-2); d=tg(s); v=[];u=[]; la=0
    for i in range(i0,j+4):
        i_=min(i,len(ks)-1); p=sl(s,l*ks[i_]); w=9.+2.4*math.sin(i*1.7); la+=(math.hypot(2.,ys_[i_]-ys_[max(i_-1,0)]) if i>i0 else 0)
        for sg in(-1,1): q=p+d*sg*w; v.append((q[0],max(g_(q),ys_[i_]-1,-.2)+1.1,q[1])); u.append(((sg+1)/2,-la/14))
    n=len(v)//2; mete('cascada',v,np.tile(np.array([-d[1]*l,.6,d[0]*l]),(len(v),1)),u,np.tile([1.,.86,.76],(len(v),1)),rejilla(n,2))
# ================================================================ ruinas: dos pilonos, la sala de columnas gigantes y el coloso caído
def pilono(s,ab,an,al,tal=5.):          # dos torres en talud con friso y la carretera en medio
    d=tg(s); no=np.array([d[1],-d[0]]); c=en(s); yb=min(g_(sl(s,ab)),g_(sl(s,-ab)))-3
    for sg in(1,-1):
        for y0,y1,nm in((yb,yb+al,'x'),):
            def pl(f): a0,a1=ab/2+tal*f*.25,ab/2+an-tal*f; g=9-3.2*f; return [c+no*sg*a0-d*g,c+no*sg*a1-d*g,c+no*sg*a1+d*g,c+no*sg*a0+d*g]
            nv=4; ce=c+no*sg*(ab/2+an/2)
            for h in range(nv):
                P0,P1=pl(h/nv),pl((h+1)/nv); ya,yy=y0+(y1-y0)*h/nv,y0+(y1-y0)*(h+1)/nv
                for i in range(4): a,b,b1,a1=P0[i],P0[(i+1)%4],P1[(i+1)%4],P1[i]; m=(a+b)/2-ce; la=np.hypot(*(b-a)); fr=h>0 and i in(0,2); quad('friso_f' if fr else 'sil',[(a[0],ya,a[1]),(b[0],ya,b[1]),(b1[0],yy,b1[1]),(a1[0],yy,a1[1])],((0,(3-h)/3,la/44,(4-h)/3) if fr else (0,-(yy-ya)/16,la/16,0)),(m[0],0,m[1]),(1.02,.96,.86))
            T1=pl(1.); quad('sil',[(p[0],y1,p[1]) for p in T1],(0,0,2,.4),(0,1,0),(1.,.94,.84)); e=[ce+(np.array(p)-ce)*1.07 for p in T1]; caja('sil',e,y1-1.5,y1+2.,16.,(1.1,1.,.86),'sil'); macizo(pl(0.),y1+2)
    a,b=sl(s,ab/2+3),sl(s,-ab/2-3); y=yb+al*.60; caja('friso_f',esq(c[0],c[1],ab+6,8.,math.atan2(-(b-a)[1],(b-a)[0])),y,y+8.,22.,(1.05,.98,.88),'sil'); macizo(esq(c[0],c[1],ab+6,8.,math.atan2(-(b-a)[1],(b-a)[0])),y+8,True)
A_,Z_=S_RUI; s1,s2=A_+36,Z_-14; pilono(s1,24,40,52); pilono(s2,24,36,46)
hs=(s1+30,s2-30); n=int((hs[1]-hs[0])/23); 
for i in range(n+1):
    s=hs[0]+(hs[1]-hs[0])*i/n
    for l in(15.5,-15.5,36,-36,57,-57):
        p=sl(s,l+rg.uniform(-.6,.6)); u=rg.random(); y=g_(p); lej=abs(l)>40
        if u<(.10 if abs(l)<20 else .30): ad('columna_rota',p,y-.6,rg.uniform(0,6),2.3); redondo(p[0],p[1],3.5,y+9)
        elif u<(.12 if abs(l)<20 else .42): ad('columna_g',p+tg(s)*3,y+2.4,yaw_(s)+rg.uniform(-.8,.8),1.,1.5); macizo([p-tg(s)*3,p+tg(s)*28,p+tg(s)*28+[3,3],p-tg(s)*3+[3,3]],y+5.) if abs(l)>40 else redondo(p[0],p[1],3.4,y+5)
        else: ad('columna_g',p,y-rg.uniform(.4,3.),rg.uniform(0,6),1.); redondo(p[0],p[1],3.4,y+28)
    if i<n and i%4!=2:
        for l in(15.5,-15.5): a,b=sl(s,l),sl(s+(hs[1]-hs[0])/n,l); m=(a+b)/2; caja('sil',esq(m[0],m[1],np.hypot(*(b-a))+4,4.6,math.atan2(-(b-a)[1],(b-a)[0])),g_(m)+26.2,g_(m)+30.4,16.,(1.02,.96,.86),'sil')
        if i%4==0: a,b=sl(s,18.5),sl(s,-18.5); m=en(s); caja('sil',esq(m[0],m[1],37,4.4,math.atan2(-(b-a)[1],(b-a)[0])),g_(m)+30.2,g_(m)+34.,16.,(1.02,.96,.86),'sil')
for s,l,e in((s1-22,22,2.3),(s1-22,-22,2.3),(s2+26,24,2.),(s2+26,-24,2.)): p=sl(s,l); y=g_(p)-1; ad('obelisco',p,y,yaw_(s),e); redondo(p[0],p[1],3.2,y+17*e)
p=sl(s1+20,-96); ad('esfinge',p,g_(p)-3,yaw_(s1)+math.pi*.5+.3,2.2); macizo(esq(p[0],p[1],66,30,-yaw_(s1)-.3),g_(p)+20)
p=sl((hs[0]+hs[1])/2+10,92); ad('faraon',p,g_(p)+5,yaw_(hs[0])+1.2,2.6,-1.35); redondo(p[0],p[1],20,g_(p)+14)
# ================================================================ lo que cose el mapa: acueducto, calzada, templos menores y fachadas talladas
q_=np.random.default_rng(12); s=S_DUN[0]-64; ka=0
while s<S_CAN[0]+10:          # el acueducto que salía de la ciudad, a trozos y medio hundido
    a,b=sl(s,-56-10*math.sin(s*.008)),sl(s+17,-56-10*math.sin((s+17)*.008)); u=q_.random(); yt=27.-.006*(s-S_DUN[0]); ka+=1
    if u<.70: arcada('sil',a,b,g_,yt,17.,3.6,4.4,um=16.,tin=(1.05,.95,.80),clave=yt-4.)
    elif u<.90: caja('sil',esq(a[0],a[1],3.8,4.6,yaw_(s)),g_(a)-3,g_(a)+q_.uniform(3,15),16.,(1.05,.95,.80),'sil'); redondo(a[0],a[1],2.4,g_(a)+12); p=(a+b)/2; ad('bloque',p,g_(p)-.3,q_.uniform(0,6),q_.uniform(1.2,2.),q_.uniform(-.4,.4))
    s+=17
def templete(s,l,w):
    c=sl(s,l); y=float(gaussian_filter(SUELO,1)[int((c[1]-Z0)/CE),int((c[0]-X0)/CE)]); yw=yaw_(s)-math.copysign(math.pi/2,l)+q_.uniform(-.3,.3); ez=np.array([math.sin(yw),math.cos(yw)]); ex=np.array([ez[1],-ez[0]]); L3=lambda x,z:c+ex*x+ez*z; W_,D_=w*.72,w*.50; ya=yw-math.pi/2+math.pi/2; ang=math.atan2(-ex[1],ex[0])
    for k,(e,h) in enumerate(((1.16,1.),(1.08,2.),(1.,3.))): caja('sil',[L3(-W_*e,-D_*e),L3(W_*e,-D_*e),L3(W_*e,D_*e),L3(-W_*e,D_*e)],y-6 if k==0 else y+h-1.05,y+h,16.,(1.05,.96,.84),'sil')
    macizo([L3(-W_*1.1,-D_*1.1),L3(W_*1.1,-D_*1.1),L3(W_*1.1,D_*1.1),L3(-W_*1.1,D_*1.1)],y+3.); n=5; hc=15.5; vivas=[]
    for i in range(n):
        x=-W_*.86+2*W_*.86*i/(n-1); p=L3(x,D_*.84); v=q_.random()<.78; vivas.append(v); ad('columna_d' if v else 'columna_rota',p,y+3,q_.uniform(0,6),1.22); redondo(p[0],p[1],2.,y+(18 if v else 9))
        for sg in(1,): p=L3(x,-D_*.2); q_.random()<.45 and (ad('columna_rota',p,y+3,q_.uniform(0,6),1.2),redondo(p[0],p[1],2.,y+9))
    for i in range(n-1):
        if vivas[i] and vivas[i+1]: x=-W_*.86+2*W_*.86*(i+.5)/(n-1); p=L3(x,D_*.84); caja('friso_f',esq(p[0],p[1],2*W_*.86/(n-1)+1.2,2.8,ang),y+3+hc,y+6.2+hc,14.,(1.05,.97,.86),'sil'); caja('sil',esq(p[0],p[1],2*W_*.86/(n-1)+1.8,3.6,ang),y+6.2+hc,y+7.2+hc,16.,(1.1,1.,.86),'sil')
    for a,b,h in((-W_,-W_*.25,q_.uniform(9,17)),(-W_*.25,W_*.35,q_.uniform(5,12)),(W_*.5,W_,q_.uniform(3,9))): m=L3((a+b)/2,-D_*.86); caja('friso_f',esq(m[0],m[1],b-a,2.4,ang),y+3,y+3+h,19.,(1.03,.96,.86),'sil'); macizo(esq(m[0],m[1],b-a,2.4,ang),y+3+h)
    for sg in(1,-1): p=L3(sg*W_*.42,D_*1.3); ad('esfinge_p',p,y-.4,yw,1.3); redondo(p[0],p[1],4.,y+7)
    for k in range(6): p=L3(q_.uniform(-1.5,1.5)*W_,q_.uniform(-1.3,1.9)*D_); ad('bloque',p,g_(p)-.2,q_.uniform(0,6),q_.uniform(.9,1.9),q_.uniform(-.5,.5))
for a_ in TPL: templete(*a_)
def fachada_roca(s,sg,W_=17.,H_=40.):          # fachada tallada en la pared del cañón
    ks=np.arange(20,120,1.); yy=np.array([g_(sl(s,sg*k)) for k in ks]); k0=float(ks[int(np.argmax(yy>10.))]); c=sl(s,sg*(k0-1.5)); ez=(en(s)-c); ez/=np.hypot(*ez); ex=np.array([ez[1],-ez[0]]); L3=lambda x,z:c+ex*x+ez*z; y=float(yy[int(np.argmax(yy>10.))-3]); y=min(y,3.)-1; ang=math.atan2(-ex[1],ex[0]); f=(1.16,.94,.76)
    def B(x,z,a,d,y0,y1,nm='ta',um=26.,t=f): m=L3(x,z); caja(nm,esq(m[0],m[1],a,d,ang),y+y0,y+y1,um,t,'sil')
    B(0,-14,2*W_+6,26,-3,H_+4); macizo([L3(-W_-3,-27),L3(W_+3,-27),L3(W_+3,1),L3(-W_-3,1)],y+H_+4); B(0,1.2,2*W_+2,5.5,-3,1.6,'sil',16.); macizo([L3(-W_-1,-1),L3(W_+1,-1),L3(W_+1,4),L3(-W_-1,4)],y+1.6)
    for x in(-W_+1.6,-W_*.62,-W_*.30,W_*.30,W_*.62,W_-1.6): p=L3(x,1.0); torno('ta',p[0],p[1],[(1.75,y+1.6),(1.75,y+2.5),(1.35,y+2.8),(1.2,y+17),(1.35,y+17.2),(1.95,y+18.6),(1.95,y+19.4)],10,(1.12,1.,.84),3,8)
    B(0,.2,2*W_+2,4.4,19.4,22.4,'friso_f',20.,(1.08,1.,.88)); B(0,.2,2*W_+3,5.2,22.4,23.4,'ta',16.,(1.15,1.05,.88))
    v=[L3(-W_-1,2.4),L3(W_+1,2.4),L3(0,2.4)]; mete('ta',[(v[0][0],y+23.4,v[0][1]),(v[1][0],y+23.4,v[1][1]),(v[2][0],y+29,v[2][1])],np.tile([ez[0],0,ez[1]],(3,1)),[(0,0),(1.3,0),(.65,-.25)],np.tile(f,(3,1)),[[0,1,2]])
    for sg2 in(1,-1): v=[L3(sg2*(W_+1.4),2.7),L3(0,2.7),L3(0,-1),L3(sg2*(W_+1.4),-1)]; quad('sil',[(v[0][0],y+23.4,v[0][1]),(v[1][0],y+29.4,v[1][1]),(v[2][0],y+29.4,v[2][1]),(v[3][0],y+23.4,v[3][1])],(0,0,1.2,.2),(0,1,0),(1.15,1.05,.88))
    for x in(-W_*.72,W_*.72): B(x,-.4,W_*.36,3.,25.,36.,'friso_f',20.,(1.05,.97,.86)); B(x,-.4,W_*.36+1,3.8,36.,37.2,'ta',16.,(1.15,1.05,.88))
    p=L3(0,-.4); torno('ta',p[0],p[1],[(4.2,y+27),(4.2,y+36.5),(4.9,y+36.8),(4.9,y+37.6),(3.8,y+38.),(.6,y+44),(.9,y+45),(.0,y+46.6)],14,(1.14,1.,.84),2,14)
    m=L3(0,.55); no=(ez[0],0,ez[1]); g=[(L3(-3.4,1.)[0],y+1.6,L3(-3.4,1.)[1]),(L3(3.4,1.)[0],y+1.6,L3(3.4,1.)[1]),(L3(3.4,1.)[0],y+14.4,L3(3.4,1.)[1]),(L3(-3.4,1.)[0],y+14.4,L3(-3.4,1.)[1])]; mete('negro',g,np.tile(no,(4,1)),[(0,0)]*4,[(.16,.09,.07),(.16,.09,.07),(.05,.03,.03),(.05,.03,.03)],[[0,1,2],[0,2,3]]); B(-4.2,1.1,1.6,1.4,1.6,15.6,'friso_f',20.); B(4.2,1.1,1.6,1.4,1.6,15.6,'friso_f',20.); B(0,1.1,10,1.6,14.4,16.4,'friso_f',20.)
    for x in(-6.2,6.2): p=L3(x,6.5); ad('chacal',p,y+.9,math.atan2(*ez),1.25); redondo(p[0],p[1],1.8,y+12); AN.append((float(p[0]),y+5.,float(p[1]+0)))
fachada_roca(S_CAN[0]+62,-1); fachada_roca(S_CAN[0]+44,1); fachada_roca(S_CAN[1]-22,-1,14.,36.)
a,b=sl(S_DUN[0]+392,24),sl(S_DUN[0]+392,-24); y=float(ys(S_DUN[0]+392)); arcada('friso_f',a,b,lambda p:y-3,y+33.,48.,12.,10.,um=26.,tin=(1.05,.97,.86),clave=y+25.); macizo(esq(*sl(S_DUN[0]+392,18),12,9,0),y+20) if False else None          # puerta triunfal en mitad de las dunas
for sg,h in((1,38.),(-1,35.)): p=sl(S_DUN[0]+392,sg*20.5); caja('sil',esq(p[0],p[1],9.5,11.5,math.atan2(-(b-a)[1],(b-a)[0])),y+33,y+h,16.,(1.08,.98,.84),'sil')
for s,l,e in((S_DUN[0]+210,-235,4.2),(S_RUI[0]+40,215,4.6),(S_RUI[0]+190,-215,4.2),(S_DUN[0]+520,205,4.)): p=sl(s,l); y=g_(p); ad('faraon',p,y-22,yaw_(s)-math.copysign(math.pi/2,l)*.8,e)          # colosos lejanos
for s in np.arange(S_DUN[0]+20,S_TEM[0]-20,47.):          # guardianes a los lados de la calzada
    if S_CAN[0]-5<s<S_CAN[1]+5 or s0-12<s<s0+205 or S_RUI[0]<s<S_RUI[1]-30 or abs(s-S_DUN[0]-392)<20: continue
    for l in(17.5,-17.5):
        u=q_.random(); p=sl(s,l); y=g_(p)
        if u<.30: ad('chacal',p,y-q_.uniform(.5,5),yaw_(s)-math.copysign(math.pi/2,l),q_.uniform(1.,1.3)); redondo(p[0],p[1],1.7,y+8)
        elif u<.55: ad('esfinge_p',p,y-q_.uniform(.5,1.6),yaw_(s)-math.copysign(math.pi/2,l),1.3); redondo(p[0],p[1],4.,y+6)
        elif u<.75: ad('columna_rota',p,y-1.5,q_.uniform(0,6),1.3); redondo(p[0],p[1],2.1,y+7)
        if q_.random()<.6: p=sl(s+q_.uniform(6,20),l*q_.uniform(1.,1.9)); ad('bloque',p,g_(p)-.35,q_.uniform(0,6),q_.uniform(1.,2.2),q_.uniform(-.4,.4)); redondo(p[0],p[1],2.,g_(p)+2)
# farallones de roca, en grupos, saliendo de la arena
for p_ in AFL:
    for k in range(int(q_.integers(2,5))):
        p=p_+(q_.uniform(-26,26,2) if k else 0); e=q_.uniform(.9,1.9)*(1. if k==0 else .55); y=g_(p); yw=q_.uniform(0,6); dr_=float(sB(DR,p))
        if dr_<34+22*e: continue
        ad('yardang',p,y-1.5*e,yw,e); redondo(p[0],p[1],11*e,y+15*e)
        for m in range(3): q=p+q_.normal(0,17*e,2); (abs(float(sB(DR,q)))>18) and ad('penasco',q,g_(q)-.3,q_.uniform(0,6),q_.uniform(1.,3.4))
# vida seca: acacias, matas y piedras, más juntas donde hay roca
for i in range(900):
    s=q_.uniform(S_CIU[1]+40,S_TEM[1]+210); l=q_.choice([-1,1])*(15+q_.random()**1.7*150); p=sl(s,l); x,z=int((p[0]-X0)/CE),int((p[1]-Z0)/CE)
    if not(0<x<NX and 0<z<NZ) or TT[z*CE*E,x*CE*E]>-900 or DC[z,x]>-9 or (S_CAN[0]<s<S_CAN[1] and abs(l)<74) or S_TEM[0]-25<s<S_TEM[1]+6 or dp[z,x]<PB+5: continue
    y=g_(p); u=i%30; ro_l=ROC[z,x]>.8
    if u<1: ad('acacia',p,y-.15,q_.uniform(0,6),q_.uniform(.9,1.5)); redondo(p[0],p[1],.5,y+5)
    elif u<11: ad('penasco',p,y-.1,q_.uniform(0,6),(.35+q_.random()**3*3.4)*(1. if abs(l)>24 else .5))
    else: ad('mata',p,y-.05,q_.uniform(0,6),q_.uniform(.7,1.7))
# arena que vuela rasante por encima de la carretera y en las crestas
def soplo(c,la,an,al,v0):
    d=np.array([.93,.36]); no=np.array([-d[1],d[0]]); v=[];u=[]
    for i in range(9):
        for sg in(-1,1): p=c+d*la*(i/8-.5)+no*an*sg*.5; v.append((p[0],g_(p)+al*(1 if sg>0 else .35),p[1])); u.append((i/8*la/60,(sg+1)/2))
    f=np.sin(np.linspace(0,math.pi,9)).repeat(2); mete('soplo',v,np.tile([0,1.,0],(18,1)),u,np.tile([1.,.80,.56],(18,1))*f[:,None]*0+np.array([1.,.80,.56]),rejilla(9,2)); PZ['soplo'][-1][3][:,3]=f*v0
for s in list(np.arange(S_DUN[0]-10,S_CAN[0]-10,34.))+list(np.arange(S_RUI[0],S_TEM[0]-40,46.))+list(np.arange(S_TEM[1]+30,S_COR[0]-40,40.)): soplo(sl(s,q_.uniform(-14,14)),q_.uniform(56,90),q_.uniform(9,16),.7,.62)
la_=B-gaussian_filter(B,9.); cz9,cx9=np.where((la_>4.6)&(DR>26)&(DR<170)&(GZ>1060)&(GZ<2240)&(ROC<.5)); ii=q_.permutation(len(cz9)); hechos=[]
for i in ii:
    p=np.array([gx[cx9[i]],gz[cz9[i]]])
    if len(hechos)>=26: break
    if all(np.hypot(*(p-q))>38 for q in hechos): hechos.append(p); soplo(p+[14,6],46,9,2.6,.75)
# ================================================================ el templo del acantilado
AB,AH=13.,28.; tT=(S_TEM[0],S_TEM[1]); hcT=lambda x,z:float(sB(SUELO,np.array([x,z])))
for zz,zi,sg in((TZ[0],TZ[0]+6,-1),(TZ[1],TZ[1]-6,1)):          # las dos caras: pared tallada con la puerta
    xs=np.r_[np.arange(TX-300,TX-109,10.),TX-100,TX-100+np.arange(1,6)*15,TX-AB,TX+AB,TX+AB+np.arange(1,6)*15,TX+100,np.arange(TX+110,TX+301,10.)]; xs=np.unique(np.round(xs,2)); 
    for i in range(len(xs)-1):
        a,b=xs[i],xs[i+1]; ha,hb=max(1.,hcT(a,zi)),max(1.,hcT(b,zi)); cen=abs((a+b)/2-TX); lis=cen<100 and sg<0; z_=zz; ab=(a>=TX-AB-.01 and b<=TX+AB+.01); y0=AH if ab else -2.
        if ha<2.5 and hb<2.5: continue
        ni=5 if not lis else 1; f=np.linspace(0,1,ni+1); j=np.random.default_rng(int(a*7)&1023)
        if lis:
            quad('ta',[(a,y0,z_),(b,y0,z_),(b,62,z_),(a,62,z_)],(a/26,-(62-y0)/26,b/26,0),(0,0,sg),(1.02,.96,.88)); quad('friso_f',[(a,62,z_-1.2),(b,62,z_-1.2),(b,72,z_-1.2),(a,72,z_-1.2)],(a/40,.02,b/40,.32),(0,0,sg),(1.05,.98,.88)); quad('sil',[(a,62,z_-1.2),(b,62,z_-1.2),(b,62,z_),(a,62,z_)],(0,0,1,.1),(0,-1,0),(.6,.55,.5)); quad('roca',[(a,72,z_-1.2),(b,72,z_-1.2),(b,hb,zi),(a,ha,zi)],(a/26,0,b/26,(hb-72)/26),(0,.3,sg),(1.,.95,.88))
        else:
            for k in range(ni):
                of0,of1=[-sg*0+sg*(1-q)**1.5*7*(0 if ab or cen<16 else 1) for q in(f[k],f[k+1])]; quad('roca',[(a,y0+(ha-y0)*f[k],z_+of0),(b,y0+(hb-y0)*f[k],z_+of0),(b,y0+(hb-y0)*f[k+1],z_+of1 if k<ni-1 else zi),(a,y0+(ha-y0)*f[k+1],z_+of1 if k<ni-1 else zi)],(a/26,-(ha-y0)*(f[k+1])/26,b/26,-(ha-y0)*f[k]/26),(0,.2,sg),(1.,.95,.88))
    for q in(1,-1): caja('friso_f',esq(TX+q*(AB+2.2),zz+sg*1.5,4.4,5.,0),-2,AH+4,30.,(1.05,.98,.88),'sil')
    caja('friso_f',esq(TX,zz+sg*1.6,AB*2+12,5.4,0),AH,AH+9,26.,(1.08,1.,.88),'sil')
for x in(-80,-42,42,80): ad('faraon',(TX+x,TZ[0]-3.),1.,math.pi,2.75); macizo(esq(TX+x,TZ[0]-16,32,34,0),60)
for x in(-23,23,-61,61): ad('faraon',(TX+x,TZ[0]-30.),1.,math.pi,.62); redondo(TX+x,TZ[0]-32,5,14)
for x in(-20,20): ad('obelisco',(TX+x,TZ[0]-62),1.,0,2.5); redondo(TX+x,TZ[0]-62,3.4,40)
TOCA=((GZ>=TZ[0]-3)&(GZ<=TZ[1]+3)&(SUELO>4)&(np.abs(GX-TX)<330)); TX_=np.where(TOCA,SUELO,-999.)
macizo([(TX-AB-6,TZ[0]),(TX+AB+6,TZ[0]),(TX+AB+6,TZ[1]),(TX-AB-6,TZ[1])],80.); hueco([(TX-AB,TZ[0]-3),(TX+AB,TZ[0]-3),(TX+AB,TZ[1]+3),(TX-AB,TZ[1]+3)])
m=(np.abs(GX-TX)<AB+5)&(GZ>TZ[0]-3)&(GZ<TZ[1]+3); H[m]=np.interp(GZ[m],[TZ[0],2790,TZ[1]],[3,4,4]); 
for z in np.arange(TZ[0]+14,TZ[1]-8,17.):
    for q in(1,-1): ad('chacal',(TX+q*(AB-2.2),z),float(sB(H,np.array([TX,z]))),-q*math.pi/2,1.5); redondo(TX+q*(AB-2.),z,1.7,14.)
# avenida de esfinges hacia la pirámide
for i in range(6):
    for l in(17.,-17.): s=S_TEM[1]+20+i*20; p=sl(s,l); ad('esfinge_p',p,g_(p)-.3,yaw_(s)-math.copysign(math.pi/2,l),1.9); redondo(p[0],p[1],6.,11.)
# ================================================================ la gran pirámide por fuera
def cara_pir(c_,b_,h_,paso,cornisa=False):
    n=int(2*b_/paso); f=np.linspace(-1,1,n+1); 
    for d,(nx_,nz_) in enumerate(((1,0),(0,1),(-1,0),(0,-1))):
        nh_=int(b_/paso*1.15); hv=np.linspace(0,1,nh_+1); V=[];U=[]
        for h in hv:
            r=b_*(1-h)
            for q in f: V.append((c_[0]+nx_*r-nz_*q*r,h_*h,c_[1]+nz_*r+nx_*q*r)); U.append((q*r/26,-h*b_*1.6/26))
        V=np.array(V); no=np.tile(np.array([nx_*h_,b_,nz_*h_])/math.hypot(h_,b_),(len(V),1)); t=rejilla(nh_+1,n+1); 
        if cornisa:
            ce=V[t].mean(1); dd,ss_,_=near(ce[:,[0,2]]); hu=(nz_==1)&(np.abs(ce[:,0]-PC[0]+8+14)<33)&(ce[:,1]>BYY-4)&(ce[:,1]<BYY+20); fu=(dd<10.5)&(np.abs(ce[:,1]-ys(ss_))<19)&(ss_>S_COR[0]-65); t=t[~(fu|hu)]
        tin=np.where((V[:,1]>h_*.86)[:,None],[1.5,1.12,.42],[1.02,.96,.86])
        for k in range(0,1): mete('pir@%d%d_%d'%(d,int(c_[0]>PC[0]),int(c_[0])),V,no,U,tin,t)
sm_=np.arange(S_COR[0]-75,S_BOCA+2,1.); kt_=cKDTree(en(sm_)); 
def near(p): d,i=kt_.query(p); return d,sm_[i],None
cara_pir(PC,PB,PH,7.,True); [cara_pir(c_,b_,h_,26.) for c_,b_,h_ in PEQ]
def lejana():
    a_=len(PZ); n0=set(PZ); cara_pir((PC[0],PC[1]),PB-.6,PH-.8,33.)
K0={k:len(v) for k,v in PZ.items()}; lejana()
for k in list(PZ):
    n_=len(PZ[k])-K0.get(k,0)
    if n_: PZ[k.replace('pir@','pirl@')]=PZ[k][K0.get(k,0):]; PZ[k]=PZ[k][:K0.get(k,0)]
    if not PZ[k]: del PZ[k]
sc=np.arange(S_COR[0]-60,S_BOCA+2,5.); yb=ys(sc)          # la calzada de la cornisa, su muro de dentro y su pretil
for i in range(len(sc)-1):
    a,b=sc[i],sc[i+1]; L_,R_=9.6,-9.6; pi=[sl(a,L_),sl(b,L_),sl(b,R_),sl(a,R_)]; ya,yb_=float(ys(a)),float(ys(b)); quad('sil',[(pi[0][0],ya,pi[0][1]),(pi[1][0],yb_,pi[1][1]),(pi[2][0],yb_,pi[2][1]),(pi[3][0],ya,pi[3][1])],(0,0,.3,1.2),(0,1,0),(1.05,.97,.86))
    s_=lambda p:max(0.,PH*(1-max(abs(p[0]-PC[0]),abs(p[1]-PC[1]))/PB)); 
    for l,q in((9.6,1),(-9.6,-1)):
        p0,p1=sl(a,l),sl(b,l); o0,o1=sl(a,l*1.35),sl(b,l*1.35); h0,h1=s_(p0),s_(p1); d=tg((a+b)/2); m=(d[1],0,-d[0]); al=(h0+h1)/2-(ya+yb_)/2
        if abs(p0[0]-PC[0]+8+14)<33 and p0[1]>PC[1]+90: continue
        if al>1.: quad('sil',[(p0[0],ya-.5,p0[1]),(p1[0],yb_-.5,p1[1]),(p1[0],h1+7,p1[1]),(p0[0],h0+7,p0[1])],(a/16,-(al+7)/16,b/16,0),(-m[0]*q,0,-m[2]*q),(1.,.95,.86)); 
        else: quad('sil',[(p0[0],h0-9,p0[1]),(p1[0],h1-9,p1[1]),(p1[0],yb_+1.4,p1[1]),(p0[0],ya+1.4,p0[1])],(a/16,-.8,b/16,0),(m[0]*q,0,m[2]*q),(1.05,.98,.88)); quad('sil',[(p0[0],ya-.2,p0[1]),(p1[0],yb_-.2,p1[1]),(p1[0],yb_+1.4,p1[1]),(p0[0],ya+1.4,p0[1])],(a/16,-.1,b/16,0),(-m[0]*q,0,-m[2]*q),(.95,.9,.8))
    if i%6==3 and a>S_COR[0]+10: p=sl(a,9.); q=sl(a,-9.); k=p if s_(p)>s_(q) else q; AN.append((float(k[0]),ya+6,float(k[1])))
by=BYY; bz=PC[1]+float(med(by)); bx=PC[0]-8.          # la boca de la cara norte
for q in(22,): caja('friso_f',esq(bx+q,bz-3,9.,14,0),by-6,by+27,26.,(1.05,.98,.88),'sil'); macizo(esq(bx+q,bz-3,9,14,0),by+27)
ad('chacal',(bx+31,bz+2.),by-.5,0,2.4)
caja('friso_f',esq(bx-14,bz-12,84,33,0),by+18,by+29,26.,(1.08,1,.88),'sil')
# ================================================================ por dentro
ACH=lambda s:np.interp(s,[S_POZ[0]-200,S_POZ[0],S_POZ[1],S_POZ[1]+20],[17,17,17,12.]); sB_=S_POZ[1]+4          # del pozo en adelante
hw=PchipInterpolator([S_BOCA-60,S_BOCA,S_POZ[0]+10,S_POZ[1],sB_+20,sB_+36,sB_+124,sB_+140,sB_+186,sB_+202,sB_+292,sB_+310,S_FIN+60],[12,12,12,9.,9.5,12.5,12.5,9.5,9.5,15.5,15.5,10,10])
FORK=(sB_+206,sB_+290); FOSO=(sB_+152,sB_+170); GAL=(sB_+36,sB_+124)
FX,FZ=374.,PC[1]-250.; RF=(44,62); ha=36.; yF=float(ys(sd(FX,FZ)))
im8=lambda:np.zeros((h_,w_),np.uint8)
def cinta(m,s0,s1,wa,wb):
    s=np.arange(s0,s1+2.,2.); a,b=sl(s,wa(s)),sl(s,wb(s)); [cv2.fillPoly(m,[px([a[i],a[i+1],b[i+1],b[i]])],1,cv2.LINE_8,4) for i in range(len(s)-1)]
W=lambda s:np.asarray(hw(s)); nW=lambda s:-W(s); nh=im8(); VZ=(bz+1,bz-32.); VX=17.5; VL=45.5; cv2.fillPoly(nh,[px([(bx-VL,VZ[1]),(bx+VX,VZ[1]),(bx+VX,VZ[0]),(bx-VL,VZ[0])])],1,cv2.LINE_8,4); S_TUN=sd(bx+1,VZ[1]+1); cinta(nh,S_TUN,S_POZ[0]+16,W,nW); cinta(nh,S_POZ[1]-6,sd(FX,FZ+RF[1])+2,W,nW)
a=np.arange(64)*TAU/64; cir=np.stack([PC[0]+np.cos(a)*PW,PC[1]+np.sin(a)*PW],1); cv2.fillPoly(nh,[px(cir)],1,cv2.LINE_8,4); cv2.fillPoly(nh,[px([(FX-RF[0],FZ-RF[1]),(FX+RF[0],FZ-RF[1]),(FX+RF[0],FZ+RF[1]),(FX-RF[0],FZ+RF[1])])],1,cv2.LINE_8,4)
im=im8(); sf=np.linspace(*FORK,24); cv2.fillPoly(im,[px(np.concatenate([sl(sf,np.full(24,1.2)),sl(sf[::-1],np.full(24,-1.2))]))],1,cv2.LINE_8,4)
ro_=cv2.dilate(nh,np.ones((45,45),np.uint8)); fuera_=np.zeros_like(ro_); cv2.fillPoly(fuera_,[px([(bx-75,bz-3),(bx+45,bz-3),(bx+45,bz+60),(bx-75,bz+60)])],1,cv2.LINE_8,4); ro_[fuera_>0]=0; SOL[ro_>0]=1; SOL[nh>0]=0; SOL[im>0]=1
for q in(22,): macizo(esq(bx+q,bz-3,9,14,0),by+27)
roof=cv2.resize(ro_,(NX,NZ),interpolation=cv2.INTER_NEAREST)>0
# suelo de dentro
DI,SI,LI=R.rejilla(S_BOCA+of-6,S_FIN+of); Hi=ys(SI).astype(float); fo=(SI>FOSO[0])&(SI<FOSO[1]+20); Hi=np.where(fo,Hi-np.interp(SI,[FOSO[0],FOSO[0]+.5,FOSO[1]-1,FOSO[1]+20],[0,4.4,4.4,0]),Hi); H[roof]=Hi[roof]; H[(GX>bx-VL-2)&(GX<bx+VX+2)&(GZ>VZ[1]-3)&(GZ<VZ[0]+3)]=by
rp=np.hypot(GX-PC[0],GZ-PC[1]); DH,SH,_=R.rejilla(S_POZ[0]+of,S_POZ[1]+of+6); en_p=rp<PW+5; H=np.where(en_p&(rp<PW+3),np.where((rp>PR-8.5)&(DH<13),ys(SH),PF),H); aP=np.arctan2(GZ-PC[1],GX-PC[0]); aM=math.atan2(*(en(S_POZ[0]-2)-np.array(PC))[::-1]); m=en_p&(rp<PW+3)&(rp>PR-8.5)&(aP<aM+.03)&(aP>aM-.36); H[m]=float(ys(S_POZ[0])); INF=(np.abs(GX-FX)<RF[0]+3)&(np.abs(GZ-FZ)<RF[1]+3); H[INF]=yF
def ant(s,l,dy=5.5): p=sl(s,l); AN.append((float(p[0]),float(ys(s))+dy,float(p[1])))
AN+=[(bx+VX-.8,by+6.5,VZ[0]-9),(bx+VX-.8,by+6.5,VZ[0]-23)]+[(bx-VL+.8,by+6.5,VZ[0]-16)]+[(bx+q,by+6.5,VZ[1]+.8) for q in(-38,-26,-15)]
for i,s in enumerate(np.arange(S_TUN+6,S_POZ[0]-4,11.)): ant(s,(1 if i%2 else -1)*(float(hw(s))-.7))
for s in np.arange(S_POZ[0]+14,S_POZ[1]-4,15.): c=en(s); d=c-np.array(PC); p=np.array(PC)+d/np.hypot(*d)*(PW-.9); AN.append((float(p[0]),float(ys(s))+7,float(p[1])))
for k in range(10): a=k*TAU/10+.2; AN.append((PC[0]+math.cos(a)*36,PF+4.5,PC[1]+math.sin(a)*36))
for i,s in enumerate(np.arange(sB_+14,sd(FX,FZ+RF[1])-4,13.)): ant(s,(1 if i%2 else -1)*(float(hw(s))-.7))
for s in np.arange(FORK[0]+10,FORK[1],22.): ant(s,1.9); ant(s+8,-1.9)
for z in np.linspace(-54,54,8):
    for q in(1,-1): AN.append((FX+q*(RF[0]-.9),yF+8,FZ+z))
for q in(1,-1): AN.append((FX+q*16,yF+7,FZ-RF[1]+1))
for z in np.arange(TZ[0]+8,TZ[1]-4,12.):
    for q in(1,-1): AN.append((TX+q*(AB-.7),9.6,z))
def dentro_luz(P_,N_,am=.33,fu=1.10,al=13.):
    P_,N_=np.asarray(P_,float),np.asarray(N_,float); c=np.tile(np.array([.95,.86,.98])*am,(len(P_),1)); A3=np.array(AN,float); q,ix=cKDTree(A3).query(P_,k=5)
    for j in range(5): d=A3[ix[:,j]]-P_; r=np.linalg.norm(d,axis=1)+.3; c+=np.array([1.,.70,.38])*(fu*np.clip(1-r/(al*1.5),0,1)**1.6*(.45+.55*np.clip((d*N_).sum(1)/r,0,1)))[:,None]
    return np.minimum(c,1.7)
def tubo(pre,s0,s1,wa,wb,alt,techo_=True,suelo=True,foso=True):
    s=np.arange(s0,s1+3.9,4.); s[-1]=s1; pa,pb=sl(s,wa(s)),sl(s,wb(s)); y=np.asarray(ys(s)); al=np.asarray(alt(s)); la=s-s0; nv=5; hv=np.linspace(0,1,nv); kk=lambda q:f'{pre}{int((s0)//140)}|{q}'
    for p,sg in((pa,-1),(pb,1)):
        d=tg(s); n=np.stack([d[:,1]*sg,0*la,-d[:,0]*sg],1); hu=((s>FOSO[0]-5)&(s<FOSO[1]+22)); v=np.stack([np.repeat(p[:,0],nv),(y[:,None]+hv[None]*al[:,None]-.4*(hv==0)-4.8*((hv==0)[None]*hu[:,None])).ravel(),np.repeat(p[:,1],nv)],1); N_=np.repeat(n,nv,0); mete(kk('friso'),v,N_,np.stack([np.repeat(la/(al.mean()*2),nv),np.tile(.985-hv*.97,len(s))],1),dentro_luz(v,N_)*np.tile([.7,1,1,1,.85],len(s))[:,None],rejilla(len(s),nv))
    nt=5; f=np.linspace(0,1,nt)
    for ny,nm,ok in((-1,'techo',techo_),(1,'suelo',suelo)):
        if not ok: continue
        ss_=np.unique(np.r_[s,FOSO[0],FOSO[0]+.6,FOSO[1]-1,FOSO[1]+20] if ny>0 and s0<FOSO[0]<s1 else s); a_,b_=sl(ss_,wa(ss_)),sl(ss_,wb(ss_)); yy=np.asarray(ys(ss_))+(np.asarray(alt(ss_)) if ny<0 else 0)
        if ny>0: yy=yy-np.interp(ss_,[FOSO[0],FOSO[0]+.5,FOSO[1]-1,FOSO[1]+20],[0,4.4,4.4,0])
        c=a_[:,None]*(1-f[None,:,None])+b_[:,None]*f[None,:,None]; v=np.stack([c[...,0].ravel(),np.repeat(yy,nt),c[...,1].ravel()],1); N_=np.tile([0,ny,0],(len(v),1)); an=np.abs(wa(ss_)-wb(ss_)); mete(kk(nm),v,N_,np.stack([(f[None]*np.round(an/9.).clip(1)[:,None]).ravel(),np.repeat((ss_-s0)/9.,nt)],1),dentro_luz(v,N_)*(np.where((np.repeat(ss_,nt)>FOSO[0]+.3)&(np.repeat(ss_,nt)<FOSO[1]+3)&(ny>0),.45,1.))[:,None],rejilla(len(ss_),nt))
tubo('t',S_TEM[0]-1,S_TEM[1]+1,lambda s:0*s+AB,lambda s:0*s-AB,lambda s:0*s+AH-3.5)
tubo('b',S_TUN,S_POZ[0]+1.5,W,nW,lambda s:0*s+17.)
def panel(nom,a,b,y0,y1,n_,um=34.):          # pared lisa de interior, subdividida para la luz
    a,b=np.array(a,float),np.array(b,float); la=np.hypot(*(b-a)); k=max(1,round(la/5)); f=np.linspace(0,1,k+1); hv=np.linspace(0,1,5); FF,HH=[w.ravel() for w in np.meshgrid(f,hv,indexing='ij')]; v=np.stack([a[0]+(b[0]-a[0])*FF,y0+HH*(y1-y0),a[1]+(b[1]-a[1])*FF],1); n=np.tile([n_[0],0,n_[1]],(len(v),1)); mete(nom,v,n,np.stack([FF*la/um,.985-HH*.97],1),dentro_luz(v,n,.4),rejilla(k+1,5))
for q,x_ in((1,bx+VX),(-1,bx-VL)): panel('b9|friso',(x_,VZ[0]),(x_,VZ[1]),by-.4,by+18.2,(-q,0)); panel('b9|friso',(x_,VZ[1]),(bx+1+q*11.8,VZ[1]),by-.4,by+18.2,(0,1))
panel('b9|friso',(bx-12,VZ[1]),(bx+14,VZ[1]),by+16.9,by+18.2,(0,1))
for y_,ny,nm in((by+18.1,-1,'techo'),(by+.02,1,'suelo')): XX,ZZ=np.meshgrid(np.linspace(bx-VL,bx+VX,8),np.linspace(VZ[1],VZ[0]+(2 if ny>0 else 0),8),indexing='ij'); v=np.stack([XX.ravel(),np.full(XX.size,y_),ZZ.ravel()],1); n=np.tile([0,ny,0],(64,1)); mete('b9|'+nm,v,n,np.stack([v[:,0]/9.5,v[:,2]/9.5],1),dentro_luz(v,n,.45),rejilla(8,8))
fs=sd(FX,FZ+RF[1])+1; T12=lambda s:0*s+12.
for a_,b_ in((S_POZ[1]-1.5,sB_+110),(sB_+110,FORK[0])): tubo('d',a_,b_,W,nW,T12)
m_=lambda s:0*s+1.2; m2=lambda s:0*s-1.2; tubo('d',FORK[0],FORK[1],W,m_,T12); tubo('d',FORK[0],FORK[1],m2,nW,T12); tubo('d',FORK[1],fs,W,nW,T12)
for sf in FORK: a_,b_=sl(sf,1.2),sl(sf,-1.2); y=float(ys(sf)); sg=-1 if sf==FORK[0] else 1; d=tg(sf)*sg; v=[(a_[0],y-.4,a_[1]),(b_[0],y-.4,b_[1]),(b_[0],y+12,b_[1]),(a_[0],y+12,a_[1])]; mete('d_f|friso',v,np.tile([d[0],0,d[1]],(4,1)),[(0,.98),(.1,.98),(.1,.02),(0,.02)],[.85,.7,.5],[[0,1,2],[0,2,3]])
# --- el pozo: pared redonda, rampa que baja pegada a ella, fondo con agua y una bóveda de estrellas
yt=float(ys(S_POZ[0]))+17.; nA=72; hv=np.linspace(PF-.5,yt,9); an=np.arange(nA+1)*TAU/nA; sE=S_POZ[0]; aB=math.atan2(*(en(S_POZ[0]-2)-np.array(PC))[::-1]); aS=math.atan2(*(en(S_POZ[1]+8)-np.array(PC))[::-1]); dif=lambda a,b:abs((a-b+math.pi)%TAU-math.pi)
v=np.array([(PC[0]+math.cos(a)*PW,h,PC[1]+math.sin(a)*PW) for a in an for h in hv]); n=np.array([(-math.cos(a),0,-math.sin(a)) for a in an for h in hv]); t=rejilla(nA+1,9); ce=v[t].mean(1); aa=np.arctan2(ce[:,2]-PC[1],ce[:,0]-PC[0]); aB_=13.2/PW; aS_=10.5/PW
q=((np.array([dif(x,aB) for x in aa])<aB_)&(ce[:,1]>float(ys(S_POZ[0]))-7))|((np.array([dif(x,aS) for x in aa])<aS_)&(ce[:,1]<PF+10)); mete('pozo|friso',v,n,[(a/TAU*9,(yt-h)/42) for a in an for h in hv],dentro_luz(v,n,.30,1.2,17),t[~q])
def marco(a0,mw,y0,y1,nom='pozo|friso'):          # tapa lo que sobra alrededor de cada boca
    for sg in(1,-1):
        for u0,u1 in((mw*.62,mw*1.45),): 
            pts=[a0+sg*u0,a0+sg*u1]; v=[(PC[0]+math.cos(a)*(PW-.35),h,PC[1]+math.sin(a)*(PW-.35)) for a in pts for h in(y0,y1)]; n=[(-math.cos(a0),0,-math.sin(a0))]*4; mete(nom,v,n,[(0,.9),(0,.1),(.12,.9),(.12,.1)],dentro_luz(v,n,.35,1.2,17),[[0,1,2],[1,3,2]])
marco(aB,12.5/PW*1.35,float(ys(S_POZ[0]))-8,yt+.0); marco(aS,10.5/PW*1.3,PF-.5,PF+16)
v=[(PC[0]+math.cos(aS+k)*(PW-.35),h,PC[1]+math.sin(aS+k)*(PW-.35)) for k in(-.26,.26) for h in(PF+11.9,PF+17)]; mete('pozo|friso',v,[(-math.cos(aS),0,-math.sin(aS))]*4,[(0,.4),(0,.1),(.4,.4),(.4,.1)],dentro_luz(v,[(-math.cos(aS),0,-math.sin(aS))]*4,.35,1.2,17),[[0,1,2],[1,3,2]])
sr_=np.arange(S_POZ[0]-1,S_POZ[1]+3,4.); v=[];n=[];u=[]
for s in sr_:
    c=en(s); d=c-np.array(PC); d=d/np.hypot(*d); 
    for r in(PR-8.5,PR-3,PR+3,PW): v.append((PC[0]+d[0]*r,float(ys(s))+.05,PC[1]+d[1]*r)); n.append((0,1,0)); u.append(((r-PR+8)/9,s/9))
mete('pozo|suelo',v,n,u,dentro_luz(v,n,.32,1.2,17),rejilla(len(sr_),4)); v=[];n=[];u=[]
for s in sr_:
    c=en(s); d=c-np.array(PC); d=d/np.hypot(*d); y=float(ys(s)); r=PR-8.5
    for h in(y+1.3,y-.1,y-6,min(y-6.1,PF)): v.append((PC[0]+d[0]*r,h,PC[1]+d[1]*r)); n.append((-d[0],0,-d[1])); u.append((s/42,(yt-h)/42))
mete('pozo|friso',v,n,u,dentro_luz(v,n,.32,1.2,17),rejilla(len(sr_),4)); mete('pozo|friso',np.array(v)+np.array(n)*-.6,-np.array(n),u,dentro_luz(v,n,.32,1.2,17)*.9,rejilla(len(sr_),4))
yP=float(ys(S_POZ[0])); aa=np.linspace(aB-.36,aB+.06,7); v=[(PC[0]+math.cos(a)*r,yP+.03,PC[1]+math.sin(a)*r) for a in aa for r in(PR-8.5,PR,PW+1)]; n=[(0,1,0)]*len(v); mete('pozo|suelo',v,n,[(p[0]/9,p[2]/9) for p in v],dentro_luz(v,n,.4,1.2,17),rejilla(7,3))
v=[(PC[0]+math.cos(a)*(PR-8.5),h,PC[1]+math.sin(a)*(PR-8.5)) for a in aa for h in(yP+1.3,PF)]; n=[(-math.cos(a),0,-math.sin(a)) for a in aa for h in(0,1)]; mete('pozo|friso',v,n,[(a*2,(yt-p[1])/42) for a,p in zip(np.repeat(aa,2),v)],dentro_luz(v,n,.4,1.2,17),rejilla(7,2)); mete('pozo|friso',v,-np.array(n),[(a*2,(yt-p[1])/42) for a,p in zip(np.repeat(aa,2),v)],dentro_luz(v,n,.4,1.2,17),rejilla(7,2))
a=aa[0]; v=[(PC[0]+math.cos(a)*r,h,PC[1]+math.sin(a)*r) for r in(PR-8.5,PW) for h in(yP+1.3,PF)]
for sg in(1,-1): n=[(sg*math.sin(a),0,-sg*math.cos(a))]*4; mete('pozo|friso',v,n,[(0,.1),(0,.9),(.4,.1),(.4,.9)],dentro_luz(v,n,.4,1.2,17),[[0,1,2],[1,3,2]])
def disco(nom,r,y,ny,am,vm): nr=7; v=[(PC[0]+math.cos(a)*r*k/nr,y+(0 if ny>0 else 20*(1-(k/nr)**2)),PC[1]+math.sin(a)*r*k/nr) for k in range(nr+1) for a in an[::2]]; n=[(0,ny,0)]*len(v); mete(nom,v,n,[(p[0]/vm,p[2]/vm) for p in v],dentro_luz(v,n,am,1.2,18),rejilla(nr+1,len(an[::2])))
disco('pozo|suelo',PW,PF-.05,1,.30,9.5); disco('pozo|techo',PW+.5,yt,-1,.42,14.)
ad('chacal',PC,PF+5.,math.pi/2,6.4); 
for k,(r,y0,y1) in enumerate(((20,PF-.5,PF+1.8),(16,PF+1.8,PF+3.5),(12.5,PF+3.5,PF+5.2))): pol=np.stack([PC[0]+np.cos(np.arange(8)*TAU/8+.39)*r,PC[1]+np.sin(np.arange(8)*TAU/8+.39)*r],1); [mete('pozo|friso',w:=[(pol[i][0],y0,pol[i][1]),(pol[(i+1)%8][0],y0,pol[(i+1)%8][1]),(pol[(i+1)%8][0],y1,pol[(i+1)%8][1]),(pol[i][0],y1,pol[i][1])],np.tile([math.cos((i+.5)*TAU/8+.39),0,math.sin((i+.5)*TAU/8+.39)],(4,1)),[(0,.98),(.5,.98),(.5,.80),(0,.80)],dentro_luz(w,np.tile([math.cos((i+.5)*TAU/8+.39),0,math.sin((i+.5)*TAU/8+.39)],(4,1)),.35),[[0,1,2],[0,2,3]]) for i in range(8)]; w=[(p[0],y1,p[1]) for p in pol]; mete('pozo|suelo',w,np.tile([0,1.,0],(8,1)),pol/9,dentro_luz(w,np.tile([0,1.,0],(8,1)),.35),[[0,i,i+1] for i in range(1,7)]); macizo(pol,y1+(40 if k==2 else 0))
for k in range(8): a=k*TAU/8+.1; r=33.; p=(PC[0]+math.cos(a)*r,PC[1]+math.sin(a)*r); dA=dif(a,aS); ad('tesoro',p,PF,a,1.7) if k%2 else ad('columna_d',p,PF,a,1.9); redondo(p[0],p[1],3.2,PF+(4 if k%2 else 24))
# --- la tumba del faraón
def pared_f(a,b,n_): 
    a,b=np.array(a,float),np.array(b,float); la=np.hypot(*(b-a)); k=max(1,int(round(la/6))); f=np.linspace(0,1,k+1); hv=np.linspace(0,1,8); FF,HH=[w.ravel() for w in np.meshgrid(f,hv,indexing='ij')]; v=np.stack([a[0]+(b[0]-a[0])*FF,yF+HH*ha-.3*(HH==0),a[1]+(b[1]-a[1])*FF],1); n=np.tile([n_[0],0,n_[1]],(len(v),1)); mete('sala|friso',v,n,np.stack([FF*la/(ha*2),.985-HH*.97],1),dentro_luz(v,n,.30,1.1,20),rejilla(k+1,8))
ax,bx_,az,bz_=FX-RF[0],FX+RF[0],FZ-RF[1],FZ+RF[1]; wz=float(hw(fs)); pared_f((ax,az),(ax,bz_),(1,0)); pared_f((bx_,az),(bx_,bz_),(-1,0)); pared_f((ax,az),(bx_,az),(0,1)); pared_f((ax,bz_),(FX-wz,bz_),(0,-1)); pared_f((FX+wz,bz_),(bx_,bz_),(0,-1))
v=[(FX-wz,yF+11.6,bz_),(FX+wz,yF+11.6,bz_),(FX+wz,yF+ha,bz_),(FX-wz,yF+ha,bz_)]; mete('sala|friso',v,np.tile([0,0,-1.],(4,1)),[(0,.66),(.28,.66),(.28,.02),(0,.02)],[.8,.62,.42],[[0,1,2],[0,2,3]])
for y_,ny,nm in((ha,-1,'techo'),(0,1,'suelo')):
    XX,ZZ=np.meshgrid(np.linspace(ax,bx_,16),np.linspace(az,bz_,21),indexing='ij'); v=np.stack([XX.ravel(),np.full(XX.size,yF+y_),ZZ.ravel()],1); n=np.tile([0,ny,0],(len(v),1)); mete('sala|'+nm,v,n,np.stack([v[:,0]/9.5,v[:,2]/10],1),dentro_luz(v,n,.32,1.1,20),rejilla(16,21))
SX,SZ=FX,FZ-34.
for i,(r,y0,y1) in enumerate(((24,-.3,1.2),(18,1.2,2.6))):          # estrado
    pol=esq(SX,SZ,r*1.7,r*1.5,0); ce=pol.mean(0)
    for k in range(4): a,b=pol[k],pol[(k+1)%4]; m=(a+b)/2-ce; w=[(a[0],yF+y0,a[1]),(b[0],yF+y0,b[1]),(b[0],yF+y1,b[1]),(a[0],yF+y1,a[1])]; no=np.tile([m[0],0,m[1]]/np.hypot(*m),(4,1)); mete('sala|friso',w,no,[(0,.98),(1,.98),(1,.88),(0,.88)],dentro_luz(w,no,.4),[[0,1,2],[0,2,3]])
    w=[(p[0],yF+y1,p[1]) for p in pol]; mete('sala|suelo',w,np.tile([0,1.,0],(4,1)),pol/9,dentro_luz(w,np.tile([0,1.,0],(4,1)),.4),[[0,1,2],[0,2,3]]); macizo(pol,yF+y1)
ad('sarcofago',(SX,SZ),yF+2.6,0,1.35)
for z in(38,12,-14):
    for q in(1,-1): p=(FX+q*25,FZ+z); ad('columna_d',p,yF,0,2.75); redondo(p[0],p[1],3.8,yF+36)
for z in(50,25,-1,-27,-50):
    for q in(1,-1): p=(FX+q*(RF[0]-5),FZ+z); ad('chacal',p,yF,-q*math.pi/2,2.3); redondo(p[0],p[1],4,yF+22)
for x,z,e in((34,-54,2.4),(-34,-54,2.4),(18,-57,1.7),(-18,-57,1.7),(33,-38,1.6),(-33,-38,1.6),(33,3,1.5),(-33,3,1.5),(34,36,1.4),(-34,36,1.4),(33,-13,1.3),(-33,-13,1.3)): ad('tesoro',(FX+x,FZ+z),yF,rg.uniform(0,6),e); redondo(FX+x,FZ+z,3.2*e,yF+3*e)
for s in np.arange(GAL[0]+8,GAL[1]-4,19.):
    for q in(1,-1): p=sl(s,q*(float(hw(s))-1.9)); ad('chacal',p,float(ys(s)),yaw_(s)-q*math.pi/2,1.); redondo(p[0],p[1],1.4,float(ys(s))+8)
# ---- ballestas que tiran a lo que vuela
BA=[]
def bal(p,y): BA.append([float(p[0]),float(y),float(p[1])]); ad('ballesta',p,y,rg.uniform(0,6),1.5)
for s,l in((-20,50),(-20,-50)): p=sl(s,l); y=g_(p); torno('sil',p[0],p[1],[(4.4,y-3),(3.4,y+18),(4.2,y+19),(4.2,y+20.6),(3.6,y+20.6),(3.6,y+19.4),(0,y+19.4)],10,(1,.92,.8),3,16); redondo(p[0],p[1],3.6,y+20); bal(p,y+19.4)
for x,z in((-121.6,66),(196.7,66),(424,640),(330,800),(-330,1010),(-392,760),(-366,380)): bal((x,z),31.6)
bal((MZ[0]-90,MZ[1]-40.),MY+20.2); bal((MZ[0]-90,MZ[1]+60.),MY+20.2)
for s,l in((S_DUN[0]+40,-36),(S_DUN[0]+230,46),(S_DUN[0]+440,-36),(S_CAN[0]+14,24),(S_CAN[1]+16,-24),(S_RUI[0]+130,72),(S_TEM[0]-60,-62),(S_TEM[1]+50,46),(S_TEM[1]+130,-40)): p=sl(s,l); y=g_(p); torno('sil',p[0],p[1],[(4.4,y-3),(3.4,y+18),(4.2,y+19),(4.2,y+20.6),(3.6,y+20.6),(3.6,y+19.4),(0,y+19.4)],10,(1,.92,.8),3,16); redondo(p[0],p[1],3.6,y+20); bal(p,y+19.4)
for q in(1,-1): bal((PC[0]+q*med(100),PC[1]-med(100)),100.)
# ================================================================ rejillas de paredes y de alturas de arriba
SOL[0]=SOL[0]; de=distance_transform_edt(SOL==0)/E; dd=distance_transform_edt(SOL>0)/E; Df=np.where(SOL>0,-dd,de)[::CE*E,::CE*E]
T4=TT[::CE*E,::CE*E].astype(float); de_,(iz,ix)=distance_transform_edt(T4<-990,return_indices=True); TTc=np.where(de_*CE<=5,T4[iz,ix],SUELO); ro2=(T4>-990)|(SOL[::CE*E,::CE*E]>0)
m=TX_>-900; TTc=np.where(m&(np.abs(GX-TX)<AB+9),TX_,TTc); m=roof; TTc=np.where(m,np.maximum(SUELO,np.where(dp<PB,sup,0)),TTc); ro2|=m
for q in(22,): m=(np.abs(GX-bx-q)<5)&(np.abs(GZ-bz+3)<7.5); TTc[m]=by+27
TTc=np.maximum(TTc,np.where(ro2,-60,SUELO)); 
# ================================================================ luz del suelo (un metro por punto)
hl,wl=Z1-Z0,X1-X0; cz_,cx_=np.mgrid[0:hl,0:wl].astype(F); pasoS=np.array([SOLD[0],SOLD[2]])/np.hypot(SOLD[0],SOLD[2]); sube=SOLD[1]/np.hypot(SOLD[0],SOLD[2]); ba=cv2.resize(SUELO.astype(F),(wl,hl),interpolation=cv2.INTER_LINEAR)
TT1=np.maximum(TT[:-1:E,:-1:E],TT[1::E,1::E]); cm1=np.where(TT1>-900,np.maximum(TT1,ba),ba); cm1=np.maximum(cm1,cv2.resize(np.where(dp<PB,sup,-50).astype(F),(wl,hl)))
def vis(P_,k_=1.15,nn=190):          # cuánto sol llega a cada punto
    P_=np.asarray(P_,F); so=np.zeros(P_.shape[:-1],F)
    for i in range(1,nn):
        a=i*k_*(1+i*.012); hh=cv2.remap(cm1,(P_[...,0]-X0+pasoS[0]*a).astype(F),(P_[...,2]-Z0+pasoS[1]*a).astype(F),cv2.INTER_LINEAR,borderMode=cv2.BORDER_CONSTANT,borderValue=-50); so=np.maximum(so,np.clip((hh-(P_[...,1]+.35+a*sube))/(.5+a*.03),0,1))
    return 1-so
so=1-vis(np.stack([cx_+X0,ba,cz_+Z0],-1)); so=cv2.GaussianBlur(so,(0,0),.8); gz_,gx_=np.gradient(ba); nn=1/np.sqrt(1+gx_**2+gz_**2); lam=(np.clip((-gx_*SOLD[0]+SOLD[1]-gz_*SOLD[2])*nn,0,1)/SOLD[1])**1.1
SR1=cv2.resize(SR.astype(F),(wl,hl)); DR1=cv2.resize(DR.astype(F),(wl,hl)); rn=lambda c,s:cv2.resize(np.random.default_rng(s).random((hl//c+2,wl//c+2)).astype(F),(wl,hl),interpolation=cv2.INTER_CUBIC); mzc=lambda a,b,m:a*(1-m[...,None])+b*m[...,None]
C=lambda *a:np.array(a,F)/255; ar=C(255,208,142)[None,None]*(.90+.14*rn(40,1)+.08*rn(9,2))[...,None]
ci1=np.clip(up(DC)/6,0,1).astype(F); cam1=np.minimum(np.minimum(DMu,DPu),DAu+4); ar=mzc(ar,C(222,186,140)*(.80+.22*rn(5,3)+.14*rn(18,4))[...,None],ci1); ar=mzc(ar,C(244,214,170)*(.86+.2*rn(4,13))[...,None],ci1*(1-ss(8,13,cam1)).astype(F)*.9)
ca=((1-ss(5.5,10,DR1+3*(rn(12,6)-.5)))*(1-ci1)*.5).astype(F); ar=mzc(ar,C(206,156,100)*(.88+.24*rn(4,7))[...,None],ca)
r1=np.hypot(cx_+X0-OC[0],(cz_+Z0-OC[1])/1.3)+14*(rn(14,8)-.5); hi=((1-ss(56,92,r1))*(.55+.45*rn(6,9))*ss(7,12,DR1)).astype(F); ar=mzc(ar,C(92,132,50)*(.8+.4*rn(3,10))[...,None],hi); ar=mzc(ar,C(70,104,84),np.clip((.5-ba)/1.2,0,1)*(cv2.resize(ch.astype(F),(wl,hl))>.02))
rc=((cv2.resize(((zc*(roca>1)>.5)|(ROC>1.2)).astype(F),(wl,hl))>.5)|(cv2.resize(acan.astype(F),(wl,hl))>5)).astype(F); ar=mzc(ar,C(222,160,104)*(.85+.3*rn(7,21))[...,None],rc)
aoS=np.clip(cv2.resize(np.where(SOL[::CE*E,::CE*E]>0,0,Df).astype(F),(wl,hl))/6,0,1)*.34+.66; li=(np.clip(lam*(1-so),0,1.7)*.86)[...,None]*C(255,186,108)+(aoS*.60)[...,None]*C(212,176,206); lz=np.zeros((hl,wl),F)
for a in [a for a in AN if a[1]>-5]+FAR:
    x_,z_=int(a[0]-X0),int(a[2]-Z0); R9=11; a0,b0,a1,b1=max(0,x_-R9),max(0,z_-R9),min(wl,x_+R9+1),min(hl,z_+R9+1)
    if a1>a0 and b1>b0: gz9,gx9=np.mgrid[b0:b1,a0:a1]; lz[b0:b1,a0:a1]+=np.clip(1-np.hypot(gx9-x_,gz9-z_)/R9,0,1)**1.5*np.clip(1-(a[1]-ba[min(hl-1,max(0,z_)),min(wl-1,max(0,x_))])/14,0,1)
li=li+(np.minimum(lz,1.4)*1.10)[...,None]*C(255,150,62)
im=ar*li*1.06; im=im/np.maximum(1,im.max(-1,keepdims=True)); cv2.imwrite(RAIZ+'texturas/mo_luz.png',(im[...,::-1]*255).astype(np.uint8)); print('luz',im.shape,im.mean((0,1)))
# ---- malla del suelo en baldosas: arena, ciudad y, en lo empinado, roca o muro
uv2=lambda v:np.stack([(v[:,0]-X0)/wl,(v[:,2]-Z0)/hl],1); TA=180; PASOT={}
D_all=np.minimum(DR,np.where(GZ<1230,DA,999)); D_all=np.minimum(D_all,np.where(DC>-30,DC*0+40,999))
for iz_ in range(-(-(Z1-Z0)//TA)):
    for ix_ in range(-(-(X1-X0)//TA)):
        a,b=X0+ix_*TA,Z0+iz_*TA; ve=(GX>=a)&(GX<=a+TA)&(GZ>=b)&(GZ<=b+TA); dmin=D_all[ve]; dcm=DC[ve].max() if ve.any() else -99
        if not dmin.size or dmin.min()>430: continue
        st=(6 if dcm>-40 else 5) if dmin.min()<60 else 10 if dmin.min()<200 else 18; PASOT[(ix_,iz_)]=st; xs_=np.arange(a,min(a+TA,X1)+.1,st); zs_=np.arange(b,min(b+TA,Z1)+.1,st); XX,ZZ=np.meshgrid(xs_,zs_,indexing='ij'); Y=map_coordinates(SUELO,[(ZZ-Z0)/CE,(XX-X0)/CE],order=1,mode='nearest'); t_=rejilla(len(xs_),len(zs_)); v=np.stack([XX.ravel(),Y.ravel(),ZZ.ravel()],1); c=v[t_].mean(1)
        qu=np.maximum(np.abs(c[:,0]-PC[0]),np.abs(c[:,2]-PC[1]))<PB-6
        for c_,b_,h_ in PEQ: qu|=np.maximum(np.abs(c[:,0]-c_[0]),np.abs(c[:,2]-c_[1]))<b_-8
        for zz,s_ in((TZ[0],1),(TZ[1],-1)): zz_=v[t_][:,:,2]; hy=v[t_][:,:,1]; qu|=((zz_.min(1)<zz+s_*2)&(zz_.max(1)>zz+s_*2)&(hy.max(1)-hy.min(1)>6)&(np.abs(c[:,0]-TX)<320))|((np.abs(c[:,0]-TX)<AB)&(c[:,2]>TZ[0]-4)&(c[:,2]<TZ[1]+4)&(c[:,1]<20)&(hy.max(1)-hy.min(1)>6))
        for lado in range(4):
            i=np.arange(len(xs_ if lado<2 else zs_)); idx=[i*len(zs_),i*len(zs_)+len(zs_)-1,i,(len(xs_)-1)*len(zs_)+i][lado]; w=v[idx]; n_=len(w)
            if DC[ve].max()>-4 or np.abs(np.maximum(np.abs(w[:,0]-PC[0]),np.abs(w[:,2]-PC[1]))-0).min()<PB+4: continue
            vv=np.concatenate([w,w-[0,7.,0]]); nr=[(0,0,-1),(0,0,1),(-1,0,0),(1,0,0)][lado]; mete(f'arena_{iz_}_{ix_}',vv,np.tile(nr,(len(vv),1)),np.stack([vv[:,0]/7,vv[:,2]/7],1),[1,1,1],[[k,k+1,k+n_] for k in range(n_-1)]+[[k+1,k+n_+1,k+n_] for k in range(n_-1)],uv2(vv))
        dv=map_coordinates(np.where(ro2&(Df<0),Df,9.),[(v[:,2]-Z0)/CE,(v[:,0]-X0)/CE],order=1); dc_=map_coordinates(np.where(ro2&(Df<0),Df,9.),[(c[:,2]-Z0)/CE,(c[:,0]-X0)/CE],order=1); qu|=(np.maximum(dv[t_].max(1),dc_)<-.6)&(c[:,2]<1015)          # lo que tapan las casas
        t_=t_[~qu]
        if not len(t_): continue
        nt=np.cross(v[t_[:,1]]-v[t_[:,0]],v[t_[:,2]]-v[t_[:,0]]); nt/=np.linalg.norm(nt,axis=1,keepdims=True); nt*=np.sign(nt[:,1:2]); c=v[t_].mean(1); dcu=map_coordinates(DC,[(c[:,2]-Z0)/CE,(c[:,0]-X0)/CE],order=1); roc=map_coordinates(((zc>.02)*(roca>.25)+(acan>3)+(ROC>1.2)*(DR>22))*1.,[(c[:,2]-Z0)/CE,(c[:,0]-X0)/CE],order=1)>.3
        can=map_coordinates(np.where((zc>.05)&(DR>anc-14),1.,0.),[(c[:,2]-Z0)/CE,(c[:,0]-X0)/CE],order=1)>.4; aflo=map_coordinates((ROC>.9)*1.,[(c[:,2]-Z0)/CE,(c[:,0]-X0)/CE],order=1)>.34; emp=((nt[:,1]<.80)&(dcu>0))|((nt[:,1]<.985)&roc)|((nt[:,1]<.93)&can)|aflo; roc=roc|can|aflo
        for nom,m in((f'arena_{iz_}_{ix_}',(~emp)&(dcu<=0)),(f'calle_{iz_}_{ix_}',(~emp)&(dcu>0))):
            if m.any(): us,inv=np.unique(t_[m],return_inverse=True); w=v[us]; mete(nom,w,np.tile([0,1.,0],(len(w),1)),np.stack([w[:,0]/7,w[:,2]/7],1),[1,1,1],inv.reshape(-1,3),uv2(w))
        for nom,m in((f'roca@{ix_}_{iz_}',emp&roc),(f'mamp@{ix_}_{iz_}',emp&~roc)):
            if not m.any(): continue
            w=v[t_[m]].reshape(-1,3); n3=np.repeat(nt[m],3,0); h=np.abs(n3[:,0])>np.abs(n3[:,2]); esc_=26. if nom[0]=='r' else 16.; mete(nom,w,n3,np.stack([np.where(h,w[:,2],w[:,0])/esc_,-w[:,1]/esc_],1),np.tile((1.,.95,.88) if nom[0]=='r' else (1.,.92,.78),(len(w),1)),np.arange(len(w)).reshape(-1,3))
# la calzada antigua: el mismo empedrado de la ciudad, que asoma y se pierde en la arena (el borde lo funde la transparencia)
def ysuelo(p):          # altura exacta de la malla de arena, triángulo a triángulo
    ix_,iz_=int((p[0]-X0)//TA),int((p[1]-Z0)//TA); st=PASOT.get((ix_,iz_),6); u,w=(p[0]-X0-ix_*TA)/st,(p[1]-Z0-iz_*TA)/st; i,k=int(u),int(w); u-=i; w-=k; Yk=lambda a,b:float(map_coordinates(SUELO,[[(iz_*TA+(k+b)*st)/CE],[(ix_*TA+(i+a)*st)/CE]],order=1,mode='nearest')[0])
    return Yk(0,0)*(1-u-w)+u*Yk(1,0)+w*Yk(0,1) if u+w<=1 else Yk(1,1)*(u+w-1)+(1-u)*Yk(0,1)+(1-w)*Yk(1,0)
ruT=np.random.default_rng(41).random((400,9)); 
def asoma(s,l):          # 0 = arena, 1 = empedrado
    a_=s/9.; b_=(l+9)/3.2; i,k=int(a_)%398,min(int(b_),6); u,w=a_%1,b_-int(b_); u,w=u*u*(3-2*u),w*w*(3-2*w); n=(ruT[i,k]*(1-u)+ruT[i+1,k]*u)*(1-w)+(ruT[i,k+1]*(1-u)+ruT[i+1,k+1]*u)*w; g=.5+.5*math.sin(s*.021+1.3*math.sin(s*.0063)); return float(ss(.42,.66,n*.62+g*.46-.16*max(0,abs(l)-4.6)))
PS=2.; cols=np.linspace(-7.2,7.2,9); tr=np.arange(S_CIU[1]+66,S_TEM[0]-4,PS)
for q0 in range(0,len(tr)-1,30):
    f=tr[q0:q0+31]; 
    if len(f)<2: continue
    al=np.array([[asoma(s,l) if 0<k<8 else 0. for k,l in enumerate(cols)] for s in f]); 
    if S_CAN[0]<f.mean()<S_CAN[1]: al*=.8
    pt=np.array([[sl(s,l) for l in cols] for s in f]); yy=np.array([[ysuelo(p) for p in h] for h in pt]); v=np.stack([pt[...,0],yy+.09,pt[...,1]],-1).reshape(-1,3); t_=rejilla(len(f),9); t_=t_[al.reshape(-1)[t_].max(1)>.02]
    if len(t_): nm=f'losa_{q0//30}'; mete(nm,v,np.tile([0,1.,0],(len(v),1)),np.array([(l/6.2,s/6.2) for s in f for l in cols]),[1,1,1],t_,uv2(v)); PZ[nm][-1][3][:,3]=al.reshape(-1)
v=[(OC[0]-100,AGUA,OC[1]-105),(OC[0]+100,AGUA,OC[1]-105),(OC[0]+100,AGUA,OC[1]+105),(OC[0]-100,AGUA,OC[1]+105)]; mete('agua',v,np.tile([0,1.,0],(4,1)),[(p[0]/16,p[2]/16) for p in v],[1,1,1],[[0,1,2],[0,2,3]])
# ================================================================ sol y sombra en todo lo de fuera, punto a punto
SC,AMB=np.array([1.42,.93,.50]),np.array([.86,.72,.88])
LUCES=cKDTree(np.array([a for a in AN if a[1]>-5]+FAR,float)); LUZP=np.array([a for a in AN if a[1]>-5]+FAR,float)
def faroles(P_,N_=None,al=12.):          # lo que calientan los faroles y antorchas a cada punto
    q,ix=LUCES.query(P_,k=4); c=np.zeros(len(P_))
    for j in range(4):
        d=LUZP[ix[:,j]]-P_; r_=q[:,j]+.3; c+=np.clip(1-r_/al,0,1)**1.7*(1. if N_ is None else .35+.65*np.clip((d*N_).sum(1)/r_,0,1))
    return np.minimum(c,1.3)
for nom in list(PZ):
    if not nom.startswith(FUERA): continue
    for i,k in enumerate(PZ[nom]):
        pass
    V=np.concatenate([k[0] for k in PZ[nom]]); N=np.concatenate([k[1] for k in PZ[nom]]); N=N/(np.linalg.norm(N,axis=1,keepdims=True)+1e-9); ce=np.concatenate([np.tile(k[0].mean(0),(len(k[0]),1)) for k in PZ[nom]]); pr=V+N*1.6+(ce-V)*.06; vv=vis(pr[None])[0]; al=V[:,1]-map_coordinates(SUELO,[(pr[:,2]-Z0)/CE,(pr[:,0]-X0)/CE],order=1,mode='nearest'); ao=.70+.30*ss(-1,9,al); ao=np.where(N[:,1]<-.5,ao*.75,ao)
    li=SC*(np.clip(N@SOLD,0,1)*(1+1.1*np.clip(N[:,1],0,1))*vv*.98)[:,None]+AMB*((.60+.12*N[:,1])*ao)[:,None]+np.array([1.,.60,.34])*(.20*np.clip(1-al/16,0,1)*np.clip(1-np.abs(N[:,1]),0,1))[:,None]+np.array([1.25,.66,.24])*(1.05*faroles(V,N))[:,None]; o=0
    for i,k in enumerate(PZ[nom]): n=len(k[0]); c=k[3].copy(); c[:,:3]*=li[o:o+n]; c[:,:3]/=np.maximum(1,c[:,:3].max(1,keepdims=True)); PZ[nom][i]=(k[0],k[1],k[2],c,k[4],k[5]); o+=n
for k,l in AD.items():
    if l:
        a=np.array(l); fu=~((sB(roof.astype(float),a[:,[0,2]])>.5)&(a[:,1]<sB(SUELO,a[:,[0,2]])-3)|(np.abs(a[:,0]-TX)<AB)&(a[:,2]>TZ[0])&(a[:,2]<TZ[1])); gr_={'yardang':(20.,9.),'faraon':(8.,14.),'esfinge':(14.,8.),'esfinge_p':(5.,2.5),'craneo':(11.,8.),'columna_g':(4.5,16.),'columna_d':(2.6,8.),'columna_rota':(2.6,4.),'obelisco':(3.,10.),'chacal':(2.6,5.),'penasco':(2.2,1.2),'mano_g':(9.,8.),'bloque':(2.6,1.),'palmera':(1.5,7.),'acacia':(1.5,5.)}.get(k,(1.2,2.5)); pared_=k in('mirador','portal','tienda','ventana','balcon'); su_=np.array([SOLD[0],0,SOLD[2]])/np.hypot(SOLD[0],SOLD[2])          # se mira la luz fuera de la propia pieza, del lado del sol
        pt=a[:,:3]+(np.stack([np.sin(a[:,3])*1.6,0*a[:,3]+1.6,np.cos(a[:,3])*1.6],1) if pared_ else su_*(gr_[0]*a[:,4])[:,None]+np.stack([0*a[:,4],gr_[1]*a[:,4],0*a[:,4]],1)); vv=vis(pt[None])[0]; fp=faroles(a[:,:3]+[0,2.,0]); co_=np.where((np.array([k in('mirador','portal','tienda','ventana','balcon')])),np.clip(np.sin(a[:,3])*SOLD[0]+np.cos(a[:,3])*SOLD[2],0,1)*1.25,.50); [q.extend([float(x) for x in (np.array([.80,.67,.74])*1.02+np.array([1.05,.62,.26])*(vv[i]*co_[i])+np.array([.75,.36,.10])*fp[i])] if fu[i] else [-1.,0.,0.]) for i,q in enumerate(l)]
# ---- piezas lisas (color por punto): palmera, pinchos, red y escarabajo
def tuboL(nom,pts,rs,n,cs):
    pts=np.array(pts,float); b=np.arange(n+1)*TAU/n; v=[];m=[];c=[]
    for i,q_ in enumerate(pts):
        d=pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)]; d/=np.linalg.norm(d); e=np.cross(d,[0.3,.1,1.]); e/=np.linalg.norm(e); f=np.cross(d,e)
        for x in b: w=e*math.cos(x)+f*math.sin(x); v.append(q_+w*rs[i]); m.append(w); c.append(np.array(cs[i])*(.70+.30*np.clip(w@SOLD*.7+w[1]*.3+.3,0,1)))
    mete(nom,v,m,np.zeros((len(v),2)),np.array(c),rejilla(len(pts),n+1))
for k in range(7):
    a=k*TAU/7+.3; d=np.array([math.cos(a),math.sin(a)]); o=np.array([-d[1],d[0]]); q9=.75+.3*(k%3); v=[(d[0]*.05-o[0]*.06,0,d[1]*.05-o[1]*.06),(d[0]*.05+o[0]*.06,0,d[1]*.05+o[1]*.06),(d[0]*.42*q9,.62*q9,d[1]*.42*q9),(d[0]*.85*q9,.50*q9,d[1]*.85*q9)]
    for sg in(1,-1): mete('mata',v,np.tile([0,sg*1.,0],(4,1)),np.zeros((4,2)),np.array([[.34,.28,.14],[.34,.28,.14],[.66,.56,.28],[.86,.74,.42]])*(1 if sg>0 else .8),[[0,1,2],[1,3,2]])
tuboL('palmera',[(0,-.5,0),(.15,1.5,.05),(.5,3.4,.1),(1.05,5.4,.1),(1.8,7.3,.0)],[.36,.27,.23,.20,.22],6,[(.50,.36,.22),(.60,.44,.28),(.56,.40,.25),(.62,.46,.30),(.52,.38,.22)])
r_=np.random.default_rng(4)
for k in range(11):
    a=k*TAU/11+r_.uniform(-.2,.2); d=np.array([math.cos(a),0,math.sin(a)]); e=np.array([-d[2],0,d[0]]); o=np.array([1.8,7.35,0.]); la=r_.uniform(3.2,4.2); al=r_.uniform(.7,1.5); f=np.array([0,.25,.5,.75,1.]); ce=o+d*(la*f)[:,None]+np.array([0,1,0])*(al*np.sin(f*2.0)-f*f*2.5)[:,None]; w=np.array([.12,.62,.66,.46,.05]); v=np.concatenate([ce-e*w[:,None]-[0,.18,0]*(w>.2)[:,None],ce,ce+e*w[:,None]-[0,.18,0]*(w>.2)[:,None]]); g=np.array([.30,.42,.13])*r_.uniform(.8,1.25); c=np.concatenate([np.outer([.6,.75,.85,.95,1.1],g),np.outer([.8,1.,1.1,1.25,1.4],g),np.outer([.7,.9,1.,1.1,1.2],g)])
    t_=rejilla(3,5); 
    for sg in(1,-1): PZ.setdefault('palmera',[]).append((v,np.tile([0,sg*1.,0],(15,1)),np.zeros((15,2)),np.concatenate([c*(1 if sg>0 else .62),np.ones((15,1))],1),orienta(v,np.tile([0,sg*1.,0],(15,1)),t_),np.zeros((15,2))))
for i in range(5):
    for j in range(4):
        x,z=(i-2)*1.05+(j%2)*.4,(j-1.5)*1.1; b=np.arange(6)*TAU/5; v=[(x+math.cos(q_)*.26,0,z+math.sin(q_)*.26) for q_ in b]+[(x,2.1,z)]*6; m=[(math.cos(q_),.2,math.sin(q_)) for q_ in b]*2; mete('pinchos',v,m,np.zeros((12,2)),np.array([[.42,.36,.30]]*6+[[.95,.92,.86]]*6)*np.tile(.75+.25*np.cos(b-2),2)[:,None],[[k,k+1,k+6] for k in range(5)])
for k in range(5): a=(k-2)*.42; tuboL('red',[(math.cos(b_)*math.cos(a)*2.6,math.sin(a)*2.0+1.6,math.sin(b_)*math.cos(a)*2.6) for b_ in np.arange(13)*TAU/12],[.05]*13,3,[(.86,.76,.52)]*13)
for k in range(6): a=k*math.pi/6; tuboL('red',[(math.cos(a)*math.cos(b_)*2.6,math.sin(b_)*2.0+1.6,math.sin(a)*math.cos(b_)*2.6) for b_ in np.linspace(-.9,math.pi+.9,13)],[.05]*13,3,[(.80,.70,.46)]*13)
tuboL('dardo',[(0,0,-.9),(0,0,.7),(0,0,.72),(0,0,1.05)],[.035,.035,.10,.004],4,[(.5,.34,.2),(.5,.34,.2),(.9,.9,.86),(1,1,.95)])
for sg in(1,-1): mete('dardo',[(0,0,-.95),(sg*.16,.12,-1.0),(sg*.16,.12,-.7),(0,0,-.55)],np.tile([0,1.,0],(4,1)),np.zeros((4,2)),[.8,.15,.1],[[0,1,2],[0,2,3]])
b=np.arange(9)*TAU/8; mete('bicho',[(math.cos(q_)*.22,.03,math.sin(q_)*.34) for q_ in b]+[(math.cos(q_)*.13,.20,math.sin(q_)*.2) for q_ in b],[(math.cos(q_),.4,math.sin(q_)) for q_ in b]*2,np.zeros((18,2)),np.array([[.04,.05,.07]]*9+[[.16,.24,.34]]*9),[[k,k+1,k+9] for k in range(8)]+[[k+1,k+10,k+9] for k in range(8)]+[[9,9+k,10+k] for k in range(1,7)])
# ================================================================ guardar
cab={'mallas':{},'grid':dict(x0=X0,z0=Z0,ce=CE,nx=NX,nz=NZ)}; pos=0; fo=open('/tmp/momia/plano.bin','wb'); tot=0; por={}
for nom,Ls in sorted(PZ.items()):
    o=0;I=[]
    for k in Ls: I.append(k[4]+o); o+=len(k[0])
    A_=[np.concatenate([k[i] for k in Ls]).astype(F) for i in(0,1,2,3,5)]; I=np.concatenate(I).astype(np.int32); cab['mallas'][nom]=dict(nv=o,ni=int(I.size),pos=pos,uv2=nom.startswith(('arena_','calle_','losa_'))); tot+=I.size//3; q=nom.split('@')[0].split('_')[0]; por[q]=por.get(q,0)+I.size//3
    for a in A_+[I]: b=a.tobytes(); fo.write(b); pos+=len(b)
qz=lambda A:(np.round(A*64)/64).astype(F)
for k,A_ in(('H',qz(H)),('S',qz(TTc)),('D',np.clip(np.round(Df*8)+80,0,255).astype(np.uint8)),('R',ro2.astype(np.uint8)),('V',np.clip(cv2.resize(cv2.GaussianBlur(so,(0,0),1.5),(NX,NZ),interpolation=cv2.INTER_AREA)*255,0,255).astype(np.uint8))): b=A_.tobytes(); cab[k]=[pos,len(b)]; fo.write(b); pos+=len(b)
sr=np.arange(0,S_FIN+.1,5.); pr=en(sr); cab['ruta']=[[float(a),float(b),float(c)] for (a,b),c in zip(pr,ys(sr))]; tp=tg(sr); an=np.unwrap(np.arctan2(tp[:,0],tp[:,1])); cab['curva']=[float(x) for x in np.gradient(an,5.)]
cab['ancho']=[float(hw(s)) if s>S_BOCA-4 else (9. if S_COR[0]<s else 9.5 if S_TEM[0]-10<s<S_TEM[1]+10 else 11. if s<S_CIU[1] or S_RUI[0]<s<S_RUI[1] else 9.5 if S_CAN[0]<s<S_CAN[1] else 14.) for s in sr]
sa=np.arange(0,A.fin+.1,5.); pa=A.en(sa); ta=A.tg(sa); aa=np.unwrap(np.arctan2(ta[:,0],ta[:,1])); cab['atajo']=[[float(a),float(b),float(c)] for (a,b),c in zip(pa,A.y(sa))]; cab['curva_a']=[float(x) for x in np.gradient(aa,5.)]
cab['sitios']=AD; cab['ballestas']=BA; cab['antorchas']=[list(map(float,a)) for a in AN]
cab['s']=dict(ciudad=list(S_CIU),viaducto=list(S_VIA),dunas=list(S_DUN),oasis=list(S_CAN),ruinas=list(S_RUI),templo=list(S_TEM),cornisa=list(S_COR),boca=S_BOCA,pozo=list(S_POZ),meta=META,fin=S_FIN,bif=list(FORK),foso=list(FOSO),sala=[FX,yF,FZ,*RF],sarc=[SX,yF+2.6,SZ],charca=[*OC,AGUA],galeria=list(GAL),pozo_c=[*PC,PW,PF,yt],templo_c=[TX,*TZ,AB,AH],alto=12.,alto_b=17.,alto_sala=ha,atajo_av=[AV0,AV1],sellos=[30.,190.,350.,520.,690.,860.,S_CIU[1]-70,S_DUN[0]+70,S_DUN[0]+260,S_DUN[0]+430,S_CAN[0]+130,S_RUI[0]+20,S_RUI[0]+170,S_RUI[1]+20,S_TEM[1]+8,S_COR[0]+30,S_COR[0]+190,FOSO[0]-50,FORK[1]+48],sellos_a=[70.,240.,420.,590.,770.,930.],pir=[*PC,PB,PH])
fo.close(); json.dump(cab,open('/tmp/momia/plano.json','w'),default=float); print('triángulos',tot,por,'mallas',len(PZ)); print({k:len(v) for k,v in AD.items()})
v=cv2.resize(im,None,fx=.5,fy=.5,interpolation=cv2.INTER_AREA); k=(cv2.resize(Df.astype(F),(v.shape[1],v.shape[0]))<0); v[k]=v[k]*.6+np.array([.4,.1,.1])*.4; n=v.shape[0]//3; cv2.imwrite('/tmp/z.jpg',(np.hstack([v[i*n:(i+1)*n][::-1,::-1] for i in range(3)])[...,::-1]*255).astype(np.uint8))
