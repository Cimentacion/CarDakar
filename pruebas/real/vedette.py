"""Vedette de Las Vegas (diseño propio): cuerpo de lentejuelas verde esmeralda con dibujo art déco en oro, guantes largos, flecos de cristal, tiara de sol y plumas.
Va por piezas para bailar: cada una con su cero en la articulación y colgando hacia −y. Metros reales; el juego la agranda."""
from persona import *
PI_=(206,150,118); SK=C(*PI_); ORO=C(236,186,84); ESM=C(6,104,66)
car=Cara(.44,PI_,(116,44,20),sonrisa=1.0,mujer=1,labios=(186,20,34),ojos=1.24,iris=(38,112,84),cejas=.95,calvo=1.,sombra=(20,120,84),dientes=.9)
def lente(p,f=135.,amp=.0011):
    """lentejuelas: plaquitas inclinadas cada una a su aire. devuelve (relieve, destello 0..1)"""
    q=p*F(f); i=np.floor(q); w=q-i-.5; h=ruido(i*3.17+.5,1.,3); h2=ruido(i*5.31+.5,1.,8); h3=ruido(i*2.11+.5,1.,5); return F(amp)*((h-.5)*w[...,0]+(h2-.5)*w[...,1]+(h3-.5)*w[...,2])*2.2, h
# ---- torso: cero en la cintura
def carne_t(p):
    e=esp(p); d=elip(p,(0,.245,-.004),(.128,.165,.088)); d=u(d,elip(p,(0,.070,.002),(.108,.115,.080)),.06); d=u(d,elip(p,(0,-.035,-.002),(.128,.085,.092)),.05); d=u(d,caps(p,(-.128,.392,-.014),(.128,.392,-.014),.044),.055); d=u(d,elip(e,(.152,.385,-.014),(.052,.052,.050)),.03); d=u(d,cadena(p,[(0,.395,-.018,.054),(0,.455,-.016,.043),(0,.54,.0,.042)],.03),.035)
    d=u(d,elip(e,(.066,.262,.066),(.062,.064,.058)),.024); return d
def clav(p,d): e=esp(p); d=u(d,caps(e,(.022,.404,.032),(.120,.414,.004),.006),.022); return d
def escote(p): x=np.abs(p[...,0]); return np.where(p[...,2]>-.02,.302+.020*np.sin(np.clip(x/.125,0,1)*np.pi)-.050*np.exp(-(x/.020)**2),.245+.0*x)
def torso(p,f=True):
    d=carne_t(p); d=clav(p,d) if f else d; y=p[...,1]; t=np.maximum(d-.0035,y-escote(p)); 
    if f: t=t-lente(p)[0]-.0025*ss(.006,.002,np.abs(y-escote(p)+.004))
    # tirantes que se cruzan al cuello y gargantilla
    e=esp(p); ti=np.maximum(np.maximum(carne_t(p)-.0045,np.abs(e[...,0]-it(y,[.28,.36,.42,.47],[.070,.062,.046,.036]))-.0065),np.maximum(.285-y,y-.475)); ti=np.where(p[...,2]>-.03,ti,9.); g=np.maximum(carne_t(p)-.006,np.abs(y-.468-.12*p[...,2])-.016); return np.minimum(np.minimum(np.minimum(d,t),ti),g)
def rayos(a,b,cx,cy,n,r0,r1): """sol art déco: rayos rectos desde un punto"""; r=np.sqrt((a-cx)**2+(b-cy)**2); t=np.arctan2(a-cx,b-cy); return (np.abs(ang(t,n)*n/math.tau)<.23)&(r>r0)&(r<r1)
def telas(p):
    y=p[...,1]; e=esp(p); b=carne_t(p); ti=np.maximum(np.maximum(b-.0045,np.abs(e[...,0]-it(y,[.28,.36,.42,.47],[.070,.062,.046,.036]))-.0065),np.maximum(.285-y,y-.475)); return np.where(p[...,2]>-.03,ti,9.)
def pinta_torso(p,n):
    y=p[...,1]; x=np.abs(p[...,0]); c,g=lleno(p,SK,.24); a=fbm(p,12,2); c=c*(.93+.13*a)[...,None]; de=carne_t(p); tela_=(telas(p)<.0012)|(y<escote(p)-.001); h=lente(p)[1]; e=np.broadcast_to(ESM,p.shape)*(.62+.95*h**1.6)[...,None]+V(.30,.42,.34)*(ss(.80,.97,h)[...,None]); fr=p[...,2]>-.02
    o=np.zeros(len(p),bool)
    # dibujo de oro: sol bajo el pecho y cintas que bajan a los costados
    o|=fr&rayos(p[...,0],y,0,.100,30,.030,.118+.018*np.cos(np.arctan2(p[...,0],y-.100)*2))&(y>.100); o|=fr&(np.abs(np.sqrt(x**2+(y-.100)**2)-.024)<.006); o|=fr&(np.abs(x-.020-.30*np.clip(.10-y,0,1)**1.2)<.0035)&(y<.10); o|=fr&(np.abs(x-.036-.42*np.clip(.10-y,0,1)**1.2)<.0035)&(y<.09); o|=np.abs(y-escote(p)+.006)<.0055; o|=(np.abs(x-.112-.02*np.sin(y*9))<.004)&(y<.27)
    br=.66+.32*h; c=np.where(tela_[...,None],np.where(o[...,None],ORO*(.62+.62*h)[...,None],e),c); g=np.where(tela_,br,g); k=y>.430; k=k&(np.abs(y-.468-.12*p[...,2])<.0165)&(de>.0035); pi=np.sin(np.arctan2(p[...,0],p[...,2]+.012)*22)>.1; c=np.where(k[...,None],np.where((pi&(np.abs(y-.468-.12*p[...,2])<.009))[...,None],C(30,170,110),ORO*.9),c); return c,np.where(k,.88,g)
# ---- cadera: cero en el centro de las caderas (la cintura está en y=.11)
def cad(p): e=esp(p); d=elip(p,(0,.012,-.008),(.150,.098,.098)); d=u(d,elip(p,(0,.095,.0),(.116,.08,.084)),.05); d=u(d,elip(e,(.068,-.012,-.050),(.076,.078,.066)),.03); d=u(d,caps(e,(.078,-.02,.0),(.086,-.075,.0),.076),.035); return d
def corte(p): x=np.abs(p[...,0]); return np.where(p[...,2]>0,-.086+.150*ss(.020,.135,x),-.092+.120*ss(.03,.14,x))          # por encima, traje; por debajo, medias
def cadera(p,f=True):
    d=cad(p); t=np.maximum(d-.0032,corte(p)-p[...,1]); return np.minimum(d,t-(lente(p)[0] if f else 0))
def medias(p,n,br=.34): c,g=lleno(p,SK*V(.93,.88,.86),br); v=np.abs(n[...,2]); return c*(.90+.16*v)[...,None],g
def pinta_cad(p,n):
    y=p[...,1]; h=lente(p)[1]; c,g=medias(p,n); t=(y>corte(p))|(cad(p)>.0015); e=np.broadcast_to(ESM,p.shape)*(.62+.95*h**1.6)[...,None]+V(.30,.42,.34)*(ss(.80,.97,h)[...,None]); o=(np.abs(y-corte(p)-.006)<.006); x=np.abs(p[...,0]); o|=(p[...,2]>0)&(np.abs(x-.020-.30*np.clip(-.01-y+.02,0,1)**1.2-.0)<.0035); e=np.where(o[...,None],ORO*(.62+.62*h)[...,None],e); return np.where(t[...,None],e,c),np.where(t,.66+.32*h,g)
def faldin(p,f=True):
    """cinturón de oro y flecos de cristal alrededor de la cadera, abiertos por delante"""
    a=np.arctan2(p[...,0],p[...,2]); y=p[...,1]; r=np.sqrt((p[...,0]/.158)**2+((p[...,2]+.008)/.110)**2); k=1.+.22*np.clip(.030-y,0,.2)/.2; dr=(r-k)*.118; lar=.030-(.075+.085*ss(.35,1.5,np.abs(a))+.020*np.abs(np.sin(a*9))); d=np.maximum(np.maximum(np.abs(dr)-.0045,y-.030),lar-y); 
    if f: h=np.abs(ang(a,120))*120/math.pi; d=d+.0034*h**2*(y<.02)-.0012*np.cos(y*900)
    d=np.where(np.abs(a)<.26,9.,d) if False else np.maximum(d,(.24-np.abs(a))*.12); ci=np.maximum(np.abs((np.sqrt((p[...,0]/.150)**2+((p[...,2]+.008)/.101)**2)-1.)*.115)-.007,np.abs(y-.034-.030*np.cos(a)*-1.)-.013); return np.minimum(d,ci)
def pinta_fal(p,n):
    a=np.arctan2(p[...,0],p[...,2]); y=p[...,1]; c,g=lleno(p,ORO,.90); b=np.sin(y*900)>0; m=(np.floor(a*120/math.tau)%5)==0; c=np.where((y<.012)[...,None],np.where(m[...,None],C(70,214,150),C(246,220,160)*(.7+.35*b)[...,None]),c); j=(np.abs(ang(a,16))<.07)&(np.abs(y-.034+.030*np.cos(a)*-1.)<.008) if False else (np.abs(ang(a,16))<.07)&(np.abs(y-.034+.030*np.cos(a))<.007)&(y>.0); return mezcla(c,g,j,C(20,150,96),.95)
# ---- brazo, antebrazo con guante y mano
LB,LA=.268,.245
def perfil(p,ys,rs,zc=None,xc=None,ov=1.):
    y=p[...,1]; r=it(y,ys,rs); z=p[...,2]-(it(y,ys,zc) if zc else 0.); x=p[...,0]-(it(y,ys,xc) if xc else 0.); d=np.sqrt(x*x+(z*ov)**2)-r; return d
def brazo(p,f=True):
    d=perfil(p,[-LB-.04,-LB,-.20,-.13,-.06,0,.05],[.0325,.0330,.0355,.0390,.0425,.0460,.0465]); d=y_(d,np.maximum(p[...,1]-.0,lon(p)-.0465) if False else np.where(p[...,1]>0,lon(p)-.0465,-1.),.001); d=np.maximum(d,np.where(p[...,1]<-LB,lon(p+V(0,LB,0))-.0332,-1.)); g=np.maximum(d-.0025,p[...,1]+.150)
    if f: g=g-.0035*ss(.007,.002,np.abs(p[...,1]+.153))-.0010*(fbm(p*V(1,2.2,1),40,3,2)-.5)
    return np.minimum(d,g)
def raso(p,n,col=C(8,112,72)): c,g=lleno(p,col,.44); return c*(.78+.4*fbm(p,8,2))[...,None],g
def pinta_bra(p,n):
    c,g=lleno(p,SK,.24); c=c*(.93+.13*fbm(p,12,2))[...,None]; k=p[...,1]<-.149; r=raso(p,n); c=np.where(k[...,None],r[0],c); g=np.where(k,r[1],g); return mezcla(c,g,np.abs(p[...,1]+.155)<.006,ORO,.9)
def ante(p,f=True):
    d=perfil(p,[-LA-.03,-LA+.01,-.16,-.07,0,.04],[.0225,.0230,.0285,.0350,.0338,.0338]); d=np.maximum(np.maximum(d,np.where(p[...,1]>0,lon(p)-.0340,-1.)),-LA-.012-p[...,1]); d=u(d,abierta(p,(0,-LA,0),(0,-1,.05),(0,-.05,1.),.92,1,.32,.16),.012)
    if f: d=d-.0014*np.sin(p[...,1]*170+ruido(p,14,2)*5)*(np.exp(-((p[...,1]+LA-.02)/.035)**2)+.8*np.exp(-((p[...,1]+.01)/.04)**2)); d=np.minimum(d,np.maximum(caps(p,(0,-LA+.05,0),(0,-LA+.02,0),.0285),np.abs(p[...,1]+LA-.035)-.012))
    return d
def pinta_ante(p,n): c,g=raso(p,n); y=p[...,1]+LA-.035; k=(np.abs(y)<.0125)&(lon(p*V(1,0,1))>.0262); a=np.arctan2(p[...,0],p[...,2]); c=np.where(k[...,None],np.where((np.sin(a*14)*np.cos(y*260)>.2)[...,None],C(250,250,244),ORO),c); return c,np.where(k,.95,g)
# ---- muslo y pierna con zapato de tacón
LM,LP=.445,.430
def muslo(p,f=True): d=perfil(p,[-LM-.05,-LM,-.36,-.24,-.12,0,.09],[.0465,.0480,.0530,.0650,.0765,.0835,.084],[.004,.005,.004,.010,.012,.004,0]); d=np.maximum(d,np.where(p[...,1]>0,lon(p-V(0,0,.004))-.0835,-1.)); return np.maximum(d,np.where(p[...,1]<-LM,lon(p+V(0,LM,-.005))-.0482,-1.))
def liga(p,n): return medias(p,n)
def pierna(p,f=True):
    d=perfil(p,[-LP-.03,-LP,-LP+.05,-.27,-.19,-.11,-.05,0,.05],[.0265,.0270,.0262,.0345,.0445,.0490,.0462,.0472,.0472],[-.006,-.004,-.004,-.012,-.018,-.018,-.008,.004,.004]); d=np.maximum(d,np.where(p[...,1]>0,lon(p-V(0,0,.004))-.0474,-1.)); d=np.maximum(d,-LP-.012-p[...,1])
    d=u(d,cadena(p,[(0,-LP+.004,-.004,.0262),(0,-LP-.030,-.012,.026),(0,-LP-.045,.030,.027),(0,-LP-.088,.092,.027),(0,-LP-.100,.135,.022)],.02),.022); return d
def zap(p,f=True):
    x,y,z=p[...,0],p[...,1],p[...,2]; pie=u(cadena(p,[(0,-LP-.030,-.014,.0285),(0,-LP-.050,.030,.0295),(0,-LP-.090,.092,.0305),(0,-LP-.104,.140,.0255),(0,-LP-.110,.172,.0135)],.02),pierna(p,False)-.0025,.004); esc=y-it(z,[-.05,-.03,.02,.07,.11,.2],[-LP+.005,-LP+.0,-LP-.045,-LP-.075,-LP-.070,-LP-.070]); d=np.maximum(pie,esc); su=it(z,[-.06,-.02,.03,.075,.10,.19],[-LP-.055,-LP-.060,-LP-.086,-LP-.118,-LP-.124,-LP-.122]); d=np.maximum(d,su-y-.004); s=np.maximum(np.maximum(np.abs(x)-it(z,[-.05,-.02,.03,.09,.14,.18],[.012,.024,.020,.035,.029,.008]),np.abs(y-su)-.004),np.maximum(-.042-z,z-.182)); d=np.minimum(d,s); ta=caps(p,(0,-LP-.058,-.030),(0,-LP-.124,-.036),.014,.0055); d=np.minimum(d,np.maximum(ta,-LP-.128-y)); c=np.maximum(np.maximum(pierna(p,False)-.005,np.abs(y+LP-.012)-.0055),-9); return np.minimum(d,c)
def pinta_zap(p,n): c,g=lleno(p,ORO,.90); h=lente(p,190.)[1]; c=c*(.7+.5*h)[...,None]; su=it(p[...,2],[-.06,-.02,.03,.075,.10,.19],[-LP-.055,-LP-.060,-LP-.086,-LP-.118,-LP-.124,-LP-.122]); return mezcla(c,g,(p[...,1]<su-.0005)&(n[...,1]<-.3)&(p[...,2]>-.02),C(150,20,30),.42)
# ---- cabeza: melena cobriza con ondas, tiara de sol
def melena(q,f=True):
    p=q; x,y,z=p[...,0],p[...,1],p[...,2]; e=esp(p); on=.010*np.sin(y*52+x*9+z*6); d=elip(p,(0,.036,-.020),(.094,.104,.112)); d=u(d,elip(p+np.stack([on*0,0*on,on],-1),(0,-.075,-.075),(.098,.125,.062)),.05); la=e.copy(); la[...,0]-=on; la[...,2]-=on*.6; d=u(d,cadena(la,[(.082,.030,.020,.034),(.098,-.050,.002,.040),(.102,-.130,-.012,.043),(.088,-.205,.004,.034),(.074,-.245,.018,.014)],.03),.03)
    ca=np.maximum(elip(p,(0,-.030,.085),(.068,.112,.095)),-9.); d=res(d,ca,.018)
    # flequillo a un lado
    fl=cadena(np.stack([x,y,z],-1),[(.018,.116,.062,.024),(-.030,.092,.088,.022),(-.066,.048,.074,.022),(-.086,-.010,.040,.024)],.02); fl=u(fl,cadena(np.stack([x,y,z],-1),[(.018,.116,.060,.022),(.056,.080,.078,.020),(.078,.022,.052,.022)],.02),.012); d=u(d,fl,.016)
    if f: s=np.stack([np.arctan2(x,z+.02)*.11+on*.9,y*.10,np.sqrt(x*x+z*z)*.55],-1); d=d+.0052*(fbm(s,150,4,3)-.5)+.0014*(ruido(s,560,5)-.5)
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
if __name__=='__main__':
    E=3.0; v=Vehiculo('vedette',E,1536); f0=lambda f:(lambda p:f(p,False))
    v.pon('torso',f0(torso),(-.23,-.06,-.14),(.23,.56,.16),.0066,4600,pinta_torso,torso,1.35,sombra=carne_t,ao=.05)
    v.pon('cadera',f0(cadera),(-.19,-.18,-.16),(.19,.17,.14),.0070,2600,pinta_cad,cadera,1.15,sombra=cad,ao=.05)
    v.pon('cadera',f0(faldin),(-.24,-.18,-.19),(.24,.09,.18),.0058,3000,pinta_fal,faldin,1.25,sombra=lambda p:np.minimum(cad(p),faldin(p,False)),ao=.03)
    v.pon('cadera',f0(orna),(-.08,.0,-.15),(.08,.12,-.05),.006,300,lambda p,n:(ORO*(.6+.6*lente(p)[1])[...,None],np.full(len(p),.9,F)),orna,1.,ao=.02)
    v.pon('brazo',f0(brazo),(-.07,-.32,-.07),(.07,.06,.07),.0062,700,pinta_bra,brazo,1.2,ao=.03)
    v.pon('ante',f0(ante),(-.10,-.46,-.07),(.10,.05,.10),.0046,2200,pinta_ante,ante,1.2,ao=.03)
    v.pon('muslo',f0(muslo),(-.10,-.51,-.10),(.10,.09,.11),.0075,900,liga,muslo,.85,ao=.03)
    v.pon('pierna',f0(pierna),(-.07,-.56,-.10),(.07,.06,.17),.0062,1300,liga,pierna,.9,ao=.03)
    v.pon('pierna',f0(zap),(-.06,-.58,-.07),(.06,-.40,.20),.0046,1500,pinta_zap,zap,1.3,ao=.02)
    K=Ropa(); K.pon(lambda q,f:np.minimum(*car.carne(q,f)),car.pinta)
    v.pon('cabeza',lambda q:K.campo(False)(q),(-.10,-.135,-.12),(.10,.14,.13),.0040,4200,K.pinta,K.campo(),2.7,ao=.025)
    v.pon('cabeza',f0(melena),(-.17,-.28,-.17),(.17,.17,.13),.0062,4200,pinta_mel,melena,1.3,sombra=f0(melena),ao=.03)
    v.pon('cabeza',f0(tiara),(-.125,-.11,-.16),(.125,.25,.17),.0046,3200,pinta_tia,tiara,1.5,ao=.02)
    # pestañas
    for l in(1,-1):
        for k in range(9): t=k/8; x=.0315+(-.0150+.0325*t)*1.24; y0=.0005+.0058*1.24*math.sqrt(max(0,1-((x-.0315)/(.0148*1.24))**2)) if abs((x-.0315)/(.0148*1.24))<1 else .001; z=.0835-.10*(x-.026)**2*30*0-.010*abs(t-.3)**1.5; v.tubo('cabeza',[(l*x,y0,z),(l*(x+.004*t+.001),y0+.0035,z+.0045),(l*(x+.010*t+.001),y0+.0090,z+.0060)],[.0009,.0008,.0003],(.03,.02,.02),.2,3,False)
    v.guarda(lejos=2600,poses={'torso':lambda q:q+np.array([0,1.09,0])*E,'cadera':lambda q:q+np.array([0,.985,0])*E,'cabeza':lambda q:q+np.array([0,1.72,.012])*E,'brazo':[lambda q,l=l:q@np.array([[math.cos(l*2.2),math.sin(l*2.2),0],[-math.sin(l*2.2),math.cos(l*2.2),0],[0,0,1]])+np.array([l*.158,1.475,-.014])*E for l in(1,-1)],'ante':[lambda q,l=l:q*np.array([1,-1,-1])+np.array([l*(.158+.216),1.475+.158,-.014])*E for l in(1,-1)],'muslo':[lambda q,l=l:q+np.array([l*.082,.965,0])*E for l in(1,-1)],'pierna':[lambda q,l=l:q+np.array([l*.082,.52,0])*E for l in(1,-1)]})
