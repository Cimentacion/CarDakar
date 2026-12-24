#!/usr/bin/env python3
"""Carrito de la compra con asiento de carreras y motor de kart (diseño propio, «Híper Paco»). Lo lleva uno en chándal con un colador de casco"""
from persona import *
from choque import volante,bola_malla
from piezas import cilindro
LIM=C(206,212,58); CRO=(.70,.71,.73)
Z0,Z1=-.40,.60
def med(z,y):
    """media anchura de la cesta"""
    k=(z-Z0)/(Z1-Z0); a=.300-.055*k; return a-.045*(1-np.clip((y-.30)/.42,0,1))
def yb(z): return .285+.045*(z-Z0)
def yt(z): return .735-.03*(z-Z0)
def asiento(p,f=True):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]
    # respaldo echado hacia atrás, con orejas para los hombros y para la cabeza
    r=gira(p,'x',-.30,(0,.40,-.20)); ry=r[...,1]; rz=r[...,2]+.20; w=it(ry,[.30,.45,.62,.82,.95,1.03,1.14,1.27],[.225,.215,.205,.255,.185,.140,.150,.105]); al=it(ry,[.30,.50,.80,.92,1.05,1.15,1.27],[.13,.11,.12,.05,.05,.06,.03]); cu=al*ss(.10,.24,x)**1.3; s=np.maximum(np.maximum(np.abs(rz+.0-cu)-.022,x-w),np.maximum(ry-1.26,.36-ry)); s=-u(-s,-(lon(np.stack([x*.0,np.maximum(ry-1.17,0),0*x],-1))-.09),.02)
    b=np.maximum(np.maximum(np.abs(y-.375-.10*ss(.10,.24,x)**1.4-.05*ss(-.05,.22,z))-.024,x-.232),np.maximum(z-.20,-.24-z)); d=u(s,b,.05)
    for k in(1,): d=res(d,np.maximum(np.sqrt(((x-.070)/1.3)**2+((ry-1.005)+.35*(x-.07))**2)-.026,np.abs(rz)-.2),.008)
    if f:
        d=np.where((ry>.42)&(ry<.96)&(z<-.10),surco(d,np.minimum(np.abs(x-.125),rep(ry-.05,.115)+9*(x>.125)),.008,.007),d); d=np.where((z>-.12)&(y<.52),surco(d,np.minimum(np.abs(x-.125),rep(z,.10)+9*(x>.125)),.008,.006),d); d=d+.0015*(fbm(p,60,3,2)-.5)
    return d
def p_asiento(p,n):
    x=np.abs(p[...,0]); r=gira(p,'x',-.30,(0,.40,-.20)); ry=r[...,1]; c,g=tela(p,n,LIM,3); a=fbm(p,8,4); c=c*(.72+.45*a)[...,None]; c,g=mezcla(c,g,ss(.56,.74,fbm(p,4,6))*.7,C(120,112,70)); bo=(x>it(ry,[.3,.5,.62,.82,.95,1.03,1.3],[.20,.19,.18,.215,.165,9,9]))&(p[...,1]>.50); c,g=mezcla(c,g,bo,C(34,34,36),.18); c,g=mezcla(c,g,(np.abs(x-.07)<.05)&(np.abs(ry-1.005+.35*(x-.07))<.034),C(30,30,32),.2); return mezcla(c,g,(np.abs(ry-1.13)<.03)*rotulo(p[...,0],ry,'VELOZ',.034,0,1.125)*(p[...,2]>-.6)*(n[...,2]>0),C(30,34,30),.2)
def motor(p,f=True):
    """monocilíndrico de cortacésped venido a más"""
    o=V(.02,0,0); q=p-o; d=caja(q,(0,.42,-.545),(.085,.075,.075),.03); d=np.minimum(d,cilindro(q,(0,.46,-.56),(0,.66,-.62),.045,f,.030,.020)); d=np.minimum(d,cil(q,(0,.655,-.617),(0,.685,-.627),.060,.008)); d=np.minimum(d,cil(q,(0,.68,-.625),(0,.725,-.640),.012)); d=np.minimum(d,cil(q,(.08,.42,-.545),(.115,.42,-.545),.070,.008)); d=np.minimum(d,cil(q,(-.12,.42,-.545),(-.08,.42,-.545),.088,.010))
    if f: a=np.arctan2(q[...,2]+.545,q[...,1]-.42); r=np.hypot(q[...,2]+.545,q[...,1]-.42); d=np.where(q[...,0]<-.10,surco(d,np.where((r>.03)&(r<.075),ang(a,14)*r,9.),.006,.012),d)
    d=np.minimum(d,cadena(q,[(0,.56,-.535,.020),(.0,.575,-.47,.022),(.0,.585,-.43,.030)],.01)); d=np.minimum(d,cil(q,(0,.585,-.440),(0,.590,-.385),.040,.01)); return d
def p_motor(p,n): c,g=metal(p,n,(168,170,172),.74,3,.45); y=p[...,1]; c,g=mezcla(c,g,p[...,0]<-.055,C(196,30,24),.44); c,g=mezcla(c,g,(p[...,2]>-.445),C(210,170,60),.6); c,g=mezcla(c,g,(y>.688),C(236,234,226),.4); return mezcla(c,g,ss(.58,.7,fbm(p,16,8))*.7,C(40,34,30),.2)
def tubo_esc(p): return np.minimum(np.minimum(cadena(p,curva4([(.02,.60,-.665,.019),(.03,.60,-.74,.020),(.12,.50,-.76,.022),(.20,.46,-.72,.024)]),.01),cil(p,(.20,.46,-.74),(.20,.50,-.98),.045,.015)),cil(p,(.20,.50,-.97),(.20,.505,-1.03),.017,.004))
def curva4(P): return P
def deposito(p): return u(caja(p,(-.20,.62,-.52),(.075,.065,.11),.04),cil(p,(-.20,.68,-.50),(-.20,.715,-.50),.028,.006),.006)
def sandia(p): return elip(p,(.0,.455,.455),(.108,.098,.125))
def compra(p,f=True):
    d=sandia(p); d=np.minimum(d,caja(gira(p,'z',.14,(-.17,.40,.34)),(-.165,.47,.30),(.035,.10,.035),.004)); d=np.minimum(d,cadena(p,[(-.175,.42,.50,.030),(-.205,.66,.53,.033),(-.235,.90,.56,.024)],.02)); d=np.minimum(d,cadena(p,[(-.120,.44,.52,.028),(-.135,.64,.55,.032),(-.150,.83,.585,.022)],.02)); e=p.copy()
    d=np.minimum(d,cadena(p,[(.165,.36,.42,.021),(.185,.60,.50,.019),(.195,.72,.54,.024)],.01)); d=np.minimum(d,cadena(p,[(.135,.36,.48,.020),(.150,.58,.545,.018),(.158,.70,.580,.022)],.01)); d=np.minimum(d,cil(p,(.165,.35,.30),(.165,.46,.30),.034,.004)); d=np.minimum(d,cil(p,(.165,.465,.305),(.165,.575,.305),.034,.004)); return d
def p_compra(p,n):
    c,g=lleno(p,C(196,128,62),.12); x,y,z=p[...,0],p[...,1],p[...,2]; a=fbm(p,20,3); c=c*(.75+.5*a)[...,None]; t=(y*.94+(z-.5)*.2); c,g=mezcla(c,g,(ss(.010,.004,np.abs(rep(t+.6*np.abs(x+.18),.085))))*(x<-.05)*.8,C(238,204,140),.1)
    s=sandia(p)<.004; q=p-V(0,.455,.455); w=np.arctan2(q[...,0],q[...,1]); f_=ang(w+.35*(fbm(p,16,6)-.5),10); sc=C(38,98,36)*np.ones_like(p); sc=np.where((np.abs(f_)<.13)[...,None],C(142,182,84),sc); c=np.where(s[...,None],sc*(.8+.4*a)[...,None],c); g=np.where(s,.42,g)
    le=caja(gira(p,'z',.14,(-.17,.40,.34)),(-.165,.47,.30),(.035,.10,.035),.004)<.004; c,g=mezcla(c,g,le,C(240,240,236),.32); c,g=mezcla(c,g,le&(y<.44),C(40,110,190),.32); c,g=mezcla(c,g,le*(np.abs(n[...,2])>.7)*rotulo(x,y,'LECHE',.026,-.158,.50),C(30,60,130),.3)
    pu=(x>.10)&(z>.36); k=ss(.50,.62,y); v_=C(232,236,214)*(1-k)[...,None]+C(52,112,44)*k[...,None]; c=np.where(pu[...,None],v_*(.8+.4*fbm(p*V(6,.5,6),20,2))[...,None],c); g=np.where(pu,.28,g)
    la=(x>.12)&(z<.35); cc=np.where((y>.462)[...,None],C(204,34,30),C(44,120,62)); c=np.where(la[...,None],cc,c); g=np.where(la,.42,g); c,g=mezcla(c,g,la&(np.abs(rep(y-.405,.115))<.022),C(250,236,190),.4); return mezcla(c,g,la&(np.abs(n[...,1])>.7),C(196,196,198),.9)
def colador(q,fino=True):
    """un escurridor de acero, con sus agujeros y sus dos asas"""
    x,y,z=q[...,0],q[...,1],q[...,2]; e=elip(q,(0,.056,-.004),(.112,.108,.130)); d=np.maximum(np.maximum(e,-(e+.006)),.050-y); d=np.minimum(d,np.maximum(np.abs(np.sqrt((x/.112)**2+((z+.004)/.130)**2)-1.03)*.12-.012,np.abs(y-.052)-.0035)); h=q.copy(); h[...,0]=np.abs(x)-.128; a=toro(h,(0,.052,-.004),(0,1,0),.026,.0055); d=np.minimum(d,a)
    if fino: d=np.where(y>.066,d+.0035*ss(.5,.2,agujero(q)),d)
    return d
def agujero(q):
    x,y,z=q[...,0]/.112,(q[...,1]-.056)/.108,(q[...,2]+.004)/.130; t=np.arccos(np.clip(y,-1,1)); k=np.round(t/.17); n_=np.maximum(np.round(k*6),1); a=np.arctan2(x,z); b=(a*n_/math.tau+.5*(k%2)); return np.where(k>0,np.hypot((t-k*.17)/.17,(b-np.round(b))*1.),np.hypot(t/.17,0))*1.0
def p_colador(q,n): c,g=metal(q,n,(198,200,204),.93,3,.05); return mezcla(c,g,(q[...,1]>.066)*ss(.36,.28,agujero(q)),C(12,12,14),.1)
if __name__=='__main__':
    E=1.62; v=Vehiculo('carrito',E,1280); f0=lambda f:(lambda p:f(p,False)); T=lambda pts,r,c=CRO,g=.90,l=6:v.tubo('caja',pts,r,c,g,l); H=lambda pts,r=.0036:v.tubo('caja',pts,r,(.62,.63,.65),.86,3,False)
    # la cesta de alambre
    zz=np.linspace(Z0,Z1,21)
    for z in zz:
        for s in(1,-1):
            a=float(med(z,yb(z)));b=float(med(z,yt(z))); H([(s*b,yt(z),z),(s*a,yb(z)+.03,z),(s*(a-.03),yb(z),z)]+([(0,yb(z),z)] if s>0 or True else []))
    for h in(.03,.12,.21,.30,.38):
        for s in(1,-1): H([(s*float(med(Z0,yb(Z0)+h)),yb(Z0)+h,Z0),(s*float(med(Z1,yb(Z1)+h)),yb(Z1)+h,Z1)]); 
        H([(-float(med(Z1,yb(Z1)+h)),yb(Z1)+h,Z1),(float(med(Z1,yb(Z1)+h)),yb(Z1)+h,Z1)])
    for x in np.linspace(-.18,.18,9): H([(x,yb(Z0),Z0),(x,yb(Z1),Z1),(x*1.12,yt(Z1),Z1)])
    A=lambda z,y,s:(s*float(med(z,y)),y,z)
    T([A(Z0,yt(Z0),1),A(Z1-.03,yt(Z1),1),(float(med(Z1,yt(Z1)))-.03,yt(Z1),Z1),(-float(med(Z1,yt(Z1)))+.03,yt(Z1),Z1),A(Z1-.03,yt(Z1),-1),A(Z0,yt(Z0),-1)],.0085)
    # bastidor soldado: largueros, arco de atrás, parachoques y puntales
    AC=(.30,.31,.33)
    for s in(1,-1): T([(s*.27,.985,-.60),(s*.285,.74,-.47),(s*.27,.29,-.40),(s*.22,.20,-.30),(s*.20,.20,.50),(s*.16,.20,.78)],.0145,AC,.7,7); T([(s*.27,.985,-.60),(s*.24,.60,-.66),(s*.22,.22,-.62),(s*.21,.20,-.30)],.012,AC,.7,6); T([(s*.20,.20,.46),(s*.21,.35,.60)],.010,AC,.7,5)
    T([(-.27,.985,-.60),(.27,.985,-.60)],.0135,AC,.7,7); T([(-.22,.22,-.62),(.22,.22,-.62)],.012,AC,.7); T([(-.20,.20,.10),(.20,.20,.10)],.012,AC,.7)
    T([(-.18,.20,.60),(-.27,.15,.80),(-.25,.14,.97),(-.12,.14,1.03),(.12,.14,1.03),(.25,.14,.97),(.27,.15,.80),(.18,.20,.60)],.0135,AC,.7,7)
    # ejes y dirección
    T([(-.48,.145,-.50),(.48,.145,-.50)],.014,(.6,.6,.62),.85); 
    for s in(1,-1): T([(s*.18,.20,.66),(s*.33,.145,.70),(s*.42,.145,.70)],.013,AC,.7); T([(s*.05,.25,.60),(s*.34,.165,.64)],.0065,(.75,.75,.77),.9,5)
    T([(0,.24,.60),(0,.50,.44),(0,.79,.235)],.010,AC,.7)
    # manillar del súper con su letrero y la cajita de la moneda
    def asa(p): return np.minimum(cil(p,(-.29,1.0,-.615),(.29,1.0,-.615),.019,.006),caja(p,(.20,1.0,-.625),(.028,.030,.026),.006))
    v.pon('caja',asa,(-.32,.95,-.68),(.32,1.05,-.57),.007,260,lambda p,n:mezcla(*mezcla(*lleno(p,C(206,26,30),.42),((np.abs(p[...,0])<.13)&(p[...,2]<-.612))*(np.abs(p[...,1]-1.)<.016)*rotulo(-p[...,0],p[...,1],'HÍPER PACO',.017,0,1.0),C(250,240,220),.42),caja(p,(.20,1.0,-.625),(.028,.030,.026),.006)<.002,C(40,42,46),.4),None,1.3,ao=.02)
    T([(.20,.97,-.64),(.205,.93,-.655),(.18,.91,-.665),(.16,.93,-.665)],.004,(.8,.8,.82),.9,4)
    v.pon('caja',f0(asiento),(-.30,.28,-.66),(.30,1.32,.26),.0105,3200,p_asiento,asiento,1.05,ao=.06)
    v.pon('caja',f0(motor),(-.14,.30,-.72),(.17,.76,-.36),.0075,2200,p_motor,motor,.95,ao=.04)
    v.pon('caja',tubo_esc,(-.03,.38,-1.06),(.28,.66,-.62),.009,460,lambda p,n:mezcla(*metal(p,n,(176,150,120),.8,4,.5),(p[...,2]<-.78),C(196,198,200),.86),None,.7)
    v.pon('caja',deposito,(-.30,.53,-.66),(-.10,.74,-.38),.009,320,lambda p,n:mezcla(*lleno(p,C(196,30,24),.45),p[...,1]>.69,C(30,30,32),.3),None,.8)
    v.pon('caja',f0(compra),(-.29,.32,.24),(.24,.95,.64),.0085,2000,p_compra,compra,1.0,ao=.05)
    VO=(0,.800,.225); VE=(0,.50,-.86); v.pon('caja',lambda p:volante(p,VO,VE,.135,.016),(-.17,.70,.10),(.17,.92,.34),.007,520,lambda p,n:mezcla(*tela(p,n,C(34,52,120),3),lon(p-V(*VO))<.105,C(196,196,198),.88),None,.9,ao=.02)
    # el conductor
    CH=C(20,120,128)
    MU,BA=manos_volante(VO,VE,.135,.016,.1)
    J,cab=sentado(0,.475,-.070,MU,[(.150,.395,.445),(-.150,.395,.445)],echado=.26,abre=.10,barra=BA,codo=(1.,-.75,-.3),muslo=.40,pierna=.36,pie=(0,.55,1),rod=(0,1,.1))
    def raya(q,n,c,g): c,g=mezcla(c,g,(np.abs(q[...,0])<.004)&(q[...,2]>0),C(230,230,226),.6); return mezcla(c,g,(np.abs(q[...,1]-.045)<.016)|(np.abs(q[...,1]-.005)<.007),C(238,236,228))
    ca=Cara(.42,(214,164,132),(74,52,34),barba=.35,sonrisa=1.,cejas=1.1,corte=.0,dientes=.8)
    civil(v,'conductor','cabeza',J,cab,ca,CH,CH*V(.9,.9,.9),(232,230,224),mas=[(colador,p_colador)],manga=1.85,cuello=CH*V(.8,.8,.8),dibujo=raya,caras=4400,peso=.72,gordo=.25,hi=(.17,.18,.17),bota=.0)
    # arnés
    for s in(1,-1): v.tubo('caja',[(s*.075,1.00,-.33),(s*.070,.93,-.06),(s*.055,.72,.085),(s*.03,.50,.03)],[.013,.013,.013,.013],(.62,.08,.08),.25,4)
    pon_rueda(v,'rueda',.145,.170,.072,C(60,58,66),1700,1.4,agujeros=6,dibujo='liso',h=.0065)
    o=lambda c:(lambda q:q+np.array(c)*E); v.guarda(lejos=2200,poses={'cabeza':o(cab),'rueda':[o((s*x,.145,z)) for s in(1,-1) for x,z in((.43,.70),(.47,-.50))]}); print('cabeza',[round(a*E,4) for a in cab])
