#!/usr/bin/env python3
"""La Goma (diseño propio): semirrígida negra con cuatro motores, fardos hasta arriba y tres con pasamontañas que dicen que van de pesca"""
from orugas import *
from choque import volante,bola_malla
NEG=C(38,40,43); GRI=C(104,110,116); CAS=C(206,208,204); NAR=C(236,104,20)
YB=.64; TR=.245
RUTA=[(.88,YB,-3.15),(.90,YB,-2.0),(.90,YB,-.6),(.90,YB+.01,.8),(.86,YB+.04,1.7),(.70,YB+.12,2.5),(.42,YB+.22,3.06),(0,YB+.28,3.30)]
CU=np.array(curva(RUTA,6)); ZU=CU[:,2]
def xt(z): return np.interp(z,ZU,CU[:,0]).astype(F)
def yt(z): return np.interp(z,ZU,CU[:,1]).astype(F)
def tubos(p,f=True):
    """flotadores: goma con sus refuerzos, el verduguillo y las asas"""
    e=esp(p); d=None; P=[tuple(q) for q in CU[::3]]+[tuple(CU[-1])]
    for a,b in zip(P[:-1],P[1:]): q=caps(e,a,b,TR); d=q if d is None else np.minimum(d,q)
    d=np.minimum(d,cadena(e,[(.88,YB,-3.12,TR),(.88,YB,-3.42,.11)],.0)); 
    if f:
        z=p[...,2]; r=e[...,0]-xt(z); h=p[...,1]-yt(z); d=np.where(z<2.9,bulto(d,np.where(r>0,h+.02,9.),.034,.018),d); d=np.where(z<2.4,bulto(d,np.where(r>0,h-.145,9.),.012,.006),d)
        for zz in(-2.35,-.95,.55,1.75): d=np.where(np.abs(z-zz)<.1,bulto(d,z-zz,.030,.007),d)
    return d
def p_tubos(p,n):
    e=esp(p); z=p[...,2]; h=p[...,1]-yt(z); r=e[...,0]-xt(z); c,g=lleno(p,NEG,.30); a=fbm(p,5,3); c=c*(.85+.35*a)[...,None]; c,g=mezcla(c,g,(r>0)&(np.abs(h+.02)<.036)&(z<2.9),C(16,16,17),.18); c,g=mezcla(c,g,(z>2.35),GRI*.8,.3)
    for zz in(-2.35,-.95,.55,1.75): c,g=mezcla(c,g,np.abs(z-zz)<.031,C(20,20,22),.25)
    rx=np.where(p[...,0]>0,-z,z); sg=np.where(p[...,0]>0,-1,1); c,g=mezcla(c,g,(r>.03)*(h>-.0)*rotulo(rx,h,'PESCA DEPORTIVA',.115,sg*-.20,.088)*ss(.22,.40,fbm(p,14,5)),C(232,232,226),.3); c,g=mezcla(c,g,ss(.60,.78,fbm(p*V(2,5,2),3,8))*.45,C(150,146,136),.1); return mezcla(c,g,(z<-3.18),C(70,72,74),.3)
def casco(p,f=True):
    """fibra en V, con su popa y la bañera"""
    e=esp(p); x=e[...,0];y=p[...,1];z=p[...,2]; w=np.maximum(xt(z)-.02,.0); qu=.06+.30*ss(1.5,3.3,z)**1.4; d=np.maximum(np.maximum(x-w,(qu+.40*x-y)*.92),np.maximum(y-.60,-3.12-z)); d=np.maximum(d,z-3.18); de=np.maximum(np.maximum(x-w+.10,.43-y),np.maximum(-3.0-z,z-2.55)); d=res(d,de,.01)
    if f: q=.40*x; d=np.where(y<.40,bulto(d,np.abs(x-.30)-.0,.022,.014),d); d=np.where(y<.45,bulto(d,np.abs(x-.58)-.0,.020,.014),d); d=np.where((y>.40)&(y<.46)&(x<.8),d-.0025*(np.sin(p[...,0]*90)*np.sin(z*90)>.2),d)
    return d
def p_casco(p,n): y=p[...,1]; c,g=chapa(p,n,CAS,.4,.02,.44,2,.05,.4); k=(y>.415)&(n[...,1]>.6); c,g=mezcla(c,g,k,C(92,96,100),.15); c,g=mezcla(c,g,k*ss(.48,.7,fbm(p,4,5))*.6,C(130,116,92),.05); return mezcla(c,g,(p[...,2]<-3.0)&(y>.40),C(60,62,64),.3)
def consola(p,f=True):
    d=caja(p,(0,.80,-.58),(.46,.40,.20),.05); d=u(d,caja(gira(p,'x',-.45,(0,1.18,-.62)),(0,1.20,-.62),(.44,.10,.14),.04),.03); d=np.minimum(d,caja(p,(0,.78,-1.48),(.52,.36,.13),.05)); 
    for s in(-.25,.25): d=np.minimum(d,u(caja(p,(s,1.16,-1.46),(.22,.05,.15),.045),caja(p,(s,1.34,-1.58),(.21,.20,.045),.04),.03))
    if f: d=np.where(p[...,2]>-.45,surco(d,caja2(p[...,0],p[...,1]-.72,.30,.20,.03),.007,.008),d)
    return d
def p_cons(p,n):
    y=p[...,1];z=p[...,2]; c,g=chapa(p,n,CAS,.3,.02,.42,6,.4,1.); a=(z<-1.30)&(y>1.10); c,g=mezcla(c,g,a,NEG*1.1,.3); c,g=mezcla(c,g,a&(np.abs(rep(p[...,0],.10))<.005),C(200,80,20),.3); q=gira(p,'x',-.45,(0,1.18,-.62)); pa=(z>-.85)&(z<-.45)&(y>1.10)&(n[...,2]<.2)
    c,g=mezcla(c,g,pa,C(34,36,40),.3); 
    for s in(-.24,.24): m=pa&(np.abs(p[...,0]-s)<.11)&(np.abs(q[...,2]+.62)<.085); c,g=mezcla(c,g,m,C(20,60,90),.48); c,g=mezcla(c,g,m*ss(.012,.004,np.abs(np.hypot(p[...,0]-s,q[...,2]+.62)-.05)),C(90,230,150),.48)
    return c,g
def arco(p):
    e=esp(p); d=cadena(e,[(.72,.62,-2.35,.026),(.74,1.30,-2.42,.026),(.62,1.92,-2.50,.026)],.01); d=np.minimum(d,caps(p,(-.62,1.93,-2.50),(.62,1.93,-2.50),.026)); d=np.minimum(d,caps(e,(.735,1.25,-2.42),(.72,.62,-2.75),.020)); d=np.minimum(d,cil(p,(0,1.95,-2.50),(0,2.10,-2.50),.26,.05)); d=np.minimum(d,caja(e,(.42,2.0,-2.46),(.09,.045,.04),.015)); return np.minimum(d,caps(p,(0,1.30,-2.42),(0,1.93,-2.50),.0001))
def motor(p,f=True):
    """fueraborda; origen en el soporte del espejo de popa"""
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; q=gira(p,'x',.06,(0,0,0)); pr=poli(z,y,[(.06,.12),(.08,.42),(-.02,.70),(-.22,.76),(-.44,.70),(-.50,.42),(-.40,.12)],.03); w=it(y,[.08,.2,.45,.65,.80],[.115,.150,.155,.135,.08]); d=ext(pr,p[...,0],w,.055); d=u(d,ext(poli(z,y,[(-.04,-.40),(-.02,.15),(-.34,.15),(-.30,-.40)],.02),p[...,0],.060,.03),.03); d=np.minimum(d,ext(poli(z,y,[(-.02,-.42),(.0,-.38),(-.46,-.38),(-.46,-.42)],.004),p[...,0],.11,.006)); d=u(d,elip(p,(0,-.52,-.20),(.055,.055,.22)),.02); d=u(d,ext(poli(z,y,[(-.10,-.50),(-.28,-.50),(-.26,-.68),(-.18,-.68)],.004),p[...,0],.012,.004),.01); d=np.minimum(d,caja(p,(0,.10,.06),(.10,.14,.05),.01))
    a=np.arctan2(p[...,0],y+.52); r=np.hypot(p[...,0],y+.52); d=np.minimum(d,np.maximum(np.maximum(np.abs(ang(a+(z+.45)*3.,3)*r)-.035,np.abs(z+.45+.25*ang(a,3)*r)-.008),r-.13))
    if f: d=np.where((y>.1)&(x>.05),surco(d,y-.30-.10*(z+.2),.007,.007),d); d=np.where((z<-.30)&(y>.50)&(y<.72),d+.010*ss(.3,.8,np.abs(np.sin(y*math.pi/.05))),d)
    return d
def p_motor(p,n):
    y=p[...,1];z=p[...,2]; c,g=lleno(p,C(24,25,28),.46); c=c*(.85+.3*fbm(p,5,2))[...,None]; b=y-.30-.10*(z+.2); la=(np.abs(n[...,0])>.5); c,g=mezcla(c,g,la&(np.abs(b-.055)<.018)&(z<.05),NAR,.45); c,g=mezcla(c,g,la&(np.abs(b-.092)<.008)&(z<.05),C(236,236,232),.45); rx=np.where(p[...,0]>0,-z,z); sg=np.where(p[...,0]>0,1,-1); c,g=mezcla(c,g,la*rotulo(rx,b,'TORMENTA',.062,sg*.21,.200),C(240,240,236),.45); c,g=mezcla(c,g,la*rotulo(rx,b,'350',.085,sg*.12,-.070),NAR,.45); c,g=mezcla(c,g,(y<.10),C(52,54,58),.35); return mezcla(c,g,(z<-.42)&(y<-.38),C(190,192,194),.85)
FD=[]; _R=np.random.default_rng(4)
for k in range(4):
    for j,x in enumerate((-.42,.0,.42)): FD.append((x+_R.uniform(-.02,.02),.575,.28+k*.50+_R.uniform(-.02,.02),_R.uniform(-.05,.05)))
for k in range(3):
    for x in(-.22,.22): FD.append((x+_R.uniform(-.03,.03),.845,.50+k*.50,_R.uniform(-.12,.12)))
FD.append((.02,1.11,.72,.2)); FD.append((-.03,1.11,1.25,-.1))
def fardo1(q,f=True):
    """fardo envuelto en arpillera y atado"""
    d=caja(q,(0,0,0),(.200,.130,.235),.045); 
    if f: d=d-.006*(fbm(q,9,2)-.5); d=bulto(d,q[...,0]-.02,.014,.010); d=bulto(d,q[...,2]-.03,.014,.010)
    return d
def loc_f(p,k): x,y,z,a=FD[k]; q=gira(p,'y',a,(x,y,z)); return q-V(x,y,z)
def fardos(p,f=True): return np.minimum.reduce([fardo1(loc_f(p,k),f) for k in range(len(FD))])
def p_fardo(q,n,s=0): c,g=lleno(q,C(168,134,88),.06); a=fbm(q,7,s); r=(np.abs(np.sin(q[...,0]*170))<.25)|(np.abs(np.sin(q[...,2]*170+q[...,1]*170))<.25); c=c*(.72+.5*a)[...,None]*(1-.18*r)[...,None]; return mezcla(c,g,(np.abs(q[...,0]-.02)<.013)|(np.abs(q[...,2]-.03)<.013),C(214,196,150),.1)
def p_fardos(p,n):
    D=np.stack([fardo1(loc_f(p,k),False) for k in range(len(FD))]); i=np.argmin(D,0); c=np.zeros_like(p); g=np.zeros(len(p),F)
    for k in range(len(FD)):
        m=i==k
        if m.any(): a,b=p_fardo(loc_f(p[m],k),n[m],k); t=[1.,.86,1.08,.94][k%4]; c[m]=a*t if k%5 else lleno(p[m],C(44,46,50),.40)[0]*(.8+.5*fbm(p[m],9,k))[...,None]; g[m]=b if k%5 else .42
    return c,g
def garrafas(p):
    d=9.
    for i,(x,z) in enumerate([(-.62,-2.05),(-.62,-1.72),(.62,-2.05),(.62,-1.72),(-.20,-2.62),(.20,-2.62),(.0,-2.28)]): k=caja(p,(x,.60,z),(.125,.17,.10),.03); k=u(k,cil(p,(x+.06,.76,z),(x+.06,.80,z),.025,.005),.004); k=res(k,caja(p,(x-.03,.735,z),(.055,.022,.2),.01),.006); d=np.minimum(d,k)
    return d
def pasamontanas(q,fino=True):
    x,y,z=q[...,0],q[...,1],q[...,2]; e=elip(q,(0,.030,-.012),(.090,.112,.112)); e=u(e,elip(q,(0,-.045,.030),(.070,.080,.082)),.04); e=u(e,caps(q,(0,-.08,-.02),(0,-.19,-.04),.066,.072),.03); d=np.maximum(e,-(e+.010)); d=res(d,np.maximum(caja2(x,y-.004,.058,.021,.02),-z),.004); return d+(.0015*np.sin(y*600) if fino else 0)
if __name__=='__main__':
    E=1.36; v=Vehiculo('lancha',E,1536); f0=lambda f:(lambda p:f(p,False)); T=lambda pts,r,c=(.72,.72,.74),g=.9,l=6:v.tubo('caja',pts,r,c,g,l)
    v.pon('caja',f0(tubos),(-1.24,.34,-3.48),(1.24,1.24,3.62),.019,3600,p_tubos,tubos,.9,ao=.10)
    v.pon('caja',f0(casco),(-1.0,.0,-3.2),(1.0,.68,3.25),.018,2200,p_casco,casco,.7,ao=.10)
    v.pon('caja',f0(consola),(-.58,.38,-1.68),(.58,1.58,-.34),.0135,1900,p_cons,consola,.8)
    v.pon('caja',arco,(-.80,.56,-2.82),(.80,2.14,-2.20),.0125,1300,lambda p,n:mezcla(*metal(p,n,(206,208,210),.88,3,.1),(p[...,1]>1.95),C(238,238,234),.42),None,.6)
    v.pon('caja',f0(fardos),(-.70,.42,.02),(.70,1.28,2.10),.0145,2600,p_fardos,fardos,.95,ao=.10)
    v.pon('fardo',lambda q:fardo1(q,False),(-.23,-.16,-.27),(.23,.16,.27),.013,150,lambda q,n:p_fardo(q,n,3),fardo1,.8,ao=.03)
    v.pon('caja',garrafas,(-.80,.40,-2.76),(.80,.84,-1.58),.012,900,lambda p,n:mezcla(*mezcla(*lleno(p,C(214,176,40),.32),p[...,0]>.1,C(40,84,160),.32),p[...,1]>.765,C(30,30,30),.3),None,.6)
    v.pon('motor',f0(motor),(-.20,-.72,-.62),(.20,.86,.14),.0105,1200,p_motor,motor,.85,ao=.05)
    T([(-.44,1.28,-.44),(-.44,1.62,-.52),(.44,1.62,-.52),(.44,1.28,-.44)],.014); v.malla('cristal',[(-.43,1.24,-.40),(.43,1.24,-.40),(.42,1.60,-.52),(-.42,1.60,-.52)],[(0,.3,1)]*4,v._orienta([(-.43,1.24,-.40),(.43,1.24,-.40),(.42,1.60,-.52),(-.42,1.60,-.52)],[(0,.3,1)]*4,[[0,1,2],[0,2,3]]),(.3,.35,.38),.3)
    for s in(1,-1): T([(s*.60,1.93,-2.50),(s*.66,2.85,-2.75),(s*.66,3.5,-3.02)],[.010,.006,.003],(.92,.92,.92),.3,4); T([(s*.44,.90,-.39),(s*.52,1.0,-.42),(s*.52,1.22,-.50)],.013)
    for s in(1,-1):
        for z in(-1.9,-.2,1.2): T([(s*(.90),YB+TR-.01,z-.14),(s*.90,YB+TR+.045,z-.06),(s*.90,YB+TR+.045,z+.06),(s*.90,YB+TR-.01,z+.14)],.013,(.10,.10,.11),.2,5)
    T([(-.62,.72,.12),(-.40,1.0,.45),(.05,1.30,.95),(.45,1.0,1.5),(.62,.72,1.95)],.011,(.90,.60,.10),.2,5); T([(.62,.72,.12),(.40,1.0,.45),(-.05,1.30,.95),(-.45,1.0,1.5),(-.62,.72,1.95)],.011,(.90,.60,.10),.2,5)
    VO=(-.24,1.235,-.80); VE=(0,.55,-.80); v.pon('caja',lambda p:np.minimum(volante(p,VO,VE,.17,.013),caps(p,VO,(-.24,1.15,-.66),.022)),(-.45,1.06,-.94),(-.03,1.42,-.60),.008,440,lambda p,n:lleno(p,NEG*.8,.35),None,.6,ao=.02)
    # la tripulación
    TX=[C(30,34,42),C(66,78,50),C(120,38,34)]
    MU,BA=manos_volante(VO,VE,.17,.013,.1); L=lambda m,x,z:tuple(np.array(m)-[x,.43,z])
    J,c1,m1=de_pie(-.24,.43,-1.12,[L(MU[0],-.24,-1.12),L(MU[1],-.24,-1.12)],0.); J['bar']=BA; J['ro']=[(-.13,.93,-1.04),(-.35,.93,-1.04)]
    ne=lambda col:(lambda q,n:tela(q,n,col,3)); civil(v,'piloto','cab_0',J,c1,Cara(.5,(196,146,112),(30,26,24),corte=-.55),C(40,42,46),C(34,38,48),(30,30,32),mas=[(pasamontanas,ne(C(20,20,22)))],manga=1.8,chaq=C(214,92,20),cuello=C(30,30,34),guantes=(26,26,28),caras=2900,caras_c=1700,peso=.6,gordo=.35)
    J,c2,m2=de_pie(.27,.43,-1.10,[(.265,.86,.56),(-.02,1.42,.30)],.0,man=[((0,.1,1),(0,-1,0),1.2,.05),((.5,.6,.5),(0,-.3,1),1.4,.04)]); civil(v,'copiloto','cab_1',J,c2,Cara(.5,(180,126,92),(30,26,24),corte=-.55),C(40,42,46),C(58,62,58),(30,30,32),mas=[(pasamontanas,ne(TX[0]))],manga=1.8,chaq=C(48,66,46),cuello=C(30,30,34),guantes=(26,26,28),caras=2900,caras_c=1700,peso=.6,gordo=.6)
    J,c3=sentado(-.02,1.30,1.02,[(.27,1.42,1.38),(-.36,1.30,.86)],[(.16,.86,1.72),(-.18,.86,1.72)],echado=.10,man=[((0,-.4,1),(0,-1,.2),.7,.08),((-.4,-1,-.2),(-1,0,0),.5,.1)],muslo=.42,pierna=.42,abre=.06); civil(v,'vigia','cab_2',J,c3,Cara(.5,(206,156,122),(30,26,24),corte=-.55),C(150,150,150),C(40,44,52),(30,30,32),mas=[(pasamontanas,ne(C(24,30,58)))],manga=1.8,chaq=C(30,32,36),cuello=C(30,30,34),guantes=(26,26,28),caras=2700,caras_c=1700,peso=.55,gordo=.2)
    MO=[(-.66,.60,-3.22),(-.22,.60,-3.22),(.22,.60,-3.22),(.66,.60,-3.22)]; o=lambda c:(lambda q:q+np.array(c)*E); v.guarda(lejos=2600,poses={'fardo':[],'cab_0':o(c1),'cab_1':o(c2),'cab_2':o(c3),'motor':[o(m) for m in MO]}); print('cabeza',[[round(float(a)*E,4) for a in c] for c in(c1,c2,c3)],[[round(a*E,4) for a in m] for m in MO])
