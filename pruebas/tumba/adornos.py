#!/usr/bin/env python3
"""Adornos de los muretes de la tumba (diseño propio): columna con su rueda de oro, guardián de piedra con el volante de escudo y biombo calado. 1 = 10 m"""
import sys,os; AQ=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,os.path.join(AQ,'../real')); sys.path.insert(0,AQ)
from comun import *
import coloso
from torre import PIE,RO,OR,AZ,TE,HU,acaba
def pilar(p,f=True):
    x,y,z=p[...,0],p[...,1],p[...,2]; c=np.hypot(x,z); b=np.arctan2(z,x); d=caja(p,(0,.03,0),(.085,.03,.085),.008); d=np.minimum(d,caja2(c,y-.08,.072,.024,.018))
    fu=it(y,[.0,.09,.16,.50,.56],[.058,.058,.066,.050,.049]); fu=fu*(.92+.10*np.sqrt(np.abs(np.sin(b*4)))) if f else fu; d=np.minimum(d,np.maximum((c-fu)*.8,np.maximum(.05-y,y-.57)))
    d=np.minimum(d,caja2(c,y-.55,.057,.010,.006)); ca=it(y,[.55,.60,.66,.70,.71],[.049,.060,.082,.112,.106]); d=np.minimum(d,np.maximum((c-ca)*.6,np.maximum(.55-y,y-.71))); d=np.minimum(d,caja(p,(0,.725,0),(.070,.020,.070),.006))
    d=np.minimum(d,toro(p,(0,.85,0),(0,0,1),.082,.016)); d=np.minimum(d,elip(p,(0,.85,0),(.028,.028,.026))); d=np.minimum(d,caja(p,(0,.755,0),(.030,.018,.022),.004))
    for k in range(3): t=k*math.pi/3+.5; v=(math.cos(t)*.08,math.sin(t)*.08); d=np.minimum(d,cil(p,(-v[0],.85-v[1],0),(v[0],.85+v[1],0),.009))
    return d
def p_pilar(p,n):
    x,y,z=p[...,0],p[...,1],p[...,2]; c=np.hypot(x,z); b=np.arctan2(z,x); o,g=lleno(p,PIE,.05); k=ss(.28,.44,fbm(p,14,21))*.9
    def P(m,q): nonlocal o,g; o,g=mezcla(o,g,m*k,q)
    fu=(c<.075)&(y>.12)&(y<.54); P(fu&(y<.23),HU); P(fu&(y<.23)&(np.abs(((b*4/math.pi)%1)-.5)*.2>(.23-y)*.95),TE); P(fu&(y>.23)&(y<.265),RO); P(fu&(y>.265),OR*.92); s=((b/math.tau*6+.5)%1-.5); t=((y-.265)/.055)%1; P(fu&(y>.265)&(np.abs(s)*2+np.abs(t-.5)*2<.7),AZ); P((y>.54)&(y<.565),OR); cp=(y>.565)&(y<.711); P(cp,TE); P(cp&(np.cos(b*8)<-.3),RO); P(cp&(y>.685),OR); P((y>.711)&(y<.75),AZ)
    o,g=mezcla(o,g,(y>.75)*.95,OR*1.1); return acaba(p,n,o,g)
def guarda(p,f=True):
    q=esp(p); y=p[...,1]; z=p[...,2]; d=caja(p,(0,.035,0),(.125,.035,.095),.008); ab=u(caps(q,(.045,.10,.0),(.040,.36,-.01),.062,.060),caps(q,(.0,.34,-.01),(.0,.50,-.015),.085,.090),.04); ab=np.maximum(ab,.06-y); d=np.minimum(d,ab)
    d=u(d,elip(q,(.055,.545,-.015),(.085,.055,.062)),.03); br=u(caps(q,(.130,.55,-.015),(.140,.43,.03),.034,.028),caps(q,(.140,.43,.03),(.098,.41,.105),.028,.022),.015); d=u(d,br,.01); d=np.minimum(d,elip(q,(.05,.085,.075),(.036,.026,.05)))
    d=np.minimum(d,toro(p,(0,.36,.115),(0,0,1),.115,.016)); d=np.minimum(d,np.maximum(np.hypot(p[...,0],y-.36)-.115,np.abs(z-.105)-.010)); d=np.minimum(d,elip(p,(0,.36,.118),(.034,.034,.024)))
    for k in range(3): t=k*math.pi/3+.52; v=(math.cos(t)*.11,math.sin(t)*.11); d=np.minimum(d,cil(p,(-v[0],.36-v[1],.116),(v[0],.36+v[1],.116),.011))
    w=np.stack([p[...,0]/.52,(y-.705)/.52+1.6,(z+.01)/.52-.12],-1); return np.minimum(d,coloso.cabeza(w,f)*.52*.9)
def p_guarda(p,n):
    y,z=p[...,1],p[...,2]; w=np.stack([p[...,0]/.52,(y-.705)/.52+1.6,(z+.01)/.52-.12],-1); o,g=lleno(p,PIE,.05); k=ss(.28,.44,fbm(p,14,31))*.88
    def P(m,q): nonlocal o,g; o,g=mezcla(o,g,m*k,q)
    r=np.hypot(p[...,0],y-.36); es=z>.085; P(es&(r<.135),HU); P(es&(r<.10)&(np.sin(np.arctan2(y-.36,p[...,0])*6+.0)>0),TE); P(es&(np.abs(r-.115)<.018)&(z>.10),RO); P(es&(r<.036),OR); P((y>.07)&(y<.30)&~(es&(r<.135))&(np.sin(y*150)>.55),AZ); P((y>.50)&(y<.60)&(np.sin(y*170)>0),OR); P((y<.071),RO*.9)
    c2,_=coloso.p_cab(w,n); o,g=acaba(p,n,o,g); return np.where((coloso.cabeza(w,True)*.52*.9<.006)[...,None],c2,o),g
def biombo(p,f=True):
    x=p[...,0]; y=p[...,1]; s=np.clip(np.round(x/.30),-1,1); lx=x-s*.30; zz=p[...,2]-np.where(s==0,0,-s*0)-(np.abs(x)-.15)*.18*(np.abs(x)>.15); alto=np.where(s==0,.62,.54); d=caja2(np.abs(lx)*0+lx,y-alto/2,.147,alto/2,.012); cu=np.hypot(lx,(y-(alto-.10))*1.0)
    d=np.maximum(np.where(y>alto-.10,np.maximum(d,cu-.150),d),np.abs(zz)-.026); m=np.minimum(.147-np.abs(lx),np.minimum(y-.0,np.where(y>alto-.10,.150-cu,.2)))
    yc=y-(alto-.165); r=np.hypot(lx,yc); a=ang(np.arctan2(yc,lx),8); ru=np.maximum(np.maximum(r-.088,.026-r),-(np.abs(np.sin(a))*r-.008)); d=np.maximum(d,-np.maximum(ru,.012-np.abs(zz)))          # rueda hundida
    gx=(lx+.21)%.070-.035; gy=(y-.055)%.070-.035; ce=np.maximum(np.abs(gx)+np.abs(gy)-.027,np.maximum(np.abs(lx)-.105,np.maximum(.055-y,y-(alto-.30)))); d=np.maximum(d,-np.maximum(ce,.013-np.abs(zz)))          # celosía, hundida pero sin calar (calada son mil triángulos más)
    d=np.minimum(d,np.maximum(np.abs(r-.098)-.010,np.abs(zz)-.036)); ps=np.abs(np.abs(x)-.15); d=np.minimum(d,np.minimum(np.maximum(np.hypot(ps,p[...,2])-.030,np.maximum(-y,y-.60)),elip(np.stack([ps,y,p[...,2]],-1),(0,.625,0),(.034,.040,.034)))); d=np.minimum(d,caja(p,(0,.018,.022),(.455,.018,.07),.006)); return d+(.006*(fbm(p,16,5)-.5) if f else 0)
def p_biombo(p,n):
    x=p[...,0]; y=p[...,1]; s=np.clip(np.round(x/.30),-1,1); lx=x-s*.30; alto=np.where(s==0,.62,.54); yc=y-(alto-.165); r=np.hypot(lx,yc); o,g=lleno(p,PIE,.05); k=ss(.28,.44,fbm(p,14,41))*.88
    def P(m,q): nonlocal o,g; o,g=mezcla(o,g,m*k,q)
    P((r<.088),OR); ra=(r<.086)&(r>.028)&(np.abs(np.sin(ang(np.arctan2(yc,lx),8)))*r>.009); o,g=mezcla(o,g,ra*.9,C(30,34,48)); P(np.abs(r-.098)<.013,RO); P((r>.112)&(yc>-.02),AZ); P((y>.05)&(y<alto-.29)&(np.abs(lx)<.108),TE*1.05); gx=(lx+.21)%.070-.035; gy=(y-.055)%.070-.035; hu=(np.abs(gx)+np.abs(gy)<.028)&(np.abs(lx)<.106)&(y>.054)&(y<alto-.299); o,g=mezcla(o,g,hu*.9,C(24,30,44)); P((np.abs(y-(alto-.283))<.012),OR); P((np.abs(np.abs(x)-.15)<.034)&(np.sin(y*70)>0),HU); P((np.abs(np.abs(x)-.15)<.034)&(y>.59),OR); P(y<.037,RO*.9); return acaba(p,n,o,g)
if __name__=='__main__':
    v=Vehiculo('adornos',1.,1024); z=lambda f:(lambda p:f(p,False))
    v.pon('pilar',z(pilar),(-.13,-.01,-.13),(.13,.96,.13),.0075,300,p_pilar,pilar,1.,ao=.06); v.pon('guarda',z(guarda),(-.19,-.01,-.13),(.19,1.02,.16),.0075,480,p_guarda,guarda,1.25,ao=.06); v.pon('biombo',z(biombo),(-.48,-.01,-.11),(.48,.68,.11),.0062,560,p_biombo,biombo,.9,ao=.05); v.guarda(600)
    R=RAIZ+'/texturas/'; c=cv2.imread(R+'r_adornos_c.png',-1).astype(F)/255; n=cv2.imread(R+'r_adornos_n.png',-1).astype(F)/255; N=n[...,:3][...,::-1]*2-1; ao=.28+.72*n[...,3]; L=lambda *a:np.array(a,F)/np.linalg.norm(a)
    l=np.clip(N@L(.5,-.05,1),0,1)[...,None]*C(255,196,120)[::-1]*1.0+np.clip(N@L(-.5,.1,-1),0,1)[...,None]*C(255,170,96)[::-1]*.75+np.clip(N[...,1]*.5+.5,0,1)[...,None]*C(170,180,216)[::-1]*.42+.16
    cv2.imwrite(R+'tu_adornos.png',np.clip(c[...,:3]*l*(ao**1.1)[...,None]*255,0,255).astype(np.uint8)); os.remove(R+'r_adornos_c.png'); os.remove(R+'r_adornos_n.png')
