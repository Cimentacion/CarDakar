"""Persona sentada o de pie a partir de sus articulaciones: devuelve los campos de cada prenda. Lados: 0 = +x, 1 = −x"""
from gente import *
class Persona:
    """j: pel, pec, cue (puntos del tronco) · mira (dirección del pecho) · ho, co, mu, ca, ro, to (pares) · pie (pares de direcciones) · bar (pares (punto, eje, dorso, pulgar)) o man (pares (dir, palma))"""
    def __init__(s,j,cara,cab,mira_c=(0,0,1),arr_c=(0,1,0),ancho=1.,gordo=0.,pecho=0.): s.j=j; s.cara=cara; s.BC=base(cab,mira_c,arr_c); s.cab=cab; s.a=ancho; s.g=gordo; up=V(*j['cue'])-V(*j['pel']); s.bp=base(j['pec'],j.get('mira',(0,0,1)),up); s.bq=base(j['pel'],j.get('mira_p',j.get('mira',(0,0,1))),V(*j['pec'])-V(*j['pel'])); s.pe=pecho
    def tronco(s,p,gr=.012):
        q=loc(p,s.bp); r=loc(p,s.bq); a=s.a; g=s.g; d=elip(q,(0,.02,-.005),(.160*a+gr,.150+gr,.108+gr+.02*g)); D_=float(np.linalg.norm(V(*s.j['pec'])-V(*s.j['pel']))); d=u(d,elip(r,(0,D_*.46,.006+.03*g),(.150*a+gr+.03*g,.17+gr,.104+gr+.055*g)),.06)
        for k in range(2):
            h=s.j['ho'][k]; d=u(d,elip(p,h,(.064+gr,.062+gr,.064+gr)),.05)
        h0,h1=V(*s.j['ho'][0]),V(*s.j['ho'][1]); m=(h0+h1)/2+(V(*s.j['cue'])-(h0+h1)/2)*F(.35); d=u(d,caps(p,tuple(h0*.7+m*.3),tuple(h1*.7+m*.3),.050+gr),.05); d=u(d,caps(p,tuple(m),s.j['cue'],.058+gr*.6,.052+gr*.5),.04)
        if s.pe>0: e=esp(q); d=u(d,elip(e,(.076,-.012,.085),(.066+gr,.064+gr,.060+gr)),.03)
        return d
    def cadera(s,p,gr=.012): r=loc(p,s.bq); d=elip(r,(0,.0,-.012),(.160*s.a+gr,.105+gr,.112+gr)); return d
    def manga(s,p,k,hasta=2.,gr=.012,r=(.052,.041,.034,.025)):
        """0..1 brazo, 1..2 antebrazo"""
        A,B,C_=s.j['ho'][k],s.j['co'][k],s.j['mu'][k]; f=min(1.,hasta); M_=tuple(V(*A)+(V(*B)-V(*A))*F(f)); d=caps(p,A,M_,r[0]+gr,r[0]+(r[1]-r[0])*f+gr)
        if hasta>1: f=hasta-1; M_=tuple(V(*B)+(V(*C_)-V(*B))*F(f)); d=u(d,caps(p,B,M_,r[1]+gr*.9,r[2]+(r[3]-r[2])*f+gr*.8),.022)
        return d
    def mano(s,p,k,e=1.):
        if 'bar' in s.j and s.j['bar'][k]: c,ej,do,pu=s.j['bar'][k][:4]; return agarre(p,c,ej,do,s.j.get('rb',.014),e,pu)
        di,pa=s.j['man'][k][:2]; return abierta(p,s.j['mu'][k],di,pa,e,1 if k==0 else -1,*(s.j['man'][k][2:] if len(s.j['man'][k])>2 else (.5,.12)))
    def pernera(s,p,k,hasta=2.,gr=.012,r=(.082,.058,.052,.036)):
        A,B,C_=s.j['ca'][k],s.j['ro'][k],s.j['to'][k]; f=min(1.,hasta); M_=tuple(V(*A)+(V(*B)-V(*A))*F(f)); d=caps(p,A,M_,r[0]+gr,r[0]+(r[1]-r[0])*f+gr)
        if hasta>1: f=hasta-1; B_,C2=V(*B),V(*C_); M_=tuple(B_+(C2-B_)*F(f)); d=u(d,caps(p,B,M_,r[1]+gr*.8,r[2]+(r[3]-r[2])*f+gr),.03)
        return d
    def zap(s,p,k,e=1.): return zapato(p,s.j['to'][k],s.j['pie'][k],s.j.get('pie_a',((0,1,0),(0,1,0)))[k],e)
    def piel(s,p,n): c,g=lleno(p,s.cara.piel*V(.97,.95,.94),.17); a=fbm(p,16,2); return c*(.87+.24*a)[...,None],g
    def pon_cabeza(s,v,parte,caras=3400,peso=2.,h=.0046,mas=None,centro=True,lo=(-.13,-.185,-.14),hi=(.13,.16,.17)):
        """mas = [(campo(q,fino), pintura(q,n))] en ejes de la cabeza (gorra, gafas…). centro: la malla queda con el cero en la cabeza"""
        T=s.BC; o=V(*s.cab) if centro else V(0,0,0); K=Ropa(); K.pon(lambda q,f:np.minimum(*s.cara.carne(q,f)),s.cara.pinta).pon(s.cara.pelos,s.cara.pinta_pelo)
        for a,b in mas or []: K.pon(a,b)
        L=lambda p:loc(p+o,T); c=V(*s.cab)-o; v.pon(parte,lambda p:K.campo(False)(L(p)),tuple(c+V(*lo)),tuple(c+V(*hi)),h,caras,lambda p,n:K.pinta(L(p),n@T[1].T),lambda p:K.campo()(L(p)),peso,ao=.03)
def gorra(q,fino=True):
    """gorra de paño, en ejes de la cabeza"""
    t=gira(q,'x',.10,(0,.08,0)); d=elip(t,(0,.082,-.002),(.102,.040,.122)); d=u(d,elip(t,(0,.068,.040),(.090,.030,.082)),.02); d=np.maximum(d,.052-t[...,1]); x,y,z=t[...,0],t[...,1],t[...,2]; vi=ext(np.sqrt((x/1.12)**2+((z-.075)*1.0)**2)-.072,y-.058+.30*np.maximum(z-.09,0)+x*x*2.2,.0045,.003); vi=np.maximum(vi,.070-z); d=u(d,vi,.006)
    if fino: a=np.arctan2(x,z); d=surco(d,ang(a,8)*np.sqrt(x*x+z*z)*(y>.085)+9*(y<=.085),.003,.0016)-.003*(fbm(q,26,3,2)-.5); d=u(d,bola(t,(0,.121,-.002),.008),.004)
    return d
def pinta_gorra(col,q,n): c,g=tela(q,n,col,4); r=ruido(q,240,2); a=(np.abs(np.sin(q[...,0]*170))<.16)|(np.abs(np.sin(q[...,2]*170))<.16); c=c*(.8+.35*r)[...,None]; return mezcla(c,g,a*.25,col*.45)
def cuello_camisa(q,fino,r0=.062,alto=.022,abre=.35):
    """cuello de camisa o de polo en ejes: origen en la base del cuello, z delante"""
    x,y,z=q[...,0],q[...,1],q[...,2]; r=np.sqrt(x*x+(z*1.05)**2); d=np.maximum(np.abs(r-r0-abre*np.clip(alto-y,0,.05))-.0042,np.abs(y-.004)-alto-.018*ss(.02,.06,z)*ss(.05,.02,np.abs(x))); return res(d,np.maximum(np.abs(x)-.010-.6*np.clip(alto-y,0,.06),-z),.004)
def casco_obra(q,fino=True):
    d=elip(q,(0,.058,-.004),(.100,.092,.118)); d=np.maximum(d,.052-q[...,1]); x,z=q[...,0],q[...,2]; al=np.maximum(np.sqrt((x/.98)**2+((z-.012)/1.24)**2)-.108-.012*ss(.02,.12,z),np.abs(q[...,1]-.054+.25*np.maximum(z-.10,0))-.0045); d=u(d,al,.006)
    if fino: d=d-.004*ss(.012,.006,np.abs(x))*(q[...,1]>.08)-.003*ss(.008,.004,np.abs(np.abs(x)-.034))*(q[...,1]>.08)
    return d
def obrero(v,parte,cab_parte,J,cab,col=(196,150,122),mira=(0,0,1),chal=C(236,96,22),pan=C(48,58,82),centro=None,peso=.8,cara=None,sombrero=casco_obra,pinta_som=None,caras=6000):
    """obrero de vía: camisa, chaleco reflectante, pantalón de faena y casco"""
    ca=cara or Cara(.6,col,(70,58,50),barba=.45); h=Persona(J,ca,cab,mira,(0,1,.03),1.05,.35); A=Ropa()
    def cam(p,f):
        d=h.tronco(p,.012)
        for k in(0,1): d=u(d,h.manga(p,k,1.55,.016),.03)
        return d-(caida(p,.006,24,3)+sum(arrugas(p,J['ho'][k],J['co'][k],(.2,.95),.005,.07,100,k) for k in(0,1)) if f else 0)
    def cha(p,f):
        d=h.tronco(p,.026); q=loc(p,h.bp); br=np.minimum(*[caps(p,tuple(V(*J['ho'][k])*F(1.02)-V(*J['cue'])*F(.02)),J['co'][k],.082,.075) for k in(0,1)]); d=np.maximum(np.maximum(d,-(br-.0)),np.abs(q[...,0])-.178); d=np.maximum(d,-(d+.03)*0+(np.where(q[...,2]>0,.03-np.abs(q[...,0])-.35*np.minimum(.04-q[...,1],0)*0,-1.))*0-1.) if False else d; co=np.where(q[...,2]>0,.010+.55*np.maximum(q[...,1]-.02,0)-np.abs(q[...,0]),-1.); d=np.maximum(d,co); return d-(caida(p,.006,20,7) if f else 0)
    def pcha(p,n): q=loc(p,h.bp); c,g=tela(p,n,chal,4); y=q[...,1]; r=(np.abs(y+.10)<.026)|((np.abs(np.abs(q[...,0])-.095)<.024)&(y>-.10)); am=(np.abs(y+.10)<.042)|((np.abs(np.abs(q[...,0])-.095)<.038)&(y>-.10)); c,g=mezcla(c,g,am,C(226,232,60)); return mezcla(c,g,r,C(206,210,212),.42)
    def pan_(p,f):
        d=h.cadera(p,.016)
        for k in(0,1): d=u(d,h.pernera(p,k,1.92,.020),.035)
        return d-(caida(p,.007,22,5)+sum(arrugas(p,J['ca'][k],J['ro'][k],(.1,.95),.006,.09,80,k) for k in(0,1)) if f else 0)
    def bot(p,f): return np.minimum.reduce([np.minimum(*zapato(p,J['to'][k],J['pie'][k],e=1.12,cana=.05)) for k in(0,1)])
    def pie_(p,f):
        d=9.
        for k in(0,1): d=np.minimum(d,u(h.mano(p,k),caps(p,tuple(V(*J['co'][k])*F(.5)+V(*J['mu'][k])*F(.5)),J['mu'][k],.034,.027),.014))
        return d
    [A.pon(f,q) for f,q in((cam,lambda p,n:tela(p,n,C(92,112,134),5)),(cha,pcha),(pan_,lambda p,n:tela(p,n,pan,6)),(bot,lambda p,n:cuero(p,n,(76,54,36),3)),(pie_,h.piel))]
    P=np.array([c for k in('ho','co','mu','ca','ro','to') for c in J[k]]+[J['pel'],J['pec'],J['cue']]); v.pon(parte,A.campo(False),tuple(P.min(0)-.17),tuple(P.max(0)+V(.17,.12,.20)),.0105,caras,A.pinta,A.campo(),peso,ao=.07)
    h.pon_cabeza(v,cab_parte,3000,peso*1.9,mas=[(sombrero,pinta_som or (lambda q,n:lleno(q,C(238,236,226),.42)))],centro=cab_parte!=parte); return h
