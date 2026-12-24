"""Dresina de inspección de vías: cajón amarillo con puertas correderas, techo blanco, faro giratorio, bocina y ruedas de tren"""
from persona import *
AM=C(204,140,22); W,Y0,Y1,ZL=.76,.44,1.76,1.12
def zf(y): return it(y,[.4,1.10,1.18,1.8],[1.12,1.12,1.11,1.02])
def cajon(p):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; f=zf(y); d=caja2(x,z-(f-ZL)/2,W,(f+ZL)/2,.055); return y_(y_(d,y-Y1,.02),Y0-y,.01)
def rr(a,b,ca,cb,ha,hb,r=.06): return caja2(a-ca,b-cb,ha,hb,r)
def vf(x,y): return rr(np.abs(x),y,.365,1.425,.285,.235,.07)       # las dos de delante
def vd(z,y): return rr(z,y,.415,1.425,.205,.225,.07)            # la de la puerta
def vt(z,y): return rr(z,y,-.80,1.425,.205,.225,.07)              # la fija
def va(x,y): return rr(np.abs(x),y,.36,1.425,.25,.215,.07)         # atrás
def hu(z,y): return rr(z,y,-.17,1.12,.315,.60,.03)            # hueco de la puerta
def puerta(p):
    e=esp(p); return caja(e,(W+.022,1.085,.415),(.016,.615,.330),.014)
def caja_(p,fino=True):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; c=cajon(p); d=np.maximum(c,-(c+.028)); la=x>W-.06; d=res(d,np.where(la,hu(z,y),9.),.006); d=res(d,np.where(la,np.minimum(vd(z,y),vt(z,y)),9.),.004); d=res(d,np.where((z>.8)&(x<W-.06),vf(x,y),9.),.004); d=res(d,np.where((z<-.9)&(x<W-.06),va(x,y),9.),.004)
    if fino:
        g=np.where(la,np.abs(vt(z,y)),np.where(z>.8,np.abs(vf(x,y)),np.where(z<-.9,np.abs(va(x,y)),9.))); d=d-.009*ss(.026,.016,g); d=d-.008*ss(.030,.022,np.abs(y-.50))*(c>-.01)
        for a,b in((.62,1.10),(-.62,1.10)): pass
        q=esp(p); ys=np.where(la|(np.abs(z)>.9),1.,0.); r=np.sqrt(rep(y-.56,.145)**2+np.where(la,np.minimum(np.abs(z+1.03),np.abs(z+.53)),9.)**2)-.009; d=np.where((r<.02)&(c>-.012),u(d,r,.003),d)
        d=np.where((z>.9),surco(d,rr(x,y,.0,.86,.20,.17,.02),.006,.006),d)
    return d
def pinta_caja(p,n):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; c,g=chapa(p,n,AM,.38,.26,.42,3,.40,1.0); den=cajon(p)<-.016; c=np.where(den[...,None],c*.72,c); la=x>W-.06; k=np.where(la,np.minimum(np.abs(vt(z,y)),9),np.where(z>.8,np.abs(vf(x,y)),np.where(z<-.9,np.abs(va(x,y)),9.))); c,g=mezcla(c,g,ss(.022,.018,k),C(24,24,24),.22); c,g=mezcla(c,g,ss(.045,.018,k)*ss(.5,.7,fbm(p,14,4))*.5,C(110,70,34),.1)
    # rejilla del radiador
    ra=(z>1.0)&(rr(x,y,0,.80,.17,.115,.01)<0); m=(np.abs(rep(p[...,0],.012))<.0022)|(np.abs(rep(y,.012))<.0022); c,g=mezcla(c,g,ra,C(26,34,30),.1); c,g=mezcla(c,g,ra&m,C(112,124,116),.5)
    rx=p[...,0]; fr=z>1.0; c,g=mezcla(c,g,fr*rotulo(rx,y,'V.O. 224',.052,.42,1.02),C(28,26,24),.2); c,g=mezcla(c,g,fr*rotulo(rx,y,'La Manchega',.062,-.42,1.085,fuente='/usr/share/fonts/truetype/dejavu/DejaVuSerif-BoldItalic.ttf'),C(28,26,24),.2)
    # redondel inventado del ferrocarril, en el panel de atrás
    s=np.where(p[...,0]>0,1,-1); a=(z+.80)*-s; b=y-.86; r=np.sqrt(a*a+b*b); lo=la&(p[...,1]<1.15); c,g=mezcla(c,g,lo*ss(.152,.148,r),C(232,228,214),.3); c,g=mezcla(c,g,lo*ss(.138,.134,r),C(178,30,28),.35); c,g=mezcla(c,g,lo*(ss(.128,.125,r)*ss(.118,.121,r)),C(232,228,214),.3)
    for t,yy,al in(('FERROCARRIL',.048,.030),('DEL',.004,.034),('ESPARTO',-.044,.038)): c,g=mezcla(c,g,lo*rotulo(a,b,t,al,0,yy),C(236,232,220),.3)
    return c,g
def puertas(p,fino=True):
    e=esp(p); y,z=p[...,1],p[...,2]; d=puerta(p); d=res(d,vd(z,y),.004)
    if fino: d=d-.007*ss(.026,.016,np.abs(vd(z,y))); d=d-.006*ss(.020,.014,np.abs(y-1.115)); d=bulto(d,np.abs(caja2(z-.415,y-1.085,.330,.615,.01))-.010,.010,.004)
    d=np.minimum(d,cadena(e,[(W+.035,1.03,.135,.008),(W+.065,1.03,.135,.008),(W+.065,.92,.135,.008),(W+.035,.92,.135,.008)],.004)); return np.minimum(d,caja(e,(W+.022,1.725,.08),(.022,.014,.72),.006))
def pinta_pu(p,n): y,z=p[...,1],p[...,2]; c,g=chapa(p,n,AM*V(.98,.97,.95),.42,.30,.40,8,.45,1.1); k=np.abs(vd(z,y)); c,g=mezcla(c,g,ss(.022,.018,k),C(24,24,24),.22); return mezcla(c,g,(np.abs(p[...,0])>W+.045)&(np.abs(z-.135)<.02),C(60,58,54),.6)
def techo(p,fino=True):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; d=caja2(x,z+.035,W+.045,ZL+.045,.09); d=y_(y_(d,y-(1.865-.035*(x/.8)**2),.03),1.765-y,.012)
    if fino: d=surco(d,np.where(y>1.8,np.abs(rep(z,.60)),9.),.006,.004)
    return np.minimum(d,caja(p,(.235,1.90,.68),(.07,.045,.025),.01))
def bocina(p,fino=True):
    d=np.minimum(cil(p,(-.20,1.82,.70),(-.20,1.90,.70),.075,.01),cil(p,(-.20,1.89,.70),(-.20,2.02,.70),.060,.035))
    for dx,l in((.18,.36),(.29,.28)): t=np.clip((p[...,2]-.60)/l,0,1); r=.016+.048*t**2.6; q=np.sqrt((p[...,0]-dx)**2+(p[...,1]-1.965)**2); d=np.minimum(d,np.maximum(np.where(t>.5,np.abs(q-r)-.006,q-r-.006),np.abs(p[...,2]-.60-l/2)-l/2))
    return d
def pinta_bo(p,n): c,g=metal(p,n,(204,204,202),.93,3,.1); k=p[...,0]<-.05; c,g=mezcla(c,g,k,C(60,60,60),.3); k=k&(p[...,1]>1.905); return mezcla(c,g,k,C(240,112,14)*V(1,1,1),.47)
def pinta_te(p,n):
    c,g=chapa(p,n,C(206,206,198),.45,.10,.30,6,-3,-2); y=p[...,1]; a=lon((p-V(-.20,0,.70))*V(1,0,1)); c,g=mezcla(c,g,(a<.066)&(y>1.905),C(240,116,16),.47); c,g=mezcla(c,g,(a<.066)&(y>1.905)&(np.abs(rep(p[...,1],.02))<.003),C(180,70,8),.4); m=metal(p,n,(198,198,196),.9,3); k=(p[...,0]>.13)&(p[...,0]<.36)&(y>1.87)&(p[...,2]>.6); return np.where(k[...,None],m[0],c),np.where(k,m[1],g)
def bajos(p,fino=True):
    e=esp(p); d=caja(e,(W-.05,.385,0),(.03,.055,1.10),.008); d=np.minimum(d,caja(p,(0,.42,0),(W-.03,.022,1.08),.006)); d=np.minimum(d,caja(p,(0,.32,1.12),(W-.02,.035,.03),.01)); d=np.minimum(d,caja(p,(0,.32,-1.12),(W-.02,.035,.03),.01))
    for z in(.58,-.58): d=np.minimum(d,cil(p,(-.75,.215,z),(.75,.215,z),.032)); d=np.minimum(d,caja(e,(W-.055,.27,z),(.035,.085,.055),.01)); d=np.minimum(d,cadena(e,[(W-.05,.30,z-.24,.012),(W-.05,.345,z,.012),(W-.05,.30,z+.24,.012)],.01))
    d=np.minimum(d,caja(e,(W+.02,.155,0),(.055,.010,.20),.005)); 
    for z in(.17,-.17): d=np.minimum(d,caps(e,(W-.02,.38,z),(W-.01,.16,z),.012))
    d=np.minimum(d,caja(p,(0,.30,0),(.30,.10,.42),.03)); d=np.minimum(d,cil(p,(-.30,.27,-.60),(-.30,.27,-1.12),.045,.01)); d=np.minimum(d,caja(e,(.64,.20,1.05),(.05,.09,.04),.01)); return d
def pinta_ba(p,n):
    c,g=chapa(p,n,AM*V(.85,.82,.8),.7,.5,.28,5,.1,.6); x=np.abs(p[...,0]); k=(np.abs(p[...,1]-.215)<.034)|((x<.5)&(p[...,1]<.40)); return mezcla(c,g,k,C(44,38,34),.12)
RV=.215
def rueda(p,fino=True):
    x=p[...,0]; r=np.sqrt(p[...,1]**2+p[...,2]**2); a=np.arctan2(p[...,2],p[...,1]); d=np.maximum(np.abs(x)-.052,np.maximum(r-RV,(RV-.032)-r)); d=u(d,np.maximum(np.abs(x+.045)-.012,np.maximum(r-RV-.028,(RV-.03)-r)),.004); pl=np.maximum(np.abs(x-.004-.018*np.cos(r/RV*2.6))-.009,r-RV+.02); pl=res(pl,np.maximum(np.abs(ang(a,8)*r)-.030,np.abs(r-.118)-.036),.012); d=np.minimum(d,pl); d=u(d,cil(p,(-.05,0,0),(.066,0,0),.046,.01),.012)
    for k in range(5): t=math.tau*k/5; d=np.minimum(d,cil(p,(.0,math.cos(t)*.030,math.sin(t)*.030),(.074,math.cos(t)*.030,math.sin(t)*.030),.0065,.002))
    return d
def pinta_ru(p,n): r=np.sqrt(p[...,1]**2+p[...,2]**2); c,g=lleno(p,C(40,38,36),.20); a=fbm(p,14,3); c,g=mezcla(c,g,ss(.5,.7,a)*.7,C(104,68,44),.06); return mezcla(c,g,(r>RV-.012)*(np.abs(p[...,0])<.052),C(176,172,166),.86)
FA=[((.52,.62,1.175),(.05,-.05,1),.075),((-.52,.62,1.175),(-.05,-.05,1),.075),((-.02,1.20,1.165),(0,-.05,1),.055)]
def faros(p,fino=True): return np.minimum.reduce([np.minimum(np.minimum(*faro(p,c,d,r,r*1.3)[:2]),faro(p,c,d,r,r*1.3)[2]) for c,d,r in FA]+[caja(esp(p),(.60,.66,-1.13),(.05,.035,.02),.01)])
def pinta_fa(p,n):
    c,g=lleno(p,C(36,36,36),.35); 
    for q,d,r in FA: a,b,k=faro(p,q,d,r,r*1.3); m=(k<b)&(k<a)&(k<.01); l=pinta_faro(p,q,d,r); c=np.where(m[...,None],l[0],c); g=np.where(m,l[1],g); g=np.where((b<a)&(b<k)&(b<.01),.85,g); c=np.where(((b<a)&(b<k)&(b<.01))[...,None],C(180,180,180),c)
    return mezcla(c,g,p[...,2]<-1,C(176,24,18),.46)
def interior(p,fino=True):
    e=esp(p); d=caja(p,(0,.62,-.02),(.24,.20,.98),.03); d=np.minimum(d,caja(e,(.50,.74,-.72),(.20,.055,.28),.04)); d=np.minimum(d,caja(e,(.50,.62,-.72),(.17,.10,.25),.01)); d=np.minimum(d,caja(e,(.50,1.06,-1.03),(.19,.20,.04),.03)); d=np.minimum(d,caja(e,(.48,.74,.42),(.19,.055,.20),.04)); d=np.minimum(d,caja(e,(.48,.62,.42),(.05,.12,.06),.01)); d=np.minimum(d,caja(e,(.48,1.02,.24),(.18,.19,.035),.03)); d=np.minimum(d,caja(p,(0,1.0,1.03),(.62,.10,.07),.02)); d=np.minimum(d,caps(p,(.12,.80,.62),(.12,1.02,.66),.012)); d=np.minimum(d,bola(p,(.12,1.03,.66),.026))
    d=np.minimum(d,caja(p,(.08,.875,-.30),(.13,.055,.17),.02)); d=np.minimum(d,cil(p,(-.12,.83,-.42),(-.12,.98,-.42),.075,.008)); return d
def pinta_in(p,n): c,g=chapa(p,n,AM*V(.7,.68,.66),.5,.2,.2,2,.3,.8); x=np.abs(p[...,0]); y=p[...,1]; a=(x>.29)&(y>.69); q=cuero(p,n,(98,48,32),4); c=np.where(a[...,None],q[0],c); g=np.where(a,q[1],g); c,g=mezcla(c,g,(p[...,2]>.94),C(48,50,48),.2); c,g=mezcla(c,g,(x<.24)&(y>.825)&(p[...,2]<-.10)&(p[...,0]>0),C(52,72,52),.2); return mezcla(c,g,(p[...,0]<0)&(y>.825)&(p[...,2]<-.33)&(p[...,2]>-.51),C(38,74,140),.4)
if __name__=='__main__':
    E=1.36; v=Vehiculo('dresina',E,1280); f0=lambda f:(lambda p:f(p,False))
    v.pon('caja',f0(caja_),(-.84,.38,-1.20),(.84,1.82,1.20),.0125,5600,pinta_caja,caja_,1.05,sombra=f0(caja_),dentro=lambda p:cajon(p)<-.016,ao=.10)
    v.pon('caja',f0(puertas),(-.88,.44,-.68),(.88,1.76,.84),.0095,1900,pinta_pu,puertas,.95)
    v.pon('caja',f0(techo),(-.84,1.74,-1.24),(.84,2.06,1.18),.0125,1900,pinta_te,techo,.75)
    v.pon('caja',f0(bocina),(-.30,1.80,.56),(.38,2.06,1.0),.0068,1100,pinta_bo,None,1.0,ao=.03)
    v.pon('caja',f0(bajos),(-.86,.10,-1.18),(.86,.46,1.18),.0125,2600,pinta_ba,None,.55)
    v.pon('caja',f0(faros),(-.70,.50,-1.18),(.70,1.30,1.24),.0075,1100,pinta_fa,None,1.,ao=.03)
    v.pon('caja',f0(interior),(-.72,.44,-1.09),(.72,1.28,1.12),.013,1700,pinta_in,None,.6)
    v.pon('rueda',f0(rueda),(-.08,-.26,-.26),(.09,.26,.26),.0085,1900,pinta_ru,rueda,1.1,ao=.04)
    T=lambda pts,r,c=(.10,.10,.10),g=.3,l=6:v.tubo('caja',pts,r,c,g,l); YE=(.84,.63,.16)
    for l in(1,-1): T(curva([(l*.30,.47,1.14),(l*.42,.49,1.24),(l*.70,.51,1.24),(l*.74,.50,1.10)],4),.018,YE,.42,7); T([(l*.66,.28,1.13),(l*.66,.50,1.24)],.015,YE,.42)
    T([(-.30,.485,1.17),(.30,.485,1.17)],.018,YE,.42,7); T([(-.20,1.12,1.16),(.34,1.13,1.16)],.013,(.06,.06,.06),.3); T([(-.20,1.12,1.11),(-.20,1.12,1.16)],.013); T([(.34,1.13,1.11),(.34,1.13,1.16)],.013)
    for a in((-.52,1.19,1.13,-.36,1.55,1.075),(.20,1.19,1.13,.36,1.55,1.075)): T([a[:3],a[3:]],.007,(.62,.62,.62),.8,5); T([(a[3]-.01,1.30,1.115),(a[3]+.03,1.62,1.062)],.008)
    for l in(1,-1): T([(l*.72,1.27,1.09),(l*.86,1.31,1.13)],.008); v.pon('caja',lambda p,l=l:caja(p,(l*.875,1.27,1.13),(.055,.095,.012),.01),(l*.875-.08,1.15,1.09),(l*.875+.08,1.39,1.17),.009,120,lambda p,n:mezcla(*lleno(p,C(30,30,30),.3),p[...,2]<1.122,C(190,198,202),.95),None,.7,ao=.02)
    T([(-.38,1.86,.52),(-.40,2.62,.46)],[.005,.002],(.08,.08,.08),.3,4); T(curva([(-.28,.72,1.12),(-.30,.60,1.20),(-.34,.46,1.16)],4),.012); T(curva([(.28,.92,1.12),(.33,.80,1.17),(.30,.56,1.14)],4),.010,(.35,.30,.12),.5)
    fr=lambda p:cajon(p)
    cristal(v,'cristal',fr,'z',(.06,.67),(1.17,1.68),vf,5); cristal(v,'cristal',fr,'z',(-.67,-.06),(1.17,1.68),vf,5)
    for s in(1,-1): cristal(v,'cristal',fr,'z',(s*.36-.27,s*.36+.27),(1.19,1.66),va,4,desde=1.4,sentido=-1); cristal(v,'cristal',fr,'x',(-1.03,-.57),(1.18,1.67),vt,4,sentido=s); cristal(v,'cristal',puerta,'x',(.19,.64),(1.18,1.67),vd,4,hunde=.012,sentido=s)
    J=dict(pel=(-.46,.865,.40),pec=(-.46,1.16,.41),cue=(-.46,1.34,.44),mira=(0,-.02,1),ho=[(-.275,1.29,.42),(-.645,1.29,.42)],co=[(-.215,1.06,.52),(-.690,1.08,.50)],mu=[(-.27,1.02,.735),(-.60,1.03,.735)],ca=[(-.375,.86,.45),(-.545,.86,.45)],ro=[(-.35,.86,.82),(-.57,.86,.82)],to=[(-.35,.535,.90),(-.57,.535,.90)],pie=[(0,-.05,1),(0,-.05,1)],man=[((.05,-.02,1),(0,-1,0),.5,.08),((.05,-.02,1),(0,-1,0),.5,.08)])
    obrero(v,'obrero','cabeza',J,(-.46,1.505,.475),caras=4600,peso=.62)
    o=lambda c:(lambda q:q+np.array(c)*E); v.guarda(lejos=1900,poses={'rueda':[lambda q,c=c:q*np.array([c[0],1,c[0]])+np.array([c[0]*.72,RV,c[1]])*E for c in((1,.58),(-1,.58),(1,-.58),(-1,-.58))],'cabeza':o((-.46,1.505,.475))})
