"""Persona sentada o de pie a partir de sus articulaciones: devuelve los campos de cada prenda. Lados: 0 = +x, 1 = −x"""
from gente import *
class Persona:
    """j: pel, pec, cue (puntos del tronco) · mira (dirección del pecho) · ho, co, mu, ca, ro, to (pares) · pie (pares de direcciones) · bar (pares (punto, eje, dorso, pulgar)) o man (pares (dir, palma))"""
    def __init__(s,j,cara,cab,mira_c=(0,0,1),arr_c=(0,1,0),ancho=1.,gordo=0.,pecho=0.): s.j=j; s.cara=cara; s.BC=base(cab,mira_c,arr_c); s.cab=cab; s.a=ancho; s.g=gordo; up=V(*j['cue'])-V(*j['pel']); s.bp=base(j['pec'],j.get('mira',(0,0,1)),up); s.bq=base(j['pel'],j.get('mira_p',j.get('mira',(0,0,1))),V(*j['pec'])-V(*j['pel'])); s.pe=pecho
    def tronco(s,p,gr=.012):
        q=loc(p,s.bp); r=loc(p,s.bq); a=s.a; g=s.g; d=elip(q,(0,.02,-.005),(.160*a+gr,.150+gr,.108+gr+.02*g)); D_=float(np.linalg.norm(V(*s.j['pec'])-V(*s.j['pel']))); d=u(d,elip(r,(0,D_*.46,.006+.03*g),(.150*a+gr+.03*g,.17+gr,.104+gr+.055*g)),.06)
        for k in range(2):
            h=s.j['ho'][k]; d=u(d,elip(p,h,(.064+gr,.062+gr,.064+gr)),.05)
        h0,h1=V(*s.j['ho'][0]),V(*s.j['ho'][1]); m=(h0+h1)/2+(V(*s.j['cue'])-(h0+h1)/2)*F(.35); d=u(d,caps(p,tuple(h0*.7+m*.3),tuple(h1*.7+m*.3),.050+gr),.05); d=u(d,caps(p,tuple(m),s.j['cue'],.058+gr*.6,.052+gr*.5),.04)
        if s.pe>0: e=esp(q); d=u(d,elip(e,(.076,-.012,.085),(.066+gr,.064+gr,.060+gr)),.03)
        return d
    def cadera(s,p,gr=.012): r=loc(p,s.bq); d=elip(r,(0,.0,-.012),(.160*s.a+gr,.105+gr,.112+gr)); return d
    def manga(s,p,k,hasta=2.,gr=.012,r=(.052,.041,.034,.025)):
        """0..1 brazo, 1..2 antebrazo"""
        A,B,C_=s.j['ho'][k],s.j['co'][k],s.j['mu'][k]; f=min(1.,hasta); M_=tuple(V(*A)+(V(*B)-V(*A))*F(f)); d=caps(p,A,M_,r[0]+gr,r[0]+(r[1]-r[0])*f+gr)
        if hasta>1: f=hasta-1; M_=tuple(V(*B)+(V(*C_)-V(*B))*F(f)); d=u(d,caps(p,B,M_,r[1]+gr*.9,r[2]+(r[3]-r[2])*f+gr*.8),.022)
        return d
    def mano(s,p,k,e=1.):
        if 'bar' in s.j and s.j['bar'][k]: c,ej,do,pu=s.j['bar'][k][:4]; return agarre(p,c,ej,do,s.j.get('rb',.014),e,pu)
        di,pa=s.j['man'][k][:2]; return abierta(p,s.j['mu'][k],di,pa,e,1 if k==0 else -1,*(s.j['man'][k][2:] if len(s.j['man'][k])>2 else (.5,.12)))
    def pernera(s,p,k,hasta=2.,gr=.012,r=(.082,.058,.052,.036)):
        A,B,C_=s.j['ca'][k],s.j['ro'][k],s.j['to'][k]; f=min(1.,hasta); M_=tuple(V(*A)+(V(*B)-V(*A))*F(f)); d=caps(p,A,M_,r[0]+gr,r[0]+(r[1]-r[0])*f+gr)
        if hasta>1: f=hasta-1; B_,C2=V(*B),V(*C_); M_=tuple(B_+(C2-B_)*F(f)); d=u(d,caps(p,B,M_,r[1]+gr*.8,r[2]+(r[3]-r[2])*f+gr),.03)
        return d
    def zap(s,p,k,e=1.): return zapato(p,s.j['to'][k],s.j['pie'][k],s.j.get('pie_a',((0,1,0),(0,1,0)))[k],e)
    def piel(s,p,n): c,g=lleno(p,s.cara.piel*V(.97,.95,.94),.17); a=fbm(p,16,2); return c*(.87+.24*a)[...,None],g
    def pon_cabeza(s,v,parte,caras=3400,peso=2.,h=.0046,mas=None,centro=True,lo=(-.13,-.185,-.14),hi=(.13,.16,.17)):
        """mas = [(campo(q,fino), pintura(q,n))] en ejes de la cabeza (gorra, gafas…). centro: la malla queda con el cero en la cabeza"""
        T=s.BC; o=V(*s.cab) if centro else V(0,0,0); K=Ropa(); K.pon(lambda q,f:np.minimum(*s.cara.carne(q,f)),s.cara.pinta).pon(s.cara.pelos,s.cara.pinta_pelo)
        for a,b in mas or []: K.pon(a,b)
        L=lambda p:loc(p+o,T); c=V(*s.cab)-o; v.pon(parte,lambda p:K.campo(False)(L(p)),tuple(c+V(*lo)),tuple(c+V(*hi)),h,caras,lambda p,n:K.pinta(L(p),n@T[1].T),lambda p:K.campo()(L(p)),peso,ao=.03)
def gorra(q,fino=True):
    """gorra de paño, en ejes de la cabeza"""
    t=gira(q,'x',.10,(0,.08,0)); d=elip(t,(0,.088,-.002),(.102,.052,.122)); d=u(d,elip(t,(0,.068,.040),(.090,.030,.082)),.02); d=np.maximum(d,.052-t[...,1]); x,y,z=t[...,0],t[...,1],t[...,2]; vi=ext(np.sqrt((x/1.12)**2+((z-.075)*1.0)**2)-.072,y-.058+.30*np.maximum(z-.09,0)+x*x*2.2,.0045,.003); vi=np.maximum(vi,.070-z); d=u(d,vi,.006)
    if fino: a=np.arctan2(x,z); d=surco(d,ang(a,8)*np.sqrt(x*x+z*z)*(y>.085)+9*(y<=.085),.003,.0016)-.003*(fbm(q,26,3,2)-.5); d=u(d,bola(t,(0,.139,-.002),.008),.004)
    return d
def pinta_gorra(col,q,n): c,g=tela(q,n,col,4); r=ruido(q,240,2); a=(np.abs(np.sin(q[...,0]*170))<.16)|(np.abs(np.sin(q[...,2]*170))<.16); c=c*(.8+.35*r)[...,None]; return mezcla(c,g,a*.25,col*.45)
def cuello_camisa(q,fino,r0=.062,alto=.022,abre=.35):
    """cuello de camisa o de polo en ejes: origen en la base del cuello, z delante"""
    x,y,z=q[...,0],q[...,1],q[...,2]; r=np.sqrt(x*x+(z*1.05)**2); d=np.maximum(np.abs(r-r0-abre*np.clip(alto-y,0,.05))-.0042,np.abs(y-.004)-alto-.018*ss(.02,.06,z)*ss(.05,.02,np.abs(x))); return res(d,np.maximum(np.abs(x)-.010-.6*np.clip(alto-y,0,.06),-z),.004)
def casco_obra(q,fino=True):
    d=elip(q,(0,.058,-.004),(.100,.092,.118)); d=np.maximum(d,.052-q[...,1]); x,z=q[...,0],q[...,2]; al=np.maximum(np.sqrt((x/.98)**2+((z-.012)/1.24)**2)-.108-.012*ss(.02,.12,z),np.abs(q[...,1]-.054+.25*np.maximum(z-.10,0))-.0045); d=u(d,al,.006)
    if fino: d=d-.004*ss(.012,.006,np.abs(x))*(q[...,1]>.08)-.003*ss(.008,.004,np.abs(np.abs(x)-.034))*(q[...,1]>.08)
    return d
def obrero(v,parte,cab_parte,J,cab,col=(196,150,122),mira=(0,0,1),chal=C(236,96,22),pan=C(48,58,82),centro=None,peso=.8,cara=None,sombrero=casco_obra,pinta_som=None,caras=6000):
    """obrero de vía: camisa, chaleco reflectante, pantalón de faena y casco"""
    ca=cara or Cara(.6,col,(70,58,50),barba=.45); h=Persona(J,ca,cab,mira,(0,1,.03),1.05,.35); A=Ropa()
    def cam(p,f):
        d=h.tronco(p,.012)
        for k in(0,1): d=u(d,h.manga(p,k,1.55,.016),.03)
        return d-(caida(p,.006,24,3)+sum(arrugas(p,J['ho'][k],J['co'][k],(.2,.95),.005,.07,100,k) for k in(0,1)) if f else 0)
    def cha(p,f):
        d=h.tronco(p,.026); q=loc(p,h.bp); br=np.minimum(*[caps(p,tuple(V(*J['ho'][k])*F(1.02)-V(*J['cue'])*F(.02)),J['co'][k],.082,.075) for k in(0,1)]); d=np.maximum(np.maximum(d,-(br-.0)),np.abs(q[...,0])-.178); d=np.maximum(d,-(d+.03)*0+(np.where(q[...,2]>0,.03-np.abs(q[...,0])-.35*np.minimum(.04-q[...,1],0)*0,-1.))*0-1.) if False else d; co=np.where(q[...,2]>0,.010+.55*np.maximum(q[...,1]-.02,0)-np.abs(q[...,0]),-1.); d=np.maximum(d,co); return d-(caida(p,.006,20,7) if f else 0)
    def pcha(p,n): q=loc(p,h.bp); c,g=tela(p,n,chal,4); y=q[...,1]; r=(np.abs(y+.10)<.026)|((np.abs(np.abs(q[...,0])-.095)<.024)&(y>-.10)); am=(np.abs(y+.10)<.042)|((np.abs(np.abs(q[...,0])-.095)<.038)&(y>-.10)); c,g=mezcla(c,g,am,C(226,232,60)); return mezcla(c,g,r,C(206,210,212),.42)
    def pan_(p,f):
        d=h.cadera(p,.016)
        for k in(0,1): d=u(d,h.pernera(p,k,1.92,.020),.035)
        return d-(caida(p,.007,22,5)+sum(arrugas(p,J['ca'][k],J['ro'][k],(.1,.95),.006,.09,80,k) for k in(0,1)) if f else 0)
    def bot(p,f): return np.minimum.reduce([np.minimum(*zapato(p,J['to'][k],J['pie'][k],e=1.12,cana=.05)) for k in(0,1)])
    def pie_(p,f):
        d=9.
        for k in(0,1): d=np.minimum(d,u(h.mano(p,k),caps(p,tuple(V(*J['co'][k])*F(.5)+V(*J['mu'][k])*F(.5)),J['mu'][k],.034,.027),.014))
        return d
    [A.pon(f,q) for f,q in((cam,lambda p,n:tela(p,n,C(92,112,134),5)),(cha,pcha),(pan_,lambda p,n:tela(p,n,pan,6)),(bot,lambda p,n:cuero(p,n,(76,54,36),3)),(pie_,h.piel))]
    P=np.array([c for k in('ho','co','mu','ca','ro','to') for c in J[k]]+[J['pel'],J['pec'],J['cue']]); v.pon(parte,A.campo(False),tuple(P.min(0)-.17),tuple(P.max(0)+V(.17,.12,.20)),.0105,caras,A.pinta,A.campo(),peso,ao=.07)
    h.pon_cabeza(v,cab_parte,3000,peso*1.9,mas=[(sombrero,pinta_som or (lambda q,n:lleno(q,C(238,236,226),.42)))],centro=cab_parte!=parte); return h
def _codo(a,b,l1,l2,hacia):
    """punto intermedio de una cadena de dos huesos a→b que se dobla hacia `hacia`"""
    a,b=np.array(a,float),np.array(b,float); d=b-a; L=np.linalg.norm(d); e=d/L; L_=min(L,(l1+l2)*.995); t=(l1*l1-l2*l2+L_*L_)/(2*L_); h=math.sqrt(max(l1*l1-t*t,0)); w=np.array(hacia,float); w-=e*(w@e); w/=np.linalg.norm(w); return tuple(a+e*t*(L/L_)+w*h)
def sentado(x,y,z,manos,pies,barra=None,man=None,echado=.0,hombro=.178,abre=.10,codo=(.6,-1,-.25),rod=(0,1,.2),pie=(0,-.15,1),brazo=.265,ante=.265,muslo=.43,pierna=.42):
    """articulaciones de alguien sentado: (x,y,z) = cadera; manos = [(muñeca +x), (−x)], pies = [tobillo +x, −x]; echado = cuánto se recuesta (rad). → J, sitio de la cabeza"""
    s,c=math.sin(echado),math.cos(echado); q=lambda dx,h,dz=0:(x+dx,y+h*c-dz*s*0,z-h*s+dz); J=dict(pel=(x,y,z),pec=q(0,.262,-.012),cue=q(0,.438,.004),mira=(0,s*.9-.02,c)); J['ho']=[q(hombro,.388,-.010),q(-hombro,.388,-.010)]; J['mu']=list(manos); J['co']=[_codo(J['ho'][k],manos[k],brazo,ante,(codo[0]*(1-2*k),codo[1],codo[2])) for k in(0,1)]; J['ca']=[(x+.088,y-.012,z+.05),(x-.088,y-.012,z+.05)]; J['to']=list(pies); J['ro']=[_codo(J['ca'][k],pies[k],muslo,pierna,(abre*(1-2*k)*6,rod[1],rod[2])) for k in(0,1)]; J['pie']=[pie,pie]
    if barra: J['bar']=barra
    J['man']=man or [((-.05,0,1),(0,-1,0),.8,.06),((.05,0,1),(0,-1,0),.8,.06)]; return J,q(0,.588,.034)
def manos_volante(c,e,R=.18,rb=.014,sube=.25):
    """manos cogidas a un volante de centro c, eje e (hacia el conductor +) y radio R → (muñecas, barras)"""
    e=np.array(e,float);e/=np.linalg.norm(e); e=e if e[2]<0 else -e; x=np.array([1.,0,0]); u_=np.cross(x,e); u_/=np.linalg.norm(u_); u_=u_ if u_[1]>0 else -u_; M=[];B=[]
    for k,s in((0,1),(1,-1)):
        r=np.array([s*math.cos(sube),0,0])+u_*math.sin(sube); t=(-s*x*math.sin(sube)+u_*math.cos(sube)); p=np.array(c,float)+r*R; ej=-t if s>0 else t; kk=np.cross(ej,r); m=p+r*(rb+.016)-kk*.070; M.append(tuple(m)); B.append((tuple(p),tuple(ej),tuple(r),-1 if s>0 else 1))
    return M,B
def manos_manillar(c,rb=.016,dorso=(0,1,.35),x=.27):
    """manos en los puños de un manillar: c = centro (x se suma a cada lado)"""
    M=[];B=[]
    d=np.array(dorso,float); d/=np.linalg.norm(d); kk=np.cross([1.,0,0],d)
    for s in(1,-1): p=np.array(c,float)+[s*x,0,0]; M.append(tuple(p+d*(rb+.016)-kk*.070)); B.append((tuple(p),(1,0,0),tuple(d),-s))
    return M,B
def civil(v,parte,cab_parte,J,cab,cara,cam,pan,zap=(56,40,30),mira=(0,0,1),mas=None,manga=1.72,chaq=None,delantal=None,cuello=C(226,222,212),caras=5200,caras_c=3000,peso=.8,gordo=.3,ancho=1.02,pecho=0.,h=.0105,centro=True,dibujo=None,guantes=None,bota=.0,cab_h=.0046,hi=(.13,.16,.17),pernera=1.92,piernas=True):
    """persona vestida de calle: cam (color de camisa o jersey), chaq (cazadora abierta), delantal, guantes; dibujo(q,n,c,g) pinta sobre el pecho"""
    P_=Persona(J,cara,cab,mira,(0,1,.02),ancho,gordo,pecho); A=Ropa()
    def camisa(p,f):
        d=u(P_.tronco(p,.013),P_.cadera(p,.010),.04)
        if manga<=0:          # de tirantes: sisas y escote
            q=loc(p,P_.bp); x=np.abs(q[...,0]); y=q[...,1]; return np.maximum(d,np.maximum(np.maximum(x-.088-.085*ss(.09,-.05,y),(.030-x)*1.2*(y>.03)+(-1.)*(y<=.03)) if False else x-.090-.10*ss(.09,-.06,y),(y-.085+.9*np.maximum(x-.035,0)*-1.)*(x<.062)-1.*(x>=.062)))-(caida(p,.006,24,3) if f else 0)
        for k in(0,1): d=u(d,P_.manga(p,k,manga,.015),.03)
        return d-(caida(p,.006,24,3)+sum(arrugas(p,J['ho'][k],J['co'][k],(.2,.95),.006,.07,100,k)+arrugas(p,J['co'][k],J['mu'][k],(.1,.8),.004,.05,110,k+2) for k in(0,1)) if f else 0)
    def p_cam(p,n):
        q=loc(p,P_.bp); c,g=tela(p,n,cam,5)
        return dibujo(q,n@P_.bp[1].T,c,g) if dibujo else (c,g)
    A.pon(camisa,p_cam)
    if chaq is not None:
        def chaqueta(p,f):
            q=loc(p,P_.bp); d=u(P_.tronco(p,.027),P_.cadera(p,.020),.04)
            for k in(0,1): d=u(d,P_.manga(p,k,1.80,.024),.03)
            ab=np.where(q[...,2]>.0,.012+.30*np.maximum(q[...,1]+.02,0)-np.abs(q[...,0]),-1.); d=np.maximum(d,ab)
            return d-(caida(p,.007,20,7)+sum(arrugas(p,J['ho'][k],J['co'][k],(.15,.95),.007,.08,85,k) for k in(0,1)) if f else 0)
        A.pon(chaqueta,lambda p,n:tela(p,n,chaq,8))
    def pant(p,f):
        d=P_.cadera(p,.016)
        for k in(0,1) if piernas else(): d=u(d,P_.pernera(p,k,pernera,.020),.035)
        return d-(caida(p,.007,22,5)+sum(arrugas(p,J['ca'][k],J['ro'][k],(.1,.95),.006,.09,80,k) for k in(0,1)) if f else 0)
    A.pon(pant,lambda p,n:tela(p,n,pan,6))
    if delantal is not None:
        def del_(p,f): q=loc(p,P_.bp); d=u(P_.tronco(p,.024),P_.cadera(p,.030),.04); d=np.maximum(np.maximum(d,.02-q[...,2]),np.maximum(np.abs(q[...,0])-.105-.12*ss(.06,-.08,q[...,1]),q[...,1]-.115)); return d-(caida(p,.005,16,9) if f else 0)
        A.pon(del_,lambda p,n:tela(p,n,delantal,9))
    if piernas: A.pon(lambda p,f:np.minimum.reduce([np.minimum(*zapato(p,J['to'][k],J['pie'][k],e=1.08,cana=bota)) for k in(0,1)]),lambda p,n:cuero(p,n,zap,3))
    if cuello is not None: B_=base(J['cue'],V(*J['mira']),V(*J['cue'])-V(*J['pec'])); A.pon(lambda p,f:cuello_camisa(loc(p,B_)+V(0,.004,0),f),lambda p,n:tela(p,n,cuello,4))
    def manos(p,f):
        d=9.
        for k in(0,1): d=np.minimum(d,u(P_.mano(p,k),caps(p,tuple(V(*J['co'][k])*F(.45)+V(*J['mu'][k])*F(.55)),J['mu'][k],.034,.027),.014) if manga>=1.4 else u(P_.mano(p,k),P_.manga(p,k,2.,.0),.014))
        if manga<=0: d=u(np.minimum(d,9.),P_.tronco(p,.003),.03)
        return d
    A.pon(manos,P_.piel if guantes is None else (lambda p,n:cuero(p,n,guantes,5)))
    P=np.array([c for k in(('ho','co','mu','ca','ro','to') if piernas else('ho','co','mu','ca')) for c in J[k]]+[J['pel'],J['pec'],J['cue']]); v.pon(parte,A.campo(False),tuple(P.min(0)-.17),tuple(P.max(0)+V(.17,.12,.20)),h,caras,A.pinta,A.campo(),peso,ao=.07)
    P_.pon_cabeza(v,cab_parte,caras_c,peso*1.9,cab_h,mas=mas,centro=centro,hi=hi); return P_
def de_pie(x,y,z,muñecas,rumbo=0.,man=None,barra=None,alza=0.,codo=(.7,-1,-.4),abre=.09):
    """de pie en (x,y,z) mirando hacia `rumbo` (rad, 0 = +z): muñecas en ejes del cuerpo, desde el suelo. → J, cabeza, mirada"""
    s,c=math.sin(rumbo),math.cos(rumbo); R=np.array([[c,0,s],[0,1,0],[-s,0,c]]); P=lambda q:tuple(R@np.array(q,float)+[x,y,z]); D=lambda q:tuple(R@np.array(q,float)); M=[np.array(m,float) for m in muñecas]
    ho=[(.178,1.385,-.012),(-.178,1.385,-.012)]; co=[_codo(ho[k],M[k],.27,.265,(codo[0]*(1-2*k),codo[1],codo[2])) for k in(0,1)]; J=dict(pel=P((0,.985,0)),pec=P((0,1.255,-.012)),cue=P((0,1.430,.0)),mira=D((0,0,1)),ho=[P(q) for q in ho],co=[P(q) for q in co],mu=[P(m) for m in M],ca=[P((.088,.95,0)),P((-.088,.95,0))],ro=[P((abre,.52,.02)),P((-abre,.52,.02))],to=[P((abre,.085,-.03)),P((-abre,.085,-.03))],pie=[D((.15,0,1)),D((-.15,0,1))])
    J['man']=[(D(a[0]),D(a[1]),*a[2:]) for a in (man or [((0,-.2,1),(0,-1,0),.6,.08)]*2)]
    if barra: J['bar']=[None if b is None else (P(b[0]),D(b[1]),D(b[2]),b[3]) for b in barra]
    return J,P((0,1.585,.030)),D((0,0,1))
def torno_malla(v,parte,perfil,c,lados,col,br=.45,eje=1,giro=0.,col2=None,y2=None):
    """objeto de revolución ligero: perfil = [(radio, alto)…]; col2 desde la fracción y2"""
    P=[];N=[];T=[];K=[]; m=len(perfil)
    for i,(r,h) in enumerate(perfil):
        a0=perfil[max(i-1,0)];a1=perfil[min(i+1,m-1)]; dr,dh=a1[0]-a0[0],a1[1]-a0[1]; l=math.hypot(dr,dh) or 1.
        for j in range(lados): t=math.tau*j/lados+giro; P.append((r*math.sin(t),h,r*math.cos(t))); N.append((dh/l*math.sin(t),-dr/l,dh/l*math.cos(t))); K.append(col2 if col2 is not None and y2[0]<=h<=y2[1] else col)
    for i in range(m-1):
        for j in range(lados): a=i*lados+j;b=i*lados+(j+1)%lados; T+=[[a,b,a+lados],[b,b+lados,a+lados]]
    P=np.array(P,float);N=np.array(N,float);T=np.array(T); k=np.linalg.norm(np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]]),axis=1)>1e-9; P=P+np.array(c); v.malla(parte,P,N,v._orienta(P,N,T[k]),np.array(K,float),br)
