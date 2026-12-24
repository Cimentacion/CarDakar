"""Camión de ganado de verdad: cabina plana de los 80 con churretes, caja de aluminio de dos pisos con sus rejillas, y rampa detrás. Medidas del juego (metros)"""
from comun import *
BL=C(206,200,184); ALU=(176,176,172); Z0,Z1,JX=1.30,-3.54,1.10; P1,P2=1.00,2.12; YT=3.24; TR=(Z0-Z1-.02)/5
CERDOS=[(0,0,1),(0,1,-1),(0,2,1),(0,3,-1),(0,4,1),(1,0,-1),(1,1,1),(1,2,-1),(1,3,1),(1,4,-1)]
# ------------------------------------------------ cabina
def zf(y): return it(y,[.5,.95,1.75,1.90,2.75,3.0],[3.80,3.82,3.80,3.77,3.52,3.40])
def cab(p):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; f=zf(y); w=1.10-.05*ss(1.8,2.9,y); d=caja2(x,z-(f+1.62)/2,w,(f-1.62)/2,.13); return y_(y_(d,y-(2.92-.03*(x/1.1)**2),.09),.62-y,.03)
def pb(x,y): return poli(np.abs(x),y,[(0,1.92),(.93,1.92),(.90,2.66),(0,2.66)],.045)
def vl(z,y): return poli(z,y,[(2.34,1.88),(3.42,1.88),(3.30,2.58),(2.34,2.58)],.04)
def puerta(z,y): return poli(z,y,[(2.26,1.02),(3.02,1.02),(3.50,1.50),(3.54,1.80),(3.38,2.66),(2.26,2.66)],.03)
ZR=3.0
def cabina(p,f=True):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; c=cab(p); d=np.maximum(c,-(c+.035)); la=(x>.93)&(z<3.5); de=(z>3.2)&(x<1.0); d=res(d,np.where(la,vl(z,y),9.),.006); d=res(d,np.where(de,pb(x,y),9.),.006); r=np.sqrt((y-.52)**2+(z-ZR)**2); d=res(d,np.maximum(r-.62,.52-x),.01)
    if f:
        g=np.where(la,np.abs(vl(z,y)),np.where(de,np.abs(pb(x,y)),9.)); k=c>-.02; d=np.where(k,d-.012*ss(.034,.022,g),d); d=np.where(k&(x>.8),surco(d,puerta(z,y),.010,.012),d); d=np.where(k&(x>.5),bulto(d,r-.655,.030,.016),d); d=np.where(k&(x>.9),bulto(d,np.abs(y-1.72),.012,.007),d)
        # calandra hundida con lamas
        ca=caja2(p[...,0],y-1.40,.66,.24,.03); la_=np.abs(rep(y-1.40,.078)); d=np.where((z>3.4)&k,d+.030*ss(.004,-.010,ca)*ss(.020,.030,la_),d); d=np.where((z>3.4)&k,bulto(d,ca,.014,.008),d); d=np.where((z>3.4)&k,surco(d,np.minimum(np.abs(y-1.80),9.),.008,.008),d)
        e=esp(p); d=u(d,caja(e,(1.105,1.60,2.42),(.012,.022,.075),.008),.004)
    return d
def pinta_cabina(p,n):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; c,g=chapa(p,n,BL,.75,.42,.40,3,.7,2.0); az=C(38,62,92); b=ss(1.115,1.105,np.where(z>3.45,y,y+.0)); c,g=mezcla(c,g,b,az*(.8+.4*fbm(p,5,2))[...,None],.36); c,g=mezcla(c,g,ss(.012,.008,np.abs(y-1.165)),az,.36); s=ss(.45,.8,fbm(p,7,9)+.5*ss(1.2,.6,y)); c,g=mezcla(c,g,s*.55,C(120,98,72),.08)
    den=cab(p)<-.018; c=np.where(den[...,None],C(96,92,86),c); g=np.where(den,.12,g); la=(x>.93)&(z<3.5); de=(z>3.2)&(x<1.0); k=np.where(la,np.abs(vl(z,y)),np.where(de,np.abs(pb(x,y)),9.)); c,g=mezcla(c,g,ss(.030,.025,k),C(24,24,24),.2); c,g=mezcla(c,g,(x>.8)*ss(.009,.004,np.abs(puerta(z,y))),C(28,26,24),.05)
    ca=caja2(p[...,0],y-1.40,.66,.24,.03); c,g=mezcla(c,g,(z>3.4)*ss(.008,.002,ca),C(34,34,34),.28); c,g=mezcla(c,g,(z>3.4)&(ca<0)&(np.abs(rep(y-1.40,.078))<.022),C(84,84,82),.42); c,g=mezcla(c,g,(z>3.4)*rotulo(p[...,0],y,'ROSALES',.090,0,1.735)*.9,C(30,44,70),.4)
    rx=np.where(p[...,0]>0,-z,z); sg=np.where(p[...,0]>0,-1,1); c,g=mezcla(c,g,la*rotulo(rx,y,'GANADOS ROSALES',.070,sg*2.72,1.54),C(30,44,70),.3); c,g=mezcla(c,g,la*rotulo(rx,y,'E HIJOS',.055,sg*2.72,1.44),C(30,44,70),.3); return mezcla(c,g,caja(esp(p),(1.105,1.60,2.42),(.013,.023,.076),.008)<.002,C(26,26,26),.3)
def frente(p,f=True):
    """parachoques, faros, estribos, visera, retrovisores"""
    e=esp(p); x=e[...,0];y=p[...,1];z=p[...,2]; d=caja(p,(0,.80,3.80),(1.11,.17,.10),.04); d=res(d,caja(p,(0,.80,3.92),(.30,.07,.06),.01),.006); d=np.minimum(d,caja(e,(.82,.82,3.885),(.19,.095,.03),.015)); d=np.minimum(d,caja(e,(.92,1.06,3.82),(.13,.05,.03),.012))
    d=np.minimum(d,caja(gira(p,'x',.35,(0,2.74,3.62)),(0,2.74,3.62),(1.02,.085,.012),.01)); 
    for yy,zz in((.58,2.18),(.84,2.20)): d=np.minimum(d,caja(e,(1.02,yy,zz),(.10,.018,.20),.008))
    d=np.minimum(d,caja(e,(1.00,.72,2.16),(.05,.22,.18),.02)); 
    return np.minimum(d,caja(e,(1.31,2.24,3.52),(.115,.24,.045),.03))
def pinta_fre(p,n):
    c,g=lleno(p,C(46,46,46),.26); e=esp(p); x=e[...,0];y=p[...,1];z=p[...,2]; s=ss(.45,.7,fbm(p,6,3)); c,g=mezcla(c,g,s*.6,C(118,98,74),.06); f=(np.abs(x-.82)<.185)&(np.abs(y-.82)<.09)&(z>3.90); k=.5+.5*np.sin(p[...,0]*300); l=(.60+.10*k+.22*np.exp(-((x-.76)/.07)**2))[...,None]*V(1,.99,.94); am=x>.93; l=np.where(am[...,None],C(222,120,24)*(.8+.3*k)[...,None],l); c=np.where(f[...,None],l,c); g=np.where(f,.48,g); c,g=mezcla(c,g,(np.abs(x-.92)<.125)&(np.abs(y-1.06)<.045)&(z>3.84),C(224,120,24),.46)
    m=(np.abs(x-1.31)<.10)&(np.abs(y-2.24)<.22)&(z<3.478); c,g=mezcla(c,g,m,C(186,196,202),.95); pl=(np.abs(x)<.27)&(np.abs(y-.80)<.058)&(z>3.84)&(z<3.90); c,g=mezcla(c,g,pl,C(224,222,210),.25); return mezcla(c,g,pl*rotulo(p[...,0],y,'GR 4417 C',.075,0,.80),C(20,20,22),.2)
# ------------------------------------------------ caja de aluminio
def zt(t): return Z0-.01-TR*(t+.5)
def hueco(z,y,l):
    """ventana por donde asoma cada cerdo de ese lado"""
    d=9.
    for q,t,s in CERDOS: d=np.minimum(d,np.where(l==s,caja2(z-zt(t),y-(P1 if q==0 else P2)-.645,.27,.205,.06),9.))
    return d
def yrel(y): return np.where(y<P2-.10,y-P1,y-P2)
def ranuras(z,y):
    """rejillas de ventilación entre tablas, menos en los postes"""
    r=yrel(y); t=np.abs(rep(z-zt(0),TR)); s=np.minimum(np.minimum(np.abs(r-.40),np.abs(r-.60)),np.abs(r-.80))-.036; return np.maximum(s,t-TR/2+.085)
def lado(p,f=True):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; l=np.where(p[...,0]>0,1,-1); b=np.maximum(np.maximum(np.abs(x-JX+.018)-.018,np.abs(y-(P1+YT)/2+.04)-(YT-P1)/2-.10),np.abs(z-(Z0+Z1)/2)-(Z0-Z1)/2); h=hueco(z,y,l); d=res(b,np.maximum(ranuras(z,y),-h+.04),.005); d=res(d,h,.006)
    t=np.abs(rep(z-zt(0)+TR/2,TR)); d=np.minimum(d,np.maximum(np.maximum(np.abs(x-JX-.012)-.022,t-.038),np.maximum(np.abs(y-(P1+YT)/2+.04)-(YT-P1)/2-.10,np.abs(z-(Z0+Z1)/2)-(Z0-Z1)/2-.02)))
    if f: r=yrel(y); a=np.abs(rep(r-.10,.10)); d=np.where((x>JX-.01)&(ranuras(z,y)>.012)&(h>.05)&(t>.045),surco(d,a,.007,.006),d); d=np.where((x>JX-.005),d-.012*ss(.036,.026,np.abs(h-.018)),d)
    return d
def mugre(p,x,y,z,l):
    """lo que chorrea de las rejillas"""
    r=yrel(y); ch=ss(.44,.80,fbm(np.stack([p[...,0]*2,y*.55,z*11],-1),1.,5)); return np.clip(ch*(ss(.42,.18,r)+.45*ss(.62,.42,r))+.5*ss(.48,.85,fbm(p,4,2)),0,1)
def pinta_lado(p,n):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; l=np.where(p[...,0]>0,1,-1); c,g=metal(p,n,ALU,.70,3,.25); c=c*(.80+.22*fbm(p*V(1,.5,.12),30,6,2))[...,None]; c,g=mezcla(c,g,mugre(p,x,y,z,l)*.62,C(92,72,52),.10); den=x<JX-.022; c,g=mezcla(c,g,den*.8,C(74,58,42),.06); az=C(38,62,92); ba=(np.abs(y-3.17)<.055)|(np.abs(y-2.02)<.05); c,g=mezcla(c,g,ba*(x>JX-.012)*.92,az*(.8+.4*fbm(p,5,2))[...,None],.36)
    rx=np.where(p[...,0]>0,-z,z); s=np.where(p[...,0]>0,-1,1); c,g=mezcla(c,g,(x>JX-.01)*rotulo(rx,y,'TRANSPORTE DE ANIMALES VIVOS',.066,s*-1.12,2.02),C(226,222,208),.3); return mezcla(c,g,(x>JX-.01)*rotulo(rx,y,'GANADOS ROSALES E HIJOS',.078,s*-1.12,3.17),C(226,222,208),.3)
def resto(p,f=True):
    """suelos, tabiques, techo de chapa, puerta trasera"""
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; zc=(Z0+Z1)/2; hz=(Z0-Z1)/2; d=caja(p,(0,P1-.07,zc),(JX-.03,.06,hz-.02),.006); d=np.minimum(d,caja(p,(0,P2-.06,zc),(JX-.03,.045,hz-.02),.006)); d=np.minimum(d,caja(p,(0,2.08,Z0-.03),(JX,1.16,.028),.01)); r=y-(YT+.03+.10*np.sqrt(np.clip(1-(x/1.2)**2,0,1)))
    t=np.maximum(np.maximum(np.abs(r)-.016,x-JX-.035),np.abs(z-zc)-hz-.03); t=t-(.010*np.cos(z*math.tau/.16) if f else 0); d=np.minimum(d,t); d=np.minimum(d,np.maximum(np.maximum(r,YT-.06-y),np.maximum(x-JX,np.minimum(np.abs(z-Z0+.02),np.abs(z-Z1-.02))-.02)))
    d=np.minimum(d,caja(p,(0,1.555,Z1-.022),(JX-.03,.60,.028),.008)); 
    for k in range(6): d=np.minimum(d,caja(p,(0,1.06+k*.19,Z1-.060),(JX-.09,.018,.018),.006))
    for s in(-1,1): d=np.minimum(d,caja(p,(s*(JX-.05),2.08,Z1-.03),(.05,1.16,.05),.01)); d=np.minimum(d,cil(p,(s*(JX-.12),1.05,Z1-.09),(s*(JX-.12),1.85,Z1-.09),.030,.008))
    d=np.minimum(d,caja(p,(0,3.17,Z1-.02),(JX-.03,.07,.035),.01)); 
    for zz in(.55,-1.12,-2.80): d=np.minimum(d,cil(p,(0,3.30,zz),(0,3.44,zz),.12,.01)); d=np.minimum(d,elip(p,(0,3.45,zz),(.20,.06,.20)))
    return d
def pinta_resto(p,n):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; c,g=metal(p,n,ALU,.68,5,.3); s=ss(.42,.85,fbm(p,4,2)); c,g=mezcla(c,g,s*.55,C(92,72,50),.08); de=(y<3.15)&(z<Z0-.06)&(z>Z1+.02); pj=C(176,140,78)*(.55+.7*fbm(p*V(7,7,2),4,3))[...,None]; c=np.where(de[...,None],pj,c); g=np.where(de,.05,g); az=C(38,62,92); c,g=mezcla(c,g,(z<Z1+.02)&(np.abs(y-3.17)<.075),az,.36); return mezcla(c,g,((z<Z1+.0)&(y<2.2))*(ss(.5,.7,fbm(p*V(5,.7,5),1.6,8))),C(82,62,42),.07)
def rejas(p,f=True):
    d=9.
    for k in range(9): d=np.minimum(d,cil(p,(-.92+k*.23,2.16,Z1-.01),(-.92+k*.23,3.12,Z1-.01),.016))
    for y in(2.45,2.80): d=np.minimum(d,cil(p,(-1.02,y,Z1-.01),(1.02,y,Z1-.01),.018))
    # paja que asoma por los cantos
    return d
def bajos(p,f=True):
    e=esp(p); x=e[...,0]; d=caja(e,(.42,.80,.0),(.055,.12,3.55),.01); d=np.minimum(d,caja(p,(0,.62,2.9),(.55,.22,.55),.04)); 
    for z in(1.0,.1,-.9,-2.1,-3.3): d=np.minimum(d,caja(p,(0,.86,z),(1.05,.05,.04),.008))
    d=np.minimum(d,cil(e,(.80,.60,.62),(.80,.60,-.42),.225,.03)); 
    for z in(.42,-.22): d=np.minimum(d,cil(e,(.80,.60,z+.02),(.80,.60,z-.02),.236,.006))
    for y in(.44,.64): d=np.minimum(d,caja(e,(1.06,y,-.05),(.014,.045,.85),.008)) if False else d
    # aletas de los ejes de atrás
    r=9.
    for zz in(-1.55,-2.68): q=np.sqrt((p[...,1]-.50)**2+(p[...,2]-zz)**2); r=np.minimum(r,np.maximum(np.maximum(np.abs(q-.565)-.012,np.abs(x-.88)-.20),.62-p[...,1]))
    d=np.minimum(d,r); d=np.minimum(d,cil(p,(-1.0,.50,-1.55),(1.0,.50,-1.55),.06)); d=np.minimum(d,cil(p,(-1.0,.50,-2.68),(1.0,.50,-2.68),.06)); d=np.minimum(d,cil(p,(-1.0,.50,3.0),(1.0,.50,3.0),.05)); d=np.minimum(d,caja(e,(.88,.62,-3.34),(.22,.24,.010),.004)); d=np.minimum(d,caja(p,(0,.72,-3.56),(1.04,.075,.04),.01)); d=np.minimum(d,caja(e,(.80,.86,-3.57),(.18,.065,.03),.01)); d=np.minimum(d,cil(p,(.72,.40,2.3),(.72,.40,1.35),.10,.03)); return d
def pinta_ba(p,n):
    c,g=lleno(p,C(48,44,40),.16); a=fbm(p,4,2); c,g=mezcla(c,g,ss(.4,.7,a)*.7,C(112,90,64),.05); e=esp(p); m=metal(p,n,(168,168,164),.76,3,.5); k=(np.sqrt((e[...,0]-.80)**2+(p[...,1]-.60)**2)<.230)&(p[...,2]<.64)&(p[...,2]>-.44)&(e[...,0]>.5); c=np.where(k[...,None],m[0],c); g=np.where(k,m[1],g); t=(np.abs(e[...,0]-.80)<.176)&(np.abs(p[...,1]-.86)<.06)&(p[...,2]<-3.55); co=np.where((e[...,0]>.90)[...,None],C(224,120,24),np.where((e[...,0]>.70)[...,None],C(176,22,18),C(226,226,220))); c=np.where(t[...,None],co,c); return c,np.where(t,.46,g)
def dentro(p,f=True):
    d=caja(p,(0,1.56,3.50),(.92,.18,.16),.05); d=np.minimum(d,caja(esp(p),(.52,1.42,2.35),(.28,.10,.26),.05)); d=np.minimum(d,caja(esp(p),(.52,1.86,2.06),(.27,.36,.06),.05)); q=marco(p,(.52,1.80,3.08),(1,0,0),(0,.75,-.66)); d=np.minimum(d,toro(q,(0,0,0),(0,1,0) if False else (0,0,1),.24,.018)); d=np.minimum(d,caps(p,(.52,1.80,3.08),(.52,1.52,3.36),.03)); return d
# ------------------------------------------------ el chófer
def chofer(v):
    from persona import Persona,Cara,Ropa,obrero
    J=dict(pel=(.52,1.62,2.38),pec=(.52,1.95,2.36),cue=(.52,2.16,2.39),mira=(0,-.02,1),ho=[(.71,2.09,2.37),(.33,2.09,2.37)],co=[(.80,1.84,2.56),(.24,1.84,2.56)],mu=[(.72,1.90,2.86),(.33,1.90,2.86)],ca=[(.61,1.60,2.44),(.43,1.60,2.44)],ro=[(.64,1.62,2.82),(.40,1.62,2.82)],to=[(.64,1.28,2.92),(.40,1.28,2.92)],pie=[(0,-.05,1),(0,-.05,1)],man=[((-.05,.15,1),(-1,-.2,0),1.4,.03),((.05,.15,1),(1,-.2,0),1.4,.03)])
    from persona import gorra,pinta_gorra
    obrero(v,'caja','caja',J,(.52,2.335,2.42),col=(184,130,102),chal=C(58,66,52),pan=C(62,58,54),caras=2600,peso=.55,cara=Cara(.85,(184,130,102),(92,86,80),barba=.7),sombrero=gorra,pinta_som=lambda q,n:pinta_gorra(C(70,64,52),q,n))
if __name__=='__main__':
    v=Vehiculo('camion_cerdos',1.,1536); f0=lambda f:(lambda p:f(p,False))
    v.pon('caja',f0(cabina),(-1.18,.55,1.54),(1.18,2.98,3.92),.0205,5600,pinta_cabina,cabina,1.0,sombra=f0(cabina),dentro=lambda p:cab(p)<-.02,ao=.12)
    v.pon('caja',f0(frente),(-1.46,.52,1.94),(1.46,2.86,3.98),.0165,1900,pinta_fre,None,.75,ao=.06)
    v.pon('caja',f0(lado),(-1.18,.84,-3.60),(1.18,3.34,1.36),.0205,9000,pinta_lado,lado,.80,ao=.10,dentro=lambda p:np.abs(p[...,0])<JX-.03,pd=.35)
    v.pon('caja',f0(resto),(-1.18,.84,-3.68),(1.18,3.56,1.36),.0235,3000,pinta_resto,resto,.45,ao=.16)
    v.pon('caja',lambda p:caja(p,(0,3.17,Z1-.062),(.62,.070,.010),.006),(-.66,3.08,Z1-.09),(.66,3.26,Z1-.03),.014,60,lambda p,n:mezcla(*lleno(p,C(214,176,44),.3),rotulo(-p[...,0],p[...,1],'ANIMALES VIVOS',.095,0,3.17),C(24,22,20),.2),None,.9,ao=.02)
    v.pon('caja',f0(rejas),(-1.06,2.10,-3.62),(1.06,3.18,-3.48),.012,900,lambda p,n:metal(p,n,ALU,.72,2,.4),None,.5,ao=.03)
    v.pon('caja',f0(bajos),(-1.16,.28,-3.66),(1.16,1.0,3.62),.0235,3200,pinta_ba,None,.42,ao=.12)
    v.pon('caja',f0(dentro),(-.96,1.24,1.90),(.96,2.30,3.70),.022,800,lambda p,n:cuero(p,n,(62,58,54),3),None,.35)
    chofer(v)
    T=lambda pts,r,c=(.08,.08,.08),g=.3,l=6:v.tubo('caja',pts,r,c,g,l)
    for l in(1,-1): T(curva([(l*1.06,2.62,3.36),(l*1.24,2.62,3.48),(l*1.31,2.50,3.52)],4),.014); T(curva([(l*1.09,1.92,3.56),(l*1.24,1.92,3.56),(l*1.31,2.0,3.54)],4),.014); T([(l*1.125,1.86,2.16),(l*1.165,1.86,2.16),(l*1.165,2.62,2.16),(l*1.12,2.62,2.16)],.014,(.7,.7,.7),.8)
    for x in(-.55,.18): T([(x,1.84,3.82),(x+.46,1.94,3.80)],.010); T([(x+.10,1.95,3.80),(x+.52,2.36,3.68)],.010)
    T(curva([(-.98,.95,1.45),(-.98,1.5,1.45),(-.98,3.1,1.45),(-.98,3.36,1.45),(-.98,3.46,1.36)],4),.055,(.62,.58,.54),.7,10)
    # paja que cuelga entre las tablas
    R=np.random.default_rng(3)
    for k in range(70): l=1 if k%2 else -1; y=[P1,P2][k%4//2]+.36+[0,.2][R.integers(2)]; z=Z0-.15-R.random()*4.5; T([(l*(JX-.05),y,z),(l*(JX+.03),y-.01,z+.03*(R.random()-.5)),(l*(JX+.045),y-.05-.07*R.random(),z+.12*(R.random()-.5))],[.004,.004,.002],(.80,.66,.38),.1,3)
    fr=lambda p:cab(p); cristal(v,'cristal',fr,'z',(-.98,.98),(1.87,2.71),pb,10,desde=4.2)
    for l in(1,-1): cristal(v,'cristal',fr,'x',(2.29,3.47),(1.83,2.63),vl,6,desde=1.7,sentido=l)
    v.guarda(lejos=2300)
