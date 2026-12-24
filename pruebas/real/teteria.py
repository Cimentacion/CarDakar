#!/usr/bin/env python3
"""La Tetería (diseño propio): triciclo de té azul con su toldo, sus farolillos y una abuela dándole a los pedales"""
from calle import *
AZ=C(36,112,158); AO=C(24,78,116); PA=C(240,230,206); RO=C(196,34,28)
R1,R2=.345,.355; ZD,ZT,VIA=1.42,-.62,.60; HX,Z0,Z1=.46,-1.10,.02
SE='/usr/share/fonts/opentype/noto/NotoSerifCJK-Bold.ttc'
def mueble(p,f=True):
    z=p[...,2];y=p[...,1];x=np.abs(p[...,0]); d=caja(p,(0,.70,(Z0+Z1)/2),(HX,.30,(Z1-Z0)/2),.012); d=np.minimum(d,caja(p,(0,1.012,(Z0+Z1)/2),(HX+.035,.016,(Z1-Z0)/2+.035),.006)); d=np.minimum(d,caja(p,(0,1.20,-.86),(HX-.02,.19,.22),.010)); d=np.minimum(d,caja(p,(0,1.40,-.86),(HX+.01,.012,.25),.005))
    d=np.minimum(d,np.maximum(np.maximum(np.abs(np.hypot(z-ZT,y-R2)-.40)-.008,np.abs(x-VIA)-.075),.42-y))          # guardabarros
    d=np.minimum(d,caja(p,(0,.86,Z0-.17),(.40,.014,.15),.005))
    if f:
        d=np.where((z>Z1-.02)|(z<Z0+.02),surco(d,caja2(x-.215,y-.70,.185,.235,.01),.007,.008),d); d=np.where((x>HX-.02)&(y<.98),surco(d,caja2(np.abs(z-(Z0+Z1)/2)-.265,y-.70,.235,.235,.01),.007,.008),d); d=np.where((z>-.66)&(y>1.03)&(y<1.38),surco(d,caja2(x-.215,y-1.20,.19,.145,.01),.007,.008),d)
    return d
def p_mue(p,n):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; c,g=vieja(p,n,AZ,3,.35,.55,.40,.35,1.5); ma=((np.abs(y-1.012)<.022)|(np.abs(y-1.40)<.016)|(np.abs(y-.86)<.018)&(z<Z0-.02)); m=madera_(p,n,C(150,104,62),4,0); c=np.where(ma[...,None],m[0],c); g=np.where(ma,m[1],g)
    la=(x>HX-.03)&(np.abs(n[...,0])>.6)&(y<.98); fr=(z>Z1-.03)&(n[...,2]>.6)&(y<.98); at=(z<Z0+.03)&(n[...,2]<-.6)&(y<.98); a=np.where(la,np.where(p[...,0]>0,-z,z),np.where(z>-.5,p[...,0],-p[...,0])); cz=np.where(la,np.where(p[...,0]>0,.54+.265,-.54+.265),.215)-np.where(la,.53,.43)*0
    # cartel de papel con el carácter del té, y el letrero de atrás
    ce=np.where(la,np.where(p[...,0]>0,.54,-.54),0.); u_=a-ce; k=(la|at); pa=caja2(u_,y-.70,.135,.225,.004)<0; c,g=mezcla(c,g,k&pa,PA*(.85+.2*fbm(p,9,4))[...,None],.1); c,g=mezcla(c,g,k*pa*rotulo(u_,y,'茶',.185,0,.795,fuente=SE),C(30,24,22),.1); c,g=mezcla(c,g,k*pa*rotulo(u_,y,'TÉ',.110,0,.590),RO,.1); c,g=mezcla(c,g,k&pa&(caja2(u_,y-.70,.122,.212,.004)>-.004),RO,.1)
    c,g=mezcla(c,g,fr*rotulo(p[...,0],y,'LA TETERÍA',.105,0,.80),PA,.3); return c,g
def toldo(p,f=True):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]+.52; h=2.20+.16*np.clip(1-(x/.80)**2,0,1)-.02*np.cos(z*18)*0; d2=caja2(p[...,0],z,.80,.86,.05); sab=np.maximum(np.abs(y-h)-.010,d2)*.8; on=.035*np.cos(np.where(np.abs(d2-0)<.2,(p[...,0]+z*1.0)*0,0)); a=np.where(x*1.075>np.abs(z),z,p[...,0]); vu=np.maximum(np.maximum(np.abs(d2+.004)-.009,y-h),2.075-.035*np.abs(np.sin(a*math.pi/.20))-y+.0)
    d=np.minimum(sab,vu); return d-(.010*(fbm(p*V(1,.5,1),7,3)-.5) if f else 0)
def p_tol(p,n):
    c,g=tela(p,n,C(26,104,156),3); y=p[...,1]; c,g=mezcla(c,g,ss(.55,.75,fbm(p,4,6))*.4,C(120,150,160),.05); a=np.where(np.abs(n[...,0])>np.abs(n[...,2]),np.where(p[...,0]>0,-p[...,2],p[...,2])-np.where(p[...,0]>0,.52,-.52),np.where(p[...,2]>-.5,p[...,0],-p[...,0])); k=(np.abs(n[...,1])<.5); c,g=mezcla(c,g,k*rotulo(a,y,'茶  茶  茶  茶',.092,0,2.135,fuente=SE),PA,.1); return mezcla(c,g,(np.abs(n[...,1])<.6)&(y<2.062+.0),C(236,226,200),.05)
def tetera(p,f=True):
    q=p-V(-.16,1.03,-.38); d=elip(q,(0,.135,0),(.135,.115,.135)); d=np.maximum(d,.005-q[...,1]); d=u(d,caps(q,(0,.23,0),(0,.245,0),.055,.05),.02); d=np.minimum(d,bola(q,(0,.285,0),.022)); d=u(d,cadena(q,[(.10,.10,.0,.035),(.18,.16,0,.024),(.21,.25,0,.018)],.01),.02); return np.minimum(d,cadena(q,[(-.10,.21,0,.012),(-.12,.33,0,.012),(0,.38,0,.013),(.12,.33,0,.012),(.10,.21,0,.012)],.01))
if __name__=='__main__':
    E=1.40; v=Vehiculo('teteria',E,1408); T=lambda pts,r,c=tuple(AZ),g=.42,l=6,pa='caja':v.tubo(pa,pts,r,c,g,l)
    v.pon('caja',lambda p:mueble(p,False),(-.72,.36,-1.46),(.72,1.44,.10),.0135,2600,p_mue,mueble,1.05,ao=.13)
    v.pon('caja',lambda p:toldo(p,False),(-.86,1.98,-1.44),(.86,2.42,.40),.0155,1700,p_tol,toldo,.85,ao=.1)
    v.pon('caja',tetera,(-.34,1.02,-.56),(.10,1.46,-.20),.0085,800,lambda p,n:metal(p,n,(196,118,70),.88,3,.3),None,1.,ao=.05)
    # bici: cuadro doble, horquilla, manillar, sillín, faro y transmisión
    PED=(0,.42,.62); T([(0,.40,.62),(0,.92,1.16)],.024); T([(0,.62,.30),(0,1.04,1.13)],.020); T([(0,.40,.62),(0,.90,.24)],.022); T([(0,.40,.62),(0,.42,.0)],.022); T([(0,.86,.26),(0,.80,.02)],.018)
    T([(0,.88,1.17),(0,1.16,1.09)],.026,pa='delante') if False else None
    o_=lambda *a:tuple(np.array(a)-np.array([0,R1,ZD])); 
    for s in(1,-1): T([o_(s*.055,R1,ZD),o_(s*.055,.74,ZD-.17),o_(0,.80,ZD-.20)],.014,pa='delante')
    T([o_(0,.78,ZD-.20),o_(0,1.12,ZD-.32)],.020,pa='delante'); T([o_(-.30,1.13,ZD-.52),o_(-.26,1.17,ZD-.38),o_(-.08,1.12,ZD-.31),o_(.08,1.12,ZD-.31),o_(.26,1.17,ZD-.38),o_(.30,1.13,ZD-.52)],.013,(.75,.76,.78),.9,pa='delante')
    gb=lambda p:np.maximum(np.maximum(np.abs(np.hypot(p[...,1],p[...,2])-.385)-.007,np.abs(p[...,0])-.045),np.maximum(.10-p[...,1],p[...,2]-.30)); v.pon('delante',gb,(-.07,.06,-.42),(.07,.42,.34),.010,200,lambda p,n:vieja(p,n,AZ,2,.4,.5,.4,-9,9),None,.6)
    torno_eje(v,'delante',[(.01,-.09),(.05,-.06),(.062,0),(.055,.004)],o_(0,.98,ZD-.17),(0,0,1),10,(.80,.81,.83),.92); torno_eje(v,'luz_faro',[(.055,.004),(.001,.018)],o_(0,.98,ZD-.17),(0,0,1),10,(1.,.96,.8),.5)
    v.pon('caja',lambda p:u(elip(p,(0,.935,.20),(.105,.040,.12)),elip(p,(0,.945,.33),(.040,.030,.12)),.03),(-.13,.87,.05),(.13,1.0,.48),.010,160,lambda p,n:cuero(p,n,(70,42,28),3),None,.6); T([(0,.70,.31),(0,.92,.22)],.016,(.7,.7,.72),.85)
    T([(-VIA,R2,ZT),(VIA,R2,ZT)],.020,(.4,.4,.42),.6); [T([(s*.40,R2,ZT),(s*.40,.44,ZT)],.02,(.3,.3,.32),.5) for s in(1,-1)]
    T([(-.05,0,0),(.05,0,0)],.018,(.6,.6,.62),.9,pa='platos'); v.aro('platos',(-.03,0,0),(1,0,0),.085,.009,(.7,.7,.72),.9,16,5); [T([(s*.045,0,0),(s*.065,s*.135,0)],.010,(.7,.7,.72),.9,5,'platos') for s in(1,-1)]; caja_malla(v,'pedal',(0,0,0),(.048,.012,.040),(.10,.10,.11),.3)
    # postes, farolillos aparte, botellas, vasos, pizarras y cesta de fruta
    for s in(1,-1):
        for z in(-1.05,-.03): T([(s*.44,1.0,z),(s*.44,2.19,z)],.015,(.34,.20,.13),.3)
    r=np.random.default_rng(4)
    for k in range(6): x=-.36+.145*k; torno_malla(v,'caja',[(.040,1.41),(.042,1.60),(.014,1.67),(.014,1.72),(.001,1.72)],(x,0,-.86+.04*(k%2)),8,[(.80,.30,.10),(.90,.80,.56),(.30,.42,.16),(.70,.12,.10),(.88,.62,.20),(.36,.22,.14)][k],.55); torno_malla(v,'caja',[(.0425,1.47),(.0425,1.56)],(x,0,-.86+.04*(k%2)),8,(.95,.92,.82),.1)
    for k in range(4): torno_malla(v,'caja',[(.024,1.03),(.030,1.12),(.026,1.12),(.001,1.10)],(.16+.085*k,0,-.20-.05*(k%2)),7,(.86,.60,.28) if k%2 else (.62,.74,.34),.6)
    torno_malla(v,'caja',[(.10,.875),(.15,.98),(.135,.98),(.001,.94)],(-.18,0,Z0-.17),9,(.62,.44,.26),.1); [bola_malla(v,'caja',(-.18+.075*math.cos(k*1.05),1.0+.02*(k%2),Z0-.17+.075*math.sin(k*1.05)),.042,[(.95,.56,.10),(.86,.78,.20),(.40,.62,.22)][k%3],6,4,.35) for k in range(6)]
    piz=lambda p:caja(gira(p,'x',.22,(0,.88,Z0-.10)),(.17,1.05,Z0-.10),(.15,.17,.010),.004); v.pon('caja',piz,(-.02,.84,Z0-.24),(.36,1.26,Z0+.06),.0095,120,lambda p,n:(lambda a,cg:mezcla(*mezcla(*mezcla(*cg,rotulo(a,p[...,1],'TÉ 1 €',.062,-.17,1.11),PA,.1),rotulo(a,p[...,1],'MUY CALIENTE',.030,-.17,1.03),C(240,190,90),.1),(np.abs(a+.17)>.137)|(np.abs(p[...,1]-1.05)>.152),C(150,104,62),.2))(-p[...,0],lleno(p,C(34,46,42),.1)),None,1.1)
    fa=lambda p,f=True:u(elip(p,(0,-.16,0),(.105,.100,.105))+.005*np.abs(np.cos(6*np.arctan2(p[...,0],p[...,2])))*ss(.02,.08,np.hypot(p[...,0],p[...,2])),cil(p,(0,-.265,0),(0,-.055,0),.045,.004),.004); v.pon('farol',lambda p:np.minimum(fa(p),np.minimum(cil(p,(0,-.06,0),(0,.0,0),.006),caps(p,(0,-.27,0),(0,-.38,0),.016,.022))),(-.13,-.42,-.13),(.13,.02,.13),.010,330,lambda p,n:mezcla(*mezcla(*lleno(p,C(226,40,26),.35),np.abs(ang(np.arctan2(p[...,0],p[...,2]),12))<.05,C(120,14,14),.2),(np.hypot(p[...,0],p[...,2])<.052)|(p[...,1]<-.27),C(240,190,60),.5),None,1.2,ao=.03)
    rueda_radios(v,'rueda',R2,.042,(.60,.60,.60),n=18,ancho=.08); rueda_radios(v,'rueda_d',R1,.042,(.60,.60,.60),n=18,ancho=.08)
    MU,BA=manos_manillar((0,1.142,ZD-.47),.015,(0,1,-.2),.285); MU=[MU[0],MU[1]]; J,cab=sentado(0,1.0,.18,MU,[(.1,.4,.7),(-.1,.4,.7)],barra=BA,echado=-.16); FL=lambda q,n,c,g:mezcla(*mezcla(c,g,np.hypot(rep(q[...,0]+.02,.075),rep(q[...,1],.075))<.020,C(250,214,90),.05),np.hypot(rep(q[...,0]+.057,.075),rep(q[...,1]+.037,.075))<.016,C(240,240,236),.05)
    som=lambda q,f:u(np.maximum(np.maximum(np.hypot(q[...,0],q[...,2]+.01)-.205,np.abs(q[...,1]-.070+.22*np.maximum(np.hypot(q[...,0],q[...,2]+.01)-.10,0))-.006),-9.),np.maximum(elip(q,(0,.080,-.008),(.096,.085,.110)),.062-q[...,1]),.012)-(.002*np.sin(np.hypot(q[...,0],q[...,2]+.01)*420) if f else 0)
    civil(v,'caja','cabeza',J,cab,Cara(.95,(222,170,130),(206,204,200),mujer=1.,sonrisa=.9,cejas=.8),C(150,40,92),C(40,46,60),(30,30,34),mira=(0,.03,1),mas=[(som,lambda q,n:mezcla(*tela(q,n,C(224,196,132),3),(np.abs(q[...,1]-.080)<.012)&(np.hypot(q[...,0],q[...,2])<.12),C(180,40,40),.1))],dibujo=FL,manga=1.7,caras=2000,caras_c=1700,peso=.8,gordo=.45,ancho=.94,pecho=.35,piernas=False,hi=(.22,.19,.22))
    pierna_suelta(v,'p',C(40,46,60),(30,30,34),muslo=.40,pierna=.40)
    o=lambda c:(lambda q:q+np.array(c)*E); H=[(s*.09,.985,.22) for s in(1,-1)]; FA=[(s*.76,2.07,z) for z in(.30,-1.34) for s in(1,-1)]
    v.guarda(lejos=2600,poses={'cabeza':o(cab),'delante':o((0,R1,ZD)),'rueda_d':o((0,R1,ZD)),'rueda':[o((s*VIA,R2,ZT)) for s in(1,-1)],'platos':o(PED),'pedal':[],'farol':[o(q) for q in FA],'p_muslo':[],'p_pierna':[]}); print('cabeza',[round(float(a)*E,4) for a in cab],'caderas',[round(a*E,4) for a in H[0]],'platos',[round(a*E,4) for a in PED],'rueda',[round(a*E,4) for a in(VIA,R1,R2,ZD,ZT)],'farol',[[round(a*E,3) for a in q] for q in FA])
