"""Ultramarinos Paquita: la tienda de barrio abierta 24 horas, subida a unas orugas y con un cañón de latas de tomate (diseño propio)"""
from orugas import *
DV='/usr/share/fonts/truetype/google-fonts/ofl/anton/Anton-Regular.ttf'; BL='/usr/share/fonts/truetype/google-fonts/ofl/archivoblack/ArchivoBlack-Regular.ttf'
CAL=C(232,226,208); AZ=C(24,60,132); AMA=C(250,196,40); VER=C(28,104,74)
RU=[(1.62,.70,.36),(1.08,.27,.235),(.36,.27,.235),(-.36,.27,.235),(-1.08,.27,.235),(-1.62,.70,.36)]
TR=Tren(RU,.98,.60,34)
Y0,Y1=1.18,3.16; W=1.16; Z0,Z1=-1.98,1.98
def bajos(p,f=True):
    e=esp(p); y,z=p[...,1],p[...,2]; d=caja(p,(0,.80,0),(.70,.26,1.35),.05); d=np.minimum(d,caja(p,(0,1.10,0),(1.10,.07,1.90),.02)); 
    for zz in(-1.2,0,1.2): d=np.minimum(d,ext(poli(e[...,0],y,[(.60,.72),(1.10,1.04),(1.10,1.10),(.60,1.10)],.01),z-zz,.05,.01))
    if f: d=surco(d,np.where(y<1.03,np.minimum(np.abs(rep(z,.54)),np.abs(y-.80)),9.),.008,.010)
    return d
def pinta_bajos(p,n): c,g=vieja(p,n,C(64,66,68),3,.6,.5,.34,.2,1.4); return mezcla(c,g,(p[...,1]>1.02)&(np.abs(n[...,1])<.5)&(riesgo(p[...,0]+p[...,2],p[...,1],.24)>0),AMA*.9,.36)
# hueco del escaparate y de la puerta (los dos costados iguales)
def esc(z,y): return caja2(z-.42,y-2.09,1.22,.50,.02)
def pue(z,y): return caja2(z+1.32,y-1.93,.40,.70,.02)
def frente(z,y): return np.minimum(esc(z,y),pue(z,y))
VC=(0,2.06)          # por donde asoma el cañón
def tienda(p,f=True):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; d=caja(p,(0,(Y0+Y1)/2,0),(W,(Y1-Y0)/2,Z1),.025); hue=caja(p,(0,2.14,0),(W-.10,.90,Z1-.12),.01); d=res(d,hue); d=np.maximum(d,-np.maximum(frente(z,y),.8-x)); r=np.hypot(p[...,0]-VC[0],y-VC[1]); d=np.maximum(d,-np.maximum(r-.50,1.5-z))
    if f:
        la=x>W-.05; q=np.where(la,z,p[...,0]); az=(y<1.52)&(np.abs(n_ok(p))>-1); k=np.minimum(np.abs(rep(q,.125)),np.abs(rep(y-Y0,.115))); d=np.where((y<1.525)&(y>1.2)&(np.where(la,frente(z,y),9.)>.03),surco(d,k,.006,.006),d); d=np.where((x>W-.05)|(np.abs(z)>Z1-.05),bulto(d,np.abs(y-1.535)-.012,.014,.012),d)
        d=np.where(z<-Z1+.05,surco(d,caja2(p[...,0]+.42,y-1.93,.33,.66,.02),.009,.012),d)
    # marcos de aluminio y parteluces
    m=np.maximum(np.abs(frente(z,y)+.012)-.022,np.abs(x-W+.02)-.045); d=np.minimum(d,m); a=np.maximum(np.maximum(np.minimum(np.abs(z-.02),np.abs(z-.83))-.018,esc(z,y)),np.abs(x-W+.03)-.030); d=np.minimum(d,a); b=np.maximum(np.maximum(np.minimum(np.abs(z+1.32)-.026,np.abs(y-1.32)-.07),pue(z,y)),np.abs(x-W+.03)-.024); return np.minimum(d,b)
def n_ok(p): return p[...,0]*0
def pinta_tienda(p,n):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; la=x>W-.05; den=(caja(p,(0,2.14,0),(W-.08,.92,Z1-.10),.01)<0)&~(x>W-.075); q=np.where(la,z,p[...,0]); c,g=chapa(p,n,CAL,.40,.02,.12,5,1.4,3.0); c=c*(.94+.10*fbm(p,30,2))[...,None]
    i=np.floor(q/.125+.5); j=np.floor((y-Y0)/.115+.5); t=((i+j)%2)>.5; az=np.where(t[...,None],VER,C(240,238,226)); o=np.hypot(rep(q,.125),rep(y-Y0,.115)); az=np.where(((np.abs(o-.036)<.007))[...,None],np.where(t[...,None],C(240,238,226),VER),az); k=(y<1.525); s=fbm(p,7,9); az=az*(.85+.2*s)[...,None]; c=np.where(k[...,None],az,c); g=np.where(k,.47,g); c,g=mezcla(c,g,(np.abs(y-1.535)<.018),C(120,118,112),.35)
    ma=((np.abs(frente(z,y)+.010)<.030)|(frente(z,y)<.0))&(x>W-.08); c,g=mezcla(c,g,ma,C(58,60,62),.58); c,g=mezcla(c,g,den,C(236,232,220),.30); c,g=mezcla(c,g,den&(y<1.27)&((np.floor(p[...,0]/.22)+np.floor(z/.22))%2>.5),C(96,92,88),.40)
    tr=(z<-Z1+.05); pu=caja2(p[...,0]+.42,y-1.93,.33,.66,.02)<0; w=vieja(p,n,C(104,116,120),8,.5,.4,.40,1.2,2.6); c=np.where((tr&pu)[...,None],w[0],c); g=np.where(tr&pu,w[1],g); c,g=mezcla(c,g,tr*rotulo(-p[...,0],y,'SOLO',.075,.42,2.16,fuente=DV),C(220,30,24),.3); c,g=mezcla(c,g,tr*rotulo(-p[...,0],y,'PERSONAL',.075,.42,2.06,fuente=DV),C(220,30,24),.3); c,g=mezcla(c,g,tr*rotulo(-p[...,0],y,'PAQUITA',.30,0.,2.87,fuente=DV),VER,.3)
    r=np.hypot(p[...,0]-VC[0],y-VC[1]); c,g=mezcla(c,g,(z>Z1-.05)&(r<.585)&(r>.50),C(196,52,36),.42); c,g=mezcla(c,g,(z>Z1-.05)*rotulo(p[...,0],y,'¡TODO A CAÑONAZOS!',.125,0.,2.80,fuente=DV),C(196,40,30),.3); ch=ss(.60,.80,fbm(p*V(9,.7,9),1.,9))*ss(3.2,2.4,y)*.35*~den; return mezcla(c,g,ch,C(120,104,84),.08)
def techo(p,f=True):
    d=caja(p,(0,3.215,0),(1.24,.055,2.06),.02); d=np.minimum(d,res(caja(p,(0,3.31,0),(1.20,.06,2.02),.01),caja(p,(0,3.36,0),(1.12,.09,1.94),.01))); d=np.minimum(d,caja(p,(.62,3.42,-.95),(.34,.17,.30),.03)); d=np.minimum(d,cil(p,(-.55,3.28,-1.15),(-.55,3.80,-1.15),.27,.03)); d=np.minimum(d,cil(p,(-.55,3.79,-1.15),(-.55,3.84,-1.15),.13,.02)); d=np.minimum(d,cil(p,(.62,3.58,-.95),(.62,3.63,-.95),.22,.01))
    if f: d=np.where(np.hypot(p[...,0]+.55,p[...,2]+1.15)<.35,bulto(d,rep(p[...,1],.13),.012,.008),d); d=surco(d,np.where((np.abs(p[...,0]-.62)<.4)&(p[...,1]<3.57)&(p[...,1]>3.29)&(np.abs(p[...,2]+.95)<.33),rep(p[...,1],.05),9.),.013,.010)
    return d
def pinta_techo(p,n): c,g=chapa(p,n,C(196,192,180),.6,.05,.15,3,3.1,3.4); t=np.hypot(p[...,0]+.55,p[...,2]+1.15)<.30; c,g=mezcla(c,g,t&(p[...,1]>3.29),C(54,98,150),.35); c,g=mezcla(c,g,(np.hypot(p[...,0]-.62,p[...,2]+.95)<.21)&(p[...,1]>3.585),C(40,40,42),.3); return mezcla(c,g,ss(.55,.75,fbm(p*V(5,1,5),1,4))*.4*(p[...,1]<3.4),C(92,84,72),.1)
def toldo(p,f=True):
    """toldo de lona a rayas con su faldón de ondas, y el cartel luminoso encima; a los dos lados"""
    e=esp(p); x=e[...,0]; y=p[...,1]; z=p[...,2]; a=poli(x,y,[(W,2.72),(W+.46,2.52),(W+.46,2.50),(W,2.695)],.004); on=.045+.030*np.abs(np.cos(z*math.pi/.20)); a=np.minimum(a,np.maximum(np.abs(x-W-.46)-.006,np.maximum(y-2.515,2.50-on*1.4-y))); d=np.maximum(a,np.abs(z)-1.84); c=caja(e,(W+.09,2.93,0),(.09,.175,1.90),.02); return np.minimum(d,c)
def pinta_toldo(p,n):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; s=(np.floor(z/.20+.5)%2)>.5; c,g=tela(p,n,np.where(s[...,None],VER,C(238,232,214)),4); k=(y>2.745); c=np.where(k[...,None],AZ*(.9+.15*fbm(p,3,2))[...,None],c); g=np.where(k,.42,g); ca=(x>W+.165)&k; rx=np.where(p[...,0]>0,-z,z); q=ca*rotulo(rx,y,'ULTRAMARINOS PAQUITA',.205,-.30,2.93,fuente=BL); c,g=mezcla(c,g,q,AMA,.45); q=caja2(rx-1.52,y-2.93,.30,.115,.02); c,g=mezcla(c,g,ca&(q<0),AMA,.45); c,g=mezcla(c,g,ca*(q<0)*rotulo(rx,y,'24 H',.165,1.52,2.93,fuente=BL),AZ,.42); return mezcla(c,g,ca&(np.abs(caja2(z,y-2.93,1.86,.145,.02))<.006),AMA,.45)
# ---- género: estantería doble por el centro
def celda(p):
    ni=np.floor((p[...,1]-1.42)/.30); y=p[...,1]-1.42-ni*.30; s=np.sign(p[...,0]); an=.105; zi=np.floor((p[...,2]+.02)/an); z=p[...,2]+.02-(zi+.5)*an; h=np.stack([zi*7.3+ni*31.7+s*57.1+.5,zi*3.1+ni*11.3-s*23.9+.5,zi*.0+ni*5.9+.5],-1).astype(F); return ni,y,s,zi,z,ruido(h,1.,3),ruido(h,1.,8),ruido(h,1.,5)
def genero(p,f=True):
    x=np.abs(p[...,0]); y=p[...,1]; z=p[...,2]; d=9.
    for k in range(4): d=np.minimum(d,caja(p,(0,1.40+.30*k,.10),(.40,.012,1.30),.003))
    d=np.minimum(d,caja(p,(0,1.90,.10),(.015,.62,1.30),.003)); 
    for zz in(-1.19,.10,1.39): d=np.minimum(d,caja(p,(0,1.90,zz),(.40,.64,.014),.003))
    ni,yy,s,zi,zc,a,b,c=celda(p); al=.07+.085*a; bo=b>.55; r=np.where(bo,np.hypot(zc,x-.29)-it(yy,[0,al.max()*0+.10,.15,.20],[.034,.034,.018,.012]),caja2(zc,x-.27,.030+.015*c,.09,.006)); pr=np.maximum(r,np.maximum(-yy,yy-al)); pr=np.maximum(pr,np.maximum(np.maximum(1.42-y,y-2.52),np.abs(z-.10)-1.27)); return np.minimum(d,pr*.8)
def pinta_gen(p,n):
    ni,yy,s,zi,zc,a,b,c_=celda(p); P=np.array([C(226,48,36),C(250,196,40),C(40,120,200),C(240,236,220),C(44,150,84),C(236,120,30),C(150,60,140),C(230,90,130),C(90,60,40),C(120,200,220)]); i=(np.abs(a*977+b*577+c_*331)*10).astype(int)%10; c=P[i]; e=P[(i+3)%10]; x=np.abs(p[...,0]); al=.07+.085*a; c=np.where((np.abs(yy-al*.5)<al*.20)[...,None],e,c); c=np.where(((np.abs(yy-al*.5)<al*.07)&(np.abs(zc)<.018))[...,None],C(250,250,245),c); m=(x<.17)|(yy>.27)|(yy<.002)|(x>.392); c=np.where(m[...,None],C(222,222,216),c); return c.astype(F),np.where(m,.3,.40).astype(F)
def mostrador(p,f=True):
    d=caja(p,(0,1.50,-1.62),(.70,.26,.13),.02); d=np.minimum(d,caja(p,(0,1.78,-1.62),(.76,.022,.18),.01)); d=np.minimum(d,caja(p,(.42,1.88,-1.62),(.13,.09,.10),.02)); return np.minimum(d,caja(gira(p,'x',.6,(.42,2.0,-1.66)),(.42,2.0,-1.66),(.10,.07,.012),.008))
def fuera(p,f=True):
    """repisas con cajas de fruta a los lados, aire acondicionado, bombonas y contador detrás"""
    e=esp(p); d=caja(e,(W+.22,1.30,.42),(.22,.016,1.20),.004)
    for i in range(5):
        zz=-.56+.49*i; q=gira(e,'z',-.32,(W+.23,1.39,zz)); c=res(caja(q,(W+.23,1.39,zz),(.19,.070,.225),.006),caja(q,(W+.23,1.41,zz),(.172,.075,.207),.004)); d=np.minimum(d,c)
        a=q-V(W+.23,1.425,zz); r=.034; g=np.stack([rep(a[...,0],.066),a[...,1]-.010*np.sin(a[...,0]*47)*np.cos(a[...,2]*41),rep(a[...,2]+.033,.066)],-1); fr=np.maximum(lon(g)-r,np.maximum(np.abs(a[...,0])-.165,np.abs(a[...,2])-.200)); d=np.minimum(d,fr)
    z=p[...,2]; x=p[...,0]; y=p[...,1]; ac=caja(p,(.55,2.32,Z0-.20),(.42,.29,.17),.03); r=np.hypot(x-.45,y-2.32); ac=np.where(z<Z0-.3,ac+.05*ss(.235,.225,r)-.040*ss(.25,.18,np.abs(ang(np.arctan2(x-.45,y-2.32)+r*3,5))*2)*(r<.215)*(r>.03),ac) if f else ac; d=np.minimum(d,ac); k=np.maximum(np.minimum(np.abs(r-.235)-.007,np.minimum(np.abs(rep(r,.045))-.004,9.)),np.abs(z-Z0+.385)-.006); d=np.minimum(d,np.maximum(k,r-.242)); 
    for sx in(.25,.85): d=np.minimum(d,ext(poli(z,y,[(Z0,1.98),(Z0,2.03),(Z0-.36,2.03),(Z0-.36,2.00)],.004),x-sx,.02,.004))
    # jaula con tres bombonas de butano
    for i in range(3): cx=.28+.29*i; b=np.maximum(np.hypot(x-cx,z-Z0+.19)-.125,np.abs(y-1.47)-.20); b=u(b,elip(p,(cx,1.655,Z0-.19),(.120,.075,.120)),.02); d=np.minimum(d,b); d=np.minimum(d,np.maximum(np.abs(np.hypot(x-cx,z-Z0+.19)-.075)-.008,np.abs(y-1.755)-.035)); d=np.minimum(d,cil(p,(cx,1.70,Z0-.19),(cx,1.79,Z0-.19),.022))
    d=np.minimum(d,caja(p,(.57,1.235,Z0-.20),(.48,.022,.20),.006)); return np.minimum(d,caja(p,(-.98,1.95,Z0-.05),(.09,.14,.05),.015))
def pinta_fuera(p,n):
    e=esp(p); c,g=vieja(p,n,C(150,150,146),6,.5,.4,.35,1,3); x,y,z=p[...,0],p[...,1],p[...,2]; s=e[...,0]>W+.0; i=np.floor((z+.56+.245)/.49); md=lleno(p,C(190,146,90),.08); md=md[0]*(.8+.3*fbm(p*V(2,2,20),4,3))[...,None]; q=gira(e,'z',-.32,(W+.23,1.39,0)); a=q[...,1]-1.392; zc=rep(z+.56,.49); fr=(np.abs(q[...,0]-W-.23)<.168)&(np.abs(zc)<.203)&(a>-.02); k=s&(z>-.82)&(z<1.66)&(y>1.318); P=np.array([C(238,120,20),C(206,34,26),C(120,168,40),C(244,204,50),C(96,40,90)]); j=np.clip(i,0,4).astype(int); j=np.where(x>0,j,(j+2)%5); fc=P[j]*(.80+.35*ruido(p,40,2))[...,None]; c=np.where(k[...,None],np.where(fr[...,None],fc,md),c); g=np.where(k,np.where(fr,.40,.08),g)
    tr=z<Z0; ac=tr&(y>2.02); c,g=mezcla(c,g,ac,C(222,218,204)*(.88+.15*fbm(p,5,2))[...,None],.34); r=np.hypot(x-.45,y-2.32); c,g=mezcla(c,g,ac&(r<.225)&(z<Z0-.30),C(46,46,48),.3); bo=tr&(y>1.26)&(y<1.80)&(x>.0); c,g=mezcla(c,g,bo,C(236,110,24)*(.86+.2*fbm(p,6,4))[...,None],.40); return mezcla(c,g,bo&(np.abs(y-1.47)<.035),C(236,232,220),.4)
# ---- cañón: latas de tomate en fila; cero en la rótula
def canon(p,f=True):
    x,y,z=p[...,0],p[...,1],p[...,2]; r=np.hypot(x,y); d=bola(p,(0,0,0),.44); d=np.minimum(d,cil(p,(0,0,.20),(0,0,.55),.33,.02)); 
    for k in range(4):
        a=.52+.56*k; R=.265; q=np.maximum(r-R,np.abs(z-a-.27)-.27); q=np.minimum(q,np.maximum(np.abs(r-R)-.012,np.minimum(np.abs(z-a-.012),np.abs(z-a-.53))-.016)); q=np.where((np.abs(np.abs(z-a-.27)-.205)<.05),q-.0045*np.sin(z*math.tau/.030),q) if f else q; d=np.minimum(d,q)
    d=np.minimum(d,np.maximum(np.abs(r-.285)-.035,np.abs(z-2.80)-.075)); d=res(d,cil(p,(0,0,2.45),(0,0,3.2),.205,.01),.006); 
    for t in(.8,2.35,3.93,5.5): d=np.minimum(d,cil(p,(math.cos(t)*.30,math.sin(t)*.30,.30),(math.cos(t)*.30,math.sin(t)*.30,2.74),.018))
    return np.minimum(d,cil(p,(0,.30,.55),(0,.30,1.15),.05,.02))
def pinta_can(p,n):
    x,y,z=p[...,0],p[...,1],p[...,2]; r=np.hypot(x,y); a=np.arctan2(x,y); c,g=metal(p,n,(196,196,194),.80,3,.35); k=np.floor((z-.52)/.56); u_=(z-.52)-k*.56; la=(k>=0)&(k<4)&(np.abs(u_-.27)<.150)&(r>.24)&(r<.275); ro=C(206,34,26); c,g=mezcla(c,g,la,ro*(.9+.15*fbm(p,8,2))[...,None],.42); c,g=mezcla(c,g,la&(np.abs(np.abs(u_-.27)-.135)<.010),C(250,232,170),.42)
    rx=np.where(x>0,-(u_-.27),(u_-.27)); b=np.abs(a)-math.pi/2; yy=-b*.265; o=((rx/.105)**2+(yy/.095)**2)<1; c,g=mezcla(c,g,la&o,C(250,240,206),.42); t=((rx/.062)**2+((yy+.010)/.052)**2)<1; c,g=mezcla(c,g,la&t,C(222,44,28),.45); c,g=mezcla(c,g,la&(np.abs(yy-.050)<.014)&(np.abs(rx)<.030),C(50,130,50),.4); c,g=mezcla(c,g,la*rotulo(rx,-(b*.265)+.0,'TOMATE',.034,0,-.072,fuente=BL),C(24,90,50),.4)
    c,g=mezcla(c,g,(z<.50)&(r>.0)&(z<.53),C(70,74,76),.55); c,g=mezcla(c,g,(r<.215)&(z>2.4),C(24,22,20),.2); return mezcla(c,g,ss(2.45,2.85,z)*(r>.21)*.75,C(44,38,34),.45)
if __name__=='__main__':
    E=1.2; v=Vehiculo('tienda',E,1664); f0=lambda f:(lambda p:f(p,False))
    v.pon('caja',f0(bajos),(-1.14,.50,-1.94),(1.14,1.20,1.94),.021,1600,pinta_bajos,bajos,.5,ao=.12)
    for s in(1,-1): lo,hi=(.64,1.32) if s>0 else (-1.32,-.64); v.pon('caja',f0(TR.ruedas),(lo,.0,-2.04),(hi,1.10,2.04),.0185,2800,lambda p,n,s=s:pinta_acero(p,n,5+s),TR.ruedas,.48,ao=.10)
    v.pon('caja',f0(TR.bastidor),(-1.32,.50,-1.6),(1.32,.90,1.6),.020,700,lambda p,n:vieja(p,n,C(70,72,74),31,.8,.7,.3,0,1),None,.38)
    v.pon('zapata',f0(TR.zapata),(-.33,-.07,-.15),(.33,.09,.15),.0105,240,lambda p,n:pinta_acero(p,n,3),TR.zapata,.75,ao=.03)
    v.pon('caja',f0(tienda),(-1.20,1.14,-2.02),(1.20,3.20,2.02),.0175,6400,pinta_tienda,tienda,.95,dentro=lambda p:caja(p,(0,2.14,0),(W-.085,.915,Z1-.105),.01)<0,ao=.16)
    v.pon('caja',f0(techo),(-1.28,3.14,-2.10),(1.28,3.88,2.10),.0195,1700,pinta_techo,techo,.5)
    v.pon('caja',f0(toldo),(-1.66,2.38,-1.94),(1.66,3.14,1.94),.0125,3800,pinta_toldo,toldo,1.15,ao=.06)
    v.pon('caja',f0(genero),(-.44,1.36,-1.24),(.44,2.56,1.44),.0125,5200,pinta_gen,genero,.85,ao=.06)
    v.pon('caja',f0(mostrador),(-.80,1.22,-1.84),(.80,2.10,-1.42),.014,500,lambda p,n:(lambda c,g:mezcla(c,g,(p[...,1]>1.80)&(p[...,0]>.2),C(54,58,64),.35))(*chapa(p,n,C(150,104,66),.2,.0,.35,2,-3,-2)),None,.6)
    v.pon('caja',f0(fuera),(-1.68,1.20,-2.44),(1.68,2.66,1.70),.0125,7000,pinta_fuera,fuera,.80,ao=.06)
    v.pon('canon',f0(canon),(-.48,-.48,-.48),(.48,.48,2.92),.0145,3000,pinta_can,canon,1.1,ao=.07)
    # luces: tubos del techo, borde del cartel y el 24 H del tejado
    L=lambda pts,r,c,l=5:v.tubo('luz',pts,r,c,.4,l)
    for zz in(-1.2,-.1,1.0):
        for sx in(.62,-.62): L([(sx,2.98,zz-.38),(sx,2.98,zz+.38)],.028,(1.,.98,.90))
    N=(1.,.36,.30); B=(.40,.90,1.)
    def neon(pts,z0,s): L([(s*x*-1 if s<0 else x*-1*-1,y,z0) for x,y in pts],.028,N if len(pts)!=2 else N)
    v.tubo('caja',[(-.78,3.28,.30),(-.78,4.12,.30)],.03,(.2,.2,.2),.4); v.tubo('caja',[(.78,3.28,.30),(.78,4.12,.30)],.03,(.2,.2,.2),.4)
    v.pon('caja',lambda p:caja(p,(0,3.84,.30),(.90,.29,.045),.02),(-.94,3.52,.22),(.94,4.16,.38),.018,160,lambda p,n:lleno(p,C(22,30,56),.35),None,.5)
    G={'2':[(-.62,.13),(-.56,.19),(-.44,.19),(-.38,.13),(-.40,.02),(-.62,-.19),(-.37,-.19)],'4':[(-.08,-.19),(-.08,.19),(-.28,-.06),(-.02,-.06)],'h1':[(.22,.19),(.22,-.19)],'h2':[(.50,.19),(.50,-.19)],'h3':[(.22,.0),(.50,.0)]}
    for s in(1,-1):          # se lee por delante y por detrás
        for k,q in G.items(): L([(x*s,3.84+y,.30+s*.075) for x,y in q],.026,N if k in '24' else B)
        L([(s*-.84,3.60,.30+s*.07),(s*.84,3.60,.30+s*.07),(s*.84,4.08,.30+s*.07),(s*-.84,4.08,.30+s*.07),(s*-.84,3.60,.30+s*.07)],.012,(1.,.84,.30),4)
    K=(.08,.08,.08); T=lambda pts,r,c=K,g=.3,l=6:v.tubo('caja',pts,r,c,g,l)
    T([(.95,1.2,Z0-.03),(.95,3.2,Z0-.03)],.035,(.62,.60,.56),.35); T(curva([(.40,2.05,Z0-.12),(.10,1.98,Z0-.05),(.05,1.6,Z0-.04),(.05,1.24,Z0-.03)],4),.018); T([(.9,3.28,1.2),(.9,4.35,1.2)],.012,(.6,.6,.6),.7); 
    for i in range(5): T([(.9-.05-.24+.03*i,4.30-.0,1.0+.10*i),(.9+.05+.24-.03*i,4.30,1.0+.10*i)],.006,(.65,.65,.65),.8,4)
    T([(.9,4.30,.96),(.9,4.30,1.44)],.007,(.65,.65,.65),.8,4)
    for sx in(1,-1):
        for zz in(-.1*0-1.8,1.8): T([(sx*W,2.60,zz),(sx*(W+.45),2.51,zz)],.009,(.6,.6,.6),.7,4)
        T([(sx*(W+.03),1.75,-1.36),(sx*(W+.03),2.15,-1.36)],.012,(.75,.75,.75),.88); T([(sx*(W+.03),1.75,-1.28),(sx*(W+.03),2.15,-1.28)],.012,(.75,.75,.75),.88)
    fr=lambda p:caja(p,(0,(Y0+Y1)/2,0),(W-.02,(Y1-Y0)/2,Z1),.025)
    for s in(1,-1): cristal(v,'cristal',fr,'x',(-.80,1.64),(1.59,2.59),esc,3,desde=1.5,sentido=s); cristal(v,'cristal',fr,'x',(-1.72,-.92),(1.23,2.63),pue,3,desde=1.5,sentido=s)
    # Paquita, en el mostrador, mirando hacia atrás a la puerta
    J=dict(pel=(-.20,1.74,-1.24),pec=(-.20,2.04,-1.23),cue=(-.20,2.23,-1.25),mira=(0,-.05,-1),ho=[(-.385,2.17,-1.23),(-.015,2.17,-1.23)],co=[(-.47,1.93,-1.30),(.07,1.93,-1.30)],mu=[(-.38,1.84,-1.52),(-.02,1.84,-1.52)],ca=[(-.29,1.72,-1.24),(-.11,1.72,-1.24)],ro=[(-.29,1.30,-1.26),(-.11,1.30,-1.26)],to=[(-.29,1.27,-1.24),(-.11,1.27,-1.24)],pie=[(0,0,-1),(0,0,-1)],man=[((.2,-.1,-1),(0,-1,0),.4,.10),((-.2,-.1,-1),(0,-1,0),.4,.10)])
    ca=Cara(.92,(214,164,134),(206,204,200),mujer=.6,sonrisa=.8,labios=(176,60,60)); h=Persona(J,ca,(-.20,2.385,-1.275),(0,-.06,-1),(0,1,0),1.08,.8,.6); A=Ropa(); FL=C(150,70,120)
    def bata(p,f): d=u(h.tronco(p,.020),h.cadera(p,.03),.06); return u(u(d,h.manga(p,0,1.3,.018),.03),h.manga(p,1,1.3,.018),.03)-(caida(p,.006,24,3) if f else 0)
    def p_bata(p,n): c,g=tela(p,n,FL,5); q=np.stack([rep(p[...,0],.05),rep(p[...,1],.05)],-1); c,g=mezcla(c,g,np.hypot(q[...,0],q[...,1])<.012,C(246,226,236)); de=(p[...,2]<-1.25)&(np.abs(p[...,0]+.20)<.15)&(p[...,1]<2.14); return mezcla(c,g,de,C(240,238,230))
    def ma(p,f): return np.minimum(*[u(h.mano(p,k),caps(p,J['co'][k],J['mu'][k],.040,.028),.014) for k in(0,1)])
    A.pon(bata,p_bata).pon(ma,h.piel); v.pon('caja',A.campo(False),(-.62,1.36,-1.70),(.22,2.34,-1.04),.0115,2400,A.pinta,A.campo(),.6,ao=.06)
    mono=lambda q,f=True:np.minimum(bola(q,(0,.115,-.070),.055),9.)-(.002*np.sin(q[...,1]*400) if f else 0)
    h.pon_cabeza(v,'cabeza',3000,1.1,mas=[(mono,lambda q,n:lleno(q,C(200,198,194),.2))])
    o=lambda c:(lambda q:q+np.array(c)*E); H=camino(RU,TR.N)[0]
    def zap(s,k): a=H[k]; t=H[(k+1)%TR.N]-H[k-1]; t/=np.linalg.norm(t); z=np.array([0,t[1],t[0]]); y=np.array([0,-t[0],t[1]]); y=y if y@np.array([0,a[1]-.55,a[0]])>0 else -y; R=np.stack([np.cross(y,z),y,z]); return lambda q:q@R+np.array([s*TR.X,a[1],a[0]])*E
    v.guarda(lejos=4200,poses={'canon':o((0,VC[1],1.92)),'cabeza':o((-.20,2.385,-1.275)),'zapata':[zap(s,k) for s in(1,-1) for k in range(TR.N)]})
