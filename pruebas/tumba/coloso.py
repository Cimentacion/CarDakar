#!/usr/bin/env python3
"""El coloso de la tumba (diseño propio): un piloto de piedra sentado en su trono, con gafas, casco de rayas y el volante sobre las rodillas. 1 = 10 m"""
import sys,os; sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'../real'))
from comun import *
PIE=C(186,150,108)
def cuerpo(p,f=True):
    x=np.abs(p[...,0]); q=np.stack([x,p[...,1],p[...,2]],-1); y,z=p[...,1],p[...,2]
    d=caja(q,(0,.09,.10),(.50,.09,.62),.02); d=np.minimum(d,caja(q,(0,.46,-.26),(.42,.30,.22),.02)); d=np.minimum(d,caja(q,(0,.86,-.43),(.38,.36,.06),.03))          # peana, trono y respaldo
    pi=u(caps(q,(.17,.72,.02),(.17,.72,.44),.125,.115),caps(q,(.17,.70,.46),(.17,.24,.47),.110,.085),.05); pi=np.minimum(pi,caja(q,(.17,.235,.56),(.085,.05,.16),.035)); d=u(d,pi,.02)
    d=np.minimum(d,caja2(np.abs(x),0*x,.0,.0,.0)*0+caja(q,(0,.66,.20),(.27,.13,.32),.05))
    to=u(elip(q,(0,1.02,-.16),(.22,.30,.16)),elip(q,(0,1.22,-.15),(.33,.15,.155)),.08); d=u(d,to,.04)
    br=u(caps(q,(.345,1.24,-.15),(.39,.93,-.06),.092,.075),caps(q,(.39,.93,-.06),(.225,.885,.33),.075,.055),.03); d=u(d,br,.035); d=u(d,elip(q,(.215,.89,.37),(.055,.05,.07)),.02)
    d=np.minimum(d,toro(p,(0,.90,.37),(0,1,.42),.215,.030)); d=np.minimum(d,cil(q,(0,.90,.37),(.20,.90,.37),.022)); d=np.minimum(d,cil(p,(0,.70,.28),(0,.90,.37),.035)); d=np.minimum(d,elip(p,(0,.905,.372),(.06,.035,.06)))
    if f:
        d=np.where((z<.0)&(y>.20)&(y<.74)&(x>.36),surco(d,np.minimum(np.abs(y-.26),np.minimum(np.abs(y-.70),np.minimum(np.abs(z+.44),np.abs(z+.08)))),.012,.014),d)
        d=np.where((y>.55)&(y<.86)&(z>-.05)&(x<.28),d+.010*(np.sin(p[...,0]*115)*.5+.5),d); co=np.hypot(p[...,0],y-1.30); d=np.where((co<.30)&(co>.13)&(z>-.12),d-.012*(np.sin(co*150)>0),d)
        d=d+.016*(fbm(p,7,3)-.5)+.05*ss(.63,.72,fbm(p,2.6,11))
    return d
def cabeza(p,f=True):
    q=p-V(0,1.60,-.12); x=np.abs(q[...,0]); r=np.stack([x,q[...,1],q[...,2]],-1); y,z=q[...,1],q[...,2]
    d=u(elip(r,(0,.01,0),(.142,.185,.155)),caps(r,(0,-.30,-.02),(0,-.08,-.01),.105,.09),.04); d=u(d,elip(r,(0,-.02,.158),(.030,.055,.032)),.02); d=u(d,elip(r,(0,-.095,.128),(.052,.014,.026)),.01); d=u(d,caps(r,(0,-.165,.10),(0,-.32,.13),.030,.022),.01)
    cas=np.maximum(elip(r,(0,.045,-.03),(.205,.205,.20)),-(z-.055+.0*y)-0+(y<-9)*0); cas=np.maximum(elip(r,(0,.045,-.03),(.205,.205,.20)),np.minimum(z-.075,.07-y)); al=caja(r,(.175,-.17,-.02),(.055,.20,.085),.03); d=np.minimum(d,np.minimum(cas,al))
    ga=np.minimum(cil(r,(.066,.035,.10),(.066,.035,.188),.058,.01),toro(r,(0,.035,-.02),(0,1,0),.187,.018)); d=np.minimum(d,ga)
    d=np.minimum(d,toro(p,(0,1.98,-.12),(0,0,1),.150,.026)); d=np.minimum(d,elip(p,(0,1.98,-.12),(.045,.045,.045)))          # la rueda de la corona
    for k in range(3): a=k*math.pi/3; v=(math.cos(a)*.15,math.sin(a)*.15); d=np.minimum(d,cil(p,(-v[0],1.98-v[1],-.12),(v[0],1.98+v[1],-.12),.014))
    if f:
        d=np.where((al<.02)|((y>.08)&(cas<.02)),d-.011*(np.sin(np.where(al<.02,y*95,(y+z*.6)*85))>0),d); d=np.where((np.hypot(x-.066,y-.035)<.040)&(z>.17),d+.02,d); d=d+.012*(fbm(p,8,5)-.5)
    return d
def pinta(p,n):
    c,g=lleno(p,PIE,.05); a=fbm(p,4,3); c=c*(.66+.50*a+.22*fbm(p,26,6))[...,None]; h=np.abs(((p[...,1]*1.0)%.24)-.12)>.115; c,g=mezcla(c,g,h*.45,C(80,60,44)); c,g=mezcla(c,g,ss(.55,.75,fbm(p*V(3,.5,3),3,9))*.35,C(96,72,52)); c,g=mezcla(c,g,ss(.35,.95,n[...,1])*.45,C(214,176,120)); return c,g
def p_cab(p,n):
    c,g=pinta(p,n); q=p-V(0,1.60,-.12); x,y,z=np.abs(q[...,0]),q[...,1],q[...,2]; k=ss(.38,.55,fbm(p,6,21)); ca=((lon(q/V(.205,.205,.20))>.93)&(y>.06)&(y<.26))|((x>.115)&(y<.05)&(y>-.38)&(z<.075)); s=np.sin(np.where(x>.12,y*95,(y+z*.6)*85))>0
    c,g=mezcla(c,g,(ca&s)*k*.75,C(36,84,140)); c,g=mezcla(c,g,(ca&~s)*k*.7,C(214,160,60)); c,g=mezcla(c,g,(y>.27)*k*.7,C(206,150,56)); return c,g
if __name__=='__main__':
    v=Vehiculo('coloso',1.,1024); f0=lambda f:(lambda p:f(p,False)); amb=lambda p:np.minimum(cuerpo(p,False),cabeza(p,False))
    v.pon('todo',f0(cuerpo),(-.56,-.02,-.56),(.56,1.45,.80),.022,1350,pinta,cuerpo,.72,sombra=amb,ao=.30); v.pon('todo',f0(cabeza),(-.27,1.22,-.36),(.27,2.18,.10),.013,900,p_cab,cabeza,1.15,sombra=amb,ao=.22)
    v.guarda(1200)
    # la luz, dentro: antorchas desde abajo y delante, y un poco del azul de arriba
    R=RAIZ+'/texturas/'; c=cv2.imread(R+'r_coloso_c.png',-1).astype(F)/255; n=cv2.imread(R+'r_coloso_n.png',-1).astype(F)/255; N=n[...,:3][...,::-1]*2-1; ao=n[...,3]; L=lambda *a:np.array(a,F)/np.linalg.norm(a)
    w=np.clip(N@L(.25,-.25,1),0,1)[...,None]*C(255,186,104)[::-1]*1.25+np.clip(N@L(-.7,.1,.5),0,1)[...,None]*C(255,150,80)[::-1]*.35+(np.clip(N[...,1]*.5+.5,0,1))[...,None]*C(150,170,220)[::-1]*.42+.10
    cv2.imwrite(R+'tu_coloso.png',np.clip(c[...,:3]*w*(ao**1.2)[...,None]*255,0,255).astype(np.uint8)); os.remove(R+'r_coloso_c.png'); os.remove(R+'r_coloso_n.png')
