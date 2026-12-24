#!/usr/bin/env python3
"""Saca un dibujo a tinta de una figura hecha con campos de distancia: traza rayos en paralelo, dos tonos de aguada y línea donde cambia la prenda, el fondo o el canto."""
import sys; sys.path.insert(0,'/home/claude/cardakar/pruebas/real')
from persona import *
import cv2
def fbn(n,m,e,s):
    r=np.random.default_rng(s); g=r.random((int(n/e)+3,int(m/e)+3)).astype(np.float32); return cv2.resize(g,None,fx=e,fy=e,interpolation=cv2.INTER_CUBIC)[:n,:m]
def dibuja(capas,yaw,pitch,W,H,ppm,centro,sem=0,luz=(-.55,.62,.56),sup=2,lin=1.):
    """capas = [(campo(p), color o fn(p,n)→color)] · yaw 0 = de frente (mira a +z) · centro = punto del mundo en el centro del dibujo"""
    w,h=W*sup,H*sup; k=ppm*sup; cy,sy,cp,sp=math.cos(yaw),math.sin(yaw),math.cos(pitch),math.sin(pitch); D=V(sy*cp,sp,cy*cp); X=V(cy,0,-sy); Y=np.cross(D,X).astype(F); X=X.astype(F)          # D: de la figura a la cámara
    u_,v_=np.meshgrid((np.arange(w)+.5-w/2)/k,(h/2-np.arange(h)-.5)/k); P=(V(*centro)+D*3.+X*u_[...,None].astype(F)+Y*v_[...,None].astype(F)).reshape(-1,3).astype(F); t=np.zeros(len(P),F); vivo=np.arange(len(P)); da=np.zeros(len(P),bool); todos=lambda p:np.stack([f(p) for f,_ in capas])
    for _ in range(70):
        if not len(vivo): break
        q=P[vivo]-D*t[vivo][:,None]; d=todos(q).min(0); t[vivo]+=np.maximum(d*.82,.0012); ok=d<.0016; da[vivo[ok]]=True; vivo=vivo[~ok&(t[vivo]<6.)]
    I=np.flatnonzero(da); Q=P[I]-D*t[I][:,None]; T=todos(Q); ide=T.argmin(0); e=.0045; mi=lambda p:todos(p).min(0); N_=np.stack([mi(Q+V(*(np.eye(3)[j]*e)))-mi(Q-V(*(np.eye(3)[j]*e))) for j in range(3)],-1); N_/=np.maximum(lon(N_),1e-6)[:,None]
    col=np.zeros((len(I),3),F)
    for j,(f,c) in enumerate(capas): m=ide==j; col[m]=c(Q[m],N_[m]) if callable(c) else np.asarray(c,F)
    L=V(*luz)/np.linalg.norm(luz); L=X*L[0]+Y*L[1]+D*L[2]; ln=N_@L.astype(F)
    G=lambda v,fo:(lambda a:(a.__setitem__(I,v),a)[1])(np.full((w*h,)+np.shape(v)[1:],fo,F)).reshape((h,w)+np.shape(v)[1:]); al=G(np.ones(len(I),F),0.); id_=G(ide.astype(F),-1.); z=G(t[I],9.); nn=G(N_,0.); C_=G(col,0.); l_=G(ln,0.)
    r=fbn(h,w,26,sem); s=np.clip((cv2.GaussianBlur(l_,(0,0),1.2)+(r-.5)*.35-.16)/.10,0,1)[...,None]; C_=C_*(np.array([.62,.58,.62],F)*(1-s)+s); C_=C_*(1.+.10*(fbn(h,w,9,sem+1)-.5)[...,None])
    ed=np.zeros((h,w),F)
    for dx,dy in((1,0),(0,1),(1,1),(-1,1)): q=lambda a:np.roll(a,(dy,dx),(0,1)); ed=np.maximum(ed,((id_!=q(id_))*1.).astype(F)); ed=np.maximum(ed,(np.abs(z-q(z))>.035)*1.); ed=np.maximum(ed,((nn*q(nn)).sum(-1)<.35)*al*q(al)*.8)
    g=1.05*sup*lin*W/128 if W<140 else 1.35*sup*lin; ed=cv2.GaussianBlur(cv2.dilate(ed.astype(np.float32),np.ones((max(1,int(round(g))),)*2,np.uint8)),(0,0),.6*sup); ed=np.clip((ed-.25+.35*(fbn(h,w,14,sem+2)-.5))*2.2,0,1)
    a=np.maximum(al,ed*(ed>.3)); C_=np.where((al<.5)[...,None],0,C_); C_=C_*(1-ed[...,None])+np.array([.19,.13,.12],F)*ed[...,None]; u2,v2=np.meshgrid(np.arange(w,dtype=np.float32),np.arange(h,dtype=np.float32)); dx,dy=(fbn(h,w,18,sem+3)-.5)*1.6*sup,(fbn(h,w,18,sem+4)-.5)*1.6*sup; R_=cv2.remap(np.dstack([C_*a[...,None],a]).astype(np.float32),u2+dx,v2+dy,cv2.INTER_LINEAR); R_=cv2.resize(R_,(W,H),interpolation=cv2.INTER_AREA); al=R_[...,3]; c=R_[...,:3]/np.maximum(al,1e-3)[...,None]
    so=al>.4; d,l=cv2.distanceTransformWithLabels((~so).astype(np.uint8),cv2.DIST_L2,5,labelType=cv2.DIST_LABEL_PIXEL); ix=np.zeros(l.max()+1,np.int64); ix[l[so]]=np.flatnonzero(so); c=c.reshape(-1,3)[ix[l]].reshape(c.shape); return np.dstack([np.clip(c,0,1),.06+.94*np.clip(al,0,1)])
# ------------------------------------------------ gente de pie
PIEL=[C(238,196,166),C(224,172,138),C(196,138,102),C(150,98,70),C(244,206,180)]
def cara_t(p,n,c0,piel,pelo,barba=False,gafas=False):
    """pinta la cabeza: ojos, boca y coloretes con cuatro trazos"""
    q=p-c0; x,y,z=np.abs(q[...,0]),q[...,1],q[...,2]; c=np.broadcast_to(piel,p.shape).copy(); f=z>.03; pon=lambda m,k:c.__setitem__(m&f,k); pon(np.hypot(x-.055,y+.030)<.020,piel*V(1.,.80,.76)); pon(np.hypot((x-.036)/.9,(y-.004)/1.5)<.0085,C(46,32,32)); pon((np.abs(y-.034+.1*np.abs(x-.036))<.0045)&(np.abs(x-.036)<.017),pelo*.7); pon((np.abs(y+.050-2.2*x*x)<.0045)&(x<.022),C(150,66,60))
    if barba: pon((y<-.036)&~((np.abs(y+.050)<.007)&(x<.022)),pelo)
    if gafas: pon((np.abs(np.hypot(x-.037,y-.004)-.021)<.0045)|((np.abs(y-.006)<.0035)&(x<.017)),C(40,34,34))
    return c
def rayas(a,b,f,eje=1): return lambda p,n:np.where((np.sin(p[...,eje]*f)>0)[...,None],a,b)
def lunares(a,b,f=26.): return lambda p,n:np.where((np.hypot(np.mod(p[...,0]*f+.5*(np.floor(p[...,1]*f)%2),1)-.5,np.mod(p[...,1]*f,1)-.5)<.27)[...,None],b,a)
def persona_t(alto=1.70,gordo=1.,falda=None,faldon=.5,torso=C(230,226,210),pant=C(74,82,104),piel=PIEL[0],pelo=C(70,48,38),peinado='corto',som=None,csom=C(214,180,110),brazos=((.10,-.02),(.10,-.02)),paso=.0,zap=C(70,48,40),barba=False,gafas=False,extra=(),manga=.5,delantal=None,abrigo=None,mujer=False,incl=0.):
    e=alto/1.70; g=gordo; E=lambda x,y,z:(x*e,y*e,z*e+incl*max(0,y-.95)); CB=V(*E(0,1.585,.015)); L=[]
    ho=[E(s*.165*(.92 if mujer else 1.05)*g**.4,1.375,0) for s in(1,-1)]
    def br(s,i):
        q_=brazos[i]; a,b=q_ if isinstance(q_,tuple) else (q_,0.); hx,hy,hz=.165*(.92 if mujer else 1.05)*g**.4,1.375,0
        if isinstance(a,tuple): return E(s*a[0],a[1],a[2]),E(s*b[0],b[1],b[2])
        return E(s*(hx+.06+a*.6),1.12,b),E(s*(hx+.05+a),.88,b+.07)
    cm=[br(1,0),br(-1,1)]; ca=[E(s*.085,.90,0) for s in(1,-1)]; ro=[E(s*.095,.49,.03+s*paso*.5) for s in(1,-1)]; to=[E(s*.095,.075,-.01+s*paso) for s in(1,-1)]
    def cuerpo(p,gr=0.):
        d=caps(p,E(0,.98,.0),E(0,1.27,.0),.130*e*g+gr,.142*e*g**.6+gr); q=p*V(1.,1.,1.18); d=u(caps(q,E(0,.98,.0),E(0,1.28,.0),.128*e*g+gr,.140*e*g**.6+gr),caps(p,ho[0],ho[1],.062*e+gr),.06)
        if g>1.15: d=u(d,elip(p,E(0,1.08,.07*g),(.155*e*g,.17*e,.13*e*g)),.05)
        if mujer: d=u(d,elip(esp(p),E(.062,1.265,.085),(.058*e,.056*e,.052*e)),.03)
        return d
    man=lambda p,h,gr=.0:np.minimum.reduce([u(caps(p,ho[i],tuple(V(*ho[i])+(V(*cm[i][0])-V(*ho[i]))*F(min(1,h*2))),.050*e+gr,.042*e+gr),caps(p,cm[i][0],tuple(V(*cm[i][0])+(V(*cm[i][1])-V(*cm[i][0]))*F(max(0,h*2-1))),.042*e+gr,.036*e+gr) if h>.5 else caps(p,ho[i],ho[i],.05*e),.02) for i in(0,1)])
    L.append((lambda p:u(cuerpo(p),man(p,manga,.006),.03),torso)); L.append((lambda p:np.minimum(np.minimum.reduce([u(caps(p,ho[i],cm[i][0],.036*e,.032*e),u(caps(p,cm[i][0],cm[i][1],.032*e,.026*e),elip(p,tuple(V(*cm[i][1])),(.034*e,.040*e,.034*e)),.015),.015) for i in(0,1)]),caps(p,E(0,1.40,0),E(0,1.52,.01),.046*e)),piel))
    L.append((lambda p:np.minimum.reduce([caps(p,ca[i],ro[i],.080*e*g**.5,.056*e) if falda is None else 9.+0*p[...,0] for i in(0,1)]+[caps(p,ro[i],to[i],.056*e if falda is None else .040*e,.046*e if falda is None else .030*e) for i in(0,1)]+([u(caps(p,ca[0],ca[1],.098*e*g),caps(p,E(0,.98,0),E(0,.98,0),.125*e*g),.05)] if falda is None else [])),pant if falda is None else piel))
    L.append((lambda p:np.minimum.reduce([u(caps(p,tuple(V(*to[i])+V(0,-.02,-.02)),tuple(V(*to[i])+V(0,-.032,.12)*F(e)),.042*e,.034*e),caps(p,to[i],tuple(V(*to[i])+V(0,.03,0)),.045*e),.02) for i in(0,1)]),zap))
    if falda is not None:
        def fal(p): y=p[...,1]/e; h0,h1=1.02,1.02-faldon; r=.128*g+(.12+.20*faldon)*np.clip((h0-y)/faldon,0,1); a=np.arctan2(p[...,0],p[...,2]); q=np.sqrt(p[...,0]**2+(p[...,2]*1.12)**2)/e-r-.010*np.sin(a*9)*np.clip((h0-y)/faldon,0,1); return np.maximum(q,np.maximum(y-h0,h1-y))*e*.62
        L.append((fal,falda))
    if abrigo is not None:
        la=abrigo[1]
        def abr(p): y=p[...,1]/e; r=.150*g+.10*np.clip((1.05-y)/.5,0,1); q=np.sqrt(p[...,0]**2+(p[...,2]*1.10)**2)/e-r; d=np.maximum(q,np.maximum(y-1.05,(1.02-la)-y))*e*.7; d=np.minimum(d,u(cuerpo(p,.020),man(p,1.,.014),.03)); return np.maximum(d,np.where(p[...,2]>0,.022+.05*np.clip(1.0-y,0,1)-np.abs(p[...,0]),-1.)*.7)
        L.append((abr,abrigo[0]))
    if delantal is not None: L.append((lambda p:np.maximum(np.maximum(np.minimum(cuerpo(p,.016),(np.sqrt(p[...,0]**2+(p[...,2]*1.1)**2)/e-(.150*g+.16*np.clip((1.02-p[...,1]/e)/.5,0,1)))*e*.6),np.abs(p[...,0])-.125*e*g),np.maximum(np.maximum(p[...,1]-1.24*e,.58*e-p[...,1]),.02-p[...,2])),delantal))
    q0=lambda p:p-CB; cab=lambda p:u(elip(p,tuple(CB),(.088*e,.112*e,.098*e)),elip(p,tuple(CB+V(0,-.008,.096)*F(e)),(.013,.016,.016)),.012); L.append((lambda p:np.minimum(cab(p),elip(esp(p),(.090*e,CB[1]-.002,CB[2]-.004),(.012,.024,.018))),lambda p,n:cara_t(p,n,CB,piel,pelo,barba,gafas)))
    def pel(p):
        q=q0(p); d=elip(p,tuple(CB+V(0,.018,-.014)*F(e)),(.100*e,.112*e,.106*e)); d=np.maximum(d,-(elip(p,tuple(CB+V(0,-.045,.075)*F(e)),(.088*e,.095*e,.085*e))))
        if peinado=='corto': d=np.maximum(d,-.035*e-q[...,1])
        if peinado=='melena': d=np.maximum(u(d,elip(p,tuple(CB+V(0,-.085,-.045)*F(e)),(.105*e,.13*e,.065*e)),.03),-(elip(p,tuple(CB+V(0,-.045,.075)*F(e)),(.080*e,.12*e,.085*e))))
        if peinado=='moño': d=np.minimum(np.maximum(d,-.045*e-q[...,1]),elip(p,tuple(CB+V(0,.075,-.105)*F(e)),(.050*e,.046*e,.046*e)))
        if peinado=='coleta': d=np.minimum(np.maximum(d,-.045*e-q[...,1]),cadena(p,[(0,CB[1]+.05,CB[2]-.10,.03),(0,CB[1]+.02,CB[2]-.17,.036),(0,CB[1]-.12,CB[2]-.17,.022),(0,CB[1]-.20,CB[2]-.15,.004)],.02))
        if peinado=='rizos': d=np.maximum(elip(p,tuple(CB+V(0,.03,-.02)*F(e)),(.130*e,.135*e,.130*e))+.012*np.sin(p[...,0]*90)*np.sin(p[...,1]*90)*np.sin(p[...,2]*90),-(elip(p,tuple(CB+V(0,-.045,.085)*F(e)),(.086*e,.098*e,.085*e))))
        if peinado=='calvo': d=np.maximum(np.maximum(d,q[...,1]-.012*e),-.045*e-q[...,1])
        return d*.8
    L.append((pel,pelo))
    if som:
        def so(p):
            q=q0(p)/F(e); x,y,z=q[...,0],q[...,1],q[...,2]; r=np.sqrt(x*x+z*z)
            if som=='paja': d=np.minimum(np.maximum(r-.19,np.abs(y-.060+.35*np.maximum(r-.10,0))-.007),np.maximum(elip(q,(0,.06,0),(.104,.075,.110)),.05-y))
            elif som=='bombin': d=np.minimum(np.maximum(r-.145,np.abs(y-.060-.30*np.maximum(np.abs(x)-.09,0))-.007),np.maximum(elip(q,(0,.06,0),(.102,.095,.108)),.05-y))
            elif som=='gorra': d=np.minimum(np.maximum(elip(q,(0,.055,-.005),(.108,.070,.118)),.045-y),np.maximum(np.maximum(np.hypot(x,z-.07)-.085,np.abs(y-.052+.2*np.maximum(z-.1,0))-.006),.07-z))
            elif som=='bruja': t=np.clip((y-.05)/.40,0,1); d=np.minimum(np.maximum(r-.235,np.abs(y-.062+.10*np.maximum(r-.12,0)+.02*np.sin(np.arctan2(x,z)*2))-.008),np.maximum(np.hypot(x-.05*t**2*2,z+.10*t**2)-(.106*(1-t)+.010),np.maximum(.05-y,y-.45))*.8)
            elif som=='pañuelo': d=np.maximum(np.maximum(elip(q,(0,.008,-.016),(.112,.128,.116)),-elip(q,(0,-.03,.095),(.080,.098,.09))),-.14-y)
            elif som=='chistera': d=np.minimum(np.maximum(r-.145,np.abs(y-.060)-.007),np.maximum(r-.095-.02*np.clip(y-.1,0,1),np.maximum(.05-y,y-.27)))
            return d*F(e)*.9
        L.append((so,csom))
    for f,c in extra: L.append(((lambda f:lambda p:f(p/F(e))*F(e))(f),c))
    return L
