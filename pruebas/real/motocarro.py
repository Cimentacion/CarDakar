from comun import *
from persona import *
TURQ=C(106,160,148); AG=C(26,27,28)
def cab(p):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]
    w=it(y,[.28,.40,.62,.85,1.05,1.25,1.5,1.70],[.52,.575,.635,.66,.662,.635,.575,.52]); zf=it(y,[.28,.40,.62,.85,1.0,1.10,1.3,1.5,1.70],[1.04,1.14,1.25,1.30,1.30,1.27,1.16,1.05,.93]); zr=.30
    r=np.where(z>.8,it(y,[.28,.6,1.0,1.7],[.20,.25,.30,.34]),.07); d=caja2(x,z-(zf+zr)/2,w,(zf-zr)/2,r)
    d=y_(d,y-(1.725-.10*(x/.55)**2-.06*np.abs((z-.66)/.42)**3),.11); d=y_(d,.30-y,.05)
    # morro central y ojos de los faros
    d=u(d,caps(p,(0,.55,1.24),(0,.98,1.30),.07,.05),.10)
    q=esp(p); d=u(d,elip(q,(.40,.955,1.18),(.150,.150,.20)),.07); return d
def pb(x,y): return poli(np.abs(x),y,[(0,1.155),(.50,1.155),(.555,1.20),(.485,1.545),(.43,1.585),(0,1.585)],.012)          # parabrisas
def vl(z,y): return poli(z,y,[(.47,1.12),(.92,1.12),(.90,1.36),(.82,1.52),(.52,1.52),(.47,1.46)],.02)      # ventanilla
def vt(x,y): return caja2(x,y-1.36,.33,.13,.05)
def puerta(z,y): return poli(z,y,[(.40,.36),(.98,.36),(1.03,.60),(1.03,.95),(.99,1.12),(.965,1.36),(.88,1.585),(.42,1.585)],.012)
def cabina(p,fino=True):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; c=cab(p); fr=pb(x,y); la=vl(z,y); tr=vt(x,y); q=p.copy(); q[...,1]=np.maximum(q[...,1],.34); d=np.maximum(c,-(c+.022)); k=.004
    if fino:
        c2=c; lat=(x>.42)&(z<1.0); fre=(z>.88); g=np.where(lat,np.abs(la),np.where(fre,np.abs(fr),np.where(z<.36,np.abs(tr),9.)))
        c2=c-.010*ss(.026,.016,g); pu=np.where((x>.35)&(z<1.12),puerta(z,y),9.); c2=surco(c2,pu,.009,.012); c2=bulto(c2,np.where(x>.4,np.maximum(np.abs(y-1.600+.05*ss(.8,1.05,z))-.0,0),9.),.012,.010); c2=c2-.005*ss(.02,.0,np.abs(y-1.035))*ss(.4,.55,x); d=np.maximum(c2,-(c+.022))
        # bisagras y tirador
        e=esp(p)
        for yy in (.52,.92): d=u(d,caps(e,(float(it(np.array([yy]),[.5,.95],[.606,.665])[0])+.0,yy-.03,1.045),(float(it(np.array([yy]),[.5,.95],[.606,.665])[0]),yy+.03,1.045),.013),.003)
        d=u(d,caja(e,(.672,.985,.475),(.006,.013,.045),.005),.003); d=u(d,caps(e,(.688,.985,.44),(.688,.985,.53),.008,.006),.003)
    d=res(d,np.where(z>.88,fr,1.),k); d=res(d,np.where((x>.4),la,1.),k); d=res(d,np.where(z<.5,tr,1.),k); return d
def pinta_cab(p,n):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; c,g=chapa(p,n,TURQ,.42,.30,.42,1,.28,.95); den=cab(p)<-.014; c=np.where(den[...,None],c*.55,c); g=np.where(den,.1,g)
    lat=(x>.42)&(z<1.0); fre=(z>.88); k=np.where(lat,np.abs(vl(z,y)),np.where(fre,np.abs(pb(x,y)),np.where(z<.36,np.abs(vt(x,y)),9.))); c,g=mezcla(c,g,ss(.022,.018,k),AG,.22)
    pu=np.where((x>.35)&(z<1.12),puerta(z,y),9.); c,g=mezcla(c,g,ss(.008,.004,np.abs(pu)),C(30,34,32),.05); c,g=mezcla(c,g,ss(.04,.0,np.abs(pu))*ss(.62,.74,fbm(p,16,4))*.6,C(116,72,44),.05)
    rx=np.where(p[...,0]>0,-z,z); s=np.where(p[...,0]>0,-1,1); la=(x>.5); c,g=mezcla(c,g,la*rotulo(rx,y,'004',.055,s*.60,.70),C(24,30,32),.2)
    # escudito inventado: media luna y sol
    ex=z-.60; ey=y-.84; es=caja2(ex,ey,.028,.034,.012); c,g=mezcla(c,g,la*ss(.002,-.002,es),C(196,58,40),.35); c,g=mezcla(c,g,la*ss(.002,-.002,np.maximum(es+.004,ey)),C(238,200,92),.35)
    c,g=mezcla(c,g,la*rotulo(rx,y,'630 KG',.035,s*.98,.50),C(24,30,32),.2)
    e=np.minimum(x-.60,0); c,g=mezcla(c,g,ss(.002,.0,np.minimum(caja(esp(p),(.672,.985,.475),(.006,.013,.045),.005),caps(esp(p),(.688,.985,.44),(.688,.985,.53),.008,.006))),C(190,192,194),.85); return c,g
# ---- caja de carga
BZ0,BZ1,BW,BY0,BY1=-1.52,.24,.60,.62,1.24
def cof(p):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; d=caja2(z-(BZ0+BZ1)/2,x,(BZ1-BZ0)/2,BW,.02); return y_(y_(d,y-(BY1+.115*np.sqrt(np.maximum(1-(x/.66)**2,0))),.03),BY0-y,.012)
def tapa(x,z): return caja2(x-.30,z-(-.10),.20,.24,.03)
def cofre(p):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; d=cof(p); yy=rep(y-.735,.074); ner=ss(.030,.012,np.abs(yy))*ss(.65,.67,y)*ss(1.19,1.17,y); la=(x>.56)&(z>BZ0+.05)&(z<BZ1-.05); tr=(z<BZ0+.04)&(x<.545); d=d-.014*np.where(la,ner*ss(.0,.04,z-BZ0-.05)*ss(0,.04,BZ1-.05-z),np.where(tr,ner*ss(.545,.52,x),0.))
    d=bulto(d,np.where(y>1.2,z-BZ0-.012,9.),.02,.012); d=bulto(d,np.where(y>1.2,z-BZ1+.012,9.),.02,.012); d=d-.008*ss(.018,.010,np.abs(y-1.225))*(x>.5)
    t=tapa(p[...,0],z); d=np.where(y>1.22,surco(d-.004*ss(.006,-.004,t),t,.006,.012),d); d=np.where(z<BZ0+.05,surco(d,caja2(p[...,0],y-.92,.565,.29,.03),.007,.012),d)
    for c in ((-.36,1.10),(.36,1.10)): d=u(d,cil(p,(c[0],c[1],BZ0-.028),(c[0],c[1],BZ0+.02),.020),.004)
    d=u(d,caps(p,(-.30,1.10,BZ0-.03),(.30,1.10,BZ0-.03),.008),.003); return d
def pinta_cof(p,n):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; c,g=chapa(p,n,TURQ*V(.97,1.0,1.0),.5,.42,.36,7,.45,1.25); t=np.where(y>1.2,np.abs(tapa(p[...,0],z)),9.); c,g=mezcla(c,g,ss(.006,.002,t),C(28,34,32),.05); c,g=mezcla(c,g,(z<BZ0+.05)*ss(.007,.003,np.abs(caja2(p[...,0],y-.92,.565,.29,.03))),C(28,34,32),.05)
    c,g=mezcla(c,g,ss(.02,.0,np.abs(y-BY0-.01))*.8*ss(.4,.6,fbm(p,9,3)),C(112,66,40),.05); la=(x>.58); rx=np.where(p[...,0]>0,-z,z); s=np.where(p[...,0]>0,-1,1); c,g=mezcla(c,g,la*rotulo(rx,y,'EL TOMILLO',.12,s*-.66,.95)*.62*ss(.30,.50,fbm(p,22,5)),C(232,232,220),.3); c,g=mezcla(c,g,ss(.003,.0,caps(p,(-.30,1.10,BZ0-.03),(.30,1.10,BZ0-.03),.010)),C(150,150,148),.7); return c,g
# ---- bajos: largueros, motor, brazos, guardabarros
def bajos(p):
    q=esp(p); d=caja(q,(.24,.52,-.55),(.035,.05,1.02),.012); d=np.minimum(d,caja(q,(0,.58,-.62),(.56,.03,.88),.01)); d=np.minimum(d,caja(q,(0,.42,.30),(.30,.10,.10),.03)); d=np.minimum(d,cadena(q,[(.20,.42,.10,.05),(.42,.34,-.55,.045),(.50,.30,-.78,.05)],.02)); d=np.minimum(d,cil(q,(-.2,.38,-.72),(.2,.38,-.72),.13,.03)); d=np.minimum(d,cil(p,(-.52,.29,-.80),(.52,.29,-.80),.032)); d=np.minimum(d,cil(q,(.40,.34,-.70),(.40,.60,-.66),.035)); d=np.minimum(d,caja(p,(0,.545,BZ0+.0),(.58,.03,.03),.008)); return d
def pinta_baj(p,n): c,g=lleno(p,C(44,46,44),.14); a=fbm(p,8,2); c,g=mezcla(c,g,ss(.45,.65,a)*.8,C(112,92,70),.04); return mezcla(c,g,ss(.62,.72,fbm(p,13,5)),C(104,60,36),.04)
def alas(p):
    x=np.abs(p[...,0]);y=p[...,1]-.31;z=p[...,2]+.80; r=np.sqrt(y*y+z*z); a=np.arctan2(y,z); s=y_(np.abs(r-.375)-.009,np.abs(x-.605)-.105,.012); s=y_(s,.02-y-.10*ss(.0,-.4,z),.02); la=y_(y_(np.abs(x-.700)-.008,r-.378,.01),r*-1+.315,.004); la=y_(la,.02-y-.10*ss(0,-.4,z),.02); d=u(s,la,.02); return bulto(d,np.where(x>.69,r-.36,9.),.012,.006)
def escape(p): return np.minimum(caps(p,(-.18,.30,-.60),(-.30,.28,-1.05),.022),np.minimum(cil(p,(-.32,.29,-1.02),(-.32,.29,-1.42),.062,.02),caps(p,(-.32,.28,-1.40),(-.32,.26,-1.60),.022)))
def luces(p):
    q=esp(p); d=np.minimum(cil(q,(.46,.775,BZ0-.035),(.46,.775,BZ0+.01),.042,.01),caja(q,(.545,.665,BZ0-.012),(.055,.028,.025),.01)); d=np.minimum(d,caja(p,(0,.80,BZ0-.022),(.15,.085,.008),.004)); d=np.minimum(d,cil(p,(-.07,.905,BZ0-.05),(.07,.905,BZ0-.05),.028)); d=np.minimum(d,caja(q,(.61,.985,1.115),(.035,.028,.055),.018)); return d
def pinta_luz(p,n):
    c,g=lleno(p,C(150,150,148),.8); x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; at=z<0; c,g=mezcla(c,g,at*ss(.040,.036,np.sqrt((x-.46)**2+(y-.775)**2)),C(176,22,16),.46); c,g=mezcla(c,g,(at&(y<.71)),C(226,112,20),.44); c,g=mezcla(c,g,(z>0),C(228,116,22),.44); m=at&(y>.70)&(y<.89)&(x<.16); c,g=mezcla(c,g,m,C(226,226,216),.25); c,g=mezcla(c,g,m*rotulo(-p[...,0],y,'PV 1931',.052,0,.80),C(24,24,26),.2); return c,g
FD=(.22,.03,1.); FC=(.415,.965,1.392)
def ojos(p): q=esp(p); return np.minimum(np.minimum(*faro(q,FC,FD,.112,.17)[:2]),faro(q,FC,FD,.112,.17)[2])
def pinta_ojos(p,n):
    q=esp(p); a,b,k=faro(q,FC,FD,.112,.17); c,g=chapa(p,n,TURQ,.1,.1,.42,2,-3,-2); m=metal(p,n,(205,206,208),.95,1,.15); l=pinta_faro(q,FC,FD,.112); i=np.argmin(np.stack([a,b,k]),0); return np.choose(i[...,None],[c,m[0],l[0]]),np.choose(i,[g,m[1],l[1]])
def dentro(p):
    x=p[...,0]; d=caja(p,(0,.62,.50),(.52,.10,.18),.05); d=np.minimum(d,caja(gira(p,'x',-.12,(0,.9,.36)),(0,.90,.375),(.50,.20,.04),.035)); d=np.minimum(d,caja(p,(0,.40,.66),(.50,.02,.34),.005)); d=np.minimum(d,caps(p,(.0,.40,1.02),(0,.94,.94),.030)); d=np.minimum(d,cadena(p,[(-.27,.98,.86,.013),(-.12,.97,.92,.013),(.12,.97,.92,.013),(.27,.98,.86,.013)],.01)); d=np.minimum(d,caps(p,(-.29,.98,.85),(-.21,.98,.88),.020)); d=np.minimum(d,caps(p,(.29,.98,.85),(.21,.98,.88),.020)); return np.minimum(d,caja(p,(0,1.04,1.12),(.42,.05,.06),.03))
def pinta_den(p,n): y=p[...,1]; c,g=cuero(p,n,(58,52,46),4); return mezcla(c,g,(y<.45),C(60,58,54),.08)
if __name__=='__main__':
    v=Vehiculo('motocarro',1.42,1280)
    v.pon('caja',lambda p:cabina(p,False),(-.72,.24,.24),(.72,1.80,1.46),.0125,7000,pinta_cab,cabina,1.2,dentro=lambda p:cab(p)<-.012)
    v.pon('caja',cof,(-.66,.58,-1.58),(.66,1.42,.30),.016,1500,pinta_cof,cofre,1.05)
    v.pon('caja',bajos,(-.62,.20,-1.58),(.62,.66,.50),.012,2200,pinta_baj,None,.6)
    v.pon('caja',alas,(-.74,.28,-1.24),(.74,.74,-.36),.0075,1800,lambda p,n:chapa(p,n,TURQ,.7,.5,.34,5,.2,.8),None,.85)
    v.pon('caja',escape,(-.42,.20,-1.64),(-.14,.38,-.54),.010,500,lambda p,n:oxido(p,3),None,.6)
    v.pon('caja',luces,(-.68,.60,-1.62),(.68,1.04,1.20),.008,900,pinta_luz,None,1.0,ao=.03)
    v.pon('caja',ojos,(-.60,.80,1.20),(.60,1.12,1.48),.0075,1300,pinta_ojos,None,1.1,ao=.03)
    v.pon('caja',dentro,(-.60,.34,.28),(.60,1.14,1.22),.013,900,pinta_den,None,.5)
    for l in (1,-1):
        v.tubo('caja',[(l*.60,1.16,1.10),(l*.70,1.24,1.12),(l*.74,1.33,1.10)],.007,(.7,.7,.7),.85); a=np.array([l*.75,1.38,1.09])
        v.pon('caja',lambda p,a=a:np.maximum(elip(p,tuple(a),(.062,.062,.026)),-(p[...,2]-a[2]+.004)),tuple(a-.08),tuple(a+.08),.008,160,lambda p,n:metal(p,n,(190,192,194),.92),None,.8,ao=.02)
        v.tubo('caja',[(l*.10,1.13,1.30),(l*.12,1.15,1.31),(l*.30,1.42,1.165)],[.006,.006,.004],(.06,.06,.06),.2)
    # el del taller, con su mono azul y su gorra
    J=dict(pel=(0,.80,.47),pec=(0,1.075,.455),cue=(0,1.255,.475),mira=(0,-.04,1),ho=[(.180,1.205,.460),(-.180,1.205,.460)],co=[(.275,.995,.580),(-.275,.995,.580)],mu=[(.262,1.005,.800),(-.262,1.005,.800)],ca=[(.085,.785,.52),(-.085,.785,.52)],ro=[(.17,.790,.84),(-.17,.790,.84)],to=[(.17,.475,.93),(-.17,.475,.93)],pie=[(0,-.05,1),(0,-.05,1)],man=[((-.10,-.10,1),(0,-1,0),.75,.08),((.10,-.10,1),(0,-1,0),.75,.08)])
    ca=Cara(.62,(198,148,118),(96,90,84),barba=.5); h=Persona(J,ca,(0,1.405,.505),(0,0,1),(0,1,.02),1.04,.45); A=Ropa(); AZ=C(46,74,120)
    def mono(p,f):
        d=u(h.tronco(p,.016),h.cadera(p,.018),.05)
        for k in(0,1): d=u(d,h.manga(p,k,1.72,.017),.03); d=u(d,h.pernera(p,k,1.92,.020),.035)
        return d-(caida(p,.006,24,3)+sum(arrugas(p,J['ho'][k],J['co'][k],(.2,.95),.006,.07,100,k) for k in(0,1)) if f else 0)
    def p_mono(p,n): q=loc(p,h.bp); c,g=tela(p,n,AZ,5); c,g=mezcla(c,g,(np.abs(q[...,0])<.004)&(q[...,2]>0),C(190,170,90),.7); c,g=mezcla(c,g,(np.abs(caja2(np.abs(q[...,0])-.075,q[...,1]-.0,.040,.038,.006))<.0022)&(q[...,2]>0),AZ*.55); return mezcla(c,g,ss(.60,.75,fbm(p,14,8))*.5,C(30,34,40))
    def cu(p,f): return cuello_camisa(loc(p,base(J['cue'],(0,-.05,1),(0,1,.05)))+V(0,.006,0),f)
    def manos(p,f):
        d=9.
        for k in(0,1): d=np.minimum(d,u(h.mano(p,k),caps(p,tuple(V(*J['co'][k])*F(.4)+V(*J['mu'][k])*F(.6)),J['mu'][k],.033,.027),.014))
        return d
    A.pon(mono,p_mono).pon(cu,lambda p,n:tela(p,n,C(214,206,186),4)).pon(manos,h.piel)
    v.pon('caja',A.campo(False),(-.46,.44,.28),(.46,1.34,1.10),.0105,3600,A.pinta,A.campo(),.75,ao=.07)
    h.pon_cabeza(v,'caja',2600,1.5,mas=[(gorra,lambda q,n:pinta_gorra(C(92,84,74),q,n))],centro=False)
    cristal(v,'cristal',cab,'z',(-.58,.58),(1.13,1.61),pb,14)
    for l in (1,-1): cristal(v,'cristal',cab,'x',(.44,.95),(1.10,1.56),vl,8,sentido=l)
    cristal(v,'cristal',cab,'z',(-.36,.36),(1.21,1.51),vt,6,sentido=-1)
    # rueda de delante con su horquilla y su guardabarros (gira con la dirección); origen: centro de la rueda
    def ala(p): x=np.abs(p[...,0]);y,z=p[...,1],p[...,2]; r=np.sqrt(y*y+z*z); s=y_(np.abs(r-.350+.10*(x/.15)**2*.5)-.008,x-.125*np.sqrt(np.clip(1.15-(z/.5)**2*1.2,.05,1)),.02); s=y_(s,.03-y-.22*ss(0,-.3,z),.02); return s
    def horq(p): return np.minimum(cadena(p,[(.10,0,0,.03),(.105,.16,-.06,.03),(.05,.40,-.09,.035),(0,.46,-.10,.045)],.02),cil(p,(.10,.03,.02),(.10,.26,.06),.026))
    v.pon('delante',ala,(-.17,-.10,-.42),(.17,.40,.42),.0075,1200,lambda p,n:chapa(p,n,TURQ,.35,.35,.40,6,-.2,.25),None,.95)
    v.pon('delante',horq,(-.06,-.06,-.18),(.16,.54,.12),.010,400,pinta_baj,None,.6)
    pon_rueda(v,'rueda',.29,.135,.165,C(196,194,186),2600,1.25)
    v.guarda(poses={'delante':lambda q:q+np.array([0,.29,1.08])*1.42,'rueda':[lambda q,c=c:q+np.array(c)*1.42 for c in ((0,.29,1.08),(.59,.29,-.80),(-.59,.29,-.80))]})
