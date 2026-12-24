"""Piezas compartidas por la carroza, el camión de altavoces y los pequeños"""
from orugas import *
from choque import bola_malla,volante
from piezas import cilindro
def eje_(d):
    d=np.array(d,float); d/=np.linalg.norm(d); a=np.cross(d,[0,1.,0]) if abs(d[1])<.9 else np.cross(d,[1.,0,0]); a/=np.linalg.norm(a); return d,a,np.cross(d,a)
def torno_dir(v,parte,perfil,c,d,lados,col,br=.45,dentro=None):
    """objeto de revolución hacia d: perfil = [(radio, avance)…]; dentro = color a partir del punto más ancho (la boca)"""
    d,a,b=eje_(d); P=[];N=[];K=[];T_=[]; m=len(perfil); im=max(range(m),key=lambda i:perfil[i][0]); c=np.array(c,float)
    for i,(r,h) in enumerate(perfil):
        q0,q1=perfil[max(i-1,0)],perfil[min(i+1,m-1)]; dr,dh=q1[0]-q0[0],q1[1]-q0[1]; l=math.hypot(dr,dh) or 1.
        for j in range(lados): t=math.tau*j/lados; w=a*math.cos(t)+b*math.sin(t); P.append(c+d*h+w*r); N.append(w*dh/l-d*dr/l); K.append(dentro if dentro is not None and i>im else col)
    for i in range(m-1):
        for j in range(lados): p=i*lados+j;q=i*lados+(j+1)%lados; T_+=[[p,q,p+lados],[q,q+lados,p+lados]]
    P=np.array(P);T_=np.array(T_); k=np.linalg.norm(np.cross(P[T_[:,1]]-P[T_[:,0]],P[T_[:,2]]-P[T_[:,0]]),axis=1)>1e-9; v.malla(parte,P,N,v._orienta(P,N,T_[k]),K,br)
def bocina(v,parte,c,d,R,L,col,br=.8,dentro=(.10,.09,.09),lados=14):
    """bocina de trompeta: c = culo, d = hacia dónde grita"""
    pr=[(R*.30,-L*.16),(R*.34,-L*.02),(R*.14,.0),(R*.15,L*.35),(R*.26,L*.62),(R*.52,L*.84),(R*.96,L*.985),(R*1.02,L),(R*.94,L*.985),(R*.48,L*.83),(R*.22,L*.62),(R*.0,L*.50)]; torno_dir(v,parte,pr,c,d,lados,col,br,dentro)
def cono_alt(r,R):
    """perfil de un altavoz: 0 en la tapa, negativo hacia dentro"""
    t=r/R; return np.where(t<.26,-.10+.34*np.sqrt(np.clip(.26**2-t*t,0,1))*1.1,np.where(t<.78,-.42*(.80-t)/.54-.02,np.where(t<.92,.055*np.sin((t-.78)/.14*math.pi),.03)))*R
def p_alt(r,R,a,c,g,anillo=C(150,150,152),cono=C(34,33,34),tapa=C(70,70,74)):
    t=r/R; c,g=mezcla(c,g,t<1.0,cono,.16); c,g=mezcla(c,g,t<.255,tapa,.45); c,g=mezcla(c,g,(t>.78)&(t<.92),C(20,20,21),.35); c,g=mezcla(c,g,(t>=.92)&(t<1.),anillo,.72); return mezcla(c,g,(t>=.93)&(t<.99)&(np.abs(ang(a,8))*r<R*.028),C(30,30,32),.6)
def bandera(v,c,la,al,col,parte='bandera',pico=.35,n=9,m=4):
    from elefante import bandera as b; b(v,c,la,al,col,parte,pico)
def flores(v,parte,pts,r=.055,cols=((.96,.56,.08),(.98,.80,.16)),paso=1.7,cae=.0):
    P=np.array(curva(pts,8)) if len(pts)>2 else np.array(pts,float); L=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]); n=max(2,int(L[-1]/(r*paso)))
    for k in range(n): s=(k+.5)*L[-1]/n; q=[float(np.interp(s,L,P[:,i])) for i in range(3)]; bola_malla(v,parte,q,r,cols[(k//2)%len(cols)],5,3,.05)
