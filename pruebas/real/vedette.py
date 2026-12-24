"""Vedette de Las Vegas (diseño propio): cuerpo de lentejuelas verde esmeralda con dibujo art déco en oro, guantes largos, flecos de cristal, tiara de sol y plumas.
Va por piezas para bailar: cada una con su cero en la articulación y colgando hacia −y. Metros reales; el juego la agranda."""
from persona import *
PI_=(206,150,118); SK=C(*PI_); ORO=C(236,186,84); ESM=C(6,104,66)
def ojo_h(x,y,S):
    """rendija del ojo, almendrada y con el rabillo hacia arriba: <0 dentro"""
    ex=(x-.0312)/(.0150*S); ey=y-.0008-.17*(x-.0312); ab=np.sqrt(np.clip(1-ex*ex,0,1)); arr=.0056*S*ab*(1.-.10*ex); aba=-.0036*S*ab*(1.+.15*ex); return np.where(np.abs(ex)<1,np.maximum(ey-arr,aba-ey),.004)
class CaraV(Cara):
    """cara inventada: ovalada, pómulos altos, nariz fina y sonrisa cerrada"""
    S=1.30
    def boca(s,p): x=np.abs(p[...,0]); yb=p[...,1]-.0052*(x/.023)**2; return x,yb,p[...,2]+(x/.030)**2*.0085
    def carne(s,q,fino=True):
        p=q; e=esp(p); x,y,z=e[...,0],e[...,1],e[...,2]
        d=elip(p,(0,.034,-.014),(.0745,.094,.096)); d=u(d,elip(p,(0,.030,.040),(.0560,.052,.0460)),.03); d=u(d,elip(p,(0,-.030,.030),(.0545,.068,.0590)),.035)
        d=u(d,cadena(e,[(.053,-.034,-.002,.0135),(.0405,-.066,.020,.0130),(.0110,-.0965,.057,.0120)],.03),.036); d=u(d,elip(p,(0,-.0985,.0650),(.0140,.0130,.0130)),.022); d=u(d,elip(e,(.0330,-.0480,.0440),(.0205,.0270,.0235)),.03)
        d=u(d,elip(e,(.0400,-.0230,.0530),(.0200,.0170,.0200)),.03); d=u(d,elip(e,(.0270,.0225,.0735),(.0230,.0070,.0070)),.016)
        d=res(d,elip(e,(.0312,.0025,.0980),(.0205,.0110,.0160)),.016)
        n=u(caps(p,(0,.012,.0815),(0,-.0185,.0965),.0044,.0060),bola(p,(0,-.0245,.0985),.0079),.008); n=u(n,elip(e,(.0088,-.0272,.0895),(.0056,.0050,.0070)),.005); d=u(d,n,.011)
        d=u(d,elip(p,(0,-.056,.0650),(.0270,.0215,.0215)),.020); xb,yb,zb=s.boca(p); b=np.stack([xb,yb,zb],-1)
        lu=u(elip(b,(.0056,-.0524,.0860),(.0100,.0036,.0068)),caps(b,(.0090,-.0538,.0855),(.0228,-.0560,.0845),.0030,.0010),.004); lb=u(elip(b,(.0040,-.0603,.0850),(.0118,.0046,.0074)),caps(b,(.0100,-.0596,.0845),(.0220,-.0567,.0840),.0033,.0009),.005); d=u(d,u(lu,lb,.0006),.0028)
        d=res(d,elip(p,(0,-.0415,.0945),(.0024,.0055,.0022)),.006)
        o=gira(e,'y',-.32,(.074,-.002,-.010)); d=u(d,elip(o,(.0765,-.004,-.012),(.0075,.026,.0160)),.006)
        d=u(d,cadena(p,[(0,-.060,-.018,.041),(0,-.125,-.022,.0405),(0,-.20,-.026,.0420)],.03),.024); d=u(d,caps(e,(.040,-.050,-.016),(.012,-.20,.012),.0075),.014)
        oj=bola(e,(.0312,.0008,.0700),.0130*s.S); hue=ojo_h(x,y,s.S); pa=bola(e,(.0312,.0008,.0697),.0145*s.S); pa=res(pa,np.maximum(hue,.076-z),.0010); d=u(d,pa,.005); d=np.where((bola(e,(.0312,.0008,.0700),.0138*s.S)<0)&(hue<.0006)&(z>.074),np.maximum(d,-hue),d)
        if fino:
            ex=(x-.0312)/(.0150*s.S); cr=y-.0008-.17*(x-.0312)-.0056*s.S*np.sqrt(np.clip(1-(ex*.88)**2,0,1))-.0034; d=np.where((z>.05)&(np.abs(ex)<1.08),d+.0009*ss(.0022,.0003,np.abs(cr)),d)
            d=np.where(z>.05,d+.0018*ss(.0016,.0002,np.abs(yb+.0563))*(xb<.0222),d); d=res(d,elip(e,(.0052,-.0320,.0925),(.0022,.0018,.0036)),.0022); d=d+(fbm(p,140,3,2)-.5)*.00016
        return d,oj
    def pinta(s,q,n):
        p=q; e=esp(p); x,y,z=e[...,0],e[...,1],e[...,2]; de=z>.03; c,g=lleno(p,s.piel,.22); c=c*(.94+.12*fbm(p,18,1))[...,None]
        c,g=mezcla(c,g,np.exp(-((x-.047)**2/.00032+(y+.020-.35*(x-.047))**2/.00016))*de*.42,s.piel*V(1.04,.60,.58)); c,g=mezcla(c,g,np.exp(-(x**2+(y+.024)**2)/.00010)*(z>.08)*.16,s.piel*V(1.,.70,.64)); c,g=mezcla(c,g,np.exp(-(x**2/.00003+(y-.002)**2/.0007))*(z>.07)*.25,s.piel*1.12,.34)
        c,g=mezcla(c,g,np.exp(-((x-.052)**2/.0002+(y+.058)**2/.0005))*de*.20,s.piel*V(1.,.98,.96))
        xb,yb,zb=s.boca(p); a=V(1,1,0); b=np.stack([xb,yb,0*xb],-1); la=np.minimum(np.minimum(elip(b*1.,(.0056,-.0524,0),(.0102,.0037,1)),caps(b,(.0090,-.0538,0),(.0230,-.0560,0),.0031,.0008)),np.minimum(elip(b,(.0040,-.0603,0),(.0122,.0047,1)),caps(b,(.0100,-.0596,0),(.0222,-.0567,0),.0034,.0007))); la=np.where(z>.055,la,9.); k=ss(.0007,-.0005,la); c,g=mezcla(c,g,k*.95,s.labios*(.86+.2*ruido(p*V(1,.12,1),900,3))[...,None],.42); c,g=mezcla(c,g,ss(.0011,.0002,np.abs(yb+.0563))*(xb<.0220)*(z>.055)*.9,C(70,14,20),.2); c,g=mezcla(c,g,np.exp(-((xb/.008)**2+((yb+.0605)/.0016)**2))*(z>.055)*.35,C(255,190,190),.46)
        S=s.S; h=ojo_h(x,y,S); t=(x-.0312)/(.0150*S); y0=y-.0008-.17*(x-.0312); so=ss(.0165,.0055,y0-.002*t)*ss(.0005,.003,y0)*ss(-1.15,-.5,t)*ss(1.75,.7,t)*(z>.03); c,g=mezcla(c,g,so*.62,C(18,112,82),.42); c,g=mezcla(c,g,np.exp(-((t-.1)**2/.5+(y0-.0125)**2/.0000060))*(z>.04)*.35,C(240,214,150),.45); c,g=mezcla(c,g,ss(.004,.0008,np.abs(y0-.0100-.0008*t))*ss(-.9,.2,t)*ss(1.5,.8,t)*(z>.04)*.35,C(60,30,28))
        w=np.clip((x-.0135)/.0385,0,1); yc=.0218+.0092*np.sin(w**1.15*2.45)-.0040*w; an=.0024*(1-w)**.55+.0005; ce=ss(an+.0009,an-.0009,np.abs(y-yc))*ss(.0110,.0190,x)*ss(.0535,.0500,x)*de; c,g=mezcla(c,g,ce*(.50+.40*ruido(p*V(2,1,1),520,6)),C(92,42,24),.10)
        m=(h<.0005)&(bola(e,(.0312,.0008,.0700),.0138*S)<.0009)&(z>.070); r=np.sqrt((x-.0308)**2+(y-.0014)**2)/S; k=ss(.0064,.0059,r); an_=np.arctan2(y-.0014,x-.0308); ir=s.iris*(.70+.75*ss(.0056,.0024,r)*(.7+.5*np.abs(np.sin(an_*9+ruido(p,300,2)*3))))[...,None]; ir=ir*(1-.75*ss(.0050,.0062,r))[...,None]; o=C(234,230,224)*(1-k[...,None])+ir*k[...,None]; o=np.where((r<.0025)[...,None],C(6,6,6),o); br=np.sqrt((x-.0308+np.where(p[...,0]>0,-.0024,.0024))**2+(y-.0040)**2); o=o+(ss(.0017,.0010,br))[...,None]; o=np.minimum(o,1.); o=o*(1-.55*ss(.0010,.0052,y0+.0002))[...,None]; c=np.where(m[...,None],o,c); g=np.where(m,.48,g)
        ra=np.abs(h)<.0011*(1.+.9*ss(-.4,1.,t)); c=np.where((ra&(z>.066)&(y0>-.0008)&(np.abs(t)<1.0))[...,None],C(18,12,12),c); ali=(np.abs(y0-.0004-.0022*(t-.95))<.0011*(1.35-t).clip(0,1)*2.4)&(t>.93)&(t<1.32)&(z>.04); c=np.where(ali[...,None],C(18,12,12),c); c,g=mezcla(c,g,(np.abs(h)<.0007)*(y0<-.0008)*(z>.066)*.45,C(110,60,50)); return c.astype(F),g.astype(F)
car=CaraV(.44,PI_,(116,44,20),mujer=1,labios=(178,22,38),iris=(46,128,96))
def lente(p,f=135.,amp=.0011):
    """lentejuelas: plaquitas inclinadas cada una a su aire. devuelve (relieve, destello 0..1)"""
    q=p*F(f); i=np.floor(q); w=q-i-.5; h=ruido(i*3.17+.5,1.,3); h2=ruido(i*5.31+.5,1.,8); h3=ruido(i*2.11+.5,1.,5); return F(amp)*((h-.5)*w[...,0]+(h2-.5)*w[...,1]+(h3-.5)*w[...,2])*2.2, h
# ---- cuerpo entero, de una pieza, en reposo: brazos en cruz, piernas rectas. Lo doblan los huesos (scripts/Vedette.gd)
YT,YC=1.09,.985; HO=V(.158,1.475,-.014); AB=math.radians(8); DIR=V(math.cos(AB),-math.sin(AB),0); BR=np.stack([V(math.sin(AB),math.cos(AB),0),-DIR,V(0,0,1)]); CA=V(.082,.965,0)
LB,LA=.268,.245
LM,LP=.445,.430
def carne_t(p):
    e=esp(p); d=elip(p,(0,.250,-.006),(.124,.165,.086)); d=u(d,elip(p,(0,.075,.000),(.102,.115,.076)),.07); d=u(d,elip(p,(0,-.035,-.002),(.126,.085,.090)),.06)
    d=u(d,caps(e,(.0,.392,-.016),(.135,.388,-.016),.040),.05); d=u(d,cadena(e,[(.030,.462,-.026,.026),(.075,.420,-.026,.030),(.135,.398,-.018,.034)],.02),.035); d=u(d,elip(e,(.088,.345,.030),(.050,.034,.030)),.04)          # trapecio y pectoral
    d=u(d,cadena(p,[(0,.385,-.022,.050),(0,.450,-.016,.0410),(0,.56,-.004,.0400)],.03),.035); d=u(d,elip(e,(.066,.315,-.066),(.040,.066,.022)),.035)          # cuello y paletillas
    d=u(d,elip(e,(.064,.262,.058),(.057,.062,.054)),.030); d=u(d,elip(e,(.066,.250,.070),(.046,.044,.042)),.022); return d
def clav(p,d):
    e=esp(p); d=u(d,cadena(e,[(.016,.400,.030,.0065),(.070,.416,.026,.0058),(.135,.420,-.004,.0070)],.01),.018); d=res(d,elip(p,(0,.414,.050),(.012,.012,.010)),.020); d=u(d,caps(e,(.010,.408,.026),(.040,.560,-.014),.0065),.012)
    x=np.abs(p[...,0]); return d+np.where(p[...,2]<-.02,.0045*np.exp(-(x/.011)**2)*ss(-.02,.06,p[...,1])*ss(.42,.34,p[...,1]),0.)+np.where((p[...,2]>.03)&(p[...,1]<.17),.0016*np.exp(-(x/.008)**2)*ss(-.03,.03,p[...,1])+.0012*np.exp(-((x-.055)/.012)**2),0.)
def brazo_c(q):
    d=cadena(q,[(0,.0,0,.0430),(0,-.10,0,.0385),(0,-.20,0,.0335),(0,-LB,0,.0305)],.02); d=u(d,elip(q,(.012,-.040,.000),(.040,.072,.0475)),.022); d=u(d,elip(q,(-.002,-.150,.013),(.0290,.080,.0275)),.02); d=u(d,elip(q,(.002,-.140,-.014),(.0290,.090,.0270)),.02)
    f=cadena(q,[(0,-LB,0,.0305),(0,-LB-.055,0,.0320),(0,-LB-.145,0,.0265),(0,-LB-.215,0,.0205),(0,-LB-LA-.02,0,.0200)],.02); f=u(f,elip(q,(.005,-LB-.065,.003),(.0310,.080,.0345)),.018); return u(d,f,.014)
def pierna_c(q):
    """muslo, rodilla, gemelos y tobillo; cero en la cadera, el exterior es +x"""
    r=q+V(0,LM,0); d=cadena(q,[(.004,-.02,-.002,.0790),(.002,-.14,.004,.0715),(-.002,-.29,.006,.0550),(-.002,-.40,.004,.0435),(0,-LM,.002,.0415)],.03)
    d=u(d,elip(q,(.010,-.190,.026),(.0530,.180,.0490)),.03); d=u(d,elip(q,(.026,-.170,-.004),(.0500,.190,.0560)),.03); d=u(d,elip(q,(-.026,-.090,-.004),(.0480,.120,.0580)),.03); d=u(d,elip(q,(.000,-.215,-.026),(.0480,.170,.0440)),.03); d=u(d,elip(q,(-.018,-.365,.014),(.0230,.060,.0240)),.035); d=u(d,elip(q,(.017,-.345,.016),(.0220,.070,.0230)),.035)
    s=cadena(r,[(0,0,.002,.0425),(.001,-.05,.002,.0400),(.001,-.15,-.004,.0375),(0,-.27,-.005,.0275),(0,-.36,-.005,.0218),(0,-LP+.004,-.005,.0222)],.02); s=u(s,elip(r,(-.0140,-.128,-.0225),(.0320,.095,.0355)),.025); s=u(s,elip(r,(.0150,-.112,-.0205),(.0295,.085,.0335)),.025); s=u(s,elip(r,(0,-.200,-.0130),(.0290,.090,.0290)),.02); s=u(s,caps(r,(0,-.30,-.0220),(0,-LP+.010,-.0300),.0095,.0085),.014); s=u(s,caps(r,(-.002,-.05,.0300),(-.002,-.34,.0080),.0110,.0100),.018); s=u(s,elip(np.stack([np.abs(r[...,0]),r[...,1],r[...,2]],-1),(.0200,-LP+.010,-.004),(.0085,.013,.0110)),.012)
    d=u(d,s,.016); d=u(d,elip(r,(0,.004,.0340),(.0230,.0290,.0130)),.022); d=res(d,elip(r,(0,-.002,-.0560),(.0190,.034,.0140)),.02); return d
def cad(p):
    e=esp(p); d=elip(p,(0,.012,-.004),(.142,.100,.094)); d=u(d,elip(p,(0,.095,.000),(.110,.08,.080)),.05); d=u(d,elip(e,(.066,-.018,-.052),(.074,.080,.064)),.03); d=u(d,elip(p,(0,.020,.030),(.090,.075,.058)),.04); return d
def pieb(q):
    r=q+V(0,LM,0); return cadena(r,[(0,-LP+.004,-.004,.0250),(0,-LP-.030,-.012,.026),(0,-LP-.045,.030,.027),(0,-LP-.088,.092,.027),(0,-LP-.100,.135,.022)],.02)
def Bq(p): return (esp(p)-HO)@BR.T
def Pq(p): return esp(p)-CA
def cuerpo_0(p,det=False):
    t=p-V(0,YT,0); d=carne_t(t); d=clav(t,d) if det else d; d=u(d,cad(p-V(0,YC,0)),.05); q=Pq(p); l=pierna_c(q); l=u(l,pieb(q),.022); l=np.maximum(l,-np.abs(p[...,0])+.0015*ss(.90,.80,p[...,1])); d=u(d,l,.040); b=brazo_c(Bq(p)); return u(d,b,.030)
def escote(p): x=np.abs(p[...,0]); return np.where(p[...,2]>-.02,.302+.020*np.sin(np.clip(x/.125,0,1)*np.pi)-.050*np.exp(-(x/.020)**2),.245+.0*x)
def rayos(a,b,cx,cy,n,r0,r1): """sol art déco: rayos rectos desde un punto"""; r=np.sqrt((a-cx)**2+(b-cy)**2); t=np.arctan2(a-cx,b-cy); return (np.abs(ang(t,n)*n/math.tau)<.23)&(r>r0)&(r<r1)
def corte(p): x=np.abs(p[...,0]); return np.where(p[...,2]>0,-.086+.150*ss(.020,.135,x),-.092+.120*ss(.03,.14,x))          # por encima, traje; por debajo, medias
def faldin(p,f=True):
    """cinturón de oro y flecos de cristal alrededor de la cadera, abiertos por delante"""
    a=np.arctan2(p[...,0],p[...,2]); y=p[...,1]; r=np.sqrt((p[...,0]/.158)**2+((p[...,2]+.008)/.110)**2); k=1.+.22*np.clip(.030-y,0,.2)/.2; dr=(r-k)*.118; lar=.030-(.075+.085*ss(.35,1.5,np.abs(a))+.020*np.abs(np.sin(a*9))); d=np.maximum(np.maximum(np.abs(dr)-.0045,y-.030),lar-y); 
    if f: h=np.abs(ang(a,120))*120/math.pi; d=d+.0034*h**2*(y<.02)-.0012*np.cos(y*900)
    d=np.where(np.abs(a)<.26,9.,d) if False else np.maximum(d,(.24-np.abs(a))*.12); ci=np.maximum(np.abs((np.sqrt((p[...,0]/.150)**2+((p[...,2]+.008)/.101)**2)-1.)*.115)-.007,np.abs(y-.034-.030*np.cos(a)*-1.)-.013); return np.minimum(d,ci)
def pinta_fal(p,n):
    a=np.arctan2(p[...,0],p[...,2]); y=p[...,1]; c,g=lleno(p,ORO,.90); b=np.sin(y*900)>0; m=(np.floor(a*120/math.tau)%5)==0; c=np.where((y<.012)[...,None],np.where(m[...,None],C(70,214,150),C(246,220,160)*(.7+.35*b)[...,None]),c); j=(np.abs(ang(a,16))<.07)&(np.abs(y-.034+.030*np.cos(a)*-1.)<.008) if False else (np.abs(ang(a,16))<.07)&(np.abs(y-.034+.030*np.cos(a))<.007)&(y>.0); return mezcla(c,g,j,C(20,150,96),.95)
def region(p):
    """traje: <0 dentro"""
    t=p-V(0,YT,0); c=p-V(0,YC,0); return np.maximum(t[...,1]-escote(t),corte(c)-c[...,1])
def tirante(p,b):
    t=p-V(0,YT,0); y=t[...,1]; ti=np.maximum(np.maximum(b-.0055,np.abs(np.abs(t[...,0])-it(y,[.28,.36,.42,.47],[.070,.062,.046,.036]))-.0070),np.maximum(.285-y,y-.475)); return np.where(t[...,2]>-.03,ti,9.)
def gargantilla(p,b): t=p-V(0,YT,0); return np.maximum(b-.0065,np.abs(t[...,1]-.468)-.016)
def guante(q,b): return np.maximum(b-.0026,q[...,1]+.150)
def cuerpo(p,f=True):
    b=cuerpo_0(p,f); y=p[...,1]; q=Bq(p); r=region(p); ab=lon(q*V(1,0,1))<.20; mu_=np.where(ab,-(q[...,1]+LB+LA-.030),-9.); d=np.maximum(np.maximum(b,y-YT-.476),mu_); t=np.maximum(b-.0034,r); g=np.maximum(guante(q,b),mu_)
    if f: t=t-lente(p)[0]-.0022*ss(.006,.002,np.abs(r)); g=g-.0032*ss(.007,.002,np.abs(q[...,1]+.153))-.0009*(fbm(p*V(2.2,1,1),40,3,2)-.5)-.0010*np.sin(q[...,1]*170+ruido(p,14,2)*5)*np.exp(-((q[...,1]+LB)/.035)**2)
    d=np.minimum(np.minimum(d,t),np.minimum(tirante(p,b),gargantilla(p,b))); d=np.minimum(d,np.where((q[...,1]<-.12)&ab,g,9.)); return d
def mano_c(p,f=True):
    """mano con su guante, de la pulsera para allá"""
    q=Bq(p); a=q+V(0,LB,0); d=u(cadena(a,[(0,-LA+.06,0,.0235),(0,-LA-.02,0,.0222)],.01),abierta(a,(0,-LA,0),(0,-1,.05),(0,-.05,1.),.92,1,.32,.16),.012)
    if f: d=d-.0010*np.sin(a[...,1]*190+ruido(p,14,2)*5)*np.exp(-((a[...,1]+LA-.0)/.03)**2)
    d=np.maximum(d,a[...,1]+LA-.034); return np.minimum(d,np.maximum(lon(a*V(1,0,1))-.0285,np.abs(a[...,1]+LA-.035)-.012))
def medias(p,n,br=.34): c,g=lleno(p,SK*V(.93,.88,.86),br); v=np.abs(n[...,2]); return c*(.90+.16*v)[...,None],g
def raso(p,n,col=C(8,112,72)): c,g=lleno(p,col,.44); return c*(.78+.4*fbm(p,8,2))[...,None],g
def pinta_cuerpo(p,n):
    b=cuerpo_0(p,True); t=p-V(0,YT,0); k=p-V(0,YC,0); y=t[...,1]; x=np.abs(p[...,0]); q=Bq(p); r=region(p); c,g=lleno(p,SK,.25); c=c*(.94+.12*fbm(p,12,2))[...,None]
    ab=lon(q*V(1,0,1))<.20; pi=(k[...,1]<.09)&~ab&(r>0); m=medias(p,n,.29); c=np.where(pi[...,None],m[0],c); g=np.where(pi,m[1],g)
    en=(r<.0006)&~(ab&(q[...,1]<-.10)); h=lente(p)[1]; e=np.broadcast_to(ESM,p.shape)*(.62+.95*h**1.6)[...,None]+V(.30,.42,.34)*(ss(.80,.97,h)[...,None]); fr=p[...,2]>-.02
    o=fr&rayos(p[...,0],y,0,.100,30,.030,.118+.018*np.cos(np.arctan2(p[...,0],y-.100)*2))&(y>.100); o|=fr&(np.abs(np.sqrt(x**2+(y-.100)**2)-.024)<.006); o|=fr&(np.abs(x-.020-.30*np.clip(.10-y,0,1)**1.2)<.0035)&(y<.10); o|=fr&(np.abs(x-.036-.42*np.clip(.10-y,0,1)**1.2)<.0035)&(y<.09); o|=np.abs(r+.0055)<.0055; o|=(np.abs(x-.108-.02*np.sin(y*9))<.004)&(y<.27)&(y>-.02)
    ti=tirante(p,b)<.0020; en=en|ti; o=o&~ti; c=np.where(en[...,None],np.where(o[...,None],ORO*(.62+.62*h)[...,None],e),c); g=np.where(en,.66+.32*h,g)
    ga=(gargantilla(p,b)<.0012)&(b>.003); pd=np.sin(np.arctan2(p[...,0],p[...,2]+.012)*22)>.1; c=np.where(ga[...,None],np.where((pd&(np.abs(y-.468)<.009))[...,None],C(30,170,110),ORO*.9),c); g=np.where(ga,.88,g)
    gu=(q[...,1]<-.149)&ab; r_=raso(p,n); c=np.where(gu[...,None],r_[0],c); g=np.where(gu,r_[1],g); c,g=mezcla(c,g,(np.abs(q[...,1]+.155)<.006)&ab,ORO,.9); return c,g
def pinta_mano(p,n): a=Bq(p)+V(0,LB,0); c,g=raso(p,n); y=a[...,1]+LA-.035; k=(np.abs(y)<.0125)&(lon(a*V(1,0,1))>.0262); t=np.arctan2(a[...,0],a[...,2]); c=np.where(k[...,None],np.where((np.sin(t*14)*np.cos(y*260)>.2)[...,None],C(250,250,244),ORO),c); return c,np.where(k,.95,g)
# ---- zapato de tacón: cero en la rodilla
def pierna(p,f=True): return u(pierna_c(p-V(0,LM,0)),pieb(p-V(0,LM,0)),.022)
def zap(p,f=True):
    x,y,z=p[...,0],p[...,1],p[...,2]; pie=u(cadena(p,[(0,-LP-.030,-.014,.0285),(0,-LP-.050,.030,.0295),(0,-LP-.090,.092,.0305),(0,-LP-.104,.140,.0255),(0,-LP-.110,.172,.0135)],.02),pierna(p,False)-.0025,.004); esc=y-it(z,[-.05,-.03,.02,.07,.11,.2],[-LP+.005,-LP+.0,-LP-.045,-LP-.075,-LP-.070,-LP-.070]); d=np.maximum(pie,esc); su=it(z,[-.06,-.02,.03,.075,.10,.19],[-LP-.055,-LP-.060,-LP-.086,-LP-.118,-LP-.124,-LP-.122]); d=np.maximum(d,su-y-.004); s=np.maximum(np.maximum(np.abs(x)-it(z,[-.05,-.02,.03,.09,.14,.18],[.012,.024,.020,.035,.029,.008]),np.abs(y-su)-.004),np.maximum(-.042-z,z-.182)); d=np.minimum(d,s); ta=caps(p,(0,-LP-.058,-.030),(0,-LP-.124,-.036),.014,.0055); d=np.minimum(d,np.maximum(ta,-LP-.128-y)); c=np.maximum(np.maximum(pierna(p,False)-.005,np.abs(y+LP-.012)-.0055),-9); return np.minimum(d,c)
def pinta_zap(p,n): c,g=lleno(p,ORO,.90); h=lente(p,190.)[1]; c=c*(.7+.5*h)[...,None]; su=it(p[...,2],[-.06,-.02,.03,.075,.10,.19],[-LP-.055,-LP-.060,-LP-.086,-LP-.118,-LP-.124,-LP-.122]); return mezcla(c,g,(p[...,1]<su-.0005)&(n[...,1]<-.3)&(p[...,2]>-.02),C(150,20,30),.42)
# ---- cabeza: melena cobriza con ondas, tiara de sol
def melena(q,f=True):
    p=q; x,y,z=p[...,0],p[...,1],p[...,2]; e=esp(p); on=.011*np.sin(y*46+z*5); d=elip(p,(0,.036,-.018),(.0885,.103,.109)); d=u(d,elip(p+np.stack([0*on,0*on,on],-1),(0,-.085,-.066),(.090,.135,.056)),.05)
    la=e.copy(); la[...,0]-=on; la[...,2]-=on*.7; d=u(d,cadena(la,[(.074,.050,.030,.026),(.087,-.010,.020,.031),(.094,-.085,.004,.036),(.090,-.165,.004,.034),(.078,-.225,.018,.024),(.070,-.262,.030,.010)],.02),.03)
    # cara despejada: la raya a un lado y una onda que baja por la sien
    ca=elip(p,(0,-.026,.098),(.0590,.1010,.080)); ca=u(ca,elip(p,(.012,.052,.105),(.030,.030,.040)),.02); d=res(d,ca,.016); on2=.006*np.sin(y*60); fl=cadena(p-np.stack([on2,0*on2,0*on2],-1),[(.026,.104,.060,.012),(-.012,.096,.080,.016),(-.044,.066,.076,.017),(-.064,.022,.058,.015),(-.072,-.030,.040,.013)],.02); fl=u(fl,cadena(p+np.stack([on2,0*on2,0*on2],-1),[(.026,.104,.060,.012),(.050,.078,.066,.015),(.067,.030,.052,.014),(.073,-.030,.038,.013)],.02),.014); d=u(d,fl,.018)
    if f: s=np.stack([np.arctan2(x,z+.02)*.11+on*.9,y*.10,np.sqrt(x*x+z*z)*.55],-1); d=d+.0050*(fbm(s,150,4,3)-.5)+.0014*(ruido(s,560,5)-.5)
    return d
def pinta_mel(q,n): x,y,z=q[...,0],q[...,1],q[...,2]; on=.010*np.sin(y*52+np.abs(x)*9+z*6); s=np.stack([np.arctan2(x,z+.02)*.11+on*.9,y*.08,np.sqrt(x*x+z*z)*.5],-1); a=fbm(s*V(1.6,1,1),420,3,3); c,g=lleno(q,C(138,54,24),.20); return (c*(.40+1.05*a)[...,None]*(1.+.35*np.sin(y*52+1.2))[...,None]).astype(F),g
def tiara(q,f=True):
    t=gira(q,'x',-.10,(0,.10,.05)); x,y,z=t[...,0],t[...,1],t[...,2]; r=np.sqrt((x/1.0)**2+((z+.020)/1.22)**2)-.1005; ban=np.maximum(np.abs(r)-.0045,np.abs(y-.098)-.009); a=np.arctan2(x,z+.020); al=.200-.105*np.minimum(np.abs(a)/1.25,1.)**1.3; k=np.abs(ang(a,40))*40/math.pi; ray=np.maximum(np.maximum(np.abs(r-.10*np.clip(y-.10,0,1)*.6)-.0036,y-al-.018*(1-k)+.004),.095-y); 
    if f: ray=ray+.0018*(k>.62)
    ray=np.maximum(ray,(np.abs(a)-1.25)*.1); d=np.minimum(ban,ray); d=np.minimum(d,elip(t,(0,.132,.112),(.017,.024,.010))); 
    e=esp(q); d=np.minimum(d,elip(e,(.083,-.050,.004),(.006,.022,.006))); return np.minimum(d,elip(e,(.083,-.082,.004),(.009,.014,.008)))
def pinta_tia(q,n):
    t=gira(q,'x',-.10,(0,.10,.05)); x,y,z=t[...,0],t[...,1],t[...,2]; a=np.arctan2(x,z+.020); c,g=lleno(q,ORO,.92); k=(np.abs(ang(a,40))*40/math.pi); b=(np.abs(rep(y,.011))<.0036)&(k<.34)&(y>.11); c,g=mezcla(c,g,b,C(250,252,250),.97); c,g=mezcla(c,g,(np.sin(a*46)>0)&(np.abs(y-.098)<.005),C(250,250,246),.97); c,g=mezcla(c,g,elip(t,(0,.132,.112),(.014,.021,.012))<.001,C(12,150,92),.96); return mezcla(c,g,(np.abs(q[...,0])>.074)&(q[...,1]<-.066),C(16,160,100),.95)
def orna(p,f=True):
    """broche de la espalda, de donde salen las plumas"""
    q=p; return np.minimum(elip(q,(0,.060,-.100),(.060,.050,.022)),elip(q,(0,.060,-.115),(.028,.028,.018)))
HU=['cadera','torso','cabeza','brazo_i','brazo_d','codo_i','codo_d','ante_i','ante_d','muslo_i','muslo_d','pierna_i','pierna_d']
def huesos(P):
    """cuánto tira cada hueso de cada punto"""
    P=P.astype(F); y=P[:,1]; W=np.zeros((len(P),13),F); q=Bq(P); l=(P[:,0]<0).astype(int); i=np.arange(len(P)); lados=np.abs(P[:,0])
    pe=np.sqrt(q[:,0]**2+q[:,2]**2); br=ss(-.050,.055,-q[:,1])*ss(.135,.070,pe); br=np.where((-q[:,1]>.10)&(pe<.22),1.,br)
    t=(CA[1]-.030-y)*.80+(lados-.070)*.60; mu=ss(-.045,.055,t)*np.where(y<.86,1.,ss(-.008,.034,lados)); mu=np.where(br>.0,0*mu,mu)
    to=ss(1.035,1.150,y); resto=1-br; W[i,3+l]=br; W[:,1]=resto*to*(1-0); W[:,0]=resto*(1-to)*(1-mu); W[i,9+l]=resto*(1-to)*mu
    k=ss(-.045,.045,.520-y); a=W[i,9+l].copy(); W[i,11+l]=a*k; W[i,9+l]=a*(1-k)
    c=ss(-.040,.040,-q[:,1]-LB); a=W[i,3+l].copy(); W[i,3+l]=a*(1-c); s_=a*c; g=ss(LB+.03,LB+LA-.03,-q[:,1]); W[i,5+l]=s_*(1-g); W[i,7+l]=s_*g
    o=np.argsort(-W,1)[:,:4]; w=np.take_along_axis(W,o,1); return o,w/np.maximum(w.sum(1),1e-6)[:,None]
if __name__=='__main__':
    E=3.0; v=Vehiculo('vedette',E,1792); f0=lambda f:(lambda p:f(p,False))
    v.pon('cuerpo',f0(cuerpo),(-.70,.06,-.16),(.70,1.60,.17),.0070,17500,pinta_cuerpo,cuerpo,1.15,sombra=lambda p:cuerpo_0(p,True),ao=.05)
    for l in(1,-1): v.pon('cuerpo',f0(mano_c),(.62 if l>0 else -.90,1.25,-.09),(.90 if l>0 else -.62,1.52,.13),.0046,1700,pinta_mano,mano_c,1.1,ao=.03)
    zq=lambda f:(lambda p:zap(Pq(p)+V(0,LM,0),f)); v.pon('cuerpo',zq(False),(-.16,-.07,-.09),(.16,.115,.20),.0046,2600,lambda p,n:pinta_zap(Pq(p)+V(0,LM,0),n),zq(True),1.15,ao=.02)
    v.pon('cadera',f0(faldin),(-.24,-.18,-.19),(.24,.09,.18),.0058,3000,pinta_fal,faldin,1.15,sombra=lambda p:np.minimum(cad(p),faldin(p,False)),ao=.03)
    v.pon('cadera',f0(orna),(-.08,.0,-.15),(.08,.12,-.05),.006,300,lambda p,n:(ORO*(.6+.6*lente(p)[1])[...,None],np.full(len(p),.9,F)),orna,1.,ao=.02)
    K=Ropa(); K.pon(lambda q,f:np.minimum(*car.carne(q,f)),car.pinta); cu=lambda f:(lambda q:np.maximum(K.campo(f)(q),-.170-q[...,1]))
    v.pon('cabeza',cu(False),(-.10,-.185,-.13),(.10,.14,.13),.0038,5200,K.pinta,cu(True),2.7,ao=.025)
    v.pon('cabeza',f0(melena),(-.17,-.30,-.17),(.17,.17,.13),.0060,4600,pinta_mel,melena,1.3,sombra=f0(melena),ao=.03)
    v.pon('cabeza',f0(tiara),(-.125,-.11,-.16),(.125,.25,.17),.0046,3200,pinta_tia,tiara,1.4,ao=.02)
    # pestañas
    S=car.S
    for l in(1,-1):
        for k in range(12): t=-.80+1.80*k/11; x=.0312+t*.0150*S; y0=.0008+.17*(x-.0312)+.0056*S*math.sqrt(max(0,1-t*t))*(1-.1*t); z=.0868-.0030*(t+.25)**2-.0010; la=.55+.45*ss(-.8,.7,t); v.tubo('cabeza',[(l*x,y0,z),(l*(x+(.0010+.0026*max(t,0))*la),y0+.0022*la,z+.0034*la),(l*(x+(.0016+.0062*max(t,0))*la),y0+.0062*la,z+.0046*la)],[.00075,.0006,.0002],(.03,.02,.02),.2,3,False)
    v.guarda(lejos=2600,huesos={'cuerpo':huesos},poses={'cadera':lambda q:q+np.array([0,.985,0])*E,'cabeza':lambda q:q+np.array([0,1.72,.012])*E})
