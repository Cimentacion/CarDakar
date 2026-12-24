#!/usr/bin/env python3
"""La Sirena de Paco (diseño propio): barca de madera enorme, ocho remeros de la playa en tanga y el patrón dándole al bombo"""
from orugas import *
AZU=C(28,92,160); BLA=C(232,228,214); ROJ=C(186,42,34); MAD=C(150,104,62)
def gz(z): return .92+.36*np.clip(z/4.6,0,1)**2.2+.16*np.clip(-z/4.4,0,1)**2
def kz(z): return .10+.74*np.clip((z-1.8)/2.9,0,1)**2.4+.18*np.clip((-z-2.6)/1.8,0,1)**2
def wz(z): return it(z,[-4.40,-3.4,-2.,0.,1.4,2.6,3.6,4.2,4.62],[.62,.90,1.11,1.18,1.13,.93,.60,.32,.03])
def costado(p,f=True):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; g,k,w=gz(z),kz(z),wz(z); t=np.clip((y-k)/(g-k),0,1); W=w*(1-(1-t)**2.4)**.62; d=(x-W)*.80
    if f: d=d+.013*((t*7)%1.)*(t<.93)
    return d,g,k,w,t
def casco(p,f=True):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; d,g,k,w,t=costado(p,f); o=np.maximum(np.maximum(d,(k-y)*.9),np.maximum(y-g,np.maximum(-4.40-z,z-4.66))); de=np.maximum(np.maximum(costado(p,False)[0]+.075,.36-y),np.maximum(-4.30-z,z-4.45)); o=res(o,de,.006)
    r=np.maximum(np.abs(x-w*.985)-.045,np.abs(y-g+.005)-.028); r=np.maximum(r,np.maximum(-4.42-z,z-4.55)); o=np.minimum(o,r)          # regala
    o=np.minimum(o,np.maximum(np.abs(x)-.045,np.maximum(np.abs(z-(4.52+.10*(y-.5)))-.10,np.maximum(y-1.60,.55-y))))          # roda
    o=np.minimum(o,np.maximum(np.maximum(x-.04,np.abs(y-(k-.03))-.05),np.maximum(-4.3-z,z-4.4)))
    for zz in np.arange(-3.6,3.8,.62): o=np.minimum(o,np.maximum(np.maximum(np.abs(z-zz)-.025,np.maximum(y-g,.34-y)),np.maximum(costado(p,False)[0]+.045,-costado(p,False)[0]-.115)))          # cuadernas
    if f: o=np.where((y<.42)&(x<w-.1),surco(o,rep(p[...,0],.16),.006,.008),o)
    return o
def madera(p,n,col,s=0,eje=2):
    q=p.copy(); q[...,eje]*=.07; a=fbm(q,22,s,3); b=fbm(p,2.2,s+1); c,g=lleno(p,col,.16); return c*(.58+.55*a+.30*b)[...,None],g+.08*a
def p_casco(p,n):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; d,g_,k,w,t=costado(p,False); fu=(d>-.040); c,g=madera(p,n,MAD,3); T=lambda col,m:(np.broadcast_to(col,p.shape)*(.82+.30*fbm(p*V(1,1,.2),7,4))[...,None],m)
    des=ss(.60,.66,fbm(p*V(1,2,.5),6,9)*.6+fbm(p,19,3)*.4)
    for a,b,col in((.0,.30,ROJ),(.30,.62,BLA),(.62,.93,AZU)): c,g=mezcla(c,g,fu*(t>=a)*(t<b)*(1-des),T(col,0)[0],.30)
    c,g=mezcla(c,g,(np.abs(y-g_+.005)<.034)&(np.abs(x-w*.985)<.05),T(C(236,176,44),0)[0]*(1-.35*des)[...,None],.32); li=((t*7)%1.); c=c*(1-.45*ss(.10,.0,li)*fu)[...,None]
    rx=np.where(p[...,0]>0,-z,z); sg=np.where(p[...,0]>0,-1,1); c,g=mezcla(c,g,fu*(np.abs(n[...,0])>.35)*rotulo(rx,y,'LA SIRENA DE PACO',.185,sg*.55,.80),C(250,246,232),.30)
    e=np.hypot((z-3.45)/1.5,(y-.93)); c,g=mezcla(c,g,fu*(e<.145)*(x>.2),C(246,244,236),.35); c,g=mezcla(c,g,fu*(np.hypot((z-3.52)/1.2,(y-.93))<.080)*(x>.2),C(22,24,30),.40); c,g=mezcla(c,g,fu*(np.abs(e-.150)<.014)*(x>.2),C(24,26,34),.3)
    return mezcla(c,g,(y<.44)*(1-fu)*ss(.4,.7,fbm(p,3,8))*.5,C(70,52,36),.35)
BZ=(2.30,1.05,-.20,-1.45); HX=.50; HY=.90
def bancos(p):
    d=9.
    for zz in BZ: d=np.minimum(d,caja(p,(0,.775,zz),(float(wz(np.float32(zz)))-.08,.030,.19),.008))
    d=np.minimum(d,np.maximum(np.maximum(np.abs(p[...,1]-.62)-.028,np.abs(p[...,2]+3.42)-.82),np.minimum(costado(p,False)[0]+.06,9.))); d=np.minimum(d,np.maximum(np.maximum(np.abs(p[...,1]-.98)-.02,np.abs(p[...,0])-(wz(p[...,2])-.04)),np.maximum(3.2-p[...,2],p[...,2]-4.35)))
    e=esp(p)
    for zz in BZ: d=np.minimum(d,np.minimum(caja(e,(1.15,.97,zz-.50),(.045,.05,.14),.01),caja(e,(.5,.43,zz-.92),(.26,.045,.05),.01)))
    return d
# ---------------------------------------------------------------- los remeros (en sus ejes: cadera en el cero, mirando a +z)
TIPOS=[dict(piel=(204,150,118),gordo=1.15,ancho=1.10,tan=C(232,36,60),pelos=1.),dict(piel=(232,182,154),gordo=.0,ancho=.86,tan=C(120,236,40),pelos=.0),dict(piel=(158,102,68),gordo=.05,ancho=1.16,tan=C(240,190,50),pelos=.0),dict(piel=(222,128,102),gordo=.9,ancho=1.04,tan=C(250,120,190),pelos=.35)]
CARAS=[Cara(.62,TIPOS[0]['piel'],(40,32,28),calvo=.95,barba=.5,sonrisa=.6,cejas=1.6,bigote=1.),Cara(.35,TIPOS[1]['piel'],(150,92,46),corte=.9,sonrisa=1.2,dientes=.9),Cara(.45,TIPOS[2]['piel'],(26,20,18),corte=.0,barba=.35,sonrisa=.8,dientes=1.),Cara(.92,TIPOS[3]['piel'],(236,234,228),calvo=1.,barba=1.,sonrisa=.5)]
def pose(): return sentado(0,0,0,[(.12,.24,.50),(-.12,.24,.50)],[(.12,-.38,.82),(-.12,-.38,.82)],muslo=.43,pierna=.46,abre=.09,pie=(0,.35,1))
def carne_t(P_,p,t,J):
    d=P_.tronco(p,.0); r=loc(p,P_.bq); q=loc(p,P_.bp); e=esp(q); g=t['gordo']
    if g>.5: d=u(d,elip(r,(0,.115,.105),(.175,.150,.165)),.05); d=u(d,elip(e,(.078,-.035,.092),(.070,.055,.050)),.03); d=res(d,bola(r,(0,.105,.278),.014),.012)
    if t['ancho']>1.12: d=u(d,elip(e,(.080,.035,.082),(.080,.058,.040)),.018); d=u(d,elip(e,(.130,.06,-.05),(.07,.11,.05)),.03)
    return u(d,P_.cadera(p,-.012),.05)
def tanga(r,t):
    """máscara del tanga en ejes de la cadera"""
    x=np.abs(r[...,0]);y=r[...,1];z=r[...,2]; ba=np.abs(y-.040-.03*ss(.0,.16,x))<.011; tr=(z>.0)&(y<.045)&(x<.018+.62*np.clip(y+.095,0,1)); at=(z<.02)&(x<.010)&(y<.05); return ba|tr|at
def piernas(P_,p,t,J,f=True):
    r=loc(p,P_.bq); d=P_.cadera(p,.004+.018*t['gordo']); e=esp(r); d=u(d,elip(e,(.078,-.020,-.068),(.088,.092,.080)),.012); k_=1+.18*t['gordo']
    for k in(0,1):
        d=u(d,P_.pernera(p,k,2.,.004,(.084*k_,.056,.050,.036)),.03); to=V(*J['to'][k]); d=u(d,u(caps(p,tuple(to+V(0,-.035,-.03)),tuple(to+V(0,-.045,.12)),.030,.026),elip(p,tuple(to+V(0,-.050,.155)),(.042,.018,.042)),.02),.02)
    d=u(d,elip(r,(0,-.045,.090),(.040,.045,.040)),.03)
    return d-.004*tanga(r,t) if f else d
def p_piel(t,s=0):
    def h(p,n): c,g=lleno(p,C(*t['piel'])*V(.97,.95,.94),.24); a=fbm(p,14,2+s); b=fbm(p,3,s); return c*(.84+.20*a+.12*b)[...,None],g
    return h
def p_torso(P_,t,i):
    ph=p_piel(t,i)
    def h(p,n):
        c,g=ph(p,n); q=loc(p,P_.bp); r=loc(p,P_.bq); x=q[...,0];y=q[...,1];z=q[...,2]; ax=np.abs(x); c,g=mezcla(c,g,(np.hypot(ax-.083,y+.012)<.015)*(z>.03),C(*t['piel'])*V(.72,.52,.50),.2)
        if t['pelos']: k=ss(.13,.02,np.hypot(x*.9,(y-.02)*.9))+ss(.045,.0,ax)*(y<.02); c,g=mezcla(c,g,np.clip(k,0,1)*(z>.02)*ss(.42,.60,ruido(p*V(1,.5,1),210,3))*.8*t['pelos'],C(44,34,30) if t['pelos']>.5 else C(236,232,226),.1)
        if i==1: c,g=mezcla(c,g,(z>.02)*rotulo(x,y,'MADRE',.034,-.0,.045),C(40,60,92),.2); c,g=mezcla(c,g,(z<-.02)*(ss(.008,.004,np.abs(np.hypot(x,y-.02)-.055))+ss(.007,.003,ax)*(np.abs(y+.03)<.09)+ss(.007,.003,np.abs(y+.0-.0))*(ax<.05)),C(40,60,92),.2)
        if i==3: m=(ax<.085+.05*ss(.02,-.08,y))&(y<.10-.0*ax)|((ax>.055)&(ax<.095)&(y>.05)); c,g=mezcla(c,g,m*.75,C(246,206,184),.22)          # la marca de la camiseta
        return mezcla(c,g,tanga(r,t)*(r[...,1]<.06),t['tan'],.30)
    return h
def p_pier(P_,t,i):
    ph=p_piel(t,i+4)
    def h(p,n):
        c,g=ph(p,n); r=loc(p,P_.bq); m=tanga(r,t); co=np.broadcast_to(t['tan'],p.shape).copy()
        if i==2: co=np.where((ruido(p,60,3)>.60)[...,None],C(60,36,20),co)
        if t['pelos']>.5: c,g=mezcla(c,g,ss(.55,.68,ruido(p*V(1,.4,1),190,5))*.45*(p[...,2]>.2),C(44,34,30),.1)
        return mezcla(c,g,m,co,.34)
    return h
def gafas_sol(q,fino=True): e=esp(q); d=elip(gira(e,'y',.18,(.034,0,.085)),(.034,.004,.0885),(.026,.021,.009)); d=np.minimum(d,caps(q,(-.012,.010,.098),(.012,.010,.098),.003)); return np.minimum(d,caps(e,(.058,.008,.080),(.082,.006,-.01),.0035))
def gorro_nat(q,fino=True): x,y,z=q[...,0],q[...,1],q[...,2]; d=elip(q,(0,.036,-.014),(.083,.099,.104)); return np.maximum(d,.040-y-.25*np.minimum(z,.02)*-1.)
def gafas_nat(q,fino=True): e=esp(q); d=elip(e,(.032,.074,.082),(.022,.017,.014)); x,y,z=q[...,0],q[...,1],q[...,2]; b=np.maximum(elip(q,(0,.036,-.014),(.087,.103,.108)),np.abs(y-.072+.0*z)-.008); return np.minimum(d,b)
def panuelo(q,fino=True): x,y,z=q[...,0],q[...,1],q[...,2]; d=elip(q,(0,.034,-.014),(.088,.100,.109)); d=np.maximum(d,.050-y+.35*np.minimum(z,.0)); return np.minimum(d,elip(q,(.0,.015,-.128),(.030,.020,.018)))
def capitan(q,fino=True): x,y,z=q[...,0],q[...,1],q[...,2]; d=np.maximum(elip(q,(0,.065,-.010),(.091,.090,.112)),.052-y); d=u(d,elip(gira(q,'x',.12,(0,.12,0)),(0,.128,.004),(.122,.034,.138)),.012); vi=np.maximum(np.maximum(np.hypot(x/1.1,z-.055)-.092,np.abs(y-.054+.35*np.maximum(z-.08,0))-.004),.075-z); return np.minimum(d,vi)
if __name__=='__main__':
    E=1.45; v=Vehiculo('patera',E,2048); f0=lambda f:(lambda p:f(p,False)); T=lambda pts,r,c=(.72,.72,.74),g=.5,l=6:v.tubo('caja',pts,r,c,g,l)
    v.pon('caja',f0(casco),(-1.30,.02,-4.50),(1.30,1.66,4.80),.024,5200,p_casco,casco,.62,ao=.16)
    v.pon('caja',bancos,(-1.25,.36,-4.1),(1.25,1.06,4.36),.016,1500,lambda p,n:madera(p,n,C(176,128,80),5,0),None,.5,ao=.10)
    J,cab=pose()
    for i,t in enumerate(TIPOS):
        P_=Persona(J,CARAS[i],cab,(0,-.06,1),(0,1,.02),t['ancho'],0.,0.); z0=BZ[i]
        # piernas: fijas en su banco, una a cada lado
        def lo(p,z0=z0): q=p.copy(); q[...,0]=np.abs(p[...,0])-HX; q[...,1]=p[...,1]-HY; q[...,2]=z0-p[...,2]; return q
        fp=lambda p,P_=P_,t=t,lo=lo:piernas(P_,lo(p),t,J); pp=p_pier(P_,t,i)
        v.pon('caja',lambda p,P_=P_,t=t,lo=lo:piernas(P_,lo(p),t,J,False),(-.88,.38,z0-1.10),(.88,1.08,z0+.26),.0145,1150,lambda p,n,pp=pp,lo=lo:pp(lo(p),n),fp,.62,ao=.08)
        ft=lambda p,P_=P_,t=t:carne_t(P_,p,t,J); v.pon(f'torso_{i}',ft,(-.34,-.13,-.24),(.34,.52,.36),.0125,860,p_torso(P_,t,i),None,.85,ao=.07)
        so=[None,[(panuelo,lambda q,n:mezcla(*tela(q,n,C(200,34,40),3),(np.hypot(rep(q[...,0],.034),rep(q[...,1],.034))<.007),C(250,246,240),.05))],[(gafas_sol,lambda q,n:lleno(q,C(16,16,20),.52))],[(gorro_nat,lambda q,n:mezcla(*lleno(q,C(40,120,210),.45),np.abs(q[...,0])<.012,C(246,246,246),.45)),(gafas_nat,lambda q,n:lleno(q,C(24,26,30),.5))]][i]
        P_.pon_cabeza(v,f'torso_{i}',1150,1.5,.0056,mas=so,centro=False)
        r_=[(.060,.047),(.042,.036),(.064,.052),(.056,.045)][i]; v.pon(f'brazo_{i}',lambda p,r_=r_:u(caps(p,(0,0,0),(0,-.27,0),r_[0],r_[1]),elip(p,(0,-.02,0),(r_[0]*1.12,.075,r_[0]*1.12)),.02),(-.10,-.36,-.10),(.10,.12,.10),.0125,150,p_piel(t,i),None,.7,ao=.04)
        v.pon(f'ante_{i}',lambda p,r_=r_:u(caps(p,(0,0,0),(0,-.265,0),r_[1]*.98,.030),agarre(p,(0,-.335,-.034),(1,0,0),(0,0,1),.018),.016),(-.08,-.42,-.12),(.08,.08,.10),.0085,330,p_piel(t,i),None,.85,ao=.03)
    # el remo: tolete en el cero, la pala hacia +x
    v.tubo('remo',[(-.86,0,0),(-.62,0,0),(-.60,0,0),(1.62,0,0)],[.018,.019,.027,.024],(.62,.44,.27),.25,7); v.tubo('remo',[(-.10,0,0),(.10,0,0)],.034,(.22,.16,.12),.2,8)
    P=np.array([(1.55,.0,.03),(1.75,.0,.10),(2.28,.0,.115),(2.30,.0,-.115),(1.75,.0,-.10),(1.55,.0,-.03)]); 
    for s in(1,-1): Q=P+[0,s*.010,0]; N=[(0,s,0)]*6; v.malla('remo',Q,N,v._orienta(Q,N,[[0,1,2],[0,2,3],[0,3,4],[0,4,5]]),[(.90,.88,.80) if q[0]<2.0 else (.74,.16,.13) for q in P],.3)
    # el patrón, de pie a popa con su bombo
    tp=dict(piel=(198,136,104),gordo=1.2,ancho=1.06,tan=C(36,60,200),pelos=.8); JC,cc,mm_=de_pie(0,.655,-3.42,[(.30,1.02,.34),(-.265,1.02,.10)],0.); JC['mira']=(0,.02,1); PC=Persona(JC,Cara(.72,tp['piel'],(120,116,112),calvo=.9,barba=1.,sonrisa=1.,dientes=.8),cc,(0,.02,1),(0,1,.02),1.06)
    def fpat(p,f=True):
        r=loc(p,PC.bq); d=carne_t(PC,p,tp,JC); d=u(d,PC.cadera(p,.022),.05); e=esp(r); d=u(d,elip(e,(.080,-.045,-.075),(.095,.100,.085)),.012)
        for k in(0,1):
            d=u(d,PC.pernera(p,k,2.,.006,(.098,.066,.058,.040)),.03); to=V(*JC['to'][k]); d=u(d,u(caps(p,tuple(to+V(0,-.035,-.03)),tuple(to+V(0,-.05,.10)),.034,.028),elip(p,tuple(to+V(0,-.058,.150)),(.044,.020,.045)),.02),.02)
        d=u(d,elip(r,(0,-.045,.095),(.042,.047,.042)),.03); d=u(d,PC.manga(p,1,2.,.006),.03); d=u(d,abierta(p,JC['mu'][1],(.6,-.5,.5),(1,0,.2),1.,-1,1.1,.05),.014); return d-.004*tanga(r,tp) if f else d
    pt=p_torso(PC,tp,0); v.pon('caja',lambda p:fpat(p,False),(-.55,.60,-3.80),(.40,2.14,-3.02),.0135,2300,lambda p,n:mezcla(*pt(p,n),tanga(loc(p,PC.bq),tp),tp['tan'],.34),fpat,.75,ao=.08)
    PC.pon_cabeza(v,'patron',1700,1.7,mas=[(capitan,lambda q,n:mezcla(*mezcla(*lleno(q,C(240,240,236),.2),(q[...,1]<.098)&(q[...,2]<.095),C(24,30,54),.2),(q[...,2]>.085)&(q[...,1]<.068),C(18,18,22),.5))],hi=(.15,.20,.19))
    ho=V(*JC['ho'][0]); fm=lambda p:u(u(caps(p,(0,0,0),(.05,-.20,.17),.062,.050),caps(p,(.05,-.20,.17),(.03,-.05,.38),.049,.033),.02),agarre(p,(.03,-.02,.45),(0,.75,.66),(1,0,0),.013),.014)
    v.pon('maza',lambda p:fm(p),(-.10,-.32,-.10),(.16,.12,.56),.0105,520,p_piel(tp,3),None,.8,ao=.04); v.tubo('maza',[(.03,-.075,.402),(.03,.16,.61)],.011,(.70,.52,.34),.3,6); bola_=V(.03,.19,.635)
    from choque import bola_malla; bola_malla(v,'maza',tuple(float(a) for a in bola_),.062,(.90,.86,.78),8,6)
    # bombo, nevera, sombrilla y toalla
    v.pon('caja',lambda p:np.minimum(cil(p,(.13,1.02,-2.80),(.13,1.40,-2.80),.36,.012),np.minimum(cil(p,(.13,1.01,-2.80),(.13,1.05,-2.80),.375,.008),cil(p,(.13,1.37,-2.80),(.13,1.41,-2.80),.375,.008))),(-.30,.96,-3.22),(.56,1.46,-2.38),.015,520,lambda p,n:mezcla(*mezcla(*lleno(p,C(176,30,34),.42),(p[...,1]>1.395)|(p[...,1]<1.02),C(238,228,204),.2),(np.abs(np.hypot(p[...,0]-.13,p[...,2]+2.62)-.37)<.010),C(230,200,90),.6),None,.6)
    for a in range(3): t=a*2.094+.3; T([(.13+.10*math.sin(t),1.02,-2.80+.10*math.cos(t)),(.13+.34*math.sin(t),.62,-2.80+.34*math.cos(t))],.014)
    v.pon('caja',lambda p:np.minimum(caja(p,(-.45,.80,-3.05),(.17,.14,.24),.03),caja(p,(-.45,.965,-3.05),(.178,.030,.248),.015)),(-.68,.62,-3.34),(-.22,1.04,-2.76),.014,300,lambda p,n:mezcla(*lleno(p,C(40,108,190),.3),p[...,1]>.937,C(240,240,238),.35),None,.6)
    X0,Z0=.0,3.62; T([(X0,.98,Z0),(X0+.05,2.75,Z0-.10)],.018); c0=V(X0+.05,2.80,Z0-.10); n_=8
    for k in range(n_*2):
        a0,a1=math.tau*k/(n_*2),math.tau*(k+1)/(n_*2); R_=1.05; P0=np.array([c0,c0+V(R_*.55*math.sin(a0),-.10,R_*.55*math.cos(a0)),c0+V(R_*.55*math.sin(a1),-.10,R_*.55*math.cos(a1)),c0+V(R_*math.sin(a0),-.36,R_*math.cos(a0)),c0+V(R_*math.sin(a1),-.36,R_*math.cos(a1))]); co=(.93,.90,.84) if (k//2)%2 else (.90,.42,.10)
        for s in(1,-1): N=[(math.sin((a0+a1)/2)*.35*s,.93*s,math.cos((a0+a1)/2)*.35*s)]*5; v.malla('caja',P0-[0,.006*(s<0),0],N,v._orienta(P0,N,[[0,1,2],[1,3,4],[1,4,2]]),co,.12)
    o=lambda c:(lambda q:q+np.array(c)*E)
    def tr(c,ry=True): return lambda q:(q*[-1,1,-1]+np.array(c)*E,lambda n:n*[-1,1,-1])
    po={'patron':o(cc),'maza':o(ho)}
    for i in range(4): po[f'torso_{i}']=[tr((s*HX,HY,BZ[i])) for s in(1,-1)]
    def rem(s,z): 
        def h(q): a=.25; w=q.copy(); w[:,0]=s*(q[:,0]*math.cos(a)+q[:,1]*math.sin(a)); w[:,1]=-q[:,0]*math.sin(a)+q[:,1]*math.cos(a); return w+np.array([s*1.17,1.02,z-.5])*E
        return h
    po['remo']=[rem(s,z) for z in BZ for s in(1,-1)]
    v.guarda(lejos=3600,poses=po); print('patron',[round(float(a)*E,4) for a in cc],'maza',[round(float(a)*E,4) for a in ho],'hombros',J['ho'],'cab',cab)
