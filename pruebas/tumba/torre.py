#!/usr/bin/env python3
"""La torre del centro (diseño propio), un gajo de los ocho: columna de loto, cornisa de plumas, cabeza de piloto de piedra y cúpula de estrellas; y el remate de oro.
1 = 10 m. El gajo mira hacia +x. Cada piso es una pieza suelta, para que salga volando."""
import sys,os; AQ=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,os.path.join(AQ,'../real')); sys.path.insert(0,AQ)
from comun import *
import coloso
PIE=C(196,158,112); RO,OR,AZ,TE,HU=C(166,52,36),C(222,166,58),C(28,62,120),C(36,122,114),C(228,206,162)
S8,C8=math.sin(math.pi/8),math.cos(math.pi/8); RC=1.15
def loc(p):
    r=np.hypot(p[...,0],p[...,2]); a=ang(np.arctan2(p[...,2],p[...,0]),8); return r,a,np.stack([r*np.cos(a),p[...,1],r*np.sin(a)],-1)
def corta(f): return lambda p,*k:np.maximum(f(p,*k),np.abs(p[...,2])*C8-p[...,0]*S8-F(.010))
def anillo(r,y,r0,r1,y0,y1,k=.012): return caja2(r-(r0+r1)/2,y-(y0+y1)/2,(r1-r0)/2,(y1-y0)/2,k)
def gastado(d,p,s): return d+.012*(fbm(p,9,s)-.5)+.030*ss(.72,.78,fbm(p,3.4,s+4))
# ---- piso de abajo
def bajo(p,f=True):
    r,a,q=loc(p); y=q[...,1]; x,z=q[...,0]-RC,q[...,2]; c=np.hypot(x,z); b=np.arctan2(z,x)
    d=caja(q,(RC,.05,0),(.235,.05,.235),.015); d=np.minimum(d,caja2(c,y-.13,.205,.045,.03))
    fu=it(y,[.0,.15,.24,.45,.98,1.05],[.165,.165,.185,.180,.142,.140]); hz=np.abs(np.sin(b*4)); fu=fu*(.90+.12*np.sqrt(hz)) if f else fu
    d=np.minimum(d,np.maximum((c-fu)*.8,np.maximum(.12-y,y-1.06)))
    for yy in(1.00,1.045,.30): d=np.minimum(d,caja2(c,y-yy,.158 if yy>.5 else .196,.016,.012))
    ca=it(y,[1.05,1.14,1.26,1.35,1.37],[.140,.165,.225,.315,.300]); pe=ca*(1.+.05*np.cos(b*12)) if f else ca; d=np.minimum(d,np.maximum((c-pe)*.6,np.maximum(1.05-y,y-1.37)))
    d=np.minimum(d,caja(q,(RC,1.41,0),(.19,.06,.19),.01))
    e=anillo(r,y,.98,1.32,1.45,1.76); co=np.maximum(np.maximum(r-it(y,[1.76,1.84,1.92,1.96,2.02],[1.33,1.345,1.41,1.49,1.49]),.86-r)*.8,np.maximum(1.75-y,y-2.02)); d=np.minimum(d,np.minimum(e,co)); d=np.minimum(d,toro(p,(0,1.77,0),(0,1,0),1.325,.030))
    # rueda alada en el friso
    w=np.hypot(z,y-1.605); me=np.maximum(np.abs(w-.105)-.022,np.abs(q[...,0]-1.335)-.035); d=np.minimum(d,me); d=np.minimum(d,np.maximum(w-.10,np.abs(q[...,0]-1.32)-.022)); d=np.minimum(d,elip(q,(1.345,1.605,0),(.05,.045,.045)))
    if f:
        al=(np.abs(z)>.135)&(np.abs(z)<.135+.29*ss(1.47,1.69,y))&(y>1.49)&(y<1.72)&(r>1.25); d=np.where(al,d-.014*(np.sin((y-1.6)*(95)+0*z)>-.4),d); d=np.where((w<.09)&(q[...,0]>1.3),d-.014*(np.abs(np.sin(np.arctan2(y-1.605,z)*3))<.30),d)
        d=np.where((y>1.79)&(y<1.955)&(r>1.2),d-.014*np.abs(np.sin(a*60)),d); d=gastado(d,p,3)
    return d
def p_bajo(p,n):
    r,a,q=loc(p); y=q[...,1]; x,z=q[...,0]-RC,q[...,2]; c=np.hypot(x,z); b=np.arctan2(z,x); co,g=lleno(p,PIE,.05); k=ss(.30,.48,fbm(p,7,21))*(ss(.74,.66,fbm(p,3.4,7)))*.86
    def P(m,col): nonlocal co,g; co,g=mezcla(co,g,m*k,col)
    fus=(c<.24)&(y<1.06); P(fus&(y>.33)&(y<.52),HU); P(fus&(y>.33)&(y<.52)&(np.abs(((b*5/math.pi+(y-.33)*0)%1)-.5)*.38>(.52-y)*.95),TE); P(fus&(y>.52)&(y<.60),RO); P(fus&(y>.545)&(y<.575),OR); P(fus&(y>.60)&(y<.98),OR*.9); s_=((b/math.tau*8+.5)%1-.5); t_=((y-.60)/.0952)%1
    P(fus&(y>.60)&(y<.98)&(np.abs(s_)*2+np.abs(t_-.5)*2<.72),AZ); P(fus&(y>.60)&(y<.98)&(np.abs(s_)*2+np.abs(t_-.5)*2<.30),RO); P(fus&(y>.985),OR); P((c<.24)&(y>.27)&(y<.33),OR)
    cp=(y>1.06)&(y<1.372)&(c<.36); P(cp,TE); P(cp&(np.cos(b*12)<-.35),RO); P(cp&(y>1.31),OR); P(cp&(y>1.10)&(y<1.13),OR)
    fr=(y>1.45)&(y<1.75)&(r>1.1); w=np.hypot(z,y-1.605); P(fr,AZ*.95); al=(np.abs(z)>.135)&(np.abs(z)<.135+.29*ss(1.47,1.69,y))&(y>1.49)&(y<1.72); P(fr&al,OR*1.1); P(fr&al&(np.sin((y-1.6)*80)>.1),RO); P(fr&(w<.14),HU); P(fr&(np.abs(w-.105)<.03),RO); P(fr&(w<.05),OR); P(fr&((y<1.475)|(y>1.728)),OR)
    P((y>1.755)&(y<1.80)&(r>1.2),OR); cv=(y>1.80)&(y<1.955)&(r>1.2); m=np.floor(a*60/math.pi)%3; P(cv&(m==0),TE); P(cv&(m==1),RO); P(cv&(m==2),HU); P((y>1.955)&(r>1.40),OR)
    den=(r<1.0)&(y>1.4); P(den,AZ)
    return acaba(p,n,co,g)
def acaba(p,n,c,g):
    c=c*(.70+.42*fbm(p,4,3)+.22*fbm(p,30,6))[...,None]; c,g=mezcla(c,g,ss(.56,.76,fbm(p*V(3,.5,3),3,9))*.35,C(92,68,48)); return mezcla(c,g,ss(.4,.95,n[...,1])*.5,C(212,172,116))
# ---- piso de las cabezas
KA=1.62; CX,CY=.84,2.02
def acab(q): return np.stack([-q[...,2]/KA,(q[...,1]-CY)/KA+1.27,(q[...,0]-CX)/KA-.12],-1)          # al sitio de la cabeza del coloso (que mira hacia +z)
def medio(p,f=True):
    r,a,q=loc(p); y,z=q[...,1],q[...,2]; d=anillo(r,y,.56,.87,1.98,3.30); d=np.minimum(d,anillo(r,y,.74,1.06,1.98,2.09)); d=np.minimum(d,np.maximum(coloso.cabeza(acab(q),f)*KA*.9,1.985-y))
    bu=u(elip(q,(.97,2.06,0),(.17,.17,.34)),caps(q,(.92,2.18,0),(.88,2.42,0),.15,.14),.06); d=u(d,np.maximum(bu,2.05-y),.03)          # hombros y cuello
    d=np.minimum(d,caja(q,(1.13,2.10,0),(.03,.05,.10),.02))
    ap=np.abs(np.abs(a)-math.pi/8)*r; d=np.minimum(d,np.maximum(caja2(ap,r-.88,.085,.07,.01),np.maximum(2.05-y,y-3.24)))          # pilastras entre cabezas
    co=np.maximum(np.maximum(r-it(y,[3.22,3.30,3.40,3.45,3.52],[.93,.94,1.02,1.10,1.10]),.58-r)*.8,np.maximum(3.22-y,y-3.52)); d=np.minimum(d,co); d=np.minimum(d,toro(p,(0,3.23,0),(0,1,0),.925,.026))
    if f: d=np.where((y>3.27)&(y<3.44)&(r>.88),d-.012*np.abs(np.sin(a*44)),d); d=np.where((ap<.055)&(r>.90)&(y>2.2)&(y<3.15),d+.014*(np.abs(((y-2.2)/.158)%1-.5)<.34),d); d=d+.012*(fbm(p,9,13)-.5)
    return d
def p_medio(p,n):
    r,a,q=loc(p); y,z=q[...,1],q[...,2]; w=acab(q); h=coloso.cabeza(w,True)*KA*.9; c,g=lleno(p,PIE,.05); k=ss(.30,.48,fbm(p,7,31))*ss(.74,.66,fbm(p,3.4,17))*.86; ca,_=coloso.p_cab(w,n)
    def P(m,col): nonlocal c,g; c,g=mezcla(c,g,m*k,col)
    ap=np.abs(np.abs(a)-math.pi/8)*r; P((r<.90)&(y>2.09)&(y<3.2),RO*.85); P((ap<.09)&(r>.86)&(y<3.2),HU); ii=np.floor((y-2.2)/.158); P((ap<.055)&(r>.88)&(y>2.2)&(y<3.15)&(ii%2==0),AZ); P((ap<.055)&(r>.88)&(y>2.2)&(y<3.15)&(ii%2==1),TE)
    P((y>3.20)&(y<3.27)&(r>.88),OR); cv=(y>3.27)&(y<3.445)&(r>.88); m=np.floor(a*44/math.pi)%3; P(cv&(m==0),RO); P(cv&(m==1),HU); P(cv&(m==2),TE); P((y>3.445)&(r>1.0),OR); P((y>1.98)&(y<2.1)&(r>.9),OR)
    c,g=acaba(p,n,c,g); e=(h<.012)[...,None]; ga=(np.hypot(np.abs(w[...,0])-.066,w[...,1]-1.635)<.042)&(w[...,2]>-.09); ca=np.where(ga[...,None],C(40,120,128),ca); return np.where(e,ca,c),g
# ---- cúpula
def media(p,f=True):
    r,a,q=loc(p); y=q[...,1]-3.50; rr=it(y,[-.02,.10,.28,.50,.72,.90,1.02,1.10],[.86,.93,.95,.86,.66,.42,.22,.13]); d=np.maximum(np.abs((r-rr)*.72+.03)-.032,np.maximum(-.02-y,y-1.10)); ne=(math.pi/8-np.abs(a))*r
    d=np.minimum(d,np.maximum(np.hypot(ne,(r-rr)*.8)-.034,np.maximum(-y,y-1.08))); d=np.minimum(d,anillo(r,y,.80,.985,-.02,.055)); d=np.minimum(d,caja2(r-.10,y-1.10,.09,.03,.01))
    if f: d=d+.008*(fbm(p,9,23)-.5)
    return d
def estrella(x,y,R): t=ang(np.arctan2(x,y),5); q=np.hypot(x,y); return q*np.cos(t)*.62+q*np.abs(np.sin(t))*1.18<R*.62
def p_media(p,n):
    r,a,q=loc(p); y=q[...,1]-3.50; ne=(math.pi/8-np.abs(a))*r; c,g=lleno(p,AZ*1.15,.05); k=ss(.24,.40,fbm(p,7,41))*ss(.76,.68,fbm(p,3.4,27)); c,g=mezcla(c,g,1-k*.92,PIE)
    s=q[...,2]; m=np.zeros(r.shape,bool)
    for yy,n_,R in((.17,3,.075),(.36,2,.082),(.55,3,.066),(.72,1,.080),(.87,1,.05)):
        for i in range(n_): m|=estrella(s-(i-(n_-1)/2)*(.225 if yy<.5 else .165),(y-yy)*1.12,R)
    c,g=mezcla(c,g,(m&(ne>.045))*k*.95,OR*1.08); c,g=mezcla(c,g,((ne<.045)|(y<.062)|(y>1.06))*(.35+.6*k),OR); c,g=mezcla(c,g,(np.abs(y-.075)<.012)*k,RO); return acaba(p,n,c,g)
# ---- remate: la gran rueda de oro
def remate(p,f=True):
    q=p-V(0,5.12,0); x,y,z=q[...,0],q[...,1],q[...,2]; r=np.hypot(x,z); d=np.maximum(r-it(p[...,1],[4.55,4.62,4.68,4.74,4.80],[.17,.17,.09,.06,.05]),np.maximum(4.55-p[...,1],p[...,1]-4.80)); d=np.minimum(d,toro(q,(0,0,0),(0,0,1),.33,.045)); d=np.minimum(d,toro(q,(0,0,0),(0,0,1),.255,.018)); d=np.minimum(d,elip(q,(0,0,0),(.085,.085,.075)))
    for k in range(4): t=k*math.pi/4; v=(math.cos(t)*.32,math.sin(t)*.32,0); d=np.minimum(d,cil(q,(-v[0],-v[1],0),v,.022))
    for s in(1,-1):          # dos alas
        for i in range(4): t=.10+i*.23; d=np.minimum(d,caps(q,(s*.36*math.cos(t*.7),.36*math.sin(t*.7)-.05,0),(s*(.92-.10*i)*math.cos(t),(.92-.10*i)*math.sin(t)-.05,0),.050,.022))
    return d
def p_rem(p,n): c,g=lleno(p,OR*1.08,.3); q=p-V(0,5.12,0); w=np.hypot(q[...,0],q[...,1]); c,g=mezcla(c,g,((np.abs(w-.33)<.03)&(np.abs(q[...,2])>.028))*.8,RO); return c*(.72+.5*fbm(p,6,5))[...,None],g
if __name__=='__main__':
    v=Vehiculo('torre',1.,2048); z=lambda f:corta(lambda p:f(p,False)); w=lambda f:corta(lambda p:f(p,True)); amb=lambda p:np.minimum(np.minimum(bajo(p,False),medio(p,False)),media(p,False))
    v.pon('bajo',z(bajo),(.80,-.01,-.60),(1.56,2.06,.60),.019,850,p_bajo,w(bajo),1.,sombra=amb,ao=.20); v.pon('medio',z(medio),(.44,1.95,-.48),(1.36,3.62,.48),.016,1400,p_medio,w(medio),1.,sombra=amb,ao=.17); v.pon('cupula',z(media),(.0,3.45,-.42),(1.06,4.68,.42),.017,330,p_media,w(media),1.,sombra=amb,ao=.22)
    v.pon('remate',lambda p:remate(p,False),(-1.0,4.5,-.2),(1.0,6.1,.2),.017,700,p_rem,None,.62,ao=.10); v.guarda(1200)
    R=RAIZ+'/texturas/'; c=cv2.imread(R+'r_torre_c.png',-1).astype(F)/255; n=cv2.imread(R+'r_torre_n.png',-1).astype(F)/255; N=n[...,:3][...,::-1]*2-1; ao=.32+.68*n[...,3]; L=lambda *a:np.array(a,F)/np.linalg.norm(a)
    l=np.clip(N@L(1,-.20,.35),0,1)[...,None]*C(255,196,120)[::-1]*1.10+np.clip(N@L(.4,.15,-1),0,1)[...,None]*C(255,150,80)[::-1]*.40+np.clip(N[...,1]*.5+.5,0,1)[...,None]*C(170,180,216)[::-1]*.45+np.clip(-N[...,0],0,1)[...,None]*C(255,170,90)[::-1]*.45+.16
    cv2.imwrite(R+'tu_torre.png',np.clip(c[...,:3]*l*(ao**1.1)[...,None]*255,0,255).astype(np.uint8)); os.remove(R+'r_torre_c.png'); os.remove(R+'r_torre_n.png')
