#!/usr/bin/env python3
"""La Carroza de las Mil Campanas (diseño propio): torre de madera tallada en tres pisos sobre cuatro ruedas macizas, con sus dos músicos"""
from calle import *
MA=C(128,52,30); OR=(.92,.68,.26)
RR=.86; VIA,ZE=1.20,1.02
TI=[(.98,1.52,1.02,1.20),(1.70,2.20,1.06,1.20),(2.36,2.86,.98,1.12)]          # (y0, y1, radio abajo, radio arriba)
CO=[(1.60,1.32),(2.27,1.30),(2.95,1.34)]          # cornisas (alto, vuelo)
def oct_(p): r=np.hypot(p[...,0],p[...,2]); a=np.arctan2(p[...,0],p[...,2]); w=ang(a+0,8); return r*np.cos(w),r*np.sin(w),np.floor((a+math.pi/8)/(math.pi/4))
def elefante(u_,w):
    """silueta de elefante de perfil, de unos 0.2 de alto, con la trompa en alto"""
    e=lambda cx,cy,rx,ry:np.hypot((u_-cx)/rx,(w-cy)/ry)*min(rx,ry)-min(rx,ry); d=np.minimum(e(-.02,.01,.085,.060),e(.075,.040,.045,.045)); 
    for x in(-.075,-.035,.015,.050): d=np.minimum(d,caja2(u_-x,w+.055,.013,.045,.004))
    d=np.minimum(d,np.abs(np.hypot(u_-.105,w-.075)-.040)-.010+9.*((u_<.085)&(w<.08))); return np.maximum(d,-(e(.058,.040,.020,.030)+.012)*0-9.)
def loto(u_,w,r=.075):
    a=np.arctan2(u_,w+.03); q=np.hypot(u_,w+.03); return np.maximum(q-r*(.72+.28*np.abs(np.cos(a*3.5))),-.03-w)
def torre(p,f=True):
    d2,t,k=oct_(p); y=p[...,1]; d=9.
    for i,(y0,y1,r0,r1) in enumerate(TI):
        R=r0+(r1-r0)*np.clip((y-y0)/(y1-y0),0,1); q=np.maximum(d2-R,np.maximum(y0-.02-y,y-y1-.02))
        if f:
            h=R*math.tan(math.pi/8); ym=(y0+y1)/2; hh=(y1-y0)/2; m=caja2(t,y-ym,h-.085,hh-.075,.01); q=q+.030*ss(.0,-.012,m)          # panel hundido con marco
            nu=3; u_=rep(t,(h-.09)*2/nu); w=y-ym; fig=(elefante(u_/1.05,w+.0) if i==1 else(np.minimum(loto(u_,w+.02,.115),caja2(u_,w+.12,.07,.012,.003)) if i==0 else np.minimum(np.abs(np.hypot(u_,np.maximum(w-.02,0))-.085)-.012+9.*(w<-.14),loto(u_,w+.05,.070)))); q=np.where(m<0,q-.030*ss(.010,-.008,fig),q)
            q=np.where((np.abs(np.abs(t)-h)<.055)|((m>.012)&(m<.05)),q-.007*np.sin(y*math.tau/.075)*(np.abs(np.abs(t)-h)<.055),q)
        d=np.minimum(d,q)
    for yc,R in CO:
        s=1.-np.clip(np.abs(y-yc)/.085,0,1); q=np.maximum(d2-(R-.16+.16*np.sqrt(np.clip(1-((y-yc-.045)/.10)**2,0,1))),np.abs(y-yc)-.055); 
        if f: q=np.where(d2>R-.14,q+.020*ss(.35,.8,np.abs(np.sin(t*math.pi/.095)))*(y<yc+.01),q)
        d=np.minimum(d,q)
    d=np.minimum(d,np.maximum(d2-(1.34-.62*np.clip((y-2.99)/.20,0,1)),np.maximum(2.98-y,y-3.19))); d=np.minimum(d,np.maximum(d2-.62,np.maximum(3.15-y,y-3.48))); d=np.minimum(d,np.maximum(d2-.72,np.abs(y-3.50)-.035)); return d
def p_torre(p,n):
    d2,t,k=oct_(p); y=p[...,1]; q=p*V(1,.12,1); a=fbm(np.stack([t+k*2.3,y*.12,d2],-1),18,3,3); c,g=lleno(p,MA,.38); c=c*(.55+.60*a+.25*fbm(p,2,2))[...,None]; te=(y>2.99)&(n[...,1]>.4); c,g=mezcla(c,g,te,C(104,40,24)*(.8+.3*fbm(p,9,2))[...,None],.4)
    for i,(y0,y1,r0,r1) in enumerate(TI):
        R=r0+(r1-r0)*np.clip((y-y0)/(y1-y0),0,1); h=R*math.tan(math.pi/8); m=caja2(t,y-(y0+y1)/2,h-.085,(y1-y0)/2-.075,.01); en=(y>y0)&(y<y1); hond=en&(m<-.004)&(d2<R-.018); c,g=mezcla(c,g,hond*.75,C(58,22,16),.2); c,g=mezcla(c,g,en&(np.abs(m-.012)<.008),V(*OR),.70); 
    for yc,R in CO: c,g=mezcla(c,g,(np.abs(y-yc-.040)<.012)&(d2>R-.06),V(*OR),.70)
    c,g=mezcla(c,g,(np.abs(y-3.50)<.012)&(d2>.68),V(*OR),.7); return c,g
def chasis(p,f=True):
    e=esp(p); d=caja(p,(0,.90,0),(1.02,.07,1.42),.01); 
    for z in(ZE,-ZE): d=np.minimum(d,caja(p,(0,.74,z),(1.0,.12,.13),.01)); d=np.minimum(d,cil(p,(-1.42,RR,z),(1.42,RR,z),.075))
    d=np.minimum(d,caja(e,(.66,.78,0),(.09,.09,1.55),.01)); d=np.minimum(d,caja(p,(0,.985,1.36),(.80,.025,.34),.01)); d=np.minimum(d,caja(p,(0,.985,-1.36),(.80,.025,.34),.01))
    for s in(1,-1): ca=e-V(.66,.78,1.62*s); d=np.minimum(d,u(elip(ca,(0,.02,0),(.10,.12,.13)),elip(ca,(0,-.05,.10*s),(.045,.05,.09)),.03))
    return d
def rueda_m(p,f=True):
    x=np.abs(p[...,0]); r=np.hypot(p[...,1],p[...,2]); d=np.maximum(r-RR,x-.135+.03*ss(.5,1.,r/RR)*0); d=np.maximum(d,-9.); d=np.minimum(d,np.maximum(r-.15,x-.20)); d=np.minimum(d,np.maximum(r-.075,x-.27))
    if f:
        d=np.where((x>.1)&(r>.15),surco(d,rep(p[...,1]+.02,.29),.008,.012),d); d=np.where((x>.1),bulto(d,np.minimum(np.abs(p[...,2]-.30),np.abs(p[...,2]+.30))+9*(r>RR-.05),.040,.014),d); d=np.where(r>RR-.03,d+.006*(fbm(p,9,3)-.5),d)
    return d
def p_rue(p,n):
    r=np.hypot(p[...,1],p[...,2]); x=np.abs(p[...,0]); fi=np.floor((p[...,1]+.165)/.29); q=np.stack([p[...,0],p[...,1]*1.,p[...,2]*.08+fi*1.7],-1); a=fbm(q,18,3,3); c,g=lleno(p,C(140,66,38),.36); c=c*(.55+.7*a)[...,None]*(.85+.10*(fi%3))[...,None]; h=(x>.1)&(np.minimum(np.abs(p[...,2]-.30),np.abs(p[...,2]+.30))<.040)&(r<RR-.05); c,g=mezcla(c,g,h,C(52,48,48),.55); c,g=mezcla(c,g,h&(np.hypot(rep(p[...,1],.16),np.abs(p[...,2])-.30)<.018),C(150,146,140),.8); c,g=mezcla(c,g,r>RR-.018,C(72,68,66),.6); return mezcla(c,g,(r<.16)&(x>.13),C(60,56,54),.6)
def campana(v,parte,c,e=1.,l=6): torno_malla(v,parte,[(.0,0),(.022*e,-.005*e),(.030*e,-.045*e),(.046*e,-.070*e)],c,l,OR,.75)
if __name__=='__main__':
    E=1.36; v=Vehiculo('carroza',E,1536); T=lambda pts,r,c=(.34,.15,.10),g=.35,l=6,pa='caja':v.tubo(pa,pts,r,c,g,l)
    v.pon('caja',lambda p:torre(p,False),(-1.44,.92,-1.44),(1.44,3.58,1.44),.026,5600,p_torre,torre,.72,ao=.20); v.pon('caja',chasis,(-1.46,.58,-1.80),(1.46,1.08,1.80),.022,1700,lambda p,n:madera_(p,n,C(134,62,38),3,2),None,.45)
    v.pon('rueda',lambda p:rueda_m(p,False),(-.30,-RR-.03,-RR-.03),(.30,RR+.03,RR+.03),.020,900,p_rue,rueda_m,.75,ao=.12)
    # campanas: tres vueltas, cada una en su parte para que se balanceen
    for i,(yc,R) in enumerate(CO):
        for k in range(24):
            a=math.tau*k/24; w=(a+math.pi/8)%(math.pi/4)-math.pi/8; rr=(R-.07)/math.cos(w); campana(v,f'camp_{i}',(rr*math.sin(a),yc-.075,rr*math.cos(a)),1.25)
    # guirnaldas de flores, banderolas de las esquinas y el parasol de arriba
    FL=[(.96,.60,.08),(.95,.30,.06),(.98,.90,.80)]
    for k in range(8):
        a0,a1=math.tau*(k-.5)/8,math.tau*(k+.5)/8; r_=1.36/math.cos(math.pi/8)
        for j in range(9): t=j/8; q=np.array([r_*math.sin(a0),2.98,r_*math.cos(a0)])*(1-t)+np.array([r_*math.sin(a1),2.98,r_*math.cos(a1)])*t; bola_malla(v,'caja',(float(q[0]),float(q[1])-.17*4*t*(1-t)-.03,float(q[2])),.042,FL[(j+k)%3],5,4,.1)
        a=a0; T([(1.28*math.sin(a),3.02,1.28*math.cos(a)),(1.34*math.sin(a),3.62,1.34*math.cos(a))],.014,OR,.7,5); s_,c_=math.sin(a),math.cos(a); P=[(1.34*s_,3.60,1.34*c_),(1.33*s_,3.38,1.33*c_),(1.33*s_+.30*c_,3.50,1.33*c_-.30*s_)]
        for s in(1,-1): v.malla('caja',P,[(s*s_,0,s*c_)]*3,v._orienta(P,[(s*s_,0,s*c_)]*3,[[0,1,2]]),[(.90,.16,.12),(.96,.70,.10),(.10,.46,.30),(.16,.30,.62)][k%4],.08)
    T([(0,3.5,0),(0,4.05,0)],.035,OR,.75,8); n_=16
    for k in range(n_):
        a0,a1=math.tau*k/n_,math.tau*(k+1)/n_; A=lambda r,y,a:(r*math.sin(a),y,r*math.cos(a)); co=(.90,.66,.12) if k%2 else (.80,.14,.12); P=[A(0,4.36,a0),A(.50,4.22,a0),A(.50,4.22,a1),A(.86,4.00,a0),A(.86,4.00,a1),A(.86,3.86,a0),A(.86,3.86,a1)]; t=[[0,1,2],[1,3,4],[1,4,2],[3,5,6],[3,6,4]]; m_=(a0+a1)/2
        for s in(1,-1): N=[(s*.5*math.sin(m_),s*.86,s*.5*math.cos(m_))]*5+[(s*math.sin(m_),.1*s,s*math.cos(m_))]*2; v.malla('parasol',np.array(P)-[0,3.5+.004*(s<0),0],N,v._orienta(np.array(P),N,t),co,.12)
        campana(v,'parasol',tuple(np.array(A(.86,3.86,a0))-[0,3.5,0]),.9,5)
    torno_malla(v,'parasol',[(.0,.98),(.045,.93),(.02,.88),(.06,.84)],(0,0,0),8,OR,.8)
    # los músicos: tambor delante, trompeta larga detrás
    BL=C(236,230,214)
    J,c1=sentado(0,1.14,1.36,[(.20,1.30,1.72),(-.20,1.30,1.72)],[(.30,1.06,1.62),(-.30,1.06,1.62)],muslo=.42,pierna=.40,abre=.32,rod=(0,.3,.6),pie=(-.0,.1,1),man=[((-.2,-.2,1),(0,-1,0),.9,.10),((.2,-.2,1),(0,-1,0),.9,.10)]); civil(v,'caja','cab_0',J,c1,Cara(.5,(150,104,74),(24,20,18),bigote=.8,sonrisa=1.,dientes=.7),BL,BL*.95,(150,104,74),mas=[(lambda q,f:np.maximum(elip(q,(0,.085,-.010),(.112,.075,.128)),.040+.1*np.maximum(q[...,2],-.02)-q[...,1])+(.004*np.sin((q[...,1]+.35*np.abs(q[...,0]))*170) if f else 0),lambda q,n:tela(q,n,C(222,120,30),4))],caras=1900,caras_c=1300,peso=.62,gordo=.4,hi=(.15,.20,.18))
    v.pon('caja',lambda p:np.maximum(np.hypot(p[...,1]-1.18,p[...,2]-1.80)-(.125+.045*np.clip(1-(p[...,0]/.26)**2,0,1)),np.abs(p[...,0])-.26),(-.29,.98,1.60),(.29,1.38,2.0),.012,300,lambda p,n:mezcla(*mezcla(*madera_(p,n,C(150,40,30),3,0),np.abs(p[...,0])>.235,C(236,222,190),.2),np.abs(np.abs(p[...,0])-.20)<.012,V(*OR),.7),None,.8)
    J,c2=sentado(0,1.14,-1.42,[(.10,1.46,-1.70),(-.08,1.42,-1.66)],[(.30,1.06,-1.10),(-.30,1.06,-1.10)],muslo=.42,pierna=.40,abre=.32,rod=(0,.3,.6),pie=(0,.1,1),man=[((-.6,.1,-.6),(0,-1,0),1.6,.05),((.6,.1,-.6),(0,-1,0),1.6,.05)])
    def alrev(q): w=q.copy(); w[...,0]=-q[...,0]; w[...,2]=-2.78-q[...,2]; return w
    J2,c2=sentado(0,1.14,-1.36,[(.12,1.52,-1.02),(-.12,1.50,-.96)],[(.30,1.06,-1.10),(-.30,1.06,-1.10)],muslo=.42,pierna=.40,abre=.32,rod=(0,.3,.6),pie=(0,.1,1),man=[((-.5,.2,.6),(0,-1,0),2.0,.04),((.5,.2,.6),(0,-1,0),2.0,.04)]); w_=Vehiculo('x',E,64); civil(w_,'m','m',J2,c2,Cara(.6,(136,92,64),(30,26,24),barba=.6),C(222,130,40),BL*.95,(136,92,64),mas=[(lambda q,f:np.maximum(elip(q,(0,.085,-.010),(.112,.075,.128)),.040+.1*np.maximum(q[...,2],-.02)-q[...,1]),lambda q,n:tela(q,n,C(236,232,220),4))],caras=1900,caras_c=1300,peso=.62,gordo=.3,hi=(.15,.20,.18),centro=False)
    for ob in w_.ob:          # el de atrás, mirando hacia atrás: el mismo campo girado media vuelta
        f_,pi_,fi_=ob['f'],ob['pinta'],ob['fino']; gp=lambda p:np.stack([-p[...,0],p[...,1],-2.72-p[...,2]],-1); lo,hi=ob['lo'],ob['hi']; v.pon('caja',lambda p,f_=f_:f_(gp(p)),(-hi[0],lo[1],-2.72-hi[2]),(-lo[0],hi[1],-2.72-lo[2]),ob['h'],ob['caras'],lambda p,n,pi_=pi_:pi_(gp(p),n*V(-1,1,-1)),lambda p,fi_=fi_:fi_(gp(p)),ob.get('peso',.7),ao=.06)
    T([(0,1.72,-1.50),(0,1.78,-1.85),(0,1.98,-2.35),(0,2.12,-2.62)],[.012,.016,.022,.030],OR,.8,8); torno_malla(v,'caja',[(.030,0),(.05,.05),(.13,.10)],(0,2.12,-2.62),10,OR,.8)
    # sogas y campana gorda delante
    for s in(1,-1): T([(s*.66,.80,1.72),(s*.50,.62,2.3),(s*.42,.40,2.9)],.030,(.72,.60,.40),.1)
    o=lambda c:(lambda q:q+np.array(c)*E); v.guarda(lejos=3600,poses={'cab_0':o(c1),'parasol':o((0,3.5,0)),'rueda':[o((s*VIA,RR,z)) for z in(ZE,-ZE) for s in(1,-1)]}); print('cab',[round(float(a)*E,4) for a in c1])
