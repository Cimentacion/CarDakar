#!/usr/bin/env python3
"""Granja La Clueca (diseño propio): motocarro amarillo con la caja enrejada llena de gallinas"""
from persona import *
from choque import volante
from reparto import INT
AMA=C(232,172,26); AM2=C(214,152,20); NEG=C(28,27,26); GRI=C(122,126,128)
RR=.285; ZD=1.36; ZR=-.92; VIA=.60
def zf(y): return it(y,[.30,.42,.62,.85,1.08,1.18,1.45,1.66,1.80],[.98,1.06,1.13,1.15,1.10,1.06,.90,.74,.60])
def anc(y): return it(y,[.30,.45,.70,.95,1.12,1.45,1.70],[.44,.56,.625,.635,.62,.57,.50])
def cab(p):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; w=anc(y); zz=zf(y); q=(z-.42)/(zz-.42); e=3.6; k=np.where(z>.42,(np.abs(x/w)**e+np.abs(q)**e)**(1/e)-1,x/w-1); d=k*np.where(z>.42,np.minimum(w,zz-.42),w)*.9; d=y_(d,y-(1.735-.13*(x/.6)**2-.07*np.abs((z-.45)/.45)**2.4),.12); return y_(y_(d,.32-y,.05),.13-z,.05)
def pb(x,y): return poli(np.abs(x),y,[(0,1.17),(.455,1.17),(.44,1.45),(.395,1.545),(.30,1.565),(0,1.565)],.02)
def vl(z,y): return poli(z,y,[(.27,1.12),(.86,1.12),(.80,1.36),(.70,1.50),(.62,1.535),(.34,1.535),(.27,1.47)],.025)
def vt(x,y): return caja2(x,y-1.345,.30,.13,.05)
def pu(z,y): return poli(z,y,[(.21,.40),(.80,.40),(.93,.58),(.97,.85),(.955,1.08),(.86,1.40),(.70,1.595),(.21,1.60)],.02)
def cabina(p,f=True):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; c=cab(p); d=c; la=(x>.40)&(z<1.0); fr=(z>.62)
    if f: d=np.where(la,surco(d,pu(z,y),.008,.012),d); d=np.where(la,d-.009*ss(.026,.016,np.abs(vl(z,y)-.014)),d); d=np.where(fr&(x<.52),d-.010*ss(.028,.018,np.abs(pb(x,y)-.014)),d); d=np.where(x>.3,bulto(d,y-1.045,.016,.009),d); d=np.where((z>.8)&(y<1.02)&(y>.45),d-.016*ss(.05,.0,x),d); d=np.where((z<.2),d-.009*ss(.026,.016,np.abs(vt(x,y)-.012)),d)
    d=np.maximum(d,-(c+.028)); d=np.maximum(d,-np.maximum(pb(x,y),.55-z)); d=np.maximum(d,-np.maximum(vl(z,y),.40-x)); d=np.maximum(d,-np.maximum(vt(x,y),z-.20)); e=esp(p); d=u(d,caja(e,(.640,.985,.30),(.016,.013,.050),.006),.003); return u(d,cil(e,(.42,.92,1.03),(.440,.92,1.118),.040,.008),.004)
def pinta(p,n):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; c,g=chapa(p,n,AMA,.45,.26,.43,3,.32,1.0); de=cab(p)<-.016; c=np.where(de[...,None],AM2*.62,c); g=np.where(de,.12,g); la=(x>.40)&(z<1.0); c,g=mezcla(c,g,la*ss(.028,.021,np.abs(vl(z,y)-.006))*(~de),NEG,.22); c,g=mezcla(c,g,(z>.62)*(x<.52)*ss(.030,.022,np.abs(pb(x,y)-.006))*(~de),NEG,.22); c,g=mezcla(c,g,(z<.2)*ss(.028,.021,np.abs(vt(x,y)-.006))*(~de),NEG,.22); c,g=mezcla(c,g,la*ss(.008,.003,np.abs(pu(z,y))),C(54,38,14),.08); c,g=mezcla(c,g,la*ss(.04,.0,np.abs(pu(z,y)))*ss(.60,.72,fbm(p,16,4))*.6,C(120,70,30),.05)
    rx=np.where(p[...,0]>0,-z,z); sg=np.where(p[...,0]>0,-1,1); c,g=mezcla(c,g,la*rotulo(rx,y,'Granja',.070,sg*-.0+sg*.56,.890,fuente=SER),C(40,34,28),.3); c,g=mezcla(c,g,la*rotulo(rx,y,'La Clueca',.082,sg*.56,.800,fuente=SER),C(150,30,24),.3); c,g=mezcla(c,g,la*rotulo(rx,y,'8',.075,sg*.56,.700,fuente=SER),C(40,34,28),.3); c,g=mezcla(c,g,la*ss(.003,.0,np.abs(caja2(rx-sg*.36,y-.52,.055,.045,.004)))+la*ss(.003,.0,np.abs(y-.52))*(np.abs(rx-sg*.36)<.055),C(40,34,28),.3); c,g=mezcla(c,g,la*rotulo(rx,y,'T 540',.026,sg*.36,.543)+la*rotulo(rx,y,'C 390',.026,sg*.36,.497),C(40,34,28),.3)
    e=esp(p); c,g=mezcla(c,g,cil(e,(.42,.92,1.03),(.440,.92,1.118),.040,.008)<.004,C(236,124,24),.47); return mezcla(c,g,caja(e,(.640,.985,.30),(.016,.013,.050),.006)<.003,C(186,186,184),.85)
SER='/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf'
BZ0,BZ1,BW,BY=-1.62,.06,.64,.66
def bat(p,f=True):
    """caja de laterales bajos con sus cartelas, bisagras y cierres"""
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; q=caja2(x,z-(BZ0+BZ1)/2,BW,(BZ1-BZ0)/2,.012); d=np.maximum(np.maximum(np.abs(q+.012)-.013,np.abs(y-BY-.115)-.115),-9); d=np.minimum(d,np.maximum(q,np.abs(y-BY)-.018))
    if f:
        d=np.where((x>.6)&(y>BY+.02),bulto(d,np.where(np.abs(z+.78)<.80,np.minimum(np.abs(rep(z+.78,.40)),9.),9.),.016,.008),d); d=np.where(y>BY+.19,d-.007*ss(.025,.015,np.abs(y-BY-.222)),d); d=np.where((z<BZ0+.03)&(y>BY+.02),surco(d,caja2(x,y-BY-.115,.57,.075,.02),.006,.007),d)
    e=esp(p); 
    for zz in(BZ0+.0,): d=np.minimum(d,caja(e,(BW+.004,BY+.14,zz+.05),(.018,.030,.045),.006))
    return d
def pinta_bat(p,n): x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; c,g=chapa(p,n,AMA,.55,.42,.40,7,.55,1.0); q=caja2(x,z-(BZ0+BZ1)/2,BW,(BZ1-BZ0)/2,.012); de=(q<-.018)&(y>BY); m=lleno(p,C(150,118,74),.05); c=np.where(de[...,None]&(n[...,1]>.5)[...,None],m[0]*(.7+.6*fbm(p*V(14,1,1.2),4,3))[...,None],c); g=np.where(de&(n[...,1]>.5),.05,g); return mezcla(c,g,ss(.05,.0,np.abs(y-BY-.02))*ss(.45,.62,fbm(p,10,3))*.8,C(116,70,38),.05)
def bajos(p):
    e=esp(p); d=caja(e,(.25,.56,-.70),(.03,.045,.95),.01); d=np.minimum(d,cadena(e,[(.20,.42,.08,.05),(.42,.36,-.50,.045),(.50,.30,-.86,.05)],.02)); d=np.minimum(d,cil(e,(-.2,.40,-.40),(.2,.40,-.40),.14,.03)); d=np.minimum(d,cil(p,(-.54,RR,ZR),(.54,RR,ZR),.032)); d=np.minimum(d,elip(p,(0,RR,ZR),(.10,.11,.12))); d=np.minimum(d,cil(e,(.42,.34,-.80),(.42,.60,-.76),.034)); d=np.minimum(d,cadena(p,[(.18,.32,-.45,.022),(.28,.26,-.90,.022),(.28,.26,-1.12,.024)],.01)); return np.minimum(d,cil(p,(.28,.26,-1.10),(.28,.26,-1.46),.055,.015))
def alas(p,f=True):
    x=np.abs(p[...,0]);y=p[...,1]-RR;z=p[...,2]-ZR; r=np.sqrt(y*y+z*z); s=y_(np.abs(r-.365)-.010,np.abs(x-VIA)-.120,.012); s=y_(s,.05-y-.14*ss(0,-.35,z)*0,.02); la=y_(y_(np.abs(x-VIA-.112)-.009,r-.368,.01),.300-r,.004); la=y_(la,.05-y,.02); d=u(s,la,.02); return bulto(d,np.where(x>VIA+.09,r-.350,9.),.012,.007) if f else d
def pilotos(p):
    e=esp(p); d=np.minimum(cil(e,(.50,.60,BZ0-.03),(.50,.60,BZ0+.03),.045,.01),caja(p,(0,.60,BZ0-.02),(.15,.055,.008),.004)); return np.minimum(d,caja(e,(.60,.42,ZR-.40),(.085,.10,.010),.004))
def p_pil(p,n): e=esp(p); y=p[...,1]; c,g=lleno(p,NEG,.2); c,g=mezcla(c,g,np.hypot(e[...,0]-.50,y-.60)<.047,C(184,24,18),.46); m=np.abs(p[...,0])<.16; c,g=mezcla(c,g,m,C(232,232,222),.3); return mezcla(c,g,m*rotulo(-p[...,0],y,'CK 0008',.048,0,.60),NEG,.2)
def ala_d(p,f=True):
    """guardabarros de delante con el faro montado encima; origen en el centro de la rueda"""
    x=np.abs(p[...,0]);y,z=p[...,1],p[...,2]; r=np.sqrt(y*y+(z-.02)**2); R=.350; s=np.abs(np.sqrt((np.maximum(x-.030,0)*.9)**2+np.maximum(r-R+.105,0)**2)-.105)-.009; s=y_(s,.02-y-.16*ss(.05,.38,z),.015); s=y_(s,(.10-r)); d=s
    if f: d=bulto(d,np.where(x>.085,y-.045+.16*ss(.05,.38,z)*1.,9.),.012,.006); d=np.where(x<.05,d-.010*ss(.03,.0,x)*(r>R-.03),d)
    a,b,k=faro(p,(0,.335,.325),(0,-.02,1),.088,.16); return np.minimum(u(d,a,.03),np.minimum(b,k))
def p_ala(p,n): a,b,k=faro(p,(0,.335,.325),(0,-.02,1),.088,.16); c,g=chapa(p,n,AMA,.35,.30,.43,6,-.2,.2); m=metal(p,n,(206,206,204),.95,2,.15); l=pinta_faro(p,(0,.335,.325),(0,-.02,1),.088); i=(b<.003)&(b<k); c=np.where(i[...,None],m[0],c); g=np.where(i,m[1],g); j=(k<.003)&(k<=b)&(p[...,2]>.30); return np.where(j[...,None],l[0],c),np.where(j,l[1],g)
def horq(p): e=p; d=cadena(e,[(.115,0,0,.028),(.12,.16,-.05,.030),(.06,.40,-.09,.036),(0,.46,-.10,.045)],.02); d=np.minimum(d,cil(p,(.118,.02,.05),(.118,.24,.06),.030)); return np.minimum(d,cil(p,(-.10,0,0),(.12,0,0),.020))
# ---------------- la gallina
def gallina(p,f=True):
    e=esp(p);x=e[...,0];y=p[...,1];z=p[...,2]; d=elip(gira(p,'x',.20,(0,.20,-.02)),(0,.20,-.02),(.088,.092,.135)); d=u(d,elip(p,(0,.225,.075),(.066,.080,.070)),.05); d=u(d,caps(p,(0,.27,.095),(0,.335,.112),.040,.030),.035)
    co=gira(p,'x',.85,(0,.25,-.13)); d=u(d,elip(co,(0,.25,-.185),(.024+.030*0,.075,.085)),.035); al=elip(e,(.082,.205,-.035),(.022,.062,.100)); d=u(d,al,.010); d=u(d,elip(e,(.040,.105,.0),(.034,.055,.045)),.02)
    if f: q=p*V(1,1,.45); d=d-.0060*(fbm(q,46,3,3)-.45); d=np.where(x>.05,surco(d,rep(y+.35*z,.030)+9*(al>.012),.007,.0022),d)
    return np.minimum(d,np.minimum(caps(e,(.040,.075,.005),(.042,.012,.015),.0075),np.minimum(caps(e,(.042,.010,.015),(.042,.007,.062),.0065),np.minimum(caps(e,(.042,.010,.015),(.066,.007,.050),.006),caps(e,(.042,.010,.015),(.018,.007,.050),.006)))))
def p_gall(p,n): c,g=lleno(p,C(246,240,230),.12); a=fbm(p*V(1,1,.45),46,3,3); c=c*(.66+.55*a)[...,None]; z=p[...,2];y=p[...,1]; c,g=mezcla(c,g,ss(-.14,-.21,z)*.55,C(70,54,44),.15); c,g=mezcla(c,g,ss(.26,.31,y)*(z>.02)*.35,C(190,130,70),.15); return mezcla(c,g,(y<.082),C(226,166,60),.25)
def cabeza_g(p,f=True):
    """origen en la base de la cabeza"""
    e=esp(p); d=elip(p,(0,.030,.012),(.027,.030,.034)); d=u(d,caps(p,(0,-.035,-.012),(0,.02,.0),.030,.026),.015); pi=np.maximum(caps(p,(0,.024,.038),(0,.015,.066),.0115,.002),-9); cr=9.
    for z0,h,r in((.030,.062,.010),(.012,.074,.013),(-.008,.072,.013),(-.028,.058,.011)): cr=np.minimum(cr,elip(p,(0,h,z0),(.0055,r*1.5,r)))
    cr=u(cr,elip(p,(0,.052,.0),(.006,.012,.036)),.008); ba=elip(e,(.010,-.006,.034),(.006,.018,.010)); oj=bola(e,(.0235,.034,.022),.0058); return d,pi,np.minimum(cr,ba),oj
def p_cab(p,n):
    d=np.stack(cabeza_g(p)); i=np.argmin(d,0); c,g=lleno(p,C(248,240,228),.12); c=c*(.72+.45*fbm(p,90,3,2))[...,None]; e=esp(p); c,g=mezcla(c,g,elip(e,(.022,.030,.024),(.012,.015,.017))<.002,C(206,44,36),.2); c=np.where((i==1)[...,None],C(230,176,70),c); c=np.where((i==2)[...,None],C(206,26,28),c); g=np.where(i==2,.3,g); o=np.where((np.hypot(p[...,1]-.034,p[...,2]-.0225)<.0034)[...,None],C(8,8,8),C(236,140,30)); return np.where((i==3)[...,None],o,c),np.where(i==3,.48,g)
if __name__=='__main__':
    import sys
    if 'solo' not in sys.argv:
        v=Vehiculo('gallina',1.42,512); v.pon('cuerpo',lambda p:gallina(p,False),(-.12,-.005,-.30),(.12,.39,.17),.0065,900,p_gall,gallina,1.,ao=.04); v.pon('cabeza',lambda p:np.minimum.reduce(cabeza_g(p)),(-.045,-.075,-.05),(.045,.105,.075),.0034,620,p_cab,None,1.6,ao=.015); v.guarda(lejos=260)
    E=1.42; v=Vehiculo('jaula',E,1408); f0=lambda f:(lambda p:f(p,False)); T=lambda pts,r,c=(.44,.45,.46),g=.6,l=6:v.tubo('caja',pts,r,c,g,l)
    v.pon('caja',f0(cabina),(-.72,.27,.08),(.72,1.82,1.22),.0125,6400,pinta,cabina,1.2,dentro=lambda p:cab(p)<-.014,ao=.09)
    v.pon('caja',f0(bat),(-.70,.62,BZ0-.05),(.70,.93,BZ1+.04),.0115,1700,pinta_bat,bat,.95)
    v.pon('caja',f0(alas),(-.76,.30,ZR-.40),(.76,.70,ZR+.40),.0085,1500,lambda p,n:chapa(p,n,AMA,.6,.45,.4,5,.2,.8),alas,.8)
    v.pon('caja',bajos,(-.62,.18,-1.70),(.62,.66,.30),.012,1700,lambda p,n:chapa(p,n,C(54,48,40),.7,.7,.2,3,.1,.6),None,.45)
    v.pon('caja',pilotos,(-.72,.30,BZ0-.06),(.72,.68,ZR-.36),.009,400,p_pil,None,.9,ao=.03)
    # la jaula: bastidor de tubo y malla romboidal
    Y0,Y1=BY+.24,1.62; X=BW-.02; Z0,Z1=BZ0+.02,BZ1-.03
    for x in(X,-X):
        T([(x,Y0-.03,Z0),(x,Y1-.05,Z0),(x,Y1,Z0+.05),(x,Y1,Z1-.05),(x,Y1-.05,Z1),(x,Y0-.03,Z1)],.014,l=7); T([(x,Y0,Z0),(x,Y0,Z1)],.010); T([(x,Y0,(Z0+Z1)/2),(x,Y1,(Z0+Z1)/2)],.011)
    for z in(Z0,Z1): T([(-X,Y1-.015,z),(X,Y1-.015,z)],.013,l=7); T([(-X,Y0,z),(X,Y0,z)],.010)
    T([(0,Y0,Z0),(0,Y1-.015,Z0)],.011); T([(-X,Y1,(Z0+Z1)/2),(X,Y1,(Z0+Z1)/2)],.011)
    H=lambda a,b:v.tubo('caja',[a,b],.0034,(.56,.57,.58),.75,3,False)
    def romb(f,L,H_,paso=.085):          # f(u, w) → punto; diagonales a 45° recortadas al marco
        for s in(1,-1):
            for k in np.arange(-H_,L+H_,paso):
                a=max(0.,-k) if s>0 else max(0.,k-L); b=min(H_,L-k) if s>0 else min(H_,k)
                if b-a>.02: H(f(k+s*a,a),f(k+s*b,b))
    LZ=Z1-Z0; HY=Y1-Y0
    for x in(X,-X): romb(lambda u_,w,x=x:(x,Y0+w,Z0+u_),LZ,HY)
    for z in(Z0,): romb(lambda u_,w,z=z:(-X+u_,Y0+w,z),2*X,HY)
    romb(lambda u_,w:(-X+w,Y1,Z0+u_),LZ,2*X,.115)
    # paja en el suelo y la cinta con el candado
    v.pon('caja',lambda p:caja(p,(0,BY+.045,-.78),(.60,.020+.012,.80),.01)-.030*(fbm(p*V(1,1,1),14,3,2)-.5),(-.62,BY-.02,-1.62),(.62,BY+.12,.06),.017,500,lambda p,n:(lambda a:(C(214,176,88)*(.55+.8*a)[...,None],np.full(len(p),.08,F)))(fbm(p*V(1,1,.25),60,4,2)),None,.6)
    # cristales, espejos, manillar, asiento y el granjero
    cristal(v,'cristal',cab,'z',(-.49,.49),(1.14,1.60),pb,10); cristal(v,'cristal',cab,'z',(-.33,.33),(1.20,1.49),vt,5,sentido=-1)
    for s in(1,-1):
        cristal(v,'cristal',cab,'x',(.24,.88),(1.09,1.56),vl,8,sentido=s); T([(s*.60,1.06,.92),(s*.72,1.12,.96),(s*.74,1.22,.95)],.008,(.1,.1,.1),.3); v.pon('caja',lambda p,s=s:np.maximum(elip(p,(s*.75,1.27,.95),(.060,.060,.024)),-(p[...,2]-.945)),(s*.75-.08,1.19,.90),(s*.75+.08,1.35,.99),.008,150,lambda p,n:mezcla(*lleno(p,NEG,.35),p[...,2]<.949,C(204,212,216),.96),None,.8,ao=.02)
    T([(.0,1.56,.80),(.10,1.34,.955),(.20,1.22,1.01)],[.007,.006,.004],(.06,.06,.06),.2,4)
    def den(p):
        d=caja(p,(0,.62,.38),(.48,.09,.16),.04); d=np.minimum(d,caja(gira(p,'x',-.10,(0,.9,.24)),(0,.92,.245),(.46,.19,.04),.035)); d=np.minimum(d,caja(p,(0,.40,.58),(.48,.018,.32),.005)); d=np.minimum(d,caps(p,(0,.40,.92),(0,.95,.80),.030)); d=np.minimum(d,cadena(p,[(-.28,.99,.70,.013),(-.12,.98,.78,.013),(.12,.98,.78,.013),(.28,.99,.70,.013)],.01)); d=np.minimum(d,caps(p,(-.30,.99,.69),(-.21,.985,.735),.020)); d=np.minimum(d,caps(p,(.30,.99,.69),(.21,.985,.735),.020)); return np.minimum(d,caja(p,(0,1.04,.95),(.36,.045,.05),.03))
    v.pon('caja',den,(-.52,.36,.16),(.52,1.14,1.02),.0125,900,lambda p,n:mezcla(*cuero(p,n,(64,54,42),4),(p[...,1]<.44),C(70,64,54),.05),None,.5)
    MU,BA=manos_manillar((0,.988,.712),.020,(0,1,.5),.255); J,cab_=sentado(0,.760,.345,MU,[(.15,.50,.78),(-.15,.50,.78)],echado=.02,barra=BA,muslo=.42,pierna=.36,abre=.05,codo=(1.,-.9,-.1)); J['rb']=.020
    def paja(q,f=True):
        d=elip(q,(0,.080,-.006),(.098,.088,.112)); d=np.maximum(d,.060-q[...,1]); r=np.sqrt(q[...,0]**2+(q[...,2]+.006)**2); al=np.maximum(np.abs(q[...,1]-.062-.035*np.sin(np.arctan2(q[...,0],q[...,2])*3+1)*ss(.12,.19,r))-.0055,r-.188); d=u(d,al,.008); return d-(.0025*np.sin(r*520)*(q[...,1]<.1)+.0025*np.sin(q[...,1]*520)*(q[...,1]>=.1)*.6 if f else 0)
    def p_paja(q,n): c,g=lleno(q,C(216,184,112),.12); a=np.arctan2(q[...,0],q[...,2]); c=c*(.74+.30*np.abs(np.sin(a*46))+.16*fbm(q,40,3))[...,None]; return mezcla(c,g,(np.abs(q[...,1]-.080)<.013)&(np.hypot(q[...,0],q[...,2])<.122),C(150,34,28),.1)
    def cuadros(q,n,c,g): a=(np.abs(rep(q[...,0],.058))<.013); b=(np.abs(rep(q[...,1],.058))<.013); return mezcla(c,g,a*.55+b*.55,C(28,40,70))
    ca=Cara(.86,(206,146,112),(206,200,192),calvo=.6,barba=.7,sonrisa=1.,dientes=.6,cejas=1.4)
    civil(v,'granjero','cabeza',J,cab_,ca,C(176,44,38),C(62,82,122),(74,56,40),mas=[(paja,p_paja)],manga=1.45,delantal=C(62,82,122),dibujo=cuadros,cuello=C(170,44,38),caras=3800,peso=.7,gordo=.8,ancho=1.04,hi=(.20,.19,.20))
    v.pon('delante',f0(ala_d),(-.15,-.20,-.38),(.15,.48,.44),.0078,1500,p_ala,ala_d,1.1,ao=.05); v.pon('delante',horq,(-.13,-.07,-.18),(.17,.54,.14),.010,420,lambda p,n:chapa(p,n,C(60,52,42),.6,.6,.25,3,-.2,.3),None,.6)
    pon_rueda(v,'rueda',RR,.130,.160,C(206,176,96),2600,1.2,agujeros=6)
    o=lambda c:(lambda q:q+np.array(c)*E); v.guarda(lejos=2600,poses={'cabeza':o(cab_),'delante':o((0,RR,ZD)),'rueda':[o(c) for c in((0,RR,ZD),(VIA,RR,ZR),(-VIA,RR,ZR))]}); print('cabeza',[round(a*E,4) for a in cab_])
