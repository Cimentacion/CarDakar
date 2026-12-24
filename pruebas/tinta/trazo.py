#!/usr/bin/env python3
"""Papel, tinta y aguada: dibuja formas con línea de pulso irregular y color que mancha. Medidas en metros, y hacia arriba.
Sale RGBA: RGB = dibujo, A = cuánto coge el color de la pared (1 pared, 0 lo que ya tiene su color)."""
import numpy as np, math, cv2, cairocffi as cairo
TIN=(50,36,30)
_FU={}
def _letra(nom,negra):
    """contornos de una letra, ya aplanados: (lista de polígonos, alto, avance)"""
    if (nom,negra) in _FU: return _FU[nom,negra]
    import subprocess,freetype
    ru,ix=subprocess.run(['fc-match','-f','%{file}|%{index}',nom+(':bold' if negra else '')],capture_output=True,text=True).stdout.split('|'); fa=freetype.Face(ru,int(ix)&0xffff); fa.set_char_size(64*100); me={}
    def g(ch):
        if ch not in me:
            fa.load_char(ch,freetype.FT_LOAD_NO_BITMAP|freetype.FT_LOAD_NO_HINTING); o=fa.glyph.outline; P=[]; act=[]
            def mv(a,_): act.clear(); act.append((a.x,a.y)); P.append(list(act))
            def ln(a,_): P[-1].append((a.x,a.y))
            def cu2(c,b,_): a=P[-1][-1]; [P[-1].append(((1-t)**2*a[0]+2*t*(1-t)*c.x+t*t*b.x,(1-t)**2*a[1]+2*t*(1-t)*c.y+t*t*b.y)) for t in(.25,.5,.75,1.)]
            def cu3(c,d,b,_): a=P[-1][-1]; [P[-1].append(((1-t)**3*a[0]+3*t*(1-t)**2*c.x+3*t*t*(1-t)*d.x+t**3*b.x,(1-t)**3*a[1]+3*t*(1-t)**2*c.y+3*t*t*(1-t)*d.y+t**3*b.y)) for t in(.2,.4,.6,.8,1.)]
            o.decompose(None,mv,ln,cu2,cu3); P=[np.array(p,float) for p in P if len(p)>2]; me[ch]=(P,max([p[:,1].max() for p in P],default=1.),fa.glyph.advance.x)
        return me[ch]
    _FU[nom,negra]=g; return g
def fb(h,w,e,sem,o=4):
    r=np.random.default_rng(sem); t=np.zeros((h,w),np.float32); a=.5; q=0
    for k in range(o):
        s=max(2.,e/2**k); g=r.random((int(h/s)+4,int(w/s)+4)).astype(np.float32); G=cv2.resize(g,None,fx=s,fy=s,interpolation=cv2.INTER_CUBIC); oy,ox=r.integers(0,max(1,G.shape[0]-h)),r.integers(0,max(1,G.shape[1]-w)); t+=a*G[oy:oy+h,ox:ox+w]; q+=a; a*=.5
    return t/q
def fbt(n,e,sem,o=4):
    """ruido que casa por los bordes; e = celdas por lado en la primera octava"""
    r=np.random.default_rng(sem); t=np.zeros((n,n),np.float32); a=.5;q=0
    for k in range(o):
        c=int(e*2**k); 
        if c>n//2: break
        g=r.random((c,c)).astype(np.float32); g=np.pad(g,3,mode='wrap'); G=cv2.resize(g,None,fx=n/c,fy=n/c,interpolation=cv2.INTER_CUBIC); p=int(round(3*n/c)); t+=a*G[p:p+n,p:p+n]; q+=a; a*=.5
    return t/q
class Hoja:
    def __init__(s,W,H,ppm=80,sem=1,casa=False,vacia=False):
        s.casa=casa; s.vacia=vacia; s.W,s.H,s.k=W,H,ppm; s.R=np.random.default_rng(sem); s.sem=sem; n=lambda:cairo.ImageSurface(cairo.FORMAT_ARGB32,W,H)
        s.sc,s.sm,s.si,s.sa=n(),n(),n(),n(); s.c,s.m,s.i,s.a=[cairo.Context(q) for q in(s.sc,s.sm,s.si,s.sa)]
        for q,v in((s.c,.96),(s.m,1.),(s.a,1.)):
            if not(vacia and q is s.c): q.set_source_rgb(v,v,v); q.paint()
        s.o=(0,0)
    def celda(s,x,y,w,h):
        """a partir de aquí se dibuja en esa celda (píxeles, arriba-izquierda) y no se sale de ella"""
        s.o=(x,y+h); s.cw,s.ch=w/s.k,h/s.k
        for q in(s.c,s.m,s.i,s.a): q.reset_clip(); q.rectangle(x,y,w,h); q.clip()
    def _p(s,P): P=np.asarray(P,float); return np.stack([s.o[0]+P[:,0]*s.k,s.o[1]-P[:,1]*s.k],1)
    def _pulso(s,P,am,cada=9.,cerrar=False):
        """remuestrea y tuerce un poco"""
        if cerrar: P=np.r_[P,P[:1]]
        d=np.r_[0,np.cumsum(np.hypot(*np.diff(P,axis=0).T))]; L=d[-1]
        if L<1: return P
        n=max(2,int(L/cada)+1); t=np.unique(np.r_[np.linspace(0,L,n),d]); Q=np.stack([np.interp(t,d,P[:,0]),np.interp(t,d,P[:,1])],1); f=s.R.uniform(0,6.28,6); w=lambda a,b,c:np.sin(t*.043+f[a])*.5+np.sin(t*.11+f[b])*.32+np.sin(t*.27+f[c])*.18; return Q+am*np.stack([w(0,1,2),w(3,4,5)],1)
    def _cam(s,q,P): q.move_to(*P[0]); [q.line_to(*p) for p in P[1:]]; q.close_path()
    def pinta(s,P,col,am=1.1,pared=None,al=1.):
        """mancha de color; pared = cuánto coge el tinte (por defecto nada)"""
        Q=s._pulso(s._p(P),am,cerrar=True); s.c.set_source_rgba(*[v/255 for v in col],al); s._cam(s.c,Q); s.c.fill(); s.a.set_source_rgba(*([pared or 0.]*3),al); s._cam(s.a,Q); s.a.fill()
    def aguada(s,P,k=.72,am=1.4,tono=(1.,.96,.88)):
        """capa de sombra transparente"""
        Q=s._pulso(s._p(P),am,cerrar=True); s.m.set_operator(cairo.OPERATOR_MULTIPLY); s.m.set_source_rgb(*[min(1,k*(1+(1-t)*-1.2*(1-k))) for t in tono]); s._cam(s.m,Q); s.m.fill(); s.m.set_operator(cairo.OPERATOR_OVER)
    def linea(s,P,w=.042,am=.9,cerrar=False,pasa=.0,al=1.,col=None):
        """trazo de pluma: el grosor cambia y las puntas afinan; pasa = cuánto se pasa de la esquina (m)"""
        P=np.asarray(P,float)
        if pasa and not cerrar: a,b=P[0]-P[1],P[-1]-P[-2]; P=P.copy(); P[0]=P[0]+a/max(1e-6,np.hypot(*a))*pasa*s.R.uniform(.2,1.4); P[-1]=P[-1]+b/max(1e-6,np.hypot(*b))*pasa*s.R.uniform(.2,1.4)
        Q=s._pulso(s._p(P),am,7.,cerrar); d=np.r_[0,np.cumsum(np.hypot(*np.diff(Q,axis=0).T))]; f=s.R.uniform(0,6.28,3); g=w*s.k*(.80+.26*np.sin(d*.031+f[0])+.17*np.sin(d*.083+f[1])+.10*np.sin(d*.19+f[2]))
        if not cerrar: L=d[-1]; g*=np.clip(.45+np.minimum(d,L-d)/(w*s.k*5+1e-6)*.55,0,1)
        g=np.maximum(g,.55); T=np.gradient(Q,axis=0); T/=np.maximum(np.hypot(*T.T),1e-6)[:,None]; Nn=np.stack([-T[:,1],T[:,0]],1)*g[:,None]/2; c=col or TIN; q=s.i if col is None else s.i; q.set_source_rgba(*[v/255 for v in c],al)
        for i in range(len(Q)-1): q.move_to(*(Q[i]+Nn[i])); q.line_to(*(Q[i+1]+Nn[i+1])); q.line_to(*(Q[i+1]-Nn[i+1])); q.line_to(*(Q[i]-Nn[i])); q.close_path()
        q.fill()
        for i in(0,-1): q.arc(*Q[i],g[i]/2,0,6.3); q.fill()
    def forma(s,P,col,w=.042,am=.9,pared=None,pasa=.02,lados=None):
        """color + contorno"""
        s.pinta(P,col,am*.8,pared); P=np.asarray(P,float); n=len(P)
        if n>8: s.linea(P,w,am,cerrar=True); return
        for i in range(n):
            if lados is None or i in lados: s.linea([P[i],P[(i+1)%n]],w,am,pasa=pasa)
    def rec(s,x,y,an,al_,col,**k): s.forma(R4(x,y,an,al_),col,**k)
    def raya(s,P,n,w=.016,al=.55):
        """rayado de sombra: n líneas inclinadas dentro del rectángulo (x,y,w,h)"""
        x,y,a,b=P
        for i in range(n): t=(i+s.R.uniform(-.25,.25))/n; x0=x+a*t; s.linea([(x0,y+b*s.R.uniform(0,.1)),(min(x+a,x0+b*.22),y+b*s.R.uniform(.85,1))],w,.6,al=al)
    def texto(s,t,x,y,h,col,fuente='Comic Relief',negra=True,centro=True,am=.8,sep=0.,ancho=None,contorno=None):
        """letras a mano: el contorno de la letra, torcido"""
        import freetype
        F=_letra(fuente,negra); al,av=F('H')[1:]; av=0; Q=[]
        for ch in t: P,_,a=F(ch); Q.append((P,av)); av+=a
        e=h*s.k/al; ex=e if ancho is None or av*e<=ancho*s.k else ancho*s.k/av; x0,y0=s._p([(x,y)])[0]; x0-=av*ex/2 if centro else 0; f=s.R.uniform(0,6.28,4); L=[]
        for P,o in Q:
            for p in P: a=(p[:,0]+o)*ex; b=-p[:,1]*e; L.append(np.stack([x0+a+am*(np.sin(b*.3+a*.05+f[0])+.5*np.sin(a*.21+f[1])),y0+b+am*(np.sin(a*.09+f[2])*1.2+.5*np.sin(b*.4+f[3]))],1))
        for ctx,cc in((s.c,[v/255 for v in col]),(s.a,(0,0,0))):
            ctx.new_path(); ctx.set_fill_rule(cairo.FILL_RULE_WINDING)
            for p in L: s._cam(ctx,p)
            if contorno and ctx is s.c: ctx.set_source_rgb(*[v/255 for v in contorno]); ctx.set_line_width(h*s.k*.16); ctx.stroke_preserve()
            ctx.set_source_rgb(*cc); ctx.fill()
    def sale(s,manchas=.13,borde=.30):
        g=lambda q:np.frombuffer(bytes(q.get_data()),np.uint8).reshape(s.H,s.W,4)[...,[2,1,0,3]].astype(np.float32)/255
        c,m,i,a=g(s.sc),g(s.sm),g(s.si),g(s.sa); p=32 if s.casa else 0; fb_=fb
        if p: c,m,i,a=[np.pad(q,((p,p),(p,p),(0,0)),mode='wrap') for q in(c,m,i,a)]; fb_=lambda h,w,e,sem,o=4:np.pad(fbt(s.W,max(2,round(s.W/e)),sem,o),p,mode='wrap')
        Hh,Ww=c.shape[:2]
        if s.vacia: c=np.concatenate([c[...,:3]+(1-c[...,3:])*.0,c[...,3:]],2)
        C_=c[...,:3]; A=a[...,0]; V_=c[...,3]
        # la aguada: se va del borde, se encharca en las orillas y granula
        n1=fb_(Hh,Ww,90,s.sem+11); n2=fb_(Hh,Ww,22,s.sem+12,3); gr=fb_(Hh,Ww,4,s.sem+13,2); u,v=np.meshgrid(np.arange(Ww,dtype=np.float32),np.arange(Hh,dtype=np.float32)); dx,dy=(n2-.5)*3.2,(fb_(Hh,Ww,22,s.sem+14,3)-.5)*3.2; re=lambda q,f=1.:cv2.remap(q,u+dx*f,v+dy*f,cv2.INTER_LINEAR,borderMode=cv2.BORDER_REFLECT); C_=re(C_); A=re(A); M_=re(m[...,:3],1.6); V_=re(V_)
        if s.vacia: C_=C_/np.maximum(V_,1e-3)[...,None]
        T=np.clip(C_,0,1)*M_; bl=lambda q,k:cv2.GaussianBlur(q,(0,0),k)
        if s.vacia: W_=np.maximum(bl(V_,1.6),1e-3); e2=np.clip(np.abs(T.mean(2)-bl(T.mean(2)*V_,1.6)/W_)*3.,0,1)
        else: e2=np.clip(np.abs(T.mean(2)-bl(T.mean(2),1.6))*3.,0,1)
        T=T*(1-borde*e2)[...,None]; T=T*(1-manchas+2*manchas*(.55*n1+.30*n2+.15*gr))[...,None]; T=T*(1+(n1-.5)[...,None]*np.array([.05,.0,-.10],np.float32))
        ai=i[...,3:]; ink=i[...,:3]; ti=.80+.20*fb_(Hh,Ww,9,s.sem+15,2)[...,None]; ai=ai*np.clip(ti+.12,0,1); 
        if s.vacia:          # recortable: el color se sale por fuera del contorno para que no haga halo
            al=1-(1-V_)*(1-ai[...,0]); T=T*(1-ai)*V_[...,None]+ink*np.clip(ti+.12,0,1); T=T/np.maximum(al,1e-3)[...,None]; so=(al>.35); d,l=cv2.distanceTransformWithLabels((~so).astype(np.uint8),cv2.DIST_L2,5,labelType=cv2.DIST_LABEL_PIXEL); idx=np.zeros(l.max()+1,np.int64); idx[l[so]]=np.flatnonzero(so); T=T.reshape(-1,3)[idx[l]].reshape(T.shape); r=np.dstack([T,al])
        else: T=T*(1-ai)+ink; A=A*(1-ai[...,0]); r=np.dstack([T,A])
        return np.clip(r[p:Hh-p,p:Ww-p] if p else r,0,1)
def R4(x,y,w,h): return [(x,y),(x+w,y),(x+w,y+h),(x,y+h)]
def arco(x,y,r,a0=0,a1=180,n=14,ry=None): return [(x+r*math.cos(math.radians(a)),y+(ry or r)*math.sin(math.radians(a))) for a in np.linspace(a0,a1,n)]
def guarda(im,f,alfa=True):
    if alfa: im=np.dstack([im[...,:3],.06+.94*im[...,3]])          # con transparencia cero el compresor tira el color
    q=(im*255+.5).astype(np.uint8); cv2.imwrite(f,q[...,[2,1,0,3]] if alfa else q[...,[2,1,0]])
