#!/usr/bin/env python3
"""La Verbena (diseño propio): camión militar de ocho ruedas con una pared de altavoces, bocinas de latón por todas partes, bombillas de feria y el pinchadiscos en el techo"""
from piezas_circo import *
VER=C(52,112,106); NAR=C(226,104,34); NEG=C(34,35,38); CRE=C(226,214,184); LAT=(.86,.62,.26); OSC=(.17,.18,.19)
RR=.64; XR=1.16; ZR=[4.05,2.55,-2.05,-3.55]
def cabina(p,f=True):
    x,y,z=np.abs(p[...,0]),p[...,1],p[...,2]; d=ext(poli(z,y,[(3.05,1.05),(5.15,1.05),(5.28,1.30),(5.22,1.95),(4.92,2.86),(4.70,2.98),(3.05,2.98)],.05),p[...,0],1.30-.10*np.clip(y-2.,0,1),.07); d=res(d,np.maximum(np.hypot(z-ZR[0],y-RR)-.86,.72-x),.02); d=u(d,np.maximum(np.abs(np.hypot(z-ZR[0],y-RR)-.88)-.035,np.maximum(np.abs(x-1.28)-.09,.80-y)),.02)
    pb=poli(x,y,[(0,2.08),(1.02,2.08),(.98,2.76),(0,2.76)],.03); pb=np.minimum(np.maximum(pb,-(x-.035)),9.); v1=np.maximum(pb,4.6-z); vl=np.maximum(poli(z,y,[(3.92,2.08),(4.86,2.08),(4.66,2.76),(3.92,2.76)],.03),.9-x); v2=np.maximum(poli(z,y,[(3.22,2.10),(3.74,2.10),(3.74,2.74),(3.22,2.74)],.05),.9-x)
    d=res(d,np.maximum(np.minimum(np.minimum(v1,vl),v2),-(d+.055)),.006)
    if f:
        d=np.where((x>1.)&(y<2.95),surco(d,caja2(z-4.42,y-1.94,.56,.92,.06),.010,.014),d); d=np.where((z>5.0)&(y<1.95),d+.040*ss(.25,.7,np.abs(np.sin(y*math.pi/.095)))*(np.abs(x)<.78)*(np.abs(y-1.62)<.24),d); d=np.where((z>4.9)&(y<2.0),surco(d,caja2(x,y-1.62,.84,.29,.05),.012,.012),d); d=np.where((x>1.1)&(z<3.8)&(y<1.95),surco(d,rep(y,.16),.010,.012),d)
    return d
def p_cab(p,n):
    x,y,z=np.abs(p[...,0]),p[...,1],p[...,2]; c,g=vieja(p,n,VER,3,.6,.45,.40,.9,2.8); cr=vieja(p,n,CRE,5,.5,.35,.40,.9,2.8); k=(y>1.99+.0*z)&(y<2.03+0)|(y>2.80); c=np.where(k[...,None],cr[0],c); on=y-1.36-.10*np.sin(z*2.2); c,g=mezcla(c,g,(np.abs(on)<.075)&(x>1.0),vieja(p,n,NAR,7,.4,.3,.4)[0],.40)
    c,g=mezcla(c,g,(z>5.05)&(np.abs(y-1.62)<.27)&(x<.80),NEG,.3); c,g=mezcla(c,g,(z>4.8)*(n[...,2]>.3)*rotulo(p[...,0],y,'LA VERBENA',.13,0,1.985+.0)*0,NEG,.3); rx=np.where(p[...,0]>0,-z,z); sg=np.where(p[...,0]>0,-1,1); return mezcla(c,g,(x>1.1)*rotulo(rx,y,'LA VERBENA',.17,sg*4.42,1.70),CRE,.4)
def chasis(p,f=True):
    x,y,z=np.abs(p[...,0]),p[...,1],p[...,2]; e=esp(p); d=caja(e,(.48,.98,.35),(.07,.14,4.85),.02); d=np.minimum(d,caja(p,(0,1.26,-.95),(1.30,.10,3.95),.02))
    for zz in ZR: d=np.minimum(d,cil(p,(-1.0,RR,zz),(1.0,RR,zz),.10,.01)); d=np.minimum(d,elip(p,(0,RR,zz),(.26,.24,.24))); d=np.minimum(d,caja(e,(.62,.84,zz),(.06,.05,.62),.02))
    d=np.minimum(d,cil(e,(1.02,.86,1.25),(1.02,.86,-.05),.30,.05)); d=np.minimum(d,caja(e,(1.0,.80,-.62),(.24,.26,.34),.04))
    for z0 in(2.55,-2.05,-3.55): a=np.abs(np.hypot(z-z0,y-RR)-.80); d=np.minimum(d,np.maximum(np.maximum(a-.022,np.abs(x-1.16)-.21),.86-y))
    # parachoques de viga con sus dientes (son bocinas, van aparte)
    return np.minimum(d,np.minimum(caja(p,(0,.92,5.42),(1.30,.16,.07),.03),caja(e,(.55,.98,5.28),(.06,.08,.18),.02)))
def p_chas(p,n): c,g=vieja(p,n,NEG*1.35,4,.8,.6,.35,.3,1.4); x,y,z=np.abs(p[...,0]),p[...,1],p[...,2]; c,g=mezcla(c,g,(z>5.34)&(((p[...,0]+y)%.36)<.18),C(232,176,40),.35); return mezcla(c,g,(np.hypot(y-.86,x-1.02)<.32)&(z<1.26)&(z>-.06)&(((np.abs(z-.95)<.03)|(np.abs(z-.25)<.03))),C(150,150,150),.7)
# torre: x ±1.22, z −.55…1.15, y 1.36…5.9 · trasera: caja con la cara de los lados llena
TW,TZ0,TZ1,TY0,TY1=1.22,.35,2.45,1.36,5.55
BW,BZ0,BZ1,BY0,BY1=1.30,-4.95,.25,1.36,4.10
def rej(a,b,pa,pb,R,na=None):
    """altavoces en rejilla: distancia al centro del más cercano"""
    i=np.round(a/pa) if na is None else np.clip(np.round(a/pa-.5*((na+1)%2)),-(na//2),(na-1)//2)+.5*((na+1)%2); return np.hypot(a-i*pa,rep(b,pb)),np.arctan2(rep(b,pb),a-i*pa)
def torre_b(p): x,y,z=np.abs(p[...,0]),p[...,1],p[...,2]; return np.minimum(caja(p,(0,(TY0+TY1)/2,(TZ0+TZ1)/2),(TW,(TY1-TY0)/2,(TZ1-TZ0)/2),.03),-9.+0*x+18.)
def zonas_t(p):
    """(r, R, a) del altavoz que toca en la torre, según la cara"""
    x,y,z=np.abs(p[...,0]),p[...,1],p[...,2]; fr=(z-TZ1)>(x-TW); lado=~fr
    # frente: dos columnas de graves abajo (los grandes van aparte) y medios arriba
    r1,a1=rej(p[...,0],y-3.62-.205,.4066,.41,.18,6); r2,a2=rej(z-(TZ0+TZ1)/2,y-TY0-.355,.70,.70,.31,3); r=np.where(fr,np.where(y>3.62,r1,9.),r2); a=np.where(fr,a1,a2); R=np.where(fr,.175,.31); return r.astype(F),R.astype(F),a,fr
def torre_(p,f=True):
    d=torre_b(p)
    if f:
        x,y,z=np.abs(p[...,0]),p[...,1],p[...,2]; r,R,a,fr=zonas_t(p); ok=(r<R)&(z>TZ0+.02)&(y>TY0+.02)&(y<TY1-.02); d=np.where(ok,d-cono_alt(r,R)*.9,d); j=np.where(fr,np.minimum(np.abs(y-3.62),np.where(y<3.62,x,9.)),np.minimum(np.abs(rep(y-TY0,.70)),np.abs(rep(z-(TZ0+TZ1)/2+.35,.70)))); d=np.where((z>TZ0+.02)&(y<TY1-.01),surco(d,j,.012,.018),d)
    return d
def p_torre(p,n):
    x,y,z=np.abs(p[...,0]),p[...,1],p[...,2]; c,g=vieja(p,n,NEG*1.15,5,.45,.25,.28,1.4,5.); r,R,a,fr=zonas_t(p); ok=(z>TZ0+.02)&(y<TY1-.02)&((np.abs(n[...,1])<.8)|(r<R*.97)); q=p_alt(np.where(ok,r,9.),R,a,c,g); col=np.floor((y-TY0)/.70).astype(int)%2; c,g=q; return mezcla(c,g,~fr&(r<R*.255)&(col==0)&ok,C(196,150,60),.62)
def tras_b(p): x,y,z=np.abs(p[...,0]),p[...,1],p[...,2]; return ext(poli(z,y,[(BZ1,BY0),(BZ1,BY1),(BZ1-1.9,BY1),(BZ0,2.55),(BZ0,BY0)],.02),p[...,0],BW,.03)
def zonas_b(p):
    x,y,z=np.abs(p[...,0]),p[...,1],p[...,2]; gr=(z<-.20)&(z>-1.80)&(y>1.45)&(y<3.05); r0=np.hypot(z+1.0,y-2.25); a0=np.arctan2(y-2.25,z+1.0); r1,a1=rej(z+.02,y-BY0-.22,.44,.44,.19); te=y-(BY1+(2.55-BY1)*np.clip((BZ1-1.9-z)/(BZ1-1.9-BZ0),0,1)); r=np.where(gr,r0,np.where((te<-.32)&(z<BZ1-.12)&(z>BZ0+.25),r1,9.)); return r.astype(F),np.where(gr,.74,.19).astype(F),np.where(gr,a0,a1),gr
def tras(p,f=True):
    d=tras_b(p)
    if f:
        x=np.abs(p[...,0]); r,R,a,gr=zonas_b(p); la=(x>BW-.12); d=np.where(la&(r<R),d-cono_alt(r,R)*.9*np.where(gr,.6,1.),d); d=np.where(la,surco(d,np.where(gr,9.,np.minimum(np.abs(rep(p[...,1]-BY0,.44)),np.abs(rep(p[...,2]+.24,.44)))),.010,.012),d); d=np.where((p[...,2]<BZ0+.1)|(~la),surco(d,rep(p[...,0],.62),.012,.012),d)
    return d
def p_tras(p,n):
    x,y,z=np.abs(p[...,0]),p[...,1],p[...,2]; c,g=vieja(p,n,NEG*1.3,8,.5,.35,.30,1.4,4.2); r,R,a,gr=zonas_b(p); la=(x>BW-.12)&((np.abs(n[...,0])>.35)|(r<R*.97)); c,g=p_alt(np.where(la,r,9.),R,a,c,g); c,g=mezcla(c,g,la&gr&(r<R*.255),NAR,.40); rx=np.where(p[...,0]>0,-z,z); sg=np.where(p[...,0]>0,-1,1); c,g=mezcla(c,g,la&gr&(r<R*.255)&(rotulo(rx,y,'¡DALE!',.10,sg*-1.0,2.25)>.5),CRE,.4)
    at=(z<BZ0+.08)&(n[...,2]<-.5); c,g=mezcla(c,g,at*rotulo(-p[...,0],y,'SE BAILA',.24,0,2.10),CRE,.3); c,g=mezcla(c,g,at*rotulo(-p[...,0],y,'EN TODAS PARTES',.12,0,1.82),NAR,.3); return mezcla(c,g,at&(y<1.56)&(((p[...,0]+y)%.30)<.15),C(232,176,40),.3)
def boomer(p,f=True):
    """el grave gigante: cero en el centro, mira a +z. Lo mueve el ritmo"""
    r=np.hypot(p[...,0],p[...,1]); return np.maximum(np.abs(p[...,2]-cono_alt(r,.50)*.8)-.022,r-.485)
def p_boom(p,n): r=np.hypot(p[...,0],p[...,1]); c,g=lleno(p,NEG,.2); c,g=p_alt(r,.50,np.arctan2(p[...,1],p[...,0]),c,g,cono=C(40,38,38),tapa=C(196,150,60)); c,g=mezcla(c,g,(r<.12),C(214,164,66),.80); return mezcla(c,g,(r>.15)&(r<.38)&(np.abs(rep(r,.05))<.004),C(20,20,20),.3)
if __name__=='__main__':
    v=Vehiculo('altavoces',1.,1920); f0=lambda f:(lambda p:f(p,False)); T=lambda pa,pts,r,c=OSC,g=.55,l=6:v.tubo(pa,pts,r,c,g,l)
    v.pon('caja',f0(cabina),(-1.42,.98,2.95),(1.42,3.06,5.36),.026,2600,p_cab,cabina,.80,ao=.12)
    v.pon('caja',f0(chasis),(-1.42,.36,-5.0),(1.42,1.60,5.55),.036,3000,p_chas,chasis,.36,ao=.18)
    v.pon('caja',torre_b,(-1.30,1.28,.27),(1.30,5.62,2.53),.045,300,p_torre,torre_,.92,ao=.05); v.pon('caja',tras_b,(-1.38,1.28,-5.02),(1.38,4.18,.33),.050,300,p_tras,tras,.80,ao=.05)
    v.pon('bombo',f0(boomer),(-.52,-.52,-.24),(.52,.52,.10),.020,500,p_boom,boomer,1.0,ao=.03)
    for s in(1,-1):
        for y in(1.94,3.04): v.aro('caja',(s*.60,y,TZ1+.015),(0,0,1),.515,.030,(.72,.72,.74),.85,26,6)
    pon_rueda(v,'rueda',RR,.44,.33,C(206,196,166),2000,1.0,agujeros=8,dibujo='taco',h=.016)
    for (cx,cy,zz,n_) in((0,0,0,0),): pass
    # cristales de la cabina
    G=lambda P,N:v.malla('cristal',P,[N]*4,v._orienta(P,[N]*4,[[0,1,2],[0,2,3]]),(.3,.36,.38),.4)
    for s in(1,-1): G([(s*.04,2.07,5.14),(s*1.02,2.07,5.14),(s*.98,2.77,4.91),(s*.04,2.77,4.91)],(0,.3,1)); G([(s*1.265,2.07,3.92),(s*1.265,2.07,4.86),(s*1.20,2.77,4.66),(s*1.20,2.77,3.92)],(s,.1,0)); G([(s*1.265,2.09,3.21),(s*1.265,2.09,3.75),(s*1.20,2.75,3.75),(s*1.20,2.75,3.21)],(s,.1,0))
    # retrovisores y faros
    for s in(1,-1):
        T('caja',[(s*1.28,2.70,4.95),(s*1.62,2.72,5.10),(s*1.62,2.05,5.12),(s*1.30,2.02,5.10)],.022); v.pon('caja',lambda p,s=s:caja(p,(s*1.62,2.40,5.14),(.12,.24,.03),.03),(s*1.62-.16,2.10,5.05),(s*1.62+.16,2.70,5.22),.018,90,lambda p,n:mezcla(*lleno(p,NEG,.35),n[...,2]<-.7,C(170,190,200),.95),None,.6)
        v.pon('caja',lambda p,s=s:np.minimum.reduce(faro(p,(s*.98,1.52,5.30),(0,0,1),.15,.09)),(s*.98-.20,1.30,5.14),(s*.98+.20,1.74,5.42),.014,420,lambda p,n,s=s:(lambda k,q:(np.where(k[...,None],q[0],C(120,122,124)),np.where(k,q[1],.7)))(np.hypot(p[...,0]-s*.98,p[...,1]-1.52)<.138,pinta_faro(p,(s*.98,1.52,5.30),(0,0,1),.15)),None,1.)
    # bocinas: cinco de dientes en el parachoques, racimos en el techo y dos tubas atrás
    for i in range(5): x=(i-2)*.50; bocina(v,'caja',(x,.86,5.45),(x*.10,-.10,1),.25,.62,LAT if i%2==0 else (.62,.63,.65),.86)
    for i in range(4): x=(i-1.5)*.62; bocina(v,'caja',(x,3.12,4.35),(x*.18,.10,1),.21,.62,(.62,.63,.65) if i%2==0 else LAT,.84)
    R_=[(-1.02,5.70,1.9,-.5,.20,1.),(-.40,5.95,2.0,-.12,.30,1.2),(.36,5.75,2.1,.15,.10,1.1),(1.0,6.0,1.9,.55,.25,1.),(-.85,6.65,1.5,-.6,.30,1.15),(.0,6.85,1.6,.05,.25,1.4),(.82,6.75,1.5,.6,.35,1.1),(-.30,7.55,1.35,-.25,.25,1.),(.42,7.60,1.35,.3,.3,1.05)]
    for i,(x,y,z,dx,dy,e) in enumerate(R_): bocina(v,'caja',(x,y,z),(dx,dy,1),.30*e,.80*e,[LAT,(.62,.63,.65),(.76,.38,.24)][i%3],.86)
    for s in(1,-1):
        for i in range(3): bocina(v,'caja',(s*1.05,4.30+.02*i,-.35-.75*i),(s*1.,.22,.1-.2*i),.29,.72,[LAT,(.76,.38,.24),(.62,.63,.65)][i],.86)
        bocina(v,'caja',(s*.62,3.30,-4.0),(s*.10,.42,-1),.56,1.25,LAT,.86,lados=20)
    # torre de celosía arriba, con su pluma y las bombillas
    M=[(-1.05,1.05),(1.05,1.05),(1.05,.45),(-1.05,.45)]
    for x,z in M: T('caja',[(x,TY1,z+.5),(x*.45,8.6,z*.6+.5)],.045)
    for k in range(5):
        t0,t1=k/5,(k+1)/5; Q=lambda i,t:(M[i][0]*(1-.55*t),TY1+3.05*t,M[i][1]*(1-.4*t)+.5)
        for i in range(4): T('caja',[Q(i,t1),Q((i+1)%4,t1)],.026,l=4); T('caja',[Q(i,t0),Q((i+1)%4,t1)],.022,l=4)
    T('caja',curva([(0,8.55,.9),(0,8.95,1.6),(0,8.9,2.6),(0,8.4,3.5)],5),.045); 
    CO=[(1.,.86,.45),(1.,.45,.35),(.45,.85,1.),(.65,1.,.5),(1.,.6,.95)]
    def luces(pts,n,des=0):
        P=np.array(curva(pts,8)); L=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]); T('caja',P[::2],.010,(.1,.1,.1),.2,3)
        for k in range(n): s=(k+.5)*L[-1]/n; q=[float(np.interp(s,L,P[:,i])) for i in range(3)]; q[1]-=.06; bola_malla(v,'luz_%d'%((k+des)%2),q,.055,CO[k%5],5,3)
    for s in(1,-1): luces([(0,8.4,3.5),(s*.7,5.9,4.2),(s*1.25,3.05,4.9)],15); luces([(s*.46,8.4,.6),(s*1.0,5.4,-1.8),(s*1.28,2.62,-4.85)],19,1); luces([(s*1.30,4.12,.2),(s*1.34,3.95,-.8),(s*1.30,4.12,-1.6)],6)
    luces([(-1.2,5.56,2.52),(0,5.40,2.56),(1.2,5.56,2.52)],9)
    # focos del techo
    for i in range(3): x=(i-1)*.72; torno_dir(v,'caja',[(.10,-.20),(.16,-.12),(.17,.10),(.15,.10)],(x,3.42,3.35),(0,.12,1),12,(.16,.17,.18),.5); torno_dir(v,'luz_foco',[(.15,.0),(.0,.02)],(x,3.42+.012,3.45),(0,.12,1),12,(1.,.95,.78)); T('caja',[(x,3.0,3.33),(x,3.28,3.33)],.03)
    # el pinchadiscos, detrás de su mesa, encima de la caja de atrás
    v.pon('caja',lambda p:np.minimum(caja(p,(0,4.62,-.32),(.95,.50,.30),.04),caja(p,(0,5.14,-.32),(1.0,.04,.34),.02)),(-1.05,4.08,-.70),(1.05,5.22,.06),.026,240,lambda p,n:mezcla(*mezcla(*vieja(p,n,NAR,6,.4,.2,.4,4.,5.),(p[...,1]>5.09),NEG,.4),(p[...,1]>5.12)&(np.hypot(np.abs(p[...,0])-.52,p[...,2]+.32)<.24),np.where((np.hypot(np.abs(p[...,0])-.52,p[...,2]+.32)<.07)[...,None],C(220,60,50),C(12,12,13)*(1+.6*np.sin(np.hypot(np.abs(p[...,0])-.52,p[...,2]+.32)*220))[...,None]),.47),None,.8,ao=.05)
    YS=4.10; J,cab,mi=de_pie(0,YS,-.92,[(.46,1.09,.42),(-.30,1.86,.16)],0.,man=[((.1,-.2,1),(0,-1,0),.4,.10),((0,1,.1),(0,0,1),.15,.18)])
    def cascos(q,f=True): e=esp(q); return np.minimum(cil(e,(.074,-.004,-.006),(.104,-.004,-.006),.040,.012),np.maximum(np.abs(np.hypot(q[...,0],q[...,1]-.030)-.112)-.009,np.maximum(np.abs(q[...,2]+.006)-.016,.02-q[...,1])))
    def pelo_a(q,f=True): x,y,z=q[...,0],q[...,1],q[...,2]; return np.maximum(elip(q,(0,.075,-.022),(.122,.112,.128)),np.maximum(.030+.25*np.maximum(z-.03,0)*1.5-y,-9.))-(.012*(fbm(q,46,3)-.5) if f else 0)
    def gaf(q,f=True): e=esp(q); return np.minimum(elip(e,(.033,.002,.088),(.030,.024,.010)),caps(e,(.058,.008,.080),(.082,.006,-.01),.0045))
    def cam(q,n,c,g): a=fbm(q,18,3); c,g=mezcla(c,g,np.abs(np.sin((q[...,0]+a*.2)*36))*np.abs(np.sin((q[...,1]+a*.2)*30))>.55,C(250,196,60)); return mezcla(c,g,np.hypot(rep(q[...,0],.11),rep(q[...,1],.10))<.018,C(40,160,150))
    civil(v,'caja','dj',J,cab,Cara(.4,(178,122,88),(40,30,26),barba=.4,bigote=1.,sonrisa=1.2,dientes=.9),C(208,52,80),C(56,72,110),mas=[(pelo_a,lambda q,n:(lambda c,g:(c*(.6+.8*fbm(q,46,3))[...,None],g))(*lleno(q,C(52,38,30),.12))),(cascos,lambda q,n:mezcla(*lleno(q,C(240,196,60),.45),np.abs(q[...,0])<.07,C(30,30,32),.4)),(gaf,lambda q,n:lleno(q,C(18,18,22),.52))],manga=.9,cuello=None,caras=2400,caras_c=1700,peso=.85,gordo=.25,h=.0125,cab_h=.0062,dibujo=cam,hi=(.14,.22,.17),centro=True)
    barandilla(v,'caja',[(1.26,4.10,-1.0),(1.26,4.10,-1.62),(-1.26,4.10,-1.62),(-1.26,4.10,-1.0)],.9,(.80,.62,.22),.022,.62,5)
    # escapes de chimenea
    for s in(1,-1): T('caja',[(s*1.12,1.4,2.75),(s*1.12,3.70,2.75),(s*1.16,3.88,2.62)],.085,(.70,.70,.70),.88,10)
    o=lambda *c:(lambda q:q+np.array(c)); v.guarda(lejos=5200,poses={'rueda':[(lambda q,s=s,z=z:q+np.array([s*XR,RR,z])) for s in(1,-1) for z in ZR],'bombo':[o(s*.60,y,TZ1+.02) for s in(1,-1) for y in(1.94,3.04)],'dj':o(*cab)}); print('dj',cab)
