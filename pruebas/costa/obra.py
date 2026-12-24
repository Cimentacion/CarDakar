#!/usr/bin/env python3
"""Lo que sigue a la carretera o solo está una vez: barandillas, puente, túneles, arcos, faro, cascada, mesas, ciudad y pueblo."""
import numpy as np, math, json, sys
from forma import *
import perfil as F, suelo as S
from perfil import PT,TG,IZ,YR,OFF,ZW,zi,s as SS,N,M,LAR,fbm,ruido,ss,CU
D=np.load('/tmp/costa/perfil.npz',allow_pickle=True); H=D['H'].astype(float); LC=D['LC']; G=D['G']; mn=D['mn']; costa=D['costa']; LIM=np.load('/tmp/costa/limites.npz')
C=lambda *a:np.array(a,float); R0=np.random.default_rng
def fr(s):
    """punto, tangente, izquierda, rumbo y rasante en el metro s"""
    s=s%LAR; i=int(s/5)%N; f=s/5-int(s/5); j=(i+1)%N; p=PT[i]*(1-f)+PT[j]*f; t=TG[i]*(1-f)+TG[j]*f; t/=np.linalg.norm(t); return p,t,V(t[1],-t[0]),math.atan2(t[0],t[1]),YR[i]*(1-f)+YR[j]*f
def W(s,l,y=0): p,t,z,_,yr=fr(s); q=p+z*l; return V(q[0],yr+y,q[1])
def alto(s,l):
    s=s%LAR; i=int(s/5)%N; f=s/5-int(s/5); return np.interp(l,LC,H[i])*(1-f)+np.interp(l,LC,H[(i+1)%N])*f
def isla(x,z):
    u=(x-mn[0])/10; v=(z-mn[1])/10; i,j=int(u),int(v); u-=i;v-=j; return (G[j,i]*(1-u)+G[j,i+1]*u)*(1-v)+(G[j+1,i]*(1-u)+G[j+1,i+1]*u)*v
def suelo_en(s,l): return alto(s,l) if abs(l)<108 else (lambda q:isla(q[0],q[2]))(W(s,l))
def WS(s,l,dy=0): q=W(s,l); q[1]=suelo_en(s,l)+dy; return q
def saca(gr,k,p,o,ve=0,mats=None):
    o=np.round(np.asarray(o,float))
    """pieza en coordenadas del mundo → malla con su origen"""
    for mt,v,n,u,w,c,i in p.malla(): S.mete(gr,k,f'{mt}|{o[0]:.0f}|{o[2]:.0f}|{ve}',v-V(o[0],0,o[2]),n,u,w,c,i)
en=lambda z,f: float(F.zin[S_Z[z]]+( (list(F.zin)+[LAR])[S_Z[z]+1]-F.zin[S_Z[z]])*f)
S_Z={n:i for i,n in enumerate(['playa','ciudad','puente','desierto','montana','bosque','flores','pueblo'])}
# ---------------------------------------------------------------- barreras
def barre(p,pts,sec,cols,cada=None,poste=None,lado=1):
    """sección [(hacia dentro,alto)] a lo largo de los puntos"""
    P=np.asarray(pts,float); T=np.gradient(P,axis=0); T[:,1]=0; T/=np.linalg.norm(T,axis=1)[:,None]; O=np.stack([-T[:,2],0*T[:,0],T[:,0]],1)*lado          # hacia la carretera
    sec=np.asarray(sec,float)
    for j in range(len(sec)-1):
        d=sec[j+1]-sec[j]; d/=max(np.linalg.norm(d),1e-9)
        for i in range(len(P)-1):
            f=lambda i,k:P[i]+O[i]*sec[k][0]+V(0,sec[k][1],0); n=np.array([O[q]*d[1]-V(0,1,0)*d[0] for q in(i,i+1,i+1,i)])*1.; p.cuad(f(i,j),f(i+1,j),f(i+1,j+1),f(i,j+1),cols[j],n=n)
def barreras():
    k0=0; TR=40
    fijo=LIM['fijo']; f0,f1=np.flatnonzero(fijo)[[0,-1]]
    for lado,lim,dib in((1,LIM['izq'],LIM['dib_i']),(-1,LIM['der'],LIM['dib_d'])):
        for a in range(0,N,TR):
            p=Pieza(); idx=np.arange(a,min(a+TR,N)+1); 
            # tramos seguidos con barrera del mismo tipo
            run=[]; 
            def cierra():
                if len(run)<2: run.clear(); return
                z=2 if fijo[run[len(run)//2]%N] else zi[run[len(run)//2]%N]; pts=[]
                for i in run: l=lim[i%N]+lado*(.18 if z not in(7,) else .35); q=PT[i%N]+IZ[i%N]*l; pts.append(V(q[0],np.interp(l,LC,H[i%N]) if not (z==2) else YR[i%N],q[1]))
                pu=D['PUERTO'][run[0]%N]>.5
                if z==2:
                    barre(p,pts,[(.0,0),(.0,.35),(-.35,.35),(-.35,0)],[C(214,218,222)]*3,lado=lado)
                    for y in(.75,1.15): barre(p,pts,[(-.10,y-.05),(-.02,y-.05),(-.02,y+.05),(-.10,y+.05),(-.10,y-.05)],[C(250,250,252)]*4,lado=lado)
                    for q in pts[:-1]: p.caja(q[0]-.07,q[0]+.07,q[1],q[1]+1.2,q[2]-.07,q[2]+.07,(236,238,242))
                    for i,q in((run[0],pts[0]),(run[-1],pts[-1])):          # remate en las dos puntas
                        if i%N in(f0,f1): p.caja(q[0]-.42,q[0]+.42,q[1]-1.2,q[1]+1.45,q[2]-.42,q[2]+.42,(250,250,252)); p.caja(q[0]-.50,q[0]+.50,q[1]+1.45,q[1]+1.68,q[2]-.50,q[2]+.50,(44,92,190)); p.caja(q[0]-.45,q[0]+.45,q[1]+.62,q[1]+.96,q[2]-.45,q[2]+.45,(44,92,190))
                elif z==4:
                    if lado>0:
                        for y in(.48,.96): barre(p,pts,[(-.02,y-.17),(.07,y-.11),(.07,y-.04),(0,y),(.07,y+.04),(.07,y+.11),(-.02,y+.17)],[C(206,212,218)*q for q in(.8,1,.86,1.08,1,1.1)],lado=lado); barre(p,pts,[(-.04,y+.17),(-.04,y-.17)],[C(150,156,164)],lado=lado)
                        for q in pts[:-1]: p.caja(q[0]-.08,q[0]+.08,q[1]-.6,q[1]+1.12,q[2]-.08,q[2]+.08,(168,174,180))
                    else: barre(p,pts,[(.28,0),(.20,.28),(.06,.9),(-.10,.9),(-.10,0)],[C(226,220,208),C(232,226,214),C(244,240,230),C(200,194,184)],lado=lado)
                elif z in(5,6):
                    m=C(168,122,82) if z==5 else C(246,244,238); 
                    for y in(.5,.95): barre(p,pts,[(-.04,y-.07),(.04,y-.07),(.04,y+.07),(-.04,y+.07),(-.04,y-.07)],[m*.8,m,m*1.06,m*.86],lado=lado)
                    for q in pts[:-1]: p.caja(q[0]-.09,q[0]+.09,q[1]-.4,q[1]+1.2,q[2]-.09,q[2]+.09,m*.92)
                elif z==7:
                    if pu and lado>0: m=C(232,226,214); barre(p,pts,[(.25,0),(.25,.5),(-.25,.5),(-.25,0)],[m,m*1.06,m*.9],lado=lado)
                    else: m=C(250,247,240); barre(p,pts,[(.30,-.4),(.26,.95),(.34,.95),(.34,1.12),(-.34,1.12),(-.34,.95),(-.26,.95),(-.30,-1.2)],[m*.94,m,m,C(150,190,222),m,m,m*.86],lado=lado)
                elif z in(0,1):
                    m=C(250,246,236) if z==0 else C(240,236,228); barre(p,pts,[(.22,0),(.22,.42),(.16,.42)],[m*.92,m],lado=lado); barre(p,pts,[(.20,.98),(.20,1.14),(-.20,1.14),(-.20,.98),(.20,.98)],[m,m*1.05,m*.9,m*.6],lado=lado); barre(p,pts,[(-.16,.42),(-.22,.42),(-.22,0)],[m,m*.86],lado=lado); barre(p,pts,[(.16,.42),(-.16,.42)],[m],lado=lado)
                    for i in range(len(pts)-1):
                        for u in(.0,.25,.5,.75): q=pts[i]*(1-u)+pts[i+1]*u; r=.17 if u==0 else .09; p.caja(q[0]-r,q[0]+r,q[1]+.4,q[1]+1.0,q[2]-r,q[2]+r,m*.97,sin='ar')
                run.clear()
            for i in idx:
                if not dib[i%N]: cierra(); continue
                if run and (zi[run[-1]%N]!=zi[i%N] or fijo[run[-1]%N]!=fijo[i%N]) and not(fijo[run[-1]%N] and fijo[i%N]): fijo[run[-1]%N] or run.append(i); cierra()
                run.append(i)
            cierra()
            if p.v: q=PT[(a+TR//2)%N]; saca('barrera',k0,p,V(q[0],0,q[1]),700); k0+=1
# ---------------------------------------------------------------- puente
def puente():
    a,b=M['puente']; a+=50; b-=50; n=int((b-a)/20); bl=C(250,250,252); az=C(214,222,232)
    # tablero por trozos
    for k in range(n):
        s0,s1=a+(b-a)*k/n,a+(b-a)*(k+1)/n; p=Pieza()
        for q in range(4):
            u,v=s0+(s1-s0)*q/4,s0+(s1-s0)*(q+1)/4
            for lado in(1,-1): p.cuad(W(u,lado*13.9,-.02),W(v,lado*13.9,-.02),W(v,lado*13.9,-1.5),W(u,lado*13.9,-1.5),bl*.96,n=V(fr(u)[2][0]*lado,0,fr(u)[2][1]*lado)); p.cuad(W(u,lado*13.9,-1.5),W(v,lado*13.9,-1.5),W(v,lado*7,-3.0),W(u,lado*7,-3.0),az*.7,n=V(0,-1,0)); p.cuad(W(u,lado*13.9,0.02),W(v,lado*13.9,.02),W(v,lado*13.0,.02),W(u,lado*13.0,.02),bl*.9,n=V(0,1,0))
            p.cuad(W(u,7,-3.0),W(v,7,-3.0),W(v,-7,-3.0),W(u,-7,-3.0),az*.62,n=V(0,-1,0))
        if k%3==1:          # pila
            for l in(-8.5,8.5): q=W(s0,l,-2.2); p.torno([(2.4,-9),(2.2,.6),(1.5,1.4),(1.25,q[1]-.6),(2.0,q[1])],10,bl*.94,c=(q[0],0,q[2]))
            q0,q1=W(s0,-9.5,-2.6),W(s0,9.5,-2.6); p.tubo([q0,q1],1.0,8,bl*.95)
        o=W((s0+s1)/2,0); saca('puente',k,p,o,2200)
    # las dos rampas de acceso: arcén hasta la barandilla y muro de piedra por fuera
    f0,f1=np.flatnonzero(LIM['fijo'])[[0,-1]]*5.
    for kk,(ra,rb) in enumerate(((f0,a+.5),(b-.5,f1))):
        m=int(round((rb-ra)/20)); 
        for k in range(m):
            s0,s1=ra+(rb-ra)*k/m,ra+(rb-ra)*(k+1)/m; p=Pieza()
            for q in range(4):
                u,v=s0+(s1-s0)*q/4,s0+(s1-s0)*(q+1)/4
                for lado in(1,-1): no=V(fr(u)[2][0]*lado,0,fr(u)[2][1]*lado); p.cuad(W(u,lado*13.9,.02),W(v,lado*13.9,.02),W(v,lado*11.95,.02),W(u,lado*11.95,.02),bl*.9,n=V(0,1,0)); p.cuad(W(u,lado*13.9,.02),W(v,lado*13.9,.02),W(v,lado*13.9,-.55),W(u,lado*13.9,-.55),bl*.97,n=no); hu=min(alto(u,lado*14.),alto(v,lado*14.))-1.5; hu=max(hu,-3.); A,B=W(u,lado*13.7,-.55),W(v,lado*13.7,-.55); p.cuad(A,B,V(B[0],min(hu,B[1]-.1),B[2]),V(A[0],min(hu,A[1]-.1),A[2]),C(222,214,200),n=no)
            o=W((s0+s1)/2,0); saca('puente',200+kk*50+k,p,o,1500)
    # firme: se pinta igual que el resto de la carretera
    for k in range(n):
        s0,s1=a+(b-a)*k/n,a+(b-a)*(k+1)/n+.25; v=[];nn=[];u=[];u2=[];c=[];ix=[]; ls=[-14,-12,-6,0,6,12,14]; f0=math.floor(s0/100)*100
        for i,sq in enumerate(np.linspace(s0,s1,5)):
            for l in ls: v.append(W(sq,l,-.012 if i==4 else 0)); nn.append(V(0,1,0)); u.append([-.3 if abs(l)<=12 else 0,0]); u2.append([sq-f0,l]); c.append([.72,.74,.78,1])
        for i in range(4):
            for j in range(6): A=i*7+j; ix+=[A,A+1,A+7,A+1,A+8,A+7]
        v=np.array(v); o=np.round(W((s0+s1)/2,0)); t=np.array(ix).reshape(-1,3); fn=np.cross(v[t[:,1]]-v[t[:,0]],v[t[:,2]]-v[t[:,0]]); t[fn[:,1]>0]=t[fn[:,1]>0][:,[0,2,1]]; S.mete('firme',k,f'suelo|{o[0]:.0f}|{o[2]:.0f}|2200',v-V(o[0],0,o[2]),nn,u,u2,c,t.ravel())
    # pilonos en A con sus tirantes
    for k,f in enumerate((.29,.71)):
        sm=a+(b-a)*f; p=Pieza(); q,t,z,ru,yr=fr(sm); hh=yr+74
        for l in(-1,1):
            A=W(sm,l*17.5,0); A[1]=-9; B=W(sm,l*16.2,0); B[1]=yr+2; E=W(sm,l*2.0,0); E[1]=yr+58; T=W(sm,l*1.3,0); T[1]=hh; p.tubo([A,B,E,T],[2.7,2.2,1.6,1.1],8,bl)
        p.tubo([W(sm,-17,-3.2),W(sm,17,-3.2)],1.5,8,bl*.95); 
        for y in(30,46): l=17-y*.262; p.tubo([W(sm,-l,y),W(sm,l,y)],.9,6,bl*.97)
        p.torno([(1.2,0),(1.2,2.2),(.5,3.0)],8,(236,80,66),c=(q[0],hh-.5,q[1])); 
        # tirantes: cintas finas
        for sg in(-1,1):
            for i in range(9):
                ds=sg*(24+i*17); y1=56+i*1.9
                for l in(-1,1):
                    A=W(sm,l*1.6,y1); B=W(sm+ds,l*13.7,.2); d=(B-A)/np.linalg.norm(B-A); w=np.cross(d,V(0,1,0)); w/=np.linalg.norm(w); u=np.cross(d,w); 
                    for e in(w,u): p.cuad(A-e*.11,A+e*.11,B+e*.11,B-e*.11,C(252,252,254),n=V(.3,.9,.3),mat='hoja')
        saca('pilono',k,p,W(sm,0),4000)
# ---------------------------------------------------------------- túneles
def roca_malla(gr,k,F_,ve,cols,o):
    """rejilla de puntos (a,b,3) pintada con la roca del suelo; cols (a,b,3)"""
    a,b=F_.shape[:2]; d1=np.gradient(F_,axis=0); d2=np.gradient(F_,axis=1); nn=np.cross(d1,d2); nn/=np.maximum(np.linalg.norm(nn,axis=-1),1e-9)[...,None]; return nn
def mete_roca(gr,k,pts,nn,col,ve,verde=0.,sent=None,doble=False):
    a,b=pts.shape[:2]; r,c=np.meshgrid(np.arange(a-1),np.arange(b-1),indexing='ij'); A=(r*b+c).ravel(); T=np.concatenate([np.stack([A,A+b,A+1],1),np.stack([A+1,A+b,A+b+1],1)]); v=pts.reshape(-1,3); n=nn.reshape(-1,3); fn=np.cross(v[T[:,1]]-v[T[:,0]],v[T[:,2]]-v[T[:,0]]); mal=(fn*(n[T].mean(1))).sum(1)>0; T[mal]=T[mal][:,[0,2,1]]
    if doble: T=np.vstack([T,T[:,[0,2,1]]])
    o=np.r_[v.mean(0)[0],0,v.mean(0)[2]].round(); vd=np.broadcast_to(np.asarray(verde,float),(a,b)).ravel(); S.mete(gr,k,f'suelo|{o[0]:.0f}|{o[2]:.0f}|{ve}',v-o,n,np.stack([1-vd,vd],1),np.tile([[0,-500.]],(len(v),1)),np.concatenate([lin(np.clip(col.reshape(-1,3)/255,0,1)),np.ones((len(v),1))],1),T.ravel())
def tuneles():
    k=0; ANCH,ALT=13.5,9.2; ar=[(ANCH*math.cos(q),ALT*math.sin(q)**.86) for q in np.linspace(0,math.pi,15)]
    # túnel 1: bóveda cerrada
    a,b=M['tunel1']; a-=1;b+=1; n=int((b-a)/20)
    for i in range(n):
        s0,s1=a+(b-a)*i/n,a+(b-a)*(i+1)/n; p=Pieza()
        for q in range(4):
            u,v=s0+(s1-s0)*q/4,s0+(s1-s0)*(q+1)/4
            for j in range(14):
                (x0,y0),(x1,y1)=ar[j],ar[j+1]; f=lambda s,x,y:W(s,x,y); m=V(-(x0+x1)/2,-(y0+y1)/2*1.3,0); z=fr(u)[2]; nn=V(z[0]*m[0],m[1],z[1]*m[0]); nn/=np.linalg.norm(nn); lam=j in(4,9); base=C(250,232,196) if (y0+y1)/2<3.0 else C(206,190,170); c=base*(1. if q%4 else .86)*(1-.25*max(0,(y0+y1)/2-3)/6)
                p.cuad(f(u,x0,y0),f(v,x0,y0),f(v,x1,y1),f(u,x1,y1),C(255,236,190) if lam and q<3 else c,n=nn,luz=1.6 if lam and q<3 else .34)
            for sg in(1,-1): p.cuad(W(u,sg*(ANCH+.02-.12),1.35),W(v,sg*(ANCH-.10),1.35),W(v,sg*(ANCH-.14),1.75),W(u,sg*(ANCH-.14),1.75),C(224,70,54),n=V(-fr(u)[2][0]*sg,0,-fr(u)[2][1]*sg),luz=.3)
        saca('tunel',k,p,W((s0+s1)/2,0),900); k+=1
    # la loma de encima y las bocas
    ls=np.linspace(-26,24,17)
    def lomo(s,l,e): 
        h0=alto(s,-26)-fr(s)[4]; h1=alto(s,24)-fr(s)[4]; t=(l+26)/50; h=h0*(1-t)+h1*t+13.0*math.sin(math.pi*t)**.8*(1.0 if h0<40 else .4)+3; q=W(s,l); h+= (fbm(q[0:1],q[2:3],14,77)[0]-.5)*4*math.sin(math.pi*t); return max(h,ALT+2.2 if abs(l)<15 else -99)
    a+=2;b-=2; sq=np.linspace(a-3,b+3,int((b-a)/12)); pts=np.array([[W(s,l,lomo(s,l,0)) for l in ls] for s in sq]); 
    for i in(0,-1): pass
    pts[:,0,1]-=1.5; pts[:,-1,1]-=3
    d1=np.gradient(pts,axis=0);d2=np.gradient(pts,axis=1); nn=np.cross(d2,d1); nn/=np.linalg.norm(nn,axis=-1)[...,None]; nn*=np.sign(nn[...,1:2]+1e-6); n2=fbm(pts[...,0],pts[...,2],17,131,3); vd=ss(.62,.82,nn[...,1])*ss(.35,.55,n2); col=C(196,184,168)*(1-vd[...,None])+C(140,190,92)*vd[...,None]
    q=len(sq)//4
    for j in range(4): i0=j*q; i1=len(sq) if j==3 else (j+1)*q+1; mete_roca('lomo',j,pts[i0:i1],nn[i0:i1],col[i0:i1],1500,vd[i0:i1])
    for i,(s,sg) in enumerate(((a-3,-1),(b+3,1))):
        # cara de roca con el arco, y dovelas alrededor
        p=Pieza(); T=fr(s)[1]; nf=V(T[0]*sg,.05,T[1]*sg); ext=[]
        for (x,y),t in zip(ar,np.linspace(1,0,15)):
            l=-26+50*t if False else 24-50*(1-t); ext.append((l,lomo(s,l,0)))
        ex=[(24,alto(s,24)-fr(s)[4]-3)]+[(l,lomo(s,l,0)) for l in np.linspace(24,-26,13)]+[(-26,alto(s,-26)-fr(s)[4]-3)]
        g=np.array([[W(s,ex[j][0],ex[j][1]) for j in range(15)],[W(s,(ex[j][0]+ar[j][0])/2,(ex[j][1]+ar[j][1]*1.02)/2)+V(T[0],0,T[1])*sg*(.7*math.sin(j*2.1)) for j in range(15)],[W(s,ar[j][0]*1.03,ar[j][1]*1.03) for j in range(15)]]); mete_roca('boca',i,g,np.tile(nf/np.linalg.norm(nf),(3,15,1)),np.tile(C(190,178,162),(3,15,1)),1500)
        for j in range(14):
            (x0,y0),(x1,y1)=ar[j],ar[j+1]; o=lambda x,y,e,d:W(s+sg*d,x*e,y*e); c=C(244,236,220)*(1. if j%2 else .9); p.cuad(o(x0,y0,1.0,.9),o(x1,y1,1.0,.9),o(x1,y1,1.11,.9),o(x0,y0,1.11,.9),c,n=nf); p.cuad(o(x0,y0,1.11,.9),o(x1,y1,1.11,.9),o(x1,y1,1.11,-.5),o(x0,y0,1.11,-.5),c*.9,n=V(0,1,0)); p.cuad(o(x0,y0,1.,.9),o(x1,y1,1.,.9),o(x1,y1,1.,-4),o(x0,y0,1.,-4),c*.7,n=V(0,-1,0))
        q0=W(s,0,ALT*1.11+.2)+V(T[0],0,T[1])*sg*.95; p.en(q0,ry=math.atan2(T[0]*sg,T[1]*sg)); p.caja(-2.4,2.4,0,1.5,-.4,.1,C(244,236,220)); p.pila.pop(); saca('bocap',i,p,W(s,0),1500)
    # túnel 2: galería abierta al mar con arcos
    a,b=M['tunel2']; a+=6;b-=6; n=int((b-a)/12); PIL=13.95
    for i in range(n):
        s0,s1=a+(b-a)*i/n,a+(b-a)*(i+1)/n; p=Pieza(); bl=C(246,238,222); z=fr(s0)[2]; no=V(z[0],0,z[1]); q=W(s0,PIL)
        # pilar y arco por delante y por dentro
        L=s1-s0; ar2=[(L*.10+L*.80*(1-math.cos(t))/2,4.2+2.6*math.sin(t)) for t in np.linspace(0,math.pi,9)]
        for d,sg in((0,1),(-.9,-1)):
            nn=no*sg; f=lambda u,y:W(s0+u,PIL+d,y); p.cuad(f(0,-.5),f(L*.10,-.5),f(L*.10,4.2),f(0,4.2),bl*(1 if sg>0 else .72),n=nn); p.cuad(f(L*.90,-.5),f(L,-.5),f(L,4.2),f(L*.90,4.2),bl*(1 if sg>0 else .72),n=nn); p.cuad(f(0,4.2),f(L*.10,4.2),f(L*.10,8.6),f(0,8.6),bl*(1 if sg>0 else .72),n=nn); p.cuad(f(L*.90,4.2),f(L,4.2),f(L,8.6),f(L*.90,8.6),bl*(1 if sg>0 else .72),n=nn)
            for j in range(8): (u0,y0),(u1,y1)=ar2[j],ar2[j+1]; p.cuad(f(u0,y0),f(u1,y1),f(u1,8.6),f(u0,8.6),bl*(1 if sg>0 else .72),n=nn)
        for j in range(8): (u0,y0),(u1,y1)=ar2[j],ar2[j+1]; p.cuad(W(s0+u0,PIL,y0),W(s0+u1,PIL,y1),W(s0+u1,PIL-.9,y1),W(s0+u0,PIL-.9,y0),bl*.62,n=V(0,-1,0))
        for u,sg in((L*.10,1),(L*.90,-1)): t=fr(s0)[1]; p.cuad(W(s0+u,PIL,-.5),W(s0+u,PIL-.9,-.5),W(s0+u,PIL-.9,4.2),W(s0+u,PIL,4.2),bl*.86,n=V(t[0]*sg,0,t[1]*sg))
        p.cuad(W(s0,PIL-.9,8.0),W(s1,PIL-.9,8.0),W(s1,-14.5,8.0),W(s0,-14.5,8.0),bl*.66,n=V(0,-1,0),luz=.12)
        for y,d in((8.6,.35),): p.cuad(W(s0,PIL+d,y),W(s1,PIL+d,y),W(s1,PIL+d,y+.7),W(s0,PIL+d,y+.7),bl*1.02,n=no); p.cuad(W(s0,PIL+d,y),W(s1,PIL+d,y),W(s1,PIL,y),W(s0,PIL,y),bl*.6,n=V(0,-1,0))
        t=fr(s0)[1]; p.en(W(s0,0,7.4),ry=fr(s0)[3]); p.caja(-14.4,13.1,0,.62,-.35,.35,bl*.82,sin='r'); p.pila.pop(); p.en(W(s0+L/2,0,7.75),ry=fr(s0)[3]); [p.caja(x-.9,x+.9,0,.2,-.25,.25,C(255,238,196),luz=1.6) for x in(-5,5)]; p.pila.pop()
        saca('galeria',i,p,W((s0+s1)/2,0),1100)
    sq=np.linspace(a-1,b+1,int((b-a)/12)); ls=np.linspace(-24,14.3,9); pts=np.array([[W(s,l,(alto(s,-24)-fr(s)[4])*(1-t)**1.5+9.3*(1-(1-t)**1.5)+ (fbm(W(s,l)[0:1],W(s,l)[2:3],12,78)[0]-.5)*2.5*math.sin(math.pi*t)) for l,t in zip(ls,np.linspace(0,1,9))] for s in sq]); d1=np.gradient(pts,axis=0);d2=np.gradient(pts,axis=1); nn=np.cross(d2,d1); nn/=np.linalg.norm(nn,axis=-1)[...,None]; nn*=np.sign(nn[...,1:2]+1e-6); n2=fbm(pts[...,0],pts[...,2],17,131,3); vd=ss(.6,.8,nn[...,1])*ss(.3,.5,n2); col=C(196,184,168)*(1-vd[...,None])+C(140,190,92)*vd[...,None]
    for j in range(2): h=len(sq)//2; i0=j*h; i1=len(sq) if j else h+1; mete_roca('lomo',10+j,pts[i0:i1],nn[i0:i1],col[i0:i1],1500,vd[i0:i1])
    for i,(s,sg) in enumerate(((a,-1),(b,1))):
        T=fr(s)[1]; p=Pieza(); bl=C(246,238,222); nf=V(T[0]*sg,0,T[1]*sg); p.en(W(s,0),ry=math.atan2(T[0]*sg,T[1]*sg)); k_=-1 if sg<0 else 1; x0,x1=sorted((-15.5*k_,14.4*k_)); p.caja(x0,x1,7.9,9.8,-.6,.5,bl); p.caja(-15.8*k_-.9,-15.8*k_+1.6,-.5,9.8,-.6,.5,bl) ; p.caja(14.2*k_-.8,14.2*k_+.8,-.5,9.8,-.6,.5,bl); p.pila.pop(); saca('bocag',i,p,W(s,0),1500)
# ---------------------------------------------------------------- roca suelta: arco y mesas
CAPAS=[C(206,112,76),C(236,160,112),C(190,96,66),C(244,184,136),C(214,122,84),C(228,146,100)]
def capa(y,n): k=(y*.16+n*1.4)%6; i=np.floor(k).astype(int); f=ss(.62,.95,k-i); A=np.array(CAPAS); return A[i%6]*(1-f[...,None])+A[(i+1)%6]*f[...,None]
def arco(k,s,anc,alt,gr,dl=0,ve=2200):
    na,nr=26,10; q=np.linspace(-.10,1.10,na)*math.pi; pts=np.zeros((na,nr+1,3)); r=R0(k+4); p0,t,z,ru,_=fr(s); y0=min(suelo_en(s,dl+anc),suelo_en(s,dl-anc),fr(s)[4])-3
    for i,a in enumerate(q):
        x=anc*math.cos(a); y=alt*math.sin(a) if 0<=a<=math.pi else -8*abs(math.sin(a))*3; e=gr*(1.0+.55*abs(math.cos(a))**2.2)*(.85+.22*math.sin(i*1.7+k)); dx=-math.sin(a); 
        nx,ny=math.cos(a),math.sin(a)*alt/anc; L=math.hypot(nx,ny); nx/=L;ny/=L
        for j in range(nr):
            b=j*math.tau/nr; w=e*(1+.22*math.sin(3*b+i*.9)+.12*math.sin(7*b-i)); pt=V((x+nx*math.cos(b)*w)+dl,y0+3+y+ny*math.cos(b)*w*.8,math.sin(b)*w*1.05); g=p0+z*pt[0]+t*pt[2]; pts[i,j]=V(g[0],pt[1],g[1])
        pts[i,nr]=pts[i,0]
    d1=np.gradient(pts,axis=0);d2=np.gradient(pts,axis=1); nn=np.cross(d1,d2); nn/=np.maximum(np.linalg.norm(nn,axis=-1),1e-9)[...,None]; ce=pts[:,:-1].mean(1,keepdims=True); nn*=np.sign(((pts-ce)*nn).sum(-1))[...,None]+1e-9; mete_roca('arcor',k,pts,nn,capa(pts[...,1],fbm(pts[...,0],pts[...,2],30,5)),ve)
def mesa(k,x,z,ra,al,sem,ve=5000,base=None):
    r=R0(sem); nr=22; y0=isla(x,z)-4 if base is None else base; f=r.normal(0,1,(5,2)); ph=r.uniform(0,6,5); pr=[(1.55,0),(1.28,.13),(1.08,.27),(1.0,.30),(.97,.52),(.90,.56),(.88,.80),(.80,.84),(.78,1.0),(.60,1.03),(.0,1.035)]; pts=np.zeros((len(pr),nr+1,3))
    for i,(q,h) in enumerate(pr):
        for j in range(nr): a=j*math.tau/nr; w=1+.13*sum(math.sin((m+2)*a+ph[m]) for m in range(4))/1.4+.05*math.sin(9*a+i*.6); pts[i,j]=V(x+math.sin(a)*ra*q*w,y0+al*h*(1+ .02*math.sin(3*a+i)),z+math.cos(a)*ra*q*w)
        pts[i,nr]=pts[i,0]
    d1=np.gradient(pts,axis=0);d2=np.gradient(pts,axis=1); nn=np.cross(d1,d2); nn/=np.maximum(np.linalg.norm(nn,axis=-1),1e-9)[...,None]; ce=V(x,0,z); nn*=np.sign(((pts-ce)*nn*V(1,0,1)).sum(-1)+nn[...,1]*.01+1e-9)[...,None]; nn[-1]=V(0,1,0);nn[-2]=V(0,1,0); mete_roca('mesa',k,pts,nn,capa(pts[...,1],fbm(pts[...,0],pts[...,2],60,5)*.6),ve)
def desierto():
    A=sum(M['arco'])/2; arco(0,A-60,24,27,6.0); arco(1,A+75,29,34,7.5); arco(2,en('desierto',.30),17,20,5,-58)
    k=0; r=R0(6)
    for f,l,ra,al in((.05,-190,46,70),(.13,-330,80,120),(.20,-150,30,58),(.27,-420,110,150),(.33,-170,38,84),(.42,-300,70,110),(.49,-140,24,66),(.55,-380,95,135),(.63,-180,42,92),(.70,-280,60,100),(.80,-160,34,78),(.86,-330,85,128),(.95,-190,40,86)):
        q=W(en('desierto',f),l); mesa(k,q[0],q[2],ra,al,k+30); k+=1
    for f,l,ra,al in((.22,150,16,40),(.36,190,22,56),(.60,160,14,46),(.90,170,18,52)): q=W(en('desierto',f),l); mesa(k,q[0],q[2],ra,al,k+30,base=-6); k+=1          # farallones en el mar
# ---------------------------------------------------------------- arcos con nombre
LET=['SALIDA','PLAYA SOLANA','CIUDAD BRISA','PUENTE DE LA BAHÍA','DESIERTO ROJO','CORNISA DEL VOLCÁN','BOSQUE HONDO','CAMPOS DE FLORES','PUERTO CAL']
def portico(k,s,fila,c,ancho=15.2):
    p=Pieza(); q=W(s,0); p.en(q,ry=fr(s)[3]+math.pi); w=C(246,246,248)
    for x in(-1,1):
        for dx,dz in((-.45,-.45),(.45,-.45),(.45,.45),(-.45,.45)): p.tubo([(x*ancho+dx,-1.5,dz),(x*ancho+dx,8.2,dz)],.10,5,w)
        for y in range(8):
            for (a,b) in(((-.45,-.45),(.45,-.45)),((.45,.45),(-.45,.45)),((-.45,.45),(-.45,-.45)),((.45,-.45),(.45,.45))): p.tubo([(x*ancho+a[0],y*1.02,a[1]),(x*ancho+b[0],y*1.02+1.02,b[1])],.05,3,w*.92,tapa=False)
        p.caja(x*ancho-.8,x*ancho+.8,-1.2,.5,-.8,.8,C(*c))
    p.caja(-ancho-.7,ancho+.7,7.0,7.2,-.6,.6,w*.9); p.caja(-ancho-.7,ancho+.7,10.4,10.6,-.6,.6,w*.9); p.caja(-ancho-.5,ancho+.5,7.2,10.4,-.42,.42,C(*c)*.72,sin='tf')
    for sg in(1,-1): z=.45*sg; x=ancho+.5; f=fila/9.; g=(fila+1)/9.; a=(-x*sg,x*sg); p.cuad((a[0],7.2,z),(a[1],7.2,z),(a[1],10.4,z),(a[0],10.4,z),C(255,255,255),n=(0,0,sg),uv2=[[0,g],[1,g],[1,f],[0,f]],mat='letrero')
    for x in(-1,1): p.tubo([(x*ancho,10.6,0),(x*ancho,13.4,0)],.05,4,w); p.cuad((x*ancho,12.2,0),(x*ancho,13.3,0),(x*ancho+1.8,13.2,0),(x*ancho+1.8,12.3,0),C(*c),n=(0,0,1),mece=np.array([0,0,1.,1.]),mat='hoja')
    p.pila.pop(); saca('portico',k,p,q,1500)
def grada(k,s,l,c):
    p=Pieza(); q=WS(s,l); p.en(q,ry=fr(s)[3]+math.pi/2*(1 if l<0 else -1)); r=R0(k+2); L=17; w=C(240,240,244)
    for f in range(6): p.caja(-L,L,0,.7+f*.62,-1-f*1.0,-f*1.0,w*.92,sin='af'); 
    pie=[C(238,190,150),C(214,160,120),C(150,104,76),C(246,206,170)]; ro=[C(236,70,60),C(250,200,60),C(60,130,210),C(250,250,250),C(90,190,110),C(240,120,170),C(250,140,50)]
    for f in range(6):
        for i in range(27):
            if r.random()<.12: continue
            x=-L+.7+i*1.22+r.uniform(-.2,.2); y=.7+f*.62; z=-.55-f*1.0; c1=ro[r.integers(7)]; h=r.uniform(.9,1.05); p.caja(x-.23,x+.23,y,y+.62*h,z-.14,z+.14,c1,sin='af'); p.bola((x,y+.78*h,z),.15,pie[r.integers(4)],5,4); 
            if r.random()<.3: [p.tubo([(x+u*.2,y+.5,z),(x+u*.38,y+1.05,z+.05)],.05,3,pie[0]) for u in(-1,1)]
    p.caja(-L,L,4.4,7.6,-6.2,-6.0,w*.8); [p.tubo([(x,0,-6.1),(x,7.8,-6.1),(x,7.6,.2)],.10,4,w) for x in(-L+.2,-L/3,L/3,L-.2)]; 
    for i in range(17): x=-L+i*2; cc=C(*c) if i%2 else C(250,250,250); p.cuad((x,7.9,-6.2),(x+2,7.9,-6.2),(x+2,7.3,.8),(x,7.3,.8),cc,n=(0,1,.1)); p.cuad((x,7.86,-6.2),(x+2,7.86,-6.2),(x+2,7.26,.8),(x,7.26,.8),cc*.6,n=(0,-1,-.1)); p.cuad((x,7.3,.8),(x+2,7.3,.8),(x+2,6.8,.82),(x,6.8,.82),cc*.95,n=(0,0,1))
    p.pila.pop(); saca('grada',k,p,q,900)
def meta():
    for k,s in enumerate((60.,float(M['arco'][0])+130,float(M['molinos'][0])+235)):
        portico(k,s,0,[(228,48,42),(228,48,42),(228,48,42)][k]); p=Pieza(); 
        # línea a cuadros
        q,t,z,ru,yr=fr(s); p.en((0,0,0)); 
        for i in range(22):
            for j in range(3): l=-11+i; u=s-1.5+j; p.cuad(W(u,l,.035),W(u,l+1,.035),W(u+1,l+1,.035),W(u+1,l,.035),C(250,250,250) if (i+j)%2 else C(26,26,30),n=(0,1,0))
        p.pila.pop(); saca('linea',k,p,W(s,0),400)
        if k==0: grada(0,s+34,-34,(228,60,50)); grada(1,s-22,-34,(50,120,210)); 
    k=10
    for z in range(8):
        s=float(F.zin[z])+(40 if z not in(2,) else 20); 
        if z==0: s=LAR-45
        portico(k,s,z+1,[(38,150,170),(60,90,190),(40,110,200),(214,96,40),(120,84,150),(40,130,70),(220,70,140),(40,110,200)][z]); k+=1
# ---------------------------------------------------------------- faro, espigón, cascada, crucero, avioneta
def faro():
    s=LAR-70; p=Pieza(); q=W(s,118); o=V(q[0],0,q[2]); r=R0(4)
    for k in range(70):          # espigón
        t=k/69; a=W(LAR-150+t*72,36+t*80+math.sin(t*9)*2); p.bola((a[0]+r.uniform(-4,4),r.uniform(-.8,1.0),a[2]+r.uniform(-4,4)),r.uniform(2.0,3.6),C(196,188,178)*r.uniform(.85,1.08),6,4,ruido=.35,sem=k,fac=True)
    for k in range(26): a=k*.242; p.bola((o[0]+math.sin(a)*9,.2+r.uniform(-.5,.8),o[2]+math.cos(a)*9),r.uniform(2.2,3.4),C(190,182,172)*r.uniform(.85,1.08),6,4,ruido=.35,sem=k+99,fac=True)
    w,ro=C(252,250,246),C(224,62,52); p.torno([(9,1.0),(8.6,2.2),(8.6,2.4)],14,C(226,216,200),c=o,tapa='r'); p.torno([(3.6,2.4,w),(3.3,7,w),(3.3,7,ro),(3.0,12,ro),(3.0,12,w),(2.7,17,w),(2.7,17,ro),(2.4,22,ro),(2.4,22,w),(2.2,25,w)],14,w,c=o); p.torno([(2.2,25),(3.3,26),(3.3,26.4)],14,C(70,80,92),c=o,tapa='r'); p.torno([(1.7,26.4),(1.7,29.6)],10,C(255,240,190),c=o,luz=1.5); [p.tubo([o+V(math.sin(a)*1.75,26.4,math.cos(a)*1.75),o+V(math.sin(a)*1.75,29.6,math.cos(a)*1.75)],.08,4,(60,66,76)) for a in np.arange(8)*.785]; p.torno([(2.1,29.6),(1.4,30.9),(.2,31.8),(.1,33)],12,ro,c=o); p.torno([(3.25,27.3),(3.25,27.4)],14,(70,80,92),c=o); [p.tubo([o+V(math.sin(a)*3.25,26.4,math.cos(a)*3.25),o+V(math.sin(a)*3.25,27.4,math.cos(a)*3.25)],.05,3,(70,80,92)) for a in np.arange(12)*.5236]
    saca('faro',0,p,o,5000)
def cascada(k,s,l,al):
    p0,t,z,ru,yr=fr(s); q=WS(s,l); nx,ny=15,9; sg=-1 if l<0 else 1; pts=np.zeros((ny,nx,3)); r=R0(k+60)
    # farallón cóncavo con el chorro en medio
    for i in range(ny):
        for j in range(nx):
            u=(j/(nx-1)-.5)*2; h=i/(ny-1); pr=(-5+7*u*u)+ (r.random()-.5)*2.6*(abs(u)>.2)-h*2.2; ll=l+sg*(6+pr*-1*-1 if False else (4-pr)); ss_=s+u*17; g=W(ss_,ll); pts[i,j]=V(g[0],q[1]-2+h*al*(1-.28*u*u)+(r.random()-.5)*1.6*(h>.1),g[2])
    d1=np.gradient(pts,axis=0);d2=np.gradient(pts,axis=1); nn=np.cross(d2,d1); nn/=np.linalg.norm(nn,axis=-1)[...,None]; no=V(-z[0]*sg,0,-z[1]*sg); nn*=np.sign((nn*no).sum(-1))[...,None]+1e-9; mete_roca('cascr',k,pts,nn,np.tile(C(176,170,164),(ny,nx,1)),1500)
    # tapa hacia atrás
    top=pts[-1]; back=np.array([V(*(W(s+(j/(nx-1)-.5)*40,l+sg*26))) for j in range(nx)]); back[:,1]=[max(suelo_en(s+(j/(nx-1)-.5)*40,l+sg*26),top[j,1]-7)-1 for j in range(nx)]; g=np.stack([top,(top+back)/2+V(0,1.5,0),back]); mete_roca('casct',k,g,np.tile(V(0,1,0),(3,nx,1)),np.tile(C(136,184,90),(3,nx,1)),1500,1.)
    p=Pieza(); w=3.1; f=lambda u,h,d:W(s+u,l+sg*(8.6-d))*V(1,0,1)+V(0,q[1]+h,0)
    H_=al-3.; pf=[(H_+.6,-3.0),(H_+.5,0),(H_-1.2,1.6),(H_*.55,2.5),(0.1,3.0)]; hh=0
    for i in range(4):
        (h0,d0),(h1,d1_)=pf[i],pf[i+1]; L=math.hypot(h0-h1,d0-d1_); 
        for u0,u1 in((-w,0),(0,w)): p.cuad(f(u0,h0,d0),f(u1,h0,d0),f(u1,h1,d1_),f(u0,h1,d1_),C(255,255,255),n=no+V(0,.3,0),uv2=[[u0,hh],[u1,hh],[u1,hh+L],[u0,hh+L]],mat='cae')
        hh+=L
    c=f(0,.12,6.2); 
    for a in range(12): p.tris([c,c+V(math.sin(a*.5236)*7.5,0,math.cos(a*.5236)*7.5),c+V(math.sin(a*.5236+.5236)*7.5,0,math.cos(a*.5236+.5236)*7.5)],[V(0,1,0)]*3,C(255,255,255),uv2=[[0,0],[1,0],[1,0]],mat='charca')
    for a in range(16): e=a*.3927; p.bola((c[0]+math.sin(e)*7.6,c[1]-.1,c[2]+math.cos(e)*7.6),r.uniform(.7,1.4),C(190,184,176)*r.uniform(.85,1.05),6,4,ruido=.35,sem=a,fac=True)
    saca('cascada',k,p,q,1000)
def barcos():
    p=Pieza(); w=C(252,252,254); q=W(en('ciudad',.35),620); o=V(q[0],0,q[2]); p.en(o,ry=fr(en('ciudad',.35))[3]+.25); L=150
    def nivel(y0,y1,a,b,wd,c,vent=True):
        p.caja(-wd,wd,y0,y1,a,b,c)
        if vent: [p.cuad((sg*(wd+.05),y0+.9,a+1),(sg*(wd+.05),y0+.9,b-1),(sg*(wd+.05),y1-.7,b-1),(sg*(wd+.05),y1-.7,a+1),C(70,110,140),n=(sg,0,0)) for sg in(1,-1)]
    pol=[(-13,-70),(13,-70),(14,-40),(14,30),(9,60),(0,80),(-9,60),(-14,30),(-14,-40)]
    for y0,y1,c,e in((-3,3,C(30,60,120),.94),(3,12,w,1.)):
        for i in range(9): a,b=pol[i],pol[(i+1)%9]; n=V(b[1]-a[1],0,-(b[0]-a[0])); n=n if n@V(a[0]+b[0],0,a[1]+b[1])>0 else -n; p.cuad((a[0]*e,y0,a[1]*e),(b[0]*e,y0,b[1]*e),(b[0],y1,b[1]),(a[0],y1,a[1]),c,n=n/np.linalg.norm(n))
    p.tris([(x,12,z) for i in range(1,8) for (x,z) in(pol[0],pol[i],pol[i+1])],[V(0,1,0)]*21,C(222,186,140)); 
    for i,(a,b,wd) in enumerate(((-62,48,12.5),(-60,44,12),(-56,40,11.4),(-50,34,10.6),(-40,24,9.4))): nivel(12+i*3.4,15.4+i*3.4,a,b,wd,w)
    for z in(-30,-12): p.torno([(4.2,29),(3.4,41)],10,C(236,70,56),c=(0,0,z),az=1.4); p.torno([(3.5,39),(3.3,41.2)],10,C(40,44,54),c=(0,0,z),az=1.4,tapa='r')
    for sg in(1,-1): [p.caja(sg*13.2-1,sg*13.2+1,11,13,z-4,z+4,C(250,150,50)) for z in(-40,-26,-12,2,16)]
    p.pila.pop(); saca('crucero',0,p,o,6000)
    # avioneta (el material la hace dar vueltas)
    p=Pieza(); p.mat='orbita'; re=C(236,66,54); ye=C(252,206,70); p.en((190,0,0)); p.torno([(.25,-4.6),(.7,-1.5),(.85,1.6),(.75,3.0),(.35,3.5)],8,re) if False else None
    pr=[(.18,-4.6),(.62,-1.6),(.82,1.2),(.78,2.8),(.30,3.4)]
    for i in range(4):
        for j in range(8): a,b=j*.785,(j+1)*.785; f=lambda r,z,q:V(math.sin(q)*r,math.cos(q)*r,z); p.cuad(f(pr[i][0],pr[i][1],a),f(pr[i][0],pr[i][1],b),f(pr[i+1][0],pr[i+1][1],b),f(pr[i+1][0],pr[i+1][1],a),re if i<3 else ye,n=np.array([f(1,0,a),f(1,0,b),f(1,0,b),f(1,0,a)]))
    for y in(-.4,1.6): p.caja(-5.4,5.4,y,y+.14,.6,2.2,ye)
    for x in(-3.4,3.4): p.caja(x-.05,x+.05,-.3,1.6,.9,1.0,C(80,70,60)); p.caja(x-.05,x+.05,-.3,1.6,1.8,1.9,C(80,70,60))
    p.caja(-1.9,1.9,.1,.22,-4.6,-3.6,ye); p.caja(-.06,.06,.1,1.6,-4.7,-3.6,re); p.caja(-1.3,1.3,-.08,.08,3.42,3.5,C(90,84,80)); p.bola((0,1.05,.2),.32,C(120,80,50),6,5)
    # pancarta
    for i in range(12): z0,z1=-8-i*1.6,-8-(i+1)*1.6; p.cuad((0,-1.1,z0),(0,1.3,z0),(0,1.3,z1),(0,-1.1,z1),C(255,255,255),n=(1,.2,0),uv2=[[1-i/12,1],[1-i/12,0],[1-(i+1)/12,0],[1-(i+1)/12,1]],mat='pancarta'); p.cuad((-.02,-1.1,z0),(-.02,1.3,z0),(-.02,1.3,z1),(-.02,-1.1,z1),C(255,255,255),n=(-1,.2,0),uv2=[[i/12,1],[i/12,0],[(i+1)/12,0],[(i+1)/12,1]],mat='pancarta')
    p.tubo([(0,.2,-4.6),(0,.1,-8)],.03,3,(90,90,90)); p.pila.pop()
    q=W(700,60); o=V(q[0],0,q[2]); 
    for mt,v,n,u,w_,c,i in p.malla(): S.mete('avion',0,f'{mt}|{o[0]:.0f}|{o[2]:.0f}|5000',v+V(0,58,0),n,u,w_,c,i)
# ---------------------------------------------------------------- texturas con letras
def texturas():
    from PIL import Image,ImageDraw,ImageFont,ImageFilter
    T='/home/claude/cardakar/texturas/'; fn=lambda z:ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-BoldOblique.ttf',z) 
    im=Image.new('RGB',(1024,1008)); d=ImageDraw.Draw(im); fo=[(214,40,36),(28,140,164),(52,84,186),(34,104,196),(206,92,34),(112,78,146),(34,122,64),(214,64,132),(34,104,196)]
    for k,t in enumerate(LET):
        y=k*112; c=fo[k]
        for j in range(112): f=j/111; d.line([(0,y+j),(1024,y+j)],fill=tuple(int(q*(1.18-.42*f)) if q*(1.18-.42*f)<255 else 255 for q in c))
        d.rectangle((0,y+4,1024,y+10),fill=(255,214,84)); d.rectangle((0,y+101,1024,y+107),fill=(255,214,84)); z=78
        while d.textlength(t,font=fn(z))>930: z-=2
        if k==0:
            for i in range(8):
                for j in range(4):
                    for x0 in(0,1024-8*22): d.rectangle((x0+i*22,y+12+j*22,x0+i*22+21,y+12+j*22+21),fill=(250,250,250) if (i+j)%2 else (24,24,28))
        d.text((516,y+60),t,font=fn(z),fill=(30,24,40),anchor='mm'); d.text((512,y+55),t,font=fn(z),fill=(255,252,240),anchor='mm')
    im.save(T+'i_letreros.png')
    # vallas publicitarias inventadas (2 × 4, 512 × 180 cada una)
    im=Image.new('RGB',(1024,720)); 
    def fondo(d,x,y,a,b): [d.line([(x,y+j),(x+512,y+j)],fill=tuple(int(a[q]+(b[q]-a[q])*j/179) for q in range(3))) for j in range(180)]
    A=[('LIMONADA MARINA',(255,226,96),(255,170,60),(40,120,90)),('HOTEL SOL Y PALMA',(90,190,230),(250,214,150),(255,255,255)),('CHIRINGUITO PACO',(250,110,90),(255,190,90),(255,250,240)),('CREMA SOLAR 50+',(255,250,235),(255,208,120),(220,80,50)),('RADIO OLA 98.7',(120,60,170),(240,90,150),(255,240,120)),('DESGUACES MANOLO',(60,70,90),(120,130,150),(255,196,60)),('HELADOS BRISA',(255,190,210),(255,240,245),(214,50,110)),('GASOLINERA FARO',(30,110,190),(110,200,235),(255,255,255))]
    for k,(t,a,b,c) in enumerate(A):
        x,y=(k%2)*512,(k//2)*180; g=Image.new('RGB',(512,180)); d=ImageDraw.Draw(g); fondo(d,0,0,a,b)
        if k==0: d.ellipse((380,20,500,140),fill=(255,240,120),outline=(230,190,40),width=8); [d.line([(440,80),(440+50*math.cos(q),80+50*math.sin(q))],fill=(240,205,70),width=5) for q in np.arange(8)*.785]
        if k==1: d.ellipse((60,40,140,120),fill=(255,236,120)); d.rectangle((0,140,512,180),fill=(40,130,180)); [d.arc((350+q*14,40+q*4,470,150),180,290,fill=(40,120,70),width=9) for q in range(3)]; d.line([(410,140),(424,60)],fill=(130,90,60),width=9)
        if k==2: [d.pieslice((q*64,-30,q*64+64,34),0,180,fill=(255,255,255) if q%2 else (230,60,50)) for q in range(8)]
        if k==3: d.rounded_rectangle((400,24,470,160),14,fill=(255,150,50)); d.rectangle((412,8,458,26),fill=(240,240,240)); d.ellipse((412,60,458,106),fill=(255,236,120))
        if k==4: [d.arc((-60-q*26,90-q*26,60+q*26,210+q*26),270,360,fill=(255,240,120),width=8) for q in range(1,6)]
        if k==5: d.ellipse((396,40,496,140),outline=(210,216,224),width=20); d.ellipse((430,74,462,106),fill=(210,216,224)); [d.rectangle((446+56*math.cos(q)-9,90+56*math.sin(q)-9,446+56*math.cos(q)+9,90+56*math.sin(q)+9),fill=(210,216,224)) for q in np.arange(8)*.785]
        if k==6: d.polygon([(420,170),(384,84),(456,84)],fill=(226,170,96)); d.ellipse((380,30,460,104),fill=(255,250,240)); d.ellipse((396,6,444,54),fill=(240,110,150))
        if k==7: d.polygon([(430,170),(410,60),(470,60),(450,170)],fill=(255,255,255)); d.rectangle((406,92,474,116),fill=(224,60,50)); d.polygon([(440,40),(512,0),(512,70)],fill=(255,246,170)); d.rectangle((416,34,464,60),fill=(224,60,50))
        z=56; mx=350 if k not in(1,2) else 470
        pal=t.split(' '); l1=pal[0] if len(pal)==2 else ' '.join(pal[:2]); l2=' '.join(pal[1:]) if len(pal)==2 else ' '.join(pal[2:])
        while max(d.textlength(l1,font=fn(z)),d.textlength(l2,font=fn(z)))>mx: z-=2
        cx=26 if k not in(1,2) else 256; an='lm' if k not in(1,2) else 'mm'
        for u,yy in((l1,66),(l2,66+z*1.12)): d.text((cx+4,yy+4),u,font=fn(z),fill=(30,30,46),anchor=an); d.text((cx,yy),u,font=fn(z),fill=c,anchor=an)
        im.paste(g,(x,y))
    im.save(T+'i_carteles.png')
    im=Image.new('RGB',(1024,128),(255,250,236)); d=ImageDraw.Draw(im); d.rectangle((0,0,1024,10),fill=(228,50,44)); d.rectangle((0,118,1024,128),fill=(228,50,44)); d.text((512,64),'¡BIENVENIDO A LA ISLA!',font=fn(72),fill=(228,50,44),anchor='mm'); im.save(T+'i_pancarta.png')
if __name__=='__main__':
    S.MAL.clear(); barreras(); puente(); tuneles(); desierto(); meta(); faro(); barcos()
    cascada(0,en('bosque',.18),-50,24); cascada(1,en('montana',.50),-20,30) if False else None; cascada(1,en('bosque',.80),-46,20)
    texturas(); S.guarda('obra')
