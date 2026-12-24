#!/usr/bin/env python3
"""La Barbacoa de Bob (diseño propio): remolque ahumador de hierro negro y Bob, que da la vuelta a las hamburguesas mientras se come una.
El cero, en el suelo bajo el eje; +z hacia el coche. Bob va aparte, con el cero en sus pies y mirando a +z."""
from calle import *
from choque import estrella
NG=C(34,34,36); BX,BY,BR,Z0,Z1=-.34,1.34,.47,-1.12,.86          # el barril, tumbado
def hierro(p,n,s=0,br=.34): c,g=lleno(p,NG,br); a=fbm(p,6,s); c=c*(.7+.7*a)[...,None]; c,g=mezcla(c,g,ss(.60,.76,fbm(p,13,s+4))*.55,C(112,64,40),.1); return mezcla(c,g,ss(.62,.8,fbm(p*V(1,.3,1),9,s+9))*.4,C(120,112,104),.12)
def plataforma(p,f=True):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; d=caja(p,(0,.56,-.15),(.86,.022,1.62),.006); d=np.minimum(d,np.maximum(caja2(p[...,0],z+.15,.87,1.63,.01),np.abs(y-.52)-.055)); d=res(d,np.maximum(caja2(p[...,0],z+.15,.82,1.58,.01),np.abs(y-.48)-.055),.004)
    gb=np.maximum(np.maximum(np.maximum(np.abs(z)-.46,y-.72),.24-y)*0+poli(z,y,[(-.50,.40),(-.34,.70),(.34,.70),(.50,.40),(.47,.38),(.32,.67),(-.32,.67),(-.47,.38)],0.),np.abs(x-1.00)-.12); d=np.minimum(d,gb)
    d=np.minimum(d,caja(p,(0,.42,-.15),(.50,.05,1.50),.01)*1.); return d
def p_pla(p,n):
    c,g=hierro(p,n,2); y=p[...,1]; to=(n[...,1]>.6)&(y>.56)&(np.abs(p[...,0])<.86); lag=np.minimum(np.abs(rep(p[...,0]+p[...,2],.09)),np.abs(rep(p[...,0]-p[...,2],.09)))<.010; c,g=mezcla(c,g,to&lag,C(96,96,98),.5); at=(p[...,2]<-1.76)&(n[...,2]<-.5); c,g=mezcla(c,g,at*rotulo(-p[...,0],y,"BOB'S BARBECUE",.075,0,.520),C(250,246,236),.3); la=(np.abs(p[...,0])>.85)&(np.abs(n[...,0])>.6)&(y<.60); rx=np.where(p[...,0]>0,-p[...,2],p[...,2]); return mezcla(c,g,la*rotulo(rx,y,'¡TODO LO QUE PUEDAS COMER!',.066,np.where(p[...,0]>0,-.88,.88)*0+np.where(p[...,0]>0,1.05,-1.05),.520),C(250,196,40),.3)
def ahumador(p,f=True):
    q=p-V(BX,BY,0); x,y,z=q[...,0],q[...,1],q[...,2]; r=np.hypot(x,y); a=np.arctan2(y,x); zc,hz=(Z0+Z1)/2,(Z1-Z0)/2; d=np.maximum(np.abs(r-BR)-.016,np.abs(z-zc)-hz); d=np.minimum(d,np.maximum(r-BR,np.abs(np.abs(z-zc)-hz)-.018)); lid=np.maximum(np.maximum(.10-y,-(x+.02*0)-9.),np.abs(z-zc)-hz+.10); d=res(d,np.maximum(lid,np.maximum(BR*.0-x-.34,-9.)),.004)          # abierto por arriba, del lado del cocinero
    d=np.minimum(d,np.maximum(np.abs(np.abs(z-zc)-hz+.02)-.014,np.abs(r-BR)-.030)); d=np.minimum(d,caja(q,(0,.055,zc),(.44,.010,hz-.03),.004))          # parrilla
    # la tapa, abierta hacia atrás, girada alrededor de su bisagra
    h=V(-.42,.20,0); t=1.75; X=x-h[0]; Y=y-h[1]; u_=X*math.cos(t)-Y*math.sin(t)*-1; w_=-X*math.sin(t)+Y*math.cos(t); X2=u_+h[0]; Y2=w_+h[1]; r2=np.hypot(X2,Y2); ta=np.maximum(np.maximum(np.abs(r2-BR-.02)-.012,.12-Y2),np.abs(z-zc)-hz+.11); d=np.minimum(d,ta); d=np.minimum(d,np.maximum(np.maximum(r2-BR-.02,.12-Y2),np.abs(np.abs(z-zc)-hz+.12)-.010))
    # cajón del fuego detrás, con su portezuela, y patas
    fb=caja(p,(BX,1.02,Z0-.27),(.33,.34,.27),.012); fb=res(fb,np.maximum(caja2(p[...,0]-BX,p[...,1]-1.02,.20,.17,.02),p[...,2]-Z0+.36),.004); d=np.minimum(d,fb)
    for zz in(Z0+.16,Z1-.16): d=np.minimum(d,np.maximum(np.maximum(caja2(p[...,0]-BX,p[...,1]-.72,.26+.10*np.clip((.9-p[...,1])/.4,0,1),.16,.01),-caja2(p[...,0]-BX,p[...,1]-.68,.17,.11,.01)),np.abs(p[...,2]-zz)-.03))
    return np.minimum(d,caja(p,(BX+.60,BY-.04,zc),(.13,.014,hz-.06),.006))          # tabla de trabajo
def p_ahu(p,n):
    c,g=hierro(p,n,5); q=p-V(BX,BY,0); r=np.hypot(q[...,0],q[...,1]); zc,hz=(Z0+Z1)/2,(Z1-Z0)/2; de=(r<BR-.006)&(np.abs(p[...,2]-zc)<hz); y=q[...,1]
    c,g=mezcla(c,g,de&(y<.05),np.where((ruido(p,26,3)>.5)[...,None],C(255,112,24),C(60,20,12)),.1); re=de&(np.abs(y-.055)<.022); c,g=mezcla(c,g,re,np.where((np.abs(rep(p[...,2],.05))<.012)[...,None],C(170,170,172),C(150,44,18)),.5)
    # lo que hay en la parrilla: hamburguesas, salchichas y costillas
    k=re&(n[...,1]>.4); u_=rep(p[...,2]+.02,.21); w_=rep(q[...,0]+.10,.21); h=np.hypot(u_,w_); ha=(p[...,2]>-.55)&(h<.082); c,g=mezcla(c,g,k&ha,C(96,48,28)*(.7+.6*fbm(p,30,2))[...,None],.45); c,g=mezcla(c,g,k&ha&(np.abs(rep(w_,.045))<.007),C(40,20,14),.3); sa=(p[...,2]<=-.55); lo=caja2(rep(p[...,2]+.0,.07),q[...,0]-.05,.020,.17,.02); c,g=mezcla(c,g,k&sa&(lo<0),C(176,66,34),.5)
    c,g=mezcla(c,g,(p[...,2]<Z0-.18)&(caja2(p[...,0]-BX,p[...,1]-1.02,.19,.16,.02)<0)&(p[...,2]>Z0-.50),np.where((ruido(p,20,3)>.42)[...,None],C(255,140,36),C(150,40,12)),.1)
    m=madera_(p,n,C(176,120,72),4,0); t=(np.abs(q[...,0]-.60)<.135)&(np.abs(p[...,1]-BY+.04)<.03); c=np.where(t[...,None],m[0],c); g=np.where(t,m[1],g); la=(q[...,0]>.2)&(r>BR-.01)&(y<.04); a=np.arctan2(y,q[...,0]); return mezcla(c,g,la*rotulo(-p[...,2],a*BR,'BOB',.22,-zc+.0,-.21),C(232,226,214),.3)
SK=(236,160,132)
def bob(v,E):
    ho=[(.255,1.42,-.01),(-.255,1.42,-.01)]; J=dict(pel=(0,1.00,0),pec=(0,1.27,-.01),cue=(0,1.47,.01),mira=(0,0,1),ho=ho,co=[(.46,1.22,.10),(-.46,1.22,.02)],mu=[(.30,1.415,.36),(-.40,1.10,.30)],ca=[(.13,.95,0),(-.13,.95,0)],ro=[(.20,.52,.03),(-.20,.52,.03)],to=[(.22,.085,-.02),(-.22,.085,-.02)],pie=[(.25,0,1),(-.25,0,1)]); J['bar']=[((.27,1.50,.44),(-.35,0,.94),(.6,-.5,.3),-1),None]; J['rb']=.075
    ca=Cara(.5,SK,(150,104,62),barba=.55,bigote=1.1,sonrisa=1.1,dientes=.8,cejas=1.1,e=1.12); P_=Persona(J,ca,(0,1.665,.055),(0,.02,1),(0,1,0),1.36,2.3); R1_=(.088,.074,.064,.040); RP=(.150,.108,.098,.054); A=Ropa()
    def torso(p,gr): d=u(P_.tronco(p,gr),P_.cadera(p,gr+.03),.06); d=u(d,elip(p,(0,1.10,.155),(.325+gr,.270+gr,.285+gr)),.07); d=u(d,elip(p,(0,1.07,-.04),(.315+gr,.190+gr,.190+gr)),.07); return u(d,elip(esp(p),(.105,1.31,.150),(.105+gr,.080+gr,.090+gr)),.05)
    def cam(p,f):
        d=torso(p,.006); d=u(d,P_.manga(p,0,.72,.022,R1_),.04); d=u(d,P_.manga(p,1,.42,.024,R1_),.04); return d-(caida(p,.007,20,3) if f else 0)
    def pan(p,f):
        d=P_.cadera(p,.050); 
        for k in(0,1): d=u(d,P_.pernera(p,k,.92,.030,RP),.05)
        return np.maximum(d,p[...,1]-1.02)-(caida(p,.007,20,5) if f else 0)
    def man(p,f): d=np.maximum(np.maximum(torso(p,.022),.03-p[...,2]),np.maximum(np.abs(p[...,0])-.17-.12*ss(1.36,1.18,p[...,1]),np.maximum(p[...,1]-1.385,.70-p[...,1]))); fa=np.maximum(np.maximum(u(P_.cadera(p,.075),P_.pernera(p,0,.6,.055,RP),.1),.03-p[...,2]),np.maximum(p[...,1]-1.0,.62-p[...,1])); d=np.minimum(d,np.maximum(fa,np.abs(p[...,0])-.29)); return d-(caida(p,.005,16,9) if f else 0)
    def p_man(p,n):
        c,g=tela(p,n,C(188,28,34),9); x,y=p[...,0],p[...,1]; k=n[...,2]>.1; b=y<.98; c,g=mezcla(c,g,b&(np.abs(rep(x,.092))<.023),C(244,240,232),.04); a=(y>1.18)&(y<1.40); c,g=mezcla(c,g,(y>1.20)&(np.abs(x)<.30),C(34,52,110),.04); 
        for sx in(-.10,0,.10): c,g=mezcla(c,g,k&(estrella(x-sx,y-1.335,.024)<0),C(250,250,246),.05)
        c,g=mezcla(c,g,k*rotulo(x,y,'BOB',.115,0,1.245),C(250,250,246),.05); return mezcla(c,g,k*rotulo(x,y,'KING OF THE GRILL',.034,0,1.135)*(np.abs(y-1.135)<.03),C(250,214,80),.05)
    def carne(p,f):
        d=P_.tronco(p,-.004); d=u(d,P_.manga(p,0,2.,.006,R1_),.03); d=u(d,P_.mano(p,0,1.12),.02)
        for k in(0,1): d=u(d,P_.pernera(p,k,2.,.002,RP),.03)
        return d
    def calc(p,f): return np.minimum(*[P_.pernera(p,k,2.,.012,RP)+0*p[...,0] for k in(0,1)]) if False else np.maximum(np.minimum(P_.pernera(p,0,2.,.012,RP),P_.pernera(p,1,2.,.012,RP)),p[...,1]-.33)
    A.pon(cam,lambda p,n:tela(p,n,C(238,238,232),5)); A.pon(pan,lambda p,n:(lambda c,g:(c*(.75+.5*fbm(p,60,2))[...,None],g))(*tela(p,n,C(70,96,140),6))); A.pon(man,p_man); A.pon(calc,lambda p,n:mezcla(*tela(p,n,C(240,240,236),6),np.minimum(np.abs(p[...,1]-.295),np.abs(p[...,1]-.255))<.010,C(40,70,160),.05)); A.pon(lambda p,f:np.minimum.reduce([np.minimum(*zapato(p,J['to'][k],J['pie'][k],e=1.32,cana=.0)) for k in(0,1)]),lambda p,n:mezcla(*cuero(p,n,(236,236,232),3),(p[...,1]<.035),C(190,40,40),.2)); A.pon(carne,P_.piel)
    v.pon('bob',A.campo(False),(-.62,-.02,-.36),(.66,1.60,.60),.0125,3400,A.pinta,A.campo(),1.05,ao=.09)
    pap=lambda q,f:u(elip(q,(0,-.105,.030),(.098,.060,.088)),elip(q,(0,-.150,.0),(.110,.055,.095)),.03); gor=lambda q,f:u(np.maximum(elip(q,(0,.060,-.012),(.101,.100,.118)),.048-q[...,1]),np.maximum(ext(np.sqrt((q[...,0]/1.15)**2+((q[...,2]-.085)*.92)**2)-.080,q[...,1]-.060+.32*np.maximum(q[...,2]-.10,0)+q[...,0]**2*3.0,.0045,.003),.070-q[...,2]),.006); gaf=lambda q,f:np.minimum(np.maximum(caja(q,(0,.004,.103),(.074,.022,.012),.012),.004-np.abs(q[...,0])),np.maximum(elip(q,(0,.036,-.014),(.090,.103,.110)),np.abs(q[...,1]-.012)-.004))
    P_.pon_cabeza(v,'bob_cab',2100,2.,h=.0052,mas=[(pap,lambda q,n:P_.piel(q,n)),(gor,lambda q,n:mezcla(*mezcla(*tela(q,n,C(190,30,36),3),(estrella(q[...,0],q[...,1]-.100,.024)<0)&(q[...,2]>.05),C(250,250,246),.1),(q[...,1]<.068)&(q[...,2]>.09),C(34,52,110),.1)),(gaf,lambda q,n:lleno(q,C(16,16,18),.48))],lo=(-.14,-.22,-.15),hi=(.14,.19,.20))
    # el brazo de la espátula: el cero en el hombro
    S=V(*ho[1]); K=Ropa(); PI=P_.piel; CO,MU=J['co'][1],J['mu'][1]; ej=(.15,-.25,.95); c_=(-.385,1.075,.375)
    def bra(p,f): p=p+S; d=P_.manga(p,1,2.,.006,R1_); return u(d,agarre(p,c_,ej,(-.9,.35,.1),.013,1.12,1),.02)
    K.pon(lambda p,f:np.maximum(P_.manga(p+S,1,.72,.022,R1_),-9.),lambda p,n:tela(p,n,C(238,238,232),5)).pon(bra,lambda p,n:PI(p+S,n)); v.pon('bob_brazo',K.campo(False),(-.34,-.52,-.14),(.16,.13,.52),.0105,900,K.pinta,K.campo(),1.,ao=.05)
    e=np.array(ej)/np.linalg.norm(ej); a=np.array(c_)-S; v.tubo('bob_brazo',[tuple(a-e*.08),tuple(a+e*.12)],.014,(.36,.20,.12),.3,6); v.tubo('bob_brazo',[tuple(a+e*.12),tuple(a+e*.36),tuple(a+e*.42+[0,-.02,0])],.007,(.8,.81,.83),.9,4); b=a+e*.48+[0,-.025,0]; caja_malla(v,'bob_brazo',tuple(b),(.055,.004,.065),(.8,.81,.83),.9)
    # la hamburguesa de la mano: de dos pisos, más grande que su cabeza
    H=(.27,1.515,.445)
    for r_,h0,h1,co in((.108,-.085,-.045,(.80,.56,.32)),(.118,-.045,-.015,(.30,.14,.08)),(.128,-.015,-.006,(.98,.74,.16)),(.132,-.006,.010,(.40,.68,.20)),(.118,.010,.040,(.30,.14,.08)),(.126,.040,.050,(.80,.16,.10))): torno_malla(v,'bob',[(.001,h0),(r_*.94,h0),(r_,(h0+h1)/2),(r_*.94,h1),(.001,h1)],H,12,co,.35)
    torno_malla(v,'bob',[(.112,.050),(.116,.070),(.095,.108),(.05,.130),(.001,.136)],H,12,(.82,.56,.30),.40)
    r=np.random.default_rng(2); [bola_malla(v,'bob',(H[0]+.075*math.cos(k*2.4)*(.4+.6*(k%3)/2),H[1]+.122-.030*((k%3)/2),H[2]+.075*math.sin(k*2.4)*(.4+.6*(k%3)/2)),.007,(.98,.92,.76),4,3,.2) for k in range(11)]
if __name__=='__main__':
    E=1.32; v=Vehiculo('barbacoa',E,1536); T=lambda pts,r,c=(.13,.13,.14),g=.4,l=6,pa='caja':v.tubo(pa,pts,r,c,g,l)
    v.pon('caja',plataforma,(-1.16,.22,-1.84),(1.16,.76,1.52),.0165,1100,p_pla,None,.85,ao=.12)
    v.pon('caja',lambda p:ahumador(p,False),(-1.36,.52,-1.72),(.44,2.24,.96),.0155,3000,p_ahu,ahumador,1.05,ao=.13)
    # lanza, enganche, rueda jockey, tubería, chimenea, contrapeso y asas
    for s in(1,-1): T([(s*.62,.50,1.44),(0,.46,2.72)],.040)
    T([(0,.46,2.60),(0,.46,3.10)],.045); bola_malla(v,'caja',(0,.46,3.12),.075,(.5,.5,.52),7,5,.7); T([(.12,.46,2.35),(.12,.14,2.35)],.026,(.7,.7,.72),.8); v.aro('caja',(.12,.10,2.35),(1,0,0),.07,.028,(.08,.08,.09),.2,10,5)
    T([(BX,1.70,.64),(BX,2.30,.64),(BX,2.95,.64)],.085,(.16,.15,.15),.35,10); torno_malla(v,'caja',[(.125,3.03),(.12,3.06),(.001,3.13)],(BX,0,.64),10,(.14,.13,.13),.35); [T([(BX+.10*math.cos(k*2.09),2.94,.64+.10*math.sin(k*2.09)),(BX+.10*math.cos(k*2.09),3.04,.64+.10*math.sin(k*2.09))],.007) for k in range(3)]
    T([(-1.0,.30,0),(1.0,.30,0)],.035)
    for zz in(-.75,.45): T([(BX-.56,2.13,zz-.12),(BX-.50,2.19,zz-.12),(BX-.50,2.19,zz+.12),(BX-.56,2.13,zz+.12)],.012,(.75,.75,.77),.85)
    torno_eje(v,'caja',[(.075,.0),(.07,.02),(.001,.024)],(BX+BR*.93,BY-.14,.52),(1,-.28,0),12,(.93,.92,.88),.4)
    # nevera, sacos de carbón, botes gigantes de salsa y la bandera
    nev=lambda p:u(caja(p,(.52,.75,1.02),(.24,.17,.34),.03),caja(p,(.52,.945,1.02),(.255,.035,.355),.02),.004); v.pon('caja',nev,(.22,.56,.62),(.82,1.02,1.42),.013,260,lambda p,n:mezcla(*lleno(p,C(196,34,36),.44),p[...,1]>.905,C(244,244,240),.44),None,.6)
    for k,(co) in enumerate(((.80,.10,.08),(.96,.76,.10))): torno_malla(v,'caja',[(.05,BY-.025),(.055,BY+.13),(.040,BY+.18),(.012,BY+.20),(.008,BY+.27),(.001,BY+.27)],(BX+.62,0,-.92+.15*k),8,co,.45)
    sac=lambda p:np.minimum.reduce([elip(gira(p,'y',a,c),c,(.27,.115,.17))*.8 for a,c in((.2,(-.30,.67,1.14)),(-.25,(-.32,.86,1.10)))])-.02*fbm(p,9,3); v.pon('caja',sac,(-.64,.55,.88),(.02,1.02,1.36),.014,320,lambda p,n:(lambda c,g:mezcla(c,g,rotulo(p[...,0]+.31,p[...,2]*-1+1.12,'CARBÓN',.07,0,0)*(n[...,1]>.3),C(240,236,226),.1))(*tela(p,n,C(120,92,60),3)),None,.7)
    T([(.78,.56,-1.66),(.78,2.75,-1.66)],.014,(.86,.87,.89),.85); bola_malla(v,'caja',(.78,2.78,-1.66),.035,(.9,.72,.24),6,4,.9)
    # pan apilado en la tabla
    for k in range(5): torno_malla(v,'caja',[(.07,0),(.080,.02),(.06,.05),(.001,.062)],(BX+.60,BY-.02+.055*(k//4)*1.,-.55+.17*(k%4)),9,(.84,.60,.34),.3)
    # la bandera, aparte, para que ondee: cero en el mástil
    fl=lambda p:caja(p,(0,-.29,-.52),(.008,.29,.50),.004); 
    def p_fl(p,n): c,g=tela(p,n,C(246,244,238),3); y=-p[...,1]; z=-p[...,2]; c,g=mezcla(c,g,(np.floor(y/.0446)%2)<1,C(184,28,40),.05); k=(y<.312)&(z<.44); c,g=mezcla(c,g,k,C(32,46,104),.05); q=np.minimum(estrella(rep(z-.05,.085),rep(y-.045,.078),.020),estrella(rep(z-.0925,.085),rep(y-.084,.078),.020)); return mezcla(c,g,k&(q<0)&(z>.02)&(z<.42)&(y>.02)&(y<.29),C(250,250,246),.05)
    v.pon('bandera',fl,(-.02,-.60,-1.04),(.02,.02,.0),.011,260,p_fl,None,.9,ao=.01)
    # la carne que salta
    v.pon('carne',lambda p:np.maximum(np.hypot(p[...,0],p[...,2])-.088,np.abs(p[...,1])-.022)-.006,(-.11,-.04,-.11),(.11,.04,.11),.008,120,lambda p,n:(lambda c,g:mezcla(c,g,np.abs(rep(p[...,0],.045))<.007,C(40,20,14),.3))(*(lambda c,g:(c*(.7+.6*fbm(p,30,2))[...,None],g))(*lleno(p,C(110,56,32),.42))),None,1.,ao=.01)
    bob(v,E); pon_rueda(v,'rueda',.30,.17,.170,C(70,70,74),1500,1.,agujeros=8)
    o=lambda c:(lambda q:q+np.array(c)*E)
    def ob(c=(0,0,0),a=-2.0): s_,c_=math.sin(a),math.cos(a); R=np.array([[c_,0,s_],[0,1,0],[-s_,0,c_]]); return lambda q:(q+np.array(c)*E)@R.T+np.array((.50,.582,-.30))*E
    v.guarda(lejos=3200,poses={'bob':ob(),'bob_cab':ob((0,1.665,.055)),'bob_brazo':ob((-.255,1.42,-.01)),'rueda':[o((s*1.00,.30,0)) for s in(1,-1)],'bandera':o((.78,2.72,-1.66)),'carne':[]}); print('cabeza',[0,1.665*E,.055*E])
