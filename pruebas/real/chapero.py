#!/usr/bin/env python3
"""El Tejado (diseño propio): coche en punta hecho con las chapas de un cobertizo, con su ventana de casa, su chimenea y un soldador al volante"""
from calle import *
RR=.335; VIA,ZD,ZT=.80,1.32,-1.32; HX=.90
PF=[(2.05,.46),(2.12,.80),(.18,1.66),(.02,1.66),(-2.02,1.08),(-2.06,.46),(-1.0,.36),(1.0,.36)]
def cu(t,p=.082,a=.0095): return a*np.sin(t*math.tau/p)
def perfil(z,y): return poli(z,y,PF,.01)
def hueco_v(z,y): return poli(z,y,[(.98,1.06),(.30,1.40),(-.02,1.44),(-.14,1.04)],.02)
def cuerpo(p,f=True):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; w=HX-.10*np.clip((y-.95)/.7,0,1); d=np.maximum(x-w,perfil(z,y)); d=res(d,np.maximum(np.maximum(x-w+.03,perfil(z,y)+.03),.44-y),.004)
    d=res(d,np.maximum(hueco_v(z,y),.4-x),.004); d=res(d,np.maximum(np.maximum(x-.62,np.abs(z-.72)-.36),np.maximum(-perfil(z,y)-.08,.95-y)),.004)          # ventanilla y parabrisas
    for zz in(ZD,ZT): d=res(d,np.maximum(np.maximum(np.abs(z-zz)-.40,np.abs(y-.36)-.38),.52-x),.01)
    d=res(d,np.maximum(np.maximum(x-.72,np.abs(z+1.42)-.52),np.maximum(-perfil(z,y)-.10,1.0-y)),.004)          # la caja, con la lona quitada
    if f:
        la=(np.abs(x-w)<.05); ba=la&(y<1.02+.25*0*z); d=np.where(ba,d+cu(y),d); d=np.where(la&~ba,d+cu(z*.55+y*.83,.082),d); d=np.where(~la,d+cu(p[...,0],.095,.011),d)
        cos=np.minimum(np.abs(z+.20),np.minimum(np.abs(z-1.04),np.abs(z+1.10))); d=np.where(la&(y>.44),surco(d,cos,.012,.016),d)
        rem=np.abs(poli(z,y,[(2.0,.86),(.16,1.62),(.04,1.62),(-1.98,1.06),(-1.98,1.0),(.10,1.52),(2.0,.78)],0.)); d=np.where(la,bulto(d,np.where(rem<.05,poli(z,y,[(2.1,.93),(.18,1.70),(.02,1.70),(-2.0,1.14),(-2.0,1.02),(.10,1.55),(2.1,.78)],0.),9.),.010,.012),d)
    return d
def p_cu(p,n):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; w=HX-.10*np.clip((y-.95)/.7,0,1); c,g=metal(p,n,(176,180,182),.72,3,.5); i=np.floor((z+3)/.62+1.7*np.floor((y+.2)/.6)); h=np.modf(np.abs(np.sin(i*12.9+np.sign(p[...,0])*3.1)*43758.5))[0]; c=c*(.80+.35*h)[...,None]; o=ss(.46,.66,fbm(p*V(1,.7,1),2.1,5)+.25*(h>.72)); c,g=mezcla(c,g,o*.9,C(138,70,38)*(.7+.6*fbm(p,11,4))[...,None],.10); c,g=mezcla(c,g,ss(.66,.74,fbm(p,7,9))*.8,C(92,44,26),.06); c,g=mezcla(c,g,ss(.80,.45,y)*.45*ss(.35,.6,fbm(p,5,2)),C(116,98,76),.08)
    de=(perfil(z,y)<-.022)&(x<w-.024); c,g=mezcla(c,g,de,C(52,46,42)*(.6+.6*fbm(p,4,3))[...,None],.15); to=(np.hypot(rep(z+.1,.31),rep(y-.02,.26))<.013)&(x>w-.05); c,g=mezcla(c,g,to,C(60,58,56),.85); at=(z<-1.98)&(n[...,2]<-.5); c,g=mezcla(c,g,at*(np.abs(x-.70)<.09)*(np.abs(y-.80)<.05),C(214,30,22),.5); c,g=mezcla(c,g,at*rotulo(-p[...,0],y,'EL TEJADO',.15,0,.78)*ss(.2,.4,fbm(p,14,2)),C(238,234,220),.2)
    fr=(z>1.98)&(n[...,2]>.4); c,g=mezcla(c,g,fr&(np.hypot(x-.62,y-.66)<.085),C(250,244,214),.5); c,g=mezcla(c,g,fr&(np.abs(np.hypot(x-.62,y-.66)-.092)<.012),C(40,40,42),.5); return c,g
def ventana(p):
    """la ventana de casa, a la derecha: marco de madera, cuarterones y cortinas"""
    x=p[...,0];y=p[...,1];z=p[...,2]; a=caja2(z+.66,y-.99,.27,.235,.005); d=np.maximum(np.abs(a+.02)-.022,np.abs(x-.905)-.035); d=np.minimum(d,np.maximum(np.minimum(np.abs(z+.66),np.abs(y-.99))-.012,np.maximum(a,np.abs(x-.905)-.022))); d=np.minimum(d,np.maximum(a,np.abs(x-.880)-.012)); return np.minimum(d,caja(p,(.945,.745,-.66),(.07,.018,.31),.005))
def p_ven(p,n): c,g=madera_(p,n,C(226,220,204),3,1); k=(p[...,0]<.895)&(caja2(p[...,2]+.66,p[...,1]-.99,.23,.20,.0)<0); cu_=np.abs(p[...,2]+.66)>.05+.35*np.clip(1.12-p[...,1],0,.12); return mezcla(c,g,k,np.where(cu_[...,None],np.where((np.abs(rep(p[...,1],.05))<.013)[...,None],C(214,60,54),C(240,226,206))*(.8+.25*np.sin(p[...,2]*110))[...,None],C(250,214,130)),.15)
if __name__=='__main__':
    E=1.16; v=Vehiculo('chapero',E,1408); T=lambda pts,r,c=(.16,.15,.15),g=.45,l=6,pa='caja':v.tubo(pa,pts,r,c,g,l)
    v.pon('caja',lambda p:cuerpo(p,False),(-.98,.30,-2.14),(.98,1.76,2.20),.0185,5200,p_cu,cuerpo,.70,ao=.16); v.pon('caja',ventana,(.84,.68,-1.02),(1.05,1.26,-.30),.0105,420,p_ven,None,1.)
    for sg in(1,-1):          # una chapa suelta, para lanzarla
        n_=18; X=[-.42+.84*k/n_ for k in range(n_+1)]; P=[(x,.026*math.sin(k*math.pi/1.5)+sg*.004,z) for k,x in enumerate(X) for z in(-.60,.60)]; N=[(0,sg,0)]*len(P); t=[q for k in range(n_) for q in([2*k,2*k+1,2*k+2],[2*k+1,2*k+3,2*k+2])]; v.malla('suelta',P,N,v._orienta(P,N,t),[(.60,.36,.22) if (k//2)%5<2 else (.70,.72,.74) for k in range(len(P))],.5)
    # chimenea de ladrillo con su sombrerete, parabólica, tendedero de tubos y defensa de railes
    lad=lambda p:np.minimum(res(caja(p,(-.46,1.52,-.62),(.15,.34,.15),.005),caja(p,(-.46,1.8,-.62),(.095,.2,.095),.003),.003),caja(p,(-.46,1.80,-.62),(.175,.022,.175),.004)); lad2=lambda p:np.maximum(lad(p),-np.maximum(caja(p,(-.46,1.9,-.62),(.095,.3,.095),.003),-9.))
    def p_lad(p,n): y=p[...,1]; fi=np.floor(y/.055); u_=np.where(np.abs(n[...,0])>.6,p[...,2],p[...,0])+.055*(fi%2); j=(np.abs(rep(y,.055))>.0225)|(np.abs(rep(u_,.11))>.050); c,g=lleno(p,C(170,78,56),.08); c=c*(.7+.6*fbm(p,12,3))[...,None]; return mezcla(c,g,j|(np.abs(y-1.80)<.024),C(196,188,176),.06)
    v.pon('caja',lad2,(-.66,1.16,-.82),(-.26,1.90,-.42),.0115,420,p_lad,None,.9)
    for a in range(4): T([(-.46+.13*(-1)**(a//2),1.82,-.62+.13*(-1)**a),(-.46+.11*(-1)**(a//2),1.98,-.62+.11*(-1)**a)],.010)
    torno_malla(v,'caja',[(.19,1.97),(.10,2.06),(0,2.08)],(-.46,0,-.62),8,(.40,.38,.36),.5)
    torno_malla(v,'antena',[(0,0),(.12,.015),(.22,.055),(.27,.10)],(0,.14,0),12,(.84,.84,.82),.3); torno_malla(v,'antena',[(.27,.095),(.22,.050),(.12,.010),(0,-.006)],(0,.14,0),12,(.70,.70,.68),.3); T([(0,.14,0),(.05,.34,.05)],.008,pa='antena'); T([(0,-.12,0),(0,.14,0)],.018,pa='antena'); T([(.40,1.35,-.75),(.40,1.62,-.75)],.022)
    for s in(1,-1): T([(s*.55,.50,2.05),(s*.55,.50,2.28),(s*.55,.86,2.30)],.032); T([(s*.86,1.10,.95),(s*1.02,1.14,1.00)],.012); caja_malla(v,'caja',(s*1.06,1.17,1.00),(.05,.075,.015),(.2,.2,.2),.4); T([(s*.86,.44,-.9),(s*.86,.40,.9)],.035)
    for y in(.54,.70,.86): T([(-.78,y,2.29),(.78,y,2.29)],.030)
    T([(-.80,.62,-2.10),(.80,.62,-2.10)],.045)
    P=[(-.60,1.0+.0,1.70),(.60,1.0,1.70),(.60,1.32,.96),(-.60,1.32,.96)]; P=[(a,b+.012,c) for a,b,c in((-.60,.975,1.66),(.60,.975,1.66),(.60,1.29,.95),(-.60,1.29,.95))]
    pz=lambda z:.80+(1.66-.80)*(2.12-z)/(2.12-.18); P=[(-.62,pz(1.08)-.012,1.08),(.62,pz(1.08)-.012,1.08),(.62,pz(.36)-.012,.36),(-.62,pz(.36)-.012,.36)]; v.malla('cristal_claro',P,[(0,.9,.4)]*4,v._orienta(P,[(0,.9,.4)]*4,[[0,1,2],[0,2,3]]),(.6,.62,.6),.4)
    # carga: rollos de chapa, escalera
    for x,y in((-.35,1.02),(.05,1.02),(-.15,1.20)): T([(x,y,-1.90),(x,y,-.98)],.105,(.55,.40,.30),.35,9)
    for x in(.42,.62): T([(x,.98,-1.95),(x-.02,1.60,-.75)],.018,(.66,.48,.28),.1)
    for k in range(6): T([(.42-.004*k,1.05+.10*k,-1.82+.19*k),(.62-.004*k,1.05+.10*k,-1.82+.19*k)],.013,(.66,.48,.28),.1,5)
    VO=(.36,1.0,.50); VE=(.36,1.5,-.4); v.pon('caja',lambda p:volante(p,VO,VE,.17,.014),(.15,.84,.36),(.57,1.16,.64),.010,360,lambda p,n:lleno(p,C(24,24,26),.4),None,.6,ao=.02)
    MU,BA=manos_volante(VO,VE,.17,.014,.1); J,cab=sentado(.36,.66,.06,MU,[(.46,.50,.62),(.26,.50,.62)],barra=BA,echado=.05); masc=lambda q,f:np.minimum(np.maximum(elip(q,(0,.135,.030),(.112,.100,.130)),-elip(q,(0,.115,.0),(.100,.085,.115))),np.maximum(elip(q,(0,.036,-.014),(.088,.104,.110)),np.abs(q[...,1]-.055)-.012))
    civil(v,'caja','cabeza',J,cab,Cara(.55,(196,140,108),(40,32,28),barba=.7,sonrisa=.6,cejas=1.2),C(110,120,132),C(60,64,76),(52,44,38),chaq=C(150,96,56),cuello=C(200,60,44),guantes=(176,130,84),mas=[(masc,lambda q,n:mezcla(*lleno(q,C(34,40,46),.42),(np.abs(q[...,0])<.055)&(np.abs(q[...,1]-.165)<.03)&(q[...,2]>.08),C(20,60,44),.54))],caras=1900,caras_c=1500,peso=.62,gordo=.4,hi=(.13,.24,.19))
    v.pon('caja',lambda p:np.minimum(caja(p,(.36,.56,.03),(.24,.07,.23),.04),caja(p,(.36,.84,-.17),(.23,.26,.05),.04)),(.08,.46,-.26),(.64,1.14,.30),.014,240,lambda p,n:cuero(p,n,(92,70,50),3),None,.5)
    pon_rueda(v,'rueda',RR,.205,.20,C(70,68,66),2000,.95,agujeros=8,dibujo='liso')
    o=lambda c:(lambda q:q+np.array(c)*E); v.guarda(lejos=2600,poses={'suelta':[],'cabeza':o(cab),'antena':o((.40,1.74,-.75)),'rueda':[o((s*VIA,RR,z)) for z in(ZD,ZT) for s in(1,-1)]}); print('cabeza',[round(float(a)*E,4) for a in cab])
