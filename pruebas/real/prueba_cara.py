from gente import *
v=Vehiculo('prueba',5.,1280)
def mete(c,x,k):
    o=V(x,.25,0); f=lambda p:np.minimum(np.minimum(*c.carne(p-o,False)),c.pelos(p-o,False)); g=lambda p:np.minimum(np.minimum(*c.carne(p-o)),c.pelos(p-o))
    def pinta(p,n): a=c.pinta(p-o,n); b=c.pinta_pelo(p-o,n); m=c.pelos(p-o)<np.minimum(*c.carne(p-o)); return np.where(m[...,None],b[0],a[0]),np.where(m,b[1],a[1])
    v.pon(k,f,(x-.12,.03,-.15),(x+.12,.40,.15),.0045,4200,pinta,g,1.,ao=.03)
mete(Cara(1.,(186,132,104),(206,204,198),calvo=.62,barba=.25,sonrisa=.6),-.36,'a')
mete(Cara(.12,(208,160,130),(70,46,30),sonrisa=.5,ojos=1.12,corte=.8),-.12,'b')
mete(Cara(.5,(192,142,114),(48,36,28),barba=.35,delgado=1),.12,'c')
mete(Cara(.45,(198,146,116),(22,16,14),sonrisa=.3,mujer=1,labios=(170,26,34),ojos=1.1),.36,'d')
v.guarda()
