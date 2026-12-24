#!/usr/bin/env python3
"""El Auriga (diseño propio): patinete de dos ruedas que se aguanta solo, disfrazado de carro de carreras romano, con su romano de gafas de sol"""
from piezas_circo import *
from elefante import p_marfil
ROJ=C(178,24,30); ORO=C(224,172,72); RR=.30; XR=.40; YP=.36
def an(y): return .40+.10*np.clip((y-.40)/.70,0,1)
def cuba(p,f=True):
    """media luna que lo tapa por delante y por los lados, abierta por detrás"""
    x,y,z=np.abs(p[...,0]),p[...,1],p[...,2]; r=np.hypot(p[...,0]/1.02,(z-.02)); R=an(y); bo=1.16-.30*ss(.12,-.34,z)**1.3; ab=.30+.10*ss(.0,.35,z)+.18*np.exp(-((z+.02)/.20)**2)*(x>.2); d=np.maximum(np.maximum(np.abs(r-R)-.018,y-bo),np.maximum(ab-y,-.30-z)); ri=np.where(z>-.32,np.hypot(r-R,y-bo)-.026,9.); d=u(d,ri,.008); d=u(d,np.where((z>-.32)&(y<.7),np.hypot(r-R,y-ab)-.020,9.),.008); d=u(d,np.where((y>ab)&(y<bo),np.hypot(r-R,z+.30)-.022,9.),.008)
    return d
def dibujo_c(p):
    """filigrana propia: laureles y un águila de trazo suelto"""
    y=p[...,1]; z=p[...,2]-.02; a=np.arctan2(p[...,0],z); s=a*.46; k=np.full(y.shape,9.,F)
    def esp_(x0,y0,sg,e=1.):
        X=(s-x0)*sg/e;Y=(y-y0)/e; r=np.hypot(X,Y); t=np.arctan2(Y,X); q=np.abs(r-.020-.014*((t+math.pi)))*1.0; return np.where(r<.115,q-.006,9.)*e
    for x0,y0,sg,e in((.50,.86,1,1.),(-.50,.86,-1,1.),(.36,.66,-1,.8),(-.36,.66,1,.8),(.66,.62,1,.7),(-.66,.62,-1,.7)): k=np.minimum(k,esp_(x0,y0,sg,e))
    # laurel alrededor de un rayo, delante
    r=np.hypot(s,y-.80); t=np.arctan2(s,y-.80); w=ang(t+.12,16); h=np.hypot((w*r)/.55,(r-.155))-.024; k=np.minimum(k,np.where(np.abs(t)<2.9,h,9.)); k=np.minimum(k,np.where(np.abs(t)<2.9,np.abs(r-.155)-.004,9.)); ra=poli(s,y,[(.012,.905),(-.052,.795),(-.008,.795),(-.026,.700),(.052,.822),(.008,.822),(.050,.905)],.002); return np.minimum(k,ra)
def p_cuba(p,n):
    x,y,z=np.abs(p[...,0]),p[...,1],p[...,2]; r=np.hypot(p[...,0]/1.02,(z-.02)); fu=r>an(y); c,g=lleno(p,ROJ,.47); c=c*(.88+.2*fbm(p,3,3))[...,None]; k=dibujo_c(p); c,g=mezcla(c,g,fu*ss(.003,-.002,k),ORO,.82); c,g=mezcla(c,g,~fu,cuero(p,n,(96,60,38),3)[0],.2); bo=1.16-.30*ss(.12,-.34,z)**1.3; ab=.30+.10*ss(.0,.35,z)+.18*np.exp(-((z+.02)/.20)**2)*(x>.2); e=(np.hypot(r-an(y),y-bo)<.030)|(np.hypot(r-an(y),y-ab)<.024)|(np.hypot(r-an(y),z+.30)<.026); return mezcla(c,g,e,ORO,.86)
def rueda_r(p,f=True):
    x=np.abs(p[...,0]); y,z=p[...,1],p[...,2]; r=np.hypot(y,z); a=np.arctan2(z,y); d=-u(-(np.abs(r-.272)-.030),-(x-.052),.02); d=np.minimum(d,np.maximum(np.abs(x-.030)-.012,r-.246)); 
    if f: d=np.where(x>.02,d-.012*((np.abs(ang(a,8))*r<.016)&(r>.06)&(r<.215))-.012*(np.abs(r-.215)<.014),d); d=np.maximum(d,-np.maximum(np.abs(ang(a,30))*r-.004,.292-r))
    d=u(d,elip(p*V(1,1,1),(0,0,0),(.075,.055,.055)),.01); return d
def p_rued(p,n): x=np.abs(p[...,0]); r=np.hypot(p[...,1],p[...,2]); a=np.arctan2(p[...,2],p[...,1]); c,g=goma(p,n,3); k=r<.246; c,g=mezcla(c,g,k,ROJ,.46); return mezcla(c,g,k&(((np.abs(ang(a,8))*r<.018)&(r<.215))|(np.abs(r-.215)<.016)|(r<.062)),ORO,.84)
def base_s(p):
    d=caja(p,(0,YP-.045,-.02),(.30,.045,.24),.03); d=np.minimum(d,cil(p,(-XR,RR,0),(XR,RR,0),.055,.01)); d=np.minimum(d,caja(p,(0,.27,.0),(.24,.06,.16),.03)); d=np.minimum(d,caps(p,(0,.36,.20),(0,1.20,.30),.030)); d=np.minimum(d,caps(p,(-.26,1.235,.30),(.26,1.235,.30),.018)); d=np.minimum(d,cil(esp(p),(.17,1.235,.30),(.275,1.235,.30),.026,.006)); return np.minimum(d,elip(p,(0,1.25,.31),(.075,.05,.045)))
def musculos(q):
    """coraza de bronce con los músculos repujados; q en ejes del pecho"""
    e=esp(q); d=elip(q,(0,-.02,.0),(.185,.215,.135)); d=u(d,elip(e,(.072,.045,.085),(.082,.062,.055)),.018)
    for i,y in enumerate((-.055,-.105,-.155)): d=u(d,elip(e,(.034,y,.108-.006*i),(.036,.027,.034)),.010)
    d=u(d,elip(e,(.105,-.09,.070),(.040,.085,.045)),.02); return d
if __name__=='__main__':
    E=1.30; v=Vehiculo('cuadriga',E,1408); f0=lambda f:(lambda p:f(p,False)); T=lambda pa,pts,r,c,g=.4,l=6:v.tubo(pa,pts,r,c,g,l)
    v.pon('caja',cuba,(-.56,.24,-.36),(.56,1.24,.58),.0115,2400,p_cuba,None,1.35,ao=.06); v.pon('caja',base_s,(-.46,.18,-.28),(.46,1.32,.38),.0115,1100,lambda p,n:mezcla(*lleno(p,C(38,39,42),.35),(p[...,1]>YP-.012)&(p[...,1]<.40),C(20,20,21)*(1+.5*(np.abs(rep(p[...,0],.04))<.008))[...,None],.1),None,.6)
    v.pon('ruedita',f0(rueda_r),(-.09,-.32,-.32),(.09,.32,.32),.0095,1300,p_rued,rueda_r,1.0,ao=.03)
    J,cab,mi=de_pie(0,YP,-.05,[(.245,.945,.275),(-.40,1.60,-.16)],0.,barra=[((.225,.875,.35),(1,0,0),(0,1,.15),-1),None],codo=(.7,-.6,-.5),abre=.11); J['rb']=.026
    ca=Cara(.42,(214,164,130),(52,38,28),barba=.25,sonrisa=.3,corte=.2,pomulos=1.1); h=Persona(J,ca,cab,(0,0,1),(0,1,0),1.16,0.); A=Ropa(); L=lambda p:loc(p,h.bp)
    def coraza(p,f):
        q=L(p); d=musculos(q); d=np.maximum(d,-elip(q,(0,.215,.02),(.085,.085,.12))); e=esp(q); return res(d,elip(e,(.215,.13,-.01),(.075,.10,.10)),.01)-(.004*(fbm(q,20,3)-.5) if f else 0)
    def p_cor(p,n):
        q=L(p); c,g=lleno(p,C(222,176,84),.88); c=c*(.72+.5*fbm(q,8,3))[...,None]; b=(np.abs(musculos(q))<.05); y=q[...,1]; r=np.hypot(q[...,0],y-.085); c,g=mezcla(c,g,(q[...,2]>.03)&(((np.abs(ang(np.arctan2(q[...,0],y-.085),10))*r<.007)&(r>.014)&(r<.038))|(r<.010)),C(120,74,36),.7); return mezcla(c,g,(y<-.20)&(y>-.24),C(120,74,36),.7)
    def faldon(p,f):
        q=loc(p,h.bq); x,y,z=q[...,0],q[...,1],q[...,2]; r=np.hypot(x/1.12,z); a=np.arctan2(x/1.12,z); R=.150+.16*np.clip(.06-y,0,.4)*1.; d=np.maximum(np.abs(r-R-.006*((np.floor((a+9.)/(math.tau/22)).astype(int))%2))-.010,np.maximum(y-.07,-.27-y)); return d+(.010*(np.abs(ang(a,22))*r>.019) if f else 0)
    def p_fal(p,n): q=loc(p,h.bq); a=np.arctan2(q[...,0]/1.12,q[...,2]); r=np.hypot(q[...,0],q[...,2]); y=q[...,1]; c,g=cuero(p,n,(120,62,34),3); w=np.abs(ang(a,22))*r; c,g=mezcla(c,g,(np.hypot(w,rep(y+.02,.075))<.011),ORO,.85); return mezcla(c,g,(y<-.245),ORO,.8)
    def tunica(p,f):
        d=h.cadera(p,.012)
        for k in(0,1): d=u(d,h.manga(p,k,.42,.020),.03); d=u(d,h.pernera(p,k,.55,.034),.04)
        return u(d,h.tronco(p,.004),.03)-(caida(p,.008,22,5) if f else 0)
    def carne(p,f):
        d=9.
        for k in(0,1): d=np.minimum(d,h.pernera(p,k,2.,.006,(.090,.064,.060,.040)))
        d=np.minimum(d,u(h.manga(p,0,2.,.010,(.060,.050,.045,.030)),h.mano(p,0),.014)); return d
    def munequera(p,f): B,C_=V(*J['co'][0]),V(*J['mu'][0]); return caps(p,tuple(B+(C_-B)*F(.45)),tuple(B+(C_-B)*F(.92)),.053,.043)
    def sand(p,f):
        d=np.minimum.reduce([zapato(p,J['to'][k],J['pie'][k],e=1.10,cana=.0)[1] for k in(0,1)])
        for k in(0,1):
            a,b=V(*J['to'][k]),V(*J['ro'][k]); c_=caps(p,tuple(a),tuple(a+(b-a)*F(.70)),.050,.068); t=((p-a)@(b-a))/float((b-a)@(b-a)); aa=np.arctan2(p[...,0]-a[0],p[...,2]-a[2]); w=np.minimum(np.abs(rep(t*3.2+aa/math.tau,.5)),np.abs(rep(t*3.2-aa/math.tau,.5)))*.13; d=np.minimum(d,np.maximum(np.maximum(np.abs(c_)-.006,w-.009),np.maximum(-.02-t,t-.72)))
        return d
    A.pon(coraza,p_cor).pon(faldon,p_fal).pon(tunica,lambda p,n:tela(p,n,C(236,230,218),4)).pon(carne,h.piel).pon(munequera,lambda p,n:mezcla(*cuero(p,n,(92,52,32),3),np.abs(rep((p@V(0,1,0)),.05))<.006,ORO,.8)).pon(sand,lambda p,n:cuero(p,n,(110,64,36),5))
    v.pon('romano',A.campo(False),(-.36,YP-.03,-.36),(.44,YP+1.56,.42),.0105,5600,A.pinta,A.campo(),1.15,ao=.07)
    def casco(q,f=True):
        x,y,z=q[...,0],q[...,1],q[...,2]; e=esp(q); d=elip(q,(0,.050,-.010),(.106,.106,.126)); d=np.maximum(d,.030-y-.30*np.minimum(z,0)*-1.*0); nu=np.maximum(np.maximum(np.abs(np.hypot(x,z+.01)-.112-.25*np.clip(.03-y,0,1))-.005,y-.040),np.maximum(-.060-y,z+.045)); vi=np.maximum(np.maximum(np.abs(y-.052+.0*z)-.009,np.hypot(x,z+.0)-.140),.055-z); ca=np.maximum(np.abs(np.hypot(e[...,0],z*.9)-.092)-.005,poli(z,y,[(-.035,.050),(.040,.050),(.050,.000),(.040,-.075),(.010,-.080),(-.020,-.030)],.006)); d=np.minimum(d,np.minimum(nu,np.minimum(vi,ca)))
        d=np.minimum(d,cil(q,(0,.14,-.01),(0,.185,-.01),.014,.003)); return d-(.004*np.sin(np.arctan2(x,z)*10)*(np.abs(y-.075)<.012) if f else 0)
    def cresta(q,f=True): y=q[...,1]-.075; z=q[...,2]+.012; r=np.hypot(y,z*.92); a=np.arctan2(z,y); d=np.maximum(np.maximum(np.abs(r-.158)-.050-.012*np.cos(a),np.abs(q[...,0])-.017-.012*ss(.15,.21,r)),-.4*np.abs(z)+.012-y); return d-(.006*np.sin(a*64)*ss(.14,.2,r) if f else 0)
    def gafas(q,f=True): e=esp(q); g_=np.maximum(np.abs(elip(q,(0,-.005,-.004),(.092,.12,.112)))-.0045,np.maximum(poli(e[...,0],q[...,1],[(.006,.020),(.064,.022),(.066,-.006),(.044,-.022),(.016,-.018)],.004),.03-q[...,2])); return np.minimum(g_,np.minimum(caps(q,(-.012,.012,.106),(.012,.012,.106),.0035),caps(e,(.060,.012,.076),(.084,.006,-.01),.0035)))
    h.pon_cabeza(v,'cabeza',4200,1.6,.0048,mas=[(casco,lambda q,n:(lambda c,g:(c*(.75+.45*fbm(q,14,3))[...,None],g))(*lleno(q,C(222,176,84),.88))),(cresta,lambda q,n:(lambda c,g:(c*(.6+.7*ruido(q*V(1,60,60)*.1,9,3))[...,None],g))(*lleno(q,C(214,26,30),.06))),(gafas,lambda q,n:lleno(q,C(14,14,18),.53))],hi=(.15,.32,.24),lo=(-.15,-.185,-.24))
    # el brazo de la jabalina: hombro en el cero, echado para atrás
    ho=np.array(J['ho'][1]); B,M_=np.array(J['co'][1])-ho,np.array(J['mu'][1])-ho; u1=(M_-B)/np.linalg.norm(M_-B); pu=M_+u1*.075; di=np.array([.03,-.02,1.]); di/=np.linalg.norm(di); do=np.cross(u1,di)
    fb=lambda p,f=True:np.minimum(u(u(caps(p,(0,0,0),tuple(B),.064,.050),caps(p,tuple(B),tuple(M_),.049,.030),.02),agarre(p,tuple(pu),tuple(di),tuple(do),.014),.014),9.)
    v.pon('brazo',lambda p:np.minimum(fb(p),elip(p,(0,.0,0),(.085,.075,.085))),(-.50,-.20,-.40),(.14,.46,.20),.0105,900,lambda p,n:(lambda c,g:mezcla(*mezcla(c,g,elip(p,(0,.0,0),(.085,.075,.085))<.004,C(236,230,218),.05),caps(p,tuple(B+(M_-B)*.40),tuple(B+(M_-B)*.85),.060,.05)<-.004,C(92,52,32),.3))(*h.piel(p,n)),None,1.,ao=.05)
    T('jabalina',[pu-di*.85,pu+di*.75],.013,(.60,.42,.25),.25); T('jabalina',[pu+di*.75,pu+di*1.15],[.008,.008],(.62,.63,.65),.85,5); T('jabalina',[pu+di*1.15,pu+di*1.19,pu+di*1.36],[.010,.028,.001],(.74,.75,.78),.88,4)
    # capa: cero en los hombros, hacia atrás
    n_,m_=9,8; P=[];Kc=[];Tt=[]
    for i in range(n_+1):
        for j in range(m_+1): t=i/n_; s=(j/m_-.5)*2; P.append((s*(.19+.20*t),-.95*t*(1-.10*t)+.02*math.cos(s*9)*t,-.10-.42*t-.05*(1-s*s)*(1-t)+.03*math.sin(s*9)*t)); Kc.append((.62,.05,.08) if (t<.95 and abs(s)<.94) else (.86,.66,.26))
    for i in range(n_):
        for j in range(m_): k=i*(m_+1)+j; Tt+=[[k,k+1,k+m_+1],[k+1,k+m_+2,k+m_+1]]
    for s in(1,-1): N=[(0,.42*s,-.9*s)]*len(P); v.malla('capa',np.array(P)+[0,.002*s,-.004*s],N,v._orienta(P,N,Tt),Kc,.08)
    for s in(1,-1): bola_malla(v,'romano',(s*.13,YP+1.42,.02),.028,(.9,.7,.3),7,5,.85)
    o=lambda *c:(lambda q:q+np.array(c)*E); v.guarda(lejos=2400,poses={'cabeza':o(*cab),'brazo':o(*ho),'jabalina':o(*ho),'capa':o(0,YP+1.42,-.05),'ruedita':[o(s*XR*1.18,RR,0) for s in(1,-1)]}); print('cabeza',np.round(np.array(cab)*E,4),'hombro',np.round(ho*E,4),'capa',(YP+1.42)*E,'mano',np.round(pu*E,3))
