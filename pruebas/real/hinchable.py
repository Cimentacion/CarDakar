#!/usr/bin/env python3
"""La Moto de Playa (diseño propio): moto de agua hinchable con un padre de familia, su suegra y el remo"""
from calle import *
AZ=C(34,96,190); AZ2=C(22,64,140)
def pla(x,z,e=0.):
    """planta de la base: ovalada, con la proa más fina"""
    t=np.clip((z+1.18)/2.40,0,1); w=.52*np.sqrt(np.clip(1-np.abs((z+.10)/1.24)**3.0,0,1)); return (np.abs(x)-w)*.75-e if e is not None else w
def base_(p,f=True):
    x,y,z=np.abs(p[...,0]),p[...,1],p[...,2]; ly=.05*ss(.3,1.2,z); d2=pla(x,z); 
    a=np.hypot(np.maximum(d2+.115,0),y-.155-ly)-.115+np.minimum(d2+.115,0)*0; b=np.hypot(np.maximum(d2+.145,0),y-.300-ly)-.095; d=u(a,b,.02); d=np.where(d2<-.115,np.maximum(np.abs(y-.21-ly)-.165,-9.),d)
    if f: d=surco(d,np.where(d2>-.16,y-.232-ly,9.),.012,.012); d=d-.004*(fbm(p*V(1,1,1),7,2)-.5); d=np.where((d2>-.22)&(d2<-.10)&(y>.3),surco(d,d2+.165,.006,.005),d)
    return d
def arriba(p,f=True):
    """morro y asiento, hinchados"""
    x,y,z=p[...,0],p[...,1],p[...,2]; d=elip(p,(0,.42,.52),(.30,.40,.52)); d=u(d,elip(p,(0,.36,-.32),(.235,.30,.62)),.10); d=u(d,elip(p,(0,.60,-.86),(.21,.19,.13)),.07); d=np.maximum(d,.25-y)
    if f: d=np.where(y<.42,bulto(d,y-.335,.03,.016),d); d=surco(d,np.where(z>.05,np.abs(x)-.13-.10*(z-.1),9.),.007,.007); d=surco(d,np.where((z<.05)&(z>-.75),rep(z+.06,.20),9.),.012,.010); d=d-.004*(fbm(p,9,4)-.5)
    return d
def vinilo(p,n,col,s=0): c,g=lleno(p,col,.475); a=fbm(p,3,s); return c*(.88+.22*a)[...,None],g
def p_base(p,n):
    x=np.abs(p[...,0]);z=p[...,2];y=p[...,1]; c,g=vinilo(p,n,AZ,2); ly=.05*ss(.3,1.2,z); c,g=mezcla(c,g,(y<.225+ly),AZ2,.46); d2=pla(x,z); c,g=mezcla(c,g,(np.abs(y-.275-ly)<.012)&(d2>-.12),C(246,246,246),.46); rx=np.where(p[...,0]>0,-z,z); sg=np.where(p[...,0]>0,-1,1); c,g=mezcla(c,g,(np.abs(n[...,0])>.45)*rotulo(rx,y,'TIBURÓN 2000',.105,sg*-.1*0,.150)*(d2>-.08),C(250,226,70),.46); return c,g
def p_arr(p,n):
    x=np.abs(p[...,0]);z=p[...,2];y=p[...,1]; c,g=vinilo(p,n,AZ,5); c,g=mezcla(c,g,(z<.08)&(y>.52)&(x<.20),C(232,236,240),.46); k=(z>.30)&(x>.10); o=np.hypot((z-.78),(y-.52)*1.0); c,g=mezcla(c,g,k&(o<.060),C(250,250,250),.47); c,g=mezcla(c,g,k&(np.hypot(z-.795,y-.515)<.030),C(16,16,20),.47); bo=np.maximum(np.abs(y-.375+.05*np.sin((z-.55)*4)),np.abs(z-.74)-.24)-.030; c,g=mezcla(c,g,(z>.3)&(bo<0),C(200,30,40),.47); return mezcla(c,g,(z>.3)&(bo<0)&(np.abs(rep(z+.35*(y-.375)*0,.052))<.020-.6*np.abs(y-.375+.05*np.sin((z-.55)*4)+.0)),C(252,252,252),.47)
def manguitos(P_,k): h,c_=V(*P_.j['ho'][k]),V(*P_.j['co'][k]); a=h+(c_-h)*F(.45); b=h+(c_-h)*F(.88); return tuple(a),tuple(b)
def banista(v,parte,cp,J,cab,cara,ban,mujer=False,mas=None,gordo=.5,ancho=1.,caras=2600,caras_c=1500,hi=(.13,.16,.17),peso=.75,dib=None,mira=(0,0,1),mang=None):
    P_=Persona(J,cara,cab,mira,(0,1,.02),ancho,gordo,.35 if mujer else 0.); A=Ropa()
    def bann(p,f):
        if mujer:
            q=loc(p,P_.bp); x=np.abs(q[...,0]); d=u(P_.tronco(p,.008),P_.cadera(p,.010),.04); d=np.maximum(d,np.where(x<.095,np.where(x>.060,q[...,1]-.20,q[...,1]-.045-.4*np.maximum(x-.02,0)),q[...,1]-.03)); fa=loc(p,P_.bq); return np.minimum(d,np.maximum(P_.cadera(p,.030),np.abs(fa[...,1]+.02)-.035))
        d=P_.cadera(p,.018)
        for k in(0,1): d=u(d,P_.pernera(p,k,.78,.026),.035)
        return d-(caida(p,.007,22,5) if f else 0)
    A.pon(bann,lambda p,n:dib(p,n) if dib else tela(p,n,ban,6))
    if mang is not None: A.pon(lambda p,f:np.minimum(*[(lambda a,b:caps(p,a,b,.062)-.004*np.cos(p[...,1]*0))(*manguitos(P_,k)) for k in(0,1)]),lambda p,n:vinilo(p,n,mang,3))
    def carne(p,f):
        d=P_.tronco(p,.0); r=loc(p,P_.bq); d=u(d,P_.cadera(p,-.004),.05)
        if gordo>.5: d=u(d,elip(r,(0,.115,.095),(.165,.145,.150)),.05)
        for k in(0,1): d=u(d,P_.manga(p,k,2.,.004),.03); d=u(d,P_.mano(p,k),.014); d=u(d,P_.pernera(p,k,2.,.002),.03); to=V(*J['to'][k]); pi=V(*J['pie'][k]); pi=pi/np.linalg.norm(pi); d=u(d,caps(p,tuple(to+V(0,-.03,-.02)),tuple(to+V(0,-.03,0)+pi*.15),.034,.028),.02)
        return d
    A.pon(carne,P_.piel); P=np.array([c for k in('ho','co','mu','ca','ro','to') for c in J[k]]+[J['pel'],J['pec'],J['cue']]); v.pon(parte,A.campo(False),tuple(P.min(0)-.17),tuple(P.max(0)+V(.17,.12,.20)),.0115,caras,A.pinta,A.campo(),peso,ao=.07); P_.pon_cabeza(v,cp,caras_c,peso*1.8,mas=mas,hi=hi); return P_
if __name__=='__main__':
    E=1.45; v=Vehiculo('hinchable',E,1280); T=lambda pts,r,c=(.10,.10,.11),g=.4,l=6,pa='caja':v.tubo(pa,pts,r,c,g,l)
    v.pon('caja',lambda p:base_(p,False),(-.60,.02,-1.50),(.60,.48,1.33),.0145,1900,p_base,base_,.95,ao=.12); v.pon('caja',lambda p:arriba(p,False),(-.36,.24,-1.04),(.36,.86,1.08),.0125,1900,p_arr,arriba,1.05,ao=.10)
    v.pon('caja',lambda p:np.minimum(u(cil(p,(0,.76,.44),(0,.86,.40),.085,.03),caja(gira(p,'x',.35,(0,.9,.38)),(0,.90,.38),(.065,.035,.10),.03),.03),cadena(esp(p),[(.03,.90,.37,.020),(.16,.93,.34,.018),(.30,.92,.28,.018)],.01)),(-.34,.72,.20),(.34,.99,.54),.009,520,lambda p,n:lleno(p,C(24,24,27),.35),None,.8)
    # válvula, asas y el motorcillo de popa con su hélice
    T([(.14,.70,-.90),(.17,.76,-.94)],.026,(.95,.95,.95),.4,8); T([(0,.24,-1.36),(0,.16,-1.60)],.060,(.08,.08,.09),.4,8); T([(0,.33,-1.38),(0,.31,-1.56)],.035,(.85,.35,.08),.4,7)
    for s in(1,-1): T([(s*.40,.40,.10),(s*.44,.46,.05),(s*.44,.46,-.12),(s*.40,.40,-.17)],.014,(.95,.95,.95),.3)
    for k in range(3):
        a=k*2.094; P=[(0,0,0),(.11*math.cos(a),.11*math.sin(a),.02),(.10*math.cos(a+.55),.10*math.sin(a+.55),-.02)]
        for s in(1,-1): v.malla('helice',P,[(0,0,s)]*3,v._orienta(P,[(0,0,s)]*3,[[0,1,2]]),(.9,.4,.1),.4)
    MU,BA=manos_manillar((0,.925,.28),.018,(0,1,-.2),.235); J,cab=sentado(0,.655,-.14,MU,[(.27,.40,.28),(-.27,.40,.28)],barra=BA,echado=.0,abre=.20,pie=(.0,-.12,1))
    fl=lambda p,n:(lambda c,g:mezcla(c,g,np.hypot(rep(p[...,0]+p[...,2]*.2,.075),rep(p[...,1]+p[...,2]*.8,.075))<.022,C(255,240,120),.1))(*tela(p,n,C(230,60,40),3))
    gaf=lambda q,f:np.minimum(np.maximum(caja(q,(0,.068,.092),(.062,.030,.020),.018),-9.),np.maximum(elip(q,(0,.036,-.014),(.087,.103,.108)),np.abs(q[...,1]-.068)-.010))
    tub=lambda q,f:cadena(q,[(.090,-.02,.02,.010),(.094,.08,.0,.010),(.088,.20,-.03,.010)],.005)
    banista(v,'caja','cabeza',J,cab,Cara(.6,(236,164,138),(70,46,30),calvo=.7,barba=.5,sonrisa=1.4,dientes=1.,cejas=1.2),C(230,60,40),gordo=1.2,ancho=1.08,mas=[(gaf,lambda q,n:mezcla(*lleno(q,C(20,120,190),.47),q[...,2]<.075,C(240,200,30),.3)),(tub,lambda q,n:mezcla(*lleno(q,C(250,120,30),.4),q[...,1]>.16,C(20,20,20),.3))],dib=fl,mang=C(250,122,24),hi=(.13,.24,.17))
    J,c1=sentado(0,.70,-.60,[(.32,.98,-.30),(.14,1.20,-.22)],[(.33,.40,-.12),(-.33,.40,-.12)],abre=.24,pie=(0,-.12,1),man=[((-.3,.35,.6),(-1,0,0),2.6,.04),((.3,.3,.6),(1,0,0),2.6,.04)])
    banista(v,'caja','cab_1',J,c1,Cara(.95,(230,174,150),(210,206,200),mujer=1.,sonrisa=1.,labios=(196,40,50),dientes=.5),C(150,40,130),mujer=True,gordo=.95,ancho=1.0,dib=lambda p,n:mezcla(*tela(p,n,C(150,36,120),3),np.hypot(rep(p[...,0],.06),rep(p[...,1]+p[...,2]*.7,.06))<.012,C(255,255,255),.05),mas=[(lambda q,f:np.maximum(elip(q,(0,.036,-.014),(.088,.104,.110))-(.008*np.clip(np.sin(np.arctan2(q[...,0],q[...,2]+.014)*7)*np.sin(q[...,1]*60),0,1) if f else 0),.028-q[...,1]-.30*np.minimum(q[...,2],.03)*0-.4*np.maximum(-q[...,2],0)*0),lambda q,n:mezcla(*lleno(q,C(250,170,200),.3),np.clip(np.sin(np.arctan2(q[...,0],q[...,2]+.014)*7)*np.sin(q[...,1]*60),0,1)>.5,C(250,250,250),.3))])
    a,b=V(.36,.62,-.52),V(.10,1.62,-.02); e=(b-a)/np.linalg.norm(b-a); T([tuple(a),tuple(b)],.015,(.80,.82,.84),.85)
    for c_,s in((a,-1),(b,1)): v.pon('caja',lambda p,c_=c_,s=s:(lambda q:elip(q,(0,0,0),(.075,.20,.012)))(np.stack([(p-(c_+e*F(s*.17)))@V(0,.447,-.894),(p-(c_+e*F(s*.17)))@e,(p-(c_+e*F(s*.17)))@np.cross(e,V(0,.447,-.894))],-1)),tuple(c_-.30+e*s*.15),tuple(c_+.30+e*s*.15),.010,110,lambda p,n:lleno(p,C(28,28,30),.4),None,.6,ao=.02)
    o=lambda c:(lambda q:q+np.array(c)*E); v.guarda(lejos=2600,poses={'cabeza':o(cab),'cab_1':o(c1),'helice':o((0,.16,-1.63))}); print('cabezas',[[round(float(a)*E,4) for a in c] for c in(cab,c1)])
