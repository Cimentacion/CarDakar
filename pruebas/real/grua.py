"""Grúa de desguace sobre orugas: torreta que gira, pluma en ele, cables y pinza de tres dedos (diseño propio)"""
from orugas import *
ROJ=C(206,62,34); GRI=C(92,90,86)
RU=[(1.95,.50,.40),(1.28,.235,.205),(.64,.235,.205),(0,.235,.205),(-.64,.235,.205),(-1.28,.235,.205),(-1.95,.50,.40)]
TR=Tren(RU,1.12,.62,42)
YT=1.18
def base(p,f=True):
    e=esp(p); x=e[...,0]; y=p[...,1]; z=p[...,2]; d=caja(p,(0,.66,0),(.86,.26,1.30),.05); d=np.minimum(d,ext(poli(z,y,[(1.30,.44),(1.75,.56),(1.75,.72),(1.30,.90)],.02),p[...,0],.62,.03)); d=np.minimum(d,ext(poli(z,y,[(-1.30,.44),(-1.70,.56),(-1.70,.80),(-1.30,.90)],.02),p[...,0],.70,.03))
    d=np.minimum(d,cil(p,(0,.88,0),(0,1.06,0),.82,.02)); r=np.hypot(p[...,0],z); a=np.arctan2(p[...,0],z); co=np.maximum(r-.88-.020*np.clip(np.cos(a*44)*1.5,-1,1),np.abs(y-1.115)-.045) if f else cil(p,(0,1.07,0),(0,1.16,0),.89,.01); d=np.minimum(d,co)
    # aletas sobre las orugas, dobladas
    al=ext(poli(z,y,[(.35,1.015),(1.35,1.015),(1.78,1.06),(2.10,1.00),(2.12,1.03),(1.80,1.10),(1.34,1.055),(.35,1.055)],.004),x-1.12,.36,.006); al=np.minimum(al,ext(poli(z,y,[(-.45,1.015),(-1.45,1.015),(-2.02,1.03),(-2.02,1.07),(-1.44,1.055),(-.45,1.055)],.004),x-1.12,.36,.006)); d=np.minimum(d,al); d=np.minimum(d,caja(e,(1.0,.98,.90),(.16,.10,.12),.02)); d=np.minimum(d,caja(e,(1.0,.98,-.95),(.16,.10,.12),.02))
    # cofre lateral con rejilla, distinto a cada lado
    k=np.where(p[...,0]>0,caja(p,(1.33,.60,-.62),(.12,.17,.46),.03),caja(p,(-1.33,.60,.50),(.12,.17,.36),.03)); k=surco(k,np.where((np.abs(p[...,0])>1.43)&(np.abs(y-.62)<.10),rep(z,.06),9.),.018,.016) if f else k; d=np.minimum(d,k)
    if f: d=np.where((x<.9)&(np.abs(z)<1.3),surco(d,np.minimum(np.abs(rep(z+.1,.52)),np.abs(y-.60)),.007,.008),d); d=np.where(y>1.0,surco(d,rep(z,.45),.006,.005),d)
    for sx in(1,-1): d=np.minimum(d,cil(p,(sx*.40,.66,1.70),(sx*.40,.66,1.88),.075,.01)); d=np.minimum(d,toro(p,(sx*.40,.66,1.90),(1,0,0),.07,.022))
    return d
def pinta_base(p,n):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; c,g=vieja(p,n,np.where(((y>1.0)&(x>.6))[...,None],ROJ,np.where((x>1.18)[...,None],GRI,ROJ*V(.82,.82,.82))),3,.75,.62,.34,.2,1.3); r=np.hypot(p[...,0],z); c,g=mezcla(c,g,(r<.93)&(y>.93)&(y<1.17),C(64,60,56),.55); ri=(z>1.70)&(y>.98)&(x>.7); return mezcla(c,g,ri*riesgo(p[...,0],z)*.8,C(26,24,22),.2)
# ---------------- torreta: cero en el eje de giro, sobre la corona
def cab2(z,y): return poli(z,y,[(.55,.06),(1.62,.06),(1.86,.42),(1.80,.66),(1.42,1.28),(.42,1.34),(.42,.06)],.03)
def cab_d(p): x=p[...,0]-.46; y=p[...,1]; an=.52-.16*ss(.70,1.34,y)*(x>0)-.02; d=ext(cab2(p[...,2],y),x,.52,.05); return np.maximum(np.maximum(d,(x+.36*(y-.70)-.50)*.94),(x*.80+p[...,2]*.60-1.36))
def vfr(x,q): return caja2(x-.40,q,.33,.30,.05)          # parabrisas, en su plano inclinado
def vla(z,y): return poli(z,y,[(.60,.74),(1.30,.74),(1.24,1.14),(.60,1.18)],.04)
def fr_q(p): return ((p[...,1]-.97)*math.cos(.55)*1.0-(p[...,2]-1.61)*math.sin(.55))          # altura a lo largo del cristal
def torre(p,f=True):
    x,y,z=p[...,0],p[...,1],p[...,2]; d=cab_d(p); q=fr_q(p)
    hue=np.maximum(cab_d(p)+.035,.28-y); d=res(d,hue,.004); d=np.maximum(d,-np.maximum(np.maximum(vfr(x,q),1.10-z),.60-y)); d=np.maximum(d,-np.maximum(vla(z,y),.55-x)); d=np.maximum(d,-np.maximum(np.maximum(caja2(z-1.0,y-.95,.30,.19,.04),x-.10),-.3-x))
    if f: d=np.where(z>1.2,bulto(d,np.abs(vfr(x,q)-.018),.016,.010),d); d=np.where(x>.6,bulto(d,np.abs(vla(z,y)-.018),.016,.009),d); d=np.where((x>.6)&(y<1.3),surco(d,poli(z,y,[(.56,.14),(1.36,.14),(1.36,1.20),(.56,1.24)],.03),.007,.010),d)
    # casco trasero, cofre del motor a la derecha, contrapeso
    ca=ext(poli(z,y,[(.50,.04),(.50,.98),(.30,1.10),(-1.10,1.10),(-1.42,.92),(-1.42,.10),(-1.30,.04)],.03),x,1.02,.05); mo=ext(poli(z,y,[(1.30,.06),(1.42,.20),(1.30,.86),(.40,.92),(.40,.06)],.03),x+.56,.44,.05); cp=ext(poli(z,y,[(-1.36,.10),(-1.88,.24),(-1.96,.80),(-1.80,1.02),(-1.36,1.02)],.04),x,.98,.08); b=np.minimum(np.minimum(ca,mo),cp)
    if f:
        re=np.where(np.abs(x)>.95,caja2(z+.62,y-.62,.36,.26,.03),9.); b=np.where(re<0,b+.020*ss(0,-.01,re)-.016*np.sin(y*math.tau/.075)*ss(0,-.02,re),b); b=bulto(b,re,.012,.008); b=np.where(np.abs(x)>.95,surco(b,np.minimum(caja2(z-.12,y-.55,.28,.40,.03),caja2(z+1.18,y-.55,.14,.36,.03)),.007,.010),b); fr=caja2(x+.56,y-.52,.30,.22,.03); b=np.where(z>1.2,np.where(fr<0,b+.022*ss(0,-.01,fr)-.018*np.sin(y*math.tau/.07)*ss(0,-.02,fr),b),b); b=np.where(z<-1.5,surco(b,np.minimum(np.abs(x),np.abs(y-.62)),.010,.014),b)
    d=np.minimum(d,b); d=np.minimum(d,cil(p,(-.80,1.05,.62),(-.80,1.42,.62),.055,.01)); d=np.minimum(d,cil(p,(-.80,1.40,.62),(-.80,1.52,.52),.062,.01)); d=np.minimum(d,caja(p,(-.45,1.0,.55),(.24,.10,.26),.03)); d=np.minimum(d,elip(p,(.46,1.33,.62),(.30,.05,.24)))
    # cuna de la pluma: dos orejas
    e=np.stack([np.abs(x+.10),y,z],-1); d=np.minimum(d,ext(poli(z,y,[(-.30,1.06),(-1.40,1.06),(-1.34,1.52),(-1.06,1.80),(-.78,1.72)],.04),e[...,0]-.32,.045,.012)); d=np.minimum(d,cil(p,(-.50,1.60,-1.05),(.30,1.60,-1.05),.075,.01)); d=np.minimum(d,ext(poli(z,y,[(.34,1.06),(-.12,1.06),(.02,1.32),(.18,1.32)],.03),e[...,0]-.25,.04,.01))
    d=np.minimum(d,caja(p,(.62,.02,.40),(.55,.05,1.0),.02)); return d
def pinta_torre(p,n):
    x,y,z=p[...,0],p[...,1],p[...,2]; c0=np.where((z<-1.44)[...,None],GRI*.9,np.where(((x<-.05)&(z>.45)&(y>.90))[...,None],GRI,ROJ)); c,g=vieja(p,n,c0,7,.65,.55,.38,.0,1.6); den=(cab_d(p)<-.02)&(y>.27); c,g=mezcla(c,g,den,C(74,72,68),.15); q=fr_q(p); c,g=mezcla(c,g,((np.abs(vfr(x,q)-.006)<.022)&(z>1.2)&(y>.62)&(x>.0))|((np.abs(vla(z,y)-.006)<.022)&(x>.6)),C(26,25,24),.2)
    re=np.where(np.abs(x)>.95,caja2(z+.62,y-.62,.36,.26,.03),9.); fr=np.where(z>1.2,caja2(x+.56,y-.52,.30,.22,.03),9.); c,g=mezcla(c,g,np.minimum(re,fr)<-.004,C(38,34,32),.3); cp=(z<-1.62)&(y<.42); c,g=mezcla(c,g,cp*riesgo(x,y,.22),C(226,170,30),.35); c,g=mezcla(c,g,cp*(1-riesgo(x,y,.22)),C(28,26,26),.3)
    rx=np.where(x>0,-z,z); sg=np.where(x>0,-1.,1.); la=np.abs(x)>.95; DV='/usr/share/fonts/truetype/google-fonts/ofl/anton/Anton-Regular.ttf'; w=fbm(p,14,3)>.30; c,g=mezcla(c,g,la*w*rotulo(rx,y,'DESGUACES CARMONA',.115,sg*-.52,.975,fuente=DV),C(236,226,204),.35); c,g=mezcla(c,g,la*w*rotulo(rx,y,'7',.34,sg*.13,.60,fuente=DV),C(236,226,204),.35); return mezcla(c,g,(z<-1.8)*w*rotulo(-x,y,'20 T',.26,0.,.74,fuente=DV),C(236,226,204),.35)
# ---------------- pluma (misma cero): sube por detrás y dobla hacia delante
PV=(-.10,1.60,-1.05); CO=(-.10,3.45,-.70); PU=(-.10,4.05,3.15)
def viga(p,a,b,ha,hb,wa,wb,r=.03):
    a,b=V(*a),V(*b); L=float(np.linalg.norm(b-a)); m=marco(p,tuple(a),tuple(b-a),(1,0,0)); t=np.clip(m[...,0]/L,0,1); h=ha+(hb-ha)*t; w=wa+(wb-wa)*t; q=np.stack([np.abs(m[...,0]-L/2)-L/2,np.abs(m[...,1])-w,np.abs(m[...,2])-h],-1)+F(r); return lon(np.maximum(q,0))+np.minimum(q.max(-1),0)-F(r),m,L
def pluma_(p,f=True):
    a,ma,La=viga(p,PV,CO,.20,.27,.20,.20); b,mb,Lb=viga(p,(CO[0],CO[1]-.02,CO[2]-.30),(PU[0],PU[1]-.155,PU[2]-1.0),.27,.21,.19,.17); c_,mc,Lc=viga(p,(CO[0],CO[1]+.29,CO[2]+1.6),(PU[0],PU[1],PU[2]),.155,.135,.125,.115)
    if f:
        for d_,m,L,n_ in((0,ma,La,4),(1,mb,Lb,6)):
            s=np.minimum(np.abs(rep(m[...,0],L/n_)),9.); al=np.abs(np.abs(m[...,2])-(.17 if d_ else .15))
            if d_==0: a=surco(a,np.where(np.abs(m[...,1])>.185,np.minimum(s,al),9.),.010,.010)
            else: b=surco(b,np.where(np.abs(m[...,1])>.155,np.minimum(s,al),9.),.010,.010)
        c_=surco(c_,np.abs(rep(mc[...,0],.36)),.008,.008)
    d=np.minimum(np.minimum(a,b),c_); e=np.stack([np.abs(p[...,0]+.10),p[...,1],p[...,2]],-1); d=np.minimum(d,cil(p,(CO[0]-.27,CO[1],CO[2]),(CO[0]+.27,CO[1],CO[2]),.12,.015)); d=np.minimum(d,ext(poli(p[...,2],p[...,1],[(-1.05,3.20),(-.45,3.05),(-.15,3.30),(-.30,3.80),(-.95,3.78)],.05),e[...,0]-.225,.028,.008))
    # cabeza con las poleas
    d=np.minimum(d,ext(poli(p[...,2],p[...,1],[(2.95,3.84),(3.42,3.80),(3.52,4.02),(3.40,4.30),(2.95,4.24)],.03),p[...,0]+.10,.19,.03)); 
    for sx in(-.07,.07): d=np.minimum(d,np.maximum(np.abs(np.hypot(p[...,1]-3.86,p[...,2]-3.28)-.085)-.05,np.abs(p[...,0]+.10-sx)-.032))
    d=np.minimum(d,caja(p,(-.10,4.31,3.05),(.12,.05,.16),.015)); return d
def cilindros(p,f=True):
    """los dos hidráulicos con su fuelle"""
    d=9.
    for sx in(.215,-.215):
        a,b=V(-.10+sx,1.28,.10),V(-.10+sx*.95,3.42,.62); L=float(np.linalg.norm(b-a)); e=(b-a)/L; q=p-a; t=q@e; r=lon(q-t[...,None]*e); fu=(t>.12)&(t<L*.60); rr=np.where(t<L*.60,.078+(.012*np.sin(t*math.tau/.052) if f else 0.)*fu,.040); d=np.minimum(d,np.maximum(r-rr,np.maximum(-t,t-L))); d=np.minimum(d,cil(p,tuple(a-V(.07,0,0)),tuple(a+V(.07,0,0)),.10,.01)); d=np.minimum(d,cil(p,tuple(b-V(.07,0,0)),tuple(b+V(.07,0,0)),.085,.01)); k=np.maximum(r-.095,np.abs(t-L*.60)-.05); d=np.minimum(d,k)
    return d
def pinta_plu(p,n):
    x,y,z=p[...,0],p[...,1],p[...,2]; c,g=vieja(p,n,ROJ,19,.55,.60,.38,1.,4.5); _,mc,Lc=viga(p,(CO[0],CO[1]+.29,CO[2]+1.6),(PU[0],PU[1],PU[2]),.155,.135,.125,.115); c,g=mezcla(c,g,(z>2.90),C(70,66,62),.45); k=(z>2.35)&(z<2.90); c,g=mezcla(c,g,k*riesgo(z,y*0+np.abs(x)*.6,.20),C(26,24,24),.3); DV='/usr/share/fonts/truetype/google-fonts/ofl/anton/Anton-Regular.ttf'; rx=np.where(x>-.10,-z,z); sg=np.where(x>-.10,-1.,1.); w=fbm(p,14,3)>.30; return mezcla(c,g,(np.abs(x+.10)>.14)*w*rotulo(rx*.988+sg*.0,y-.155*(z+.5)-.0,'CARMONA',.21,sg*.75,3.43,fuente=DV),C(236,226,204),.35)
def pinta_cil(p,n): c,g=lleno(p,C(58,56,54),.2); a=fbm(p,8,3); c,g=mezcla(c,g,ss(.45,.7,a)*.5,C(112,88,62),.08); y=p[...,1]; k=(np.sqrt((np.abs(p[...,0]+.10)-.21)**2+(p[...,2]-.10-(y-1.28)*.243)**2)<.045)&(y>2.5)&(y<3.35); return mezcla(c,g,k,C(196,198,200),.93)
# ---------------- gancho: cero en la polea, cuelga
LC=1.62
def gancho(p,f=True):
    y=p[...,1]; d=np.minimum(cil(p,(-.24,-LC-.06,0),(.24,-LC-.06,0),.115,.015),caja(p,(0,-LC-.05,0),(.15,.14,.10),.03)); 
    for sx in(-.07,.07): d=np.minimum(d,np.maximum(np.abs(np.hypot(y+LC+.02,p[...,2])-.085)-.035,np.abs(p[...,0]-sx)-.030))
    d=np.minimum(d,cil(p,(0,-LC-.18,0),(0,-LC-.44,0),.075,.01)); d=np.minimum(d,cil(p,(0,-LC-.26,0),(0,-LC-.36,0),.135,.02)); d=np.minimum(d,cil(p,(0,-LC-.42,0),(0,-LC-.60,0),.20,.03)); a=np.arctan2(p[...,0],p[...,2]); r=np.hypot(p[...,0],p[...,2])
    k=ang(a,3)*r; return np.minimum(d,np.maximum(np.maximum(np.abs(np.abs(k)-.065)-.018,np.abs(r-.21)-.10),np.abs(y+LC+.55)-.085))
def pinta_gan(p,n): c,g=vieja(p,n,np.where((p[...,1]<-LC-.40)[...,None],ROJ,C(214,160,36)),23,.6,.6,.36,-3,-1.); c,g=mezcla(c,g,(p[...,1]>-LC+.02),C(60,58,56),.5); return mezcla(c,g,(np.abs(p[...,1]+LC+.31)<.045),C(40,38,38),.4)
def dedo(p,f=True):
    """cero en su pasador; en reposo cuelga; +z hacia fuera"""
    d2=poli(p[...,2],p[...,1],[(-.055,.05),(.055,.05),(.17,-.20),(.20,-.44),(.10,-.70),(-.10,-.86),(-.13,-.84),(-.02,-.68),(.075,-.44),(.06,-.24),(-.05,-.08)],.012); w=.050-.018*ss(-.45,-.85,p[...,1]); d=ext(d2,p[...,0],.052,.014); d=np.maximum(d,np.abs(p[...,0])-w); d=np.minimum(d,cil(p,(-.085,0,0),(.085,0,0),.045,.008)); return np.minimum(d,caja(gira(p,'x',.6,(0,-.80,-.05)),(0,-.80,-.05),(.062,.10,.016),.006))
def pinta_dedo(p,n): c,g=vieja(p,n,ROJ,29,.6,.7,.36,-1,0); return mezcla(c,g,ss(-.62,-.70,p[...,1]),C(126,122,118),.72)
if __name__=='__main__':
    E=1.16; v=Vehiculo('grua',E,1536); f0=lambda f:(lambda p:f(p,False))
    v.pon('base',f0(base),(-1.52,.36,-2.10),(1.52,1.20,2.16),.022,3400,pinta_base,base,.62,ao=.12)
    v.pon('base',f0(TR.ruedas),(.74,.0,-2.42),(1.46,.95,2.42),.019,3400,lambda p,n:pinta_acero(p,n,5),TR.ruedas,.5,ao=.10); v.pon('base',f0(TR.ruedas),(-1.46,.0,-2.42),(-.74,.95,2.42),.019,3400,lambda p,n:pinta_acero(p,n,8),TR.ruedas,.5,ao=.10)
    v.pon('base',f0(TR.bastidor),(-1.46,.28,-1.95),(1.46,.72,1.95),.020,900,lambda p,n:vieja(p,n,GRI,31,.8,.7,.3,0,1),None,.4)
    v.pon('zapata',f0(TR.zapata),(-.34,-.07,-.14),(.34,.09,.14),.0105,240,lambda p,n:pinta_acero(p,n,3),TR.zapata,.75,ao=.03)
    v.pon('torre',f0(torre),(-1.08,-.08,-2.02),(1.10,1.86,1.92),.0195,8200,pinta_torre,torre,1.0,dentro=lambda p:cab_d(p)<-.02,ao=.12)
    v.pon('torre',f0(pluma_),(-.42,1.36,-1.40),(.22,4.42,3.60),.0195,4200,pinta_plu,pluma_,.80,ao=.10)
    v.pon('torre',f0(cilindros),(-.46,1.14,-.06),(.26,3.56,.78),.0135,2200,pinta_cil,cilindros,.7,ao=.05)
    def asiento(p,f=True): d=caja(p,(.42,.44,.72),(.20,.06,.20),.04); d=np.minimum(d,caja(p,(.42,.74,.50),(.19,.28,.05),.04)); d=np.minimum(d,caja(p,(.42,.32,.95),(.42,.03,.60),.01)); d=np.minimum(d,caja(p,(.42,.74,1.50),(.36,.07,.07),.03)); return np.minimum(d,np.minimum(caps(p,(.17,.34,1.05),(.17,.69,1.08),.013),caps(p,(.67,.34,1.05),(.67,.69,1.08),.013)))
    v.pon('torre',f0(asiento),(-.02,.26,.32),(.88,1.06,1.60),.014,700,lambda p,n:cuero(p,n,(44,40,38),3),None,.4)
    J=dict(pel=(.42,0.570,.74),pec=(.42,0.830,.70),cue=(.42,1.000,.72),mira=(0,-.03,1),ho=[(.60,0.950,.70),(.24,0.950,.70)],co=[(.70,0.730,.84),(.14,0.730,.84)],mu=[(.67,0.710,1.06),(.17,0.710,1.06)],ca=[(.51,0.560,.78),(.33,0.560,.78)],ro=[(.53,0.580,1.14),(.31,0.580,1.14)],to=[(.53,.40,1.22),(.31,.40,1.22)],pie=[(0,-.05,1),(0,-.05,1)],man=[((0,-.2,1),(0,-1,0),1.3,.04),((0,-.2,1),(0,-1,0),1.3,.04)])
    obrero(v,'torre','torre',J,(.42,1.135,.755),caras=2600,peso=.42,cara=Cara(.7,(192,140,110),(70,62,56),barba=.7))
    v.pon('gancho',f0(gancho),(-.36,-LC-.70,-.36),(.36,-LC+.16,.36),.0135,2200,pinta_gan,gancho,.9,ao=.05)
    v.pon('dedo',f0(dedo),(-.10,-.95,-.24),(.10,.10,.26),.0105,700,pinta_dedo,dedo,.9,ao=.05)
    G=(.13,.13,.13); T=lambda k,pts,r,c=G,g=.3,l=6:v.tubo(k,pts,r,c,g,l)
    for sx in(-.07,.07):
        for zz in(-.085,.085): T('gancho',[(sx,.02,zz),(sx,-LC+.0,zz)],.013,(.20,.19,.18),.5,5)
    # latiguillos por la pluma y por la torreta
    for k,sx in enumerate((-.34,-.38,.16)): T('torre',curva([(sx,1.10,-.55+.1*k),(sx-.02,1.75,-1.25),(sx,2.7,-1.08+.05*k),(sx,3.55,-.98),(sx+.02,3.92,-.20),(sx+.05,3.98,.7)],4),.026,G,.25)
    T('torre',curva([(.12,3.98,.7),(.13,4.05,1.4),(.12,3.92,2.0),(.08,4.15,2.9)],4),.020); T('torre',curva([(-.62,1.02,-.10),(-.55,1.40,.05),(-.36,1.45,.12)],4),.022); T('torre',curva([(.40,1.12,-.10),(.34,1.42,.0),(.16,1.42,.12)],4),.022)
    T('torre',[(.86,1.30,.35),(.90,2.35,.28)],[.008,.004]); T('torre',[(-.95,1.05,-1.1),(-.97,2.0,-1.15)],[.007,.003])
    for x0 in(.22,.62): T('torre',[(x0,1.27,1.46),(x0+.12,.95,1.66)],.009)
    Y=(.80,.60,.16); barandilla(v,'torre',[(-1.0,.92,1.16),(-1.0,.92,.55)],.34,Y,.013,.6); barandilla(v,'torre',[(-.98,1.10,-.15),(-.98,1.10,-1.30),(-.55,1.10,-1.38)],.36,Y,.013,.6)
    for yy in(.10,.34,.58): T('torre',[(1.02,yy,.42),(1.12,yy,.42),(1.12,yy,.16),(1.02,yy,.16)],.012,(.5,.48,.45),.6,5)
    for l,x0,yy,zz in((1,.80,1.36,1.10),(1,.14,1.36,1.10),(1,-.80,.98,1.20)): fc=(x0,yy,zz); v.pon('torre',lambda p,fc=fc:np.minimum(np.minimum(*faro(p,fc,(0,-.12,1),.062,.08)[:2]),faro(p,fc,(0,-.12,1),.062,.08)[2]),(x0-.09,yy-.09,zz-.12),(x0+.09,yy+.09,zz+.06),.009,220,lambda p,n,fc=fc:(lambda a,b,k,l_:(np.choose(np.argmin(np.stack([a,b,k]),0)[...,None],[np.broadcast_to(C(30,30,30),p.shape),np.broadcast_to(C(150,150,150),p.shape),l_[0]]),np.choose(np.argmin(np.stack([a,b,k]),0),[np.full(len(p),.3,F),np.full(len(p),.85,F),l_[1]])))(*faro(p,fc,(0,-.12,1),.062,.08),pinta_faro(p,fc,(0,-.12,1),.062)),None,.8,ao=.02)
    fr=lambda p:cab_d(p)
    # parabrisas inclinado y ventanilla
    A=[(.075,.735,1.735),(.735,.735,1.735),(.075,1.235,1.425),(.735,1.235,1.425)]; v.malla('cristal',A,[(0,.53,.85)]*4,Vehiculo._orienta(A,[(0,.53,.85)]*4,[[0,1,2],[1,3,2]]),(.55,.62,.62),.3)
    cristal(v,'cristal',fr,'x',(.60,1.30),(.74,1.18),vla,6,desde=1.3)
    o=lambda c,r=None:(lambda q:(q if r is None else q@r)+np.array(c)*E); Ry=lambda a:np.array([[math.cos(a),0,-math.sin(a)],[0,1,0],[math.sin(a),0,math.cos(a)]]); H=camino(RU,TR.N)[0]
    def zap(s,k): a=H[k]; t=H[(k+1)%TR.N]-H[k-1]; t/=np.linalg.norm(t); z=np.array([0,t[1],t[0]]); y=np.array([0,-t[0],t[1]]); y=y if y@np.array([0,a[1]-.4,a[0]])>0 else -y; R=np.stack([np.cross(y,z),y,z]); return lambda q:q@R+np.array([s*TR.X,a[1],a[0]])*E
    v.guarda(lejos=4200,poses={'torre':o((0,YT,0)),'gancho':o((-.10,YT+3.86,3.28)),'dedo':[o((-.10+math.sin(a)*.21,YT+3.86-LC-.55,3.28+math.cos(a)*.21),Ry(a)) for a in(0,math.tau/3,-math.tau/3)],'zapata':[zap(s,k) for s in(1,-1) for k in range(TR.N)],'cristal':o((0,YT,0))})
