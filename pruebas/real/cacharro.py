#!/usr/bin/env python3
"""El Palacio de Chatarra (diseño propio): autobús de dos pisos forrado de ventiladores, tubos, bombonas y molinos, con su capitán en el balcón"""
from calle import *
HIE=C(86,84,82); LA=(.86,.66,.28); CR=(.78,.79,.80); NE=(.13,.13,.14); RO=(.62,.12,.10); OX=C(120,70,44)
RR=.46; VIA,ZD,ZT=.92,1.95,-1.85
def red(z,zf,w,rz=.9): return w*np.sqrt(np.clip(1-np.clip((z-(zf-rz))/rz,0,1)**2.4,0,1))
def cuerpo(p,f=True):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]
    d=y_(np.maximum(x-1.02,np.maximum(.42-y,y-1.86)),np.maximum(-3.15-z,(z-2.72)+.16*(y-1.0)*(y>1.0)),.05); 
    for zz in(ZD,ZT): d=res(d,np.maximum(np.hypot(z-zz,y-RR)-.56,.62-x),.012)
    d=res(d,np.maximum(np.maximum(caja2(p[...,0],y-1.48,.84,.22,.06),2.30-z),-9.),.01); d=res(d,np.maximum(caja2(rep(z+.2,.95),y-1.50,.30,.17,.03),np.maximum(.96-x,np.abs(z+.2)-1.6)),.008)
    q=np.maximum(np.maximum((x-red(z,3.02,1.22))*.9,np.abs(y-1.94)-.055),-3.25-z); d=np.minimum(d,q); q=np.maximum(np.maximum((x-red(z,2.55,1.16))*.9,np.abs(y-3.34)-.05),-2.5-z); d=np.minimum(d,q)          # las dos cubiertas
    c=np.maximum(np.maximum(x-.92,np.abs(z+.62)-1.45),np.abs(y-2.65)-.70); c=res(c,np.maximum(np.maximum(x-.84,np.abs(z+.62)-1.37),np.abs(y-2.65)-.62),.006); c=res(c,np.maximum(caja2(p[...,0]+.25,y-2.56,.30,.56,.05),.6-z),.01); c=res(c,np.maximum(np.minimum(caja2(z+.35,y-2.62,.20,.42,.18),caja2(z+1.45,y-2.80,.26,.20,.02)),.7-x),.008); d=np.minimum(d,c)
    if f:
        d=np.where((np.abs(y-2.65)<.66)&(np.abs(z+.62)<1.5),surco(d,rep(y,.155),.007,.012),d); d=np.where((y<1.85)&(x>.95),surco(d,np.minimum(np.abs(rep(z+.35,.92)),np.abs(y-1.12)),.008,.008),d); d=np.where((y<1.8)&(x>.95),bulto(d,np.hypot(rep(z,.115),np.minimum(np.abs(y-1.16),np.abs(y-1.80))),.016,.010),d)
    return d
def p_cu(p,n):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; c,g=metal(p,n,(120,118,114),.60,3,.8); o=ss(.44,.64,fbm(p,2.6,5)); c,g=mezcla(c,g,o*.75,OX*(.7+.6*fbm(p,11,4))[...,None],.14); ca=(np.abs(y-2.65)<.695)&(np.abs(z+.62)<1.47)&(x<.95); m=madera_(p,n,C(176,170,152),5,2); c,g=mezcla(c,g,ca,m[0],.10); de=np.maximum(np.maximum(x-.85,np.abs(z+.62)-1.38),np.abs(y-2.65)-.63)<0; c,g=mezcla(c,g,de,C(120,78,44)*(.6+.5*fbm(p,3,3))[...,None],.1)
    pi=(n[...,1]>.6)&((np.abs(y-1.99)<.02)|(np.abs(y-3.385)<.02)); w=madera_(p,n,C(112,74,46),7,2); c,g=mezcla(c,g,pi,w[0],.12); vi=((caja2(p[...,0],y-1.48,.80,.18,.06)<.0)&(z>2.2))|((x>.9)&(np.abs(z+.2)<1.6)&(caja2(rep(z+.2,.95),y-1.50,.28,.15,.03)<0)); c,g=mezcla(c,g,vi&(y<1.8),C(22,30,36),.55); ta=((x>.98)&(np.abs(np.modf(np.abs(np.sin(np.floor((z+4)/.46)*7.1+np.floor(y/.36)*3.3)*999.))[0])<.22)&(y<1.1)); c,g=mezcla(c,g,ta*.7,V(*RO),.35); c,g=mezcla(c,g,(np.abs(y-1.94)<.012)&(np.abs(n[...,1])<.5),V(*LA),.85); return mezcla(c,g,(np.abs(y-3.34)<.012)&(np.abs(n[...,1])<.5),V(*LA),.85)
def rizos(v,pts,h,paso=.36):
    """barandilla de forja con volutas"""
    barandilla(v,'caja',pts,h,NE,.016,paso,4)
    for a,b in zip(pts[:-1],pts[1:]):
        a,b=np.array(a,float),np.array(b,float); L=np.linalg.norm(b-a); e=(b-a)/L; ej=np.cross(e,[0,1,0]); m=max(1,int(L/paso))
        for k in range(m): c=a+e*(L*(k+.5)/m); v.aro('caja',tuple(c+[0,h*.62,0]),tuple(ej),h*.20,.010,LA,.8,10,3); v.aro('caja',tuple(c+[0,h*.24,0]),tuple(ej),h*.14,.010,NE,.4,8,3)
def aspas(v,parte,R,n,ancho,col,giro=.5,cubo=.06,eje=2,g=.6):
    """hélice plana que gira en z (o en x)"""
    s=(lambda a,b,c:(a,b,c)) if eje==2 else (lambda a,b,c:(c,b,a)); v.tubo(parte,[s(0,0,-cubo*.7),s(0,0,cubo*.7)],cubo,col,g,8)
    for k in range(n):
        a=math.tau*k/n; u_=np.array([math.cos(a),math.sin(a)]); w=np.array([-math.sin(a),math.cos(a)]); P=[]
        for r,an in((cubo*.7,ancho*.35),(R*.55,ancho*.55),(R,ancho*.42)): 
            for q in(-1,1): e=u_*r+w*q*an; P.append(s(float(e[0]),float(e[1]),float(q*an*giro)))
        for sg in(1,-1): N=[s(0,0,sg)]*6; v.malla(parte,P,N,v._orienta(P,N,[[0,1,2],[1,3,2],[2,3,4],[3,5,4]]),col,g)
if __name__=='__main__':
    E=1.12; v=Vehiculo('cacharro',E,1536); T=lambda pts,r,c=CR,g=.8,l=6,pa='caja':v.tubo(pa,pts,r,c,g,l); L=lambda pf,c,l,col,g=.8,**k:torno_malla(v,'caja',pf,c,l,col,g,**k)
    v.pon('caja',lambda p:cuerpo(p,False),(-1.30,.36,-3.32),(1.30,3.46,3.10),.034,5600,p_cu,cuerpo,.50,ao=.25)
    # cubierta de abajo y de arriba con su forja
    def arco_(zf,w,rz,y,z0,n=8): r=[(w,y,z0)]; r+=[(w*math.sqrt(max(0,1-(k/n)**2.4)),y,zf-rz+rz*k/n) for k in range(n+1)]; return r+[(-a,b,c) for a,b,c in reversed(r[:-1])]
    rizos(v,arco_(2.98,1.18,.9,1.99,.95,5),.62); rizos(v,arco_(2.50,1.12,.9,3.39,-2.4,5)+[(1.12,3.39,-2.4)],.60,.5)
    for a,b,c in arco_(3.05,1.22,.9,1.86,1.2,4): bola_malla(v,'caja',(a,b,c),.075,LA,7,5,.9)
    # columnas del balcón, focos, megáfonos
    for s in(1,-1):
        T([(s*1.0,1.99,1.7),(s*1.0,3.30,1.7)],.035,LA,.85,8); T([(s*.55,1.99,2.6),(s*.55,3.30,2.2)],.030,LA,.85,8); T([(s*.98,1.99,-2.3),(s*.98,3.30,-2.3)],.030,NE,.4)
    for x in(-.62,0,.62): T([(x,3.42,2.30),(x,3.56,2.36)],.020,NE); T([(x,3.60,2.26),(x,3.60,2.46)],.13,NE,.4,10); T([(x,3.60,2.455),(x,3.60,2.475)],.115,(.98,.95,.80),.6,10)
    for s in(1,-1): T([(s*1.02,1.05,2.45),(s*1.06,1.55,2.62),(s*.94,1.72,2.86),(s*.86,1.30,3.0),(s*.86,.62,3.0)],.12,RO,.4,8); T([(s*.40,.66,2.70),(s*.40,.66,2.92)],.10,(.98,.95,.80),.6,10); v.aro('caja',(s*.40,.66,2.92),(0,0,1),.105,.018,LA,.9,14,4)
    # costados: bombonas, cúpulas, calderines, tuberías y manómetros
    r=np.random.default_rng(8)
    for s in(1,-1):
        for k in range(5): z=-2.75+.44*k; T([(s*1.02,1.50,z),(s*1.05,1.50,z)],.20,NE,.3,12); torno_malla(v,'caja',[(.0,.13),(.09,.10),(.15,.05),(.17,0)],(0,0,0),1,CR) if False else bola_malla(v,'caja',(s*1.05,1.50,z),.165,(.62,.70,.74),9,6,.9)
        for k,(z,h,rr_,co) in enumerate(((.95,.62,.16,(.60,.62,.62)),(.58,.50,.13,(.20,.46,.44)),(.25,.62,.15,(.66,.50,.24)),(-.12,.46,.12,RO),(-.42,.58,.14,(.60,.62,.62)))): L([(0,0),(rr_*.7,.02),(rr_,.08),(rr_,h-.08),(rr_*.6,h),(.03,h+.02),(.03,h+.08),(0,h+.08)],(s*1.13,.50,z),9,co,.6); T([(s*1.13,.52+h,z),(s*1.18,.66+h,z+.10),(s*1.04,.80+h*.8,z+.16)],.022,LA,.85)
        for k in range(7): y=.52+.09*r.integers(0,14); z0=r.uniform(-3.0,1.0); z1=z0+r.uniform(.5,1.6); y2=np.clip(y+r.uniform(-.4,.5),.5,1.8); T([(s*1.05,y,z0),(s*1.12,y,z0+.06),(s*1.12,y,z1),(s*1.12,y2,z1+.05),(s*1.03,y2,z1+.05)],r.choice([.022,.030,.040]),[LA,CR,NE,(.60,.34,.20)][int(r.integers(4))],.75)
        for k in range(5): y,z=r.uniform(.75,1.25),r.uniform(-3.0,1.2); T([(s*1.10,y,z),(s*1.19,y,z)],.075,LA,.85,10); T([(s*1.19,y,z),(s*1.195,y,z)],.062,(.94,.93,.88),.4,10); T([(s*1.197,y,z),(s*1.197,y+.045,z+.02)],.006,(.7,.1,.1),.3,3)
        for k,co in enumerate((RO,(.70,.72,.72),RO)): L([(0,0),(.075,.01),(.075,.40),(.03,.47),(.03,.52),(0,.52)],(s*1.02,2.0,.62+.19*k),8,co,.45)
    # popa: caldera, chimeneas, embudo y cachivaches
    T([(-.55,2.45,-2.62),(.55,2.45,-2.62)],.38,(.46,.34,.26),.55,14)
    for x in(-.45,0,.45): v.aro('caja',(x,2.45,-2.62),(1,0,0),.385,.018,LA,.85,16,4)
    for x,z,h,rr_ in((.55,-1.6,1.35,.09),(.25,-1.95,1.75,.075),(-.10,-1.7,1.15,.10),(-.55,-2.0,1.05,.07)): T([(x,3.38,z),(x,3.38+h,z)],rr_,CR if rr_<.09 else (.40,.38,.36),.7,9); L([(rr_*2.1,0),(0,.13)],(x,3.42+h,z),9,(.36,.34,.33),.6)
    T([(.62,3.42,-.9),(.62,4.15,-.9),(.62,4.35,-.75),(.62,4.38,-.52)],.10,CR,.7,9); T([(.62,4.38,-.52),(.62,4.38,-.34)],.17,NE,.5,10); T([(-.62,3.45,-.8),(-.62,3.9,-.8)],.20,(.60,.34,.20),.7,10); bola_malla(v,'caja',(-.62,4.02,-.8),.20,(.60,.34,.20),9,6,.7); bola_malla(v,'caja',(-.62,4.30,-.8),.07,LA,7,5,.9)
    # el mástil
    T([(0,3.40,-.55),(0,6.45,-.55)],.035,NE,.4,7); 
    for y,rr_,co in((4.35,.10,LA),(5.0,.17,RO),(6.2,.09,LA),(6.45,.05,LA)): bola_malla(v,'caja',(0,y,-.55),rr_,co,8,6,.85)
    for s in(1,-1): T([(0,6.1,-.55),(s*1.1,3.98,1.2)],.007,NE,.3,3); T([(0,6.1,-.55),(s*1.1,3.98,-2.3)],.007,NE,.3,3)
    # los que giran
    aspas(v,'molino',.62,3,.13,(.80,.82,.83),.35,.055,2,.6); aspas(v,'turbina',.56,14,.10,(.62,.63,.64),.9,.13,2,.85); v.aro('caja',(0,1.02,2.78),(0,0,1),.62,.035,NE,.5,24,5); v.aro('turbina',(0,0,.03),(0,0,1),.40,.010,(.62,.63,.64),.85,20,3)
    aspas(v,'ventila',.30,6,.13,RO,.6,.06,2,.45)
    for s in(1,-1): v.aro('caja',(s*.70,2.72,1.72),(0,0,1),.34,.030,CR,.8,20,5); v.aro('caja',(s*1.10,.78,1.30),(1,0,0),.27,.022,NE,.5,18,4)
    aspas(v,'ventila_l',.24,5,.12,(.70,.30,.16),.6,.05,0,.5)
    # el capitán: chistera, gafas de aviador, casaca; saluda desde el balcón con el catalejo
    J,cab,_=de_pie(-.25,3.39,1.50,[(.24,.99,.40),(-.24,.93,.38)],0.,man=[((-.3,-.2,1),(0,-1,0),1.2,.06),((.1,-.2,1),(0,-1,0),1.2,.06)]); chi=lambda q,f:np.minimum(np.maximum(np.hypot(q[...,0],q[...,2]+.01)-(.088+.015*ss(.10,.27,q[...,1])),np.maximum(.07-q[...,1],q[...,1]-.275)),np.maximum(np.hypot(q[...,0],q[...,2]*.92+.01)-.150,np.abs(q[...,1]-.074-.02*(q[...,0]/.15)**2)-.006)); gf=lambda q,f:np.minimum(np.hypot(np.maximum(np.hypot(np.abs(q[...,0])-.036,q[...,1]-.105)-.020,0),np.maximum(np.abs(q[...,2]-.092)-.012,0))-.007,np.maximum(np.hypot(q[...,0],q[...,2]+.01)-.100,np.abs(q[...,1]-.105)-.011))
    civil(v,'caja','cabeza',J,cab,Cara(.7,(212,160,130),(70,56,48),barba=1.,bigote=1.,sonrisa=.6,cejas=1.3),C(226,216,190),C(60,48,42),(44,32,26),chaq=C(98,34,40),cuello=C(226,216,190),guantes=(110,74,46),mas=[(chi,lambda q,n:mezcla(*lleno(q,C(38,32,34),.30),(q[...,1]>.082)&(q[...,1]<.125),V(*RO),.2)),(gf,lambda q,n:mezcla(*lleno(q,V(*LA),.85),(np.hypot(np.abs(q[...,0])-.036,q[...,1]-.105)<.021)&(q[...,2]>.09),C(40,90,84),.54))],caras=2600,caras_c=1500,peso=.62,gordo=.4,bota=.12,hi=(.17,.30,.17))
    v.aro('caja',(-.24,4.30,1.98),(0,.35,1),.24,.020,(.40,.24,.14),.35,18,5); T([(-.24,4.30,1.98),(-.24,3.40,2.06)],.035,LA,.8); [T([(-.24,4.30,1.98),(-.24+.31*math.cos(k*1.047),4.30+.30*math.sin(k*1.047),1.98-.11*math.sin(k*1.047))],.010,(.40,.24,.14),.35,4) for k in range(6)]
    pon_rueda(v,'rueda',RR,.26,.27,C(150,110,60),2000,.7,agujeros=8,dibujo='liso')
    o=lambda *c:(lambda q:q+np.array(c)*E)
    v.guarda(lejos=4200,poses={'cabeza':o(*cab),'molino':[o(0,5.45,-.40),o(.55,4.85,-.30)],'turbina':o(0,1.02,2.80),'ventila':[o(s*.70,2.72,1.72) for s in(1,-1)],'ventila_l':[o(s*1.10,.78,1.30) for s in(1,-1)],'rueda':[o(s*VIA,RR,z) for z in(ZD,ZT) for s in(1,-1)]}); print('cabeza',[round(float(a)*E,4) for a in cab])
