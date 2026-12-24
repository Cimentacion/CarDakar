"""Mudanzas Lunares: un triciclo de reparto con la luna, contentísima, amarrada detrás. Estilo de ilustración a la aguada (personajes y diseño propios)"""
from orugas import *
VI=C(92,66,150); ORO=C(238,190,84); LUN=C(244,232,196); SOM=C(150,140,190); NEG=C(40,34,48); ROS=C(232,122,112)
LZ=V(-.35,.80,-.48)
def aguada(c,p,n,k=1.,s=0):
    """luz pintada a pincel: tres aguadas con el borde movido y un rayado de lápiz en la sombra"""
    z=(fbm(p*V(3,9,3),1.6,s+40)-.5)*.42+(fbm(p*V(14,40,14),1.,s+41)-.5)*.20; t=n@LZ+z; so=1-ss(-.30,-.12,t); me=1-ss(.05,.24,t); cl=ss(.60,.78,t); c=c*(1-k*.30*so-k*.20*me)[...,None]; c=c*(1-so*k*.45)[...,None]+c*V(.80,.78,1.18)*(so*k*.45)[...,None]; c=c+(V(1.,.96,.84)-c)*(cl*k*.30)[...,None]; ra=(p[...,0]+p[...,1]*1.1+p[...,2]*.8)*170+fbm(p,9,s+3)*9; li=ss(.72,.95,np.sin(ra))*ss(-.02,-.35,t)*ss(.40,.58,fbm(p,16,s+5)); c=c*(1-.28*k*li)[...,None]; return np.clip(c,0,1).astype(F)
def pinta(col,g=.10,k=1.,s=0,suc=.0):
    def f(p,n):
        c,h=lleno(p,col,g); c=c*(.94+.12*fbm(p,5,s))[...,None]; 
        if suc: c,h=mezcla(c,h,ss(.58,.72,fbm(p,8,s+9))*suc,C(70,52,60),.05)
        return aguada(c,p,n,k,s),h
    return f
# ------------------------------------------------ triciclo
RF,RT=.275,.300; ZF,ZT=1.30,-.72; XT=.585
def chasis(p,f=True):
    e=esp(p); x,y,z=e[...,0],p[...,1],p[...,2]
    # escudo, suelo y asiento
    es=poli(z,y,[(.98,.40),(1.03,.42),(.93,.98),(.88,.98)],.02); d=ext(es,p[...,0],.235-.05*float(0)+0,.02); d=np.maximum(d,x-it(y,[.38,.6,.98],[.23,.25,.16])); d=np.minimum(d,ext(poli(z,y,[(1.0,.34),(1.0,.40),(-.10,.40),(-.10,.34)],.015),p[...,0],.255,.02)); d=u(d,ext(poli(z,y,[(.56,.38),(.58,.62),(.02,.66),(.02,.38)],.04),p[...,0],.235,.05),.02)
    # caja de carga: bañera con las esquinas redondas
    b=ext(poli(z,y,[(.02,.46),(.06,.92),(-1.34,.92),(-1.38,.80),(-1.34,.46)],.05),p[...,0],.62,.07); b=res(b,caja(p,(0,.98,-.64),(.565,.26,.645),.06),.01); 
    if f:
        b=np.where(x>.55,surco(b,caja2(z+.64,y-.69,.52,.135,.05),.010,.012),b); b=np.where(z<-1.30,surco(b,caja2(p[...,0],y-.68,.42,.12,.04),.010,.012),b); b=bulto(b,y-.905,.022,.014)
        for zz in np.arange(-1.24,.05,.155): b=u(b,elip(e,(.625,.835,zz),(.012,.012,.012)),.003)
    d=np.minimum(d,b); r=np.hypot(z-ZT,y-RT); g=np.maximum(np.maximum(np.abs(r-.375+.10*np.clip(x-.66,0,.2)**1.5)-.012,.30-y),np.abs(x-.675)-.115); g=np.minimum(g,np.maximum(np.maximum(np.abs(x-.79)-.010,np.abs(r-.355)-.028),.30-y)); d=u(d,g,.01); d=np.minimum(d,cil(e,(0,RT,ZT),(XT,RT,ZT),.035)); d=np.minimum(d,elip(p,(0,RT,ZT),(.12,.10,.12))); d=np.minimum(d,caja(p,(0,.42,-.66),(.46,.05,.66),.02)); d=np.minimum(d,cil(p,(.36,.33,-.10),(.36,.33,-1.42),.030,.006)); d=np.minimum(d,cil(p,(.36,.33,-.45),(.36,.33,-1.02),.062,.02))
    d=np.minimum(d,caja(e,(.40,.30,.52),(.16,.014,.17),.006)); return np.minimum(d,cil(p,(0,.52,1.10),(0,.94,.965),.040,.01))
def pinta_cha(p,n):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; c,g=lleno(p,VI,.30); c,g=mezcla(c,g,(y>.885)&(z<.08),VI*.62,.3); c,g=mezcla(c,g,(np.abs(caja2(z+.64,y-.69,.52,.135,.05)-.020)<.006)&(x>.60),ORO,.4); rx=np.where(p[...,0]>0,-(z+.64),(z+.64)); BL='/usr/share/fonts/truetype/google-fonts/ofl/archivoblack/ArchivoBlack-Regular.ttf'; k=(x>.60)&(y>.50); c,g=mezcla(c,g,k*rotulo(rx,y,'MUDANZAS',.105,.10,.745,fuente=BL),ORO,.42); c,g=mezcla(c,g,k*rotulo(rx,y,'LUNARES',.105,.10,.625,fuente=BL),ORO,.42)
    a,b=rx+.40,y-.69; lu=np.maximum(np.hypot(a,b)-.095,-(np.hypot(a-.045,b-.020)-.080)); c,g=mezcla(c,g,k*ss(.003,-.002,lu),ORO,.42); t=(z<-1.33); BLc=-p[...,0]; c,g=mezcla(c,g,t*(np.abs(caja2(p[...,0],y-.68,.42,.12,.04)-.018)<.006),ORO,.4); c,g=mezcla(c,g,t*rotulo(BLc,y,'CON CUIDADO',.080,0.,.72,fuente=BL),ORO,.42); c,g=mezcla(c,g,t*rotulo(BLc,y,'QUE ES LA DE VERDAD',.046,0.,.615,fuente=BL),ORO,.42)
    c,g=mezcla(c,g,(y<.445)&((x<.44)),C(70,64,76),.4); c,g=mezcla(c,g,(np.hypot(x-.36,y-.33)<.07)&(z<-.08),C(170,164,168),.7); c,g=mezcla(c,g,ss(.62,.76,fbm(p,9,7))*.45*(y<.62),C(66,48,56),.05); c,g=mezcla(c,g,(y>.39)&(y<.45)&(z>.05)&(z<.98)&(x<.25)&(n[...,1]>.6),C(60,54,62),.1); return aguada(c,p,n,.9,2),g
def asiento(p,f=True): d=u(caja(p,(0,.705,.30),(.215,.050,.235),.045),caja(gira(p,'x',.16,(0,.72,.06)),(0,.86,.045),(.20,.16,.040),.038),.03); return surco(d,np.where(p[...,2]>.09,rep(p[...,0],.085),rep(p[...,0],.085)),.012,.007) if f else d
def lona(p,f=True):
    """manta acolchada debajo de la luna"""
    a=np.arctan2(p[...,0],p[...,2]+.66); d=elip(p,(0,.80,-.66),(.60,.16,.66)); return d-(.012*np.sin(p[...,0]*34)*np.sin(p[...,2]*34)+.02*np.sin(a*7) if f else 0)
# ---- horquilla, manillar y faro: cero en el eje de la rueda, gira con la dirección
def delante(p,f=True):
    e=esp(p); y,z=p[...,1],p[...,2]; d=cadena(e,[(.095,0,0,.026),(.098,.30,-.09,.028),(.060,.42,-.13,.032),(0,.44,-.135,.040)],.02); d=np.minimum(d,cil(p,(0,.38,-.12),(0,.82,-.255),.034,.008)); r=np.hypot(y,z); g=np.maximum(np.maximum(np.abs(r-.335+.10*(p[...,0]/.12)**2*.35)-.011,np.abs(p[...,0])-.105),np.maximum(-.02-y+.25*z,-9)); d=np.minimum(d,g); d=np.minimum(d,cil(e,(.0,0,0),(.13,0,0),.022)); d=np.minimum(d,cadena(e,[(0,.83,-.26,.020),(.13,.875,-.262,.018),(.27,.86,-.33,.018),(.36,.83,-.43,.018)],.02)); d=np.minimum(d,cil(e,(.27,.858,-.335),(.385,.823,-.455),.026,.008)); d=np.minimum(d,caps(e,(.27,.87,-.30),(.385,.845,-.405),.007)); 
    a,b,k=faro(p,(0,.60,.06),(0,-.06,1),.115,.17); d=np.minimum(d,np.minimum(np.minimum(a,b),k)); d=np.minimum(d,caps(p,(0,.58,-.10),(0,.56,-.20),.022)); 
    # bocina de pera
    q=gira(p,'y',.25,(-.16,.90,-.20)); d=np.minimum(d,np.maximum(np.abs(np.hypot(q[...,0]+.16,q[...,1]-.92)-it(q[...,2],[-.25,-.12,-.02,.03],[.012,.016,.035,.060]))-.005,np.maximum(-.24-q[...,2],q[...,2]-.03))); return np.minimum(d,elip(q,(-.16,.92,-.27),(.035,.035,.045)))
def pinta_del(p,n):
    c,g=lleno(p,VI,.30); y,z=p[...,1],p[...,2]; c,g=mezcla(c,g,(y>.80)|(np.abs(p[...,0])<.045)&(y>.42)&(z<-.10),C(188,182,186),.75); c,g=mezcla(c,g,(np.abs(p[...,0])>.265)&(y>.79)&(z<-.32),C(74,50,44),.15); a,b,k=faro(p,(0,.60,.06),(0,-.06,1),.115,.17); i=np.argmin(np.stack([a,b,k]),0); m=np.minimum(np.minimum(a,b),k)<.004; l,_=pinta_faro(p,(0,.60,.06),(0,-.06,1),.115); c=np.where((m&(i==0))[...,None],VI*.9,c); c=np.where((m&(i==1))[...,None],ORO,c); c=np.where((m&(i==2))[...,None],l*V(1.05,1.0,.80),c); g=np.where(m,np.choose(i,[.35,.7,.49]),g); q=(np.abs(p[...,0]+.18)<.09)&(y>.84)&(z>-.33)&(y>.85)&(np.abs(y-.92)<.07)&(p[...,0]<-.09); c,g=mezcla(c,g,q,np.where((z<-.235)[...,None],C(60,46,52),ORO),.6); return aguada(np.clip(c,0,1),p,n,.8,3),g
# ------------------------------------------------ la luna. ejes de la cara: q = (−x, y−.84, −z), mira a +z (o sea, hacia atrás del triciclo)
R=.86; EO,EY,EZ,ER=.275,.175,.690,.172
def Q(p): return np.stack([-p[...,0],p[...,1]-.84,-p[...,2]],-1)
CRA=[(-.62,.45,.42,.12),(.70,.42,.30,.10),(-.30,.80,.10,.13),(.35,.70,-.35,.17),(-.72,-.05,-.40,.18),(.80,-.15,-.22,.14),(.05,.30,-.82,.22),(-.35,-.35,-.72,.13),(.45,-.40,-.62,.16),(.62,-.52,.30,.08),(-.68,-.46,.24,.09),(.02,.84,.18,.07),(-.50,.50,-.52,.10),(.10,-.20,-.86,.08)]
def ys(x): return -.265+.95*x*x          # labio de arriba
def boca(x,y):
    """<0 dentro de la boca abierta (reposo: risa grande)"""
    w=np.clip(1-(x/.335)**2,0,1); a=ys(x)-.022; b=ys(x)-.022-.235*w**.75; return np.where(np.abs(x)<.335,np.maximum(y-a,b-y)*.62,np.hypot(np.abs(x)-.335,y-ys(.335)))
def carne(q,f=True):
    e=esp(q); x,y,z=e[...,0],e[...,1],e[...,2]; d=bola(q,(0,0,0),R); fr=ss(.25,.5,z)
    for a,b,c_,r in CRA:
        v=V(a,b,c_); v=v/np.linalg.norm(v); d=res(d,bola(q,tuple(v*F(R+r*.55)),r*1.02),.035); h=lon(q-v*F(R)); d=d-.012*np.exp(-((h-r*.92)/(r*.22))**2)
    d=u(d,elip(e,(.40,-.125,.665),(.175,.135,.150)),.09); d=u(d,elip(q,(0,-.50,.66),(.190,.130,.145)),.09); d=u(d,elip(e,(.270,.400,.690),(.185,.070,.080)),.06)          # mofletes, barbilla, arco de la ceja
    d=res(d,bola(e,(EO,EY,EZ+.02),ER*1.10),.045); n=u(cadena(q,[(0,.20,.800,.055),(0,.02,.885,.085)],.03),elip(q,(0,-.045,.905),(.105,.092,.100)),.05); n=u(n,elip(e,(.090,-.065,.855),(.050,.046,.060)),.03); d=u(d,n,.05); d=res(d,elip(e,(.047,-.118,.905),(.024,.022,.035)),.015)
    m=boca(q[...,0],y); la=np.maximum(np.abs(np.hypot(m,(z-it(np.abs(x),[0,.2,.34,.5],[.835,.795,.715,.60]))))-.036,-9); la=np.where(z>.3,la,9.); d=u(d,la,.022); d=res(d,np.maximum(m+.006,.50-z),.012) if True else d
    if f: d=np.where(z>.5,d+.010*ss(.022,.002,np.abs(np.hypot(x-.33,y+.10)-.205))*ss(-.02,-.12,y)*(x>.33),d)
    return d
def dientes(q): x,y,z=q[...,0],q[...,1],q[...,2]; fz=it(np.abs(x),[0,.2,.34],[.790,.745,.660]); d=np.maximum(np.maximum(y-ys(x)+.012,ys(x)-.062-.030*np.clip(1-(x/.30)**2,0,1)-y),np.abs(z-fz+.030)-.030); d=np.maximum(d,np.abs(x)-.290); return surco(d,rep(x,.098),.006,.006)
def lengua(q): return u(elip(q,(-.055,-.475,.60),(.105,.075,.150)),elip(q,(.055,-.475,.60),(.105,.075,.150)),.03)
def correas(p): q=Q(p); d=9.; 
def luna(p,f=True):
    q=Q(p); d=np.minimum(carne(q,f),np.minimum(dientes(q),lengua(q))); r=lon(q); 
    for zz in(-.02,-.42): d=np.minimum(d,np.maximum(np.maximum(np.abs(r-R-.012)-.012,np.abs(q[...,2]-zz)-.038),-q[...,1]-.60))
    return d
def pinta_luna(p,n):
    q=Q(p); e=esp(q); x,y,z=e[...,0],e[...,1],e[...,2]; m=n*V(-1,1,-1); a=fbm(q,2.4,3); c,g=lleno(p,LUN,.16); c,g=mezcla(c,g,ss(.40,.70,a)*.45,C(232,206,150)); c,g=mezcla(c,g,ss(.55,.75,fbm(q,7,5))*.25,C(214,190,160))
    for u_,v_,w_,r in CRA: h=lon(q-V(u_,v_,w_)/np.linalg.norm([u_,v_,w_]).astype(F)*F(R)); c,g=mezcla(c,g,ss(r*.95,r*.70,h)*.55,C(196,176,170)); c,g=mezcla(c,g,np.exp(-((h-r*.97)/(r*.10))**2)*.35,C(140,112,120))
    fr=z>.35; c,g=mezcla(c,g,np.exp(-(((x-.43)/.12)**2+((y+.12)/.10)**2))*fr*.75,C(244,140,116)); c,g=mezcla(c,g,np.exp(-((q[...,0]/.10)**2+((y+.05)/.09)**2))*(z>.85)*.45,C(244,150,120))
    # nariz con brillo, ojera pintada, cejas
    h=np.hypot(x-EO,(y-EY)*1.0); c,g=mezcla(c,g,(np.abs(h-ER*1.16)<.030)*fr*ss(-.02,.10,y-EY+.05)*.55,C(150,120,190)); yc=.415+.045*np.sin(np.clip((x-.12)/.32,0,1)*math.pi)-.05*np.clip((x-.12)/.32,0,1); ce=np.abs(y-yc)-.034*np.clip(1-np.abs((x-.28)/.17)**3,0,1); c,g=mezcla(c,g,ss(.004,-.004,ce)*((x>.11)&(x<.45))*fr,C(150,104,60)*(.75+.5*ruido(q*V(1,.3,1),60,2))[...,None],.12)
    bo=boca(q[...,0],y); de=dientes(q)<.004; le=lengua(q)<.004; prof=z<it(np.abs(q[...,0]),[0,.2,.34,.5],[.835,.795,.715,.60])-.045; c,g=mezcla(c,g,fr*ss(.050,.030,np.abs(bo-.012))*ss(-.004,.004,bo+.010)*~de*~le,C(214,92,96),.40); inn=fr&(bo<-.004)&prof; c,g=mezcla(c,g,inn,C(92,24,44),.2); c,g=mezcla(c,g,fr*de*(y>-.45)*(np.abs(q[...,0])<.30),C(250,246,230)*(1-.35*ss(.010,.0,np.abs(rep(q[...,0],.098))))[...,None],.42); c,g=mezcla(c,g,fr*le,C(236,108,120),.40)
    r=lon(q); co=(r>R+.004)&((np.abs(z+.02)<.042)|(np.abs(z+.42)<.042))&(y>-.62); c,g=mezcla(c,g,co,C(176,60,52)*(.85+.3*(np.sin((np.arctan2(q[...,0],y))*160)>0))[...,None],.12)
    c=aguada(c,p,n,.95,11); so=ss(.30,.62,-q[...,0]*.75-z*.35+fbm(q,3,8)*.5-.25)*.0; return c,g
def ojo(p,f=True): return bola(p,(0,0,0),ER)
def pinta_ojo(p,n):
    q=np.stack([-p[...,0],p[...,1],-p[...,2]],-1); an=np.arccos(np.clip(q[...,2]/ER,-1,1)); t=np.arctan2(q[...,1],q[...,0]); c,g=lleno(p,C(250,246,234),.44); c,g=mezcla(c,g,ss(.75,.45,q[...,1]/ER*-1+.2)*0,NEG); ir=C(120,84,190)*(.70+.7*ss(.52,.25,an)*(.75+.25*np.sin(t*14)))[...,None]; c,g=mezcla(c,g,ss(.60,.57,an),C(50,30,80),.46); c,g=mezcla(c,g,ss(.55,.52,an),np.clip(ir,0,1),.46); pu=an<.27; 
    c,g=mezcla(c,g,ss(.285,.26,an),C(24,14,34),.48); a,b=q[...,0]/ER,q[...,1]/ER; br=np.minimum(np.hypot(a+.16,b-.20)-.115,np.hypot(a-.16,b+.16)-.055); return mezcla(c,g,ss(.012,-.008,br)*(q[...,2]>0),C(255,255,255),.49)
def parpado(p,f=True):
    """media esfera: con el borde (el plano y=0 del reposo) mirando adelante cuando está a medio cerrar; gira sobre x"""
    q=np.stack([-p[...,0],p[...,1],-p[...,2]],-1); r=lon(q); d=np.maximum(np.abs(r-ER-.016)-.013,-q[...,1]); return np.minimum(d,np.maximum(np.abs(np.hypot(r-ER-.018,q[...,1]-.004))-.017,-q[...,2]-.02))
def pinta_par(p,n): q=np.stack([-p[...,0],p[...,1],-p[...,2]],-1); c,g=lleno(p,C(222,196,176),.18); c,g=mezcla(c,g,ss(.02,.10,q[...,1])*.6,C(176,150,200)); c,g=mezcla(c,g,q[...,1]<.020,C(70,46,70),.2); return aguada(c,p,n,.7,5),g
# ---- estrella de copiloto: cero en la base
def estrella(p,f=True):
    x,y,z=p[...,0],p[...,1]-.155,p[...,2]; r=np.hypot(x,y); a=np.arctan2(x,y); b=np.abs(ang(a,5)); L=.158; R1=.080; k=(L*np.sin(b)*0+0); X=r*np.cos(b);Y=r*np.sin(b); P1=V(L,0);P2=V(R1*math.cos(math.pi/5),R1*math.sin(math.pi/5)); e=P2-P1; nx,ny=e[1],-e[0]; l=math.hypot(nx,ny); d=((X-P1[0])*nx+(Y-P1[1])*ny)/l; d=-d if False else d; s=np.sqrt(np.maximum(d+.045,0)**2+(z*1.15)**2)-.045; s=np.where(d+.045<0,np.maximum(np.abs(z)*1.15-.045-np.clip(-(d+.045),0,.05)*.45,d),s); return s*.8
def pinta_est(p,n):
    q=np.stack([-p[...,0],p[...,1]-.155,-p[...,2]],-1); x=np.abs(q[...,0]); y=q[...,1]; c,g=lleno(p,C(250,206,96),.30); f_=q[...,2]>0; c,g=mezcla(c,g,f_*ss(.016,.013,np.hypot(x-.032,(y-.012)*.8)),NEG,.45); c,g=mezcla(c,g,f_*ss(.0055,.004,np.hypot(x-.029,y-.018)),C(255,255,255),.48); c,g=mezcla(c,g,f_*ss(.0045,.002,np.abs(np.hypot(q[...,0],y+.002)-.030))*(y<-.018),NEG,.3); c,g=mezcla(c,g,f_*np.exp(-(((x-.055)/.013)**2+((y+.012)/.010)**2))*.7,C(244,120,90)); return aguada(c,p,n,.8,6),g
if __name__=='__main__':
    E=1.36; v=Vehiculo('triciclo_luna',E,1536); f0=lambda f:(lambda p:f(p,False))
    v.pon('caja',f0(chasis),(-.84,.22,-1.46),(.84,1.0,1.08),.0125,6800,pinta_cha,chasis,.95,ao=.09)
    v.pon('caja',f0(asiento),(-.24,.62,-.02),(.24,1.05,.56),.0095,700,pinta(C(150,74,62),.25,.9,4),asiento,.8,ao=.05); v.pon('caja',f0(lona),(-.60,.76,-1.32),(.60,1.02,.02),.014,700,lambda p,n:(lambda c,g:(aguada(np.where((np.abs(rep(p[...,0],.20))<.012)[...,None]|(np.abs(rep(p[...,2],.20))<.012)[...,None],c*V(.7,.7,.7),c),p,n,.9,8),g))(*tela(p,n,C(120,150,186),4)),lona,.6,sombra=lambda p:np.minimum(lona(p,False),chasis(p,False)))
    v.pon('delante',f0(delante),(-.42,-.12,-.52),(.42,1.02,.40),.0095,3400,pinta_del,delante,1.0,ao=.05)
    v.pon('luna',f0(luna),(-.94,-.06,-1.04),(.94,1.76,.94),.0135,11500,pinta_luna,luna,1.0,ao=.09)
    v.pon('ojo',ojo,(-.19,-.19,-.19),(.19,.19,.19),.0125,700,pinta_ojo,None,1.2,ao=.01); v.pon('parpado',f0(parpado),(-.22,-.03,-.22),(.22,.22,.22),.0090,800,pinta_par,parpado,.8,ao=.02)
    # pestañas gordas en el borde del párpado (hacia −z, que es delante de la cara)
    for k in range(5): t=-.95+.475*k; a,b=math.sin(t),math.cos(t); r=ER+.02; v.tubo('parpado',[(a*r,.004,-b*r),(a*(r+.045),.012,-b*(r+.045)),(a*(r+.085)+a*.01,.045,-b*(r+.075))],[.013,.009,.002],(.24,.15,.25),.2,6)
    v.pon('estrella',f0(estrella),(-.19,-.02,-.08),(.19,.34,.08),.0075,900,pinta_est,estrella,1.3,ao=.03)
    pon_rueda(v,'rueda',RT,.13,.165,VI*255,2200,.95,agujeros=0) if False else pon_rueda(v,'rueda',RT,.13,.165,C(196,168,96),2200,.95,agujeros=6)
    T=lambda k,pts,r,c=tuple(VI*.95),g=.35,l=7:v.tubo(k,pts,r,c,g,l)
    for s in(1,-1):
        T('caja',curva([(s*.585,.90,.02),(s*.60,1.16,-.02),(s*.60,1.20,-.14),(s*.60,1.20,-1.14),(s*.60,1.16,-1.28),(s*.585,.90,-1.33)],5),.021); T('caja',[(s*.60,.90,-.42),(s*.60,1.20,-.42)],.014); T('caja',[(s*.60,.90,-.86),(s*.60,1.20,-.86)],.014)
        # guirnalda de bombillas colgando de la barra
        for k in range(9): z=-.08-.145*k; y=1.165-.030*abs(math.sin(k*math.pi/3)); v.tubo('luz',[(s*.635,y,z),(s*.650,y-.030,z)],[.013,.017],[(1.,.86,.45),(1.,.55,.45),(.75,.85,1.)][k%3],.4,6)
        T('caja',curva([(s*.632,1.18,-.05),(s*.634,1.15,-.35),(s*.632,1.18,-.65),(s*.634,1.15,-.95),(s*.632,1.18,-1.24)],5),.005,(.16,.13,.18),.2,4)
    # piloto: pijama de rayas, gorro de dormir, gafas de motorista
    J=dict(pel=(0,.80,.30),pec=(0,1.09,.335),cue=(0,1.285,.375),mira=(0,-.05,1),ho=[(.190,1.225,.345),(-.190,1.225,.345)],co=[(.335,1.015,.505),(-.335,1.015,.505)],mu=[(.350,1.085,.760),(-.350,1.085,.760)],ca=[(.095,.79,.37),(-.095,.79,.37)],ro=[(.150,.755,.76),(-.150,.755,.76)],to=[(.140,.455,.790),(-.140,.455,.790)],pie=[(.05,-.05,1),(-.05,-.05,1)],bar=[((.335,1.125,.865),(.5,-.14,-.55),(.2,.8,.2),1),((-.335,1.125,.865),(-.5,-.14,-.55),(-.2,.8,.2),1)],rb=.020)
    ca=Cara(.85,(226,164,132),(214,206,196),sonrisa=.7,barba=.15); h=Persona(J,ca,(0,1.455,.425),(0,-.10,1),(0,1,.04),1.16,.9,0.); A=Ropa(); PB,PR=C(236,232,220),C(98,132,182)
    def pij(p,f):
        d=u(h.tronco(p,.024),h.cadera(p,.030),.06)
        for k in(0,1): d=u(d,h.manga(p,k,1.80,.024),.03); d=u(d,h.pernera(p,k,1.80,.026),.035)
        return d-(caida(p,.008,22,3)+sum(arrugas(p,J['ho'][k],J['co'][k],(.2,.95),.007,.08,90,k)+arrugas(p,J['ca'][k],J['ro'][k],(.1,.95),.008,.09,80,k) for k in(0,1)) if f else 0)
    def p_pij(p,n):
        x=np.abs(p[...,0]); lo=lambda a,b:(lambda w:np.linalg.norm(p-V(*a)-np.clip(((p-V(*a))@w)/(w@w),0,1)[...,None]*w,axis=-1))(V(*b)-V(*a)); pi=(p[...,1]<.86)&(p[...,2]>.40); br=(x>.215)&(p[...,1]>.90); u_=np.where(pi,(x-.12)*1.,np.where(br,(p[...,1]+p[...,2]*.5)*1.,p[...,0])); s=np.sin(u_*math.tau/.052)>.1; c,g=tela(p,n,np.where(s[...,None],PR,PB),5); c,g=mezcla(c,g,(np.abs(p[...,0])<.006)&(p[...,2]>.42)&(p[...,1]>.9),PR*.6); return aguada(c,p,n,.95,9),g
    def zapa(p,f): return np.minimum.reduce([np.minimum(*zapato(p,J['to'][k],J['pie'][k],e=1.18,cana=.0)) for k in(0,1)])
    def piel(p,f): return np.minimum(*[u(h.mano(p,k),caps(p,tuple(V(*J['co'][k])*F(.35)+V(*J['mu'][k])*F(.65)),J['mu'][k],.036,.030),.014) for k in(0,1)])
    A.pon(pij,p_pij).pon(zapa,pinta(C(186,60,54),.1,.9,7)).pon(piel,lambda p,n:(aguada(h.piel(p,n)[0],p,n,.8,4),h.piel(p,n)[1])); v.pon('caja',A.campo(False),(-.52,.36,.08),(.52,1.40,1.02),.0100,5200,A.pinta,A.campo(),.95,ao=.07)
    def gorro(q,f=True):
        d=elip(q,(0,.075,-.012),(.108,.085,.122)); d=np.maximum(d,.040-q[...,1]); b=np.maximum(np.abs(np.hypot(q[...,0]/.98,(q[...,2]+.008)/1.12)-.104)-.016,np.abs(q[...,1]-.052)-.024); c_=cadena(q,[(0,.13,-.03,.070),(.02,.19,-.13,.052),(.05,.17,-.25,.036),(.08,.07,-.33,.024),(.09,-.02,-.36,.014)],.02); d=u(u(d,c_,.03),b,.012); d=d-(.004*np.sin(q[...,2]*70+q[...,1]*30)*(q[...,1]>.09) if f else 0); return np.minimum(d,bola(q,(.092,-.055,-.368),.036)-(.006*fbm(q,60,3) if f else 0))
    def p_gorro(q,n): c,g=tela(q,n,C(176,58,70),4); s=np.sin((q[...,2]*.9-q[...,1]*.4)*math.tau/.075)>.35; c,g=mezcla(c,g,s,C(240,232,214)); c,g=mezcla(c,g,(np.abs(q[...,1]-.052)<.027)&(q[...,2]>-.135)|(lon(q-V(.092,-.055,-.368))<.048),C(244,238,224)); return aguada(c,q,n,.9,3),g
    def gafas(q,f=True): e=esp(q); a,b,k=faro(e,(.0335,.004,.112),(.16,0,1),.029,.030); return np.minimum(np.minimum(np.minimum(a,b),k),np.maximum(np.abs(np.hypot(q[...,0],(q[...,2]+.008)/1.18)-.0855)-.004,np.abs(q[...,1]-.004)-.012))
    def p_gafas(q,n): e=esp(q); a,b,k=faro(e,(.0335,.004,.112),(.16,0,1),.029,.030); i=np.argmin(np.stack([a,b,k]),0); m=np.minimum(np.minimum(a,b),k)<.003; c,g=lleno(q,C(70,46,38),.2); c=np.where((m&(i==1))[...,None],ORO,c); c=np.where((m&(i==2))[...,None],C(120,186,196)*(.7+.6*ss(-.02,.02,q[...,1]+e[...,0]*.4))[...,None],c); return np.clip(c,0,1),np.where(m,np.choose(i,[.3,.75,.49]),g).astype(F)
    def bigote(q,f=True): e=esp(q); d=cadena(e,[(.004,-.040,.106,.012),(.030,-.046,.098,.0145),(.056,-.040,.082,.010),(.074,-.024,.070,.004)],.006); return d-(.0022*np.sin(e[...,0]*500+e[...,1]*300) if f else 0)
    h.pon_cabeza(v,'cabeza',5200,1.35,mas=[(gorro,p_gorro),(gafas,p_gafas),(bigote,lambda q,n:lleno(q,C(222,214,204),.1))],lo=(-.15,-.185,-.42),hi=(.15,.27,.17))
    o=lambda c:(lambda q:q+np.array(c)*E); LU=(0,.80,-.68); eye=lambda s:(s*EO,.80+.84+EY,-.68-EZ); print('luna',np.array(LU)*E,'ojo',np.array(eye(1))*E,'cabeza',np.array((0,1.455,.425))*E)
    v.guarda(lejos=4200,poses={'delante':o((0,RF,ZF)),'rueda':[o((0,RT,ZF)),o((XT+.09,RT,ZT)),o((-XT-.09,RT,ZT))],'luna':o(LU),'ojo':[o(eye(1)),o(eye(-1))],'parpado':[(lambda q,s=s:q@np.array([[1,0,0],[0,math.cos(.75),-math.sin(.75)],[0,math.sin(.75),math.cos(.75)]]).T+np.array(eye(s))*E) for s in(1,-1)],'estrella':[o((.50,.98,-1.20)),o((-.50,.98,-1.20))],'cabeza':o((0,1.455,.425))})
