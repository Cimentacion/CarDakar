#!/usr/bin/env python3
"""Tres brujas en escoba vistas desde cinco lados (0 de frente, 45, 90, 135, 180 de espaldas). 1024 × 640, celdas de 204."""
from monigote import *
def bruja(ves,pelo,piel,som,csom,gato,mochila=None,pant=None):
    CB=V(0,.86,.20); L=[]
    L.append((lambda p:np.minimum(caps(p,(0,.03,1.12),(0,-.03,-.62),.020),caps(p,(0,.035,1.12),(0,.045,1.17),.022)),C(150,104,64)))
    def ram(p): r=np.hypot(p[...,0],p[...,1]+.035); t=np.clip((-p[...,2]-.55)/.75,0,1); a=np.arctan2(p[...,0],p[...,1]+.035); return np.maximum(r-(.045+.17*np.sin(t*2.4)*(1-.25*t))-.012*np.sin(a*11),np.maximum(p[...,2]+.55,-1.30-.05*np.sin(a*7)-p[...,2]))*.6
    L.append((ram,C(222,182,104))); L.append((lambda p:toro(p,(0,-.035,-.62),(0,0,1),.070,.020),C(176,60,54)))
    tor=lambda p:u(caps(p,(0,.16,-.06),(0,.56,.10),.125,.115),caps(p,(.125,.60,.12),(-.125,.60,.12),.055),.05); L.append((lambda p:u(tor(p),np.minimum(caps(p,(.17,.59,.12),(.22,.34,.30),.050,.050),caps(p,(-.17,.59,.12),(-.22,.34,.30),.050,.050)),.03),ves))
    L.append((lambda p:np.minimum.reduce([caps(p,(s*.22,.34,.30),(s*.035,.08,.52),.036,.030) for s in(1,-1)]+[elip(p,(0,.045,.53),(.055,.050,.07)),caps(p,(0,.62,.13),(0,.76,.18),.045)]),piel))
    if pant is None:
        def fal(p): t=np.clip((.12-p[...,2])/.95,0,1); on=.05*np.sin(t*7); yc=.10-.10*t+on; return np.maximum(np.sqrt((p[...,0]/(.17+.16*t))**2+((p[...,1]-yc)/(.13+.10*t))**2)-1,np.maximum(p[...,2]-.16,-.82-.05*np.sin(p[...,0]*30)-p[...,2])*3)*.11
        L.append((fal,ves))
    L.append((lambda p:np.minimum.reduce([caps(p,(s*.10,.09,.05),(s*.15,-.14,.12),.065,.050) for s in(1,-1)]+[caps(p,(s*.15,-.14,.12),(s*.12,-.30,-.22),.048,.036) for s in(1,-1)]),pant if pant is not None else C(238,232,214)))
    L.append((lambda p:np.minimum.reduce([u(caps(p,(s*.12,-.30,-.22),(s*.12,-.37,-.17),.044,.040),caps(p,(s*.12,-.37,-.17),(s*.12,-.42,-.30),.036,.030),.02) for s in(1,-1)]),C(120,62,44)))
    L.append((lambda p:np.minimum(u(elip(p,tuple(CB),(.090,.112,.100)),elip(p,tuple(CB+V(0,-.012,.10)),(.013,.016,.018)),.012),elip(esp(p),(.092,.855,.195),(.012,.024,.018))),lambda p,n:cara_t(p,n,CB,piel,pelo)))
    def pel(p): d=np.maximum(elip(p,tuple(CB+V(0,.016,-.014)),(.102,.114,.108)),-elip(p,tuple(CB+V(0,-.045,.080)),(.086,.100,.085))); m=cadena(p,[(0,.90,.12,.085),(0,.86,-.06,.090),(.03,.80,-.28,.070),(-.02,.78,-.50,.012)],.04); return u(d,m+.010*np.sin(p[...,0]*70+p[...,1]*40),.03)*.8
    L.append((pel,pelo))
    def so(p):
        q=p-CB; x,y,z=q[...,0],q[...,1],q[...,2]; r=np.hypot(x,z)
        if som=='bruja': t=np.clip((y-.05)/.42,0,1); return np.minimum(np.maximum(r-.225,np.abs(y-.062+.02*np.sin(np.arctan2(x,z)*2))-.009),np.maximum(np.hypot(x,z+.26*t**2)-(.106*(1-t)+.010),np.maximum(.05-y,y-.47))*.75)
        if som=='boina': return elip(gira(q,'z',.28,(0,.08,0)),(.015,.092,-.015),(.140,.048,.138))*.9
        return np.minimum(np.maximum(elip(q,(0,.045,-.005),(.110,.085,.118)),.03-y),np.minimum.reduce([toro(esp(q),(.040,.052,.100),(.2,.2,1),.034,.011)]))
    L.append((so,csom)); 
    if som=='bruja': L.append((lambda p:np.maximum(np.abs(np.hypot(p[...,0]-CB[0],p[...,2]-CB[2])-.104)-.010,np.abs(p[...,1]-CB[1]-.085)-.020),C(222,176,84)))
    if gato is not None: L.append((lambda p:np.minimum.reduce([u(elip(p,(0,.10,-.42),(.075,.095,.11)),bola(p,(0,.235,-.33),.062),.02),caps(esp(p),(.035,.27,-.33),(.042,.325,-.335),.020,.004),caps(p,(0,.10,-.52),(.05,.30,-.62),.016)]),gato))
    if mochila is not None: L.append((lambda p:u(caja(p,(0,.46,-.16),(.115,.15,.075),.04),caps(p,(-.10,.62,-.15),(.10,.62,-.15),.05),.02),mochila))
    return L
B_=[bruja(C(66,56,92),C(214,112,62),PIEL[0],'bruja',C(54,46,72),C(46,40,46)),bruja(C(196,84,74),C(60,44,40),PIEL[2],'gafas',C(232,196,110),None,C(110,132,92),C(76,92,120)),bruja(C(104,142,132),C(232,200,130),PIEL[4],'boina',C(150,62,66),C(216,146,84))]
O=np.zeros((640,1024,4),np.float32)
for j,L in enumerate(B_):
    for i in range(5): O[j*204:j*204+204,i*204:i*204+204]=dibuja(L,-i*math.pi/4,-.16,204,204,81.,(0,.38,-.05),sem=j*9+i,lin=1.)
q=(O*255+.5).clip(0,255).astype(np.uint8); cv2.imwrite('/tmp/tinta/x_brujas.png',q[...,[2,1,0,3]]); a=np.clip((O[...,3:]-.06)/.94,0,1); cv2.imwrite('/tmp/z.jpg',((O[...,:3]*a+np.array([.45,.70,.80])*(1-a))*255).astype(np.uint8)[...,::-1],[1,92])
