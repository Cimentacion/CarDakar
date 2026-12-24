"""Trenes de orugas de las máquinas grandes: camino, ruedas, bastidor y zapata"""
from persona import *
from scipy.spatial import ConvexHull
def camino(RU,m=400,ex=0.):
    P=np.array([(z+math.cos(a)*(r+ex),y+math.sin(a)*(r+ex)) for z,y,r in RU for a in np.linspace(0,math.tau,120,endpoint=False)]); H=P[ConvexHull(P).vertices]; H=np.vstack([H,H[:1]]); L=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(H,axis=0),axis=1))]); s=np.linspace(0,L[-1],m,endpoint=False); return np.stack([np.interp(s,L,H[:,0]),np.interp(s,L,H[:,1])],1),L[-1]
class Tren:
    """RU = [(z,y,r)] ruedas; X = centro del tren; W = ancho de la zapata; N = zapatas por lado"""
    def __init__(s,RU,X,W,N): s.RU,s.X,s.W,s.N=RU,X,W,N; s.L=camino(RU)[1]; s.H=camino(RU,70)[0]
    def ruedas(s,p,f=True):
        e=esp(p); x=np.abs(e[...,0]-s.X); d=9.
        for i,(z0,y0,r) in enumerate(s.RU):
            y=p[...,1]-y0; z=p[...,2]-z0; q=np.sqrt(y*y+z*z); a=np.arctan2(z,y); w=np.maximum(np.abs(q-(r-.05))-.045,x-s.W*.36); w=np.minimum(w,np.maximum(q-r+.06,np.abs(x-s.W*.20)-.018)); w=u(w,np.maximum(q-r*.36,x-s.W*.42),.015); w=np.minimum(w,np.maximum(q-r*.20,x-s.W*.46))
            if f: w=np.minimum(w,np.maximum(np.sqrt((ang(a,8)*q)**2+(q-r*.55)**2)-r*.055,x-s.W*.20-.034)); w=res(w,np.maximum(np.sqrt((ang(a+.39,8)*q)**2+(q-r*.74)**2)-r*.085,s.W*.14-x),.006) if r>.3 else w
            d=np.minimum(d,w)
        return d
    def bastidor(s,p,f=True):
        """larguero entre ruedas, con su tensor"""
        e=esp(p); x=e[...,0]-s.X; y,z=p[...,1],p[...,2]; zz=[q[0] for q in s.RU]; a,b=min(zz),max(zz); ym=max(q[1] for q in s.RU); d=np.maximum(ext(poli(z,y,[(a+.12,ym-.10),(a+.35,ym-.17),(b-.35,ym-.17),(b-.12,ym-.10),(b-.12,ym+.10),(b-.45,ym+.17),(a+.45,ym+.17),(a+.12,ym+.10)],.02),x,s.W*.30,.02),-9); d=np.minimum(d,cil(e,(s.X+s.W*.34,ym+.02,b-.95),(s.X+s.W*.34,ym+.02,b-.15),.045,.01)); 
        if f: d=np.where(np.abs(x)>s.W*.28,surco(d,np.minimum(np.abs(rep(z,.62)),np.abs(caja2(rep(z+.31,.62),y-ym,.20,.09,.02))),.008,.008),d)
        return d
    def zapata(s,p,f=True):
        x,y,z=np.abs(p[...,0]),p[...,1],p[...,2]; h=s.L/s.N/2; w=s.W/2; d=caja(p,(0,.014,0),(w,.012,h*.94),.005); d=u(d,caja(p,(0,.042,-h*.45),(w*.98,.024,h*.13),.006),.006); d=np.minimum(d,caja(p,(0,.030,h*.45),(w*.98,.012,h*.12),.005)); d=np.minimum(d,caja(esp(p),(w*.20,-.022,0),(.030,.030,h*1.02),.010)); 
        if f: d=u(d,np.sqrt((x-w*.42)**2+(z-h*.02)**2+((y-.026)*1.4)**2)-.016,.003); d=u(d,np.sqrt((x-w*.72)**2+(z-h*.02)**2+((y-.026)*1.4)**2)-.016,.003)
        return d
def caja_malla(v,parte,c,h,col,br,quita=()):
    """caja lisa de seis caras (12 triángulos) con color por vértice"""
    P=[];N=[];T=[]
    for ax in range(3):
        for s_ in(1,-1):
            if (ax,s_) in quita: continue
            n=np.zeros(3);n[ax]=s_; a=np.zeros(3);a[(ax+1)%3]=1; b=np.cross(n,a); o=np.array(c)+n*np.array(h); i=len(P)
            for x,y in((-1,-1),(1,-1),(1,1),(-1,1)): P.append(o+(a*x+b*y)*np.array(h)); N.append(n)
            T+=[[i,i+1,i+2],[i,i+2,i+3]]
    v.malla(parte,P,N,v._orienta(P,N,T),col,br)
def zapata_malla(v,tr):
    h=tr.L/tr.N/2; w=tr.W/2; A=(.43,.375,.32); B=(.68,.63,.57)
    caja_malla(v,'zapata',(0,.012,0),(w,.013,h*.95),A,.56); caja_malla(v,'zapata',(0,.050,-h*.55),(w*.985,.027,h*.15),B,.68,((1,-1),)); caja_malla(v,'zapata',(0,.034,h*.42),(w*.985,.012,h*.12),A,.56,((1,-1),))
    for s in(1,-1): caja_malla(v,'zapata',(s*w*.22,-.024,0),(.030,.028,h*.80),(.33,.28,.25),.54,((1,1),)); caja_malla(v,'zapata',(s*w*.62,.032,-h*.05),(.022,.010,.022),B,.66,((1,-1),))
def pinta_acero(p,n,s=3): c,g=metal(p,n,(128,118,106),.60,s,.8); a=fbm(p,6,s+2); c,g=mezcla(c,g,ss(.42,.62,a)*.75,C(98,70,46),.12); return mezcla(c,g,ss(.55,.72,fbm(p,15,s+5))*.6,C(72,58,44),.05)
def vieja(p,n,col,s=0,suc=.6,oxi=.5,br=.36,yb=0.,ya=2.):
    """pintura de máquina machacada: desconchones con su borde claro, óxido y churretes largos"""
    c,g=chapa(p,n,col,suc,oxi*.5,br,s,yb,ya); a=fbm(p,3.4,s+11)*.55+fbm(p,13,s+12)*.45; k=.665-.10*oxi; c,g=mezcla(c,g,ss(k-.018,k-.004,a)*.55,np.minimum(col*1.45+.12,1.),.3); c,g=mezcla(c,g,ss(k,k+.010,a),C(74,50,36)*1.,.10); c,g=mezcla(c,g,ss(k+.03,k+.06,a)*.7,C(46,38,34),.35); ch=fbm(p*V(11,.55,11),1.,s+15); c,g=mezcla(c,g,ss(.56,.80,ch)*.55*suc,C(52,38,30),.12); return c,g
def riesgo(a,b,paso=.16): return ((a+b)%paso)<paso/2          # rayas de peligro
def barandilla(v,parte,pts,h=.55,col=(.86,.68,.20),r=.014,paso=.55,l=5):
    """pasamanos con su listón y postes a lo largo de pts (al nivel del suelo)"""
    P=np.array(pts,float); up=np.array([0,1.,0]); v.tubo(parte,P+up*h,r,col,.40,l); v.tubo(parte,P+up*h*.52,r*.8,col,.40,l)
    for a,b in zip(P[:-1],P[1:]):
        n=max(1,int(round(np.linalg.norm(b-a)/paso)))
        for k in range(n): q=a+(b-a)*k/n; v.tubo(parte,[q,q+up*h],r,col,.40,l)
    v.tubo(parte,[P[-1],P[-1]+up*h],r,col,.40,l)
