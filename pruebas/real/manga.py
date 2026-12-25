#!/usr/bin/env python3
"""Pintar a tinta y acuarela: línea sola en cada arista (sale de la curvatura del modelo), aguada con charcos de color, rayajos y papel"""
from calle import *
from choque import estrella
import taller,cv2
RAIZ=taller.RAIZ
TI=C(40,35,38); PAP=C(243,239,226)
TET=np.array([[1,1,1],[1,-1,-1],[-1,1,-1],[-1,-1,1]],F)
def quiebro(f,P,h):
    """cuánto cambia la cara alrededor de cada punto (0 = liso, .3 = arista viva). h, por punto: es lo gorda que sale la línea"""
    h=np.broadcast_to(np.asarray(h,F),(len(P),))[:,None]; s=np.zeros(P.shape,F)
    for a in np.concatenate([np.eye(3),-np.eye(3)]).astype(F):
        q=P+a*h; n=np.zeros(P.shape,F)
        for t in TET: n+=t*evalua(f,q+t*F(.0022))[:,None]
        s+=n/np.maximum(lon(n),1e-9)[:,None]
    return 1-lon(s)/6
def trazo(p,s=0):
    """el pulso de la mano: de línea fina a línea gorda (0..1)"""
    return np.clip(fbm(p,7,s,2)*1.3-.15,0,1)
def linea(p,d,w=.007,s=0):
    """línea de tinta donde d = 0 (d en metros)"""
    k=w*(.45+1.0*trazo(p,s)); return ss(k+.0022,k-.0010,np.abs(d))
def rayado(p,a,b,donde,paso=.020,s=0,w=.30):
    """trama de rayitas a mano: a = a través, b = a lo largo; donde (0..1) manda"""
    t=a+b*.42+.006*(ruido(p,14,s)-.5); i=np.floor(t/paso); q=np.abs(t/paso-i-.5); r=np.modf(np.abs(np.sin(i*12.989+s)*43758.54))[0]; return (q<w*.5*(.55+.8*donde))*(donde>.18+.60*r)
def entinta(pinta,f,h=.0062,umbral=.085,seco=1.,raya=1.,lav=1.,gris=.80):
    """envuelve una función de pintar: le quita color, le da la aguada y le pasa la tinta por las aristas"""
    def g(P,n):
        c,b=pinta(P,n); c=np.clip(c,0,1); L=(c@V(.30,.59,.11))[:,None]; c=L+(c-L)*F(gris)
        a=fbm(P,1.9,31,3); b2=fbm(P*V(1,.55,1),6.5,32,3); ch=np.abs(a-.5)          # aguada: manchas grandes y el borde del charco, más cargado
        c=c*(1+F(lav)*(.20*(a-.5)+.16*(b2-.5)))[:,None]; bo=ss(.020,.004,np.abs(b2-.46))*ss(.40,.55,a); c=c*(1-F(lav)*.10*bo)[:,None]; c=c+(PAP-c)*(F(lav)*.30*ss(.60,.74,fbm(P*V(1,.30,1),4.2,33,3)))[:,None]
        q=quiebro(f,P,h*(.55+.95*trazo(P,34))); ink=ss(umbral*.62,umbral*1.35,q)*(.82+.18*ss(.25,.5,ruido(P,60,35)))
        # rayajos sueltos: líneas finas que se cortan
        r1=fbm(P*V(1,.45,1),5.5,36,2); ra=ss(.0050,.0016,np.abs(r1-.5))*ss(.60,.68,ruido(P,9,37))*seco; mo=ss(.905,.935,ruido(P,55,38))*ss(.52,.62,fbm(P,3,39,2))*seco
        ink=np.maximum(ink,np.maximum(ra*.85,mo*.8)*raya); c=c+(TI-c)*np.clip(ink,0,1)[:,None]; return c,np.full(len(P),F(.2))
    return g
def entinta_todo(v,**k):
    """a todo lo que haya puesto en el vehículo; k = parte → opciones"""
    for o in v.ob: o['pinta']=entinta(o['pinta'],o['fino'],**{**dict(),**k.get(o['parte'],{})})
def aligera(nom):
    """la sombra, en 16 escalones: ocupa la mitad y no se nota"""
    f=f'{RAIZ}/texturas/r_{nom}_n.png'; a=cv2.imread(f,cv2.IMREAD_UNCHANGED); a[...,3]=((cv2.medianBlur(a[...,3],3).astype(int)+8)//16*16).clip(16,255).astype(np.uint8); cv2.imwrite(f,cv2.resize(a,(a.shape[1]//2,)*2,interpolation=cv2.INTER_AREA))
