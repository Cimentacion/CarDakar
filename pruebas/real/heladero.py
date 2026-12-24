#!/usr/bin/env python3
"""El Polo Norte (diseño propio): carrito de helados con sombrilla, un pingüino en la nevera y el heladero corriendo detrás"""
from calle import *
AZ=C(30,120,206); CL=C(150,214,244); BL=C(246,248,250); HX,Y0,Y1,Z0,Z1=.40,.30,.92,-.62,.62; RR=.115; VIA,ZZ=.36,.44
def mar(a,b,s=0.):
    """agua de piscina con sus reflejos"""
    w=np.abs(np.sin(a*17+3.0*np.sin(b*13+s)))*np.abs(np.sin(b*19+2.6*np.sin(a*15+1.3+s))); return ss(.62,.90,w)
def arcon(p,f=True):
    z=p[...,2];y=p[...,1]; d=caja(p,(0,(Y0+Y1)/2-.02,0),(HX,(Y1-Y0)/2-.02,Z1),.030); ta=caja(p,(0,Y1,0),(HX+.025,.040,Z1+.025),.020); d=u(d,ta,.006); d=res(d,np.maximum(caja2(p[...,0],z-.30,.27,.20,.03),Y1-.14-y),.008)          # hueco del pingüino
    d=np.minimum(d,caja(p,(.0,Y1+.045,-.10),(.29,.012,.17),.012)); d=np.minimum(d,cadena(p,[(-.08,Y1+.055,-.10,.012),(-.08,Y1+.09,-.10,.012),(.08,Y1+.09,-.10,.012),(.08,Y1+.055,-.10,.012)],.008)); return d
def p_arc(p,n):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; la=(x>HX-.03)&(np.abs(n[...,0])>.6)&(y<Y1-.05); fr=(np.abs(z)>Z1-.03)&(np.abs(n[...,2])>.6)&(y<Y1-.05); a=np.where(la,np.where(p[...,0]>0,-z,z),np.where(z>0,p[...,0],-p[...,0])); c,g=lleno(p,C(206,208,210),.8); c=c*(.86+.2*fbm(p*V(1,6,1),7,2))[...,None]; k=la|fr; ag=AZ*(.75+.5*fbm(p,3,5))[...,None]; w=mar(a,y); c=np.where(k[...,None],ag+(CL*1.05-ag)*w[...,None]*.8,c); g=np.where(k,.47,g)
    # óvalo de la marca y un polo con su mordisco
    cx=np.where(la,-.20,0.); u_=a-cx; ov=np.hypot(u_/1.75,y-.63)-.150; c,g=mezcla(c,g,k&(ov<0),BL,.47); c,g=mezcla(c,g,k&(np.abs(ov+.014)<.007),C(20,70,160),.47); c,g=mezcla(c,g,k*rotulo(u_,y,'POLO',.105,0,.680),C(214,30,46),.47); c,g=mezcla(c,g,k*rotulo(u_,y,'NORTE',.085,0,.575),C(20,70,160),.47)
    px,py=a-.36,y-.60; ca_=np.cos(-.28);sa_=np.sin(-.28); qx,qy=px*ca_-py*sa_,px*sa_+py*ca_; po=np.minimum(caja2(qx,qy-.02,.085,.145,.075),caja2(qx,qy+.06,.085,.07,.02)); pa=caja2(qx,qy+.20,.018,.075,.016); mo=np.minimum(np.hypot(qx-.075,qy-.135)-.045,np.hypot(qx-.030,qy-.170)-.030)
    c,g=mezcla(c,g,la&(np.minimum(po,pa)<.014),BL,.47); c,g=mezcla(c,g,la&(pa<0),C(216,170,110),.3); c,g=mezcla(c,g,la&(po<0),np.where((qy>.045)[...,None],C(226,40,60),np.where((qy>-.04)[...,None],C(252,246,236),C(40,110,210))),.47); c,g=mezcla(c,g,la&(mo<0)&(po<.014),BL,.47)
    c,g=mezcla(c,g,(np.maximum(x-.262,np.abs(z-.30)-.192)<0)&(y<Y1+.02)&(y>Y1-.2),np.where((ruido(p,30,3)>.5)[...,None],C(236,246,252),C(170,210,232)),.4); return c,g
def sombrilla(p,f=True):
    x,y,z=p[...,0],p[...,1],p[...,2]; r=np.hypot(x,z); a=np.abs(ang(np.arctan2(x,z)+math.pi/8,8)); R=.92*np.cos(math.pi/8)/np.cos(np.minimum(a,math.pi/8)); h=2.34-.30*(r/.92)**1.8-.035*(1-a/(math.pi/8))*(r/.92)**2; d=np.maximum(np.abs(y-h)-.010,r*np.cos(a)-.92*np.cos(math.pi/8))*.85; vu=np.maximum(np.maximum(np.abs(r*np.cos(a)-.92*np.cos(math.pi/8))-.009,y-h),h-.075-.028*np.abs(np.sin(np.arctan2(x,z)*12))-y); return np.minimum(d,vu)
def p_som(p,n):
    t=np.arctan2(p[...,0],p[...,2])+math.pi/8; k=(np.floor(t/(math.tau/8)+.5)%2)<1; c,g=tela(p,n,C(255,255,255),2); c=np.where(k[...,None],c*C(40,140,220),c*BL); r=np.hypot(p[...,0],p[...,2]); a=ang(t,8); h=.62-r*np.cos(a); q=r*np.sin(a); s=~k&(n[...,1]>.2); 
    return mezcla(c,g,s*rotulo(q,-(r*np.cos(a))+.0,'POLO NORTE',.066,0,-.70),C(20,70,160),.1)
def pinguino(p,f=True):
    """con el cero en la base del cuello"""
    e=esp(p); d=elip(p,(0,-.13,0),(.135,.21,.120)); d=u(d,elip(p,(0,.105,.005),(.092,.100,.095)),.05); d=u(d,caps(e,(.115,.0,0),(.215,-.12,.02),.030,.016),.03); d=np.minimum(d,u(elip(p,(0,.088,.105),(.030,.017,.050)),elip(p,(0,.078,.095),(.024,.012,.040)),.004)); return np.minimum(d,u(elip(e,(.040,.004,.090),(.042,.028,.014)),bola(p,(0,.004,.095),.016),.004))
def p_pin(p,n):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; c,g=lleno(p,C(28,32,44),.4); c=c*(.8+.4*fbm(p,14,3))[...,None]; c,g=mezcla(c,g,(z>.02)&(np.hypot(p[...,0]/.098,(y+.15)/.19)<1),C(246,246,240),.25); c,g=mezcla(c,g,(z>.02)&(np.hypot((x-.036)/.040,(y-.105)/.055)<1),C(246,246,240),.25); c,g=mezcla(c,g,(z>.03)&(np.hypot(x-.036,y-.112)<.016),C(16,16,20),.5); c,g=mezcla(c,g,(z>.03)&(np.hypot(x-.031,y-.118)<.005),C(255,255,255),.5); c,g=mezcla(c,g,(z>.092)&(np.abs(y-.085)<.022)&(x<.032),C(246,150,30),.45); return mezcla(c,g,(np.abs(y-.004)<.034)&(z>.076)&(x<.085),C(214,30,46),.3)
if __name__=='__main__':
    E=1.46; v=Vehiculo('heladero',E,1280); T=lambda pts,r,c=(.90,.91,.92),g=.6,l=6,pa='caja':v.tubo(pa,pts,r,c,g,l)
    v.pon('caja',lambda p:arcon(p,False),(-.46,.24,-.68),(.46,1.06,.68),.0115,1900,p_arc,arcon,1.4,ao=.12)
    v.pon('sombrilla',lambda p:sombrilla(p+V(0,2.0,0)*0+V(0,0,0),False),(-1.0,1.90,-1.0),(1.0,2.40,1.0),.017,900,p_som,sombrilla,.8,ao=.12)
    T([(0,1.0,-.30),(0,2.30,0)],.017) if False else T([(-.30,.95,-.42),(-.30,1.60,-.30),(0,1.9,-.02),(0,2.33,0)],.017,(.86,.87,.89),.85); torno_malla(v,'sombrilla',[(.02,2.33),(.022,2.38),(.001,2.42)],(0,0,0),7,(.86,.20,.24),.4); 
    for k in range(8): a=k*math.tau/8+math.pi/8; T([(0,2.28,0),(.86*math.sin(a),2.045,.86*math.cos(a))],.006,(.8,.81,.83),.8,3,'sombrilla')
    # barandilla blanca, empujadores, ejes y ruedas
    for y in(.36,.62): T([(-.45,y,-.66),(-.45,y,.68),(.45,y,.68),(.45,y,-.66),(-.45,y,-.66)],.014)
    for s in(1,-1):
        for z in(-.60,-.2,.2,.62): T([(s*.45,.30,z),(s*.45,.62,z)],.011)
        T([(s*.40,.62,-.64),(s*.40,1.0,-.86),(s*.30,1.02,-.93)],.017); T([(s*VIA,.30,ZZ),(s*VIA,RR,ZZ)],.018,(.4,.4,.42)); T([(s*VIA,.30,-ZZ),(s*VIA,RR,-ZZ)],.018,(.4,.4,.42))
    T([(-.31,1.02,-.93),(.31,1.02,-.93)],.018,(.12,.12,.13),.3); T([(-.18,.45,.68),(.18,.45,.68)],.012)
    torno_eje(v,'rueda',[(.0,-.03),(.045,-.034),(.06,-.026),(.095,-.030),(RR,-.018),(RR,.018),(.095,.030),(.06,.026),(.045,.034),(.0,.03)],(0,0,0),(1,0,0),14,(.10,.10,.11),.25); torno_eje(v,'rueda',[(.0,-.036),(.052,-.034),(.056,-.027)],(0,0,0),(1,0,0),10,(.30,.55,.85),.45); torno_eje(v,'rueda',[(.056,.027),(.052,.034),(.0,.036)],(0,0,0),(1,0,0),10,(.30,.55,.85),.45)
    # latas, botellas, cucuruchos y la campanilla
    CO=[(.95,.55,.10),(.20,.62,.24),(.90,.86,.20),(.80,.12,.16),(.16,.36,.72),(.96,.96,.98)]
    for k in range(12): x=-.33+.095*(k%4); z=-.38-.085*(k//4); h=.15 if k%3 else .21; torno_malla(v,'caja',[(.030,Y1+.03),(.036,Y1+.05),(.036,Y1+h-.02),(.026,Y1+h)]+([(.012,Y1+h+.03),(.012,Y1+h+.06)] if h>.2 else [])+[(.001,Y1+h+(.06 if h>.2 else 0))],(x,0,z),8,CO[k%6],.6,1,0.,(.95,.95,.96),(Y1+h-.024,Y1+h+.2))
    for k in range(3): torno_malla(v,'caja',[(.004,Y1+.03),(.044,Y1+.18),(.050,Y1+.20),(.030,Y1+.25),(.001,Y1+.26)],(.16+.09*k,0,-.40),8,(.86,.64,.36),.2,1,0.,[(.98,.70,.78),(.99,.96,.86),(.46,.28,.18)][k],(Y1+.19,2.))
    T([(.40,Y1+.02,.0),(.40,Y1+.14,.0)],.010); torno_malla(v,'caja',[(.055,Y1+.12),(.04,Y1+.17),(.012,Y1+.20),(.001,Y1+.20)],(.40,0,0),9,(.90,.72,.24),.92)
    v.pon('pinguino',lambda p:pinguino(p,False),(-.26,-.36,-.16),(.26,.24,.20),.0095,900,p_pin,pinguino,1.6,ao=.04)
    MU,BA=manos_manillar((0,1.02,-.93),.018,(0,1,-.35),.22); J,cab=sentado(0,.94,-1.36,MU,[(.1,.5,-1.5),(-.1,.5,-1.5)],barra=BA,echado=-.20); gor=lambda q,f:np.maximum(np.abs(np.hypot(q[...,0]*1.25,q[...,2]*.80+.004)-.094)-.007,np.abs(q[...,1]-.105+.12*np.abs(q[...,2])*0)-.045)
    civil(v,'caja','cabeza',J,cab,Cara(.35,(230,170,142),(206,150,74),sonrisa=1.2,dientes=1.,cejas=1.1),BL*.98,C(214,222,232),(236,236,236),mira=(0,-.05,1),mas=[(gor,lambda q,n:mezcla(*tela(q,n,BL,4),np.abs(q[...,1]-.085)<.012,C(214,30,46),.1))],caras=1900,caras_c=1600,peso=.8,gordo=.15,piernas=False,hi=(.13,.19,.17),dibujo=lambda q,n,c,g:mezcla(*mezcla(c,g,(q[...,2]>0)&(np.abs(rep(q[...,0]+.03,.06))<.006),CL*.9,.05),(q[...,2]>.03)&(np.maximum(np.abs(q[...,1]-.150)-.026*np.clip(np.abs(q[...,0])/.05+.25,0,1),np.abs(q[...,0])-.055)<0),C(214,30,46),.2))
    pierna_suelta(v,'p',C(214,222,232),(236,236,236))
    o=lambda c:(lambda q:q+np.array(c)*E); H=[(s*.095,.93,-1.34) for s in(1,-1)]
    v.guarda(lejos=2400,poses={'cabeza':o(cab),'pinguino':o((0,1.08,.30)),'rueda':[o((s*VIA,RR,z)) for z in(ZZ,-ZZ) for s in(1,-1)],'p_muslo':[o(h) for h in H],'p_pierna':[o((h[0],h[1]-.43,h[2])) for h in H]}); print('cabeza',[round(float(a)*E,4) for a in cab],'caderas',[round(a*E,4) for a in H[0]],'rueda',[round(a*E,4) for a in(VIA,RR,ZZ)],'pinguino',[round(a*E,3) for a in(0,1.08,.30)])
