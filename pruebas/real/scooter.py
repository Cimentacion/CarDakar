#!/usr/bin/env python3
"""Cometa 88 (diseño propio): scooter eléctrico de futuro de los ochenta, granate y crema, con su piloto de cazadora"""
from calle import *
GRA=C(150,30,48); CRE=C(216,206,182); NEG=C(28,28,31); ORO=(.86,.66,.26)
RR=.30; ZD,ZT=.74,-.66
def bloque(p,f=True):
    """chasis crema: suelo, motor y colín"""
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]
    a=ext(poli(z,y,[(.40,.30),(.46,.44),(.34,.50),(.02,.50),(-.10,.76),(-.88,.90),(-.90,.74),(-.46,.58),(-.34,.24),(.28,.22)],.025),p[...,0],.145,.03); b=ext(poli(z,y,[(-.02,.34),(-.05,.68),(-.44,.70),(-.40,.34)],.03),p[...,0],.175,.02); d=u(a,b,.01); e=ext(poli(z,y,[(-.28,.36),(-.28,.24),(-.80,.24),(-.80,.38)],.05),np.abs(p[...,0])-.165,.022,.015); d=np.minimum(d,e)
    if f: d=np.where(x>.15,surco(d,caja2(z-.17,y-.36,.115,.085,.015),.006,.007),d); d=np.where((x>.16)&(np.abs(z+.24)<.15)&(np.abs(y-.52)<.12),d+.014*ss(.2,.8,np.abs(np.sin(y*math.pi/.038))),d); d=np.where((x>.15)&(z<-.3)&(y<.4),surco(d,z+.40,.004,.006),d)
    return d
def p_blo(p,n):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; c,g=chapa(p,n,CRE,.25,.05,.44,2,.2,.9); rx=np.where(p[...,0]>0,-z,z); sg=np.where(p[...,0]>0,-1,1); la=(np.abs(n[...,0])>.6); c,g=mezcla(c,g,(y>.735+.0*z)&(z<-.50)&(n[...,1]<.8),GRA,.45); c,g=mezcla(c,g,(np.abs(y-.735)<.006)&(z<-.5),C(230,170,60),.45)
    c,g=mezcla(c,g,la*rotulo(rx,y,'88',.115,sg*.17,.36),GRA,.45); c,g=mezcla(c,g,la*rotulo(rx,y,'COMETA',.045,sg*-.69,.815),C(240,232,212),.45); c,g=mezcla(c,g,(x>.16)&(np.abs(z+.24)<.145)&(np.abs(y-.52)<.115)&(np.sin(y*math.tau/.076)<.0),NEG*.8,.2); c,g=mezcla(c,g,la&(np.abs(y-.275)<.012)&(z>-.2)&(z<.3)&((z%.04)<.02),C(60,58,54),.2)
    c,g=mezcla(c,g,(z<-.875)&(np.abs(y-.82)<.035)&(x<.11),C(240,40,24),.5); return mezcla(c,g,(y>.485)&(z>-.02)&(z<.36)&(n[...,1]>.6),np.where((np.abs(rep(p[...,0],.04))<.012)[...,None],C(20,20,22),C(52,52,54)),.12)
def escudo(p,f=True):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; w=it(y,[.42,.62,.95,1.16],[.17,.225,.19,.13]); d=ext(poli(z,y,[(.38,.42),(.72,.60),(.78,.72),(.56,1.14),(.46,1.17),(.36,.80),(.30,.50)],.02),p[...,0],w,.035); d=res(d,ext(poli(z,y,[(.20,.40),(.34,.48),(.42,.80),(.47,1.10),(.30,1.2),(.1,.9)],.01),p[...,0],w-.03,.02),.01)
    if f: d=np.where((z>.5)&(y>.74),surco(d,np.maximum(np.abs(x)-(w-.045),np.abs(y-.93)-.17),.006,.008),d); d=np.where((x>.12)&(z<.64)&(y>.62)&(y<.9),d+.010*ss(.2,.8,np.abs(np.sin((y+z*.5)*math.pi/.045)))*(np.abs(z-.53)<.07),d); d=res(d,np.maximum(np.hypot(x-.095,y-.665)-.052,.70-z),.004)
    return d
def p_esc(p,n):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; w=it(y,[.42,.62,.95,1.16],[.17,.225,.19,.13]); c,g=chapa(p,n,GRA,.2,.04,.47,4,.3,1.2); fr=(n[...,2]>.2)&(z>.5); c,g=mezcla(c,g,fr&(y>.76)&(y<1.10)&(x<w-.045),C(16,18,24),.54); c,g=mezcla(c,g,fr&(np.hypot(x-.095,y-.665)<.050),C(255,214,70),.52); c,g=mezcla(c,g,fr&(np.abs(y-.735)<.008),C(230,170,60),.45); return mezcla(c,g,(n[...,2]<-.3)&(z<.5),C(120,112,100),.25)
def horq(p):
    """horquilla y guardabarros, centro en el eje"""
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; r=np.hypot(y,z); d=np.maximum(np.maximum(np.abs(r-.335)-.012,x-.075),np.maximum(-y+.05-.2*np.maximum(-z,0),-9)); d=np.minimum(d,ext(poli(z,y,[(.05,-.05),(.05,.10),(-.10,.36),(-.17,.34),(-.05,-.05)],.02),x-.098,.018,.008)); return np.minimum(d,caja(p,(0,.36,-.13),(.11,.03,.05),.01))
def casco_(q,fino=True):
    d=elip(q,(0,.030,-.010),(.118,.135,.140)); d=res(d,np.maximum(np.maximum(np.abs(q[...,1]-.012)-.040,.02-q[...,2]),np.abs(q[...,0])-.098),.012); return surco(d,np.abs(q[...,0])-.030,.004,.004) if fino else d
def p_casco_(q,n): x=np.abs(q[...,0]); c,g=lleno(q,CRE,.47); c,g=mezcla(c,g,x<.030,GRA,.47); c,g=mezcla(c,g,np.abs(x-.036)<.004,C(230,170,60),.47); return mezcla(c,g,(np.abs(q[...,1]-.012)<.046)&(q[...,2]>.03)&(x<.103),C(18,20,26),.54)
if __name__=='__main__':
    E=1.42; v=Vehiculo('scooter',E,1152); T=lambda pts,r,c=(.12,.12,.13),g=.4,l=6,pa='caja':v.tubo(pa,pts,r,c,g,l)
    v.pon('caja',lambda p:bloque(p,False),(-.24,.18,-.96),(.24,.96,.54),.0095,3000,p_blo,bloque,1.15,ao=.08); v.pon('caja',lambda p:escudo(p,False),(-.28,.38,.24),(.28,1.22,.84),.0095,1500,p_esc,escudo,1.2,ao=.08)
    v.pon('caja',lambda p:(lambda d:surco(d,np.where(p[...,1]>.8,rep(p[...,2],.075),9.),.007,.007))(ext(poli(p[...,2],p[...,1],[(-.08,.76),(-.06,.835),(-.30,.86),(-.48,.90),(-.52,.98),(-.60,.98),(-.62,.88),(-.60,.84)],.025),p[...,0],.125,.035)),(-.17,.72,-.66),(.17,1.02,-.02),.009,600,lambda p,n:cuero(p,n,(30,29,31),3),None,.9)
    v.pon('delante',horq,(-.13,-.08,-.36),(.13,.42,.36),.008,650,lambda p,n:mezcla(*chapa(p,n,CRE,.25,.05,.44,2,-.1,.3),np.hypot(p[...,1],p[...,2]+.0)<.028,V(*ORO),.9),None,1.)
    T([(0,.36,-.13),(0,.76,-.24)],.028,pa='delante',c=(.62,.60,.56),g=.7)
    # portaequipajes, antena, retrovisores
    for s in(1,-1): T([(s*.09,.90,-.64),(s*.10,1.00,-.72),(s*.10,1.00,-1.0),(s*.06,.90,-.90)],.009,ORO,.9); T([(s*.12,1.10,.46),(s*.22,1.26,.50)],.007); caja_malla(v,'caja',(s*.25,1.28,.50),(.055,.032,.012),(.10,.10,.11),.5)
    for z in(-.78,-.88,-.98): T([(-.10,1.0,z),(.10,1.0,z)],.007,ORO,.9)
    T([(.12,.88,-.84),(.13,1.55,-1.02)],.004,l=4); T([(-.27,1.09,.33),(-.10,1.12,.44),(.10,1.12,.44),(.27,1.09,.33)],.013); 
    for s in(1,-1): T([(s*.18,1.105,.39),(s*.29,1.085,.31)],.021)
    # ruedas gordas lisas con disco dorado
    fr=lambda p,f=True:(lambda x,r:np.minimum(np.maximum(np.hypot(np.maximum(np.abs(r-.235)-.030,0),np.maximum(x-.042,0))-.035,-9.),np.minimum(np.maximum(np.abs(r-.196)-.014,x-.060),np.maximum(r-.19,np.abs(x-.028)-.012))))(np.abs(p[...,0]),np.hypot(p[...,1],p[...,2]))
    v.pon('rueda',fr,(-.10,-.32,-.32),(.10,.32,.32),.0095,1100,lambda p,n:(lambda r,x:mezcla(*mezcla(*mezcla(*goma(p,n,4),r<.212,V(*ORO),.92),r<.182,CRE,.45),(r<.05)|((np.abs(r-.115)<.030)&(np.abs(ang(np.arctan2(p[...,1],p[...,2]),6)*r)<.022)),V(*ORO),.92))(np.hypot(p[...,1],p[...,2]),np.abs(p[...,0])),None,1.1,ao=.04)
    MU,BA=manos_manillar((0,1.09,.325),.021,(0,1,-.2),.235); J,cab=sentado(0,.955,-.28,MU,[(.12,.56,.17),(-.12,.56,.17)],barra=BA,echado=-.10,muslo=.44,pierna=.43,abre=.08)
    civil(v,'caja','cabeza',J,cab,Cara(.45,(206,154,122),(30,24,22),mujer=1.),C(232,226,212),C(34,38,52),(150,30,48),mira=(0,-.03,1),chaq=C(150,34,50),cuello=C(232,226,212),guantes=(30,30,32),mas=[(casco_,p_casco_)],caras=2900,caras_c=1500,peso=.85,gordo=.1,ancho=.94,pecho=.35,hi=(.14,.19,.17),bota=.10)
    o=lambda c:(lambda q:q+np.array(c)*E); v.guarda(lejos=2200,poses={'cabeza':o(cab),'delante':o((0,RR,ZD)),'rueda':[o((0,RR,ZD)),o((0,RR,ZT))]}); print('cabeza',[round(float(a)*E,4) for a in cab])
