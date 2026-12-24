#!/usr/bin/env python3
"""El kebab del tejado (diseño propio): asador vertical de chapa con el rollo de carne dando vueltas. El cero, en el techo del coche; se abre hacia atrás (−z)"""
from calle import *
def asador(p,f=True):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; d=caja(p,(0,.17,0),(.46,.115,.38),.018); d=np.minimum(d,caja(p,(0,1.505,.03),(.47,.050,.40),.012)); 
    pan=np.maximum(poli(x,z,[(0,.34),(.20,.34),(.44,.02),(.44,-.24),(.415,-.24),(.415,.01),(.19,.315),(0,.315)],0.),np.abs(y-.88)-.60); d=np.minimum(d,pan)
    d=np.minimum(d,cil(p,(0,.28,-.03),(0,1.56,-.03),.012)); d=np.minimum(d,cil(p,(0,1.52,-.03),(0,1.60,-.03),.075,.01))
    if f:
        d=surco(d,np.where((y>.36)&(y<1.40)&(z>-.2),np.abs(caja2(x-.0,y-.88,.16,.42,.01)),9.),.006,.005); d=np.where((z<-.36)&(y<.27),surco(d,caja2(p[...,0],y-.17,.43,.085,.01),.005,.005),d)
    return d
def p_asa(p,n):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; c,g=metal(p,n,(206,208,212),.90,3,.12); q=(y>.40)&(y<1.36)&(z>-.21); lado=(x>.215)&(n[...,2]<.1)&(z<.29); fon=(x<.165)&(z>.29)&(n[...,2]<-.5); k=q&(lado|fon); a=np.where(fon,p[...,0],z*1.2+x*.6); m=(np.abs(rep(a,.030))<.0045)|(np.abs(rep(y,.030))<.0045); c,g=mezcla(c,g,k,np.where(m[...,None],C(120,40,20),C(255,104,24)*(.8+.4*ruido(p,14,2))[...,None]),.2)
    fr=(z<-.36)&(n[...,2]<-.5)&(y<.29); c,g=mezcla(c,g,fr&(np.hypot(x-.31,y-.17)<.078),C(210,54,24),.4); c,g=mezcla(c,g,fr&(np.hypot(x-.31,y-.17)<.056),C(22,22,24),.4); c,g=mezcla(c,g,fr&(caja2(p[...,0],y-.17,.026,.040,.006)<0),C(196,20,22),.5); a=-p[...,0]
    t=(y>1.45)&(np.abs(n[...,1])<.5); return mezcla(c,g,t*rotulo(np.where(z<0,-p[...,0],p[...,0]),y,'KEBAB EL TECHO',.062,0,1.505),C(190,24,24),.4)
def carne(p,f=True):
    """el rollo: lonchas apiladas, más gordo arriba"""
    y=p[...,1]; r=np.hypot(p[...,0],p[...,2]); a=np.arctan2(p[...,0],p[...,2]); R=it(y,[.40,.44,.70,1.10,1.28,1.36,1.40],[.10,.165,.215,.265,.260,.17,.05]); d=np.maximum((r-R)*.9,np.maximum(.40-y,y-1.40))
    if f: q=np.stack([np.cos(a)*.3,y,np.sin(a)*.3],-1); w=y+.012*np.sin(a*3+y*20)+.010*(ruido(q,9,2)-.5); s=np.abs(rep(w,.052)); d=d+.014*ss(.018,.026,s)-.022*(fbm(q*V(1,2.4,1),13,4)-.5)
    return d
def p_car(p,n):
    y=p[...,1]; a=np.arctan2(p[...,0],p[...,2]); q=np.stack([np.cos(a)*.3,y,np.sin(a)*.3],-1); f=fbm(q*V(1,2.2,1),11,3); c,g=lleno(p,C(196,112,52),.42); c=c*(.70+.6*f)[...,None]; c,g=mezcla(c,g,ss(.55,.70,f)*.8,C(226,158,82),.45); c,g=mezcla(c,g,ss(.50,.66,fbm(q*V(1,3,1),17,7))*.75,C(112,48,20),.40); w=y+.012*np.sin(a*3+y*20)+.010*(ruido(q,9,2)-.5); c,g=mezcla(c,g,ss(.018,.026,np.abs(rep(w,.052)))*.7,C(78,32,16),.3); return mezcla(c,g,(y>1.31)*.9,C(214,150,70),.4)
if __name__=='__main__':
    E=1.0; v=Vehiculo('kebab',E,768); T=lambda pts,r,c=(.80,.81,.83),g=.9,l=6,pa='caja':v.tubo(pa,pts,r,c,g,l)
    v.pon('caja',lambda p:asador(p,False),(-.52,.03,-.42),(.52,1.64,.46),.0105,1500,p_asa,asador,1.,ao=.06)
    for s in(1,-1):
        for z in(-.30,.30): T([(s*.38,.0,z),(s*.38,.06,z)],.030,(.08,.08,.09),.2,7)
        T([(s*.31,.17,-.385),(s*.31,.17,-.41)],.040,(.06,.06,.07),.35,9); caja_malla(v,'caja',(s*.31,.17,-.418),(.007,.038,.010),(.95,.4,.2),.4)
    torno_malla(v,'caja',[(.001,.290),(.17,.292),(.225,.33),(.265,.385),(.272,.385),(.235,.325),(.18,.284)],(0,0,-.03),18,(.80,.81,.83),.92)
    # tomate y cebolla en la punta, platito de limones y botes de salsa a los lados
    bola_malla(v,'caja',(0,1.43,-.03),.050,(.82,.12,.08),8,5,.45)
    for s,co in((1,(.95,.94,.90)),(-1,(.80,.14,.08))): torno_malla(v,'caja',[(.035,.285),(.038,.39),(.026,.42),(.008,.44),(.006,.48),(.001,.48)],(s*.40,0,-.31),8,co,.45)
    v.pon('carne',lambda p:carne(p,False),(-.29,.38,-.29),(.29,1.42,.29),.0115,900,p_car,carne,1.25,ao=.05)
    # el cuchillo: el cero en la hoja, que corre arriba y abajo pegada a la carne
    P=[(.0,.0,.004),(.0,.40,.004),(.030,.38,.004),(.034,.0,.004)]
    for s in(1,-1): Q=[(a,b,s*.003) for a,b,c in P]; v.malla('cuchillo',Q,[(0,0,s)]*4,v._orienta(Q,[(0,0,s)]*4,[[0,1,2],[0,2,3]]),(.86,.87,.89),.95)
    T([(.016,.0,0),(.016,-.13,0)],.016,(.16,.12,.10),.35,6,'cuchillo')
    o=lambda c:(lambda q:q+np.array(c)); v.guarda(lejos=1300,poses={'carne':o((0,0,-.03)),'cuchillo':o((.24,.75,-.22))})
