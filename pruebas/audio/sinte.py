"""Sintetizador propio para la música y los sonidos del juego: todo se genera aquí con números, sin muestras de nadie."""
import numpy as np, subprocess, os
from scipy.signal import lfilter, butter, sosfilt, fftconvolve, resample_poly
SR=44100
RG=np.random.default_rng(11)
def n2f(m): return 440.0*2**((np.asarray(m,float)-69)/12)
NOM={'c':0,'d':2,'e':4,'f':5,'g':7,'a':9,'b':11}
def nota(s):
    m=NOM[s[0]];i=1
    while i<len(s) and s[i] in '#b': m+=1 if s[i]=='#' else -1;i+=1
    return m+12*(int(s[i:])+1)
def ac(s): return [nota(x) for x in s.split()]
def bf(x,lo=None,hi=None,o=2):
    if lo and hi: s=butter(o,[lo/(SR/2),min(.99,hi/(SR/2))],'band',output='sos')
    elif lo: s=butter(o,lo/(SR/2),'high',output='sos')
    else: s=butter(o,min(.99,hi/(SR/2)),'low',output='sos')
    return sosfilt(s,x,axis=0)
def env(n,a,d,s,r,dur):
    """ADSR en segundos; dur = lo que dura la nota pulsada"""
    t=np.arange(n)/SR; e=np.where(t<a,t/max(a,1e-5),s+(1-s)*np.exp(-(t-a)/max(d,1e-4)))
    return e*np.where(t>dur,np.exp(-(t-dur)/max(r,1e-4)),1)
def sierra(f,n,fase=None):
    """diente de sierra sin aliasing feo (polyBLEP); f puede ser un vector"""
    f=np.broadcast_to(np.asarray(f,float),(n,)); dt=f/SR; p=((RG.random() if fase is None else fase)+np.cumsum(dt))%1.0
    y=2*p-1; m=p<dt; t=p[m]/dt[m]; y[m]-=t+t-t*t-1; m=p>1-dt; t=(p[m]-1)/dt[m]; y[m]-=t*t+t+t+1
    return y
def pulso(f,n,w=.5): 
    a=RG.random(); f=np.broadcast_to(np.asarray(f,float),(n,)); return (sierra(f,n,a)-sierra(f,n,(a+w)%1))*.5
def filtro_env(x,f0,f1,dec,q=1.2,trozo=256):
    """paso bajo de 2 polos con la frecuencia cayendo de f1 a f0"""
    y=np.empty_like(x); z=np.zeros(2); n=len(x)
    for i in range(0,n,trozo):
        fc=f0+(f1-f0)*np.exp(-i/SR/dec); fc=min(fc,SR*.45); w=2*np.pi*fc/SR; al=np.sin(w)/(2*q); c=np.cos(w); b=np.array([(1-c)/2,1-c,(1-c)/2])/(1+al); a=np.array([1,-2*c/(1+al),(1-al)/(1+al)])
        y[i:i+trozo],z=lfilter(b,a,x[i:i+trozo],zi=z)
    return y
def cuerda(f,dur,brillo=.5,amort=.996,pua=.13,ata=None):
    """Karplus-Strong: cuerda pulsada"""
    n=int(dur*SR); N=SR/f; L=int(N-.5); fr=N-.5-L; e=RG.random(L)*2-1; e=lfilter([brillo],[1,-(1-brillo)],e); e-=e.mean(); e/=np.abs(e).max()+1e-9
    k=max(1,int(pua*L)); e=e-np.roll(e,k)*.9
    x=np.zeros(n); x[:min(L,n)]=e[:n]
    if ata is not None: x[:len(ata)]+=ata[:n]
    a=np.zeros(L+3); a[0]=1; g=amort; a[L]-=g*.5*(1-fr); a[L+1]-=g*(.5*(1-fr)+.5*fr); a[L+2]-=g*.5*fr
    return lfilter([1],a,x)
def satura(x,g): return np.tanh(x*g)/np.tanh(g)
def pan(x,p): 
    a=(p+1)*np.pi/4; return np.stack([x*np.cos(a),x*np.sin(a)],1)*1.2
def coro(x,prof=.0025,vel=.7,mez=.5):
    n=len(x); t=np.arange(n)/SR; o=np.zeros((n,2)); y=x if x.ndim==1 else x.mean(1)
    for c,(ph,s) in enumerate(((0,1),(2.1,1.13))):
        d=(.012+prof*np.sin(2*np.pi*vel*s*t+ph))*SR; q=np.arange(n)-d; o[:,c]=np.interp(q,np.arange(n),y,left=0)
    b=np.stack([y,y],1) if x.ndim==1 else x; return b*(1-mez*.5)+o*mez
_ir={}
def rever(x,seg=1.6,mez=.25,brillo=5000,pre=.012,seco=True):
    k=(seg,brillo,pre)
    if k not in _ir:
        n=int(seg*SR*1.3); t=np.arange(n)/SR; r=np.random.default_rng(3).standard_normal((n,2))*np.exp(-6.9*t/seg)[:,None]; r=bf(r,180,brillo,1); r[:int(.004*SR)]*=.3
        r=np.vstack([np.zeros((int(pre*SR),2)),r]); _ir[k]=r/np.sqrt((r**2).sum(0))
    if x.ndim==1: x=np.stack([x,x],1)
    w=np.stack([fftconvolve(x[:,c],_ir[k][:,c]) for c in range(2)],1)[:len(x)]
    return x*(1 if seco else 0)+w*mez
def eco(x,t,rea=.38,mez=.3,hi=4200):
    if x.ndim==1: x=np.stack([x,x],1)
    d=int(t*SR); o=np.zeros_like(x); y=x.copy(); g=mez
    for k in range(6):
        y=np.vstack([np.zeros((d,2)),y[:-d]]) if len(y)>d else np.zeros_like(y); y=bf(y[:,::-1],200,hi,1); o+=y*g; g*=rea
    return x+o
def compri(x,umb=.25,ratio=3.,ata=.006,rel=.12,sal=1.):
    e=np.abs(x).max(1) if x.ndim==2 else np.abs(x); b=64; m=np.array([e[i:i+b].max() for i in range(0,len(e),b)]); g=np.empty(len(m)); v=0.; ka=np.exp(-b/SR/ata); kr=np.exp(-b/SR/rel)
    for i,q in enumerate(m): v=q+(v-q)*(ka if q>v else kr); g[i]=1 if v<umb else (umb+(v-umb)/ratio)/v
    g=np.interp(np.arange(len(e)),np.arange(len(m))*b,g); return x*(g[:,None] if x.ndim==2 else g)*sal
class Pista:
    def __init__(s,seg): s.b=np.zeros((int(seg*SR),2))
    def pon(s,x,t,v=1.,p=0.):
        i=int(t*SR); 
        if i<0 or i>=len(s.b): return
        if x.ndim==1: x=pan(x,p)
        n=min(len(x),len(s.b)-i); s.b[i:i+n]+=x[:n]*v
# ---------------- percusión
_c={}
def memo(f):
    def g(*a):
        k=(f.__name__,)+a
        if k not in _c: _c[k]=f(*a)
        return _c[k]
    return g
@memo
def bombo(tipo=0):
    n=int(.42*SR); t=np.arange(n)/SR; f=46+ (150 if tipo==0 else 95)*np.exp(-t/.028)+60*np.exp(-t/.006); x=np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-t/(.13 if tipo==0 else .2)); x+=bf(RG.standard_normal(n),1500,7000)*np.exp(-t/.004)*.35; return satura(x,1.9)*.95
@memo
def caja(tipo=0):
    n=int(.5*SR); t=np.arange(n)/SR; x=(np.sin(2*np.pi*(190+60*np.exp(-t/.01))*t)*.6+np.sin(2*np.pi*331*t)*.3)*np.exp(-t/.06); r=RG.standard_normal(n); x+=bf(r,1200,9500)*np.exp(-t/(.10 if tipo==0 else .06))*.75; x+=bf(r,4000,None)*np.exp(-t/.012)*.4; x=satura(x,1.6)*.8
    if tipo==0: x=rever(x,.5,.6,7000)*np.minimum(1,np.exp(-(t-.19)/.018))[:,None]           # caja con puerta, muy de los 90
    return x
@memo
def charles(ab=0):
    n=int((.35 if ab else .07)*SR); t=np.arange(n)/SR; x=sum(np.sign(np.sin(2*np.pi*f*t*1.33)) for f in(263,400,421,474,587,845))/6; x=bf(x*.6+RG.standard_normal(n)*.5,7200,None,3)*np.exp(-t/(.12 if ab else .018)); return x*.6
@memo
def plato(g=0):
    n=int((2.4 if g else 1.0)*SR); t=np.arange(n)/SR; x=sum(np.sin(2*np.pi*f*t+RG.random()*6) for f in RG.uniform(2500,11000,60))/14+RG.standard_normal(n)*.7; return bf(x,3200,None,2)*np.exp(-t/(.75 if g else .28))*.42
@memo
def ride():
    n=int(.8*SR); t=np.arange(n)/SR; x=sum(np.sin(2*np.pi*f*t+RG.random()*6)*a for f,a in((3120,.5),(4210,.4),(5330,.5),(6890,.3),(8120,.3)))+RG.standard_normal(n)*.18; return bf(x,2500,None)*np.exp(-t/.22)*.2+bf(RG.standard_normal(n),5000,None)*np.exp(-t/.004)*.3
@memo
def tom(f=110):
    n=int(.5*SR); t=np.arange(n)/SR; x=np.sin(2*np.pi*np.cumsum(f*(1+.7*np.exp(-t/.03)))/SR)*np.exp(-t/.15)+bf(RG.standard_normal(n),600,5000)*np.exp(-t/.02)*.35; return satura(x,1.5)*.8
@memo
def palma():
    n=int(.3*SR); t=np.arange(n)/SR; x=np.zeros(n); r=bf(RG.standard_normal(n),900,5200)
    for d,a in((0,.6),(.011,.7),(.021,1)): x+=np.where(t>=d,np.exp(-(t-d)/(.009 if d<.02 else .05)),0)*a*r
    return x*.8
@memo
def pandero(l=0):
    n=int((.22 if l else .09)*SR); t=np.arange(n)/SR; x=sum(np.sin(2*np.pi*f*t) for f in(5200,6750,8100,9400,10800))*.2+RG.standard_normal(n)*.6; return bf(x,5200,None,2)*np.exp(-t/(.07 if l else .02))*.5
@memo
def darbuka(k=0):
    n=int(.35*SR); t=np.arange(n)/SR
    if k==0: x=np.sin(2*np.pi*np.cumsum(92*(1+.5*np.exp(-t/.02)))/SR)*np.exp(-t/.12)+bf(RG.standard_normal(n),300,1800)*np.exp(-t/.01)*.4
    else: x=(np.sin(2*np.pi*(410 if k==1 else 620)*t)*.5+np.sin(2*np.pi*(890 if k==1 else 1340)*t)*.4)*np.exp(-t/.035)+bf(RG.standard_normal(n),2500,9000)*np.exp(-t/.014)*.8
    return x*.8
@memo
def taiko(f=62):
    n=int(1.2*SR); t=np.arange(n)/SR; x=np.sin(2*np.pi*np.cumsum(f*(1+.6*np.exp(-t/.035)))/SR)*np.exp(-t/.32)+np.sin(2*np.pi*f*1.6*t)*np.exp(-t/.12)*.4+bf(RG.standard_normal(n),150,2600)*np.exp(-t/.03)*.6; return rever(satura(x,1.7)*.9,1.8,.35,3500)
@memo
def llave(f=1900):
    n=int(.5*SR); t=np.arange(n)/SR; return sum(np.sin(2*np.pi*f*r*t+RG.random())*a*np.exp(-t/d) for r,a,d in((1,.5,.12),(1.53,.4,.09),(2.27,.4,.07),(3.1,.3,.05),(4.4,.25,.03)))*.5
# ---------------- instrumentos: (nota midi, segundos) → mono o estéreo
def bajo_slap(m,d,pop=False):
    f=n2f(m); x=cuerda(f,d+.12,.92 if pop else .62,.9965 if not pop else .994,.09 if pop else .2); n=len(x); t=np.arange(n)/SR; x+=np.sin(2*np.pi*f*t)*np.exp(-t/.35)*(.25 if pop else .6)
    x+=bf(RG.standard_normal(n),1800,7000)*np.exp(-t/.004)*(.6 if pop else .3); x=satura(x*.8,1.7); e=np.where(t>d,np.exp(-(t-d)/.018),1)*np.minimum(1,t/.002); return bf(x*e,38,6500 if pop else 3800,1)*.75
def bajo_sin(m,d):
    n=int((d+.1)*SR); f=n2f(m); x=sierra(f,n)*.6+pulso(f*1.004,n,.4)*.5; x=filtro_env(x,260,2600,.09,1.6)+np.sin(2*np.pi*f*np.arange(n)/SR)*.6; return satura(x*env(n,.003,.3,.6,.03,d),1.4)*.6
def guitarra(ms,d,vib=5.5,ini=0,dist=7.,lim=True):
    """guitarra eléctrica con distorsión; ms = nota o lista (acorde de quinta)"""
    n=int((d+.25)*SR); t=np.arange(n)/SR; x=np.zeros(n)
    for m in np.atleast_1d(ms):
        v=vib*.01*np.clip((t-.18)/.25,0,1)*np.sin(2*np.pi*5.6*t); f=n2f(m+v*3+ini*np.exp(-t/.035)); x+=sierra(f,n)*.55+sierra(f*1.0035,n)*.45
    e=env(n,.004,.6,.75,.06,d); y=satura(bf(x*e,140,None,1)*(.8/np.sqrt(np.size(ms))),dist); y=bf(y,110,4300,2); y+=bf(y,1900,3100,1)*.7; return y*np.where(t>d,np.exp(-(t-d)/.05),1)*.42
def twang(m,d):
    x=cuerda(n2f(m),d+.7,.95,.9975,.08); n=len(x); t=np.arange(n)/SR; x=bf(satura(x,1.5),160,5200,1)*(1+.28*np.sin(2*np.pi*6.2*t))*np.where(t>d+.25,np.exp(-(t-d-.25)/.12),1); return x*.7
def acustica(ms,d,arriba=False,sep=.012):
    ms=list(ms)[::-1] if arriba else list(ms); n=int((d+.35)*SR); o=np.zeros(n)
    for i,m in enumerate(ms):
        k=int(i*sep*SR); x=cuerda(n2f(m),d+.3-i*sep if d+.3-i*sep>.06 else .06,.8,.9955,.17); q=min(len(x),n-k); o[k:k+q]+=x[:q]
    t=np.arange(n)/SR; o=bf(o,120,7500,1)+bf(o,180,420,1)*.5; return o*np.where(t>d,np.exp(-(t-d)/.05),1)*.28
def metal(m,d,brillo=1.,ata=.02):
    n=int((d+.15)*SR); t=np.arange(n)/SR; f=n2f(m)*(1+.004*np.clip((t-.2)/.2,0,1)*np.sin(2*np.pi*5.2*t)-.02*np.exp(-t/.02)); x=sierra(f,n)*.6+sierra(f*1.003,n)*.4; e=env(n,ata,.25,.75,.05,d); y=filtro_env(x*e,900*brillo+n2f(m),3800*brillo+n2f(m),.16,.9); return satura(y,1.3)*.42
def acorde_metal(ms,d,b=1.): 
    L=[pan(metal(m,d,b,.008),p) for m,p in zip(ms,np.linspace(-.6,.6,len(ms)))]; return sum(L)*.62
def supersierra(ms,d,f0=700,f1=4500,dec=.35,a=.01,r=.12,ancho=.012):
    n=int((d+r*4)*SR); o=np.zeros((n,2))
    for m in np.atleast_1d(ms):
        for k,q in enumerate(np.linspace(-1,1,6)): o+=pan(sierra(n2f(m)*(1+q*ancho),n),q*.8)*.2
    e=env(n,a,.5,.8,r,d)[:,None]; o=np.stack([filtro_env(o[:,c],f0,f1,dec,.8) for c in(0,1)],1); return o*e*.5/np.sqrt(np.size(ms))
def rhodes(ms,d,v=1.):
    n=int((d+.4)*SR); t=np.arange(n)/SR; o=np.zeros((n,2))
    for i,m in enumerate(np.atleast_1d(ms)):
        f=n2f(m); x=np.sin(2*np.pi*f*t+1.1*v*np.exp(-t/.25)*np.sin(2*np.pi*f*t))+.22*np.sin(2*np.pi*f*14*t)*np.exp(-t/.03); x*=np.exp(-t/(1.6*(60/m)))*np.minimum(1,t/.003); tr=.3*np.sin(2*np.pi*4.6*t); o+=np.stack([x*(1+tr),x*(1-tr)],1)
    return o*np.where(t>d,np.exp(-(t-d)/.09),1)[:,None]*.22
def coro_voz(ms,d,vocal='a',a=.18,r=.35):
    F={'a':((730,1.),(1090,.6),(2440,.3)),'o':((500,1.),(860,.5),(2400,.15))}[vocal]; n=int((d+r*4)*SR); t=np.arange(n)/SR; o=np.zeros((n,2))
    for m in np.atleast_1d(ms):
        for k in range(5): o+=pan(sierra(n2f(m+.09*RG.standard_normal())*(1+.006*np.sin(2*np.pi*(4.6+.5*k)*t+k*1.7)),n),(k-2)*.4)*.25
    y=sum(bf(o,f*.86,f*1.16,1)*g for f,g in F)+bf(o,None,380,1)*.25+bf(RG.standard_normal((n,2)),2500,7000,1)*.02; return y*env(n,a,1.,.9,r,d)[:,None]*.75/np.sqrt(np.size(ms))
def organo(ms,d):
    n=int((d+.5)*SR); t=np.arange(n)/SR; o=np.zeros((n,2))
    for m in np.atleast_1d(ms):
        for h,g in((.5,.5),(1,1),(2,.8),(3,.35),(4,.5),(6,.18),(8,.25)): f=n2f(m)*h; o+=np.stack([np.sin(2*np.pi*f*t+RG.random()*6),np.sin(2*np.pi*f*1.0012*t+RG.random()*6)],1)*g*.2
    return o*env(n,.02,1.,1.,.09,d)[:,None]*.32/np.sqrt(np.size(ms))
def cuerdas(ms,d,a=.05,r=.12):
    n=int((d+r*4)*SR); t=np.arange(n)/SR; o=np.zeros((n,2))
    for m in np.atleast_1d(ms):
        for k in range(4): o+=pan(sierra(n2f(m)*(1+(k-1.5)*.0022+.003*np.sin(2*np.pi*5.4*t+k*2)*np.clip(t/.3,0,1)),n),(k-1.5)*.5)*.28
    return bf(o,160,5200,1)*env(n,a,1.,.85,r,d)[:,None]*.36/np.sqrt(np.size(ms))
def silbido(m,d,ini=0):
    n=int((d+.1)*SR); t=np.arange(n)/SR; f=n2f(m+ini*np.exp(-t/.05)+.32*np.clip((t-.15)/.2,0,1)*np.sin(2*np.pi*5.8*t)); p=2*np.pi*np.cumsum(f)/SR; x=np.sin(p)+.06*np.sin(2*p)+bf(RG.standard_normal(n),1500,6000)*.05; return x*env(n,.035,1.,.9,.04,d)*.34
def acordeon(ms,d):
    n=int((d+.1)*SR); t=np.arange(n)/SR; o=np.zeros((n,2))
    for m in np.atleast_1d(ms):
        for q,p in((.9955,-.5),(1,0),(1.0055,.5)): o+=pan(pulso(n2f(m)*q,n,.32),p)*.3
    return bf(o,220,4800,1)*env(n,.02,1.,.9,.03,d)[:,None]*.42/np.sqrt(np.size(ms))
def campana(m,d=1.2,b=1.):
    n=int(d*SR); t=np.arange(n)/SR; f=n2f(m); return (np.sin(2*np.pi*f*t+2.2*b*np.exp(-t/.12)*np.sin(2*np.pi*f*3.5*t))*np.exp(-t/(d*.25))+.3*np.sin(2*np.pi*f*2.76*t)*np.exp(-t/.09))*.36
def lead(m,d,ini=0,w=.35,ant=None):
    n=int((d+.12)*SR); t=np.arange(n)/SR; q=m+(0 if ant is None else (ant-m)*np.exp(-t/.022))+ini*np.exp(-t/.04)+.22*np.clip((t-.16)/.2,0,1)*np.sin(2*np.pi*6.1*t); f=n2f(q); x=pulso(f,n,w)*.55+sierra(f*1.005,n)*.4+sierra(f*.4985,n)*.18; return satura(filtro_env(x*env(n,.004,.5,.8,.04,d),1800+n2f(m),7500,.25,1.1),1.6)*.42
# ---------------- partitura
def mel(txt):
    """'b4:3 -:1 d5+f5:2' → [(semicorchea, dura, [notas])]"""
    t=0; r=[]
    for q in txt.split():
        if q=='|': continue
        a,b=q.split(':'); b=float(b)
        if a!='-': r.append((t,b,[nota(x) for x in a.split('+')]))
        t+=b
    return r
def remata(b,seg,vol=.9,cola=True):
    """la cola que pasa del final se suma al principio (bucle sin corte), compresor y limitador"""
    n=int(seg*SR); y=b[:n].copy(); q=b[n:]
    if cola: y[:len(q)]+=q[:n]
    # que se oiga en el altavoz de un móvil: menos retumbe, más cuerpo
    y=bf(y,40,None,2); y=y-.62*bf(y,None,75,1)+.42*bf(y,230,650,1)+.18*bf(y,1800,5000,1); me=y.mean(1,keepdims=True); y=me+(y-me)*1.5; y3=np.vstack([y[-SR:],y]); y=compri(y3,.32,2.4,.012,.18)[SR:]; y/=np.sqrt((y**2).mean())/.2; y=np.tanh(y*1.05)/np.tanh(1.05*1.2); y/=np.abs(y).max()/vol; return y
def guarda(nom,y,q=5,dir='../../sonido'):
    d=os.path.join(os.path.dirname(os.path.abspath(__file__)),dir); y=np.asarray(y,np.float32); ch=1 if y.ndim==1 else 2
    p=subprocess.run(['ffmpeg','-y','-loglevel','error','-f','f32le','-ar',str(SR),'-ac',str(ch),'-i','-','-c:a','libvorbis','-q:a',str(q),os.path.join(d,nom+'.ogg')],input=y.tobytes()); f=os.path.join(d,nom+'.ogg'); print(nom,'%.1f s'%(len(y)/SR),os.path.getsize(f)//1024,'KB')
