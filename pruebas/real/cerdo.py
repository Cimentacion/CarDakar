"""Cerdos de verdad: cuerpo con patas (para la jaula y para los que salen corriendo) y dos cabezas: blanca de orejas tiesas y duroc de orejas caídas. Cero de la cabeza en la nuca"""
from comun import *
def oreja(e,tiesa):
    """hoja cóncava: base en (.085,.10,.03)"""
    if tiesa: q=marco(e,(.082,.095,.020),(.80,-.25,.42),(.42,1.,.10)); L,A=.185,.066
    else: q=marco(e,(.088,.095,.030),(.80,.10,-.35),(.55,-.10,.85)); L,A=.175,.072
    x,y,z=q[...,0],q[...,1],q[...,2]; y=y; t=np.clip(y/L,0,1); w=A*np.sqrt(np.clip(t*3.2,0,1))*np.sqrt(np.clip(1.02-t**2.2,0,1)); zc=-.35*(x/A)**2*.045+(.05*t*t if tiesa else -.10*t*t)
    d=np.maximum(np.abs(z-zc)-.0062,np.abs(x)-w); d=np.maximum(d,np.maximum(y-L,-.03-y)); return d,x/np.maximum(w,.01),t
def cabeza(p,tiesa=True,f=True):
    e=esp(p); d=elip(p,(0,.000,.030),(.128,.142,.150)); d=u(d,elip(p,(0,-.075,.090),(.112,.095,.150)),.05); d=u(d,caps(p,(0,-.040,.17),(0,-.076,.375),.082,.052),.05); d=u(d,caps(p,(0,-.112,.13),(0,-.122,.335),.062,.031),.03); d=u(d,elip(p,(0,.070,.075),(.092,.060,.085)),.05)
    d=u(d,elip(e,(.074,.052,.140),(.030,.018,.040)),.022); d=u(d,elip(e,(.090,-.070,.120),(.042,.052,.075)),.03)
    # jeta
    q=gira(p,'x',.10,(0,-.078,.395)); r=np.sqrt((q[...,0]/1.10)**2+((q[...,1]+.078)/.92)**2); je=np.maximum(r-.0555-.004*ss(-.02,.02,q[...,1]+.078),np.abs(q[...,2]-.392)-.017); d=u(d,je,.012); d=res(d,elip(gira(e,'z',-.35,(.0215,-.080,.41)),(.0215,-.080,.412),(.0095,.0165,.020)),.004)
    # ojos hundidos, pequeños y con pliegues
    d=res(d,elip(e,(.103,.024,.158),(.020,.013,.018)),.010); oj=bola(e,(.0885,.0235,.1535),.0145); pa=res(bola(e,(.0880,.0235,.1530),.0168),np.maximum(np.abs(e[...,1]-.0235+.12*(e[...,2]-.155))-.0058,.080-e[...,0]),.002); d=u(d,pa,.004); d=np.minimum(d,oj)
    o,xx,t=oreja(e,tiesa); d=u(d,o,.016)
    y,z=p[...,1],p[...,2]; bo=-.108-.02*ss(.20,.10,z)+.018*ss(.17,.10,z); d=np.where(z>.10,d+.0065*ss(.007,.001,np.abs(y-bo))*ss(.105,.14,z)*ss(.405,.38,z),d)
    if f:
        w=0.
        for k,(z0,a) in enumerate(((.215,.0030),(.250,.0034),(.285,.0032),(.318,.0026),(.345,.002))): w=w+a*ss(.0075,.0,np.abs(z-z0-.25*(y+.02)*.35-.006*np.sin(p[...,0]*60)))*ss(-.095,-.045,y)
        d=d+w+.0035*ss(.006,.0,np.abs(lon((e-V(.0885,.0235,.1535))*V(.3,1,1))-.030-.003*np.sin(e[...,1]*90)))*(e[...,0]>.05)+.0030*(fbm(p*V(1,1,.45),55,3,3)-.5)+.004*(fbm(p,20,2,2)-.5)
        d=np.where(np.abs(o)<.02,d-.0018*np.abs(np.sin(xx*7+t*3))**6*(t>.1),d)
    return d
def pinta_cab(p,n,tiesa=True):
    e=esp(p); x,y,z=e[...,0],p[...,1],p[...,2]; B=C(204,148,130) if tiesa else C(150,84,52); R_=C(206,128,116) if tiesa else C(146,84,70); c,g=lleno(p,B,.14); a=fbm(p,12,1); c=c*(.84+.32*a)[...,None]; o,xx,t=oreja(e,tiesa); c,g=mezcla(c,g,ss(.012,.004,o)*(.55+.4*ss(.2,.9,t)),R_*V(1.02,.92,.92)); c,g=mezcla(c,g,ss(.300,.385,z)*.85,R_,.26); c,g=mezcla(c,g,(z>.398)*ss(-.13,-.12,y),R_*V(.92,.80,.80),.40)
    pe=fbm(np.stack([p[...,0],p[...,1],p[...,2]*.22],-1),150,3,2); c,g=mezcla(c,g,ss(.52,.70,pe)*.42*(z<.37),C(228,192,172) if tiesa else C(196,128,86)); bo=-.108-.02*ss(.20,.10,z)+.018*ss(.17,.10,z); c,g=mezcla(c,g,ss(.006,.001,np.abs(y-bo))*(z>.11)*(z<.40),C(96,44,40),.2); s=ss(.42,.66,fbm(p,9,6)+.35*ss(-.02,-.14,y)); c,g=mezcla(c,g,s*.62,C(104,78,54),.08); c,g=mezcla(c,g,ss(.036,.018,lon(e-V(.0885,.0235,.1535)))*.45,R_*V(.72,.6,.6))
    nr=elip(gira(e,'z',-.35,(.0215,-.080,.41)),(.0215,-.080,.412),(.0105,.0175,.020))<.002; c,g=mezcla(c,g,nr,C(48,18,18),.1); oj=bola(e,(.0885,.0235,.1535),.0148)<.0006; c,g=mezcla(c,g,oj,C(30,18,12),.48); return c,g
def cuerpo(p,f=True):
    e=esp(p); d=elip(p,(0,.50,-.05),(.232,.245,.52)); d=u(d,elip(p,(0,.525,-.37),(.228,.250,.26)),.10); d=u(d,elip(p,(0,.535,.28),(.205,.225,.24)),.10); d=u(d,elip(p,(0,.40,-.06),(.205,.18,.40)),.10); d=u(d,elip(p,(0,.60,.44),(.135,.150,.14)),.10)
    d=u(d,elip(e,(.135,.42,-.42),(.105,.21,.15)),.07); d=u(d,elip(e,(.128,.42,.30),(.090,.19,.115)),.07); d=u(d,cadena(e,[(.140,.36,-.45,.085),(.145,.235,-.525,.050),(.148,.13,-.520,.034),(.148,.055,-.495,.036)],.03),.04); d=u(d,cadena(e,[(.132,.36,.32,.075),(.138,.215,.315,.045),(.140,.12,.325,.034),(.140,.055,.335,.036)],.03),.04)
    for z in(-.480,.350): 
        for q in(-1,1): d=u(d,caps(e,(.144+q*.016,.050,z),(.144+q*.018,.016,z+.030),.022,.017),.005)
        d=u(d,bola(e,(.144,.085,z-.040),.012),.006)
    n=22; ant=None
    for i in range(n):
        t=i/(n-1); a=t*math.tau*1.5; r=.034*min(1,t*4); q=(math.cos(a)*r,.635+math.sin(a)*r-.02*t,-.618-.10*t)
        if ant is not None: d=u(d,caps(p,ant,q,.014-.006*t),.004)
        ant=q
    if f: d=d+.010*(fbm(p,8,2,2)-.5)+.0022*(fbm(p*V(1,1,.5),60,3,2)-.5)+.004*ss(.010,.0,np.abs(p[...,2]-.40-.05*np.sin(p[...,1]*14)))*ss(.4,.5,p[...,1])
    return d
def pinta_cue(p,n):
    y=p[...,1]; c,g=lleno(p,C(204,148,130),.13); a=fbm(p,6,1); c=c*(.84+.30*a)[...,None]; pe=fbm(p*V(1,.35,.6),90,3,2); c,g=mezcla(c,g,ss(.52,.70,pe)*.38,C(228,192,172)); s=ss(.40,.62,fbm(p,5,6)*.75+.55*ss(.55,.15,y)); c,g=mezcla(c,g,s*.75,C(98,74,52),.06); return mezcla(c,g,ss(.052,.042,y),C(52,42,36),.2)
if __name__=='__main__':
    v=Vehiculo('cerdo',1.,1024)
    v.pon('cuerpo',lambda p:cuerpo(p,False),(-.28,-.01,-.80),(.28,.80,.62),.0125,1900,pinta_cue,cuerpo,.62,ao=.08)
    for k,t in(('cabeza',True),('cabeza2',False)): v.pon(k,lambda p,t=t:cabeza(p,t,False),(-.26,-.20,-.14),(.26,.32,.44),.0072,1900,lambda p,n,t=t:pinta_cab(p,n,t),lambda p,t=t:cabeza(p,t),1.15,ao=.03)
    v.guarda(lejos=900,poses={'cabeza':lambda q:q+np.array([0,.62,.42]),'cabeza2':[lambda q:q*0+np.array([0,.5,0])]})
