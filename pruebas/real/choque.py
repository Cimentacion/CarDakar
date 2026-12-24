#!/usr/bin/env python3
"""Autochoque de feria (diseño y nombre propios: «Turbo Feria»): purpurina dorada, bombillas, faldón de goma, el feriante y un osazo de premio"""
from persona import *
ORO=C(238,164,30); ROJ=C(188,18,24); NEG=C(20,20,22)
ZC=-.02
def planta(x,z,e=0.):
    """silueta desde arriba (redondeada, más estrecha delante)"""
    w=it(z,[-1.0,-.80,-.35,.20,.62,.98],[.47,.535,.565,.555,.475,.36]); return caja2(x,z-ZC,w+e,.90+e,.30+e*.6)
def alto(z): return it(z,[-1.0,-.84,-.62,-.30,.10,.32,.62,.92],[.40,.60,.66,.62,.585,.560,.485,.33])
def lleno_(p):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; k=np.clip((y-.20)/.42,0,1); pl=planta(p[...,0],z)+.085*k*k+.02*k; top=y-alto(z)+.16*(x/.56)**2.6-.018*ss(.17,.03,x)*ss(-.1,.35,z); return y_(y_(pl,top,.085),.10-y,.03)
def bocas(p):
    """bañera de los asientos, abierta por arriba"""
    x=np.abs(p[...,0]);z=p[...,2]; return caja2(x,z+.27,.425,.375,.11)
def carro(p,f=True):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; d=lleno_(p); b=np.maximum(bocas(p),.24-y); d=res(d,b,.018); d=u(d,np.maximum(np.abs(bocas(p)-.012)-.016,np.abs(y-it(z,[-.8,-.62,-.2,.1,.2],[.60,.655,.60,.575,.555])+.16*(x/.56)**2.6-.006)-.014),.012)
    # faros hundidos con su aro
    for sx in(1,): q=esp(p); d=res(d,bola(q,(.215,.415,.925),.092),.012)
    if f:
        lu=np.abs(y-.352-.02*np.sin(z*2.4)); d=np.where(x>.2,bulto(d,lu,.016,.010),d); d=surco(d,np.where(y>.33,np.abs(np.abs(x)-.17-.10*ss(.2,.9,z)*0)-.0,9.)*np.where(z>.18,1.,9.)+0.,.006,.006)
        d=u(d,np.maximum(caja(p,(0,.545,.44),(.10,.030,.13),.02),-9),.012); 
        for k in range(4): d=surco(d,np.where((np.abs(z-.44)<.10)&(y>.53),np.abs(x-(.02+k*.024)),9.),.005,.010)
    return d
def onda(z): return .43+.055*np.sin(z*5.4+.9)+.030*np.sin(z*11.+.4)
def purpurina(p,col,br=.72,s=0):
    c,g=lleno(p,col,br); a=fbm(p,3,s); c=c*(.86+.24*a)[...,None]; k=ruido(p,420,s+1); c,g=mezcla(c,g,ss(.80,.92,k),np.minimum(col*1.5+.18,1),.96); return mezcla(c,g,ss(.18,.08,k)*.5,col*.5,br)
def estrella(a,b,r,n=5): t=np.arctan2(a,b); q=np.hypot(a,b); w=np.abs(ang(t,n)); return q*np.cos(w)*1.0+q*np.sin(w)*.72*2.2-r
def pinta(p,n):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; sg=np.sign(p[...,0]); c,g=purpurina(p,ORO,.515,2); r=purpurina(p,ROJ,.47,5); rx=np.where(p[...,0]>0,-z,z)
    lla=y-onda(z)-.05*ss(.45,.95,z); k=ss(.004,-.004,lla)[...,None]; c=c*(1-k)+r[0]*k; g=g*(1-k[...,0])+r[1]*k[...,0]; c,g=mezcla(c,g,ss(.011,.006,np.abs(lla-.012)),C(250,246,236),.44); c,g=mezcla(c,g,(ss(.010,.004,np.abs(y-.352-.02*np.sin(z*2.4)))*(x>.2)),C(214,214,216),.95)
    # capó: franja granate con estrellas y el nombre
    cap=(z>.19)&(y>.40)&(n[...,1]>.45); fr=np.abs(x)-.17; m=purpurina(p,C(96,10,60),.47,8); k=(cap*ss(.004,-.004,fr))[...,None]; c=c*(1-k)+m[0]*k; g=g*(1-k[...,0])+m[1]*k[...,0]; c,g=mezcla(c,g,cap*ss(.012,.006,np.abs(fr)),C(250,246,236),.44); c,g=mezcla(c,g,cap*(np.abs(x)<.10)*(np.abs(z-.44)<.135)*(np.abs(rep(x-.008,.024))<.005),NEG,.2)
    for zz,rr_ in((.66,.050),(.80,.030)): c,g=mezcla(c,g,cap*ss(.002,-.002,estrella(p[...,0],z-zz,rr_)),C(255,220,110),.80)
    la=(x>.30)&(n[...,1]<.75); t=rotulo(rx,y,'TURBO',.088,sg*.36,.500); c,g=mezcla(c,g,la*ss(.05,.3,rotulo(rx+.005,y+.006,'TURBO',.094,sg*.36,.500)),C(96,10,16),.4); c,g=mezcla(c,g,la*t,C(255,250,240),.46)
    q=np.hypot(z+.70,y-.44); c,g=mezcla(c,g,la*ss(.066,.063,q),C(250,248,240),.46); c,g=mezcla(c,g,la*ss(.003,.0,np.abs(q-.058)),ROJ,.46); c,g=mezcla(c,g,la*(q<.06)*rotulo(rx,y,'13',.062,sg*.70,.44),NEG,.4)
    de=(bocas(p)<-.004)&(y<.60); d=cuero(p,n,(38,36,36),2); c=np.where(de[...,None],d[0],c); g=np.where(de,d[1],g); ro=ss(.62,.80,fbm(p,9,4))*ss(.44,.22,y)*.6; c,g=mezcla(c,g,ro,C(60,48,40),.2); ra=ss(.012,.004,np.abs(rep(p[...,2]*.7+y*1.6+fbm(p,5,7)*.6,.34)))*ss(.66,.72,fbm(p,14,9)); return mezcla(c,g,ra,C(220,214,204),.35)
def goma_(p,f=True):
    """faldón de goma inflada con sus nervios"""
    y=p[...,1]-.205; d=planta(p[...,0],p[...,2],.045); r=np.sqrt((d/1.)**2+(y/1.22)**2)-.066
    if f: r=surco(r,y,.010,.008); r=surco(r,y-.045,.007,.005); r=surco(r,y+.045,.007,.005); a=np.arctan2(p[...,0]*1.5,p[...,2]); r=surco(r,rep(a,.28)*.6,.006,.004)
    return r
def p_goma(p,n): c,g=goma(p,n,6); y=p[...,1]; a=fbm(p,7,3); c,g=mezcla(c,g,ss(.52,.75,a)*.5,C(120,110,100),.05); return mezcla(c,g,ss(.70,.80,fbm(p*V(1,3,1),5,8))*.6,C(178,40,34),.2)
def bajo(p): d=np.maximum(planta(p[...,0],p[...,2],-.05),np.abs(p[...,1]-.13)-.05); return d
def asiento(p,f=True):
    e=p.copy(); e[...,0]=np.abs(p[...,0])-.200; x=e[...,0];y=p[...,1];z=p[...,2]; d=caja(e,(0,.300,-.17),(.182,.060,.21),.05); r=gira(e,'x',-.20,(0,.33,-.40)); 
    w=it(r[...,1],[.30,.50,.72,.88,.98],[.165,.182,.176,.150,.115]); b=ext(caja2(r[...,0],r[...,1]-.62,w,.32,.09),r[...,2]+.42+.10*(np.abs(r[...,0])/.18)**3*-1.0,.055,.045); d=u(d,b,.03)
    if f: d=d+.010*ss(.5,1,np.abs(np.cos(r[...,0]*math.tau/.092)))*0; d=np.where((y>.36)|(z>-.2),surco(d,rep(r[...,0]+.026,.052),.010,.011),d)
    return d
def volante(p,c,e,R=.155,r=.0135,radios=3):
    e=V(*e)/np.linalg.norm(e); q=p-V(*c); h=q@e; w=q-h[...,None]*e; s=lon(w); ux=np.cross(e,V(1,0,0)); ux/=np.linalg.norm(ux); a=np.arctan2(w@ux,w[...,0]); d=np.sqrt((s-R)**2+h*h)-r; ra=np.maximum(np.maximum(np.abs(ang(a+math.pi/2,radios)*s)-.014,s-R),np.abs(h+.012*(1-s/R))-.007); return np.minimum(np.minimum(d,ra),np.maximum(s-.034,np.abs(h+.008)-.016))
def oso(p,f=True):
    """el premio: un oso de peluche con su lazo, sentado y con el cinturón"""
    X=-.200; e=p.copy(); e[...,0]=np.abs(p[...,0]-X); y=e[...,1];z=e[...,2]; d=elip(e,(0,.545,-.235),(.155,.185,.135)); d=u(d,elip(e,(0,.815,-.215),(.140,.128,.125)),.02); d=u(d,elip(e,(.105,.915,-.225),(.052,.052,.030)),.012); d=res(d,elip(e,(.105,.915,-.190),(.032,.032,.020)),.01); d=u(d,elip(e,(0,.785,-.110),(.064,.050,.052)),.014); d=u(d,caps(e,(.120,.640,-.215),(.190,.500,-.080),.052,.058),.016); d=u(d,caps(e,(.085,.420,-.150),(.115,.405,.070),.068,.074),.016); d=u(d,elip(e,(.118,.430,.125),(.070,.084,.036)),.012)
    if f: d=d-.0070*(fbm(p,120,3,3)-.35)-.004*(ruido(p,46,5)-.5); d=surco(d,np.where(z>-.12,np.minimum(np.abs(p[...,0]-X)+9*(y>.775),np.abs(y-.755+.6*(p[...,0]-X)**2*6)+9*(np.abs(p[...,0]-X)>.04)),9.),.005,.006)
    lz=np.minimum(elip(e,(.062,.690,-.118),(.052,.036,.022)),bola(e,(0,.690,-.110),.022)); return d,np.minimum(np.minimum(elip(e,(.052,.850,-.108),(.016,.017,.012)),elip(e,(0,.812,-.062),(.022,.016,.014))),9.),lz
def p_oso(p,n):
    a,b,c_=oso(p); e=p.copy(); e[...,0]=np.abs(p[...,0]+.200); c,g=tela(p,n,C(176,112,58),4); r=fbm(p,130,3,3); c=c*(.62+.72*r)[...,None]; cl=(elip(e,(0,.545,-.125),(.105,.130,.06))<.004)|(elip(e,(0,.785,-.075),(.052,.040,.04))<.004)|(elip(e,(.118,.430,.165),(.045,.058,.02))<.004)|(elip(e,(.105,.915,-.190),(.036,.036,.022))<.004); c=np.where(cl[...,None],C(232,200,150)*(.72+.5*r)[...,None],c); i=np.argmin(np.stack([a,b,c_]),0); c=np.where((i==1)[...,None],C(14,12,12),c); g=np.where(i==1,.47,g); t=tela(p,n,C(206,28,52),5); return np.where((i==2)[...,None],t[0],c),np.where(i==2,.25,g)
def faros(p): q=esp(p); return np.minimum(np.minimum(*faro(q,(.215,.415,.905),(.10,.14,1),.080,.06)[:2]),faro(q,(.215,.415,.905),(.10,.14,1),.080,.06)[2])
def p_faros(p,n): q=esp(p); a,b,k=faro(q,(.215,.415,.905),(.10,.14,1),.080,.06); m=metal(p,n,(214,214,216),.96,1,.05); l=pinta_faro(q,(.215,.415,.905),(.10,.14,1),.080); i=np.argmin(np.stack([np.minimum(a,b),k]),0); return np.where((i==0)[...,None],m[0],l[0]),np.where(i==0,m[1],l[1])
def bola_malla(v,parte,c,r,col,n=6,m=4,br=.4,semi=None):
    P=[];T=[]
    for i in range(m+1):
        for j in range(n): a=math.pi*i/m;b=math.tau*j/n; P.append((math.sin(a)*math.cos(b),math.cos(a),math.sin(a)*math.sin(b)))
    for i in range(m):
        for j in range(n): a=i*n+j;b=i*n+(j+1)%n; T+=[[a,b,a+n],[b,b+n,a+n]]
    P=np.array(P); T=np.array(T); k=np.linalg.norm(np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]]),axis=1)>1e-6; T=T[k]; v.malla(parte,P*r+np.array(c),P,v._orienta(P*r,P,T),col,br)
if __name__=='__main__':
    E=1.5; v=Vehiculo('choque',E,1280); f0=lambda f:(lambda p:f(p,False))
    v.pon('caja',f0(carro),(-.64,.08,-.98),(.64,.74,.98),.0105,4600,pinta,carro,1.25,ao=.09)
    v.pon('caja',f0(goma_),(-.76,.10,-1.10),(.76,.31,1.10),.010,2200,p_goma,goma_,.8,ao=.06)
    v.pon('caja',bajo,(-.56,.05,-.92),(.56,.20,.92),.02,160,lambda p,n:lleno(p,C(26,24,24),.1),None,.15)
    v.pon('caja',f0(asiento),(-.44,.22,-.62),(.44,1.02,.08),.0095,2600,lambda p,n:mezcla(*cuero(p,n,(30,29,31),3),ss(.012,.006,np.abs(rep(np.abs(p[...,0])-.200+.026,.052)))*.4,C(12,12,12),.2),asiento,.9)
    v.pon('caja',faros,(-.33,.30,.84),(.33,.52,1.0),.0075,600,p_faros,None,1.1,ao=.03)
    VO=(.200,.690,.115); VE=(0,.62,-.78); v.pon('caja',lambda p:np.minimum(volante(p,VO,VE),caps(p,(.200,.675,.135),(.200,.50,.36),.020)),(-.0,.44,-.02),(.40,.86,.40),.007,700,lambda p,n:mezcla(*lleno(p,C(30,30,32),.35),lon(p-V(*VO))<.120,C(196,196,198),.9),None,.9,ao=.03)
    v.pon('oso',lambda p:np.minimum.reduce(oso(p,False)),(-.46,.30,-.42),(.06,1.02,.24),.0095,2400,p_oso,lambda p:np.minimum.reduce(oso(p)),1.0,ao=.06)
    # el palo de la corriente, con su peana, su escobilla arriba y el banderín
    pz=-.80
    v.tubo('caja',[(0,.52,pz),(0,1.4,pz-.01),(0,1.95,pz-.03)],[.022,.020,.017],(.72,.72,.74),.8,8); v.pon('caja',lambda p:np.minimum(cil(p,(0,.50,pz),(0,.72,pz),.045,.012),np.minimum(cil(p,(0,.60,pz),(0,.625,pz),.075,.008),cil(p,(0,.70,pz),(0,.74,pz),.034,.01))),(-.10,.46,pz-.1),(.10,.78,pz+.1),.0095,300,lambda p,n:metal(p,n,(110,112,116),.7,3,.5),None,.7)
    v.tubo('caja',[(0,1.95,pz-.03),(0,2.05,pz+.06),(0,2.075,pz+.20)],[.012,.010,.008],(.75,.58,.30),.85,6); v.tubo('caja',[(0,1.93,pz-.03),(.0,2.03,pz-.10),(0,2.075,pz-.22)],[.012,.010,.008],(.75,.58,.30),.85,6); v.tubo('caja',[(-.05,2.08,pz+.20),(.05,2.08,pz+.20)],.012,(.8,.62,.3),.9,5); v.tubo('caja',[(0,.72,pz+.03),(.03,1.2,pz+.02),(-.02,1.55,pz+.0),(.02,1.90,pz-.01)],.006,(.05,.05,.05),.2,4)
    # bombillas: dos tandas que se turnan
    for k,z in enumerate(np.linspace(-.78,.74,11)):
        for s in(1,-1):
            q=np.array([[s*.7,.375+.0,z]],float)
            for _ in range(40): q[0,0]-=s*float(np.clip(lleno_(q.astype(F))[0],-.05,.05))*.9
            q[0,1]=.392+.02*math.sin(z*2.4); bola_malla(v,'luz_%d'%(k%2),(q[0,0]*1.0-s*.004,q[0,1],z),.021,(1.,.93,.62) if k%2 else (1.,.45,.30)); v.aro('caja',(q[0,0]-s*.006,q[0,1],z),(1,.25,0),.021,.006,(.8,.8,.82),.9,8,4)
    for a in range(8):
        w=math.tau*a/8; bola_malla(v,'luz_%d'%(a%2),(math.cos(w)*.0+.0,.0+.0,.0),.0001,(1,1,1)) if False else None
    bola_malla(v,'luz_chispa',(0,2.10,pz+.20),.045,(.55,.80,1.),7,5); [v.tubo('luz_chispa',[(0,2.10,pz+.20),(math.cos(t)*.10,2.10-.06*(k%3)+.05,pz+.20+math.sin(t)*.10),(math.cos(t+.3)*.19,2.10-.09*(k%3)+.02,pz+.20+math.sin(t+.3)*.19)],[.008,.005,.001],(.75,.92,1.),.4,4) for k,t in enumerate(np.linspace(0,5.4,6))]
    # el feriante: bigotón, camiseta de tirantes y gorra blanca
    MU,BA=manos_volante(VO,VE,.155,.0135)
    J,cab=sentado(.200,.405,-.235,MU,[(.300,.262,.50),(.120,.262,.50)],echado=.16,abre=.02,barra=BA,codo=(.9,-1,-.2),muslo=.41,pierna=.29)
    ca=Cara(.62,(206,150,116),(38,30,26),barba=.55,sonrisa=.9,cejas=1.25,corte=.08,dientes=.6)
    def bigote(q,f): e=esp(q); d=cadena(e,[(.0,-.0425,.1055,.0072),(.016,-.0455,.1015,.0085),(.032,-.0505,.0900,.0065),(.043,-.0470,.0800,.0028)],.006); return d-(.0012*(ruido(q*V(1,.3,1),420,2)-.5) if f else 0)
    PH=civil(v,'feriante','cabeza',J,cab,ca,C(238,234,226),C(58,74,112),(236,232,226),mas=[(bigote,lambda q,n:lleno(q,C(36,27,22),.2)),(gorra,lambda q,n:pinta_gorra(C(214,206,190),q,n))],manga=0,cuello=None,caras=4200,peso=.75,gordo=.9,ancho=1.12)
    v.guarda(lejos=2000,poses={'cabeza':lambda q:q+np.array(cab)*E}); print('cabeza',[round(a*E,4) for a in cab])
