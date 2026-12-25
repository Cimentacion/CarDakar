#!/usr/bin/env python3
"""Tres camioncitos de reparto japoneses de los 80, de diseño propio: Tanuki (verde), Daruma (crema) y Kappa (azul). Volante a la derecha (−x).
El cero, en el suelo bajo el centro. Van a tinta y acuarela (manga.py)."""
from manga import *
JP='/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc'
RR=.262; VIA,ZD,ZT=.600,1.00,-.98; CX=-.32
COL=[C(134,184,112),C(230,222,188),C(112,154,196)]; DOS=[C(238,234,208),C(196,170,128),C(240,240,234)]; NOM=['TANUKI','DARUMA','KAPPA']; KAN=['狸','達磨','河童']
GO=C(44,43,46); CR=C(206,208,208); NAR=C(238,132,40); AMA=C(246,196,56)
PERF=[[(.52,.42),(1.40,.34),(1.555,.44),(1.590,.74),(1.565,1.00),(1.235,1.64),(1.14,1.72),(.62,1.735),(.535,1.66),(.52,1.0)],
      [(.52,.42),(1.42,.34),(1.575,.40),(1.600,.70),(1.585,1.02),(1.275,1.66),(1.21,1.74),(.60,1.755),(.525,1.70),(.52,1.0)],
      [(.52,.42),(1.42,.34),(1.580,.42),(1.585,.72),(1.555,1.00),(1.300,1.64),(1.22,1.735),(.60,1.745),(.525,1.68),(.52,1.0)]]
RED=[.085,.045,.060]; CURV=[.100,.055,.072]
def encoge(pts,r):
    """el polígono, r más pequeño por cada lado: al redondearlo vuelve a su sitio"""
    P=np.array(pts,float); n=len(P); A=.5*sum(P[i][0]*P[(i+1)%n][1]-P[(i+1)%n][0]*P[i][1] for i in range(n)); q=[]
    for i in range(n):
        a=P[i]-P[i-1]; b=P[(i+1)%n]-P[i]; a/=np.linalg.norm(a); b/=np.linalg.norm(b); na=np.array([-a[1],a[0]])*np.sign(A); nb=np.array([-b[1],b[0]])*np.sign(A); m=na+nb; m/=max(1e-6,np.linalg.norm(m)); q.append(tuple(P[i]+m*r/max(.35,m@na)))
    return q
PERF_=[encoge(q,r) for q,r in zip(PERF,RED)]
def W(y,k): return .700-[.100,.085,.090][k]*np.clip((y-1.0)/.74,0,1)**1.25-.018*np.clip((.75-y)/.4,0,1)
def zc(p,k): return p[...,2]+CURV[k]*(np.abs(p[...,0])/.70)**2.2*ss(.80,1.45,p[...,2])
def casco(p,k,e=0.): return y_(np.abs(p[...,0])-W(p[...,1],k)+e,poli(zc(p,k),p[...,1],PERF_[k],RED[k])+e,RED[k]*1.05)
def v_del(x,y,k): t=np.clip((y-1.06)/.56,0,1); return caja2(x*(1+.17*t),y-1.345,.570,.268,.080)
def v_lat(z,y,k): return poli(z,y,[(1.330,1.07),(1.085,1.575),(.70,1.60),(.665,1.07)],.045)
def puerta(z,y): return poli(z,y,[(1.360,.47),(1.392,1.03),(1.105,1.640),(.640,1.660),(.610,.47)],.045)
def zf(x,y,k):
    """dónde queda la chapa del morro"""
    return it(y,[q[1] for q in PERF[k][1:6]],[q[0] for q in PERF[k][1:6]])-CURV[k]*(np.abs(x)/.70)**2.2
FAR=[[(.475,.655,.090)],[(.345,.690,.066),(.520,.690,.066)],[(.490,.610,.090)]]
def morro(p,d,k,f):
    """lo propio de cada cara"""
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; del_=z>1.30; h=z-zf(x,y,k)
    if k==0: d=res(d,np.maximum(caja2(x,y-.575,.235,.040,.038),-(h+.030)),.006); d=np.where(del_&(np.abs(x)<.23),np.minimum(d,np.maximum(np.abs(rep(y-.575,.026))-.005,np.maximum(np.abs(h+.014)-.010,caja2(x,y-.575,.23,.036,.03)))),d); d=np.where(del_,bulto(d,y-.862,.022,.012),d)
    if k==1:
        d=res(d,np.maximum(caja2(x-.432,y-.690,.182,.098,.090),-(h+.022)),.006); d=res(d,np.maximum(caja2(x,y-.690,.215,.072,.012),-(h+.026)),.006); d=np.where(del_&(x<.22),np.minimum(d,np.maximum(np.abs(rep(y-.690,.036))-.007,np.maximum(np.abs(h+.010)-.010,caja2(x,y-.69,.212,.070,.01)))),d)
        d=np.minimum(d,np.maximum(np.abs(poli(z,y,[(1.18,1.715),(1.21,1.765),(1.47,1.70),(1.46,1.665)],.012)),x-.60)*1.) if False else u(d,np.maximum(poli(z,y,[(1.15,1.70),(1.17,1.752),(1.452,1.700),(1.446,1.672)],.010),x-.575),.012)
    if k==2: d=res(d,np.maximum(np.maximum(np.maximum(np.abs(rep(x,.066))-.018,np.abs(y-.640)-.048),x-.270),-(h+.028)),.006); d=np.where(del_,bulto(d,y-.905,.012,.007),d)
    for a,b,r in FAR[k]:
        w=np.hypot(x-a,y-b); d=np.where(del_,np.minimum(d,np.sqrt((w-r)**2+(h-.006)**2)-.014),d); d=np.where(del_,np.minimum(d,np.maximum(np.sqrt(w*w+(h+.13)**2)-.158,w-r)),d)
    if f:
        d=np.where(del_&(y<1.0),surco(d,caja2(x,y-(.93 if k!=1 else .935),.30,.052 if k!=2 else .04,.02),.004,.005),d) if k!=2 else d
        # rejilla bajo el parabrisas
        d=np.where(del_&(np.abs(y-1.030)<.020)&(x<.40),d+.008*ss(.35,.7,np.abs(np.sin(p[...,0]*math.pi/.040))),d)
    return d
def cabina(p,k,f=True):
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; o=casco(p,k); d=morro(p,o,k,f)
    de=np.maximum(casco(p,k,.034),np.where(z>1.30,.47,.60)-y); d=res(d,de,.010)
    d=res(d,np.maximum(np.maximum(v_del(p[...,0],y,k),1.02-z),-(casco(p,k)+.12)),.010); d=res(d,np.maximum(v_lat(z,y,k),.42-x),.010); d=res(d,np.maximum(caja2(p[...,0],y-1.335,.455,.190,.055),z-.66),.010)
    d=res(d,np.maximum(np.hypot(z-ZD,y-RR)-.335,.405-x),.016); d=u(d,np.maximum(np.abs(np.hypot(z-ZD,y-RR)-.345)-.013,np.maximum(np.abs(x-W(y,k))-.016,.34-y)),.010)
    d=np.minimum(d,np.maximum(np.maximum(np.maximum(np.hypot(z-ZD,y-RR)-.350,.335-np.hypot(z-ZD,y-RR)),np.abs(x-.52)-.16),RR-y))          # el paso de rueda por dentro
    if f:
        fu=o>-.016          # las rayas, solo por fuera
        d=np.where(fu&(x>.58)&(z>.55),surco(d,puerta(z,y),.0075,.012),d); d=np.where(fu&(x>.58),surco(d,v_lat(z,y,k)-.028,.005,.005),d); d=np.where(fu&(z>1.0),surco(d,v_del(p[...,0],y,k)-.026,.005,.005),d); d=np.where((x>.58)&(z>.55)&(z<1.40),bulto(d,y-.985,.014,.007),d); d=np.where((x>.5)&(y<.62)&(z<.68),surco(d,y-.52,.006,.007),d)
        d=np.where((y>1.70)&(x<.52),d+.007*ss(.25,.7,np.abs(np.sin(p[...,0]*math.pi/.17))),d)
    ma=caja(esp(p),(.712,.935,.735),(.016,.016,.062),.010); return np.minimum(d,ma)
def p_cab(k):
    def g(p,n):
        x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; c,b=lleno(p,COL[k],.2); de=(casco(p,k,.026)<0)&(y>.45); del_=(z>1.28)&~de; h=z-zf(x,y,k); la=(x>.55)&(np.abs(n[...,0])>.55)&~de; a=np.where(p[...,0]>0,-z,z)
        if k==0: q=~de&(((y>.862)&(y<1.03)&(z>1.2))|((y>.90)&(y<.985)&la)); c,b=mezcla(c,b,q,DOS[0]); c,b=mezcla(c,b,(y<.445)&~de,GO)
        if k==1: c,b=mezcla(c,b,la&(np.abs(y-.90)<.012),DOS[1]*.8); c,b=mezcla(c,b,la&(np.abs(y-.865)<.006),DOS[1]*.8); c,b=mezcla(c,b,(y<.41)&~de,GO*1.3)
        if k==2: c,b=mezcla(c,b,~de&((y>1.655)|(y<.475)),DOS[2])
        c,b=mezcla(c,b,de,C(206,198,178)); c,b=mezcla(c,b,de&(y<.66),C(96,88,84)); c,b=mezcla(c,b,de&(x>.5)&(y<1.02)&(y>.66),COL[k]*.55+C(206,198,178)*.45)
        # tela pespunteada del techo
        c,b=mezcla(c,b,de&(n[...,1]<-.6)&(y>1.5)*((np.abs(rep(p[...,0],.12))<.004)|(np.abs(rep(z,.12))<.004)),C(140,130,118))
        # juntas de goma de los cristales
        for q in(np.where(z>1.0,np.abs(v_del(p[...,0],y,k)-.012),9.),np.where(x>.5,np.abs(v_lat(z,y,k)-.012),9.),np.where(z<.60,np.abs(caja2(p[...,0],y-1.335,.455,.190,.055)-.010),9.)): c,b=mezcla(c,b,~de&(q<.014),GO)
        if k==0:
            r=caja2(x,y-.575,.235,.040,.038); c,b=mezcla(c,b,del_&(r<.0),GO); c,b=mezcla(c,b,del_&(r<0)&(h>-.020),CR); c,b=mezcla(c,b,del_&(np.hypot(x-.315,y-.655)<.034),NAR); c,b=mezcla(c,b,del_*linea(p,np.hypot(x-.315,y-.655)-.036,.006,2),TI)
        if k==1:
            r=caja2(x-.432,y-.690,.182,.098,.090); c,b=mezcla(c,b,del_&(r<.004),GO*1.25); r=caja2(x,y-.690,.215,.072,.012); c,b=mezcla(c,b,del_&(r<.003),GO); c,b=mezcla(c,b,del_&(r<0)&(h>-.021),CR); c,b=mezcla(c,b,del_&(np.hypot(p[...,0],y-.690)<.030),C(196,44,36))
        if k==2:
            r=np.maximum(np.maximum(np.abs(rep(x,.066))-.018,np.abs(y-.640)-.048),x-.270); c,b=mezcla(c,b,del_&(r<.002),GO); r=caja2(x-.495,y-.800,.105,.020,.018); c,b=mezcla(c,b,del_&(r<0),NAR); c,b=mezcla(c,b,del_*linea(p,r-.003,.006,2),TI); r=caja2(x-.49,y-.610,.130,.130,.125); c,b=mezcla(c,b,del_&(r<0),DOS[2]); c,b=mezcla(c,b,del_*linea(p,r,.005,4),TI)
        for A,B,R in FAR[k]:
            w=np.hypot(x-A,y-B); c,b=mezcla(c,b,del_&(w<R+.016)&(h>-.03),CR); cr=del_&(w<R-.010); vi=C(214,226,224)*(1-.25*ss(-.3*R,-.9*R,y-B))[...,None]; c,b=mezcla(c,b,cr,vi); c,b=mezcla(c,b,cr&(np.hypot(x-A-.25*R,y-B-.30*R)<.34*R),PAP); c,b=mezcla(c,b,cr&(np.abs(rep(p[...,0]+(y-B)*.25,R*.30))<.0022)&(y<B+.1*R),TI*1.9); c,b=mezcla(c,b,del_*linea(p,w-R+.010,.006,5),TI); c,b=mezcla(c,b,cr&(np.hypot(x-A,y-B)<.020)&(np.hypot(x-A,y-B)>.013),TI*1.6)
        X=p[...,0]
        if k==0: r=np.hypot(X/2.4,y-.930)-.040; c,b=mezcla(c,b,del_&(r<0),C(188,44,38)); c,b=mezcla(c,b,del_*linea(p,r,.005,6),TI); c,b=mezcla(c,b,del_*rotulo(X,y,NOM[k],.040,0,.930),PAP)
        else: c,b=mezcla(c,b,del_*rotulo(X,y,' '.join(NOM[k]),.046 if k==1 else .044,0,.928 if k==1 else .862),TI if k==1 else DOS[2])
        # el nombre en japonés en la puerta, a brocha, y el "550"
        cx=np.where(p[...,0]>0,-.90,.90); c,b=mezcla(c,b,la*rotulo(a,y,KAN[k],.155,cx,.785,fuente=JP),[DOS[0],C(150,46,38),DOS[2]][k]); c,b=mezcla(c,b,la*rotulo(a,y,'550',.045,cx-np.where(p[...,0]>0,.18,-.18),.655),TI)
        c,b=mezcla(c,b,(caja(esp(p),(.712,.935,.735),(.018,.018,.064),.010)<.002),GO)
        # tramas a mano bajo el parabrisas, en los bajos y junto a los faros
        t=rayado(p,p[...,0]*1.,y,np.clip(ss(1.0,.93,y)*ss(.86,.93,y)*.55*ss(.35,.6,x),0,1),.017,1)*del_; t=np.maximum(t,rayado(p,a,y,ss(.66,.50,y)*.75,.022,2)*la); t=np.maximum(t,rayado(p,p[...,0],y,ss(.56,.46,y)*.8,.020,3)*del_); c,b=mezcla(c,b,t*.75,TI); return c,b
    return g
DIAL=(CX,1.085,1.2170)
def muebles(p,f=True,k=0):
    """salpicadero, asientos y lo que hay dentro"""
    x=p[...,0];y=p[...,1];z=p[...,2]; ax=np.abs(x); d=np.maximum(poli(z,y,[(1.235,.80),(1.250,1.000),(1.300,1.045),(1.545,1.030),(1.545,.80)],.022),ax-.655); bi=np.maximum(poli(z,y,[(1.228,1.015),(1.246,1.140),(1.275,1.155),(1.400,1.070),(1.400,1.015)],.012),np.abs(x-CX)-.175); d=u(d,bi,.012)
    if f:
        t=z-1.236-(y-1.02)*.13; de_=(z<1.29); d=np.where(de_&(np.abs(x-CX)<.19)&(y>1.02),surco(d,np.minimum(np.hypot(x-CX,y-DIAL[1])-.058,np.hypot(np.abs(x-CX)-.110,y-DIAL[1])-.036),.004,.005),d)
        d=np.where(de_&(y<1.0),surco(d,np.minimum.reduce([caja2(x-.02,y-.945,.085,.026,.005),caja2(x-.36,y-.895,.175,.070,.015),caja2(x-.02,y-.885,.085,.016,.004)]),.004,.006),d); d=np.where(de_&(np.abs(y-.955)<.018)&(np.abs(np.abs(x-.02)-.150)<.034),d+.008*ss(.4,.7,np.abs(np.sin(y*math.pi/.012))),d)
    e=np.stack([ax,y,z],-1)
    for a in(np.minimum(u(caja(e,(.32,.665,.810),(.245,.075,.225),.045),caja(gira(e,'x',-.13,(0,.7,.62)),(.32,.955,.615),(.235,.250,.048),.040),.04),caja(gira(e,'x',-.13,(0,.7,.62)),(.32,1.275,.612),(.115,.070,.032),.028)),): 
        if f: a=surco(a,np.where((z>.66)&(y>.70)|(z>.60)&(y>.76)&(y<1.18),np.abs(rep(ax-.32,.090)),9.),.007,.007)
        d=np.minimum(d,a)
    for s in(1,-1): d=np.minimum(d,cil(p,(s*.055+.32*s,1.18,.605),(s*.055+.32*s,1.24,.610),.007)) if False else d
    d=np.minimum(d,caja(p,(0,.625,.86),(.065,.045,.20),.015))
    d=np.minimum(d,caja(gira(p,'x',.25,(0,1.565,1.16)),(0,1.565,1.160),(.115,.034,.012),.010)); d=np.minimum(d,caja(gira(e,'x',-.62,(0,1.60,1.145)),(.330,1.600,1.145),(.170,.062,.008),.006))
    return np.maximum(d,casco(p,k,.026))
def p_mue(k):
    def g(p,n):
        x=p[...,0];y=p[...,1];z=p[...,2]; ax=np.abs(x); c,b=lleno(p,C(146,136,120),.2); c,b=mezcla(c,b,(z>1.21)&(y>.79)&(n[...,1]>.6),C(112,106,100)); se=(z<1.10)&(y<1.40); c,b=mezcla(c,b,se,[C(120,92,70),C(74,78,92),C(146,82,66)][k]); c,b=mezcla(c,b,se&(y>1.205),C(80,74,72))
        fr=(z<1.30)&(z>1.2)&(n[...,2]<-.35); w=np.hypot(x-CX,y-DIAL[1]); t=np.arctan2(-(x-CX),y-DIAL[1])
        es=fr&(w<.058); c,b=mezcla(c,b,fr&(np.abs(x-CX)<.165)&(y>1.030),C(58,55,56)); c,b=mezcla(c,b,es,PAP); an=np.abs(t)<2.28; c,b=mezcla(c,b,es&an&(w>.045)&(w<.054)&(np.abs(rep(t,.38))*w<.0014),TI); c,b=mezcla(c,b,es&an&(w>.050)&(w<.054)&(np.abs(rep(t,.095))*w<.0008),TI); c,b=mezcla(c,b,es&(t>1.35)&(t<2.28)&(w>.047)&(w<.0545),C(206,52,40)); 
        c,b=mezcla(c,b,es*rotulo(-(x-CX),y,'km/h',.012,0,DIAL[1]-.028),TI)
        for q in range(5): T=-1.9+q*.95; c,b=mezcla(c,b,es*rotulo(-(x-CX),y,str(q*60),.0135,math.sin(T)*.0365,DIAL[1]+math.cos(T)*.0365),TI)
        for s,tx in((1,'F'),(-1,'T')): w2=np.hypot(x-CX-s*.110,y-DIAL[1]); e2=fr&(w2<.036); c,b=mezcla(c,b,e2,PAP); t2=np.arctan2(-(x-CX-s*.110),y-DIAL[1]); c,b=mezcla(c,b,e2&(np.abs(t2)<1.1)&(w2>.026)&(w2<.032)&(np.abs(rep(t2,.42))*w2<.0012),TI); c,b=mezcla(c,b,e2*rotulo(-(x-CX-s*.110),y,tx,.014,0,DIAL[1]-.016),TI); c,b=mezcla(c,b,e2&(w2>.027)&(w2<.032)&((t2*s<-.72)&(t2*s>-1.12)),C(206,52,40))
        # radio, guantera y rejillas
        r=caja2(x-.02,y-.945,.085,.026,.005); c,b=mezcla(c,b,fr&(r<0),C(44,42,44)); c,b=mezcla(c,b,fr&(caja2(x-.02,y-.950,.040,.010,.002)<0),C(160,196,150)); c,b=mezcla(c,b,fr&(np.hypot(np.abs(x-.02)-.066,y-.945)<.012),CR); c,b=mezcla(c,b,fr&(caja2(x-.36,y-.945,.040,.008,.004)<0),CR); c,b=mezcla(c,b,fr*rotulo(-x,y,NOM[k],.024,-.36,.880),C(214,206,190))
        c,b=mezcla(c,b,fr&(np.abs(y-.955)<.018)&(np.abs(np.abs(x-.02)-.150)<.034),C(50,47,48))
        mi=(y>1.50)&(np.abs(x)<.13); c,b=mezcla(c,b,mi,C(48,46,48)); es_=mi&(n[...,2]<-.5)&(caja2(x,y-1.565,.105,.026,.006)<0); c,b=mezcla(c,b,es_,C(202,218,220)); c,b=mezcla(c,b,es_&(y<1.560+.004*np.sin(x*40)),C(186,162,128)); c,b=mezcla(c,b,es_&(np.abs(x+y-1.60)<.006),PAP); c,b=mezcla(c,b,(y>1.50)&(ax>.14),C(214,206,186)); return c,b
    return g
def caja_b(p,f=True):
    """la caja abierta, con sus nervios, y el bastidor"""
    x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; zm=-.555; hz=1.035; d=caja(p,(0,.605,zm),(.700,.022,hz),.006); q=caja2(p[...,0],z-zm,.700,hz,.020); d=np.minimum(d,np.maximum(np.abs(q+.012)-.012,np.abs(y-.755)-.150)); d=np.minimum(d,np.maximum(np.abs(q+.004)-.020,np.abs(y-.905)-.014))
    # nervios y marcos de las portezuelas
    ne=np.where(x>.66,np.abs(rep(z-zm,.296))-.018,np.abs(rep(p[...,0],.350))-.018); d=u(d,np.maximum(np.maximum(np.abs(q-.004)-.012,ne),np.abs(y-.755)-.145),.006); d=u(d,np.maximum(np.abs(q-.004)-.010,np.abs(np.abs(y-.755)-.120)-.016),.006)
    d=np.minimum(d,np.maximum(np.abs(rep(p[...,0],.070))-.020,np.maximum(np.abs(y-.630)-.006,np.maximum(x-.67,np.abs(z-zm)-hz+.03))))
    d=np.minimum(d,caja(esp(p),(.30,.500,-.45),(.032,.048,1.10),.008)); d=np.minimum(d,caja(p,(0,.500,-1.52),(.55,.040,.030),.008)); d=np.minimum(d,caja(p,(.44,.42,-.18),(.13,.095,.20),.03)); d=np.minimum(d,np.maximum(np.hypot(y-.44,z+.30)-.0,9.)); d=np.minimum(d,caja(esp(p),(.60,.33,-1.315),(.085,.13,.008),.003))
    for zz in(-1.30,-.75,-.20,.25): d=np.minimum(d,caja(esp(p),(.722,.640,zz),(.012,.012,.022),.005))
    d=np.minimum(d,caja(esp(p),(.715,.865,zm-hz+.05),(.014,.030,.022),.006)); return np.minimum(d,caja(esp(p),(.52,.500,-1.575),(.095,.040,.022),.008))
def p_cb(k):
    def g(p,n):
        x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]; c,b=lleno(p,COL[k],.2); q=caja2(p[...,0],z+.555,.700,1.035,.02); de=(q<-.022)&(y>.60); c,b=mezcla(c,b,de,COL[k]*.62+C(170,166,158)*.38); c,b=mezcla(c,b,de&(n[...,1]>.6)&(y<.66),C(160,150,138)); c,b=mezcla(c,b,(y<.575),C(66,62,62)); c,b=mezcla(c,b,(x>.735-.02)&(np.abs(y-.640)<.016)|(x>.70)&(np.abs(y-.865)<.032)&(z<-1.50),C(70,66,66))
        a=-p[...,0]; at=(z<-1.575)&(n[...,2]<-.5); c,b=mezcla(c,b,at*(y>.62)*rotulo(a,y,NOM[k],.125,0,.755),[DOS[0],C(150,46,38),DOS[2]][k]); lu=(z<-1.57)&(caja2(x-.52,y-.500,.095,.040,.008)<.004); c,b=mezcla(c,b,lu,np.where((x>.55)[...,None],NAR,np.where((x>.48)[...,None],C(200,40,34),PAP))); c,b=mezcla(c,b,lu*linea(p,np.minimum(np.abs(x-.55),np.abs(x-.48)),.005,3),TI)
        la=(x>.69)&(np.abs(n[...,0])>.5); A=np.where(p[...,0]>0,-z,z); t=rayado(p,A,y,ss(.72,.62,y)*.7,.021,5)*la; t=np.maximum(t,rayado(p,a,y,ss(.72,.62,y)*.7,.021,6)*at); c,b=mezcla(c,b,t*.75,TI); c,b=mezcla(c,b,la&(np.abs(y-.905)<.018)&(ruido(p,30,4)>.72),C(150,96,60)); return c,b
    return g
def carga(k,p,f=True):
    x=p[...,0];y=p[...,1];z=p[...,2]; d=np.full(x.shape,9.,F)
    if k==0:
        for c,a in(((-.30,.765,.14),.03),((.30,.765,.10),-.06),((.02,1.015,.13),.10)):
            q=gira(p,'y',a,c)-V(*c); w=np.maximum(caja2(q[...,0],q[...,2],.255,.185,.008),np.abs(q[...,1])-.115); w=res(w,np.maximum(caja2(q[...,0],q[...,2],.232,.162,.006),-.10-q[...,1]),.003); w=res(w,np.maximum(np.maximum(np.abs(rep(q[...,1]+.018,.076))-.009,np.abs(q[...,0])-.215),np.abs(q[...,1])-.10),.003); d=np.minimum(d,w)
            for i in range(6): e=V(-.150+.150*(i%3),.085+.014*(i%2),-.080+.160*(i//3)); r=.082; b_=lon(q-e)-r; a_=np.arctan2(q[...,0]-e[0],q[...,2]-e[2]); b_=b_-(.007*np.abs(np.sin(a_*2.5+q[...,1]*22)) if f else 0); d=np.minimum(d,b_)
    if k==1:
        for c,h,a in(((-.28,.78,.12),(.25,.150,.22),.04),((.29,.755,.10),(.24,.125,.24),-.05),((-.22,1.045,.12),(.20,.110,.19),-.10),((.26,.975,.08),(.17,.090,.17),.14)): w=caja(gira(p,'y',a,c),c,h,.010); d=np.minimum(d,w); d=np.minimum(d,np.maximum(np.abs(w-.004)-.005,np.minimum(np.abs(gira(p,'y',a,c)[...,0]-c[0]-.06),np.abs(gira(p,'y',a,c)[...,2]-c[2])*1.+.002)-.008))
    if k==2:
        for c,a in(((-.29,.735,.12),.02),((.30,.735,.10),-.05),((-.26,.905,.12),-.06)): q=gira(p,'y',a,c)-V(*c); w=caja(q,(0,0,0),(.260,.080,.205),.014); w=res(w,caja(q,(0,.075,0),(.232,.050,.177),.010),.003); w=np.minimum(w,np.maximum(caja2(q[...,0],q[...,2],.232,.177,.01),np.abs(q[...,1]-.040-(.018*ruido(q,24,3) if f else .009))-.010)); d=np.minimum(d,w)
        for i in range(5): c=V(-.36+.055*i,1.005,.13); q=p-c; q=gira(q,'y',.25*math.sin(i*2.)); w=elip(q,(0,0,.0),(.026,.040,.120)); w=u(w,np.maximum(caja2(q[...,2]+.150,q[...,1],.036,.012+.0,.004)-.022*np.clip(-(q[...,2]+.125)/.05,0,1),np.abs(q[...,0])-.005),.012); d=np.minimum(d,w)
        d=np.minimum(d,bola(p,(.33,.965,.10),.150)); d=np.minimum(d,toro(p,(.33,.965,.10),(0,1,0),.150,.014))
    return d
def p_car(k):
    def g(p,n):
        x=p[...,0];y=p[...,1];z=p[...,2]
        if k==0:
            m=madera_(p,n,C(206,164,110),2,0); c,b=m; ve=np.zeros(x.shape,bool)
            for cc,a in(((-.30,.765,.14),.03),((.30,.765,.10),-.06),((.02,1.015,.13),.10)): q=gira(p,'y',a,cc)-V(*cc); ve|=(caja2(q[...,0],q[...,2],.240,.170,.006)<0)&(q[...,1]>-.02)&(q[...,1]<.20)&(caja2(q[...,0],q[...,2],.2325,.1625,.006)<.0)
            h=C(150,186,96)*(.75+.5*fbm(p,16,3))[...,None]; h=h+(C(222,230,180)-h)*(np.abs(fbm(p,9,5)-.5)<.03)[...,None]*F(.7); return mezcla(c,b,ve,h)
        if k==1: c,b=lleno(p,C(204,164,116),.2); c=c*(.9+.2*ruido(p,3,2))[...,None]; w=np.minimum.reduce([caja(gira(p,'y',a,cc),cc,h,.010) for cc,h,a in(((-.28,.78,.12),(.25,.150,.22),.04),((.29,.755,.10),(.24,.125,.24),-.05),((-.22,1.045,.12),(.20,.110,.19),-.10),((.26,.975,.08),(.17,.090,.17),.14))]); c,b=mezcla(c,b,w>.004,C(226,214,176)); at=(z<-.02)&(n[...,2]<-.6); c,b=mezcla(c,b,at*rotulo(-x,y,'達磨運送',.070,.28,.80,fuente=JP),C(150,46,38)); return mezcla(c,b,at*rotulo(-x,y,'FRÁGIL',.055,-.29,.76),TI)
        c,b=lleno(p,C(238,240,238),.2); hi=(y>.745)&(y<.80)|(y>.925)&(y<.975)&(x<.02); c,b=mezcla(c,b,hi&(n[...,1]>.2),C(190,214,226)); pe=(y>.955)&(x<.0)&(np.abs(z-.12)<.24)&(p[...,1]<1.06); c,b=mezcla(c,b,pe&(lon(p-V(.33,.965,.10))>.17),C(120,142,166)); c,b=mezcla(c,b,pe&(y>1.018),C(74,92,118)); bo=lon(p-V(.33,.965,.10))<.172; c,b=mezcla(c,b,bo,C(226,92,44)); return mezcla(c,b,bo&(np.abs(y-.965)<.022),PAP)
    return g
def parachoques(p,k):
    x=np.abs(p[...,0]);y=p[...,1]; q=zc(p,k); z0=[1.605,1.625,1.612][k]; al=[.045,.062,.050][k]; return np.maximum(np.maximum(np.abs(np.maximum(q-z0,x-.725)+.016)-.016,1.30-p[...,2]),np.abs(y-[.415,.425,.405][k])-al)
def p_pch(k):
    def g(p,n):
        x=np.abs(p[...,0]);y=p[...,1]; c,b=lleno(p,[CR,CR*.98,C(236,236,230)][k],.2); fr=n[...,2]>.4
        if k==1: r=caja2(x-.535,y-.425,.075,.024,.008); c,b=mezcla(c,b,fr&(r<0),NAR); c,b=mezcla(c,b,fr*linea(p,r,.005,3),TI); c,b=mezcla(c,b,fr*linea(p,y-.392,.004,4),TI*1.5)
        ox=[-.20,.0,.17][k]; oy=[.415,.425,.405][k]; r=caja2(p[...,0]-ox,y-oy,.105,.047 if k==1 else .043,.006); c,b=mezcla(c,b,fr&(r<0),AMA); c,b=mezcla(c,b,fr*linea(p,r,.004,7),TI); c,b=mezcla(c,b,fr*rotulo(p[...,0],y,['55-01','55-02','55-03'][k],.050,ox,oy-.004),TI); return mezcla(c,b,fr*rayado(p,p[...,0],y,ss(.42,.36,y)*.6,.018,8)*.7,TI)
    return g
def muneco(p,k,f=True):
    """lo que lleva encima del salpicadero; el cero, en su base"""
    e=esp(p)
    if k==0:          # gato de la suerte
        d=elip(p,(0,.034,0),(.030,.036,.026)); d=u(d,elip(p,(0,.082,.002),(.030,.026,.026)),.008); d=u(d,caps(e,(.017,.100,.0),(.023,.114,.0),.008,.003),.004); d=u(d,caps(p,(.024,.055,-.012),(.034,.098,-.014),.009,.010),.004); return np.minimum(d,caps(e,(.014,.008,-.022),(.016,.006,-.028),.009))
    if k==1: d=elip(p,(0,.045,0),(.044,.047,.042)); return d if not f else d-.0015*np.cos(p[...,1]*260)*(p[...,2]>-.02)          # daruma
    d=elip(p,(0,.026,0),(.036,.026,.034)); d=u(d,elip(p,(0,.066,-.004),(.036,.024,.030)),.010); d=u(d,bola(e,(.021,.090,-.008),.012),.004); return u(d,caps(e,(.030,.012,-.020),(.036,.004,-.034),.008),.005)          # rana
def p_mun(k):
    def g(p,n):
        x=np.abs(p[...,0]);y=p[...,1];z=p[...,2]
        if k==0:
            c,b=lleno(p,C(250,246,238),.2); c,b=mezcla(c,b,(np.abs(y-.060)<.004),C(200,40,36)); c,b=mezcla(c,b,(z<-.01)&(np.hypot(p[...,0]+.004,y-.034)<.014),C(238,190,60)); c,b=mezcla(c,b,(z<-.01)*linea(p,np.hypot(x-.011,y-.087)-.0035,.0012,1),TI); return mezcla(c,b,(z<-.015)&(np.hypot(p[...,0],y-.078)<.0035),C(210,80,80))
        if k==1:
            c,b=lleno(p,C(198,44,38),.2); fa=(z<-.012)&(np.hypot(p[...,0]*1.05,(y-.058)*1.25)<.028); c,b=mezcla(c,b,fa,C(244,224,196)); c,b=mezcla(c,b,fa&(np.hypot(x-.011,y-.062)<.0085),C(255,255,250)); c,b=mezcla(c,b,fa&(np.hypot(p[...,0]-.011,y-.062)<.0045),TI); c,b=mezcla(c,b,fa&(np.abs(y-.075+.25*x)<.003)&(x>.003)&(x<.022),TI); c,b=mezcla(c,b,fa&(np.abs(y-.046-.2*x)<.0022)&(x<.016),TI); return mezcla(c,b,(z<-.02)&(np.abs(np.hypot(p[...,0],y-.018)-.012)<.0018),C(238,190,60))
        c,b=lleno(p,C(112,170,84),.2); c,b=mezcla(c,b,(z<-.004)&(np.hypot(p[...,0],y-.022)<.018),C(226,232,176)); c,b=mezcla(c,b,(z<-.012)&(np.hypot(x-.021,y-.091)<.0055),TI); return mezcla(c,b,(z<-.01)&(np.abs(y-.060-6*x*x)<.0016)&(x<.026),TI)
    return g
def amuleto(p): return np.minimum(np.minimum(cil(p,(0,-.045,0),(0,0,0),.0014),caja(p,(0,-.078,0),(.020,.030,.0045),.005)),caps(p,(0,-.112,0),(0,-.150,0),.0055,.008))
def haz(k):
    E=1.30; nom='furgo_%d'%k; v=Vehiculo(nom,E,1536); T=lambda pts,r,c=(.27,.26,.28),pa='caja',l=6:v.tubo(pa,pts,r,c,.2,l)
    v.pon('caja',lambda p:cabina(p,k,False),(-.76,.30,.46),(.76,1.80,1.66),.0125,6200,p_cab(k),lambda p:cabina(p,k),1.32,ao=.10,dentro=lambda q:np.where(casco(q,k,.020)<0,np.where(q[...,1]<1.0,.30,np.where(q[...,2]>.80,1.45,.62)),np.where(q[...,1]<.45,.35,1.)))
    v.pon('caja',lambda p:muebles(p,False,k),(-.68,.56,.50),(.68,1.68,1.56),.0115,2300,p_mue(k),lambda p:muebles(p,True,k),1.35,ao=.08,dentro=lambda q:(q[...,1]<1.42)&(q[...,2]<1.10)|(q[...,1]<.99)|(q[...,2]>1.50),pd=.45)
    nd_=V(0,.140,-1); nd_=nd_/np.linalg.norm(nd_); relo=lambda p:np.minimum.reduce([cil(p,tuple(V(x,1.085,1.2262)-nd_*F(.012)),tuple(V(x,1.085,1.2262)+nd_*F(.0065)),r,.0015) for x,r in((CX,.0565),(CX+.110,.0350),(CX-.110,.0350))])
    v.pon('caja',relo,(-.48,1.02,1.205),(-.16,1.15,1.25),.0045,260,p_mue(k),None,5.2,ao=.01,dentro=lambda q:q[...,2]>1.2262-(q[...,1]-1.085)*-.14+.001,pd=.05)
    v.pon('caja',lambda p:parachoques(p,k),(-.76,.33,1.28),(.76,.50,1.68),.0125,420,p_pch(k),None,1.35,ao=.05)
    v.pon('cama',lambda p:caja_b(p),(-.76,.18,-1.64),(.76,.95,.54),.0145,3000,p_cb(k),None,.80,ao=.10,dentro=lambda q:(q[...,1]<.592),pd=.42)
    v.pon('cama',lambda p:carga(k,p,False),(-.60,.62,-.14),(.62,1.24,.38),.0125,1500,p_car(k),lambda p:carga(k,p),.72,ao=.08)
    # guarda trasera de la cabina: el arco de tubos
    TU=tuple(np.array(COL[k])*.72)
    for s in(1,-1): T([(s*.60,.90,.455),(s*.60,1.50,.455),(s*.54,1.56,.455),(0,1.56,.455)],.016,TU,'cama')
    for y in(1.12,1.34): T([(-.60,y,.455),(.60,y,.455)],.011,TU,'cama')
    # retrovisores, limpias, antena, escape, palanca, pegatinas y ejes
    for s in(1,-1):
        z0=1.38; T([(s*(W(1.05,k)-.01),1.045,z0),(s*.80,1.16,z0+.07),(s*.80,1.38,z0+.07),(s*(W(1.45,k)-.02),1.45,z0-.12)],.0085,(.30,.29,.31)); caja_malla(v,'caja',(s*.835,1.27,z0+.062),(.060,.095,.018),(.42,.41,.43),.2); caja_malla(v,'caja',(s*.835,1.27,z0+.042),(.050,.084,.003),(.80,.87,.88),.2)
        T([(s*.58,RR,ZD),(-s*.0,RR+.04,ZD)],.030); T([(s*.52,RR,ZT),(0,RR,ZT)],.036)
    for x0,x1 in((-.38,-.02),(.06,.42)):
        q=lambda x,y:(x,y,float(zf(np.array([x]),np.array([y]),k)[0])+.020); T([q(x0,1.040),q((x0+x1)/2,1.085),q(x1,1.115)],.0045); T([q(x0+.03,1.062),q(x1+.02,1.138)],.0032)
    T([(.44,.36,-.42),(.44,.34,-.95),(.46,.345,-1.60)],.021,(.45,.43,.42),'cama',7)
    T([(-.03,.66,.93),(-.05,.90,1.00),(-.06,.965,1.00)],.009); bola_malla(v,'caja',(-.06,.985,1.00),.024,(.18,.17,.18),6,4,.2); T([(-.17,.64,1.12),(-.17,.64,1.12+.001)],.004) if False else None
    T([(0,1.60,1.19),(0,1.69,1.17)],.007)
    zp=lambda x,y:float(zf(np.array([x]),np.array([y]),k)[0])-.020
    for x,y,r,co in((.10,1.585,.030,(.86,.30,.24)),(.18,1.575,.024,(.95,.80,.30))): torno_eje(v,'caja',[(r,0),(.001,.0005)],(x,y,zp(x,y)-.006),(0,.42,-.9),10,co,.2)
    foco_=[]
    # cristales: parabrisas curvo en tiras, puertas y luneta
    n=8; XS=np.linspace(-.585,.585,n+1); P=[];N=[];t=[]
    for i,x in enumerate(XS):
        for j,y in enumerate((1.020,1.345,1.665)): xx=x/.585*(float(W(np.float64(y),k))-.045); P.append((xx,y,float(zf(np.array([xx]),np.array([y]),k)[0])-.012)); N.append((.3*x,.45,.88))
    for i in range(n):
        for j in range(2): a=i*3+j; t+=[[a,a+1,a+3],[a+1,a+4,a+3]]
    v.malla('cristal_del',P,N,v._orienta(P,N,t),(.5,.6,.62),.4)
    for s in(1,-1): luna(v,[(s*(W(1.02,k)-.019),1.02,1.395),(s*(W(1.63,k)-.019),1.63,1.130),(s*(W(1.65,k)-.019),1.65,.660),(s*(W(1.02,k)-.019),1.02,.620)],(s,0.15,0),'cristal_lat')
    luna(v,[(-.465,1.135,.537),(.465,1.135,.537),(.465,1.535,.537),(-.465,1.535,.537)],(0,0,-1),'cristal_lat')
    # volante: el cero en su centro; aguja: el cero en el eje del reloj
    VO=(CX,.990,1.062); VE=V(0,.80,-.60); VE=VE/np.linalg.norm(VE); v.pon('volante',lambda p:volante(p,(0,0,0),tuple(VE),.168,.0120),(-.21,-.18,-.18),(.21,.18,.18),.0085,520,lambda p,n:mezcla(*lleno(p,C(52,49,52),.2),lon(p)<.050,[C(134,184,112),C(198,44,38),C(112,154,196)][k]),None,1.1,ao=.02)
    T([VO,(CX,.87,1.210)],.018)
    nd=V(0,.13,-1); nd=nd/np.linalg.norm(nd); P=[(-.0022,-.010,0),(.0022,-.010,0),(.0010,.046,0),(-.0010,.046,0)]; P=[tuple(np.array(q)+nd*.004) for q in P]; v.malla('aguja',P,[tuple(nd)]*4,v._orienta(P,[tuple(nd)]*4,[[0,1,2],[0,2,3]]),(.84,.16,.12),.2); torno_eje(v,'aguja',[(.006,.003),(.005,.007),(.001,.008)],(0,0,0),tuple(nd),8,(.12,.11,.12),.2)
    v.pon('muneco',lambda p:muneco(p,k,False),(-.052,-.006,-.050),(.052,.120,.046),.0032,360,p_mun(k),lambda p:muneco(p,k),2.2,ao=.015)
    v.pon('amuleto',amuleto,(-.024,-.165,-.012),(.024,.004,.012),.0030,150,lambda p,n:mezcla(*mezcla(*mezcla(*lleno(p,[C(196,44,40),C(60,110,70),C(214,160,50)][k],.2),p[...,1]>-.046,C(240,232,210)),(caja2(p[...,0],p[...,1]+.078,.0085,.020,.002)<0),PAP),p[...,1]<-.108,C(238,190,60)),None,2.2,ao=.01)
    T([(0,0,0),(-.02,.30,-.03),(-.05,.62,-.09)],.0038,(.17,.16,.17),'antena',4); bola_malla(v,'antena',(-.05,.625,-.09),.011,(.75,.20,.16),5,3,.2)
    # quien conduce
    MU,BA=manos_volante(VO,tuple(VE),.168,.0120,.12); J,cab=sentado(CX,.785,.735,MU,[(CX+.10,.60,1.30),(CX-.10,.60,1.30)],barra=BA,echado=.02,abre=.04,muslo=.40,pierna=.36)
    pan=lambda q,f:np.minimum(np.maximum(np.abs(elip(q,(0,.050,-.010),(.094,.106,.112))+.0)-.006,np.abs(q[...,1]-.060-.10*q[...,2])-.020),bola(q,(.055,.066,-.108),.020))          # pañuelo anudado
    gor=lambda q,f:u(np.maximum(elip(q,(0,.052,-.012),(.098,.094,.116)),.040-q[...,1]),np.maximum(ext(np.sqrt((q[...,0]/1.12)**2+((q[...,2]-.085)*.92)**2)-.074,q[...,1]-.052+.30*np.maximum(q[...,2]-.10,0)+q[...,0]**2*3.,.0045,.003),.070-q[...,2]),.006)
    if k==0: civil(v,'cuerpo','cabeza',J,cab,Cara(.9,(222,170,130),(214,210,204),calvo=.55,barba=.25,bigote=.6,sonrisa=.9,cejas=1.3),C(240,238,230),C(80,92,110),mira=(0,0,1),chaq=C(96,124,84),mas=[(pan,lambda q,n:mezcla(*tela(q,n,C(246,244,238),3),(np.floor((q[...,0]+q[...,2])/.018)%2)<1,C(90,130,176)))],caras=1700,caras_c=1500,peso=.72,gordo=.15,ancho=.94,hi=(.13,.17,.17))
    if k==1: civil(v,'cuerpo','cabeza',J,cab,Cara(.25,(238,190,158),(40,32,34),mujer=1.,melena=.55,sonrisa=1.0,dientes=.5,labios=(204,104,100)),C(226,120,70),C(86,100,124),mira=(0,0,1),mas=[(gor,lambda q,n:mezcla(*tela(q,n,C(196,52,44),3),(q[...,2]>.03)&(np.hypot(q[...,0],q[...,1]-.105)<.024),PAP))],delantal=C(92,112,140),caras=1700,caras_c=1500,peso=.72,gordo=.1,ancho=.86,pecho=.4,hi=(.13,.17,.19))
    if k==2: civil(v,'cuerpo','cabeza',J,cab,Cara(.6,(206,150,112),(46,42,44),bigote=1.1,barba=.7,sonrisa=.5,cejas=1.5),C(236,236,230),C(222,170,52),mira=(0,0,1),delantal=C(222,170,52),mas=[(pan,lambda q,n:mezcla(*tela(q,n,C(52,86,140),3),(np.hypot(rep(q[...,0],.030),rep(q[...,1],.024))<.006),PAP))],dibujo=lambda q,n,c,g:mezcla(c,g,(np.floor(q[...,1]/.030)%2)<1,C(60,92,140),.05),caras=1700,caras_c=1500,peso=.72,gordo=.45,hi=(.13,.17,.17))
    pon_rueda(v,'rueda',RR,.140,.165,[C(222,218,200),C(236,234,226),C(196,200,202)][k],900,.85,agujeros=8,h=.0105)
    entinta_todo(v,caja=dict(seco=.75),cama=dict(seco=.75),rueda=dict(h=.0040,umbral=.19,lav=.4,seco=.3),cuerpo=dict(h=.0060,umbral=.13,seco=.35,gris=.76),cabeza=dict(h=.0026,umbral=.17,raya=0.,gris=.80,lav=.35),volante=dict(h=.004,raya=0.,lav=.4),muneco=dict(h=.0016,umbral=.10,raya=0.,lav=.5),amuleto=dict(h=.0016,umbral=.12,raya=0.,lav=.4))
    o=lambda c:(lambda q:q+np.array(c)*E); S=dict(cabeza=tuple(cab),volante=VO,aguja=tuple(np.array(DIAL)+np.array([0,.0,-.001])),muneco=(.08,1.040,1.440),amuleto=(0,1.535,1.150),antena=[(.560,1.05,1.440),(-.560,1.05,1.440),(.560,1.05,1.440)][k])
    v.guarda(lejos=2600,poses={**{a:o(b) for a,b in S.items()},'rueda':[o((s*VIA,RR,z)) for z in(ZD,ZT) for s in(1,-1)],'aguja':[],'amuleto':[]}); aligera(nom); print({a:[round(float(q)*E,4) for q in b] for a,b in S.items()},'rueda',[round(a*E,4) for a in(VIA,RR,ZD,ZT)])
