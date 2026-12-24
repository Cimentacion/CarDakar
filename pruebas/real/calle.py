"""Ayudas para los vehículos de la calle: ruedas de radios, piernas sueltas que se mueven aparte y tela de capota"""
from orugas import *
from choque import volante,bola_malla
def rueda_radios(v,parte,R,w,col=(.80,.81,.83),goma_c=(.07,.07,.075),n=18,cubo=.045,ancho=.09,franja=None,c=(0,0,0),gr=.0045,lados=26):
    """goma, llanta y radios cruzados; eje x, centro c"""
    c=np.array(c,float); v.aro(parte,tuple(c),(1,0,0),R-w/2,w/2,goma_c,.12,lados,7); v.aro(parte,tuple(c),(1,0,0),R-w*1.02,w*.34,col,.85,lados,5)
    if franja:
        for s in(1,-1): v.aro(parte,tuple(c+[s*w*.40,0,0]),(1,0,0),R-w*.62,w*.13,franja,.3,lados,4)
    v.tubo(parte,[tuple(c-[ancho/2,0,0]),tuple(c+[ancho/2,0,0])],cubo,col,.85,8)
    for k in range(n):
        a=math.tau*k/n; b=a+(.45 if k%2 else -.45); s=1 if (k//2)%2 else -1
        v.tubo(parte,[tuple(c+[s*ancho*.42,cubo*.8*math.cos(b),cubo*.8*math.sin(b)]),tuple(c+[0,(R-w)*math.cos(a),(R-w)*math.sin(a)])],gr,col,.85,3,False)
def pierna_suelta(v,nom,pan,zap=(56,40,30),caras=330,peso=.7,muslo=.43,pierna=.42,s=3):
    """nom_muslo y nom_pierna: cuelgan de la cadera y de la rodilla hacia −y; la puntera, hacia +z"""
    fm=lambda p,f=True:caps(p,(0,0,0),(0,-muslo,0),.102,.076)-(caida(p,.007,22,s) if f else 0); v.pon(nom+'_muslo',lambda p:fm(p,False),(-.13,-muslo-.10,-.13),(.13,.13,.13),.012,int(caras*.45),lambda p,n:tela(p,n,pan,6),fm,peso,ao=.04)
    za=lambda p:np.minimum(*zapato(p,(0,-pierna,0),(0,-.12,1),e=1.08)); fp=lambda p,f=True:np.minimum(caps(p,(0,0,0),(0,-pierna+.05,0),.074,.056)-(caida(p,.006,24,s+1) if f else 0),za(p))
    v.pon(nom+'_pierna',lambda p:fp(p,False),(-.10,-pierna-.14,-.12),(.10,.10,.26),.010,int(caras*.75),lambda p,n:mezcla(*tela(p,n,pan,6),za(p)<.004,V(*zap)/255*(.7+.5*fbm(p,30,2))[...,None],.35),fp,peso,ao=.04)
def capota(p,n,col=C(30,30,32),s=0): c,g=lleno(p,col,.20); a=fbm(p,7,s); b=ruido(p,170,s+1); c=c*(.75+.45*a+.12*b)[...,None]; return mezcla(c,g,ss(.60,.76,fbm(p,3.5,s+4))*.45,C(120,110,96),.06)
def panuelo_cab(q,fino=True):
    """pañuelo que cubre el pelo y cae por los hombros"""
    x,y,z=q[...,0],q[...,1],q[...,2]; d=elip(q,(0,.036,-.020),(.094,.108,.116)); d=u(d,elip(q,(0,-.10,-.050),(.105,.12,.085)),.05); d=np.maximum(d,-(elip(q,(0,-.005,.070),(.062,.092,.10)))); return d+(.003*np.sin((y+np.abs(x)*.6)*120) if fino else 0)
def sombrero(q,fino=True,ala=.175):
    x,y,z=q[...,0],q[...,1],q[...,2]; r=np.hypot(x,z*.90); d=np.maximum(r-ala,np.abs(y-.062-.35*np.maximum(r-.10,0)*0-.03*(x/.15)**2)-.006); co=np.maximum(elip(q,(0,.085,-.006),(.092,.085,.105)),.055-y); return u(d,co,.012)
def madera_(p,n,col=C(188,146,96),s=3,eje=0):
    q=p.copy(); q[...,eje]*=.08; a=fbm(q,22,s,3); c,g=lleno(p,col,.10); return c*(.55+.7*a)[...,None],g
def torno_eje(v,parte,perfil,c,eje,lados,col,br=.45):
    """objeto de revolución alrededor de cualquier eje: perfil = [(radio, avance)…]"""
    e=np.array(eje,float); e/=np.linalg.norm(e); x=np.cross(e,[0,1,0] if abs(e[1])<.9 else [1,0,0]); x/=np.linalg.norm(x); w=np.cross(e,x); P=[];N=[];T=[]; m=len(perfil)
    for i,(r,h) in enumerate(perfil):
        a0=perfil[max(i-1,0)];a1=perfil[min(i+1,m-1)]; dr,dh=a1[0]-a0[0],a1[1]-a0[1]; l=math.hypot(dr,dh) or 1.
        for j in range(lados): t=math.tau*j/lados; d=x*math.cos(t)+w*math.sin(t); P.append(np.array(c)+d*r+e*h); N.append(d*(dh/l)-e*(dr/l) if abs(dh)+abs(dr)>0 else e)
    for i in range(m-1):
        for j in range(lados): a=i*lados+j;b=i*lados+(j+1)%lados; T+=[[a,b,a+lados],[b,b+lados,a+lados]]
    P=np.array(P,float);N=np.array(N,float);T=np.array(T); k=np.linalg.norm(np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]]),axis=1)>1e-9; v.malla(parte,P,N,v._orienta(P,N,T[k]),col,br)
def foco(v,c,r,eje=(0,0,1),lados=12,cromo=(.80,.81,.83),luz=(1.,.96,.80),parte='caja'):
    """faro redondo cromado con su cristal encendido; c = centro del cristal"""
    torno_eje(v,parte,[(r*.10,-r*1.25),(r*.70,-r*.95),(r*1.02,-r*.25),(r*1.08,0),(r*.94,r*.02)],c,eje,lados,cromo,.92); P=[(r*.94,0),(r*.55,r*.16),(.001,r*.22)]; torno_eje(v,'luz_faro',P,c,eje,lados,luz,.5)
def luna(v,P,n,parte='cristal_claro'):
    """cristal plano de cuatro esquinas"""
    v.malla(parte,P,[n]*4,v._orienta(P,[n]*4,[[0,1,2],[0,2,3]]),(.5,.6,.62),.4)
