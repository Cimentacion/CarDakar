#!/usr/bin/env python3
"""Vagón de cercanías de la India (diseño propio) hasta arriba de gente: caja, ruedas y siete tipos de pasajero que se repiten.
Ejes: z = 0 en la zaga del coche que tira, todo hacia −z. Escribe también scripts/VagonIndia.gd con el sitio de cada uno"""
from persona import *
from orugas import *
from choque import bola_malla
Z0,Z1=-1.15,-11.95; ZM=(Z0+Z1)/2; HW=1.34
AZ=C(38,72,128); CR=C(214,202,164); AM=C(226,168,40); GR=C(120,122,120)
VEN=[-3.45+(-1.02)*k for k in range(3)]+[-7.65+(-1.02)*k for k in range(3)]; PU=[-2.15,-6.55,-10.95]
def seccion(x,y): x=np.abs(x); t=3.02+.34*np.sqrt(np.clip(1-(x/1.36)**2,0,1)); return np.maximum(np.maximum(x-HW-.02*np.clip(y-1.1,0,2),1.04-y),(y-t)*.92)
def caja_v(p,f=True):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; d=np.maximum(seccion(p[...,0],y),np.maximum(z-Z0,Z1-z)); d=res(d,np.maximum(np.maximum(seccion(p[...,0],y)+.09,1.22-y),np.maximum(z-Z0+.09,Z1+.09-z)),.01)
    for zz in VEN: d=res(d,np.maximum(caja2(z-zz,y-2.28,.36,.33,.05),1.1-x),.01)
    for zz in PU: d=res(d,np.maximum(caja2(z-zz,y-2.02,.40,.80,.05),1.1-x),.01)
    d=res(d,np.maximum(caja2(p[...,0],y-2.05,.36,.80,.05),np.abs(z-ZM)-9.),.01)
    if f:
        for zz in VEN: d=np.where(x>1.2,bulto(d,np.abs(caja2(z-zz,y-2.28,.40,.37,.05)),.028,.022),d)
        for zz in PU: d=np.where(x>1.2,bulto(d,np.abs(caja2(z-zz,y-2.02,.44,.84,.05)),.026,.020),d)
        d=np.where((x>1.2)&(y<1.92),d+.008*ss(-.4,.4,np.sin(y*math.tau/.085)),d); d=np.where(x>1.2,bulto(d,np.minimum(np.abs(y-1.95),np.abs(y-2.86)),.022,.016),d); d=np.where(y>3.05,bulto(d,rep(z,.98),.03,.018),d)
    return d
def p_caja(p,n):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; c,g=chapa(p,n,AZ,.75,.55,.36,3,1.,2.4); de=(seccion(p[...,0],y)<-.045)&(z<Z0-.045)&(z>Z1+.045); c2=chapa(p,n,CR,.7,.45,.36,5,1.,3.); c,g=mezcla(c,g,(y>1.95)&(y<2.86)&(n[...,1]<.7),c2[0],.34); c,g=mezcla(c,g,(np.abs(y-1.78)<.05)&(n[...,1]<.7),AM,.36)
    t=vieja(p,n,GR,7,.9,.6,.2,2.8,3.4); c=np.where(((y>3.03)&(n[...,1]>.2))[...,None],t[0],c); g=np.where((y>3.03)&(n[...,1]>.2),t[1],g); c,g=mezcla(c,g,de,C(92,86,72)*(.35+.4*fbm(p,2,3))[...,None],.1)
    f=(np.abs(n[...,2])>.6)&~de; c,g=mezcla(c,g,f&(y<1.95),np.where((((p[...,0]+y)%.44)<.22)[...,None],C(232,182,30),C(28,28,30))*(.75+.4*fbm(p,5,2))[...,None],.3)
    rx=np.where(p[...,0]>0,-z,z); sg=np.where(p[...,0]>0,-1,1); la=(np.abs(n[...,0])>.6)&(x>1.2); c,g=mezcla(c,g,la*rotulo(rx,y,'DESIERTO EXPRÉS',.21,sg*-5.55*-1,1.44)*ss(.25,.45,fbm(p,16,4)),C(238,228,196),.3); c,g=mezcla(c,g,la*rotulo(rx,y,'72 PLAZAS',.13,sg*9.0,1.50)*ss(.25,.45,fbm(p,16,4)),C(238,228,196),.3); return c,g
def bajos(p):
    x=np.abs(p[...,0]); e=esp(p); d=caja(p,(0,.98,ZM),(1.18,.09,5.35),.02); d=np.minimum(d,caja(e,(.62,.72,ZM),(.30,.18,1.3),.03))
    for zb in(-3.35,-9.75):
        d=np.minimum(d,np.minimum(caja(e,(.90,.52,zb),(.055,.10,1.05),.03),caja(p,(0,.66,zb),(.92,.09,.18),.02))); d=np.minimum(d,cil(p,(0,.6,zb),(0,.95,zb),.22))
        for s in(-.72,.72): d=np.minimum(d,np.minimum(caja(e,(.95,.44,zb+s),(.07,.13,.14),.02),cil(e,(.93,.62,zb+s*.45),(.93,.80,zb+s*.45),.07)))
    for zz,f in((Z0,1),(Z1,-1)): d=np.minimum(d,np.minimum(cil(e,(.80,1.0,zz),(.80,1.0,zz+f*.26),.06),cil(e,(.80,1.0,zz+f*.24),(.80,1.0,zz+f*.31),.17)))
    for zz in PU: d=np.minimum(d,np.minimum(caja(e,(1.36,.78,zz),(.13,.02,.38),.01),caja(e,(1.38,.52,zz),(.13,.02,.36),.01))); d=np.minimum(d,caja(e,(1.27,.76,zz-.36),(.02,.26,.02),.005)); d=np.minimum(d,caja(e,(1.27,.76,zz+.36),(.02,.26,.02),.005))
    return d
def eje(p):
    x=np.abs(p[...,0]); r=np.hypot(p[...,1],p[...,2]); d=np.maximum(r-.07,x-.80); d=np.minimum(d,np.maximum(r-.46+.10*ss(.70,.66,x)*0,np.abs(x-.74)-.06)); d=np.minimum(d,np.maximum(r-.51,np.abs(x-.66)-.022)); d=res(d,np.maximum(np.maximum(r-.38,.17-r),.76-x),.01); w=ang(np.arctan2(p[...,1],p[...,2]),6); return res(d,np.maximum(np.hypot(w*r,r-.28)-.05,.5-x),.01)
def p_eje(p,n): r=np.hypot(p[...,1],p[...,2]); c,g=pinta_acero(p,n,4); return mezcla(c,g,(r>.445)&(r<.475),C(206,206,206),.95)
# ---------------------------------------------------------------- la gente: cuerpo sin el brazo derecho (+x), que va aparte y saluda
def cap(q,fino=True): y=q[...,1]; return np.maximum(elip(q,(0,.040,-.012),(.089,.098,.110)),.062-y)
def turbante(q,fino=True): x,y,z=q[...,0],q[...,1],q[...,2]; d=elip(q,(0,.085,-.010),(.112,.075,.128)); d=np.maximum(d,.040+.25*np.maximum(z,-.02)*.4-y); return d+(.004*np.sin((y+.35*np.abs(x))*170) if fino else 0)
def pasajero(v,k,J,cab,cara,cam,pan,largo=0.,chal=None,mas=None,pie=(120,84,60),ancho=.96,gordo=.1,caras=330):
    P_=Persona(J,cara,cab,J['mira'],(0,1,.02),ancho,gordo); A=Ropa()
    def camisa(p,f):
        d=u(u(P_.tronco(p,.016),P_.cadera(p,.018),.04),P_.manga(p,1,1.85,.018),.03); d=u(d,caps(p,J['ho'][0],J['ho'][0],.070),.03)
        if largo:
            for q in(0,1): d=u(d,P_.pernera(p,q,largo,.040),.07)
        return d-(caida(p,.010,20,3) if f else 0)
    A.pon(camisa,lambda p,n:tela(p,n,cam,5)); ch=(lambda p,f:(lambda q:np.maximum(P_.tronco(p,.030),np.where(q[...,2]>0,.018+.28*np.maximum(q[...,1]+.02,0)-np.abs(q[...,0]),-1.)))(loc(p,P_.bp)))
    if chal is not None: A.pon(ch,lambda p,n:tela(p,n,chal,7))
    A.pon(lambda p,f:np.minimum(P_.pernera(p,0,1.90,.030),P_.pernera(p,1,1.90,.030))-(caida(p,.010,22,5) if f else 0),lambda p,n:tela(p,n,pan,6))
    A.pon(lambda p,f:np.minimum.reduce([np.minimum(*zapato(p,J['to'][q],J['pie'][q],e=1.05)) for q in(0,1)]),lambda p,n:cuero(p,n,pie,3))
    A.pon(lambda p,f:np.minimum.reduce([P_.mano(p,1),P_.manga(p,1,2.,.0),P_.pernera(p,0,2.,.0),P_.pernera(p,1,2.,.0)]),P_.piel)
    X=np.array([c for q in('ho','co','mu','ca','ro','to') for c in J[q]]+[J['pel'],J['pec'],J['cue']]); lo,hi=tuple(X.min(0)-.17),tuple(X.max(0)+V(.17,.12,.20)); v.pon(f'cu_{k}',A.campo(False),lo,hi,.016,caras,A.pinta,A.campo(),.55,ao=.09)
    P_.pon_cabeza(v,f'cu_{k}',210,1.1,.0085,mas=mas,centro=False,hi=(.15,.20,.18))
    fb=lambda p:u(u(caps(p,(0,0,0),(.05,.25,.0),.062,.050),caps(p,(.05,.25,.0),(.0,.49,.05),.049,.030),.02),abierta(p,(.0,.49,.05),(-.05,1,.1),(0,0,1),1.05,1,.15,.3),.014); v.pon(f'br_{k}',fb,(-.12,-.10,-.10),(.16,.74,.20),.0125,75,lambda p,n:mezcla(*tela(p,n,cam,5),p[...,1]>.42,V(*[a/255 for a in cara_rgb[k]])*F(1.),.17),None,.6,ao=.03)
cara_rgb=[(150,104,72),(126,84,58),(164,116,82),(112,74,50),(142,98,68),(156,110,78),(120,80,56)]; NEG=(22,18,17)
def cara_(k,**a): return Cara(a.pop('e',.35),cara_rgb[k],a.pop('p',NEG),**a)
if __name__=='__main__':
    v=Vehiculo('vagon_india',1.,1408); T=lambda pts,r,c=(.55,.56,.56),g=.6,l=5:v.tubo('caja',pts,r,c,g,l)
    v.pon('caja',lambda p:caja_v(p,False),(-1.52,.96,Z1-.12),(1.52,3.50,Z0+.12),.034,5200,p_caja,caja_v,.34,ao=.35)
    v.pon('caja',bajos,(-1.58,.30,Z1-.36),(1.58,1.10,Z0+.36),.030,2600,lambda p,n:vieja(p,n,C(70,66,62),4,.8,.8,.3,.2,1.2),None,.24)
    v.pon('eje',eje,(-.86,-.56,-.56),(.86,.56,.56),.022,520,p_eje,None,.36)
    for s in(1,-1):
        for zz in VEN:
            for j in range(4): T([(s*(HW-.02),2.04+j*.16,zz-.38),(s*(HW-.02),2.04+j*.16,zz+.38)],.011,l=4)
        for zz in PU:
            for q in(-.47,.47): T([(s*(HW+.02),1.35,zz+q),(s*(HW+.09),1.42,zz+q),(s*(HW+.09),2.62,zz+q),(s*(HW+.02),2.70,zz+q)],.016,(.82,.70,.24),.5)
    for zz in np.arange(Z0-.9,Z1,-1.5): torno_malla(v,'caja',[(.09,0),(.09,.10),(.17,.12),(.14,.20),(0,.22)],(0,3.33,float(zz)),8,(.42,.43,.42),.3)
    for s in(1,-1):
        for k in range(8): T([(s*.95-.16,1.25+.26*k,Z1-.06),(s*.95+.16,1.25+.26*k,Z1-.06)],.013,l=4)
        for q in(-.16,.16): T([(s*.95+q,1.15,Z1-.06),(s*.95+q,3.25,Z1-.06),(s*.95+q,3.40,Z1+.25)],.014,l=4)
    # enganche
    for s in(1,-1): T([(0,.60,.05),(s*.42,.95,Z0+.05)],.06,(.2,.2,.22),.5,6)
    T([(0,.52,.05),(0,.70,.05)],.09,(.4,.4,.42),.6,8)
    # 0 y 1 de pie · 2 y 3 sentados con las piernas colgando · 4 y 5 sentados en el suelo · 6 colgado de una mano por fuera
    bl=lambda c:(lambda q,n:tela(q,n,c,4)); BL=C(236,232,222)
    L=[((-.10,0,1),(0,-1,0),.9,.08),((.10,-.6,.6),(0,-1,0),.9,.08)]
    J,c,_=de_pie(0,0,0,[(.24,.9,.14),(-.30,.86,.06)],0.,man=[L[0],((0,-1,.1),(1,0,0),.7,.08)]); pasajero(v,0,J,c,cara_(0,barba=.7,sonrisa=1.,dientes=.8),BL,BL*.94,.95,C(92,70,52),[(cap,bl(C(240,236,226)))])
    J,c,_=de_pie(0,0,0,[(.24,.9,.14),(-.25,1.0,.16)],0.,man=[L[0],((.6,-.2,.7),(0,0,-1),.9,.08)]); pasajero(v,1,J,c,cara_(1,bigote=1.,sonrisa=1.1,dientes=.9,e=.25),C(30,142,150),C(52,54,66))
    for k,ch,ca,pa,gr,so in((2,None,C(196,148,92),C(222,208,176),1.,[(turbante,bl(C(206,60,40)))]),(3,C(56,60,74),C(228,196,92),C(70,74,92),0.,None)):
        J,c=sentado(0,.10,0,[(.24,.24,.3),(-.17,.20,.34)],[(.12,-.36,.44),(-.13,-.38,.40)],man=L,muslo=.42,pierna=.42,abre=.05,pie=(0,-.45,1)); pasajero(v,k,J,c,cara_(k,bigote=1. if k==2 else 0,barba=.5 if k==2 else .0,sonrisa=1.2,dientes=.9),ca,pa,gr,ch,so)
    for k,ch,ca,pa,gr,so in((4,None,C(232,226,210),C(226,220,204),1.,None),(5,C(120,44,40),C(150,176,204),C(96,84,72),0.,[(cap,bl(C(60,110,72)))])):
        J,c=sentado(0,.12,0,[(.24,.34,.3),(-.20,.46,.42)],[(.16,.05,.44),(-.18,.05,.40)],man=[L[0],((.3,-.3,.9),(0,-1,0),1.,.06)],muslo=.42,pierna=.42,abre=.10,pie=(0,.05,1),echado=-.12); pasajero(v,k,J,c,cara_(k,barba=.8 if k==4 else .2,sonrisa=1.,dientes=.8),ca,pa,gr,ch,so)
    # el colgado: agarrado con la izquierda a una barra que queda a su espalda y arriba, echado hacia fuera
    J,c,_=de_pie(0,0,0,[(.26,.9,.14),(-.16,1.78,-.26)],0.,man=[L[0],((0,.9,-.3),(0,0,-1),2.4,.05)]); pasajero(v,6,J,c,cara_(6,bigote=.8,sonrisa=1.3,dientes=1.,e=.2),C(222,214,190),C(214,206,182),.95,C(74,82,58),caras=340)
    # ------------------------------------------------ el sitio de cada uno: [tipo, x, y, z, giro, saluda, tono]
    r=np.random.default_rng(21); S=[]; te=lambda x:3.00+.34*math.sqrt(max(0,1-(x/1.36)**2)); put=lambda t,x,y,z,g,sa:S.append((t,round(float(x),3),round(float(y),3),round(float(z),3),round(float(g),2),int(sa),int(r.integers(0,5))))
    for i,z in enumerate(np.arange(Z0-.42,Z1+.3,-.80)):
        for s in(1,-1): put(2+int(r.integers(2)),s*(1.20+r.uniform(-.03,.05)),2.98,z+r.uniform(-.12,.12),s*(math.pi/2+r.uniform(-.35,.35)),r.random()<.5)
        for s in(1,-1):
            x=s*(.46+r.uniform(-.13,.16)); zz=z+r.uniform(-.14,.14)-.35*(s<0); pie=r.random()<(.75 if i<3 or i%4==1 else .28); put(int(r.integers(2)) if pie else 4+int(r.integers(2)),x,te(x)+.02,zz,r.uniform(-1.3,1.3) if r.random()<.5 else s*r.uniform(.7,2.2),r.random()<.62)
    for s in(1,-1):
        for zz in PU:
            for q in(-.34,.0,.34): put(6 if q else int(r.integers(2)),s*(1.44+.05*(q!=0)),.80 if q else .84,zz+q+r.uniform(-.04,.04),s*(math.pi/2+r.uniform(-.4,.4)),r.random()<.75)
        for zz in VEN: put([1,6][int(r.integers(2))],s*(1.20),1.16+r.uniform(-.06,.03),zz+r.uniform(-.1,.1),s*(math.pi/2+r.uniform(-.3,.3)),r.random()<.55)
    for x in(-.82,-.30,.28,.80): put(6 if abs(x)>.5 else int(r.integers(2)),x,1.10,Z1-.20,math.pi+r.uniform(-.4,.4),1)
    HO=[J_ for J_ in()]; print(len(S),'pasajeros')
    open('/home/claude/cardakar/scripts/VagonIndia.gd','w').write('extends RefCounted\n## Lo escribe pruebas/real/vagon_india.py: dónde va cada pasajero del vagón. [tipo, x, y, z, giro, saluda, tono]\n\nconst SITIOS := [\n'+''.join('\t'+', '.join('[%d, %s, %s, %s, %s, %d, %d]'%s for s in S[i:i+6])+',\n' for i in range(0,len(S),6))+']\nconst EJES := [-2.63, -4.07, -9.03, -10.47]\nconst HOMBRO := [Vector3(0.178, 1.385, 0.0), Vector3(0.178, 1.385, 0.0), Vector3(0.178, 0.488, 0.0), Vector3(0.178, 0.488, 0.0), Vector3(0.178, 0.508, 0.04), Vector3(0.178, 0.508, 0.04), Vector3(0.178, 1.385, 0.0)]\n')
    HB=[1.385,1.385,.488,.488,.508,.508,1.385]
    def en(s,br):
        t,x,y,z,g,sa,_=s; cg,sg=math.cos(g),math.sin(g)
        def h(q):
            w=q.copy()
            if br:
                a=-.35 if sa else -2.75; w=np.stack([q[:,0]*math.cos(a)-q[:,1]*math.sin(a),q[:,0]*math.sin(a)+q[:,1]*math.cos(a),q[:,2]],1)+[.178,HB[t],0]
            return np.stack([w[:,0]*cg+w[:,2]*sg+x,w[:,1]+y,-w[:,0]*sg+w[:,2]*cg+z],1)
        return h
    po={'eje':[(lambda q,z=z:q+np.array([0,.46,z])) for z in(-2.63,-4.07,-9.03,-10.47)]}
    for t in range(7): po[f'cu_{t}']=[en(s,0) for s in S if s[0]==t]; po[f'br_{t}']=[en(s,1) for s in S if s[0]==t]
    v.guarda(lejos=11000,poses=po)
