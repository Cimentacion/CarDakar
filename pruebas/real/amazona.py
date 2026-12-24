"""La Coronela: amazona de estilo anime sobre un caballo negro desbocado, con su revólver (personaje y uniforme propios)"""
from persona import *
from luna import aguada
CR=C(168,24,44); ORO=C(232,184,78); NEG=C(38,36,46); BLA=C(240,236,232); ROSA=C(244,142,168); PIE_=C(252,214,190)
# ------------------------------------------------ caballo: de una pieza, en reposo de pie. Lo doblan los huesos
FS,FK,FF=V(.135,1.08,.40),V(.125,.56,.40),V(.125,.20,.385)
HH,HT,HC,HF=V(.140,1.20,-.48),V(.155,.93,-.36),V(.135,.58,-.66),V(.135,.21,-.62)
def patas(p,f=True):
    e=esp(p); d=cadena(e,[(.115,1.24,.36,.115),(.135,1.02,.38,.092),(.130,.84,.385,.066),(.125,.62,.40,.045),(.125,.56,.405,.046)],.03); d=u(d,cadena(e,[(.125,.56,.405,.043),(.125,.48,.395,.031),(.125,.28,.385,.0285),(.125,.20,.385,.038),(.125,.12,.42,.033)],.015),.012)
    g=cadena(e,[(.105,1.24,-.46,.165),(.140,1.04,-.42,.135),(.155,.92,-.38,.100),(.145,.76,-.52,.068),(.135,.62,-.645,.044),(.135,.58,-.660,.047)],.04); g=u(g,cadena(e,[(.135,.58,-.66,.044),(.135,.48,-.645,.034),(.135,.30,-.625,.031),(.135,.21,-.62,.040),(.135,.12,-.585,.034)],.015),.012); g=u(g,caps(e,(.140,.80,-.56),(.135,.60,-.700),.022,.017),.02)
    d=np.minimum(d,g); return d
def casco_(p): 
    e=esp(p); d=9.
    for zz in(.435,-.565): q=e-V(.125 if zz>0 else .135,0,zz); y=q[...,1]; r=np.hypot(q[...,0],(q[...,2]+(y-.05)*.45)*.92); d=np.minimum(d,np.maximum(r-it(y,[0,.05,.10],[.062,.055,.043]),np.maximum(-y,y-.095)))
    return d
def cuerpo_c(p,f=True):
    e=esp(p); x=e[...,0]; d=elip(p,(0,1.15,-.04),(.235,.255,.48)); d=u(d,elip(p,(0,1.13,.38),(.195,.245,.23)),.08); d=u(d,elip(p,(0,1.25,-.50),(.225,.225,.27)),.09); d=u(d,elip(p,(0,1.42,.26),(.075,.105,.24)),.07); d=u(d,elip(e,(.095,1.10,.50),(.090,.120,.090)),.04)
    q=p*V(1.30,1,1); cu=cadena(q,[(0,1.26,.42,.200),(0,1.50,.66,.165),(0,1.72,.84,.130),(0,1.86,.96,.110)],.05); d=u(d,cu,.07); d=u(d,patas(p,f),.045)
    # cabeza estirada hacia delante, ollares abiertos y orejas para atrás
    h=q; c=cadena(h,[(0,1.875,.985,.108),(0,1.830,1.140,.106),(0,1.745,1.300,.078),(0,1.680,1.435,.066),(0,1.655,1.490,.062)],.03); c=u(c,elip(e,(.055,1.775,1.085),(.052,.095,.100)),.03); c=u(c,elip(p,(0,1.640,1.470),(.056,.048,.062)),.02); c=u(c,elip(p,(0,1.612,1.425),(.040,.030,.055)),.015); c=u(c,elip(e,(.066,1.872,1.135),(.024,.026,.045)),.02)
    c=res(c,elip(e,(.046,1.688,1.505),(.017,.021,.026)),.010); c=res(c,elip(e,(.074,1.800,1.235),(.020,.020,.080)),.03); c=np.where(p[...,2]>1.32,c+.010*ss(.008,.001,np.abs(p[...,1]-1.628-.10*(1.47-p[...,2]))),c); d=u(d,c,.05)
    o=gira(e,'x',.85,(.052,1.960,.945)); oj=np.maximum(elip(o,(.052,2.015,.945),(.027,.080,.022)),-elip(o,(.056,2.030,.972),(.017,.062,.018))); d=u(d,oj,.012); d=np.minimum(d,bola(e,(.0745,1.868,1.150),.0265))
    if f:
        d=d-.006*np.sin(x*0+p[...,1]*46+p[...,2]*12)*np.exp(-((p[...,2]-.45)/.09)**2)*ss(1.0,1.2,p[...,1])*ss(1.4,1.25,p[...,1])+.007*np.exp(-((p[...,2]+.22-.3*(p[...,1]-1.15))/.03)**2)*ss(.9,1.0,p[...,1])*ss(1.35,1.2,p[...,1]); y=p[...,1]; d=d+.005*np.sin((p[...,2]-.10)*70)*ss(.85,.98,y)*ss(1.26,1.12,y)*ss(-.22,-.10,p[...,2])*ss(.20,.10,p[...,2])
    return np.minimum(d,casco_(p))
def arreos(p,f=True):
    """silla, manta, cincha, pecho petral y cabezada"""
    b=cuerpo_c(p,False); e=esp(p); x,y,z=e[...,0],p[...,1],p[...,2]; man=np.maximum(np.maximum(np.abs(b-.012)-.010,caja2(z+.10,y-1.22,.36,.30,.08)),1.02-y+.0); s=u(elip(p,(0,1.470,-.04),(.175,.060,.265)),elip(p,(0,1.540,-.26),(.150,.075,.060)),.05); s=u(s,elip(p,(0,1.555,.19),(.055,.080,.050)),.05); s=res(s,elip(p,(0,1.60,-.03),(.14,.09,.16)),.04); fa=np.maximum(np.abs(b-.026)-.009,poli(z,y,[(.13,1.46),(.20,1.10),(.02,.98),(-.10,1.10),(-.12,1.46)],.02)); d=np.minimum(np.minimum(man,s),fa)
    ci=lambda c,w:np.maximum(np.abs(b-.012)-.007,np.abs(c)-w); d=np.minimum(d,ci(z-.10,.030)); pe=np.maximum(ci(y-1.18-.30*np.maximum(.52-z,0)*1.,.020),.16-z); pe=np.maximum(pe,y-1.42); d=np.minimum(d,pe)
    h=(p-V(0,1.83,1.10)); m1=(h@V(0,-.42,.907)); k=np.maximum(np.maximum(np.abs(b-.007)-.005,np.minimum(np.minimum(np.abs(m1-.215)-.012,np.abs(m1+.105)-.012),np.maximum(np.abs(y-1.80+.52*(z-1.20)+.012)-.010,np.abs(z-1.17)-.14))),1.00-z+.0); k=np.where((z>.99)&(y>1.55),k,9.); d=np.minimum(d,k); d=np.minimum(d,toro(e,(.082,1.690,1.330),(1,0,0),.026,.0055))
    # estribos
    q=e-V(.300,.93,.02); return np.minimum(d,np.minimum(np.maximum(np.abs(np.hypot(q[...,0],q[...,1]*.85)-.062)-.007,np.maximum(np.abs(q[...,2])-.018,-.045-q[...,1])),caja(e,(.300,.880,.02),(.055,.007,.040),.005)))
def pinta_cab(p,n):
    b=cuerpo_c(p,False); e=esp(p); x,y,z=e[...,0],p[...,1],p[...,2]; c,g=lleno(p,C(48,42,54),.36); c=c*(.86+.28*fbm(p*V(2,9,9),3,3))[...,None]; c,g=mezcla(c,g,ss(.0,.5,-n[...,1])*.35,C(70,48,56)); ce=casco_(p)<.004; c,g=mezcla(c,g,ce,C(96,80,72),.3); pf=(z<0)|(p[...,0]>0); c,g=mezcla(c,g,(y>.092)*ss(.36,.30,y+.03*fbm(p,30,3))*pf,C(232,226,222),.2); h=(p-V(0,1.83,1.10)); m=h@V(0,-.42,.907); bl=(x<.026+.018*np.sin(m*14+1)+.010*fbm(p,40,2))&(z>1.0)&(n[...,1]*.9+n[...,2]*.42>.35); c,g=mezcla(c,g,bl,C(240,236,232),.2); c,g=mezcla(c,g,(m>.33)*.5,C(96,66,72)); 
    oj=bola(e,(.0745,1.868,1.150),.0265)<.0022; r=np.hypot(z-1.156,y-1.868); c=np.where(oj[...,None],np.where((r<.0085)[...,None],C(20,8,12),np.where((r<.019)[...,None],C(226,64,40),C(240,226,216))),c); g=np.where(oj,.49,g); c=np.where((oj&(np.hypot(z-1.163,y-1.876)<.0045))[...,None],1.,c); c,g=mezcla(c,g,elip(e,(.046,1.688,1.505),(.017,.021,.026))<.004,C(120,40,48),.2)
    c=aguada(c,p,n,.75,21); return c,g
def pinta_arr(p,n):
    e=esp(p); x,y,z=e[...,0],p[...,1],p[...,2]; b=cuerpo_c(p,False); c,g=cuero(p,n,(96,52,36),3); k=caja2(z+.10,y-1.22,.36,.30,.08); ma=(b<.0235)&(k<.004)&(z<.30)&(z>-.50)&(np.abs(z-.10)>.032); c,g=mezcla(c,g,ma,CR,.10); c,g=mezcla(c,g,ma&(np.abs(k+.030)<.011),ORO,.62); c,g=mezcla(c,g,ma&(np.abs(k+.055)<.003),ORO,.62); q=np.hypot(z+.36,y-1.06); st=np.abs(ang(np.arctan2(z+.36,y-1.06),8))*q; c,g=mezcla(c,g,ma&(q<.060)&(st<.014*(1-q/.07)+.003),ORO,.65); ro=((z>.30)&(y<1.45)|(z>.98)); c,g=mezcla(c,g,ro,CR*.85,.30); me=(toro(e,(.082,1.690,1.330),(1,0,0),.026,.0055)<.003)|((y<1.01)&(x>.22)); c,g=mezcla(c,g,me,C(214,210,206),.93); return aguada(c,p,n,.7,22),g
# crines y cola: mechones que ondean (los mueve el sombreador)
def crin(p,f=True):
    d=9.
    for i in range(15): t=i/14; b=V(0,1.40+.56*t,.50+.44*t); L=.30-.06*abs(t-.4); s_=math.sin(i*2.7)*.05; d=np.minimum(d,cadena(p,[(b[0],b[1],b[2],.030),(s_*.5,b[1]+.075,b[2]-.10,.034),(s_,b[1]+.060,b[2]-.10-L*.5,.026),(s_*1.6,b[1]+.02,b[2]-.12-L,.005)],.02))
    for i in range(4): s_=(i-1.5)*.022; d=np.minimum(d,cadena(p,[(s_*.5,1.975,.97,.020),(s_,1.985,1.06,.018),(s_*1.5,1.93,1.155+.01*i,.004)],.01))
    return d-(.006*np.sin((p[...,1]*1.1+p[...,2]*.5)*150+fbm(p,20,3)*8)*.6 if f else 0)
def cola(p,f=True):
    d=9.
    for i in range(13): a=i*2.399; r=.02+.055*((i*5)%13)/13; dx,dy=math.cos(a)*r,math.sin(a)*r; d=np.minimum(d,cadena(p,[(0,1.34,-.72,.034),(dx*.7,1.40+dy*.5,-.90,.036),(dx*1.9,1.34+dy*1.6,-1.15,.034),(dx*3.0,1.20+dy*2.6,-1.42,.022),(dx*3.6,1.10+dy*3.2,-1.62,.004)],.02))
    return d-(.006*np.sin((p[...,0]+p[...,1])*170+fbm(p,16,3)*8)*.6 if f else 0)
def pinta_crin(p,n): c,g=lleno(p,C(70,56,74),.30); s=np.sin((p[...,1]*1.1+p[...,2]*.5+p[...,0])*150+fbm(p,20,3)*8); c=c*(.75+.35*s)[...,None]; return aguada(np.clip(c,0,1),p,n,.8,23),g
# ------------------------------------------------ la Coronela
J=dict(pel=(0,1.665,-.09),pec=(0,1.965,.055),cue=(0,2.150,.150),mira=(0,-.35,1),ho=[(.160,2.085,.110),(-.160,2.085,.110)],co=[(.275,1.870,.215),(-.420,2.085,.110)],mu=[(.125,1.800,.400),(-.660,2.085,.110)],ca=[(.090,1.655,-.05),(-.090,1.655,-.05)],ro=[(.275,1.365,.245),(-.275,1.365,.245)],to=[(.300,.985,-.030),(-.300,.985,-.030)],pie=[(.05,-.12,1),(-.05,-.12,1)],bar=[((.095,1.765,.445),(.3,.55,.8),(.6,.5,-.4),1),None],rb=.011)
BH,BC,BM=V(-.160,2.085,.110),V(-.420,2.085,.110),V(-.660,2.085,.110)
class CaraA:
    """cara de dibujo: cráneo grande, ojos enormes pintados, nariz y boca mínimas"""
    def carne(s,q,f=True):
        e=esp(q); d=elip(q,(0,.028,-.012),(.0900,.1000,.1040)); d=u(d,elip(q,(0,-.026,.034),(.0720,.0660,.0600)),.040); d=u(d,elip(q,(0,-.078,.058),(.0165,.0150,.0165)),.050); d=u(d,elip(e,(.040,-.036,.050),(.030,.028,.030)),.03); d=res(d,elip(e,(.0385,.004,.1080),(.026,.026,.014)),.022); d=u(d,cadena(q,[(0,-.010,.0935,.0040),(0,-.0235,.1000,.0050)],.006),.010); d=u(d,elip(q,(0,-.052,.0760),(.016,.012,.012)),.014)
        d=u(d,cadena(q,[(0,-.055,-.012,.0330),(0,-.115,-.030,.0320),(0,-.19,-.050,.0360)],.03),.022); o=gira(e,'y',-.35,(.084,-.004,-.008)); return u(d,elip(o,(.0880,-.006,-.010),(.0075,.026,.0150)),.006)
    def pinta(s,q,n):
        e=esp(q); x,y,z=e[...,0],e[...,1],e[...,2]; sx=q[...,0]; c,g=lleno(q,PIE_,.12); c,g=mezcla(c,g,np.exp(-(((x-.050)/.017)**2+((y+.028)/.008)**2))*.40,C(246,150,138)); ray=(np.abs(rep(x-.050+.35*(y+.028),.0085))<.0010)&(np.abs(x-.050)<.013)&(np.abs(y+.028)<.0055); c,g=mezcla(c,g,ray&(z>.03),C(226,98,96)); c,g=mezcla(c,g,np.exp(-((sx/.006)**2+((y+.024)/.004)**2))*.6,C(240,156,136)); c=aguada(c,q,n,.55,31); fr=z>.02
        # ojo: almendra grande, inclinada, con el párpado de arriba grueso; mirada de mala leche
        X=x-.0385; Y=y-.0035-.16*X; w=.0230; t=X/w; ar=.0142*np.sqrt(np.clip(1-np.abs(t)**2.3,0,1))-.0030*np.clip(-t,0,1); ab=-.0132*np.clip(1-np.abs(t)**2.6,0,1)**.8; de=(np.abs(t)<1)&(Y<ar)&(Y>ab)&fr; c=np.where(de[...,None],C(252,250,252),c); Xi=X+.0020*np.sign(1.)*0; r=np.hypot(Xi/.0118,(Y-.0005)/.0165); ir=de&(r<1.); co=np.clip((Y+.015)/.030,0,1)[...,None]; iri=C(255,196,70)*(1-co)+C(176,66,20)*co; c=np.where(ir[...,None],iri,c); c=np.where((de&(np.abs(r-.95)<.07))[...,None],C(96,30,14),c); c=np.where((de&(np.hypot(Xi/.0050,(Y-.0010)/.0080)<1))[...,None],C(40,10,12),c); so=de&(Y>ar-.0045); c=np.where(so[...,None],c*V(.60,.55,.70),c); hl=de&(np.hypot(sx-np.where(sx>0,.0345,-.0425),(Y-.0068))<.0036); c=np.where(hl[...,None],1.,c); h2=de&(np.hypot(sx-np.where(sx>0,.0430,-.0340),(Y+.0078))<.0019); c=np.where(h2[...,None],V(1.,.95,.8),c)
        pa=(np.abs(Y-ar-.0014)<.0021*(1.25-.45*np.abs(t-.25)))&(np.abs(t)<1.12)&fr; ra=(np.abs(Y-.0042-.95*(X-.0215))<.0016*np.clip(1.6-(X-.0195)/.007,0,1))&(X>.0195)&(X<.0315)&fr; pe=(np.abs(Y-ab+.0008)<.0008)&(t>.05)&(t<.95)&fr; c=np.where((pa|ra)[...,None],C(60,18,34),c); c=np.where(pe[...,None],C(130,56,60),c); pl=(np.abs(Y-ar-.0072)<.0007)&(np.abs(t+.05)<.7)&fr; c=np.where(pl[...,None],C(214,140,120),c)
        ce=np.abs(Y-.0315-.10*X-.0010*np.sin(t*2))<.0021*np.clip(1.15-.55*(t+.6),.25,1.2); c=np.where((ce&(x>.0125)&(x<.066)&(z>.02))[...,None],C(196,86,116),c); g=np.where(de,.46,g)
        # sonrisa torcida, con su colmillo
        bx=sx+.004; by=y+.0525-.20*bx-6.5*bx*bx*(bx<0)-5.*bx*bx*(bx>=0); m=(np.abs(bx)<.0180)&fr; ab_=.0062*np.sqrt(np.clip(1-(bx/.0175)**2,0,1)); bo=m&(by<.0004)&(by>-ab_); c=np.where(bo[...,None],C(150,40,50),c); c=np.where((bo&(by>-.0024))[...,None],C(255,252,248),c); co_=m&(np.abs(bx-.0095)<.0020*(1+by/.0052))&(by<0)&(by>-.0052); c=np.where(co_[...,None],C(255,252,248),c); li=m&((np.abs(by-.0006)<.00085)); c=np.where(li[...,None],C(110,30,40),c); li2=m&(np.abs(by+ab_)<.0007); c=np.where(li2[...,None],C(176,72,76),c); return c.astype(F),g.astype(F)
def pelo_c(q,f=True):
    """casquete, flequillo a mechones y patillas"""
    e=esp(q); x,y,z=q[...,0],q[...,1],q[...,2]; d=elip(q,(0,.034,-.020),(.1010,.1100,.1140)); d=res(d,elip(q,(0,-.030,.100),(.0745,.0960,.0850)),.010); d=np.maximum(d,-.085-y)
    for a,b,l,w in((-.066,-.070,.082,.017),(-.040,-.052,.056,.019),(-.012,-.022,.066,.018),(.016,.012,.048,.018),(.042,.050,.060,.019),(.068,.074,.084,.016)): d=np.minimum(d,cadena(q,[(a*.75,.108,.070,.016),(a,.070,.1020-.55*a*a*10,.95*w),(b,.074-l*.62,.1080-.60*b*b*10,.60*w),(b*1.06,.074-l,.1030-.60*b*b*10,.0020)],.010))
    for s in(1,-1): qq=q*V(s,1,1); d=np.minimum(d,cadena(qq,[(.088,.040,.040,.018),(.098,-.030,.046,.015),(.092,-.100,.040,.011),(.082,-.150,.050,.002)],.01))
    if f: a=np.arctan2(x,z+.02); d=d+.0022*np.sin(a*46+fbm(q,14,3)*5)
    return d
def melena(p,f=True):
    """cero en la nuca; vuela hacia atrás"""
    d=9.
    for i in range(17): a=i*2.399; r=((i*7)%17)/17; dx,dy=math.cos(a)*.060*(.3+r),math.sin(a)*.050*(.3+r); L=.62+.30*r; d=np.minimum(d,cadena(p,[(dx*.9,.02+dy,.02,.034),(dx*1.3,.035+dy*1.3,-.12,.036),(dx*1.9,-.02+dy*2.0,-.30-.06*r,.030),(dx*2.6,-.10+dy*3.0,-.30-L*.45,.020),(dx*3.4,-.13+dy*4.2,-.22-L,.003)],.018))
    return d-(.0045*np.sin((p[...,0]+p[...,1]*1.3)*190+fbm(p,14,3)*7)*.6 if f else 0)
def pinta_pelo(q,n): c,g=lleno(q,ROSA,.30); a=np.arctan2(q[...,0],q[...,2]+.02); s=np.sin(a*46+q[...,1]*20+fbm(q,14,3)*5); c=c*(.88+.13*s)[...,None]; br=np.exp(-((q[...,1]-.088)/.010)**2)*(q[...,2]>-.09); c,g=mezcla(c,g,br*ss(-.2,.5,s)*.55,C(255,232,238)); return aguada(c,q,n,.85,32),g
def pinta_mel(p,n): c,g=lleno(p,ROSA,.30); s=np.sin((p[...,0]+p[...,1]*1.3)*190+fbm(p,14,3)*7); c=c*(.84+.17*s)[...,None]; c,g=mezcla(c,g,ss(-.35,-.95,p[...,2])*.6,C(206,84,132)); return aguada(np.clip(c,0,1),p,n,.85,33),g
def chaco(q,f=True):
    """chacó ladeado: negro, chapa de estrella, cordón y penacho"""
    t=gira(gira(q,'x',-.16,(0,.10,0)),'z',.10,(0,.10,0)); y=t[...,1]; r=np.hypot(t[...,0],(t[...,2]+.012)/1.06); d=np.maximum(np.abs(r-it(y,[.095,.23],[.0955,.1120]))-.007,np.maximum(.095-y,y-.235)); d=np.minimum(d,np.maximum(r-.118,np.abs(y-.237)-.008)); d=np.minimum(d,np.maximum(np.abs(r-it(y,[.095,.23],[.0955,.1120])-.004)-.007,np.abs(y-.108)-.013)); vi=np.maximum(ext(np.sqrt((t[...,0]/1.12)**2+(t[...,2]-.055)**2)-.082,y-.098+.55*np.maximum(t[...,2]-.10,0),.0045,.003),.082-t[...,2]); d=np.minimum(d,vi); k=np.stack([t[...,0],y-.172,t[...,2]-.112],-1); an=np.arctan2(k[...,0],k[...,1]); rr=np.hypot(k[...,0],k[...,1]); es=np.maximum(rr-.022-.018*np.abs(np.cos(an*4))**3,np.abs(k[...,2]+.35*np.abs(k[...,0]))-.007); d=np.minimum(d,es)
    for i in range(3): s=np.linspace(-1.5,1.5,9); pts=[(math.sin(a)*(.110+.006*i),.195-.020*i-.030*math.cos(a)**2,math.cos(a)*(.116+.006*i)-.012) for a in s]; d=np.minimum(d,tubo(t,pts,.0032))
    pl=cadena(t,[(0,.235,.085,.010),(0,.30,.090,.026),(0,.37,.060,.034),(0,.425,.005,.026),(0,.440,-.050,.006)],.02); return np.minimum(d,pl-(.010*fbm(t,46,3) if f else 0))
def pinta_cha(q,n):
    t=gira(gira(q,'x',-.16,(0,.10,0)),'z',.10,(0,.10,0)); y=t[...,1]; c,g=tela(q,n,NEG*1.1,3); g=g+.12; c,g=mezcla(c,g,(np.abs(y-.108)<.014)|(np.abs(y-.237)<.010),ORO,.70); k=np.stack([t[...,0],y-.172,t[...,2]-.112],-1); c,g=mezcla(c,g,(np.hypot(k[...,0],k[...,1])<.042)&(k[...,2]>-.016),ORO,.85); c,g=mezcla(c,g,(np.hypot(k[...,0],k[...,1])<.012)&(k[...,2]>-.01),CR,.46); r=np.hypot(t[...,0],(t[...,2]+.012)/1.06); c,g=mezcla(c,g,(r>it(y,[.095,.23],[.0955,.1120])+.0085)&(y>.125)&(y<.215)&(np.hypot(k[...,0],k[...,1])>.044),C(246,238,226),.3); c,g=mezcla(c,g,(y>.248)|((y>.236)&(r<.05)),CR*1.15,.08); vi=(t[...,2]>.083)&(y<.100); c,g=mezcla(c,g,vi,C(30,28,34),.46); return aguada(np.clip(c,0,1),q,n,.6,34),g
h=Persona(J,Cara(.45,(252,214,190),(200,100,120),mujer=1),(0,2.325,.225),(0,-.10,1),(0,1,.12),.88,-.2,.26)
def casaca(p,f):
    d=h.tronco(p,.014); d=np.maximum(d,1.735+.10*np.maximum(-p[...,2],0)-p[...,1]); d=u(d,h.manga(p,0,1.86,.016),.028); d=u(d,h.manga(p,1,1.86,.016),.028); cu=cuello_camisa(loc(p,base(J['cue'],(0,-.2,1),(0,1,.35)))+V(0,.012,0),f,.048,.026,.15); d=np.minimum(d,cu); e=esp(p); ho=V(.160,2.105,.110); d=np.minimum(d,elip(e,tuple(ho),(.062,.026,.066)))
    return d-(caida(p,.005,24,3)+sum(arrugas(p,J['ho'][k],J['co'][k],(.2,.95),.005,.06,110,k)+arrugas(p,J['co'][k],J['mu'][k],(.1,.8),.004,.06,120,k) for k in(0,1)) if f else 0)
def pinta_cas(p,n):
    q=loc(p,h.bp); x=q[...,0]; y=q[...,1]; c,g=tela(p,n,BLA,5); g=g+.05; fr=q[...,2]>.02; tr=(np.abs(x)<.075+.10*np.clip(y,0,.2))&fr&(np.abs(p[...,0])<.13)&(p[...,1]>1.74); c,g=mezcla(c,g,tr,CR,.12); bo=tr&(np.abs(rep(y,.036))<.0052)&(np.abs(x)<.070+.10*np.clip(y,0,.2)); c,g=mezcla(c,g,bo,ORO,.70); c,g=mezcla(c,g,tr&(np.hypot(np.abs(x)-.062-.10*np.clip(y,0,.2),rep(y,.036))<.0085),ORO,.85); c,g=mezcla(c,g,fr&(np.abs(np.abs(x)-.078-.10*np.clip(y,0,.2))<.0045)&(p[...,1]>1.74)&(np.abs(p[...,0])<.14),ORO,.72)
    e=esp(p); d=lon(e-V(.160,2.105,.110)); c,g=mezcla(c,g,(elip(e,(.160,2.105,.110),(.062,.026,.066))<.004),ORO,.66); s=np.abs(np.sin(np.arctan2(e[...,2]-.11,e[...,0]-.16)*22)); c,g=mezcla(c,g,(d<.075)&(d>.046)&(p[...,1]<2.110)&(s>.6)&(e[...,0]>.13),C(150,108,40),.6); pu=lambda a,b:(lambda t:(t>.72)&(t<.95))(((p-V(*a))@(V(*b)-V(*a)))/float((V(*b)-V(*a))@(V(*b)-V(*a)))); L=(p[...,0]>.09)&(p[...,1]<1.90)&(p[...,2]>.18); R=(p[...,0]<-.50); k=(L&pu(J['co'][0],J['mu'][0]))|(R&pu(J['co'][1],J['mu'][1])); c,g=mezcla(c,g,k,CR,.12); cu=loc(p,base(J['cue'],(0,-.2,1),(0,1,.35))); c,g=mezcla(c,g,(np.hypot(cu[...,0],cu[...,2])<.075)&(cu[...,1]>-.030)&(cu[...,1]<.05),CR,.12); ci=(np.abs(loc(p,h.bq)[...,1]-.12)<.020)&(np.abs(p[...,0])<.2)&(p[...,1]<1.86); c,g=mezcla(c,g,ci,C(70,42,34),.32); c,g=mezcla(c,g,ci&(np.abs(p[...,0])<.026)&(p[...,2]>-.05),ORO,.85); return aguada(c,p,n,.8,41),g
def calzon(p,f): d=u(h.cadera(p,.014),np.maximum(h.tronco(p,.006),p[...,1]-1.76),.05); d=u(d,h.pernera(p,0,1.7,.010,(.078,.056,.046,.036)),.03); d=u(d,h.pernera(p,1,1.7,.010,(.078,.056,.046,.036)),.03); return d-(sum(arrugas(p,J['ca'][k],J['ro'][k],(.05,.95),.004,.06,100,k) for k in(0,1)) if f else 0)
def bota(p,f):
    d=9.
    for k in(0,1): a,b=V(*J['ro'][k]),V(*J['to'][k]); m=a+(b-a)*F(.20); d=np.minimum(d,caps(p,tuple(m),tuple(b),.0560,.0385)); w=p-a; t=(w@(b-a))/float((b-a)@(b-a)); r=lon(w-t[...,None]*(b-a)); d=np.minimum(d,np.maximum(np.abs(r-.0590)-.006,np.abs(t-.20)-.030)); d=np.minimum(d,np.minimum(*zapato(p,J['to'][k],J['pie'][k],e=.90,cana=.04)))
    return d
def pinta_bot(p,n): c,g=lleno(p,C(34,30,36),.47); return aguada(c,p,n,.5,42),g
def guante(p,f): return u(h.mano(p,0),caps(p,tuple(V(*J['co'][0])*F(.22)+V(*J['mu'][0])*F(.78)),J['mu'][0],.036,.030),.014)
A=Ropa(); A.pon(casaca,pinta_cas).pon(calzon,lambda p,n:(aguada(tela(p,n,C(58,54,66),5)[0],p,n,.8,43),np.full(len(p),.16,F))).pon(bota,pinta_bot).pon(guante,lambda p,n:(aguada(tela(p,n,C(250,248,244),5)[0],p,n,.7,44),np.full(len(p),.10,F)))
# mano derecha con el revólver: cero en la muñeca; el brazo viene de −z… apunta a +z
def mano_r(p,f=True): return u(agarre(p,(0,-.020,.075),(0,.90,.42),(0,.42,-.90),.017,.96,1),caps(p,(0,0,-.09),(0,.0,.02),.034,.027),.016)
def revolver(p,f=True):
    q=p-V(0,.045,.080); d=cil(q,(0,.030,.055),(0,.030,.330),.0125,.002); d=np.minimum(d,caja(q,(0,.045,.195),(.0045,.006,.135),.002)); d=np.minimum(d,cil(q,(0,.010,.10),(0,.010,.215),.0065,.002)); tb=cil(q,(0,.016,.000),(0,.016,.072),.0265,.004); a=np.arctan2(q[...,0],q[...,1]-.016); r=np.hypot(q[...,0],q[...,1]-.016); tb=np.maximum(tb,-(np.sqrt((ang(a,6)*r)**2+(r-.031)**2)-.0095)) if f else tb; d=np.minimum(d,tb); d=np.minimum(d,caja(q,(0,.040,.035),(.0085,.006,.055),.003)); d=np.minimum(d,caja(q,(0,.012,-.012),(.0095,.026,.014),.005)); d=np.minimum(d,cadena(q,[(0,.000,-.018,.0150),(0,-.045,-.034,.0155),(0,-.095,-.046,.0180)],.01)); d=np.minimum(d,cadena(q,[(0,.030,-.020,.007),(0,.056,-.038,.005),(0,.060,-.052,.0045)],.005)); g_=np.maximum(np.abs(np.hypot(q[...,1]+.026,q[...,2]-.012)-.022)-.0035,np.abs(q[...,0])-.005); d=np.minimum(d,g_); d=res(d,cil(q,(0,.030,.30),(0,.030,.36),.007,.001)); return np.minimum(d,caja(q,(0,.054,.322),(.002,.007,.007),.001))
def pinta_rev(p,n):
    q=p-V(0,.045,.080); m=mano_r(p)<revolver(p); c,g=lleno(p,C(196,198,206),.93); c,g=mezcla(c,g,ss(.45,.7,fbm(p,60,3))*.35,C(120,124,136),.8); cu=(q[...,1]<-.012)&(q[...,2]<-.012); c,g=mezcla(c,g,cu,C(120,62,36),.42); w=tela(p,n,C(250,248,244),5)[0]; pu=p[...,2]<-.045; c=np.where(m[...,None],np.where(pu[...,None],CR,w),c); g=np.where(m,.10,g); return aguada(c,p,n,.5,45),g
def capa(p,f=True):
    """capita roja que ondea; cero en los hombros"""
    z=p[...,2]; t=np.clip(-z/.62,0,1); w=.155+.14*t; y0=-.03-.22*t+.05*np.sin(t*5); on=.020*np.sin(p[...,0]*26+z*7)*t; d=np.maximum(np.maximum(np.abs(p[...,1]-y0-on-.6*np.maximum(.05-t,0)*0)-.0065,np.abs(p[...,0])-w),np.maximum(z-.02,-.62-.030*np.cos(p[...,0]*30)-z)); return d*.8
def pinta_capa(p,n): c,g=tela(p,n,CR,4); k=np.minimum(.155+.14*np.clip(-p[...,2]/.62,0,1)-np.abs(p[...,0]),.62+p[...,2]); c,g=mezcla(c,g,np.abs(k-.030)<.010,ORO,.62); c,g=mezcla(c,g,(n[...,1]<-.2),C(92,14,34)); return aguada(c,p,n,.75,46),g
HC_=['tronco','cuello','cabeza']+[a+'_'+l for a in('fbr','fca','fpe','hmu','hga','hca','hpe') for l in('i','d')]
def hue_c(P):
    P=P.astype(F); y,z=P[:,1],P[:,2]; W=np.zeros((len(P),17),F); l=(P[:,0]<0).astype(int); i=np.arange(len(P)); e=esp(P)
    ne=ss(1.30,1.62,y*.6+(z-.42)*.9+.42)*(z>.30); he=ss(.93,1.05,z*.8+(y-1.80)*.35+.18)*ss(1.5,1.6,y); 
    fr=(z>.05)&(z<.62)&(y<1.30); hi=(z<-.20); wf=np.where(fr,ss(1.16,.94,y),0.); wh=np.where(hi,ss(1.26,.98,y-.10*np.clip(-z-.5,0,1)),0.); lat=ss(-.005,.030,e[:,0]); lat=lat*1.; ce=ss(.27,.13,np.abs(z-.39))*ss(.0,.075,e[:,0]); wf=wf*np.where(y<.80,1.,ce); wh=wh*np.where(y<.80,1.,lat); W[:,0]=(1-ne)*(1-wf-wh); W[:,1]=ne*(1-he)*(1-wf); W[:,2]=ne*he*(1-wf)
    k=ss(.605,.515,y); f_=ss(.235,.165,y); W[i,3+l]=wf*(1-k); W[i,5+l]=wf*k*(1-f_); W[i,7+l]=wf*f_
    t=ss(1.00,.86,y); k=ss(.640,.535,y); f_=ss(.245,.175,y); W[i,9+l]=wh*(1-t); W[i,11+l]=wh*t*(1-k); W[i,13+l]=wh*k*(1-f_); W[i,15+l]=wh*f_
    o=np.argsort(-W,1)[:,:4]; w=np.take_along_axis(W,o,1); return o,w/np.maximum(w.sum(1),1e-6)[:,None]
def hue_s(P):
    """silla y arreos: solo tronco, cuello y cabeza (el estribo y la cincha no se van con las patas)"""
    P=P.astype(F); y,z=P[:,1],P[:,2]; W=np.zeros((len(P),4),F); ne=ss(1.30,1.62,y*.6+(z-.42)*.9+.42)*(z>.30); he=ss(.93,1.05,z*.8+(y-1.80)*.35+.18)*ss(1.5,1.6,y); W[:,0]=1-ne; W[:,1]=ne*(1-he); W[:,2]=ne*he; return np.tile(np.arange(4),(len(P),1)),W
HJ_=['tronco','torso','brazo','ante']
def hue_j(P):
    P=P.astype(F); W=np.zeros((len(P),4),F); x,y,z=P[:,0],P[:,1],P[:,2]; to=ss(1.70,1.86,y+.25*np.clip(z,0,.1)); br=ss(-.115,-.205,x)*ss(1.94,2.00,y)*(z>-.05); an=ss(-.385,-.455,x); W[:,0]=1-to; W[:,1]=to*(1-br); W[:,2]=to*br*(1-an); W[:,3]=to*br*an; return np.tile(np.arange(4),(len(P),1)),W/np.maximum(W.sum(1),1e-6)[:,None]
if __name__=='__main__':
    E=1.25; v=Vehiculo('amazona',E,1792); f0=lambda f:(lambda p:f(p,False))
    v.pon('caballo',f0(cuerpo_c),(-.30,-.02,-.92),(.30,2.12,1.62),.0110,9500,pinta_cab,cuerpo_c,1.0,ao=.08); v.pon('silla',f0(arreos),(-.40,.86,-.56),(.40,2.0,1.46),.0085,4200,pinta_arr,arreos,1.0,sombra=lambda p:np.minimum(cuerpo_c(p,False),arreos(p,False)),ao=.04)
    v.pon('crin',f0(crin),(-.14,1.34,.02),(.14,2.12,1.20),.0085,2400,pinta_crin,crin,.85,ao=.05); v.pon('cola',f0(cola),(-.36,.80,-1.68),(.36,1.72,-.66),.0095,2000,pinta_crin,cola,.8,ao=.05)
    v.pon('jinete',lambda p:np.maximum(A.campo(False)(p),-.655-p[...,0]+.0),(-.70,.86,-.40),(.42,2.24,.56),.0085,9000,A.pinta,lambda p:np.maximum(A.campo()(p),-.655-p[...,0]),1.25,ao=.06)
    v.pon('mano',lambda p:np.minimum(mano_r(p,False),revolver(p,False)),(-.07,-.10,-.10),(.07,.13,.42),.0050,2600,pinta_rev,lambda p:np.minimum(mano_r(p),revolver(p)),1.6,ao=.03)
    fa=CaraA(); K=Ropa(); K.pon(lambda q,f:fa.carne(q,f),fa.pinta).pon(pelo_c,pinta_pelo).pon(chaco,pinta_cha); v.pon('cabeza',lambda q:np.maximum(K.campo(False)(q),-.170-q[...,1]),(-.15,-.18,-.16),(.15,.47,.20),.0052,8200,K.pinta,lambda q:np.maximum(K.campo()(q),-.170-q[...,1]),2.4,ao=.03)
    v.pon('melena',f0(melena),(-.34,-.52,-1.2),(.34,.42,.08),.0088,3600,pinta_mel,melena,.95,ao=.05); v.pon('capa',capa,(-.32,-.36,-.68),(.32,.06,.04),.0095,900,pinta_capa,None,.9,ao=.03)
    G=(.40,.10,.12)
    for s in(1,-1): v.tubo('riendas',curva([(s*.090,1.690,1.330),(s*.135,1.62,1.00),(s*.115,1.70,.66),(.10+s*.012,1.775,.445)],6),.0055,G,.3,5)
    o=lambda c:(lambda q:q+np.array(c)*E); RY=np.array([[0,0,1],[0,1,0],[-1,0,0]],float); v.guarda(lejos=4200,huesos={'caballo':hue_c,'silla':hue_s,'jinete':hue_j},poses={'mano':lambda q:q@np.array([[0,0,1],[0,1,0],[-1,0,0]])+np.array(BM)*E,'cabeza':o((0,2.325,.225)),'melena':o((0,2.345,.115)),'capa':o((0,2.12,.02))})
