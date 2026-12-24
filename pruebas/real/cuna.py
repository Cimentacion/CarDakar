#!/usr/bin/env python3
"""La Cuña (diseño propio): buggy de tubo con una rampa de chapa por delante, para pasar por debajo del que venga"""
from piezas_circo import *
OX=(132,112,96); AM=C(236,186,34); NEG=C(30,30,32); RO=C(190,44,30)
RD,RT=.36,.43; ZD,ZT=.92,-1.28; XD,XT=.86,.92
def yr(z): return it(z,[-.62,-.25,.2,.9,1.6,2.15,2.32],[1.00,.86,.70,.50,.30,.115,.09])
def wr(z): return it(z,[-.70,-.2,.45,.50,1.30,1.36,1.62,2.0,2.32],[.60,.60,.58,.56,.56,.98,1.06,1.02,.66])
def rampa(p,f=True):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; w=wr(z); d=np.maximum(np.maximum(y-yr(z),x-w)*.8,np.maximum(np.maximum(-.66-z,z-2.32),np.maximum(.10-y,(yr(z)-.30-.35*ss(1.3,-.3,z))-y))); d=np.maximum(d,(z-2.32)+.25*(y-.09)); 
    # aletas de los lados, que guían al que sube
    al=ext(poli(z,y,[(-.90,.80),(-.62,1.24),(.35,.86),(.95,.62),(.95,.50),(-.4,.62)],.02),x-.60-.10*np.clip(y-.6,0,1),.030,.01); d=np.minimum(d,al)
    if f:
        d=np.where(np.abs(y-yr(z))<.05,surco(d,np.minimum(np.abs(z-1.32),np.minimum(np.abs(z-.42),x-.0+9.*(z>1.3))),.012,.014),d); d=np.where((np.abs(y-yr(z))<.05),bulto(d,np.abs(x-w+.05),.020,.010),d); d=np.where((np.abs(y-yr(z))<.04)&(z<1.25),d-.010*((np.abs(rep(z+x*.0,.13))<.025)&(np.abs(x-.30)<.15)),d); d=np.where(np.abs(y-yr(z))<.05,d-.010*(np.hypot(x-w+.10,rep(z,.19))<.018),d); d=d-.006*(fbm(p,4,3)-.5)
    return d
def p_ramp(p,n):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; c,g=metal(p,n,OX,.60,3,.8); a=fbm(p,3,5); c=c*(.65+.6*a)[...,None]; c,g=mezcla(c,g,ss(.50,.66,fbm(p,5,7))*.75,C(110,66,40),.12); ar=n[...,1]>.6; ra=ss(.50,.62,ruido(p*V(26,1,.9),1.,4))*ss(.2,.9,z); c,g=mezcla(c,g,ar*ra*.75,C(196,190,182),.82)
    ch=((z+x*.8)%.44)<.22; c,g=mezcla(c,g,ar*(z>1.42)*ch*ss(.62,.45,fbm(p,6,9)),AM,.35); c,g=mezcla(c,g,ar*(z>1.42)*(~ch)*ss(.60,.45,fbm(p,6,9))*.8,NEG,.3); c,g=mezcla(c,g,ar*(z<1.22)*(z>.52)*rotulo(p[...,0],-(z-.87),'SUBE',.24,0,0)*ss(.70,.45,fbm(p,9,4)),C(236,230,214),.3)
    la=(x>.56)&(np.abs(n[...,0])>.5)&(z<.95); rx=np.where(p[...,0]>0,-z,z); sg=np.where(p[...,0]>0,-1,1); return mezcla(c,g,la*rotulo(rx,y,'LA CUÑA',.15,sg*-.10,.84)*ss(.70,.45,fbm(p,9,4)),AM,.35)
def bajos(p,f=True):
    e=esp(p); x,y,z=e[...,0],p[...,1],p[...,2]; d=caja(p,(0,.36,-.70),(.56,.09,.98),.03); d=np.minimum(d,np.maximum(np.maximum(x-.58,np.abs(z+.55)-.16-.0),np.maximum(.42-y,y-1.02)*1.)*1.); d=np.minimum(d,cil(p,(-XT,RT,ZT),(XT,RT,ZT),.055,.01)); d=np.minimum(d,cil(p,(-XD,RD,ZD),(XD,RD,ZD),.045,.01)); d=np.minimum(d,elip(p,(0,RT,ZT),(.20,.17,.19)))
    for a,b in(((.50,.40,.55),(.76,RD,ZD)),((.50,.40,1.20),(.76,RD,ZD)),((.50,.42,-.85),(.80,RT,ZT)),((.50,.42,-1.65),(.80,RT,ZT))): d=np.minimum(d,caps(e,a,b,.030))
    return d
def motor(p,f=True):
    """un V8 al aire, detrás"""
    e=esp(p); d=caja(p,(0,.66,-1.32),(.20,.20,.40),.04)
    for i in range(4): z=-1.62+i*.20; d=np.minimum(d,cilindro(e,(.10,.72,z),(.33,.98,z),.075,f,.026,.018)); d=np.minimum(d,cadena(e,[(.32,.82,z,.028),(.46,.80,z-.05,.028),(.50,.66,z-.16,.030)],.01))
    q=gira(e,'z',-.72,(.36,1.01,-1.32)); d=np.minimum(d,caja(q,(.36,1.03,-1.32),(.075,.035,.40),.03)); d=np.minimum(d,cadena(e,[(.50,.66,-1.2,.05),(.50,.62,-1.9,.055),(.50,.66,-2.22,.055)],.01)); d=np.minimum(d,caja(p,(0,1.02,-1.32),(.11,.07,.30),.03)); d=np.minimum(d,cil(p,(0,1.08,-1.32),(0,1.22,-1.32),.17,.03)); return np.minimum(d,cil(p,(0,.62,-.94),(0,.62,-.86),.14,.01))
def p_mot(p,n): e=esp(p); y=p[...,1]; c,g=metal(p,n,(150,148,144),.72,7,.5); c,g=mezcla(c,g,(y>1.07)&(e[...,0]<.2),C(206,46,30),.45); q=gira(e,'z',-.72,(.36,1.01,-1.32)); c,g=mezcla(c,g,np.abs(caja(q,(.36,1.03,-1.32),(.075,.035,.40),.03))<.006,C(206,46,30),.45); return mezcla(c,g,(e[...,0]>.42)&(y<.80),C(150,112,80),.62)
if __name__=='__main__':
    E=1.16; v=Vehiculo('cuna',E,1408); f0=lambda f:(lambda p:f(p,False)); T=lambda pa,pts,r,c=(.40,.33,.28),g=.56,l=7:v.tubo(pa,pts,r,c,g,l)
    v.pon('caja',f0(rampa),(-1.12,.03,-.94),(1.12,1.30,2.40),.021,2200,p_ramp,rampa,1.1,ao=.08); v.pon('caja',bajos,(-.98,.20,-1.76),(.98,1.06,1.30),.018,1600,lambda p,n:vieja(p,n,NEG*1.4,4,.7,.6,.35,.1,.8),None,.55,ao=.12); v.pon('caja',f0(motor),(-.62,.42,-2.30),(.62,1.26,-.84),.0125,3000,p_mot,motor,.85,ao=.07)
    pon_rueda(v,'rueda',RT,.34,.21,C(150,140,128),2000,1.0,agujeros=8,dibujo='taco',h=.0115)
    # jaula
    for s in(1,-1):
        T('caja',curva([(s*.60,.90,.28),(s*.60,1.22,.05),(s*.54,1.72,-.28),(s*.50,1.84,-.55),(s*.50,1.82,-.80)],5),.030); T('caja',[(s*.50,1.82,-.80),(s*.56,.45,-.88)],.030); T('caja',[(s*.50,1.82,-.80),(s*.52,1.10,-1.78),(s*.50,.45,-1.86)],.026); T('caja',[(s*.58,1.20,-.86),(s*.60,1.12,.10)],.024); T('caja',[(s*.50,1.82,-.80),(-s*.54,.75,-.88)],.020)
        T('caja',[(s*.60,.90,.28),(s*.60,.45,.10)],.028); T('caja',[(s*.78,.95,ZT-.05),(s*.62,.60,ZT-.05)],.022); 
        P=np.array([(s*(.74+.034*math.cos(a)),.52+.42*t,ZT-.18+.034*math.sin(a)) for t,a in[(k/40,k/40*math.tau*7) for k in range(41)]]); T('caja',P,.010,(.85,.15,.10),.45,4)
    T('caja',[(-.50,1.83,-.60),(.50,1.83,-.60)],.026); T('caja',[(-.50,1.82,-.80),(.50,1.82,-.80)],.028); T('caja',[(-.51,1.10,-1.78),(.51,1.10,-1.78)],.024); T('caja',[(-.60,1.0,.20),(.60,1.0,.20)],.024)
    for i in range(3): x=(i-1)*.30; torno_dir(v,'caja',[(.05,-.10),(.10,-.06),(.105,.03),(.09,.03)],(x,1.92,-.55),(0,.02,1),10,(.14,.14,.15),.5); torno_dir(v,'luz_faro',[(.092,.0),(.0,.012)],(x,1.92,-.518),(0,.02,1),10,(1.,.95,.78))
    # banderola
    T('caja',[(-.46,1.8,-.82),(-.50,3.2,-.90)],.009,(.8,.8,.8)); 
    # asientos, tablero, volante y piloto con casco
    v.pon('caja',lambda p:np.minimum(u(caja(esp(p),(.27,.60,-.30),(.20,.07,.22),.05),caja(gira(esp(p),'x',-.22,(.27,.6,-.5)),(.27,.92,-.52),(.20,.30,.05),.05),.05),u(caja(p,(0,.86,.16),(.55,.13,.05),.03),9.+0*p[...,0])),(-.60,.48,-.72),(.60,1.30,.28),.0125,900,lambda p,n:mezcla(*cuero(p,n,(40,38,38),3),(p[...,2]>.04)&(n[...,2]<-.5)&(np.hypot(rep(p[...,0],.15),p[...,1]-.90)<.052),(lambda r:np.where((r<.040)[...,None],C(16,16,18),C(206,206,206)))(np.hypot(rep(p[...,0],.15),p[...,1]-.90)),.5),None,.7)
    VO=(.27,1.02,-.02); VE=(0,.35,-.94); v.pon('caja',lambda p:np.minimum(volante(p,VO,VE,.150,.014),caps(p,VO,(.27,.90,.14),.020)),(.08,.84,-.12),(.46,1.20,.18),.009,420,lambda p,n:lleno(p,NEG,.35),None,.6,ao=.02)
    MU,BA=manos_volante(VO,VE,.150,.014,.1); J,cab=sentado(.27,.735,-.36,MU,[(.38,.41,.16),(.16,.41,.16)],echado=.10,barra=BA,muslo=.42,pierna=.42,abre=.05)
    def casq(q,f=True): d=elip(q,(0,.030,-.008),(.122,.132,.140)); d=u(d,elip(q,(0,-.052,.040),(.082,.060,.100)),.03); d=np.maximum(d,-.115-q[...,1]); d=res(d,np.maximum(np.maximum(np.abs(q[...,1]-.012)-.046,.045-q[...,2]),-(lon(q)-.112)),.006); return d-(.006*(np.abs(q[...,0])<.012)*(q[...,1]>.05) if f else 0)
    def vis(q,f=True): return np.maximum(np.abs(elip(q,(0,.030,-.008),(.112,.122,.132)))-.004,np.maximum(np.abs(q[...,1]-.012)-.052,.03-q[...,2]))
    def p_casq(q,n): c,g=lleno(q,AM,.47); c,g=mezcla(c,g,(np.abs(q[...,0])<.034),NEG,.47); c,g=mezcla(c,g,(np.hypot(np.abs(q[...,2])+.0,q[...,1]-.03)<.040)&(np.abs(q[...,0])>.08),RO,.47); return mezcla(c,g,ss(.60,.72,fbm(q,30,3))*.6,C(120,100,74),.15)
    def mono(q,n,c,g): return mezcla(*mezcla(c,g,np.abs(q[...,0])<.012,C(210,210,210),.6),np.abs(q[...,1]+.10)<.018,AM,.1)
    civil(v,'caja','cabeza',J,cab,Cara(.5,(196,146,112),(40,30,26),barba=.6),RO*.9,RO*.9,zap=(30,30,30),mas=[(casq,p_casq),(vis,lambda q,n:lleno(q,C(20,34,50),.49))],guantes=(34,32,32),caras=3000,caras_c=1500,peso=.85,gordo=.2,h=.0125,cab_h=.0065,dibujo=mono,cuello=None,manga=1.8,lo=None) if False else civil(v,'caja','cabeza',J,cab,Cara(.5,(196,146,112),(40,30,26),barba=.6),RO*.9,RO*.9,zap=(30,30,30),mas=[(casq,p_casq),(vis,lambda q,n:lleno(q,C(20,34,50),.49))],guantes=(34,32,32),caras=3000,caras_c=1500,peso=.85,gordo=.2,h=.0125,cab_h=.0065,dibujo=mono,cuello=None,manga=1.8,hi=(.14,.18,.18))
    bandera(v,(0,0,0),.34,.22,lambda a,b:(.94,.42,.08),pico=.9)
    o=lambda *c:(lambda q:q+np.array(c)*E); v.guarda(lejos=2600,poses={'cabeza':o(*cab),'rueda':[o(XD*s,RD+.0,ZD) for s in(1,-1)]+[o(XT*s,RT,ZT) for s in(1,-1)],'bandera':o(-.50,3.19,-.90)}); print('cabeza',np.round(np.array(cab)*E,4))
