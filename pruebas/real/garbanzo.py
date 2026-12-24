#!/usr/bin/env python3
"""El Garbanzo (diseño propio): microcoche rojo de tres ruedas; el dueño no cabe y saca la cabeza por el techo"""
from calle import *
RO=C(196,22,26); CR=C(240,226,192); RR=.175; VIA,ZD,ZT=.36,.44,-.47
def W(z,y): return .445-.075*np.clip((y-.66)/.62,0,1)**1.4-.06*np.clip((z-.25)/.5,0,1)**2-.05*np.clip((-z-.35)/.4,0,1)**2
def pf(z,y,r=.05): return poli(z,y,[(.66,.20),(.735,.34),(.715,.56),(.60,.69),(.40,.76),(.31,.82),(.13,1.24),(.05,1.30),(-.42,1.30),(-.56,1.22),(-.68,.72),(-.70,.30),(-.64,.20)],r)
def cuerpo(p,f=True):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; w=W(z,y); o=y_(x-w,pf(z,y),.055); o=u(o,np.maximum(o-.022,np.abs(y-.44)-.012),.008)
    o=u(o,elip(p,(0,.60,.66),(.115,.115,.12)),.035)          # el bulto del faro único
    de=np.maximum(np.maximum(x-w+.026,pf(z,y)+.028),.23-y); d=res(o,de,.006); d=res(d,np.maximum(np.maximum(x-.335,np.abs(z+.16)-.235),1.1-y),.02)          # techo corredizo
    d=res(d,np.maximum(poli(z,y,[(.20,.83),(.055,1.18),(-.30,1.18),(-.30,.83)],.045),.26-x),.008); d=res(d,np.maximum(poli(z,y,[(-.36,.86),(-.36,1.16),(-.47,1.14),(-.545,.88)],.035),.26-x),.008)
    d=res(d,np.maximum(np.maximum(caja2(p[...,0],y-1.02,.315,.165,.07),.10-z),-(pf(z,y)+.08)),.008); d=res(d,np.maximum(caja2(p[...,0],y-1.03,.225,.125,.06),z+.45),.008)
    for zz,xx in((ZD,.24),): d=res(d,np.maximum(np.hypot(z-zz,y-RR)-.225,xx-x),.012); d=u(d,np.maximum(np.abs(np.hypot(z-zz,y-RR)-.232)-.010,np.maximum(np.abs(x-w)-.014,.17-y)),.008)
    d=res(d,np.maximum(np.hypot(z-ZT,y-RR)-.215,x-.11),.01)
    if f:
        d=np.where((x>.28)&(z<.32),surco(d,poli(z,y,[(.27,.27),(.27,.80),(.095,1.225),(-.33,1.225),(-.33,.27)],.05),.006,.007),d); d=np.where((z>.33)&(y<.80),surco(d,caja2(p[...,0],z-.50,.27,.155,.05) if False else 9.,.006,.006),d); d=np.where((z<-.6)&(y<.72),surco(d,caja2(p[...,0],y-.52,.21,.13,.04),.006,.006),d); d=np.where((z<-.6),d+.010*ss(.3,.8,np.abs(np.sin(y*math.pi/.034)))*(x<.15)*(np.abs(y-.53)<.075),d)
    return d
def p_cuerpo(p,n):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; c,g=chapa(p,n,RO,.22,.10,.48,3,.2,.6); c,g=mezcla(c,g,(y>1.225),CR,.42); c,g=mezcla(c,g,(np.abs(y-.44)<.016)&(np.abs(n[...,1])<.8),CR,.45); de=np.maximum(np.maximum(x-W(z,y)+.022,pf(z,y)+.024),.23-y)<0; c,g=mezcla(c,g,de,C(84,78,70)*(.7+.5*fbm(p,6,3))[...,None],.1)
    fa=np.hypot(p[...,0],y-.605); c,g=mezcla(c,g,(z>.72)&(fa<.080),C(255,250,226),.5); c,g=mezcla(c,g,(z>.68)&(np.abs(fa-.086)<.010),C(220,222,224),.92); c,g=mezcla(c,g,(z>.55)&(np.hypot(x-.235,y-.535)<.024),C(246,150,30),.46); c,g=mezcla(c,g,(z<-.6)&(np.hypot(x-.285,y-.60)<.030),C(206,24,20),.48)
    m=(z>.62)&(caja2(p[...,0],y-.335,.19,.045,.01)<0); c,g=mezcla(c,g,m,C(18,18,20),.4); c,g=mezcla(c,g,m*rotulo(p[...,0],y,'GAR 84NZ0',.056,0,.335),C(236,236,232),.4)
    rx=np.where(p[...,0]>0,-z,z); sg=np.where(p[...,0]>0,-1,1); k=(x>.3)*(np.abs(n[...,0])>.6)*(~de); cx=sg*-.02; r=np.hypot(rx-cx,y-.61); c,g=mezcla(c,g,k*(r<.098),CR,.45); c,g=mezcla(c,g,k*(np.abs(r-.086)<.006),RO,.45); q=np.hypot((rx-cx)*1.05,y-.605)-.052-.012*((y>.63)&(np.abs(rx-cx)<.02)); c,g=mezcla(c,g,k*(q<0),C(206,160,90),.4); c,g=mezcla(c,g,k*(q<0)*(np.abs(rx-cx+.012*np.sin((y-.6)*40))<.004),C(140,96,44),.2)
    c,g=mezcla(c,g,(z<-.6)*(n[...,2]<-.5)*rotulo(-p[...,0],y,'GARBANZO 50',.050,0,.735)*(y>.70),CR,.45); return mezcla(c,g,ss(.62,.76,fbm(p,7,9))*ss(.42,.22,y)*.6,C(120,96,70),.08)
if __name__=='__main__':
    E=1.52; v=Vehiculo('garbanzo',E,1280); T=lambda pts,r,c=(.80,.81,.83),g=.9,l=6,pa='caja':v.tubo(pa,pts,r,c,g,l)
    v.pon('caja',lambda p:cuerpo(p,False),(-.50,.14,-.76),(.50,1.36,.84),.0098,6400,p_cuerpo,cuerpo,1.,ao=.09)
    v.pon('caja',lambda p:np.minimum(caja(p,(0,.42,-.20),(.24,.05,.17),.04),caja(gira(p,'x',-.14,(0,.45,-.38)),(0,.62,-.40),(.23,.19,.035),.03)),(-.28,.34,-.52),(.28,.86,.02),.012,260,lambda p,n:cuero(p,n,(60,44,36),3),None,.5)
    # lunas, marco del parabrisas, limpia, retrovisores, asa trasera para moverlo a pulso y tubo de escape de juguete
    P=[(-.315,.86,.302),(.315,.86,.302),(.290,1.18,.166),(-.290,1.18,.166)]; v.malla('cristal_claro',P,[(0,.4,.9)]*4,v._orienta(P,[(0,.4,.9)]*4,[[0,1,2],[0,2,3]]),(.5,.6,.62),.4); T([(0,.84,.325),(.17,1.06,.232)],.007,(.1,.1,.11),.4)
    P=[(-.225,.91,-.655),(.225,.91,-.655),(.205,1.15,-.595),(-.205,1.15,-.595)]; v.malla('cristal_claro',P,[(0,.2,-.95)]*4,v._orienta(P,[(0,.2,-.95)]*4,[[0,1,2],[0,2,3]]),(.5,.6,.62),.4)
    for s in(1,-1): T([(s*.40,.80,.30),(s*.52,.90,.33)],.008); torno_eje(v,'caja',[(.001,.022),(.036,.016),(.050,-.006),(.046,-.010),(.001,-.010)],(s*.535,.93,.33),(0,0,1),9,(.80,.81,.83),.92); T([(s*.42,.70,-.20),(s*.445,.70,-.29)],.010)
    T([(-.13,.86,-.69),(-.13,.86,-.76),(.13,.86,-.76),(.13,.86,-.69)],.013); T([(.24,.24,-.55),(.25,.23,-.80)],.020,(.7,.7,.72),.85,7); T([(-.40,.24,.70),(-.22,.235,.775),(.22,.235,.775),(.40,.24,.70)],.020); T([(-.34,.27,-.72),(.34,.27,-.72)],.018)
    for s in(1,-1): T([(s*VIA,RR,ZD),(0,RR+.03,ZD)],.022,(.15,.15,.16),.35)
    T([(-.07,RR,ZT),(.07,RR,ZT)],.02,(.15,.15,.16),.35)
    # el techo de lona, recogido en acordeón, y la maleta atada detrás
    for k in range(4): T([(-.33,1.335+.012*(k%2),-.42-.035*k),(.33,1.335+.012*(k%2),-.42-.035*k)],.020,(.22,.20,.19),.15,6)
    VO=(0,.86,.16); VE=(0,.6,-.75); T([VO,(0,.60,.40)],.014,(.15,.15,.16),.4); v.pon('caja',lambda p:volante(p,VO,VE,.125,.010),(-.16,.72,.04),(.16,1.0,.28),.0075,320,lambda p,n:lleno(p,C(24,24,26),.45),None,.8,ao=.02)
    pon_rueda(v,'rueda',RR,.10,.110,C(226,218,190),1600,1.1,agujeros=0)
    MU,BA=manos_volante(VO,VE,.125,.010,.15); J,cab=sentado(0,.85,-.24,[MU[0],(-.545,.93,.02)],[(.12,.30,.22),(-.12,.30,.22)],barra=[BA[0],None],man=[((0,-.1,1),(0,-1,0),.6,.08),((-.1,-.4,.9),(-1,0,0),.7,.08)],echado=.02,rod=(0,1,.1),codo=(.9,-.4,-.35))
    bom=lambda q,f:np.minimum(np.maximum(elip(q,(0,.085,-.004),(.098,.098,.116)),.066-q[...,1]),np.maximum(np.hypot(q[...,0]*1.10,q[...,2]-.004)-.158,np.abs(q[...,1]-.068-.028*(q[...,0]/.13)**2)-.0065))
    civil(v,'caja','cabeza',J,cab,Cara(.6,(228,168,142),(120,74,44),bigote=1.4,barba=.1,sonrisa=.35,cejas=1.4),C(238,234,222),C(70,62,54),chaq=C(92,84,60),mira=(0,.0,1),mas=[(bom,lambda q,n:mezcla(*tela(q,n,C(34,32,34),3),(np.abs(q[...,1]-.084)<.012),C(120,24,26),.2))],caras=2200,caras_c=2200,peso=.8,gordo=.15,ancho=.95,hi=(.17,.20,.18))
    o=lambda c:(lambda q:q+np.array(c)*E); v.guarda(lejos=2400,poses={'cabeza':o(cab),'rueda':[o((VIA,RR,ZD)),o((-VIA,RR,ZD)),o((0,RR,ZT))]}); print('cabeza',[round(float(a)*E,4) for a in cab],'rueda',[round(a*E,4) for a in(VIA,RR,ZD,ZT)])
