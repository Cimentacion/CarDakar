#!/usr/bin/env python3
"""La Fumigadora (diseño propio, «Viñasol 2000»): tractor bajo para viñas, cabina en cuña, cuba de crema con su franja azul y una turbina enorme detrás"""
from persona import *
from choque import volante
CRE=C(232,220,184); AZU=C(26,92,170); GRI=C(138,146,156); NEG=C(24,25,27)
RR=.47; RW=.38; ZR=(.12,-1.22); VIA=.74
def alto(z): return it(z,[-1.70,-1.45,.30,.62,.95,1.30,1.75,2.25],[1.28,1.36,1.38,1.44,1.45,1.36,1.06,.72])
def anc(y,z): w=it(z,[-1.7,-.9,.3,.55,1.4,2.0,2.25],[.60,.66,.66,.60,.58,.50,.42]); return w-.10*ss(.95,1.45,y)-.06*ss(.60,.40,y)
def casco(p):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; r=.10; d=x-anc(y,z); t=(y-alto(z)+.05*(x/.6)**2)*.86; q=np.sqrt(np.maximum(d+r,0)**2+np.maximum(t+r,0)**2)+np.minimum(np.maximum(d,t)+r,0)-r; return y_(y_(y_(q,.42-y,.05),z-2.22,.05),-1.68-z,.05)
def vl(z,y): return poli(z,y,[(.72,.74),(1.56,.74),(1.66,.86),(1.62,.98),(1.24,1.29),(.80,1.335),(.70,1.28)],.03)
def par(x,y): return poli(np.abs(x),y,[(0,.90),(.40,.90),(.385,1.30),(.35,1.335),(0,1.335)],.025)
def cabi(p): x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; return y_(y_(caja2(z-1.20,y-.95,.60,.45,.08),x-.50,.02),casco(p)+.030,.01)
def arcos(p): return np.minimum(*[np.sqrt((p[...,2]-z)**2+(p[...,1]-RR)**2)-.545 for z in ZR])
def cuerpo(p,f=True):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; d=casco(p); la=(x>.36)
    if f:
        d=np.where((z<.56),surco(d,z-.52,.020,.018),d); d=np.where(la&(z>.6),surco(d,poli(z,y,[(.655,.62),(1.62,.62),(1.76,.86),(1.70,1.03),(1.27,1.37),(.655,1.40)],.02),.008,.012),d); d=np.where(la,d-.008*ss(.025,.015,np.abs(vl(z,y)-.018)),d)
        for zz in(-.05,-.72): d=np.where((z<.5),d-.010*ss(.050,.042,np.abs(z-zz)),d)
        d=np.where(la&(z<.45)&(z>-1.62),surco(d,y-1.13,.009,.010),d); t=np.sqrt(p[...,0]**2+(z+.38)**2); d=np.where(y>1.2,u(d,np.maximum(t-.17,y-1.435),.02),d); d=np.where(y>1.40,surco(d,np.where(t>.1,ang(np.arctan2(p[...,0],z+.38),12)*t,9.),.010,.012),d)
        re=(z>1.86)&(x<.32); d=np.where(re,d+.012*ss(.35,.8,np.abs(np.sin((y+z*.3)*math.pi/.050))),d)
    d=np.maximum(d,-cabi(p)); d=np.maximum(d,-np.maximum(vl(z,y),.30-x)); d=np.maximum(d,-np.maximum(par(x,y),1.05-z)); return res(d,np.maximum(arcos(p),.42-x),.02)
def pinta(p,n):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; c,g=chapa(p,n,CRE,.50,.05,.42,2,.45,1.15); la=(x>.36)&(np.abs(n[...,1])<.8); fr=np.maximum(np.abs(y-.80-.03*np.sin(z*1.2))-.058,z-2.0); c,g=mezcla(c,g,la*ss(.004,-.004,fr),AZU,.44); c,g=mezcla(c,g,la*ss(.006,.002,np.abs(np.abs(y-.80-.03*np.sin(z*1.2))-.078)),AZU,.44)
    de=(cabi(p)<.015)&(casco(p)<-.012); c=np.where(de[...,None],NEG*V(2.4,2.4,2.5),c); g=np.where(de,.15,g); c,g=mezcla(c,g,la*ss(.030,.022,np.abs(vl(z,y)-.012))*(~de),NEG,.25); c,g=mezcla(c,g,(z>1.05)*(n[...,2]>.1)*ss(.028,.02,np.abs(par(x,y)-.010))*(~de),NEG,.25)
    for zz in(-.05,-.72): k=(z<.5)*ss(.050,.044,np.abs(z-zz)); c,g=mezcla(c,g,k,GRI,.70); c,g=mezcla(c,g,k*ss(.012,.009,np.hypot(z-zz,rep(y,.12))),NEG,.4)
    rx=np.where(p[...,0]>0,-z,z); sg=np.where(p[...,0]>0,-1,1); c,g=mezcla(c,g,la*(z<.5)*rotulo(rx,y,'VIÑASOL',.115,sg*-.45,1.055),AZU,.42); c,g=mezcla(c,g,la*(z<.5)*rotulo(rx,y,'2000',.060,sg*-.86,1.035),C(60,140,60),.42)
    # racimo de uvas inventado
    for i,(a,b) in enumerate(((0,0),(.034,0),(-.034,0),(.017,-.028),(-.017,-.028),(0,-.056))): c,g=mezcla(c,g,la*ss(.017,.014,np.hypot(rx-sg*-.02-a,y-1.085-b)),C(104,42,120) if i%2 else C(126,58,142),.45)
    c,g=mezcla(c,g,la*ss(.003,-.002,np.abs(rx-sg*-.02-.01)-.006+9*(np.abs(y-1.125)>.022)),C(70,110,40),.3); re=(z>1.86)*(x<.32)*ss(.50,.72,np.abs(np.sin((y+z*.3)*math.pi/.050))); c,g=mezcla(c,g,re,C(30,31,33),.15)
    t=np.sqrt(p[...,0]**2+(z+.38)**2); c,g=mezcla(c,g,(y>1.34)&(t<.172),NEG*V(1.6,1.6,1.7),.3); verdin=ss(.55,.72,fbm(p*V(3,.8,3),4,6))*ss(.0,.7,n[...,1])*.35; return mezcla(c,g,verdin,C(120,136,84),.15)
def turbina(p,f=True):
    """el cajón gris del ventilador: rejillas, embocadura y la corona de boquillas"""
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; q=np.sqrt(p[...,0]**2+(y-.88)**2); d=y_(caja2(x,y-.93,.50,.42,.16),np.abs(z+1.98)-.32,.03); 
    if f: k=(x>.3)&(np.abs(z+1.98)<.24)&(np.abs(y-1.02)<.16); d=np.where(k,d+.012*ss(.3,.75,np.abs(np.sin(y*math.pi/.046))),d); d=np.where(z<-1.7,surco(d,z+1.72,.012,.010),d)
    em=np.maximum(np.abs(q-.545-.10*ss(-2.30,-2.52,z)**1.5)-.018,np.abs(z+2.40)-.14); d=np.minimum(d,em); d=res(d,np.maximum(q-.525,z+2.14),.02); d=np.minimum(d,toro(p,(0,.88,-2.55),(0,0,1),.655,.018))
    return np.minimum(d,cil(p,(0,.88,-2.45),(0,.88,-2.10),.10,.02))
def p_turb(p,n):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; c,g=metal(p,n,(150,157,166),.66,3,.35); q=np.sqrt(p[...,0]**2+(y-.88)**2); k=(x>.3)&(np.abs(z+1.98)<.24)&(np.abs(y-1.02)<.16)&(np.abs(np.sin(y*math.pi/.046))>.6); c,g=mezcla(c,g,k,NEG,.1); c,g=mezcla(c,g,(q<.53)&(z<-2.12)&(q>.12),C(52,56,62),.3); c,g=mezcla(c,g,(np.abs(q-.655)<.03)&(z<-2.5),C(210,170,70),.75); rx=np.where(p[...,0]>0,-z,z); sg=np.where(p[...,0]>0,-1,1); a=caja2(rx-sg*-2.13+0*x,y-.70,.05,.055,.008); tr=poli(rx-sg*-2.13,y-.70,[(-.045,-.035),(.045,-.035),(0,.042)],.004); c,g=mezcla(c,g,(x>.4)*ss(.002,-.002,tr),C(246,200,30),.4); return mezcla(c,g,(x>.4)*(tr<0)*rotulo(rx,y,'!',.05,sg*-2.13,.692),NEG,.4)
def rejas(v):
    """rejilla de la turbina, boquillas y manguitos"""
    for r in(.14,.24,.34,.44,.53): v.aro('caja',(0,.88,-2.52+.10*(1-r/.53)**2*-1.),(0,0,1),r,.0055,(.62,.64,.67),.85,22,4)
    for k in range(10): a=math.tau*k/10; v.tubo('caja',[(math.sin(a)*.10,.88+math.cos(a)*.10,-2.60),(math.sin(a)*.34,.88+math.cos(a)*.34,-2.55),(math.sin(a)*.56,.88+math.cos(a)*.56,-2.50)],.006,(.62,.64,.67),.85,4)
    for k in range(14):
        a=math.radians(-118+k*236/13); c=np.array([math.sin(a)*.655,.88+math.cos(a)*.655,-2.55]); d=np.array([math.sin(a),math.cos(a),0]); v.tubo('caja',[c-d*.0,c+d*.045],[.017,.017],(.78,.60,.26),.85,6); v.tubo('caja',[c+d*.045,c+d*.075],[.013,.007],(.10,.35,.75) if k%2 else (.85,.25,.12),.4,6)
def bajos(p):
    e=esp(p); d=caja(e,(.34,.46,-.10),(.05,.07,2.05),.015); d=np.minimum(d,caja(p,(0,.50,2.24),(.60,.20,.05),.02)); d=np.minimum(d,caja(e,(.54,.44,2.18),(.10,.17,.12),.02)); d=np.minimum(d,cil(e,(0,RR,ZR[0]),(.56,RR,ZR[0]),.085,.02)); d=np.minimum(d,cil(e,(0,RR,ZR[1]),(.56,RR,ZR[1]),.10,.02)); d=np.minimum(d,elip(p,(0,RR,ZR[1]),(.20,.19,.22))); d=np.minimum(d,caja(e,(.56,.42,-.05),(.10,.025,.42),.01)); d=np.minimum(d,cil(e,(.52,.46,2.29),(.52,.46,2.33),.062,.01)); return np.minimum(d,cil(e,(.30,.62,2.27),(.30,.62,2.31),.072,.01))
def p_baj(p,n):
    c,g=metal(p,n,(128,136,146),.60,3,.5); e=esp(p); c,g=mezcla(c,g,(p[...,2]>2.29)&(np.hypot(e[...,0]-.52,p[...,1]-.46)<.056),C(240,120,20),.46); q=np.hypot(e[...,0]-.30,p[...,1]-.62); c,g=mezcla(c,g,(p[...,2]>2.29)&(q<.066),C(236,236,226),.48); return mezcla(c,g,ss(.5,.68,fbm(p,6,4))*ss(.7,.4,p[...,1])*.7,C(112,90,62),.05)
def tractor(p,f=True):
    """goma agrícola: tacos en espiga altos y separados"""
    x=p[...,0];ax=np.abs(x);r=np.sqrt(p[...,1]**2+p[...,2]**2);a=np.arctan2(p[...,2],p[...,1]); hw=RW/2; R0=RR-.052; d=-u(-(np.abs(r-(R0+.27)/2)-(R0-.27)/2),-(ax-hw*(.86+.10*ss(.27,.36,r))),.07); s=ang(a+np.where(x>0,0,math.pi/17)-.85*(hw-ax)/RR*-1.,17)*r; t=np.maximum(np.maximum(np.abs(s)-.024+.010*ss(RR-.05,RR,r),np.maximum(ax-hw,(.0-ax)-.018)),np.maximum(r-RR+.10*(ax/hw)**4*.3,.40-r)); d=u(d,t,.014); d=bulto(d,np.where(ax>hw*.7,r-.33,9.),.006,.004) if f else d
    ll=np.sqrt((ax-hw*.80)**2+(r-.272)**2)-.013; pr=it(r,[0,.10,.12,.20,.25,.27],[.55,.55,.34,.30,.62,.66])*hw; di=np.maximum(np.abs(ax-pr)-.007,r-.268); di=res(di,np.sqrt((ang(a,6)*r)**2+(r-.185)**2)-.028,.004)
    for k in range(6): t_=math.tau*(k+.5)/6; di=np.minimum(di,np.maximum(np.abs(ax-pr-.008)-.008,np.hypot(p[...,1]-math.cos(t_)*.085,p[...,2]-math.sin(t_)*.085)-.013))
    return d,np.minimum(np.minimum(ll,di),np.maximum(np.abs(r-.258)-.006,ax-hw*.8))
def p_trac(p,n):
    a,b=tractor(p); r=np.sqrt(p[...,1]**2+p[...,2]**2); c,g=goma(p,n,3); c,g=mezcla(c,g,ss(.45,.65,fbm(p,7,5))*ss(RR-.02,RR-.07,r)*.8,C(116,92,62),.03); d,e=chapa(p*V(1.5,1.5,1.5),n,CRE,.3,.1,.42,2,-9,-8); d,e=mezcla(d,e,r<.150,AZU,.44); d,e=mezcla(d,e,r<.055,C(150,152,154),.8); k=b<a; return np.where(k[...,None],d,c),np.where(k,e,g)
def helice(p,f=True):
    """aspas de la turbina; eje z, centro en el origen"""
    r=np.sqrt(p[...,0]**2+p[...,1]**2); a=np.arctan2(p[...,0],p[...,1]); t=.62*(1-r/.75); s=ang(a+p[...,2]*2.2/np.maximum(r*2.2+.25,.3),9)*r; d=np.maximum(np.maximum(np.abs(s)-.012,np.abs(p[...,2])-.075),np.maximum(r-.505,.09-r)); return np.minimum(d,elip(p,(0,0,-.03),(.13,.13,.13)))
if __name__=='__main__':
    E=1.24; v=Vehiculo('fumiga',E,1536); f0=lambda f:(lambda p:f(p,False)); T=lambda pts,r,c=(.55,.58,.62),g=.7,l=6:v.tubo('caja',pts,r,c,g,l)
    v.pon('caja',f0(cuerpo),(-.78,.36,-1.74),(.78,1.50,2.28),.0155,6400,pinta,cuerpo,1.2,dentro=lambda p:(cabi(p)<.018)&(casco(p)<-.012),ao=.10)
    v.pon('caja',f0(turbina),(-.72,.16,-2.62),(.72,1.60,-1.62),.0135,2600,p_turb,turbina,1.0,ao=.08); rejas(v)
    v.pon('caja',bajos,(-.70,.24,-2.18),(.70,.76,2.36),.014,1700,p_baj,None,.7)
    v.pon('helice',helice,(-.54,-.54,-.17),(.54,.54,.12),.0115,900,lambda p,n:mezcla(*metal(p,n,(196,200,204),.75,3,.2),np.hypot(p[...,0],p[...,1])<.14,C(210,60,30),.44),None,.7,ao=.05)
    for s in(1,-1): cristal(v,'cristal',casco,'x',(.69,1.68),(.72,1.35),vl,8,desde=1.,sentido=s,hunde=.012); T([(s*.60,.56,.60),(s*.70,.56,.62),(s*.70,.44,.62)],.012); T([(s*.56,1.16,1.44),(s*.80,1.24,1.50),(s*.80,1.05,1.50)],.010,(.08,.08,.08),.3)
    for s in(1,-1): v.pon('caja',lambda p,s=s:caja(p,(s*.80,1.12,1.505),(.062,.115,.018),.02),(s*.80-.09,.98,1.46),(s*.80+.09,1.26,1.55),.011,140,lambda p,n:mezcla(*lleno(p,NEG,.3),p[...,2]<1.495,C(200,208,214),.96),None,.6,ao=.02)
    def zc(y): zs=np.linspace(2.2,.9,500); q=casco(np.stack([zs*0,zs*0+y,zs],1).astype(F)); return float(zs[np.argmax(q<0)])
    Y=[.91,1.02,1.13,1.24,1.325]; P=[];t=[]
    for i,y in enumerate(Y): z=zc(y)-.014; P+=[(-.395+.02*i*.4,y,z),(.395-.02*i*.4,y,z)]
    for i in range(4): t+=[[2*i,2*i+1,2*i+2],[2*i+1,2*i+3,2*i+2]]
    N_=[(0,.75,.66)]*len(P); v.malla('cristal',P,N_,v._orienta(P,N_,t),(.55,.62,.62),.3); T([(.02,.93,1.93),(.12,1.12,1.70),(.16,1.27,1.47)],[.008,.006,.004],(.05,.05,.05),.3,4)
    # defensa de tubo, faro giratorio, tubos de la cuba
    for s in(1,-1): T([(s*.62,.36,2.30),(s*.60,.70,2.34),(s*.40,.98,2.02),(s*.36,1.18,1.76)],.017,(.62,.65,.69),.75,7)
    T([(-.40,.98,2.02),(.40,.98,2.02)],.014); T([(.26,1.40,.45),(.30,1.50,.20),(.30,1.50,-1.2),(.34,1.38,-1.75)],.020,(.12,.12,.13),.25,7); v.pon('caja',lambda p:np.minimum(cil(p,(-.28,1.40,.80),(-.28,1.49,.80),.035,.008),cil(p,(-.28,1.48,.80),(-.28,1.60,.80),.052,.02)),(-.36,1.36,.72),(-.20,1.63,.88),.009,240,lambda p,n:mezcla(*lleno(p,NEG,.3),p[...,1]>1.485,C(244,130,16),.48),None,.7)
    def den(p):
        d=caja(p,(0,.46,1.22),(.48,.03,.62),.005); d=np.minimum(d,u(caja(p,(0,.555,1.03),(.23,.07,.24),.05),caja(gira(p,'x',-.36,(0,.60,.80)),(0,.82,.80),(.22,.27,.055),.05),.04)); return np.minimum(d,np.minimum(caja(p,(0,.86,1.68),(.34,.10,.14),.04),caps(p,(0,.50,1.70),(0,.90,1.42),.022)))
    v.pon('caja',den,(-.52,.40,.56),(.52,1.32,1.86),.014,700,lambda p,n:mezcla(*cuero(p,n,(52,54,60),3),p[...,1]<.50,C(70,72,74),.1),None,.4)
    VO=(0,.940,1.40); VE=(0,.70,-.70); v.pon('caja',lambda p:volante(p,VO,VE,.165,.013),(-.20,.78,1.22),(.20,1.10,1.58),.008,420,lambda p,n:lleno(p,NEG,.35),None,.5,ao=.02)
    # el fumigador: mono blanco con capucha, guantes verdes y careta
    MU,BA=manos_volante(VO,VE,.165,.013,.1); J,cab=sentado(0,.665,1.03,MU,[(.13,.56,1.66),(-.13,.56,1.66)],echado=.36,barra=BA,muslo=.40,pierna=.34,abre=.04)
    def capucha(q,f): e=elip(q,(0,.030,-.022),(.106,.125,.122)); d=np.maximum(e,-(e+.012)); d=np.maximum(d,-np.maximum(caja2(q[...,0],q[...,1]+.012,.068,.088,.05),-q[...,2]+.02)); d=np.maximum(d,-.15-q[...,1]); return d-(.006*(fbm(q,22,3,2)-.5) if f else 0)
    def careta(q,f):
        e=esp(q); d=elip(q,(0,-.052,.086),(.044,.044,.040)); d=u(d,cil(e,(.036,-.062,.098),(.078,-.080,.122),.030,.006),.008); d=np.minimum(d,np.maximum(np.abs(elip(q,(0,.004,.050),(.075,.032,.058)))-.0045,.055-q[...,2])); return d
    def p_careta(q,n): e=esp(q); c,g=lleno(q,C(40,42,46),.28); c,g=mezcla(c,g,(q[...,1]>-.026),C(120,176,190),.48); c,g=mezcla(c,g,(np.abs(np.abs(q[...,1]-.004)-.030)<.005),C(30,30,32),.3); return mezcla(c,g,(lon(e-V(.080,-.081,.124))<.026),C(196,40,90),.35)
    ca=Cara(.45,(214,166,136),(60,44,34),corte=.0); BL=C(232,234,230)
    civil(v,'fumigador','cabeza',J,cab,ca,BL,BL,(40,80,50),mas=[(capucha,lambda q,n:tela(q,n,BL,3)),(careta,p_careta)],manga=1.75,cuello=None,guantes=(46,122,70),caras=3400,peso=.55,gordo=.35,ancho=1.06,hi=(.15,.17,.19))
    v.pon('rueda',f0(tractor) if False else (lambda p:np.minimum(*tractor(p,False))),(-RW*.56,-RR-.02,-RR-.02),(RW*.56,RR+.02,RR+.02),.0135,3400,p_trac,lambda p:np.minimum(*tractor(p)),.85,ao=.07)
    o=lambda c:(lambda q:q+np.array(c)*E); v.guarda(lejos=2400,poses={'cabeza':o(cab),'helice':o((0,.88,-2.28)),'rueda':[o((s*VIA,RR,z)) for s in(1,-1) for z in ZR]}); print('cabeza',[round(a*E,4) for a in cab])
