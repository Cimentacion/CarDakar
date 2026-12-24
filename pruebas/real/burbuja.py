#!/usr/bin/env python3
"""La Burbuja (diseño propio): tres ruedas, un huevo de chapa mandarina y crema con una cúpula de cristal, y una piloto con casco dentro"""
from persona import *
from choque import volante,bola_malla
MAN=C(232,84,18); CRE=C(240,226,196); CROM=(214,215,217)
CY=.66
def huevo(p,e=0.):
    y=p[...,1]-CY; z=p[...,2]+.02; r=np.where(z>0,.86,.80); a=np.where(y>0,.40,.44); x=p[...,0]; q=np.sqrt((x/(.60+e))**2+(z/(r+e))**2); k=(np.abs(q)**2.3+np.abs(y/(a+e))**2.5)**(1/2.4); return (k-1)*.44
def borde(p): return p[...,1]-(.93+.045*ss(.3,-.6,p[...,2])-.05*ss(.2,.8,p[...,2]))
def arco_t(p): x=np.abs(p[...,0]); return np.sqrt((p[...,2]+.50)**2+(p[...,1]-.27)**2)-.315
def arco_d(p): return np.sqrt((p[...,2]-.66)**2+(p[...,1]-.27)**2)-.325
FA=[((.200,.735,.80),(.24,.10,1),.088),((.395,.565,.715),(.50,-.04,1),.062)]
def carro(p,f=True):
    e=esp(p); x=e[...,0];y=p[...,1];z=p[...,2]; d=y_(huevo(p),borde(p),.02); 
    # aletas de las ruedas de atrás, pegadas al huevo, y cola con la tapa del motor
    al=elip(e,(.535,.40,-.50),(.125,.27,.42)); d=u(d,y_(al,.20-y,.03),.07); d=u(d,elip(p,(0,.62,-.72),(.34,.26,.26)),.10)
    al2=y_(elip(p,(0,.42,.76),(.165,.235,.40)),.27-y,.04); d=u(d,al2,.07)
    d=res(d,np.maximum(arco_t(p),.40-x),.012); d=res(d,np.maximum(arco_d(p),x-.105),.012)
    de=np.maximum(np.maximum(huevo(p)+.035,.44-y),-9); d=res(d,de,.012); d=u(d,np.maximum(np.abs(huevo(p)+.012)-.022,np.abs(borde(p))-.014),.008)
    for c,di,r in FA: w=V(*di)/np.linalg.norm(di); d=u(d,y_(caps(e,c,tuple(V(*c)-V(*di)*F(.16)),r+.016),(e-V(*c))@w-.004,.006),.03); d=res(d,bola(e,tuple(V(*c)+w*F(.012)),r),.003)
    if f:
        d=np.where(x>.2,bulto(d,y-lin(z),.014,.008),d); d=np.where(z<-.6,surco(d,caja2(p[...,0],y-.64,.24,.17,.06),.006,.010),d)
        d=np.where((z<-.6)&(np.abs(p[...,0])<.20)&(np.abs(y-.64)<.13),d+.010*ss(.3,.8,np.abs(np.sin(y*math.pi/.044))),d); d=np.where(x>.3,surco(d,np.where(y<.90,caja2(z-.05,y-.69,.27,.30,.10),9.),.006,.010),d)
    return d
def lin(z): return .60+.10*np.cos((z+.05)*2.1)
def pinta(p,n):
    e=esp(p); x=e[...,0];y=p[...,1];z=p[...,2]; c,g=chapa(p,n,MAN,.20,.05,.47,3,.2,.5); r=chapa(p,n,CRE,.25,.05,.46,4,.2,.6); l=lin(z); k=ss(-.004,.004,l-y)*(1-ss(.0,.006,.44-y)*(z<-.2)*0); k=k[...,None]; c=c*(1-k)+r[0]*k; g=g*(1-k[...,0])+r[1]*k[...,0]
    c,g=mezcla(c,g,ss(.013,.008,np.abs(y-l))*(x>.2),C(*CROM),.96); c,g=mezcla(c,g,(np.abs(borde(p))<.02)*1.,C(50,42,38),.2)
    ho=elip(e,(.535,.40,-.50),(.125,.27,.42))<.03; c2=chapa(p,n,MAN,.3,.08,.46,6,.15,.5); k=(ho&(y<l+.2))[...,None]; c=np.where(k,c2[0],c); g=np.where(k[...,0],c2[1],g)
    al=(elip(p,(0,.42,.76),(.165,.235,.40))<.03)&(y<.68); c=np.where(al[...,None],c2[0],c); g=np.where(al,c2[1],g)
    for co,di,r in FA: q=e-V(*co); h=q@(V(*di)/np.linalg.norm(di)); w=lon(q-h[...,None]*(V(*di)/np.linalg.norm(di))); c,g=mezcla(c,g,(w<r+.004)&(h>-.045),C(60,58,56),.3)
    c,g=mezcla(c,g,(z<-.6)*ss(.007,.003,np.abs(caja2(p[...,0],y-.64,.24,.17,.06))),C(40,20,14),.1); c,g=mezcla(c,g,(z<-.6)&(np.abs(p[...,0])<.20)&(np.abs(y-.64)<.13)&(np.abs(np.sin(y*math.pi/.044))>.7),C(30,20,18),.1)
    pu=(x>.3)*(y<.90)*ss(.006,.003,np.abs(caja2(z-.05,y-.69,.27,.30,.10))); c,g=mezcla(c,g,pu,C(50,34,26),.1); rx=np.where(p[...,0]>0,-z,z); sg=np.where(p[...,0]>0,-1,1)
    c,g=mezcla(c,g,(x>.4)*rotulo(rx,y,'22',.15,sg*.05,.80),CRE,.46); de=(huevo(p)<-.03)|((arco_t(p)<.01)&(x>.38)&(y<.62)&(huevo(p)<.05)&(n[...,1]<.0)); return mezcla(c,g,de,C(46,38,34),.12)
def ojos(p):
    e=esp(p); return np.minimum.reduce([faro(e,c,d,r,.05)[2] for c,d,r in FA])
def p_ojos(p,n): e=esp(p); a=[faro(e,c,d,r,.05)[2] for c,d,r in FA]; l=[pinta_faro(e,c,d,r) for c,d,r in FA]; k=(a[0]<a[1]); return np.where(k[...,None],l[0][0],l[1][0]),np.where(k,l[0][1],l[1][1])
def cromos(p):
    """parachoques, escudo de la nariz, manillas y pilotos"""
    e=esp(p); d=9.
    P=[(0,.40,1.02),(.185,.40,.978),(.36,.40,.88),(.56,.40,.66)]; pa=None
    for a,b in zip(P[:-1],P[1:]): q=caps(e*V(1,.55,1),(a[0],a[1]*.55,a[2]),(b[0],b[1]*.55,b[2]),.022); pa=q if pa is None else np.minimum(pa,q)
    d=np.minimum(d,res(pa,e[...,0]-.185,.01)); d=np.minimum(d,np.where(np.abs(e[...,0]-.185)<.05,bola(e*V(1,.55,1),(.185,.40*.55,.978),.030),9.)); Q=[(0,.40,-1.02),(.22,.40,-.97),(.44,.40,-.93)]
    for a,b in zip(Q[:-1],Q[1:]): d=np.minimum(d,caps(e*V(1,.55,1),(a[0],a[1]*.55,a[2]),(b[0],b[1]*.55,b[2]),.022))
    for co,di,r in FA: d=np.minimum(d,toro(e,tuple(V(*co)+V(*di)*F(.012)),tuple(V(*di)/np.linalg.norm(di)),r+.004,.013))
    d=np.minimum(d,cadena(p,[(0,.66,.955,.012),(0,.80,.905,.026),(0,.90,.80,.010)],.01)); d=np.minimum(d,caps(e,(.612,.80,-.15),(.612,.80,-.06),.011)); d=np.minimum(d,cil(e,(.50,.50,-.93),(.50,.50,-.885),.038,.01)); return np.minimum(d,cil(p,(0,.55,-1.00),(0,.55,-.94),.022,.01))
def x_(e): return .0-e[...,0]+.26
def p_cromos(p,n): c,g=metal(p,n,CROM,.97,2,.12); x=np.abs(p[...,0]); return mezcla(c,g,(p[...,2]<-.90)&(x>.455)&(p[...,1]>.46),C(200,20,14),.47)
def casco(q,fino=True):
    """casco integral de los setenta, abierto por delante"""
    x,y,z=q[...,0],q[...,1],q[...,2]; e=elip(q,(0,.026,-.010),(.118,.140,.137)); e=u(e,elip(q,(0,-.052,.040),(.086,.072,.096)),.03); d=np.maximum(e,-(e+.018)); d=np.maximum(d,-.116-y); v=np.maximum(caja2(x,y-.010,.092,.052,.035),-z); d=res(d,v,.008); d=u(d,np.maximum(np.abs(np.maximum(caja2(x,y-.010,.092,.052,.035),-z-.0))-.006,np.abs(e+.004)-.010),.004); return d
def p_casco(q,n):
    x,y,z=q[...,0],q[...,1],q[...,2]; c,g=lleno(q,CRE,.47); c,g=mezcla(c,g,np.abs(x)<.026,MAN); c,g=mezcla(c,g,(np.abs(np.abs(x)-.036)<.004),C(40,60,110)); v=np.maximum(caja2(x,y-.010,.092,.052,.035),-z); c,g=mezcla(c,g,(v<.012)&(z>0),C(28,28,30),.3); e=elip(q,(0,.026,-.010),(.118,.140,.137)); return mezcla(c,g,e<-.010,C(60,54,50),.1)
def dentro(p):
    d=caja(p,(0,.60,-.20),(.30,.10,.24),.05); d=u(d,caja(gira(p,'x',-.18,(0,.66,-.42)),(0,.84,-.44),(.26,.24,.05),.045),.03); d=np.minimum(d,caja(p,(0,.90,.42),(.30,.055,.12),.04)); return d
def p_dentro(p,n):
    c,g=cuero(p,n,(226,214,188),3); c=np.where((np.abs(rep(p[...,0],.10))<.005)[...,None]&(p[...,2]<.1)[...,None],c*.55,c); t=(p[...,2]>.25); c,g=mezcla(c,g,t,C(60,50,44),.35); 
    for x in(-.13,0,.13): q=np.hypot(p[...,0]-x,p[...,1]-.905); c,g=mezcla(c,g,t&(p[...,2]<.32)&(q<.042),C(240,236,224),.4); c,g=mezcla(c,g,t&(p[...,2]<.32)&(np.abs(q-.040)<.004),C(200,200,204),.9); c,g=mezcla(c,g,t&(p[...,2]<.32)&(np.abs((p[...,0]-x)*.8-(p[...,1]-.905)*.6)<.003)&(q<.03),C(190,30,20),.3)
    return c,g
if __name__=='__main__':
    E=1.52; v=Vehiculo('burbuja',E,1280); f0=lambda f:(lambda p:f(p,False)); T=lambda pts,r,c=(.72,.72,.74),g=.92,l=6:v.tubo('caja',pts,r,c,g,l)
    v.pon('caja',f0(carro),(-.72,.16,-1.04),(.72,1.02,1.20),.0115,6200,pinta,carro,1.2,dentro=lambda p:huevo(p)<-.030,ao=.09)
    v.pon('caja',ojos,(-.52,.46,.60),(.52,.86,.92),.0075,700,p_ojos,None,1.1,ao=.03)
    v.pon('caja',cromos,(-.68,.32,-1.08),(.68,.94,1.08),.0085,1700,p_cromos,None,.9,ao=.03)
    v.pon('caja',dentro,(-.36,.48,-.56),(.36,1.12,.58),.011,900,p_dentro,None,.7)
    T([(-.56,.27,-.50),(.56,.27,-.50)],.028,(.2,.2,.2),.4); T([(.20,.24,-.78),(.24,.22,-1.10)],.028,(.70,.70,.72),.9,8); T([(0,.34,.60),(0,.72,.50),(0,.985,.33)],.016,(.2,.2,.2),.5)
    # manillar de scooter con sus puños y el espejo
    T([(-.29,1.045,.215),(-.20,1.055,.255),(0,1.03,.30),(.20,1.055,.255),(.29,1.045,.215)],.012,l=7)
    for s in(1,-1): T([(s*.21,1.053,.250),(s*.315,1.043,.200)],.018,(.06,.06,.06),.3,7)
    # la cúpula: tres cuartos de esfera de cristal con sus reflejos y el aro
    c0=np.array([0,1.09,-.06]); R=np.array([.585,.70,.74]); M_,N_=9,22; P=[];Nn=[];t=[]
    for i in range(M_+1):
        w=math.radians(103)*i/M_
        for j in range(N_): b=math.tau*j/N_; q=np.array([math.sin(w)*math.sin(b),math.cos(w),math.sin(w)*math.cos(b)]); P.append(c0+q*R); Nn.append(q/R/np.linalg.norm(q/R))
    for i in range(M_):
        for j in range(N_): a=i*N_+j;b=i*N_+(j+1)%N_; t+=[[a,a+N_,b],[b,a+N_,b+N_]]
    P=np.array(P)
    for k in range(M_*N_,len(P)):          # la última fila se apoya en el borde del huevo
        for _ in range(30): q=P[k:k+1].astype(F); P[k,1]-=float(borde(q)[0])*.8; P[k,[0,2]]-=(P[k,[0,2]]-c0[[0,2]])/np.linalg.norm(P[k,[0,2]]-c0[[0,2]])*float(huevo(P[k:k+1].astype(F))[0]+.012)*.8
    Nn=np.array(Nn); t=np.array(t); k=np.linalg.norm(np.cross(P[t[:,1]]-P[t[:,0]],P[t[:,2]]-P[t[:,0]]),axis=1)>1e-6; v.malla('cristal_claro',P,Nn,v._orienta(P,Nn,t[k]),(.55,.62,.62),.3)
    an_=P[M_*N_:]; T([tuple(q) for q in an_]+[tuple(an_[0]),tuple(an_[1])],.023,(.84,.84,.85),.97,7)
    # destellos pintados en el cristal: dos lunas blancas
    for a0,a1,w0,wd in((.55,1.5,.72,.040),(.95,1.22,.90,.022)):
        pp=[];nn=[];tt=[]; m=10
        for i in range(m+1):
            b=a0+(a1-a0)*i/m; g_=math.sin(math.pi*i/m)*wd
            for s in(-1,1): w=w0+s*g_; q=np.array([math.sin(w)*math.sin(b),math.cos(w),math.sin(w)*math.cos(b)]); pp.append(c0+q*R*1.004); nn.append(q)
        for i in range(m): tt+=[[2*i,2*i+1,2*i+2],[2*i+1,2*i+3,2*i+2]]
        v.malla('luz_brillo',pp,nn,v._orienta(pp,nn,tt),(1,1,1),.4)
    # la piloto
    MU,BA=manos_manillar((0,1.044,.205),.018,(0,1,.30),.265); J,cab=sentado(0,.755,-.235,MU,[(.13,.50,.34),(-.13,.50,.34)],echado=.05,barra=BA,codo=(1.,-.8,-.2),muslo=.40,pierna=.36,abre=.03)
    J['rb']=.018; ca=Cara(.40,(226,178,146),(120,62,34),mujer=1.,labios=(186,52,48),sonrisa=.8,dientes=.4,corte=.0,cejas=.8)
    civil(v,'piloto','cabeza',J,cab,ca,C(236,232,222),C(66,88,130),(110,60,36),mas=[(casco,p_casco)],manga=1.5,chaq=C(206,158,64),cuello=C(170,120,44),caras=4000,peso=.75,gordo=.05,ancho=.92,pecho=.8,guantes=(96,56,34),hi=(.15,.19,.16))
    pon_rueda(v,'rueda',.27,.125,.150,CRE,2200,1.2,agujeros=9)
    def horq(p): e=esp(p); return np.minimum(cadena(e,[(.085,0,0,.024),(.09,.16,-.05,.026),(.05,.34,-.10,.030),(0,.40,-.11,.04)],.02),cil(p,(-.09,0,0),(.09,0,0),.018))
    v.pon('delante',horq,(-.14,-.05,-.18),(.14,.46,.06),.009,320,lambda p,n:metal(p,n,(90,92,96),.7,3,.4),None,.7)
    o=lambda c:(lambda q:q+np.array(c)*E); v.guarda(lejos=2200,poses={'cabeza':o(cab),'delante':o((0,.27,.66)),'rueda':[o(c) for c in((0,.27,.66),(.55,.27,-.50),(-.55,.27,-.50))]}); print('cabeza',[round(a*E,4) for a in cab])
