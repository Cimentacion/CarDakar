"""El Topo: tuneladora sobre orugas con una broca en espiral (diseño propio)"""
from orugas import *
AM=C(206,158,42); OLI=C(150,146,84); GR=C(70,70,68); DV='/usr/share/fonts/truetype/google-fonts/ofl/anton/Anton-Regular.ttf'
RU=[(2.05,.52,.43),(1.25,.24,.21),(.62,.24,.21),(0,.24,.21),(-.62,.24,.21),(-1.25,.24,.21),(-2.05,.52,.43)]
TR=Tren(RU,1.20,.74,42)
YB,ZB=2.12,1.42          # eje de la broca y dónde empieza
def bajos(p,f=True):
    e=esp(p); y,z=p[...,1],p[...,2]; d=caja(p,(0,.70,0),(.84,.30,1.55),.05); d=np.minimum(d,ext(poli(z,y,[(1.50,.48),(2.05,.62),(2.05,.84),(1.50,.98)],.02),p[...,0],.60,.03)); d=np.minimum(d,cil(p,(0,.74,1.0),(0,1.0,1.0),.42,.03)); d=np.minimum(d,cil(p,(0,.95,0),(0,1.16,0),.95,.02)); 
    if f: d=surco(d,np.where(np.abs(z)<1.5,np.minimum(np.abs(rep(z,.55)),np.abs(y-.70)),9.),.008,.010); r=np.hypot(p[...,0],z-1.0); d=bulto(d,np.where(y>.98,np.hypot(ang(np.arctan2(p[...,0],z-1.0),8)*r,r-.34),9.),.03,.02)
    d=np.minimum(d,caja(e,(1.20,1.10,0),(.40,.025,1.95),.01)); d=np.minimum(d,caja(e,(1.0,1.02,1.2),(.12,.08,.10),.02)); return np.minimum(d,caja(e,(1.0,1.02,-1.2),(.12,.08,.10),.02))
def pinta_bajos(p,n): c,g=vieja(p,n,np.where((p[...,1]>1.05)[...,None],AM*.9,GR),3,.8,.6,.34,.2,1.4); return mezcla(c,g,(np.abs(p[...,2])>1.70)&(p[...,1]>1.05)&(np.abs(p[...,0])>.85)&(riesgo(p[...,0],p[...,2])>0),C(26,24,22),.25)
def cubo(p,z0,z1,y0,y1,w,r=.05): return caja(p,(0,(y0+y1)/2,(z0+z1)/2),(w,(y1-y0)/2,(z1-z0)/2),r)
def cab2(z,y): return poli(z,y,[(-.62,2.66),(.42,2.66),(.62,2.95),(.40,3.62),(-.62,3.66)],.03)
def cab_d(p): return ext(cab2(p[...,2],p[...,1]),p[...,0],.66-.10*ss(2.9,3.66,p[...,1]),.06)
def vfr(x,y): return caja2(x,y-3.26,.50,.25,.05)
def vla(z,y): return caja2(z+.10,y-3.26,.36,.25,.05)
PAN=[(-2.0,1.75,.28,.42),(-1.36,1.75,.28,.42),(-.72,1.75,.28,.42),(-.08,1.75,.28,.42)]
def cuerpo(p,f=True):
    x,y,z=np.abs(p[...,0]),p[...,1],p[...,2]; d=ext(poli(z,y,[(-2.42,1.16),(-2.52,1.34),(-2.52,2.30),(-2.30,2.52),(.05,2.62),(.42,2.40),(.42,1.16)],.03),p[...,0],1.20,.06); s=9.
    if f:
        for zz,yy,a,b in PAN: s=np.minimum(s,np.abs(caja2(z-zz,y-yy,a,b,.03)))
        d=np.where(x>1.1,surco(d,s,.009,.012),d); re=np.where((x>1.1),np.minimum(caja2(z+2.0,y-1.62,.20,.20,.02),caja2(z+.08,y-1.92,.20,.16,.02)),9.); d=np.where(re<0,d+.022*ss(0,-.012,re)-.016*np.sin(y*math.tau/.066)*ss(0,-.02,re),d); d=np.where(x>1.1,bulto(d,np.where(np.hypot(z+1.36,y-1.95)<.2,np.hypot(z+1.36,y-1.95)-.12,9.),.014,.012),d); d=np.where(x>1.1,bulto(d,np.abs(y-2.24)-.0,.022,.016),d)
        tr=np.where(z<-2.4,np.minimum(caja2(p[...,0]-.45,y-1.80,.42,.40,.03),caja2(p[...,0]+.50,y-1.80,.40,.40,.03)),9.); d=np.where(tr<0,d+.024*ss(0,-.012,tr)-.017*np.sin(y*math.tau/.080)*ss(0,-.02,tr),d); d=np.where(z<-2.4,bulto(d,tr,.014,.010),d)
    ca=cab_d(p); hue=np.maximum(ca+.035,2.72-y); ca=res(ca,hue,.004); ca=np.maximum(ca,-np.maximum(vfr(p[...,0],y),.05-z)); ca=np.maximum(ca,-np.maximum(vla(z,y),.35-x))
    if f: ca=np.where(z>.3,bulto(ca,np.abs(vfr(p[...,0],y)-.018),.016,.010),ca); ca=np.where(x>.45,bulto(ca,np.abs(vla(z,y)-.018),.016,.009),ca)
    d=np.minimum(d,ca); d=np.minimum(d,caja(p,(0,3.69,-.10),(.74,.035,.66),.02))
    # soporte de la broca: cuna y carcasa del motor
    r=np.hypot(p[...,0],y-YB); a=np.arctan2(p[...,0],y-YB); m=np.maximum(r-it(z,[.0,.42,.60,1.0,1.10,1.25,1.34],[.80,.80,.74,.74,.90,.96,.96]),np.maximum(.0-z,z-1.34)); 
    if f: m=np.where((z>.45)&(z<1.0),m-.020*ss(.3,.6,np.cos(a*20)),m); m=np.where(z>1.08,bulto(m,np.hypot(ang(a,18)*r,z-1.22),.026,.022),m)
    d=np.minimum(d,m); d=np.minimum(d,caja(p,(0,1.42,.78),(.62,.30,.42),.05)); e=esp(p); 
    for t in(.62,): d=np.minimum(d,cil(e,(math.sin(t)*.98,YB+math.cos(t)*.98,.10),(math.sin(t)*.98,YB+math.cos(t)*.98,1.10),.115,.02)); d=np.minimum(d,cil(e,(math.sin(t)*.98,YB+math.cos(t)*.98,.95),(math.sin(t)*.98,YB+math.cos(t)*.98,1.02),.145,.01))
    d=np.minimum(d,cil(e,(1.02,1.42,.30),(1.02,1.42,1.18),.12,.02))
    # depósito, escapes, ventilador del techo
    d=np.minimum(d,caps(p,(-.62,2.74,-2.0),(-.62,2.74,-1.10),.21)); d=np.minimum(d,cil(p,(.72,2.5,-2.02),(.72,3.12,-2.02),.075,.01)); d=np.minimum(d,cil(p,(.48,2.5,-2.02),(.48,3.12,-2.02),.075,.01)); d=np.minimum(d,cil(p,(.60,2.5,-1.34),(.60,2.70,-1.34),.32,.02)); return d
def pinta_cuerpo(p,n):
    x,y,z=np.abs(p[...,0]),p[...,1],p[...,2]; c0=np.where(((z<-1.70)|((z>-1.04)&(z<-.42)&(y<2.2)))[...,None],OLI,AM); c0=np.where(((z>.44)&(y<2.62)|(z>.62))[...,None],GR,c0); c0=np.where(((np.hypot(p[...,0]+.62,y-2.74)<.225)&(z<-.85)&(z>-2.3))[...,None],C(112,132,92),c0); c,g=vieja(p,n,c0,17,.8,.55,.36,1.0,3.8)
    den=(cab_d(p)<-.02)&(y>2.7); c,g=mezcla(c,g,den,C(80,78,70),.15); c,g=mezcla(c,g,((np.abs(vfr(p[...,0],y)-.006)<.022)&(z>.3)&(y>2.9))|((np.abs(vla(z,y)-.006)<.022)&(x>.45)&(y>2.9)),C(26,25,24),.2); re=np.where(x>1.1,np.minimum(caja2(z+2.0,y-1.62,.20,.20,.02),caja2(z+.08,y-1.92,.20,.16,.02)),9.); tr=np.where(z<-2.4,np.minimum(caja2(p[...,0]-.45,y-1.80,.42,.40,.03),caja2(p[...,0]+.50,y-1.80,.40,.40,.03)),9.); c,g=mezcla(c,g,np.minimum(re,tr)<-.004,C(40,38,34),.3)
    w=fbm(p,14,3)>.30; rx=np.where(p[...,0]>0,-z,z); sg=np.where(p[...,0]>0,-1.,1.); la=x>1.1; c,g=mezcla(c,g,la*w*rotulo(rx,y,'TÚNELES EL TOPO',.17,sg*-1.05,2.385,fuente=DV),C(30,28,26),.35); c,g=mezcla(c,g,la*w*rotulo(rx,y,'T-3',.24,sg*-.72,1.72,fuente=DV),C(236,230,210),.35); ce=np.where(z<-2.4,1.,0.); c,g=mezcla(c,g,ce*w*rotulo(-p[...,0],y,'EL TOPO',.16,0.,2.36,fuente=DV),C(30,28,26),.35); k=(z<-2.40)&(y<1.36); c,g=mezcla(c,g,k*riesgo(p[...,0],y,.22),C(26,24,22),.3); c,g=mezcla(c,g,(z>.36)&(z<.46)&(y<1.40)&(riesgo(p[...,0],y,.22)>0),C(26,24,22),.3); return mezcla(c,g,(y>3.05)&(z<-1.9)&(p[...,0]>.35),C(40,34,30),.2)
# ---- broca y corona: cero en el eje, arrancan en z=0
LB=2.55
def broca(p,f=True):
    x,y,z=p[...,0],p[...,1],p[...,2]; r=np.hypot(x,y); a=np.arctan2(y,x); t=np.clip(z/LB,0,1); rc=.90*(1-t)**.86+.012; h=(a/math.tau+4.6*t**.92)%1.; w=ss(0,.10,h)*(1-ss(.62,1.,h)); d=(r-rc*(.74+.26*w))*.55; d=np.maximum(d,np.maximum(-.10-z,z-LB)); 
    if f: d=d+.006*np.sin(z*60+a*2)*ss(.3,.5,h)*ss(1.,.8,h)-.010*ss(.7,.9,fbm(p,9,3))
    return d
def pinta_bro(p,n):
    c,g=metal(p,n,(140,124,110),.66,5,.5); t=np.clip(p[...,2]/LB,0,1); h=(np.arctan2(p[...,1],p[...,0])/math.tau+4.6*t**.92)%1.; c,g=mezcla(c,g,ss(.02,.08,h)*ss(.26,.14,h),C(206,204,200),.90); a=fbm(p,5,7); c,g=mezcla(c,g,ss(.48,.66,a)*.6*ss(.3,.6,h),C(98,72,52),.15); return mezcla(c,g,ss(.55,.95,h)*.5,C(48,40,36),.3)
def corona(p,f=True):
    r=np.hypot(p[...,0],p[...,1]); a=np.arctan2(p[...,0],p[...,1]); z=p[...,2]; d=np.maximum(np.abs(r-.90)-.095,np.abs(z-.03)-.12); b=ang(a,26); d=np.minimum(d,np.maximum(np.maximum(np.abs(b)*r-.050,np.abs(r-1.02)-.060),np.abs(z-.06)-.17)); k=ang(a+.12,8); q=np.stack([k*r,r-.98,z-.10],-1); d=np.minimum(d,caja(q,(0,0,.06),(.11,.12,.15),.02)); return np.minimum(d,np.maximum(np.maximum(np.abs(k*r)-.045-.20*np.clip(.34-z,-.2,.2),np.abs(r-1.02)-.05),np.abs(z-.33)-.10))
def pinta_cor(p,n): c,g=pinta_acero(p,n,9); r=np.hypot(p[...,0],p[...,1]); c=c*.75; return mezcla(c,g,(p[...,2]>.30)|((r>1.06)&(p[...,2]>.1)),C(186,182,174),.85)
def piso(p,f=True):
    """pasarelas de rejilla, escalera"""
    e=esp(p); y,z=p[...,1],p[...,2]; d=caja(e,(1.48,1.52,-.62),(.28,.022,1.55),.008); d=np.minimum(d,caja(e,(1.48,1.47,-.62),(.03,.05,1.50),.01)); 
    if f: d=np.maximum(d,-np.maximum(np.maximum(np.abs(rep(z,.075))-.024,np.abs(rep(e[...,0]-1.48,.140))-.055),np.maximum(np.abs(e[...,0]-1.48)-.255,np.abs(y-1.52)-.1)))
    for zz in(-1.9,-.9,.4): d=np.minimum(d,caps(e,(1.20,1.24,zz),(1.72,1.50,zz),.022))
    # escalera de la pasarela al techo (lado izquierdo, atrás → delante)
    for k in range(6): d=np.minimum(d,caja(p,(1.46,1.70+.165*k,-1.92+.20*k),(.20,.014,.085),.004))
    for sx in(1.25,1.67): d=np.minimum(d,ext(poli(z,y,[(-2.10,1.54),(-1.90,1.54),(-.72,2.60),(-.92,2.60)],.004),p[...,0]-sx,.014,.004))
    return d
def pinta_piso(p,n): c,g=vieja(p,n,C(96,94,86),41,.6,.6,.3,1,3); return mezcla(c,g,(np.abs(p[...,0])>1.2)&(p[...,1]>1.6),AM,.36)
if __name__=='__main__':
    E=1.14; v=Vehiculo('topo',E,1664); f0=lambda f:(lambda p:f(p,False))
    v.pon('caja',f0(bajos),(-1.64,.36,-2.0),(1.64,1.20,2.12),.023,2800,pinta_bajos,bajos,.55,ao=.12)
    for s in(1,-1): lo,hi=(.80,1.60) if s>0 else (-1.60,-.80); v.pon('caja',f0(TR.ruedas),(lo,.0,-2.54),(hi,1.0,2.54),.020,3000,lambda p,n,s=s:pinta_acero(p,n,5+s),TR.ruedas,.45,ao=.10)
    v.pon('caja',f0(TR.bastidor),(-1.60,.30,-2.05),(1.60,.76,2.05),.021,800,lambda p,n:vieja(p,n,GR,31,.8,.7,.3,0,1),None,.38)
    v.pon('zapata',f0(TR.zapata),(-.40,-.07,-.15),(.40,.09,.15),.011,240,lambda p,n:pinta_acero(p,n,3),TR.zapata,.7,ao=.03)
    v.pon('caja',f0(cuerpo),(-1.26,1.10,-2.58),(1.26,3.76,1.42),.022,10500,pinta_cuerpo,cuerpo,.95,dentro=lambda p:(cab_d(p)<-.02)&(p[...,1]>2.70),ao=.12)
    v.pon('caja',piso,(-1.80,1.18,-2.20),(1.80,2.66,1.0),.0125,4200,pinta_piso,None,.42) if False else v.pon('caja',f0(piso),(-1.80,1.18,-2.20),(1.80,2.66,1.0),.0135,2400,pinta_piso,piso,.55,ao=.05)
    v.pon('broca',f0(broca),(-.96,-.96,-.12),(.96,.96,LB+.03),.019,3600,pinta_bro,broca,.95,ao=.10)
    v.pon('corona',f0(corona),(-1.18,-1.18,-.14),(1.18,1.18,.46),.018,3600,pinta_cor,corona,.75,ao=.06)
    Y=(.84,.66,.18); O=(.80,.52,.14)
    for s in(1,-1):
        barandilla(v,'caja',[(s*1.24,1.53,.92),(s*1.74,1.53,.92),(s*1.74,1.53,-2.15)] if s<0 else [(s*1.24,1.53,.92),(s*1.74,1.53,.92),(s*1.74,1.53,-2.15),(s*1.24,1.53,-2.15)],.56,Y,.017,.62)
    barandilla(v,'caja',[(1.10,2.58,-.62),(1.10,2.52,-2.26),(-1.10,2.52,-2.26),(-1.10,2.58,-.62)],.50,Y,.017,.62)
    barandilla(v,'caja',[(.68,3.72,.52),(.68,3.72,-.72),(-.68,3.72,-.72),(-.68,3.72,.52),(.68,3.72,.52)],.30,Y,.015,.6)
    K=(.10,.10,.10); T=lambda pts,r,c=K,g=.3,l=6:v.tubo('caja',pts,r,c,g,l)
    for k in range(6): a=-.9+.36*k; T(curva([(math.sin(a)*.70,YB+math.cos(a)*.70,.30),(math.sin(a)*.92,YB+math.cos(a)*.95,.62),(math.sin(a)*.86,YB+math.cos(a)*.86,1.14)],4),.026,(.12,.12,.12) if k%2 else (.45,.16,.10),.25)
    for k in range(5): T(curva([(-.95+.09*k,1.72,-2.52),(-1.0+.10*k,1.30-.04*k,-2.74-.03*k),(-.35+.10*k,1.12-.05*k,-2.78-.03*k),(.55+.07*k,1.42,-2.52)],5),.024)
    for sx in(.84,-.84): T([(sx,1.55,1.0),(sx,1.95,1.12),(sx*.95,2.0,1.12)],.03)
    for sx in(.52,0,-.52):
        fc=(sx,3.80,.60); v.pon('caja',lambda p,fc=fc:np.minimum(np.minimum(*faro(p,fc,(0,-.10,1),.080,.10)[:2]),faro(p,fc,(0,-.10,1),.080,.10)[2]),(sx-.11,3.69,.44),(sx+.11,3.91,.68),.011,240,lambda p,n,fc=fc:(lambda a,b,k,l_:(np.choose(np.argmin(np.stack([a,b,k]),0)[...,None],[np.broadcast_to(C(30,30,30),p.shape),np.broadcast_to(C(150,150,150),p.shape),l_[0]]),np.choose(np.argmin(np.stack([a,b,k]),0),[np.full(len(p),.3,F),np.full(len(p),.85,F),l_[1]])))(*faro(p,fc,(0,-.10,1),.080,.10),pinta_faro(p,fc,(0,-.10,1),.080)),None,.7,ao=.02)
    v.tubo('luz',[(.40,3.72,-.45),(.40,3.90,-.45)],.07,(1.,.62,.10),.4,10); T([(-.45,3.72,-.45),(-.47,4.55,-.50)],[.008,.004])
    # conductor y dos operarios en las pasarelas
    J=dict(pel=(0,2.90,-.18),pec=(0,3.145,-.20),cue=(0,3.31,-.18),mira=(0,-.05,1),ho=[(.18,3.26,-.20),(-.18,3.26,-.20)],co=[(.27,3.05,-.08),(-.27,3.05,-.08)],mu=[(.20,3.04,.14),(-.20,3.04,.14)],ca=[(.09,2.89,-.14),(-.09,2.89,-.14)],ro=[(.12,2.88,.16),(-.12,2.88,.16)],to=[(.12,2.74,.24),(-.12,2.74,.24)],pie=[(0,-.05,1),(0,-.05,1)],man=[((0,-.1,1),(0,-1,0),.9,.05),((0,-.1,1),(0,-1,0),.9,.05)])
    obrero(v,'caja','caja',J,(0,3.445,-.15),caras=1500,peso=.35,cara=Cara(.5,(190,140,110),(40,32,28),barba=.4)); v.pon('caja',lambda p:np.minimum(caja(p,(0,2.84,-.20),(.20,.05,.18),.03),np.minimum(caja(p,(0,3.05,-.38),(.19,.24,.05),.03),caja(p,(0,2.96,.28),(.52,.10,.08),.03))),(-.56,2.76,-.46),(.56,3.32,.40),.016,400,lambda p,n:cuero(p,n,(48,44,40),3),None,.35)
    def pie(x0,y0,z0,g,k):
        R=lambda a:(x0+a[0]*math.cos(g)+a[2]*math.sin(g),y0+a[1],z0-a[0]*math.sin(g)+a[2]*math.cos(g)); D=lambda a:(a[0]*math.cos(g)+a[2]*math.sin(g),a[1],-a[0]*math.sin(g)+a[2]*math.cos(g))
        m=[(.33,1.02,.28),(-.33,1.02,.28)] if k==0 else [(.10,1.16,.32),(-.33,1.02,.26)]
        J=dict(pel=R((0,.95,0)),pec=R((0,1.27,.01)),cue=R((0,1.47,.03)),mira=D((0,-.05,1)),ho=[R((.19,1.41,0)),R((-.19,1.41,0))],co=[R((.28,1.14,.04)),R((-.28,1.14,.04))],mu=[R(m[0]),R(m[1])],ca=[R((.09,.92,0)),R((-.09,.92,0))],ro=[R((.12,.50,.05)),R((-.12,.50,.03))],to=[R((.14,.09,-.02)),R((-.14,.09,-.05))],pie=[D((.1,0,1)),D((-.1,0,1))],man=[(D((0,-.2,1)),(0,-1,0),1.2,.05),(D((0,-.2,1)),(0,-1,0),1.2,.05)])
        q=R((0,1.62,.045)); obrero(v,'caja',f'cab{k}',J,q,mira=D((0,-.12,1)),caras=2800,peso=.48,chal=C(236,96,22) if k==0 else C(214,220,40),cara=Cara(.35+.3*k,(196,146,116) if k==0 else (150,104,76),(40,30,26),barba=.6-.4*k)); return q
    Q0=pie(1.46,1.545,.20,.9,0); Q1=pie(-1.44,1.545,-1.15,-2.2,1); print('cabezas',np.array(Q0)*E,np.array(Q1)*E)
    fr=lambda p:cab_d(p)
    cristal(v,'cristal',fr,'z',(-.51,.51),(3.0,3.52),vfr,6,desde=1.2)
    for s in(1,-1): cristal(v,'cristal',fr,'x',(-.47,.27),(3.0,3.52),vla,5,desde=.9,sentido=s)
    o=lambda c:(lambda q:q+np.array(c)*E); H=camino(RU,TR.N)[0]
    def zap(s,k): a=H[k]; t=H[(k+1)%TR.N]-H[k-1]; t/=np.linalg.norm(t); z=np.array([0,t[1],t[0]]); y=np.array([0,-t[0],t[1]]); y=y if y@np.array([0,a[1]-.4,a[0]])>0 else -y; R=np.stack([np.cross(y,z),y,z]); return lambda q:q@R+np.array([s*TR.X,a[1],a[0]])*E
    v.guarda(lejos=4600,poses={'broca':o((0,YB,ZB)),'corona':o((0,YB,ZB)),'cab0':o(Q0),'cab1':o(Q1),'zapata':[zap(s,k) for s in(1,-1) for k in range(TR.N)]})
