"""La Avestruza: moto de una rueda hecha con una bombona de butano, un tubo de aspiradora y un cono de obra; la lleva un mecánico de barrio (diseño propio)"""
from persona import *
NAR=C(232,112,28); DV='/usr/share/fonts/truetype/google-fonts/ofl/anton/Anton-Regular.ttf'
RW=.36
def rueda(p,f=True):
    x=np.abs(p[...,0]); y,z=p[...,1],p[...,2]; r=np.hypot(y,z); a=np.arctan2(z,y); fl=it(r,[0,.245,.30,.345,.36],[.050,.050,.068,.058,.040]); d=-u(-(np.abs(r-.303)-.057),-(x-fl),.022)
    if f: s=ang(a+np.sign(p[...,0])*.10,18)*r; t=np.minimum(np.abs(s)-.013,x-.010); d=np.maximum(d,-np.maximum(t,(RW-.026)-r))
    d=np.minimum(d,np.maximum(np.abs(r-.243)-.011,x-.038)); d=np.minimum(d,cil(p,(-.065,0,0),(.065,0,0),.040,.006)); return np.minimum(d,np.maximum(np.abs(p[...,0]-.045)-.004,np.abs(r-.075)-.020))
def pinta_ru(p,n): r=np.hypot(p[...,1],p[...,2]); c,g=goma(p,n,3); return mezcla(c,g,r<.256,C(176,174,170),.82)
BO=[(0,1.10,-.40),(0,1.10,.30)]
def bombona(p,f=True):
    z=p[...,2]; r=np.hypot(p[...,0],p[...,1]-1.10); d=cil(p,BO[0],BO[1],.195,.05); d=u(d,elip(p,(0,1.10,.30),(.190,.190,.13)),.03); d=u(d,elip(p,(0,1.10,-.40),(.190,.190,.10)),.03)
    if f: d=bulto(d,np.abs(z+.05)-.0,.010,.007); d=d+.018*np.exp(-((p[...,0]-.14)**2+(p[...,1]-1.02)**2+(z-.12)**2)/.0040)+.014*np.exp(-((p[...,0]+.17)**2+(p[...,1]-1.16)**2+(z+.20)**2)/.0050)
    d=np.minimum(d,np.maximum(np.abs(np.hypot(p[...,0],p[...,1]-1.10)-.125)-.010,np.abs(z+.50)-.055)); 
    for zz in(-.24,.14): d=np.minimum(d,np.maximum(np.abs(r-.202)-.006,np.abs(z-zz)-.020))
    return d
def pinta_bom(p,n):
    z=p[...,2]; c,g=chapa(p,n,NAR,.55,.55,.38,5,.8,1.4); c,g=mezcla(c,g,np.abs(z+.05)<.055,C(226,222,210),.36); r=np.hypot(p[...,0],p[...,1]-1.10); c,g=mezcla(c,g,(r>.199)&((np.abs(z+.24)<.022)|(np.abs(z-.14)<.022)),C(120,118,112),.7); rx=np.where(p[...,0]>0,-z,z); la=np.abs(p[...,0])>.12; k=np.hypot(rx-np.where(p[...,0]>0,-.03,.03)*0-np.where(p[...,0]>0,.05,-.05)*1.,p[...,1]-1.10)<.098; c,g=mezcla(c,g,la&k,C(236,232,220),.36); return mezcla(c,g,la*rotulo(rx,p[...,1],'13',.125,.05*np.where(p[...,0]>0,1.,-1.),1.10,fuente=DV),C(36,30,30),.3)
def pata(p,f=True):
    """bastidor y pata de pájaro: cadera, rodilla para atrás, tobillo en el buje"""
    e=esp(p); d=cadena(e,[(.085,.92,-.10,.040),(.100,.74,-.34,.038)],.02); d=np.minimum(d,cadena(e,[(.100,.74,-.34,.036),(.082,.36,0,.030)],.02)); d=np.minimum(d,cil(p,(-.135,.74,-.34),(.135,.74,-.34),.048,.008)); d=np.minimum(d,cil(p,(-.115,.36,0),(.115,.36,0),.034,.006)); d=np.minimum(d,cil(p,(-.12,.92,-.10),(.12,.92,-.10),.050,.008))
    q=e; a,b=V(.105,.885,.02),V(.100,.50,-.10); L=float(np.linalg.norm(b-a)); ee=(b-a)/L; w=q-a; t=w@ee; r=lon(w-t[...,None]*ee); d=np.minimum(d,np.maximum(r-.014,np.maximum(-t,t-L))); u1=V(0,0,1)-ee*ee[2]; u1/=np.linalg.norm(u1); u2=np.cross(ee,u1); an=np.arctan2(w@u2,w@u1); s=rep(t-an/math.tau*.045,.045); mu=np.hypot(r-.034,s*.95)-.0075; d=np.minimum(d,np.maximum(mu,np.maximum(.05-t,t-L+.05)))
    d=np.minimum(d,caja(p,(0,.93,-.05),(.085,.045,.30),.015)); d=np.minimum(d,cil(e,(.10,.80,.12),(.27,.80,.12),.017,.004)); return np.minimum(d,caps(e,(.20,.80,.12),(.27,.80,.12),.024))
def pinta_pata(p,n):
    c,g=vieja_(p,n); e=esp(p); a,b=V(.105,.885,.02),V(.100,.50,-.10); L=float(np.linalg.norm(b-a)); ee=(b-a)/L; w=e-a; t=w@ee; r=lon(w-t[...,None]*ee); c,g=mezcla(c,g,(r>.022)&(r<.046)&(t>.04)&(t<L-.04),C(196,34,28),.45); return mezcla(c,g,(np.abs(p[...,0])>.19),C(30,28,28),.15)
def vieja_(p,n): c,g=metal(p,n,(92,88,84),.58,3,.6); a=fbm(p,11,4); return mezcla(c,g,ss(.45,.62,a)*.7,C(112,70,44),.12)
def motor(p,f=True):
    y,z=p[...,1],p[...,2]; q=gira(p,'x',.55,(0,.90,.16)); t=q[...,1]-.90; al=.030*ss(.0066,.004,np.abs(rep(t,.022))) if f else .015; cy=np.maximum(np.maximum(np.hypot(q[...,0],q[...,2]-.16)-.058-al,-.02-t),t-.13); d=np.minimum(cy,u(cil(p,(-.075,.86,.10),(.075,.86,.10),.085,.02),elip(p,(0,.86,-.02),(.07,.07,.12)),.03)); d=np.minimum(d,cil(p,(.075,.86,.10),(.098,.86,.10),.062,.01)); d=np.minimum(d,cadena(p,[(-.03,.82,.27,.020),(-.10,.72,.34,.020),(-.16,.72,.16,.020),(-.185,.86,-.10,.021)],.02)); m=cadena(p,[(-.195,.88,-.12,.030),(-.205,.92,-.20,.050),(-.215,1.02,-.52,.052),(-.215,1.05,-.60,.026)],.01); return np.minimum(d,m)
def pinta_mot(p,n): c,g=metal(p,n,(150,148,144),.7,7,.5); c,g=mezcla(c,g,(p[...,0]<-.08),C(136,108,84),.66); return mezcla(c,g,(np.abs(p[...,0])<.1)&(ss(.4,.6,fbm(p,9,3))>.5),C(56,50,46),.3)
def asiento(p,f=True): d=u(elip(p,(0,1.325,-.18),(.135,.050,.22)),elip(p,(0,1.365,-.36),(.125,.065,.075)),.05); return d-(.016*(fbm(p,34,3,3)-.4) if f else 0)
def cola(p,f=True):
    """plumero de colores"""
    d=9.
    for i in range(16): a=i*2.399; r=.35+.65*((i*7)%16)/16; dx,dy=math.cos(a)*r*.20,math.sin(a)*r*.17; A=(0,1.16,-.50); B=(dx,1.36+dy,-.80-.10*(1-r)); d=u(d,caps(p,A,B,.018,.046),.012)
    return d-(.020*(fbm(p,60,3,3)-.4) if f else 0)
def pinta_cola(p,n): i=np.floor(np.arctan2(p[...,1]-1.32-(p[...,2]+.65)*-.5,p[...,0])*3.2).astype(int)%5; P=np.array([C(226,60,60),C(250,196,50),C(60,150,210),C(90,180,90),C(230,120,180)]); c=P[i]*(.7+.5*fbm(p,50,4))[...,None]; return c.astype(F),np.full(len(p),.05,F)
# cuello: cero en su base, en la boca de la bombona
CU=curva([(0,.0,-.06),(0,-.02,.10),(0,.06,.24),(0,.24,.31),(0,.44,.27),(0,.62,.27)],7)
def cuello(p,f=True):
    P=np.array(CU,F); d=np.full(p.shape[:-1],9.,F); s=np.zeros(p.shape[:-1],F); L=0.
    for a,b in zip(P[:-1],P[1:]): l=float(np.linalg.norm(b-a)); h=np.clip(((p-a)@(b-a))/(l*l),0,1); q=lon(p-a-h[...,None]*(b-a)); m=q<d; s=np.where(m,L+h*l,s); d=np.where(m,q,d); L+=l
    r=it(s,[0,L*.5,L],[.070,.052,.046]); d=d-r-(.0075*np.sin(s*math.tau/.030) if f else 0.); return d
def cabeza_a(p,f=True):
    """un faro viejo con dos ojos, y el cono de pico"""
    q=p-V(0,.70,.29); d=u(elip(q,(0,.0,.0),(.105,.095,.13)),elip(q,(0,-.05,-.04),(.06,.07,.07)),.03); d=np.minimum(d,np.maximum(np.abs(q[...,1]-.01)-.006,elip(q,(0,.01,.0),(.112,.4,.137)))); e=esp(q); 
    a,b,k=faro(e,(.075,.040,.085),(.42,.10,1),.052,.06); d=np.minimum(d,np.minimum(np.minimum(a,b),k)); t=np.clip((q[...,2]-.11)/.29,0,1); r=np.hypot(q[...,0],q[...,1]+.030+.02*t); co=np.maximum(r-(.066-.052*t),np.maximum(.09-q[...,2],q[...,2]-.40))*.95; d=np.minimum(d,co); d=np.minimum(d,caja(q,(0,-.030,.105),(.085,.080,.008),.012)); 
    for k_ in(-.03,0,.03): d=np.minimum(d,caps(q,(k_,.085,-.03),(k_*2.2,.17+.02*(k_==0),-.12),.006))
    return d
def pinta_cu(p,n):
    c,g=lleno(p,C(44,44,48),.28); q=p-V(0,.70,.29); e=esp(q); a,b,k=faro(e,(.075,.040,.085),(.42,.10,1),.052,.06); hd=cabeza_a(p,False)<.006; w=chapa(p*2,n,C(74,142,132),.3,.45,.40,6,-3,-2); c=np.where(hd[...,None],w[0],c); g=np.where(hd,w[1],g); t=q[...,2]; r=np.hypot(q[...,0],q[...,1]+.035); pi=(t>.095)&(r<.10)&hd; c,g=mezcla(c,g,pi,np.where(((np.abs(t-.20)<.026)|(np.abs(t-.31)<.018))[...,None],C(240,238,232),C(240,92,24)),.34); i=np.argmin(np.stack([a,b,k]),0); m=np.minimum(np.minimum(a,b),k)<.0035; l,_=pinta_faro(e,(.075,.040,.085),(.42,.10,1),.052); c=np.where((m&(i==1))[...,None],C(206,206,206),c); hh=np.hypot(e[...,0]-.082,e[...,1]-.044)<.017; c=np.where((m&(i==2))[...,None],np.where(hh[...,None],C(20,18,18),l*V(1.05,1.02,.86)),c); g=np.where(m,np.choose(i,[g,.85,.49]),g); return np.clip(c,0,1).astype(F),g.astype(F)
if __name__=='__main__':
    E=1.25; v=Vehiculo('avestruz',E,1280); f0=lambda f:(lambda p:f(p,False))
    v.pon('rueda',f0(rueda),(-.10,-.38,-.38),(.10,.38,.38),.0085,2600,pinta_ru,rueda,1.0,ao=.04)
    v.pon('caja',f0(bombona),(-.24,.86,-.58),(.24,1.34,.46),.0105,1800,pinta_bom,bombona,1.1,ao=.05); v.pon('caja',f0(pata),(-.30,.28,-.42),(.30,1.0,.28),.0085,2600,pinta_pata,pata,1.0,ao=.05); v.pon('caja',f0(motor),(-.30,.66,-.66),(.14,1.12,.40),.0085,1900,pinta_mot,motor,.95,ao=.05)
    v.pon('caja',f0(asiento),(-.18,1.24,-.48),(.18,1.46,.08),.0095,600,lambda p,n:(lambda c,g:(c*(.6+.8*fbm(p,60,3))[...,None],g))(*lleno(p,C(214,200,172),.03)),asiento,1.0,ao=.03); v.pon('caja',f0(cola),(-.30,1.08,-1.02),(.30,1.66,-.44),.0100,1800,pinta_cola,cola,.9,ao=.05)
    v.pon('cuello',f0(cuello),(-.10,-.12,-.10),(.10,.72,.42),.0070,1700,pinta_cu,cuello,1.0,ao=.03); v.pon('cuello',f0(cabeza_a),(-.17,.54,.12),(.17,.94,.72),.0068,2600,pinta_cu,cabeza_a,1.3,ao=.03)
    T=lambda k,pts,r,c=(.09,.09,.09),g=.3,l=6:v.tubo(k,pts,r,c,g,l)
    for s in(1,-1): T('caja',curva([(0,1.27,.30),(s*.10,1.36,.30),(s*.20,1.47,.26),(s*.30,1.47,.16)],4),.013,(.72,.71,.68),.85); T('caja',[(s*.245,1.47,.21),(s*.335,1.47,.13)],.020,(.10,.09,.09),.15); T('caja',[(s*.24,1.50,.23),(s*.32,1.50,.15)],.006,(.7,.7,.7),.8)
    T('caja',[(0,1.18,-.50),(0,1.10,-.62)],.030,(.86,.10,.08),.46,8); T('caja',curva([(.05,1.28,.26),(.12,1.15,.36),(.07,.98,.26)],4),.007); T('cuello',curva([(.05,-.02,.0),(.085,.10,.20),(.07,.36,.32),(.06,.62,.24)],4),.007,(.55,.14,.10))
    for t in(.35,.62): q=np.array(CU[int(len(CU)*t)]); v.aro('cuello',tuple(q),(0,.8,.2),.060,.006,(.75,.74,.70),.5,14,4)
    # el mecánico: mono gris azulado lleno de grasa, camiseta de tirantes, barba de tres días y gorra de camionero
    J=dict(pel=(0,1.435,-.17),pec=(0,1.735,-.105),cue=(0,1.930,-.045),mira=(0,-.10,1),ho=[(.185,1.865,-.08),(-.185,1.865,-.08)],co=[(.330,1.665,.03),(-.330,1.665,.03)],mu=[(.305,1.525,.115),(-.305,1.525,.115)],ca=[(.090,1.425,-.12),(-.090,1.425,-.12)],ro=[(.250,1.185,.200),(-.250,1.185,.200)],to=[(.225,.880,.055),(-.225,.880,.055)],pie=[(.10,-.12,1),(-.10,-.12,1)],bar=[((.290,1.470,.170),(.72,0,-.64),(0,1,.15),1),((-.290,1.470,.170),(-.72,0,-.64),(0,1,.15),1)],rb=.019)
    ca=Cara(.62,(206,150,116),(74,58,46),barba=.95,corte=.35,delgado=.6,sonrisa=.2); h=Persona(J,ca,(0,2.085,.012),(0,-.12,1),(0,1,.06),.98,1.1); A=Ropa(); MO=C(78,96,112)
    def mono(p,f):
        d=u(h.tronco(p,.020),h.cadera(p,.028),.06)
        for k in(0,1): d=u(d,h.manga(p,k,1.45,.022),.03); d=u(d,h.pernera(p,k,1.90,.024),.035)
        z_=np.where(p[...,2]>-.05,np.abs(p[...,0])-.012-.20*np.maximum(p[...,1]-1.74,0),9.); d=res(d,np.maximum(z_,1.70-p[...,1]),.004); return d-(caida(p,.009,22,3)+sum(arrugas(p,J['ho'][k],J['co'][k],(.2,.95),.007,.08,90,k)+arrugas(p,J['ca'][k],J['ro'][k],(.1,.95),.009,.09,80,k) for k in(0,1)) if f else 0)
    def p_mono(p,n): c,g=tela(p,n,MO,5); c,g=mezcla(c,g,ss(.54,.66,fbm(p,8,3))*.75,C(34,30,28),.12); c,g=mezcla(c,g,ss(.60,.68,fbm(p,17,7))*.6,C(28,24,22),.2); q=loc(p,h.bp); pa=caja2(q[...,0]-.075,q[...,1]-.02,.045,.026,.004); c,g=mezcla(c,g,(pa<0)&(q[...,2]>0),C(232,226,210)); return mezcla(c,g,(pa<-.006)&(q[...,2]>0)&(np.abs(rep(q[...,0],.016))<.004)&(np.abs(q[...,1]-.02)<.010),C(190,36,30))
    def cam(p,f): return np.maximum(h.tronco(p,.008),1.66-p[...,1])
    def bota(p,f): return np.minimum.reduce([np.minimum(*zapato(p,J['to'][k],J['pie'][k],e=1.12,cana=.05)) for k in(0,1)])
    def pi(p,f): return np.minimum(*[u(h.mano(p,k),caps(p,tuple(V(*J['co'][k])*F(.6)+V(*J['mu'][k])*F(.4)),J['mu'][k],.036,.028),.014) for k in(0,1)])
    A.pon(mono,p_mono).pon(cam,lambda p,n:(lambda c,g:mezcla(c,g,ss(.55,.68,fbm(p,14,3))*.5,C(120,104,80)))(*tela(p,n,C(222,216,202),3))).pon(bota,lambda p,n:cuero(p,n,(58,42,32),3)).pon(pi,lambda p,n:(lambda c,g:mezcla(c,g,ss(.52,.66,fbm(p,26,3))*.6,C(40,32,28)))(*h.piel(p,n)))
    v.pon('caja',A.campo(False),(-.44,.78,-.34),(.44,2.02,.32),.0098,5200,A.pinta,A.campo(),1.0,ao=.07)
    def gorra_c(q,f=True):
        d=elip(q,(0,.070,-.010),(.099,.092,.115)); d=np.maximum(d,.046-q[...,1]); x,y,z=q[...,0],q[...,1],q[...,2]; vi=ext(np.sqrt((x/1.10)**2+(z-.080)**2)-.082,y-.056+.10*np.maximum(z-.09,0)+x*x*3.4,.004,.002); vi=np.maximum(vi,.075-z); d=u(d,vi,.006); return np.minimum(d,bola(q,(0,.163,-.010),.009)) if f else d
    def p_gorra(q,n):
        x,y,z=q[...,0],q[...,1],q[...,2]; fr=(z>.018+.25*np.maximum(np.abs(x)-.05,0)); c,g=tela(q,n,np.where(fr[...,None],C(238,234,224),C(196,32,28)),4); vi=(np.sqrt((x/1.10)**2+(z-.080)**2)<.084)&(y<.064)&(z>.078); c,g=mezcla(c,g,vi,C(196,32,28)); re=~fr&~vi&(y>.05); c,g=mezcla(c,g,re&((np.abs(rep(np.arctan2(x,z)*.10+y,.013))<.0030)|(np.abs(rep(np.arctan2(x,z)*.10-y,.013))<.0030)),C(110,14,14)); c,g=mezcla(c,g,fr*rotulo(x,y,'TALLERES',.020,0,.112,fuente=DV),C(196,32,28)); c,g=mezcla(c,g,fr*rotulo(x,y,'PACO',.030,0,.084,fuente=DV),C(196,32,28)); return mezcla(c,g,ss(.56,.70,fbm(q,30,3))*.45,C(60,46,38))
    def pitillo(q,f=True): return cil(q,(.022,-.056,.098),(.040,-.062,.150),.0042,.001)
    h.pon_cabeza(v,'cabeza',4600,1.5,mas=[(gorra_c,p_gorra),(pitillo,lambda q,n:mezcla(*lleno(q,C(240,236,226),.1),q[...,2]>.142,C(250,120,40)))],lo=(-.13,-.185,-.14),hi=(.13,.19,.20))
    o=lambda c:(lambda q:q+np.array(c)*E); print('cuello',np.array((0,1.12,.42))*E,'cabeza',np.array((0,2.085,.012))*E,'rueda',RW*E); v.guarda(lejos=3000,poses={'rueda':o((0,RW,0)),'cuello':o((0,1.12,.42)),'cabeza':o((0,2.085,.012))})
