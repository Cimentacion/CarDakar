#!/usr/bin/env python3
"""Figuras de la isla de la gran ola (diseño propio). piezas.py kit | cosas | grandes → modelos/r_ma_X + texturas/ma_X.png con la luz dentro"""
import sys,os; AQ=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,os.path.join(AQ,'../real'))
from comun import *
PI,PC_,MAR,VID,NEG,LAD,HIE=C(136,132,122),C(176,170,156),C(206,202,190),C(26,30,34),C(30,30,32),C(120,84,70),C(52,54,56)
def piedra(p,c,k=1.,mus=.25):
    c=np.broadcast_to(c,p.shape)*(.50+.55*fbm(p,3*k,3)+.30*fbm(p,22*k,6))[...,None]; t=ss(.50,.72,fbm(p*V(1.6,.35,1.6)*k,2.4,9)); c=c*(1-.55*t)[...,None]; m=ss(.60,.76,fbm(p,4*k,12))*mus; return c*(1-m)[...,None]+C(86,92,62)*m[...,None]
def hil(y,x,al,an): f=np.floor(y/al); return np.minimum(np.abs((y/al)%1-.5)*-1+.5,99)*al, np.abs(((x/an+(f%2)*.5)%1)-.5)*-an+an*.5
def junta(p,d,al,an,h=.006,ejex=True):          # hiladas de sillares grabadas
    y=p[...,1]; x=p[...,0]+p[...,2]; a,b=hil(y,x,al,an); return np.where(np.minimum(a,b)<h*1.1,d+h,d)
# ---------------------------------------------------------------- kit de fachada: 1 = 4 m, el muro en z=0, mira a +z, y=0 en la repisa o en la acera
def marco_v(p,w,y0,y1,nx,ny,f,hondo=.05):          # ventana de guillotina metida en su hueco: jambas, dintel, repisa y dos hojas con cuarterones
    x,y,z=p[...,0],p[...,1],p[...,2]; cy,hy=(y0+y1)/2,(y1-y0)/2
    d=caja(p,(0,cy,-.005),(w+.048,hy+.045,.040),.003); d=np.maximum(d,-caja(p,(0,cy,.065),(w,hy,.075),.001))          # el fondo queda en z=-.010
    d=np.minimum(d,caja(p,(0,y0-.030,.030),(w+.075,.022,.055),.005)); d=np.minimum(d,caja(p,(0,y1+.065,.014),(w+.065,.040,.034),.005)); d=np.minimum(d,caja(p,(0,cy,-.006),(w,.014,.016),.001))
    if f: d=np.where((np.abs(x)<w)&(np.abs(y-cy)<hy)&(z<.02)&(barras(x,y,w,y0,y1,nx,ny)>.0085),d+.006,d)
    return d
def barras(x,y,w,y0,y1,nx,ny): cy,hy=(y0+y1)/2,(y1-y0)/2; u_=np.abs(((x/w+1)*.5*nx)%1-.5); v_=np.abs(((y-y0)/(2*hy)*ny)%1-.5); g=np.minimum((.5-u_)*2*w/nx,(.5-v_)*2*hy/ny); g=np.minimum(g,np.minimum(w-np.abs(x),hy-np.abs(y-cy))*.6); return np.minimum(g,np.abs(y-cy)*.6)
def p_ventana(w,y0,y1,nx,ny,modo,s=1):
    def f(p,n):
        x,y,z=p[...,0],p[...,1],p[...,2]; cy,hy=(y0+y1)/2,(y1-y0)/2; c=piedra(p,PC_,3.); den=(np.abs(x)<w-.002)&(np.abs(y-cy)<hy-.002)&(z<.014); u_=np.floor((x/w+1)*.5*nx); v_=np.floor((y-y0)/(2*hy)*ny); t=np.sin(u_*12.9+v_*78.2+s)*43758.5; t=t-np.floor(t); vi=den&(barras(x,y,w,y0,y1,nx,ny)>.0085); r=np.clip((y-y0)/(2*hy)+x*.8,0,1)
        c=np.where(den[...,None],MAR*(.55+.5*fbm(p,9,5))[...,None],c); g=C(150,162,172)*(.03+.42*r**2*(.3+t))[...,None]; 
        if modo=='rota': g=np.where((t<.42)[...,None],C(5,5,6),g)
        if modo=='luz': g=C(255,184,92)*(.75+.65*t)[...,None]*(.7+.5*(1-r))[...,None]
        return np.where(vi[...,None],g,c),0*x
    return f
def f_ven(p,f=True): return marco_v(p,.125,.0,.46,4,6,f)
def f_tap(p,f=True):          # tapiada con tablas
    d=marco_v(p,.125,.0,.46,2,2,f)
    for i,(y,a) in enumerate(((.05,.06),(.155,-.10),(.26,.05),(.37,.16))): c,s=math.cos(a),math.sin(a); q=np.stack([p[...,0]*c+(p[...,1]-y)*s,-p[...,0]*s+(p[...,1]-y)*c,p[...,2]],-1); d=np.minimum(d,caja(q,(.01*(i%2),0,.042+.006*(i%2)),(.165,.036,.010),.002))
    return d
def p_tap(p,n): c,_=p_ventana(.125,0,.46,2,2,'rota')(p,n); m=(p[...,2]>.030)&(np.abs(p[...,1]-.21)<.24)&(np.abs(p[...,0])<.18)&(n[...,1]<.9); return np.where(m[...,None],C(116,102,86)*(.45+.75*fbm(p*V(1,6,1),9,4))[...,None],c),0*p[...,0]
def f_pue(p,f=True):          # puerta con montante, dos escalones y tejadillo de piedra
    x,y,z=np.abs(p[...,0]),p[...,1],p[...,2]; d=caja(p,(0,.30,-.012),(.180,.34,.050),.004); d=np.maximum(d,-caja(p,(0,.26,.055),(.125,.33,.075),.001)); d=np.minimum(d,caja(p,(0,.015,.10),(.20,.030,.10),.006)); d=np.minimum(d,caja(p,(0,-.02,.17),(.24,.030,.13),.006)); d=np.minimum(d,caja(p,(0,.665,.075),(.225,.022,.105),.006)); d=np.minimum(d,caps(esp(p),(.17,.55,.02),(.17,.64,.13),.020,.024)); d=np.minimum(d,caja(p,(0,.485,-.012),(.125,.012,.014),.001))
    if f: pa=(np.abs(x-.060)<.040)&((np.abs(y-.36)<.075)|(np.abs(y-.145)<.085)); d=np.where(pa&(z<.0),d+.007,d); d=np.minimum(d,lon(p-V(.0,.245,-.018))-.012)
    return d
def p_pue(col,luz):
    def f(p,n):
        x,y,z=np.abs(p[...,0]),p[...,1],p[...,2]; c=piedra(p,PC_,3.); de=(x<.126)&(z<.004)&(y>.03)&(y<.60); c=np.where(de[...,None],col*(.5+.6*fbm(p,7,4))[...,None],c); mo=de&(y>.50)&(np.abs(((x*24)%1)-.5)<.44); c=np.where(mo[...,None],C(255,188,104)*1.1 if luz else VID,c); return np.where((lon(p-V(0,.245,-.018))<.020)[...,None],C(170,140,80),c),0*x
    return f
def f_tie(p,f=True):          # escaparate de cuarterones: dos cajones que salen, puerta en medio, cornisa y tablilla. 6,4 m de ancho
    q=esp(p); x,y,z=q[...,0],p[...,1],p[...,2]; d=caja(p,(0,.40,-.02),(.80,.40,.045),.004); d=np.maximum(d,-caja(p,(0,.30,.06),(.135,.32,.09),.002)); d=np.minimum(d,caja(p,(0,.32,-.05),(.14,.33,.030),0.))
    bx=np.abs(x-.46); fr=.150-.07*ss(.16,.29,bx); d=np.minimum(d,np.maximum(np.maximum(bx-.285,np.abs(y-.36)-.245),np.maximum(z-fr,-z-.02))*.8); d=np.minimum(d,np.maximum(np.maximum(bx-.300,np.abs(y-.095)-.095),np.maximum(z-fr-.012,-z-.02))*.8)
    d=np.minimum(d,caja(p,(0,.80,.05),(.82,.030,.150),.008)); d=np.minimum(d,caja(p,(0,.71,.022),(.78,.062,.020),.003)); d=np.minimum(d,caja(q,(.165,.33,.025),(.022,.33,.030),.004)); d=np.minimum(d,caja(q,(.785,.38,.025),(.025,.38,.034),.004))
    if f: u_=np.abs(((x-.175)/.57*6)%1-.5); v_=np.abs(((y-.125)/.47*5)%1-.5); vi=(bx<.275)&(y>.125)&(y<.595)&(z>.02)&~((u_>.43)|(v_>.42)); d=np.where(vi,d+.016,d)
    return d
def p_tie(col,luz):
    def f(p,n):
        x,y,z=np.abs(p[...,0]),p[...,1],p[...,2]; c=col*(.45+.7*fbm(p,6,4))[...,None]*(1+.5*(y>.77))[...,None]; bx=np.abs(x-.46); u0=(x-.175)/.57*6; v0=(y-.125)/.47*5; vi=(bx<.273)&(y>.128)&(y<.592)&(z>.02)&(np.abs(u0%1-.5)<.425)&(np.abs(v0%1-.5)<.41); t=np.sin(np.floor(u0)*12.9+np.floor(v0)*78.2+np.sign(p[...,0])*3)*43758.5; t=t-np.floor(t); ge=((v0%1)<.52)&(np.sin(p[...,0]*150+np.floor(v0)*4)>-.4)
        g=C(255,180,90)*(.65+.6*t)[...,None] if luz else C(150,164,172)*(.03+.32*t*np.clip(y*1.6,0,1))[...,None]; g=np.where(ge[...,None],g*.30+C(70,64,56)*.35,g); c=np.where(vi[...,None],g,c); de=(x<.136)&(z<-.02)&(y<.62); c=np.where(de[...,None],col*.55,c); c=np.where((de&(y>.30)&(y<.56)&(x<.09))[...,None],C(255,180,90)*.9 if luz else VID,c); le=(np.abs(y-.71)<.040)&(z>.03)&(x<.66)&(np.sin(p[...,0]*95)+.6*np.sin(p[...,0]*41+1)>.1); return np.where(le[...,None],C(200,190,164)*(.5+.6*fbm(p,12,5))[...,None],c),0*x
    return f
def f_mir(p,f=True):          # mirador de madera que vuela sobre ménsulas: tres caras con ventanas y tejadillo de pizarra
    x,y,z=np.abs(p[...,0]),p[...,1],p[...,2]; fr=.20-.75*np.maximum(0,x-.145); b=lambda e,a0,a1:np.maximum(np.maximum(x-.27-e,z-fr-e)*.8,np.maximum(np.maximum(a0-y,y-a1),-z-.02)); d=b(0,.0,.60); d=np.minimum(d,b(.018,-.02,.02)); d=np.minimum(d,b(.012,.155,.185)); te=np.maximum(np.maximum(x-.30+(y-.60)*.9,z-fr-.045+(y-.60)*1.25)*.6,np.maximum(.585-y,y-.76)); d=np.minimum(d,np.maximum(te,-z-.02)); me=np.maximum(np.maximum(x-.25-(y)*.6,z-fr-y*.95)*.6,np.maximum(y+.0,-.20-y)); d=np.minimum(d,np.maximum(me,-z-.02))
    if f: lat=x>.16; u_=np.where(lat,((x-.165)/.09)%1,((x+.15)/.10)%1); v_=((y-.20)/.36*4)%1; vi=(y>.20)&(y<.56)&(z>.02)&(np.abs(u_-.5)<.40)&(np.abs(v_-.5)<.42)&(x<.262); d=np.where(vi,d+.014,d); d=np.where((y>.60)&(np.abs(((y*26)%1)-.5)>.42),d+.006,d)
    return d
def p_mir(luz):
    def f(p,n):
        x,y,z=np.abs(p[...,0]),p[...,1],p[...,2]; c=C(150,146,134)*(.45+.65*fbm(p*V(3,.6,3),5,4))[...,None]; lat=x>.16; u_=np.where(lat,((x-.165)/.09)%1,((x+.15)/.10)%1); v0=(y-.20)/.36*4; v_=v0%1; vi=(y>.203)&(y<.557)&(z>.02)&(np.abs(u_-.5)<.385)&(np.abs(v_-.5)<.405)&(x<.26); t=np.sin(np.floor(p[...,0]*10)*12.9+np.floor(v0)*78.2)*43758.5; t=t-np.floor(t); c=np.where(vi[...,None],C(255,182,92)*(.6+.6*t)[...,None] if luz else C(150,164,172)*(.03+.40*t*np.clip(y*1.6,0,1))[...,None],c); return np.where((y>.605)[...,None],C(92,96,104)*(.45+.7*fbm(p,12,3))[...,None],np.where((y<-.01)[...,None],C(92,80,70)*(.5+.6*fbm(p,7,3))[...,None],c)),0*x
    return f
def f_chi(p,f=True):          # chimenea gorda de ladrillo con cuatro bocas de barro
    x,y,z=p[...,0],p[...,1],p[...,2]; d=caja(p,(0,.30,0),(.30,.36,.115),.004); d=np.minimum(d,caja(p,(0,.62,0),(.33,.022,.145),.003)); d=np.minimum(d,caja(p,(0,.665,0),(.315,.025,.13),.003)); d=np.minimum(d,caja(p,(0,.36,0),(.315,.012,.13),.002))
    for i in range(4): cx=-.225+i*.15; h=.20+.035*((i*7)%3); r=np.hypot(x-cx,z); q=np.maximum((r-it(y,[.68,.70,.70+h*.8,.70+h*.82,.70+h],[.058,.050,.042,.056,.052]))*.8,np.maximum(.66-y,y-.70-h)); q=np.maximum(q,-np.maximum(r-.030,.70+h*.7-y)); d=np.minimum(d,q)
    return junta(p,d,.030,.09,.0035) if f else d
def p_chi(p,n): y=p[...,1]; c=piedra(p,LAD,3.,.1); c=c*(1-.55*ss(.35,.66,y))[...,None]; c=np.where((y>.69)[...,None],C(150,112,88)*(.45+.6*fbm(p,8,5))[...,None]*(1-.6*ss(.80,.94,y))[...,None],c); return c,0*y
def f_far(p,f=True):          # farola de gas, 1 = 4 m: basa, fuste estriado, travesaño y farol de cuatro vidrios
    x,y,z=np.abs(p[...,0]),p[...,1],np.abs(p[...,2]); r=np.hypot(x,z); d=(r-it(y,[0,.03,.04,.12,.14,.16,.30,.32,.34,.74,.76],[.075,.075,.055,.052,.066,.042,.036,.046,.026,.020,.034]))*.7; d=np.maximum(d,np.maximum(-y,y-.77)); d=np.minimum(d,cil(p,(-.13,.72,0),(.13,.72,0),.009)); m=np.maximum(x,z); d=np.minimum(d,np.maximum((m-it(y,[.78,.96,.965,1.02,1.05,1.07,1.10],[.050,.088,.104,.045,.050,.020,.012]))*.8,np.maximum(.77-y,y-1.10))); d=np.minimum(d,lon(p-V(0,1.105,0))-.016)
    if f: vi=(y>.79)&(y<.95)&(np.minimum(x,z)<it(y,[.78,.96],[.036,.070])); d=np.where(vi,d+.010,d); d=np.where((y>.16)&(y<.72),d+.004*(np.cos(np.arctan2(p[...,2],p[...,0])*10)>.3),d)
    return d
def p_far(p,n): x,y,z=np.abs(p[...,0]),p[...,1],np.abs(p[...,2]); vi=(y>.792)&(y<.948)&(np.minimum(x,z)<it(y,[.78,.96],[.034,.068])); return np.where(vi[...,None],C(255,206,130)*1.7,HIE*(.55+.7*fbm(p,9,4))[...,None]),0*y
def f_buh(p,f=True):          # buhardilla, 1 = 4 m: cara en z=0 y cuerpo hacia atrás
    x,y,z=np.abs(p[...,0]),p[...,1],p[...,2]; d=caja(p,(0,.12,-.26),(.20,.24,.26),.004); t=np.maximum((y-.56+x*.95)*.7,np.maximum(np.maximum(.30-y-x*.0,x-.25),np.maximum(z-.05,-z-.56))); d=np.minimum(d,np.maximum(t,-(y-.50+x*.95)*.7-.0*x) if False else t); d=np.minimum(d,marco_v(p-V(0,.02,.02),.095,-.02,.26,3,4,f)); return d
def p_buh(p,n): x,y,z=np.abs(p[...,0]),p[...,1],p[...,2]; c=np.where((n[...,1]>.35)[...,None],C(96,98,106)*(.45+.7*fbm(p,10,3))[...,None],C(160,154,140)*(.45+.6*fbm(p*V(2,.6,2),5,4))[...,None]); v,_=p_ventana(.095,-.02,.26,3,4,'')(p-V(0,.02,.02),n); return np.where(((z>-.05)&(x<.15)&(y<.34)&(y>-.07))[...,None],v,c),0*x
# ---------------------------------------------------------------- cosas
def f_lap(k):          # lápidas, 1 = 2 m
    def f(p,f=True):
        a=(.10,-.07,.16)[k]; q=np.stack([p[...,0]*math.cos(a)+p[...,1]*math.sin(a),p[...,1]*math.cos(a)-p[...,0]*math.sin(a),p[...,2]+p[...,1]*(.05,.12,-.08)[k]],-1); x,y,z=np.abs(q[...,0]),q[...,1],q[...,2]
        if k<2: pe=np.maximum(x-.26,np.where(y>.52,(np.hypot(x,(y-.52)*1.)-.26) if k==0 else np.maximum(x-.26,y-.72+x*.5),-1.)); d=np.maximum(pe*.9,np.maximum(np.abs(z)-.055,-.15-y)); d=np.minimum(d,caja(q,(0,.0,0),(.33,.06,.12),.01))
        else:          # cruz con anillo
            d=caja(q,(0,.62,0),(.085,.72,.065),.012); d=np.minimum(d,caja(q,(0,.98,0),(.31,.085,.06),.012)); r=np.hypot(x,y-.98); d=np.minimum(d,np.maximum(np.abs(r-.21)-.035,np.abs(z)-.045)); d=np.minimum(d,caja(q,(0,-.02,0),(.26,.13,.20),.02))
        return d+(.02*(fbm(p,8,3+k)-.5)+(.006*((np.sin(y*70)>.5)&(x<.18)&(y>.15)&(y<.5)) if k<2 else .010*(np.sin(p[...,0]*60)*np.sin(p[...,1]*60)>.3))) if f else d
    return f
def f_men(p,f=True):          # piedra hincada, 1 = 5 m
    x,y,z=p[...,0]-.10*p[...,1]**2,p[...,1],p[...,2]; w=it(y,[-.2,0,.5,.9,1.05],[.24,.24,.20,.13,.02]); d=np.maximum(np.maximum(np.abs(x)-w,np.abs(z)-w*.55)*.6,np.maximum((np.abs(x)+np.abs(z)-w*1.25)*.6,y-1.02-x*.5)); return d+(.08*(fbm(p,3,4)-.5)+.03*(fbm(p,11,8)-.5) if f else 0)
def f_pen(p,f=True): q=p/V(1,.62,.8); d=(lon(q)-.8)*.6; d=np.maximum(d,(np.abs(p[...,0]*.8+p[...,2]*.6)-.62)); d=np.maximum(d,p[...,1]-.42-.1*np.sin(p[...,0]*4)); return d+(.16*(fbm(p,2.6,5)-.5)+.04*(np.abs(fbm(p,4,8)-.5)<.03) if f else 0)
def f_bar(p,f=True):          # barca de pesca de tingladillo, 1 = 8 m, proa a +z
    x,y,z=np.abs(p[...,0]),p[...,1],p[...,2]; m=np.clip(1-(np.abs(z)/.62)**2.4,0,1)**.6; bo=.20+.10*np.clip(z,0,1)**2*2.2+.03*z*z; w=.205*m; f_=np.clip(y/np.maximum(bo,.05),0,1.); an=w*f_**.45; d=np.maximum((x-an)*.7,np.maximum((-y+.035*(1-m))*.7,y-bo)); d=np.maximum(d,-np.maximum(np.maximum((x-an+.018)*.8,.04-y),np.abs(z)-.55)); d=np.minimum(d,np.maximum(np.maximum(x-.010,np.abs(z)-.60),np.maximum(y-.02,-.025-y)))
    for zz in(-.32,-.05,.24): d=np.minimum(d,np.maximum(caja(p,(0,.145,zz),(.20,.010,.035),.002),(x-an)*.7))
    d=np.minimum(d,cil(p,(0,.05,.10),(.0,.80,.06),.012)); d=np.minimum(d,cil(p,(0,.72,.05),(0,.30,-.40),.008)); 
    if f: d=np.where((y<bo-.02)&(x>an-.02),d+.006*(((y/np.maximum(bo,.05)*7)%1)<.16),d)
    return d
def p_bar(p,n): y=p[...,1]; x=np.abs(p[...,0]); bo=.20+.10*np.clip(p[...,2],0,1)**2*2.2+.03*p[...,2]**2; c=np.where((y<.09)[...,None],C(96,46,40),np.where((y>bo-.05)[...,None],C(206,202,188),C(44,66,74))); c=np.where((n[...,1]>.5)[...,None]|(y>.32)[...,None],C(122,104,84),c); return c*(.42+.75*fbm(p*V(1,3,.6),7,4))[...,None],0*y
def f_nas(p,f=True):          # barriles, cajas y nasas amontonadas, 1 = 2 m
    d=9.
    for (cx,cz,h,r) in((-.38,.05,.46,.17),(-.02,-.16,.46,.17)): y=p[...,1]; q=np.hypot(p[...,0]-cx,p[...,2]-cz); d=np.minimum(d,np.maximum((q-r*(1+.16*np.sin(np.clip(y/h,0,1)*math.pi)))*.8,np.maximum(-y,y-h))) if not np.isscalar(d) else np.maximum((q-r*(1+.16*np.sin(np.clip(y/h,0,1)*math.pi)))*.8,np.maximum(-y,y-h))
    d=np.minimum(d,caja(p,(.40,.17,-.10),(.22,.17,.18),.008)); q=p-V(.36,.34,-.06); na=np.maximum(np.maximum(np.hypot(q[...,0]*1.1,q[...,1])-.18,-q[...,1]),np.abs(q[...,2])-.24); 
    if f: a=np.arctan2(q[...,1],q[...,0]); na=np.where((np.abs(((a*5)%1)-.5)<.34)&(np.abs(((q[...,2]*13)%1)-.5)<.36),na+.022,na)
    d=np.minimum(d,na); d=np.minimum(d,caja(p,(.10,.10,.30),(.20,.10,.13),.008)); 
    if f: y=p[...,1]; d=np.where((p[...,0]<.17)&(p[...,2]<.24)&((np.abs(y-.10)<.02)|(np.abs(y-.36)<.02)),d-.008,d)
    return d
def p_nas(p,n): y=p[...,1]; c=C(116,98,78)*(.40+.8*fbm(p*V(5,1,5),5,4))[...,None]; ar=(p[...,0]<.17)&(p[...,2]<.17)&((np.abs(y-.10)<.024)|(np.abs(y-.36)<.024)); return np.where(ar[...,None],HIE*.8,c),0*y
def f_esc(p,f=True):          # montón de cascotes, vigas y tejas, 1 = 10 m; alto .26
    x,y,z=p[...,0],p[...,1],p[...,2]; r=np.sqrt((x/1.)**2+(z/.72)**2); d=(y-.26*np.clip(1-r**2,-1,1))*.55
    if f: q=p*9; ce=np.floor(q); h=np.sin(ce@V(12.9,78.2,37.7))*43758.5; h=h-np.floor(h); l=q-ce-.5; d=d-.052*h*ss(.62,.40,np.max(np.abs(l),-1))-.05*(fbm(p,5,3)-.4)
    rn=np.random.default_rng(5)
    for i in range(9): a=rn.uniform(0,6.28); c_=rn.uniform(-.5,.5,2); e=V(math.cos(a)*.34,rn.uniform(-.02,.16),math.sin(a)*.34); m=V(c_[0],.16*(1-(c_**2).sum()*1.6),c_[1]); d=np.minimum(d,caps(p,m-e,m+e,.016,.016))
    return np.maximum(d,-.08-y)
def p_esc(p,n): q=np.floor(p*9); h=np.sin(q@V(12.9,78.2,37.7))*43758.5; h=h-np.floor(h); c=np.where((h<.45)[...,None],PI,np.where((h<.7)[...,None],LAD,C(170,164,150)))*(.40+.8*fbm(p,12,4))[...,None]; return c*(.55+.9*np.clip(p[...,1]/.2,0,1))[...,None],0*h
def f_arb(p,f=True):          # árbol pelado y vencido por el viento, 1 = 8 m
    P=[((0,-.05,0),(.03,.25,.01),.050,.038),((.03,.25,.01),(.14,.48,.02),.038,.028),((.14,.48,.02),(.36,.66,.03),.028,.016),((.36,.66,.03),(.70,.76,.02),.016,.004),((.14,.48,.02),(.18,.74,.10),.020,.012),((.18,.74,.10),(.46,.92,.14),.012,.004),((.03,.25,.01),(-.12,.46,-.10),.020,.012),((-.12,.46,-.10),(.10,.72,-.22),.012,.004),((.24,.57,.02),(.52,.60,-.16),.013,.004),((.30,.62,.03),(.56,.86,.02),.012,.004),((.18,.74,.10),(.20,.94,.02),.009,.003),((.48,.70,.03),(.76,.64,.10),.009,.003),((-.02,.36,-.05),(-.20,.62,.04),.010,.003),((.0,.0,0),(-.14,-.04,.08),.036,.010),((.0,.0,0),(.12,-.04,-.10),.036,.010)]; d=9.
    for i,(a,b,r0,r1) in enumerate(P): q=caps(p,a,b,r0,r1); d=q if i==0 else u(d,q,.012)
    return d+(.010*(fbm(p*V(4,1,4),6,3)-.5) if f else 0)
# ---------------------------------------------------------------- grandes
def f_faro(p,f=True):          # 1 = 10 m; 3,7 de alto: basamento almenado en ruina, dos cuerpos redondos, balcón y linterna
    x,y,z=p[...,0],p[...,1],p[...,2]; r=np.hypot(x,z); a=np.arctan2(z,x); s=np.where(y<2.9,0,0); d=np.maximum((r-it(y,[-.4,.62,.63],[1.10,1.00,1.0]))*.8,y-.62-.16*(fbm(p*V(1,.0,1),2.2,9)-.3)); d=np.maximum(d,-np.maximum(r-.86,.50-y)); d=np.minimum(d,np.maximum((r-it(y,[.4,1.30,1.34],[.80,.68,.68]))*.8,y-1.34)); d=np.minimum(d,np.maximum((r-it(y,[1.30,1.36,1.40,1.44],[.70,.80,.80,.70]))*.8,np.maximum(1.28-y,y-1.44)))
    d=np.minimum(d,np.maximum((r-it(y,[1.3,2.72,2.80,2.86,2.92,2.96],[.50,.36,.38,.52,.56,.56]))*.8,np.maximum(1.2-y,y-2.96))); d=np.minimum(d,np.maximum(np.abs(r-.54)-.010,np.maximum(np.abs(y-3.10)-.012,-9))); po=np.maximum(np.abs(((a/math.tau*16)%1)-.5)*.2-.012,np.maximum(np.abs(r-.54)-.012,np.abs(y-3.03)-.08)); d=np.minimum(d,po*.8)
    d=np.minimum(d,np.maximum((r-it(y,[2.9,3.06,3.08,3.40,3.42,3.44,3.56,3.64,3.66,3.70],[.30,.30,.27,.27,.34,.33,.20,.06,.05,.02]))*.8,np.maximum(2.9-y,y-3.74))); d=np.minimum(d,lon(p-V(0,3.74,0))-.045)
    bl=np.maximum(np.maximum(np.abs(x)-.13,np.abs(y-2.28)-.16),np.maximum(-z,z-.56)); d=np.minimum(d,bl)
    if f:
        k=np.abs(((a/math.tau*7)%1)-.5)*math.tau/7*r; ve=np.zeros(y.shape,bool)
        for yy in(1.66,2.05,2.46): ve|=(k<.055)&(np.abs(y-yy)<.10)&(r<.56)
        for yy in(.98,): ve|=(k<.09)&(np.abs(y-yy)<.12)&(r>.6)
        d=np.where(ve,d+.05,d); al,b=hil(y,a*.8,.085,.21); d=np.where((np.minimum(al,b)<.007)&(y<2.8),d+.010,d); vi=(y>3.09)&(y<3.39)&(np.abs(((a/math.tau*8)%1)-.5)<.42); d=np.where(vi,d+.02,d); d=d+.05*(fbm(p,4,3)-.5)*(y<1.3)+.035*ss(.60,.72,fbm(p,3,7))*(y<2.7)
    return d
def p_faro(p,n):
    x,y,z=p[...,0],p[...,1],p[...,2]; a=np.arctan2(z,x); r=np.hypot(x,z); c=np.where((y>1.44)[...,None],C(176,172,160),PI); c=piedra(p,c,.8,.3); ch=ss(.42,.66,fbm(p*V(4,.3,4),2,8)); c=c*(1-.55*ch)[...,None]; c=np.where(((y>1.86)&(y<2.18)&(r<.60)&(y>1.44))[...,None],c*C(170,88,76)/C(150,150,150),c); k=np.abs(((a/math.tau*7)%1)-.5)*math.tau/7*r
    for yy,w,h in((1.66,.05,.095),(2.05,.05,.095),(2.46,.05,.095),(.98,.085,.115)): c=np.where(((k<w)&(np.abs(y-yy)<h)&(r<.9))[...,None],C(10,11,13),c)
    vi=(y>3.10)&(y<3.38)&(np.abs(((a/math.tau*8)%1)-.5)<.41)&(r<.30); c=np.where(vi[...,None],C(255,232,176)*1.6,c); return np.where(((y>2.98)&~vi)[...,None],HIE*(.6+.7*fbm(p,5,3))[...,None],c),0*y
def f_cruz(p,f=True):          # la cruz del mercado: templete ochavado de arcos ciegos y columna con su bestia. 1 = 4 m, 2,3 de alto
    x,y,z=p[...,0],p[...,1],p[...,2]; a=np.arctan2(z,x); r=np.hypot(x,z); g=ang(a,8); o=r*np.cos(g); t=r*np.sin(g); d=np.maximum((o-it(y,[0,.04,.05,.10,.11,.74,.76,.82,.84,.98,1.0],[.80,.80,.74,.74,.64,.64,.72,.72,.66,.66,.70]))*.8,np.maximum(-.3-y,y-1.0)); d=np.maximum(d,-np.maximum(o-.58,.90-y)); ar=np.where(y>.46,np.hypot(t,y-.46),np.abs(t))-.185; d=np.maximum(d,-np.maximum(np.maximum(ar,.12-y),.555-o)); d=np.minimum(d,np.maximum(np.hypot(o-.66,np.abs(t)-.262)-.036,np.maximum(.05-y,y-.80))); d=np.minimum(d,np.maximum(np.hypot(o-.66,np.abs(t)-.262)-.052,np.maximum(.44-y,y-.50)))
    d=np.minimum(d,np.maximum((r-it(y,[.8,1.0,1.05,1.92,1.96,2.04,2.08,2.12],[.16,.13,.085,.066,.075,.12,.12,.09]))*.8,np.maximum(.8-y,y-2.12))); b=u(elip(p,(0,2.24,0),(.055,.10,.085)),elip(p,(0,2.38,.05),(.045,.055,.065)),.04); b=u(b,caps(esp(p),(.02,2.28,.05),(.055,2.16,.13),.022,.014),.02); d=np.minimum(d,b)
    if f: d=d+.018*(fbm(p,8,3)-.5)+.03*ss(.64,.74,fbm(p,5,9)); d=np.where((np.abs(ar)<.020)&(y>.12)&(o>.6),d-.014,d); d=np.where((y>1.06)&(y<1.9),d+.006*(np.cos(a*8)>.2),d)
    return d
def f_cas(p,f=True):          # torre de homenaje arruinada, 1 = 10 m: 2,6 de alto, esquinas voladas y un lienzo abierto
    q=np.abs(p); x,z=q[...,0],q[...,2]; y=p[...,1]; ro=.30*(fbm(p*V(1,.25,1),1.6,7)-.35)+.35*np.clip(p[...,0]+p[...,2]*.4,0,2); d=np.maximum(np.maximum(x-.74,z-.62)*.9,y-2.35+ro); d=np.maximum(d,-np.maximum(np.maximum(x-.56,z-.44),.5-y)); e=np.hypot(x-.74,z-.62); d=np.minimum(d,np.maximum((e-it(y,[1.5,1.72,1.78],[.04,.20,.20]))*.8,np.maximum(1.45-y,y-2.55+ro*1.3))); d=np.maximum(d,-np.maximum(np.maximum(np.abs(p[...,0]+p[...,1]*.12-.32)-.17+.05*np.sin(y*9),y-1.0-0),-(p[...,2]))) 
    if f: ve=((np.abs(((p[...,0]+.02)%.5)-.25)<.055)|(np.abs((p[...,2]%.42)-.21)<.05))&(np.abs(((y+.05)%.55)-.3)<.10)&(y>.3); d=np.where(ve,d+.09,d); al,b=hil(y,p[...,0]+p[...,2],.07,.16); d=np.where(np.minimum(al,b)<.006,d+.012,d); d=d+.05*(fbm(p,6,3)-.5)
    return d
G=dict(
 kit=(2048,[('ventana_a',f_ven,(-.22,-.08,-.06),(.22,.58,.11),.0085,150,p_ventana(.125,0,.46,4,6,''),.9),('ventana_b',f_tap,(-.22,-.08,-.06),(.22,.58,.11),.0085,150,p_tap,.9),('ventana_c',f_ven,(-.22,-.08,-.06),(.22,.58,.11),.0085,150,p_ventana(.125,0,.46,4,6,'luz',5),.9),('ventana_d',f_ven,(-.22,-.08,-.06),(.22,.58,.11),.0085,150,p_ventana(.125,0,.46,4,6,'rota',9),.9),
  ('puerta_a',f_pue,(-.26,-.07,-.07),(.26,.71,.32),.0095,230,p_pue(C(50,64,58),False),.9),('puerta_b',f_pue,(-.26,-.07,-.07),(.26,.71,.32),.0095,230,p_pue(C(92,42,36),True),.9),('tienda_a',f_tie,(-.85,-.01,-.08),(.85,.86,.22),.0125,420,p_tie(C(70,80,76),False),1.4),('tienda_b',f_tie,(-.85,-.01,-.08),(.85,.86,.22),.0125,420,p_tie(C(104,62,52),True),1.4),
  ('mirador_a',f_mir,(-.34,-.22,-.03),(.34,.78,.28),.0105,320,p_mir(False),1.1),('mirador_b',f_mir,(-.34,-.22,-.03),(.34,.78,.28),.0105,320,p_mir(True),1.1),('chimenea',f_chi,(-.35,-.08,-.16),(.35,1.0,.16),.0105,300,p_chi,.9),('farola',f_far,(-.15,-.01,-.12),(.15,1.13,.12),.0085,300,p_far,.7),('buharda',f_buh,(-.27,-.13,-.58),(.27,.60,.11),.0105,200,p_buh,.8)]),
 cosas=(2048,[('lapida_a',f_lap(0),(-.42,-.1,-.2),(.42,.82,.2),.0125,120,lambda p,n:(piedra(p,PI,2.,.4),0*p[...,0]),.5),('lapida_b',f_lap(1),(-.42,-.1,-.2),(.42,.80,.2),.0125,110,lambda p,n:(piedra(p,PI*.85,2.,.4),0*p[...,0]),.5),('cruz_c',f_lap(2),(-.45,-.15,-.28),(.45,1.40,.28),.0145,260,lambda p,n:(piedra(p,PI,2.,.4),0*p[...,0]),.7),('menhir',f_men,(-.32,-.2,-.26),(.36,1.1,.26),.017,150,lambda p,n:(piedra(p,PI*1.05,1.2,.4),0*p[...,0]),.8),('penasco',f_pen,(-.95,-.55,-.75),(.95,.55,.75),.030,110,lambda p,n:(piedra(p,PI*.9,1.2,.6),0*p[...,0]),.8),('barca',f_bar,(-.24,-.04,-.65),(.24,.84,.68),.0125,560,p_bar,1.2),('nasas',f_nas,(-.62,-.01,-.42),(.66,.56,.46),.0145,320,p_nas,.8),
  ('escombro',f_esc,(-1.1,-.09,-.85),(1.1,.40,.85),.022,620,p_esc,1.6),('arbol',f_arb,(-.28,-.08,-.28),(.82,1.0,.20),.0115,420,lambda p,n:(C(70,64,60)*(.5+.7*fbm(p*V(3,1,3),6,4))[...,None],0*p[...,0]),.7)]),
 grandes=(2048,[('faro',f_faro,(-1.16,-.35,-1.16),(1.16,3.82,1.16),.026,2600,p_faro,1.6),('faro_l',f_faro,(-1.16,-.35,-1.16),(1.16,3.82,1.16),.045,520,p_faro,.6),('cruz',f_cruz,(-.86,-.1,-.86),(.86,2.48,.86),.0165,1900,lambda p,n:(piedra(p,PI*1.05,1.6,.25),0*p[...,0]),1.2),('castillo',f_cas,(-1.02,-.2,-.90),(1.02,2.75,.90),.024,1700,lambda p,n:(piedra(p,PI,1.,.35)*np.where(((np.abs(p[...,0])<.60)&(np.abs(p[...,2])<.50))[...,None],.6,1.),0*p[...,0]),1.3),('castillo_l',f_cas,(-1.02,-.2,-.90),(1.02,2.75,.90),.042,420,lambda p,n:(piedra(p,PI,1.,.35),0*p[...,0]),.5)]),
)
if __name__=='__main__':
    for q in sys.argv[1:] or list(G):
        tam,l=G[q]; v=Vehiculo('ma_'+q,1.,tam)
        for nom,f,lo,hi,h,ca,pi,pe in l: v.pon(nom,(lambda f:lambda p:f(p,False))(f),lo,hi,h,ca,pi,f,pe,ao=.10*max(1.,(hi[1]-lo[1])*.6))
        v.guarda(600); R=RAIZ+'/texturas/'; a=f'{R}r_ma_{q}_'; c=cv2.imread(a+'c.png',-1).astype(F)/255; n=cv2.imread(a+'n.png',-1).astype(F)/255; N=n[...,:3][...,::-1]*2-1; ao=.18+.82*n[...,3]; L=lambda *k:np.array(k,F)/np.linalg.norm(k)
        l_=np.clip(N@L(-.45,.65,.60),0,1)[...,None]*C(236,240,246)[::-1]*.88+np.clip(N@L(.7,.0,-.7),0,1)[...,None]*C(150,170,190)[::-1]*.16+np.clip(N[...,1]*.5+.5,0,1)[...,None]*C(186,200,216)[::-1]*.36+.13; em=c[...,:3].max(-1,keepdims=True)>.93
        cv2.imwrite(R+f'ma_{q}.png',np.clip(np.where(em,c[...,:3]*1.05,c[...,:3]*l_*ao[...,None]*1.25)*255,0,255).astype(np.uint8)); os.remove(a+'c.png'); os.remove(a+'n.png')
