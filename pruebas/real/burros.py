#!/usr/bin/env python3
"""Garrafas Express (diseño propio): dos burros, un carro con un muro de garrafas y el dueño de pie con su sombrero y su vara"""
from calle import *
VER=C(28,132,70); ANA=C(232,160,44); BLA=C(226,224,214); AZU=C(48,108,178)
NX,NY,NZ=3,6,6; PX,PY,PZ=.405,.262,.305; OX,OY,OZ=-.6075,.80,-2.18
def _celda(p):
    a,b,c=(p[...,0]-OX)/PX,(p[...,1]-OY)/PY,(p[...,2]-OZ)/PZ; i=np.clip(np.floor(a),0,NX-1);j=np.clip(np.floor(b),0,NY-1);k=np.clip(np.floor(c),0,NZ-1); h=lambda s:np.modf(np.abs(np.sin(i*127.1+j*311.7+k*74.7+s)*43758.5453))[0]; return i,j,k,h
def garrafas(p,f=True):
    i,j,k,h=_celda(p); c=np.stack([OX+(i+.5)*PX+(h(1)-.5)*.02,OY+(j+.5)*PY,OZ+(k+.5)*PZ+(h(2)-.5)*.035],-1); q=p-c; a=(h(3)-.5)*.12; q=np.stack([q[...,0]*np.cos(a)-q[...,2]*np.sin(a),q[...,1],q[...,0]*np.sin(a)+q[...,2]*np.cos(a)],-1)
    d=caja(q,(0,0,0),(PX*.475,PY*.475,PZ*.47),.045); cima=(j==NY-1)&((h(5)>.62)|(k==0)); d=np.where(cima,d+.30,d); s=np.sign(p[...,0]); x=np.abs(q[...,0])
    if f: d=np.where(x>PX*.40,surco(d,caja2(q[...,1],q[...,2],PY*.33,PZ*.33,.03),.012,.010),surco(d,rep(q[...,0],.085),.008,.007)); d=np.where(x>PX*.40,surco(d,np.minimum(np.abs(q[...,1]),np.abs(q[...,2]))+9*(caja2(q[...,1],q[...,2],PY*.33,PZ*.33,.03)>-.01),.008,.007),d)
    return d
def p_gar(p,n):
    i,j,k,h=_celda(p); r=h(7); col=np.where((r<.10)[...,None],ANA,np.where((r<.17)[...,None],BLA,np.where((r<.22)[...,None],AZU,VER)))*(.78+.34*h(8))[...,None]; c=col*(.80+.3*fbm(p,7,3))[...,None]; g=np.full(len(p),.36,F); y=p[...,1]-(OY+(j+.5)*PY); z=p[...,2]-(OZ+(k+.5)*PZ); la=(np.abs(n[...,0])>.6)
    e=la*(h(9)>.62)*ss(.003,-.003,caja2(y+.01,z,.055,.045,.006)); c,g=mezcla(c,g,e,np.where((np.abs(y+.01)<.018)[...,None],C(200,50,40),C(236,228,196)),.2); c,g=mezcla(c,g,ss(.46,.70,fbm(p,4.5,6))*.55,C(150,118,82),.08); return mezcla(c,g,ss(.62,.72,fbm(p,16,2))*.5,C(96,70,48),.05)
def carro(p,f=True):
    e=esp(p); y=p[...,1]; d=caja(p,(0,.755,-1.05),(.66,.030,1.22),.008); d=np.minimum(d,caja(e,(.42,.68,-1.05),(.045,.055,1.22),.01)); 
    for zz in(-2.1,-1.15,-.2,.1): d=np.minimum(d,caja(p,(0,.69,zz),(.62,.04,.04),.008))
    d=np.minimum(d,cil(p,(-.62,.30,-1.15),(.62,.30,-1.15),.035)); d=np.minimum(d,caja(e,(.42,.50,-1.15),(.035,.17,.09),.01)); d=np.minimum(d,cadena(e,[(.42,.70,.10,.035),(.30,.74,.75,.030),(.045,.80,1.05,.026)],.02)); d=np.minimum(d,cadena(e,[(.045,.80,1.05,.030),(.045,.80,1.86,.024)],.01))
    return surco(d,np.where(y>.77,rep(p[...,0],.14),9.),.006,.010) if f else d
def p_carro(p,n):
    q=p.copy(); q[...,2]*=.08; a=fbm(q,20,3,3); c,g=lleno(p,C(150,116,82),.12); return c*(.50+.75*a)[...,None],g
# ---------------------------------------------------------------- el burro (centro en el suelo, mirando a +z)
PI_=C(106,92,82)
def cuerpo_b(p,f=True):
    e=esp(p); d=elip(p,(0,.875,-.02),(.215,.245,.50)); d=u(d,elip(p,(0,.86,.33),(.180,.235,.20)),.10); d=u(d,elip(p,(0,.925,-.36),(.200,.225,.22)),.08); d=u(d,cadena(p,[(0,.98,.38,.155),(0,1.15,.56,.118),(0,1.30,.68,.100)],.04),.08)
    for z,y,r in((.35,.72,.095),(-.38,.76,.115)): d=u(d,elip(e,(.105,y,z),(r*.8,.17,r)),.05)
    d=np.minimum(d,cadena(p,[(0,.98,-.56,.028),(0,.86,-.63,.022),(0,.62,-.64,.030),(0,.46,-.63,.012)],.02)); cr=np.maximum(np.abs(p[...,0])-.022,np.abs(caps(p,(0,1.06,.38),(0,1.36,.60),.10,.085))-.035); d=u(d,np.where(p[...,1]>1.0,cr,9.),.01)
    return d-.006*(fbm(p,26,2)-.5) if f else d
def pelo(p,n,s=0): c,g=lleno(p,PI_,.10); a=fbm(p*V(1,.5,1),30,s,3); b=fbm(p,4,s+1); return c*(.62+.45*a+.32*b)[...,None],g
def p_cb(p,n):
    c,g=pelo(p,n); y=p[...,1];z=p[...,2];x=np.abs(p[...,0]); c,g=mezcla(c,g,ss(.74,.64,y)*(np.abs(z)<.5),C(196,184,168),.08); c,g=mezcla(c,g,(ss(.030,.012,x)*(y>.95)*(z<.40))+(ss(.030,.012,np.abs(z-.30))*(y>.80)*(z<.36)),C(48,40,36),.08); c,g=mezcla(c,g,(x<.026)&(y>1.10)&(z>.3),C(44,36,32),.05)
    for k,(z0,w) in enumerate(((.02,.028),(.10,.02))): c,g=mezcla(c,g,np.abs(z-z0)<w,C(120,60,36) if k==0 else C(70,44,30),.2)
    return mezcla(c,g,(z<-.55)&(y<.70),C(46,38,34),.05)
def cabeza_b(p,f=True):
    e=esp(p); d=elip(p,(0,.03,.03),(.088,.105,.115)); d=u(d,caps(p,(0,.0,.08),(0,-.13,.30),.078,.056),.05); d=u(d,elip(p,(0,-.150,.325),(.062,.058,.060)),.04); d=u(d,elip(e,(.050,.045,.095),(.030,.026,.034)),.02); d=res(d,elip(e,(.032,-.135,.378),(.010,.013,.014)),.008); d=res(d,np.maximum(np.abs(p[...,1]+.182+.12*(p[...,2]-.33))-.003,.27-p[...,2]),.003); d=np.minimum(d,elip(e,(.071,.040,.108),(.012,.016,.018)))
    q=gira(e,'z',-.28,(.055,.12,-.01)); o=elip(q,(.055,.275,-.015),(.036,.170,.030)); o=res(o,elip(q,(.055,.27,.022),(.022,.140,.022)),.006); d=u(d,o,.012); return u(d,caps(p,(0,-.02,-.05),(0,-.08,-.10),.10,.10),.03)
def p_cab(p,n):
    c,g=pelo(p,n,4); e=esp(p); y=p[...,1];z=p[...,2]; c,g=mezcla(c,g,ss(.22,.29,z),C(226,216,204),.12); c,g=mezcla(c,g,ss(.355,.375,z)*.7,C(90,74,70),.25); c,g=mezcla(c,g,ss(.056,.040,np.linalg.norm(e-V(.066,.040,.108),axis=-1)*.95)*.45,C(190,176,160),.1); c,g=mezcla(c,g,np.linalg.norm(e-V(.074,.040,.112),axis=-1)<.037,C(16,11,10),.48); q=gira(e,'z',-.28,(.055,.12,-.01)); c,g=mezcla(c,g,(elip(q,(.055,.27,.022),(.024,.145,.026))<.002)&(n[...,2]>.2),C(206,180,164),.05); c,g=mezcla(c,g,ss(.40,.43,y),C(40,34,30),.05)
    for z0,s_ in((.20,1),(.02,0)): c,g=mezcla(c,g,(np.abs(z-z0-.35*(y+.05)*(1 if s_ else -.2))<.011)&(y<.12),C(96,52,32),.25)
    return mezcla(c,g,(np.abs(y-.02+.52*(z-.10)+.0)<.010)&(z>.02)&(z<.24),C(96,52,32),.25)
def seg(L,r0,r1,casco=False,s=0):
    def f(p,fi=True):
        d=caps(p,(0,0,0),(0,-L,0),r0,r1)
        if casco: d=u(d,elip(p,(0,-L+.06,-.005),(.036,.045,.042)),.02); d=u(d,np.maximum(np.hypot(p[...,0],p[...,2]-.014)-(.040+.12*np.clip(-L+.02-p[...,1],0,1)),np.maximum(-L-.030-p[...,1],p[...,1]+L-.020)),.006)
        return d
    def g(p,n): c,b=pelo(p,n,s); c,b=mezcla(c,b,ss(-L*.3,-L*.6,p[...,1])*.5*(1 if casco else 0),C(190,176,158),.1); return mezcla(c,b,(p[...,1]<-L+.020) if casco else p[...,1]>99,C(38,32,30),.35)
    return f,g
if __name__=='__main__':
    E=1.36; v=Vehiculo('burros',E,1408); T=lambda pts,r,c=(.62,.52,.36),g=.1,l=5,pa='caja':v.tubo(pa,pts,r,c,g,l)
    v.pon('caja',lambda p:garrafas(p,False),(-.66,.77,-2.24),(.66,2.42,-.33),.0165,5200,p_gar,garrafas,.95,ao=.10)
    v.pon('caja',lambda p:carro(p,False),(-.72,.24,-2.32),(.72,.84,1.92),.015,1500,p_carro,carro,.55,ao=.10)
    gs=lambda p,f=True:(lambda d,x:np.where(x>PX*.40,surco(d,caja2(p[...,1],p[...,2],PY*.33,PZ*.33,.03),.012,.010),surco(d,rep(p[...,0],.085),.008,.007)) if f else d)(np.minimum(caja(p,(0,0,0),(PX*.475,PY*.475,PZ*.47),.045),cil(p,(.13,.10,0),(.13,.155,0),.03,.006)),np.abs(p[...,0])) ; v.pon('suelta',lambda p:gs(p,False),(-.22,-.16,-.18),(.22,.16,.18),.012,240,lambda p,n:mezcla(*mezcla(*lleno(p,VER,.36),(np.abs(n[...,0])>.6)&(caja2(p[...,1],p[...,2],.055,.045,.006)<0),C(236,228,196),.2),ss(.5,.7,fbm(p,7,6))*.5,C(150,118,82),.08),gs,1.,ao=.04)
    # sogas
    for z in(-1.9,-1.25,-.62): T([(-.63,.74,z),(-.665,1.5,z+.04),(-.60,2.40,z),(0,2.44,z),(.60,2.40,z),(.665,1.5,z-.04),(.63,.74,z)],.012)
    for s in(1,-1): T([(s*.665,.95,-2.1),(s*.67,1.55,-1.2),(s*.665,2.1,-.45)],.010); T([(s*.40,.72,-2.3),(s*.44,.35,-2.33),(s*.30,.30,-2.36)],.008); T([(s*.3,.50,-1.6),(s*.1,.36,-1.8),(s*.32,.52,-2.0)],.010)
    pon_rueda(v,'rueda',.30,.15,.175,C(168,158,140),1700,.9,agujeros=8,dibujo='liso')
    v.pon('b_cuerpo',lambda p:cuerpo_b(p,False),(-.27,.42,-.72),(.27,1.48,.84),.0135,1000,p_cb,cuerpo_b,.95,ao=.10); v.pon('b_cabeza',lambda p:cabeza_b(p,False),(-.22,-.24,-.22),(.22,.62,.42),.0095,850,p_cab,cabeza_b,1.3,ao=.05)
    v.aro('b_cuerpo',(0,1.02,.42),(0,.35,1),.20,.030,(.50,.28,.16),.2,14,5)
    for s in(1,-1): T([(s*.19,.95,.44),(s*.23,.86,-.10),(s*.22,.82,-.55)],.012,(.42,.25,.16),pa='b_cuerpo')
    for nom,L,r0,r1,ca in(('b_brazo',.33,.075,.046,False),('b_cana',.39,.043,.028,True),('b_muslo',.35,.098,.054,False),('b_canat',.41,.050,.030,True)): f,g=seg(L,r0,r1,ca,len(nom)); v.pon(nom,lambda p,f=f:f(p,False),(-.13,-L-.08,-.13),(.13,.12,.13),.011,170 if not ca else 230,g,f,.8,ao=.04)
    # el dueño, de pie en la tabla de delante, con la vara al hombro
    J,cab,_=de_pie(.12,.785,-.12,[(.10,1.16,.26),(-.20,1.12,.20)],.06,man=[((-.2,.9,.4),(-1,0,0),2.6,.04),((.3,.1,1),(0,-1,0),2.2,.05)]); J['mira']=(.05,-.03,1); civil(v,'caja','cabeza',J,cab,Cara(.62,(96,64,44),(24,20,20),barba=.35,sonrisa=.5,cejas=1.1),C(214,200,172),C(104,92,78),(110,84,58),mira=(.05,-.06,1),mas=[(lambda q,f:sombrero(q,f,.165),lambda q,n:mezcla(*cuero(q,n,(122,84,54),3),np.abs(q[...,1]-.070)<.010,C(60,40,28),.2))],caras=2300,caras_c=1300,peso=.7,gordo=.0,ancho=.95,manga=1.35,hi=(.18,.19,.18))
    m0=V(*J['mu'][0]); T([tuple(m0+V(.0,-.10,.02)),tuple(m0+V(-.03,.35,.16)),tuple(m0+V(-.04,.80,.42))],.012,(.56,.38,.22))
    for s in(1,-1): T([tuple(V(*J['mu'][1])+V(.02,.02,.08)),(s*.2,1.35,.55),(s*.36,1.28,1.15),(s*.36,1.33,1.62)],.007,(.40,.28,.18))
    o=lambda c:(lambda q:q+np.array(c)*E); BU=[(s*.36,0,1.22) for s in(1,-1)]; en=lambda c:[o(np.array(b)+c) for b in BU]
    ps={'suelta':[],'cabeza':o(cab),'rueda':[o((s*.72,.30,-1.15)) for s in(1,-1)],'b_cuerpo':en((0,0,0)),'b_cabeza':en((0,1.32,.70))}
    for nom,y,z in(('b_brazo',.72,.35),('b_cana',.39,.35),('b_muslo',.76,-.38),('b_canat',.41,-.38)): ps[nom]=[o(np.array(b)+[s*.105,y,z]) for b in BU for s in(1,-1)]
    v.guarda(lejos=3200,poses=ps); print('cabeza',[round(float(a)*E,4) for a in cab])
