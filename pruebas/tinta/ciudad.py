#!/usr/bin/env python3
"""Levanta Tintalba: manzanas, casas, arcos, plaza, viaducto, puerto y ladera → /tmp/tinta/ciudad.json + .bin y sombras."""
import sys, pickle
from obra import *
R=np.random.default_rng(77); A=Malla(); RJ=json.load(open('/tmp/tinta/rejas.json')); LIM=[]; DUROS=[]; PONE=[]; CAB=[]
Mk=M; sP,sC,sA,sZ,sMi,sV,sB=[M[k] for k in('puerto','cuesta','arcos','plaza','mirador','viaducto','brujas')]
# línea de fachada a cada lado
LD=lisa([(0,17.5),(sC-60,17.5),(sC+80,19),(sA-60,19),(sA+40,15.2),(sZ-60,15.2),(sZ-25,17),(sZ+215,17),(sZ+240,16.5),(sMi,16.5),(sMi+30,18.5),(sV,18.5),(sV+40,15.5),(sB-20,15.5),(sB+20,15.4),(LAR-120,15.4),(LAR-40,17.5)])
LI=lisa([(0,20.),(sC-150,20.),(sC-110,17.5),(sC+80,19),(sA-60,19),(sA+40,15.2),(sZ-60,15.2),(sZ,16.5),(sMi,16.5),(sMi+30,17),(sV,17),(sV+40,15.5),(sB-20,15.5),(sB+20,15.4),(LAR-110,15.4),(LAR-60,20.)])
# ------------------------------------------------ atlas de fachadas
def cel(i,j,n=1,e=1.5): return ((i*256+e)/2048,(j*320+e)/2048,((i+n)*256-e)/2048,((j+1)*320-e)/2048)          # u0, v arriba, u1, v abajo
TIRA=dict(cornisa=(0,1920,1024,64),imposta=(0,1984,1024,32),zocalo=(0,2016,1024,32),sillar=(1024,1920,320,64),liso=(1344,1920,320,64),pared=(1664,1920,128,128),caja=(1792,1920,256,128))
def tir(n,w=None,k=0.):
    x,y,a,b=TIRA[n]; L=a/80; w=L if w is None else min(w,L); o=k*(L-w); return ((x+1+o*80)/2048,(y+1.)/2048,(x+(o+w)*80-1)/2048,(y+b-1.)/2048)
COL=[tuple(int(v*.62+w*.38) for v,w in zip(q,(250,238,212))) for q in [(252,244,222)]*5+[(246,236,204)]*4+[(244,240,232)]*3+[(238,206,150),(236,184,160),(226,160,132),(200,212,206),(206,212,176),(232,190,120),(216,146,112),(244,222,170),(222,206,196)]]
class Casa:
    """marco de una fachada: a = esquina izquierda vista desde la calle, e = hacia la derecha, n = hacia la calle"""
    def __init__(c,a,b,y0,n,sg,s0,s1,gr,tin,inc=(0,0)):
        c.a,c.y0,c.sg,c.s0,c.s1,c.gr=np.asarray(a,float),y0,sg,s0,s1,gr; d=np.asarray(b,float)-c.a; c.w=np.hypot(*d); c.e=d/c.w; c.n=np.array([-c.e[1],c.e[0]]); c.n*=np.sign(c.n@n) or 1; c.N=V(c.n[0],0,c.n[1]); c.t=lin(np.array(tin)/255.); c.inc=inc; c.ym=yr((s0+s1)/2)
    def p(c,u,v,d=0.):
        k=max(0,v)/20.; q=c.a+c.e*(u+c.inc[0]*k)+c.n*(d+c.inc[1]*k); return V(q[0],c.y0+v,q[1])
    def u2(c,u,v): return sh(1 if c.sg>0 else 2,np.array([c.s0+(c.s1-c.s0)*u/c.w]),np.array([c.y0+v-c.ym]),(c.s0+c.s1)/2)[0]
    def cara(c,u0,u1,v0,v1,uv,d=0.,so=1.,tin=None,mat='casa',gr=None,t0=0.,t1=1.):
        """rectángulo de fachada; t0,t1 = qué parte de la celda (de abajo a arriba)"""
        a,b,q,r=uv; h=r-b; vb,vt=r-h*t0,r-h*t1; t=c.t if tin is None else tin; A.quad(gr or c.gr,mat,[c.p(u0,v0,d),c.p(u1,v0,d),c.p(u1,v1,d),c.p(u0,v1,d)],[(a,vb),(q,vb),(q,vt),(a,vt)],[c.u2(u0,v0),c.u2(u1,v0),c.u2(u1,v1),c.u2(u0,v1)],(*t,so),c.N)
    def listel(c,u0,u1,v,h,vu,nom,so=1.,tapa=True,d=0.):
        """moldura que sobresale"""
        k=R.random(); uv=tir(nom,u1-u0,k); a,b,q,r=uv; x0,x1=u0-vu*.0,u1; A.quad(c.gr,'casa',[c.p(x0,v,d+vu),c.p(x1,v,d+vu),c.p(x1,v+h,d+vu),c.p(x0,v+h,d+vu)],[(a,r),(q,r),(q,b),(a,b)],[c.u2(x0,v),c.u2(x1,v),c.u2(x1,v+h),c.u2(x0,v+h)],(1,1,1,so),c.N); f=tir('zocalo',u1-u0,k)
        A.quad(c.gr,'casa',[c.p(x0,v,d),c.p(x1,v,d),c.p(x1,v,d+vu),c.p(x0,v,d+vu)],[(f[0],f[1]),(f[2],f[1]),(f[2],f[3]),(f[0],f[3])],c.u2((x0+x1)/2,v),(.8,.8,.8,0.),(0,-1,0))
        if tapa: A.quad(c.gr,'casa',[c.p(x0,v+h,d),c.p(x1,v+h,d),c.p(x1,v+h,d+vu),c.p(x0,v+h,d+vu)],[(f[0],f[1]),(f[2],f[1]),(f[2],f[3]),(f[0],f[3])],[c.u2(x0,v+h),c.u2(x1,v+h)]*2,(1.15,1.15,1.1,1.),(0,1,0))
        for x,sg in((x0,-1),(x1,1)): m=(a+(q-a)*min(1,vu/(u1-u0))); A.quad(c.gr,'casa',[c.p(x,v,d),c.p(x,v,d+vu),c.p(x,v+h,d+vu),c.p(x,v+h,d)],[(a,r),(m,r),(m,b),(a,b)],c.u2(x,v),(1,1,1,1.),V(c.e[0]*sg,0,c.e[1]*sg))
    def reja(c,nom,u0,u1,v0,v1,d,so=1.,frac=1.):
        x,y,w,h,_,_=RJ[nom]; A.quad(c.gr,'reja',[c.p(u0,v0,d),c.p(u1,v0,d),c.p(u1,v1,d),c.p(u0,v1,d)],[(x,y+h),(x+w*frac,y+h),(x+w*frac,y),(x,y)],[c.u2(u0,v0),c.u2(u1,v0),c.u2(u1,v1),c.u2(u0,v1)],(1,1,1,so),c.N)
    def canto(c,nom,u,v0,v1,d0,d1,so=1.,frac=1.,espejo=False):
        """lo que cuelga perpendicular a la fachada"""
        x,y,w,h,_,_=RJ[nom]; a,b=(x,x+w*frac) if not espejo else (x+w*frac,x); A.quad(c.gr,'reja',[c.p(u,v0,d0),c.p(u,v0,d1),c.p(u,v1,d1),c.p(u,v1,d0)],[(a,y+h),(b,y+h),(b,y),(a,y)],c.u2(u,v0),(1,1,1,so),V(*c.e[:1],0,c.e[1]))
    def balcon(c,u0,u1,v,k,f=.85):
        c.listel(u0,u1,v-.20,.22,f,'imposta',tapa=True); w=u1-u0
        c.reja(f'reja{k}',u0,u1,v+.02,v+1.05,f-.03,frac=min(1,w/3.2)); c.canto(f'reja{k}',u0+.02,v+.02,v+1.05,0,f,frac=f/3.2); c.canto(f'reja{k}',u1-.02,v+.02,v+1.05,0,f,frac=f/3.2)
        for u in((u0+.22,u1-.22) if w<4 else np.arange(u0+.3,u1-.1,1.6)): c.canto('mensula',u,v-.80,v-.20,0,.62,so=.6)
def tejado(c,H,fo,tipo,gr,al=None):
    """fo = fondo de la casa; devuelve el alto de la cumbrera"""
    w=c.w; at=lambda u,d,y:(lambda q:V(q[0],c.y0+y,q[1]))(c.a+c.e*(u+c.inc[0]*H/20)+c.n*(d+c.inc[1]*H/20)); tj=lin(np.array([(255,246,236),(236,214,196),(255,232,206),(214,200,196)][R.integers(4)])/255.); vo=.55
    def pano(P,uv,n,so=1.,mat='teja'): n=np.asarray(n,float); n/=np.linalg.norm(n); A.quad(gr,mat,P,uv,c.u2(w/2,H+1),(*tj,so),n)
    if tipo in('dos','piñon'):
        al=al or R.uniform(.38,.52)*min(fo,w if tipo=='piñon' else fo)
        if tipo=='dos':
            m=fo/2; L=math.hypot(m+vo,al); y=H-vo*al/m
            for sg in(1,-1): d0,d1=((vo,-m) if sg>0 else (-fo-vo,-m)); pano([at(-.12,d0,y),at(w+.12,d0,y),at(w+.12,d1,H+al),at(-.12,d1,H+al)],[(0,0),(w/4,0),(w/4,-L/4),(0,-L/4)],c.N*sg*al/m+V(0,1,0))
            A.quad(gr,'casa',[at(-.12,vo,y-.13),at(w+.12,vo,y-.13),at(w+.12,vo,y+.02),at(-.12,vo,y+.02)],[(0,.99),(.4,.99),(.4,.986),(0,.986)],c.u2(w/2,H),(.55,.5,.45,1.),c.N)
            for u,sg in((0,-1),(w,1)): q=tir('pared'); A.tri(gr,'casa',[at(u,0,H),at(u,-fo,H),at(u,-m,H+al)],[V(c.e[0]*sg,0,c.e[1]*sg)]*3,[(q[0],q[3]),(q[2],q[3]),((q[0]+q[2])/2,q[1])],[c.u2(u,H)]*3,[(*c.t,1.)]*3,[[0,1,2]] if (np.cross(at(u,-fo,H)-at(u,0,H),at(u,-m,H+al)-at(u,0,H))@V(c.e[0]*sg,0,c.e[1]*sg))<0 else [[0,2,1]])
            return H+al
        m=w/2; L=math.hypot(m+vo,al); y=H-vo*al/m
        for sg in(1,-1): u0=w+vo if sg>0 else -vo; pano([at(u0,.35,y),at(u0,-fo,y),at(m,-fo,H+al),at(m,.35,H+al)],[(0,0),(fo/4,0),(fo/4,-L/4),(0,-L/4)],V(c.e[0]*sg*al/m,1,c.e[1]*sg*al/m))
        q=cel(3,2); h=al; mt=lambda f:(q[0]+(q[2]-q[0])*f)          # triángulo con su ojo de buey
        P=[at(0,0,H),at(w,0,H),at(m,0,H+al)]; uvt=[(q[0],q[3]),(q[2],q[3]),((q[0]+q[2])/2,q[1])] if w<6 else [(q[0]-0,q[3]-.02),(q[2],q[3]-.02),((q[0]+q[2])/2,q[1])]
        uw=min(3.2,w*.42); hv=al*(1-uw/w); 
        c.cara(m-uw/2,m+uw/2,H,H+hv*.98,q,t0=.18,t1=.18+min(.8,hv/4.)); pr=tir('pared')
        for sg in(-1,1): u0=0 if sg<0 else w; u1=m+sg*uw/2; T=[at(u0,0,H),at(u1,0,H),at(u1,0,H+hv*.98)]; A.tri(gr,'casa',T,[c.N]*3,[(pr[0],pr[3]),(pr[2],pr[3]),(pr[2],pr[1])],[c.u2(u0,H),c.u2(u1,H),c.u2(u1,H+hv)],[(*c.t,1.)]*3,[[0,1,2]] if np.cross(T[1]-T[0],T[2]-T[0])@c.N<0 else [[0,2,1]])
        T=[at(m-uw/2,0,H+hv*.98),at(m+uw/2,0,H+hv*.98),at(m,0,H+al)]; A.tri(gr,'casa',T,[c.N]*3,[(pr[0],pr[3]),(pr[2],pr[3]),((pr[0]+pr[2])/2,pr[1])],[c.u2(m,H)]*3,[(*c.t,1.)]*3,[[0,1,2]] if np.cross(T[1]-T[0],T[2]-T[0])@c.N<0 else [[0,2,1]])
        return H+al
    if tipo=='mansarda':
        h=3.1; r=1.25; tk=lin(np.array([(255,240,226),(150,164,176),(232,206,186)][R.integers(3)])/255.); tj=tk
        F=[at(0,.25,H),at(w,.25,H),at(w,-fo,H),at(0,-fo,H)]; G=[at(r*.7,-r,H+h),at(w-r*.7,-r,H+h),at(w-r*.7,-fo+r,H+h),at(r*.7,-fo+r,H+h)]; E=[c.N,V(c.e[0],0,c.e[1]),-c.N,-V(c.e[0],0,c.e[1])]; di=[w,fo,w,fo]
        for k in range(4): j=(k+1)%4; pano([F[k],F[j],G[j],G[k]],[(0,0),(di[k]/4,0),(di[k]/4-.2,-h/3.6),(.2,-h/3.6)],E[k]+V(0,.45,0))
        pano(G,[(0,0),(w/5,0),(w/5,fo/5),(0,fo/5)],(0,1,0),mat='losa'); nb=max(1,int((w-1.4)/3.0)); q=cel(2,2)
        for i in range(nb):
            u=w*(i+.5)/nb; a=1.05; c2=c.t; cc=Casa.__new__(Casa); d0=.10; P=[at(u-a,d0,H+.25),at(u+a,d0,H+.25),at(u+a,d0,H+2.65),at(u-a,d0,H+2.65)]; A.quad(gr,'casa',P,[(q[0]+.013,q[3]),(q[2]-.013,q[3]),(q[2]-.013,q[1]+.028),(q[0]+.013,q[1]+.028)],[c.u2(u,H+k_) for k_ in(0,0,2,2)],(*c.t,1.),c.N); b=1.25
            for sg in(1,-1): A.quad(gr,'casa',[at(u+sg*a,d0,H+.25),at(u+sg*a,-1.4,H+.25),at(u+sg*a,-1.4,H+2.65),at(u+sg*a,d0,H+2.65)],[(q[0],q[3]),(q[0]+.02,q[3]),(q[0]+.02,q[1]),(q[0],q[1])],c.u2(u,H),(*c.t,1.),V(c.e[0]*sg,0,c.e[1]*sg)); pano([at(u+sg*b,d0+.25,H+2.55),at(u+sg*b,-1.9,H+2.55),at(u,-1.9,H+3.25),at(u,d0+.25,H+3.25)],[(0,0),(.5,0),(.5,-.35),(0,-.35)],V(c.e[0]*sg*.6,1,c.e[1]*sg*.6))
            T=[at(u-b,d0+.25,H+2.55),at(u+b,d0+.25,H+2.55),at(u,d0+.25,H+3.25)]; pc=tir('caja'); A.tri(gr,'casa',T,[c.N]*3,[(pc[0],pc[3]),(pc[2],pc[3]),((pc[0]+pc[2])/2,pc[1])],[c.u2(u,H+3)]*3,[(1,1,1,1.)]*3,[[0,1,2]] if np.cross(T[1]-T[0],T[2]-T[0])@c.N<0 else [[0,2,1]])
        return H+h
    # azotea: peto y suelo
    q=tir('liso'); c.cara(0,w,H,H+1.0,(q[0],q[1],q[2],q[3])); pano([at(0,0,H+.15),at(w,0,H+.15),at(w,-fo,H+.15),at(0,-fo,H+.15)],[(0,0),(w/5,0),(w/5,fo/5),(0,fo/5)],(0,1,0),mat='losa')
    for u,sg in((0,-1),(w,1)): A.quad(gr,'casa',[at(u,0,H),at(u,-fo,H),at(u,-fo,H+1),at(u,0,H+1)],[(q[0],q[3]),(q[2],q[3]),(q[2],q[1]),(q[0],q[1])],c.u2(u,H),(*c.t,1.),V(c.e[0]*sg,0,c.e[1]*sg))
    return H+1.
def chimenea(c,u,d,y,h=1.8,gr=None):
    at=lambda du,dd,y_:(lambda q:V(q[0],c.y0+y_,q[1]))(c.a+c.e*(u+du)+c.n*(d+dd)); q=tir('caja'); a,b=.42,.34; P=[(-a,b),(a,b),(a,-b),(-a,-b)]; E=[c.N,V(c.e[0],0,c.e[1]),-c.N,-V(c.e[0],0,c.e[1])]
    for k in range(4): j=(k+1)%4; A.quad(gr or c.gr,'casa',[at(*P[k],y),at(*P[j],y),at(*P[j],y+h),at(*P[k],y+h)],[(q[0],q[3]),(q[0]+.05,q[3]),(q[0]+.05,q[1]),(q[0],q[1])],c.u2(u,y),(.95,.80,.68,1.),E[k])
    A.quad(gr or c.gr,'casa',[at(x*1.25,z*1.25,y+h) for x,z in P],[(q[0],q[3]),(q[0]+.05,q[3]),(q[0]+.05,q[1]),(q[0],q[1])],c.u2(u,y),(.5,.42,.38,1.),(0,1,0))
VN=[(0,0),(1,0),(4,0),(5,0),(6,0),(7,0),(4,1)]; BA=[(2,0),(3,0)]; AZ=[(0,1),(1,1)]; GAL=[(2,1),(3,1)]; SI=[(0,2),(1,2)]; LAT=[(5,1),(6,1),(7,1),(4,2),(5,2),(5,1)]; TI=[(0,3),(2,3),(4,3),(6,3),(0,4),(2,4),(4,4),(6,4)]; PU=[(0,5),(1,5),(4,5),(5,5),(0,5),(5,5)]; BJ=[(2,5),(6,5),(7,5),(7,5)]
_ut=[-1]
def casa(s0,s1,sg,L,y_vec=(0,0),pis=None,com=.6,gr='casas',tipo=None,fo=11.,abajo=6.,est=None,dl=0.,fl=None,hb=None,pts=None,luz=None):
    """una casa entre s0 y s1. y_vec = altura absoluta de los vecinos (para no hacer medianeras que no se ven)"""
    sa,sb=(s0,s1) if sg>0 else (s1,s0)          # visto desde la calle, de izquierda a derecha: en la acera izquierda se avanza, en la derecha se retrocede
    pa,pb=(W(sa,sg*(float(L(sa))+dl)),W(sb,sg*(float(L(sb))+dl))) if pts is None else pts[:2]; n=-sg*IZ[int(np.mod((s0+s1)/2,LAR)//PASO)%N]; y0=float(max(yr(s0),yr(s1),yr((s0+s1)/2)))+.18; tin=COL[R.integers(len(COL))]; G=(gr,trozo((s0+s1)/2)); c=Casa(pa[[0,2]],pb[[0,2]],y0,n,sg,sa,sb,G,tin,(R.uniform(-.35,.35),R.uniform(-.30,.12))); w=c.w; q=.5; 
    if pts is not None: c.n=np.asarray(pts[2],float); c.N=V(c.n[0],0,c.n[1]); y0=c.y0=pts[3]; c.ym=y0
    if luz is not None: c.u2=lambda u,v:luz
    nb=max(1,int(round((w-2*q)/3.05))); bw=(w-2*q)/nb; fl=fl or R.uniform(3.55,3.95); hb=hb or R.uniform(4.1,4.5); pis=int(pis or R.integers(3,6)); est=est or R.choice(['normal','normal','normal','balcones','azulejo','galeria','sillar','sobrio'],p=[.2,.2,.1,.18,.10,.08,.07,.07])
    x0_,x1_=(-.6 if y_vec[0]>-90 else .3),(w+.6 if y_vec[1]>-90 else w-.3); ht_=min([hb+fl*(pis-1)-.3]+[q_-y0-1.4 for q_ in y_vec if q_>-90])
    if pts is None and max(y_vec)>-90: A.quad(G,'casa',[c.p(x0_,-3.,-.35),c.p(x1_,-3.,-.35),c.p(x1_,ht_,-.35),c.p(x0_,ht_,-.35)],[(tir('pared')[0]+.01,tir('pared')[3]-.01)]*4,c.u2(0,0),(.16,.13,.11,0.),c.N)          # tapa la rendija con la casa de al lado
    # zócalo hasta el suelo
    zb=float(min(yr(s0),yr(s1)))-y0-.6-(abajo if False else 0); A.quad(G,'muro',[c.p(0,zb),c.p(w,zb),c.p(w,0),c.p(0,0)],[(s0/6.4,-zb/6.4),(s0/6.4+w/6.4,-zb/6.4),(s0/6.4+w/6.4,0),(s0/6.4,0)],[c.u2(0,zb),c.u2(w,zb),c.u2(w,0),c.u2(0,0)],(.95,.92,.86,1.),c.N)
    H=hb+fl*(pis-1); qs=tir('sillar') if R.random()<.6 or est=='sillar' else tir('liso')
    for x0,x1 in((0,q),(w,w-q)):          # esquinas
        v=0
        while v<H-.05: v1=min(H,v+4.); u0,u1=x0,x1; f=(v1-v)/4.; A.quad(G,'casa',[c.p(u0,v),c.p(u1,v),c.p(u1,v1),c.p(u0,v1)],[(qs[0],qs[1]),(qs[0],qs[3]),(qs[0]+(qs[2]-qs[0])*f,qs[3]),(qs[0]+(qs[2]-qs[0])*f,qs[1])],[c.u2(u0,v),c.u2(u1,v),c.u2(u1,v1),c.u2(u0,v1)],(*c.t,1.),c.N); v=v1
    # planta baja
    i=0; cn=c.t
    while i<nb:
        u=q+i*bw
        if i+1<nb and R.random()<com:
            k=[z for z in range(8) if z!=_ut[0]][R.integers(7)]; _ut[0]=k; c.cara(u,u+2*bw,0,hb,cel(*TI[k],2)); 
            if R.random()<.62: 
                x,y,ww,hh,_,_=RJ[f'toldo{R.integers(4)}']; d1=1.7; A.quad(G,'reja',[c.p(u+.15,2.30,d1),c.p(u+2*bw-.15,2.30,d1),c.p(u+2*bw-.15,3.18,.12),c.p(u+.15,3.18,.12)],[(x,y+hh),(x+ww,y+hh),(x+ww,y),(x,y)],[c.u2(u,3.),c.u2(u+2*bw,3.),c.u2(u+2*bw,3.4),c.u2(u,3.4)],(1,1,1,1.),c.N*.5+V(0,.85,0))
            PONE.append(('tienda',k,s0+(s1-s0)*((u+bw)/w if sg>0 else 1-(u+bw)/w),sg)); i+=2; continue
        k=PU[R.integers(len(PU))] if R.random()<.55 else BJ[R.integers(len(BJ))]; c.cara(u,u+bw,0,hb,cel(*k)); i+=1
    c.listel(-.05,w+.05,hb-.16,.36,.20,'imposta')
    # pisos
    azul=AZ[R.integers(2)]; col=[R.integers(len(VN)) for _ in range(nb)]; rk=R.integers(3); gal=set()
    for p in range(1,pis):
        v=hb+(p-1)*fl; corr=est in('balcones','normal') and p==1 and R.random()<.45; ult=p==pis-1
        for i in range(nb):
            u=q+i*bw
            if est=='sillar': k=SI[(p+R.integers(2))%2]
            elif est=='azulejo': k=azul
            elif est=='sobrio': k=VN[0] if p<3 else (5,1)
            elif corr or (est=='balcones' and R.random()<.72) or (est=='normal' and R.random()<.22): k=BA[R.integers(2)]
            else: k=VN[col[i] if R.random()<.55 else R.integers(len(VN))]
            if est=='galeria' and nb>=2 and i in(nb//2-1,nb//2) and p<pis-(R.random()<.3): k=GAL[i%2]; gal.add((p,i))
            if (p,i) in gal:
                d=.75; c.cara(u,u+bw,v,v+fl,cel(*k),d=d)
                if i==nb//2-1: A.quad(G,'casa',[c.p(u,v,0),c.p(u,v,d),c.p(u,v+fl,d),c.p(u,v+fl,0)],[(cel(*k)[0],cel(*k)[3]),(cel(*k)[0]+.030,cel(*k)[3]),(cel(*k)[0]+.030,cel(*k)[1]),(cel(*k)[0],cel(*k)[1])],c.u2(u,v),(1,1,1,1.),-V(c.e[0],0,c.e[1]))
                else: A.quad(G,'casa',[c.p(u+bw,v,0),c.p(u+bw,v,d),c.p(u+bw,v+fl,d),c.p(u+bw,v+fl,0)],[(cel(*k)[0],cel(*k)[3]),(cel(*k)[0]+.030,cel(*k)[3]),(cel(*k)[0]+.030,cel(*k)[1]),(cel(*k)[0],cel(*k)[1])],c.u2(u,v),(1,1,1,1.),V(c.e[0],0,c.e[1]))
                if (p-1,i) not in gal and i==nb//2-1: c.listel(u-.05,u+2*bw+.05,v-.22,.26,d+.06,'imposta')
                if p==pis-1 and i==nb//2-1: pass
                continue
            f=cel(*k)
            if ult: b=(fl-.62)/fl; c.cara(u,u+bw,v,v+fl*b,f,t1=b); c.cara(u,u+bw,v+fl*b,v+fl,f,so=0.,t0=b)          # la sombra de la cornisa
            else: c.cara(u,u+bw,v,v+fl,f)
            if k in BA and not corr: c.balcon(u+bw/2-1.12,u+bw/2+1.12,v+.10,rk)
        if corr: 
            u=q; 
            while u<w-q-.3: u1=min(w-q,u+3.2); c.balcon(u,u1,v+.10,rk); u=u1
        elif p>1 and R.random()<.35 and est!='galeria': c.listel(0,w,v-.12,.22,.10,'imposta')
    if gal: 
        us=q+(nb//2-1)*bw; pt=max(p for p,_ in gal); v=hb+pt*fl; A.quad(G,'teja',[c.p(us-.1,v-.02,.95),c.p(us+2*bw+.1,v-.02,.95),c.p(us+2*bw+.1,v+.35,0),c.p(us-.1,v+.35,0)],[(0,0),(bw/2,0),(bw/2,-.3),(0,-.3)],c.u2(us,v),(1,.95,.9,1.),c.N*.4+V(0,1,0))
    # cornisa, tejado y medianeras
    c.listel(-.12,w+.12,H-.10,.78,.48,'cornisa'); HT=H+.66; tipo=tipo or R.choice(['dos','piñon','mansarda','azotea'],p=[.42,.20,.22,.16]); 
    if tipo=='piñon' and w>13: tipo='dos'
    cu=tejado(c,HT,fo,tipo,G); q0=c.a; at2=lambda u,d:(c.a+c.e*(u+c.inc[0]*HT/20)+c.n*(d+c.inc[1]*HT/20))
    for u,sg_,yv in((0,-1,y_vec[0]),(w,1,y_vec[1])):
        vb=max(yv-y0-1.,-abajo-2.); 
        if vb>=HT-.2: continue
        nd=max(1,int(round(fo/3.4))); dw=fo/nd; v=HT; 
        while v>vb+.05:
            v0=max(vb,v-fl)
            for k in range(nd):
                f=cel(*(LAT[R.integers(len(LAT))])) if v0>0 else tir('pared'); d0,d1=-k*dw,-(k+1)*dw; tt=(v-v0)/fl if v0>0 else 1.; A.quad(G,'casa',[c.p(u,v0,d0),c.p(u,v0,d1),c.p(u,v,d1),c.p(u,v,d0)],[(f[0],f[3]),(f[2],f[3]),(f[2],f[3]-(f[3]-f[1])*tt),(f[0],f[3]-(f[3]-f[1])*tt)],[c.u2(u,v0)]*2+[c.u2(u,v)]*2,(*c.t,1.),V(c.e[0]*sg_,0,c.e[1]*sg_))
            v=v0
    # trasera (se ve desde las calles de abajo)
    nd=max(1,int(round(w/3.3))); v=HT; vb=-abajo-8
    while v>vb:
        v0=max(vb,v-fl*2)
        for k in range(nd): f=cel(*((5,1) if (k+int(v))%3 else (6,1))); u0,u1=w*k/nd,w*(k+1)/nd; v00=v0
        f=cel(*LAT[R.integers(len(LAT))]); A.quad(G,'casa',[c.p(0,v0,-fo),c.p(w,v0,-fo),c.p(w,v,-fo),c.p(0,v,-fo)],[(f[0],f[3]),(f[2],f[3]),(f[2],f[1]),(f[0],f[1])],c.u2(w/2,HT),(*(c.t*.92),1.),-c.N); v=v0
    if tipo in('dos','piñon') and R.random()<.75: chimenea(c,R.uniform(.2,.8)*w if tipo=='dos' else w*.22,-fo*R.uniform(.30,.6),HT+(cu-HT)*.45,2.4)
    if R.random()<.5: k=R.integers(2); u=R.uniform(.25,.75)*w; c.reja(f'antena{k}',u-.8,u+.8,cu-.5,cu+1.9,-fo*.5)
    if R.random()<.16 and w>7: c.canto('hotel' if R.random()<.5 else 'cine',R.choice([.35,w-.35]),hb+.6,hb+.6+(4.2 if R.random()<.5 else 3.4),.12,1.35)
    elif R.random()<.30: c.canto(['m_gato','m_bota','m_llave'][R.integers(3)],R.uniform(.3,.7)*w,2.9,4.1,.05,1.15)
    if R.random()<.45: u=R.choice([.3,w-.3]); c.canto('farol',u,3.2,4.5,.02,1.3,espejo=True)
    if R.random()<.14: c.reja('hiedra',.2,2.4,H-3.,H+.1,.06)
    P=[c.a,c.a+c.e*w,c.a+c.e*w-c.n*fo,c.a-c.n*fo]; bulto([p+c.n*.45 if k<2 else p for k,p in enumerate(P)],y0+HT)
    if cu-HT>.8 and tipo!='piñon': a,b=.28,.72; bulto([c.a-c.n*fo*a,c.a+c.e*w-c.n*fo*a,c.a+c.e*w-c.n*fo*b,c.a-c.n*fo*b],y0+HT+(cu-HT)*.55); bulto([c.a-c.n*fo*.45,c.a+c.e*w-c.n*fo*.45,c.a+c.e*w-c.n*fo*.55,c.a-c.n*fo*.55],y0+cu)
    if tipo=='piñon': bulto([c.a+c.e*w*.25,c.a+c.e*w*.75,c.a+c.e*w*.75-c.n*fo,c.a+c.e*w*.25-c.n*fo],y0+HT+(cu-HT)*.5); bulto([c.a+c.e*w*.45,c.a+c.e*w*.55,c.a+c.e*w*.55-c.n*fo,c.a+c.e*w*.45-c.n*fo],y0+cu)
    return y0+HT

# ------------------------------------------------ hileras de casas y callejones
def callejon(s0,s1,sg,L,sube=True,gr='casas'):
    """hueco entre dos casas con escalera y una fachada al fondo"""
    n=9; dp=1.5; h=.62 if sube else -.0; G=(gr,trozo((s0+s1)/2)); sm=(s0+s1)/2; L0=float(L(sm)); y0=float(yr(sm))+.16; tr=2 if sg<0 else 1
    a,b=W(s0,sg*L0),W(s1,sg*L0); n_=sg*IZ[int(np.mod(sm,LAR)//PASO)%N]; q=lambda k,d,y:(lambda p:V(p[0],y,p[2]))((a if k==0 else b)+V(n_[0],0,n_[1])*d)
    wd=np.linalg.norm((b-a)[[0,2]]); y=y0
    for k in range(n):
        d0,d1=k*dp,(k+1)*dp; so=1.; y1=y+h
        if h: A.quad(G,'muro',[q(0,d0,y),q(1,d0,y),q(1,d0,y1),q(0,d0,y1)],[(0,0),(wd/6.4,0),(wd/6.4,-h/6.4),(0,-h/6.4)],sh(tr,[sm],[y1-y0+1])[0],(1.0,.95,.86,1.),-V(n_[0],0,n_[1]))
        A.quad(G,'losa',[q(0,d0,y1),q(1,d0,y1),q(1,d1,y1),q(0,d1,y1)],[(0,d0/5),(wd/5,d0/5),(wd/5,d1/5),(0,d1/5)],sh(tr,[sm],[y1-y0+1])[0],(1,.97,.90,1.),(0,1,0)); y=y1
    f=cel(3,5) if R.random()<.6 else cel(*[(0,5),(4,5)][R.integers(2)]); t=lin(np.array(COL[R.integers(len(COL))])/255.); v=y; D=n*dp; k=0; tp=y+R.uniform(9,15)
    while v<tp: A.quad(G,'casa',[q(0,D,v),q(1,D,v),q(1,D,v+4),q(0,D,v+4)],[(f[0] if sg<0 else f[2],f[3]),(f[2] if sg<0 else f[0],f[3]),(f[2] if sg<0 else f[0],f[1]),(f[0] if sg<0 else f[2],f[1])][::1] if False else [(f[0],f[3]),(f[2],f[3]),(f[2],f[1]),(f[0],f[1])] if sg>0 else [(f[2],f[3]),(f[0],f[3]),(f[0],f[1]),(f[2],f[1])],sh(tr,[sm],[v-y0+4])[0],(*t,1.),-V(n_[0],0,n_[1])); f=cel(*VN[R.integers(len(VN))]); v+=4
    A.quad(G,'teja',[q(0,D-.6,v-.2),q(1,D-.6,v-.2),q(1,D+5,v+2.6),q(0,D+5,v+2.6)],[(0,0),(wd/4,0),(wd/4,-1.5),(0,-1.5)],sh(tr,[sm],[40])[0],(1,.95,.9,1.),-V(n_[0],0,n_[1])*.45+V(0,1,0)); P=[(a+V(n_[0],0,n_[1])*D)[[0,2]],(b+V(n_[0],0,n_[1])*D)[[0,2]],(b+V(n_[0],0,n_[1])*(D+9))[[0,2]],(a+V(n_[0],0,n_[1])*(D+9))[[0,2]]]; bulto(P,v)
    if R.random()<.7: y2=y0+R.uniform(8,11); puentecillo(s0-.4,s1+.4,sg,L0+R.uniform(2.,5.),y2,G)
def puentecillo(s0,s1,sg,l0,y,G):
    """arco volado entre dos casas del callejón"""
    c0=W(s0,sg*l0,y,True); c1=W(s1,sg*l0,y,True); tr=2 if sg<0 else 1; sm=(s0+s1)/2; n_=IZ[int(np.mod(sm,LAR)//PASO)%N]*sg; e=c1-c0; w=np.linalg.norm(e); m=8; u2=sh(tr,[sm],[y-float(yr(sm))])[0]; q=tir('sillar')
    for d,no in((0,-1),(1.6,1)):
        for k in range(m): x0,x1=k/m,(k+1)/m; f=lambda x:-1.9*(abs(2*x-1)**2.2); D=V(n_[0],0,n_[1])*d; A.quad(G,'muro',[c0+e*x0+D+V(0,f(x0),0),c0+e*x1+D+V(0,f(x1),0),c0+e*x1+D+V(0,1.1,0),c0+e*x0+D+V(0,1.1,0)],[(x0*w/6.4,-f(x0)/6.4),(x1*w/6.4,-f(x1)/6.4),(x1*w/6.4,-1.1/6.4),(x0*w/6.4,-1.1/6.4)],u2,(1,.96,.88,1.),V(n_[0],0,n_[1])*no)
    D=V(n_[0],0,n_[1])*1.6; A.quad(G,'losa',[c0+V(0,1.1,0),c1+V(0,1.1,0),c1+D+V(0,1.1,0),c0+D+V(0,1.1,0)],[(0,0),(w/5,0),(w/5,.32),(0,.32)],u2,(1,1,1,1.),(0,1,0))
    for k in range(m): x0,x1=k/m,(k+1)/m; f=lambda x:-1.9*(abs(2*x-1)**2.2); A.quad(G,'muro',[c0+e*x0+V(0,f(x0),0),c0+e*x1+V(0,f(x1),0),c0+e*x1+D+V(0,f(x1),0),c0+e*x0+D+V(0,f(x0),0)],[(x0,0),(x1,0),(x1,.25),(x0,.25)],u2,(.8,.76,.7,0.),(0,-1,0))
def hilera(s0,s1,sg,L,com=.6,pis=(3,6),hueco=.16,an=(7.5,14.5),est=None,tipo=None,abajo=6.,sube=None,fo=11.,gr='casas',al=1.):
    pl=[]; s=s0; kk=1.
    while s<s1-4:
        w=R.uniform(*an); m=(s+w/2); esc=1-sg*float(L(m))*float(np.interp(np.mod(m,LAR),SS,CU)); w_s=w/np.clip(esc,.55,1.7); w_s=min(w_s,s1-s) if s1-s-w_s>5 else s1-s; pl.append(['c',s,s+w_s,int(R.integers(*pis)),R.uniform(4.1,4.5),R.uniform(3.5,3.95)*al]); s+=w_s
        if R.random()<hueco and s1-s>16 and len(pl)>1: g=R.uniform(4.6,6.2)/np.clip(esc,.55,1.7); pl.append(['g',s,s+g,0,0,0]); s+=g
    top=[float(max(yr(q[1]),yr(q[2]),yr((q[1]+q[2])/2)))+.18+q[4]+q[5]*(q[3]-1)+.66 if q[0]=='c' else -99. for q in pl]
    for i,q in enumerate(pl):
        a=top[i-1] if i else -99.; b=top[i+1] if i+1<len(pl) else -99.
        if q[0]=='c': casa(q[1],q[2],sg,L,(a,b) if sg>0 else (b,a),pis=q[3],com=com,gr=gr,tipo=None if tipo is None else tipo[R.integers(len(tipo))],est=None if est is None else est[R.integers(len(est))],hb=q[4],fl=q[5],abajo=abajo,fo=fo)
        else: callejon(q[1],q[2],sg,L,R.random()<.75 if sube is None else sube,gr)
