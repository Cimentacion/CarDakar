"""La Coronela, solo ella (el caballo va en amazona.py): lancera de cuento, casaca azul con peto carmesí, calzón blanco, botas y chascás de copa cuadrada.
Personaje y uniforme propios. El cuerpo es el de vedette.py, vestido: en cruz, de una pieza, y lo dobla el mismo sombreador (scripts/Vedette.gd)"""
import vedette as W
from vedette import *
AZ=C(34,46,92); CR=C(186,28,46); PLA=C(216,216,226); BLN=C(224,215,202); CUE=C(112,70,44); BOT=C(30,27,33); PELO=C(222,222,236)
L_=LB+LA
def busto(p): """el tronco con la casaca puesta: la tela tapa el hueco entre los pechos"""; return u(W.tronco(p),elip(p,(0,.258,.050),(.080,.046,.050)),.035)
def manga(p):
    l=alb(p); e=esp(p); y=l[...,1]; b=perfil(l,[-L_-.01,-L_+.07,-LB-.075,-LB-.02,-LB+.03,-.13,-.06,0,.03],[.0330,.0350,.0405,.0400,.0400,.0435,.0465,.0480,.0480],[0,0,.002,-.002,.001,.004,.001,0,0]); b=np.maximum(np.maximum(b,-L_-.0-y),y-.025); b=u(b,elip(e,(.165,.379,-.014),(.065,.0480,.0500)),.030)
    return u(u(b,caps(e,(.108,.345,.020),(.195,.372,-.002),.022,.026),.034),caps(e,(.106,.328,-.052),(.195,.370,-.026),.030,.031),.045)
def bajo(p): x=np.abs(p[...,0]); return np.where(p[...,2]>0,.030-.075*ss(.02,.12,x),-.045)
def pliegue(p):
    """arrugas donde la tela se dobla: codos, axilas y encima del cinturón"""
    l=alb(p); a=np.exp(-((l[...,1]+LB)/.060)**2)+.6*np.exp(-((l[...,1]+.02)/.045)**2); n=ruido(p,11,3); w=a*(np.abs(p[...,0])>.10)*np.sin(l[...,1]*150+n*9+l[...,2]*30)*.0022; return w+.0022*np.exp(-((p[...,1]-.115)/.030)**2)*np.sin(p[...,1]*190+ruido(p,9,5)*8)
def casaca(p,f=True):
    d=np.maximum(u(busto(p)-.0095,manga(p),.035),bajo(p)-p[...,1]); pe=np.abs(peto(p)); pe=pe
    if f: d=d-pliegue(p)-.0032*ss(.0015,-.0015,peto(p)); d=surco(d,np.where((p[...,2]>.01)&(p[...,1]>.05)&(p[...,1]<.42),p[...,0],9.),.0022,.0016)
    co=lambda k:cordon(p,k); return np.minimum(np.minimum(d,faldon(p,f)),np.minimum(cuello_c(p),np.minimum(charretera(p,f),np.minimum(co(0),np.minimum(co(1),co(2))))))
def peto(p): """peto carmesí: <0 dentro (en el plano, delante)"""; x=np.abs(p[...,0]); y=p[...,1]; w=it(y,[.02,.075,.16,.28,.36,.42],[.040,.044,.062,.096,.104,.080]); return np.where(p[...,2]>.0,np.maximum(x-w,np.maximum(y-.405,.040-y)),.05)
def cuello_c(p): x,y,z=p[...,0],p[...,1],p[...,2]+.016; r=np.sqrt(x*x+z*z); a=np.abs(np.arctan2(x,z)); return np.maximum(np.maximum(np.abs(r-.0500-.10*np.clip(.47-y,0,.1))-.0045,np.abs(y-.478)-.030),(.05+2.2*np.clip(y-.478,0,1)-a)*.05)
def faldon(p,f=True): """faldones de atrás"""; y=p[...,1]; d=np.maximum(np.abs(W.carne_t(p)-.0170)-.0045,np.maximum(np.maximum(y-.03,-.185-y),np.maximum(np.abs(p[...,0])-.125+.10*np.clip(-y,0,.3),p[...,2]+.005))); return np.maximum(d,.004-np.abs(p[...,0])+.03*np.clip(y,-.02,1)-.0) if True else d
def cinto(p,f=True): d=np.maximum(np.abs(busto(p)-.0150)-.0060,np.abs(p[...,1]-.078)-.0175); return np.minimum(d,np.maximum(np.maximum(np.abs(p[...,0])-.024,np.abs(p[...,1]-.078)-.021),np.maximum(np.abs(busto(p)-.020)-.006,-p[...,2])))
def charretera(p,f=True):
    e=esp(p); l=alb(p); pad=elip(e,(.158,.4275,-.014),(.055,.0135,.043)); r=np.hypot(l[...,0],l[...,2]); a=np.arctan2(l[...,2],l[...,0]); y=l[...,1]; ro=.0500+.004; fl=np.maximum(np.maximum(np.abs(r-ro-.05*np.clip(-.03-y,0,.1))-.0055,np.maximum(y+.028,-.092+.008*np.abs(np.sin(a*13))-y)),(np.abs(a)-1.75)*.05); fl=fl if not f else fl+.0032*np.abs(np.sin(a*26))**2
    bo=np.maximum(np.maximum(np.abs(r-ro)-.0085,np.abs(y+.030)-.0070),(np.abs(a)-1.78)*.05); return np.minimum(u(pad,bo,.006),fl)
def cordon(p,k):
    """cordones de plata del hombro izquierdo al peto"""
    q=V(.150,.400),V(.040,.372-.004*k); s=np.clip((q[0][0]-p[...,0])/(q[0][0]-q[1][0]),0,1); yc=q[0][1]+(q[1][1]-q[0][1])*s-(.050+.030*k)*4*s*(1-s)*(1-.25*s); g=np.hypot((p[...,1]-yc)*(.62+.0*k),busto(p)-.0145)-.0046; g=np.maximum(g,np.maximum(p[...,0]-q[0][0],q[1][0]-p[...,0])); return np.where(p[...,2]>.0,g*.8,.05)
def calzon(p,f=True):
    d=np.maximum(W.carne_t(p)-.0065,p[...,1]-.10); m=p[...,1]<.0
    if f and m.any():
        l=alp(p); y=l[...,1]; w=.8*np.exp(-((y+.02)/.055)**2)+np.exp(-((y+LM-.02)/.050)**2); d=d-w*.0024*np.sin(y*130+l[...,0]*40+ruido(p,10,7)*9)
        d=surco(d,np.where((np.abs(y+.20)<.24),l[...,2]+.002+.02*(y+.2),9.)+9*(l[...,0]<0),.0022,.0012)
    return d
def bl(p): return alp(p)+V(0,LM,0)          # cero en la rodilla
def bota(p,f=True):
    l=bl(p); y=l[...,1]; c=perfil(l,[-LP-.02,-LP+.03,-LP+.09,-.27,-.18,-.10,-.04,.02],[.0405,.0390,.0400,.0480,.0590,.0650,.0660,.0670],[-.002,-.004,-.006,-.012,-.017,-.016,-.010,-.004]); to=-.050+.055*ss(-.03,.05,l[...,2]); c=np.maximum(np.maximum(c,y-to),-LP-.03-y); a,b=zapato(l,(0,-LP,0),(0,-.06,1),e=1.02,cana=.03); d=u(c,a,.030)
    if f: d=d-.0016*np.exp(-((y+LP-.045)/.040)**2)*np.sin(y*170+l[...,2]*40+ruido(l,14,2)*6)-.0024*ss(.012,.004,np.abs(y-to+.010))
    ta=caja(l,(0,-LP-.082,-.032),(.026,.013,.024),.004); es=np.minimum(caps(l,(0,-LP-.040,-.045),(0,-LP-.044,-.085),.0050),toro(l,(0,-LP-.045,-.092),(1,0,0),.0100,.0030)); return np.minimum(np.minimum(d,np.minimum(b,ta)),es)
def pinta_cas(p,n):
    y=p[...,1]; e=esp(p); l=alb(p); c,g=tela(p,n,AZ,5); g=g+.06; pe=peto(p); c,g=mezcla(c,g,pe<0,CR,.10); c,g=mezcla(c,g,np.abs(pe)<.0032,PLA,.70); x=np.abs(p[...,0]); w=it(y,[.02,.075,.16,.28,.36,.42],[.040,.044,.062,.096,.104,.080]); bo=(np.hypot(x-w+.014,rep(y-.01,.044))<.0078)&(pe<0)&(y>.09)&(y<.39); c,g=mezcla(c,g,bo,PLA,.94)
    c,g=mezcla(c,g,(l[...,1]<-L_+.075)&(e[...,0]>.4),CR,.10); c,g=mezcla(c,g,(np.abs(l[...,1]+L_-.077)<.0045)&(e[...,0]>.4),PLA,.70)
    q=cuello_c(p)<.0012; c,g=mezcla(c,g,q,CR,.10); c,g=mezcla(c,g,q&(y>.500),PLA,.7); fa=faldon(p)<.0012; c,g=mezcla(c,g,fa&((x>.085+.0*y)|(y<-.165)|(x<.014)),CR,.10)
    ch=charretera(p)<.0012; ra=.80+.25*np.sin(np.arctan2(l[...,2],l[...,0])*52); c=np.where(ch[...,None],PLA*np.where(l[...,1]<-.034,ra,1.)[...,None],c); g=np.where(ch,.66,g)
    for k in range(3): c,g=mezcla(c,g,cordon(p,k)<.0012,PLA*(.86+.16*np.sin((p[...,0]*1.2+p[...,1])*620))[...,None] if False else PLA,.62)
    return c,g
def pinta_cin(p,n): c,g=cuero(p,n,(112,70,44),3); h=(np.abs(p[...,0])<.026)&(p[...,2]>0); i=(np.abs(p[...,0])<.015)&(np.abs(p[...,1]-.078)<.012)&(p[...,2]>0); c,g=mezcla(c,g,h&~i,ORO,.92); return c,g+.08
def pinta_cal(p,n): return tela(p,n,BLN,7)[0],np.full(len(p),.12,F)
def pinta_bot(p,n): l=bl(p); c,g=lleno(p,BOT,.46); c=c*(.85+.35*fbm(p,9,3))[...,None]; return mezcla(c,g,(l[...,1]<-LP-.020)&(l[...,2]<-.052),PLA,.92)
RO=Ropa(); RO.pon(casaca,pinta_cas).pon(cinto,pinta_cin).pon(calzon,pinta_cal).pon(bota,pinta_bot)
# ------------------------------------------------ manos con guantelete: cero en la muñeca, los dedos hacia +z y el dorso hacia +y
def guantelete(p): r=np.hypot(p[...,0],p[...,1]); return np.maximum(np.abs(r-it(p[...,2],[-.10,-.03,.01],[.0500,.0390,.0310]))-.0040,np.abs(p[...,2]+.045)-.050)
def mano_i(p,f=True): d=u(agarre(p,(0,-.026,.066),(1,0,0),(0,.92,-.38),.011,.95,-1),caps(p,(0,0,-.05),(0,0,.020),.029,.027),.016); return np.minimum(d,guantelete(p))
def rienda(p): return tubo(p,[(-.020,-.026,.066),(.050,-.030,.068)],.006)
def pinta_man(p,n): return tela(p,n,BLN,5)[0],np.full(len(p),.12,F)
def mano_r(p,f=True): return np.minimum(u(agarre(p,(0,-.020,.075),(0,.90,.42),(0,.42,-.90),.017,.95,1),caps(p,(0,0,-.06),(0,.0,.02),.031,.027),.016),guantelete(p))
from amazona import revolver
def pinta_rev(p,n):
    q=p-V(0,.045,.080); m=mano_r(p)<revolver(p); c,g=lleno(p,C(196,198,206),.93); c,g=mezcla(c,g,ss(.45,.7,fbm(p,60,3))*.35,C(120,124,136),.8); c,g=mezcla(c,g,(q[...,1]<-.012)&(q[...,2]<-.012),C(120,62,36),.42); w,h=pinta_man(p,n); return np.where(m[...,None],w,c),np.where(m,h,g)
# ------------------------------------------------ cabeza: pelo de plata y chascás
def pelo(q,f=True):
    x,y,z=q[...,0],q[...,1],q[...,2]; e=esp(q); d=bulto_pelo(q); d=u(d,elip(q,(0,-.050,-.075),(.072,.075,.050)),.04); t=np.clip((.07-y)/.27,0,1); cx=.064+.030*ss(0,.35,t); cz=.022-.050*t**1.5+.010*np.sin(t*6); an=.030-.014*t-.012*ss(.75,1.,t); gr=(.0150-.004*t)*ss(-.02,.16,t)+.002-.007*ss(.80,1.,t); la=np.sqrt(((e[...,0]-cx)/gr)**2+((z-cz)/an)**2+(np.maximum(np.maximum(y-.06,-.20-y),0)/.018)**2); d=u(d,(la-1)*gr*.8,.018); d=res(d,elip(q,(0,-.036,.085),(.0660,.112,.090)),.010)
    a=np.arctan2(x,z+.012); ho=elip(q,(0,.030,-.012),(.0765,.096,.097)); w,pu=mechon(a+.12); bo=.0090+.0135*np.abs(w)**1.5*pu+.006*np.abs(a)**2-.016*ss(.70,1.02,np.abs(a)); fl=np.maximum(np.maximum(np.maximum(ho-.0175+.0050*np.abs(w)**2,.003-ho),bo-y),np.maximum(np.abs(a)-1.05,.0-z)*.08); d=u(d,fl,.004)
    if f: d=d+.0012*np.abs(np.sin(a*24+1.2*np.sin(y*14)))+.0008*(fbm(np.stack([a*.10,y*.06,0*y],-1),120,4,2)-.5)
    return d
def plata(c_,h,som):
    c=PELO*(.86+.20*h)[...,None]; s=np.clip(som,0,1)[...,None]; return (c*(1-s)+C(140,146,190)*s).astype(F)
def pinta_pel(q,n): a=np.arctan2(q[...,0],q[...,2]+.012); h=fbm(np.stack([a*.10,q[...,1]*.05,0*a],-1),300,3,2); c=plata(None,h,.45*ss(.02,-.18,q[...,1])+.30*ss(.47,.38,h)); return c,np.full(len(q),.16,F)
def melena(p,f=True):
    """cero en la nuca; sale ancha, vuela hacia atrás en una sola masa y solo al final se abre en puntas"""
    x,y,z=p[...,0],p[...,1],p[...,2]; s_=np.clip(-z/.62,0,1); cy=-.012-.10*s_*s_+.030*np.sin(s_*5.5); rx=.074+.040*np.sin(s_*2.6)-.040*ss(.6,1.,s_); ry=.050+.006*np.sin(s_*3)-.022*s_; d=(np.sqrt((x/rx)**2+((y-cy)/ry)**2)-1)*ry*.85; d=y_(d,np.maximum(z-.02,-.60-z),.03); R=np.random.default_rng(5)
    for i in range(13):
        u_=(i/12-.5)*2; w=((i*5)%13)/12*2-1; L=.66+.30*R.random()*(1-.35*u_*u_); pts=[]
        for j in range(7): t=j/6; k=max(0.,(t-.55)/.45); pts.append((u_*(.066+.040*math.sin(t*2.6)+.045*k*k),-.012-.10*(L*t/.62)**2*.9+.030*math.sin(L*t/.62*5.5)+w*(.026+.050*k*k),-.01-L*t,.0230*(1-k)**.8*(1-.15*t)+.0012))
        d=u(d,cadena(p,pts,.008),.012)
    return d+(.0011*np.sin((x*1.3+y*.7)*190+3*np.sin(z*8)) if f else 0)
def pinta_mel_(p,n): h=fbm(np.stack([p[...,0],p[...,1],p[...,2]*.05],-1),95,3,2); c=plata(None,h,.40*ss(-.45,-.95,p[...,2])+.30*ss(.47,.38,h)+.35*ss(-.1,-.9,n[...,1])); return c,np.full(len(p),.14,F)
def _cha(q): return gira(gira(q,'x',-.10,(0,.10,0)),'z',.07,(0,.10,0))
def _cop(t): """copa: de redonda abajo a cuadrada arriba, con una esquina delante"""; y=t[...,1]; x,z=t[...,0],t[...,2]+.012; r=np.hypot(x,z/1.05); k=ss(.150,.262,y); sq=(np.abs(x)+np.abs(z))*.7071; ro=it(y,[.075,.110,.165,.215,.262,.275],[.1010,.1000,.0880,.0900,.1060,.1080]); return (r*(1-k)+sq*k*1.0)-ro*(1-k*.05)
def chascas(q,f=True):
    t=_cha(q); y=t[...,1]; c=_cop(t); d=np.maximum(np.abs(c)-.0065,np.maximum(.075-y,y-.275)); d=np.minimum(d,np.maximum(c-.004,np.abs(y-.274)-.0065)); d=np.minimum(d,np.maximum(np.abs(c-.005)-.0060,np.abs(y-.094)-.017)); d=np.minimum(d,np.maximum(np.abs(c-.004)-.0055,np.abs(y-.166)-.0070)); a=np.arctan2(t[...,0],t[...,2]+.012)
    if f: k=ss(.170,.200,y); d=d+.0016*np.abs(np.sin(a*22))*k*(y<.262)
    z=t[...,2]; vi=np.maximum(ext(np.sqrt((t[...,0]/1.10)**2+(z-.050)**2)-.088,y-.082+.60*np.maximum(z-.095,0),.0048,.003),.080-z); d=np.minimum(d,vi)
    k=np.stack([t[...,0],y-.152,z-.098],-1); an=np.arctan2(k[...,0],k[...,1]); rr=np.hypot(k[...,0],k[...,1]); ra=np.maximum(np.maximum(rr-.050-.010*np.abs(np.cos(an*7)),np.abs(k[...,2]+4.2*k[...,0]**2-.10*k[...,1])-.0050),-.030-k[...,1]); d=np.minimum(d,ra)
    for i in range(2): s=np.linspace(-1.45,1.45,11); d=np.minimum(d,tubo(t,[(math.sin(b)*(.112+.004*i),.205-.016*i-.052*math.cos(b)**2,math.cos(b)*.118-.012) for b in s],.0036))
    b=cadena(t,[(.112,.205,-.005,.006),(.128,.160,-.004,.006),(.126,.100,-.006,.006),(.122,.060,-.006,.0095),(.120,.030,-.006,.0070)],.004); d=np.minimum(d,b)          # cordón con borla
    pl=cadena(t,[(-.098,.255,.010,.008),(-.108,.300,.006,.019),(-.112,.350,-.010,.023),(-.106,.395,-.036,.017),(-.098,.415,-.062,.004)],.015); return np.minimum(d,pl-(.008*fbm(t,50,3) if f else 0))
def pinta_cha(q,n):
    t=_cha(q); y=t[...,1]; z=t[...,2]; c,g=tela(q,n,CR,3); g=g+.08; c,g=mezcla(c,g,y<.160,BOT*1.2,.40); c,g=mezcla(c,g,(np.abs(y-.094)<.018)|(np.abs(y-.166)<.0085),PLA,.88); c,g=mezcla(c,g,(np.abs(y-.274)<.0075)&(_cop(t)>-.010),PLA,.70); vi=(z>.081)&(y<.096)&(np.sqrt((t[...,0]/1.10)**2+(z-.050)**2)>.030)&(y<.092-.0*z); c,g=mezcla(c,g,vi,BOT,.47); c,g=mezcla(c,g,vi&(np.sqrt((t[...,0]/1.10)**2+(z-.050)**2)>.080),PLA,.90)
    k=np.stack([t[...,0],y-.152,z-.098],-1); an=np.arctan2(k[...,0],k[...,1]); rr=np.hypot(k[...,0],k[...,1]); s=(rr<.063)&(k[...,2]+4.2*k[...,0]**2>-.008)&(k[...,1]>-.031)&(z>.05); c,g=mezcla(c,g,s,ORO*(.80+.25*np.abs(np.cos(an*14)))[...,None] if False else ORO,.88); c,g=mezcla(c,g,s&(np.abs(rr-.020)<.0050)&(k[...,1]>-.012),PLA,.95)
    co=np.full(len(q),9.,F)
    for i in range(2): b=np.linspace(-1.45,1.45,11); co=np.minimum(co,tubo(t,[(math.sin(v_)*(.112+.004*i),.205-.016*i-.052*math.cos(v_)**2,math.cos(v_)*.118-.012) for v_ in b],.0036))
    co=np.minimum(co,cadena(t,[(.112,.205,-.005,.006),(.128,.160,-.004,.006),(.126,.100,-.006,.006),(.122,.060,-.006,.0095),(.120,.030,-.006,.0070)],.004)); c,g=mezcla(c,g,co<.0014,PLA,.60); pl=cadena(t,[(-.098,.255,.010,.008),(-.108,.300,.006,.019),(-.112,.350,-.010,.023),(-.106,.395,-.036,.017),(-.098,.415,-.062,.004)],.015)<.016; return mezcla(c,g,pl&(y>.262),C(240,236,232),.08)
# ------------------------------------------------ para la figura de lejos: la misma postura que da scripts/Coronela.gd parada y apuntando
POSE={"cabeza":[1.0653,0.056,-0.3728,-0.0079,-0.0789,1.1258,-0.0565,2.5054,0.3687,0.0793,1.0652,-0.0286],"mano":[0.9439,0.0156,-0.33,-0.3309,0.0,0.9989,0.0471,2.2988,0.3304,-0.0445,0.9428,0.3688],"mano_i":[0.9604,0.1757,-0.2162,0.0907,-0.2594,0.8468,-0.4643,1.9912,0.1015,0.502,0.8589,0.3806],"melena":[1.0991,0.2477,-0.0869,0.0201,-0.0724,0.6457,0.9245,2.5487,0.2524,-0.8936,0.6439,-0.1004],"q_c":[-0.0499,0.0538,-0.0027,0.9973],"q_ed":[0.0,0.2387,-0.1957,0.9512],"q_ei":[0.0,-0.0956,0.0293,0.995],"q_hd":[0.0,0.5423,0.0308,0.8396],"q_hi":[0.0,-0.596,-0.3518,0.7218],"q_ld":[-0.3655,-0.225,-0.1485,0.8909],"q_li":[-0.3573,0.2547,0.1621,0.8839],"q_rd":[0.5114,0.0,0.0,0.8593],"q_ri":[0.5126,0.0,0.0,0.8587],"torso":[0.99,-0.0141,-0.1402,0.0,0.0,0.995,-0.0998,1.8859,0.1409,0.0988,0.9851,-0.0924]}
def _rot(q,w,v_):
    """gira v_ una parte w (0..1) del cuaternión q"""
    x,y,z,c=q; l=math.sqrt(x*x+y*y+z*z)
    if l<1e-5: return v_
    e=np.array([x,y,z])/l; a=2*math.atan2(l,abs(c))*(1 if c>=0 else -1)*w; ca,sa=np.cos(a)[:,None],np.sin(a)[:,None]; return v_*ca+np.cross(np.broadcast_to(e,v_.shape),v_)*sa+e*(v_@e)[:,None]*(1-ca)
def _dobla(P,N):
    """lo mismo que hace el sombreador con el cuerpo (modo 1)"""
    P=P.copy();N=N.copy(); y0=P[:,1].copy(); X0=np.abs(P[:,0])
    for l,n in((1,'i'),(-1,'d')):
        m=P[:,0]*l>=0; p,k=P[m],N[m]; x,y=X0[m],y0[m]; al=np.maximum(ss(.270,.345,y),ss(.180,.215,x)*(y>.20)); h=np.array([l*.168,.378,-.014]); c=np.array([l*.436,.378,-.014])
        w=ss(.384,.488,x); p=c+_rot(POSE['q_e'+n],w,p-c); k=_rot(POSE['q_e'+n],w,k); w=ss(.098,.243,x)*al; p=h+_rot(POSE['q_h'+n],w,p-h); k=_rot(POSE['q_h'+n],w,k)
        b=y<-.02
        if b.any():
            ph=np.array([l*.088,-.125,0.]); t=l*W.ABRE; A=np.array([[math.cos(t),-math.sin(t),0],[math.sin(t),math.cos(t),0],[0,0,1]]); q=(p[b]-ph)@A; kk=k[b]@A; ba=-q[:,1]; ro=np.array([0,-LM,0]); w=ss(.385,.505,ba); q=ro+_rot(POSE['q_r'+n],w,q-ro); kk=_rot(POSE['q_r'+n],w,kk); w=ss(-.05,.13,ba)*np.maximum(ss(0,.016,x[b]),ss(.13,.17,ba)); p[b]=ph+_rot(POSE['q_l'+n],w,q@A.T); k[b]=_rot(POSE['q_l'+n],w,kk@A.T)
        P[m],N[m]=p,k
    w=1-ss(-.085,.140,y0); return _rot(POSE['q_c'],w,P),_rot(POSE['q_c'],w,N)
def lejos(parte):
    """de la pieza a los metros del juego, montada"""
    M=np.array(POSE[parte]).reshape(3,4); K=.92*1.25
    def f(P):
        P=P/3.; Z=np.zeros_like(P)
        def nor(N): n=_dobla(P,N)[1] if parte=='torso' else N; n=n@M[:,:3].T; return n/np.maximum(lon(n),1e-9)[:,None]
        return ((_dobla(P,Z)[0] if parte=='torso' else P)@M[:,:3].T+M[:,3])*K,nor
    return f
if __name__=='__main__':
    E=3.; v=Vehiculo('coronela',E,1536); f0=lambda f:(lambda p:f(p,False))
    v.pon('torso',lambda p:np.maximum(RO.campo(False)(p),np.abs(p[...,0])-.672),(-.69,-1.13,-.17),(.69,.53,.21),.0066,18000,RO.pinta,lambda p:np.maximum(RO.campo()(p),np.abs(p[...,0])-.672),1.2,ao=.018)
    K=Ropa(); K.pon(rostro,pinta_rostro).pon(pelo,pinta_pel).pon(chascas,pinta_cha)
    v.pon('cabeza',f0(rostro),(-.10,-.135,-.12),(.10,.14,.13),.0038,4500,pinta_rostro,rostro,1.5,ao=.022); v.pon('cabeza',f0(pelo),(-.14,-.23,-.16),(.14,.16,.12),.0050,4200,pinta_pel,pelo,1.4,ao=.009); v.pon('cabeza',f0(chascas),(-.17,.01,-.16),(.17,.44,.16),.0050,6000,pinta_cha,chascas,1.8,ao=.02)
    v.pon('melena',f0(melena),(-.24,-.32,-1.0),(.24,.22,.06),.0080,3800,pinta_mel_,melena,.2,ao=.05)
    v.pon('mano',lambda p:np.minimum(mano_r(p,False),revolver(p,False)),(-.07,-.10,-.10),(.07,.13,.42),.0046,2800,pinta_rev,lambda p:np.minimum(mano_r(p),revolver(p)),1.5,ao=.02); v.pon('mano_i',f0(mano_i),(-.07,-.09,-.10),(.07,.07,.13),.0046,1700,pinta_man,mano_i,1.4,ao=.02)
    v.guarda(lejos=2600,poses={k:lejos(k) for k in('torso','cabeza','melena','mano','mano_i')})
