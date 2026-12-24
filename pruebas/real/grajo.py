#!/usr/bin/env python3
"""El Grajo (diseño propio): cupé negro de los años treinta con dos ruedas delante y una detrás, la de repuesto tumbada en la cola y un señor con bombín"""
from persona import *
from choque import volante
NEG=C(20,24,34); CROM=(206,207,208); LON=C(30,30,32); SER='/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf'
RR=.355; EJ=1.02; ZT=-1.22; VIA=.60
# ---------------- carrocería
def anc(y,z):
    """media anchura: capó que se afila, cabina, y cola que se cierra sobre la rueda de atrás"""
    w=it(z,[-1.75,-1.45,-1.05,-.62,-.40,.36,.60,1.05,1.22],[.13,.21,.34,.52,.585,.585,.40,.285,.265]); return w-.035*ss(.95,1.62,y)-.02*ss(.62,.40,y)
def alt(z): return it(z,[-1.75,-1.52,-1.15,-.82,-.72,-.63,-.52,.26,.38,.44,.50,1.05,1.22],[.55,.74,.86,.93,.99,1.25,1.58,1.625,1.52,1.18,1.015,.985,.965])
def cuerpo(p):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; w=anc(y,z); r=it(z,[-1.75,-.8,-.5,.3,.5,1.2],[.10,.16,.12,.12,.16,.13]); d=(x-w); t=(y-alt(z)+.10*(x/.6)**2.4*1.)*.80; q=np.sqrt(np.maximum(d+r,0)**2+np.maximum(t+r,0)**2)+np.minimum(np.maximum(d,t)+r,0)-r; q=y_(q,.42-y,.03); q=y_(q,z-1.20,.03); return y_(q,-1.72-z,.06)
def cabi(p): x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; return y_(y_(caja2(z+.055,y-1.06,.415,.56,.08),x-anc(y,z)+.028,.01),cuerpo(p)+.030,.01)
def lat(z,y): return poli(z,y,[(-.13,1.10),(.29,1.10),(.265,1.46),(.24,1.49),(-.13,1.49)],.02)
def lat2(z,y): return poli(z,y,[(-.47,1.10),(-.20,1.10),(-.20,1.49),(-.44,1.49)],.02)
def par(x,y): return caja2(x,y-1.315,.445,.165,.035)
def tra(x,y): return caja2(x,y-1.33,.26,.095,.045)
def pue(z,y): return poli(z,y,[(-.165,.50),(.36,.50),(.355,1.06),(.33,1.08),(.30,1.525),(-.165,1.525)],.015)
def arco(p): return np.sqrt((p[...,2]-ZT)**2+(p[...,1]-RR)**2)
def coche(p,f=True):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; c=cuerpo(p); d=c; la=(x>.45)&(z<.42)&(z>-.60); ca=(z>.47)
    if f:
        d=np.where(la,surco(d,pue(z,y),.007,.010),d); d=np.where((z<.5)&(z>-.50)&(y>1.0)&(y<1.2),bulto(d,y-1.075,.016,.010),d); d=np.where(la,bulto(d,np.minimum(np.abs(lat(z,y)-.012),np.abs(lat2(z,y)-.012)),.011,.006),d); d=np.where((z>.3)&(z<.55)&(y>1.12),bulto(d,np.abs(par(x,y)-.012),.012,.007),d)
        re=(np.abs(z-.80)<.24)&(np.abs(y-.80)<.105)&(x>.2); d=np.where(re,d-.012*ss(.0,1.,((z/.040)%1.))*ss(.0,.03,.105-np.abs(y-.80))*ss(0,.02,.24-np.abs(z-.80)),d)          # rejillas del capó
        d=np.where(ca&(y>.9),surco(d,x,.006,.008),d); d=np.where(ca,bulto(d,z-1.11,.010,.006),d); d=np.where(ca,bulto(d,z-.52,.012,.006),d); d=np.where((x>.2)&ca,surco(d,y-.945,.006,.007),d)
        re2=(np.abs(z+.80)<.10)&(np.abs(y-.66)<.085)&(x>.3); d=np.where(re2,d+.010*ss(.4,.8,np.abs(np.sin(z*math.pi/.030))),d)
    d=np.maximum(d,-cabi(p)); d=np.maximum(d,-np.maximum(np.minimum(lat(z,y),lat2(z,y)),.40-x)); d=np.maximum(d,-np.maximum(par(x,y),.12-z)); d=np.maximum(d,-np.maximum(tra(x,y),z+.44)); d=res(d,np.maximum(arco(p)-.40,np.maximum(x-.125,y-.76)),.01); return d
def pinta(p,n):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; c,g=chapa(p,n,NEG,.42,.03,.475,2,.35,.95); c=c*(.9+.2*fbm(p,3,9))[...,None]; de=(cabi(p)<.012)&(cuerpo(p)<-.012); t=tela(p,n,C(150,128,96),3); c=np.where(de[...,None],t[0],c); g=np.where(de,t[1],g)
    lo=(y>1.50)&(z<.40)&(z>-.64)&~de; q=tela(p,n,LON,4); w=ss(1.50,1.52,y+.10*(x/.6)**2.4)*lo; c=c*(1-w[...,None])+q[0]*w[...,None]; g=g*(1-w)+.10*w
    c,g=mezcla(c,g,(x>.45)*(z<.42)*(z>-.6)*ss(.006,.002,np.abs(pue(z,y))),C(6,6,8),.1); fi=ss(.005,.002,np.abs(y-1.115))*(z<.42)*(z>-.62)*(x>.3)*~de+ss(.0045,.0015,np.abs(y-.905))*(z>.50)*(z<1.12)*(x>.2); c,g=mezcla(c,g,np.clip(fi,0,1),C(196,152,70),.45); c,g=mezcla(c,g,(np.abs(z+.80)<.10)&(np.abs(y-.66)<.085)&(x>.3)&(np.abs(np.sin(z*math.pi/.030))>.72),C(6,6,8),.05); return mezcla(c,g,ss(.62,.72,fbm(p,7,12))*ss(.75,.5,y)*.5,C(120,104,82),.1)
# ---------------- aletas de delante, estribos y faldón de la rueda de atrás
def aletas(p,f=True):
    e=esp(p); x=e[...,0];y=p[...,1];z=p[...,2]; r=np.sqrt((z-EJ)**2+(y-RR)**2); a=np.arctan2(y-RR,z-EJ); R=.415+.05*ss(1.6,3.0,a); cu=.050*((x-VIA)/.12)**2; s=np.abs(r-R+cu)-.011; s=np.maximum(s,np.abs(x-VIA)-.125); s=np.maximum(s,np.where(a>0,np.maximum(a-2.62,.12-a),np.where(a<-2.,-1.+0*a+9,9.)*1.0)*.30); d=s
    # la cola de la aleta baja hasta el estribo
    P=[(EJ-.395,.60),(EJ-.56,.40),(EJ-.75,.335),(-.50,.335),(-.70,.36)]; q=9.
    for i,(b0,b1) in enumerate(zip(P[:-1],P[1:])): k=caps(np.stack([0*x,y,z],-1),(0,b0[1],b0[0]),(0,b1[1],b1[0]),.0); q=k if i==0 else np.minimum(q,k)
    es=np.maximum(q-.013,np.abs(x-.60)-.115); d=u(d,es,.03)
    if f: d=np.where((y<.40)&(z<.45)&(n_arriba(p)),d+.004*ss(.4,.8,np.abs(np.sin(x*math.pi/.020))),d); d=bulto(d,np.where((np.abs(x-VIA)>.108)&(r<.5),np.abs(x-VIA)-.120,9.),.010,.006)
    # brazos que sujetan aletas y estribos
    d=np.minimum(d,caps(e,(.20,.44,.62),(.60,.40,.56),.018)); return np.minimum(d,caps(e,(.40,.44,-.30),(.60,.33,-.30),.016))
def n_arriba(p): return p[...,1]>.337
def p_aletas(p,n): c,g=chapa(p,n,NEG,.55,.05,.47,5,.25,.75); x=np.abs(p[...,0]); y=p[...,1]; k=(y<.37)&(p[...,2]<.42)&(n[...,1]>.5); return mezcla(c,g,k,C(44,43,44),.22)
# ---------------- cromados: radiador, faros, parachoques, manillas, tapacubos
FC=(.345,.935,1.235); FD=(.03,.0,1)
def cromos(p,f=True):
    e=esp(p); x=e[...,0];y=p[...,1];z=p[...,2]; sh=caja2(x,y-.725,.262-.03*ss(.8,.55,y),.265,.06); sh=np.maximum(sh,-(.0+0*x)-9); d=np.maximum(np.maximum(np.abs(sh+.016)-.020,np.abs(z-1.215)-.030),-9); pa=np.maximum(sh+.02,np.abs(z-1.212)-.012)
    if f: pa=pa+.010*ss(.45,.85,np.abs(np.sin(x*math.pi/.0165)))
    d=np.minimum(d,pa); d=np.minimum(d,cadena(p,[(0,.985,1.215,.022),(0,1.030,1.215,.017),(0,1.045,1.215,.022)],.006)); 
    # el grajo del tapón, con las alas abiertas
    d=np.minimum(d,elip(gira(p,'x',.25,(0,1.10,1.215)),(0,1.100,1.215),(.018,.020,.052))); d=np.minimum(d,elip(p,(0,1.125,1.262),(.013,.014,.018))); w=gira(e,'z',-.45,(0,1.105,1.205)); d=np.minimum(d,np.maximum(elip(w,(.062,1.105,1.195),(.070,.008,.030)),-9))
    a,b,k=faro(e,FC,FD,.108,.17); d=np.minimum(d,np.minimum(a,np.minimum(b,k))); d=np.minimum(d,caps(e,(.0,.80,1.225),(.345,.835,1.17),.013)); d=np.minimum(d,caps(e,(.345,.835,1.17),(.345,.90,1.16),.018))
    for yy in(.50,.575):
        P=[(0,yy,1.46),(.30,yy,1.455),(.56,yy,1.41),(.72,yy,1.33)]; 
        for a_,b_ in zip(P[:-1],P[1:]): d=np.minimum(d,caps(e*V(1,.6,1),(a_[0],a_[1]*.6,a_[2]),(b_[0],b_[1]*.6,b_[2]),.015))
    for xx in(.16,): d=np.minimum(d,caps(e,(xx,.50,1.10),(xx,.535,1.445),.014)); d=np.minimum(d,caps(e,(xx+.06,.47,1.465),(xx+.06,.605,1.465),.012))
    for zz,y0 in((-.105,1.02),): d=np.minimum(d,caps(e,(.612,y0,zz),(.612,y0,zz+.10),.010)); d=np.minimum(d,caps(e,(.58,y0,zz+.02),(.612,y0,zz+.02),.012))
    d=np.minimum(d,cil(e,(.665,.565,-.78+.0),(.665,.565,-.74),.0001)) if False else d; d=np.minimum(d,cil(p,(.30,.62,-1.63),(.30,.62,-1.58),.030,.008)); d=np.minimum(d,caja(p,(0,.60,-1.735),(.115,.052,.008),.004)); return np.minimum(d,caps(p,(.30,.62,-1.60),(.12,.62,-1.60),.010))
def p_cromos(p,n):
    e=esp(p); x=e[...,0];y=p[...,1];z=p[...,2]; c,g=metal(p,n,CROM,.96,2,.10); sh=caja2(x,y-.725,.262-.03*ss(.8,.55,y),.265,.06); k=(sh<-.034)&(np.abs(z-1.212)<.03); c,g=mezcla(c,g,k*ss(.35,.8,np.abs(np.sin(x*math.pi/.0165))),C(18,18,20),.2); q=np.hypot(p[...,0],y-.905); c,g=mezcla(c,g,(z>1.21)*ss(.036,.033,q),C(120,20,26),.47); c,g=mezcla(c,g,(z>1.21)*(q<.034)*rotulo(p[...,0],y,'G',.044,0,.905,fuente=SER),C(236,208,140),.8)
    a,b,kk=faro(e,FC,FD,.108,.17); l=pinta_faro(e,FC,FD,.108); m=(kk<a)&(kk<b)&(kk<.003); c=np.where(m[...,None],l[0],c); g=np.where(m,l[1],g); c,g=mezcla(c,g,(a<.002)&(a<b)&(z<1.215),NEG,.47); c,g=mezcla(c,g,(z<-1.6)&(np.hypot(p[...,0]-.30,y-.62)<.026),C(186,20,16),.46); ma=(z<-1.72)&(x<.13); c,g=mezcla(c,g,ma,C(14,14,16),.35); return mezcla(c,g,ma*rotulo(-p[...,0],y,'GR 1931',.046,0,.60),C(232,232,226),.35)
def bajos(p):
    e=esp(p); d=caja(e,(.21,.42,.20),(.03,.045,1.02),.01); d=np.minimum(d,caps(e,(.0,.33,EJ),(.52,.355,EJ),.026)); d=np.minimum(d,cadena(e,[(.17,.43,.76,.016),(.44,.365,EJ,.022)],.01)); d=np.minimum(d,cadena(e,[(.17,.43,1.22,.016),(.44,.365,EJ,.022)],.01)); d=np.minimum(d,caps(e,(.20,.43,-.62),(.13,.355,ZT),.030)); d=np.minimum(d,caja(p,(0,.42,.72),(.15,.10,.24),.04)); d=np.minimum(d,cadena(p,[(-.17,.42,.70,.022),(-.36,.27,.40,.024),(-.36,.27,-.60,.024)],.01)); return np.minimum(d,cil(p,(-.36,.27,-.62),(-.33,.30,-1.12),.050,.02))
def dentro(p):
    d=u(caja(p,(0,.74,-.16),(.50,.09,.22),.06),caja(gira(p,'x',.10,(0,.85,-.36)),(0,1.02,-.37),(.50,.24,.055),.05),.04); d=np.minimum(d,caja(p,(0,.52,.05),(.53,.02,.50),.005)); d=np.minimum(d,caja(p,(0,1.05,.375),(.52,.075,.035),.02)); return np.minimum(d,caps(p,(-.0,.54,.24),(0,.86,.12),.010))
def p_dentro(p,n): c,g=cuero(p,n,(120,52,34),3); y=p[...,1]; z=p[...,2]; k=(z>.30); c,g=mezcla(c,g,k,C(112,70,38),.44); c=c*np.where(k,.7+.5*fbm(p*V(1,14,3),5,3),1.)[...,None]; c,g=mezcla(c,g,~k&(np.abs(rep(p[...,0],.085))<.005)&(y>.72),C(60,24,16),.2); return mezcla(c,g,(y<.55),C(40,38,36),.05)
if __name__=='__main__':
    E=1.40; v=Vehiculo('grajo',E,1536); f0=lambda f:(lambda p:f(p,False)); T=lambda pts,r,c=(.72,.72,.73),g=.92,l=6:v.tubo('caja',pts,r,c,g,l)
    v.pon('caja',f0(coche),(-.66,.38,-1.80),(.66,1.70,1.26),.0125,6400,pinta,coche,1.2,dentro=lambda p:(cabi(p)<.02)&(cuerpo(p)<-.012),ao=.09)
    v.pon('caja',f0(aletas),(-.76,.30,-.74),(.76,.84,1.50),.0095,3400,p_aletas,aletas,.95)
    v.pon('caja',f0(cromos),(-.76,.42,-1.78),(.76,1.17,1.50),.0085,3600,p_cromos,cromos,1.05,ao=.03)
    v.pon('caja',bajos,(-.56,.20,-1.30),(.56,.56,1.26),.012,1100,lambda p,n:chapa(p,n,C(34,33,33),.7,.4,.2,3,.1,.5),None,.35)
    v.pon('caja',dentro,(-.54,.48,-.46),(.54,1.28,.60),.012,900,p_dentro,None,.5)
    for s in(1,-1):
        cristal(v,'cristal',cuerpo,'x',(-.14,.30),(1.09,1.50),lat,5,desde=.9,sentido=s,hunde=.012); cristal(v,'cristal',cuerpo,'x',(-.48,-.19),(1.09,1.50),lat2,4,desde=.9,sentido=s,hunde=.012); T([(s*.55,1.10,.395),(s*.70,1.16,.42),(s*.70,1.26,.42)],.007)
        v.pon('caja',lambda p,s=s:np.maximum(elip(p,(s*.70,1.33,.42),(.066,.066,.022)),-(p[...,2]-.415)),(s*.70-.09,1.24,.37),(s*.70+.09,1.42,.46),.009,140,lambda p,n:metal(p,n,(204,208,210),.97,1,.03),None,.7,ao=.02)
    def raiz(y,a,b):          # dónde corta la chapa a esa altura, yendo de a (fuera) a b (dentro)
        zs=np.linspace(a,b,400); q=cuerpo(np.stack([zs*0,zs*0+y,zs],1).astype(F)); return float(zs[np.argmax(q<0)])
    for (y0,y1,w),(a,b),s in(((1.155,1.475,.44),(.9,.2),1),((1.235,1.425,.258),(-1.2,-.3),-1)):
        z0,z1=raiz(y0+.02,a,b)-s*.014,raiz(y1-.02,a,b)-s*.014; v.malla('cristal',[(-w,y0,z0),(w,y0,z0),(w,y1,z1),(-w,y1,z1)],[(0,.2,s)]*4,v._orienta([(-w,y0,z0),(w,y0,z0),(w,y1,z1),(-w,y1,z1)],[(0,.2,s)]*4,[[0,1,2],[0,2,3]]),(.55,.62,.62),.3)
    T([(0,1.47,.42),(.06,1.27,.455)],[.006,.004],(.08,.08,.08),.3,4)
    # la de repuesto, tumbada en la cola con su correa
    f=lambda p:np.minimum(*llanta_chapa(np.stack([p[...,1],p[...,0],p[...,2]],-1),RR,.125,.215,False,0)); fr_=lambda p:np.minimum(*llanta_chapa(np.stack([p[...,1],p[...,0],p[...,2]],-1),RR,.125,.215,True,0,'taco'))
    BA_=base((0,.900,-1.16),(0,-.27,-1.),(0,1,-.27)); L=lambda p:loc(p,BA_)
    def p_rep(p,n): q=L(p); a,b=llanta_chapa(np.stack([q[...,1],q[...,0],q[...,2]],-1),RR,.125,.215,True,0,'taco'); c,g=goma(p,n,3); d,e=chapa(p,n,NEG,.3,.05,.45,4,-9,-8); k=(b<a); return np.where(k[...,None],d,c),np.where(k,e,g)
    v.pon('caja',lambda p:f(L(p)),(-.40,.66,-1.58),(.40,1.12,-.76),.0105,1700,p_rep,lambda p:fr_(L(p)),.75,ao=.05); 
    for s in(1,-1): T([(s*.10,.90,-.80),(s*.10,1.03,-.86),(s*.10,.90,-1.50),(s*.10,.74,-1.56)],.012,(.36,.20,.12),.3,5)
    VO=(-.24,1.045,.215); VE=(0,.70,-.72); v.pon('caja',lambda p:np.minimum(volante(p,VO,VE,.185,.013,4),caps(p,VO,(-.24,.62,.62),.016)),(-.45,.60,.02),(-.03,1.21,.66),.008,520,lambda p,n:mezcla(*lleno(p,C(70,38,22),.45),lon(p-V(*VO))<.14,C(196,196,198),.88),None,.6,ao=.03)
    # el caballero del bombín
    MU,BA=manos_volante(VO,VE,.185,.013,.15); J,cab=sentado(-.24,.845,-.20,MU,[(-.15,.62,.30),(-.33,.62,.30)],echado=.04,barra=BA,muslo=.42,pierna=.36,abre=.03)
    def bombin(q,f=True): d=elip(q,(0,.070,-.004),(.098,.105,.116)); d=np.maximum(d,.058-q[...,1]); r=np.sqrt((q[...,0]/.98)**2+((q[...,2]+.004)/1.16)**2); al=np.maximum(np.abs(q[...,1]-.060-.9*np.maximum(np.abs(q[...,0])-.09,0)**1.2)-.005,np.abs(r-.110)-.036); d=u(d,al,.006); return bulto(d,np.where(q[...,1]<.09,q[...,1]-.073,9.),.014,.003) if f else d
    def bigote(q,f): e=esp(q); d=cadena(e,[(.0,-.0425,.1055,.0066),(.016,-.0445,.1015,.0070),(.032,-.0425,.0920,.0050),(.045,-.0330,.0850,.0026),(.048,-.0255,.0845,.0014)],.005); return d-(.0010*(ruido(q*V(1,.3,1),420,2)-.5) if f else 0)
    ca=Cara(.60,(224,178,154),(46,40,38),corte=.2,cejas=1.2,sonrisa=.3)
    def cha(q,n,c,g): c,g=mezcla(c,g,(np.abs(q[...,0])<.020+.02*ss(.0,-.05,q[...,1]))*(q[...,1]>-.02)*(q[...,2]>0),C(110,24,34),.3); return c,g
    civil(v,'senor','cabeza',J,cab,ca,C(236,234,228),C(66,66,72),(24,22,22),mas=[(bombin,lambda q,n:mezcla(*lleno(q,C(24,24,27),.10),np.abs(q[...,1]-.073)<.013,C(48,46,50),.3)),(bigote,lambda q,n:lleno(q,C(44,38,36),.2))],manga=1.5,chaq=C(58,60,68),cuello=C(240,238,232),dibujo=cha,caras=3800,peso=.6,gordo=.5,guantes=(150,120,84),hi=(.15,.19,.17))
    pon_rueda(v,'rueda',RR,.130,.215,NEG,2600,1.15,agujeros=0,s=2)
    def horq(p): return np.minimum(cadena(esp(p),[(.09,0,0,.022),(.10,.18,.10,.024),(.10,.30,.30,.022)],.02),cil(p,(-.10,0,0),(.10,0,0),.020))
    v.pon('caja',lambda p:horq(p-V(0,RR,ZT)),(-.14,RR-.05,ZT-.05),(.14,RR+.34,ZT+.36),.010,260,lambda p,n:chapa(p,n,C(40,40,42),.5,.3,.3,3,.2,.6),None,.4)
    o=lambda c:(lambda q:q+np.array(c)*E); v.guarda(lejos=2400,poses={'cabeza':o(cab),'rueda':[o(c) for c in((VIA,RR,EJ),(-VIA,RR,EJ),(0,RR,ZT))]}); print('cabeza',[round(a*E,4) for a in cab])
