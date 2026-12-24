"""Tranvía de obras de los años 50: cabina verde con techo gris y pantógrafo, faros redondos, franjas de aviso, y detrás plataforma con grúa naranja"""
from persona import *
VE=C(78,122,66); W,Y0,Y1,ZA,ZD=1.06,.62,2.62,.62,2.62      # ancho, alto y principio/fin de la cabina
def zf(y): return it(y,[.6,1.45,1.55,2.7],[2.62,2.60,2.585,2.42])
def cab(p):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; w=W-.05*ss(1.5,2.6,y); f=zf(y)-.10*(x/W)**2; return y_(y_(caja2(x,z-(f+ZA)/2,w,(f-ZA)/2,.09),y-Y1,.02),Y0-y,.02)
def vf(x,y): return poli(np.abs(x),y,[(0,1.62),(.86,1.62),(.83,2.44),(0,2.44)],.05)
def vl(z,y): return poli(z,y,[(1.62,1.62),(2.25,1.62),(2.20,2.42),(1.62,2.42)],.03)
def vp(z,y): return caja2(z-1.17,y-2.0,.24,.42,.06)
def va(x,y): return caja2(np.abs(x)-.50,y-2.02,.36,.38,.07)
def puerta(z,y): return caja2(z-1.17,y-1.62,.36,.93,.03)
def cabina(p,fino=True):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; c=cab(p); d=np.maximum(c,-(c+.035)); la=x>W-.14; de=(z>2.2)&(x<W-.10); at=z<.80; d=res(d,np.where(la&(z<2.35),np.minimum(vl(z,y),vp(z,y)),9.),.005); d=res(d,np.where(de,vf(x,y),9.),.005); d=res(d,np.where(at&(x<W-.10),va(x,y),9.),.005)
    if fino:
        g=np.where(la&(z<2.35),np.minimum(np.abs(vl(z,y)),np.abs(vp(z,y))),np.where(de,np.abs(vf(x,y)),np.where(at,np.abs(va(x,y)),9.))); d=d-.012*ss(.034,.022,g); d=np.where(la&(c>-.02),surco(d,puerta(z,y),.010,.012),d); d=np.where(c>-.02,bulto(d,np.abs(y-1.50),.020,.007),d); d=d-.010*ss(.045,.035,np.abs(y-.70))*(c>-.02)
        e=esp(p); d=u(d,caps(e,(W+.012,1.45,.88),(W+.012,1.45,1.0),.012),.004)
    return d
def carnero(a,b):
    """escudo inventado: una cabra montesa de perfil sobre un raíl, dentro de un blasón"""
    es=poli(a,b,[(-.13,.15),(.13,.15),(.13,-.02),(.07,-.13),(0,-.17),(-.07,-.13),(-.13,-.02)],.01); m=np.abs(es+.010)-.006
    cu=U(np.sqrt((a/.062)**2+((b-.0)/.030)**2)*.03-.03,caps(np.stack([a,b,0*a],-1),(.045,.01,0),(.072,.062,0),.014,.012),caps(np.stack([a,b,0*a],-1),(.072,.066,0),(.098,.052,0),.012,.007))
    for x0 in(-.045,-.028,.030,.046): cu=np.minimum(cu,caps(np.stack([a,b,0*a],-1),(x0,-.01,0),(x0+(.004 if x0>0 else -.004),-.085,0),.0085,.006))
    cu=np.minimum(cu,np.maximum(np.abs(np.sqrt((a-.040)**2+(b-.072)**2)-.036)-.0065,-(b-.060))); cu=np.minimum(cu,np.maximum(np.abs(b+.098)-.006,np.abs(a)-.085)); return m,cu,es
def cheurones(a,b,paso=.17): return ss(-.006,.006,np.abs(rep(a+b,paso*2))-paso/2)
def pinta_cab(p,n):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; c,g=chapa(p,n,VE,.36,.22,.44,5,.62,1.35); den=cab(p)<-.018; c=np.where(den[...,None],C(168,166,148)*(.8+.3*fbm(p,4,2))[...,None],c); la=x>W-.14; de=(z>2.2)&(x<W-.10); at=z<.80; k=np.where(la&(z<2.35),np.minimum(np.abs(vl(z,y)),np.abs(vp(z,y))),np.where(de,np.abs(vf(x,y)),np.where(at,np.abs(va(x,y)),9.))); c,g=mezcla(c,g,ss(.029,.024,k),C(26,27,27),.22); c,g=mezcla(c,g,la*ss(.009,.004,np.abs(puerta(z,y))),C(22,30,20),.05)
    m,cu,es=carnero(p[...,0],y-1.27); c,g=mezcla(c,g,(z>2.3)*np.maximum(ss(.003,-.003,m),ss(.003,-.002,cu)),C(226,228,220),.4); c,g=mezcla(c,g,(z>2.3)*rotulo(p[...,0],y,'1957',.095,0,.985),C(226,228,220),.4)
    rx=np.where(p[...,0]>0,-z,z); s=np.where(p[...,0]>0,-1,1); return mezcla(c,g,(x>W+.004)&(np.abs(y-1.45)<.02)&(z<1.05),C(180,180,178),.85)
def techo(p,fino=True):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; w=W+.02-.12*ss(2.62,2.95,y); f=2.50-.16*ss(2.62,2.95,y); d=y_(y_(caja2(x,z-(f+ZA-.04)/2,w,(f-ZA+.04)/2,.12),y-2.93,.07),2.60-y,.02)
    if fino:
        a=(z>2.2)&(x<.62); h=np.sqrt(rep(p[...,0],.052)**2+rep(y-2.74,.052)**2)-.017; d=np.where(a&(np.abs(y-2.765)<.075),np.maximum(d,-np.maximum(h,-(d+.02))),d); d=surco(d,np.abs(y-2.655),.008,.006)
    d=np.minimum(d,cil(p,(.55,2.90,1.9),(.55,3.02,1.9),.13,.02)); d=np.minimum(d,cil(p,(.55,3.04,1.9),(.55,3.07,1.9),.16,.01)); d=np.minimum(d,cil(p,(-.55,2.90,1.95),(-.55,2.97,1.95),.085,.01)); d=np.minimum(d,elip(p,(-.55,3.02,1.95),(.070,.10,.070))); d=np.minimum(d,caja(p,(0,2.99,1.15),(.42,.045,.36),.02)); e=esp(p); 
    for zz in(.90,1.40): d=np.minimum(d,cil(e,(.34,2.92,zz),(.34,3.10,zz),.035,.008)); d=np.minimum(d,toro(e,(.34,3.0,zz),(0,1,0),.040,.014)); d=np.minimum(d,toro(e,(.34,3.05,zz),(0,1,0),.040,.014))
    return d
def pinta_te(p,n):
    c,g=chapa(p,n,C(150,150,146),.55,.16,.34,6,-3,-2); x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; c,g=mezcla(c,g,(z>2.15)&(np.abs(x-.80)<.085)&(y<2.90),C(222,160,40),.40); a=(z>2.2)&(x<.62)&(np.abs(y-2.765)<.075)&(np.sqrt(rep(p[...,0],.052)**2+rep(y-2.74,.052)**2)<.018); c,g=mezcla(c,g,a,C(14,14,14),.05); l=lon((p-V(-.55,0,1.95))*V(1,0,1))<.074; c,g=mezcla(c,g,l&(y>2.965),C(236,150,20),.47); k=(np.abs(x-.34)<.06)&(y>2.97)&(np.minimum(np.abs(z-.9),np.abs(z-1.4))<.06); return mezcla(c,g,k,C(98,44,28),.45)
def bajos(p,fino=True):
    e=esp(p); x=e[...,0];y=p[...,1];z=p[...,2]; d=caja(p,(0,.60,-.55),(1.04,.075,3.05),.015); d=np.minimum(d,caja(e,(.40,.46,-.4),(.06,.09,2.6),.01)); d=np.minimum(d,caja(p,(0,.50,2.60),(1.02,.14,.05),.02))
    for zz in(1.35,-2.15): d=np.minimum(d,cil(p,(-.86,.33,zz),(.86,.33,zz),.05)); d=np.minimum(d,caja(e,(.90,.34,zz),(.05,.10,.12),.02)); d=np.minimum(d,cadena(e,[(.93,.40,zz-.38,.02),(.93,.47,zz,.022),(.93,.40,zz+.38,.02)],.01)); d=np.minimum(d,caja(e,(.93,.42,zz),(.03,.04,.52),.01))
    d=np.minimum(d,caja(p,(0,.33,-.4),(.62,.16,.55),.04)); d=np.minimum(d,caja(e,(.72,.36,-.9),(.22,.17,.28),.02)); d=np.minimum(d,cil(p,(.55,.36,.10),(.55,.36,.62),.12,.02)); 
    # enganche de delante y de atrás
    for s in(1,-1): zc=2.64 if s>0 else -3.62; d=np.minimum(d,caja(p,(0,.40,zc+s*.10),(.07,.06,.16),.01)); d=np.minimum(d,caja(p,(0,.38,zc+s*.27),(.15,.13,.03),.02))
    return d
def pinta_ba(p,n): c,g=lleno(p,C(48,48,46),.18); a=fbm(p,5,2); c,g=mezcla(c,g,ss(.45,.7,a)*.7,C(92,70,50),.05); return mezcla(c,g,(p[...,1]>.53)&(np.abs(p[...,0])>.98),VE*V(.6,.62,.6),.25)
def aviso(p,fino=True):
    """chapas de franjas: la de delante y las dos abatibles de los lados"""
    x=np.abs(p[...,0]); d=caja(p,(0,.76,2.665-0),(1.08,.105,.02),.008); d=np.maximum(d,-9*np.ones_like(x)); e=esp(p); d=np.minimum(d,caja(e,(1.10,.95,2.02),(.018,.46,.21),.006)); return np.minimum(d,caja(p,(0,.86,-3.62),(1.04,.13,.02),.008))
def pinta_av(p,n):
    x,y,z=p[...,0],p[...,1],p[...,2]; la=np.abs(x)>1.075; a=np.where(la,z,np.abs(x)); k=cheurones(np.where(la,a*1.,a),np.where(la,-y,y),.115); c=C(226,164,30)*(1-k[...,None])+C(24,24,24)*k[...,None]; g=np.full(len(p),.36,F); s=ss(.55,.75,fbm(p,9,3)); return mezcla(c,g,s*.45,C(110,92,70),.1)
FC,FD=(.72,1.02,2.70),(.05,0,1)
def ojos(p,fino=True): q=esp(p); a,b,k=faro(q,FC,FD,.155,.24); return np.minimum(np.minimum(a,b),k)
def pinta_oj(p,n):
    q=esp(p); a,b,k=faro(q,FC,FD,.155,.24); c,g=chapa(p,n,VE,.1,.1,.46,2,-3,-2); m=metal(p,n,(206,206,206),.94,1,.12); l=pinta_faro(q,FC,FD,.155); r=ss(.030,.026,lon(q-V(.72,1.02,2.76)-V(0,-.055,0))); l=mezcla(*l,r,C(180,24,20),.47); i=np.argmin(np.stack([a,b,k]),0); return np.choose(i[...,None],[c,m[0],l[0]]),np.choose(i,[g,m[1],l[1]])
def interior(p,fino=True):
    e=esp(p); d=caja(p,(0,1.10,2.20),(.90,.42,.20),.04); d=np.minimum(d,caja(p,(0,1.55,2.18),(.88,.05,.20),.02)); d=np.minimum(d,cil(p,(.35,1.55,2.08),(.35,1.74,2.08),.11,.02)); d=np.minimum(d,caps(p,(.35,1.76,2.08),(.48,1.77,1.98),.020)); d=np.minimum(d,cil(p,(-.45,1.58,2.10),(-.45,1.66,2.10),.05,.01)); d=np.minimum(d,cil(p,(.30,.66,1.62),(.30,1.10,1.62),.04)); d=np.minimum(d,cil(p,(.30,1.10,1.62),(.30,1.17,1.62),.19,.03)); return np.minimum(d,caja(p,(0,.68,1.5),(.98,.02,.95),.01))
# ---- plataforma con grúa
NA=C(214,108,26)
def carga(p,fino=True):
    e=esp(p); x=e[...,0];y=p[...,1];z=p[...,2]; d=caja(e,(1.0,.80,-1.62),(.035,.125,1.92),.01); d=np.minimum(d,caja(p,(0,.80,-3.52),(1.0,.125,.035),.01)); d=np.minimum(d,caja(p,(0,.685,-1.5),(1.0,.015,2.05),.005))
    for zz in np.arange(-3.3,.3,.62): d=np.minimum(d,caja(e,(1.045,.79,float(zz)),(.022,.135,.030),.006))
    # sacos, cajón de herramientas y traviesas
    d=np.minimum(d,caja(p,(-.55,.90,-1.0),(.34,.20,.50),.02)); 
    for i,(xx,yy,zz,a) in enumerate(((.45,.80,-2.9,.1),(.45,.95,-2.95,-.05),(.62,.80,-2.45,.05),(.35,.80,-2.42,0))): q=gira(p,'y',a,(xx,yy,zz)); s=caja(q,(xx,yy,zz),(.30,.085,.20),.075); d=np.minimum(d,s+(.012*(fbm(p,9,i)-.5) if fino else 0))
    for i in range(3): d=np.minimum(d,caja(p,(-.42-.0*i+.24*(i%2),.78+.16*(i//2),-2.75),(.105,.075,.62),.01))
    return d
def pinta_ca(p,n):
    c,g=chapa(p,n,VE*V(.9,.9,.9),.5,.35,.36,7,.6,1.1); x,y,z=p[...,0],p[...,1],p[...,2]; w=lleno(p,C(126,98,66),.08); w=(w[0]*(.6+.7*fbm(p*V(9,9,1.4),3,2))[...,None],w[1]); k=(y<.715)&(np.abs(x)<.97); c=np.where(k[...,None],w[0]*(.55+.45*ss(.0,.010,np.abs(rep(x,.16))))[...,None],c); g=np.where(k,.06,g)
    rx=np.where(x>0,-z,z); sg=np.where(x>0,-1,1); c,g=mezcla(c,g,(np.abs(x)>1.02)*rotulo(rx,y,'TRANVÍAS DE ARENAL · OBRAS',.095,sg*-2.05,.80),C(226,228,220),.4)
    s=(x>0)&(x<.95)&(z<-2.15)&(z>-3.25)&(y>.71); t=tela(p,n,C(186,172,140),4); c=np.where(s[...,None],t[0],c); g=np.where(s,t[1],g); q=(x<0.0)&(x>-.6)&(z<-2.05)&(z>-3.45)&(y>.705); c=np.where(q[...,None],w[0]*V(.62,.5,.42),c); g=np.where(q,.12,g); b=(np.abs(x+.55)<.36)&(np.abs(z+1.0)<.52)&(y>.71); f=chapa(p,n,C(206,150,40),.4,.35,.35,2,.6,.9); c=np.where(b[...,None],f[0],c); g=np.where(b,f[1],g); return mezcla(c,g,b&((np.abs(y-1.03)<.008)),C(30,26,20),.1)
def grua(p,fino=True):
    b=(.42,0,-.72); d=cil(p,(b[0],.68,b[2]),(b[0],1.02,b[2]),.26,.02); d=np.minimum(d,caja(p,(b[0],1.55,b[2]),(.12,.62,.13),.03)); q=gira(p,'x',.95,(b[0],2.12,b[2])); d=np.minimum(d,caja(q,(b[0],2.12+.0,b[2]-.62),(.085,.095,.78),.02)); d=np.minimum(d,caja(p,(b[0],2.12,b[2]),(.16,.13,.15),.03))
    k=(b[0],2.12+.62*math.sin(.95)*1.0+.62*math.sin(.95)*1.2,b[2]-1.36*math.cos(.95)); A=(b[0],2.12+1.36*math.sin(.95),b[2]-1.36*math.cos(.95)); B=(b[0],1.62,b[2]-1.95); e=V(*B)-V(*A); L=float(np.linalg.norm(e)); m=marco(p,tuple((V(*A)+V(*B))/2),tuple(e),(1,0,0)); d=np.minimum(d,caja(m,(0,0,0),(L/2,.070,.080),.015)); d=np.minimum(d,cil(p,(b[0]-.13,A[1],A[2]),(b[0]+.13,A[1],A[2]),.055))
    d=np.minimum(d,cil(p,(b[0],1.25,b[2]-.16),(b[0],2.35,b[2]-.62),.050,.01)); d=np.minimum(d,cil(p,(b[0],2.35,b[2]-.62),(b[0],2.75,b[2]-.80),.028,.005)); d=np.minimum(d,cil(p,(b[0],2.45,b[2]-.70),(b[0],2.35,b[2]-1.62),.040,.01)); d=np.minimum(d,caja(p,(b[0]+.0,1.20,b[2]+.22),(.20,.14,.09),.02))
    for i in range(5): d=np.minimum(d,caps(p,(b[0]-.14+.07*i,1.32,b[2]+.24),(b[0]-.14+.07*i,1.46,b[2]+.28),.010))
    e=esp(p); d=np.minimum(d,caja(e,(.92,.80,-.72),(.12,.07,.09),.01)); d=np.minimum(d,cil(e,(.98,.22,-.72),(.98,.80,-.72),.045,.01)); d=np.minimum(d,cil(e,(.98,.19,-.72),(.98,.23,-.72),.11,.01)); return d
def pinta_gr(p,n):
    c,g=chapa(p,n,NA,.45,.35,.42,3,.6,1.3); m=metal(p,n,(196,196,194),.93,3,.15); d=np.minimum(cil(p,(.42,2.35,-1.34),(.42,2.75,-1.52),.034,.005),9.); k=d<.0; c=np.where(k[...,None],m[0],c); g=np.where(k,m[1],g); x=p[...,0]; c,g=mezcla(c,g,(np.abs(x-.42)<.21)&(p[...,1]>1.30)&(p[...,1]<1.50)&(p[...,2]>-.52),C(26,26,26),.4); return mezcla(c,g,(np.abs(np.abs(x)-.98)<.06)&(p[...,1]<.70),C(170,168,160),.8)
RV=.33
def rueda(p,fino=True):
    x=p[...,0]; r=np.sqrt(p[...,1]**2+p[...,2]**2); a=np.arctan2(p[...,2],p[...,1]); d=np.maximum(np.abs(x)-.062,np.maximum(r-RV,(RV-.05)-r)); d=u(d,np.maximum(np.abs(x+.055)-.014,np.maximum(r-RV-.034,(RV-.05)-r)),.005); pl=np.maximum(np.abs(x-.004-.025*np.cos(r/RV*2.6))-.012,r-RV+.03); pl=res(pl,np.sqrt((ang(a,6)*r)**2+(r-.19)**2)-.036,.012); d=np.minimum(d,pl); return u(d,cil(p,(-.05,0,0),(.085,0,0),.075,.012),.015)
def pinta_ru(p,n): r=np.sqrt(p[...,1]**2+p[...,2]**2); c,g=lleno(p,C(52,46,42),.16); a=fbm(p,10,3); c,g=mezcla(c,g,ss(.45,.7,a)*.7,C(108,72,46),.06); return mezcla(c,g,(r>RV-.012)*(np.abs(p[...,0])<.062),C(176,172,166),.86)
if __name__=='__main__':
    E=1.06; v=Vehiculo('tranvia_obras',E,1280); f0=lambda f:(lambda p:f(p,False))
    v.pon('caja',f0(cabina),(-1.12,.55,.54),(1.12,2.68,2.70),.0175,5600,pinta_cab,cabina,1.0,dentro=lambda p:cab(p)<-.02,ao=.14)
    v.pon('caja',f0(techo),(-1.14,2.56,.50),(1.14,3.16,2.60),.0165,3200,pinta_te,techo,.75,ao=.08)
    v.pon('caja',f0(bajos),(-1.10,.15,-3.96),(1.10,.72,2.98),.020,3000,pinta_ba,None,.42)
    v.pon('caja',f0(aviso),(-1.16,.44,-3.68),(1.16,1.46,2.72),.0145,700,pinta_av,None,.85)
    v.pon('caja',f0(ojos),(-.95,.80,2.40),(.95,1.24,2.80),.011,1400,pinta_oj,None,1.1,ao=.04)
    v.pon('caja',f0(interior),(-.95,.64,.54),(.95,1.84,2.44),.020,900,pinta_in,None,.35) if False else v.pon('caja',f0(interior),(-.99,.64,.54),(.99,1.84,2.44),.020,900,lambda p,n:chapa(p,n,C(120,124,112),.4,.1,.3,3,.6,1.),None,.35)
    v.pon('caja',f0(carga),(-1.10,.64,-3.60),(1.10,1.20,.62),.018,3200,pinta_ca,carga,.60,ao=.10)
    v.pon('caja',f0(grua),(-1.10,.16,-2.78),(1.10,3.34,-.36),.017,3000,pinta_gr,None,.72,ao=.08)
    v.pon('rueda',f0(rueda),(-.09,-.38,-.38),(.10,.38,.38),.013,1300,pinta_ru,rueda,.8,ao=.05)
    # pantógrafo (parte aparte: sube y baja). origen en su base, sobre el techo; brazos de tubo
    G=(.30,.31,.33); q=lambda P,r,c=G,g=.45,l=6:v.tubo('panto',P,r,c,g,l)
    for l in(1,-1): q([(l*.34,.0,-.25),(l*.34,.02,.25)],.030); q([(l*.32,.03,-.22),(l*.24,.62,.62)],.022); q([(l*.24,.62,.62),(l*.10,1.18,-.10)],.017)
    q([(-.34,.03,-.22),(.34,.03,-.22)],.026); q([(-.26,.62,.62),(.26,.62,.62)],.020); q([(-.30,.10,-.12),(.24,.60,.60)],.008); q([(.30,.10,-.12),(-.24,.60,.60)],.008); q([(0,.05,.10),(0,.60,.56)],.012); q([(-.12,1.18,-.10),(.12,1.18,-.10)],.016)
    for zz in(-.20,.0): q(curva([(-.88,1.10,zz),(-.72,1.21,zz),(-.55,1.235,zz),(0,1.24,zz),(.55,1.235,zz),(.72,1.21,zz),(.88,1.10,zz)],4),.016,(.42,.40,.38),.7,6)
    for l in(1,-1): q([(l*.50,1.235,-.20),(l*.50,1.235,0)],.012); q([(l*.10,1.18,-.10),(l*.30,1.23,-.10)],.012)
    v.aro('panto',(0,.12,.12),(0,1,0),.045,.012,(.6,.2,.12),.5,10,5)
    T=lambda pts,r,c=(.08,.08,.08),g=.3,l=6:v.tubo('caja',pts,r,c,g,l)
    T([(.12,2.50,2.47),(.42,1.86,2.56)],.010); T([(.40,1.62,2.60),(.44,2.10,2.52)],.012); T([(-1.0,.42,2.72),(1.0,.42,2.72)],.030,(.10,.10,.10),.3,7)
    for l in(1,-1):
        T([(l*1.02,2.30,2.28),(l*1.24,2.32,2.42),(l*1.24,2.10,2.42)],.013); v.pon('caja',lambda p,l=l:caja(p,(l*1.26,2.08,2.43),(.11,.20,.02),.018),(l*1.26-.15,1.84,2.38),(l*1.26+.15,2.32,2.48),.014,140,lambda p,n:mezcla(*lleno(p,C(30,30,30),.3),p[...,2]<2.418,C(190,198,202),.95),None,.6,ao=.02)
        T([(l*1.09,1.0,.70),(l*1.13,1.0,.70),(l*1.13,2.1,.70),(l*1.09,2.1,.70)],.016,(.75,.75,.74),.85); T([(l*.98,.93,-3.5),(l*.98,.93,.25)],.018,(.35,.42,.30),.3); T(curva([(l*.35,.40,2.66),(l*.42,.30,2.80),(l*.50,.44,2.68)],4),.018)
    T([(.42,1.60,-2.67),(.42,1.18,-2.67)],.008,(.3,.3,.3),.7,4); T(curva([(.42,1.18,-2.67),(.47,1.10,-2.67),(.42,1.02,-2.67),(.36,1.08,-2.67)],4),.018,(.75,.72,.66),.8,6)
    fr=lambda p:cab(p)
    cristal(v,'cristal',fr,'z',(-.92,.92),(1.56,2.50),vf,10,desde=3.2)
    for s in(1,-1): cristal(v,'cristal',fr,'x',(1.57,2.30),(1.57,2.47),vl,5,desde=1.6,sentido=s); cristal(v,'cristal',fr,'x',(.90,1.44),(1.55,2.45),vp,4,desde=1.6,sentido=s)
    for s in(1,-1): cristal(v,'cristal',fr,'z',(s*.50-.38,s*.50+.38),(1.61,2.43),va,4,desde=-.2*0+.0,sentido=-1) if False else None
    J=dict(pel=(.30,1.26,1.60),pec=(.30,1.62,1.62),cue=(.30,1.83,1.66),mira=(0,-.02,1),ho=[(.49,1.76,1.64),(.11,1.76,1.64)],co=[(.55,1.50,1.72),(.03,1.50,1.76)],mu=[(.50,1.72,1.94),(-.12,1.62,2.0)],ca=[(.39,1.24,1.66),(.21,1.24,1.66)],ro=[(.42,1.22,1.92),(.18,1.22,1.92)],to=[(.42,.85,1.90),(.18,.85,1.90)],pie=[(0,-.05,1),(0,-.05,1)],man=[((-.1,.1,1),(0,-1,0),.9,.05),((-.4,-.1,1),(0,-1,0),.5,.08)])
    def gorraplato(q,f=True): d=elip(q,(0,.095,.006),(.118,.030,.128)); d=u(d,np.maximum(np.sqrt((q[...,0]/.90)**2+((q[...,2]+.010)/1.12)**2)-.092,np.abs(q[...,1]-.068)-.022),.01); vi=np.maximum(ext(np.sqrt((q[...,0]/1.15)**2+(q[...,2]-.070)**2)-.066,q[...,1]-.050+.45*np.maximum(q[...,2]-.10,0),.004,.002),.072-q[...,2]); return np.minimum(d,vi)
    obrero(v,'obrero','cabeza',J,(.30,1.995,1.70),chal=C(214,220,40),pan=C(52,60,72),caras=3800,peso=.5,cara=Cara(.75,(192,146,120),(120,112,104),barba=.3),sombrero=gorraplato,pinta_som=lambda q,n:mezcla(*lleno(q,C(38,52,60),.12),(q[...,1]<.052)|(np.abs(q[...,1]-.060)<.006),C(18,18,20),.44))
    o=lambda c:(lambda q:q+np.array(c)*E); v.guarda(lejos=2400,poses={'rueda':[lambda q,c=c:q*np.array([c[0],1,c[0]])+np.array([c[0]*.78,RV,c[1]])*E for c in((1,1.35),(-1,1.35),(1,-2.15),(-1,-2.15))],'cabeza':o((.30,1.995,1.70)),'panto':o((0,3.03,1.15))})
