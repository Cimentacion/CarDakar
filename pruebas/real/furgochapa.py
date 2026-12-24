#!/usr/bin/env python3
"""La Ondulada (diseño propio): furgoneta de panadero de chapa ondulada, con el morro plano, el techo en bóveda y el portón que se abre"""
from persona import *
from choque import volante
CRE=C(222,196,162); CR2=C(206,178,142); VER=C(38,86,64); NEG=C(26,25,24)
ZT,ZC,ZM=-1.72,.42,1.50          # trasera, separación con la cabina, morro
RR,ZR=.315,(.98,-.98)
# ---------------- caja
WC=.735
def techo_c(x): return 1.52+.42*np.sqrt(np.clip(1-(x/(WC+.03))**2,0,1))**1.05
def caja_v(p): x=np.abs(p[...,0]); y=p[...,1]; z=p[...,2]; sec=np.where(y>1.52,(np.sqrt((x/(WC))**2+((y-1.52)/.42)**2)-1)*.52,x-WC); return y_(y_(sec,.52-y,.02),np.abs(z-(ZT+ZC)/2)-(ZC-ZT)/2,.025)
def onda(t,p=.062): return np.abs(np.sin(t*math.pi/p))
def puerta_t(x,y): return poli(np.abs(x),y,[(.0,.60),(.545,.60),(.545,1.44),(.44,1.70),(.25,1.80),(0,1.83)],.02)
def vent_t(x,y): return caja2(np.abs(x)-.255,y-1.36,.105,.195,.06)
def pasos(p): d=9.; return np.minimum(*[np.sqrt((p[...,2]-z)**2+(p[...,1]-RR)**2)-.40 for z in ZR])
def caja_f(p,f=True):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; d=caja_v(p); t=(z<ZT+.06)
    if f:
        lat=(x>.6)&(y<1.50)&(y>.56)&(z>ZT+.10)&(z<ZC-.05); m=ss(.0,.05,np.minimum(np.minimum(y-.56,1.485-y),np.minimum(z-ZT-.09,ZC-.045-z))); d=np.where(lat,d-.017*onda(z)*m,d)          # costados: canales de pie
        a=np.arctan2(x,(y-1.52)*WC/.42+1e-6); tec=(y>1.54)&(z>ZT+.09)&(z<ZC-.02); d=np.where(tec,d-.013*onda(a*.62,.062)*ss(0,.05,np.minimum(z-ZT-.09,ZC-.02-z)),d)          # bóveda: canales a lo largo
        d=np.where((x>.60),bulto(d,y-1.518,.022,.014),d); d=np.where((y>.6)&~t,bulto(d,z-ZT-.055,.028,.010),d); d=np.where(~t,bulto(d,z-ZC+.025,.022,.010),d); d=np.where(~t&(x>.5),bulto(d,z+.62,.016,.010),d)
        pt=puerta_t(p[...,0],y); d=np.where(t,surco(d,pt,.009,.012),d); 
    d=res(d,np.maximum(pasos(p),.40-x),.01) if True else d
    d=np.maximum(d,-np.maximum(np.maximum(caja_v(p)+.045,.62-y),-9)); d=np.where(z<ZT+.12,np.maximum(d,-np.maximum(pt_(p)+.004,-9)),d); return d
def pt_(p): return puerta_t(p[...,0],p[...,1])
def hierro(p,s=1): return fbm(p*V(1,1,1),8,s)
def viejo(p,n,col,s=0,suc=.45,oxi=.30):
    c,g=chapa(p,n,col,suc,oxi,.40,s,.35,1.2); a=fbm(p,3.2,s+11); c,g=mezcla(c,g,ss(.58,.72,a)*.22,col*V(.86,.80,.74),.25); r=ss(.655,.70,fbm(p,11,s+13)*.7+fbm(p,43,s+14)*.3); c,g=mezcla(c,g,r*.8,C(112,82,62),.10); return c,g
def pinta_caja(p,n):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; t=(z<ZT+.06); c,g=viejo(p,n,CRE,3); den=(caja_v(p)<-.02); c=np.where(den[...,None],CR2*V(.55,.52,.50),c); g=np.where(den,.12,g)
    lat=(x>.6)&(y<1.5); c=c*(1-.20*lat*(1-ss(.0,.45,onda(z))))[...,None]; a=np.arctan2(x,(y-1.52)*WC/.42+1e-6); c=c*(1-.18*(y>1.55)*(1-ss(.0,.45,onda(a*.62,.062))))[...,None]
    c,g=mezcla(c,g,t*ss(.010,.004,np.abs(puerta_t(p[...,0],y))),C(44,34,28),.05); rx=np.where(p[...,0]>0,-z,z); sg=np.where(p[...,0]>0,-1,1); des=.80*ss(.26,.42,fbm(p,15,5))
    c,g=mezcla(c,g,(x>.6)*rotulo(rx,y,'PAN Y BOLLOS',.150,sg*-.66,1.27,fuente=SER)*des,VER,.30); c,g=mezcla(c,g,(x>.6)*rotulo(rx,y,'HORNO DE LA TRINI',.098,sg*-.66,1.06,fuente=SER)*des,VER,.30); c,g=mezcla(c,g,(x>.6)*rotulo(rx,y,'DESDE 1951',.055,sg*-.66,.92,fuente=SER)*des,C(150,60,40),.30)
    # espiga a cada lado del «desde»
    for k in(-1,1):
        ex=(rx-sg*-.66-k*.34); ey=y-.92; f_=np.minimum(np.abs(ey)+9*(np.abs(ex)>.11)-.003,np.hypot((rep(ex,.034)+.35*np.abs(ey))/1.,(np.abs(ey)-.018)*.55)-.0075+9*(np.abs(ex)>.10)); c,g=mezcla(c,g,(x>.6)*ss(.002,-.002,f_)*des,C(178,122,42),.3)
    return c,g
SER='/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf'
# ---------------- hojas del portón (se abren): pivotan en x = ±.55
def hoja_p(s):
    def f(p,fi=True):
        q=p+V(s*.55,0,ZT); x=q[...,0]*s; y=q[...,1]; z=q[...,2]; d=np.maximum(np.maximum(pt_(q)+.012,.006-x),np.abs(z-ZT-.022)-.020); d=res(d,vent_t(q[...,0],y),.004); 
        if fi: d=bulto(d,np.abs(vent_t(q[...,0],y)-.014),.013,.010); d=surco(d,caja2(np.abs(x)-.27,y-.86,.17,.17,.03),.007,.007)
        for yy in(.78,1.42): d=np.minimum(d,cil(q,(s*.555,yy-.05,ZT-.008),(s*.555,yy+.05,ZT-.008),.013,.004))
        if s>0: d=np.minimum(d,np.minimum(caps(q,(.035,.70,ZT-.022),(.035,1.62,ZT-.022),.008),caps(q,(.035,1.10,ZT-.035),(.12,1.10,ZT-.040),.010)))
        return d
    def g(p,n):
        q=p+V(s*.55,0,ZT); y=q[...,1]; x=q[...,0]*s; c,g_=viejo(q,n,CRE,7); c,g_=mezcla(c,g_,(q[...,2]>ZT+.03),CR2*V(.6,.56,.52),.1); c,g_=mezcla(c,g_,ss(.022,.016,np.abs(vent_t(q[...,0],y))),NEG,.25); c,g_=mezcla(c,g_,ss(.006,.002,np.abs(caja2(np.abs(x)-.27,y-.86,.17,.17,.03))),C(70,54,44),.1); return mezcla(c,g_,(s>0)&(np.abs(q[...,0]-.035)<.012)&(q[...,2]<ZT-.012),C(150,148,142),.75)
    return f,g
# ---------------- cabina
def zf(y): return it(y,[.35,.55,.80,1.00,1.16,1.50,1.80],[1.40,1.47,1.50,1.485,1.43,1.27,1.10])
def an(y,z): return .720-.05*ss(1.1,1.75,y)-.07*ss(1.0,1.5,z)-.035*ss(.62,.40,y)
def cab(p):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; f=zf(y)-.10*(x/.7)**2.4; d=y_(x-an(y,z),z-f,.10); d=y_(d,y-(1.80+.05*(1-(x/.7)**2)),.09); d=y_(d,.36-y,.05); return y_(d,ZC-.02-z,.02)
def pb(x,y): return poli(np.abs(x),y,[(0,1.19),(.52,1.19),(.505,1.66),(.47,1.70),(0,1.70)],.025)
def vl(z,y): return poli(z,y,[(.56,1.16),(1.17,1.16),(1.02,1.64),(.985,1.68),(.56,1.68)],.02)
def pu(z,y): return poli(z,y,[(.50,.50),(.62,.50),(.86,.76),(1.26,.78),(1.27,1.06),(1.225,1.14),(1.05,1.72),(.50,1.72)],.015)
def cabina(p,f=True):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; c=cab(p); c2=c
    fr=(z>.9)&(np.abs(x)<.60); 
    if f:
        c2=np.where(fr,c2-.010*ss(.026,.016,np.abs(pb(x,y)-.012)),c2); c2=np.where(x>.5,surco(c2,pu(z,y),.008,.011),c2); c2=np.where(x>.5,c2-.008*ss(.022,.014,np.abs(vl(z,y)-.010)),c2); c2=np.where((x>.45)&(z<1.32),bulto(c2,y-1.10,.014,.008),c2)
        re=caja2(x,y-.735,.28,.085,.02); c2=np.where(z>1.2,surco(c2,re,.007,.008),c2); c2=np.where((z>1.2)&(re<-.012),c2+.012*ss(.35,.75,onda(y,.028)),c2); c2=np.where(z>1.2,bulto(c2,x-.0+9*((y>1.12)|(y<.85)),.012,.010),c2)
    d=np.maximum(c2,-(c+.030)); d=np.maximum(d,-np.maximum(pb(x,y),.95-z)); d=np.maximum(d,-np.maximum(vl(z,y),.5-x)); d=np.maximum(d,-np.maximum(np.maximum(caja2(x,y-1.05,.60,.55,.05),z-ZC-.06),-9)); d=res(d,np.maximum(pasos(p),.40-x),.01); return d
def p_cabina(p,n):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; c,g=viejo(p,n,CRE,1); de=cab(p)<-.016; c=np.where(de[...,None],CR2*V(.62,.58,.54),c); g=np.where(de,.12,g); fr=(z>.9)&(x<.60); c,g=mezcla(c,g,fr*ss(.026,.020,np.abs(pb(x,y)-.006)),NEG,.22); c,g=mezcla(c,g,(x>.5)*ss(.020,.015,np.abs(vl(z,y)-.004)),C(70,56,46),.2); c,g=mezcla(c,g,(x>.5)*ss(.007,.003,np.abs(pu(z,y))),C(48,36,30),.05); re=caja2(x,y-.735,.28,.085,.02); c,g=mezcla(c,g,(z>1.2)&(re<-.010)&(onda(y,.028)>.55),C(40,32,28),.1)
    q=np.hypot(p[...,0],(y-.985)); c,g=mezcla(c,g,(z>1.2)*ss(.062,.058,q),VER,.44); c,g=mezcla(c,g,(z>1.2)*(q<.06)*rotulo(p[...,0],y,'T',.075,0,.985,fuente=SER),C(236,214,160),.44); return mezcla(c,g,(z>1.2)*ss(.004,.001,np.abs(q-.053)),C(236,214,160),.44)
def aletas(p,f=True):
    """guardabarros de delante y de atrás, estampados aparte"""
    x=np.abs(p[...,0]);y=p[...,1]; d=9.
    for zz,w0,w1 in((ZR[0],.40,.80),(ZR[1],.46,.795)):
        z=p[...,2]-zz; r=np.sqrt(z*z+(y-RR)**2); s=y_(np.abs(r-.405)-.010,np.abs(x-(w0+w1)/2)-(w1-w0)/2,.012); la=y_(np.abs(x-w1+.004)-.009,np.maximum(np.abs(r-.36)-.045,-9),.008); q=np.minimum(u(s,la,.02),9.); q=np.maximum(q,.24-y+.10*ss(.0,.35,np.abs(z))*0); d=np.minimum(d,q)
        if f: d=bulto(d,np.where(np.abs(x-w1)<.02,r-.352,9.),.012,.007)
    return d
def morro(p,f=True):
    """parachoques de chapa doblada, matrícula, faros en su cuenco, intermitentes y pilotos"""
    e=esp(p); y=p[...,1]; z=p[...,2]; x=e[...,0]; zz=1.545-.10*(x/.72)**2.4; d=y_(y_(np.abs(z-zz+.012)-.016+.0*x,np.abs(y-.465)-.072,.02),x-.735,.015)
    if f: d=d-.010*ss(.022,.012,np.abs(y-.465))
    d=np.minimum(d,caja(p,(0,.62,1.505),(.17,.050,.010),.005)); a,b,k=faro(e,(.43,.905,1.475),(.12,.02,1),.088,.10); d=np.minimum(d,np.minimum(a,np.minimum(b,k))); d=np.minimum(d,elip(e,(.60,.70,1.395),(.035,.035,.035)))
    d=np.minimum(d,cil(e,(.62,1.60,ZT-.03),(.62,1.60,ZT+.02),.036,.008)); d=np.minimum(d,caja(p,(0,1.885,ZT-.0),(.16,.045,.010),.004)); d=np.minimum(d,cil(e,(.655,.66,ZT-.03),(.655,.66,ZT+.02),.034,.008)); return np.minimum(d,caja(p,(0,.50,ZT-.02),(.70,.045,.022),.012))
def p_morro(p,n):
    e=esp(p); x=e[...,0];y=p[...,1];z=p[...,2]; c,g=viejo(p,n,CR2,9,.6,.5); a,b,k=faro(e,(.43,.905,1.475),(.12,.02,1),.088,.10); m=metal(p,n,(196,194,188),.90,2,.3); l=pinta_faro(e,(.43,.905,1.475),(.12,.02,1),.088); i1=(b<.002)&(z>1.3); i2=(k<.002)&(k<=b)&(z>1.3); c=np.where(i1[...,None],m[0],c); g=np.where(i1,m[1],g); c=np.where(i2[...,None],l[0],c); g=np.where(i2,l[1],g)
    ma=((z>1.49)&(np.abs(y-.62)<.055)&(x<.175))|((z<ZT)&(np.abs(y-1.885)<.05)&(x<.17)); c,g=mezcla(c,g,ma,NEG,.35); c,g=mezcla(c,g,ma*rotulo(p[...,0]*np.sign(z),y,'TRG 1951',.050,0,np.where(z>0,.62,1.885)),C(232,230,220),.35); c,g=mezcla(c,g,(elip(e,(.60,.70,1.395),(.035,.035,.035))<.003),C(230,130,30),.46); return mezcla(c,g,(z<ZT+.0)&(x>.6)&(y>.6),C(176,24,18),.46)
def bajos(p): e=esp(p); d=caja(e,(.32,.44,-.20),(.035,.055,1.42),.01); d=np.minimum(d,cil(p,(-.62,RR,ZR[1]),(.62,RR,ZR[1]),.040)); d=np.minimum(d,cil(p,(-.62,RR,ZR[0]),(.62,RR,ZR[0]),.036)); d=np.minimum(d,elip(p,(0,RR,ZR[1]),(.13,.13,.14))); d=np.minimum(d,cil(p,(0,RR+.03,ZR[1]),(0,.42,.6),.028)); d=np.minimum(d,caja(p,(0,.46,.80),(.24,.13,.30),.05)); return np.minimum(d,caja(p,(-.30,.36,-.25),(.14,.10,.24),.03))
def dentro(p):
    d=caja(p,(0,.60,.90),(.60,.03,.42),.01); d=np.minimum(d,caja(p,(0,1.10,1.24),(.60,.055,.10),.03))
    for sx in(-.31,.31): d=np.minimum(d,u(caja(p,(sx,.86,.68),(.22,.07,.21),.05),caja(gira(p,'x',.14,(sx,.92,.50)),(sx,1.13,.50),(.21,.25,.05),.045),.04)); d=np.minimum(d,caja(p,(sx,.70,.68),(.17,.10,.17),.01))
    # suelo de la caja y las estanterías con el pan
    d=np.minimum(d,caja(p,(0,.60,(ZT+ZC)/2),(.68,.02,(ZC-ZT)/2-.03),.005)); 
    for yy in(.90,1.22,1.52): d=np.minimum(d,caja(esp(p),(.47,yy,-.75),(.20,.018,.84),.004))
    return d
def p_dentro(p,n): c,g=cuero(p,n,(120,84,56),3); t=(p[...,2]<.35); m=lleno(p,C(150,112,72),.1); c=np.where(t[...,None],m[0]*(.8+.4*fbm(p*V(8,8,.6),4,3))[...,None],c); return mezcla(c,g,(p[...,2]>1.12)&(p[...,1]>1.0),CR2*.8,.35)
def hogaza(v,parte,c,e,t=0,cual=0):
    """barra o pan redondo, malla suelta"""
    def f(p,fi=True):
        q=gira(p,'y',t,c); d=elip(q,c,(e*.055,e*.045,e*.16)) if cual==0 else elip(q,c,(e*.10,e*.062,e*.10))
        if fi: w=(q[...,2]-c[2])/(e*.16) if cual==0 else np.minimum(np.abs(rep(q[...,0]-c[0],e*.055)),np.abs(rep(q[...,2]-c[2],e*.055)))*20; d=np.where(q[...,1]>c[1]+.012,surco(d,rep((q[...,2]-c[2])+(q[...,0]-c[0])*.8,e*.06) if cual==0 else w*.05,.010*e,.007*e),d)
        return d
    return f
if __name__=='__main__':
    E=1.38; v=Vehiculo('furgochapa',E,1536); f0=lambda f:(lambda p:f(p,False)); T=lambda pts,r,c=(.07,.07,.07),g=.3,l=6:v.tubo('caja',pts,r,c,g,l)
    v.pon('caja',f0(caja_f),(-.80,.48,ZT-.04),(.80,2.0,ZC+.04),.0145,4600,pinta_caja,caja_f,1.2,dentro=lambda p:caja_v(p)<-.022,ao=.09)
    v.pon('caja',f0(cabina),(-.78,.32,.36),(.78,1.90,1.56),.0125,5200,lambda p,n:p_cabina(p,n),cabina,1.15,dentro=lambda p:cab(p)<-.018,ao=.09)
    v.pon('caja',f0(aletas),(-.84,.20,-1.42),(.84,.78,1.42),.0105,2200,lambda p,n:viejo(p,n,CRE,5,.6,.45),aletas,.8)
    v.pon('caja',f0(morro),(-.76,.36,-1.80),(.76,1.96,1.62),.0095,3000,p_morro,morro,1.0,ao=.04)
    v.pon('caja',bajos,(-.66,.20,-1.68),(.66,.62,1.48),.014,900,lambda p,n:chapa(p,n,C(46,42,38),.7,.6,.15,3,.1,.5),None,.35)
    v.pon('caja',dentro,(-.70,.55,ZT),(.70,1.62,1.50),.014,1300,p_dentro,None,.45)
    # el pan: una tanda por balda
    H=[]; R=np.random.default_rng(3)
    for s in(1,-1):
        for yy in(.912,1.232,1.532 if False else 1.232):
            for k in range(6): z=ZT+.16+k*.26; H.append((hogaza(v,'pan',(s*(.44+.04*R.random()),yy+.05,z),1.15+.25*R.random(),R.uniform(-.25,.25)+(math.pi/2 if k%3==2 else 0),k%2)))
    def pan(p,f=True): return np.minimum.reduce([h(p,f) for h in H])
    def p_pan(p,n): c,g=lleno(p,C(196,122,54),.2); a=fbm(p,14,3); c=c*(.72+.55*a)[...,None]; d=pan(p); y=n[...,1]; return mezcla(c,g,ss(.0,-.6,y)*.7,C(120,66,30),.1)
    v.pon('caja',lambda p:pan(p,False),(-.64,.90,ZT+.0),(.64,1.36,ZC-.2),.0125,1500,p_pan,pan,.55,ao=.05)
    for k,s in(('puerta_i',1),('puerta_d',-1)):
        f,g=hoja_p(s); v.pon(k,lambda p,f=f:f(p,False),((-.58 if s>0 else -.05),.55,-.08),((.05 if s>0 else .58),1.86,.08),.0095,900,g,f,1.1,ao=.04)
        for sg in(1,): x0=s*.255-s*.55; w,h=.105,.195; v.malla('cristal_'+k,[(x0-w,1.36-h,.018),(x0+w,1.36-h,.018),(x0+w,1.36+h,.018),(x0-w,1.36+h,.018)],[(0,0,-1)]*4,[[0,1,2],[0,2,3]],(.55,.62,.62),.3,)
    fr=cab
    cristal(v,'cristal',fr,'z',(-.55,.55),(1.16,1.73),pb,10,desde=2.); 
    for s in(1,-1): cristal(v,'cristal',fr,'x',(.54,1.19),(1.14,1.70),vl,7,desde=1.1,sentido=s); T([(s*.70,1.17,.80),(s*.70,1.42,.80),(s*.66,1.67,.80)],.008,(.5,.42,.35),.3,4)
    # limpias, espejos, manillas, tirantes del guardabarros
    for s in(1,-1):
        T([(s*.30-.06,1.71,1.21),(s*.30-.14,1.36,1.375)],[.007,.004]); T([(s*.68,1.14,1.24),(s*.86,1.20,1.24),(s*.86,1.32,1.23)],.009,(.7,.7,.7),.85); T([(s*.735,1.005,.60),(s*.755,1.005,.60),(s*.755,1.005,.72),(s*.735,1.005,.72)],.008,(.7,.7,.68),.85)
        v.pon('caja',lambda p,s=s:np.maximum(elip(p,(s*.87,1.38,1.235),(.078,.078,.026)),p[...,2]*0-(p[...,2]-1.229)*1.),(s*.87-.1,1.28,1.18),(s*.87+.1,1.48,1.29),.009,150,lambda p,n:mezcla(*metal(p,n,(196,196,194),.9),p[...,2]<1.233,C(206,214,218),.97),None,.7,ao=.02)
    VO=(-.31,1.115,1.00); VE=(0,.80,-.60); v.pon('caja',lambda p:np.minimum(volante(p,VO,VE,.185,.0125,2),caps(p,VO,(-.31,.72,1.30),.018)),(-.52,.70,.80),(-.10,1.28,1.34),.008,480,lambda p,n:lleno(p,C(48,38,32),.4),None,.6,ao=.03)
    # la Trini
    MU,BA=manos_volante(VO,VE,.185,.0125,.15); J,cab_=sentado(-.31,.935,.625,MU,[(-.21,.70,1.12),(-.41,.70,1.12)],echado=.06,barra=BA,muslo=.42,pierna=.34,abre=.03)
    def cofia(q,f): e=elip(q,(0,.070,-.030),(.104,.092,.118)); d=np.maximum(e,.060-q[...,1]-.35*q[...,2]); d=u(d,np.maximum(np.abs(np.sqrt((q[...,0]/.092)**2+((q[...,2]+.012)/.108)**2)-1)*.1-.010,np.abs(q[...,1]-.064-.35*q[...,2]*-1.)-.018),.006); return d-(.006*(fbm(q,34,3,2)-.5) if f else 0)
    ca=Cara(.80,(222,170,146),(168,160,152),mujer=.8,sonrisa=1.,labios=(176,70,66),dientes=.7,corte=.35,cejas=.8)
    def pec(q,n,c,g): return mezcla(c,g,(np.abs(rep(q[...,0]+q[...,1]*0,.030))<.006)|(np.abs(rep(q[...,1],.030))<.006),C(150,170,206))
    civil(v,'panadera','cabeza',J,cab_,ca,C(224,230,238),C(70,74,84),(60,46,40),mas=[(cofia,lambda q,n:tela(q,n,C(244,242,234),3))],manga=1.0,delantal=C(240,238,230),caras=3800,peso=.6,gordo=1.0,ancho=1.02,pecho=1.,dibujo=pec)
    pon_rueda(v,'rueda',RR,.155,.185,C(210,186,152),2600,1.2,agujeros=0,h=.0095)
    o=lambda c:(lambda q:q+np.array(c)*E); v.guarda(lejos=2400,poses={'cabeza':o(cab_),'puerta_i':o((.55,0,ZT)),'puerta_d':o((-.55,0,ZT)),'rueda':[o((s*.655,RR,z)) for s in(1,-1) for z in ZR]}); print('cabeza',[round(a*E,4) for a in cab_])
