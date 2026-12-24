"""El Acorazado: el mismo animal forrado de plancha, con su castillo de madera techado"""
from elefante import *
import elefante as EL
ACE=(150,154,160); MAD=C(128,94,62); YP=3.02; CX,CZ,ZC=.92,1.10,-.22
def remaches(d,g,paso,w=.016,h=.009): return d
def careta(p,f=True):
    """testera: sigue la cabeza, con su hueco para el ojo, la cresta y las orejas fuera"""
    e=esp(p); x,y,z=e[...,0],p[...,1],p[...,2]; b=u(cabeza(p),trompa(p,False),.05); d=np.abs(b-.030)-.014; li=np.maximum(1.44+.30*np.clip(2.35-y,0,1)-z,np.maximum(2.02-y+.0*z,0*x-9.)); d=np.maximum(d,li); d=res(d,np.maximum(lon((e-V(.300,2.500,1.955))*V(1,1.15,.85))-.092,-9.),.012); d=np.maximum(d,-(colmillo(p)-.030))
    d=u(d,np.maximum(np.maximum(np.abs(x)-.022,np.abs(b-.055)-.045),np.maximum(1.60-z,2.10-y)),.02)
    if f:
        for c in(np.abs(y-2.62+.10*(z-1.7))-.0,np.abs(y-2.24)): d=np.where(z>1.50,bulto(d,c,.030,.012),d)
        d=np.where(np.abs(np.abs(y-2.24)-0)<.02,d-.012*ss(.014,.008,np.abs(rep(x,.10))),d); r=np.abs(lon((e-V(.300,2.500,1.955))*V(1,1.15,.85))-.115); d=np.where(x>.12,bulto(d,r,.022,.014),d)
    return d
def lamas(p,f=True):
    """trompa de lamas montadas unas sobre otras"""
    s=s_trompa(p); q=(s*1.9)%1.; b=trompa(p,False); d=np.maximum(np.abs(b-.012-.030*q)-.012,np.maximum(p[...,1]-2.10,.72-p[...,1])); d=np.maximum(d,1.94-p[...,2]); 
    if f: a=np.arctan2(p[...,0],p[...,2]-2.18); d=np.where(np.abs(q-.80)<.16,d-.010*ss(.016,.009,np.hypot(ang(a,14)*.17,(q-.80)*.10)),d)
    return d
FI=[(2.62,1.86,.062),(2.02,1.22,.034)]          # (arriba, abajo, cuánto sale)
def faldon(p,f=True):
    b=tronco_(p); x,y,z=np.abs(p[...,0]),p[...,1],p[...,2]; d=9.
    for i,(a,c,s_) in enumerate(FI):
        w=.40; zz=z+.12+i*.20; t=rep(zz,w); bo=c+.10*(np.abs(t)/(w/2))**2.2; q=np.maximum(np.maximum(np.abs(b-s_)-.013,bo-y),np.maximum(y-a,np.abs(z+.14)-1.10-.12*i)); q=np.maximum(q,.016-np.abs(np.abs(t)-w/2)) if f else q
        if f: q=q-.014*(np.hypot(np.abs(t)-.13,y-c-.42)<.020)-.014*(np.hypot(np.abs(t)-.13,y-c-.17)<.020)-.022*np.sqrt(np.clip(1-((t**2+(y-c-.16)**2)/.055**2),0,1)); q=np.where(np.abs(y-c-.30)<.05,surco(q,y-c-.30,.007,.007),q)
        d=np.minimum(d,q)
    return d
def malla_c(p,f=True):
    """cota de malla que asoma por el cuello y las orejas"""
    b=tronco_(p); x,y,z=np.abs(p[...,0]),p[...,1],p[...,2]; d=np.maximum(np.abs(b-.018)-.010,np.maximum(np.abs(z-1.12)-.30,1.62-y+.25*np.abs(z-1.12)))
    if f: d=d-.007*(np.sin(z*120)*np.sin(y*120)>.1)
    return d
def peto(p,f=True):
    b=u(tronco_(p),cadena(p,[(0,2.25,.85,.50),(0,2.46,1.45,.40)],.08),.05); x,y,z=np.abs(p[...,0]),p[...,1],p[...,2]; c=np.hypot(x*.9,y-1.95); d=np.maximum(np.abs(b-.036)-.014,np.maximum(c-.44,1.02-z)); 
    if f: d=bulto(d,np.where(z>1.,c-.40,9.),.022,.012); d=np.where(z>1.,d-.05*np.sqrt(np.clip(1-(x*x+(y-1.95)**2)/.10**2,0,1)),d)
    return d
def grebas(p,f=True):
    """las de las patas: arriba (hasta la rodilla), rodillera de pincho y caña"""
    e=esp(p); b=patas(p,False); x,y,z=e[...,0],p[...,1],p[...,2]; d=9.
    for zz,x0,yk in((.86,.43,.86),(-.86,.44,1.02)):
        w=np.abs(z-zz)<.45; q=np.maximum(np.abs(b-.022)-.012,np.maximum(y-1.58,yk+.12-y)); t=np.maximum(np.abs(b-.018)-.011,np.maximum(y-yk+.10,.40-y)); q=np.minimum(q,t); r=lon((e-V(x0+.02,yk,zz+.17))*V(1,1,1)); q=np.minimum(q,np.maximum(np.abs(b-.044)-.014,r-.155))
        if f:
            for yy in(1.52,yk+.17,yk-.14,.45,yk+.36): q=bulto(q,y-yy,.018,.009)
        o=V(x0+.01,yk,zz+.26 if zz>0 else zz+.22); q=np.minimum(q,caps(e,tuple(o),tuple(o+V(.03,.01,.17)),.050,.005)); d=np.where(w,np.minimum(d,q),d)
    return d
def armadura(p,f=True): return np.minimum.reduce([careta(p,f),lamas(p,f),peto(p,f),grebas(p,f),faldon(p,f),malla_c(p,f)])
def p_acero(p,n):
    c,g=metal(p,n,ACE,.74,3,.35); a=fbm(p,4,7); c=c*(.62+.62*a)[...,None]; g=np.clip(g-.10*ss(.5,.7,fbm(p,13,4)),.52,1).astype(F); c,g=mezcla(c,g,ss(.66,.80,fbm(p,9,9))*.45,C(84,58,42),.30); c,g=mezcla(c,g,ss(.55,.8,fbm(p*V(10,.7,10),1.,5))*.35,C(58,48,42),.4); m=malla_c(p,True)<.004; c=np.where(m[...,None],c*.62,c)
    la=(faldon(p,True)<.004); y=p[...,1]; t=np.minimum.reduce([np.where(y>c_-.05,np.hypot(rep(p[...,2]+.12+i*.20,.40),y-c_-.16),9.) for i,(a_,c_,s_) in enumerate(FI)]); c,g=mezcla(c,g,la&(t<.055),C(176,116,66),.80); pe=(peto(p,True)<.004)&(np.hypot(p[...,0],y-1.95)<.105); return mezcla(c,g,pe,C(190,124,70),.84)
# ------------------------------------------------ manta, castillo
def manta(p,f=True): b=tronco_(p); x,y,z=np.abs(p[...,0]),p[...,1],p[...,2]; d=np.maximum(np.maximum(np.abs(b-.090)-.014,np.abs(z-ZC)-1.02),2.16+.10*np.abs(np.sin(z*2.6))-y); return d-(.008*np.sin(z*30+fbm(p,2,3)*4)*ss(2.6,2.2,y) if f else 0)
def p_manta(p,n):
    y,z=p[...,1],p[...,2]; c,g=tela(p,n,C(116,100,44),4); a,b=rep(z,.26),rep(y+.13*(np.floor(z/.26+.5)%2),.26); r=np.hypot(a,b); t=np.arctan2(a,b); c,g=mezcla(c,g,np.abs(r-.075-.022*np.cos(t*4))<.012,C(206,176,92),.10); c,g=mezcla(c,g,r<.028,C(136,40,34)); c,g=mezcla(c,g,np.abs(np.abs(a)+np.abs(b)-.155)<.008,C(66,72,42)); bo=y-2.16-.10*np.abs(np.sin(z*2.6)); return mezcla(c,g,(bo<.06),C(150,42,36))
def tablas(p,n,s=0,eje=1,paso=.17,col=MAD):
    q=p*V(*[.12 if k==eje else 1 for k in range(3)]); a=fbm(q,18,s,3); b=fbm(p,2.4,s+2); c,g=lleno(p,col,.12); return c*(.50+.62*a+.30*b)[...,None],g
def castillo(p,f=True):
    x,y,z=np.abs(p[...,0]),p[...,1],p[...,2]-ZC; h=y-YP; d=np.maximum(caja2(x,z,CX+.10,CZ+.10,.02),np.abs(h)-.055); d=np.minimum(d,np.maximum(caja2(x,z,CX-.12,CZ-.12,.02),np.abs(h+.16)-.13)); pa=np.maximum(np.abs(caja2(x,z,CX+.04*h,CZ+.04*h,.01))-.028,np.abs(h-.44)-.40); d=np.minimum(d,pa); d=np.minimum(d,np.maximum(np.abs(caja2(x,z,CX+.05,CZ+.05,.01))-.050,np.minimum(np.abs(h-.86)-.040,np.abs(h-.10)-.045)))
    ex=np.stack([x,h,np.abs(z)],-1); d=np.minimum(d,cadena(ex,[(CX+.02,0,CZ+.02,.052),(CX+.02,1.98,CZ+.02,.044)],.0)); d=np.minimum(d,np.maximum(np.maximum(np.abs(x-CX-.02)-.04,np.abs(z)-.04),np.abs(h-.95)-.95))
    for zz in(-.72,-.24,.24,.72): q=np.stack([x,h,z-zz],-1); d=np.minimum(d,np.maximum(ext(poli(x,h,[(CX-.30,-.30),(CX-.08,-.34),(CX+.14,-.10),(CX+.14,-.04),(CX-.30,-.04)],.02),z-zz,.045,.01),-9.))
    # techo a cuatro aguas bajo, de cañas
    te=h-2.02-.46*(1-np.maximum(x/(CX+.42),np.abs(z)/(CZ+.42))); d=np.minimum(d,np.maximum(np.abs(te)-.045,caja2(x,z,CX+.34,CZ+.34,.03))*.9); d=np.minimum(d,np.maximum(np.abs(caja2(x,z,CX+.02,CZ+.02,.01))-.045,np.abs(h-1.95)-.045))
    if f:
        d=np.where((h>.08)&(h<.83)&(np.minimum(np.abs(x-CX),np.abs(np.abs(z)-CZ))<.12),surco(d,np.where(np.abs(np.abs(z)-CZ)<np.abs(x-CX),rep(p[...,0],.17),rep(z,.17)),.007,.014),d); d=np.where(h>2.0,d-.016*np.abs(np.sin(np.where(x/(CX+.42)>np.abs(z)/(CZ+.42),z,p[...,0])*46+fbm(p,3,2)*4))-.02*(((np.maximum(x/(CX+.42),np.abs(z)/(CZ+.42))*4)%1.)),d)
        d=np.where((h>-.02)&(h<.95),d-.012*(np.hypot(np.where(np.abs(np.abs(z)-CZ)<np.abs(x-CX),rep(p[...,0],.34),rep(z,.34)),np.minimum(np.abs(h-.86),np.abs(h-.10)))<.020),d)
    return d
def p_cast(p,n):
    h=p[...,1]-YP; x=np.abs(p[...,0]); z=p[...,2]-ZC; c,g=tablas(p,n,3); po=np.floor(np.where(np.abs(np.abs(z)-CZ)<np.abs(x-CX),p[...,0],z)/.17); c=c*(.80+.36*ruido(np.stack([po*3.1,po*0+x*0,po*1.7],-1),1.,5))[...,None]; te=h>2.0-.02; k=np.maximum(x/(CX+.42),np.abs(z)/(CZ+.42)); t=(C(150,124,78)*(.45+.7*fbm(p*V(6,2,6),4,6))[...,None])*(.72+.4*((k*4)%1.))[...,None]; c=np.where(te[...,None],t,c); c,g=mezcla(c,g,ss(.6,.75,fbm(p,5,9))*.4,C(70,56,42),.05); return mezcla(c,g,(h<1)&(np.hypot(np.where(np.abs(np.abs(z)-CZ)<np.abs(x-CX),rep(p[...,0],.34),rep(z,.34)),np.minimum(np.abs(h-.86),np.abs(h-.10)))<.022),C(70,68,68),.6)
SIT=[(.44,YP+.05,ZC+.58),(-.44,YP+.05,ZC+.52),(0.,YP+.05,ZC-.52)]
def hace():
    E=1.12; v=Vehiculo('elefante_acero',E,1792); f0=lambda f:(lambda p:f(p,False)); T=lambda pa,pts,r,c=(.42,.26,.14),g=.35,l=6:v.tubo(pa,pts,r,c,g,l); G=C(196,152,150)
    full=lambda p:np.minimum(np.minimum(cuerpo(p),colmillo(p)),armadura(p))
    def pin(p,n):
        A=armadura(p); co=colmillo(p); cu=cuerpo(p); c,g=p_piel(p,n); c=c*.86; m=p_marfil(p,n); k=co<cu-.002; c=np.where(k[...,None],m[0],c); g=np.where(k,m[1],g); a=p_acero(p,n); k=A<np.minimum(co,cu)-.0015; return np.where(k[...,None],a[0],c),np.where(k,a[1],g)
    v.pon('animal',lambda p:np.minimum(np.minimum(cuerpo(p,False),colmillo(p)),armadura(p,False)-.004),(-1.14,-.02,-1.80),(1.14,3.16,3.26),.026,11500,pin,full,.70,ao=.12)
    v.pon('caja',f0(manta),(-1.0,2.08,-1.32),(1.0,2.96,.90),.024,900,p_manta,manta,.6,ao=.08)
    v.pon('caja',f0(castillo),(-CX-.42,YP-.40,ZC-CZ-.42),(CX+.42,YP+2.56,ZC+CZ+.42),.028,4200,p_cast,castillo,.55,ao=.22)
    # plumero de la testera
    for i in range(9): a=(i-4)*.17; v.tubo('penacho',curva([(0,0,0),(math.sin(a)*.12,.20,-.02-.02*(i%2)),(math.sin(a)*.34,.40+.05*(i%2),-.16),(math.sin(a)*.46,.42,-.36)],4),[.014+.034*math.sin(math.pi*min(1,k/12*1.0)) for k in range(13)],(.93,.92,.90) if i%2==0 else (.07,.07,.08),.1,5)
    for s in(1,-1):
        cadenas(v,'caja',[(s*.92,YP-.05,.70),(s*.84,2.45,.95),(s*.70,1.90,1.24),(0,1.66,1.48)],.055,(.46,.46,.48)); cadenas(v,'caja',[(s*.92,YP-.05,-1.20),(s*.72,2.55,-1.36),(0,2.26,-1.68)],.055,(.46,.46,.48))
    # escudos colgados por fuera
    for s in(1,-1):
        for i,(zz,a,b) in enumerate([(.42,C(150,34,32),C(224,196,120)),(-.42,C(44,72,84),C(210,206,190))]):
            o=V(s*(CX+.115),YP+.50,ZC+zz); no=V(s,.05,0); v.pon('caja',lambda p,o=o,no=no:np.minimum(np.maximum(np.maximum(bola(p,tuple(o-no*F(.62)),.75),.728-lon(p-(o-no*F(.62)))),lon(p-o-((p-o)@no)[...,None]*no)-.36),elip(p,tuple(o+no*F(.13)),(.085,.085,.06))),tuple(o-V(.20,.46,.46)),tuple(o+V(.20,.46,.46)),.016,240,escudo(a,b)(o,no),None,.7)
    AC=C(168,172,178)
    soldado(v,'tropa_0','arco',C(140,36,30),E_casco=AC,corte=.70); soldado(v,'tropa_1','arco',C(76,62,40),E_casco=AC,corte=.70,cara=Cara(.7,(150,104,76),(150,146,140),barba=1.,cejas=1.4)); soldado(v,'tropa_2','lanza',C(140,36,30),C(20,20,24),None,E_casco=AC,corte=.70)
    o=lambda *c:(lambda q:q+np.array(c)*E); v.guarda(lejos=4600,huesos={'animal':hue},poses={'penacho':o(0,2.96,1.72),**{f'tropa_{i}':o(*SIT[i]) for i in range(3)}}); print({f'tropa_{i}':[round(float(a)*E,4) for a in SIT[i]] for i in range(3)},'penacho',[2.96*E,1.72*E])
