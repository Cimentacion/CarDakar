#!/usr/bin/env python3
"""El Acorazado de Bolsillo (diseño propio): una piragua con pinta de buque de guerra, tres torretas que disparan de verdad y un señor remando"""
from piezas_circo import *
GR=C(112,122,130); CUB=C(150,112,74); NEG=C(34,36,40); ROJ=C(128,40,36)
def w_(z): return it(z,[-2.55,-2.2,-1.4,0,1.0,1.9,2.5,2.72],[.16,.30,.40,.43,.40,.27,.10,.01])
def g_(z): return .44+.13*np.clip((z-.4)/2.3,0,1)**1.8+.03*np.clip((-z-1.6),0,1)
def casco(p,f=True):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; t=np.clip((y-.04)/.40,0,1); W=w_(z-.18*(1-t)*np.clip((z-1.2)/1.4,0,1))*(.62+.38*t**.6); d=np.maximum(np.maximum((x-W)*.86,.04+.10*np.clip((z-1.9)/.8,0,1)**2-y),np.maximum(y-g_(z),np.maximum(-2.55-z,z-2.72))); d=np.maximum(d,(z-2.40-.62*(y-.05))*.8)
    d=res(d,np.maximum(np.hypot(x/.27,(z+.32)/.50)-1.,.12-y)*.27,.012); d=u(d,np.maximum(np.abs((np.hypot(x/.27,(z+.32)/.50)-1.)*.27-.012)-.016,np.abs(y-.475)-.040),.01)          # bañera con su brazola
    if f: d=np.where((x>W-.05)&(y<g_(z)-.02),surco(d,np.minimum(np.abs(rep(y,.13)),np.abs(rep(z,.52))),.005,.005),d); d=np.where((y>g_(z)-.02)&(y<.60),surco(d,rep(x,.045),.0035,.004),d); d=np.where(x>W-.05,d-.007*(np.abs(np.hypot(rep(z,.26),y-.33)-.018)<.007)*(np.abs(z)<1.7),d)
    return d
def p_casco(p,n):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; c,g=chapa(p,n,GR,.35,.22,.36,3,.0,.5); la=np.abs(n[...,1])<.8; c,g=mezcla(c,g,(y<.17)&la,chapa(p,n,ROJ,.4,.2,.3,5,0,.4)[0],.3); c,g=mezcla(c,g,(np.abs(y-.185)<.014)&la,NEG,.3); ar=(y>g_(z)-.02)&(n[...,1]>.6)&(y<.60); q=p*V(1,1,.1); c,g=mezcla(c,g,ar,CUB*(.66+.55*fbm(q,24,3))[...,None],.12); c,g=mezcla(c,g,ar*(np.abs(rep(x,.045))<.003),NEG,.1); c,g=mezcla(c,g,ar*(z>2.05),GR*.9,.3)
    rx=np.where(p[...,0]>0,-z,z); sg=np.where(p[...,0]>0,-1,1); c,g=mezcla(c,g,la*rotulo(rx,y,'07',.17,sg*1.92,.36),C(238,238,232),.35); c,g=mezcla(c,g,la*(z<-2.4)*rotulo(-p[...,0],y,'EL TREMENDO',.040,0,.36),C(238,238,232),.35); c,g=mezcla(c,g,la*ss(.60,.75,fbm(p*V(9,.8,9),1.,7))*.5,C(110,70,48),.1); return mezcla(c,g,np.maximum(np.hypot(x/.26,(z+.32)/.49)-1.,.40-y)<0.0,NEG,.15)
def puente(p,f=True):
    """superestructura delante y detrás del que rema"""
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; d=9.
    for y0,h,w,a,b in((.44,.13,.25,.30,1.02),(.57,.12,.19,.36,.86),(.69,.13,.13,.42,.70),(.44,.12,.24,-1.66,-.92),(.56,.10,.17,-1.52,-1.02)): d=np.minimum(d,ext(caja2(x,z-(a+b)/2,w,(b-a)/2,.05),y-y0-h/2,h/2+.01,.008)); d=np.minimum(d,ext(caja2(x,z-(a+b)/2,w+.022,(b-a)/2+.022,.06),y-y0-h,.010,.004))
    d=np.minimum(d,cil(p,(0,.80,.55),(0,.96,.54),.055,.006)); d=np.minimum(d,cil(p,(0,.95,.54),(0,.985,.54),.080,.006)); d=np.minimum(d,cil(p,(0,.60,-1.28),(0,.98,-1.33),.085,.010)); d=np.minimum(d,cil(p,(0,.94,-1.327),(0,.96,-1.33),.093,.004)); d=res(d,cil(p,(0,.92,-1.325),(0,1.1,-1.335),.068,.004),.004)
    if f:
        for y0,h in((.44,.13),(.57,.12),(.69,.13),(.44,.12)): d=np.where((np.abs(y-y0-h*.62)<.016)&(np.abs(n_(p))>-1),d+.010*(np.abs(rep(np.where(np.abs(z-.65)>x*1.0+.30,p[...,0],z),.060))<.019),d)
    return d
def n_(p): return p[...,0]*0
def p_pue(p,n):
    y=p[...,1];z=p[...,2]; c,g=chapa(p,n,GR*1.05,.3,.2,.36,7,.4,.9); k=False; x=np.abs(p[...,0])
    for y0,h in((.44,.13),(.57,.12),(.69,.13)): k=k|((np.abs(y-y0-h*.62)<.015)&(np.abs(n[...,1])<.5))
    c,g=mezcla(c,g,k&(np.abs(rep(np.where(np.abs(n[...,2])>.6,p[...,0],z),.060))<.018)&(y<.84),C(24,32,44),.5); c,g=mezcla(c,g,(y>.90)&(z<-1.2),NEG,.3); return mezcla(c,g,(np.abs(y-.84)<.025)&(z<-1.2),C(196,54,40),.36)
def torreta(p,f=True):
    """cero en su eje; tres cañones hacia +z"""
    e=esp(p); x,y,z=e[...,0],p[...,1],p[...,2]; d=cil(p,(0,-.10,0),(0,.02,0),.125,.008); d=np.minimum(d,ext(poli(z,y,[(-.19,.02),(.13,.02),(.17,.05),(.12,.125),(-.19,.135)],.01),p[...,0],.150-.035*np.clip(z/.17,0,1),.02)); 
    for xx in(0,.080): d=np.minimum(d,cadena(e,[(xx,.075,.12,.024),(xx,.085,.24,.017),(xx,.105,.55,.013)],.004)); d=np.minimum(d,cil(e,(xx,.104,.53),(xx,.108,.585),.018,.004))
    d=np.minimum(d,cil(p,(-.165,.10,-.10),(.165,.10,-.10),.020,.005)); return d
def pala(p,f=True):
    """pala doble: eje x, cero en el centro"""
    x=p[...,0]; s=np.sign(x); a=np.abs(x); d=np.maximum(np.hypot(p[...,1],p[...,2])-.0155,a-.86); q=np.stack([a,p[...,1],p[...,2]],-1); bl=np.maximum(np.hypot((a-1.03)/.215,p[...,2]/.090)-1.,-9.)*.09; bl=np.maximum(bl,np.abs(p[...,1]+.020*((p[...,2]/.09)**2))-.007); return np.minimum(d,bl)
from persona import _codo
def _codo_(a,b,s): return _codo(a,b,.27,.30,(s*.7,-1,-.35))
E_=1.42; CAD=(0,.245,-.42)
def pose(): return sentado(0,0,0,[(.30,.30,.36),(-.30,.30,.36)],[(.10,-.10,.80),(-.10,-.10,.80)],echado=-.04,muslo=.43,pierna=.44)
if __name__=='__main__':
    E=E_; v=Vehiculo('acorazado',E,1408); f0=lambda f:(lambda p:f(p,False)); T=lambda pa,pts,r,c=(.44,.48,.52),g=.4,l=5:v.tubo(pa,pts,r,c,g,l)
    v.pon('caja',f0(casco),(-.48,.0,-2.60),(.48,.64,2.80),.0165,3200,p_casco,casco,.95,ao=.07); v.pon('caja',f0(puente),(-.30,.40,-1.72),(.30,1.04,1.10),.0105,2600,p_pue,puente,1.15,ao=.06)
    v.pon('torreta',torreta,(-.20,-.12,-.22),(.20,.17,.62),.0088,1000,lambda p,n:mezcla(*chapa(p,n,GR,.3,.2,.38,9,-.1,.1),p[...,2]>.545,NEG,.4),None,1.2,ao=.04)
    # mástiles, antenas, antiaéreos y barandilla
    T('caja',[(0,.98,.55),(0,1.42,.50)],[.018,.008]); T('caja',[(-.13,1.22,.525),(.13,1.22,.525)],.008); T('caja',[(-.08,1.32,.515),(.08,1.32,.515)],.006); T('caja',[(0,.66,-1.06),(0,1.30,-1.02)],[.014,.006]); T('caja',[(0,1.40,.50),(0,.90,2.0),(0,.62,2.55)],.003,(.2,.2,.2),.2,3); T('caja',[(0,1.40,.50),(0,1.26,-1.02),(0,.70,-2.3)],.003,(.2,.2,.2),.2,3)
    for s in(1,-1):
        for z in(.42,.80,-1.10,-1.45): torno_malla(v,'caja',[(.034,0),(.038,.03),(.022,.055),(0,.06)],(s*.285,.455,z),8,(.42,.47,.51),.4); T('caja',[(s*.285,.49,z),(s*.36,.56,z+.08)],.0065)
        P=[(s*(float(w_(np.float32(z)))-.015),float(g_(np.float32(z))),z) for z in np.arange(-2.45,2.6,.21)]; T('caja',[(a,b+.075,c) for a,b,c in P],.0038,(.7,.72,.74),.5,3); [T('caja',[(a,b,c),(a,b+.078,c)],.0038,(.7,.72,.74),.5,3) for a,b,c in P]
        torno_malla(v,'caja',[(.0,0),(.034,.002),(.034,.02),(.0,.05)],(s*.19,.70,.60),8,(.9,.9,.86),.3)
    v.aro('radar',(0,0,0),(0,0,1),.055,.005,(.75,.76,.78),.6,12,4); T('radar',[(-.075,0,0),(.075,0,0)],.006); T('radar',[(0,-.05,0),(0,.05,0)],.006)
    # el señor: de cintura para abajo va fijo
    J,cab=pose(); CARA=Cara(.74,(204,140,112),(150,140,130),barba=.0,bigote=1.,sonrisa=.5,cejas=1.3); P_=Persona(J,CARA,cab,(0,.0,1),(0,1,.02),1.08,.9); KA=C(196,180,142); NA=C(240,110,28)
    L=lambda p:p-V(*CAD)
    def fp(p,f=True):
        q=L(p); d=P_.cadera(q,.014)
        for k in(0,1): d=u(d,P_.pernera(q,k,1.9,.016),.03)
        return d
    v.pon('caja',lambda p:np.maximum(fp(p,False),-.30-p[...,2]*0-.7),(-.30,.05,-.70),(.30,.50,.14),.0135,500,lambda p,n:tela(p,n,C(92,96,74),5),None,.6)
    def tr(p,f=True): return P_.tronco(p,.014)-(caida(p,.006,24,3) if f else 0)
    def cha(p,f=True):
        q=loc(p,P_.bp); d=u(P_.tronco(p,.040),elip(q,(0,-.02,.03),(.19,.20,.15)),.03); br=np.minimum(*[caps(p,tuple(V(*J['ho'][k])*F(1.05)),J['co'][k],.092,.08) for k in(0,1)]); d=np.maximum(np.maximum(d,-br),np.maximum(q[...,1]-.155+.5*np.maximum(.05-np.abs(q[...,0]),0)*-1.,-.26-q[...,1])); d=np.maximum(d,-(np.maximum(np.abs(q[...,0])-.055,.10-q[...,1]))*(q[...,2]>0)-9.*(q[...,2]<=0)) if False else d
        if f: d=np.where(q[...,2]>0,surco(d,q[...,0],.006,.012),d); d=surco(d,rep(q[...,1]+.02,.088),.008,.010)
        return d
    A=Ropa(); A.pon(tr,lambda p,n:tela(p,n,KA,4)).pon(cha,lambda p,n:(lambda q,c:mezcla(*mezcla(*c,np.abs(q[...,1]+.10)<.014,NEG,.2),(np.abs(np.abs(q[...,0])-.10)<.012),NEG,.2))(loc(p,P_.bp),tela(p,n,NA,5)))
    v.pon('torso',A.campo(False),(-.32,-.10,-.24),(.32,.52,.26),.0115,1500,A.pinta,A.campo(),1.05,ao=.06)
    def gor(q,f=True):
        d=elip(q,(0,.068,-.008),(.098,.088,.114)); d=np.maximum(d,.046-q[...,1]); x,y,z=q[...,0],q[...,1],q[...,2]; vi=ext(np.sqrt((x/1.10)**2+(z-.080)**2)-.082,y-.056+.10*np.maximum(z-.09,0)+x*x*3.4,.004,.002); return u(d,np.maximum(vi,.075-z),.006)
    def p_gor(q,n):
        x,y,z=q[...,0],q[...,1],q[...,2]; c,g=tela(q,n,C(28,34,54),4); c,g=mezcla(c,g,(z>.05)*rotulo(x,y,'EL TREMENDO',.016,0,.112),C(236,196,80),.4); return mezcla(c,g,(z>.05)&(y>.075)&(y<.10)&(np.abs(x)<.045)&(np.abs(np.sin(x*110))>.55),C(236,196,80),.4)
    def gaf(q,f=True): e=esp(q); r=np.hypot((e[...,0]-.034)/1.15,q[...,1]-.0); a=np.maximum(np.abs(r-.021)-.0022,np.abs(q[...,2]-.094+.25*np.maximum(e[...,0]-.034,0))-.003); return np.minimum(a,np.minimum(caps(q,(-.012,.004,.100),(.012,.004,.100),.0022),caps(e,(.057,.004,.086),(.083,.006,-.01),.0024)))
    P_.pon_cabeza(v,'cabeza',2600,1.6,.0056,mas=[(gor,p_gor),(gaf,lambda q,n:lleno(q,C(60,50,44),.5))],hi=(.14,.20,.19))
    v.pon('brazo',lambda p:u(caps(p,(0,.0,0),(0,-.27,0),.068,.058),elip(p,(0,-.0,0),(.078,.080,.078)),.02),(-.11,-.36,-.11),(.11,.12,.11),.0115,220,lambda p,n:mezcla(*tela(p,n,KA,6),p[...,1]<-.285,C(206,150,122),.2),None,.8,ao=.04)
    pp=lambda p,n:(lambda c,g:(c*(.88+.2*fbm(p,16,2))[...,None],g))(*lleno(p,C(204,146,118),.2)); v.pon('ante',lambda p:np.minimum(u(caps(p,(0,0,0),(0,-.265,0),.047,.031),agarre(p,(0,-.335,-.034),(1,0,0),(0,0,1),.0165),.016),caps(p,(0,-.225,0),(0,-.245,0),.040)),(-.08,-.42,-.12),(.08,.08,.10),.0085,420,lambda p,n:mezcla(*pp(p,n),caps(p,(0,-.225,0),(0,-.245,0),.040)<.002,C(30,30,34),.4),None,1.,ao=.03)
    v.pon('pala',pala,(-1.27,-.05,-.11),(1.27,.03,.11),.0105,800,lambda p,n:mezcla(*mezcla(*lleno(p,C(24,25,28),.42),np.abs(p[...,0])>.80,C(232,206,120),.40),(np.abs(np.abs(p[...,0])-1.18)<.03),C(214,60,36),.4),None,.9,ao=.03)
    o=lambda *c:(lambda q:q+np.array(c)*E); C_=np.array(CAD); PT=[(0,.57,1.30),(0,.70+.0,1.02+.0),(0,.55,-1.90)]
    PT=[(0,.545,1.62),(0,.66,1.12),(0,.555,-2.02)]
    v.pon('caja',lambda p:np.minimum(cil(p,(0,.42,1.12),(0,.60,1.12),.135,.01),cil(p,(0,.40,-2.02),(0,.47,-2.02),.13,.01)),(-.15,.36,-2.18),(.15,.62,1.28),.0115,220,lambda p,n:chapa(p,n,GR,.3,.2,.36,7,.4,.9),None,.6) if False else [torno_malla(v,'caja',[(.135,-.18),(.135,0),(.0,.0)],(0,y-.06,z),14,(.43,.47,.51),.36) for _,y,z in PT]
    PS={'torso':o(*C_),'cabeza':o(*(C_+np.array(cab))),'torreta':[o(*PT[0]),o(*PT[1]),(lambda q:(q*[-1,1,-1]+np.array(PT[2])*E,lambda n:n*[-1,1,-1]))],'radar':o(0,1.10,.53),'pala':o(0,.68,.02),'brazo':[],'ante':[]}
    # para la de lejos, los brazos ya cogidos a la pala
    def hueso(a,b):
        a,b=np.array(a),np.array(b); y=(a-b)/np.linalg.norm(a-b); x=np.cross(y,[0,0,1.]); x/=np.linalg.norm(x); z=np.cross(x,y); R=np.stack([x,y,z],1); return lambda q:(q@R.T+a*E,lambda n:n@R.T)
    for k,s in((0,1),(1,-1)):
        h=C_+np.array(J['ho'][k]); m=C_+np.array([s*.36,.40,.36]); c_=np.array(_codo_(h,m,s)); PS['brazo'].append(hueso(h,c_)); PS['ante'].append(hueso(c_,m))
    v.guarda(lejos=3000,poses=PS); print('hombros',J['ho'],'cab',cab,'TORRETAS',np.round(np.array(PT)*E,4),'radar',1.10*E,.53*E)
