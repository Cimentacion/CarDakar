"""La Vedette (personaje inventado, no es retrato de nadie), con cara de anime: bailarina de cabaret con body de satén negro, cuello blanco con pajarita, puños con gemelos,
medias negras, melena lisa con flequillo y diadema de orejas de gata.
Va por piezas para bailar: cada una con su cero en la articulación y colgando hacia −y. Metros reales; el juego la agranda."""
from persona import *
PI_=(226,172,150); SK=C(*PI_); ORO=C(236,186,84); NEG=C(20,18,23); BLA=C(240,238,232)
# ---- la cara, de anime: aquí solo el volumen, liso. Ojos, cejas, nariz y boca los dibuja (y los mueve) el shader de scripts/Vedette.gd
def rostro(p,f=True):
    e=esp(p); d=elip(p,(0,.030,-.012),(.0765,.096,.097)); d=u(d,elip(p,(0,-.014,.016),(.0670,.062,.0690)),.030); d=u(d,elip(p,(0,-.044,.028),(.0500,.0390,.0530)),.030); d=u(d,elip(p,(0,-.0800,.0540),(.0120,.0105,.0150)),.036)
    d=res(d,elip(e,(.0340,-.0060,.1060),(.0240,.0170,.0210)),.022); d=u(d,caps(p,(0,-.0270,.0820),(0,-.0370,.0905),.0018,.0024),.009)
    return u(d,cadena(p,[(0,-.045,-.016,.038),(0,-.068,-.022,.030),(0,-.082,-.024,.022)],.03),.024)
def pinta_rostro(p,n): return lleno(p,SK,.12)
def piel(p): c,g=lleno(p,SK,.14); return c*(.985+.03*fbm(p,12,2))[...,None],g
def saten(p,col=NEG): """satén: aguas largas y brillo de charol suave"""; a=fbm(p*V(1.6,.7,1.6),11,4,3); c,g=lleno(p,col,.40); return c*(.75+.6*a)[...,None],(g+.10*(a-.5)).astype(F)
def tela_b(p): c,g=lleno(p,BLA,.12); return c*(.95+.06*ruido(p,300,3))[...,None],g
# ---- torso: cero en la cintura
# contorno medido sobre una lámina de anatomía femenina de frente (hombros 1,17 · costillas 0,72 · cintura 0,60 de la cadera)
TY=[-0.3, -0.23, -0.178, -0.123, -0.096, -0.069, -0.042, -0.015, 0.012, 0.04, 0.067, 0.094, 0.121, 0.148, 0.176, 0.21, 0.25, 0.3, 0.345, 0.4]
TX=[0.115, 0.135, 0.15, 0.16, 0.162, 0.163, 0.16, 0.152, 0.14, 0.125, 0.115, 0.114, 0.119, 0.128, 0.136, 0.141, 0.143, 0.142, 0.127, 0.082]
TZ=[0.078, 0.085, 0.0887, 0.089, 0.0874, 0.0839, 0.0797, 0.0752, 0.0705, 0.0663, 0.064, 0.0652, 0.0678, 0.0729, 0.0778, 0.0829, 0.0846, 0.084, 0.068, 0.046]
TC=[-0.016, -0.021, -0.0238, -0.0185, -0.0122, -0.0047, 0.0023, 0.0078, 0.0118, 0.0123, 0.0114, 0.0086, 0.0051, 0.0012, -0.0023, -0.0057, -0.0086, -0.0117, -0.015, -0.02]
ABRE,PX,PY=.15,.088,-.125          # las piernas se esculpen algo abiertas (radianes) para que no se peguen; de dónde cuelgan
def alp(p):
    """del tronco a la pierna colgando recta (los dos lados a la vez)"""
    e=esp(p); c,q=F(math.cos(ABRE)),F(math.sin(ABRE)); x,y=e[...,0]-PX,e[...,1]-PY; return np.stack([c*x+q*y,-q*x+c*y,e[...,2]],-1)
def carne_t(p):
    d=tronco(p); m=p[...,1]<.02
    if m.any(): d=d.copy(); d[m]=u(d[m],entera(alp(p[m])),.028)
    return d
def tronco(p):
    """tronco entero, de las ingles al cuello: costillas, cintura y cadera seguidas, con su curva en la espalda. La cadera está 0,105 más abajo que el cero"""
    e=esp(p); y=p[...,1]; rx,rz=it(y,TY,TX),it(y,TY,TZ); z=p[...,2]-it(y,TY,TC); k0=np.sqrt((p[...,0]/rx)**2+(z/rz)**2); k1=np.sqrt((p[...,0]/rx**2)**2+(z/rz**2)**2); d=np.where(k0>.05,k0*(k0-1)/np.maximum(k1,1e-4),-rz)*F(.92); d=y_(y_(d,-.190-y,.035),y-.388,.06); d=u(d,elip(p,(0,-.075,.046),(.078,.070,.036)),.050)          # bajo vientre, con su curva hasta el pubis
    d=u(d,elip(e,(.071,-.136,-.054),(.079,.080,.066)),.045); d=u(d,caps(e,(.080,-.128,.0),(.086,-.140,-.008),.078),.045); d=u(d,caps(e,(.060,.335,-.060),(.072,.262,-.070),.024,.020),.050); d=u(d,caps(e,(.010,.462,-.030),(.128,.384,-.030),.021,.026),.055)          # glúteos, arranque del muslo y omóplatos
    d=u(d,caps(p,(-.122,.368,-.026),(.122,.368,-.026),.045),.070); d=u(d,caps(e,(.020,.432,-.026),(.146,.387,-.018),.022,.022),.040); d=u(d,cadena(p,[(0,.395,-.018,.050),(0,.455,-.018,.041),(0,.565,-.012,.036)],.03),.040)
    d=u(d,caps(e,(.060,.350,.020),(.069,.278,.056),.020,.040),.050); d=u(d,elip(e,(.0690,.257,.0610),(.0600,.0540,.0550)),.022); x=p[...,0]; at=ss(-.02,-.05,p[...,2]); return d+(.0045*np.exp(-(x/.019)**2)*ss(-.10,-.02,y)*ss(.40,.28,y)+.0110*np.exp(-(x/.012)**2)*ss(-.072,-.125,y))*at          # surco de la espalda
def clav(p,d): e=esp(p); return u(d,caps(e,(.020,.402,.030),(.134,.404,.004),.0045),.022)
def escote(p): x=np.abs(p[...,0]); k=ss(-.055,.045,p[...,2]); return .256+k*(.060+.020*np.sin(np.clip(x/.138,0,1)*np.pi)-.034*np.exp(-(x/.022)**2))
def costuras(p):
    """las ballenas del corpiño: distancia a la costura más cercana. Siguen la silueta: se juntan en la cintura y se abren en pecho y cadera"""
    x=np.abs(p[...,0]); W=it(np.clip(p[...,1],-.24,.33),TY,TX); return np.minimum(np.minimum(x,np.abs(x-.36*W)),np.abs(x-.70*W))
def cuello(p,f=True):
    """cuello de camisa suelto, doblado y con dos picos delante"""
    x,y,z=p[...,0],p[...,1],p[...,2]+.016; r=np.sqrt(x*x+z*z); a=np.abs(np.arctan2(x,z)); ba=np.maximum(np.abs(r-.0500)-.0030,np.abs(y-.487)-.021); bajo=.474-.030*ss(.95,.30,a); fu=np.maximum(np.maximum(np.abs(r-.0560-.22*np.clip(.508-y,0,1))-.0026,y-.508),bajo-y); fu=np.maximum(fu,(.05+4.2*np.clip(.500-y,0,1)-a)*.05); d=u(ba,fu,.002)
    return d
def pajarita(p,f=True):
    q=p-V(0,.474,.052); e=esp(q); x,y,z=e[...,0],e[...,1],e[...,2]; h=it(x,[0,.008,.022,.044,.05],[.006,.007,.0145,.0205,.0205]); d=np.maximum(np.maximum(np.abs(y)-h,np.abs(z+.10*x)-.0062+.05*x),x-.044-.10*np.abs(y))*F(.8)
    if f: d=d+.0016*np.sin(np.arctan2(y,x+.004)*13)*ss(.044,.010,x)
    return u(d,elip(q,(0,0,.003),(.0085,.0095,.0085)),.0015)
# ---- brazos: van en la misma malla que el torso, en cruz; scripts/Vedette.gd los dobla repartiendo el giro, así no hay costuras
HX,HY,HZ=.168,.378,-.014
def alb(p): """del torso en cruz al brazo colgando hacia −y (los dos lados a la vez)"""; e=esp(p); return np.stack([e[...,1]-HY,HX-e[...,0],e[...,2]-HZ],-1)
def cuerpo(p,f=True):
    l=alb(p); e=esp(p); y=l[...,1]; L=LB+LA; b=perfil(l,[-L+.01,-L+.085,-LB-.075,-LB-.02,-LB+.03,-.13,-.06,0,.03],[.0205,.0250,.0305,.0290,.0296,.0325,.0350,.0368,.0368],[0,0,.002,-.002,.001,.004,.001,0,0]); b=np.maximum(np.maximum(b,-L+.022-y),y-.025); b=u(b,elip(e,(.175,.379,-.014),(.063,.0395,.0410)),.030)
    b=u(b,caps(e,(.108,.350,.020),(.195,.374,-.002),.013,.016),.034); b=u(b,caps(e,(.106,.330,-.052),(.195,.372,-.026),.022,.022),.050)          # pliegues de la axila, delante y detrás
    return u(carne_t(p),b,.030)
def todo(p,f=True):
    d=cuerpo(p); d=clav(p,d) if f else d; return np.minimum(d,ropa_t(p,f))
TALLE=.0          # lo que scripts/Vedette.gd alarga el talle, entre cintura y pecho
BC=V(0,.105,0)          # del cero del torso al de la cadera
def ropa_t(p,f=True):
    d=carne_t(p); y=p[...,1]; es=escote(p); co=corte(p+BC)-.105; t=np.maximum(np.maximum(d-.0042,y-es),np.maximum(np.abs(p[...,0])-.182,co-y))
    if f: t=surco(t,np.where((p[...,2]>.02)&(y<.260)&(y>.17),np.sqrt((np.abs(p[...,0])-.069)**2+(y-.262)**2)-.0600,9.),.0030,.0022); t=surco(t,costuras(p)+9*(y<-.10)*(p[...,2]<0),.0028,.0018); t=t-.0022*ss(.007,.003,np.abs(y-es+.006))-.0020*ss(.006,.003,np.abs(y-co-.005))
    return t
def pinta_todo(p,n):
    y=p[...,1]; es=escote(p); co=corte(p+BC)-.105; a,b=saten(p); k=ss(.0026,.0010,costuras(p)+9*(y<-.10)*(p[...,2]<0)); a=a*(1-.55*k)[...,None]; q=(np.abs(y-es+.006)<.0055)|(np.abs(y-co-.005)<.005); a=np.where(q[...,None],C(50,46,58),a); b=np.where(q,.47,b)
    k=(cuerpo(p)<ropa_t(p)-.0003)|(np.abs(p[...,0])>.183); c,g=piel(p); m,h=medias(p,n); ab_=y<.05; c=np.where(ab_[...,None],m,c); g=np.where(ab_,h,g); return np.where(k[...,None],c,a),np.where(k,g,b)
# ---- cadera: cero en el centro de las caderas (la cintura está en y=.11)
def corte(p): x=np.abs(p[...,0])/1.15; return np.where(p[...,2]>0,-.062+.185*ss(.012,.165,x)**.85,-.085+.200*ss(.030,.175,x)**.9)          # por encima, body; por debajo, medias
def medias(p,n):
    """media negra: deja ver algo de piel donde la tela mira de frente y se cierra en los bordes"""
    m=np.clip(np.abs(n[...,2]),0,1)**2.2*.34; a=ruido(p,420,3); c=C(22,18,21)*(1-m)[...,None]+SK*V(.86,.72,.68)*m[...,None]; return (c*(.90+.20*a)[...,None]).astype(F),np.full(len(p),.19,F)
def lazo(p,f=True):
    """lazo de satén a la espalda"""
    q=p-V(0,.078,-.094); e=esp(q); x,y,z=e[...,0],e[...,1],e[...,2]; h=it(x,[0,.012,.05,.095,.11],[.010,.013,.034,.046,.046]); d=np.maximum(np.maximum(np.abs(y-.10*x)-h,np.abs(z+.12*x)-.011),x-.098-.12*np.abs(y))*F(.75)
    if f: d=d+.0030*np.sin(np.arctan2(y,x+.01)*11)*ss(.10,.02,x)
    return u(d,elip(q,(0,0,-.004),(.018,.020,.017)),.003)
# ---- brazo, antebrazo con puño y mano
LB,LA=.268,.245
def perfil(p,ys,rs,zc=None,xc=None,ov=1.):
    y=p[...,1]; r=it(y,ys,rs); z=p[...,2]-(it(y,ys,zc) if zc else 0.); x=p[...,0]-(it(y,ys,xc) if xc else 0.); return np.sqrt(x*x+(z*ov)**2)-r
def brazo(p,f=True):
    d=perfil(p,[-LB-.04,-LB,-.20,-.13,-.06,0,.05],[.0315,.0320,.0345,.0380,.0415,.0450,.0455]); d=y_(d,np.where(p[...,1]>0,lon(p)-.0455,-1.),.001); return np.maximum(d,np.where(p[...,1]<-LB,lon(p+V(0,LB,0))-.0322,-1.))
def ante(p,f=True):
    d=perfil(p,[-LA-.03,-LA+.01,-.16,-.07,0,.04],[.0205,.0210,.0270,.0335,.0328,.0328]); d=np.maximum(np.maximum(d,np.where(p[...,1]>0,lon(p)-.0330,-1.)),-LA-.012-p[...,1]); return u(d,abierta(p,(0,-LA,0),(0,-1,.05),(0,-.05,1.),.88,1,.20,.075),.012)
def antebr(p): d=perfil(p,[-LA-.03,-LA+.01,-.16,-.07,0,.04],[.0205,.0210,.0270,.0335,.0328,.0328]); return np.maximum(np.maximum(d,p[...,1]-.03),-LA+.022-p[...,1])
def enbrazo(f): return lambda p,fi=True:f(alb(p)+V(0,LB,0),fi)
def mano_(p,f=True): return np.maximum(ante(p,f),p[...,1]+LA-.034)
def puno(p,f=True):
    y=p[...,1]+LA; r=lon(p*V(1,0,1)); a=np.arctan2(p[...,0],p[...,2]); d=np.maximum(np.abs(r-.0315-.10*np.clip(.055-y,0,1))-.0034,np.abs(y-.032)-.027)
    if f: d=surco(d,np.abs(y-.011)+9*(r<.03),.0016,.0010); d=surco(d,np.maximum(np.abs(a-1.57)*.033,0),.0022,.0024)
    for h in(.022,.042): d=np.minimum(d,elip(p,(.0365,-LA+h,.006),(.0045,.0050,.0050)))
    return d
def pinta_puno(p,n): c,g=tela_b(p); k=np.minimum(*[elip(p,(.0365,-LA+h,.006),(.0045,.0050,.0050)) for h in(.022,.042)])<.0009; return mezcla(c,g,k,ORO,.92)
# ---- muslo y pierna con zapato de tacón
LM,LP=.445,.430
def muslo(p,f=True): d=perfil(p,[-LM-.05,-LM,-.36,-.24,-.12,0,.09],[.0500,.0520,.0600,.0745,.0895,.0890,.0890],[.004,.005,.002,.002,-.004,-.012,-.012],[0,0,-.001,-.003,-.003,0,0]); d=np.maximum(d,np.where(p[...,1]>0,lon(p-V(0,0,-.012))-.0890,-1.)); return np.maximum(d,np.where(p[...,1]<-LM,lon(p+V(0,LM,-.005))-.0520,-1.))
def pierna(p,f=True):
    d=perfil(p,[-LP-.03,-LP,-LP+.05,-.27,-.19,-.11,-.05,0,.05],[.0265,.0270,.0272,.0390,.0500,.0545,.0520,.0530,.0530],[-.006,-.004,-.004,-.012,-.018,-.018,-.008,.004,.004]); d=np.maximum(d,np.where(p[...,1]>0,lon(p-V(0,0,.004))-.0532,-1.)); d=np.maximum(d,-LP-.012-p[...,1])
    return u(d,cadena(p,[(0,-LP+.004,-.004,.0262),(0,-LP-.030,-.012,.026),(0,-LP-.045,.030,.027),(0,-LP-.088,.092,.027),(0,-LP-.100,.135,.022)],.02),.022)
def entera(p,f=True): return u(muslo(p,f),pierna(p+V(0,LM,0),f),.016)
SU=([-.06,-.02,.03,.075,.10,.19],[-LP-.055,-LP-.060,-LP-.086,-LP-.118,-LP-.124,-LP-.122])
def zap(p,f=True):
    x,y,z=p[...,0],p[...,1],p[...,2]; pie=u(cadena(p,[(0,-LP-.030,-.014,.0285),(0,-LP-.050,.030,.0295),(0,-LP-.090,.092,.0305),(0,-LP-.104,.140,.0255),(0,-LP-.110,.172,.0135)],.02),pierna(p,False)-.0025,.004); esc=y-it(z,[-.05,-.03,.02,.07,.11,.2],[-LP+.005,-LP+.0,-LP-.045,-LP-.075,-LP-.070,-LP-.070]); d=np.maximum(pie,esc); su=it(z,*SU); d=np.maximum(d,su-y-.004); s=np.maximum(np.maximum(np.abs(x)-it(z,[-.05,-.02,.03,.09,.14,.18],[.012,.024,.020,.035,.029,.008]),np.abs(y-su)-.004),np.maximum(-.042-z,z-.182)); d=np.minimum(d,s); ta=caps(p,(0,-LP-.058,-.030),(0,-LP-.124,-.036),.014,.0060); d=np.minimum(d,np.maximum(ta,-LP-.128-y)); return np.minimum(d,np.maximum(pierna(p,False)-.005,np.abs(y+LP-.012)-.0050))
def pinta_zap(p,n): c,g=lleno(p,C(16,14,17),.48); y=p[...,1]; c,g=mezcla(c,g,(np.abs(y+LP-.012)<.007)&(p[...,0]>.027)&(np.abs(p[...,2])<.008),ORO,.92); return mezcla(c,g,(y<it(p[...,2],*SU)-.0005)&(n[...,1]<-.3)&(p[...,2]>-.02),C(150,20,30),.42)
# ---- cabeza: melena lisa con flequillo y diadema de orejas
def bulto_pelo(p): return u(elip(p,(0,.036,-.020),(.0920,.104,.110)),elip(p,(0,-.020,-.022),(.0860,.080,.090)),.03)
def melena(q,f=True):
    x,y,z=q[...,0],q[...,1],q[...,2]; e=esp(q); d=bulto_pelo(q)
    b=perfil(q*V(.60,1,1),[-.40,-.375,-.335,-.27,-.19,-.10,-.02,.045,.08],[.001,.004,.020,.036,.047,.054,.056,.052,.040],[-.092,-.092,-.096,-.096,-.090,-.080,-.068,-.052,-.045]); b=np.maximum(b,np.maximum(-.372-.030*np.abs(np.sin(x*62+.7))+.030-y,y-.07)); d=u(d,b,.045)          # la que cae por la espalda
    t=np.clip((.07-y)/.375,0,1); cx=.060+.027*ss(0,.30,t)-.006*ss(.5,1.,t); cz=.012+.052*t**1.4; an=.032-.010*t-.018*ss(.75,1.,t); gr=(.0150-.003*t)*ss(-.02,.16,t)+.002-.008*ss(.82,1.,t); la=np.sqrt(((e[...,0]-cx)/gr)**2+((z-cz)/an)**2+(np.maximum(np.maximum(y-.06,-.305-y),0)/.020)**2); d=u(d,(la-1)*gr*.8,.022)          # las dos cortinas de delante
    d=res(d,elip(q,(0,-.036,.085),(.0655,.112,.090)),.010)
    a=np.arctan2(x,z+.012); s=np.stack([a*.10,y*.06,np.sqrt(x*x+z*z)*.3],-1)
    ho=elip(q,(0,.030,-.012),(.0765,.096,.097)); w,pu=mechon(a); bo=.0140+.0150*np.abs(w)**1.25*pu+.006*np.abs(a)**2-.010*ss(.80,1.02,np.abs(a)); fl=np.maximum(np.maximum(np.maximum(ho-.0185+.0050*np.abs(w)**2,.003-ho),bo-y),np.maximum(np.abs(a)-1.05,.0-z)*.08); d=u(d,fl,.004)
    if f: d=d+.0010*np.abs(np.sin(a*24+1.2*np.sin(y*14)))*ss(.13,.09,y)+.0010*(fbm(s,120,4,2)-.5)
    return d
def mechon(a):
    """los mechones del flequillo: dónde cae a dentro del suyo (−1..1) y cuánto pica"""
    B=np.array([-1.10,-.80,-.52,-.27,-.06,.17,.40,.64,.88,1.10],F); i=np.clip(np.searchsorted(B,a)-1,0,len(B)-2); w=(a-B[i])/(B[i+1]-B[i])*2-1; return np.clip(w+.25*np.sin(i*2.3),-1.25,1.25).astype(F),(.85+.35*np.sin(i*5.1+1)).astype(F)
def pinta_mel(q,n):
    """casi negro azulado, en tintas planas, con el aro de luz del pelo de anime"""
    x,y,z=q[...,0],q[...,1],q[...,2]; a=np.arctan2(x,z+.012); s=np.stack([a*.10,y*.05,0*y],-1); h=fbm(s,300,3,2); c,g=lleno(q,C(38,34,54),.16); c=c*(.80+.38*h)[...,None]; c=c*(1-.35*ss(.02,-.38,y))[...,None]
    pi=np.abs(np.sin(a*13+.6)); ar=ss(.0125,.0085,np.abs(y-.088-.006*pi+.010*np.abs(a))+.0030*(h>.52))*(z>-.05)*(lon(q*V(1,0,1))>.045); c,g=mezcla(c,g,ar*.62,C(112,106,160),.16); c,g=mezcla(c,g,ss(.0045,.002,np.abs(y-.090-.006*pi+.010*np.abs(a))+.0020*(h>.48))*(z>-.05)*.55,C(176,172,216),.16); return c.astype(F),g
def oreja(e): """una oreja de gata (lado +x) en ejes propios"""; return marco(e,(.055,.124,-.004),(1,-.30,0),(.30,1,0))
def _tri(o): x,y=o[...,0],o[...,1]; return poli(x,y,[(-.034,-.02),(.034,-.02),(.025,.032),(.0,.092),(-.027,.032)],.003)
def diadema(q,f=True):
    e=esp(q); o=oreja(e); t=_tri(o); z=o[...,2]; gr=it(o[...,1],[-.03,0,.05,.09],[.017,.016,.009,.004]); d=y_(t,np.abs(z+.10*o[...,0]**2*20)-gr,.008); hu=elip(o*V(1,1,1),(0,.034,.022),(.0195,.036,.019)); d=res(d,hu,.004)
    if f: d=d-.0016*(ruido(o*V(1,.35,1),330,4)-.5)*(hu>.002)
    ar=np.maximum(np.maximum(bulto_pelo(q)-.0050,np.abs(q[...,2]+.004)-.0065),.02-q[...,1]); return np.minimum(d,ar)
def pinta_dia(q,n):
    o=oreja(esp(q)); hu=elip(o,(0,.034,.022),(.0195,.036,.019)); c,g=lleno(q,C(24,21,26),.14); c=c*(.6+.8*ruido(o*V(1,.35,1),330,4))[...,None]; c,g=mezcla(c,g,ss(.0022,.0002,hu)*(o[...,2]>-.004),C(226,142,152),.10); b=(bulto_pelo(q)<.0056)&(np.abs(q[...,2]+.004)<.0075); return mezcla(c,g,b,C(30,27,33),.46)
if __name__=='__main__':
    E=3.0; v=Vehiculo('vedette',E,1536); f0=lambda f:(lambda p:f(p,False))
    v.pon('torso',f0(todo),(-.69,-1.12,-.15),(.69,.56,.18),.0064,17500,pinta_todo,todo,1.2,sombra=cuerpo,ao=.014)
    v.pon('torso',f0(enbrazo(mano_)),(-.91,.27,-.09),(-.61,.49,.10),.0044,2200,lambda p,n:piel(p),enbrazo(mano_),1.1,ao=.03)
    v.pon('torso',f0(enbrazo(mano_)),(.61,.27,-.09),(.91,.49,.10),.0044,2200,lambda p,n:piel(p),enbrazo(mano_),1.1,ao=.03)
    for l in(1,-1): v.pon('torso',f0(enbrazo(puno)),(min(l*.58,l*.70),.33,-.07),(max(l*.58,l*.70),.44,.05),.0030,900,lambda p,n:pinta_puno(alb(p)+V(0,LB,0),n),enbrazo(puno),1.2,ao=.02)
    v.pon('torso',f0(cuello),(-.09,.43,-.10),(.09,.52,.08),.0028,1500,lambda p,n:tela_b(p),cuello,1.3,ao=.02)
    v.pon('torso',f0(pajarita),(-.06,.44,.03),(.06,.51,.075),.0026,700,lambda p,n:saten(p,C(18,16,20)),pajarita,1.4,ao=.015)
    v.pon('torso',lambda p:lazo(p+BC,False),(-.14,-.235,-.17),(.14,.055,-.06),.0044,1800,lambda p,n:saten(p,C(24,21,27)),lambda p:lazo(p+BC),1.1,ao=.03)
    for l in(1,-1): v.pon('torso',lambda p:zap(alp(p)+V(0,LM,0),False),(min(l*.18,l*.40),-1.16,-.08),(max(l*.18,l*.40),-.93,.20),.0046,1500,lambda p,n:pinta_zap(alp(p)+V(0,LM,0),n),lambda p:zap(alp(p)+V(0,LM,0)),1.0,ao=.02)
    v.pon('cabeza',f0(rostro),(-.10,-.135,-.12),(.10,.14,.13),.0038,5000,pinta_rostro,rostro,1.6,ao=.022)
    v.pon('cabeza',f0(melena),(-.17,-.43,-.19),(.17,.17,.13),.0056,5200,pinta_mel,melena,1.25,sombra=f0(melena),ao=.03)
    v.pon('cabeza',f0(diadema),(-.15,.0,-.05),(.15,.24,.05),.0040,1800,pinta_dia,diadema,1.4,ao=.02)
    def cruz(q):
        q=q.copy()/E
        for l in(1,-1): m=(q[:,0]*l>0)&(q[:,1]<-.05); w=-l*ABRE*np.clip((-.05-q[m,1])/.12,0,1); d=q[m,:2]-np.array([l*PX,PY]); q[m,0]=l*PX+d[:,0]*np.cos(w)-d[:,1]*np.sin(w); q[m,1]=PY+d[:,0]*np.sin(w)+d[:,1]*np.cos(w)
        for l in(1,-1): m=(q[:,0]*l>.13)&(q[:,1]>.20); w=np.clip((np.abs(q[m,0])-.13)/.06,0,1)*l*.75; d=q[m,:2]-np.array([l*HX,HY]); q[m,0]=l*HX+d[:,0]*np.cos(w)-d[:,1]*np.sin(w); q[m,1]=HY+d[:,0]*np.sin(w)+d[:,1]*np.cos(w)
        q[:,1]+=TALLE*np.clip((q[:,1]+.09)/.27,0,1); return (q+np.array([0,1.09,0]))*E
    v.guarda(lejos=2600,poses={'torso':cruz,'cabeza':lambda q:q+np.array([0,1.72+TALLE,.012])*E})
