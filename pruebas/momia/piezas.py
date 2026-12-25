#!/usr/bin/env python3
"""Figuras del mapa de la momia (diseño propio). piezas.py mercado | ruinas | tumba → modelos/r_mo_X + texturas/mo_X.png con la luz dentro"""
import sys,os; AQ=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,os.path.join(AQ,'../real'))
from comun import *
PIE,RO,OR,AZ,TE,HU,MA,NE=C(214,176,124),C(172,58,40),C(226,170,60),C(34,70,130),C(40,124,116),C(234,212,168),C(120,78,44),C(44,34,30)
def roca(p,n,c,g=None,k=1.):
    c=c*(.68+.42*fbm(p,4*k,3)+.24*fbm(p,26*k,6))[...,None]; c,_=mezcla(c,0*p[...,0],ss(.55,.75,fbm(p*V(3,.5,3)*k,3,9))*.35,C(128,92,60)); c,_=mezcla(c,_,ss(.4,.95,n[...,1])*.40,C(240,204,150)); return c,0*p[...,0]
def plano_(c): return lambda p,n:roca(p,n,np.broadcast_to(c,p.shape).copy())
def pinta(l,base=PIE,s=21,gasto=(.30,.46)):
    """l(p) → lista de (dónde, color); lo demás, piedra"""
    def f(p,n):
        c=np.broadcast_to(base,p.shape).copy(); k=ss(*gasto,fbm(p,8,s))*.9
        for m,q in l(p): w=(m*k)[...,None]; c=c*(1-w)+q*w
        return roca(p,n,c)
    return f
# ======================================================================= RUINAS (1 = 10 m)
def columna(p,f=True):
    y=p[...,1]; c=np.hypot(p[...,0],p[...,2]); b=np.arctan2(p[...,2],p[...,0]); fu=it(y,[0,.04,.05,.10,.90,.98,1.02,1.16,1.22,1.23],[.19,.19,.13,.145,.125,.118,.125,.185,.19,.17]); 
    if f: fu=fu-np.where((y>.12)&(y<.94),.010*np.abs(np.sin(b*8)),0)-.012*np.maximum(0,np.cos(b*12))*((y>1.0)&(y<1.2))
    d=np.maximum((c-fu)*.8,np.maximum(-.4-y,y-1.23)); d=np.minimum(d,caja(p,(0,1.27,0),(.15,.045,.15),.01)); 
    if f: d=d+.012*(fbm(p,8,4)-.5)+.03*ss(.66,.74,fbm(p,3.6,8)); d=d+.010*(np.abs(((y+.05)%.27)-.0)<.008)
    return d
def l_col(p):
    y=p[...,1]; b=np.arctan2(p[...,2],p[...,0]); r=np.hypot(p[...,0],p[...,2]); return [((y>.10)&(y<.20),TE),((y>.20)&(y<.23),OR),((y>.55)&(y<.62),RO),((y>.62)&(y<.65),OR),((y>.90)&(y<1.0)&(np.sin(y*190)>0),AZ),((y>1.02)&(y<1.21),TE),((y>1.02)&(y<1.21)&(np.cos(b*12)<-.2),RO),((y>1.18)&(y<1.225),OR),((y>.26)&(y<.54)&(np.abs(((b/math.tau*6)%1)-.5)+np.abs((((y-.26)/.14)%1)-.5)<.22),AZ)]
def rota(p,f=True): return np.maximum(columna(p,f),(p[...,1]-.52-p[...,0]*.9-.35*(fbm(p,4,33)-.5))*.7)
def obelisco(p,f=True):
    y=p[...,1]; w=it(y,[0,1.5,1.74,1.75],[.14,.095,.004,.001]); q=np.maximum(np.abs(p[...,0]),np.abs(p[...,2])); d=np.maximum((q-w)*.8,np.maximum(-.2-y,y-1.74)); d=np.minimum(d,caja(p,(0,.04,0),(.19,.04,.19),.01))
    if f: o=np.minimum(np.abs(p[...,0]),np.abs(p[...,2])); g=((np.sin(y*75)*np.sin(o*140+np.floor(y/.084)*2.1))>.30)&(o<.065)&(y>.14)&(y<1.42); d=d+.010*g+.008*(fbm(p,9,5)-.5)+.02*ss(.68,.76,fbm(p,4,9))
    return d
def nemes(q,s=1.):          # cabeza de rey: cara, pañuelo de rayas y barba. Centro de la cara en el origen, mira a +z
    x=np.abs(q[...,0]); y,z=q[...,1],q[...,2]; r=np.stack([x,y,z],-1); d=u(elip(r,(0,.0,.0),(.128,.170,.135)),elip(r,(0,-.09,.05),(.085,.075,.085)),.04); d=u(d,caps(r,(0,-.16,-.03),(0,-.32,-.05),.095,.11),.04); d=u(d,caps(r,(0,.035,.125),(0,-.03,.158),.014,.026),.02); d=u(d,elip(r,(0,-.085,.128),(.045,.012,.022)),.008); d=u(d,elip(r,(0,-.108,.120),(.036,.013,.024)),.008); d=res(d,elip(r,(.052,.030,.142),(.034,.016,.020)),.008); d=u(d,elip(r,(.052,.028,.118),(.028,.015,.022)),.003); d=u(d,caps(r,(.02,.062,.140),(.085,.058,.112),.009,.007),.006); d=np.minimum(d,elip(r,(.135,-.0,.02),(.016,.045,.030)))
    pa=np.maximum(elip(r,(0,.02,-.03),(.180,.215,.185)),np.minimum(z-.045,.075-y)); al=np.maximum(caja2(x-.165-(.10+(-y-.02)*.18)*ss(.10,-.25,y),z+.03,.055,.055,.02),np.maximum(y-.08,-.36-y)); la=caps(r,(.175,-.20,.03),(.12,-.44,.07),.060,.050); la=np.maximum(la,np.abs(z-.05)-.05); pa=np.minimum(pa,np.minimum(al,la)); d=np.minimum(d,pa); d=np.minimum(d,cil(r,(0,-.17,.10),(0,-.33,.135),.034)); d=np.minimum(d,caps(r,(0,.10,.150),(0,.19,.170),.018,.022)); return d,pa
def faraon(p,f=True):
    q=esp(p); x,y,z=q[...,0],p[...,1],p[...,2]; d=caja(q,(0,.07,.12),(.50,.07,.64),.02); d=np.minimum(d,caja(q,(0,.44,-.26),(.44,.30,.24),.02)); d=np.minimum(d,caja(q,(0,1.0,-.50),(.30,.60,.10),.03)); pi=u(caps(q,(.17,.72,0),(.17,.72,.42),.13,.12),caps(q,(.17,.70,.44),(.17,.24,.46),.115,.090),.05); pi=np.minimum(pi,caja(q,(.17,.20,.56),(.085,.06,.17),.035)); d=u(d,pi,.02); d=np.minimum(d,caja(q,(0,.66,.18),(.28,.13,.30),.05))
    to=u(elip(q,(0,1.00,-.18),(.22,.32,.17)),elip(q,(0,1.24,-.17),(.35,.16,.165)),.08); d=u(d,to,.04); br=u(caps(q,(.36,1.26,-.17),(.38,.90,-.10),.10,.08),caps(q,(.38,.90,-.10),(.185,.86,.36),.08,.06),.03); d=u(d,br,.03); d=u(d,caja(q,(.18,.865,.42),(.055,.022,.10),.02),.01)
    c,_=nemes((p-V(0,1.62,-.12))/1.15); d=np.minimum(d,c*1.15); co=np.maximum((np.hypot(x,z+.14)-it(y,[1.74,1.92,2.10,2.20,2.26],[.17,.165,.115,.105,.05]))*.8,np.maximum(1.74-y,y-2.26)); d=np.minimum(d,co)
    if f: d=np.where((y>.55)&(y<.85)&(z>-.05)&(x<.28),d+.010*(np.sin(p[...,0]*120)*.5+.5),d); k=np.hypot(x,y-1.30); d=np.where((k<.30)&(k>.14)&(z>-.10)&(y<1.32),d-.012*(np.sin(k*150)>0),d); d=np.where((y>1.20)&(y<1.85)&((x>.15)|(y>1.74))&(z<.02),d-.010*(np.sin((y+z*.5)*85)>0),d); d=d+.018*(fbm(p,7,3)-.5)+.05*ss(.64,.73,fbm(p,2.6,11))
    return d
def l_far(p): x,y,z=np.abs(p[...,0]),p[...,1],p[...,2]; k=np.hypot(x,y-1.30); s=np.sin((y+z*.5)*85)>0; pa=(y>1.12)&(y<1.88)&((x>.165)|(z<.0))&(z<.06)&(x<.36); return [(pa&s,AZ),(pa&~s,OR),((k<.30)&(k>.14)&(y<1.3)&(z>-.1)&(np.sin(k*75)>0),TE),((k<.30)&(k>.14)&(y<1.3)&(z>-.1)&(np.sin(k*75)<-.3),RO),((y>1.88)&(y<2.3),HU),((y>.12)&(y<.14),RO)]
def esfinge(p,f=True):
    q=esp(p); x,y,z=q[...,0],p[...,1],p[...,2]; d=u(elip(q,(0,.42,-.45),(.36,.36,.85)),elip(q,(0,.50,.22),(.34,.42,.36)),.12); d=u(d,elip(q,(.30,.32,-.95),(.22,.34,.36)),.08); d=u(d,caps(q,(.26,.14,.30),(.26,.13,1.15),.13,.11),.06); d=u(d,elip(q,(.26,.13,1.22),(.13,.11,.15)),.03); d=u(d,caps(q,(.36,.10,-.75),(.42,.10,-.35),.10,.09),.04); d=u(d,caps(p,(.42,.12,-1.2),(.52,.10,-.6),.05,.045),.02); c,_=nemes((p-V(0,1.16,.36))/1.35); d=u(d,c*1.35,.03)
    if f: d=np.where((y>.55)&(y<1.5)&((x>.18)|(y>1.30))&(z<.52)&(z>.05),d-.012*(np.sin((y+z*.5)*70)>0),d); d=d+.02*np.sin(y*46+fbm(p,2,7)*5)*(y<.8)*.6+.03*(fbm(p,6,3)-.5)+.09*ss(.62,.74,fbm(p,2.2,14)); d=np.maximum(d,-elip(p,(0,1.16,.58),(.045,.05,.06)))
    return d
def chacal(p,f=True):          # guardián con cabeza de chacal y bastón
    q=esp(p); x,y,z=q[...,0],p[...,1],p[...,2]; d=caja(p,(0,.03,.02),(.15,.03,.15),.006); d=np.minimum(d,u(caps(p,(.055,.08,.06),(.050,.40,.0),.040,.052),caps(p,(-.055,.08,-.05),(-.050,.40,.0),.040,.052),.01)); d=np.minimum(d,elip(p,(.055,.075,.10),(.036,.022,.07))); d=np.minimum(d,elip(p,(-.055,.075,-.01),(.036,.022,.07))); fa=np.maximum(np.hypot(x,z*1.15)-it(y,[.28,.44],[.115,.080]),np.maximum(.28-y,y-.45)); d=np.minimum(d,fa); d=u(d,u(elip(q,(0,.50,0),(.075,.11,.055)),elip(q,(0,.60,0),(.125,.07,.062)),.04),.02); d=u(d,u(caps(q,(.135,.61,0),(.150,.45,.02),.034,.027),caps(q,(.150,.45,.02),(.145,.40,.13),.027,.022),.01),.012)
    c=u(elip(q,(0,.755,.0),(.058,.062,.066)),caps(p,(0,.745,.05),(0,.725,.175),.036,.018),.025); c=u(c,caps(q,(0,.70,-.01),(0,.62,-.01),.05,.06),.02); ore=np.maximum(caps(q,(.036,.80,-.01),(.052,.935,-.015),.026,.006),np.abs(z+.012)-.014); d=np.minimum(d,np.minimum(c,ore)); pel=np.maximum(caja2(x-.075,z+.005,.026,.040,.012),np.maximum(y-.77,.56-y)); d=np.minimum(d,pel); d=np.minimum(d,cil(p,(.145,.02,.15),(.145,.88,.15),.010)); d=np.minimum(d,elip(p,(.145,.90,.15),(.028,.045,.028)))
    return d+(.004*(fbm(p,14,4)-.5) if f else 0)
def l_cha(p): x,y,z=np.abs(p[...,0]),p[...,1],p[...,2]; k=np.hypot(x,y-.70); return [((y>.07),NE*1.5),((y>.28)&(y<.45)&(x<.13)&(np.sin(p[...,0]*170)>-.3),HU),((y>.42)&(y<.46)&(x<.12),OR),((k<.15)&(k>.075)&(y<.69)&(y>.55)&(np.sin(k*200)>0),OR),((k<.15)&(k>.075)&(y<.69)&(y>.55)&(np.sin(k*200)<0),AZ),((x>.048)&(y<.77)&(y>.56)&(x<.105)&(np.abs(z)<.05)&(np.sin(y*190)>0),OR),((p[...,0]>.10)&(z>.13),OR),((np.hypot(x-.034,y-.768)<.011)&(z>.02),OR*1.2),((y>.80)&(z>-.005),OR),((np.abs(y-.44)<.012)&(x>.12),OR)]
# ======================================================================= MERCADO
def puesto(k):          # 1 = 4 m; el mostrador mira a +z
    def f(p,f_=True):
        x,y,z=p[...,0],p[...,1],p[...,2]; q=esp(p); d=caja(p,(0,.12,.02),(.44,.12,.17),.006); d=np.minimum(d,caja(p,(0,.245,.03),(.47,.012,.20),.004)); d=np.minimum(d,cil(q,(.46,0,.21),(.46,.56,.21),.014)); d=np.minimum(d,cil(q,(.46,0,-.20),(.46,.72,-.20),.014)); yt=.715-(z+.24)*.36+.022*np.cos(x*21)-.03*np.cos(x*3.0)+.03; to=np.maximum(np.abs(y-yt)*.9-.012,np.maximum(np.abs(x)-.53,np.abs(z-.02)-.29)); fl=np.maximum(np.abs(z-.31)-.010,np.maximum(np.abs(x)-.53,np.maximum(y-yt,yt-.075-.02*np.abs(np.sin(x*24))-y))); d=np.minimum(d,np.minimum(to,fl))
        if k==0: gx=rep(x+.0,.075); gz=rep(z,.075); co=.262+.05*np.maximum(0,1-(np.abs(rep(x,.30))/.15)**2)*np.maximum(0,1-(np.abs(z-.05)/.16)**2); d=np.minimum(d,np.maximum(np.sqrt(gx**2+gz**2+(y-co)**2)-.036,np.maximum(np.abs(x)-.42,np.abs(z-.05)-.14)))
        elif k==1:
            for i,(a,b,r) in enumerate([(-.32,.30,.045),(-.22,.30,.05),(-.10,.30,.045),(-.27,.38,.045),(-.15,.38,.045)]): d=np.minimum(d,cil(p,(a,b,-.12),(a,b,.17),r))
            d=np.minimum(d,np.maximum(np.abs(z+.20+.01*np.sin(x*40))-.008,np.maximum(np.abs(x-.12)-.24,np.abs(y-.47)-.18))); d=np.minimum(d,np.maximum(np.abs(z-.195-.01*np.sin(x*30))-.010,np.maximum(np.abs(x-.20)-.16,np.abs(y-.14)-.115)))
        else:
            for a,b,r in((-.34,.05,.055),(-.17,.0,.065),(.02,.08,.05),(.18,.0,.06),(.34,.06,.052)): d=np.minimum(d,u(elip(p,(a,.262+r,b),(r,r*1.05,r)),cil(p,(a,.262+r*1.7,b),(a,.262+r*2.4,b),r*.45),.012)); d=np.minimum(d,toro(p,(a,.262+r*2.4,b),(0,1,0),r*.5,.008))
            for a in(-.30,-.1,.1,.30): d=np.minimum(d,elip(p,(a,.50,.20),(.026,.045,.026))); d=np.minimum(d,cil(p,(a,.53,.20),(a,.60,.20),.004))
        return d
    return f
def p_puesto(k):
    A=[(C(176,46,36),HU),(C(34,104,120),HU),(C(208,132,38),HU)][k]
    def f(p,n):
        x,y,z=p[...,0],p[...,1],p[...,2]; c=np.broadcast_to(MA,p.shape).copy()*(.8+.4*fbm(p*V(1,6,6),4,3))[...,None]; yt=.745-(z+.24)*.36; t=(y>yt-.12)&(y>.48)&~((np.abs(z-.2)<.05)&(y<yt-.10)); c=np.where(t[...,None],np.where((np.floor(x/.106+.5)%2==0)[...,None],A[0],A[1]),c)
        m=(y>.258)&(y<.40)&(np.abs(x)<.45)&~t
        if k==0: i=np.floor((x+.15)/.30); c=np.where(m[...,None],np.select([(i==-1)[...,None],(i==0)[...,None]],[C(214,96,36),C(196,176,52)],C(150,36,40))*(.75+.4*ruido(p,14,5))[...,None],c)
        elif k==1: s=np.floor((x+z*.3)/.02)%4; al=((y>.258)&(y<.46)&(x<-.03))|((np.abs(z+.20)<.03)&(y>.28)&(y<.66))|((z>.17)&(y<.26)&(x>.03)); c=np.where((al&~t)[...,None],np.select([(s==0)[...,None],(s==1)[...,None],(s==2)[...,None]],[C(150,30,34),C(30,60,110),C(220,170,70)],C(150,30,34)),c); r=np.abs(((x-.12)%.12)-.06)+np.abs((y%.12)-.06); c=np.where((al&(r<.028)&~t)[...,None],HU,c)
        else: c=np.where((m|((np.abs(z-.20)<.04)&(y>.44)&(y<.56)))[...,None],np.where((np.sin(y*150)>.3)[...,None],C(40,110,130),C(210,160,70)),c)
        c=c*(.80+.34*fbm(p,6,9))[...,None]; return c,0*x
    return f
def anfora(p,f=True): y=p[...,1]; r=np.hypot(p[...,0],p[...,2]); d=np.maximum((r-it(y,[0,.05,.30,.55,.72,.80,.90,.98,1.],[.10,.13,.27,.30,.20,.11,.10,.15,.14]))*.7,np.maximum(-y,y-1.)); q=esp(p); return np.minimum(d,toro(q,(.18,.80,0),(0,0,1),.10,.024))
def camello(p,f=True):          # 1 = 2,4 m, mira a +z
    q=esp(p); y,z=p[...,1],p[...,2]; d=u(elip(q,(0,.60,-.02),(.15,.17,.34)),elip(q,(0,.80,-.06),(.09,.15,.13)),.08); d=u(d,caps(p,(0,.58,.28),(0,.62,.46),.10,.07),.05); d=u(d,caps(p,(0,.62,.46),(0,.93,.56),.065,.052),.04); d=u(d,elip(p,(0,.965,.62),(.055,.058,.085)),.03); d=u(d,caps(p,(0,.95,.66),(0,.925,.76),.040,.034),.02); d=np.minimum(d,elip(q,(.045,1.02,.56),(.014,.03,.018)))
    for zz in(.24,-.26): d=u(d,u(caps(q,(.09,.52,zz),(.09,.27,zz+.01),.058,.034),caps(q,(.09,.27,zz+.01),(.09,.03,zz),.030,.026),.01),.02); d=np.minimum(d,elip(q,(.09,.025,zz+.02),(.042,.025,.052)))
    d=np.minimum(d,caps(p,(0,.62,-.36),(0,.36,-.41),.016,.012)); m=np.maximum(np.abs(u(elip(q,(0,.60,-.02),(.15,.17,.34)),elip(q,(0,.80,-.06),(.09,.15,.13)),.08))-.018,np.maximum(np.abs(z+.05)-.16,.50-y)); return np.minimum(d,m)
def p_cam(p,n): y,z=p[...,1],p[...,2]; c=np.broadcast_to(C(204,158,102),p.shape).copy(); m=(np.abs(z+.05)<.165)&(y>.50)&(np.maximum(np.abs(p[...,0])-.05,y-.78)>0); s=np.floor((z+.3)/.036)%3; c=np.where(m[...,None],np.select([(s==0)[...,None],(s==1)[...,None]],[C(170,44,40),C(226,172,70)],C(34,84,120)),c); c=np.where(((np.hypot(y-.985,z-.625)<.014))[...,None],NE*.5,c); return c*(.8+.35*fbm(p,7,3))[...,None],0*y
def cupula(p,f=True): y=p[...,1]; r=np.hypot(p[...,0],p[...,2]); a=np.arctan2(p[...,2],p[...,0]); fu=it(y,[-.02,.18,.19,.45,.75,.98,1.10,1.18],[.96,.96,.90,.94,.74,.36,.10,.02]); fu=fu*(1-.03*np.abs(np.sin(a*8))*(y>.2)); d=np.maximum((r-fu)*.6,np.maximum(-.02-y,y-1.2)); d=np.minimum(d,cil(p,(0,1.1,0),(0,1.5,0),.02)); d=np.minimum(d,elip(p,(0,1.28,0),(.06,.06,.06))); return np.minimum(d,np.maximum(toro(p,(0,1.50,0),(0,0,1),.08,.022),-elip(p,(0,1.60,0),(.07,.07,.2))))
def p_cup(p,n): y=p[...,1]; c=np.where((y<.19)[...,None],HU,np.where((y>1.09)[...,None],OR,C(44,124,136))); a=np.arctan2(p[...,2],p[...,0]); v=(y<.17)&(y>.03)&(np.abs(((a/math.tau*16)%1)-.5)<.22); c=np.where(v[...,None],NE,c); return c*(.76+.42*fbm(p,3,3))[...,None],0*y
def ballesta(p,f=True):          # 1 = 3 m, tira a +z
    q=esp(p); d=np.minimum(cil(p,(0,.0,0),(0,.42,0),.05),caja(p,(0,.03,0),(.22,.03,.22),.01)); d=np.minimum(d,caja(p,(0,.47,.05),(.05,.045,.50),.01)); b=caps(q,(0,.49,.48),(.42,.49,.34),.034,.022); b=u(b,caps(q,(.42,.49,.34),(.60,.49,.30),.022,.016),.01); d=np.minimum(d,b); d=np.minimum(d,cil(q,(.59,.49,.30),(0,.51,-.18),.006)); d=np.minimum(d,cil(p,(0,.54,-.20),(0,.54,.62),.014)); d=np.minimum(d,elip(p,(0,.54,.66),(.07,.07,.10))); d=np.minimum(d,toro(p,(.10,.45,-.34),(1,0,0),.08,.012)); return d
def p_bal(p,n): c=np.broadcast_to(MA*1.1,p.shape).copy(); c=np.where((p[...,1]<.07)[...,None],PIE,c); c=np.where((elip(p,(0,.54,.66),(.08,.08,.11))<.004)[...,None],HU*.8,c); c=np.where(((np.abs(np.abs(p[...,0])-.2)<.02)|(np.abs(p[...,2]-.05)<.02))[...,None],OR*.8,c); return c*(.75+.45*fbm(p*V(2,8,1),4,3))[...,None],0*p[...,0]
# ======================================================================= TUMBA
def caja_mo(p,f=True):          # sarcófago, 1 = 10 m; a lo largo de z
    x,y,z=np.abs(p[...,0]),p[...,1],p[...,2]; d=caja(p,(0,.035,0),(.26,.035,.56),.008); d=np.minimum(d,caja(p,(0,.17,0),(.19,.10,.48),.012)); d=np.maximum(d,-caja(p,(0,.24,0),(.14,.10,.42),.02)); return d+(.006*((np.abs(((z+.48)%.12)-.06)<.045)&(y>.10)&(y<.23)&(x>.16)) if f else 0)
def l_caj(p): z,y=p[...,2],p[...,1]; return [((y>.0),OR*1.05),((np.abs(((z+.48)%.12)-.06)<.045)&(y>.10)&(y<.23),AZ),((np.abs(((z+.48)%.12)-.06)<.018)&(y>.12)&(y<.21),OR),((y<.072),NE*1.8),((np.abs(p[...,0])<.142)&(y>.13)&(np.abs(z)<.43),NE)]
def tapa(p,f=True):
    x,y,z=np.abs(p[...,0]),p[...,1],p[...,2]; q=esp(p); w=it(z,[-.50,-.44,.10,.24,.34,.48,.50],[.10,.13,.17,.19,.12,.12,.06]); d=np.maximum(np.maximum((x-w)*.8,np.abs(z)-.50),np.hypot(np.maximum(x-w+.10,0),y)*.7+0*y-.10+.0); d=np.maximum(d,-y); c,_=nemes(np.stack([p[...,0],z-.36,y-.035],-1)/.62); d=np.minimum(d,np.maximum(c*.62,-y)); br=caps(q,(.13,.09,.16),(-.03,.115,.06),.026,.020); d=u(d,br,.01); d=np.minimum(d,caps(p,(-.03,.12,.06),(-.09,.12,.22),.011)); d=np.minimum(d,caps(p,(.03,.12,.06),(.09,.12,.22),.011)); return d
def l_tap(p): x,z,y=np.abs(p[...,0]),p[...,2],p[...,1]; s=np.sin(z*95)>0; return [((y>-1),OR*1.08),((z<.02)&(np.abs(((z+.5)%.08)-.04)<.014),AZ),((z<.02)&(x<.018),RO),((z>.10)&(x>.07)&s&(z<.46),AZ),((z>.44)&s,AZ),((np.hypot(x-.032,z-.379)<.011)&(y>.10),NE)]
def momia(p,f=True):          # 1 = 2,2 m: en pie, brazos cruzados y vendas sueltas
    q=esp(p); x,y,z=q[...,0],p[...,1],p[...,2]; d=u(caps(q,(.050,.06,.01),(.052,.46,0),.045,.066),elip(q,(0,.50,0),(.105,.09,.075)),.03); d=u(d,u(elip(q,(0,.64,0),(.10,.13,.072)),elip(q,(0,.75,-.005),(.150,.065,.075)),.05),.03); d=u(d,caps(q,(0,.80,0),(0,.86,.0),.045,.042),.02); d=u(d,elip(q,(0,.925,.01),(.066,.082,.075)),.02); d=u(d,elip(p,(0,.885,.04),(.040,.035,.040)),.02); br=u(caps(q,(.155,.75,0),(.165,.58,.03),.038,.032),caps(q,(.165,.58,.03),(-.02,.665,.105),.032,.024),.012); d=u(d,br,.01); d=np.minimum(d,elip(q,(.052,.03,.05),(.036,.03,.075))); d=res(d,elip(q,(.026,.935,.082),(.017,.012,.016)),.005); d=res(d,elip(p,(0,.888,.085),(.020,.009,.016)),.004)
    for a,b in(((.16,.56,.0),(.22,.36,-.05)),((-.05,.46,-.06),(-.10,.18,-.12)),((.05,.88,-.06),(.10,.66,-.13))): d=np.minimum(d,np.maximum(caps(p,a,b,.018,.012),np.abs((p-V(*a))@V(.6,0,.8))-.006))
    if f: w=y*62+np.sin(np.arctan2(z,p[...,0])*1.+y*9)*2.2+fbm(p,5,3)*2; d=d-.0055*np.abs(np.sin(w))
    return d
def p_mom(p,n): y=p[...,1]; w=y*62+np.sin(np.arctan2(p[...,2],p[...,0])+y*9)*2.2+fbm(p,5,3)*2; c=C(206,184,140)*(.55+.42*np.abs(np.sin(w))+.2*fbm(p,9,4))[...,None]; m=ss(.60,.72,fbm(p,5,18)); c=c*(1-.6*m[...,None])+C(84,62,40)*(.6*m)[...,None]; o=(np.hypot(np.abs(p[...,0])-.026,y-.935)<.013)&(p[...,2]>.05); return np.where(o[...,None],C(255,190,60)*1.6,c),0*y
def tesoro(p,f=True):          # 1 = 3 m
    x,y,z=p[...,0],p[...,1],p[...,2]; r=np.hypot(x,z); d=(y-.46*np.clip(1-r/.95,0,1)**.8+.02)*.7; d=np.maximum(d,-y-.02); d=np.maximum(d,r-.96)
    if f: d=d-.022*np.abs(np.sin(x*31+z*7))*np.abs(np.sin(z*33-x*9))
    B=gira(p,'y',.5,(-.30,0,.35)) if False else p; d=np.minimum(d,np.maximum(caja(p,(-.35,.20,.42),(.22,.15,.14),.02),-caja(p,(-.35,.36,.42),(.18,.12,.10),.02))); d=np.minimum(d,np.maximum(cil(p,(-.57,.35,.30),(-.13,.35,.30),.14),-(z-.30)-.01+.0*y)*1.); vs=u(elip(p,(.38,.40,.30),(.12,.15,.12)),cil(p,(.38,.5,.30),(.38,.66,.30),.05),.02); d=np.minimum(d,vs); d=np.minimum(d,toro(p,(.38,.66,.30),(0,1,0),.065,.014)); d=np.minimum(d,toro(p,(.05,.50,.12),(.3,1,.4),.11,.026)); d=np.minimum(d,cil(p,(.1,.30,-.3),(.45,.85,-.4),.022)); return np.minimum(d,elip(p,(.45,.85,-.4),(.06,.08,.06)))
def l_tes(p): x,y,z=p[...,0],p[...,1],p[...,2]; k=(caja(p,(-.35,.24,.40),(.25,.22,.18),.02)<0); v=(np.hypot(x-.38,z-.3)<.14)&(y>.25); return [(y>-1,OR*1.12),(k,MA),(k&(np.abs(((x+.6)%.14)-.07)<.018),OR),(v&(np.sin(y*70)>0),AZ),((ruido(p,16,3)>.80)&~k&~v,C(190,40,50)),((ruido(p,15,8)>.82)&~k&~v,C(40,150,110))]
def hacha(p,f=True):          # 1 = 10 m; cuelga del origen hacia abajo, corta en x
    x,y,z=p[...,0],p[...,1],p[...,2]; d=np.maximum(np.hypot(x,z)-.016,np.abs(y+.42)-.42); r=np.hypot(x,y+.66); ho=np.maximum(np.maximum(r-.26,-(np.hypot(x,y+.50)-.235)),np.abs(z)-.004-.030*np.clip((.26-r)/.2,0,1)); d=np.minimum(d,ho); d=np.minimum(d,caja(p,(0,-.80,0),(.05,.09,.035),.01)); return np.minimum(d,elip(p,(0,-.0,0),(.05,.05,.05)))
def p_hac(p,n): y=p[...,1]; r=np.hypot(p[...,0],y+.66); c=np.where(((r>.225)&(y<-.6))[...,None],C(226,230,236),C(150,146,140)); c=np.where(((np.hypot(p[...,0],p[...,2])<.03)&(y>-.68))[...,None],MA,c); c=np.where(((np.abs(p[...,0])<.055)&(y>-.9)&(y<-.70))[...,None],OR,c); k=ss(.58,.7,fbm(p,9,3))[...,None]*.6; c=c*(1-k)+C(110,50,34)*k; return c*(.75+.4*fbm(p,12,5))[...,None],0*y
def bola(p,f=True): d=lon(p)-1.; return d+(.10*(fbm(p,2.2,3)-.5)+.05*(np.abs(fbm(p,2.5,8)-.5)<.03) if f else 0)
def mano(p,f=True):          # mano de arena, 1 = 10 m, palma hacia +z
    d=np.maximum((np.hypot(p[...,0],p[...,2])-it(p[...,1],[-.3,.0,.25,.55],[.50,.30,.17,.16]))*.7,np.maximum(-.3-p[...,1],p[...,1]-.6)); d=u(d,elip(p,(0,.74,.02),(.25,.27,.12)),.10)
    for i,(x,l) in enumerate(((-.19,.88),(-.065,1.),(.065,.98),(.19,.84))): a=V(x,.92,.02); b=V(x*1.35,.92+.26*l,.06); c=V(x*1.45,.92+.42*l,.22); e=V(x*1.4,.92+.40*l,.40); d=u(d,u(caps(p,a,b,.070,.062),u(caps(p,b,c,.062,.054),caps(p,c,e,.054,.034),.02),.02),.03)
    d=u(d,u(caps(p,(.20,.62,.06),(.40,.80,.16),.075,.060),caps(p,(.40,.80,.16),(.42,.98,.32),.058,.036),.02),.04); return d+(.035*(fbm(p,5,3)-.5)+.012*np.sin(p[...,1]*48+fbm(p,3,4)*8) if f else 0)
G=dict(
 ruinas=(2048,[('columna',columna,(-.21,-.35,-.21),(.21,1.33,.21),.016,300,pinta(l_col),1.),('columna_rota',rota,(-.21,-.35,-.21),(.21,1.0,.21),.016,220,pinta(l_col),.9),('obelisco',obelisco,(-.2,-.2,-.2),(.2,1.76,.2),.014,170,pinta(lambda p:[(p[...,1]>1.5,OR)]),.9),('faraon',faraon,(-.56,-.02,-.62),(.56,2.30,.80),.020,2600,pinta(l_far),1.),('esfinge',esfinge,(-.60,-.04,-1.42),(.60,1.55,1.42),.024,2200,pinta(l_far if False else (lambda p:[]),),.75),('chacal',chacal,(-.20,-.01,-.18),(.20,.97,.22),.0085,900,pinta(l_cha,NE*2.2,gasto=(.2,.3)),1.5)]),
 mercado=(2048,[('puesto_a',puesto(0),(-.56,-.01,-.30),(.56,.84,.34),.0095,820,p_puesto(0),1.),('puesto_b',puesto(1),(-.56,-.01,-.30),(.56,.84,.34),.0095,640,p_puesto(1),1.),('puesto_c',puesto(2),(-.56,-.01,-.30),(.56,.84,.34),.0095,800,p_puesto(2),1.),('anfora',anfora,(-.33,-.01,-.33),(.33,1.02,.33),.02,150,lambda p,n:roca(p,n,np.where((np.sin(p[...,1]*44)>.75)[...,None],NE,C(196,112,66))),.35),('camello',camello,(-.21,-.01,-.45),(.21,1.08,.82),.014,900,p_cam,.7),('cupula',cupula,(-1.,-.03,-1.),(1.,1.62,1.),.034,360,p_cup,.45),('ballesta',ballesta,(-.64,-.01,-.48),(.64,.64,.80),.012,520,p_bal,.55)]),
 tumba=(1024,[('sarcofago',caja_mo,(-.28,-.01,-.58),(.28,.29,.58),.011,300,pinta(l_caj,gasto=(.1,.2)),1.),('tapa',tapa,(-.24,-.01,-.53),(.24,.26,.58),.009,800,pinta(l_tap,gasto=(.1,.2)),1.4),('momia',momia,(-.24,-.01,-.16),(.24,1.03,.17),.0095,1200,p_mom,.75),('tesoro',tesoro,(-.98,-.03,-.98),(.98,.96,.98),.024,700,pinta(l_tes,gasto=(-1,-.5)),.42),('hacha',hacha,(-.29,-.95,-.07),(.29,.06,.07),.0085,260,p_hac,.9),('bola',bola,(-1.12,)*3,(1.12,)*3,.05,420,plano_(C(176,138,96)),.30),('mano',mano,(-.52,-.3,-.36),(.56,1.42,.50),.024,1100,plano_(C(236,188,122)),.42)]))
if __name__=='__main__':
    for q in sys.argv[1:] or list(G):
        tam,l=G[q]; v=Vehiculo('mo_'+q,1.,tam)
        for nom,f,lo,hi,h,ca,pi,pe in l: v.pon(nom,(lambda f:lambda p:f(p,False))(f),lo,hi,h,ca,pi,f,pe,ao=.10*max(1.,(hi[1]-lo[1])*.6))
        v.guarda(600); R=RAIZ+'/texturas/'; a=f'{R}r_mo_{q}_'; c=cv2.imread(a+'c.png',-1).astype(F)/255; n=cv2.imread(a+'n.png',-1).astype(F)/255; N=n[...,:3][...,::-1]*2-1; ao=.25+.75*n[...,3]; L=lambda *k:np.array(k,F)/np.linalg.norm(k)
        l_=np.clip(N@L(-.35,.55,.75),0,1)[...,None]*C(255,232,196)[::-1]*.86+np.clip(N@L(.6,.1,-.8),0,1)[...,None]*C(255,190,130)[::-1]*.30+np.clip(N[...,1]*.5+.5,0,1)[...,None]*C(186,204,240)[::-1]*.34+.16
        cv2.imwrite(R+f'mo_{q}.png',np.clip(c[...,:3]*l_*ao[...,None]*255,0,255).astype(np.uint8)); os.remove(a+'c.png'); os.remove(a+'n.png')
