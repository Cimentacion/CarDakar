#!/usr/bin/env python3
"""El Mirador (diseño propio): remolque de tijera elevadora que sube y baja con cinco turistas chinos haciendo fotos arriba"""
from piezas_circo import *
from elefante import Corta
NAR=C(238,140,22); NEG=C(30,30,33); RR=.47; XR=.98; ZR=1.42; YB=1.06; L=3.30; YP=0.
def chasis(p,f=True):
    e=esp(p); x,y,z=e[...,0],p[...,1],p[...,2]; d=caja(e,(.60,.70,0),(.11,.13,2.05),.02); d=np.minimum(d,caja(p,(0,.70,2.0),(1.02,.17,.10),.02)); d=np.minimum(d,caja(p,(0,.70,-2.0),(1.02,.17,.10),.02)); d=np.minimum(d,caja(p,(0,.86,0),(.70,.035,1.98),.01))
    for zz in(ZR,-ZR): d=np.minimum(d,cil(p,(-XR,RR,zz),(XR,RR,zz),.075,.01)); d=np.minimum(d,elip(p,(0,RR,zz),(.20,.18,.18)))
    # armarios de los lados, con su escalera en medio del izquierdo
    d=np.minimum(d,caja(e,(.93,.98,0.),(.235,.44,.84),.05))
    # lanza y enganche
    d=np.minimum(d,np.minimum(cadena(e,[(.62,.70,2.02,.065),(.05,.48,4.35,.060)],.0),caps(p,(0,.48,4.30),(0,.47,4.66),.055))); d=np.minimum(d,elip(p,(0,.48,4.70),(.09,.085,.11))); d=np.minimum(d,cil(p,(0,.30,3.75),(0,1.0,3.75),.045,.01)); d=np.minimum(d,cil(p,(0,.27,3.75),(0,.30,3.75),.12,.01))
    if f:
        d=np.where((x>1.05)&(y>.6),surco(d,np.minimum(np.abs(np.abs(z)-.24),np.minimum(np.abs(caja2(np.abs(z)-.54,y-.98,.25,.36,.04)),9.)),.008,.010),d); d=np.where((x>1.1)&(np.abs(np.abs(z)-.54)<.18)&(np.abs(y-.86)<.10),d+.014*ss(.3,.8,np.abs(np.sin(y*math.pi/.042))),d); d=np.where((y>.55)&(y<.85)&(np.abs(z)>1.95),d-.010*(np.hypot(rep(x,.24),y-.70)<.020),d)
    return d
def p_ch(p,n):
    x,y,z=np.abs(p[...,0]),p[...,1],p[...,2]; c,g=vieja(p,n,NAR,3,.55,.35,.42,.2,1.3); ej=(y<RR+.12)&(x<.95)&(np.abs(np.abs(z)-ZR)<.25); c,g=mezcla(c,g,ej,NEG,.3); la=(x>1.10)&(np.abs(n[...,0])>.6); rx=np.where(p[...,0]>0,-z,z); c,g=mezcla(c,g,la*rotulo(rx,y,'EL MIRADOR',.125,0.,1.26),NEG,.35); c,g=mezcla(c,g,la&(np.abs(np.abs(z)-.54)<.18)&(np.abs(y-.86)<.10)&(np.abs(np.sin(y*math.pi/.042))>.6),C(16,16,16),.1)
    at=(np.abs(z)>2.05)&(np.abs(n[...,2])>.6)&(y<.9); c,g=mezcla(c,g,at&(((p[...,0]+y)%.30)<.15),NEG,.3); return mezcla(c,g,(z>4.2),metal(p,n,(120,118,114),.7,3,.4)[0],.7)
def patas_(p):
    """gatos negros de las esquinas, recogidos"""
    e=esp(p); d=9.
    for zz in(1.98,-1.98): d=np.minimum(d,cil(e,(1.16,.62,zz),(1.16,1.52,zz),.10,.012)); d=np.minimum(d,cil(e,(1.16,.40,zz),(1.16,.66,zz),.058,.006)); d=np.minimum(d,cil(e,(1.16,.36,zz),(1.16,.40,zz),.135,.01)); d=np.minimum(d,caja(e,(1.06,.74,zz),(.10,.09,.09),.01))
    return d
def aspa(x0,cr):
    """viga de la tijera: cero en el pasador del centro, larga en z. cr = travesaños"""
    def f(p,fi=True):
        e=esp(p); x,y,z=e[...,0],p[...,1],p[...,2]; d=caja(e,(x0,0,0),(.045,.085,L/2+.02),.012); d=np.minimum(d,cil(e,(x0-.055,0,0),(x0+.055,0,0),.062,.008))
        for zz in(-L/2+.05,L/2-.05): d=np.minimum(d,cil(p,(-x0-.03,0,zz),(x0+.03,0,zz),.045,.006)); d=np.minimum(d,cil(e,(x0-.06,0,zz),(x0+.06,0,zz),.070,.008))
        if cr: d=np.minimum(d,caja(p,(0,0,.62),(x0,.05,.05),.01)); d=np.minimum(d,caja(p,(0,0,-.62),(x0,.05,.05),.01)); d=np.minimum(d,cil(p,(0,-.06,.62),(0,-.10,-.7),.040,.006))
        if fi: d=np.where(x>x0+.03,bulto(d,np.abs(np.abs(y)-.060),.016,.006),d)
        return d
    return f
def p_aspa(p,n):
    c,g=vieja(p,n,NAR,6,.45,.3,.42,-.3,.3); e=esp(p); r=np.minimum(np.hypot(p[...,1],p[...,2]),np.hypot(p[...,1],np.abs(p[...,2])-L/2+.05)); c,g=mezcla(c,g,(r<.050)&(np.abs(n[...,0])>.6),C(150,150,150),.8); return mezcla(c,g,(r>.050)&(r<.070)&(np.abs(n[...,0])>.6),NEG,.3)
PW,PL=.98,2.05
def suelo(p,f=True):
    x,y,z=np.abs(p[...,0]),p[...,1],np.abs(p[...,2]); m=caja2(x,z,PW,PL,.03); d=np.maximum(m,np.abs(y-.10)-.025); d=np.minimum(d,np.maximum(np.abs(m+.03)-.030,np.abs(y-.12)-.12)); d=np.minimum(d,np.maximum(np.abs(x-.50)-.05,np.maximum(np.abs(y-.02)-.06,z-1.9)))
    if f: d=np.where((y>.11)&(m<-.07),d-.004*((np.abs(np.sin((x+z)*40))>.93)|(np.abs(np.sin((x-z)*40))>.93)),d)
    return d
def p_sue(p,n):
    x,y,z=np.abs(p[...,0]),p[...,1],p[...,2]; m=caja2(x,np.abs(z),PW,PL,.03); c,g=vieja(p,n,NAR,9,.45,.3,.42,-.1,.4); c,g=mezcla(c,g,(y>.11)&(m<-.065),metal(p,n,(128,128,126),.6,3,.5)[0],.6); rx=np.where(p[...,0]>0,-z,z); return mezcla(c,g,(np.abs(n[...,0])>.6)*(x>PW-.05)*rotulo(rx,y,'EXCURSIONES AL DESIERTO',.13,0.,.12),NEG,.35)
PIEL=[(228,188,154),(220,176,140),(232,196,166),(214,170,134),(224,184,150)]
SITIO=[(.55,-1.35,1.45),(-.58,-.55,-1.5),(.58,.15,1.35),(-.52,.80,-1.1),(.30,1.52,.35)]
def ojos_(**k): return dict(ojos=.92,iris=(44,30,22),pelo=(26,23,24),pomulos=1.15,**k)
def camara(v,pa,c,R,tele=.12):
    """cámara de fotos con su objetivo, colgada del cuello"""
    c=np.array(c,float); f=lambda p:(lambda q:np.minimum(np.minimum(caja(q,(0,0,0),(.070,.046,.028),.012),caja(q,(0,.052,-.002),(.026,.018,.022),.006)),np.minimum(cil(q,(0,-.002,.02),(0,-.002,.02+tele),.036,.004),cil(q,(0,-.002,.01+tele),(0,-.002,.03+tele),.041,.004))))((p-c.astype(F))@R.astype(F))
    v.pon(pa,f,tuple(c-.20),tuple(c+.20),.0085,320,lambda p,n:(lambda q:mezcla(*mezcla(*lleno(p,C(24,24,26),.38),(np.abs(q[...,2]-.05)<.006),C(200,60,40),.4),(q[...,2]>.02+tele)&(np.hypot(q[...,0],q[...,1])<.032),C(60,80,130),.49))((p-c.astype(F))@R.astype(F)),None,1.1,ao=.02)
if __name__=='__main__':
    v=Vehiculo('tijera',1.,1664); f0=lambda f:(lambda p:f(p,False)); T=lambda pa,pts,r,c=(.95,.70,.26),g=.42,l=6:v.tubo(pa,pts,r,c,g,l)
    v.pon('caja',f0(chasis),(-1.22,.22,-2.16),(1.22,1.46,4.86),.028,2600,p_ch,chasis,.62,ao=.14); v.pon('caja',patas_,(-1.34,.32,-2.16),(1.34,1.56,2.16),.018,1200,lambda p,n:mezcla(*vieja(p,n,NEG*1.2,4,.4,.2,.42,.3,1.4),(p[...,1]<.62),C(170,170,170),.8),None,.55)
    # escalerilla
    for z in(-.19,.19): T('caja',[(1.215,.52,z),(1.215,1.86,z)],.020)
    for k in range(5): T('caja',[(1.215,.62+k*.27,-.19),(1.215,.62+k*.27,.19)],.016)
    pon_rueda(v,'rueda',RR,.30,.23,C(60,58,58),1700,.9,agujeros=8,dibujo='taco',h=.0125)
    v.pon('aspa',f0(aspa(.60,False)),(-.70,-.12,-L/2-.10),(.70,.12,L/2+.10),.018,620,p_aspa,aspa(.60,False),.60,ao=.05); v.pon('aspa2',f0(aspa(.485,True)),(-.60,-.16,-L/2-.10),(.60,.12,L/2+.10),.018,800,p_aspa,aspa(.485,True),.60,ao=.05)
    v.pon('plato',f0(suelo),(-1.06,-.08,-2.12),(1.06,.28,2.12),.024,900,p_sue,suelo,.70,ao=.07)
    A_=(.95,.70,.26); w,l=PW-.03,PL-.03; barandilla(v,'plato',[(w,.20,l),(w,.20,-l),(-w,.20,-l),(-w,.20,l),(w,.20,l)],.98,A_,.021,.68,6)
    v.pon('plato',lambda p:caja(p,(-.80,1.04,1.90),(.13,.17,.07),.02),(-.96,.84,1.78),(-.64,1.24,2.0),.014,90,lambda p,n:mezcla(*lleno(p,NEG,.35),(np.hypot(p[...,0]+.80,p[...,1]-1.12)<.045),C(220,40,30),.45),None,.8)
    # cartel colgado de la barandilla
    P=[(-.62,.42,l+.035),(.62,.42,l+.035),(.62,.98,l+.035),(-.62,.98,l+.035)]
    v.pon('plato',lambda p:caja(p,(0.1,.72,l+.045),(.56,.23,.012),.008),(-.52,.44,l),(.72,1.0,l+.09),.016,60,lambda p,n:mezcla(*mezcla(*lleno(p,C(244,240,228),.3),rotulo(p[...,0]*np.where(n[...,2]>0,1,-1),p[...,1],'SONRÍAN',.17,.10,.78),C(200,36,34),.3),rotulo(p[...,0]*np.where(n[...,2]>0,1,-1),p[...,1],'5 fotos · 5 euros',.075,.10,.59),NEG,.3),None,1.2)
    # ---- los turistas: cada uno con el cero en sus pies y mirando a +z
    R0=np.eye(3)
    def gente(i,mu,man,cara,cam,pan,mas,**k):
        J,cab,mi=de_pie(0,0,0,mu,0.,man=man,codo=k.pop('codo',(.75,-1,-.2))); civil(v,f'turista_{i}',f'turista_{i}',J,cab,cara,cam,pan,mas=mas,caras=1900,caras_c=1250,peso=.80,h=.0128,cab_h=.0068,centro=False,**k); return J,cab
    AG=((.0,.35,.2),(0,-.2,1),1.3,.04)
    def pel_melena(q,f=True):
        x,y,z=q[...,0],q[...,1],q[...,2]; d=u(elip(q,(0,.036,-.020),(.096,.106,.112)),elip(q,(0,-.075,-.045),(.092,.13,.070)),.04); d=np.maximum(d,-(np.maximum(np.maximum(np.abs(x)-.066,y-.062),.02-z))); return d-(.004*np.sin(np.arctan2(x,z)*60) if f else 0)
    ppelo=lambda q,n:(lambda c,g:(c*(.7+.6*ruido(q*V(60,3,60)*.12,9,3))[...,None],g))(*lleno(q,C(30,26,28),.36))
    def gorro_cubo(q,f=True): r=np.hypot(q[...,0],q[...,2]*.92+.006); y=q[...,1]; d=np.maximum(np.abs(r-it(y,[.03,.045,.06,.13,.150],[.168,.150,.112,.098,.092]))-.006,np.maximum(.032-y,y-.150)); return np.minimum(d,np.maximum(r-.094,np.abs(y-.148)-.006))*.8
    def pamela(q,f=True): r=np.hypot(q[...,0],q[...,2]*.96); y=q[...,1]; d=np.maximum(np.abs(y-.062-.10*np.maximum(.10-r,0)+.10*np.maximum(r-.12,0)**1.0*.6)-.005,r-.235); return np.minimum(d,np.maximum(elip(q,(0,.060,-.006),(.106,.098,.122)),.055-y))
    def visera(q,f=True): x,y,z=q[...,0],q[...,1],q[...,2]; r=np.hypot(x,z*.86+.004); d=np.maximum(np.abs(r-.102)-.007,np.abs(y-.062)-.017); vi=np.maximum(np.maximum(np.abs(y-.066+.55*np.maximum(np.hypot(x,z)-.10,0))-.0045,np.hypot(x,z-.02)-.185),.045-z); return np.minimum(d,vi)
    def gafas(q,f=True): e=esp(q); r=np.hypot((e[...,0]-.034)/1.15,q[...,1]-.0); a=np.maximum(np.abs(r-.022)-.0030,np.abs(q[...,2]-.094+.25*np.maximum(e[...,0]-.034,0))-.0035); return np.minimum(a,np.minimum(caps(q,(-.012,.004,.100),(.012,.004,.100),.0028),caps(e,(.057,.004,.086),(.083,.006,-.01),.0028)))
    def g_sol(q,f=True): e=esp(q); return np.minimum(elip(e,(.034,.001,.088),(.034,.027,.010)),caps(e,(.060,.008,.080),(.082,.006,-.01),.004))
    neg=lambda q,n:lleno(q,C(22,22,24),.5)
    # 0: señor del chaleco de bolsillos y el teleobjetivo
    gente(0,[(.10,1.475,.245),(-.10,1.475,.245)],[((-.35,.35,.8),(-.6,-.2,0),1.2,.05),((.35,.35,.8),(.6,-.2,0),1.2,.05)],Cara(.62,PIEL[0],barba=.0,sonrisa=.6,**ojos_()),C(236,234,226),C(196,184,150),[(gorro_cubo,lambda q,n:tela(q,n,C(190,178,140),3))],manga=.9,chaq=None,gordo=.5,codo=(.9,-1,-.1),dibujo=lambda q,n,c,g:(lambda k:mezcla(*mezcla(c,g,k,C(150,140,104)),k&((np.abs(caja2(np.abs(q[...,0])-.085,q[...,1]+.02,.048,.040,.006))<.004)|(np.abs(caja2(np.abs(q[...,0])-.085,q[...,1]+.13,.052,.045,.006))<.004)),C(96,88,60)))(np.abs(q[...,0])>.028))
    camara(v,'turista_0',(0,1.575,.245),R0,.20)
    # 1: chica con el palo de selfi y haciendo la V
    gente(1,[(.36,1.58,.12),(-.34,1.62,.34)],[((.05,1,.05),(0,0,1),.05,.30),((0,.4,1),(0,-1,.4),1.6,.04)],Cara(.28,PIEL[2],mujer=1.,sonrisa=1.2,dientes=.8,labios=(204,84,88),calvo=1.,**ojos_()),C(250,196,206),C(96,128,170),[(pel_melena,ppelo),(visera,lambda q,n:lleno(q,C(250,250,250),.3))],manga=.7,pecho=.5,gordo=.0,ancho=.90,cuello=None,codo=(1.,-.6,-.1),dibujo=lambda q,n,c,g:mezcla(c,g,(np.hypot(np.abs(q[...,0])-.026,q[...,1]-.012)-.030<0)|((np.abs(q[...,0])+np.abs(q[...,1]+.018)*1.0<.052)&(q[...,1]<.0)),C(226,50,80)))
    T('turista_1',[(-.35,1.70,.36),(-.42,2.02,.98)],.009,(.75,.75,.78),.8); T('turista_1',[(-.345,1.66,.33),(-.36,1.74,.44)],.016,(.95,.45,.60),.3); q_=np.array([-.425,2.06,1.0]); caja_malla(v,'turista_1',tuple(q_),(.040,.080,.006),(.06,.06,.07),.5)
    # 2: el del móvil, con mochila por delante
    gente(2,[(.09,1.38,.32),(-.10,1.38,.32)],[((-.25,.6,.5),(-.4,0,1),.9,.05),((.25,.6,.5),(.4,0,1),.9,.05)],Cara(.38,PIEL[1],sonrisa=.9,dientes=.6,corte=.5,**ojos_()),C(60,140,196),C(70,72,78),[(gafas,neg)],manga=.75,gordo=.3,dibujo=lambda q,n,c,g:mezcla(c,g,np.abs(rep(q[...,1],.055))<.011,C(244,244,240)))
    caja_malla(v,'turista_2',(0,1.47,.42),(.082,.042,.006),(.08,.08,.09),.5); caja_malla(v,'turista_2',(0,1.47,.4135),(.074,.036,.002),(.55,.75,.95),.45)
    v.pon('turista_2',lambda p:caja(p,(0,1.14,.215),(.145,.17,.075),.05),(-.18,.94,.10),(.18,1.34,.32),.015,160,lambda p,n:mezcla(*tela(p,n,C(232,150,40),3),np.abs(caja2(p[...,0],p[...,1]-1.09,.09,.07,.02))<.006,C(60,50,40)),None,.8)
    # 3: señora mayor con pamela y sombrilla
    gente(3,[(.24,1.18,.30),(-.20,1.42,.20)],[((.1,.6,.7),(-.6,.4,0),.7,.06),((.1,.9,.3),(.6,0,.3),1.5,.05)],Cara(.80,PIEL[3],mujer=.7,sonrisa=.9,calvo=.0,**{**ojos_(),'pelo':(120,112,110)}),C(170,60,110),C(60,56,80),[(pamela,lambda q,n:mezcla(*tela(q,n,C(236,214,160),3),(np.hypot(q[...,0],q[...,2])<.112)&(q[...,1]<.088),C(190,50,60))),(g_sol,lambda q,n:lleno(q,C(60,36,30),.52))],manga=1.6,gordo=.35,ancho=.92,pecho=.6,cuello=None,dibujo=lambda q,n,c,g:(lambda a,b:mezcla(c,g,np.hypot(a,b)<.017+.007*np.cos(np.arctan2(a,b)*5),C(250,220,150)))(rep(q[...,0]+.035*(np.floor(q[...,1]/.07)%2),.07),rep(q[...,1],.07)))
    T('turista_3',[(-.17,1.40,.26),(-.14,2.30,.24)],.011,(.5,.34,.2),.3); c0=np.array([-.14,2.32,.24])
    for k in range(12):
        a0,a1=math.tau*k/12,math.tau*(k+1)/12; Q=lambda r,h,a:c0+[r*math.sin(a),h,r*math.cos(a)]; P0=[c0,Q(.34,-.055,a0),Q(.34,-.055,a1),Q(.62,-.20,a0),Q(.62,-.20,a1)]; co=(.96,.94,.90) if k%2 else (.44,.70,.86)
        for s in(1,-1): am=(a0+a1)/2; N=[(math.sin(am)*.3*s,.95*s,math.cos(am)*.3*s)]*5; v.malla('turista_3',np.array(P0)-[0,.005*(s<0),0],N,v._orienta(P0,N,[[0,1,2],[1,3,4],[1,4,2]]),co,.15)
    # 4: el guía, con el banderín y el megáfono
    gente(4,[(.18,1.44,.26),(-.30,1.86,.08)],[((-.3,.5,.6),(-.5,0,.4),1.5,.04),((0,1,.1),(.5,0,.6),1.6,.04)],Cara(.48,PIEL[4],sonrisa=1.2,dientes=1.,corte=.3,**ojos_()),C(206,40,40),C(40,42,50),[(lambda q,f=True:u(np.maximum(elip(q,(0,.068,-.008),(.099,.088,.115)),.046-q[...,1]),np.maximum(np.maximum(np.hypot(q[...,0]/1.10,q[...,2]-.080)-.082,np.abs(q[...,1]-.056+.10*np.maximum(q[...,2]-.09,0)+q[...,0]**2*3.4)-.004),.075-q[...,2]),.006),lambda q,n:tela(q,n,C(250,206,50),3))],manga=.8,gordo=.2,codo=(.9,-.8,.0),dibujo=lambda q,n,c,g:mezcla(c,g,(np.abs(q[...,0]-.07)<.030)&(np.abs(q[...,1]-.01)<.020),C(250,250,250),.3))
    T('turista_4',[(-.295,1.86,.10),(-.32,2.95,.02)],.010,(.85,.85,.85),.6); bocina(v,'turista_4',(.075,1.565,.185),(.12,.10,1),.115,.27,(.95,.95,.94),.4,(.6,.1,.1),12); T('turista_4',[(.10,1.55,.26),(.13,1.44,.27)],.014,(.2,.2,.2))
    bandera(v,(0,0,0),.52,.32,lambda a,b:(.98,.80,.16) if abs(a-.45)+abs(b-.5)*.7>.28 else (.84,.14,.14),pico=.5)
    bola_malla(v,'luz_flash',(0,0,0),.075,(1.,1.,1.),6,4)
    # de lejos: a media altura
    H=.62; th=math.asin(H/L); PS={'luz_flash':[],'rueda':[(lambda q,s=s,z=z:q+np.array([s*XR,RR,z])) for s in(1,-1) for z in(ZR,-ZR)]}
    def gi(a,y): c,s=math.cos(a),math.sin(a); return lambda q:(np.stack([q[:,0],y+q[:,1]*c-q[:,2]*s,q[:,1]*s+q[:,2]*c],1),lambda n:np.stack([n[:,0],n[:,1]*c-n[:,2]*s,n[:,1]*s+n[:,2]*c],1))
    PS['aspa']=[gi(th*(1 if k%2 else -1),YB+H*(k+.5)) for k in range(4)]; PS['aspa2']=[gi(-th*(1 if k%2 else -1),YB+H*(k+.5)) for k in range(4)]; yp=YB+H*4+.06; PS['plato']=lambda q:q+np.array([0,yp,0])
    def tu(i):
        x,z,r=SITIO[i]; c,s=math.cos(r),math.sin(r); return lambda q:(np.stack([q[:,0]*c+q[:,2]*s+x,q[:,1]+yp+.13,-q[:,0]*s+q[:,2]*c+z],1),lambda n:np.stack([n[:,0]*c+n[:,2]*s,n[:,1],-n[:,0]*s+n[:,2]*c],1))
    for i in range(5): PS[f'turista_{i}']=tu(i)
    x,z,r=SITIO[4]; PS['bandera']=lambda q:q+np.array([x-.32*math.cos(r)+.02*math.sin(r),yp+.13+2.94,z+.32*math.sin(r)]); v.guarda(lejos=4600,poses=PS)
