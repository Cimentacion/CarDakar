#!/usr/bin/env python3
"""La fábrica por fuera, rehecha: portal abocinado con seis marcos de luz, una mole inclinada encima con celosía de hormigón y ventanas,
torre de control, silos, chimeneas, torres de refrigeración con vapor, tuberías que cruzan el patio y suelo mojado."""
from malla import *
from salas import Q,pulido,plato,HOR,HOS,HON,MET,OXI,AMA,ROJ,LAMB,LROJ,CREM,VERM,ROM
B_='bruto'; F='fuera'; HOC=HOR*1.06
AMB=V(1.,.60,.24); CLA=V(1.,.82,.52); FRI=V(.62,.86,1.)
def monta(LIM,duro,alto,R):
    s0,s1=4085.,4340.; w=66.
    def E_(a,b,c,d,h,e,cap=0,t=6): Q(F,'luz',a,b,c,d,V(.3,.3,.3),h,t,E=e,cap=cap)
    def vi(a,b,c,d,h,nu,nv,bri,sem,tin=V(1,1,1),cu=.5,med=None):
        """paño de ventanas: nu × nv cristales entre las cuatro esquinas"""
        K=[W(*q) for q in(a,b,c,d)]; s=(a[0]+b[0]+c[0]+d[0])/4; _,tg,iz,_=fr(s); n=V(tg[0],0,tg[1])*h[0]+V(iz[0],0,iz[1])*h[1]+V(0,1,0)*h[2]; P=np.array([[K[0],K[3]],[K[1],K[2]]]); o=(sem*13)%40; U=np.array([[[o,0],[o,nv]],[[o+nu,0],[o+nu,nv]]],float); rejilla((F,trozo(s)),'vidrio',P,V(.05,.05,.05),U,n,E=tin*bri*.72,U2=(0,sem+cu),cap=1); n=n/np.linalg.norm(n); rejilla((F,trozo(s)),'luz',P-n*.7,V(.1,.1,.1),U,n,E=V(1.,.68,.34)*bri*cu*.35,cap=2)
    # ============ patio mojado
    pulido(F,s0,s1,-31,31,6,s0)
    for sg in(1,-1):
        # bordillo con su línea de luz, terraza, talud y paseo de arriba
        tira(F,B_,s0,s1,sg*31,0,sg*31,.9,HOC,5,2,(-sg,0)); tira(F,'luz',s0+6,s1-34,sg*30.93,.22,sg*30.93,.62,V(.3,.3,.3),10,2,(-sg,0),E=AMB*3.2); tira(F,B_,s0,s1,sg*31,.9,sg*44,.9,HOC,4,3.4,(0,1),uv0=31); tira(F,B_,s0,s1,sg*44,.9,sg*56,15,HOC,4,3.4,(-sg*1.2,1),uv0=0); tira(F,B_,s0,s1,sg*56,15,sg*w,15,HOC,5,5,(0,1)); tira(F,B_,s0,s1,sg*w,15,sg*w,-90,HOR,6,12,(sg,0),uv0=0)
        # cuchillas de hormigón que crecen hacia la fábrica, con su raja de luz
        for k,s in enumerate(np.arange(s0+22,s1-44,17.)):
            h=15+k*1.55; e=.9; A,B,Cc,D=(39,.9),(56,.9),(56,h),(43.6,h)
            for f in(-1,1): Q(F,B_,(s+f*e,sg*A[0],A[1]),(s+f*e,sg*B[0],B[1]),(s+f*e,sg*Cc[0],Cc[1]),(s+f*e,sg*D[0],D[1]),HOC,(f,0,0),3.2,uv=(0,0))
            Q(F,B_,(s-e,sg*39,.9),(s+e,sg*39,.9),(s+e,sg*43.6,h),(s-e,sg*43.6,h),HOC,(0,-sg,.3),3); Q(F,B_,(s-e,sg*43.6,h),(s+e,sg*43.6,h),(s+e,sg*56,h),(s-e,sg*56,h),HOC,(0,0,1),4)
            q=lambda y:39+(y-.9)*4.6/(h-.9)-.05; E_((s-.32,sg*q(3),3),(s+.32,sg*q(3),3),(s+.32,sg*q(h-2.5),h-2.5),(s-.32,sg*q(h-2.5),h-2.5),(0,-sg,.3),AMB*3.6,t=9)
            E_((s-e-3.,sg*42,1.1),(s-e-1.,sg*42,1.1),(s-e-1.,sg*48,1.1),(s-e-3.,sg*48,1.1),(.6,0,1),AMB*9,cap=2)          # baña la cara que se ve venir
        for y in(15.6,16.2): tubo([W(q,sg*57,y) for q in np.linspace(s0+2,s1-46,7)],.07,3,MET,'metal',(F,trozo(s0+100)),U2=(1,0),cap=1)
        # cierre hacia la presa: dos losas que hacen de puerta
        Q(F,B_,(s0,sg*15,-90),(s0,sg*(w),-90),(s0,sg*(w),15),(s0,sg*15,15),HOR,(-1,0,0),6,uv=(15,-90)); Q(F,B_,(s0+3,sg*15,0),(s0+3,sg*w,0),(s0+3,sg*w,15),(s0+3,sg*15,15),HOR,(1,0,0),6); Q(F,B_,(s0,sg*15,15),(s0+3,sg*15,15),(s0+3,sg*w,15),(s0,sg*w,15),HOR,(0,0,1),6); Q(F,B_,(s0,sg*15,0),(s0+3,sg*15,0),(s0+3,sg*15,15),(s0,sg*15,15),HOR,(0,-sg,0),4)
        a,b=15.,24.; hh=27.; Q(F,B_,(s0-3,sg*a,0),(s0-3,sg*b,0),(s0-3,sg*(b-2.5),hh),(s0-3,sg*a,hh),HOC,(-1,0,0),3); Q(F,B_,(s0+5,sg*a,0),(s0+5,sg*b,0),(s0+5,sg*(b-2.5),hh),(s0+5,sg*a,hh),HOC,(1,0,0),4); Q(F,B_,(s0-3,sg*a,0),(s0+5,sg*a,0),(s0+5,sg*a,hh),(s0-3,sg*a,hh),HOC,(0,-sg,0),3); Q(F,B_,(s0-3,sg*b,0),(s0+5,sg*b,0),(s0+5,sg*(b-2.5),hh),(s0-3,sg*(b-2.5),hh),HOC,(0,sg,.1),4); Q(F,B_,(s0-3,sg*a,hh),(s0+5,sg*a,hh),(s0+5,sg*(b-2.5),hh),(s0-3,sg*(b-2.5),hh),HOC,(0,0,1),4)
        E_((s0-3.06,sg*17.2,3),(s0-3.06,sg*17.7,3),(s0-3.06,sg*17.7,24),(s0-3.06,sg*17.2,24),(-1,0,0),LROJ*4.5,t=9); duro(s0-1.5,sg*16.6,2.);duro(s0+3.5,sg*16.6,2.)
    # ============ portal abocinado: seis marcos, cada uno con su línea de luz
    hw=lambda i:17+3.2*i; hh=lambda i:27+3.4*i; sf=lambda i:s1-4.6*i; n=6; jam=HOC
    for i in range(n):
        a,b,ya,yb,s,sp=hw(i),hw(i+1),hh(i),hh(i+1),sf(i),sf(i+1); u=i/(n-1); col=(CLA*(1-u)**2+AMB*2*u*(1-u)+LROJ*u*u)*(4.4-1.0*u)
        for sg in(1,-1):
            Q(F,B_,(s,sg*a,0),(s,sg*b,0),(s,sg*b,yb),(s,sg*a,yb),jam,(-1,0,0),1.7,uv=(a,0)); Q(F,B_,(sp,sg*b,0),(s,sg*b,0),(s,sg*b,yb),(sp,sg*b,yb),jam,(0,-sg,0),2.3,uv=(0,0))
            E_((s-1.15,sg*(b-.08),.4),(s-.45,sg*(b-.08),.4),(s-.45,sg*(b-.08),yb-.1),(s-1.15,sg*(b-.08),yb-.1),(0,-sg,0),col,t=9)
        for sg in(1,-1): E_((s-2.4,sg*(b-.5),1),(s-1.6,sg*(b-.5),1),(s-1.6,sg*(b-.5),yb-1),(s-2.4,sg*(b-.5),yb-1),(.8,-sg*.6,0),col*1.6,cap=2,t=4)
        E_((s-2.4,-b+1,yb-.5),(s-1.6,-b+1,yb-.5),(s-1.6,b-1,yb-.5),(s-2.4,b-1,yb-.5),(.8,0,-.6),col*1.6,cap=2,t=4)
        Q(F,B_,(s,-a,ya),(s,a,ya),(s,a,yb),(s,-a,yb),jam,(-1,0,0),1.7,uv=(-a,ya)); Q(F,B_,(sp,-b,yb),(s,-b,yb),(s,b,yb),(sp,b,yb),jam,(0,0,-1),2.6)
        E_((s-1.15,-b,yb-.08),(s-.45,-b,yb-.08),(s-.45,b,yb-.08),(s-1.15,b,yb-.08),(0,0,-1),col,t=9)
    sF=sf(n)          # 4312.4
    # dintel con el rótulo y los dos machones que lo flanquean
    a=hw(n); ya=hh(n); Y0=56.; fr_=sF-4
    Q(F,B_,(fr_,-a,ya),(fr_,a,ya),(fr_,a,Y0),(fr_,-a,Y0),HOC,(-1,0,0),2.6,uv=(-a,ya)); Q(F,B_,(fr_,-a,ya),(sF,-a,ya),(sF,a,ya),(fr_,a,ya),HOC,(0,0,-1),3)
    for sg in(1,-1):
        Q(F,B_,(fr_,sg*a,0),(fr_,sg*(a+11),0),(fr_,sg*(a+11),Y0),(fr_,sg*a,Y0),HOC,(-1,0,0),2.6,uv=(a,0)); Q(F,B_,(fr_,sg*a,0),(sF,sg*a,0),(sF,sg*a,ya),(fr_,sg*a,ya),HOC,(0,-sg,0),3); Q(F,B_,(fr_,sg*(a+11),0),(s1,sg*(a+11),0),(s1,sg*(a+11),Y0),(fr_,sg*(a+11),Y0),HOC,(0,sg,0),4,uv=(0,0))
        for x in(2.2,5.5,8.8):          # acanaladuras hondas del machón, con ventanucos
            vi((fr_-.05,sg*(a+x-.8),8),(fr_-.05,sg*(a+x+.8),8),(fr_-.05,sg*(a+x+.8),50),(fr_-.05,sg*(a+x-.8),50),(-1,0,0),1,17,1.5,int(40+x+sg*3),cu=.42)
            for q in(-1.05,1.05): caja(fr_-.6,sg*(a+x)+q,6,1.2,.45,47,HOC,B_,F,sin='at',t=4)
        E_((fr_-9,sg*(a+1),1.1),(fr_-6,sg*(a+1),1.1),(fr_-6,sg*(a+10),1.1),(fr_-9,sg*(a+10),1.1),(.8,0,1),AMB*24,cap=2)
        duro(fr_+3,sg*(a-1.5),2.5)
        # detrás del machón, bajo la mole: pared con tubos verticales y rajas encendidas
        Q(F,B_,(s1-2,sg*(a+11),0),(s1-2,sg*104,0),(s1-2,sg*104,Y0+6),(s1-2,sg*(a+11),Y0+6),HOR,(-1,0,0),4,uv=(47,0))
        for l,r,A in((56.5,1.7,OXI),(60.6,1.2,CREM*.7),(76.5,2.0,OXI),(81,1.2,VERM)): tubo([W(s1-5,sg*l,y) for y in(0,14,28,42,Y0+4)],r,10,A,'metal',(F,trozo(s1-5)),U2=(1,0)); [plato(F,'metal',s1-5-0,sg*l,0,.01,.02,4,A,(-1,0))]
        for l in(52,71.5): vi((s1-2.1,sg*(l-1.3),6),(s1-2.1,sg*(l+1.3),6),(s1-2.1,sg*(l+1.3),50),(s1-2.1,sg*(l-1.3),50),(-1,0,0),1,14,1.7,int(l),cu=.5)
        E_((s1-9,sg*49,1.2),(s1-7,sg*49,1.2),(s1-7,sg*84,1.2),(s1-9,sg*84,1.2),(.5,0,1),V(1.,.42,.16)*12,cap=2)
        # patas inclinadas de la mole
        for l,e in((66.5,1.7),):
            for f in(-1,1): Q(F,B_,(s1-14,sg*l+f*e,0),(s1-2,sg*l+f*e,0),(s1-2,sg*l+f*e,Y0),(sF-10,sg*l+f*e,Y0),HOC,(0,f,0),3,uv=(0,0))
            Q(F,B_,(s1-14,sg*l-e,0),(s1-14,sg*l+e,0),(sF-10,sg*l+e,Y0),(sF-10,sg*l-e,Y0),HOC,(-1,0,-.2),3)
    # ============ la mole: 140 m de ancho, inclinada hacia fuera, celosía de hormigón con ventanas al fondo
    bw=70.; Hm=46.; vu=15.; hondo=3.6; ff=lambda v:sF-8-vu*v; yy=lambda v:Y0+Hm*v; nc,nf=17,6
    Q(F,B_,(ff(0),-bw,Y0),(ff(0),bw,Y0),(s1,bw,Y0),(s1,-bw,Y0),HOC,(0,0,-1),3.4)          # panza
    for l in np.arange(-60,61,12.): E_((sF-4.6,l-3.4,Y0-.06),(sF-4.1,l-3.4,Y0-.06),(sF-4.1,l+3.4,Y0-.06),(sF-4.6,l+3.4,Y0-.06),(0,0,-1),CLA*9,t=9)
    cw=2*bw/nc
    for k in range(nc+1):          # aletas
        l=-bw+k*cw; e=.75 if 0<k<nc else 1.4; l=l if 0<k<nc else l*(1-1.4/bw)
        Q(F,B_,(ff(0),l-e,yy(0)),(ff(0),l+e,yy(0)),(ff(1),l+e,yy(1)),(ff(1),l-e,yy(1)),HOC,(-1,0,-.3),3.6,uv=(l,Y0))
        for f in(-1,1): Q(F,B_,(ff(0),l+f*e,yy(0)),(ff(0)+hondo,l+f*e,yy(0)),(ff(1)+hondo,l+f*e,yy(1)),(ff(1),l+f*e,yy(1)),HOC,(0,f,0),3.8,uv=(0,Y0))
    for j in range(nf+1):          # forjados, y entre ellos antepecho y ventanas
        v=j/nf; y=yy(v); e=.6 if 0<j<nf else 1.3; s=ff(v)+.15; y=y+(1.3 if j==0 else(-1.3 if j==nf else 0))
        Q(F,B_,(s,-bw+1,y-e),(s,bw-1,y-e),(s-.15,bw-1,y+e),(s-.15,-bw+1,y+e),HOC,(-1,0,-.2),4,uv=(-bw,y)); Q(F,B_,(s,-bw+1,y-e),(s,bw-1,y-e),(s+hondo+.6,bw-1,y-e),(s+hondo+.6,-bw+1,y-e),HOC,(0,0,-1),4); Q(F,B_,(s,-bw+1,y+e),(s,bw-1,y+e),(s+hondo,bw-1,y+e),(s+hondo,-bw+1,y+e),HOC,(0,0,1),4.5)
        if j<nf:
            v0,v1,v2=v,v+.40/nf,v+1/nf; z=lambda q:(ff(q)+hondo,yy(q)); (sa,yaa),(sb,ybb),(sc,ycc)=z(v0),z(v1),z(v2)
            Q(F,B_,(sa,-bw+1,yaa),(sa,bw-1,yaa),(sb,bw-1,ybb),(sb,-bw+1,ybb),HOR,(-1,0,-.3),4.5); vi((sb,-bw+1,ybb),(sb,bw-1,ybb),(sc,bw-1,ycc),(sc,-bw+1,ycc),(-1,0,-.3),nc*3,1,1.9 if j else 2.4,10+j,cu=[.86,.40,.30,.44,.24,.36][j])
    for sg in(1,-1):
        l=sg*(bw-.05); K=[(ff(0),l,Y0),(s1+20,l,Y0),(s1+20,l,Y0+Hm),(ff(1),l,Y0+Hm)]; Q(F,B_,*K,HOC,(0,sg,0),5,uv=(0,Y0)); Q(F,B_,(s1,sg*(bw-26),0),(s1+20,sg*bw,0),(s1+20,sg*bw,Y0),(s1,sg*bw,Y0),HOR,(0,sg,0),9)
    Q(F,B_,(ff(1),-bw,Y0+Hm),(ff(1),bw,Y0+Hm),(s1+20,bw,Y0+Hm),(s1+20,-bw,Y0+Hm),HOC,(0,0,1),7); Yt=Y0+Hm
    # coronación: caja de lamas retranqueada, tres respiraderos y su línea roja
    ca,cb=sF-6,s1+16
    Q(F,B_,(ca,-38,Yt),(ca,38,Yt),(ca,38,Yt+17),(ca,-38,Yt+17),HOR*.7,(-1,0,0),5,uv=(-38,Yt)); [Q(F,B_,(ca,sg*38,Yt),(cb,sg*38,Yt),(cb,sg*38,Yt+17),(ca,sg*38,Yt+17),HOC,(0,sg,0),6) for sg in(1,-1)]; Q(F,B_,(ca,-38,Yt+17),(ca,38,Yt+17),(cb,38,Yt+17),(cb,-38,Yt+17),HOC,(0,0,1),8)
    for l in np.arange(-36.5,37,3.65): caja(ca-1.1,l,Yt,2.2,.9,17.6,HOC,B_,F,sin='at',t=6)
    E_((ca-.1,-37,Yt+.5),(ca-.1,37,Yt+.5),(ca-.1,37,Yt+1.6),(ca-.1,-37,Yt+1.6),(-1,0,0),LROJ*5,t=9)
    for l in(-24,0,24): c=W(ca+12,l,Yt+17); torno(c,[(6.2,0),(6.2,7),(7.0,7),(7.0,9),(5.4,9),(5.2,6)],18,HOC,B_,(F,trozo(ca+12)),t=5); torno(c,[(5.3,6.2),(.01,6.2)],18,V(.3,.3,.3),'luz',(F,trozo(ca+12)),t=9,E=V(1.,.30,.10)*2.4)
    # ============ a la izquierda: racimo de silos con rajas encendidas
    for k,(ds,l,r,h) in enumerate(((-30,91,13.5,112),(-58,108,10.5,78),(-8,116,12.5,138))):
        c=W(s1+ds,l,0); gr=(F,trozo(s1+ds)); torno(c,[(r+1.2,-60),(r+1.2,6),(r,8),(r,h-7),(r+1.4,h-5),(r+1.4,h),(r-.6,h),(r-.6,h-1)],30,HOC,B_,gr,t=6.5,U2=(1,0)); disco(c+V(0,h-1.,0),0,r,20,HOR,B_,gr,True,8)
        for y in np.arange(26,h-12,22.): torno(c,[(r+.05,y),(r+.8,y+.5),(r+.8,y+1.6),(r+.05,y+2)],30,HOC,B_,gr,t=4,U2=(1,0))
        ang=math.atan2(*(W(s1+ds-100,l-62,0)-c)[[0,2]])
        for d_ in(-.42,.20): d=V(math.sin(ang+d_),0,math.cos(ang+d_)); e=np.cross(V(0,1,0),d)*.95; p=c+d*(r+.12); P=np.array([[p-e+V(0,12,0),p-e+V(0,h-12,0)],[p+e+V(0,12,0),p+e+V(0,h-12,0)]]); rejilla(gr,'vidrio',P,V(.05,.05,.05),np.array([[[0,0],[0,round((h-24)/2.6)]],[[1,0],[1,round((h-24)/2.6)]]],float),d,E=V(1,1,1)*1.4,U2=(0,60+k*2+(d_>0)+.55),cap=1)
        torno(c+V(0,h,0),[(.5,0),(.5,2.2),(.01,2.4)],8,V(.3,.3,.3),'luz',gr,t=9,E=LROJ*16)
        E_((s1+ds-r-8,l-10,2),(s1+ds-r-5,l-10,2),(s1+ds-r-5,l+10,2),(s1+ds-r-8,l+10,2),(.7,0,1),AMB*26,cap=2)
    # ============ a la derecha: torre de control con la cabina volada
    st,lt=s1-30,-94.; hx,hy=11.,12.; H=122.
    for q in(-1,1): caja(st,lt+q*(hy-4),-60,2*hx,8,60+H,HOC,B_,F,sin='a',t=6)
    Q(F,B_,(st-hx+3,lt-4,-60),(st-hx+3,lt+4,-60),(st-hx+3,lt+4,H),(st-hx+3,lt-4,H),HOR*.8,(-1,0,0),6); vi((st-hx+2.9,lt-2.6,14),(st-hx+2.9,lt+2.6,14),(st-hx+2.9,lt+2.6,H-14),(st-hx+2.9,lt-2.6,H-14),(-1,0,0),3,34,1.8,71,cu=.62)
    y0,y1,y2,y3=H-10,H-1,H+8,H+13; A_=lambda e:[(st-hx-e,lt-hy-e),(st+hx+e,lt-hy-e),(st+hx+e,lt+hy+e),(st-hx-e,lt+hy+e)]; NN=[(0,-1),(1,0),(0,1),(-1,0)]
    for k in range(4):
        p0,p1=A_(0)[k],A_(0)[(k+1)%4]; q0,q1=A_(8)[k],A_(8)[(k+1)%4]; r0,r1=A_(9)[k],A_(9)[(k+1)%4]; m=NN[k]; h=(m[0],m[1],0)
        Q(F,B_,(*p0,y0),(*p1,y0),(*q1,y1),(*q0,y1),HOC,(h[0],h[1],-1),4); vi((*q0,y1),(*q1,y1),(*q1,y2),(*q0,y2),h,18,2,2.6,75+k,V(.86,1.0,.92),.82); Q(F,B_,(*r0,y2),(*r1,y2),(*r1,y3),(*r0,y3),HOC,h,5); Q(F,B_,(*q0,y2),(*q1,y2),(*r1,y2),(*r0,y2),HOC,(0,0,-1),5)
    r=A_(9); Q(F,B_,(*r[0],y3),(*r[1],y3),(*r[2],y3),(*r[3],y3),HOC,(0,0,1),8); caja(st,lt,y3,9,12,6,HOR,B_,F,sin='a')
    for d_,h in((-3,26),(4,17)): c=W(st+d_,lt+d_,y3+6); tubo([c,c+V(0,h,0)],[.45,.12],5,MET,'metal',(F,trozo(st)),U2=(1,0)); torno(c+V(0,h,0),[(.4,0),(.4,1),(.01,1.1)],6,V(.3,.3,.3),'luz',(F,trozo(st)),t=9,E=LROJ*18)
    E_((st-hx-10,lt-12,2),(st-hx-6,lt-12,2),(st-hx-6,lt+12,2),(st-hx-10,lt+12,2),(.8,0,1),AMB*34,cap=2); E_((st-hx-22,lt-14,y0-20),(st-hx-18,lt-14,y0-20),(st-hx-18,lt+14,y0-20),(st-hx-22,lt+14,y0-20),(.7,0,1),CLA*7,cap=2)
    # ============ galería que sube del patio a la torre, sobre caballetes
    def galeria(p0,p1,an,al,n,sem):
        p0,p1=np.array(p0,float),np.array(p1,float); f=lambda u,l,y:tuple(p0+(p1-p0)*u+np.array([0,l,y]))
        for a_,b_ in((k/n,(k+1)/n) for k in range(n)):
            for sg in(1,-1): Q(F,'metal',f(a_,sg*an,0),f(b_,sg*an,0),f(b_,sg*an,al*.36),f(a_,sg*an,al*.36),OXI*.8,(0,sg,0),6,U2=(1,0)); vi(f(a_,sg*an,al*.36),f(b_,sg*an,al*.36),f(b_,sg*an,al*.74),f(a_,sg*an,al*.74),(0,sg,0),5,1,2.1,sem+(sg>0),cu=.8); Q(F,'metal',f(a_,sg*an,al*.74),f(b_,sg*an,al*.74),f(b_,sg*an,al),f(a_,sg*an,al),OXI*.8,(0,sg,0),6,U2=(1,0))
            Q(F,'metal',f(a_,-an,al),f(b_,-an,al),f(b_,an,al),f(a_,an,al),OXI*.6,(0,0,1),6,U2=(1,0)); Q(F,'metal',f(a_,-an,0),f(b_,-an,0),f(b_,an,0),f(a_,an,0),OXI*.5,(0,0,-1),6,U2=(1,0))
        for u in(.22,.5,.78):
            c=p0+(p1-p0)*u
            for sg in(1,-1): tubo([W(c[0],c[1]+sg*(an+c[2]*.13),-14),W(c[0],c[1]+sg*an*.8,c[2])],.62,6,MET*.8,'metal',(F,trozo(c[0])),U2=(1,0))
            for q in(.3,.62): tubo([W(c[0],c[1]-(an+c[2]*.13*(1-q)),c[2]*q),W(c[0],c[1]+(an+c[2]*.13*(1-q)),c[2]*q)],.34,5,MET*.8,'metal',(F,trozo(c[0])),U2=(1,0))
    galeria((4128,-88,16),(st-hx,-94,78),3.0,6.0,8,90); galeria((4170,122,14),(s1-50,96,66),2.6,5.4,6,94)
    # ============ puente de tuberías que cruza el patio
    sp=4182.
    for sg in(1,-1):
        for d_ in(-3,3): caja(sp+d_,sg*36.5,.9,1.8,2.6,36,HOC,B_,F,sin='a',t=4)
        caja(sp,sg*36.5,12,4.2,1.6,1.8,HOC,B_,F,t=5); duro(sp,sg*36.5,4)
    for d_ in(-3.2,3.2): caja(sp+d_,0,31,1.3,122,1.5,OXI*.8,'metal',F,t=6,U2=(1,0)); caja(sp+d_,0,38,.9,122,1.0,OXI*.8,'metal',F,t=6,U2=(1,0)); [caja(sp+d_,l,32.5,.7,.7,5.6,OXI*.8,'metal',F,sin='ra',t=6,U2=(1,0)) for l in np.arange(-60,61,10.)]
    for d_,y,r,A in((-1.6,33.7,1.1,CREM*.75),(1.5,33.9,1.35,OXI),(-1.7,36.4,.8,VERM*.9),(.9,36.6,.8,ROM*.8)): tubo([W(sp+d_,l,y) for l in np.linspace(-98,98,15)],r,9,A,'metal',(F,trozo(sp)),U2=(1,0))
    for l in(-20,-7,7,20): caja(sp-3.4,l,30.3,.7,2.6,.7,V(.3,.3,.3),'luz',F,E=AMB*13,t=9,sin='r')
    # ============ lejos: chimeneas con humo y torres de refrigeración con vapor
    def suelo_(s,l): q=W(s,l,0); return float(alto(q[0],q[2]))-q[1]-6
    def cartas(c,dx,n,r0,r1,h,col,sem):
        q=np.random.default_rng(sem); _,tg,iz,_=fr(s1); T=V(tg[0],0,tg[1]);Z=V(iz[0],0,iz[1])
        for k in range(n):
            u=(k+.6)/n; r=r0+(r1-r0)*u; p=c+V(0,h*u,0)+Z*dx*u**1.5+T*q.uniform(-4,4); e=Z*r; v=V(0,r*.85,0); g=1-.62*u; P=np.array([[p-e+v,p+e+v],[p-e-v,p+e-v]]); o=q.uniform(0,9); rejilla(('nube',trozo(s1-1)),'nube',P,V(0,0,0),np.array([[[0,0],[1,0]],[[0,1],[1,1]]],float),-T,E=col*g+V(.05,.045,.05),cap=1)
    for k,(ds,l,h,r) in enumerate(((70,-172,196,7.6),(112,-206,166,6.8),(18,-214,146,6.2))):
        c=W(s1+ds,l,0); y0=suelo_(s1+ds,l); gr=(F,trozo(s1+ds)); torno(c,[(r*1.5,y0),(r*1.3,10),(r,60),(r*.82,h-8),(r*.95,h-7),(r*.95,h),(r*.7,h),(r*.66,h-6)],22,HOC,B_,gr,t=13,U2=(1,0),al=lambda AN,Y,h=h:HOC*(1-ss(h-40,h-3,Y)[...,None]*.75))
        for y in(h-14,h-30,h-46): torno(c,[(r*.93,y),(r*.93,y+6)],22,ROM,'metal',gr,t=9,U2=(1,0)); 
        for a_ in(0,1.57,3.14,4.71): p=c+V(math.sin(a_)*r*1.0,h-17,math.cos(a_)*r*1.0); torno(p,[(.7,0),(.7,1.4),(.01,1.5)],6,V(.3,.3,.3),'luz',gr,t=9,E=LROJ*20)
        cartas(c+V(0,h,0),-120-k*20,7,r*1.3,44,86,V(.23,.17,.155),30+k)
        E_((s1+ds-26,l-12,4),(s1+ds-20,l-12,4),(s1+ds-20,l+12,4),(s1+ds-26,l+12,4),(.6,0,1),AMB*40,cap=2)
    for k,(ds,l,h,rb) in enumerate(((120,252,132,46),(20,352,118,42))):
        c=W(s1+ds,l,0); y0=suelo_(s1+ds,l); gr=(F,trozo(s1+ds)); m=h*.72; g_=rb*.60; rr=lambda y:g_*np.sqrt(1+((y-m)/(m/1.33))**2); pf=[(float(rr(y)),float(y)) for y in np.linspace(0,h,11)]; torno(c,[(rb,y0)]+pf+[(pf[-1][0]+1.2,h),(pf[-1][0]+1.2,h+2),(pf[-1][0]-1,h+2),(pf[-1][0]-1.4,h-8)],40,HOC*1.05,B_,gr,t=13,U2=(1,0)); torno(c,[(rb*1.01,2.),(rb*1.0,7.)],40,V(.05,.05,.05),'luz',gr,t=9,E=V(1.,.40,.13)*1.6)
        for a_ in np.arange(0,6.2,1.05): p=c+V(math.sin(a_)*(pf[-1][0]+1.3),h+1,math.cos(a_)*(pf[-1][0]+1.3)); torno(p,[(.8,0),(.8,1.6),(.01,1.7)],6,V(.3,.3,.3),'luz',gr,t=9,E=LROJ*18)
        cartas(c+V(0,h-6,0),70,7,pf[-1][0]*.95,66,96,V(.36,.30,.285),50+k)
        E_((s1+ds-rb-26,l-24,2),(s1+ds-rb-16,l-24,2),(s1+ds-rb-16,l+24,2),(s1+ds-rb-26,l+24,2),(.6,0,1),V(1.,.62,.36)*32,cap=2)
    # depósitos: esferas a la derecha, cilindros a la izquierda
    for s in(4118,4156): c=W(s,-90,17); gr=(F,trozo(s)); torno(c,[(12.5*math.sin(q),-12.5*math.cos(q)) for q in np.linspace(.001,math.pi-.001,13)],24,CREM*.75,'metal',gr,t=9,U2=(1,0)); torno(c,[(12.7,-.5),(12.9,0),(12.7,.5)],24,OXI,'metal',gr,t=9,U2=(1,0)); [tubo([c+V(math.sin(a)*11.6,-3,math.cos(a)*11.6),c+V(math.sin(a)*12.6,-30,math.cos(a)*12.6)],.6,6,MET,'metal',gr,U2=(1,0)) for a in np.arange(0,6.2,.785)]; E_((s-22,-96,3),(s-17,-96,3),(s-17,-84,3),(s-22,-84,3),(.7,0,1),AMB*22,cap=2)
    for s,h in((4108,24),(4130,24),(4152,30)): c=W(s,82,0); gr=(F,trozo(s)); torno(c,[(9,-30),(9,h),(8.6,h+.6),(.05,h+2.6)],24,(CREM*.7 if h==24 else VERM*.8),'metal',gr,t=6,U2=(1,0)); [torno(c,[(9.1,y),(9.35,y),(9.35,y+.5),(9.1,y+.5)],24,OXI,'metal',gr,t=9,U2=(1,0)) for y in(6,14,h-3)]; E_((s-16,76,3),(s-13,76,3),(s-13,88,3),(s-16,88,3),(.7,0,1),AMB*14,cap=2)
    # cuerpos de detrás (nave y patio de silos), que se ven desde la presa
    for sg in(1,-1):
        for a_ in np.arange(s1,4738,40.): tira(F,B_,a_,min(a_+40,4738),sg*43,-10,sg*43,54,HOR,12,9,(sg,0)); tira(F,B_,a_,min(a_+40,4738),0,54,sg*43,54,HOS,12,14,(0,1)); caja(a_+20,sg*44,-6,3,2.6,66,HOR,B_,F,sin='a',t=9)
        for a_ in np.arange(4740,5040,40.): tira(F,B_,a_,min(a_+40,5040),sg*58,-12,sg*58,74,HOR,14,12,(sg,0))
    LIM.append((4080,4091,14.0,-14.0)); LIM.append((4091,4302,29.6,-29.6)); LIM.append((4336,4342,16.4,-16.4))
