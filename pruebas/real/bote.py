#!/usr/bin/env python3
"""El Bocata (diseño propio): barquita de tres metros con el patrón sentado a popa, merendando, y la proa apuntando al cielo"""
from piezas_circo import *
from patera import carne_t,tanga
ROJ=C(196,40,34); AZU=C(30,58,104); BLA=C(238,234,222); MAD=C(156,110,68)
IN=-.30          # lo que se empina
def g_(z): return .55+.16*np.clip((z-.2)/1.5,0,1)**2+.05*np.clip(-z-.6,0,1)
def w_(z): return it(z,[-1.15,-.7,0,.6,1.1,1.5,1.68],[.50,.60,.66,.60,.40,.13,.02])
def lado(p):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; t=np.clip((y-.06)/(g_(z)-.06),0,1); W=w_(z)*(.60+.40*t**.8); return np.maximum(x-W,z-1.44-.24*t)*.88
def barca(p,f=True):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; l=lado(p); d=np.maximum(np.maximum(l,.06+.10*np.clip((z-.7)/.9,0,1)**2-y),np.maximum(y-g_(z),-1.15-z)); d=res(d,np.maximum(np.maximum(l+.050,.12-y),-1.09-z),.006); r=np.maximum(np.abs(l+.018)-.045,np.abs(y-g_(z))-.026); r=np.maximum(r,-1.19-z); d=np.minimum(d,r); d=np.minimum(d,np.maximum(np.maximum(x-.045,np.abs(z-1.47-.24*np.clip((y-.06)/.7,0,1.2)*1.)-.060),np.maximum(y-.92,.10-y))); d=np.minimum(d,np.maximum(np.maximum(x-.03,np.abs(y-.045)-.035),np.abs(z)-1.2))
    for zz in(-.78,.42): d=np.minimum(d,np.maximum(np.maximum(np.abs(y-.40)-.022,np.abs(z-zz)-.14),l+.03))
    for zz in np.arange(-.95,1.3,.36): d=np.minimum(d,np.maximum(np.maximum(np.abs(z-zz)-.018,np.abs(l+.055)-.022),np.maximum(y-g_(z)+.02,.10-y)))
    if f: d=np.where(l>-.04,surco(d,rep(y-.02,.155),.005,.007),d); d=np.where((np.abs(y-g_(z))<.03),d-.006*(np.abs(rep(z,.30))<.012),d)
    return d
def madera(p,n,col,s=0): q=p*V(1,1,.08); a=fbm(q,24,s,3); c,g=lleno(p,col,.20); return c*(.58+.55*a+.28*fbm(p,2.4,s+1))[...,None],g
def p_barca(p,n):
    y=p[...,1];z=p[...,2]; l=lado(p); fu=l>-.030; c,g=madera(p,n,MAD,3); T=lambda col:(np.broadcast_to(col,p.shape)*(.82+.30*fbm(p*V(1,1,.2),8,4))[...,None]); de=ss(.62,.68,fbm(p*V(1,2,.5),7,9)*.6+fbm(p,21,3)*.4); re=np.abs(y-g_(z))<.032; c,g=mezcla(c,g,fu*(1-de)*(~re),T(ROJ),.36); c,g=mezcla(c,g,fu*(y<.27)*(1-de),T(AZU),.34); c,g=mezcla(c,g,fu*(np.abs(y-.285)<.014)*(1-de),T(BLA),.34); c,g=mezcla(c,g,re&(l>-.07)&(l<.05),T(BLA)*(1-.3*de)[...,None],.34)
    rx=np.where(p[...,0]>0,-z,z); sg=np.where(p[...,0]>0,-1,1); c,g=mezcla(c,g,fu*(np.abs(n[...,0])>.4)*rotulo(rx,y,'EL BOCATA',.115,sg*.55,.41)*ss(.72,.55,fbm(p,16,5)),BLA,.34); return mezcla(c,g,(~fu)*(y<.20)*ss(.4,.7,fbm(p,4,8))*.5,C(74,58,42),.4)
# el patrón
TP=dict(piel=(214,150,118),gordo=1.5,ancho=1.22,tan=C(34,110,170),pelos=.5)
def pose_():
    J,cab=sentado(0,0,0,[(.30,.30,.40),(-.26,.20,.36)],[(.17,-.30,.64),(-.17,-.30,.64)],echado=.22,hombro=.205,abre=.18,muslo=.42,pierna=.43,pie=(0,.2,1)); J['mira']=(0,.05,1); return J,cab
def carne(P_,p,J,f=True):
    r=loc(p,P_.bq); q=loc(p,P_.bp); e=esp(q); er=esp(r); d=P_.tronco(p,.018); d=u(d,elip(r,(0,.120,.105),(.245,.200,.215)),.06); d=u(d,elip(r,(0,.02,.13),(.225,.115,.165)),.05); d=u(d,elip(e,(.098,-.045,.108),(.092,.072,.062)),.03); d=u(d,elip(er,(.215,.10,-.01),(.075,.10,.115)),.05); d=u(d,elip(q,(0,.20,-.02),(.115,.07,.09)),.05); d=res(d,bola(r,(0,.115,.322),.015),.012)
    d=u(d,P_.cadera(p,.035),.05)
    for k in(0,1): d=u(d,P_.pernera(p,k,2.,.012,(.112,.075,.068,.046)),.035); to=V(*J['to'][k]); d=u(d,u(caps(p,tuple(to+V(0,-.035,-.03)),tuple(to+V(0,-.02,.10)),.036,.030),elip(p,tuple(to+V(0,-.02,.150)),(.046,.026,.045)),.02),.02)
    if f: d=np.where((r[...,2]>.0),d+.010*np.exp(-((r[...,1]-.012-.10*np.abs(r[...,0]))/.012)**2)*(np.abs(r[...,0])<.22),d)
    return d
def ban(P_,p,J,f=True):
    r=loc(p,P_.bq); d=P_.cadera(p,.050); d=u(d,elip(r,(0,.0,.10),(.215,.095,.15)),.04)
    for k in(0,1): d=u(d,P_.pernera(p,k,.62,.030,(.115,.085,.07,.05)),.035)
    d=np.maximum(d,r[...,1]-.045+.10*np.clip(r[...,2],0,.3)); return d-(caida(p,.010,24,5) if f else 0)
if __name__=='__main__':
    E=1.34; v=Vehiculo('bote',E,1280); f0=lambda f:(lambda p:f(p,False)); T=lambda pa,pts,r,c=(.5,.34,.2),g=.2,l=6:v.tubo(pa,pts,r,c,g,l)
    v.pon('caja',f0(barca),(-.74,.0,-1.24),(.74,1.0,1.95),.0165,3400,p_barca,barca,1.0,ao=.10)
    J,cab=pose_(); CA=Cara(.55,TP['piel'],(60,44,34),calvo=.9,barba=.75,sonrisa=.3,cejas=1.2,pomulos=1.3); P_=Persona(J,CA,cab,(0,-.02,1),(0,1,.02),TP['ancho'],.9); CAD=V(0,.52,-.80); L=lambda p:p-CAD
    A=Ropa(); 
    def piel(p,n):
        c,g=lleno(p,C(*TP['piel']),.26); a=fbm(p,14,2); c=c*(.86+.20*a+.10*fbm(p,3,1))[...,None]; q=loc(p,P_.bp); x=np.abs(q[...,0]);y=q[...,1]; c,g=mezcla(c,g,(np.hypot(x-.105,y+.035)<.018)&(q[...,2]>.06),C(*TP['piel'])*V(.74,.52,.50),.2); c,g=mezcla(c,g,ss(.09,.02,np.hypot(x*.8,y-.01))*(q[...,2]>.05)*ss(.42,.60,ruido(p*V(1,.5,1),210,3))*.55,C(60,46,38),.1); return mezcla(c,g,ss(.05,.20,y)*.35,C(224,120,96),.26)
    def pb(p,n):
        c,g=tela(p,n,C(30,120,178),4); k=np.hypot(rep(p[...,0]+.05*(np.floor(p[...,1]/.10)%2),.13),rep(p[...,1],.10)); t=np.arctan2(rep(p[...,0]+.05*(np.floor(p[...,1]/.10)%2),.13),rep(p[...,1],.10)); return mezcla(c,g,k<.026+.012*np.cos(t*5),C(250,214,80))
    A.pon(lambda p,f:carne(P_,p,J,f),piel).pon(lambda p,f:ban(P_,p,J,f),pb)
    v.pon('patron',A.campo(False),(-.44,-.40,-.34),(.44,.62,.92),.0135,3400,A.pinta,A.campo(),1.0,ao=.09)
    def pan(q,f=True): x,y,z=q[...,0],q[...,1],q[...,2]; d=elip(q,(0,.034,-.014),(.090,.102,.111)); d=np.maximum(d,.050-y+.35*np.minimum(z,.0)); d=np.minimum(d,elip(q,(.0,.015,-.130),(.030,.020,.018))); return np.minimum(d,np.minimum(caps(q,(0,.01,-.135),(.035,-.07,-.165),.012,.018),caps(q,(0,.01,-.135),(-.03,-.06,-.16),.012,.016)))
    def ppan(q,n): c,g=tela(q,n,C(236,234,228),3); a,b=rep(q[...,0]+.3*q[...,1],.036),rep(q[...,1]+q[...,2]*.6,.036); r=np.hypot(a,b); return mezcla(c,g,(np.abs(r-.010)<.0022)|(r<.0035),C(28,34,60))
    def gaf(q,f=True): e=esp(q); return np.minimum(np.maximum(np.abs(elip(q,(0,-.002,-.002),(.092,.12,.110)))-.0045,np.maximum(np.abs(q[...,1]-.003)-.017-.05*0,.02-q[...,2])),caps(e,(.074,.006,.050),(.084,.006,-.01),.004))
    P_.pon_cabeza(v,'cabeza',2800,1.6,.0056,mas=[(pan,ppan),(gaf,lambda q,n:lleno(q,C(20,18,24),.53))],hi=(.14,.18,.19),lo=(-.14,-.185,-.21))
    # brazos: el del bocata va y viene de la boca (hombro en el cero); el otro sujeta el plato
    ho0,ho1=np.array(J['ho'][0]),np.array(J['ho'][1]); B,M_=np.array([.15,-.20,.12]),np.array([.02,-.015,.31])
    # en reposo, el bocata a un palmo de la boca
    boca=np.array(cab)+[.03,-.055,.17]; M_=boca-ho0+np.array([.03,-.085,.02]); from persona import _codo; B=np.array(_codo((0,0,0),M_,.27,.25,(.8,-1,.1)))
    v.pon('brazo',lambda p:u(u(u(caps(p,(0,0,0),tuple(B),.082,.064),caps(p,tuple(B),tuple(M_),.062,.036),.02),elip(p,(0,.0,0),(.095,.09,.095)),.03),agarre(p,tuple(M_+[-.015,.065,.0]),(1,.0,.15),(0,.2,1),.026),.014),tuple(np.minimum(B,M_).clip(max=0)-.14),tuple(np.maximum(B,M_).clip(min=0)+.17),.0105,900,piel_b:=(lambda p,n:(lambda c,g:(c*(.88+.2*fbm(p,14,2))[...,None],g))(*lleno(p,C(*TP['piel']),.26))),None,1.0,ao=.05)
    bc=V(*(M_+[-.03,.075,.012])); ax=V(-1,.0,-.20)/np.float32(math.hypot(1,.2))
    def bocata(p,f=True):
        q=p-bc; t=q@ax; w=q-t[...,None]*ax; y=w[...,1]; z=w@V(.2,0,-1.); r=np.hypot(z*.80,y); d=np.maximum(np.where(np.abs(y)>.012,np.hypot(z*.78,np.abs(y)-.012)-.040,np.abs(z*.78)-.043),np.abs(t+.0)-.155); d=np.maximum(d,-(bola(p,tuple(bc+ax*F(.165)),.034))); d=res(d,bola(p,tuple(bc+ax*F(.150)+V(0,.028,.02)),.024),.004); return d-(.004*(fbm(p,40,3)-.5) if f else 0)
    def p_boc(p,n):
        q=p-bc; y=(q-(q@ax)[...,None]*ax)[...,1]; c,g=lleno(p,C(206,146,74),.16); c=c*(.75+.4*fbm(p,22,3))[...,None]; c,g=mezcla(c,g,np.abs(y)<.013,C(196,52,48),.3); c,g=mezcla(c,g,(np.abs(y-.005)<.005),C(246,226,140),.2); c,g=mezcla(c,g,np.abs(y+.012)<.004,C(88,150,54),.2); return mezcla(c,g,((q@ax)>.115)&(np.abs(y)>.014),C(240,224,184),.05)
    v.pon('brazo',bocata,tuple(bc-V(.20,.08,.10)),tuple(bc+V(.20,.08,.10)),.0075,500,p_boc,None,1.3,ao=.03)
    fl=lambda p,f=True:np.maximum(np.minimum(np.hypot(np.hypot(p[...,1],p[...,2]),np.maximum(np.abs(p[...,0])-.40,0))-.145-(.010*(fbm(p,16,3)-.5) if f else 0),9.),np.abs(p[...,0])-.52)
    v.pon('bocata',lambda p:fl(p,False),(-.60,-.18,-.18),(.60,.18,.18),.020,320,lambda p,n:(lambda c,g:mezcla(*mezcla(*mezcla(c,g,np.abs(p[...,1])<.030,C(196,52,48),.3),np.abs(p[...,1]-.020)<.010,C(246,226,140),.2),np.abs(p[...,1]+.026)<.008,C(88,150,54),.2))(*(lambda c,g:(c*(.70+.45*fbm(p,9,3))[...,None],g))(*lleno(p,C(206,146,74),.16))),fl,.6,ao=.03)
    # brazo del plato: fijo
    Bi=np.array(J['co'][1]); Mi=np.array(J['mu'][1]); v.pon('patron',lambda p:u(u(u(caps(p,tuple(ho1),tuple(Bi),.082,.064),caps(p,tuple(Bi),tuple(Mi),.062,.036),.02),elip(p,tuple(ho1),(.095,.09,.095)),.03),abierta(p,tuple(Mi),(.35,.05,1),(0,1,0),1.05,-1,.5,.10),.014),tuple(np.minimum.reduce([ho1,Bi,Mi])-.13),tuple(np.maximum.reduce([ho1,Bi,Mi])+[.17,.13,.24]),.0105,900,piel_b,None,.9,ao=.05)
    pl=Mi+np.array([.045,.045,.13]); torno_malla(v,'patron',[(.0,.0),(.08,.0),(.135,.022),(.14,.024),(.135,.027),(.08,.008),(0,.006)],tuple(pl),18,(.95,.95,.93),.44)
    for i,(a,b,c_,r) in enumerate([(.03,.03,(.90,.74,.30),.020),(-.04,.02,(.90,.74,.30),.018),(.0,-.05,(.88,.72,.28),.020),(.05,-.03,(.26,.42,.16),.014),(-.05,-.03,(.26,.42,.16),.014)]): bola_malla(v,'patron',(pl[0]+a,pl[1]+.022,pl[2]+b),r,c_,6,4,.3)
    # remos dentro, nevera a proa y sombrilla
    v.pon('caja',lambda p:np.minimum(caja(p,(0,.56,.42),(.19,.135,.13),.03),caja(p,(0,.71,.42),(.197,.025,.138),.012)),(-.24,.40,.24),(.24,.78,.60),.0125,260,lambda p,n:mezcla(*lleno(p,C(40,108,190),.3),p[...,1]>.690,C(240,240,238),.35),None,.6)
    for s in(1,-1): T('caja',[(s*.40,.46,-1.0),(s*.36,.62,1.0)],.017); v.malla('caja',[(s*.36-.05,.615,.95),(s*.36+.05,.615,.95),(s*.35+.055,.65,1.35),(s*.35-.055,.65,1.35)],[(0,1,0)]*4,v._orienta([(s*.36-.05,.615,.95),(s*.36+.05,.615,.95),(s*.35+.055,.65,1.35),(s*.35-.055,.65,1.35)],[(0,1,0)]*4,[[0,1,2],[0,2,3]]),(.62,.44,.27),.2)
    T('caja',[(0,.88,1.74),(0,.95,1.745)],.02,(.7,.7,.7),.8); bola_malla(v,'caja',(0,.965,1.745),.035,(.8,.8,.8),6,4,.85)
    o=lambda *c:(lambda q:q+np.array(c)*E); C_=np.array([0,.52,-.80]); v.guarda(lejos=2600,poses={'patron':o(*C_),'cabeza':o(*(C_+np.array(cab))),'brazo':o(*(C_+ho0)),'bocata':[]}); print('cadera',C_*E,'cab',np.round((C_+np.array(cab))*E,4),'hombro',np.round((C_+ho0)*E,4))
