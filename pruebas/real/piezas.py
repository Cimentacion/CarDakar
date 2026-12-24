"""Piezas sueltas realistas: tres ruedas, tres motores y tres transmisiones"""
from comun import *
ALU=(182,184,186); AC=(150,150,152)
# ================================================= ruedas (radio .5, ancho .32; eje x)
R,W=.5,.32
def pol(p): return p[...,0],np.sqrt(p[...,1]**2+p[...,2]**2),np.arctan2(p[...,2],p[...,1])
def lunar(p,f=True):
    """malla de alambre trenzado con zapatas de titanio, sin aire"""
    x,r,a=pol(p); pr=R-.012-.10*(np.abs(x)/(W/2))**3.2; d=np.abs(r-pr)-.0065
    if f: u1=a*R/.045; v1=x/.045; s=np.minimum(np.abs(rep(u1+v1,1.)),np.abs(rep(u1-v1,1.)))*.045; d=np.maximum(d,s-.0085)-.0006
    d=np.maximum(d,np.abs(x)-W/2); z=np.abs(rep(a*R+np.abs(x)*.75,.105)); d=np.minimum(d,np.maximum(np.maximum(np.abs(r-pr-.008)-.008,z-.019),np.abs(x)-W*.44)); 
    for s_ in(1,-1): d=np.minimum(d,np.sqrt((x-s_*W/2*.97)**2+(r-(R-.105))**2)-.014)
    d=np.minimum(d,np.maximum(np.abs(x)-.045,np.abs(r-.335)-.010)); d=np.minimum(d,np.maximum(np.abs(x-.10*np.cos(r*4.2))-.008,r-.40)); d=res(d,np.maximum(np.abs(ang(a,8)*r)-.045,np.abs(r-.25)-.055),.012); return u(d,cil(p,(-.12,0,0),(.15,0,0),.085,.02),.02)
def p_lunar(p,n): x,r,a=pol(p); c,g=metal(p,n,(176,176,172),.80,3,.25); pr=R-.012-.10*(np.abs(x)/(W/2))**3.2; z=np.abs(rep(a*R+np.abs(x)*.75,.105)); c,g=mezcla(c,g,(r>pr-.001)&(z<.020),C(206,176,120),.72); c,g=mezcla(c,g,(r<.40),C(196,164,92),.86); return mezcla(c,g,(r<.32)*ss(.45,.7,fbm(p,9,2))*.4,C(120,96,60),.6)
def panal(p,f=True):
    """banda de goma sobre un panal flexible: no lleva aire"""
    x,r,a=pol(p); d=np.maximum(np.abs(r-(R-.024))-.024,np.abs(x)-W/2+.012*ss(R-.02,R,r)); 
    if f: s=np.minimum(np.abs(rep(a*R+.02*np.sign(x),.055))-.006,np.abs(np.abs(x)-.055)-.005); d=np.maximum(d,-np.maximum(s,(R-.013)-r))
    # celdas hexagonales entre .30 y .455
    rr=np.log(np.maximum(r,.05)/.30)*.62; q=np.stack([a*14/math.tau,rr/.1346],-1); k=0; h1=np.stack([rep(q[...,0],1.),rep(q[...,1],1.732)],-1); h2=np.stack([rep(q[...,0]+.5,1.),rep(q[...,1]+.866,1.732)],-1); dd=lambda h:np.maximum(np.abs(h[...,0]),np.abs(h[...,0])*.5+np.abs(h[...,1])*.866); m=np.minimum(dd(h1),dd(h2)); ce=(.5-m)*.1346*(r/.30)-.0125; d=np.minimum(d,np.maximum(np.maximum(ce,np.abs(x)-W/2+.02),np.maximum(.295-r,r-.462)))
    d=np.minimum(d,np.maximum(np.abs(r-.292)-.010,np.abs(x)-W/2+.01)); d=np.minimum(d,np.maximum(np.abs(x-.075-.05*np.cos(r*9))-.012,r-.29)); d=res(d,np.maximum(np.abs(ang(a,6)*r)-.034-.03*ss(.12,.26,r),np.abs(r-.195)-.062),.012); return u(d,cil(p,(-.10,0,0),(.13,0,0),.052,.01),.01)
def p_panal(p,n): x,r,a=pol(p); c,g=goma(p,n,3); c,g=mezcla(c,g,(r<R-.05)&(r>.300),C(44,46,50),.30); m=metal(p,n,(188,190,194),.86,2,.12); k=r<.302; c=np.where(k[...,None],m[0],c); g=np.where(k,m[1],g); return mezcla(c,g,(np.abs(r-.292)<.012)&(x>W/2-.03),C(222,92,20),.42)
def palas(p,f=True):
    """neumático liso con palas de goma para cavar en la arena"""
    x,r,a=pol(p); R0=R-.062; d=-u(-(np.abs(r-(R0+.27)/2)-(R0-.27)/2),-(np.abs(x)-W/2),.05); s=ang(a,12)*r+.10*(np.abs(x)/(W/2))**2; w=np.maximum(np.maximum(np.abs(s)-.011-.010*ss(R,R0,r),np.abs(x)-W*.49),np.maximum(r-R,R0-.03-r)); d=u(d,w,.012)
    if f: d=bulto(d,np.where(np.abs(x)>W*.4,r-.36,9.),.006,.003); d=bulto(d,np.where(np.abs(x)>W*.4,r-.31,9.),.004,.002)
    d=np.minimum(d,np.sqrt((np.abs(x)-W*.46)**2+(r-.268)**2)-.013); d=np.minimum(d,np.maximum(np.abs(r-.255)-.008,np.abs(x)-W*.46)); d=np.minimum(d,np.maximum(np.abs(x-.06-.06*np.cos(r*8))-.009,r-.262)); d=res(d,np.sqrt((ang(a,5)*r)**2+(r-.17)**2)-.045,.01); d=u(d,cil(p,(-.10,0,0),(.13,0,0),.048,.01),.01)
    for k in range(12): t=math.tau*k/12; d=np.minimum(d,elip(p,(W*.47,math.cos(t)*.250,math.sin(t)*.250),(.012,.010,.010)))
    return d
def p_palas(p,n): x,r,a=pol(p); c,g=goma(p,n,4); m=metal(p,n,(200,60,34),.40,2,.2); m=(m[0],np.minimum(m[1],.44)); k=r<.272; c=np.where(k[...,None],m[0],c); g=np.where(k,m[1],g); return mezcla(c,g,(r>.240)&(r<.272)&(x>W*.42),C(190,190,192),.88)
# ================================================= motores (x ±.45, y 0..1, z ±.45)
def aletas(d,q,a,b,r,paso=.022,sale=.028): """camisa con aletas a lo largo de a→b"""; return d
def cilindro(p,a,b,r,fino=True,paso=.021,sale=.030):
    a,b=V(*a),V(*b); L=float(np.linalg.norm(b-a)); e=(b-a)/L; q=p-a; t=q@e; s=lon(q-t[...,None]*e); k=(t>L*.16)&(t<L*.80); al=np.where(k,sale*ss(paso*.30,paso*.18,np.abs(rep(t,paso))),0.); return np.maximum(s-r-al,np.maximum(-t,t-L))
def boxer(p,f=True):
    """doce cilindros tumbados, turbina de aire encima y doce trompetas"""
    d=caja(p,(0,.30,0),(.115,.135,.44),.03); e=esp(p); 
    for i in range(6): z=-.36+i*.144; d=np.minimum(d,cilindro(e,(.10,.30,z),(.40,.30,z),.047,f,.020,.017)); d=np.minimum(d,cil(e,(.385,.30,z),(.425,.30,z),.060,.01)); d=np.minimum(d,caps(e,(.36,.355,z),(.27,.46,z),.018)); t=np.clip((e[...,1]-.46)/.12,0,1); r=np.sqrt((e[...,0]-.27-.02*t)**2+(p[...,2]-z)**2); d=np.minimum(d,np.maximum(np.abs(r-.022-.022*t**3)-.004,np.abs(e[...,1]-.52)-.06)); d=np.minimum(d,cadena(e,[(.38,.25,z,.017),(.40,.15,z-.03,.018),(.34,.09,z-.05,.020)],.01))
    d=np.minimum(d,caps(e,(.34,.09,-.42),(.34,.09,.36),.034)); y=p[...,1]; r=np.sqrt(p[...,0]**2+(p[...,2]-.02)**2); a=np.arctan2(p[...,0],p[...,2]-.02); d=np.minimum(d,np.maximum(np.abs(r-.205)-.010,np.abs(y-.545)-.060)); d=np.minimum(d,np.maximum(r-.05,np.abs(y-.555)-.055)); pa=np.abs(ang(a+(y-.55)*4.,11)*r)-.010; d=np.minimum(d,np.maximum(np.maximum(pa,r-.196),np.abs(y-.55)-.035)); d=np.minimum(d,u(caja(p,(0,.46,.0),(.10,.05,.36),.04),cil(p,(0,.42,.02),(0,.49,.02),.20,.03),.04)); d=np.minimum(d,cil(p,(0,.30,.43),(0,.30,.49),.11,.01)); return np.minimum(d,cil(p,(0,.13,-.2),(0,.13,.2),.07,.02))
def p_boxer(p,n):
    c,g=metal(p,n,ALU,.74,3,.25); e=esp(p); y=p[...,1]; k=(e[...,0]>.15)&(e[...,0]<.352)&(np.abs(y-.30)<.075); c,g=mezcla(c,g,k,C(110,112,114),.62); c,g=mezcla(c,g,(e[...,0]>.383)&(np.abs(y-.30)<.066),C(26,26,28),.3); r=np.sqrt(p[...,0]**2+(p[...,2]-.02)**2); c,g=mezcla(c,g,(r<.197)&(y>.505),C(226,150,24),.42); c,g=mezcla(c,g,(np.abs(r-.205)<.016)&(y>.48),C(224,220,206),.38); c,g=mezcla(c,g,(y>.41)&(y<.505)&(e[...,0]<.21),C(222,218,204),.36); c,g=mezcla(c,g,(y<.245)&(e[...,0]>.28),C(150,104,66),.66); return mezcla(c,g,(y>.455)&(e[...,0]>.215),C(214,214,214),.93)
def hidro(p,f=True):
    """pila de hidrógeno: dos depósitos de carbono, el paquete de placas con su brillo azul y el motor eléctrico"""
    e=esp(p); d=caps(e,(.22,.60,-.26),(.22,.60,.26),.150); d=np.minimum(d,cil(e,(.22,.60,.38),(.22,.60,.47),.035,.008)); 
    for z in(-.17,.17): d=np.minimum(d,np.maximum(np.abs(np.sqrt((e[...,0]-.22)**2+(p[...,1]-.60)**2)-.156)-.008,np.abs(p[...,2]-z)-.018))
    b=caja(p,(0,.27,-.10),(.30,.155,.30),.02); 
    if f: b=surco(b,np.where(np.abs(p[...,2]+.10)<.25,rep(p[...,2],.018),9.),.006,.006)
    d=np.minimum(d,b); d=np.minimum(d,caja(p,(0,.27,-.405),(.33,.18,.022),.01)); d=np.minimum(d,caja(p,(0,.27,.205),(.33,.18,.022),.01)); m=cil(p,(0,.27,.24),(0,.27,.47),.165,.02); 
    if f: a=np.arctan2(p[...,0],p[...,1]-.27); m=surco(m,ang(a,22)*.165,.010,.008)
    d=np.minimum(d,m); d=np.minimum(d,cil(p,(0,.27,.46),(0,.27,.50),.05,.01)); d=np.minimum(d,caja(p,(0,.085,-.05),(.34,.03,.40),.01))
    for s in(1,-1): d=np.minimum(d,tubo(p,curva([(s*.22,.60,.45),(s*.30,.52,.47),(s*.33,.40,.36),(s*.31,.33,.22)],5),.014))
    return np.minimum(d,tubo(p,curva([(.0,.43,-.30),(0,.50,-.34),(.0,.47,.10),(0,.42,.33)],5),.022))
def p_hidro(p,n):
    e=esp(p); y=p[...,1]; c,g=metal(p,n,(196,198,200),.78,3,.1); t=(np.sqrt((e[...,0]-.22)**2+(y-.60)**2)<.152)&(np.abs(p[...,2])<.42); a=np.arctan2(e[...,0]-.22,y-.60); w=np.sin(a*26+p[...,2]*70)*np.sin(a*26-p[...,2]*70)>0; ca=C(24,25,28)*np.ones_like(p)*(1+.7*w)[...,None]; c=np.where(t[...,None],ca,c); g=np.where(t,.42,g); c,g=mezcla(c,g,t&(np.abs(np.abs(p[...,2]))<.05),C(44,150,210),.4); c,g=mezcla(c,g,t*rotulo(-p[...,2]*np.sign(p[...,0]),y,'H2',.05,0,.60)*(e[...,0]>.30),C(240,244,246),.4)
    s=(np.abs(p[...,0])<.302)&(np.abs(p[...,2]+.10)<.27)&(y<.43)&(y>.11); c,g=mezcla(c,g,s,C(40,44,50),.45); c,g=mezcla(c,g,s&(np.abs(rep(p[...,2],.018))<.0036),C(60,190,255),.4); m=(p[...,2]>.235)&(y<.45)&(np.abs(p[...,0])<.17); c,g=mezcla(c,g,m,C(226,110,24),.42); return mezcla(c,g,(y<.115),C(40,42,46),.3)
def petro(p,f=True):
    """un solo cilindro de barco petrolero: camisa enorme, culata con sus espárragos, bielas a la vista y volante"""
    d=caja(p,(0,.13,0),(.36,.13,.30),.02); 
    if f: d=surco(d,np.where(np.abs(p[...,0])>.35,rep(p[...,2],.10),9.),.010,.008)
    d=np.minimum(d,cilindro(p,(0,.40,0),(0,.83,0),.205,f,.034,.022)); d=np.minimum(d,cil(p,(0,.80,0),(0,.885,0),.250,.02)); d=np.minimum(d,cil(p,(0,.88,0),(0,.94,0),.13,.02)); a=np.arctan2(p[...,0],p[...,2])
    for k in range(10): t=math.tau*k/10; d=np.minimum(d,cil(p,(math.sin(t)*.205,.86,math.cos(t)*.205),(math.sin(t)*.205,.925,math.cos(t)*.205),.020,.004))
    for x,z in((.25,.20),(-.25,.20),(.25,-.20),(-.25,-.20)): d=np.minimum(d,cil(p,(x,.24,z),(x,.42,z),.028,.004))
    d=np.minimum(d,cil(p,(0,.38,0),(0,.42,0),.30,.01)); d=np.minimum(d,cil(p,(0,.24,0),(0,.40,0),.045)); d=np.minimum(d,caja(p,(0,.315,0),(.12,.04,.07),.01)); q=np.sqrt((p[...,1]-.36)**2+p[...,0]**2); ay=np.arctan2(p[...,0],p[...,1]-.36); z=p[...,2]-.37; v=np.maximum(np.abs(q-.285)-.035,np.abs(z)-.045); v=np.minimum(v,np.maximum(np.maximum(np.abs(ang(ay,6)*q)-.024,q-.27),np.abs(z)-.022)); v=np.minimum(v,cil(p,(0,.36,.30),(0,.36,.44),.055,.01)); d=np.minimum(d,v)
    d=np.minimum(d,cadena(p,[(-.20,.70,-.05,.05),(-.36,.70,-.08,.055),(-.40,.58,-.10,.055),(-.40,.30,-.10,.055)],.02)); d=np.minimum(d,cil(p,(.20,.62,-.08),(.40,.62,-.08),.075,.01)); d=np.minimum(d,cil(p,(.40,.62,-.08),(.42,.62,-.08),.095,.006)); return np.minimum(d,cil(p,(.16,.90,.0),(.16,1.02,.0),.018))
def p_petro(p,n):
    y=p[...,1]; r=np.sqrt(p[...,0]**2+p[...,2]**2); c,g=chapa(p*V(3,1,3),n,C(58,108,92),.35,.25,.38,3,.0,.3); m=metal(p,n,(170,168,162),.76,4,.4); k=((y>.80)&(r<.26))|((y>.24)&(y<.40)&(r<.30)&(p[...,2]<.30)); c=np.where(k[...,None],m[0],c); g=np.where(k,m[1],g); f_=(p[...,2]>.315); c,g=mezcla(c,g,f_,C(150,34,26),.40); q=np.sqrt((y-.36)**2+p[...,0]**2); c,g=mezcla(c,g,f_&(q>.312),C(176,174,168),.82); c,g=mezcla(c,g,(p[...,0]<-.30)&(y>.28),C(120,74,48),.5); return mezcla(c,g,ss(.6,.8,fbm(p*V(6,1,6),3,8))*.5,C(36,28,22),.36)
# ================================================= transmisiones
def doble(p,f=True):
    """caja de doble embrague: campana, carcasa con nervios y cárter de la mecatrónica"""
    r=np.sqrt(p[...,0]**2+(p[...,1]-.30)**2); z=p[...,2]; pr=it(z,[-.45,-.42,-.20,.10,.24,.30],[.10,.12,.155,.20,.285,.29]); d=np.maximum(r-pr,np.abs(z+.07)-.37); a=np.arctan2(p[...,0],p[...,1]-.30)
    if f: d=bulto(d,np.where((z<.27)&(z>-.40),ang(a,14)*r,9.),.007,.012); d=bulto(d,np.where(z<.2,rep(z,.12),9.),.007,.010)
    d=np.minimum(d,np.maximum(np.abs(r-.295)-.018,np.abs(z-.29)-.016)); d=res(d,np.maximum(r-.262,.10-z),.01)
    for k in range(10): t=math.tau*k/10; d=np.minimum(d,cil(p,(math.sin(t)*.298,.30+math.cos(t)*.298,.26),(math.sin(t)*.298,.30+math.cos(t)*.298,.318),.014,.003))
    for zz,rr_ in((.17,.225),(.225,.150)): d=np.minimum(d,np.maximum(np.abs(z-zz)-.016,np.abs(r-rr_*.62)-rr_*.38))
    if f: d=np.where((z>.12)&(r<.24),surco(d,ang(a,18)*r,.006,.006),d)
    d=np.minimum(d,cil(p,(0,.30,.1),(0,.30,.36),.030)); d=np.minimum(d,cil(p,(0,.30,-.45),(0,.30,-.52),.045,.005)); d=np.minimum(d,cil(p,(0,.30,-.51),(0,.30,-.535),.085,.005)); d=np.minimum(d,caja(p,(.15,.16,-.10),(.07,.09,.20),.02)); return np.minimum(d,cil(p,(.225,.16,-.16),(.25,.16,-.16),.035,.004))
def p_doble(p,n): z=p[...,2]; r=np.sqrt(p[...,0]**2+(p[...,1]-.30)**2); c,g=metal(p,n,(178,180,182),.70,3,.2); d=(z>.12)&(r<.245); c,g=mezcla(c,g,d,C(196,150,90),.72); c,g=mezcla(c,g,d&(r<.155)&(z>.20),C(206,60,34),.44); c,g=mezcla(c,g,(p[...,0]>.12)&(p[...,1]<.26)&(z<.11)&(r>.16),C(40,42,46),.35); return mezcla(c,g,(r>.27)&(z>.27),C(150,152,156),.8)
def cvt(p,f=True):
    """variador: dos poleas cónicas de titanio con su correa de eslabones"""
    d=9.
    for y,ab,rr_ in((.17,.032,.155),(.60,.012,.235)):
        q=np.sqrt((p[...,1]-y)**2+p[...,2]**2); x=np.abs(p[...,0]); d=np.minimum(d,np.maximum(np.maximum(q-.235,x-.150),(ab+q*.26*1.0-.0)-x-.0)); d=np.minimum(d,np.maximum(q-.05,x-.21)); d=np.minimum(d,np.maximum(q-.12,np.abs(x-.165)-.02))
        if f: d=np.where((x>.135)&(q<.24)&(q>.06),surco(d,ang(np.arctan2(p[...,2],p[...,1]-y),8)*q,.012,.008),d)
    # correa: envolvente de dos círculos
    r1,r2=.135,.215; a=p[...,1]-.17; b=np.abs(p[...,2]); L=.43; k=(r1-r2)/L; c_=math.sqrt(1-k*k); t=a*c_+b*k*1.0; h=np.where(a*c_-b*(-k)*1.0<0,0,0); m=np.stack([a,b],-1); s=np.clip((a*c_*c_+b*0)/L*1.0,0,1); d2=np.where((-k)*0+a-b*(k)/c_*1.0<0,np.sqrt(a*a+b*b)-r1,np.where(a-L-b*(k)/c_>0,np.sqrt((a-L)**2+b*b)-r2,b*c_+a*k-r1)); w=np.maximum(np.abs(d2)-.020,np.abs(p[...,0])-.052)
    if f: g=np.where(np.abs(a-L/2)<L/2,a,np.arctan2(p[...,2],np.where(a>L/2,a-L,a))*.2); w=np.maximum(w,-(np.abs(rep(g,.026))-.003)-0+0*g) if False else surco(w,rep(g,.024),.006,.010)
    d=np.minimum(d,w); d=np.minimum(d,cil(p,(.15,.17,0),(.32,.17,0),.034,.006)); return np.minimum(d,cil(p,(-.32,.60,0),(-.15,.60,0),.034,.006))
def p_cvt(p,n): c,g=metal(p,n,(158,152,146),.84,3,.1); x=np.abs(p[...,0]); k=(x<.054); q1=np.sqrt((p[...,1]-.17)**2+p[...,2]**2); q2=np.sqrt((p[...,1]-.60)**2+p[...,2]**2); k=k&(q1>.112)&(q2>.19); c,g=mezcla(c,g,k,C(214,164,62),.86); return mezcla(c,g,(x>.146)&(np.minimum(q1,q2)<.122),C(40,90,190),.62)
def super_(p,f=True):
    """tren de engranajes planetario, abierto por delante"""
    x=p[...,0];y=p[...,1]-.36;z=p[...,2]; r=np.sqrt(x*x+y*y); a=np.arctan2(x,y); di=lambda q,b,n_,rr_:q-rr_-.013*np.clip(np.cos(b*n_)*1.6,-1,1); d=np.maximum(np.abs(z)-.075,np.maximum(r-.325,-(di(r,a,60,.265)))); 
    if f: d=np.where(r>.31,surco(d,rep(z,.05),.006,.006),d)
    d=np.minimum(d,np.maximum(np.abs(z)-.065,di(r,a+math.pi/24,24,.095)))
    for k in range(4): t=math.tau*k/4+.2; X,Y=x-math.sin(t)*.180,y-math.cos(t)*.180; q=np.sqrt(X*X+Y*Y); b=np.arctan2(X,Y); d=np.minimum(d,np.maximum(np.maximum(np.abs(z)-.060,di(q,b,18,.074)),.022-q)); d=np.minimum(d,cil(p,(math.sin(t)*.180,.36+math.cos(t)*.180,-.10),(math.sin(t)*.180,.36+math.cos(t)*.180,.088),.020,.004))
    ca=np.maximum(np.abs(z+.105)-.016,r-.235); d=np.minimum(d,ca); d=np.minimum(d,cil(p,(0,.36,-.30),(0,.36,.22),.038,.006)); d=np.minimum(d,np.maximum(np.abs(z+.155)-.020,r-.335)); 
    for k in range(8): t=math.tau*k/8; d=np.minimum(d,cil(p,(math.sin(t)*.312,.36+math.cos(t)*.312,-.14),(math.sin(t)*.312,.36+math.cos(t)*.312,.098),.016,.004))
    return np.minimum(d,caja(p,(0,.035,-.10),(.30,.035,.12),.01))
def p_super(p,n): r=np.sqrt(p[...,0]**2+(p[...,1]-.36)**2); c,g=metal(p,n,(186,186,184),.88,3,.12); c,g=mezcla(c,g,(r<.112)&(r>.045)&(np.abs(p[...,2])<.067),C(220,172,70),.9); c,g=mezcla(c,g,(p[...,2]<-.12)|(p[...,1]<.07),C(150,40,30),.42); return mezcla(c,g,(r>.318)&(p[...,2]>-.09),C(64,68,74),.6)
if __name__=='__main__':
    f0=lambda f:(lambda p:f(p,False)); L=((-.20,-.53,-.53),(.20,.53,.53))
    v=Vehiculo('ruedas_nuevas',1.,1024)
    for k,f,q,c in(('lunar',lunar,p_lunar,2600),('panal',panal,p_panal,4200),('palas',palas,p_palas,2200)): v.pon(k,f0(f) if k!='panal' else f,*L,.0095,c,q,f,1.,ao=.05)
    v.guarda(lejos=300)
    v=Vehiculo('motores_nuevos',1.,1024)
    for k,f,q in(('boxer12',boxer,p_boxer),('hidrogeno',hidro,p_hidro),('petrolero',petro,p_petro)): v.pon(k,f0(f),(-.48,-.02,-.50),(.48,1.06,.52),.0105,6000,q,f,1.,ao=.06)
    v.guarda(lejos=300)
    v=Vehiculo('cajas_nuevas',1.,1024)
    for k,f,q in(('doble_embrague',doble,p_doble),('variador',cvt,p_cvt),('superdirecta',super_,p_super)): v.pon(k,f0(f) if k!='superdirecta' else f,(-.36,-.05,-.56),(.36,.88,.40),.0095,5000,q,f,1.,ao=.05)
    v.guarda(lejos=300)
