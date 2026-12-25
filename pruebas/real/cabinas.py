#!/usr/bin/env python3
"""El interior de los tres camioncitos: salpicadero con su cuadro, radio y calefacción, puertas, techo, viseras, retrovisor, asientos y las cosas de cada uno.
furgos.py lo usa en basto (lo que se ve por el cristal) y haz_cab() lo hace en fino, aparte, para cuando conduces desde dentro."""
from manga import *
JP='/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc'
G=None          # furgos.py, que se presenta al cargarse (las medidas de la chapa son suyas)
CX=-.32; OJO=V(-.32,1.40,.70); VO=(CX,.985,1.078); VE=V(0,.80,-.60); RV=.172
VIN=[C(112,78,58),C(150,56,48),C(56,78,112)]; PAD=[C(84,70,62),C(78,66,64),C(62,68,80)]; CLA=C(226,216,192)
YC=1.078; ZC=1.276; RELO=((CX,.050),(CX+.108,.035),(CX-.108,.035))
ME=V(-.055,1.562,1.185); MN=V(-.238,-.158,-.958); MN=MN/np.linalg.norm(MN); MR=np.cross(-MN,V(0,1,0)); MR/=np.linalg.norm(MR); MU_=np.cross(MR,-MN)
def loc(p,c,a,b,n): q=p-V(*c); return q@a.astype(F),q@b.astype(F),q@n.astype(F)
def salpi(p,f=True,k=0):
    x=p[...,0];y=p[...,1];z=p[...,2]; ax=np.abs(x)
    d=u(poli(z,y,[(1.278,1.002),(1.290,1.040),(1.340,1.052),(1.62,1.030),(1.62,.985),(1.278,.985)],.014),poli(z,y,[(1.300,.985),(1.312,.80),(1.36,.73),(1.62,.73),(1.62,.985)],.012),.010)
    d=res(d,caja(p,(.3325,.942,1.35),(.2125,.032,.110),.014),.006)                                              # la bandeja del copiloto
    d=u(d,caja(p,(-.025,.874,1.36),(.098,.112,.092),.012),.008)                                                 # la consola
    d=u(d,y_(poli(z,y,[(1.262,1.01),(1.262,1.138),(1.253,1.150),(1.255,1.161),(1.298,1.171),(1.44,1.080),(1.44,1.01)],.010),np.abs(x-CX)-.186,.024),.012)
    d=res(d,caja(p,(CX,YC,1.246),(.166,.0535,.030),.016),.004)
    for c,r in RELO: d=np.minimum(d,toro(p,(c,YC,ZC-.001),(0,0,1),r+.003,.0042))
    for c,yy,zz,r in((-.070,.884,1.268,.022),(.020,.884,1.268,.022),(-.592,.942,1.290,.029),(.592,.942,1.290,.029)):       # salidas de aire
        w=np.hypot(x-c,y-yy); d=res(d,np.maximum(w-r,np.abs(z-zz)-.016),.002); d=np.minimum(d,toro(p,(c,yy,zz-.001),(0,0,1),r+.002,.0040))
        if f: d=np.minimum(d,np.maximum(np.maximum(np.abs(rep(y-yy,.0125)+.35*(z-zz-.004))-.0016,w-r),np.abs(z-zz-.006)-.007))
    if f:
        fr=z<1.32; g=np.minimum.reduce([caja2(x+.025,y-.942,.084,.028,.005),caja2(x+.025,y-.790,.050,.017,.005),caja2(x-.3325,y-.842,.2125,.050,.012)]); d=np.where(fr&(y<.93),surco(d,g,.0040,.007),d)
        for s in(1,-1): d=np.minimum(d,cil(p,(-.025+s*.069,.947,1.272),(-.025+s*.069,.947,1.250),.0110,.003))                   # mandos de la radio
        for i in range(5): d=np.minimum(d,caja(p,(-.025+(i-2)*.0205,.9255,1.266),(.0082,.0055,.008),.002))
        for i,q in enumerate((.35,-.55,.1)): yy=.842-.0125*i; d=np.where(fr&(np.abs(y-yy)<.004)&(np.abs(x+.025)<.070),d+.006*ss(.0030,.0012,np.abs(y-yy)),d); d=np.minimum(d,caja(p,(-.025+q*.060,yy,1.262),(.0062,.0050,.011),.002))          # calefacción
        for c in(-.172,-.478,-.520): d=np.minimum(d,np.minimum(cil(p,(c,.945,1.30),(c,.945,1.262),.0045,.001),cil(p,(c,.945,1.268),(c,.945,1.254),.0115,.004)))
        d=np.minimum(d,cil(p,(.3325,.878,1.30),(.3325,.878,1.278),.0105,.003))                                     # cierre de la guantera
        d=np.where((np.abs(z-1.470)<.010)&(ax<.50)&(y>1.0)&((np.abs(x-CX)>.20)),d+.010*ss(.0055,.0035,np.abs(rep(x,.018))),d)
        d=np.where((y>1.0)&(z<1.31)&(z>1.25)&(x>-.12),surco(d,z-1.290,.0030,.004),d)
    return np.maximum(d,G.casco(p,k,.044))
def p_salpi(k):
    def g(p,n):
        x=p[...,0];y=p[...,1];z=p[...,2]; c,b=lleno(p,PAD[k],.2); c=c*(.90+.20*ruido(p,240,3))[...,None]; ba=(y<.984)&(z>1.262); c,b=mezcla(c,b,ba,G.COL[k]*.94); co=(np.abs(x+.025)<.099)&(y<.986)&(z<1.292); c,b=mezcla(c,b,co,C(78,72,70)); fr=n[...,2]<-.5; a=-x
        # pespunte del acolchado
        c,b=mezcla(c,b,(y>.99)&(np.abs(z-1.302)<.0022)&(np.abs(rep(x,.014))<.0045)&(x>-.12),CLA*.86)
        # cuadro
        cu=(np.abs(x-CX)<.167)&(np.abs(y-YC)<.0545)&(z>1.262)&(z<1.286); c,b=mezcla(c,b,cu,C(46,44,47))
        for i,(cc,r) in enumerate(RELO):
            w=np.hypot(x-cc,y-YC); t=np.arctan2(-(x-cc),y-YC); c,b=mezcla(c,b,cu&(w<r+.0072),CR_); es=cu&(w<r-.0008); c,b=mezcla(c,b,es,PAP)
            if i==0:
                an=np.abs(t)<2.24; c,b=mezcla(c,b,es&(t>1.28)&(t<2.24)&(w>.0405)&(w<.0465),C(212,60,46)); c,b=mezcla(c,b,es&an&(w>.0400)&(w<.0470)&(np.abs(rep(t+1.9,.475))*w<.00085),TI); c,b=mezcla(c,b,es&an&(w>.0435)&(w<.0470)&(np.abs(rep(t+1.9,.095))*w<.00045),TI)
                for q in range(5): T=-1.9+q*.95; c,b=mezcla(c,b,es*rotulo(-(x-cc),y,str(q*60),.0112,math.sin(T)*.0312,YC+math.cos(T)*.0312),TI)
                c,b=mezcla(c,b,es*rotulo(-(x-cc),y,'km/h',.0078,0,YC-.0195),TI); r2=caja2(x-cc,y-YC+.0325,.0165,.0050,.0008); c,b=mezcla(c,b,es&(r2<0),C(40,38,40)); c,b=mezcla(c,b,es*rotulo(-(x-cc),y,['084550','031550','197550'][k],.0082,0,YC-.0325),PAP); c,b=mezcla(c,b,es*rotulo(-(x-cc),y,KAN_[k],.0085,0,YC+.0140,fuente=JP),C(150,46,38))
            else:
                an=np.abs(t)<1.12; c,b=mezcla(c,b,es&((t<-.70)&(t>-1.08) if i==1 else (t>.70)&(t<1.08))&(w>.0245)&(w<.0300),C(212,60,46)); c,b=mezcla(c,b,es&an&(w>.0235)&(w<.0305)&(np.abs(rep(t,.35))*w<.0008),TI)
                for tx,T in((('E',-1.05),('F',1.05)) if i==1 else (('C',-1.05),('H',1.05))): c,b=mezcla(c,b,es*rotulo(-(x-cc),y,tx,.0090,math.sin(T)*.0185,YC+math.cos(T)*.0185),TI)
                c,b=mezcla(c,b,es*rotulo(-(x-cc),y,'GAS' if i==1 else 'TEMP',.0072,0,YC-.0165),TI)
        # testigos apagados y los intermitentes
        for cc,yy,co_ in((CX+.0585,YC-.040,C(92,60,40)),(CX-.0585,YC-.040,C(92,44,42))): c,b=mezcla(c,b,cu&(np.hypot(x-cc,y-yy)<.0058),co_)
        # radio
        ra=co&fr&(caja2(x+.025,y-.942,.082,.026,.004)<0); c,b=mezcla(c,b,ra,C(52,49,50)); dl=ra&(caja2(x+.025,y-.951,.052,.0100,.002)<0); c,b=mezcla(c,b,dl,C(222,206,160)); c,b=mezcla(c,b,dl*rotulo(a,y,'53  60  80  100  130  160',.0070,.025,.9545),TI); c,b=mezcla(c,b,dl&(y<.9495)&(np.abs(rep(x,.0045))<.0006),TI); c,b=mezcla(c,b,dl&(np.abs(x+.008)<.0009),C(214,60,40))
        c,b=mezcla(c,b,co&(z<1.262)&(np.hypot(np.abs(x+.025)-.069,y-.947)<.0125),CR_); c,b=mezcla(c,b,co&(z<1.2625)&(np.abs(y-.9255)<.0065)&(np.abs(x+.025)<.052),CLA*.92)
        for i,co_ in enumerate((C(206,64,48),C(70,120,176),CLA)): c,b=mezcla(c,b,co&(z<1.264)&(np.abs(y-.842+.0125*i)<.0056)&(np.abs(x+.025)<.075)&(np.abs(x+.025-(.35,-.55,.1)[i]*.060)<.0075),co_)
        c,b=mezcla(c,b,co&fr*rotulo(a,y,'CALOR   AIRE   VENT',.0056,.025,.8565),CLA*.9) if False else mezcla(c,b,(co&fr)*rotulo(a,y,'HEATER',.0062,.025,.8540),CLA*.9); c,b=mezcla(c,b,(co&fr)*rotulo(a,y,'ASH',.0085,.025,.790),CLA*.8)
        for cc,yy,r in((-.070,.884,.022),(.020,.884,.022),(-.592,.942,.029),(.592,.942,.029)): w=np.hypot(x-cc,y-yy); c,b=mezcla(c,b,(w<r)&(z<1.32),C(56,53,54)); c,b=mezcla(c,b,(np.abs(w-r-.002)<.0048)&(z<1.292),CR_*.9)
        # tiradores, guantera y el nombre en cromo
        for cc,tx in((-.172,'L'),(-.478,'W'),(-.520,'C')): c,b=mezcla(c,b,(np.hypot(x-cc,y-.945)<.0125)&(z<1.283),C(48,45,47)); c,b=mezcla(c,b,((np.hypot(x-cc,y-.945)<.0125)&(z<1.258))*rotulo(-(x-cc),y,tx,.0110,0,.945),PAP)
        lo=ba&fr&~co&(z>1.28); c,b=mezcla(c,b,lo*rotulo(a,y,NOM_[k],.034,-.355,.828),[C(150,46,38),C(150,46,38),PAP][k]); c,b=mezcla(c,b,lo*rotulo(a,y,'550 DELUXE',.0125,-.305,.804),TI); c,b=mezcla(c,b,(np.hypot(x-.3325,y-.878)<.0115)&(z<1.29),CR_)
        # pegatinas: revisión, seguridad vial y una tira de rotuladora
        r=np.hypot(x-.515,y-.850)-.024; c,b=mezcla(c,b,lo&(r<0),C(242,196,60)); c,b=mezcla(c,b,(lo&(r<0))*rotulo(-(x-.515),y,'安全',.021,0,.850,fuente=JP),C(170,44,38)); c,b=mezcla(c,b,lo*linea(p,r,.0022,3),TI)
        r=caja2(x+.330,y-.958,.058,.0085,.0015); c,b=mezcla(c,b,lo&(r<0),[C(180,48,42),C(52,92,150),C(180,48,42)][k]); c,b=mezcla(c,b,(lo&(r<0))*rotulo(a,y,['DESPACITO','NO CORRER','AL MERCADO'][k],.0110,.330,.958),PAP)
        ba_=(np.abs(x-.3325)<.212)&(np.abs(y-.942)<.034)&(z>1.285)&(z<1.47)&~fr; c,b=mezcla(c,b,ba_|((np.abs(x-.3325)<.211)&(np.abs(y-.942)<.031)&(z>1.44)),C(96,88,84))
        return c,b
    return g
def volan(q,f=True):
    """el volante, con el cero en su centro"""
    e=VE.astype(F); h=q@e; a=q[...,0]; U_=V(0,.60,.80); b=q@U_; s=np.hypot(a,b); t=np.arctan2(b,a); d=np.sqrt((s-RV)**2+h*h)-(.0135-(.0014*(np.cos(t*22)>.2) if f else 0))
    ra=np.maximum(np.maximum(np.abs(b+.012+.20*np.abs(a))-(.019-.045*np.clip(np.abs(a)-.05,0,.12)),s-RV),np.abs(h+.016*np.clip(1-s/RV,0,1))-.0055); d=u(d,ra,.008); hu=np.maximum(caja2(a,b+.006,.064,.040,.022),np.abs(h+.014)-.018)
    hu=u(hu,np.maximum(s-.022,np.abs(h-.004)-.0045),.004); return u(d,hu,.006)
def p_volan(k):
    def g(q,n):
        h=q@VE.astype(F); a=q[...,0]; b=q@V(0,.60,.80); s=np.hypot(a,b); c,b_=lleno(q,[C(74,54,44),C(58,52,54),C(50,56,68)][k],.2); c,b_=mezcla(c,b_,s<.145,C(70,65,66)); em=(s<.0215)&(h>.0); c,b_=mezcla(c,b_,(s<.0240)&(h>-.002),CR_); c,b_=mezcla(c,b_,em,[G.COL[0],C(198,52,42),G.COL[2]][k]); return mezcla(c,b_,em*rotulo(-a,b,KAN1[k],.026,0,0,fuente=JP),PAP)
    return g
def columna(p,f=True):
    v0=np.array(VO)-VE*.040; v1=np.array(VO)-VE*.235; d=caps(p,tuple(v0),tuple(v1),.034,.042); y0=float(v0[1])-.020; z0=float(v0[2])+.016
    for s in(1,-1): d=np.minimum(d,caps(p,(CX+s*.030,y0,z0),(CX+s*.150,y0+.020,z0-.016),.0050)); d=np.minimum(d,caps(p,(CX+s*.128,y0+.0165,z0-.013),(CX+s*.158,y0+.0215,z0-.017),.0085))
    return np.minimum(d,cil(p,(CX-.030,y0-.030,z0+.010),(CX-.062,y0-.034,z0-.002),.0125,.003))
def p_columna(p,n):
    ax=np.abs(p[...,0]-CX); c,b=lleno(p,C(84,78,76),.2); c,b=mezcla(c,b,(ax>.120)&(p[...,1]>.90),CLA); return mezcla(c,b,(p[...,0]<CX-.044)&(ax<.07),CR_)
def puertas(p,f=True,k=0):
    x=p[...,0];y=p[...,1];z=p[...,2]; ax=np.abs(x); s=G.W(y,k)-.036-ax; zo=np.maximum(G.puerta(z,y)+.040,y-.998)
    d=np.maximum(np.abs(s-.008)-.008,zo); d=np.where(s>-.01,d,np.maximum(d,-s-.01))
    if f: d=bulto(d,y-.936,.0060,.0050); d=bulto(d,y-.786,.0060,.0050); d=np.where((y>.800)&(y<.925)&(s<.03),surco(d,rep(z,.072),.0050,.0050),d); d=np.where(s<.03,surco(d,zo+.016,.0030,.0030),d)
    d=u(d,np.maximum(caja2(s-.034,y-.868,.028,.017,.011),np.abs(z-.900)-.165),.008)
    d=u(d,np.maximum(caja2(s-.022,y-.600,.022,.060,.012),np.abs(z-.98)-.250),.008); d=res(d,np.maximum(caja2(s-.022,y-.650,.014,.060,.006),np.abs(z-.98)-.236),.003)
    e=np.stack([s,y,z],-1); d=np.minimum(d,cil(e,(.010,.846,1.232),(.030,.846,1.232),.0180,.004)); d=np.minimum(d,caps(e,(.032,.846,1.232),(.036,.790,1.180),.0075,.0060)); d=np.minimum(d,cil(e,(.034,.788,1.178),(.066,.788,1.178),.0105,.004))
    d=u(d,np.maximum(caja2(y-.905,z-1.205,.015,.038,.008),np.abs(s-.020)-.007),.003); d=np.minimum(d,cil(e,(.006,1.004,.700),(.006,1.030,.700),.0065,.003))
    return np.maximum(d,.52-y)
def p_puertas(k):
    def g(p,n):
        x=p[...,0];y=p[...,1];z=p[...,2]; ax=np.abs(x); s=G.W(y,k)-.036-ax; a=np.where(x<0,-z,z); c,b=lleno(p,VIN[k],.2); c=c*(.90+.20*ruido(p,210,4))[...,None]; c,b=mezcla(c,b,(y<.786)&(s<.022),CLA*.93); c,b=mezcla(c,b,(y>.942)&(s<.022),G.COL[k]*.94); pi=(s<.026)&((np.abs(y-.936)<.0055)|(np.abs(y-.786)<.0055)); c,b=mezcla(c,b,pi,CLA)
        c,b=mezcla(c,b,(s>.022)&(np.abs(y-.868)<.021)&(np.abs(z-.900)<.170),PAD[k]); c,b=mezcla(c,b,(np.hypot(y-.905,z-1.205)<.042)&(s>.013)&(y>.888),CR_); m=(s>.017)&(z>1.165)&(y<.868)&(y>.77); c,b=mezcla(c,b,m,CR_); c,b=mezcla(c,b,m&(s>.040),C(60,56,58))
        c,b=mezcla(c,b,(y<.735)&(s<.022)&(np.abs(y-.725)<.0035),VIN[k]); q=(y<.745)&(y>.665)&(s<.024); c,b=mezcla(c,b,q*rotulo(a,y,'550',.042,np.where(x<0,-1.10,1.10),.700),VIN[k]*.9); return mezcla(c,b,(y>.998)&(np.hypot(z-.700,s-.006)<.009),C(56,52,54))
    return g
def ventanas(p,k):
    """(delante, lados, detrás): 0 en el borde de cada hueco"""
    x=p[...,0];y=p[...,1];z=p[...,2]; return np.where(z>1.0,G.v_del(x,y,k),9.),np.where(np.abs(x)>.40,G.v_lat(z,y,k),9.),np.where(z<.66,caja2(x,y-1.335,.455,.190,.055),9.)
def forro(p,f=True,k=0):
    y=p[...,1]; o=G.casco(p,k,.0445); w=np.minimum.reduce(ventanas(p,k)); d=np.maximum(np.maximum(-o,o-.034),np.maximum(-.010-w,.985-y))
    d=np.minimum(d,np.maximum(np.sqrt(np.minimum(np.abs(w+.004),1.)**2+(o-.000)**2)-.0110,.985-y)); return u(d,caja(p,(0,1.689,.880),(.052,.014,.070),.010),.004)
def p_forro(k):
    def g(p,n):
        x=p[...,0];y=p[...,1];z=p[...,2]; w=np.minimum.reduce(ventanas(p,k)); c,b=lleno(p,G.COL[k]*.42+C(214,210,196)*.58,.2); te=(y>1.55)&(z<1.13)&(w>.028); c,b=mezcla(c,b,te,CLA); c,b=mezcla(c,b,te&(np.minimum(np.abs(rep(x+z,.105)),np.abs(rep(x-z,.105)))<.0018),C(176,160,134)); q=te&(np.hypot(rep(x+z,.105),rep(x-z,.105))<.0060); c,b=mezcla(c,b,q,VIN[k])
        c,b=mezcla(c,b,(w<.0085),C(58,55,58)); c,b=mezcla(c,b,(np.abs(x)<.053)&(np.abs(z-.880)<.071)&(y<1.690),PAP); c,b=mezcla(c,b,(np.abs(x)<.053)&(np.abs(z-.880)<.071)&(y<1.690)&(np.abs(np.abs(z-.880)-.052)<.004),CR_*.8)
        return c,b
    return g
def asientos(p,f=True):
    y=p[...,1];z=p[...,2]; e=np.stack([np.abs(p[...,0]),y,z],-1); ax=e[...,0]; g1=gira(e,'x',-.13,(0,.7,.62)); a=np.minimum(u(caja(e,(.32,.660,.800),(.245,.080,.230),.050),caja(g1,(.32,.955,.615),(.235,.255,.050),.044),.04),caja(g1,(.32,1.278,.612),(.115,.072,.034),.030))
    if f: q=np.where((z>.68)&(y>.70),caja2(ax-.32,z-.810,.175,.165,.050),np.where((y>.76)&(y<1.19),caja2(ax-.32,g1[...,1]-.970,.165,.190,.050),9.)); a=bulto(a,q,.0060,.0060); a=np.where(q<-.01,surco(a,rep(ax-.32,.066),.0060,.0060),a)
    for s in(1,-1): a=np.minimum(a,cil(e,(.32+s*.050,1.16,.600),(.32+s*.050,1.23,.606),.0070))
    d=np.minimum(a,caja(p,(0,.625,.86),(.065,.045,.21),.015)); return np.minimum(d,np.minimum(cil(e,(.095,.66,.70),(.120,.765,.735),.008),caja(e,(.122,.780,.738),(.022,.026,.010),.006)))
def p_asientos(k):
    def g(p,n):
        x=p[...,0];y=p[...,1];z=p[...,2]; ax=np.abs(x); c,b=lleno(p,VIN[k],.2); g1=gira(np.stack([ax,y,z],-1),'x',-.13,(0,.7,.62)); q=np.where((z>.68)&(y>.70),caja2(ax-.32,z-.810,.175,.165,.050),np.where((y>.76)&(y<1.19),caja2(ax-.32,g1[...,1]-.970,.165,.190,.050),9.)); de=q<-.006; w=np.where(z>.68,z,g1[...,1])
        c,b=mezcla(c,b,de,CLA*.88)
        if k==0:
            for pp,gg,co in((ax,.050,C(96,132,84)),(w,.050,C(96,132,84)),(ax+.017,.050,C(150,72,54)),(w+.017,.050,C(150,72,54))): c=c+(co-c)*((de&(np.abs(rep(pp,gg))<.0085))*F(.55))[...,None]
        if k==1: c,b=mezcla(c,b,de&((np.floor(ax/.022)+np.floor(w/.022))%2<1),C(206,92,78))
        if k==2: c,b=mezcla(c,b,de&(np.abs(rep(ax,.034))<.0085),C(84,112,150))
        c,b=mezcla(c,b,np.abs(q)<.0060,CLA); c,b=mezcla(c,b,(y>1.205),PAD[k]); c,b=mezcla(c,b,(ax<.075)&(y<.70)&(z>.64),C(70,66,66)); return mezcla(c,b,(ax<.150)&(y>.745)&(np.abs(z-.738)<.03),np.where((y>.772)[...,None],C(196,52,44),C(60,56,58)))
    return g
def visera(p): e=np.stack([np.abs(p[...,0]),p[...,1],p[...,2]],-1); g=gira(e,'x',-.86,(0,1.628,1.120))-V(.325,1.628,1.120); return g
def arriba(p,f=True,k=0):
    """viseras, retrovisor y lo que va prendido"""
    g=visera(p); s=np.sign(p[...,0]); d=caja(g,(0,0,0),(.168,.064,.009),.008); a,b,h=loc(p,ME,MR,MU_,MN); m=y_(caja2(a,b,.114,.036,.018),np.abs(h+.010)-.014,.006); m=res(m,np.maximum(caja2(a,b,.106,.0285,.012),-(h-.0015)),.001); d=np.minimum(d,m)
    d=np.minimum(d,caps(p,tuple(ME-MN*.012),(-.045,1.640,1.222),.0085,.0110))
    for c,w in LUGAR[k]: q=g-V(*c); d=np.minimum(d,np.where(s==(1 if w[2]>0 else -1),caja(q,(0,0,0),(w[0],w[1],.0022),.001),9.))
    return d
LUGAR=[[((-.075,.012,-.0115),(.036,.030,-1)),((.030,.004,-.0115),(.050,.024,-1)),((.060,.010,-.0115),(.030,.036,1))],[((-.080,.008,-.0115),(.034,.034,-1)),((-.010,.010,-.0120),(.026,.034,-1)),((.070,.004,-.0115),(.050,.022,-1)),((.000,.006,-.0115),(.060,.030,1))],[((.000,.010,-.0115),(.062,.032,-1)),((.090,.000,-.0120),(.024,.034,-1)),((-.060,.008,-.0115),(.030,.036,1))]]
def p_arriba(k):
    def g(p,n):
        q=visera(p); s=np.sign(p[...,0]); x=q[...,0]*np.where(s>0,-1,1); y=q[...,1]; c,b=lleno(p,CLA*.95,.2); vi=np.abs(q[...,2])<.010; c,b=mezcla(c,b,vi&(np.abs(caja2(q[...,0],y,.158,.054,.006))<.0022),VIN[k]); c,b=mezcla(c,b,vi&(np.abs(y+.020)<.0060)&(q[...,2]<-.0085),VIN[k]*.8)          # la goma
        fo=(q[...,2]<-.0098)&(np.abs(q[...,0])<.17)&(np.abs(y)<.07)&(p[...,2]<1.2)
        for i,(cc,w) in enumerate(LUGAR[k]):
            X=(q[...,0]-cc[0])*np.where(s>0,-1,1); Y=y-cc[1]; m=fo&(s==(1 if w[2]>0 else -1))&(np.abs(X)<w[0]+.001)&(np.abs(Y)<w[1]+.001); c,b=mezcla(c,b,m,PAP); t=(k*3+i)%4
            if t==0:          # una foto del mar con la furgo
                f_=m&(np.abs(X)<w[0]-.005)&(Y>-w[1]+.012)&(Y<w[1]-.005); c,b=mezcla(c,b,f_,C(150,196,214)); c,b=mezcla(c,b,f_&(Y<.004),C(86,140,170)); c,b=mezcla(c,b,f_&(Y<-.006+.003*np.sin(X*200)),C(224,204,160)); c,b=mezcla(c,b,f_&(caja2(X-.004,Y+.006,.011,.005,.001)<0),G.COL[k]); c,b=mezcla(c,b,f_&(caja2(X+.004,Y-.001,.005,.005,.001)<0),G.COL[k])
            if t==1: c,b=mezcla(c,b,m*rotulo(X,Y,['ENTREGAS','RECIBO','MAREAS'][k],.0095,0,w[1]-.012),C(150,46,38)); c,b=mezcla(c,b,m&(Y<w[1]-.018)&(np.abs(rep(Y,.0068))<.0009)&(np.abs(X)<w[0]*(.62+.25*ruido(np.stack([Y*90,Y*0,Y*0],-1),1.,k))),C(110,104,110))
            if t==2:          # un plano
                c,b=mezcla(c,b,m,C(214,222,186)); c,b=mezcla(c,b,m&(np.abs(fbm(np.stack([X,Y,X*0],-1),38,5,2)-.5)<.030),C(226,150,70)); c,b=mezcla(c,b,m&(fbm(np.stack([X,Y,X*0],-1),24,9,2)>.62),C(140,186,204))
            if t==3:          # la familia
                f_=m&(np.abs(X)<w[0]-.005)&(np.abs(Y)<w[1]-.005); c,b=mezcla(c,b,f_,C(206,186,150))
                for j,(hx,hy,co) in enumerate(((-.011,-.002,C(90,120,150)),(.006,-.006,C(200,96,84)),(.018,-.012,C(230,180,80)))): c,b=mezcla(c,b,f_&(np.hypot(X-hx,(Y-hy+.018)*.7)<.0100),co); c,b=mezcla(c,b,f_&(np.hypot(X-hx,Y-hy)<.0062),C(232,188,152)); c,b=mezcla(c,b,f_&(np.hypot(X-hx,Y-hy-.0025)<.0064)&(Y-hy>.001),C(48,40,42))
        a,b_,h=loc(p,ME,MR,MU_,MN); mi=(np.abs(a)<.120)&(np.abs(b_)<.045)&(np.abs(h)<.040); c,b=mezcla(c,b,mi|(np.abs(p[...,0]+.05)<.03)&(p[...,2]>1.17)&(p[...,1]<1.66),C(54,51,54)); gl=mi&(caja2(a,b_,.106,.0285,.012)<.0005)&(h>-.004)&(h<.0035); c,b=mezcla(c,b,gl,C(176,208,222)); c,b=mezcla(c,b,gl&(b_<.0045+.0012*np.sin(a*70)),C(150,146,132)); c,b=mezcla(c,b,gl&(b_<.0030)&(np.abs(a)<.012+.55*(.0045-b_)),C(112,110,112)); c,b=mezcla(c,b,gl&(np.abs(a+b_*.8-.070)<.004),PAP); c,b=mezcla(c,b,gl&(np.abs(a+b_*.8-.056)<.0015),PAP)
        return c,b
    return g
def cosas(p,f=True,k=0):
    x=p[...,0];y=p[...,1];z=p[...,2]
    if k==0:
        d=caja(gira(p,'y',.10,(.34,1.086,1.405)),(.34,1.086,1.405),(.062,.026,.036),.004); q=p-V(.34,1.120,1.405); d=np.minimum(d,elip(q,(0,0,0),(.026,.026,.010))-.004*np.sin(q[...,0]*160+q[...,1]*60)*(1 if f else 0)); d=np.minimum(d,cil(gira(p,'y',.12,(.24,.936,1.335)),(.15,.936,1.335),(.33,.936,1.335),.0215,.002)); th=gira(p,'y',-.10,(.46,.938,1.340)); return np.minimum(d,np.minimum(cil(th,(.395,.938,1.340),(.500,.938,1.340),.0245,.004),cil(th,(.375,.938,1.340),(.398,.938,1.340),.0200,.004)))
    if k==1:
        d=cil(p,(.185,1.058,1.385),(.185,1.160,1.385),.0265,.004); q=gira(gira(p,'y',-.16,(.40,1.072,1.395)),'x',.06,(.40,1.072,1.395)); d=np.minimum(d,caja(q,(.40,1.0715,1.395),(.088,.0035,.062),.002)); d=np.minimum(d,caja(q,(.40,1.0765,1.395),(.078,.0020,.056),.001)); d=np.minimum(d,caja(q,(.40,1.080,1.448),(.026,.006,.010),.003)); d=np.minimum(d,caps(q,(.355,1.0820,1.385),(.430,1.0820,1.360),.0036)); b=gira(p,'y',.2,(.28,.935,1.34)); d=np.minimum(d,elip(b,(.28,.930,1.34),(.062,.024,.040))); return np.minimum(d,caja(gira(p,'y',-.1,(.45,.928,1.34)),(.45,.928,1.34),(.045,.014,.030),.003))
    d=np.full(x.shape,9.,F); q=gira(p,'y',.25,(.23,1.072,1.370))-V(.23,1.0800,1.370)
    for s in(1,-1): d=np.minimum(d,np.maximum(caja2(q[...,0]-s*.030,q[...,2],.0245,.0185,.012),np.abs(q[...,1])-.0030)); d=np.minimum(d,caps(q,(s*.054,0,.004),(s*.046,-.010,.070),.0026))
    d=np.minimum(d,caps(q,(-.008,.001,.004),(.008,.001,.004),.0028)); c=(.480,1.099,1.405); bo=bola(p,c,.0375); d=np.minimum(d,bo)
    for e in((0,1,0),(1,0,0),(.6,.5,.62)): e=np.array(e)/np.linalg.norm(e); d=np.minimum(d,toro(p,c,tuple(e),.0385,.0026))
    b=gira(p,'y',-.2,(.355,1.068,1.415)); d=np.minimum(d,caja(b,(.355,1.0690,1.415),(.040,.0060,.030),.002)); d=np.minimum(d,caja(gira(p,'y',.05,(.28,.940,1.34)),(.28,.938,1.34),(.082,.026,.042),.005)); return np.minimum(d,cil(p,(.44,.930,1.31),(.44,.930,1.39),.018,.003))
def p_cosas(k):
    def g(p,n):
        x=p[...,0];y=p[...,1];z=p[...,2]
        if k==0:
            c,b=lleno(p,PAP,.2); r=gira(p,'y',.10,(.34,1.086,1.405))-V(.34,1.086,1.405); cj=(y>1.055)&(np.abs(r[...,1])<.0265); c,b=mezcla(c,b,cj,C(70,96,146)); w=np.where(n[...,1]>.6,r[...,2],r[...,1]); u_=rep(r[...,0]+(np.floor(w/.0105)%2)*.0105,.021); c,b=mezcla(c,b,cj&(np.abs(np.hypot(u_,rep(w,.0105)+.004)-.0072)<.0011),PAP); c,b=mezcla(c,b,cj&(n[...,1]>.6)&(np.hypot(r[...,0]/2.6,r[...,2])<.011),TI)
            pe=(y<1.0)&(x<.345); a=np.arctan2(y-.936,z-1.335); c,b=mezcla(c,b,pe,C(226,220,200)); c,b=mezcla(c,b,pe&(np.abs(rep(a,.34))<.055)&(ruido(p,140,2)>.35),C(120,114,112)); c,b=mezcla(c,b,pe&(np.abs(x-.245)<.0060),C(196,52,44)); th=(y<1.0)&(x>.365); c,b=mezcla(c,b,th,C(72,122,84)); c,b=mezcla(c,b,th&(x<.398),CR_); return mezcla(c,b,th&(np.abs(x-.452)<.018)&(np.floor((y+z)/.009)%2<1),CLA)
        if k==1:
            c,b=lleno(p,C(196,160,112),.2); la=(y>1.056)&(np.hypot(x-.185,z-1.385)<.030); a=np.arctan2(x-.185,-(z-1.385))*.0265; c,b=mezcla(c,b,la,C(104,62,40)); c,b=mezcla(c,b,la&(np.abs(y-1.108)<.022),C(232,208,160)); c,b=mezcla(c,b,(la&(np.abs(a)<.03))*rotulo(-a,y,'珈琲',.026,0,1.110,fuente=JP),C(150,40,34)); c,b=mezcla(c,b,la&(y>1.154),CR_); q=gira(gira(p,'y',-.16,(.40,1.072,1.395)),'x',.06,(.40,1.072,1.395))-V(.40,1.0765,1.395); ho=(y>1.0)&(x>.28)&(np.abs(q[...,0])<.079)&(np.abs(q[...,2])<.057)&(q[...,1]>-.0005); c,b=mezcla(c,b,ho,PAP); c,b=mezcla(c,b,ho*rotulo(-q[...,0],q[...,2],'REPARTO',.0130,0,.036),C(150,46,38)); c,b=mezcla(c,b,ho&(q[...,2]<.022)&(np.abs(rep(q[...,2],.0115))<.0011)&(np.abs(q[...,0]+.012)<.052),C(120,114,118)); c,b=mezcla(c,b,ho&(q[...,2]<.022)&(np.abs(q[...,0]-.060)<.0045)&(np.abs(rep(q[...,2]+.005,.0115))<.0040)&(q[...,2]>-.02),C(60,130,80)); c,b=mezcla(c,b,(y>1.0)&(x>.28)&(q[...,1]>.0030)&(q[...,2]>.040),CR_); c,b=mezcla(c,b,(y>1.0)&(x>.28)&(q[...,1]>.0022)&(q[...,2]<.0)&(q[...,2]>-.045)&(np.abs(q[...,0]+.008)<.045)&(q[...,1]<.0105)&(np.abs(q[...,2]+.022-.33*q[...,0]*-1)<.0065)*(q[...,1]>.003),C(52,86,160))
            pa=(y<1.0)&(x<.36); c,b=mezcla(c,b,pa,C(206,72,66)); c,b=mezcla(c,b,pa&(np.hypot(rep(x,.020),rep(z,.020))<.0042),PAP); return mezcla(c,b,(y<1.0)&(x>.39),C(66,104,150))
        c,b=lleno(p,C(48,45,48),.2); bo=(np.abs(lon(p-V(.480,1.099,1.405))-.0375)<.0050)&(x>.43); c,b=mezcla(c,b,bo,C(92,160,140)); rr=np.minimum.reduce([toro(p,(.480,1.099,1.405),tuple(np.array(e)/np.linalg.norm(e)),.0385,.0026) for e in((0,1,0),(1,0,0),(.6,.5,.62))]); c,b=mezcla(c,b,bo&(rr<.0008),C(196,164,116)); c,b=mezcla(c,b,bo&(np.hypot(x-.468,y-1.114)<.0070)&(z<1.39),PAP); q=gira(p,'y',-.2,(.355,1.068,1.415))-V(.355,1.069,1.415); li=(y>1.058)&(np.abs(q[...,0])<.041)&(np.abs(q[...,2])<.031)&(np.abs(q[...,1])<.0070); c,b=mezcla(c,b,li,C(222,170,64)); c,b=mezcla(c,b,(li&(n[...,1]>.5))*rotulo(-q[...,0],q[...,2],'PESCA',.0140,0,.010),TI); c,b=mezcla(c,b,li&(np.abs(q[...,1])<.0035)&(n[...,1]<.5),PAP)
        ca=(y<1.0)&(x<.37); c,b=mezcla(c,b,ca,C(206,92,52)); c,b=mezcla(c,b,ca&(np.abs(y-.948)<.0030),TI); c,b=mezcla(c,b,ca&(np.abs(x-.28)<.016)&(np.abs(y-.944)<.010),CR_); return mezcla(c,b,(y<1.0)&(x>.41),PAP)
    return g
CR_=C(206,208,208); NOM_=['Tanuki','Daruma','Kappa']; KAN_=['狸','達磨','河童']; KAN1=['狸','達','河']
def zona(k,b=1.,f=None):
    """cuánta definición lleva cada cara: más cuanto más cerca de los ojos"""
    def g(q):
        r=np.round(np.clip(.56/np.maximum(lon(q-OJO),.1),.35,1.35)/.12)*.12; x=q[...,0];y=q[...,1];z=q[...,2]; r=np.where((np.abs(x-CX)<.168)&(np.abs(y-YC)<.056)&(z>1.262)&(z<1.290),2.52,r); r=np.where((np.abs(x+.025)<.09)&(y>.905)&(y<.975)&(z<1.29)&(z>1.2),2.10,r); r=np.where((np.abs(x+.330)<.064)&(np.abs(y-.958)<.013)&(z<1.31)&(z>1.2),2.52,np.where((z>1.27)&(z<1.32)&(x>.12)&(y>.79)&(y<.90),1.44,r)); r=np.round(r*b,3)
        if f is not None: n=grad(f,q.astype(F),.004); r=np.where((n*(OJO-q)).sum(-1)<-.02*lon(q-OJO),.24,r)          # lo que da la espalda a los ojos, casi nada
        return r
    return g
def tubos(v,pa,k):
    """asideros, palanca de freno, ventosa y el varillaje"""
    T=lambda pts,r,c,l=7:v.tubo(pa,pts,r,c,.2,l); ne=(.40,.37,.38); cr=(.80,.81,.81)
    T([(.19,1.030,1.272),(.20,1.038,1.236),(.33,1.040,1.230),(.46,1.038,1.236),(.47,1.030,1.272)],.0095,ne)
    a=lambda y,z,e:(G.W(y,k)-.044-e,y,z); T([a(1.130,1.372,.0),a(1.150,1.350,.036),a(1.330,1.262,.040),a(1.350,1.262,.004)],.0085,ne)
    T([(-.035,.655,.735),(-.035,.730,.900)],[.013,.011],ne)
def fino(k):
    nom='cabina_%d'%k; v=Vehiculo(nom,1.30,2048); w=lambda f,b=1.:zona(k,b,f)
    v.pon('cab',lambda p:salpi(p,False,k),(-.68,.70,1.215),(.68,1.19,1.56),.0068,5600,p_salpi(k),lambda p:salpi(p,True,k),1.5,ao=.05,dentro=w(lambda p:salpi(p,False,k)))
    v.pon('cab',lambda p:forro(p,False,k),(-.71,.97,.48),(.71,1.75,1.60),.0098,3400,p_forro(k),lambda p:forro(p,True,k),1.4,ao=.07,dentro=zona(k,.85,lambda p:forro(p,False,k)))
    v.pon('cab',lambda p:puertas(p,False,k),(-.70,.50,.58),(.70,1.045,1.42),.0095,2400,p_puertas(k),lambda p:puertas(p,True,k),1.4,ao=.06,dentro=w(lambda p:puertas(p,False,k)))
    v.pon('cab',lambda p:asientos(p,False),(-.60,.54,.52),(.60,1.38,1.08),.0125,1500,p_asientos(k),asientos,1.2,ao=.08,dentro=w(lambda p:asientos(p,False),.7))
    v.pon('cab',lambda p:arriba(p,False,k),(-.51,1.50,1.05),(.51,1.69,1.25),.0062,900,p_arriba(k),lambda p:arriba(p,True,k),1.9,ao=.03,dentro=w(lambda p:arriba(p,False,k)))
    v.pon('cab',lambda p:cosas(p,False,k),(.10,.90,1.29),(.545,1.175,1.46),.0055,1500,p_cosas(k),lambda p:cosas(p,True,k),1.6,ao=.03,dentro=w(lambda p:cosas(p,False,k)))
    v.pon('cab',columna,(-.50,.78,1.05),(-.14,1.01,1.28),.0060,620,p_columna,None,1.3,ao=.04,dentro=w(columna))
    v.pon('cab',lambda p:np.maximum(caja(p,(0,.500,1.0),(.66,.012,.44),.004),-np.maximum(.004*ss(.35,.7,np.abs(np.sin(p[...,0]*math.pi/.030)))-.0,0)+0*p[...,0]-1.),(-.67,.47,.55),(.67,.53,1.46),.016,90,lambda p,n:lleno(p,C(74,70,70),.2),None,.5,ao=.12)
    tubos(v,'cab',k)
    for x,w_ in((CX+.115,.026),(CX+.020,.026),(CX-.085,.020)): caja_malla(v,'cab',(x,.640,1.262),(w_,.030,.008),(.34,.33,.34),.2); v.tubo('cab',[(x,.655,1.270),(x,.80,1.34)],.008,(.34,.33,.34),.2,5)
    v.pon('volante',lambda p:volan(p,False),(-.20,-.17,-.17),(.20,.17,.17),.0062,1500,p_volan(k),volan,2.2,ao=.02)
    # la palanca: el cero en su rótula; el llavero, en la cerradura
    v.tubo('palanca',[(0,0,0),(-.010,.160,.030),(-.018,.318,.058)],[.0085,.0070,.0062],(.70,.71,.71),.2,7); v.pon('palanca',lambda p:u(bola(p,(-.018,.330,.060),.0235),caps(p,(-.018,.305,.055),(-.018,.330,.060),.012,.020),.008),(-.05,.29,.03),(.012,.362,.09),.0048,260,lambda p,n:mezcla(*lleno(p,[C(150,96,56),C(196,56,46),C(232,228,212)][k],.2),(n[...,1]>.80)*rotulo(-(p[...,0]+.018),p[...,2]-.060,'N',.018,0,0),PAP if k<2 else TI),None,1.6,ao=.01)
    v.pon('llave',lambda p:np.minimum(caja(p,(0,-.012,0),(.0085,.012,.0022),.002),np.minimum(cil(p,(0,-.060,0),(0,-.022,0),.0012),elip(p,(0,-.078,0),(.0165,.0205,.0085)))),(-.02,-.102,-.012),(.02,.004,.012),.0028,220,lambda p,n:mezcla(*mezcla(*lleno(p,CR_,.2),p[...,1]<-.056,[C(206,150,84),C(200,52,44),C(122,176,96)][k]),(p[...,1]<-.056)&(np.hypot(np.abs(p[...,0])-.006,p[...,1]+.074)<.0024),TI),None,1.8,ao=.01)
    entinta_todo(v,cab=dict(h=.0036,umbral=.115,seco=.25,raya=.6,lav=.8,gris=.90),volante=dict(h=.0032,umbral=.12,raya=0.,lav=.5,gris=.9),palanca=dict(h=.003,umbral=.13,raya=0.,lav=.4,gris=.9),llave=dict(h=.0016,umbral=.14,raya=0.,lav=.4,gris=.9))
    v.guarda(lejos=300,poses={'volante':[],'palanca':[],'llave':[]}); aligera(nom)
