"""Personas de cuerpo entero por campos de distancia. Metros reales, mirando a +z. Todo inventado: no son retratos de nadie."""
from comun import *
def base(o,z,y=(0,1,0)):
    z=V(*z)/np.linalg.norm(z); y=V(*y); y=y-z*(y@z); y/=np.linalg.norm(y); return V(*o),np.stack([np.cross(y,z),y,z])
def loc(p,b): return (p-b[0])@b[1].T
class Cara:
    """cabeza en su sitio: origen entre las orejas. edad 0 niño · .5 adulto · 1 viejo"""
    def __init__(s,edad=.5,piel=(196,146,118),pelo=(60,44,34),calvo=0.,barba=0.,sonrisa=0.,e=1.,cejas=1.,bigote=None,melena=0.,corte=0.,mujer=0.,labios=None,iris=(74,52,34),pomulos=1.,delgado=0.,ojos=1.,gorro=None,sombra=None,dientes=0.):
        s.__dict__.update({k:w for k,w in locals().items() if k!='s'}); s.piel=C(*piel); s.pelo=C(*pelo); s.iris=C(*iris); s.labios=C(*labios) if labios else s.piel*V(.86,.62,.60)
    def carne(s,q,fino=True):
        p=q/F(s.e); e=esp(p); x,y,z=e[...,0],e[...,1],e[...,2]; ni=max(0.,1-s.edad*2.5); vi=max(0.,s.edad*2-1); mu=s.mujer
        d=elip(p,(0,.030,-.012),(.0765+.003*ni,.096,.097)); d=u(d,elip(p,(0,-.030,.026),(.0600+.006*ni-.003*s.delgado,.080-.010*ni,.070)),.035); d=u(d,elip(p,(0,-.080+.012*ni,.034),(.046-.005*mu-.003*ni,.034,.043)),.030); d=u(d,elip(p,(0,-.101+.016*ni,.066),(.020-.004*mu,.015,.016)),.018)
        d=u(d,elip(e,(.041,-.027+.003*ni,.050),(.0235+.003*ni,.019+.006*ni+.003*mu,.0235+.002*mu)),.030+.006*mu); br=gira(e,'y',.42,(.026,.0215,.078)); d=u(d,elip(br,(.026,.0215,.0775),(.0235,.0075,.0100-.0055*mu-.003*ni)),.018+.008*mu)
        if vi>0: d=u(d,elip(e,(.047,-.064,.050),(.016,.020,.018)),.02)          # carrillos
        d=res(d,elip(e,(.0315,.000,.0985),(.0215,.0135,.0175)),.014); 
        d=res(d,elip(e,(.074,-.050,.056),(.016,.030,.024)),.035) if s.delgado>0 else d
        # nariz
        n=u(caps(p,(0,.012,.0835-.0015*mu),(0,-.018+.001*mu,.1035-.006*ni-.0045*mu),.0060-.0005*mu,.0088-.0015*mu),bola(p,(0,-.0235+.0015*mu,.1040-.007*ni-.0040*mu),.0103-.002*mu-.0015*ni),.008+.003*mu); n=u(n,elip(e,(.0112,-.0270,.0920-.004*ni),(.0068,.0062,.0085)),.006); d=u(d,n,.010)
        # boca
        so=s.sonrisa*.006*(x/.024)**2; yb=y-so; zb=z+(x/.03)**2*.007; b=np.stack([x,yb,zb],-1); lu=elip(b,(0,-.0522,.0885),(.0235,.0046+.0012*mu,.0085)); lb=elip(b,(0,-.0615,.0872),(.0195,.0058+.0014*mu,.0088)); d=u(d,elip(p,(0,-.054,.066),(.030,.020,.020)),.022); d=u(d,u(lu,lb,.0015),.0035)
        # orejas
        o=gira(e,'y',-.32,(.074,-.002,-.010)); d=u(d,elip(o,(.079,-.003,-.012),(.0085,.031,.0185)),.006); d=res(d,elip(o,(.0885,.000,-.010),(.0065,.021,.0115)),.004)
        # cuello
        d=u(d,cadena(p,[(0,-.060,-.020,.048-.006*mu-.008*ni),(0,-.130,-.034,.050-.008*mu-.012*ni),(0,-.20,-.045,.060)],.03),.022)
        if s.edad>=.4 and not mu: d=u(d,elip(p,(0,-.138,.014),(.010,.014,.010)),.014)
        # ojos: globo y párpados
        oj=bola(e,(.0315,.0005,.0715),.0128*s.ojos)
        if fino or True:
            ex=(x-.0315)/(.0148*s.ojos); ey=y-.0005; ab=np.sqrt(np.clip(1-ex*ex,0,1)); arr=.0058*s.ojos*ab-.0012*vi*np.clip(ex,0,1); aba=-.0045*s.ojos*ab; hue=np.maximum(ey-arr,aba-ey); hue=np.where(np.abs(ex)<1,hue,.004); pa=bola(e,(.0315,.0005,.0712),.0146*s.ojos); pa=res(pa,np.maximum(hue,-(z-.078)),.0012); d=u(d,pa,.004)
        d=np.where((bola(e,(.0315,.0005,.0715),.0135*s.ojos)<0)&(np.abs(ex)<1)&(hue<.0006)&(z>.076),np.maximum(d,-hue-.0),d)
        if fino:
            for c0,c1,w,h in ([((.0150,-.022),(.0330,-.060),.0050,.0022*(.35+vi)*(1-ni)*(1-.5*mu))] if s.edad>.3 and not mu else [])+([((-.036,.052),(.036,.052),.0035,.0013*vi),((-.040,.064),(.040,.064),.0035,.0012*vi),((-.034,.075),(.034,.075),.0030,.0010*vi),((.050,.004),(.066,.012),.0028,.0012*vi),((.050,-.002),(.067,-.003),.0028,.0012*vi),((.049,-.007),(.064,-.017),.0026,.0011*vi),((.018,-.012),(.044,-.014),.0035,.0018*vi),((.036,-.064),(.040,-.088),.0045,.0018*vi),((.008,.027),(.0060,.036),.0025,.0005*vi)] if vi>0 else []):
                a=V(*c0);bb=V(*c1); w_=bb-a; g=np.stack([x if c0[0]>=0 else p[...,0],y+.003*np.sin(x*140) if abs(c0[1]-c1[1])<.001 else y],-1); t=np.clip(((g-a)@w_)/(w_@w_),0,1); r=lon(g-a-t[...,None]*w_); d=np.where(z>.03,d+F(h)*ss(w,0,r)*np.sin(np.pi*np.clip(t*.86+.07,0,1)),d)
            d=np.where(z>.05,d+.0016*ss(.0022,.0003,np.abs(yb+.0570+.02*(x/.03)**2*.05))*(x<.0245),d); d=res(d,elip(e,(.0058,-.0335,.0975-.005*ni),(.0032,.0030,.0050)),.002); d=d+(fbm(p,130,3,2)-.5)*(.0003+.0006*vi)
        return d*F(s.e),oj*F(s.e)
    def pelos(s,q,fino=True):
        """campo del pelo (lejos: >0 grande)"""
        p=q/F(s.e); e=esp(p); x,y,z=e[...,0],e[...,1],e[...,2]
        if s.calvo>=1: return np.full(x.shape,.05,F)
        gr=.008+.012*s.corte; d=elip(p,(0,.032,-.014),(.0765+gr*.8,.0935+gr,.098+gr)); d=u(d,elip(p,(0,-.030,-.052),(.062+gr*.6,.056,.048+gr)),.03)
        # nacimiento del pelo: h < 0 donde hay
        a=np.arctan2(x,z); on=.004*ruido(p,55,3)+.003*np.sin(p[...,0]*60)
        h=it(a,[0,.45,.80,1.05,1.22,1.45,1.62,2.0,2.5,3.15],[.069,.071,.058,.022,-.022,-.030,.028,.020,-.055,-.076])-y+on
        if s.calvo>=.5: h=np.maximum(h,y-(.030+.05*(1-s.calvo))-.012*ss(2.4,3.1,a)+on); h=np.maximum(h,(1.02-a)*.08)
        d=d+(gr+.0015)*ss(-.022,.004,h)
        if fino:
            f=np.stack([np.arctan2(p[...,0],p[...,2]+.02)*.11,p[...,1]*.18+p[...,2]*.05,np.sqrt(x*x+z*z)*.4],-1); d=d+.0036*(fbm(f,170,4,3)-.5)*ss(.004,-.02,h)+.0012*(ruido(f,560,5)-.5)
        return d*F(s.e)
    def pinta(s,q,n):
        p=q/F(s.e); e=esp(p); x,y,z=e[...,0],e[...,1],e[...,2]; vi=max(0.,s.edad*2-1); ni=max(0.,1-s.edad*2.5); c,g=lleno(p,s.piel,.17); a=fbm(p,18,1); c=c*(.90+.20*a)[...,None]
        ro=np.exp(-((x-.046)**2+(y+.030)**2)/.00038)*(z>.02); c,g=mezcla(c,g,ro*(.34+.12*ni+.2*s.mujer),s.piel*V(1.02,.66,.62)); c,g=mezcla(c,g,np.exp(-(x**2+(y+.024)**2)/.00020)*(z>.08)*.34,s.piel*V(1.0,.66,.60),.24); c,g=mezcla(c,g,ss(.07,.085,x)*.35,s.piel*V(.98,.62,.58))
        c,g=mezcla(c,g,np.exp(-((x-.030)**2+((y+.004)*1.4)**2)/.00022)*(z>.05)*(.30+.2*vi)*(1-.75*s.mujer),s.piel*V(.72,.52,.50))
        if vi>0: c,g=mezcla(c,g,ss(.45,.8,fbm(p,45,7))*.30*vi,s.piel*V(.80,.56,.48)); c,g=mezcla(c,g,ss(.80,.88,ruido(p,150,9))*.35*vi*ss(-.02,.05,y),s.piel*V(.64,.48,.40))
        zb=z+(x/.03)**2*.007; yb=y-s.sonrisa*.006*(x/.024)**2; b=np.stack([x,yb,zb],-1); la=np.minimum(elip(b*V(1,1,0),(0,-.0528+0,0),(.0236,.0050+.0012*s.mujer,1)),elip(b*V(1,1,0),(0,-.0612,0),(.0205,.0060+.0014*s.mujer,1))); la=np.where(z>.06,la,9.); la=np.maximum(la,(y+.0505-.0022*ss(.0,.006,x)*ss(.018,.006,x)-.0014)*(y>-.055)); c,g=mezcla(c,g,ss(.0012,-.0004,la)*(.85 if s.mujer else .55),s.labios,.30 if not s.mujer else .40); c,g=mezcla(c,g,ss(.0016,.0004,np.abs(yb+.0570))*(x<.0235)*(z>.05),s.piel*V(.30,.16,.15),.1)
        if s.barba>0: ba=ss(-.040,-.062,y-.03*ss(.045,.07,x)*ss(.045,.02,z))*ss(-.02,.012,z)*ss(-.128,-.112,y); ba=ba*(1-ss(.0012,-.0004,la)); c,g=mezcla(c,g,ba*s.barba*(.45+.55*ruido(p,520,2)),s.pelo*.7+s.piel*.12,.08)
        if s.sombra: so_=ss(.0215,.004,y-.004*(x-.03)/.015)*ss(-.001,.003,y)*ss(.0085,.016,x)*ss(.060,.046,x)*(z>.03); c,g=mezcla(c,g,so_*.8,C(*s.sombra),.40)
        if s.dientes>0: w=np.abs(yb+.0568)-.0032*s.dientes*np.sqrt(np.clip(1-(x/.0185)**2,0,1)); c,g=mezcla(c,g,ss(.0004,-.0004,w)*(x<.0185)*(z>.05),C(244,240,232),.42)
        # cejas
        w=np.clip((x-.012)/.036,0,1); yc=.0225+.0065*np.sin(w*2.4)-.004*w+.0030*(1-s.mujer)*0; ce=ss(.0040*(1-.45*w)*(.7 if s.mujer else 1)+.0008,.0010,np.abs(y-yc))*((x>.010)&(x<.050))*(z>.03); c,g=mezcla(c,g,ce*s.cejas*(.6+.4*ruido(p*V(3,1,1),420,6)),s.pelo*.8,.08)
        # ojos
        oj=bola(e,(.0315,.0005,.0715),.0135*s.ojos); m=(oj<.0007)&(self_h(x,y,s)<.0006)&(z>.074); r=np.sqrt((x-.0308)**2+(y-.0012)**2)/s.ojos; k=ss(.0066,.0060,r); bl=C(226,220,210)*np.ones_like(p); ir=s.iris*(.75+.6*ss(.0058,.002,r))[...,None]; o=bl*(1-k[...,None])+ir*k[...,None]; o=np.where((r<.0026)[...,None],C(8,8,8),o); br=np.sqrt((x-.0308+np.where(p[...,0]>0,-.0022,.0022))**2+(y-.0035)**2)<.0013; o=np.where(br[...,None],1.,o); so=ss(.0015,.0048,y+.001)*.55; o=o*(1-so)[...,None]; c=np.where(m[...,None],o,c); g=np.where(m,.47,g)
        pes=np.abs(self_h(x,y,s))<(.0011+.0008*s.mujer); c=np.where((pes&(z>.074)&(y>-.001)&(oj<.003))[...,None],C(26,18,14),c); return c.astype(F),g.astype(F)
    def pinta_pelo(s,q,n):
        p=q/F(s.e); c,g=lleno(p,s.pelo,.26); f=np.stack([np.arctan2(p[...,0],p[...,2]+.02)*.11,p[...,1]*.16+p[...,2]*.05,np.abs(p[...,2])*.2],-1); a=fbm(f,420,3,2); b=fbm(p,20,4); return (c*(.55+.55*a+.35*b)[...,None]).astype(F),g
def self_h(x,y,s):
    vi=max(0.,s.edad*2-1); ex=(x-.0315)/(.0148*s.ojos); ey=y-.0005; ab=np.sqrt(np.clip(1-ex*ex,0,1)); arr=.0058*s.ojos*ab-.0012*vi*np.clip(ex,0,1); aba=-.0045*s.ojos*ab; h=np.maximum(ey-arr,aba-ey); return np.where(np.abs(ex)<1,h,.004)
# ------------------------------------------------ manos
def agarre(p,c,eje,dorso,rb=.014,e=1.,pulgar=1,cierra=3.9):
    """mano cerrada en una barra: c = punto de la barra, dorso = hacia el dorso de la mano; pulgar = hacia qué lado de la barra"""
    a=V(*eje)/np.linalg.norm(eje); b=V(*dorso); b=b-a*(a@b); b/=np.linalg.norm(b); k=np.cross(a,b); q=(p-V(*c))/F(e); L=np.stack([q@a,q@b,q@k],-1); R=rb/e+.0088; d=elip(L,(0,R+.008,-.012),(.040,.0135,.034))
    for i in range(4):
        x=(-.030+i*.0200)*pulgar; r=.0088-.0006*abs(i-1.5); pts=[(x*1.0,math.cos(t)*R*(1.12 if t<.9 else 1.),math.sin(t)*R*1.05,r-.0006*j) for j,t in enumerate(np.linspace(-.1,cierra,6))]; d=u(d,cadena(L,pts,.004),.004)
    pts=[(.034*pulgar,R*.9,-.030,.011),(.046*pulgar,R*.1,-.024,.0100),(.036*pulgar,-R*.95,-.006,.0090),(.020*pulgar,-R*1.25,.006,.0080)]; d=u(d,cadena(L,pts,.006),.010); return d*F(e)
def abierta(p,mu,dir_,palma,e=1.,lado=1,curva_=.5,sep=.12):
    """mano extendida desde la muñeca mu: dir_ = hacia los dedos, palma = hacia dónde mira"""
    d_=V(*dir_)/np.linalg.norm(dir_); n=V(*palma); n=n-d_*(d_@n); n/=np.linalg.norm(n); x=np.cross(d_,n)*lado; q=(p-V(*mu))/F(e); L=np.stack([q@x,q@n,q@d_],-1); d=elip(L,(0,0,.048),(.039,.0125,.048)); d=u(d,caps(L,(0,0,-.02),(0,0,.03),.024),.02)
    for i in range(4):
        t=(i-1.5); l=[.070,.080,.076,.060][i]; r=.0082; x0=t*.0195; a=t*sep; pts=[]; z=.088-.004*t*t; y=0.; b=curva_*.35; xx=x0
        for j in range(4): pts.append((xx,y,z,r-.0007*j)); s_=l*[.42,.32,.26,0][j]; xx+=math.sin(a)*s_; y+=math.sin(b)*s_; z+=math.cos(b)*math.cos(a)*s_; b+=curva_*.55
        d=u(d,cadena(L,pts,.003),.005)
    d=u(d,cadena(L,[(-.026,.004,.018,.012),(-.048,.012,.048,.0105),(-.056,.022,.074,.0090),(-.054,.030,.092,.0078)],.005),.010); return d*F(e)
# ------------------------------------------------ ropa
def arrugas(p,a,b,donde,amp=.004,ancho=.07,fr=95.,s=0):
    """pliegues de una manga o pernera de a a b, apretados junto a los puntos `donde` (0..1)"""
    a,b=V(*a),V(*b); ba=b-a; L=float(np.linalg.norm(ba)); t=((p-a)@ba)/(L*L); w=0
    for c in donde: w=w+np.exp(-((t-c)*L/ancho)**2)
    n=ruido(p,9,s); return F(amp)*np.clip(w,0,1.2)*(np.sin(t*L*fr+n*7)*.5+.5*np.sin(t*L*fr*.53+n*11+2))
def caida(p,amp=.005,fr=30,s=0): """pliegues largos de tela que cuelga"""; n=fbm(p*V(1,.22,1),fr,s,2); return F(amp)*(n-.5)*2
class Ropa:
    """junta de campos con su pintura: pon(nombre, campo, pintura); el más cercano pinta"""
    def __init__(s): s.l=[]
    def pon(s,f,pinta): s.l.append((f,pinta)); return s
    def campo(s,fino=True): return lambda p:np.minimum.reduce([f(p,fino) for f,_ in s.l])
    def pinta(s,p,n):
        D=np.stack([f(p,True) for f,_ in s.l]); i=np.argmin(D,0); c=np.zeros_like(p);g=np.zeros(p.shape[0],F)
        for k,(_,q) in enumerate(s.l):
            m=i==k
            if m.any(): a,b=q(p[m],n[m]); c[m]=a; g[m]=b
        return c,g
def zapato(p,t,punta,arriba=(0,1,0),e=1.,suela=.012,cana=.0):
    """t = tobillo; punta = hacia dónde apunta el pie. devuelve (empeine, suela)"""
    b=base(t,punta,arriba); q=loc(p,b)/F(e); d=elip(q,(0,-.040,-.010),(.034,.038,.045)); d=u(d,elip(q,(0,-.058,.085),(.040,.026,.080)),.045); d=u(d,caps(q,(0,-.03,-.01),(0,.01+cana,-.008),.036,.038),.02); d=y_(d,-.078-q[...,1],.006); s=ext(np.minimum(np.sqrt((q[...,0]/1.)**2+(np.maximum(np.abs(q[...,2]-.055)-.075,0))**2)-.040-.004*np.sin(q[...,2]*22),9.),q[...,1]+.078+.0,suela*.5,.003); return d*F(e),s*F(e)
