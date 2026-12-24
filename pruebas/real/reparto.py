"""Furgón de reparto japonés de los 80 (diseño y marca propios: El Caracol, «no tenemos prisa»)"""
from persona import *
CJK='/usr/share/fonts/opentype/noto/NotoSansCJK-Black.ttc'; INT='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
TUR=C(36,138,150); MAR=C(238,234,222); COR=C(222,74,50); NEG=C(24,24,26)
Z1,Z0=1.585,-1.60
RZ=(1.03,-1.02); RR=.270
def perfil(z,y): return poli(z,y,[(Z1,.36),(Z1+.02,.52),(Z1-.02,.765),(1.42,.835),(1.02,.935),(.985,.965),(.735,1.80),(.70,1.86),(Z0,1.86),(Z0,.36)],.02)
def ancho(y,z): return .705-.055*ss(1.0,1.6,z)-.030*ss(.80,.70,y)*ss(1.0,1.2,z)-.018*ss(1.0,1.86,y)
def caja_d(p): return ext(perfil(p[...,2],p[...,1]),p[...,0],ancho(p[...,1],p[...,2]),.045)
def parab(x,y): return poli(np.abs(x),y,[(0,1.045),(.575,1.045),(.545,1.735),(0,1.735)],.045)
def puerta1(z,y): return caja2(z-.375,y-1.345,.130,.385,.05)
def puerta2(z,y): return caja2(z-.040,y-1.345,.130,.385,.05)
def hoja(z,y): return np.minimum(caja2(z-.375,y-1.075,.166,.695,.02),caja2(z-.040,y-1.075,.166,.695,.02))
def tras(x,y): return caja2(np.abs(x)-.325,y-1.40,.255,.26,.03)
def arcos(p):
    d=9.
    for zz in RZ: d=np.minimum(d,np.sqrt((p[...,2]-zz)**2+(p[...,1]-RR)**2)-.345)
    return d
def persiana(p): z,y=p[...,2],p[...,1]; return caja2(z+.905,y-1.40,.615,.385,.01)
def carro(p,f=True):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; d=caja_d(p); la=x>.55; a=arcos(p)
    hu=res(d,np.maximum(np.maximum(a,.42-x),-9),.006); d=hu
    # interior hueco de la cabina
    den=np.maximum(caja_d(p)+.028,np.maximum(np.maximum(-(z+.18),.62-y),-9)); d=res(d,np.maximum(den,y-1.80),.004)
    d=np.maximum(d,-np.maximum(np.maximum(parab(p[...,0],y),.72-z),-9)); d=np.maximum(d,-np.maximum(np.minimum(puerta1(z,y),puerta2(z,y)),.55-x))
    d=u(d,np.maximum(np.abs(np.sqrt(a*a)-.010)-.012,np.abs(x-ancho(y,z))-.012)*1.+(a<-.03)*9.,.012) if f else d
    if f:
        d=np.where(la,surco(d,hoja(z,y),.010,.012),d); d=np.where(la&(persiana(p)<0),d-.0042*np.sin(y*math.tau/.052),d); d=np.where(la,bulto(d,persiana(p),.012,.005),d); d=np.where(la,bulto(d,np.minimum(np.abs(puerta1(z,y)-.012),np.abs(puerta2(z,y)-.012)),.012,.006),d)
        ca=poli(z,x,[(1.52,-.1),(1.52,.52),(1.06,.56),(1.06,-.1)],.02); d=np.where((y>.74)&(z>1.0),surco(d,ca,.007,.010),d); d=np.where((y>.80)&(z>1.02),d-.012*ss(.03,-.03,x-.20)*ss(1.0,1.1,z),d); d=np.where((z>.7),bulto(d,np.abs(parab(p[...,0],y)-.014),.014,.008),d)
        d=np.where(la,surco(d,caja2(z+1.02,y-.80,.055,.07,.01),.005,.005),d); d=np.where(z<-1.5,surco(d,np.minimum(np.abs(x),caja2(x,y-1.10,.60,.66,.03)),.007,.010),d)
    return d
def caracol(a,b,r=.17):
    """el caracol: concha que es un paquete; → máscaras (blanco, concha, raya)"""
    q=np.stack([a,b,0*a],-1); cu=cadena(q,[(-.115,-.060,0,.012),(-.03,-.070,0,.024),(.055,-.062,0,.024),(.100,-.012,0,.020),(.105,.030,0,.021)],.015); cu=np.minimum(cu,np.minimum(caps(q,(.098,.040,0),(.082,.082,0),.0055),caps(q,(.112,.040,0),(.128,.080,0),.0055))); cu=np.minimum(cu,np.minimum(np.hypot(a-.082,b-.085)-.010,np.hypot(a-.128,b-.083)-.010)); co=caja2(a*math.cos(.10)+b*math.sin(.10)+.018,-a*math.sin(.10)+b*math.cos(.10)-.020,.072,.062,.012); t=np.arctan2(b-.020,a+.018); rr=np.hypot(a+.018,b-.020); es=np.abs(rr-(.010+.0082*((t/math.tau)%1+np.floor(np.clip((rr-.010)/.0082,0,5)-((t/math.tau)%1)+.5))))-.0022; return cu,co,np.where(rr<.050,es,9.)
def pinta_carro(p,n):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; rx=np.where(p[...,0]>0,-z,z); sg=np.where(p[...,0]>0,-1.,1.); la=(x>.58)&(np.abs(n[...,0])>.6); lin=.985
    c0=np.where(((y<lin)|((z>.98)&(y<1.0)))[...,None],TUR,MAR); c,g=chapa(p,n,c0,.30,.16,.37,5,.25,1.0); c,g=mezcla(c,g,(y>1.80)|((n[...,1]>.8)&(z<.75)&(y>1.7)),TUR*V(.92,.95,.95)); c,g=mezcla(c,g,ss(.006,.001,np.abs(y-lin-.014))*la*(z<.72),COR); c,g=mezcla(c,g,ss(.012,.0,np.abs(hoja(z,y)))*la*.7,C(40,40,38),.1)
    f_=np.minimum(np.abs(puerta1(z,y)),np.abs(puerta2(z,y)))<.016; c,g=mezcla(c,g,f_&la,NEG,.2); c,g=mezcla(c,g,(np.abs(parab(p[...,0],y))<.018)&(z>.7)&(n[...,2]>.1),NEG,.22); den=caja_d(p)<-.016; c,g=mezcla(c,g,den,C(96,100,98),.2)
    # logo: círculo coral con el caracol
    a=(rx-sg*-1.02*-1.)*1.; a=np.where(p[...,0]>0,-(z+1.03),(z+1.03)); a=a*1.; b=y-1.515; k=np.hypot(a,b)-.185; lo=la&(z<-.3); c,g=mezcla(c,g,lo*ss(.002,-.002,k),COR,.44); cu,co,es=caracol(a*.80+.004,b*.80); c,g=mezcla(c,g,lo*ss(.002,-.001,cu)*(k<-.004),C(250,246,236),.44); c,g=mezcla(c,g,lo*ss(.002,-.001,co)*(k<-.004),C(214,166,104),.3); c,g=mezcla(c,g,lo*ss(.0015,-.0005,es)*(k<-.004),C(110,66,34),.3); c,g=mezcla(c,g,lo*(np.abs(k+.012)<.0035),C(250,246,236),.44)
    T=lambda t,al,zz,yy,fu=INT:rotulo(np.where(p[...,0]>0,-(z-zz),(z-zz)),y,t,al,0.,yy,fuente=fu)
    c,g=mezcla(c,g,la*T('EL CARACOL',.105,-.93,1.235),COR,.44); c,g=mezcla(c,g,la*T('カタツムリ便',.080,-.93,1.118,CJK),C(30,60,70),.4); c,g=mezcla(c,g,la*T('PAQUETERÍA SIN PRISA',.046,-.93,1.050)*(z<-.3),C(30,60,70),.4)
    c,g=mezcla(c,g,la*T('Nº 88',.075,-.62,.84),MAR,.42); c,g=mezcla(c,g,la*T('急ぎません',.062,-.62,.735,CJK),MAR,.42); q=caja2(z-.375,y-.76,.105,.055,.008); c,g=mezcla(c,g,la*(q<0),C(244,240,228),.4); c,g=mezcla(c,g,la*T('FRÁGIL',.045,.375,.76)*(q<0),COR,.4)
    fr=(n[...,2]>.2)&(z>.68)&(y>1.75); c,g=mezcla(c,g,(np.abs(y-.90)<.04)*(z>1.05)*(n[...,1]>.5)*0,COR); 
    tr=(z<-1.55)&(n[...,2]<-.5); c,g=mezcla(c,g,tr*rotulo(-p[...,0],y,'EL CARACOL',.10,0.,.88),COR,.42); c,g=mezcla(c,g,tr*rotulo(-p[...,0],y,'¿QUIÉN TIENE PRISA?',.055,0.,.77),MAR if False else C(244,240,228),.42)
    ch=ss(.60,.80,fbm(p*V(9,.7,9),1.,9))*ss(.9,.4,y)*.35; return mezcla(c,g,ch,C(110,92,72),.1)
def techo(p,f=True):
    d=ext(poli(p[...,2],p[...,1],[(.80,1.835),(.74,1.885),(.40,1.930),(-1.55,1.930),(-1.63,1.900),(-1.63,1.850)],.01),p[...,0],.722,.02); d=d-(.004*np.sin(p[...,0]*52)*(p[...,1]>1.90) if f else 0); return np.minimum(d,caja(p,(.0,1.955,.30),(.17,.035,.12),.02))
def pinta_techo(p,n): c,g=chapa(p,n,TUR*V(.95,1.,1.),.4,.14,.38,2,-3,-2); return mezcla(c,g,(np.abs(p[...,0])<.18)&(p[...,1]>1.936)&(np.abs(p[...,2]-.30)<.14),C(210,208,200),.3)
def morro(p,f=True):
    """parrilla, faros cuadrados y paragolpes negros"""
    e=esp(p); x=e[...,0]; y=p[...,1]; z=p[...,2]; d=caja(p,(0,.655,1.575),(.375,.072,.035),.012); d=surco(d,np.where((z>1.59),rep(y,.028),9.),.009,.018) if f else d; d=np.minimum(d,caja(e,(.480,.655,1.565),(.100,.082,.045),.012)); b=caja(p,(0,.485,1.625),(.665,.062,.075),.025); b=np.minimum(b,caja(e,(.640,.485,1.48),(.030,.062,.16),.02)); b=surco(b,np.where(z>1.6,np.abs(y-.485)-.028,9.),.005,.005) if f else b; d=np.minimum(d,b)
    d=np.minimum(d,caja(e,(.44,.487,1.700),(.085,.028,.012),.006)); d=np.minimum(d,caja(e,(.655,.665,1.42),(.012,.026,.045),.006)); d=np.minimum(d,caja(p,(-.16,.487,1.712),(.115,.060,.007),.004)); t=caja(p,(0,.47,-1.65),(.67,.055,.05),.02); d=np.minimum(d,t); d=np.minimum(d,caja(e,(.595,.70,-1.615),(.055,.115,.022),.01)); return np.minimum(d,caja(p,(.0,.60,-1.628),(.12,.062,.008),.004))
def pinta_morro(p,n):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; c,g=lleno(p,NEG*1.3,.22); a=fbm(p,9,3); c,g=mezcla(c,g,ss(.45,.7,a)*.3,C(96,86,72),.08); fa=(caja2(x-.480,y-.655,.082,.064,.01)<0)&(z>1.585); es=.5+.5*np.sin(x*420); c=np.where(fa[...,None],(C(226,228,224)*(.72+.25*es+.25*ss(.09,.0,np.hypot(x-.47,y-.65))*1.)[...,None]).clip(0,1),c); g=np.where(fa,.49,g); c,g=mezcla(c,g,(np.abs(caja2(x-.480,y-.655,.082,.064,.01)-.006)<.006)&(z>1.585),C(190,190,188),.86)
    c,g=mezcla(c,g,((caja2(x-.44,y-.487,.088,.031,.006)<0)&(z>1.695))|((x>.645)&(np.abs(y-.665)<.03)&(z>1.3)&(z<1.5)),C(236,126,24),.47); m=(caja2(p[...,0]+.16,y-.487,.12,.064,.004)<0)&(z>1.712); c,g=mezcla(c,g,m,C(20,20,20),.4); c,g=mezcla(c,g,m*np.maximum(rotulo(p[...,0],y,'さ 15-88',.055,-.16,.470,fuente=CJK),rotulo(p[...,0],y,'浜松 40',.026,-.16,.525,fuente=CJK)),C(246,206,40),.4)
    pi=(z<-1.60)&(x>.53)&(y>.58); c,g=mezcla(c,g,pi,np.where((y>.74)[...,None],C(226,120,24),np.where((y>.65)[...,None],C(186,24,22),C(226,222,214))),.47); q=(z<-1.632)&(np.abs(p[...,0])<.13)&(np.abs(y-.60)<.066); c,g=mezcla(c,g,q,C(20,20,20),.4); return mezcla(c,g,q*rotulo(-p[...,0],y,'さ 15-88',.055,0,.60,fuente=CJK),C(246,206,40),.4)
def bajos(p,f=True): e=esp(p); d=caja(p,(0,.36,0),(.50,.07,1.45),.02); d=np.minimum(d,cil(e,(.0,RR,RZ[0]),(.60,RR,RZ[0]),.045)); d=np.minimum(d,cil(e,(0,RR,RZ[1]),(.60,RR,RZ[1]),.055)); d=np.minimum(d,elip(p,(0,RR,RZ[1]),(.13,.11,.13))); d=np.minimum(d,cil(p,(.36,.27,-1.2),(.36,.27,-1.74),.026)); return np.minimum(d,cil(p,(.36,.27,-.55),(.36,.27,-1.15),.065,.02))
def dentro(p,f=True):
    d=caja(p,(0,.66,.35),(.62,.03,.60),.01); d=np.minimum(d,caja(p,(0,.90,.86),(.60,.13,.10),.04)); 
    for sx in(-.31,.31): d=np.minimum(d,u(caja(p,(sx,.875,.17),(.21,.06,.20),.05),caja(gira(p,'x',.12,(sx,1.1,-.06)),(sx,1.16,-.055),(.20,.27,.05),.045),.04)); d=np.minimum(d,caja(p,(sx,1.50,-.09),(.11,.075,.035),.03)); d=np.minimum(d,caja(p,(sx,.76,.17),(.16,.08,.16),.01))
    c_=V(-.31,1.10,.60); e=V(0,.72,-.69); q=p-c_; h=q@e; r=lon(q-h[...,None]*e); d=np.minimum(d,np.sqrt((r-.165)**2+h*h)-.013); d=np.minimum(d,np.maximum(np.abs(h)-.010,np.maximum(np.abs(q[...,0]*.0+q[...,1]*.69+q[...,2]*.72)-.018,r-.165))); d=np.minimum(d,caps(p,tuple(c_),(-.31,.88,.80),.022)); 
    for cx,cy,cz,a,b,cc in((-.30,.86,-.02,.0,0,0),): pass
    return d
def pinta_den(p,n): y=p[...,1]; c,g=cuero(p,n,(196,180,150),3); c,g=mezcla(c,g,(y<.70)|(p[...,2]>.72),C(62,64,66),.15); q=lon(p-V(-.31,1.10,.60))<.19; return mezcla(c,g,q,C(70,72,72),.35)
CAJAS=[(.36,.98,-.02,.17,.13,.11,.1),(-.33,1.20,-.155,.0,0,0,0)]
def bultos(p,f=True):
    """paquetes apilados detrás de los asientos, contra el cristal de la puerta"""
    d=9.
    for cx,cy,cz,a,b,cc,t in ((.42,.83,-.14,.20,.13,.028,.0),(.40,1.09,-.145,.17,.12,.024,.0),(.44,1.32,-.142,.14,.10,.026,.0),(-.42,.90,-.14,.18,.20,.026,.0),(-.38,1.22,-.142,.21,.11,.024,.0),(0,.95,-.14,.17,.24,.026,.0),(.02,1.30,-.142,.15,.10,.026,0)): d=np.minimum(d,caja(p,(cx,cy,cz),(a,b,cc),.006))
    return d
def pinta_bul(p,n): c,g=lleno(p,C(192,146,92),.10); c=c*(.85+.3*fbm(p*V(1,5,1),9,3))[...,None]; i=np.floor(p[...,0]*2.9+p[...,1]*4.1); c=c*(.82+.12*(i%3))[...,None]; c,g=mezcla(c,g,np.abs(rep(p[...,0],.40))<.024,C(226,210,170),.4); return c,g
if __name__=='__main__':
    E=1.38; v=Vehiculo('reparto',E,1408); f0=lambda f:(lambda p:f(p,False))
    v.pon('caja',f0(carro),(-.76,.30,-1.66),(.76,1.90,1.66),.0135,7200,pinta_carro,carro,1.25,dentro=lambda p:caja_d(p)<-.016,ao=.10)
    v.pon('caja',f0(techo),(-.76,1.80,-1.68),(.76,2.02,.86),.012,700,pinta_techo,techo,.6)
    v.pon('caja',f0(morro),(-.72,.38,-1.74),(.72,.86,1.76),.0095,3000,pinta_morro,morro,1.15,ao=.04)
    v.pon('caja',f0(bajos),(-.62,.17,-1.78),(.62,.46,1.50),.012,900,lambda p,n:chapa(p,n,C(46,44,42),.6,.5,.2,3,.1,.5),None,.4)
    v.pon('caja',f0(dentro),(-.66,.60,-.14),(.66,1.64,1.0),.011,2200,pinta_den,None,.55)
    v.pon('caja',bultos,(-.66,.66,-.20),(.66,1.46,-.08),.009,300,pinta_bul,None,.6)
    T=lambda pts,r,c=(.07,.07,.07),g=.3,l=6:v.tubo('caja',pts,r,c,g,l)
    for l in(1,-1): T([(l*.10+.06,1.80,.785),(l*.30+.02,1.18,.955)],[.008,.005]); T([(l*.30-.10+.02,1.24,.950),(l*.30+.14+.02,1.10,.990)],.006)
    # espejos en su marco, en la esquina
    for l in(1,-1):
        T([(l*.66,1.62,.80),(l*.84,1.62,.90),(l*.84,1.18,1.02),(l*.68,1.14,.95)],.011,c=(.06,.06,.06)); T([(l*.84,1.50,.94),(l*.68,1.42,.88)],.009)
        for yy,hh in((1.38,.10),): v.pon('caja',lambda p,l=l,yy=yy,hh=hh:caja(p,(l*.87,yy,.985),(.062,hh,.018),.02),(l*.87-.09,yy-.13,.93),(l*.87+.09,yy+.13,1.03),.009,160,lambda p,n:mezcla(*lleno(p,C(26,26,26),.3),p[...,2]<.972,C(196,204,208),.95),None,.7,ao=.02)
        T([(l*.735,.96,.215),(l*.755,.96,.215),(l*.755,1.12,.215),(l*.735,1.12,.215)],.009,(.7,.7,.7),.85)
        for yy in(.42,1.02,1.72): T([(l*.716,yy,.10),(l*.716,yy,.31)],.007,(.55,.56,.55),.7,5)
    T([(.0,1.0,1.02),(.02,1.0,1.02)],.01)
    fr=lambda p:caja_d(p)
    cristal(v,'cristal',fr,'z',(-.58,.58),(1.04,1.74),parab,9,desde=2.)
    for s in(1,-1): cristal(v,'cristal',fr,'x',(.24,.51),(.95,1.74),puerta1,5,desde=1.1,sentido=s); cristal(v,'cristal',fr,'x',(-.10,.18),(.95,1.74),puerta2,5,desde=1.1,sentido=s)
    # el repartidor
    J=dict(pel=(-.31,.965,.13),pec=(-.31,1.225,.105),cue=(-.31,1.395,.130),mira=(0,-.03,1),ho=[(-.135,1.345,.11),(-.485,1.345,.11)],co=[(-.105,1.130,.24),(-.520,1.130,.24)],mu=[(-.165,1.150,.505),(-.455,1.150,.505)],ca=[(-.225,.955,.18),(-.395,.955,.18)],ro=[(-.215,.955,.56),(-.405,.955,.56)],to=[(-.215,.735,.66),(-.405,.735,.66)],pie=[(0,-.05,1),(0,-.05,1)],man=[((-.05,.1,1),(0,-1,0),.9,.05),((.05,.1,1),(0,-1,0),.9,.05)])
    obrero(v,'obrero','cabeza',J,(-.31,1.545,.160),chal=TUR,pan=C(52,60,72),caras=3800,peso=.55,cara=Cara(.45,(214,172,140),(24,20,18),corte=.5),sombrero=gorra,pinta_som=lambda q,n:pinta_gorra(TUR,q,n))
    pon_rueda(v,'rueda',RR,.150,.165,C(214,196,150),2400,1.1,agujeros=8)
    o=lambda c:(lambda q:q+np.array(c)*E); v.guarda(lejos=2200,poses={'cabeza':o((-.31,1.545,.160)),'rueda':[o((s*.60,RR,zz)) for s in(1,-1) for zz in RZ]})
