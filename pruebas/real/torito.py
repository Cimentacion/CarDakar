#!/usr/bin/env python3
"""El Torito (diseño propio): carretilla elevadora con sus cuernos en el mástil, el palé de cajas y su carretillero"""
from orugas import *
from choque import volante,bola_malla
NAR=C(238,138,16); NEG=C(30,30,32); GRI=C(92,96,100)
RR=.285; ZD,ZT=.52,-.74; VIA=.47
def lado(z,y): return poli(z,y,[(.40,.28),(.44,.62),(.30,.66),(.06,.66),(.02,.60),(-.30,.60),(-.34,.80),(-1.02,.92),(-1.20,.80),(-1.24,.30),(-1.10,.20),(.30,.20)],.03)
def cuerpo(p,f=True):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; w=it(z,[-1.3,-1.1,-.4,.45],[.44,.53,.53,.51]); d=ext(lado(z,y),p[...,0],w,.06); a=np.minimum(np.hypot(z-ZD,y-RR)-.355,np.hypot(z-ZT,y-RR)-.335); d=res(d,np.maximum(a,.30-x),.015)
    if f:
        d=np.where(z<-.38,surco(d,z+.44,.010,.014),d); d=np.where((x>.4)&(z<-.45),d+.012*ss(.35,.8,np.abs(np.sin(y*math.pi/.055)))*ss(0,.02,.10-np.abs(y-.66))*ss(0,.02,.17-np.abs(z+.74)),d); d=np.where((x>.4)&(z>-.36),surco(d,caja2(z-.03,y-.42,.24,.13,.02),.007,.008),d); d=np.where((z<-1.1),surco(d,caja2(x,y-.56,.30,.20,.05),.012,.016),d); d=np.where((y>.75)&(z<-.45),surco(d,caja2(x,z+.72,.34,.20,.04),.007,.009),d)
    return d
def toro_(a,b,s=1.):
    """cabeza de toro plana, de frente"""
    a=np.abs(a)/s; b=b/s; d=poli(a,b,[(0,-.10),(.028,-.10),(.040,-.05),(.055,.02),(.050,.045),(0,.05)],.004); c=np.minimum(np.maximum(np.abs(np.hypot(a-.052,b-.105)-.062)-.012*np.clip(1.2-(b-.03)/.10,.15,1.),-(a-.045)),9.); c=np.maximum(c,.032-b); o=elip(np.stack([a,b,0*a],-1),(.075,.012,0),(.026,.011,1)); return np.minimum(np.minimum(d,c),o)*s
def pinta(p,n):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; c,g=vieja(p,n,NAR,3,.45,.22,.43,.2,.9); neg=(z<-.44); d=vieja(p,n,NEG*1.25,5,.35,.15,.36,.2,.8); k=(neg&(y<.45))|(y<.26); c=np.where(k[...,None],d[0],c); g=np.where(k,d[1],g); rx=np.where(p[...,0]>0,-z,z); sg=np.where(p[...,0]>0,-1,1); la=(x>.4)&(np.abs(n[...,0])>.6)
    c,g=mezcla(c,g,la*rotulo(rx,y,'TORITO',.105,sg*-.0+sg*.74,.825)*(y>.75)*0,NEG,.3); c,g=mezcla(c,g,la*(z>-.36)*rotulo(rx,y,'TORITO',.095,sg*-.03,.425),NEG,.35); c,g=mezcla(c,g,la*(z<-.45)*(np.abs(np.sin(y*math.pi/.055))>.6)*(np.abs(y-.66)<.10)*(np.abs(z+.74)<.17),C(12,12,12),.1); at=(z<-1.1)&(n[...,2]<-.4); c,g=mezcla(c,g,at*ss(.004,-.003,toro_(p[...,0],y-.60,1.35)),NEG,.4); c,g=mezcla(c,g,at*(y<.42)*(y>.26)*(((p[...,0]+y)%.16)<.08),C(238,200,30),.35); return mezcla(c,g,at*rotulo(-p[...,0],y,'3.000 KG',.060,0,.435),C(240,238,230),.35)
MX=.30
def mastil_f(p):
    e=esp(p); d=9.
    for zz in(.70,): d=np.minimum(d,caja(e,(MX+.045,1.06,.76),(.035,.96,.055),.008)); d=np.minimum(d,caja(e,(MX+.02,1.06,.76),(.045,.96,.014),.006))
    for yy in(.18,1.99): d=np.minimum(d,caja(p,(0,yy,.76),(MX+.06,.045,.05),.008))
    d=np.minimum(d,cil(e,(.44,.62,-.02),(.38,1.05,.70),.030)); d=np.minimum(d,cil(p,(-.52,RR,ZD),(.52,RR,ZD),.075)); d=np.minimum(d,cil(p,(-.44,RR,ZT),(.44,RR,ZT),.055)); return d
def interior(p):
    """segundo tramo del mástil (sube la mitad)"""
    e=esp(p); d=caja(e,(MX-.035,1.04,.80),(.028,.92,.045),.007); 
    for yy in(.20,1.93): d=np.minimum(d,caja(p,(0,yy,.80),(MX-.02,.038,.040),.007))
    d=np.minimum(d,cil(p,(0,.16,.74),(0,1.86,.74),.034)); return np.minimum(d,cil(p,(-.05,1.93,.80),(.05,1.93,.80),.055,.01))
def horq(p,f=True):
    """tablero y uñas, a ras de suelo"""
    e=esp(p); d=9.
    for yy in(.20,.50): d=np.minimum(d,caja(p,(0,yy,.885),(.48,.045,.022),.006))
    d=np.minimum(d,caja(e,(MX-.06,.40,.850),(.028,.30,.04),.006)); 
    for xx in(-.42,-.21,0,.21,.42): d=np.minimum(d,caja(p,(xx,.80,.885),(.014,.32,.014),.004))
    d=np.minimum(d,caja(p,(0,1.11,.885),(.45,.016,.016),.005)); q=e.copy(); z=e[...,2]; un=np.maximum(np.maximum(np.abs(e[...,0]-.26)-.055-.0*z,np.abs(e[...,1]-.060-.012*ss(1.,2.,z))-.024*(1.-.62*ss(1.1,2.05,z))),np.maximum(z-2.06,.90-z)); un=np.minimum(un,caja(e,(.26,.30,.925),(.055,.27,.022),.006)); return np.minimum(d,un)
def pale(p):
    d=9.; e=esp(p)
    for xx in(.0,.40): d=np.minimum(d,caja(e,(xx,.155,1.50),(.05,.045,.50),.004))
    for zz in(1.05,1.28,1.50,1.72,1.95): d=np.minimum(d,caja(p,(0,.212,zz),(.47,.011,.062),.003))
    for zz in(1.06,1.50,1.94): d=np.minimum(d,caja(p,(0,.103,zz),(.47,.009,.05),.003))
    return d
CJ=[(-.235,.395,1.26,.225,.165,.235),(.235,.395,1.26,.225,.165,.235),(-.235,.395,1.745,.225,.165,.235),(.235,.395,1.745,.225,.165,.235),(-.20,.735,1.27,.255,.170,.230),(.262,.700,1.29,.195,.135,.240),(.02,.720,1.76,.30,.155,.215),(-.06,1.045,1.30,.26,.135,.235),(.05,1.005,1.74,.24,.125,.20)]
def cajas(p,f=True):
    d=9.
    for i,(x,y,z,a,b,c_) in enumerate(CJ):
        q=gira(p,'y',.06*math.sin(i*2.3),(x,y,z)); k=caja(q,(x,y,z),(a,b,c_),.007); 
        if f: k=surco(k,np.where(q[...,1]>y+b*.9,np.abs(q[...,0]-x),9.),.005,.004)-.0025*(fbm(p,9,i)-.5)
        d=np.minimum(d,k)
    return d
def p_cajas(p,n):
    c,g=lleno(p,C(196,150,96),.10); a=fbm(p*V(1,5,1),8,3); c=c*(.80+.36*a)[...,None]; D=[]
    for i,(x,y,z,a_,b,c_) in enumerate(CJ): q=gira(p,'y',.06*math.sin(i*2.3),(x,y,z)); D.append(caja(q,(x,y,z),(a_,b,c_),.007))
    k=np.argmin(np.stack(D),0); TX=['FRÁGIL','NARANJAS','TORNILLOS','PATATAS','FRÁGIL','LIBROS','CASA','YUNQUES','PLUMAS']
    for i,(x,y,z,a_,b,c_) in enumerate(CJ):
        m=(k==i); t=.90+.10*((i*37)%5)/2.; c=np.where(m[...,None],c*t,c); q=gira(p,'y',.06*math.sin(i*2.3),(x,y,z)); ci=m*((np.abs(q[...,0]-x)<.030)*(np.abs(n[...,0])<.7)); c,g=mezcla(c,g,ci,C(206,176,120),.38); col=C(190,34,28) if i in(0,4) else C(44,42,40); h=min(.075,a_*1.6/len(TX[i])*1.5); lx=(np.abs(n[...,0])>.7); rz=np.where(p[...,0]>0,-(q[...,2]-z),q[...,2]-z); lz=(np.abs(n[...,2])>.7); rr_=np.where(n[...,2]<0,q[...,0]-x,-(q[...,0]-x)); c,g=mezcla(c,g,m*lx*rotulo(rz,q[...,1],TX[i],h,0,y),col,.12); c,g=mezcla(c,g,m*lz*rotulo(-rr_,q[...,1],TX[i],h,0,y+.04),col,.12)
    return c,g
def techo(p):
    e=esp(p); d=cadena(e,[(.44,.64,.36,.030),(.455,1.30,.26,.030),(.45,2.02,.08,.030)],.01); d=np.minimum(d,cadena(e,[(.45,.86,-1.00,.030),(.455,1.60,-1.00,.030),(.45,2.02,-.88,.030)],.01)); d=np.minimum(d,cadena(e,[(.45,2.02,.08,.030),(.45,2.04,-.88,.030)],.01)); 
    for zz in(.08,-.88): d=np.minimum(d,caps(p,(-.45,2.025,zz),(.45,2.025,zz),.028))
    for k in range(6): xx=-.36+k*.144; d=np.minimum(d,caja(p,(xx,2.035,-.40),(.018,.012,.47),.004))
    return np.minimum(d,np.minimum(cil(e,(.45,1.86,.17),(.45,1.86,.25),.055,.012),cil(p,(.0,2.05,-.86),(0,2.12,-.86),.035,.006)))
def cuernos(p):
    e=esp(p); return cadena(e,curva([(.10,2.06,.76),(.26,2.10,.77),(.40,2.18,.82),(.45,2.32,.88),(.40,2.45,.90)],4) and [(*q,r) for q,r in zip(curva([(.10,2.06,.76),(.26,2.10,.77),(.40,2.18,.82),(.45,2.32,.88),(.40,2.45,.90)],4),np.linspace(.055,.008,17))],.01)
def puesto(p):
    d=caja(p,(0,.700,-.17),(.23,.07,.23),.05); d=u(d,caja(gira(p,'x',-.10,(0,.75,-.38)),(0,.97,-.39),(.22,.24,.055),.05),.04); d=np.minimum(d,caja(p,(0,.80,.30),(.34,.17,.06),.03)); 
    for k in range(3): d=np.minimum(d,np.minimum(caps(p,(.22+k*.05,.94,.30),(.22+k*.05,1.07,.27),.007),bola(p,(.22+k*.05,1.08,.268),.017)))
    return d
if __name__=='__main__':
    E=1.5; v=Vehiculo('torito',E,1408); f0=lambda f:(lambda p:f(p,False)); T=lambda pa,pts,r,c=(.2,.2,.21),g=.4,l=6:v.tubo(pa,pts,r,c,g,l)
    v.pon('caja',f0(cuerpo),(-.60,.14,-1.30),(.60,.98,.50),.0115,3600,pinta,cuerpo,1.15,ao=.08)
    v.pon('caja',mastil_f,(-.56,.08,-.80),(.56,2.08,.86),.0115,1700,lambda p,n:vieja(p,n,C(52,54,58),4,.4,.3,.35,.1,1.),None,.65)
    v.pon('caja',techo,(-.52,.60,-1.06),(.52,2.16,.44),.011,2000,lambda p,n:mezcla(*mezcla(*vieja(p,n,NEG*1.2,7,.2,.2,.38,.5,2.),(np.abs(np.abs(p[...,0])-.45)<.06)&(p[...,2]>.225)&(np.abs(p[...,1]-1.86)<.055),C(240,238,226),.48),(p[...,1]>2.055)&(np.abs(p[...,0])<.04),C(246,130,20),.48),None,.65)
    v.pon('caja',cuernos,(-.50,2.0,.68),(.50,2.48,.96),.0085,700,lambda p,n:mezcla(*lleno(p,C(234,222,192),.42),ss(2.28,2.44,p[...,1])*(np.abs(p[...,0])>.3),C(40,34,30),.45),None,1.,ao=.04)
    v.pon('caja',puesto,(-.28,.60,-.50),(.38,1.26,.40),.010,900,lambda p,n:mezcla(*cuero(p,n,(38,38,40),3),(p[...,1]>1.05)&(p[...,2]>.2),C(200,30,24),.4),None,.6)
    v.pon('mastil',interior,(-.36,.10,.68),(.36,2.02,.88),.011,1000,lambda p,n:mezcla(*vieja(p,n,C(78,80,84),6,.4,.25,.45,.1,1.),(np.abs(p[...,0])<.04)&(p[...,2]<.78),C(210,212,214),.92),None,.6)
    for s in(1,-1): T('mastil',[(s*.05,1.94,.86),(s*.05,.40,.86)],.010,(.42,.38,.32),.6,4)
    v.pon('horquilla',f0(horq),(-.52,.02,.80),(.52,1.15,2.08),.010,1500,lambda p,n:vieja(p,n,C(44,45,48),8,.4,.4,.40,.0,.6),None,.65)
    v.pon('horquilla',pale,(-.50,.085,.98),(.50,.235,2.02),.010,900,lambda p,n:(lambda a:(C(196,158,108)*(.5+.8*a)[...,None],np.full(len(p),.05,F)))(fbm(p*V(1,1,6),9,3)),None,.55)
    v.pon('carga',f0(cajas),(-.52,.215,.99),(.52,1.20,2.02),.0125,900,p_cajas,cajas,1.1,ao=.05)
    # el carretillero: chaleco y casco
    VO=(0,1.055,.225); VE=(0,.78,-.62); v.pon('caja',lambda p:np.minimum(volante(p,VO,VE,.155,.013),caps(p,VO,(0,.84,.30),.022)),(-.19,.80,.06),(.19,1.20,.40),.008,460,lambda p,n:lleno(p,NEG,.35),None,.6,ao=.02)
    MU,BA=manos_volante(VO,VE,.155,.013,.1); J,cab=sentado(0,.795,-.175,MU,[(.13,.40,.28),(-.13,.40,.28)],echado=.03,barra=BA,muslo=.40,pierna=.40,abre=.06); J['mira']=(0,-.03,1); obrero(v,'carretillero','cabeza',J,cab,chal=C(240,96,16),pan=C(44,58,96),caras=4000,peso=.65,cara=Cara(.55,(206,152,118),(50,40,34),barba=.6,corte=.2,sonrisa=1.,dientes=.7),pinta_som=lambda q,n:mezcla(*lleno(q,C(244,196,20),.45),np.abs(q[...,1]-.075)<.006,NEG,.3))
    CJ1=(0,0,0); fs_=lambda p,f=True:caja(p,CJ1,(.26,.20,.24),.008)-(.003*(fbm(p,9,1)-.5) if f else 0)
    def p_s(p,n): c,g=lleno(p,C(196,150,96),.10); c=c*(.80+.36*fbm(p*V(1,5,1),8,3))[...,None]; c,g=mezcla(c,g,(np.abs(p[...,0])<.030)&(np.abs(n[...,0])<.7),C(206,176,120),.38); rz=np.where(p[...,0]>0,-p[...,2],p[...,2]); return mezcla(c,g,(np.abs(n[...,0])>.7)*rotulo(rz,p[...,1],'FRÁGIL',.085),C(190,34,28),.12)
    v.pon('suelta',lambda p:fs_(p,False),(-.30,-.24,-.28),(.30,.24,.28),.012,90,p_s,fs_,.7,ao=.02)
    pon_rueda(v,'rueda',RR,.175,.150,C(226,132,20),2200,1.1,agujeros=0,dibujo='taco')
    o=lambda c:(lambda q:q+np.array(c)*E); v.guarda(lejos=2400,poses={'suelta':[],'cabeza':o(cab),'rueda':[o((s*VIA,RR,z)) for s in(1,-1) for z in(ZD,ZT)]}); print('cabeza',[round(float(a)*E,4) for a in cab])
