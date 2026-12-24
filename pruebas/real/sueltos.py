#!/usr/bin/env python3
"""Lo que sueltan los del mercadillo: sandía, saco de harina y botella de refresco (en metros del juego)"""
from comun import *
def sandia(p,f=True): d=elip(p,(0,0,0),(.42,.42,.52)); return d
def p_sandia(p,n):
    a=fbm(p,4,3); w=np.arctan2(p[...,0],p[...,1]); f_=ang(w+.30*(fbm(p,4.5,6)-.5),10); c,g=lleno(p,C(34,92,34),.44); c,g=mezcla(c,g,ss(.17,.11,np.abs(f_)),C(146,186,88),.44); c=c*(.78+.42*a)[...,None]; return mezcla(c,g,(np.hypot(p[...,0],p[...,1])<.035),C(120,100,60),.1)
def saco(p,f=True):
    q=p*V(1,1,1); y=q[...,1]; d=caja(q,(0,.40,0),(.33,.40,.22),.16); d=u(d,elip(q,(0,.30,0),(.37,.28,.27)),.10); d=u(d,caja(q,(0,.86,0),(.20,.07,.05),.03),.06); d=np.minimum(d,toro(q*V(1,1,1.6),(0,.80,0),(0,1,0),.17,.022))
    return d-(.020*(fbm(q*V(1,.6,1),7,3)-.5) if f else 0)
def p_saco(p,n):
    c,g=tela(p,n,C(226,206,168),3); r=(np.abs(np.sin(p[...,0]*150))<.25)|(np.abs(np.sin(p[...,1]*150))<.25); c=c*(1-.16*r)[...,None]; k=(np.abs(n[...,2])>.4); s=np.sign(p[...,2]); c,g=mezcla(c,g,k*rotulo(p[...,0]*s,p[...,1],'HARINA',.105,0,.50),C(30,70,120)); c,g=mezcla(c,g,k*rotulo(p[...,0]*s,p[...,1],'LA TRINI',.060,0,.37),C(160,40,30)); c,g=mezcla(c,g,k*ss(.006,.002,np.abs(np.hypot(p[...,0],p[...,1]-.45)-.215)),C(30,70,120)); c,g=mezcla(c,g,(np.abs(p[...,1]-.80)<.030),C(170,120,70),.1); return mezcla(c,g,ss(.7,.95,p[...,1]+.3*fbm(p,5,2)-.1),C(250,248,242))
def botella(p,f=True):
    """tumbada: el tapón mira a +z"""
    r=np.sqrt(p[...,0]**2+p[...,1]**2); z=p[...,2]; pr=it(z,[-.52,-.50,-.12,.02,.18,.36,.40],[.10,.145,.145,.14,.075,.052,.052]); d=np.maximum((r-pr)*.85,np.abs(z+.06)-.46); d=u(d,cil(p,(0,0,.37),(0,0,.45),.066,.01),.004); return bulto(d,z-.35,.02,.008) if f else d
def p_botella(p,n):
    r=np.sqrt(p[...,0]**2+p[...,1]**2); z=p[...,2]; c,g=lleno(p,C(196,60,24),.48); et=np.abs(z+.26)<.13; a=np.arctan2(p[...,0],p[...,1])*.145; c,g=mezcla(c,g,et,C(246,240,226),.35); c,g=mezcla(c,g,et*(np.abs(np.abs(z+.26)-.115)<.008),C(200,30,30),.35); t=rotulo(z*1.,np.abs(a)*0+np.where(a>0,a-.22,a+.22)*1.,'LA GOTA',.075,-.26,0)*0; c,g=mezcla(c,g,et*np.maximum(rotulo(z,a-.12,'GOTA',.085,-.26,0),rotulo(z,a+.24,'GOTA',.085,-.26,0)),C(200,30,30),.35); s=np.abs(ang(np.arctan2(p[...,0],p[...,1]),18)*r)<.004; c,g=mezcla(c,g,(z>.372),C(206,206,210),.9); return mezcla(c,g,(z>.372)&s,C(120,120,124),.7)
if __name__=='__main__':
    v=Vehiculo('sueltos',1.,640); L=lambda f:(lambda p:f(p,False)); v.pon('sandia',sandia,(-.46,-.46,-.56),(.46,.46,.56),.035,320,p_sandia,None,.8,ao=.02); v.pon('saco',L(saco),(-.46,-.02,-.36),(.46,1.0,.36),.022,700,p_saco,saco,1.,ao=.08); v.pon('botella',L(botella),(-.18,-.18,-.56),(.18,.18,.50),.014,420,p_botella,botella,1.3,ao=.03); v.guarda(lejos=200)
