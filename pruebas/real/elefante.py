#!/usr/bin/env python3
"""Dos elefantes de guerra (diseños propios): «La Torre de Marfil», con su torre de piedra, y «El Acorazado», forrado de plancha con un castillo de madera.
El animal es de una pieza y lo doblan 25 huesos (scripts/Circo.gd)"""
import sys
from orugas import *
from choque import bola_malla
# articulaciones en reposo, lado +x (metros sin agrandar): las mismas que en Circo.gd
FS,FK,FF=V(.42,1.85,.85),V(.43,.86,.86),V(.43,.30,.84)
HH,HK,HF=V(.42,1.75,-.95),V(.44,1.02,-.84),V(.44,.30,-.95)
TROMPA=[(0,2.28,2.00,.235),(0,2.04,2.12,.205),(0,1.80,2.19,.180),(0,1.56,2.22,.158),(0,1.32,2.23,.138),(0,1.08,2.23,.120),(0,.84,2.23,.104),(0,.62,2.25,.090),(0,.44,2.30,.078)]
OREJA=V(.40,2.50,1.40); UO=V(.70,0.,-.714)/np.float32(math.hypot(.70,.714))
def s_trompa(p):
    """cuánto se ha bajado por la trompa: 0 raíz … 8 punta"""
    Y=[q[1] for q in TROMPA][::-1]; return np.interp(p[...,1],Y,list(range(8,-1,-1))).astype(F)
def trompa(p,f=True):
    d=cadena(p,TROMPA,.02)
    if f: s=s_trompa(p); k=(p[...,2]>1.95)&(p[...,1]<2.2); d=np.where(k,d+.0075*np.abs(np.sin(s*math.pi*2.6))*ss(0,1.2,s)*ss(1.9,2.2,p[...,2]+.1),d)
    q=p-V(0,.40,2.36); d=res(d,np.minimum(bola(esp(p),(.024,.375,2.335),.020),9.),.01); return u(d,elip(p,(0,.385,2.375),(.030,.030,.045)),.03)
def oreja(p,f=True):
    e=esp(p); q=e-OREJA; a=q@UO; b=q[...,1]; n=q@np.cross(UO,V(0,1,0)); n=n+.05*np.sin(a*4.2+b*2.0)-.10*a*a
    d=poli(a,b,[(-.10,-.26),(-.06,.22),(.14,.40),(.42,.43),(.68,.27),(.76,-.02),(.66,-.36),(.48,-.62),(.32,-.72),(.20,-.56),(.06,-.40)],.05); gr=.050-.034*ss(.05,.5,a); d=ext(d,n,gr,.012)
    if f: r=np.arctan2(b-.05,a+.05); d=d+.006*np.sin(r*13+fbm(p,5,2)*5)*ss(.12,.4,a)
    return d*.85
def patas(p,f=True):
    e=esp(p); d=cadena(e,[(.40,1.95,.82,.34),(.43,1.45,.83,.275),(.43,1.10,.84,.215),(.43,.86,.86,.200),(.43,.62,.85,.178),(.43,.32,.84,.192)],.05); g=cadena(e,[(.38,1.85,-.92,.42),(.43,1.40,-.86,.31),(.44,1.02,-.82,.225),(.44,.72,-.90,.178),(.44,.32,-.95,.186)],.05); d=np.minimum(d,g)
    for zz,x0 in((.86,.43),(-.93,.44)): q=e-V(x0,0,zz); r=np.hypot(q[...,0],q[...,2]*.94); d=u(d,-u(-(r-it(p[...,1],[-.1,.0,.10,.34],[.235,.235,.222,.190])),-np.maximum(-p[...,1],p[...,1]-.32),.03),.03)
    if f:
        y=p[...,1]; d=d+.007*np.sin(y*62+fbm(p,6,4)*7)*(ss(.60,.72,y)*ss(1.10,.98,y))
        for zz,x0 in((.86,.43),(-.93,.44)):          # uñas
            q=e-V(x0,0,zz); a=np.arctan2(q[...,0],q[...,2]); w=ang(a,9); r=np.hypot(q[...,0],q[...,2]*.94); d=np.where((np.abs(a)<1.6)&(y<.16),bulto(d,np.hypot(w*r,(y-.070)*.9),.052,.014),d)
    return d
def cabeza(p):
    e=esp(p); d=elip(p,(0,2.52,1.66),(.37,.43,.42)); d=u(d,elip(e,(.145,2.80,1.62),(.21,.20,.26)),.10); d=u(d,elip(p,(0,2.36,1.92),(.27,.30,.20)),.10); d=u(d,elip(e,(.25,2.22,1.62),(.15,.26,.24)),.10); d=u(d,cadena(p,[(0,2.10,1.78,.15),(0,1.93,1.98,.095),(0,1.96,2.10,.05)],.03),.08); d=u(d,elip(e,(.265,2.500,1.905),(.075,.060,.075)),.05)
    d=res(d,elip(e,(.345,2.60,1.70),(.06,.14,.12)),.08); return u(d,cadena(e,[(.17,2.14,1.94,.105),(.215,2.02,2.08,.088)],.02),.06)
def cuerpo(p,f=True):
    e=esp(p); x=e[...,0]; y=p[...,1]; z=p[...,2]; d=elip(p,(0,1.98,-.10),(.74,.76,1.20)); d=u(d,elip(p,(0,2.08,.62),(.62,.66,.62)),.14); d=u(d,elip(p,(0,2.02,-.92),(.64,.70,.62)),.16); d=u(d,caps(p,(0,2.55,-.85),(0,2.66,.25),.13),.16); d=u(d,cadena(p,[(0,2.25,.85,.50),(0,2.46,1.45,.40)],.08),.14)
    d=u(d,patas(p,f),.12); d=u(d,cabeza(p),.08); d=u(d,trompa(p,f),.05); d=u(d,oreja(p,f),.035); d=res(d,bola(e,(.292,2.502,1.953),.030),.008); d=np.minimum(d,bola(e,(.286,2.500,1.946),.036))
    d=u(d,cadena(p,[(0,2.40,-1.46,.075),(0,2.10,-1.62,.050),(0,1.55,-1.66,.034),(0,1.22,-1.64,.030)],.03),.05); d=u(d,cadena(p,[(0,1.24,-1.64,.032),(0,1.02,-1.62,.050),(0,.86,-1.60,.018)],.02),.02)
    if f:
        w=fbm(p*V(1,1.5,1),9,3); w2=fbm(p*V(1.6,1,1.6),5,9,3); d=d+.007*np.abs(np.sin((y*.8+z*.6+x*.4+.5*w)*22))**8*ss(.9,1.4,y)*ss(2.7,2.3,y)+.006*ss(.05,.0,np.abs(w-.5))*ss(.35,.6,w2); d=d+.016*np.exp(-((np.hypot(e[...,0]-.292,0)*0+np.hypot(y-2.500,z-1.945)-.066)/.012)**2)*(x>.2)
    return d
def colmillo(p,largo=1.):
    e=esp(p); P=curva([(.205,2.06,2.03),(.262,1.86,2.32),(.315,1.74,2.64),(.335,1.76,2.94),(.315,1.88,3.16)],5); R=np.linspace(.070,.012,len(P)); return cadena(e,[(*q,r) for q,r in zip(P,R)],.006)
def ojo_(e): return bola(e,(.286,2.500,1.946),.036)
def p_piel(p,n):
    e=esp(p); x,y,z=e[...,0],p[...,1],p[...,2]; c,g=lleno(p,C(128,120,116),.13); a=fbm(p,2.2,3); b=fbm(p,11,5); c=c*(.74+.26*a+.10*b)[...,None]; w=fbm(p*V(1,1.5,1),9,3); c=c*(1-.20*ss(.05,.0,np.abs(w-.5)))[...,None]; c=c*(1-.14*np.abs(np.sin((y*.8+z*.6+x*.4+.5*w)*22))**8*ss(.9,1.4,y))[...,None]
    c,g=mezcla(c,g,ss(.7,.0,y)*.55,C(164,132,98),.06); c,g=mezcla(c,g,ss(2.5,2.85,y+.1*a)*.25*(z<1.2),C(168,140,108),.06)
    r=ss(.52,.66,ruido(p,26,8))*((oreja(p,False)<.03)*ss(.15,.6,(e-OREJA)@UO)+(z>1.95)*ss(2.5,1.7,y)); c,g=mezcla(c,g,r*.32,C(188,140,128)); s=s_trompa(p); c=c*(1-.28*np.abs(np.sin(s*math.pi*2.6))*(z>1.95)*(y<2.2))[...,None]
    for zz,x0 in((.86,.43),(-.93,.44)): q=e-V(x0,0,zz); an=np.arctan2(q[...,0],q[...,2]); r_=np.hypot(q[...,0],q[...,2]*.94); c,g=mezcla(c,g,(np.abs(an)<1.6)&(np.hypot(ang(an,9)*r_,(y-.070)*.9)<.045)&(y<.16),C(204,186,160),.32)
    o=ojo_(e)<.004; c,g=mezcla(c,g,o,C(92,52,24),.49); c,g=mezcla(c,g,o&(np.hypot(y-2.500,z-1.962)<.017),C(8,6,6),.49); c,g=mezcla(c,g,o&(np.hypot(y-2.512,z-1.970)<.006),C(255,255,255),.49); c,g=mezcla(c,g,~o&(np.abs(np.hypot(y-2.5,z-1.95)-.050)<.014)&(x>.2),C(52,44,42),.2); return mezcla(c,g,(z<-1.5)&(y<1.20),C(38,32,30),.1)
def p_marfil(p,n): c,g=lleno(p,C(236,224,196),.42); t=ss(2.0,2.4,p[...,2]); c=c*(.80+.24*fbm(p*V(6,6,1),4,2))[...,None]; return mezcla(c,g,(1-t)*.55,C(150,112,70),.3)
# ------------------------------------------------ huesos: 0 tronco · 1 cabeza · 2-9 trompa · 10-13 delante arriba/abajo (i,d) · 14-15 pie · 16-19 detrás · 20-21 pie · 22-23 orejas · 24 rabo
def hue(P):
    P=P.astype(F); e=esp(P); x,y,z=e[:,0],P[:,1],P[:,2]; N=len(P); W=np.zeros((N,25),F); l=(P[:,0]<0).astype(int); i=np.arange(N)
    he=ss(1.02,1.58,z+.22*(y-2.3))*ss(1.45,1.75,y+.6*(z>1.7)); tr=ss(1.94,2.08,z+.45*np.clip(2.25-y,0,.4))*ss(2.40,2.16,y)*(z>1.8); co=colmillo(P)<.03; tr=np.where(co,0.,tr); he=np.where(co|(tr>0),1.,he)
    lat=ss(.02,.22,x); lat=np.where(y<1.15,1.,lat); wf=ss(1.80,1.22,y)*lat*ss(.30,.52,z)*ss(1.50,1.25,z)*(1-he); wh=ss(1.86,1.22,y)*lat*ss(-.28,-.52,z)*(1-he); rab=(z<-1.40)&(x<.13)&(cuerpo_sin_rabo(P)>.012); ra=np.where(rab,ss(2.42,2.05,y),0.); wh=wh*(1-ra)
    s=s_trompa(P); k=np.clip(s,0,7.999); a=np.floor(k-.5).clip(0,7).astype(int); b=np.minimum(a+1,7); t=ss(0,1,np.clip(k-.5-a,0,1)); W[i,2+a]+=he*tr*(1-t); W[i,2+b]+=he*tr*t
    ou=(e-OREJA)@UO; eo=np.where((oreja(P,False)<cuerpo_sin_oreja(P)-.0),ss(.0,.30,ou),0.); W[:,1]=he*(1-tr)*(1-eo); W[i,22+l]+=eo*he; W[i,22+l]+=eo*(1-he)
    W[:,0]=(1-he)*(1-wf-wh-ra)*(1-eo); W[:,24]=ra*(1-he)
    k=ss(.98,.74,y); f_=ss(.38,.24,y); W[i,10+l]=wf*(1-k); W[i,12+l]=wf*k*(1-f_); W[i,14+l]=wf*f_
    k=ss(1.16,.88,y); f_=ss(.38,.24,y); W[i,16+l]=wh*(1-k); W[i,18+l]=wh*k*(1-f_); W[i,20+l]=wh*f_
    o=np.argsort(-W,1)[:,:4]; w=np.take_along_axis(W,o,1); return o,w/np.maximum(w.sum(1),1e-6)[:,None]
def cuerpo_sin_oreja(p): return u(u(cabeza(p),elip(p,(0,2.08,.62),(.62,.66,.62)),.14),cadena(p,[(0,2.25,.85,.50),(0,2.46,1.45,.40)],.08),.14)
def cuerpo_sin_rabo(p): return u(elip(p,(0,2.02,-.92),(.64,.70,.62)),elip(p,(0,1.98,-.10),(.74,.76,1.20)),.16)
def tronco_(p): 
    """solo el tonel, para que la tela y las planchas no sigan a las patas"""
    d=elip(p,(0,1.98,-.10),(.74,.76,1.20)); d=u(d,elip(p,(0,2.08,.62),(.62,.66,.62)),.14); d=u(d,elip(p,(0,2.02,-.92),(.64,.70,.62)),.16); d=u(d,caps(p,(0,2.55,-.85),(0,2.66,.25),.13),.16); d=u(d,cadena(p,[(0,2.25,.85,.50),(0,2.46,1.45,.40)],.08),.14); e=esp(p); return u(d,np.minimum(cadena(e,[(.40,1.95,.82,.34),(.43,1.45,.83,.275)],.05),cadena(e,[(.38,1.85,-.92,.42),(.43,1.40,-.86,.31)],.05)),.12)
# ------------------------------------------------ la tropa
BRO=C(196,146,62)
class Corta:
    """para que lo que tapa la muralla ni se modele"""
    def __init__(s,v,y): s.v=v; s.y=y
    def pon(s,parte,f,lo,hi,h,caras,pinta,fino=None,*a,**k):
        w=lambda g:(lambda p:np.maximum(g(p),s.y-p[...,1])); s.v.pon(parte,w(f),(lo[0],max(lo[1],s.y-.03),lo[2]),hi,h,caras,pinta,w(fino or f),*a,**k)
def casco_bronce(q,f=True):
    x,y,z=q[...,0],q[...,1],q[...,2]; r=np.hypot(x,(z+.004)*.86); d=np.maximum(r-it(y,[.03,.055,.10,.15,.20,.235],[.108,.096,.088,.066,.030,.004]),.040-y)*.8; d=u(d,np.maximum(np.abs(r-.104)-.006,np.abs(y-.045)-.008),.006); e=esp(q); ca=np.maximum(np.abs(np.hypot(e[...,0],(z+.0)*.86)-.093)-.005,np.maximum(poli(z,y,[(-.030,.050),(.052,.050),(.045,-.045),(.020,-.075),(-.010,-.030)],.008),0*x)); return u(d,ca,.004)
def penacho(q,f=True): x,y,z=q[...,0],q[...,1],q[...,2]; a=np.arctan2(z,y-.05); r=np.hypot(z*.95,y-.05); d=np.maximum(np.abs(r-.185)-.045,np.abs(x)-.016-.010*ss(.18,.23,r)); d=np.maximum(d,.030-(y-.05)*1.-.35*np.maximum(-z,0)); return d-(.007*np.sin(a*70) if f else 0)
def soldado(v,parte,pose,tun,pe=None,esc=None,cara=None,corte=.62,E_casco=None):
    """cero en sus pies, apuntando a +z. pose: 'arco' o 'lanza'"""
    w=Corta(v,corte); ru=-1.25 if pose=='arco' else -.55; s_,c_=math.sin(ru),math.cos(ru); R=lambda q:np.array([c_*q[0]+s_*q[2],q[1],-s_*q[0]+c_*q[2]])
    if pose=='arco':
        mu=[(.66,1.44,.17),(-.02,1.475,.185)]; J,cab,_=de_pie(0,0,0,mu,ru,barra=[((.735,1.44,.19),(0,-1,0),(0,0,-1),-1),((.055,1.475,.21),(0,1,0),(0,0,1),1)],codo=(.7,-.25,-.4))
    else: mu=[(.36,1.16,.34),(-.30,1.62,-.10)]; J,cab,_=de_pie(0,0,0,mu,ru,barra=[((.36,1.16,.41),(1,0,0),(0,1,.2),1),((-.36,1.67,-.06),(-.45,-.05,.89),(-.85,.35,-.4),-1)],codo=(.9,-.6,-.3))
    J['rb']=.016; ca=cara or Cara(.55,(172,120,86),(34,26,22),barba=1.,cejas=1.3); ma=[(casco_bronce,lambda q,n:(lambda c,g:mezcla(c,g,ss(.5,.7,fbm(q,30,3))*.4,C(110,84,50),.6))(*lleno(q,E_casco if E_casco is not None else BRO,.84)))]
    if pe is not None: ma.append((penacho,lambda q,n:tela(q,n,pe,3)))
    def cor(q,n,c,g):
        y=q[...,1]; x=q[...,0]; k=y>-.20; es=np.minimum(np.abs(np.hypot(rep(x+.022*(np.floor(y/.034)%2),.044),rep(y,.034)-.017)-.020),9.); c,g=mezcla(c,g,k,(E_casco if E_casco is not None else BRO)*.80,.70); return mezcla(c,g,k&(es<.004),C(62,44,26),.5)
    civil(w,parte,parte,J,cab,ca,tun,tun*.8,zap=(70,48,30),mira=(0,0,1),mas=ma,manga=.62,cuello=None,caras=2300,caras_c=1100,peso=.85,gordo=.1,ancho=1.06,h=.0125,centro=False,dibujo=cor,cab_h=.0062,hi=(.13,.30,.23),pernera=.9)
    MA=(.42,.26,.14)
    if pose=='arco':
        c=R((.735,1.44,.19)); d=np.array([0,0,1.]); P=curva([c+[0,.62,-.02],c+[0,.55,-.06*-1-.02],c+[0,.30,.055],c+[0,0,.0],c+[0,-.30,.055],c+[0,-.55,.04],c+[0,-.62,-.02]],4); v.tubo(parte,P,[.007+.010*math.sin(math.pi*i/(len(P)-1)) for i in range(len(P))],MA,.35,5); m=R((.055,1.475,.21)); v.tubo(parte,[c+[0,.62,-.02],m,c+[0,-.62,-.02]],.0035,(.9,.86,.74),.2,3); v.tubo(parte,[m,c+(c-m)/np.linalg.norm(c-m)*.16],.0055,(.78,.62,.40),.2,4); pu=c+(c-m)/np.linalg.norm(c-m)*.16; v.tubo(parte,[pu,pu+(c-m)/np.linalg.norm(c-m)*.07],[.016,.001],(.55,.56,.58),.75,4)
    else:
        m=R((-.36,1.67,-.06)); d=np.array([.10,-.03,1.]); d/=np.linalg.norm(d); v.tubo(parte,[m-d*1.15,m+d*1.45],.0145,MA,.3,6); v.tubo(parte,[m+d*1.45,m+d*1.53,m+d*1.80],[.018,.040,.002],(.66,.67,.70),.85,4)
        if esc is not None:
            o=R((.36,1.20,.47)); no=R((.15,0,1.)); no/=np.linalg.norm(no); v.pon(parte,lambda p:np.minimum(np.maximum(bola(p,tuple(o-no*.62),.75),-bola(p,tuple(o-no*.62),.732))*1. if False else np.maximum(np.maximum(bola(p,tuple(o-no*.62),.75),.730-lon(p-V(*(o-no*.62)))),lon(p-V(*o)-((p-V(*o))@V(*no))[...,None]*V(*no))-.36),elip(p,tuple(o+no*.13),(.085,.085,.06))),tuple(o-.46),tuple(o+.46),.016,260,esc(o,no),None,.7)
def escudo(col,col2):
    def h(o,no):
        o,no=V(*o),V(*no); a=np.cross(V(0,1,0),no); a/=np.linalg.norm(a)
        def q(p,n): w=p-o; x=w@a; y=w[...,1]; r=np.hypot(x,y); t=np.arctan2(x,y); c,g=lleno(p,col,.35); c,g=mezcla(c,g,(np.abs(ang(t,8))*r<.030*(1.3-r/.36))&(r<.30),col2,.6); c,g=mezcla(c,g,(r>.315)|(r<.09),BRO,.8); return mezcla(c,g,ss(.5,.7,fbm(p,9,3))*.3,C(80,60,40),.2)
        return q
    return h
def cornaca(v,cab_p,tun,tur,pica=True):
    """el que lo lleva, a horcajadas en el cuello"""
    MU=[(.22,3.02,1.62),(-.24,3.06,1.62)]; J,cab=sentado(0,2.98,1.16,MU,[(.50,2.44,1.38),(-.50,2.44,1.38)],muslo=.44,pierna=.42,abre=.16,man=[((-.2,-.3,1),(0,-1,0),.9,.06),((.2,-.3,1),(0,-1,0),.9,.06)],echado=-.10)
    if pica: J['bar']=[None,((-.27,3.05,1.70),(.1,.75,.65),(-1,0,0),1)]
    def turb(q,f=True): d=u(elip(q,(0,.075,-.010),(.105,.070,.122)),elip(q,(0,.115,-.02),(.075,.050,.085)),.03); return d-(.006*np.sin((q[...,1]+.35*q[...,0]+.2*q[...,2])*150) if f else 0)
    civil(v,'cornaca',cab_p,J,cab,Cara(.6,(142,94,64),(30,26,24),barba=.7,bigote=1.,cejas=1.2),tun,C(222,214,194),zap=(126,84,58),mas=[(turb,lambda q,n:tela(q,n,tur,3))],manga=1.0,cuello=None,caras=2600,caras_c=1500,peso=.8,gordo=.2,h=.0115,cab_h=.0055,hi=(.13,.22,.17),bota=.0,centro=False)
    if pica: v.tubo('cornaca',[(-.27-.05,3.05-.40,1.70-.34),(-.27+.05,3.05+.45,1.70+.38)],.012,(.5,.34,.2),.3,6); v.tubo('cornaca',curva([(-.22,3.50,2.08),(-.20,3.60,2.13),(-.20,3.58,2.22),(-.21,3.48,2.22)],3),.010,(.7,.7,.7),.85,5)
    return cab
# ================================================ 1: la torre de piedra
GRA=C(126,24,44); ORO=C(222,170,70); PIE=C(150,142,134); YT=2.86; TX,TZ,ZT=.80,.74,-.16
def tela_(p,f=True):
    """gualdrapa: encima del lomo y colgando por los lados"""
    b=tronco_(p); x,y,z=np.abs(p[...,0]),p[...,1],p[...,2]; bo=1.38+.06*np.abs(np.sin((z+.16)*math.pi/.23)); d=np.maximum(np.maximum(np.abs(b-.030)-.016,np.abs(z-ZT)-.90),bo-y); return d-(.012*np.sin(z*24+fbm(p,2,3)*4)*ss(2.3,1.6,y) if f else 0)
def p_tela(p,n):
    x,y,z=np.abs(p[...,0]),p[...,1],p[...,2]-ZT; c,g=tela(p,n,GRA,4); bo=1.38+.06*np.abs(np.sin(z*math.pi/.23)); b=np.minimum(y-bo,.90-np.abs(z)); c,g=mezcla(c,g,(b<.115)&(b>.015),ORO,.55); c,g=mezcla(c,g,(b<.090)&(b>.040)&(np.abs(ang((y+z)*28,1))<1.4),GRA*.7,.1); c,g=mezcla(c,g,(b<.135)&(b>.125),ORO,.6)
    # sol con rayos y una luna debajo: emblema propio
    a,h=np.hypot(z,y-1.98),np.arctan2(z,y-1.98); s=(a<.130)|((a<.255)&(a>.150)&(np.abs(ang(h,12))*a<.024*(1.25-a/.255)+.004)); c,g=mezcla(c,g,s&(x>.3),ORO,.62); c,g=mezcla(c,g,(x>.3)&(a<.10)&(((np.abs(np.abs(z)-.040)<.013)&(np.abs(y-2.00)<.016))|((np.abs(np.hypot(z,y-1.985)-.055)<.007)&(y<1.965))),GRA*.6,.1); c,g=mezcla(c,g,(x>.3)&(b>.16)&(np.hypot(rep(z+.09,.18),rep(y,.18)-.0)<.016)&(a>.30),ORO,.55); return c,g
def torre(p,f=True):
    x,y,z=np.abs(p[...,0]),p[...,1],p[...,2]-ZT; t=.05*ss(YT+.2,YT-.1,y)+.045*ss(YT+.92,YT+1.0,y); d=np.maximum(caja2(p[...,0],z,TX+t,TZ+t,.05),np.maximum(YT-.16-y,y-(YT+1.36))); d=res(d,np.maximum(caja2(p[...,0],z,TX-.15,TZ-.15,.03),YT+.10-y),.01)
    al=np.where(np.abs(n_cara(p))<.5,rep(x-.0,.46),rep(z,.43)); d=res(d,np.maximum(np.abs(al)-.105,YT+1.12-y),.01)          # almenas
    d=res(d,np.minimum(np.maximum(np.maximum(np.abs(x-.33)-.028,np.abs(y-YT-.62)-.16),TZ-.30-np.abs(z)),np.maximum(np.maximum(np.abs(z)-.028,np.abs(y-YT-.62)-.16),TX-.30-x)),.008)          # saeteras
    if f: h=.172; fi=np.floor(y/h); a=np.where(np.abs(n_cara(p))<.5,p[...,0],z)+.15*(fi%2); ju=np.minimum(np.abs(rep(y-h/2,h)),np.abs(rep(a,.31))); d=surco(d,ju,.011,.010)-.012*(fbm(p,9,3)-.5)
    return d
def n_cara(p): return np.where(np.abs(p[...,0])/TX>np.abs(p[...,2]-ZT)/TZ,1.,0.)
def p_torre(p,n):
    y=p[...,1]; z=p[...,2]-ZT; h=.172; fi=np.floor(y/h); a=np.where(n_cara(p)<.5,p[...,0],z)+.15*(fi%2); k=np.floor((a+.155)/.31); t=ruido(np.stack([k*3.7,fi*2.9,n_cara(p)*9],-1),1.,3); c,g=lleno(p,PIE,.08); c=c*(.60+.42*t+.26*fbm(p,7,2))[...,None]; c,g=mezcla(c,g,ss(.45,.75,t)*.3,C(150,128,150),.08); ju=np.minimum(np.abs(rep(y-h/2,h)),np.abs(rep(a,.31))); c,g=mezcla(c,g,(ju<.006)*.6,C(96,88,82),.03); c,g=mezcla(c,g,ss(.56,.72,fbm(p,4,8))*.4,C(96,104,62),.03); return mezcla(c,g,(n[...,1]>.7)&(y<YT+.3),C(120,86,56),.1)
def chapon(p):
    """escudos redondos de bronce en los lados de la torre, con su sol"""
    e=esp(p); q=e-V(TX+.075,YT+.52,ZT); r=np.hypot(q[...,1],q[...,2]); d=np.maximum(np.hypot(r,np.minimum(q[...,0]+.45,9.))-.52,r-.24); d=np.maximum(d,-.03-q[...,0]); d=u(d,np.maximum(np.abs(r-.235)-.020,np.abs(q[...,0])-.022),.01); return d-.012*((np.abs(ang(np.arctan2(q[...,1],q[...,2]),10))*r<.016)&(r>.08)&(r<.19))
def cadenas(v,parte,pts,e=.050,col=(.40,.36,.32)):
    P=np.array(curva(pts,8)); L=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]); n=int(L[-1]/(e*1.5))
    for k in range(n):
        s=(k+.5)*L[-1]/n; q=np.array([np.interp(s,L,P[:,i]) for i in range(3)]); q2=np.array([np.interp(min(s+.02,L[-1]),L,P[:,i]) for i in range(3)]); t=q2-q; t/=max(np.linalg.norm(t),1e-6); w=np.cross(t,[0,1,0]) if abs(t[1])<.8 else np.cross(t,[1,0,0]); w/=np.linalg.norm(w); w=w if k%2 else np.cross(t,w); a=np.cross(t,w)
        O=[q+t*e*.95*math.cos(u_)+a*e*.55*math.sin(u_) for u_ in np.linspace(0,math.tau,7)]; v.tubo(parte,O,e*.17,col,.62,4,False)
def bandera(v,c,la,al,col,parte='bandera',pico=.35):
    """trapo que cuelga hacia atrás desde el cero (c = dónde va el palo): lo ondea el sombreador"""
    n,m=9,4; P=[];K=[];T_=[]
    for i in range(n+1):
        for j in range(m+1):
            a,b=i/n,j/m; P.append((.02*math.sin(a*9),-al*b*(1-pico*a)-al*pico*a*.5,-la*a)); K.append(col(a,b))
    for i in range(n):
        for j in range(m): k=i*(m+1)+j; T_+=[[k,k+1,k+m+1],[k+1,k+m+2,k+m+1]]
    for s in(1,-1): N=[(s,0,0)]*len(P); v.malla(parte,np.array(P)+[s*.003,0,0],N,v._orienta(P,N,T_),K,.05)
def hace_torre():
    E=1.12; v=Vehiculo('elefante',E,1792); f0=lambda f:(lambda p:f(p,False)); T=lambda pa,pts,r,c=(.42,.26,.14),g=.35,l=6:v.tubo(pa,pts,r,c,g,l)
    v.pon('animal',lambda p:np.minimum(cuerpo(p,False),colmillo(p)),(-1.10,-.02,-1.80),(1.10,3.12,3.26),.028,8600,lambda p,n:(lambda a,b,k:(np.where(k[...,None],b[0],a[0]),np.where(k,b[1],a[1])))(p_piel(p,n),p_marfil(p,n),colmillo(p)<cuerpo(p,True)-.002),lambda p:np.minimum(cuerpo(p),colmillo(p)),.62,ao=.20)
    v.pon('caja',f0(tela_),(-.90,1.30,-1.12),(.90,2.90,.80),.022,2300,p_tela,tela_,.72,sombra=lambda p:np.minimum(tela_(p,False),torre(p,False)),ao=.10)
    v.pon('caja',f0(torre),(-.95,YT-.20,ZT-.90),(.95,YT+1.42,ZT+.90),.024,2600,p_torre,torre,.72,ao=.16)
    v.pon('caja',lambda p:np.maximum(caja(p,(0,2.74,ZT),(.90,.09,.84),.03),-tronco_(p)-.05),(-.95,2.60,ZT-.90),(.95,2.86,ZT+.90),.025,260,lambda p,n:mezcla(*lleno(p,C(120,82,50),.2),ss(.4,.7,fbm(p*V(1,6,1),6,3))*.5,C(76,50,32),.1),None,.45)
    v.pon('caja',chapon,(-.99,YT+.24,ZT-.30),(.99,YT+.80,ZT+.30),.013,700,lambda p,n:(lambda c,g:mezcla(c,g,ss(.55,.7,fbm(p,12,3))*.5,C(96,72,40),.55))(*lleno(p,C(214,166,72),.86)),None,.8,ao=.05)
    for s in(1,-1):
        cadenas(v,'caja',[(s*.86,2.80,.44),(s*.80,2.52,.62),(s*.80,2.15,.82),(s*.66,1.72,1.18),(0,1.52,1.42)]); cadenas(v,'caja',[(s*.86,2.80,-.76),(s*.78,2.55,-1.02),(s*.62,2.30,-1.40),(0,2.16,-1.62)])
        for k in range(9): zz=ZT-.80+k*.20; bola_malla(v,'caja',(s*(.80 if abs(zz-ZT)<.6 else .76),1.335,zz),.028,(.86,.66,.28),6,4,.6) if False else None
    cornaca(v,'cornaca',C(34,74,130),C(232,226,210))
    soldado(v,'tropa_0','arco',C(176,42,38)); soldado(v,'tropa_1','arco',C(176,42,38),cara=Cara(.35,(156,106,74),(28,22,20),barba=.3,cejas=1.2)); soldado(v,'tropa_2','lanza',C(38,92,140),C(206,40,40),escudo(C(40,92,150),C(234,214,160)))
    # banderín
    T('caja',[(.62,YT+.2,ZT-.60),(.62,YT+3.0,ZT-.64)],.018); 
    bandera(v,(.62,YT+2.95,ZT-.64),.95,.52,lambda a,b:(.86,.66,.26) if abs(b-.5)<.12 or abs(a-.28)<.09 else (.52,.09,.17))
    o=lambda *c:(lambda q:q+np.array(c)*E); v.guarda(lejos=4200,huesos={'animal':hue},poses={'bandera':o(.62,YT+2.95,ZT-.64),'tropa_0':o(*SITIOS[0]),'tropa_1':o(*SITIOS[1]),'tropa_2':o(*SITIOS[2])})
SITIOS=[(.36,YT+.13,ZT+.30),(-.36,YT+.13,ZT+.26),(0.05,YT+.13,ZT-.36)]
if __name__=='__main__':
    q=sys.argv[1] if len(sys.argv)>1 else 'torre'
    if q=='torre': hace_torre()
    else:
        from elefante_acero import hace; hace()
