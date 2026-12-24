"""Monorrueda de los años 30: un aro enorme con goma maciza que gira, y dentro el bastidor con motor, volante y piloto"""
from persona import *
CY=.91; R=.905; ZY=V(0,CY,0)
# ---- aro (gira): origen en el centro
def aro(p,fino=True):
    x=p[...,0]; r=np.sqrt(p[...,1]**2+p[...,2]**2); a=np.arctan2(p[...,2],p[...,1]); d=np.sqrt((x*.94)**2+(r-(R-.052))**2)-.052; d=y_(d,r-R+.004,.012)
    if fino: d=bulto(d,np.abs(x)-.020,.004,.003)+.0025*(fbm(p,24,3)-.5)+.002*ss(.012,.004,np.abs(ang(a,64)*r-.6*np.abs(x)))*(r>R-.03)
    c=caja2(x,r-(R-.112),.036,.012,.006); d=np.minimum(d,c); d=np.minimum(d,np.sqrt((np.abs(x)-.026)**2+(r-(R-.128))**2)-.0085)
    k=ang(a,40)*(R-.13); d=np.minimum(d,np.maximum(np.maximum(np.abs(k)-.012,np.abs(x)-.018),np.abs(r-(R-.128))-.007)); return d
def pinta_aro(p,n):
    x=p[...,0]; r=np.sqrt(p[...,1]**2+p[...,2]**2); c,g=goma(p,n,3); a=fbm(p,5,2); c=c*(1.0+1.1*a)[...,None]; c,g=mezcla(c,g,ss(R-.02,R,r)*ss(.3,.6,a)*.6,C(140,126,106),.05); m=metal(p,n,(150,146,140),.78,2,.5); k=r<R-.099; return np.where(k[...,None],m[0],c),np.where(k,m[1],g)
# ---- bastidor
def P(a,r): return (0,CY+math.sin(a)*r,math.cos(a)*r)
GU=.742; RO=[math.radians(91),math.radians(-38),math.radians(-142)]
def bloque(p,fino=True):
    d=9.
    for a in RO:
        c=P(a,GU+.012); q=gira(p,'x',a,c)-V(*c); y=-0; d2=poli(q[...,1],q[...,2],[(-.065,-.030),(.065,-.030),(.045,.035),(-.045,.035)],.012); d=np.minimum(d,ext(d2,np.abs(q[...,0])-.034,.007)); d=np.minimum(d,cil(q,(-.030,0,.028),(.030,0,.028),.034)); 
        for y0,z0 in((-.045,-.01),(.045,-.01),(0,-.015)): d=np.minimum(d,cil(q,(-.050,y0,z0),(.050,y0,z0),.0085))
    return d
def motor(p,fino=True):
    # cárter, cilindro con aletas, culata, volante de inercia y engranaje
    d=u(cil(p,(-.075,.40,.30),(.060,.40,.30),.092,.02),caja(p,(0,.36,.20),(.055,.075,.11),.03),.02); q=gira(p,'x',.22,(0,.44,.30)); y=q[...,1]; cy=cil(q,(0,.44,.30),(0,.645,.30),.044); al=np.where((y>.485)&(y<.655),.024*ss(.0052,.0028,np.abs(rep(y,.0125))),0.); d=np.minimum(d,np.where((y>.47)&(y<.665),lon((q-V(0,0,.30))*V(1,0,1))-.046-al,np.maximum(cy,.01))); d=np.minimum(d,cil(q,(0,.655,.30),(0,.690,.30),.052,.012)); d=np.minimum(d,cil(q,(0,.69,.30),(0,.735,.30),.010)); d=np.minimum(d,cil(q,(0,.695,.30),(0,.715,.30),.015))
    d=np.minimum(d,cil(p,(.088,.40,.30),(.118,.40,.30),.100,.006)); d=res(d,np.maximum(np.abs(p[...,0]-.12)-.012,lon((p-V(0,.40,.30))*V(0,1,1))-.078),.004); d=np.minimum(d,cil(p,(.06,.40,.30),(.135,.40,.30),.022))
    d=np.minimum(d,cil(p,(-.105,.40,.30),(-.075,.40,.30),.062,.01)); d=np.minimum(d,cil(p,(.055,.50,.20),(.055,.60,.20),.020)); d=np.minimum(d,cil(p,(.055,.545,.175),(.055,.545,.235),.026,.006)); d=np.minimum(d,cil(p,(-.06,.52,.20),(-.02,.52,.20),.038,.008)); return d
def pinta_motor(p,n):
    c,g=metal(p,n,(150,150,150),.70,3,.5); q=gira(p,'x',.22,(0,.44,.30)); k=(q[...,1]>.475)&(q[...,1]<.66)&(lon((q-V(0,0,.30))*V(1,0,1))<.08); c,g=mezcla(c,g,k,C(46,44,42),.14); f=p[...,0]>.084; r=lon((p-V(0,.40,.30))*V(0,1,1)); c,g=mezcla(c,g,f*(r<.079)*(r>.024),C(38,36,35),.12); a=ss(.5,.7,fbm(p,16,8)); return mezcla(c,g,a*.5,C(52,40,30),.35)
def placa(p,fino=True):
    """el bastidor de fundición de abajo con su dentado, y el tubo de escape"""
    y=p[...,1]-CY; z=p[...,2]; r=np.sqrt(y*y+z*z); a=np.arctan2(y,z); pl=np.maximum(np.maximum(np.abs(r-.680)-.050,np.abs(np.abs(p[...,0])-.052)-.007),np.abs(a+math.radians(80))-math.radians(56)); h=np.sqrt((ang(a*1.0,26)*r)**2+(r-.680)**2)-.020; d=res(pl,h,.004); d=np.minimum(d,np.maximum(np.maximum(np.abs(r-.640)-.010,np.abs(p[...,0])-.052),np.abs(a+math.radians(80))-math.radians(56)))
    e=lon((p-V(0,CY-.70+.045,.13))*V(0,1,1)); an=np.arctan2(p[...,1]-CY+.655,z-.13); d=np.minimum(d,np.maximum(np.abs(p[...,0]-.075)-.007,e-.088+.006*np.cos(an*26)*(e>.075))); d=res(d,np.maximum(np.abs(p[...,0]-.075)-.02,np.sqrt((ang(an,5)*e)**2+(e-.050)**2)-.020),.003); return d
def silen(p,fino=True):
    d=cil(p,(-.02,.30,-.02),(-.02,.345,-.50),.082,.03); q=p; t=np.clip((q[...,2]+.02)/-.48,0,1)
    if fino: d=bulto(d,np.abs(t-.5)-.44,.02,.004)
    d=np.minimum(d,cil(p,(-.02,.345,-.50),(-.02,.35,-.56),.035,.006)); return d
def deposito(p,fino=True):
    d=u(caps(p,(0,.835,.335),(0,.835,.115),.082),elip(p,(0,.845,.225),(.098,.070,.145)),.03)
    if fino: d=surco(d,np.abs(p[...,1]-.835),.003,.003); d=bulto(d,np.abs(np.abs(p[...,2]-.225)-.07),.010,.003)
    return u(d,cil(p,(0,.90,.255),(0,.930,.255),.024,.005),.004)
def asiento(p,fino=True):
    q=p-V(0,.45,-.33); x,y,z=q[...,0],q[...,1],q[...,2]; b=elip(q,(0,.13,.02),(.215,.21,.235)); d=np.maximum(np.abs(b)-.007,y-.135-.10*ss(.02,-.18,z)); d=u(d,elip(q,(0,-.045,.03),(.165,.045,.17)),.02)
    if fino: d=surco(d,np.where(np.abs(b)<.03,rep(np.arctan2(x,z)*.2,.052),9.),.004,.003)
    return d
def soporte(p,fino=True):
    """columna de la dirección: dos chapas remachadas, y los pies de apoyo"""
    e=esp(p); q=gira(e,'x',-.42,(0,.86,.02)); d2=poli(q[...,1],q[...,2],[(.62,.05),(.62,-.06),(.98,-.045),(1.00,.0),(.97,.04)],.012); d=ext(d2,q[...,0]-.034,.005); d=np.minimum(d,cil(q,(-.035,.965,0),(.035,.965,0),.030))
    for y in(.68,.76,.84,.92): d=u(d,bola(q,(.041,y,.02),.007),.002)
    d=np.minimum(d,caja(e,(.135,.215,.12),(.055,.010,.135),.006)); d=np.minimum(d,caps(e,(.05,.23,.06),(.13,.215,.10),.014)); d=np.minimum(d,caps(e,(.05,.27,-.20),(.05,.60,-.04),.014)); return d
VO=(0,1.055,.075); VE=(0,.50,-.72)          # volante: centro y eje
def volante(p,fino=True):
    b=base(VO,VE); q=loc(p,b); r=np.sqrt(q[...,0]**2+q[...,1]**2); d=np.sqrt((r-.195)**2+q[...,2]**2)-.0145; a=np.arctan2(q[...,1],q[...,0])
    if fino: d=d+.0018*np.cos(a*48)
    for k in range(4): t=math.pi/4+k*math.pi/2; d=np.minimum(d,elip(gira(q,'z',t),(.10,0,-.012),(.10,.013,.006)))
    return np.minimum(d,cil(q,(0,0,-.035),(0,0,.004),.030,.006))
# ---- piloto
pil=Cara(.52,(186,136,108),(58,42,32),barba=.25,iris=(70,84,86))
b=base(VO,VE); W=lambda a:tuple(b[0]+(b[1][0]*math.cos(a)+b[1][1]*math.sin(a))*F(.195)); TG=lambda a:tuple(-b[1][0]*math.sin(a)+b[1][1]*math.cos(a))
hI,hD=W(.45),W(math.pi-.45); n_=-b[1][2]
def mu(c,l): return tuple(V(*c)+V(l*.012,-.010,-.075))
J=dict(pel=(0,.545,-.335),pec=(0,.905,-.315),cue=(0,1.115,-.265),mira=(0,-.05,1),ho=[(.185,1.055,-.285),(-.185,1.055,-.285)],co=[(.285,.875,-.105),(-.285,.875,-.105)],mu=[mu(hI,1),mu(hD,-1)],ca=[(.095,.545,-.27),(-.095,.545,-.27)],ro=[(.215,.700,.125),(-.215,.700,.125)],to=[(.165,.295,.055),(-.165,.295,.055)],pie=[(.12,-.02,1),(-.12,-.02,1)],bar=[(hI,TG(.45),(.25,.45,-.8),1),(hD,TG(math.pi-.45),(-.25,.45,-.8),1)],rb=.0145)
h=Persona(J,pil,(0,1.300,-.215),(.10,-.04,1.),(0,1,.02),1.02)
POLO=C(52,58,72)
def polo(p,f):
    d=np.minimum.reduce([h.tronco(p)]); 
    for k in(0,1): d=u(d,h.manga(p,k,.62,.014),.03)
    d=res(d,caps(p,(0,1.13,-.24),(0,1.25,-.20),.052),.008); d=res(d,ext(poli(p[...,0],p[...,1],[(0,1.02),(.012,1.13),(-.012,1.13)],.006),p[...,2]+.10,.12),.004)
    if f: d=d-caida(p,.007,26,3)-.004*np.sin(p[...,1]*95+ruido(p,8,3)*8)*ss(.74,.60,p[...,1])-sum(arrugas(p,J['ho'][k],J['co'][k],(.15,.6),.004,.06,110,k) for k in(0,1))
    return d
def pinta_polo(p,n): c,g=tela(p,n,POLO,4); m=(np.sin(p[...,0]*900)*np.sin(p[...,1]*900)>.2); c=c*(.86+.2*m)[...,None]; b=(np.sqrt((p[...,0]-.014)**2+(np.minimum(np.abs(p[...,1]-1.04),np.abs(p[...,1]-1.005)))**2)<.0055)&(p[...,2]>-.2); return mezcla(c,g,b,C(220,214,200),.4)
def cuel(p,f=True): return cuello_camisa(loc(p,base((0,1.128,-.250),(0,-.18,1),(0,1,.2))),f,.066,.018,.55)
TW=C(150,138,118)
def bomb(p,f):
    d=h.cadera(p,.022)
    for k in(0,1): d=u(d,h.pernera(p,k,1.0,.026),.04); d=u(d,elip(p,tuple(V(*J['ro'][k])+V(0,-.055,-.02)),(.088,.095,.088)),.04)
    if f: d=d-caida(p,.010,20,5)-sum(arrugas(p,J['ca'][k],J['ro'][k],(.1,.95),.007,.09,75,k+3) for k in(0,1))
    return d
def pinta_bomb(p,n): c,g=tela(p,n,TW,6); w=(np.sin((p[...,0]+p[...,1]+p[...,2])*420)>0); r=ruido(p,300,3); return c*(.72+.22*w+.35*r)[...,None],g
def calc(p,f): return np.minimum(*[caps(p,tuple(V(*J['ro'][k])+V(0,-.10,-.01)),J['to'][k],.053,.036) for k in(0,1)])
def pinta_calc(p,n):
    c,g=tela(p,n,C(150,140,122),3); a=np.where(p[...,0]>0,np.arctan2(p[...,2]-.09,p[...,0]-.18),np.arctan2(p[...,2]-.09,p[...,0]+.18)); s=a*.055; t=p[...,1]; k=(np.abs(rep(s+t*.55,.062))+np.abs(rep(s-t*.55,.062))); m=np.abs(rep(s,.055))/.0275+np.abs(rep(t,.10))/.05; c,g=mezcla(c,g,m<.95,C(76,84,96)); l=(np.abs(rep(s*1.82+t,.10))<.003)|(np.abs(rep(s*1.82-t,.10))<.003); return mezcla(c,g,l*.7,C(206,196,172))
def zaps(p,f): return np.minimum.reduce([np.minimum(*h.zap(p,k,1.06)) for k in(0,1)])
def pinta_zap(p,n): c,g=cuero(p,n,(58,34,22),3); g=g+.12; s=np.minimum(h.zap(p,0,1.06)[1],h.zap(p,1,1.06)[1])<.001; return mezcla(c,g,s,C(38,28,22),.1)
def braz(p,f): 
    d=9.
    for k in(0,1): q=caps(p,tuple(V(*J['ho'][k])*F(.45)+V(*J['co'][k])*F(.55)),J['co'][k],.044,.039); q=u(q,caps(p,J['co'][k],J['mu'][k],.039,.026),.02); d=np.minimum(d,u(q,h.mano(p,k),.014))
    return d
if __name__=='__main__':
    v=Vehiculo('monorrueda',1.36,1280); f0=lambda f:(lambda p:f(p,False))
    v.pon('aro',f0(aro),(-.07,-.94,-.94),(.07,.94,.94),.010,5200,pinta_aro,aro,.62,ao=.04)
    # todo lo de dentro cuelga del centro de la rueda
    def I(f): return lambda p,*a:f(p+ZY,*a)
    def pon(f,lo,hi,hh,caras,pinta,peso,ao=.05,**k): v.pon('dentro',lambda p:f(p+ZY,False),(lo[0],lo[1]-CY,lo[2]),(hi[0],hi[1]-CY,hi[2]),hh,caras,lambda p,n:pinta(p+ZY,n),lambda p:f(p+ZY,True),peso,ao=ao,**k)
    al=lambda p,n:metal(p,n,(206,206,204),.93,3,.18)
    pon(bloque,(-.07,.30,-.72),(.07,1.75,.72),.0068,1500,lambda p,n:metal(p,n,(150,148,144),.72,5,.5),.8,.03)
    pon(motor,(-.12,.28,.08),(.15,.80,.52),.0056,4200,pinta_motor,.95)
    pon(placa,(-.07,.14,-.56),(.10,.50,.68),.0072,2600,lambda p,n:metal(p,n,(140,138,134),.68,7,.6),.7)
    pon(silen,(-.12,.20,-.60),(.08,.45,.02),.008,700,al,.8)
    pon(deposito,(-.12,.74,.01),(.12,.95,.44),.007,1000,lambda p,n:metal(p,n,(214,212,206),.94,2,.10),1.0)
    pon(asiento,(-.24,.37,-.60),(.24,.76,-.05),.009,1300,lambda p,n:cuero(p,n,(66,40,28),5),.75)
    pon(soporte,(-.21,.18,-.24),(.21,1.10,.40),.0062,1500,al,.7)
    pon(volante,(-.23,.85,-.12),(.23,1.26,.28),.006,1500,lambda p,n:(lambda q:mezcla(*lleno(p,C(34,28,25),.36),np.sqrt(q[...,0]**2+q[...,1]**2)<.175,C(150,150,150),.74))(loc(p,b)),.9)
    T=lambda pts,r,c,g,l=7:v.tubo('dentro',[(x,y-CY,z) for x,y,z in pts],r,c,g,l)
    CR=(.80,.81,.82); v.aro('dentro',(0,0,0),(1,0,0),GU,.0135,CR,.93,56,7)
    T(curva([(.03,.56,.36),(.05,.60,.42),(.07,.52,.47),(.075,.36,.46),(.05,.26,.36),(.0,.27,.18),(-.02,.30,-.02)],6),.024,CR,.90,9)
    T(curva([(.085,.30,.40),(.10,.50,.45),(.095,.80,.42),(.07,.93,.33),(.035,.965,.20),(.03,.985,.05)],6),.0135,CR,.92,8); T(curva([(-.085,.30,.40),(-.10,.50,.45),(-.095,.80,.42),(-.07,.93,.33),(-.035,.965,.20),(-.03,.985,.05)],6),.0135,CR,.92,8)
    for l in(1,-1): T([(l*.10,.215,.12),(l*.19,.215,.12)],.010,(.2,.2,.2),.2); T([(l*.052,.30,.58),(l*.052,.215,.10)],.010,CR,.8,6)
    T(curva([(.02,.735,.36),(.09,.78,.43),(.12,.86,.36),(.08,.94,.26)],5),.0042,(.08,.07,.07),.2,5); T(curva([(.055,.62,.20),(.11,.72,.14),(.09,.90,.10),(.05,1.02,.09)],5),.0038,(.08,.07,.07),.2,5); T(curva([(-.05,.60,.20),(-.12,.74,.16),(-.10,.93,.10),(-.05,1.03,.085)],5),.0038,(.45,.30,.12),.3,5); T([(.118,.40,.33),(.17,.52,.30),(.175,.56,.30)],[.009,.009,.013],CR,.85,6)
    A=Ropa(); [A.pon(f,q) for f,q in((polo,pinta_polo),(bomb,pinta_bomb),(calc,pinta_calc),(zaps,pinta_zap),(braz,h.piel))]
    pon(lambda p,f:A.campo(f)(p),(-.36,.18,-.52),(.36,1.20,.28),.0088,7500,A.pinta,1.0,.07)
    pon(cuel,(-.11,1.08,-.36),(.11,1.20,-.13),.0045,600,pinta_polo,1.,.03)
    h.BC=(h.BC[0]-ZY,h.BC[1]); h.cab=(0,1.300-CY,-.215); h.pon_cabeza(v,'cabeza',3800,2.,mas=[(gorra,lambda q,n:pinta_gorra(C(46,44,46),q,n))],hi=(.13,.16,.19))
    E=1.36; o=lambda c:(lambda q:q+np.array(c)*E); v.guarda(lejos=2000,poses={'aro':o((0,CY,0)),'dentro':o((0,CY,0)),'cabeza':o((0,1.300,-.215))})
