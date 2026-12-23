#!/usr/bin/env python3
"""Todo lo que va bajo techo: la fábrica y las piscinas subterráneas. Cada sala se hace a lo largo de la carretera."""
from malla import *
HOR=C(176,172,164); HOS=C(128,126,122); HON=C(74,73,72); MBL=C(236,232,224); MVE=C(66,104,92); MNE=C(44,46,50); TRA=C(222,205,176); TRO=C(196,172,138); AGU=C(70,150,152); MET=C(92,96,100); AMA=C(230,172,30); ROJ=C(150,36,26); OXI=C(140,84,54)
FRIA=V(.86,.95,1.05); CALI=V(1.10,.95,.74); BLA=V(1,.99,.95); LROJ=V(1.0,.10,.05); LAZU=V(.30,.62,1.0); LAMB=V(1.0,.55,.16)
HN=100.          # código de textura (U2.x) dentro de cada material
LIMI=[];DUROS=[];AGUAS=[];SUELOS=[]          # límites [s0,s1,izq,der] · columnas [x,z,r] · agua [s0,s1,l0,l1,hondo] · suelos [s0,s1,l0,l1,dy]
def lim(s0,s1,i,d): LIMI.append((s0,s1,i,d))
def duro(s,l,r): p=W(s,l); DUROS.append((p[0],p[2],r))
def piso(s0,s1,est,wl=12.6,wr=12.6,ds=3.4):
    """calzada: material firme con U = (s, l); est = estilo"""
    tira('in','firme',s0,s1,-wr,.0,wl,.0,HOS if est<4 else MBL*.9,ds,2.6,(0,1),uv0=-wr,U2=(est,0))
def suelo(s0,s1,l0,l1,A,mat='hormigon',y=0.,cod=0,dl=3.5,ds=3.5): tira('in',mat,s0,s1,l0,y,l1,y,A,ds,dl,(0,1),uv0=l0,U2=(cod,0))
def pared(s0,s1,l,y0,y1,A,mat='hormigon',cod=0,ds=3.5,dl=3.5,E=None): tira('in',mat,s0,s1,l,y0,l,y1,A,ds,dl,(-np.sign(l),0),uv0=0,U2=(cod,0),E=E)
def techo(s0,s1,l0,l1,y,A,mat='hormigon',cod=0,ds=3.5,dl=3.5): tira('in',mat,s0,s1,l0,y,l1,y,A,ds,dl,(0,-1),uv0=l0,U2=(cod,0))
def testero(s,wl,wr,hc,mira,hl=14.6,hr=14.6,hh=9.5,A=HOR,mat='hormigon',cod=0,y0=0.,t=3.5):
    """pared de fondo con su hueco para la carretera; mira = +1 si se ve viniendo hacia ella (mira hacia atrás)"""
    _,tg,_,_=fr(s); n=V(-tg[0]*mira,0,-tg[1]*mira); gr=('in',trozo(s-mira*.5)); q=lambda a,b,ya,yb: quad(gr,mat,W(s,a,ya),W(s,b,ya),W(s,b,yb),W(s,a,yb),A,n,t,uv=(a,ya),U2=(cod,0))
    if wl>hl: q(hl,wl,y0,hc)
    if wr>hr: q(-wr,-hr,y0,hc)
    if hc>hh: q(-hr,hl,hh,hc)
def lucerna(s,l,y,ts,tl,lum,col=FRIA,hondo=1.6,A=HOR,haz=0.,suelo_=0.,cal=False):
    """claraboya hundida en el techo: cuatro paredes y el cristal que brilla; haz = rayo de luz que se ve"""
    p,tg,iz,yr=fr(s); T=V(tg[0],0,tg[1])*ts/2; Z=V(iz[0],0,iz[1])*tl/2; c=W(s,l,y); gr=('in',trozo(s)); Y=V(0,hondo,0); K=[c-T-Z,c+T-Z,c+T+Z,c-T+Z]
    quad(gr,'luz',*[k+Y for k in K],V(.6,.6,.6),(0,-1,0),6,E=np.asarray(col)*lum)
    for i in range(4): a,b=K[i],K[(i+1)%4]; m=(a+b)/2; quad(gr,'hormigon',a,b,b+Y,a+Y,A,c-m,3.,uv=(0,0))
    if haz>0:
        h=y-suelo_; D_=V(tg[0],0,tg[1])*h*.10
        for a,b in((0,1),(1,2),(2,3),(3,0)):
            P=np.array([[K[a],K[b]],[c+(K[a]-c)*1.28-V(0,h,0)+D_,c+(K[b]-c)*1.28-V(0,h,0)+D_]]); m=(K[a]+K[b])/2-c; rejilla(('haz',trozo(s)),'haz',P,V(0,0,0),np.array([[[0,0],[1,0]],[[0,1],[1,1]]],float),m,E=np.asarray(col)*haz,cap=1)
def hueco_techo(s0,s1,l0,l1,y,huecos,A,cod=0,dl=3.5,mat='hormigon'):
    """techo plano con agujeros rectangulares [(sa,sb,la,lb)] que no se solapan en s salvo que coincidan"""
    cs=sorted({s0,s1}|{q for h in huecos for q in h[:2] if s0<q<s1}); 
    for a,b in zip(cs[:-1],cs[1:]):
        hs=sorted([(h[2],h[3]) for h in huecos if h[0]<=a+1e-6 and h[1]>=b-1e-6]); x=l0
        for u,v in hs:
            if u>x+1e-6: techo(a,b,x,u,y,A,mat,cod,dl=dl)
            x=max(x,v)
        if x<l1-1e-6: techo(a,b,x,l1,y,A,mat,cod,dl=dl)
def agua(s0,s1,l0,l1,y=-.45,hondo=1.6,cod=0,ds=3.5,A=AGU,borde=True,AB=TRA,mb='travertino'):
    tira('in','agua',s0,s1,l0,y,l1,y,A,ds,3.5,(0,1),uv0=l0,U2=(cod,0)); AGUAS.append((s0,s1,min(l0,l1),max(l0,l1),hondo*.45))
    if borde:
        for l,h in((l0,1),(l1,-1)): tira('in',mb,s0,s1,l,y-.25,l,0,AB,ds,3.5,(h,0))
def tunel(s0,s1,wl=14.6,wr=14.6,h=9.5,est=3,A=HOS,cost=True,luz=LAMB,lum=5.,cada=20.,costilla=10.):
    """paso entre salas: cajón con costillas y una línea de luz a media altura"""
    piso(s0,s1,est); suelo(s0,s1,12.6,wl,A); suelo(s0,s1,-wr,-12.6,A); pared(s0,s1,wl,0,h,A); pared(s0,s1,-wr,0,h,A); techo(s0,s1,-wr,wl,h,A)
    for s in np.arange(s0+costilla/2,s1,costilla):
        for l in(wl-.35,-wr+.35): caja(s,l,0,1.1,.7,h,A,sin='ra'+('i' if l>0 else 'd'))
        caja(s,(wl-wr)/2,h-.8,1.1,wl+wr,.8,A,sin='rid')
    for s in np.arange(s0+cada/2,s1,cada):
        caja(s,(wl-wr)/2,h-.95,.7,9,.12,V(.3,.3,.3),'luz',E=luz*lum*2.2,sin='rifdt',t=9)
        for l in(wl-.12,-wr+.12): caja(s,l,3.1,3.2,.2,.35,V(.3,.3,.3),'luz',E=luz*lum*1.6,sin='i' if l>0 else 'd',t=4)
    lim(s0,s1,wl-1.1,-wr+1.1)
# ================================================================= la fábrica
def turbinas():
    s0,s1=M['turbinas']; w=36.; h=46.; piso(s0,s1,3); testero(s0,w,w,h,-1,17,17,27); testero(s1,w,w,h,1,17,17,27)
    for sg in(1,-1):
        suelo(s0,s1,sg*12.6,sg*w,HOS); pared(s0,s1,sg*w,0,27,HOR); pared(s0,s1,sg*w,27,30,HOR); pared(s0,s1,sg*w,42,h,HOR)
        # ventanas altas: rajas de luz fría entre machones
        for s in np.arange(s0,s1,12.5): caja(s+1.6,sg*(w-.6),30,3.2,1.2,12,HOR,sin='ra'+('i' if sg>0 else 'd')); tira('in','luz',s+3.2,min(s+12.5,s1),sg*(w+.9),30,sg*(w+.9),42,V(.5,.5,.5),6,6,(-sg,0),E=FRIA*(5.2 if sg>0 else 2.2)); 
        tira('in','hormigon',s0,s1,sg*w,30,sg*(w+.9),30,HOR,6,6,(0,1)); tira('in','hormigon',s0,s1,sg*w,42,sg*(w+.9),42,HOR,6,6,(0,-1))
        # pilares colosales y la viga carril de la grúa
        for s in np.arange(s0+12.5,s1,25.): caja(s,sg*19.5,0,4.2,3.2,h,HOR,sin='ra'); caja(s,sg*19.5,0,5.4,4.4,1.6,HOS,sin='a'); duro(s,sg*19.5,2.6)
        tira('in','hormigon',s0,s1,sg*17.6,30,sg*17.6,33,HOR,4,4,(-sg,0)); tira('in','hormigon',s0,s1,sg*21.4,30,sg*21.4,33,HOR,4,4,(sg,0)); tira('in','hormigon',s0,s1,sg*17.6,30,sg*21.4,30,HOR,4,4,(0,-1)); tira('in','hormigon',s0,s1,sg*17.6,33,sg*21.4,33,HOR,4,4,(0,1))
        # turbogeneradores: tambores tumbados con aros, tapa abombada y su zócalo
        for s in np.arange(s0+37.5,s1-12,50.):
            c=W(s,sg*28.5,6.2); _,tg,_,_=fr(s); T=V(tg[0],0,tg[1]); gr=('in',trozo(s)); L=8.6; pf=[(-L-2.6,.4),(-L-2.2,2.4),(-L-1,4.2),(-L,4.7),(-L,5.3),(-L+1.2,5.3),(-L+1.2,4.7),(-3.4,4.7),(-3.4,5.4),(-2.2,5.4),(-2.2,4.7),(2.2,4.7),(2.2,5.4),(3.4,5.4),(3.4,4.7),(L-1.2,4.7),(L-1.2,5.3),(L,5.3),(L,4.7),(L+1,4.2),(L+2.2,2.4),(L+2.6,.4)]
            q=np.array(pf); an=np.linspace(0,math.tau,21); u=V(tg[1],0,-tg[0]); P=c+T*q[:,0][:,None,None]+(u*np.cos(an)[:,None]+V(0,1,0)*np.sin(an)[:,None])[None]*q[:,1][:,None,None]; hh=(u*np.cos(an)[:,None]+V(0,1,0)*np.sin(an)[:,None])[None]+T*np.where(np.abs(q[:,0])>L,np.sign(q[:,0]),0)[:,None,None]
            rejilla(gr,'metal',P,MET*1.15,np.stack([q[:,0][:,None]*np.ones(21),an*5*np.ones((len(q),1))],-1),hh,U2=(1,0)); caja(s,sg*28.5,0,21,7.5,2.6,HOS,sin='a'); caja(s,sg*28.5,2.6,3,9,3,HOS,sin='a')
            for q2 in(-6,6): caja(s+q2,sg*23.6,1.1,.7,.25,.45,V(.2,.2,.2),'luz',E=LROJ*7,sin='',t=9)
            tubo([W(s,sg*28.5,11.4),W(s,sg*28.5,16),W(s,sg*30.5,19),W(s,sg*35.8,19)],.9,8,OXI,'metal',gr,U2=(1,0))
    # techo: vigas de canto y claraboyas en hilera
    hs=[(s-3,s+3,-6,6) for s in np.arange(s0+25,s1,25.)]; hueco_techo(s0,s1,-w,w,h,hs,HOS)
    for k,s in enumerate(np.arange(s0+25,s1,25.)): lucerna(s,0,h,6,12,3.6,FRIA,2.2,haz=.10 if k%2==0 else 0)
    for s in np.arange(s0+12.5,s1,12.5): caja(s,0,h-3,1.4,w*2,3,HOS,sin='rid',t=5)
    # puente grúa parado
    for ds in(-2.4,2.4): caja(s0+232+ds,0,33.2,1.4,39,2.4,AMA*.8,'metal',t=5,U2=(2,0))
    caja(s0+232,7,30.6,5,4,2.6,AMA*.8,'metal',U2=(2,0)); tubo([W(s0+232,7,30.6),W(s0+232,7,16.5)],.16,5,HON,'metal',('in',trozo(s0+232)),U2=(1,0)); caja(s0+232,7,14.6,2.4,1.4,2,HON,'metal')
    lim(s0,s1,w-1,-w+1)
def silos():
    s0,s1=M['silos']; w=50.; h=74.; piso(s0,s1,3); testero(s0,w,w,h,-1,17,17,27); testero(s1,w,w,h,1,14.6,14.6,13)
    for sg in(1,-1):
        suelo(s0,s1,sg*12.6,sg*w,HOS); 
        for a in np.arange(s0,s1,20.):
            b=min(a+20,s1); pared(a,b,sg*w,0,h,HOR,ds=5,dl=5)
            caja(a+1,sg*(w-1.2),0,2,2.4,h,HOR,sin='a'+('i' if sg>0 else 'd'),t=6)
            for y in(22.,38.,54.): caja(a+11,sg*(w-.15),y,6,.3,5,V(.02,.02,.02),'luz',E=(LAMB*.9 if (int(a)//20+int(y))%3==0 else V(.01,.012,.015)),sin='ra'+('i' if sg>0 else 'd'),t=9)
        for k,s in enumerate(np.arange(s0+34,s1-20,40.)):
            c=W(s,sg*31.,0); torno(c,[(9.4,0),(9.4,6),(8.8,6),(8.8,48),(9.3,48),(9.3,50),(8.2,51.5),(2.4,56),(2.4,59),(.1,59.4)],22,HOR,gr=('in',trozo(s)),t=5.5,U2=(1,0)); duro(s,sg*31.,9.5)
            for y in(16.,27.,38.): torno(c,[(9.0,y),(9.3,y),(9.3,y+.8),(9.0,y+.8)],22,OXI,'metal',('in',trozo(s)),U2=(1,0))
    for k,(s,y) in enumerate(((s0+54,24.),(s0+134,40.),(s0+214,20.))):          # pasarelas y cintas de un lado a otro
        caja(s,0,y,6,w*2,5.5,HOR if k!=1 else OXI,'hormigon' if k!=1 else 'metal',sin='id',t=5)
        for l in np.arange(-w+6,w-4,9.): caja(s,l,y+2,6.1,4,1.8,V(.05,.05,.05),'luz',E=LAMB*1.8,sin='raid',t=9)
    for a in np.arange(s0,s1,20.): tira('fuera','hormigon',a,min(a+20,s1),50,h,58,h,HOR,6,6,(0,1)); tira('fuera','hormigon',a,min(a+20,s1),-58,h,-50,h,HOR,6,6,(0,1))
    lim(s0,s1,w-2.6,-w+2.6)
def prensas():
    s0,s1=M['prensas']; w=17.; h=13.; piso(s0,s1,3); testero(s0,w,w,h,-1,14.6,14.6,9.5); testero(s1,w,w,h,1,14.6,14.6,9.5)
    for sg in(1,-1):
        suelo(s0,s1,sg*12.6,sg*w,HOS); pared(s0,s1,sg*w,0,h,HOS)
        for s in np.arange(s0+5,s1,10.): caja(s,sg*(w-1),0,1.6,2,h,HOS,sin='ra'+('i' if sg>0 else 'd'))
        for k,s in enumerate(np.arange(s0+10,s1-4,10.)):
            if k%2==0: caja(s,sg*(w-.9),4.6,.9,.3,.5,V(.2,.2,.2),'luz',E=LROJ*9,sin='i' if sg>0 else 'd',t=9)
            if k%3==1:          # prensa: bancada, cabezal y vástagos
                caja(s,sg*(w-1.6),0,5.2,2.8,2.4,MET,'metal',sin='a',U2=(1,0)); caja(s,sg*(w-1.6),7.2,5.2,2.8,3,MET,'metal',sin='',U2=(1,0))
                for q in(-1.6,1.6): tubo([W(s+q,sg*(w-1.6),2.4),W(s+q,sg*(w-1.6),7.2)],.38,8,CRO,'metal',('in',trozo(s)),U2=(1,0))
                duro(s,sg*(w-1.6),1.9)
        for y,r in((10.6,.45),(11.5,.3)):
            for sg_ in cortes(s0,s1,10.): tubo([W(q,sg*(w-3.0),y) for q in sg_],r,7,OXI if r>.4 else MET,'metal',('in',trozo(sg_.mean())),U2=(1,0))
    techo(s0,s1,-w,w,h,HON)
    for s in np.arange(s0+5,s1,10.): caja(s,0,h-1.5,1.6,w*2-4,1.5,HOS,sin='rid')
    for k,s in enumerate(np.arange(s0+15,s1,20.)): caja(s,0,h-1.9,.5,7,.3,V(.3,.3,.3),'luz',E=(LAMB*1.6+LROJ)*4.2,sin='',t=9)
    lim(s0,s1,w-3.2,-w+3.2)
CRO=C(190,194,198)
def hueco_arco(c,RR,ini,fin,a1,d,li,lf):
    """el cilindro de la sala no puede cortar los túneles de entrada y salida: dónde empieza y acaba el arco sin carretera"""
    dist=lambda s,l:np.hypot(*(W(s,l)[[0,2]]-c)); g=lambda s,l:math.atan2(*(W(s,l)[[0,2]]-c)); se=fin
    while dist(se,lf)<RR: se+=1.
    sb=ini
    while dist(sb,li)<RR: sb-=1.
    sg=np.sign(d); n=lambda x:(x+math.pi)%math.tau-math.pi; e1=n(g(se,lf)-a1)*sg; a0=a1-d; e2=n(a0-g(sb,li))*sg; b0=a1+e1*sg; b1=a1+(math.tau-abs(d)-e2)*sg; print('arco libre',round(e1,2),round(e2,2),'s',sb,se); return b0,b1,sb,se
def pozo():
    """la carretera baja abrazada a la pared de un pozo inmenso; a la derecha, el vacío"""
    s0,s1=M['pozo']; ini=s0+28; fin=s1-24; sm=np.linspace(s0+80,s1-80,40); p,tg,iz,yr=fr(sm); k=np.abs(np.interp(sm,SS,CU)).mean(); R=1/k; c=(p-iz*R).mean(0); y0=float(fr(s0)[3]); ytop=y0+58; ybot=y0-112; gr=lambda s:('in',trozo(s)); RP=R+15.
    global POZO; POZO=(c[0],c[1],R,ytop,ybot)
    print('pozo radio',R,'centro',c)
    # calzada, arcén y pretil
    piso(s0,s1,3); suelo(s0,s1,12.6,15,HOS)
    tira('in','hormigon',ini,fin,-13.6,0,-13.6,1.15,HOR,4,4,(1,0)); tira('in','hormigon',ini,fin,-13.6,1.15,-14.4,1.15,HOR,4,4,(0,1)); tira('in','hormigon',ini,fin,-14.4,1.15,-14.4,-3.2,HOR,4,4,(-1,0)); suelo(s0,s1,-13.6,-12.6,HOS); tira('in','hormigon',ini,fin,-14.4,-3.2,10,-3.2,HOS,5,5,(0,-1)); 
    for a in cortes(ini,fin,12.)[:]:
        for s in a[:-1]: caja(s+3,-13.62,.55,.8,.08,.22,V(.3,.3,.3),'luz',E=LAMB*6,sin='idrat'.replace('i',''),t=9)
    # anillo entero del pozo: pared, cornisas y huecos; por donde pasa la carretera, la pared es la suya
    an=lambda s:math.atan2(fr(s)[0][0]-c[0],fr(s)[0][1]-c[1]); a0,a1=an(ini),an(fin); d=(a1-a0+math.pi)%math.tau-math.pi; print('ángulos',a0,a1,d); b0,b1,sb,se=hueco_arco(c,RP,ini,fin,a1,d,-17.6,-15.3); lad=int(abs(b1-b0)*RP/7)+1
    for u,v,l in((sb,ini+3,-17.6),(fin-3,se,-15.3)):          # paredes rectas que tapan los túneles por el lado del pozo
        for a in cortes(u,v,6.): tira('in','hormigon',a[0],a[-1],l,lambda s:ybot-fr(s)[3],l,lambda s:ytop-fr(s)[3],HOS,6,8,(-1,0))

    gz=('in',trozo((s0+s1)/2))
    torno((c[0],0,c[1]),[(RP,ybot),(RP,ytop)],lad,HOS,gr=gz,t=7,a0=min(b0,b1),a1=max(b0,b1),dentro=True)
    q0,q1=min(a0,a1),max(a0,a1); la2=int((q1-q0)*RP/7)+1
    for a in cortes(ini,fin,5.): 
        tira('in','hormigon',a[0],a[-1],15,0,15,lambda s:ytop-fr(s)[3],HOR,5,6,(-1,0)); tira('in','hormigon',a[0],a[-1],10,-3.2,10,lambda s:ybot-fr(s)[3],HOS,6,8,(-1,0))
    for y in np.arange(ybot+10,ytop-6,14.):          # cornisas con su línea de luz
        for A0,A1,L_ in((min(b0,b1),max(b0,b1),lad),):
            torno((c[0],0,c[1]),[(RP,y),(RP-3.2,y),(RP-3.2,y+1.3),(RP,y+1.3)],L_//2+1,HOR,gr=gz,t=9,a0=A0,a1=A1,dentro=True)
        for j in range(22):
            a=min(b0,b1)+(abs(b1-b0))*(j+.5)/22; ca=c+V(math.sin(a),math.cos(a))*(RP-.2); u=V(math.cos(a),0,-math.sin(a)); o=V(ca[0],y+4,ca[1]); on=(j*7+int(y))%5<2
            quad(gz,'luz',o-u*2.2,o+u*2.2,o+u*2.2+V(0,5,0),o-u*2.2+V(0,5,0),V(.02,.02,.02),V(-math.sin(a),0,-math.cos(a)),9,E=LAMB*2.4 if on else V(.012,.014,.018))
    # agua abajo, cúpula plana arriba con su ojo de luz
    disco((c[0],ybot+6,c[1]),0,RP,48,AGU*.6,'agua',gz,True,14,U2=(1,0)); torno((c[0],0,c[1]),[(RP,ytop),(RP*.7,ytop+16),(48,ytop+26)],60,HOS,gr=gz,t=12,dentro=True); torno((c[0],0,c[1]),[(48,ytop+26),(48,ytop+34)],60,HOR,gr=gz,t=9,dentro=True); disco((c[0],ytop+34,c[1]),0,48,40,V(.5,.5,.5),'luz',gz,False,16,E=FRIA*17)
    torno((c[0],ybot+6,c[1]),[(52,0),(47,ytop+34-ybot-6)],28,V(0,0,0),'haz',('haz',trozo((s0+s1)/2)),t=400,E=FRIA*.055,cap=1)
    # embocaduras
    for s,m in((ini,-1),(fin,1)):
        for l,t in((15.6,3.),(-16.5,5.)): caja(s-m*2,l,-14,8,t if l<0 else 1.6,ytop-fr(s)[3]+14,HOR,t=6,sin='a')
        _,t2,_,_=fr(s); quad(gr(s-m),'hormigon',W(s,-14.4,9.5),W(s,15,9.5),W(s,15,ytop-fr(s)[3]),W(s,-14.4,ytop-fr(s)[3]),HOR,V(-t2[0]*m,0,-t2[1]*m),6)
    tunel(s0,ini,est=3,A=HOR,lum=9); tunel(fin,s1,est=3,A=HOR,lum=9); LIMI[:]=[q for q in LIMI if not(abs(q[0]-ini)<1)]; lim(ini,fin,14.0,-13.4)
# ================================================================= las piscinas
def vestibulo():
    s0,s1=M['vestibulo']; w=37.; h=11.5; piso(s0,s1,4); testero(s0,w,w,h,-1,A=TRA,mat='travertino'); testero(s1,w,w,h,1,A=TRA,mat='travertino'); n=int((s1-s0)//16); paso=(s1-s0)/n; hs=[]
    for sg in(1,-1):
        suelo(s0,s1,sg*12.6,sg*18.5,TRA,'travertino'); agua(s0+6,s1-6,sg*18.5,sg*29,-.35,1.2); suelo(s0,s0+6,sg*18.5,sg*29,TRA,'travertino'); suelo(s1-6,s1,sg*18.5,sg*29,TRA,'travertino'); suelo(s0,s1,sg*29,sg*w,TRA,'travertino'); pared(s0,s1,sg*w,0,h,TRA,'travertino')
        for k in range(n+1):
            s=s0+k*paso
            if 0<k<n:
                caja(s,sg*16.,0,2.4,2.4,h,TRA,'travertino',sin='ra'); duro(s,sg*16.,1.7); caja(s,sg*31.5,0,2.4,2.4,h,TRA,'travertino',sin='ra'); duro(s,sg*31.5,1.7)
            if k<n:
                q=s+paso/2; hs.append((q-3.6,q+3.6,sg*23.75-3.6,sg*23.75+3.6)); lucerna(q,sg*23.75,h,7.2,7.2,4.2,BLA,2.4,TRA,haz=.085,suelo_=-.35)
                caja(q,sg*(w-.35),2.2,5.5,.7,5.6,TRO,'travertino',sin='r'+('i' if sg>0 else 'd'),t=4)
    for k in range(n): q=s0+(k+.5)*paso; hs.append((q-1.6,q+1.6,-7,7)); lucerna(q,0,h,3.2,14,2.0,BLA,2.0,TRA)
    hueco_techo(s0,s1,-w,w,h,hs,TRA*.92,mat='hormigon'); lim(s0,s1,w-1,-w+1)
def hipostila():
    """bosque de columnas saliendo del agua; la carretera es un pantalán a ras"""
    s0,s1=M['hipostila']; w=72.; h=23.; piso(s0,s1,4); testero(s0,w,w,h,-1); testero(s1,w,w,h,1); n=int((s1-s0)//20); paso=(s1-s0)/n; hs=[]
    for sg in(1,-1):
        suelo(s0,s1,sg*12.6,sg*13.6,HOR); agua(s0,s1,sg*13.6,sg*w,-.45,2.4,cod=1,AB=HOR,mb='hormigon'); pared(s0,s1,sg*w,-.45,h,HOS,ds=5,dl=5)
        for k in range(n):
            q=s0+(k+.5)*paso
            for j,l in enumerate((19.,38.,57.)):
                c=W(q,sg*l,-.6); torno(c,[(2.5,0),(2.5,15.5),(2.9,18.2),(4.2,20.9),(6.8,22.6),(9.6,23.6)],20 if j<1 else 14,HOR,gr=('in',trozo(q)),t=3.4 if j<1 else 5,U2=(1,0)); duro(q,sg*l,2.7)
            for j,l in enumerate((28.5,47.5)):
                if (k+j)%2==0:
                    m=s0+(k+1)*paso
                    if m<s1-8: hs.append((m-4.4,m+4.4,sg*l-4.4,sg*l+4.4)); lucerna(m,sg*l,h,8.8,8.8,7.5,V(.92,1.02,1.04),3.2,HOR,haz=.13,suelo_=-.45)
    hueco_techo(s0,s1,-w,w,h,hs,HOS,dl=5); lim(s0,s1,w-1,-w+1)
def marmol():
    s0,s1=M['marmol']; w=28.; h=11.; piso(s0,s1,5); n=int((s1-s0)//13); paso=(s1-s0)/n; R=15.4; an=np.linspace(0,math.pi,15)
    for s,m in((s0,-1),(s1,1)): testero(s,w,w,h+R,m,A=MBL,mat='marmol')
    for sg in(1,-1):
        for i,(a,b) in enumerate(((12.6,14.4),)): suelo(s0,s1,sg*a,sg*b,MBL,'marmol')
        # gradas que bajan al agua
        agua(s0,s1,sg*17.4,sg*w,-.55,1.5,cod=2,A=AGU*1.15,borde=False); tira('in','marmol',s0,s1,sg*17.4,-.8,sg*17.4,-.36,MBL,3.5,3.5,(sg,0)); suelo(s0,s1,sg*15.9,sg*17.4,MBL,'marmol',-.36); tira('in','marmol',s0,s1,sg*15.9,-.36,sg*15.9,-.18,MBL,3.5,3.5,(sg,0)); suelo(s0,s1,sg*14.4,sg*15.9,MBL,'marmol',-.18); tira('in','marmol',s0,s1,sg*14.4,-.18,sg*14.4,0,MBL,3.5,3.5,(sg,0))
        # fondo: zócalo verde y pared clara
        pared(s0,s1,sg*w,-.6,3.2,MVE,'marmol',1); pared(s0,s1,sg*w,3.2,h+2,MBL,'marmol'); techo(s0,s1,sg*(R+1.6) if sg>0 else -w,w if sg>0 else -(R+1.6),h+2,MBL,'marmol') if False else None
        hs=[]
        for k in range(n):
            q=s0+(k+.5)*paso; hs.append((q-3.8,q+3.8,min(sg*20,sg*25.5),max(sg*20,sg*25.5))); lucerna(q,sg*22.75,h+2,7.6,5.5,6.6,CALI,2.,MBL,haz=.075,suelo_=-.55)
        hueco_techo(s0,s1,min(sg*(R+1.6),sg*w),max(sg*(R+1.6),sg*w),h+2,hs,MBL,mat='marmol')
        # arquería: pilares cuadrados y arco de medio punto entre ellos
        l=sg*(R+.8); hp=6.0; ra=(paso-2.2)/2
        for k in range(n+1):
            s=s0+k*paso; caja(min(max(s,s0+.55),s1-.55),l,-.4,2.2 if 0<k<n else 1.1,1.6,hp+.4,MBL,'marmol',sin='ra'); caja(min(max(s,s0+.55),s1-.55),l,hp-.5,2.6 if 0<k<n else 1.3,2.0,.5,MVE,'marmol',U2=(1,0),sin=''); duro(s,l,1.45)
            if k==n: continue
            c=s+paso/2; aa=np.linspace(math.pi,0,13); sx=c+ra*np.cos(aa); yy=hp+ra*np.sin(aa); tp=h+.0; gr=('in',trozo(c))
            for ll,hh in((l-.8,-1),(l+.8,1)):
                P=np.stack([W(sx,ll,yy),W(np.linspace(s+1.1,s+paso-1.1,13),ll,np.full(13,tp))],0); _,_,iz,_=fr(c); rejilla(gr,'marmol',P,MBL,np.stack([np.stack([sx,yy],-1),np.stack([np.linspace(s+1.1,s+paso-1.1,13),np.full(13,tp)],-1)],0),V(iz[0]*hh,0,iz[1]*hh))
                for a,b in((s-(1.1 if k else 0),s+1.1),(s+paso-1.1,s+paso)): quad(gr,'marmol',W(a,ll,hp),W(b,ll,hp),W(b,ll,tp),W(a,ll,tp),MBL,V(iz[0]*hh,0,iz[1]*hh),uv=(a,hp))
            P=np.stack([W(sx,l-.8,yy),W(sx,l+.8,yy)],0); rejilla(gr,'marmol',P,MBL,np.stack([np.stack([ra*aa,0*aa],-1),np.stack([ra*aa,0*aa+1.6],-1)],0),np.stack([V(0,-1,0)*np.ones((13,3))]*2)-0)
        tira('in','marmol',s0,s1,l-sg*.8,h,l+sg*.8,h,MBL,4,4,(0,1)); tira('in','marmol',s0,s1,l+sg*.8,h,l+sg*.8,h+2,MBL,4,4,(sg,0)); tira('in','marmol',s0,s1,l-sg*.8-sg*.35,h-.1,l-sg*.8-sg*.35,h+.5,MVE,4,4,(-sg,0),U2=(1,0)); tira('in','marmol',s0,s1,l-sg*.8,h-.1,l-sg*1.15,h-.1,MVE,4,4,(0,-1),U2=(1,0))
    # bóveda de cañón con arcos fajones y casetones, y rajas de luz arriba
    for a in cortes(s0,s1,3.3):
        for j in range(len(an)-1):
            if j in(6,7): continue
            x=R*np.cos(an);y=h+.3+R*.92*np.sin(an); tira('in','marmol',a[0],a[-1],x[j],y[j],x[j+1],y[j+1],MBL,3.3,4,(-math.cos((an[j]+an[j+1])/2),-math.sin((an[j]+an[j+1])/2)),uv0=j*3.4)
    x=R*np.cos(an);y=h+.3+R*.92*np.sin(an)
    for k in range(n):
        s=s0+(k+.5)*paso; a,b=s-paso/2,s+paso/2; tira('in','luz',s-3.6,s+3.6,x[6],y[6]+1.2,x[8],y[8]+1.2,V(.5,.5,.5),8,8,(0,-1),E=CALI*3.6)
        for u,v in((a,s-3.6),(s+3.6,b)): tira('in','marmol',u,v,x[6],y[6],x[7],y[7],MBL,4,4,(0,-1)); tira('in','marmol',u,v,x[7],y[7],x[8],y[8],MBL,4,4,(0,-1))
        for l_,hh in((x[6],-1),(x[8],1)): tira('in','marmol',s-3.6,s+3.6,l_,y[6],l_,y[6]+1.2,MBL,4,4,(hh*1.,0))
        for ss_ in(a,): # fajón
            Q=np.array([W(np.array([ss_-.7,ss_+.7]),x[j]*.965,h+.3+(y[j]-h-.3)*.965) for j in range(15)]); _,t2,_,_=fr(ss_); rejilla(('in',trozo(ss_)),'marmol',Q,MVE,np.stack([np.arange(15)[:,None]*3.4*np.ones(2),np.ones((15,1))*V(0,1.4)],-1),W(ss_,0,h)-Q,U2=(1,0))
            for d_ in(-.7,.7):
                Q=np.stack([W(ss_+d_,x*.965,h+.3+(y-h-.3)*.965),W(ss_+d_,x,y)],0); rejilla(('in',trozo(ss_)),'marmol',Q,MVE,np.stack([np.stack([np.arange(15)*3.4,np.zeros(15)],-1),np.stack([np.arange(15)*3.4,np.ones(15)*.5],-1)],0),V(t2[0],0,t2[1])*np.sign(d_),U2=(1,0))
    lim(s0,s1,w-1,-w+1)
def cisterna():
    """rotonda enorme con ojo de luz; la carretera la rodea con el agua a la izquierda"""
    s0,s1=M['cisterna']; ini=s0+34; fin=s1-34; sm=np.linspace(s0+120,s1-120,60); p,tg,iz,yr=fr(sm); R=1/np.abs(np.interp(sm,SS,CU)).mean(); c=(p+iz*R).mean(0); y0=float(fr(ini)[3]); ym=float(fr((s0+s1)/2)[3]); print('cisterna radio',R,'centro',c)
    piso(s0,s1,4); RE=R+20.; gz=('in',trozo((s0+s1)/2)); yb=ym; H_=34.
    global CIST; CIST=(c[0],c[1],R,ym)
    suelo(s0,s1,-20,-12.6,TRA,'travertino'); suelo(ini,fin,12.6,15,TRA,'travertino')
    for i in range(3): tira('in','travertino',ini,fin,15+i*1.6,-.2*i,15+i*1.6,-.2*(i+1),TRA,4,4,(1,0)); suelo(ini,fin,15+i*1.6,16.6+i*1.6,TRA,'travertino',-.2*(i+1))
    for s_ in((ini,fin),): AGUAS.append((ini,fin,19.8,110,.8))
    an=lambda s:math.atan2(fr(s)[0][0]-c[0],fr(s)[0][1]-c[1]); a0,a1=an(ini),an(fin); d=(a1-a0+math.pi)%math.tau-math.pi; d=d if abs(d)>.1 else d; b0,b1,sb,se=hueco_arco(c,RE,ini,fin,a1,d,15.3,15.3)
    for u,v,l in((sb,ini+3,15.3),(fin-3,se,15.3)):
        for a in cortes(u,v,6.): tira('in','travertino',a[0],a[-1],l,lambda s:yb-1.6-fr(s)[3],l,lambda s:yb+H_-fr(s)[3],TRA,6,6,(1,0))
    lo,hi=min(b0,b1),max(b0,b1); lad=int((hi-lo)*RE/8)+1; wy=yb-1.05
    # el agua: disco entero un poco por debajo; donde hay carretera queda debajo del borde
    disco((c[0],wy,c[1]),0,R-14,72,AGU,'agua',gz,True,10,U2=(3,0)); disco((c[0],wy,c[1]),R-14,RE-1,lad,AGU,'agua',gz,True,10,U2=(3,0),a0=lo,a1=hi)
    # pared: por la carretera, extruida; el resto, cilindro con pilastras y nichos
    for a in cortes(ini,fin,5.): tira('in','travertino',a[0],a[-1],-20,0,-20,H_,TRA,5,5,(1,0))
    torno((c[0],0,c[1]),[(RE,wy-1),(RE,yb+H_)],lad,TRA,'travertino',gz,t=6,a0=lo,a1=hi,dentro=True); torno((c[0],0,c[1]),[(RE-6,wy-1),(RE-6,yb),(RE,yb)],lad,TRA,'travertino',gz,t=6,a0=lo,a1=hi,dentro=True)
    n=30
    for j in range(n):
        a=lo+(hi-lo)*(j+.5)/n; q=c+V(math.sin(a),math.cos(a))*(RE-2.6); torno((q[0],yb,q[1]),[(1.9,0),(1.9,.8),(1.5,1.2),(1.35,H_-5),(1.7,H_-4),(2.3,H_-3),(2.3,H_-2.2)],12,TRA,'travertino',gz,t=6,U2=(1,0))
    for s in np.arange(ini+10,fin,20.):
        P=W(s,-17.6,0); torno(P,[(1.9,0),(1.9,.8),(1.5,1.2),(1.35,H_-5),(1.7,H_-4),(2.3,H_-3),(2.3,H_-2.2)],14,TRA,'travertino',('in',trozo(s)),t=4,U2=(1,0)); duro(s,-17.6,1.9)
        caja(s+10,-19.7,1.5,5,.5,9,TRO,'travertino',sin='da',t=5); caja(s+10,-19.35,8.5,3.4,.2,.5,V(.3,.3,.3),'luz',E=CALI*5,sin='d',t=9)
    ye=yb+H_; torno((c[0],0,c[1]),[(RE,ye-2.2),(RE-4.4,ye-2.2),(RE-4.4,ye+1.2),(RE-3.4,ye+1.2)],int(math.tau*RE/9),TRA,'travertino',gz,t=9,dentro=True)
    # cúpula de casetones hasta el ojo
    m=9; th=np.linspace(0,1,m+1); RO=40.; pr=[]
    for k in range(m+1): g=th[k]*math.pi*.5*.93; pr.append((RO+(RE-3.4-RO)*math.cos(g) if k<m else RO,ye+1.2+78*math.sin(g)))
    pf=[]
    for a,b in zip(pr[:-1],pr[1:]):
        a=np.array(a);b=np.array(b); nn=V(-(b-a)[1],(b-a)[0]); nn=nn/np.linalg.norm(nn); pf+= [tuple(a),tuple(a+(b-a)*.14),tuple(a+(b-a)*.15-nn*3.0),tuple(a+(b-a)*.99-nn*3.0)]
    pf.append(pr[-1]); torno((c[0],0,c[1]),pf,96,TRA*.96,'hormigon',gz,t=11,dentro=True)
    for j in range(24):          # nervios
        a=j*math.tau/24; u=V(math.cos(a),0,-math.sin(a)); q=np.array(pr); P=np.array([[V(c[0]+r*math.sin(a),y,c[1]+r*math.cos(a))+u*w for w in(-1.6,1.6)] for r,y in q]); rejilla(gz,'hormigon',P,TRA,np.stack([np.arange(m+1)[:,None]*12.*np.ones(2),np.ones((m+1,1))*V(0,3.2)],-1),V(c[0],ye,c[1])-P)
    yo=pr[-1][1]; torno((c[0],0,c[1]),[(RO,yo),(RO,yo+6)],60,TRA,gr=gz,t=9,dentro=True); disco((c[0],yo+6,c[1]),0,RO,48,V(.5,.5,.5),'luz',gz,False,16,E=V(1.0,.98,.92)*30)
    torno((c[0],wy,c[1]),[(46,0),(39.5,yo+6-wy)],36,V(0,0,0),'haz',('haz',trozo((s0+s1)/2)),t=600,E=V(1,.97,.9)*.075,cap=1)
    # islote con escalinata en el centro
    for i in range(7): torno((c[0],wy,c[1]),[(30-i*3.2,i*.7),(30-i*3.2,i*.7+.7),(30-(i+1)*3.2,i*.7+.7)],40,MBL,'marmol',gz,t=5)
    torno((c[0],wy+4.9,c[1]),[(3.6,0),(3.6,1),(2.6,1.6),(2.2,22),(2.8,23),(.05,27)],16,MBL,'marmol',gz,t=4)
    for s,m_ in((ini,-1),(fin,1)):
        _,t2,_,_=fr(s); n_=V(-t2[0]*m_,0,-t2[1]*m_); quad(('in',trozo(s-m_)),'travertino',W(s,-20,9.5),W(s,15.5,9.5),W(s,15.5,H_),W(s,-20,H_),TRA,n_,5); quad(('in',trozo(s-m_)),'travertino',W(s,-20,0),W(s,-14.6,0),W(s,-14.6,9.5),W(s,-20,9.5),TRA,n_,5); caja(s-m_*3,17.5,-1.4,10,5.5,H_+1.4,TRA,'travertino',t=5,sin='a')
    tunel(s0,ini,est=4,A=TRA*.85,luz=CALI,lum=3); tunel(fin,s1,est=4,A=TRA*.85,luz=CALI,lum=3); lim(ini,fin,60,-15.4)
def canal():
    """nave estrecha y altísima con agua a los lados, una raja de luz arriba y cascadas"""
    s0,s1=M['canal']; w=24.; h=60.; piso(s0,s1,4); testero(s0,w,w,h,-1); testero(s1,w,w,h,1)
    for sg in(1,-1):
        suelo(s0,s1,sg*12.6,sg*13.6,HOR); agua(s0,s1,sg*13.6,sg*w,-.45,2.,cod=1,AB=HOR,mb='hormigon'); pared(s0,s1,sg*w,-.45,h,HOR,ds=4.5,dl=4.5)
        for k,s in enumerate(np.arange(s0+50+(sg<0)*50,s1-30,100.)):          # cascadas que salen de una ranura
            caja(s,sg*(w-.6),30,16,1.2,3.2,HOS,sin='i' if sg>0 else 'd',t=5); caja(s,sg*(w-.1),30.6,14,.3,1.6,V(.02,.02,.02),'luz',E=V(.35,.8,.85)*1.2,sin='i' if sg>0 else 'd',t=9)
            P=np.stack([W(np.linspace(s-6.4,s+6.4,7),sg*(w-1.4-1.5*v),30.7*(1-v)-.3*v) for v in np.linspace(0,1,9)],0); _,_,iz,_=fr(s); rejilla(('in',trozo(s)),'cae',P,C(190,225,230),np.stack(np.meshgrid(np.linspace(-6.4,6.4,7),np.linspace(0,31,9)),-1),V(-iz[0]*sg,0,-iz[1]*sg),cap=0)
            duro(s-6.5,sg*(w-2),1.0)
    tira('in','hormigon',s0,s1,-w,h,6,h,HOS,5,5,(0,-1)); tira('in','hormigon',s0,s1,11,h,w,h,HOS,5,5,(0,-1)); tira('in','hormigon',s0,s1,6,h,6,h+5,HOR,5,5,(1,0)); tira('in','hormigon',s0,s1,11,h,11,h+5,HOR,5,5,(-1,0)); tira('in','luz',s0,s1,6,h+5,11,h+5,V(.5,.5,.5),10,9,(0,-1),E=FRIA*17)
    for a in cortes(s0,s1,50.):
        for u,v in zip(a[:-1],a[1:]):
            P=np.array([[W(u,8.5,h),W(v,8.5,h)],[W(u,-9,0),W(v,-9,0)]]); rejilla(('haz',trozo((u+v)/2)),'haz',P,V(0,0,0),np.array([[[.5,0],[.5,0]],[[.5,1],[.5,1]]],float),(0,1,0),E=FRIA*.05,cap=1)
    for k,s in enumerate(np.arange(s0+40,s1-20,60.)):          # losas que cruzan de pared a pared
        y=[17.,26.,20.,34.][k%4]; caja(s,0,y,7,w*2,3.4,HOR,sin='id',t=5)
    lim(s0,s1,w-1,-w+1)
def muros():
    """muros gigantes con agujeros redondos uno detrás de otro, cada uno de un color de luz"""
    s0,s1=M['muros']; w=42.; h=27.; piso(s0,s1,4); testero(s0,w,w,h,-1); testero(s1,w,w,h,1); hs=[]
    for sg in(1,-1): suelo(s0,s1,sg*12.6,sg*w,HOR); pared(s0,s1,sg*w,0,h,HOS)
    n=int((s1-s0)//42); paso=(s1-s0)/n; tin=[LAMB*V(1,.9,.8),V(.98,.42,.30),V(.95,.50,.75),LAZU,V(.25,.85,.80)]
    for k in range(1,n):
        s=s0+k*paso; R=15.4; yc=10.2; _,tg,iz,_=fr(s); g=1.3; col=HOR
        for d_ in(-g,g):          # cara con el círculo recortado: del círculo al marco
            an=np.linspace(0,math.tau,49); cx=R*np.cos(an); cy=np.maximum(yc+R*np.sin(an),0); f=np.minimum(np.where(np.cos(an)>0,w/np.maximum(np.cos(an),1e-6),w/np.maximum(-np.cos(an),1e-6)),np.where(np.sin(an)>0,(h-yc)/np.maximum(np.sin(an),1e-6),yc/np.maximum(-np.sin(an),1e-6))); ox=f*np.cos(an); oy=yc+f*np.sin(an); q=np.linspace(0,1,8)[:,None]; q=q**1.2; L=cx*(1-q)+ox*q; Y=np.maximum(cy*(1-q)+oy*q,0); P=W(s+d_,L,Y); rejilla(('in',trozo(s)),'hormigon',P,col,np.stack([L,Y],-1),V(tg[0],0,tg[1])*np.sign(d_))
        an=np.linspace(-math.asin(min(yc/R,.999)),math.pi+math.asin(min(yc/R,.999)),40); P=np.stack([W(s+d_,R*np.cos(an),yc+R*np.sin(an)) for d_ in(-g,g)],0); rejilla(('in',trozo(s)),'hormigon',P,col,np.stack([np.stack([R*an,0*an],-1),np.stack([R*an,0*an+2*g],-1)],0),W(s,0,yc)-P)
        for l in(R-.6,-R+.6): duro(s,l+np.sign(l)*2.2,2.2); duro(s,np.sign(l)*22.,3.2)
        # luz de color escondida detrás del borde
        an=np.linspace(-.35,math.pi+.35,30); P=np.stack([W(s+g+.05,(R+.25)*np.cos(an),yc+(R+.25)*np.sin(an)),W(s+g+.05,(R+.95)*np.cos(an),yc+(R+.95)*np.sin(an))],0); rejilla(('in',trozo(s)),'luz',P,V(.3,.3,.3),np.zeros((2,30,2)),V(tg[0],0,tg[1]),E=tin[k%5]*7.5)
    for k in range(n):
        q=s0+(k+.5)*paso; hs+= [(q-5,q+5,-30,-20),(q-5,q+5,20,30)]
        for sg in(1,-1): lucerna(q,sg*25,h,10,10,3.4,FRIA,3,HOR,haz=.05)
        for sg in(1,-1): caja(q,sg*27,0,14,8,1.0,HOR,sin='a',t=4); tira('in','agua',q-6.4,q+6.4,sg*23.6,1.02,sg*30.4,1.02,AGU,4,4,(0,1),U2=(1,0)); duro(q-3.5,sg*27,4.6); duro(q+3.5,sg*27,4.6)
    hueco_techo(s0,s1,-w,w,h,hs,HOS,dl=5); lim(s0,s1,w-1.4,-w+1.4)
def catedral():
    s0,s1=M['catedral'][0],LAR-1; w=86.; h=78.; piso(s0,s1,5); testero(s0,w,w,h,-1); wf=w
    for sg in(1,-1):
        suelo(s0,s1,sg*12.6,sg*20,MBL,'marmol'); agua(s0,s1,sg*20,sg*62,-.4,1.8,cod=3,AB=MBL,mb='marmol'); 
        for k in range(8):          # graderío que sube hasta la pared
            a=62+k*3.; tira('in','travertino',s0,s1,sg*a,-.6 if k==0 else k*2.6,sg*a,(k+1)*2.6,TRA,7,3.5,(-sg,0)); suelo(s0,s1,sg*a,sg*(a+3),TRA,'travertino',(k+1)*2.6,ds=7)
        pared(s0,s1,sg*w,20,h,HOR,ds=7,dl=7)
        for k,s in enumerate(np.arange(s0+40,s1-20,62.)):
            caja(s,sg*38,-.6,9,9,h+1,HOR,sin='ra',t=4.5); duro(s-2.5,sg*38,5.6); duro(s+2.5,sg*38,5.6); caja(s,sg*38,-.6,11.5,11.5,2.6,HOS,sin='a',t=5)
            tira('in','luz',s+20,s+42,sg*(w-.3),30,sg*(w-.3),62,V(.4,.4,.4),8,9,(-sg,0),E=(FRIA if sg>0 else CALI)*(3.6 if sg<0 else 5.2)) if s+42<s1 else None
    hs=[]
    for k,s in enumerate(np.arange(s0+71,s1-30,62.)):
        hs.append((s-9,s+9,-15,15)); lucerna(s,0,h,18,30,11,BLA,7,HOR,haz=.075)
    hueco_techo(s0,s1,-w,w,h,hs,HOS,dl=8)
    for s in np.arange(s0+40,s1-20,62.): caja(s,0,h-7,9,w*2,7,HOR,sin='rid',t=7)
    # el fondo: una pared con una raja de luz enorme en cruz de San Antonio (una T al revés): solo luz
    _,tg,_,_=fr(s1); n=V(-tg[0],0,-tg[1]); q=lambda a,b,ya,yb,A=HOR,m='hormigon',E=None: quad(('in',trozo(s1-1)),m,W(s1,a,ya),W(s1,b,ya),W(s1,b,yb),W(s1,a,yb),A,n,7,E=E,uv=(a,ya))
    q(-w,-9,0,h);q(9,w,0,h);q(-9,9,0,6); quad(('in',trozo(s1-1)),'luz',W(s1,-9,6),W(s1,9,6),W(s1,9,h),W(s1,-9,h),V(.5,.5,.5),n,9,E=V(1.05,.95,.78)*8)
    for k in range(6): caja(s1-3-k*4,0,0,4,40-k*4,(6-k)*1.0,MBL,'marmol',sin='af',t=4)
    # la meta
    for l in(-17.5,17.5): caja(META,l,0,4,4,19,MVE,'marmol',U2=(1,0),sin='a'); duro(META,l,2.6)
    caja(META,0,15.5,4.4,40,5.5,MVE,'marmol',U2=(1,0)); 
    for d_ in(-2.25,2.25): caja(META+d_,0,16.2,.12,26,4.1,V(.9,.9,.9),'meta',E=V(.55,.55,.55),t=30,sin='idra')
    lim(s0,META+150,w-24.5,-w+24.5); lim(META+150,s1,20,-20)
def enlaces():
    G=M; tunel(G['pozo'][1],G['vestibulo'][0],est=4,A=TRA*.8,luz=CALI,lum=4); tunel(G['vestibulo'][1],G['hipostila'][0],est=4,A=HOR*1.15,luz=FRIA,lum=9); tunel(G['hipostila'][1],G['marmol'][0],est=4,A=TRA*.85,luz=CALI,lum=4); tunel(G['marmol'][1],G['cisterna'][0],est=4,A=TRA*.85,luz=CALI,lum=4); tunel(G['cisterna'][1],G['canal'][0],est=4,A=HOR*1.15,luz=FRIA,lum=9); tunel(G['canal'][1],G['muros'][0],est=4,A=HOR*1.15,luz=FRIA,lum=9); tunel(G['muros'][1],G['catedral'][0],est=4,A=HOR*1.15,luz=FRIA,lum=9)
SALAS=[turbinas,silos,prensas,pozo,enlaces,vestibulo,hipostila,marmol,cisterna,canal,muros,catedral]
if __name__=='__main__':
    for f in SALAS:
        a=sum(len(b[2]) for b in AL.b); f(); b=sum(len(q[2]) for q in AL.b); print(f.__name__,b-a,'vértices')
    print('total',b,sum(len(q[6]) for q in AL.b))
