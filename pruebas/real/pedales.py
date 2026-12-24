#!/usr/bin/env python3
"""El Pedalín (diseño propio): utilitario de los sesenta a escala, sin motor, con un señor de peto dándole a los pedales"""
from calle import *
CE=C(122,192,196); RR=.285; ZD,ZT,VIA=.72,-.66,.36; HW=.46
def perfil(z,y): return poli(z,y,[(-1.02,.34),(-1.06,.56),(-.98,.76),(-.62,.80),(-.55,.80),(.18,.82),(.30,.82),(.95,.70),(1.06,.62),(1.10,.44),(1.04,.32),(.30,.28),(-.60,.28)],.04)
def cuerpo(p,f=True):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; w=it(z,[-1.1,-.9,-.3,.4,.95,1.12],[.40,.44,.46,.46,.43,.39])+.02*np.sin(np.clip((y-.3)/.45,0,1)*math.pi); o=y_(x-w,perfil(z,y),.045)
    o=u(o,elip(esp(p),(.325,.585,.98),(.105,.110,.16)),.03); o=u(o,np.maximum(x-.27,np.maximum(perfil(z,y)-.022,.25-z)),.03)          # aletas con el faro y capó
    de=np.maximum(np.maximum(x-w+.030,perfil(z,y)+.030),.33-y); d=res(o,de,.006); d=res(d,np.maximum(poli(z,y,[(-.86,.72),(-.60,.60),(.14,.60),(.24,.9),(.20,1.0),(-.90,1.0)],.03),x-.40),.012)          # abierto por arriba
    d=res(d,np.maximum(poli(z,y,[(-.30,.42),(.16,.42),(.22,.60),(.20,.95),(-.36,.95),(-.34,.60)],.04),.33-x),.012)          # hueco de la puerta
    for zz in(ZD,ZT): d=res(d,np.maximum(np.hypot(z-zz,y-RR)-.335,.26-x),.012); d=u(d,np.maximum(np.abs(np.hypot(z-zz,y-RR)-.340)-.010,np.maximum(np.abs(x-w)-.012,.30-y)),.008)
    d=res(d,np.maximum(caja2(p[...,0],y-.50,.205,.082,.05),1.0-z),.006)
    if f:
        d=np.where((x>.36)&(z<.45),surco(d,y-.735,.006,.006),d); d=np.where((y>.66)&(z>.22),surco(d,np.minimum(np.abs(x-.275),np.abs(z-.30)),.006,.007),d); d=np.where((z<-.93),surco(d,caja2(p[...,0],y-.60,.30,.13,.04),.006,.007),d); d=np.where(y>.6,bulto(d,p[...,0],.012,.008),d)
    return d
def p_cuerpo(p,n):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; c,g=chapa(p,n,CE,.35,.12,.47,3,.28,.8); w=it(z,[-1.1,-.9,-.3,.4,.95,1.12],[.40,.44,.46,.46,.43,.39])+.02*np.sin(np.clip((y-.3)/.45,0,1)*math.pi); de=np.maximum(np.maximum(x-w+.026,perfil(z,y)+.026),.33-y)<0; c,g=mezcla(c,g,de,C(70,86,88)*(.6+.5*fbm(p,5,3))[...,None],.15)
    r=(z>.95)&(caja2(p[...,0],y-.50,.215,.092,.05)<0); c,g=mezcla(c,g,r&(z<1.12),np.where((np.abs(rep(y,.030))<.009)|(np.abs(np.abs(p[...,0])-.20)<.008),1,0)[...,None]*C(214,216,218)+np.where((np.abs(rep(y,.030))<.009)|(np.abs(np.abs(p[...,0])-.20)<.008),0,1)[...,None]*C(26,26,28),.7); fa=np.hypot(x-.325,y-.595); c,g=mezcla(c,g,(z>1.06)&(fa<.082),C(250,246,226),.5); c,g=mezcla(c,g,(z>1.0)&(np.abs(fa-.088)<.010),C(214,216,218),.9)
    c,g=mezcla(c,g,(z>1.0)&(np.hypot(x-.33,(y-.415)*1.5)<.042),C(244,140,24),.46); c,g=mezcla(c,g,(x>.36)&(np.abs(y-.735)<.008),C(216,218,220),.9); a=(z<-.95)&(n[...,2]<-.5); c,g=mezcla(c,g,a&(np.abs(x-.35)<.035)&(np.abs(y-.58)<.075),C(206,30,24),.48); c,g=mezcla(c,g,a*rotulo(-p[...,0],y,'PEDALÍN',.085,0,.655),C(214,216,218),.9); em=np.hypot(p[...,0],y-.655); c,g=mezcla(c,g,(z>1.02)&(em<.036),C(246,246,246),.4); c,g=mezcla(c,g,(z>1.02)*(em<.030)*rotulo(p[...,0],y,'P',.046,0,.655),C(28,70,130),.4)
    rx=np.where(p[...,0]>0,-z,z); sg=np.where(p[...,0]>0,-1,1); return mezcla(c,g,(x>.4)*(np.abs(n[...,0])>.6)*rotulo(rx,y,'SIN GASOLINA',.062,sg*.10*0+sg*-.0,.0)*0,C(30,60,90),.4)
def paragolpes(p):
    e=esp(p); d=9.
    for z,f in((1.13,1),(-1.09,-1)): d=np.minimum(d,cadena(e,[(0,.33,z+f*.03,.045),(.34,.33,z,.045),(.45,.34,z-f*.12,.035)],.01)); d=np.minimum(d,cadena(e,[(0,.33,z+f*.075,.016),(.34,.33,z+f*.045,.016)],.01)); d=np.minimum(d,caja(e,(.17,.33,z+f*.05),(.018,.06,.03),.01))
    return np.minimum(d,caja(p,(0,.335,1.19),(.155,.045,.008),.004))
def p_par(p,n): c,g=goma(p,n,3); k=(np.abs(p[...,2])>1.155)|(np.abs(np.abs(p[...,0])-.17)<.020); c,g=mezcla(c,g,k&(p[...,2]<1.18),C(212,214,216),.9); m=(p[...,2]>1.182)&(np.abs(p[...,0])<.153); c,g=mezcla(c,g,m,C(244,244,240),.4); return mezcla(c,g,m*rotulo(p[...,0],p[...,1],'SE-0-CV',.062,0,.335),C(20,20,24),.3)
if __name__=='__main__':
    E=1.42; v=Vehiculo('pedales',E,1152); T=lambda pts,r,c=(.16,.32,.70),g=.4,l=6,pa='caja':v.tubo(pa,pts,r,c,g,l)
    v.pon('caja',lambda p:cuerpo(p,False),(-.52,.22,-1.12),(.52,.90,1.18),.0125,4300,p_cuerpo,cuerpo,1.,ao=.10)
    v.pon('caja',paragolpes,(-.52,.25,-1.22),(.52,.41,1.24),.0105,700,p_par,None,.9)
    v.pon('caja',lambda p:np.minimum(caja(p,(0,.42,-.48),(.19,.05,.17),.04),caja(gira(p,'x',-.18,(0,.45,-.62)),(0,.62,-.64),(.18,.19,.04),.04)),(-.23,.35,-.74),(.23,.84,-.28),.012,300,lambda p,n:cuero(p,n,(120,36,34),3),None,.6)
    v.pon('caja',lambda p:np.minimum(caja(p,(0,.50,1.055),(.205,.085,.012),.01),np.maximum(np.abs(rep(p[...,1]+.012,.034))-.008,np.maximum(caja2(p[...,0],p[...,1]-.50,.205,.082,.02),np.abs(p[...,2]-1.072)-.014))),(-.24,.39,1.02),(.24,.61,1.11),.009,420,lambda p,n:mezcla(*lleno(p,C(24,24,26),.2),p[...,2]>1.07,C(214,216,218),.9),None,.9,ao=.02)
    # bastidor de tubo azul, dirección, volante, bocina de pera y banderín
    for s in(1,-1): T([(s*.27,.31,-.66),(s*.27,.31,.10),(s*.16,.33,.45),(s*.16,.36,.70)],.018); T([(s*.36,.36,-.32),(s*.36,.62,-.36)],.014)
    for z in(ZD,ZT): T([(-VIA,RR,z),(VIA,RR,z)],.014,(.5,.5,.52),.8)
    VO=(0,.985,.10); VE=(0,.55,-.80); T([VO,(0,.66,.42)],.016,(.6,.1,.08)); v.pon('caja',lambda p:volante(p,VO,VE,.17,.012),(-.20,.82,-.04),(.20,1.14,.26),.0085,420,lambda p,n:lleno(p,C(24,24,26),.45),None,.8,ao=.02)
    T([(.30,.82,.26),(.30,.86,.36)],.016,(.8,.64,.24),.9); torno_malla(v,'caja',[(.012,0),(.02,.05),(.055,.12)],(.30,.83,.20),8,(.82,.66,.26),.9); bola_malla(v,'caja',(.30,.83,.19),.036,(.12,.12,.13),6,5,.3)
    T([(-.36,.78,-.92),(-.36,1.75,-1.02)],.006,(.9,.9,.9),l=4); P=[(-.36,1.75,-1.02),(-.36,1.55,-1.0),(-.36,1.64,-1.32)]
    for s in(1,-1): v.malla('caja',[(a+s*.002,b,c) for a,b,c in P],[(s,0,0)]*3,v._orienta(P,[(s,0,0)]*3,[[0,1,2]]),(.95,.45,.08),.1)
    # platos y pedales (giran), y ruedas finas de bici
    T([(-.06,0,0),(.06,0,0)],.018,(.6,.6,.62),.9,pa='platos'); v.aro('platos',(.0,0,0),(1,0,0),.075,.010,(.7,.7,.72),.9,16,5)
    for s in(1,-1): T([(s*.055,0,0),(s*.075,s*.115,0)],.010,(.7,.7,.72),.9,5,'platos')
    caja_malla(v,'pedal',(0,0,0),(.048,.012,.040),(.10,.10,.11),.3)
    rueda_radios(v,'rueda',RR,.045,n=20,ancho=.07,gr=.0035,lados=24)
    MU,BA=manos_volante(VO,VE,.17,.012,.15); J,cab=sentado(0,.545,-.44,MU,[(.1,.36,.2),(-.1,.36,.2)],barra=BA,echado=.10); PE=C(44,54,104)
    civil(v,'caja','cabeza',J,cab,Cara(.78,(220,160,134),(176,172,166),calvo=.45,barba=.95,sonrisa=.25,cejas=1.2),C(44,150,84),PE,(52,44,40),mira=(0,-.04,1),delantal=PE,caras=2500,caras_c=1700,peso=.8,gordo=1.05,ancho=1.10,manga=.85,piernas=False,dibujo=lambda q,n,c,g:mezcla(c,g,np.abs(rep(q[...,1],.052))<.008,C(236,240,232),.05))
    pierna_suelta(v,'p',PE,(46,40,36))
    o=lambda c:(lambda q:q+np.array(c)*E); PL=(0,.42,.36)
    H=[(s*.10,.535,-.40) for s in(1,-1)]
    v.guarda(lejos=2200,poses={'cabeza':o(cab),'rueda':[o((s*VIA,RR,z)) for z in(ZD,ZT) for s in(1,-1)],'platos':o(PL),'pedal':[],'p_muslo':[],'p_pierna':[]}); print('cabeza',[round(float(a)*E,4) for a in cab],'caderas',[[round(a*E,4) for a in h] for h in H],'platos',[round(a*E,4) for a in PL],'rueda',[round(a*E,4) for a in(VIA,RR,ZD,ZT)])
