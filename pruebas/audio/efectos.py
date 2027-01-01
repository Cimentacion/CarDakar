#!/usr/bin/env python3
"""Todos los sonidos del juego, sintetizados. Uso: efectos.py [nombre …]. Bucles en .wav (sin corte) y el resto en .ogg"""
import sys, wave
from sinte import *
D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../sonido/'); F={}
def fx(f): F[f.__name__.strip('_')]=f; return f
def T(s): return np.arange(int(s*SR))/SR
def R(n): return RG.standard_normal(n)
def cae(t,d): return np.exp(-t/d)
def barre(f0,f1,d,t): return 2*np.pi*np.cumsum(f1+(f0-f1)*np.exp(-t/d))/SR
def nz(x,v=.92): return x/np.abs(x).max()*v
def saca(nom,x,q=4): x=np.asarray(x); k=min(len(x)//4,int(.012*SR)); f=np.ones(len(x)); f[-k:]=np.linspace(1,0,k); guarda('s_'+nom,nz(x*(f if x.ndim==1 else f[:,None])),q)
def bucle(nom,x,sr=32000,v=.8):
    """wav mono de vuelta perfecta: el final se funde con el principio"""
    from math import gcd
    x=nz(x,v); g=gcd(SR,sr); m=len(x); y=resample_poly(np.r_[x,x,x],sr//g,SR//g); a=len(y)//3; y=y[a:2*a]
    w=wave.open(D+'b_'+nom+'.wav','wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(sr); w.writeframes((np.clip(y,-1,1)*32767).astype('<i2').tobytes()); w.close(); print('b_'+nom,'%.2f s'%(len(y)/sr),os.path.getsize(D+'b_'+nom+'.wav')//1024,'KB')
def cruza(x,s=.25):
    k=int(s*SR); f=np.linspace(0,1,k); y=x[:-k].copy(); y[:k]=y[:k]*np.sqrt(f)+x[-k:]*np.sqrt(1-f); return y
# ------------------------------------------------ motores: explosiones de los cilindros por un escape con sus resonancias
def motor(f0,cil,irreg,res,ruido,seg=1.0,sat=2.,agudo=.0):
    """f0 = explosiones por segundo; se guarda un número entero de ciclos completos"""
    ciclo=cil/f0; nc=max(1,int(round(seg/ciclo))); n=int(round(nc*ciclo*SR)); per=n/(nc*cil); r=np.random.default_rng(int(f0*10)+cil); des=r.normal(0,irreg,cil); amp=1+r.normal(0,irreg*3,cil); x=np.zeros(n*2+SR//5)
    lp=int(min(.05,1.6/f0)*SR); t=np.arange(lp)/SR
    for k in range(nc*cil*2):
        c=k%cil; i=int((k+des[c])*per); 
        if i<0: continue
        p=(np.sin(2*np.pi*t*f0*1.1)*np.exp(-t*f0*1.5)+r.standard_normal(lp)*ruido*np.exp(-t*f0*3.2))*amp[c]*(1+.12*r.standard_normal()); x[i:i+lp]+=p[:len(x)-i]
    y=x*.35
    for f,q,g in res: y+=bf(x,f/(1+.5/q),f*(1+.5/q),1)*g
    if agudo: y+=bf(np.tanh(x*3),1800,5200,1)*agudo
    y=satura(y/np.abs(y).max(),sat); y=y-.72*bf(y,None,130,1)+.5*bf(y,350,1800,1)          # menos retumbe: que no se coma la música
    return y[n:2*n]
@fx
def b_mot_peq(): return motor(56,4,.02,((210,2,1.),(520,3,.9),(1150,3,.6),(2300,2,.25)),.5,1.2,2.4,.12)
@fx
def b_mot_v8(): return motor(52,8,.055,((92,2,1.4),(230,2,1.),(610,3,.55),(1400,2,.25)),.45,1.2,2.6,.08)
@fx
def b_mot_bestia(): return motor(62,12,.03,((70,2,1.5),(165,2,1.2),(430,2,.8),(980,3,.5),(2100,2,.2)),.55,1.3,3.2,.10)
@fx
def b_mot_diesel(): return motor(40,6,.03,((85,2,1.3),(300,2,.8),(1500,4,.7),(2600,3,.4)),.9,1.2,2.2,.2)
@fx
def b_mot_moto(): return motor(74,2,.05,((180,2,1.),(700,3,.9),(1700,2,.5),(3100,2,.3)),.45,1.0,2.8,.2)
@fx
def b_mot_elec():
    n=int(SR*1.0); t=np.arange(n)/SR; return sum(np.sin(2*np.pi*round(f)*t+3*np.sin(2*np.pi*4*t)*.05*i)*a for i,(f,a) in enumerate(((180,.5),(361,.35),(722,.45),(1083,.2),(1445,.32),(2166,.14),(2890,.1))))*(1+.08*np.sin(2*np.pi*50*t))
@fx
def b_mot_turb():
    n=int(SR*2.4); t=np.arange(n)/SR; x=bf(R(n),200,2600,1)*.8+bf(R(n),2600,7000,1)*.35; y=cruza(x,.4); t=np.arange(len(y))/SR; d=len(y)/SR; h=lambda f:round(f*d)/d; return nz(y)+sum(np.sin(2*np.pi*h(f)*t)*a for f,a in((880,.18),(1320,.12),(2640,.12),(3520,.07)))
@fx
def b_mot_vapor():
    n=int(SR*1.0); x=np.zeros(n)
    for k in range(4): 
        i=k*n//4; m=n//4; t=np.arange(m)/SR; x[i:i+m]+=bf(R(m),180,3800,1)*np.exp(-t/.055)*(1. if k%4==0 else .7)*np.minimum(1,t/.006)+np.sin(2*np.pi*58*t)*np.exp(-t/.05)*.8
    return x
@fx
def b_caballos():
    # un galope entero: tres golpes y silencio
    n=int(SR*.5); x=np.zeros(n)
    for d,a,f in((0,.8,210),(.17,.9,190),(.34,1.,170)):
        i=int(d*n); m=min(n-i,int(.16*SR)); t=np.arange(m)/SR; x[i:i+m]+=a*((np.sin(2*np.pi*f*t)*cae(t,.022)+np.sin(2*np.pi*f*2.9*t)*cae(t,.012)*.6)+bf(R(m),500,3200,1)*cae(t,.018)*.7+bf(R(m),120,700,1)*cae(t,.05)*.35)
    return x
@fx
def b_legion():
    n=int(SR*1.0); x=np.zeros(n)
    for k in range(2):
        for _ in range(16):
            i=int((k*.5+abs(RG.normal(0,.012)))*n); m=min(n-i,int(.2*SR)); t=np.arange(m)/SR; f=RG.uniform(75,120); x[i:i+m]+=np.sin(2*np.pi*f*t)*cae(t,.03)*.5+bf(R(m),400,4200,1)*cae(t,.022)*.35
        i=int((k*.5+.03)*n); m=min(n-i,int(.3*SR)); t=np.arange(m)/SR; x[i:i+m]+=sum(np.sin(2*np.pi*f*t)*cae(t,.05) for f in(2100,3170,4420,5230))*.10
    return x
@fx
def b_tambor():
    # tambores de cofradía: redobles de caja, bombo y el racheo de las alpargatas
    n=int(SR*3.0); x=np.zeros(n); neg=n/6.
    def mete(i,y):
        i=int(i)%n; m=min(len(y),n-i); x[i:i+m]+=y[:m]
        if m<len(y): x[:len(y)-m]+=y[m:]
    def caja(a): t=T(.16); return a*(bf(R(len(t)),900,7500,1)*cae(t,.035)*.8+(np.sin(2*np.pi*196*t)+.6*np.sin(2*np.pi*331*t))*cae(t,.03)*.6)
    def bombo(a): t=T(.7); return a*(np.sin(barre(120,52,.03,t))*cae(t,.22)*1.6+bf(R(len(t)),100,900,1)*cae(t,.03)*.5)
    pat=[(0,1.),(1,.75),(1.5,.5),(2,.95),(3,.75),(3.5,.45),(3.75,.55),(4,1.)]
    for b,a in pat: mete(b*neg,caja(a)); mete(b*neg+.010*SR,caja(a*.35))
    for k in range(12): mete((4.5+k*.125)*neg,caja(.28+.05*k))
    for b,a in((0,1.),(2,.8),(4,1.)): mete(b*neg,bombo(a))
    for k in range(12):
        t=T(.3); mete((k*.5+.1)*neg,bf(R(len(t)),700,3800,1)*np.minimum(1,t/.05)*np.minimum(1,(.3-t)/.12)*.10)
    return x+np.r_[np.zeros(int(.045*SR)),x[:-int(.045*SR)]]*.22
@fx
def b_viento():
    n=int(SR*6.5); x=bf(R(n),120,900,1); t=np.arange(n)/SR; y=cruza(x*(1+.45*np.sin(2*np.pi*t/3.)*np.sin(2*np.pi*t/2.)),.5); return y
@fx
def b_manada():
    a=motor(47,7,.12,((95,1.5,1.2),(240,1.5,1.)),.7,2.0,2.,0); b=motor(61,5,.15,((120,1.5,1.),(330,1.5,.8)),.7,2.0,2.,0); c=motor(38,8,.15,((80,1.5,1.2),(500,2,.4)),.7,2.0,2.,0); n=min(len(a),len(b),len(c)); return cruza(bf(a[:n]+b[:n]*.8+c[:n],60,1200,1),.3)
@fx
def b_grava():
    n=int(SR*2.6); x=bf(R(n),500,5200,1)*.6; 
    for _ in range(520): i=int(RG.integers(0,n-900)); m=int(RG.integers(120,700)); t=np.arange(m)/SR; x[i:i+m]+=bf(R(m),900,7000,1)*cae(t,.003)*RG.uniform(.5,2.2)
    return cruza(x+bf(R(n),70,260,1)*1.2,.3)
@fx
def b_neon():
    n=int(SR*4); t=np.arange(n)/SR; x=sum(sierra(round(f*4)/4,n)*a for f,a in((55,.5),(55.25,.5),(110,.35),(165.5,.2),(220.25,.16))); x=bf(x,60,900,1)*(1+.25*np.sin(2*np.pi*.5*t)); y=x+bf(R(n),900,4200,1)*.28*(1+.5*np.sin(2*np.pi*.75*t)); return cruza(y,.4)
@fx
def b_derrape():
    n=int(SR*1.6); t=np.arange(n)/SR; f=820+60*bf(R(n),None,9,1)*22; x=sierra(np.clip(f,500,1200),n)*.4+sierra(np.clip(f*1.31,500,1700),n)*.3; return cruza(bf(x+R(n)*.35,600,4200,1),.3)
@fx
def b_recarga():
    n=int(SR*1.6); x=np.zeros(n); 
    for k in range(16):
        i=k*n//16; m=int(.22*SR); t=np.arange(m)/SR; f=n2f([69,73,76,81,85,88,93,97][k%8]); e=np.sin(2*np.pi*f*t+1.5*cae(t,.05)*np.sin(2*np.pi*f*2*t))*cae(t,.07); j=(i+np.arange(m))%n; np.add.at(x,j,e)
    return x
# ------------------------------------------------ golpes y explosiones
def boom(d,f,br,gr=1.):
    t=T(d); n=len(t); x=np.sin(barre(f*3.2,f,.05,t))*cae(t,d*.22)*1.1*gr+bf(R(n),40,br,1)*cae(t,d*.16)*1.6+bf(R(n),br,9000,1)*cae(t,.035)*.8; x+=bf(R(n),60,500,1)*cae(t,d*.32)*.8
    for _ in range(int(14*d)): i=int(RG.uniform(.06,.75)*n); m=min(n-i,int(.05*SR)); x[i:i+m]+=bf(R(m),700,6000,1)*cae(np.arange(m)/SR,.006)*RG.uniform(.1,.5)*(1-i/n)
    return rever(satura(x,2.2),1.4,.35,3500)
@fx
def _explosion1(): return boom(1.7,44,900)
@fx
def _explosion2(): return boom(2.1,36,700)
@fx
def _explosion3(): return boom(1.0,62,1500,.8)
def chapa(d,fs,g=.5,des=.08):
    t=T(d); n=len(t); x=bf(R(n),200,5200,1)*cae(t,.03)*1.2+np.sin(barre(190,70,.02,t))*cae(t,.07)*1.2; x+=sum(np.sin(2*np.pi*f*t*(1+.004*cae(t,.02)))*cae(t,RG.uniform(.4,1.4)*des)*RG.uniform(.3,1) for f in fs)*g; return satura(x,1.8)
@fx
def _golpe1(): return rever(chapa(.55,(310,540,877,1310,2130,3310)),.5,.18)
@fx
def _golpe2(): return rever(chapa(.5,(260,460,735,1190,1720,2890)),.5,.18)
@fx
def _golpe3(): return rever(chapa(.6,(220,405,690,985,1530,2410,3650),.6,.12),.6,.2)
@fx
def _choque():
    x=chapa(1.2,(180,330,515,790,1250,1960,2740,4100),.7,.2); n=len(x)
    for _ in range(16): i=int(RG.uniform(.05,.7)*n); q=chapa(.12,RG.uniform(700,5200,4),.7,.03); m=min(len(q),n-i); x[i:i+m]+=q[:m]*RG.uniform(.1,.45)
    return rever(x,.9,.28)
@fx
def _cristal():
    t=T(.9); n=len(t); x=bf(R(n),2500,None,1)*cae(t,.03)
    for _ in range(46): i=int(abs(RG.normal(0,.22))*n)%n; m=min(n-i,int(.12*SR)); q=np.arange(m)/SR; x[i:i+m]+=np.sin(2*np.pi*RG.uniform(2800,9000)*q)*cae(q,RG.uniform(.01,.04))*RG.uniform(.1,.6)
    return rever(x,.6,.2,9000)
@fx
def _reventon(): t=T(.8); n=len(t); return rever(satura(bf(R(n),150,4500,1)*cae(t,.02)*2+np.sin(barre(230,60,.02,t))*cae(t,.07)*1.6+bf(R(n),1500,6500,1)*cae(t,.16)*.35*(1+np.sin(2*np.pi*27*t)),2),.6,.2)
@fx
def _aterriza(): t=T(.5); n=len(t); return satura(np.sin(barre(120,48,.03,t))*cae(t,.10)*1.5+bf(R(n),200,1800,1)*cae(t,.045)*.9+sum(np.sin(2*np.pi*f*t)*cae(t,.05) for f in(640,930,1480))*.12,1.8)
@fx
def _chispa(): t=T(.16); n=len(t); return bf(R(n),3000,None,1)*cae(t,.018)+sum(np.sin(2*np.pi*f*t)*cae(t,.03) for f in(3900,5230,6870))*.4
@fx
def _barrera(): t=T(.35); n=len(t); return bf(satura(sierra(110+260*cae(t,.05),n)*3*(1+.8*np.sign(np.sin(2*np.pi*61*t))),2)+R(n)*.5,300,7000,1)*cae(t,.08)
@fx
def _yunque(): t=T(1.6); n=len(t); return rever(sum(np.sin(2*np.pi*f*t)*a*cae(t,d) for f,a,d in((412,1,.5),(1078,.8,.42),(1735,.6,.3),(2710,.5,.22),(4120,.35,.14)))+bf(R(n),200,5000,1)*cae(t,.012)*1.4+np.sin(barre(150,45,.03,t))*cae(t,.12)*1.5,1.,.25)
# ------------------------------------------------ armas y poderes
@fx
def _canon(): t=T(1.5); n=len(t); return rever(satura(np.sin(barre(210,42,.035,t))*cae(t,.22)*1.6+bf(R(n),80,2600,1)*cae(t,.07)*1.7+bf(R(n),50,400,1)*cae(t,.35)*.7,2.4),1.8,.4,3000)
@fx
def _disparo(): t=T(.4); n=len(t); return rever(satura(bf(R(n),300,7500,1)*cae(t,.022)*1.8+np.sin(barre(320,80,.012,t))*cae(t,.04)*1.3,2.2),.7,.22)
@fx
def _metralla(): 
    n=int(.115*SR); t=np.arange(n)/SR; return satura(bf(R(n),350,6500,1)*cae(t,.014)*1.8+np.sin(barre(420,130,.008,t))*cae(t,.022)*1.2+np.sin(2*np.pi*2350*t)*cae(t,.012)*.25,2.4)
@fx
def _misil(): t=T(1.6); n=len(t); x=bf(R(n),350,5200,1)*np.minimum(1,t/.02)*(cae(t,.5)+.25*cae(t,.06)*4); x=x*(1+.3*np.sin(2*np.pi*38*t))+np.sin(barre(90,240,.5,t))*cae(t,.35)*.4; return rever(satura(x,1.8),1.,.2)
@fx
def _aviso_misil(): return np.concatenate([np.sin(2*np.pi*1350*T(.05))*.6,np.zeros(int(.035*SR))]*4)
@fx
def _turbo():
    # flecha de impulso: subida de sinte con chorro de aire
    t=T(.75); n=len(t); f=180+1500*(1-np.exp(-t/.16)); x=pulso(f,n,.3)*.5+sierra(f*1.5,n)*.35; x=bf(x,250,6500,1)*np.minimum(1,t/.008)*cae(t,.2)+bf(R(n),900,8000,1)*np.minimum(1,t/.05)*cae(t,.17)*.8; return rever(eco(satura(x,1.5),.09,.4,.35),.7,.2)
@fx
def _nitro(): t=T(1.3); n=len(t); return rever(satura(bf(R(n),500,7000,1)*np.minimum(1,t/.03)*cae(t,.42)*1.4+np.sin(barre(70,300,.4,t))*cae(t,.4)*.7+sierra(120+500*(1-np.exp(-t/.35)),n)*cae(t,.3)*.25,1.8),.7,.15)
@fx
def _hielo():
    t=T(1.3); n=len(t); x=bf(R(n),3500,None,1)*np.minimum(1,t/.02)*cae(t,.22)*.7
    for k in range(34): i=int((k/34)**1.3*n*.6); m=min(n-i,int(.35*SR)); q=np.arange(m)/SR; x[i:i+m]+=np.sin(2*np.pi*n2f(RG.choice([88,91,95,98,100,103,107]))*q)*cae(q,.07)*RG.uniform(.1,.4)
    return rever(x,1.5,.4,9000)
@fx
def _martillo(): x=boom(1.8,34,700)[:,0]; t=T(1.8); x=x*1.1+sum(np.sin(2*np.pi*f*t)*cae(t,.3) for f in(196,311,517))*.12; return rever(x,2.,.35,2500)
@fx
def _fantasma(): t=T(1.7); f=340+190*np.sin(2*np.pi*.95*t-1.2)+9*np.sin(2*np.pi*6*t); p=2*np.pi*np.cumsum(f)/SR; return rever((np.sin(p)+.35*np.sin(2*p)+.12*np.sin(3*p))*np.minimum(1,t/.12)*np.minimum(1,(1.7-t)/.45),2.4,.6)
@fx
def _gigante(): t=T(1.1); n=len(t); st=np.floor(t*11)/11; f=70*2**(st*1.7); return rever(filtro_env(pulso(f,n,.4)*.6+sierra(f*.5,n)*.5,500,3000,.6)*np.minimum(1,(1.1-t)/.15),.7,.2)
@fx
def _encoge(): t=T(.8); n=len(t); return rever(pulso(1400*np.exp(-t*3.1)+90+60*np.sin(2*np.pi*17*t),n,.3)*cae(t,.4),.6,.2)
@fx
def _cambiazo(): t=T(.7); n=len(t); return rever((np.sin(barre(2600,240,.09,t))*(t<.35)+np.sin(barre(240,2600,.12,np.clip(t-.33,0,9)))*(t>=.33))*.7*np.minimum(1,(.7-t)/.08)+bf(R(n),2000,8000,1)*cae(np.abs(t-.33),.03)*.7,.9,.35)
@fx
def _meteoro(): t=T(2.5); n=len(t); g=(t/2.5)**2; return satura(bf(R(n),70,700,1)*g*1.6+bf(R(n),700,3500,1)*g*.7+np.sin(barre(900,180,1.2,t))*g*.35,1.7)
@fx
def _rayo(): t=T(.7); n=len(t); return rever(bf(R(n)*(RG.random(n)<.12+.5*cae(t,.05)),900,9000,1)*cae(t,.16)*2.2+sierra(60,n)*cae(t,.14)*.5,1.2,.35)
@fx
def _trueno(): t=T(4.); n=len(t); x=bf(R(n),30,260,1)*sum(np.where(t>=d,np.exp(-(t-d)/q),0)*a for d,a,q in((0,1.4,.3),(.35,1.,.5),(.8,1.1,.6),(1.5,.6,.8)))+bf(R(n),300,5000,1)*cae(t,.06)*1.2; return rever(satura(x,1.6),3.,.5,1800)
@fx
def _agujero(): t=T(1.5); n=len(t); return rever(np.sin(barre(420,38,.5,t)+2*np.sin(2*np.pi*7*t))*np.minimum(1,(1.5-t)/.3)+bf(R(n),60,500,1)*t*.5,2.,.4)
@fx
def _paraca(): t=T(.7); n=len(t); return satura(bf(R(n),180,2400,1)*(cae(t,.03)*1.2+np.exp(-((t-.16)/.05)**2)*1.5)+np.sin(barre(130,55,.03,np.clip(t-.13,0,9)))*(t>.13)*np.exp(-np.clip(t-.13,0,9)/.08),1.6)
@fx
def _rebobina(): t=T(1.4); n=len(t); f=320+900*(.5+.5*np.sin(2*np.pi*(3+7*t)*t)); return rever(eco(bf(pulso(f,n,.3)*.5+bf(R(n),1500,6000,1)*.4*(.5+.5*np.sin(2*np.pi*23*t)),300,6000,1)*np.minimum(1,(1.4-t)/.2),.07,.5,.4),.8,.25)
@fx
def _gancho(): t=T(.6); n=len(t); x=bf(R(n),1200,7000,1)*cae(t,.05); 
@fx
def _splat(): t=T(.45); n=len(t); return satura(bf(R(n),200,2200,1)*cae(t,.05)*1.5*(1+.8*np.sin(2*np.pi*(40-50*t)*t))+np.sin(barre(420,90,.03,t))*cae(t,.06),1.6)
@fx
def _salpica(): t=T(.9); n=len(t); return rever(bf(R(n),500,5200,1)*(cae(t,.05)+.5*np.exp(-((t-.18)/.09)**2))+sum(np.where(t>=d,np.sin(barre(f*.6,f,.03,np.clip(t-d,0,9)))*np.exp(-np.clip(t-d,0,9)/.03),0) for d,f in((.12,700),(.2,980),(.27,620),(.36,1200),(.44,850)))*.3,.6,.2)
@fx
def _vaca(): t=T(1.25); n=len(t); f=(118+38*np.sin(np.pi*np.clip(t/1.0,0,1))-14*t)*(1+.012*np.sin(2*np.pi*5.5*t)); x=sierra(f,n); m=np.clip(t/.3,0,1); y=bf(x,240,420,1)*1.4+bf(x,560,900,1)*m*1.1+bf(x,2100,2900,1)*m*.25; return rever(y*np.minimum(1,t/.06)*np.minimum(1,(1.25-t)/.25),.6,.15)
@fx
def _cerdo():
    # tres gruñidos y un chillido
    x=np.zeros(int(1.5*SR))
    for d,L,f,a in((0,.20,92,1.),(.24,.17,104,.9),(.46,.24,86,1.)):
        t=T(L); n=len(t); g=sierra(f*(1+.12*np.sin(2*np.pi*19*t)),n)*(.45+.55*np.sign(np.sin(2*np.pi*31*t+.6*np.sin(2*np.pi*9*t))))+R(n)*.35; y=(bf(g,250,520,1)*1.3+bf(g,900,1500,1)*.9+bf(g,2300,3300,1)*.35)*np.minimum(1,t/.015)*np.minimum(1,(L-t)/.05)*a; i=int(d*SR); x[i:i+n]+=y
    t=T(.55); n=len(t); f=620+520*np.sin(np.pi*np.clip(t/.5,0,1))+45*np.sin(2*np.pi*27*t); g=sierra(f,n)+R(n)*.2; y=(bf(g,700,1500,1)+bf(g,2200,3800,1)*.8)*np.minimum(1,t/.03)*np.minimum(1,(.55-t)/.12)*.75; i=int(.8*SR); x[i:i+n]+=y
    return rever(satura(x,1.6),.5,.14)
@fx
def _gallina():
    o=[]
    for d,f in((.09,900),(.07,960),(.08,930),(.26,1250)): t=T(d); n=len(t); q=f*(1+.25*np.sin(np.pi*t/d)); x=bf(sierra(q,n)+R(n)*.25,800,4200,1)*np.sin(np.pi*t/d)**.6*(1+.5*np.sin(2*np.pi*60*t)); o+=[x,np.zeros(int(.045*SR))]
    return np.concatenate(o)
@fx
def _muelle(): t=T(.8); n=len(t); return pulso(170*(1+.8*cae(t,.12)*np.abs(np.sin(2*np.pi*13*t))+.6*t),n,.3)*cae(t,.22)+np.sin(2*np.pi*(240+500*t+70*np.sin(2*np.pi*17*t))*t)*cae(t,.2)*.5
@fx
def _campana(): return rever(sum(campana(m,2.4,.8)*a for m,a in((74,.8),(81,.5),(62,.7))),1.8,.35)
@fx
def _claxon(): t=T(.65); n=len(t); return rever(bf(satura(sierra(311,n)+sierra(392,n)+sierra(466,n)*.6,1.5),220,4200,1)*np.minimum(1,t/.02)*np.minimum(1,(.65-t)/.06),.7,.2)
@fx
def _vapor(): t=T(1.2); n=len(t); return bf(R(n),1800,9000,1)*np.minimum(1,t/.03)*cae(t,.4)+bf(R(n),300,1200,1)*cae(t,.2)*.4
@fx
def _herramienta(): return rever(llave(1500)+.6*np.r_[np.zeros(int(.09*SR)),llave(2100)][:int(.5*SR)],.5,.2)
@fx
def _golf(): t=T(.35); n=len(t); return bf(R(n),1500,8000,1)*cae(t,.008)*1.4+np.sin(2*np.pi*1850*t)*cae(t,.018)+np.sin(barre(700,300,.02,t))*cae(t,.03)*.6
# ------------------------------------------------ menús y carrera
@fx
def _clic(): t=T(.09); return np.sin(barre(1500,900,.012,t))*cae(t,.014)+bf(R(len(t)),3000,None,1)*cae(t,.004)*.5
@fx
def _atras(): t=T(.12); return np.sin(barre(900,480,.03,t))*cae(t,.03)
@fx
def _error(): t=T(.32); n=len(t); return bf(pulso(np.where(t<.13,196,147),n,.5),100,2500,1)*np.where(np.abs(t-.145)<.015,0,1)*np.minimum(1,(.32-t)/.05)
def arpe(ms,paso,f,cola=.8):
    P=Pista(paso*len(ms)+cola)
    for i,m in enumerate(ms): P.pon(f(m),i*paso,1,0)
    return rever(P.b,1.1,.28)
@fx
def _compra():
    x=arpe([83,88],.075,lambda m:campana(m,.6,1.2)); y=pan(np.r_[llave(2600)*.8,np.zeros(SR//4)],.1); m=min(len(x),len(y)); x[:m]+=y[:m]*.5; return x
@fx
def _cobro(): return arpe([76,80,83,88,92],.055,lambda m:campana(m,.7,1.))
@fx
def _cuenta(): return arpe([69],.1,lambda m:pulso(n2f(m),int(.28*SR),.4)*env(int(.28*SR),.002,.1,.4,.04,.14)+campana(m,.28)*.6,.35)
@fx
def _salida(): return arpe([81],.1,lambda m:sum(pulso(n2f(m+k),int(.9*SR),.4)*env(int(.9*SR),.002,.5,.5,.12,.6) for k in(0,-12,7))*.5+campana(m,.9)*.6,1.1)
@fx
def _vuelta(): return arpe([78,81,85,90],.07,lambda m:lead(m,.16),.7)
@fx
def _gana():
    P=Pista(4.2)
    for a,du,ms in mel("g4+b4+d5:2 g4+b4+d5:2 g4+b4+d5:2 g4+b4+d5:6 eb4+g4+bb4:6 f4+a4+c5:6 g4+b4+d5+g5:18".replace('eb4','d#4').replace('bb4','a#4')): P.pon(acorde_metal(ms+[ms[0]-12],du*.085*.92,1.3),a*.085,.9); P.pon(bombo(),a*.085,.6)
    P.pon(plato(1),24*.085,.7); P.pon(caja(),22*.085,.5); return rever(P.b,1.6,.3)
@fx
def _pierde():
    P=Pista(2.6)
    for a,du,ms in mel("d5+f4:4 c#5+e4:4 c5+d#4:4 b4+d4:14"): P.pon(acorde_metal(ms,du*.12*.9,.7),a*.12,.9)
    return rever(P.b,1.2,.25)
@fx
def _fin(): return arpe([72,76,79,84],.09,lambda m:supersierra([m],.3,900,5000,.2)*1.4,1.0)
@fx
def _publico():
    t=T(3.2); n=len(t); x=np.zeros(n)
    for _ in range(26): f=RG.uniform(190,420)*(1+.12*np.sin(2*np.pi*RG.uniform(.2,.6)*t+RG.random()*6)); s=sierra(f,n); g=RG.uniform(600,1200); x+=bf(s,g*.8,g*1.25,1)*np.exp(-((t-RG.uniform(.6,2.))/RG.uniform(.6,1.1))**2)
    return rever(x/8+bf(R(n),900,4200,1)*np.exp(-((t-1.2)/.9)**2)*.5,1.6,.4)
del F['gancho']
@fx
def _gancho(): t=T(.7); n=len(t); x=bf(R(n),1200,7000,1)*cae(t,.05); k=[(.05+.03*i) for i in range(14)]; return rever(x+sum(np.where(t>=d,np.sin(2*np.pi*(2300+170*(i%3))*(t-d))*np.exp(-np.clip(t-d,0,9)/.012),0) for i,d in enumerate(k))*.5,.6,.2)
@fx
def _robo(): return arpe([88,84,91,79],.05,lambda m:pulso(n2f(m),int(.09*SR),.25)*cae(T(.09),.03)[:int(.09*SR)],.4)
@fx
def _coro(): return rever(coro_voz(ac("c4 e4 g4 c5"),1.7,'a',.12,.3),2.6,.5)
@fx
def _derrumbe():
    t=T(3.2); n=len(t); x=bf(R(n),28,190,1)*np.minimum(1,t/.12)*cae(t,1.1)*1.5+bf(R(n),300,2600,1)*cae(t,.9)*.12
    for k in range(22):          # piedras que van llegando al suelo
        d=RG.uniform(.05,2.3); m=T(.45); y=(np.sin(barre(RG.uniform(90,190),RG.uniform(34,60),.05,m))+bf(R(len(m)),200,1800,1)*.7)*cae(m,RG.uniform(.05,.12))*RG.uniform(.3,1.)*(1-d/3); i=int(d*SR); x[i:i+len(m)]+=y[:n-i]
    return rever(satura(x,1.8),2.2,.35,1600)
# ------------------------------------------------ modo historia
def pisada(g,d,suave,k):
    t=T(.26); n=len(t); r=np.random.default_rng(k); x=bf(r.standard_normal(n),260,g,1)*np.minimum(1,t/suave)*cae(t,d); y=bf(r.standard_normal(n),900,5200,1)*np.minimum(1,np.maximum(0,t-.05)/.03)*cae(np.maximum(0,t-.05),.045)*.55
    return x+y+np.sin(barre(95,52,.03,t))*cae(t,.035)*.5
@fx
def _paso1(): return pisada(2600,.05,.016,1)
@fx
def _paso2(): return pisada(2300,.055,.020,2)
@fx
def _paso3(): return pisada(2900,.045,.014,3)
@fx
def _piso1(): t=T(.2); return (bf(R(len(t)),300,2400,1)*cae(t,.018)+np.sin(barre(210,120,.02,t))*cae(t,.03)*.9)
@fx
def _piso2(): t=T(.2); return (bf(R(len(t)),260,2100,1)*cae(t,.020)+np.sin(barre(180,105,.02,t))*cae(t,.034)*.9)
@fx
def _puerta():
    t=T(.6); n=len(t); x=bf(R(n),120,1500,1)*cae(t,.035)+np.sin(barre(130,62,.05,t))*cae(t,.09)*1.2; k=np.maximum(0,t-.045); return rever(x+np.where(t>.045,bf(R(n),1800,5200,1)*cae(k,.02)*.5+np.sin(2*np.pi*430*k)*cae(k,.05)*.25,0),.35,.12)
@fx
def _coge(): t=T(.3); n=len(t); return bf(R(n),700,5200,1)*np.minimum(1,t/.03)*cae(t,.06)*.6+np.where(t>.09,np.sin(2*np.pi*(620+260*np.minimum(1,(t-.09)/.05))*(t-.09))*cae(np.maximum(0,t-.09),.05),0)*.45
@fx
def _chorro():
    t=T(1.5); n=len(t); g=np.zeros(n)
    for _ in range(34): f=RG.uniform(260,760); d=RG.uniform(0,1.3); m=np.maximum(0,t-d); g+=np.where(t>d,np.sin(2*np.pi*(f*m+f*1.6*m*m*3))*cae(m,RG.uniform(.02,.05)),0)*RG.uniform(.2,.7)
    return (bf(R(n),350,3800,1)*.35+g*.5)*np.minimum(1,t/.08)*np.minimum(1,(1.5-t)/.25)
def eco_(x,seg=2.0,mez=.35): return rever(x,seg,mez,3200)
def metal(t,fs,d,a=1.): return sum(np.sin(2*np.pi*f*t+i)*cae(t,d/(1+.25*i))/(1+.5*i) for i,f in enumerate(fs))*a
def tic(seg,t0,fs,d,ru=.5,a=1.,lo=1500,hi=9000):
    t=T(seg); m=np.maximum(0,t-t0); on=t>=t0; return on*(metal(m,fs,d)*.5+bf(R(len(t)),lo,hi,1)*cae(m,d*.45)*ru)*a
@fx
def _tiro_rev(): t=T(.7); n=len(t); x=bf(R(n),180,9000,1)*cae(t,.014)*2.2+bf(R(n),90,1400,1)*cae(t,.07)*1.1+np.sin(barre(260,58,.018,t))*cae(t,.075)*1.7; return eco_(satura(x,2.8),1.7,.30)
@fx
def _tiro_esc(): t=T(.9); n=len(t); x=bf(R(n),120,6500,1)*cae(t,.030)*2.0+bf(R(n),60,700,1)*cae(t,.14)*1.7+np.sin(barre(170,38,.03,t))*cae(t,.16)*2.1; return eco_(satura(x,3.2),2.1,.36)
@fx
def _tiro_rif(): t=T(.8); n=len(t); x=bf(R(n),500,12000,1)*cae(t,.008)*2.6+bf(R(n),160,2600,1)*cae(t,.06)*1.2+np.sin(barre(380,66,.012,t))*cae(t,.07)*1.5; y=satura(x,2.6); z=np.r_[np.zeros(int(.16*SR)),y][:n]*.16; return eco_(y+bf(z,200,2400,1),2.6,.38)
@fx
def _seco(): return tic(.22,.0,(2300,3650,5200),.012,.9)+tic(.22,.05,(1700,2900),.016,.4,.5)
@fx
def _abre_arma(): return rever(tic(.5,.0,(1450,2380,3900),.022,.8)+tic(.5,.10,(820,1630,2710,4100),.05,.5,.9)+bf(R(int(.5*SR)),2500,7000,1)*np.exp(-((T(.5)-.06)/.03)**2)*.18,.4,.15)
@fx
def _cierra_arma(): return rever(tic(.5,.0,(610,1240,2230,3600),.045,1.0,1.2,700,8000)+tic(.5,.035,(1900,3100,5000),.018,.7),.4,.16)
@fx
def _mete_bala(): return bf(R(int(.3*SR)),1800,6500,1)*np.exp(-((T(.3)-.04)/.025)**2)*.25+tic(.3,.07,(2100,3300,4700),.016,.8)+tic(.3,.115,(1250,2500),.02,.4,.6)
@fx
def _palanca(): return rever(tic(.55,.0,(1100,1900,3300),.02,.9)+bf(R(int(.55*SR)),1200,6000,1)*np.exp(-((T(.55)-.08)/.04)**2)*.30+tic(.55,.22,(720,1480,2600,4200),.04,1.,1.15,800,8000),.4,.15)
@fx
def _vainas():
    o=np.zeros(int(.9*SR))
    for d,a in((.02,1.),(.10,.7),(.17,.8),(.29,.45),(.37,.3),(.52,.2)): o+=tic(.9,d,(RG.uniform(3100,4300),RG.uniform(5200,6800),RG.uniform(7600,8800)),.045,.15,a)
    return rever(o,.5,.2)
@fx
def _zas(): t=T(.32); n=len(t); k=np.exp(-((t-.11)/.055)**2); return bf(R(n),400,2600,1)*k+bf(R(n),2200,6000,1)*k*k*.5
@fx
def _tunda(): t=T(.35); n=len(t); return satura(np.sin(barre(190,62,.02,t))*cae(t,.06)*1.5+bf(R(n),140,1500,1)*cae(t,.03)*1.3+metal(t,(980,1710,2650),.03,.35),1.8)
@fx
def _carne(): t=T(.3); n=len(t); return satura(np.sin(barre(150,55,.02,t))*cae(t,.05)*1.4+bf(R(n),120,900,1)*cae(t,.04)*1.5+bf(R(n),900,3000,1)*cae(t,.012)*.5,1.6)
def gemido(f0,seg,forma,ronco=.5,sube=0.):
    """una garganta rota: pulso irregular, aire y formantes que se mueven"""
    n=int(seg*SR); t=np.arange(n)/SR; k=t/seg; vib=1+.05*np.sin(2*np.pi*5.3*t)+.035*np.interp(t,np.linspace(0,seg,int(seg*18)+2),RG.standard_normal(int(seg*18)+2)); f=f0*(1+sube*k-.18*k*k)*vib; fa=np.cumsum(f)/SR; s=((fa%1)**3-.25)*2; s*=1+.8*ronco*np.interp(t,np.linspace(0,seg,int(seg*46)+2),RG.standard_normal(int(seg*46)+2)); s+=.35*((fa*.5%1)<.08); air=bf(R(n),300,4200,1)*.55*ronco; y=np.zeros(n); bl=int(.03*SR); w=np.hanning(bl*2)
    for i in range(0,n-bl*2,bl):
        q=(i+bl)/n; tr=(s[i:i+2*bl]+air[i:i+2*bl])*w
        for (a,b,g,an) in forma: fc=a+(b-a)*q; y[i:i+2*bl]+=bf(tr,fc*(1-an),fc*(1+an),1)*g
    return rever(satura(y/np.abs(y).max()*1.3,1.8)*np.minimum(1,t/.12)*np.minimum(1,(seg-t)/.30),.9,.22)
@fx
def _zombi1(): return gemido(88,1.7,((520,700,1.,.16),(900,1080,.7,.14),(2400,2300,.25,.12)),.7,.1)
@fx
def _zombi2(): return gemido(112,1.25,((420,640,1.,.18),(1150,920,.6,.14),(2600,2500,.3,.12)),.9,.35)
@fx
def _zombi3(): return gemido(74,2.1,((610,430,1.,.16),(1000,780,.7,.15),(2300,2150,.2,.12)),.8,-.1)
@fx
def _zombi_a(): return gemido(140,.8,((560,780,1.,.2),(1350,1500,.9,.16),(2700,2900,.55,.14)),1.2,.5)
@fx
def _chapuzon():
    t=T(1.1); n=len(t); g=np.zeros(n)
    for _ in range(46): f=RG.uniform(300,1100); d=RG.uniform(.04,.7); m=np.maximum(0,t-d); g+=np.where(t>d,np.sin(2*np.pi*(f*m+f*2.2*m*m*3))*cae(m,RG.uniform(.012,.04)),0)*RG.uniform(.1,.5)*cae(d,.5)
    return bf(R(n),250,5200,1)*np.minimum(1,t/.015)*cae(t,.20)*1.1+bf(R(n),1800,8000,1)*np.exp(-((t-.22)/.13)**2)*.35+g*.5+np.sin(barre(130,45,.05,t))*cae(t,.10)*.7
@fx
def _ahoga():          # el motor traga agua: tose, gorgotea y se para
    t=T(1.9); n=len(t); x=np.zeros(n)
    for d,a in((.0,1.),(.11,.9),(.21,1.),(.35,.7),(.50,.9),(.72,.6),(1.02,.45)):
        m=np.maximum(0,t-d); on=t>=d; x+=on*(np.sin(2*np.pi*(74-18*d)*m)*cae(m,.05)*1.3+bf(R(n),160,1900,1)*cae(m,.035)*.9)*a
    for _ in range(40): f=RG.uniform(140,520); d=RG.uniform(.2,1.5); m=np.maximum(0,t-d); x+=np.where(t>d,np.sin(2*np.pi*(f*m+f*1.9*m*m*3))*cae(m,RG.uniform(.03,.07)),0)*RG.uniform(.1,.5)
    return rever(satura(x,1.5)+bf(R(n),2600,8000,1)*np.exp(-((t-.95)/.4)**2)*.16,.5,.15)
@fx
def _vadea(): t=T(.42); n=len(t); return bf(R(n),350,3600,1)*np.exp(-((t-.10)/.07)**2)+bf(R(n),900,5200,1)*np.exp(-((t-.24)/.06)**2)*.35+np.sin(2*np.pi*(300*t+900*t*t))*cae(t,.06)*.35
@fx
def _arrastra():          # hierro contra el asfalto, a tirones
    t=T(1.9); n=len(t); g=np.clip(.55+.45*np.sin(2*np.pi*2.3*t+.8*np.sin(2*np.pi*5.1*t)),0,1)*np.minimum(1,t/.08)*np.minimum(1,(1.9-t)/.35); ch=np.interp(t,np.linspace(0,1.9,40),RG.uniform(.9,1.15,40)); y=sum(np.sin(2*np.pi*np.cumsum(f*ch)/SR+2.2*np.sin(2*np.pi*f*.37*t))*a for f,a in((410,.5),(873,.32),(1490,.22),(2310,.13)))
    return rever(satura((bf(R(n),220,2600,1)*1.3+bf(R(n),2500,7000,1)*.35+y*.42)*g,1.6),.5,.16)
@fx
def _porton():          # la plancha corriendo por su carril
    t=T(6.0); n=len(t); e=np.minimum(1,t/.5)*np.minimum(1,(6-t)/.8); x=bf(R(n),35,240,1)*1.7*e
    for d in np.cumsum(RG.uniform(.14,.24,26)): m=np.maximum(0,t-d); x+=np.where(t>d,np.sin(2*np.pi*58*m)*cae(m,.07)*.9+metal(m,(330,610,1180),.05,.16),0)*(d<5.3)
    x+=np.sin(2*np.pi*np.cumsum(620+40*np.sin(2*np.pi*.7*t)+18*np.sin(2*np.pi*3.1*t))/SR)*.10*e*np.clip(np.sin(2*np.pi*.45*t),0,1); m=np.maximum(0,t-5.45); return rever(satura(x,1.4)+np.where(t>5.45,np.sin(barre(95,38,.06,m))*cae(m,.25)*2+metal(m,(210,480,920,1600),.3,.6),0),1.2,.25)
@fx
def _alarma():          # sirena antiaérea: sube, aguanta y baja
    t=T(8.0); n=len(t); f=np.interp(t,[0,2.2,4.6,8.0],[150,455,455,140]); fa=np.cumsum(f)/SR; x=(np.sign(np.sin(2*np.pi*fa))*.35+np.sin(2*np.pi*fa)*.6+np.sin(2*np.pi*fa*1.5)*.35); return rever(bf(x,120,3200,1)*np.minimum(1,t/.4)*np.minimum(1,(8-t)/1.2)*np.interp(f,[140,455],[.35,1]),2.2,.45)
if __name__=='__main__':
    for k,f in F.items():
        if len(sys.argv)>1 and k not in sys.argv[1:]: continue
        x=f()
        if k.startswith('b_'): bucle(k[2:],x)
        else: saca(k,x)
