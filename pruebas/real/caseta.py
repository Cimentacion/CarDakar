#!/usr/bin/env python3
"""La Caseta (diseño propio): un quad con un cobertizo de chapa atornillado encima y su dueño dentro"""
from calle import *
BL=C(222,218,202); RO=C(176,34,30); MAD=C(168,122,76)
RR=.315; VIA,ZD,ZT=.50,.66,-.66; HX=.62; ZA,ZB=.34,-1.22
def techo_y(z): return 1.80+.075*z
PZ0,PZ1=-.60,-.04
def onda_c(t,p=.075,a=.0075): return a*np.sin(t*math.tau/p)
def chozo(p,f=True):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; zc=(ZA+ZB)/2; d=np.maximum(np.maximum(np.abs(x-HX)-.013,np.maximum(z-ZA,ZB-z)),np.maximum(.52-y,y-techo_y(z)))
    t=np.maximum(np.maximum(np.abs(z-ZB)-.013,x-HX),np.maximum(.52-y,y-techo_y(z))); d=np.minimum(d,t); a=np.maximum(np.hypot(np.abs(z+.66)-.0,y-RR)-.40,.5-x); d=res(d,a,.004)
    d=res(d,np.maximum(np.maximum(np.abs(z-(PZ0+PZ1)/2)-(PZ1-PZ0)/2,np.abs(y-1.13)-.56),.3-p[...,0]),.004)          # hueco de la puerta (+x)
    d=res(d,np.maximum(caja2(z+.55,y-1.36,.20,.15,.01),.3+p[...,0]),.004)          # ventanuco al otro lado
    r=np.maximum(np.maximum(np.abs(y-techo_y(z)-.018)-.012,x-HX-.10),np.maximum(z-ZA-.24,ZB-.10-z))
    if f: d=d+onda_c(y,.105)*(1); r=r+onda_c(p[...,0],.085,.012)
    return np.minimum(d,r)
def p_choz(p,n):
    y=p[...,1];z=p[...,2]; c,g=chapa(p,n,BL,.65,.50,.34,3,.5,1.4); c=c*(1-.18*ss(.5,1,np.sin(y*math.tau/.105)))[...,None]; te=y>techo_y(z)-.004; c,g=mezcla(c,g,te,BL*(.80+.3*fbm(p*V(3,1,.4),3,5))[...,None],.42); ox=te*ss(.55,.70,fbm(p*V(4,1,.5),2.4,8)); c,g=mezcla(c,g,ox*.8,C(140,74,42),.08)
    to=(np.hypot(rep(z,.33),rep(y-.1,.30))<.011)&~te; c,g=mezcla(c,g,to,C(90,88,84),.8); at=(z<ZB+.03)&(n[...,2]<-.4); c,g=mezcla(c,g,at*rotulo(-p[...,0],y,'CASA MÓVIL',.120,0,1.22)*ss(.2,.4,fbm(p,16,2)),C(40,60,110),.2); return mezcla(c,g,at*rotulo(-p[...,0],y,'NO LLAMAR AL TIMBRE',.052,0,1.10),C(40,60,110),.2)
def puerta(p,f=True):
    """bisagra en el cero; la hoja va hacia −z"""
    w=PZ1-PZ0; d=np.maximum(np.maximum(np.abs(p[...,0])-.012,np.abs(p[...,2]+w/2)-w/2+.012),np.abs(p[...,1])-.55); d=res(d,np.maximum(caja2(p[...,2]+w/2,p[...,1]-.24,.155,.17,.01),-9.),.003); m=np.maximum(np.abs(caja2(p[...,2]+w/2,p[...,1]-.24,.175,.19,.01))-.018,np.abs(p[...,0])-.022)
    if f: d=d+onda_c(p[...,2],.095)
    d=np.minimum(d,m); return np.minimum(d,cadena(p,[(.02,-.10,-w+.08,.010),(.06,-.08,-w+.08,.010),(.06,.04,-w+.08,.010),(.02,.06,-w+.08,.010)],.004))
def quad(p,f=True):
    e=esp(p); x=e[...,0];y=p[...,1];z=p[...,2]; d=ext(poli(z,y,[(.98,.52),(1.02,.62),(.80,.76),(.30,.82),(-.30,.80),(-1.0,.78),(-1.02,.66),(-.40,.52),(.30,.50)],.04),p[...,0],.22,.06)
    for zz,s in((ZD,1),(ZT,-1)): r=np.hypot(z-zz,y-RR); d=u(d,np.maximum(np.maximum(np.abs(r-.375)-.018,np.abs(x-.44)-.19),np.maximum(.40+.10*np.abs(z-zz)-y,-9.)),.04)
    d=res(d,elip(e,(.235,.655,1.0),(.085,.045,.10)),.01); return surco(d,np.where((z>.5)&(y>.6),x-.13,9.),.006,.007) if f else d
def p_quad(p,n): e=esp(p); c,g=lleno(p,RO,.42); c=c*(.75+.4*fbm(p,5,3))[...,None]; c,g=mezcla(c,g,ss(.45,.65,fbm(p,8,2))*ss(.75,.45,p[...,1])*.8,C(116,90,66),.05); return mezcla(c,g,elip(e,(.235,.655,1.0),(.092,.052,.11))<.0,C(250,244,220),.5)
def mecanica(p):
    e=esp(p); d=caja(p,(0,.47,-.05),(.16,.14,.30),.05); d=np.minimum(d,cil(p,(0,.62,.10),(0,.78,.18),.10,.02)); 
    for zz in(ZD,ZT): d=np.minimum(d,cil(p,(-.46,RR,zz),(.46,RR,zz),.03)); d=np.minimum(d,cadena(e,[(.12,.40,zz-.1*np.sign(zz),.022),(.38,RR,zz,.022)],.0)); d=np.minimum(d,cil(e,(.30,.36,zz),(.20,.66,zz-.06*np.sign(zz)),.032))
    return np.minimum(d,cadena(e,[(.20,.42,.95,.018),(.20,.42,-.9,.018)],.0))
if __name__=='__main__':
    E=1.36; v=Vehiculo('caseta',E,1280); T=lambda pts,r,c=(.09,.09,.10),g=.35,l=6,pa='caja':v.tubo(pa,pts,r,c,g,l)
    v.pon('caja',lambda p:chozo(p,False),(-.76,.48,ZB-.14),(.76,1.93,ZA+.28),.0145,3400,p_choz,chozo,.85,ao=.16)
    v.pon('puerta',lambda p:puerta(p,False),(-.05,-.58,-.60),(.10,.58,.04),.0095,520,lambda p,n:mezcla(*mezcla(*chapa(p,n,BL,.65,.5,.34,6,-.5,.5),np.abs(caja2(p[...,2]+.28,p[...,1]-.24,.175,.19,.01))<.022,MAD,.12),p[...,0]>.026,C(40,40,42),.4),puerta,.9)
    v.pon('caja',lambda p:quad(p,False),(-.68,.36,-1.12),(.68,.88,1.08),.0125,2100,p_quad,quad,.85,ao=.10); v.pon('caja',mecanica,(-.48,.26,-.98),(.48,.80,.98),.013,1100,lambda p,n:mezcla(*pinta_acero(p,n,4),p[...,1]>.62,C(30,30,32),.3),None,.45)
    # listones de madera, parrillas y defensa
    M=(.62,.44,.26)
    for s in(1,-1):
        T([(s*(HX-.03),.60,ZA-.03),(s*(HX-.03),1.80,ZA-.03)],.030,M,.1,4); T([(s*(HX-.03),1.76,ZA-.02),(s*(HX-.03),1.68,ZB+.03)],.026,M,.1,4); T([(s*.24,.56,1.02),(s*.24,.86,1.10),(s*.20,.90,.62)],.017); T([(s*.36,.84,1.08),(s*.36,.86,.50)],.013)
    for y in(.96,1.74): T([(-HX+.03,y,ZA-.02),(HX-.03,y,ZA-.02)],.028,M,.1,4)
    for z in(1.08,.95,.82,.69,.56): T([(-.36,.845,z),(.36,.845,z)],.011)
    T([(-.24,.70,1.08),(.24,.70,1.08)],.017); T([(0,1.05,ZA-.02),(.0,1.70,ZA-.02)],.014,M,.1,4)
    P=[(-HX+.05,1.0,ZA+.0),(HX-.05,1.0,ZA+.0),(HX-.05,1.72,ZA+.0),(-HX+.05,1.72,ZA+.0)]; v.malla('cristal_claro',P,[(0,0,1)]*4,v._orienta(P,[(0,0,1)]*4,[[0,1,2],[0,2,3]]),(.6,.62,.6),.4)
    # trastos: cajón en la parrilla, farolillo dentro, cuerda con calcetines, chimenea de estufa y antena
    v.pon('caja',lambda p:np.maximum(caja(p,(-.02,.93,.80),(.24,.075,.15),.004),-caja(p,(-.02,.96,.80),(.222,.09,.132),.004)),(-.30,.84,.62),(.26,1.03,.98),.010,240,lambda p,n:madera_(p,n),None,.7)
    T([(-.34,1.70,-.95),(-.34,2.14,-.95)],.045,(.32,.31,.30),.5,8); torno_malla(v,'caja',[(.09,2.16),(.02,2.24)],(-.34,0,-.95),8,(.32,.31,.30),.5); torno_malla(v,'luz_farol',[(.03,0),(.055,.03),(.055,.10),(.03,.13)],(0,0,0),8,(1.,.82,.45),.5); T([(.18,1.76,.10),(.18,1.60,.10)],.006)
    T([(.50,1.80,-1.0),(.52,2.55,-1.12)],.005,l=4); T([(-.62,1.62,-1.25),(-.1,1.56,-1.27),(.62,1.62,-1.25)],.005,(.8,.8,.75),l=4)
    for x,co in((-.42,(.80,.20,.18)),(-.30,(.80,.20,.18)),(-.02,(.92,.92,.88)),(.30,(.20,.42,.70))): caja_malla(v,'caja',(x,1.49,-1.27),(.035,.085,.008),co,.05); caja_malla(v,'caja',(x+.025,1.42,-1.27),(.05,.022,.008),co,.05)
    MU,BA=manos_manillar((0,1.03,.20),.017,(0,1,-.25),.27); T([(-.33,1.02,.17),(-.10,1.05,.24),(.10,1.05,.24),(.33,1.02,.17)],.013); T([(0,.80,.30),(0,1.05,.24)],.022)
    J,cab=sentado(0,.90,-.34,MU,[(.27,.50,.12),(-.27,.50,.12)],barra=BA,echado=-.02,abre=.16); civil(v,'caja','cabeza',J,cab,Cara(.68,(216,150,120),(120,86,60),barba=1.,sonrisa=.5,cejas=1.3,melena=.5),C(92,100,112),C(84,96,118),(80,60,44),chaq=C(34,31,31),cuello=C(40,40,44),mas=[(lambda q,f:np.minimum(np.maximum(elip(q,(0,.050,-.010),(.091,.095,.112)),.052-q[...,1]),np.maximum(np.maximum(np.hypot(q[...,0]/1.05,q[...,2]-.075)-.090,np.abs(q[...,1]-.056+.22*np.maximum(q[...,2]-.09,0))-.004),.07-q[...,2])),lambda q,n:tela(q,n,C(190,32,30),4))],caras=2400,caras_c=1600,peso=.75,gordo=.5,hi=(.13,.17,.20))
    pon_rueda(v,'rueda',RR,.235,.155,C(196,194,188),2000,1.,agujeros=0,dibujo='taco')
    o=lambda c:(lambda q:q+np.array(c)*E); v.guarda(lejos=2600,poses={'cabeza':o(cab),'puerta':o((HX,1.13,PZ1)),'luz_farol':o((.18,1.47,.10)),'rueda':[o((s*VIA,RR,z)) for z in(ZD,ZT) for s in(1,-1)]}); print('cabeza',[round(float(a)*E,4) for a in cab])
