"""El caballo negro desbocado de la Coronela, con su silla y sus arreos. Ella va en coronela.py"""
from persona import *
from luna import aguada
CR=C(168,24,44); AZ=C(30,40,82); ORO=C(232,184,78); NEG=C(38,36,46); BLA=C(240,236,232); ROSA=C(244,142,168); PIE_=C(252,214,190)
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
    q=e-V(.300,.93,.02); d=np.minimum(d,cil(p,(-.215,1.560,-.375),(.215,1.560,-.375),.066,.012)); d=np.minimum(d,np.maximum(cil(p,(-.3,1.560,-.375),(.3,1.560,-.375),.0705,.004),np.abs(x-.125)-.011))          # petate
    return np.minimum(d,np.minimum(np.maximum(np.abs(np.hypot(q[...,0],q[...,1]*.85)-.062)-.007,np.maximum(np.abs(q[...,2])-.018,-.045-q[...,1])),caja(e,(.300,.880,.02),(.055,.007,.040),.005)))
def pinta_cab(p,n):
    b=cuerpo_c(p,False); e=esp(p); x,y,z=e[...,0],p[...,1],p[...,2]; c,g=lleno(p,C(48,42,54),.36); c=c*(.86+.28*fbm(p*V(2,9,9),3,3))[...,None]; c,g=mezcla(c,g,ss(.0,.5,-n[...,1])*.35,C(70,48,56)); ce=casco_(p)<.004; c,g=mezcla(c,g,ce,C(96,80,72),.3); pf=(z<0)|(p[...,0]>0); c,g=mezcla(c,g,(y>.092)*ss(.36,.30,y+.03*fbm(p,30,3))*pf,C(232,226,222),.2); h=(p-V(0,1.83,1.10)); m=h@V(0,-.42,.907); bl=(x<.026+.018*np.sin(m*14+1)+.010*fbm(p,40,2))&(z>1.0)&(n[...,1]*.9+n[...,2]*.42>.35); c,g=mezcla(c,g,bl,C(240,236,232),.2); c,g=mezcla(c,g,(m>.33)*.5,C(96,66,72)); 
    oj=bola(e,(.0745,1.868,1.150),.0265)<.0022; r=np.hypot(z-1.156,y-1.868); c=np.where(oj[...,None],np.where((r<.0085)[...,None],C(20,8,12),np.where((r<.019)[...,None],C(226,64,40),C(240,226,216))),c); g=np.where(oj,.49,g); c=np.where((oj&(np.hypot(z-1.163,y-1.876)<.0045))[...,None],1.,c); c,g=mezcla(c,g,elip(e,(.046,1.688,1.505),(.017,.021,.026))<.004,C(120,40,48),.2)
    c=aguada(c,p,n,.75,21); return c,g
def pinta_arr(p,n):
    e=esp(p); x,y,z=e[...,0],p[...,1],p[...,2]; b=cuerpo_c(p,False); c,g=cuero(p,n,(96,52,36),3); k=caja2(z+.10,y-1.22,.36,.30,.08); pt=np.hypot(y-1.560,z+.375)<.069; ma=(b<.0235)&~pt&(k<.004)&(z<.30)&(z>-.50)&(np.abs(z-.10)>.032); c,g=mezcla(c,g,ma,AZ,.10); c,g=mezcla(c,g,ma&(k>-.040),CR,.10); c,g=mezcla(c,g,ma&(np.abs(k+.050)<.009),ORO,.62); q=np.hypot(z+.36,y-1.06); st=np.abs(ang(np.arctan2(z+.36,y-1.06),8))*q; c,g=mezcla(c,g,ma&(q<.060)&(st<.014*(1-q/.07)+.003),ORO,.65); ro=((z>.30)&(y<1.45)|(z>.98)); c,g=mezcla(c,g,ro,CR*.85,.30); c,g=mezcla(c,g,pt&(np.abs(x-.125)>.012),AZ,.08); es_=np.hypot(y-1.560,z+.375); c,g=mezcla(c,g,pt&(x>.211)&(np.abs(np.sin(es_*230+np.arctan2(y-1.560,z+.375)))<.35),CR,.08); me=(toro(e,(.082,1.690,1.330),(1,0,0),.026,.0055)<.003)|((y<1.01)&(x>.22)); c,g=mezcla(c,g,me,C(214,210,206),.93); return aguada(c,p,n,.7,22),g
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
# ------------------------------------------------ el revólver (lo monta coronela.py en su mano)
def revolver(p,f=True):
    q=p-V(0,.045,.080); d=cil(q,(0,.030,.055),(0,.030,.330),.0125,.002); d=np.minimum(d,caja(q,(0,.045,.195),(.0045,.006,.135),.002)); d=np.minimum(d,cil(q,(0,.010,.10),(0,.010,.215),.0065,.002)); tb=cil(q,(0,.016,.000),(0,.016,.072),.0265,.004); a=np.arctan2(q[...,0],q[...,1]-.016); r=np.hypot(q[...,0],q[...,1]-.016); tb=np.maximum(tb,-(np.sqrt((ang(a,6)*r)**2+(r-.031)**2)-.0095)) if f else tb; d=np.minimum(d,tb); d=np.minimum(d,caja(q,(0,.040,.035),(.0085,.006,.055),.003)); d=np.minimum(d,caja(q,(0,.012,-.012),(.0095,.026,.014),.005)); d=np.minimum(d,cadena(q,[(0,.000,-.018,.0150),(0,-.045,-.034,.0155),(0,-.095,-.046,.0180)],.01)); d=np.minimum(d,cadena(q,[(0,.030,-.020,.007),(0,.056,-.038,.005),(0,.060,-.052,.0045)],.005)); g_=np.maximum(np.abs(np.hypot(q[...,1]+.026,q[...,2]-.012)-.022)-.0035,np.abs(q[...,0])-.005); d=np.minimum(d,g_); d=res(d,cil(q,(0,.030,.30),(0,.030,.36),.007,.001)); return np.minimum(d,caja(q,(0,.054,.322),(.002,.007,.007),.001))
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
if __name__=='__main__':
    E=1.25; v=Vehiculo('amazona',E,1536); f0=lambda f:(lambda p:f(p,False))
    v.pon('caballo',f0(cuerpo_c),(-.30,-.02,-.92),(.30,2.12,1.62),.0110,9500,pinta_cab,cuerpo_c,1.0,ao=.08); v.pon('silla',f0(arreos),(-.40,.86,-.56),(.40,2.0,1.46),.0085,4200,pinta_arr,arreos,1.0,sombra=lambda p:np.minimum(cuerpo_c(p,False),arreos(p,False)),ao=.04)
    v.pon('crin',f0(crin),(-.14,1.34,.02),(.14,2.12,1.20),.0085,2400,pinta_crin,crin,.85,ao=.05); v.pon('cola',f0(cola),(-.36,.80,-1.68),(.36,1.72,-.66),.0095,2000,pinta_crin,cola,.8,ao=.05)
    G=(.40,.10,.12)
    for s in(1,-1): v.tubo('riendas',curva([(s*.090,1.690,1.330),(s*.135,1.62,1.00),(s*.115,1.70,.66),(.10+s*.012,1.775,.445)],6),.0055,G,.3,5)
    v.guarda(lejos=2600,huesos={'caballo':hue_c,'silla':hue_s})
